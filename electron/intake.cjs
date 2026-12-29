// SPDX-License-Identifier: Apache-2.0
"use strict";

const { t } = require("./locale.cjs");

// OS file intake (OPEN-01, OPEN-06). Plain Node: no Electron import, so the
// unit table can exercise the bounded reader and the dialog options directly.
//
// A user-chosen path is untrusted input. The reader checks the extension
// before touching the filesystem, stats first, opens with O_RDONLY|O_NONBLOCK,
// re-checks with fstat to close the stat/open race, and reads exactly the
// fstat size into a bounded Buffer. The result never contains a path: only the
// basename and bytes cross to the page.

const fs = require("node:fs");
const { createHash } = require("node:crypto");
const fsp = require("node:fs/promises");
const path = require("node:path");

const MAX_BYTES = 64 * 1024 * 1024;
const SUPPORTED_EXTENSIONS = Object.freeze([".nes", ".a78", ".bin", ".gb", ".gbc", ".sms", ".gg", ".md", ".gen", ".pce", ".ws", ".wsc", ".ngc", ".ngp", ".gnmv"]);
// The core each extension needs. A release ships only some cores, and files of
// the others are not offered as games.
const EXTENSION_CORE = Object.freeze({ ".nes": "nes", ".a78": "a78", ".bin": "a78",
  ".gb": "gb", ".gbc": "gb", ".sms": "sms", ".gg": "sms", ".md": "md", ".gen": "md", ".pce": "pce", ".ws": "ws", ".wsc": "ws",
  ".ngc": "ngpc", ".ngp": "ngpc", ".gnmv": "neogeo" });
const INTAKE_REASONS = Object.freeze([
  "unsupported",
  "not-file",
  "too-large",
  "empty",
  "unreadable",
]);

const READY_CHANNEL = "lf:open-ready";
const GAME_CHANNEL = "lf:open-game";
const STATUS_CHANNEL = "lf:open-status";
// A path delivered by two channels (open-file and second-instance) within this
// window is one request. The path is compared in main-process memory only and
// is never sent, rendered or logged.
const DEDUPE_MS = 100;

function isSupportedName(name) {
  if (typeof name !== "string" || name.length === 0) return false;
  return SUPPORTED_EXTENSIONS.includes(path.extname(name).toLowerCase());
}

/**
 * The extensions the release folder at `root` has a core for. A folder without a
 * readable manifest, such as an unbuilt development tree, keeps them all.
 */
function payloadExtensions(root) {
  try {
    const manifest = JSON.parse(fs.readFileSync(path.join(root, "manifest.json"), "utf8"));
    const roles = new Set(manifest.files.map(file => file.role));
    const playable = SUPPORTED_EXTENSIONS.filter(
      extension => roles.has(EXTENSION_CORE[extension] + "-module"));
    return playable.length > 0 ? playable : SUPPORTED_EXTENSIONS;
  } catch {
    return SUPPORTED_EXTENSIONS;
  }
}

/**
 * Read one game file with a hard bound. Returns { ok: true, name, bytes } or
 * { ok: false, reason } where reason is one of INTAKE_REASONS. Never throws for
 * a bad path and never blocks on a FIFO or device.
 */
async function readGameFile(filePath, { maxBytes = MAX_BYTES } = {}) {
  const name = path.basename(filePath);
  if (!isSupportedName(name)) return { ok: false, reason: "unsupported" };

  let info;
  try {
    info = await fsp.stat(filePath);
  } catch {
    return { ok: false, reason: "unreadable" };
  }
  if (!info.isFile()) return { ok: false, reason: "not-file" };
  if (info.size === 0) return { ok: false, reason: "empty" };
  if (info.size > maxBytes) return { ok: false, reason: "too-large" };

  let handle;
  try {
    const flags = fs.constants.O_RDONLY | (fs.constants.O_NONBLOCK ?? 0);
    handle = await fsp.open(filePath, flags);
  } catch {
    return { ok: false, reason: "unreadable" };
  }

  try {
    const fstat = await handle.stat();
    if (!fstat.isFile()) return { ok: false, reason: "not-file" };
    if (fstat.size > maxBytes) return { ok: false, reason: "too-large" };
    if (fstat.size === 0) return { ok: false, reason: "empty" };

    const bytes = Buffer.allocUnsafe(fstat.size);
    let offset = 0;
    while (offset < fstat.size) {
      const { bytesRead } = await handle.read(bytes, offset, fstat.size - offset, offset);
      if (bytesRead === 0) break;
      offset += bytesRead;
    }
    if (offset !== fstat.size) return { ok: false, reason: "unreadable" };
    return { ok: true, name, bytes };
  } catch {
    return { ok: false, reason: "unreadable" };
  } finally {
    await handle.close().catch(() => {});
  }
}

