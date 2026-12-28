// SPDX-License-Identifier: Apache-2.0
// The full in-process host contract against the fake glue: tick cadence, audio
// gating, stop/reset, both discard shapes, epoch refusal, the reset hold, import
// legality, media replies, load facts and close().
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

import * as protocol from "../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../examples/browser-player/in-process-host.mjs";
import { SYSTEMS } from "../../examples/browser-player/libfuturo-player.mjs";
import { createPacer } from "../../examples/browser-player/pacing.mjs";
import { installPage } from "./fake-dom.mjs";

const golden = JSON.parse(
  readFileSync(new URL("./fixtures/player-golden.json", import.meta.url), "utf8"));
const FRAME_MS = 1000 / 60;
const RESET_BIT = SYSTEMS.a78.resetBits;
const TICKS = 60;

function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

function descriptor(overrides = {}) {
  return {
    name: "a78",
    glue: "libfuturo-a7800.mjs",
    profiles: SYSTEMS.a78.profiles,
    audioRate: 48000,
    maxBytes: SYSTEMS.a78.maxBytes,
    headerless: false,
    ...overrides,
  };
}

async function fakeModule(wrap) {
  const { default: create } = await import(
    new URL("fake-glue/libfuturo-a7800.mjs", import.meta.url).href);
  const module = await create();
  return wrap ? wrap(module) : module;
}

// A fresh fake page, a fresh host and the fake core's observation surface.
function openHost({ wrap, events = [] } = {}) {
  installPage();
  const host = createInProcessHost({
    createPacer,
    protocol,
    loadGlue: async () => fakeModule(wrap),
    onEvent: event => events.push(event),
  });
  return { host, events, fake: globalThis.fakeCore };
}

function load(host, bytes = cartridge(), options = {}) {
  return host.load(bytes, {
    system: descriptor(), region: "ntsc", attached: false, ready: Promise.resolve(),
    ...options,
  });
}

const tick = (host, nowMs, buttons = 0, audio = false) => host.tick({ nowMs, buttons, audio });
const framesOf = events => events.filter(event => event.type === "frame");
const audioOf = events => events.filter(event => event.type === "audio");

test("fast-forward doubles advances, stays bounded and resumes normal audio on release", async () => {
  const { host, events, fake } = openHost();
  await load(host);
  host.tick({ nowMs: 0, buttons: 1, audio: true, fastForward: true });
  host.tick({ nowMs: FRAME_MS, buttons: 2, audio: true, fastForward: true });
  assert.deepEqual(fake.frames, [1, 1, 2, 2]);
  assert.equal(audioOf(events).length, 0);
  assert.deepEqual(framesOf(events).map(frame => frame.advances), [2, 4]);
  host.tick({ nowMs: 5 * FRAME_MS, buttons: 0, audio: true, fastForward: true });
  assert.equal(fake.frames.length, 8);
  tick(host, 6 * FRAME_MS, 0, true);
  assert.equal(fake.frames.length, 9);
  assert.equal(audioOf(events).length, 1);
});

