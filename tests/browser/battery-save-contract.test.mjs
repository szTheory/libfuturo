import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import path from "node:path";
import test from "node:test";
import vm from "node:vm";
import { webcrypto } from "node:crypto";
import { TextEncoder } from "node:util";

const root = process.cwd();
const html = readFileSync(path.join(root, "tests/web-consumer/consumer.html"), "utf8");
const hostSource = readFileSync(path.join(root, "tests/web-consumer/consumer-host.js"), "utf8");
const consumerCSource = readFileSync(path.join(root, "tests/web-consumer/consumer.c"), "utf8");
const savesSource = readFileSync(path.join(root, "tests/web-consumer/battery-saves.js"), "utf8");
const consumerCmakeSource = readFileSync(path.join(root, "tests/web-consumer/CMakeLists.txt"), "utf8");
const browserCdpSource = readFileSync(path.join(root, "tests/browser/cdp.mjs"), "utf8");
const palPaletteOracle = JSON.parse(readFileSync(
  path.join(root, "tests/browser/fixtures/muhtari-pal-v0.12.0-palette.json"), "utf8"));

class Element {
  constructor(id) {
    this.id = id;
    this.disabled = false;
    this.hidden = false;
    this.textContent = "";
    this.value = "";
    this.files = [];
    this.listeners = new Map();
    this.dataset = {};
    this._width = 320;
    this._height = 242;
    this.tabIndex = 0;
    this.imageAllocations = [];
    this.renderedImage = null;
    this.context = null;
  }

  get width() { return this._width; }
  set width(value) { this._width = value; this.renderedImage = null; }
  get height() { return this._height; }
  set height(value) { this._height = value; this.renderedImage = null; }

  addEventListener(name, callback) {
    const callbacks = this.listeners.get(name) ?? [];
    callbacks.push(callback);
    this.listeners.set(name, callbacks);
  }

  dispatch(name, event = {}) {
    for (const callback of this.listeners.get(name) ?? []) callback(event);
  }

  focus() {}

  getContext() {
    if (this.context) return this.context;
    const canvas = this;
    this.context = {
      createImageData(width, height) {
        const image = { width, height, data: new Uint8ClampedArray(width * height * 4) };
        canvas.imageAllocations.push({ width, height });
        return image;
      },
      putImageData(image) { canvas.renderedImage = image; },
      clearRect() { canvas.renderedImage?.data.fill(0); },
      getImageData() {
        return canvas.renderedImage ?? {
          width: canvas.width,
          height: canvas.height,
          data: new Uint8ClampedArray(canvas.width * canvas.height * 4),
        };
      },
    };
    return this.context;
  }
}

function makeIndexedDb(log) {
  const rows = new Map();
  const transactionEvents = [];
  const controls = {
    failNextOpen: false,
    forbidOpen: false,
    failNextPut: null,
    corruptNextReadback: false,
    corruptOnNextRead: false,
    holdNextWriteComplete: false,
    cloneReads: false,
    releaseWriteComplete: null,
  };
  let initialized = false;
  let openCalls = 0;
  let nextTransactionId = 1;
  const db = {
    objectStoreNames: { contains: name => name === "battery-saves" },
    createObjectStore() {},
    transaction(_name, mode) {
      const tx = {
        mode, error: null, pending: 0, settled: false, heldCompletion: false,
        id: nextTransactionId++, staged: [], abortOnFinish: false,
      };
      transactionEvents.push({ type: "begin", id: tx.id, mode });
      const finish = () => {
        if (tx.heldCompletion) return;
        if (!tx.settled && tx.pending === 0 && tx.abortOnFinish) {
          tx.settled = true;
          log.push("transaction-abort");
          transactionEvents.push({ type: "abort", id: tx.id });
          queueMicrotask(() => tx.onabort?.({ target: tx }));
        } else if (!tx.settled && tx.pending === 0) {
          if (mode === "readwrite" && controls.holdNextWriteComplete) {
            controls.holdNextWriteComplete = false;
            tx.heldCompletion = true;
            transactionEvents.push({ type: "hold", id: tx.id });
            controls.releaseWriteComplete = () => {
              controls.releaseWriteComplete = null;
              tx.heldCompletion = false;
              finish();
            };
            return;
          }
          tx.settled = true;
          if (mode === "readwrite") {
            for (const write of tx.staged) {
              if (write.kind === "put") rows.set(write.key, write.value);
              else rows.delete(write.key);
            }
            if (controls.corruptNextReadback) {
              controls.corruptNextReadback = false;
              controls.corruptOnNextRead = true;
            }
          }
          log.push("transaction-complete");
          transactionEvents.push({ type: "complete", id: tx.id });
          queueMicrotask(() => tx.oncomplete?.({ target: tx }));
        }
      };
      tx.objectStore = () => ({
        get(key) {
          log.push("get");
          transactionEvents.push({ type: "get", id: tx.id, key });
          const request = {};
          tx.pending += 1;
          queueMicrotask(() => {
            const staged = [...tx.staged].reverse().find(write => write.key === key);
            const stored = staged
              ? (staged.kind === "put" ? staged.value : undefined)
              : rows.get(key);
            request.result = controls.cloneReads && stored !== undefined
              ? structuredClone(stored)
              : stored;
            if (controls.corruptOnNextRead && request.result) {
              controls.corruptOnNextRead = false;
              request.result = structuredClone(request.result);
              request.result.payloadDigest = "sha256:readback-mismatch";
            }
            request.onsuccess?.({ target: request });
            tx.pending -= 1;
            setImmediate(finish);
          });
          return request;
        },
        put(row) {
          log.push("put");
          transactionEvents.push({ type: "put", id: tx.id, key: row.contentDigest });
          const request = {};
          const failure = controls.failNextPut;
          controls.failNextPut = null;
          tx.pending += 1;
          queueMicrotask(() => {
            if (failure === "quota" || failure === "write") {
              const error = new Error(`injected ${failure} fault`);
              error.name = failure === "quota" ? "QuotaExceededError" : "UnknownError";
              error.code = failure;
              request.error = error;
              tx.error = error;
              tx.abortOnFinish = true;
              request.onerror?.({ target: request });
              tx.pending -= 1;
              setImmediate(finish);
              return;
            }
            tx.staged.push({ kind: "put", key: row.contentDigest, value: structuredClone(row) });
            request.result = row.contentDigest;
            request.onsuccess?.({ target: request });
            tx.pending -= 1;
            if (failure === "abort") tx.abortOnFinish = true;
            setImmediate(finish);
          });
          return request;
        },
        delete(key) {
          log.push("delete");
          transactionEvents.push({ type: "delete", id: tx.id, key });
          const request = {};
          tx.pending += 1;
          queueMicrotask(() => {
            tx.staged.push({ kind: "delete", key });
            request.onsuccess?.({ target: request });
            tx.pending -= 1;
            setImmediate(finish);
          });
          return request;
        },
      });
      tx.abort = () => {
        tx.abortOnFinish = true;
        setImmediate(finish);
      };
      setImmediate(finish);
      return tx;
    },
    close() {},
  };
  const indexedDB = {
    rows,
    transactionEvents,
    get openCalls() { return openCalls; },
    get failNextOpen() { return controls.failNextOpen; },
    set failNextOpen(value) { controls.failNextOpen = value; },
    get forbidOpen() { return controls.forbidOpen; },
    set forbidOpen(value) { controls.forbidOpen = value; },
    get failNextPut() { return controls.failNextPut; },
    set failNextPut(value) { controls.failNextPut = value; },
    get corruptNextReadback() { return controls.corruptNextReadback; },
    set corruptNextReadback(value) { controls.corruptNextReadback = value; },
    get holdNextWriteComplete() { return controls.holdNextWriteComplete; },
    set holdNextWriteComplete(value) { controls.holdNextWriteComplete = value; },
    get cloneReads() { return controls.cloneReads; },
    set cloneReads(value) { controls.cloneReads = value; },
    releaseWriteComplete() { controls.releaseWriteComplete?.(); },
    open() {
      openCalls += 1;
      if (controls.forbidOpen) throw new Error("forbidden IndexedDB.open entry");
      const request = {};
      queueMicrotask(() => {
        if (indexedDB.failNextOpen) {
          indexedDB.failNextOpen = false;
          request.error = new Error("injected open failure");
          request.onerror?.({ target: request });
          return;
        }
        request.result = db;
        if (!initialized) {
          initialized = true;
          request.onupgradeneeded?.({ target: request });
        }
        request.onsuccess?.({ target: request });
      });
      return request;
    },
  };
  return indexedDB;
}

class FakeAudioContext {
  constructor({ sampleRate }, controls = null) {
    this.sampleRate = sampleRate;
    this.state = "suspended";
    this.currentTime = 0;
    this.destination = {};
    this.controls = controls;
    this.listeners = new Map();
    this.resumeCalls = 0;
    this.suspendCalls = 0;
    this.startedAudioTimes = [];
  }

  async resume() {
    this.resumeCalls += 1;
    if (this.controls?.holdNextResume) {
      this.controls.holdNextResume = false;
      this.controls.resumeStarted = true;
      await new Promise(resolve => { this.controls.releaseResume = resolve; });
    }
    this.state = "running";
    for (const listener of this.listeners.get("statechange") ?? []) listener();
  }
  async suspend() {
    this.suspendCalls += 1;
    this.state = "suspended";
    for (const listener of this.listeners.get("statechange") ?? []) listener();
  }
  addEventListener(name, listener) {
    const listeners = this.listeners.get(name) ?? [];
    listeners.push(listener);
    this.listeners.set(name, listeners);
  }
  createAnalyser() {
    return {
      fftSize: 0,
      connect() {},
      disconnect() {},
      getFloatTimeDomainData(values) { values.fill(0); },
    };
  }
  createBuffer(_channels, length, sampleRate) {
    const channel = new Float32Array(length);
    return {
      sampleRate,
      numberOfChannels: 1,
      length,
      duration: length / sampleRate,
      getChannelData: () => channel,
    };
  }
  createBufferSource() {
    return {
      connect() {},
      start: when => this.startedAudioTimes.push(when),
      stop() {},
      disconnect() {},
      onended: null,
    };
  }
}

