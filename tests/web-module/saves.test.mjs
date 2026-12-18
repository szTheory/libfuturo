// SPDX-License-Identifier: Apache-2.0
// The save rules, the default IndexedDB store, history depth, the read-only
// legacy reader and the import checks, against the in-memory fake IndexedDB.
import assert from "node:assert/strict";
import { setTimeout as delay } from "node:timers/promises";
import test from "node:test";

import {
  ACCEPTED_FORMATS,
  HISTORY_DEPTH,
  LEGACY_DATABASE,
  SAVE_DATABASE,
  commitRecord,
  createIndexedDbStore,
  createSaveRecord,
  historyOf,
  historyPayload,
  holdSaveLock,
  importSizeMatches,
  inspectImportBytes,
  readLegacyRecord,
  saveKey,
  saveLockName,
  sha256Hex,
  validateRecord,
} from "../../examples/browser-player/saves.mjs";
import { makeIndexedDb } from "./fake-indexeddb.mjs";

const HASH = "ab".repeat(32);
const OTHER_HASH = "cd".repeat(32);
const NES_FORMAT = "nesturbator-save-ram-v1";
const NES_EXTENT = 8192;
const A78_EXTENT = 34816;

const payload = (length, seed = 1) => Uint8Array.from(
  { length }, (_unused, index) => (index * 7 + seed) & 0xff);

async function record(overrides = {}) {
  const extent = overrides.extentBytes ?? NES_EXTENT;
  return createSaveRecord({
    key: saveKey("libfuturo", HASH),
    payload: payload(extent, overrides.seed ?? 1),
    saveFormat: NES_FORMAT,
    extentBytes: extent,
    provenance: { coreId: "nesturbator", moduleVersion: "0.4.0" },
    committedAt: "2026-12-18T00:00:00.000Z",
    ...overrides,
  });
}

test("saveKey is the flat four-field battery key with bare hex", () => {
  assert.deepEqual(saveKey("libfuturo", HASH), {
    namespace: "libfuturo", contentSha256: HASH, kind: "battery", slot: "0",
  });
  assert.equal(HASH.length, 64);
  assert.ok(!HASH.startsWith("sha256:"));
});

test("saveLockName names the key and never mixes two games", () => {
  assert.equal(saveLockName(saveKey("libfuturo", HASH)),
    `libfuturo-save:libfuturo:${HASH}:battery:0`);
  assert.notEqual(
    saveLockName(saveKey("libfuturo", HASH)),
    saveLockName(saveKey("libfuturo", OTHER_HASH)));
});

