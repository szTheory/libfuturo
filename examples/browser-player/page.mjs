// SPDX-License-Identifier: Apache-2.0
// The page owns all visible text, the file pickers, console controls, save
// controls, the in-game menu and fullscreen. It never renders the chosen
// file's name or path. boot.mjs imports this module and calls start() with the
// player module, the save-size check and the manifest names, so nothing is
// imported statically.
export function start({ createPlayer, createRecents, createStateStore, createHome, stateRules, importSizeMatches, files, icons = null }) {
const find = selector => document.querySelector(selector);
const input = find("#file");
const status = find("#status");
const launcher = find(".launcher");
const stage = find(".stage");
const rail = find(".rail");
const screenBox = find(".screen");
const refusal = find("#refusal");
const refusalText = find("#refusal-text");
const refusalChoose = find("#refusal-choose");
const deck = find(".deck");
const gameLabel = find("#game-label");
const railMeta = find("#rail-meta");
const recentsBox = find("#recents");
const recentsList = find("#recents-list");
const recentsNote = find("#recents-note");
const homeRecentsEmpty = find("#home-recents-empty");
const saveLine = find("#save");
const saveOptionsButton = find("#save-options");
const savePanel = find("#save-panel");
const history = find("#history");
const pending = find("#pending");
const importFile = find("#import-file");
const exportButton = find("#export");
const importButton = find("#import");
const deleteButton = find("#delete-save");
const canvas = find("#screen");

// Host contract state. Declared here so a state callback can announce a
// capability change before the command surface below is reached.
const CONTRACT_VERSION = 1;
// A retried command must not write twice. A key lives for this page's lifetime;
// a host reuses one only for a retry of the same intent.
const commandResults = new Map();
// Snapshot support belongs to the loaded machine. It is probed once per load
// and cached until the next; the probe reads the machine and changes nothing.
let snapshotSupport = null;
let loadedProvenance = null;
let loadedSize = null;

// Icons arrive as a module like everything else. The controls name their glyph
// in markup and get it before the home renders; rows built at runtime ask for
// one directly. Without the module the page still works, text only.
const glyph = name => (typeof icons?.icon === "function" ? icons.icon(name, document) : null);
if (typeof icons?.applyIcons === "function") icons.applyIcons(document);

// The page moves focus to the picture after most actions, so :focus-visible
// would leave a ring around the game while it plays. The ring is drawn only
// when focus arrives from keyboard navigation, and it clears on the first game
// key so a keyboard player does not stare at a frame.
let keyboardNavigation = false;
const setCanvasRing = on => {
  document.body.dataset.canvasFocus = on ? "keyboard" : "pointer";
};
setCanvasRing(false);
window.addEventListener("keydown", event => {
  if (event.key === "Tab") {
    keyboardNavigation = true;
    return;
  }
  if (keyboardNavigation && document.activeElement === canvas) {
    keyboardNavigation = false;
    setCanvasRing(false);
  }
}, true);
window.addEventListener("pointerdown", () => {
  keyboardNavigation = false;
  setCanvasRing(false);
}, true);
canvas.addEventListener("focus", () => setCanvasRing(keyboardNavigation));
canvas.addEventListener("blur", () => setCanvasRing(false));

// The chrome returns the moment the player reaches for it.
document.body.dataset.chrome = "shown";
window.addEventListener("pointermove", () => {
  if (isLoaded()) showChrome();
}, { passive: true });
rail.addEventListener("focusin", () => holdChrome());
deck.addEventListener("focusin", () => holdChrome());
rail.addEventListener("focusout", () => showChrome());
deck.addEventListener("focusout", () => showChrome());
const highScoreNote = find("#high-score");
const audioNotice = find("#audio-notice");
const helpLine = find("#help-line");
const menu = find("#menu");
const menuSheet = find(".menu-sheet");
const menuResume = find("#menu-resume");
const menuSaveState = find("#menu-save-state");
const menuTitle = find("#menu-title");
const menuSession = find("#menu-session");
const menuGameMark = find("#menu-game-mark");
const menuGameMeta = find("#menu-game-meta");
const menuPreview = find("#menu-preview");
const menuRestoreState = find("#menu-restore-state");
const stateList = find("#state-list");
const stateNote = find("#state-note");
const menuLauncher = find("#menu-launcher");
const menuViews = {
  tiles: find("#menu-view-tiles"),
  settings: find("#menu-view-settings"),
  controls: find("#menu-view-controls"),
};
const menuSettingsTile = find("#menu-settings");
const menuControlsTile = find("#menu-controls");
const menuSettingsBack = find("#menu-settings-back");
const menuControlsBack = find("#menu-controls-back");
let menuView = "tiles";
const menuControlsText = find("#menu-controls-text");
const menuController = find("#menu-controller");
const regionSelect = find("#region");
const regionHint = find("#region-hint");
const saveKey = find("#savekey");
const saveKeyHint = find("#savekey-hint");
const groups = {
  select: find("#select-group"),
  difficulty: find("#difficulty-group"),
  region: find("#region-group"),
  savekey: find("#savekey-group"),
};
const buttons = {
  pause: find("#pause"), reset: find("#reset"), mute: find("#mute"),
  sharp: find("#sharp"), fullscreen: find("#fullscreen"), sound: find("#sound"),
  open: find("#open"),
  select: find("#select"),
  leftDifficulty: find("#left-difficulty"),
  rightDifficulty: find("#right-difficulty"),
};
// The page names the system in the rail, not the title. The title is the
// product (WR-06): a refused cartridge names neither system.
const TITLE = "FuturoPlayer";
const NEUTRAL_SCREEN_LABEL = "Game screen";
const SCREEN_LABELS = {
  a78: "Atari 7800 game screen",
  nes: "NES game screen",
};
// The 1x picture each system can need in CSS pixels: the wider of its TV shape
// and Sharp pixels. The box never forces the page wider than the viewport.
const SCREEN_MINIMUM = {
  a78: {
    ntsc: { width: 320, height: 242 }, // 320 sharp; TV shape is 274 wide
    pal: { width: 333, height: 292 }, // 333 TV shape; sharp is 320 wide
  },
  nes: { width: 293, height: 240 }, // 293 TV shape; sharp is 256 wide
};
const HELP = {
  a78: "Arrows move. Z or Space: button 1. X: button 2. Enter: Reset. Right Shift: Select. P: Pause. M: Mute. Esc: Menu. A standard game controller also works.",
  nes: "Arrows move. Z or Space: A. X: B. Enter: Start. Right Shift: Select. P: Pause. M: Mute. Esc: Menu. A standard game controller also works.",
};
// The module reports a save state and notice; the page owns the wording.
const SAVE_STATE_COPY = {
  refused: "This save is damaged or incompatible. Saving is off; you can delete it or keep playing.",
  busy: "Saves are off in this tab because another tab is playing this game.",
  unavailable: "Saves aren't available in this browser. You can keep playing.",
  conflict: "Another tab changed this save. Saving is off in this tab; reload to continue.",
  restored: "Restored your saved game.",
  deleted: "Stored save deleted. Saving is off for this game.",
};
const STORED_SAVE_STATES = new Set(["restored", "refused", "conflict"]);
// A save state is explicit and per game. A restore that cannot match the live
// game, build or profile is refused with its own reason; the menu stays open and
// the machine is untouched.
const STATE_REFUSAL_COPY = {
  game: "Saved for a different game.",
  build: "Saved by a different build.",
  profile: "Saved with a different game setting.",
  extent: "Saved by a different build.",
  payload: "This state is damaged.",
  digest: "This state is damaged.",
  unavailable: "Save states aren't available in this browser.",
};
const PULSE_MS = 120; // an assistive-technology activation has no hold
const BEZEL = 12; // the frame's 6 px padding on each side; no border when loaded
let fileName = ""; // the export download name only; never displayed
let systemName = "a78"; // until a loaded game says otherwise
let regionName = "ntsc"; // the loaded game's region, for the screen minimum
let latest = { state: "idle", muted: false };
let reloading = false; // keeps the Reloading copy visible until the load settles
let player = null;
let historyKey = null;
let menuOpen = false; // the explicit state, so the fade never lies to the rail
let menuPaused = false; // the menu paused a running game and should resume it
let saveOptionsOpen = false;
let previousState = "idle";
// Recents: the browser store is the fallback; the desktop shell answers with a
// names-only list and ids, which replaces it. A shell entry has an id; a
// browser entry does not, so the click behaviour follows the entry shape.
let recentsStore = null;
let recentsItems = [];
let recentsSource = "browser";
let recordPending = Promise.resolve();
let pendingRecord = false;
// Controller state is quiet: one line in the rail and one in the menu. The
// keyboard and assistive-technology paths stay complete either way.
let controllerConnected = false;
// Save states: the store is optional (a browser without IndexedDB keeps the
// menu honest), the identity comes from the last successful load, and the list
// is rebuilt only when it changes so a status line never steals focus.
let stateStore = null;
let stateIdentity = null;
let stateItems = [];
let stateListOpen = false;

// The home surface is optional: a page built without the module keeps the
// single file picker. It owns only names, opaque ids and enums; the page never
// receives a path.
const home = typeof createHome === "function"
  ? createHome({
    onOpenFile: file => { void openChosenFile(file); },
    icon: icons?.icon ?? null,
    systems: Object.keys(files ?? {}).filter(key => files[key]?.module),
  })
  : null;

const isLoaded = () => latest.state === "playing" || latest.state === "paused"
  || latest.state === "suspended";

// The machine's label and its own mark, shared by the rail, the recents rows
// and the host contract.
const systemLabelOf = system => (system === "nes" ? "NES" : system === "a78" ? "Atari 7800" : "Game");
const systemGlyph = system => (system === "nes" ? "system-nes" : system === "a78" ? "system-a78" : "cartridge");

// Once a game runs, the picture is the page: the rail and the deck float over
// it and step out of the way. They come back on pointer movement, on focus, and
// whenever the game is not simply playing (paused, refused, menu open).
const CHROME_IDLE_MS = 2500;
let chromeTimer = 0;
function setChrome(shown) {
  const value = shown ? "shown" : "hidden";
  if (document.body.dataset.chrome !== value) document.body.dataset.chrome = value;
}
function hideChromeIfIdle() {
  if (!isLoaded() || menuOpen || latest.state !== "playing") return;
  if (rail.contains(document.activeElement) || deck.contains(document.activeElement)) return;
  setChrome(false);
}
function showChrome({ hold = false } = {}) {
  setChrome(true);
  clearTimeout(chromeTimer);
  if (!hold) chromeTimer = setTimeout(hideChromeIfIdle, CHROME_IDLE_MS);
}
const holdChrome = () => showChrome({ hold: true });

function message({ state, code, detail, audioBlocked, system }) {
  if (state === "loading") return "Loading game...";
  if (state === "playing") {
    if (audioBlocked) return "Playing without sound. Select Turn on sound.";
    return (system ?? systemName) === "nes"
      ? "Playing your NES game."
      : "Playing your Atari 7800 game.";
  }
  if (state === "paused") return "Paused. Select Resume to continue.";
  if (state === "suspended") return "Paused while you are away.";
  // The idle launcher says nothing: the file action is right there.
  if (state !== "error") return "";
  if (code === "unsupported") {
    return `This cartridge is not supported: ${detail}. Choose another .nes, .a78 or .bin file.`;
  }
  if (detail === "startup") return "The player could not start. Reload the page.";
  if (detail === "stopped") {
    return "The game stopped unexpectedly. Choose a file to start again.";
  }
  return "This file is not a game that can be loaded. Choose another .nes, .a78 or .bin file.";
}

// A game-load failure is announced on the status line and shown where the
// picture would be, with the next action beneath it.
function showError(text) {
  status.textContent = text;
  status.setAttribute("role", "alert");
  status.classList.add("error");
  refusalText.textContent = text;
}

// A save-file problem keeps the game loaded, so it belongs in the save line.
function showSaveError(text) {
  saveLine.textContent = text;
  saveLine.classList.add("error");
  saveLine.setAttribute("role", "alert");
}

function showReloading() {
  reloading = true;
  status.textContent = "Reloading game...";
  status.setAttribute("role", "status");
  status.classList.remove("error");
}

function noneCopy(update) {
  // The player does not need to know which chip is missing, only that their
  // progress will not be kept.
  return "This game doesn't save your progress.";
}

function saveText(update) {
  if (update.saveState === "none") return noneCopy(update);
  // A terminal verdict outranks the transient status. "restored" is an
  // acknowledgement, so a later Saving/Saved/error still replaces it.
  if (update.saveState && update.saveState !== "restored" &&
      SAVE_STATE_COPY[update.saveState]) {
    return SAVE_STATE_COPY[update.saveState];
  }
  if (update.saveStatus === "saving") return "Saving...";
  if (update.saveNotice) return update.saveNotice;
  if (update.saveStatus === "saved") return "Saved";
  if (update.saveStatus === "error") return "Couldn't save";
  if (update.saveState === "restored") return SAVE_STATE_COPY.restored;
  return "";
}

function saveReady(update) {
  const loaded = update.state === "playing" || update.state === "paused"
    || update.state === "suspended";
  return loaded && (update.saveState === "fresh" || update.saveState === "restored");
}

const hasStoredSave = update => STORED_SAVE_STATES.has(update.saveState) ||
  (update.saveState === "fresh" && update.saveStatus === "saved");

function systemLabel() {
  return systemLabelOf(systemName);
}

function controllerLabel() {
  return controllerConnected ? "Controller" : "No controller";
}

// The rail meta stays quiet: the region and SaveKey for a 7800 game, then the
// controller state. The controller state is shown for both systems.
function railMetaParts(update) {
  const parts = [];
  if (systemName === "a78") {
    parts.push(regionName === "pal" ? "PAL" : "NTSC");
    const on = update.saveKey === "declared" || update.saveKey === "attached"
      || update.saveDevice === "hsc";
    parts.push(`SaveKey ${on ? "on" : "off"}`);
  }
  parts.push(controllerLabel());
  return parts;
}

function updateRailMeta(update) {
  // Separate spans, not a dot-joined string: space does the separating.
  const parts = isLoaded() ? railMetaParts(update) : [];
  railMeta.hidden = parts.length === 0;
  const text = parts.join(" ");
  if (railMeta.dataset.text === text) return;
  railMeta.dataset.text = text;
  railMeta.replaceChildren(...parts.map(part => {
    const span = document.createElement("span");
    span.textContent = part;
    return span;
  }));
}

function updateMenuController() {
  const text = controllerConnected
    ? "Controller connected. Start opens this menu."
    : "No controller connected.";
  if (menuController.textContent !== text) menuController.textContent = text;
}

// --- Recents -------------------------------------------------------------

const isShellRecents = () => recentsSource === "shell";
const shellPresent = () => document.documentElement.dataset.shell === "desktop";
const recentName = item =>
  (typeof item?.name === "string" && item.name ? item.name : "Untitled game");

// The launcher shows the names; a loaded page clears the row so a long display
// name never sits in the loaded document. A browser entry reopens the picker
// because a page cannot reopen a file it no longer holds; a shell entry opens
// by id and the path stays in the shell.
function renderRecents() {
  const visible = document.body.dataset.mode === "launcher" && recentsItems.length > 0;
  recentsBox.hidden = !visible;
  // The home rail names the empty case once; a loaded page hides the rail.
  if (homeRecentsEmpty) {
    homeRecentsEmpty.hidden = visible || document.body.dataset.mode !== "launcher";
  }
  if (!visible) {
    recentsList.replaceChildren();
    recentsNote.hidden = true;
    recentsNote.textContent = "";
    return;
  }
  recentsList.replaceChildren();
  for (const item of recentsItems) {
    const row = document.createElement("li");
    const button = document.createElement("button");
    button.type = "button";
    button.className = "button compact recents-item";
    // A recent is a row like any other: a system tile, the name, and the
    // machine at the right. The tile is the system's own mark, so a recent is
    // recognisable before its name is read; a capture could fill it later.
    const thumb = document.createElement("span");
    thumb.className = "recents-thumb";
    const mark = glyph(systemGlyph(item.system));
    if (mark) thumb.append(mark);
    const name = document.createElement("span");
    name.className = "recents-name";
    name.textContent = recentName(item);
    const meta = document.createElement("span");
    meta.className = "recents-meta";
    meta.textContent = systemLabelOf(item.system);
    button.append(thumb, name, meta);
    if (item.id) {
      button.setAttribute("aria-label", `Play ${recentName(item)}`);
      button.addEventListener("click", () => {
        window.dispatchEvent(new CustomEvent("lf:open-recent", { detail: { id: item.id } }));
      });
    } else {
      button.setAttribute("aria-label", `Choose ${recentName(item)} again`);
      button.addEventListener("click", () => input.click());
    }
    row.append(button);
    recentsList.append(row);
  }
  const note = isShellRecents()
    ? ""
    : "In the browser, choose the file again to play a recent game.";
  recentsNote.hidden = !note;
  recentsNote.textContent = note;
}

async function loadRecents() {
  if (isShellRecents() || shellPresent()) {
    window.dispatchEvent(new CustomEvent("lf:recents-request"));
    return;
  }
  if (!recentsStore) {
    recentsItems = [];
    renderRecents();
    return;
  }
  try {
    recentsItems = await recentsStore.list();
  } catch {
    recentsItems = [];
  }
  renderRecents();
}

function receiveRecents(list) {
  recentsSource = "shell";
  recentsItems = Array.isArray(list) ? list : [];
  renderRecents();
}

function showRecentsStatus(reason) {
  status.textContent = reason === "changed"
    ? "That game file has changed. Choose it again."
    : "That game file has moved or is missing. Choose it again.";
  status.setAttribute("role", "alert");
  status.classList.add("error");
}

// The browser store is a convenience; the desktop shell records its own list.
function recordRecent() {
  if (isShellRecents() || shellPresent() || !recentsStore) return;
  recordPending = recentsStore.record({ fileName, system: systemName }).catch(() => null);
}

// History is rebuilt only when its revisions change, so a status update does
// not steal focus from a button the player is about to press. The empty
// history is hidden entirely.
function renderHistory() {
  if (!player) {
    history.hidden = true;
    history.replaceChildren();
    historyKey = null;
    return;
  }
  const entries = player.listHistory();
  const key = entries.map(entry => entry.revision).join(",");
  const show = saveReady(latest) && entries.length > 0;
  history.hidden = !show;
  if (!show) {
    history.replaceChildren();
    historyKey = null;
    return;
  }
  if (key === historyKey) return;
  historyKey = key;
  history.replaceChildren();
  const title = document.createElement("h2");
  title.textContent = "Restore earlier save";
  history.append(title);
  const list = document.createElement("ul");
  for (const entry of entries) {
    const item = document.createElement("li");
    const button = document.createElement("button");
    button.type = "button";
    button.className = "button";
    button.dataset.revision = entry.revision;
    button.textContent = `Save from ${new Date(entry.committedAt).toLocaleString()}`;
    button.addEventListener("click", () => askRestore(entry, button));
    item.append(button);
    list.append(item);
  }
  history.append(list);
}

// --- Save states ---------------------------------------------------------

function stateTime(record) {
  const when = record?.capturedAt ? new Date(record.capturedAt) : null;
  return when && !Number.isNaN(when.getTime()) ? when.toLocaleString() : "an earlier time";
}

function showStateNote(text, error = false) {
  stateNote.textContent = text;
  stateNote.hidden = !text;
  stateNote.classList.toggle("error", Boolean(text) && error);
  stateNote.setAttribute("role", error ? "alert" : "status");
}

function updateRestoreDisclosure() {
  const open = stateListOpen && isLoaded();
  menuRestoreState.setAttribute("aria-expanded", String(open));
  stateList.hidden = !open;
}

// The list is rebuilt only when its rows change, so a status update never
// steals focus from the button the player is about to press. An incompatible
// state is listed with its reason instead of being hidden: the player learns
// why it cannot be restored.
function renderStateList() {
  updateRestoreDisclosure();
  if (!stateListOpen || !isLoaded()) {
    stateList.replaceChildren();
    return;
  }
  stateList.replaceChildren();
  if (!stateItems.length) {
    const empty = document.createElement("p");
    empty.className = "state-empty";
    empty.textContent = "No save states yet. Save state captures this moment.";
    stateList.append(empty);
    return;
  }
  const rules = stateRules;
  const list = document.createElement("ul");
  list.className = "state-items";
  for (const record of stateItems) {
    const item = document.createElement("li");
    item.className = "state-item";
    const compatibility = stateIdentity && rules
      ? rules.stateCompatibility(record, stateIdentity)
      : { ok: false, reason: "unavailable" };
    const restore = document.createElement("button");
    restore.type = "button";
    restore.className = "button state-restore";
    restore.dataset.slot = record.slot;
    // The quit state is one reserved slot, overwritten each time, and it says
    // where it came from.
    const label = record.slot === "auto"
      ? "Restore state from when you quit"
      : `Restore state from ${stateTime(record)}`;
    restore.textContent = label;
    const bookmark = glyph("bookmark");
    if (bookmark) restore.prepend(bookmark);
    if (compatibility.ok) {
      restore.addEventListener("click", () => { void restoreStateNow(record, restore); });
    } else {
      restore.setAttribute("aria-disabled", "true");
      restore.addEventListener("click", () => {
        showStateNote(STATE_REFUSAL_COPY[compatibility.reason] ?? STATE_REFUSAL_COPY.payload, true);
      });
    }
    const remove = document.createElement("button");
    remove.type = "button";
    remove.className = "button compact state-delete";
    remove.textContent = "Delete";
    const bin = glyph("trash");
    if (bin) remove.prepend(bin);
    remove.setAttribute("aria-label", record.slot === "auto"
      ? "Delete the state from when you quit"
      : `Delete state from ${stateTime(record)}`);
    remove.addEventListener("click", () => { void deleteStateNow(record); });
    item.append(restore, remove);
    list.append(item);
  }
  stateList.append(list);
}

async function loadStateItems() {
  stateItems = [];
  if (!stateStore || !stateIdentity) {
    renderStateList();
    return;
  }
  try {
    stateItems = await stateStore.list(stateIdentity);
  } catch {
    stateItems = [];
  }
  renderStateList();
}

async function saveStateNow() {
  if (!player || !stateStore || !stateIdentity) {
    showStateNote(STATE_REFUSAL_COPY.unavailable, true);
    return;
  }
  let captured;
  try {
    captured = await player.captureState();
  } catch {
    captured = { ok: false, code: "failed" };
  }
  if (!captured?.ok || !(captured.bytes instanceof Uint8Array)) {
    showStateNote(captured?.code === "unsupported"
      ? "Save states aren't available for this game."
      : "The state could not be captured. You can keep playing.", true);
    return;
  }
  const rules = stateRules;
  if (!rules) {
    showStateNote(STATE_REFUSAL_COPY.unavailable, true);
    return;
  }
  try {
    const record = await rules.createStateRecord({ identity: stateIdentity, bytes: captured.bytes });
    await stateStore.write(record);
    stateListOpen = true;
    showStateNote(`State saved at ${stateTime(record)}.`);
    await loadStateItems();
  } catch (error) {
    showStateNote(error?.code === "limit"
      ? "This state is too large to store."
      : "The state could not be saved in this browser.", true);
  }
}

async function restoreStateNow(record, opener) {
  const rules = stateRules;
  if (!player || !rules || !stateIdentity) {
    showStateNote(STATE_REFUSAL_COPY.unavailable, true);
    return;
  }
  const verdict = await rules.validateStateRecord(record, stateIdentity);
  if (!verdict.ok) {
    // The machine is untouched: the refusal is decided before any restore call.
    showStateNote(STATE_REFUSAL_COPY[verdict.reason] ?? STATE_REFUSAL_COPY.payload, true);
    opener?.focus();
    return;
  }
  let restored;
  try {
    restored = await player.restoreState(record.bytes);
  } catch {
    restored = { ok: false, code: "failed" };
  }
  if (!restored?.ok) {
    showStateNote("The state could not be restored. You can keep playing.", true);
    opener?.focus();
    return;
  }
  // A successful restore is the point: close the menu and continue from the
  // captured frame. The game's own save is untouched.
  closeMenu({ resume: true });
}

async function deleteStateNow(record) {
  if (!stateStore || !stateIdentity) return;
  try {
    await stateStore.delete(stateRules.stateKey(stateIdentity, record.slot));
  } catch {
    showStateNote("The state could not be deleted.", true);
    return;
  }
  showStateNote("State deleted.");
  await loadStateItems();
}


function showPending(text, label, run, {
  confirmFocus = canvas, cancelFocus = canvas, confirmClass = "button primary", onCancel = null,
} = {}) {
  pending.replaceChildren();
  const copy = document.createElement("p");
  copy.textContent = text;
  const confirm = document.createElement("button");
  confirm.type = "button";
  confirm.className = confirmClass;
  confirm.dataset.action = "confirm";
  confirm.textContent = label;
  const cancel = document.createElement("button");
  cancel.type = "button";
  cancel.className = "button";
  cancel.dataset.action = "cancel";
  cancel.textContent = "Cancel";
  const focus = target => { try { target?.focus(); } catch { canvas.focus(); } };
  confirm.addEventListener("click", async () => {
    confirm.disabled = true;
    cancel.disabled = true;
    pending.hidden = true;
    try {
      await run();
    } finally {
      pending.replaceChildren();
      focus(confirmFocus);
    }
  });
  cancel.addEventListener("click", () => {
    onCancel?.();
    pending.hidden = true;
    pending.replaceChildren();
    focus(cancelFocus);
  });
  pending.append(copy, confirm, cancel);
  pending.hidden = false;
  // The prompt is a fixed overlay; focus goes to the first action and the
  // announcement comes from role="alert" on #pending (WR-04).
  confirm.focus();
}

// A headerless .bin has no region to read, so the choice is required and has
// no default: neither action is preselected and nothing loads until one is.
function showRegionPrompt(file) {
  pending.replaceChildren();
  const copy = document.createElement("p");
  copy.textContent = "This game file has no region header. Choose the region it was made for. A wrong region runs at the wrong speed and can corrupt saved progress.";
  const choice = (value, label) => {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "button";
    button.dataset.action = value;
    button.textContent = label;
    button.addEventListener("click", () => {
      pending.hidden = true;
      pending.replaceChildren();
      void startLoad(file, { region: value, system: "a78", headerless: true });
    });
    return button;
  };
  const ntsc = choice("ntsc", "NTSC");
  const pal = choice("pal", "PAL");
  const cancel = document.createElement("button");
  cancel.type = "button";
  cancel.className = "button";
  cancel.dataset.action = "cancel";
  cancel.textContent = "Cancel";
  cancel.addEventListener("click", () => {
    pending.hidden = true;
    pending.replaceChildren();
    input.focus();
  });
  pending.append(copy, ntsc, pal, cancel);
  pending.hidden = false;
  ntsc.focus();
}

function askRestore(entry, opener) {
  const when = new Date(entry.committedAt).toLocaleString();
  showPending(
    `Restore the save from ${when}? Your current save is backed up first.`,
    "Restore",
    async () => {
      try {
        await player.restore(entry.revision);
        historyKey = null;
        renderHistory();
      } catch {
        showSaveError("The save could not be restored.");
      }
    },
    { confirmFocus: canvas, cancelFocus: opener },
  );
}

function askImport(bytes) {
  showPending(
    `Import this save for your ${systemLabel()} game? Your current save is backed up first.`,
    "Import",
    async () => {
      try {
        const result = await player.applyImport(bytes);
        if (result?.unchanged) showSaveError("That is already your saved game.");
        else {
          historyKey = null;
          renderHistory();
        }
      } catch {
        showSaveError("The save could not be imported.");
      }
    },
    { confirmFocus: canvas, cancelFocus: importButton },
  );
}

function askDelete() {
  showPending(
    `Delete the stored save for this ${systemLabel()} game? This cannot be undone.`,
    "Delete",
    async () => {
      try {
        const result = await player.deleteSave();
        historyKey = null;
        renderHistory();
        // deleteSave() emits the deleted state; only the no-row case needs
        // its own line here.
        if (!result.deleted) showSaveError("There was no stored save.");
        deleteButton.disabled = true;
      } catch {
        showSaveError("The stored save could not be deleted.");
      }
    },
    { confirmFocus: deleteButton, cancelFocus: deleteButton, confirmClass: "button danger" },
  );
}

// The chosen file's basename becomes the download name; no path or filename is
// ever stored in a save record or displayed in the page.
function exportName() {
  const base = String(fileName || "").split(/[\\/]/).pop() ?? "";
  const stem = base.replace(/\.[^.]+$/, "")
    .replace(/[\u0000-\u001f\u007f]/g, "").trim();
  const safe = stem.slice(0, 80);
  return safe ? `${safe}.sav` : "libfuturo-save.sav";
}

function exportSave() {
  const exported = player?.exportSave();
  if (!exported?.ok) {
    showSaveError(exported?.reason === "media"
      ? "The save could not be read from the game."
      : "There is no save to export.");
    return;
  }
  const blob = new Blob([exported.bytes], { type: "application/octet-stream" });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = exportName();
  document.body.append(link);
  link.click();
  link.remove();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
}

// The rail's Pause is the current primary while the menu is closed and no
// louder action (Turn on sound) is asking.
function syncPrimary() {
  const primary = isLoaded() && !menuOpen && buttons.sound.hidden;
  buttons.pause.classList.toggle("primary", primary);
}

function show(update) {
  latest = update;
  // Every state change is also a capability change a host may act on.
  hostEvent("capabilities", { capabilities: hostCapabilities() });
  // A read-only page mirror for the smoke and the measurement. The worklet port
  // is transferred to the worker, so the ring counters arrive through player
  // state instead (D-25). A repeated emit of one report is not duplicated.
  window.__ring = update.ring ?? null;
  if (update.ring) {
    const rings = window.__rings ?? (window.__rings = []);
    const last = rings.at(-1);
    if (!last || last.at !== update.ring.at || last.advances !== update.ring.advances) {
      // Two clocks sit under adjacent names here: `at` is the worklet's wall
      // clock (Date.now()) and is not a page clock, while `pageAt` is the page's
      // performance.now() and is the only page clock in the mirror. The grid
      // measurement times cadence from its own `lat.rings`, which record page
      // time; never use `at` for cadence (IN-04).
      rings.push({ pageAt: performance.now(), ...update.ring });
      if (rings.length > 4096) rings.shift();
    }
  }
  const { state, muted, audioBlocked } = update;
  const previousSystem = systemName;
  const previousRegion = regionName;
  if (update.system) systemName = update.system;
  if (update.region) regionName = update.region;
  if (systemName !== previousSystem || regionName !== previousRegion) sizeScreen();
  const loading = state === "loading";
  // A region or SaveKey change reloads without dropping back to the launcher.
  const reloadingNow = loading && reloading;
  const loaded = state === "playing" || state === "paused"
    || state === "suspended" || reloadingNow;
  const a78 = systemName === "a78";

  // The page has two layouts: the launcher before a game, and the rail around
  // the picture once one loads. A refusal takes the picture's place.
  const mode = state === "error" ? "refused" : loaded ? "loaded" : "launcher";
  const modeChanged = document.body.dataset.mode !== mode;
  if (modeChanged) document.body.dataset.mode = mode;
  // The chrome follows the game: it greets a fresh load, then steps back.
  if (modeChanged && mode === "loaded") showChrome();
  if (state !== "playing") holdChrome();
  rail.hidden = !loaded;
  screenBox.hidden = !loaded;
  refusal.hidden = state !== "error";
  deck.hidden = !loaded;
  launcher.classList.toggle("is-hidden", mode !== "launcher");
  if (modeChanged && loaded) sizeScreen();
  if (modeChanged) {
    renderRecents();
    // Returning to the home re-reads the remembered folders and listing.
    if (mode === "launcher") void home?.refresh();
  }
  // A successful first frame is the moment the game is really playable; the
  // system is known by then, so the browser store records the right machine.
  if (state === "playing" && pendingRecord) {
    pendingRecord = false;
    recordRecent();
  }

  if (state === "error") {
    reloading = false;
    showError(message(update));
    // A refusal puts the next action under the sentence, in place of the
    // picture; focus lands on it once, not on every repeated report.
    if (previousState !== "error") refusalChoose.focus();
  } else {
    // A ring report arrives several times a second, so write only when the text
    // changes: a needless textContent write churns the DOM and would look like a
    // status change to an observer.
    const text = reloadingNow ? "Reloading game..." : message(update);
    if (status.textContent !== text) status.textContent = text;
    if (!loading) reloading = false;
    status.setAttribute("role", "status");
    status.classList.remove("error");
    if (refusalText.textContent) refusalText.textContent = "";
  }
  previousState = state;

  // The save line is always visible while a game is loaded; the export, import
  // and delete row and the earlier saves sit behind the Game save disclosure.
  const saveLineText = loaded ? saveText(update) : "";
  if (saveLine.textContent !== saveLineText) saveLine.textContent = saveLineText;
  if (saveLineText) {
    saveLine.classList.remove("error");
    saveLine.setAttribute("role", "status");
  }
  const ready = saveReady(update);
  exportButton.disabled = !ready;
  importButton.disabled = !ready;
  deleteButton.disabled = !(ready || update.saveState === "refused");
  const optionsOpen = loaded && saveOptionsOpen;
  saveOptionsButton.hidden = !loaded;
  saveOptionsButton.setAttribute("aria-expanded", String(optionsOpen));
  savePanel.hidden = !optionsOpen;
  renderHistory();

  const highScoreText = !loaded ? ""
    : update.highScore === "unsupported" ? "High scores are not saved for this game."
      : update.highScore === "saved" ? "High scores are saved." : "";
  highScoreNote.hidden = !highScoreText;
  if (highScoreNote.textContent !== highScoreText) highScoreNote.textContent = highScoreText;

  gameLabel.textContent = loaded ? systemLabel() : "";
  updateRailMeta(update);

  buttons.pause.disabled = !loaded;
  buttons.reset.disabled = !loaded;
  buttons.mute.disabled = !loaded;
  buttons.fullscreen.disabled = !loaded;
  buttons.open.disabled = !loaded;
  buttons.mute.setAttribute("aria-pressed", String(Boolean(muted)));
  buttons.mute.setAttribute("aria-label", muted ? "Unmute" : "Mute");
  buttons.sharp.disabled = !loaded;
  buttons.sound.hidden = !(state === "playing" && audioBlocked);
  audioNotice.hidden = !(loaded && audioBlocked);
  helpLine.hidden = !loaded;

  // The 7800 console controls are hidden for a NES game and while nothing is
  // loaded, so no control is offered that the machine cannot use.
  const showConsole = loaded && a78;
  for (const group of Object.values(groups)) group.hidden = !showConsole;
  buttons.select.disabled = !loaded;
  buttons.leftDifficulty.disabled = !loaded;
  buttons.rightDifficulty.disabled = !loaded;
  regionSelect.disabled = !loaded;
  saveKey.disabled = !loaded || update.saveKey === "declared" || update.saveDevice === "hsc";
  buttons.leftDifficulty.textContent =
    `Left difficulty ${buttons.leftDifficulty.getAttribute("aria-pressed") === "true" ? "A" : "B"}`;
  buttons.rightDifficulty.textContent =
    `Right difficulty ${buttons.rightDifficulty.getAttribute("aria-pressed") === "true" ? "A" : "B"}`;

  if (update.saveKey) {
    saveKey.checked = update.saveKey !== "off";
    if (update.saveKey === "declared") saveKeyHint.textContent = "Declared by the cartridge.";
    else if (update.saveDevice === "hsc") {
      saveKeyHint.textContent = "This cartridge uses a high-score device.";
    } else if (update.saveKey === "attached") {
      saveKeyHint.textContent = "SaveKey is on for this game.";
    } else {
      saveKeyHint.textContent =
        "Off by default. Turn on for games that save but do not declare it.";
    }
  }

  if (update.region) {
    // The selector starts on Auto; a header choice shows Auto with its hint.
    regionSelect.value = !update.regionSource || update.regionSource === "header"
      ? "auto"
      : update.region;
    // A headerless image has no header to fall back to.
    regionSelect.options[0].disabled = update.regionSource === "prompt";
    if (update.regionSource === "header") {
      regionHint.textContent = `From cartridge: ${update.region === "pal" ? "PAL" : "NTSC"}`;
    } else if (update.regionSource === "selected") {
      regionHint.textContent = `Selected: ${update.region === "pal" ? "PAL" : "NTSC"}`;
    } else if (update.regionSource === "prompt") {
      regionHint.textContent = update.region === "pal" ? "PAL" : "NTSC";
    } else {
      regionHint.textContent = "Auto uses the cartridge header; otherwise NTSC.";
    }
  }

  document.title = TITLE;
  canvas.setAttribute("aria-label", loaded ? SCREEN_LABELS[systemName] : NEUTRAL_SCREEN_LABEL);
  menuControlsText.textContent = HELP[systemName];
  updateMenuController();
  updateRestoreDisclosure();
  syncPrimary();
}

// The frame hugs the picture's fitted aspect plus the 6 px bezel, so the black
// is a bezel around the picture and not a band across the page. The player fits
// the canvas into the frame's content box at a whole-number scale.
function sizeScreen() {
  const minimum = systemName === "a78"
    ? (SCREEN_MINIMUM.a78[regionName] ?? SCREEN_MINIMUM.a78.ntsc)
    : SCREEN_MINIMUM.nes;
  const aspect = minimum.width / minimum.height;
  const availW = stage.clientWidth;
  const availH = Math.max(0, stage.clientHeight - 16); // stage's 8 px top and bottom
  let width = availW;
  let height = BEZEL + (width - BEZEL) / aspect;
  if (height > availH) {
    height = availH;
    width = BEZEL + Math.max(0, height - BEZEL) * aspect;
  }
  screenBox.style.width = `${Math.max(0, Math.floor(width))}px`;
  screenBox.style.height = `${Math.max(0, Math.floor(height))}px`;
}

// How long this session has been open, shown in the menu header.
let sessionStartedAt = 0;

function sessionText() {
  if (!sessionStartedAt) return "";
  const total = Math.max(0, Math.floor((Date.now() - sessionStartedAt) / 1000));
  const hours = Math.floor(total / 3600);
  const minutes = Math.floor((total % 3600) / 60);
  const seconds = String(total % 60).padStart(2, "0");
  return hours > 0
    ? `Played ${hours}:${String(minutes).padStart(2, "0")}:${seconds}`
    : `Played ${minutes}:${seconds}`;
}

// One view at a time: the row, the settings, or the controls. Back returns to
// the row and focus goes to the tile that opened the view.
function showMenuView(name, { focus = true } = {}) {
  menuView = Object.hasOwn(menuViews, name) ? name : "tiles";
  for (const [key, view] of Object.entries(menuViews)) view.hidden = key !== menuView;
  menuSettingsTile.setAttribute("aria-expanded", String(menuView === "settings"));
  menuControlsTile.setAttribute("aria-expanded", String(menuView === "controls"));
  if (!focus) return;
  if (menuView === "settings") menuSettingsBack.focus();
  else if (menuView === "controls") menuControlsBack.focus();
  else menuResume.focus();
}

function backToTiles() {
  const from = menuView;
  showMenuView("tiles", { focus: false });
  (from === "settings" ? menuSettingsTile : menuControlsTile).focus();
}

// The pause screen shows the frame you will return to, so unpausing is never a
// surprise, plus the facts about the game you are in.
function drawMenuPreview() {
  if (!menuPreview) return;
  const context = menuPreview.getContext("2d");
  const width = menuPreview.width;
  const height = menuPreview.height;
  context.fillStyle = "#000";
  context.fillRect(0, 0, width, height);
  const sourceWidth = canvas.width;
  const sourceHeight = canvas.height;
  if (!sourceWidth || !sourceHeight) return;
  const scale = Math.min(width / sourceWidth, height / sourceHeight);
  const drawnWidth = Math.round(sourceWidth * scale);
  const drawnHeight = Math.round(sourceHeight * scale);
  context.imageSmoothingEnabled = false;
  context.drawImage(
    canvas,
    Math.round((width - drawnWidth) / 2),
    Math.round((height - drawnHeight) / 2),
    drawnWidth,
    drawnHeight,
  );
}

function menuGameMetaParts() {
  const parts = [systemLabelOf(systemName)];
  if (systemName === "a78") {
    parts.push(regionName === "pal" ? "PAL" : "NTSC");
    const on = latest.saveKey === "declared" || latest.saveKey === "attached"
      || latest.saveDevice === "hsc";
    parts.push(`SaveKey ${on ? "on" : "off"}`);
  }
  return parts;
}

function openMenu() {
  if (!player || !isLoaded() || menuOpen) return;
  menuOpen = true;
  menu.hidden = false;
  requestAnimationFrame(() => { if (menuOpen) menu.classList.add("is-open"); });
  menuPaused = latest.state === "playing";
  if (menuPaused) player.pause();
  syncPrimary();
  updateMenuController();
  showStateNote("");
  stateListOpen = false;
  updateRestoreDisclosure();
  renderStateList();
  void loadStateItems();
  holdChrome();
  showMenuView("tiles", { focus: false });
  drawMenuPreview();
  if (menuTitle) menuTitle.textContent = gameLabel.textContent || "Paused";
  if (menuSession) menuSession.textContent = sessionText();
  if (menuGameMark) menuGameMark.dataset.system = systemName === "a78" ? "a78" : "nes";
  if (menuGameMeta) {
    menuGameMeta.replaceChildren(...menuGameMetaParts().map(part => {
      const span = document.createElement("span");
      span.textContent = part;
      return span;
    }));
  }
  menuResume.focus();
}

function closeMenu({ resume = true } = {}) {
  if (!menuOpen) return;
  menuOpen = false;
  menu.classList.remove("is-open");
  const reduce = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;
  if (reduce) menu.hidden = true;
  // Longer than the exit transition, so the fade finishes before the overlay
  // leaves the tree; a reopen inside that window keeps it.
  else setTimeout(() => { if (!menuOpen) menu.hidden = true; }, 160);
  const shouldResume = resume && menuPaused;
  menuPaused = false;
  stateListOpen = false;
  updateRestoreDisclosure();
  if (shouldResume && player) player.resume();
  syncPrimary();
  showChrome();
  canvas.focus();
}

// Return to the launcher: the running game is torn down (its final save is
// flushed by destroy), and the next file choice builds a fresh player.
// A quit keeps a way back. If the machine can snapshot, capture one last state
// into a reserved slot; it is offered in Restore state and never loads on its
// own. A machine that cannot snapshot simply quits.
async function saveQuitState() {
  if (!player || !stateStore || !stateIdentity || !stateRules) return false;
  let captured;
  try {
    captured = await player.captureState();
  } catch {
    return false;
  }
  if (!captured?.ok || !(captured.bytes instanceof Uint8Array)) return false;
  try {
    const record = await stateRules.createStateRecord({ identity: stateIdentity, bytes: captured.bytes });
    record.slot = "auto";
    await stateStore.write(record);
    return true;
  } catch {
    return false;
  }
}

async function returnToLauncher() {
  closeMenu({ resume: false });
  await saveQuitState();
  try { player?.destroy(); } catch { /* already gone */ }
  player = null;
  latest = { state: "idle", muted: false };
  previousState = "idle";
  systemName = "a78";
  regionName = "ntsc";
  fileName = "";
  historyKey = null;
  saveOptionsOpen = false;
  reloading = false;
  document.body.dataset.mode = "launcher";
  rail.hidden = true;
  screenBox.hidden = true;
  refusal.hidden = true;
  deck.hidden = true;
  launcher.classList.remove("is-hidden");
  savePanel.hidden = true;
  saveOptionsButton.setAttribute("aria-expanded", "false");
  saveLine.textContent = "";
  saveLine.classList.remove("error");
  highScoreNote.hidden = true;
  audioNotice.hidden = true;
  menu.hidden = true;
  menuOpen = false;
  stateIdentity = null;
  stateItems = [];
  stateListOpen = false;
  showStateNote("");
  updateRestoreDisclosure();
  window.__state = { identity: null, store: Boolean(stateStore) };
  status.textContent = message(latest);
  status.setAttribute("role", "status");
  status.classList.remove("error");
  document.title = TITLE;
  input.disabled = false;
  input.focus();
  pendingRecord = false;
  // The launcher is visible again: show the recents row once the last browser
  // write has settled (a shell list is requested fresh), and refresh the home.
  void recordPending.then(() => loadRecents());
  void home?.refresh();
}

function ensurePlayer() {
  if (player) return player;
  player = createPlayer(canvas, {
    assetBase: new URL("./", document.baseURI).href,
    files,
    onState: show,
  });
  return player;
}

// Every load, including a region or SaveKey reload, refreshes the identity a
// state must match. A stale identity would let a state from another
// configuration be listed as compatible.
function applyLoadedIdentity(loaded) {
  if (loaded?.contentSha256 && loaded?.provenance) {
    stateIdentity = {
      namespace: stateStore?.namespace ?? "libfuturo",
      contentSha256: loaded.contentSha256,
      system: loaded.system,
      buildId: loaded.provenance.buildId,
      profileId: loaded.provenance.profileId,
      configurationId: loaded.provenance.configurationId,
    };
  } else {
    stateIdentity = null;
  }
  stateItems = [];
  stateListOpen = false;
  showStateNote("");
  updateRestoreDisclosure();
  // A read-only mirror for stories and the smoke: the identity a state must
  // match, and whether a store exists. It never contains bytes.
  window.__state = {
    identity: stateIdentity ? { ...stateIdentity } : null,
    store: Boolean(stateStore),
  };
  loadedProvenance = loaded?.provenance ?? null;
  snapshotSupport = null;
  if (stateIdentity) {
    hostEvent("game-loaded", { identity: hostIdentity(), system: stateIdentity.system });
  }
  hostEvent("capabilities", { capabilities: hostCapabilities() });
}

// --- Host contract --------------------------------------------------------
// A host (the desktop shell today, Playstead later) drives the page through
// commands and reads it through queries. A command arrives as one window event
// and every answer leaves as one event, so a postMessage adapter can carry the
// same payloads without the page changing. The names are a fixed list, so a
// host can assert exactly what it exposes.
function hostEvent(type, detail = {}) {
  window.dispatchEvent(new CustomEvent("lf:event", {
    detail: { contractVersion: CONTRACT_VERSION, type, ...detail },
  }));
}

function hostIdentity() {
  if (!stateIdentity) return null;
  return {
    contentSha256: stateIdentity.contentSha256,
    size: loadedSize,
    system: stateIdentity.system,
  };
}

function hostStatus() {
  return {
    mode: document.body.dataset.mode,
    state: latest.state,
    menuOpen,
    game: gameLabel.textContent || null,
    system: latest.system ?? null,
  };
}

function hostCapabilities() {
  return {
    loaded: isLoaded(),
    paused: latest.state === "paused",
    saves: Boolean(latest.saveDevice || latest.saveFormat),
    saveStates: snapshotSupport === true,
    regions: latest.system === "a78",
    saveKey: latest.system === "a78",
  };
}

function stateFingerprint() {
  if (!stateIdentity) return null;
  return {
    core: loadedProvenance?.core ?? null,
    version: loadedProvenance?.version ?? null,
    buildId: stateIdentity.buildId,
    profileId: stateIdentity.profileId,
    configurationId: stateIdentity.configurationId,
    platform: "web",
  };
}

async function probeSnapshotSupport() {
  snapshotSupport = null;
  if (!player) return;
  try {
    const captured = await player.captureState();
    snapshotSupport = captured?.ok === true;
  } catch {
    snapshotSupport = false;
  }
  hostEvent("capabilities", { capabilities: hostCapabilities() });
}

async function hostSaveState() {
  if (!player || !stateStore || !stateIdentity || !stateRules) {
    return { ok: false, code: "unavailable" };
  }
  let captured;
  try {
    captured = await player.captureState();
  } catch {
    captured = { ok: false, code: "failed" };
  }
  if (!captured?.ok || !(captured.bytes instanceof Uint8Array)) {
    return { ok: false, code: captured?.code === "unsupported" ? "unsupported" : "failed" };
  }
  try {
    const record = await stateRules.createStateRecord({ identity: stateIdentity, bytes: captured.bytes });
    await stateStore.write(record);
    await loadStateItems();
    hostEvent("state-saved", { slot: record.slot, fingerprint: stateFingerprint() });
    return { ok: true, slot: record.slot, capturedAt: record.capturedAt, fingerprint: stateFingerprint() };
  } catch (error) {
    return { ok: false, code: error?.code === "limit" ? "limit" : "failed" };
  }
}

async function hostRestoreNewest() {
  if (!player || !stateRules || !stateIdentity) return { ok: false, code: "unavailable" };
  await loadStateItems();
  for (const record of stateItems) {
    const verdict = await stateRules.validateStateRecord(record, stateIdentity);
    if (!verdict.ok) continue;
    let restored;
    try {
      restored = await player.restoreState(record.bytes);
    } catch {
      restored = { ok: false };
    }
    if (restored?.ok) {
      hostEvent("state-restored", { slot: record.slot, fingerprint: stateFingerprint() });
      return { ok: true, slot: record.slot };
    }
    return { ok: false, code: "refused" };
  }
  return { ok: false, code: "unavailable" };
}

function resetGame() {
  if (!player || !isLoaded()) return;
  closeMenu({ resume: true });
  if (systemName === "nes") void reloadWith(() => player.reset(), canvas);
  else player.reset().catch(() => {});
  canvas.focus();
}

const hostCommands = {
  status: () => ({ ok: true, status: hostStatus() }),
  capabilities: () => ({ ok: true, capabilities: hostCapabilities() }),
  identity: () => ({ ok: true, identity: hostIdentity() }),
  "save-state": () => hostSaveState(),
  "restore-state": () => hostRestoreNewest(),
  reset: () => { resetGame(); return { ok: true }; },
  pause: () => { player?.pause(); return { ok: true }; },
  resume: () => { player?.resume(); return { ok: true }; },
  shortcuts: () => {
    // In a game the menu's own Shortcuts view is the right place; in the
    // launcher the sheet opens directly.
    if (isLoaded()) {
      openMenu();
      showMenuView("controls");
    } else {
      window.dispatchEvent(new CustomEvent("lf:shortcuts"));
    }
    return { ok: true };
  },
  "open-menu": () => { openMenu(); return { ok: true }; },
  "close-menu": () => { closeMenu(); return { ok: true }; },
};

function handleHostCommand(event) {
  const payload = event.detail;
  if (!payload || payload.contractVersion !== CONTRACT_VERSION) return;
  const { id, command } = payload;
  if (typeof id !== "string" || typeof command !== "string") return;
  const reply = result => hostEvent("reply", { id, ...result });
  const handler = hostCommands[command];
  if (!handler) {
    reply({ ok: false, code: "unknown" });
    return;
  }
  const key = typeof payload.idempotencyKey === "string"
    ? `${command}:${payload.idempotencyKey}`
    : null;
  if (key && commandResults.has(key)) {
    reply(commandResults.get(key));
    return;
  }
  Promise.resolve()
    .then(() => handler(payload.args ?? {}))
    .then(result => {
      if (key) commandResults.set(key, result);
      reply(result);
    })
    .catch(() => reply({ ok: false, code: "failed" }));
}

async function startLoad(file, options) {
  pendingRecord = true;
  loadedSize = typeof file?.size === "number"
    ? file.size
    : (typeof file?.byteLength === "number" ? file.byteLength : null);
  try {
    ensurePlayer();
    const loaded = await player.load(file, options);
    applyLoadedIdentity(loaded);
    sessionStartedAt = Date.now();
    renderHistory();
    canvas.focus();
    hostEvent("session-start", { identity: hostIdentity(), system: loaded?.system ?? null });
    void probeSnapshotSupport();
  } catch {
    pendingRecord = false;
    // onState already shows the reason.
  }
}

// One load path for the file picker and the home's browser fallback. The
// chosen file's name is kept only for the export download; it is never shown.
async function openChosenFile(file) {
  if (!file) return;
  fileName = file.name;
  historyKey = null;
  closeMenu({ resume: false });
  pending.hidden = true;
  pending.replaceChildren();
  // A headerless .bin asks for its region before any load.
  if (file.name.split(".").pop().toLowerCase() === "bin") {
    showRegionPrompt(file);
    return;
  }
  await startLoad(file, {});
}

// A 7800 Select is momentary: the bit is held while the pointer or Space/Enter
// is held, and an assistive-technology click pulses it briefly.
function holdSwitch(button, name) {
  let held = false;
  let suppressClick = false;
  let pulse = 0;
  const press = () => {
    clearTimeout(pulse);
    held = true;
    player.setSwitch(name, true);
  };
  const release = () => {
    if (!held) return;
    held = false;
    player.setSwitch(name, false);
  };
  button.addEventListener("pointerdown", event => {
    if (event.button !== 0) return;
    press();
  });
  button.addEventListener("pointerup", release);
  button.addEventListener("pointercancel", release);
  button.addEventListener("pointerleave", release);
  button.addEventListener("blur", release);
  button.addEventListener("keydown", event => {
    if (event.key !== " " && event.key !== "Enter") return;
    press();
  });
  button.addEventListener("keyup", event => {
    if (event.key !== " " && event.key !== "Enter") return;
    release();
    suppressClick = true;
    setTimeout(() => { suppressClick = false; }, 0);
  });
  button.addEventListener("click", event => {
    if (event.detail === 0 && !held && !suppressClick) {
      player.setSwitch(name, true);
      pulse = setTimeout(() => player.setSwitch(name, false), PULSE_MS);
    }
  });
}

function toggleDifficulty(button, side, label) {
  button.addEventListener("click", () => {
    const a = button.getAttribute("aria-pressed") !== "true";
    button.setAttribute("aria-pressed", String(a));
    button.textContent = `${label} difficulty ${a ? "A" : "B"}`;
    player.setDifficulty(side, a);
    canvas.focus();
  });
}

// Lets the reloading line render before the load replaces the status.
const nextFrame = () => new Promise(done => requestAnimationFrame(done));

// A region or SaveKey change reloads the game; the menu stays open and the
// picture freezes again once the reload settles.
async function reloadWith(run, focusTarget) {
  showReloading();
  await nextFrame();
  try {
    const loaded = await run();
    // A reload can change the profile or configuration; the state identity
    // follows the live machine, not the game file alone.
    if (loaded) applyLoadedIdentity(loaded);
  } catch {
    // onState already shows the reason.
  }
  if (menuOpen && player && latest.state === "playing") player.pause();
  focusTarget?.focus();
}

try {
  try {
    recentsStore = typeof createRecents === "function" ? createRecents() : null;
  } catch {
    recentsStore = null;
  }
  try {
    stateStore = typeof createStateStore === "function" ? createStateStore() : null;
  } catch {
    stateStore = null;
  }
  // The desktop shell answers with a names-only list; a rejection names no path.
  window.addEventListener("lf:recents", event => receiveRecents(event.detail));
  // A host drives the page through this one event; the answer leaves as lf:event.
  window.addEventListener("lf:command", handleHostCommand);
  window.addEventListener("lf:recents-status", event => {
    const reason = event.detail?.reason;
    if (reason === "missing" || reason === "changed") showRecentsStatus(reason);
  });
  void loadRecents();
  ensurePlayer();
  input.addEventListener("change", async () => {
    const [file] = input.files;
    input.value = ""; // Choosing the same file again reloads it.
    await openChosenFile(file);
  });
  importFile.addEventListener("change", async () => {
    const [file] = importFile.files;
    importFile.value = "";
    if (!file || !player) return;
    // The declared size is checked before the bytes are read, so a huge file
    // selected by accident is refused without buffering it (WR-03). A size or
    // read error is not save progress, so it goes to the save line.
    if (!importSizeMatches(file.size, player.importExtent())) {
      showSaveError(`That save file is ${file.size} bytes; it is not the right size for this game.`);
      return;
    }
    let bytes;
    try {
      bytes = new Uint8Array(await file.arrayBuffer());
    } catch {
      showSaveError("That save file could not be read.");
      return;
    }
    const check = player.inspectImport(bytes);
    if (!check.ok) {
      showSaveError(
        `That save file is ${bytes.length} bytes; it is not the right size for this game.`);
      return;
    }
    if (check.unchanged) {
      showSaveError("That is already your saved game.");
      return;
    }
    askImport(bytes);
  });
  // The rail's Open… and the refusal's action both open the one file picker.
  buttons.open.addEventListener("click", () => input.click());
  refusalChoose.addEventListener("click", () => input.click());
  // Every control but Sharp pixels and the prompt openers hands the keys back
  // to the game. A prompt keeps focus on its own first action.
  const control = (button, act, { focus = true } = {}) => button.addEventListener("click", () => {
    act();
    if (focus) canvas.focus();
  });
  // Pause opens the in-game menu and freezes the picture behind it.
  buttons.pause.addEventListener("click", () => openMenu());
  // Reset keeps the loaded layout. A NES reset is a power cycle (a reload), so
  // it uses the reloading path that holds the rail and frame in place; a 7800
  // reset is a console switch and the picture keeps running. The menu closes and
  // focus returns to the picture.
  control(buttons.reset, () => {
    if (!player) return;
    closeMenu({ resume: true });
    if (systemName === "nes") void reloadWith(() => player.reset(), canvas);
    else {
      player.reset().catch(() => {});
      canvas.focus();
    }
  });
  control(buttons.mute, () => player.setMuted(!latest.muted));
  control(buttons.sound, () => player.resume());
  control(buttons.fullscreen, () => {
    screenBox.requestFullscreen().catch(() => {});
  });
  control(exportButton, exportSave);
  control(importButton, () => importFile.click());
  control(deleteButton, askDelete, { focus: false });
  holdSwitch(buttons.select, "select");
  toggleDifficulty(buttons.leftDifficulty, "left", "Left");
  toggleDifficulty(buttons.rightDifficulty, "right", "Right");
  buttons.sharp.addEventListener("click", () => {
    const sharp = buttons.sharp.getAttribute("aria-pressed") !== "true";
    buttons.sharp.setAttribute("aria-pressed", String(sharp));
    player.setSharpPixels(sharp);
  });
  regionSelect.addEventListener("change", () => {
    if (!player) return;
    const value = regionSelect.value;
    regionSelect.disabled = true;
    saveKey.disabled = true;
    void reloadWith(() => player.setRegion(value), regionSelect);
  });
  saveKey.addEventListener("change", () => {
    if (!player) return;
    const on = saveKey.checked;
    // Turning SaveKey off keeps the stored row; only loading it is disabled,
    // so the confirmation uses a normal button.
    if (!on && hasStoredSave(latest)) {
      showPending(
        "Turn off SaveKey? This game's saved progress stays stored but will not load until you turn SaveKey back on.",
        "Turn off",
        () => reloadWith(() => player.setSaveKey(false), saveKey),
        { confirmFocus: saveKey, cancelFocus: saveKey, confirmClass: "button", onCancel: () => { saveKey.checked = true; } },
      );
      return;
    }
    void reloadWith(() => player.setSaveKey(on), saveKey);
  });
  // The save line's disclosure reveals the export, import and delete row and
  // the earlier saves; the empty history is hidden.
  saveOptionsButton.addEventListener("click", () => {
    saveOptionsOpen = !saveOptionsOpen;
    saveOptionsButton.setAttribute("aria-expanded", String(saveOptionsOpen && isLoaded()));
    savePanel.hidden = !(saveOptionsOpen && isLoaded());
  });
  // Menu rows: Resume closes and resumes, Return to launcher tears the game
  // down, and the save-state rows act on the live machine.
  // The menu is a modal surface: Tab cycles inside it and never reaches the
  // game or the page behind.
  menu.addEventListener("keydown", event => {
    if (event.key !== "Tab" || !menuOpen) return;
    const focusable = [...menu.querySelectorAll(
      "button:not([disabled]), summary, select:not([disabled]), input:not([disabled])",
    )].filter(element => element.offsetParent !== null);
    if (focusable.length === 0) return;
    const first = focusable[0];
    const last = focusable[focusable.length - 1];
    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault();
      first.focus();
    }
  });
  menuResume.addEventListener("click", () => closeMenu({ resume: true }));
  // Quitting ends the run, so it asks first and says what happens to progress.
  menuLauncher.addEventListener("click", () => {
    const keeps = Boolean(latest.saveDevice);
    const copy = snapshotSupport === true
      ? "Quit to launcher? We'll save your place first, so you can restore it from the menu."
      : (keeps
        ? "Quit to launcher? The game closes and this run ends. Saved progress is kept."
        : "Quit to launcher? This game doesn't save your progress, so this run ends here.");
    showPending(copy, "Quit to launcher", () => returnToLauncher(), {
      cancelFocus: menuLauncher,
    });
  });
  menuSaveState.addEventListener("click", () => {
    void saveStateNow();
    menuSaveState.focus();
  });
  menuRestoreState.addEventListener("click", () => {
    stateListOpen = !stateListOpen;
    updateRestoreDisclosure();
    renderStateList();
    if (stateListOpen) {
      void loadStateItems().then(() => {
        const first = stateList.querySelector(".state-restore");
        (first ?? menuRestoreState).focus();
      });
    } else {
      menuRestoreState.focus();
    }
  });
  // Clicking outside a drill-in goes back one level; outside the row closes.
  menu.querySelector("[data-menu-dismiss]").addEventListener("click", () => {
    if (menuView !== "tiles") backToTiles();
    else closeMenu({ resume: true });
  });
  menuSettingsTile.addEventListener("click", () => showMenuView("settings"));
  menuControlsTile.addEventListener("click", () => showMenuView("controls"));
  menuSettingsBack.addEventListener("click", backToTiles);
  menuControlsBack.addEventListener("click", backToTiles);
  // P is a page-level Pause: a host toggle for NES, a console pulse for 7800.
  window.addEventListener("keydown", event => {
    if (event.repeat || event.ctrlKey || event.altKey || event.metaKey) return;
    if (event.key.toLowerCase() !== "p") return;
    if (menuOpen) return;
    const active = document.activeElement;
    if (active && (active.tagName === "SELECT" || active.tagName === "INPUT" ||
        active.tagName === "TEXTAREA" || active.isContentEditable)) return;
    if (!player || latest.state === "idle" || latest.state === "error" ||
        latest.state === "loading") return;
    if (systemName === "nes") {
      if (latest.state === "paused") player.resume();
      else player.pause();
    } else if (systemName === "a78") {
      player.setSwitch("pause", true);
      setTimeout(() => player.setSwitch("pause", false), PULSE_MS);
    }
  });
  // M is mute, for the same reason P is pause: the rail must not be the only
  // way to reach a control that a player needs mid-game.
  window.addEventListener("keydown", event => {
    if (event.repeat || event.ctrlKey || event.altKey || event.metaKey) return;
    if (event.key.toLowerCase() !== "m") return;
    if (menuOpen || !isLoaded() || !player) return;
    const active = document.activeElement;
    if (active && (active.tagName === "SELECT" || active.tagName === "INPUT" ||
        active.tagName === "TEXTAREA" || active.isContentEditable)) return;
    event.preventDefault();
    player.setMuted(!latest.muted);
  });
  // Escape cancels an open prompt, closes an open menu, or opens the menu from
  // a running game. Bound on the window because focus can be anywhere.
  window.addEventListener("keydown", event => {
    if (event.key !== "Escape") return;
    // Fullscreen owns Escape: the browser is already leaving it, and opening the
    // menu here would drop a sheet over the game the player just left. P is the
    // menu key while the picture fills the screen.
    if (document.fullscreenElement) return;
    if (!pending.hidden) {
      const cancel = pending.querySelector('[data-action="cancel"]');
      if (!cancel) return;
      event.preventDefault();
      cancel.click();
      return;
    }
    if (menuOpen) {
      event.preventDefault();
      if (menuView !== "tiles") backToTiles();
      else closeMenu({ resume: true });
      return;
    }
    if (isLoaded()) {
      event.preventDefault();
      openMenu();
    }
  });
  // The menu traps Tab inside the sheet while it is open.
  menuSheet.addEventListener("keydown", event => {
    if (event.key !== "Tab") return;
    const focusable = [...menuSheet.querySelectorAll(
      "button, select, input, summary, a[href], [tabindex]:not([tabindex='-1'])",
    )].filter(element => !element.hidden && element.getClientRects().length > 0);
    if (focusable.length === 0) return;
    const first = focusable[0];
    const last = focusable[focusable.length - 1];
    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault();
      first.focus();
    }
  });
  // A controller is shown quietly and its Start opens the menu; B closes it.
  // The player owns the game buttons, so the page watches only the standard
  // pad's Start and B and edge-triggers them. The keyboard path is untouched.
  let startHeld = false;
  let backHeld = false;
  const readPads = () => {
    try {
      return navigator.getGamepads?.() ?? [];
    } catch {
      return [];
    }
  };
  const standardPad = pads => Array.from(pads).find(entry =>
    entry && entry.connected !== false && entry.mapping === "standard") ?? null;
  const anyPad = pads => Array.from(pads).some(entry =>
    entry && entry.connected !== false);
  const syncController = () => {
    const pads = readPads();
    const connected = anyPad(pads);
    if (connected !== controllerConnected) {
      controllerConnected = connected;
      updateMenuController();
      if (isLoaded()) updateRailMeta(latest);
      home?.setControllerConnected(connected);
    }
    const pad = standardPad(pads);
    // The home shares this one poll: d-pad moves, A opens, B goes up.
    if (document.body.dataset.mode === "launcher") home?.handlePad(pad);
    const start = Boolean(pad?.buttons?.[9]?.pressed);
    const back = Boolean(pad?.buttons?.[1]?.pressed);
    if (start && !startHeld && isLoaded() && !menuOpen) openMenu();
    if (back && !backHeld && menuOpen) closeMenu({ resume: true });
    startHeld = start;
    backHeld = back;
  };
  home?.start();
  syncController();
  setInterval(syncController, 120);
  window.addEventListener("resize", sizeScreen);
  // The frame's own size changes when it enters fullscreen, not the window's.
  document.addEventListener("fullscreenchange", () => {
    sizeScreen();
    showChrome();
  });
  if (globalThis.ResizeObserver) {
    const observer = new ResizeObserver(() => sizeScreen());
    observer.observe(stage);
  }
  sizeScreen();
} catch (error) {
  input.disabled = true;
  for (const button of Object.values(buttons)) button.disabled = true;
  for (const group of Object.values(groups)) group.hidden = true;
  regionSelect.disabled = true;
  saveKey.disabled = true;
  for (const button of [exportButton, importButton, deleteButton]) button.disabled = true;
  savePanel.hidden = true;
  showError(error.code === "insecure-context"
    ? "The player needs HTTPS or localhost. Open this page from a secure address."
    : "The player could not start. Reload the page.");
}
}
