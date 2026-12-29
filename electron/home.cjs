// SPDX-License-Identifier: Apache-2.0
"use strict";

const { t } = require("./locale.cjs");

// The home service: remembered folders, a bounded directory listing and
// open-by-id for the launcher. Plain Node: no Electron import, so the store and
// the IPC surface are exercised by the unit table without launching Electron.
//
// The shell owns every path. The page receives a root id, an entry id, a
// display name and an enum; a path never crosses to the renderer, never reaches
// the DOM and is never logged. An entry id is a hash of the absolute path and an
// open resolves only through this process's own listing map, so an id the shell
// never listed cannot name a file. Only .nes and .a78 are playable here; .bin
// stays unsupported until its region prompt is wired through this surface.
//
// Listing is bounded, skips symlinks and hidden entries, and refuses a target
// that is no longer a real directory inside its remembered root. Opening reuses
// the one intake, so the same 64 MiB bound and the same rejection reasons apply.

const fs = require("node:fs");
const fsp = require("node:fs/promises");
const path = require("node:path");
const { createHash } = require("node:crypto");
const { MAX_BYTES } = require("./intake.cjs");

const HOME_FILE_NAME = "home.json";
const HOME_VERSION = 1;
const MAX_ROOTS = 50;
const MAX_ENTRIES = 500;
const MAX_SCAN = 2000;
const MAX_MAP = 25000;
const NAME_MAX = 80;
const ID_LENGTH = 16;

// The playable surface for this path. Intake also accepts .bin, but the region
// prompt is not wired through the home listing, so a .bin entry is shown as
// unsupported instead of opening into an ambiguous machine.
const PLAYABLE_SYSTEMS = Object.freeze({ ".nes": "nes", ".a78": "a78", ".gb": "gb", ".gbc": "gbc", ".sms": "sms", ".gg": "gg", ".md": "md", ".gen": "md", ".pce": "pce", ".ws": "ws", ".wsc": "wsc", ".ngc": "ngpc", ".ngp": "ngpc", ".gnmv": "neogeo" });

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

const STATE_CHANNEL = "lf:home-state";
const REQUEST_CHANNEL = "lf:home-request";
const LIST_CHANNEL = "lf:home-list";
const LISTING_CHANNEL = "lf:home-listing";
const ADD_FOLDER_CHANNEL = "lf:home-add-folder";
const REMOVE_ROOT_CHANNEL = "lf:home-remove-root";
const OPEN_CHANNEL = "lf:home-open";
const STATUS_CHANNEL = "lf:home-status";

function idFor(target) {
  return createHash("sha256").update(String(target)).digest("hex").slice(0, ID_LENGTH);
}

function validId(value) {
  return typeof value === "string" && /^[a-f0-9]{16}$/.test(value);
}

// A display name is a basename with control characters removed and capped. It
// is never a path: any separator is stripped even though a dirent cannot carry
// one.
function displayName(value, fallback) {
  const base = String(value ?? "").split(/[\\/]/).pop() ?? "";
  const clean = base.replace(/[\u0000-\u001f\u007f]/g, "").trim().slice(0, NAME_MAX);
  return clean || fallback;
}

// `extensions` is what this payload has a core for; null offers every one.
function isPlayableExtension(name, extensions = null) {
  const extension = path.extname(name).toLowerCase();
  return Object.prototype.hasOwnProperty.call(PLAYABLE_SYSTEMS, extension)
    && (!extensions || extensions.includes(extension));
}

// Markdown and Mega Drive cartridges share .md. Read only the console tag.
async function isMegaDriveImage(file) {
  const handle = await fsp.open(file, fs.constants.O_RDONLY | fs.constants.O_NOFOLLOW);
  try {
    const tag = Buffer.alloc(4);
    await handle.read(tag, 0, tag.length, 0x100);
    return tag.toString("ascii") === "SEGA";
  } finally {
    await handle.close();
  }
}

function classifyFile(name, size) {
  const extension = path.extname(name).toLowerCase();
  const system = Object.prototype.hasOwnProperty.call(PLAYABLE_SYSTEMS, extension)
    ? PLAYABLE_SYSTEMS[extension]
    : null;
  if (!system) return { system: null, supported: false, reason: "unsupported" };
  if (size === 0) return { system, supported: false, reason: "empty" };
  if (size > MAX_BYTES) return { system, supported: false, reason: "too-large" };
  return { system, supported: true, reason: null };
}

