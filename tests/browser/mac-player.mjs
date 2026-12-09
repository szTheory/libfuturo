import { createHash, randomBytes } from "node:crypto";
import { spawn, spawnSync } from "node:child_process";
import { createServer } from "node:http";
import { readFile, mkdtemp, rm, stat, writeFile } from "node:fs/promises";
import { existsSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { createPlayerServer } from "../../examples/web-player/serve.mjs";

const MODE = process.env.LIBFUTURO_MAC_PLAYER_MODE;
const ASSETS = process.env.LIBFUTURO_MAC_PLAYER_ASSET_DIR;
const FIXTURES = process.env.LIBFUTURO_MAC_PLAYER_FIXTURE_DIR;
const BUILD_REPORT = process.env.LIBFUTURO_MAC_PLAYER_BUILD_REPORT;
const REPORT_PATH = process.env.LIBFUTURO_MAC_PLAYER_REPORT;
const APP = process.env.LIBFUTURO_MAC_PLAYER_BROWSER_APP;
const BINARY = process.env.LIBFUTURO_MAC_PLAYER_BROWSER_BINARY;
const VERSION = process.env.LIBFUTURO_MAC_PLAYER_BROWSER_VERSION;
const ARCHIVE = process.env.LIBFUTURO_MAC_PLAYER_BROWSER_ARCHIVE;
const ARCHIVE_SHA = process.env.LIBFUTURO_MAC_PLAYER_BROWSER_ARCHIVE_SHA256;
const CFT_REVISION = "1727472";
const EXPECTED_VERSION = "158.0.8127.36";
const EXPECTED_ARCHIVE_SHA = "b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2";
const ASSET_NAMES = ["index.html", "player.mjs", "player.css", "player-wasm.mjs", "player-wasm.wasm", "NOTICE-palette.md"];
const SCENARIOS = [
  "server_assets_identity", "runtime_ready", "picker_admission_retry", "frame_audio_oracle",
  "keyboard_console_input", "pause_visibility_resume_stop", "privacy_network_storage",
  "accessibility_layout", "browser_zoom_200", "cleanup",
];
const sleep = milliseconds => delay(milliseconds);
const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");
const header = (headers, name) => Object.entries(headers ?? {})
  .find(([key]) => key.toLowerCase() === name.toLowerCase())?.[1];

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

function cleanMessage(value) {
  return String(value ?? "").replace(/(?:https?|file):\/\/[^\s)]+/g, "[url]").slice(0, 300);
}

class Cdp {
  constructor(socket) {
    this.socket = socket;
    this.id = 0;
    this.pending = new Map();
    this.events = new Set();
    socket.addEventListener("message", event => {
      const message = JSON.parse(typeof event.data === "string" ? event.data : String(event.data));
      if (message.id) {
        const pending = this.pending.get(message.id);
        if (!pending) return;
        clearTimeout(pending.timer);
        this.pending.delete(message.id);
        if (message.error) pending.reject(new Error(`CDP ${pending.method}: ${message.error.message}`));
        else pending.resolve(message.result ?? {});
      } else if (message.method) {
        for (const listener of this.events) listener(message);
      }
    });
    socket.addEventListener("close", () => {
      for (const pending of this.pending.values()) pending.reject(new Error("CDP connection closed"));
      this.pending.clear();
    });
  }

  static async connect(url) {
    const socket = new WebSocket(url);
    await new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("CDP connection timeout")), 10_000);
      socket.addEventListener("open", () => { clearTimeout(timer); resolve(); }, { once: true });
      socket.addEventListener("error", () => { clearTimeout(timer); reject(new Error("CDP connection failed")); }, { once: true });
    });
    return new Cdp(socket);
  }

  on(listener) { this.events.add(listener); return () => this.events.delete(listener); }

  send(method, params = {}, timeoutMs = 10_000) {
    const id = ++this.id;
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => { this.pending.delete(id); reject(new Error(`CDP ${method} timed out after ${timeoutMs}ms`)); }, timeoutMs);
      this.pending.set(id, { method, resolve, reject, timer });
      this.socket.send(JSON.stringify({ id, method, params }));
    });
  }

  close() { if (this.socket.readyState === WebSocket.OPEN) this.socket.close(); }
}

const OBSERVER = String.raw`(() => {
  const state = window.__libfuturoObservation = {
    frames: [], audioContexts: 0, audioStates: [], audioBuffers: [], audioStarts: 0, pcm: [], contextRefs: [],
    rafScheduled: 0, rafCanceled: 0, rafPending: new Set(), storageWrites: 0,
    keys: [], errors: [],
  };
  const originalPut = CanvasRenderingContext2D.prototype.putImageData;
  CanvasRenderingContext2D.prototype.putImageData = function(image, x, y) {
    originalPut.call(this, image, x, y);
    const d = image.data;
    const at = (px, py) => Array.from(d.slice((py * image.width + px) * 4, (py * image.width + px) * 4 + 4));
    state.frames.push({ width: image.width, height: image.height, samples: {
      top: at(0, 0), left: at(0, 224), first: at(64, 224), right: at(319, 241),
    } });
  };
  const NativeAudioContext = window.AudioContext;
  if (NativeAudioContext) {
    window.AudioContext = class ObservedAudioContext extends NativeAudioContext {
      constructor(options) {
        super(options); state.audioContexts += 1; state.contextRefs.push(this); state.audioStates.push(this.state);
        this.addEventListener('statechange', () => state.audioStates.push(this.state));
        const createBuffer = this.createBuffer.bind(this);
        this.createBuffer = (channels, count, rate) => {
          const buffer = createBuffer(channels, count, rate);
          state.audioBuffers.push({ channels, count, rate });
          return buffer;
        };
        const createSource = this.createBufferSource.bind(this);
        this.createBufferSource = () => {
          const source = createSource();
          const start = source.start.bind(source);
          source.start = (...args) => {
            state.audioStarts += 1;
            const buffer = source.buffer;
            if (buffer) {
              const samples = buffer.getChannelData(0);
              const bytes = new Uint8Array(samples.length * 2);
              const view = new DataView(bytes.buffer);
              for (let i = 0; i < samples.length; i += 1) view.setInt16(i * 2, Math.round(samples[i] * 32768), true);
              crypto.subtle.digest('SHA-256', bytes).then(digest => {
                state.pcm.push({ count: samples.length, rate: buffer.sampleRate,
                  sha256: Array.from(new Uint8Array(digest), b => b.toString(16).padStart(2,'0')).join('') });
              });
            }
            start(...args);
          };
          return source;
        };
      }
    };
  }
  const requestFrame = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = callback => {
    state.rafScheduled += 1; let id = 0;
    id = requestFrame(now => { state.rafPending.delete(id); callback(now); });
    state.rafPending.add(id); return id;
  };
  const cancelFrame = window.cancelAnimationFrame.bind(window);
  window.cancelAnimationFrame = id => { if (state.rafPending.delete(id)) state.rafCanceled += 1; cancelFrame(id); };
  for (const method of ['setItem', 'removeItem', 'clear']) {
    const original = Storage.prototype[method];
    Storage.prototype[method] = function(...args) { state.storageWrites += 1; return original.apply(this, args); };
  }
  addEventListener('keydown', event => queueMicrotask(() => state.keys.push({ code: event.code, shiftKey: event.shiftKey,
    prevented: event.defaultPrevented, target: event.target?.id || '' }), { once: true }));
  addEventListener('error', event => state.errors.push(String(event.message || 'script error')));
})();`;

async function waitFor(predicate, label, timeout = 10_000) {
  const until = Date.now() + timeout;
  while (Date.now() < until) {
    try {
      const value = await predicate();
      if (value) return value;
    } catch {
      // Navigation and window activation can briefly replace the execution
      // context between two bounded observations.
    }
    await sleep(50);
  }
  throw new Error(`timed out waiting for ${label}`);
}

