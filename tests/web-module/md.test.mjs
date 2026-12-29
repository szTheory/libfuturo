// SPDX-License-Identifier: Apache-2.0
// Mega Drive / Genesis in the player, with the built module and cartridges made
// here: NTSC cartridges play, battery saves come back and are never rolled back
// by a save state, and refusals say why.
//
// Needs the module: scripts/build-web-genewhip.sh. LF_MD_MODULE names its
// folder; without it the release build's folder is used if present.
import assert from "node:assert/strict";
import { existsSync } from "node:fs";
import { join, resolve } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { ROOT } from "./fixtures.mjs";

const named = process.env.LF_MD_MODULE;
const folder = named ? resolve(named) : join(ROOT, "build/browser-player/genewhip");
// A folder that was named must hold the module; only the default may be absent.
const skip = !named && !existsSync(join(folder, "libfuturo-md.mjs"))
  && "build the module first: scripts/build-web-genewhip.sh";

const url = name => new URL(name, new URL("../../examples/browser-player/", import.meta.url)).href;
const files = {
  saveRules: url("saves.mjs"),
  pacing: url("pacing.mjs"),
  coreProtocol: url("core-protocol.mjs"),
  host: url("in-process-host.mjs"),
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
  md: { module: "libfuturo-md.mjs", wasm: "libfuturo-md.wasm" },
};

// An original cartridge: vectors, a header and a few 68000 instructions. With a
// battery, each boot adds one to the first word of its save.
function cartridge({ battery = false, region = "U", sram = [0xe0, 0x20, 0x200000, 0x201fff] } = {}) {
  const rom = new Uint8Array(2048);
  const view = new DataView(rom.buffer);
  const text = (at, value) => rom.set(new TextEncoder().encode(value), at);
  view.setUint32(0, 0x00ffff00); // stack
  view.setUint32(4, 0x200); // entry
  text(0x100, "SEGA MEGA DRIVE ");
  text(0x1f0, region.padEnd(16, " "));
  if (battery) {
    text(0x1b0, "RA");
    rom.set(sram.slice(0, 2), 0x1b2);
    view.setUint32(0x1b4, sram[2]);
    view.setUint32(0x1b8, sram[3]);
  }
  const code = battery ? [
    0x13fc, 0x0001, 0x00a1, 0x30f1, // MOVE.B #1,$A130F1: map the save memory
    0x3039, 0x0020, 0x0000, //         MOVE.W $200000,D0
    0x5240, //                         ADDQ.W #1,D0
    0x33c0, 0x0020, 0x0000, //         MOVE.W D0,$200000
    0x60fe, //                         BRA.S *
  ] : [0x60fe];
  code.forEach((word, index) => view.setUint16(0x200 + index * 2, word));
  return rom;
}

const asFile = (name, bytes) =>
  ({ name, size: bytes.length, arrayBuffer: async () => bytes.slice().buffer });

function makeStore() {
  const entries = new Map();
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  return {
    entries,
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

async function play(session, name, rom, options) {
  const result = await session.player.load(asFile(name, rom), options);
  await settle();
  session.page.ticks(30);
  await settle();
  return result;
}

const rows = store => [...store.entries.values()].filter(row => row.kind === "battery");

test("a cartridge without a battery plays .md and .gen, with save states", { skip }, async () => {
  for (const name of ["plain.md", "plain.gen"]) {
    const session = open();
    const result = await play(session, name, cartridge());
    assert.equal(result.system, "md", name);
    assert.equal(result.region, "ntsc");
    assert.equal(result.saveState, "none");
    assert.equal(result.provenance.configurationId, "genewhip-va3-ntsc-u-linear");
    assert.deepEqual([result.geometry.width, result.geometry.height], [320, 224]);
    const state = await session.player.captureState();
    assert.equal(state.ok, true, JSON.stringify(state));
    assert.equal(rows(session.store).length, 0);
    session.player.destroy();
    await settle();
  }
});

test("a battery save comes back, and no save state can roll it back", { skip }, async () => {
  const rom = cartridge({ battery: true });
  const store = makeStore();
  for (const [visit, saveState] of [[1, "fresh"], [2, "restored"], [3, "restored"]]) {
    const session = open(store);
    const result = await play(session, "battery.md", rom);
    assert.equal(result.saveState, saveState, `visit ${visit}`);
    assert.equal(result.saveFormat, "genewhip-sram8k-v1");
    assert.equal((await session.player.captureState()).code, "unsupported");
    assert.deepEqual(await session.player.flushSave(), { ok: true });
    session.player.destroy();
    await settle();
    const [record] = rows(store);
    assert.equal(record.payload.length, 8192);
    assert.equal(record.payload[1], visit, `visit ${visit}`);
  }
});

test("European cartridges and other save layouts are refused", { skip }, async () => {
  const session = open();
  await assert.rejects(session.player.load(asFile("pal.md", cartridge({ region: "E" }))),
    error => error.detail === "Mega Drive PAL");
  await assert.rejects(session.player.load(asFile("odd.md",
    cartridge({ battery: true, sram: [0xf8, 0x20, 0x200001, 0x203fff] }))),
    error => error.detail === "this cartridge type is not supported");
  session.player.destroy();
});

test("a PAL region choice does not apply to this NTSC core", { skip }, async () => {
  const session = open();
  const result = await play(session, "plain.md", cartridge(), { region: "pal" }).catch(error => error);
  assert.equal(result.region ?? "refused", "ntsc", String(result.detail ?? result.message ?? ""));
  session.player.destroy();
});
