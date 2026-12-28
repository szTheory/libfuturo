#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// Headless check of the built Neo Geo Pocket Color module against GeoSatchel's
// own authored test programs, through the player's in-process host and `fp run`.
//   scripts/build-web-geosatchel.sh DIR && node scripts/check-ngpc-module.mjs DIR
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import { createRequire } from "node:module";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

import * as protocol from "../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../examples/browser-player/in-process-host.mjs";
import { SYSTEMS } from "../examples/browser-player/libfuturo-player.mjs";
import { createPacer } from "../examples/browser-player/pacing.mjs";
import { ngpcConsole, ngpcSeed } from "../examples/browser-player/saves.mjs";

const require = createRequire(import.meta.url);
const { packageNgpc } = require("../electron/ngpc.cjs");
const fp = fileURLToPath(new URL("fp", import.meta.url));

const folder = process.argv[2];
if (!folder) {
  console.error("Usage: scripts/check-ngpc-module.mjs <build folder>");
  process.exit(2);
}
const modulePath = path.resolve(folder, "libfuturo-ngpc.mjs");
const fixture = name => path.resolve(folder, "fixtures", name);
const core = JSON.parse(fs.readFileSync(path.resolve(folder, "core.json"), "utf8"));
const system = { name: "ngpc", ...SYSTEMS.ngpc };
const A = SYSTEMS.ngpc.bits.a;
const CONSOLE_SAVE_BYTES = 16 + 16739;

async function packaged(cartridge, bios = "geosatchel-boot.bios") {
  const result = await packageNgpc(fs.readFileSync(fixture(cartridge)), fixture(bios));
  assert.equal(result.ok, true, cartridge);
  return new Uint8Array(result.bytes);
}

// One fresh module instance with the content loaded. `run` advances whole
// frames and returns the last picture and every sample they produced.
async function boot(content) {
  const create = (await import(pathToFileURL(modulePath).href)).default;
  const module = await create();
  let picture = null;
  let samples = [];
  const host = createInProcessHost({
    createPacer,
    protocol,
    loadGlue: () => module,
    onEvent: event => {
      if (event.type === "frame") picture = Uint8Array.from(event.pixels);
      if (event.type === "audio") samples = samples.concat(Array.from(event.samples));
    },
  });
  const loaded = await host.load(content, { system, region: "ntsc" });
  assert.equal(loaded.ok, true, "load");
  let now = 0;
  const run = (frames, buttons = 0) => {
    samples = [];
    for (let frame = 0; frame < frames; frame += 1) {
      host.tick({ nowMs: now, buttons, audio: true });
      now += 1000 * loaded.fps.den / loaded.fps.num;
    }
    return { picture: Buffer.from(picture), samples: samples.length };
  };
  return { host, loaded, run };
}

async function checkReport(temp) {
  const content = path.join(temp, "boot.pkg");
  const input = path.join(temp, "input.txt");
  fs.writeFileSync(content, await packaged("boot-witness.ngc"));
  fs.writeFileSync(input, "20-40 right+a\n");
  const child = spawnSync(process.execPath, [fp, "run", "--system", "ngpc", "--module", modulePath,
    "--content", content, "--frames", "60", "--repeat", "2", "--input", input], { encoding: "utf8" });
  assert.equal(child.status, 0, child.stdout + child.stderr);
  const report = JSON.parse(child.stdout);
  assert.equal(report.ok, true);
  assert.deepEqual(report.core, {
    coreId: core.core,
    coreVersion: core.version,
    buildId: core.buildId,
    profileId: core.profiles[0],
    configurationId: core.configurations[0],
    apiRevision: core.apiRevision,
    behaviourRevision: core.behaviorRevision,
  });
  assert.deepEqual(report.geometry, { width: 160, height: 152, parNum: 1, parDen: 1 });
  assert.equal(report.audio.silent, false);
  assert.equal(report.battery.status, "pass");
  assert.equal(report.battery.identity, "geosatchel-ngpc-save-v1");
  assert.equal(report.state.status, "unsupported", "save states must stay off");
  assert.equal(report.determinism.status, "pass");
}

// The whole flash of the largest cartridge fits the module's save buffer.
async function checkExtents() {
  for (const [cartridge, bytes] of [["progress-witness.ngc", 512 * 1024],
    ["progress-32mbit-witness.ngc", 4 * 1024 * 1024]]) {
    const { host, loaded } = await boot(await packaged(cartridge));
    assert.equal(loaded.media.extent, bytes + CONSOLE_SAVE_BYTES, cartridge);
    host.close();
  }
}

async function checkSaveRoundTrip() {
  const content = await packaged("progress-witness.ngc");
  const first = await boot(content);
  assert.equal(first.run(2).picture[0], 0, "progress starts empty");
  assert.equal(first.run(2, A).picture[0], 255, "A records progress");
  const save = first.host.copyMedia();
  assert.equal(save.identity, "geosatchel-ngpc-save-v1");
  first.host.close();

  const second = await boot(content);
  assert.equal(second.host.importMedia(save.bytes).status, 0, "import before the first frame");
  assert.equal(second.run(2).picture[0], 255, "progress is restored");
  second.host.close();

  const unknown = Uint8Array.from(save.bytes);
  unknown[4] = 2;
  const third = await boot(content);
  assert.notEqual(third.host.importMedia(unknown).status, 0, "an unknown save version is refused");
  third.host.close();
}

// A cartridge with no save starts from the console state saved under the same
// BIOS: the player's own seed, imported by the real core before the first frame.
async function checkConsoleSeed() {
  const bios = "console-witness.bios";
  const first = await boot(await packaged("console-witness.ngc", bios));
  first.run(120);
  const record = ngpcConsole(first.host.copyMedia().bytes);
  assert.ok(record, "the save carries a console state");
  first.host.close();

  const cartridge = fs.readFileSync(fixture("progress-witness.ngc"));
  const second = await boot(await packaged("progress-witness.ngc", bios));
  const seed = ngpcSeed(record, cartridge);
  assert.equal(second.host.importMedia(seed).status, 0, "the seed imports before the first frame");
  const copied = second.host.copyMedia().bytes;
  assert.deepEqual(Buffer.from(copied), Buffer.from(seed), "the console state and new cartridge are held");
  second.host.close();
}

async function main() {
  const temp = fs.mkdtempSync(path.join(os.tmpdir(), "lf-ngpc-module-"));
  try {
    await checkReport(temp);
    await checkExtents();
    await checkSaveRoundTrip();
    await checkConsoleSeed();
  } finally {
    fs.rmSync(temp, { recursive: true, force: true });
  }
  console.log(`PASS ${core.core} ${core.version} module`);
}

await main();
