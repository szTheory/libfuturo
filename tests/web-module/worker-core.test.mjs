// SPDX-License-Identifier: Apache-2.0
// The worker factory contract against a recording transport: the v3 command
// surface (fire-and-forget input, attachAudio, flush, audioFailed, ring), the
// timer producer, the pending buffer and 192-sample chunking, the audio-clock
// release gate, the silent-failure path, a bounded and leak-free video pool,
// explicit skip and dropped-release accounting, media ordering and shutdown. The
// worker is driven only by the injected clock and timer, so no browser is needed.
import assert from "node:assert/strict";
import test from "node:test";

import { AudioRing, RING_TARGET } from "../../examples/browser-player/audio-worklet.mjs";
import { createWorkerCore } from "../../examples/browser-player/core-worker.mjs";
import * as protocol from "../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../examples/browser-player/in-process-host.mjs";
import { SYSTEMS } from "../../examples/browser-player/libfuturo-player.mjs";
import * as pacing from "../../examples/browser-player/pacing.mjs";
import { installPage } from "./fake-dom.mjs";

const FAKE_GLUE = new URL("./fake-glue/", import.meta.url).href;
const GLUE_URL = new URL("libfuturo-a7800.mjs", FAKE_GLUE).href;
const PROTOCOL_URL = "test:protocol";
const PACING_URL = "test:pacing";
const HOST_URL = "test:host";
const FRAME_MS = 1000 / 60;
// The audio thread pulls one 128-sample quantum every ~2.67 ms; the CR-01 ring
// model steps the clock in 4 ms quanta (192 samples) and drains them. This is
// the worklet's pull cadence, not the worker's wake interval, which is now the
// pacer's deadline.
const PULL_MS = 4;
const RESET_BIT = SYSTEMS.a78.resetBits;
const CHUNK = 192;

const systems = {
  a78: {
    module: "libfuturo-a7800.mjs",
    wasm: "libfuturo-a7800.wasm",
    profiles: SYSTEMS.a78.profiles,
    audioRate: 48000,
    maxBytes: SYSTEMS.a78.maxBytes,
    mediaMaxBytes: protocol.MEDIA_MAX_BYTES.a78,
    // The 7800 reset bits travel in the init systems entry; the worker owns the
    // hold and spends it per advance (D-17).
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

const loadModule = async url => {
  if (url === PROTOCOL_URL) return protocol;
  if (url === PACING_URL) return pacing;
  if (url === HOST_URL) return { createInProcessHost };
  return import(url);
};

function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

// A controllable worker clock and timer queue. `now()` reads `clock.now`; the
// producer's deadline chain is run by `runDue()` at the current clock, exactly as
// the fake worker and the goldens pump it.
function openCore({ loadModule: loader = loadModule } = {}) {
  installPage();
  const sent = [];
  const clock = { now: 0 };
  const timers = [];
  let nextTimerId = 0;
  const setTimer = (fn, ms) => {
    nextTimerId += 1;
    timers.push({ id: nextTimerId, at: clock.now + ms, fn });
    return nextTimerId;
  };
  const clearTimer = id => {
    const index = timers.findIndex(entry => entry.id === id);
    if (index >= 0) timers.splice(index, 1);
  };
  const core = createWorkerCore({
    post: (message, transfer) => sent.push({ message, transfer }),
    loadModule: loader,
    now: () => clock.now,
    setTimer,
    clearTimer,
  });
  const runDue = () => {
    for (;;) {
      timers.sort((a, b) => a.at - b.at);
      if (timers.length === 0 || timers[0].at > clock.now + 1e-9) return;
      timers.shift().fn();
    }
  };
  const nextDueAt = () => (timers.length ? Math.min(...timers.map(entry => entry.at)) : null);
  return { core, sent, fake: globalThis.fakeCore, clock, runDue, nextDueAt };
}

const messagesOf = (sent, type) => sent.filter(entry => entry.message.type === type);
const lastOf = (sent, type) => messagesOf(sent, type).at(-1)?.message;
const replies = (sent, id) => sent.filter(entry => entry.message.id === id);

async function init(core, overrides = {}) {
  await core.receive({ ...initPayload, ...overrides });
}

async function load(core, { id = 1, mark = 1 } = {}) {
  await core.receive({
    type: "load", id, epoch: 0, bytes: cartridge(mark),
    maxBytes: systems.a78.maxBytes, system: "a78", region: "ntsc", attached: false,
  });
  return replies;
}

// Start production: the first input after a successful load only arms the
// deadline chain (the first wake is the pacer's next deadline, half a console
// period away), so it advances no frame by itself (D-14).
async function start(core, clock, runDue, { epoch = 1, audio = false, reset } = {}) {
  clock.now = 0;
  await core.receive({
    type: "input", epoch, buttons: 0, audio, ...(reset ? { reset } : {}),
  });
  runDue();
}

// Set the clock, post the input, and run every due wake. With the pacer's
// half-frame start this yields exactly one advance per call after `start`.
async function advance(core, clock, runDue, nowMs, { epoch = 1, ...fields } = {}) {
  clock.now = nowMs;
  await core.receive({ type: "input", epoch, buttons: 0, audio: false, ...fields });
  runDue();
}

// A stand-in MessagePort: records sends, starts, and closes, and lets a test
// invoke the installed handler to simulate a worklet report or tail echo.
function fakePort() {
  const port = {
    onmessage: null,
    started: false,
    closed: false,
    sent: [],
    postMessage(message, transfer = []) {
      port.sent.push({ message, transfer });
    },
    start() { port.started = true; },
    close() { port.closed = true; },
  };
  return port;
}

const report = (overrides = {}) => ({
  fill: 100, underruns: 0, drops: 0, received: 480,
  currentFrame: 960, sampleRate: 48000, at: 1700000000000, ...overrides,
});

test("init is accepted once and a second init is refused", async () => {
  const { core, sent } = openCore();
  await init(core);
  assert.equal(messagesOf(sent, "ready").length, 1);
  assert.equal(lastOf(sent, "ready").ok, true);
  // A second init must not re-wire the worker or post a second ready.
  await init(core, { protocolVersion: "libfuturo-host-v1" });
  assert.equal(messagesOf(sent, "ready").length, 1);
});

test("a version mismatch returns the protocol code and refuses later commands", async () => {
  const { core, sent } = openCore();
  await init(core, { protocolVersion: "libfuturo-host-v1" });
  const ready = lastOf(sent, "ready");
  assert.equal(ready.ok, false);
  assert.equal(ready.code, "protocol");
  // Later commands are refused, and a request still gets an answer.
  await load(core, { id: 7 });
  const reply = replies(sent, 7)[0]?.message;
  assert.equal(reply.code, "protocol");
});

test("a protocol module without the validator fails closed with a negative ready", async () => {
  const staleProtocol = async url => {
    if (url === PROTOCOL_URL) return { PROTOCOL_VERSION: "libfuturo-host-v1" };
    return loadModule(url);
  };
  const { core, sent } = openCore({ loadModule: staleProtocol });
  await init(core);
  const ready = lastOf(sent, "ready");
  assert.ok(ready, "no ready was posted and startup would hang");
  assert.equal(ready.ok, false);
  assert.equal(ready.code, "protocol");
});

test("a host module without the factory fails closed with a negative ready", async () => {
  const incompleteHost = async url => {
    if (url === HOST_URL) return {};
    return loadModule(url);
  };
  const { core, sent } = openCore({ loadModule: incompleteHost });
  await init(core);
  const ready = lastOf(sent, "ready");
  assert.ok(ready, "no ready was posted and startup would hang");
  assert.equal(ready.ok, false);
  assert.equal(ready.code, "protocol");
  // No host was installed, so a later command is answered, not hung.
  await load(core, { id: 4 });
  assert.equal(replies(sent, 4)[0]?.message.code, "protocol");
});

test("a command before ready is dropped and a request gets the protocol code", async () => {
  const { core, sent, clock, runDue } = openCore();
  await load(core, { id: 3 });
  const reply = replies(sent, 3)[0]?.message;
  assert.equal(reply.ok, false);
  assert.equal(reply.code, "protocol");
  // A fire-and-forget input before ready is dropped silently: no frame, no error.
  await advance(core, clock, runDue, 0, { epoch: 0 });
  assert.equal(messagesOf(sent, "frame").length, 0);
  assert.equal(messagesOf(sent, "error").length, 0);
});

test("a successful load allocates three buffers and resets advances", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core, { id: 1 });
  const loaded = replies(sent, 1)[0].message;
  assert.equal(loaded.ok, true, JSON.stringify(loaded));
  assert.equal(loaded.epoch, 1);

  // The producer runs one advance per wake; three inputs with no release fill
  // the pool, and a fourth skips.
  await start(core, clock, runDue);
  for (let index = 1; index <= 3; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS);
  }
  assert.equal(messagesOf(sent, "frame").length, 3);
  assert.equal(core.stats().outstanding, 3);
  await advance(core, clock, runDue, 4 * FRAME_MS);
  assert.equal(messagesOf(sent, "frame").length, 3, "no fourth buffer exists");
  assert.equal(core.stats().skipped, 1, "the skip is counted");

  // A second load replaces the pool and resets the cumulative advance count.
  await load(core, { id: 2, mark: 2 });
  const reloaded = replies(sent, 2)[0].message;
  assert.equal(reloaded.ok, true, JSON.stringify(reloaded));
  assert.equal(reloaded.epoch, 2);
  await start(core, clock, runDue, { epoch: 2 });
  await advance(core, clock, runDue, FRAME_MS, { epoch: 2 });
  const frame = lastOf(sent, "frame");
  assert.equal(frame.advances, 1, "advances restarted at zero");
});

