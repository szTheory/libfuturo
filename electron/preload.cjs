// SPDX-License-Identifier: Apache-2.0
"use strict";

// Sandboxed preload. It exposes one narrow bridge to the page (window.lfHome:
// five methods that return names, opaque ids and enums only) and originates
// every other IPC message itself. No path and no general IPC handle reaches the
// page. A sandboxed preload may require only "electron"; process here is the
// limited sandboxed process object.

const { contextBridge, ipcRenderer } = require("electron");
const language = process.argv?.find(arg => /^--lf-locale=(fr|de|it|es|en)$/.test(arg));
if (language) contextBridge.exposeInMainWorld("lfLocale", language.slice(12));
// App and OS versions for the player's copyable error report.
const host = process.argv?.find(arg => arg.startsWith("--lf-host="));
if (host) contextBridge.exposeInMainWorld("lfHost", JSON.parse(decodeURIComponent(host.slice(10))));

ipcRenderer.on("lf:switch-pro", (_, sample) => {
  const detail = sample ? {
    id: sample.id,
    homeBound: sample.homeBound,
    battery: sample.battery,
    transport: sample.transport,
    mapping: "standard",
    axes: sample.axes,
    buttons: Array.from({ length: sample.id === "Nintendo Switch 2 Pro Controller" ? 21 : 18 },
      (_, index) => ({ pressed: Boolean(sample.mask & (1 << index)) })),
  } : null;
  window.dispatchEvent(new CustomEvent("lf:controller", { detail }));
});
ipcRenderer.on("lf:switch2-status", (_, detail) => {
  window.dispatchEvent(new CustomEvent("lf:switch2-status", { detail }));
});
window.addEventListener("lf:identify-switch-pro", () => ipcRenderer.send("lf:identify-switch-pro"));
window.addEventListener("lf:language", event => ipcRenderer.send("lf:language", String(event.detail)));

contextBridge.exposeInMainWorld("lfQuitPlayer", () => ipcRenderer.invoke("lf:quit-player"));
if (process.platform === "darwin" || process.platform === "linux") {
  contextBridge.exposeInMainWorld("lfDeviceBattery", () => ipcRenderer.invoke("lf:device-battery"));
}
contextBridge.exposeInMainWorld("lfCopyError", text => ipcRenderer.invoke("lf:copy-error", text));
// Cartridge bytes out, a GSPK package (BIOS and cartridge) back.
contextBridge.exposeInMainWorld("lfNgpcPackage", bytes => {
  if (!(bytes instanceof Uint8Array)) return { ok: false, reason: "bad-cart" };
  return ipcRenderer.invoke("lf:ngpc-package", bytes);
});
contextBridge.exposeInMainWorld("lfClearPreviewClips", () => ipcRenderer.invoke("lf:clear-clips"));
contextBridge.exposeInMainWorld("lfReadPreviewClip", key => {
  if (/^[a-f0-9]{64}$/.test(key)) return ipcRenderer.invoke("lf:read-preview-clip", key);
});
contextBridge.exposeInMainWorld("lfSavePreviewClip", (key, bytes, startup) => {
  if (!/^[a-f0-9]{64}$/.test(key) || !(bytes instanceof Uint8Array) || bytes.byteLength > 24 * 1024 * 1024) return false;
  return ipcRenderer.invoke("lf:preview-clip", key, bytes, startup === true);
});
contextBridge.exposeInMainWorld("lfSaveScreenshot", png => {
  if (!(png instanceof Uint8Array) || png.byteLength > 16 * 1024 * 1024) return false;
  return ipcRenderer.invoke("lf:save-screenshot", png);
});

if (process.platform === "darwin") {
  contextBridge.exposeInMainWorld("lfControllerReady", () => ipcRenderer.send("lf:controller-ready"));
  contextBridge.exposeInMainWorld("lfControllerCapture", active => {
    if (typeof active === "boolean") ipcRenderer.send("lf:controller-capture", active);
  });
  contextBridge.exposeInMainWorld("lfControllerSettings", () => ipcRenderer.send("lf:controller-settings"));
  ipcRenderer.on("lf:controller-settings-failed", () => {
    window.dispatchEvent(new CustomEvent("lf:controller-settings-failed"));
  });
}

const FULLSCREEN_STATE_CHANNEL = "lf:fullscreen-state";
const FULLSCREEN_TOGGLE_CHANNEL = "lf:fullscreen-toggle";
const FULLSCREEN_ESCAPE_CHANNEL = "lf:fullscreen-escape";
const NOTICES_CHANNEL = "lf:notices";
const PAGEHIDE_CHANNEL = "lf:pagehide";
const GAME_LOADED_CHANNEL = "lf:game-loaded";
const PREFS_CHANGE_CHANNEL = "lf:prefs-change";
const PREFS_STATE_CHANNEL = "lf:prefs";
const OPEN_READY_CHANNEL = "lf:open-ready";
const OPEN_GAME_CHANNEL = "lf:open-game";
const OPEN_STATUS_CHANNEL = "lf:open-status";
const RECENTS_REQUEST_CHANNEL = "lf:recents-request";
const RECENTS_STATE_CHANNEL = "lf:recents-state";
const OPEN_RECENT_CHANNEL = "lf:open-recent";
const RECENTS_STATUS_CHANNEL = "lf:recents-status";
const HOME_REQUEST_CHANNEL = "lf:home-request";
const HOME_LIST_CHANNEL = "lf:home-list";
const HOME_ADD_FOLDER_CHANNEL = "lf:home-add-folder";
const HOME_REMOVE_ROOT_CHANNEL = "lf:home-remove-root";
const HOME_OPEN_CHANNEL = "lf:home-open";
const COMMAND_CHANNEL = "lf:command";
const EVENT_CHANNEL = "lf:event";