function makeBridge(log, {
  generatedFixtureLoaded = true,
  audioSampleCount = null,
  videoPattern = false,
} = {}) {
  const heap = new Uint8Array(2_000_000);
  const mediaPointer = 1_200_000;
  const identityPointer = 1_240_000;
  const mediaIdentity = new TextEncoder().encode("muhtari-battery-v1\0");
  heap.set(mediaIdentity, identityPointer);
  const media = new Uint8Array(34_816);
  let loaded = false;
  let progress = 0;
  let generation = 0;
  let advanceCalls = 0;
  let contentLength = 0;
  let mediaIdentitySeeded = false;
  let importHadMediaIdentity = false;
  let importCalls = 0;
  let lastAudioOracleValid = false;
  let selectedProfileIndex = 0;
  let profileSelectCalls = 0;
  let profileVideoWidth = 320;
  let profileQueryCount = 0;
  let mediaCopyCalls = 0;
  const mediaApiCalls = new Map();
  let forbidUnsupportedMediaCalls = false;
  let destroyCalls = 0;
  let lastSampledButtons = 0;
  const inputCalls = [];
  const profiles = [
    {
      profileId: "muhtari-ntsc-v2", configurationId: "muhtari-ntsc-battery-diagnostic",
      height: 242, frameNumerator: 39375000, frameDenominator: 656711,
      maxAudioSamples: 801, inputMask: 0x000000f1, mediaSupported: true,
    },
    {
      profileId: "muhtari-pal-v1", configurationId: "muhtari-pal-joystick-default",
      height: 292, frameNumerator: 3546894, frameDenominator: 71051,
      maxAudioSamples: 962, inputMask: 0x0000f1f1, mediaSupported: false,
    },
  ];
  const stringPointers = new Map();
  let nextStringPointer = 1_600_000;
  const activeProfile = () => profiles[selectedProfileIndex];
  const enterMediaApi = name => {
    mediaApiCalls.set(name, (mediaApiCalls.get(name) ?? 0) + 1);
    log.push(`media-api:${name}`);
    if (forbidUnsupportedMediaCalls && !activeProfile().mediaSupported) {
      throw new Error(`forbidden PAL media API entry: ${name}`);
    }
  };
  const stringPointer = value => {
    if (!stringPointers.has(value)) {
      const pointer = nextStringPointer;
      nextStringPointer += value.length + 1;
      for (let index = 0; index < value.length; index += 1) heap[pointer + index] = value.charCodeAt(index);
      heap[pointer + value.length] = 0;
      stringPointers.set(value, pointer);
    }
    return stringPointers.get(value);
  };
  const palSampleCounts = [960, 962, 961, 962, 961, 962];
  const bridge = {
    HEAPU8: heap,
    HEAP16: new Int16Array(heap.buffer),
    UTF8ToString(pointer) {
      let value = "";
      while (heap[pointer] !== 0) value += String.fromCharCode(heap[pointer++]);
      return value;
    },
    _lfweb_profile_matches: () => { profileQueryCount += 1; return 1; },
    _lfweb_profile_query_count: () => profileQueryCount,
    _lfweb_select_profile(index) {
      profileSelectCalls += 1;
      log.push(`profile:${index}`);
      if (index !== 0 && index !== 1) return 2;
      if (index !== selectedProfileIndex) {
        selectedProfileIndex = index;
        loaded = false;
        progress = 0;
        generation = 0;
      }
      return 0;
    },
    _lfweb_selected_profile_index: () => selectedProfileIndex,
    _lfweb_profile_id: () => stringPointer(activeProfile().profileId),
    _lfweb_configuration_id: () => stringPointer(activeProfile().configurationId),
    _lfweb_core_id: () => stringPointer("muhtari"),
    _lfweb_core_build_id: () => stringPointer("muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a"),
    _lfweb_profile_api_revision: () => 8,
    _lfweb_profile_behavior_revision: () => 6,
    _lfweb_profile_video_format: () => 3,
    _lfweb_profile_video_width: () => profileVideoWidth,
    _lfweb_profile_video_height: () => activeProfile().height,
    _lfweb_profile_video_bytes_per_pixel: () => 1,
    _lfweb_profile_min_video_stride_bytes: () => 320,
    _lfweb_profile_frame_rate_numerator: () => activeProfile().frameNumerator,
    _lfweb_profile_frame_rate_denominator: () => activeProfile().frameDenominator,
    _lfweb_profile_audio_encoding: () => 1,
    _lfweb_profile_audio_layout: () => 1,
    _lfweb_profile_audio_rate_numerator: () => 48000,
    _lfweb_profile_audio_rate_denominator: () => 1,
    _lfweb_profile_audio_channels: () => 1,
    _lfweb_profile_input_mask: () => activeProfile().inputMask,
    _lfweb_profile_max_audio_samples: () => activeProfile().maxAudioSamples,
    _lfweb_profile_media_supported: () => Number(activeProfile().mediaSupported),
    _lfweb_profile_snapshot_supported: () => Number(selectedProfileIndex === 0),
    _lfweb_max_content_bytes: () => 1_048_704,
    _lfweb_content_buffer: () => 64,
    _lfweb_load_buffer(length) {
      contentLength = length;
      loaded = true;
      progress = 0;
      lastAudioOracleValid = false;
      mediaIdentitySeeded = false;
      importHadMediaIdentity = false;
      return 0;
    },
    _lfweb_content_loaded: () => Number(loaded),
    _lfweb_last_load_status: () => 0,
    _lfweb_fixture_size: () => 0,
    _lfweb_fixture_buffer: () => 32,
    _lfweb_progress: () => progress,
    _lfweb_advance_call_count: () => advanceCalls,
    _lfweb_advance_once(buttons = 0) {
      lastSampledButtons = buttons;
      lastAudioOracleValid = generatedFixtureLoaded && progress < 15;
      advanceCalls += 1;
      progress += 1;
      generation += 1;
      media[0] = generation & 255;
      if (videoPattern) {
        const pointer = 1_300_000;
        const length = 320 * activeProfile().height;
        for (let index = 0; index < length; index += 1) heap[pointer + index] = index & 255;
      }
      return 0;
    },
    _lfweb_output_valid: () => 1,
    _lfweb_last_sampled_buttons: () => lastSampledButtons,
    _lfweb_copy_media() {
      enterMediaApi("copy");
      mediaCopyCalls += 1;
      log.push("media-copy");
      if (!activeProfile().mediaSupported) return 2;
      heap.set(media, mediaPointer);
      mediaIdentitySeeded = true;
      return 0;
    },
    _lfweb_media_extent: () => { enterMediaApi("extent"); return media.length; },
    _lfweb_media_identity_buffer: () => { enterMediaApi("identity"); return identityPointer; },
    _lfweb_media_generation_low: () => { enterMediaApi("generation-low"); return generation; },
    _lfweb_media_generation_high: () => { enterMediaApi("generation-high"); return 0; },
    _lfweb_media_buffer: () => { enterMediaApi("buffer"); return mediaPointer; },
    _lfweb_import_media(pointer, extent) {
      importCalls += 1;
      enterMediaApi("import");
      log.push("import");
      importHadMediaIdentity = mediaIdentitySeeded;
      if (!mediaIdentitySeeded || extent !== media.length) return 2;
      media.set(heap.subarray(pointer, pointer + extent));
      generation = 0;
      return 0;
    },
    _lfweb_video_buffer: () => 1_300_000,
    _lfweb_loaded_generated_fixture: () => Number(generatedFixtureLoaded),
    _lfweb_audio_buffer: () => 1_400_000,
    _lfweb_set_input(buttons) { inputCalls.push(buttons); return 0; },
    _lfweb_destroy: () => { destroyCalls += 1; return 1; },
    _lfweb_last_load_status: () => 0,
    _lfweb_content_copy_count: () => 1,
    _lfweb_load_call_count: () => 1,
    _lfweb_instance_create_count: () => 1,
    _lfweb_destroy_call_count: () => destroyCalls,
    _lfweb_input_transition_count: () => 0,
    _lfweb_last_media_status: () => 0,
    _lfweb_last_advance_status: () => 0,
    _lfweb_audio_sample_count: () => audioSampleCount
      ? audioSampleCount(progress)
      : selectedProfileIndex === 1
        ? palSampleCounts[Math.min(progress - 1, palSampleCounts.length - 1)]
        : progress === 1 ? 54 : 801,
    _lfweb_audio_oracle_valid: () => Number(lastAudioOracleValid),
    _test_media_copy_calls: () => mediaCopyCalls,
    _test_media_api_calls: () => Object.fromEntries(mediaApiCalls),
    _test_forbid_unsupported_media_calls(value) { forbidUnsupportedMediaCalls = value; },
    _test_set_profile_video_width(value) { profileVideoWidth = value; },
    _test_destroy_calls: () => destroyCalls,
    _test_profile_select_calls: () => profileSelectCalls,
    _test_import_calls: () => importCalls,
    _test_input_calls: () => [...inputCalls],
  };
  Object.defineProperty(bridge, "_contentLength", { get: () => contentLength });
  Object.defineProperty(bridge, "_importHadMediaIdentity", { get: () => importHadMediaIdentity });
  return bridge;
}

function makeHarness(bridgeOptions = {}) {
  const log = [];
  const indexedDB = makeIndexedDb(log);
  const audioControls = {
    holdNextResume: false,
    resumeStarted: false,
    releaseResume: null,
    contexts: [],
  };
  const ids = ["profile-select", "pal-save-unavailable", "content-file", "start-session", "pause-session", "stop-session",
    "start-without-saving", "stop-warning", "empty-state", "status", "playfield", "result", "delete-save"];
  const elements = new Map(ids.map(id => [`#${id}`, new Element(id)]));
  elements.get("#delete-save").disabled = true;
  elements.get("#start-without-saving").hidden = true;
  elements.get("#profile-select").value = "0";
  const documentListeners = new Map();
  const document = {
    hidden: false,
    visibilityState: "visible",
    querySelector: selector => elements.get(selector) ?? null,
    addEventListener(name, callback) { documentListeners.set(name, callback); },
  };
  const windowListeners = new Map();
  const window = {
    indexedDB,
    crypto: webcrypto,
    confirmResult: true,
    confirmations: [],
    confirm(message) {
      this.confirmations.push(message);
      return this.confirmResult;
    },
    addEventListener(name, callback) { windowListeners.set(name, callback); },
    __libfuturoPageResults: {
      results: {
        positive: {
          profile: "muhtari-ntsc-v2",
          core: "muhtari",
          core_build: "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
          api: 8,
          behavior: 6,
          configuration: "muhtari-ntsc-battery-diagnostic",
          libfuturo_build: "libfuturo-fixture-build",
        },
      },
    },
  };
  const bridge = makeBridge(log, bridgeOptions);
  class HarnessAudioContext extends FakeAudioContext {
    constructor(options) {
      super(options, audioControls);
      audioControls.contexts.push(this);
    }
  }
  const animationFrames = new Map();
  let nextAnimationHandle = 1;
  const context = vm.createContext({
    window,
    document,
    Module: bridge,
    navigator: { userActivation: { isActive: true } },
    AudioContext: HarnessAudioContext,
    performance: { now: () => 1 },
    requestAnimationFrame: callback => {
      const handle = nextAnimationHandle++;
      animationFrames.set(handle, callback);
      return handle;
    },
    cancelAnimationFrame: handle => animationFrames.delete(handle),
    crypto: webcrypto,
    TextEncoder,
    Uint8Array,
    Uint8ClampedArray,
    Uint32Array,
    Float32Array,
    BigInt,
    Map,
    Set,
    Promise,
    console,
    queueMicrotask,
  });
  vm.runInContext(savesSource, context, { filename: "battery-saves.js" });
  vm.runInContext(hostSource, context, { filename: "consumer-host.js" });
  window.LibFuturoHost.initialize();
  function runFrame(timestampMs) {
    const next = animationFrames.entries().next().value;
    if (!next) return false;
    const [handle, callback] = next;
    animationFrames.delete(handle);
    callback(timestampMs);
    return true;
  }
  return { audioControls, bridge, document, elements, indexedDB, log, window, runFrame };
}

const settledSaveStatuses = new Set(["saved", "failed", "unavailable", "conflict", "uncertain"]);

async function waitForHost(harness, predicate, description) {
  for (let index = 0; index < 200; index += 1) {
    await new Promise(resolve => setTimeout(resolve, 2));
    const report = harness.window.LibFuturoHost.report();
    if (predicate(report)) return report;
  }
  assert.fail(`timed out waiting for ${description}: ${JSON.stringify(harness.window.LibFuturoHost.report())}`);
}

function chooseProfile(harness, index) {
  const selector = harness.elements.get("#profile-select");
  selector.value = String(index);
  selector.dispatch("change", { target: selector });
}

async function loadContent(harness, bytes = Uint8Array.of(1, 2, 3)) {
  beginContentSelection(harness, bytes);
  await waitForHost(harness, selectionFinished, "content selection");
}

function beginContentSelection(harness, bytes = Uint8Array.of(1, 2, 3)) {
  harness.elements.get("#content-file").files = [{
    size: bytes.length,
    async arrayBuffer() { return bytes.buffer.slice(bytes.byteOffset, bytes.byteOffset + bytes.byteLength); },
  }];
  harness.elements.get("#content-file").dispatch("change");
}

function selectionFinished(host) {
  return !host.file_read_pending;
}

function saveFinished(host) {
  return host.progress === 1 && !host.battery_save_write_in_flight &&
    settledSaveStatuses.has(host.battery_save_status);
}

async function sha256(bytes) {
  return Array.from(new Uint8Array(await webcrypto.subtle.digest("SHA-256", bytes)),
    value => value.toString(16).padStart(2, "0")).join("");
}

