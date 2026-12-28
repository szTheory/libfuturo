// SPDX-License-Identifier: Apache-2.0
// Headless check of the Cogmaster (Master System and Game Gear) web module,
// driven through `scripts/fp run`.
//   scripts/build-web-cogmaster.sh && node scripts/check-cogmaster-module.mjs [build output folder]
// Uses the repository's generated test ROMs and native oracle digests from
// tests/installed-consumer. Needs a host C compiler (CC, default cc).
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { inflateSync } from "node:zlib";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const out = resolve(process.argv[2] ?? join(root, "build/browser-player/cogmaster"));
const work = join(out, "check");
const consumer = join(root, "tests/installed-consumer");
const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");

const P1 = { up: 0x10, down: 0x20, left: 0x40, right: 0x80, button1: 0x01, button2: 0x02 };
const RESET = 0x10000, START = 0x20000;
// 801 or 802 samples per frame at 48 kHz and 1640625/27379 fps.
const SAMPLES_14_FRAMES = 11214;

function fpRun(args, exit = 0) {
  const child = spawnSync(process.execPath, [join(root, "scripts/fp"), "run", ...args], {
    encoding: "utf8", timeout: 120_000, maxBuffer: 16 * 1024 * 1024,
  });
  assert.equal(child.status, exit,
    `fp run ${args.join(" ")}: exit ${child.status} ${child.signal ?? ""}\n${child.stderr}${child.stdout}`);
  return JSON.parse(child.stdout);
}

const module = ["--module", join(out, "libfuturo-sms.mjs")];
const run = (system, content, ...extra) =>
  fpRun([...module, "--system", system, "--content", content, ...extra]);
const refused = (system, content, pattern, ...extra) => {
  const report = fpRun([...module, "--system", system, "--content", content, ...extra], 3);
  assert.equal(report.result, "refused");
  assert.match(report.error, pattern);
  return report.error;
};

// The same generators the native consumer tests use.
function buildFixtures() {
  rmSync(work, { recursive: true, force: true });
  mkdirSync(work, { recursive: true });
  const source = join(work, "build-roms.c");
  const builder = join(work, "build-roms");
  writeFileSync(source, `#include <stdio.h>
#include "cogmaster_gg_fixture.h"
#include "cogmaster_sms_fixture.h"
static uint8_t rom[65536];
static int put(const char *name, size_t size) {
  FILE *file = fopen(name, "wb");
  return size != 0U && file != NULL && fwrite(rom, 1U, size, file) == size &&
         fclose(file) == 0;
}
int main(void) {
  return put("plain.sms", lf_build_cogmaster_sms_fixture(rom, sizeof(rom))) &&
      put("input.sms", lf_build_cogmaster_sms_input_fixture(rom, sizeof(rom))) &&
      put("gg-region.sms", lf_build_cogmaster_sms_unsupported_gg_fixture(rom, sizeof(rom))) &&
      put("unknown-mapper.sms", lf_build_cogmaster_sms_unknown_mapper_fixture(rom, sizeof(rom))) &&
      put("plain.gg", lf_build_cogmaster_gg_fixture(rom, sizeof(rom))) &&
      put("input.gg", lf_build_cogmaster_gg_input_fixture(rom, sizeof(rom))) ? 0 : 1;
}
`);
  execFileSync(process.env.CC ?? "cc", [
    "-std=c17", "-Wall", "-Wextra", "-Werror", "-Wno-unused-function",
    "-I", consumer, source, "-o", builder,
  ], { stdio: "inherit", timeout: 60_000 });
  execFileSync(builder, [], { cwd: work, timeout: 30_000 });
}

// Digests recorded from the native core by the consumer tests.
function oracle(file, name) {
  const text = readFileSync(join(consumer, file), "utf8");
  const start = text.search(new RegExp(`\\b${name}\\s*\\[`));
  assert.ok(start >= 0, `${name} missing from ${file}`);
  const bytes = text.slice(text.indexOf("=", start), text.indexOf(";", start))
    .match(/0x[0-9a-f]{2}/g).map(Number);
  assert.equal(bytes.length % 32, 0, name);
  return Array.from({ length: bytes.length / 32 },
    (_unused, i) => Buffer.from(bytes.slice(i * 32, i * 32 + 32)).toString("hex"));
}

