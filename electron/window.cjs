// SPDX-License-Identifier: Apache-2.0
"use strict";

// Production window: one sandboxed, context-isolated BrowserWindow with
// navigation, window-open and permission guards, remembered bounds and a
// mirrored title. The gate composes these same functions against the real
// payload; nothing here is gate-only.

const path = require("node:path");
const {
  app,
  BrowserWindow,
  ipcMain,
  screen,
  shell,
} = require("electron");
const {
  STATE_FILE_NAME,
  DEFAULT_SIZE,
  MIN_SIZE,
  restoreBounds,
  readWindowState,
  writeWindowState,
} = require("./window-state.cjs");
const { APP_ORIGIN_PREFIX } = require("./protocol.cjs");

const BACKGROUND_COLOR = "#0b0f13";
const TITLE_CHANNEL = "lf:title";
const MAX_TITLE_LENGTH = 200;
const BOUNDS_DEBOUNCE_MS = 500;

// Only fullscreen is granted. Every other request (notifications, media,
// clipboard, geolocation, ...) is denied by both the request and check paths.
const PERMISSION_ALLOWLIST = new Set(["fullscreen"]);

function permissionAllowed(name) {
  return PERMISSION_ALLOWLIST.has(name);
}

function isAppUrl(value) {
  return typeof value === "string" && value.startsWith(APP_ORIGIN_PREFIX);
}

// Parse before handing anything to the OS browser: an unparsable string, a
// non-http(s) scheme, or a URL carrying credentials is refused.
function isExternalHttp(value) {
  if (typeof value !== "string") return false;
  try {
    const url = new URL(value);
    return (url.protocol === "https:" || url.protocol === "http:") &&
      url.username === "" && url.password === "";
  } catch {
    return false;
  }
}

/**
 * Shared IPC gate for shell channels: a message is accepted only when it comes
 * from this window's webContents, from its main frame, at an app://libfuturo/
 * URL. fullscreen.cjs keeps its own local predicate; the notices, preferences
 * and game-loaded channels use this one.
 */
function isAuthorizedEvent(event, win) {
  return Boolean(
    event &&
    win &&
    event.sender === win.webContents &&
    event.senderFrame === win.webContents.mainFrame &&
    isAppUrl(event.senderFrame?.url),
  );
}

function installPermissionGuards(ses) {
  ses.setPermissionRequestHandler((_webContents, permission, callback) => {
    callback(PERMISSION_ALLOWLIST.has(permission));
  });
  ses.setPermissionCheckHandler((_webContents, permission) => PERMISSION_ALLOWLIST.has(permission));
  ses.setDevicePermissionHandler(() => false);
  ses.setDisplayMediaRequestHandler((_request, callback) => callback(null));
}

function installGuards(win, { openExternal }) {
  // shell.openExternal returns a promise. A rejected handoff (no handler for
  // the scheme, OS refusal) must not become an unhandled rejection in the main
  // process, and a synchronous throw must not escape the guard.
  const handOff = url => {
    if (!isExternalHttp(url)) return;
    try {
      const result = openExternal(url);
      if (result && typeof result.catch === "function") result.catch(() => {});
    } catch {
      // Best effort: the OS browser is a convenience, not a guarantee.
    }
  };
  win.webContents.setWindowOpenHandler(({ url }) => {
    handOff(url);
    return { action: "deny" };
  });
  // will-navigate covers user/page-initiated main-frame navigation; redirects
  // do not emit it, and subframe navigation does not either, so the same
  // origin policy is registered for all three. will-frame-navigate also fires
  // for the main frame, but that case is left to will-navigate/will-redirect:
  // preventing it there would cancel the navigation before will-navigate can
  // observe and hand it off.
  const guardNavigation = (event, legacyUrl) => {
    const url = event?.url ?? legacyUrl;
    if (isAppUrl(url)) return;
    if (event && typeof event.preventDefault === "function") event.preventDefault();
    handOff(url);
  };
  const guardFrameNavigation = (event, legacyUrl) => {
    if (event?.isMainFrame) return;
    guardNavigation(event, legacyUrl);
  };
  win.webContents.on("will-navigate", guardNavigation);
  win.webContents.on("will-redirect", guardNavigation);
  win.webContents.on("will-frame-navigate", guardFrameNavigation);
}

/**
 * Mirror the page-owned title into the OS window title. The handler accepts a
 * title only from this window's webContents at an app://libfuturo/ frame, and
 * only a non-empty string of at most 200 characters. Returns a disposer that
 * removes exactly this listener.
 */
