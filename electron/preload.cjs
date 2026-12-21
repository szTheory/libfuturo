// SPDX-License-Identifier: Apache-2.0
"use strict";

// Sandboxed preload. It exposes nothing to the page (no contextBridge) and
// originates every IPC message itself. A sandboxed preload may require only
// "electron"; process here is the limited sandboxed process object.

const { ipcRenderer } = require("electron");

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

// One capability report consumed only by the gate (production registers no
// handler for this channel). It records the sandboxed preload's real globals.
ipcRenderer.send("lf:preload-caps", {
  sandboxed: Boolean(process.sandboxed),
  contextIsolated: Boolean(process.contextIsolated),
  buffer: typeof Buffer,
  setImmediate: typeof setImmediate,
});

observeTitle();
