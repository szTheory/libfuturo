// SPDX-License-Identifier: Apache-2.0
// The page owns all visible text, the file pickers, console controls, save
// controls, the in-game menu and fullscreen. It never renders the chosen
// file's name or path. boot.mjs imports this module and calls start() with the
// player module, the save-size check and the manifest names, so nothing is
// imported statically.
export function start({ createPlayer, createRecents, createStateStore, createHome, stateRules, importSizeMatches, files, icons = null, locale, systems, report }) {
const { t, localize } = locale;
localize(document);
const find = selector => document.querySelector(selector);
const input = find("#file");
// Systems whose core only some builds include, by the extensions they open.
const OPTIONAL_EXTENSIONS = { ".gb": "gb", ".gbc": "gbc", ".sms": "sms", ".gg": "gg", ".md": "md", ".pce": "pce", ".ws": "ws", ".wsc": "wsc",
  ".gen": "md", ".ngc": "ngpc", ".ngp": "ngpc", ".gnmv": "neogeo" };
const status = find("#status");
const launcher = find(".launcher");
const stage = find(".stage");
const rail = find(".rail");
const railFrame = find(".rail-symbol");
const railArt = document.createElement("img");
railArt.className = "rail-art";
railArt.alt = "";
railArt.hidden = true;
railFrame.after(railArt);
railArt.onerror = () => {
  railArt.hidden = true;
  railFrame.hidden = false;
  drawThumbnail(railFrame);
};
const screenBox = find(".screen");
const fps = find("#fps");
const fpsSwitches = [find("#start-fps"), find("#game-fps")];
const proSwitches = [find("#start-pro"), find("#game-pro")];
let showPro = false;
let showFps = false;
let frameCount = 0;
let sampleStart = 0;
function updateFps() {
  fps.hidden = !(showFps || showPro) || latest.state !== "playing";
  frameCount = 0;
  sampleStart = performance.now();
  fps.textContent = "";
}
function countFrame() {
  const now = performance.now();
  if (clipCapture) sampleClip(now);
  if (rewindHistory && now >= rewindHistory.next) sampleRewind(now);
  if (!showFps && !showPro) return;
  frameCount += 1;
  const elapsed = now - sampleStart;
  if (elapsed < 1000) return;
  let text = Math.round(frameCount * 1000 / elapsed) + " FPS";
  if (showPro) {
    text += "\n" + t("Frame time") + "  " + (elapsed / frameCount).toFixed(1) + " ms";
    const ring = latest.ring;
    if (ring && !ring.stale && !ring.failed && ring.sampleRate > 0) {
      text += "\n" + t("Audio buffer") + "  " + (ring.fill * 1000 / ring.sampleRate).toFixed(1) + " ms";
      text += "\n" + t("Audio underruns") + "  " + ring.underruns;
    }
  }
  if (fps.textContent !== text) fps.textContent = text;
  sampleStart = now;
  frameCount = 0;
}
const refusal = find("#refusal");
const refusalText = find("#refusal-text");
const refusalHome = find("#refusal-home");
const refusalRetry = find("#refusal-retry");
let retryGame = null;
// Supervisor: a game that crashes is restarted, but only so often.
const RESTART_LIMIT = 3;
const RESTART_WINDOW_MS = 60_000;
let restarts = [];
let recovery = null;
let launchOrigin = null;
let launchPosition = null;
let returnPosition = null;
let optionsPosition = null;
let refusalReport = "";
function moveRefusalFocus(delta) {
  const actions = [...refusal.querySelectorAll("button:not([hidden])")];
  const index = actions.indexOf(document.activeElement);
  actions[(index + delta + actions.length) % actions.length].focus();
}
const deck = find(".deck");
const gameLabel = find("#game-label");
const railMeta = find("#rail-meta");
const recentsBox = find("#recents");
const recentsList = find("#recents-list");
const recentFilters = find("#recents-filters");
let recentSystem = "all";
const moreGames = find("#recents-more");
const recentsNote = find("#recents-note");
const recentDetails = find("#recent-details");
const recentDescription = find("#recent-description");
const recentSource = find("#recent-source");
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
const rewindNote = find("#rewind-note");
const rewindButton = find("#quick-rewind");
const forwardButton = find("#quick-forward");
let transport = null;
const REWIND_INTERVAL = 150;
const REWIND_BYTES = 48 * 1024 * 1024;
const REWIND_STEPS = 80;
const REWIND_HOLD = 350;
let rewindHistory = null;
let grip = null;
let rewinding = false;

// Only a game that was already running is restarted: one that fails while
// loading would fail again.
function superviseCrash(previousState) {
  if (!retryGame || parked || (previousState !== "playing" && previousState !== "paused")) return;
  const now = performance.now();
  restarts = restarts.filter(at => now - at < RESTART_WINDOW_MS);
  if (restarts.length >= RESTART_LIMIT) return;
  restarts.push(now);
  // Resume a few seconds back, clear of whatever led to the crash. A second
  // crash starts the game over.
  const point = restarts.length === 1 ? rewindHistory?.points.findLast(item => now - item.now >= 3000) : null;
  const { file, options } = retryGame;
  // Deferred: this runs inside the player's own state callback.
  setTimeout(() => {
    if (latest.state !== "error" || retryGame?.file !== file) return;
    recovery = { point, paused: previousState === "paused" };
    returnToLauncher();
    void startLoad(file, options);
  }, 0);
}

function clearRewind(available = false) {
  if (transport?.button === rewindButton) {
    transport.button.removeAttribute("data-held");
    transport = null;
  }
  rewindButton.disabled = true;
  rewindButton.hidden = !available;
  rewindHistory = available ? { points: [], bytes: 0, next: 0, busy: false } : null;
  grip = null;
  rewinding = false;
  if (!transport) rewindNote.hidden = true;
}

// Only sample during active play. A suspended capture belongs to the old
// timeline if the game changes or a saved state is loaded in the meantime.
async function sampleRewind(now) {
  const history = rewindHistory;
  history.next = now + REWIND_INTERVAL;
  if (history.busy || !isLoaded() || latest.state !== "playing" || quitting || menuOpen) return;
  history.busy = true;
  const point = await player.captureState({ withFrame: true });
  history.busy = false;
  if (history !== rewindHistory || rewinding || latest.state !== "playing" || !point.ok || !point.frame) return;
  const size = point.bytes.byteLength + point.frame.byteLength;
  if (size > REWIND_BYTES) {
    clearRewind();
    return;
  }
  history.points.push({ ...point, size, now });
  rewindButton.disabled = false;
  history.bytes += size;
  while (history.bytes > REWIND_BYTES || history.points.length > REWIND_STEPS) {
    history.bytes -= history.points.shift().size;
  }
}

function beginTransport(button) {
  if (transport || grip || rewinding || !isLoaded() || latest.state !== "playing" ||
      menuOpen || quitting || !pending.hidden || document.querySelector("dialog[open]") || button.disabled) return false;
  transport = { button };
  button.setAttribute("data-held", "");
  if (button === rewindButton) {
    grip = {};
    startRewind(performance.now());
  } else {
    player.setFastForward(true);
    rewindNote.textContent = t("Fast-forward") + "  ×2";
    rewindNote.dataset.forward = "";
    rewindNote.hidden = false;
  }
  return true;
}

function endTransport(commit) {
  if (!transport) return;
  const { button } = transport;
  transport = null;
  button.removeAttribute("data-held");
  if (button === rewindButton && rewinding && grip) void finishRewind(commit);
  else if (button === forwardButton) {
    player?.setFastForward(false);
    rewindNote.hidden = true;
    delete rewindNote.dataset.forward;
  }
  if (commit && isLoaded() && !menuOpen) canvas.focus();
  if (isLoaded() && !menuOpen) showChrome();
}

function startRewind(now) {
  grip.held = true;
  if (!rewindHistory?.points.length) {
    showStateNote(t(rewindHistory ? "No rewind history yet." : "Rewind is unavailable for this game."));
    return;
  }
  rewinding = true;
  grip.start = now;
  grip.index = rewindHistory.points.length;
  player.pause();
  showStateNote("");
  rewindNote.hidden = false;
  stepRewind(now);
}

function stepRewind(now) {
  const points = rewindHistory.points;
  const index = Math.max(0, points.length - 1 - Math.floor((now - grip.start) * 2 / REWIND_INTERVAL));
  if (index === grip.index) return;
  grip.index = index;
  const point = points[index];
  player.previewFrame(point.frame);
  const elapsed = (grip.start - point.now) / 1000;
  rewindNote.textContent = t("Rewind") + "  −" + elapsed.toFixed(1) + " s";
}

async function finishRewind(commit) {
  const history = rewindHistory;
  const index = grip.index;
  grip = null;
  rewindNote.hidden = true;
  const point = history.points[index];
  const result = commit && point ? await player.restoreState(point.bytes, { frame: point.frame }) : null;
  if (history !== rewindHistory) return;
  if (result?.ok) {
    // Discard the abandoned future, keeping earlier checkpoints for another hold.
    for (const discarded of history.points.splice(index)) history.bytes -= discarded.size;
    rewindButton.disabled = !history.points.length;
  } else {
    player.previewFrame();
    if (commit) showStateNote(t("The state could not be restored. You can keep playing."), true);
  }
  rewinding = false;
  if (!menuOpen && !parked && latest.state === "paused") player.resume();
}

// A grip belongs to one controller and one game. Losing either cancels the
// gesture, including the tap that would otherwise run on release.
function updateGrip(pad, actions, pressed, quick, now) {
  if (transport) {
    if (rewinding && grip) stepRewind(now);
    return;
  }
  const available = isLoaded() && !menuOpen && !quitting && pending.hidden &&
    document.visibilityState !== "hidden" && !document.querySelector("dialog[open]");
  if (grip && (!pad || !available || deviceKey(pad) !== grip.device || pad.id !== grip.id ||
      quick[grip.key.slice(5)] !== grip.command ||
      latest.state !== (rewinding ? "paused" : "playing"))) {
    if (rewinding) void finishRewind(false);
    grip = null;
    return;
  }
  if (!available || !pad || (rewinding && !grip)) return;
  if (!grip && pressed?.startsWith("quick") && latest.state === "playing") {
    const command = quick[pressed.slice(5)];
    if (command === "save" || command === "restore") {
      grip = { device: deviceKey(pad), id: pad.id, key: pressed, command, down: now, held: false };
    }
  }
  if (!grip) return;
  if (grip.command === "restore" && !grip.held && now - grip.down >= REWIND_HOLD) startRewind(now);
  if (rewinding) stepRewind(now);
  if (actions[grip.key]) return;
  if (rewinding) return void finishRewind(true);
  const { command, held } = grip;
  grip = null;
  if (held) return;
  if (command === "save") void saveStateNow();
  else {
    openMenu();
    menuRestoreState.click();
  }
}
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
const pauseBack = find("#pause-back");
const menuFullscreen = find("#menu-fullscreen");
const menuScreenshot = find("#menu-screenshot");
const homeFullscreen = find("#home-fullscreen");
const menuMute = find("#menu-mute");
const menuFavorite = find("#menu-favorite");
const gameClose = find("#game-close");
const gameFavorite = find("#game-favorite");
const volumeButton = find("#menu-volume");
const quickPanel = find("#quick-panel");
const quickVolume = find("#quick-volume");
const quickBrightness = find("#quick-brightness");
const quickFullscreen = find("#quick-fullscreen");
const volumePanel = find("#volume-panel");
const volumeLevel = find("#volume-level");
const startMuted = find("#start-muted");
const audioKey = "lf:game-audio";

function rememberAudio(muted) {
  startMuted.setAttribute("aria-checked", String(muted));
  try {
    localStorage.setItem(audioKey, JSON.stringify({ muted, level: volumeLevel.valueAsNumber }));
  } catch { /* Session only. */ }
}

function setGameMuted(muted) {
  rememberAudio(muted);
  player?.setMuted(muted);
}
const volumeNote = find("#volume-note");
let volumeTimer;
let clockFormat;
function updateClock() {
  const time = clockFormat.format(new Date());
  for (const clock of document.querySelectorAll(".device-status time")) {
    if (clock.textContent !== time) clock.textContent = time;
  }
}

const pauseBattery = find("#pause-controller-battery");

function updatePadBattery(battery, pad) {
  const value = pad?.battery;
  const charge = Number.isInteger(value) && value >= 0 && value <= 100 ? value : null;
  if (battery.hidden ? charge === null : battery.dataset.charge === String(charge)) return;
  battery.hidden = charge === null;
  if (charge === null) return;
  battery.dataset.charge = String(charge);
  battery.style.setProperty("--charge", charge + "%");
  battery.dataset.level = charge <= 10 ? "critical" : charge <= 25 ? "low" : "normal";
  battery.setAttribute("aria-label", t("Controller") + " · " + t`${charge}% battery`);
  const percentage = document.createElement("span");
  percentage.textContent = charge + "%";
  battery.replaceChildren(percentage);
}

function showDeviceBattery(info) {
  const charge = info?.charge;
  for (const battery of document.querySelectorAll(".device-battery")) {
    battery.hidden = !Number.isInteger(charge) || charge < 0 || charge > 100;
    if (battery.hidden) continue;
    battery.style.setProperty("--charge", charge + "%");
    battery.dataset.level = charge <= 10 ? "critical" : charge <= 25 ? "low" : "normal";
    battery.dataset.power = info.plugged ? "plugged" : "battery";
    battery.title = t`${charge}% battery` + " · " + t(info.plugged ? "Plugged in" : "On battery");
    battery.setAttribute("aria-label", battery.title);
    const percentage = document.createElement("span");
    percentage.textContent = charge + "%";
    battery.replaceChildren(percentage);
  }
}

async function watchDeviceBattery() {
  if (window.lfDeviceBattery) {
    const refresh = async () => showDeviceBattery(await window.lfDeviceBattery().catch(() => null));
    await refresh();
    setInterval(() => { if (!document.hidden && (!launcher.classList.contains("is-hidden") || menuOpen)) void refresh(); }, 60000);
  } else if (navigator.getBattery) {
    const battery = await navigator.getBattery().catch(() => null);
    if (!battery) return;
    const refresh = () => showDeviceBattery({
      charge: Math.round(battery.level * 100), plugged: battery.charging,
    });
    battery.addEventListener("levelchange", refresh);
    battery.addEventListener("chargingchange", refresh);
    refresh();
  }
}

function setTile(button, icon, label) {
  if (button.dataset.icon === icon) return;
  button.dataset.icon = icon;
  button.replaceChildren(t(label));
  if (button.hasAttribute("data-highlighted")) find("#menu-tool-name").textContent = t(label);
  const svg = glyph(icon);
  if (svg) button.prepend(svg);
}

function updateFullscreen() {
  const active = Boolean(document.fullscreenElement) || document.documentElement.classList.contains("desktop-fullscreen");
  const icon = active ? "windowed" : "fullscreen";
  const label = active ? "Windowed" : "Full screen";
  setTile(menuFullscreen, icon, label);
  setTile(quickFullscreen, icon, label);
  const mark = homeFullscreen.firstElementChild;
  if (mark.dataset.icon !== icon) {
    mark.dataset.icon = icon;
    mark.replaceChildren(glyph(icon));
    homeFullscreen.lastElementChild.textContent = t(label);
  }
  buttons.fullscreen.setAttribute("aria-label", t(label));
  buttons.fullscreen.setAttribute("aria-pressed", String(active));
  buttons.fullscreen.replaceChildren(glyph(icon));
}

function toggleFullscreen(target) {
  const change = document.fullscreenElement ? document.exitFullscreen() : target.requestFullscreen();
  change.catch(() => {});
}

function setVolumePanel(open) {
  volumePanel.style.translate = "";
  volumePanel.hidden = !open;
  volumeButton.setAttribute("aria-expanded", String(open));
  if (open) {
    const bounds = volumePanel.getBoundingClientRect();
    const offset = Math.max(12 - bounds.left, Math.min(0, innerWidth - 12 - bounds.right));
    volumePanel.style.translate = offset + "px";
    volumeLevel.focus();
  }
  else if (menuOpen) volumeButton.focus();
}

function showActionNotice(active) {
  for (const notice of [volumeNote, previewNote, stateNote, screenshotNotice]) {
    if (notice !== active) notice.hidden = true;
  }
  active.hidden = false;
}

function showVolume(muted, level = null) {
  clearTimeout(volumeTimer);
  const icon = muted ? "muted" : "volume";
  if (volumeNote.firstElementChild?.dataset.glyph !== icon) {
    const svg = glyph(icon);
    volumeNote.replaceChildren();
    if (svg) volumeNote.append(svg);
  }
  let value = volumeNote.querySelector("span");
  if (!value) {
    value = document.createElement("span");
    volumeNote.append(value);
  }
  const percent = muted ? 0 : level ?? volumeLevel.valueAsNumber;
  value.hidden = muted;
  value.textContent = muted ? "" : percent + "%";
  volumeNote.setAttribute("aria-label", muted ? t("Muted") : t("Volume") + " " + percent + "%");
  volumeNote.toggleAttribute("data-level", true);
  volumeNote.style.setProperty("--level", percent + "%");
  showActionNotice(volumeNote);
  volumeNote.classList.remove("leaving");
  if (level === null) hideVolumeSoon();
}

function hideVolumeSoon(delay = 1000) {
  clearTimeout(volumeTimer);
  volumeTimer = setTimeout(() => {
    volumeNote.classList.add("leaving");
    volumeTimer = setTimeout(() => { volumeNote.hidden = true; }, 130);
  }, delay);
}

function setPreviewSound(enabled) {
  previewSound = enabled;
  find("#preview-sound").setAttribute("aria-checked", String(enabled));
  attractSoundLabel();
  attractSound(attractItem);
  if (previewVideo) previewVideo.muted = !enabled;
  try { localStorage.setItem("lf:preview-sound", String(enabled)); } catch { /* Session only. */ }
}

const previewNote = find("#preview-note");
let previewNoteTimer;
function togglePreviewSound() {
  // Autoplay restrictions can mute a clip even when preview sound is enabled.
  setPreviewSound(previewVideo.muted);
  const text = t(previewSound ? "Preview sound on" : "Preview sound off");
  previewNote.replaceChildren(glyph(previewSound ? "volume" : "muted"), text);
  showActionNotice(previewNote);
  clearTimeout(previewNoteTimer);
  previewNoteTimer = setTimeout(() => { previewNote.hidden = true; }, 1300);
}
const menuSaveState = find("#menu-save-state");
const menuTitle = find("#menu-title");
const menuSession = find("#menu-session");
const menuGameMark = find("#menu-game-mark");
const menuGameMeta = find("#menu-game-meta");
const menuRestoreState = find("#menu-restore-state");
const stateList = find("#state-list");
const stateReplace = find("#states-replace");
const stateCapture = find("#states-capture");
let choosingReplacement = false;
const stateNote = find("#state-note");
const screenshotNotice = find("#screenshot-status");
const saveWarning = find("#save-warning");
const recordingIndicator = find("#recording-indicator");
function showSaveWarning(message, kind = "state") {
  saveWarning.dataset.kind = kind;
  saveWarning.querySelector("span").textContent = message;
  saveWarning.hidden = !message;
}
let parked = false;
const menuLauncher = find("#menu-launcher");
let quitting = false;
const menuViews = {
  tiles: find("#menu-view-tiles"),
  saves: find("#menu-view-saves"),
  states: find("#menu-view-states"),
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
const menuOptions = find("#menu-options");
let optionsReturnFocus = null;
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
  pause: find("#pause"), mute: find("#mute"),
  cropNes: find("#crop-nes"), sharp: find("#sharp"), fullscreen: find("#fullscreen"), sound: find("#sound"),
  open: find("#open"),
  select: find("#select"),
  leftDifficulty: find("#left-difficulty"),
  rightDifficulty: find("#right-difficulty"),
};
// The page names the system in the rail, not the title. The title is the
// product (WR-06): a refused cartridge names neither system.
const TITLE = "FuturoPlayer";
const NEUTRAL_SCREEN_LABEL = t("Game screen");
const SCREEN_LABELS = {
  a78: t("Atari 7800 game screen"),
  nes: t("NES game screen"), gb: "Game Boy", gbc: "Game Boy Color", sms: "Master System", gg: "Game Gear", md: "Mega Drive",
  pce: "PC Engine", ws: "WonderSwan", wsc: "WonderSwan Color",
  ngpc: "Neo Geo Pocket Color", neogeo: "Neo Geo",
};
// The 1x picture each system can need in CSS pixels: the wider of its TV shape
// and Sharp pixels. The box never forces the page wider than the viewport.
const SCREEN_MINIMUM = {
  a78: {
    ntsc: { width: 320, height: 242 }, // 320 sharp; TV shape is 274 wide
    pal: { width: 333, height: 292 }, // 333 TV shape; sharp is 320 wide
  },
  nes: { width: 293, height: 240 }, // legacy frame for other systems
};
const HELP = {
  a78: t("Arrows move. Z or Space: button 1. X: button 2. Enter: Reset. Right Shift: Select. P: Pause. M: Mute. Esc: Menu."),
  sms: t("Arrows move. Z or Space: button 1. X: button 2. Enter: Pause. P: Pause. M: Mute. Esc: Menu."),
  md: t("Arrows move. Z, X, C: A, B, C. Enter: Start. P: Pause. M: Mute. Esc: Menu."),
  pce: t("Arrows move. Z or Space: I. X: II. Enter: Run. Right Shift: Select. P: Pause. M: Mute. Esc: Menu."),
  ws: t("Arrows move. W, A, S, D: Y pad. Z or Space: A. X: B. Enter: Start. P: Pause. M: Mute. Esc: Menu."),
  wsc: t("Arrows move. W, A, S, D: Y pad. Z or Space: A. X: B. Enter: Start. P: Pause. M: Mute. Esc: Menu."),
  gg: t("Arrows move. Z or Space: button 1. X: button 2. Enter: Start. P: Pause. M: Mute. Esc: Menu."),
  gb: t("Arrows move. Z or Space: A. X: B. Enter: Start. Right Shift: Select. P: Pause. M: Mute. Esc: Menu."),
  gbc: t("Arrows move. Z or Space: A. X: B. Enter: Start. Right Shift: Select. P: Pause. M: Mute. Esc: Menu."),
  nes: t("Arrows move. Z or Space: A. X: B. Enter: Start. Right Shift: Select. P: Pause. M: Mute. Esc: Menu."),
  ngpc: t("Arrows move. Z or Space: A. X: B. Enter: Option. P: Pause. M: Mute. Esc: Menu."),
  neogeo: t("Arrows move. Z or Space: A. X: B. C: C. V: D. Enter: Start. Right Shift: Coin. P: Pause. M: Mute. Esc: Menu."),
};
// The module reports a save state and notice; the page owns the wording.
const SAVE_STATE_COPY = {
  refused: t("This save is damaged or incompatible. Saving is off; you can delete it or keep playing."),
  busy: t("Saves are off in this tab because another tab is playing this game."),
  unavailable: t("Saves aren't available in this browser. You can keep playing."),
  conflict: t("Another tab changed this save. Saving is off in this tab; reload to continue."),
  restored: t("Restored your saved game."),
  deleted: t("Stored save deleted. Saving is off for this game."),
};
const STORED_SAVE_STATES = new Set(["restored", "refused", "conflict"]);
// A save state is explicit and per game. A restore that cannot match the live
// game, build or profile is refused with its own reason; the menu stays open and
// the machine is untouched.
const STATE_REFUSAL_COPY = {
  game: t("Saved for a different game."),
  build: t("Saved by a different build."),
  profile: t("Saved with a different game setting."),
  extent: t("Saved by a different build."),
  payload: t("This state is damaged."),
  digest: t("This state is damaged."),
  unavailable: t("Save states aren't available in this browser."),
};
const PULSE_MS = 120; // an assistive-technology activation has no hold
const BEZEL = 12; // the frame's 6 px padding on each side; no border when loaded
let fileName = "";
let systemName = "a78"; // until a loaded game says otherwise
let regionName = "ntsc"; // the loaded game's region, for the screen minimum
let latest = { state: "idle", muted: false };
let reloading = false; // keeps the Reloading copy visible until the load settles
let player = null;
let historyKey = null;
let menuOpen = false; // the explicit state, so the fade never lies to the rail
let menuPaused = false; // the menu paused a running game and should resume it

let previousState = "idle";
// Recents: the browser store is the fallback; the desktop shell answers with a
// names-only list and ids, which replaces it. A shell entry has an id; a
// browser entry does not, so the click behaviour follows the entry shape.
let recentsStore = null;
let recentsItems = [];
let discovering = false;
let discoveryPool = [];
let discoveryRoots = "";
let discoveryItems = [];
let discoveryRun = 0;
let warmedSuggestions = [];
let warmedRoots = "";
const discoverButton = find("#discover-games");
const shufflePicks = find("#shuffle-picks");
const discoveryStatus = find("#discovery-status");
let focusRecentOnReturn = false;
let recentsSource = "browser";
let recordPending = Promise.resolve();
let pendingRecord = false;
// Controller state is quiet: one line in the rail and one in the menu. The
// keyboard and assistive-technology paths stay complete either way.
let controllerConnected = false;
let switchPad = false;
let controllerName = "Controller";
let nativePad = null;
let playerDevice = null;
const family = pad => {
  const id = pad?.id ?? "";
  if (/Nintendo|Switch Pro|057e/i.test(id)) return "Switch Pro Controller";
  if (/Xbox|XInput|045e/i.test(id)) return "Xbox controller";
  if (/DualSense|0ce6/i.test(id)) return "DualSense";
  if (/DualShock|Wireless Controller|054c/i.test(id)) return "DualShock";
  return "Controller";
};
const deviceKey = pad => pad === nativePad ? "mac" : String(pad.index ?? 0);
// The web core takes one input mask. Use the same device for launcher,
// menus and gameplay, including when the desktop supplies a native pad.
function connectedPads(pads) {
  const connected = Array.from(pads).filter(pad => pad && pad.connected !== false);
  if (!nativePad) return connected;
  return [nativePad, ...connected.filter(pad => family(pad) !== family(nativePad))];
}
function playerPad(pads) {
  const usable = pads.filter(pad => pad.mapping === "standard");
  return usable.find(pad => deviceKey(pad) === playerDevice) ?? usable[0] ?? null;
}

let currentPads = [];
const guideDiagram = find(".controller-diagram").cloneNode(true);
guideDiagram.setAttribute("aria-hidden", "true");
guideDiagram.removeAttribute("aria-label");
// The two SVGs need independent gradient, pattern and shape identifiers.
for (const element of guideDiagram.querySelectorAll("[id]")) element.id = "guide-" + element.id;
for (const element of guideDiagram.querySelectorAll("[href], [fill]")) {
  for (const attr of ["href", "fill"]) {
    const value = element.getAttribute(attr);
    if (value?.includes("#pad-")) element.setAttribute(attr, value.replace("#pad-", "#guide-pad-"));
  }
}
find("#game-controls-diagram").append(guideDiagram);
const inputLabels = pad => {
  const name = family(pad);
  if (name === "Switch Pro Controller") return ["B", "A", "Y", "X", "L", "R", "ZL", "ZR", "−", "+"];
  if (name === "DualShock" || name === "DualSense") {
    return [t("Cross"), t("Circle"), t("Square"), "Triangle", "L1", "R1", "L2", "R2", t("Share"), "Options"];
  }
  return ["A", "B", "X", "Y", "LB", "RB", "LT", "RT", t("Back"), "Start"];
};
function renderGameControls(system = systemName, game = fileName) {
  keyboardTab.setAttribute("aria-expanded", "false");
  const pad = playerPad(currentPads);
  const name = family(pad);
  const labels = inputLabels(pad);
  const switchPro = name === "Switch Pro Controller";
  const mapping = systems[system].pad;
  const title = game.replace(/\.(nes|a78|bin|gbc?|sms|gg|md|gen|pce|wsc?|ngc|ngp|gnmv)$/i, "").replace(/(?:\s*\([^()]*\))+$/, "").trim();
  const asteroids = system === "a78" && /^asteroids$/i.test(title);
  const lolo = system === "nes" && /^adventures of lolo$/i.test(title);
  const guide = find("#game-controls-map");
  find("#game-controls-title").textContent = title || systemLabelOf(system);
  find("#guide-system").textContent = systemLabelOf(system);
  const preview = find("#guide-preview");
  const item = menuOpen ? currentGameItem() : cardMedia.get(optionTarget)?.item;
  const image = item?.artwork || item?.titleArt || item?.screenshot;
  const art = find("#guide-art");
  preview.hidden = !menuOpen || Boolean(image);
  if (image) {
    const thumbnail = art ?? document.createElement("img");
    thumbnail.id = "guide-art";
    thumbnail.className = "rail-symbol";
    thumbnail.alt = "";
    thumbnail.src = image;
    if (!art) preview.before(thumbnail);
  } else art?.remove();
  if (!preview.hidden) drawThumbnail(preview);
  guideDiagram.classList.toggle("switch-two", pad?.id === "Nintendo Switch 2 Pro Controller");
  guideDiagram.classList.toggle("switch-pro", switchPro);
  guideDiagram.setAttribute("viewBox", switchPro ? "0 0 640 440" : "0 0 640 400");
  for (const button of guideDiagram.querySelectorAll("[data-pad]")) {
    const index = Number(button.dataset.pad);
    const label = button.querySelector("text");
    if (label && labels[index]) label.textContent = labels[index];
    if (index === 16) {
      const homeLabel = homeButtonLabel(name);
      button.querySelector('[data-glyph="home"]')?.remove();
      const icon = homeLabel === "Home" ? glyph("home") : null;
      label.textContent = icon ? "" : homeLabel;
      if (icon) {
        icon.setAttribute("x", "308");
        icon.setAttribute("y", "162");
        icon.setAttribute("width", "24");
        icon.setAttribute("height", "24");
        button.append(icon);
      }
    }
    if (index === 17) button.toggleAttribute("hidden", !switchPro);
    const gameInput = Object.hasOwn(mapping, index) && !(lolo && mapping[index] === "b");
    button.toggleAttribute("data-mapped", gameInput || index === 10 || index === 16);
  }
  guide.replaceChildren();
  function add(keys, action, symbol = null) {
    const term = document.createElement("dt");
    const icon = symbol ? glyph(symbol) : null;
    if (icon) {
      const badge = document.createElement("kbd");
      badge.className = "guide-icon";
      badge.title = t(symbol === "home" ? "Home" : "Directional pad");
      badge.setAttribute("aria-label", badge.title);
      badge.append(icon);
      term.append(badge);
      keys = [];
    }
    for (const key of keys) {
      const badge = document.createElement("kbd");
      badge.textContent = key;
      term.append(badge);
    }
    const description = document.createElement("dd");
    description.textContent = action;
    guide.append(term, description);
  }
  if (asteroids) {
    add(["←", "→"], t("Rotate"));
    add(["↑"], t("Thrust"));
    add(["↓"], t("Hyperspace"));
    add([labels[0], labels[1]], t("Fire"));
  } else if (system === "md" || system === "neogeo") {
    add(["↑", "↓", "←", "→"], t("Move"), "dpad");
    const order = system === "md" ? [2, 0, 1] : [0, 1, 2, 3];
    for (const index of order) add([labels[index]], mapping[index].toUpperCase());
  } else {
    add(["↑", "↓", "←", "→"], t("Move"), "dpad");
    const actions = {
      a: lolo ? t("Magic shot or power") : ["nes", "gb", "gbc", "ngpc", "ws", "wsc"].includes(system) ? "A"
        : system === "pce" ? "I" : t("Button 1"),
      b: ["nes", "gb", "gbc", "ngpc", "ws", "wsc"].includes(system) ? "B" : system === "pce" ? "II" : t("Button 2"),
    };
    for (const index of [0, 1]) {
      if (lolo && mapping[index] === "b") continue;
      add([labels[index]], actions[mapping[index]]);
    }
  }
  if (system === "ws" || system === "wsc") add([t("Right stick")], t("Y pad"));
  if (!["sms", "gg", "md", "ngpc", "ws", "wsc"].includes(system)) {
    add([labels[8]], system === "neogeo" ? t("Coin") : lolo ? t("Give up") : "Select");
  }
  add([labels[9]], system === "sms" ? t("Pause") : system === "ngpc" ? "Option" : system === "pce" ? "Run" : system !== "a78" ? "Start" : t("Reset"));
  const homeLabel = homeButtonLabel(name);
  add([homeLabel], t("Open or close the menu"), homeLabel === "Home" ? "home" : null);
  if (pad?.id === "Nintendo Switch 2 Pro Controller") add(["C"], t("Mute"));
}

// Save states: the store is optional (a browser without IndexedDB keeps the
// menu honest), the identity comes from the last successful load, and the list
// is rebuilt only when it changes so a status line never steals focus.
let stateStore = null;
let stateIdentity = null;
let stateItems = [];
let stateListOpen = false;

// The picker offers only what this build has a core for.
if (files) {
  input.accept = input.accept.split(",")
    .filter(extension => !OPTIONAL_EXTENSIONS[extension] || files[OPTIONAL_EXTENSIONS[extension]])
    .join(",");
}

// The home surface is optional: a page built without the module keeps the
// single file picker. It owns only names, opaque ids and enums; the page never
// receives a path.
const home = typeof createHome === "function"
  ? createHome({
    onOpenFile: file => { void openChosenFile(file); },
    onGameRow: updateFavoriteCard,
    icon: icons?.icon ?? null,
    t,
    systems: Object.keys(files ?? {}).filter(key => files[key]?.module),
  })
  : null;

const isLoaded = () => !parked && ["playing", "paused", "suspended"].includes(latest.state);

// The machine's label and its own mark, shared by the rail, the recents rows
// and the host contract.
const systemLabelOf = system => (system === "neogeo" ? "Neo Geo" : system === "ngpc" ? "Neo Geo Pocket Color" : system === "md" ? "Mega Drive" : system === "sms" ? "Master System" : system === "gg" ? "Game Gear" : system === "pce" ? "PC Engine" : system === "ws" ? "WonderSwan" : system === "wsc" ? "WonderSwan Color" : system === "gb" ? "Game Boy" : system === "gbc" ? "Game Boy Color" : system === "nes" ? "NES" : system === "a78" ? "Atari 7800" : t("Game"));
const systemGlyph = system => glyph("system-" + system) ?? glyph("cartridge");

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
  if (!isLoaded() || menuOpen || transport || latest.state !== "playing") return;
  if (rail.contains(document.activeElement) || deck.contains(document.activeElement)) return;
  setChrome(false);
}
function showChrome({ hold = false } = {}) {
  if (!menuOpen && document.body.hasAttribute("data-controller-input")) return;
  setChrome(true);
  clearTimeout(chromeTimer);
  if (!hold) chromeTimer = setTimeout(hideChromeIfIdle, CHROME_IDLE_MS);
}
const holdChrome = () => showChrome({ hold: true });

