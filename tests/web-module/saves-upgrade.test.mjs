// SPDX-License-Identifier: Apache-2.0
// Upgrade, golden-save, 7800 and legacy-migration evidence for the save engine.
// The compatibility rule is content + saveFormat + live extent + payload digest;
// provenance (core, build, profile, configuration, API and behaviour revisions)
// is recorded and never compared.
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import {
  ACCEPTED_FORMATS,
  LEGACY_DATABASE,
  createIndexedDbStore,
  createSaveRecord,
  readLegacyRecord,
  saveKey,
  sha256Hex,
  validateRecord,
} from "../../examples/browser-player/saves.mjs";
import { installPage } from "./fake-dom.mjs";
import { makeIndexedDb } from "./fake-indexeddb.mjs";
import { cartridge, fixtures, openNesCore } from "./wasm/harness.mjs";

const NES_FORMAT = "nesturbator-save-ram-v1";
const NES_EXTENT = 8192;
const A78_FORMAT = "muhtari-battery-v1";
const A78_EXTENT = 34816;
const HASH = "ab".repeat(32);
const OTHER_HASH = "cd".repeat(32);
const assetBase = new URL("fake-glue/", import.meta.url).href;
// The host seam imports its modules through `files`; the fake-glue folder has
// only the save shim, so point every player at the real modules.
const hostFiles = {
  saveRules: new URL("../../examples/browser-player/saves.mjs", import.meta.url).href,
  pacing: new URL("../../examples/browser-player/pacing.mjs", import.meta.url).href,
  coreProtocol: new URL("../../examples/browser-player/core-protocol.mjs", import.meta.url).href,
  host: new URL("../../examples/browser-player/in-process-host.mjs", import.meta.url).href,
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
};

const bytesOf = (length, seed = 1) => Uint8Array.from(
  { length }, (_unused, index) => (index * 7 + seed) & 0xff);

function a78Cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

function nesCartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."NES\x1A"].map(letter => letter.charCodeAt(0)), 0);
  bytes[63] = mark;
  return bytes;
}

// A store that counts reads and writes, so a load can prove it wrote nothing.
function makeStore(rows = []) {
  const entries = new Map();
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  for (const row of rows) entries.set(keyOf(row), structuredClone(row));
  return {
    entries,
    writes: [],
    reads: 0,
    keyOf,
    seed(row) { entries.set(keyOf(row), structuredClone(row)); },
    async read(key) {
      this.reads += 1;
      return entries.get(keyOf(key)) ?? null;
    },
    async write(key, record, expectedRevision) {
      const id = keyOf(key);
      const current = entries.get(id) ?? null;
      this.writes.push({ key, record, expectedRevision });
      if ((current?.revision ?? null) !== (expectedRevision ?? null)) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      entries.set(id, structuredClone(record));
      return { status: "saved", revision: record.revision };
    },
    async delete(key, revision) {
      const id = keyOf(key);
      const current = entries.get(id) ?? null;
      if (!current || current.revision !== revision) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      entries.delete(id);
      return { deleted: true };
    },
  };
}

// One exclusive writer per name, like the Web Locks API with ifAvailable.
function makeLocks() {
  const held = new Set();
  return {
    held,
    async request(name) {
      if (held.has(name)) return null;
      held.add(name);
      return { release() { held.delete(name); } };
    },
  };
}

function openSaved({ store, lock, legacyIndexedDB = null } = {}) {
  const page = installPage();
  const player = createPlayer(page.canvas, {
    assetBase,
    files: hostFiles,
    saveStore: store,
    saveLock: lock.request,
    legacyIndexedDB,
    saveIntervalMs: 100000,
  });
  return { page, player };
}

// Only bytes, revision and extent: a failure message never prints a digest.
function rowState(row) {
  return row && {
    revision: row.revision,
    extentBytes: row.extentBytes,
    saveFormat: row.saveFormat,
    payload: Array.from(row.payload),
  };
}

async function canonicalNesRecord() {
  return createSaveRecord({
    key: saveKey("libfuturo", HASH),
    payload: bytesOf(NES_EXTENT, 1),
    saveFormat: NES_FORMAT,
    extentBytes: NES_EXTENT,
    provenance: {
      coreVersion: "0.1.38",
      buildId: "libfuturo-build-a",
      profileId: "nesturbator-ntsc-v1",
      configurationId: "nesturbator-default",
      apiRevision: 1,
      behaviourRevision: 26,
    },
    committedAt: "2026-12-18T00:00:00.000Z",
  });
}

test("six provenance-only changes and a full provenance change all load", async () => {
  const key = saveKey("libfuturo", HASH);
  const check = record => validateRecord(record, key, {
    liveExtentBytes: NES_EXTENT,
    acceptedFormats: ACCEPTED_FORMATS.nes,
  });
  const variants = [
    { coreVersion: "0.1.37" },
    { buildId: "libfuturo-build-older" },
    { profileId: "nesturbator-other-profile" },
    { configurationId: "nesturbator-other-configuration" },
    { apiRevision: 0 },
    { behaviourRevision: 25 },
  ];
  for (const change of variants) {
    const record = await canonicalNesRecord();
    record.provenance = { ...record.provenance, ...change };
    assert.deepEqual(await check(record), { ok: true });
  }
  const every = await canonicalNesRecord();
  every.provenance = {
    coreVersion: "0.0.1",
    buildId: "another-build",
    profileId: "another-profile",
    configurationId: "another-configuration",
    apiRevision: 0,
    behaviourRevision: 1,
  };
  assert.deepEqual(await check(every), { ok: true });
});

