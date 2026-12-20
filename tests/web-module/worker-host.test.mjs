// SPDX-License-Identifier: Apache-2.0
// The worker adapter contract against a fake transport: correlation, the v3
// command surface (fire-and-forget input, flush, audioFailed, attachAudio with
// a transferred port), stale epochs and buffers, the ring event, failure, and
// the recorded teardown.
import assert from "node:assert/strict";
import test from "node:test";
import { MessageChannel } from "node:worker_threads";

import * as protocol from "../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../examples/browser-player/in-process-host.mjs";
import { SYSTEMS } from "../../examples/browser-player/libfuturo-player.mjs";
import * as pacing from "../../examples/browser-player/pacing.mjs";
import { createWorkerHost } from "../../examples/browser-player/worker-host.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { createFakeWorker, createRecordingWorker } from "./fake-worker.mjs";

const FAKE_GLUE = new URL("./fake-glue/", import.meta.url).href;
const PROTOCOL_URL = "test:protocol";
const PACING_URL = "test:pacing";
const HOST_URL = "test:host";
const FRAME_MS = 1000 / 60;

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

function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

const descriptor = () => ({ name: "a78", maxBytes: systems.a78.maxBytes });

const rejectionOf = promise => promise.then(
  value => { throw new Error(`expected a rejection, resolved ${JSON.stringify(value)}`); },
  error => error);

const liveRing = {
  type: "ring", epoch: 1, seq: 2, advances: 5, fill: 100, underruns: 0, drops: 0,
  received: 480, currentFrame: 960, sampleRate: 48000, at: 1700000000000,
};

// A recording transport driven by hand: no core, no factory.
function openRecording({ onEvent } = {}) {
  const events = [];
  const worker = createRecordingWorker();
  const adapter = createWorkerHost({
    workerUrl: "core-worker.mjs",
    protocol,
    onEvent: onEvent ?? (event => events.push(event)),
    init: initPayload,
    createWorker: () => worker,
  });
  return { adapter, worker, events };
}

async function ready(adapter, worker) {
  worker.deliver({ type: "ready", protocolVersion: protocol.PROTOCOL_VERSION, ok: true });
  await adapter.ready;
}

async function load(adapter, worker, { epoch = 1 } = {}) {
  const pending = adapter.load(cartridge(), {
    system: descriptor(), region: "ntsc", attached: false,
  });
  const request = worker.last("load");
  worker.deliver({
    id: request.id, ok: true, epoch,
    geometry: { width: 4, height: 2, parNum: 6, parDen: 7 },
    fps: { num: 39375000, den: 656711 },
    provenance: {},
  });
  return pending;
}

test("the adapter correlates replies by id and drops an unknown id", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  const reply = await load(adapter, worker);
  assert.equal(reply.ok, true);
  assert.equal(reply.epoch, 1);
  // An unknown id is dropped without a throw or an event.
  const before = events.length;
  worker.deliver({ id: 999, ok: true, epoch: 1 });
  assert.equal(events.length, before);
});

test("input is fire-and-forget: every refresh posts, no gate, no acknowledgement", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  adapter.input({ buttons: 0, audio: false });
  adapter.input({ buttons: 1, audio: false });
  // No one-tick gate: both refreshes post, with the live epoch.
  assert.equal(worker.count("input"), 2);
  assert.equal(worker.last("input").epoch, 1);
  assert.equal(worker.last("input").buttons, 1);
});

test("flush posts in order after input", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);
  adapter.input({ buttons: 0, audio: false });
  adapter.flush();
  adapter.input({ buttons: 1, audio: false });
  assert.deepEqual(worker.posted.slice(-3), ["input", "flush", "input"]);
});

test("audioFailed is a fire-and-forget post with the live epoch", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);
  adapter.audioFailed("processorerror");
  const posted = worker.last("audioFailed");
  assert.equal(posted.reason, "processorerror");
  assert.equal(posted.epoch, 1);
});

test("attachAudio transfers the port and resolves on the audioAttached reply", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const { port1 } = new MessageChannel();
  const attaching = adapter.attachAudio(port1);
  const request = worker.last("attachAudio");
  assert.ok(request, "no attachAudio was posted");
  assert.equal(Number.isInteger(request.id), true);
  // The port is in the transfer list.
  assert.equal(worker.transfers.at(-1).length, 1);

  worker.deliver({ type: "audioAttached", id: request.id, ok: true });
  const reply = await attaching;
  assert.equal(reply.ok, true);
});

