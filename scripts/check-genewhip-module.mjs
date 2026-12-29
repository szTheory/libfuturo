// SPDX-License-Identifier: Apache-2.0
// Headless check of the Genewhip (Mega Drive / Genesis) web module, driven
// through `scripts/fp run`.
//   scripts/build-web-genewhip.sh && node scripts/check-genewhip-module.mjs [build output folder]
// Uses the repository's generated test ROMs and the native oracle digests from
// tests/installed-consumer. Needs a host C compiler (CC, default cc).
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { inflateSync } from "node:zlib";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const out = resolve(process.argv[2] ?? join(root, "build/browser-player/genewhip"));
const work = join(out, "check");
const consumer = join(root, "tests/installed-consumer");
const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");

const PROFILE = "genewhip-ntsc-v1";
const LINEAR = "genewhip-va3-ntsc-u-linear";
const SRAM = "genewhip-va3-ntsc-u-sram8k";
// The pad words the native consumer test holds in each of its seven fields.
const FIELDS = [0x0000, 0x0000, 0x1111, 0xc224, 0x0004, 0x24c2, 0x0000];

function fpRun(args, exit = 0) {
  const child = spawnSync(process.execPath, [join(root, "scripts/fp"), "run",
    "--module", join(out, "libfuturo-md.mjs"), "--profile", PROFILE, ...args], {
    encoding: "utf8", timeout: 120_000, maxBuffer: 16 * 1024 * 1024,
  });
  assert.equal(child.status, exit,
    `fp run ${args.join(" ")}: exit ${child.status} ${child.signal ?? ""}\n${child.stderr}${child.stdout}`);
  return JSON.parse(child.stdout);
}

// The same generators the native consumer tests use.
function buildFixtures() {
  rmSync(work, { recursive: true, force: true });
  mkdirSync(work, { recursive: true });
  const source = join(work, "build-roms.c");
  const builder = join(work, "build-roms");
  writeFileSync(source, `#include <stdio.h>
#include "genewhip_sram_fixture.h"
static uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
static int put(const char *name, size_t size) {
  FILE *file = fopen(name, "wb");
  return size != 0U && file != NULL && fwrite(rom, 1U, size, file) == size &&
         fclose(file) == 0;
}
int main(void) {
  return put("port0.md", lf_build_genewhip_fixture(rom, sizeof(rom), 0U)) &&
      put("port1.md", lf_build_genewhip_fixture(rom, sizeof(rom), 1U)) &&
      put("sram.md", lf_build_genewhip_sram_fixture(rom, sizeof(rom))) ? 0 : 1;
}
`);
  execFileSync(process.env.CC ?? "cc", [
    "-std=c17", "-Wall", "-Wextra", "-Werror", "-Wno-unused-function",
    "-I", consumer, source, "-o", builder,
  ], { stdio: "inherit", timeout: 60_000 });
  execFileSync(builder, [], { cwd: work, timeout: 30_000 });
}

// Digests recorded from the native core by the consumer tests.
function oracle(name) {
  const text = readFileSync(join(consumer, "genewhip_oracle.h"), "utf8");
  const start = text.search(new RegExp(`\\b${name}\\s*\\[`));
  assert.ok(start >= 0, `${name} is missing from the oracle`);
  const bytes = text.slice(text.indexOf("=", start), text.indexOf(";", start))
    .match(/0x[0-9a-f]{2}/g).map(Number);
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

// The identity the release manifest records, held to what the module reports.
function identity(report, configuration) {
  const core = JSON.parse(readFileSync(join(out, "core.json"), "utf8"));
  assert.deepEqual([core.core, core.version, core.sourceRevision, core.buildId],
    ["genewhip", "0.9.1", "079aabf344f2ee8124144ca47478fea3ab577e04", "web-genewhip-0.9.1-v1"]);
  assert.deepEqual(core.profiles, [PROFILE]);
  assert.deepEqual(core.configurations, [LINEAR, SRAM]);
  assert.deepEqual(report.core, {
    coreId: core.core,
    coreVersion: core.version,
    buildId: core.buildId,
    profileId: PROFILE,
    configurationId: configuration,
    apiRevision: core.apiRevision,
    behaviourRevision: core.behaviorRevision,
  });
  assert.deepEqual([report.geometry.width, report.geometry.height], [320, 224]);
  assert.deepEqual(report.fps, { num: 53693175, den: 896040 });
  assert.equal(report.audioRate, 48000);
}

buildFixtures();

const inputs = join(work, "fields.txt");
writeFileSync(inputs, FIELDS.map((bits, frame) => `${frame} ${bits}`).join("\n") + "\n");
const roms = oracle("lf_genewhip_oracle_rom_sha256");
const pictures = oracle("lf_genewhip_oracle_video_sha256");
for (const port of [0, 1]) {
  const rom = join(work, `port${port}.md`);
  assert.equal(sha256(readFileSync(rom)), roms[port], "the generator changed");
  const shots = join(work, `shots${port}`);
  const report = fpRun(["--config", LINEAR, "--content", rom, "--frames", String(FIELDS.length),
    "--input", inputs, "--screenshot", FIELDS.map((_bits, frame) => frame).join(","),
    "--out", shots, "--repeat", "3", "--no-state"]);
  identity(report, LINEAR);
  assert.equal(report.determinism.status, "pass");
  FIELDS.forEach((_bits, frame) => {
    const picture = rgb(join(shots, `frame-${frame}.png`));
    assert.equal(sha256(picture.pixels), pictures[port * FIELDS.length + frame],
      `port ${port} field ${frame} differs from the native core`);
  });
}
console.log("video: 14 fields match the native core");

// Save states round-trip on a cartridge without a battery.
const linear = fpRun(["--config", LINEAR, "--content", join(work, "port0.md"), "--frames", "120"]);
assert.equal(linear.state.status, "pass");
console.log(`save state: pass`);

// A battery cartridge offers no save states: restoring one would roll its
// save back. Its save is carried from one instance to the next.
let previous = null;
for (const counter of [1, 2, 3]) {
  const save = join(work, `sram-${counter}.sav`);
  const report = fpRun(["--config", SRAM, "--content", join(work, "sram.md"), "--frames", "30",
    "--repeat", "3", "--save-out", save, ...(previous ? ["--save-in", previous] : [])]);
  identity(report, SRAM);
  assert.equal(report.state.status, "unsupported", "battery cartridges must not offer save states");
  assert.equal(report.battery.identity, "genewhip-sram8k-v1");
  assert.equal(report.battery.bytes, 8192);
  assert.equal(readFileSync(save).readUInt16BE(0), counter);
  previous = save;
}
console.log("battery: 8192 bytes, counter 1 -> 2 -> 3 across fresh instances, no save states");
console.log("Genewhip web module: all checks passed");