test("sha256Hex is lowercase hex of the bytes", async () => {
  const utf8 = new TextEncoder().encode("abc");
  assert.equal(await sha256Hex(utf8),
    "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
});

test("validateRecord names each refusal and accepts provenance-only differences", async () => {
  const key = saveKey("libfuturo", HASH);
  const ok = await record();
  const check = args => validateRecord(
    "record" in args ? args.record : ok,
    args.key ?? key,
    {
      liveExtentBytes: args.liveExtentBytes ?? NES_EXTENT,
      acceptedFormats: args.acceptedFormats ?? ACCEPTED_FORMATS.nes,
    });

  assert.deepEqual(await check({}), { ok: true });
  assert.deepEqual(await check({ record: null }), { ok: false, reason: "key" });
  assert.deepEqual(await check({ key: saveKey("libfuturo", OTHER_HASH) }),
    { ok: false, reason: "key" });
  assert.deepEqual(await check({ record: { ...ok, kind: "snapshot" } }),
    { ok: false, reason: "key" });
  assert.deepEqual(await check({ record: { ...ok, slot: "1" } }),
    { ok: false, reason: "key" });
  assert.deepEqual(await check({ record: { ...ok, saveFormat: "muhtari-battery-v1" } }),
    { ok: false, reason: "format" });
  assert.deepEqual(await check({ liveExtentBytes: 4096 }),
    { ok: false, reason: "extent" });
  assert.deepEqual(await check({ record: { ...ok, payload: "bytes" } }),
    { ok: false, reason: "payload" });
  assert.deepEqual(await check({ record: { ...ok, payload: payload(4) } }),
    { ok: false, reason: "payload" });
  assert.deepEqual(await check({ record: { ...ok, payloadDigest: "0".repeat(64) } }),
    { ok: false, reason: "digest" });

  // Two records for the same game with different build provenance both pass:
  // provenance is recorded, never compared.
  const other = await record({ seed: 2, provenance: { coreId: "other-build" } });
  other.payload = ok.payload;
  other.payloadDigest = ok.payloadDigest;
  assert.deepEqual(await check({ record: other }), { ok: true });
});

test("createSaveRecord copies the payload and starts a fresh history", async () => {
  const created = await record();
  assert.equal(created.namespace, "libfuturo");
  assert.equal(created.contentSha256, HASH);
  assert.equal(created.kind, "battery");
  assert.equal(created.slot, "0");
  assert.match(created.revision, /^[0-9a-f-]{36}$/);
  assert.ok(created.payload instanceof Uint8Array);
  assert.equal(created.payload.length, NES_EXTENT);
  assert.notEqual(created.payload.buffer, payload(NES_EXTENT).buffer);
  assert.equal(created.payloadDigest, await sha256Hex(created.payload));
  assert.equal(created.committedAt, "2026-12-18T00:00:00.000Z");
  assert.deepEqual(created.history, []);
});

test("commitRecord keeps five earlier copies, newest first, never nested", async () => {
  const key = saveKey("libfuturo", HASH);
  let current = null;
  const payloads = [];
  for (let index = 0; index < 8; index += 1) {
    const bytes = payload(64, index + 1);
    payloads.push(Array.from(bytes).join(","));
    const next = await createSaveRecord({
      key, payload: bytes, saveFormat: NES_FORMAT, extentBytes: 64,
      provenance: {}, committedAt: new Date(2026, 11, 18, 0, 0, index).toISOString(),
    });
    commitRecord(current, next);
    current = next;
  }
  assert.equal(HISTORY_DEPTH, 5);
  assert.equal(historyOf(current).length, 5);
  assert.equal(current.history.some(entry => Array.isArray(entry.history)), false);
  assert.equal(historyPayload(current, current.revision), null);
  const all = [current, ...current.history];
  assert.equal(all.length, 6);
  assert.equal(new Set(all.map(entry => Array.from(entry.payload).join(","))).size, 6);
  // The newest earlier copy is the one committed just before the current one.
  assert.deepEqual(current.history[0].payload, Uint8Array.from(payload(64, 7)));
  assert.equal(current.committedAt.endsWith("07.000Z"), true);
  assert.equal(payloads.length, 8);
});

test("the default store reads, writes and commits before reporting saved", async () => {
  const indexedDB = makeIndexedDb();
  const store = createIndexedDbStore({ indexedDB });
  const key = saveKey("libfuturo", HASH);
  const first = await record();
  assert.equal(await store.read(key), null);
  assert.deepEqual(await store.write(key, first, null),
    { status: "saved", revision: first.revision });
  const stored = await store.read(key);
  assert.equal(stored.revision, first.revision);
  assert.deepEqual(Array.from(stored.payload), Array.from(first.payload));
  assert.ok(indexedDB.databaseNames().includes(SAVE_DATABASE));
});

test("the store waits for transaction completion before resolving a write", async () => {
  const indexedDB = makeIndexedDb();
  indexedDB.holdNextWriteComplete = true;
  const store = createIndexedDbStore({ indexedDB });
  const key = saveKey("libfuturo", HASH);
  let settled = false;
  const writing = store.write(key, await record(), null).finally(() => { settled = true; });
  await delay(15);
  assert.equal(settled, false, "request success alone must not resolve the write");
  indexedDB.releaseWriteComplete();
  await writing;
  assert.equal(settled, true);
});

test("a stale revision is a conflict and the newer row stays", async () => {
  const indexedDB = makeIndexedDb();
  const store = createIndexedDbStore({ indexedDB });
  const key = saveKey("libfuturo", HASH);
  const first = await record();
  await store.write(key, first, null);
  const newer = await record({ seed: 2 });
  await store.write(key, newer, first.revision);

  const stale = await record({ seed: 3 });
  await assert.rejects(store.write(key, stale, first.revision), { code: "conflict" });
  const stored = await store.read(key);
  assert.equal(stored.revision, newer.revision);
});

test("a readback that differs is uncertain, never saved", async () => {
  const indexedDB = makeIndexedDb();
  const store = createIndexedDbStore({ indexedDB });
  const key = saveKey("libfuturo", HASH);
  const first = await record();
  await store.write(key, first, null);
  indexedDB.corruptNextReadback = true;
  const next = await record({ seed: 2 });
  await assert.rejects(store.write(key, next, first.revision), { code: "uncertain" });
});

test("a readback that loses any record field is uncertain", async () => {
  const fields = ["saveFormat", "history", "namespace", "contentSha256", "kind", "slot",
    "committedAt", "provenance", "extentBytes"];
  for (const field of fields) {
    const indexedDB = makeIndexedDb();
    const store = createIndexedDbStore({ indexedDB });
    const key = saveKey("libfuturo", HASH);
    const first = await record();
    await store.write(key, first, null);
    const next = await record({ seed: 2 });
    commitRecord(first, next); // a non-empty history, so losing it is visible
    indexedDB.corruptNextReadbackField = field;
    indexedDB.corruptNextReadback = true;
    await assert.rejects(store.write(key, next, first.revision), { code: "uncertain" }, field);
  }
});

test("an unavailable store and a failed put surface as errors", async () => {
  const missing = createIndexedDbStore({ indexedDB: undefined });
  await assert.rejects(missing.read(saveKey("libfuturo", HASH)), { code: "unavailable" });

  const indexedDB = makeIndexedDb();
  indexedDB.failNextOpen = true;
  const store = createIndexedDbStore({ indexedDB });
  await assert.rejects(store.read(saveKey("libfuturo", HASH)), { code: "unavailable" });

  const healthy = makeIndexedDb();
  const writable = createIndexedDbStore({ indexedDB: healthy });
  const key = saveKey("libfuturo", HASH);
  const first = await record();
  await writable.write(key, first, null);
  healthy.failNextPut = "quota";
  await assert.rejects(writable.write(key, await record({ seed: 4 }), first.revision));
});

test("delete compares the revision and removes the whole record", async () => {
  const indexedDB = makeIndexedDb();
  const store = createIndexedDbStore({ indexedDB });
  const key = saveKey("libfuturo", HASH);
  const first = await record();
  await store.write(key, first, null);
  await assert.rejects(store.delete(key, "not-the-revision"), { code: "conflict" });
  assert.equal((await store.read(key)).revision, first.revision);
  assert.deepEqual(await store.delete(key, first.revision), { deleted: true });
  assert.equal(await store.read(key), null);
});

async function legacyFixture(overrides = {}) {
  const bytes = payload(A78_EXTENT, 5);
  const contentDigest = `sha256:${HASH}`;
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
    payload: bytes,
    payloadDigest: await sha256Hex(bytes),
    ...overrides,
  };
  return row;
}

