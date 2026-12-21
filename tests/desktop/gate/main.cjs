// SPDX-License-Identifier: Apache-2.0
"use strict";

// Gate entry. The harness packs this file into a scratch Electron.app with the
// production modules; this file only adds instrumentation and records observed
// values. The production module owns the scheme, identity, lock and handler.
const fs = require("node:fs");
const path = require("node:path");
const { app, BrowserWindow, protocol, session } = require("electron");
const { SCHEME, registerScheme, createHandler } = require("../../../electron/protocol.cjs");
const { applyProfilePaths } = require("../../../electron/identity.cjs");
const { payloadRoot, INDEX_URL } = require("../../../electron/main.cjs");

const STAGE = process.env.LIBFUTURO_GATE_STAGE || "capabilities";
const RECEIPT_PATH =
  process.env.LIBFUTURO_GATE_RECEIPT ||
  path.join(process.cwd(), ".local", "phase25", "receipt.json");
const FIXTURE = process.env.LIBFUTURO_GATE_FIXTURE || "";
const SENTINEL = "libfuturo-gate-sentinel-v1";
const LOCK_PROBE = process.argv.includes("--lock-probe");

// Belt-and-braces control: any DNS lookup in the gate fails loudly instead of
// reaching the network. Set before ready.
app.commandLine.appendSwitch("host-resolver-rules", "MAP * ~NOTFOUND");

function writeReceipt(receipt) {
  fs.mkdirSync(path.dirname(RECEIPT_PATH), { recursive: true });
  const temp = `${RECEIPT_PATH}.tmp`;
  fs.writeFileSync(temp, `${JSON.stringify(receipt, null, 2)}\n`);
  fs.renameSync(temp, RECEIPT_PATH);
  process.stdout.write(`GATE_RECEIPT ${JSON.stringify({ stage: STAGE, path: RECEIPT_PATH })}\n`);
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

async function instrument(contents) {
  return contents.executeJavaScript(`(() => {
    const gate = { workers: [], addModuleCount: 0, addModuleError: null };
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

async function readMimes(contents) {
  return contents.executeJavaScript(`(async () => {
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
  let sealed = false;
  session.defaultSession.webRequest.onBeforeRequest((details, callback) => {
    if (!sealed) requests.push({ url: details.url, type: details.resourceType });
    callback({});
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
  sealed = true;
  const instrumentation = await contents.executeJavaScript(
    "({ workers: window.__gate.workers, addModuleCount: window.__gate.addModuleCount, addModuleError: window.__gate.addModuleError })",
  );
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

async function main() {
  if (LOCK_PROBE) {
    const { probeSingleInstance } = require("../../../electron/main.cjs");
    probeSingleInstance();
    return;
  }

  registerScheme();
  const paths = applyProfilePaths(app);
  if (!app.requestSingleInstanceLock()) {
    app.quit();
    return;
  }
  await app.whenReady();
  protocol.handle(SCHEME, createHandler({ root: payloadRoot() }));
  if (app.dock && typeof app.dock.hide === "function") app.dock.hide();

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
