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
const SYSTEM_COPY = Object.freeze({ nes: "NES", a78: "Atari 7800" });
const PLAYABLE = Object.freeze({ ".nes": "nes", ".a78": "a78" });
const MAX_ENTRIES = 500;
const MAX_BYTES = 64 * 1024 * 1024;
const MAX_ROOTS = 50;
const FALLBACK_LIMIT = "This browser can't browse folders. Choose a game file, or play a recent game.";
const CONTROLLER = Object.freeze({ up: 12, down: 13, left: 14, right: 15, a: 0, b: 1 });

const rootName = value =>
  (typeof value?.name === "string" && value.name ? value.name : "Folder");
const entryName = value =>
  (typeof value?.name === "string" && value.name ? value.name : "Untitled");

// Each system this build knows wears its own mark. A system added later without
// one falls back to the cartridge, so rows and the filter still work.
export const systemGlyphName = system =>
  (system === "nes" ? "system-nes" : system === "a78" ? "system-a78" : "cartridge");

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
      system: item.system === "nes" || item.system === "a78" ? item.system : null,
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
export function createHome({ onOpenFile = null, icon = null, systems = [] } = {}) {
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
    play: find("#home-play"),
    fileLabel: find('label[for="file"]'),
    fileInput: find("#file"),
    controller: find("#home-controller"),
    controllerText: find("#home-controller-text"),
    shortcuts: find("#shortcuts"),
    shortcutsClose: find("#shortcuts-close"),
    shortcutsController: find("#shortcuts-controller"),
  };
  if (!els.roots || !els.files || !els.fileLabel) return null;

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
  let selectedEntryId = null;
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
  const selectedEntry = () => entries.find(entry => entry.id === selectedEntryId) ?? null;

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
    els.rootsNote.textContent = limited ? FALLBACK_LIMIT : "";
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
    chip("All games", null);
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
      return ENTRY_REASON_COPY[entry.reason] ?? "Not a game";
    };
    const row = entry => {
      const item = doc.createElement("li");
      const button = doc.createElement("button");
      button.type = "button";
      button.className = `home-row ${entry.kind}${entry.supported ? "" : " unsupported"}`;
      button.dataset.entryId = entry.id;
      button.dataset.kind = entry.kind;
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
      els.files.append(group(labelled ? (SYSTEM_COPY[system] ?? "Games") : null, bySystem.get(system)));
    }
    if (others.length) els.files.append(group(labelled ? "Not playable" : null, others));

    // The count is the folder's contents in one number, beside its name.
    if (els.count) {
      const games = visible.filter(entry => entry.kind === "file" && entry.supported).length;
      els.count.textContent = games === 1 ? "1 game" : `${games} games`;
      els.count.hidden = games === 0;
    }

    els.empty.hidden = visible.length > 0;
    if (!visible.length) {
      if (activeSystem) {
        els.emptyTitle.textContent = `No ${SYSTEM_COPY[activeSystem] ?? "matching"} games in this folder`;
        els.emptyNote.textContent = "Choose All games to see every game.";
        els.addFolderEmpty.hidden = true;
      } else if (!rootId) {
        els.emptyTitle.textContent = "No games yet";
        els.emptyNote.textContent = "Add a folder to see its games here.";
        els.addFolderEmpty.hidden = false;
      } else {
        els.emptyTitle.textContent = "No games in this folder";
        els.emptyNote.textContent = "This folder has no games or folders.";
        els.addFolderEmpty.hidden = true;
      }
    }
  }

  // The selection is a supported file that is focused. It moves the single
  // amber primary from the file picker to the Play action, so exactly one filled
  // amber control is visible at a time.
  function renderSelection() {
    const selected = selectedEntry();
    for (const row of els.files.querySelectorAll(".home-row")) {
      row.classList.toggle("is-selected", row.dataset.entryId === selected?.id);
    }
    els.play.hidden = !selected;
    els.play.classList.toggle("primary", Boolean(selected));
    els.play.setAttribute("aria-label", selected ? `Play ${selected.name}` : "Play");
    els.fileLabel.classList.toggle("primary", !selected);

  }

  function render() {
    renderRoots();
    renderBreadcrumb();
    renderSystemsFilter();
    renderFiles();
    renderSelection();
    updateConnector();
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
        setNote(reasonCopy(answer?.reason));
        render();
        return;
      }
      breadcrumb = sanitizeBreadcrumb(answer.breadcrumb);
      if (!breadcrumb.length) breadcrumb = [{ id: rootId, name: rootName(roots.find(r => r.id === rootId)) }];
      entries = sortEntries(sanitizeEntries(answer.entries));
      truncated = answer.truncated === true;
      if (!entries.some(entry => entry.id === selectedEntryId)) selectedEntryId = null;
      activeFile = Math.min(activeFile, Math.max(0, entries.length - 1));
      render();
      if (truncated) setNote("This folder has more files than the list can show.");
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
      setNote(reasonCopy("unreadable"));
    }
    if (gen !== generation) return;
    await Promise.all(collected
      .filter(entry => entry.candidate)
      .map(async entry => {
        try {
          const file = await entry.candidate.getFile();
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
    entries = sortEntries(collected);
    truncated = collected.length > entries.length || truncated;
    if (!entries.some(entry => entry.id === selectedEntryId)) selectedEntryId = null;
    activeFile = Math.min(activeFile, Math.max(0, entries.length - 1));
    render();
  }

  async function selectRoot(id) {
    if (id === rootId && folderId === null) return;
    rootId = id;
    folderId = null;
    selectedEntryId = null;
    activeFile = 0;
    setNote("");
    await loadListing(++generation);
  }

  async function openFolderId(id) {
    if (id === folderId) return;
    folderId = id;
    selectedEntryId = null;
    activeFile = 0;
    setNote("");
    await loadListing(++generation);
  }

  async function openFolder(entry) {
    if (entry.kind !== "folder") return;
    await openFolderId(entry.id);
  }

  async function openEntry(entry) {
    if (entry.kind !== "file" || !entry.supported) {
      setNote(reasonCopy(entry.reason ?? "unsupported"));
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
        setNote(reasonCopy(answer?.reason));
        if (answer?.reason === "missing" || answer?.reason === "changed") {
          await loadListing(++generation);
        }
      }
      return;
    }
    const record = fallback.files.get(entry.id);
    if (!record) {
      setNote(reasonCopy("missing"));
      return;
    }
    try {
      const file = await record.handle.getFile();
      if (file.size === 0) {
        setNote(reasonCopy("empty"));
        return;
      }
      if (file.size > MAX_BYTES) {
        setNote(reasonCopy("too-large"));
        return;
      }
      if (typeof onOpenFile === "function") onOpenFile(file);
    } catch {
      setNote(reasonCopy("unreadable"));
    }
  }

  async function activate(entry) {
    if (entry.kind === "folder") {
      await openFolder(entry);
      return;
    }
    await openEntry(entry);
  }

  async function addFolder() {
    const bridge = bridgeNow();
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
      if (answer?.ok === false) setNote(reasonCopy(answer.reason));
      await refresh();
      return;
    }

    if (hasDirectoryPicker()) {
      let handle;
      try {
        handle = await win.showDirectoryPicker({ mode: "read" });
      } catch (error) {
        if (error?.name !== "AbortError") setNote("That folder could not be opened.");
        return;
      }
      if (!handle || handle.kind !== "directory") {
        setNote(reasonCopy("not-folder"));
        return;
      }
      if (fallback.roots.some(root => root.handle === handle)) {
        setNote(reasonCopy("duplicate"));
        return;
      }
      if (fallback.roots.length >= MAX_ROOTS) {
        setNote(reasonCopy("limit"));
        return;
      }
      const name = typeof handle.name === "string" && handle.name ? handle.name : "Folder";
      const id = fallbackId([name, String(fallback.counter++)]);
      fallback.roots.push({ id, name, handle });
      rootId = id;
      folderId = null;
      setNote("");
      await refresh();
      return;
    }

    setNote(FALLBACK_LIMIT);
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
      if (answer?.ok === false) setNote(reasonCopy(answer.reason));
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

  function focusList(name) {
    if (name === "roots") {
      rove(els.roots, activeRoot);
      const rows = els.roots.querySelectorAll(".home-row");
      (rows[activeRoot] ?? rows[0])?.focus();
      return;
    }
    if (name === "recents") {
      find("#recents-list .recents-item")?.focus();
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

  function moveWithin(delta) {
    const list = listOf(doc.activeElement);
    if (list === "roots") {
      const rows = [...els.roots.querySelectorAll(".home-row")];
      activeRoot = Math.max(0, Math.min(rows.length - 1, activeRoot + delta));
      rove(els.roots, activeRoot);
      rows[activeRoot]?.focus();
      return;
    }
    if (list === "files") {
      const rows = [...els.files.querySelectorAll(".home-row")];
      activeFile = Math.max(0, Math.min(rows.length - 1, activeFile + delta));
      rove(els.files, activeFile);
      rows[activeFile]?.focus();
      return;
    }
    if (list === "recents") {
      const rows = [...(find("#recents-list")?.querySelectorAll(".recents-item") ?? [])];
      const index = rows.indexOf(doc.activeElement);
      rows[Math.max(0, Math.min(rows.length - 1, index + delta))]?.focus();
      return;
    }
    focusList(entries.length ? "files" : "roots");
  }

  function moveColumn(direction) {
    const list = listOf(doc.activeElement);
    if (list === "roots") {
      focusList("files");
    } else if (list === "files") {
      focusList("roots");
    } else if (list === "recents") {
      focusList(direction > 0 ? "files" : "roots");
    } else {
      focusList(direction > 0 ? "files" : "roots");
    }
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
    // The shortcuts sheet is modal: Escape closes it and nothing else in the
    // home sees a key while it is open.
    if (els.shortcuts && !els.shortcuts.hidden) {
      if (event.key === "Escape") {
        event.preventDefault();
        shortcutsClose();
      }
      return;
    }
    if (event.defaultPrevented || event.ctrlKey || event.altKey || event.metaKey) return;
    if (doc.body.dataset.mode !== "launcher") return;
    if (!find("#menu").hidden || !find("#pending").hidden) return;
    if (event.key === "?") {
      event.preventDefault();
      shortcutsOpen();
      return;
    }
    const target = event.target;
    if (target && (target.tagName === "INPUT" || target.tagName === "SELECT"
        || target.tagName === "TEXTAREA" || target.isContentEditable)) return;
    if (event.key === "ArrowDown") {
      event.preventDefault();
      moveWithin(1);
    } else if (event.key === "ArrowUp") {
      event.preventDefault();
      moveWithin(-1);
    } else if (event.key === "ArrowRight") {
      event.preventDefault();
      moveColumn(1);
    } else if (event.key === "ArrowLeft") {
      event.preventDefault();
      moveColumn(-1);
    } else if (event.key === "Home") {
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
    } else if (event.key === "Backspace") {
      event.preventDefault();
      goUp();
    }
  }

  function onFocusIn(event) {
    const target = event.target;
    if (target === els.play) return;
    if (els.files.contains(target) && target.matches?.(".home-row")) {
      activeFile = [...els.files.querySelectorAll(".home-row")].indexOf(target);
      rove(els.files, activeFile);
      const entry = entries.find(item => item.id === target.dataset.entryId);
      selectedEntryId = entry?.kind === "file" && entry.supported ? entry.id : null;
      renderSelection();
      return;
    }
    if (els.roots.contains(target) && target.matches?.(".home-row")) {
      activeRoot = [...els.roots.querySelectorAll(".home-row")].indexOf(target);
      rove(els.roots, activeRoot);
      selectedEntryId = null;
      renderSelection();
      return;
    }
    selectedEntryId = null;
    renderSelection();
  }

  // The page polls the standard pad; it hands the same pad here so the home and
  // the menu share one poll. Edge-triggered: one press moves one row.
  const held = { up: false, down: false, left: false, right: false, a: false, b: false };
  function readPad(pad) {
    if (!pad) return { up: false, down: false, left: false, right: false, a: false, b: false };
    const button = index => Boolean(pad.buttons?.[index]?.pressed);
    const axisX = Number(pad.axes?.[0] ?? 0);
    const axisY = Number(pad.axes?.[1] ?? 0);
    return {
      up: button(CONTROLLER.up) || axisY < -0.5,
      down: button(CONTROLLER.down) || axisY > 0.5,
      left: button(CONTROLLER.left) || axisX < -0.5,
      right: button(CONTROLLER.right) || axisX > 0.5,
      a: button(CONTROLLER.a),
      b: button(CONTROLLER.b),
    };
  }

  function handlePad(pad) {
    if (doc.body.dataset.mode !== "launcher") return;
    if (!find("#menu").hidden || !find("#pending").hidden) return;
    const now = readPad(pad);
    const pressed = key => now[key] && !held[key];
    if (pressed("up")) moveWithin(-1);
    if (pressed("down")) moveWithin(1);
    if (pressed("left")) moveColumn(-1);
    if (pressed("right")) moveColumn(1);
    if (pressed("a")) {
      const active = doc.activeElement;
      // A activates the focused home control. With nothing focused (or the
      // hidden file input focused), it enters the list instead of opening the
      // file picker.
      if (active?.matches?.(".home-row, .home-crumb, .recents-item, #home-add-folder, #home-add-folder-empty, #home-remove-folder, #home-play")) {
        active.click();
      } else {
        focusList(entries.length ? "files" : "roots");
      }
    }
    if (pressed("b")) goUp();
    Object.assign(held, now);
  }

  function setControllerConnected(connected) {
    controllerConnected = Boolean(connected);
    els.controller.dataset.connected = String(controllerConnected);
    if (els.controllerText) {
      els.controllerText.textContent = controllerConnected ? "Controller connected" : "No controller";
    }
    if (els.shortcutsController) {
      els.shortcutsController.textContent = controllerConnected
        ? "Controller connected."
        : "No controller connected. Plug one in and it is picked up.";
    }
  }

  function start() {
    if (started) return;
    started = true;
    doc.addEventListener("keydown", onKeyDown);
    win.addEventListener("resize", updateConnector);
    win.addEventListener("lf:shortcuts", shortcutsOpen);
    els.shortcutsClose?.addEventListener("click", shortcutsClose);
    els.shortcuts?.querySelector("[data-shortcuts-dismiss]")
      ?.addEventListener("click", shortcutsClose);
    doc.addEventListener("focusin", onFocusIn);
    win.addEventListener("lf:home-refresh", () => { void refresh(); });
    els.addFolder?.addEventListener("click", () => { void addFolder(); });
    els.addFolderEmpty?.addEventListener("click", () => { void addFolder(); });
    els.removeFolder?.addEventListener("click", () => { void removeFolder(); });
    els.play?.addEventListener("click", () => {
      const entry = selectedEntry();
      if (entry) void openEntry(entry);
    });
    setControllerConnected(false);
    render();
    void refresh();
  }

  return { start, refresh, handlePad, setControllerConnected, getRoots: () => roots.slice() };
}
