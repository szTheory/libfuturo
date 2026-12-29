// SPDX-License-Identifier: Apache-2.0
// Save-state rules and storage: identity binding, explicit deletion, the
// bounded count, and a corrupted record refused before any restore.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

import {
  STATE_MAX_COUNT,
  createIndexedDbStateStore,
  createStateRecord,
  stateCompatibility,
  stateKey,
  validateStateRecord,
} from "../../examples/browser-player/states.mjs";
import { migrateState } from "../../examples/browser-player/states.mjs";
import { makeIndexedDb } from "./fake-indexeddb.mjs";

const identity = {
  namespace: "libfuturo",
  contentSha256: "a".repeat(64),
  system: "a78",
  buildId: "build-one",
  profileId: "muhtari-ntsc-v2",
  configurationId: "muhtari-ntsc-play",
};

const bytes = Uint8Array.from([1, 2, 3, 4, 5, 6, 7, 8]);

async function record(overrides = {}) {
  return createStateRecord({ identity, bytes, ...overrides });
}

test("a record copies its bytes and binds the live identity", async () => {
  const created = await record();
  assert.equal(created.namespace, identity.namespace);
  assert.equal(created.contentSha256, identity.contentSha256);
  assert.equal(created.system, identity.system);
  assert.equal(created.buildId, identity.buildId);
  assert.equal(created.profileId, identity.profileId);
  assert.equal(created.configurationId, identity.configurationId);
  assert.equal(created.extentBytes, bytes.length);
  assert.equal(typeof created.slot, "string");
  assert.equal(typeof created.digest, "string");
  assert.notEqual(created.bytes, bytes, "the stored bytes are a copy");
  assert.deepEqual(created.bytes, bytes);
  assert.deepEqual(stateCompatibility(created, identity), { ok: true });
});

test("a foreign game, build or profile is refused with its own reason", async () => {
  const created = await record();
  assert.equal(
    stateCompatibility(created, { ...identity, contentSha256: "b".repeat(64) }).reason,
    "game");
  assert.equal(
    stateCompatibility(created, { ...identity, system: "nes" }).reason,
    "game");
  assert.equal(
    stateCompatibility({ ...created, system: "gb" }, { ...identity, system: "gb", buildId: "build-two" }).reason,
    "build");
  // NES and 7800 states from another build are offered; restore decides.
  assert.equal(stateCompatibility(created, { ...identity, buildId: "build-two" }).ok, true);
  assert.equal(
    stateCompatibility(created, { ...identity, profileId: "muhtari-pal-v2" }).reason,
    "profile");
  assert.equal(
    stateCompatibility(created, { ...identity, configurationId: "muhtari-pal-play" }).reason,
    "profile");
  assert.equal(
    stateCompatibility({ ...created, extentBytes: 0 }, identity).reason,
    "extent");
  assert.equal(
    stateCompatibility({ ...created, bytes: new Uint8Array(4) }, identity).reason,
    "payload");
});

test("a corrupted digest is refused before a restore", async () => {
  const created = await record();
  const damaged = { ...created, bytes: Uint8Array.from(created.bytes) };
  damaged.bytes[0] ^= 0xff;
  const verdict = await validateStateRecord(damaged, identity);
  assert.equal(verdict.ok, false);
  assert.equal(verdict.reason, "digest");
  // The intact record still validates.
  assert.deepEqual(await validateStateRecord(created, identity), { ok: true });
});

test("the store writes, lists newest first, reads and deletes explicitly", async () => {
  const indexedDB = makeIndexedDb();
  const store = createIndexedDbStateStore({ indexedDB });
  const older = await record({ capturedAt: "2026-12-01T00:00:00.000Z" });
  const newer = await record({ capturedAt: "2026-12-02T00:00:00.000Z" });

  assert.deepEqual(await store.list(identity), []);
  await store.write(older);
  await store.write(newer);
  const listed = await store.list(identity);
  assert.deepEqual(listed.map(entry => entry.slot), [newer.slot, older.slot]);

  const read = await store.read(stateKey(identity, older.slot));
  assert.equal(read.slot, older.slot);
  assert.deepEqual(read.bytes, older.bytes);

  await store.delete(stateKey(identity, older.slot));
  assert.deepEqual((await store.list(identity)).map(entry => entry.slot), [newer.slot]);
  assert.equal(await store.read(stateKey(identity, older.slot)), null);
});

