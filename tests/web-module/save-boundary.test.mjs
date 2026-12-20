// SPDX-License-Identifier: Apache-2.0
// The save boundary across the thread hop (P7, D-17): exportSave stays
// synchronous from a main-thread mirror that is at most one completed tick
// stale, flushSave resolves only after its exact copy, an import is legal only
// before the first advance and an oversized one is refused before allocation.
// The player-level cases run through the real adapter and worker factory; the
// host-level refusals drive the worker factory directly.
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import test from "node:test";
import { setTimeout as delay } from "node:timers/promises";

import { createWorkerCore } from "../../examples/browser-player/core-worker.mjs";
import * as protocol from "../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../examples/browser-player/in-process-host.mjs";
import { SYSTEMS, createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import * as pacing from "../../examples/browser-player/pacing.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { lastAdapter, lastWorker } from "./fake-glue/worker-bridge.mjs";

const FAKE_GLUE = new URL("./fake-glue/", import.meta.url).href;
const SHIPPED = new URL("../../examples/browser-player/", import.meta.url).href;
const PROTOCOL_URL = "test:protocol";
const PACING_URL = "test:pacing";
const HOST_URL = "test:host";
const A78_EXTENT = 34816;

const sha256 = value => createHash("sha256").update(value).digest("hex");

// Poll for a condition with a generous deadline: a fixed delay against a
// real-time bound leaves too little slack under load (WR-04).
async function until(predicate, { timeout = 2000, interval = 10 } = {}) {
  const deadline = Date.now() + timeout;
  while (!predicate()) {
    if (Date.now() > deadline) return false;
    await delay(interval);
  }
  return true;
}

// Deterministic media spans; a different seed is a different payload.
const savedBytes = (extent, seed = 1) => Uint8Array.from(
  { length: extent }, (_unused, index) => (index * 7 + seed) & 0xff);

function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

// A store that enforces the revision the player passes, so a flush cannot
// silently overwrite a newer row.
function makeStore() {
  const entries = new Map();
  const writes = [];
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  return {
    writes,
    async read(key) { return entries.get(keyOf(key)) ?? null; },
    async write(key, record, expectedRevision) {
      const id = keyOf(key);
      const current = entries.get(id) ?? null;
      writes.push({ key, record, expectedRevision });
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

// The player through the real adapter (worker-bridge.mjs) and the real worker
// factory, with a deterministic store and lock.
function openPlayer({
  saveLock = async () => ({ release() {} }),
  onState = () => {},
} = {}) {
  const page = installPage();
  const store = makeStore();
  const player = createPlayer(page.canvas, {
    assetBase: FAKE_GLUE,
    files: {
      saveRules: new URL("saves.mjs", SHIPPED).href,
      coreProtocol: new URL("core-protocol.mjs", SHIPPED).href,
      pacing: new URL("pacing.mjs", SHIPPED).href,
      host: new URL("in-process-host.mjs", SHIPPED).href,
      workerHost: "worker-bridge.mjs",
    },
    onState,
    saveStore: store,
    saveLock,
    legacyIndexedDB: null,
    saveIntervalMs: 100000,
  });
  return { page, store, player };
}

async function loadWithBattery(seed = 1) {
  const opened = openPlayer();
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, seed);
  await opened.player.load(cartridge());
  await settle();
  return opened;
}

test("exportSave is synchronous, four-keyed and hands out a copy", async () => {
  const { player } = await loadWithBattery(1);
  const exported = player.exportSave();

  assert.equal(exported.ok, true, "exportSave failed");
  assert.equal(typeof exported.then, "undefined", "exportSave must not return a promise");
  assert.deepEqual(Object.keys(exported).sort(), ["bytes", "extent", "identity", "ok"]);
  assert.ok(!Object.hasOwn(exported, "generation"), "exportSave leaked generation");
  assert.ok(!Object.hasOwn(exported, "copiedAt"), "exportSave leaked copiedAt");
  assert.ok(exported.bytes instanceof Uint8Array);
  assert.equal(exported.bytes.length, A78_EXTENT);

  // Mutating the returned bytes must not corrupt the mirror a later export reads.
  const first = exported.bytes[0];
  exported.bytes[0] = first ^ 0xff;
  const again = player.exportSave();
  assert.equal(again.bytes[0], first, "exportSave handed out the mirror's own array");

  player.destroy();
});

test("the mirror is at most one completed tick stale", async () => {
  const { page, store, player } = await loadWithBattery(1);
  const loaded = savedBytes(A78_EXTENT, 1);
  const changed = savedBytes(A78_EXTENT, 2);

  // The load reply's snapshot is the mirror's first value.
  assert.deepEqual(player.exportSave().bytes, loaded, "the load snapshot is not the mirror");

  // The core's bytes and generation move, but no tick has reported it yet.
  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.generation = 1;
  assert.deepEqual(player.exportSave().bytes, loaded,
    "a media change was visible before the tick that reports it");

  // One refresh advances the core; the media event updates the mirror.
  page.tick();
  await settle();
  assert.equal(globalThis.fakeCore.frames.length, 1, "the tick did not advance the core");
  assert.deepEqual(player.exportSave().bytes, changed,
    "the media event did not update the mirror");

  // The next tick with no further change leaves the mirror where it is.
  page.tick();
  await settle();
  assert.deepEqual(player.exportSave().bytes, changed);

  // P2 stopped half: while production is stopped the pacer advances no core,
  // so no new media bytes exist and the mirror must not move.
  player.pause();
  await settle();
  const stopped = player.exportSave();
  assert.equal(page.requests.size, 0, "a paused player still scheduled production");
  const later = savedBytes(A78_EXTENT, 3);
  globalThis.fakeCore.media = later;
  globalThis.fakeCore.generation = 2;
  page.tick();
  await settle();
  assert.equal(page.requests.size, 0, "a paused player resumed production on a tick");
  assert.deepEqual(player.exportSave().bytes, stopped.bytes,
    "the mirror moved while production was stopped");

  // N1: the pair proves export stayed on the mirror while flush returned the
  // current core bytes. A stale mirror is not accepted as an exact copy.
  await player.flushSave();
  assert.equal(store.writes.at(-1).record.payloadDigest, sha256(later),
    "flush did not return the current core bytes");
  assert.deepEqual(player.exportSave().bytes, later,
    "the mirror did not follow the exact flush");

  player.destroy();
});

test("flushSave resolves only after the exact copy and writes the new bytes", async () => {
  const { player, store } = await loadWithBattery(1);
  const changed = savedBytes(A78_EXTENT, 2);

  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.events = [];
  const flushing = player.flushSave();
  // A worker round trip cannot copy synchronously: the reply is still queued.
  assert.equal(globalThis.fakeCore.events.includes("media_copy"), false,
    "the exact copy happened before the flush returned a promise");
  await flushing;
  assert.equal(globalThis.fakeCore.events.includes("media_copy"), true,
    "the copy had not happened by the time the flush resolved");

  assert.equal(store.writes.length, 1, "the flush did not write exactly once");
  const record = store.writes[0].record;
  assert.equal(record.payloadDigest, sha256(changed), "the written payload is not the new bytes");
  assert.equal(record.extentBytes, A78_EXTENT);
  // The mirror moved with the exact copy.
  assert.deepEqual(player.exportSave().bytes, changed);

  player.destroy();
});

test("a second flush with no change writes nothing", async () => {
  const { player, store } = await loadWithBattery(1);
  const changed = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.generation = 1;

  await player.flushSave();
  assert.equal(store.writes.length, 1, "the first flush did not write");

  const again = await player.flushSave();
  assert.equal(store.writes.length, 1, "a second flush with no change wrote again");
  assert.deepEqual(again, { skipped: true });

  player.destroy();
});

test("a coalesced duplicate copy writes nothing", async () => {
  const { player, store } = await loadWithBattery(1);
  const changed = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.generation = 1;

  // Hold the first write so a second flush queues its copy behind it.
  let release;
  const gate = new Promise(resolve => { release = resolve; });
  const write = store.write.bind(store);
  store.write = async (...args) => { await gate; return write(...args); };

  const first = player.flushSave();
  await settle();
  assert.equal(store.writes.length, 0, "the first write was not held");
  const second = player.flushSave();
  await settle();
  release();
  await first;
  await second;
  await settle();

  assert.equal(store.writes.length, 1,
    "a coalesced duplicate copy wrote a second revision for identical bytes");
  assert.equal(store.writes[0].record.payloadDigest, sha256(changed));

  player.destroy();
});

test("a game switch writes the previous game's final exact copy", async () => {
  const { player, store } = await loadWithBattery(1);
  const changed = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.generation = 1;

  // No explicit flush: load() must drain the old session before it posts the
  // new load, or the adapter's supersede cancels the copy (CR-01).
  const worker = lastWorker;
  const post = worker.postMessage;
  let writesAtNewLoad = null;
  worker.postMessage = (message, transfer) => {
    if (message.type === "load" && message.bytes?.[63] === 2) {
      writesAtNewLoad = store.writes.length;
    }
    return post(message, transfer);
  };

  await player.load(cartridge(2));
  await settle();

  assert.equal(writesAtNewLoad, 1,
    "the new load was posted before the previous exact copy landed");
  assert.equal(store.writes.length, 1, "the game switch lost the previous game's last save");
  assert.equal(store.writes[0].record.payloadDigest, sha256(changed));
  player.destroy();
});

test("a flush that started before a supersede writes nothing into the new session", async () => {
  const { store, player } = await loadWithBattery(1);
  const staleBytes = savedBytes(A78_EXTENT, 2);
  const drainedBytes = savedBytes(A78_EXTENT, 3);

  // Hold the first exact-copy reply so the flush is still in flight when the
  // next load supersedes its session (P3, the WR-03 guard).
  const worker = lastWorker;
  const onmessage = worker.onmessage;
  const post = worker.postMessage;
  let staleCopyId = null;
  let held = null;
  worker.postMessage = (message, transfer) => {
    if (message.type === "copyMedia" && staleCopyId === null) staleCopyId = message.id;
    return post(message, transfer);
  };
  worker.onmessage = event => {
    if (staleCopyId !== null && event.data?.id === staleCopyId) {
      held = event.data;
      return;
    }
    return onmessage(event);
  };

  globalThis.fakeCore.media = staleBytes;
  globalThis.fakeCore.generation = 1;
  let settled = false;
  const flushing = player.flushSave();
  flushing.then(() => { settled = true; }, () => { settled = true; });
  await settle();
  assert.ok(held, "the stale flush copy was not held");
  assert.deepEqual(held.bytes, staleBytes, "the held copy is not the stale payload");
  assert.notDeepEqual(held.bytes, drainedBytes, "the stale copy matches the drained bytes");

  // A newer load drains the old session with different bytes, then installs its
  // own session. The held copy is older than the drained baseline, so only the
  // liveness guard can stop it from writing a second revision.
  globalThis.fakeCore.media = drainedBytes;
  globalThis.fakeCore.generation = 2;
  await player.load(cartridge(2));
  await settle();
  assert.equal(settled, false, "the stale flush resolved before the supersede");
  assert.equal(store.writes.length, 1, "the drain did not write the old session once");
  assert.equal(store.writes[0].record.payloadDigest, sha256(drainedBytes));

  onmessage({ data: held });
  const result = await flushing;
  await settle();

  assert.deepEqual(result, { skipped: true }, "the stale flush did not skip");
  assert.equal(store.writes.length, 1,
    "the stale flush wrote into the superseded session after its lock went");
  assert.equal(store.writes[0].record.payloadDigest, sha256(drainedBytes));
  // The new game's mirror is its own load snapshot, not the stale copy.
  assert.equal(player.exportSave().ok, true, "the new session was not installed");
  assert.deepEqual(player.exportSave().bytes, drainedBytes,
    "the stale flush overwrote the new session's mirror");

  player.destroy();
});

test("a failed load finishes the previous session and releases its lock", async () => {
  let releases = 0;
  const { page, store, player } = openPlayer({
    saveLock: async () => ({ release() { releases += 1; } }),
  });
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();

  // Change the core's media and tick once so the old session has unsaved bytes.
  const changed = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.generation = 1;
  page.tick();
  await settle();

  // Raw bytes with no magic reach the `!table` refusal after the old session's
  // drain has started (N2, the v2.5 W2 debt).
  await assert.rejects(player.load(new Uint8Array([1, 2, 3])));
  await settle();

  assert.equal(releases, 1, "the failed load left the previous lock held");
  assert.equal(store.writes.length, 1, "the drain did not land the old bytes before the lock went");
  assert.equal(store.writes[0].record.payloadDigest, sha256(changed));
  assert.equal(player.exportSave().ok, false, "the disabled session is still exportable");

  // The lock is free: a valid cartridge plays and can write again.
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 7);
  globalThis.fakeCore.generation = 2;
  await player.load(cartridge(3));
  await settle();
  assert.equal(player.exportSave().ok, true, "the next game did not install a save session");
  const after = savedBytes(A78_EXTENT, 8);
  globalThis.fakeCore.media = after;
  globalThis.fakeCore.generation = 3;
  await player.flushSave();
  assert.equal(store.writes.length, 2, "the next game could not write");
  assert.equal(store.writes[1].record.payloadDigest, sha256(after));

  player.destroy();
});

test("a superseded load that fails leaves the newer session alone", async () => {
  const states = [];
  let held = 0;
  const { player } = openPlayer({
    onState: state => states.push(state),
    saveLock: async () => {
      held += 1;
      return { release() { held -= 1; } };
    },
  });
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);

  // Load A names an unknown system, so it reaches its reject only after the
  // save-rules import await. Start it, then start and await a valid load B
  // before A resumes.
  const settledA = player.load({
    name: "bad.xyz", size: 4,
    arrayBuffer: async () => new Uint8Array([1, 2, 3, 4]).buffer,
  }).then(() => null, error => error);
  await player.load(cartridge());
  await settle();
  const errorA = await settledA;
  assert.ok(errorA, "the superseded load did not reject");

  assert.equal(states.at(-1).state, "playing", "the newer load is not playing");
  assert.equal(player.exportSave().ok, true, "the newer session is not exportable");
  assert.equal(held, 1, "the superseded load released the newer session's lock");

  // No error state may appear between B's loading and its playing: without the
  // reject guard, A's superseded rejection would emit one there.
  const seen = states.map(state => state.state);
  const loadings = seen.flatMap((value, index) => (value === "loading" ? [index] : []));
  const playing = seen.lastIndexOf("playing");
  assert.ok(loadings.length >= 2, `expected two loading states: ${seen.join(" -> ")}`);
  assert.equal(seen.slice(loadings[1] + 1, playing).includes("error"), false,
    `the superseded load overwrote the newer state: ${seen.join(" -> ")}`);

  // B can still write, so its session is intact.
  const after = savedBytes(A78_EXTENT, 4);
  globalThis.fakeCore.media = after;
  globalThis.fakeCore.generation = 1;
  await player.flushSave();
  assert.deepEqual(player.exportSave().bytes, after, "the newer session could not write");

  player.destroy();
});

test("a SaveKey change and a region change each write the final exact copy", async () => {
  const { player, store } = await loadWithBattery(1);

  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.generation = 1;
  await player.setSaveKey(true);
  await settle();
  assert.equal(store.writes.length, 1, "setSaveKey lost the previous game's last save");
  assert.equal(store.writes[0].record.payloadDigest, sha256(savedBytes(A78_EXTENT, 2)));

  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 3);
  globalThis.fakeCore.generation = 2;
  await player.setRegion("pal");
  await settle();
  assert.equal(store.writes.length, 2, "setRegion lost the previous game's last save");
  assert.equal(store.writes[1].record.payloadDigest, sha256(savedBytes(A78_EXTENT, 3)));
  player.destroy();
});