async function makeSavedRow(fileBytes, hostRevision = 5, mediaByte = 0x49) {
  const contentDigest = `sha256:${await sha256(fileBytes)}`;
  const payload = new Uint8Array(34_816).fill(mediaByte);
  return {
    contentDigest,
    row: {
      contentDigest,
      identity: {
        contentDigest,
        coreId: "muhtari",
        coreBuildId: "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
        libfuturoBuildId: "libfuturo-fixture-build",
        apiRevision: 8,
        behaviorRevision: 6,
        profileId: "muhtari-ntsc-v2",
        configurationId: "muhtari-ntsc-battery-diagnostic",
        mediaIdentity: "muhtari-battery-v1",
        mediaExtentBytes: 34_816,
        envelopeVersion: 1,
      },
      envelopeVersion: 1,
      hostRevision,
      payload,
      payloadDigest: await sha256(payload),
    },
  };
}

test("pausing does not discard a pending committed battery save acknowledgement", async () => {
  const harness = makeHarness();
  let resolveWrite;
  const createStore = harness.window.LibFuturoBatterySaves.createStore;
  harness.window.LibFuturoBatterySaves.createStore = (...args) => {
    const store = Reflect.apply(createStore, harness.window.LibFuturoBatterySaves, args);
    store.replace = () => new Promise(resolve => { resolveWrite = resolve; });
    return store;
  };
  await loadContent(harness);

  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness,
    host => host.progress === 1 && host.battery_save_write_in_flight,
    "pending save at first guest frame");
  assert.equal(typeof resolveWrite, "function");

  harness.elements.get("#pause-session").dispatch("click");
  assert.equal(harness.window.LibFuturoHost.report().paused, true);
  resolveWrite({ status: "saved", revision: 1 });

  await waitForHost(harness,
    host => !host.battery_save_write_in_flight && host.battery_save_status === "saved",
    "save acknowledgement after pause");
  const settled = harness.window.LibFuturoHost.report();
  assert.equal(settled.battery_save_acknowledged_revision, 1);
  assert.equal(settled.battery_save_present, true);
});

test("matching save restores before Start and changed media is acknowledged after readback", async () => {
  assert.ok(/battery-saves\.js/.test(html), "consumer page must load the battery save module");
  const harness = makeHarness();
  const file = { size: 3, async arrayBuffer() { return Uint8Array.of(1, 2, 3).buffer; } };
  harness.elements.get("#content-file").files = [file];

  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "fresh selection lookup");

  assert.equal(harness.elements.get("#start-session").disabled, false);
  assert.ok(harness.log.includes("get"), "selection must query IndexedDB before Start is enabled");
  const selectionComplete = harness.log.indexOf("transaction-complete");
  assert.ok(selectionComplete >= 0, "lookup transaction must complete before selection settles");
  assert.equal(harness.bridge._lfweb_advance_call_count(), 0,
    "selection and restore must not advance guest time");

  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, saveFinished, "changed-generation save");

  assert.equal(harness.bridge._lfweb_advance_call_count(), 1);
  assert.ok(harness.log.lastIndexOf("transaction-complete") > selectionComplete,
    `write and readback transactions should complete after selection: ${JSON.stringify(harness.log)}`);
  assert.equal(harness.log.filter(item => item === "put").length, 1,
    "one changed generation should queue one replacement");
  const finalComplete = harness.log.lastIndexOf("transaction-complete");
  assert.ok(finalComplete >= 0);
  assert.match(harness.elements.get("#status").textContent, /saved/i,
    "the UI acknowledges only after the store's readback transaction completes");
  assert.equal(harness.bridge._contentLength, 3);
});

test("selected PAL host renders the release raster and bypasses every storage entry", async () => {
  const palCounts = [960, 962, 961, 962, 961, 962];
  const harness = makeHarness({
    generatedFixtureLoaded: true,
    videoPattern: true,
    audioSampleCount: progress => palCounts[Math.min(progress - 1, palCounts.length - 1)],
  });
  const selector = harness.elements.get("#profile-select");
  assert.ok(selector, "the page has an explicit profile selector");
  assert.equal(selector.value, "0", "NTSC is the initial profile");
  selector.value = "1";
  selector.dispatch("change", { target: selector });
  assert.equal(harness.bridge._lfweb_selected_profile_index(), 1,
    "the native selector enters the public PAL profile bridge");
  harness.bridge._test_forbid_unsupported_media_calls(true);
  harness.indexedDB.forbidOpen = true;

  let digestCalls = 0;
  harness.window.LibFuturoBatterySaves.digestContent = (...args) => {
    digestCalls += 1;
    throw new Error("forbidden PAL content identity digest");
  };
  let storeFactoryCalls = 0;
  harness.window.LibFuturoBatterySaves.createStore = () => {
    storeFactoryCalls += 1;
    throw new Error("forbidden PAL save store creation");
  };
  let fileSizeReads = 0;
  let fileBytesReads = 0;
  const bytes = Uint8Array.of(1, 2, 3, 4);
  const file = {
    get size() { fileSizeReads += 1; return bytes.length; },
    async arrayBuffer() { fileBytesReads += 1; return bytes.buffer; },
  };
  harness.elements.get("#content-file").files = [file];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "PAL file selection");
  assert.equal(fileSizeReads, 2);
  assert.equal(fileBytesReads, 1);
  assert.equal(harness.indexedDB.openCalls, 0);
  assert.equal(digestCalls, 0);
  assert.equal(storeFactoryCalls, 0);
  assert.equal(harness.bridge._test_media_copy_calls(), 0);
  assert.deepEqual(harness.bridge._test_media_api_calls(), {});
  assert.equal(harness.elements.get("#delete-save").disabled, true);
  assert.match(harness.elements.get("#pal-save-unavailable").textContent, /battery saves are unavailable for PAL/i);

  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, host => host.started && host.progress === 1, "first PAL guest frame");
  const canvas = harness.elements.get("#playfield");
  assert.equal(canvas.width, 320);
  assert.equal(canvas.height, 292);
  assert.equal(canvas.imageAllocations.at(-1).width, 320);
  assert.equal(canvas.imageAllocations.at(-1).height, 292);
  const rgba = harness.window.LibFuturoHost.canvasPixels();
  assert.equal(rgba.length, 320 * 292 * 4, "the complete active raster is painted");
  for (let index = 0; index < 256; index += 1) {
    const rgb = palPaletteOracle.rgb[index];
    const at = index * 4;
    assert.deepEqual(Array.from(rgba.slice(at, at + 4)), [(rgb >>> 16) & 255, (rgb >>> 8) & 255, rgb & 255, 255],
      `PAL palette index ${index} must match the independent release oracle`);
  }
  const finalPixel = rgba.length - 4;
  const finalRgb = palPaletteOracle.rgb[(320 * 292 - 1) & 255];
  assert.deepEqual(Array.from(rgba.slice(finalPixel)), [(finalRgb >>> 16) & 255, (finalRgb >>> 8) & 255, finalRgb & 255, 255],
    "the final raster pixel is rendered through the PAL table");

  for (const timestamp of [0, 25, 50, 75, 100]) assert.equal(harness.runFrame(timestamp), true);
  const report = harness.window.LibFuturoHost.report();
  assert.equal(report.progress, 6);
  assert.deepEqual(Array.from(report.audio_buffer_history.slice(0, 6), frame => frame.length), palCounts);
  assert.ok(report.audio_queue_peak_frames <= 4);
  assert.ok(report.audio_queue_peak_samples <= 4 * 962);
  const playfield = harness.elements.get("#playfield");
  playfield.dispatch("keydown", { key: "ArrowDown", repeat: false, preventDefault() {} });
  assert.deepEqual(harness.bridge._test_input_calls(), [], "unsupported PAL browser keys are ignored");
  playfield.dispatch("keydown", { key: "ArrowUp", repeat: false, preventDefault() {} });
  assert.deepEqual(harness.bridge._test_input_calls(), [0x10], "the offered PAL joystick subset remains usable");
  assert.equal(harness.window.LibFuturoHost.failNextFrameForTest(), true);
  assert.equal(harness.runFrame(125), true);
  await waitForHost(harness, host => host.runtime_error, "PAL runtime error path");
  harness.elements.get("#stop-session").dispatch("click");
  assert.equal(harness.window.LibFuturoHost.report().stopped, true);
  assert.equal(harness.indexedDB.openCalls, 0);
  assert.equal(digestCalls, 0);
  assert.equal(storeFactoryCalls, 0);
  assert.equal(harness.bridge._test_media_copy_calls(), 0);
  assert.deepEqual(harness.bridge._test_media_api_calls(), {});
  assert.equal(harness.indexedDB.transactionEvents.length, 0);
});

test("profile validation reports the failed field without exposing descriptor values", () => {
  const harness = makeHarness();
  harness.bridge.UTF8ToString = () => "";
  assert.throws(() => harness.window.LibFuturoHost.initialize(), /exact profile is unavailable/);
  const report = harness.window.LibFuturoHost.report();
  assert.equal(report.profile_validation_failure, "descriptor:profileId");
  assert.equal(Object.hasOwn(report, "profile_validation_value"), false);
});

test("NTSC core snapshot metadata does not add browser snapshot operations", () => {
  const harness = makeHarness();
  assert.equal(harness.bridge._lfweb_profile_snapshot_supported(), 1);
  assert.equal(typeof harness.window.LibFuturoHost.snapshot, "undefined");
  assert.equal(typeof harness.window.LibFuturoHost.restoreSnapshot, "undefined");
});

