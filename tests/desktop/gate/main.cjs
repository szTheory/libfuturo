// SPDX-License-Identifier: Apache-2.0
"use strict";

// Gate entry. The harness packs this file into a scratch Electron.app with the
// production modules; this file only adds instrumentation and records observed
// values. The production module owns the scheme, identity, lock and handler.
const fs = require("node:fs");
const path = require("node:path");
const { app, BrowserWindow, dialog, ipcMain, Menu, protocol, screen, session, net } = require("electron");
const { SCHEME, registerScheme, createHandler } = require("../../../electron/protocol.cjs");
const { applyProfilePaths } = require("../../../electron/identity.cjs");
const { payloadRoot, INDEX_URL } = require("../../../electron/main.cjs");
const {
  createMainWindow,
  installPermissionGuards,
  permissionAllowed,
  isAuthorizedEvent,
} = require("../../../electron/window.cjs");
const { restoreBounds, readWindowState, writeWindowState } = require("../../../electron/window-state.cjs");
const { installMenu, RELOAD_ITEM_ID, FULLSCREEN_ITEM_ID, OPEN_GAME_ITEM_ID, createFullscreenItem, buildHelpItems } =
  require("../../../electron/menu.cjs");
const { createIntake, openGameDialog, GAME_CHANNEL, READY_CHANNEL } = require("../../../electron/intake.cjs");
const {
  installOpenFile,
  installSingleInstance,
  acquireSingleInstance,
  parseFileArgument,
  focusWindow,
} = require("../../../electron/single-instance.cjs");
const { attachFullscreen } = require("../../../electron/fullscreen.cjs");
const { installAbout, readPlayerVersion } = require("../../../electron/about.cjs");
const { createNoticesOpener, NOTICES_TITLE } = require("../../../electron/notices.cjs");
const {
  createGameLoadedTracker,
  attachLifecycle,
  attachWindowAllClosed,
} = require("../../../electron/lifecycle.cjs");
const { attachDownloads } = require("../../../electron/downloads.cjs");
const {
  attachPreferenceIpc,
  PREFS_FILE_NAME,
  PREFS_CHANGE_CHANNEL,
  PREFS_STATE_CHANNEL,
} = require("../../../electron/preferences.cjs");
const {
  RELEASES_URL,
  isAllowedReleaseUrl,
  showUpdateDialog,
} = require("../../../electron/updates.cjs");

const STAGE = process.env.LIBFUTURO_GATE_STAGE || "capabilities";
const RECEIPT_PATH =
  process.env.LIBFUTURO_GATE_RECEIPT ||
  (STAGE === "window"
    ? path.join(process.cwd(), ".local", "phase26", "window-receipt.json")
    : STAGE === "lifecycle"
      ? path.join(process.cwd(), ".local", "phase27", "lifecycle-receipt.json")
      : STAGE === "quit"
        ? path.join(process.cwd(), ".local", "phase27", "quit-receipt.json")
        : STAGE === "prefs-apply"
          ? path.join(process.cwd(), ".local", "phase27", "prefs-apply-receipt.json")
          : STAGE === "prefs-malformed"
            ? path.join(process.cwd(), ".local", "phase27", "prefs-malformed-receipt.json")
              : STAGE === "open"
                ? path.join(process.cwd(), ".local", "phase28", "open-receipt.json")
                : STAGE === "argv"
                  ? path.join(process.cwd(), ".local", "phase28", "argv-receipt.json")
                  : STAGE === "launch"
                    ? path.join(process.cwd(), ".local", "phase28", "launch-receipt.json")
                    : path.join(process.cwd(), ".local", "phase25", "receipt.json"));
const FIXTURE = process.env.LIBFUTURO_GATE_FIXTURE || "";
const GATE_WORKER = process.env.LIBFUTURO_GATE_WORKER || "";
const SYMLINK_ROOT = process.env.LIBFUTURO_GATE_SYMLINK_ROOT || "";
const SENTINEL = "libfuturo-gate-sentinel-v1";
const LOCK_PROBE = process.argv.includes("--lock-probe");

// A native pagehide fires when the window closes; only the preload's synthetic
// dispatch (isTrusted false) proves the shell actually sent lf:pagehide.
const GATE_PAGEHIDE_LISTENER = `window.addEventListener("pagehide", event => {
  if (!event.isTrusted) console.log("GATE_PAGEHIDE");
}); true`;

// Belt-and-braces control: any DNS lookup in the gate fails loudly instead of
// reaching the network. Set before ready.
app.commandLine.appendSwitch("host-resolver-rules", "MAP * ~NOTFOUND");

function writeReceipt(receipt) {
  fs.mkdirSync(path.dirname(RECEIPT_PATH), { recursive: true });
  const temp = `${RECEIPT_PATH}.tmp`;
  fs.writeFileSync(temp, `${JSON.stringify(receipt, null, 2)}\n`);
  fs.renameSync(temp, RECEIPT_PATH);
  // Relative so a forwarded stderr line cannot leak the home directory.
  const relativeReceipt = path.relative(process.cwd(), RECEIPT_PATH);
  process.stdout.write(`GATE_RECEIPT ${JSON.stringify({ stage: STAGE, path: relativeReceipt })}\n`);
}

const delay = ms => new Promise(resolve => setTimeout(resolve, ms));

async function waitFor(contents, expression, timeoutMs, label) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    const value = await contents.executeJavaScript(expression);
    if (value) return value;
    await delay(100);
  }
  throw new Error(`timed out waiting for ${label}`);
}

// Bounded poll on a page expression that returns false instead of throwing, so
// the fullscreen stage can record a failure rather than losing the receipt.
async function pollPage(contents, expression, timeoutMs) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    try {
      const value = await contents.executeJavaScript(expression);
      if (value) return true;
    } catch {
      // A navigation in flight can reject; keep polling until the deadline.
    }
    await delay(50);
  }
  return false;
}

// Bounded poll on a main-process predicate (e.g. the built item's checked).
async function pollCondition(predicate, timeoutMs) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    let ok = false;
    try {
      ok = predicate();
    } catch {
      ok = false;
    }
    if (ok) return true;
    await delay(50);
  }
  return false;
}

// The page's own playing predicate, shared by the argv and launch stages.
const PLAYING = `(() => {
  const status = document.querySelector("#status");
  const text = status ? status.textContent || "" : "";
  return text.startsWith("Playing") ? text : null;
})()`;

// Wait for the mirrored window title. The title arrives through lf:title, so
// getTitle() may lag the page by a frame.
async function waitForTitle(win, expected, timeoutMs) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    if (win.isDestroyed()) throw new Error(`the window was destroyed before title ${expected}`);
    if (win.getTitle() === expected) return true;
    await delay(50);
  }
  throw new Error(`timed out waiting for title ${expected} (saw ${win.getTitle()})`);
}

// Wait for the shell's exact status copy. The bounded dwell re-asserts it, so a
// short poll catches it before the page repaints.
async function pollForText(contents, expected, timeoutMs) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    const text = await contents.executeJavaScript(
      `document.querySelector("#status")?.textContent ?? null`,
    );
    if (text === expected) return text;
    await delay(25);
  }
  return contents.executeJavaScript(`document.querySelector("#status")?.textContent ?? null`);
}

// Resolve true if the event fires before the deadline, false otherwise.
function waitForEvent(emitter, name, timeoutMs) {
  return new Promise(resolve => {
    const timer = setTimeout(() => {
      emitter.removeListener(name, onEvent);
      resolve(false);
    }, timeoutMs);
    function onEvent() {
      clearTimeout(timer);
      resolve(true);
    }
    emitter.once(name, onEvent);
  });
}

// Record only the messages that matter for the fullscreen stage: CSP
// violations and renderer errors, deduped by message so a double report (meta
// and header policies) is one entry.
function dedupeConsoleProblems(messages) {
  const seen = new Set();
  const out = [];
  for (const entry of messages) {
    const isProblem = entry.level === "error" || /content security policy|refused to/i.test(entry.message);
    if (!isProblem) continue;
    if (seen.has(entry.message)) continue;
    seen.add(entry.message);
    out.push({ level: entry.level, message: entry.message });
  }
  return out;
}

// The production handler is unchanged; the gate adds only the reserved route
// that serves its own module worker from the same origin and header table.
function createGateHandler() {
  const reserved = GATE_WORKER ? { "/__gate/worker.mjs": GATE_WORKER } : undefined;
  return createHandler({ root: payloadRoot(), reserved });
}

// Main-process control request. net.fetch is the only correct place to test the
// host pin: connect-src would block app://other from the page before the handler.
async function fetchControl(url) {
  try {
    const response = await net.fetch(url);
    return { url, status: response.status, csp: response.headers.get("content-security-policy") };
  } catch (error) {
    return { url, status: null, csp: null, error: String((error && error.message) || error) };
  }
}

async function fetchMime(url) {
  try {
    const response = await net.fetch(url);
    return { status: response.status, type: response.headers.get("content-type") };
  } catch (error) {
    return { status: null, type: null, error: String((error && error.message) || error) };
  }
}

// Refusal controls against the real registered handler. The symlink pair needs
// a scratch root, and Electron allows only one handler per scheme, so those two
// requests invoke the same production createHandler directly.
async function runRefusalControls() {
  const base = "app://libfuturo";
  const hostPin = await fetchControl("app://other/index.html");

  const traversalUrls = [
    `${base}/%2e%2e%2findex.html`,
    `${base}/..%2findex.html`,
    `${base}/%2fetc%2fhosts`,
    `${base}/a%5cb`,
    `${base}/%00index.html`,
    `${base}//server/share/index.html`,
    `${base}/C:/Windows/win.ini`,
  ];
  const traversal = [];
  for (const url of traversalUrls) traversal.push(await fetchControl(url));

  const missing = await fetchControl(`${base}/missing.mjs`);
  const mimes = {
    mjs: await fetchMime(`${base}/core-worker.mjs`),
    wasm: await fetchMime(`${base}/libfuturo-nes.wasm`),
    json: await fetchMime(`${base}/manifest.json`),
  };

  const symlink = [];
  if (SYMLINK_ROOT) {
    const scratchHandler = createHandler({ root: SYMLINK_ROOT });
    for (const url of [`${base}/escape.mjs`, `${base}/inside.mjs`]) {
      try {
        const response = await scratchHandler(new Request(url));
        symlink.push({ url, status: response.status, csp: response.headers.get("content-security-policy") });
      } catch (error) {
        symlink.push({ url, status: null, csp: null, error: String((error && error.message) || error) });
      }
    }
  }

  return { hostPin, traversal, missing, mimes, symlink };
}

async function instrument(contents) {
  return contents.executeJavaScript(`(() => {
    const gate = { workers: [], addModuleCount: 0, addModuleError: null, violations: [] };
    document.addEventListener("securitypolicyviolation", event => {
      gate.violations.push({
        effectiveDirective: event.effectiveDirective,
        blockedURI: event.blockedURI,
        violatedDirective: event.violatedDirective,
      });
    });
    const OriginalWorker = window.Worker;
    window.Worker = function (url, options) {
      gate.workers.push({ url: String(url), type: (options && options.type) || "classic" });
      return new OriginalWorker(url, options);
    };
    window.Worker.prototype = OriginalWorker.prototype;
    if (typeof AudioWorklet === "function" && AudioWorklet.prototype.addModule) {
      const originalAddModule = AudioWorklet.prototype.addModule;
      AudioWorklet.prototype.addModule = function (...args) {
        gate.addModuleCount += 1;
        return originalAddModule.apply(this, args).catch(error => {
          gate.addModuleError = String((error && error.name) || error);
          throw error;
        });
      };
    }
    window.__gate = gate;
    return {
      origin: location.origin,
      secureContext: window.isSecureContext,
      audioWorklet: typeof AudioWorklet === "function",
      webLocks: typeof navigator.locks?.request === "function",
    };
  })()`);
}

// Negative controls run in the page after the boot window is sealed. Each one
// attempts a bypass and records the observed refusal plus the deduped
// securitypolicyviolation events. Meta and header are two policies, so the same
// violation is reported twice; dedupe by (effectiveDirective, blockedURI).
async function runCspControls(contents) {
  return contents.executeJavaScript(`(async () => {
    const gate = window.__gate;
    const delay = ms => new Promise(resolve => setTimeout(resolve, ms));
    const dedupe = list => {
      const seen = new Set();
      const out = [];
      for (const entry of list) {
        const key = entry.effectiveDirective + "|" + entry.blockedURI;
        if (seen.has(key)) continue;
        seen.add(key);
        out.push({ effectiveDirective: entry.effectiveDirective, blockedURI: entry.blockedURI });
      }
      return out;
    };
    const waitFor = async (predicate, timeoutMs) => {
      const start = Date.now();
      while (Date.now() - start < timeoutMs) {
        const found = predicate();
        if (found) return found;
        await delay(50);
      }
      return null;
    };

    let pageEval;
    try {
      new Function("return 1");
      pageEval = { threw: false, name: null };
    } catch (error) {
      pageEval = { threw: true, name: (error && error.name) || null };
    }

    const workerEval = await new Promise(resolve => {
      let worker;
      try {
        worker = new Worker("/__gate/worker.mjs", { type: "module" });
      } catch (error) {
        resolve({ error: "construct:" + ((error && error.name) || "Error") });
        return;
      }
      const timer = setTimeout(() => {
        try { worker.terminate(); } catch (error) {}
        resolve({ error: "timeout" });
      }, 8000);
      worker.onmessage = event => {
        clearTimeout(timer);
        const data = event.data || {};
        resolve({ error: data.error ?? null, allowed: data.allowed ?? null });
        try { worker.terminate(); } catch (error) {}
      };
      worker.onerror = event => {
        clearTimeout(timer);
        resolve({ error: "onerror", message: String((event && event.message) || "") });
        try { worker.terminate(); } catch (error) {}
      };
    });

    const workerResponse = await fetch(new URL("core-worker.mjs", location.href), { cache: "no-store" });
    const headerWorker = workerResponse.headers.get("content-security-policy");

    const blobStart = (gate.violations || []).length;
    let blobReplied = false;
    try {
      const blob = new Blob(["self.postMessage({ replied: true });"], { type: "text/javascript" });
      const url = URL.createObjectURL(blob);
      const worker = new Worker(url);
      worker.onmessage = () => { blobReplied = true; };
      await waitFor(() => (gate.violations || []).slice(blobStart).some(entry =>
        entry.effectiveDirective === "worker-src" && entry.blockedURI === "blob"), 3000);
      try { worker.terminate(); } catch (error) {}
      URL.revokeObjectURL(url);
    } catch (error) {
      // Construction can throw on some builds; the violation check still runs.
    }
    const blobViolation = dedupe((gate.violations || []).slice(blobStart)).find(entry =>
      entry.effectiveDirective === "worker-src" && entry.blockedURI === "blob") || null;

    const fileStart = (gate.violations || []).length;
    let fileFetch;
    try {
      await fetch("file:///etc/hosts");
      fileFetch = { rejected: false, errorName: null };
    } catch (error) {
      fileFetch = { rejected: true, errorName: (error && error.name) || null };
    }
    await waitFor(() => (gate.violations || []).slice(fileStart).some(entry =>
      entry.effectiveDirective === "connect-src" && entry.blockedURI === "file"), 3000);
    const fileViolation = dedupe((gate.violations || []).slice(fileStart)).find(entry =>
      entry.effectiveDirective === "connect-src" && entry.blockedURI === "file") || null;

    return {
      pageEval,
      workerEval,
      headerWorker,
      blob: { replied: blobReplied, violation: blobViolation },
      file: { ...fileFetch, violation: fileViolation },
    };
  })()`);
}

