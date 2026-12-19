// SPDX-License-Identifier: Apache-2.0
// LibFuturo browser player. Serve this file, saves.mjs, audio-worklet.mjs and the
// libfuturo-a7800/libfuturo-nes wasm files from one folder and pass that folder
// as assetBase. The release folder instead passes manifest names through `files`
// and lets this module import the save rules at load time.

const AUDIO_RATE = 48000; // both supported cores produce 48 kHz mono
const MODULE_VERSION = "0.5.0"; // the LibFuturo browser module, recorded as provenance
const RESET_HOLD_FRAMES = 6; // how long reset() keeps the console switch down
const MAX_FRAMES_PER_CALLBACK = 4;
const PACER_WINDOW = 120; // refresh intervals kept for the period estimate
const PACER_WARMUP = 10;
// Largest speed error accepted for locking. Much above this, a locked display
// drains or fills the audio ring faster than its rate control can follow.
const PACER_LOCK = 0.003;
const PACER_SETTLE = 30; // refreshes a new lock verdict must hold
const PACER_GAP_MS = 100; // longer than this is a stall: start again
const AUDIO_WAKE_MS = 250; // a resume() still pending after this has failed
// Keyed by file extension. Bytes passed without a file are matched by magic.
// A .bin is an Atari 7800 image with no 128-byte header, so it carries no
// region or save-device declaration and the page asks for the region.
export const SYSTEMS = {
  a78: {
    glue: "libfuturo-a7800.mjs", audioRate: 48000, magic: "ATARI7800", magicOffset: 1,
    maxBytes: 1048704,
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

// The core refuses a NES PAL cartridge; this only names the reason. A NES
// cartridge declares PAL in NES 2.0 byte 12 bits 0-1 or iNES 1 byte 9 bit 0.
// Both 7800 formats now play, so a refusal there is the generic reason.
function unsupportedReason(bytes, system) {
  if (system !== "nes") return "this cartridge type is not supported";
  const pal = (bytes[7] & 0x0C) === 0x08
    ? (bytes[12] & 0x03) !== 0
    : (bytes[9] & 0x01) !== 0;
  return pal ? "PAL cartridges are not supported" : "this cartridge type is not supported";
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

// Area weights for stretching srcW columns to outW, in units of 1/outW of a
// source pixel: output column i covers [i*srcW, (i+1)*srcW) and source column j
// covers [j*outW, (j+1)*outW). Each output column's weights sum to srcW.
export function columnTable(srcW, outW) {
  const taps = Math.ceil(srcW / outW) + 1; // source columns one column can touch
  const first = new Int32Array(outW);
  const weights = new Int32Array(outW * taps);
  for (let column = 0; column < outW; column += 1) {
    const start = column * srcW;
    const end = start + srcW;
    first[column] = Math.floor(start / outW);
    for (let tap = 0; tap < taps; tap += 1) {
      const left = (first[column] + tap) * outW;
      weights[column * taps + tap] = Math.max(0, Math.min(end, left + outW) - Math.max(start, left));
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
  const half = srcW >> 1;
  for (let row = 0; row < rows; row += 1) {
    const line = row * srcW;
    let at = row * outW;
    for (let column = 0; column < outW; column += 1, at += 1) {
      const from = line + first[column];
      const base = column * taps;
      if (weights[base] === srcW) {
        outWords[at] = words[from];
        continue;
      }
      for (let channel = 0; channel < 4; channel += 1) {
        let sum = half;
        for (let tap = 0; tap < taps && weights[base + tap] > 0; tap += 1) {
          sum += weights[base + tap] * source[(from + tap) * 4 + channel];
        }
        out[at * 4 + channel] = (sum / srcW) | 0;
      }
    }
  }
}

// Decides how many emulated frames are due at each display refresh. When a whole
// number of refreshes lasts within 0.3% of one frame, it runs exactly one frame
// per that many refreshes, so timestamp jitter cannot make 0 and 2 patterns;
// otherwise it accumulates elapsed time.
export function createPacer({ fpsNum, fpsDen }) {
  const frameMs = (1000 * fpsDen) / fpsNum;
  let last;
  let deltas;
  let owed; // ms of emulated time due, in either mode, so switching loses none
  let locked;
  let against; // refreshes in a row that disagreed with the current mode

  function reset() {
    last = null;
    deltas = [];
    // Half a frame ahead, so jitter around one frame per refresh stays at one.
    owed = frameMs / 2;
    locked = false;
    against = 0;
  }

  // Missed refreshes span several periods, so divide each by how many it spans.
  function period() {
    const median = [...deltas].sort((a, b) => a - b)[deltas.length >> 1];
    return deltas.reduce((sum, delta) =>
      sum + delta / Math.max(1, Math.round(delta / median)), 0) / deltas.length;
  }

  function framesDue(nowMs) {
    if (last === null || nowMs - last > PACER_GAP_MS) {
      reset();
      last = nowMs;
      return 1;
    }
    const delta = nowMs - last;
    if (delta <= 0) return 0;
    last = nowMs;
    deltas.push(delta);
    if (deltas.length > PACER_WINDOW) deltas.shift();

    const refresh = deltas.length < PACER_WARMUP ? 0 : period();
    const each = refresh ? Math.round(frameMs / refresh) : 0;
    const fits = each >= 1 && Math.abs(each * refresh - frameMs) / frameMs <= PACER_LOCK;
    // A noisy estimate near the limit must not flip the mode back and forth.
    against = fits === locked ? 0 : against + 1;
    if (against >= PACER_SETTLE || (locked && each < 1)) {
      locked = fits;
      against = 0;
    }
    // Locked, every refresh is worth exactly its share of a frame.
    owed += locked ? (Math.round(delta / refresh) * frameMs) / each : delta;
    const frames = Math.floor(owed / frameMs + 1e-9);
    owed -= frames * frameMs;
    // Anything above the cap is dropped, never caught up later.
    return Math.min(frames, MAX_FRAMES_PER_CALLBACK);
  }

  reset();
  return { framesDue, reset };
}

export function createPlayer(canvas, {
  assetBase = "./",
  files = null,
  onState = () => {},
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
  let destroyed = false;
  // One cached module per system, so both cores can coexist in one page.
  const corePromises = new Map();
  let core = null;
  let game = null; // the loaded cartridge's system name, or null
  let loadedName = null; // the system whose module core belongs to
  const keys = new Set(); // codes of the mapped keys held on the canvas
  let picture = null; // the last frame and how it is laid out
  let sharpPixels = false;
  let frameRequest = 0;
  let pacer = null;
  let audio = null; // { context, gain, node, ready, failed }
  let observer = null;
  let bodyObserver = null; // content around the box can move it without resizing it
  let placed = null; // where place() last left the canvas
  let ratioQuery = null; // fires when devicePixelRatio leaves its current value
  let boxSize = null; // the parent's content box in device pixels, once observed
  let resetFrames = 0; // frames the Reset switch is still held
  let muted = false;
  let blurred = false; // the window lost focus and has not had it back
  let waking = null; // timer running while a resume() may still succeed
  let wakes = 0;
  let reportedBlocked = false;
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
  let loadedSaveKey = false; // whether SaveKey was attached on the last load
  let pendingButtons = 0; // console-switch bits the page is holding
  // Reported with the state and the load result.
  let region = null;
  let regionSource = null;
  let saveDevice = null;
  let saveKeyState = null;
  let highScore = null;
  let geometry = null;

  // Only while playing: the player itself suspends audio otherwise.
  const blocked = () => state === "playing" && audio !== null && (audio.failed
    || (waking === null && audio.context.state !== "running"));

  const emit = () => {
    reportedBlocked = blocked();
    onState({
      state, ...failure, system: game, audioBlocked: reportedBlocked, muted,
      region, regionSource, saveDevice, saveKey: saveKeyState, highScore, geometry,
      saveState, saveStatus, saveNotice, provenance: provenance(),
    });
  };
  const setState = (next, detail = {}) => {
    state = next;
    failure = detail;
    if (!destroyed) emit();
  };

  const away = () => blurred || document.visibilityState !== "visible";
  const flush = () => audio?.node?.port.postMessage({ flush: true });

  // One module per system; a failed load forgets only that system. The profile
  // and configuration are chosen per load, so the runtime create happens in
  // load() once the region and SaveKey choice are known.
  function loadCore(name) {
    const system = SYSTEMS[name];
    if (!corePromises.has(name)) {
      const loading = (async () => {
        // A release folder names its modules and wasm files in the manifest; a
        // development folder falls back to the fixed names. A headerless .bin
        // shares the 7800 pair because the page treats it as the same machine.
        const asset = files?.[name] ?? (name === "bin" ? files?.a78 : undefined);
        const glue = await import(new URL(asset?.module ?? system.glue, base).href);
        return glue.default({
          locateFile: file => new URL(
            file.endsWith(".wasm") && asset?.wasm ? asset.wasm : file, base).href,
        });
      })().catch(error => {
        corePromises.delete(name);
        throw error;
      });
      corePromises.set(name, loading);
    }
    return corePromises.get(name);
  }

  // A C string for a runtime id, freed by the caller. Both ids are short and
  // only needed until _lfweb_create has copied them.
  function writeString(module, text) {
    const size = module.lengthBytesUTF8(text) + 1;
    const pointer = module._malloc(size);
    if (!pointer) throw new Error("no memory for the core configuration");
    module.stringToUTF8(text, pointer, size);
    return pointer;
  }

  // Creates the core for a region and SaveKey choice. A NES cartridge passes
  // no ids and keeps the bridge's compile-time default.
  function createCore(module, systemName, regionName, attached) {
    let profilePointer = 0;
    let configurationPointer = 0;
    try {
      if (systemName === "a78") {
        const entry = SYSTEMS.a78.profiles[regionName];
        profilePointer = writeString(module, entry.profile);
        configurationPointer = writeString(
          module, attached ? entry.savekey : entry.play);
      }
      return module._lfweb_create(profilePointer, configurationPointer);
    } finally {
      if (profilePointer) module._free(profilePointer);
      if (configurationPointer) module._free(configurationPointer);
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

  // Must run before the first await of load(), so that a click still counts.
  function openAudio() {
    if (audio === null) {
      try {
        const context = new AudioContext({
          sampleRate: AUDIO_RATE, latencyHint: "interactive",
        });
        const gain = context.createGain();
        gain.gain.value = muted ? 0 : 1;
        gain.connect(context.destination);
        const opened = { context, gain, node: null, failed: false };
        context.onstatechange = () => {
          if (destroyed) return;
          // Nothing queued before a pause or a block should play after it.
          if (context.state === "running") flush();
          emit();
        };
        opened.ready = context.audioWorklet
          .addModule(new URL(files?.audioWorklet ?? "audio-worklet.mjs", base).href)
          .then(() => {
            if (destroyed) return;
            opened.node = new AudioWorkletNode(context, "libfuturo-audio", {
              numberOfInputs: 0,
              outputChannelCount: [1],
            });
            opened.node.connect(gain);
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

  // Widens the last frame, then enlarges it by a whole number without smoothing.
  function paint() {
    const { frame: bytes, width, height, table, wide, outW, outH } = picture;
    if (!table) return; // not laid out: the canvas has had no box yet
    resampleColumns(bytes, width, height, table, wide.data);
    widening.putImageData(wide, 0, 0);
    drawing.imageSmoothingEnabled = false; // a canvas resize turns it back on
    drawing.drawImage(widened, 0, 0, outW, outH);
  }

  // Sizes the canvas for the box, redraws and places it.
  function arrange() {
    const box = canvas.parentElement;
    if (!box || !picture) return;
    const scale = ratio();
    let size = boxSize;
    if (!size) {
      const rect = box.getBoundingClientRect();
      size = { width: Math.floor(rect.width * scale), height: Math.floor(rect.height * scale) };
    }
    const { width, height, aspect } = picture;
    const { outW, outH } = layout(
      size.width, size.height, width, height, aspect.num, aspect.den, sharpPixels);
    if (outW !== picture.outW || outH !== picture.outH) {
      Object.assign(picture, {
        outW,
        outH,
        table: columnTable(width, outW),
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

  function stopLoop() {
    if (frameRequest) cancelAnimationFrame(frameRequest);
    frameRequest = 0;
    pacer?.reset();
  }

  // A trapped wasm instance cannot be used again; the next load makes a new one.
  function discardCore(name = loadedName) {
    if (name !== null) corePromises.delete(name);
    loadedName = null;
    core = null;
  }

  function fail(detail) {
    stopLoop();
    flush();
    game = null;
    setState("error", { code: "failed", detail });
  }

  function controllerBits() {
    let pads = [];
    try {
      pads = navigator.getGamepads?.() ?? [];
    } catch {
      // Blocked by the page's permissions; the keyboard still works.
    }
    return gamepadBits(pads, game);
  }

  function advanceFrame(input) {
    // A console bit the page is holding reaches the core on every frame. Only
    // the 7800 has console switches; a NES core rejects bits outside its mask,
    // so a difficulty switch left set must not leak into a NES game.
    const consoleBits = game === "a78" ? pendingButtons : 0;
    const buttons = input | consoleBits
      | (resetFrames > 0 ? SYSTEMS[game].resetBits : 0);
    const samples = core._lfweb_advance(buttons);
    if (resetFrames > 0) resetFrames -= 1;
    if (samples < 0) return false; // the core halted
    // Host-side media writes are legal only until the first positive advance.
    if (save) save.advances += 1;
    if (samples > 0 && audio?.node && audio.context.state === "running") {
      // Views are re-read each call (memory can grow) and the copy is sent.
      const start = core._lfweb_audio() / 2;
      const copy = core.HEAP16.slice(start, start + samples);
      audio.node.port.postMessage({ push: copy }, [copy.buffer]);
    }
    return true;
  }

  function draw() {
    const start = core._lfweb_video();
    picture.frame.set(core.HEAPU8.subarray(start, start + picture.frame.length));
    if (!picture.table || canvas.parentElement !== watched) {
      watchSize();
      arrange();
    }
    paint();
  }

  function frame(now) {
    frameRequest = 0;
    if (state !== "playing") return;
    const frames = pacer.framesDue(now);
    // Controllers are polled once for each refresh.
    const input = keyboardBits(keys, game) | controllerBits();
    let running = true;
    try {
      for (let index = 0; running && index < frames; index += 1) running = advanceFrame(input);
      if (running && frames > 0) draw();
    } catch {
      discardCore();
      running = false;
    }
    if (!running) {
      fail("stopped");
      return;
    }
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
  const onPageHide = () => { void flushSave(); }; // best effort, never the only save
  // Keys are read from the canvas only, so the page keeps the rest; Tab is not
  // mapped, so it still leaves the canvas.
  const mapped = code => Object.values(SYSTEMS).some(system => code in system.keys);
  function onKeyDown(event) {
    if (event.ctrlKey || event.altKey || event.metaKey || !mapped(event.code)) return;
    event.preventDefault();
    keys.add(event.code);
  }
  function onKeyUp(event) {
    // Honoured whatever modifier is down now, or the key would stick.
    if (keys.delete(event.code)) event.preventDefault();
  }
  const releaseKeys = () => keys.clear();
  if (!canvas.hasAttribute("tabindex")) canvas.setAttribute("tabindex", "0");
  canvas.addEventListener("keydown", onKeyDown);
  canvas.addEventListener("keyup", onKeyUp);
  canvas.addEventListener("blur", releaseKeys);
  window.addEventListener("blur", onBlur);
  window.addEventListener("focus", onFocus);
  window.addEventListener("pagehide", onPageHide);
  document.addEventListener("visibilitychange", presence);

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

  // C strings from the bridge. The pointer is only read immediately.
  function bridgeText(name) {
    const getter = core?.[name];
    if (typeof getter !== "function") return null;
    try {
      const pointer = getter();
      if (typeof pointer !== "number") return null;
      return core.UTF8ToString(pointer);
    } catch {
      return null;
    }
  }

  function bridgeNumber(name) {
    const getter = core?.[name];
    if (typeof getter !== "function") return null;
    try {
      const value = getter();
      return typeof value === "number" ? value : null;
    } catch {
      return null;
    }
  }

  // Recorded with every save; never compared as a compatibility gate (D-03).
  function provenance() {
    return {
      coreId: bridgeText("_lfweb_core_id"),
      coreVersion: bridgeText("_lfweb_core_version"),
      buildId: bridgeText("_lfweb_build_id"),
      profileId: bridgeText("_lfweb_profile_id"),
      configurationId: bridgeText("_lfweb_configuration_id"),
      apiRevision: bridgeNumber("_lfweb_api_revision"),
      behaviourRevision: bridgeNumber("_lfweb_behavior_revision"),
      moduleVersion: MODULE_VERSION,
    };
  }

  // One bounded synchronous copy. Everything the caller needs is sliced out
  // before any await, so a later wasm allocation cannot move memory under it.
  function copyMedia() {
    if (!core) return { status: LF_UNSUPPORTED };
    const status = core._lfweb_media_copy();
    if (status !== 0) return { status };
    const extent = core._lfweb_media_extent();
    const pointer = core._lfweb_media();
    const bytes = core.HEAPU8.slice(pointer, pointer + extent);
    return {
      status, extent, bytes,
      identity: bridgeText("_lfweb_media_identity"),
      generation: core._lfweb_media_generation(),
    };
  }

  // Import is legal only before the instance's first positive advance.
  function importMedia(bytes) {
    if (!core || !(bytes instanceof Uint8Array)) return { status: 1 };
    const pointer = core._malloc(bytes.length || 1);
    if (!pointer) return { status: 1 };
    try {
      core.HEAPU8.set(bytes, pointer);
      return { status: core._lfweb_media_import(pointer, bytes.length) };
    } finally {
      core._free(pointer);
    }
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
    saveTimer = setTimeout(() => {
      saveTimer = null;
      if (destroyed || state !== "playing") return;
      Promise.resolve(flushSave()).catch(() => {}).finally(scheduleSave);
    }, saveIntervalMs);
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

  function writeSave(copied) {
    const session = save;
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
      if (queued && !destroyed && !session.disabled) void writeSave(queued);
    });
    return task;
  }

  // Copies synchronously, then commits only when the bytes changed. A write in
  // flight coalesces the newer copy instead of stacking a second write.
  function flushSave() {
    if (!save || !save.key || save.disabled || !core) return Promise.resolve({ skipped: true });
    const copied = copyMedia();
    if (copied.status !== 0) return Promise.resolve({ skipped: true });
    if (save.write) {
      save.pending = copied;
      return save.write;
    }
    if (save.baselineBytes instanceof Uint8Array &&
        saveRules.bytesEqual(copied.bytes, save.baselineBytes)) {
      save.baselineGeneration = copied.generation;
      return Promise.resolve({ skipped: true });
    }
    return writeSave(copied);
  }

  // Used when leaving a game: lets a coalesced copy land before the lock goes.
  async function drainSave() {
    await flushSave().catch(() => {});
    while (save && save.write) await save.write.catch(() => {});
  }

  // The restore decision sits between a successful load and the first advance.
  async function decideSave({ contentSha256, system, mine }) {
    // The load that owns this decision. A newer load bumps `generation`, so a
    // superseded load must not install a session or touch shared save state.
    const current = () => !destroyed && mine === generation;
    if (!current()) return null;
    const copied = copyMedia();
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
    const session = {
      key, lockName, contentSha256, store, lock: null,
      saveFormat: copied.identity,
      extent: copied.extent,
      record: null,
      revision: null,
      baselineBytes: Uint8Array.from(copied.bytes),
      baselineGeneration: copied.generation,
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
      const imported = importMedia(stored.payload);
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
      session.baselineGeneration = core._lfweb_media_generation();
      saveState = "restored";
      saveStatus = "idle";
      saveNotice = null;
      return session;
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
        const imported = importMedia(candidate.payload);
        if (imported.status === 0) {
          session.legacy = true;
          session.saveFormat = candidate.saveFormat;
          session.baselineBytes = Uint8Array.from(candidate.payload);
          session.baselineGeneration = core._lfweb_media_generation();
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
    session.baselineGeneration = core._lfweb_media_generation();

    if (session.advances === 0) {
      const imported = importMedia(bytes);
      if (imported.status !== 0) {
        setSave({ saveStatus: "error", saveNotice: "Couldn't apply the save to the game." });
      } else {
        session.baselineBytes = Uint8Array.from(bytes);
        session.baselineGeneration = core._lfweb_media_generation();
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

  function exportSave() {
    if (destroyed || !save || !save.key || save.disabled || !core) {
      return { ok: false, reason: "disabled" };
    }
    const copied = copyMedia();
    if (copied.status !== 0) return { ok: false, reason: "media" };
    return { ok: true, bytes: copied.bytes, extent: copied.extent, identity: copied.identity };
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

  // Copies the cartridge into wasm memory and loads it.
  function insert(bytes) {
    const pointer = core._malloc(bytes.length || 1);
    if (!pointer) return -1;
    try {
      core.HEAPU8.set(bytes, pointer);
      return core._lfweb_load(pointer, bytes.length);
    } finally {
      core._free(pointer);
    }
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
  } = {}) {
    if (destroyed) return;
    const mine = ++generation;
    const current = () => !destroyed && mine === generation;
    // Finish the previous game while its core is still alive. The write runs
    // while the rest of the load proceeds, and is awaited before the next
    // session takes the save lock.
    const finishing = drainSave();
    stopLoop();
    game = null;
    resetFrames = 0;
    pendingButtons &= DIFFICULTY_MASK;
    region = null;
    regionSource = null;
    saveDevice = null;
    saveKeyState = null;
    highScore = null;
    geometry = null;
    const reject = (code, detail) => {
      setState("error", { code, detail });
      throw playerError(code, detail);
    };
    const raw = source instanceof Uint8Array;
    if (!raw && typeof source?.arrayBuffer !== "function") reject("failed", "unreadable");
    // A blur the browser never paired with a focus must not hold this game.
    if (document.hasFocus()) blurred = false;
    const output = openAudio();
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
    const key = raw ? null : String(source.name ?? "").split(".").pop().toLowerCase();
    if (!raw && !Object.hasOwn(SYSTEMS, key)) reject("failed", "unreadable");
    // A named file's system is known before its bytes are read, so refuse an
    // oversized one without reading it.
    if (!raw && size > SYSTEMS[key].maxBytes) {
      reject("unsupported", "the file is too large");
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
    const headerless = Boolean(forcedHeaderless ?? table.headerless);
    if (!headerless && !hasMagic(bytes, table)) reject("failed", "unreadable");
    // Each system caps content at its own core limit.
    if (size > table.maxBytes) reject("unsupported", "the file is too large");
    // A .bin and a .a78 are both the 7800 to the rest of the module.
    const systemName = name === "bin" ? "a78" : name;
    const system = SYSTEMS[systemName];

    // Header facts. Only a .a78 with its magic has a header: byte 57 is the TV
    // byte and byte 58 the save byte. A headerless .bin never reads them.
    const header = !headerless && name === "a78";
    const palHeader = header && (bytes[57] & 1) !== 0;
    const hscDeclared = header && (bytes[58] & 0x05) !== 0;
    const saveKeyDeclared = header && (bytes[58] & 0x02) !== 0;

    let regionName;
    let regionFrom;
    if (systemName !== "a78") {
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
    if (systemName === "a78") {
      // A header declaration wins over the toggle.
      if (saveKeyDeclared) keyState = "declared";
      else if (saveKeyOption === true) keyState = "attached";
      else keyState = "off";
      attached = keyState !== "off";
      device = attached ? "savekey" : (hscDeclared ? "hsc" : null);
      scores = hscDeclared ? "unsupported" : null;
    }

    let module;
    try {
      module = await loadCore(systemName);
    } catch {
      if (current()) reject("failed", "startup");
      return;
    }
    await output?.ready;
    if (!current()) return;

    let status;
    try {
      status = createCore(module, systemName, regionName, attached);
      if (status !== 0 || module._lfweb_audio_rate() !== system.audioRate) {
        throw new Error("core profile mismatch");
      }
    } catch {
      discardCore(systemName);
      if (current()) reject("failed", "startup");
      return;
    }
    core = module;
    try {
      status = insert(bytes);
      if (status === 0) present(systemName);
    } catch {
      game = null;
      discardCore(systemName);
      reject("failed", "startup");
    }
    if (status === LF_LIMIT_EXCEEDED) reject("unsupported", "the file is too large");
    // The adapter collapses cartridge refusals to one status, so a NES file
    // that matched the magic but was refused is an unsupported cartridge.
    if (systemName === "nes" && status !== 0) {
      reject("unsupported", unsupportedReason(bytes, systemName));
    }
    if (status === LF_UNSUPPORTED) reject("unsupported", unsupportedReason(bytes, systemName));
    if (status !== 0) reject("failed", "unreadable");
    region = regionName;
    regionSource = regionFrom;
    saveDevice = device;
    saveKeyState = keyState;
    highScore = scores;
    // The old session's final write and lock settle before this instance
    // takes the lock again; a same-content reload would otherwise see its own
    // still-held lock and become busy.
    await finishing;
    if (!current()) return;
    finishSaveSession();
    let contentSha256 = null;
    try {
      contentSha256 = await saveRules.sha256Hex(bytes);
      await decideSave({ contentSha256, system: systemName, mine });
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
      : (headerless ? regionName : undefined);
    loadedSaveKey = attached;
    flush();
    if (away()) halt("suspended");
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
    };
  }

  // Sets up the pacer and the picture for the cartridge the core accepted.
  function present(name) {
    game = name;
    loadedName = name;
    pacer = createPacer({ fpsNum: core._lfweb_fps_num(), fpsDen: core._lfweb_fps_den() });
    const width = core._lfweb_width();
    const height = core._lfweb_height();
    // The aspect is the core's fact; an undeclared one is shown square.
    const num = core._lfweb_par_num();
    const den = core._lfweb_par_den();
    // The page sizes the screen per system and region from these facts.
    geometry = { width, height, parNum: num, parDen: den };
    picture = {
      width,
      height,
      aspect: num > 0 && den > 0 ? { num, den } : { num: 1, den: 1 },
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
    blurred = false;
    wake();
    if (state === "paused" || state === "suspended") {
      if (away()) halt("suspended");
      else start();
    }
  }

  // Reset. A NES reset is a power cycle: flush the save, reload the same
  // cartridge bytes and let the next instance import the save before its first
  // advance. The 7800 Reset is a console switch, held for a few frames.
  async function reset() {
    if (destroyed || !game) return;
    if (game === "nes") {
      await flushSave().catch(() => {});
      if (destroyed || !(loadedBytes instanceof Uint8Array)) return;
      return load(loadedBytes, {
        system: loadedSystem,
        headerless: loadedHeaderless,
        region: loadedRegionChoice,
        saveKey: loadedSaveKey,
      });
    }
    resetFrames = RESET_HOLD_FRAMES;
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
    if (audio) audio.gain.gain.value = muted ? 0 : 1;
    emit();
  }

  // false: TV shape (the default). true: identical square blocks per game pixel.
  function setSharpPixels(value) {
    if (destroyed) return;
    sharpPixels = Boolean(value);
    arrange();
  }

  function destroy() {
    if (destroyed) return;
    // Copy and start the final save while the wasm instance still exists.
    const finishing = flushSave();
    if (save) save.disabled = true;
    // The lock goes before the instance is torn down; the write has its bytes.
    releaseSaveLock();
    destroyed = true;
    generation += 1;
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
    core?._lfweb_destroy();
    core = null;
    game = null;
    save = null;
    void finishing;
  }

  return {
    load, pause, resume, reset, destroy, setMuted, setSharpPixels,
    setSwitch, setDifficulty, setRegion, setSaveKey,
    flushSave, exportSave, inspectImport, importExtent, applyImport,
    listHistory, restore, deleteSave,
  };
}
