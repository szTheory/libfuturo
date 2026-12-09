import createLibFuturoWebPlayer from "./player-wasm.mjs";

const MAX_CONTENT_BYTES = 1_048_704;
const FRAME_MS = (1000 * 656_711) / 39_375_000;
const MAX_QUEUED_AUDIO_NODES = 8;
const MAX_AUDIO_LOOKAHEAD_SECONDS = 0.16;
const INPUT = Object.freeze({
  button1: 1 << 0,
  button2: 1 << 1,
  up: 1 << 4,
  down: 1 << 5,
  left: 1 << 6,
  right: 1 << 7,
  reset: 1 << 16,
  select: 1 << 17,
});
const KEY_BITS = new Map([
  ["ArrowUp", INPUT.up],
  ["ArrowDown", INPUT.down],
  ["ArrowLeft", INPUT.left],
  ["ArrowRight", INPUT.right],
  ["KeyZ", INPUT.button1],
  ["Space", INPUT.button1],
  ["KeyX", INPUT.button2],
]);

const elements = {
  status: document.querySelector("#player-status"),
  sessionHeading: document.querySelector("#session-heading"),
  file: document.querySelector("#content-file"),
  fileError: document.querySelector("#file-error"),
  fileReplacementHelp: document.querySelector("#file-replacement-help"),
  canvas: document.querySelector("#playfield"),
  start: document.querySelector("#start-session"),
  resume: document.querySelector("#resume-session"),
  pause: document.querySelector("#pause-session"),
  stop: document.querySelector("#stop-session"),
  stopHelp: document.querySelector("#stop-help"),
  consoleActions: document.querySelector("#console-actions"),
  reset: document.querySelector("#reset-console"),
  select: document.querySelector("#select-console"),
  audioCopy: document.querySelector("#audio-copy"),
  resumeAudio: document.querySelector("#resume-audio"),
};

const canvasContext = elements.canvas.getContext("2d", { alpha: false });
const rgbaPixels = new Uint8ClampedArray(320 * 242 * 4);
const image = new ImageData(rgbaPixels, 320, 242);

let module = null;
let runtimeReady = false;
let hasLoadedContent = false;
let sessionState = "empty";
let generation = 0;
let selectionGeneration = 0;
let fatalError = false;
let animationFrame = 0;
let nextFrameAt = 0;
let pendingConsoleSwitches = 0;
let audioContext = null;
let audioGain = null;
let audioStateListener = null;
let audioUnavailable = false;
let audioCursor = 0;
let pendingStart = false;
const heldKeys = new Map();
const activeAudioNodes = new Set();

function setStatus(message) {
  elements.status.textContent = message;
}

function setFileError(message) {
  elements.fileError.textContent = message;
  elements.fileError.hidden = message.length === 0;
}

function updateControls() {
  const running = sessionState === "running";
  const resumable = sessionState === "paused" || sessionState === "hidden";
  const hasContent = hasLoadedContent;
  const selectedFile = elements.file.files?.[0];
  elements.sessionHeading.textContent = sessionState === "failed"
    ? "Player unavailable"
    : hasContent
      ? running ? "Session running" : resumable ? "Session paused" : "Cartridge ready"
      : selectedFile ? "Loading cartridge…" : "No cartridge selected";
  elements.fileReplacementHelp.hidden = !(hasContent && (running || resumable));
  const fileDescriptions = ["file-help", "file-profile-hint", "file-error"];
  if (!elements.fileReplacementHelp.hidden) fileDescriptions.push("file-replacement-help");
  elements.file.setAttribute("aria-describedby", fileDescriptions.join(" "));
  elements.file.dataset.contentReady = String(hasContent);
  elements.file.disabled = !runtimeReady || fatalError;
  elements.start.hidden = !hasContent || running || resumable;
  elements.start.disabled = !runtimeReady || !hasContent || pendingStart;
  elements.pause.hidden = !running;
  elements.pause.classList.toggle("button-primary", running);
  elements.resume.hidden = !resumable;
  elements.resume.classList.toggle("button-primary", resumable);
  elements.stop.hidden = !hasContent;
  elements.stopHelp.hidden = !hasContent;
  elements.consoleActions.hidden = !running;
  elements.resume.textContent = "Resume session";
}

function clearCanvas() {
  canvasContext.fillStyle = "#05090c";
  canvasContext.fillRect(0, 0, elements.canvas.width, elements.canvas.height);
}

function clearHeldKeys() {
  heldKeys.clear();
}

function collectButtons() {
  let buttons = 0;
  for (const bit of heldKeys.values()) buttons |= bit;
  buttons |= pendingConsoleSwitches;
  pendingConsoleSwitches = 0;
  return buttons;
}

