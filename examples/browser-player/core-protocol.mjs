// SPDX-License-Identifier: Apache-2.0
// Host seam vocabulary, limits and pure validators. No DOM, no Node globals and
// no imports: the page, a future Worker and node:test all load it unchanged.
export const PROTOCOL_VERSION = "libfuturo-host-v3";

// Commands the player sends to the host, and events the host emits back.
// v3 (D-15/D-16/D-18): `tick` becomes the fire-and-forget `input`, `flush` and
// `audioFailed` are new, and `attachAudio` transfers the audio port.
export const COMMAND_TYPES = Object.freeze([
  "load", "input", "copyMedia", "importMedia", "snapshot-capture", "snapshot-restore",
  "stop", "close", "flush", "attachAudio", "audioFailed",
]);
// The `audio` event (samples to the main thread) is replaced by `ring` (counters
// and tails only): no sample crosses the main thread (D-02).
export const EVENT_TYPES = Object.freeze(["frame", "ring", "error", "stopped", "media"]);

// Worker lifecycle messages sit outside the host command/event vocabulary (D-04).
// `tickDone` is gone: `input` is fire-and-forget and production owns the advance.
export const WORKER_MESSAGE_TYPES = Object.freeze([
  "init", "ready", "release", "shutdown", "closed",
]);

// Errors are values, never throws, across the seam.
export const ERROR_CODES = Object.freeze([
  "unsupported", "limit", "failed", "refused", "stopped", "protocol",
]);

// Per-system cartridge caps, unchanged from the player's pre-refactor limits.
export const MAX_BYTES = Object.freeze({
  a78: 1048704,
  gb: 8 * 1024 * 1024, gbc: 8 * 1024 * 1024, sms: 1049088, gg: 1049088,
  md: 4 * 1024 * 1024,
  pce: 1024 * 1024,
  ws: 16 * 1024 * 1024, wsc: 16 * 1024 * 1024,
  // A GSPK package: 16-byte header, 64 KiB Color BIOS and up to a 4 MiB cart.
  ngpc: 4259856,
  // The Glueyneo Star Catch bundle exactly; no other Neo Geo content is accepted.
  neogeo: 1057264,
  nes: 64 * 1024 * 1024,
});

// Per-system media (battery save) caps. 34816 is the a78 battery extent and
// covers the 32768-byte SaveKey-only game, so it is not 32768 (D-10).
export const MEDIA_MAX_BYTES = Object.freeze({
  a78: 34816,
  md: 8192, nes: 8192, gb: 32789, gbc: 32789, sms: 32768, gg: 128, ws: 32768, wsc: 32768,
  ngpc: 4211059, // a 4 MiB cart plus 16755 bytes
});

// A save-state snapshot is bounded before it crosses the worker boundary or is
// written to storage. The bridge enforces the same 8 MiB bound.
export const SNAPSHOT_MAX_BYTES = 8 * 1024 * 1024;

// The largest audio chunk the worker may release in one message: 192 samples
// (~4 ms at 48 kHz). 21-02 chunks each advance into releases no larger than this.
export const AUDIO_CHUNK_MAX = 192;

// The frame-time list carried on the ring: the worker's last 64 frame
// emissions (~1.07 s at 59.92 Hz). The measurement unions entries across rings
// because one ring covers about a second, not the whole run (D-09, D-19).
export const FRAME_TIMES_MAX = 64;

export function isKnownCommand(type) {
  return COMMAND_TYPES.includes(type);
}

export function isKnownEvent(type) {
  return EVENT_TYPES.includes(type);
}

export function isKnownWorkerMessage(type) {
  return WORKER_MESSAGE_TYPES.includes(type);
}

export function isErrorCode(code) {
  return ERROR_CODES.includes(code);
}

export function isIntegerId(value) {
  return Number.isInteger(value) && value >= 0;
}

export function isIntegerEpoch(value) {
  return Number.isInteger(value) && value >= 0;
}

export function isTypedArray(value) {
  return value instanceof Uint8Array;
}

// D-03: load, copyMedia, importMedia and attachAudio are request/response and
// need a correlation id; input, flush, audioFailed, stop and close are
// fire-and-forget, so the documented `{ buttons, audio }` input is valid
// without one (WR-04). The transport enforces that attachAudio's port is in the
// transfer list; this module stays Node- and DOM-free and never names MessagePort.
const REPLY_COMMANDS = Object.freeze([
  "load", "copyMedia", "importMedia", "attachAudio", "snapshot-capture", "snapshot-restore",
]);

export function hasValidCommandId(message) {
  return REPLY_COMMANDS.includes(message.type)
    ? isIntegerId(message.id)
    : message.id === undefined || isIntegerId(message.id);
}