test("invalid public metadata is rejected before file properties or guest work", async () => {
  const harness = makeHarness();
  harness.bridge._test_set_profile_video_width(321);
  let sizeReads = 0;
  let byteReads = 0;
  harness.elements.get("#content-file").files = [{
    get size() { sizeReads += 1; throw new Error("File.size must stay unread"); },
    async arrayBuffer() { byteReads += 1; throw new Error("file bytes must stay unread"); },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "rejected descriptor selection");
  assert.equal(sizeReads, 0);
  assert.equal(byteReads, 0);
  assert.equal(harness.bridge._lfweb_advance_call_count(), 0);
  assert.equal(harness.window.LibFuturoHost.report().last_selection, "profile-refused");
});

test("default NTSC keeps the previous warm palette output", async () => {
  const harness = makeHarness({ videoPattern: true });
  harness.elements.get("#content-file").files = [{
    size: 3,
    async arrayBuffer() { return Uint8Array.of(1, 2, 3).buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "NTSC color regression file selection");
  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, host => host.started && host.progress === 1, "NTSC color regression first frame");
  const rgba = harness.window.LibFuturoHost.canvasPixels();
  for (const [index, rgb] of [[0, 0x000000], [1, 0x1e1e1e], [2, 0x333333], [16, 0x271500], [255, 0xffef93]]) {
    const at = index * 4;
    assert.deepEqual(Array.from(rgba.slice(at, at + 4)), [rgb >>> 16, (rgb >>> 8) & 255, rgb & 255, 255],
      `NTSC palette index ${index} remains unchanged`);
  }
});

test("PAL keeps rational no-catch-up cadence and accepts the active audio maximum", async () => {
  const scheduler = makeHarness();
  const selector = scheduler.elements.get("#profile-select");
  selector.value = "1";
  selector.dispatch("change", { target: selector });
  const probe = scheduler.window.LibFuturoHost.schedulerProbe();
  assert.deepEqual(Array.from(probe.due), [true, false, false, false, true]);
  assert.equal(probe.sixty_hz_advances, 50, "PAL phase carry tracks 3,546,894/71,051 at 60 Hz observations");
  assert.equal(probe.delayed_once, true);
  assert.equal(probe.delayed_next_due, false, "an overdue callback does not trigger catch-up work");

  const valid = makeHarness({ generatedFixtureLoaded: false, audioSampleCount: () => 962 });
  const validSelector = valid.elements.get("#profile-select");
  validSelector.value = "1";
  validSelector.dispatch("change", { target: validSelector });
  valid.elements.get("#content-file").files = [{
    size: 3,
    async arrayBuffer() { return Uint8Array.of(1, 2, 3).buffer; },
  }];
  valid.elements.get("#content-file").dispatch("change");
  await waitForHost(valid, selectionFinished, "generic PAL maximum selection");
  valid.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(valid, host => host.started && host.progress === 1, "962-sample PAL frame");
  assert.equal(valid.window.LibFuturoHost.report().audio_buffer_history[0].length, 962);

  const overflow = makeHarness({ generatedFixtureLoaded: false, audioSampleCount: () => 963 });
  const overflowSelector = overflow.elements.get("#profile-select");
  overflowSelector.value = "1";
  overflowSelector.dispatch("change", { target: overflowSelector });
  overflow.elements.get("#content-file").files = [{
    size: 3,
    async arrayBuffer() { return Uint8Array.of(1, 2, 3).buffer; },
  }];
  overflow.elements.get("#content-file").dispatch("change");
  await waitForHost(overflow, selectionFinished, "generic PAL overflow selection");
  overflow.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(overflow,
    host => host.lifecycle.includes("start-failed"), "963-sample PAL bound refusal");
  assert.equal(overflow.window.LibFuturoHost.report().started, false);
});

test("profile changes require a stopped guest and discard loaded or stopped session state", async () => {
  const ready = makeHarness({ generatedFixtureLoaded: false });
  await loadContent(ready);
  const selectCalls = ready.bridge._test_profile_select_calls();
  const destroysBeforeSameProfile = ready.bridge._test_destroy_calls();
  chooseProfile(ready, 0);
  assert.equal(ready.bridge._test_profile_select_calls(), selectCalls,
    "same-profile selection does not reconfigure the bridge");
  assert.equal(ready.bridge._test_destroy_calls(), destroysBeforeSameProfile,
    "same-profile selection retains the loaded guest");
  chooseProfile(ready, 1);
  assert.equal(ready.bridge._test_destroy_calls(), destroysBeforeSameProfile + 1,
    "a loaded old instance is destroyed exactly once");
  assert.equal(ready.bridge._lfweb_selected_profile_index(), 1);
  assert.equal(ready.elements.get("#content-file").value, "");
  assert.equal(ready.window.LibFuturoHost.report().content_loaded, false);
  assert.equal(ready.window.LibFuturoHost.report().battery_save_acknowledged_revision, 0);
  assert.equal(ready.elements.get("#playfield").height, 292);
  chooseProfile(ready, 0);
  assert.equal(ready.bridge._test_destroy_calls(), destroysBeforeSameProfile + 1,
    "returning to NTSC without a loaded guest does not destroy twice");
  ready.elements.get("#start-session").dispatch("click", { isTrusted: true });
  assert.equal(ready.window.LibFuturoHost.report().started, false,
    "every profile change requires a new content selection");

  const stopped = makeHarness({ generatedFixtureLoaded: false });
  await loadContent(stopped);
  stopped.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(stopped, host => host.started && host.progress === 1, "stopped-transition first frame");
  assert.equal(stopped.elements.get("#profile-select").disabled, true);
  chooseProfile(stopped, 1);
  assert.equal(stopped.bridge._lfweb_selected_profile_index(), 0,
    "a synthetic running-state change cannot change the bridge profile");
  assert.equal(stopped.elements.get("#profile-select").value, "0");
  stopped.elements.get("#pause-session").dispatch("click");
  assert.equal(stopped.window.LibFuturoHost.report().paused, true);
  assert.equal(stopped.elements.get("#profile-select").disabled, true);
  chooseProfile(stopped, 1);
  assert.equal(stopped.bridge._lfweb_selected_profile_index(), 0,
    "a synthetic paused-state change cannot change the bridge profile");
  stopped.elements.get("#stop-session").dispatch("click");
  const destroyedAtStop = stopped.bridge._test_destroy_calls();
  chooseProfile(stopped, 1);
  assert.equal(stopped.bridge._test_destroy_calls(), destroyedAtStop,
    "switching after Stop does not destroy the already-destroyed guest");
  assert.equal(stopped.window.LibFuturoHost.report().content_loaded, false);
  assert.equal(stopped.elements.get("#profile-select").disabled, false);
});

test("profile change invalidates an unresolved file read before it can load content", async () => {
  const harness = makeHarness();
  const bytes = Uint8Array.of(9, 8, 7);
  let readStarted = false;
  let releaseRead;
  harness.elements.get("#content-file").files = [{
    size: bytes.length,
    arrayBuffer() {
      readStarted = true;
      return new Promise(resolve => { releaseRead = () => resolve(bytes.buffer); });
    },
  }];
  harness.elements.get("#content-file").dispatch("change");
  for (let index = 0; index < 200 && !readStarted; index += 1) {
    await new Promise(resolve => setTimeout(resolve, 2));
  }
  assert.equal(readStarted, true, "the test holds an actual File.arrayBuffer operation");
  chooseProfile(harness, 1);
  releaseRead();
  await waitForHost(harness, selectionFinished, "stale file read completion");
  assert.equal(harness.bridge._lfweb_selected_profile_index(), 1);
  assert.equal(harness.bridge._lfweb_content_loaded(), 0);
  assert.equal(harness.bridge._lfweb_advance_call_count(), 0);
  assert.equal(harness.window.LibFuturoHost.report().last_selection, "profile-changed");
});

test("rejected metadata retains ownership so the prior loaded guest is destroyed on switch", async () => {
  const harness = makeHarness({ generatedFixtureLoaded: false });
  await loadContent(harness);
  harness.bridge._test_set_profile_video_width(321);
  beginContentSelection(harness, Uint8Array.of(6, 5, 4));
  await waitForHost(harness, selectionFinished, "invalid replacement metadata");
  assert.equal(harness.window.LibFuturoHost.report().last_selection, "profile-refused");
  assert.equal(harness.bridge._test_destroy_calls(), 0,
    "refusing a file must not pretend the still-loaded C guest was destroyed");
  harness.bridge._test_set_profile_video_width(320);
  chooseProfile(harness, 1);
  assert.equal(harness.bridge._test_destroy_calls(), 1,
    "profile cleanup still owns and destroys the prior loaded guest exactly once");
});

test("NTSC to PAL round trip starts with fresh profile cadence and audio state", async () => {
  const harness = makeHarness({ generatedFixtureLoaded: false });
  await loadContent(harness);
  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, host => host.started && host.progress === 1, "NTSC round-trip first frame");
  assert.equal(harness.window.LibFuturoHost.report().audio_buffer_history[0].length, 54);
  harness.audioControls.contexts.at(-1).currentTime = 10;
  harness.elements.get("#stop-session").dispatch("click");
  chooseProfile(harness, 1);
  assert.equal(harness.window.LibFuturoHost.report().audio_buffer_history.length, 0,
    "profile change clears old NTSC sample history");
  assert.equal(harness.window.LibFuturoHost.report().audio_queue_frames, 0,
    "profile change retires the old queued audio sources");
  await loadContent(harness, Uint8Array.of(3, 2, 1));
  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, host => host.started && host.progress === 1, "fresh PAL first frame");
  assert.equal(harness.window.LibFuturoHost.report().audio_buffer_history[0].length, 960,
    "a PAL round trip begins at its first rational audio interval");
  assert.equal(harness.audioControls.contexts.at(-1).startedAudioTimes[0], 0,
    "new profile audio starts from its new context clock, not the retired context time");
  assert.equal(harness.window.LibFuturoHost.report().active_frame_rate_numerator, 3546894);
  assert.equal(harness.window.LibFuturoHost.report().active_frame_rate_denominator, 71051);
});

test("stale content digest cannot create an NTSC store after a PAL switch", async () => {
  const harness = makeHarness();
  let digestStarted = false;
  let releaseDigest;
  let storeCreations = 0;
  harness.window.LibFuturoBatterySaves.digestContent = () => {
    digestStarted = true;
    return new Promise(resolve => { releaseDigest = () => resolve("sha256:held-old-ntsc-digest"); });
  };
  harness.window.LibFuturoBatterySaves.createStore = () => {
    storeCreations += 1;
    throw new Error("stale digest must not create storage");
  };
  beginContentSelection(harness);
  for (let index = 0; index < 200 && !digestStarted; index += 1) {
    await new Promise(resolve => setTimeout(resolve, 2));
  }
  assert.equal(digestStarted, true, "the NTSC identity digest is held at its asynchronous boundary");
  chooseProfile(harness, 1);
  releaseDigest();
  await new Promise(resolve => setTimeout(resolve, 5));
  assert.equal(harness.bridge._lfweb_selected_profile_index(), 1);
  assert.equal(harness.bridge._test_destroy_calls(), 1);
  assert.equal(harness.indexedDB.openCalls, 0);
  assert.equal(storeCreations, 0);
  assert.equal(harness.window.LibFuturoHost.report().content_loaded, false);
});

test("stale restore validation cannot import old NTSC media into the selected PAL profile", async () => {
  const harness = makeHarness();
  const bytes = Uint8Array.of(4, 5, 6);
  const saved = await makeSavedRow(bytes);
  let validateStarted = false;
  let releaseValidation;
  let storeCreations = 0;
  harness.window.LibFuturoBatterySaves.createStore = () => {
    storeCreations += 1;
    return {
      async lookup() { return saved.row; },
      validate() {
        validateStarted = true;
        return new Promise(resolve => { releaseValidation = () => resolve(true); });
      },
    };
  };
  beginContentSelection(harness, bytes);
  for (let index = 0; index < 200 && !validateStarted; index += 1) {
    await new Promise(resolve => setTimeout(resolve, 2));
  }
  assert.equal(validateStarted, true, "the restore payload validation is held");
  chooseProfile(harness, 1);
  const mediaApiCallsAfterSwitch = harness.bridge._test_media_api_calls();
  releaseValidation();
  await new Promise(resolve => setTimeout(resolve, 5));
  assert.equal(harness.bridge._lfweb_selected_profile_index(), 1);
  assert.equal(harness.bridge._test_import_calls(), 0,
    "old restore bytes never enter the new profile");
  assert.equal(harness.bridge._test_destroy_calls(), 1);
  assert.equal(harness.indexedDB.openCalls, 0);
  assert.deepEqual(harness.bridge._test_media_api_calls(), mediaApiCallsAfterSwitch,
    "the stale restore continuation enters no media API after the switch");
  assert.equal(storeCreations, 1);
  assert.equal(harness.window.LibFuturoHost.report().battery_save_status, "unavailable");
});

test("a pending AudioContext resume cannot start the old guest after profile change", async () => {
  const harness = makeHarness({ generatedFixtureLoaded: false });
  await loadContent(harness);
  harness.audioControls.holdNextResume = true;
  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  for (let index = 0; index < 200 && !harness.audioControls.resumeStarted; index += 1) {
    await new Promise(resolve => setTimeout(resolve, 2));
  }
  assert.equal(harness.audioControls.resumeStarted, true, "audio resume is held before guest start");
  const oldAudio = harness.audioControls.contexts[0];
  chooseProfile(harness, 1);
  harness.audioControls.releaseResume();
  for (let index = 0; index < 200 && oldAudio.state !== "running"; index += 1) {
    await new Promise(resolve => setTimeout(resolve, 2));
  }
  assert.equal(harness.window.LibFuturoHost.report().started, false);
  assert.equal(harness.bridge._lfweb_advance_call_count(), 0);
  assert.equal(oldAudio.state, "suspended",
    "the stale resume is retired after its promise settles");
  assert.equal(harness.window.LibFuturoHost.report().audio_context_state, "none",
    "the old context is detached from the new profile session");
  assert.equal(harness.window.LibFuturoHost.report().audio_resume_pending, false);
});