async function evaluate(cdp, expression, awaitPromise = true) {
  const result = await cdp.send("Runtime.evaluate", { expression, awaitPromise, returnByValue: true });
  if (result.exceptionDetails) throw new Error(`page evaluation failed: ${result.exceptionDetails.text}`);
  return result.result?.value;
}

function runSystemEvents(script) {
  return spawnSync("/usr/bin/osascript", ["-e", script], { encoding: "utf8", timeout: 5_000 });
}

function frontmostProcessId() {
  const result = runSystemEvents('tell application "System Events" to get unix id of first process whose frontmost is true');
  assert(result.status === 0, "could not inspect the frontmost process ID");
  const pid = Number(result.stdout.trim());
  assert(Number.isSafeInteger(pid) && pid > 0, "could not identify the frontmost process ID");
  return pid;
}

function processBundleId(pid) {
  const result = runSystemEvents(`tell application "System Events" to get bundle identifier of first process whose unix id is ${pid}`);
  assert(result.status === 0, "could not inspect the pinned browser process");
  return result.stdout.trim();
}

function processStartTime(pid) {
  const result = spawnSync("/bin/ps", ["-p", String(pid), "-o", "lstart="], { encoding: "utf8", timeout: 5_000 });
  assert(result.status === 0, "could not inspect the process start time");
  const startTime = result.stdout.trim();
  assert(startTime.length > 0, "could not identify when the process started");
  return startTime;
}

function processIdentity(pid) {
  assert(Number.isSafeInteger(pid) && pid > 0, "process identity requires a valid process ID");
  const bundleId = processBundleId(pid);
  assert(/^[A-Za-z0-9.-]+$/.test(bundleId), "could not identify the process bundle");
  return { pid, bundleId, startTime: processStartTime(pid) };
}

function matchesProcessIdentity(identity) {
  try {
    return processBundleId(identity.pid) === identity.bundleId && processStartTime(identity.pid) === identity.startTime;
  } catch {
    return false;
  }
}

function activateExistingProcess(identity, failureMessage) {
  assert(identity && matchesProcessIdentity(identity), "the recorded process identity is no longer running");
  const result = runSystemEvents(`tell application "System Events"
    if bundle identifier of (first process whose unix id is ${identity.pid}) is "${identity.bundleId}" then
      set frontmost of (first process whose unix id is ${identity.pid}) to true
    else
      error "recorded process bundle identity changed"
    end if
  end tell`);
  assert(result.status === 0, failureMessage);
  assert(matchesProcessIdentity(identity), "the recorded process identity changed during activation");
}

function activateAndPressZoomShortcutForProcess(identity) {
  const result = runSystemEvents(`tell application "System Events"
    if bundle identifier of (first process whose unix id is ${identity.pid}) is "${identity.bundleId}" then
      set frontmost of (first process whose unix id is ${identity.pid}) to true
      repeat 20 times
        if frontmost of (first process whose unix id is ${identity.pid}) then exit repeat
        delay 0.1
      end repeat
    else
      error "pinned browser process bundle identity changed"
    end if
    if frontmost of (first process whose unix id is ${identity.pid}) then
      if (bundle identifier of (first process whose unix id is ${identity.pid})) is "${identity.bundleId}" then
        keystroke "+" using {command down}
        return ((unix id of (first process whose frontmost is true)) as string) & "|" & (bundle identifier of (first process whose frontmost is true))
      else
        error "pinned browser process identity is no longer frontmost"
      end if
    else
      error "pinned browser process identity is no longer frontmost"
    end if
  end tell`);
  assert(result.status === 0, `pinned browser identity was not frontmost for the guarded zoom shortcut: ${result.stderr.trim()}`);
  const [frontmostPid, frontmostBundleId] = result.stdout.trim().split("|");
  assert(Number(frontmostPid) === identity.pid && frontmostBundleId === identity.bundleId,
    "the guarded zoom shortcut ran without the pinned browser process remaining frontmost");
  return { pid: Number(frontmostPid), bundleId: frontmostBundleId };
}

async function loadTarget(cdp, url) {
  await cdp.send("Page.enable");
  await cdp.send("Runtime.enable");
  await cdp.send("Network.enable", { maxTotalBufferSize: 8_000_000, maxResourceBufferSize: 4_000_000 });
  await cdp.send("Page.addScriptToEvaluateOnNewDocument", { source: OBSERVER });
  await cdp.send("Page.navigate", { url }, 45_000);
    await waitFor(async () => (await evaluate(cdp, "document.readyState === 'complete'")) === true, "document load");
  await waitFor(async () => (await evaluate(cdp, "document.querySelector('#player-status')?.textContent.includes('Emulator ready')")) === true, "Wasm runtime readiness", 20_000);
}

async function scrollPageToTop(cdp) {
  const atTop = await evaluate(cdp, "(() => { window.scrollTo(0, 0); return window.scrollY === 0; })()");
  assert(atTop, "could not return the player viewport to the top before capturing evidence");
}

async function captureRunningActions(cdp) {
  const geometry = await evaluate(cdp, `(() => {
    const session = document.querySelector(".session-actions");
    const consoleActions = document.querySelector("#console-actions");
    const audioStatus = document.querySelector(".audio-status");
    const stopHelp = document.querySelector("#stop-help");
    const groups = [session, consoleActions, audioStatus];
    if (groups.some(element => !element) || !stopHelp) return { pass: false, reason: "missing_action_region" };
    if (session.getBoundingClientRect().top < 0) session.scrollIntoView({ block: "start", inline: "nearest" });
    if (audioStatus.getBoundingClientRect().bottom > innerHeight) audioStatus.scrollIntoView({ block: "end", inline: "nearest" });

    const toPageRect = element => {
      const rect = element.getBoundingClientRect();
      return { left: rect.left + scrollX, top: rect.top + scrollY,
        right: rect.right + scrollX, bottom: rect.bottom + scrollY };
    };
    const groupRects = groups.map(toPageRect);
    const actionBounds = {
      left: Math.min(...groupRects.map(rect => rect.left)),
      top: Math.min(...groupRects.map(rect => rect.top)),
      right: Math.max(...groupRects.map(rect => rect.right)),
      bottom: Math.max(...groupRects.map(rect => rect.bottom)),
    };
    const pickerParts = [
      document.querySelector("#file-help"),
      document.querySelector('label[for="content-file"]'),
      document.querySelector("#content-file"),
      document.querySelector("#file-profile-hint"),
      document.querySelector("#file-replacement-help"),
      document.querySelector("#file-error"),
    ].filter(element => element && !element.hidden);
    if (pickerParts.length === 0) return { pass: false, reason: "missing_picker_region" };
    const pickerBottom = Math.max(...pickerParts.map(element => toPageRect(element).bottom));
    const stopHelpBounds = toPageRect(stopHelp);
    const viewport = { left: scrollX, top: scrollY, right: scrollX + innerWidth, bottom: scrollY + innerHeight };
    const clip = {
      x: Math.max(viewport.left, actionBounds.left - 8),
      y: Math.max(viewport.top, actionBounds.top - 8),
      width: Math.min(viewport.right, actionBounds.right + 8) - Math.max(viewport.left, actionBounds.left - 8),
      height: Math.min(viewport.bottom, actionBounds.bottom + 8) - Math.max(viewport.top, actionBounds.top - 8),
      scale: 1,
    };
    const clipValues = [clip.x, clip.y, clip.width, clip.height, pickerBottom,
      actionBounds.left, actionBounds.top, actionBounds.right, actionBounds.bottom];
    const finitePositive = clipValues.every(Number.isFinite) && clip.width > 0 && clip.height > 0;
    const enclosesActions = clip.x <= actionBounds.left && clip.y <= actionBounds.top &&
      clip.x + clip.width >= actionBounds.right && clip.y + clip.height >= actionBounds.bottom;
    const pickerExcluded = clip.y >= pickerBottom + 8;
    const stopHelpWithinSpan = !stopHelp.hidden && stopHelpBounds.top >= actionBounds.top &&
      stopHelpBounds.bottom <= actionBounds.bottom;
    const withinVisibleSurface = clip.x >= viewport.left && clip.y >= viewport.top &&
      clip.x + clip.width <= viewport.right && clip.y + clip.height <= viewport.bottom;
    const checks = { finite_positive: finitePositive, encloses_action_groups: enclosesActions,
      picker_row_excluded: pickerExcluded, stop_help_within_span: stopHelpWithinSpan,
      within_visible_surface: withinVisibleSurface };
    return { pass: Object.values(checks).every(Boolean), clip, actionBounds, pickerBottom,
      stopHelpBounds, viewport, checks };
  })()`);
  assert(geometry && geometry.pass === true,
    `running action crop geometry was rejected: ${JSON.stringify(geometry?.checks ?? { reason: geometry?.reason ?? "unavailable" })}`);

  const captured = await cdp.send("Page.captureScreenshot", {
    format: "png", captureBeyondViewport: false, fromSurface: true, clip: geometry.clip,
  });
  const bytes = Buffer.from(captured.data, "base64");
  assert(bytes.length > 0, "running action crop screenshot was empty");
  const screenshotPath = path.join(path.dirname(REPORT_PATH), "mac-player-running-actions.png");
  await writeFile(screenshotPath, bytes, { mode: 0o600 });
  return {
    screenshot: { file: path.basename(screenshotPath), sha256: sha256(bytes) },
    observation: { action_bounds: geometry.actionBounds, clip: geometry.clip,
      picker_bottom: geometry.pickerBottom, stop_help_bounds: geometry.stopHelpBounds,
      viewport: geometry.viewport, checks: geometry.checks },
  };
}