test("attachAudio rejects when the worker answers ok:false", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const { port1 } = new MessageChannel();
  const attaching = adapter.attachAudio(port1);
  const request = worker.last("attachAudio");
  worker.deliver({ type: "audioAttached", id: request.id, ok: false });
  assert.equal((await rejectionOf(attaching)).code, "failed");
});

test("a duplicate or unknown frame release is dropped, not a worker failure (WR-01)", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const pixels = new Uint8Array(32);
  worker.deliver({
    type: "frame", epoch: 1, seq: 1, advances: 1, width: 4, height: 2, pixels,
  });
  adapter.release(pixels.buffer);
  assert.equal(worker.count("release"), 1);
  // The transfer detached the buffer. A second release must be a no-op, not a
  // DataCloneError that fails and terminates the worker.
  adapter.release(pixels.buffer);
  assert.equal(worker.count("release"), 1, "the duplicate release was posted");
  // A buffer the adapter never sent has no token and is dropped the same way.
  adapter.release(new Uint8Array(8).buffer);
  assert.equal(worker.count("release"), 1, "an unknown release was posted");
  assert.equal(worker.terminations, 0);
  assert.equal(events.filter(event => event.type === "stopped").length, 0);
  // The adapter still posts afterwards.
  adapter.input({ buttons: 0, audio: false });
  assert.equal(worker.count("input"), 1);
});

test("a stale frame is dropped with its buffer returned and the sink untouched", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const pixels = new Uint8Array(32);
  const buffer = pixels.buffer;
  worker.deliver({
    type: "frame", epoch: 0, seq: 1, advances: 1, width: 4, height: 2, pixels,
  });
  assert.equal(events.filter(event => event.type === "frame").length, 0);
  const release = worker.last("release");
  assert.ok(release, "the dropped frame's buffer is returned");
  assert.equal(release.buffer.byteLength, 32);
});

test("a stale reply rejects its pending request with stopped", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const pending = adapter.copyMedia({ mode: "exact" });
  const request = worker.last("copyMedia");
  worker.deliver({ id: request.id, ok: true, epoch: 0, status: 0, bytes: new Uint8Array(4) });
  const error = await rejectionOf(pending);
  assert.equal(error.code, "stopped");
});

test("a new load does not cancel an in-flight copy from the previous session", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  // A drain's exact copy is in flight when the next game's load is posted.
  const copy = adapter.copyMedia({ mode: "exact" });
  const copyRequest = worker.last("copyMedia");
  const next = adapter.load(cartridge(2), {
    system: descriptor(), region: "ntsc", attached: false,
  });
  const loadRequest = worker.last("load");

  // The copy still resolves; cancelling it would drop the final save (CR-01).
  worker.deliver({
    id: copyRequest.id, ok: true, epoch: 1, status: 0,
    bytes: new Uint8Array(4), extent: 4, identity: null, generation: 0,
  });
  assert.equal((await copy).ok, true, "the in-flight copy was cancelled");

  worker.deliver({
    id: loadRequest.id, ok: true, epoch: 2,
    geometry: { width: 4, height: 2, parNum: 6, parDen: 7 },
    fps: { num: 39375000, den: 656711 },
    provenance: {},
  });
  assert.equal((await next).ok, true);
});

test("a load reply at or below the live epoch rejects with stopped", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const pending = adapter.load(cartridge(2), {
    system: descriptor(), region: "ntsc", attached: false,
  });
  const request = worker.last("load");
  // Equal to the live epoch: it cannot establish a new one.
  worker.deliver({ id: request.id, ok: true, epoch: 1 });
  const error = await rejectionOf(pending);
  assert.equal(error.code, "stopped");
});

test("a malformed reply rejects with protocol and a malformed event is dropped", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const pending = adapter.copyMedia({ mode: "mirror" });
  const request = worker.last("copyMedia");
  worker.deliver({ id: request.id, ok: "yes" });
  assert.equal((await rejectionOf(pending)).code, "protocol");

  // A malformed event is dropped and produces no release.
  const before = events.length;
  worker.deliver({ type: "frame" });
  assert.equal(events.length, before);
  assert.equal(worker.count("release"), 0);
});

