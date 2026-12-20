// SPDX-License-Identifier: Apache-2.0
// Post-refactor player boundary: the 120-refresh fake-core run must reproduce the
// pre-refactor golden exactly, and the export/flush contract must be unchanged.
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import test from "node:test";

import * as protocol from "../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../examples/browser-player/in-process-host.mjs";
import { SYSTEMS, createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import { createPacer } from "../../examples/browser-player/pacing.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import {
  HOST_FILES, KEY_SCRIPT, REFRESHES, compareFieldSet, runPlayerGolden,
} from "./fixtures/capture-player-golden.mjs";

const golden = JSON.parse(
  readFileSync(new URL("./fixtures/player-golden.json", import.meta.url), "utf8"));
const assetBase = new URL("./fake-glue/", import.meta.url).href;
const A78_EXTENT = 34816;
const FRAME_MS = 1000 / 60;

const sha256 = value => createHash("sha256").update(value).digest("hex");

// The capture's fixed cartridge and rammed save span, repeated here so the
// export proof drives the player directly without touching its internals.
function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

const savedBytes = (extent, seed = 1) => Uint8Array.from(
  { length: extent }, (_unused, index) => (index * 7 + seed) & 0xff);

function makeStore() {
  const entries = new Map();
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  return {
    async read(key) { return entries.get(keyOf(key)) ?? null; },
    async write(key, record, expectedRevision) {
      const current = entries.get(keyOf(key)) ?? null;
      if ((current?.revision ?? null) !== (expectedRevision ?? null)) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      entries.set(keyOf(key), structuredClone(record));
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

const makeLock = () => ({ async request() { return { release() {} }; } });

function descriptor() {
  return {
    name: "a78",
    glue: "libfuturo-a7800.mjs",
    profiles: SYSTEMS.a78.profiles,
    audioRate: 48000,
    maxBytes: SYSTEMS.a78.maxBytes,
    headerless: false,
  };
}

// Drive the player's own host over the same 120 refreshes, then inspect the
// public export and the flush timing at the golden's save state.
async function runForExport() {
  const page = installPage();
  const player = createPlayer(page.canvas, {
    assetBase,
    files: HOST_FILES,
    saveStore: makeStore(),
    saveLock: makeLock().request,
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

  // The golden's flush state: the live span differs from the restored baseline.
  // Flush first, so the mirror holds the exact copy the synchronous export reads.
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 2);
  globalThis.fakeCore.events = [];
  const flushing = player.flushSave();
  const copiedSynchronously = globalThis.fakeCore.events.includes("media_copy");
  await flushing;
  const copiedByResolve = globalThis.fakeCore.events.includes("media_copy");
  const exported = player.exportSave();

  player.destroy();

  return { exported, copiedSynchronously, copiedByResolve };
}

test("the post-refactor player reproduces the pre-refactor 120-refresh golden", async () => {
  const observation = await runPlayerGolden({ files: HOST_FILES });

  // A vacuous run must fail rather than match an empty observation.
  assert.equal(observation.frames.length, REFRESHES, "the run did not advance once per refresh");
  assert.ok(observation.pushCount > 0, "the run produced no audio push");
  assert.ok(observation.totalSamples > 0, "the run produced no audio samples");

  compareFieldSet(observation, golden);
});

test("exportSave is synchronous and its public shape is unchanged", async () => {
  const { exported } = await runForExport();

  assert.equal(exported.ok, true, "exportSave failed");
  assert.equal(typeof exported.then, "undefined", "exportSave must be synchronous");
  assert.deepEqual(Object.keys(exported).sort(), ["bytes", "extent", "identity", "ok"]);
  assert.ok(!Object.hasOwn(exported, "generation"), "exportSave leaked generation");
  assert.ok(!Object.hasOwn(exported, "copiedAt"), "exportSave leaked copiedAt");

  assert.equal(sha256(exported.bytes), golden.export.bytesSha256);
  assert.equal(exported.bytes.length, golden.export.bytesLength);
  assert.equal(exported.extent, golden.export.extent);
  assert.equal(exported.identity, golden.export.identity);
});

test("flushSave records the new async flush semantics", async () => {
  const { copiedSynchronously, copiedByResolve } = await runForExport();
  // A worker round trip cannot copy synchronously; the copy has landed by the
  // time the flush resolves. The committed golden recorded the old behaviour.
  assert.equal(copiedSynchronously, false);
  assert.equal(copiedByResolve, true);
});

test("a 7800 Reset hold is spent per advance across a catch-up tick", async () => {
  const page = installPage();
  const player = createPlayer(page.canvas, {
    assetBase,
    files: HOST_FILES,
    saveStore: makeStore(),
    saveLock: makeLock().request,
    legacyIndexedDB: null,
    saveIntervalMs: 100000,
  });
  await player.load(cartridge());
  await settle();
  const fake = globalThis.fakeCore;
  const resetBit = SYSTEMS.a78.resetBits;
  const resetAdvances = () => fake.frames.filter(bits => (bits & resetBit) !== 0).length;

  // Warm the pacer: the first refresh is one advance.
  page.tick(FRAME_MS);
  assert.equal(fake.frames.length, 1);

  // reset() holds the switch for six advances. A four-advance catch-up spends
  // four of them, leaving two.
  await player.reset();
  page.tick(4 * FRAME_MS);
  assert.equal(fake.frames.length, 5);
  assert.equal(resetAdvances(), 4, "the first catch-up spends four hold frames");

  // The next tick also owes four advances, but only two hold frames remain, so
  // Reset reaches exactly two advances, not all four (WR-01).
  const before = fake.frames.length;
  page.tick(4 * FRAME_MS);
  const tail = fake.frames.slice(before);
  assert.equal(tail.length, 4);
  assert.deepEqual(tail.map(bits => (bits & resetBit) !== 0), [true, true, false, false]);
  assert.equal(resetAdvances(), 6, "the hold is six advances, not eight");
  player.destroy();
});

test("a failed load reports empty provenance, not the previous game's", async () => {
  const page = installPage();
  const states = [];
  const player = createPlayer(page.canvas, {
    assetBase,
    files: HOST_FILES,
    saveStore: makeStore(),
    saveLock: makeLock().request,
    legacyIndexedDB: null,
    saveIntervalMs: 100000,
    onState: state => states.push(state),
  });
  await player.load(cartridge());
  await settle();
  const loaded = states.at(-1);
  assert.equal(loaded.state, "playing");
  assert.equal(loaded.provenance.coreId, "muhtari");

  // A second load refused before a core is installed must report empty
  // provenance instead of the first game's (IN-04).
  await assert.rejects(() => player.load(null));
  const failed = states.at(-1);
  assert.equal(failed.state, "error");
  assert.equal(failed.provenance.coreId, null);
  assert.equal(failed.provenance.profileId, null);
  assert.equal(failed.provenance.moduleVersion, loaded.provenance.moduleVersion);
  player.destroy();
});

test("mirror and exact copies are equal in Phase 19 (staleness 0)", async () => {
  // The same button script the player sent, captured by the shared runner.
  const run = await runPlayerGolden({ files: HOST_FILES });

  installPage();
  globalThis.fakeCore.media = savedBytes(A78_EXTENT, 2);
  const host = createInProcessHost({
    createPacer,
    protocol,
    loadGlue: async () => {
      const { default: create } = await import(
        new URL("./fake-glue/libfuturo-a7800.mjs", import.meta.url).href);
      return create();
    },
    onEvent: () => {},
  });

  const reply = await host.load(cartridge(), {
    system: descriptor(), region: "ntsc", attached: false, headerless: false,
    ready: Promise.resolve(),
  });
  assert.equal(reply.ok, true, JSON.stringify(reply));

  for (let tick = 0; tick < run.frames.length; tick += 1) {
    host.tick({ nowMs: (tick + 1) * FRAME_MS, buttons: run.frames[tick], audio: false });
  }
  // The second instance advanced on exactly the same button script.
  assert.deepEqual(globalThis.fakeCore.frames, run.frames);

  const mirror = host.copyMedia({ mode: "mirror" });
  const exact = host.copyMedia({ mode: "exact" });
  assert.equal(mirror.ok, true, JSON.stringify(mirror));
  assert.equal(exact.ok, true, JSON.stringify(exact));
  assert.deepEqual(mirror.bytes, exact.bytes, "mirror and exact bytes differ");
  assert.equal(mirror.extent, exact.extent);
  assert.equal(mirror.identity, exact.identity);
  assert.equal(mirror.generation, exact.generation);
  assert.equal(mirror.extent, golden.export.extent);
  assert.equal(mirror.identity, golden.export.identity);

  host.close();
});
