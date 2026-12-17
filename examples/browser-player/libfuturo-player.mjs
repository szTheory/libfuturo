// SPDX-License-Identifier: Apache-2.0
// LibFuturo browser player. Serve this file, audio-worklet.mjs and the
// libfuturo-a7800 wasm files from one folder and pass that folder as assetBase.

const MAX_CONTENT_BYTES = 1048704;
const RESET_HOLD_FRAMES = 6; // how long reset() keeps the console switch down
const MAX_FRAMES_PER_CALLBACK = 4;
const PACER_WINDOW = 120; // refresh intervals kept for the period estimate
const PACER_WARMUP = 10;
// Largest speed error accepted for locking. Much above this, a locked display
// drains or fills the audio ring faster than its rate control can follow.
const PACER_LOCK = 0.003;
const PACER_SETTLE = 30; // refreshes a new lock verdict must hold
const PACER_GAP_MS = 100; // longer than this is a stall: start again
// Keyed by file extension. Bytes passed without a file are matched by magic.
const SYSTEMS = {
  a78: {
    glue: "libfuturo-a7800.mjs", audioRate: 48000, magic: "ATARI7800", magicOffset: 1,
    resetBits: 1 << 16,
  },
};
const LF_UNSUPPORTED = 2;
const LF_LIMIT_EXCEEDED = 3;

function playerError(code, detail) {
  return Object.assign(new Error(detail ?? code), { code, detail });
}

const hasMagic = (bytes, system) => [...system.magic].every(
  (letter, at) => bytes[system.magicOffset + at] === letter.charCodeAt(0));

// The core refuses PAL; this only names the reason (A78 header byte 57, bit 0).
const unsupportedReason = bytes => (bytes[57] & 1) !== 0
  ? "PAL cartridges are not supported"
  : "this cartridge type is not supported";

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

