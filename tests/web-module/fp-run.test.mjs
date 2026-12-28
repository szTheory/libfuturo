// SPDX-License-Identifier: Apache-2.0
// `fp run` end to end through scripts/fp, against a small fake glue written to a
// temporary folder. No built wasm and no game content is needed.
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";
import { inflateSync } from "node:zlib";

import { parseScript } from "../../scripts/fp-run.mjs";

const FP = fileURLToPath(new URL("../../scripts/fp", import.meta.url));
const dir = mkdtempSync(join(tmpdir(), "fp-run-"));
after(() => rmSync(dir, { recursive: true, force: true }));

// Content: byte 0 must be 0x42; byte 1 selects behaviour.
const BATTERY = 1, SNAPSHOT = 2, RANDOM = 4, HALT = 8, FORGETFUL = 16;

const GLUE = `
let instances = 0;
export default async function create(options) {
  const instance = (instances += 1);
  const HEAPU8 = new Uint8Array(1 << 16);
  const VIDEO = 1000, AUDIO = 2000, MEDIA = 3000, SNAP = 4000, TEXT = 5000;
  let next = 8000, flags = 0, frame = 0, sum = 0, media = [9, 9, 9, 9];
  const text = new TextEncoder();
  HEAPU8.set(text.encode("fake\\0"), TEXT);
  const module = {
    HEAPU8, HEAP16: new Int16Array(HEAPU8.buffer),
    UTF8ToString(pointer) { let out = ""; while (HEAPU8[pointer]) out += String.fromCharCode(HEAPU8[pointer++]); return out; },
    lengthBytesUTF8: value => value.length,
    stringToUTF8(value, pointer) { HEAPU8.set(text.encode(value + "\\0"), pointer); },
    _malloc(size) { const pointer = next; next += size + 8; return pointer; },
    _free() {},
    _lfweb_create(profile) { options.print("core chatter"); return profile && module.UTF8ToString(profile) !== "good" ? 2 : 0; },
    _lfweb_destroy() {},
    _lfweb_load(pointer) { if (HEAPU8[pointer] !== 0x42) return 1; flags = HEAPU8[pointer + 1]; return 0; },
    _lfweb_advance(buttons) {
      if (flags & ${HALT} && frame === 5) return -2;
      frame += 1;
      sum += buttons;
      HEAPU8.fill(0, VIDEO, VIDEO + 16);
      HEAPU8.set([frame, sum & 255, flags & ${RANDOM} ? instance : 0, 255], VIDEO);
      if (flags & ${BATTERY} && buttons) media[0] = buttons & 255;
      new Int16Array(HEAPU8.buffer, AUDIO, 4).set([0, buttons, frame, -frame]);
      return 4;
    },
    _lfweb_video: () => VIDEO, _lfweb_audio: () => AUDIO,
    _lfweb_width: () => 2, _lfweb_height: () => 2,
    _lfweb_fps_num: () => 60, _lfweb_fps_den: () => 1,
    _lfweb_par_num: () => 1, _lfweb_par_den: () => 1,
    _lfweb_audio_rate: () => 22050,
    _lfweb_media_copy() { if (!(flags & ${BATTERY})) return 2; HEAPU8.set(media, MEDIA); return 0; },
    _lfweb_media: () => MEDIA, _lfweb_media_extent: () => 4,
    _lfweb_media_generation: () => 0, _lfweb_media_identity: () => TEXT,
    _lfweb_media_import(pointer, size) { if (size !== 4) return 1; media = [...HEAPU8.slice(pointer, pointer + 4)]; return 0; },
    _lfweb_snapshot_size: () => flags & ${SNAPSHOT} ? 2 : -2,
    _lfweb_snapshot_capture() { HEAPU8.set([frame, sum & 255], SNAP); return 0; },
    _lfweb_snapshot: () => SNAP, _lfweb_snapshot_extent: () => 2,
    _lfweb_snapshot_restore(pointer) { if (!(flags & ${FORGETFUL})) [frame, sum] = HEAPU8.slice(pointer, pointer + 2); return 0; },
  };
  return module;
}
`;

const file = (name, data) => {
  const path = join(dir, name);
  writeFileSync(path, data);
  return path;
};
const glue = file("fake.mjs", GLUE);
const content = flags => file(`content-${flags}.bin`, Uint8Array.of(0x42, flags));

function run(args, { module = glue } = {}) {
  const child = spawnSync(process.execPath, [FP, "run", "--module", module, ...args], {
    encoding: "utf8", cwd: dir, timeout: 60000,
  });
  // stdout is exactly one JSON object, whatever the outcome.
  return { code: child.status, report: JSON.parse(child.stdout), stderr: child.stderr };
}

test("runs an unregistered module, repeats it and reports picture and sound", () => {
  const { code, report, stderr } = run(["--content", content(BATTERY | SNAPSHOT), "--frames", "20",
    "--repeat", "3", "--frame-hashes"]);
  assert.equal(code, 0, stderr);
  assert.equal(report.result, "pass");
  assert.equal(report.audioRate, 22050, "the module's own rate is accepted");
  assert.equal(report.video.frames.length, 20);
  assert.equal(new Set(report.video.frames).size, 20);
  assert.equal(report.audio.samples, 80);
  assert.equal(report.audio.silent, false);
  assert.equal(report.audio.peak, 20);
  assert.equal(report.battery.status, "pass");
  assert.equal(report.state.status, "pass");
  assert.deepEqual(report.determinism, { runs: 3, status: "pass" });
  assert.match(stderr, /core chatter/, "module output goes to stderr");
});