// fp run writes 8-bit RGBA PNGs with filter 0 on every row.
function rgb(path) {
  const png = readFileSync(path);
  let width = 0, height = 0;
  const data = [];
  for (let at = 8; at < png.length; at += 12 + png.readUInt32BE(at)) {
    const type = png.toString("latin1", at + 4, at + 8);
    const body = png.subarray(at + 8, at + 8 + png.readUInt32BE(at));
    if (type === "IHDR") [width, height] = [body.readUInt32BE(0), body.readUInt32BE(4)];
    if (type === "IDAT") data.push(body);
  }
  const raw = inflateSync(Buffer.concat(data));
  const pixels = Buffer.alloc(width * height * 3);
  for (let y = 0; y < height; y += 1) {
    assert.equal(raw[y * (width * 4 + 1)], 0, "PNG filter");
    for (let x = 0; x < width; x += 1) {
      const from = y * (width * 4 + 1) + 1 + x * 4;
      raw.copy(pixels, (y * width + x) * 3, from, from + 3);
    }
  }
  return { width, height, pixels };
}

const wavData = path => readFileSync(path).subarray(44);

function script(name, lines) {
  const path = join(work, name);
  writeFileSync(path, lines.join("\n") + "\n");
  return path;
}

// The identity the release manifest records, held to what the module reports.
function identity(report, system, config, size) {
  const core = JSON.parse(readFileSync(join(out, "core.json"), "utf8"));
  assert.deepEqual([core.core, core.version, core.sourceRevision, core.buildId],
    ["cogmaster", "0.44.1", "ce0bbf73fff659c30f5f651fee43f42b46245302", "web-sms-0.44.1-v1"]);
  const profile = { sms: 0, gg: 1 }[system];
  assert.equal(core.profiles[profile], `${system}-ntsc-v1`);
  assert.equal(core.configurations[profile], config);
  assert.deepEqual(report.core, {
    coreId: core.core,
    coreVersion: core.version,
    buildId: core.buildId,
    profileId: core.profiles[profile],
    configurationId: core.configurations[profile],
    apiRevision: core.apiRevision,
    behaviourRevision: core.behaviorRevision,
  }, system);
  assert.deepEqual([report.geometry.width, report.geometry.height], size);
  assert.deepEqual(report.fps, { num: 1640625, den: 27379 });
  assert.equal(report.audioRate, 48000);
  assert.equal(report.state.status, "unsupported", "save states must stay off");
}

// A save written by one instance is read, advanced and written by the next.
function batteryRoundTrip(system, rom, identityName, bytes, header) {
  const expected = counter => {
    const save = Buffer.alloc(bytes, 0xff);
    header(counter).copy(save);
    return save;
  };
  let previous = null;
  for (const counter of [1, 2, 3]) {
    const save = join(work, `${system}-${counter}.sav`);
    const report = run(system, rom, "--frames", "60", "--repeat", "3", "--save-out", save,
      ...(previous ? ["--save-in", previous] : []));
    assert.equal(report.battery.status, "pass");
    assert.equal(report.battery.bytes, bytes);
    assert.equal(report.battery.identity, identityName);
    assert.equal(report.determinism.status, "pass");
    assert.ok(readFileSync(save).equals(expected(counter)), `${system} save ${counter}`);
    previous = save;
  }
  console.log(`${system} battery: ${bytes} bytes, counter 1 -> 2 -> 3 across fresh instances`);
  return previous;
}

function saveRefusals(system, rom, bytes) {
  for (const size of [1, bytes - 1, bytes + 1]) {
    const save = join(work, `${system}-wrong-${size}.sav`);
    writeFileSync(save, Buffer.alloc(size, 0xff));
    refused(system, rom, /battery save was refused/, "--save-in", save);
  }
  console.log(`${system} refused saves of 1, ${bytes - 1} and ${bytes + 1} bytes`);
}