test("an input at the same clock produces no advance", async () => {
  const { core, sent, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  const advanced = fake.frames.length;
  await advance(core, clock, runDue, FRAME_MS);
  assert.equal(messagesOf(sent, "frame").length, 1, "a zero-delta input emits no frame");
  assert.equal(fake.frames.length, advanced, "no advance on the zero-delta input");
});

test("an invalid input posts an error and no advance", async () => {
  const { core, sent, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  const advanced = fake.frames.length;
  // Missing the required `audio` boolean.
  await core.receive({ type: "input", epoch: 1, buttons: 0 });
  assert.equal(messagesOf(sent, "error").length, 1);
  assert.equal(messagesOf(sent, "error")[0].message.code, "protocol");
  assert.equal(fake.frames.length, advanced);
});

test("a stale input is ignored and does not advance", async () => {
  const { core, sent, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  const advanced = fake.frames.length;
  // Post at the same clock, before the first deadline: no wake runs, so any
  // advance would have come from the stale input itself.
  await core.receive({ type: "input", epoch: 99, buttons: 0, audio: false });
  runDue();
  assert.equal(fake.frames.length, advanced);
  assert.equal(messagesOf(sent, "frame").length, 0);
  assert.equal(messagesOf(sent, "error").length, 0, "a stale input is dropped silently");
});

test("a core halt posts stopped and no frame", async () => {
  const { core, sent, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  fake.halt = true;
  await advance(core, clock, runDue, FRAME_MS);
  const stopped = messagesOf(sent, "stopped");
  assert.equal(stopped.length, 1);
  assert.equal(messagesOf(sent, "frame").length, 0);
});

test("a 5 ms tap is applied to exactly one advance and the next carries the release (P1, N1)", async () => {
  const { core, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  // The press and its release both land between two production wakes: the
  // display's immediate posts deliver both masks before the next console-period
  // deadline, so `latest` already holds the released mask when the wake samples.
  // A same-button press and release inside one console-period window collapse to
  // one advance (D-05): a count would add state for a case a human cannot
  // produce.
  clock.now = 4;
  await core.receive({ type: "input", epoch: 1, buttons: 1, audio: false });
  clock.now = 9;
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  runDue();
  // One advance carries the press even though the release arrived first.
  assert.deepEqual(fake.frames, [1], "the release-before-wake tap was lost");
  // The next wake carries the released mask.
  clock.now = 9 + FRAME_MS;
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  runDue();
  assert.deepEqual(fake.frames, [1, 0], "the release did not reach the next advance");
  // The press appears in exactly one consecutive run of advances.
  const runs = fake.frames.reduce(
    (count, bits, index) => count + (bits === 1 && fake.frames[index - 1] !== 1 ? 1 : 0), 0);
  assert.equal(runs, 1, "the press was applied to more than one advance");
});

test("two different buttons inside one window are both latched (D-05)", async () => {
  const { core, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  // A and B are pressed inside one production window, so both edges must reach
  // the single advance that follows. The first wake is half a console period
  // away, so the clock pumps at the console period, not at 6 ms.
  clock.now = 4;
  await core.receive({ type: "input", epoch: 1, buttons: 1, audio: false });
  clock.now = 6;
  await core.receive({ type: "input", epoch: 1, buttons: 3, audio: false });
  clock.now = FRAME_MS;
  runDue();
  assert.deepEqual(fake.frames, [3], "a second button pressed in the window was lost");
  // The following wake carries the released mask.
  clock.now = 2 * FRAME_MS;
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  runDue();
  assert.deepEqual(fake.frames, [3, 0]);
});

test("the producer wakes at the pacer's next deadline, one console period apart", async () => {
  const { core, clock, runDue, nextDueAt } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  // The first wake is the pacer's next deadline: half a console period (owed
  // starts at frameMs / 2), greater than the retired 4 ms retry and within one
  // console period.
  const deadlines = [nextDueAt()];
  assert.ok(deadlines[0] > 4, `the first wake is ${deadlines[0]} ms`);
  assert.ok(deadlines[0] <= FRAME_MS + 1e-9, `the first wake is ${deadlines[0]} ms`);
  // Fire each wake exactly at its scheduled deadline. The first wake consumes
  // the pacer's half-frame start (so the next is half a period later); from then
  // on successive deadlines are one console period apart.
  for (let index = 0; index < 4; index += 1) {
    clock.now = nextDueAt();
    runDue();
    deadlines.push(nextDueAt());
  }
  for (let index = 1; index < deadlines.length - 1; index += 1) {
    const gap = deadlines[index + 1] - deadlines[index];
    assert.ok(Math.abs(gap - FRAME_MS) <= 0.5,
      `deadline gap ${gap} ms at ${index} (${deadlines.join(", ")})`);
  }
});

test("a catch-up wake applies the latched press once to its first advance (P2, D-04)", async () => {
  const { core, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  // Warm the pacer with one normal advance on the console grid.
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  assert.deepEqual(fake.frames, [0]);
  // The page stalls for four console periods. The press and its release both
  // arrive before the catch-up wake samples.
  clock.now = 5 * FRAME_MS;
  await core.receive({ type: "input", epoch: 1, buttons: 1, audio: false });
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  runDue();
  // One sample per wake covers up to four advances (the staleness limit, D-04):
  // the host receives one mask for the whole tick, so the latched press reaches
  // every advance of the catch-up and the latch is cleared after the frame event.
  // The following wake sees the released mask.
  assert.deepEqual(fake.frames.slice(1), [1, 1, 1, 1],
    "the latch was not sampled once by the catch-up wake");
  // The following wake carries the release.
  clock.now = 6 * FRAME_MS;
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  runDue();
  assert.equal(fake.frames.length, 6, "the following wake did not advance once");
  assert.equal(fake.frames.at(-1), 0);
});

test("input coalesces the latest mask and drives one host tick each", async () => {
  const { core, sent, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS, { buttons: 1 });
  await advance(core, clock, runDue, 2 * FRAME_MS, { buttons: 2 });
  // The fake core records each advance's buttons; the latest mask wins per tick.
  assert.deepEqual(fake.frames.slice(-2), [1, 2]);
  assert.equal(messagesOf(sent, "frame").length, 2);
  // A held key: two posts of a mask that already carries the bit are one
  // advance, and the latch adds nothing because there is no new press edge.
  clock.now = 3 * FRAME_MS;
  await core.receive({ type: "input", epoch: 1, buttons: 2, audio: false });
  await core.receive({ type: "input", epoch: 1, buttons: 2, audio: false });
  runDue();
  assert.equal(fake.frames.length, 3, "a held key advanced more than once");
  assert.equal(fake.frames.at(-1), 2);
  // The latch is worker-local: it is never on the wire or in the stats surface.
  assert.equal(Object.hasOwn(core.stats(), "latched"), false, "the latch leaked into stats");
});

test("attachAudio replies by id and the worker sends 192-sample chunks", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 50, epoch: 1, port });
  const attached = messagesOf(sent, "audioAttached").at(-1).message;
  assert.equal(attached.id, 50);
  assert.equal(attached.ok, true);
  assert.equal(port.started, true, "the port was started");

  await start(core, clock, runDue, { audio: true });
  await advance(core, clock, runDue, FRAME_MS, { audio: true });
  // One 800-sample advance becomes four 192-sample chunks and a 32-sample tail.
  // The release bound is now six chunks, but 800 samples only fill four full
  // chunks plus the trailing partial (D-13).
  const sizes = port.sent.map(entry => entry.message.samples.length);
  assert.deepEqual(sizes, [CHUNK, CHUNK, CHUNK, CHUNK, 800 - 4 * CHUNK]);
  assert.equal(sizes.reduce((sum, size) => sum + size, 0), 800, "no sample is lost");
  const chunk = port.sent[0].message;
  assert.ok(chunk.samples instanceof Int16Array);
  assert.equal(Number.isInteger(chunk.seq), true);
  assert.equal(typeof chunk.sentAt, "number");
  // The wire shape is { seq, sentAt, samples } and the buffer is transferred.
  assert.deepEqual(Object.keys(chunk).sort(), ["samples", "sentAt", "seq"]);
  assert.deepEqual(port.sent[0].transfer, [chunk.samples.buffer]);
});

test("a malformed attachAudio answers ok:false by id", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core);
  await core.receive({ type: "attachAudio", id: 60, epoch: 1, port: { nope: true } });
  const attached = messagesOf(sent, "audioAttached").at(-1).message;
  assert.equal(attached.id, 60);
  assert.equal(attached.ok, false);
});

test("fast-forward flushes once, suppresses accelerated audio and releases at normal speed", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 51, epoch: 1, port });
  await start(core, clock, runDue, { audio: true });
  await advance(core, clock, runDue, FRAME_MS, { audio: true });
  const sentBefore = port.sent.length;
  for (const tick of [2, 3]) {
    await advance(core, clock, runDue, tick * FRAME_MS, { audio: true, fastForward: true });
    const frame = messagesOf(sent, "frame").at(-1).message;
    await core.receive({ type: "release", buffer: frame.pixels.buffer, slot: frame.slot, pool: frame.pool });
  }
  assert.deepEqual(port.sent.slice(sentBefore).map(entry => entry.message), [{ flush: true }]);
  await advance(core, clock, runDue, 4 * FRAME_MS, { audio: true });
  assert.deepEqual(messagesOf(sent, "frame").map(entry => entry.message.advances), [1, 3, 5, 6]);
  assert.equal(port.sent.slice(sentBefore + 1).reduce((n, entry) => n + entry.message.samples.length, 0), 800);
});