async function click(cdp, selector) {
  const rect = await evaluate(cdp, `(() => { const e=document.querySelector(${JSON.stringify(selector)}); if(!e) return null; const r=e.getBoundingClientRect(); return {x:r.x+r.width/2,y:r.y+r.height/2,disabled:e.disabled,hidden:e.hidden}; })()`);
  assert(rect && !rect.disabled && !rect.hidden, `control is unavailable: ${selector}`);
  await cdp.send("Input.dispatchMouseEvent", { type: "mouseMoved", x: rect.x, y: rect.y });
  await cdp.send("Input.dispatchMouseEvent", { type: "mousePressed", x: rect.x, y: rect.y, button: "left", clickCount: 1 });
  await cdp.send("Input.dispatchMouseEvent", { type: "mouseReleased", x: rect.x, y: rect.y, button: "left", clickCount: 1 });
}

async function chooseFile(cdp, filePath, accepted = true) {
  const { root } = await cdp.send("DOM.getDocument", { depth: -1 });
  const { nodeId } = await cdp.send("DOM.querySelector", { nodeId: root.nodeId, selector: "#content-file" });
  assert(nodeId > 0, "native file input was not found");
  await cdp.send("DOM.setFileInputFiles", { nodeId, files: [filePath] });
  await waitFor(async () => await evaluate(cdp, accepted
    ? "document.querySelector('#player-status').textContent.includes('A78 selected')"
    : "!document.querySelector('#file-error').hidden && document.querySelector('#player-status').textContent.includes('refused')"),
  "file selection transition");
}

async function key(cdp, type, keyName, code = keyName, modifiers = 0) {
  await cdp.send("Input.dispatchKeyEvent", {
    type, key: keyName, code,
    modifiers,
    windowsVirtualKeyCode: keyName.length === 1 ? keyName.toUpperCase().charCodeAt(0) : ({ ArrowUp: 38, ArrowDown: 40, ArrowLeft: 37, ArrowRight: 39, Space: 32, Tab: 9, Escape: 27 }[keyName] ?? 0),
    nativeVirtualKeyCode: 0,
  });
}

async function sample(cdp, index = -1) {
  await sleep(80);
  return evaluate(cdp, `(() => { const s=window.__libfuturoObservation; const f=s?.frames[${index}]; return f ? {frame:f, count:s.frames.length, audioContexts:s.audioContexts, audioStates:s.audioStates, audioBuffers:s.audioBuffers, audioStarts:s.audioStarts, rafScheduled:s.rafScheduled, rafCanceled:s.rafCanceled, rafPending:s.rafPending.size, storageWrites:s.storageWrites, keys:s.keys} : null; })()`);
}

async function expectedAssetMap(assetDir) {
  const result = {};
  for (const name of ASSET_NAMES) {
    const bytes = await readFile(path.join(assetDir, name));
    result[name] = { bytes: bytes.length, sha256: sha256(bytes) };
  }
  return result;
}

