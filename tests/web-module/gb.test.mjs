// SPDX-License-Identifier: Apache-2.0
// Game Boy and Game Boy Color in the player, with the built module and
// project-authored cartridges: which system a file plays as, battery saves that
// come back, save states only without a battery, and refusals that say why.
//
// Needs the module: scripts/build-web-gabbaboy.sh. LF_GB_MODULE names its
// folder; without it the release build's folder is used if present.
import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { join, resolve } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import { createSaveRecord, saveKey, sha256Hex } from "../../examples/browser-player/saves.mjs";
import { CGB_MBC5_2MIB, gbRom } from "../../scripts/lib/gb-fixtures.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { ROOT } from "./fixtures.mjs";

const named = process.env.LF_GB_MODULE;
const folder = named ? resolve(named) : join(ROOT, "build/browser-player/gabbaboy");
// A folder that was named must hold the module; only the default may be absent.
const skip = !named && !existsSync(join(folder, "libfuturo-gb.mjs"))
  && "build the module first: scripts/build-web-gabbaboy.sh";

const url = name => new URL(name, new URL("../../examples/browser-player/", import.meta.url)).href;
const asset = { module: "libfuturo-gb.mjs", wasm: "libfuturo-gb.wasm" };
const files = {
  saveRules: url("saves.mjs"),
  pacing: url("pacing.mjs"),
  coreProtocol: url("core-protocol.mjs"),
  host: url("in-process-host.mjs"),
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
  gb: asset,
  gbc: asset,
};

const asFile = (name, bytes) =>
  ({ name, size: bytes.length, arrayBuffer: async () => bytes.slice().buffer });

function makeStore() {
  const entries = new Map();
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  return {
    entries, keyOf,
    async read(key) { return structuredClone(entries.get(keyOf(key)) ?? null); },
    async write(key, record, expectedRevision) {
      if ((entries.get(keyOf(key))?.revision ?? null) !== (expectedRevision ?? null)) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      entries.set(keyOf(key), structuredClone(record));
      return { status: "saved", revision: record.revision };
    },
  };
}

function open(store = makeStore()) {
  const page = installPage();
  const held = new Set();
  const player = createPlayer(page.canvas, {
    assetBase: pathToFileURL(`${folder}/`).href,
    files,
    saveStore: store,
    saveLock: async name => {
      if (held.has(name)) return null;
      held.add(name);
      return { release: () => held.delete(name) };
    },
    legacyIndexedDB: null,
    saveIntervalMs: 1e9,
  });
  return { page, player, store };
}

async function play(session, name, rom) {
  const result = await session.player.load(asFile(name, rom));
  await settle();
  session.page.ticks(30);
  await settle();
  return result;
}

const rows = store => [...store.entries.values()].filter(row => row.kind === "battery");

// Two visits with one store: the first writes a save, the second is given it
// back and the cartridge counts its second boot.
async function twoVisits(name, rom, system, saveFormat, extent) {
  const store = makeStore();
  const first = open(store);
  const fresh = await play(first, name, rom);
  assert.equal(fresh.system, system);
  assert.equal(fresh.saveState, "fresh");
  assert.deepEqual(await first.player.flushSave(), { ok: true });
  const [written] = rows(store);
  assert.equal(written.saveFormat, saveFormat);
  assert.equal(written.payload.length, extent);
  assert.equal(written.payload[0], 0, "first boot");
  assert.equal((await first.player.captureState()).code, "unsupported", "save states stay off");
  first.player.destroy();
  await settle();

  const second = open(store);
  const again = await play(second, name, rom);
  assert.equal(again.saveState, "restored");
  assert.deepEqual(await second.player.flushSave(), { ok: true });
  assert.equal(rows(store)[0].payload[0], 1, "the cartridge read its save");
  second.player.destroy();
  await settle();
}

test("a CGB-only MBC5 2 MiB cartridge with 32 KiB of RAM plays and saves", { skip }, async () => {
  const rom = gbRom(CGB_MBC5_2MIB);
  assert.deepEqual([rom[0x143], rom[0x147], rom.length, rom[0x149]], [0xc0, 0x1b, 2 * 1024 * 1024, 3]);
  await twoVisits("fixture.gbc", rom, "gbc", "gb-cgb-mbc5-battery-v1", 32768);
});

test("a CGB-only cartridge named .gb still runs as Game Boy Color", { skip }, async () => {
  await twoVisits("fixture.gb", gbRom(CGB_MBC5_2MIB), "gbc", "gb-cgb-mbc5-battery-v1", 32768);
});

test("a Game Boy cartridge's save comes back", { skip }, async () => {
  await twoVisits("fixture.gb", gbRom({ type: 0x03, ramCode: 2, blink: true }), "gb",
    "gb-dmg-mbc1-battery-v1", 8192);
});

test("a cartridge with a clock keeps its save", { skip }, async () => {
  await twoVisits("fixture.gb", gbRom({ type: 0x10, ramCode: 3 }), "gb",
    "gb-dmg-mbc3-rtc-v1", 32768 + 21);
});

test("a battery-free cartridge takes save states and writes no save", { skip }, async () => {
  for (const [name, system, options] of [["fixture.gb", "gb", { blink: true }],
    ["fixture.gbc", "gbc", { cgb: 0xc0, blink: true }]]) {
    const session = open();
    const result = await play(session, name, gbRom(options));
    assert.equal(result.system, system);
    assert.equal(result.saveState, "none");
    const state = await session.player.captureState();
    assert.equal(state.ok, true, name);
    session.page.ticks(10);
    assert.equal((await session.player.restoreState(state.bytes)).ok, true, name);
    assert.equal(session.store.entries.size, 0);
    session.player.destroy();
    await settle();
  }
});

test("unsupported cartridges are refused and say why", { skip }, async () => {
  const general = "this Game Boy cartridge type is not supported";
  const session = open();
  for (const [label, rom, detail] of [
    ["MBC7", gbRom({ cgb: 0xc0, type: 0x22 }), "MBC7 (0x22) requires tilt controls and EEPROM support"],
    ["rumble", gbRom({ type: 0x1e, ramCode: 3 }), general],
    ["MBC6", gbRom({ type: 0x20 }), general],
    ["128 KiB of battery RAM", gbRom({ type: 0x1b, ramCode: 4 }), general],
  ]) {
    await assert.rejects(session.player.load(asFile("fixture.gbc", rom)),
      error => error.detail === detail, label);
  }
  assert.equal(session.store.entries.size, 0);
  session.player.destroy();
});

// Saves written by development builds before the gb- names.
test("an earlier development save is refused and left as it was", { skip }, async () => {
  const rom = gbRom({ type: 0x03, ramCode: 2 });
  const store = makeStore();
  const key = saveKey("libfuturo", await sha256Hex(rom));
  const earlier = await createSaveRecord({
    key, payload: new Uint8Array(8192).fill(5), saveFormat: "gabbaboy-dmg-mbc1-battery-v1",
    extentBytes: 8192,
  });
  await store.write(key, earlier, null);
  const stored = await store.read(key);

  const session = open(store);
  const result = await play(session, "fixture.gb", rom);
  assert.equal(result.saveState, "refused");
  await session.player.flushSave();
  session.player.destroy();
  await settle();
  assert.deepEqual(await store.read(key), stored);
});