test("60 ticks at 60 Hz emit one frame per tick with cumulative advances", async () => {
  const { host, events, fake } = openHost();
  const reply = await load(host);
  assert.equal(reply.ok, true, JSON.stringify(reply));
  assert.equal(reply.epoch, 1);
  assert.deepEqual(reply.geometry, { width: 4, height: 2, parNum: 6, parDen: 7 });
  assert.deepEqual(reply.fps, { num: 39375000, den: 656711 });
  assert.deepEqual(reply.provenance, {
    coreId: "muhtari",
    coreVersion: "0.18.2",
    buildId: "libfuturo-test-build",
    profileId: "muhtari-ntsc-v2",
    configurationId: "muhtari-ntsc-play",
    apiRevision: 8,
    behaviourRevision: 9,
  });

  // The first 60 button values the player golden recorded at 60 Hz.
  const expected = golden.frames.slice(0, TICKS);
  let now = 0;
  for (const buttons of expected) {
    tick(host, now, buttons, true);
    now += FRAME_MS;
  }

  assert.deepEqual(fake.frames, expected, "the host forwarded the buttons unchanged");
  const frames = framesOf(events);
  assert.equal(frames.length, TICKS, "one frame event per tick");
  assert.deepEqual(frames.map(event => event.advances),
    Array.from({ length: TICKS }, (_unused, index) => index + 1));
  assert.ok(frames.every(event => event.width === 4 && event.height === 2));
  assert.ok(frames.every(event => event.pixels.length === 4 * 2 * 4));

  const audio = audioOf(events);
  // The in-process host emits one audio event per advance; the player golden's
  // pushCount now counts the worker's chunks, so it is no longer the tick count.
  assert.equal(audio.length, TICKS, "one audio event per tick");
  assert.equal(audio.reduce((sum, event) => sum + event.samples.length, 0),
    golden.totalSamples / 2, "the audio total scales with the golden");
  host.close();
});

test("a zero-frame tick emits nothing and advances nothing", async () => {
  const { host, events, fake } = openHost();
  await load(host);
  // The first tick starts the pacer: one frame.
  tick(host, 0, 0, true);
  assert.equal(framesOf(events).length, 1);
  // The same timestamp has no elapsed time: no frame and no advance.
  tick(host, 0, 0, true);
  assert.equal(framesOf(events).length, 1);
  assert.equal(fake.frames.length, 1);
  host.close();
});

test("audio: false suppresses audio events but still counts advances", async () => {
  const { host, events, fake } = openHost();
  await load(host);
  tick(host, 0, 0, false);
  tick(host, FRAME_MS, 0, false);
  assert.equal(fake.frames.length, 2);
  assert.equal(audioOf(events).length, 0);
  assert.equal(framesOf(events).at(-1).advances, 2);
  host.close();
});

test("audio: true emits a fresh Int16Array per chunk", async () => {
  const { host, events } = openHost();
  await load(host);
  tick(host, 0, 0, true);
  tick(host, FRAME_MS, 0, true);
  const audio = audioOf(events);
  assert.equal(audio.length, 2);
  assert.ok(audio.every(event => event.samples instanceof Int16Array));
  assert.equal(audio[0].samples.length, 800);
  assert.notEqual(audio[0].samples, audio[1].samples, "each chunk is its own copy");
  assert.notEqual(audio[0].samples.buffer, audio[1].samples.buffer);
  host.close();
});

test("a 0-sample advance still increments advances and emits a frame", async () => {
  const { host, events } = openHost({
    wrap: module => new Proxy(module, {
      get(target, property) {
        if (property === "_lfweb_advance") return () => 0;
        return target[property];
      },
    }),
  });
  await load(host);
  tick(host, 0, 0, true);
  const frames = framesOf(events);
  assert.equal(frames.length, 1);
  assert.equal(frames[0].advances, 1, "a silent advance is still an advance");
  assert.equal(audioOf(events).length, 0, "no samples, no audio event");
  // The import guard sees the silent advance.
  const imported = host.importMedia(new Uint8Array(4));
  assert.equal(imported.ok, false);
  assert.equal(imported.code, "refused");
  host.close();
});

test("stop() resets the pacer without tearing down the core", async () => {
  const { host, events, fake } = openHost();
  await load(host);
  tick(host, 0, 0, false);
  tick(host, FRAME_MS, 0, false);
  assert.equal(fake.frames.length, 2);

  host.stop();
  tick(host, FRAME_MS + 20, 0, false);
  assert.equal(fake.frames.length, 3, "stop() then a tick is one frame");
  assert.equal(fake.frames.at(-1), 0);
  assert.equal(framesOf(events).at(-1).advances, 3);
  assert.equal(fake.destroyed, 0, "stop() keeps the core");

  // A later load reuses the cached module and still works.
  const reply = await load(host);
  assert.equal(reply.ok, true);
  assert.equal(fake.created, 1, "the module cache survived stop()");
  host.close();
});