test("flush is forwarded to the attached port", async () => {
  const { core } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 51, epoch: 1, port });
  await core.receive({ type: "flush", epoch: 1 });
  assert.equal(port.sent.at(-1).message.flush, true);
});

test("audioFailed stops release and posts a validating failed ring", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 52, epoch: 1, port });
  await core.receive({ type: "audioFailed", epoch: 1, reason: "processorerror" });
  const ring = messagesOf(sent, "ring").at(-1).message;
  assert.equal(ring.failed, true);
  assert.equal(protocol.isValidEvent(ring), true);
  // The core keeps advancing, but no audio is released.
  await start(core, clock, runDue, { audio: true });
  await advance(core, clock, runDue, FRAME_MS, { audio: true });
  assert.equal(port.sent.length, 0);
  assert.equal(messagesOf(sent, "frame").length, 1);
});

test("a worklet report is forwarded as a validating ring event with tails", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 53, epoch: 1, port });
  // An echo is retained as a tail, not forwarded.
  port.onmessage({ data: { seq: 16, sentAt: 100, seenAt: 103 } });
  assert.equal(messagesOf(sent, "ring").length, 0);
  // A report becomes one ring event.
  port.onmessage({ data: report() });
  const ring = messagesOf(sent, "ring").at(-1).message;
  assert.equal(ring.type, "ring");
  assert.equal(ring.fill, 100);
  assert.equal(ring.tails.length, 1);
  assert.deepEqual(ring.tails[0], { seq: 16, sentAt: 100, seenAt: 103 });
  assert.equal(protocol.isValidEvent(ring), true);
});

