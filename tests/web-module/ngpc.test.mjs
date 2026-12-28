// SPDX-License-Identifier: Apache-2.0
// Neo Geo Pocket Color saves in the player: a new cartridge starts from the
// console last saved under the same BIOS, an existing save is never replaced,
// and routine writes follow real changes rather than the ticking clock. Every
// byte is generated; no BIOS, cartridge or module is needed.
import assert from "node:assert/strict";
import test from "node:test";

import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import {
  consoleKey, createSaveRecord, ngpcConsole, ngpcSeed, NGPC_CONSOLE_FORMAT,
  NGPC_CONSOLE_SAVE_BYTES, saveKey, sha256Hex,
} from "../../examples/browser-player/saves.mjs";
import { installPage, settle } from "./fake-dom.mjs";

const url = name => new URL(name, new URL("../../examples/browser-player/", import.meta.url)).href;
const assetBase = new URL("fake-glue/", import.meta.url).href;
const files = {
  saveRules: url("saves.mjs"),
  pacing: url("pacing.mjs"),
  coreProtocol: url("core-protocol.mjs"),
  host: url("in-process-host.mjs"),
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
  ngpc: { module: "libfuturo-ngpc.mjs", wasm: "libfuturo-ngpc.wasm" },
};
const CART_BYTES = 1024;
const EXTENT = NGPC_CONSOLE_SAVE_BYTES + CART_BYTES;

const cartridge = mark => new Uint8Array(CART_BYTES).fill(mark);

// The package the desktop shell builds.
function packageOf(mark, bios = 1) {
  const bytes = new Uint8Array(16 + 65536 + CART_BYTES);
  bytes.set([..."GSPK"].map(letter => letter.charCodeAt(0)));
  const view = new DataView(bytes.buffer);
  view.setUint32(4, 1, true);
  view.setUint32(8, 65536, true);
  view.setUint32(12, CART_BYTES, true);
  bytes.fill(bios, 16, 16 + 65536);
  bytes.set(cartridge(mark), 16 + 65536);
  return bytes;
}

const asFile = (name, bytes) =>
  ({ name, size: bytes.length, arrayBuffer: async () => bytes.slice().buffer });

function makeStore() {
  const entries = new Map();
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  const writes = [];
  return {
    entries, writes, keyOf,
    async read(key) { return structuredClone(entries.get(keyOf(key)) ?? null); },
    async write(key, record, expectedRevision) {
      if ((entries.get(keyOf(key))?.revision ?? null) !== (expectedRevision ?? null)) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      writes.push({ key, record });
      entries.set(keyOf(key), structuredClone(record));
      return { status: "saved", revision: record.revision };
    },
  };
}

function open(store = makeStore(), { saveIntervalMs = 1e9 } = {}) {
  const page = installPage();
  globalThis.fakeNgpc = {};
  const held = new Set();
  const player = createPlayer(page.canvas, {
    assetBase,
    files,
    saveStore: store,
    saveLock: async name => {
      if (held.has(name)) return null;
      held.add(name);
      return { release: () => held.delete(name) };
    },
    legacyIndexedDB: null,
    saveIntervalMs,
  });
  return { page, player, store };
}

async function play(session, mark, bios = 1) {
  const result = await session.player.load(asFile("game.ngc", packageOf(mark, bios)));
  await settle();
  return result;
}

// The guest changes something the core reports. Like the real module, nothing
// tells the player until it next copies the save.
async function change(session, edit) {
  edit(fakeNgpc.media);
  fakeNgpc.generation += 1;
  session.page.ticks(3);
  await settle();
}

// First-time setup: the console state becomes valid and holds `value`.
const setUp = value => media => {
  media[8] = 1;
  media.fill(value, 16, NGPC_CONSOLE_SAVE_BYTES);
};

const rowsOf = (store, kind) => [...store.entries.values()].filter(row => row.kind === kind);

test("only a version 1 save with a console state yields one", () => {
  const save = new Uint8Array(EXTENT);
  save.set([..."GSSV"].map(letter => letter.charCodeAt(0)));
  save[4] = 1;
  assert.equal(ngpcConsole(save), null, "no console state stored");
  save[8] = 1;
  assert.equal(ngpcConsole(save).length, NGPC_CONSOLE_SAVE_BYTES);
  assert.equal(ngpcConsole(save.subarray(0, NGPC_CONSOLE_SAVE_BYTES - 1)), null);
  const unknown = Uint8Array.from(save);
  unknown[4] = 2;
  assert.equal(ngpcConsole(unknown), null);
  assert.equal(ngpcSeed(unknown, cartridge(1)), null);
  const foreign = Uint8Array.from(save);
  foreign[0] = 0;
  assert.equal(ngpcConsole(foreign), null);
});

test("a seed is the console state with the new cartridge as its flash", () => {
  const save = new Uint8Array(EXTENT + 512);
  save.set([..."GSSV"].map(letter => letter.charCodeAt(0)));
  save[4] = 1;
  save[8] = 1;
  save.fill(7, 16, NGPC_CONSOLE_SAVE_BYTES);
  const seed = ngpcSeed(ngpcConsole(save), cartridge(9));
  assert.equal(seed.length, EXTENT);
  assert.deepEqual(seed.subarray(0, 12), save.subarray(0, 12));
  assert.equal(new DataView(seed.buffer).getUint32(12, true), CART_BYTES);
  assert.deepEqual(seed.subarray(16, NGPC_CONSOLE_SAVE_BYTES), save.subarray(16, NGPC_CONSOLE_SAVE_BYTES));
  assert.deepEqual(seed.subarray(NGPC_CONSOLE_SAVE_BYTES), cartridge(9));
});

