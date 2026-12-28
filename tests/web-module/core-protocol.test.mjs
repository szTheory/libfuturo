// SPDX-License-Identifier: Apache-2.0
// Fast unit test for the host protocol vocabulary, its pure validators, the five
// negative controls and the purity of the two DOM-free modules.
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import * as protocol from "../../examples/browser-player/core-protocol.mjs";

const readModule = name => readFile(
  new URL(`../../examples/browser-player/${name}`, import.meta.url), "utf8");

const wellFormedCommands = {
  load: {
    type: "load", id: 1, epoch: 1, bytes: new Uint8Array(4), maxBytes: protocol.MAX_BYTES.a78,
  },
  // input, flush, audioFailed, stop and close are fire-and-forget: no id.
  input: { type: "input", epoch: 1, buttons: 0, audio: false },
  flush: { type: "flush", epoch: 1 },
  audioFailed: { type: "audioFailed", epoch: 1, reason: "processorerror" },
  attachAudio: { type: "attachAudio", id: 6, epoch: 1, port: {} },
  copyMedia: { type: "copyMedia", id: 3, epoch: 1, mode: "mirror" },
  importMedia: { type: "importMedia", id: 4, epoch: 1, bytes: new Uint8Array(4), advances: 0 },
  "snapshot-capture": { type: "snapshot-capture", id: 8, epoch: 1 },
  "snapshot-restore": { type: "snapshot-restore", id: 9, epoch: 1, bytes: new Uint8Array(8) },
  stop: { type: "stop", epoch: 1 },
  close: { type: "close", epoch: 1 },
};

const wellFormedEvents = {
  frame: {
    type: "frame", epoch: 1, seq: 1, advances: 1,
    width: 4, height: 2, pixels: new Uint8Array(32),
  },
  ring: {
    type: "ring", epoch: 1, seq: 2, advances: 5,
    fill: 1152, underruns: 0, drops: 0, received: 4800,
    currentFrame: 9600, sampleRate: 48000, at: 1700000000000,
  },
  error: { type: "error", epoch: 1, seq: 3, code: "failed" },
  stopped: { type: "stopped", epoch: 1, seq: 4, reason: "stopped" },
  media: {
    type: "media", epoch: 1, seq: 5, bytes: new Uint8Array(4),
    extent: protocol.MEDIA_MAX_BYTES.a78, identity: "muhtari-battery-v1", generation: 0,
  },
};

test("the vocabulary is exactly the v3 command, event and worker-message sets", () => {
  assert.equal(protocol.PROTOCOL_VERSION, "libfuturo-host-v3");
  assert.deepEqual([...protocol.COMMAND_TYPES],
    ["load", "input", "copyMedia", "importMedia", "snapshot-capture", "snapshot-restore",
      "stop", "close", "flush", "attachAudio", "audioFailed"]);
  assert.deepEqual([...protocol.EVENT_TYPES], ["frame", "ring", "error", "stopped", "media"]);
  assert.deepEqual([...protocol.WORKER_MESSAGE_TYPES],
    ["init", "ready", "release", "shutdown", "closed"]);
  assert.deepEqual([...protocol.ERROR_CODES],
    ["unsupported", "limit", "failed", "refused", "stopped", "protocol"]);
  assert.equal(protocol.MAX_BYTES.a78, 1048704);
  assert.equal(protocol.MAX_BYTES.nes, 64 * 1024 * 1024);
  assert.equal(protocol.MEDIA_MAX_BYTES.a78, 34816);
  assert.equal(protocol.MEDIA_MAX_BYTES.nes, 8192);
  assert.equal(protocol.MAX_BYTES.ngpc, 4259856);
  assert.equal(protocol.MEDIA_MAX_BYTES.ngpc, 4211059);
  assert.equal(protocol.MAX_BYTES.neogeo, 1057264);
  assert.equal(protocol.MEDIA_MAX_BYTES.neogeo, undefined);
  assert.equal(protocol.SNAPSHOT_MAX_BYTES, 8 * 1024 * 1024);
  // The retired vocabulary is gone.
  for (const retired of ["tick", "tickDone", "audio"]) {
    assert.equal(protocol.isKnownCommand(retired), false, retired);
    assert.equal(protocol.isKnownEvent(retired), false, retired);
    assert.equal(protocol.isKnownWorkerMessage(retired), false, retired);
  }
});

