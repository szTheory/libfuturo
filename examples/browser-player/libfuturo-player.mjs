// SPDX-License-Identifier: Apache-2.0
// LibFuturo browser player. Serve this file, saves.mjs, audio-worklet.mjs and the
// libfuturo-a7800/libfuturo-nes wasm files from one folder and pass that folder
// as assetBase. The release folder instead passes manifest names through `files`
// and lets this module import the save rules at load time.

const AUDIO_RATE = 48000; // both supported cores produce 48 kHz mono
const MODULE_VERSION = "0.10.0"; // the LibFuturo browser module, recorded as provenance
const AUDIO_WAKE_MS = 250; // a resume() still pending after this has failed
// The teardown bound for the final exact copy and shutdown: a wedged worker
// cannot hang destroy() past this window (D-05).
const FINAL_COPY_MS = 250;
// Keyed by file extension. Bytes passed without a file are matched by magic.
// A .bin is an Atari 7800 image with no 128-byte header, so it carries no
// region or save-device declaration and the page asks for the region.
export const SYSTEMS = {
  a78: {
    glue: "libfuturo-a7800.mjs", audioRate: 48000, magic: "ATARI7800", magicOffset: 1,
    maxBytes: 1048704,
    mediaMaxBytes: 34816, // the battery extent; covers the 32768-byte SaveKey-only game
    resetBits: 1 << 16,
    // The API 8 play profile and its two load configurations per region.
    // SaveKey is a separate configuration, so attaching it is a reload.
    profiles: {
      ntsc: {
        profile: "muhtari-ntsc-v2",
        play: "muhtari-ntsc-play",
        savekey: "muhtari-ntsc-play-savekey",
      },
      pal: {
        profile: "muhtari-pal-v1",
        play: "muhtari-pal-play",
        savekey: "muhtari-pal-play-savekey",
      },
    },
    // Logical controls to core bits, and keys and standard pad buttons to
    // controls. Per system: NES puts the bottom pad button on B.
    bits: {
      a: 1 << 0, b: 1 << 1, up: 1 << 4, down: 1 << 5, left: 1 << 6, right: 1 << 7,
      start: 1 << 16, select: 1 << 17, // the 7800 console's Reset and Select
      pause: 1 << 18, leftDifficulty: 1 << 19, rightDifficulty: 1 << 20,
    },
    keys: {
      ArrowUp: "up", ArrowDown: "down", ArrowLeft: "left", ArrowRight: "right",
      KeyZ: "a", Space: "a", KeyX: "b", Enter: "start", ShiftRight: "select",
    },
    pad: {
      0: "a", 1: "b", 8: "select", 9: "start",
      12: "up", 13: "down", 14: "left", 15: "right",
    },
  },
  nes: {
    glue: "libfuturo-nes.mjs", audioRate: 48000, magic: "NES\x1A", magicOffset: 0,
    maxBytes: 64 * 1024 * 1024,
    mediaMaxBytes: 8192, // the NES battery save extent
    resetBits: 0, // NES has no Reset control in this phase
    bits: {
      a: 1 << 0, b: 1 << 1, select: 1 << 2, start: 1 << 3,
      up: 1 << 4, down: 1 << 5, left: 1 << 6, right: 1 << 7,
    },
    keys: {
      ArrowUp: "up", ArrowDown: "down", ArrowLeft: "left", ArrowRight: "right",
      KeyZ: "a", Space: "a", KeyX: "b", Enter: "start", ShiftRight: "select",
    },
    pad: {
      0: "b", 1: "a", 8: "select", 9: "start",
      12: "up", 13: "down", 14: "left", 15: "right",
    },
  },
};
// A headerless 7800 image uses the same core and profile; only the header
// read and the magic check are skipped.
for (const name of ["gb", "gbc"]) {
  const model = name === "gb" ? "dmg" : "cgb";
  SYSTEMS[name] = {
    ...SYSTEMS.nes, glue: "libfuturo-gb.mjs", maxBytes: 8 * 1024 * 1024, mediaMaxBytes: 32789,
    magic: null, magicOffset: 0,
    profiles: { ntsc: { profile: "gb-" + model + "-v1", play: "gb-" + model + "-default" } },
  };
}
for (const name of ["sms", "gg"]) {
  const gameGear = name === "gg";
  SYSTEMS[name] = {
    ...SYSTEMS.nes, glue: "libfuturo-sms.mjs", maxBytes: 1049088,
    mediaMaxBytes: gameGear ? 128 : 32768, magic: null,
    profiles: { ntsc: {
      profile: name + "-ntsc-v1",
      play: gameGear ? "gg-export-ntsc-native-fm-off" : "sms2-export-ntsc-fm-off",
    } },
    bits: { ...SYSTEMS.nes.bits, start: 1 << 17, select: 0 },
    // Sega puts Button 1 on the left and Button 2 on the right.
    pad: { ...SYSTEMS.nes.pad, 0: "a", 1: "b" },
  };
}
SYSTEMS.md = {
  glue: "libfuturo-md.mjs", audioRate: 48000, magic: "SEGA", magicOffset: 0x100,
  maxBytes: 4 * 1024 * 1024, mediaMaxBytes: 8192, resetBits: 0,
  profiles: { ntsc: {
    profile: "genewhip-ntsc-v1", play: "genewhip-va3-ntsc-u-linear", savekey: "genewhip-va3-ntsc-u-sram8k",
  } },
  bits: { up: 1, down: 2, left: 4, right: 8, b: 16, c: 32, a: 64, start: 128 },
  keys: { ArrowUp: "up", ArrowDown: "down", ArrowLeft: "left", ArrowRight: "right",
    KeyZ: "a", KeyX: "b", KeyC: "c", Enter: "start" },
  pad: { 2: "a", 0: "b", 1: "c", 9: "start", 12: "up", 13: "down", 14: "left", 15: "right" },
};
// TurboGrafx-16 and PC Engine HuCards (DuoSpool). One card format for both
// consoles; the pad's second button is the left one, as on the real pad. No
// saves and no save states.
SYSTEMS.pce = {
  ...SYSTEMS.nes, glue: "libfuturo-pce.mjs", magic: null, maxBytes: 1024 * 1024,
  mediaMaxBytes: 0,
  profiles: { ntsc: { profile: "duospool-pce-hucard-2btn-v1", play: "duospool-hucard-default" } },
  bits: { a: 1, b: 2, select: 4, start: 8, up: 16, right: 32, down: 64, left: 128 },
};
// The console a card was made for is not in the card, so a file named as
// Japanese runs on a PC Engine and any other on a TurboGrafx-16.
const PC_ENGINE_PROFILES = { ntsc: {
  profile: "duospool-pce-hucard-2btn-v1", play: "duospool-hucard-pc-engine",
} };
const PCE_CARD_KIB = [128, 256, 384, 512, 768, 1024];
// WonderSwan and WonderSwan Color (AweBird, with the CC0 Metis boot firmware
// inside the module). The console has two four-way pads: the X pad takes the
// arrows and the d-pad, the Y pad takes W, D, S, A and the right stick. A game
// held upright is shown unrotated.
for (const name of ["ws", "wsc"]) {
  SYSTEMS[name] = {
    ...SYSTEMS.nes, glue: "libfuturo-ws.mjs", magic: null,
    maxBytes: 16 * 1024 * 1024, mediaMaxBytes: 32768,
    profiles: { ntsc: { profile: name + "-v1", play: name + "-default" } },
    bits: { y1: 1, y2: 2, y3: 4, y4: 8, up: 16, right: 32, down: 64, left: 128,
      start: 0x200, a: 0x400, b: 0x800, select: 0 },
    keys: { ...SYSTEMS.nes.keys, KeyW: "y1", KeyD: "y2", KeyS: "y3", KeyA: "y4" },
    // A is the right-hand button on the console.
    pad: { 0: "b", 1: "a", 9: "start", 12: "up", 13: "down", 14: "left", 15: "right" },
  };
}
// Neo Geo Pocket Color. The content is one package holding the user's Color
// BIOS and the cartridge (magic "GSPK"); the desktop shell builds it. The
// console's Option button is `start`.
SYSTEMS.ngpc = {
  glue: "libfuturo-ngpc.mjs", audioRate: 48000, magic: "GSPK", magicOffset: 0,
  maxBytes: 4259856, mediaMaxBytes: 4211059, resetBits: 0,
  profiles: { ntsc: { profile: "geosatchel-ngpc-diagnostic-v1", play: "ngpc-package-boot" } },
  bits: { up: 1, down: 2, left: 4, right: 8, a: 16, b: 32, start: 64 },
  keys: { ArrowUp: "up", ArrowDown: "down", ArrowLeft: "left", ArrowRight: "right",
    KeyZ: "a", Space: "a", KeyX: "b", Enter: "start" },
  pad: { 0: "a", 1: "b", 9: "start", 12: "up", 13: "down", 14: "left", 15: "right" },
};
// Neo Geo MVS (Glueyneo), for local development builds only. The content is one
// GNMV version 3 bundle. Coin is the cabinet's coin slot. There is no battery
// save, so no media cap.
SYSTEMS.neogeo = {
  glue: "libfuturo-neogeo.mjs", audioRate: 48000, magic: "GNMV", magicOffset: 0,
  maxBytes: 1057264, resetBits: 0,
  profiles: { ntsc: { profile: "glueyneo-mvs-v1", play: "glueyneo-mvs-v1-rgb24" } },
  bits: { coin: 0x01, start: 0x02, up: 0x04, down: 0x08, left: 0x10, right: 0x20,
    a: 0x40, b: 0x80, c: 0x100, d: 0x200 },
  keys: { ArrowUp: "up", ArrowDown: "down", ArrowLeft: "left", ArrowRight: "right",
    KeyZ: "a", Space: "a", KeyX: "b", KeyC: "c", KeyV: "d", Enter: "start", ShiftRight: "coin" },
  pad: { 0: "a", 1: "b", 2: "c", 3: "d", 8: "coin", 9: "start",
    12: "up", 13: "down", 14: "left", 15: "right" },
};
SYSTEMS.bin = { ...SYSTEMS.a78, headerless: true, magic: null };
const STICK = 0.5; // how far the left stick moves before it counts
// The two 7800 difficulty switches are physical settings, not game state: they
// keep their position across a cartridge load or region/SaveKey reload.
const DIFFICULTY_MASK = (1 << 19) | (1 << 20);
const LF_UNSUPPORTED = 2;
const LF_LIMIT_EXCEEDED = 3;
const LF_BUFFER_TOO_SMALL = 4;

// Save lifecycle messages. The page maps saveState/saveStatus to its own text.
const SAVE_MESSAGES = {
  busy: "Saves are off in this tab because another tab is playing this game.",
  conflict: "Another tab saved this game more recently. Saving is off in this tab.",
  unavailable: "Saves are unavailable in this browser.",
  refused: "The stored save was refused and left unchanged. Saving is off for this game.",
};

function playerError(code, detail) {
  return Object.assign(new Error(detail ?? code), { code, detail });
}

const hasMagic = (bytes, system) => Boolean(system.magic) && [...system.magic].every(
  (letter, at) => bytes[system.magicOffset + at] === letter.charCodeAt(0));

// Legacy iNES has no reliable timing declaration. Prefer explicit NES 2.0
// timing and use the region in a legacy filename when available.
function nesRegion(bytes, name, choice) {
  if ((bytes[7] & 0x0c) === 0x08) {
    const timing = bytes[12] & 3;
    if (timing === 0 || timing === 1) return timing === 1 ? "pal" : "ntsc";
  }
  if (choice === "ntsc" || choice === "pal") return choice;
  return /\((?:Europe|PAL|Australia)\)/i.test(name ?? "") ? "pal" : "ntsc";
}

// Why the shell could not build a Neo Geo Pocket Color package. A player with
// no shell bridge has no BIOS, so it reads as "no-bios". The page translates
// these strings.
const NGPC_REFUSALS = {
  "no-bios": "Neo Geo Pocket Color needs your own Color BIOS file (65536 bytes)",
  "bad-bios": "Neo Geo Pocket Color needs a 65536-byte Color BIOS, and that file is not one",
  "bad-cart": "the Neo Geo Pocket Color cartridge is empty or over 4 MiB",
  // Only the desktop shell can read a BIOS file and keep it.
  "no-shell": "Neo Geo Pocket Color games need the FuturoPlayer desktop app",
};
// The package the shell builds: a 16-byte header, the Color BIOS, the cartridge.
const NGPC_BIOS_AT = 16;
const NGPC_CART_AT = NGPC_BIOS_AT + 65536;
// GeoSatchel 0.23.1 loads only these cartridge sizes, but its adapter answers
// every refusal with LF_UNSUPPORTED, so the size is checked here to name it.
const NGPC_CART_SIZES = [0x80000, 0x100000, 0x200000, 0x400000];

