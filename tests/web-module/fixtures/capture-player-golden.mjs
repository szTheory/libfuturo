// SPDX-License-Identifier: Apache-2.0
// Captures the pre-refactor player boundary with the fake core, or checks that
// two fresh runs (and the committed file) agree. The runner is exported so the
// post-refactor player-golden test reuses the same 120-refresh script instead of
// duplicating it. Only digests, integers and ordered names are written.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

import { createPlayer } from "../../../examples/browser-player/libfuturo-player.mjs";
import { installPage, settle } from "../fake-dom.mjs";

const OUTPUT = new URL("./player-golden.json", import.meta.url);
const assetBase = new URL("../fake-glue/", import.meta.url).href;
export const SAVE_RULES = new URL("../../../examples/browser-player/saves.mjs", import.meta.url).href;

export const REFRESHES = 120;
const A78_EXTENT = 34816;

// The player imports its save rules and, after the host seam lands, the three
// host modules through `files`. The adapter is selected through workerHost; the
// pacing, protocol and host URLs travel in the worker's init payload.
export const HOST_FILES = {
  saveRules: SAVE_RULES,
  pacing: new URL("../../../examples/browser-player/pacing.mjs", import.meta.url).href,
  coreProtocol: new URL("../../../examples/browser-player/core-protocol.mjs", import.meta.url).href,
  host: new URL("../../../examples/browser-player/in-process-host.mjs", import.meta.url).href,
  workerHost: new URL("../fake-glue/async-host.mjs", import.meta.url).href,
};

// D-22's exact-equality list: the reroute must not change these fields. The
// flush timing is excluded because a worker round trip cannot copy synchronously;
// it is asserted separately.
export const FIELD_SET = ["frames", "pushCount", "totalSamples", "states", "record", "export"];

export function compareFieldSet(left, right) {
  for (const field of FIELD_SET) {
    assert.deepEqual(left[field], right[field], `the ${field} field differs from the golden`);
  }
}

const sha256 = value => createHash("sha256").update(value).digest("hex");

// Fixed key events at fixed refresh indices. The player polls held keys once per
// refresh, so this reaches the fake core deterministically.
export const KEY_SCRIPT = [
  { at: 5, type: "keydown", code: "KeyZ" },
  { at: 15, type: "keyup", code: "KeyZ" },
  { at: 20, type: "keydown", code: "ArrowLeft" },
  { at: 35, type: "keyup", code: "ArrowLeft" },
  { at: 40, type: "keydown", code: "KeyX" },
  { at: 60, type: "keyup", code: "KeyX" },
  { at: 65, type: "keydown", code: "ArrowRight" },
  { at: 80, type: "keyup", code: "ArrowRight" },
  { at: 85, type: "keydown", code: "Space" },
  { at: 100, type: "keyup", code: "Space" },
];

// A cartridge whose last byte names it.
function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

// A rammed save span: deterministic bytes and the generation a later poll sees.
const savedBytes = (extent, seed = 1) => Uint8Array.from(
  { length: extent }, (_unused, index) => (index * 7 + seed) & 0xff);

function makeStore() {
  const entries = new Map();
  const writes = [];
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  return {
    writes,
    async read(key) {
      return entries.get(keyOf(key)) ?? null;
    },
    async write(key, record, expectedRevision) {
      const id = keyOf(key);
      const current = entries.get(id) ?? null;
      writes.push({ key, record, expectedRevision });
      if ((current?.revision ?? null) !== (expectedRevision ?? null)) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      entries.set(id, structuredClone(record));
      return { status: "saved", revision: record.revision };
    },
    async delete(key, revision) {
      const id = keyOf(key);
      const current = entries.get(id) ?? null;
      if (!current || current.revision !== revision) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      entries.delete(id);
      return { deleted: true };
    },
  };
}

function makeLock() {
  return {
    async request() {
      return { release() {} };
    },
  };
}