async function main() {
  const required = [MODE, ASSETS, FIXTURES, BUILD_REPORT, REPORT_PATH, APP, BINARY, VERSION, ARCHIVE, ARCHIVE_SHA];
  assert(required.every(Boolean), "browser route environment is incomplete");
  assert(MODE === "smoke" || MODE === "qualify", "invalid browser route mode");
  assert(process.platform === "darwin" && process.arch === "arm64", "native qualification requires macOS arm64");
  assert(VERSION === EXPECTED_VERSION && ARCHIVE_SHA === EXPECTED_ARCHIVE_SHA, "Chrome pin mismatch");
  assert(spawnSync("/usr/bin/uname", ["-m"], { encoding: "utf8" }).stdout.trim() === "arm64", "host is not native arm64");
  assert((await stat(BINARY)).isFile(), "pinned Chrome binary is missing");

  const buildReport = JSON.parse(await readFile(BUILD_REPORT, "utf8"));
  assert(buildReport.status === "mac-player-build-pass", "browser route is not bound to a passing player build");
  const expectedAssets = await expectedAssetMap(ASSETS);
  const server = await createPlayerServer({ root: ASSETS });
  const origin = `http://127.0.0.1:${server.address().port}`;
  const report = {
    schema_version: 1,
    status: "running",
    mode: MODE,
    run_id: `${new Date().toISOString().replace(/[-:.]/g, "")}-${randomBytes(4).toString("hex")}`,
    source: buildReport.source,
    build_run_id: buildReport.run_id,
    build_report_sha256: sha256(await readFile(BUILD_REPORT)),
    package: buildReport.package,
    browser: { product: "Chrome for Testing", version_expected: EXPECTED_VERSION, revision: CFT_REVISION,
      binary_version: "not-checked", archive_sha256: ARCHIVE_SHA, requested_platform: "mac-arm64",
      visible: true, headless: false, launch_method: "pinned_binary_direct", keychain_mode: "mock",
      app_bundle: path.basename(APP) },
    hosted_ci: "not-claimed", hardware: "not-run", release: "not-run",
    origin,
    assets: expectedAssets,
    fixtures: {},
    scenarios: [],
    observations: { network: [], frames: [], accessibility: {}, viewport: {}, audio: {}, cleanup: {} },
    screenshots: {},
    cleanup: { browser_processes_retired: false, browser_profile_removed: false, browser_home_removed: false,
      generated_fixtures_removed: false, browser_extraction_removed: false, prior_foreground_process_restored: false },
  };
  let profile = "";
  let browserHome = "";
  let browserCdp;
  let pageCdp;
  let browserProcess;
  let preLaunchFrontmostIdentity = null;
  let launchOutput = "";
  let launchError = null;
  const responseBodies = new Map();
  const pendingReads = [];
  const requestInfo = new Map();
  const scenario = (name, ok, details = {}) => report.scenarios.push({ name, status: ok ? "pass" : "fail", details });
  const recordNetwork = async cdp => {
    cdp.on(message => {
      if (message.method === "Network.requestWillBeSent") {
        const p = message.params;
        requestInfo.set(p.requestId, { url: p.request.url, method: p.request.method, type: p.type });
      }
      if (message.method === "Network.responseReceived") {
        const p = message.params;
        const info = requestInfo.get(p.requestId) ?? { url: p.response.url, method: "GET" };
        const record = { url: info.url, method: info.method, status: p.response.status,
          mime: p.response.mimeType, headers: p.response.headers };
        report.observations.network.push(record);
      }
      if (message.method === "Network.loadingFinished") {
        const info = requestInfo.get(message.params.requestId);
        if (!info) return;
        const read = cdp.send("Network.getResponseBody", { requestId: message.params.requestId }).then(body => {
          const bytes = body.base64Encoded ? Buffer.from(body.body, "base64") : Buffer.from(body.body);
          responseBodies.set(info.url, { bytes: bytes.length, sha256: sha256(bytes) });
        }).catch(() => {});
        pendingReads.push(read);
      }
    });
  };

  try {
    profile = await mkdtemp(path.join(os.tmpdir(), "libfuturo-cft-profile-"));
    browserHome = await mkdtemp(path.join(os.tmpdir(), "libfuturo-cft-home-"));
    const activePort = path.join(profile, "DevToolsActivePort");
    preLaunchFrontmostIdentity = processIdentity(frontmostProcessId());
    browserProcess = spawn(BINARY, ["--use-mock-keychain", "--disable-breakpad", "--no-first-run", "--no-default-browser-check", "--disable-background-networking",
      "--disable-component-update", "--disable-sync", "--disable-extensions", "--disable-default-apps",
      "--disable-features=MediaRouter,DialMediaRouteProvider,OptimizationHints", "--no-service-autorun", "--no-proxy-server",
      `--user-data-dir=${profile}`, "--remote-debugging-address=127.0.0.1", "--remote-debugging-port=0",
      "about:blank",
    ], { detached: true, env: { ...process.env, HOME: browserHome }, stdio: ["ignore", "ignore", "pipe"] });
    browserProcess.on("error", error => { launchError = error; });
    browserProcess.stderr.on("data", chunk => { launchOutput += chunk.toString(); });
    const endpointDeadline = Date.now() + 15_000;
    while (!existsSync(activePort) && Date.now() < endpointDeadline) {
      if (launchError) throw launchError;
      if (browserProcess.exitCode !== null || browserProcess.signalCode !== null) {
        const detail = launchOutput.trim() ? `: ${cleanMessage(launchOutput.trim())}` : "";
        throw new Error(`pinned Chrome exited before CDP${detail}`);
      }
      await sleep(50);
    }
    assert(existsSync(activePort), "timed out waiting for Chrome CDP endpoint");
    const endpointLines = (await readFile(activePort, "utf8")).trim().split("\n");
    const port = Number(endpointLines[0]);
    assert(Number.isInteger(port) && port > 0 && port < 65536, "Chrome exposed an invalid CDP port");
    const browserInfo = await fetch(`http://127.0.0.1:${port}/json/version`).then(r => r.json());
    assert(browserInfo.Browser === `Chrome/${EXPECTED_VERSION}`, "running Chrome version differs from the pinned binary");
    report.browser.binary_version = browserInfo.Browser;
    browserCdp = await Cdp.connect(browserInfo.webSocketDebuggerUrl);
    const targets = await fetch(`http://127.0.0.1:${port}/json/list`).then(r => r.json());
    const pageTarget = targets.find(target => target.type === "page");
    assert(pageTarget?.webSocketDebuggerUrl, "visible Chrome page target did not appear");
    pageCdp = await Cdp.connect(pageTarget.webSocketDebuggerUrl);
    await recordNetwork(pageCdp);
    await loadTarget(pageCdp, origin + "/");
    await sleep(300);

    const assetSet = new Set(ASSET_NAMES.filter(name => name !== "NOTICE-palette.md")
      .map(name => new URL(name === "index.html" ? "/" : `/${name}`, origin).href));
    const network = report.observations.network;
    const browserAssetNames = ASSET_NAMES.filter(name => name !== "NOTICE-palette.md");
    await waitFor(async () => browserAssetNames.every(name => responseBodies.has(
      new URL(name === "index.html" ? "/" : `/${name}`, origin).href)), "all browser asset response bodies");
    const networkClean = network.length === browserAssetNames.length && network.every(row =>
      assetSet.has(row.url) && row.method === "GET" && row.status === 200);
    for (const name of ASSET_NAMES) {
      const url = new URL(name === "index.html" ? "/" : `/${name}`, origin).href;
      let body = responseBodies.get(url);
      if (name === "NOTICE-palette.md") {
        const response = await fetch(url);
        const bytes = Buffer.from(await response.arrayBuffer());
        body = { bytes: bytes.length, sha256: sha256(bytes) };
        responseBodies.set(url, body);
        assert(response.status === 200 && response.headers.get("content-type") === "text/markdown; charset=utf-8",
          "palette notice route did not preserve its fixed MIME");
        assert(response.headers.get("cache-control") === "no-store" &&
          response.headers.get("referrer-policy") === "no-referrer" &&
          response.headers.get("x-content-type-options") === "nosniff" &&
          response.headers.get("content-security-policy")?.includes("default-src 'self'"),
        "palette notice route did not preserve its security headers");
      }
      assert(body && body.sha256 === expectedAssets[name].sha256 && body.bytes === expectedAssets[name].bytes,
        `served asset digest mismatch: ${name}`);
      const response = network.find(item => item.url === url);
      const expectedMime = name.endsWith(".wasm") ? "application/wasm" : name.endsWith(".css") ? "text/css" : name.endsWith(".md") ? "text/markdown" : name.endsWith(".html") ? "text/html" : "text/javascript";
      if (name !== "NOTICE-palette.md") {
        assert(response?.mime?.startsWith(expectedMime), `served MIME mismatch: ${name}`);
        assert(header(response.headers, "cache-control") === "no-store" &&
          header(response.headers, "referrer-policy") === "no-referrer" &&
          header(response.headers, "x-content-type-options") === "nosniff" &&
          header(response.headers, "content-security-policy")?.includes("default-src 'self'") &&
          header(response.headers, "content-security-policy")?.includes("'wasm-unsafe-eval'"),
        `security response headers are incomplete: ${name}`);
      }
    }
    // Smoke returns before the full interaction route below. Preserve the
    // same measured response-body evidence for both modes before that exit.
    await Promise.all(pendingReads);
    report.observations.served_body_hashes = Object.fromEntries(responseBodies);
    report.observations.network_clean = networkClean;
    scenario("server_assets_identity", networkClean, { assets: Object.keys(expectedAssets).length,
      network_requests: network.length, only_fixed_assets: networkClean, notice_direct_get: true });
    assert(networkClean, "browser requested an unknown or duplicate network resource");

    const readiness = await evaluate(pageCdp, `({status:document.querySelector('#player-status').textContent,
      startDisabled:document.querySelector('#start-session').disabled,audio:document.querySelector('#audio-copy').textContent,
      fileDisabled:document.querySelector('#content-file').disabled,profile:document.querySelector('.profile').textContent,
      errors:window.__libfuturoObservation.errors})`);
    assert(readiness.startDisabled && !readiness.fileDisabled && readiness.status.includes("Emulator ready") && readiness.audio.includes("starts when you start"),
      `player readiness or no-gesture-audio contract failed: ${JSON.stringify(readiness)}`);
    assert(readiness.errors.length === 0, "browser reported a page error");
    scenario("runtime_ready", true, { ready: true, audio_before_gesture: "inactive", profile: readiness.profile });

    const fixtureNames = ["controls.a78", "buttons.a78", "reset.a78", "select.a78", "wrong.bin", "empty.a78", "malformed.a78", "oversized.a78"];
    for (const name of fixtureNames) {
      const bytes = await readFile(path.join(FIXTURES, name));
      report.fixtures[name] = { bytes: bytes.length, sha256: sha256(bytes) };
    }
    const invalids = ["wrong.bin", "empty.a78", "malformed.a78", "oversized.a78"];
    const refusals = [];
    for (const name of invalids) {
      await chooseFile(pageCdp, path.join(FIXTURES, name), false);
      const observed = await evaluate(pageCdp, `({status:document.querySelector('#player-status').textContent,
        error:document.querySelector('#file-error').textContent,startDisabled:document.querySelector('#start-session').disabled})`);
      assert(observed.startDisabled && observed.error.includes("cannot be loaded") && !observed.error.includes(name), `unsafe or misleading refusal for ${name}`);
      refusals.push(name);
    }
    await chooseFile(pageCdp, path.join(FIXTURES, "controls.a78"));
    const selected = await evaluate(pageCdp, `({status:document.querySelector('#player-status').textContent,startDisabled:document.querySelector('#start-session').disabled,error:document.querySelector('#file-error').hidden})`);
    assert(!selected.startDisabled && selected.status.includes("A78 selected") && selected.error, "valid retry did not recover after rejected files");
    scenario("picker_admission_retry", true, { rejected: refusals, valid_retry: true, content_name_not_shown: true });

    await click(pageCdp, "#start-session");
    await waitFor(async () => (await evaluate(pageCdp, "window.__libfuturoObservation.frames.length")) >= 3, "initial guest frames", 10_000);
    const initial = await sample(pageCdp, 0);
    assert(initial?.frame?.width === 320 && initial.frame.height === 242, "canvas did not receive the exact 320x242 guest image");
    assert(JSON.stringify(initial.frame.samples.top) === JSON.stringify([0, 0, 0, 255]) &&
      JSON.stringify(initial.frame.samples.left) === JSON.stringify([0, 0, 0, 255]) &&
      JSON.stringify(initial.frame.samples.first) === JSON.stringify([0, 0, 0, 255]) &&
      JSON.stringify(initial.frame.samples.right) === JSON.stringify([132, 39, 0, 255]),
      `neutral startup image differs from the API7 oracle: ${JSON.stringify(initial.frame.samples)}`);
    await waitFor(async () => (await evaluate(pageCdp, "window.__libfuturoObservation.audioBuffers.length")) >= 2, "Web Audio sample scheduling", 10_000);
    await waitFor(async () => (await evaluate(pageCdp, "window.__libfuturoObservation.pcm.length")) >= 2, "Web Audio PCM hashes", 10_000);
    const audio = await evaluate(pageCdp, `({contexts:window.__libfuturoObservation.audioContexts,states:window.__libfuturoObservation.audioStates,
      buffers:window.__libfuturoObservation.audioBuffers.slice(0,3),pcm:window.__libfuturoObservation.pcm.slice(0,3),starts:window.__libfuturoObservation.audioStarts,
      context_states:window.__libfuturoObservation.contextRefs.map(c=>c.state),text:document.querySelector('#audio-copy').textContent})`);
    assert(audio.contexts === 1 && audio.buffers[0].rate === 48000 && audio.buffers[0].channels === 1 && audio.buffers[0].count === 54,
      "Web Audio did not start on gesture with the API 7 mono 48 kHz partial frame");
    assert(audio.pcm[0].sha256 === "fb41844364ec4a777d23f430416dd2ad5d8d4140824e9e56b96ded43b830854b" &&
      audio.pcm[1].sha256 === "2c8ebfc099b8c89d6b332be438b0efe5a72a957582ffa273baf3f6b1de1e829e",
    "Web Audio samples differ from the independent first/steady PCM oracles");
    report.observations.frames.push({ width: 320, height: 242, samples: initial.frame.samples });
    report.observations.audio = { contexts: audio.contexts, states: audio.states, first_sample_counts: audio.buffers.map(b => b.count), starts: audio.starts,
      physical_speaker_output: "not-observed" };
    scenario("frame_audio_oracle", true, { first_frame: "pass", dimensions: "320x242", first_partial_pcm_samples: 54,
      sample_rate: 48000, channels: 1,
      context_after_start: audio.contexts === 1,
      pcm_sha256: audio.pcm.slice(0, 2).map(row => row.sha256) });

    if (MODE === "smoke") {
      report.status = "smoke-pass";
      return report;
    }

    // One public guest advance is the observation unit. The separate fixture
    // marker transitions prove keyboard and console bits across the actual UI.
    await click(pageCdp, "#playfield");
    const expectedColors = {
      ArrowUp: [91, 0, 71, 255], ArrowDown: [107, 0, 89, 255],
      ArrowLeft: [122, 17, 105, 255], ArrowRight: [137, 40, 120, 255],
      KeyZ: [58, 43, 0, 255], Space: [58, 43, 0, 255], KeyX: [102, 40, 0, 255],
    };
    const inputOutcomes = {};
    const nextGuestFrame = async () => {
      const count = await evaluate(pageCdp, "window.__libfuturoObservation.frames.length");
      await waitFor(async () => (await evaluate(pageCdp, "window.__libfuturoObservation.frames.length")) > count,
        "next observed guest frame", 4_000);
      return evaluate(pageCdp, "window.__libfuturoObservation.frames.at(-1).samples.first");
    };
    const waitForGuestMarkerSince = async (frameIndex, expected, label) => {
      const expectedJson = JSON.stringify(expected);
      const expectedLiteral = JSON.stringify(expectedJson);
      return waitFor(async () => evaluate(pageCdp, `(() => {
        const frames=window.__libfuturoObservation.frames;
        for(let index=${frameIndex};index<frames.length;index++){
          if(JSON.stringify(frames[index].samples.first)===${expectedLiteral})
            return {index,sample:frames[index].samples.first};
        }
        return null;
      })()`), label, 4_000);
    };
    const directionalColors = Object.fromEntries(Object.entries(expectedColors).filter(([code]) => code.startsWith("Arrow")));
    for (const [code, color] of Object.entries(directionalColors)) {
      await key(pageCdp, "keyDown", code, code);
      const observed = await nextGuestFrame();
      assert(JSON.stringify(observed) === JSON.stringify(color), `${code} did not reach the generated guest oracle`);
      await key(pageCdp, "keyUp", code, code);
      await nextGuestFrame();
      inputOutcomes[code] = { expected_rgba: color, observed_rgba: observed };
    }
    await key(pageCdp, "keyDown", "z", "KeyZ");
    let observed = await nextGuestFrame();
    assert(JSON.stringify(observed) === JSON.stringify([58, 43, 0, 255]), "Z did not assert port 0 Button 1");
    await key(pageCdp, "keyUp", "z", "KeyZ"); await nextGuestFrame();
    inputOutcomes.KeyZ = { expected_rgba: [58, 43, 0, 255], observed_rgba: observed };
    await key(pageCdp, "keyDown", " ", "Space");
    observed = await nextGuestFrame();
    assert(JSON.stringify(observed) === JSON.stringify([58, 43, 0, 255]), "Space did not assert the Button 1 alias");
    await key(pageCdp, "keyUp", " ", "Space"); await nextGuestFrame();
    inputOutcomes.Space = { expected_rgba: [58, 43, 0, 255], observed_rgba: observed };

    await chooseFile(pageCdp, path.join(FIXTURES, "buttons.a78"));
    await click(pageCdp, "#start-session");
    await click(pageCdp, "#playfield");
    await key(pageCdp, "keyDown", "z", "KeyZ");
    observed = await nextGuestFrame();
    assert(JSON.stringify(observed) === JSON.stringify([103, 0, 0, 255]), "two-button fixture did not observe port 0 Button 1");
    await key(pageCdp, "keyUp", "z", "KeyZ"); await nextGuestFrame();
    await key(pageCdp, "keyDown", "x", "KeyX");
    observed = await nextGuestFrame();
    assert(JSON.stringify(observed) === JSON.stringify([119, 0, 24, 255]), "two-button fixture did not observe port 0 Button 2");
    await key(pageCdp, "keyUp", "x", "KeyX"); await nextGuestFrame();
    inputOutcomes.KeyX = { expected_rgba: [119, 0, 24, 255], observed_rgba: observed };

    // Browser-generated Reset and Select fixtures inspect their active-low
    // guest pins on every advance and paint distinct asserted/released values.
    await chooseFile(pageCdp, path.join(FIXTURES, "reset.a78"));
    await click(pageCdp, "#start-session");
    await nextGuestFrame(); // API 7's startup partial interval.
    await nextGuestFrame(); // One released steady interval before the switch pulse.
    const resetStartIndex = await evaluate(pageCdp, "window.__libfuturoObservation.frames.length");
    await click(pageCdp, "#reset-console");
    const resetPressed = await waitForGuestMarkerSince(resetStartIndex, [50, 20, 160, 255],
      "Reset guest marker after one advance");
    assert(resetPressed, "Reset did not reach the guest for one advance");
    await waitFor(async () => (await evaluate(pageCdp,
      `window.__libfuturoObservation.frames.length > ${resetPressed.index + 1}`)) === true,
    "Reset release frame", 4_000);
    const resetReleased = await evaluate(pageCdp,
      `window.__libfuturoObservation.frames[${resetPressed.index + 1}].samples.first`);
    assert(JSON.stringify(resetReleased) === JSON.stringify([174, 93, 44, 255]), "Reset remained held after its one-frame event");
    await chooseFile(pageCdp, path.join(FIXTURES, "select.a78"));
    await click(pageCdp, "#start-session");
    await nextGuestFrame(); // API 7's startup partial interval.
    await nextGuestFrame(); // One released steady interval before the switch pulse.
    const selectStartIndex = await evaluate(pageCdp, "window.__libfuturoObservation.frames.length");
    await click(pageCdp, "#select-console");
    const selectPressed = await waitForGuestMarkerSince(selectStartIndex, [83, 0, 134, 255],
      "Select guest marker after one advance");
    assert(selectPressed, "Select did not reach the guest for one advance");
    await waitFor(async () => (await evaluate(pageCdp,
      `window.__libfuturoObservation.frames.length > ${selectPressed.index + 1}`)) === true,
    "Select release frame", 4_000);
    const selectReleased = await evaluate(pageCdp,
      `window.__libfuturoObservation.frames[${selectPressed.index + 1}].samples.first`);
    assert(JSON.stringify(selectReleased) === JSON.stringify([160, 76, 22, 255]), "Select remained held after its one-frame event");
    const observer = await evaluate(pageCdp, "window.__libfuturoObservation.keys");
    assert(observer.some(k => k.code === "KeyZ" && k.prevented && k.target === "playfield") &&
      observer.some(k => k.code === "KeyX" && k.prevented && k.target === "playfield"), "focused game keys were not observed as prevented input");
    await click(pageCdp, "#playfield");
    await key(pageCdp, "keyDown", "Escape", "Escape");
    await key(pageCdp, "keyUp", "Escape", "Escape");
    await key(pageCdp, "keyDown", "z", "KeyZ", 1);
    await key(pageCdp, "keyUp", "z", "KeyZ", 1);
    await key(pageCdp, "keyDown", "Tab", "Tab", 8);
    await key(pageCdp, "keyUp", "Tab", "Tab", 8);
    const reverseTab = await evaluate(pageCdp, `(() => ({active:document.activeElement.id,
      keys:window.__libfuturoObservation.keys.slice(-1)}))()`);
    assert(reverseTab.active === "select-console" &&
      reverseTab.keys.some(k => k.code === "Tab" && k.shiftKey && !k.prevented && k.target === "playfield"),
    "Shift+Tab must leave the playfield unhandled and move focus to the preceding native control");
    await click(pageCdp, "#playfield");
    await key(pageCdp, "keyDown", "Tab", "Tab");
    await key(pageCdp, "keyUp", "Tab", "Tab");
    const focusAndEscape = await evaluate(pageCdp, `(() => ({active:document.activeElement.id,
      activeHref:document.activeElement.closest('a')?.href || '',
      focusVisible:document.activeElement.matches(':focus-visible') && getComputedStyle(document.activeElement).outlineStyle!=='none',
      keys:window.__libfuturoObservation.keys.slice(-4)}))()`);
    assert(focusAndEscape.focusVisible && focusAndEscape.activeHref.endsWith("/NOTICE-palette.md") &&
      focusAndEscape.keys.some(k => k.code === "Tab" && !k.shiftKey && !k.prevented && k.target === "playfield") &&
      focusAndEscape.keys.some(k => k.code === "Escape" && !k.prevented) &&
      focusAndEscape.keys.some(k => k.code === "KeyZ" && !k.prevented),
    "Tab, Escape, modified shortcuts or visible keyboard focus were captured incorrectly");
    scenario("keyboard_console_input", true, { port0_keys: Object.keys(inputOutcomes), focused_key_events: observer.length,
      canvas_oracle_samples: inputOutcomes, tab_escape: true, shift_tab_unhandled: true,
      shift_tab_target: reverseTab.active, forward_tab_unhandled: true, escape_unhandled: true,
      modified_key_unhandled: true, visible_keyboard_focus: focusAndEscape.focusVisible });

    const runningActions = await evaluate(pageCdp, `(() => {
      const session = document.querySelector(".session-actions");
      const pause = document.querySelector("#pause-session");
      const stop = document.querySelector("#stop-session");
      const consoleActions = document.querySelector("#console-actions");
      const audioStatus = document.querySelector(".audio-status");
      const visible = element => !element.hidden && element.getBoundingClientRect().width > 0 &&
        element.getBoundingClientRect().height > 0;
      const pauseStyle = getComputedStyle(pause);
      const stopStyle = getComputedStyle(stop);
      return {
        pause_visible_primary: visible(pause) && pause.classList.contains("button-primary") &&
          pauseStyle.backgroundColor === "rgb(255, 209, 102)",
        stop_visible_secondary: visible(stop) && stop.classList.contains("button-stop") &&
          !stop.classList.contains("button-primary") && stopStyle.backgroundColor === "rgb(38, 56, 67)",
        session_actions_grouped: pause.parentElement === session && stop.parentElement === session,
        console_actions_separate: visible(consoleActions) && consoleActions !== session &&
          consoleActions.parentElement === session.parentElement &&
          [...consoleActions.querySelectorAll("button")].length === 2 &&
          [...consoleActions.querySelectorAll("button")].every(visible),
        audio_status_separate: visible(audioStatus) && audioStatus !== session &&
          audioStatus !== consoleActions && audioStatus.parentElement === session.parentElement &&
          Boolean(document.querySelector("#audio-copy").textContent.trim()),
      };
    })()`);
    assert(Object.values(runningActions).every(Boolean),
      `running session action hierarchy was not observed: ${JSON.stringify(runningActions)}`);
    const runningActionCapture = await captureRunningActions(pageCdp);
    report.screenshots.running_actions = runningActionCapture.screenshot;
    report.observations.running_actions = { ...runningActionCapture.observation, hierarchy: runningActions };

    await click(pageCdp, "#pause-session");
    const paused = await evaluate(pageCdp, `({status:document.querySelector('#player-status').textContent,resume:!document.querySelector('#resume-session').hidden,
      resumePrimary:document.querySelector('#resume-session').classList.contains('button-primary'),
      stop:!document.querySelector('#stop-session').hidden,
      stopPrimary:document.querySelector('#stop-session').classList.contains('button-primary'),
      pauseHidden:document.querySelector('#pause-session').hidden, pending:window.__libfuturoObservation.rafPending.size})`);
    assert(paused.status.includes("paused") && paused.resume && paused.resumePrimary && paused.stop &&
      !paused.stopPrimary && paused.pauseHidden, "Pause did not expose a primary Resume action and secondary Stop");
    await click(pageCdp, "#resume-session");
    await waitFor(async () => (await evaluate(pageCdp,
      "document.querySelector('#player-status').textContent.includes('resumed')")) === true, "resume before hiding tab");
    const visibilityWindow = await browserCdp.send("Browser.getWindowForTarget", { targetId: pageTarget.id });
    await browserCdp.send("Browser.setWindowBounds", { windowId: visibilityWindow.windowId,
      bounds: { windowState: "minimized" } });
    await waitFor(async () => (await evaluate(pageCdp, "document.hidden")) === true,
      "game page visibilitychange to hidden", 8_000);
    await browserCdp.send("Browser.setWindowBounds", { windowId: visibilityWindow.windowId,
      bounds: { windowState: "normal" } });
    await waitFor(async () => (await evaluate(pageCdp, "document.hidden")) === false,
      "game page visibilitychange to visible", 8_000);
    const hiddenStatus = await waitFor(async () => {
      const status = await evaluate(pageCdp, "document.querySelector('#player-status').textContent");
      return status.includes("hidden") ? status : null;
    }, "real tab hide", 8_000);
    await click(pageCdp, "#resume-session");
    await waitFor(async () => (await evaluate(pageCdp, "document.querySelector('#player-status').textContent.includes('resumed')")) === true, "explicit resume");
    await click(pageCdp, "#stop-session");
    const stopped = await evaluate(pageCdp, `({status:document.querySelector('#player-status').textContent,
      inputEmpty:document.querySelector('#content-file').value === '', pending:window.__libfuturoObservation.rafPending.size})`);
    assert(stopped.status.includes("Emulator ready") && stopped.inputEmpty && stopped.pending === 0,
      "Stop did not clear selection or retire scheduled work");
    const audioAfterStop = await evaluate(pageCdp, "window.__libfuturoObservation.contextRefs.map(c=>c.state)");
    assert(audioAfterStop.every(state => state === "closed"), "Stop left an active browser AudioContext");
    const reopenFrameCount = await evaluate(pageCdp, "window.__libfuturoObservation.frames.length");
    await chooseFile(pageCdp, path.join(FIXTURES, "controls.a78"));
    await click(pageCdp, "#start-session");
    await waitFor(async () => (await evaluate(pageCdp, "window.__libfuturoObservation.frames.length")) > reopenFrameCount,
      "same-fixture reopen frame");
    const reopened = await evaluate(pageCdp, `({sample:window.__libfuturoObservation.frames[${reopenFrameCount}].samples.first,
      state:document.querySelector('#player-status').textContent})`);
    assert(JSON.stringify(reopened.sample) === JSON.stringify([0, 0, 0, 255]) && reopened.state.includes("Session started"),
      `same fixture did not reopen with a fresh guest session: ${JSON.stringify(reopened)}`);
    await click(pageCdp, "#stop-session");
    scenario("pause_visibility_resume_stop", true, { pause: "pass", hidden: hiddenStatus, explicit_resume: "pass", stop: stopped,
      audio_contexts_after_stop: audioAfterStop, clean_same_fixture_reopen: reopened });

    const privacy = await evaluate(pageCdp, `({storage:window.__libfuturoObservation.storageWrites,
      local:localStorage.length,session:sessionStorage.length,body:document.body.innerText,
      requests:performance.getEntriesByType('resource').map(e=>e.name)})`);
    const privacyPass = privacy.storage === 0 && privacy.local === 0 && privacy.session === 0 &&
      !privacy.body.includes("controls.a78") && !privacy.body.includes("buttons.a78") && networkClean;
    assert(privacyPass, "content selection wrote storage or exposed fixture names");
    scenario("privacy_network_storage", privacyPass, { storage_calls: privacy.storage, storage_entries: privacy.local + privacy.session,
      content_names_absent: true, network_only_fixed_assets: networkClean });

    const ax = await pageCdp.send("Accessibility.getFullAXTree");
    const axNames = ax.nodes.map(node => node.name?.value).filter(Boolean);
    const statusRole = await evaluate(pageCdp,
      "({role:document.querySelector('#player-status').getAttribute('role'),live:document.querySelector('#player-status').getAttribute('aria-live')})");
    assert(statusRole.role === "status" && statusRole.live === "polite", "session status is not a polite live region");
    const layout = await evaluate(pageCdp, `(() => { const c=document.querySelector('#playfield'); return {
      width:innerWidth,scrollWidth:document.documentElement.scrollWidth,canvasWidth:c.getBoundingClientRect().width,
      canvasHeight:c.getBoundingClientRect().height,dpr:devicePixelRatio,
      controls:[...document.querySelectorAll('button,input,label,canvas')].map(e=>({id:e.id,label:e.getAttribute('aria-label')||e.labels?.[0]?.textContent||e.textContent.trim(),tabindex:e.tabIndex})),
      focusVisible:getComputedStyle(c).outlineStyle!=='none' && getComputedStyle(c).outlineWidth!=='0px' }; })()`);
    await pageCdp.send("Emulation.setDeviceMetricsOverride", { width: 320, height: 900, deviceScaleFactor: 1, mobile: false });
    const narrow = await evaluate(pageCdp, "({width:innerWidth,scroll:document.documentElement.scrollWidth})");
    await scrollPageToTop(pageCdp);
    const narrowShot = await pageCdp.send("Page.captureScreenshot", { format: "png", fromSurface: true, captureBeyondViewport: false });
    const narrowShotPath = path.join(path.dirname(REPORT_PATH), "mac-player-320.png");
    await writeFile(narrowShotPath, Buffer.from(narrowShot.data, "base64"), { mode: 0o600 });
    report.screenshots.at_320_css_pixels = { file: path.basename(narrowShotPath),
      sha256: sha256(Buffer.from(narrowShot.data, "base64")) };
    await pageCdp.send("Emulation.clearDeviceMetricsOverride");
    const accessPass = axNames.includes("No cartridge selected") && axNames.includes("Game controls") && axNames.includes("Game screen") &&
      layout.controls.some(c => c.id === "content-file" && c.label.includes("Choose local")) && narrow.scroll <= narrow.width &&
      focusAndEscape.focusVisible;
    report.observations.accessibility = { named_controls: layout.controls, tree_names: axNames.slice(0, 40),
      focus_indicator: focusAndEscape.focusVisible, status_role: statusRole };
    report.observations.viewport = { default: layout, at_320_css_pixels: narrow, browser_zoom_200: "not-yet-observed" };
    scenario("accessibility_layout", accessPass, { named_controls: layout.controls, at_320_css_pixels: narrow,
      visible_keyboard_focus: focusAndEscape.focusVisible, polite_status: true });
    assert(accessPass, "accessibility tree or 320 CSS pixel layout contract failed");

    await scrollPageToTop(pageCdp);
    const defaultShot = await pageCdp.send("Page.captureScreenshot", { format: "png", fromSurface: true, captureBeyondViewport: false });
    const defaultShotPath = path.join(path.dirname(REPORT_PATH), "mac-player-default.png");
    await writeFile(defaultShotPath, Buffer.from(defaultShot.data, "base64"), { mode: 0o600 });
    report.screenshots.default = { file: path.basename(defaultShotPath), sha256: sha256(Buffer.from(defaultShot.data, "base64")) };

    // This is a browser chrome zoom command sent through the real desktop key
    // path, not emulated DPR or CSS/page scale. Target only the already-running
    // browser PID; activating by bundle ID can launch a different matching app.
    const appBundleId = spawnSync("/usr/libexec/PlistBuddy", ["-c", "Print :CFBundleIdentifier", path.join(APP, "Contents/Info.plist")], { encoding: "utf8" }).stdout.trim();
    assert(/^[A-Za-z0-9.-]+$/.test(appBundleId), "could not identify the pinned browser app bundle");
    assert(Number.isSafeInteger(browserProcess.pid) && browserProcess.pid > 0,
      "the pinned browser child has no valid process ID");
    const browserProcessIdentity = processIdentity(browserProcess.pid);
    assert(browserProcessIdentity.bundleId === appBundleId,
      "the launched process does not belong to the pinned browser bundle");
    const beforeZoom = await evaluate(pageCdp, "devicePixelRatio");
    const browserWindow = await browserCdp.send("Browser.getWindowForTarget", { targetId: pageTarget.id });
    const beforeBounds = browserWindow.bounds;
    let afterZoom = beforeZoom;
    let actualZoom = 1;
    let zoomWidth = await evaluate(pageCdp, "innerWidth");
    let zoomOverflow = await evaluate(pageCdp, "document.documentElement.scrollWidth");
    let zoomPass = false;
    let actualBounds = browserWindow;
    try {
      const zoomFrontmost = activateAndPressZoomShortcutForProcess(browserProcessIdentity);
      const zoomFrontmostProcessId = zoomFrontmost.pid;
      const zoomFrontmostBundleId = zoomFrontmost.bundleId;
      report.observations.viewport.zoom_app_activation = { target_bundle_id: appBundleId,
        frontmost_bundle_id: zoomFrontmostBundleId, target_process_id: browserProcess.pid,
        frontmost_process_id: zoomFrontmostProcessId,
        matched: zoomFrontmostProcessId === browserProcess.pid && zoomFrontmostBundleId === appBundleId };
      assert(zoomFrontmostProcessId === browserProcess.pid && zoomFrontmostBundleId === appBundleId,
        "the pinned browser process did not become frontmost for the bounded zoom check");
      afterZoom = await evaluate(pageCdp, "devicePixelRatio");
      for (let index = 0; index < 8 && afterZoom < beforeZoom * 1.9; index += 1) {
        activateAndPressZoomShortcutForProcess(browserProcessIdentity);
        await sleep(120);
        afterZoom = await evaluate(pageCdp, "devicePixelRatio");
      }
      actualZoom = afterZoom / beforeZoom;
      actualBounds = await browserCdp.send("Browser.getWindowForTarget", { targetId: pageTarget.id });
      zoomWidth = await evaluate(pageCdp, "innerWidth");
      for (let index = 0; index < 5 && Math.abs(zoomWidth - 320) > 2; index += 1) {
        const delta = Math.round((320 - zoomWidth) * actualZoom);
        await browserCdp.send("Browser.setWindowBounds", {
          windowId: actualBounds.windowId,
          bounds: { width: Math.max(400, Math.min(1200, actualBounds.bounds.width + delta)),
            height: actualBounds.bounds.height, windowState: "normal" },
        });
        await sleep(150);
        actualBounds = await browserCdp.send("Browser.getWindowForTarget", { targetId: pageTarget.id });
        zoomWidth = await evaluate(pageCdp, "innerWidth");
      }
      zoomOverflow = await evaluate(pageCdp, "document.documentElement.scrollWidth");
      zoomPass = actualZoom >= 1.9 && actualZoom <= 2.1 && Math.abs(zoomWidth - 320) <= 2 && zoomOverflow <= zoomWidth;
      if (zoomPass) {
        await scrollPageToTop(pageCdp);
        const zoomShot = await pageCdp.send("Page.captureScreenshot", { format: "png", fromSurface: true, captureBeyondViewport: false });
        const zoomShotPath = path.join(path.dirname(REPORT_PATH), "mac-player-200-percent.png");
        await writeFile(zoomShotPath, Buffer.from(zoomShot.data, "base64"), { mode: 0o600 });
        report.screenshots.actual_200_percent = { file: path.basename(zoomShotPath),
          sha256: sha256(Buffer.from(zoomShot.data, "base64")) };
      }
    } finally {
      await browserCdp.send("Browser.setWindowBounds", { windowId: browserWindow.windowId, bounds: beforeBounds }).catch(() => {});
      activateExistingProcess(preLaunchFrontmostIdentity,
        "could not restore the already-running prior foreground process after the bounded zoom check");
      if (frontmostProcessId() !== preLaunchFrontmostIdentity.pid || !matchesProcessIdentity(preLaunchFrontmostIdentity)) {
        throw new Error("the same prior foreground process was not restored after the bounded zoom check");
      }
    }
    report.observations.viewport.browser_zoom_200 = { before_dpr: beforeZoom, after_dpr: afterZoom,
      ratio: actualZoom, css_width: zoomWidth, scroll_width: zoomOverflow, observed: zoomPass,
      window_before: beforeBounds, window_after: actualBounds.bounds, source: "real browser command-plus shortcut" };
    scenario("browser_zoom_200", zoomPass, report.observations.viewport.browser_zoom_200);

    const allPassed = report.scenarios.every(row => row.status === "pass");
    report.status = MODE === "smoke" ? "smoke-pass" : allPassed ? "qualified" : "qualification-incomplete";
    if (MODE === "smoke") report.scenarios = report.scenarios.filter(row => row.name === "server_assets_identity" || row.name === "runtime_ready" || row.name === "frame_audio_oracle");
    if (MODE === "qualify" && !allPassed) throw new Error("one or more required browser scenarios did not pass");
    return report;
  } catch (error) {
    report.status = MODE === "smoke" ? "smoke-failed" : "qualification-incomplete";
    report.failure = { message: cleanMessage(error.message) };
    throw Object.assign(error, { browserReport: report });
  } finally {
    await browserCdp?.send("Browser.close").catch(() => {});
    pageCdp?.close();
    browserCdp?.close();
    await Promise.allSettled(pendingReads);
    const processGroupExists = () => {
      if (!browserProcess?.pid) return false;
      try { process.kill(-browserProcess.pid, 0); return true; }
      catch (error) { if (error.code === "ESRCH") return false; if (error.code === "EPERM") return true; throw error; }
    };
    report.cleanup.browser_process_group_present_before_cleanup = processGroupExists();
    if (processGroupExists()) { try { process.kill(-browserProcess.pid, "SIGTERM"); } catch { /* exited */ } }
    for (let index = 0; index < 50 && processGroupExists(); index += 1) await sleep(100);
    if (processGroupExists()) {
      try { process.kill(-browserProcess.pid, "SIGKILL"); } catch { /* exited */ }
      for (let index = 0; index < 10 && processGroupExists(); index += 1) await sleep(100);
    }
    if (!processGroupExists()) {
      if (profile && existsSync(profile)) await rm(profile, { recursive: true, force: true });
      if (browserHome && existsSync(browserHome)) await rm(browserHome, { recursive: true, force: true });
    }
    if (browserProcess && preLaunchFrontmostIdentity) {
      try {
        if (!matchesProcessIdentity(preLaunchFrontmostIdentity)) {
          throw new Error("the process that was frontmost before Chrome launched is no longer the same process");
        }
        if (frontmostProcessId() !== preLaunchFrontmostIdentity.pid) {
          activateExistingProcess(preLaunchFrontmostIdentity,
            "could not restore the process that was frontmost before the test browser launched");
        }
        report.cleanup.prior_foreground_process_restored = frontmostProcessId() === preLaunchFrontmostIdentity.pid &&
          matchesProcessIdentity(preLaunchFrontmostIdentity);
      } catch {
        report.cleanup.prior_foreground_process_restored = false;
      }
    }
    if (server.listening) await new Promise(resolve => { server.closeAllConnections(); server.close(resolve); });
    report.cleanup.browser_processes_retired = !processGroupExists();
    report.cleanup.browser_profile_removed = !profile || !existsSync(profile);
    report.cleanup.browser_home_removed = !browserHome || !existsSync(browserHome);
    if (report.status === "qualified" && (!report.cleanup.browser_processes_retired || !report.cleanup.browser_profile_removed ||
        !report.cleanup.prior_foreground_process_restored)) {
      report.status = "qualification-incomplete";
      report.scenarios.push({ name: "cleanup", status: "fail", details: report.cleanup });
    } else if (report.status === "qualified") {
      report.scenarios.push({ name: "cleanup", status: "pass", details: report.cleanup });
    }
    if (MODE === "smoke" && report.status === "smoke-pass") report.scenarios.push({ name: "smoke_cleanup", status: "pass", details: report.cleanup });
  }
}

let result;
try {
  result = await main();
} catch (error) {
  result = error.browserReport ?? { schema_version: 1, mode: MODE, status: "qualification-incomplete",
    failure: { message: cleanMessage(error.message) }, scenarios: [], cleanup: {} };
  process.exitCode = 1;
}
if (REPORT_PATH) await writeFile(REPORT_PATH, `${JSON.stringify(result, null, 2)}\n`, { mode: 0o600 });
process.stdout.write(`Mac player browser route: mode=${MODE} status=${result.status} scenarios=${result.scenarios?.filter(row => row.status === "pass").length ?? 0}\n`);