test("frameTimes rides both ring emissions and records the worker clock (D-09, D-19)", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 56, epoch: 1, port });
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  // The frame was emitted at the worker clock; a report makes the ring carry it.
  port.onmessage({ data: report() });
  const ring = messagesOf(sent, "ring").at(-1).message;
  assert.equal(protocol.isValidEvent(ring), true);
  assert.deepEqual(ring.frameTimes, [{ at: FRAME_MS, advances: 1 }],
    "the ring did not carry the worker-clock frame time");
  // A frozen report marks audio failed and emits the failed ring, which carries
  // the same window.
  port.onmessage({ data: report() });
  const failed = messagesOf(sent, "ring").at(-1).message;
  assert.equal(failed.failed, true);
  assert.equal(protocol.isValidEvent(failed), true);
  assert.deepEqual(failed.frameTimes, [{ at: FRAME_MS, advances: 1 }],
    "the failed ring dropped the frame times");
});

test("the frame-time window is bounded at 64 with the oldest dropped (D-09)", async () => {
  const { core, sent, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 57, epoch: 1, port });
  await start(core, clock, runDue);
  for (let index = 1; index <= 70; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS);
  }
  assert.equal(fake.frames.length, 70, "each advance emitted one frame");
  port.onmessage({ data: report() });
  const ring = messagesOf(sent, "ring").at(-1).message;
  assert.equal(protocol.isValidEvent(ring), true);
  assert.equal(ring.frameTimes.length, protocol.FRAME_TIMES_MAX,
    "the window is not bounded at the protocol constant");
  assert.equal(ring.frameTimes.at(-1).advances, 70);
  assert.equal(ring.frameTimes.at(-1).at, 70 * FRAME_MS);
  // 64 entries at 59.92 Hz cover about 1.07 s, so the measurement unions the
  // window across __rings instead of reading one ring.
  assert.equal(ring.frameTimes[0].advances, 7, "the oldest six entries were not dropped");
});

test("a reload clears the frame-time window so no old-game entry survives (WR-01)", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 58, epoch: 1, port });
  await start(core, clock, runDue);
  for (let index = 1; index <= 3; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS);
  }
  port.onmessage({ data: report({ at: 1700000000000, currentFrame: 960 }) });
  const before = messagesOf(sent, "ring").at(-1).message;
  assert.equal(before.frameTimes.at(-1).advances, 3, "the old game's window was not recorded");

  // Reload: advances restart at zero. A ring emitted between the reload and the
  // first new frame must carry no entry from the previous instance.
  await load(core, { id: 2, mark: 2 });
  port.onmessage({ data: report({ at: 1700000000064, currentFrame: 961 }) });
  const afterReload = messagesOf(sent, "ring").at(-1).message;
  assert.equal(afterReload.advances, 0, "the ring did not restart at zero advances");
  assert.deepEqual(afterReload.frameTimes, [],
    "the reload kept the previous game's frame times");

  // The first new frame's ring carries only the new game's entry, and its last
  // frame time matches the ring's advance count.
  await start(core, clock, runDue, { epoch: 2 });
  await advance(core, clock, runDue, FRAME_MS, { epoch: 2 });
  port.onmessage({ data: report({ at: 1700000000128, currentFrame: 962 }) });
  const fresh = messagesOf(sent, "ring").at(-1).message;
  assert.deepEqual(fresh.frameTimes, [{ at: FRAME_MS, advances: 1 }],
    "the new game's window did not start from its own first frame");
  assert.equal(fresh.frameTimes.at(-1).advances, fresh.advances,
    "the ring and its last frame time disagree after the reload");
});