/**
 * One intake for every entry point. Last-wins: a generation counter discards an
 * older read, and a single pending slot holds the newest file or rejection
 * until the preload reports readiness. `send` is a test seam; production sends
 * through the window's webContents.
 */
function createIntake({ ipc, getWindow, isAuthorizedEvent, maxBytes = MAX_BYTES, send = null } = {}) {
  let generation = 0;
  let ready = false;
  let pending = null;
  let lastRequest = null;

  const windowNow = () => (typeof getWindow === "function" ? getWindow() : null);

  const sendGame = payload => {
    if (typeof send === "function") {
      send(payload);
      return;
    }
    const win = windowNow();
    if (!win || win.isDestroyed?.()) return;
    win.webContents.send(GAME_CHANNEL, payload);
  };

  const sendStatus = reason => {
    if (typeof send === "function") {
      send({ channel: STATUS_CHANNEL, reason });
      return;
    }
    const win = windowNow();
    if (!win || win.isDestroyed?.()) return;
    win.webContents.send(STATUS_CHANNEL, { reason });
  };

  const flush = () => {
    if (!pending) return;
    const slot = pending;
    pending = null;
    if (slot.kind === "file") sendGame(slot.payload);
    else sendStatus(slot.reason);
  };

  const markReady = () => {
    ready = true;
    flush();
  };

  const onReady = event => {
    if (typeof isAuthorizedEvent !== "function") return;
    if (!isAuthorizedEvent(event, windowNow())) return;
    markReady();
  };

  if (ipc && typeof ipc.on === "function") ipc.on(READY_CHANNEL, onReady);

  async function openPath(filePath) {
    const now = Date.now();
    if (lastRequest && lastRequest.path === filePath && now - lastRequest.at <= DEDUPE_MS) {
      lastRequest.at = now;
      return { deduped: true };
    }
    lastRequest = { path: filePath, at: now };

    const mine = ++generation;
    const result = await readGameFile(filePath, { maxBytes });
    if (mine !== generation) return { stale: true };

    if (!result.ok) {
      const reason = INTAKE_REASONS.includes(result.reason) ? result.reason : "unreadable";
      if (ready) sendStatus(reason);
      else pending = { kind: "status", reason };
      return { ok: false, reason };
    }

    const payload = { name: result.name, bytes: result.bytes };
    if (ready) sendGame(payload);
    else pending = { kind: "file", payload };
    // The size lets the recents store refuse a file that changed since it was
    // recorded without keeping a path in the page.
    const contentSha256 = createHash("sha256").update(result.bytes).digest("hex");
    // No-Intro catalog identity stays in main. SHA-256 remains the save identity.
    const catalogHash = createHash("sha1").update(result.bytes).digest("hex");
    return { ok: true, name: result.name, size: result.bytes.length, contentSha256, catalogHash };
  }

  return {
    openPath,
    markReady,
    // A reload or renderer crash tears down the page and its preload. Reset so
    // a file that arrives during the gap is queued again (and flushed by the
    // next lf:open-ready) instead of being sent to a page that is not ready.
    reset: () => {
      ready = false;
    },
    // History navigation keeps the same preload and its one-shot ready signal.
    resetOnNavigation: ({ isMainFrame, isSameDocument }) => {
      if (isMainFrame && !isSameDocument) ready = false;
    },
    isReady: () => ready,
    hasPending: () => pending !== null,
    dispose: () => {
      if (ipc && typeof ipc.removeListener === "function") {
        ipc.removeListener(READY_CHANNEL, onReady);
      }
    },
  };
}

/**
 * The native dialog. A canceled dialog changes nothing. The filter mirrors the
 * intake allow-list, and dontAddToRecent keeps the OS recent list empty.
 */
async function openGameDialog({ win, showOpenDialog, openPath, extensions = SUPPORTED_EXTENSIONS } = {}) {
  const result = await showOpenDialog(win, {
    title: t("Open Game"),
    properties: ["openFile", "dontAddToRecent"],
    filters: [{ name: t("Game files"), extensions: extensions.map(extension => extension.slice(1)) }],
  });
  if (!result || result.canceled || !Array.isArray(result.filePaths) || result.filePaths.length === 0) {
    return { opened: false };
  }
  // A malformed dialog result must not reach openPath: readGameFile would call
  // path.basename on a non-string and throw, rejecting the menu click promise.
  const chosen = result.filePaths[0];
  if (typeof chosen !== "string" || chosen.length === 0) return { opened: false };
  await openPath(chosen);
  return { opened: true };
}

module.exports = {
  MAX_BYTES,
  SUPPORTED_EXTENSIONS,
  INTAKE_REASONS,
  READY_CHANNEL,
  GAME_CHANNEL,
  STATUS_CHANNEL,
  DEDUPE_MS,
  isSupportedName,
  payloadExtensions,
  readGameFile,
  createIntake,
  openGameDialog,
};