function stopAudioNodes() {
  for (const node of activeAudioNodes) {
    node.onended = null;
    try {
      node.stop();
    } catch {
      // A node may already have ended between the scheduler and this cleanup.
    }
    try {
      node.disconnect();
    } catch {
      // Disconnect is idempotent for the browser-owned node.
    }
  }
  activeAudioNodes.clear();
  audioCursor = 0;
}

function disableAudioOutput() {
  const failedContext = audioContext;
  if (failedContext && audioStateListener) {
    failedContext.removeEventListener("statechange", audioStateListener);
  }
  audioContext = null;
  audioGain = null;
  audioStateListener = null;
  audioUnavailable = true;
  stopAudioNodes();
  if (failedContext && failedContext.state !== "closed") {
    void failedContext.close().catch(() => {});
  }
  reflectAudioState();
}

function closeAudioOutput() {
  const context = audioContext;
  if (context && audioStateListener) {
    context.removeEventListener("statechange", audioStateListener);
  }
  audioContext = null;
  audioGain = null;
  audioStateListener = null;
  audioUnavailable = false;
  stopAudioNodes();
  if (context && context.state !== "closed") {
    void context.close().catch(() => {});
  }
}

function failCurrentSession(status) {
  selectionGeneration += 1;
  retireScheduledWork();
  hasLoadedContent = false;
  let destroyed = true;
  if (module) {
    try {
      destroyed = module._lfweb_player_destroy() === 0;
    } catch {
      destroyed = false;
    }
  }
  if (!destroyed) fatalError = true;
  sessionState = destroyed ? "empty" : "failed";
  elements.file.value = "";
  setFileError(destroyed
    ? "The game could not continue. Choose another .a78 file and try again."
    : "The game could not stop safely. Reload this page before choosing another file.");
  clearCanvas();
  closeAudioOutput();
  updateControls();
  setStatus(destroyed ? status : "The emulator could not stop safely. Reload this page to continue.");
  return destroyed;
}

function reflectAudioState() {
  if (!audioContext) {
    elements.audioCopy.textContent = audioUnavailable
      ? "Audio output is unavailable in this browser tab."
      : "Audio starts when you start a session.";
    elements.resumeAudio.hidden = true;
    return;
  }
  if (audioContext.state === "running") {
    elements.audioCopy.textContent = "Audio is active in the browser.";
    elements.resumeAudio.hidden = true;
  } else if (audioContext.state === "suspended" || audioContext.state === "interrupted") {
    elements.audioCopy.textContent = `Audio is ${audioContext.state}. Select Resume audio to try again.`;
    elements.resumeAudio.hidden = sessionState !== "running";
  } else {
    elements.audioCopy.textContent = "Audio output is unavailable in this browser tab.";
    elements.resumeAudio.hidden = true;
  }
}

function retireScheduledWork() {
  generation += 1;
  pendingStart = false;
  if (animationFrame !== 0) {
    cancelAnimationFrame(animationFrame);
    animationFrame = 0;
  }
  clearHeldKeys();
  pendingConsoleSwitches = 0;
  stopAudioNodes();
  return generation;
}

function renderGuestFrame() {
  const videoPointer = module._lfweb_player_video_buffer();
  const video = module.HEAPU8.subarray(videoPointer, videoPointer + rgbaPixels.length);
  rgbaPixels.set(video);
  canvasContext.putImageData(image, 0, 0);
}

function scheduleGuestAudio(sampleCount, frameGeneration) {
  if (!audioContext || audioContext.state !== "running" || !audioGain || sampleCount <= 0) return;
  if (frameGeneration !== generation) return;

  const startAt = Math.max(audioContext.currentTime + 0.004, audioCursor);
  const endAt = startAt + sampleCount / 48_000;
  if (activeAudioNodes.size >= MAX_QUEUED_AUDIO_NODES ||
      endAt - audioContext.currentTime > MAX_AUDIO_LOOKAHEAD_SECONDS) return;

  const audioPointer = module._lfweb_player_audio_buffer();
  const sampleOffset = audioPointer >>> 1;
  const pcm = module.HEAP16.subarray(sampleOffset, sampleOffset + sampleCount);
  const buffer = audioContext.createBuffer(1, sampleCount, 48_000);
  const channel = buffer.getChannelData(0);
  for (let index = 0; index < sampleCount; index += 1) channel[index] = pcm[index] / 32_768;

  const source = audioContext.createBufferSource();
  source.buffer = buffer;
  source.connect(audioGain);
  audioCursor = startAt + buffer.duration;
  activeAudioNodes.add(source);
  source.onended = () => {
    activeAudioNodes.delete(source);
    source.disconnect();
  };
  source.start(startAt);
}