test("an import before the first advance succeeds and updates the mirror", async () => {
  const { page, player } = await loadWithBattery(1);
  const imported = savedBytes(A78_EXTENT, 12);

  assert.deepEqual(player.inspectImport(imported), { ok: true, unchanged: false });
  await player.applyImport(imported);

  // A synchronous export before any tick already sees the imported bytes.
  assert.deepEqual(player.exportSave().bytes, imported,
    "the mirror was not updated by a successful import");

  // The next advance must not undo the import.
  page.tick();
  await settle();
  assert.equal(globalThis.fakeCore.frames.length, 1, "the tick did not advance the core");
  assert.deepEqual(player.exportSave().bytes, imported, "an advance undid the import");
  assert.deepEqual(globalThis.fakeCore.media, imported, "the core's media was not imported");

  player.destroy();
});

test("destroy during a save copy does not race the final write", async () => {
  const { player, store } = await loadWithBattery(1);
  const changed = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.generation = 1;

  // Hold the flush's copy reply and destroy's copy reply, then release both
  // together: the old code let the flush write after destroy, racing the final
  // write against the same revision (WR-03).
  const worker = lastWorker;
  const originalOnMessage = worker.onmessage;
  const held = [];
  let holdCopies = 2;
  worker.onmessage = event => {
    const data = event.data;
    if (holdCopies > 0 && data && data.id !== undefined && data.type === undefined) {
      holdCopies -= 1;
      held.push(data);
      return;
    }
    originalOnMessage(event);
  };

  const flushing = player.flushSave();
  await settle();
  assert.equal(held.length, 1, "the flush copy reply was not held");

  player.destroy();
  await settle();
  assert.equal(held.length, 2, "the destroy copy reply was not held");

  for (const data of held) originalOnMessage({ data });
  await flushing.catch(() => {});
  await settle();

  assert.equal(store.writes.length, 1, "the destroy copy raced the flush write");
  assert.equal(store.writes[0].record.payloadDigest, sha256(changed));
});