test("each content, format, extent, payload and digest change is refused and writes nothing", async () => {
  const indexedDB = makeIndexedDb();
  const store = createIndexedDbStore({ indexedDB });
  const key = saveKey("libfuturo", HASH);
  const valid = await canonicalNesRecord();
  await store.write(key, valid, null);
  const before = rowState(await store.read(key));

  const check = record => validateRecord(record, key, {
    liveExtentBytes: NES_EXTENT,
    acceptedFormats: ACCEPTED_FORMATS.nes,
  });
  const mutations = [
    ["content hash", record => { record.contentSha256 = OTHER_HASH; }, "key"],
    ["format", record => { record.saveFormat = A78_FORMAT; }, "format"],
    ["unknown format", record => { record.saveFormat = "unknown-format-v9"; }, "format"],
    ["extent", record => { record.extentBytes = NES_EXTENT + 1; }, "extent"],
    ["payload length", record => { record.payload = record.payload.slice(0, NES_EXTENT - 1); }, "payload"],
    ["digest", record => { record.payloadDigest = "0".repeat(64); }, "digest"],
  ];
  for (const [label, mutate, reason] of mutations) {
    const record = structuredClone(valid);
    mutate(record);
    assert.deepEqual(await check(record), { ok: false, reason }, label);
    assert.deepEqual(rowState(await store.read(key)), before, `${label} wrote`);
  }

  // The other direction: a 7800 extent record cannot use the NES format.
  const a78 = await createSaveRecord({
    key,
    payload: bytesOf(A78_EXTENT, 2),
    saveFormat: A78_FORMAT,
    extentBytes: A78_EXTENT,
  });
  assert.deepEqual(await validateRecord(
    { ...a78, saveFormat: NES_FORMAT }, key, {
      liveExtentBytes: A78_EXTENT,
      acceptedFormats: ACCEPTED_FORMATS.a78,
    }), { ok: false, reason: "format" });
});

test("loading the same valid record twice imports the same bytes and writes nothing", async () => {
  const content = nesCartridge(3);
  const key = saveKey("libfuturo", await sha256Hex(content));
  const stored = await createSaveRecord({
    key,
    payload: bytesOf(NES_EXTENT, 7),
    saveFormat: NES_FORMAT,
    extentBytes: NES_EXTENT,
  });
  const store = makeStore([stored]);
  const lock = makeLocks();
  const { player } = openSaved({ store, lock });
  globalThis.fakeCore.media = bytesOf(NES_EXTENT, 9);

  const first = await player.load(content);
  assert.equal(first.saveState, "restored");
  const firstImport = Array.from(globalThis.fakeCore.imports.at(-1).bytes);
  const writes = store.writes.length;

  const second = await player.load(content);
  assert.equal(second.saveState, "restored");
  assert.deepEqual(Array.from(globalThis.fakeCore.imports.at(-1).bytes), firstImport);
  assert.equal(store.writes.length, writes, "a second load wrote");
  player.destroy();
});

test("the committed golden save continues on a fresh instance before its first advance", async () => {
  const golden = new Uint8Array(await readFile(fixtures.goldenSave));
  assert.equal(golden.length, NES_EXTENT);
  assert.equal(golden[0], 0x03);
  assert.ok(golden.subarray(1).every(byte => byte === 0));
  const key = saveKey("libfuturo", OTHER_HASH);
  const record = await createSaveRecord({
    key, payload: golden, saveFormat: NES_FORMAT, extentBytes: NES_EXTENT,
  });
  assert.deepEqual(await validateRecord(record, key, {
    liveExtentBytes: NES_EXTENT,
    acceptedFormats: ACCEPTED_FORMATS.nes,
  }), { ok: true });

  // The first instance produces the committed span after three frames.
  const first = await openNesCore();
  assert.equal(first.load(await cartridge("battery")), 0);
  first.run(0, 3);
  const copied = first.copyMedia();
  assert.equal(copied.status, 0);
  assert.equal(copied.extent, NES_EXTENT);
  assert.equal(copied.bytes[0], 0x03);

  // A fresh instance caches its media identity with a copy, then imports the
  // committed golden bytes before it advances.
  const fresh = await openNesCore();
  assert.equal(fresh.load(await cartridge("battery")), 0);
  assert.equal(fresh.copyMedia().status, 0);
  assert.equal(fresh.importMedia(golden), 0);
  fresh.run(0, 1);
  const continued = fresh.copyMedia();
  assert.equal(continued.status, 0);
  assert.equal(continued.bytes[0], 0x04);
});

