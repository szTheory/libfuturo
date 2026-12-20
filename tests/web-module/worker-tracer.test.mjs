// SPDX-License-Identifier: Apache-2.0
// The worker tracer: one load, one advance and one frame cross a real structured
// clone boundary and arrive at the adapter's event sink with the expected bytes
// and acknowledgement.
import assert from "node:assert/strict";
import test from "node:test";

import { createWorkerCore } from "../../examples/browser-player/core-worker.mjs";
import { createWorkerHost } from "../../examples/browser-player/worker-host.mjs";
import * as protocol from "../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../examples/browser-player/in-process-host.mjs";
import { SYSTEMS, createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import * as pacing from "../../examples/browser-player/pacing.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { createFakeWorker } from "./fake-worker.mjs";
import { lastWorker } from "./fake-glue/worker-bridge.mjs";

const FAKE_GLUE = new URL("./fake-glue/", import.meta.url).href;
const SHIPPED = new URL("../../examples/browser-player/", import.meta.url).href;
const PROTOCOL_URL = "test:protocol";
const PACING_URL = "test:pacing";
const HOST_URL = "test:host";
const FRAME_MS = 1000 / 60;

// The worker's init payload: every module URL and the per-system table, exactly
// as the player will build it. The system entry carries no `name`; the worker
// adds it from the table key.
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

test("the worker factory exchanges a validated load, a pooled frame, a release and a tick ack", async () => {
  installPage();
  const sent = [];
  let core;
  const post = (message, transfer) => {
    sent.push({ message, transfer });
    // The pool has three buffers, so a harness that never releases starves on
    // the fourth tick. Return each frame buffer as soon as it is sent.
    if (message.type === "frame") {
      void core.receive({
        type: "release", buffer: transfer[0], slot: message.slot, pool: message.pool,
      });
    }
  };
  core = createWorkerCore({ post, loadModule });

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

  await core.receive({ type: "tick", epoch: 1, nowMs: 0, buttons: 0, audio: false });
  await settle();

  const frames = sent.filter(entry => entry.message.type === "frame");
  assert.equal(frames.length, 1, "one frame for one advance");
  assert.equal(frames[0].message.pixels.length, 32, "the frame is the 4x2 picture");
  assert.equal(frames[0].message.advances, 1);
  assert.equal(frames[0].transfer.length, 1);
  assert.equal(frames[0].transfer[0], frames[0].message.pixels.buffer,
    "only the pool buffer is transferred, never the wasm heap");
  const acks = sent.filter(entry => entry.message.type === "tickDone");
  assert.equal(acks.length, 1, "exactly one acknowledgement");
  assert.equal(acks[0].message.frames, 1);
  assert.equal(Number.isInteger(acks[0].message.seq), true);
  assert.equal(acks[0].message.epoch, 1);

  // The pool never starves when buffers are released.
  for (let index = 1; index <= 2; index += 1) {
    await core.receive({ type: "tick", epoch: 1, nowMs: index * FRAME_MS, buttons: 0, audio: false });
    await settle();
  }
  assert.equal(core.stats().skipped, 0, "no frame was skipped");
  assert.equal(core.stats().releasesDropped, 0, "every buffer was returned once");
  assert.equal(sent.filter(entry => entry.message.type === "frame").length, 3);

  // A stale epoch produces one tickDone with frames 0 and no advance.
  const advanced = globalThis.fakeCore.frames.length;
  const frameCount = sent.filter(entry => entry.message.type === "frame").length;
  await core.receive({ type: "tick", epoch: 99, nowMs: 100, buttons: 0, audio: false });
  const stale = sent.filter(entry => entry.message.type === "tickDone").at(-1).message;
  assert.equal(stale.frames, 0);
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
  await core.receive({ type: "tick", epoch: 1, nowMs: 200, buttons: 0, audio: false });
  assert.equal(sent.at(-1).message.type, "closed");
});

test("the adapter delivers the same frame and tickDone through onEvent", async () => {
  installPage();
  const events = [];
  const adapter = createWorkerHost({
    workerUrl: "core-worker.mjs",
    protocol,
    onEvent: event => events.push(event),
    init: initPayload,
    createWorker: () => createFakeWorker({ loadModule }),
  });
  await adapter.ready;

  const reply = await adapter.load(cartridge(), {
    system: descriptor(), region: "ntsc", attached: false,
  });
  assert.equal(reply.ok, true, JSON.stringify(reply));
  assert.equal(reply.epoch, 1);

  adapter.tick({ nowMs: 0, buttons: 0, audio: false });
  await settle();

  const frame = events.find(event => event.type === "frame");
  assert.ok(frame, "the frame reached the sink");
  assert.equal(frame.epoch, 1);
  assert.equal(frame.pixels.length, 32);
  // The fake core's picture is the zero-filled 4x2 heap window at offset 0.
  assert.deepEqual([...frame.pixels], Array(32).fill(0));
  const ack = events.find(event => event.type === "tickDone");
  assert.ok(ack, "the acknowledgement reached the sink");
  assert.equal(ack.frames, 1);
  assert.equal(ack.advances, 1);
  adapter.terminate();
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

  // The first refresh posts the tick; the drain advances the core and delivers
  // the frame. Nothing paints yet: the draw is on the next refresh (D-16).
  const drawn = page.draws.length;
  page.tick();
  await settle();
  assert.equal(globalThis.fakeCore.frames.length, 1, "the worker advanced once");
  const frames = worker.sent.filter(message => message.type === "frame");
  assert.equal(frames.length, 1, "one delivered frame");
  assert.equal(frames[0].pixels.length, 32);
  // The fake core's picture is the zero-filled 4x2 heap window at offset 0.
  assert.deepEqual([...frames[0].pixels], Array(32).fill(0));
  assert.equal(page.draws.length, drawn, "the frame paints on the next refresh");

  // The second refresh paints the delivered frame and advances again.
  page.tick();
  await settle();
  assert.ok(page.draws.length > drawn, "the picture was drawn on the next refresh");
  assert.equal(globalThis.fakeCore.frames.length, 2, "the gate cleared for a second advance");

  // The third refresh proves the gate cleared again.
  page.tick();
  await settle();
  assert.equal(globalThis.fakeCore.frames.length, 3);

  player.destroy();
  await settle();
});