test("destroy returns now and commits the mirror when the final copy never replies", async () => {
  let releases = 0;
  const { page, store, player } = openPlayer({
    saveLock: async () => ({ release() { releases += 1; } }),
  });
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();

  // Change the core's media and tick so the mirror holds the changed bytes.
  const changed = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.generation = 1;
  page.tick();
  await settle();

  // Drop the final copy reply: the exact copy never arrives (N3).
  const worker = lastWorker;
  let copyId = null;
  const post = worker.postMessage;
  worker.postMessage = (message, transfer) => {
    if (message.type === "copyMedia") copyId = message.id;
    return post(message, transfer);
  };
  const onmessage = worker.onmessage;
  worker.onmessage = event => {
    if (copyId !== null && event.data?.id === copyId) return;
    return onmessage(event);
  };

  const returned = player.destroy();
  assert.equal(returned, undefined, "destroy returned a value");
  assert.equal(page.requests.size, 0, "destroy left a frame loop scheduled");

  await settle();
  assert.equal(worker.terminations, 0, "the window closed before FINAL_COPY_MS");

  assert.equal(await until(() => worker.terminations === 1), true,
    "terminate was not called once the window closed");
  assert.equal(releases, 1, "the lock was not released once");
  assert.equal(store.writes.length, 1, "the mirror was not committed on the copy timeout");
  assert.equal(store.writes[0].record.payloadDigest, sha256(changed));
  assert.equal(page.contexts[0].state, "closed", "the audio context was not closed");
});

