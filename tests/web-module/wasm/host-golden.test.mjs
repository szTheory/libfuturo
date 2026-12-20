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

import * as protocol from "../../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../../examples/browser-player/in-process-host.mjs";
import { createPacer } from "../../../examples/browser-player/pacing.mjs";
import { buildFixtures, ROOT } from "../fixtures.mjs";

const golden = JSON.parse(
  readFileSync(new URL("../fixtures/host-golden.json", import.meta.url), "utf8"));

const DIST = join(ROOT, "build/browser-player/dist");
const A78_GLUE = join(DIST, "libfuturo-a7800.mjs");
const NES_GLUE = join(DIST, "libfuturo-nes.mjs");
const TICKS = 60;
const FRAME_MS = 1000 / 60;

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
  // The unsupported media leg is the one that returns no save span.
  assert.deepEqual(golden.legs["a7800-input"].media.before,
    { status: 2, code: "unsupported" });
});

test("the a7800 savekey.a78 leg reproduces extent, identity and generation", async () => {
  await runLeg("a7800-savekey", LEGS["a7800-savekey"], fixtures);
  const media = golden.legs["a7800-savekey"].media;
  assert.equal(media.before.extent, 34816);
  assert.equal(media.before.identity, "muhtari-battery-v1");
  assert.equal(media.before.generation, 0);
  assert.equal(media.after.generation, 3);
});

test("the NES battery leg reproduces extent, identity and generation", async () => {
  await runLeg("nes-battery", LEGS["nes-battery"], fixtures);
  const media = golden.legs["nes-battery"].media;
  assert.equal(media.before.extent, 8192);
  assert.equal(media.before.identity, "nesturbator-save-ram-v1");
  assert.equal(media.before.generation, 0);
  assert.equal(media.after.generation, 57);
});