// The only Neo Geo content accepted: the provider's original Star Catch bundle,
// as its receipt identifies it. The core loads altered region bytes, a changed
// firmware byte included, as valid content, so identity is checked before load.
const NEOGEO_BUNDLE_SHA256 = "1cc01df8332da743dbab7ee9bd9d1f6bd9ab812cdaa0ad11d3f11d281a1ca4d7";
const NEOGEO_REFUSAL = "this local Neo Geo build plays only the unchanged Star Catch test game";

// Size and GNMV version (big-endian, after the magic) first: neither needs a hash.
async function isNeoGeoBundle(bytes, sha256Hex) {
  if (bytes.length !== SYSTEMS.neogeo.maxBytes || !hasMagic(bytes, SYSTEMS.neogeo)) return false;
  if (new DataView(bytes.buffer, bytes.byteOffset, 8).getUint32(4) !== 3) return false;
  return await sha256Hex(bytes) === NEOGEO_BUNDLE_SHA256;
}

function unsupportedReason(bytes, system, status) {
  if (system === "ngpc" && status === LF_UNSUPPORTED
      && !NGPC_CART_SIZES.includes(bytes.length - NGPC_CART_AT)) {
    return "its size must be 512 KiB or 1, 2 or 4 MiB";
  }
  if ((system === "gb" || system === "gbc") && bytes[0x147] === 0x22) {
    return "MBC7 (0x22) requires tilt controls and EEPROM support";
  }
  if (system === "gb" || system === "gbc") return "this Game Boy cartridge type is not supported";
  return "this cartridge type is not supported";
}

// The core behind each system id and file extension. Lower-cased, a name is the
// core's id in the release manifest.
const CORE_NAMES = {
  a78: "Muhtari", bin: "Muhtari", nes: "Nesturbator",
  gb: "GabbaBoy", gbc: "GabbaBoy", sms: "Cogmaster", gg: "Cogmaster",
  md: "Genewhip", gen: "Genewhip",
  pce: "DuoSpool",
  ws: "AweBird", wsc: "AweBird",
  ngpc: "GeoSatchel", ngc: "GeoSatchel", ngp: "GeoSatchel",
  neogeo: "GlueyNeo", gnmv: "GlueyNeo",
};

// The text "Copy error" puts on the clipboard. The last line identifies the
// installation: host parts come from the desktop shell and the core build from
// the release manifest. A part that is not known is left out.
export function refusalReport({ text, details = [], code, detail, system, cores, host }) {
  const name = Object.hasOwn(CORE_NAMES, system) ? CORE_NAMES[system] : null;
  const build = name && cores?.find(core => core?.core === name.toLowerCase())?.buildId;
  const diagnostic = [host?.app, build && `${name} ${build}`, host?.os].filter(Boolean).join(" · ");
  // An "unsupported" sentence already gives its reason, in the player's language.
  return [text, ...details, code, code === "unsupported" ? null : detail, diagnostic]
    .filter(Boolean).join("\n");
}

// Core input bits for the held keys (KeyboardEvent.code values).
export function keyboardBits(codes, system) {
  const { bits, keys } = SYSTEMS[system];
  let held = 0;
  for (const code of codes) held |= bits[keys[code]] ?? 0;
  return held;
}

// Core input bits for the first connected pad with the standard layout.
export function gamepadBits(pads, system) {
  const { bits, pad: buttons } = SYSTEMS[system];
  const pad = Array.from(pads).find(
    entry => entry && entry.connected !== false && entry.mapping === "standard");
  if (!pad) return 0;
  let held = 0;
  for (const [index, name] of Object.entries(buttons)) {
    if (pad.buttons[index]?.pressed) held |= bits[name];
  }
  const [x = 0, y = 0] = pad.axes;
  if (x < -STICK) held |= bits.left;
  if (x > STICK) held |= bits.right;
  if (y < -STICK) held |= bits.up;
  if (y > STICK) held |= bits.down;
  // A console with a second direction pad takes it from the right stick.
  if (bits.y1 !== undefined) {
    const [, , u = 0, v = 0] = pad.axes;
    if (v < -STICK) held |= bits.y1;
    if (u > STICK) held |= bits.y2;
    if (v > STICK) held |= bits.y3;
    if (u < -STICK) held |= bits.y4;
  }
  return held;
}

// The picture size for a box, all in device pixels. The height is always a whole
// multiple N of the source. TV shape takes its width from the console's pixel
// aspect (parN:parD, width to height); Sharp pixels uses N on both axes. Never
// below 1x, even in a box too small for it.
export function layout(boxW, boxH, srcW, srcH, parN, parD, sharp) {
  const num = sharp ? 1 : parN;
  const den = sharp ? 1 : parD;
  const N = Math.max(1, Math.min(
    Math.floor(boxH / srcH), Math.floor((boxW * den) / (srcW * num))));
  // round(srcW * N * num / den) in integers
  const outW = Math.floor((2 * srcW * N * num + den) / (2 * den));
  return { outW, outH: srcH * N, N };
}

// Fit the NES TV-safe area in physical pixels. Keep the complete frame for
// state capture and replay, including the eight overscan pixels at the left, top and bottom.
export function fitNesPicture(boxW, boxH, parN, parD) {
  const aspect = 248 * parN / (224 * parD);
  return {
    outW: Math.max(1, Math.min(boxW, Math.round(boxH * aspect))),
    outH: Math.max(1, Math.min(boxH, Math.round(boxW / aspect))),
  };
}

// Area weights for stretching srcW columns to outW, in units of 1/outW of a
// source pixel: output column i covers [i*srcW, (i+1)*srcW) and source column j
// covers [j*outW, (j+1)*outW). Each output column's weights sum to srcW.
export function columnTable(srcW, outW, left = 0) {
  const taps = Math.ceil(srcW / outW) + 1; // source columns one column can touch
  const first = new Int32Array(outW);
  const weights = new Int32Array(outW * taps);
  for (let column = 0; column < outW; column += 1) {
    const start = column * srcW;
    const end = start + srcW;
    first[column] = left + Math.floor(start / outW);
    for (let tap = 0; tap < taps; tap += 1) {
      const edge = (first[column] - left + tap) * outW;
      weights[column * taps + tap] = Math.max(0, Math.min(end, edge + outW) - Math.max(start, edge));
    }
  }
  return { srcW, outW, taps, first, weights };
}

// Widens RGBA rows with a column table. A column inside one source pixel copies
// it; only a column that straddles two pixels mixes them. Both buffers are
// Uint8Array or Uint8ClampedArray views that start on a 4-byte boundary.
export function resampleColumns(source, srcW, rows, table, out) {
  const { outW, taps, first, weights } = table;
  const words = new Uint32Array(source.buffer, source.byteOffset, srcW * rows);
  const outWords = new Uint32Array(out.buffer, out.byteOffset, outW * rows);
  const half = table.srcW >> 1;
  for (let row = 0; row < rows; row += 1) {
    const line = row * srcW;
    let at = row * outW;
    for (let column = 0; column < outW; column += 1, at += 1) {
      const from = line + first[column];
      const base = column * taps;
      if (weights[base] === table.srcW) {
        outWords[at] = words[from];
        continue;
      }
      for (let channel = 0; channel < 4; channel += 1) {
        let sum = half;
        for (let tap = 0; tap < taps && weights[base + tap] > 0; tap += 1) {
          sum += weights[base + tap] * source[(from + tap) * 4 + channel];
        }
        out[at * 4 + channel] = (sum / table.srcW) | 0;
      }
    }
  }
}