// Audio events carry the core's signed 16-bit mono samples, not a byte array.
export function isAudioSamples(value) {
  return value instanceof Int16Array;
}

// A superseded epoch must be dropped: the live host state has moved on.
export function isCurrentEpoch(epoch, current) {
  return isIntegerEpoch(epoch) && isIntegerEpoch(current) && epoch === current;
}

// A cartridge may not exceed the caller-supplied per-system cap.
export function withinMaxBytes(bytes, maxBytes) {
  return isTypedArray(bytes) && Number.isInteger(maxBytes) && maxBytes > 0
    && bytes.length <= maxBytes;
}

// Media import is legal only before the instance's first positive advance.
export function canImportMedia(advances) {
  return isIntegerId(advances) && advances === 0;
}

// One delivery-tail sample: the worker's send timestamp and the worklet's
// receipt timestamp for one chunk in sixteen (D-03).
function isTail(value) {
  return Boolean(value) && typeof value === "object"
    && isIntegerId(value.seq)
    && Number.isFinite(value.sentAt)
    && Number.isFinite(value.seenAt);
}

// One frame emission (D-09): the worker clock at the emission and the cumulative
// advance count. `at` is the worker's monotonic clock, so it is a finite number,
// not an integer id; the ring's own `at` stays integer wall time.
function isFrameTime(value) {
  return Boolean(value) && typeof value === "object"
    && Number.isFinite(value.at)
    && Number.isInteger(value.advances) && value.advances >= 1;
}

export function isValidCommand(message, { epoch, mediaMaxBytes } = {}) {
  if (!message || typeof message !== "object") return false;
  if (!isKnownCommand(message.type)) return false;
  if (!hasValidCommandId(message)) return false;
  if (!isIntegerEpoch(message.epoch)) return false;
  if (epoch !== undefined && !isCurrentEpoch(message.epoch, epoch)) return false;
  switch (message.type) {
    case "load":
      return isTypedArray(message.bytes)
        && Number.isInteger(message.maxBytes)
        && withinMaxBytes(message.bytes, message.maxBytes);
    case "input":
      // No `nowMs`: the worker's own clock drives production (D-09/D-16).
      return Number.isInteger(message.buttons)
        && typeof message.audio === "boolean"
        && (message.fastForward === undefined || typeof message.fastForward === "boolean")
        && (message.reset === undefined || typeof message.reset === "boolean");
    case "audioFailed":
      return typeof message.reason === "string" && message.reason.length > 0;
    case "attachAudio":
      // The port itself is in the transfer list; only its presence is checked.
      return message.port !== null && typeof message.port === "object";
    case "copyMedia":
      return message.mode === "mirror" || message.mode === "exact";
    case "importMedia":
      return isTypedArray(message.bytes)
        && (message.rtcSeconds === undefined || (Number.isInteger(message.rtcSeconds) && message.rtcSeconds >= 0 && message.rtcSeconds <= 0xffffffff))
        && canImportMedia(message.advances)
        && !(Number.isInteger(mediaMaxBytes) && message.bytes.length > mediaMaxBytes);
    case "snapshot-capture":
      return true;
    case "snapshot-restore":
      return isTypedArray(message.bytes)
        && message.bytes.length > 0
        && message.bytes.length <= SNAPSHOT_MAX_BYTES;
    default: // stop, close and flush carry no payload
      return true;
  }
}

export function isValidEvent(message) {
  if (!message || typeof message !== "object") return false;
  if (!isKnownEvent(message.type)) return false;
  if (!isIntegerEpoch(message.epoch)) return false;
  if (!isIntegerId(message.seq)) return false;
  switch (message.type) {
    case "frame":
      return isIntegerId(message.advances)
        && Number.isInteger(message.width) && Number.isInteger(message.height)
        && isTypedArray(message.pixels);
    case "ring":
      // The full worklet report plus the optional tail samples, failure and
      // staleness flags. A failed event still carries integer counters, so the
      // worker sends the last report's values (or zeros) rather than omitting
      // them (W5).
      return isIntegerId(message.fill)
        && isIntegerId(message.underruns)
        && isIntegerId(message.drops)
        && isIntegerId(message.received)
        && isIntegerId(message.currentFrame)
        && isIntegerId(message.sampleRate)
        && isIntegerId(message.at)
        && isIntegerId(message.advances)
        && (message.tails === undefined
          || (Array.isArray(message.tails) && message.tails.every(isTail)))
        // The frame-time list is optional, bounded and entry-validated: one
        // malformed entry makes the whole ring invalid, so the adapter drops it
        // (D-09, D-19, N10).
        && (message.frameTimes === undefined
          || (Array.isArray(message.frameTimes)
            && message.frameTimes.length <= FRAME_TIMES_MAX
            && message.frameTimes.every(isFrameTime)))
        && (message.failed === undefined || typeof message.failed === "boolean")
        && (message.stale === undefined || typeof message.stale === "boolean");
    case "error":
      return isErrorCode(message.code);
    case "stopped":
      return typeof message.reason === "string";
    case "media":
      return isTypedArray(message.bytes)
        && Number.isInteger(message.extent)
        && Number.isInteger(message.generation)
        && (typeof message.identity === "string" || message.identity === null);
    default:
      return false;
  }
}