test("a successful reply is shape-validated for each command", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  // copyMedia: a success without bytes cannot be exported.
  const copy = adapter.copyMedia({ mode: "exact" });
  const copyRequest = worker.last("copyMedia");
  worker.deliver({ id: copyRequest.id, ok: true, epoch: 1, status: 0 });
  assert.equal((await rejectionOf(copy)).code, "protocol");

  // importMedia: a success without a generation cannot update the baseline.
  const imported = adapter.importMedia(new Uint8Array(4));
  const importRequest = worker.last("importMedia");
  worker.deliver({ id: importRequest.id, ok: true, epoch: 1, status: 0 });
  assert.equal((await rejectionOf(imported)).code, "protocol");

  // load: a success without geometry cannot be presented, and it must not
  // advance the live epoch.
  const next = adapter.load(cartridge(2), {
    system: descriptor(), region: "ntsc", attached: false,
  });
  const loadRequest = worker.last("load");
  worker.deliver({ id: loadRequest.id, ok: true, epoch: 2 });
  assert.equal((await rejectionOf(next)).code, "protocol");
  const stillLive = adapter.copyMedia({ mode: "exact" });
  const liveRequest = worker.last("copyMedia");
  worker.deliver({
    id: liveRequest.id, ok: true, epoch: 1, status: 0,
    bytes: new Uint8Array(4), extent: 4, identity: null, generation: 0,
  });
  assert.equal((await stillLive).ok, true, "the malformed load advanced the epoch");
});

test("a live ring reaches the sink and a stale ring is dropped", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  // A stale ring (epoch 0) is dropped.
  worker.deliver({ ...liveRing, epoch: 0 });
  assert.equal(events.filter(event => event.type === "ring").length, 0);
  // A live ring is forwarded unchanged.
  worker.deliver(liveRing);
  const ring = events.filter(event => event.type === "ring").at(-1);
  assert.equal(ring.fill, 100);
  assert.equal(ring.epoch, 1);
});

test("a ring carrying a valid frameTimes list is forwarded unchanged", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const frameTimes = [
    { at: 1234.5, advances: 4 },
    { at: 1251.25, advances: 5 },
  ];
  worker.deliver({ ...liveRing, frameTimes });
  const ring = events.filter(event => event.type === "ring").at(-1);
  assert.deepEqual(ring.frameTimes, frameTimes, "the adapter altered the frame times");
});

test("a ring with a malformed frameTimes entry is dropped and never reaches the sink", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const before = events.filter(event => event.type === "ring").length;
  worker.deliver({ ...liveRing, frameTimes: [{ at: NaN, advances: 4 }] });
  assert.equal(events.filter(event => event.type === "ring").length, before,
    "a malformed frame time reached the sink");
  // The adapter is still live after dropping the ring.
  worker.deliver({ ...liveRing, frameTimes: [{ at: 1, advances: 1 }] });
  assert.equal(events.filter(event => event.type === "ring").length, before + 1);
});

test("a stale report (stale: true) reaches the sink", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  worker.deliver({ ...liveRing, stale: true });
  const ring = events.filter(event => event.type === "ring").at(-1);
  assert.equal(ring.stale, true);
  assert.equal(ring.failed, undefined, "stale is not failed");
});

test("attachAudio and input post in order on the same channel", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  adapter.input({ buttons: 0, audio: false });
  const { port1 } = new MessageChannel();
  const attaching = adapter.attachAudio(port1);
  const request = worker.last("attachAudio");
  worker.deliver({ type: "audioAttached", id: request.id, ok: true });
  await attaching;
  assert.deepEqual(worker.posted.slice(-2), ["input", "attachAudio"]);
});

test("a ring { failed: true } reaches the sink without stopping the adapter", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  worker.deliver({ ...liveRing, failed: true });
  const ring = events.filter(event => event.type === "ring").at(-1);
  assert.equal(ring.failed, true);
  assert.equal(worker.terminations, 0, "a failed ring is not a worker failure");
  // The adapter still posts after a failed ring.
  adapter.input({ buttons: 0, audio: false });
  assert.equal(worker.count("input"), 1);
});

test("a live stopped event reaches the sink and input still posts", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  adapter.input({ buttons: 0, audio: false });
  assert.equal(worker.count("input"), 1);
  worker.deliver({ type: "stopped", epoch: 1, seq: 5, reason: "stopped" });
  assert.equal(events.filter(event => event.type === "stopped").length, 1);
  // No gate: the next refresh posts.
  adapter.input({ buttons: 0, audio: false });
  assert.equal(worker.count("input"), 2);
});

