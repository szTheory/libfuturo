// SPDX-License-Identifier: Apache-2.0
// The home surface: remembered folders, the games in the selected folder,
// recently played games and the input status. The shell owns every path; this
// module only receives display names, opaque ids and enums. A path never reaches
// the DOM and is never logged.
//
// The desktop shell answers through window.lfHome (roots, list, addFolder,
// removeRoot, open). A browser without that bridge uses the File System Access
// directory picker when it exists, and otherwise the file picker plus recents,
// and says so. Only .nes and .a78 are playable here; any other entry stays
// visible with its reason and cannot be opened.
const REASON_COPY = Object.freeze({
  missing: "That file or folder moved or is missing.",
  changed: "That file changed since it was listed.",
  unsupported: "This file isn't a game FuturoPlayer can play.",
  unreadable: "That file could not be read.",
  "not-folder": "That isn't a folder.",
  duplicate: "That folder is already added.",
  empty: "That game file is empty.",
  "too-large": "That game file is too large to open.",
  limit: "You can add up to 50 folders.",
});
const ENTRY_REASON_COPY = Object.freeze({
  unsupported: "Not a game",
  empty: "Empty file",
  "too-large": "Too large",
  unreadable: "Can't read",
});
const SYSTEM_COPY = Object.freeze({ nes: "NES", a78: "Atari 7800", gb: "Game Boy", gbc: "Game Boy Color", sms: "Master System", gg: "Game Gear", md: "Mega Drive", pce: "PC Engine", ws: "WonderSwan", wsc: "WonderSwan Color", ngpc: "Neo Geo Pocket Color", neogeo: "Neo Geo" });
const PLAYABLE = Object.freeze({ ".nes": "nes", ".a78": "a78", ".gb": "gb", ".gbc": "gbc", ".sms": "sms", ".gg": "gg", ".md": "md", ".gen": "md", ".pce": "pce", ".ws": "ws", ".wsc": "wsc", ".ngc": "ngpc", ".ngp": "ngpc", ".gnmv": "neogeo" });
const MAX_ENTRIES = 500;
const MAX_BYTES = 64 * 1024 * 1024;
const MAX_ROOTS = 50;
const FALLBACK_LIMIT = "This browser can't browse folders. Choose a game file, or play a recent game.";

const rootName = value =>
  (typeof value?.name === "string" && value.name ? value.name : "Folder");
const entryName = value =>
  (typeof value?.name === "string" && value.name ? value.name : "Untitled");

// Each system this build knows wears its own mark. A system added later without
// one falls back to the cartridge, so rows and the filter still work.
export const systemGlyphName = system =>
  Object.hasOwn(SYSTEM_COPY, system) ? "system-" + system : "cartridge";

// A folder, a playable game and a file the page cannot open each read at a
// glance from their glyph: the machine's own mark for a game, the reason for a
// file that cannot open. The meta line still carries the name or the reason.
export const entryGlyphName = entry =>
  (entry?.kind === "folder" ? "folder" : entry?.supported ? systemGlyphName(entry.system) : "file");

// Only the fields the page is allowed to see survive, rebuilt field by field.
// A path, a handle or any other field a bridge might leak is dropped here.
function sanitizeRoots(payload) {
  const list = Array.isArray(payload) ? payload : Array.isArray(payload?.roots) ? payload.roots : [];
  const roots = [];
  const seen = new Set();
  for (const item of list) {
    const id = typeof item?.id === "string" ? item.id : null;
    if (!id || seen.has(id)) continue;
    seen.add(id);
    roots.push({ id, name: rootName(item) });
    if (roots.length >= MAX_ROOTS) break;
  }
  return roots;
}

function sanitizeBreadcrumb(payload) {
  if (!Array.isArray(payload)) return [];
  const trail = [];
  for (const item of payload) {
    const id = typeof item?.id === "string" ? item.id : null;
    if (!id) continue;
    trail.push({ id, name: rootName(item) });
  }
  return trail;
}

function sanitizeEntries(payload) {
  if (!Array.isArray(payload)) return [];
  const entries = [];
  for (const item of payload) {
    const id = typeof item?.id === "string" ? item.id : null;
    const kind = item?.kind === "folder" || item?.kind === "file" ? item.kind : null;
    if (!id || !kind) continue;
    entries.push({
      id,
      name: entryName(item),
      kind,
      system: Object.hasOwn(SYSTEM_COPY, item.system) ? item.system : null,
      supported: item.supported === true,
      reason: typeof item.reason === "string" ? item.reason : null,
    });
    if (entries.length >= MAX_ENTRIES) break;
  }
  return entries;
}

function sortEntries(list) {
  const rank = entry => (entry.kind === "folder" ? 0 : entry.supported ? 1 : 2);
  return list.sort((left, right) => {
    const byRank = rank(left) - rank(right);
    if (byRank !== 0) return byRank;
    const a = left.name.toLowerCase();
    const b = right.name.toLowerCase();
    if (a < b) return -1;
    if (a > b) return 1;
    if (left.name < right.name) return -1;
    if (left.name > right.name) return 1;
    return 0;
  });
}

// A stable opaque id for the browser fallback. It is a hash of the names on the
// way to the entry, never a path, so the same folder keeps the same id while
// the page is open.
function fallbackId(parts) {
  let hash = 2166136261;
  for (const char of parts.join("\u0000")) {
    hash ^= char.charCodeAt(0);
    hash = Math.imul(hash, 16777619);
  }
  return (hash >>> 0).toString(16).padStart(8, "0");
}

function reasonCopy(reason) {
  return REASON_COPY[reason] ?? REASON_COPY.unreadable;
}

/**
 * Mount the home surface. `onOpenFile(file)` hands a browser-fallback file to
 * the page's own load path. The module owns only names, ids and enums.
 */
