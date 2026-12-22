// SPDX-License-Identifier: Apache-2.0
"use strict";

// Quit durability (WIN-08). The page's onPageHide is `void flushSave()` — fire
// and forget — so the shell can only bound the loss, not guarantee the save.
// On the first close with a game loaded: prevent that close, ask the preload to
// dispatch a real pagehide (the page's own window listener then flushes), hold
// HOLD_MS, then win.close(). A `holding` flag keeps a second close from
// shortening the hold. Closing the window quits the app through
// window-all-closed -> app.quit(); the forced-exit API is never used here.

const { isAuthorizedEvent } = require("./window.cjs");

// Above the player's FINAL_COPY_MS (250 ms) and inside the locked 600-800 ms.
const HOLD_MS = 700;
const GAME_LOADED_CHANNEL = "lf:game-loaded";
const PAGEHIDE_CHANNEL = "lf:pagehide";

// Production default. In plain Node `require("electron")` returns the binary
// path string, so the unit table supplies a fake ipc and nothing Electron is
// imported at test time.
function defaultIpcMain() {
  try {
    const electron = require("electron");
    return electron && typeof electron === "object" ? electron.ipcMain ?? null : null;
  } catch {
    return null;
  }
}

/**
 * One close is held only when a game is loaded, the flush has not run and a
 * hold is not already in progress. Every other combination lets the close go.
 */
function shouldHold({ loaded, flushed, holding }) {
  return Boolean(loaded) && !flushed && !holding;
}

/**
 * Track whether the page reports a loaded game. Only an authorized event from
 * this window's main app frame is accepted, and only a strict `true` payload
 * sets the flag. Returns { isGameLoaded(), dispose() }.
 */
function createGameLoadedTracker({ win, ipc = defaultIpcMain() } = {}) {
  let loaded = false;
  const handler = (event, payload) => {
    if (!isAuthorizedEvent(event, win)) return;
    loaded = payload?.loaded === true;
  };
  if (ipc) ipc.on(GAME_LOADED_CHANNEL, handler);
  return {
    isGameLoaded: () => loaded,
    dispose: () => {
      if (ipc) ipc.removeListener(GAME_LOADED_CHANNEL, handler);
    },
  };
}

/**
 * Attach the one-shot close hold. The close handler checks `holding` first so a
 * user click during the hold cannot shorten it; otherwise shouldHold decides.
 * On the held close it sends lf:pagehide, then after holdMs calls win.close()
 * (never destroy, so the window-state close listener still runs). Returns a
 * disposer that clears the timer and removes exactly this listener.
 */
function attachLifecycle(win, { isGameLoaded, holdMs = HOLD_MS, onHold = null } = {}) {
  let flushed = false;
  let holding = false;
  let timer = null;

  const onClose = event => {
    if (holding) {
      event.preventDefault();
      return;
    }
    if (!shouldHold({ loaded: isGameLoaded(), flushed, holding })) return;
    event.preventDefault();
    flushed = true;
    holding = true;
    if (typeof onHold === "function") onHold();
    // Arm the release timer BEFORE the send. If send throws on a dead
    // webContents, an exception must not escape this handler with `holding`
    // still true and no timer to release it, which would leave the window
    // unclosable.
    timer = setTimeout(() => {
      holding = false;
      if (!win.isDestroyed()) win.close();
    }, holdMs);
    try {
      win.webContents.send(PAGEHIDE_CHANNEL);
    } catch {
      // A dead renderer cannot flush; the armed timer still releases the hold.
    }
  };

  win.on("close", onClose);
  return () => {
    if (timer) {
      clearTimeout(timer);
      timer = null;
    }
    win.removeListener("close", onClose);
  };
}

/**
 * Quit when every window is closed. The notices window keeps the app alive
 * automatically: the event fires only after the last window closes. Returns a
 * disposer that removes the listener.
 */
function attachWindowAllClosed(app, { quit = () => app.quit() } = {}) {
  const handler = () => quit();
  app.on("window-all-closed", handler);
  return () => app.removeListener("window-all-closed", handler);
}

module.exports = {
  HOLD_MS,
  GAME_LOADED_CHANNEL,
  PAGEHIDE_CHANNEL,
  shouldHold,
  createGameLoadedTracker,
  attachLifecycle,
  attachWindowAllClosed,
};