// A candidate is inside a root only when its relative path is non-empty and
// does not climb. path.relative handles the platform separator, so a sibling
// whose name merely starts with two dots is not refused.
function isInside(root, candidate) {
  const relative = path.relative(root, candidate);
  return relative.length > 0
    && relative !== ".."
    && !relative.startsWith(`..${path.sep}`)
    && !path.isAbsolute(relative);
}

function validStoredRoot(entry) {
  return Boolean(entry && typeof entry === "object"
    && typeof entry.path === "string" && entry.path.length > 0
    && path.isAbsolute(entry.path)
    && typeof entry.name === "string" && entry.name.length > 0
    && entry.id === idFor(entry.path));
}

function readRoots(file) {
  let parsed;
  try {
    parsed = JSON.parse(fs.readFileSync(file, "utf8"));
  } catch {
    return [];
  }
  const list = Array.isArray(parsed) ? parsed : Array.isArray(parsed?.roots) ? parsed.roots : [];
  const seen = new Set();
  const roots = [];
  for (const entry of list) {
    if (!validStoredRoot(entry) || seen.has(entry.id)) continue;
    seen.add(entry.id);
    roots.push({ id: entry.id, name: displayName(entry.name, "Folder"), path: entry.path });
    if (roots.length >= MAX_ROOTS) break;
  }
  return roots;
}

function writeRoots(file, roots) {
  const temporary = `${file}.${process.pid}.tmp`;
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(temporary, `${JSON.stringify({ version: HOME_VERSION, roots }, null, 2)}\n`);
  fs.renameSync(temporary, file);
}

/**
 * The home store. `file` is the JSON path under the frozen userData profile.
 * `addRoot` remembers a real directory, `listRoots` returns names and ids only,
 * `list` returns a breadcrumb and a bounded entry list, and `openFile` opens a
 * listed playable file by id through the caller's intake wrapper.
 */
