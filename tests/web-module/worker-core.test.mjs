// SPDX-License-Identifier: Apache-2.0
// The worker factory contract against a recording transport: exactly one
// acknowledgement on every tick path, a bounded and leak-free video pool,
// explicit skip and dropped-release accounting, media ordering and shutdown.
import assert from "node:assert/strict";
import test from "node:test";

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

// A recording transport. The default does not release frame buffers; a test
// that wants the pool to keep flowing releases them explicitly.
function openCore({ loadModule: loader = loadModule } = {}) {
  installPage();
  const sent = [];
  const core = createWorkerCore({
    post: (message, transfer) => sent.push({ message, transfer }),
    loadModule: loader,
  });
  return { core, sent, fake: globalThis.fakeCore };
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

const tick = (core, { epoch = 1, nowMs = 0, buttons = 0, audio = false, reset } = {}) =>
  core.receive({ type: "tick", epoch, nowMs, buttons, audio, ...(reset ? { reset } : {}) });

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
  const { core, sent } = openCore();
  await load(core, { id: 3 });
  const reply = replies(sent, 3)[0]?.message;
  assert.equal(reply.ok, false);
  assert.equal(reply.code, "protocol");
  // A fire-and-forget command before ready is dropped silently.
  await tick(core, { epoch: 0 });
  assert.equal(messagesOf(sent, "tickDone").length, 0);
});

test("a successful load allocates three buffers and resets advances", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core, { id: 1 });
  const loaded = replies(sent, 1)[0].message;
  assert.equal(loaded.ok, true, JSON.stringify(loaded));
  assert.equal(loaded.epoch, 1);

  // Three ticks with no release fill the pool; a fourth skips.
  for (let index = 0; index < 3; index += 1) {
    await tick(core, { nowMs: index * FRAME_MS });
  }
  assert.equal(messagesOf(sent, "frame").length, 3);
  assert.equal(core.stats().outstanding, 3);
  await tick(core, { nowMs: 3 * FRAME_MS });
  assert.equal(messagesOf(sent, "frame").length, 3, "no fourth buffer exists");
  assert.equal(lastOf(sent, "tickDone").skipped, 1, "the skip is reported and reset");

  // A second load replaces the pool and resets the cumulative advance count.
  await load(core, { id: 2, mark: 2 });
  const reloaded = replies(sent, 2)[0].message;
  assert.equal(reloaded.ok, true, JSON.stringify(reloaded));
  assert.equal(reloaded.epoch, 2);
  await tick(core, { epoch: 2, nowMs: 0 });
  const ack = lastOf(sent, "tickDone");
  assert.equal(ack.advances, 1, "advances restarted at zero");
  assert.equal(ack.frames, 1);
});

test("a zero-frame tick posts exactly one acknowledgement with zero frames", async () => {
  const { core, sent, fake } = openCore();
  await init(core);
  await load(core);
  await tick(core, { nowMs: 0 });
  const advanced = fake.frames.length;
  await tick(core, { nowMs: 0 });
  const acks = messagesOf(sent, "tickDone");
  assert.equal(acks.length, 2, "one acknowledgement per tick");
  const ack = acks.at(-1).message;
  assert.equal(ack.frames, 0);
  assert.equal(ack.advances, 1);
  assert.equal(Number.isInteger(ack.seq), true);
  assert.equal(fake.frames.length, advanced, "no advance on the zero-frame tick");
});

test("a tick after close posts one acknowledgement with zero frames", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core);
  await core.receive({ type: "close", epoch: 1 });
  const before = messagesOf(sent, "tickDone").length;
  await tick(core, { nowMs: 100 });
  const acks = messagesOf(sent, "tickDone");
  assert.equal(acks.length, before + 1, "the gate still clears");
  assert.equal(acks.at(-1).message.frames, 0);
});

test("an invalid tick posts one acknowledgement and no advance", async () => {
  const { core, sent, fake } = openCore();
  await init(core);
  await load(core);
  const advanced = fake.frames.length;
  // Missing the required `audio` boolean.
  await core.receive({ type: "tick", epoch: 1, nowMs: 0, buttons: 0 });
  assert.equal(messagesOf(sent, "error").length, 1);
  assert.equal(messagesOf(sent, "error")[0].message.code, "protocol");
  const ack = lastOf(sent, "tickDone");
  assert.equal(ack.frames, 0);
  assert.equal(fake.frames.length, advanced);
});

test("a stale tick posts one acknowledgement and does not advance", async () => {
  const { core, sent, fake } = openCore();
  await init(core);
  await load(core);
  const advanced = fake.frames.length;
  await tick(core, { epoch: 99, nowMs: 0 });
  const ack = lastOf(sent, "tickDone");
  assert.equal(ack.frames, 0);
  assert.equal(ack.epoch, 1, "the acknowledgement reports the live epoch");
  assert.equal(fake.frames.length, advanced);
});

test("a core halt posts stopped and then the acknowledgement", async () => {
  const { core, sent, fake } = openCore();
  await init(core);
  await load(core);
  fake.halt = true;
  await tick(core, { nowMs: 0 });
  const stopped = messagesOf(sent, "stopped");
  const acks = messagesOf(sent, "tickDone");
  assert.equal(stopped.length, 1);
  assert.equal(acks.length, 1, "the acknowledgement follows the stop");
  assert.ok(sent.indexOf(stopped[0]) < sent.indexOf(acks[0]), "stop before ack");
  assert.equal(acks[0].message.frames, 0);
});

