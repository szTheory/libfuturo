// SPDX-License-Identifier: Apache-2.0
// The page owns all visible text, the file pickers, console controls, save
// controls and fullscreen. It never renders the chosen file's name or path.
// boot.mjs imports this module and calls start() with the player module, the
// save-size check and the manifest names, so nothing is imported statically.
export function start({ createPlayer, importSizeMatches, files }) {
const find = selector => document.querySelector(selector);
const input = find("#file");
const choose = find("label[for=file]");
const status = find("#status");
const saveLine = find("#save");
const savePanel = find("#save-panel");
const history = find("#history");
const pending = find("#pending");
const importFile = find("#import-file");
const exportButton = find("#export");
const importButton = find("#import");
const deleteButton = find("#delete-save");
const screen = find(".screen");
const canvas = find("#screen");
const hint = find("#hint");
const heading = find("h1");
const help = find(".help");
const highScoreNote = find("#high-score");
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
  select: find("#select"),
  leftDifficulty: find("#left-difficulty"),
  rightDifficulty: find("#right-difficulty"),
};
const TITLES = {
  a78: "LibFuturo Atari 7800 Player",
  nes: "LibFuturo NES Player",
};
// Before a game loads, and after a refused cartridge, the page names neither
// system (WR-06).
const NEUTRAL_TITLE = "LibFuturo Player";
const NEUTRAL_SCREEN_LABEL = "Game screen";
const NEUTRAL_HELP = "Choose a game file. Arrows move. Z or Space: the first button. X: the second button. Enter: Start (NES) or Reset (Atari 7800). Right Shift: Select. P: Pause. A standard game controller also works.";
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
  a78: "Arrows move. Z or Space: button 1. X: button 2. Enter: Reset. Right Shift: Select. P: Pause. A standard game controller also works.",
  nes: "Arrows move. Z or Space: A. X: B. Enter: Start. Right Shift: Select. P: Pause. A standard game controller also works.",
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
const PULSE_MS = 120; // an assistive-technology activation has no hold
let fileName = ""; // the export download name only; never displayed
let systemName = "a78"; // until a loaded game says otherwise
let regionName = "ntsc"; // the loaded game's region, for the screen minimum
let latest = { state: "idle", muted: false };
let reloading = false; // keeps the Reloading copy visible until the load settles
let player = null;
let historyKey = null;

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
  if (state !== "error") return "No game loaded. Choose a .nes, .a78 or .bin file to play.";
  if (code === "unsupported") {
    return `This cartridge is not supported: ${detail}. Choose another .nes, .a78 or .bin file.`;
  }
  if (detail === "startup") return "The player could not start. Reload the page.";
  if (detail === "stopped") {
    return "The game stopped unexpectedly. Choose a file to start again.";
  }
  return "This file is not a game that can be loaded. Choose another .nes, .a78 or .bin file.";
}

function showError(text) {
  status.textContent = text;
  status.setAttribute("role", "alert");
  status.classList.add("error");
}

function showReloading() {
  reloading = true;
  status.textContent = "Reloading game...";
  status.setAttribute("role", "status");
  status.classList.remove("error");
}

function noneCopy(update) {
  if (update.system === "nes") return "This game has no battery save.";
  if (update.saveDevice === "hsc") return "This game has no SaveKey.";
  return "This game has no battery save or SaveKey.";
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
  return systemName === "nes" ? "NES" : "Atari 7800";
}