async function readMimes(contents) {  return contents.executeJavaScript(`(async () => {
    const names = ["manifest.json", "core-worker.mjs", "libfuturo-nes.wasm"];
    const out = {};
    for (const name of names) {
      const response = await fetch(new URL(name, location.href), { cache: "no-store" });
      out[name] = { status: response.status, type: response.headers.get("content-type") };
    }
    return out;
  })()`);
}

async function compileWasmStreaming(contents) {
  return contents.executeJavaScript(`(async () => {
    try {
      const response = await fetch(new URL("libfuturo-nes.wasm", location.href), { cache: "no-store" });
      await WebAssembly.compileStreaming(response);
      return { ok: true, error: null };
    } catch (error) {
      return { ok: false, error: String(error) };
    }
  })()`);
}

async function roundTripIndexedDb(contents) {
  return contents.executeJavaScript(`(async () => {
    const sentinel = ${JSON.stringify(SENTINEL)};
    const open = () => new Promise((resolve, reject) => {
      const request = indexedDB.open("libfuturo-gate", 1);
      request.onupgradeneeded = () => request.result.createObjectStore("kv");
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    const db = await open();
    await new Promise((resolve, reject) => {
      const tx = db.transaction("kv", "readwrite");
      tx.objectStore("kv").put(sentinel, "sentinel");
      tx.oncomplete = resolve;
      tx.onerror = () => reject(tx.error);
    });
    const read = await new Promise((resolve, reject) => {
      const tx = db.transaction("kv");
      const request = tx.objectStore("kv").get("sentinel");
      request.onsuccess = () => resolve(request.result ?? null);
      request.onerror = () => reject(request.error);
    });
    db.close();
    return { written: sentinel, read };
  })()`);
}

async function readIndexedDb(contents) {
  return contents.executeJavaScript(`(async () => {
    const open = () => new Promise((resolve, reject) => {
      const request = indexedDB.open("libfuturo-gate", 1);
      request.onupgradeneeded = () => request.result.createObjectStore("kv");
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    const db = await open();
    const read = await new Promise((resolve, reject) => {
      const tx = db.transaction("kv");
      const request = tx.objectStore("kv").get("sentinel");
      request.onsuccess = () => resolve(request.result ?? null);
      request.onerror = () => reject(request.error);
    });
    db.close();
    return read;
  })()`);
}

async function injectFixture(contents, fixturePath) {
  const bytes = fs.readFileSync(fixturePath).toString("base64");
  return contents.executeJavaScript(`(() => {
    const binary = atob(${JSON.stringify(bytes)});
    const bytes = new Uint8Array(binary.length);
    for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index);
    const file = new File([bytes], "input.nes", { type: "application/octet-stream" });
    const transfer = new DataTransfer();
    transfer.items.add(file);
    const input = document.querySelector("#file");
    input.files = transfer.files;
    input.dispatchEvent(new Event("change", { bubbles: true }));
    return { bytes: bytes.length };
  })()`);
}

function baseReceipt() {
  return {
    schemaVersion: 1,
    stage: STAGE,
    electron: {
      version: process.versions.electron,
      chrome: process.versions.chrome,
      node: process.versions.node,
    },
    userData: app.getPath("userData"),
    sessionData: app.getPath("sessionData"),
  };
}

async function runSentinelRead(window) {
  const contents = window.webContents;
  await window.loadURL(INDEX_URL);
  const origin = await contents.executeJavaScript("location.origin");
  const read = await readIndexedDb(contents);
  return {
    ...baseReceipt(),
    origin,
    gate: { indexeddb: { read } },
  };
}

async function runCapabilities(window) {
  const contents = window.webContents;

  // Record every request until the boot window is sealed at the post-injection
  // positive-ready signal. Worker, worklet and wasm activity all occur before
  // that signal; requests after the seal (later negative controls) are excluded.
  const requests = [];
  const consoleMessages = [];
  let sealed = false;
  session.defaultSession.webRequest.onBeforeRequest((details, callback) => {
    if (!sealed) requests.push({ url: details.url, type: details.resourceType });
    callback({});
  });
  // CSP violations are also reported on the console. Listen from before the
  // first load so a violation during the player's own boot is still caught.
  contents.on("console-message", details => {
    if (sealed) return;
    consoleMessages.push({
      level: typeof details?.level === "string" ? details.level : "",
      message: typeof details?.message === "string" ? details.message : "",
      sourceId: typeof details?.sourceId === "string" ? details.sourceId : null,
    });
  });

  await window.loadURL(INDEX_URL);
  const capabilities = await instrument(contents);
  const mimes = await readMimes(contents);
  const wasmStreaming = await compileWasmStreaming(contents);
  const indexeddb = await roundTripIndexedDb(contents);
  const injected = await injectFixture(contents, FIXTURE);
  const playing = await waitFor(
    contents,
    `(() => {
      const status = document.querySelector("#status");
      const root = document.documentElement;
      if (!status) return null;
      const text = status.textContent || "";
      if (!text.startsWith("Playing")) return null;
      return { status: text, player: root.dataset.player ?? null, worker: root.dataset.worker ?? null };
    })()`,
    30000,
    "the playing state",
  );

  // Positive control for the boot-window capture. A deliberate console line that
  // matches the CSP-violation filter is emitted during the boot window; it must
  // be recorded, so an empty player-violations list cannot pass vacuously when
  // the console capture or the filter regresses. The probe message is excluded
  // from the player's own zero-violation assertion below.
  const PROBE_SENTINEL = "libfuturo-gate-capture-probe:";
  const probeStart = consoleMessages.length;
  await contents.executeJavaScript(`console.error(${JSON.stringify(
    `${PROBE_SENTINEL} Refused to connect because it violates the following Content Security Policy directive (positive control)`,
  )})`);
  // Poll for the probe instead of a fixed sleep: a late IPC on a loaded machine
  // would otherwise be dropped before sealing and fail the probe
  // nondeterministically. Seal on arrival or after a bounded timeout; a timeout
  // records captured: false so the gate still fails closed.
  const probeDeadline = Date.now() + 2000;
  const probeArrived = () => consoleMessages.slice(probeStart)
    .some(({ message }) => message.includes(PROBE_SENTINEL));
  while (Date.now() < probeDeadline && !probeArrived()) {
    await delay(25);
  }
  sealed = true;
  const instrumentation = await contents.executeJavaScript(
    "({ workers: window.__gate.workers, addModuleCount: window.__gate.addModuleCount, addModuleError: window.__gate.addModuleError })",
  );
  const cspControls = await runCspControls(contents);
  const isCspMessage = ({ message }) => /content security policy|refused to/i.test(message);
  // The probe messages are excluded from the player's zero-violation assertion.
  const playerViolations = consoleMessages.slice(0, probeStart).filter(isCspMessage);
  const probeMessages = consoleMessages.slice(probeStart).filter(isCspMessage);
  const captureProbe = {
    attempted: true,
    captured: probeMessages.some(entry => entry.message.includes(PROBE_SENTINEL)),
    count: probeMessages.length,
    messages: probeMessages.map(entry => entry.message),
  };
  const refusals = await runRefusalControls();
  const worker = instrumentation.workers[0] ?? { url: null, type: null };
  const urls = requests.map(request => request.url);
  const nonAppUrls = urls.filter(url => !url.startsWith("app://libfuturo/"));
  const schemes = [...new Set(urls.map(url => {
    try {
      return new URL(url).protocol;
    } catch {
      return "invalid";
    }
  }))];

  return {
    ...baseReceipt(),
    origin: capabilities.origin,
    gate: {
      secureContext: capabilities.secureContext,
      audioWorklet: capabilities.audioWorklet,
      webLocks: capabilities.webLocks,
      mimes,
      mjsMime: mimes["core-worker.mjs"]?.type ?? null,
      wasmMime: mimes["libfuturo-nes.wasm"]?.type ?? null,
      worker: { url: worker.url, type: worker.type, ready: playing.worker },
      addModule: { count: instrumentation.addModuleCount, error: instrumentation.addModuleError },
      wasmStreaming: wasmStreaming.ok,
      wasmStreamingError: wasmStreaming.error,
      indexeddb,
      injected,
      status: playing.status,
      csp: { ...cspControls, playerViolations, captureProbe },
      refusals,
      zeroNetwork: {
        count: urls.length,
        schemes,
        allAppOrigin: nonAppUrls.length === 0,
        nonAppUrls,
        countPositive: urls.length > 0,
        requests,
      },
    },
  };
}

// --- window stage ---------------------------------------------------------
// The window stage composes the production factory against the real payload.
// It never reimplements guards; it only observes what the production window
// does. createGateWindow owns loadURL and returns a destroy that disposes the
// window's IPC/state listeners before destroying it.

async function createGateWindow({ show = false, openExternal, beforeLoad, label = "window" } = {}) {
  // The caps flag reaches the sandboxed preload through process.argv; the
  // browser-process --gate switch does not propagate to the renderer.
  const { win, dispose } = createMainWindow({ show, openExternal, additionalArguments: ["--lf-gate-caps"] });
  if (typeof beforeLoad === "function") beforeLoad(win);
  try {
    await win.loadURL(INDEX_URL);
  } catch (error) {
    throw new Error(`${label} failed to load ${INDEX_URL}: ${error?.message ?? error}`);
  }
  return {
    win,
    dispose,
    destroy: () => {
      dispose();
      if (!win.isDestroyed()) win.destroy();
    },
  };
}

// Dump the built application menu into a plain object. The gate asserts the
// built menu, not the template source: buildFromTemplate creates new instances.
function dumpMenu(menu) {
  if (!menu || !Array.isArray(menu.items)) return [];
  const child = item => ({
    id: item.id ?? null,
    label: item.label ?? null,
    role: item.role ?? null,
    type: item.type ?? null,
    accelerator: item.accelerator ?? null,
    checked: typeof item.checked === "boolean" ? item.checked : null,
  });
  return menu.items.map(top => ({
    label: top.label ?? null,
    role: top.role ?? null,
    submenu: Array.isArray(top.submenu?.items) ? top.submenu.items.map(child) : null,
  }));
}