function message({ state, code, detail, audioBlocked, system }) {
  if (state === "loading") return t("Loading game...");
  if (state === "playing") {
    if (audioBlocked) return t("Playing without sound. Select Turn on sound.");
    if (["gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc", "ngpc", "neogeo"].includes(system)) return t`Playing ${systemLabelOf(system)}.`;
    return (system ?? systemName) === "nes"
      ? t("Playing your NES game.")
      : t("Playing your Atari 7800 game.");
  }
  if (state === "paused") return t("Paused. Select Resume to continue.");
  if (state === "suspended") return t("Paused while you are away.");
  // The idle launcher says nothing: the file action is right there.
  if (state !== "error") return "";
  if (code === "unsupported") {
    // A missing BIOS or shell says nothing about the cartridge.
    return detail?.startsWith("Neo Geo Pocket Color ")
      ? `${t(detail)}.`
      : t`This cartridge is not supported: ${t(detail)}.`;
  }
  if (detail === "startup") return t("The player could not start. Reload the page.");
  if (detail === "stopped") {
    return t("The game stopped unexpectedly.");
  }
  return t("This game could not be loaded.");
}

// A game-load failure is announced on the status line and shown where the
// picture would be, with the next action beneath it.
function showError(text) {
  if (status.textContent === text && refusalText.textContent) return;
  showStateNote("");
  status.textContent = text;
  status.setAttribute("role", "alert");
  status.classList.add("error");
  refusalText.textContent = text;
  refusalReport = text;
}

// A save-file problem keeps the game loaded, so it belongs in the save line.
function showSaveError(text) {
  saveLine.textContent = text;
  saveLine.classList.add("error");
  saveLine.setAttribute("role", "alert");
}

function showReloading() {
  reloading = true;
  status.textContent = t("Reloading game...");
  status.setAttribute("role", "status");
  status.classList.remove("error");
}

function noneCopy(update) {
  // The player does not need to know which chip is missing, only that their
  // progress will not be kept.
  return t("This game doesn't save your progress.");
}

function saveText(update) {
  if (update.saveState === "none") return noneCopy(update);
  // A terminal verdict outranks the transient status. "restored" is an
  // acknowledgement, so a later Saving/Saved/error still replaces it.
  if (update.saveState && update.saveState !== "restored" &&
      SAVE_STATE_COPY[update.saveState]) {
    return SAVE_STATE_COPY[update.saveState];
  }
  if (update.saveStatus === "saving") return t("Saving...");
  if (update.saveNotice) return t(update.saveNotice);
  if (update.saveStatus === "saved") return t("Saved");
  if (update.saveStatus === "error") return t("Couldn't save");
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
  return controllerConnected ? t(controllerName) : t("No controller");
}

// The rail meta stays quiet: the region and SaveKey for a 7800 game, then the
// controller state. The controller state is shown for both systems.
function railMetaParts(update) {
  const parts = [systemLabel()];
  if (systemName === "a78") {
    parts.push(regionName === "pal" ? "PAL" : "NTSC");
    const on = update.saveKey === "declared" || update.saveKey === "attached"
      || update.saveDevice === "hsc";
    parts.push(on ? t("SaveKey on") : t("SaveKey off"));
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

function homeButtonLabel(name) {
  if (name === "Xbox controller") return "Xbox";
  if (name === "DualShock" || name === "DualSense") return "PS";
  return "Home";
}

function updateMenuController() {
  const text = switchPad
    ? t("A Select · B Back · Home Menu")
    : controllerConnected
      ? t`${t(controllerName)} connected. ${homeButtonLabel(controllerName)} opens this menu.`
    : t("No controller connected.");
  if (menuController.textContent !== text) menuController.textContent = text;
  const shortcut = menuOptions.querySelector("kbd");
  shortcut.hidden = !controllerConnected;
  shortcut.textContent = inputLabels(playerPad(currentPads))[9];
}

// --- Recents -------------------------------------------------------------

const isShellRecents = () => recentsSource === "shell";
const shellPresent = () => document.documentElement.dataset.shell === "desktop";
const recentName = item =>
  (typeof item?.name === "string" && item.name ? item.name : t("Untitled game"));

// The launcher shows the names; a loaded page clears the row so a long display
// name never sits in the loaded document. A browser entry reopens the picker
// because a page cannot reopen a file it no longer holds; a shell entry opens
// by id and the path stays in the shell.
function describeRecent(item) {
  recentDescription.textContent = item?.description ?? "";
  recentSource.hidden = item?.source !== "screenscraper";
  if (!recentSource.hidden) recentSource.href = "https://www.screenscraper.fr/";
  recentDetails.hidden = !item?.description || !cyclingCard?.hasAttribute("data-preview");
  if (!recentDetails.hidden) positionPreview();
}

function positionPreview() {
  if (recentDetails.hidden || !cyclingCard?.isConnected) return;
  const area = recentsBox.getBoundingClientRect();
  const row = cyclingCard.parentElement;
  const card = row.getBoundingClientRect();
  const list = recentsList.getBoundingClientRect();
  const layout = getComputedStyle(recentsList);
  const inset = parseFloat(layout.paddingLeft);
  const leftEdge = list.left + inset;
  const rightEdge = list.left + recentsList.clientWidth - inset;
  // Follow the actual tracks, including the shorter last row in All Games.
  let left = card.left;
  let right = card.right;
  for (const sibling of [row.nextElementSibling, row.previousElementSibling]) {
    if (!sibling?.querySelector("[data-game-system]")) continue;
    const neighbor = sibling.getBoundingClientRect();
    if (neighbor.top !== card.top || neighbor.left < leftEdge - 1 || neighbor.right > rightEdge + 1) continue;
    left = Math.min(left, neighbor.left);
    right = Math.max(right, neighbor.right);
    break;
  }
  if (left < leftEdge - 1 || right > rightEdge + 1 || card.width > (rightEdge - leftEdge) / 2) {
    left = leftEdge;
    right = rightEdge;
  }
  recentDetails.style.left = left - area.left + "px";
  recentDetails.style.width = right - left + "px";
  const gap = parseFloat(layout.rowGap);
  recentDetails.style.setProperty("--preview-gap", gap + "px");
  const below = card.bottom + gap;
  const tools = find(".home-status").getBoundingClientRect();
  const limit = tools.height ? tools.top - gap : innerHeight - 12;
  const above = below + recentDetails.offsetHeight > limit;
  recentDetails.toggleAttribute("data-above", above);
  const top = above ? card.top - recentDetails.offsetHeight - gap : below;
  recentDetails.style.top = Math.max(8, top) - area.top + "px";
}

function receiveMetadata(data) {
  const item = recentsItems.find(entry => entry.id === data.id && entry.contentSha256 === data.contentSha256);
  if (!item) return;
  if (Object.keys(data).every(key => item[key] === data[key])) return;
  Object.assign(item, data);

  if (item.contentSha256 && item.contentSha256 === stateIdentity?.contentSha256) {
    updateRailArt(item);
    if (menuOpen) updatePauseArt(item);
  }
  if (gameOptions.open && optionTarget === menuOptions && menuOptions.dataset.recentId === item.id) {
    preparePauseOptions();
    updateGameInfo(menuOptions);
  }
  const button = [...recentsList.querySelectorAll(".recents-item")].find(row => row.dataset.recentId === item.id);
  if (!button) return;
  if (button === cyclingCard) describeRecent(item);
  const media = cardMedia.get(button);
  if (media) {
    Object.assign(media.item, data);
      refreshHighlights(button);
    if (gameOptions.open && optionTarget === button) updateGameInfo(button);
  }
}

const cardMedia = new WeakMap();
let cyclingCard = null;
let previewTimer;
let galleryIndex = 0;
let previewVideo = null;
let previewRead = 0;
let galleryMedia = [];

function stopPreviewVideo() {
  previewRead++;
  if (!previewVideo) return;
  const video = previewVideo;
  previewVideo = null;
  video.pause();
  const dispose = () => {
    URL.revokeObjectURL(video.src);
    video.remove();
  };
  if (!video.classList.contains("playing") || !video.isConnected || document.hidden ||
      matchMedia("(prefers-reduced-motion: reduce)").matches) return dispose();
  video.classList.remove("playing");
  // Release the player immediately, but let the paused frame fade back to art.
  void video.offsetWidth;
  const transitions = video.getAnimations();
  if (transitions.length) Promise.allSettled(transitions.map(animation => animation.finished)).then(dispose);
  else dispose();
}

function gameBox(image) {
  const frame = document.createElement("span");
  frame.className = "cover-art";
  const box = document.createElement("span");
  box.className = "game-box";
  frame.append(box);
  if (!image) return frame;
  const sizeBox = () => {
    if (image.naturalHeight) box.style.setProperty("--ratio", image.naturalWidth / image.naturalHeight);
  };
  if (image.naturalWidth) sizeBox();
  else image.addEventListener("load", sizeBox, { once: true });
  box.append(image);
  return frame;
}

function generatedCover(title, system) {
  const frame = gameBox();
  frame.setAttribute("aria-hidden", "true");
  const box = frame.firstElementChild;
  box.classList.add("generated-cover");
  const palette = [195, 228, 268, 330, 15, 155];
  let hash = 0;
  for (const letter of title) hash = (hash * 31 + letter.codePointAt(0)) >>> 0;
  box.style.setProperty("--hue", palette[hash % palette.length]);
  const label = document.createElement("span");
  label.textContent = systemLabelOf(system);
  const name = document.createElement("strong");
  name.textContent = title;
  box.append(label, name);
  return frame;
}

function showHighlight(button, index) {
  const media = cardMedia.get(button);
  const sources = media?.sources;
  if (!sources?.length || !button.isConnected) return;
  media.index = (index + sources.length) % sources.length;
  const thumb = button.querySelector(".recents-thumb, .cover-art, .recents-preview");
  const image = document.createElement("img");
  image.className = "recents-preview";
  image.alt = "";
  image.onload = () => {
    if (!thumb?.isConnected || media.sources[media.index] !== image.src) return;
    if ((thumb.src ?? thumb.querySelector("img")?.src) === image.src) return;
    const ratio = image.naturalWidth / image.naturalHeight;
    const cover = image.src === media.item.artwork;
    image.classList.toggle("fill-frame", !cover && ratio >= 1.15 && ratio <= 1.55);
    thumb.replaceWith(cover ? gameBox(image) : image);
    // A raised box would extend past the incoming image during a crossfade.
    if (thumb.matches(".recents-preview") && !matchMedia("(prefers-reduced-motion: reduce)").matches) {
      const previous = thumb.cloneNode(true);
      previous.classList.add("previous-preview");
      button.append(previous);
      previous.animate([{ opacity: 1 }, { opacity: 0 }], {
        duration: 150, easing: "cubic-bezier(.22,1,.36,1)",
      }).finished.then(() => previous.remove(), () => previous.remove());
    }
    if (gameOptions.open && optionTarget === button && !galleryMedia.length) updateGameInfo(button);
  };
  image.onerror = () => {
    if (media.sources[media.index] !== image.src) return;
    media.sources.splice(media.index, 1);
    showHighlight(button, media.index);
  };
  image.src = sources[media.index];
}

async function playClip(container, clip, onError) {
  stopPreviewVideo();
  if (typeof clip === "string") {
    const read = previewRead;
    clip = await window.lfReadPreviewClip?.(clip)?.catch(() => null);
    if (read !== previewRead || !container.isConnected || document.hidden) return;
    if (!(clip instanceof Uint8Array) || !clip.length) return onError();
  }
  const video = document.createElement("video");
  previewVideo = video;
  video.className = "recents-video";
  video.muted = !previewSound;
  video.volume = 0.4;
  video.loop = true;
  video.playsInline = true;
  const type = String.fromCharCode(...clip.subarray(4, 8)) === "ftyp" ? "video/mp4" : "video/webm";
  video.src = URL.createObjectURL(new Blob([clip], { type }));
  container.append(video);
  video.addEventListener("error", () => {
    if (previewVideo !== video) return;
    stopPreviewVideo();
    onError();
  }, { once: true });
  video.addEventListener("playing", () => {
    // An invisible video can be skipped by the compositor. "playing" already
    // guarantees decoded data, even when a frame callback would never fire.
    if (previewVideo === video && video.isConnected && video.readyState >= 2) video.classList.add("playing");
  }, { once: true });
  video.play().catch(error => {
    if (previewVideo !== video) return;
    if (error.name === "NotAllowedError" && !video.muted) {
      video.muted = true;
      return video.play().catch(() => {
        if (previewVideo === video) { stopPreviewVideo(); onError(); }
      });
    }
    stopPreviewVideo();
    onError();
  });
}

function cycleHighlights(button) {
  if (cyclingCard === button) return;
  const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)").matches;
  stopPreviewVideo();
  clearTimeout(previewTimer);
  if (cyclingCard) {
    cyclingCard.removeAttribute("data-preview");
    showHighlight(cyclingCard, 0);
  }
  recentDetails.hidden = true;
  if (button) {
    previewTimer = setTimeout(() => {
      if (!button.isConnected || button.closest("[hidden]") || gameOptions.open || document.hidden) return;
      button.setAttribute("data-preview", "");
      const media = cardMedia.get(button);
      describeRecent(media?.item);
      if (!reducedMotion) {
        const clips = [media?.item.video, media?.item.personal].filter(clip =>
          clip === true || (clip instanceof Uint8Array && clip.byteLength && clip.byteLength <= 24 * 1024 * 1024));
        const playNext = () => {
          if (cyclingCard !== button || document.hidden || gameOptions.open) return;
          const clip = clips.shift();
          if (clip) playClip(button, clip === true ? media.item.contentSha256 : clip, playNext);
        };
        playNext();
      }
    }, 450);
  }
  cyclingCard = button;
}

function refreshHighlights(button) {
  const media = cardMedia.get(button);
  const { item, shot, state } = media;
  const sources = [item.artwork, item.titleArt, item.screenshot, shot,
    ...(state?.highlights ?? []), shot?.fallback];
  media.sources = [...new Set(sources.filter(source => typeof source === "string" &&
    source.length <= 512 * 1024 && /^data:image\/(?:png|jpeg|webp);base64,/.test(source)))];
  if (cyclingCard !== button || !button.hasAttribute("data-preview")) showHighlight(button, 0);
}

function cardPosition(card) {
  if (!card?.matches(".recents-item[data-game-system]")) return null;
  const item = cardMedia.get(card)?.item;
  const visible = [...recentsList.querySelectorAll("li:not([hidden]) [data-game-system]")];
  return {
    id: item?.id, digest: item?.contentSha256, name: card.dataset.gameName,
    system: card.dataset.gameSystem, filter: recentSystem, index: visible.indexOf(card),
    scroll: recentsList.scrollTop,
  };
}

function restorePosition(position) {
  if (!position || recentsBox.hidden || document.body.dataset.mode !== "launcher") return;
  const cards = [...recentsList.querySelectorAll("li:not([hidden]) [data-game-system]")];
  const card = cards.find(button => {
    const item = cardMedia.get(button)?.item;
    if (position.digest) return item?.contentSha256 === position.digest;
    if (position.id) return item?.id === position.id;
    return button.dataset.gameName === position.name && button.dataset.gameSystem === position.system;
  }) ?? cards[Math.min(position.index, cards.length - 1)];
  const filter = recentFilters.querySelector('[aria-pressed="true"]');
  (card ?? filter)?.focus({ preventScroll: true });
  recentsList.scrollTop = position.scroll;
}

function filterRecents(system, reset = true) {
  recentSystem = system;
  cycleHighlights(null);
  for (const button of recentFilters.children) {
    button.setAttribute("aria-pressed", String(button.dataset.system === system));
  }
  for (const card of recentsList.querySelectorAll("[data-game-system]")) {
    card.parentElement.hidden = system === "favorites"
      ? !card.hasAttribute("data-favorite")
      : system !== "all" && card.dataset.gameSystem !== system;
  }
  const empty = find("#empty-filter");
  empty.hidden = system !== "favorites" || !!recentsList.querySelector("li:not([hidden]) [data-game-system]");
  if (reset) recentsList.scrollTop = 0;
}

function updateRecentFilters() {
  recentFilters.hidden = !recentsList.classList.contains("all-games");
  if (recentFilters.hidden) {
    find("#empty-filter").hidden = true;
    if (recentSystem !== "all") filterRecents("all");
    return;
  }
  const counts = new Map();
  const cards = recentsList.querySelectorAll("[data-game-system]");
  const filters = ["all"];
  if (!discovering) {
    filters.push("favorites");
    counts.set("favorites", recentsList.querySelectorAll("[data-favorite]").length);
  }
  for (const item of discovering ? discoveryPool : cards) {
    const system = discovering ? item.system : item.dataset.gameSystem;
    counts.set(system, (counts.get(system) ?? 0) + 1);
  }
  const focused = recentFilters.contains(document.activeElement) ? document.activeElement.dataset.system : null;
  recentFilters.replaceChildren();
  for (const system of [...filters, ...Object.keys(systems).filter(key => key !== "bin")]) {
    const count = system === "all" ? (discovering ? discoveryPool.length : cards.length) : counts.get(system) ?? 0;
    const button = document.createElement("button");
    button.type = "button";
    button.className = "button compact";
    button.dataset.system = system;
    button.disabled = !count && system !== recentSystem;
    button.textContent = system === "all" ? t("All games") : system === "favorites" ? t("Favorites") : systemLabelOf(system);
    if (system === "favorites") button.prepend(glyph("star"));
    else if (system !== "all") {
      const icon = glyph("system-" + system);
      if (icon) button.prepend(icon);
    }
    const total = document.createElement("span");
    total.textContent = String(count);
    button.append(total);
    button.addEventListener("click", () => {
      if (!discovering) return filterRecents(system);
      if (recentSystem === system) return;
      recentSystem = system;
      shuffleDiscovery();
    });
    recentFilters.append(button);
  }
  filterRecents(recentSystem, false);
  if (focused) (recentFilters.querySelector('[data-system="' + focused + '"]:enabled') ?? recentFilters.firstElementChild).focus();
}

function discoveryKey(system, name) {
  return system + ":" + name.replace(/\.[^.]+$/, "").replace(/(?:\s*\([^()]*\))+$/, "").trim().toLowerCase();
}

function playedKeys() {
  try {
    const keys = JSON.parse(localStorage.getItem("lf:played-titles") ?? "[]");
    return new Set(Array.isArray(keys) ? keys : []);
  } catch {
    return new Set();
  }
}

function shuffleDiscovery({ preserve = false } = {}) {
  const previous = new Set(discoveryItems);
  const pool = discoveryPool.filter(item => recentSystem === "all" || item.system === recentSystem);
  if (!pool.length && recentSystem !== "all") {
    recentSystem = "all";
    pool.push(...discoveryPool);
  }
  for (let i = pool.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [pool[i], pool[j]] = [pool[j], pool[i]];
  }
  const order = item => previous.has(item) ? (preserve ? -1 : 2) : item.artwork || item.titleArt || item.screenshot ? 0 : 1;
  pool.sort((a, b) => order(a) - order(b));
  recentsBox.hidden = !pool.length;
  const grid = getComputedStyle(recentsList);
  const columns = grid.gridTemplateColumns.split(" ").filter(value => parseFloat(value) > 0).length;
  const width = parseFloat(grid.gridTemplateColumns) || 220;
  const rowHeight = width * .75 + 76 + parseFloat(grid.rowGap);
  const rows = Math.max(1, Math.ceil((find("#recent-games").clientHeight - recentFilters.offsetHeight) / rowHeight));
  const count = Math.min(36, Math.max(1, columns) * rows);
  // Give small collections a place alongside systems with hundreds of games.
  const bySystem = new Map();
  const picks = new Set(preserve ? discoveryItems.filter(item => pool.includes(item)) : []);
  for (const item of pool) {
    if (!bySystem.has(item.system)) bySystem.set(item.system, item);
  }
  for (const item of bySystem.values()) picks.add(item);
  for (const item of pool) {
    if (picks.size >= count) break;
    picks.add(item);
  }
  discoveryItems = [...picks].slice(0, count);
  shufflePicks.disabled = pool.length <= count;
  discoveryStatus.hidden = pool.length > 0;
  discoveryStatus.textContent = t("No unplayed games found in your folders.");
  renderRecents();
  void loadDiscoveryArt();
}

async function loadDiscoveryArt() {
  if (!window.lfHome?.artwork) return;
  const batch = discoveryItems;
  const cards = recentsList.querySelectorAll("[data-game-system]");
  let next = 0;
  async function loadNext(details = false) {
    while (next < batch.length && discovering && batch === discoveryItems) {
      const index = next++;
      const item = batch[index];
      const card = cards[index];
      // A warmed title screen may predate a cover added by the library sync.
      if (!card || (details ? item.detailsReady : item.artwork)) continue;
      const art = await window.lfHome.artwork(item.id, details).catch(() => null);
      if (!art || !card.isConnected || batch !== discoveryItems) continue;
      const changed = ["artwork", "titleArt", "screenshot"].some(key => art[key] && art[key] !== item[key]);
      Object.assign(item, art);
      if (card === cyclingCard) describeRecent(item);
      if (details) item.detailsReady = true;
      if (changed) refreshHighlights(card);
      if (optionTarget === card && gameOptions.open) updateGameInfo(card);
    }
  }
  await Promise.all([loadNext(), loadNext(), loadNext()]);
  next = 0;
  await loadNext(true);
}

async function warmDiscovery() {
  if (discovering || !window.lfHome?.artwork || document.body.dataset.mode !== "launcher") return;
  const roots = home.getRoots();
  if (!roots.length) return;
  warmedRoots = roots.map(root => root.id).join(",");
  const played = playedKeys();
  for (const item of recentsItems) played.add(discoveryKey(item.system, item.name));
  const candidates = [];
  for (const root of roots.slice(0, 8)) {
    if (discovering || document.body.dataset.mode !== "launcher") return;
    const result = await window.lfHome.list(root.id).catch(() => null);
    if (!result?.ok) continue;
    const games = result.entries.filter(entry => entry.kind === "file" && entry.supported &&
      Object.hasOwn(systems, entry.system) && !played.has(discoveryKey(entry.system, entry.name)));
    for (let i = 0; games.length && i < 3; i++) {
      const index = Math.floor(Math.random() * games.length);
      candidates.push(games.splice(index, 1)[0]);
    }
  }
  warmedSuggestions = candidates.slice(0, 12);
  for (const item of warmedSuggestions) {
    if (discovering || document.body.dataset.mode !== "launcher") return;
    const art = await window.lfHome.artwork(item.id).catch(() => null);
    if (art) Object.assign(item, art);
  }
}

function discoveryPlayed() {
  const played = playedKeys();
  for (const item of recentsItems) played.add(discoveryKey(item.system, item.name));
  return played;
}

async function discoverGames() {
  const run = ++discoveryRun;
  // The desktop CLI can add folders while the launcher is open.
  await home.refresh();
  if (run !== discoveryRun) return;
  const roots = home.getRoots().map(root => root.id).join(",");
  const played = discoveryPlayed();
  if (roots !== discoveryRoots) discoveryPool = [];
  discoveryRoots = roots;
  discoveryPool = discoveryPool.filter(item => !played.has(discoveryKey(item.system, item.name)));
  discoveryItems = discoveryItems.filter(item => discoveryPool.includes(item));
  if (discoveryPool.length) shuffleDiscovery({ preserve: true });
  else renderRecents();
  const queue = home.getRoots().map(root => [root.id, null]);
  const candidates = new Map();
  let incomplete = false;
  let scanned = 0;
  discoveryStatus.textContent = t("Finding games…");
  discoveryStatus.hidden = discoveryItems.length > 0;
  shufflePicks.disabled = true;
  for (let i = 0; i < queue.length && i < 20 && scanned < 3000; i++) {
    const [root, folder] = queue[i];
    const result = await window.lfHome.list(root, folder).catch(() => null);
    if (run !== discoveryRun) return;
    if (!result?.ok) {
      incomplete = true;
      continue;
    }
    scanned += result.entries.length;
    for (const entry of result.entries) {
      if (entry.kind === "folder") queue.push([root, entry.id]);
      else if (entry.supported && Object.hasOwn(systems, entry.system)) {
        const key = discoveryKey(entry.system, entry.name);
        if (!played.has(key)) candidates.set(key, { ...entry, name: entry.name.replace(/\.[^.]+$/, "") });
      }
    }
  }
  if (warmedRoots === home.getRoots().map(root => root.id).join(",")) {
    for (const item of warmedSuggestions) {
      const match = candidates.get(discoveryKey(item.system, item.name));
      if (match?.id === item.id) {
        for (const field of ["artwork", "titleArt", "screenshot"]) {
          if (item[field]) match[field] = item[field];
        }
      }
    }
  }
  if (incomplete) {
    for (const item of discoveryPool) {
      const key = discoveryKey(item.system, item.name);
      if (!candidates.has(key)) candidates.set(key, item);
    }
  }
  const currentPlayed = discoveryPlayed();
  discoveryPool = [...candidates.values()].filter(item => !currentPlayed.has(discoveryKey(item.system, item.name)));
  discoveryItems = discoveryItems.map(item => candidates.get(discoveryKey(item.system, item.name)));
  shuffleDiscovery({ preserve: true });
  if (returnPosition) {
    restorePosition(returnPosition);
    returnPosition = null;
  } else if (document.activeElement === find("#library-done")) recentsList.querySelector("[data-game-system]")?.focus();
}

function renderRecents() {
  cycleHighlights(null);
  let items = discovering ? discoveryItems : recentsItems;
  if (parked && !discovering) {
    const contentSha256 = stateIdentity?.contentSha256;
    const name = fileName.split(/[\\/]/).pop().replace(/\.[^.]+$/, "").slice(0, 80);
    const match = recentsItems.find(item => contentSha256 && item.contentSha256 === contentSha256)
      ?? recentsItems.find(item => item.system === systemName && item.name === name);
    const active = { name, system: systemName, ...match, contentSha256, active: true };
    items = [active, ...recentsItems.filter(item => item !== match)];
  }
  const visible = document.body.dataset.mode === "launcher" && items.length > 0;
  recentsBox.hidden = !visible;
  recentDetails.hidden = true;
  // Keep the empty state out of the loaded game.
  if (homeRecentsEmpty) {
    homeRecentsEmpty.hidden = discovering || visible || document.body.dataset.mode !== "launcher";
    const destination = visible ? moreGames : homeRecentsEmpty;
    if (discoverButton.parentElement !== destination) destination.append(discoverButton);
  }
  if (!visible) {
    focusRecentOnReturn = false;
    recentsList.replaceChildren(moreGames);
    recentsNote.hidden = true;
    recentsNote.textContent = "";
    return;
  }
  const focused = document.activeElement;
  const restoreFocus = recentsList.contains(focused);
  const previousPosition = cardPosition(focused?.closest("li")?.querySelector("[data-game-system]"));
  recentsList.replaceChildren(moreGames);
  const rows = [];
  for (const item of items) {
    const row = document.createElement("li");
    const button = document.createElement("button");
    button.type = "button";
    button.className = "button recents-item";
    button.dataset.gameSystem = item.system ?? "";
    button.dataset.gameName = item.name;
    if (item.contentSha256) button.dataset.digest = item.contentSha256;
    button.setAttribute("aria-description", t("Game options"));
    button.setAttribute("aria-keyshortcuts", item.active ? "+ F X" : "+ F");
    const hint = document.createElement("span");
    hint.className = "game-options-hint";
    hint.setAttribute("aria-hidden", "true");
    setGameHint(hint, playerPad(currentPads), item.active);
    const name = document.createElement("span");
    name.className = "recents-name";
    name.textContent = recentName(item).replace(/(?:\s*\([^()]*\))+$/, "").trim() || recentName(item);
    const thumb = generatedCover(name.textContent, item.system);
    if (!document.body.hasAttribute("data-controller-input")) button.title = recentName(item);

    if (item.id && !discovering) button.dataset.recentId = item.id;
    cardMedia.set(button, { item });
    button.addEventListener("click", () => { launchPosition = cardPosition(button); }, { capture: true });
    const select = () => { cycleHighlights(button); describeRecent(item); };
    button.addEventListener("focus", select);
    button.addEventListener("pointerenter", select);
    const leave = event => {
      if (cyclingCard === button && !recentDetails.contains(event.relatedTarget) &&
          !row.contains(event.relatedTarget)) cycleHighlights(null);
    };
    button.addEventListener("pointerleave", leave);
    button.addEventListener("blur", leave);
    const meta = document.createElement("span");
    meta.className = "recents-meta";
    meta.textContent = systemLabelOf(item.system);
    const info = document.createElement("span");
    info.className = "recents-info";
    info.append(meta, hint);
    // The tile's one label: the console's mark, then the name.
    const mark = glyph("system-" + item.system) ?? glyph("cartridge");
    const words = document.createElement("span");
    words.textContent = name.textContent;
    name.replaceChildren(...[mark, words].filter(Boolean));
    button.append(thumb, name, info);
    updateFavoriteCard(button);
    if (item.active) {
      const badge = document.createElement("span");
      badge.className = "recents-paused";
      badge.textContent = t("In progress");
      button.append(badge);
      button.dataset.activeGame = "";
      button.setAttribute("aria-label", t("Resume") + " " + recentName(item));
      button.addEventListener("click", resumeGame);
    } else if (discovering) {
      button.setAttribute("aria-label", t`Play ${recentName(item)}`);
      button.addEventListener("click", async () => {
        const result = await window.lfHome.open(item.id).catch(() => null);
        if (!result?.ok && button.isConnected) {
          discoveryStatus.textContent = t("This game is no longer available.");
          discoveryStatus.hidden = false;
        }
      });
    } else if (item.id) {
      button.setAttribute("aria-label", t`Play ${recentName(item)}`);
      button.addEventListener("click", () => {
        window.dispatchEvent(new CustomEvent("lf:open-recent", { detail: { id: item.id } }));
      });
    } else {
      button.setAttribute("aria-label", t`Choose ${recentName(item)} again`);
      button.addEventListener("click", () => input.click());
    }
    const options = document.createElement("button");
    options.type = "button";
    options.className = "card-options";
    options.setAttribute("aria-label", t("Game options") + " · " + name.textContent);
    options.setAttribute("aria-haspopup", "dialog");
    options.append(glyph("more"));
    options.addEventListener("click", () => openGameOptions(button));
    options.addEventListener("pointerleave", leave);
    options.addEventListener("blur", leave);
    row.append(button, options);
    moreGames.before(row);
    rows.push({ button });
    if (item.artwork || item.titleArt || item.screenshot || item.personal || item.video) refreshHighlights(button);
  }
  if (!recentFilters.hidden) updateRecentFilters();
  if (returnPosition && returnPosition.filter === recentSystem && !discovering && !gameOptions.open) {
    restorePosition(returnPosition);
    returnPosition = null;
  } else if (restoreFocus) {
    if (previousPosition) restorePosition(previousPosition);
    else moreGames.querySelector("button")?.focus();
  }
  if (focusRecentOnReturn) {
    focusRecentOnReturn = false;
    if (!find("#recent-games").hidden && !stage.hidden && document.activeElement === find("#home-folders")) {
      rows[0].button.focus();
    }
  }
  if (items.some(item => item.contentSha256 || item.artwork || item.titleArt || item.screenshot)) {
    void Promise.all([
      stateStore?.recentPreviews(items, { highlights: true }).catch(() => []) ?? [],
      recentsStore?.previews().catch(() => new Map()) ?? new Map(),
    ]).then(([previews, screenshots]) => {
      items.forEach((item, index) => {
        const state = previews[index];
        const { button } = rows[index];
        if (!button.isConnected) return;
        if (state) {
          const badge = document.createElement("span");
          badge.className = "recents-state";
          badge.title = t("Save state");
          const camera = glyph("save-state");
          if (camera) badge.append(camera);
          const words = document.createElement("span");
          words.className = "sr-only";
          words.textContent = t("Saved");
          badge.append(words);
          button.append(badge);
          button.setAttribute("aria-label", button.getAttribute("aria-label") + t(", save state available"));
        }
        const media = cardMedia.get(button);
        media.shot = screenshots.get(item.contentSha256);
        media.state = state;
        refreshHighlights(button);
        if (gameOptions.open && optionTarget === button) updateGameInfo(button);
      });
    }).catch(() => { /* Recents still work when state storage is unavailable. */ });
  }
  const note = isShellRecents()
    ? ""
    : t("In the browser, choose the file again to play a recent game.");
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
    const list = await recentsStore.list();
    if (isShellRecents()) return;
    recentsItems = list;
  } catch {
    if (isShellRecents()) return;
    recentsItems = [];
  }
  renderRecents();
}

