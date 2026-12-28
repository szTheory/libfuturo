#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// Headless check of the built Game Boy and Game Boy Color module against
// project-authored cartridges (scripts/lib/gb-fixtures.mjs), through the
// player's in-process host and `fp run`.
//   scripts/build-web-gabbaboy.sh DIR && node scripts/check-gb-module.mjs DIR
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

import * as protocol from "../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../examples/browser-player/in-process-host.mjs";
import { SYSTEMS } from "../examples/browser-player/libfuturo-player.mjs";
import { CGB_MBC5_2MIB, gbRom } from "./lib/gb-fixtures.mjs";

const fp = fileURLToPath(new URL("fp", import.meta.url));

const folder = process.argv[2];
if (!folder) {
  console.error("Usage: scripts/check-gb-module.mjs <build folder>");
  process.exit(2);
}
const modulePath = path.resolve(folder, "libfuturo-gb.mjs");
const core = JSON.parse(fs.readFileSync(path.resolve(folder, "core.json"), "utf8"));

// One fresh module instance. `run` advances whole frames, one per tick, and
// returns the last picture. A stopped core fails the check.
async function boot(name, content) {
  const create = (await import(pathToFileURL(modulePath).href)).default;
  const module = await create();
  let picture = null;
  let stopped = false;
  const host = createInProcessHost({
    createPacer: () => ({ framesDue: () => 1, nextDeadline: () => 0, reset() {} }),
    protocol,
    loadGlue: () => module,
    onEvent: event => {
      if (event.type === "frame") picture = Uint8Array.from(event.pixels);
      if (event.type === "stopped") stopped = true;
    },
  });
  const loaded = await host.load(content, { system: { name, ...SYSTEMS[name] }, region: "ntsc" });
  let frame = 0;
  const run = (frames, buttons = 0) => {
    for (let count = 0; count < frames; count += 1, frame += 1) {
      host.tick({ nowMs: frame, buttons, audio: true });
      assert.equal(stopped, false, `the core stopped at frame ${frame}`);
    }
    return picture;
  };
  return { host, loaded, run };
}

// The fixtures paint the whole screen one colour; this returns it.
function colour(picture) {
  const first = picture.subarray(0, 4);
  for (let at = 4; at < picture.length; at += 4) {
    assert.deepEqual(picture.subarray(at, at + 4), first, "the screen is one colour");
  }
  return Array.from(first.subarray(0, 3));
}
const strongest = rgb => "rgb"[rgb.indexOf(Math.max(...rgb))];
const brightness = rgb => rgb[0] + rgb[1] + rgb[2];

function fpRun(temp, name, rom, extra = []) {
  const content = path.join(temp, "fixture.gb");
  fs.writeFileSync(content, rom);
  const child = spawnSync(process.execPath, [fp, "run", "--system", name, "--module", modulePath,
    "--content", content, "--frames", "90", "--repeat", "2", ...extra], { encoding: "utf8" });
  assert.equal(child.status, 0, child.stdout + child.stderr);
  const report = JSON.parse(child.stdout);
  assert.equal(report.ok, true);
  return report;
}

// Identity as recorded in core.json, picture shape, sound, determinism and save
// states, which only cartridges without a battery get.
function checkReports(temp) {
  for (const [name, options, profile, behaviour] of [
    ["gb", { blink: true }, 0, core.behaviorRevision],
    ["gbc", { cgb: 0xc0, blink: true }, 1, 3],
  ]) {
    const report = fpRun(temp, name, gbRom(options));
    assert.deepEqual(report.core, {
      coreId: core.core,
      coreVersion: core.version,
      buildId: core.buildId,
      profileId: core.profiles[profile],
      configurationId: core.configurations[profile],
      apiRevision: core.apiRevision,
      behaviourRevision: behaviour,
    }, name);
    assert.deepEqual(report.geometry, { width: 160, height: 144, parNum: 1, parDen: 1 });
    assert.equal(report.audio.silent, false, name);
    assert.equal(report.battery.status, "unsupported", name);
    assert.equal(report.state.status, "pass", `${name} save state round trip`);
    assert.equal(report.determinism.status, "pass", name);
  }
}

// Every battery shape the module admits: what it saves, how large, and that a
// second session finds it again.
const BATTERY_SHAPES = [
  ["gbc", CGB_MBC5_2MIB, "gb-cgb-mbc5-battery-v1", 32768, { banks: 4, lastRomByte: 0x7f }],
  ["gbc", { cgb: 0x80, type: 0x03, ramCode: 2 }, "gb-cgb-mbc1-battery-v1", 8192, { banks: 1 }],
  ["gb", { type: 0x03, ramCode: 2, blink: true }, "gb-dmg-mbc1-battery-v1", 8192, { banks: 1 }],
  ["gb", { type: 0x1b, ramCode: 3 }, "gb-dmg-mbc5-battery-v1", 32768, { banks: 4 }],
  ["gb", { type: 0x06 }, "gb-dmg-mbc2-battery-v1", 512, { nibbles: true }],
  ["gb", { type: 0x13, ramCode: 3 }, "gb-dmg-mbc3-battery-v1", 32768, { banks: 4 }],
  ["gb", { type: 0x10, ramCode: 3 }, "gb-dmg-mbc3-rtc-v1", 32768 + 21, { banks: 4 }],
];