test("recents use the newest state for the exact game and never guess by name", async () => {
  const store = createIndexedDbStateStore({ indexedDB: makeIndexedDb() });
  const older = await record({ capturedAt: "2026-12-01T00:00:00.000Z" });
  const newer = await record({ capturedAt: "2026-12-02T00:00:00.000Z" });
  newer.preview = "data:image/png;base64,AA==";
  await store.write(older);
  await store.write(newer);
  const games = [identity, { ...identity, contentSha256: "b".repeat(64) }, { system: identity.system }];
  assert.deepEqual(await store.recentPreviews(games), [{ preview: newer.preview }, null, null]);
  await store.delete(stateKey(identity, newer.slot));
  assert.deepEqual(await store.recentPreviews([identity]), [{ preview: undefined }]);
  await store.delete(stateKey(identity, older.slot));
  assert.deepEqual(await store.recentPreviews([identity]), [null]);
});

test("the store keeps at most five states for one game", async () => {
  const indexedDB = makeIndexedDb();
  const store = createIndexedDbStateStore({ indexedDB });
  for (let index = 0; index < STATE_MAX_COUNT; index += 1) {
    await store.write(await record({
      capturedAt: `2026-12-${String(index + 1).padStart(2, "0")}T00:00:00.000Z`,
    }));
  }
  const listed = await store.list(identity);
  assert.equal(listed.length, STATE_MAX_COUNT);
  assert.deepEqual(listed.map(entry => entry.position).sort(), [1, 2, 3, 4, 5]);
  const kept = listed[1];
  const replacement = await record({ capturedAt: "2026-12-07T00:00:00.000Z" });
  await assert.rejects(store.write(replacement), { code: "full" });
  assert.deepEqual(await store.list(identity), listed);
  await store.write(replacement, { replaceSlot: listed[0].slot });
  await assert.rejects(store.write(await record(), { replaceSlot: listed[0].slot }), { code: "conflict" });
  assert.equal((await store.list(identity))[0].position, listed[0].position);
  assert.equal(await store.read(stateKey(identity, listed[0].slot)), null);
  await store.delete(stateKey(identity, replacement.slot));
  await store.delete(stateKey(identity, listed[0].slot));
  const remaining = await store.list(identity);
  assert.equal(remaining.find(entry => entry.slot === kept.slot).position, kept.position);
});

test("the quit state never ages out of the five-slot cap", async () => {
  const indexedDB = makeIndexedDb();
  const store = createIndexedDbStateStore({ indexedDB });
  const quit = await record({ capturedAt: "2026-12-01T00:00:00.000Z" });
  quit.slot = "auto";
  await store.write(quit);
  for (let index = 0; index < STATE_MAX_COUNT; index += 1) {
    await store.write(await record({
      capturedAt: `2026-12-${String(index + 2).padStart(2, "0")}T00:00:00.000Z`,
    }));
  }
  const listed = await store.list(identity);
  assert.equal(listed.length, STATE_MAX_COUNT + 1);
  assert.ok(listed.some(entry => entry.slot === "auto"), "the quit state survives the cap");
  // The manual slots still keep their own cap.
  assert.equal(listed.filter(entry => entry.slot !== "auto").length, STATE_MAX_COUNT);
});

test("an unavailable IndexedDB is a named refusal, not a crash", async () => {
  const store = createIndexedDbStateStore({ indexedDB: undefined });
  await assert.rejects(store.list(identity), error => error.code === "unavailable");
});

test("only a snapshot of the same game, profile and core is carried over", async () => {
  for (const [file, core] of [["state-nesturbator-0.1.38.bin", 44], ["state-muhtari-0.9.0.bin", 44]]) {
    const old = new Uint8Array(readFileSync(new URL(`fixtures/${file}`, import.meta.url)));
    // The same core built from another commit: only that stamp differs.
    const current = Uint8Array.from(old);
    current[115] ^= 1;
    const carried = await migrateState(old, current);
    assert.equal(carried?.[115], current[115], file);
    // Another game, profile or unknown core is left alone.
    for (const at of [284, 188, core + 20]) {
      const other = Uint8Array.from(current);
      other[at] ^= 1;
      assert.equal(await migrateState(old, other), null, `${file} at ${at}`);
    }
    assert.equal(await migrateState(old, current.subarray(1)), null);
  }
});

test("a new quit state replaces the one an earlier build wrote", async () => {
  const store = createIndexedDbStateStore({ indexedDB: makeIndexedDb(), namespace: "libfuturo" });
  await store.write({ ...await record(), slot: "auto" });
  const next = { ...identity, buildId: "build-two" };
  await store.write({ ...await record({ identity: next }), slot: "auto" });
  assert.deepEqual((await store.list(next)).map(entry => entry.buildId), ["build-two"]);
});