// Host contract (docs/player-host-contract.md). The surface is a fixed list:
// a host can assert exactly which commands and events exist, and nothing else
// crosses this bridge. The page and the shell must agree on the version.
const CONTRACT_VERSION = 1;
const HOST_COMMANDS = new Set([
  "status", "capabilities", "identity", "save-state", "restore-state",
  "reset", "pause", "resume", "open-menu", "close-menu", "shortcuts",
]);
const HOST_EVENT_TYPES = new Set([
  "game-loaded", "capabilities", "session-start", "state-saved",
  "state-restored", "reply",
]);

const hexDigest = value => (typeof value === "string" && /^[0-9a-f]{64}$/.test(value) ? value : null);

function sanitizeIdentity(value) {
  if (!value || typeof value !== "object") return null;
  const contentSha256 = hexDigest(value.contentSha256);
  if (!contentSha256) return null;
  return {
    contentSha256,
    size: Number.isSafeInteger(value.size) && value.size >= 0 ? value.size : null,
    system: ["nes", "a78", "gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc", "ngpc", "neogeo"].includes(value.system) ? value.system : null,
  };
}

function sanitizeCapabilities(value) {
  if (!value || typeof value !== "object") return null;
  return {
    loaded: value.loaded === true,
    paused: value.paused === true,
    saves: value.saves === true,
    saveStates: value.saveStates === true,
    regions: value.regions === true,
    saveKey: value.saveKey === true,
  };
}

function sanitizeCommand(payload) {
  if (!payload || typeof payload !== "object") return null;
  if (payload.contractVersion !== CONTRACT_VERSION) return null;
  if (typeof payload.id !== "string" || payload.id.length > 128) return null;
  if (!HOST_COMMANDS.has(payload.command)) return null;
  const command = { contractVersion: CONTRACT_VERSION, id: payload.id, command: payload.command };
  if (typeof payload.idempotencyKey === "string" && payload.idempotencyKey.length <= 128) {
    command.idempotencyKey = payload.idempotencyKey;
  }
  return command;
}

function sanitizeHostEvent(detail) {
  if (!detail || typeof detail !== "object") return null;
  if (detail.contractVersion !== CONTRACT_VERSION) return null;
  if (!HOST_EVENT_TYPES.has(detail.type)) return null;
  const event = { contractVersion: CONTRACT_VERSION, type: detail.type };
  if (typeof detail.id === "string" && detail.id.length <= 128) event.id = detail.id;
  if (typeof detail.ok === "boolean") event.ok = detail.ok;
  if (typeof detail.code === "string" && detail.code.length <= 40) event.code = detail.code;
  if (typeof detail.slot === "string" && detail.slot.length <= 80) event.slot = detail.slot;
  if (["nes", "a78", "gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc", "ngpc", "neogeo"].includes(detail.system)) event.system = detail.system;
  const identity = sanitizeIdentity(detail.identity);
  if (identity) event.identity = identity;
  const capabilities = sanitizeCapabilities(detail.capabilities);
  if (capabilities) event.capabilities = capabilities;
  return event;
}

// Quit durability: main holds a close and asks for a real pagehide so the
// page's own window listener runs flushSave(). Register at preload evaluation,
// not DOMContentLoaded, so it is ready before any game can load.
ipcRenderer.on(PAGEHIDE_CHANNEL, () => {
  window.dispatchEvent(new PageTransitionEvent("pagehide", { persisted: false }));
});

// The footer link is rewritten by boot.mjs to the absolute URL, so the matcher
// reads the resolved anchor.href, never the literal NOTICE.md attribute.
const NOTICES_ORIGIN = "app://libfuturo";
const NOTICES_PATH = "/NOTICE.md";

// The shipped payload's CSP is `style-src 'self'`, which refuses an injected
// <style> element. A constructed stylesheet appended to document.adoptedStyleSheets
// applies the same rules with no CSP violation and re-runs on every page load.
const FULLSCREEN_CSS = `
html.desktop-fullscreen body[data-mode="loaded"] > :is(.rail, .deck) { display: none !important; }
html.desktop-fullscreen body[data-mode="loaded"] .screen {
  position: fixed !important; inset: 0 !important; margin: 0 !important;
  padding: 0 !important; border: 0 !important; border-radius: 0 !important;
  min-width: 0 !important; min-height: 0 !important;
  width: 100vw !important; height: 100vh !important; background: #000 !important;
}
`;

// Drag feedback (OPEN-05): a static overlay, no file name and no path. It lives
// in the same constructed stylesheet as fullscreen, so the shipped payload's
// `style-src 'self'` CSP is satisfied without an injected <style> element.
const DRAG_CSS = `
html[data-drag-over] body::after {
  content: "Drop a game file to play";
  position: fixed; inset: 0; z-index: 2147483647;
  display: grid; place-items: center;
  background: rgba(11, 15, 19, 0.72); color: #fff;
  font: 600 20px/1.4 system-ui, sans-serif; pointer-events: none;
}
`;

let lastTitle = null;

function forwardTitle() {
  const title = document.title;
  if (typeof title !== "string" || title.length === 0) return;
  if (title === lastTitle) return;
  lastTitle = title;
  ipcRenderer.send("lf:title", title);
}