test("a worker that never answers shutdown is terminated within FINAL_COPY_MS", async () => {
  let releases = 0;
  const { page, store, player } = openPlayer({
    saveLock: async () => ({ release() { releases += 1; } }),
  });
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();

  const changed = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.generation = 1;
  page.tick();
  await settle();

  // The copy replies normally; shutdown hangs forever.
  lastAdapter.shutdown = () => new Promise(() => {});

  player.destroy();
  await settle();
  assert.equal(lastWorker.terminations, 0, "the window closed before FINAL_COPY_MS");

  assert.equal(await until(() => lastWorker.terminations === 1), true,
    "terminate was not called once shutdown timed out");
  assert.equal(releases, 1, "the lock was not released once");
  assert.equal(store.writes.length, 1, "the final write did not land");
  assert.equal(store.writes[0].record.payloadDigest, sha256(changed));
});

test("destroy during a superseding load never writes the new core into the old key (CR-01)", async () => {
  const { store, player } = await loadWithBattery(1);
  const worker = lastWorker;
  const onmessage = worker.onmessage;
  // Hold the next load's reply so the load stays in flight: the worker has
  // already installed its new core, but the player has not finished the old
  // session yet. Only the load reply (it alone carries fps and geometry) is
  // held; the drain's copy reply must still land so the load can be posted.
  let heldLoad = null;
  worker.onmessage = event => {
    if (heldLoad === null && event.data?.fps !== undefined) {
      heldLoad = event.data;
      return;
    }
    return onmessage(event);
  };

  const pending = player.load(cartridge(2));
  assert.equal(await until(() => heldLoad !== null), true,
    "the superseding load reply was not held");

  // The worker's core now reports the new game's media.
  const newMedia = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.media = newMedia;

  // Deliver the load reply, then destroy in the same turn before the load
  // continuation can finish the old session. The destroy's copy would read the
  // new core and write it into the old key.
  onmessage({ data: heldLoad });
  player.destroy();
  await pending;
  await settle();

  assert.equal(store.writes.length, 0,
    "destroy wrote the new core's media into the old session's key");
  assert.equal(
    store.writes.some(write => write.record.payloadDigest === sha256(newMedia)), false,
    "the new core's media reached the old key");
});