test("late NTSC save completion cannot acknowledge or clear the new PAL state", async () => {
  const harness = makeHarness({ generatedFixtureLoaded: false });
  await loadContent(harness);
  harness.indexedDB.holdNextWriteComplete = true;
  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness,
    host => host.battery_save_write_in_flight && harness.indexedDB.transactionEvents.some(event => event.type === "hold"),
    "held NTSC save transaction");
  harness.elements.get("#stop-session").dispatch("click");
  chooseProfile(harness, 1);
  assert.equal(harness.window.LibFuturoHost.report().battery_save_status, "unavailable");
  assert.equal(harness.window.LibFuturoHost.report().battery_save_acknowledged_revision, 0);
  const opensAfterSwitch = harness.indexedDB.openCalls;
  const eventsAtSwitch = harness.indexedDB.transactionEvents.length;
  harness.indexedDB.releaseWriteComplete();
  const heldWrite = harness.indexedDB.transactionEvents.find(event => event.type === "hold");
  for (let index = 0; index < 200 && !harness.indexedDB.transactionEvents.some(
    event => event.type === "complete" && event.id === heldWrite?.id,
  ); index += 1) {
    await new Promise(resolve => setTimeout(resolve, 2));
  }
  await new Promise(resolve => setTimeout(resolve, 25));
  const report = harness.window.LibFuturoHost.report();
  assert.equal(report.active_profile_id, "muhtari-pal-v1");
  assert.equal(report.battery_save_status, "unavailable");
  assert.equal(report.battery_save_acknowledged_revision, 0);
  assert.equal(report.battery_save_write_in_flight, false);
  const completionEvents = harness.indexedDB.transactionEvents.slice(eventsAtSwitch);
  assert.ok(harness.indexedDB.openCalls >= opensAfterSwitch,
    "a write already underway may finish its own required fresh readback");
  assert.equal(completionEvents.some(event => event.type === "put" || event.type === "delete"), false,
    "the old completion starts no further mutating storage work");
  assert.equal(completionEvents.filter(event => event.type === "begin").every(event => event.mode === "readonly"), true,
    "only the in-flight replacement's readback can begin after the switch");
  assert.equal(harness.indexedDB.rows.size, 1,
    "the already committed NTSC row is preserved by PAL cleanup");
});