function observeTitle() {
  // The preload can run before <title> is parsed; observing the document root
  // (or the document itself) still catches every title mutation.
  const target = document.querySelector("title") || document.documentElement || document;
  if (!target) return;
  const observer = new MutationObserver(forwardTitle);
  observer.observe(target, { childList: true, characterData: true, subtree: true });
  forwardTitle();
}

function installFullscreenStyles() {
  const sheet = new CSSStyleSheet();
  sheet.replaceSync(`${FULLSCREEN_CSS}${DRAG_CSS}`);
  document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
}

function applyFullscreenState(active) {
  document.documentElement.classList.toggle("desktop-fullscreen", Boolean(active));
  window.dispatchEvent(new Event("lf:fullscreen-change"));
}

// The page's own #fullscreen button calls requestFullscreen(); intercept it in
// the capture phase so the native mechanism is the only one. Refocus #screen
// so gameplay keys (Space included) keep reaching the game instead of the
// button the page's control() wrapper would have focused.
function interceptFullscreenClick(event) {
  const button = event.target?.closest?.("#fullscreen, #menu-fullscreen, #home-fullscreen");
  if (!button) return;
  event.preventDefault();
  event.stopImmediatePropagation();
  ipcRenderer.send(FULLSCREEN_TOGGLE_CHANNEL);
  if (button.id === "fullscreen") document.querySelector("#screen")?.focus();
}

// Let the page handle an open menu, dialog or subview before leaving fullscreen.
function forwardEscape(event) {
  if (event.key !== "Escape" || event.defaultPrevented || event.repeat) return;
  if (!document.documentElement.classList.contains("desktop-fullscreen")) return;
  if (document.querySelector("dialog[open], #menu:not([hidden]), #pending:not([hidden]), #shortcuts:not([hidden]), #library-head:not([hidden]), .launcher-screen:not([hidden])")) return;
  ipcRenderer.send(FULLSCREEN_ESCAPE_CHANNEL);
  event.preventDefault();
  event.stopImmediatePropagation();
}

function installFullscreen() {
  installFullscreenStyles();
  ipcRenderer.on(FULLSCREEN_STATE_CHANNEL, (_event, active) => applyFullscreenState(active));
  document.addEventListener("click", interceptFullscreenClick, true);
  document.addEventListener("keydown", forwardEscape, true);
}

// The footer's Licence Notices link must open the shell-owned window without
// navigating the player. Capture the click before the page's own anchor default
// and before main's deny-all navigation guard, and only for the resolved
// notices URL. Never send for any other anchor.
function interceptNoticesClick(event) {
  const anchor = event.target?.closest?.("a");
  if (!anchor) return;
  let url;
  try {
    url = new URL(anchor.href);
  } catch {
    return;
  }
  if (url.origin !== NOTICES_ORIGIN || url.pathname !== NOTICES_PATH) return;
  event.preventDefault();
  event.stopImmediatePropagation();
  ipcRenderer.send(NOTICES_CHANNEL);
}

function installNoticesInterception() {
  document.addEventListener("click", interceptNoticesClick, true);
}

// The page's mode is language independent. Older payloads without a mode
// still report their loaded state through the English status line.
let lastGameLoaded = null;

// The page's loaded states are playing, paused and suspended, and each has its
// own status text. A hidden harness window can legitimately be suspended
// ("Paused while you are away."), so accepting only "Playing" would skip the
// close hold and drop the save flush whenever the away check ran first.
const GAME_LOADED_PREFIXES = [
  "Playing",
  "Paused. Select Resume",
  "Paused while you are away.",
];

function reportGameLoaded() {
  const text = document.querySelector("#status")?.textContent ?? "";
  // The shell's own rejection copy is not a page state: ignore it so the close
  // hold does not flip to no-game during the dwell. The page's next repaint
  // restores the true state.
  if (intakeStatus && text === intakeStatus.text) return;
  const mode = document.body?.dataset.mode;
  const loaded = mode ? mode === "loaded" || document.body.hasAttribute("data-parked")
    : GAME_LOADED_PREFIXES.some(prefix => text.startsWith(prefix));
  if (loaded === lastGameLoaded) return;
  lastGameLoaded = loaded;
  ipcRenderer.send(GAME_LOADED_CHANNEL, { loaded });
}

function observeGameLoaded() {
  const status = document.querySelector("#status");
  if (!status) return;
  const observer = new MutationObserver(reportGameLoaded);
  observer.observe(status, { childList: true, characterData: true, subtree: true });
  if (document.body) observer.observe(document.body, { attributes: true, attributeFilter: ["data-mode", "data-parked"] });
  reportGameLoaded();
}

// OS intake (OPEN-01). The page's ready signal is dataset.player === "ready"
// plus an enabled #file; dataset.worker is set only during a load and deadlocks
// at boot. The shell announces readiness once, then injects the accepted file
// through the page's own #file change handler so the page's load path (and its
// headerless .bin region prompt) runs unchanged. Only the basename and bytes
// arrive here; no path is ever rendered.
let openReadySent = false;
// A payload that arrives while the page is not ready (a reload race: main still
// believed the old page was ready) is held here and retried once the page
// reports ready, so a reload never silently drops a file.
let pendingInject = null;

function deliverGame(payload) {
  injectFile(payload).then(result => {
    if (result.ok) {
      pendingInject = null;
      return;
    }
    if (result.ack === "not-ready") pendingInject = payload;
  }).catch(() => {
    pendingInject = null;
  });
}