// Worker lifecycle messages are validated separately from host commands and
// events. `tickDone` is gone (D-15); `attachAudio` is a command, not a worker
// message, so it is not listed here.
export function isValidWorkerMessage(message) {
  if (!message || typeof message !== "object") return false;
  if (!isKnownWorkerMessage(message.type)) return false;
  switch (message.type) {
    case "init":
      return typeof message.protocolVersion === "string"
        && typeof message.protocolUrl === "string"
        && typeof message.pacingUrl === "string"
        && typeof message.hostUrl === "string"
        && typeof message.assetBase === "string"
        && Boolean(message.systems) && typeof message.systems === "object";
    case "ready":
      return typeof message.protocolVersion === "string"
        && typeof message.ok === "boolean"
        && (message.code === undefined || typeof message.code === "string");
    case "release":
      return message.buffer instanceof ArrayBuffer;
    default: // shutdown and closed carry no payload
      return true;
  }
}

// The reply to an `attachAudio` command (Q2): the adapter correlates it by id.
// One definition, shared by the worker (which sends it) and the adapter (which
// validates it).
export function isValidAudioAttached(message) {
  return Boolean(message) && typeof message === "object"
    && message.type === "audioAttached"
    && isIntegerId(message.id)
    && typeof message.ok === "boolean";
}

// The named refusal for a command, or null when the command is acceptable.
// The page and a future Worker can branch on the code without re-deriving it.
export function commandRejection(message, { epoch, advances, mediaMaxBytes } = {}) {
  if (!message || typeof message !== "object") return "protocol";
  if (!isKnownCommand(message.type)) return "protocol";
  if (!hasValidCommandId(message)) return "protocol";
  if (!isIntegerEpoch(message.epoch)) return "protocol";
  if (epoch !== undefined && !isCurrentEpoch(message.epoch, epoch)) return "stopped";
  switch (message.type) {
    case "load":
      if (!isTypedArray(message.bytes) || !Number.isInteger(message.maxBytes)) return "protocol";
      return withinMaxBytes(message.bytes, message.maxBytes) ? null : "limit";
    case "input":
      return Number.isInteger(message.buttons)
        && typeof message.audio === "boolean"
        && (message.fastForward === undefined || typeof message.fastForward === "boolean")
        && (message.reset === undefined || typeof message.reset === "boolean")
        ? null : "protocol";
    case "audioFailed":
      return typeof message.reason === "string" && message.reason.length > 0
        ? null : "protocol";
    case "attachAudio":
      return message.port !== null && typeof message.port === "object" ? null : "protocol";
    case "copyMedia":
      return message.mode === "mirror" || message.mode === "exact" ? null : "protocol";
    case "importMedia":
      if (!isTypedArray(message.bytes)) return "protocol";
      if (message.rtcSeconds !== undefined && (!Number.isInteger(message.rtcSeconds) || message.rtcSeconds < 0 || message.rtcSeconds > 0xffffffff)) return "protocol";
      // The media cap is checked before the advance rule so an oversized
      // payload never reaches an allocation (D-10).
      if (Number.isInteger(mediaMaxBytes) && message.bytes.length > mediaMaxBytes) return "limit";
      return canImportMedia(advances ?? message.advances) ? null : "refused";
    case "snapshot-capture":
      return null;
    case "snapshot-restore":
      if (!isTypedArray(message.bytes) || message.bytes.length === 0) return "protocol";
      return message.bytes.length <= SNAPSHOT_MAX_BYTES ? null : "limit";
    default: // stop, close and flush carry no payload
      return null;
  }
}

// An outbound audio chunk is an Int16Array of 1 through 192 samples inclusive,
// or it is malformed (Q3, N4). This replaces the v2 per-advance length check:
// chunking means a chunk is no longer equal to the advance's return. The worker
// separately checks that each advance's total released samples equals the host
// audio event's length, so the chunk bound here is a defense-in-depth control.
export function audioRejection(samples) {
  return isAudioSamples(samples)
    && samples.length >= 1 && samples.length <= AUDIO_CHUNK_MAX
    ? null : "protocol";
}