function receiveRecents(list) {
  recentsSource = "shell";
  const previous = recentsItems;
  recentsItems = Array.isArray(list) ? list.map(item => {
    const existing = previous.find(entry => entry.id === item.id && entry.contentSha256 === item.contentSha256);
    return existing ? { ...existing, ...item } : item;
  }) : [];
  if (isLoaded()) updateRailArt(currentGameItem());
  renderRecents();
  for (const row of launcher.querySelectorAll(".home-row[data-game-system]")) updateFavoriteCard(row);
}

function showRecentsStatus(reason) {
  status.textContent = reason === "changed"
    ? t("That game file has changed. Choose it again.")
    : t("That game file has moved or is missing. Choose it again.");
  status.setAttribute("role", "alert");
  status.classList.add("error");
}

// The browser store is a convenience; the desktop shell records its own list.
function recordRecent() {
  if (window.lfHome) {
    const played = playedKeys();
    played.add(discoveryKey(systemName, fileName.split(/[\/]/).pop()));
    try {
      localStorage.setItem("lf:played-titles", JSON.stringify([...played].slice(-2000)));
    } catch {
      // Recent games still exclude played titles when local storage is unavailable.
    }
  }
  if (isShellRecents() || shellPresent() || !recentsStore) return;
  recordPending = recentsStore.record({ fileName, system: systemName, contentSha256: stateIdentity?.contentSha256 }).catch(() => null);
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
  title.textContent = t("Restore earlier save");
  history.append(title);
  const list = document.createElement("ul");
  for (const [index, entry] of entries.entries()) {
    const item = document.createElement("li");
    const button = document.createElement("button");
    button.type = "button";
    button.className = "button";
    button.dataset.revision = entry.revision;
    const version = document.createElement("strong");
    version.textContent = t`Version ${entries.length - index}`;
    const date = document.createElement("span");
    date.textContent = new Date(entry.committedAt).toLocaleString(document.documentElement.lang);
    button.append(version, date);
    button.setAttribute("aria-label", t`Save from ${date.textContent}`);
    button.addEventListener("click", () => askRestore(entry, button));
    item.append(button);
    list.append(item);
  }
  history.append(list);
}

// --- Save states ---------------------------------------------------------

function stateDate(when) {
  const now = new Date();
  if (when.toDateString() === now.toDateString()) return t("Today");
  now.setDate(now.getDate() - 1);
  if (when.toDateString() === now.toDateString()) return t("Yesterday");
  return when.toLocaleDateString(document.documentElement.lang, { dateStyle: "long" });
}

function stateTime(record) {
  const when = record?.capturedAt ? new Date(record.capturedAt) : null;
  return when && !Number.isNaN(when.getTime()) ? when.toLocaleString(document.documentElement.lang, {
    dateStyle: "medium", timeStyle: "medium", hourCycle: clockFormat.resolvedOptions().hourCycle,
  }) : t("an earlier time");
}

const launchState = find("#launch-state");
function statePicture(picture, record) {
  picture.replaceChildren();
  if (typeof record.preview === "string" && /^data:image\/png;base64,/.test(record.preview)
      && record.preview.length <= 512 * 1024) {
    const image = document.createElement("img");
    image.alt = "";
    image.src = record.preview;
    picture.append(image);
  } else {
    const icon = glyph("state-restore");
    if (icon) picture.append(icon);
  }
}

function chooseLaunch(records, warning) {
  const record = records[0];
  const notice = find("#launch-warning");
  notice.hidden = !warning;
  notice.textContent = warning;
  find("#launch-title").textContent = gameLabel.textContent;
  find("#launch-picture").hidden = !record;
  find("#launch-details").hidden = !record;
  find("#launch-resume").hidden = !record;
  const others = find("#launch-alternatives");
  others.replaceChildren();
  if (warning) {
    for (const [index, other] of records.entries()) {
      if (!index) continue;
      const button = document.createElement("button");
      button.className = "button";
      button.type = "button";
      const preview = document.createElement("span");
      preview.className = "state-picture";
      statePicture(preview, other);
      const text = document.createElement("span");
      text.textContent = (other.slot === "auto" ? t("Autosave") : t`Slot ${other.position ?? index + 1}`) + " · " + stateTime(other);
      button.append(preview, text);
      button.addEventListener("click", () => launchState.close(String(index)));
      others.append(button);
    }
  }
  if (record) {
    const when = new Date(record.capturedAt);
    const valid = Number.isFinite(when.getTime());
    statePicture(find("#launch-picture"), record);
    find("#launch-slot").textContent = record.slot === "auto" ? t("Autosave")
      : record.position ? t`Slot ${record.position}` : t("Save state");
    find("#launch-date").textContent = valid ? stateDate(when) : t("an earlier time");
    const time = find("#launch-time");
    time.hidden = !valid;
    if (valid) {
      time.dateTime = when.toISOString();
      time.textContent = when.toLocaleTimeString(document.documentElement.lang, {
        timeStyle: "medium", hourCycle: clockFormat.resolvedOptions().hourCycle,
      });
    }
  }
  launchState.returnValue = "";
  launchState.showModal();
  find(record ? "#launch-resume" : "#launch-back").focus();
  return new Promise(resolve => {
    launchState.addEventListener("close", () => resolve(launchState.returnValue), { once: true });
  });
}

let noteTimer;
function showStateNote(text, error = false, preview = null) {
  clearTimeout(noteTimer);
  stateNote.replaceChildren();
  stateNote.hidden = !text;
  stateNote.classList.toggle("error", Boolean(text) && error);
  stateNote.setAttribute("role", error ? "alert" : "status");
  if (!text) return;
  showActionNotice(stateNote);

  const toast = document.createElement("span");
  toast.className = "state-toast";
  if (preview) {
    const picture = document.createElement("span");
    picture.className = "toast-picture";
    const image = document.createElement("img");
    image.src = preview;
    image.alt = "";
    const check = glyph("saved-check");
    picture.append(image);
    if (check) picture.append(check);
    toast.append(picture);
  }
  toast.append(text);
  stateNote.append(toast);
  noteTimer = setTimeout(() => {
    toast.classList.add("leaving");
    noteTimer = setTimeout(() => { stateNote.hidden = true; }, 130);
  }, error ? 4500 : 1850);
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
  const manualCount = stateItems.filter(record => record.slot !== "auto").length;
  stateReplace.hidden = !manualCount;
  stateCapture.hidden = manualCount >= stateRules?.STATE_MAX_COUNT;
  stateReplace.textContent = t(choosingReplacement ? "Cancel" : "Replace state");
  find("#states-game").textContent = choosingReplacement ? t("Choose a state to replace") : gameLabel.textContent;
  if (!stateItems.length) {
    const empty = document.createElement("p");
    empty.className = "state-empty";
    empty.textContent = t("No save states yet. Save state captures this moment.");
    stateList.append(empty);
    return;
  }
  const rules = stateRules;
  const free = new Set(Array.from({ length: rules?.STATE_MAX_COUNT ?? 5 }, (_, index) => index + 1));
  for (const record of stateItems) free.delete(record.position);
  const list = document.createElement("ul");
  list.className = "state-items";
  for (const [index, record] of stateItems.entries()) {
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
      ? t("Restore state from when you quit")
      : t`Restore state from ${stateTime(record)}`;
    restore.textContent = label;
    restore.setAttribute("aria-label", label);
    const picture = document.createElement("span");
    picture.className = "state-picture";
    statePicture(picture, record);
    if (record.slot === "auto") {
      const badge = document.createElement("span");
      badge.className = "state-auto";
      const icon = glyph("autosave");
      if (icon) badge.append(icon);
      badge.append(t("Autosave"));
      picture.append(badge);
    }
    const caption = document.createElement("span");
    caption.className = "state-caption";
    const position = record.position ?? free.values().next().value;
    if (record.slot !== "auto") free.delete(position);
    caption.textContent = record.slot === "auto" ? t("On quit") : t`Slot ${position}`;
    if (index === 0) {
      const latestBadge = document.createElement("span");
      latestBadge.textContent = t("Latest");
      caption.append(latestBadge);
    }
    const date = document.createElement("span");
    date.className = "state-date";
    const savedAt = new Date(record.capturedAt);
    restore.replaceChildren(picture, caption, date);
    if (Number.isFinite(savedAt.getTime())) {
      date.textContent = stateDate(savedAt);
      const time = document.createElement("time");
      time.className = "state-time";
      time.dateTime = savedAt.toISOString();
      time.textContent = savedAt.toLocaleTimeString(document.documentElement.lang, {
        timeStyle: "medium", hourCycle: clockFormat.resolvedOptions().hourCycle,
      });
      restore.append(time);
    } else date.textContent = t("an earlier time");
    if (Number.isFinite(record.playSeconds)) {
      const elapsed = document.createElement("span");
      elapsed.className = "state-elapsed";
      elapsed.textContent = sessionText(record.playSeconds);
      restore.append(elapsed);
    }
    if (choosingReplacement && record.slot !== "auto") {
      restore.setAttribute("aria-label", t`Replace the state from ${stateTime(record)}?`);
      restore.addEventListener("click", () => {
        showPending(t`Replace the state from ${stateTime(record)}?`, t("Replace"), async () => {
          choosingReplacement = false;
          await saveStateNow(record.slot);
        }, { confirmClass: "button danger", confirmFocus: find("#states-back"), cancelFocus: restore });
      });
    } else if (compatibility.ok && !choosingReplacement) {
      restore.addEventListener("click", () => { void restoreStateNow(record, restore); });
    } else {
      restore.setAttribute("aria-disabled", "true");
      restore.addEventListener("click", () => {
        showStateNote(STATE_REFUSAL_COPY[compatibility.reason] ?? STATE_REFUSAL_COPY.payload, true);
      });
    }
    const remove = document.createElement("button");
    remove.hidden = choosingReplacement;
    remove.type = "button";
    remove.className = "button compact state-delete";
    remove.textContent = t("Delete");
    const bin = glyph("trash");
    if (bin) remove.prepend(bin);
    remove.setAttribute("aria-label", record.slot === "auto"
      ? t("Delete the state from when you quit")
      : t`Delete state from ${stateTime(record)}`);
    remove.addEventListener("click", () => {
      showPending(t("Delete this save state?"), t("Delete"), () => deleteStateNow(record), {
        confirmFocus: find("#states-back"), cancelFocus: remove,
      });
    });
    item.append(restore, remove);
    list.append(item);
  }
  stateList.append(list);
}

async function loadStateItems() {
  const identity = stateIdentity;
  if (!stateStore || !identity) {
    stateItems = [];
    find("#quick-restore").disabled = true;
    renderStateList();
    return;
  }
  let records;
  try {
    records = await stateStore.list(identity);
  } catch {
    if (identity !== stateIdentity) return false;
    find("#quick-restore").disabled = true;
    return false;
  }
  if (identity !== stateIdentity) return false;
  stateItems = records;
  find("#quick-restore").disabled = !stateItems.length;
  renderStateList();
  return true;
}

let screenshotTimer;
let screenshotPending = false;
let captureHold;
let recording;
const captureScreen = find("#captures");
const captureGrid = find("#captures-grid");
const captureViewer = find("#capture-viewer");
const captureDone = find("#captures-done");
const captureMessage = find("#captures-message");
let captureUrl;
let captureSelection;

function captureInfo(video) {
  return { name: gameLabel.textContent, video, preview: capturePreview(), created: Date.now() };
}

function captureNotice(message, error = false) {
  if (!isLoaded()) return;
  const notice = screenshotNotice;
  notice.textContent = t(message);
  notice.classList.toggle("error", error);
  showActionNotice(notice);
  clearTimeout(screenshotTimer);
  screenshotTimer = setTimeout(() => { notice.hidden = true; }, error ? 4000 : 2200);
}

function stopRecording() {
  clearTimeout(captureHold);
  captureHold = null;
  if (!recording) return;
  const { recorder, timer } = recording;
  clearTimeout(timer);
  recording = null;
  recordingIndicator.hidden = true;
  if (recorder.state !== "inactive") recorder.stop();
}

function videoRecorder(stream, fps, preview = false) {
  const track = stream.getVideoTracks()[0];
  track.contentHint = "detail";
  const codec = "video/webm;codecs=vp9,opus";
  const mimeType = MediaRecorder.isTypeSupported(codec) ? codec : "video/webm";
  const target = canvas.width * canvas.height * fps * 0.25;
  const videoBitsPerSecond = Math.min(preview ? 12000000 : 48000000, Math.max(6000000, Math.round(target)));
  return new MediaRecorder(stream, { mimeType, videoBitsPerSecond, audioBitsPerSecond: 128000 });
}

function recordVideo() {
  const item = captureInfo(true);
  const chunks = [];
  let stream;
  let audio;
  let failed = false;
  const release = () => {
    stream?.getTracks().forEach(track => track.stop());
    audio?.disconnect();
  };
  try {
    stream = canvas.captureStream(60);
    audio = player.captureAudio?.();
    if (audio?.track) stream.addTrack(audio.track);
    const recorder = videoRecorder(stream, 60);
    recorder.ondataavailable = event => { if (event.data.size) chunks.push(event.data); };
    recorder.onerror = () => { failed = true; };
    recorder.onstop = async () => {
      release();
      if (recording?.recorder === recorder) stopRecording();
      try {
        if (failed || !chunks.length) throw new Error("Empty recording");
        await recentsStore.saveCapture(item, new Blob(chunks, { type: recorder.mimeType }));
        captureNotice("Video saved");
      } catch { captureNotice("Couldn’t save video", true); }
    };
    recorder.start();
    recording = { recorder, timer: setTimeout(stopRecording, 30000) };
    recordingIndicator.hidden = false;
  } catch {
    release();
    captureNotice("Couldn’t save video", true);
  }
}

const capturePicture = find("#capture-picture");
const captureFilters = [...find("#capture-filters").children];
const capturePlay = find("#capture-play");
const captureFavorite = find("#capture-favorite");
const captureExport = find("#capture-export");
const captureDelete = find("#capture-delete");
const deleteCaptureDialog = find("#delete-capture");
const capturePrevious = find("#capture-prev");
const captureNext = find("#capture-next");
let captures = [];
let visibleCaptures = [];
let captureFilter = "all";
let captureBlob;
let captureBusy = false;
let captureRead = 0;

function captureDate(item) {
  return new Date(item.created).toLocaleString(document.documentElement.lang, {
    dateStyle: "medium", timeStyle: "short", hourCycle: clockFormat.resolvedOptions().hourCycle,
  });
}

function clearCaptureMedia() {
  captureRead++;
  capturePicture.querySelector("video")?.pause();
  capturePicture.replaceChildren();
  if (captureUrl) URL.revokeObjectURL(captureUrl);
  captureUrl = null;
  captureBlob = null;
}

function closeCapture() {
  clearCaptureMedia();
  captureViewer.hidden = true;
  captureGrid.hidden = false;
  captureScreen.querySelector(".menu-head").hidden = false;
  captureMessage.textContent = "";
  const index = visibleCaptures.indexOf(captureSelection);
  captureSelection = null;
  if (!captureScreen.hidden) (captureGrid.children[index] ?? captureDone).focus();
}

function syncCaptureFavorite(item) {
  captureFavorite.setAttribute("aria-pressed", String(!!item.favorite));
  const card = captureGrid.children[visibleCaptures.indexOf(item)];
  if (card) card.toggleAttribute("data-favorite", !!item.favorite);
}

async function showCapture(index) {
  const item = visibleCaptures[index];
  if (!item || captureBusy) return;
  clearCaptureMedia();
  const read = captureRead;
  captureSelection = item;
  captureGrid.hidden = true;
  captureScreen.querySelector(".menu-head").hidden = true;
  captureViewer.hidden = false;
  captureMessage.textContent = "";
  find("#capture-title").textContent = item.name;
  find("#capture-date").textContent = captureDate(item);
  find("#capture-position").textContent = (index + 1) + " / " + visibleCaptures.length;
  capturePrevious.disabled = index === 0;
  captureNext.disabled = index === visibleCaptures.length - 1;
  capturePlay.hidden = !item.video;
  capturePlay.disabled = captureExport.disabled = true;
  syncCaptureFavorite(item);
  const picture = capturePicture;
  picture.tabIndex = 0;
  picture.setAttribute("role", "button");
  picture.setAttribute("aria-label", t(item.video ? "Play or pause" : "Back"));
  picture.focus({ preventScroll: true });
  try {
    const media = await recentsStore.captureMedia(item.key);
    if (read !== captureRead) return;
    if (!media) throw new Error("Missing capture");
    captureBlob = media;
    captureExport.disabled = false;
    const view = document.createElement(item.video ? "video" : "img");
    view.onerror = () => {
      if (read === captureRead) captureMessage.textContent = t("Couldn’t open this capture");
    };
    if (item.video) {
      captureUrl = URL.createObjectURL(media);
      view.src = captureUrl;
      view.controls = true;
      view.autoplay = true;
      view.playsInline = true;
      view.onplay = () => setTile(capturePlay, "pause", "Pause");
      view.onpause = () => setTile(capturePlay, "play", "Play");
      setTile(capturePlay, "play", "Play");
      capturePlay.disabled = false;
    } else {
      const reader = new FileReader();
      reader.onload = () => { if (read === captureRead) view.src = reader.result; };
      reader.onerror = view.onerror;
      reader.readAsDataURL(media);
      view.alt = item.name;
    }
    capturePicture.replaceChildren(view);
  } catch {
    if (read === captureRead) captureMessage.textContent = t("Couldn’t open this capture");
  }
}

function renderCaptures() {
  const matches = {
    all: () => true,
    screenshots: item => !item.video,
    videos: item => item.video,
    favorites: item => item.favorite,
  };
  visibleCaptures = captures.filter(matches[captureFilter]);
  for (const button of captureFilters) {
    button.setAttribute("aria-pressed", String(button.dataset.filter === captureFilter));
  }
  captureGrid.replaceChildren();
  captureMessage.textContent = visibleCaptures.length ? "" : t({
    all: "No captures yet", screenshots: "No screenshots yet", videos: "No videos yet", favorites: "No favorites yet",
  }[captureFilter]);
  visibleCaptures.forEach((item, index) => {
    const card = document.createElement("button");
    card.type = "button";
    card.toggleAttribute("data-favorite", !!item.favorite);
    const image = document.createElement("span");
    image.className = "capture-thumb";
    if (item.preview) {
      const preview = document.createElement("img");
      preview.alt = "";
      preview.src = item.preview;
      image.append(preview);
    } else image.append(glyph(item.video ? "play" : "camera"));
    const label = document.createElement("strong");
    label.textContent = item.name;
    const date = document.createElement("time");
    date.textContent = captureDate(item);
    card.append(image, label, date, glyph("star"));
    if (item.video) card.append(glyph("play"));
    card.addEventListener("click", () => void showCapture(index));
    captureGrid.append(card);
  });
}

async function loadCaptures() {
  captureGrid.replaceChildren();
  captureMessage.textContent = "";
  captureDone.focus();
  const read = ++captureRead;
  try {
    const items = await recentsStore.captures();
    if (read !== captureRead || captureScreen.hidden) return;
    captures = items;
    captureFilter = "all";
    renderCaptures();
    if (document.activeElement === captureDone) captureGrid.firstElementChild?.focus();
  } catch {
    if (read === captureRead) captureMessage.textContent = t("Couldn’t open captures");
  }
}

async function updateCapture(remove) {
  if (captureBusy || !captureSelection) return;
  const item = captureSelection;
  const index = visibleCaptures.indexOf(item);
  captureBusy = true;
  try {
    if (remove) await recentsStore.deleteCapture(item.key);
    else await recentsStore.favoriteCapture(item.key, !item.favorite);
    if (remove) captures = captures.filter(entry => entry !== item);
    else item.favorite = !item.favorite;
    if (captureSelection !== item) return;
    if (remove || captureFilter === "favorites") {
      if (deleteCaptureDialog.open) deleteCaptureDialog.close();
      closeCapture();
      renderCaptures();
      (captureGrid.children[Math.min(index, visibleCaptures.length - 1)] ??
        captureFilters.find(button => button.dataset.filter === captureFilter)).focus();
    } else syncCaptureFavorite(item);
  } catch {
    captureMessage.textContent = t("Couldn’t update this capture");
  } finally {
    captureBusy = false;
    if (deleteCaptureDialog.open) deleteCaptureDialog.close();
  }
}

function toggleCapturePlayback() {
  const video = capturePicture.querySelector("video");
  if (!video) return;
  if (video.paused) void video.play().catch(() => { captureMessage.textContent = t("Couldn’t open this capture"); });
  else video.pause();
}

function navigateCaptures(action) {
  if (action === "back" || action === "home") return captureDone.click();
  const active = document.activeElement;
  if (!captureViewer.hidden) {
    const index = visibleCaptures.indexOf(captureSelection);
    const video = capturePicture.querySelector("video");
    if (action === "favorite") return captureFavorite.click();
    if (action === "deleteCapture") return captureDelete.click();
    if (action === "options") return captureExport.click();
    if (action === "pageUp" || action === "pageDown") return showCapture(index + (action === "pageUp" ? -1 : 1));
    if (action === "confirm") {
      if (active.matches("button")) return active.click();
      if (video) return toggleCapturePlayback();
      return closeCapture();
    }
    if (action === "down") {
      if (active === find("#capture-back")) return capturePicture.focus();
      return (video && !capturePlay.disabled ? capturePlay : captureFavorite).focus();
    }
    if (action === "up") {
      if (active.closest(".capture-tools")) return capturePicture.focus();
      return find("#capture-back").focus();
    }
    if (action !== "left" && action !== "right") return;
    const delta = action === "left" ? -1 : 1;
    if (active.closest(".capture-tools")) {
      const tools = [...captureViewer.querySelectorAll(".capture-tools button:not([hidden]):enabled")];
      tools[tools.indexOf(active) + delta]?.focus();
    } else if (video) video.currentTime = Math.max(0, Math.min(video.duration || Infinity, video.currentTime + 5 * delta));
    else void showCapture(index + delta);
    return;
  }
  const cards = [...captureGrid.children];
  const index = cards.indexOf(active);
  if (action === "confirm") return active.click();
  if (index === -1) {
    const header = [...captureFilters, captureDone];
    if (action === "down") cards[0]?.focus();
    else if (action === "left" || action === "right") header[header.indexOf(active) + (action === "left" ? -1 : 1)]?.focus();
    return;
  }
  const columns = getComputedStyle(captureGrid).gridTemplateColumns.split(" ").length;
  const rowHeight = cards[columns]?.offsetTop - cards[0]?.offsetTop;
  const pageRows = rowHeight > 0 ? Math.max(1, Math.floor(captureGrid.clientHeight / rowHeight)) : 1;
  if (action === "pageUp" || action === "pageDown") {
    const page = index + (action === "pageUp" ? -1 : 1) * pageRows * columns;
    cards[Math.max(0, Math.min(cards.length - 1, page))]?.focus();
    return;
  }
  const next = index + ({ up: -columns, down: columns, left: -1, right: 1 }[action] ?? 0);
  if (next < 0 && action === "up") captureFilters.find(button => button.dataset.filter === captureFilter).focus();
  else cards[next]?.focus();
}
async function saveGameScreenshot() {
  if (screenshotPending) return;
  const digest = stateIdentity?.contentSha256;
  const item = captureInfo(false);
  const preview = item.preview;
  screenshotPending = true;
  let saved = false;
  try {
    const png = await new Promise(resolve => canvas.toBlob(resolve, "image/png"));
    if (png) {
      const results = await Promise.allSettled([
        recentsStore?.saveCapture?.(item, png),
        window.lfSaveScreenshot?.(new Uint8Array(await png.arrayBuffer())),
      ]);
      saved = results[0].status === "fulfilled" && !!recentsStore?.saveCapture ||
        results[1].status === "fulfilled" && results[1].value === true;
    }
  } catch {
    saved = false;
  } finally {
    screenshotPending = false;
  }
  if (saved && digest && preview && recentsStore) {
    recordPending = recordPending.then(() => recentsStore.savePreview(digest, preview, { fallback: true })).catch(() => null);
  }
  captureNotice(saved ? "Screenshot saved" : "Couldn’t save screenshot", !saved);
}

// Filter only the thumbnail. The live canvas and screenshot export retain
// their original pixels, including when the game uses a non-4:3 display.
function drawThumbnail(target) {
  const context = target.getContext("2d");
  const scale = Math.min(target.width / canvas.width, target.height / canvas.height);
  const width = Math.round(canvas.width * scale);
  const height = Math.round(canvas.height * scale);
  context.fillStyle = "#000";
  context.fillRect(0, 0, target.width, target.height);
  context.imageSmoothingEnabled = true;
  context.imageSmoothingQuality = "high";
  context.drawImage(canvas, Math.floor((target.width - width) / 2),
    Math.floor((target.height - height) / 2), width, height);
}

const PREVIEW_MS = 12000;
const PREVIEW_FRAMES = PREVIEW_MS / 100;
let clipCapture = null;
let clipGeneration = 0;
let clipWrites = Promise.resolve();
let captureEnabled = true;
let previewSound = true;