export function createPlayer(canvas, {
  hosted = false,
  cropNes = false,
  assetBase = "./",
  files = null,
  fallbackPad = () => null,
  selectPad = pads => pads,
  filterPadBits = bits => bits,
  onState = () => {},
  onFrame = null,
  saveStore = null,
  saveLock = null,
  saveNamespace = "libfuturo",
  legacyIndexedDB = globalThis.indexedDB,
  saveIntervalMs = 1000,
} = {}) {
  if (globalThis.isSecureContext !== true) {
    throw playerError("insecure-context", "The player needs HTTPS or localhost");
  }
  const base = new URL(assetBase.endsWith("/") ? assetBase : `${assetBase}/`, document.baseURI);
  const drawing = canvas.getContext("2d", { alpha: false });
  // Holds the picture at full width and source height before the last enlargement.
  const widened = document.createElement("canvas");
  const widening = widened.getContext("2d", { alpha: false });

  let state = "idle";
  let failure = {};
  let generation = 0;
  // The generation of the most recently started load. A load whose generation
  // no longer matches was superseded; one that still matches but whose
  // generation moved was cancelled by a worker failure (WR-02).
  let newestLoad = 0;
  // Loads posted to the worker whose reply has not been handled yet. While it
  // is non-zero the worker may already hold a newer core, so an exact copy
  // would read that core into the previous session's key (CR-01).
  let loadPending = 0;
  let destroyed = false;
  // The host owns the core, the pacer and wasm memory. It is imported once on
  // the first load, because a release folder renames every sibling by digest.
  let host = null;
  let hostPromise = null;
  let pendingHost = null; // created but not yet ready; destroy() can terminate it
  let game = null; // the loaded cartridge's system name, or null
  let currentCartridge;
  const keys = new Set(); // codes of the mapped keys held on the canvas
  let picture = null; // the last frame and how it is laid out
  let sharpPixels = false;
  let fastForward = false;
  let frameRequest = 0;
  let pictureDirty = false; // a frame event arrived since the last draw
  // A paint has already happened since the current rAF callback. A new rAF
  // starts a new display frame and clears it, so a frame event can paint on
  // arrival when nothing has painted this refresh, and two frames in one refresh
  // coalesce to one paint (D-08, amended by Phase 22 plan 04).
  let paintSpent = false;
  let cachedProvenance = null; // bridge facts from the last successful load
  let audio = null; // { context, gain, node, ready, failed }
  // A processor error that fired before the adapter existed (the first quantum
  // can fail while ensureHost() is still resolving); relayed once it does.
  let audioErrorPending = false;
  let observer = null;
  let bodyObserver = null; // content around the box can move it without resizing it
  let placed = null; // where place() last left the canvas
  let ratioQuery = null; // fires when devicePixelRatio leaves its current value
  let boxSize = null; // the parent's content box in device pixels, once observed
  let resetRequested = false; // a one-shot 7800 Reset on the next input
  let muted = false;
  let volume = 1;
  let blurred = false; // the window lost focus and has not had it back
  let waking = null; // timer running while a resume() may still succeed
  let wakes = 0;
  let reportedBlocked = false;
  // The last ring report from the worker: counters only, never samples (D-20).
  // ringFailed is sticky until a successful audio retry (D-21).
  let lastRing = null;
  let ringFailed = false;
  // Save state. saveState is the compatibility verdict for the loaded game;
  // saveStatus is the small Saving/Saved/Couldn't save indicator.
  let saveState = null;
  let saveStatus = "idle";
  let saveNotice = null;
  let save = null; // the current session's save record, lock and baselines
  let saveRules = null; // the save module, imported at load time
  let defaultStore = null; // created lazily, only when no store was injected
  let saveTimer = null;
  let loadedBytes = null; // the exact accepted content, for a same-content reload
  let loadedSystem = null; // "a78" or "nes", the canonical system
  let loadedHeaderless = false;
  let loadedRegionChoice; // the region option to reuse on a reload
  let pcEngineCard = false; // kept for a reload of the same HuCard's bytes
  let loadedSaveKey = false; // whether SaveKey was attached on the last load
  let pendingButtons = 0; // console-switch bits the page is holding
  // The pad bits cached from the last refresh: the key handler posts the
  // combined mask at the event but must never poll the gamepad (D-01, §16).
  let lastPadBits = 0;
  // Reported with the state and the load result.
  let region = null;
  let regionSource = null;
  let saveDevice = null;
  let saveKeyState = null;
  let highScore = null;
  let geometry = null;

  // Only while playing: the player itself suspends audio otherwise. A worker
  // ring failure (or a processor error) leaves the game playing silently.
  const blocked = () => state === "playing" && audio !== null && (audio.failed || ringFailed
    || (waking === null && audio.context.state !== "running"));

  const emit = () => {
    reportedBlocked = blocked();
    onState({
      state, ...failure, system: game, audioBlocked: reportedBlocked, muted,
      region, regionSource, saveDevice, saveKey: saveKeyState, highScore, geometry,
      saveState, saveStatus, saveNotice, provenance: provenance(), ring: lastRing,
    });
  };
  const setState = (next, detail = {}) => {
    state = next;
    failure = detail;
    if (!destroyed) emit();
  };

  const away = () => blurred || document.visibilityState !== "visible";
  // Fire-and-forget through the adapter; the worker is the sole sender on the
  // transferred audio port (D-18).
  const flush = () => host?.flush();

  // The host adapter and its protocol are imported once, on the first load. A
  // release folder passes their digest names through `files`. The player imports
  // only the adapter, never the in-worker host or a core (D-24).
  function workerSystems() {
    const table = {};
    for (const [name, system] of Object.entries(SYSTEMS)) {
      // A .bin is loaded as an a78 before it reaches the worker.
      if (name === "bin") continue;
      const asset = files?.[name];
      table[name] = {
        module: asset?.module ?? system.glue,
        wasm: asset?.wasm ?? null,
        profiles: system.profiles,
        audioRate: system.audioRate,
        maxBytes: system.maxBytes,
        mediaMaxBytes: system.mediaMaxBytes,
        // The worker spends the six-frame reset hold per advance (D-17).
        resetBits: system.resetBits,
      };
    }
    return table;
  }

  async function ensureHost() {
    if (host) return host;
    hostPromise ??= (async () => {
      const [coreProtocol, workerModule] = await Promise.all([
        import(new URL(files?.coreProtocol ?? "core-protocol.mjs", base).href),
        import(new URL(files?.workerHost ?? "worker-host.mjs", base).href),
      ]);
      if (destroyed) return null;
      const adapter = workerModule.createWorkerHost({
        workerUrl: new URL(files?.worker ?? "core-worker.mjs", base).href,
        protocol: coreProtocol,
        onEvent: handleEvent,
        init: {
          type: "init",
          protocolVersion: coreProtocol.PROTOCOL_VERSION,
          protocolUrl: new URL(files?.coreProtocol ?? "core-protocol.mjs", base).href,
          pacingUrl: new URL(files?.pacing ?? "pacing.mjs", base).href,
          hostUrl: new URL(files?.host ?? "in-process-host.mjs", base).href,
          assetBase: base.href,
          systems: workerSystems(),
        },
      });
      // Record the adapter before awaiting `ready`, so a destroy() during
      // startup can terminate the worker instead of leaking it (WR-04).
      pendingHost = adapter;
      await adapter.ready;
      if (destroyed) {
        // destroy() may have run while ready was pending: do not install it.
        adapter.terminate();
        adapter.close();
        return adapter;
      }
      // The smoke reads this to prove the worker started; a page with no
      // document element is unaffected.
      const root = globalThis.document?.documentElement;
      if (root) root.dataset.worker = "ready";
      return adapter;
    })();
    try {
      const adapter = await hostPromise;
      pendingHost = null;
      if (!adapter) return null;
      if (destroyed) {
        adapter.terminate();
        adapter.close();
        return adapter;
      }
      host = adapter;
      // An error that fired while the adapter was being created is relayed now:
      // the worklet's first quantum can fail before ensureHost() resolves, and
      // dropping it would leave the game silently unblocked (WR-03).
      if (audioErrorPending) {
        audioErrorPending = false;
        host.audioFailed("processor");
      }
      return host;
    } catch (error) {
      hostPromise = null;
      pendingHost = null;
      throw error;
    }
  }

  // Host events. A frame's borrowed pixels are copied before the pool buffer is
  // returned; a ring carries counters and flags only, never samples (D-02). The
  // worker owns the reset hold, so the player no longer spends it here (D-17).
  function handleEvent(event) {
    if (!event || typeof event !== "object") return;
    // A frame or ring already queued when destroy() starts can arrive while the
    // adapter's async shutdown/terminate chain is still running. Nothing may
    // paint or emit after teardown (IN-03); a frame's pool buffer is still
    // returned so the release accounting stays exact.
    if (destroyed) {
      if (event.type === "frame" && event.pixels?.buffer) host?.release(event.pixels.buffer);
      return;
    }
    switch (event.type) {
      case "frame": {
        try {
          if (!picture || event.pixels.length !== picture.frame.length) return;
          picture.frame.set(event.pixels);
          pictureDirty = true;
        } finally {
          // Return the pool buffer exactly once, including on the early return.
          host?.release(event.pixels.buffer);
        }
        // The cumulative advance count is authoritative for the UI only (D-17).
        if (save) save.advances = event.advances;
        // Paint the latest completed frame on arrival when no paint has happened
        // since the last rAF. A frame that arrives while suspended, paused or
        // stopped stays dirty for the next start, and a second frame in the same
        // display frame coalesces to the next rAF (D-08, amended).
        if (state === "playing" && !paintSpent) presentLatest();
        return;
      }
      case "ring": {
        // Counters and flags for the page and the measurement (D-20, D-25). A
        // worker-reported failure is sticky until a successful audio retry.
        lastRing = {
          fill: event.fill,
          underruns: event.underruns,
          drops: event.drops,
          received: event.received,
          currentFrame: event.currentFrame,
          sampleRate: event.sampleRate,
          at: event.at,
          advances: event.advances,
          failed: event.failed === true,
          stale: event.stale === true,
          tails: Array.isArray(event.tails) ? event.tails : [],
          // Copied explicitly: this case rebuilds the object field by field, so
          // an unlisted field never reaches the page's __rings mirror (D-09).
          frameTimes: Array.isArray(event.frameTimes) ? event.frameTimes : [],
        };
        if (event.failed === true) ringFailed = true;
        if (save) save.advances = event.advances;
        emit();
        return;
      }
      case "media": {
        // The main-thread mirror keeps exportSave() synchronous (D-17). Its
        // documented bound is at most one completed production tick stale while
        // production runs (up to four advances in a catch-up), and current while
        // production is stopped, because a stopped pacer advances no core and
        // produces no new media bytes (D-02).
        if (save) {
          save.mirror = {
            bytes: event.bytes,
            extent: event.extent,
            identity: event.identity,
            generation: event.generation,
          };
        }
        return;
      }
      case "error":
      case "stopped": {
        cachedProvenance = null;
        fail("stopped");
        retireHost();
        return;
      }
    }
  }

  // The context's state changes some time after resume() is called, and without
  // a user gesture the promise never settles, so allow it a moment first.
  function wake() {
    if (!audio) return;
    const mine = ++wakes;
    const settled = () => {
      if (mine !== wakes || destroyed) return;
      clearTimeout(waking);
      waking = null;
      if (blocked() !== reportedBlocked) emit();
    };
    clearTimeout(waking);
    waking = setTimeout(settled, AUDIO_WAKE_MS);
    audio.context.resume().then(settled, settled);
  }

  // The whole device recovery (D-08): an output change or an unexpected context
  // suspension while playing flushes the ring and, when the context is not
  // running, resumes it. The flush resets the ring's fill and primed without
  // touching its underrun/drop counters, so the silent re-prime cannot be
  // counted as an underrun and no stale sample is replayed as a pop. A resume
  // that cannot complete leaves the existing blocked() predicate to surface the
  // page's "Turn on sound" control after AUDIO_WAKE_MS. It never calls
  // flushSave(), never touches the save session and never attaches audio again.
  function audioPathChanged() {
    if (destroyed || state !== "playing") return;
    flush();
    if (audio && audio.context.state !== "running") wake();
  }

  // Bounds an await so a wedged worker cannot hang teardown (D-05).
  // Promise.resolve normalizes the promise arm so its rejection can be caught;
  // the race loser is rejected when terminate() settles the pending request,
  // and the timer is cleared in finally so a winning copy leaves no pending
  // timeout.
  function bounded(promise, ms) {
    let timer;
    const timeout = new Promise(resolve => { timer = setTimeout(() => resolve(null), ms); });
    return Promise.race([Promise.resolve(promise).catch(() => null), timeout])
      .finally(() => clearTimeout(timer));
  }

  // Relay a processor error to the worker, holding it while the adapter is still
  // being created: the worklet's first quantum can fail before ensureHost()
  // resolves, and a dropped error leaves the game silently unblocked (WR-03).
  function relayAudioFailed() {
    if (destroyed) return;
    if (!host) {
      audioErrorPending = true;
      return;
    }
    host.audioFailed("processor");
  }

  // Must run before the first await of load(), so that a click still counts.
  // The node is built after addModule with the worklet's own defaults; its port
  // is transferred to the worker exactly once with attachAudio and never touched
  // again (D-01). The node reference stays only for connect/disconnect.
  function openAudio() {
    if (audio === null) {
      try {
        const context = new AudioContext({
          sampleRate: AUDIO_RATE, latencyHint: "interactive",
        });
        const gain = context.createGain();
        gain.gain.value = muted ? 0 : volume;
        gain.connect(context.destination);
        const opened = { context, gain, node: null, failed: false };
        context.onstatechange = () => {
          if (destroyed) return;
          try {
            // Nothing queued before a pause or a block should play after it.
            if (context.state === "running") flush();
            // An unexpected suspension or interruption while playing is a
            // device-path change, not a pause the player chose: flush and resume,
            // or let blocked() surface the sound control (D-08).
            else if (state === "playing") audioPathChanged();
            emit();
          } catch {
            // A host callback (onState) or a device-path failure must not cross
            // the context's own listener (IN-05).
          }
        };
        opened.ready = context.audioWorklet
          .addModule(new URL(files?.audioWorklet ?? "audio-worklet.mjs", base).href)
          .then(async () => {
            if (destroyed || audio !== opened) return;
            const node = new AudioWorkletNode(context, "libfuturo-audio", {
              numberOfInputs: 0,
              outputChannelCount: [1],
            });
            // A processor error is relayed to the worker, which stops release
            // and keeps the core advancing (D-21, Q1). Only the node still
            // installed for this session may relay, so a replaced node's late
            // error cannot disable the session that replaced it (WR-02).
            node.onprocessorerror = () => {
              if (audio !== opened || opened.node !== node) return;
              relayAudioFailed();
            };
            node.connect(gain);
            opened.node = node;
            // The port is transferred once, after the adapter exists.
            const active = await ensureHost();
            if (destroyed || audio !== opened || !active) {
              if (!active) opened.failed = true;
              return;
            }
            await active.attachAudio(node.port);
            ringFailed = false;
          })
          .catch(() => { opened.failed = true; }); // The picture still plays.
        audio = opened;
      } catch {
        return null;
      }
    }
    wake(); // not awaited
    return audio;
  }

  // "Turn on sound" after a failure: rebuild the node (and the worklet module
  // when it never loaded), transfer a new port and clear the failed state. A
  // late message from the old port is unreachable because the worker detached
  // it (D-04). The context is resumed synchronously in the gesture path.
  function retryAudio() {
    const current = audio;
    if (!current || destroyed) return;
    void (async () => {
      try {
        if (current.context.state === "closed") {
          audio = null;
          const opened = openAudio();
          await opened?.ready;
          return;
        }
        await current.context.resume();
        if (destroyed || audio !== current) return;
        if (!current.node) {
          await current.context.audioWorklet.addModule(
            new URL(files?.audioWorklet ?? "audio-worklet.mjs", base).href);
          if (destroyed || audio !== current) return;
        }
        const node = new AudioWorkletNode(current.context, "libfuturo-audio", {
          numberOfInputs: 0,
          outputChannelCount: [1],
        });
        // The replaced node's handler is detached and the relay is scoped to the
        // node that fired it: a late error from the old node must not disable
        // the session that just attached (WR-02).
        const previous = current.node;
        if (previous) previous.onprocessorerror = null;
        node.onprocessorerror = () => {
          if (current.node === node) relayAudioFailed();
        };
        node.connect(current.gain);
        current.node = node;
        current.failed = false;
        ringFailed = false;
        // The old node is disconnected whether the attach succeeds or not; a
        // failed retry used to leave it connected with its handler live.
        try {
          await host?.attachAudio(node.port);
        } finally {
          previous?.disconnect();
        }
        emit();
      } catch {
        current.failed = true;
        emit();
      }
    })();
  }

  const ratio = () => window.devicePixelRatio || 1;

  // Places the canvas on whole device pixels, or the browser resamples it.
  function place() {
    if (!picture) return;
    canvas.style.position = "relative";
    canvas.style.left = "0px";
    canvas.style.top = "0px";
    const { left, top } = canvas.getBoundingClientRect();
    const scale = ratio();
    // Chrome cuts a length down to its layout step (1/64 device pixel), so aim
    // a quarter step past the whole pixel or it lands one step short.
    const offset = position => {
      const delta = Math.round(position * scale) - position * scale;
      return `${(delta + Math.sign(delta) / 256) / scale}px`;
    };
    canvas.style.left = offset(left);
    canvas.style.top = offset(top);
    placed = canvas.getBoundingClientRect();
  }

  // A layout shift fires no event of its own, so look for one.
  function realign() {
    if (!placed) return;
    const { left, top } = canvas.getBoundingClientRect();
    if (left !== placed.left || top !== placed.top) place();
  }

  // Widen the last frame, then scale vertically without smoothing.
  function paint(bytes = picture.frame) {
    const { width, height, table, wide, outW, outH } = picture;
    if (!table) return; // not laid out: the canvas has had no box yet
    resampleColumns(bytes, width, height, table, wide.data);
    widening.putImageData(wide, 0, 0);
    drawing.imageSmoothingEnabled = false; // a canvas resize turns it back on
    if (picture.crop) {
      drawing.drawImage(widened, 0, 8, outW, 224, 0, 0, outW, outH);
    } else {
      drawing.drawImage(widened, 0, 0, outW, outH);
    }
  }

  // Sizes the canvas for the box, redraws and places it. Returns whether it
  // painted, so a caller that also paints (presentLatest) does not repeat the
  // full resample/putImageData/drawImage pass in one display frame (IN-01).
  function arrange() {
    const box = canvas.parentElement;
    if (!box || !picture) return false;
    const scale = ratio();
    let size = boxSize;
    if (!size) {
      const rect = box.getBoundingClientRect();
      size = { width: Math.floor(rect.width * scale), height: Math.floor(rect.height * scale) };
    }
    const { width, height, aspect } = picture;
    const crop = cropNes && game === "nes" && width === 256 && height === 240;
    const { outW, outH } = crop
      ? fitNesPicture(size.width, size.height, sharpPixels ? 1 : aspect.num, sharpPixels ? 1 : aspect.den)
      : layout(size.width, size.height, width, height, aspect.num, aspect.den, sharpPixels);
    if (outW !== picture.outW || outH !== picture.outH || crop !== picture.crop) {
      Object.assign(picture, {
        outW,
        outH,
        crop,
        table: crop ? columnTable(248, outW, 8) : columnTable(width, outW),
        wide: widening.createImageData(outW, height),
      });
      canvas.width = outW;
      canvas.height = outH;
      widened.width = outW;
      widened.height = height;
    }
    canvas.style.width = `${outW / scale}px`;
    canvas.style.height = `${outH / scale}px`;
    paint();
    place();
    return true;
  }

  // The observer does not fire when only the pixel ratio changes.
  function watchRatio() {
    ratioQuery?.removeEventListener("change", onRatio);
    ratioQuery = window.matchMedia?.(`(resolution: ${ratio()}dppx)`) ?? null;
    ratioQuery?.addEventListener("change", onRatio);
  }
  function observeBox() {
    boxSize = null;
    observer?.disconnect();
    watched = canvas.parentElement;
    if (!watched) return;
    try {
      observer?.observe(canvas.parentElement, { box: "device-pixel-content-box" });
    } catch {
      observer?.observe(canvas.parentElement);
    }
  }
  function onRatio() {
    watchRatio();
    observeBox(); // the box has a new size in device pixels
    arrange();
  }
  function onBoxResize(entries) {
    const size = entries.at(-1)?.devicePixelContentBoxSize?.[0];
    boxSize = size ? { width: size.inlineSize, height: size.blockSize } : null;
    arrange();
  }

  // Follows the box; the host may attach or move the canvas at any time.
  let watched = null; // the parent being observed
  let listening = false;
  function watchSize() {
    if (!canvas.parentElement || canvas.parentElement === watched) return;
    if (!listening && globalThis.ResizeObserver) {
      observer = new ResizeObserver(onBoxResize);
      bodyObserver = new ResizeObserver(place); // also covers a paused game
      if (document.body) bodyObserver.observe(document.body);
    }
    observeBox();
    if (listening) return;
    listening = true;
    watchRatio();
    window.addEventListener("resize", place);
    window.addEventListener("scroll", place, true);
  }

  // A crashed core takes its worker and audio path with it: the next load starts
  // both afresh instead of reusing anything the failure touched.
  function retireHost() {
    host?.terminate();
    host?.close();
    host = null;
    hostPromise = null;
    pendingHost = null;
    audio?.context.close().catch(() => {});
    audio = null;
  }

  function stopLoop() {
    fastForward = false;
    if (frameRequest) cancelAnimationFrame(frameRequest);
    frameRequest = 0;
    host?.stop();
  }

  function fail(detail) {
    // Cancel any in-flight load or save decision: without this, a worker failure
    // during a load is overwritten when the load continuation calls start() and
    // reports "playing" on a terminated worker (CR-02, D-19).
    generation += 1;
    // A worker failure kills the host, so no later copy or write can succeed.
    // Release the previous session's lock now instead of holding it until
    // destroy(), which would keep another tab out for the life of the player
    // (WR-02). The save verdict belongs to the dead game, so clear it too.
    finishSaveSession();
    saveState = null;
    saveStatus = "idle";
    saveNotice = null;
    // A dead worker has no autosave to run.
    clearTimeout(saveTimer);
    saveTimer = null;
    stopLoop();
    flush();
    game = null;
    setState("error", { code: "failed", detail, cartridge: currentCartridge });
  }

  function controllerBits() {
    let pads = [];
    try {
      pads = navigator.getGamepads?.() ?? [];
    } catch {
      // Blocked by the page's permissions; the keyboard still works.
    }
    const pad = fallbackPad();
    const selected = selectPad(pad ? [...pads, pad] : pads);
    return filterPadBits(gamepadBits(selected, game), selected[0], game);
  }

  // The combined mask both input routes post: the held keys, the pad bits cached
  // from the last refresh, and the console bits the page is holding. The key
  // handler and the refresh share it, so the two routes cannot diverge (D-01).
  const inputMask = () => keyboardBits(keys, game) | lastPadBits
    | (game === "a78" ? pendingButtons : 0);
  // The sink flag both routes carry: only a running worklet node wants audio.
  const sinkReady = () => Boolean(audio?.node && audio.context.state === "running");

  // Presents the latest completed frame: clears the dirty flag, runs the layout
  // guard on the first frame or a box change, paints, and records that a paint
  // has happened since the current rAF. One path does the guard, the paint and
  // the flag, so the rAF loop and the arrival paint cannot paint twice in one
  // display frame (D-08, amended).
  function presentLatest() {
    pictureDirty = false;
    // The layout guard's `arrange` already paints; painting again would run two
    // full passes in one display frame (IN-01). The invariant stays one paint.
    let painted = false;
    if (!picture.table || canvas.parentElement !== watched) {
      watchSize();
      painted = arrange();
    }
    if (!painted) paint();
    paintSpent = true;
    onFrame?.();
  }

  // The display is a consumer: it samples input, posts it, and presents the
  // latest completed frame. It never requests frames and never sends a display
  // timestamp (D-19). The worker owns production on its own clock. A completed
  // frame is also painted on arrival by handleEvent when no paint has happened
  // since the last rAF (D-08, amended); this loop coalesces a second frame in the
  // same display frame and repeats the previous picture when none completed.
  function postInput(buttons, reset) {
    host?.input({ buttons, audio: sinkReady(), reset, ...(fastForward ? { fastForward } : {}) });
  }

  function setFastForward(value) {
    if (state !== "playing" || destroyed || fastForward === value) return;
    fastForward = value;
    postInput(inputMask());
  }

  function frame() {
    frameRequest = 0;
    // A new rAF starts a new display frame: a paint is allowed again.
    paintSpent = false;
    if (state !== "playing") return;
    // Controllers are polled once for each refresh; an immediate post reuses
    // these cached bits instead of polling (D-01, §16).
    lastPadBits = controllerBits();
    // The 7800 Reset is a one-shot flag; the worker spends its six-frame hold
    // per advance (D-17). Only this route spends it.
    const reset = game === "a78" && resetRequested ? true : undefined;
    resetRequested = false;
    postInput(inputMask(), reset);
    // A stopped event ran fail() inside the input; do not draw or reschedule.
    if (state !== "playing") return;
    // Present the latest completed frame; with none completed the canvas keeps
    // the previous picture, and with several only the latest is shown (D-07).
    if (pictureDirty) presentLatest();
    realign();
    frameRequest = requestAnimationFrame(frame);
  }

  function start() {
    stopLoop();
    wake();
    // Requested first: onState may throw, or stop the loop by calling back in.
    frameRequest = requestAnimationFrame(frame);
    setState("playing");
    scheduleSave();
  }

  // Stops frames and sound. Play restarts from the time it is resumed.
  function halt(next) {
    keys.clear();
    // Keep the two physical difficulty switches; clear only the momentary
    // console bits so a resumed game matches the page's A/B toggles.
    pendingButtons &= DIFFICULTY_MASK;
    // The cached pad bits release with the key set, and the Reset one-shot is
    // input state too: neither may survive into a resumed game (D-06).
    lastPadBits = 0;
    resetRequested = false;
    // Release the worker's held state before the stop. The zero mask carries
    // only the console bits, and both messages cross the same ordered channel,
    // so the worker handles the input first (D-06). Only a playing game posts:
    // a halt from a load or an already-stopped game must not restart production
    // on the worker (N9).
    if (state === "playing") {
      host?.input({ buttons: game === "a78" ? pendingButtons : 0, audio: sinkReady() });
    }
    stopLoop();
    clearTimeout(saveTimer);
    saveTimer = null;
    flush();
    // The copy happens synchronously here, while the core is still alive.
    void flushSave();
    audio?.context.suspend().catch(() => {});
    setState(next);
  }

  // Leaving suspends a running game; coming back resumes only what leaving
  // stopped, so a game the player paused stays paused.
  function presence() {
    if (away()) {
      if (state === "playing") halt("suspended");
    } else {
      if (saveState === "busy") void retrySaveLock();
      if (state === "suspended") start();
    }
  }
  const onBlur = () => { keys.clear(); blurred = true; presence(); };
  const onFocus = () => { blurred = false; presence(); };
  const onPageHide = () => { void flushSave({ final: true }); }; // best effort, never the only save
  // The device list is optional (some hosts and the fake page omit it): resolve
  // it once at construction, and a device change only runs the guarded recovery.
  let mediaDevices = null;
  // The listener itself is guarded too: a throw from the recovery must not
  // cross the page's device-change event (T-23-05, IN-05).
  const onDeviceChange = () => {
    try {
      audioPathChanged();
    } catch {
      // Nothing to recover; the next context change retries.
    }
  };
  // Keys are read from the canvas only, so the page keeps the rest; Tab is not
  // mapped, so it still leaves the canvas.
  const mapped = code => Object.values(SYSTEMS).some(system => code in system.keys);
  // The mask is only meaningful once a game is playing; a key held during a load
  // is still tracked, but it cannot post or start production (N9).
  const posting = () => state === "playing" && game !== null;
  function onKeyDown(event) {
    if (event.ctrlKey || event.altKey || event.metaKey || !mapped(event.code)) return;
    event.preventDefault();
    // The combined mask before the key is added: a repeat (`keys.add` is
    // idempotent) or a second key aliasing one core bit leaves it unchanged and
    // posts nothing (N2). No explicit `event.repeat` return: it would also skip
    // preventDefault and let the browser act on a mapped key.
    const live = posting();
    const before = live ? inputMask() : 0;
    keys.add(event.code);
    if (!live) return;
    const after = inputMask();
    if (after !== before) {
      // The event-driven route: no reset (the refresh spends the one-shot), no
      // display timestamp, and no pad poll (D-01).
      postInput(after);
    }
  }
  function onKeyUp(event) {
    // Honoured whatever modifier is down now, or the key would stick. A release
    // of a key the page is not holding cannot change the mask, so it posts
    // nothing.
    if (!keys.has(event.code)) return;
    const live = posting();
    const before = live ? inputMask() : 0;
    keys.delete(event.code);
    event.preventDefault();
    if (!live) return;
    const after = inputMask();
    if (after !== before) postInput(after);
  }
  // A canvas blur releases the main-thread key set and the cached pad bits, then
  // posts the console mask immediately; the game keeps playing, so only the
  // window-level paths halt (D-06). The mask carries the two 7800 difficulty
  // switches instead of a bare zero, so the physical switches do not glitch for
  // one refresh (a recorded deviation from D-06's literal zero).
  const releaseKeys = () => {
    keys.clear();
    lastPadBits = 0;
    if (!posting()) return;
    postInput(game === "a78" ? pendingButtons & DIFFICULTY_MASK : 0);
  };
  if (!canvas.hasAttribute("tabindex")) canvas.setAttribute("tabindex", "0");
  canvas.addEventListener("keydown", onKeyDown);
  canvas.addEventListener("keyup", onKeyUp);
  canvas.addEventListener("blur", releaseKeys);
  window.addEventListener("blur", onBlur);
  window.addEventListener("focus", onFocus);
  window.addEventListener("pagehide", onPageHide);
  document.addEventListener("visibilitychange", presence);
  // A device change is detected only when the optional API is present; every
  // access and the registration itself are guarded (D-08, T-23-05).
  try { mediaDevices = globalThis.navigator?.mediaDevices ?? null; } catch { mediaDevices = null; }
  if (typeof mediaDevices?.addEventListener === "function") {
    try {
      mediaDevices.addEventListener("devicechange", onDeviceChange);
    } catch {
      mediaDevices = null;
    }
  }

  // ---- Saves -------------------------------------------------------------

  function setSave(patch) {
    if ("saveState" in patch) saveState = patch.saveState;
    if ("saveStatus" in patch) saveStatus = patch.saveStatus;
    if ("saveNotice" in patch) saveNotice = patch.saveNotice;
    if (destroyed) return;
    try {
      emit();
    } catch {
      // A host's onState must not break a background save update.
    }
  }

  // The all-null shape keeps emit() unchanged before any load; the host's load
  // reply fills the bridge facts, and a stopped or closed host clears them.
  const EMPTY_PROVENANCE = {
    coreId: null,
    coreVersion: null,
    buildId: null,
    profileId: null,
    configurationId: null,
    apiRevision: null,
    behaviourRevision: null,
  };

  // Recorded with every save; never compared as a compatibility gate (D-03).
  function provenance() {
    return { ...(cachedProvenance ?? EMPTY_PROVENANCE), moduleVersion: MODULE_VERSION };
  }

  // Only when no store was injected. A failure surfaces as unavailable and
  // never blocks playback.
  function storeInstance() {
    if (saveStore) return saveStore;
    defaultStore ??= saveRules.createIndexedDbStore({ indexedDB: globalThis.indexedDB, namespace: saveNamespace });
    return defaultStore;
  }

  function releaseSaveLock() {
    if (!save?.lock) return;
    try {
      save.lock.release?.();
    } catch {
      // The browser may already have freed it.
    }
    save.lock = null;
  }

  // Gives up the lock and marks the session read-only. The write closure keeps
  // its own bytes, so a final flush can finish after this.
  function finishSaveSession() {
    if (!save) return;
    releaseSaveLock();
    save.disabled = true;
    save = null;
  }

  function scheduleSave() {
    clearTimeout(saveTimer);
    saveTimer = null;
    if (destroyed || state !== "playing" || !save || save.disabled) return;
    // Copying a Neo Geo Pocket Color save powers off a copy of the console,
    // which takes long when the game cannot be powered off, and the game waits
    // for it. Space the copies out in proportion to what the last one cost.
    const delay = save.onChangeOnly
      ? Math.max(saveIntervalMs, Math.min(30000, (save.copyMs ?? 0) * 30))
      : saveIntervalMs;
    saveTimer = setTimeout(() => {
      saveTimer = null;
      if (destroyed || state !== "playing") return;
      Promise.resolve(flushSave()).catch(() => {}).finally(scheduleSave);
    }, delay);
  }

  function handleWriteError(session, error) {
    if (session !== save) return;
    if (error?.code === "conflict") {
      session.disabled = true;
      session.conflict = true;
      setSave({ saveStatus: "error", saveState: "conflict", saveNotice: SAVE_MESSAGES.conflict });
      return;
    }
    if (error?.code === "unavailable") {
      session.disabled = true;
      setSave({ saveStatus: "error", saveState: "unavailable", saveNotice: SAVE_MESSAGES.unavailable });
      return;
    }
    if (error?.code === "uncertain") {
      // The commit may or may not have landed; do not keep writing over an
      // unknown row (IN-03).
      session.disabled = true;
      setSave({
        saveStatus: "error",
        saveNotice: "Couldn't confirm the save. Reload to check the stored save.",
      });
      return;
    }
    setSave({ saveStatus: "error", saveNotice: "Couldn't save. The stored save is unchanged." });
  }

  function writeSave(copied, target = save) {
    const session = target;
    const task = (async () => {
      setSave({ saveStatus: "saving" });
      let record;
      try {
        record = await saveRules.createSaveRecord({
          key: session.key,
          payload: copied.bytes,
          saveFormat: session.saveFormat ?? copied.identity,
          extentBytes: copied.extent,
          provenance: provenance(),
          committedAt: new Date().toISOString(),
        });
        if (session.record) saveRules.commitRecord(session.record, record);
        await session.store.write(session.key, record, session.revision);
      } catch (error) {
        handleWriteError(session, error);
        return { ok: false, code: error?.code ?? "error" };
      }
      session.record = record;
      session.revision = record.revision;
      session.saveFormat = record.saveFormat;
      session.baselineBytes = Uint8Array.from(copied.bytes);
      session.baselineGeneration = copied.generation;
      await rememberConsole(session, copied.bytes);
      if (!destroyed && !session.disabled) {
        setSave({ saveStatus: "saved", saveNotice: null });
      }
      return { ok: true };
    })();
    session.write = task;
    task.finally(() => {
      if (session.write === task) session.write = null;
      const queued = session.pending;
      session.pending = null;
      if (queued && !destroyed && !session.disabled) {
        // A second flush while this write was in flight queues a copy. If the
        // queued bytes are identical to what was just written, writing them
        // again would add a duplicate revision and history entry for bytes the
        // store already holds (D-03, N1).
        if (session.baselineBytes instanceof Uint8Array &&
            saveRules.bytesEqual(queued.bytes, session.baselineBytes)) {
          session.baselineGeneration = queued.generation;
        } else {
          void writeSave(queued, session);
        }
      }
    });
    return task;
  }

  // The documented fallback when an exact copy cannot be trusted or does not
  // reply in time: the main-thread mirror, at most one completed production
  // tick stale (D-05). Returns null when the session has no mirror yet.
  function mirrorCopy(session) {
    if (!session?.mirror) return null;
    return {
      status: 0,
      bytes: session.mirror.bytes.slice(),
      extent: session.mirror.extent,
      identity: session.mirror.identity,
      generation: session.mirror.generation,
    };
  }

  // The newest console state of this BIOS, for cartridges that have no save yet.
  // It is a convenience: failing to keep it never affects the game's own save.
  async function rememberConsole(session, bytes) {
    const state = session.consoleKey && saveRules.ngpcConsole(bytes);
    if (!state) return;
    try {
      const previous = await session.store.read(session.consoleKey);
      const record = await saveRules.createSaveRecord({
        key: session.consoleKey,
        payload: state,
        saveFormat: saveRules.NGPC_CONSOLE_FORMAT,
        extentBytes: state.length,
        provenance: provenance(),
        committedAt: new Date().toISOString(),
      });
      await session.store.write(session.consoleKey, record, previous?.revision ?? null);
    } catch { /* The next save tries again. */ }
  }

  async function consoleSeed(session, cartridge) {
    try {
      const record = await session.store.read(session.consoleKey);
      if (record?.saveFormat !== saveRules.NGPC_CONSOLE_FORMAT || !(record.payload instanceof Uint8Array)
          || await saveRules.sha256Hex(record.payload) !== record.payloadDigest) {
        return null;
      }
      return saveRules.ngpcSeed(record.payload, cartridge);
    } catch {
      return null;
    }
  }

  // Awaits the exact copy, updates the mirror, then commits only when the bytes
  // changed. A write in flight coalesces the newer copy instead of stacking a
  // second write (D-17).
  //
  // A Neo Geo Pocket Color save carries the console clock, which ticks without
  // the player doing anything, and is the size of the whole cartridge. The
  // core's media generation moves only for real changes, so routine writes
  // follow it; `final` (leaving the game) writes the latest bytes, clock
  // included.
  async function flushSave({ final = false } = {}) {
    const session = save;
    if (!session || !session.key || session.disabled || !host) return { skipped: true };
    let copied;
    if (loadPending > 0) {
      // A load is in flight and the worker may already hold its new core: an
      // exact copy would read that core into this session's key (CR-01). Commit
      // the documented at-most-one-tick-stale mirror instead.
      copied = mirrorCopy(session);
    } else {
      const started = performance.now();
      try {
        copied = await host.copyMedia({ mode: "exact" });
      } catch {
        return { skipped: true };
      }
      session.copyMs = performance.now() - started;
    }
    // destroy() or a newer load may have run during the copy. Never write into
    // a session that is no longer live: the final write belongs to destroy, and
    // a superseded session must not touch the new one's mirror (WR-03).
    if (destroyed || !session || save !== session || session.disabled) return { skipped: true };
    if (!copied || copied.status !== 0) return { skipped: true };
    // The mirror moves before the comparison so exportSave() sees the exact copy.
    session.mirror = {
      bytes: copied.bytes,
      extent: copied.extent,
      identity: copied.identity,
      generation: copied.generation,
    };
    // Only the copy says whether the generation moved: the module reports the
    // one its last copy saw.
    if (!final && session.onChangeOnly && copied.generation === session.baselineGeneration) {
      return { skipped: true };
    }
    if (session.write) {
      session.pending = copied;
      return session.write;
    }
    if (session.baselineBytes instanceof Uint8Array &&
        saveRules.bytesEqual(copied.bytes, session.baselineBytes)) {
      session.baselineGeneration = copied.generation;
      return { skipped: true };
    }
    return writeSave(copied, session);
  }

  // Used when leaving a game: lets a coalesced copy land before the lock goes.
  async function drainSave() {
    await flushSave({ final: true }).catch(() => {});
    while (save && save.write) await save.write.catch(() => {});
    return saveStatus !== "error";
  }

  // The restore decision sits between a successful load and the first advance.
  // It uses the load reply's media snapshot instead of a second copy round trip;
  // only a reply without one falls back to an exact copy (D-17).
  async function decideSave({ contentSha256, system, mine, media, content }) {
    // The load that owns this decision. A newer load bumps `generation`, so a
    // superseded load must not install a session or touch shared save state.
    const current = () => !destroyed && mine === generation;
    if (!current()) return null;
    let copied = media;
    if (!copied || typeof copied.status !== "number") {
      try {
        copied = await host.copyMedia({ mode: "exact" });
      } catch {
        copied = { ok: false, status: 1 };
      }
    }
    if (!current()) return null;
    if (copied.status === LF_UNSUPPORTED) {
      saveState = "none";
      saveStatus = "idle";
      saveNotice = null;
      return null;
    }
    if (copied.status !== 0) {
      saveState = "unavailable";
      saveStatus = "error";
      saveNotice = copied.status === LF_BUFFER_TOO_SMALL
        ? SAVE_MESSAGES.unavailable
        : SAVE_MESSAGES.unavailable;
      return null;
    }
    let store;
    try {
      store = storeInstance();
    } catch {
      saveState = "unavailable";
      saveStatus = "error";
      saveNotice = SAVE_MESSAGES.unavailable;
      return null;
    }
    const key = saveRules.saveKey(saveNamespace, contentSha256);
    const lockName = saveRules.saveLockName(key);
    const ngpc = system === "ngpc" && content?.length > NGPC_CART_AT;
    const consoleKey = ngpc ? saveRules.consoleKey(saveNamespace,
      await saveRules.sha256Hex(content.subarray(NGPC_BIOS_AT, NGPC_CART_AT))) : null;
    if (!current()) return null;
    const session = {
      key, lockName, contentSha256, store, lock: null,
      consoleKey,
      onChangeOnly: ngpc,
      saveFormat: copied.identity,
      extent: copied.extent,
      record: null,
      revision: null,
      baselineBytes: Uint8Array.from(copied.bytes),
      baselineGeneration: copied.generation,
      // The synchronous export reads this; the media event, the flush and a
      // successful import keep it current. It is at most one completed
      // production tick stale while production runs (up to four advances in a
      // catch-up), and current while production is stopped, because a stopped
      // pacer advances no core and produces no new media bytes (D-02).
      mirror: {
        bytes: copied.bytes,
        extent: copied.extent,
        identity: copied.identity,
        generation: copied.generation,
      },
      legacy: false,
      disabled: false,
      conflict: false,
      write: null,
      pending: null,
      advances: 0,
    };
    // Take the lock before installing the session so a superseded load cannot
    // leave a half-built session that autosave or flushSave could pick up.
    let held = null;
    try {
      held = await (saveLock ?? saveRules.holdSaveLock)(lockName);
    } catch {
      held = { unavailable: true };
    }
    if (!current()) {
      // Abandoned while waiting: give the lock back and leave the active
      // session alone.
      try { held?.release?.(); } catch { /* The browser may already have freed it. */ }
      return null;
    }
    save = session;
    // A session that loses its turn after taking the lock releases it and stops
    // reporting state for a load that is no longer active.
    const abandon = () => {
      if (save === session) save = null;
      try { session.lock?.release?.(); } catch { /* The browser may already have freed it. */ }
      session.lock = null;
      return null;
    };
    if (held?.unavailable) {
      session.disabled = true;
      saveState = "unavailable";
      saveStatus = "error";
      saveNotice = SAVE_MESSAGES.unavailable;
      return session;
    }
    if (!held) {
      session.disabled = true;
      saveState = "busy";
      saveStatus = "idle";
      saveNotice = SAVE_MESSAGES.busy;
      return session;
    }
    session.lock = held;

    let stored = null;
    try {
      stored = await store.read(key);
    } catch {
      if (!current()) return abandon();
      session.disabled = true;
      saveState = "unavailable";
      saveStatus = "error";
      saveNotice = SAVE_MESSAGES.unavailable;
      return session;
    }
    if (!current()) return abandon();

    if (stored) {
      session.record = stored;
      let check;
      try {
        check = await saveRules.validateRecord(stored, key, {
          liveExtentBytes: copied.extent,
          acceptedFormats: saveRules.ACCEPTED_FORMATS[system],
        });
      } catch {
        check = { ok: false, reason: "digest" };
      }
      if (!current()) return abandon();
      if (!check.ok) {
        session.disabled = true;
        saveState = "refused";
        saveStatus = "idle";
        saveNotice = SAVE_MESSAGES.refused;
        return session;
      }
      let imported;
      try {
        const elapsed = Math.floor((Date.now() - Date.parse(stored.committedAt)) / 1000);
        const rtcSeconds = copied.identity.endsWith("-rtc-v1") && elapsed > 0
          ? Math.min(elapsed, 0xffffffff) : undefined;
        imported = await host.importMedia(stored.payload, rtcSeconds);
      } catch {
        imported = { ok: false, status: 1 };
      }
      if (imported.status !== 0) {
        session.disabled = true;
        saveState = "refused";
        saveStatus = "idle";
        saveNotice = SAVE_MESSAGES.refused;
        return session;
      }
      session.revision = stored.revision;
      session.saveFormat = stored.saveFormat;
      session.baselineBytes = Uint8Array.from(stored.payload);
      session.baselineGeneration = imported.generation;
      session.mirror = {
        bytes: Uint8Array.from(stored.payload),
        extent: session.extent,
        identity: session.saveFormat,
        generation: imported.generation,
      };
      saveState = "restored";
      saveStatus = "idle";
      saveNotice = null;
      return session;
    }

    // A Neo Geo Pocket Color cartridge with no save starts from the console as it
    // was last saved under this BIOS, so the firmware does not ask for first-time
    // setup again. An existing save is never touched; a refused seed changes
    // nothing and the game starts fresh.
    if (consoleKey) {
      const seed = await consoleSeed(session, content.subarray(NGPC_CART_AT));
      if (!current()) return abandon();
      if (seed && seed.length === session.extent) {
        let imported;
        try {
          imported = await host.importMedia(seed);
        } catch {
          imported = { ok: false, status: 1 };
        }
        if (!current()) return abandon();
        if (imported.status === 0) {
          session.baselineBytes = seed;
          session.baselineGeneration = imported.generation;
          session.mirror = {
            bytes: Uint8Array.from(seed),
            extent: session.extent,
            identity: session.saveFormat,
            generation: imported.generation,
          };
        }
      }
    }

    // D-05: the 7800 alone can have an old row; the refusals above are final.
    if (system === "a78") {
      let candidate = null;
      try {
        candidate = await saveRules.readLegacyRecord({ indexedDB: legacyIndexedDB, contentSha256 });
      } catch {
        candidate = null;
      }
      if (!current()) return abandon();
      if (candidate && candidate.extentBytes === copied.extent) {
        let imported;
        try {
          imported = await host.importMedia(candidate.payload);
        } catch {
          imported = { ok: false, status: 1 };
        }
        if (imported.status === 0) {
          session.legacy = true;
          session.saveFormat = candidate.saveFormat;
          session.baselineBytes = Uint8Array.from(candidate.payload);
          session.baselineGeneration = imported.generation;
          session.mirror = {
            bytes: Uint8Array.from(candidate.payload),
            extent: session.extent,
            identity: session.saveFormat,
            generation: imported.generation,
          };
          saveState = "fresh"; // a new record is written only at the next commit
          saveStatus = "idle";
          saveNotice = null;
          return session;
        }
      }
    }

    saveState = "fresh";
    saveStatus = "idle";
    saveNotice = null;
    return session;
  }

  // A second tab may become the writer after the first closes.
  async function retrySaveLock() {
    if (destroyed || !save || save.lock || saveState !== "busy") return;
    let held = null;
    try {
      held = await (saveLock ?? saveRules.holdSaveLock)(save.lockName);
    } catch {
      held = { unavailable: true };
    }
    if (destroyed) return;
    if (held?.unavailable) {
      save.disabled = true;
      setSave({ saveStatus: "error", saveState: "unavailable", saveNotice: SAVE_MESSAGES.unavailable });
      return;
    }
    if (!held) return;
    save.lock = held;
    let stored = null;
    try {
      stored = await save.store.read(save.key);
    } catch {
      save.disabled = true;
      setSave({ saveStatus: "error", saveState: "unavailable", saveNotice: SAVE_MESSAGES.unavailable });
      return;
    }
    if (!stored) {
      save.disabled = false;
      save.revision = null;
      // The page has no copy for "fresh", so the notice is how the player
      // learns the hand-off enabled saving (WR-07).
      setSave({ saveState: "fresh", saveStatus: "idle", saveNotice: "Saving is on again." });
      // The session became writable after start()'s scheduleSave() saw it
      // disabled, so arm the autosave timer here (CR-01).
      scheduleSave();
      return;
    }
    let check;
    try {
      check = await saveRules.validateRecord(stored, save.key, {
        liveExtentBytes: save.extent,
        acceptedFormats: saveRules.ACCEPTED_FORMATS[game],
      });
    } catch {
      check = { ok: false };
    }
    // A different committed payload cannot be applied after play has started;
    // refuse rather than overwrite it (D-07, D-15).
    if (!check.ok || !saveRules.bytesEqual(stored.payload, save.baselineBytes)) {
      save.record = stored;
      save.disabled = true;
      setSave({ saveState: "refused", saveStatus: "idle", saveNotice: SAVE_MESSAGES.refused });
      return;
    }
    save.record = stored;
    save.revision = stored.revision;
    save.disabled = false;
    setSave({ saveState: "restored", saveStatus: "idle", saveNotice: null });
    // See the fresh branch: start() ran while this session was still busy.
    scheduleSave();
  }

  // Writes a new current copy (import or restore), backing up the old one into
  // history, then applies it by the legal path: import now, or reload first.
  async function replaceCurrent(bytes, meta) {
    const session = save;
    if (!session || !session.store) throw playerError("refused");
    const record = await saveRules.createSaveRecord({
      key: session.key,
      payload: bytes,
      saveFormat: meta.saveFormat ?? session.saveFormat,
      extentBytes: meta.extentBytes ?? session.extent,
      provenance: provenance(),
      committedAt: new Date().toISOString(),
    });
    if (session.record) saveRules.commitRecord(session.record, record);
    try {
      await session.store.write(session.key, record, session.revision);
    } catch (error) {
      handleWriteError(session, error);
      throw playerError(error?.code ?? "error");
    }
    session.record = record;
    session.revision = record.revision;
    session.baselineBytes = Uint8Array.from(bytes);

    if (session.advances === 0) {
      let imported;
      try {
        imported = await host.importMedia(bytes);
      } catch {
        imported = { ok: false, status: 1 };
      }
      if (imported.status !== 0) {
        setSave({ saveStatus: "error", saveNotice: "Couldn't apply the save to the game." });
      } else {
        session.baselineBytes = Uint8Array.from(bytes);
        session.baselineGeneration = imported.generation;
        session.mirror = {
          bytes: Uint8Array.from(bytes),
          extent: session.extent,
          identity: session.saveFormat,
          generation: imported.generation,
        };
        setSave({ saveStatus: "saved", saveState: "restored", saveNotice: null });
      }
      return { applied: true };
    }
    // D-15: no in-place swap after play. Release the lock, then reload the same
    // content; the new instance imports before its first advance.
    if (!(loadedBytes instanceof Uint8Array)) throw playerError("refused", "no content to reload");
    finishSaveSession();
    await load(loadedBytes, {
      system: loadedSystem,
      headerless: loadedHeaderless,
      region: loadedRegionChoice,
      saveKey: loadedSaveKey,
    });
    return { applied: true };
  }

  // Synchronous: reads the main-thread mirror the media event keeps current. The
  // mirror is at most one completed production tick stale while production runs
  // (up to four advances in a catch-up), and current while production is stopped,
  // because a stopped pacer advances no core and produces no new media bytes
  // (D-02). The returned bytes are a copy, so a caller cannot corrupt a later
  // export.
  function exportSave() {
    if (destroyed || !save || !save.key || save.disabled || !host) {
      return { ok: false, reason: "disabled" };
    }
    const mirror = save.mirror;
    if (!mirror) return { ok: false, reason: "media" };
    return { ok: true, bytes: mirror.bytes.slice(), extent: mirror.extent, identity: mirror.identity };
  }

  function inspectImport(bytes) {
    if (!save || !save.key || save.disabled) return { ok: false, reason: "refused" };
    return saveRules.inspectImportBytes(bytes, {
      liveExtentBytes: save.extent,
      currentPayload: save.record?.payload ?? null,
    });
  }

  // The size a chosen .sav must have, so the page can refuse a wrong one
  // before reading it into memory.
  function importExtent() {
    return save?.extent ?? 0;
  }

  // Save states are explicit and stateless in the player: it captures the live
  // machine and restores a caller-supplied snapshot. The page owns storage and
  // identity. A refused restore leaves the active machine untouched (the host
  // enforces that), so this never tears the game down on a bad state.
  async function captureState({ withFrame = false } = {}) {
    if (destroyed || !host || !game) return { ok: false, code: "refused" };
    try {
      const result = await host.captureSnapshot();
      if (withFrame && result.ok && picture) result.frame = picture.frame.slice();
      return result;
    } catch {
      return { ok: false, code: "failed" };
    }
  }

  // Preview a checkpoint without advancing the core or changing its live frame.
  function previewFrame(frame) {
    if (state === "paused" && picture && (!frame || frame.byteLength === picture.frame.byteLength)) {
      paint(frame);
    }
  }

  async function restoreState(bytes, { frame } = {}) {
    if (destroyed || !host || !game) return { ok: false, code: "refused" };
    try {
      const target = picture;
      const result = await host.restoreSnapshot(bytes);
      // A frame sent just before pause may still be queued. Never present that
      // abandoned future when the display loop starts again.
      if (result.ok && frame && target === picture && frame.byteLength === picture.frame.byteLength) {
        picture.frame.set(frame);
        pictureDirty = false;
        paint();
      }
      return result;
    } catch {
      return { ok: false, code: "failed" };
    }
  }

  async function applyImport(bytes) {
    if (destroyed || !save || !save.key) throw playerError("refused");
    if (save.disabled) throw playerError("refused", saveState);
    const check = inspectImport(bytes);
    if (!check.ok) throw playerError("refused", check.reason);
    if (check.unchanged) return { applied: false, unchanged: true };
    return replaceCurrent(Uint8Array.from(bytes), {
      saveFormat: save.saveFormat,
      extentBytes: save.extent,
    });
  }

  function listHistory() {
    if (!save?.record) return [];
    return saveRules.historyOf(save.record).map(({ revision, committedAt, extentBytes }) => ({
      revision, committedAt, extentBytes,
    }));
  }

  async function restore(revision) {
    if (destroyed || !save || !save.key || save.disabled) throw playerError("refused", saveState);
    const entry = saveRules.historyPayload(save.record, revision);
    if (!entry) throw playerError("refused", "unknown revision");
    return replaceCurrent(entry.payload, {
      saveFormat: entry.saveFormat,
      extentBytes: entry.extentBytes,
    });
  }

  // Explicit only. A refused row is removed only by this player action.
  async function deleteSave() {
    if (!save || !save.key || !save.store) throw playerError("refused");
    let record = save.record;
    if (!record) {
      try {
        record = await save.store.read(save.key);
      } catch {
        throw playerError("unavailable");
      }
    }
    if (!record) return { deleted: false };
    const result = await save.store.delete(save.key, record.revision);
    save.record = null;
    save.revision = null;
    save.disabled = true;
    // A terminal state of its own: a later emit must not re-render "Saved"
    // or re-enable export, import and delete (WR-01).
    setSave({ saveState: "deleted", saveStatus: "idle", saveNotice: null });
    return result;
  }

  // Loads a cartridge. The options select the runtime profile and
  // configuration: `region` is "auto", "ntsc" or "pal"; `saveKey` attaches a
  // SaveKey the header did not declare; `system` and `headerless` are used by
  // a reload of retained bytes, where the file extension is no longer known.
  async function load(source, {
    region: regionChoice,
    saveKey: saveKeyOption,
    system: forcedSystem,
    headerless: forcedHeaderless,
    startPaused = false,
  } = {}) {
    if (destroyed) return;
    const mine = ++generation;
    newestLoad = mine;
    currentCartridge = undefined;
    const current = () => !destroyed && mine === generation;
    // Whether this load installed a save session. A host callback that throws
    // from the success tail must not disable it (WR-03).
    let installed = false;
    // Finish the previous game while its core is still alive. The write runs
    // while the rest of the load proceeds, and is awaited before the next
    // session takes the save lock.
    const finishing = drainSave();
    try {
      stopLoop();
      game = null;
      resetRequested = false;
      pendingButtons &= DIFFICULTY_MASK;
      region = null;
      regionSource = null;
      saveDevice = null;
      saveKeyState = null;
      highScore = null;
      geometry = null;
      // A failed load must not report the previous game's provenance (IN-04).
      cachedProvenance = null;
      // Synchronous and throwing, never async: an async reject would turn every
      // call site into an un-awaited rejected promise and let execution continue.
      // Only the visible state change is guarded, so a superseded load still
      // rejects its own caller but cannot overwrite the newer load's state. Every
      // non-superseded failure has current() true, so its error state is set
      // exactly as before (D-04).
      let cartridge;
      const reject = (code, detail) => {
        if (current()) {
          // A failed load has no save verdict: the previous game's must not
          // ride on the emitted error state (IN-03). The session itself is
          // finished by the catch once the old game's drain has landed.
          saveState = null;
          saveStatus = "idle";
          saveNotice = null;
          setState("error", { code, detail, cartridge });
        }
        throw playerError(code, detail);
      };
      const raw = source instanceof Uint8Array;
      if (!raw && typeof source?.arrayBuffer !== "function") reject("failed", "unreadable");
      // A blur the browser never paired with a focus must not hold this game.
      if (document.hasFocus()) blurred = false;
      const output = hosted ? null : openAudio();
      flush();
      setState("loading");
      // The save rules are a manifest-addressed module in a release folder and a
      // fixed sibling in development; import once before any save use.
      if (!saveRules) {
        try {
          saveRules = await import(new URL(files?.saveRules ?? "saves.mjs", base).href);
        } catch {
          if (current()) reject("failed", "startup");
          return;
        }
      }
      const size = raw ? source.byteLength : source.size;
      const extension = raw ? null : String(source.name ?? "").split(".").pop().toLowerCase();
      const key = extension === "gen" ? "md"
        : extension === "ngc" || extension === "ngp" ? "ngpc"
        : extension === "gnmv" ? "neogeo" : extension;
      if (!raw && !Object.hasOwn(SYSTEMS, key)) reject("failed", "unreadable");
      // A named file's system is known before its bytes are read, so refuse an
      // oversized one without reading it.
      if (!raw && size > SYSTEMS[key].maxBytes) {
        reject("unsupported", key === "neogeo" ? NEOGEO_REFUSAL : "the file is too large");
      }

      let bytes;
      try {
        bytes = raw ? source.slice() : new Uint8Array(await source.arrayBuffer());
      } catch {
        if (current()) reject("failed", "unreadable");
        return;
      }
      // A file names its system; bare bytes are matched by magic. A headerless
      // image has no magic, so a reload names its system instead.
      const name = key ?? forcedSystem
        ?? Object.keys(SYSTEMS).find(entry => hasMagic(bytes, SYSTEMS[entry]));
      const table = name ? SYSTEMS[name] : null;
      if (!current()) return;
      if (!table) reject("failed", "unreadable");
      // A Neo Geo Pocket Color cartridge boots as one package with the user's
      // Color BIOS. The package is what gets retained, so a reload passes it
      // through unwrapped and saves belong to that exact BIOS and cartridge.
      if (name === "ngpc") {
        if (files && !files.ngpc) {
          reject("unsupported", "the Neo Geo Pocket Color core is not installed");
        }
        if (!hasMagic(bytes, table)) {
          if (typeof globalThis.lfNgpcPackage !== "function") {
            reject("unsupported", NGPC_REFUSALS["no-shell"]);
          }
          let packed;
          try {
            packed = await globalThis.lfNgpcPackage(bytes);
          } catch {
            if (current()) reject("failed", "unreadable");
            return;
          }
          if (!current()) return;
          if (!packed?.ok) {
            reject("unsupported", NGPC_REFUSALS[packed?.reason] ?? NGPC_REFUSALS["no-bios"]);
          }
          bytes = packed.bytes;
        }
      }
      if (name === "neogeo") {
        if (files && !files.neogeo) reject("unsupported", "the Neo Geo core is not installed");
        const known = await isNeoGeoBundle(bytes, saveRules.sha256Hex);
        if (!current()) return;
        if (!known) reject("unsupported", NEOGEO_REFUSAL);
      }
      // The module answers a wrong card size as a limit, so name the sizes here.
      if (name === "pce" && size <= table.maxBytes && !PCE_CARD_KIB.includes(size / 1024)) {
        reject("unsupported", "its size must be 128, 256, 384, 512, 768 or 1024 KiB");
      }
      const headerless = Boolean(forcedHeaderless ?? table.headerless);
      if (!headerless && table.magic && !hasMagic(bytes, table)) reject("failed", "unreadable");
      // Each system caps content at its own core limit.
      if (size > table.maxBytes) reject("unsupported", "the file is too large");
      // A .bin and a .a78 are both the 7800 to the rest of the module.
      const systemName = name === "bin" ? "a78" : name === "gb" && bytes[0x143] === 0xc0 ? "gbc" : name;
      const system = SYSTEMS[systemName];
      cartridge = { system: systemName, size };
      currentCartridge = cartridge;
      if ((systemName === "gb" || systemName === "gbc") && bytes.length >= 0x150) {
        const hex = offset => "0x" + bytes[offset].toString(16).padStart(2, "0").toUpperCase();
        cartridge.header = "CGB " + hex(0x143) + " · Type " + hex(0x147) +
          " · ROM " + hex(0x148) + " · RAM " + hex(0x149);
      }

      // Header facts. Only a .a78 with its magic has a header: byte 57 is the TV
      // byte and byte 58 the save byte. A headerless .bin never reads them.
      const header = !headerless && name === "a78";
      const palHeader = header && (bytes[57] & 1) !== 0;
      const hscDeclared = header && (bytes[58] & 0x05) !== 0;
      const saveKeyDeclared = header && (bytes[58] & 0x02) !== 0;

      let regionName;
      let regionFrom;
      if (systemName === "nes" && !hosted) {
        regionName = nesRegion(bytes, source.name, regionChoice);
        regionFrom = null;
      } else if (systemName !== "a78") {
        regionName = "ntsc";
        regionFrom = null;
      } else if (regionChoice === "ntsc" || regionChoice === "pal") {
        regionName = regionChoice;
        // A headerless image had no header to read, so the choice was a prompt.
        regionFrom = headerless ? "prompt" : "selected";
      } else if (headerless) {
        // Loading under the wrong region runs at the wrong speed and can write a
        // bad SaveKey, so the choice is required and has no default.
        reject("region", "choose NTSC or PAL");
      } else {
        regionName = palHeader ? "pal" : "ntsc";
        regionFrom = "header";
      }

      let keyState = null;
      let device = null;
      let scores = null;
      let attached = false;
      if (systemName === "md") {
        // Genewhip currently boots only NTSC-U. An E declaration takes
        // precedence over the U in EUROPE, just as in the core.
        if (bytes[0x1f0] === 0x45 || bytes[0x1f0] === 0x65) {
          cartridge.header = "Mega Drive · Europe (PAL)";
          reject("unsupported", "Mega Drive PAL");
        }
        // Genewhip supports the 8 KiB, 16-bit SRAM profile. Do not silently
        // discard a different cartridge's declared save layout.
        attached = bytes[0x1b0] === 0x52 && bytes[0x1b1] === 0x41;
        if (attached) {
          const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
          if (bytes.length < 0x1bc || bytes[0x1b2] !== 0xe0 || bytes[0x1b3] !== 0x20 ||
              view.getUint32(0x1b4) !== 0x200000 || view.getUint32(0x1b8) !== 0x201fff) {
            reject("unsupported", "this cartridge type is not supported");
          }
        }
      }
      if (systemName === "a78") {
        // A header declaration wins over the toggle.
        if (saveKeyDeclared) keyState = "declared";
        else if (saveKeyOption === true) keyState = "attached";
        else keyState = "off";
        attached = keyState !== "off";
        device = attached ? "savekey" : (hscDeclared ? "hsc" : null);
        scores = hscDeclared ? "unsupported" : null;
      }

      // A release ships only some cores; say so instead of failing to start one.
      // Every build has the NES and 7800; Neo Geo and NGPC are refused above.
      // What the header alone can refuse, such as a PAL cartridge, keeps its own reason.
      if (files && !files[systemName] && ["gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc"].includes(systemName)) {
        reject("unsupported", "this version of the player does not include that system");
      }

      if (systemName === "pce" && !raw) pcEngineCard = /\((?:J|Japan)\)/i.test(source.name ?? "");
      const descriptor = {
        name: systemName,
        glue: system.glue,
        profiles: systemName === "pce" && pcEngineCard ? PC_ENGINE_PROFILES : system.profiles,
        audioRate: system.audioRate,
        maxBytes: system.maxBytes,
        mediaMaxBytes: system.mediaMaxBytes,
        headerless,
      };
      let activeHost;
      try {
        activeHost = await ensureHost();
      } catch {
        if (current()) reject("failed", "startup");
        return;
      }
      if (!current()) return;
      // D-13: serialise the worklet module load and the glue import on first load.
      await output?.ready;
      if (!current()) return;
      // The previous session's final exact copy and write land before the new
      // load is posted: a load supersedes in-flight loads, and letting it cancel
      // the drain's copy would silently drop the old game's last save (CR-01).
      await finishing;
      if (!current()) return;
      let reply;
      // While the reply is pending the worker may already hold this load's new
      // core, so a copy or flush must not trust it for the previous session
      // (CR-01).
      loadPending += 1;
      try {
        reply = await activeHost.load(bytes, {
          system: descriptor,
          region: regionName,
          attached,
          headerless,
        });
      } catch (error) {
        // A superseded load rejects with stopped and returns silently, like the
        // reply path below. A worker failure is also delivered as stopped, but
        // no newer load owns this session: finish it here so its lock is not
        // held until destroy() (WR-02).
        if (error?.code === "stopped") {
          if (!destroyed && mine === newestLoad) finishSaveSession();
          return;
        }
        if (current()) reject("failed", "startup");
        return;
      } finally {
        loadPending -= 1;
      }
      if (!current()) return;
      if (!reply.ok) {
        if (reply.code === "stopped") {
          // See the catch: a host that refuses the load without a newer load
          // owning the session must not leave its lock held (WR-02).
          if (!destroyed && mine === newestLoad) finishSaveSession();
          return;
        }
        if (reply.code === "limit") reject("unsupported", "the file is too large");
        if (reply.detail === "PAL cartridges are not supported") reject("unsupported", reply.detail);
        if (reply.status === -1) reject("failed", "startup");
        // The adapter collapses cartridge refusals to one status, so a NES file
        // that matched the magic but was refused is an unsupported cartridge.
        if (systemName !== "a78" && reply.status !== 0) {
          reject("unsupported", unsupportedReason(bytes, systemName, reply.status));
        }
        if (reply.status === LF_UNSUPPORTED) {
          reject("unsupported", unsupportedReason(bytes, systemName, reply.status));
        }
        reject("failed", "unreadable");
      }
      cachedProvenance = reply.provenance;
      // Hosted preflight retains the validated worker instance without advancing
      // it or opening a save store. Only explicit resume starts the clock.
      if (hosted) {
        if (systemName !== "nes" || !reply.media || (!reply.media.ok && reply.media.status !== 2)) {
          reject("unsupported", "hosted media");
        }
        const contentSha256 = await saveRules.sha256Hex(bytes);
        if (!current()) return;
        const persistentMedia = reply.media.ok;
        present(systemName, reply.geometry);
        setState("paused");
        return {
          system: systemName, contentSha256, persistentMedia, provenance: provenance(),
          mediaExtent: persistentMedia ? reply.media.extent : 0,
          copyMedia: () => activeHost.copyMedia({ mode: "exact" }),
          importMedia: bytes => activeHost.importMedia(bytes),
        };
      }
      present(systemName, reply.geometry);
      region = regionName;
      regionSource = regionFrom;
      saveDevice = device;
      saveKeyState = keyState;
      highScore = scores;
      // The old session's final write and lock already settled before the load
      // was posted (see above); finish the session before this instance takes
      // the lock again, so a same-content reload is not busy with its own lock.
      finishSaveSession();
      let contentSha256 = null;
      try {
        contentSha256 = await saveRules.sha256Hex(bytes);
        installed = (await decideSave({
          contentSha256, system: systemName, mine, media: reply.media, content: bytes,
        })) !== null;
      } catch {
        saveState = "unavailable";
        saveStatus = "error";
        saveNotice = SAVE_MESSAGES.unavailable;
      }
      if (!current()) return;
      loadedBytes = bytes.slice();
      loadedSystem = systemName;
      loadedHeaderless = headerless;
      loadedRegionChoice = regionChoice === "ntsc" || regionChoice === "pal"
        ? regionChoice
        : (headerless || systemName === "nes" ? regionName : undefined);
      loadedSaveKey = attached;
      flush();
      if (startPaused) setState("paused");
      else if (away()) halt("suspended");
      else start();
      return {
        system: systemName,
        contentSha256,
        provenance: provenance(),
        saveFormat: save?.saveFormat ?? null,
        region,
        regionSource,
        saveDevice,
        saveKey: saveKeyState,
        highScore,
        geometry,
        saveState,
        saveStatus,
        saveNotice,
        // False only when the core says this cartridge keeps nothing of its own.
        persistentMedia: attached || !(reply.media?.ok === false && reply.media.status === 2),
      };
    } catch (error) {
      // The failure path mirrors the success order: the old worker's exact
      // copy and write land, then the lock goes. A newer load owns the
      // session, so only a load that still owns the generation finishes it.
      if (mine === generation) {
        await finishing.catch(() => {});
        // A host callback (onState) that throws from the success tail must not
        // disable the session this load already installed (WR-03).
        if (!installed) finishSaveSession();
      }
      throw error;
    }
  }

  // Allocates the picture from the host's geometry. The host owns the pacer.
  function present(name, facts) {
    game = name;
    const { width, height, parNum: num, parDen: den } = facts;
    // The page sizes the screen per system and region from these facts.
    geometry = { width, height, parNum: num, parDen: den };
    picture = {
      width,
      height,
      // DuoSpool declares no pixel shape; a 256-wide TV picture is 8:7.
      aspect: num > 0 && den > 0 ? { num, den } : name === "pce" ? { num: 8, den: 7 } : { num: 1, den: 1 },
      frame: new Uint8Array(width * height * 4),
      outW: 0,
      outH: 0,
    };
    canvas.style.imageRendering = "pixelated";
    watchSize();
    arrange();
  }

  function pause() {
    if (destroyed || (state !== "playing" && state !== "suspended")) return;
    halt("paused");
  }

  // Also retries blocked sound, so call it from a click.
  function resume() {
    if (destroyed) return;
    if (hosted && !audio) openAudio();
    blurred = false;
    // A failed node (or a worker-reported ring failure) is replaced, not
    // repaired: the context resumes in the gesture, then a new node and port
    // are installed (D-04, D-20).
    if (audio && (audio.failed || ringFailed)) retryAudio();
    wake();
    if (state === "paused" || state === "suspended") {
      if (away()) halt("suspended");
      else start();
    }
  }

  // Reset. A NES reset is a power cycle: flush the save, reload the same
  // cartridge bytes and let the next instance import the save before its first
  // advance. The 7800 Reset is a one-shot console switch flag; the worker holds
  // it for six frames (D-17).
  async function reset() {
    if (destroyed || !game) return;
    if (game !== "a78") {
      await flushSave().catch(() => {});
      if (destroyed || !(loadedBytes instanceof Uint8Array)) return;
      return load(loadedBytes, {
        system: loadedSystem,
        headerless: loadedHeaderless,
        region: loadedRegionChoice,
        saveKey: loadedSaveKey,
      });
    }
    resetRequested = true;
  }

  // A 7800 console switch. Reset (16), Select (17) and Pause (18) are held
  // while the page holds them. NES has no console switches here.
  function setSwitch(name, pressed) {
    if (destroyed || game !== "a78") return;
    const field = name === "reset" ? "start" : name;
    const bit = SYSTEMS.a78.bits[field];
    if (!bit) return;
    if (pressed) pendingButtons |= bit;
    else pendingButtons &= ~bit;
  }

  // The two 7800 difficulty switches: true is A, false is B (the default).
  function setDifficulty(side, a) {
    if (destroyed || game !== "a78") return;
    if (side !== "left" && side !== "right") return;
    const bit = SYSTEMS.a78.bits[side === "left" ? "leftDifficulty" : "rightDifficulty"];
    if (a) pendingButtons |= bit;
    else pendingButtons &= ~bit;
  }

  // Reloads the retained cartridge under a new region. A headerless image has
  // no header to fall back to, so "auto" keeps its current region.
  async function setRegion(value) {
    if (destroyed || game !== "a78") return;
    if (value !== "auto" && value !== "ntsc" && value !== "pal") return;
    if (value === "auto" && loadedHeaderless) return;
    if (!(loadedBytes instanceof Uint8Array)) return;
    return load(loadedBytes, {
      system: loadedSystem,
      headerless: loadedHeaderless,
      region: value === "auto" ? undefined : value,
      saveKey: loadedSaveKey,
    });
  }

  // Reloads the retained cartridge with a SaveKey attached or off. A header
  // that declares SaveKey keeps it on.
  async function setSaveKey(on) {
    if (destroyed || game !== "a78") return;
    if (!(loadedBytes instanceof Uint8Array)) return;
    return load(loadedBytes, {
      system: loadedSystem,
      headerless: loadedHeaderless,
      region: loadedRegionChoice,
      saveKey: Boolean(on),
    });
  }

  function setMuted(value) {
    if (destroyed || muted === Boolean(value)) return;
    muted = Boolean(value);
    if (audio) {
      audio.gain.gain.cancelScheduledValues?.(audio.context.currentTime);
      audio.gain.gain.value = muted ? 0 : volume;
    }
    emit();
  }

  function captureAudio({ measure = false } = {}) {
    if (!audio?.context.createMediaStreamDestination) return null;
    const output = audio.context.createMediaStreamDestination();
    const gain = audio.gain;
    gain.connect(output);
    const analyser = measure ? audio.context.createAnalyser?.() : null;
    if (analyser) {
      analyser.fftSize = 256;
      gain.connect(analyser);
    }
    return {
      track: output.stream.getAudioTracks()[0],
      analyser,
      disconnect() {
        gain.disconnect(output);
        if (analyser) gain.disconnect(analyser);
      },
    };
  }

  function setVolume(level) {
    if (destroyed || !Number.isFinite(level)) return;
    volume = Math.min(1, Math.max(0, level));
    if (audio && !muted) {
      const gain = audio.gain.gain;
      if (gain.setTargetAtTime) gain.setTargetAtTime(volume, audio.context.currentTime, .012);
      else gain.value = volume;
    }
  }

  // false: TV shape (the default). true: identical square blocks per game pixel.
  function setSharpPixels(value) {
    if (destroyed) return;
    sharpPixels = Boolean(value);
    arrange();
  }

  function setNesCrop(value) {
    if (destroyed) return;
    cropNes = Boolean(value);
    arrange();
  }

  function destroy() {
    if (destroyed) return;
    destroyed = true;
    generation += 1;
    // Stop frames and the worker's pacer before the final copy (D-18).
    stopLoop();
    clearTimeout(saveTimer);
    saveTimer = null;
    clearTimeout(waking);
    keys.clear();
    canvas.removeEventListener("keydown", onKeyDown);
    canvas.removeEventListener("keyup", onKeyUp);
    canvas.removeEventListener("blur", releaseKeys);
    window.removeEventListener("blur", onBlur);
    window.removeEventListener("focus", onFocus);
    window.removeEventListener("pagehide", onPageHide);
    document.removeEventListener("visibilitychange", presence);
    try { mediaDevices?.removeEventListener("devicechange", onDeviceChange); } catch { /* already gone */ }
    observer?.disconnect();
    bodyObserver?.disconnect();
    ratioQuery?.removeEventListener("change", onRatio);
    window.removeEventListener("resize", place);
    window.removeEventListener("scroll", place, true);
    if (audio) {
      audio.context.onstatechange = null;
      audio.node?.disconnect();
      audio.gain.disconnect();
      audio.context.close().catch(() => {});
      audio = null;
    }
    const activeHost = host ?? pendingHost;
    const session = save;
    // No autosave or state emit may write after this point.
    if (session) session.disabled = true;
    // D-18/D-05: stop → final exact copy (bounded at FINAL_COPY_MS) → release
    // the lock → write (bounded) → shutdown (bounded) → terminate → close, with
    // terminate, close and the state nulling in a finally that encloses the
    // whole chain, so a wedged store cannot keep the worker alive (WR-01). The
    // loss ceiling is at most one autosave interval (saveIntervalMs, default
    // 1000 ms); the achieved bound is one completed production tick when the
    // mirror is used and zero when the copy replies.
    const finishing = (async () => {
      try {
        let copied = null;
        // A load in flight may already have replaced the worker's core: an
        // exact copy would then read the new core into this session's key
        // (CR-01). Fall back to the documented one-tick-stale mirror instead.
        if (session && session.key && activeHost && loadPending === 0) {
          try {
            copied = await bounded(activeHost.copyMedia({ mode: "exact" }), FINAL_COPY_MS);
          } catch {
            copied = null;
          }
        }
        // The lock goes before the instance is torn down; the write has its bytes.
        releaseSaveLock();
        // A copy that did not reply in time still commits the current mirror,
        // documented as at most one completed production tick stale (D-05).
        if (!copied) copied = mirrorCopy(session);
        if (session && copied && copied.status === 0) {
          // A flush that started before destroy may still be writing. Let it
          // land first, so the final copy commits against the same revision
          // instead of racing it and losing the newer payload to a conflict
          // (WR-03). A wedged store is bounded so teardown still completes.
          if (session.write) {
            try {
              await bounded(session.write, FINAL_COPY_MS);
            } catch {
              // A failed earlier write never blocks the final one.
            }
          }
          // Only a changed payload is written, exactly as a flush would decide.
          const unchanged = session.baselineBytes instanceof Uint8Array
            && saveRules.bytesEqual(copied.bytes, session.baselineBytes);
          if (!unchanged) {
            try {
              await bounded(writeSave(copied, session), FINAL_COPY_MS);
            } catch {
              // A failed final write never blocks teardown.
            }
          }
        }
        // A worker that never answers shutdown must not hang teardown; the same
        // window bounds it (D-05).
        if (activeHost) await bounded(activeHost.shutdown(), FINAL_COPY_MS);
      } finally {
        activeHost?.terminate();
        activeHost?.close();
        host = null;
        pendingHost = null;
        save = null;
        cachedProvenance = null;
        game = null;
      }
    })();
    void finishing;
  }

  return {
    load, pause, resume, reset, destroy, setMuted, setVolume, captureAudio, setSharpPixels, setNesCrop, setFastForward,
    setSwitch, setDifficulty, setRegion, setSaveKey,
    flushSave, drainSave, exportSave, inspectImport, importExtent, applyImport,
    listHistory, restore, deleteSave, captureState, restoreState, previewFrame,
  };
}
