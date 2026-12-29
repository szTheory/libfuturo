// SPDX-License-Identifier: Apache-2.0
// Headless check of the AweBird (WonderSwan and Color) web module, driven
// through `scripts/fp run`.
//   scripts/build-web-awebird.sh && node scripts/check-awebird-module.mjs [build output folder]
// Uses the authored cartridge generators of the pinned AweBird source. Needs
// python3.
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { mkdirSync, readFileSync, rmSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const out = resolve(process.argv[2] ?? join(root, "build/browser-player/awebird"));
const work = join(out, "check");
const tools = join(out, "source/tools");

rmSync(work, { recursive: true, force: true });
mkdirSync(work, { recursive: true });
const generate = (tool, name, ...extra) => execFileSync("python3",
  ["-B", join(tools, tool), join(work, name), ...extra], { stdio: "inherit", timeout: 60_000 });
generate("generate-diagnostic.py", "mono.ws");
generate("generate-diagnostic.py", "sram8k.ws", "--sram");
generate("generate-type2-sram.py", "sram32k.ws");
generate("generate-color-diagnostic.py", "color.wsc");
generate("generate-color-diagnostic.py", "color-sram.wsc", "--sram");

function run(cartridge, system, ...extra) {
  const child = spawnSync(process.execPath, [join(root, "scripts/fp"), "run",
    "--module", join(out, "libfuturo-ws.mjs"), "--content", join(work, cartridge),
    "--profile", `${system}-v1`, "--config", `${system}-default`, "--audio-rate", "48000",
    "--frames", "180", "--repeat", "2", ...extra],
  { encoding: "utf8", timeout: 120_000, maxBuffer: 16 * 1024 * 1024 });
  assert.equal(child.status, 0, `${cartridge}: exit ${child.status}\n${child.stderr}${child.stdout}`);
  return JSON.parse(child.stdout);
}

// The identity the release manifest records, held to what the module reports.
const core = JSON.parse(readFileSync(join(out, "core.json"), "utf8"));
assert.deepEqual([core.core, core.version, core.sourceRevision, core.buildId],
  ["awebird", "1.13.0", "f21b44715eefa70d473332cb307a0a04d80ff63b", "web-awebird-f21b44715eef-v1"]);
assert.deepEqual(core.profiles, ["ws-v1", "wsc-v1"]);
assert.deepEqual(core.configurations, ["ws-default", "wsc-default"]);

for (const [cartridge, system, saveBytes] of [
  ["mono.ws", "ws", 0], ["sram8k.ws", "ws", 8192], ["sram32k.ws", "ws", 32768],
  ["color.wsc", "wsc", 0], ["color-sram.wsc", "wsc", 8192],
]) {
  const save = join(work, `${cartridge}.sav`);
  const report = run(cartridge, system, ...(saveBytes ? ["--save-out", save] : []));
  assert.deepEqual(report.core, {
    coreId: core.core,
    coreVersion: core.version,
    buildId: core.buildId,
    profileId: `${system}-v1`,
    configurationId: `${system}-default`,
    apiRevision: core.apiRevision,
    behaviourRevision: core.behaviorRevision,
  }, cartridge);
  assert.deepEqual([report.geometry.width, report.geometry.height], [224, 144]);
  assert.deepEqual(report.fps, { num: 4000, den: 53 });
  assert.equal(report.determinism.status, "pass");
  assert.equal(report.state.status, "unsupported", "save states must stay off");
  if (saveBytes) {
    assert.equal(report.battery.identity, "ws-cartridge-sram-v1");
    assert.equal(report.battery.bytes, saveBytes);
    run(cartridge, system, "--save-in", save);
    if (saveBytes === 32768) {
      assert.ok(readFileSync(save).some(byte => byte !== 0), "the guest's writes reach the save");
    }
  } else {
    assert.equal(report.battery.status, "unsupported");
  }
  console.log(`${cartridge}: pass`);
}
console.log("AweBird web module: all checks passed");