export function createHome({ onOpenFile = null, onGameRow = null, icon = null, systems = [], t = text => text } = {}) {
  const doc = document;
  const win = doc.defaultView;
  const find = selector => doc.querySelector(selector);
  // A folder row and a game row differ at a glance; the glyph is decoration and
  // the row's own name and meta keep the meaning.
  const glyph = name => (typeof icon === "function" ? icon(name, doc) : null);
  // The systems this build can play, in the same order the game list groups
  // them (NES, then Atari 7800). A system the page adds later keeps its own
  // order after the known ones. A folder that mixes two machines gets a quiet
  // filter row; one machine alone does not.
  const pageSystems = Array.isArray(systems) && systems.length > 0
    ? systems
    : Object.keys(SYSTEM_COPY);
  const supportedSystems = [
    ...Object.keys(SYSTEM_COPY).filter(system => pageSystems.includes(system)),
    ...pageSystems.filter(system => !(system in SYSTEM_COPY)),
  ];
  const els = {
    roots: find("#home-roots"),
    rootsEmpty: find("#home-roots-empty"),
    rootsNote: find("#home-roots-note"),
    addFolder: find("#home-add-folder"),
    addFolderEmpty: find("#home-add-folder-empty"),
    removeFolder: find("#home-remove-folder"),
    breadcrumb: find("#home-breadcrumb"),
    connector: find("#home-connector"),
    count: find("#home-count"),
    systemsFilter: find("#home-systems"),
    files: find("#home-files"),
    empty: find("#home-empty"),
    emptyTitle: find("#home-empty-title"),
    emptyNote: find("#home-empty-note"),
    note: find("#home-note"),
    folders: find("#folders-view"),
    done: find("#library-done"),
    recents: find("#recents-list"),
    tools: [...doc.querySelectorAll(".home-status .home-tool")],
    fileInput: find("#file"),
    controller: find("#home-controller"),
    browseFiles: find("#browse-files"),
    controllerText: find("#home-controller-text"),
    shortcuts: find("#shortcuts"),
    shortcutsClose: find("#shortcuts-close"),
    shortcutsController: find("#shortcuts-controller"),
  };
  if (!els.roots || !els.files || !els.fileInput) return null;

  // The browser fallback keeps its handles in memory for this page only. It
  // never stores a path: a directory handle is an opaque capability.
  const fallback = {
    roots: [],
    folders: new Map(),
    files: new Map(),
    counter: 0,
  };

  let started = false;
  let generation = 0;
  let roots = [];
  let rootId = null;
  let folderId = null;
  let breadcrumb = [];
  let entries = [];
  let truncated = false;
  let activeRoot = 0;
  let activeFile = 0;
  // A system filter is a view of the current folder, never a second library:
  // null means every game the folder holds.
  let activeSystem = null;
  // The controls sheet: where focus came from, so closing it returns there.
  let shortcutsReturn = null;
  let controllerConnected = false;

  const bridgeNow = () => {
    const candidate = win.lfHome;
    if (!candidate) return null;
    return typeof candidate.roots === "function"
      && typeof candidate.list === "function"
      && typeof candidate.addFolder === "function"
      && typeof candidate.removeRoot === "function"
      && typeof candidate.open === "function"
      ? candidate
      : null;
  };
  const hasDirectoryPicker = () => typeof win.showDirectoryPicker === "function";

  function setNote(text) {
    els.note.textContent = text ?? "";
    els.note.hidden = !text;
  }

  function renderRoots() {
    els.roots.replaceChildren();
    activeRoot = Math.min(activeRoot, Math.max(0, roots.length - 1));
    roots.forEach((root, index) => {
      const item = doc.createElement("li");
      const button = doc.createElement("button");
      button.type = "button";
      button.className = "home-row root";
      button.dataset.rootId = root.id;
      button.tabIndex = index === activeRoot ? 0 : -1;
      if (root.id === rootId) button.setAttribute("aria-current", "true");
      const name = doc.createElement("span");
      name.className = "home-row-name";
      name.textContent = root.name;
      // The row sits under the FOLDERS heading, so it does not repeat "Folder".
      button.append(...[glyph("folder"), name].filter(Boolean));
      button.addEventListener("click", () => { void selectRoot(root.id); });
      item.append(button);
      els.roots.append(item);
    });
    els.rootsEmpty.hidden = roots.length > 0;
    els.addFolder.hidden = roots.length === 0;
    els.removeFolder.hidden = !rootId;
    const limited = !bridgeNow() && !hasDirectoryPicker();
    els.rootsNote.hidden = !limited;
    els.rootsNote.textContent = limited ? t(FALLBACK_LIMIT) : "";
  }

  function renderBreadcrumb() {
    els.breadcrumb.replaceChildren();
    if (!breadcrumb.length) return;
    breadcrumb.forEach((crumb, index) => {
      if (index > 0) {
        const separator = doc.createElement("span");
        separator.className = "home-crumb-sep";
        separator.setAttribute("aria-hidden", "true");
        separator.textContent = "/";
        els.breadcrumb.append(separator);
      }
      const button = doc.createElement("button");
      button.type = "button";
      button.className = "home-crumb";
      button.dataset.crumbId = crumb.id;
      button.textContent = crumb.name;
      if (index === breadcrumb.length - 1) {
        // The current folder is the panel's title: its own glyph, the same name
        // as the selected row in the rail.
        const mark = glyph("folder");
        if (mark) button.prepend(mark);
        button.setAttribute("aria-current", "page");
        // The current folder is not an action; keep it out of the Tab order.
        button.tabIndex = -1;
      } else {
        button.addEventListener("click", () => { void openFolderId(crumb.id === rootId ? null : crumb.id); });
      }
      els.breadcrumb.append(button);
    });
  }

  // The system filter. It appears only when the open folder actually holds games
  // from more than one machine, so a single-system folder keeps its plain list.
  // A chip is a toggle: picking the active one clears the filter.
  function renderSystemsFilter() {
    if (!els.systemsFilter) return;
    const counts = new Map();
    for (const entry of entries) {
      if (entry.kind !== "file" || !entry.supported || !entry.system) continue;
      counts.set(entry.system, (counts.get(entry.system) ?? 0) + 1);
    }
    if (activeSystem && !counts.has(activeSystem)) activeSystem = null;
    const present = supportedSystems.filter(system => counts.has(system));
    const show = present.length >= 2 || Boolean(activeSystem);
    els.systemsFilter.hidden = !show;
    els.systemsFilter.replaceChildren();
    if (!show) return;
    const chip = (label, system) => {
      const button = doc.createElement("button");
      button.type = "button";
      button.className = "button compact";
      button.dataset.system = system ?? "all";
      button.setAttribute("aria-pressed", String(activeSystem === system));
      const mark = system ? glyph(systemGlyphName(system)) : null;
      if (mark) button.append(mark);
      const text = doc.createElement("span");
      text.textContent = label;
      button.append(text);
      button.addEventListener("click", () => {
        activeSystem = activeSystem === system ? null : system;
        render();
      });
      els.systemsFilter.append(button);
    };
    chip(t("All games"), null);
    for (const system of present) {
      chip(`${SYSTEM_COPY[system] ?? system} ${counts.get(system)}`, system);
    }
  }

  // The slash that ties the panel to the selected folder: the logo's 15-degree
  // lean, 18 px tall, sitting in the gap at the row's centre.
  function updateConnector() {
    if (!els.connector) return;
    const current = els.roots.querySelector('.home-row[aria-current="true"]');
    const panel = els.files?.closest(".home-main");
    if (!current || !panel) {
      els.connector.hidden = true;
      return;
    }
    const row = current.getBoundingClientRect();
    const box = panel.getBoundingClientRect();
    if (row.width === 0 || box.width === 0) {
      els.connector.hidden = true;
      return;
    }
    els.connector.hidden = false;
    els.connector.style.top = `${Math.round(row.top - box.top + row.height / 2)}px`;
  }

  function renderFiles() {
    els.files.replaceChildren();
    // The render order is the keyboard order: folders, then one group per
    // machine, then the files the page cannot open. The group heading carries
    // the system, so a game row does not repeat it. A system filter narrows the
    // list to one machine and drops the folders, which are navigation.
    const visible = activeSystem
      ? entries.filter(entry => entry.kind === "file" && entry.supported && entry.system === activeSystem)
      : entries;
    let position = 0;
    // A folder needs no meta here either: the glyph and its place in the list
    // already say what it is. A game's machine is the group heading; a file
    // that cannot open still says why.
    const rowMeta = entry => {
      if (entry.kind === "folder" || entry.supported) return "";
      return t(ENTRY_REASON_COPY[entry.reason] ?? "Not a game");
    };
    const row = entry => {
      const item = doc.createElement("li");
      const button = doc.createElement("button");
      button.type = "button";
      button.className = `home-row ${entry.kind}${entry.supported ? "" : " unsupported"}`;
      button.dataset.entryId = entry.id;
      button.dataset.kind = entry.kind;
      if (entry.kind === "file" && entry.supported) {
        button.dataset.gameSystem = entry.system ?? "";
        button.dataset.gameName = entry.name.replace(/\.[^.]+$/, "");
        onGameRow?.(button);
      }
      button.tabIndex = position === activeFile ? 0 : -1;
      position += 1;
      if (entry.kind === "file" && !entry.supported) button.setAttribute("aria-disabled", "true");
      const name = doc.createElement("span");
      name.className = "home-row-name";
      name.textContent = entry.name;
      const parts = [glyph(entryGlyphName(entry)), name];
      const meta = rowMeta(entry);
      if (meta) {
        const metaEl = doc.createElement("span");
        metaEl.className = "home-row-meta";
        metaEl.textContent = meta;
        parts.push(metaEl);
      }
      button.append(...parts.filter(Boolean));
      button.addEventListener("click", () => { void activate(entry); });
      item.append(button);
      return item;
    };
    const group = (title, list) => {
      const section = doc.createElement("li");
      section.className = "home-group";
      if (title) {
        const heading = doc.createElement("h3");
        heading.className = "home-group-title";
        heading.textContent = title;
        section.append(heading);
      }
      const rows = doc.createElement("ul");
      rows.className = "home-group-list";
      for (const entry of list) rows.append(row(entry));
      section.append(rows);
      return section;
    };

    const bySystem = new Map();
    const others = [];
    for (const entry of visible) {
      if (entry.kind === "folder") continue;
      if (!entry.supported) { others.push(entry); continue; }
      const system = entry.system ?? "other";
      if (!bySystem.has(system)) bySystem.set(system, []);
      bySystem.get(system).push(entry);
    }
    for (const entry of visible) {
      if (entry.kind === "folder") els.files.append(row(entry));
    }
    const known = Object.keys(SYSTEM_COPY);
    const systems = [
      ...known.filter(system => bySystem.has(system)),
      ...[...bySystem.keys()].filter(system => !known.includes(system)),
    ];
    // A heading earns its line only when it separates something: one machine in
    // the folder needs no label above its own games.
    const groups = systems.length + (others.length ? 1 : 0);
    const labelled = !activeSystem && groups > 1;
    for (const system of systems) {
      els.files.append(group(labelled ? (SYSTEM_COPY[system] ?? t("Games")) : null, bySystem.get(system)));
    }
    if (others.length) els.files.append(group(labelled ? t("Not playable") : null, others));

    // The count is the folder's contents in one number, beside its name.
    if (els.count) {
      const games = visible.filter(entry => entry.kind === "file" && entry.supported).length;
      els.count.textContent = games === 1 ? t("1 game") : t`${games} games`;
      els.count.hidden = games === 0;
    }

    els.empty.hidden = visible.length > 0;
    if (!visible.length) {
      if (activeSystem) {
        els.emptyTitle.textContent = t`No ${SYSTEM_COPY[activeSystem] ?? "matching"} games in this folder`;
        els.emptyNote.textContent = t("Choose All games to see every game.");
        els.addFolderEmpty.hidden = true;
      } else if (!rootId) {
        els.emptyTitle.textContent = t("No games yet");
        els.emptyNote.textContent = t("Add a folder to see its games here.");
        els.addFolderEmpty.hidden = false;
      } else {
        els.emptyTitle.textContent = t("No games in this folder");
        els.emptyNote.textContent = t("This folder has no games or folders.");
        els.addFolderEmpty.hidden = true;
      }
    }
  }

  function render() {
    find("#discover-games").hidden = !bridgeNow() || !roots.length;
    const restorePadFocus = doc.body.hasAttribute("data-pad-navigation") &&
      doc.body.dataset.mode === "launcher" && doc.activeElement === doc.body;
    renderRoots();
    renderBreadcrumb();
    renderSystemsFilter();
    renderFiles();
    updateConnector();
    if (restorePadFocus) handlePad("initial");
    // A read-only mirror for the catalog and the automated gate. It holds only
    // the sanitized names, ids and enums the page may render.
    win.__home = {
      roots: roots.map(root => ({ ...root })),
      rootId,
      folderId,
      activeSystem,
      breadcrumb: breadcrumb.map(crumb => ({ ...crumb })),
      entries: entries.map(entry => ({ ...entry })),
      note: els.note.textContent,
    };
  }

  async function refresh() {
    const gen = ++generation;
    const bridge = bridgeNow();
    if (bridge) {
      let answer;
      try {
        answer = await bridge.roots();
      } catch {
        answer = { roots: [] };
      }
      if (gen !== generation) return;
      roots = sanitizeRoots(answer);
      if (!roots.some(root => root.id === rootId)) {
        rootId = roots[0]?.id ?? null;
        folderId = null;
      }
      if (!rootId) {
        breadcrumb = [];
        entries = [];
        render();
        return;
      }
      await loadListing(gen);
      return;
    }

    roots = fallback.roots.map(root => ({ id: root.id, name: root.name }));
    if (!roots.some(root => root.id === rootId)) {
      rootId = roots[0]?.id ?? null;
      folderId = null;
    }
    if (!rootId) {
      breadcrumb = [];
      entries = [];
      render();
      return;
    }
    await loadListing(gen);
  }

  async function loadListing(gen) {
    const bridge = bridgeNow();
    if (bridge) {
      let answer;
      try {
        answer = await bridge.list(rootId, folderId);
      } catch {
        answer = { ok: false, reason: "missing" };
      }
      if (gen !== generation) return;
      if (!answer?.ok) {
        breadcrumb = breadcrumb.length ? breadcrumb : [{ id: rootId, name: rootName(roots.find(r => r.id === rootId)) }];
        entries = [];
        truncated = false;
        setNote(t(reasonCopy(answer?.reason)));
        render();
        return;
      }
      breadcrumb = sanitizeBreadcrumb(answer.breadcrumb);
      if (!breadcrumb.length) breadcrumb = [{ id: rootId, name: rootName(roots.find(r => r.id === rootId)) }];
      entries = sortEntries(sanitizeEntries(answer.entries));
      truncated = answer.truncated === true;
      activeFile = Math.min(activeFile, Math.max(0, entries.length - 1));
      render();
      if (truncated) setNote(t("This folder has more files than the list can show."));
      return;
    }

    const root = fallback.roots.find(item => item.id === rootId);
    if (!root) {
      breadcrumb = [];
      entries = [];
      render();
      return;
    }
    const folder = folderId ? fallback.folders.get(folderId) : null;
    const handle = folder?.handle ?? root.handle;
    breadcrumb = folder?.breadcrumb ?? [{ id: root.id, name: root.name }];
    const collected = [];
    let scanned = 0;
    truncated = false;
    try {
      for await (const [name, child] of handle.entries()) {
        if (scanned >= MAX_ENTRIES) {
          truncated = true;
          break;
        }
        scanned += 1;
        if (name.startsWith(".")) continue;
        const id = fallbackId([...breadcrumb.map(crumb => crumb.id), name]);
        if (child.kind === "directory") {
          fallback.folders.set(id, {
            handle: child,
            breadcrumb: [...breadcrumb, { id, name }],
          });
          collected.push({ id, name, kind: "folder", system: null, supported: true, reason: null });
          continue;
        }
        if (child.kind !== "file") continue;
        const dot = name.lastIndexOf(".");
        const extension = dot > 0 ? name.slice(dot).toLowerCase() : "";
        const system = PLAYABLE[extension] ?? null;
        if (!system) {
          collected.push({ id, name, kind: "file", system: null, supported: false, reason: "unsupported" });
          continue;
        }
        fallback.files.set(id, { handle: child });
        collected.push({ id, name, kind: "file", system, supported: true, reason: null, candidate: child });
      }
    } catch {
      if (gen !== generation) return;
      setNote(t(reasonCopy("unreadable")));
    }
    if (gen !== generation) return;
    await Promise.all(collected
      .filter(entry => entry.candidate)
      .map(async entry => {
        try {
          const file = await entry.candidate.getFile();
          if (/\.md$/i.test(entry.name)) {
            const tag = await file.slice(0x100, 0x104).text();
            if (tag !== "SEGA") {
              entry.document = true;
              fallback.files.delete(entry.id);
            }
          }
          if (file.size === 0) {
            entry.supported = false;
            entry.reason = "empty";
          } else if (file.size > MAX_BYTES) {
            entry.supported = false;
            entry.reason = "too-large";
          }
        } catch {
          entry.supported = false;
          entry.reason = "unreadable";
        }
        delete entry.candidate;
      }));
    if (gen !== generation) return;
    const visible = collected.filter(entry => !entry.document);
    entries = sortEntries(visible);
    truncated = visible.length > entries.length || truncated;
    activeFile = Math.min(activeFile, Math.max(0, entries.length - 1));
    render();
  }

  async function selectRoot(id) {
    if (id === rootId && folderId === null) return focusFirstEntry();
    rootId = id;
    folderId = null;
    await selectFolder();
  }

  async function openFolderId(id) {
    if (id === folderId) return;
    folderId = id;
    await selectFolder();
  }

  async function selectFolder() {
    activeFile = 0;
    setNote("");
    const gen = ++generation;
    await loadListing(gen);
    if (gen === generation && doc.body.dataset.mode === "launcher") focusFirstEntry();
  }

  function focusFirstEntry() {
    activeFile = 0;
    if (els.files.querySelector('.home-row:not([aria-disabled="true"])')) {
      focusList("files");
    } else {
      activeRoot = Math.max(0, roots.findIndex(root => root.id === rootId));
      focusList("roots");
    }
  }

  async function openFolder(entry) {
    if (entry.kind !== "folder") return;
    await openFolderId(entry.id);
  }

  async function openEntry(entry) {
    if (entry.kind !== "file" || !entry.supported) {
      setNote(t(reasonCopy(entry.reason ?? "unsupported")));
      return;
    }
    setNote("");
    const bridge = bridgeNow();
    if (bridge) {
      let answer;
      try {
        answer = await bridge.open(entry.id);
      } catch {
        answer = { ok: false, reason: "missing" };
      }
      if (!answer?.ok) {
        setNote(t(reasonCopy(answer?.reason)));
        if (answer?.reason === "missing" || answer?.reason === "changed") {
          await loadListing(++generation);
        }
      }
      return;
    }
    const record = fallback.files.get(entry.id);
    if (!record) {
      setNote(t(reasonCopy("missing")));
      return;
    }
    try {
      const file = await record.handle.getFile();
      if (file.size === 0) {
        setNote(t(reasonCopy("empty")));
        return;
      }
      if (file.size > MAX_BYTES) {
        setNote(t(reasonCopy("too-large")));
        return;
      }
      if (typeof onOpenFile === "function") onOpenFile(file);
    } catch {
      setNote(t(reasonCopy("unreadable")));
    }
  }

  async function activate(entry) {
    if (entry.kind === "folder") {
      await openFolder(entry);
      return;
    }
    await openEntry(entry);
  }

  const picker = find("#folder-picker");
  const pickerList = find("#picker-list");
  const pickerAdd = find("#picker-add");
  const pickerUp = find("#picker-up");
  const pickerError = find("#picker-error");
  let directory = null;
  let browsing = false;

  async function browse(id, add = false) {
    if (browsing) return;
    browsing = true;
    pickerError.textContent = "";
    try {
      const result = await bridgeNow().browse(id, add);
      if (!picker.open) return;
      if (!result.ok) {
        pickerError.textContent = t(reasonCopy(result.reason));
        return;
      }
      if (add) {
        picker.close();
        const next = sanitizeRoots(result.roots);
        rootId = next.find(root => !roots.some(old => old.id === root.id))?.id ?? rootId;
        folderId = null;
        await refresh();
        focusFirstEntry();
        return;
      }
      const previous = directory?.id;
      directory = result;
      find("#picker-name").textContent = result.name;
      pickerUp.hidden = !result.parent;
      pickerAdd.disabled = false;
      pickerList.replaceChildren();
      for (const entry of result.entries) {
        const row = doc.createElement("button");
        row.className = "home-row";
        row.type = "button";
        row.dataset.id = entry.id;
        const mark = glyph("folder");
        if (mark) row.append(mark);
        row.append(entry.name);
        row.addEventListener("click", () => void browse(entry.id));
        pickerList.append(row);
      }
      const returning = [...pickerList.children].find(row => row.dataset.id === previous);
      (returning ?? pickerList.firstElementChild ?? pickerAdd).focus();
    } catch {
      pickerError.textContent = t("That folder could not be opened.");
    } finally {
      browsing = false;
    }
  }

  function navigatePicker(action) {
    const current = doc.activeElement;
    const rows = [...pickerList.children];
    const index = rows.indexOf(current);
    const cancel = find("#picker-cancel");
    if (current === cancel && action === "down") return pickerAdd.focus();
    if (current === pickerAdd && action === "up") return cancel.focus();
    if (index < 0 && action === "down") return rows[0]?.focus();
    if (action === "back") {
      if (directory?.parent) void browse(directory.parent);
      else picker.close();
    } else if (action === "confirm") current.click();
    else if (action === "right") pickerAdd.focus();
    else if (action === "left") (pickerUp.hidden ? find("#picker-cancel") : pickerUp).focus();
    else if (action === "up" && !rows[index - 1]) pickerAdd.focus();
    else if (action === "up" || action === "down") {
      focusRow(pickerList, rows[index + (action === "up" ? -1 : 1)]);
    }
  }

  async function addFolder() {
    const bridge = bridgeNow();
    if (bridge?.browse) {
      directory = null;
      pickerList.replaceChildren();
      pickerUp.hidden = true;
      pickerAdd.disabled = true;
      find("#picker-name").textContent = "";
      picker.showModal();
      await browse(null);
      return;
    }
    if (bridge) {
      let answer;
      try {
        answer = await bridge.addFolder();
      } catch {
        answer = { ok: false, reason: "unreadable" };
      }
      if (answer?.added) {
        setNote("");
        const before = new Set(roots.map(root => root.id));
        const next = sanitizeRoots(answer.roots);
        const added = next.find(root => !before.has(root.id));
        if (added) {
          rootId = added.id;
          folderId = null;
        }
        roots = next;
        await refresh();
        return;
      }
      if (answer?.ok === false) setNote(t(reasonCopy(answer.reason)));
      await refresh();
      return;
    }

    if (hasDirectoryPicker()) {
      let handle;
      try {
        handle = await win.showDirectoryPicker({ mode: "read" });
      } catch (error) {
        if (error?.name !== "AbortError") setNote(t("That folder could not be opened."));
        return;
      }
      if (!handle || handle.kind !== "directory") {
        setNote(t(reasonCopy("not-folder")));
        return;
      }
      if (fallback.roots.some(root => root.handle === handle)) {
        setNote(t(reasonCopy("duplicate")));
        return;
      }
      if (fallback.roots.length >= MAX_ROOTS) {
        setNote(t(reasonCopy("limit")));
        return;
      }
      const name = typeof handle.name === "string" && handle.name ? handle.name : t("Folder");
      const id = fallbackId([name, String(fallback.counter++)]);
      fallback.roots.push({ id, name, handle });
      rootId = id;
      folderId = null;
      setNote("");
      await refresh();
      return;
    }

    setNote(t(FALLBACK_LIMIT));
    els.fileInput?.click();
  }

  async function removeFolder() {
    if (!rootId) return;
    const bridge = bridgeNow();
    if (bridge) {
      let answer;
      try {
        answer = await bridge.removeRoot(rootId);
      } catch {
        answer = { ok: false, reason: "missing" };
      }
      if (answer?.ok === false) setNote(t(reasonCopy(answer.reason)));
      else setNote("");
      roots = sanitizeRoots(answer?.roots);
      if (!roots.some(root => root.id === rootId)) {
        rootId = roots[0]?.id ?? null;
        folderId = null;
      }
      await refresh();
      return;
    }
    fallback.roots = fallback.roots.filter(root => root.id !== rootId);
    rootId = fallback.roots[0]?.id ?? null;
    folderId = null;
    setNote("");
    await refresh();
  }

  function goUp() {
    if (!rootId) return;
    if (!folderId) {
      setNote("");
      return;
    }
    const index = breadcrumb.findIndex(crumb => crumb.id === folderId);
    if (index <= 1) {
      void openFolderId(null);
      return;
    }
    const parent = breadcrumb[index - 1];
    void openFolderId(parent.id === rootId ? null : parent.id);
  }

  const listOf = element => {
    if (!element?.closest) return null;
    if (els.roots.contains(element)) return "roots";
    if (els.files.contains(element)) return "files";
    if (find("#recents-list")?.contains(element)) return "recents";
    return null;
  };

  let recentFocus = null;
  function focusList(name) {
    if (name === "roots") {
      rove(els.roots, activeRoot);
      const rows = els.roots.querySelectorAll(".home-row");
      (rows[activeRoot] ?? rows[0])?.focus();
      return;
    }
    if (name === "recents") {
      const card = recentFocus?.isConnected && !recentFocus.closest("[hidden]")
        ? recentFocus : els.recents.querySelector("li:not([hidden]) .recents-item");
      const empty = els.recents.classList.contains("all-games")
        ? find('#recents-filters [aria-pressed="true"]') : find("#first-game");
      (card ?? empty ?? find("#home-folders")).focus();
      return;
    }
    rove(els.files, activeFile);
    const rows = els.files.querySelectorAll(".home-row");
    (rows[activeFile] ?? rows[0])?.focus();
  }

  // Keep one row per list in the Tab order as focus moves, so Tab leaves the
  // list instead of walking every row.
  function rove(container, index) {
    const rows = container.querySelectorAll(".home-row");
    rows.forEach((row, at) => { row.tabIndex = at === index ? 0 : -1; });
  }

  let scrollFrame;
  function stopRowScroll() {
    win.cancelAnimationFrame(scrollFrame);
  }

  function focusRow(container, row) {
    if (!row || row === doc.activeElement) return;
    stopRowScroll();
    const limit = container.scrollHeight - container.clientHeight;
    if (!doc.body.hasAttribute("data-controller-input") || limit <= 0) return row.focus();

    row.focus({ preventScroll: true });
    const start = container.scrollTop;
    const bounds = row.getBoundingClientRect();
    const center = bounds.top + bounds.height / 2 - container.getBoundingClientRect().top;
    const target = Math.max(0, Math.min(limit, start + center - container.clientHeight / 2));
    if (win.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      container.scrollTop = target;
      return;
    }
    if (Math.abs(target - start) < 1) return;
    // Retarget from the visible position on every repeat, even mid-glide.
    const started = win.performance.now();
    const duration = Math.abs(target - start) > container.clientHeight / 2 ? 155 : 105;
    function step() {
      if (doc.activeElement !== row || !row.isConnected) return;
      const progress = Math.min(1, (win.performance.now() - started) / duration);
      container.scrollTop = start + (target - start) * (1 - (1 - progress) ** 3);
      if (progress < 1) scrollFrame = win.requestAnimationFrame(step);
    }
    scrollFrame = win.requestAnimationFrame(step);
  }

  function moveWithin(delta) {
    const list = listOf(doc.activeElement);
    if (list === "roots") {
      const rows = [...els.roots.querySelectorAll(".home-row")];
      activeRoot = Math.max(0, Math.min(rows.length - 1, activeRoot + delta));
      rove(els.roots, activeRoot);
      focusRow(els.roots, rows[activeRoot]);
      return;
    }
    if (list === "files") {
      const rows = [...els.files.querySelectorAll(".home-row")];
      if (delta > 0 && activeFile === rows.length - 1) {
        els.done.focus();
        return;
      }
      activeFile = Math.max(0, Math.min(rows.length - 1, activeFile + delta));
      rove(els.files, activeFile);
      focusRow(els.files, rows[activeFile]);
      return;
    }
    focusList(entries.length ? "files" : "roots");
  }

  function shortcutsOpen() {
    if (!els.shortcuts || !els.shortcuts.hidden) return;
    if (doc.body.dataset.mode !== "launcher") return;
    shortcutsReturn = doc.activeElement;
    els.shortcuts.hidden = false;
    els.shortcutsClose?.focus();
  }

  function shortcutsClose() {
    if (!els.shortcuts || els.shortcuts.hidden) return;
    els.shortcuts.hidden = true;
    const back = shortcutsReturn;
    shortcutsReturn = null;
    if (back && typeof back.focus === "function") back.focus();
    else canvas?.focus?.();
  }

  function onKeyDown(event) {
    stopRowScroll();
    if (doc.querySelector("dialog[open]")) return;
    // The shortcuts sheet is modal: Escape closes it and nothing else in the
    // home sees a key while it is open.
    if (els.shortcuts && !els.shortcuts.hidden) {
      if (event.key === "Tab") event.preventDefault();
      if (event.key === "Escape") {
        event.preventDefault();
        shortcutsClose();
      }
      return;
    }
    if (event.defaultPrevented || event.ctrlKey || event.altKey || event.metaKey) return;
    if (doc.body.dataset.mode !== "launcher") return;
    if (!find("#menu").hidden || !find("#pending").hidden) return;
    if (!find("#launcher-settings").hidden || !find("#controller-test").hidden) return;
    if (event.key === "?") {
      event.preventDefault();
      shortcutsOpen();
      return;
    }
    const target = event.target;
    if (target && (target.tagName === "INPUT" || target.tagName === "SELECT"
        || target.tagName === "TEXTAREA" || target.isContentEditable)) return;
    if (event.key.startsWith("Arrow")) {
      event.preventDefault();
      handlePad(event.key.slice(5).toLowerCase());
      return;
    }
    if (["PageUp", "PageDown"].includes(event.key)) {
      event.preventDefault();
      handlePad(event.key === "PageUp" ? "pageUp" : "pageDown");
      return;
    }
    if (event.key === "Home" || event.key === "End") {
      if (els.recents.contains(doc.activeElement)) {
        event.preventDefault();
        const cards = [...els.recents.querySelectorAll("[data-game-system]")].filter(card => card.offsetWidth);
        (event.key === "Home" ? cards[0] : cards.at(-1))?.focus();
        return;
      }
    }
    if (event.key === "Home") {
      event.preventDefault();
      const list = listOf(doc.activeElement);
      if (list === "roots") activeRoot = 0;
      if (list === "files") activeFile = 0;
      focusList(list ?? "files");
    } else if (event.key === "End") {
      event.preventDefault();
      const list = listOf(doc.activeElement);
      if (list === "roots") activeRoot = els.roots.querySelectorAll(".home-row").length - 1;
      if (list === "files") activeFile = els.files.querySelectorAll(".home-row").length - 1;
      focusList(list ?? "files");
    } else if (event.key === "Backspace" && !els.folders.hidden) {
      event.preventDefault();
      goUp();
    }
  }

  function onFocusIn(event) {
    const target = event.target;
    if (els.recents.contains(target)) recentFocus = target;
    if (els.files.contains(target) && target.matches?.(".home-row")) {
      activeFile = [...els.files.querySelectorAll(".home-row")].indexOf(target);
      rove(els.files, activeFile);
      return;
    }
    if (els.roots.contains(target) && target.matches?.(".home-row")) {
      activeRoot = [...els.roots.querySelectorAll(".home-row")].indexOf(target);
      rove(els.roots, activeRoot);
    }
  }

  function adjacentFilter(choices, active, direction) {
    const center = active.offsetLeft + active.offsetWidth / 2;
    let closest;
    let rowDistance = Infinity;
    let columnDistance = Infinity;
    for (const button of choices) {
      const row = (button.offsetTop - active.offsetTop) * direction;
      if (row <= 0 || row > rowDistance) continue;
      const column = Math.abs(button.offsetLeft + button.offsetWidth / 2 - center);
      if (row === rowDistance && column >= columnDistance) continue;
      closest = button;
      rowDistance = row;
      columnDistance = column;
    }
    return closest;
  }

  function navigateRecents(action, active) {
    const tools = els.tools.filter(button => !button.hidden);
    const tool = tools.indexOf(active);
    const grid = els.recents.classList.contains("all-games");
    const filters = find("#recents-filters");
    const discover = find("#discover-games");
    const shuffle = find("#shuffle-picks");
    if (active === shuffle) {
      if (action === "down") (filters.querySelector('[aria-pressed="true"]') ?? els.recents.querySelector(".recents-item") ?? els.done).focus();
      if (action === "right" && grid) els.done.focus();
      return;
    }
    if (grid && filters.contains(active)) {
      const choices = [...filters.querySelectorAll("button:enabled")];
      const index = choices.indexOf(active);
      if (action === "up" || action === "down") {
        const next = adjacentFilter(choices, active, action === "up" ? -1 : 1);
        if (next) next.focus();
        else if (action === "up") els.done.focus();
        else focusList("recents");
      }
      else if (action === "left" || action === "right") {
        const next = index + (action === "left" ? -1 : 1);
        (choices[next] ?? els.done).focus();
      }
      return;
    }
    if (active === find("#first-game") || active === find("#first-folder")) {
      if (action === "left" || action === "right") find(action === "left" ? "#first-game" : "#first-folder").focus();
      else if (action === "down") find("#home-open").focus();
      return;
    }
    if (active === discover) {
      if (action === "up") (find("#recents-more .recents-item")?.offsetWidth
        ? find("#recents-more .recents-item") : find("#home-open")).focus();
      else if (action === "down") find("#home-folders").focus();
      else if (action === "left") {
        const games = [...els.recents.querySelectorAll("[data-game-system]")];
        games.filter(button => button.offsetWidth).at(-1)?.focus();
      }
      return;
    }
    if (tool !== -1) {
      if (action === "left") tools[Math.max(0, tool - 1)].focus();
      if (action === "right") tools[Math.min(tools.length - 1, tool + 1)].focus();
      if (action === "up" || action === "back") focusList("recents");
      return;
    }
    const cards = [...els.recents.querySelectorAll(".recents-item")].filter(card => card.offsetWidth);
    const index = cards.indexOf(active);
    if (index < 0) {
      if (action === "down" && !grid) find("#home-folders").focus();
      else focusList("recents");
      return;
    }
    if (grid && (action === "pageUp" || action === "pageDown")) {
      const columns = cards.filter(card => card.offsetTop === cards[0].offsetTop).length;
      const rowHeight = cards[columns]?.offsetTop - cards[0].offsetTop;
      const rows = rowHeight > 0 ? Math.max(1, Math.floor(els.recents.clientHeight / rowHeight)) : 1;
      const lastRow = Math.floor((cards.length - 1) / columns);
      const targetRow = Math.max(0, Math.min(lastRow, Math.floor(index / columns) + (action === "pageUp" ? -rows : rows)));
      const target = cards[Math.min(cards.length - 1, targetRow * columns + index % columns)];
      target.focus();
      target.scrollIntoView({ block: "nearest" });
    } else if (action === "left" || action === "right") {
      const next = index + (action === "left" ? -1 : 1);
      cards[grid ? next : (next + cards.length) % cards.length]?.focus();
    } else if (grid) {
      const columns = cards.filter(card => card.offsetTop === cards[0].offsetTop).length;
      if (action === "up") (cards[index - columns] ?? filters.querySelector('[aria-pressed="true"]') ?? els.done).focus();
      if (action === "down") cards[Math.min(index + columns, cards.length - 1)].focus();
    } else if (action === "down") {
      (active.closest("#recents-more") && !discover.hidden ? discover : find("#home-folders")).focus();
    }
  }

  function handlePad(action) {
    if (doc.body.dataset.mode !== "launcher") return;
    if (!find("#menu").hidden || !find("#pending").hidden) return;
    if (els.shortcuts && !els.shortcuts.hidden) {
      if (action === "back" || action === "confirm" || action === "home") shortcutsClose();
      return;
    }
    if (picker.open) return navigatePicker(action);
    const active = doc.activeElement;
    const list = listOf(active);
    const browsing = !els.folders.hidden;
    const pausedCard = els.recents.querySelector("[data-active-game]");
    if (action === "back" && !browsing && pausedCard && els.done.closest("[hidden]")) return pausedCard.click();
    if (action === "back" && !els.done.closest("[hidden]")) {
      if (browsing && folderId) goUp();
      else els.done.click();
      return;
    }
    if (action === "confirm" && active?.matches("button")) {
      active.click();
      return;
    }
    const actions = [els.browseFiles, els.addFolder, els.removeFolder].filter(button => !button.hidden);
    if (action === "initial" || active === els.done) {
      if (active === els.done && !browsing && els.recents.classList.contains("all-games") && action === "left") {
        (find("#shuffle-picks:not([hidden]):enabled") ?? find('#recents-filters [aria-pressed="true"]'))?.focus();
        return;
      }
      if (!browsing && !els.recents.classList.contains("all-games") && pausedCard) return pausedCard.focus();
      if (active === els.done && action === "left" && browsing) {
        (actions.at(-1) ?? els.addFolderEmpty).focus();
        return;
      }
      if (active === els.done && action !== "down" && action !== "initial") return;
      if (!browsing && !find("#shuffle-picks").hidden && !els.recents.querySelector("[data-game-system]")) return els.done.focus();
      if (!browsing) focusList("recents");
      else if (entries.length) focusList("files");
      else if (roots.length) focusList("roots");
      else (els.browseFiles.hidden ? els.addFolderEmpty : els.browseFiles).focus();
      return;
    }
    if (!browsing) return navigateRecents(action, active);
    if ((action === "pageUp" || action === "pageDown") && (list === "files" || list === "roots")) {
      const container = els[list];
      const rows = [...container.querySelectorAll(".home-row")];
      const index = rows.indexOf(active);
      if (index < 0) return;
      const direction = action === "pageUp" ? -1 : 1;
      const distance = Math.max(1, container.clientHeight - active.offsetHeight);
      const start = active.offsetTop;
      let next = index;
      while (rows[next + direction] && Math.abs(rows[next + direction].offsetTop - start) <= distance) {
        next += direction;
      }
      if (next === index && rows[next + direction]) next += direction;
      if (next !== index) moveWithin(next - index);
      return;
    }
    const actionIndex = actions.indexOf(active);
    if (actionIndex >= 0) {
      if (action === "left") actions[Math.max(0, actionIndex - 1)].focus();
      if (action === "right") (actions[actionIndex + 1] ?? els.done).focus();
      if (action === "up") els.done.focus();
      if (action === "down") {
        if (roots.length) focusList("roots");
        else els.addFolderEmpty.focus();
      }
      return;
    }
    if (action === "up" || action === "down") {
      if (action === "up" && (active === els.addFolderEmpty || (list === "roots" ? activeRoot : activeFile) === 0)) {
        els.done.focus();
      }
      else moveWithin(action === "up" ? -1 : 1);
    } else if (action === "left" && list === "roots") {
      (actions[0] ?? els.done).focus();
    } else if (action === "left" && list !== "roots") {
      if (roots.length) focusList("roots");
      else (actions[0] ?? els.addFolderEmpty).focus();
    } else if (action === "right") {
      if (list === "files" || !entries.length) els.done.focus();
      else focusList("files");
    } else if (action === "confirm") {
      handlePad("initial");
    }
  }

  function setControllerConnected(connected, label = "Controller") {
    const justConnected = connected && !controllerConnected;
    controllerConnected = Boolean(connected);
    els.controller.dataset.connected = String(controllerConnected);
    if (justConnected && !win.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      const icon = els.controller.querySelector(".controller-on");
      icon.animate([
        { transform: "scale(0.7)", opacity: 0 },
        { transform: "scale(1.3)", opacity: 1, offset: 0.45 },
        { transform: "scale(1)", opacity: 1 },
      ], { duration: 320, easing: "ease-out", pseudoElement: "::after" });
    }
    if (els.controllerText) {
      els.controllerText.textContent = controllerConnected ? t`${label} connected` : t("No controller");
      els.controller.title = els.controllerText.textContent;
    }
    if (els.shortcutsController) {
      els.shortcutsController.textContent = controllerConnected
        ? t`${label} connected.`
        : t("No controller connected. Plug one in and it is picked up.");
    }
  }

  function observeScrollPosition(list) {
    const track = list.nextElementSibling;
    function update() {
      const { clientHeight, scrollHeight, scrollTop } = list;
      track.hidden = !clientHeight || scrollHeight <= clientHeight;
      if (track.hidden) return;
      const height = Math.max(24, track.clientHeight * clientHeight / scrollHeight);
      const offset = (track.clientHeight - height) * scrollTop / (scrollHeight - clientHeight);
      track.style.setProperty("--thumb-height", height + "px");
      track.style.setProperty("--thumb-offset", offset + "px");
    }
    list.addEventListener("scroll", update, { passive: true });
    list.addEventListener("focusin", update);
    new ResizeObserver(update).observe(list);
  }

  function start() {
    if (started) return;
    started = true;
    observeScrollPosition(els.files);
    observeScrollPosition(pickerList);
    doc.addEventListener("wheel", stopRowScroll, { passive: true });
    doc.addEventListener("pointerdown", stopRowScroll, { passive: true });
    doc.addEventListener("keydown", onKeyDown);
    win.addEventListener("resize", updateConnector);
    win.addEventListener("lf:shortcuts", shortcutsOpen);
    els.shortcutsClose?.addEventListener("click", shortcutsClose);
    els.shortcuts?.querySelector("[data-shortcuts-dismiss]")
      ?.addEventListener("click", shortcutsClose);
    doc.addEventListener("focusin", onFocusIn);
    win.addEventListener("lf:home-refresh", () => { void refresh(); });
    pickerAdd.addEventListener("click", () => { if (directory) void browse(directory.id, true); });
    pickerUp.addEventListener("click", () => { if (directory?.parent) void browse(directory.parent); });
    find("#picker-cancel").addEventListener("click", () => picker.close());
    els.addFolder?.addEventListener("click", () => { void addFolder(); });
    els.addFolderEmpty?.addEventListener("click", () => { void addFolder(); });
    els.removeFolder?.addEventListener("click", () => { void removeFolder(); });
    render();
    void refresh();
  }

  return { start, refresh, handlePad, setControllerConnected, getRoots: () => roots.slice() };
}