test("generated-fixture PCM oracle is selected by exact bytes and reset on each load", () => {
  assert.match(consumerCSource, /g_loaded_generated_fixture\s*=\s*0;/,
    "every load clears the prior generated-fixture decision");
  assert.match(consumerCSource,
    /content_bytes\s*==\s*fixture_bytes\s*&&\s*memcmp\(g_content,\s*g_fixture,\s*fixture_bytes\)\s*==\s*0/,
    "only a byte-for-byte match to the generated fixture enables its PCM oracle");
  assert.match(consumerCSource,
    /if\s*\(g_loaded_generated_fixture\s*!=\s*0\)[\s\S]*?lf_muhtari_oracle_pcm_matches/,
    "the frozen PCM digest check is limited to the generated fixture");
  assert.match(consumerCSource,
    /if\s*\(g_progress\s*<\s*LF_MUHTARI_ORACLE_FRAME_COUNT\)[\s\S]*?lf_muhtari_oracle_pcm_matches\([\s\S]*?g_audio_oracle_valid\s*=\s*1;/,
    "only frames that actually pass the frozen digest are marked oracle-verified");
  assert.equal((consumerCSource.match(/g_audio_oracle_valid\s*=\s*1;/g) ?? []).length, 1,
    "the consumer cannot mark generic or out-of-range frames oracle-verified");
  assert.match(consumerCSource, /lfweb_last_audio_sample_count/,
    "the most recent produced sample count remains available when the oracle refuses a frame");
  assert.match(hostSource,
    /const generatedFixture = Module\._lfweb_loaded_generated_fixture\(\) === 1/,
    "browser sample-count policy follows the same exact C fixture identity");
  assert.match(hostSource,
    /const oracleRequired = audioOracleRequired\(frameIndex, generatedFixture\)/,
    "the host requires oracle evidence only for the generated fixture's frozen frames");
  assert.match(hostSource,
    /if\s*\(state\.audioOracleLastValid\)\s*state\.audioOracleFramesVerified\s*\+=\s*1/,
    "the reported verified-frame count counts oracle-checked frames only");
});

test("destroy clears per-session audio and generated-fixture diagnostics", () => {
  const destroy = consumerCSource.match(
    /EMSCRIPTEN_KEEPALIVE int lfweb_destroy\(void\) \{([\s\S]*?)\n\}/,
  )?.[1];
  const cleanup = consumerCSource.match(
    /static void clear_profile_session_data\(void\) \{([\s\S]*?)\n\}/,
  )?.[1];
  assert.ok(destroy, "consumer destroy implementation exists");
  assert.ok(cleanup, "shared profile/session cleanup exists");
  assert.match(destroy, /clear_profile_session_data\(\);/);
  assert.match(cleanup, /g_last_audio_samples\s*=\s*0U;/);
  assert.match(cleanup, /g_loaded_generated_fixture\s*=\s*0;/);
});

test("generated media keeps strict PCM counts while other media uses profile bounds", async () => {
  const probe = makeHarness().window.LibFuturoHost.audioOracleProbe();
  assert.equal(probe.oracle_frames_expected, 15);
  assert.equal(probe.generated_first_frame_requires_oracle, true);
  assert.equal(probe.generated_last_frame_requires_oracle, true);
  assert.equal(probe.generated_following_frame_skips_oracle, true);
  assert.equal(probe.generic_first_frame_skips_oracle, true);
  assert.equal(probe.startup_count_valid, true);
  assert.equal(probe.changed_startup_count_rejected, true);
  assert.equal(probe.generic_first_54_valid, true);
  assert.equal(probe.generic_first_800_valid, true);
  assert.equal(probe.generic_first_801_valid, true);
  assert.equal(probe.generic_first_zero_rejected, true);
  assert.equal(probe.generic_first_overflow_rejected, true);

  const selectAndStart = async harness => {
    const bytes = Uint8Array.of(1, 2, 3);
    harness.elements.get("#content-file").files = [{
      size: bytes.length,
      async arrayBuffer() { return bytes.buffer; },
    }];
    harness.elements.get("#content-file").dispatch("change");
    await waitForHost(harness, selectionFinished, "audio-policy fixture selection");
    harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  };

  const generatedWithChangedCount = makeHarness({
    generatedFixtureLoaded: true,
    audioSampleCount: () => 800,
  });
  await selectAndStart(generatedWithChangedCount);
  await waitForHost(generatedWithChangedCount,
    host => host.lifecycle.includes("start-failed"), "changed generated-fixture PCM rejection");
  assert.equal(generatedWithChangedCount.window.LibFuturoHost.report().started, false);

  const generatedWithOracle = makeHarness({ generatedFixtureLoaded: true });
  await selectAndStart(generatedWithOracle);
  await waitForHost(generatedWithOracle,
    host => host.started && host.progress === 1, "generated fixture PCM oracle acceptance");
  const generatedReport = generatedWithOracle.window.LibFuturoHost.report();
  assert.equal(generatedReport.audio_oracle_frames_verified, 1);
  assert.equal(generatedReport.audio_oracle_frames_expected, 15);
  assert.equal(generatedReport.audio_oracle_last_valid, true);

  const otherMediaWithStartupSilence = makeHarness({
    generatedFixtureLoaded: false,
    audioSampleCount: () => 54,
  });
  await selectAndStart(otherMediaWithStartupSilence);
  await waitForHost(otherMediaWithStartupSilence,
    host => host.started && host.progress === 1, "generic profile audio acceptance");
  const genericReport = otherMediaWithStartupSilence.window.LibFuturoHost.report();
  assert.equal(genericReport.audio_frames_produced, 1);
  assert.equal(genericReport.audio_oracle_frames_verified, 0);
  assert.equal(genericReport.audio_oracle_last_valid, false);
});

test("same-origin reload waits for Module readiness before reading host state", () => {
  const reloadExpression = browserCdpSource.match(
    /const reloadReady = await waitForValue\(cdp,\s*`([\s\S]*?)`,\s*value\s*=>/,
  )?.[1];
  assert.ok(reloadExpression, "host-saves has an explicit reload readiness poll");
  assert.match(reloadExpression,
    /const ready = document\.body\?\.dataset\.ready === "true"/,
    "the new document follows the consumer's Module-ready signal");
  assert.match(reloadExpression,
    /host:\s*ready\s*\?\s*\(window\.LibFuturoHost\?\.report\?\.\(\)\s*\?\?\s*null\)\s*:\s*null/,
    "host.report is not evaluated while the fresh WebAssembly module initializes");
  assert.match(browserCdpSource,
    /value\.host\?\.ready === true/,
    "the reload is accepted only after explicit host initialization completes");
});

test("host-saves continuation verifies and scrolls to its trusted Start control", () => {
  const continuation = browserCdpSource.match(
    /const continuationStartBefore = await inspectStartControl\(cdp\);([\s\S]*?)let continuedAtTwo;/,
  )?.[0];
  assert.ok(continuation, "the continuation Start click has an explicit readiness boundary");
  assert.match(continuation,
    /continuationStartBefore\.disabled !== false[\s\S]*?continuationStartBefore\.saveStatus !== "restored"/,
    "restored media must leave Start enabled and ready before the click");
  assert.match(continuation,
    /clickTrusted\(cdp, "#start-session", \{ scrollIntoView: true \}\)/,
    "the trusted click brings the restored control into the viewport");
  assert.match(continuation,
    /value\.start_attempts > continuationStartBefore\.startAttempts/,
    "the route proves the click reached the start handler before waiting on guest frames");
  assert.match(continuation,
    /after_click: await inspectStartControl\(cdp\)/,
    "a missed start click preserves post-click button and handler diagnostics");
});

test("consumer package stages and pinned server serves the byte-identified save helper", () => {
  assert.match(consumerCmakeSource,
    /configure_file\(battery-saves\.js\s+"\$\{CMAKE_BINARY_DIR\}\/artifacts\/battery-saves\.js"\s+COPYONLY\)/);
  assert.match(browserCdpSource,
    /batterySaves:\s*path\.join\(consumerDir, "battery-saves\.js"\)/);
  assert.match(browserCdpSource, /await hashFile\(artifactPaths\.batterySaves\)/,
    "the served helper must participate in artifact identity checks");
  assert.match(browserCdpSource,
    /\["\/battery-saves\.js",\s*\{ mime: "text\/javascript", sha256:/);
  assert.match(browserCdpSource,
    /\["\/battery-saves\.js",\s*\{ file: artifactPaths\.batterySaves,/);
  assert.match(browserCdpSource, /meta\.path === "\/battery-saves\.js"/);
  assert.match(browserCdpSource, /for \(const route of \["\/battery-saves\.js"/);
});

test("stop warning is described and passive status/playfield surfaces are distinct", () => {
  assert.match(html, /id="stop-session"[^>]*aria-describedby="stop-warning"/);
  assert.match(html, /#status\s*\{[^}]*border:\s*1px solid GrayText;[^}]*color:\s*CanvasText;[^}]*background:\s*Canvas;/s);
  assert.match(html, /canvas\s*\{[^}]*border:\s*1px solid GrayText;[^}]*background:\s*Canvas;/s);
});

test("Start keeps the in-flight battery save announcement visible", async () => {
  const harness = makeHarness();
  const fileBytes = Uint8Array.of(41, 42, 43);
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "selection before delayed save");
  harness.indexedDB.holdNextWriteComplete = true;

  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, host => host.battery_save_write_in_flight, "in-flight save status");
  await waitForHost(harness,
    () => harness.indexedDB.transactionEvents.some(event => event.type === "hold"),
    "held readwrite completion");
  assert.ok(harness.indexedDB.transactionEvents.some(event => event.type === "hold"),
    "the fake readwrite completion must stay held until the test releases it");

  assert.match(harness.elements.get("#status").textContent, /running.*(saving|save is in progress)/i);
  assert.doesNotMatch(harness.elements.get("#status").textContent, /^Running\.$/);
  harness.indexedDB.releaseWriteComplete();
  await waitForHost(harness, saveFinished, "released delayed save");
});

test("a refused save can start only by explicit non-persistent action", async () => {
  assert.ok(/id="start-without-saving"[^>]*>Start without saving<\/button>/.test(html),
    "the non-persistent path must be explicitly labeled in the consumer UI");
  const harness = makeHarness();
  const fileBytes = Uint8Array.of(44, 45, 46);
  const refused = await makeSavedRow(fileBytes, 7, 0x31);
  refused.row.unknownEnvelopeMember = true;
  harness.indexedDB.rows.set(refused.contentDigest, refused.row);
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "refused save selection");

  const startWithoutSaving = harness.elements.get("#start-without-saving");
  assert.equal(harness.elements.get("#start-session").disabled, true);
  assert.equal(startWithoutSaving.hidden, false);
  assert.equal(startWithoutSaving.disabled, false);
  assert.equal(harness.elements.get("#delete-save").disabled, false);
  startWithoutSaving.dispatch("click", { isTrusted: true });
  await waitForHost(harness, host => host.progress === 1, "explicit non-persistent start");

  const host = harness.window.LibFuturoHost.report();
  assert.equal(host.battery_save_status, "refused");
  assert.equal(host.battery_save_acknowledged_revision, 0);
  assert.equal(harness.indexedDB.rows.get(refused.contentDigest).unknownEnvelopeMember, true,
    "starting without saving leaves the refused record intact");
  assert.equal(harness.log.includes("put"), false,
    "a refused record must never become an autosave target");
  assert.match(harness.elements.get("#status").textContent, /running without .*saving/i);
});

test("a refused row can be confirmed for exact-identity deletion using its raw revision token", async () => {
  const harness = makeHarness();
  const selectedBytes = Uint8Array.of(47, 48, 49);
  const unrelatedBytes = Uint8Array.of(57, 58, 59);
  const selected = await makeSavedRow(selectedBytes, 3, 0x42);
  selected.row.unknownEnvelopeMember = true;
  selected.row.hostRevision = "corrupt-revision";
  const unrelated = await makeSavedRow(unrelatedBytes, 4, 0x53);
  const unrelatedSnapshot = structuredClone(unrelated.row);
  harness.indexedDB.rows.set(selected.contentDigest, selected.row);
  harness.indexedDB.rows.set(unrelated.contentDigest, unrelated.row);
  harness.elements.get("#content-file").files = [{
    size: selectedBytes.length,
    async arrayBuffer() { return selectedBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "refused row selection for deletion");

  const deleteButton = harness.elements.get("#delete-save");
  assert.equal(deleteButton.disabled, false);
  harness.window.confirmResult = true;
  deleteButton.dispatch("click");
  await waitForHost(harness, host => host.battery_save_status === "deleted", "confirmed refused-row deletion");

  assert.equal(harness.indexedDB.rows.has(selected.contentDigest), false);
  assert.deepEqual(harness.indexedDB.rows.get(unrelated.contentDigest), unrelatedSnapshot);
  assert.equal(harness.window.LibFuturoHost.report().battery_save_acknowledged_revision, 0);
  assert.equal(harness.elements.get("#start-session").disabled, false,
    "explicit deletion clears refusal so a fresh session can start normally");
});

test("confirmed deletion compares a cyclic malformed revision across IndexedDB clones", async () => {
  const harness = makeHarness();
  harness.indexedDB.cloneReads = true;
  const fileBytes = Uint8Array.of(48, 49, 50);
  const selected = await makeSavedRow(fileBytes, 3, 0x44);
  const cyclicRevision = { marker: "invalid revision" };
  cyclicRevision.self = cyclicRevision;
  selected.row.hostRevision = cyclicRevision;
  selected.row.unknownEnvelopeMember = true;
  harness.indexedDB.rows.set(selected.contentDigest, selected.row);
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "cyclic refused-row lookup");

  assert.equal(harness.window.LibFuturoHost.report().battery_save_status, "refused");
  assert.equal(harness.elements.get("#delete-save").disabled, false);
  harness.window.confirmResult = true;
  harness.elements.get("#delete-save").dispatch("click");
  await waitForHost(harness,
    host => host.battery_save_status === "deleted", "cycle-safe refused-row deletion");

  assert.equal(harness.indexedDB.rows.has(selected.contentDigest), false);
  const deleteTransaction = harness.indexedDB.transactionEvents.find(event => event.type === "delete" &&
    event.key === selected.contentDigest);
  assert.ok(deleteTransaction, "the cycle-safe revision comparison permits exact-key deletion");
  const readTransaction = harness.indexedDB.transactionEvents.find(event => event.type === "get" &&
    event.key === selected.contentDigest && event.id === deleteTransaction.id);
  assert.ok(readTransaction, "the observed cyclic revision is compared in the delete transaction");
});

test("refused-row deletion preserves a newer row when its observed revision is stale", async () => {
  const harness = makeHarness();
  const fileBytes = Uint8Array.of(50, 51, 52);
  const selected = await makeSavedRow(fileBytes, 5, 0x61);
  selected.row.unknownEnvelopeMember = true;
  harness.indexedDB.rows.set(selected.contentDigest, selected.row);
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "refused row lookup before concurrent update");

  const newer = structuredClone(selected.row);
  newer.hostRevision = "concurrent-revision";
  harness.indexedDB.rows.set(selected.contentDigest, newer);
  harness.window.confirmResult = true;
  harness.elements.get("#delete-save").dispatch("click");
  await waitForHost(harness, host => host.battery_save_status === "conflict", "stale refused-row delete");

  assert.equal(harness.indexedDB.rows.get(selected.contentDigest).hostRevision, "concurrent-revision");
  const deleteTransaction = harness.indexedDB.transactionEvents.find(event => event.type === "get" &&
    event.key === selected.contentDigest &&
    harness.indexedDB.transactionEvents.some(other => other.type === "abort" && other.id === event.id));
  assert.ok(deleteTransaction, "the observed row revision is compared and aborted inside its readwrite transaction");
  assert.equal(harness.indexedDB.transactionEvents.some(event => event.type === "delete"), false);
});

test("a blocked IndexedDB open closes a connection that succeeds later", async () => {
  const harness = makeHarness();
  const request = {};
  const store = harness.window.LibFuturoBatterySaves.createStore({ open: () => request });
  const pending = store.lookup({ contentDigest: `sha256:${"0".repeat(64)}` })
    .then(() => null, error => error);
  request.onblocked();
  const error = await pending;
  assert.equal(error.code, "unavailable");
  let closed = false;
  request.result = { close() { closed = true; } };
  request.onsuccess();
  assert.equal(closed, true);
});

test("matching stored media imports before Start and becomes the generation baseline", async () => {
  const harness = makeHarness();
  const fileBytes = Uint8Array.of(4, 5, 6);
  const contentDigest = `sha256:${await sha256(fileBytes)}`;
  const payload = new Uint8Array(34_816).fill(0x5a);
  const identity = {
    contentDigest,
    coreId: "muhtari",
    coreBuildId: "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
    libfuturoBuildId: "libfuturo-fixture-build",
    apiRevision: 8,
    behaviorRevision: 6,
    profileId: "muhtari-ntsc-v2",
    configurationId: "muhtari-ntsc-battery-diagnostic",
    mediaIdentity: "muhtari-battery-v1",
    mediaExtentBytes: 34_816,
    envelopeVersion: 1,
  };
  harness.indexedDB.rows.set(contentDigest, {
    contentDigest,
    identity,
    envelopeVersion: 1,
    hostRevision: 7,
    payload,
    payloadDigest: await sha256(payload),
  });
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];

  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "matching save restore");

  assert.ok(harness.log.indexOf("import") > harness.log.indexOf("transaction-complete"),
    `import follows completed lookup: ${JSON.stringify(harness.log)}`);
  assert.equal(harness.bridge._importHadMediaIdentity, true,
    "the current loaded media identity is copied before importing the stored payload");
  assert.equal(harness.bridge.HEAPU8[1_200_000], 0x5a);
  assert.equal(harness.bridge._lfweb_advance_call_count(), 0);
  assert.equal(harness.window.LibFuturoHost.report().battery_save_acknowledged_revision, 7);
  assert.equal(harness.elements.get("#start-session").disabled, false);

  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, saveFinished, "restored-generation save");

  assert.equal(harness.bridge._lfweb_advance_call_count(), 1);
  assert.equal(harness.indexedDB.rows.get(contentDigest).hostRevision, 8,
    "the changed generation writes against the restored revision");
  assert.ok(harness.elements.get("#status").textContent.includes("revision 8 saved"));
  const put = harness.indexedDB.transactionEvents.find(event => event.type === "put");
  assert.ok(put);
  assert.ok(harness.indexedDB.transactionEvents.some(event => event.type === "get" && event.id === put.id),
    "revision comparison and replacement are in the same readwrite transaction");
});

test("unknown envelope fields are refused and same-length content cannot select that save", async () => {
  const harness = makeHarness();
  const originalBytes = Uint8Array.of(7, 8, 9);
  const contentDigest = `sha256:${await sha256(originalBytes)}`;
  const payload = new Uint8Array(34_816).fill(0x2a);
  const identity = {
    contentDigest,
    coreId: "muhtari",
    coreBuildId: "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
    libfuturoBuildId: "libfuturo-fixture-build",
    apiRevision: 8,
    behaviorRevision: 6,
    profileId: "muhtari-ntsc-v2",
    configurationId: "muhtari-ntsc-battery-diagnostic",
    mediaIdentity: "muhtari-battery-v1",
    mediaExtentBytes: 34_816,
    envelopeVersion: 1,
  };
  const originalRow = {
    contentDigest,
    identity,
    envelopeVersion: 1,
    hostRevision: 2,
    payload,
    payloadDigest: await sha256(payload),
    unrecognizedField: "must not enter an importable envelope",
  };
  harness.indexedDB.rows.set(contentDigest, structuredClone(originalRow));
  const fileInput = harness.elements.get("#content-file");
  fileInput.files = [{ size: originalBytes.length, async arrayBuffer() { return originalBytes.buffer; } }];
  fileInput.dispatch("change");
  await waitForHost(harness, selectionFinished, "refused row lookup");

  assert.equal(harness.elements.get("#start-session").disabled, true,
    "unknown envelope members make the stored row ineligible for import");
  assert.equal(harness.log.includes("import"), false);
  assert.equal(harness.bridge._lfweb_advance_call_count(), 0);
  assert.deepEqual(harness.indexedDB.rows.get(contentDigest), originalRow,
    "refusal preserves the stored row byte-for-byte");
  assert.equal(JSON.stringify(harness.window.LibFuturoHost.report()).includes(contentDigest), false,
    "selected content digest stays out of host reports");

  const otherBytes = Uint8Array.of(7, 8, 10);
  fileInput.files = [{ size: otherBytes.length, async arrayBuffer() { return otherBytes.buffer; } }];
  fileInput.dispatch("change");
  await waitForHost(harness, selectionFinished, "same-length fresh selection");

  assert.equal(harness.elements.get("#start-session").disabled, false,
    "same-length different content is a fresh identity, not the prior save");
  assert.equal(harness.log.includes("import"), false);
  assert.deepEqual(harness.indexedDB.rows.get(contentDigest), originalRow);
  assert.equal(JSON.stringify(harness.window.LibFuturoHost.report()).includes(contentDigest), false);
  assert.equal(harness.log.join(" ").includes(contentDigest), false,
    "the selected content digest is not emitted in host logs or test telemetry");
});

test("incompatible identity, version, extent, and corrupt payloads are refused before import", async () => {
  const fileBytes = Uint8Array.of(11, 12, 13);
  const contentDigest = `sha256:${await sha256(fileBytes)}`;
  const payload = new Uint8Array(34_816).fill(0x35);
  const identity = {
    contentDigest,
    coreId: "muhtari",
    coreBuildId: "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
    libfuturoBuildId: "libfuturo-fixture-build",
    apiRevision: 8,
    behaviorRevision: 6,
    profileId: "muhtari-ntsc-v2",
    configurationId: "muhtari-ntsc-battery-diagnostic",
    mediaIdentity: "muhtari-battery-v1",
    mediaExtentBytes: 34_816,
    envelopeVersion: 1,
  };
  const mutations = [
    ["core build", row => { row.identity.coreBuildId = "other-build"; }],
    ["LibFuturo build", row => { row.identity.libfuturoBuildId = "other-build"; }],
    ["API revision", row => { row.identity.apiRevision = 7; }],
    ["behavior revision", row => { row.identity.behaviorRevision = 5; }],
    ["profile", row => { row.identity.profileId = "other-profile"; }],
    ["configuration", row => { row.identity.configurationId = "other-configuration"; }],
    ["media identity", row => { row.identity.mediaIdentity = "other-media"; }],
    ["unsupported version", row => { row.envelopeVersion = 2; }],
    ["wrong media extent", row => { row.identity.mediaExtentBytes = 34_815; }],
    ["truncated payload", row => { row.payload = row.payload.slice(0, -1); }],
    ["corrupt payload", row => { row.payload[0] ^= 0xff; }],
    ["record digest", row => { row.contentDigest = `sha256:${"0".repeat(64)}`; }],
    ["identity extension", row => { row.identity.unrecognized = "must refuse"; }],
  ];

  for (const [label, mutate] of mutations) {
    const harness = makeHarness();
    const row = {
      contentDigest,
      identity: { ...identity },
      envelopeVersion: 1,
      hostRevision: 4,
      payload: Uint8Array.from(payload),
      payloadDigest: await sha256(payload),
    };
    mutate(row);
    const preserved = structuredClone(row);
    harness.indexedDB.rows.set(contentDigest, row);
    harness.elements.get("#content-file").files = [{
      size: fileBytes.length,
      async arrayBuffer() { return fileBytes.buffer; },
    }];
    harness.elements.get("#content-file").dispatch("change");
    await waitForHost(harness, selectionFinished, `${label} lookup`);

    assert.equal(harness.elements.get("#start-session").disabled, true, `${label} must refuse Start`);
    assert.equal(harness.log.includes("import"), false, `${label} must refuse before media import`);
    assert.equal(harness.log.includes("put"), false, `${label} must not autosave over the row`);
    assert.equal(harness.bridge._lfweb_advance_call_count(), 0, `${label} must refuse before positive guest advance`);
    assert.deepEqual(harness.indexedDB.rows.get(contentDigest), preserved, `${label} preserves the row`);
  }
});

test("quota rejection preserves the saved row and exposes failure while guest time advances", async () => {
  const harness = makeHarness();
  const fileBytes = Uint8Array.of(21, 22, 23);
  const contentDigest = `sha256:${await sha256(fileBytes)}`;
  const payload = new Uint8Array(34_816).fill(0x49);
  const row = {
    contentDigest,
    identity: {
      contentDigest,
      coreId: "muhtari",
      coreBuildId: "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
      libfuturoBuildId: "libfuturo-fixture-build",
      apiRevision: 8,
      behaviorRevision: 6,
      profileId: "muhtari-ntsc-v2",
      configurationId: "muhtari-ntsc-battery-diagnostic",
      mediaIdentity: "muhtari-battery-v1",
      mediaExtentBytes: 34_816,
      envelopeVersion: 1,
    },
    envelopeVersion: 1,
    hostRevision: 5,
    payload,
    payloadDigest: await sha256(payload),
  };
  const accepted = structuredClone(row);
  harness.indexedDB.rows.set(contentDigest, row);
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "quota-test restore");
  harness.indexedDB.failNextPut = "quota";
  const unhandledRejections = [];
  const captureUnhandled = error => unhandledRejections.push(error);
  process.on("unhandledRejection", captureUnhandled);

  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, saveFinished, "quota-failed save");
  process.off("unhandledRejection", captureUnhandled);

  assert.equal(unhandledRejections.length, 0,
    `IndexedDB request failure must not leave a transaction promise unhandled: ${unhandledRejections[0]?.message ?? ""}`);
  const host = harness.window.LibFuturoHost.report();
  assert.deepEqual(harness.indexedDB.rows.get(contentDigest), accepted,
    "the prior committed row survives quota rejection");
  assert.equal(host.progress, 1, "guest advancement does not wait for IndexedDB");
  assert.equal(host.started, true);
  assert.equal(host.battery_save_status, "failed",
    `fault should settle as failed: ${JSON.stringify({ status: host.battery_save_status, log: harness.log, events: harness.indexedDB.transactionEvents })}`);
  assert.equal(host.battery_save_acknowledged_revision, 5);
  assert.match(harness.elements.get("#status").textContent, /save failed/i,
    "the accessible live status reports the storage failure");
  const put = harness.indexedDB.transactionEvents.find(event => event.type === "put");
  const compare = harness.indexedDB.transactionEvents.find(event => event.type === "get" && event.id === put?.id);
  assert.ok(put && compare, "revision comparison and put use the same readwrite transaction");
  assert.equal(harness.indexedDB.transactionEvents.find(event => event.id === put.id)?.mode, "readwrite");
});

