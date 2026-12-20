// SPDX-License-Identifier: Apache-2.0
// Captures the pre-refactor core-call golden from the real pinned a7800 and NES
// bridges, or checks that two fresh captures (and the committed file) agree.
// Only digests, integers and ordered names are written; no cartridge bytes, ROM
// name, local path or encoded payload ever reaches the tracked JSON.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

import { buildFixtures, ROOT } from "../fixtures.mjs";

const DIST = join(ROOT, "build/browser-player/dist");
const A78_GLUE = join(DIST, "libfuturo-a7800.mjs");
const NES_GLUE = join(DIST, "libfuturo-nes.mjs");
const OUTPUT = new URL("../fixtures/host-golden.json", import.meta.url);

export const TICKS = 60;
export const FRAME_MS = 1000 / 60;
// A fixed, deterministic button script: one entry per tick, the same on the
// capture side and on the assertion side.
export const BUTTONS = Array.from({ length: TICKS }, (_unused, index) =>
  (index % 5 === 0 ? 1 : 0) | (index % 7 === 0 ? 1 << 4 : 0));

const sha256 = value => createHash("sha256").update(value).digest("hex");

function sourceRevision() {
  return execFileSync("git", ["rev-parse", "HEAD"], { cwd: ROOT }).toString().trim();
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

// The digest window is exactly the loop's ordered advance, audio and video calls.
const LOOP_CALLS = new Set(["_lfweb_advance", "_lfweb_audio", "_lfweb_video"]);

function filteredCallLog(log) {
  return log.filter(entry => LOOP_CALLS.has(entry.name));
}

function callLogDigest(log) {
  return sha256(JSON.stringify(filteredCallLog(log)));
}

function writeString(module, text) {
  const size = module.lengthBytesUTF8(text) + 1;
  const pointer = module._malloc(size);
  assert.ok(pointer, "no memory for the core configuration");
  module.stringToUTF8(text, pointer, size);
  return pointer;
}

function createCore(module, profile, configuration) {
  if (!profile) {
    assert.equal(module._lfweb_create(0, 0), 0, "core create");
    return;
  }
  const profilePointer = writeString(module, profile);
  const configurationPointer = writeString(module, configuration);
  try {
    assert.equal(module._lfweb_create(profilePointer, configurationPointer), 0, "core create");
  } finally {
    module._free(profilePointer);
    module._free(configurationPointer);
  }
}

function load(module, bytes) {
  const pointer = module._malloc(bytes.length || 1);
  assert.ok(pointer, "no memory for the cartridge");
  try {
    module.HEAPU8.set(bytes, pointer);
    return module._lfweb_load(pointer, bytes.length);
  } finally {
    module._free(pointer);
  }
}

// One bounded synchronous media copy at a fixed point. Everything the caller
// needs is sliced out immediately, before any other allocation can move memory.
function mediaFacts(module) {
  const status = module._lfweb_media_copy();
  if (status !== 0) {
    return { status, code: status === 2 ? "unsupported" : "limit" };
  }
  const extent = module._lfweb_media_extent();
  const pointer = module._lfweb_media();
  const bytes = module.HEAPU8.slice(pointer, pointer + extent);
  return {
    status,
    extent,
    identity: module.UTF8ToString(module._lfweb_media_identity()),
    generation: module._lfweb_media_generation(),
    mediaSha256: sha256(bytes),
  };
}

async function runLeg({ name, gluePath, fixture, profile, configuration, media }) {
  assert.ok(existsSync(gluePath), `run scripts/play-web.sh --build-only first (${name})`);
  const { default: create } = await import(pathToFileURL(gluePath).href);
  const module = await create();
  const log = [];
  const state = { recording: false };
  const core = recordCalls(module, log, state);

  createCore(core, profile, configuration);
  assert.equal(load(core, fixture), 0, `${name}: cartridge load`);

  const before = mediaFacts(core);

  const video = [];
  const audio = [];
  state.recording = true;
  for (let tick = 0; tick < TICKS; tick += 1) {
    const samples = core._lfweb_advance(BUTTONS[tick]);
    assert.ok(samples >= 0, `${name}: advance ${tick} halted`);
    if (samples > 0) {
      const start = core._lfweb_audio() / 2;
      audio.push(Buffer.from(core.HEAP16.slice(start, start + samples)));
    }
    const picture = core._lfweb_video();
    const bytes = core._lfweb_width() * core._lfweb_height() * 4;
    video.push(Buffer.from(core.HEAPU8.slice(picture, picture + bytes)));
  }
  state.recording = false;

  const after = mediaFacts(core);

  const geometry = {
    width: core._lfweb_width(),
    height: core._lfweb_height(),
    parNum: core._lfweb_par_num(),
    parDen: core._lfweb_par_den(),
  };
  const fps = { num: core._lfweb_fps_num(), den: core._lfweb_fps_den() };
  const videoBytes = Buffer.concat(video);
  const audioBytes = Buffer.concat(audio);

  const leg = {
    geometry,
    fps,
    ticks: TICKS,
    advances: TICKS,
    callLogSha256: callLogDigest(log),
    callLog: filteredCallLog(log).map(entry => entry.name),
    videoSha256: sha256(videoBytes),
    videoBytes: videoBytes.length,
    audioSha256: sha256(audioBytes),
    audioBytes: audioBytes.length,
    media: { before, after },
  };

  // The plan's fixed media facts. A mismatch is a real change in the pinned
  // cores or the load sequence, never a tolerated variation.
  if (media.kind === "unsupported") {
    assert.deepEqual(before, { status: 2, code: "unsupported" }, `${name}: before media`);
    assert.deepEqual(after, { status: 2, code: "unsupported" }, `${name}: after media`);
  } else {
    assert.equal(before.status, 0, `${name}: before media status`);
    assert.equal(before.generation, media.beforeGeneration, `${name}: before generation`);
    assert.equal(before.extent, media.extent, `${name}: extent`);
    assert.equal(before.identity, media.identity, `${name}: identity`);
    assert.equal(after.status, 0, `${name}: after media status`);
    assert.equal(after.generation, media.afterGeneration, `${name}: after generation`);
    assert.equal(after.extent, media.extent, `${name}: extent`);
    assert.equal(after.identity, media.identity, `${name}: identity`);
  }

  return leg;
}

// Reject any accidental payload: a long string, a path or a cartridge name.
function assertNoPayload(value, path = "root") {
  if (typeof value === "string") {
    assert.ok(value.length <= 64, `${path}: a long string is not a digest`);
    assert.ok(!value.includes("/") && !value.includes("\\"), `${path}: a path leaked`);
    assert.ok(!/\.(a78|nes|bin|sav)$/i.test(value), `${path}: a cartridge name leaked`);
    return;
  }
  if (Array.isArray(value)) {
    value.forEach((entry, index) => assertNoPayload(entry, `${path}[${index}]`));
    return;
  }
  if (value && typeof value === "object") {
    for (const [key, entry] of Object.entries(value)) assertNoPayload(entry, `${path}.${key}`);
  }
}

export async function capture() {
  const fixtures = buildFixtures();
  const read = name => new Uint8Array(readFileSync(fixtures[name]));

  const legs = {};
  legs["a7800-input"] = await runLeg({
    name: "a7800-input",
    gluePath: A78_GLUE,
    fixture: read("input"),
    profile: "muhtari-ntsc-v2",
    configuration: "muhtari-ntsc-play",
    media: { kind: "unsupported" },
  });
  legs["a7800-savekey"] = await runLeg({
    name: "a7800-savekey",
    gluePath: A78_GLUE,
    fixture: read("saveKey"),
    profile: "muhtari-ntsc-v2",
    configuration: "muhtari-ntsc-play-savekey",
    media: {
      kind: "battery",
      extent: 34816,
      identity: "muhtari-battery-v1",
      beforeGeneration: 0,
      afterGeneration: 3,
    },
  });
  legs["nes-battery"] = await runLeg({
    name: "nes-battery",
    gluePath: NES_GLUE,
    fixture: read("battery"),
    profile: null,
    configuration: null,
    media: {
      kind: "battery",
      extent: 8192,
      identity: "nesturbator-save-ram-v1",
      beforeGeneration: 0,
      afterGeneration: 57,
    },
  });

  const golden = {
    sourceRevision: sourceRevision(),
    capturedAt: new Date().toISOString(),
    frameMs: FRAME_MS,
    ticks: TICKS,
    legs,
  };
  assertNoPayload(golden);
  return golden;
}

// Two captures must agree on every field except the wall-clock timestamp and
// the source revision the capture was taken at.
export function compareGolden(left, right) {
  const strip = value => {
    const { capturedAt, sourceRevision, ...rest } = value;
    return rest;
  };
  assert.deepEqual(strip(left), strip(right));
}

const CHECK = process.argv.includes("--check");

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  if (CHECK) {
    const first = await capture();
    const second = await capture();
    compareGolden(first, second);
    if (existsSync(OUTPUT)) {
      compareGolden(first, JSON.parse(readFileSync(OUTPUT, "utf8")));
    }
    process.stdout.write("host golden: two captures agree\n");
  } else {
    const golden = await capture();
    writeFileSync(OUTPUT, `${JSON.stringify(golden, null, 2)}\n`);
    process.stdout.write(`host golden: wrote ${golden.legs && Object.keys(golden.legs).length} legs\n`);
  }
}