test("a core without battery or snapshot is unsupported, not failed", () => {
  const { code, report } = run(["--content", content(0)]);
  assert.equal(code, 0);
  assert.equal(report.battery.status, "unsupported");
  assert.equal(report.state.status, "unsupported");
});

test("scripted input, screenshot, WAV and battery export then import", () => {
  const input = file("input.txt", "# comment\n2-3 a+b\n4 0x10\n");
  const { code, report } = run(["--content", content(BATTERY), "--frames", "6", "--input", input,
    "--buttons", "a=1,b=2", "--screenshot", "3", "--out", "shots", "--wav", "a.wav",
    "--save-out", "a.sav"]);
  assert.equal(code, 0);
  const png = readFileSync(join(dir, "shots", "frame-3.png"));
  assert.equal(png.toString("latin1", 1, 4), "PNG");
  const rows = inflateSync(png.subarray(41, 41 + png.readUInt32BE(33)));
  assert.deepEqual([...rows.subarray(0, 5)], [0, 4, 6, 0, 255], "frame 3 held a+b for two frames");
  const wav = readFileSync(join(dir, "a.wav"));
  assert.equal(wav.readUInt32LE(24), 22050);
  assert.equal(wav.length, 44 + report.audio.samples * 2);
  assert.deepEqual([...readFileSync(join(dir, "a.sav"))], [16, 9, 9, 9]);

  const next = run(["--content", content(BATTERY), "--frames", "1", "--save-in", "a.sav",
    "--save-out", "b.sav"]);
  assert.equal(next.code, 0);
  assert.deepEqual([...readFileSync(join(dir, "b.sav"))], [16, 9, 9, 9]);

  const bad = run(["--content", content(BATTERY), "--save-in", file("short.sav", "x")]);
  assert.equal(bad.code, 3);
  assert.equal(bad.report.result, "refused");
});

test("--expect passes on the same run and reports the first differing frame", () => {
  const args = ["--content", content(0), "--frames", "8"];
  const baseline = file("baseline.json", JSON.stringify(run([...args, "--frame-hashes"]).report));
  const same = run([...args, "--expect", baseline]);
  assert.equal(same.code, 0);
  assert.equal(same.report.expect.compared, 3);

  const changed = run([...args, "--expect", baseline, "--input", file("late.txt", "5 1\n")]);
  assert.equal(changed.code, 1);
  assert.equal(changed.report.result, "mismatch");
  assert.equal(changed.report.expect.mismatches.find(m => m.field === "video.frames").frame, 5);

  const empty = run([...args, "--expect", file("empty.json", "{}")]);
  assert.equal(empty.code, 2, "a file with nothing to compare must not pass");
});

test("nondeterminism and a broken state restore are mismatches", () => {
  const random = run(["--content", content(RANDOM), "--frames", "4", "--repeat", "2"]);
  assert.equal(random.code, 1);
  assert.deepEqual(random.report.determinism.difference, { run: 2, kind: "video", frame: 0 });

  const forgetful = run(["--content", content(SNAPSHOT | FORGETFUL), "--frames", "8"]);
  assert.equal(forgetful.code, 1);
  assert.equal(forgetful.report.state.status, "fail");
});

test("refused loads exit 3", () => {
  const cases = [
    [["--content", file("junk.bin", "junk")], /refused the content: LF_INVALID_ARGUMENT/],
    [["--content", content(0), "--max-content", "1"], /over the 1 byte limit/],
    [["--content", file("zero.bin", "")], /empty/],
    [["--content", content(0), "--audio-rate", "48000"], /runs at 22050 Hz, expected 48000 Hz/],
    [["--content", content(0), "--profile", "bad", "--config", "x"], /--profile and --config/],
  ];
  for (const [args, message] of cases) {
    const { code, report } = run(args);
    assert.equal(code, 3, args.join(" "));
    assert.match(report.error, message);
  }
  const notModule = run(["--content", content(0)], { module: file("other.mjs", "export default 1;\n") });
  assert.equal(notModule.code, 3);
  assert.match(notModule.report.error, /not a loadable libfuturo web module/);
});

test("a halted core is a runtime failure", () => {
  const { code, report } = run(["--content", content(HALT), "--frames", "8"]);
  assert.equal(code, 4);
  assert.match(report.error, /frame 5/);
});

test("usage errors exit 2 and write no output files", () => {
  const base = ["--content", content(0)];
  for (const args of [
    [], [...base, "--frames", "0"], [...base, "--bogus"], [...base, "--profile", "good"],
    [...base, "--screenshot", "60"], [...base, "--input", file("far.txt", "60 1\n")],
    [...base, "--input", file("name.txt", "0 a\n")], ["--content", "missing.bin"],
  ]) {
    const { code, report } = run(args);
    assert.equal(code, 2, args.join(" "));
    assert.equal(report.result, "usage");
  }
  assert.equal(existsSync(join(dir, "frame-60.png")), false);
});

test("registered systems lend button names; JSON scripts match text scripts", () => {
  const names = { a: 1, up: 16 };
  assert.deepEqual(
    parseScript('[{"from":1,"to":2,"buttons":["a","up"]},{"from":2,"buttons":4}]', names, 4),
    parseScript("1-2 a+up\n2 4\n", names, 4));
  const { code } = run(["--content", content(0), "--system", "nes", "--audio-rate", "22050",
    "--input", file("nes.txt", "0 start\n"), "--profile", "good", "--config", "x"]);
  assert.equal(code, 0);
});