test("a cartridge with no save starts from the console last saved under the same BIOS", async () => {
  const session = open();
  await play(session, 2);
  assert.equal(fakeNgpc.imports.length, 0, "nothing to start from yet");
  await change(session, setUp(7));
  assert.deepEqual(await session.player.flushSave(), { ok: true });
  const [remembered] = rowsOf(session.store, "console");
  assert.equal(remembered.saveFormat, NGPC_CONSOLE_FORMAT);
  assert.equal(remembered.payload.length, NGPC_CONSOLE_SAVE_BYTES);
  assert.equal(remembered.contentSha256, await sha256Hex(packageOf(2).subarray(16, 16 + 65536)));

  const result = await play(session, 3);
  assert.equal(result.saveState, "fresh");
  assert.equal(fakeNgpc.imports.length, 1);
  assert.deepEqual(fakeNgpc.imports[0], ngpcSeed(remembered.payload, cartridge(3)));

  await play(session, 4, 5);
  assert.equal(fakeNgpc.imports.length, 1, "another BIOS has its own console");
  session.player.destroy();
});

test("an existing save is never replaced by the console", async () => {
  const session = open();
  await play(session, 2);
  await change(session, setUp(7));
  await session.player.flushSave();

  const saved = new Uint8Array(EXTENT);
  saved.set([..."GSSV"].map(letter => letter.charCodeAt(0)));
  saved[4] = 1;
  saved.fill(3, NGPC_CONSOLE_SAVE_BYTES);
  const key = saveKey("libfuturo", await sha256Hex(packageOf(3)));
  await session.store.write(key, await createSaveRecord({
    key, payload: saved, saveFormat: "geosatchel-ngpc-save-v1", extentBytes: EXTENT,
  }), null);

  const result = await play(session, 3);
  assert.equal(result.saveState, "restored");
  assert.equal(fakeNgpc.imports.length, 1);
  assert.deepEqual(fakeNgpc.imports[0], saved);
  session.player.destroy();
});

test("a damaged console record starts the cartridge fresh", async () => {
  const session = open();
  const bios = await sha256Hex(packageOf(2).subarray(16, 16 + 65536));
  const state = new Uint8Array(NGPC_CONSOLE_SAVE_BYTES);
  state.set([..."GSSV"].map(letter => letter.charCodeAt(0)));
  state[4] = 1;
  state[8] = 1;
  const key = consoleKey("libfuturo", bios);
  const record = await createSaveRecord({
    key, payload: state, saveFormat: NGPC_CONSOLE_FORMAT, extentBytes: state.length,
  });
  record.payload[100] = 1;
  await session.store.write(key, record, null);

  const result = await play(session, 2);
  assert.equal(result.saveState, "fresh");
  assert.equal(fakeNgpc.imports.length, 0);
  session.player.destroy();
});

test("routine writes follow real changes and leaving writes the latest clock", async () => {
  const session = open();
  await play(session, 2);
  await change(session, setUp(7));
  await session.player.flushSave();
  const written = () => session.store.writes.filter(write => write.key.kind === "battery").length;
  assert.equal(written(), 1);

  // The clock ticks: the bytes differ, the generation does not move. Nothing is
  // written, and the save the player would export is still current.
  fakeNgpc.media[200] += 1;
  assert.deepEqual(await session.player.flushSave(), { skipped: true });
  assert.equal(written(), 1);
  assert.equal(session.player.exportSave().bytes[200], 8);

  await session.player.drainSave();
  assert.equal(written(), 2);
  const [row] = rowsOf(session.store, "battery");
  assert.equal(row.payload[200], 8);
  assert.equal(rowsOf(session.store, "console")[0].payload[200], 8);
  session.player.destroy();
});

test("a slow copy is not repeated on every autosave interval", async () => {
  const session = open(makeStore(), { saveIntervalMs: 20 });
  await play(session, 2);
  fakeNgpc.copyDelayMs = 40;
  const before = fakeNgpc.copies;
  // At a 20 ms interval this would copy about six times; a 40 ms copy puts the
  // next one more than a second away.
  await new Promise(resolve => setTimeout(resolve, 400));
  const copies = fakeNgpc.copies - before;
  session.player.destroy();
  assert.ok(copies <= 2, `copied ${copies} times`);
});

test("without the desktop shell a cartridge is refused with where it can play", async () => {
  const session = open();
  delete globalThis.lfNgpcPackage;
  await assert.rejects(session.player.load(asFile("game.ngc", cartridge(1))),
    error => error.detail === "Neo Geo Pocket Color games need the FuturoPlayer desktop app");
  session.player.destroy();
});

test("a build without a core refuses that system instead of failing to start it", async () => {
  const session = open();
  const megaDrive = new Uint8Array(512);
  megaDrive.set([..."SEGA"].map(letter => letter.charCodeAt(0)), 0x100);
  for (const [name, bytes] of [["game.gb", new Uint8Array(512)], ["game.sms", new Uint8Array(512)],
    ["game.md", megaDrive]]) {
    await assert.rejects(session.player.load(asFile(name, bytes)),
      error => error.detail === "this version of the player does not include that system", name);
  }
  session.player.destroy();
});