test("a load-path trap drops the cache entry without destroying the core", async () => {
  const { host, fake } = openHost();
  fake.trap = "load";
  const failed = await load(host);
  assert.deepEqual(failed, { ok: false, code: "failed", detail: "startup", status: -1 });
  assert.equal(fake.created, 1);
  assert.equal(fake.destroyed, 0, "a load trap never calls _lfweb_destroy");
  assert.deepEqual(fake.loads, []);

  fake.trap = null;
  const clean = await load(host, cartridge(2));
  assert.equal(clean.ok, true);
  assert.equal(fake.created, 2, "the poisoned cache entry was dropped");
  assert.equal(fake.destroyed, 0);
  assert.deepEqual(fake.loads, [2]);
  host.close();
});

test("a tick trap emits stopped, drops the core and leaves destroy to close()", async () => {
  const { host, events, fake } = openHost();
  await load(host);
  fake.trap = "advance";
  tick(host, 0, 0, false);
  const stopped = events.filter(event => event.type === "stopped");
  assert.equal(stopped.length, 1);
  // The host's own validator must accept the event it emits (WR-02).
  assert.equal(protocol.isValidEvent(stopped[0]), true, JSON.stringify(stopped[0]));
  assert.equal(Number.isInteger(stopped[0].seq), true);
  assert.equal(fake.destroyed, 0, "a trap never calls _lfweb_destroy");
  assert.equal(fake.created, 1);

  fake.trap = null;
  const clean = await load(host, cartridge(2));
  assert.equal(clean.ok, true);
  assert.equal(fake.created, 2, "the trapped core was dropped");
  assert.equal(fake.destroyed, 0);
  host.close();
  assert.equal(fake.destroyed, 1, "close() is the only destroy");
});

test("a negative advance emits stopped and discards the core", async () => {
  const { host, events, fake } = openHost();
  await load(host);
  fake.halt = true;
  tick(host, 0, 0, false);
  assert.equal(events.filter(event => event.type === "stopped").length, 1);
  assert.equal(fake.destroyed, 0);

  fake.halt = false;
  const clean = await load(host, cartridge(2));
  assert.equal(clean.ok, true);
  assert.equal(fake.created, 2);
  host.close();
});

test("a superseded load never installs a core or clobbers the live pacer", async () => {
  const { host, events, fake } = openHost();
  let releaseFirst;
  const firstReady = new Promise(done => { releaseFirst = done; });
  const first = host.load(cartridge(1), {
    system: descriptor(), region: "ntsc", attached: false, ready: firstReady,
  });

  // The second load wins while the first is still waiting on its worklet.
  const second = await load(host, cartridge(2));
  assert.equal(second.ok, true);
  // Epoch is assigned per successful load, so the first winner is epoch 1.
  assert.equal(second.epoch, 1);
  assert.deepEqual(fake.loads, [2], "only the winning cartridge was inserted");

  // The live pacer and advance counter belong to the winning load.
  tick(host, 0, 0, false);
  tick(host, FRAME_MS, 0, false);
  assert.equal(framesOf(events).at(-1).advances, 2);

  releaseFirst();
  assert.deepEqual(await first, { ok: false, code: "stopped", detail: "superseded" });
  tick(host, FRAME_MS * 2, 0, false);
  assert.equal(framesOf(events).at(-1).advances, 3, "the advance counter was not reset");
  assert.equal(fake.created, 1, "one module served both loads");
  assert.equal(fake.loads.length, 1);
  host.close();
});

