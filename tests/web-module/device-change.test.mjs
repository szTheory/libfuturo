// SPDX-License-Identifier: Apache-2.0
// Device-change recovery over the shipped player and the real adapter + worker
// factory (LIFE-02, D-08): a guarded devicechange or an unexpected context
// suspension while playing flushes the ring and resumes, a resume that cannot
// complete surfaces the existing sound control while the game keeps playing, the
// flush re-prime counts no underrun, the device path never touches the save
// session and never attaches a second audio node, and a page without the
// optional mediaDevices API still loads and plays.
import assert from "node:assert/strict";
import test from "node:test";
import { setTimeout as delay } from "node:timers/promises";

import { AudioRing, RING_TARGET } from "../../examples/browser-player/audio-worklet.mjs";
import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { lastWorker } from "./fake-glue/worker-bridge.mjs";

const FAKE_GLUE = new URL("./fake-glue/", import.meta.url).href;
const SHIPPED = new URL("../../examples/browser-player/", import.meta.url).href;
const A78_EXTENT = 34816;

// Deterministic media spans; a different seed is a different payload.
const savedBytes = (extent, seed = 1) => Uint8Array.from(
  { length: extent }, (_unused, index) => (index * 7 + seed) & 0xff);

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

function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

// A store that records every write, so a device change can prove it adds none.
function makeStore() {
  const writes = [];
  return {
    writes,
    async read() { return null; },
    async write(key, record) {
      writes.push({ key, record });
      return { status: "saved", revision: record.revision };
    },
    async delete() { return { deleted: true }; },
  };
}

function openPlayerOn(page, states, store) {
  return createPlayer(page.canvas, {
    assetBase: FAKE_GLUE,
    files: {
      saveRules: new URL("saves.mjs", SHIPPED).href,
      coreProtocol: new URL("core-protocol.mjs", SHIPPED).href,
      pacing: new URL("pacing.mjs", SHIPPED).href,
      host: new URL("in-process-host.mjs", SHIPPED).href,
      workerHost: "worker-bridge.mjs",
    },
    onState: state => states.push(state),
    saveStore: store,
    saveLock: async () => ({ release() {} }),
    legacyIndexedDB: null,
    saveIntervalMs: 100000,
  });
}

// The shipped player through the real adapter and worker factory, with a real
// save session installed from seeded media, so a "no save write" assertion has a
// non-zero baseline and is not vacuous.
async function openWorkerPlayer() {
  const page = installPage();
  const states = [];
  const store = makeStore();
  const player = openPlayerOn(page, states, store);
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();
  assert.equal(states.at(-1)?.state, "playing", "the player did not reach playing");
  assert.equal(player.exportSave().ok, true, "the save session did not install");
  assert.equal(page.nodes.length, 1, "the player did not open exactly one worklet node");
  const worker = lastWorker;
  assert.ok(worker, "the bridge created the fake worker");
  return { page, player, worker, states, store, last: () => states.at(-1) };
}

const flushes = page => page.messages.filter(message => message.flush === true).length;
const samples = page => page.messages.filter(message => message.samples?.length > 0).length;

test("a devicechange while playing flushes the ring and writes no save", async () => {
  const { page, player, worker, store, last } = await openWorkerPlayer();
  // Move the core bytes and let one tick report them, then flush so the store
  // holds a non-zero write baseline: a device change must not add to it.
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.generation = 1;
  page.tick();
  await settle();
  await player.flushSave();
  assert.ok(store.writes.length > 0, "the baseline flush did not write");

  const flushed = flushes(page);
  const nodes = page.nodes.length;
  const writes = store.writes.length;

  page.deviceChange();
  await settle();
  await worker.drain();
  await settle();

  assert.ok(flushes(page) > flushed, "the device change did not flush the ring");
  assert.equal(last().state, "playing");
  assert.equal(page.nodes.length, nodes, "the recovery attached another audio node");
  assert.equal(store.writes.length, writes, "the device handler wrote to the save store");

  // Audio still flows after the flush: a refresh produces samples on the port.
  page.tick();
  await settle();
  assert.ok(samples(page) > 0, "no audio reached the worklet after the device change");
  player.destroy();
  await settle();
});

