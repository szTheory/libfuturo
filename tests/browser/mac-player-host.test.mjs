import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const PLAYER_SOURCE = await readFile(path.join(ROOT, "examples/web-player/player.mjs"), "utf8");

class FakeElement {
  constructor(selector) {
    this.selector = selector;
    this.hidden = false;
    this.disabled = false;
    this.textContent = "";
    this.files = [];
    this._value = "";
    this.width = 320;
    this.height = 242;
    this.listeners = new Map();
    this.image = null;
    this.context = {
      fillStyle: "",
      fillRect() {},
      putImageData: image => { this.image = image; },
    };
  }

  get value() { return this._value; }
  set value(value) {
    this._value = value;
    if (value === "") this.files = [];
  }

  getContext() { return this.context; }
  addEventListener(type, callback) {
    const callbacks = this.listeners.get(type) ?? [];
    callbacks.push(callback);
    this.listeners.set(type, callbacks);
  }
  removeEventListener(type, callback) {
    this.listeners.set(type, (this.listeners.get(type) ?? []).filter(item => item !== callback));
  }
  dispatch(type, event = {}) {
    const actual = { target: this, preventDefault() { this.defaultPrevented = true; }, ...event };
    for (const callback of this.listeners.get(type) ?? []) callback(actual);
    return actual;
  }
}

function makeModule({ throwAdvance = false, destroyResult = 0 } = {}) {
  const bytes = new Uint8Array(1_700_000);
  const calls = { loads: [], advances: [], destroys: 0, frees: [] };
  let nextPointer = 600_000;
  return {
    calls,
    HEAPU8: bytes,
    HEAP16: new Int16Array(bytes.buffer),
    _lfweb_player_create: () => 0,
    _lfweb_player_load(pointer, length) {
      calls.loads.push(Buffer.from(bytes.subarray(pointer, pointer + length)));
      return 0;
    },
    _lfweb_player_advance(buttons) {
      if (throwAdvance) throw new Error("guest trap");
      calls.advances.push(buttons);
      bytes.fill(0x20, 16, 16 + 320 * 242 * 4);
      return 801;
    },
    _lfweb_player_video_buffer: () => 16,
    _lfweb_player_audio_buffer: () => 1_400_000,
    _lfweb_player_destroy() { calls.destroys += 1; return destroyResult; },
    _malloc(length) {
      const pointer = nextPointer;
      nextPointer += length + 16;
      return pointer;
    },
    _free(pointer) { calls.frees.push(pointer); },
  };
}

class FakeImageData {
  constructor(data, width, height) { Object.assign(this, { data, width, height }); }
}

class FakeAudioContext {
  static instances = [];
  constructor(options) {
    this.options = options;
    this.state = "suspended";
    this.currentTime = 10;
    this.destination = {};
    this.listeners = new Map();
    this.sources = [];
    this.resumeCount = 0;
    this.gain = { connect() {} };
    FakeAudioContext.instances.push(this);
  }
  addEventListener(type, callback) {
    const callbacks = this.listeners.get(type) ?? [];
    callbacks.push(callback);
    this.listeners.set(type, callbacks);
  }
  removeEventListener(type, callback) {
    this.listeners.set(type, (this.listeners.get(type) ?? []).filter(item => item !== callback));
  }
  changeState(state) {
    this.state = state;
    for (const callback of this.listeners.get("statechange") ?? []) callback();
  }
  async resume() {
    this.resumeCount += 1;
    if (this.options.failResumeCount >= this.resumeCount) throw new Error("audio denied");
    this.changeState("running");
  }
  async suspend() { this.changeState("suspended"); }
  async close() { this.changeState("closed"); }
  createGain() { return this.gain; }
  createBuffer(_channels, length, sampleRate) {
    return { duration: length / sampleRate, getChannelData: () => new Float32Array(length) };
  }
  createBufferSource() {
    if (this.options.failSourceCreation) throw new Error("audio source unavailable");
    const source = {
      stopped: false,
      connect() {},
      disconnect() {},
      stop() { this.stopped = true; this.onended?.(); },
      start(when) { this.startedAt = when; },
    };
    this.sources.push(source);
    return source;
  }
}

