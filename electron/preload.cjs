// SPDX-License-Identifier: Apache-2.0
"use strict";

// Sandboxed preload. It exposes nothing to the page (no contextBridge) and
// originates every IPC message itself. A sandboxed preload may require only
// "electron"; process here is the limited sandboxed process object.

const { ipcRenderer } = require("electron");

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
html.desktop-fullscreen body > *:not(.screen) { display: none !important; }
html.desktop-fullscreen, html.desktop-fullscreen body { overflow: hidden !important; background: #000 !important; }
html.desktop-fullscreen .screen {
  position: fixed !important; inset: 0 !important; margin: 0 !important;
  padding: 0 !important; border: 0 !important; border-radius: 0 !important;
  min-width: 0 !important; min-height: 0 !important;
  width: 100vw !important; height: 100vh !important; background: #000 !important;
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
  sheet.replaceSync(FULLSCREEN_CSS);
  document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];
}

function applyFullscreenState(active) {
  document.documentElement.classList.toggle("desktop-fullscreen", Boolean(active));
}

// The page's own #fullscreen button calls requestFullscreen(); intercept it in
// the capture phase so the native mechanism is the only one. Refocus #screen
// so gameplay keys (Space included) keep reaching the game instead of the
// button the page's control() wrapper would have focused.
function interceptFullscreenClick(event) {
  const button = event.target?.closest?.("#fullscreen");
  if (!button) return;
  event.preventDefault();
  event.stopImmediatePropagation();
  ipcRenderer.send(FULLSCREEN_TOGGLE_CHANNEL);
  document.querySelector("#screen")?.focus();
}

// Esc exits native fullscreen. Do not preventDefault or stopPropagation: the
// page also uses Escape to cancel its own pending prompts.
function forwardEscape(event) {
  if (event.key !== "Escape") return;
  ipcRenderer.send(FULLSCREEN_ESCAPE_CHANNEL);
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

// The page reports a loaded game only through #status. Send the boolean once on
// install and again only when it changes: the page repaints the status on every
// state emit, so dedupe to the transition.
let lastGameLoaded = null;

function reportGameLoaded() {
  const text = document.querySelector("#status")?.textContent ?? "";
  const loaded = text.startsWith("Playing");
  if (loaded === lastGameLoaded) return;
  lastGameLoaded = loaded;
  ipcRenderer.send(GAME_LOADED_CHANNEL, { loaded });
}

function observeGameLoaded() {
  const status = document.querySelector("#status");
  if (!status) return;
  const observer = new MutationObserver(reportGameLoaded);
  observer.observe(status, { childList: true, characterData: true, subtree: true });
  reportGameLoaded();
}

// OS intake (OPEN-01). The page's ready signal is dataset.player === "ready"
// plus an enabled #file; dataset.worker is set only during a load and deadlocks
// at boot. The shell announces readiness once, then injects the accepted file
// through the page's own #file change handler so the page's load path (and its
// headerless .bin region prompt) runs unchanged. Only the basename and bytes
// arrive here; no path is ever rendered.
let openReadySent = false;

function isPlayerReady() {
  const input = document.querySelector("#file");
  return document.documentElement?.dataset?.player === "ready" &&
    Boolean(input) && !input.disabled;
}

function announceReady() {
  const send = () => {
    if (openReadySent || !isPlayerReady()) return;
    openReadySent = true;
    ipcRenderer.send(OPEN_READY_CHANNEL);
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

function injectFile({ name, bytes }) {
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
  const after = {
    status: status ? status.textContent : "",
    pendingHidden: pending ? pending.hidden : true,
    files: input.files ? input.files.length : 0,
  };
  // Accept the first observable signal: the page's status changed, the .bin
  // region prompt appeared, or the page cleared #file.files on its own.
  const ack = after.status !== before.status ? "status"
    : after.pendingHidden !== before.pendingHidden ? "pending"
    : after.files === 0 ? "cleared" : "none";
  return { ok: ack !== "none", ack, ms: Math.round((performance.now() - started) * 10) / 10 };
}

function installOpenIntake() {
  ipcRenderer.on(OPEN_GAME_CHANNEL, (_event, payload) => {
    if (!payload || typeof payload.name !== "string" || !payload.bytes) return;
    injectFile({ name: payload.name, bytes: payload.bytes });
  });
  announceReady();
}

// Display preferences (WIN-10). The shipped 0.6.1 markup exposes mute only
// through its label (#mute has no aria-pressed) and sharp through aria-pressed.
// Observe both, send only the boolean transition (the page repaints the label on
// every state emit), and apply stored values with one synthetic click each only
// after both controls are enabled and only when a value differs.
function preferenceControls() {
  return { mute: document.querySelector("#mute"), sharp: document.querySelector("#sharp") };
}

function isMuted() {
  return preferenceControls().mute?.textContent.trim() === "Unmute";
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
  if (pendingPreferences.muted !== isMuted()) mute.click();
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
  installOpenIntake();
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

observeTitle();
