// SPDX-License-Identifier: Apache-2.0
// Save-state snapshots across the host seam: capture after N advances, keep
// playing, restore, and observe the machine continue from the captured frame.
// A malformed restore is refused and leaves the machine untouched. The fake
// glue records its own frame counter, so the round trip is observable without a
// browser; the real pinned wasm is proven separately under wasm/.
import assert from "node:assert/strict";
import test from "node:test";

import { createWorkerCore } from "../../examples/browser-player/core-worker.mjs";
import * as protocol from "../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../examples/browser-player/in-process-host.mjs";
import { SYSTEMS } from "../../examples/browser-player/libfuturo-player.mjs";
import * as pacing from "../../examples/browser-player/pacing.mjs";
import { createWorkerHost } from "../../examples/browser-player/worker-host.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { createFakeWorker } from "./fake-worker.mjs";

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

const descriptor = () => ({
  name: "a78",
  profiles: SYSTEMS.a78.profiles,
  audioRate: 48000,
  maxBytes: systems.a78.maxBytes,
});

async function fakeModule() {
  const { default: create } = await import(
    new URL("fake-glue/libfuturo-a7800.mjs", import.meta.url).href);
  return create();
}

function openHost() {
  installPage();
  const host = createInProcessHost({
    createPacer: pacing.createPacer,
    protocol,
    loadGlue: fakeModule,
    onEvent: () => {},
  });
  return { host, fake: globalThis.fakeCore };
}

async function load(host) {
  return host.load(cartridge(), {
    system: descriptor(), region: "ntsc", attached: false, ready: Promise.resolve(),
  });
}

// The first tick starts the pacer and advances once; each later tick at one
// console period also advances once.
function advance(host, count, startAt = 0) {
  for (let index = 0; index < count; index += 1) {
    host.tick({ nowMs: startAt + index * FRAME_MS, buttons: 0, audio: false });
  }
}

// --- In-process host -----------------------------------------------------

test("a snapshot round-trips through the in-process host and the machine continues", async () => {
  const { host, fake } = openHost();
  const reply = await load(host);
  assert.equal(reply.ok, true, JSON.stringify(reply));

  advance(host, 5);
  assert.equal(fake.frameCount, 5);

  const captured = host.captureSnapshot();
  assert.equal(captured.ok, true, JSON.stringify(captured));
  assert.ok(captured.bytes instanceof Uint8Array);
  assert.equal(captured.extent, captured.bytes.length);
  assert.equal(captured.bytes.length, 8);

  advance(host, 3, 5 * FRAME_MS);
  assert.equal(fake.frameCount, 8);

  const restored = host.restoreSnapshot(captured.bytes);
  assert.equal(restored.ok, true, JSON.stringify(restored));
  assert.equal(fake.frameCount, 5, "the core returned to the captured frame");

  advance(host, 1, 8 * FRAME_MS);
  assert.equal(fake.frameCount, 6, "the machine continues from the restored frame");
  host.close();
});

test("a malformed snapshot is refused and the active machine is untouched", async () => {
  const { host, fake } = openHost();
  await load(host);
  advance(host, 4);
  assert.equal(fake.frameCount, 4);

  const refused = host.restoreSnapshot(new Uint8Array(4));
  assert.equal(refused.ok, false);
  assert.equal(refused.code, "refused");
  assert.equal(fake.frameCount, 4, "a refused restore changes nothing");

  advance(host, 1, 4 * FRAME_MS);
  assert.equal(fake.frameCount, 5, "the machine keeps advancing after the refusal");
  host.close();
});

// --- Worker core ---------------------------------------------------------