test("a store write that never settles cannot keep the worker alive (WR-01)", async () => {
  const { page, store, player } = openPlayer();
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();

  // Change the core's media and wedge the store: the flush's write never settles.
  const changed = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.media = changed;
  globalThis.fakeCore.generation = 1;
  const started = [];
  store.write = (_key, record) => {
    started.push(record);
    return new Promise(() => {});
  };
  void player.flushSave().catch(() => {});
  assert.equal(await until(() => started.length === 1), true,
    "the flush write never started");

  player.destroy();
  assert.equal(await until(() => lastWorker.terminations === 1, { timeout: 4000 }), true,
    "a wedged store prevented terminate");
  assert.equal(page.contexts[0].state, "closed", "the audio context was not closed");
});

test("a worker failure during a load releases the previous save lock (WR-02)", async () => {
  let releases = 0;
  const { player } = openPlayer({
    saveLock: async () => ({ release() { releases += 1; } }),
  });
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();
  assert.equal(releases, 0, "the lock went before the failure");

  // Fail the worker as soon as the next load is posted, so its request rejects
  // with stopped and no reply ever arrives.
  const worker = lastWorker;
  const post = worker.postMessage;
  let loads = 0;
  worker.postMessage = (message, transfer) => {
    const sent = post(message, transfer);
    if (message.type === "load") {
      loads += 1;
      if (loads === 1) worker.onerror?.({});
    }
    return sent;
  };

  await player.load(cartridge(2));
  await settle();

  assert.equal(releases, 1, "the worker-failure load left the previous lock held");
  assert.equal(player.exportSave().ok, false, "the dead session is still exportable");
  assert.equal(lastWorker.terminations, 1, "the failed worker was not terminated");
  player.destroy();
});