function createHome({
  file,
  maxEntries = MAX_ENTRIES,
  maxScan = MAX_SCAN,
  maxRoots = MAX_ROOTS,
  maxMap = MAX_MAP,
  extensions = null,
  stat = fsp.stat,
  lstat = fsp.lstat,
  realpath = fsp.realpath,
  readdir = fsp.readdir,
} = {}) {
  if (typeof file !== "string" || file.length === 0) {
    throw new Error("home needs a file path");
  }
  let roots = null;
  // id -> { path, kind, rootId, size, mtimeMs, breadcrumb }. Shell-owned: the
  // page only ever holds the key, and an id outside this map is refused.
  const map = new Map();

  const load = () => {
    if (!roots) roots = readRoots(file);
    return roots;
  };
  const persist = () => {
    try {
      writeRoots(file, roots ?? []);
      return true;
    } catch {
      roots = null;
      return false;
    }
  };

  // Bound memory while keeping navigation nodes. A folder is kept in preference
  // to a file, so a deep browse does not lose the breadcrumb it is standing on.
  function remember(entry) {
    if (map.has(entry.id)) map.delete(entry.id);
    map.set(entry.id, entry);
    if (map.size <= maxMap) return;
    for (const [key, value] of map) {
      if (map.size <= maxMap) break;
      if (value.kind === "file") map.delete(key);
    }
    for (const key of map.keys()) {
      if (map.size <= maxMap) break;
      map.delete(key);
    }
  }

  function listRoots() {
    roots = readRoots(file);
    return load().map(entry => ({ id: entry.id, name: entry.name }));
  }

  async function addRoot(target) {
    const current = listRoots();
    if (typeof target !== "string" || target.length === 0) {
      return { ok: false, reason: "missing", roots: current };
    }
    let real;
    try {
      real = await realpath(target);
    } catch {
      return { ok: false, reason: "missing", roots: current };
    }
    let info;
    try {
      info = await stat(real);
    } catch {
      return { ok: false, reason: "missing", roots: current };
    }
    if (!info.isDirectory()) return { ok: false, reason: "not-folder", roots: current };
    const id = idFor(real);
    if (load().some(entry => entry.id === id || entry.path === real)) {
      return { ok: false, reason: "duplicate", roots: current };
    }
    if (load().length >= maxRoots) return { ok: false, reason: "limit", roots: current };
    const root = { id, name: displayName(real, "Folder"), path: real };
    roots = [...load(), root];
    if (!persist()) return { ok: false, reason: "unreadable", roots: listRoots() };
    return { ok: true, root: { id: root.id, name: root.name }, roots: listRoots() };
  }

  function removeRoot(id) {
    const current = listRoots();
    if (!validId(id)) return { ok: false, reason: "missing", roots: current };
    const before = load().length;
    roots = load().filter(entry => entry.id !== id);
    if (roots.length === before) return { ok: false, reason: "missing", roots: current };
    if (!persist()) return { ok: false, reason: "unreadable", roots: listRoots() };
    return { ok: true, roots: listRoots() };
  }

  async function list(rootId, folderId = null) {
    const root = load().find(entry => entry.id === rootId);
    if (!root) return { ok: false, reason: "missing" };

    let target = root.path;
    let breadcrumb = [{ id: root.id, name: root.name }];
    if (folderId !== null && folderId !== undefined) {
      const folder = validId(folderId) ? map.get(folderId) : null;
      if (!folder || folder.kind !== "folder" || folder.rootId !== root.id) {
        return { ok: false, reason: "missing" };
      }
      target = folder.path;
      breadcrumb = folder.breadcrumb;
    }

    // A remembered folder can move or be replaced by a symlink between
    // launches. Re-check the target before reading it: a missing, replaced or
    // escaping path is reported as missing without naming it.
    let info;
    try {
      info = await lstat(target);
    } catch {
      return { ok: false, reason: "missing" };
    }
    if (info.isSymbolicLink() || !info.isDirectory()) return { ok: false, reason: "missing" };
    try {
      const real = await realpath(target);
      if (real !== target) return { ok: false, reason: "missing" };
      if (target !== root.path && !isInside(root.path, real)) {
        return { ok: false, reason: "missing" };
      }
    } catch {
      return { ok: false, reason: "missing" };
    }

    let dirents;
    try {
      dirents = await readdir(target, { withFileTypes: true });
    } catch {
      return { ok: false, reason: "unreadable" };
    }

    // Scan at most maxScan dirents, then stat only the playable candidates in
    // parallel. A folder with tens of thousands of files therefore costs one
    // bounded read, not one stat per file.
    const scanned = dirents.length > maxScan ? dirents.slice(0, maxScan) : dirents;
    const scanTruncated = dirents.length > scanned.length;

    const folders = [];
    const candidates = [];
    const other = [];
    for (const dirent of scanned) {
      // A symlink is never listed: it could point anywhere, including outside
      // the root, and the page would have no way to see that.
      if (dirent.isSymbolicLink()) continue;
      const name = displayName(dirent.name, dirent.isDirectory() ? "Folder" : "Untitled");
      if (!name || name.startsWith(".")) continue;

      if (dirent.isDirectory()) {
        const childPath = path.join(target, dirent.name);
        const id = idFor(childPath);
        remember({
          id,
          kind: "folder",
          path: childPath,
          rootId: root.id,
          size: null,
          mtimeMs: null,
          breadcrumb: [...breadcrumb, { id, name }],
        });
        folders.push({ id, name, kind: "folder", system: null, supported: true, reason: null });
        continue;
      }
      if (!dirent.isFile()) continue;

      const childPath = path.join(target, dirent.name);
      const id = idFor(childPath);
      const entry = {
        id,
        name,
        rawName: dirent.name,
        kind: "file",
        path: childPath,
        rootId: root.id,
        size: null,
        mtimeMs: null,
        system: null,
        supported: false,
        reason: "unsupported",
        breadcrumb: null,
      };
      remember(entry);
      if (isPlayableExtension(dirent.name, extensions)) {
        candidates.push(entry);
      } else {
        other.push({ id, name, kind: "file", system: null, supported: false, reason: "unsupported" });
      }
    }

    const byName = (left, right) => {
      const a = left.name.toLowerCase();
      const b = right.name.toLowerCase();
      if (a < b) return -1;
      if (a > b) return 1;
      if (left.name < right.name) return -1;
      if (left.name > right.name) return 1;
      return 0;
    };
    folders.sort(byName);
    candidates.sort(byName);
    other.sort(byName);

    // Only the playable candidates need a size: it classifies empty and
    // oversized files and gives open-by-id a baseline to detect a change.
    await Promise.all(candidates.map(async entry => {
      try {
        const info = await stat(entry.path);
        if (!info.isFile()) {
          entry.reason = "unreadable";
          return;
        }
        entry.size = info.size;
        entry.mtimeMs = info.mtimeMs;
        const classification = classifyFile(entry.rawName, info.size);
        if (/\.md$/i.test(entry.rawName) && (info.size < 260 || !await isMegaDriveImage(entry.path))) {
          entry.document = true;
          return;
        }
        entry.system = classification.system;
        entry.supported = classification.supported;
        entry.reason = classification.reason;
      } catch {
        entry.reason = "unreadable";
      }
    }));

    const playable = [];
    for (const entry of candidates) {
      if (entry.document) continue;
      const item = {
        id: entry.id,
        name: entry.name,
        kind: "file",
        system: entry.system,
        supported: entry.supported,
        reason: entry.reason,
      };
      if (entry.supported) playable.push(item);
      else other.push(item);
    }
    // The unsupported group gained the empty, oversized and unreadable files.
    other.sort(byName);

    const all = [...folders, ...playable, ...other];
    const entries = all.slice(0, maxEntries);
    return {
      ok: true,
      root: { id: root.id, name: root.name },
      breadcrumb,
      entries,
      truncated: scanTruncated || all.length > entries.length,
    };
  }

  async function openFile(id, { openPath } = {}) {
    const entry = validId(id) ? map.get(id) : null;
    if (!entry || entry.kind !== "file") return { ok: false, reason: "missing" };
    if (!entry.supported) {
      const reason = HOME_REASONS.includes(entry.reason) ? entry.reason : "unsupported";
      return { ok: false, reason };
    }
    const root = load().find(item => item.id === entry.rootId);
    if (!root) return { ok: false, reason: "missing" };
    if (!isInside(root.path, entry.path)) return { ok: false, reason: "missing" };

    // Re-read before the intake: a file that vanished, turned into a symlink or
    // changed since the listing is refused without a path. The intake then
    // applies its own bound and re-checks after opening.
    let info;
    try {
      info = await lstat(entry.path);
    } catch {
      return { ok: false, reason: "missing" };
    }
    if (info.isSymbolicLink() || !info.isFile()) return { ok: false, reason: "missing" };
    if (entry.size !== null && info.size !== entry.size) return { ok: false, reason: "changed" };
    if (entry.mtimeMs !== null && info.mtimeMs !== entry.mtimeMs) return { ok: false, reason: "changed" };
    try {
      const real = await realpath(entry.path);
      if (real !== entry.path || !isInside(root.path, real)) {
        return { ok: false, reason: "missing" };
      }
    } catch {
      return { ok: false, reason: "missing" };
    }

    if (typeof openPath !== "function") return { ok: false, reason: "unreadable" };
    const result = await openPath(entry.path);
    // The intake reports a duplicate request within its dedupe window without
    // an ok flag; that is still an accepted open, not a failure.
    if (result?.ok || result?.deduped) return { ok: true };
    return { ok: false, reason: result?.reason === "unsupported" ? "unsupported" : "unreadable" };
  }

  // A separate, temporary map keeps browsing permissions out of the game library.
  const picker = new Map();
  async function browse(id = null, add = false) {
    if (id === null) {
      picker.clear();
      const base = await realpath(require("node:os").homedir());
      picker.set(idFor(base), { path: base, parent: null, name: displayName(base, "Home") });
      id = idFor(base);
    }
    const folder = picker.get(id);
    if (!folder || await realpath(folder.path) !== folder.path) return { ok: false, reason: "missing" };
    if (add) {
      const result = await addRoot(folder.path);
      return { ...result, added: result.ok };
    }
    const entries = [];
    const items = await readdir(folder.path, { withFileTypes: true });
    for (const entry of items.slice(0, maxScan)) {
      if (!entry.isDirectory() || entry.name.startsWith(".") || entry.name === "Library") continue;
      const target = path.join(folder.path, entry.name);
      const key = idFor(target);
      const name = displayName(entry.name, "Folder");
      picker.set(key, { path: target, name, parent: id });
      entries.push({ id: key, name });
    }
    entries.sort((a, b) => a.name.localeCompare(b.name, undefined, { numeric: true }));
    return { ok: true, id, parent: folder.parent, name: folder.name, entries: entries.slice(0, maxEntries) };
  }

  function metadataEntry(id) {
    const entry = validId(id) ? map.get(id) : null;
    if (!entry?.supported || entry.kind !== "file" || !load().some(root => root.id === entry.rootId)) return null;
    return { name: entry.name.replace(/\.[^.]+$/, ""), system: entry.system };
  }

  return { addRoot, removeRoot, listRoots, list, openFile, browse, metadataEntry };
}