function isPlayerReady() {
  const input = document.querySelector("#file");
  return document.documentElement?.dataset?.player === "ready" &&
    Boolean(input) && !input.disabled;
}

function announceReady() {
  const send = () => {
    if (!isPlayerReady()) return;
    // Retry a payload that arrived before this page was ready.
    if (pendingInject) {
      const payload = pendingInject;
      pendingInject = null;
      deliverGame(payload);
    }
    if (openReadySent) return;
    openReadySent = true;
    ipcRenderer.send(OPEN_READY_CHANNEL);
    // The page's recents listener is installed by the time it reports ready, so
    // this first request cannot arrive before the page can render the answer.
    ipcRenderer.send(RECENTS_REQUEST_CHANNEL);
  };
  const root = document.documentElement;
  if (root) {
    new MutationObserver(send).observe(root, { attributes: true, attributeFilter: ["data-player"] });
  }
  const input = document.querySelector("#file");
  if (input) {
    new MutationObserver(send).observe(input, { attributes: true, attributeFilter: ["disabled"] });
  }
  send();
}

// Rejection copy (OPEN-06). A reason enum only: the copy never names a file,
// a folder or a path. "timeout" is the local no-ack branch, not an intake
// reason; main never sends it.
const INTAKE_COPY = Object.freeze({
  unsupported: "That file type is not a game file. Choose a .nes, .a78, .bin, .gb, .gbc, .sms, .gg, .md, .gen, .pce, .ws, .wsc, .ngc, .ngp or .gnmv file.",
  "not-file": "That is not a game file. Choose a file, not a folder or device.",
  "too-large": "That game file is too large to open (over 64 MiB).",
  empty: "That game file is empty.",
  unreadable: "That game file could not be read.",
  timeout: "The game did not respond to that file. Try opening it again.",
});
const INTAKE_STATUS_REASONS = new Set([
  "unsupported", "not-file", "too-large", "empty", "unreadable",
]);
const INTAKE_ACK_MS = 300;
const INTAKE_DWELL_MS = 2500;

// The page repaints #status on every state emit (~76 ms during play), so a
// single write would vanish. While the shell copy is displayed, re-assert it
// only when the page rewrites its previous text; stop when the page moves to a
// different state or the dwell expires. The first write is announced; later
// re-asserts set aria-live off so they are silent. reportGameLoaded ignores the
// shell's own text so the Phase 27 close hold does not flip to no-game.
let intakeStatus = null;
let stopIntakeStatus = null;
let intakeStatusSeq = 0;

function showIntakeStatus(reason) {
  const status = document.querySelector("#status");
  const copy = INTAKE_COPY[reason];
  if (!status || !copy) return;
  if (typeof stopIntakeStatus === "function") stopIntakeStatus();

  // A token identifies this status instance. A stale timer from a previous
  // rejection must not clear a newer one, so stop() checks the token before it
  // acts and cancels its own timer.
  const token = ++intakeStatusSeq;
  const previous = {
    text: status.textContent,
    role: status.getAttribute("role"),
    live: status.getAttribute("aria-live"),
    error: status.classList.contains("error"),
  };
  intakeStatus = { text: copy, previous, until: performance.now() + INTAKE_DWELL_MS, token };
  const write = () => {
    status.textContent = copy;
    status.setAttribute("role", "alert");
    status.classList.add("error");
  };
  write();
  status.setAttribute("aria-live", "off");

  const observer = new MutationObserver(() => {
    if (!intakeStatus || intakeStatus.token !== token) {
      observer.disconnect();
      return;
    }
    if (performance.now() > intakeStatus.until) {
      stop();
      return;
    }
    if (status.textContent !== intakeStatus.text && status.textContent !== previous.text) {
      stop();
      return;
    }
    if (status.textContent !== intakeStatus.text) write();
  });

  let timer = null;
  const stop = () => {
    if (!intakeStatus || intakeStatus.token !== token) return;
    if (timer) clearTimeout(timer);
    const { text, previous: prior } = intakeStatus;
    intakeStatus = null;
    stopIntakeStatus = null;
    observer.disconnect();
    // The page does not touch aria-live, so restore it even when the page has
    // already moved to a new state (Loading/Playing/error).
    if (prior.live === null) status.removeAttribute("aria-live");
    else status.setAttribute("aria-live", prior.live);
    if (status.textContent === text) {
      status.textContent = prior.text;
      if (prior.role === null) status.removeAttribute("role");
      else status.setAttribute("role", prior.role);
      status.classList.toggle("error", prior.error);
    }
  };

  stopIntakeStatus = stop;
  observer.observe(status, { childList: true, characterData: true, subtree: true });
  timer = setTimeout(stop, INTAKE_DWELL_MS);
}