test("an onState that throws on playing leaves the installed session exportable (WR-03)", async () => {
  let releases = 0;
  const { player } = openPlayer({
    onState: state => {
      if (state.state === "playing") throw new Error("host bug");
    },
    saveLock: async () => ({ release() { releases += 1; } }),
  });
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);

  await assert.rejects(player.load(cartridge()), /host bug/);
  await settle();

  assert.equal(player.exportSave().ok, true,
    "the host throw disabled the session the load installed");
  assert.equal(releases, 0, "the host throw released the installed session's lock");
  player.destroy();
});

test("a failed load reports no stale save verdict (IN-03)", async () => {
  const states = [];
  const { player } = openPlayer({ onState: state => states.push(state) });
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();
  assert.equal(states.at(-1).saveState, "fresh");

  await assert.rejects(player.load(new Uint8Array([1, 2, 3])));
  const error = states.at(-1);
  assert.equal(error.state, "error");
  assert.equal(error.saveState, null, "the failed load reported the previous save verdict");
  assert.equal(error.saveStatus, "idle");
  assert.equal(error.saveNotice, null);
  player.destroy();
});

// The host-level cases drive the worker factory directly: the adapter always
// posts `advances: 0`, so only the factory's own host state can refuse an import
// after play has started.
const systems = {
  a78: {
    module: "libfuturo-a7800.mjs",
    wasm: "libfuturo-a7800.wasm",
    profiles: SYSTEMS.a78.profiles,
    audioRate: 48000,
    maxBytes: SYSTEMS.a78.maxBytes,
    mediaMaxBytes: protocol.MEDIA_MAX_BYTES.a78,
  },
};