test("every well-formed command and event is accepted", () => {
  for (const message of Object.values(wellFormedCommands)) {
    assert.equal(protocol.isValidCommand(message), true, message.type);
    assert.equal(protocol.commandRejection(message), null, message.type);
  }
  for (const message of Object.values(wellFormedEvents)) {
    assert.equal(protocol.isValidEvent(message), true, message.type);
  }
  // The host emits the core's signed 16-bit samples, not a byte view.
  assert.ok(protocol.isAudioSamples(new Int16Array(4)));
});

test("input is fire-and-forget with no nowMs; attachAudio is request/response", () => {
  // The documented input shape (D-16) has no id and no nowMs.
  const documentedInput = { type: "input", epoch: 1, buttons: 0, audio: false };
  assert.equal(protocol.isValidCommand(documentedInput), true);
  assert.equal(protocol.commandRejection(documentedInput), null);
  // nowMs is not part of the v3 input and its presence alone does not refuse it,
  // but a missing `audio` boolean does.
  assert.equal(protocol.isValidCommand({ type: "input", epoch: 1, buttons: 0 }), false);
  assert.equal(protocol.commandRejection({ type: "input", epoch: 1, buttons: 0 }), "protocol");
  // reset is an optional boolean.
  assert.equal(protocol.isValidCommand({ ...documentedInput, reset: true }), true);
  assert.equal(protocol.isValidCommand({ ...documentedInput, reset: "yes" }), false);

  for (const type of ["stop", "close", "flush"]) {
    assert.equal(protocol.isValidCommand({ type, epoch: 1 }), true, type);
    assert.equal(protocol.commandRejection({ type, epoch: 1 }), null, type);
  }
  // audioFailed needs a non-empty reason.
  assert.equal(protocol.isValidCommand({ type: "audioFailed", epoch: 1, reason: "" }), false);
  assert.equal(protocol.commandRejection({ type: "audioFailed", epoch: 1 }), "protocol");

  // A present-but-invalid id is still refused.
  assert.equal(protocol.isValidCommand({ ...documentedInput, id: -1 }), false);
  assert.equal(protocol.commandRejection({ ...documentedInput, id: -1 }), "protocol");
  // Request/response commands still require their correlation id.
  for (const name of ["load", "copyMedia", "importMedia", "attachAudio",
    "snapshot-capture", "snapshot-restore"]) {
    const { id, ...withoutId } = wellFormedCommands[name];
    assert.equal(protocol.isValidCommand(withoutId), false, name);
    assert.equal(protocol.commandRejection(withoutId), "protocol", name);
  }
  // A snapshot restore carries bytes, bounded before allocation.
  assert.equal(protocol.isValidCommand({
    ...wellFormedCommands["snapshot-restore"], bytes: new Uint8Array(0),
  }), false);
  assert.equal(protocol.commandRejection({
    ...wellFormedCommands["snapshot-restore"], bytes: new Uint8Array(0),
  }), "protocol");
  const oversized = new Uint8Array(protocol.SNAPSHOT_MAX_BYTES + 1);
  assert.equal(protocol.isValidCommand({
    ...wellFormedCommands["snapshot-restore"], bytes: oversized,
  }), false);
  assert.equal(protocol.commandRejection({
    ...wellFormedCommands["snapshot-restore"], bytes: oversized,
  }), "limit");
  // attachAudio requires a present port object.
  assert.equal(protocol.isValidCommand({ ...wellFormedCommands.attachAudio, port: null }), false);
  assert.equal(protocol.commandRejection({ ...wellFormedCommands.attachAudio, port: null }), "protocol");
});

test("a stale epoch is refused as superseded", () => {
  const command = { ...wellFormedCommands.input, epoch: 1 };
  assert.equal(protocol.isCurrentEpoch(1, 2), false);
  assert.equal(protocol.isCurrentEpoch(2, 2), true);
  assert.equal(protocol.isValidCommand(command, { epoch: 2 }), false);
  assert.equal(protocol.commandRejection(command, { epoch: 2 }), "stopped");
  // The same command passes at the current epoch: the control is the epoch.
  assert.equal(protocol.isValidCommand({ ...command, epoch: 2 }, { epoch: 2 }), true);
  assert.equal(protocol.commandRejection({ ...command, epoch: 2 }, { epoch: 2 }), null);
});

