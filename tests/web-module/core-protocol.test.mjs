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
  // tick, stop and close are fire-and-forget: the documented shape has no id.
  tick: { type: "tick", epoch: 1, nowMs: 0, buttons: 0, audio: false },
  copyMedia: { type: "copyMedia", id: 3, epoch: 1, mode: "mirror" },
  importMedia: { type: "importMedia", id: 4, epoch: 1, bytes: new Uint8Array(4), advances: 0 },
  stop: { type: "stop", epoch: 1 },
  close: { type: "close", epoch: 1 },
};

const wellFormedEvents = {
  frame: {
    type: "frame", epoch: 1, seq: 1, advances: 1,
    width: 4, height: 2, pixels: new Uint8Array(32),
  },
  audio: { type: "audio", epoch: 1, seq: 2, samples: new Int16Array(800) },
  error: { type: "error", epoch: 1, seq: 3, code: "failed" },
  stopped: { type: "stopped", epoch: 1, seq: 4, reason: "stopped" },
  media: {
    type: "media", epoch: 1, seq: 5, bytes: new Uint8Array(4),
    extent: protocol.MEDIA_MAX_BYTES.a78, identity: "muhtari-battery-v1", generation: 0,
  },
};

test("the vocabulary is exactly the D-03 and D-09 sets", () => {
  assert.equal(protocol.PROTOCOL_VERSION, "libfuturo-host-v2");
  assert.deepEqual([...protocol.COMMAND_TYPES],
    ["load", "tick", "copyMedia", "importMedia", "stop", "close"]);
  assert.deepEqual([...protocol.EVENT_TYPES], ["frame", "audio", "error", "stopped", "media"]);
  assert.deepEqual([...protocol.WORKER_MESSAGE_TYPES],
    ["init", "ready", "tickDone", "release", "shutdown", "closed"]);
  assert.deepEqual([...protocol.ERROR_CODES],
    ["unsupported", "limit", "failed", "refused", "stopped", "protocol"]);
  assert.equal(protocol.MAX_BYTES.a78, 1048704);
  assert.equal(protocol.MAX_BYTES.nes, 64 * 1024 * 1024);
  assert.equal(protocol.MEDIA_MAX_BYTES.a78, 34816);
  assert.equal(protocol.MEDIA_MAX_BYTES.nes, 8192);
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
  assert.ok(wellFormedEvents.audio.samples instanceof Int16Array);
});

test("fire-and-forget commands need no id; request/response commands do", () => {
  // The documented tick shape (D-04) has no id and must be accepted (WR-04).
  const documentedTick = { type: "tick", epoch: 1, nowMs: 0, buttons: 0, audio: false };
  assert.equal(protocol.isValidCommand(documentedTick), true);
  assert.equal(protocol.commandRejection(documentedTick), null);
  for (const type of ["stop", "close"]) {
    assert.equal(protocol.isValidCommand({ type, epoch: 1 }), true, type);
    assert.equal(protocol.commandRejection({ type, epoch: 1 }), null, type);
  }
  // A present-but-invalid id is still refused.
  assert.equal(protocol.isValidCommand({ ...documentedTick, id: -1 }), false);
  assert.equal(protocol.commandRejection({ ...documentedTick, id: -1 }), "protocol");
  // Request/response commands still require their correlation id.
  for (const name of ["load", "copyMedia", "importMedia"]) {
    const { id, ...withoutId } = wellFormedCommands[name];
    assert.equal(protocol.isValidCommand(withoutId), false, name);
    assert.equal(protocol.commandRejection(withoutId), "protocol", name);
  }
});

test("a stale epoch is refused as superseded", () => {
  const command = { ...wellFormedCommands.tick, epoch: 1 };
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

test("the worker lifecycle messages validate all six shapes", () => {
  const wellFormed = {
    init: {
      type: "init", protocolVersion: protocol.PROTOCOL_VERSION,
      protocolUrl: "core-protocol.abc.mjs", pacingUrl: "pacing.abc.mjs",
      hostUrl: "in-process-host.abc.mjs", assetBase: "http://127.0.0.1/",
      systems: { a78: { module: "a78.abc.mjs", wasm: "a78.abc.wasm" } },
    },
    ready: { type: "ready", protocolVersion: protocol.PROTOCOL_VERSION, ok: true },
    tickDone: { type: "tickDone", epoch: 1, seq: 3, advances: 2, frames: 2, skipped: 0 },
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
  // A failed init reply carries the protocol code; the acknowledgement carries seq.
  assert.equal(protocol.isValidWorkerMessage({
    type: "ready", protocolVersion: protocol.PROTOCOL_VERSION, ok: false, code: "protocol",
  }), true);
  assert.equal(Number.isInteger(wellFormed.tickDone.seq), true);

  // Rejected: a tickDone missing a counter, an unknown type, a bad release payload.
  assert.equal(protocol.isValidWorkerMessage({
    type: "tickDone", epoch: 1, seq: 3, advances: 2, frames: 2,
  }), false);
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
  // Without the option the cap is not applied and the five controls are unchanged.
  assert.equal(protocol.commandRejection(over), null);
  assert.equal(protocol.isValidCommand(over), true);
  // The cap is checked before the advance rule: an oversized post-advance import
  // reports limit, not refused.
  assert.equal(protocol.commandRejection(over, { mediaMaxBytes: cap, advances: 1 }), "limit");
});

test("an unknown message type is refused as protocol", () => {
  assert.equal(protocol.isKnownCommand("nope"), false);
  assert.equal(protocol.isKnownCommand("load"), true);
  assert.equal(protocol.isValidCommand({ ...wellFormedCommands.tick, type: "nope" }), false);
  assert.equal(protocol.commandRejection({ ...wellFormedCommands.tick, type: "nope" }), "protocol");
});

test("an audio chunk of the wrong length is refused as protocol", () => {
  assert.equal(protocol.isAudioChunkLength(800, 800), true);
  assert.equal(protocol.isAudioChunkLength(799, 800), false);
  assert.equal(protocol.isAudioChunkLength(801, 800), false);
  assert.equal(protocol.isAudioChunkLength(800, -2), false);
  assert.equal(protocol.audioRejection(800, 800), null);
  assert.equal(protocol.audioRejection(799, 800), "protocol");
  assert.equal(protocol.audioRejection(800, -2), "protocol");
});

test("validators reject malformed ids, epochs, payloads and advances", () => {
  assert.equal(protocol.isIntegerId(-1), false);
  assert.equal(protocol.isIntegerId(1.5), false);
  assert.equal(protocol.isIntegerEpoch(1.5), false);
  assert.equal(protocol.isValidCommand({ ...wellFormedCommands.tick, id: -1 }), false);
  assert.equal(protocol.isValidCommand({ ...wellFormedCommands.tick, epoch: 1.5 }), false);
  assert.equal(protocol.commandRejection({ ...wellFormedCommands.tick, id: -1 }), "protocol");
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