function deferred() {
  let resolve;
  let reject;
  const promise = new Promise((yes, no) => { resolve = yes; reject = no; });
  return { promise, resolve, reject };
}

async function flushMicrotasks() {
  for (let index = 0; index < 8; index += 1) await Promise.resolve();
}

function makeHarness({ module = makeModule(), createModule, audioOptions = {} } = {}) {
  const elements = new Map();
  const documentListeners = new Map();
  const windowListeners = new Map();
  const frames = new Map();
  let nextFrameId = 1;
  let now = 1000;
  const document = {
    hidden: false,
    querySelector(selector) {
      if (!elements.has(selector)) elements.set(selector, new FakeElement(selector));
      return elements.get(selector);
    },
    addEventListener(type, callback) {
      const callbacks = documentListeners.get(type) ?? [];
      callbacks.push(callback);
      documentListeners.set(type, callbacks);
    },
  };
  const window = {
    addEventListener(type, callback) {
      const callbacks = windowListeners.get(type) ?? [];
      callbacks.push(callback);
      windowListeners.set(type, callbacks);
    },
  };
  const requestAnimationFrame = callback => {
    const id = nextFrameId++;
    frames.set(id, callback);
    return id;
  };
  const cancelAnimationFrame = id => frames.delete(id);
  const source = PLAYER_SOURCE.replace(
    'import createLibFuturoWebPlayer from "./player-wasm.mjs";',
    "const createLibFuturoWebPlayer = deps.createModule;",
  ) + `
return {
  get sessionState() { return sessionState; },
  get runtimeReady() { return runtimeReady; },
  get hasLoadedContent() { return hasLoadedContent; },
  get generation() { return generation; },
  get heldKeys() { return new Map(heldKeys); },
  get module() { return module; },
  elements,
  document,
  frames: deps.frames,
  fireDocument(type) { deps.fireDocument(type); },
  fireWindow(type) { deps.fireWindow(type); },
  runNextFrame(time = now + 20) {
    return deps.runNextFrame(time);
  },
};`;
  const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
  const run = new AsyncFunction(
    "deps", "document", "window", "ImageData", "requestAnimationFrame",
    "cancelAnimationFrame", "performance", "AudioContext", source,
  );
  const boot = run(
    {
      createModule: createModule ?? (async () => module),
      audioOptions,
      frames,
      fireDocument(type) { for (const callback of documentListeners.get(type) ?? []) callback(); },
      fireWindow(type) { for (const callback of windowListeners.get(type) ?? []) callback(); },
      runNextFrame(time) {
        now = time;
        const entry = frames.entries().next().value;
        if (!entry) return false;
        const [id, callback] = entry;
        frames.delete(id);
        callback(now);
        return true;
      },
    },
    document,
    window,
    FakeImageData,
    requestAnimationFrame,
    cancelAnimationFrame,
    { now: () => now },
    class extends FakeAudioContext {
      constructor(options) {
        if (audioOptions.failConstructor) throw new Error("audio context unavailable");
        super({ ...audioOptions, ...options });
      }
    },
  );
  return { boot, module, elements, frames, document };
}

async function readyHarness(options = {}) {
  const harness = makeHarness(options);
  const app = await harness.boot;
  await flushMicrotasks();
  return { ...harness, app };
}

async function selectFile(harness, file) {
  const input = harness.elements.get("#content-file");
  input.files = [file];
  input.value = `/fakepath/${file.name}`;
  input.dispatch("change");
  await flushMicrotasks();
}

function fakeFile(name, bytes, arrayBuffer = async () => Uint8Array.from(bytes).buffer) {
  return {
    name,
    size: bytes.length,
    arrayBuffer,
  };
}

test("runtime readiness gates file selection and content loading does not start audio", async () => {
  FakeAudioContext.instances = [];
  const pendingModule = deferred();
  const harness = makeHarness({ createModule: () => pendingModule.promise });
  await flushMicrotasks();
  const input = harness.elements.get("#content-file");
  assert.equal(input.disabled, true);
  assert.equal(harness.elements.get("#start-session").disabled, true);
  pendingModule.resolve(harness.module);
  const app = await harness.boot;
  await selectFile(harness, fakeFile("generated.a78", [1, 2, 3]));
  assert.equal(app.runtimeReady, true);
  assert.equal(app.sessionState, "ready");
  assert.equal(harness.module.calls.loads.length, 1);
  assert.equal(FakeAudioContext.instances.length, 0);
  assert.equal(harness.elements.get("#start-session").hidden, false);
});