test("at 30 Hz a six-frame reset hold is exactly six advances", async () => {
  const { host, events, fake } = openHost();
  await load(host);
  // Warm the pacer so the 30 Hz cadence starts with two advances per tick.
  tick(host, 0, 0, false);
  assert.equal(fake.frames.length, 1);

  let resetFrames = 6;
  let lastAdvances = framesOf(events).at(-1).advances;
  let asserted = 0;
  let now = 2 * FRAME_MS; // 30 Hz: one refresh every two 60 Hz periods
  for (let index = 0; index < 3; index += 1) {
    const buttons = resetFrames > 0 ? RESET_BIT : 0;
    tick(host, now, buttons, false);
    now += 2 * FRAME_MS;
    const frame = framesOf(events).at(-1);
    const delta = frame.advances - lastAdvances;
    lastAdvances = frame.advances;
    assert.equal(delta, 2, "30 Hz is two advances per tick");
    if (resetFrames > 0) asserted += delta;
    resetFrames = Math.max(0, resetFrames - delta);
  }
  assert.equal(asserted, 6, "the delta-based hold asserts six frames");
  assert.equal(resetFrames, 0);
  assert.equal(fake.frames.filter(bits => (bits & RESET_BIT) !== 0).length, 6);

  // The next tick asserts nothing.
  tick(host, now, 0, false);
  assert.equal(fake.frames.at(-1) & RESET_BIT, 0);
  host.close();
});

test("a catch-up tick spends the reset hold per advance, not per refresh", async () => {
  const { host, events, fake } = openHost();
  await load(host);
  // Warm the pacer so the next refresh is a deterministic four-advance catch-up.
  tick(host, 0, 0, false);
  assert.equal(fake.frames.length, 1);

  // The tick owes four advances but only two hold frames remain: Reset must
  // reach exactly the first two advances, not all four (WR-01).
  host.tick({
    nowMs: 4 * FRAME_MS,
    buttons: 0,
    audio: false,
    reset: { bits: RESET_BIT, frames: 2 },
  });
  assert.equal(framesOf(events).at(-1).advances, 5, "one warm advance plus four");
  const tail = fake.frames.slice(1);
  assert.equal(tail.length, 4);
  assert.deepEqual(tail.map(bits => (bits & RESET_BIT) !== 0), [true, true, false, false]);
  host.close();
});

test("importMedia succeeds before the first advance and refuses after it", async () => {
  const { host, events, fake } = openHost();
  await load(host);
  const before = host.importMedia(new Uint8Array([1, 2, 3, 4]));
  assert.deepEqual(
    { ok: before.ok, status: before.status, generation: before.generation },
    { ok: true, status: 0, generation: 0 });
  assert.equal(fake.imports.length, 1);

  tick(host, 0, 0, false);
  assert.equal(framesOf(events).at(-1).advances, 1);
  const after = host.importMedia(new Uint8Array([5, 6, 7, 8]));
  assert.equal(after.ok, false);
  assert.equal(after.code, "refused");
  assert.equal(typeof after.detail, "string");
  assert.equal(typeof after.status, "number", "the combined reply keeps status");
  assert.equal(typeof after.generation, "number", "the combined reply keeps generation");
  assert.equal(fake.imports.length, 1, "the refused import never reached the core");
  host.close();
});

test("copyMedia keeps the unsupported and limit distinction and copies fresh bytes", async () => {
  const { host, fake } = openHost();
  await load(host);
  const unsupported = host.copyMedia({ mode: "mirror" });
  assert.equal(unsupported.ok, false);
  assert.equal(unsupported.status, 2);
  assert.equal(unsupported.code, "unsupported");

  fake.media = Uint8Array.from({ length: 34816 }, (_unused, index) => index & 0xff);
  const mirror = host.copyMedia({ mode: "mirror" });
  assert.equal(mirror.ok, true);
  assert.equal(mirror.status, 0);
  assert.equal(mirror.extent, 34816);
  assert.equal(mirror.identity, "muhtari-battery-v1");
  assert.equal(mirror.generation, 0);
  assert.ok(!Object.hasOwn(mirror, "copiedAt"), "copiedAt stays internal to the save session");
  assert.deepEqual(mirror.bytes, fake.media, "the copy matches the live media");

  // A fresh copy, not a live view: changing it does not touch the core.
  mirror.bytes[0] = (mirror.bytes[0] + 1) & 0xff;
  const exact = host.copyMedia({ mode: "exact" });
  assert.equal(exact.ok, true);
  assert.deepEqual(exact.bytes, fake.media, "the core media is unchanged");
  assert.notEqual(exact.bytes.buffer, mirror.bytes.buffer, "each copy owns its buffer");
  host.close();
});

