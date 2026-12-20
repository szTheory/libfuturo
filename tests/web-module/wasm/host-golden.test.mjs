// SPDX-License-Identifier: Apache-2.0
// Post-refactor host golden: the real pinned a7800 and NES bridges must
// reproduce the pre-refactor call-log, video, audio and media digests exactly.
// The golden is the contract; a disagreement fixes the seam, never the golden.
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";
import { MessageChannel } from "node:worker_threads";

import * as protocol from "../../../examples/browser-player/core-protocol.mjs";
import { createWorkerCore } from "../../../examples/browser-player/core-worker.mjs";
import { AudioRing } from "../../../examples/browser-player/audio-worklet.mjs";
import * as hostModule from "../../../examples/browser-player/in-process-host.mjs";
import { createInProcessHost } from "../../../examples/browser-player/in-process-host.mjs";
import * as pacing from "../../../examples/browser-player/pacing.mjs";
import { createPacer } from "../../../examples/browser-player/pacing.mjs";
import { buildFixtures, ROOT } from "../fixtures.mjs";

const golden = JSON.parse(
  readFileSync(new URL("../fixtures/host-golden.json", import.meta.url), "utf8"));

const DIST = join(ROOT, "build/browser-player/dist");
const A78_GLUE = join(DIST, "libfuturo-a7800.mjs");
const NES_GLUE = join(DIST, "libfuturo-nes.mjs");
const DIST_BASE = pathToFileURL(`${DIST}/`).href;
// The worker learns its sibling modules by URL in the init payload, exactly as
// the digest-renamed release folder requires.
const PROTOCOL_URL = "test:protocol";
const PACING_URL = "test:pacing";
const HOST_URL = "test:host";
const TICKS = 60;
const FRAME_MS = 1000 / 60;
const AUDIO_RATE = 48000;
const QUANTUM = 128; // one AudioWorklet process() block
const REPORT_QUANTA = 24; // audio-worklet.mjs reports every 24 quanta (~64 ms)

// The same fixed 60-entry button script the capture drove.
const BUTTONS = Array.from({ length: TICKS }, (_unused, index) =>
  (index % 5 === 0 ? 1 : 0) | (index % 7 === 0 ? 1 << 4 : 0));

const sha256 = value => createHash("sha256").update(value).digest("hex");

// The digest window is exactly the loop's ordered advance, audio and video calls.
const LOOP_CALLS = new Set(["_lfweb_advance", "_lfweb_audio", "_lfweb_video"]);

function filteredCallLog(log) {
  return log.filter(entry => LOOP_CALLS.has(entry.name));
}

// A recording proxy: every _lfweb_* call made while `recording` is true is
// appended to `log`, in order. Calls outside the loop (create, load, media copy,
// provenance getters, destroy) happen while recording is false.
function recordCalls(module, log, state) {
  return new Proxy(module, {
    get(target, property, receiver) {
      const value = Reflect.get(target, property, receiver);
      if (typeof property !== "string" || !property.startsWith("_lfweb_")
          || typeof value !== "function") {
        return value;
      }
      return (...args) => {
        const result = value.apply(target, args);
        if (state.recording) log.push({ name: property, args });
        return result;
      };
    },
  });
}

// One bounded media copy at a fixed point. The reply owns its bytes, so the
// digest is taken immediately.
function mediaFacts(host) {
  const reply = host.copyMedia({ mode: "exact" });
  if (!reply.ok) return { status: reply.status, code: reply.code };
  return {
    status: reply.status,
    extent: reply.extent,
    identity: reply.identity,
    generation: reply.generation,
    mediaSha256: sha256(reply.bytes),
  };
}

function descriptorFor(leg) {
  if (leg.system === "a78") {
    return {
      name: "a78",
      profiles: {
        ntsc: {
          profile: "muhtari-ntsc-v2",
          play: "muhtari-ntsc-play",
          savekey: "muhtari-ntsc-play-savekey",
        },
      },
      audioRate: 48000,
      maxBytes: 1048704,
      headerless: false,
    };
  }
  return {
    name: "nes",
    profiles: undefined,
    audioRate: 48000,
    maxBytes: 64 * 1024 * 1024,
    headerless: false,
  };
}

