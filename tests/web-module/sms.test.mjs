// SPDX-License-Identifier: Apache-2.0
// Master System and Game Gear in the player, with the built module and generated
// cartridges: which system a file plays as, battery saves that come back, no
// save states, and refusals that say why.
//
// Needs the module: scripts/build-web-cogmaster.sh. LF_SMS_MODULE names its
// folder; without it the release build's folder is used if present.
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import { createSaveRecord, saveKey, sha256Hex } from "../../examples/browser-player/saves.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { ROOT } from "./fixtures.mjs";

const named = process.env.LF_SMS_MODULE;
const folder = named ? resolve(named) : join(ROOT, "build/browser-player/cogmaster");
// A folder that was named must hold the module; only the default may be absent.
const skip = !named && !existsSync(join(folder, "libfuturo-sms.mjs"))
  && "build the module first: scripts/build-web-cogmaster.sh";

const url = name => new URL(name, new URL("../../examples/browser-player/", import.meta.url)).href;
const asset = { module: "libfuturo-sms.mjs", wasm: "libfuturo-sms.wasm" };
const files = {
  saveRules: url("saves.mjs"),
  pacing: url("pacing.mjs"),
  coreProtocol: url("core-protocol.mjs"),
  host: url("in-process-host.mjs"),
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
  sms: asset,
  gg: asset,
};

// The generated, MIT-licensed battery cartridges the native tests use. Each boot
// adds one to the counter in its save.
const generated = name => new Uint8Array(
  readFileSync(join(ROOT, "tests/installed-consumer/fixtures", name)));
const BATTERY = {
  sms: { file: "cogmaster-v0.22.0-battery.sms", format: "sms-sega-sram-v1", extent: 32768,
    counterAt: 2 },
  gg: { file: "cogmaster-v0.22.0-eeprom.gg", format: "gg-sega-eeprom-v1", extent: 128,
    counterAt: 2 },
};

// A cartridge that only loops: no mapper writes, so nothing to save.
function idleRom() {
  const rom = new Uint8Array(32768);
  rom.set([0x18, 0xfe]); // JR -2
  return rom;
}

// A Game Gear header: signature, then region 6 and the 8 KiB size code.
function gameGearRegionRom() {
  const rom = new Uint8Array(8192);
  rom.set(new TextEncoder().encode("TMR SEGA"), 0x1ff0);
  rom[0x1fff] = 0x6a;
  return rom;
}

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
  session.page.ticks(60);
  await settle();
  return result;
}

const rows = store => [...store.entries.values()].filter(row => row.kind === "battery");

// Two visits with one store: the first writes a save, the second is given it
// back and the cartridge counts its second boot.
for (const [system, { file, format, extent, counterAt }] of Object.entries(BATTERY)) {
  test(`a ${system} cartridge's save comes back, without save states`, { skip }, async () => {
    const rom = generated(file);
    const store = makeStore();
    const first = open(store);
    const fresh = await play(first, `fixture.${system}`, rom);
    assert.equal(fresh.system, system);
    assert.equal(fresh.saveState, "fresh");
    assert.deepEqual(await first.player.flushSave(), { ok: true });
    const [written] = rows(store);
    assert.equal(written.saveFormat, format);
    assert.equal(written.payload.length, extent);
    assert.equal(written.payload[counterAt], 1, "first boot");
    assert.equal((await first.player.captureState()).code, "unsupported", "save states stay off");
    first.player.destroy();
    await settle();

    const second = open(store);
    const again = await play(second, `fixture.${system}`, rom);
    assert.equal(again.saveState, "restored");
    assert.deepEqual(await second.player.flushSave(), { ok: true });
    assert.equal(rows(store)[0].payload[counterAt], 2, "the cartridge read its save");
    second.player.destroy();
    await settle();
  });
}

test("a cartridge without a battery plays, with no save and no save states", { skip }, async () => {
  for (const system of ["sms", "gg"]) {
    const session = open();
    const result = await play(session, `fixture.${system}`, idleRom());
    assert.equal(result.system, system);
    assert.equal(result.saveState, "none");
    assert.equal((await session.player.captureState()).code, "unsupported", system);
    assert.equal(session.store.entries.size, 0);
    session.player.destroy();
    await settle();
  }
});

test("a Game Gear region cartridge named .sms is refused and says why", { skip }, async () => {
  const session = open();
  await assert.rejects(session.player.load(asFile("fixture.sms", gameGearRegionRom())),
    error => error.detail === "this cartridge type is not supported");
  assert.equal(session.store.entries.size, 0);
  session.player.destroy();
});

// Saves written by development builds before the sms- and gg- names.
test("an earlier development save is refused and left as it was", { skip }, async () => {
  for (const [system, { file, format, extent }] of Object.entries(BATTERY)) {
    const rom = generated(file);
    const store = makeStore();
    const key = saveKey("libfuturo", await sha256Hex(rom));
    const earlier = await createSaveRecord({
      key, payload: new Uint8Array(extent).fill(5), saveFormat: `cogmaster-${format}`,
      extentBytes: extent,
    });
    await store.write(key, earlier, null);
    const stored = await store.read(key);

    const session = open(store);
    const result = await play(session, `fixture.${system}`, rom);
    assert.equal(result.saveState, "refused", system);
    await session.player.flushSave();
    session.player.destroy();
    await settle();
    assert.deepEqual(await store.read(key), stored, system);
  }
});
