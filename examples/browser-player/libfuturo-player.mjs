// SPDX-License-Identifier: Apache-2.0
// LibFuturo browser player. Serve this file, audio-worklet.mjs and the
// libfuturo-a7800 wasm files from one folder and pass that folder as assetBase.

const MAX_CONTENT_BYTES = 1048704;
const MAX_FRAMES_PER_CALLBACK = 4;
// Keyed by file extension. Bytes passed without a file are matched by magic.
const SYSTEMS = {
  a78: { glue: "libfuturo-a7800.mjs", audioRate: 48000, magic: "ATARI7800", magicOffset: 1 },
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
  let content = null;
  let image = null;
  let pixelAspect = null; // { num, den }, width to height, from the core
  let frameRequest = 0;
  let frameMs = 0;
  let lastTime = null;
  let owed = 0;
  let audio = null; // { context, node, ready }
  let observer = null;

  const emit = () => onState({
    state,
    ...failure,
    audioBlocked: audio !== null && audio.context.state !== "running",
    muted: false,
  });
  const setState = (next, detail = {}) => {
    state = next;
    failure = detail;
    emit();
  };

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
        const opened = { context, node: null };
        context.onstatechange = () => { if (!destroyed) emit(); };
        opened.ready = context.audioWorklet
          .addModule(new URL("audio-worklet.mjs", base).href)
          .then(() => {
            opened.node = new AudioWorkletNode(context, "libfuturo-audio", {
              numberOfInputs: 0,
              outputChannelCount: [1],
            });
            opened.node.connect(context.destination);
          })
          .catch(() => {}); // The picture still plays without sound.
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
    lastTime = null;
    owed = 0;
  }

  function fail(detail) {
    stopLoop();
    setState("error", { code: "failed", detail });
  }

  function advanceFrame() {
    const samples = core._lfweb_advance(0);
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
    let frames = 0;
    if (lastTime === null) {
      frames = 1;
    } else {
      owed += now - lastTime;
      while (owed >= frameMs && frames < MAX_FRAMES_PER_CALLBACK) {
        owed -= frameMs;
        frames += 1;
      }
      if (owed >= frameMs) owed = 0;
    }
    lastTime = now;
    for (let index = 0; index < frames; index += 1) {
      if (!advanceFrame()) return;
    }
    if (frames > 0) draw();
    frameRequest = requestAnimationFrame(frame);
  }

  function start() {
    stopLoop();
    setState("playing");
    frameRequest = requestAnimationFrame(frame);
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

  async function load(source) {
    if (destroyed) return;
    const mine = ++generation;
    const current = () => !destroyed && mine === generation;
    stopLoop();
    content = null;
    const output = openAudio();
    output?.node?.port.postMessage({ flush: true });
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

    content = bytes;
    frameMs = (1000 * core._lfweb_fps_den()) / core._lfweb_fps_num();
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
    output?.node?.port.postMessage({ flush: true });
    start();
  }

  function pause() {
    if (destroyed || state !== "playing") return;
    stopLoop();
    audio?.context.suspend().catch(() => {});
    setState("paused");
  }

  function resume() {
    if (destroyed) return;
    audio?.context.resume().catch(() => {});
    if (state === "paused") start();
  }

  function reset() {
    if (destroyed || !content || (state !== "playing" && state !== "paused")) return;
    if (insert(content) !== 0) {
      fail("stopped");
      return;
    }
    audio?.node?.port.postMessage({ flush: true });
  }

  function destroy() {
    if (destroyed) return;
    destroyed = true;
    generation += 1;
    stopLoop();
    observer?.disconnect();
    if (audio) {
      audio.context.onstatechange = null;
      audio.node?.disconnect();
      audio.context.close().catch(() => {});
      audio = null;
    }
    core?._lfweb_destroy();
    core = null;
    content = null;
  }

  return { load, pause, resume, reset, destroy };
}