test("an oversized cartridge is refused against the caller's maxBytes", () => {
  const atLimit = new Uint8Array(protocol.MAX_BYTES.a78);
  const over = new Uint8Array(protocol.MAX_BYTES.a78 + 1);
  assert.equal(protocol.withinMaxBytes(atLimit, protocol.MAX_BYTES.a78), true);
  assert.equal(protocol.withinMaxBytes(over, protocol.MAX_BYTES.a78), false);
  assert.equal(protocol.commandRejection({
    ...wellFormedCommands.load, bytes: over, maxBytes: protocol.MAX_BYTES.a78,
  }), "limit");
  // The NES cap is 64 MiB, so the same image is legal there.
  assert.equal(protocol.withinMaxBytes(over, protocol.MAX_BYTES.nes), true);
  assert.equal(protocol.commandRejection({
    ...wellFormedCommands.load, bytes: over, maxBytes: protocol.MAX_BYTES.nes,
  }), null);
});

test("an import after a positive advance is refused", () => {
  assert.equal(protocol.canImportMedia(0), true);
  assert.equal(protocol.canImportMedia(1), false);
  const command = { ...wellFormedCommands.importMedia, advances: 1 };
  assert.equal(protocol.isValidCommand(command), false);
  assert.equal(protocol.commandRejection(command), "refused");
  // The host's counter wins when supplied, so a silent frame still refuses.
  assert.equal(protocol.commandRejection(wellFormedCommands.importMedia, { advances: 1 }), "refused");
  assert.equal(protocol.commandRejection(wellFormedCommands.importMedia, { advances: 0 }), null);
});

test("a ring event accepts the optional tails, failed and stale flags", () => {
  const base = wellFormedEvents.ring;
  // Without tails/failed/stale it is valid (the minimal report).
  assert.equal(protocol.isValidEvent(base), true);
  // With tails.
  assert.equal(protocol.isValidEvent({
    ...base,
    tails: [{ seq: 16, sentAt: 1700000000000, seenAt: 1700000000002 }],
  }), true);
  // With failed and stale.
  assert.equal(protocol.isValidEvent({ ...base, failed: true, stale: true }), true);
  // A failed event must still carry integer counters, not omit them (W5).
  assert.equal(protocol.isValidEvent({
    type: "ring", epoch: 1, seq: 2, advances: 5, failed: true,
  }), false);
  // A malformed tail is refused.
  assert.equal(protocol.isValidEvent({ ...base, tails: [{ seq: 1 }] }), false);
  assert.equal(protocol.isValidEvent({ ...base, tails: "nope" }), false);
  // Non-integer counters are refused.
  assert.equal(protocol.isValidEvent({ ...base, fill: 1.5 }), false);
  assert.equal(protocol.isValidEvent({ ...base, failed: "yes" }), false);
});

test("a ring event accepts an optional bounded frameTimes window (N10)", () => {
  const base = wellFormedEvents.ring;
  assert.equal(protocol.FRAME_TIMES_MAX, 64);
  // A valid window: the worker clock is fractional, the advance count integer.
  const valid = [
    { at: 1234.5, advances: 4 },
    { at: 1251.25, advances: 5 },
  ];
  assert.equal(protocol.isValidEvent({ ...base, frameTimes: valid }), true);
  assert.equal(protocol.isValidEvent({ ...base, frameTimes: [] }), true);
  // One malformed entry invalidates the whole ring, so the adapter drops it.
  for (const bad of [
    [{ at: NaN, advances: 1 }],
    [{ at: "1", advances: 1 }],
    [{ at: Infinity, advances: 1 }],
    [{ at: 1, advances: 1.5 }],
    [{ at: 1, advances: 0 }],
    [{ at: 1 }],
    [null],
  ]) {
    assert.equal(protocol.isValidEvent({ ...base, frameTimes: bad }), false, JSON.stringify(bad));
  }
  // A non-array and an over-long window are refused.
  assert.equal(protocol.isValidEvent({ ...base, frameTimes: "nope" }), false);
  assert.equal(protocol.isValidEvent({
    ...base,
    frameTimes: Array.from({ length: protocol.FRAME_TIMES_MAX + 1 }, (_, index) => ({
      at: index, advances: index + 1,
    })),
  }), false);
  // At the bound is accepted.
  assert.equal(protocol.isValidEvent({
    ...base,
    frameTimes: Array.from({ length: protocol.FRAME_TIMES_MAX }, (_, index) => ({
      at: index, advances: index + 1,
    })),
  }), true);
});