export function createPlayer(canvas, { assetBase = "./", onState = () => {} } = {}) {
  if (globalThis.isSecureContext !== true) {
    throw playerError("insecure-context", "The player needs HTTPS or localhost");
  }
  const base = new URL(assetBase.endsWith("/") ? assetBase : `${assetBase}/`, document.baseURI);
  const drawing = canvas.getContext("2d", { alpha: false });

  let state = "idle";
  let failure = {};
  let generation = 0;
  let destroyed = false;
  let corePromise = null;
  let core = null;
  let game = null; // the loaded cartridge's system, or null
  let image = null;
  let pixelAspect = null; // { num, den }, width to height, from the core
  let frameRequest = 0;
  let pacer = null;
  let audio = null; // { context, gain, node, ready, failed }
  let observer = null;
  let resetFrames = 0; // frames the Reset switch is still held
  let muted = false;
  let blurred = false; // the window lost focus and has not had it back

  const emit = () => onState({
    state,
    ...failure,
    // Only while playing: the player itself suspends audio otherwise.
    audioBlocked: state === "playing" && audio !== null
      && (audio.failed || audio.context.state !== "running"),
    muted,
  });
  const setState = (next, detail = {}) => {
    state = next;
    failure = detail;
    if (!destroyed) emit();
  };

  const away = () => blurred || document.visibilityState !== "visible";
  const flush = () => audio?.node?.port.postMessage({ flush: true });

  // One system today; a second needs its own cached module here.
  function loadCore(system) {
    corePromise ??= (async () => {
      const glue = await import(new URL(system.glue, base).href);
      const module = await glue.default({
        locateFile: name => new URL(name, base).href,
      });
      if (module._lfweb_create() !== 0 || module._lfweb_audio_rate() !== system.audioRate) {
        throw new Error("core profile mismatch");
      }
      return module;
    })().catch(error => {
      corePromise = null;
      throw error;
    });
    return corePromise;
  }

  // Must run before the first await of load(), so that a click still counts.
  function openAudio() {
    if (audio === null) {
      try {
        const context = new AudioContext({ sampleRate: SYSTEMS.a78.audioRate });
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
          .addModule(new URL("audio-worklet.mjs", base).href)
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
    // Not awaited: without a user gesture this promise never settles.
    audio.context.resume().catch(() => {});
    return audio;
  }

  // Largest whole-number enlargement that fits the parent box.
  function fit() {
    const box = canvas.parentElement;
    if (!box || !image) return;
    const scale = Math.max(1, Math.floor(Math.min(
      box.clientWidth / image.width, box.clientHeight / image.height)));
    canvas.style.width = `${image.width * scale}px`;
    canvas.style.height = `${image.height * scale}px`;
  }

  function stopLoop() {
    if (frameRequest) cancelAnimationFrame(frameRequest);
    frameRequest = 0;
    pacer?.reset();
  }

  function fail(detail) {
    stopLoop();
    flush();
    game = null;
    setState("error", { code: "failed", detail });
  }

  function advanceFrame() {
    const samples = core._lfweb_advance(resetFrames > 0 ? game.resetBits : 0);
    if (resetFrames > 0) resetFrames -= 1;
    if (samples < 0) {
      fail("stopped");
      return false;
    }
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
    image.data.set(core.HEAPU8.subarray(start, start + image.data.length));
    drawing.putImageData(image, 0, 0);
  }

  function frame(now) {
    frameRequest = 0;
    if (state !== "playing") return;
    const frames = pacer.framesDue(now);
    for (let index = 0; index < frames; index += 1) {
      if (!advanceFrame()) return;
    }
    if (frames > 0) draw();
    frameRequest = requestAnimationFrame(frame);
  }

  function start() {
    stopLoop();
    audio?.context.resume().catch(() => {});
    setState("playing");
    frameRequest = requestAnimationFrame(frame);
  }

  // Stops frames and sound. Play restarts from the time it is resumed.
  function halt(next) {
    stopLoop();
    flush();
    audio?.context.suspend().catch(() => {});
    setState(next);
  }

  // Leaving suspends a running game; coming back resumes only what leaving
  // stopped, so a game the player paused stays paused.
  function presence() {
    if (away()) {
      if (state === "playing") halt("suspended");
    } else if (state === "suspended") {
      start();
    }
  }
  const onBlur = () => { blurred = true; presence(); };
  const onFocus = () => { blurred = false; presence(); };
  window.addEventListener("blur", onBlur);
  window.addEventListener("focus", onFocus);
  document.addEventListener("visibilitychange", presence);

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

  async function load(source) {
    if (destroyed) return;
    const mine = ++generation;
    const current = () => !destroyed && mine === generation;
    stopLoop();
    game = null;
    resetFrames = 0;
    // A blur the browser never paired with a focus must not hold this game.
    if (document.hasFocus()) blurred = false;
    const output = openAudio();
    flush();
    setState("loading");

    const reject = (code, detail) => {
      setState("error", { code, detail });
      throw playerError(code, detail);
    };
    const raw = source instanceof Uint8Array;
    const size = raw ? source.byteLength : source.size;
    if (size > MAX_CONTENT_BYTES) reject("unsupported", "the file is too large");
    let system = raw ? null : SYSTEMS[source.name?.split(".").pop().toLowerCase()];
    if (!raw && !system) reject("failed", "unreadable");

    let bytes;
    try {
      bytes = source instanceof Uint8Array
        ? source.slice()
        : new Uint8Array(await source.arrayBuffer());
    } catch {
      if (current()) reject("failed", "unreadable");
      return;
    }
    system ??= Object.values(SYSTEMS).find(entry => hasMagic(bytes, entry));
    if (!current()) return;
    if (!system || !hasMagic(bytes, system)) reject("failed", "unreadable");
    let module;
    try {
      module = await loadCore(system);
    } catch {
      if (current()) reject("failed", "startup");
      return;
    }
    await output?.ready;
    if (!current()) return;

    core = module;
    const status = insert(bytes);
    if (status === LF_LIMIT_EXCEEDED) reject("unsupported", "the file is too large");
    if (status === LF_UNSUPPORTED) reject("unsupported", unsupportedReason(bytes));
    if (status !== 0) reject("failed", "unreadable");

    game = system;
    pacer = createPacer({ fpsNum: core._lfweb_fps_num(), fpsDen: core._lfweb_fps_den() });
    pixelAspect = { num: core._lfweb_par_num(), den: core._lfweb_par_den() };
    canvas.width = core._lfweb_width();
    canvas.height = core._lfweb_height();
    canvas.style.imageRendering = "pixelated";
    image = drawing.createImageData(canvas.width, canvas.height);
    fit();
    if (!observer && canvas.parentElement && globalThis.ResizeObserver) {
      observer = new ResizeObserver(fit);
      observer.observe(canvas.parentElement);
    }
    flush();
    if (away()) halt("suspended");
    else start();
  }

  function pause() {
    if (destroyed || (state !== "playing" && state !== "suspended")) return;
    halt("paused");
  }

  // Also retries blocked sound, so call it from a click.
  function resume() {
    if (destroyed) return;
    blurred = false;
    audio?.context.resume().catch(() => {});
    if (state === "paused" || state === "suspended") {
      if (away()) halt("suspended");
      else start();
    }
  }

  // The console's Reset switch, held for a few emulated frames.
  function reset() {
    if (destroyed || !game) return;
    resetFrames = RESET_HOLD_FRAMES;
  }

  function setMuted(value) {
    if (destroyed || muted === Boolean(value)) return;
    muted = Boolean(value);
    if (audio) audio.gain.gain.value = muted ? 0 : 1;
    emit();
  }

  function destroy() {
    if (destroyed) return;
    destroyed = true;
    generation += 1;
    stopLoop();
    window.removeEventListener("blur", onBlur);
    window.removeEventListener("focus", onFocus);
    document.removeEventListener("visibilitychange", presence);
    observer?.disconnect();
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
  }

  return { load, pause, resume, reset, destroy, setMuted };
}