function advanceOneFrame(frameGeneration) {
  if (sessionState !== "running" || frameGeneration !== generation || !module) return;
  let sampleCount;
  try {
    sampleCount = module._lfweb_player_advance(collectButtons());
    if (sampleCount <= 0 || sampleCount > 801) {
      failCurrentSession("The game stopped advancing safely. Choose another file to restart.");
      return;
    }
    renderGuestFrame();
  } catch {
    failCurrentSession("The game stopped advancing safely. Choose another file to restart.");
    return;
  }
  try {
    scheduleGuestAudio(sampleCount, frameGeneration);
  } catch {
    disableAudioOutput();
  }
}

function scheduleFrame(frameGeneration) {
  if (sessionState !== "running" || frameGeneration !== generation) return;
  animationFrame = requestAnimationFrame((now) => {
    if (sessionState !== "running" || frameGeneration !== generation) return;
    if (now >= nextFrameAt) {
      advanceOneFrame(frameGeneration);
      nextFrameAt = now + FRAME_MS;
    }
    scheduleFrame(frameGeneration);
  });
}

function pauseSession(message = "Session paused.", hidden = false) {
  const wasStarting = pendingStart;
  if (sessionState !== "running" && !wasStarting) return;
  retireScheduledWork();
  sessionState = hidden ? "hidden" : "paused";
  if (wasStarting) {
    closeAudioOutput();
  } else if (audioContext?.state === "running") {
    void audioContext.suspend().catch(() => {});
  }
  updateControls();
  reflectAudioState();
  setStatus(message);
}

async function resumeAudioFromGesture() {
  if (sessionState !== "running") return;
  const resumeContext = audioContext;
  if (!resumeContext) return;
  const resumeGeneration = generation;
  try {
    await resumeContext.resume();
  } catch {
    // The visible state below comes from AudioContext.state, not the request.
  }
  if (resumeGeneration !== generation || sessionState !== "running") {
    if (audioContext === resumeContext && !pendingStart &&
        (sessionState === "paused" || sessionState === "hidden") && resumeContext.state === "running") {
      try { await resumeContext.suspend(); } catch {}
    }
    reflectAudioState();
    return;
  }
  reflectAudioState();
}

async function startOrResumeSession() {
  if (pendingStart || !runtimeReady || !hasLoadedContent || (sessionState !== "ready" && sessionState !== "paused" && sessionState !== "hidden")) return;
  const isResume = sessionState === "paused" || sessionState === "hidden";
  const startGeneration = retireScheduledWork();
  pendingStart = true;
  updateControls();

  if (!audioContext) {
    let candidate = null;
    try {
      candidate = new AudioContext({ sampleRate: 48_000 });
      const gain = candidate.createGain();
      gain.connect(candidate.destination);
      audioStateListener = reflectAudioState;
      candidate.addEventListener("statechange", audioStateListener);
      audioContext = candidate;
      audioGain = gain;
      audioUnavailable = false;
    } catch {
      if (candidate && candidate.state !== "closed") {
        void candidate.close().catch(() => {});
      }
      audioContext = null;
      audioGain = null;
      audioStateListener = null;
      audioUnavailable = true;
    }
  }
  if (audioContext) {
    try {
      await audioContext.resume();
    } catch {
      // Video and input remain available while audio reports its real state.
    }
  }
  if (startGeneration !== generation || !pendingStart || !hasLoadedContent) return;

  pendingStart = false;
  sessionState = "running";
  reflectAudioState();
  updateControls();
  setStatus(isResume ? "Session resumed." : "Session started.");
  nextFrameAt = performance.now();
  audioCursor = audioContext?.state === "running" ? audioContext.currentTime + 0.01 : 0;
  scheduleFrame(startGeneration);
}

function stopSession(message = "Emulator ready.", clearSelection = true) {
  selectionGeneration += 1;
  retireScheduledWork();
  sessionState = "empty";
  hasLoadedContent = false;
  let destroyed = true;
  if (module) {
    try {
      destroyed = module._lfweb_player_destroy() === 0;
    } catch {
      destroyed = false;
    }
  }
  if (!destroyed) {
    fatalError = true;
    sessionState = "failed";
    message = "The emulator could not stop safely. Reload this page to continue.";
    setFileError("The emulator could not stop safely. Reload this page before choosing another file.");
  }
  if (clearSelection) elements.file.value = "";
  if (destroyed) setFileError("");
  clearCanvas();
  closeAudioOutput();
  updateControls();
  reflectAudioState();
  setStatus(message);
  return destroyed;
}