const initPayload = {
  type: "init",
  protocolVersion: protocol.PROTOCOL_VERSION,
  protocolUrl: PROTOCOL_URL,
  pacingUrl: PACING_URL,
  hostUrl: HOST_URL,
  assetBase: FAKE_GLUE,
  systems,
};

const loadModule = async url => {
  if (url === PROTOCOL_URL) return protocol;
  if (url === PACING_URL) return pacing;
  if (url === HOST_URL) return { createInProcessHost };
  return import(url);
};

// A worker factory with a recording transport that returns each frame buffer, so
// the pool never starves. The producer runs on an injected clock; a test pumps
// one console period to fire the first half-frame deadline and advance once.
function openCore() {
  installPage();
  const sent = [];
  let core;
  let clockNow = 0;
  let nextTimerId = 0;
  const timers = [];
  const clock = {
    advance(ms) { clockNow += ms; return clockNow; },
    runDue() {
      for (;;) {
        timers.sort((a, b) => a.at - b.at);
        if (timers.length === 0 || timers[0].at > clockNow + 1e-9) return;
        timers.shift().fn();
      }
    },
  };
  const post = (message, transfer) => {
    sent.push({ message, transfer });
    if (message.type === "frame") {
      void core.receive({
        type: "release", buffer: transfer[0], slot: message.slot, pool: message.pool,
      });
    }
  };
  core = createWorkerCore({
    post,
    loadModule,
    now: () => clockNow,
    setTimer: (fn, ms) => {
      nextTimerId += 1;
      timers.push({ id: nextTimerId, at: clockNow + ms, fn });
      return nextTimerId;
    },
    clearTimer: id => {
      const index = timers.findIndex(entry => entry.id === id);
      if (index >= 0) timers.splice(index, 1);
    },
  });
  return { core, sent, clock };
}

async function loadCore(seed = 1) {
  const { core, sent, clock } = openCore();
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, seed);
  await core.receive(initPayload);
  await core.receive({
    type: "load", id: 1, epoch: 0, bytes: cartridge(),
    maxBytes: systems.a78.maxBytes, system: "a78", region: "ntsc", attached: false,
  });
  const loaded = sent.find(entry => entry.message.id === 1).message;
  assert.equal(loaded.ok, true, JSON.stringify(loaded));
  assert.equal(loaded.epoch, 1);
  return { core, sent, clock };
}

test("an import after a positive advance is refused and leaves the media unchanged", async () => {
  const { core, sent, clock } = await loadCore(1);
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  clock.advance(1000 / 60);
  clock.runDue();
  await settle();
  const before = Uint8Array.from(globalThis.fakeCore.media);

  await core.receive({
    type: "importMedia", id: 2, epoch: 1, bytes: savedBytes(A78_EXTENT, 5), advances: 0,
  });
  const refused = sent.find(entry => entry.message.id === 2).message;
  assert.equal(refused.ok, false);
  assert.equal(refused.code, "refused", JSON.stringify(refused));
  assert.equal(globalThis.fakeCore.imports.length, 0, "a refused import reached the core");
  assert.deepEqual(globalThis.fakeCore.media, before, "a refused import changed the media");

  await core.receive({ type: "shutdown" });
});

test("an oversized import returns limit before the core is asked to import", async () => {
  const { core, sent } = await loadCore(1);
  const oversized = new Uint8Array(protocol.MEDIA_MAX_BYTES.a78 + 1);

  await core.receive({
    type: "importMedia", id: 2, epoch: 1, bytes: oversized, advances: 0,
  });
  const limited = sent.find(entry => entry.message.id === 2).message;
  assert.equal(limited.ok, false);
  assert.equal(limited.code, "limit", JSON.stringify(limited));
  assert.equal(globalThis.fakeCore.imports.length, 0, "an oversized import allocated and imported");

  await core.receive({ type: "shutdown" });
});