/**
 * The native directory dialog. A canceled or malformed result is null; the
 * caller returns the current roots unchanged.
 */
async function openDirectoryDialog({ win = null, showOpenDialog } = {}) {
  if (typeof showOpenDialog !== "function") return null;
  let result;
  try {
    result = await showOpenDialog(win, {
      title: t("Add Folder"),
      properties: ["openDirectory", "createDirectory", "dontAddToRecent"],
    });
  } catch {
    return null;
  }
  if (!result || result.canceled || !Array.isArray(result.filePaths) || result.filePaths.length === 0) {
    return null;
  }
  const chosen = result.filePaths[0];
  return typeof chosen === "string" && chosen.length > 0 ? chosen : null;
}

/**
 * Register the home IPC. A message is accepted only through the shared
 * authorization predicate (this window's app frame). Every answer is built
 * from names, ids and enums: no path, no error detail and no filesystem object
 * crosses to the page. One folder dialog at a time; a second request while the
 * first is open returns the current roots unchanged.
 */
function createHomeIpc({
  ipc,
  home,
  getWindow,
  isAuthorizedEvent,
  showDirectoryDialog = async () => null,
  openPath = null,
} = {}) {
  const windowNow = () => (typeof getWindow === "function" ? getWindow() : null);
  const authorized = event => typeof isAuthorizedEvent === "function"
    && isAuthorizedEvent(event, windowNow());
  let dialogOpen = false;

  const handlers = {
    [REQUEST_CHANNEL]: event => {
      if (!authorized(event)) return { roots: [] };
      return { roots: home.listRoots() };
    },
    [LIST_CHANNEL]: async (event, payload) => {
      if (!authorized(event)) return { ok: false, reason: "missing" };
      const rootId = validId(payload?.rootId) ? payload.rootId : null;
      const hasFolder = payload?.folderId !== null && payload?.folderId !== undefined;
      const folderId = hasFolder && validId(payload.folderId) ? payload.folderId : null;
      if (!rootId || (hasFolder && !folderId)) return { ok: false, reason: "missing" };
      return home.list(rootId, folderId);
    },
    "lf:home-browse": async (event, payload) => {
      if (!authorized(event)) return { ok: false, reason: "missing" };
      const { id, add } = payload ?? {};
      if (!(validId(id) || (id === null && add === false))) return { ok: false, reason: "missing" };
      try {
        return await home.browse(id, add === true);
      } catch {
        return { ok: false, reason: "unreadable" };
      }
    },
    [ADD_FOLDER_CHANNEL]: async event => {
      if (!authorized(event)) return { ok: false, reason: "missing", added: false, roots: [] };
      if (dialogOpen) return { ok: true, reason: null, added: false, roots: home.listRoots() };
      dialogOpen = true;
      let chosen = null;
      try {
        chosen = await showDirectoryDialog(windowNow());
      } catch {
        chosen = null;
      } finally {
        dialogOpen = false;
      }
      if (typeof chosen !== "string" || chosen.length === 0) {
        return { ok: true, reason: null, added: false, roots: home.listRoots() };
      }
      const result = await home.addRoot(chosen);
      return {
        ok: result.ok,
        reason: result.reason ?? null,
        added: result.ok,
        roots: result.roots,
      };
    },
    [REMOVE_ROOT_CHANNEL]: (event, payload) => {
      if (!authorized(event)) return { ok: false, reason: "missing", roots: [] };
      const id = validId(payload?.id) ? payload.id : null;
      if (!id) return { ok: false, reason: "missing", roots: home.listRoots() };
      return home.removeRoot(id);
    },
    [OPEN_CHANNEL]: async (event, payload) => {
      if (!authorized(event)) return { ok: false, reason: "missing" };
      const id = validId(payload?.id) ? payload.id : null;
      if (!id) return { ok: false, reason: "missing" };
      return home.openFile(id, { openPath });
    },
  };

  if (ipc && typeof ipc.handle === "function") {
    for (const [channel, handler] of Object.entries(handlers)) ipc.handle(channel, handler);
  }
  return {
    dispose: () => {
      if (!ipc || typeof ipc.removeHandler !== "function") return;
      for (const channel of Object.keys(handlers)) ipc.removeHandler(channel);
    },
  };
}

module.exports = {
  HOME_FILE_NAME,
  HOME_VERSION,
  MAX_ROOTS,
  MAX_ENTRIES,
  MAX_SCAN,
  MAX_MAP,
  HOME_REASONS,
  PLAYABLE_SYSTEMS,
  STATE_CHANNEL,
  REQUEST_CHANNEL,
  LIST_CHANNEL,
  LISTING_CHANNEL,
  ADD_FOLDER_CHANNEL,
  REMOVE_ROOT_CHANNEL,
  OPEN_CHANNEL,
  STATUS_CHANNEL,
  idFor,
  displayName,
  createHome,
  openDirectoryDialog,
  createHomeIpc,
};