async function checkBattery(temp, name, options, identity, extent, save) {
  const label = `${name} ${identity}`;
  const rom = gbRom(options);
  const report = fpRun(temp, name, rom);
  assert.equal(report.battery.status, "pass", label);
  assert.equal(report.battery.identity, identity, label);
  assert.equal(report.battery.bytes, extent, label);
  assert.equal(report.state.status, "unsupported", `${label}: save states must stay off`);
  assert.equal(report.determinism.status, "pass", label);

  const count = byte => (save.nibbles ? byte & 0x0f : byte);
  const first = await boot(name, rom);
  assert.equal(first.loaded.ok, true, label);
  assert.equal(first.loaded.media.extent, extent, label);
  const idle = colour(first.run(8));
  const held = colour(first.run(8, SYSTEMS[name].bits.a));
  assert.notDeepEqual(held, idle, `${label}: a button press reaches the game`);
  const written = first.host.copyMedia();
  assert.equal(written.identity, identity, label);
  assert.equal(count(written.bytes[0]), 0, `${label}: first boot`);
  for (let bank = 0; bank < (save.banks ?? 0); bank += 1) {
    assert.equal(written.bytes[bank * 8192 + 0x1fff], 0xa0 | bank, `${label}: RAM bank ${bank}`);
  }
  if (save.lastRomByte !== undefined) {
    assert.equal(written.bytes[1], save.lastRomByte, `${label}: the last ROM bank is mapped`);
  }
  first.host.close();

  const second = await boot(name, rom);
  assert.equal(second.host.importMedia(written.bytes).status, 0, `${label}: import before the first frame`);
  const reloaded = colour(second.run(8));
  assert.notDeepEqual(reloaded, idle, `${label}: the game sees its save`);
  assert.equal(count(second.host.copyMedia().bytes[0]), 1, `${label}: second boot`);
  second.host.close();

  const third = await boot(name, rom);
  const short = written.bytes.slice(0, written.bytes.length - 1);
  assert.notEqual(third.host.importMedia(short).status, 0, `${label}: a short save is refused`);
  third.host.close();
  return { idle, held, reloaded };
}

async function checkScreens() {
  const dmg = { type: 0x03, ramCode: 2 };
  const seen = [];
  for (const boots of [0, 1]) {
    const machine = await boot("gb", gbRom(dmg));
    if (boots) {
      const save = new Uint8Array(8192);
      assert.equal(machine.host.importMedia(save).status, 0);
    }
    seen[boots] = colour(machine.run(8));
    seen[boots + 2] = colour(machine.run(8, SYSTEMS.gb.bits.a));
    machine.host.close();
  }
  const levels = seen.map(brightness);
  assert.deepEqual(levels, [...levels].sort((left, right) => right - left), "four shades, light to dark");
  assert.equal(new Set(levels).size, 4, "four distinct shades");
}

async function checkTimerOnly() {
  const machine = await boot("gb", gbRom({ type: 0x0f }));
  assert.equal(machine.loaded.ok, true, "timer-only cartridge");
  machine.run(4);
  const save = machine.host.copyMedia();
  assert.equal(save.identity, "gb-dmg-mbc3-rtc-v1");
  assert.equal(save.extent, 21);
  machine.host.close();
}

async function checkRefusals() {
  const badChecksum = gbRom();
  badChecksum[0x14d] ^= 1;
  for (const [label, rom] of [
    ["MBC7", gbRom({ cgb: 0xc0, type: 0x22 })],
    ["MBC6", gbRom({ type: 0x20 })],
    ["rumble", gbRom({ type: 0x1c })],
    ["rumble with battery", gbRom({ type: 0x1e, ramCode: 3 })],
    ["128 KiB of battery RAM", gbRom({ type: 0x1b, ramCode: 4 })],
    ["64 KiB of battery RAM", gbRom({ type: 0x1b, ramCode: 5 })],
    ["battery RAM without a mapper", gbRom({ type: 0x09, ramCode: 2 })],
    ["a wrong header checksum", badChecksum],
    ["a truncated image", gbRom({ type: 0x1b, romCode: 1, ramCode: 2 }).slice(0, 0x8000)],
  ]) {
    for (const name of ["gb", "gbc"]) {
      const machine = await boot(name, rom);
      assert.equal(machine.loaded.ok, false, `${name}: ${label} is refused`);
      machine.host.close();
    }
  }
}

async function main() {
  const temp = fs.mkdtempSync(path.join(os.tmpdir(), "lf-gb-module-"));
  try {
    checkReports(temp);
    for (const [name, options, identity, extent, save] of BATTERY_SHAPES) {
      const screens = await checkBattery(temp, name, options, identity, extent, save);
      if (name === "gbc") {
        assert.equal(strongest(screens.idle), "b", "first boot is blue");
        assert.equal(strongest(screens.held), "r", "A turns it red");
        assert.equal(strongest(screens.reloaded), "g", "a restored save is green");
      }
      console.log(`ok ${name} ${identity} ${extent} bytes`);
    }
    await checkScreens();
    await checkTimerOnly();
    await checkRefusals();
  } finally {
    fs.rmSync(temp, { recursive: true, force: true });
  }
  console.log(`PASS ${core.core} ${core.version} module`);
}

await main();