function legacyDatabase(row) {
  return makeIndexedDb({
    seed: [{
      name: LEGACY_DATABASE,
      stores: [{ name: "saves", keyPath: "contentDigest", rows: [row] }],
    }],
  });
}

test("the legacy reader accepts exactly the one known old row", async () => {
  const row = await legacyFixture();
  const indexedDB = legacyDatabase(row);
  const candidate = await readLegacyRecord({ indexedDB, contentSha256: HASH });
  assert.equal(candidate.saveFormat, "muhtari-battery-v1");
  assert.equal(candidate.extentBytes, A78_EXTENT);
  assert.equal(candidate.provenance.legacy, true);
  assert.deepEqual(Array.from(candidate.payload), Array.from(row.payload));
  assert.equal(candidate.payloadDigest, row.payloadDigest);
});

test("the legacy reader refuses every damaged or foreign row", async () => {
  const cases = [
    row => { row.contentDigest = `sha256:${OTHER_HASH}`; row.identity.contentDigest = row.contentDigest; },
    row => { row.identity.coreId = "someone-else"; },
    row => { row.identity.mediaIdentity = "muhtari-battery-v2"; },
    row => { row.identity.mediaExtentBytes = 8192; },
    row => { row.envelopeVersion = 2; },
    row => { row.payload = payload(4096); },
    row => { row.payloadDigest = "0".repeat(64); },
  ];
  for (const damage of cases) {
    const row = await legacyFixture();
    damage(row);
    const candidate = await readLegacyRecord({
      indexedDB: legacyDatabase(row), contentSha256: HASH,
    });
    assert.equal(candidate, null);
  }
});

