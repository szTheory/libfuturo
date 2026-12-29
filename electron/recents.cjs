// SPDX-License-Identifier: Apache-2.0
"use strict";

// Recently played games for the desktop shell. Plain Node: no Electron import,
// so the store and the IPC surface are exercised by the unit table without
// launching Electron.
//
// The shell owns the path. The page receives an id, a display name, the
// system and an optional content digest. A path never crosses to the renderer,
// is never logged. Opening a recent by id re-reads the file through the one
// intake, so the same bounds and the same rejection copy apply.

const fs = require("node:fs");
const path = require("node:path");
const { createHash } = require("node:crypto");

const RECENTS_FILE_NAME = "recents.json";
const RECENTS_LIMIT = 50;
const RECENTS_VERSION = 1;
const NAME_MAX = 80;
const SYSTEMS = new Set(["a78", "nes", "gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc", "ngpc", "neogeo"]);
const OPEN_REASONS = Object.freeze(["missing", "changed"]);

const STATE_CHANNEL = "lf:recents-state";
const REQUEST_CHANNEL = "lf:recents-request";
const OPEN_CHANNEL = "lf:open-recent";
const STATUS_CHANNEL = "lf:recents-status";

// A display name is the basename without its extension, with control characters
// removed and capped. It is never a path.
function displayName(name) {
  const base = String(name ?? "").split(/[\\/]/).pop() ?? "";
  const stem = base.replace(/\.[^.]+$/, "").replace(/[\u0000-\u001f\u007f]/g, "").trim();
  return stem.slice(0, NAME_MAX) || "Untitled game";
}

function systemFor(name) {
  const system = path.extname(String(name ?? "")).toLowerCase().slice(1);
  if (system === "gen") return "md";
  if (system === "ngc" || system === "ngp") return "ngpc";
  if (system === "gnmv") return "neogeo";
  return SYSTEMS.has(system) ? system : "a78";
}

function idFor(filePath) {
  return createHash("sha256").update(String(filePath)).digest("hex").slice(0, 16);
}

function validEntry(entry) {
  return Boolean(entry && typeof entry === "object"
    && typeof entry.id === "string" && entry.id.length > 0
    && typeof entry.path === "string" && entry.path.length > 0
    && typeof entry.name === "string" && entry.name.length > 0
    && SYSTEMS.has(entry.system)
    && Number.isFinite(entry.openedAt));
}

function readEntries(file) {
  try {
    const parsed = JSON.parse(fs.readFileSync(file, "utf8"));
    const list = Array.isArray(parsed) ? parsed : Array.isArray(parsed?.entries) ? parsed.entries : [];
    return list.filter(validEntry);
  } catch {
    return [];
  }
}

function writeEntries(file, entries) {
  const temporary = `${file}.${process.pid}.tmp`;
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(temporary, `${JSON.stringify({ version: RECENTS_VERSION, entries }, null, 2)}\n`);
  fs.renameSync(temporary, file);
}

/**
 * The shell store. `file` is the JSON path under the frozen userData profile.
 * `record` upserts by path and keeps the newest `limit` entries. `list` returns
 * names and ids only. `open` checks that the file still exists and has the same
 * size before it calls `openPath`; a missing or changed file is refused without
 * naming the path.
 */
function createRecents({
  file, limit = RECENTS_LIMIT, now = () => Date.now(), stat = fs.promises.stat,
} = {}) {
  if (typeof file !== "string" || file.length === 0) {
    throw new Error("recents needs a file path");
  }
  let entries = null;
  const load = () => {
    if (!entries) entries = readEntries(file);
    return entries;
  };
  const persist = () => {
    try { writeEntries(file, entries); } catch { /* recents are best effort */ }
  };

  function record({ path: filePath, name, size, contentSha256, catalogHash } = {}) {
    if (typeof filePath !== "string" || filePath.length === 0) return null;
    const basename = typeof name === "string" && name ? name : path.basename(filePath);
    const entry = {
      id: idFor(filePath),
      name: displayName(basename),
      path: filePath,
      system: systemFor(basename),
      openedAt: now(),
      size: Number.isFinite(size) ? size : null,
      contentSha256,
      catalogHash,
    };
    entries = [entry, ...load().filter(item => item.path !== filePath)].slice(0, limit);
    persist();
    return { id: entry.id };
  }

  function list() {
    return load().slice(0, limit).map(entry => ({
      id: entry.id, name: entry.name, system: entry.system,
      ...(entry.contentSha256 ? { contentSha256: entry.contentSha256 } : {}),
    }));
  }

  function find(id) {
    return typeof id === "string" ? load().find(entry => entry.id === id) ?? null : null;
  }

  async function open(id, { openPath } = {}) {
    const entry = find(id);
    if (!entry) return { ok: false, reason: "missing" };
    let info;
    try {
      info = await stat(entry.path);
    } catch {
      return { ok: false, reason: "missing" };
    }
    if (!info.isFile() || info.size === 0) return { ok: false, reason: "missing" };
    if (entry.size !== null && entry.size !== undefined && info.size !== entry.size) {
      return { ok: false, reason: "changed" };
    }
    if (typeof openPath !== "function") return { ok: false, reason: "missing" };
    const result = await openPath(entry.path);
    if (!result?.ok) return { ok: false, reason: "missing" };
    return { ok: true };
  }

  return { record, list, open, find, metadataEntries: () => load().slice(0, limit) };
}

/**
 * Register the recents IPC. A message is accepted only through the shared
 * authorization predicate (this window's app frame). The request answer and the
 * open failure carry no path.
 */
function createRecentsIpc({
  ipc, recents, getWindow, isAuthorizedEvent, openPath, enrich,
} = {}) {
  const windowNow = () => (typeof getWindow === "function" ? getWindow() : null);
  const send = (channel, payload) => {
    const win = windowNow();
    if (!win || win.isDestroyed?.()) return;
    win.webContents.send(channel, payload);
  };
  const authorized = event => typeof isAuthorizedEvent === "function"
    && isAuthorizedEvent(event, windowNow());

  const publish = () => {
    send(STATE_CHANNEL, recents.list());
    if (enrich) void enrich(recents.metadataEntries(), item => send("lf:recent-metadata", item));
  };
  const onRequest = event => {
    if (!authorized(event)) return;
    publish();
  };
  const onOpen = async (event, payload) => {
    if (!authorized(event)) return;
    const id = payload && typeof payload.id === "string" ? payload.id : null;
    if (!id) return;
    const result = await recents.open(id, { openPath });
    if (!result.ok) {
      const reason = OPEN_REASONS.includes(result.reason) ? result.reason : "missing";
      send(STATUS_CHANNEL, { reason });
      return;
    }
    publish();
  };

  if (ipc && typeof ipc.on === "function") {
    ipc.on(REQUEST_CHANNEL, onRequest);
    ipc.on(OPEN_CHANNEL, onOpen);
  }
  return {
    dispose: () => {
      if (!ipc || typeof ipc.removeListener !== "function") return;
      ipc.removeListener(REQUEST_CHANNEL, onRequest);
      ipc.removeListener(OPEN_CHANNEL, onOpen);
    },
  };
}

module.exports = {
  RECENTS_FILE_NAME,
  RECENTS_LIMIT,
  RECENTS_VERSION,
  OPEN_REASONS,
  STATE_CHANNEL,
  REQUEST_CHANNEL,
  OPEN_CHANNEL,
  STATUS_CHANNEL,
  displayName,
  systemFor,
  idFor,
  createRecents,
  createRecentsIpc,
};