async function runLeg(name, leg, fixtures) {
  const gluePath = leg.system === "a78" ? A78_GLUE : NES_GLUE;
  assert.ok(existsSync(gluePath), "run scripts/play-web.sh --build-only first");

  const bytes = new Uint8Array(readFileSync(fixtures[leg.fixture]));
  const log = [];
  const state = { recording: false };
  const video = [];
  const audio = [];
  const stopped = [];

  const host = createInProcessHost({
    createPacer,
    protocol,
    loadGlue: async () => {
      const { default: create } = await import(pathToFileURL(gluePath).href);
      return recordCalls(await create(), log, state);
    },
    onEvent: event => {
      if (event.type === "audio") {
        // A fresh Int16Array per chunk; copied before the next tick.
        audio.push(Buffer.from(event.samples));
      } else if (event.type === "frame") {
        // Borrowed until the handler returns; copied before the next tick.
        video.push(Buffer.from(event.pixels));
      } else if (event.type === "stopped") {
        stopped.push(event.reason);
      }
    },
  });

  const descriptor = descriptorFor(leg);
  const reply = await host.load(bytes, {
    system: descriptor,
    region: leg.region,
    attached: leg.attached,
    headerless: false,
    ready: Promise.resolve(),
  });
  assert.equal(reply.ok, true, `${name}: load ${JSON.stringify(reply)}`);

  const before = mediaFacts(host);

  state.recording = true;
  for (let tick = 0; tick < TICKS; tick += 1) {
    host.tick({ nowMs: (tick + 1) * FRAME_MS, buttons: BUTTONS[tick], audio: true });
  }
  state.recording = false;

  const after = mediaFacts(host);

  const callLog = filteredCallLog(log);
  const videoBytes = Buffer.concat(video);
  const audioBytes = Buffer.concat(audio);

  const observation = {
    geometry: reply.geometry,
    fps: reply.fps,
    ticks: TICKS,
    advances: TICKS,
    callLogSha256: sha256(JSON.stringify(callLog)),
    callLog: callLog.map(entry => entry.name),
    videoSha256: sha256(videoBytes),
    videoBytes: videoBytes.length,
    audioSha256: sha256(audioBytes),
    audioBytes: audioBytes.length,
    media: { before, after },
  };

  host.close();

  assert.deepEqual(stopped, [], `${name}: the core stopped unexpectedly`);
  assert.equal(video.length, TICKS, `${name}: one frame per tick`);
  assert.equal(audio.length, TICKS, `${name}: one audio chunk per tick`);
  assert.equal(callLog.filter(entry => entry.name === "_lfweb_advance").length, TICKS,
    `${name}: one advance per tick`);
  assert.deepEqual(observation, golden.legs[name], `${name}: golden mismatch`);
  return observation;
}