async function injectFile({ name, bytes }) {
  const input = document.querySelector("#file");
  if (!input || input.disabled || !isPlayerReady()) return { ok: false, ack: "not-ready" };
  const status = document.querySelector("#status");
  const pending = document.querySelector("#pending");
  const before = {
    status: status ? status.textContent : "",
    pendingHidden: pending ? pending.hidden : true,
  };
  const started = performance.now();
  const file = new File([bytes], name, { type: "application/octet-stream" });
  const transfer = new DataTransfer();
  transfer.items.add(file);
  input.files = transfer.files;
  input.dispatchEvent(new Event("change", { bubbles: true }));

  // Accept the first observable signal: the page's status changed, the .bin
  // region prompt appeared, or the page cleared #file.files on its own. A
  // signal that arrives slightly later is still accepted within ~300 ms.
  const signal = () => {
    if ((status ? status.textContent : "") !== before.status) return "status";
    if ((pending ? pending.hidden : true) !== before.pendingHidden) return "pending";
    if ((input.files ? input.files.length : 0) === 0) return "cleared";
    return null;
  };
  let ack = signal();
  if (!ack) {
    ack = await new Promise(resolve => {
      let settled = false;
      let timer = null;
      const observers = [];
      const finish = value => {
        if (settled) return;
        settled = true;
        if (timer) clearTimeout(timer);
        for (const observer of observers) observer.disconnect();
        resolve(value);
      };
      if (status) {
        const observer = new MutationObserver(() => {
          const value = signal();
          if (value) finish(value);
        });
        observer.observe(status, { childList: true, characterData: true, subtree: true });
        observers.push(observer);
      }
      if (pending) {
        const observer = new MutationObserver(() => {
          const value = signal();
          if (value) finish(value);
        });
        observer.observe(pending, { attributes: true, attributeFilter: ["hidden"] });
        observers.push(observer);
      }
      timer = setTimeout(() => finish(null), INTAKE_ACK_MS);
    });
  }
  if (!ack) {
    showIntakeStatus("timeout");
    return {
      ok: false,
      ack: "timeout",
      ms: Math.round((performance.now() - started) * 10) / 10,
    };
  }
  return { ok: true, ack, ms: Math.round((performance.now() - started) * 10) / 10 };
}

// A sandboxed preload can require only "electron", so it cannot import the
// main-process intake. These values are duplicated deliberately and pinned
// equal to electron/intake.cjs by the unit table: the 64 MiB bound, the
// extension allow-list and the predicate's dotfile handling. The extension is
// checked before arrayBuffer, so an unsupported drop is refused without reading.
const MAX_BYTES = 64 * 1024 * 1024;
const SUPPORTED_EXTENSIONS = Object.freeze([".nes", ".a78", ".bin", ".gb", ".gbc", ".sms", ".gg", ".md", ".gen", ".pce", ".ws", ".wsc", ".ngc", ".ngp", ".gnmv"]);

// Match intake.cjs's isSupportedName, which uses path.extname: a single leading
// dot with no other dot (".nes") has no extension and is unsupported, while
// "..nes" resolves to ".nes" and is supported.
function isSupportedName(name) {
  if (typeof name !== "string" || name.length === 0) return false;
  const dot = name.lastIndexOf(".");
  if (dot <= 0) return false;
  return SUPPORTED_EXTENSIONS.includes(name.slice(dot).toLowerCase());
}

// The drop classification in the intake's order: extension first, then size.
// Chromium reports a dropped directory as a zero-size entry, which the intake
// rejects as not-file; an empty regular file is indistinguishable here, so it
// takes the same copy. Returns a reason, or null when the drop is accepted.
function classifyDrop(name, size) {
  if (!isSupportedName(name)) return "unsupported";
  if (size === 0) return "not-file";
  if (size > MAX_BYTES) return "too-large";
  return null;
}

function hasFiles(event) {
  const types = Array.from(event.dataTransfer?.types ?? []);
  return types.includes("Files") || (event.dataTransfer?.files?.length ?? 0) > 0;
}

function setDragOver(active) {
  if (!document.documentElement) return;
  if (active) document.documentElement.dataset.dragOver = "";
  else delete document.documentElement.dataset.dragOver;
}

function handleDragEnter(event) {
  if (!hasFiles(event)) return;
  event.preventDefault();
  setDragOver(true);
}

function handleDragOver(event) {
  if (!hasFiles(event)) return;
  event.preventDefault();
  event.stopPropagation();
  setDragOver(true);
}

function handleDragLeave(event) {
  if (!hasFiles(event)) return;
  setDragOver(false);
}

function handleDrop(event) {
  if (!hasFiles(event)) return;
  event.preventDefault();
  event.stopPropagation();
  setDragOver(false);
  const file = event.dataTransfer?.files?.[0] ?? null;
  if (!file) return;
  const reason = classifyDrop(file.name, file.size);
  if (reason) {
    showIntakeStatus(reason);
    return;
  }
  file.arrayBuffer()
    .then(buffer => injectFile({ name: file.name, bytes: new Uint8Array(buffer) }))
    .catch(() => showIntakeStatus("unreadable"));
}

function handleDragEnd(event) {
  if (!hasFiles(event)) return;
  setDragOver(false);
}

// Capture-phase listeners on document: they run before any page handler, and
// the will-navigate guard stays as the backstop. Every accepted drop reuses the
// same readiness-gated injectFile as the dialog and OS channels.
function installDragDrop() {
  document.addEventListener("dragenter", handleDragEnter, true);
  document.addEventListener("dragover", handleDragOver, true);
  document.addEventListener("dragleave", handleDragLeave, true);
  document.addEventListener("drop", handleDrop, true);
  document.addEventListener("dragend", handleDragEnd, true);
}

// Recents cross as names only: the shell keeps the path. An entry is kept only
// when its id and name are strings and its system is one of the two; any path
// field is dropped, never forwarded. The page requests the list and opens by
// id, so a path never enters the renderer.
const RECENTS_SYSTEMS = Object.freeze(["a78", "nes", "gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc", "ngpc", "neogeo"]);
const RECENTS_MAX = 50;
const RECENTS_STATUS_REASONS = new Set(["missing", "changed"]);