function sizeRefusals(system, rom) {
  const sized = (name, size) => {
    const path = join(work, `${name}.${system}`);
    writeFileSync(path, Buffer.alloc(size));
    return path;
  };
  const results = [
    refused(system, sized("empty", 0), /content file is empty/),
    refused(system, sized("short", 1023), /refused the content: LF_LIMIT_EXCEEDED/),
    refused(system, sized("over-limit", 1049089), /over the 1049088 byte limit/),
    // Past the registered limit, the module has its own.
    refused(system, sized("over-module", 1049089),
      /refused the content: LF_LIMIT_EXCEEDED/, "--max-content", "4194304"),
  ];
  const other = system === "sms" ? "gg" : "sms";
  const wrong = { sms: "gg-export-ntsc-native-fm-off", gg: "sms2-export-ntsc-fm-off" }[system];
  results.push(refused(system, rom, /refused its profile and configuration: LF_UNSUPPORTED/,
    "--profile", `${system}-ntsc-v1`, "--config", wrong));
  console.log(`${system} refused ${results.length} bad loads (empty, short, oversize x2, ${other} configuration)`);
}

function checkSms() {
  const plain = join(work, "plain.sms");
  assert.equal(sha256(readFileSync(plain)),
    oracle("cogmaster_sms_oracle.h", "lf_cogmaster_sms_oracle_rom_sha256")[0]);
  const wav = join(work, "sms.wav");
  const baseline = run("sms", plain, "--frames", "14", "--repeat", "3",
    "--screenshot", "13", "--out", join(work, "sms"), "--wav", wav);
  identity(baseline, "sms", "sms2-export-ntsc-fm-off", [256, 192]);
  assert.equal(baseline.determinism.status, "pass");
  assert.equal(baseline.audio.samples, SAMPLES_14_FRAMES);
  assert.equal(baseline.audio.silent, false);
  const [video] = oracle("cogmaster_sms_oracle.h", "lf_cogmaster_sms_oracle_video_sha256");
  const [pcm] = oracle("cogmaster_sms_oracle.h", "lf_cogmaster_sms_oracle_pcm_sha256");
  assert.equal(sha256(rgb(join(work, "sms/frame-13.png")).pixels), video, "native video oracle");
  assert.equal(sha256(wavData(wav)), pcm, "native PCM oracle");
  // A second process must reproduce the first.
  const reference = join(work, "sms-baseline.json");
  writeFileSync(reference, JSON.stringify(baseline));
  assert.deepEqual(run("sms", plain, "--frames", "14", "--expect", reference).expect.mismatches, []);
  console.log(`sms: 14 frames match the native video and PCM digests; ${baseline.audio.samples} ` +
    `samples, peak ${baseline.audio.peak}, 3 repeats and a second process identical`);

  // The native input journey: pad 1, pad 2, two Pause presses, two Resets.
  // Its digests cover one frame each; `fp run` writes the whole run's audio, so
  // a frame's samples are what one more frame appends.
  const held = [0, 0xf3, 0xf300, START, START, 0, START, START, RESET, RESET, 0, RESET];
  const presses = count => script(`sms-input-${count}.txt`,
    held.slice(0, count).flatMap((bits, frame) => bits ? [`${frame} ${bits}`] : []));
  const input = join(work, "input.sms");
  const path = join(work, "journey.wav");
  let previous = 0;
  const frames = held.map((_bits, index) => {
    run("sms", input, "--frames", `${index + 1}`, "--input", presses(index + 1),
      "--wav", path, "--no-state");
    const data = wavData(path);
    const digest = sha256(data.subarray(previous));
    previous = data.length;
    return digest;
  });
  const observed = { neutral: 0, port1: 1, port2: 2, pause1: 4, pause2: 7, reset1: 8, reset2: 11 };
  for (const [name, frame] of Object.entries(observed)) {
    const [digest] = oracle("cogmaster_sms_oracle.h", `lf_cogmaster_sms_input_${name}_sha256`);
    assert.equal(frames[frame], digest, `input ${name}`);
  }
  const whole = run("sms", input, "--frames", "12", "--input", presses(12), "--repeat", "3");
  const idle = run("sms", input, "--frames", "12");
  assert.equal(whole.determinism.status, "pass");
  assert.notEqual(whole.audio.hash, idle.audio.hash, "input must change the output");
  console.log(`sms input: ${Object.keys(observed).length} native per-frame PCM observations match ` +
    "(pad 1, pad 2, Pause x2, Reset x2)");

  const unknown = run("sms", join(work, "unknown-mapper.sms"), "--frames", "10");
  assert.equal(unknown.battery.status, "unsupported", "unclassified cartridge RAM is not saved");
  const battery = join(consumer, "fixtures/cogmaster-v0.22.0-battery.sms");
  batteryRoundTrip("sms", battery, "sms-sega-sram-v1", 32768,
    counter => Buffer.from([0xa5, 0x5a, counter]));
  saveRefusals("sms", battery, 32768);
  sizeRefusals("sms", plain);
  refused("sms", join(work, "gg-region.sms"), /refused the content: LF_UNSUPPORTED/);
  console.log("sms refused a Game Gear region cartridge");
}