test("an unexpected context interruption while playing flushes and resumes", async () => {
  const { page, player, worker, last } = await openWorkerPlayer();
  const context = page.contexts[0];
  assert.equal(context.state, "running", "the context did not start running");
  const flushed = flushes(page);

  context.change("interrupted");
  await settle();
  await worker.drain();
  await settle();

  assert.ok(flushes(page) > flushed, "the interruption did not flush the ring");
  assert.equal(context.state, "running", "the context did not resume");
  assert.equal(last().audioBlocked, false, "the recovered context is still blocked");
  assert.equal(last().state, "playing");
  player.destroy();
  await settle();
});

test("a context that cannot resume surfaces the sound control while the game keeps playing (N7)", async () => {
  const { page, player, last } = await openWorkerPlayer();
  const context = page.contexts[0];
  page.audioAllowed = false;
  context.change("suspended");
  assert.equal(await until(() => last().audioBlocked === true), true,
    "a failed resume did not surface the sound control");
  assert.equal(last().state, "playing", "the game stopped when audio could not resume");

  const frames = globalThis.fakeCore.frames.length;
  const before = samples(page);
  page.tick();
  await settle();
  assert.ok(globalThis.fakeCore.frames.length > frames, "the core stopped advancing");
  assert.equal(samples(page), before, "audio reached the worklet while the context was suspended");

  // The existing control clears it: resume() from a click, no new node.
  page.audioAllowed = true;
  player.resume();
  await settle();
  assert.equal(last().audioBlocked, false, "resume() did not clear the block");
  assert.equal(context.state, "running", "the context did not resume");
  assert.equal(page.nodes.length, 1, "resume() attached another audio node");
  page.tick();
  await settle();
  assert.ok(samples(page) > 0, "no audio reached the worklet after the recovery");
  player.destroy();
  await settle();
});

test("the flush re-prime counts no underrun (N6)", () => {
  // The primitive the device handler invokes through the worker and worklet: a
  // flush resets fill and primed but never the counters, so the silent re-prime
  // cannot be counted as an underrun and no stale sample is replayed as a pop.
  const ring = new AudioRing();
  ring.push(new Int16Array(RING_TARGET));
  ring.pull(new Float32Array(128));
  assert.equal(ring.primed, true, "the ring did not prime");

  ring.flush();
  const output = new Float32Array(128);
  ring.pull(output);
  assert.ok(output.every(sample => sample === 0), "the flushed ring replayed stale samples");
  assert.deepEqual([ring.underruns, ring.drops, ring.fill], [0, 0, 0],
    "the re-prime was counted as an underrun or a drop");
});

test("a page without navigator.mediaDevices still loads and plays", async () => {
  // A control player built the same way with the API present: its listener count
  // is exactly one higher than the no-device player's, proving the guarded
  // registration, not just the code shape (W2).
  const control = await openWorkerPlayer();
  const withDevice = control.page.listeners();
  assert.equal(control.page.mediaDevices.count(), 1,
    "the control player registered no device listener");
  control.player.destroy();
  await settle();
  assert.equal(control.page.listeners(), 0, "the control player leaked a listener");

  const page = installPage();
  delete globalThis.navigator.mediaDevices;
  const states = [];
  const store = makeStore();
  const player = openPlayerOn(page, states, store);
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();

  assert.equal(states.at(-1)?.state, "playing", "a page without mediaDevices did not play");
  assert.equal(player.exportSave().ok, true,
    "the save session did not install without mediaDevices");
  assert.equal(page.mediaDevices.count(), 0,
    "the player registered a device listener without the API");
  assert.equal(withDevice - page.listeners(), 1,
    "the device listener is not the one-listener difference");

  player.destroy();
  await settle();
  assert.equal(page.listeners(), 0, "the no-device player leaked a listener");
});

test("destroy removes the device listener", async () => {
  const { page, player } = await openWorkerPlayer();
  assert.equal(page.mediaDevices.count(), 1, "the player did not register a device listener");
  player.destroy();
  await settle();
  assert.equal(page.mediaDevices.count(), 0, "destroy left the device listener behind");
  assert.equal(page.listeners(), 0, "destroy left a listener behind");
});