test("the error handler settles every request, emits stopped and terminates once", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const pending = adapter.copyMedia({ mode: "exact" });
  worker.fail();
  assert.equal((await rejectionOf(pending)).code, "stopped");
  assert.equal(events.filter(event => event.type === "stopped").length, 1);
  assert.equal(worker.terminations, 1);
  // Every later post is a no-op, including another failure report.
  const posted = worker.posted.length;
  adapter.input({ buttons: 0, audio: false });
  adapter.stop();
  assert.equal(worker.posted.length, posted);
  worker.fail();
  assert.equal(worker.terminations, 1);
  assert.equal(events.filter(event => event.type === "stopped").length, 1);
});

test("the message-error handler behaves like the error handler", async () => {
  const { adapter, worker, events } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  const pending = adapter.importMedia(new Uint8Array(4));
  worker.failMessage();
  assert.equal((await rejectionOf(pending)).code, "stopped");
  assert.equal(events.filter(event => event.type === "stopped").length, 1);
  assert.equal(worker.terminations, 1);
  assert.equal((await rejectionOf(adapter.copyMedia())).code, "stopped");
});

test("the teardown order is stop, exact copy, shutdown, terminate, close", async () => {
  const { adapter, worker } = openRecording();
  await ready(adapter, worker);
  await load(adapter, worker);

  adapter.stop();
  const copied = adapter.copyMedia({ mode: "exact" });
  const copyRequest = worker.last("copyMedia");
  worker.deliver({
    id: copyRequest.id, ok: true, epoch: 1, status: 0,
    bytes: new Uint8Array(4), extent: 4, identity: null, generation: 0,
  });
  await copied;
  const shutdown = adapter.shutdown();
  worker.deliver({ type: "closed" });
  await shutdown;

  // The recorded order after the load: stop, copyMedia, shutdown.
  assert.deepEqual(worker.posted.slice(-3), ["stop", "copyMedia", "shutdown"]);
  const posted = worker.posted.length;
  adapter.terminate();
  adapter.close();
  assert.equal(worker.terminations, 1);
  // No post after terminate, and close is idempotent.
  adapter.input({ buttons: 0, audio: false });
  adapter.stop();
  adapter.close();
  assert.equal(worker.posted.length, posted);
  assert.equal(worker.terminations, 1);
});

test("an input after stop yields exactly one frame and an input after close none", async () => {
  installPage();
  const events = [];
  const worker = createFakeWorker({ loadModule });
  let adapter;
  adapter = createWorkerHost({
    workerUrl: "core-worker.mjs",
    protocol,
    onEvent: event => {
      events.push(event);
      // The player returns every frame buffer; the pool would starve otherwise.
      if (event.type === "frame") adapter.release(event.pixels.buffer);
    },
    init: initPayload,
    createWorker: () => worker,
  });
  await adapter.ready;
  const reply = await adapter.load(cartridge(), {
    system: descriptor(), region: "ntsc", attached: false,
  });
  assert.equal(reply.ok, true, JSON.stringify(reply));

  const frames = () => events.filter(event => event.type === "frame").length;

  // The producer runs on the worker's own clock: post the input, then run the
  // due deadline chain at a later clock so exactly one advance happens.
  worker.clock.set(0);
  adapter.input({ buttons: 0, audio: false });
  await settle();
  worker.clock.set(FRAME_MS);
  worker.runDue();
  await worker.drain();
  await settle();
  assert.equal(frames(), 1);

  // stop resets the pacer, so the next input's wake is exactly one frame.
  adapter.stop();
  await settle();
  worker.clock.set(500);
  adapter.input({ buttons: 0, audio: false });
  await settle();
  worker.clock.set(500 + FRAME_MS);
  worker.runDue();
  await worker.drain();
  await settle();
  assert.equal(frames(), 2);

  // An input after the protocol close produces no frame.
  await worker.core.receive({ type: "close", epoch: 1 });
  worker.clock.set(600);
  adapter.input({ buttons: 0, audio: false });
  await settle();
  worker.clock.set(600 + FRAME_MS);
  worker.runDue();
  await worker.drain();
  await settle();
  assert.equal(frames(), 2, "no frame is produced after close");
  adapter.terminate();
});