test("the worker lifecycle messages validate the v3 shapes and audioAttached", () => {
  const wellFormed = {
    init: {
      type: "init", protocolVersion: protocol.PROTOCOL_VERSION,
      protocolUrl: "core-protocol.abc.mjs", pacingUrl: "pacing.abc.mjs",
      hostUrl: "in-process-host.abc.mjs", assetBase: "http://127.0.0.1/",
      systems: { a78: { module: "a78.abc.mjs", wasm: "a78.abc.wasm" } },
    },
    ready: { type: "ready", protocolVersion: protocol.PROTOCOL_VERSION, ok: true },
    release: { type: "release", buffer: new ArrayBuffer(8) },
    shutdown: { type: "shutdown" },
    closed: { type: "closed" },
  };
  for (const message of Object.values(wellFormed)) {
    assert.equal(protocol.isValidWorkerMessage(message), true, message.type);
    // The lifecycle vocabulary is not the host command or event vocabulary.
    assert.equal(protocol.isKnownCommand(message.type), false, message.type);
    assert.equal(protocol.isKnownEvent(message.type), false, message.type);
  }
  // A failed init reply carries the protocol code.
  assert.equal(protocol.isValidWorkerMessage({
    type: "ready", protocolVersion: protocol.PROTOCOL_VERSION, ok: false, code: "protocol",
  }), true);

  // audioAttached is a reply, validated by id and ok.
  assert.equal(protocol.isValidAudioAttached({ type: "audioAttached", id: 3, ok: true }), true);
  assert.equal(protocol.isValidAudioAttached({ type: "audioAttached", id: 3, ok: false }), true);
  assert.equal(protocol.isValidAudioAttached({ type: "audioAttached", id: -1, ok: true }), false);
  assert.equal(protocol.isValidAudioAttached({ type: "audioAttached", id: 3, ok: "yes" }), false);
  assert.equal(protocol.isValidAudioAttached({ type: "audioAttached", ok: true }), false);
  assert.equal(protocol.isValidAudioAttached(null), false);
  // It is not a worker lifecycle message, command or event.
  assert.equal(protocol.isKnownWorkerMessage("audioAttached"), false);
  assert.equal(protocol.isKnownCommand("audioAttached"), false);
  assert.equal(protocol.isKnownEvent("audioAttached"), false);

  // Rejected: an unknown type, a bad release payload, a truncated init.
  assert.equal(protocol.isValidWorkerMessage({ type: "nope" }), false);
  assert.equal(protocol.isValidWorkerMessage({ type: "release", buffer: new Uint8Array(4) }), false);
  assert.equal(protocol.isValidWorkerMessage({ type: "init", protocolVersion: 1 }), false);
  assert.equal(protocol.isValidWorkerMessage(null), false);
});

test("an importMedia over the media cap is refused before the advance check", () => {
  const cap = protocol.MEDIA_MAX_BYTES.a78;
  const at = { ...wellFormedCommands.importMedia, bytes: new Uint8Array(cap) };
  const over = { ...wellFormedCommands.importMedia, bytes: new Uint8Array(cap + 1) };
  assert.equal(protocol.commandRejection(at, { mediaMaxBytes: cap }), null);
  assert.equal(protocol.commandRejection(over, { mediaMaxBytes: cap }), "limit");
  assert.equal(protocol.isValidCommand(at, { mediaMaxBytes: cap }), true);
  assert.equal(protocol.isValidCommand(over, { mediaMaxBytes: cap }), false);
  // Without the option the cap is not applied and the controls are unchanged.
  assert.equal(protocol.commandRejection(over), null);
  assert.equal(protocol.isValidCommand(over), true);
  // The cap is checked before the advance rule: an oversized post-advance import
  // reports limit, not refused.
  assert.equal(protocol.commandRejection(over, { mediaMaxBytes: cap, advances: 1 }), "limit");
});