async function loadSelectedFile() {
  const file = elements.file.files?.[0];
  if (!file) return;

  if (!stopSession("Loading the selected file…", false)) return;
  const selection = selectionGeneration;
  if (!runtimeReady || !module) {
    setFileError("The emulator is still preparing. Choose the file again when it is ready.");
    return;
  }
  if (!file.name.toLowerCase().endsWith(".a78") || file.size === 0 || file.size > MAX_CONTENT_BYTES) {
    setFileError("This file cannot be loaded as the API 7 NTSC profile. Choose another .a78 file and try again.");
    setStatus("The selected file was refused. Choose another .a78 file and try again.");
    elements.file.value = "";
    updateControls();
    return;
  }

  try {
    const bytes = new Uint8Array(await file.arrayBuffer());
    if (selection !== selectionGeneration) {
      bytes.fill(0);
      return;
    }
    if (bytes.length === 0 || bytes.length > MAX_CONTENT_BYTES) throw new Error("invalid content length");
    let pointer = 0;
    let loadResult = -1;
    try {
      pointer = module._malloc(bytes.length);
      if (pointer === 0) throw new Error("content staging unavailable");
      module.HEAPU8.set(bytes, pointer);
      loadResult = module._lfweb_player_load(pointer, bytes.length);
    } finally {
      if (pointer !== 0) {
        try {
          module.HEAPU8.fill(0, pointer, pointer + bytes.length);
        } finally {
          module._free(pointer);
        }
      }
      bytes.fill(0);
    }
    if (selection !== selectionGeneration) return;
    if (loadResult !== 0) {
      throw new Error("profile refused content");
    }
    hasLoadedContent = true;
    sessionState = "ready";
    setFileError("");
    setStatus("A78 selected. Start a session when the emulator is ready.");
    updateControls();
  } catch {
    if (selection !== selectionGeneration) return;
    let destroyed = false;
    try {
      destroyed = module._lfweb_player_destroy() === 0;
    } catch {
      destroyed = false;
    }
    if (!destroyed) fatalError = true;
    elements.file.value = "";
    setFileError(destroyed
      ? "This file cannot be loaded as the API 7 NTSC profile. Choose another .a78 file and try again."
      : "The emulator could not stop safely. Reload this page before choosing another file.");
    setStatus(destroyed
      ? "The selected file was refused. Choose another .a78 file and try again."
      : "The emulator could not stop safely. Reload this page to continue.");
    hasLoadedContent = false;
    sessionState = destroyed ? "empty" : "failed";
    updateControls();
  }
}

function handleGameKeyDown(event) {
  if (event.target !== elements.canvas || sessionState !== "running" ||
      event.altKey || event.ctrlKey || event.metaKey || event.shiftKey) return;
  const bit = KEY_BITS.get(event.code);
  if (bit === undefined) return;
  event.preventDefault();
  heldKeys.set(event.code, bit);
}

function handleGameKeyUp(event) {
  if (heldKeys.has(event.code)) {
    event.preventDefault();
    heldKeys.delete(event.code);
  }
}

elements.file.addEventListener("change", () => void loadSelectedFile());
elements.start.addEventListener("click", () => void startOrResumeSession());
elements.resume.addEventListener("click", () => void startOrResumeSession());
elements.pause.addEventListener("click", () => pauseSession("Session paused."));
elements.stop.addEventListener("click", () => stopSession());
elements.resumeAudio.addEventListener("click", () => void resumeAudioFromGesture());
elements.reset.addEventListener("click", () => { pendingConsoleSwitches |= INPUT.reset; });
elements.select.addEventListener("click", () => { pendingConsoleSwitches |= INPUT.select; });
elements.canvas.addEventListener("keydown", handleGameKeyDown);
elements.canvas.addEventListener("keyup", handleGameKeyUp);
elements.canvas.addEventListener("blur", () => {
  clearHeldKeys();
  pendingConsoleSwitches = 0;
});
window.addEventListener("blur", () => {
  clearHeldKeys();
  pendingConsoleSwitches = 0;
});
document.addEventListener("visibilitychange", () => {
  if (document.hidden) pauseSession("Session paused while this tab was hidden. Resume to continue.", true);
});
window.addEventListener("pagehide", () => {
  if (sessionState === "running" || pendingStart) pauseSession("Session paused while this tab was hidden. Resume to continue.", true);
});

clearCanvas();
reflectAudioState();
updateControls();
try {
  module = await createLibFuturoWebPlayer({ noInitialRun: false });
  if (module._lfweb_player_create() !== 0) throw new Error("profile mismatch");
  runtimeReady = true;
  setStatus("Emulator ready. Choose a local .a78 file to begin.");
  updateControls();
} catch {
  module = null;
  runtimeReady = false;
  fatalError = true;
  sessionState = "failed";
  setStatus("The emulator could not start. Reload the page and try again.");
  updateControls();
}