function sanitizeRecents(list) {
  if (!Array.isArray(list)) return [];
  const out = [];
  for (const entry of list) {
    if (!entry || typeof entry !== "object") continue;
    if (typeof entry.id !== "string" || entry.id.length === 0) continue;
    if (typeof entry.name !== "string" || entry.name.length === 0) continue;
    if (!RECENTS_SYSTEMS.includes(entry.system)) continue;
    const recent = { id: entry.id, name: entry.name, system: entry.system };
    if (typeof entry.contentSha256 === "string" && /^[0-9a-f]{64}$/.test(entry.contentSha256)) {
      recent.contentSha256 = entry.contentSha256;
    }
    out.push(recent);
    if (out.length >= RECENTS_MAX) break;
  }
  return out;
}

function recentId(payload) {
  const id = payload && typeof payload === "object" ? payload.id : null;
  return typeof id === "string" && id.length > 0 && id.length <= 64 ? id : null;
}

function dispatchRecents(list) {
  window.dispatchEvent(new CustomEvent("lf:recents", { detail: sanitizeRecents(list) }));
}

function installRecents() {
  // The page learns a path owner exists from this marker; it still works
  // without it because a shell entry carries an id and a browser entry does not.
  try {
    if (document.documentElement) document.documentElement.dataset.shell = "desktop";
  } catch {
    // The marker is a convenience.
  }
  ipcRenderer.on(RECENTS_STATE_CHANNEL, (_event, list) => dispatchRecents(list));
  contextBridge.exposeInMainWorld("lfSyncMetadata", id => {
    if (!recentId({ id })) return Promise.resolve(false);
    return ipcRenderer.invoke("lf:sync-metadata", id);
  });
  ipcRenderer.on("lf:recent-metadata", (_event, item) => {
    const id = recentId(item);
    if (!id || !/^[a-f0-9]{64}$/.test(item.contentSha256)) return;
    const detail = { id, contentSha256: item.contentSha256 };
    if (item.personal === true) detail.personal = true;
    if (item.video instanceof Uint8Array && item.video.byteLength <= 24 * 1024 * 1024) {
      detail.video = item.video;
    }
    for (const field of ["artwork", "titleArt", "screenshot"]) {
      const image = item[field];
      if (typeof image === "string" && image.length <= 512 * 1024
          && /^data:image\/(?:png|jpeg);base64,/.test(image)) detail[field] = image;
    }
    if (typeof item.description === "string" && (item.source === undefined || item.source === "screenscraper")) {
      detail.description = item.description.slice(0, 500);
      detail.source = item.source;
    }
    window.dispatchEvent(new CustomEvent("lf:recent-metadata", { detail }));
  });
  ipcRenderer.on(RECENTS_STATUS_CHANNEL, (_event, payload) => {
    const reason = payload && RECENTS_STATUS_REASONS.has(payload.reason) ? payload.reason : null;
    if (!reason) return;
    window.dispatchEvent(new CustomEvent("lf:recents-status", { detail: { reason } }));
  });
  window.addEventListener("lf:recents-request", () => {
    ipcRenderer.send(RECENTS_REQUEST_CHANNEL);
  });
  window.addEventListener("lf:open-recent", event => {
    const id = recentId(event.detail);
    if (id) ipcRenderer.send(OPEN_RECENT_CHANNEL, { id });
  });
  // Host contract. Main sends one command; the page answers with one lf:event.
  // Only the fixed shapes cross: a version, an id, a command name, an optional
  // idempotency key, and the small result fields the menu needs.
  ipcRenderer.on(COMMAND_CHANNEL, (_event, payload) => {
    const command = sanitizeCommand(payload);
    if (command) window.dispatchEvent(new CustomEvent("lf:command", { detail: command }));
  });
  window.addEventListener("lf:event", event => {
    const sanitized = sanitizeHostEvent(event.detail);
    if (sanitized) ipcRenderer.send(EVENT_CHANNEL, sanitized);
  });
}

// Home bridge (Phase 44). The shell owns every path. The page gets roots,
// listings and open statuses built from display names, opaque ids and enums
// only, and this is the one object the preload exposes. It has exactly five
// operations: roots, list, addFolder, removeRoot and open. Every result is
// rebuilt field by field, so a path field can never be forwarded.
const HOME_KINDS = Object.freeze(["folder", "file"]);
const HOME_SYSTEMS = Object.freeze(["nes", "a78", "gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc", "ngpc", "neogeo"]);
const HOME_REASONS = Object.freeze([
  "missing",
  "changed",
  "unsupported",
  "unreadable",
  "not-folder",
  "duplicate",
  "empty",
  "too-large",
  "limit",
]);
const HOME_MAX_ROOTS = 50;
const HOME_MAX_ENTRIES = 500;
const HOME_MAX_BREADCRUMB = 64;
const HOME_NAME_MAX = 80;
const HOME_ID_PATTERN = /^[a-f0-9]{16}$/;

function homeId(value) {
  return typeof value === "string" && HOME_ID_PATTERN.test(value) ? value : null;
}

function homeName(value) {
  if (typeof value !== "string") return null;
  const name = value.replace(/[\u0000-\u001f\u007f]/g, "").trim().slice(0, HOME_NAME_MAX);
  return name.length > 0 ? name : null;
}

function sanitizeHomeRoot(value) {
  const id = homeId(value?.id);
  const name = homeName(value?.name);
  return id && name ? { id, name } : null;
}

function sanitizeHomeRoots(payload) {
  const list = Array.isArray(payload) ? payload : Array.isArray(payload?.roots) ? payload.roots : [];
  const roots = [];
  const seen = new Set();
  for (const item of list) {
    const root = sanitizeHomeRoot(item);
    if (!root || seen.has(root.id)) continue;
    seen.add(root.id);
    roots.push(root);
    if (roots.length >= HOME_MAX_ROOTS) break;
  }
  return { roots };
}