test("unsupported file feedback is fixed, clears the selection, and leaves retry available", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness();
  const secretName = "private-location-bad-file.bin";
  await selectFile(harness, fakeFile(secretName, [1, 2]));
  const error = harness.elements.get("#file-error").textContent;
  assert.match(error, /Choose another \.a78/);
  assert.equal(error.includes(secretName), false);
  assert.equal(harness.elements.get("#content-file").value, "");
  assert.equal(harness.app.sessionState, "empty");
  assert.equal(FakeAudioContext.instances.length, 0);
  await selectFile(harness, fakeFile("retry.a78", [4, 5, 6]));
  assert.equal(harness.app.sessionState, "ready");
  assert.equal(harness.module.calls.loads.length, 1);
});

test("newer selection owns the guest when an earlier file read completes late", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness();
  const slow = deferred();
  const oldFile = fakeFile("old.a78", [1, 1], () => slow.promise);
  const input = harness.elements.get("#content-file");
  input.files = [oldFile];
  input.value = "/fakepath/old.a78";
  input.dispatch("change");
  await flushMicrotasks();
  await selectFile(harness, fakeFile("new.a78", [2, 2, 2]));
  slow.resolve(Uint8Array.from([1, 1]).buffer);
  await flushMicrotasks();
  assert.deepEqual(harness.module.calls.loads.map(bytes => [...bytes]), [[2, 2, 2]]);
  assert.equal(harness.app.sessionState, "ready");
  assert.deepEqual([...harness.module.HEAPU8.subarray(600_000, 600_003)], [0, 0, 0]);
});

test("focused keys and console buttons reach one frame, and pause releases work", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness();
  await selectFile(harness, fakeFile("generated.a78", [1]));
  const canvas = harness.elements.get("#playfield");
  const down = code => canvas.dispatch("keydown", { code, altKey: false, ctrlKey: false, metaKey: false });
  harness.elements.get("#start-session").dispatch("click");
  await flushMicrotasks();
  assert.equal(harness.app.sessionState, "running");
  assert.equal(FakeAudioContext.instances.length, 1);
  down("ArrowUp");
  down("KeyZ");
  down("KeyX");
  harness.elements.get("#reset-console").dispatch("click");
  harness.elements.get("#select-console").dispatch("click");
  assert.equal(harness.app.runNextFrame(2000), true);
  assert.equal(harness.module.calls.advances[0], 0x00030013);
  assert.equal(canvas.image.data[0], 0x20);
  assert.equal(FakeAudioContext.instances[0].sources.length, 1);

  harness.elements.get("#pause-session").dispatch("click");
  assert.equal(harness.app.sessionState, "paused");
  assert.equal(harness.app.heldKeys.size, 0);
  assert.equal(harness.frames.size, 0);
  assert.equal(FakeAudioContext.instances[0].sources[0].stopped, true);
  assert.equal(harness.elements.get("#resume-session").hidden, false);
});

test("hidden-page resume is explicit and key handling leaves Tab and modified shortcuts alone", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness();
  await selectFile(harness, fakeFile("generated.a78", [1]));
  harness.elements.get("#start-session").dispatch("click");
  await flushMicrotasks();
  const canvas = harness.elements.get("#playfield");
  const tab = canvas.dispatch("keydown", { code: "Tab", altKey: false, ctrlKey: false, metaKey: false });
  const modified = canvas.dispatch("keydown", { code: "KeyZ", altKey: true, ctrlKey: false, metaKey: false });
  assert.equal(tab.defaultPrevented, undefined);
  assert.equal(modified.defaultPrevented, undefined);
  harness.document.hidden = true;
  harness.app.fireDocument("visibilitychange");
  assert.equal(harness.app.sessionState, "hidden");
  assert.equal(harness.elements.get("#start-session").hidden, true);
  assert.equal(harness.elements.get("#resume-session").hidden, false);
  assert.equal(harness.frames.size, 0);
  assert.equal(FakeAudioContext.instances[0].sources.length, 0);
});