// The worker-factory leg: the same fixtures and button script through
// createWorkerCore with a recording fake transport. Every frame buffer is
// auto-released, because a transport that never releases starves the three-slot
// pool on the fourth tick and shortens the video digest.
async function runWorkerLeg(name, leg, fixtures) {
  const glueName = leg.system === "a78" ? "libfuturo-a7800.mjs" : "libfuturo-nes.mjs";
  const wasmName = leg.system === "a78" ? "libfuturo-a7800.wasm" : "libfuturo-nes.wasm";
  const gluePath = leg.system === "a78" ? A78_GLUE : NES_GLUE;
  assert.ok(existsSync(gluePath), "run scripts/play-web.sh --build-only first");

  const bytes = new Uint8Array(readFileSync(fixtures[leg.fixture]));
  const descriptor = descriptorFor(leg);
  const log = [];
  const state = { recording: false };
  const video = [];
  const audio = [];
  const stopped = [];
  const sent = [];
  let nextCopyId = 100;
  let fakeNow = 0;
  // The worker's production timer is pumped by the fake clock: a wake runs only
  // when the test advances `fakeNow` to its deadline (D-09, D-26).
  const timers = [];
  let nextTimerId = 0;
  const setTimer = (fn, ms) => {
    nextTimerId += 1;
    timers.push({ id: nextTimerId, at: fakeNow + ms, fn });
    return nextTimerId;
  };
  const clearTimer = id => {
    const index = timers.findIndex(entry => entry.id === id);
    if (index >= 0) timers.splice(index, 1);
  };
  const runDue = () => {
    for (;;) {
      timers.sort((a, b) => a.at - b.at);
      if (timers.length === 0 || timers[0].at > fakeNow + 1e-9) return;
      timers.shift().fn();
    }
  };
  let core;

  const systems = {
    [leg.system]: {
      module: glueName,
      wasm: wasmName,
      profiles: descriptor.profiles,
      audioRate: descriptor.audioRate,
      maxBytes: descriptor.maxBytes,
      mediaMaxBytes: protocol.MEDIA_MAX_BYTES[leg.system],
    },
  };

  // The protocol, pacer and host are the real source modules; the per-system
  // module URL is the real dist glue behind the same recording proxy.
  const loadModule = async url => {
    if (url === PROTOCOL_URL) return protocol;
    if (url === PACING_URL) return pacing;
    if (url === HOST_URL) return hostModule;
    const { default: create } = await import(url);
    return { default: async () => recordCalls(await create(), log, state) };
  };

  core = createWorkerCore({
    post: (message, transfer) => {
      sent.push(message);
      if (message.type === "frame") {
        video.push(Buffer.from(message.pixels));
        // Return the pool buffer as the player would; the release is chained
        // after this tick and before the next one.
        void core.receive({
          type: "release", buffer: transfer[0], slot: message.slot, pool: message.pool,
        });
      } else if (message.type === "stopped") {
        stopped.push(message.reason);
      }
    },
    loadModule,
    // A mutable fake clock drives the worker leg: no display timestamp reaches
    // the worker, only its own injected clock (D-09, D-26).
    now: () => fakeNow,
    setTimer,
    clearTimer,
  });

  async function copyFacts(epoch) {
    const id = nextCopyId;
    nextCopyId += 1;
    await core.receive({ type: "copyMedia", id, epoch, mode: "exact" });
    const reply = sent.find(message => message.id === id);
    if (!reply.ok) return { status: reply.status, code: reply.code };
    return {
      status: reply.status,
      extent: reply.extent,
      identity: reply.identity,
      generation: reply.generation,
      mediaSha256: sha256(reply.bytes),
    };
  }

  await core.receive({
    type: "init",
    protocolVersion: protocol.PROTOCOL_VERSION,
    protocolUrl: PROTOCOL_URL,
    pacingUrl: PACING_URL,
    hostUrl: HOST_URL,
    assetBase: DIST_BASE,
    systems,
  });
  const ready = sent.at(-1);
  assert.equal(ready.type, "ready");
  assert.equal(ready.ok, true, `${name}: worker init ${JSON.stringify(ready)}`);

  const loadId = 1;
  await core.receive({
    type: "load", id: loadId, epoch: 0, bytes,
    maxBytes: descriptor.maxBytes,
    system: leg.system, region: leg.region, attached: leg.attached,
  });
  const reply = sent.find(message => message.id === loadId);
  assert.equal(reply.ok, true, `${name}: worker load ${JSON.stringify(reply)}`);

  const before = await copyFacts(reply.epoch);

  // Attach a real MessageChannel port: the worker is the sole sender of audio
  // on it, and the test collects every pushed chunk into one flat sample stream.
  // The entangled end plays the worklet: it feeds the shipped AudioRing and
  // reports on the real 24-quanta cadence, so the worker's release gate sees a
  // fill baseline instead of treating a silent port as a dead worklet (WR-03).
  const ring = new AudioRing();
  const quantum = new Float32Array(QUANTUM);
  let quanta = 0; // fractional quanta of audio processed, like the worklet
  let pulled = 0; // samples the simulated worklet has consumed
  let reportedAt = 0;
  const { port1, port2 } = new MessageChannel();
  port2.on("message", data => {
    if (data && data.samples instanceof Int16Array) {
      audio.push(Buffer.from(data.samples));
      ring.push(data.samples);
    }
  });
  port2.start();
  // One 128-sample process() block: pull the ring and post a report every 24
  // quanta, exactly as audio-worklet.mjs does. `currentFrame` is the consumed
  // sample count, which advances every report (a frozen clock marks failed).
  const processAudio = ms => {
    quanta += (ms * AUDIO_RATE) / 1000 / QUANTUM;
    while (quanta >= 1) {
      quanta -= 1;
      ring.pull(quantum);
      pulled += QUANTUM;
      if (pulled - reportedAt >= REPORT_QUANTA * QUANTUM) {
        reportedAt = pulled;
        port2.postMessage({
          ...ring.report(), currentFrame: pulled, sampleRate: AUDIO_RATE, at: Date.now(),
        });
      }
    }
  };
  const attachId = 900;
  await core.receive({ type: "attachAudio", id: attachId, epoch: reply.epoch, port: port1 });
  const attached = sent.find(message => message.type === "audioAttached" && message.id === attachId);
  assert.equal(attached?.ok, true, `${name}: attachAudio ${JSON.stringify(attached)}`);

  state.recording = true;
  // Start the production chain on the first input (at the origin), then run one
  // frame per console-grid step by pumping the timer. The 60-tick script sits on
  // the console grid, so the pacer must advance exactly once per step; a moved
  // digest means the accumulation rule is wrong, not the golden (P1, Pitfall A).
  fakeNow = 0;
  await core.receive({
    type: "input", epoch: reply.epoch, buttons: 0, audio: true,
  });
  runDue();
  for (let tick = 0; tick < TICKS; tick += 1) {
    fakeNow = (tick + 1) * FRAME_MS;
    await core.receive({
      type: "input", epoch: reply.epoch, buttons: BUTTONS[tick], audio: true,
    });
    runDue();
    processAudio(FRAME_MS);
    // The port crosses macrotasks: let the pushed chunks reach the simulated
    // worklet and its reports reach the worker before the next tick.
    await new Promise(resolve => setImmediate(resolve));
  }
  state.recording = false;

  // Let the port deliver every pushed chunk. Wait on the sample total, not a
  // chunk count, so 21-02's 192-sample chunking does not change this test.
  const totalAudio = () => audio.reduce((sum, buffer) => sum + buffer.length, 0);
  const expectedAudio = golden.legs[name].audioBytes;
  for (let tries = 0; tries < 400 && totalAudio() < expectedAudio; tries += 1) {
    await new Promise(resolve => setImmediate(resolve));
  }

  const after = await copyFacts(reply.epoch);

  const callLog = filteredCallLog(log);
  const videoBytes = Buffer.concat(video);
  const audioBytes = Buffer.concat(audio);

  const observation = {
    geometry: reply.geometry,
    fps: reply.fps,
    ticks: TICKS,
    advances: TICKS,
    callLogSha256: sha256(JSON.stringify(callLog)),
    callLog: callLog.map(entry => entry.name),
    videoSha256: sha256(videoBytes),
    videoBytes: videoBytes.length,
    audioSha256: sha256(audioBytes),
    audioBytes: audioBytes.length,
    media: { before, after },
  };

  await core.receive({ type: "shutdown" });

  assert.deepEqual(stopped, [], `${name}: the worker core stopped unexpectedly`);
  assert.equal(core.stats().skipped, 0, `${name}: the worker skipped a frame`);
  assert.equal(video.length, TICKS, `${name}: one worker frame per tick`);
  // The audio total is the 60 advances' samples, not a chunk count.
  assert.equal(totalAudio(), expectedAudio, `${name}: audio sample total`);
  assert.equal(callLog.filter(entry => entry.name === "_lfweb_advance").length, TICKS,
    `${name}: one advance per tick`);
  assert.deepEqual(observation, golden.legs[name], `${name}: worker golden mismatch`);
  return observation;
}