// The roots-returning mutations keep their outcome, but only an enum reason and
// a rebuilt roots list; no other field from main survives.
function sanitizeHomeRootsResult(payload) {
  const { roots } = sanitizeHomeRoots(payload);
  return {
    ok: payload?.ok !== false,
    reason: HOME_REASONS.includes(payload?.reason) ? payload.reason : null,
    added: payload?.added === true,
    roots,
  };
}

function sanitizeHomeEntry(value) {
  if (!value || typeof value !== "object") return null;
  const id = homeId(value.id);
  const name = homeName(value.name);
  const kind = HOME_KINDS.includes(value.kind) ? value.kind : null;
  if (!id || !name || !kind) return null;
  return {
    id,
    name,
    kind,
    system: HOME_SYSTEMS.includes(value.system) ? value.system : null,
    supported: value.supported === true,
    reason: HOME_REASONS.includes(value.reason) ? value.reason : null,
  };
}

function sanitizeHomeBreadcrumb(value) {
  if (!Array.isArray(value)) return [];
  const trail = [];
  for (const item of value) {
    const crumb = sanitizeHomeRoot(item);
    if (!crumb) continue;
    trail.push(crumb);
    if (trail.length >= HOME_MAX_BREADCRUMB) break;
  }
  return trail;
}

function sanitizeHomeListing(payload) {
  if (!payload || typeof payload !== "object" || payload.ok !== true) {
    return {
      ok: false,
      reason: HOME_REASONS.includes(payload?.reason) ? payload.reason : "missing",
    };
  }
  const root = sanitizeHomeRoot(payload.root);
  if (!root) return { ok: false, reason: "missing" };
  const entries = [];
  if (Array.isArray(payload.entries)) {
    for (const item of payload.entries) {
      const entry = sanitizeHomeEntry(item);
      if (!entry) continue;
      entries.push(entry);
      if (entries.length >= HOME_MAX_ENTRIES) break;
    }
  }
  return {
    ok: true,
    root,
    breadcrumb: sanitizeHomeBreadcrumb(payload.breadcrumb),
    entries,
    truncated: payload.truncated === true,
  };
}

function sanitizeHomeStatus(payload) {
  if (payload?.ok === true) return { ok: true, reason: null };
  return {
    ok: false,
    reason: HOME_REASONS.includes(payload?.reason) ? payload.reason : "missing",
  };
}

// ipcRenderer.invoke rejects when main has no handler (the smoke and gate
// windows do not install one). Every operation degrades to its empty answer
// instead of leaving an unhandled rejection in the page.
function invokeHome(channel, payload) {
  try {
    return Promise.resolve(ipcRenderer.invoke(channel, payload));
  } catch {
    return Promise.reject(new Error("home is unavailable"));
  }
}

function installHome() {
  if (!contextBridge || typeof contextBridge.exposeInMainWorld !== "function") return;
  const emptyRoots = () => ({ roots: [] });
  const emptyListing = () => ({ ok: false, reason: "missing" });
  const emptyStatus = () => ({ ok: false, reason: "missing" });
  const emptyRootsResult = () => ({ ok: false, reason: "missing", added: false, roots: [] });

  const roots = () => invokeHome(HOME_REQUEST_CHANNEL).then(sanitizeHomeRoots, emptyRoots);

  const list = (rootId, folderId = null) => {
    const id = homeId(rootId);
    const hasFolder = folderId !== null && folderId !== undefined;
    const folder = hasFolder ? homeId(folderId) : null;
    if (!id || (hasFolder && !folder)) return Promise.resolve(emptyListing());
    return invokeHome(HOME_LIST_CHANNEL, { rootId: id, folderId: folder })
      .then(sanitizeHomeListing, emptyListing);
  };

  const browse = async (id = null, add = false) => {
    if (id !== null && !homeId(id)) return emptyStatus();
    const response = await invokeHome("lf:home-browse", { id, add: add === true });
    if (add) return sanitizeHomeRootsResult(response);
    const folder = sanitizeHomeRoot(response);
    if (!folder || response.ok !== true || !Array.isArray(response.entries)) return emptyStatus();
    return {
      ...folder, ok: true, parent: homeId(response.parent),
      entries: response.entries.slice(0, 500).map(sanitizeHomeRoot).filter(Boolean),
    };
  };

  const addFolder = () => invokeHome(HOME_ADD_FOLDER_CHANNEL)
    .then(sanitizeHomeRootsResult, emptyRootsResult);

  const removeRoot = id => {
    const target = homeId(id);
    if (!target) return Promise.resolve(emptyRootsResult());
    return invokeHome(HOME_REMOVE_ROOT_CHANNEL, { id: target })
      .then(sanitizeHomeRootsResult, emptyRootsResult);
  };

  const open = id => {
    const target = homeId(id);
    if (!target) return Promise.resolve(emptyStatus());
    return invokeHome(HOME_OPEN_CHANNEL, { id: target }).then(sanitizeHomeStatus, emptyStatus);
  };

  const artwork = async (id, details = false) => {
    if (!homeId(id)) return null;
    const fields = await ipcRenderer.invoke("lf:discovery-art", id, details === true);
    const images = {};
    for (const key of ["artwork", "titleArt", "screenshot"]) {
      const image = fields?.[key];
      if (typeof image === "string" && image.length <= 512 * 1024 &&
          /^data:image\/(?:png|jpeg);base64,/.test(image)) images[key] = image;
    }
    if (details && typeof fields?.description === "string" &&
        (fields.source === undefined || fields.source === "screenscraper")) {
      images.description = fields.description.slice(0, 500);
      images.source = fields.source;
    }
    return images;
  };
  contextBridge.exposeInMainWorld("lfPreview", id => ipcRenderer.invoke("lf:preview-game", String(id)));
  contextBridge.exposeInMainWorld("lfPreviewPlayed", id => ipcRenderer.invoke("lf:preview-played", String(id)));
  contextBridge.exposeInMainWorld("lfHome", Object.freeze({
    roots, list, addFolder, removeRoot, open, browse, artwork,
  }));
}

