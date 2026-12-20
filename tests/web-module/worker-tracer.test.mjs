// SPDX-License-Identifier: Apache-2.0
// The worker tracer, v3: one load, one input, one pooled frame, one audio port
// attach and one ring report cross a real structured-clone boundary and arrive
// at the adapter's event sink. The producer runs on the worker's injected clock,
// so a test pumps one wake per refresh; no display timestamp reaches the worker
// and no audio sample reaches the main thread.
import assert from "node:assert/strict";
import test from "node:test";
import { MessageChannel } from "node:worker_threads";

import { createWorkerCore } from "../../examples/browser-player/core-worker.mjs";
import { createWorkerHost } from "../../examples/browser-player/worker-host.mjs";
import * as protocol from "../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../examples/browser-player/in-process-host.mjs";
import { SYSTEMS, createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import * as pacing from "../../examples/browser-player/pacing.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { createFakeWorker } from "./fake-worker.mjs";
import { lastAdapter, lastWorker } from "./fake-glue/worker-bridge.mjs";

const FAKE_GLUE = new URL("./fake-glue/", import.meta.url).href;
const SHIPPED = new URL("../../examples/browser-player/", import.meta.url).href;
const PROTOCOL_URL = "test:protocol";
const PACING_URL = "test:pacing";
const HOST_URL = "test:host";
const FRAME_MS = 1000 / 60;

// The worker's init payload: every module URL and the per-system table, exactly
// as the player builds it. The system entry carries no `name`; the worker adds
// it from the table key.
const systems = {
  a78: {
    module: "libfuturo-a7800.mjs",
    wasm: "libfuturo-a7800.wasm",
    profiles: SYSTEMS.a78.profiles,
    audioRate: 48000,
    maxBytes: SYSTEMS.a78.maxBytes,
    mediaMaxBytes: protocol.MEDIA_MAX_BYTES.a78,
    resetBits: SYSTEMS.a78.resetBits,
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

function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

const descriptor = () => ({ name: "a78", maxBytes: systems.a78.maxBytes });

const loadModule = async url => {
  if (url === PROTOCOL_URL) return protocol;
  if (url === PACING_URL) return pacing;
  if (url === HOST_URL) return { createInProcessHost };
  return import(url);
};

// A mutable fake clock for the worker's producer, so one wake runs per refresh.
function fakeClock() {
  let now = 0;
  let nextId = 0;
  const timers = [];
  return {
    now: () => now,
    setTimer: (fn, ms) => {
      nextId += 1;
      timers.push({ id: nextId, at: now + ms, fn });
      return nextId;
    },
    clearTimer: id => {
      const index = timers.findIndex(entry => entry.id === id);
      if (index >= 0) timers.splice(index, 1);
    },
    set(value) { now = value; },
    advance(ms) { now += ms; return now; },
    runDue() {
      for (;;) {
        timers.sort((a, b) => a.at - b.at);
        if (timers.length === 0 || timers[0].at > now + 1e-9) return;
        timers.shift().fn();
      }
    },
  };
}

function ringReport(fields = {}) {
  return {
    fill: 1152,
    underruns: 0,
    drops: 0,
    received: 2400,
    currentFrame: 480,
    sampleRate: 48000,
    at: 1000,
    ...fields,
  };
}

test("the worker factory exchanges a validated load, a pooled frame, a release and a ring", async () => {
  installPage();
  const sent = [];
  const clock = fakeClock();
  let core;
  const post = (message, transfer) => {
    sent.push({ message, transfer });
    // The pool has three buffers, so a harness that never releases starves on
    // the fourth frame. Return each frame buffer as soon as it is sent.
    if (message.type === "frame") {
      void core.receive({
        type: "release", buffer: transfer[0], slot: message.slot, pool: message.pool,
      });
    }
  };
  core = createWorkerCore({
    post, loadModule, now: clock.now, setTimer: clock.setTimer, clearTimer: clock.clearTimer,
  });

  await core.receive(initPayload);
  const ready = sent.at(-1).message;
  assert.equal(ready.type, "ready");
  assert.equal(ready.ok, true);
  assert.equal(ready.protocolVersion, protocol.PROTOCOL_VERSION);

  await core.receive({
    type: "load", id: 1, epoch: 0, bytes: cartridge(),
    maxBytes: systems.a78.maxBytes, system: "a78", region: "ntsc", attached: false,
  });
  const loaded = sent.find(entry => entry.message.id === 1).message;
  assert.equal(loaded.ok, true, JSON.stringify(loaded));
  assert.equal(loaded.epoch, 1);
  assert.deepEqual(loaded.geometry, { width: 4, height: 2, parNum: 6, parDen: 7 });
  assert.equal(globalThis.fakeCore.loads.length, 1);

  // The audio port is transferred once; the worker is its sole sender.
  const { port1, port2 } = new MessageChannel();
  port2.on("message", () => {});
  port2.start();
  await core.receive({ type: "attachAudio", id: 2, epoch: 1, port: port1 });
  const attached = sent.find(entry => entry.message.id === 2).message;
  assert.equal(attached.type, "audioAttached");
  assert.equal(attached.ok, true);

  // `input` is fire-and-forget; the producer starts on the first one after a
  // successful load. Pumping the injected clock one console period fires the
  // first half-frame deadline and advances once.
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  clock.advance(FRAME_MS);
  clock.runDue();
  await settle();

  const frames = sent.filter(entry => entry.message.type === "frame");
  assert.equal(frames.length, 1, "one frame for one advance");
  assert.equal(frames[0].message.pixels.length, 32, "the frame is the 4x2 picture");
  assert.equal(frames[0].message.advances, 1);
  assert.equal(frames[0].transfer.length, 1);
  assert.equal(frames[0].transfer[0], frames[0].message.pixels.buffer,
    "only the pool buffer is transferred, never the wasm heap");
  // No v2 acknowledgement and no sample crosses the main-thread boundary.
  assert.equal(sent.filter(entry => entry.message.type === "tickDone").length, 0);
  assert.equal(sent.filter(entry => entry.message.type === "audio").length, 0);

  // A worklet report on the entangled end becomes one forwarded `ring`.
  port2.postMessage(ringReport());
  await settle();
  const ring = sent.filter(entry => entry.message.type === "ring").at(-1)?.message;
  assert.ok(ring, "the ring report was not forwarded");
  assert.equal(ring.epoch, 1);
  assert.equal(ring.advances, 1);
  assert.equal(ring.fill, 1152);
  assert.equal(Number.isInteger(ring.seq), true);

  // A stale epoch is dropped: it never changes the input mask. Stop production
  // first, so a frame would only come from the stale command itself.
  await core.receive({ type: "stop", epoch: 1 });
  const advanced = globalThis.fakeCore.frames.length;
  const frameCount = sent.filter(entry => entry.message.type === "frame").length;
  await core.receive({ type: "input", epoch: 99, buttons: 5, audio: false });
  clock.advance(FRAME_MS);
  clock.runDue();
  await settle();
  assert.equal(sent.filter(entry => entry.message.type === "frame").length, frameCount);
  assert.equal(globalThis.fakeCore.frames.length, advanced);

  // A malformed command is an error value with the protocol code.
  await core.receive({ type: "nope", epoch: 1 });
  const error = sent.filter(entry => entry.message.type === "error").at(-1).message;
  assert.equal(error.code, "protocol");
  assert.equal(Number.isInteger(error.epoch), true);
  assert.equal(Number.isInteger(error.seq), true);

  await core.receive({ type: "shutdown" });
  assert.equal(sent.at(-1).message.type, "closed");
  // Later commands are ignored once the worker is finished.
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  assert.equal(sent.at(-1).message.type, "closed");
  port2.close();
});

test("the adapter delivers the frame and the ring through onEvent", async () => {
  installPage();
  const events = [];
  const worker = createFakeWorker({ loadModule });
  const adapter = createWorkerHost({
    workerUrl: "core-worker.mjs",
    protocol,
    onEvent: event => events.push(event),
    init: initPayload,
    createWorker: () => worker,
  });
  await adapter.ready;

  const reply = await adapter.load(cartridge(), {
    system: descriptor(), region: "ntsc", attached: false,
  });
  assert.equal(reply.ok, true, JSON.stringify(reply));
  assert.equal(reply.epoch, 1);

  // The node port is transferred to the worker; the entangled end sends reports.
  const { port1, port2 } = new MessageChannel();
  port2.on("message", () => {});
  port2.start();
  const attach = await adapter.attachAudio(port1);
  assert.equal(attach.ok, true);

  adapter.input({ buttons: 0, audio: false });
  // Let the worker receive the input and arm its producer, then pump one wake
  // and flush what it produced to the adapter's sink.
  await settle();
  worker.clock.advance(FRAME_MS);
  worker.runDueTimers();
  await worker.drain();
  await settle();

  const frame = events.find(event => event.type === "frame");
  assert.ok(frame, "the frame reached the sink");
  assert.equal(frame.epoch, 1);
  assert.equal(frame.pixels.length, 32);
  // The fake core's picture is the zero-filled 4x2 heap window at offset 0.
  assert.deepEqual([...frame.pixels], Array(32).fill(0));
  assert.equal(events.find(event => event.type === "tickDone"), undefined,
    "a v2 acknowledgement reached the sink");

  port2.postMessage(ringReport());
  await settle();
  await worker.drain();
  const ring = events.filter(event => event.type === "ring").at(-1);
  assert.ok(ring, "the ring reached the sink");
  assert.equal(ring.fill, 1152);
  assert.equal(ring.advances, 1);
  adapter.terminate();
  port2.close();
});

test("the player loads, advances and draws a frame produced in the worker", async () => {
  const page = installPage();
  const states = [];
  const player = createPlayer(page.canvas, {
    assetBase: FAKE_GLUE,
    files: {
      saveRules: new URL("saves.mjs", SHIPPED).href,
      coreProtocol: new URL("core-protocol.mjs", SHIPPED).href,
      pacing: new URL("pacing.mjs", SHIPPED).href,
      host: new URL("in-process-host.mjs", SHIPPED).href,
      workerHost: "worker-bridge.mjs",
    },
    onState: state => states.push(state),
    saveStore: {
      async read() { return null; },
      async write() { return { status: "saved", revision: 1 }; },
      async delete() { return { deleted: true }; },
    },
    saveLock: async () => ({ release() {} }),
    legacyIndexedDB: null,
    saveIntervalMs: 100000,
  });

  await player.load(cartridge());
  await settle();
  assert.equal(states.at(-1)?.state, "playing");
  const worker = lastWorker;
  assert.ok(worker, "the bridge created the fake worker");

  // The first refresh posts the input; the pumped producer advances the core and
  // delivers the frame, which now paints on arrival (no paint since the last rAF).
  const drawn = page.draws.length;
  page.tick();
  await settle();
  assert.equal(globalThis.fakeCore.frames.length, 1, "the worker advanced once");
  const frames = worker.sent.filter(message => message.type === "frame");
  assert.equal(frames.length, 1, "one delivered frame");
  assert.equal(frames[0].pixels.length, 32);
  // The fake core's picture is the zero-filled 4x2 heap window at offset 0.
  assert.deepEqual([...frames[0].pixels], Array(32).fill(0));
  assert.equal(page.draws.length, drawn + 1,
    "the frame paints on arrival before the next rAF");

  // The second refresh advances again; the delivered frame paints on arrival.
  page.tick();
  await settle();
  assert.equal(page.draws.length, drawn + 2, "the second frame painted on arrival");
  assert.equal(globalThis.fakeCore.frames.length, 2, "the producer advanced a second frame");

  // The third refresh proves production keeps its own cadence.
  page.tick();
  await settle();
  assert.equal(globalThis.fakeCore.frames.length, 3);

  player.destroy();
  await settle();
});

// A synthetic frame delivered through the adapter's sink exactly as the worker's
// postMessage would. A distinct fill proves which frame painted.
function syntheticFrame({ seq, advances, fill }) {
  return {
    type: "frame", epoch: 1, seq, advances, width: 4, height: 2,
    pixels: new Uint8Array(32).fill(fill),
  };
}

test("a frame paints on arrival and two in one refresh coalesce to one paint (D-08)", async () => {
  const { page, player, worker } = await openWorkerPlayer();
  const drawn = page.draws.length;
  // Two frames in one display frame, both after the last rAF. The first paints on
  // arrival; the second sets the dirty flag and waits for the next rAF.
  worker.onmessage({ data: syntheticFrame({ seq: 10, advances: 1, fill: 0x11 }) });
  await settle();
  assert.equal(page.draws.length, drawn + 1, "the first frame did not paint on arrival");
  const firstPaint = page.draws.at(-1).source.put.data;
  assert.deepEqual([...firstPaint], Array(firstPaint.length).fill(0x11),
    "the arrival paint is not the first frame");
  worker.onmessage({ data: syntheticFrame({ seq: 11, advances: 2, fill: 0x22 }) });
  await settle();
  assert.equal(page.draws.length, drawn + 1, "two frames in one refresh painted twice");
  // The next rAF paints the deferred second frame; the tick's own advance may
  // deliver another frame, but the paint delta is exactly one and it is the
  // deferred frame.
  page.tick();
  await settle();
  assert.equal(page.draws.length, drawn + 2, "the deferred frame did not paint at the next rAF");
  const deferredPaint = page.draws.at(-1).source.put.data;
  assert.deepEqual([...deferredPaint], Array(deferredPaint.length).fill(0x22),
    "the deferred frame is not the one painted");
  player.destroy();
  await settle();
});

test("the layout guard paints once, not twice, in one display frame (IN-01)", async () => {
  const { page, player } = await openWorkerPlayer();
  // A new parent makes presentLatest take the layout-guard path, as the first
  // frame after a box change does. arrange() paints; presentLatest must not
  // paint a second time for the same frame.
  page.canvas.parentElement = { getBoundingClientRect: () => ({ ...page.box }) };
  const drawn = page.draws.length;
  lastWorker.onmessage({ data: syntheticFrame({ seq: 20, advances: 1, fill: 0x44 }) });
  await settle();
  assert.equal(page.draws.length - drawn, 1,
    "the layout-guard path ran two paint passes in one display frame");
  player.destroy();
  await settle();
});

test("a frame or ring queued before teardown paints and emits nothing (IN-03)", async () => {
  const { page, player, worker, states } = await openWorkerPlayer();
  const drawn = page.draws.length;
  const emitted = states.length;
  player.destroy();
  // Do not settle: the async shutdown/terminate chain has not finished, so a
  // frame or ring already queued can still cross the adapter's event sink.
  worker.onmessage({ data: syntheticFrame({ seq: 21, advances: 1, fill: 0x55 }) });
  worker.onmessage({ data: {
    type: "ring", epoch: 1, seq: 99, advances: 1, fill: 0, underruns: 0, drops: 0,
    received: 0, currentFrame: 0, sampleRate: 48000, at: 1, tails: [], frameTimes: [],
  } });
  await settle();
  assert.equal(page.draws.length, drawn, "a frame painted after destroy");
  assert.equal(states.length, emitted, "a ring emitted player state after destroy");
});

// The same shipped player and worker bridge, with the worklet node reachable so
// a test can deliver the events a browser would (P7, P8).
async function openWorkerPlayer() {
  const page = installPage();
  const states = [];
  const player = createPlayer(page.canvas, {
    assetBase: FAKE_GLUE,
    files: {
      saveRules: new URL("saves.mjs", SHIPPED).href,
      coreProtocol: new URL("core-protocol.mjs", SHIPPED).href,
      pacing: new URL("pacing.mjs", SHIPPED).href,
      host: new URL("in-process-host.mjs", SHIPPED).href,
      workerHost: "worker-bridge.mjs",
    },
    onState: state => states.push(state),
    saveStore: {
      async read() { return null; },
      async write() { return { status: "saved", revision: 1 }; },
      async delete() { return { deleted: true }; },
    },
    saveLock: async () => ({ release() {} }),
    legacyIndexedDB: null,
    saveIntervalMs: 100000,
  });
  await player.load(cartridge());
  await settle();
  assert.equal(states.at(-1)?.state, "playing");
  const worker = lastWorker;
  assert.ok(worker, "the bridge created the fake worker");
  return { page, player, worker, states, last: () => states.at(-1) };
}

test("a processor error plays on silently and resume() rebuilds the port (P7)", async () => {
  const { page, player, worker, last } = await openWorkerPlayer();
  assert.equal(page.nodes.length, 1, "the player did not open a worklet node");
  const node = page.nodes[0];
  assert.equal(typeof node.onprocessorerror, "function", "no processor-error relay");

  // The browser reports a dead processor: the player relays it, the worker stops
  // release and emits a failed ring, and the picture keeps playing.
  node.onprocessorerror();
  await settle();
  await worker.drain();
  await settle();
  assert.equal(last().audioBlocked, true, "the failure was not reported as blocked");
  assert.equal(last().state, "playing", "the game stopped");
  const frames = globalThis.fakeCore.frames.length;
  page.ticks(2);
  await settle();
  assert.ok(globalThis.fakeCore.frames.length > frames, "the core stopped advancing");
  assert.equal(page.messages.filter(message => message.samples).length, 0,
    "audio samples reached the worklet after the failure");

  // resume() from the control is the retry: a new node, a new port, audio back.
  player.resume();
  await settle();
  assert.equal(last().audioBlocked, false, "the retry did not clear the block");
  assert.equal(page.nodes.length, 2, "the retry did not build a new worklet node");
  page.tick();
  await settle();
  assert.ok(page.messages.some(message => message.samples?.length > 0),
    "no audio reached the new port after the retry");
  player.destroy();
  await settle();
});

test("a retry detaches the replaced node and survives its late processor error (WR-02)", async () => {
  const { page, player, worker, last } = await openWorkerPlayer();
  const first = page.nodes[0];
  const disconnects = new Map();
  const watch = node => {
    node.disconnect = () => { disconnects.set(node, (disconnects.get(node) ?? 0) + 1); };
  };
  watch(first);
  // The handler a browser would still hold from the replaced node.
  const late = first.onprocessorerror;
  first.onprocessorerror();
  await settle();
  await worker.drain();
  await settle();
  assert.equal(last().audioBlocked, true, "the failure was not reported as blocked");

  // A failed retry must still disconnect the node it replaced: the catch used
  // to skip previous.disconnect() and leak a connected node per attempt.
  const attach = lastAdapter.attachAudio;
  lastAdapter.attachAudio = () => Promise.reject({ ok: false, code: "failed" });
  player.resume();
  await settle();
  assert.equal(page.nodes.length, 2, "the retry did not build a new worklet node");
  assert.equal(first.onprocessorerror, null, "the replaced node's handler was not detached");
  assert.equal(disconnects.get(first), 1, "a failed attach leaked the previous node");
  assert.equal(last().audioBlocked, true, "a failed retry should stay blocked");

  // The next retry succeeds. A late error from the first node must not relay:
  // it would mark the freshly attached session failed.
  const second = page.nodes[1];
  watch(second);
  lastAdapter.attachAudio = attach;
  player.resume();
  await settle();
  assert.equal(page.nodes.length, 3, "the second retry did not build a new node");
  assert.equal(last().audioBlocked, false, "the successful retry did not clear the block");
  assert.equal(disconnects.get(second), 1, "the successful retry did not disconnect the replaced node");
  late();
  await settle();
  await worker.drain();
  await settle();
  assert.equal(last().audioBlocked, false,
    "a late error from the replaced node failed the new session");
  player.destroy();
  await settle();
});

test("worklet underruns and drops reach the ring event and the player state (P8)", async () => {
  const { page, player, worker, last } = await openWorkerPlayer();
  const port = page.nodes[0].port;
  assert.equal(typeof port.onmessage, "function", "the worker did not attach the port");

  // Advance one refresh so the worker has at least one frame-time entry: the
  // ring then carries the worker-clock emission into the player state (D-09, W2).
  page.tick();
  await settle();

  // A worklet report with non-zero counters: the worker forwards it and the
  // player exposes it in state, never through the transferred port.
  port.onmessage({ data: ringReport({ fill: 900, underruns: 2, drops: 3 }) });
  await settle();
  await worker.drain();
  await settle();
  assert.equal(last().ring?.fill, 900, "the fill did not reach the player state");
  assert.equal(last().ring?.underruns, 2, "the underruns did not reach the player state");
  assert.equal(last().ring?.drops, 3, "the drops did not reach the player state");
  // The player's lastRing rebuild copies the frame times, so the page mirror
  // carries them with no new hook.
  const frameTimes = last().ring?.frameTimes;
  assert.ok(Array.isArray(frameTimes) && frameTimes.length > 0,
    "no frame times reached the player state");
  const entry = frameTimes.at(-1);
  assert.ok(Number.isFinite(entry.at), "the last frame time has no finite worker clock");
  assert.equal(Number.isInteger(entry.advances), true, "the advance count is not an integer");
  assert.equal(entry.advances, last().ring.advances,
    "the last frame time does not match the ring's cumulative advances");
  player.destroy();
  await settle();
});