function checkGg() {
  const plain = join(work, "plain.gg");
  assert.equal(sha256(readFileSync(plain)),
    oracle("cogmaster_gg_oracle.h", "lf_cogmaster_gg_oracle_rom_sha256")[0]);
  // Start released, pressed, held, released and pressed again, after 6 frames.
  const start = script("gg-start.txt", [`7-9 ${START}`, `12-13 ${START}`]);
  const ends = [6, 8, 9, 11, 13];
  const wav = join(work, "gg.wav");
  const report = run("gg", plain, "--frames", "14", "--input", start, "--repeat", "3",
    "--screenshot", ends.join(","), "--out", join(work, "gg"), "--wav", wav);
  identity(report, "gg", "gg-export-ntsc-native-fm-off", [160, 144]);
  assert.equal(report.determinism.status, "pass");
  // The core's two channels arrive as one: the bridge averages them.
  assert.equal(report.audio.samples, SAMPLES_14_FRAMES);
  assert.equal(report.audio.silent, false);
  const digests = oracle("cogmaster_gg_oracle.h", "lf_cogmaster_gg_oracle_video_sha256");
  ends.forEach((frame, i) => assert.equal(
    sha256(rgb(join(work, `gg/frame-${frame}.png`)).pixels), digests[i], `frame ${frame}`));
  console.log(`gg: ${ends.length} Start observations match the native video digests; ` +
    `${report.audio.samples} mono samples, peak ${report.audio.peak}, 3 repeats identical`);

  // The input cartridge paints its centre with the control it last read.
  const colours = {
    up: "00ff00", down: "0000ff", left: "ff0000", right: "ffff00", button1: "00ffff", button2: "ff00ff",
  };
  const presses = Object.keys(colours).map((name, i) => ({ name, frame: 6 + i * 2 }));
  const shots = presses.flatMap(press => [press.frame, press.frame + 1]);
  run("gg", join(work, "input.gg"), "--frames", "18", "--repeat", "3",
    "--input", script("gg-input.txt", presses.map(press => `${press.frame} ${P1[press.name]}`)),
    "--screenshot", shots.join(","), "--out", join(work, "gg-input"));
  const centre = frame => {
    const { width, pixels } = rgb(join(work, `gg-input/frame-${frame}.png`));
    return pixels.subarray((64 * width + 80) * 3, (64 * width + 80) * 3 + 3).toString("hex");
  };
  for (const press of presses) {
    assert.equal(centre(press.frame), colours[press.name], press.name);
    assert.equal(centre(press.frame + 1), "ff0000", `${press.name} release`);
  }
  console.log(`gg input: ${presses.length} controls reach the guest and release on the next frame`);

  const eeprom = join(consumer, "fixtures/cogmaster-v0.22.0-eeprom.gg");
  batteryRoundTrip("gg", eeprom, "gg-sega-eeprom-v1", 128,
    counter => Buffer.from([0x34, 0x12, counter, 0x00]));
  saveRefusals("gg", eeprom, 128);
  sizeRefusals("gg", plain);
}

buildFixtures();
checkSms();
checkGg();
console.log("cogmaster module check passed");