test("an absent legacy database is never opened or created", async () => {
  const indexedDB = makeIndexedDb();
  indexedDB.forbidOpen = true; // any open call would throw
  assert.equal(await readLegacyRecord({ indexedDB, contentSha256: HASH }), null);
  assert.deepEqual(indexedDB.databaseNames(), []);
});

test("without databases() the legacy open aborts and creates nothing", async () => {
  const indexedDB = makeIndexedDb();
  indexedDB.databasesUnavailable = true;
  assert.equal(await readLegacyRecord({ indexedDB, contentSha256: HASH }), null);
  assert.deepEqual(indexedDB.databaseNames(), []);
  assert.deepEqual(indexedDB.openCalls.map(call => call.name), [LEGACY_DATABASE]);
});

test("inspectImportBytes refuses the wrong size and reports an identical payload", async () => {
  const current = payload(NES_EXTENT, 9);
  assert.deepEqual(inspectImportBytes(payload(4096), {
    liveExtentBytes: NES_EXTENT, currentPayload: current,
  }), { ok: false, reason: "size" });
  assert.deepEqual(inspectImportBytes(new Uint8Array(0), {
    liveExtentBytes: NES_EXTENT, currentPayload: current,
  }), { ok: false, reason: "size" });
  assert.deepEqual(inspectImportBytes(Uint8Array.from(current), {
    liveExtentBytes: NES_EXTENT, currentPayload: current,
  }), { ok: true, unchanged: true });
  assert.deepEqual(inspectImportBytes(payload(NES_EXTENT, 10), {
    liveExtentBytes: NES_EXTENT, currentPayload: current,
  }), { ok: true, unchanged: false });
});

test("importSizeMatches refuses a wrong-sized file before it is read", () => {
  assert.equal(importSizeMatches(NES_EXTENT, NES_EXTENT), true);
  assert.equal(importSizeMatches(A78_EXTENT, A78_EXTENT), true);
  assert.equal(importSizeMatches(NES_EXTENT + 1, NES_EXTENT), false);
  assert.equal(importSizeMatches(2 * 1024 * 1024, NES_EXTENT), false);
  assert.equal(importSizeMatches(NES_EXTENT, 0), false);
  assert.equal(importSizeMatches(0, NES_EXTENT), false);
});

test("holdSaveLock reports unavailable when Web Locks are missing", async () => {
  const descriptor = Object.getOwnPropertyDescriptor(globalThis, "navigator");
  Object.defineProperty(globalThis, "navigator", { configurable: true, value: {} });
  try {
    assert.deepEqual(await holdSaveLock("libfuturo-save:test"), { unavailable: true });
  } finally {
    if (descriptor) Object.defineProperty(globalThis, "navigator", descriptor);
    else delete globalThis.navigator;
  }
});