const fixtures = buildFixtures();

const LEGS = {
  "a7800-input": {
    system: "a78",
    fixture: "input",
    region: "ntsc",
    attached: false,
  },
  "a7800-savekey": {
    system: "a78",
    fixture: "saveKey",
    region: "ntsc",
    attached: true,
  },
  "nes-battery": {
    system: "nes",
    fixture: "battery",
    region: undefined,
    attached: false,
  },
};

test("the a7800 input.a78 leg reproduces the unsupported-media golden", async () => {
  await runLeg("a7800-input", LEGS["a7800-input"], fixtures);
  const worker = await runWorkerLeg("a7800-input", LEGS["a7800-input"], fixtures);
  // The unsupported media leg is the one that returns no save span.
  assert.deepEqual(golden.legs["a7800-input"].media.before,
    { status: 2, code: "unsupported" });
  assert.deepEqual(worker.media.before, { status: 2, code: "unsupported" });
});

test("the a7800 savekey.a78 leg reproduces extent, identity and generation", async () => {
  await runLeg("a7800-savekey", LEGS["a7800-savekey"], fixtures);
  const worker = await runWorkerLeg("a7800-savekey", LEGS["a7800-savekey"], fixtures);
  const media = golden.legs["a7800-savekey"].media;
  assert.equal(media.before.extent, 34816);
  assert.equal(media.before.identity, "muhtari-battery-v1");
  assert.equal(media.before.generation, 0);
  assert.equal(media.after.generation, 3);
  assert.equal(worker.media.before.extent, 34816);
  assert.equal(worker.media.before.identity, "muhtari-battery-v1");
  assert.equal(worker.media.after.generation, 3);
});

test("the NES battery leg reproduces extent, identity and generation", async () => {
  await runLeg("nes-battery", LEGS["nes-battery"], fixtures);
  const worker = await runWorkerLeg("nes-battery", LEGS["nes-battery"], fixtures);
  const media = golden.legs["nes-battery"].media;
  assert.equal(media.before.extent, 8192);
  assert.equal(media.before.identity, "nesturbator-save-ram-v1");
  assert.equal(media.before.generation, 0);
  assert.equal(media.after.generation, 57);
  assert.equal(worker.media.before.extent, 8192);
  assert.equal(worker.media.before.identity, "nesturbator-save-ram-v1");
  assert.equal(worker.media.after.generation, 57);
});