function startAudioPreview() {
  if (!globalThis.MediaRecorder || !HTMLCanvasElement.prototype.captureStream) return;
  const audio = player.captureAudio?.({ measure: true });
  let stream;
  try {
    stream = canvas.captureStream(30);
    if (audio?.track) stream.addTrack(audio.track);
    const recorder = videoRecorder(stream, 30, true);
    const chunks = [];
    recorder.ondataavailable = event => { if (event.data.size) chunks.push(event.data); };
    recorder.onerror = () => { chunks.length = 0; };
    recorder.start();
    const probe = document.createElement("canvas");
    probe.width = 32;
    probe.height = 24;
    return { recorder, chunks, analyser: audio?.analyser,
      pixels: probe.getContext("2d", { willReadFrequently: true }),
      samples: new Uint8Array(256), nextSample: 0, score: 0, observations: 0,
      release() {
        stream.getTracks().forEach(track => track.stop());
        audio?.disconnect();
      },
    };
  } catch {
    stream?.getTracks().forEach(track => track.stop());
    audio?.disconnect();
  }
}

function measurePreview(recording, now) {
  if (now < recording.nextSample) return;
  recording.nextSample = now + 300;
  const { pixels, analyser, samples } = recording;
  pixels.drawImage(canvas, 0, 0, 32, 24);
  const frame = pixels.getImageData(0, 0, 32, 24).data;
  const previous = recording.previousFrame;
  recording.previousFrame = frame;
  if (!previous) return;
  let changed = 0;
  for (let i = 0; i < frame.length; i += 4) {
    const difference = Math.abs(frame[i] - previous[i]) + Math.abs(frame[i + 1] - previous[i + 1])
      + Math.abs(frame[i + 2] - previous[i + 2]);
    if (difference > 48) changed++;
  }
  // Cap the benefit of a scene cut or flash. Reward activity over many samples.
  const motion = Math.min(1, changed / 180);
  let sound = 0;
  if (analyser) {
    analyser.getByteTimeDomainData(samples);
    let energy = 0;
    for (const sample of samples) energy += (sample - 128) ** 2;
    const level = Math.sqrt(energy / samples.length);
    sound = Math.min(1, level / 16) * .35 + Math.min(1, Math.abs(level - (recording.level ?? level)) / 8) * .65;
    recording.level = level;
  }
  recording.score += motion * .8 + sound * .2;
  recording.observations++;
}

function startClip() {
  const digest = stateIdentity?.contentSha256;
  if (!captureEnabled || !digest || !window.lfSavePreviewClip || !recentsStore?.encodePreview ||
      latest.state !== "playing") return;
  if (clipCapture?.digest === digest) return;
  finishClip(false);
  const now = performance.now();
  clipCapture = { digest, frames: [], start: now, nextFrame: now, startup: true, generation: clipGeneration };
  if (window.lfReadPreviewClip) clipCapture.recording = startAudioPreview();
  if (!clipCapture.recording && (!globalThis.VideoEncoder || !globalThis.VideoFrame)) clipCapture = null;
}

function sampleClip(now) {
  const clip = clipCapture;
  if (now < clip.nextFrame) return;
  // A slow frame leaves the last good preview intact. Do not catch up with
  // multiple draws on the emulation path.
  if (now - clip.nextFrame > 250 && !clip.recording) {
    clip.frames.length = 0;
    clip.start = now;
    clip.nextFrame = now;
  }
  clip.nextFrame = Math.max(clip.nextFrame + 100, now + 80);
  if (clip.recording) {
    try {
      measurePreview(clip.recording, now);
    } catch {
      finishClip(false);
      return;
    }
    if (now - clip.start >= PREVIEW_MS) {
      stopAudioPreview(clip, "rolling");
      clip.start = now;
      clip.recording = startAudioPreview();
    }
    return;
  }
  const image = clip.frames.length === PREVIEW_FRAMES ? clip.frames.shift() : document.createElement("canvas");
  if (image.width !== 320) {
    image.width = 320;
    image.height = 240;
  }
  try { drawThumbnail(image); } catch { clipCapture = null; return; }
  clip.frames.push(image);
  if (clip.startup && now - clip.start >= PREVIEW_MS && clip.frames.length === PREVIEW_FRAMES) {
    clip.startup = false;
    if (!recentsItems.some(item => item.contentSha256 === clip.digest && item.personal)) {
      persistClip(clip, true);
    }
  }
}

function stopAudioPreview(clip, mode) {
  const { recorder, chunks, release, score, observations } = clip.recording;
  const duration = performance.now() - clip.start;
  const generation = clip.generation;
  recorder.onstop = () => {
    release();
    if (!mode || generation !== clipGeneration) return;
    const blob = new Blob(chunks, { type: recorder.mimeType });
    const rating = score / Math.max(1, observations);
    const complete = duration >= PREVIEW_MS;
    const usable = blob.size && blob.size <= 24 * 1024 * 1024 && duration >= 4000;
    if (usable && (complete || !clip.best) && (!clip.best || rating > clip.best.rating)) {
      clip.best = { blob, rating, complete };
    }
    if (clip.best && clip.best !== clip.saved && (mode !== "rolling" || clip.startup)) {
      clip.startup = false;
      clip.saved = clip.best;
      persistClip(clip, !clip.best.complete, clip.best.blob);
    }
  };
  if (recorder.state !== "inactive") recorder.stop();
  else release();
}

function persistClip(clip, startup, blob = null) {
  const generation = clipGeneration;
  const frames = clip.frames.slice();
  const digest = clip.digest;
  clipWrites = clipWrites.then(async () => {
    if (generation !== clipGeneration) return;
    const bytes = blob ? new Uint8Array(await blob.arrayBuffer()) : await recentsStore.encodePreview(frames);
    if (generation !== clipGeneration || bytes.length > 24 * 1024 * 1024) return;
    if (!await window.lfSavePreviewClip(digest, bytes, startup) || generation !== clipGeneration) return;
    const item = recentsItems.find(entry => entry.contentSha256 === digest);
    if (item) receiveMetadata({ id: item.id, contentSha256: digest, personal: window.lfReadPreviewClip ? true : bytes });
  }).catch(() => { /* Keep the previous usable clip. */ });
}

function finishClip(save) {
  const clip = clipCapture;
  clipCapture = null;
  if (clip?.recording) {
    stopAudioPreview(clip, save && "final");
    return;
  }
  if (save && clip && performance.now() - clip.start >= PREVIEW_MS && clip.frames.length === PREVIEW_FRAMES) {
    persistClip(clip, false);
  }
}

function capturePreview() {
  if (!canvas.width || !canvas.height) return null;
  try {
    const image = document.createElement("canvas");
    image.width = 480;
    image.height = 360;
    drawThumbnail(image);
    const png = image.toDataURL("image/png");
    if (png.length <= 512 * 1024) return png;
    // Keep unusually detailed frames within the same bounded preview budget.
    image.width = 240;
    image.height = 180;
    drawThumbnail(image);
    return image.toDataURL("image/png");
  } catch {
    return null;
  }
}

// A core without save states says so. Its tiles are dimmed but stay reachable,
// and activating one says why.
function offerSaveStates(offered) {
  for (const button of [menuSaveState, menuRestoreState]) {
    if (offered) button.removeAttribute("aria-disabled");
    else button.setAttribute("aria-disabled", "true");
  }
}

async function saveStateNow(replaceSlot) {
  if (!player || !stateStore || !stateIdentity) {
    showSaveWarning(STATE_REFUSAL_COPY.unavailable);
    return;
  }
  const identity = stateIdentity;
  const preview = capturePreview();
  const playSeconds = playedSeconds();
  let captured;
  try {
    captured = await player.captureState();
  } catch {
    captured = { ok: false, code: "failed" };
  }
  if (identity !== stateIdentity) return;
  if (!captured?.ok || !(captured.bytes instanceof Uint8Array)) {
    showSaveWarning(captured?.code === "unsupported"
      ? t("This emulator core doesn't support save states.")
      : t("The state could not be captured. You can keep playing."));
    return;
  }
  const rules = stateRules;
  if (!rules) {
    showSaveWarning(STATE_REFUSAL_COPY.unavailable);
    return;
  }
  try {
    const record = await rules.createStateRecord({ identity, bytes: captured.bytes });
    record.playSeconds = playSeconds;
    if (preview) record.preview = preview;
    await stateStore.write(record, { replaceSlot });
    if (identity !== stateIdentity) return;
    const time = new Date(record.capturedAt).toLocaleTimeString(document.documentElement.lang, {
      hour: "2-digit", minute: "2-digit", second: "2-digit", hourCycle: clockFormat.resolvedOptions().hourCycle,
    });
    if (saveWarning.dataset.kind === "state") showSaveWarning("");
    showStateNote(t`State saved at ${time}.`, false, preview);
    await loadStateItems();
  } catch (error) {
    if (identity !== stateIdentity) return;
    if (error?.code === "full") {
      if (!menuOpen) openMenu();
      showMenuView("states");
      choosingReplacement = true;
      await loadStateItems();
      showStateNote(t("All five slots are full. Choose a state to replace."));
      stateReplace.focus();
      return;
    }
    showSaveWarning(error?.code === "limit"
      ? t("This state is too large to store.")
      : t("The state could not be saved in this browser."));
  }
}

async function restoreStateNow(record, opener) {
  const rules = stateRules;
  if (!player || !rules || !stateIdentity) {
    showStateNote(STATE_REFUSAL_COPY.unavailable, true);
    return;
  }
  const identity = stateIdentity;
  const verdict = await rules.validateStateRecord(record, identity).catch(() => ({ ok: false, reason: "payload" }));
  if (identity !== stateIdentity) return;
  if (!verdict.ok) {
    // The machine is untouched: the refusal is decided before any restore call.
    showStateNote(STATE_REFUSAL_COPY[verdict.reason] ?? STATE_REFUSAL_COPY.payload, true);
    opener?.focus();
    return;
  }
  let restored;
  try {
    restored = await rules.restoreAcrossBuilds(player, record.bytes);
  } catch {
    restored = { ok: false, code: "failed" };
  }
  if (identity !== stateIdentity) return;
  if (!restored?.ok) {
    showStateNote(record.buildId !== identity.buildId ? STATE_REFUSAL_COPY.build
      : t("The state could not be restored. You can keep playing."), true);
    opener?.focus();
    return;
  }
  // A successful restore is the point: close the menu and continue from the
  // captured frame. The game's own save is untouched.
  clearRewind(snapshotSupport === true);
  closeMenu({ resume: true });
}

async function deleteStateNow(record) {
  if (!stateStore || !stateIdentity) return;
  const identity = stateIdentity;
  const position = stateItems.indexOf(record);
  try {
    await stateStore.delete(stateRules.stateKey(record, record.slot));
  } catch {
    if (identity !== stateIdentity) return;
    showStateNote(t("The state could not be deleted."), true);
    return;
  }
  if (identity !== stateIdentity) return;
  showStateNote(t("State deleted."));
  await loadStateItems();
  if (identity === stateIdentity && menuOpen && menuView === "states") {
    const cards = stateList.querySelectorAll(".state-restore");
    (cards[Math.min(position, cards.length - 1)] ?? stateCapture).focus();
  }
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
  setTile(cancel, "arrow-left", "Cancel");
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
  pending.append(copy, cancel, confirm);
  pending.hidden = false;
  // A second confirm press must not overwrite a slot or reset a game.
  (confirm.classList.contains("danger") ? cancel : confirm).focus();
}

// A headerless .bin has no region to read, so the choice is required and has
// no default: neither action is preselected and nothing loads until one is.
function showRegionPrompt(file) {
  pending.replaceChildren();
  const copy = document.createElement("p");
  copy.textContent = t("This game file has no region header. Choose the region it was made for. A wrong region runs at the wrong speed and can corrupt saved progress.");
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
  setTile(cancel, "arrow-left", "Cancel");
  cancel.addEventListener("click", () => {
    pending.hidden = true;
    pending.replaceChildren();
    input.focus();
  });
  pending.append(copy, cancel, ntsc, pal);
  pending.hidden = false;
  ntsc.focus();
}

function askRestore(entry, opener) {
  const when = new Date(entry.committedAt).toLocaleString(document.documentElement.lang);
  showPending(
    t`Restore the save from ${when}? Your current save is backed up first.`,
    t("Restore"),
    async () => {
      try {
        await player.restore(entry.revision);
        historyKey = null;
        renderHistory();
      } catch {
        showSaveError(t("The save could not be restored."));
      }
    },
    { confirmFocus: canvas, cancelFocus: opener },
  );
}

function askImport(bytes) {
  showPending(
    t`Import this save for your ${systemLabel()} game? Your current save is backed up first.`,
    t("Import"),
    async () => {
      try {
        const result = await player.applyImport(bytes);
        if (result?.unchanged) showSaveError(t("That is already your saved game."));
        else {
          historyKey = null;
          renderHistory();
        }
      } catch {
        showSaveError(t("The save could not be imported."));
      }
    },
    { confirmFocus: canvas, cancelFocus: importButton },
  );
}

function askDelete() {
  showPending(
    t`Delete the stored save for this ${systemLabel()} game? This cannot be undone.`,
    t("Delete"),
    async () => {
      try {
        const result = await player.deleteSave();
        historyKey = null;
        renderHistory();
        // deleteSave() emits the deleted state; only the no-row case needs
        // its own line here.
        if (!result.deleted) showSaveError(t("There was no stored save."));
        deleteButton.disabled = true;
      } catch {
        showSaveError(t("The stored save could not be deleted."));
      }
    },
    { confirmFocus: deleteButton, cancelFocus: deleteButton, confirmClass: "button danger" },
  );
}

// Use the basename for exports and never include the directory.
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
      ? t("The save could not be read from the game.")
      : t("There is no save to export."));
    return;
  }
  const blob = new Blob([exported.bytes], { type: "application/octet-stream" });
  downloadBlob(blob, exportName());
}