// History is rebuilt only when its revisions change, so a status update does
// not steal focus from a button the player is about to press.
function renderHistory() {
  if (!player) return;
  const entries = player.listHistory();
  const key = entries.map(entry => entry.revision).join(",");
  const show = saveReady(latest);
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
  if (entries.length === 0) {
    const empty = document.createElement("p");
    empty.textContent = "No earlier saves yet.";
    history.append(empty);
    return;
  }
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

// The pending prompt is inline, role="alert", and always returns focus to the
// control that opened it. Cancel and confirm may name different controls.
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
  // The prompt sits after the screen and history, so bring it into view and
  // put focus on the first action; the announcement comes from role="alert"
  // on #pending (WR-04).
  confirm.focus();
  pending.scrollIntoView?.({ block: "nearest" });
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
  pending.scrollIntoView?.({ block: "nearest" });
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
        saveLine.textContent = "The save could not be restored.";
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
        if (result?.unchanged) saveLine.textContent = "That is already your saved game.";
        else {
          historyKey = null;
          renderHistory();
        }
      } catch {
        saveLine.textContent = "The save could not be imported.";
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
        if (!result.deleted) saveLine.textContent = "There was no stored save.";
        deleteButton.disabled = true;
      } catch {
        saveLine.textContent = "The stored save could not be deleted.";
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
    saveLine.textContent = exported?.reason === "media"
      ? "The save could not be read from the game."
      : "There is no save to export.";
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

function show(update) {
  latest = update;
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
  const loaded = state === "playing" || state === "paused" || state === "suspended";
  const loading = state === "loading";
  const a78 = systemName === "a78";

  if (state === "error") {
    reloading = false;
    showError(message(update));
  } else {
    // A ring report arrives several times a second, so write only when the text
    // changes: a needless textContent write churns the DOM and would look like a
    // status change to an observer.
    const text = loading && reloading ? "Reloading game..." : message(update);
    if (status.textContent !== text) status.textContent = text;
    if (!loading) reloading = false;
    status.setAttribute("role", "status");
    status.classList.remove("error");
  }

  // The save panel is grouped below the screen and help, and is hidden until a
  // game is loaded (and on an error).
  savePanel.hidden = !loaded;
  const saveLineText = loaded ? saveText(update) : "";
  if (saveLine.textContent !== saveLineText) saveLine.textContent = saveLineText;
  const ready = saveReady(update);
  exportButton.disabled = !ready;
  importButton.disabled = !ready;
  deleteButton.disabled = !(ready || update.saveState === "refused");
  renderHistory();

  hint.hidden = loaded;
  if (!loaded) hint.textContent = loading ? "Loading..." : "Choose a game file to start.";
  canvas.classList.toggle("empty", !loaded);

  buttons.pause.disabled = buttons.reset.disabled = buttons.mute.disabled = !loaded;
  buttons.sharp.disabled = buttons.fullscreen.disabled = !loaded;
  buttons.pause.textContent = systemName === "nes" && state === "paused" ? "Resume" : "Pause";
  buttons.mute.textContent = muted ? "Unmute" : "Mute";
  buttons.sound.hidden = !(state === "playing" && audioBlocked);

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

  highScoreNote.hidden = !update.highScore;
  highScoreNote.textContent = update.highScore === "unsupported"
    ? "High scores are not saved for this game."
    : update.highScore === "saved" ? "High scores are saved." : "";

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

  const title = loaded ? TITLES[systemName] : NEUTRAL_TITLE;
  document.title = title;
  heading.textContent = title;
  canvas.setAttribute("aria-label", loaded ? SCREEN_LABELS[systemName] : NEUTRAL_SCREEN_LABEL);
  help.textContent = loaded ? HELP[systemName] : NEUTRAL_HELP;
  if (state !== "loading") choose.classList.toggle("primary", !loaded);
}

// The box must hold the picture at 1x, which needs more CSS pixels when the
// browser is zoomed out. The per-system, per-region minimum never exceeds the
// viewport, so a narrow window cannot force a horizontal scroll (WR-05).
function sizeScreen() {
  const scale = Math.min(1, window.devicePixelRatio || 1);
  const minimum = systemName === "a78"
    ? (SCREEN_MINIMUM.a78[regionName] ?? SCREEN_MINIMUM.a78.ntsc)
    : SCREEN_MINIMUM.nes;
  screen.style.minWidth = `min(${minimum.width / scale}px, 100%)`;
  screen.style.minHeight = `${minimum.height / scale}px`;
}

async function startLoad(file, options) {
  try {
    await player.load(file, options);
    renderHistory();
    canvas.focus();
  } catch {
    // onState already shows the reason.
  }
}

// A 7800 Pause or Select is momentary: the bit is held while the pointer or
// Space/Enter is held, and an assistive-technology click pulses it briefly.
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
    canvas.focus();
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

async function reloadSaveKey(on) {
  saveKey.disabled = true;
  regionSelect.disabled = true;
  showReloading();
  await nextFrame();
  try {
    await player.setSaveKey(on);
  } catch {
    // onState already shows the reason.
  }
  saveKey.focus();
}

try {
  player = createPlayer(canvas, {
    assetBase: new URL("./", document.baseURI).href,
    files,
    onState: show,
  });
  input.addEventListener("change", async () => {
    const [file] = input.files;
    input.value = ""; // Choosing the same file again reloads it.
    if (!file) return;
    fileName = file.name;
    historyKey = null;
    pending.hidden = true;
    pending.replaceChildren();
    // A headerless .bin asks for its region before any load.
    if (file.name.split(".").pop().toLowerCase() === "bin") {
      showRegionPrompt(file);
      return;
    }
    await startLoad(file, {});
  });
  importFile.addEventListener("change", async () => {
    const [file] = importFile.files;
    importFile.value = "";
    if (!file || !player) return;
    // The declared size is checked before the bytes are read, so a huge file
    // selected by accident is refused without buffering it (WR-03). A size or
    // read error is an error, not save progress, so it uses #status.
    if (!importSizeMatches(file.size, player.importExtent())) {
      showError(`That save file is ${file.size} bytes; it is not the right size for this game.`);
      return;
    }
    let bytes;
    try {
      bytes = new Uint8Array(await file.arrayBuffer());
    } catch {
      showError("That save file could not be read.");
      return;
    }
    const check = player.inspectImport(bytes);
    if (!check.ok) {
      showError(
        `That save file is ${bytes.length} bytes; it is not the right size for this game.`);
      return;
    }
    if (check.unchanged) {
      saveLine.textContent = "That is already your saved game.";
      return;
    }
    askImport(bytes);
  });
  // Every control but Sharp pixels and the prompt openers hands the keys back
  // to the game. A prompt keeps focus on its own first action.
  const control = (button, act, { focus = true } = {}) => button.addEventListener("click", () => {
    act();
    if (focus) canvas.focus();
  });
  control(buttons.pause, () => {
    // A 7800 Pause is the momentary console switch below, not a host pause.
    if (systemName === "a78") return;
    if (latest.state === "paused") player.resume();
    else player.pause();
  });
  control(buttons.reset, () => {
    player.reset().catch(() => {});
  });
  control(buttons.mute, () => player.setMuted(!latest.muted));
  control(buttons.sound, () => player.resume());
  control(buttons.fullscreen, () => {
    screen.requestFullscreen().catch(() => {});
  });
  control(exportButton, exportSave);
  control(importButton, () => importFile.click());
  control(deleteButton, askDelete, { focus: false });
  holdSwitch(buttons.pause, "pause");
  holdSwitch(buttons.select, "select");
  toggleDifficulty(buttons.leftDifficulty, "left", "Left");
  toggleDifficulty(buttons.rightDifficulty, "right", "Right");
  buttons.sharp.addEventListener("click", () => {
    const sharp = buttons.sharp.getAttribute("aria-pressed") !== "true";
    buttons.sharp.setAttribute("aria-pressed", String(sharp));
    player.setSharpPixels(sharp);
  });
  regionSelect.addEventListener("change", async () => {
    if (!player) return;
    const value = regionSelect.value;
    regionSelect.disabled = true;
    saveKey.disabled = true;
    showReloading();
    await nextFrame();
    try {
      await player.setRegion(value);
    } catch {
      // onState already shows the reason.
    }
    regionSelect.focus();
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
        () => reloadSaveKey(false),
        { confirmFocus: saveKey, cancelFocus: saveKey, confirmClass: "button", onCancel: () => { saveKey.checked = true; } },
      );
      return;
    }
    void reloadSaveKey(on);
  });
  // P is a page-level Pause: a host toggle for NES, a console pulse for 7800.
  window.addEventListener("keydown", event => {
    if (event.repeat || event.ctrlKey || event.altKey || event.metaKey) return;
    if (event.key.toLowerCase() !== "p") return;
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
  // Escape cancels an open pending prompt. Bound on the window because focus
  // moves to the prompt's first action, not to the prompt container.
  window.addEventListener("keydown", event => {
    if (event.key !== "Escape" || pending.hidden) return;
    const cancel = pending.querySelector('[data-action="cancel"]');
    if (!cancel) return;
    event.preventDefault();
    cancel.click();
  });
  window.addEventListener("resize", sizeScreen);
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
