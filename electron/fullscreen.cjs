// SPDX-License-Identifier: Apache-2.0
"use strict";

// One fullscreen owner. `win.setFullScreen` is the only mechanism; the menu
// item, the platform shortcut and the intercepted page button all reach it.
// The menu `checked` state and the renderer class are derived only from the
// native `enter-full-screen` / `leave-full-screen` events, so the two state
// holders cannot desync. A reload while fullscreen re-sends the current state
// on `did-finish-load` because the preload re-runs and the class starts absent.

const { ipcMain } = require("electron");

const APP_ORIGIN_PREFIX = "app://libfuturo/";
const STATE_CHANNEL = "lf:fullscreen-state";
const TOGGLE_CHANNEL = "lf:fullscreen-toggle";
const ESCAPE_CHANNEL = "lf:fullscreen-escape";

/** True only for a frame served from the app origin. */
function isAppFrame(frame) {
  return typeof frame?.url === "string" && frame.url.startsWith(APP_ORIGIN_PREFIX);
}

/**
 * True only for this window's main frame at the app origin. The IPC channels
 * are registered on the global ipcMain, so a second window's app-origin frame
 * (or an app-origin subframe) must not be able to drive this window's state.
 */
function isAuthorizedEvent(event, win) {
  return event?.sender === win.webContents &&
    event.senderFrame === win.webContents.mainFrame &&
    isAppFrame(event.senderFrame);
}

/**
 * Attach the fullscreen state owner to one window. `menuItem` is the built
 * MenuItem (resolved by id), never the template object; its `checked` is the
 * only state it holds. Returns a disposer that removes every listener and both
 * IPC handlers so the gate can attach one window at a time.
 */
function attachFullscreen(
  win,
  { menuItem = null, onState = null, ipc = ipcMain, platform = process.platform } = {},
) {
  const sync = () => {
    // A teardown race (quit while fullscreen, reload during close) must not
    // throw on a destroyed window or webContents.
    if (win.isDestroyed()) return;
    const active = win.isFullScreen();
    if (menuItem) menuItem.checked = active;
    if (win.webContents.isDestroyed()) return;
    win.webContents.send(STATE_CHANNEL, active);
    if (platform !== "darwin") win.setMenuBarVisibility(!active);
    if (typeof onState === "function") onState(active);
  };

  const toggle = event => {
    if (!isAuthorizedEvent(event, win)) return;
    win.setFullScreen(!win.isFullScreen());
  };

  const escape = event => {
    if (!isAuthorizedEvent(event, win)) return;
    if (win.isFullScreen()) win.setFullScreen(false);
  };

  win.on("enter-full-screen", sync);
  win.on("leave-full-screen", sync);
  win.webContents.on("did-finish-load", sync);
  ipc.on(TOGGLE_CHANNEL, toggle);
  ipc.on(ESCAPE_CHANNEL, escape);

  return () => {
    win.removeListener("enter-full-screen", sync);
    win.removeListener("leave-full-screen", sync);
    win.webContents.removeListener("did-finish-load", sync);
    ipc.removeListener(TOGGLE_CHANNEL, toggle);
    ipc.removeListener(ESCAPE_CHANNEL, escape);
  };
}

module.exports = {
  APP_ORIGIN_PREFIX,
  STATE_CHANNEL,
  TOGGLE_CHANNEL,
  ESCAPE_CHANNEL,
  isAppFrame,
  attachFullscreen,
};