function downloadBlob(blob, filename) {
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = filename;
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
  if (transport?.button === forwardButton && update.state !== "playing") endTransport(false);
  forwardButton.disabled = update.state !== "playing";
  if (!rewinding) rewindButton.disabled = update.state !== "playing" || !rewindHistory?.points.length;
  if (update.state !== "playing" && (captureHold || recording)) stopRecording();
  if (update.saveStatus === "error" && latest.saveStatus !== "error") showSaveWarning(saveText(update), "game");
  else if (update.saveStatus === "saved" && latest.saveStatus !== "saved") {
    if (saveWarning.dataset.kind === "game") showSaveWarning("");
  }
  const wasMuted = latest.muted;
  if (latest.state === "playing" && update.state !== "playing" && sessionStartedAt) {
    sessionElapsed += performance.now() - sessionStartedAt;
    sessionStartedAt = 0;
  }
  if (update.state === "playing" && !sessionStartedAt) sessionStartedAt = performance.now();
  latest = update;
  if (update.state !== "playing") finishClip(update.state === "paused" && !quitting && !rewinding);
  else if (!clipCapture && !quitting) startClip();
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
  if (state !== previousState) updateFps();
  const previousSystem = systemName;
  const previousRegion = regionName;
  if (update.system) systemName = update.system;
  if (update.region) regionName = update.region;
  if (systemName !== previousSystem || regionName !== previousRegion) sizeScreen();
  const loading = state === "loading";
  // A region or SaveKey change reloads without dropping back to the launcher.
  const reloadingNow = loading && reloading;
  const loaded = isLoaded() || reloadingNow;
  const a78 = systemName === "a78";

  // The page has two layouts: the launcher before a game, and the rail around
  // the picture once one loads. A refusal takes the picture's place.
  const mode = state === "error" ? "refused" : loaded ? "loaded" : "launcher";
  document.body.toggleAttribute("data-parked", parked);
  const modeChanged = document.body.dataset.mode !== mode;
  if (modeChanged) document.body.dataset.mode = mode;
  if (mode !== "launcher" && stage.hidden) {
    stage.hidden = false;
    find("#controller-test").hidden = true;
    find("#launcher-settings").hidden = true;
  }
  if (modeChanged) {
    if (mode !== "launcher") previewNote.hidden = true;
    window.lfControllerCapture?.(loaded);
    if (!loaded) find("#screenshot-status").hidden = true;
  }
  // The chrome follows the game: it greets a fresh load, then steps back.
  if (modeChanged && mode === "loaded") showChrome();
  if (state === "playing" && previousState !== state) {
    updateRailArt(currentGameItem());
  }
  if (state !== "playing") holdChrome();
  else if (previousState !== "playing") showChrome();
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
  if (state === "playing" && pendingRecord && stateIdentity) {
    pendingRecord = false;
    recordRecent();
  }

  if (state === "error" && previousState !== "error" && update.detail === "stopped") superviseCrash(previousState);
  if (state === "error") {
    reloading = false;
    showError(message(update));
    if (previousState !== "error") {
      const info = update.cartridge;
      const name = fileName.split(/[\\/]/).pop().replace(/[\x00-\x1f\x7f]/g, "").slice(0, 255);
      const details = [
        name && t("File") + " — " + name,
        info && t("System") + " — " + systemLabelOf(info.system),
        Number.isFinite(loadedSize) && t("Size") + " — " + loadedSize + " B",
        info?.header,
      ].filter(Boolean);
      const title = find("#refusal-title");
      const platform = find("#refusal-system");
      title.textContent = name.replace(/\.[^.]+$/, "").replace(/(?:\s*\([^()]*\))+$/, "").trim() || name;
      title.hidden = !title.textContent;
      platform.textContent = info ? systemLabelOf(info.system) : "";
      platform.hidden = !platform.textContent;
      // Trying again asks the desktop shell for the Color BIOS again.
      const biosRefused = Boolean(window.lfNgpcPackage) && update.detail?.startsWith("Neo Geo Pocket Color needs");
      refusalRetry.hidden = (update.detail !== "stopped" && !biosRefused) || !retryGame;
      refusalHome.classList.toggle("primary", refusalRetry.hidden);
      if (update.detail === "stopped") {
        refusalText.textContent = t("The game opened, then stopped unexpectedly.");
      } else if (update.detail === "Mega Drive PAL") {
        refusalText.textContent = t("This European game requires a PAL Mega Drive. FuturoPlayer currently supports NTSC only.");
      } else if (update.detail?.startsWith("MBC7 ")) {
        refusalText.textContent = t("This game needs a tilt sensor and EEPROM save memory. FuturoPlayer doesn’t support this cartridge yet.");
      }
      refusalReport = report({
        text: refusalText.textContent, details, code: update.code, detail: update.detail,
        // A load can fail before the cartridge is read; the extension still names its core.
        system: info?.system ?? name.split(".").pop().toLowerCase(),
      });
      if (window.lfControllerReady) console.warn("[FuturoPlayer] load refused", update.code, update.detail,
        info?.system, info?.size, info?.header);
    }
    // A refusal puts the next action under the sentence, in place of the
    // picture; focus lands on it once, not on every repeated report.
    if (previousState !== "error") (refusalRetry.hidden ? refusalHome : refusalRetry).focus();
  } else {
    // A ring report arrives several times a second, so write only when the text
    // changes: a needless textContent write churns the DOM and would look like a
    // status change to an observer.
    const text = parked ? "" : reloadingNow ? t("Reloading game...") : message(update);
    if (status.textContent !== text) status.textContent = text;
    if (!loading) reloading = false;
    status.setAttribute("role", "status");
    status.classList.remove("error");
    if (refusalText.textContent) refusalText.textContent = "";
  }
  previousState = state;

  // The game-save view owns battery data and its revision history.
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
  saveOptionsButton.hidden = !ready && update.saveState !== "refused";
  renderHistory();

  const highScoreText = !loaded ? ""
    : update.highScore === "unsupported" ? t("High scores are not saved for this game.")
      : update.highScore === "saved" ? t("High scores are saved.") : "";
  highScoreNote.hidden = !highScoreText;
  if (highScoreNote.textContent !== highScoreText) highScoreNote.textContent = highScoreText;

  const title = fileName.split(/[\\/]/).pop().replace(/\.[^.]+$/, "")
    .replace(/(?:\s*\([^()]*\))+$/, "").trim().slice(0, 80);
  const label = loaded ? title || systemLabel() : "";
  if (gameLabel.textContent !== label) gameLabel.textContent = label;
  updateRailMeta(update);

  buttons.pause.disabled = !loaded;
  const playback = state === "paused" ? "Resume" : "Pause";
  if (buttons.pause.getAttribute("aria-label") !== t(playback)) {
    buttons.pause.setAttribute("aria-label", t(playback));
    buttons.pause.replaceChildren(glyph(playback === "Resume" ? "play" : "pause"));
  }
  buttons.mute.disabled = !loaded;
  buttons.fullscreen.disabled = !loaded;
  buttons.open.disabled = !loaded;
  buttons.mute.setAttribute("aria-pressed", String(Boolean(muted)));
  buttons.mute.setAttribute("aria-label", muted ? t("Unmute") : t("Mute"));
  volumeButton.style.setProperty("--level", muted ? "0%" : volumeLevel.value + "%");
  setTile(menuMute, muted ? "muted" : "volume", muted ? "Unmute" : "Mute");
  menuMute.setAttribute("aria-label", t(muted ? "Unmute" : "Mute"));
  if (loaded && wasMuted !== muted && typeof wasMuted === "boolean") showVolume(muted);
  if (!loaded) volumeNote.hidden = true;
  buttons.sharp.disabled = !loaded;
  buttons.cropNes.hidden = systemName !== "nes";
  buttons.sound.hidden = !(state === "playing" && audioBlocked);
  audioNotice.hidden = !(loaded && audioBlocked);
  helpLine.hidden = true;

  // The 7800 console controls are hidden for a NES game and while nothing is
  // loaded, so no control is offered that the machine cannot use.
  const showConsole = loaded && a78;
  for (const group of Object.values(groups)) group.hidden = !showConsole;
  buttons.select.disabled = !loaded;
  buttons.leftDifficulty.disabled = !loaded;
  buttons.rightDifficulty.disabled = !loaded;
  regionSelect.disabled = !loaded;
  saveKey.disabled = !loaded || update.saveKey === "declared" || update.saveDevice === "hsc";
  if (update.saveKey) {
    saveKey.checked = update.saveKey !== "off";
    if (update.saveKey === "declared") saveKeyHint.textContent = t("Declared by the cartridge.");
    else if (update.saveDevice === "hsc") {
      saveKeyHint.textContent = t("This cartridge uses a high-score device.");
    } else if (update.saveKey === "attached") {
      saveKeyHint.textContent = t("SaveKey is on for this game.");
    } else {
      saveKeyHint.textContent =
        t("Off by default. Turn on for games that save but do not declare it.");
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
      regionHint.textContent = t`From cartridge: ${update.region === "pal" ? "PAL" : "NTSC"}`;
    } else if (update.regionSource === "selected") {
      regionHint.textContent = t`Selected: ${update.region === "pal" ? "PAL" : "NTSC"}`;
    } else if (update.regionSource === "prompt") {
      regionHint.textContent = update.region === "pal" ? "PAL" : "NTSC";
    } else {
      regionHint.textContent = t("Auto uses the cartridge header; otherwise NTSC.");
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
  screenBox.dataset.system = systemName;
  if (systemName === "nes") {
    screenBox.style.width = "100%";
    screenBox.style.height = "100%";
    return;
  }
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
let sessionElapsed = 0;

function playedSeconds() {
  const elapsed = sessionElapsed + (sessionStartedAt ? performance.now() - sessionStartedAt : 0);
  return Math.max(0, Math.floor(elapsed / 1000));
}

function sessionText(total = playedSeconds()) {
  const hours = Math.floor(total / 3600);
  const minutes = Math.floor((total % 3600) / 60);
  const seconds = String(total % 60).padStart(2, "0");
  return hours > 0
    ? t`Played ${hours}:${String(minutes).padStart(2, "0")}:${seconds}`
    : t`Played ${minutes}:${seconds}`;
}

// One view at a time: the row, the settings, or the controls. Back returns to
// the row and focus goes to the tile that opened the view.
function showMenuView(name, { focus = true } = {}) {
  choosingReplacement = false;
  if (!volumePanel.hidden) setVolumePanel(false);
  pauseBack.parentElement.hidden = name !== "tiles";
  menuView = Object.hasOwn(menuViews, name) ? name : "tiles";
  for (const [key, view] of Object.entries(menuViews)) view.hidden = key !== menuView;
  find(".menu-game").hidden = menuView !== "tiles";
  menuSheet.setAttribute("aria-labelledby", "menu-title");
  stateListOpen = menuView === "states";
  updateRestoreDisclosure();
  savePanel.hidden = menuView !== "saves";
  find("#states-game").textContent = gameLabel.textContent;
  find("#save-game-name").textContent = gameLabel.textContent;
  find("#save-version").textContent = t("Current version");
  find("#states-game-save").hidden = saveOptionsButton.hidden;
  saveOptionsButton.setAttribute("aria-expanded", String(menuView === "saves"));
  menuSettingsTile.setAttribute("aria-expanded", String(menuView === "settings"));
  menuControlsTile.setAttribute("aria-expanded", String(menuView === "controls"));
  if (!focus) return;
  if (menuView === "states") {
    (stateCapture.hidden ? stateReplace : stateCapture).focus();
  } else if (menuView === "saves") {
    find("#saves-back").focus();
  } else if (menuView === "settings") {
    menuSheet.scrollTop = 0;
    menuSettingsBack.focus();
  } else if (menuView === "controls") {
    renderGameControls();
    menuSheet.scrollTop = 0;
    menuControlsBack.focus();
  } else menuResume.focus();
}

function backToTiles() {
  const from = menuView;
  showMenuView("tiles", { focus: false });
  const origin = { states: menuRestoreState, saves: saveOptionsButton, settings: menuSettingsTile, controls: menuControlsTile };
  origin[from]?.focus();
}

function currentGameItem() {
  return recentsItems.find(item => item.contentSha256 && item.contentSha256 === stateIdentity?.contentSha256);
}

function updateRailArt(item) {
  // A game just started from its page has its box before recents knows it.
  const source = item?.artwork || item?.titleArt || launchArt;
  if (!source) {
    railArt.hidden = true;
    railArt.removeAttribute("src");
    railFrame.hidden = false;
    drawThumbnail(railFrame);
    return;
  }
  railArt.hidden = false;
  railFrame.hidden = true;
  if (railArt.src !== source) railArt.src = source;
}

function updatePauseArt(item) {
  const description = find("#menu-description");
  description.textContent = item?.description ?? "";
  description.hidden = !description.textContent;
  const source = item?.artwork || item?.titleArt;
  const existing = menuGameMark.querySelector("img");
  const fallback = menuGameMark.querySelector(".menu-system-icon");
  fallback?.remove();
  if (!source) {
    existing?.remove();
    const icon = glyph("system-" + systemName);
    if (icon) {
      icon.classList.add("menu-system-icon");
      menuGameMark.append(icon);
    }
    return;
  }
  const image = existing ?? document.createElement("img");
  image.alt = "";
  image.onerror = () => image.remove();
  if (image.src !== source) image.src = source;
  if (!existing) menuGameMark.append(image);
}

function menuGameMetaParts() {
  const parts = [systemLabelOf(systemName)];
  if (systemName === "a78") {
    parts.push(regionName === "pal" ? "PAL" : "NTSC");
    const on = latest.saveKey === "declared" || latest.saveKey === "attached"
      || latest.saveDevice === "hsc";
    parts.push(on ? t("SaveKey on") : t("SaveKey off"));
  }
  return parts;
}

function openMenu() {
  if (transport?.button === forwardButton) endTransport(false);
  if (!player || !isLoaded() || menuOpen || quitting || rewinding) return;
  grip = null;
  menuOpen = true;
  updateFavoriteButtons(currentFavoriteKey());
  updateFullscreen();
  updateClock();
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
  setChrome(false);
  showMenuView("tiles", { focus: false });
  if (stateIdentity?.contentSha256 && recentsStore) {
    const digest = stateIdentity.contentSha256;
    const preview = capturePreview();
    recordPending = recordPending.then(() => recentsStore.savePreview(digest, preview)).catch(() => null);
  }
  // As on the game page: the heading is the name, bracketed tags read as facts.
  const played = gameLabel.textContent;
  if (menuTitle) menuTitle.textContent = played.replace(/(?:\s*\([^()]*\))+$/, "").trim() || played || t("Paused");
  const menuFacts = find("#menu-facts");
  menuFacts.replaceChildren(...[...played.matchAll(/\(([^()]+)\)/g)].map(match => {
    const fact = document.createElement("li");
    fact.textContent = match[1];
    return fact;
  }));
  menuFacts.hidden = !menuFacts.children.length;
  if (menuSession) menuSession.textContent = sessionText();
  menuGameMark.dataset.system = systemName;
  updatePauseArt(currentGameItem());
  if (menuGameMeta) {
    menuGameMeta.replaceChildren(...menuGameMetaParts().map(part => {
      const span = document.createElement("span");
      span.textContent = part;
      return span;
    }));
    const mark = glyph("system-" + systemName);
    if (mark) menuGameMeta.prepend(mark);
  }
  menuResume.focus();
}

function closeMenu({ resume = true } = {}) {
  if (!menuOpen || quitting) return;
  menuOpen = false;
  if (!volumePanel.hidden) setVolumePanel(false);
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
  canvas.focus();
  if (document.body.hasAttribute("data-controller-input")) setChrome(false);
  else showChrome();
}

// Only an explicit unsupported result takes the warning path. A storage
// failure must never discard a running game or promise a saved position.
async function saveQuitState() {
  const preview = capturePreview();
  const captured = await player.captureState();
  if (captured?.code === "unsupported") return "unsupported";
  if (!captured?.ok || !(captured.bytes instanceof Uint8Array) ||
      !stateStore || !stateIdentity || !stateRules) return "failed";
  const record = await stateRules.createStateRecord({ identity: stateIdentity, bytes: captured.bytes });
  record.slot = "auto";
  record.playSeconds = playedSeconds();
  if (preview) record.preview = preview;
  await stateStore.write(record);
  return "saved";
}

const gameOptions = find("#game-options");
const gameArt = gameOptions.querySelector(".game-art");
const gallerySteps = gameOptions.querySelectorAll(".gallery-step");
const gamePlay = gameOptions.querySelector(".primary");
const gameBack = gameOptions.querySelector(".game-options-back");
let optionTarget = null;
let hoveredGame = null;
const gameDetail = gameOptions.querySelector(".game-detail");
const gameLayout = gameOptions.querySelector(".game-options-layout");
const gameSettings = gameDetail.querySelector(".game-settings");
const detailBack = gameDetail.querySelector(".game-detail-back");
const guide = find(".game-controls");
const keyboardGuide = find(".game-keyboard");
const keyboardTab = find("#keyboard-tab");
keyboardTab.addEventListener("click", () => {
  keyboardTab.setAttribute("aria-expanded", String(keyboardTab.getAttribute("aria-expanded") !== "true"));
});
const preferenceCache = new Map();

function gamePreferences(key) {
  if (preferenceCache.has(key)) return preferenceCache.get(key);
  try {
    const saved = JSON.parse(localStorage.getItem("lf:game:" + key));
    if (saved && typeof saved === "object") return saved;
  } catch { /* Storage is optional. */ }
  return {};
}

function setGameHint(hint, pad, active) {
  const labels = inputLabels(pad);
  const label = document.createElement("span");
  label.textContent = labels[9] === "Options" ? "" : " Options";
  hint.replaceChildren();
  if (active) {
    const close = document.createElement("span");
    close.textContent = " " + t("Close");
    hint.append(labels[3], close, "   ");
  }
  hint.append(labels[9], label);
}

function currentFavoriteKey() {
  return stateIdentity?.contentSha256 ?? systemName + ":" + fileName.split(/[\\/]/).pop().replace(/\.[^.]+$/, "");
}

function favoriteKey(target) {
  const { digest, gameSystem, gameName } = target.dataset;
  if (digest) return digest;
  const matches = recentsItems.filter(item => item.name === gameName && item.system === gameSystem);
  return (matches.length === 1 && matches[0].contentSha256) || gameSystem + ":" + gameName;
}

function updateFavoriteCard(card) {
  const favorite = gamePreferences(favoriteKey(card)).favorite === true;
  card.toggleAttribute("data-favorite", favorite);
  let star = card.querySelector(".favorite-star");
  if (!favorite) star?.remove();
  else if (!star && card.classList.contains("recents-item")) {
    star = glyph("star");
    if (!star) return;
    star.classList.add("favorite-star");
    card.append(star);
  }
}

function updateFavoriteButtons(key) {
  const value = String(gamePreferences(key).favorite === true);
  for (const button of [menuFavorite, gameFavorite]) button.setAttribute("aria-pressed", value);
}

function saveGamePreferences(key, changes) {
  const prefs = { ...gamePreferences(key), ...changes };
  preferenceCache.set(key, prefs);
  try { localStorage.setItem("lf:game:" + key, JSON.stringify(prefs)); } catch { /* Session only. */ }
}

function toggleFavorite(key) {
  const focused = document.activeElement;
  const position = cardPosition(focused);
  const favorite = !gamePreferences(key).favorite;
  saveGamePreferences(key, { favorite });
  showStateNote(t(favorite ? "Added to favorites" : "Removed from favorites"));
  if (gameOptions.open) gameOptions.append(stateNote);
  else if (stateNote.parentElement !== document.body) document.body.append(stateNote);
  updateFavoriteButtons(key);
  for (const card of launcher.querySelectorAll("[data-game-system]")) {
    if (favoriteKey(card) === key) updateFavoriteCard(card);
  }
  if (!recentFilters.hidden && !discovering) {
    updateRecentFilters();
    if (position && focused.closest("[hidden]")) restorePosition(position);
  }
}

function showGameDetail(view) {
  stopPreviewVideo();
  gameLayout.hidden = true;
  gameDetail.hidden = false;
  gameSettings.hidden = view !== "settings";
  gameDetail.querySelector(".game-platform").textContent = find("#game-options-title").textContent;
  gameDetail.querySelector("h2").textContent = t(view === "settings" ? "Game settings" : "Controls");
  if (view === "controls") {
    gameDetail.append(guide, keyboardGuide);
    const system = optionTarget.dataset.gameSystem;
    renderGameControls(system, optionTarget.dataset.gameName);
    menuControlsText.textContent = HELP[system];
    detailBack.focus();
  } else {
    const prefs = gamePreferences(optionTarget.dataset.digest ?? optionTarget.dataset.gameName);
    for (const button of gameSettings.querySelectorAll("[data-pref]")) {
      const key = button.dataset.pref;
      const value = prefs[key] ?? (key === "restore" || find("#start-" + key).getAttribute("aria-checked") === "true");
      button.setAttribute("aria-checked", String(value));
    }
    gameSettings.querySelector("button").focus();
  }
}

function closeGameDetail() {
  const view = gameSettings.hidden ? "controls" : "settings";
  find("#menu-view-controls").append(guide, keyboardGuide);
  gameDetail.hidden = true;
  gameLayout.hidden = false;
  if (gameOptions.open) renderGalleryMedia();
  gameOptions.querySelector('[data-view="' + view + '"]').focus();
}

const syncMetadata = find("#sync-metadata");
const metadataJobs = new Set();
const failedMetadata = new Set();

function updateMetadataAction(item) {
  syncMetadata.hidden = !window.lfSyncMetadata || !item?.contentSha256;
  if (syncMetadata.hidden) return;
  const busy = metadataJobs.has(item.id);
  const hasInfo = Boolean(item.titleArt || item.artwork || item.screenshot || item.description);
  const synced = Boolean(item.video && hasInfo);
  syncMetadata.setAttribute("aria-disabled", String(busy));
  const label = busy ? "Syncing…" : synced ? "Metadata and video synced"
    : hasInfo ? (failedMetadata.has(item.id) ? "No video found · Retry" : "Info synced · Check for video")
    : failedMetadata.has(item.id) ? "Retry sync" : "Sync metadata";
  syncMetadata.replaceChildren(glyph(!busy && hasInfo ? "saved-check" : "sync"), t(label));
}

function updateGameInfo(target) {
  const item = recentsItems.find(entry => entry.id && entry.id === target.dataset.recentId) ?? cardMedia.get(target)?.item;
  updateMetadataAction(item);
  updateFavoriteButtons(favoriteKey(target));
  const title = target === menuOptions ? gameLabel.textContent : target.querySelector(".recents-name, .home-row-name").textContent;
  // The heading is the game's name; the dump's bracketed tags read as facts.
  const fullName = title.replace(/\.(nes|a78|gbc?|sms|gg|md|gen|pce|wsc?|ngc|ngp|gnmv)$/i, "");
  const tags = [...(target.dataset.gameName ?? fullName).matchAll(/\(([^()]+)\)/g)].map(match => match[1]);
  gameOptions.querySelector("h2").textContent = fullName.replace(/(?:\s*\([^()]*\))+$/, "").trim() || fullName;
  const facts = gameOptions.querySelector(".game-facts");
  facts.replaceChildren(...tags.map(tag => {
    const fact = document.createElement("li");
    fact.textContent = tag;
    return fact;
  }));
  facts.hidden = !tags.length;
  const platform = gameOptions.querySelector(".game-platform");
  platform.textContent = systemLabelOf(target.dataset.gameSystem);
  const consoleArt = glyph("system-" + target.dataset.gameSystem);
  if (consoleArt) platform.prepend(consoleArt);
  gameOptions.querySelector("h2").toggleAttribute("data-loading",
    "fetching" in target.dataset || metadataJobs.has(item?.id));
  const description = gameOptions.querySelector(".game-description");
  description.textContent = item?.description || t("No description for this game yet.");
  description.toggleAttribute("data-empty", !item?.description);
  const media = cardMedia.get(target);
  const selected = galleryMedia[galleryIndex]?.value;
  galleryMedia = [
    ...(media?.sources ?? []).map(value => ({
      value,
      label: t(value === item?.titleArt ? "Title screen" : value === item?.artwork ? "Box art" : "Screenshot"),
    })),
    { value: media?.item.video, label: t("Downloaded video") },
    { value: media?.item.personal, label: t("Your gameplay") },
  ].filter(entry => entry.value &&
    !(gameOptions.hasAttribute("data-live") && entry.value === item?.titleArt));
  const index = galleryMedia.findIndex(entry => entry.value === selected);
  if (index >= 0) galleryIndex = index;
  else galleryIndex = Math.min(galleryIndex, Math.max(0, galleryMedia.length - 1));
  if (gameLayout.hidden) return;
  if (previewVideo?.parentElement === gameArt && selected === galleryMedia[galleryIndex]?.value) {
    updateGalleryCount();
  } else renderGalleryMedia();
}

function updateGalleryCount() {
  for (const step of gallerySteps) step.hidden = galleryMedia.length < 2;
  renderGalleryThumbs();
  const entry = galleryMedia[galleryIndex];
  if (!entry) return;
  const count = gameArt.querySelector(".game-art-count") ?? document.createElement("span");
  count.className = "game-art-count";
  count.textContent = entry.label + " · " + (galleryIndex + 1) + " / " + galleryMedia.length;
  if (!count.parentElement) gameArt.append(count);
}

function renderGalleryThumbs() {
  const strip = gameOptions.querySelector(".game-thumbs");
  strip.hidden = galleryMedia.length < (gameOptions.hasAttribute("data-live") ? 1 : 2);
  const focusedIndex = [...strip.children].indexOf(document.activeElement);
  strip.replaceChildren(...(strip.hidden ? [] : galleryMedia.map((entry, index) => {
    const thumb = document.createElement("button");
    thumb.type = "button";
    thumb.className = "game-thumb";
    thumb.setAttribute("aria-label", entry.label ?? "");
    thumb.setAttribute("aria-current", String(index === galleryIndex));
    if (typeof entry.value === "string") {
      const image = document.createElement("img");
      image.alt = "";
      image.src = entry.value;
      thumb.append(image);
    } else thumb.append(glyph("play"));
    thumb.addEventListener("click", () => {
      if (galleryIndex === index) {
        if (index === 0 && gameOptions.hasAttribute("data-live")) return attractStage.click();
        return gameArt.click();
      }
      galleryIndex = index;
      renderGalleryMedia();
    });
    return thumb;
  })));
  if (focusedIndex >= 0) strip.children[focusedIndex]?.focus();
}

function moveGallery(delta) {
  if (galleryMedia.length < 2) return;
  galleryIndex = (galleryIndex + delta + galleryMedia.length) % galleryMedia.length;
  renderGalleryMedia();
}

function renderGalleryMedia() {
  stopPreviewVideo();
  gameArt.replaceChildren();
  const zoomed = gameArt.getAttribute("aria-pressed") === "true";
  // Beside the running preview the box stays put, and the other pictures take
  // the preview's place. Full screen shows whichever picture is chosen.
  const beside = gameOptions.hasAttribute("data-live") && !zoomed;
  const still = find("#preview-still");
  const chosen = galleryMedia[galleryIndex]?.value;
  still.hidden = !(beside && galleryIndex > 0 && typeof chosen === "string");
  if (still.hidden) still.removeAttribute("src");
  else still.src = chosen;
  still.parentElement.toggleAttribute("data-still", !still.hidden);
  const entry = galleryMedia[beside ? 0 : galleryIndex];
  gameArt.disabled = !entry;
  updateGalleryCount();
  for (const [index, thumb] of [...gameOptions.querySelector(".game-thumbs").children].entries()) {
    thumb.setAttribute("aria-current", String(index === galleryIndex));
  }
  if (!entry) {
    const mark = systemGlyph(optionTarget.dataset.gameSystem);
    if (mark) gameArt.append(mark);
    return;
  }
  const video = entry.value === true || entry.value instanceof Uint8Array;
  if (video && (zoomed || !matchMedia("(prefers-reduced-motion: reduce)").matches)) {
    playClip(gameArt, entry.value === true ? cardMedia.get(optionTarget).item.contentSha256 : entry.value, () => {
      galleryMedia.splice(galleryIndex, 1);
      galleryIndex = 0;
      renderGalleryMedia();
    });
  } else {
    const image = document.createElement("img");
    image.className = "recents-preview";
    image.alt = "";
    const source = video ? cardMedia.get(optionTarget)?.sources?.[0] : entry.value;
    if (source) {
      image.src = source;
      const cover = source === cardMedia.get(optionTarget)?.item.artwork;
      gameArt.append(cover && !zoomed ? gameBox(image) : image);
    } else {
      const mark = systemGlyph(optionTarget.dataset.gameSystem);
      if (mark) gameArt.append(mark);
    }
  }
}

function preparePauseOptions() {
  const digest = stateIdentity?.contentSha256;
  const item = recentsItems.find(entry => digest && entry.contentSha256 === digest) ?? {};
  menuOptions.dataset.gameSystem = systemName;
  menuOptions.dataset.gameName = gameLabel.textContent;
  menuOptions.dataset.digest = currentFavoriteKey();
  menuOptions.dataset.recentId = item.id ?? "";
  const sources = [item.artwork, item.titleArt, item.screenshot].filter(Boolean);
  if (!sources.length) {
    const frame = capturePreview();
    if (frame) sources.push(frame);
  }
  cardMedia.set(menuOptions, { item, sources, index: 0 });
}

function openGameOptions(target) {
  const fromPause = target === menuOptions && menuOpen && menuView === "tiles";
  if (!target?.isConnected || target.closest("[hidden]") || gameOptions.open ||
      (!fromPause && document.body.dataset.mode !== "launcher") || !pending.hidden || quitScreen.open ||
      find("#folder-picker").open || !find("#shortcuts").hidden) return;
  optionsPosition = cardPosition(target);
  if (fromPause) {
    optionsReturnFocus = document.activeElement;
    preparePauseOptions();
  }
  if (target.classList.contains("home-row") && !cardMedia.has(target)) {
    const item = recentsItems.find(entry => entry.system === target.dataset.gameSystem &&
      entry.name === target.dataset.gameName) ?? {};
    const media = { item, sources: [item.artwork, item.titleArt, item.screenshot].filter(Boolean), index: 0 };
    cardMedia.set(target, media);
    if (!item.artwork && window.lfHome?.artwork) {
      void window.lfHome.artwork(target.dataset.entryId).then(art => {
        if (!art || !target.isConnected) return;
        media.item = { ...item, ...art };
        media.sources = [media.item.artwork, media.item.titleArt, media.item.screenshot].filter(Boolean);
        if (gameOptions.open && optionTarget === target) updateGameInfo(target);
      }).catch(() => {});
    }
  }
  optionTarget = target;
  const media = cardMedia.get(target);
  const selected = media?.sources?.[0];
  galleryMedia = [{ value: selected }];
  galleryIndex = 0;
  const active = fromPause || target.hasAttribute("data-active-game");
  gameClose.hidden = !parked || !active || fromPause;
  gameArt.setAttribute("aria-pressed", "false");
  target.focus({ preventScroll: true });
  gameOptions.showModal();
  cycleHighlights(null);
  if (!fromPause && !active) {
    attractQueue({ id: target.dataset.entryId ?? target.dataset.recentId ?? media?.item?.id,
      system: target.dataset.gameSystem, name: target.dataset.gameName });
  }
  updateGameInfo(target);
  gamePlay.querySelector("span").textContent = t(active ? "Resume" : "Play");

  gamePlay.focus();
}

// The opening screen: one unplayed game at a time, each as its full game page.
const spotlight = { items: [], index: 0, host: null };
const spotlightButtons = [find("#spotlight-next"), find("#spotlight-previous")];

function showSpotlightPlace() {
  const head = find("#spotlight-head");
  head.hidden = false;
  head.textContent = t("Discover") + " · " + (spotlight.index + 1) + " / " + spotlight.items.length;
}

// Attract mode: the game in front runs its own title and demo, with sound. It
// is a separate player with its own save area, and no controller drives it.
const attractStage = find("#preview-stage");
let attractPlayer = null;
let attractRun = 0;
let attractTimer = 0;
let attractLoaded = null;
let attractFile = null;
let attractId = null;
// The preview frame takes the picture's own shape, so there are no bars round
// it. These stand in until the first frame says what the shape is.
const ATTRACT_RATIOS = { nes: 1.265, gb: 10 / 9, gbc: 10 / 9, pce: 128 / 105, ws: 14 / 9, wsc: 14 / 9 };
const attractShape = ratio => gameOptions.style.setProperty("--preview-ratio", String(ratio));
const attractScreen = find("#preview-screen");
// The running preview fills the window; the same input, or Back, returns.
const attractFull = on => attractStage.toggleAttribute("data-full", on);
find("#attract-sound").addEventListener("click", event => {
  event.stopPropagation();
  setPreviewSound(!previewSound);
});
attractStage.addEventListener("click", () => {
  if (!find("#preview-still").hidden) return gameArt.click();
  if (!("loading" in attractStage.dataset)) attractFull(!attractStage.hasAttribute("data-full"));
});
new MutationObserver(() => {
  if (attractPlayer && attractScreen.width && attractScreen.height) attractShape(attractScreen.width / attractScreen.height);
}).observe(attractScreen, { attributes: true, attributeFilter: ["width", "height"] });
// Set while Play loads the previewed game behind the still running preview.
let attractCarry = null;
let launchArt = null;

function attractClose() {
  attractStop();
  if (gameOptions.open) gameOptions.close();
}

// The preview stays on screen, with sound, until the real game is ready.
function attractPlay() {
  if (attractCarry) return;
  const picked = cardMedia.get(optionTarget)?.item;
  attractCarry = { art: picked?.artwork ?? picked?.titleArt ?? null, source: attractPlayer, loaded: attractLoaded, id: attractId, file: attractFile };
  void openChosenFile(attractFile);
}

function attractStop() {
  attractRun++;
  clearTimeout(attractTimer);
  attractPlayer?.destroy();
  attractPlayer = null;
  attractLoaded = null;
  attractCarry = null;
  attractStage.hidden = true;
  delete attractStage.dataset.loading;
  attractFull(false);
  gameOptions.removeAttribute("data-live");
  updateGalleryCount();
}

// The preview is quiet whenever nobody can be listening: the window is in the
// background, or nothing has been pressed for a while.
const ATTRACT_IDLE_MS = 3 * 60 * 1000;
let attractIdleTimer = 0;
let attractIdle = false;
function attractSound(item) {
  if (!attractPlayer) return;
  const volume = volumeLevel.valueAsNumber;
  const chosen = gamePreferences(item?.name ?? "").muted === true;
  attractPlayer.setVolume(volume / 100);
  attractPlayer.setMuted(!previewSound || attractIdle || chosen || volume === 0 ||
    find("#start-muted").getAttribute("aria-checked") === "true");
}

function attractAttention() {
  if (!attractPlayer) return;
  if (document.hidden || !document.hasFocus()) attractPlayer.pause();
  else attractPlayer.resume();
}

function attractAwake() {
  clearTimeout(attractIdleTimer);
  if (attractIdle) {
    attractIdle = false;
    attractSound(attractItem);
  }
  attractIdleTimer = setTimeout(() => {
    attractIdle = true;
    attractSound(attractItem);
  }, ATTRACT_IDLE_MS);
}

let attractItem = null;
for (const type of ["blur", "focus"]) window.addEventListener(type, () => attractAttention());
document.addEventListener("visibilitychange", attractAttention);
for (const type of ["pointerdown", "pointermove", "keydown"]) window.addEventListener(type, attractAwake, { passive: true, capture: true });

// The speaker on the preview is the same "Preview sound" switch as in Settings.
function attractSoundLabel() {
  const button = find("#attract-sound");
  button.setAttribute("aria-label", t(previewSound ? "Turn preview sound off" : "Turn preview sound on"));
  button.title = button.getAttribute("aria-label");
  button.replaceChildren(glyph(previewSound ? "volume" : "muted") ?? (previewSound ? "♪" : "×"));
}

async function attractSaveLock(name) {
  const rules = await import(new URL(files?.saveRules ?? "saves.mjs", document.baseURI).href);
  return rules.holdSaveLock("preview:" + name);
}

// Waits a moment, so flicking through games does not start each one.
function attractQueue(item) {
  attractStop();
  attractItem = item;
  attractSoundLabel();
  if (!item.id || !window.lfPreview || !["nes", "a78", "gb", "gbc", "sms", "gg", "md", "pce", "ws", "wsc"].includes(item.system)) return;
  const run = attractRun;
  // The screen holds its place, box in the corner, while the game starts.
  attractStage.hidden = false;
  attractStage.dataset.loading = "";
  attractShape(ATTRACT_RATIOS[item.system] ?? 4 / 3);
  gameOptions.setAttribute("data-live", "");
  updateGalleryCount();
  attractTimer = setTimeout(async () => {
    const game = await window.lfPreview(item.id).catch(() => null);
    if (run !== attractRun) return;
    if (!game || !/\.(nes|a78|gbc?|sms|gg|md|gen|pce|wsc?)$/i.test(game.name)) return attractStop();
    try {
      attractPlayer = createPlayer(attractScreen, {
        cropNes: true,
        // A crashed preview is simply dropped; the pictures stay.
        onState: update => { if (update.state === "error" && run === attractRun) setTimeout(attractStop, 0); },
        assetBase: new URL("./", document.baseURI).href,
        files,
        saveNamespace: "libfuturo-preview",
        legacyIndexedDB: null,
        saveLock: attractSaveLock,
        selectPad: () => [],
        fallbackPad: () => null,
      });
      attractAwake();
      attractSound(item);
      attractFile = new File([game.bytes], game.name);
      const loaded = await attractPlayer.load(attractFile);
      if (run !== attractRun) return;
      attractLoaded = loaded;
      attractId = item.id;
      if (attractScreen.width && attractScreen.height) attractShape(attractScreen.width / attractScreen.height);
      delete attractStage.dataset.loading;
      attractAttention();
      if (attractStage.contains(document.activeElement)) gamePlay.focus();
    } catch {
      if (run === attractRun) attractStop();
    }
  }, 700);
}

function showSpotlight(index) {
  if (attractCarry) return;
  const count = spotlight.items.length;
  spotlight.index = (index + count) % count;
  const item = spotlight.items[spotlight.index];
  const card = document.createElement("button");
  card.type = "button";
  card.tabIndex = -1;
  card.dataset.gameSystem = item.system;
  card.dataset.gameName = item.name;
  const name = document.createElement("span");
  name.className = "recents-name";
  name.textContent = item.name;
  card.append(name);
  const sources = () => [item.artwork, item.titleArt, item.screenshot].filter(Boolean);
  const media = { item, sources: sources(), index: 0 };
  cardMedia.set(card, media);
  card.addEventListener("click", () => {
    attractStop();
    void window.lfHome.open(item.id).catch(() => null);
  });
  spotlight.host.replaceChildren(card);
  for (const button of spotlightButtons) button.hidden = count < 2;
  showSpotlightPlace();
  if (gameOptions.open) {
    optionTarget = card;
    galleryMedia = [];
    galleryIndex = 0;
    gameArt.setAttribute("aria-pressed", "false");
    attractQueue({ id: item.id, system: item.system, name: item.name });
    updateGameInfo(card);
  } else {
    gameOptions.setAttribute("data-spotlight", "");
    openGameOptions(card);
    if (!gameOptions.open) return gameOptions.removeAttribute("data-spotlight");
    gameBack.querySelector("span").textContent = t("Home");
  }
  // The cover first; screenshots and the summary take longer.
  const fetchArt = details => window.lfHome.artwork(item.id, details).then(art => {
    if (!art) return;
    Object.assign(item, art);
    media.sources = sources();
    if (gameOptions.open && optionTarget === card) updateGameInfo(card);
  }).catch(() => {});
  card.dataset.fetching = "";
  void fetchArt(false).then(() => fetchArt(true)).finally(() => {
    delete card.dataset.fetching;
    if (gameOptions.open && optionTarget === card) updateGameInfo(card);
  });
}

// Box art, title screens, screenshots and summaries are fetched for the whole
// library whenever the app is open. It waits while a game is running, so it
// never competes with play. Only ids are kept here; the host caches pictures.
const backfill = { done: 0, total: 0, found: 0, seen: new Set(), onFound: null };
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

// Progress lives in Settings.
function showBackfill() {
  const section = find("#library-art");
  section.hidden = !backfill.total;
  const running = backfill.done < backfill.total;
  const bar = find("#library-art-progress");
  bar.max = backfill.total || 1;
  bar.value = backfill.done;
  find("#library-art-status").textContent = (running ? t("Finding box art and details") : t("Library art up to date")) +
    " · " + backfill.done + " / " + backfill.total;
  if (!running) find("#library-art-current").textContent = "";
  find("#library-art-found").textContent = t("Games with pictures") + " · " + backfill.found;
}

async function scanLibrary() {
  await home.refresh();
  const queue = home.getRoots().map(root => [root.id, null]);
  const games = [];
  for (let i = 0; i < queue.length && i < 500 && games.length < 20000; i++) {
    const [root, folder] = queue[i];
    const result = await window.lfHome.list(root, folder).catch(() => null);
    if (!result?.ok) continue;
    for (const entry of result.entries) {
      if (entry.kind === "folder") queue.push([root, entry.id]);
      else if (entry.supported && Object.hasOwn(systems, entry.system)) {
        games.push({ ...entry, name: entry.name.replace(/\.[^.]+$/, "") });
      }
    }
  }
  for (let i = games.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [games[i], games[j]] = [games[j], games[i]];
  }
  return games;
}

async function runBackfill() {
  if (!window.lfHome?.artwork) return;
  for (;;) {
    const games = await scanLibrary();
    let misses = {};
    try { misses = JSON.parse(localStorage.getItem("lf:art-misses") ?? "{}") ?? {}; } catch { /* Ask again. */ }
    for (const [id, at] of Object.entries(misses)) if (Date.now() - at > 24 * 60 * 60 * 1000) delete misses[id];
    const pending = games.filter(game => !backfill.seen.has(game.id) && !misses[game.id]);
    backfill.total = games.length;
    backfill.done = games.length - pending.length;
    showBackfill();
    let next = 0;
    const work = async () => {
      while (next < pending.length) {
        if (document.body.dataset.mode !== "launcher") { await sleep(2000); continue; }
        const game = pending[next++];
        find("#library-art-current").textContent = game.name;
        const art = await window.lfHome.artwork(game.id, true).catch(() => null);
        backfill.done++;
        // A game with no pictures yet is asked about again on the next pass.
        if (art && (art.artwork || art.titleArt || art.screenshot)) {
          backfill.seen.add(game.id);
          backfill.found++;
          backfill.onFound?.(game);
        } else if (art && navigator.onLine !== false) misses[game.id] = Date.now();
        showBackfill();
      }
    };
    await Promise.all([work(), work()]);
    try { localStorage.setItem("lf:art-misses", JSON.stringify(misses)); } catch { /* Ask again. */ }
    await sleep(10 * 60 * 1000);
  }
}

// Suggestions are unplayed games whose pictures are already on this computer.
function startSpotlight() {
  if (!window.lfHome?.artwork) return;
  // Anyone already using the launcher keeps it.
  let touched = false;
  let opened = false;
  const note = () => { touched = true; };
  for (const type of ["pointerdown", "keydown"]) window.addEventListener(type, note, { once: true, capture: true });
  spotlight.host = document.createElement("div");
  spotlight.host.className = "sr-only";
  spotlight.host.setAttribute("aria-hidden", "true");
  document.body.append(spotlight.host);
  backfill.onFound = game => {
    if (discoveryPlayed().has(discoveryKey(game.system, game.name))) return;
    spotlight.items.push(game);
    if (gameOptions.open && gameOptions.hasAttribute("data-spotlight")) {
      for (const button of spotlightButtons) button.hidden = spotlight.items.length < 2;
      showSpotlightPlace();
    }
    // Only the untouched home screen, in front, is taken over.
    const busy = opened || touched || parked || !document.hasFocus() ||
      document.body.dataset.mode !== "launcher" || document.body.hasAttribute("data-controller-input") ||
      document.querySelector("dialog[open]") ||
      ["#launcher-settings", "#captures", "#controller-test", "#folders"].some(id => document.querySelector(id)?.hidden === false);
    if (busy) return;
    spotlight.returnTo = discoverButton;
    showSpotlight(spotlight.items.length - 1);
    opened = gameOptions.open;
  };
}

function navigateGameOptions(action) {
  if (!gameDetail.hidden) {
    if (action === "back" || action === "options" || action === "home") closeGameDetail();
    else if (action === "confirm") document.activeElement.click();
    else if (gameSettings.hidden && (action === "up" || action === "down")) {
      (action === "up" || !keyboardTab.offsetWidth ? detailBack : keyboardTab).focus();
    } else if (!gameSettings.hidden) {
      const rows = [detailBack, ...gameSettings.querySelectorAll("button")];
      const delta = action === "up" ? -1 : action === "down" ? 1 : 0;
      rows[(rows.indexOf(document.activeElement) + delta + rows.length) % rows.length].focus();
    }
    return;
  }
  // The game is on its way; nothing else on this page applies.
  if (attractCarry) return;
  if (find("#preview-stage").hasAttribute("data-full")) {
    if (["confirm", "back", "options", "home"].includes(action)) attractFull(false);
    return;
  }
  const zoomed = gameArt.getAttribute("aria-pressed") === "true";
  // The pictures sit below the buttons: down enters them, left and right pick
  // one, up returns to Play.
  const thumbs = gameOptions.querySelector(".game-thumbs");
  const speaker = find("#attract-sound");
  if (document.activeElement === speaker) {
    if (action === "down") return (thumbs.children[galleryIndex] ?? gamePlay).focus();
    if (action === "right" || action === "up") return gamePlay.focus();
    if (action === "left") return;
  }
  if (!zoomed && document.activeElement.closest(".game-gallery")) {
    if (action === "up") return speaker.checkVisibility() ? speaker.focus() : gamePlay.focus();
    if (action === "down") return;
    if ((action === "left" || action === "right") && galleryMedia.length > 1) {
      moveGallery(action === "left" ? -1 : 1);
      thumbs.children[galleryIndex]?.focus();
      return;
    }
  }
  if ((zoomed || document.activeElement.closest(".game-gallery")) && (action === "left" || action === "right")) {
    if (galleryMedia.length > 1) {
      moveGallery(action === "left" ? -1 : 1);
      return;
    }
  }
  if (gameOptions.hasAttribute("data-spotlight") && (action === "pageUp" || action === "pageDown")) {
    if (zoomed) return;
    return showSpotlight(spotlight.index + (action === "pageUp" ? -1 : 1));
  }
  if (action === "pageUp" || action === "pageDown") return;
  if (!zoomed && gameOptions.hasAttribute("data-spotlight") && (action === "left" || action === "right")) {
    showSpotlight(spotlight.index + (action === "left" ? -1 : 1));
    return;
  }
  if (action === "back" || action === "options" || action === "home") {
    if (zoomed) gameArt.click();
    else gameOptions.close();
  } else if (action === "confirm") {
    document.activeElement.click();
  } else if (!zoomed) {
    const actions = [...gameOptions.querySelectorAll(".game-actions button:not([hidden])")]
      .filter(button => !gameOptions.hasAttribute("data-spotlight") ||
        !(spotlightButtons.includes(button) || button === gameFavorite || button.dataset.view));
    const index = actions.indexOf(document.activeElement);
    if (document.activeElement === gameBack && action === "down") return actions[0].focus();
    if (action === "left" && !gameArt.disabled) gameArt.focus();
    if (action === "right") (index >= 0 ? gameBack : actions[0]).focus();
    if (action === "up") (actions[index - 1] ?? actions.at(-1)).focus();
    if (action === "down") {
      (actions[index + 1] ?? (index >= 0 && !thumbs.hidden ? thumbs.children[galleryIndex] : actions[0])).focus();
    }
  }
}

const quitScreen = find("#quit-screen");
const resetScreen = find("#reset-screen");
const quitDetail = find("#quit-detail");
const quitError = find("#quit-error");
const quitAction = quitScreen.querySelector('[data-action="confirm"]');
const cancelQuit = quitScreen.querySelector('[data-action="cancel"]');

async function quitPlayer() {
  if (quitting) return;
  quitting = true;
  quitScreen.inert = true;
  quitError.hidden = true;
  let saving = parked;
  try {
    if (parked) {
      const result = await saveQuitState();
      if (result === "failed" || (result === "unsupported" && snapshotSupport === true)) {
        throw new Error("snapshot");
      }
      if (!await player.drainSave()) throw new Error("save");
    }
    if (quitScreen.hasAttribute("data-close-game")) {
      quitScreen.close();
      return returnToLauncher();
    }
    saving = false;
    await clipWrites;
    if (!await window.lfQuitPlayer()) throw new Error("quit");
    quitScreen.close();
  } catch {
    quitError.textContent = saving
      ? t("Couldn’t save your place. The game is still paused. Try again.")
      : t("Couldn’t quit FuturoPlayer. Try again.");
    quitError.hidden = false;
  } finally {
    quitting = false;
    quitScreen.inert = false;
    if (quitScreen.open) cancelQuit.focus();
  }
}

function confirmQuit(closeGame = false) {
  if (closeGame && !parked) return;
  if (quitting || !pending.hidden || quitScreen.open) return;
  quitScreen.toggleAttribute("data-close-game", closeGame);
  const title = recentName(cardMedia.get(recentsList.querySelector("[data-active-game]"))?.item);
  find("#quit-title").textContent = closeGame ? t`Close ${title}?` : t("Quit FuturoPlayer?");
  setTile(quitAction, closeGame ? "close" : "power", closeGame ? "Close game" : "Quit");
  quitScreen.querySelector(".quit-symbol").hidden = closeGame;
  quitError.hidden = true;
  quitDetail.hidden = !parked;
  quitDetail.textContent = !parked ? "" : snapshotSupport === true
    ? t("Your place will be saved automatically.")
    : t("You’ll lose your place in this game.");
  quitScreen.showModal();
  cancelQuit.focus();
}

function navigateDecision(dialog, action) {
  const [cancel, confirm] = dialog.querySelectorAll(".quit-actions button");
  if (action === "back" || action === "home") cancel.click();
  else if (action === "confirm") document.activeElement.click();
  else if (action === "left" || action === "up") cancel.focus();
  else if (action === "right" || action === "down") confirm.focus();
}

function parkGame() {
  if (!isLoaded() || quitting || !pending.hidden || rewinding) return;
  const fromMenu = menuOpen;
  player.pause();
  closeMenu({ resume: false });
  menu.hidden = true;
  parked = true;
  recentSystem = "all";
  if (!fromMenu && recentsStore && stateIdentity?.contentSha256) {
    const digest = stateIdentity.contentSha256;
    const preview = capturePreview();
    recordPending = recordPending.then(() => recentsStore.savePreview(digest, preview)).catch(() => null);
  }
  show(latest);
  status.textContent = "";
  recentsList.querySelector("[data-active-game]")?.focus();
  if (shellPresent()) void loadRecents();
}

function resumeGame() {
  if (!parked || quitting || !pending.hidden) return;
  parked = false;
  window.history.replaceState(null, "");
  window.dispatchEvent(new PopStateEvent("popstate"));
  show(latest);
  player.resume();
  canvas.focus();
}

function returnToLauncher() {
  const returning = latest.state === "error" || pendingRecord;
  const origin = returning ? launchOrigin : null;
  showSaveWarning("");
  returnPosition = returning ? launchPosition : null;
  launchPosition = null;
  launchOrigin = null;
  parked = false;
  document.body.removeAttribute("data-parked");
  closeMenu({ resume: false });
  try { player?.destroy(); } catch { /* already gone */ }
  player = null;
  latest = { state: "idle", muted: false };
  previousState = "idle";
  systemName = "a78";
  regionName = "ntsc";
  fileName = "";
  retryGame = null;
  historyKey = null;

  reloading = false;
  document.body.dataset.mode = "launcher";
  window.lfControllerCapture?.(false);
  find("#screenshot-status").hidden = true;
  rail.hidden = true;
  screenBox.hidden = true;
  refusal.hidden = true;
  refusalText.textContent = "";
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
  clearRewind();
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
  if (controllerConnected && !returnPosition) {
    focusRecentOnReturn = !find("#recent-games").hidden;
    document.body.dataset.padNavigation = "";
    home?.handlePad("initial");
  } else input.focus();
  pendingRecord = false;
  // The launcher is visible again: show the recents row once the last browser
  // write has settled (a shell list is requested fresh), and refresh the home.
  void recordPending.then(() => loadRecents());
  void home?.refresh();
  if (origin) {
    window.history.replaceState(origin, "");
    window.dispatchEvent(new PopStateEvent("popstate", { state: origin }));
  }
  if (returnPosition && !discovering) {
    recentSystem = returnPosition.filter;
    renderRecents();
  }
}

const defaults = { 17: "capture", 18: "save", 19: "restore" };
const quickLabels = {
  save: "Save state", restore: "Restore state", capture: "Screenshot or video",
  screenshot: "Screenshot", mute: "Mute", fullscreen: "Full screen",
  menu: "Open the menu", launcher: "Return to launcher", none: "No action",
};
const bindings = new Map();
const bindingKey = pad => "lf:quick-actions:" + (pad?.id === "Nintendo Switch 2 Pro Controller" ? "switch2" : "switch");
function actionsFor(pad) {
  const key = bindingKey(pad);
  if (!bindings.has(key)) {
    let saved;
    try { saved = JSON.parse(localStorage.getItem(key)); } catch { /* Session only. */ }
    const profile = { ...defaults };
    for (const index of Object.keys(defaults)) {
      if (Object.hasOwn(quickLabels, saved?.[index])) profile[index] = saved[index];
    }
    bindings.set(key, profile);
  }
  return bindings.get(key);
}

const VOLUME_SETTLE_MS = 550;
const VOLUME_DEAD_ZONE = .18;
let volumeMotion = null;

function moveVolume(input, axis, now, digital) {
  const direction = Math.sign(axis);
  if (!direction || !input) {
    volumeMotion = null;
    return false;
  }
  let steps = 1;
  if (volumeMotion?.input !== input || volumeMotion.direction !== direction || volumeMotion.digital !== digital) {
    volumeMotion = { input, direction, digital, started: now, last: now, fraction: 0 };
  } else {
    const elapsed = Math.min(50, now - volumeMotion.last);
    volumeMotion.last = now;
    const held = now - volumeMotion.started;
    if (digital && held < 150) return false;
    const pressure = Math.min(1, (Math.abs(axis) - VOLUME_DEAD_ZONE) / (1 - VOLUME_DEAD_ZONE));
    const speed = digital
      ? 18 + 38 * Math.min(1, (held - 150) / 1000)
      : 8 * pressure + (232 + 110 * Math.min(1, held / 180)) * pressure ** 3;
    volumeMotion.fraction += elapsed * speed / 1000;
    steps = Math.floor(volumeMotion.fraction);
    volumeMotion.fraction -= steps;
  }
  const value = Math.max(0, Math.min(100, input.valueAsNumber + steps * direction));
  if (value === input.valueAsNumber) return false;
  input.value = String(value);
  input.dispatchEvent(new Event("input"));
  return true;
}

let muteGesture = null;
let suppressVolumeDirection = false;
function muteHeld(pad) {
  if (!pad) return false;
  if (pad.buttons?.[20]?.pressed) return true;
  if (!pad.buttons?.[17]?.pressed && !pad.buttons?.[18]?.pressed && !pad.buttons?.[19]?.pressed) return false;
  const profile = actionsFor(pad);
  return [17, 18, 19].some(index => profile[index] === "mute" && pad.buttons?.[index]?.pressed);
}

function ensurePlayer() {
  if (player) return player;
  player = createPlayer(canvas, {
    cropNes: buttons.cropNes.getAttribute("aria-checked") === "true",
    assetBase: new URL("./", document.baseURI).href,
    files,
    onState: show,
    onFrame: countFrame,
    fallbackPad: () => nativePad,
    selectPad: pads => [playerPad(connectedPads(pads))],
    filterPadBits: (bits, pad, system) => {
      if (!pad || (!muteGesture?.adjusted && !muteHeld(pad) && !suppressVolumeDirection)) return bits;
      const horizontal = systems[system].bits.left | systems[system].bits.right;
      return bits & ~horizontal;
    },
  });
  return player;
}

// Every load, including a region or SaveKey reload, refreshes the identity a
// state must match. A stale identity would let a state from another
// configuration be listed as compatible.
function applyLoadedIdentity(loaded) {
  clearRewind();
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
  offerSaveStates(true);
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
    saves: Boolean(latest.saveDevice || latest.saveFormat || saveReady(latest)),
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
  const identity = stateIdentity;
  snapshotSupport = null;
  if (!player) return;
  let unsupported = false;
  try {
    const captured = await player.captureState();
    if (stateIdentity !== identity) return;
    snapshotSupport = captured?.ok === true;
    unsupported = captured?.code === "unsupported";
  } catch {
    if (stateIdentity !== identity) return;
    snapshotSupport = false;
  }
  clearRewind(snapshotSupport && identity);
  offerSaveStates(!unsupported);
  find(".quick-actions").classList.toggle("no-states", !snapshotSupport || !stateIdentity || !stateStore);
  hostEvent("capabilities", { capabilities: hostCapabilities() });
}

async function hostSaveState() {
  if (!player || !stateStore || !stateIdentity || !stateRules) {
    return { ok: false, code: "unavailable" };
  }
  const preview = capturePreview();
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
    if (preview) record.preview = preview;
    await stateStore.write(record);
    await loadStateItems();
    hostEvent("state-saved", { slot: record.slot, fingerprint: stateFingerprint() });
    return { ok: true, slot: record.slot, capturedAt: record.capturedAt, fingerprint: stateFingerprint() };
  } catch (error) {
    return { ok: false, code: error?.code === "limit" ? "limit" : "failed" };
  }
}

async function newestCompatibleState() {
  if (!player || !stateStore || !stateRules || !stateIdentity) return;
  if (!await loadStateItems()) return;
  for (const record of stateItems) {
    const verdict = await stateRules.validateStateRecord(record, stateIdentity).catch(() => ({ ok: false }));
    if (verdict.ok) return record;
  }
}

async function hostRestoreNewest(record = null) {
  record ??= await newestCompatibleState();
  if (!record) return { ok: false, code: "unavailable" };
  const restored = await stateRules.restoreAcrossBuilds(player, record.bytes).catch(() => ({ ok: false }));
  if (!restored?.ok) return { ok: false, code: "refused" };
  clearRewind(snapshotSupport === true);
  hostEvent("state-restored", { slot: record.slot, fingerprint: stateFingerprint() });
  return { ok: true, slot: record.slot };
}

function resetGame() {
  if (!player || !isLoaded()) return;
  closeMenu({ resume: true });
  if (systemName !== "a78") void reloadWith(() => player.reset(), canvas);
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
  const carry = attractCarry?.file === file ? attractCarry : null;
  if (!carry) attractClose();
  launchArt = carry?.art ?? null;
  if (quitting || launchState.open) return attractClose();
  if (parked) {
    quitting = true;
    let result;
    try {
      result = snapshotSupport === false ? "unsupported" : await saveQuitState();
      if (result !== "failed" && !await player.drainSave()) result = "failed";
    } catch {
      result = "failed";
    } finally {
      quitting = false;
    }
    if (result === "failed" || (result === "unsupported" && snapshotSupport === true)) {
      parked = false;
      show(latest);
      openMenu();
      showSaveWarning(t("Couldn’t save your place. The game is still paused. Try again."));
      return attractClose();
    }
    parked = false;
  }
  if (window.history.state) {
    launchOrigin = window.history.state;
    window.history.replaceState(null, "");
    window.dispatchEvent(new PopStateEvent("popstate"));
  }
  fileName = file.name ?? "";
  retryGame = { file, options };
  showStateNote("");
  pendingRecord = true;
  clearRewind();
  stateIdentity = null;
  const recovering = recovery;
  recovery = null;
  loadedSize = typeof file?.size === "number"
    ? file.size
    : (typeof file?.byteLength === "number" ? file.byteLength : null);
  try {
    ensurePlayer();
    player.setVolume?.(volumeLevel.valueAsNumber / 100);
    player.setMuted(startMuted.getAttribute("aria-checked") === "true" || volumeLevel.valueAsNumber === 0);
    const sharp = find("#start-sharp").getAttribute("aria-checked");
    buttons.sharp.setAttribute("aria-pressed", sharp);
    player.setSharpPixels(sharp === "true");
    const loaded = await player.load(file, { ...options, startPaused: true });
    if (!loaded) return attractClose();
    if (carry) void window.lfPreviewPlayed?.(carry.id);
    applyLoadedIdentity(loaded);
    const fallbackKey = systemName + ":" + fileName.split(/[\/]/).pop().replace(/\.[^.]+$/, "");
    if (loaded?.contentSha256 && gamePreferences(fallbackKey).favorite === true) {
      saveGamePreferences(loaded.contentSha256, { favorite: true });
      saveGamePreferences(fallbackKey, { favorite: false });
    }
    const prefs = { ...gamePreferences(fileName.replace(/\.[^.]+$/, "")), ...gamePreferences(loaded?.contentSha256) };
    if (prefs.muted === true) player.setMuted(true);
    if (typeof prefs.sharp === "boolean") {
      buttons.sharp.setAttribute("aria-pressed", String(prefs.sharp));
      player.setSharpPixels(prefs.sharp);
    }
    const identity = stateIdentity;
    let chose = false;
    if (recovering) {
      if (recovering.point) {
        await player.restoreState(recovering.point.bytes, { frame: recovering.point.frame }).catch(() => null);
        if (identity !== stateIdentity || !player) return;
      }
      showStateNote(t(recovering.point
        ? "The game crashed and was restarted a few seconds back."
        : "The game crashed and was restarted."), true);
    } else if (prefs.restore !== false && stateStore && stateRules && identity) {
      const available = await loadStateItems();
      if (identity !== stateIdentity || !player) return;
      const records = [];
      let warning = available ? "" : t("Couldn’t read save states.");
      for (const record of available ? stateItems : []) {
        const verdict = await stateRules.validateStateRecord(record, identity).catch(() => ({ ok: false }));
        if (verdict.ok) records.push(record);
        else if (!records.length) warning = t("The latest state could not be loaded.");
      }
      while (records.length || warning) {
        if (identity !== stateIdentity || !player) return;
        chose = true;
        attractClose();
        const choice = await chooseLaunch(records, warning);
        if (identity !== stateIdentity || !player) return;
        if (!choice) return returnToLauncher();
        if (choice === "fresh") break;
        const index = choice === "resume" ? 0 : Number(choice);
        const restored = await hostRestoreNewest(records[index]);
        if (identity !== stateIdentity || !player) return;
        if (restored.ok) break;
        records.splice(index, 1);
        warning = t("This state could not be restored.");
      }
    }
    // Carry on from the preview, unless the player was asked how to start.
    // A cartridge that keeps its own save is left out: the preview's save memory
    // is blank, and carrying it over would replace the player's.
    if (!chose && carry && loaded.persistentMedia === false && carry.loaded.contentSha256 === loaded.contentSha256) {
      const captured = await carry.source.captureState({ withFrame: true }).catch(() => null);
      if (identity !== stateIdentity || !player) return;
      if (captured?.ok) await player.restoreState(captured.bytes, { frame: captured.frame }).catch(() => null);
      if (identity !== stateIdentity || !player) return;
    }
    if (carry) attractClose();
    // A game that was paused, or left in the background, comes back paused.
    const stayPaused = recovering && (recovering.paused || !document.hasFocus());
    if (latest.state === "paused" && !stayPaused) player.resume();
    if (pendingRecord && latest.state === "playing") {
      pendingRecord = false;
      recordRecent();
    }
    launchPosition = null;
    launchOrigin = null;
    startClip();
    sessionElapsed = 0;
    sessionStartedAt = latest.state === "playing" ? performance.now() : 0;
    renderHistory();
    canvas.focus();
    hostEvent("session-start", { identity: hostIdentity(), system: loaded?.system ?? null });
    void probeSnapshotSupport();
  } catch {
    pendingRecord = false;
    attractClose();
    // onState already shows the reason.
  }
}

// The picker and launcher share the same load path.
async function openChosenFile(file) {
  if (!file) return;
  if (quitting || quitScreen.open) return attractClose();
  if (attractCarry?.file !== file) attractClose();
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

function toggleDifficulty(button, side) {
  button.addEventListener("click", () => {
    const a = button.getAttribute("aria-pressed") !== "true";
    button.setAttribute("aria-pressed", String(a));
    button.querySelector("span").textContent = a ? "A" : "B";
    player.setDifficulty(side, a);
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
    if (loaded) {
      applyLoadedIdentity(loaded);
      void probeSnapshotSupport();
    }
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
  window.addEventListener("lf:recent-metadata", event => receiveMetadata(event.detail));
  launcher.addEventListener("pointermove", event => {
    hoveredGame = event.target.closest("[data-game-system]");
  });
  launcher.addEventListener("pointerleave", () => { hoveredGame = null; });
  launcher.addEventListener("contextmenu", event => {
    const target = event.target.closest("[data-game-system]");
    if (!target) return;
    event.preventDefault();
    openGameOptions(target);
  });
  menuOptions.addEventListener("click", () => openGameOptions(menuOptions));
  gameBack.addEventListener("click", () => { if (!attractCarry) gameOptions.close(); });
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) cycleHighlights(null);
    else if (gameOptions.open && !gameLayout.hidden) renderGalleryMedia();
    else if (document.activeElement?.matches(".recents-item[data-game-system]")) cycleHighlights(document.activeElement);
  });
  gameOptions.addEventListener("close", () => {
    if (stateNote.parentElement === gameOptions) document.body.append(stateNote);
    attractStop();
    stopPreviewVideo();
    galleryMedia = [];
    if (!gameDetail.hidden) closeGameDetail();
    if (gameOptions.hasAttribute("data-spotlight")) {
      gameOptions.removeAttribute("data-spotlight");
      for (const button of spotlightButtons) button.hidden = true;
      find("#spotlight-head").hidden = true;
      gameBack.querySelector("span").textContent = t("Done");
      spotlight.host.replaceChildren();
      if (document.body.dataset.mode === "launcher") {
        (spotlight.returnTo?.checkVisibility?.() ? spotlight.returnTo : discoverButton).focus();
      }
      return;
    }
    if (optionTarget === menuOptions) {
      if (menuOpen && menuView === "tiles") (optionsReturnFocus ?? menuResume).focus();
      optionsReturnFocus = null;
      return;
    }
    if (optionsPosition && document.body.dataset.mode === "launcher") {
      restorePosition(optionsPosition);
    } else if (optionTarget?.isConnected && document.body.dataset.mode === "launcher") {
      optionTarget.focus();
    }
    optionsPosition = null;
  });
  detailBack.addEventListener("click", closeGameDetail);
  gameOptions.addEventListener("cancel", event => {
    if (attractCarry) event.preventDefault();
    else if (attractStage.hasAttribute("data-full")) {
      event.preventDefault();
      attractFull(false);
    } else if (!gameDetail.hidden) {
      event.preventDefault();
      closeGameDetail();
    }
  });
  gameSettings.addEventListener("click", event => {
    const button = event.target.closest("[data-pref]");
    if (!button) return;
    const key = optionTarget.dataset.digest ?? optionTarget.dataset.gameName;
    const value = button.getAttribute("aria-checked") !== "true";
    button.setAttribute("aria-checked", String(value));
    saveGamePreferences(key, { [button.dataset.pref]: value });
  });
  for (const step of gallerySteps) step.addEventListener("click", () => {
    moveGallery(Number(step.dataset.step));
    gameArt.focus({ preventScroll: true });
  });
  gameArt.addEventListener("click", () => {
    const zoom = gameArt.getAttribute("aria-pressed") !== "true";
    gameArt.setAttribute("aria-pressed", String(zoom));
    renderGalleryMedia();
    gameArt.focus();
  });
  gameOptions.addEventListener("click", event => {
    const action = event.target.closest(".game-actions button");
    if (!action || !optionTarget?.isConnected) return;
    if (action === gameClose) {
      gameOptions.close();
      return confirmQuit(true);
    }
    if (spotlightButtons.includes(action)) {
      return showSpotlight(spotlight.index + (action === spotlightButtons[0] ? 1 : -1));
    }
    if (action === gameFavorite) return toggleFavorite(favoriteKey(optionTarget));
    if (action === syncMetadata) {
      if (action.getAttribute("aria-disabled") === "true") return;
      const id = optionTarget.dataset.recentId;
      metadataJobs.add(id);
      updateMetadataAction(recentsItems.find(entry => entry.id === id));
      void window.lfSyncMetadata(id).catch(() => false).then(() => {
        metadataJobs.delete(id);
        failedMetadata.add(id);
        if (gameOptions.open && optionTarget.dataset.recentId === id) {
          updateMetadataAction(recentsItems.find(entry => entry.id === id));
        }
      });
      return;
    }
    if (optionTarget === menuOptions) {
      gameOptions.close();
      if (action.dataset.view) showMenuView(action.dataset.view);
      else closeMenu({ resume: true });
      return;
    }
    if (action.dataset.view && !optionTarget.hasAttribute("data-active-game")) {
      showGameDetail(action.dataset.view);
      return;
    }
    if (!action.dataset.view && attractLoaded) return attractPlay();
    gameOptions.close();
    if (!action.dataset.view) return optionTarget.click();
    if (!parked || !optionTarget.hasAttribute("data-active-game")) return;
    parked = false;
    show(latest);
    openMenu();
    menuPaused = true;
    showMenuView(action.dataset.view);
  });
  gameOptions.addEventListener("keydown", event => {
    if (event.key === "Escape" && !gameDetail.hidden) {
      event.preventDefault();
      closeGameDetail();
    } else if (event.key === "Escape" && gameArt.getAttribute("aria-pressed") === "true") {
      event.preventDefault();
      gameArt.click();
    } else if (event.key.startsWith("Arrow")) {
      event.preventDefault();
      navigateGameOptions(event.key.slice(5).toLowerCase());
    } else if (event.key === "PageUp" || event.key === "PageDown") {
      event.preventDefault();
      navigateGameOptions(event.key === "PageUp" ? "pageUp" : "pageDown");
    }
  });
  find(".home-status").addEventListener("focusin", () => describeRecent(null));
  const leavePreview = event => {
    if (!cyclingCard?.contains(event.relatedTarget)) cycleHighlights(null);
  };
  recentDetails.addEventListener("pointerleave", leavePreview);
  recentDetails.addEventListener("focusout", leavePreview);
  recentsList.addEventListener("scroll", positionPreview, { passive: true });
  window.addEventListener("resize", positionPreview);
  moreGames.addEventListener("focusin", () => describeRecent(null));
  moreGames.addEventListener("pointerenter", () => describeRecent(null));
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
      showSaveError(t`That save file is ${file.size} bytes; it is not the right size for this game.`);
      return;
    }
    let bytes;
    try {
      bytes = new Uint8Array(await file.arrayBuffer());
    } catch {
      showSaveError(t("That save file could not be read."));
      return;
    }
    const check = player.inspectImport(bytes);
    if (!check.ok) {
      showSaveError(
        t`That save file is ${bytes.length} bytes; it is not the right size for this game.`);
      return;
    }
    if (check.unchanged) {
      showSaveError(t("That is already your saved game."));
      return;
    }
    askImport(bytes);
  });
  // The rail opens the file picker; Back restores the launcher view.
  buttons.open.addEventListener("click", () => input.click());
  refusalRetry.addEventListener("click", () => {
    if (!retryGame) return;
    const { file, options } = retryGame;
    returnToLauncher();
    void startLoad(file, options);
  });
  refusalHome.addEventListener("click", returnToLauncher);
  find("#refusal-copy").addEventListener("click", async () => {
    const text = refusalReport;
    let copied = false;
    try {
      if (window.lfCopyError) copied = await window.lfCopyError(text);
      else {
        await navigator.clipboard.writeText(text);
        copied = true;
      }
    } catch { /* Manual selection remains available. */ }
    if (!refusal.hidden && text === refusalReport) {
      showStateNote(t(copied ? "Copied" : "Select the message to copy it."), !copied);
    }
  });
  refusal.addEventListener("keydown", event => {
    if (!["ArrowLeft", "ArrowRight", "ArrowUp", "ArrowDown"].includes(event.key)) return;
    event.preventDefault();
    moveRefusalFocus(["ArrowLeft", "ArrowUp"].includes(event.key) ? -1 : 1);
  });
  // Every control but Sharp pixels and the prompt openers hands the keys back
  // to the game. A prompt keeps focus on its own first action.
  const control = (button, act, { focus = true } = {}) => button.addEventListener("click", () => {
    act();
    if (focus) canvas.focus();
  });
  control(buttons.pause, () => {
    if (menuOpen || rewinding || quitting) return;
    if (latest.state === "playing") player.pause();
    else if (latest.state === "paused") player.resume();
  });
  find("#quick-menu").addEventListener("click", openMenu);
  for (const button of [rewindButton, forwardButton]) {
    button.title = button.getAttribute("aria-label");
    button.addEventListener("pointerdown", event => {
      if (event.button !== 0 || !event.isPrimary || !beginTransport(button)) return;
      event.preventDefault();
      transport.pointerId = event.pointerId;
      button.setPointerCapture(event.pointerId);
    });
    button.addEventListener("pointerup", event => {
      if (transport?.pointerId === event.pointerId) endTransport(true);
    });
    for (const type of ["pointercancel", "lostpointercapture"]) {
      button.addEventListener(type, event => {
        if (transport?.pointerId === event.pointerId) endTransport(false);
      });
    }
    button.addEventListener("keydown", event => {
      if (!["Enter", " "].includes(event.key)) return;
      event.preventDefault();
      if (!event.repeat && beginTransport(button)) transport.key = event.key;
    });
    button.addEventListener("keyup", event => {
      if (transport?.key === event.key) {
        event.preventDefault();
        endTransport(true);
      }
    });
    button.addEventListener("blur", () => { if (transport?.button === button) endTransport(false); });
  }
  window.addEventListener("blur", () => endTransport(false));
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) endTransport(false);
  });
  control(buttons.mute, () => setGameMuted(!latest.muted));
  control(buttons.sound, () => player.resume());
  control(buttons.fullscreen, () => toggleFullscreen(screenBox));
  control(exportButton, exportSave, { focus: false });
  control(importButton, () => importFile.click(), { focus: false });
  control(deleteButton, askDelete, { focus: false });
  holdSwitch(buttons.select, "select");
  toggleDifficulty(buttons.leftDifficulty, "left");
  toggleDifficulty(buttons.rightDifficulty, "right");
  buttons.cropNes.addEventListener("click", () => {
    const crop = buttons.cropNes.getAttribute("aria-checked") !== "true";
    buttons.cropNes.setAttribute("aria-checked", String(crop));
    player.setNesCrop(crop);
  });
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
        t("Turn off SaveKey? This game's saved progress stays stored but will not load until you turn SaveKey back on."),
        t("Turn off"),
        () => reloadWith(() => player.setSaveKey(false), saveKey),
        { confirmFocus: saveKey, cancelFocus: saveKey, confirmClass: "button", onCancel: () => { saveKey.checked = true; } },
      );
      return;
    }
    void reloadWith(() => player.setSaveKey(on), saveKey);
  });
  saveOptionsButton.addEventListener("click", () => showMenuView("saves"));
  find("#saves-back").addEventListener("click", backToTiles);
  // Home parks the session. Only Quit destroys it.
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
  const actionCaption = find("#menu-action-name");
  const toolCaption = find("#menu-tool-name");
  const actionStrip = menuViews.tiles.querySelector(".menu-tiles");
  const pauseTools = find(".pause-tools");
  const actions = [...actionStrip.querySelectorAll("button"), menuFullscreen, menuScreenshot, saveOptionsButton, menuMute, volumeButton, menuFavorite];
  function positionCaption() {
    const active = actions.find(button => button.hasAttribute("data-highlighted"));
    if (!active) return;
    const bounds = active.getBoundingClientRect();
    if (active === menuFavorite) return;
    const caption = pauseTools.contains(active) ? toolCaption : actionCaption;
    const container = caption.parentElement;
    const center = bounds.left + bounds.width / 2 - container.getBoundingClientRect().left;
    const width = caption.offsetWidth;
    caption.style.left = Math.max(0, Math.min(center - width / 2, container.clientWidth - width)) + "px";
  }
  function highlightAction(button) {
    const active = button === volumeLevel ? volumeButton : actions.includes(button) ? button : null;
    actions.find(item => item.hasAttribute("data-highlighted"))?.removeAttribute("data-highlighted");
    active?.setAttribute("data-highlighted", "");
    const label = active?.textContent.trim() ?? "";
    const utility = pauseTools.contains(active);
    actionCaption.textContent = actionStrip.contains(active) ? label : "";
    toolCaption.textContent = utility ? label : "";
    positionCaption();
  }
  for (const button of actions) {
    const icon = button.querySelector("svg");
    if (icon && actionStrip.contains(button)) {
      const label = document.createElement("span");
      label.className = "sr-only";
      label.textContent = button.textContent.trim();
      button.replaceChildren(icon, label);
    }
    button.addEventListener("focus", () => highlightAction(button));
    button.addEventListener("pointerenter", () => highlightAction(button));
  }
  for (const button of [pauseBack, menuOptions]) {
    button.addEventListener("pointerenter", () => highlightAction(null));
    button.addEventListener("pointerleave", () => highlightAction(document.activeElement));
  }
  for (const group of [actionStrip, pauseTools, menuFavorite]) {
    group.addEventListener("pointerleave", () => highlightAction(document.activeElement));
    group.addEventListener("focusout", event => highlightAction(event.relatedTarget));
  }
  window.addEventListener("resize", positionCaption);
  const menuReset = find("#menu-reset");
  menuReset.addEventListener("click", () => {
    resetScreen.showModal();
    resetScreen.querySelector('[data-action="cancel"]').focus();
  });
  resetScreen.querySelector('[data-action="cancel"]').addEventListener("click", () => resetScreen.close());
  resetScreen.querySelector('[data-action="confirm"]').addEventListener("click", () => {
    resetScreen.close();
    resetGame();
  });
  resetScreen.addEventListener("close", () => { if (menuOpen) menuReset.focus(); });
  pauseBack.addEventListener("click", () => closeMenu({ resume: true }));
  menuScreenshot.addEventListener("click", () => void saveGameScreenshot());
  menuFullscreen.addEventListener("click", () => toggleFullscreen(document.documentElement));
  homeFullscreen.hidden = !window.lfControllerReady && !document.fullscreenEnabled;
  homeFullscreen.addEventListener("click", () => toggleFullscreen(document.documentElement));
  updateFullscreen();
  menuFavorite.addEventListener("click", () => toggleFavorite(currentFavoriteKey()));
  menuMute.addEventListener("click", () => setGameMuted(!latest.muted));
  let quickResume = false;
  function syncQuickVolume() {
    quickVolume.value = latest.muted ? "0" : volumeLevel.value;
    quickVolume.nextElementSibling.textContent = latest.muted ? t("Muted") : quickVolume.value + "%";
  }
  function openQuickPanel() {
    muteGesture = null;
    suppressVolumeDirection = false;
    volumeMotion = null;
    quickResume = !menuOpen && latest.state === "playing";
    if (quickResume) player.pause();
    syncQuickVolume();
    updateFullscreen();
    quickPanel.showModal();
    quickVolume.focus();
  }
  quickPanel.addEventListener("close", () => {
    if (quickResume && isLoaded() && !menuOpen) {
      player.resume();
      canvas.focus();
      setChrome(false);
    }
    quickResume = false;
  });
  find("#quick-back").addEventListener("click", () => quickPanel.close());
  quickFullscreen.addEventListener("click", () => menuFullscreen.click());
  quickVolume.addEventListener("input", () => {
    volumeLevel.value = quickVolume.value;
    volumeLevel.dispatchEvent(new Event("input"));
  });
  quickBrightness.addEventListener("input", () => {
    canvas.style.filter = "brightness(" + quickBrightness.value + "%)";
    quickBrightness.nextElementSibling.textContent = quickBrightness.value + "%";
  });
  volumeButton.addEventListener("click", () => setVolumePanel(volumePanel.hidden));
  volumeLevel.addEventListener("input", () => {
    const level = volumeLevel.valueAsNumber;
    quickVolume.value = String(level);
    quickVolume.nextElementSibling.textContent = level + "%";
    volumeButton.style.setProperty("--level", level + "%");
    volumePanel.querySelector("output").textContent = level + "%";
    player.setVolume?.(level / 100);
    setGameMuted(level === 0);
  });
  volumeLevel.addEventListener("keydown", event => {
    if (event.key !== "Enter" && event.key !== "Escape") return;
    event.stopPropagation();
    setVolumePanel(false);
  });
  menuLauncher.addEventListener("click", parkGame);
  const homeQuit = find("#home-quit");
  homeQuit.hidden = typeof window.lfQuitPlayer !== "function";
  homeQuit.addEventListener("click", () => confirmQuit());
  quitAction.addEventListener("click", quitPlayer);
  cancelQuit.addEventListener("click", () => quitScreen.close());
  quitScreen.addEventListener("cancel", event => {
    if (quitting) event.preventDefault();
  });
  quitScreen.addEventListener("close", () => {
    if (!quitScreen.hasAttribute("data-close-game")) homeQuit.focus();
    else if (parked) recentsList.querySelector("[data-active-game]")?.focus();
  });
  const clearDialog = find("#clear-clips-dialog");
  const decisions = [quitScreen, resetScreen, clearDialog, deleteCaptureDialog];
  find("#dismiss-save-warning").addEventListener("click", () => {
    showSaveWarning("");
    if (menuOpen) menuResume.focus();
    else if (isLoaded()) canvas.focus();
  });
  find("#launch-back").addEventListener("click", () => launchState.close());
  find("#launch-fresh").addEventListener("click", () => launchState.close("fresh"));
  find("#launch-resume").addEventListener("click", () => launchState.close("resume"));
  function navigateLaunch(action) {
    const choices = [...launchState.querySelectorAll("button:not([hidden])")];
    if (action === "confirm") return document.activeElement.click();
    if (!["left", "right", "up", "down"].includes(action)) return;
    const index = choices.indexOf(document.activeElement);
    const delta = action === "left" || action === "up" ? -1 : 1;
    choices[(index + delta + choices.length) % choices.length].focus();
  }
  launchState.addEventListener("keydown", event => {
    if (!event.key.startsWith("Arrow")) return;
    event.preventDefault();
    navigateLaunch(event.key.slice(5).toLowerCase());
  });
  for (const dialog of decisions) {
    dialog.addEventListener("keydown", event => {
      if (event.key.startsWith("Arrow")) {
        event.preventDefault();
        navigateDecision(dialog, event.key.slice(5).toLowerCase());
      }
    });
  }
  find("#quick-home").addEventListener("click", parkGame);
  function showKeyboardShortcuts() {
    if (isLoaded()) {
      openMenu();
      showMenuView("controls");
      keyboardTab.setAttribute("aria-expanded", "true");
      if (keyboardTab.offsetWidth) keyboardTab.focus();
      else menuControlsBack.focus();
    } else window.dispatchEvent(new CustomEvent("lf:shortcuts"));
  }
  find("#quick-shortcuts").addEventListener("click", showKeyboardShortcuts);
  find("#quick-save").addEventListener("click", () => void saveStateNow());
  find("#quick-restore").addEventListener("click", () => {
    openMenu();
    menuRestoreState.click();
  });
  menuSaveState.addEventListener("click", () => {
    void saveStateNow();
    menuSaveState.focus();
  });
  menuRestoreState.addEventListener("click", () => {
    if (menuRestoreState.getAttribute("aria-disabled") === "true") {
      showSaveWarning(t("This emulator core doesn't support save states."));
      return;
    }
    showMenuView("states");
    void loadStateItems().then(() => {
      if (menuOpen && menuView === "states") (stateList.querySelector(".state-restore") ?? stateCapture).focus();
    });
  });
  stateReplace.addEventListener("click", () => {
    choosingReplacement = !choosingReplacement;
    renderStateList();
    if (choosingReplacement) stateList.querySelector(".state-restore:not([aria-disabled])")?.focus();
    else stateReplace.focus();
  });
  find("#states-back").addEventListener("click", backToTiles);
  find("#states-capture").addEventListener("click", async () => {
    await saveStateNow();
    if (menuView === "states") stateList.querySelector(".state-restore")?.focus();
  });
  find("#states-game-save").addEventListener("click", () => showMenuView("saves"));
  // Clicking outside a drill-in goes back one level; outside the row closes.
  menu.querySelector("[data-menu-dismiss]").addEventListener("click", () => {
    if (menuView !== "tiles") backToTiles();
    else closeMenu({ resume: true });
  });
  menuSettingsTile.addEventListener("click", () => showMenuView("settings"));
  menuControlsTile.addEventListener("click", () => showMenuView("controls"));
  menuSettingsBack.addEventListener("click", backToTiles);
  menuControlsBack.addEventListener("click", backToTiles);
  window.addEventListener("keydown", event => {
    if (event.defaultPrevented || event.ctrlKey || event.altKey || event.metaKey || event.repeat ||
        document.querySelector("dialog[open]") || !pending.hidden) return;
    if (event.key === "?" && isLoaded()) {
      event.preventDefault();
      showKeyboardShortcuts();
    }
  });
  // P is a page-level Pause: a host toggle for NES, a console pulse for 7800.
  window.addEventListener("keydown", event => {
    if (event.repeat || event.ctrlKey || event.altKey || event.metaKey) return;
    if (event.key.toLowerCase() !== "p") return;
    if (menuOpen || parked || quitting || rewinding || document.querySelector("dialog[open]")) return;
    const active = document.activeElement;
    if (active && (active.tagName === "SELECT" || active.tagName === "INPUT" ||
        active.tagName === "TEXTAREA" || active.isContentEditable)) return;
    if (!player || latest.state === "idle" || latest.state === "error" ||
        latest.state === "loading") return;
    if (systemName !== "a78") {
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
    if (!isLoaded() || !player || launchState.open) return;
    const active = document.activeElement;
    if (active && (active.tagName === "SELECT" || active.tagName === "INPUT" ||
        active.tagName === "TEXTAREA" || active.isContentEditable)) return;
    event.preventDefault();
    setGameMuted(!latest.muted);
  });
  // Escape cancels an open prompt, closes an open menu, or opens the menu from
  // a running game. Bound on the window because focus can be anywhere.
  window.addEventListener("keydown", event => {
    if (launchState.open || quickPanel.open || find("#clear-clips-dialog").open || gameOptions.open || quitScreen.open || resetScreen.open || !find("#shortcuts").hidden || find("#folder-picker").open) return;
    const focused = document.activeElement;
    if (document.body.dataset.mode === "launcher" && !event.ctrlKey && !event.metaKey && !event.altKey &&
        !event.repeat && focused?.matches("[data-game-system]")) {
      if (event.key === "+" || event.key === "ContextMenu" || (event.shiftKey && event.key === "F10")) {
        event.preventDefault();
        return openGameOptions(focused);
      }
      if (event.key.toLowerCase() === "f") {
        event.preventDefault();
        return toggleFavorite(favoriteKey(focused));
      }
    }
    if (event.key.toLowerCase() === "x" && !event.repeat && !event.metaKey && !event.altKey &&
        !event.ctrlKey && parked && document.activeElement?.hasAttribute("data-active-game")) {
      event.preventDefault();
      return confirmQuit(true);
    }
    if (event.key === "+" && menuOpen && menuView === "tiles" && pending.hidden && !event.repeat) {
      event.preventDefault();
      return openGameOptions(menuOptions);
    }
    if (event.key !== "Escape" || quitting || !controllerTest.hidden || !launcherSettings.hidden) return;
    if (!saveWarning.hidden) {
      event.preventDefault();
      showSaveWarning("");
      return;
    }
    // Fullscreen owns Escape: the browser is already leaving it, and opening the
    // menu here would drop a sheet over the game the player just left. P is the
    // menu key while the picture fills the screen.
    if (document.fullscreenElement) return;
    if (!refusal.hidden) {
      event.preventDefault();
      return returnToLauncher();
    }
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
    if (parked && libraryHead.hidden) return resumeGame();
    if (isLoaded()) {
      event.preventDefault();
      openMenu();
    }
  });
  // The menu traps Tab inside the sheet while it is open.
  menuSheet.addEventListener("keydown", event => {
    if (event.key.startsWith("Arrow") && !event.target.matches("input, select, textarea") &&
        (menuView === "tiles" || menuView === "settings" || menuView === "controls" || menuView === "states")) {
      event.preventDefault();
      navigateMenu(event.key.slice(5).toLowerCase());
      return;
    }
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
  // A desktop host can supply a standard-layout pad when the browser does
  // not expose the device. Prefer the browser's own input when available.
  let gripTimer;
  window.addEventListener("lf:controller", event => {
    const sample = event.detail ?? null;
    // A cable transition can produce a single spurious GR edge. Confirm
    // the edge before starting a gesture. Keep other inputs immediate.
    if (sample?.transport === "bluetooth" && sample.buttons[19]?.pressed &&
        !nativePad?.buttons[19]?.pressed) {
      const buttons = sample.buttons.slice();
      buttons[19] = { pressed: false, value: 0 };
      nativePad = { ...sample, buttons };
      if (!gripTimer) {
        gripTimer = setTimeout(() => {
          gripTimer = null;
          nativePad.buttons[19] = { pressed: true, value: 1 };
          syncController();
        }, 24);
      }
    } else {
      clearTimeout(gripTimer);
      gripTimer = null;
      nativePad = sample;
    }
    syncController();
  });

  const held = new Set();
  let adjustingVolume = false;
  let volumePanelDeadline = 0;
  let nextMove = 0;
  function navigateMenu(action) {
    if (!volumePanel.hidden) {
      if (held.has("confirm") && ["left", "right"].includes(action)) adjustingVolume = true;
      if (adjustingVolume) volumePanelDeadline = performance.now() + VOLUME_SETTLE_MS;
      if (action === "back" || action === "confirm") setVolumePanel(false);
      if (action === "left" || action === "right") {
        if (action === "left") volumeLevel.stepDown();
        else volumeLevel.stepUp();
        volumeLevel.dispatchEvent(new Event("input"));
      }
      return;
    }
    if (menuView === "tiles" && pending.hidden) {
      if (document.activeElement === volumeButton && held.has("confirm") && ["left", "right"].includes(action)) {
        setVolumePanel(true);
        return navigateMenu(action);
      }
      const tools = [menuFullscreen, menuScreenshot, saveOptionsButton, menuMute, volumeButton, pauseBack, menuFavorite, menuOptions].filter(button => !button.hidden);
      const index = tools.indexOf(document.activeElement);
      if (index >= 0) {
        if (action === "confirm") tools[index].click();
        else if (action === "back") pauseBack.click();
        else if (action === "down") {
          if (document.activeElement === menuFavorite) menuFullscreen.focus();
          else if (document.activeElement === menuOptions) pauseBack.focus();
          else menuResume.focus();
        } else if (action === "up") {
          (document.activeElement === pauseBack ? menuOptions : menuFavorite).focus();
        }
        else if (action === "left" || action === "right") {
          tools[(index + (action === "left" ? -1 : 1) + tools.length) % tools.length].focus();
        }
        return;
      }
      if (["up", "down", "left", "right"].includes(action)) {
        const buttons = [...actionStrip.querySelectorAll("button:not([hidden])")];
        const position = buttons.indexOf(document.activeElement);
        if (action === "left" || action === "right") {
          const delta = action === "left" ? -1 : 1;
          buttons[(position + delta + buttons.length) % buttons.length].focus();
        } else if (action === "up") {
          (position < buttons.length / 2 ? menuFullscreen : menuOptions).focus();
        }
        return;
      }
    }
    const prompt = !pending.hidden;
    const view = prompt ? pending : menuViews[menuView];
    const active = document.activeElement;
    if (action === "back") {
      if (prompt) pending.querySelector('[data-action="cancel"]')?.click();
      else if (menuView !== "tiles") backToTiles();
      else closeMenu({ resume: true });
      return;
    }
    const targets = [...view.querySelectorAll("button, select, input")].filter(
      el => !el.disabled && el.getAttribute("aria-disabled") !== "true" && el.offsetParent !== null,
    );
    if (!targets.length) return;
    if (!targets.includes(active)) {
      targets[0].focus();
      return;
    }
    if (action === "confirm") {
      if (active.tagName === "SELECT") {
        const options = [...active.options].filter(option => !option.disabled);
        active.value = options[(options.indexOf(active.selectedOptions[0]) + 1) % options.length].value;
        active.dispatchEvent(new Event("change", { bubbles: true }));
      } else {
        active.click();
        if (menuOpen && document.activeElement === canvas) active.focus();
      }
      return;
    }
    const horizontal = action === "left" || action === "right";
    const delta = action === "left" || action === "up" ? -1 : 1;
    const group = active.closest(".settings-row, .state-item, .menu-tiles");
    let choices = targets;
    if (menuView === "controls" && !prompt) {
      (action === "down" && keyboardTab.offsetWidth ? keyboardTab : menuControlsBack).focus();
      return;
    }
    if (menuView === "settings" && !prompt) {
      if (action === "right" && active.matches("button.setting-control")) {
        menuSettingsBack.focus();
        return;
      }
      if (horizontal && active === regionSelect) {
        const options = [...active.options].filter(option => !option.disabled);
        const selected = options.indexOf(active.selectedOptions[0]);
        const choice = options[selected + delta];
        if (choice) {
          active.value = choice.value;
          active.dispatchEvent(new Event("change", { bubbles: true }));
        }
        return;
      }
      if (horizontal && group) choices = targets.filter(el => group.contains(el));
    } else if (menuView === "states" && !prompt) {
      const cards = [...stateList.querySelectorAll(".state-item")];
      const card = active.closest(".state-item");
      if (!card) {
        if (action === "up") find("#states-back").focus();
        else if (action === "down" && active.id === "states-back") (stateCapture.hidden ? stateReplace : stateCapture).focus();
        else if (action === "down") cards[0]?.querySelector(".state-restore").focus();
        else if (horizontal) {
          const actions = targets.filter(el => !stateList.contains(el));
          actions[(actions.indexOf(active) + delta + actions.length) % actions.length]?.focus();
        }
        return;
      }
      const index = cards.indexOf(card);
      const columns = cards.filter(item => item.offsetTop === cards[0].offsetTop).length;
      if (horizontal) {
        const next = cards[(index + delta + cards.length) % cards.length];
        next.querySelector(".state-restore").focus();
      } else if (action === "up" && active.matches(".state-delete")) {
        card.querySelector(".state-restore").focus();
      } else if (action === "down" && active.matches(".state-restore") && !choosingReplacement && index + columns >= cards.length) {
        card.querySelector(".state-delete").focus();
      } else if (action === "up" && index < columns) {
        (stateCapture.hidden ? stateReplace : stateCapture).focus();
      } else {
        cards[index + delta * columns]?.querySelector(".state-restore").focus();
      }
      return;
    } else if (horizontal && group) choices = targets.filter(el => group.contains(el));
    const index = choices.indexOf(active);
    choices[Math.max(0, Math.min(choices.length - 1, index + delta))]?.focus();
  }

  const launcherSettings = find("#launcher-settings");
  const settingsButtons = [...launcherSettings.querySelectorAll('[role="switch"]')];
  const captureSwitch = find("#capture-clips");
  const soundSwitch = find("#preview-sound");
  try { previewSound = localStorage.getItem("lf:preview-sound") !== "false"; } catch { /* Session only. */ }
  soundSwitch.setAttribute("aria-checked", String(previewSound));
  soundSwitch.addEventListener("click", () => setPreviewSound(!previewSound));
  const clearClips = find("#clear-clips");
  const clearConfirm = find("#confirm-clear-clips");
  const clearCancel = find("#cancel-clear-clips");
  const clipsAvailable = Boolean(window.lfSavePreviewClip && window.lfClearPreviewClips);
  find("#preview-settings").hidden = false;
  captureSwitch.hidden = clearClips.hidden = !clipsAvailable;
  if (clipsAvailable) {
    try { captureEnabled = localStorage.getItem("lf:capture-clips") !== "false"; } catch { /* Session only. */ }
    captureSwitch.setAttribute("aria-checked", String(captureEnabled));
    captureSwitch.addEventListener("click", () => {
      captureEnabled = !captureEnabled;
      captureSwitch.setAttribute("aria-checked", String(captureEnabled));
      try { localStorage.setItem("lf:capture-clips", String(captureEnabled)); } catch { /* Session only. */ }
      if (!captureEnabled) {
        clipGeneration++;
        finishClip(false);
      } else startClip();
    });
    settingsButtons.push(clearClips);
    clearClips.addEventListener("click", () => {
      clearDialog.showModal();
      clearCancel.focus();
    });
    clearCancel.addEventListener("click", () => clearDialog.close());
    clearConfirm.addEventListener("click", async () => {
      clearDialog.close();
      clipGeneration++;
      finishClip(false);
      const cleared = await window.lfClearPreviewClips().catch(() => false);
      if (cleared) {
        for (const item of recentsItems) delete item.personal;
        renderRecents();
      }
      find("#clip-status").textContent = t(cleared ? "Personal clips cleared." : "Couldn’t clear clips.");
      clearClips.focus();
    });
  } else settingsButtons.splice(settingsButtons.indexOf(captureSwitch), 1);
  try { showFps = localStorage.getItem("lf:show-fps") === "true"; } catch { /* session only */ }
  for (const button of fpsSwitches) {
    button.setAttribute("aria-checked", String(showFps));
    button.addEventListener("click", () => {
      showFps = !showFps;
      for (const toggle of fpsSwitches) toggle.setAttribute("aria-checked", String(showFps));
      try { localStorage.setItem("lf:show-fps", String(showFps)); } catch { /* session only */ }
      updateFps();
    });
  }
  try { showPro = localStorage.getItem("lf:show-pro") === "true"; } catch { /* session only */ }
  for (const button of proSwitches) {
    button.setAttribute("aria-checked", String(showPro));
    button.addEventListener("click", () => {
      showPro = !showPro;
      for (const toggle of proSwitches) toggle.setAttribute("aria-checked", String(showPro));
      try { localStorage.setItem("lf:show-pro", String(showPro)); } catch { /* session only */ }
      updateFps();
    });
  }
  const settingsDone = find("#settings-done");
  const libraryDone = find("#library-done");
  const backKeys = [find("#quick-back"), find("#picker-cancel"), find("#binding-back"), settingsDone, libraryDone, gameBack, detailBack, pauseBack, menuControlsBack, menuSettingsBack, captureDone, find("#capture-back"),
    find("#refusal-home"), find("#states-back"), find("#saves-back"), find("#launch-back")]
    .map(button => button.querySelector("kbd"));
  const folders = find("#folders-view");
  const libraryHead = find("#library-head");
  const recentGames = find("#recent-games");
  const tools = find(".home-status");
  try {
    const audio = JSON.parse(localStorage.getItem(audioKey));
    if (Number.isInteger(audio?.level) && audio.level >= 0 && audio.level <= 100) {
      volumeLevel.value = String(audio.level);
      volumePanel.querySelector("output").textContent = audio.level + "%";
    }
    if (audio?.muted === true) startMuted.setAttribute("aria-checked", "true");
  } catch { /* Use the defaults. */ }
  startMuted.addEventListener("click", () => rememberAudio(startMuted.getAttribute("aria-checked") !== "true"));
  for (const button of settingsButtons) {
    if (button === startMuted) continue;
    if (button === soundSwitch || button === proSwitches[0] || button === fpsSwitches[0] || button === captureSwitch || button === clearClips) continue;
    button.addEventListener("click", () => {
      button.setAttribute("aria-checked", String(button.getAttribute("aria-checked") !== "true"));
    });
  }
  const themes = [...find("#appearance").querySelectorAll("[data-theme]")];
  const systemTheme = window.matchMedia("(prefers-color-scheme: dark)");
  let appearance = "system";
  try { appearance = localStorage.getItem("lf:appearance") ?? "system"; } catch { /* session only */ }
  if (!themes.some(button => button.dataset.theme === appearance)) appearance = "system";

  function applyAppearance() {
    document.documentElement.dataset.theme = appearance === "system"
      ? (systemTheme.matches ? "dark" : "light") : appearance;
    for (const button of themes) button.setAttribute("aria-pressed", String(button.dataset.theme === appearance));
  }
  for (const button of themes) {
    button.addEventListener("click", () => {
      appearance = button.dataset.theme;
      try { localStorage.setItem("lf:appearance", appearance); } catch { /* session only */ }
      applyAppearance();
    });
  }
  systemTheme.addEventListener("change", applyAppearance);
  applyAppearance();
  const clocks = [...find("#clock-format").querySelectorAll("[data-clock]")];
  let clockMode;
  try { clockMode = localStorage.getItem("lf:clock-format"); } catch { /* Session only. */ }
  if (!["12", "24"].includes(clockMode)) {
    clockMode = new Intl.DateTimeFormat(document.documentElement.lang, { hour: "numeric" }).resolvedOptions().hour12 ? "12" : "24";
  }
  function applyClock() {
    clockFormat = new Intl.DateTimeFormat(document.documentElement.lang, {
      hour: "numeric", minute: "2-digit", hourCycle: clockMode === "12" ? "h12" : "h23",
    });
    for (const button of clocks) button.setAttribute("aria-pressed", String(button.dataset.clock === clockMode));
    updateClock();
  }
  setInterval(updateClock, 15000);
  void watchDeviceBattery();
  for (const button of clocks) {
    button.addEventListener("click", () => {
      clockMode = button.dataset.clock;
      try { localStorage.setItem("lf:clock-format", clockMode); } catch { /* Session only. */ }
      applyClock();
    });
  }
  applyClock();
  const languages = [...find("#language").querySelectorAll("[data-language]")];
  let languageChoice = "system";
  try { languageChoice = localStorage.getItem("lf:language") || "system"; } catch { /* Session only. */ }
  if (!languages.some(button => button.dataset.language === languageChoice)) languageChoice = "system";
  // The desktop shell owns the system menu and native dialogs; tell it too.
  const announceLanguage = () =>
    window.dispatchEvent(new CustomEvent("lf:language", { detail: languageChoice }));
  function applyLanguage() {
    // Changing language reloads the page, which would discard an open game.
    const locked = isLoaded();
    find("#language-hint").hidden = !locked;
    for (const button of languages) {
      button.setAttribute("aria-pressed", String(button.dataset.language === languageChoice));
      button.setAttribute("aria-disabled", String(locked));
    }
  }
  for (const button of languages) {
    button.addEventListener("click", () => {
      if (isLoaded() || button.dataset.language === languageChoice) return;
      languageChoice = button.dataset.language;
      try {
        if (languageChoice === "system") localStorage.removeItem("lf:language");
        else localStorage.setItem("lf:language", languageChoice);
      } catch { return; }
      announceLanguage();
      window.location.reload();
    });
  }
  applyLanguage();
  announceLanguage();
  const selected = group => group.find(button => button.getAttribute("aria-pressed") === "true");
  function navigateSettings(action) {
    const active = document.activeElement;
    const group = [themes, clocks, languages].find(items => items.includes(active));
    const rows = [selected(themes), selected(clocks), selected(languages), ...settingsButtons, settingsDone];
    const index = rows.indexOf(group ? selected(group) : active);
    if (action === "back") return settingsDone.click();
    if (group && (action === "left" || action === "right")) {
      const next = group[group.indexOf(active) + (action === "left" ? -1 : 1)];
      (next ?? settingsDone).focus();
      return;
    }
    if (action === "confirm") return active.click();
    if (action === "right" || (action === "up" && index === 0)) settingsDone.focus();
    else if (action === "left" && active === settingsDone) rows[0].focus();
    else if (action === "up") rows[index - 1]?.focus();
    else if (action === "down") rows[active === settingsDone ? 0 : index + 1]?.focus();
  }
  launcherSettings.addEventListener("keydown", event => {
    if (event.key.startsWith("Arrow")) {
      event.preventDefault();
      navigateSettings(event.key.slice(5).toLowerCase());
    }
  });
  const controllerTest = find("#controller-test");
  const controllerDevices = find("#controller-devices");
  const identifyButton = find("#controller-identify");
  const feedback = find("#controller-feedback");
  const testDone = find("#controller-done");
  const holdKey = find("#controller-hold");
  const assignHint = find("#controller-assign");
  const status = find("#controller-test-status");
  let scanMessage = "";
  const switch2Controls = find("#switch2-controls");
  const bindingPicker = find("#binding-picker");
  const bindingActions = find("#binding-actions");
  const bindingBack = find("#binding-back");
  const bindingRows = [...switch2Controls.querySelectorAll("button")];
  let bindingRow;
  let bindingDevice;
  function showBindings(pad) {
    const switch2 = pad.id === "Nintendo Switch 2 Pro Controller";
    const profile = actionsFor(pad);
    for (const row of bindingRows) {
      const index = Number(row.dataset.shortcut);
      row.hidden = index === 17 ? !pad.buttons[17] : !switch2;
      const label = t(quickLabels[profile[index]]) + (profile[index] === "restore" ? " · " + t("Hold to rewind") : "");
      const name = index === 17 ? t("Capture") : row.querySelector("kbd").textContent;
      if (row.querySelector("span").textContent !== label || !row.hasAttribute("aria-label")) {
        row.querySelector("span").textContent = label;
        row.setAttribute("aria-label", name + " · " + label);
      }
    }
    switch2Controls.hidden = !switch2 && !pad.buttons[17];
    switch2Controls.querySelector('[data-shortcut="20"]').hidden = !switch2;
  }

  function openBinding(row) {
    const pad = currentPads.find(device => deviceKey(device) === selectedDevice);
    if (!pad || row.hidden) return;
    bindingRow = row;
    bindingDevice = deviceKey(pad);
    const profile = actionsFor(pad);
    const index = Number(row.dataset.shortcut);
    const name = index === 17 ? t("Capture") : row.querySelector("kbd").textContent;
    find("#binding-title").textContent = name + " · " + t("Quick action");
    bindingActions.replaceChildren();
    for (const [action, label] of Object.entries(quickLabels)) {
      const choice = document.createElement("button");
      choice.type = "button";
      choice.className = "button";
      choice.textContent = t(label);
      choice.setAttribute("aria-pressed", String(action === profile[index]));
      if (action === defaults[index]) {
        const hint = document.createElement("small");
        hint.textContent = t("Default");
        choice.append(hint);
      }
      choice.addEventListener("click", () => {
        profile[index] = action;
        try { localStorage.setItem(bindingKey(pad), JSON.stringify(profile)); }
        catch { /* Session only. */ }
        bindingPicker.close();
        syncController();
      });
      bindingActions.append(choice);
    }
    bindingPicker.showModal();
    bindingActions.querySelector('[aria-pressed="true"]').focus();
  }

  for (const row of bindingRows) row.addEventListener("click", () => openBinding(row));
  bindingBack.addEventListener("click", () => bindingPicker.close());
  bindingPicker.addEventListener("close", () => {
    if (!controllerTest.hidden) (bindingRow?.hidden || switch2Controls.hidden ? testDone : bindingRow)?.focus();
    bindingRow = null;
    bindingDevice = null;
  });

  function navigateBindings(action) {
    const active = document.activeElement;
    if (bindingPicker.open) {
      if (action === "back") return bindingPicker.close();
      if (action === "confirm") return active.click();
      if (action === "right") return bindingBack.focus();
      if (action === "left" || active === bindingBack) return bindingActions.querySelector('[aria-pressed="true"]').focus();
      const choices = [...bindingActions.children];
      const index = choices.indexOf(active);
      const next = index + (action === "up" ? -1 : 1);
      if (action === "up" || action === "down") choices[next]?.focus();
      return;
    }
    const rows = bindingRows.filter(row => !row.hidden && !switch2Controls.hidden);
    if (!rows.length) return;
    if (action === "confirm" && rows.includes(active)) return active.click();
    if (action === "right") return testDone.focus();
    const index = rows.indexOf(active);
    if (action === "down") rows[index + 1]?.focus();
    if (action === "up" && index >= 0) (rows[index - 1] ?? testDone).focus();
  }
  for (const target of [controllerTest, bindingPicker]) {
    target.addEventListener("keydown", event => {
      if (!event.key.startsWith("Arrow")) return;
      event.preventDefault();
      navigateBindings(event.key.slice(5).toLowerCase());
    });
  }
  window.addEventListener("lf:switch2-status", event => {
    if (event.detail === "vibration-failed") {
      feedback.textContent = t("Vibration unavailable.");
      return;
    }
    scanMessage = ({
      searching: t("Searching for Switch 2 Pro Controller. Hold SYNC."),
      connecting: t("Connecting to Switch 2 Pro Controller…"),
      denied: t("Allow Bluetooth access for Python in System Settings."),
      failed: t("Switch 2 connection failed."),
    })[event.detail] ?? "";
    if (!controllerTest.hidden) syncController();
  });
  const diagram = find(".controller-diagram");
  const testButtons = [...diagram.querySelectorAll("[data-pad]")];
  const captureButton = find('[data-pad="17"]');
  function setDiagramLayout(switchPro, capture) {
    if (diagram.classList.contains("switch-pro") !== switchPro) {
      diagram.classList.toggle("switch-pro", switchPro);
      diagram.setAttribute("viewBox", switchPro ? "0 0 640 440" : "0 0 640 400");
    }
    captureButton.toggleAttribute("hidden", !capture);
  }
  const deviceRows = new Map();
  let selectedDevice = null;
  let pendingDevice = null;
  let holdStarted = null;
  const vibrateKey = identifyButton.querySelector("kbd");
  function updateControllerTest(pads, primary) {
    const keys = new Set(pads.map(deviceKey));
    for (const [key, row] of deviceRows) {
      if (!keys.has(key)) {
        row.container.remove();
        deviceRows.delete(key);
      }
    }
    if (!keys.has(pendingDevice)) {
      pendingDevice = primary ? deviceKey(primary) : null;
      holdStarted = null;
    }
    if (!keys.has(selectedDevice)) selectedDevice = pendingDevice ?? keys.values().next().value;
    const now = performance.now();
    let activeDevice = null;
    let claimedDevice = null;
    // Preview whichever pad just received input. Only a deliberate shoulder
    // chord or a row click changes the pending assignment.
    for (const pad of pads) {
      const key = deviceKey(pad);
      const row = deviceRows.get(key);
      const buttons = Array.from(pad.buttons ?? []);
      const chord = buttons[4]?.pressed && buttons[5]?.pressed;
      if (chord && !row?.chord && pad.mapping === "standard") claimedDevice = key;
      if (row) row.chord = chord;
      const active = buttons.some(button => button?.pressed) ||
        Array.from(pad.axes ?? []).some(value => Math.abs(value) > 0.2);
      if (active && !row?.active) activeDevice = key;
      if (row) {
        row.active = active;
        if (active) row.until = now + 450;
      }
    }
    if (claimedDevice !== null) pendingDevice = claimedDevice;
    selectedDevice = claimedDevice ?? activeDevice ?? selectedDevice;
    const candidate = pads.find(pad => deviceKey(pad) === pendingDevice);
    const back = family(candidate) === "Switch Pro Controller" ? 0 : 1;
    const confirming = !bindingPicker.open && candidate?.buttons[back]?.pressed;
    if (!confirming || claimedDevice !== null) holdStarted = null;
    if (confirming) holdStarted ??= now;
    const progress = holdStarted === null ? 0 : Math.min(1, (now - holdStarted) / 1000);
    holdKey.toggleAttribute("data-holding", confirming);
    if (progress || holdKey.style.getPropertyValue("--hold-progress")) {
      holdKey.style.setProperty("--hold-progress", progress ? progress * 100 + "%" : "");
    }
    holdKey.hidden = !candidate;
    const keyLabel = inputLabels(candidate)[back];
    if (holdKey.textContent !== keyLabel) holdKey.textContent = keyLabel;
    const hint = candidate ? t`Hold ${keyLabel} to finish` : "";
    if (testDone.title !== hint) testDone.title = hint;
    assignHint.hidden = pads.length < 2;
    const message = pads.length ? "" : scanMessage || t("Connect a controller and press a button.");
    if (status.textContent !== message) status.textContent = message;
    if (!pads.length) {
      if (bindingPicker.open) bindingPicker.close();
      switch2Controls.hidden = true;
      diagram.classList.remove("switch-two");
      identifyButton.hidden = true;
      setDiagramLayout(false, false);
      feedback.textContent = "";
      for (const button of testButtons) {
        button.removeAttribute("data-pressed");
        button.removeAttribute("transform");
        button.removeAttribute("data-clicked");
      }
    }
    for (const pad of pads) {
      const key = deviceKey(pad);
      const name = family(pad);
      let row = deviceRows.get(key);
      if (!row) {
        const button = document.createElement("button");
        button.type = "button";
        button.className = "controller-device";
        const mark = glyph("launcher-controller");
        const pictogram = document.createElement("span");
        pictogram.className = "controller-pictogram";
        if (mark) pictogram.append(mark);
        button.append(pictogram);
        const text = document.createElement("span");
        const slot = document.createElement("span");
        slot.className = "controller-slot";
        slot.textContent = t("Player 1");
        const title = document.createElement("strong");
        const activity = document.createElement("small");
        activity.className = "sr-only";
        activity.textContent = t("Connected");
        const battery = document.createElement("span");
        battery.className = "controller-battery";
        battery.hidden = true;
        const deviceStatus = document.createElement("span");
        deviceStatus.className = "controller-status";
        const transport = document.createElement("span");
        transport.className = "controller-transport";
        transport.hidden = true;
        pictogram.append(transport);
        deviceStatus.append(battery);
        text.append(slot, title, activity, deviceStatus);
        button.append(text);
        button.addEventListener("click", () => {
          selectedDevice = key;
          if (currentPads.some(pad => deviceKey(pad) === key && pad.mapping === "standard")) {
            pendingDevice = key;
            holdStarted = null;
          }
          syncController();
        });
        const container = document.createElement("div");
        container.className = "controller-row";
        container.append(button);
        controllerDevices.append(container);
        row = { container, button, slot, title, battery, transport, until: 0 };
        deviceRows.set(key, row);
      }
      const labels = inputLabels(pad);
      const axes = Array.from(pad.axes ?? []);
      const presses = Array.from(pad.buttons ?? [], button => Boolean(button?.pressed));
      updatePadBattery(row.battery, pad);
      row.button.toggleAttribute("data-active", now < row.until);
      row.button.setAttribute("aria-pressed", String(key === selectedDevice));
      row.slot.hidden = key !== pendingDevice;
      const switch2 = pad.id === "Nintendo Switch 2 Pro Controller";
      const connection = pad.transport ?? (switch2 && pad === nativePad ? "bluetooth" : null);
      if (row.connection !== connection) {
        row.connection = connection;
        const mark = connection === "bluetooth" || connection === "usb" ? glyph(connection) : null;
        row.transport.hidden = !mark;
        row.transport.replaceChildren();
        if (mark) {
          const label = connection === "bluetooth" ? "Bluetooth" : "USB";
          row.transport.title = label;
          row.transport.setAttribute("role", "img");
          row.transport.setAttribute("aria-label", label);
          row.transport.append(mark);
        }
      }
      const title = t(switch2 ? "Switch 2 Pro Controller" : name);
      if (row.title.textContent !== title) row.title.textContent = title;
      const vibratePressed = presses[3] && !row.vibratePressed;
      row.vibratePressed = presses[3];
      if (key !== selectedDevice) continue;
      if (identifyButton.parentElement !== row.container) {
        row.container.append(identifyButton);
        feedback.textContent = "";
      }
      identifyButton.hidden = pad !== nativePad && !pad.vibrationActuator?.playEffect;
      if (bindingPicker.open && bindingDevice !== key) bindingPicker.close();
      showBindings(pad);
      diagram.classList.toggle("switch-two", switch2);
      for (const button of switch2Controls.children) {
        button.toggleAttribute("data-pressed", Boolean(presses[Number(button.dataset.shortcut)]));
      }
      if (vibrateKey.textContent !== labels[3]) vibrateKey.textContent = labels[3];
      if (vibratePressed && !identifyButton.hidden) identifyButton.click();
      const switchPro = name === "Switch Pro Controller";
      setDiagramLayout(switchPro, switchPro || !!pad.buttons[17]);
      for (const button of testButtons) {
        const index = Number(button.dataset.pad);
        const label = button.querySelector("text");
        const text = index === 16
          ? homeButtonLabel(name)
          : labels[index];
        if (label && text && label.textContent !== text) label.textContent = text;
        const stick = index === 10 ? 0 : index === 11 ? 2 : null;
        const moved = stick !== null && axes.slice(stick, stick + 2).some(value => Math.abs(value) > 0.2);
        if (stick !== null) {
          const x = axes[stick] ?? 0;
          const y = axes[stick + 1] ?? 0;
          const travel = 16 / Math.max(1, Math.hypot(x, y));
          const position = moved ? `translate(${x * travel} ${y * travel})` : null;
          if (position && button.getAttribute("transform") !== position) {
            button.setAttribute("transform", position);
          } else if (!position) {
            button.removeAttribute("transform");
          }
          button.toggleAttribute("data-clicked", Boolean(presses[index]));
        }
        button.toggleAttribute("data-pressed", Boolean(presses[index] || moved));
      }
    }
    if (progress === 1 && document.visibilityState !== "hidden") testDone.click();
  }
  function showLauncherScreen(state, animate = true) {
    const launcher = document.body.dataset.mode === "launcher";
    const controllers = launcher && Boolean(state?.controllerTest);
    const captures = launcher && Boolean(state?.captures);
    const settings = launcher && Boolean(state?.launcherSettings);
    const picking = launcher && Boolean(state?.pickFile);
    const browsing = picking || (launcher && Boolean(state?.folders));
    const discover = launcher && Boolean(state?.discover);
    const allGames = discover || (launcher && Boolean(state?.allGames));
    if (discover === discovering && picking === folders.hasAttribute("data-pick-file") &&
        captures === !captureScreen.hidden && controllers === !controllerTest.hidden && settings === !launcherSettings.hidden &&
        browsing === !folders.hidden && allGames === recentsList.classList.contains("all-games")) return;
    const returnTo = discovering ? discoverButton : !folders.hidden ? find(folders.hasAttribute("data-pick-file") ? "#home-open" : "#home-folders")
      : !libraryHead.hidden ? moreGames.querySelector("button")
      : find(!captureScreen.hidden ? "#home-captures" : !launcherSettings.hidden ? "#home-settings" : "#home-controller");
    const change = () => {
      stage.hidden = controllers || settings || captures;
      captureScreen.hidden = !captures;
      if (!captures && captureSelection) closeCapture();
      if (controllers !== !controllerTest.hidden) window.lfControllerCapture?.(controllers);
      controllerTest.hidden = !controllers;
      launcherSettings.hidden = !settings;
      libraryHead.hidden = !(browsing || allGames);
      tools.hidden = browsing || allGames;
      recentGames.hidden = browsing;
      folders.hidden = !browsing;
      find(".wordmark").hidden = browsing || allGames;
      find(".recents-heading").hidden = allGames;
      shufflePicks.hidden = !discover;
      discoveryStatus.hidden = !discover;
      if (discovering !== discover) {
        discovering = discover;
        recentSystem = discover && returnPosition ? returnPosition.filter : "all";
        discoveryRun++;
        if (discover) void discoverGames();
        else renderRecents();
      }
      moreGames.hidden = allGames;
      recentsList.classList.toggle("all-games", allGames);
      updateRecentFilters();
      recentDetails.hidden = true;
      folders.toggleAttribute("data-pick-file", picking);
      find("#browse-files").hidden = !picking;
      find("#library-title").textContent = t(discover ? "Discover" : state?.pickFile ? "Open a file…" : browsing ? "My Folders" : "Recently played");
      if (captures) {
        void loadCaptures();
      } else if (controllers) {
        feedback.textContent = "";
        pendingDevice = selectedDevice = null;
        holdStarted = null;
        syncController();
        testDone.focus();
      } else if (settings) {
        settingsButtons[0].focus();
      } else if (browsing || allGames) {
        home?.handlePad("initial");
      } else if (launcher) {
        returnTo.focus();
      }
    };
    if (animate && !returnPosition && document.startViewTransition && !window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      document.startViewTransition(change);
    } else change();
  }
  function openLauncherScreen(state) {
    if (!controllerTest.hidden || !launcherSettings.hidden) return;
    window.history.pushState(state, "");
    if (state.launcherSettings) applyLanguage();
    showLauncherScreen(state);
  }
  // Discover is the one-game-at-a-time queue; the grid stands in until a game
  // with pictures has been found.
  discoverButton.addEventListener("click", () => {
    const played = discoveryPlayed();
    spotlight.items = spotlight.items.filter(item => !played.has(discoveryKey(item.system, item.name)));
    spotlight.returnTo = discoverButton;
    if (spotlight.items.length) showSpotlight(spotlight.index);
    else openLauncherScreen({ discover: true });
  });
  shufflePicks.addEventListener("click", shuffleDiscovery);
  find("#first-game").addEventListener("click", () => input.click());
  find("#first-folder").addEventListener("click", () => openLauncherScreen({ folders: true }));
  find("#home-open").addEventListener("click", () => {
    if (window.lfHome || typeof window.showDirectoryPicker === "function") openLauncherScreen({ pickFile: true });
    else input.click();
  });
  find("#browse-files").addEventListener("click", () => input.click());
  find("#home-folders").addEventListener("click", () => openLauncherScreen({ folders: true }));
  moreGames.querySelector("button").addEventListener("click", () => openLauncherScreen({ allGames: true }));
  libraryDone.addEventListener("click", () => window.history.back());
  find("#home-controller").addEventListener("click", () => openLauncherScreen({ controllerTest: true }));
  find("#home-settings").addEventListener("click", () => openLauncherScreen({ launcherSettings: true }));
  const capturesButton = find("#home-captures");
  capturesButton.hidden = !recentsStore?.captures;
  capturesButton.addEventListener("click", () => openLauncherScreen({ captures: true }));
  for (const button of captureFilters) {
    button.addEventListener("click", () => {
      captureFilter = button.dataset.filter;
      renderCaptures();
      captureGrid.scrollTop = 0;
      if (document.body.hasAttribute("data-controller-input")) captureGrid.firstElementChild?.focus();
    });
  }
  find("#capture-back").addEventListener("click", closeCapture);
  capturePlay.addEventListener("click", toggleCapturePlayback);
  capturePicture.addEventListener("keydown", event => {
    if (event.target !== capturePicture || !["Enter", " "].includes(event.key)) return;
    event.preventDefault();
    navigateCaptures("confirm");
  });
  capturePicture.addEventListener("click", event => {
    if (event.target.tagName === "IMG") closeCapture();
  });
  capturePrevious.addEventListener("click", () => showCapture(visibleCaptures.indexOf(captureSelection) - 1));
  captureNext.addEventListener("click", () => showCapture(visibleCaptures.indexOf(captureSelection) + 1));
  captureFavorite.addEventListener("click", () => void updateCapture(false));
  captureExport.addEventListener("click", () => {
    if (!captureBlob) return;
    const stamp = new Date(captureSelection.created).toISOString().replace(/[:.]/g, "-");
    downloadBlob(captureBlob, "FuturoPlayer-" + stamp + (captureSelection.video ? ".webm" : ".png"));
  });
  const [cancelDelete, confirmDelete] = deleteCaptureDialog.querySelectorAll("button");
  captureDelete.addEventListener("click", () => {
    capturePicture.querySelector("video")?.pause();
    find("#delete-capture-detail").textContent = captureSelection.name + " · " + captureDate(captureSelection);
    deleteCaptureDialog.showModal();
    cancelDelete.focus();
  });
  cancelDelete.addEventListener("click", () => deleteCaptureDialog.close());
  confirmDelete.addEventListener("click", () => void updateCapture(true));
  captureDone.addEventListener("click", () => {
    if (!captureViewer.hidden) closeCapture();
    else window.history.back();
  });
  settingsDone.addEventListener("click", () => window.history.back());
  window.addEventListener("popstate", event => showLauncherScreen(event.state, !event.state && !isLoaded()));
  testDone.addEventListener("click", () => {
    if (controllerTest.hidden) return;
    if (pendingDevice !== null) playerDevice = pendingDevice;
    pendingDevice = null;
    holdStarted = null;
    window.history.back();
  });
  window.addEventListener("keydown", event => {
    if (find("#folder-picker").open || bindingPicker.open) return;
    if (deleteCaptureDialog.open) return;
    if (!captureScreen.hidden && ["Escape", "PageUp", "PageDown", "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight"].includes(event.key)) {
      event.preventDefault();
      navigateCaptures(event.key === "Escape" ? "back" : event.key.startsWith("Page")
        ? "page" + event.key.slice(4) : event.key.slice(5).toLowerCase());
      return;
    }
    if ((!controllerTest.hidden || !launcherSettings.hidden || !libraryHead.hidden) && event.key === "Escape") {
      event.preventDefault();
      window.history.back();
    }
  });
  identifyButton.addEventListener("click", async () => {
    const pad = currentPads.find(device => deviceKey(device) === selectedDevice);
    if (!pad) return;
    const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const frames = [
      { backgroundColor: "var(--accent)", color: "var(--accent-ink)" },
      { backgroundColor: "var(--surface-hover)", color: "var(--ink)" },
    ];
    if (!reducedMotion) {
      const offsets = [0, -4, 4, -3, 3, -2, 1, 0];
      identifyButton.animate(offsets.map(x => ({ transform: "translateX(" + x + "px)" })), {
        duration: 280, easing: "ease-out",
      });
    }
    identifyButton.animate(frames, { duration: 420, easing: "ease-out" });
    if (pad === nativePad) {
      window.dispatchEvent(new CustomEvent("lf:identify-switch-pro"));
      feedback.textContent = "";
      return;
    }
    try {
      const result = await pad.vibrationActuator.playEffect("dual-rumble", {
        duration: 150, strongMagnitude: 0.55, weakMagnitude: 0.3,
      });
      feedback.textContent = result === "complete" ? "" : t("Vibration unavailable.");
    } catch {
      feedback.textContent = t("Vibration unavailable.");
    }
  });
  let padActivity = "";
  let homePressedAt = null;
  function syncController() {
    let pads = [];
    try { pads = Array.from(navigator.getGamepads?.() ?? []); } catch { /* keyboard still works */ }
    pads = connectedPads(pads);
    currentPads = pads;
    // Detect input edges, including face buttons and the right stick. A held
    // button or an idle polling loop must not take focus back from the mouse.
    const activity = pads.map(device => {
      const buttons = Array.from(device.buttons ?? [], button => button?.pressed ? "1" : "0").join("");
      const axes = Array.from(device.axes ?? [], value => Math.abs(value) > 0.25 ? Math.sign(value) : 0);
      return buttons.includes("1") || axes.some(Boolean) ? deviceKey(device) + buttons + axes.join(",") : "";
    }).filter(Boolean).join("|");
    if (activity && activity !== padActivity && document.visibilityState !== "hidden") {
      if (!document.body.hasAttribute("data-controller-input")) {
        for (const card of recentsList.querySelectorAll("[data-game-system][title]")) card.removeAttribute("title");
      }
      document.body.dataset.controllerInput = "";
      if (isLoaded() && !menuOpen) {
        if (rail.contains(document.activeElement) || deck.contains(document.activeElement)) canvas.focus();
        setChrome(false);
      }
    }
    if (!pads.length) delete document.body.dataset.controllerInput;
    padActivity = activity;
    const pad = playerPad(pads);
    if (!pads.some(entry => deviceKey(entry) === playerDevice)) playerDevice = null;
    updatePadBattery(pauseBattery, pad ?? pads[0]);
    const connected = pads.length > 0;
    if (!controllerTest.hidden && document.visibilityState !== "hidden") updateControllerTest(pads, pad);
    const name = family(pad ?? pads[0]);
    const nintendo = name === "Switch Pro Controller";
    if (connected !== controllerConnected || name !== controllerName) {
      controllerConnected = connected;
      controllerName = name;
      switchPad = nintendo;
      for (const hint of recentsList.querySelectorAll(".game-options-hint")) {
        setGameHint(hint, pad ?? pads[0], hint.closest(".recents-item").hasAttribute("data-active-game"));
      }
      for (const key of backKeys) {
        key.hidden = !connected;
        key.textContent = inputLabels(pad ?? pads[0])[switchPad ? 0 : 1];
      }
      for (const key of captureViewer.querySelectorAll("[data-pad-key]")) {
        key.textContent = inputLabels(pad ?? pads[0])[key.dataset.padKey];
      }
      updateMenuController();
      if (menuOpen && menuView === "controls") renderGameControls();
      if (gameOptions.open && gameDetail.contains(guide)) {
        renderGameControls(optionTarget.dataset.gameSystem, optionTarget.dataset.gameName);
      }
      if (isLoaded()) updateRailMeta(latest);
      home?.setControllerConnected(connected, t(controllerName));
      if (connected && document.body.dataset.mode === "launcher" && !stage.hidden &&
          (document.activeElement === document.body || document.activeElement === input)) {
        document.body.dataset.padNavigation = "";
        home?.handlePad("initial");
      }
    }
    const down = index => Boolean(pad?.buttons?.[index]?.pressed);
    const [x = 0, y = 0] = pad?.axes ?? [];
    const folderList = !find("#folders-view").hidden && !find("#folder-picker").open;
    const paging = !captureViewer.hidden || folderList || gameOptions.hasAttribute("data-spotlight") && gameOptions.open || (document.body.dataset.mode === "launcher" && recentsList.classList.contains("all-games"));
    const quick = actionsFor(pad);
    const actions = {
      home: down(16),
      capture: [17, 18, 19].some(index => down(index) && quick[index] === "capture"),
      quick17: down(17) && quick[17] !== "capture",
      quick18: down(18) && quick[18] !== "capture",
      quick19: down(19) && quick[19] !== "capture",
      deleteCapture: down(3) && !captureViewer.hidden,
      closeGame: down(3) && parked && document.activeElement?.hasAttribute("data-active-game"),
      favorite: down(8),
      options: down(9),
      back: down(switchPad ? 0 : 1),
      confirm: down(switchPad ? 1 : 0),
      pageUp: paging && down(4) && !down(5),
      pageDown: paging && down(5) && !down(4),
      up: down(12) || y < -0.5,
      down: down(13) || y > 0.5,
      left: down(14) || x < -0.5,
      right: down(15) || x > 0.5,
    };
    const now = performance.now();
    const mute = muteHeld(pad);
    actions.captureMute = mute && !captureViewer.hidden;
    actions.previewMute = mute && !isLoaded() && !menuOpen && !quickPanel.open && volumePanel.hidden &&
      captureScreen.hidden &&
      document.body.dataset.mode === "launcher" && !launcher.classList.contains("is-hidden");
    const stick = Math.abs(x) > VOLUME_DEAD_ZONE && Math.abs(x) > Math.abs(y) ? x : 0;
    const digital = down(14) || down(15);
    const axis = digital ? Number(down(15)) - Number(down(14)) : stick;
    const horizontal = Boolean(axis);
    if (menuOpen && menuView === "tiles" && pending.hidden && !document.querySelector("dialog[open]") &&
        document.activeElement === volumeButton && actions.confirm && horizontal) {
      setVolumePanel(true);
    }
    const volumeTarget = quickPanel.open && document.activeElement === quickVolume ? quickVolume
      : !volumePanel.hidden && document.activeElement === volumeLevel ? volumeLevel : null;
    if (!horizontal) suppressVolumeDirection = false;
    if (!isLoaded() || parked || !pad || quitting || document.visibilityState === "hidden" ||
        !pending.hidden || (!quickPanel.open && document.querySelector("dialog[open]"))) {
      if (muteGesture?.adjusted) hideVolumeSoon();
      muteGesture = null;
    } else if (mute || (muteGesture?.adjusted && (horizontal || now < muteGesture.until))) {
      muteGesture ??= { adjusted: false, until: 0 };
      if (mute || horizontal) muteGesture.until = now + VOLUME_SETTLE_MS;
      if (horizontal) {
        suppressVolumeDirection = true;
        if (moveVolume(volumeLevel, axis, now, digital)) {
          showVolume(volumeLevel.valueAsNumber === 0, volumeLevel.valueAsNumber);
        }
        muteGesture.adjusted = true;
      }
    } else if (muteGesture) {
      if (muteGesture.adjusted) hideVolumeSoon(0);
      else {
        setGameMuted(!latest.muted);
        if (quickPanel.open) syncQuickVolume();
      }
      muteGesture = null;
    }
    if (volumeTarget && !muteGesture && horizontal) {
      if (volumeTarget === volumeLevel && actions.confirm) adjustingVolume = true;
      moveVolume(volumeTarget, axis, now, digital);
    }
    if (!horizontal || (!volumeTarget && !muteGesture)) volumeMotion = null;
    if (mute || suppressVolumeDirection || volumeTarget) actions.left = actions.right = false;
    let pressed = Object.keys(actions).find(key => actions[key] && !held.has(key));
    updateGrip(pad, actions, pressed, quick, now);
    if (pressed === "home" && !rewinding && isLoaded() && !parked && pending.hidden && !document.querySelector("dialog[open]")) {
      homePressedAt = now;
      pressed = null;
    }
    if (homePressedAt !== null) {
      if (!pad || !isLoaded() || document.visibilityState === "hidden") homePressedAt = null;
      else if (!actions.home) {
        homePressedAt = null;
        pressed = "home";
      } else if (now - homePressedAt >= 420) {
        homePressedAt = null;
        openQuickPanel();
      }
    }
    if (held.has("capture") && !actions.capture) {
      if (recording) stopRecording();
      else if (captureHold) {
        stopRecording();
        if (pad && latest.state === "playing") void saveGameScreenshot();
      }
    }
    const direction = ["up", "down", "left", "right"].find(key => actions[key]);
    const action = pressed ?? (now >= nextMove ? direction : null);
    // A controller counts as somebody listening, too.
    if (action) attractAwake();
    held.clear();
    for (const key of Object.keys(actions)) if (actions[key]) held.add(key);
    if (adjustingVolume) {
      if (actions.confirm || horizontal) volumePanelDeadline = now + VOLUME_SETTLE_MS;
      if (volumePanel.hidden || now >= volumePanelDeadline) {
        adjustingVolume = false;
        if (!volumePanel.hidden) setVolumePanel(false);
      }
    }
    if (!action || quitting || document.visibilityState === "hidden") return;
    document.body.dataset.controllerInput = "";
    if (action === "previewMute" &&
        previewVideo?.parentElement === cyclingCard && previewVideo?.classList.contains("playing") &&
        !previewVideo.closest("[hidden]") && !document.querySelector("dialog[open]")) {
      return togglePreviewSound();
    }
    if (quickPanel.open) {
      nextMove = now + (pressed ? 245 : 85);
      const controls = [quickVolume, quickBrightness, quickFullscreen, find("#quick-back")];
      const active = document.activeElement;
      if (action === "home" || action === "back") quickPanel.close();
      else if (action === "confirm" && active === quickVolume) {
        if (latest.muted && volumeLevel.valueAsNumber === 0) {
          volumeLevel.value = "1";
          volumeLevel.dispatchEvent(new Event("input"));
        } else setGameMuted(!latest.muted);
        syncQuickVolume();
      }
      else if (action === "confirm" && active.matches("button")) active.click();
      else if (action === "up" || action === "down") {
        const next = controls.indexOf(active) + (action === "up" ? -1 : 1);
        controls[(next + controls.length) % controls.length].focus();
      } else if (active.matches("input") && (action === "left" || action === "right")) {
        if (action === "left") active.stepDown();
        else active.stepUp();
        active.dispatchEvent(new Event("input"));
      }
      return;
    }
    if (launchState.open) {
      if (action === "back" || action === "home") return launchState.close();
      return navigateLaunch(action);
    }
    const decision = decisions.find(dialog => dialog.open);
    if (decision) return navigateDecision(decision, action);
    if (!refusal.hidden) {
      nextMove = now + (pressed ? 245 : 85);
      document.body.dataset.padNavigation = "";
      if (action === "back" || action === "home") return returnToLauncher();
      if (action === "confirm") return document.activeElement.click();
      if (direction) moveRefusalFocus(action === "up" || action === "left" ? -1 : 1);
      return;
    }
    if (gameOptions.open) {
      nextMove = now + (pressed ? 245 : 85);
      document.body.dataset.padNavigation = "";
      return navigateGameOptions(action);
    }
    if (action === "back" && !saveWarning.hidden && !document.querySelector("dialog[open]")) {
      showSaveWarning("");
      return;
    }
    if (menuOpen && menuView === "tiles" && pending.hidden) {
      if (action === "favorite") return menuFavorite.click();
      if (action === "options") return openGameOptions(menuOptions);
    }
    if (!captureScreen.hidden) {
      nextMove = now + (pressed ? 245 : 85);
      document.body.dataset.padNavigation = "";
      if (action === "captureMute") {
        const video = capturePicture.querySelector("video");
        if (video) video.muted = !video.muted;
        return;
      }
      return navigateCaptures(action);
    }
    if (action === "options" || action === "favorite") {
      if (document.body.dataset.mode === "launcher" && !stage.hidden) {
        const target = hoveredGame?.isConnected ? hoveredGame : document.activeElement;
        if (target.matches("[data-game-system]") && !target.closest("[hidden]") && !document.querySelector("dialog[open]")) {
          if (action === "favorite") toggleFavorite(favoriteKey(target));
          else openGameOptions(target);
        }
      }
      return;
    }
    if (action === "home" && !pending.hidden) {
      pending.querySelector('[data-action="cancel"]')?.click();
      return;
    }
    if (action === "closeGame") return confirmQuit(true);
    if (action === "home" && discovering && !libraryDone.hidden) {
      return libraryDone.click();
    }
    if (action === "home" && parked) {
      find("#folder-picker").close();
      return resumeGame();
    }
    if (!controllerTest.hidden) {
      nextMove = now + (pressed ? 245 : 85);
      return navigateBindings(action);
    }
    if (action === "capture" || action.startsWith("quick")) {
      const command = action === "capture" ? "capture" : quick[action.slice(5)];
      if (!isLoaded() || !pending.hidden || parked) return;
      if (command === "mute") return;
      if (latest.state === "paused" && (!menuOpen || menuView === "tiles")) {
        if (command === "capture" || command === "screenshot") void saveGameScreenshot();
        return;
      }
      if (latest.state !== "playing" || menuOpen) return;
      if (command === "screenshot") void saveGameScreenshot();
      else if (command === "fullscreen") buttons.fullscreen.click();
      else if (command === "menu") openMenu();
      else if (command === "launcher") parkGame();
      else if (command === "capture") {
        captureHold = setTimeout(() => {
          captureHold = null;
          recordVideo();
        }, 450);
      }
      return;
    }
    nextMove = now + (pressed ? 245 : 85);
    hoveredGame = null;
    document.body.dataset.padNavigation = "";
    if (!launcherSettings.hidden) navigateSettings(action);
    else if (action === "home" && libraryHead.hidden && document.body.dataset.mode === "launcher") {
      find("#home-controller").click();
    } else if (action === "home" && isLoaded() && pending.hidden) {
      // Home returns directly to play from any overlay view, including quit.
      // Closing a view never confirms its pending action.
      if (menuOpen) closeMenu({ resume: true });
      else openMenu();
    } else if (!pending.hidden || menuOpen) navigateMenu(action);
    else if (document.body.dataset.mode === "launcher") home?.handlePad(action);
  }
  const clearPadFocus = () => {
    delete document.body.dataset.padNavigation;
    delete document.body.dataset.controllerInput;
  };
  window.addEventListener("pointermove", () => {
    clearPadFocus();

    if (hoveredGame && !hoveredGame.title && cardMedia.has(hoveredGame)) {
      hoveredGame.title = recentName(cardMedia.get(hoveredGame).item);
    }
    if (isLoaded() && !menuOpen) showChrome();
  }, { passive: true });
  window.addEventListener("pointerdown", clearPadFocus);
  window.addEventListener("keydown", clearPadFocus);
  home?.start();
  if (home && window.lfHome?.artwork) {
    startSpotlight();
    setTimeout(() => void runBackfill().catch(() => {}), 400);
    setTimeout(() => void warmDiscovery(), 2500);
  }
  // Reload keeps the current history entry. Restore it without adding a Back step.
  showLauncherScreen(window.history.state, false);
  // Each new renderer subscribes before asking the host for a fresh sample.
  window.lfControllerReady?.();
  syncController();
  setInterval(syncController, 16);
  window.addEventListener("resize", sizeScreen);
  // The frame's own size changes when it enters fullscreen, not the window's.
  document.addEventListener("fullscreenchange", () => {
    updateFullscreen();
    sizeScreen();
    showChrome();
  });
  window.addEventListener("lf:fullscreen-change", updateFullscreen);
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
    ? t("The player needs HTTPS or localhost. Open this page from a secure address.")
    : t("The player could not start. Reload the page."));
}
}