test("copyMedia maps bridge statuses to codes", async () => {
  // 1 is LF_INVALID_ARGUMENT, not a size limit; 2 unsupported; 3/4 are limits.
  for (const [status, code] of [[1, "failed"], [2, "unsupported"], [3, "limit"], [4, "limit"]]) {
    const { host } = openHost({
      wrap: module => new Proxy(module, {
        get(target, property) {
          if (property === "_lfweb_media_copy") return () => status;
          return target[property];
        },
      }),
    });
    await load(host);
    const reply = host.copyMedia({ mode: "exact" });
    assert.equal(reply.ok, false);
    assert.equal(reply.status, status);
    assert.equal(reply.code, code, `status ${status}`);
    host.close();
  }
});

test("the player's media caps equal the protocol table", () => {
  // The descriptors the player sends in init must carry the same caps the
  // protocol enforces (D-10).
  assert.equal(SYSTEMS.a78.mediaMaxBytes, protocol.MEDIA_MAX_BYTES.a78);
  assert.equal(SYSTEMS.nes.mediaMaxBytes, protocol.MEDIA_MAX_BYTES.nes);
});

test("a successful load reply carries the initial media snapshot", async () => {
  // No battery: the snapshot is the unsupported reply, and no tick re-copies.
  const { host, events } = openHost();
  const unsupported = await load(host);
  assert.equal(unsupported.ok, true);
  assert.equal(unsupported.media.ok, false);
  assert.equal(unsupported.media.status, 2);
  assert.equal(unsupported.media.code, "unsupported");
  assert.equal(unsupported.media.epoch, unsupported.epoch);
  tick(host, 0, 0, false);
  assert.equal(events.filter(event => event.type === "media").length, 0);
  host.close();

  // A 34816-byte span: the snapshot is taken after insert at generation 0.
  const { host: host2, fake: fake2 } = openHost();
  fake2.media = Uint8Array.from({ length: 34816 }, (_unused, index) => index & 0xff);
  const reply = await load(host2);
  assert.equal(reply.media.ok, true);
  assert.equal(reply.media.status, 0);
  assert.equal(reply.media.extent, 34816);
  assert.equal(reply.media.identity, "muhtari-battery-v1");
  assert.equal(reply.media.generation, 0);
  assert.equal(reply.media.epoch, reply.epoch);
  assert.deepEqual(reply.media.bytes, fake2.media, "the snapshot matches the live media");
  host2.close();
});

test("a tick after a media generation change emits one media event after the frame", async () => {
  const { host, events, fake } = openHost();
  fake.media = Uint8Array.from({ length: 34816 }, (_unused, index) => index & 0xff);
  await load(host);
  // The game writes the battery: a new generation and new bytes.
  fake.generation = 1;
  fake.media = Uint8Array.from({ length: 34816 }, (_unused, index) => (index + 1) & 0xff);
  tick(host, 0, 0, false);

  assert.deepEqual(events.map(event => event.type), ["frame", "media"],
    "the event order inside a tick is audio, frame, media");
  const [media] = events.filter(event => event.type === "media");
  assert.equal(protocol.isValidEvent(media), true, JSON.stringify(media));
  assert.equal(media.generation, 1);
  assert.equal(media.extent, 34816);
  assert.equal(media.identity, "muhtari-battery-v1");
  assert.ok(media.bytes instanceof Uint8Array, "the event carries a copied typed array");
  assert.deepEqual(media.bytes, fake.media);

  // No further change: the next tick emits no media event.
  tick(host, FRAME_MS, 0, false);
  assert.equal(events.filter(event => event.type === "media").length, 1);
  host.close();
});