/**
 * Drive the player over exactly REFRESHES refreshes and return the observable
 * boundary. `files` must name the save rules and, after the host seam lands,
 * the pacing, protocol and host modules.
 */
export async function runPlayerGolden({ files }) {
  const page = installPage();
  const states = [];
  const store = makeStore();
  const lock = makeLock();
  const player = createPlayer(page.canvas, {
    assetBase,
    files,
    onState: state => states.push(state),
    saveStore: store,
    saveLock: lock.request,
    legacyIndexedDB: null,
    saveIntervalMs: 100000,
  });

  // A battery span before the load, so decideSave takes the battery path.
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  await settle();

  for (let refresh = 0; refresh < REFRESHES; refresh += 1) {
    for (const event of KEY_SCRIPT) {
      if (event.at === refresh) page.canvas.dispatch(event.type, { code: event.code });
    }
    page.tick();
  }

  const frames = [...globalThis.fakeCore.frames];
  // v3: the worklet port is transferred, so the adapter pushes chunks to the
  // fake node port and the main thread never sees a `{ push }` message.
  const pushes = page.messages.filter(message => message.samples);
  const pushCount = pushes.length;
  const totalSamples = pushes.reduce((sum, message) => sum + message.samples.length, 0);

  // A vacuous run must fail: 120 refreshes must have advanced 120 frames and
  // produced audio.
  assert.equal(frames.length, REFRESHES, "the run did not advance once per refresh");
  assert.ok(pushCount > 0, "the run produced no audio push");
  assert.ok(totalSamples > 0, "the run produced no audio samples");

  // Force one save write, then observe that the copy preceded the resolution.
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.events = [];
  const flushing = player.flushSave();
  const copiedSynchronously = globalThis.fakeCore.events.includes("media_copy");
  await flushing;
  const copiedByResolve = globalThis.fakeCore.events.includes("media_copy");
  assert.equal(store.writes.length, 1, "the flush did not write exactly once");
  const record = store.writes[0].record;

  const exported = player.exportSave();
  assert.equal(exported.ok, true, "exportSave failed");

  player.destroy();

  return {
    refreshes: REFRESHES,
    frames,
    pushCount,
    totalSamples,
    states: states.map(state => state.state),
    record: {
      extentBytes: record.extentBytes,
      saveFormat: record.saveFormat,
      payloadDigest: record.payloadDigest,
      provenance: record.provenance,
    },
    export: {
      ok: exported.ok,
      bytesSha256: sha256(exported.bytes),
      bytesLength: exported.bytes.length,
      extent: exported.extent,
      identity: exported.identity,
    },
    flush: { copiedSynchronously, copiedByResolve },
  };
}

function sourceRevision() {
  return execFileSync("git", ["rev-parse", "HEAD"], { cwd: new URL("../../../", import.meta.url) })
    .toString().trim();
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
  const observation = await runPlayerGolden({ files: HOST_FILES });
  const golden = {
    sourceRevision: sourceRevision(),
    capturedAt: new Date().toISOString(),
    ...observation,
  };
  assertNoPayload(golden);
  return golden;
}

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
    // Two fresh captures use the same adapter, so the whole observation agrees.
    compareGolden(first, second);
    if (existsSync(OUTPUT)) {
      // The committed file is the pre-refactor record: compare the D-22 field
      // set and leave its flush timing alone.
      compareFieldSet(first, JSON.parse(readFileSync(OUTPUT, "utf8")));
    }
    // The reroute records the new flush semantics: the copy is not synchronous,
    // but it has landed by the time the flush resolves.
    assert.equal(first.flush.copiedSynchronously, false);
    assert.equal(first.flush.copiedByResolve, true);
    process.stdout.write("player golden: two captures agree\n");
  } else {
    const golden = await capture();
    writeFileSync(OUTPUT, `${JSON.stringify(golden, null, 2)}\n`);
    process.stdout.write(`player golden: wrote ${golden.refreshes} refreshes\n`);
  }
}