test("the pool holds at most three outstanding and returns each buffer exactly once", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core);
  for (let index = 0; index < 12; index += 1) {
    await tick(core, { nowMs: index * FRAME_MS });
    // Return the frame this tick sent, as the player would.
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
  const { core, sent } = openCore();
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
  await tick(core, { nowMs: 0 });
  const frame = messagesOf(sent, "frame").at(-1);
  const token = { slot: frame.message.slot, pool: frame.message.pool };
  await core.receive({ type: "release", buffer: frame.transfer[0], ...token });
  assert.equal(core.stats().releasesDropped, 2);
  await core.receive({ type: "release", buffer: frame.transfer[0], ...token });
  assert.equal(core.stats().releasesDropped, 3);
});

test("a double release of one frame is counted and leaves the other frame's slot sent", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core);
  await tick(core, { nowMs: 0 });
  await tick(core, { nowMs: FRAME_MS });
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
  for (let index = 0; index < 3; index += 1) {
    await tick(core, { nowMs: (index + 2) * FRAME_MS });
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
  const { core, sent } = openCore();
  await init(core);
  await load(core, { id: 1, mark: 1 });
  await tick(core, { nowMs: 0 });
  const old = messagesOf(sent, "frame").at(-1).message;

  // A same-geometry reload replaces the pool; the old buffer's token names the
  // previous generation.
  await load(core, { id: 2, mark: 2 });
  await tick(core, { epoch: 2, nowMs: 0 });
  const live = messagesOf(sent, "frame").at(-1).message;

  await core.receive({ type: "release", buffer: old.pixels.buffer, slot: old.slot, pool: old.pool });
  assert.equal(core.stats().outstanding, 1, "a stale release freed a live slot");
  assert.equal(core.stats().releasesDropped, 1);

  await core.receive({
    type: "release", buffer: live.pixels.buffer, slot: live.slot, pool: live.pool,
  });
  assert.equal(core.stats().outstanding, 0);
});

test("a slow consumer produces skips and an acknowledgement with the true advances", async () => {
  const { core, sent, fake } = openCore();
  await init(core);
  await load(core);
  // Withhold every release: after three frames the pool is exhausted.
  let skippedAck = null;
  for (let index = 0; index < 5; index += 1) {
    await tick(core, { nowMs: index * FRAME_MS });
    const ack = lastOf(sent, "tickDone");
    if (ack.skipped > 0) skippedAck = ack;
  }
  assert.equal(messagesOf(sent, "frame").length, 3, "the pool never grows");
  assert.equal(core.stats().outstanding, 3);
  assert.ok(skippedAck, "a skip was reported on an acknowledgement");
  assert.equal(skippedAck.skipped, 1);
  assert.equal(skippedAck.advances, fake.frames.length,
    "a skipped frame still reports the host's true advances");
  assert.equal(skippedAck.frames, 1, "this tick still advanced once");
  // The accumulated count resets after it is reported.
  assert.equal(core.stats().skipped, 0);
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
  const { core, sent, fake } = openCore({ loadModule: shortVideo });
  await init(core);
  await load(core);
  await tick(core, { nowMs: 0 });
  assert.equal(messagesOf(sent, "frame").length, 0, "no short frame is copied");
  const ack = lastOf(sent, "tickDone");
  assert.equal(ack.skipped, 1);
  assert.equal(ack.frames, 1);
  assert.equal(ack.advances, fake.frames.length);
});

test("a media change after a tick is forwarded after the frame and before the acknowledgement", async () => {
  const { core, sent, fake } = openCore();
  await init(core);
  fake.media = new Uint8Array(32768);
  fake.generation = 0;
  await load(core);
  const loaded = replies(sent, 1)[0].message;
  assert.equal(loaded.media.ok, true);
  assert.equal(loaded.media.extent, 32768);

  fake.generation = 1;
  await tick(core, { nowMs: 0 });
  const frameAt = sent.findIndex(entry => entry.message.type === "frame");
  const mediaAt = sent.findIndex(entry => entry.message.type === "media");
  const ackAt = sent.findIndex(entry => entry.message.type === "tickDone");
  assert.ok(frameAt >= 0 && mediaAt >= 0 && ackAt >= 0);
  assert.ok(frameAt < mediaAt, "the media event follows the frame");
  assert.ok(mediaAt < ackAt, "the acknowledgement follows the media event");
  const media = sent[mediaAt].message;
  assert.equal(media.generation, 1);
  assert.equal(media.extent, 32768);
});

test("every acknowledgement carries an integer seq", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core);
  for (let index = 0; index < 4; index += 1) await tick(core, { nowMs: index * FRAME_MS });
  const acks = messagesOf(sent, "tickDone");
  assert.equal(acks.length, 4);
  for (const entry of acks) assert.equal(Number.isInteger(entry.message.seq), true);
});

test("shutdown posts closed, closes the core and ignores later commands", async () => {
  const { core, sent, fake } = openCore();
  await init(core);
  await load(core);
  await core.receive({ type: "shutdown" });
  assert.equal(lastOf(sent, "closed")?.type, "closed");
  assert.equal(fake.destroyed, 1);
  // A second shutdown and any later command are ignored.
  const count = sent.length;
  await core.receive({ type: "shutdown" });
  await tick(core, { nowMs: 100 });
  assert.equal(sent.length, count);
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

test("stop twice is safe and a tick after stop yields exactly one frame", async () => {
  const { core, sent } = openCore();
  await init(core);
  await load(core);
  await tick(core, { nowMs: 0 });
  await core.receive({ type: "stop", epoch: 1 });
  await core.receive({ type: "stop", epoch: 1 });
  const frames = messagesOf(sent, "frame").length;
  await tick(core, { nowMs: 500 });
  assert.equal(messagesOf(sent, "frame").length, frames + 1,
    "the pacer reset makes the next tick exactly one frame");
});