function installTitleHandler(win, { onTitle = null, ipc = ipcMain } = {}) {
  const handler = (event, title) => {
    if (win.isDestroyed()) return;
    if (!event || event.sender !== win.webContents) return;
    // Match isAuthorizedEvent: require the main frame by identity, so a
    // subframe holding an app-origin ipcRenderer cannot spoof the title.
    if (event.senderFrame !== win.webContents.mainFrame) return;
    if (!isAppUrl(event.senderFrame?.url)) return;
    if (typeof title !== "string" || title.length === 0 || title.length > MAX_TITLE_LENGTH) return;
    win.setTitle(title);
    if (typeof onTitle === "function") onTitle(title);
  };
  ipc.on(TITLE_CHANNEL, handler);
  return () => ipc.removeListener(TITLE_CHANNEL, handler);
}

/**
 * Persist normal bounds debounced on resize/move and once on close. Never saves
 * while fullscreen (getNormalBounds already returns the pre-fullscreen rect, but
 * skipping the write keeps a quit-from-fullscreen from racing the transition).
 */
function attachWindowState(win, stateFile) {
  let timer = null;
  const save = () => {
    if (win.isDestroyed() || win.isFullScreen()) return;
    try {
      writeWindowState(stateFile, win.getNormalBounds());
    } catch {
      // Bounds persistence is best effort; a full disk must not crash the window.
    }
  };
  const schedule = () => {
    if (timer) clearTimeout(timer);
    timer = setTimeout(save, BOUNDS_DEBOUNCE_MS);
  };
  const onClose = () => {
    if (timer) {
      clearTimeout(timer);
      timer = null;
    }
    save();
  };
  win.on("resize", schedule);
  win.on("move", schedule);
  win.on("close", onClose);
  return () => {
    if (timer) {
      clearTimeout(timer);
      timer = null;
    }
    win.removeListener("resize", schedule);
    win.removeListener("move", schedule);
    win.removeListener("close", onClose);
  };
}

function reloadPlayer(win) {
  win.webContents.reloadIgnoringCache();
}

/**
 * Build the production window. The caller owns loadURL (so the gate can observe
 * pre-load state) and destroy (so the gate can sequence windows); dispose only
 * detaches this window's IPC and state listeners.
 */
function createMainWindow({
  show = true,
  openExternal = url => shell.openExternal(url),
  additionalArguments = [],
  // Production leaves throttling at Chromium's default. The packaged play
  // harness passes false so a hidden window keeps producing frames for the
  // picture assertion (Pitfall 4).
  backgroundThrottling = true,
} = {}) {
  const stateFile = path.join(app.getPath("userData"), STATE_FILE_NAME);
  // getAllDisplays() has no documented ordering; resolve the primary explicitly
  // so a first launch or an off-screen saved rect centers on the primary.
  const primaryArea = screen.getPrimaryDisplay()?.workArea ?? null;
  const bounds = restoreBounds(
    readWindowState(stateFile),
    screen.getAllDisplays(),
    DEFAULT_SIZE,
    MIN_SIZE,
    primaryArea,
  );
  const win = new BrowserWindow({
    ...bounds,
    minWidth: MIN_SIZE.width,
    minHeight: MIN_SIZE.height,
    show: false,
    backgroundColor: BACKGROUND_COLOR,
    title: "FuturoPlayer",
    webPreferences: {
      sandbox: true,
      contextIsolation: true,
      nodeIntegration: false,
      webSecurity: true,
      webviewTag: false,
      autoplayPolicy: "no-user-gesture-required",
      preload: path.join(__dirname, "preload.cjs"),
      additionalArguments,
      backgroundThrottling,
    },
  });
  installGuards(win, { openExternal });
  const disposeTitle = installTitleHandler(win);
  const disposeState = attachWindowState(win, stateFile);
  if (show) {
    win.once("ready-to-show", () => {
      if (!win.isDestroyed()) win.show();
    });
  }
  return {
    win,
    dispose: () => {
      disposeTitle();
      disposeState();
    },
  };
}

module.exports = {
  BACKGROUND_COLOR,
  PERMISSION_ALLOWLIST,
  permissionAllowed,
  isExternalHttp,
  isAuthorizedEvent,
  installPermissionGuards,
  installGuards,
  installTitleHandler,
  attachWindowState,
  reloadPlayer,
  createMainWindow,
};