test("a message from a detached audio port is never processed (N8)", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core);
  const first = fakePort();
  await core.receive({ type: "attachAudio", id: 54, epoch: 1, port: first });
  const staleHandler = first.onmessage;
  const second = fakePort();
  await core.receive({ type: "attachAudio", id: 55, epoch: 1, port: second });
  assert.equal(first.onmessage, null, "the old handler was detached");
  assert.equal(first.closed, true, "the old port was closed");
  const ringsBefore = messagesOf(sent, "ring").length;
  // Even a captured stale handler is inert: the port identity no longer matches.
  staleHandler({ data: report({ fill: 1 }) });
  assert.equal(messagesOf(sent, "ring").length, ringsBefore);
});

test("a throwing audio send marks failed once and never throws (N5)", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  let calls = 0;
  const port = {
    onmessage: null,
    start() {},
    close() {},
    postMessage() { calls += 1; throw new Error("closed"); },
  };
  await core.receive({ type: "attachAudio", id: 56, epoch: 1, port });
  await start(core, clock, runDue, { audio: true });
  await advance(core, clock, runDue, FRAME_MS, { audio: true });
  assert.equal(calls, 1);
  assert.equal(core.stats().audioFailures, 1);
  const ring = messagesOf(sent, "ring").at(-1).message;
  assert.equal(ring.failed, true);
  assert.equal(protocol.isValidEvent(ring), true);
  // The chain keeps running with release disabled: a second send is skipped.
  await advance(core, clock, runDue, 2 * FRAME_MS, { audio: true });
  assert.equal(calls, 1);
  assert.equal(core.stats().audioFailures, 1);
  assert.equal(messagesOf(sent, "frame").length, 2, "the core kept advancing");
});

test("the pool holds at most three outstanding and returns each buffer exactly once", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  for (let index = 1; index <= 12; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS);
    // Return the frame this input sent, as the player would.
    const frame = messagesOf(sent, "frame").at(-1);
    if (frame) {
      assert.equal(frame.transfer.length, 1);
      assert.equal(frame.transfer[0], frame.message.pixels.buffer);
      await core.receive({
        type: "release",
        buffer: frame.transfer[0],
        slot: frame.message.slot,
        pool: frame.message.pool,
      });
    }
    assert.ok(core.stats().outstanding <= 3);
  }
  assert.equal(core.stats().skipped, 0, "no frame was skipped");
  assert.equal(core.stats().releasesDropped, 0, "every buffer was returned once");
  assert.equal(messagesOf(sent, "frame").length, 12);
});

test("a release of an unknown or twice-returned buffer is ignored and counted", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  // Nothing is outstanding yet: a correctly sized buffer is unknown.
  await core.receive({ type: "release", buffer: new ArrayBuffer(32) });
  assert.equal(core.stats().releasesDropped, 1);
  // A wrong-size buffer is also dropped.
  await core.receive({ type: "release", buffer: new ArrayBuffer(8) });
  assert.equal(core.stats().releasesDropped, 2);
  // A real release is accepted once; the second return of that slot's buffer is
  // unknown because no slot is sent with that token any more.
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  const frame = messagesOf(sent, "frame").at(-1);
  const token = { slot: frame.message.slot, pool: frame.message.pool };
  await core.receive({ type: "release", buffer: frame.transfer[0], ...token });
  assert.equal(core.stats().releasesDropped, 2);
  await core.receive({ type: "release", buffer: frame.transfer[0], ...token });
  assert.equal(core.stats().releasesDropped, 3);
});

test("a double release of one frame is counted and leaves the other frame's slot sent", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  await advance(core, clock, runDue, 2 * FRAME_MS);
  const frames = messagesOf(sent, "frame");
  assert.equal(frames.length, 2);
  const first = frames[0].message;
  const second = frames[1].message;
  const token = { slot: first.slot, pool: first.pool };

  await core.receive({ type: "release", buffer: first.pixels.buffer, ...token });
  assert.equal(core.stats().outstanding, 1);
  assert.equal(core.stats().releasesDropped, 0);

  // The same buffer and token again must be counted, not adopted into the
  // second sent slot: that would make both slots hold one buffer and shrink the
  // usable pool (WR-01).
  await core.receive({ type: "release", buffer: first.pixels.buffer, ...token });
  assert.equal(core.stats().outstanding, 1, "the second slot was freed by a double release");
  assert.equal(core.stats().releasesDropped, 1);

  // The second frame's own release still works, and the pool keeps flowing.
  await core.receive({
    type: "release", buffer: second.pixels.buffer, slot: second.slot, pool: second.pool,
  });
  assert.equal(core.stats().outstanding, 0);
  for (let index = 3; index <= 5; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS);
    const frame = messagesOf(sent, "frame").at(-1);
    await core.receive({
      type: "release",
      buffer: frame.transfer[0],
      slot: frame.message.slot,
      pool: frame.message.pool,
    });
  }
  assert.equal(core.stats().skipped, 0, "the usable pool shrank");
  assert.equal(messagesOf(sent, "frame").length, 5);
});

test("a release from a superseded pool is dropped instead of freeing a live slot", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core, { id: 1, mark: 1 });
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  const old = messagesOf(sent, "frame").at(-1).message;

  // A same-geometry reload replaces the pool; the old buffer's token names the
  // previous generation.
  await load(core, { id: 2, mark: 2 });
  await start(core, clock, runDue, { epoch: 2 });
  await advance(core, clock, runDue, FRAME_MS, { epoch: 2 });
  const live = messagesOf(sent, "frame").at(-1).message;

  await core.receive({ type: "release", buffer: old.pixels.buffer, slot: old.slot, pool: old.pool });
  assert.equal(core.stats().outstanding, 1, "a stale release freed a live slot");
  assert.equal(core.stats().releasesDropped, 1);

  await core.receive({
    type: "release", buffer: live.pixels.buffer, slot: live.slot, pool: live.pool,
  });
  assert.equal(core.stats().outstanding, 0);
});

test("a slow consumer produces skips while the core still advances", async () => {
  const { core, sent, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  // Withhold every release: after three frames the pool is exhausted.
  for (let index = 1; index <= 5; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS);
  }
  assert.equal(messagesOf(sent, "frame").length, 3, "the pool never grows");
  assert.equal(core.stats().outstanding, 3);
  assert.equal(core.stats().skipped, 2, "two frames were skipped");
  assert.equal(fake.frames.length, 5, "the core advanced every input");
});