test("an oversized media import is refused with limit before it reaches the core", async () => {
  const { host, fake } = openHost();
  const cap = protocol.MEDIA_MAX_BYTES.a78;
  await load(host, cartridge(), { system: descriptor({ mediaMaxBytes: cap }) });

  const over = host.importMedia(new Uint8Array(cap + 1));
  assert.equal(over.ok, false);
  assert.equal(over.code, "limit");
  assert.equal(typeof over.epoch, "number");
  assert.deepEqual(fake.imports, [], "the oversized payload never reached the core");
  assert.ok(!fake.events.includes("media_import"), "the cap is checked before _malloc");

  const at = host.importMedia(new Uint8Array(cap));
  assert.equal(at.ok, true);
  assert.equal(fake.imports.length, 1, "a payload at the cap imports");
  host.close();
});

test("an oversized load is refused with limit before a module is created", async () => {
  const { host, fake } = openHost();
  const reply = await host.load(new Uint8Array(SYSTEMS.a78.maxBytes + 1), {
    system: descriptor(), region: "ntsc", attached: false, ready: Promise.resolve(),
  });
  assert.deepEqual(reply, { ok: false, code: "limit", detail: "the file is too large" });
  assert.equal(fake.created ?? 0, 0, "the limit is checked before loadGlue or _malloc");
  assert.deepEqual(fake.loads, []);
  host.close();
});

test("the epoch is published per successful load and tags every event and reply", async () => {
  const { host, events } = openHost();
  const first = await load(host);
  assert.equal(first.epoch, 1);
  tick(host, 0, 0, false);
  assert.equal(framesOf(events).at(-1).epoch, 1, "the frame carries the load epoch");

  // An oversized attempt is refused before it can touch the live core; it must
  // not publish or consume an epoch (WR-05).
  const refused = await host.load(new Uint8Array(SYSTEMS.a78.maxBytes + 1), {
    system: descriptor(), region: "ntsc", attached: false, ready: Promise.resolve(),
  });
  assert.equal(refused.ok, false);
  assert.equal(Object.hasOwn(refused, "epoch"), false, "a failed load has no epoch");
  tick(host, FRAME_MS, 0, false);
  assert.equal(framesOf(events).at(-1).epoch, 1, "the live epoch is unchanged");

  // Both media replies carry the live epoch.
  const copied = host.copyMedia({ mode: "exact" });
  assert.equal(copied.epoch, 1);
  const imported = host.importMedia(new Uint8Array(4));
  assert.equal(imported.epoch, 1);

  // A second successful load publishes the next epoch; the first reply is now
  // stale and the drop predicate rejects it.
  const second = await load(host, cartridge(2));
  assert.equal(second.epoch, 2);
  assert.equal(protocol.isCurrentEpoch(copied.epoch, second.epoch), false,
    "the stale reply is dropped");
  const fresh = host.copyMedia({ mode: "exact" });
  assert.equal(fresh.epoch, 2);
  assert.equal(protocol.isCurrentEpoch(fresh.epoch, second.epoch), true);
  host.close();
});

test("close() destroys once, clears the cache and invalidates the epoch", async () => {
  const { host, fake } = openHost();
  await load(host);
  host.close();
  assert.equal(fake.destroyed, 1);
  assert.equal(fake.events.filter(event => event === "destroy").length, 1);
  host.close();
  assert.equal(fake.destroyed, 1, "close() is idempotent");

  const after = await load(host);
  assert.deepEqual(after, { ok: false, code: "stopped", detail: "closed" });
  assert.equal(fake.created, 1);
  assert.equal(fake.loads.length, 1);
});