test("open, write, and post-request abort faults keep the accepted revision", async () => {
  const fileBytes = Uint8Array.of(31, 32, 33);
  for (const [fault, expectedStatus] of [
    ["open", "unavailable"],
    ["write", "failed"],
    ["abort", "failed"],
  ]) {
    const harness = makeHarness();
    const { contentDigest, row } = await makeSavedRow(fileBytes);
    const accepted = structuredClone(row);
    harness.indexedDB.rows.set(contentDigest, row);
    harness.elements.get("#content-file").files = [{
      size: fileBytes.length,
      async arrayBuffer() { return fileBytes.buffer; },
    }];
    harness.elements.get("#content-file").dispatch("change");
    await waitForHost(harness, selectionFinished, `${fault} fault restore`);
    if (fault === "open") harness.indexedDB.failNextOpen = true;
    else harness.indexedDB.failNextPut = fault;

    harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
    await waitForHost(harness, saveFinished, `${fault} failed save`);

    const host = harness.window.LibFuturoHost.report();
    assert.deepEqual(harness.indexedDB.rows.get(contentDigest), accepted, `${fault} preserves the row`);
    assert.equal(host.battery_save_status, expectedStatus, `${fault} is reported distinctly`);
    assert.equal(host.battery_save_acknowledged_revision, 5, `${fault} leaves the accepted revision unchanged`);
    assert.equal(host.progress, 1, `${fault} does not block guest time`);
    assert.equal(host.started, true);
    if (fault === "abort") {
      assert.ok(harness.indexedDB.transactionEvents.some(event => event.type === "abort"),
        "transaction abort is observed after the successful put request");
    }
  }
});

test("stale revision is checked in the write transaction and refuses the replacement", async () => {
  const harness = makeHarness();
  const fileBytes = Uint8Array.of(41, 42, 43);
  const { contentDigest, row } = await makeSavedRow(fileBytes);
  harness.indexedDB.rows.set(contentDigest, row);
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "stale-writer restore");
  const newer = await makeSavedRow(fileBytes, 6, 0x61);
  harness.indexedDB.rows.set(contentDigest, newer.row);

  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, saveFinished, "stale-writer conflict");

  const host = harness.window.LibFuturoHost.report();
  assert.equal(harness.indexedDB.rows.get(contentDigest).hostRevision, 6);
  assert.equal(harness.indexedDB.rows.get(contentDigest).payload[0], 0x61);
  assert.equal(host.battery_save_status, "conflict");
  assert.equal(host.battery_save_acknowledged_revision, 5);
  assert.equal(host.progress, 1);
  assert.equal(harness.log.includes("put"), false,
    "a stale revision aborts before queuing the replacement");
  const writeStart = harness.indexedDB.transactionEvents.find(event =>
    event.type === "begin" && event.mode === "readwrite");
  assert.ok(writeStart);
  assert.ok(harness.indexedDB.transactionEvents.some(event => event.type === "get" && event.id === writeStart.id));
  assert.ok(harness.indexedDB.transactionEvents.some(event => event.type === "abort" && event.id === writeStart.id));
});

test("post-commit readback mismatch withholds acknowledgment and reports uncertainty", async () => {
  const harness = makeHarness();
  const fileBytes = Uint8Array.of(51, 52, 53);
  const contentDigest = `sha256:${await sha256(fileBytes)}`;
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "uncertain-readback selection");
  harness.indexedDB.corruptNextReadback = true;

  harness.elements.get("#start-session").dispatch("click", { isTrusted: true });
  await waitForHost(harness, saveFinished, "uncertain readback");

  const host = harness.window.LibFuturoHost.report();
  assert.equal(harness.indexedDB.rows.get(contentDigest).hostRevision, 1,
    "the completed atomic replacement remains committed");
  assert.equal(host.battery_save_status, "uncertain");
  assert.equal(host.battery_save_acknowledged_revision, 0);
  assert.match(harness.elements.get("#status").textContent, /uncertain/i);
  assert.doesNotMatch(harness.elements.get("#status").textContent, /previous save remains/i,
    "post-commit mismatch must not claim that the previous record survived");
  assert.equal(host.progress, 1);
});

test("deletion confirms and removes only the selected exact save after transaction completion", async () => {
  assert.ok(/id="delete-save"/.test(html), "consumer page exposes an accessible delete-current-save control");
  const harness = makeHarness();
  const selectedBytes = Uint8Array.of(61, 62, 63);
  const unrelatedBytes = Uint8Array.of(71, 72, 73);
  const selected = await makeSavedRow(selectedBytes, 3, 0x4c);
  const unrelated = await makeSavedRow(unrelatedBytes, 9, 0x7d);
  const unrelatedSnapshot = structuredClone(unrelated.row);
  harness.indexedDB.rows.set(selected.contentDigest, selected.row);
  harness.indexedDB.rows.set(unrelated.contentDigest, unrelated.row);
  const fileInput = harness.elements.get("#content-file");
  const deleteButton = harness.elements.get("#delete-save");
  deleteButton.disabled = true;
  fileInput.files = [{
    size: selectedBytes.length,
    async arrayBuffer() { return selectedBytes.buffer; },
  }];
  fileInput.dispatch("change");
  await waitForHost(harness, selectionFinished, "selected save lookup for deletion");

  assert.equal(deleteButton.disabled, false, "a selected valid row enables explicit deletion");
  harness.window.confirmResult = false;
  deleteButton.dispatch("click");
  await waitForHost(harness, host => !host.battery_save_write_in_flight, "cancelled delete event");
  assert.ok(harness.indexedDB.rows.has(selected.contentDigest), "cancel keeps the selected row");
  assert.ok(harness.indexedDB.rows.has(unrelated.contentDigest), "cancel keeps the unrelated row");

  harness.window.confirmResult = true;
  deleteButton.dispatch("click");
  await waitForHost(harness, host => host.battery_save_status === "deleted", "delete transaction completion");

  const host = harness.window.LibFuturoHost.report();
  assert.equal(harness.indexedDB.rows.has(selected.contentDigest), false);
  assert.deepEqual(harness.indexedDB.rows.get(unrelated.contentDigest), unrelatedSnapshot,
    "deleting one identity leaves the unrelated save byte-for-byte intact");
  assert.equal(host.battery_save_present, false);
  assert.equal(host.battery_save_acknowledged_revision, 0);
  assert.equal(deleteButton.disabled, true, "the delete control disables after successful deletion");
  assert.match(harness.elements.get("#status").textContent, /deleted/i);
  assert.ok(harness.window.confirmations.every(message => /delete|remove/i.test(message)));
  const deleteEvent = harness.indexedDB.transactionEvents.find(event => event.type === "delete");
  assert.ok(deleteEvent, "the exact key is deleted in an IndexedDB transaction");
  assert.ok(harness.indexedDB.transactionEvents.some(event => event.type === "complete" && event.id === deleteEvent.id),
    "visible state changes after the delete transaction completes");
});

test("delete-current-save remains disabled when the selected identity has no save", async () => {
  const harness = makeHarness();
  const fileBytes = Uint8Array.of(81, 82, 83);
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "missing save lookup");

  assert.equal(harness.elements.get("#delete-save").disabled, true);
  assert.equal(harness.log.includes("delete"), false);
});