test("a frame with a mismatched pixel length is skipped and counted", async () => {
  // A glue whose video pointer is at the heap's end returns a short view, so the
  // frame's pixel length no longer matches the pool buffer.
  const shortVideo = async url => {
    if (url !== GLUE_URL) return loadModule(url);
    const { default: create } = await import(url);
    return {
      default: async options => {
        const module = await create(options);
        module._lfweb_video = () => module.HEAPU8.length - 2;
        return module;
      },
    };
  };
  const { core, sent, fake, clock, runDue } = openCore({ loadModule: shortVideo });
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  assert.equal(messagesOf(sent, "frame").length, 0, "no short frame is copied");
  assert.equal(core.stats().skipped, 1);
  assert.equal(fake.frames.length, 1);
});

test("a media change after an input is forwarded after the frame", async () => {
  const { core, sent, fake, clock, runDue } = openCore();
  await init(core);
  fake.media = new Uint8Array(32768);
  fake.generation = 0;
  await load(core);
  const loaded = replies(sent, 1)[0].message;
  assert.equal(loaded.media.ok, true);
  assert.equal(loaded.media.extent, 32768);

  fake.generation = 1;
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  const frameAt = sent.findIndex(entry => entry.message.type === "frame");
  const mediaAt = sent.findIndex(entry => entry.message.type === "media");
  assert.ok(frameAt >= 0 && mediaAt >= 0);
  assert.ok(frameAt < mediaAt, "the media event follows the frame");
  const media = sent[mediaAt].message;
  assert.equal(media.generation, 1);
  assert.equal(media.extent, 32768);
});

test("every frame carries an integer seq", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  for (let index = 1; index <= 4; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS);
    // Return each frame's buffer so the pool does not starve the fourth frame.
    const frame = messagesOf(sent, "frame").at(-1);
    await core.receive({
      type: "release", buffer: frame.transfer[0], slot: frame.message.slot, pool: frame.message.pool,
    });
  }
  const frames = messagesOf(sent, "frame");
  assert.equal(frames.length, 4);
  for (const entry of frames) assert.equal(Number.isInteger(entry.message.seq), true);
});

test("shutdown posts closed, closes the core and ignores later commands", async () => {
  const { core, sent, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  await core.receive({ type: "shutdown" });
  assert.equal(lastOf(sent, "closed")?.type, "closed");
  assert.equal(fake.destroyed, 1);
  // A second shutdown and any later input are ignored.
  const count = sent.length;
  await core.receive({ type: "shutdown" });
  await advance(core, clock, runDue, 100);
  assert.equal(sent.length, count);
  assert.equal(core.stats().running, false, "production stopped at shutdown");
});

test("shutdown after a failed load is safe and close is idempotent", async () => {
  const { core, sent, fake } = openCore();
  await init(core);
  // A trap inside the insert leaves no core behind.
  fake.trap = "load";
  await core.receive({
    type: "load", id: 9, epoch: 0, bytes: cartridge(),
    maxBytes: systems.a78.maxBytes, system: "a78", region: "ntsc", attached: false,
  });
  const reply = replies(sent, 9)[0].message;
  assert.equal(reply.ok, false);
  // shutdown and close are safe with no core, and close twice does not throw.
  await core.receive({ type: "shutdown" });
  assert.equal(lastOf(sent, "closed")?.type, "closed");
  await core.receive({ type: "shutdown" });
  assert.equal(messagesOf(sent, "closed").length, 1);
});

test("stop twice is safe and an input after stop yields exactly one frame", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  await advance(core, clock, runDue, FRAME_MS);
  await core.receive({ type: "stop", epoch: 1 });
  await core.receive({ type: "stop", epoch: 1 });
  const frames = messagesOf(sent, "frame").length;
  // Stop clears the deadline chain; the next input restarts it, and the reset
  // pacer makes the following wake exactly one frame.
  await advance(core, clock, runDue, 2 * FRAME_MS);
  await advance(core, clock, runDue, 3 * FRAME_MS);
  assert.equal(messagesOf(sent, "frame").length, frames + 1,
    "the pacer reset makes the next wake exactly one frame");
});

test("stop clears the held press, the previous mask and the reset hold (D-06)", async () => {
  const { core, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  // Latch a press with no wake: the display's immediate post lands between two
  // production deadlines, so nothing consumes the edge before the stop.
  clock.now = 1;
  await core.receive({ type: "input", epoch: 1, buttons: 1, audio: false });
  await core.receive({ type: "stop", epoch: 1 });
  // The first input after the stop restarts the chain; the first advance must
  // carry zero, because the latch did not survive the stop even though no input
  // between the stop and the advance carried the press again (D-06).
  await advance(core, clock, runDue, 2 * FRAME_MS);
  await advance(core, clock, runDue, 3 * FRAME_MS);
  assert.equal(fake.frames.length, 1, "the restart did not advance exactly once");
  assert.equal(fake.frames[0], 0, "a latched press survived the stop");
});

test("stop clears the pending audio backlog so a resume cannot replay it (N5)", async () => {
  // No port: release is disabled, so audio accumulates in the pending buffer.
  const { core, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue, { audio: true });
  for (let index = 1; index <= 4; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS, { audio: true });
  }
  assert.ok(core.stats().pending > 0, "the test built no backlog to clear");

  await core.receive({ type: "stop", epoch: 1 });
  assert.equal(core.stats().pending, 0,
    "a stale audio backlog survived the stop and could replay on resume");
});

test("a new load cannot inherit a held press (D-06)", async () => {
  const { core, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue);
  // The press is latched against the first cartridge and never consumed.
  clock.now = 1;
  await core.receive({ type: "input", epoch: 1, buttons: 1, audio: false });
  await load(core, { id: 2, mark: 2 });
  // The reload installs a fresh epoch and a fresh pacer; its first advance must
  // carry zero, so a press from the previous game cannot reach the new one.
  await advance(core, clock, runDue, 2 * FRAME_MS, { epoch: 2 });
  await advance(core, clock, runDue, 3 * FRAME_MS, { epoch: 2 });
  assert.equal(fake.frames.length, 1, "the reload did not advance exactly once");
  assert.equal(fake.frames[0], 0, "a press survived the load");
});

