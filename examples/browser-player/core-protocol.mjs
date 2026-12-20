// SPDX-License-Identifier: Apache-2.0
// Host seam vocabulary, limits and pure validators. No DOM, no Node globals and
// no imports: the page, a future Worker and node:test all load it unchanged.
export const PROTOCOL_VERSION = "libfuturo-host-v2";

// Commands the player sends to the host, and events the host emits back.
export const COMMAND_TYPES = Object.freeze([
  "load", "tick", "copyMedia", "importMedia", "stop", "close",
]);
export const EVENT_TYPES = Object.freeze(["frame", "audio", "error", "stopped", "media"]);

// Worker lifecycle messages sit outside the host command/event vocabulary (D-04).
export const WORKER_MESSAGE_TYPES = Object.freeze([
  "init", "ready", "tickDone", "release", "shutdown", "closed",
]);

// Errors are values, never throws, across the seam.
export const ERROR_CODES = Object.freeze([
  "unsupported", "limit", "failed", "refused", "stopped", "protocol",
]);

// Per-system cartridge caps, unchanged from the player's pre-refactor limits.
export const MAX_BYTES = Object.freeze({
  a78: 1048704,
  nes: 64 * 1024 * 1024,
});

// Per-system media (battery save) caps. 34816 is the a78 battery extent and
// covers the 32768-byte SaveKey-only game, so it is not 32768 (D-10).
export const MEDIA_MAX_BYTES = Object.freeze({
  a78: 34816,
  nes: 8192,
});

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

// D-03: load, copyMedia and importMedia are request/response and need a
// correlation id; tick, stop and close are fire-and-forget, so the documented
// `{ nowMs, buttons, audio }` tick is valid without one (WR-04).
const REPLY_COMMANDS = Object.freeze(["load", "copyMedia", "importMedia"]);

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

// An audio chunk must be exactly as long as the advance that produced it.
export function isAudioChunkLength(length, advanceReturn) {
  return Number.isInteger(length) && Number.isInteger(advanceReturn)
    && advanceReturn > 0 && length === advanceReturn;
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
    case "tick":
      return Number.isFinite(message.nowMs)
        && Number.isInteger(message.buttons)
        && typeof message.audio === "boolean";
    case "copyMedia":
      return message.mode === "mirror" || message.mode === "exact";
    case "importMedia":
      return isTypedArray(message.bytes)
        && canImportMedia(message.advances)
        && !(Number.isInteger(mediaMaxBytes) && message.bytes.length > mediaMaxBytes);
    default: // stop and close carry no payload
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
    case "audio":
      return isAudioSamples(message.samples);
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
// events: they carry no epoch of their own beyond the tick acknowledgement's.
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
    case "tickDone":
      return isIntegerEpoch(message.epoch)
        && isIntegerId(message.seq)
        && isIntegerId(message.advances)
        && isIntegerId(message.frames)
        && isIntegerId(message.skipped);
    case "release":
      return message.buffer instanceof ArrayBuffer;
    default: // shutdown and closed carry no payload
      return true;
  }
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
    case "tick":
      return Number.isFinite(message.nowMs) && Number.isInteger(message.buttons)
        && typeof message.audio === "boolean" ? null : "protocol";
    case "copyMedia":
      return message.mode === "mirror" || message.mode === "exact" ? null : "protocol";
    case "importMedia":
      if (!isTypedArray(message.bytes)) return "protocol";
      // The media cap is checked before the advance rule so an oversized
      // payload never reaches an allocation (D-10).
      if (Number.isInteger(mediaMaxBytes) && message.bytes.length > mediaMaxBytes) return "limit";
      return canImportMedia(advances ?? message.advances) ? null : "refused";
    default: // stop and close carry no payload
      return null;
  }
}

// An audio chunk must match the advance that produced it, or it is malformed.
export function audioRejection(length, advanceReturn) {
  return isAudioChunkLength(length, advanceReturn) ? null : "protocol";
}