test("delete-current-save disables after the host clears the selected content", async () => {
  const harness = makeHarness();
  const fileBytes = Uint8Array.of(91, 92, 93);
  const { contentDigest, row } = await makeSavedRow(fileBytes, 1, 0x38);
  harness.indexedDB.rows.set(contentDigest, row);
  harness.elements.get("#content-file").files = [{
    size: fileBytes.length,
    async arrayBuffer() { return fileBytes.buffer; },
  }];
  harness.elements.get("#content-file").dispatch("change");
  await waitForHost(harness, selectionFinished, "selected save before stop");

  assert.equal(harness.elements.get("#delete-save").disabled, false);
  assert.equal(harness.window.LibFuturoHost.stopSession(), true);

  assert.equal(harness.elements.get("#delete-save").disabled, true,
    "deletion is unavailable after the content selection is cleared");
  assert.equal(harness.log.includes("delete"), false);
});

test("host-saves browser route includes native rollback, conflict, refusal, deletion, and privacy controls", () => {
  const routeStart = browserCdpSource.indexOf("async function runHostSaves(");
  const routeEnd = browserCdpSource.indexOf("\nfunction readCounters(", routeStart);
  assert.ok(routeStart >= 0 && routeEnd > routeStart, "host-saves route is present");
  const route = browserCdpSource.slice(routeStart, routeEnd);
  for (const evidence of [
    "abort_after_put_success", "abort_transaction_no_complete", "abort_prior_row_preserved",
    "abort_ack_preserved", "stale_writer_conflict", "stale_writer_preserved_r2",
    "refusal_no_import", "refusal_no_advance", "refusal_no_replace",
    "refusal_ack_cleared", "delete_confirmed", "delete_selected_only",
    "privacy_scan_complete", "privacy_clean",
  ]) {
    assert.ok(browserCdpSource.includes(evidence), `host-saves browser route must emit ${evidence}`);
  }
  assert.match(route, /openHostSavesCompanion/);
  assert.match(route, /seedHostSavesSecondIdentity/);
  assert.match(route, /attemptHostSavesStaleWrite/);
  assert.match(route, /abortHostSavesPutAfterSuccess/);
  assert.match(route, /refuseAndDeleteHostSavesIdentity/);
  assert.match(route, /scanHostSavesPrivacy/);
  assert.match(browserCdpSource, /IDBObjectStore\.prototype/);
  assert.match(browserCdpSource, /addEventListener\(["']success["']/);
  assert.match(browserCdpSource, /Target\.createTarget/);
  assert.match(browserCdpSource, /_lfweb_import_media/);
  assert.match(browserCdpSource, /#delete-save/);
  assert.match(browserCdpSource, /handleJavaScriptDialog/);
  assert.match(browserCdpSource,
    /const clickResult = clickTrusted\(companion, "#delete-save"[\s\S]+const confirmed = await dialogPromise;[\s\S]+Page\.handleJavaScriptDialog[\s\S]+const clickError = await clickResult;/);
  assert.match(browserCdpSource, /privacySentinels/);
});

test("host-saves preserves only fixed IndexedDB transaction events on a stalled write", () => {
  const routeStart = browserCdpSource.indexOf("async function runHostSaves(");
  const routeEnd = browserCdpSource.indexOf("\nfunction readCounters(", routeStart);
  assert.ok(routeStart >= 0 && routeEnd > routeStart, "host-saves route is present");
  const route = browserCdpSource.slice(routeStart, routeEnd);
  const probeStart = browserCdpSource.indexOf("async function installHostSavesDatabaseProbe(");
  const probeEnd = browserCdpSource.indexOf("\nasync function installBatteryOraclePause(", probeStart);
  assert.ok(probeStart >= 0 && probeEnd > probeStart, "database event probe is present");
  const probe = browserCdpSource.slice(probeStart, probeEnd);
  for (const event of ["open:issued", "open:success", "open:error", "transaction:created",
    "transaction:complete", "transaction:abort"]) {
    assert.ok(probe.includes(event), `fixed IndexedDB event is tracked: ${event}`);
  }
  assert.match(probe, /\[IDBObjectStore\.prototype, "get", "get"\]/);
  assert.match(probe, /\[IDBObjectStore\.prototype, "put", "put"\]/);
  assert.match(probe, /push\(kind \+ ":issued"\)/);
  assert.match(probe, /push\(kind \+ ":success"\)/);
  assert.match(probe, /for \(const method of \["lookup", "validate", "replace"\]\)/);
  assert.match(probe, /push\("store:" \+ method \+ ":issued"\)/);
  assert.match(probe, /push\("store:" \+ method \+ ":resolved"\)/);
  assert.match(probe, /push\("store:" \+ method \+ ":rejected"\)/);
  assert.match(probe, /window\.LibFuturoBatterySaves/);
  assert.match(route, /installHostSavesDatabaseProbe\(cdp\)/);
  assert.match(route, /const indexedDbEvents = await evaluate\(cdp,/);
  assert.match(route, /indexeddb_events:\s*\$\{JSON\.stringify\(indexedDbEvents\)\}/);
  assert.doesNotMatch(route, /indexeddb_events:\s*await evaluate\(cdp,/,
    "browser-side diagnostics must not contain Node-side CDP expressions");
  assert.doesNotMatch(probe, /args\[0\]|contentDigest|identity|payload|keyPath/,
    "the probe must not record keys or content-derived values");
});

test("host-content retry brings the Start control into view and diagnoses an unhandled click", () => {
  const selectionStart = browserCdpSource.indexOf("async function selectContentFile(");
  const selectionEnd = browserCdpSource.indexOf("\nfunction collectBfcacheReasons(", selectionStart);
  assert.ok(selectionStart >= 0 && selectionEnd > selectionStart,
    "content selection helper is present");
  const selection = browserCdpSource.slice(selectionStart, selectionEnd);
  assert.match(selection,
    /value\.last_selection === expectedSelection &&\s+\(expectedSelection !== "loaded" \|\| !value\.file_read_pending\)/);
  assert.match(selection, /error\.runtimeDiagnostics = await evaluate\(cdp,/);

  const routeStart = browserCdpSource.indexOf("async function runHostContent(");
  const routeEnd = browserCdpSource.indexOf("\nasync function stopBrowser(", routeStart);
  assert.ok(routeStart >= 0 && routeEnd > routeStart, "host-content route is present");
  const route = browserCdpSource.slice(routeStart, routeEnd);
  assert.match(route, /const retryStartBefore = await inspectStartControl\(cdp\)/);
  assert.match(route, /retryStartBefore\.disabled !== false/);
  assert.match(route, /clickTrusted\(cdp, "#start-session", \{ scrollIntoView: true \}\)/);
  assert.match(route, /value\.host\.start_attempts > retryStartBefore\.startAttempts/);
  assert.match(route, /error\.runtimeDiagnostics = \{[\s\S]{0,500}before_click: retryStartBefore/);
});

test("host tracer scrolls and verifies the enabled Stop control before profile transition", () => {
  const routeStart = browserCdpSource.indexOf("async function runHostTracer(");
  const routeEnd = browserCdpSource.indexOf("\nasync function runHostInput(", routeStart);
  assert.ok(routeStart >= 0 && routeEnd > routeStart, "host-tracer route is present");
  const route = browserCdpSource.slice(routeStart, routeEnd);
  assert.match(route, /#stop-session[\s\S]{0,400}scrollIntoView/);
  assert.match(route, /if \(!stopControl \|\| stopControl\.disabled !== false \|\| stopControl\.visible !== true \|\|\s*stopControl\.inViewport !== true\)/);
  assert.ok(route.indexOf("stopControl.inViewport !== true") < route.indexOf('clickTrusted(cdp, "#stop-session")'),
    "Stop click follows the visible, enabled, in-viewport guard");
  assert.match(route, /if \(!palStopControl \|\| palStopControl\.disabled !== false \|\| palStopControl\.visible !== true \|\|\s*palStopControl\.inViewport !== true\)/);
  const palStopClick = route.indexOf('clickTrusted(cdp, "#stop-session")', route.indexOf('clickTrusted(cdp, "#stop-session")') + 1);
  assert.ok(palStopClick >= 0 && route.lastIndexOf("palStopControl.inViewport !== true", palStopClick) < palStopClick,
    "PAL Stop click follows the visible, enabled, in-viewport guard");
});

test("host tracer binds PAL PCM evidence to the generated fixture", () => {
  const routeStart = browserCdpSource.indexOf("async function runHostTracer(");
  const routeEnd = browserCdpSource.indexOf("\nasync function runHostInput(", routeStart);
  assert.ok(routeStart >= 0 && routeEnd > routeStart, "host-tracer route is present");
  const route = browserCdpSource.slice(routeStart, routeEnd);
  assert.match(route, /const palAudioFixtureLoaded = await evaluate\(cdp,\s*"Module\._lfweb_loaded_generated_fixture\(\)"\)/);
  assert.match(route, /palAudioFixtureLoaded === 1 &&\s*palHost\.audio_oracle_frames_verified >= 6/);
  assert.doesNotMatch(route, /const palAudioOraclePass =[^;]*audio_oracle_last_valid/);
  assert.match(route, /pal_audio_fixture_loaded: palAudioFixtureLoaded/);
  assert.match(route, /pal_audio_oracle_frames_verified: palHost\.audio_oracle_frames_verified/);
});

test("host-content storage privacy permits only the expected battery-save database", () => {
  const routeStart = browserCdpSource.indexOf("async function runHostContent(");
  const routeEnd = browserCdpSource.indexOf("\nasync function stopBrowser(", routeStart);
  assert.ok(routeStart >= 0 && routeEnd > routeStart, "host-content route is present");
  const route = browserCdpSource.slice(routeStart, routeEnd);
  assert.match(route, /databases:typeof indexedDB\.databases==='function'\?\(await indexedDB\.databases\(\)\)\.map\(database=>database\.name\)\.sort\(\):null/);
  assert.match(route, /JSON\.stringify\(storageState\.databases\) === JSON\.stringify\(\["libfuturo-battery-saves"\]\)/);
  assert.match(route, /indexeddb_database_names: storageState\.databases/);
  assert.match(route, /storageState\.local === 0 && storageState\.session === 0 &&\s+storageState\.cookies === 0 && storageState\.caches === 0/);

  const scenarioStart = browserCdpSource.indexOf('if (scenario === "host-content")');
  const scenarioEnd = browserCdpSource.indexOf('if (scenario === "host-lifecycle")', scenarioStart);
  assert.ok(scenarioStart >= 0 && scenarioEnd > scenarioStart,
    "host-content aggregate contract is present");
  const scenario = browserCdpSource.slice(scenarioStart, scenarioEnd);
  assert.match(scenario, /content\.indexeddb_database_names\?\.length !== 1/);
  assert.match(scenario, /content\.indexeddb_database_names\[0\] !== "libfuturo-battery-saves"/);
});

test("valid local-content load waiters settle asynchronous battery restore before Start", () => {
  const loadedWaiters = [...browserCdpSource.matchAll(
    /value => value\.last_selection === "loaded"([\s\S]{0,100})/g,
  )];
  assert.ok(loadedWaiters.length >= 8, "browser routes retain explicit loaded-selection waits");
  for (const [, condition] of loadedWaiters) {
    assert.match(condition, /!value\.file_read_pending/,
      "loaded must mean the asynchronous restore lookup has settled before Start");
  }
});

test("host UI browser assertions match the shipped battery-save copy and ready status", () => {
  const emptyCopy = "Choose a local .a78 file to begin. The file stays on this device; " +
    "only this game's battery data can be saved in this browser.";
  const readyStatus = "File ready. No saved battery data found. Select Start session.";
  assert.ok(html.includes(`<p id="empty-state-copy">${emptyCopy}</p>`));
  assert.ok(hostSource.includes(`setSaveStatus("ready", "${readyStatus}")`));

  const routeStart = browserCdpSource.indexOf("async function runHostUi(");
  const routeEnd = browserCdpSource.indexOf("\nasync function runHostLifecycle(", routeStart);
  assert.ok(routeStart >= 0 && routeEnd > routeStart, "host UI browser route is present");
  const route = browserCdpSource.slice(routeStart, routeEnd);
  assert.ok(route.includes(`initial.emptyCopy === ${JSON.stringify(emptyCopy)}`));
  assert.ok(route.includes(`acceptedState.status === ${JSON.stringify(readyStatus)}`));
});