test("audio refusal reports actual suspension and a later gesture can resume it", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness({ audioOptions: { failResumeCount: 1 } });
  await selectFile(harness, fakeFile("generated.a78", [1]));
  harness.elements.get("#start-session").dispatch("click");
  await flushMicrotasks();
  assert.equal(harness.app.sessionState, "running");
  assert.equal(FakeAudioContext.instances[0].state, "suspended");
  assert.match(harness.elements.get("#audio-copy").textContent, /suspended/);
  assert.equal(harness.elements.get("#resume-audio").hidden, false);
  harness.elements.get("#resume-audio").dispatch("click");
  await flushMicrotasks();
  assert.equal(FakeAudioContext.instances[0].state, "running");
  assert.match(harness.elements.get("#audio-copy").textContent, /active/);
});

test("audio graph failure leaves guest video running and reports unavailable audio", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness({ audioOptions: { failSourceCreation: true } });
  await selectFile(harness, fakeFile("generated.a78", [1]));
  harness.elements.get("#start-session").dispatch("click");
  await flushMicrotasks();
  assert.equal(harness.app.runNextFrame(2000), true);
  assert.equal(harness.app.sessionState, "running");
  assert.equal(harness.elements.get("#playfield").image.data[0], 0x20);
  assert.match(harness.elements.get("#audio-copy").textContent, /unavailable/);
  assert.equal(FakeAudioContext.instances[0].state, "closed");
  assert.equal(harness.frames.size, 1);
});

test("guest failure pauses safely with fixed feedback and stops the frame loop", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness({ module: makeModule({ throwAdvance: true }) });
  await selectFile(harness, fakeFile("generated.a78", [1]));
  harness.elements.get("#start-session").dispatch("click");
  await flushMicrotasks();
  assert.equal(harness.app.runNextFrame(2000), true);
  assert.equal(harness.app.sessionState, "empty");
  assert.equal(harness.app.hasLoadedContent, false);
  assert.equal(harness.elements.get("#resume-session").hidden, true);
  assert.equal(harness.elements.get("#content-file").value, "");
  assert.match(harness.elements.get("#file-error").textContent, /Choose another \.a78/);
  assert.equal(harness.frames.size, 0);
});

test("Stop closes browser audio and leaves no running audio graph", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness();
  await selectFile(harness, fakeFile("generated.a78", [1]));
  harness.elements.get("#start-session").dispatch("click");
  await flushMicrotasks();
  assert.equal(FakeAudioContext.instances[0].state, "running");
  harness.elements.get("#stop-session").dispatch("click");
  await flushMicrotasks();
  assert.equal(FakeAudioContext.instances[0].state, "closed");
  assert.equal(harness.app.sessionState, "empty");
  assert.equal(harness.app.hasLoadedContent, false);
  assert.match(harness.elements.get("#audio-copy").textContent, /starts when you start/);
  assert.equal(harness.frames.size, 0);
});

test("destroy failure blocks retry instead of claiming cleanup succeeded", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness({ module: makeModule({ destroyResult: -1 }) });
  await selectFile(harness, fakeFile("generated.a78", [1]));
  assert.equal(harness.app.sessionState, "failed");
  assert.equal(harness.app.hasLoadedContent, false);
  assert.equal(harness.elements.get("#content-file").disabled, true);
  assert.match(harness.elements.get("#player-status").textContent, /could not stop safely/);
  assert.match(harness.elements.get("#file-error").textContent, /could not stop safely/);
  assert.equal(harness.module.calls.loads.length, 0);
});

test("unavailable AudioContext does not prevent video session startup", async () => {
  FakeAudioContext.instances = [];
  const harness = await readyHarness({ audioOptions: { failConstructor: true } });
  await selectFile(harness, fakeFile("generated.a78", [1]));
  harness.elements.get("#start-session").dispatch("click");
  await flushMicrotasks();
  assert.equal(harness.app.sessionState, "running");
  assert.equal(harness.app.runNextFrame(2000), true);
  assert.equal(harness.elements.get("#playfield").image.data[0], 0x20);
  assert.match(harness.elements.get("#audio-copy").textContent, /unavailable/);
});