test("the pending buffer is capped at 4096 and counts audioOverflow (D-13)", async () => {
  // No port: release is disabled, so six 800-sample advances exceed the cap.
  const { core, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue, { audio: true });
  for (let index = 1; index <= 6; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS, { audio: true });
  }
  assert.equal(core.stats().pending, 4096, "the pending buffer is bounded");
  assert.equal(core.stats().audioOverflow, 6 * 800 - 4096, "the oldest samples were dropped");
});

test("a wake releases up to six 192-sample chunks (D-13)", async () => {
  const { core, clock, runDue, nextDueAt } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 70, epoch: 1, port });
  // A ring at capacity holds release while the core keeps producing, so a
  // backlog builds behind the gate.
  port.onmessage({ data: report({ fill: 4800, currentFrame: 960 }) });
  await start(core, clock, runDue, { audio: true });
  for (let index = 1; index <= 2; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS, { audio: true });
  }
  const pending = core.stats().pending;
  assert.ok(pending >= 6 * CHUNK, `only ${pending} samples were pending`);
  // An empty ring is below the target: the next wake releases, capped at the
  // full target (six chunks = 1152 samples = 24 ms). The deadline wake also
  // advances one frame, so the remaining pending is `pending + frame - 1152`;
  // assert the six-chunk drain rather than a frame-dependent exact value.
  port.onmessage({ data: report({ fill: 0, currentFrame: 2880 }) });
  clock.now = nextDueAt();
  runDue();
  assert.equal(port.sent.length, 6, "a wake released more than six chunks");
  const released = port.sent.reduce((sum, entry) => sum + entry.message.samples.length, 0);
  assert.equal(released, 6 * CHUNK, "the six chunks are not full 192-sample chunks");
  // The deadline wake advances one 800-sample frame before releasing, so the
  // remaining pending is `pending + 800 - 6 * CHUNK` (D-13, six-chunk bound).
  assert.equal(core.stats().pending, pending + 800 - 6 * CHUNK);
});

test("the release gate holds at or above the target (D-12, W7)", async () => {
  const { core, clock, runDue, nextDueAt } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 71, epoch: 1, port });
  port.onmessage({ data: report({ fill: 4800, currentFrame: 960 }) });
  await start(core, clock, runDue, { audio: true });
  for (let index = 1; index <= 2; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS, { audio: true });
  }
  // A report at capacity makes the estimate at or above the target: hold.
  port.onmessage({ data: report({ fill: 4800, currentFrame: 2880 }) });
  clock.now = nextDueAt();
  runDue();
  assert.equal(port.sent.length, 0, "release ran while the ring was at capacity");
});

test("the release gate releases below the target (D-12)", async () => {
  const { core, clock, runDue, nextDueAt } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 72, epoch: 1, port });
  port.onmessage({ data: report({ fill: 4800, currentFrame: 960 }) });
  await start(core, clock, runDue, { audio: true });
  for (let index = 1; index <= 2; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS, { audio: true });
  }
  // An empty ring is below the target: release up to six chunks.
  port.onmessage({ data: report({ fill: 0, currentFrame: 2880 }) });
  clock.now = nextDueAt();
  runDue();
  assert.equal(port.sent.length, 6, "release did not run below the target");
});

test("every released chunk satisfies the protocol validator (N4)", async () => {
  const { core, clock, runDue, nextDueAt } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 78, epoch: 1, port });
  port.onmessage({ data: report({ fill: 4800, currentFrame: 960 }) });
  await start(core, clock, runDue, { audio: true });
  for (let index = 1; index <= 2; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS, { audio: true });
  }
  // Release the backlog behind a below-target report.
  port.onmessage({ data: report({ fill: 0, currentFrame: 2880 }) });
  clock.now = nextDueAt();
  runDue();
  assert.ok(port.sent.length > 0, "no chunk was released");
  // The protocol's audioRejection is the single chunk validator: every chunk the
  // producer slices must pass it, and the chunk bound is AUDIO_CHUNK_MAX.
  for (const entry of port.sent) {
    assert.equal(protocol.audioRejection(entry.message.samples), null);
    assert.ok(entry.message.samples.length <= protocol.AUDIO_CHUNK_MAX);
  }
});

test("a frozen audio clock marks failed instead of filling (N3)", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 73, epoch: 1, port });
  // The first report establishes the baseline.
  port.onmessage({ data: report({ currentFrame: 960 }) });
  assert.equal(messagesOf(sent, "ring").at(-1).message.failed, undefined);
  // A second report with the same currentFrame is a frozen clock.
  port.onmessage({ data: report({ currentFrame: 960 }) });
  assert.equal(core.stats().audioFailures, 1);
  const ring = messagesOf(sent, "ring").at(-1).message;
  assert.equal(ring.failed, true);
  assert.equal(protocol.isValidEvent(ring), true);
});

test("no report for over 200 ms marks stale, and a later report clears it (D-12)", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 74, epoch: 1, port });
  await start(core, clock, runDue);
  port.onmessage({ data: report({ fill: 100, currentFrame: 960 }) });
  assert.equal(messagesOf(sent, "ring").at(-1).message.stale, undefined);

  // A gap over two report intervals with no report marks stale.
  await advance(core, clock, runDue, 300);
  const stale = messagesOf(sent, "ring").at(-1).message;
  assert.equal(stale.stale, true);
  assert.equal(stale.failed, undefined, "stale is not failed");

  // A later report clears it.
  port.onmessage({ data: report({ fill: 100, currentFrame: 2880 }) });
  assert.equal(messagesOf(sent, "ring").at(-1).message.stale, undefined);
});