// Parse --bg from the player.css actually staged into the bundle so the gate
// compares against the shipped value, not a hard-coded literal.
function readPlayerBackground() {
  try {
    const css = fs.readFileSync(path.join(payloadRoot(), "player.css"), "utf8");
    const match = css.match(/--bg:\s*(#[0-9a-fA-F]{3,8})/);
    return match ? match[1] : null;
  } catch {
    return null;
  }
}

// Fullscreen stage, run last: one native transition, then a reload while
// fullscreen and an Esc exit, all against the exact production wiring. The
// window becomes visible during the native transition, so this is the only
// visible native step and it is never looped.
async function runFullscreenStage() {
  const w4 = await createGateWindow({ label: "W4" });
  const contents = w4.win.webContents;

  // Capture every console message during the stage; only CSP violations and
  // errors are recorded, deduped.
  const consoleMessages = [];
  contents.on("console-message", details => {
    consoleMessages.push({
      level: typeof details?.level === "string" ? details.level : "",
      message: typeof details?.message === "string" ? details.message : "",
    });
  });

  // boot.mjs sets data-player="ready" once the player factory exists; inject
  // only after that so the change handler is attached.
  await waitFor(
    contents,
    `document.documentElement.dataset.player === "ready" ? true : null`,
    30000,
    "the W4 player boot",
  );
  // Positive control for this stage's console capture. A deliberate error-level
  // line that matches dedupeConsoleProblems' filter must be recorded; without
  // it an empty window-console list could pass vacuously if the listener or
  // filter regressed. The probe is excluded from the real problem list below.
  const CONSOLE_PROBE_SENTINEL = "libfuturo-gate-fullscreen-console-probe:";
  await contents.executeJavaScript(`console.error(${JSON.stringify(
    `${CONSOLE_PROBE_SENTINEL} capture probe (positive control)`,
  )})`);
  const isConsoleProbe = entry =>
    typeof entry.message === "string" && entry.message.includes(CONSOLE_PROBE_SENTINEL);
  const consoleProbeDeadline = Date.now() + 2000;
  while (Date.now() < consoleProbeDeadline && !consoleMessages.some(isConsoleProbe)) {
    await delay(25);
  }
  const injected = await injectFixture(contents, FIXTURE);
  await waitFor(
    contents,
    `(() => {
      const status = document.querySelector("#status");
      const text = status ? status.textContent || "" : "";
      return text.startsWith("Playing") ? text : null;
    })()`,
    30000,
    "the W4 playing state",
  );
  // Exact production wiring: template item -> built menu -> built item -> attach.
  const item = createFullscreenItem({ win: w4.win });
  const { fullscreenItem } = installMenu({
    isPackaged: true,
    win: w4.win,
    fullscreenItem: item,
    help: buildHelpItems({ openNotices: () => {}, showUpdates: () => {} }),
  });
  const disposeFullscreen = attachFullscreen(w4.win, { menuItem: fullscreenItem });
  const builtMenu = Menu.getApplicationMenu();
  const linkedItem = builtMenu.getMenuItemById(FULLSCREEN_ITEM_ID);
  const fullscreenMenu = dumpMenu(builtMenu);
  const builtItem = () => Menu.getApplicationMenu().getMenuItemById(FULLSCREEN_ITEM_ID);

  // Gate-only instrumentation: count the page's own requestFullscreen calls and
  // the Escape IPC the preload originates. Both must be installed before the click.
  let escapeCount = 0;
  const escapeCounter = () => {
    escapeCount += 1;
  };
  ipcMain.on("lf:fullscreen-escape", escapeCounter);
  await contents.executeJavaScript(`(() => {
    window.__gateRequestFullscreenCalls = 0;
    const original = Element.prototype.requestFullscreen;
    Element.prototype.requestFullscreen = function (...args) {
      window.__gateRequestFullscreenCalls += 1;
      return original.apply(this, args);
    };
    return true;
  })()`);

  // Click the page's own button; the preload intercepts it in the capture phase.
  const enterEvent = waitForEvent(w4.win, "enter-full-screen", 12000);
  await contents.executeJavaScript(`document.querySelector("#fullscreen").click()`);
  const entered = await enterEvent;

  let domInFullscreen = null;
  let checkedAfterEnter = null;
  let isFullScreenInFullscreen = false;
  if (entered) {
    await pollPage(contents, `document.documentElement.classList.contains("desktop-fullscreen")`, 5000);
    await pollCondition(() => builtItem()?.checked === true, 5000);
    domInFullscreen = await contents.executeJavaScript(`(() => {
      const visible = [...document.body.children]
        .filter(element => getComputedStyle(element).display !== "none")
        .map(element => element.id || element.className || element.tagName.toLowerCase());
      const screenElement = document.querySelector(".screen");
      const rect = screenElement ? screenElement.getBoundingClientRect() : null;
      return {
        visibleChildren: visible,
        screenRect: rect ? { x: rect.x, y: rect.y, width: rect.width, height: rect.height } : null,
        viewport: { width: window.innerWidth, height: window.innerHeight },
        documentFullscreenElement: Boolean(document.fullscreenElement),
        classPresent: document.documentElement.classList.contains("desktop-fullscreen"),
        activeElementId: document.activeElement ? document.activeElement.id : null,
        requestFullscreenCalls: window.__gateRequestFullscreenCalls ?? null,
      };
    })()`);
    checkedAfterEnter = builtItem()?.checked ?? null;
    isFullScreenInFullscreen = w4.win.isFullScreen();
  }

  // Reload while fullscreen: the preload re-runs, so main must re-send the state
  // on did-finish-load or the class is lost in a still-fullscreen window.
  let classAfterReload = null;
  let checkedAfterReload = null;
  let reloaded = false;
  if (entered) {
    const reloadEvent = waitForEvent(contents, "did-finish-load", 12000);
    contents.reloadIgnoringCache();
    reloaded = await reloadEvent;
    await pollPage(contents, `document.documentElement.classList.contains("desktop-fullscreen")`, 5000);
    classAfterReload = await contents.executeJavaScript(
      `document.documentElement.classList.contains("desktop-fullscreen")`,
    );
    checkedAfterReload = builtItem()?.checked ?? null;
  }

  // Esc exits through the preload's capture-phase keydown (no preventDefault).
  let isFullScreenAfterExit = w4.win.isFullScreen();
  let classAfterExit = null;
  let checkedAfterExit = null;
  if (entered) {
    const leaveEvent = waitForEvent(w4.win, "leave-full-screen", 12000);
    contents.sendInputEvent({ type: "keyDown", keyCode: "Escape" });
    contents.sendInputEvent({ type: "keyUp", keyCode: "Escape" });
    await leaveEvent;
    await pollPage(contents, `!document.documentElement.classList.contains("desktop-fullscreen")`, 5000);
    isFullScreenAfterExit = w4.win.isFullScreen();
    classAfterExit = await contents.executeJavaScript(
      `document.documentElement.classList.contains("desktop-fullscreen")`,
    );
    checkedAfterExit = builtItem()?.checked ?? null;
  }

  // Never quit from fullscreen, even on a failed transition.
  if (w4.win.isFullScreen()) {
    w4.win.setFullScreen(false);
    await waitForEvent(w4.win, "leave-full-screen", 12000);
  }

  disposeFullscreen();
  ipcMain.removeListener("lf:fullscreen-escape", escapeCounter);
  w4.dispose();
  w4.destroy();

  return {
    builtInstanceLinked: linkedItem !== null && linkedItem === fullscreenItem,
    menu: { topLevel: fullscreenMenu },
    injected,
    entered,
    isFullScreen: isFullScreenInFullscreen,
    requestFullscreenCalls: domInFullscreen?.requestFullscreenCalls ?? null,
    activeElementId: domInFullscreen?.activeElementId ?? null,
    classPresent: domInFullscreen?.classPresent ?? null,
    visibleChildren: domInFullscreen?.visibleChildren ?? null,
    screenRect: domInFullscreen?.screenRect ?? null,
    viewport: domInFullscreen?.viewport ?? null,
    documentFullscreenElement: domInFullscreen?.documentFullscreenElement ?? null,
    checkedAfterEnter,
    checkedAfterReload,
    checkedAfterExit,
    reloaded,
    classAfterReload,
    classAfterExit,
    isFullScreenAfterExit,
    escapes: escapeCount,
    consoleProbeCaptured: consoleMessages.some(isConsoleProbe),
    console: dedupeConsoleProblems(consoleMessages.filter(entry => !isConsoleProbe(entry))),
  };
}

async function runWindowStage() {
  installPermissionGuards(session.defaultSession);

  const receivedTitles = [];
  let lastCaps = null;
  ipcMain.on("lf:title", (_event, title) => {
    receivedTitles.push(title);
  });
  ipcMain.on("lf:preload-caps", (_event, caps) => {
    lastCaps = caps;
  });

  const openExternalCalls = [];
  const willNavigate = [];
  let readyToShow = false;

  // W1: the visible production window. It stays alive through the bounds and
  // menu steps added by later tasks; until those exist, the stage ends here.
  const w1 = await createGateWindow({
    label: "W1",
    show: true,
    openExternal: url => openExternalCalls.push(url),
    beforeLoad: win => {
      win.once("ready-to-show", () => {
        readyToShow = true;
      });
      win.webContents.on("will-navigate", (event, legacyUrl) => {
        willNavigate.push(event?.url ?? legacyUrl);
      });
    },
  });

  const contents = w1.win.webContents;
  const prefs = contents.getLastWebPreferences();
  const pageGlobals = await contents.executeJavaScript(`({
    require: typeof require,
    process: typeof process,
    module: typeof module,
    exports: typeof exports
  })`);
  const statusText = await contents.executeJavaScript(
    `document.querySelector("#status")?.textContent ?? null`,
  );
  const recentDocuments = app.getRecentDocuments();
  const originBefore = await contents.executeJavaScript("location.origin");

  // Navigation attempt: the guard must prevent it and hand the URL to the
  // external opener. The willNavigate recorder is separate from the opener.
  await contents.executeJavaScript(`location.href = "https://example.org/nav"`);
  await delay(400);
  const originAfter = await contents.executeJavaScript("location.origin");
  const navigationHandoff = [...openExternalCalls];

  // Window-open attempt with a cleared recorder, so the two handoffs cannot be
  // confused. setWindowOpenHandler denies and window.open returns null.
  openExternalCalls.length = 0;
  const openReturn = await contents.executeJavaScript(`window.open("https://example.com/")`);
  await delay(100);
  const windowOpenHandoff = [...openExternalCalls];

  const notification = await contents.executeJavaScript("Notification.requestPermission()");
  const fullscreenAllowed = permissionAllowed("fullscreen");
  const notificationsAllowed = permissionAllowed("notifications");

  const backgroundColor = w1.win.getBackgroundColor();
  const readyDeadline = Date.now() + 10000;
  while (!readyToShow && Date.now() < readyDeadline) await delay(50);
  await delay(100);
  const visible = w1.win.isVisible();
  const normalBounds = w1.win.getNormalBounds();
  const minSize = w1.win.getMinimumSize();
  // Production centers on the primary display (WR-06); use the same work area
  // here so the default-bounds baseline exercises that path on any platform.
  const primaryArea = screen.getPrimaryDisplay()?.workArea ?? null;
  const defaultBounds = restoreBounds(null, screen.getAllDisplays(), undefined, undefined, primaryArea);
  const expectedBackground = readPlayerBackground();

  const titleBefore = w1.win.getTitle();
  const bodyBefore = await contents.executeJavaScript("document.body.innerText");

  const injected = await injectFixture(contents, FIXTURE);
  await waitFor(
    contents,
    `(() => {
      const status = document.querySelector("#status");
      const text = status ? status.textContent || "" : "";
      return text.startsWith("Playing") ? text : null;
    })()`,
    30000,
    "the playing state",
  );
  // The title IPC is asynchronous; wait for the system title before sampling.
  const titleDeadline = Date.now() + 5000;
  while (Date.now() < titleDeadline && !receivedTitles.includes("LibFuturo NES Player")) {
    await delay(50);
  }
  const titleAfter = w1.win.getTitle();
  const bodyAfter = await contents.executeJavaScript("document.body.innerText");
  const lastIpc = receivedTitles.length > 0 ? receivedTitles[receivedTitles.length - 1] : null;

  let indexHtml = "";
  try {
    indexHtml = fs.readFileSync(path.join(payloadRoot(), "index.html"), "utf8");
  } catch {
    indexHtml = "";
  }

  // Bounds save: move/resize W1 to a known on-screen rect and let the 500 ms
  // debounce write it. Do not destroy W1 here; the menu step (26-02) inserts
  // before the single destroy point below.
  const displays = screen.getAllDisplays();
  const boundsArea = primaryArea ?? displays[0]?.workArea ?? { x: 0, y: 33, width: 1512, height: 883 };
  const knownRect = {
    x: boundsArea.x + 40,
    y: boundsArea.y + 40,
    width: Math.max(960, Math.min(1100, boundsArea.width - 80)),
    height: Math.max(600, Math.min(720, boundsArea.height - 80)),
  };
  const stateFile = path.join(app.getPath("userData"), "window-state.json");
  w1.win.setBounds(knownRect);
  await delay(700);
  const savedBounds = readWindowState(stateFile);
  const normalAfterMove = w1.win.getNormalBounds();

  // Menu step: install the production menu on W1 with the packaged template,
  // dump the built menu, then click the non-accelerator Reload Player item and
  // prove the page reloads. W1 is still alive; the single destroy point is below.
  let finishLoads = 0;
  contents.on("did-finish-load", () => {
    finishLoads += 1;
  });
  const { menu } = installMenu({
    isPackaged: true,
    win: w1.win,
    help: buildHelpItems({ openNotices: () => {}, showUpdates: () => {} }),
    // The production menu shape includes File > Open Game…; the no-op handler
    // keeps this stage's observations unchanged.
    openGame: () => {},
  });
  const builtMenu = Menu.getApplicationMenu();
  const reloadItem = menu.getMenuItemById(RELOAD_ITEM_ID);
  const menuTopLevel = dumpMenu(builtMenu);
  const loadsBefore = finishLoads;
  if (typeof reloadItem?.click === "function") reloadItem.click();
  const reloadDeadline = Date.now() + 10000;
  while (finishLoads === loadsBefore && Date.now() < reloadDeadline) await delay(50);
  await delay(100);
  const menuObserved = {
    topLevel: menuTopLevel,
    reload: {
      id: reloadItem?.id ?? null,
      accelerator: reloadItem?.accelerator ?? null,
      loadsBefore,
      loadsAfter: finishLoads,
    },
  };

  const windowObserved = {
    sandboxPrefs: {
      sandbox: prefs?.sandbox ?? null,
      contextIsolation: prefs?.contextIsolation ?? null,
      nodeIntegration: prefs?.nodeIntegration ?? null,
      webSecurity: prefs?.webSecurity ?? null,
      webviewTag: prefs?.webviewTag ?? null,
    },
    preloadCaps: lastCaps,
    pageGlobals,
    originBefore,
    originAfter,
    willNavigate,
    windowOpen: { returnedNull: openReturn === null, handled: windowOpenHandoff },
    navigationHandoff,
    notification,
    permissions: { fullscreenAllowed, notificationsAllowed },
    backgroundColor,
    expectedBackground,
    readyToShow,
    visible,
    normalBounds,
    defaultBounds,
    minSize,
    title: {
      before: titleBefore,
      after: titleAfter,
      received: [...receivedTitles],
      lastIpc,
      lastIpcEqualsWindow: lastIpc === titleAfter,
      includesNeutral: receivedTitles.includes("LibFuturo Player"),
      bodyBefore,
      bodyAfter,
      fixtureBase: FIXTURE ? path.basename(FIXTURE) : null,
    },
    status: statusText,
    copyInIndex: typeof statusText === "string" && statusText.length > 0
      ? indexHtml.includes(statusText)
      : false,
    recentDocuments,
    injected,
    boundsSave: { saved: savedBounds, normal: normalAfterMove },
    menu: menuObserved,
  };

  // Single W1 dispose/destroy point. Later tasks insert their steps before this.
  w1.destroy();

  // W2: restore from the saved file. Hidden, then destroyed before W3 exists.
  const w2 = await createGateWindow({ show: false, label: "W2" });
  const restoredBounds = w2.win.getNormalBounds();
  w2.destroy();

  // W3: an off-screen saved rect must fall back to the computed default.
  writeWindowState(stateFile, { x: -5000, y: -5000, width: 1280, height: 800 });
  const w3 = await createGateWindow({ show: false, label: "W3" });
  const offscreenBounds = w3.win.getNormalBounds();
  w3.destroy();

  windowObserved.boundsRestore = { saved: savedBounds, observed: restoredBounds };
  windowObserved.boundsOffscreen = { expected: defaultBounds, observed: offscreenBounds };

  // W4: the fullscreen stage, last, so exactly one native transition happens
  // per run and it is exited before quitting.
  windowObserved.fullscreen = await runFullscreenStage();

  return { ...baseReceipt(), window: windowObserved };
}

// --- open stage -----------------------------------------------------------
// Hidden end-to-end proof for OPEN-01 (and OPEN-06 in later tasks): the
// production intake, dialog wrapper and menu item against the real payload,
// with a stub showOpenDialog. No window is shown; the one visible fullscreen
// transition stays in the window stage, last.

async function waitForOpenReady(contents, label) {
  await waitFor(
    contents,
    `(() => {
      const input = document.querySelector("#file");
      return document.documentElement.dataset.player === "ready" &&
        input && !input.disabled ? true : null;
    })()`,
    30000,
    `${label} player ready predicate`,
  );
}

async function runOpenStage() {
  const dialogCalls = [];
  let gateWin = null;
  let dialogResult = { canceled: false, filePaths: [FIXTURE] };

  // A rejection must report through the page's status line, never a native
  // dialog. Record (and neutralize) any native message box for this stage.
  const nativeDialogs = [];
  const originalShowMessageBox = dialog.showMessageBox;
  const originalShowErrorBox = dialog.showErrorBox;
  dialog.showMessageBox = () => {
    nativeDialogs.push("showMessageBox");
    return Promise.resolve({ response: 0 });
  };
  dialog.showErrorBox = () => {
    nativeDialogs.push("showErrorBox");
  };

  // The intake exists before the window so the preload's one-shot lf:open-ready
  // is authorized. The window ref is assigned in beforeLoad, before loadURL, so
  // the readiness message always finds it.
  const intake = createIntake({ ipc: ipcMain, getWindow: () => gateWin, isAuthorizedEvent });
  const showOpenDialog = async (target, options) => {
    dialogCalls.push({ win: target, options });
    return dialogResult;
  };
  // Record the intake's return value for the dialog path so a rejection's
  // reason enum can be asserted from the receipt, not only inferred from copy.
  let lastIntakeResult = null;
  const openGame = () => openGameDialog({
    win: gateWin,
    showOpenDialog,
    openPath: target => {
      const result = intake.openPath(target);
      Promise.resolve(result).then(value => {
        lastIntakeResult = value;
      }).catch(() => {});
      return result;
    },
  });

  const gate = await createGateWindow({
    label: "O1",
    show: false,
    beforeLoad: win => {
      gateWin = win;
    },
  });
  const win = gate.win;
  const contents = win.webContents;

  // Record the lf:open-game payload shape from the moment the window exists and
  // before the menu click. Only the keys, basename and byte length are recorded.
  const gamePayloads = [];
  const originalSend = win.webContents.send.bind(win.webContents);
  win.webContents.send = (channel, ...args) => {
    if (channel === GAME_CHANNEL) {
      const payload = args[0] ?? {};
      gamePayloads.push({
        keys: Object.keys(payload).sort(),
        // Insertion order is the wire order; the privacy check asserts it is
        // exactly ["name", "bytes"].
        rawKeys: Object.keys(payload),
        name: payload.name ?? null,
        byteLength: payload.bytes?.length ?? payload.bytes?.byteLength ?? null,
      });
    }
    return originalSend(channel, ...args);
  };

  const willNavigate = [];
  contents.on("will-navigate", (event, legacyUrl) => {
    willNavigate.push(event?.url ?? legacyUrl);
  });

  const { menu } = installMenu({ isPackaged: true, win, openGame, help: [] });
  const topLevel = dumpMenu(Menu.getApplicationMenu());
  const item = menu.getMenuItemById(OPEN_GAME_ITEM_ID);

  await waitForOpenReady(contents, "O1");
  if (typeof item?.click === "function") item.click();
  await waitFor(
    contents,
    `(() => {
      const status = document.querySelector("#status");
      const text = status ? status.textContent || "" : "";
      return text.startsWith("Playing") ? text : null;
    })()`,
    30000,
    "the O1 playing state",
  );

  const titleDeadline = Date.now() + 5000;
  while (Date.now() < titleDeadline && win.getTitle() !== "LibFuturo NES Player") {
    await delay(50);
  }

  const documentTitle = await contents.executeJavaScript("document.title");
  const windowTitle = win.getTitle();
  const bodyText = await contents.executeJavaScript("document.body.innerText");
  const origin = await contents.executeJavaScript("location.origin");
  const recentDocuments = app.getRecentDocuments();

  // --- headerless .bin region prompt (OPEN-01) -----------------------------
  const headerless = FIXTURE ? path.join(path.dirname(FIXTURE), "headerless.bin") : null;
  const statusBeforeBin = await contents.executeJavaScript(
    `document.querySelector("#status")?.textContent ?? null`,
  );
  const dialogsBeforeBin = nativeDialogs.length;
  dialogResult = { canceled: false, filePaths: [headerless] };
  if (typeof item?.click === "function") item.click();
  const binPromptShown = await pollPage(
    contents,
    `(() => { const p = document.querySelector("#pending"); return p && !p.hidden ? true : false; })()`,
    10000,
  );
  const binPrompt = await contents.executeJavaScript(`(() => {
    const pending = document.querySelector("#pending");
    const status = document.querySelector("#status");
    return {
      pendingVisible: pending ? !pending.hidden : null,
      actions: pending
        ? [...pending.querySelectorAll("button")].map(button => button.dataset.action ?? null)
        : [],
      status: status ? status.textContent : null,
    };
  })()`);
  // Choose the page's own NTSC action; the page loads and the prompt closes.
  await contents.executeJavaScript(
    `document.querySelector('#pending button[data-action="ntsc"]')?.click() ?? null`,
  );
  const promptClosed = await pollPage(
    contents,
    `(() => { const p = document.querySelector("#pending"); return p && p.hidden ? true : false; })()`,
    10000,
  );
  await waitFor(
    contents,
    `(() => {
      const status = document.querySelector("#status");
      const text = status ? status.textContent || "" : "";
      return text.startsWith("Playing") ? text : null;
    })()`,
    30000,
    "the O1 a78 playing state",
  );
  const binStep = {
    shown: binPromptShown,
    pendingVisible: binPrompt.pendingVisible,
    actions: binPrompt.actions,
    statusUnchanged: binPrompt.status === statusBeforeBin,
    promptClosed,
    nativeDialogs: nativeDialogs.length - dialogsBeforeBin,
  };

  // --- canceled dialog changes nothing (OPEN-01) ---------------------------
  const readOpenState = () => contents.executeJavaScript(`(() => {
    const input = document.querySelector("#file");
    const pending = document.querySelector("#pending");
    const status = document.querySelector("#status");
    return {
      status: status ? status.textContent : null,
      files: input ? input.files.length : null,
      pendingHidden: pending ? pending.hidden : null,
    };
  })()`);
  const cancelBefore = await readOpenState();
  const titleBeforeCancel = win.getTitle();
  const payloadsBeforeCancel = gamePayloads.length;
  dialogResult = { canceled: true };
  if (typeof item?.click === "function") item.click();
  await delay(500);
  const cancelAfter = await readOpenState();
  const titleAfterCancel = win.getTitle();
  const cancelStep = {
    statusUnchanged: cancelAfter.status === cancelBefore.status,
    filesUnchanged: cancelAfter.files === cancelBefore.files,
    pendingUnchanged: cancelAfter.pendingHidden === cancelBefore.pendingHidden,
    titleUnchanged: titleAfterCancel === titleBeforeCancel,
    openGameSent: gamePayloads.length - payloadsBeforeCancel,
  };

  // --- rejection dwell (OPEN-06) -------------------------------------------
  const statusBeforeDwell = await contents.executeJavaScript(
    `document.querySelector("#status")?.textContent ?? null`,
  );
  const ringBefore = await contents.executeJavaScript(
    `window.__ring && Number.isInteger(window.__ring.advances) ? window.__ring.advances : null`,
  );
  const gameLoadedMessages = [];
  const onGameLoaded = (_event, payload) => gameLoadedMessages.push(payload?.loaded === true);
  ipcMain.on("lf:game-loaded", onGameLoaded);
  const readStatus = () => contents.executeJavaScript(`(() => {
    const status = document.querySelector("#status");
    return status ? {
      text: status.textContent,
      role: status.getAttribute("role"),
      live: status.getAttribute("aria-live"),
    } : null;
  })()`);
  // A ring repaint can land between the page's write and the dwell re-assert;
  // retry briefly so a sample reads the shell copy, not that race.
  const sampleStatus = async () => {
    let value = await readStatus();
    for (let attempt = 0; attempt < 4; attempt += 1) {
      if (value && value.text !== statusBeforeDwell) return value;
      await delay(15);
      value = await readStatus();
    }
    return value;
  };
  const dialogsBeforeDwell = nativeDialogs.length;
  const rejectedDir = path.join(process.cwd(), ".local", "phase28", "rejected.nes");
  fs.mkdirSync(rejectedDir, { recursive: true });
  const rejection = await intake.openPath(rejectedDir);
  await delay(100);
  const sample100 = await sampleStatus();
  await delay(400);
  const sample500 = await sampleStatus();
  await delay(500);
  const sample1000 = await sampleStatus();
  await delay(1700); // ~2.7 s after the write: the dwell has stopped
  const restored = await readStatus();
  const ringAfter = await contents.executeJavaScript(
    `window.__ring && Number.isInteger(window.__ring.advances) ? window.__ring.advances : null`,
  );
  ipcMain.removeListener("lf:game-loaded", onGameLoaded);
  const dwellStep = {
    reason: rejection?.reason ?? null,
    samples: [sample100, sample500, sample1000],
    statusBefore: statusBeforeDwell,
    restored,
    ringBefore,
    ringAfter,
    gameLoadedMessages,
    nativeDialogs: nativeDialogs.length - dialogsBeforeDwell,
  };

  // --- two rejections inside one dwell (WR-03) -----------------------------
  // A second rejection must start a fresh 2.5 s dwell, not inherit the first
  // rejection's timer. The rejections are 1.2 s apart; the first timer would
  // fire at ~1.3 s after the second write, so sampling 1.6 s after the second
  // write catches the regression (copy cleared early) without waiting out the
  // full second dwell. Then wait past the second dwell and require a restore.
  const rejectedDirB = path.join(process.cwd(), ".local", "phase28", "rejected-b.nes");
  fs.mkdirSync(rejectedDirB, { recursive: true });
  const rapidBefore = await readStatus();
  await intake.openPath(rejectedDir);
  await delay(1200);
  await intake.openPath(rejectedDirB);
  await delay(1600);
  const rapidHeld = await readStatus();
  await delay(1200);
  const rapidRestored = await readStatus();
  // The not-file copy is declared later (in the rejects section), so use a local
  // literal here to avoid the temporal dead zone.
  const notFileCopy = "That is not a game file. Choose a file, not a folder or device.";
  const rapidDwell = {
    heldAt1600: rapidHeld?.text === notFileCopy,
    restored: typeof rapidBefore?.text === "string" && rapidRestored?.text === rapidBefore.text,
  };

  // --- drag and drop (OPEN-05) ---------------------------------------------
  // A supported drop shows the CSP-safe overlay, prevents default navigation,
  // reads the bytes and loads through the same injection route.
  const dragBytes = fs.readFileSync(FIXTURE).toString("base64");
  const drag = await contents.executeJavaScript(`(() => {
    const binary = atob(${JSON.stringify(dragBytes)});
    const view = new Uint8Array(binary.length);
    for (let index = 0; index < binary.length; index += 1) view[index] = binary.charCodeAt(index);
    const file = new File([view], "input.nes", { type: "application/octet-stream" });
    const transfer = new DataTransfer();
    transfer.items.add(file);
    const over = new DragEvent("dragover", { bubbles: true, cancelable: true, dataTransfer: transfer });
    document.documentElement.dispatchEvent(over);
    const attribute = document.documentElement.hasAttribute("data-drag-over");
    const overlay = getComputedStyle(document.body, "::after").content;
    const dropped = new DragEvent("drop", { bubbles: true, cancelable: true, dataTransfer: transfer });
    document.documentElement.dispatchEvent(dropped);
    return {
      overPrevented: over.defaultPrevented,
      dropPrevented: dropped.defaultPrevented,
      attribute,
      overlay,
      attributeAfterDrop: document.documentElement.hasAttribute("data-drag-over"),
    };
  })()`);
  await waitForTitle(win, "LibFuturo NES Player", 30000);
  const dragTitle = win.getTitle();
  const dragOrigin = await contents.executeJavaScript("location.origin");

  // A dropped headerless .bin shows the page's region prompt with the status
  // unchanged; the page's own NTSC action then loads it.
  const headerlessPath = FIXTURE ? path.join(path.dirname(FIXTURE), "headerless.bin") : null;
  const binBytes = headerlessPath ? fs.readFileSync(headerlessPath).toString("base64") : "";
  const statusBeforeBinDrop = await contents.executeJavaScript(
    `document.querySelector("#status")?.textContent ?? null`,
  );
  await contents.executeJavaScript(`(() => {
    const binary = atob(${JSON.stringify(binBytes)});
    const view = new Uint8Array(binary.length);
    for (let index = 0; index < binary.length; index += 1) view[index] = binary.charCodeAt(index);
    const file = new File([view], "headerless.bin", { type: "application/octet-stream" });
    const transfer = new DataTransfer();
    transfer.items.add(file);
    const dropped = new DragEvent("drop", { bubbles: true, cancelable: true, dataTransfer: transfer });
    document.documentElement.dispatchEvent(dropped);
    return null;
  })()`);
  const binDropShown = await pollPage(
    contents,
    `(() => { const p = document.querySelector("#pending"); return p && !p.hidden ? true : false; })()`,
    10000,
  );
  const binDropStatus = await contents.executeJavaScript(
    `document.querySelector("#status")?.textContent ?? null`,
  );
  const binDropStep = {
    pendingVisible: binDropShown,
    statusUnchanged: binDropStatus === statusBeforeBinDrop,
    status: binDropStatus,
  };
  await contents.executeJavaScript(
    `document.querySelector('#pending button[data-action="ntsc"]')?.click() ?? null`,
  );
  await pollPage(
    contents,
    `(() => { const p = document.querySelector("#pending"); return p && p.hidden ? true : false; })()`,
    10000,
  );
  await waitForTitle(win, "LibFuturo Atari 7800 Player", 30000);

  // A 65 MiB drop is rejected before any read: bounded copy, no load, and the
  // current game keeps advancing.
  const ringBeforeDrop = await contents.executeJavaScript(
    `window.__ring && Number.isInteger(window.__ring.advances) ? window.__ring.advances : null`,
  );
  const titleBeforeTooLarge = win.getTitle();
  await contents.executeJavaScript(`(() => {
    const size = 65 * 1024 * 1024;
    const file = new File([new ArrayBuffer(size)], "huge.nes", { type: "application/octet-stream" });
    const transfer = new DataTransfer();
    transfer.items.add(file);
    const dropped = new DragEvent("drop", { bubbles: true, cancelable: true, dataTransfer: transfer });
    document.documentElement.dispatchEvent(dropped);
    return null;
  })()`);
  const tooLargeCopy = "That game file is too large to open (over 64 MiB).";
  const tooLargeStatus = await pollForText(contents, tooLargeCopy, 5000);
  await delay(200);
  const ringAfterDrop = await contents.executeJavaScript(
    `window.__ring && Number.isInteger(window.__ring.advances) ? window.__ring.advances : null`,
  );
  const tooLargeStep = {
    copy: tooLargeStatus,
    titleUnchanged: win.getTitle() === titleBeforeTooLarge,
    ringBefore: ringBeforeDrop,
    ringAfter: ringAfterDrop,
  };

  // An unsupported extension is rejected before the bytes are read.
  const unsupportedCopy = "That file type is not a game file. Choose a .nes, .a78 or .bin file.";
  await contents.executeJavaScript(`(() => {
    const file = new File([new Uint8Array([1, 2, 3, 4])], "notes.txt", { type: "text/plain" });
    const transfer = new DataTransfer();
    transfer.items.add(file);
    const dropped = new DragEvent("drop", { bubbles: true, cancelable: true, dataTransfer: transfer });
    document.documentElement.dispatchEvent(dropped);
    return null;
  })()`);
  const unsupportedStatus = await pollForText(contents, unsupportedCopy, 5000);

  const dragStep = {
    over: { prevented: drag.overPrevented, attribute: drag.attribute, overlay: drag.overlay },
    drop: {
      prevented: drag.dropPrevented,
      title: dragTitle,
      attributeAfter: drag.attributeAfterDrop,
    },
    origin: dragOrigin,
    bin: binDropStep,
    tooLarge: tooLargeStep,
    unsupported: { copy: unsupportedStatus },
  };

  // --- intake rejections on real filesystem objects (OPEN-06) --------------
  // Each target carries a supported extension except the .txt row, so the
  // directory, device and oversized rows reach not-file/not-file/too-large
  // instead of being short-circuited as unsupported. Every row must leave the
  // current game advancing, change no title, inject nothing and open no native
  // dialog. The native-dialog stubs stay installed for the whole stage.
  const NOT_FILE_COPY = "That is not a game file. Choose a file, not a folder or device.";
  const TOO_LARGE_COPY = "That game file is too large to open (over 64 MiB).";
  const UNSUPPORTED_COPY = "That file type is not a game file. Choose a .nes, .a78 or .bin file.";

  const rejectsRoot = path.join(process.cwd(), ".local", "phase28", "rejects");
  fs.rmSync(rejectsRoot, { recursive: true, force: true });
  fs.mkdirSync(rejectsRoot, { recursive: true });
  const dirTarget = path.join(rejectsRoot, "dir.nes");
  fs.mkdirSync(dirTarget, { recursive: true });
  const zeroTarget = path.join(rejectsRoot, "zero.nes");
  if (process.platform !== "win32") fs.symlinkSync("/dev/zero", zeroTarget);
  const hugeTarget = path.join(rejectsRoot, "huge.nes");
  fs.writeFileSync(hugeTarget, "");
  fs.truncateSync(hugeTarget, 67108865);
  const txtTarget = path.join(rejectsRoot, "notes.txt");
  fs.writeFileSync(txtTarget, "not a game file\n");

  // The first three dialog clicks (initial open, .bin, cancel) own the
  // open-dialog assertion; the rejection and last-wins clicks are recorded
  // separately below.
  const dialogCallsBeforeRejects = dialogCalls.length;

  const readRejectSurface = async () => {
    const page = await contents.executeJavaScript(`(() => {
      const status = document.querySelector("#status");
      const pending = document.querySelector("#pending");
      return {
        status: status ? status.textContent : null,
        documentTitle: document.title,
        pendingHidden: pending ? pending.hidden : null,
        ring: window.__ring && Number.isInteger(window.__ring.advances) ? window.__ring.advances : null,
      };
    })()`);
    return { ...page, windowTitle: win.getTitle() };
  };

  const runRejection = async (target, expectedCopy) => {
    const before = await readRejectSurface();
    const sendsBefore = gamePayloads.length;
    lastIntakeResult = null;
    dialogResult = { canceled: false, filePaths: [target] };
    if (typeof item?.click === "function") item.click();
    await delay(400);
    // The dwell re-asserts the copy while the page repaints its previous text,
    // so poll briefly for the exact copy instead of sampling one instant.
    const statusCopy = await pollForText(contents, expectedCopy, 3000);
    const after = await readRejectSurface();
    return {
      reason: lastIntakeResult?.reason ?? null,
      status: statusCopy,
      documentTitle: after.documentTitle,
      windowTitle: after.windowTitle,
      titleUnchanged: after.windowTitle === before.windowTitle,
      injections: gamePayloads.length - sendsBefore,
      pendingUnchanged: after.pendingHidden === before.pendingHidden,
      ringBefore: before.ring,
      ringAfter: after.ring,
    };
  };

  const rejectRows = {
    directory: await runRejection(dirTarget, NOT_FILE_COPY),
    device: process.platform === "win32"
      ? { skipped: true }
      : await runRejection(zeroTarget, NOT_FILE_COPY),
    tooLarge: await runRejection(hugeTarget, TOO_LARGE_COPY),
    unsupported: await runRejection(txtTarget, UNSUPPORTED_COPY),
  };
  const nativeDialogsObserved = {
    showMessageBox: nativeDialogs.filter(name => name === "showMessageBox").length,
    showErrorBox: nativeDialogs.filter(name => name === "showErrorBox").length,
  };

  // --- rapid opens are last-wins (success criterion 5) --------------------
  // Two clicks with no wait: the intake generation counter discards the older
  // read, so the final state is the Atari 7800 file with one window.
  const a78Input = process.env.LIBFUTURO_GATE_FIXTURE_A78 ||
    (FIXTURE ? path.join(path.dirname(FIXTURE), "input.a78") : "");
  dialogResult = { canceled: false, filePaths: [FIXTURE] };
  if (typeof item?.click === "function") item.click();
  dialogResult = { canceled: false, filePaths: [a78Input] };
  if (typeof item?.click === "function") item.click();
  await waitFor(contents, PLAYING, 30000, "the last-wins playing state");
  await waitForTitle(win, "LibFuturo Atari 7800 Player", 30000);
  const lastWins = {
    title: win.getTitle(),
    status: await contents.executeJavaScript(`document.querySelector("#status")?.textContent ?? null`),
    windowCount: BrowserWindow.getAllWindows().length,
    origin: await contents.executeJavaScript("location.origin"),
  };

  // --- path privacy at the shipped consumer boundary ----------------------
  // The first accepted payload is the fixture; only its basename may appear in
  // any rendered surface, and its keys are exactly name and bytes.
  const firstAccepted = gamePayloads[0] ?? {};
  const privacy = {
    body: await contents.executeJavaScript("document.body.innerText"),
    documentTitle: await contents.executeJavaScript("document.title"),
    windowTitle: win.getTitle(),
    fixtureDir: FIXTURE ? path.dirname(FIXTURE) : null,
    fullPath: FIXTURE || null,
    fixtureBase: FIXTURE ? path.basename(FIXTURE) : null,
    payloadKeys: firstAccepted.rawKeys ?? null,
    payloadName: firstAccepted.name ?? null,
  };

  dialog.showMessageBox = originalShowMessageBox;
  dialog.showErrorBox = originalShowErrorBox;
  gate.destroy();

  return {
    ...baseReceipt(),
    open: {
      menu: { topLevel },
      // The first three clicks own the open-dialog assertion; the rejection and
      // last-wins clicks are counted separately so that assertion stays focused.
      dialogCalls: dialogCalls.slice(0, dialogCallsBeforeRejects).map(call => call.options),
      dialogCallTotal: dialogCalls.length,
      fixtureBase: FIXTURE ? path.basename(FIXTURE) : null,
      fixtureDir: FIXTURE ? path.dirname(FIXTURE) : null,
      payloads: gamePayloads,
      documentTitle,
      windowTitle,
      bodyText,
      origin,
      willNavigate,
      recentDocuments,
      bin: binStep,
      cancel: cancelStep,
      dwell: { ...dwellStep, rapid: rapidDwell },
      drag: dragStep,
      rejects: { rows: rejectRows, nativeDialogs: nativeDialogsObserved },
      lastWins,
      privacy,
    },
  };
}

// --- lifecycle stage ------------------------------------------------------
// Hidden end-to-end proof for WIN-07: the native About options, the built
// appMenu about item, and one shell-owned notices window opened from the real
// footer click. No window is shown; the one visible fullscreen transition stays
// in the window stage, last.

function appMenuAbout(menu) {
  const top = Array.isArray(menu?.items)
    ? menu.items.find(item => typeof item.role === "string" && item.role.toLowerCase() === "appmenu")
    : null;
  const child = Array.isArray(top?.submenu?.items)
    ? top.submenu.items.find(item => (item.role ?? "").toLowerCase() === "about")
    : null;
  return child ? { role: child.role, accelerator: child.accelerator ?? null } : null;
}

function helpLabelsOf(menu) {
  const top = Array.isArray(menu?.items) ? menu.items.find(item => item.label === "Help") : null;
  return Array.isArray(top?.submenu?.items) ? top.submenu.items.map(item => item.label) : [];
}

function webPreferencesOf(win) {
  const prefs = win?.webContents?.getLastWebPreferences?.() ?? {};
  return {
    sandbox: prefs.sandbox ?? null,
    contextIsolation: prefs.contextIsolation ?? null,
    nodeIntegration: prefs.nodeIntegration ?? null,
    webSecurity: prefs.webSecurity ?? null,
    webviewTag: prefs.webviewTag ?? null,
    hasPreload: Boolean(prefs.preload),
  };
}

// Read the notices document from inside its own sandboxed window: content type,
// body, first line, the shared CSP header and the page globals.
async function readNoticesPage(contents) {
  return contents.executeJavaScript(`(async () => {
    const text = document.body ? document.body.innerText : "";
    let csp = null;
    try {
      const response = await fetch("app://libfuturo/NOTICE.md", { cache: "no-store" });
      csp = response.headers.get("content-security-policy");
    } catch (error) {
      csp = "error:" + ((error && error.name) || error);
    }
    return {
      contentType: document.contentType,
      bodyLength: text.length,
      firstLine: text.split("\\n")[0] ?? null,
      csp,
      globals: { require: typeof require, process: typeof process, module: typeof module },
    };
  })()`);
}

async function runLifecycleStage() {
  const aboutOptions = installAbout({ app, payloadRoot: payloadRoot() });
  const manifestVersion = readPlayerVersion(payloadRoot());

  // L1-About/menu on P1: the production window factory and the production menu.
  const p1 = await createGateWindow({ show: false, label: "P1" });
  const p1Item = createFullscreenItem({ win: p1.win });
  installMenu({
    isPackaged: true,
    win: p1.win,
    fullscreenItem: p1Item,
    help: buildHelpItems({ openNotices: () => {}, showUpdates: () => {} }),
  });
  const builtMenu = Menu.getApplicationMenu();
  const aboutMenu = appMenuAbout(builtMenu);
  const helpLabels = helpLabelsOf(builtMenu);

  // L1-Notices on P1: the same IPC handler shape production uses, with the
  // gate's hidden notices opener.
  const notices = createNoticesOpener({ BrowserWindow, show: false });
  const onNotices = event => {
    if (isAuthorizedEvent(event, p1.win)) notices.open();
  };
  ipcMain.on("lf:notices", onNotices);

  const playerOriginBefore = await p1.win.webContents.executeJavaScript("location.origin");
  const playerUrlBefore = await p1.win.webContents.executeJavaScript("location.href");
  const playerWillNavigate = [];
  p1.win.webContents.on("will-navigate", (event, legacyUrl) => {
    playerWillNavigate.push(event?.url ?? legacyUrl);
  });

  const footerHref = await p1.win.webContents.executeJavaScript(
    `(() => { const link = document.querySelector("footer a"); return link ? link.href : null; })()`,
  );
  await p1.win.webContents.executeJavaScript(
    `document.querySelector("footer a")?.click() ?? null`,
  );
  const firstDeadline = Date.now() + 10000;
  while (!notices.getWindow() && Date.now() < firstDeadline) await delay(50);
  const firstNotices = notices.getWindow();
  const firstNoticesId = firstNotices ? firstNotices.id : null;

  // A second click must focus the existing window, never open another.
  await p1.win.webContents.executeJavaScript(
    `document.querySelector("footer a")?.click() ?? null`,
  );
  await delay(300);
  const secondNotices = notices.getWindow();
  const secondNoticesId = secondNotices ? secondNotices.id : null;
  const noticesWindowCount = BrowserWindow.getAllWindows()
    .filter(candidate => candidate !== p1.win && !candidate.isDestroyed()).length;

  let noticesUrl = null;
  let noticesTitle = null;
  let noticesPrefs = webPreferencesOf(null);
  let noticesPage = null;
  let noticesLoaded = false;
  if (secondNotices) {
    noticesLoaded = await pollPage(
      secondNotices.webContents,
      `document.readyState === "complete" && document.body ? document.body.innerText.length > 0 : false`,
      15000,
    );
    const titleDeadline = Date.now() + 5000;
    while (Date.now() < titleDeadline && secondNotices.getTitle() !== NOTICES_TITLE) await delay(50);
    noticesUrl = secondNotices.webContents.getURL();
    noticesTitle = secondNotices.getTitle();
    noticesPrefs = webPreferencesOf(secondNotices);
    try {
      noticesPage = await readNoticesPage(secondNotices.webContents);
    } catch (error) {
      noticesPage = { error: String((error && error.message) || error) };
    }
  }

  // Close the notices window, then prove the player never moved.
  if (secondNotices && !secondNotices.isDestroyed()) {
    const closed = waitForEvent(secondNotices, "closed", 5000);
    secondNotices.close();
    await closed;
  }
  await delay(100);
  const playerOriginAfter = await p1.win.webContents.executeJavaScript("location.origin");
  const playerUrlAfter = await p1.win.webContents.executeJavaScript("location.href");

  ipcMain.removeListener("lf:notices", onNotices);
  p1.destroy();

  // L1-Notices-control on P2: without the interception the same-origin guard
  // allows the navigation, proving the preload interception is required.
  const p2 = await createGateWindow({ show: false, label: "P2" });
  const controlNavigate = [];
  p2.win.webContents.on("will-navigate", (event, legacyUrl) => {
    controlNavigate.push(event?.url ?? legacyUrl);
  });
  const controlLoaded = waitForEvent(p2.win.webContents, "did-finish-load", 15000);
  try {
    await p2.win.webContents.executeJavaScript(`location.href = "NOTICE.md"`);
  } catch {
    // The navigation destroys the script context; the load event is the proof.
  }
  const controlNavigated = await controlLoaded;
  let controlUrl = null;
  try {
    controlUrl = await p2.win.webContents.executeJavaScript("location.href");
  } catch {
    controlUrl = null;
  }
  p2.destroy();

  // --- WIN-08 close hold steps ---------------------------------------------
  // Each step owns one hidden window; the close path destroys it, so no window
  // is reused. The stage's window-all-closed no-op keeps the gate alive.
  const holdStep = await runCloseStep({ label: "P3", fixture: FIXTURE, closeCalls: 1 });
  const secondStep = await runCloseStep({ label: "P4", fixture: FIXTURE, closeCalls: 2 });
  const noGameStep = await runCloseStep({ label: "P5", fixture: "", closeCalls: 1 });

  // --- WIN-09 export steps -------------------------------------------------
  const exportStep = await runExportStep();

  // --- WIN-10 preference write step ----------------------------------------
  const prefsWriteStep = await runPrefsWriteStep();

  // --- UPD-01 update step --------------------------------------------------
  const updatesStep = await runUpdatesStep();

  return {
    ...baseReceipt(),
    lifecycle: {
      about: {
        options: aboutOptions,
        showAboutPanel: typeof app.showAboutPanel,
        appVersion: app.getVersion(),
        manifestVersion,
        menuAbout: aboutMenu,
      },
      notices: {
        footerHref,
        playerOriginBefore,
        playerUrlBefore,
        playerOriginAfter,
        playerUrlAfter,
        willNavigate: playerWillNavigate,
        windowCount: noticesWindowCount,
        windowId: secondNoticesId,
        loaded: noticesLoaded,
        url: noticesUrl,
        title: noticesTitle,
        prefs: noticesPrefs,
        contentType: noticesPage?.contentType ?? null,
        bodyLength: noticesPage?.bodyLength ?? null,
        firstLine: noticesPage?.firstLine ?? null,
        csp: noticesPage?.csp ?? null,
        globals: noticesPage?.globals ?? null,
      },
      noticesSingle: {
        clicks: 2,
        count: noticesWindowCount,
        firstId: firstNoticesId,
        secondId: secondNoticesId,
        sameIdentity: firstNoticesId !== null && firstNoticesId === secondNoticesId,
      },
      noticesControl: {
        navigated: controlNavigated,
        willNavigate: controlNavigate,
        url: controlUrl,
      },
      help: { labels: helpLabels },
      closeHold: {
        closeCount: holdStep.closeCount,
        pagehideCount: holdStep.pagehideCount,
        holdMs: holdStep.holdMs,
        closed: holdStep.closed,
        destroyed: holdStep.destroyed,
        preventedCount: holdStep.preventedCount,
        firstClosePrevented: holdStep.firstClosePrevented,
        debug: {
          loadedObserved: holdStep.loadedObserved,
          trackerLoaded: holdStep.trackerLoaded,
          statusText: holdStep.statusText,
          messages: holdStep.messages,
        },
      },
      closeSecond: {
        closeCount: secondStep.closeCount,
        holdMs: secondStep.holdMs,
        closed: secondStep.closed,
        destroyed: secondStep.destroyed,
        preventedCount: secondStep.preventedCount,
      },
      closeNoGame: {
        closeCount: noGameStep.closeCount,
        pagehideCount: noGameStep.pagehideCount,
        held: noGameStep.closeCount > 1 || noGameStep.pagehideCount > 0,
        closed: noGameStep.closed,
      },
      export: exportStep,
      prefsWrite: prefsWriteStep,
      updates: updatesStep,
    },
  };
}

// --- WIN-08 close steps ---------------------------------------------------
// Each step composes the production window factory with the production
// game-loaded tracker and close hold, then observes one close path.

function createGameLoadedRecorder() {
  const messages = [];
  const handler = (_event, payload) => {
    messages.push({ loaded: payload?.loaded === true, at: Date.now() });
  };
  ipcMain.on("lf:game-loaded", handler);
  return {
    messages,
    waitForLoaded(expected, timeoutMs) {
      return pollCondition(() => messages.some(entry => entry.loaded === expected), timeoutMs);
    },
    dispose() {
      ipcMain.removeListener("lf:game-loaded", handler);
    },
  };
}

async function createLifecycleWindow({ label }) {
  const refs = { tracker: null, disposeLifecycle: null };
  const gate = await createGateWindow({
    label,
    beforeLoad: win => {
      refs.tracker = createGameLoadedTracker({ win });
      refs.disposeLifecycle = attachLifecycle(win, { isGameLoaded: refs.tracker.isGameLoaded });
    },
  });
  return { ...gate, tracker: refs.tracker, disposeLifecycle: refs.disposeLifecycle };
}

async function runCloseStep({ label, fixture = "", closeCalls = 1 }) {
  const recorder = createGameLoadedRecorder();
  const observed = {
    closeCount: 0,
    pagehideCount: 0,
    preventedCount: 0,
    firstClosePrevented: null,
    holdMs: null,
    closed: false,
    destroyed: false,
  };
  let gate = null;
  try {
    gate = await createLifecycleWindow({ label });
    const contents = gate.win.webContents;

    let loadedObserved = null;
    if (fixture) {
      // boot.mjs sets data-player="ready" after page.start attaches the file
      // handler; injecting earlier drops the change event.
      await waitFor(
        contents,
        `document.documentElement.dataset.player === "ready" ? true : null`,
        30000,
        `${label} player boot`,
      );
      await injectFixture(contents, fixture);
      loadedObserved = await recorder.waitForLoaded(true, 15000);
      if (!loadedObserved) throw new Error(`${label}: the game never reported loaded true`);
    } else {
      loadedObserved = await recorder.waitForLoaded(false, 5000);
    }
    observed.loadedObserved = loadedObserved;
    observed.messages = recorder.messages;
    observed.trackerLoaded = gate.tracker.isGameLoaded();
    try {
      observed.statusText = await contents.executeJavaScript(
        `document.querySelector("#status")?.textContent ?? null`,
      );
    } catch {
      observed.statusText = null;
    }

    // Count the pagehide the page actually observes; the preload dispatches it
    // synchronously on lf:pagehide.
    contents.on("console-message", details => {
      if (typeof details?.message === "string" && details.message.includes("GATE_PAGEHIDE")) {
        observed.pagehideCount += 1;
      }
    });
    await contents.executeJavaScript(GATE_PAGEHIDE_LISTENER);

    gate.win.on("close", event => {
      const prevented = event?.defaultPrevented === true;
      observed.closeCount += 1;
      if (prevented) observed.preventedCount += 1;
      if (observed.firstClosePrevented === null) observed.firstClosePrevented = prevented;
    });
    const closedPromise = new Promise(resolve => gate.win.once("closed", () => resolve(true)));

    const firstCloseAt = Date.now();
    for (let index = 0; index < closeCalls; index += 1) gate.win.close();
    const closedInTime = await Promise.race([closedPromise, delay(5000).then(() => false)]);
    observed.closed = closedInTime;
    observed.destroyed = gate.win.isDestroyed();
    observed.holdMs = closedInTime ? Date.now() - firstCloseAt : null;
    return observed;
  } finally {
    if (gate) {
      if (gate.tracker) gate.tracker.dispose();
      if (typeof gate.disposeLifecycle === "function") gate.disposeLifecycle();
      gate.destroy();
    }
    recorder.dispose();
  }
}

// --- WIN-09 export steps --------------------------------------------------
// The page's own export builds a blob and clicks an <a download>. The gate
// installs the production download handler with an injected save path so the
// native dialog never blocks a hidden run, then records every download from the
// session: the page export, an exact 64-byte synthetic blob and a cancel.

function filenameSafe(value) {
  return typeof value === "string" && value.endsWith(".sav") && value.length > 4 && !/[\\/]/.test(value);
}

async function runExportStep() {
  const exportDir = path.join(process.cwd(), ".local", "phase27", "export");
  fs.rmSync(exportDir, { recursive: true, force: true });
  fs.mkdirSync(exportDir, { recursive: true });

  const downloads = [];
  let chosenPath = path.join(exportDir, "page.sav");
  const chooseSavePath = () => chosenPath;
  const refs = { disposeDownloads: null, disposeRecorder: null };

  const p6 = await createGateWindow({
    show: false,
    label: "P6",
    beforeLoad: win => {
      refs.disposeDownloads = attachDownloads(session.defaultSession, {
        win,
        chooseSavePath,
        dialog: { showSaveDialogSync: () => null },
      });
      const recorder = (event, item, webContents) => {
        if (webContents !== win.webContents) return;
        const entry = {
          initiatorOrigin: item.getInitiatorOrigin(),
          filename: item.getFilename(),
          mime: item.getMimeType(),
          totalBytes: item.getTotalBytes(),
          doneStates: [],
        };
        item.on("done", (_event, state) => entry.doneStates.push(state));
        downloads.push(entry);
      };
      session.defaultSession.on("will-download", recorder);
      refs.disposeRecorder = () => session.defaultSession.removeListener("will-download", recorder);
    },
  });

  const contents = p6.win.webContents;
  await waitFor(
    contents,
    `document.documentElement.dataset.player === "ready" ? true : null`,
    30000,
    "P6 player boot",
  );
  await injectFixture(contents, FIXTURE);
  await waitFor(
    contents,
    `(() => {
      const button = document.querySelector("#export");
      return button && !button.disabled ? true : null;
    })()`,
    30000,
    "P6 export enabled",
  );

  // L3-Export-page: the real page export.
  await contents.executeJavaScript(`document.querySelector("#export").click()`);
  await pollCondition(() => downloads[0]?.doneStates.includes("completed"), 15000);
  const pageDownload = downloads[0] ?? null;
  const pagePath = path.join(exportDir, "page.sav");
  const pageBytes = fs.existsSync(pagePath) ? fs.statSync(pagePath).size : 0;
  const originAfterPage = await contents.executeJavaScript("location.origin");

  // L3-Export-sync: a known 64-byte blob, compared byte for byte.
  chosenPath = path.join(exportDir, "probe-save.sav");
  const probeBytes = Buffer.from(Array.from({ length: 64 }, (_value, index) => index));
  await contents.executeJavaScript(`(() => {
    const bytes = new Uint8Array(64);
    for (let index = 0; index < 64; index += 1) bytes[index] = index;
    const blob = new Blob([bytes], { type: "application/octet-stream" });
    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = "probe-save.sav";
    document.body.append(link);
    link.click();
    link.remove();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
    return true;
  })()`);
  await pollCondition(() => downloads[1]?.doneStates.includes("completed"), 15000);
  const syncDownload = downloads[1] ?? null;
  const probePath = path.join(exportDir, "probe-save.sav");
  const probeWritten = fs.existsSync(probePath) ? fs.readFileSync(probePath) : Buffer.alloc(0);
  const originAfterSync = await contents.executeJavaScript("location.origin");

  // L3-Export-cancel: a null chosen path cancels and writes nothing. The cancel
  // path fires done twice with "cancelled"; the assertion tolerates the count.
  chosenPath = null;
  await contents.executeJavaScript(`(() => {
    const blob = new Blob([new Uint8Array(8)], { type: "application/octet-stream" });
    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = "cancelled-save.sav";
    document.body.append(link);
    link.click();
    link.remove();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
    return true;
  })()`);
  await pollCondition(() => downloads[2]?.doneStates.includes("cancelled"), 15000);
  const cancelDownload = downloads[2] ?? null;
  const cancelFileAbsent = !fs.existsSync(path.join(exportDir, "cancelled-save.sav"));
  const originAfterCancel = await contents.executeJavaScript("location.origin");

  // L3-Import-untouched: the page's import path is present and no shell import
  // channel was registered.
  const importState = await contents.executeJavaScript(`({
    importFile: Boolean(document.querySelector("#import-file")),
    importButton: Boolean(document.querySelector("#import")),
  })`);
  const lfImportListeners = ipcMain.listenerCount("lf:import");

  if (refs.disposeRecorder) refs.disposeRecorder();
  if (refs.disposeDownloads) refs.disposeDownloads();
  p6.destroy();

  return {
    page: {
      initiatorOrigin: pageDownload?.initiatorOrigin ?? null,
      filename: pageDownload?.filename ?? null,
      filenameSafe: filenameSafe(pageDownload?.filename),
      mime: pageDownload?.mime ?? null,
      totalBytes: pageDownload?.totalBytes ?? null,
      state: pageDownload?.doneStates.includes("completed")
        ? "completed"
        : (pageDownload?.doneStates.at(-1) ?? null),
      fileNonEmpty: pageBytes > 0,
      originAfter: originAfterPage,
    },
    sync: {
      initiatorOrigin: syncDownload?.initiatorOrigin ?? null,
      filename: syncDownload?.filename ?? null,
      mime: syncDownload?.mime ?? null,
      totalBytes: syncDownload?.totalBytes ?? null,
      state: syncDownload?.doneStates.includes("completed")
        ? "completed"
        : (syncDownload?.doneStates.at(-1) ?? null),
      bytesMatch: probeWritten.equals(probeBytes),
      originAfter: originAfterSync,
    },
    cancel: {
      state: cancelDownload?.doneStates.includes("cancelled")
        ? "cancelled"
        : (cancelDownload?.doneStates.at(-1) ?? null),
      doneStates: cancelDownload?.doneStates ?? null,
      fileAbsent: cancelFileAbsent,
      originAfter: originAfterCancel,
    },
    importUntouched: {
      importFile: importState.importFile,
      importButton: importState.importButton,
      lfImportListeners,
    },
  };
}

// --- WIN-10 preference steps ----------------------------------------------
// The page's only mute signal is its label text and sharp is aria-pressed. The
// preload observes both and the production IPC module persists the booleans.
// The lifecycle stage writes once; the prefs-apply and prefs-malformed stages
// are separate launches on the same or a fresh profile.

const PREFERENCE_CLICK_COUNTER = `(() => {
  window.__gateClicks = { mute: 0, sharp: 0 };
  document.addEventListener("click", event => {
    const id = event.target?.id;
    if (id === "mute") window.__gateClicks.mute += 1;
    if (id === "sharp") window.__gateClicks.sharp += 1;
  }, true);
  return true;
})()`;

const PREFERENCE_STATE = `({
  muted: document.querySelector("#mute")?.textContent.trim() ?? null,
  sharp: document.querySelector("#sharp")?.getAttribute("aria-pressed") ?? null,
  muteClicks: window.__gateClicks?.mute ?? null,
  sharpClicks: window.__gateClicks?.sharp ?? null,
})`;

function readPreferencesFile(file) {
  try {
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch {
    return null;
  }
}

async function waitForControlsEnabled(contents, label) {
  await waitFor(
    contents,
    `(() => {
      const mute = document.querySelector("#mute");
      const sharp = document.querySelector("#sharp");
      return mute && sharp && !mute.disabled && !sharp.disabled ? true : null;
    })()`,
    30000,
    `${label} controls enabled`,
  );
}

async function runPrefsWriteStep() {
  const file = path.join(app.getPath("userData"), PREFS_FILE_NAME);
  fs.rmSync(file, { force: true });

  const reports = [];
  const recorder = (_event, payload) => {
    reports.push({ muted: payload?.muted === true, sharp: payload?.sharp === true });
  };
  ipcMain.on(PREFS_CHANGE_CHANNEL, recorder);

  const refs = { disposePrefs: null };
  const p7 = await createGateWindow({
    show: false,
    label: "P7",
    beforeLoad: win => {
      refs.disposePrefs = attachPreferenceIpc({ ipc: ipcMain, win, file });
    },
  });
  const contents = p7.win.webContents;
  await waitFor(
    contents,
    `document.documentElement.dataset.player === "ready" ? true : null`,
    30000,
    "P7 player boot",
  );
  await injectFixture(contents, FIXTURE);
  await waitForControlsEnabled(contents, "P7");
  await contents.executeJavaScript(PREFERENCE_CLICK_COUNTER);
  // Wait for the initial report the preload sends once it has applied the stored
  // defaults, so the first user click is a genuine second transition.
  await pollCondition(() => reports.length >= 1, 15000);

  // Click one at a time so each genuine transition is observed separately; the
  // page repaints the label on every state emit and the preload dedupes.
  await contents.executeJavaScript(`document.querySelector("#mute").click(); true`);
  await pollCondition(() => reports.length >= 2, 15000);
  await contents.executeJavaScript(`document.querySelector("#sharp").click(); true`);
  await pollCondition(() => reports.length >= 3, 15000);
  await pollCondition(() => {
    const prefs = readPreferencesFile(file);
    return prefs?.muted === true && prefs?.sharp === true;
  }, 15000);
  await delay(300);

  const stored = readPreferencesFile(file);
  const transitionCount = reports.length;
  let duplicateCount = 0;
  for (let index = 1; index < reports.length; index += 1) {
    if (reports[index].muted === reports[index - 1].muted &&
        reports[index].sharp === reports[index - 1].sharp) {
      duplicateCount += 1;
    }
  }
  const clicks = await contents.executeJavaScript(PREFERENCE_STATE);

  if (refs.disposePrefs) refs.disposePrefs();
  ipcMain.removeListener(PREFS_CHANGE_CHANNEL, recorder);
  p7.destroy();

  return {
    file: stored,
    transitionCount,
    duplicateCount,
    reports,
    clicks: { mute: clicks.muteClicks, sharp: clicks.sharpClicks },
  };
}

async function runPrefsApplyStage() {
  const file = path.join(app.getPath("userData"), PREFS_FILE_NAME);
  const refs = { disposePrefs: null };
  const p1 = await createGateWindow({
    show: false,
    label: "PA1",
    beforeLoad: win => {
      refs.disposePrefs = attachPreferenceIpc({ ipc: ipcMain, win, file });
    },
  });
  const contents = p1.win.webContents;
  await contents.executeJavaScript(PREFERENCE_CLICK_COUNTER);
  await waitFor(
    contents,
    `document.documentElement.dataset.player === "ready" ? true : null`,
    30000,
    "PA1 player boot",
  );
  await injectFixture(contents, FIXTURE);
  await waitFor(
    contents,
    `(() => {
      const mute = document.querySelector("#mute");
      const sharp = document.querySelector("#sharp");
      if (!mute || !sharp || mute.disabled || sharp.disabled) return null;
      return mute.textContent.trim() === "Unmute" &&
        sharp.getAttribute("aria-pressed") === "true" ? true : null;
    })()`,
    30000,
    "PA1 stored preferences applied",
  );
  const applied = await contents.executeJavaScript(PREFERENCE_STATE);

  // Re-send the same values twice; the applied flag must click nothing.
  p1.win.webContents.send(PREFS_STATE_CHANNEL, { muted: true, sharp: true });
  p1.win.webContents.send(PREFS_STATE_CHANNEL, { muted: true, sharp: true });
  await delay(500);
  const after = await contents.executeJavaScript(PREFERENCE_STATE);
  const reapplyClicks = (after.muteClicks - applied.muteClicks) +
    (after.sharpClicks - applied.sharpClicks);

  if (refs.disposePrefs) refs.disposePrefs();
  p1.destroy();

  return {
    ...baseReceipt(),
    prefsApply: {
      muted: applied.muted,
      sharp: applied.sharp,
      muteClicks: applied.muteClicks,
      sharpClicks: applied.sharpClicks,
      reapplyClicks,
    },
  };
}

async function runPrefsMalformedStage() {
  const file = path.join(app.getPath("userData"), PREFS_FILE_NAME);
  const malformed = `{ "muted": "yes", "sharp": 1 }\n`;
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, malformed);

  const changeCount = { value: 0 };
  const recorder = () => {
    changeCount.value += 1;
  };
  ipcMain.on(PREFS_CHANGE_CHANNEL, recorder);

  // Record a crash as an observation, not a literal. An uncaught exception in
  // this stage increments the counter; cleanup still runs in the finally block.
  let crashCount = 0;
  const onUncaught = () => {
    crashCount += 1;
  };
  process.on("uncaughtException", onUncaught);

  const refs = { disposePrefs: null };
  let p1 = null;
  try {
    p1 = await createGateWindow({
      show: false,
      label: "PM1",
      beforeLoad: win => {
        refs.disposePrefs = attachPreferenceIpc({ ipc: ipcMain, win, file });
      },
    });
    const contents = p1.win.webContents;
    await contents.executeJavaScript(PREFERENCE_CLICK_COUNTER);
    await waitFor(
      contents,
      `document.documentElement.dataset.player === "ready" ? true : null`,
      30000,
      "PM1 player boot",
    );
    await injectFixture(contents, FIXTURE);
    await waitForControlsEnabled(contents, "PM1");
    // Let the initial page-default report settle before sampling.
    await delay(500);

    const observed = await contents.executeJavaScript(PREFERENCE_STATE);
    const after = fs.readFileSync(file, "utf8");
    const rewritten = after !== malformed;
    const initialReport = changeCount.value > 0;

    return {
      ...baseReceipt(),
      prefsMalformed: {
        muted: observed.muted,
        sharp: observed.sharp,
        clicks: (observed.muteClicks ?? 0) + (observed.sharpClicks ?? 0),
        crashed: crashCount > 0,
        rewritten,
        initialReport,
      },
    };
  } finally {
    if (refs.disposePrefs) refs.disposePrefs();
    ipcMain.removeListener(PREFS_CHANGE_CHANNEL, recorder);
    process.removeListener("uncaughtException", onUncaught);
    if (p1) p1.destroy();
  }
}

// --- UPD-01 update step ---------------------------------------------------
// The update surface is a pure validator plus a message-box handoff. The gate
// injects a recording dialog and shell, so no visible box opens and no URL is
// really opened.

const RELEASE_REJECT_URLS = [
  "http://github.com/szTheory/libfuturo/releases",
  "https://github.com.evil/szTheory/libfuturo/releases",
  "https://user:pass@github.com/szTheory/libfuturo/releases",
  "https://github.com:8443/szTheory/libfuturo/releases",
  "https://github.com/szTheory/libfuturo/releases/latest",
  "https://github.com/szTheory/libfuturo/releases/latest/",
  "https://github.com/szTheory/libfuturo/releases/latestx",
  "https://github.com/szTheory/libfuturo/releases-evil",
  "https://github.com/szTheory/libfuturo/releasesXYZ",
  "https://github.com/szTheory/libfuturo/releases%2Flatest",
  "https://github.com/szTheory/libfuturo/releases",
  "https://github.com/szTheory/libfuturo/releases?q=desktop-v&expanded=false",
  "javascript:alert(1)",
  "file:///etc/hosts",
  "not a url",
];

async function runUpdatesStep() {
  const p8 = await createGateWindow({ show: false, label: "P8" });
  const messageBoxCalls = [];
  const opened = [];
  const dialog = {
    showMessageBox: async (win, options) => {
      messageBoxCalls.push({ win, options });
      return { response: messageBoxCalls.length === 1 ? 0 : 1 };
    },
  };
  const shell = {
    openExternal: async url => {
      opened.push(url);
    },
  };

  const first = await showUpdateDialog({
    dialog,
    win: p8.win,
    shell,
    appVersion: "0.0.0",
    playerVersion: "0.6.1",
  });
  const second = await showUpdateDialog({
    dialog,
    win: p8.win,
    shell,
    appVersion: "0.0.0",
    playerVersion: "0.6.1",
  });

  const options = messageBoxCalls[0]?.options ?? {};
  const message = typeof options.message === "string" ? options.message : "";
  const detail = typeof options.detail === "string" ? options.detail : "";
  const acceptsExact = isAllowedReleaseUrl(RELEASES_URL);
  const rejects = RELEASE_REJECT_URLS.map(url => ({ url, accepted: isAllowedReleaseUrl(url) }));

  p8.destroy();

  return {
    dialog: {
      messageHasShell: message.includes("0.0.0"),
      detailHasPlayer: detail.includes("0.6.1"),
      manual: /manual/i.test(detail),
      noUpToDate: !/up to date/i.test(`${message} ${detail}`),
      openedUrl: opened[0] ?? null,
      response1Opened: second.opened === true,
      firstOpened: first.opened === true,
    },
    url: { acceptsExact, rejects },
  };
}

// --- quit stage -----------------------------------------------------------
// A separate launch records the real app.quit() sequence and writes its receipt
// on will-quit. It must not install the gate's window-all-closed no-op and must
// never use the forced-exit API on this success path.

async function runQuitStage() {
  const events = [];
  const observed = {
    closeCount: 0,
    pagehideCount: 0,
    preventedCount: 0,
    holdMs: null,
    forcedExit: false,
  };
  let windowAllClosed = false;
  let firstCloseAt = null;

  app.on("before-quit", () => events.push("before-quit"));
  app.on("window-all-closed", () => {
    windowAllClosed = true;
    events.push("window-all-closed");
  });
  app.on("will-quit", () => {
    events.push("will-quit");
    writeReceipt({
      ...baseReceipt(),
      lifecycle: {
        quit: {
          events: [...events],
          closeCount: observed.closeCount,
          pagehideCount: observed.pagehideCount,
          preventedCount: observed.preventedCount,
          holdMs: observed.holdMs,
          forcedExit: false,
        },
        windowAllClosed,
      },
    });
  });

  const recorder = createGameLoadedRecorder();
  const refs = { tracker: null, disposeLifecycle: null };
  const gate = await createGateWindow({
    label: "Q1",
    beforeLoad: win => {
      refs.tracker = createGameLoadedTracker({ win });
      refs.disposeLifecycle = attachLifecycle(win, { isGameLoaded: refs.tracker.isGameLoaded });
    },
  });
  // Registered after the recorders above, so window-all-closed is observed
  // before this listener calls app.quit().
  attachWindowAllClosed(app);

  const contents = gate.win.webContents;
  await waitFor(
    contents,
    `document.documentElement.dataset.player === "ready" ? true : null`,
    30000,
    "Q1 player boot",
  );
  await injectFixture(contents, FIXTURE);
  const loaded = await recorder.waitForLoaded(true, 15000);
  if (!loaded) throw new Error("Q1: the game never reported loaded true");

  contents.on("console-message", details => {
    if (typeof details?.message === "string" && details.message.includes("GATE_PAGEHIDE")) {
      observed.pagehideCount += 1;
    }
  });
  await contents.executeJavaScript(GATE_PAGEHIDE_LISTENER);

  gate.win.on("close", event => {
    observed.closeCount += 1;
    if (event?.defaultPrevented === true) observed.preventedCount += 1;
    events.push("close");
    if (firstCloseAt === null) firstCloseAt = Date.now();
  });
  gate.win.once("closed", () => {
    events.push("closed");
    if (firstCloseAt !== null) observed.holdMs = Date.now() - firstCloseAt;
  });

  recorder.dispose();
  // The natural quit path; the app exits after will-quit writes the receipt.
  app.quit();
}

// --- launch stage ---------------------------------------------------------
// Hidden proof for OPEN-02/OPEN-03. It runs the production prologue in order:
// open-file listener, single-instance handler, mkdir and both setPath calls,
// parse argv, then the lock. A second process fails the lock, prints its
// marker and quits before ready. The primary queues two pre-ready open-file
// events (NES then Atari 7800, last wins), writes a readiness marker and keeps
// the lock while the harness spawns the second process, then records the
// forwarded file and focus count. No window is shown.

async function runLaunchStage() {
  const openFileEvents = [];
  const prevent = { called: false };
  let gateWin = null;
  let readyMarked = false;
  let gameSends = 0;
  let postReadyLoads = 0;
  const second = { events: 0, forwardedBasename: null, source: null, focusCount: 0 };

  // The intake exists before the listeners so the preload's one-shot
  // lf:open-ready is authorized; the window ref is assigned in beforeLoad.
  const intake = createIntake({ ipc: ipcMain, getWindow: () => gateWin, isAuthorizedEvent });

  installOpenFile(app, {
    onPath: filePath => {
      openFileEvents.push(path.basename(filePath));
      intake.openPath(filePath);
    },
  });
  installSingleInstance(app, {
    onFile: filePath => intake.openPath(filePath),
    focusWindow: () => {
      second.focusCount += 1;
    },
  });

  // Registered after the intake's listener, so a game send during the intake's
  // ready flush is counted as before-ready.
  ipcMain.on(READY_CHANNEL, () => {
    readyMarked = true;
  });
  // Record the forwarded path independently of the production handler.
  app.on("second-instance", (_event, argv, workingDirectory, additionalData) => {
    second.events += 1;
    if (additionalData && typeof additionalData === "object" && !Array.isArray(additionalData) &&
        typeof additionalData.filePath === "string") {
      second.forwardedBasename = path.basename(additionalData.filePath);
      second.source = "additionalData";
    } else {
      const parsed = parseFileArgument(argv, { defaultApp: process.defaultApp, cwd: workingDirectory });
      second.forwardedBasename = parsed ? path.basename(parsed) : null;
      second.source = "argv";
    }
  });

  registerScheme();
  const paths = applyProfilePaths(app);
  const commandLinePath = parseFileArgument(process.argv, {
    defaultApp: process.defaultApp,
    cwd: process.cwd(),
  });
  const locked = acquireSingleInstance(app, { filePath: commandLinePath });
  if (!locked) {
    // The second process: no ready, no window, no receipt. The marker records
    // the observed lock result, readiness and window count of *this* process
    // (not literals), so the harness measures the second process itself.
    const readyNow = app.isReady();
    const secondWindows = BrowserWindow.getAllWindows().length;
    process.stdout.write(
      `SECOND_INSTANCE_EXIT lock=${locked} ready=${readyNow} windows=${secondWindows} file=${commandLinePath !== null}\n`,
    );
    app.quit();
    return;
  }

  // Two pre-ready open-file events, NES first then Atari 7800. The intake holds
  // only the last until the player is ready.
  const a78 = process.env.LIBFUTURO_GATE_FIXTURE_A78 ||
    (FIXTURE ? path.join(path.dirname(FIXTURE), "input.a78") : "");
  const event = () => ({ preventDefault() { prevent.called = true; } });
  app.emit("open-file", event(), FIXTURE);
  app.emit("open-file", event(), a78);
  // The reads are async, so wait for the intake's pending slot to hold the
  // queued file, then record the real queue state. (!app.isReady() is always
  // true here and proves nothing about the intake.)
  const queueDeadline = Date.now() + 2000;
  while (!intake.hasPending() && Date.now() < queueDeadline) await delay(25);
  const queuedBeforeReady = intake.hasPending();

  await app.whenReady();
  protocol.handle(SCHEME, createGateHandler());
  if (app.dock && typeof app.dock.hide === "function") app.dock.hide();
  app.on("window-all-closed", () => {});

  const gate = await createGateWindow({
    label: "L1",
    show: false,
    beforeLoad: win => {
      gateWin = win;
      const originalSend = win.webContents.send.bind(win.webContents);
      win.webContents.send = (channel, ...args) => {
        if (channel === GAME_CHANNEL) {
          gameSends += 1;
          if (readyMarked) postReadyLoads += 1;
        }
        return originalSend(channel, ...args);
      };
    },
  });
  const win = gate.win;
  const contents = win.webContents;

  // The queued A78 flushes only when the preload reports ready, so the first
  // load is the Atari title (last-wins over the earlier NES event).
  await waitFor(contents, PLAYING, 30000, "the L1 pre-ready load");
  await waitForTitle(win, "LibFuturo Atari 7800 Player", 5000);
  const preReadyTitle = win.getTitle();
  const loadsBeforeReady = gameSends;

  // A post-ready open-file loads immediately and keeps one window.
  app.emit("open-file", event(), FIXTURE);
  await waitForTitle(win, "LibFuturo NES Player", 30000);
  const afterReadyTitle = win.getTitle();
  const afterReadyLoads = postReadyLoads;
  const afterReadyWindowCount = BrowserWindow.getAllWindows().length;

  // Keep the primary alive holding the lock; the harness spawns the second
  // process now. The final receipt waits for the forwarded event (or timeout).
  const readyFile = process.env.LIBFUTURO_GATE_READY;
  if (readyFile) {
    fs.mkdirSync(path.dirname(readyFile), { recursive: true });
    fs.writeFileSync(readyFile, `${JSON.stringify({ ready: true })}\n`);
  }

  const deadline = Date.now() + 30000;
  while (second.events === 0 && Date.now() < deadline) await delay(100);

  writeReceipt({
    ...baseReceipt(),
    profilePaths: paths,
    launch: {
      openFile: {
        preventDefaultCalled: prevent.called,
        queuedBeforeReady,
        eventOrder: openFileEvents,
        loadsBeforeReady,
      },
      preReadyTitle,
      afterReady: {
        loads: afterReadyLoads,
        windowCount: afterReadyWindowCount,
        title: afterReadyTitle,
      },
      secondInstance: {
        events: second.events,
        forwardedBasename: second.forwardedBasename,
        source: second.source,
        focusCount: second.focusCount,
      },
      finalTitle: win.getTitle(),
      fixture: {
        nes: FIXTURE ? path.basename(FIXTURE) : null,
        a78: a78 ? path.basename(a78) : null,
      },
    },
  });
  app.exit(0);
}

// --- argv stage -----------------------------------------------------------
// Hidden proof for OPEN-04: the production parser opens a command-line file,
// including one whose name contains a space (still a single argv element).
async function runArgvStage() {
  let gateWin = null;
  const intake = createIntake({ ipc: ipcMain, getWindow: () => gateWin, isAuthorizedEvent });
  const parsed = parseFileArgument(process.argv, {
    defaultApp: process.defaultApp,
    cwd: process.cwd(),
  });

  registerScheme();
  const paths = applyProfilePaths(app);
  if (!acquireSingleInstance(app, { filePath: parsed })) {
    app.quit();
    return;
  }
  await app.whenReady();
  protocol.handle(SCHEME, createGateHandler());
  if (app.dock && typeof app.dock.hide === "function") app.dock.hide();
  app.on("window-all-closed", () => {});

  const gate = await createGateWindow({
    label: "A1",
    show: false,
    beforeLoad: win => {
      gateWin = win;
    },
  });
  const win = gate.win;
  const contents = win.webContents;
  if (parsed) intake.openPath(parsed);
  await waitFor(contents, PLAYING, 30000, "the argv load");
  await waitForTitle(win, "LibFuturo NES Player", 5000);
  const title = win.getTitle();
  const origin = await contents.executeJavaScript("location.origin");
  const windowCount = BrowserWindow.getAllWindows().length;
  const gateFlagPresent = process.argv.includes("--gate");
  // Prove the switch filter, not the extension check. "--decoy.nes" is a
  // supported-looking switch appended after the real fixture: if the
  // token.startsWith("-") filter were removed it would resolve to a supported
  // path and win (last-wins), so the real fixture would no longer be parsed.
  // With the filter intact the decoy is skipped and the fixture still wins.
  const decoyParsed = parseFileArgument([...process.argv, "--decoy.nes"], {
    defaultApp: process.defaultApp,
    cwd: process.cwd(),
  });
  const decoyBasename = decoyParsed ? path.basename(decoyParsed) : null;
  const gateFiltered = decoyBasename !== "--decoy.nes";
  writeReceipt({
    ...baseReceipt(),
    profilePaths: paths,
    argv: {
      defaultApp: Boolean(process.defaultApp),
      gateFlagPresent,
      gateFiltered,
      decoyBasename,
      parsedBasename: parsed ? path.basename(parsed) : null,
      parsedPath: parsed,
      title,
      windowCount,
      origin,
    },
  });
  app.exit(0);
}

async function main() {
  if (LOCK_PROBE) {
    const { probeSingleInstance } = require("../../../electron/main.cjs");
    probeSingleInstance();
    return;
  }

  // The launch and argv stages run their own prologue in the production order,
  // so they are dispatched before the generic prologue below.
  if (STAGE === "launch") {
    try {
      await runLaunchStage();
    } catch (error) {
      process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
      app.exit(1);
    }
    return;
  }
  if (STAGE === "argv") {
    try {
      await runArgvStage();
    } catch (error) {
      process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
      app.exit(1);
    }
    return;
  }

  // The open stage owns its prologue so it can create the intake before the
  // window and still write a schemaVersion 1 receipt. It is hidden throughout.
  if (STAGE === "open") {
    registerScheme();
    const paths = applyProfilePaths(app);
    if (!app.requestSingleInstanceLock()) {
      app.quit();
      return;
    }
    await app.whenReady();
    protocol.handle(SCHEME, createGateHandler());
    if (app.dock && typeof app.dock.hide === "function") app.dock.hide();
    app.on("window-all-closed", () => {});
    try {
      const receipt = await runOpenStage();
      receipt.profilePaths = paths;
      writeReceipt(receipt);
      app.exit(0);
    } catch (error) {
      process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
      app.exit(1);
    }
    return;
  }

  registerScheme();
  const paths = applyProfilePaths(app);
  if (!app.requestSingleInstanceLock()) {
    app.quit();
    return;
  }
  await app.whenReady();
  protocol.handle(SCHEME, createGateHandler());
  if (app.dock && typeof app.dock.hide === "function") app.dock.hide();

  // The quit stage observes the real app.quit() path and must not install the
  // gate's window-all-closed no-op; it writes its receipt on will-quit and lets
  // the app exit naturally.
  if (STAGE === "quit") {
    try {
      await runQuitStage();
    } catch (error) {
      process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
      app.exit(1);
    }
    return;
  }

  // Sequenced windows: W1 is destroyed before W2 exists. Subscribe so the
  // default quit-on-last-window does not tear the gate down across that gap.
  app.on("window-all-closed", () => {});

  if (STAGE === "window") {
    try {
      const receipt = await runWindowStage();
      receipt.profilePaths = paths;
      writeReceipt(receipt);
      app.exit(0);
    } catch (error) {
      process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
      app.exit(1);
    }
    return;
  }

  if (STAGE === "lifecycle") {
    try {
      const receipt = await runLifecycleStage();
      receipt.profilePaths = paths;
      writeReceipt(receipt);
      app.exit(0);
    } catch (error) {
      process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
      app.exit(1);
    }
    return;
  }

  if (STAGE === "prefs-apply") {
    try {
      const receipt = await runPrefsApplyStage();
      receipt.profilePaths = paths;
      writeReceipt(receipt);
      app.exit(0);
    } catch (error) {
      process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
      app.exit(1);
    }
    return;
  }

  if (STAGE === "prefs-malformed") {
    try {
      const receipt = await runPrefsMalformedStage();
      receipt.profilePaths = paths;
      writeReceipt(receipt);
      app.exit(0);
    } catch (error) {
      process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
      app.exit(1);
    }
    return;
  }

  const window = new BrowserWindow({
    show: false,
    webPreferences: { sandbox: true, contextIsolation: true, nodeIntegration: false },
  });
  window.webContents.setWindowOpenHandler(() => ({ action: "deny" }));

  try {
    const receipt = STAGE === "capabilities"
      ? await runCapabilities(window)
      : await runSentinelRead(window);
    receipt.profilePaths = paths;
    writeReceipt(receipt);
    if (STAGE === "capabilities") {
      // Hold the single-instance lock while the harness probes it, then let the
      // harness terminate this process by pid. The cap keeps a stray run short.
      await delay(60000);
    }
    window.destroy();
    app.exit(0);
  } catch (error) {
    process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
    window.destroy();
    app.exit(1);
  }
}

main().catch(error => {
  process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
  app.exit(1);
});
