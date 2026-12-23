// SPDX-License-Identifier: Apache-2.0
"use strict";

// One shell-owned notices window. The window is sandboxed, context-isolated,
// has no preload and exposes no IPC surface; it displays the shipped notice
// document and allows no navigation except that document. A second request
// focuses the existing window instead of opening another.

const NOTICES_URL = "app://libfuturo/NOTICE.md";
const NOTICES_TITLE = "FuturoPlayer Licence Notices";

/**
 * Build a notices opener. Each opener owns one window: `open()` constructs it
 * on first use and focuses it on every later call; `getWindow()` returns the
 * current window or null. Production uses the default `show: true`; the gate
 * constructs an opener with `show: false` so no notices window becomes visible.
 */
function createNoticesOpener({
  BrowserWindow,
  url = NOTICES_URL,
  title = NOTICES_TITLE,
  show = true,
} = {}) {
  if (typeof BrowserWindow !== "function") {
    throw new TypeError("createNoticesOpener requires a BrowserWindow constructor");
  }
  let current = null;

  function open() {
    if (current && !current.isDestroyed()) {
      if (show) current.show();
      current.focus();
      return current;
    }
    const win = new BrowserWindow({
      width: 900,
      height: 700,
      show: false,
      title,
      webPreferences: {
        sandbox: true,
        contextIsolation: true,
        nodeIntegration: false,
        webSecurity: true,
        webviewTag: false,
        // no preload: the notices window needs no shell signalling
      },
    });
    current = win;
    win.webContents.setWindowOpenHandler(() => ({ action: "deny" }));
    // Redirects do not emit will-navigate, so the same exact-URL policy is
    // registered for both; a redirect to any other document is prevented.
    const guardNavigation = (event, legacyUrl) => {
      const target = event?.url ?? legacyUrl;
      if (target !== url) event.preventDefault();
    };
    win.webContents.on("will-navigate", guardNavigation);
    win.webContents.on("will-redirect", guardNavigation);
    if (show) {
      win.once("ready-to-show", () => {
        if (!win.isDestroyed()) win.show();
      });
    }
    // A text/markdown document has no <title>; set the window title after load.
    win.webContents.on("did-finish-load", () => {
      if (!win.isDestroyed()) win.setTitle(title);
    });
    win.on("closed", () => {
      if (current === win) current = null;
    });
    win.loadURL(url).catch(() => {
      // The window already exists; a failed document load is contained here
      // rather than surfacing as an unhandled rejection in the main process.
    });
    return win;
  }

  function getWindow() {
    return current && !current.isDestroyed() ? current : null;
  }

  return { open, getWindow };
}

/**
 * Test-only seam: close the opener's current window so the next open()
 * constructs a fresh one. The `closed` handler clears the reference.
 */
function resetNoticesForTest(opener) {
  const win = typeof opener?.getWindow === "function" ? opener.getWindow() : null;
  if (!win || win.isDestroyed()) return;
  win.close();
}

module.exports = {
  NOTICES_URL,
  NOTICES_TITLE,
  createNoticesOpener,
  resetNoticesForTest,
};