test("an unknown message type is refused as protocol", () => {
  assert.equal(protocol.isKnownCommand("nope"), false);
  assert.equal(protocol.isKnownCommand("load"), true);
  assert.equal(protocol.isValidCommand({ ...wellFormedCommands.input, type: "nope" }), false);
  assert.equal(protocol.commandRejection({ ...wellFormedCommands.input, type: "nope" }), "protocol");
});

test("an outbound audio chunk outside 1-192 samples is refused as protocol (N4)", () => {
  assert.equal(protocol.AUDIO_CHUNK_MAX, 192);
  assert.equal(protocol.audioRejection(new Int16Array(0)), "protocol");
  assert.equal(protocol.audioRejection(new Int16Array(1)), null);
  assert.equal(protocol.audioRejection(new Int16Array(192)), null);
  assert.equal(protocol.audioRejection(new Int16Array(193)), "protocol");
  assert.equal(protocol.audioRejection(new Int16Array(800)), "protocol");
  // Only signed 16-bit mono samples are a chunk.
  assert.equal(protocol.audioRejection(new Uint8Array(192)), "protocol");
  assert.equal(protocol.audioRejection(null), "protocol");
});

test("validators reject malformed ids, epochs, payloads and advances", () => {
  assert.equal(protocol.isIntegerId(-1), false);
  assert.equal(protocol.isIntegerId(1.5), false);
  assert.equal(protocol.isIntegerEpoch(1.5), false);
  assert.equal(protocol.isValidCommand({ ...wellFormedCommands.input, id: -1 }), false);
  assert.equal(protocol.isValidCommand({ ...wellFormedCommands.input, epoch: 1.5 }), false);
  assert.equal(protocol.commandRejection({ ...wellFormedCommands.input, id: -1 }), "protocol");
  assert.equal(protocol.isValidCommand({ ...wellFormedCommands.load, bytes: [1, 2, 3] }), false);
  assert.equal(protocol.commandRejection({ ...wellFormedCommands.load, bytes: [1, 2, 3] }), "protocol");
  assert.equal(protocol.canImportMedia(-1), false);
  // A second load while one is in flight is the same stale-epoch refusal.
  assert.equal(protocol.commandRejection({ ...wellFormedCommands.load, epoch: 1 }, { epoch: 2 }), "stopped");
});

test("the two pure modules import without a browser and carry no DOM global", async () => {
  for (const name of ["core-protocol.mjs", "pacing.mjs"]) {
    const text = await readModule(name);
    assert.ok(!text.includes("import.meta"), `${name} has no import.meta`);
    assert.doesNotMatch(text, /\b(document|window|navigator|AudioContext|performance)\b/,
      `${name} references no browser global`);
  }
  const pacing = await import("../../examples/browser-player/pacing.mjs");
  assert.equal(typeof pacing.createPacer, "function");
});

test("the host module has no import.meta, static import or relative import()", async () => {
  const text = await readModule("in-process-host.mjs");
  assert.ok(!text.includes("import.meta"));
  assert.doesNotMatch(text, /^\s*import\s/m, "no static import statement");
  assert.doesNotMatch(text, /import\s*\(\s*["'`]\.\.?\//, "no relative dynamic import");
  const host = await import("../../examples/browser-player/in-process-host.mjs");
  assert.equal(typeof host.createInProcessHost, "function");
});

test("the worker modules have no import.meta, static import or relative import()", async () => {
  // The worker and the adapter learn every sibling from the init payload or the
  // manifest, so a digest rename cannot 404 them. The DOM-global scan does not
  // apply: the worker uses a worker global and the adapter constructs a Worker.
  for (const name of ["core-worker.mjs", "worker-host.mjs"]) {
    const text = await readModule(name);
    assert.ok(!text.includes("import.meta"), `${name} has no import.meta`);
    assert.doesNotMatch(text, /^\s*import\s/m, `${name} has no static import statement`);
    assert.doesNotMatch(text, /import\s*\(\s*["'`]\.\.?\//, `${name} has no relative dynamic import`);
  }
  const worker = await import("../../examples/browser-player/core-worker.mjs");
  assert.equal(typeof worker.createWorkerCore, "function");
  const adapter = await import("../../examples/browser-player/worker-host.mjs");
  assert.equal(typeof adapter.createWorkerHost, "function");
});