test("a worklet that never sends its first report is marked failed (T-21-06, WR-03)", async () => {
  const { core, sent, clock, runDue } = openCore();
  await init(core);
  await load(core);
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 77, epoch: 1, port });
  await start(core, clock, runDue, { audio: true });
  // Production runs, but the port never reports: no ring reaches the player.
  await advance(core, clock, runDue, 100, { audio: true });
  assert.equal(core.stats().audioFailures, 0, "failed inside the stale window");
  await advance(core, clock, runDue, 250, { audio: true });
  assert.equal(core.stats().audioFailures, 1, "a silent port was never failed");
  const ring = messagesOf(sent, "ring").at(-1).message;
  assert.equal(ring.failed, true, "no failed ring reached the player");
  assert.equal(protocol.isValidEvent(ring), true);
  // Release stops; the core keeps advancing.
  const chunks = port.sent.length;
  const frames = messagesOf(sent, "frame").length;
  await advance(core, clock, runDue, 300, { audio: true });
  assert.equal(port.sent.length, chunks, "release continued into a dead port");
  assert.ok(messagesOf(sent, "frame").length > frames);
});

test("attachAudio clears failed and re-enables release (W6)", async () => {
  const { core, clock, runDue } = openCore();
  await init(core);
  await load(core);
  let calls = 0;
  const failing = {
    onmessage: null,
    start() {},
    close() {},
    postMessage() { calls += 1; throw new Error("closed"); },
  };
  await core.receive({ type: "attachAudio", id: 75, epoch: 1, port: failing });
  await start(core, clock, runDue, { audio: true });
  await advance(core, clock, runDue, FRAME_MS, { audio: true });
  assert.equal(core.stats().audioFailures, 1);

  // A retry attaches a fresh port; release resumes on the next wake.
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 76, epoch: 1, port });
  assert.equal(port.started, true);
  await advance(core, clock, runDue, 2 * FRAME_MS, { audio: true });
  assert.ok(port.sent.length > 0, "release did not resume after re-attach");
  assert.equal(core.stats().audioFailures, 1, "the failure count is not reset");
});

test("the 7800 reset hold is six frames, spent per advance (D-17)", async () => {
  const { core, fake, clock, runDue } = openCore();
  await init(core);
  await load(core);
  await start(core, clock, runDue, { reset: true });
  for (let index = 1; index <= 7; index += 1) {
    await advance(core, clock, runDue, index * FRAME_MS);
  }
  const held = fake.frames.slice(0, 7).map(buttons => (buttons & RESET_BIT) !== 0);
  assert.deepEqual(held, [true, true, true, true, true, true, false],
    "the hold is six advances, then released");
});

test("a retry after a processor error does not release the pre-failure backlog (CR-01)", async () => {
  const { core, clock, runDue } = openCore();
  await init(core);
  await load(core);
  const first = fakePort();
  await core.receive({ type: "attachAudio", id: 80, epoch: 1, port: first });
  await start(core, clock, runDue, { audio: true });
  // A healthy ring at target: the release gate holds, so the wake that follows
  // leaves only a trailing partial in the pending buffer.
  first.onmessage({ data: report({ fill: RING_TARGET, currentFrame: 960 }) });
  await advance(core, clock, runDue, FRAME_MS, { audio: true });
  const backlog = core.stats().pending;
  assert.ok(backlog <= CHUNK, `unexpected backlog ${backlog}`);

  // The processor errors. Release stops, but the game keeps playing and the
  // player keeps posting audio: those samples must not accumulate for a retry
  // to replay before the new worklet's first report.
  await core.receive({ type: "audioFailed", epoch: 1, reason: "processor" });
  let at = FRAME_MS;
  for (let index = 0; index < 6; index += 1) {
    at += FRAME_MS;
    await advance(core, clock, runDue, at, { audio: true });
  }
  assert.equal(core.stats().pending, backlog,
    "samples accumulated while release was disabled");
  assert.equal(core.stats().audioOverflow, 0, "the disabled release overflowed the buffer");

  // The retry installs a fresh port and clears the stale backlog.
  const port = fakePort();
  await core.receive({ type: "attachAudio", id: 81, epoch: 1, port });
  assert.equal(core.stats().pending, 0, "the stale backlog survived the re-attach");

  // A faithful ring: the shipped worklet, fed the chunks the worker releases and
  // drained at 48 kHz (192 samples per 4 ms audio pull).
  const ring = new AudioRing();
  const output = new Float32Array(PULL_MS * 48);
  let peak = 0;
  const step = () => {
    clock.now += PULL_MS;
    runDue();
    const released = port.sent.splice(0);
    for (const entry of released) ring.push(entry.message.samples);
    ring.pull(output);
    peak = Math.max(peak, ring.fill);
    return released.length;
  };
  // Until the new worklet's first report (24 quanta, about 64 ms) the release
  // has no fill baseline; the ring must stay within one frame of the target.
  for (let index = 0; index < 16; index += 1) step();
  assert.ok(ring.primed, "no audio reached the ring");
  assert.ok(peak <= 2 * RING_TARGET, `the ring peaked at ${peak} samples`);

  // The first report establishes the baseline; the ring returns to target.
  port.onmessage({ data: report({ fill: ring.fill, currentFrame: 2400 }) });
  for (let index = 0; index < 12; index += 1) step();
  assert.ok(ring.fill <= RING_TARGET + CHUNK, `the ring settled at ${ring.fill} samples`);
  assert.ok(peak <= 2 * RING_TARGET, `the ring peaked at ${peak} samples`);
});

test("an input during a load does not start production before it succeeds (N10)", async () => {
  let releaseGlue;
  const gate = new Promise(resolve => { releaseGlue = resolve; });
  const delayed = async url => {
    if (url === GLUE_URL) await gate;
    return loadModule(url);
  };
  const { core, sent, fake, clock, runDue } = openCore({ loadModule: delayed });
  await init(core);
  const loading = core.receive({
    type: "load", id: 1, epoch: 0, bytes: cartridge(),
    maxBytes: systems.a78.maxBytes, system: "a78", region: "ntsc", attached: false,
  });
  // An input posted while the load is in flight is queued behind it; no frame is
  // produced before the load succeeds.
  clock.now = 0;
  const queued = core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  runDue();
  assert.equal(messagesOf(sent, "frame").length, 0);
  assert.equal(fake.frames.length, 0);

  releaseGlue();
  await loading;
  await queued;
  assert.equal(fake.frames.length, 0, "the load alone did not advance the core");
  // Once the load is done the queued input has started the chain.
  await advance(core, clock, runDue, FRAME_MS);
  assert.equal(messagesOf(sent, "frame").length, 1);
});