function openWorker() {
  installPage();
  const sent = [];
  const clock = { now: 0 };
  const timers = [];
  let nextTimerId = 0;
  const core = createWorkerCore({
    post: (message, transfer) => sent.push({ message, transfer }),
    loadModule,
    now: () => clock.now,
    setTimer: (fn, ms) => {
      nextTimerId += 1;
      timers.push({ id: nextTimerId, at: clock.now + ms, fn });
      return nextTimerId;
    },
    clearTimer: id => {
      const index = timers.findIndex(entry => entry.id === id);
      if (index >= 0) timers.splice(index, 1);
    },
  });
  const runDue = () => {
    for (;;) {
      timers.sort((a, b) => a.at - b.at);
      if (timers.length === 0 || timers[0].at > clock.now + 1e-9) return;
      timers.shift().fn();
    }
  };
  return { core, sent, fake: globalThis.fakeCore, clock, runDue };
}

const lastReply = (sent, id) => sent.filter(entry => entry.message.id === id).at(-1)?.message;

test("the worker captures and restores across the command boundary", async () => {
  const { core, sent, fake, clock, runDue } = openWorker();
  await core.receive({ ...initPayload });
  await core.receive({
    type: "load", id: 1, epoch: 0, bytes: cartridge(),
    maxBytes: systems.a78.maxBytes, system: "a78", region: "ntsc", attached: false,
  });
  assert.equal(lastReply(sent, 1).ok, true);

  // Arm the chain, then advance four times on the console grid.
  clock.now = 0;
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  runDue();
  for (let index = 1; index <= 4; index += 1) {
    clock.now = index * FRAME_MS;
    await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
    runDue();
  }
  assert.equal(fake.frameCount, 4);

  await core.receive({ type: "snapshot-capture", id: 2, epoch: 1 });
  const captured = lastReply(sent, 2);
  assert.equal(captured.ok, true, JSON.stringify(captured));
  assert.ok(captured.bytes instanceof Uint8Array);
  assert.equal(captured.epoch, 1);

  clock.now = 5 * FRAME_MS;
  await core.receive({ type: "input", epoch: 1, buttons: 0, audio: false });
  runDue();
  assert.equal(fake.frameCount, 5);

  await core.receive({
    type: "snapshot-restore", id: 3, epoch: 1, bytes: captured.bytes,
  });
  assert.equal(lastReply(sent, 3).ok, true);
  assert.equal(fake.frameCount, 4, "the worker restored the captured frame");
});

test("a stale-epoch restore is refused before it reaches the core", async () => {
  const { core, sent, fake } = openWorker();
  await core.receive({ ...initPayload });
  await core.receive({
    type: "load", id: 1, epoch: 0, bytes: cartridge(),
    maxBytes: systems.a78.maxBytes, system: "a78", region: "ntsc", attached: false,
  });
  fake.frameCount = 7;

  await core.receive({
    type: "snapshot-restore", id: 4, epoch: 0, bytes: new Uint8Array(8),
  });
  const reply = lastReply(sent, 4);
  assert.equal(reply.ok, false);
  assert.equal(reply.code, "stopped");
  assert.equal(fake.frameCount, 7, "a stale command never touches the core");
});

// --- Worker adapter ------------------------------------------------------

test("the worker adapter correlates a capture and a restore by id", async () => {
  installPage();
  const worker = createFakeWorker({ loadModule });
  const adapter = createWorkerHost({
    workerUrl: "core-worker.mjs",
    protocol,
    onEvent: () => {},
    init: initPayload,
    createWorker: () => worker,
  });
  await adapter.ready;
  const loaded = await adapter.load(cartridge(), {
    system: descriptor(), region: "ntsc", attached: false,
  });
  assert.equal(loaded.ok, true, JSON.stringify(loaded));

  const captured = await adapter.captureSnapshot();
  assert.equal(captured.ok, true, JSON.stringify(captured));
  assert.ok(captured.bytes instanceof Uint8Array);

  const restored = await adapter.restoreSnapshot(captured.bytes);
  assert.equal(restored.ok, true, JSON.stringify(restored));
  assert.equal(restored.status, 0);
  assert.equal(restored.epoch, 1);

  adapter.terminate();
  await settle();
});