// N6/P8: one recording across the real adapter and worker factory proves the
// destroy chain stop -> exact copy -> lock release -> shutdown -> terminate ->
// close. A lock released before the copy, or a shutdown before the lock, would
// put the events out of order.
test("destroy records stop, the exact copy, the lock, shutdown, terminate and close in order", async () => {
  const order = [];
  const lock = { release() { order.push("lock_release"); } };
  const page = installPage();
  const store = makeStore();
  const player = createPlayer(page.canvas, {
    assetBase: FAKE_GLUE,
    files: {
      saveRules: new URL("saves.mjs", SHIPPED).href,
      coreProtocol: new URL("core-protocol.mjs", SHIPPED).href,
      pacing: new URL("pacing.mjs", SHIPPED).href,
      host: new URL("in-process-host.mjs", SHIPPED).href,
      workerHost: "worker-bridge.mjs",
    },
    saveStore: store,
    saveLock: async () => lock,
    legacyIndexedDB: null,
    saveIntervalMs: 100000,
  });
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();

  const worker = lastWorker;
  const adapter = lastAdapter;
  assert.ok(worker && adapter, "the player did not build the worker bridge");

  let copyId = null;
  const post = worker.postMessage;
  worker.postMessage = (message, transfer) => {
    order.push(`post:${message.type}`);
    if (message.type === "copyMedia") copyId = message.id;
    return post(message, transfer);
  };
  const onmessage = worker.onmessage;
  worker.onmessage = event => {
    if (copyId !== null && event.data?.id === copyId) order.push("copy_reply");
    return onmessage(event);
  };
  let finished;
  const finishedPromise = new Promise(resolve => { finished = resolve; });
  const terminate = worker.terminate;
  worker.terminate = () => {
    order.push("terminate");
    terminate();
    finished();
  };
  const close = adapter.close;
  adapter.close = () => {
    order.push("close");
    return close();
  };

  player.destroy();
  await finishedPromise;
  await settle();

  const index = name => order.indexOf(name);
  for (const name of ["post:stop", "post:copyMedia", "copy_reply", "lock_release",
    "post:shutdown", "terminate", "close"]) {
    assert.ok(index(name) >= 0, `missing ${name}: ${order.join(", ")}`);
  }
  assert.ok(index("post:stop") < index("post:copyMedia"), order.join(", "));
  assert.ok(index("post:copyMedia") < index("copy_reply"),
    `the lock could be released before the copy reply: ${order.join(", ")}`);
  assert.ok(index("copy_reply") < index("lock_release"),
    `the lock was not released after the exact copy: ${order.join(", ")}`);
  assert.ok(index("lock_release") < index("post:shutdown"),
    `shutdown posted before the lock was released: ${order.join(", ")}`);
  assert.ok(index("post:shutdown") < index("terminate"), order.join(", "));
  assert.ok(index("terminate") < index("close"), order.join(", "));
  assert.equal(worker.terminations, 1, "terminate was not called exactly once");
  const afterTerminate = order.slice(index("terminate") + 1);
  assert.deepEqual(afterTerminate.filter(entry => entry.startsWith("post:")), [],
    `a message was posted after terminate: ${afterTerminate.join(", ")}`);
});

test("a worker failure during a load fails closed instead of returning to playing", async () => {
  const states = [];
  let fired = false;
  const { page, player } = openPlayer({
    onState: state => states.push(state),
    saveLock: async () => {
      // Fail the worker once, from inside the save decision, after the load
      // reply and before start() (CR-02).
      if (!fired) {
        fired = true;
        lastWorker.onerror?.({});
      }
      return { release() {} };
    },
  });
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);

  await player.load(cartridge());
  await settle();

  const seen = states.map(state => state.state);
  assert.ok(!seen.includes("playing"), `the player returned to playing: ${seen.join(" -> ")}`);
  assert.equal(seen.at(-1), "error");
  assert.equal(lastWorker.terminations, 1, "the failed worker was terminated exactly once");
  assert.equal(page.requests.size, 0, "a frame loop was scheduled on the terminated worker");
  const draws = page.draws.length;
  page.ticks(2);
  assert.equal(page.draws.length, draws, "a frame was drawn after the failure");
  player.destroy();
});