test("the battery-diagnostic 7800 identity and 34816 extent round-trip through the store", async () => {
  const content = a78Cartridge(1);
  const key = saveKey("libfuturo", await sha256Hex(content));
  const storedPayload = bytesOf(A78_EXTENT, 3);
  const stored = await createSaveRecord({
    key, payload: storedPayload, saveFormat: A78_FORMAT, extentBytes: A78_EXTENT,
  });
  const store = makeStore([stored]);
  const lock = makeLocks();
  const { player } = openSaved({ store, lock });
  globalThis.fakeCore.media = Uint8Array.from(storedPayload);

  const result = await player.load(content);
  assert.equal(result.saveState, "restored");
  assert.deepEqual(Array.from(globalThis.fakeCore.imports.at(-1).bytes), Array.from(storedPayload));

  globalThis.fakeCore.media = bytesOf(A78_EXTENT, 4);
  await player.flushSave();
  const written = store.writes.at(-1).record;
  assert.equal(written.extentBytes, A78_EXTENT);
  assert.equal(written.payload.length, A78_EXTENT);
  assert.equal(written.saveFormat, A78_FORMAT);
  player.destroy();
});

test("the shipped proline 7800 player reports no battery and never touches the store", async () => {
  const store = makeStore();
  const lock = makeLocks();
  const { player } = openSaved({ store, lock });
  // The proline configuration's media copy reports LF_UNSUPPORTED (2).
  globalThis.fakeCore.media = null;

  const result = await player.load(a78Cartridge(1));
  assert.equal(result.saveState, "none");
  assert.equal(store.reads, 0, "the store was read");
  assert.equal(store.writes.length, 0, "the store was written");
  player.destroy();
});

async function legacyRow(content, overrides = {}) {
  const contentSha256 = await sha256Hex(content);
  const contentDigest = `sha256:${contentSha256}`;
  const payload = bytesOf(A78_EXTENT, 5);
  const row = {
    contentDigest,
    identity: {
      contentDigest,
      coreId: "muhtari",
      coreBuildId: "muhtari-build",
      libfuturoBuildId: "libfuturo-build",
      apiRevision: 8,
      behaviorRevision: 9,
      profileId: "muhtari-ntsc-v2",
      configurationId: "muhtari-ntsc-proline",
      mediaIdentity: "muhtari-battery-v1",
      mediaExtentBytes: A78_EXTENT,
      envelopeVersion: 1,
    },
    envelopeVersion: 1,
    hostRevision: 1,
    payload,
    payloadDigest: await sha256Hex(payload),
    ...overrides,
  };
  return { row, contentSha256 };
}

function legacyDatabase(row) {
  return makeIndexedDb({
    seed: [{
      name: LEGACY_DATABASE,
      stores: [{ name: "saves", keyPath: "contentDigest", rows: [row] }],
    }],
  });
}

test("a battery-diagnostic legacy row is imported on a miss and written only at the next commit", async () => {
  const content = a78Cartridge(1);
  const { row } = await legacyRow(content);
  const indexedDB = legacyDatabase(row);
  const store = makeStore();
  const lock = makeLocks();
  const { player } = openSaved({ store, lock, legacyIndexedDB: indexedDB });
  globalThis.fakeCore.media = bytesOf(A78_EXTENT, 8);

  const result = await player.load(content);
  assert.equal(result.saveState, "fresh");
  assert.deepEqual(Array.from(globalThis.fakeCore.imports.at(-1).bytes), Array.from(row.payload));
  assert.equal(store.writes.length, 0, "the legacy row was written before a commit");

  globalThis.fakeCore.media = bytesOf(A78_EXTENT, 9);
  await player.flushSave();
  assert.equal(store.writes.length, 1);
  assert.equal(store.writes[0].record.saveFormat, A78_FORMAT);
  assert.equal(store.writes[0].record.extentBytes, A78_EXTENT);
  player.destroy();
});

test("an absent legacy database is never created or opened", async () => {
  const indexedDB = makeIndexedDb();
  assert.equal(indexedDB.databaseNames().includes(LEGACY_DATABASE), false);
  assert.equal(await readLegacyRecord({ indexedDB, contentSha256: HASH }), null);
  assert.equal(indexedDB.databaseNames().includes(LEGACY_DATABASE), false);
  assert.deepEqual(indexedDB.openCalls, []);
});

test("a foreign or damaged legacy row is ignored", async () => {
  const content = a78Cartridge(1);
  const cases = [
    ["core", row => { row.identity.coreId = "someone-else"; }],
    ["identity", row => { row.identity.mediaIdentity = "muhtari-battery-v2"; }],
    ["extent", row => { row.identity.mediaExtentBytes = 8192; }],
    ["digest", row => { row.payloadDigest = "0".repeat(64); }],
    ["content", row => {
      row.contentDigest = `sha256:${OTHER_HASH}`;
      row.identity.contentDigest = row.contentDigest;
    }],
  ];
  for (const [label, damage] of cases) {
    const { row, contentSha256 } = await legacyRow(content);
    damage(row);
    const candidate = await readLegacyRecord({
      indexedDB: legacyDatabase(row), contentSha256,
    });
    assert.equal(candidate, null, label);
  }
});