function installOpenIntake() {
  ipcRenderer.on(OPEN_GAME_CHANNEL, (_event, payload) => {
    if (!payload || typeof payload.name !== "string" || !payload.bytes) return;
    deliverGame({ name: payload.name, bytes: payload.bytes });
  });
  ipcRenderer.on(OPEN_STATUS_CHANNEL, (_event, payload) => {
    if (!payload || !INTAKE_STATUS_REASONS.has(payload.reason)) return;
    showIntakeStatus(payload.reason);
  });
  announceReady();
}

// Older payloads expose mute through the playback button alone.
function preferenceControls() {
  const mute = document.querySelector("#start-muted") ?? document.querySelector("#mute");
  return { mute, sharp: document.querySelector("#sharp") };
}

function isMuted() {
  const { mute } = preferenceControls();
  return mute?.id === "start-muted"
    ? mute.getAttribute("aria-checked") === "true"
    : mute?.textContent.trim() === "Unmute";
}

function isSharp() {
  return preferenceControls().sharp?.getAttribute("aria-pressed") === "true";
}

function controlsEnabled() {
  const { mute, sharp } = preferenceControls();
  return Boolean(mute && sharp && !mute.disabled && !sharp.disabled);
}

let lastMuted = null;
let lastSharp = null;
let pendingPreferences = null;
let preferencesApplied = false;

// The page repaints #mute on every state emit, including while it boots. Those
// repaints are not user actions: until the stored value has been applied, a
// report would clobber a non-default stored preference with the page default.
// Suppress reports until applied, then send the first report of the resolved
// state; later transitions report normally.
function reportPreferences(force = false) {
  if (!preferencesApplied && !force) return;
  const muted = isMuted();
  const sharp = isSharp();
  if (!force && muted === lastMuted && sharp === lastSharp) return;
  lastMuted = muted;
  lastSharp = sharp;
  ipcRenderer.send(PREFS_CHANGE_CHANNEL, { muted, sharp });
}

function applyPreferences() {
  if (!pendingPreferences || preferencesApplied || !controlsEnabled()) return;
  preferencesApplied = true;
  const { mute, sharp } = preferenceControls();
  // Import the old desktop preference once. Never toggle live audio on load.
  if (mute.id === "start-muted") {
    if (pendingPreferences.muted && !localStorage.getItem("lf:game-audio")) {
      mute.setAttribute("aria-checked", "true");
    }
  } else if (pendingPreferences.muted !== isMuted()) mute.click();
  if (pendingPreferences.sharp !== isSharp()) sharp.click();
  // The page now reflects the resolved state; report it once.
  reportPreferences(true);
}

function installPreferences() {
  const { mute, sharp } = preferenceControls();
  if (!mute || !sharp) return;
  // MutationObserver passes (mutations, observer); wrap so `force` stays false.
  new MutationObserver(() => reportPreferences()).observe(mute, {
    childList: true, characterData: true, subtree: true,
    attributes: true, attributeFilter: ["aria-checked"],
  });
  new MutationObserver(() => reportPreferences()).observe(sharp, {
    attributes: true, attributeFilter: ["aria-pressed"],
  });
  new MutationObserver(() => applyPreferences()).observe(mute, {
    attributes: true, attributeFilter: ["disabled"],
  });
  new MutationObserver(() => applyPreferences()).observe(sharp, {
    attributes: true, attributeFilter: ["disabled"],
  });
  applyPreferences();
}

ipcRenderer.on(PREFS_STATE_CHANNEL, (_event, prefs) => {
  pendingPreferences = prefs;
  preferencesApplied = false;
  applyPreferences();
});

function installShell() {
  installFullscreen();
  installNoticesInterception();
  observeGameLoaded();
  installPreferences();
  installRecents();
  installOpenIntake();
  installDragDrop();
}

if (document.readyState === "loading") {
  document.addEventListener("DOMContentLoaded", installShell, { once: true });
} else {
  installShell();
}

// One capability report consumed only by the gate (production registers no
// handler for this channel). It records the sandboxed preload's real globals.
// The gate passes GATE_CAPS_ARG via webPreferences.additionalArguments, which
// Electron appends to process.argv in the renderer; production passes nothing,
// so the shipped preload sends nothing on a normal page load.
const GATE_CAPS_ARG = "--lf-gate-caps";
if (Array.isArray(process.argv) && process.argv.includes(GATE_CAPS_ARG)) {
  ipcRenderer.send("lf:preload-caps", {
    sandboxed: Boolean(process.sandboxed),
    contextIsolated: Boolean(process.contextIsolated),
    buffer: typeof Buffer,
    setImmediate: typeof setImmediate,
  });
}

// The bridge is exposed at preload evaluation, before any page script runs, so
// a home surface can call it on its first line.
installHome();

observeTitle();
