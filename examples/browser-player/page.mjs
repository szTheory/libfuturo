// SPDX-License-Identifier: Apache-2.0
// The page owns all visible text, the file pickers, save controls and fullscreen.
import { createPlayer } from "./libfuturo-player.mjs";
import { importSizeMatches } from "./saves.mjs";

const find = selector => document.querySelector(selector);
const input = find("#file");
const choose = find("label[for=file]");
const status = find("#status");
const saveLine = find("#save");
const history = find("#history");
const pending = find("#pending");
const importFile = find("#import-file");
const exportButton = find("#export");
const importButton = find("#import");
const deleteButton = find("#delete-save");
const screen = find(".screen");
const canvas = find("#screen");
const heading = find("h1");
const help = find(".help");
const buttons = {
  pause: find("#pause"), reset: find("#reset"), mute: find("#mute"),
  sharp: find("#sharp"), fullscreen: find("#fullscreen"), sound: find("#sound"),
};
const TITLES = {
  a78: "LibFuturo Atari 7800 Player",
  nes: "LibFuturo NES Player",
};
// Before a game loads, and after a refused cartridge, the page names neither
// system (WR-06).
const NEUTRAL_TITLE = "LibFuturo Player";
const NEUTRAL_SCREEN_LABEL = "Game screen";
const NEUTRAL_HELP = "Arrows move. Z or Space: the first button. X: the second button. Enter: Start (NES) or Reset (Atari 7800). Right Shift: Select. A standard game controller also works.";
const SCREEN_LABELS = {
  a78: "Atari 7800 game screen",
  nes: "NES game screen",
};
// The 1x picture each system can need in CSS pixels: the wider of its TV shape
// and Sharp pixels. The box never forces the page wider than the viewport.
const SCREEN_MINIMUM = {
  a78: { width: 320, height: 242 }, // 320 sharp; TV shape is 274 wide
  nes: { width: 293, height: 240 }, // 293 TV shape; sharp is 256 wide
};
const HELP = {
  a78: "Arrows move. Z or Space: button 1. X: button 2. Enter: Reset. Right Shift: Select. A standard game controller also works.",
  nes: "Arrows move. Z or Space: A. X: B. Enter: Start. Right Shift: Select. A standard game controller also works.",
};
// The module reports a save state and notice; the page owns the wording.
const SAVE_STATE_COPY = {
  refused: "This save is damaged or incompatible. Saving is off; you can delete it or keep playing.",
  none: "This game has no battery save.",
  busy: "Saves are off in this tab because another tab is playing this game.",
  unavailable: "Saves aren't available in this browser. You can keep playing.",
  conflict: "Another tab changed this save. Saving is off in this tab; reload to continue.",
  restored: "Restored your saved game.",
  deleted: "Stored save deleted. Saving is off for this game.",
};
let fileName = "";
let systemName = "a78"; // until a loaded game says otherwise
let latest = { state: "idle", muted: false };
let player = null;
let historyKey = null;

function message({ state, code, detail, audioBlocked }) {
  if (state === "loading") return "Loading game...";
  if (state === "playing") {
    return audioBlocked
      ? "Playing without sound. Select Turn on sound."
      : `Playing ${fileName}.`;
  }
  if (state === "paused") return "Paused. Select Resume to continue.";
  if (state === "suspended") return "Paused while you are away.";
  if (state !== "error") return "No game loaded. Choose a .nes or .a78 file to play.";
  if (code === "unsupported") {
    return `This cartridge is not supported: ${detail}. Choose another .nes or .a78 file.`;
  }
  if (detail === "startup") return "The player could not start. Reload the page.";
  if (detail === "stopped") {
    return "The game stopped unexpectedly. Choose a file to start again.";
  }
  return "This file is not a game that can be loaded. Choose another .nes or .a78 file.";
}

function showError(text) {
  status.textContent = text;
  status.setAttribute("role", "alert");
  status.classList.add("error");
}

function saveText(update) {
  // A terminal verdict outranks the transient status. "restored" is an
  // acknowledgement, so a later Saving/Saved/error still replaces it.
  if (update.saveState && update.saveState !== "restored" &&
      SAVE_STATE_COPY[update.saveState]) {
    return SAVE_STATE_COPY[update.saveState];
  }
  if (update.saveStatus === "saving") return "Saving…";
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
    button.textContent = new Date(entry.committedAt).toLocaleString();
    button.addEventListener("click", () => askRestore(entry));
    item.append(button);
    list.append(item);
  }
  history.append(list);
}

function showPending(text, label, run) {
  pending.replaceChildren();
  const copy = document.createElement("p");
  copy.textContent = text;
  const confirm = document.createElement("button");
  confirm.type = "button";
  confirm.className = "button primary";
  confirm.dataset.action = "confirm";
  confirm.textContent = label;
  const cancel = document.createElement("button");
  cancel.type = "button";
  cancel.className = "button";
  cancel.dataset.action = "cancel";
  cancel.textContent = "Cancel";
  confirm.addEventListener("click", async () => {
    confirm.disabled = true;
    cancel.disabled = true;
    pending.hidden = true;
    try {
      await run();
    } finally {
      pending.replaceChildren();
      canvas.focus();
    }
  });
  cancel.addEventListener("click", () => {
    pending.hidden = true;
    pending.replaceChildren();
    canvas.focus();
  });
  pending.append(copy, confirm, cancel);
  pending.hidden = false;
  // The prompt sits after the screen and history, so bring it into view and
  // put focus on the confirm button; the screen-reader announcement comes
  // from role="alert" on #pending (WR-04).
  confirm.focus();
  pending.scrollIntoView?.({ block: "nearest" });
}

function askRestore(entry) {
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
  );
}

function askImport(bytes) {
  showPending(
    `Import this save? Your current save is backed up first. (${fileName || "this game"})`,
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
  );
}

function askDelete() {
  showPending(
    `Delete the stored save for ${fileName || "this game"}? This cannot be undone.`,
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
  );
}

// The chosen file's basename becomes the download name; no path or filename is
// ever stored in a save record.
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
  const { state, muted, audioBlocked } = update;
  const previousSystem = systemName;
  if (update.system) systemName = update.system;
  if (update.system && update.system !== previousSystem) sizeScreen();
  const loaded = state === "playing" || state === "paused" || state === "suspended";
  if (state === "error") {
    showError(message(update));
  } else {
    status.textContent = message(update);
    status.setAttribute("role", "status");
    status.classList.remove("error");
  }
  saveLine.textContent = state === "loading" || state === "error" ? "" : saveText(update);
  const ready = saveReady(update);
  exportButton.disabled = !ready;
  importButton.disabled = !ready;
  deleteButton.disabled = !(ready || update.saveState === "refused");
  renderHistory();
  buttons.pause.disabled = buttons.reset.disabled = buttons.mute.disabled = !loaded;
  buttons.pause.textContent = state === "paused" ? "Resume" : "Pause";
  buttons.mute.textContent = muted ? "Unmute" : "Mute";
  buttons.sound.hidden = !(state === "playing" && audioBlocked);
  // The NES has no Reset control in this phase.
  buttons.reset.hidden = systemName === "nes";
  const title = loaded ? TITLES[systemName] : NEUTRAL_TITLE;
  document.title = title;
  heading.textContent = title;
  canvas.setAttribute("aria-label", loaded ? SCREEN_LABELS[systemName] : NEUTRAL_SCREEN_LABEL);
  help.textContent = loaded ? HELP[systemName] : NEUTRAL_HELP;
  if (state !== "loading") choose.classList.toggle("primary", !loaded);
  if (loaded) canvas.classList.remove("empty");
}

// The box must hold the picture at 1x, which needs more CSS pixels when the
// browser is zoomed out. The per-system minimum never exceeds the viewport, so
// a narrow window cannot force a horizontal scroll (WR-05).
function sizeScreen() {
  const scale = Math.min(1, window.devicePixelRatio || 1);
  const minimum = SCREEN_MINIMUM[systemName] ?? SCREEN_MINIMUM.a78;
  screen.style.minWidth = `min(${minimum.width / scale}px, 100%)`;
  screen.style.minHeight = `${minimum.height / scale}px`;
}

try {
  player = createPlayer(canvas, {
    assetBase: new URL("./", import.meta.url).href,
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
    try {
      await player.load(file);
      renderHistory();
      canvas.focus();
    } catch {
      // onState already shows the reason.
    }
  });
  importFile.addEventListener("change", async () => {
    const [file] = importFile.files;
    importFile.value = "";
    if (!file || !player) return;
    // The declared size is checked before the bytes are read, so a huge file
    // selected by accident is refused without buffering it (WR-03).
    if (!importSizeMatches(file.size, player.importExtent())) {
      saveLine.textContent =
        `That save file is ${file.size} bytes; it is not the right size for this game.`;
      return;
    }
    let bytes;
    try {
      bytes = new Uint8Array(await file.arrayBuffer());
    } catch {
      saveLine.textContent = "That save file could not be read.";
      return;
    }
    const check = player.inspectImport(bytes);
    if (!check.ok) {
      saveLine.textContent =
        `That save file is ${bytes.length} bytes; it is not the right size for this game.`;
      return;
    }
    if (check.unchanged) {
      saveLine.textContent = "That is already your saved game.";
      return;
    }
    askImport(bytes);
    canvas.focus();
  });
  // Every control but Sharp pixels hands the keys back to the game.
  const control = (button, act) => button.addEventListener("click", () => {
    act();
    canvas.focus();
  });
  control(buttons.pause, () => {
    if (latest.state === "paused") player.resume();
    else player.pause();
  });
  control(buttons.reset, () => player.reset());
  control(buttons.mute, () => player.setMuted(!latest.muted));
  control(buttons.sound, () => player.resume());
  control(buttons.fullscreen, () => {
    screen.requestFullscreen().catch(() => {});
  });
  control(exportButton, exportSave);
  control(importButton, () => importFile.click());
  control(deleteButton, askDelete);
  buttons.sharp.addEventListener("click", () => {
    const sharp = buttons.sharp.getAttribute("aria-pressed") !== "true";
    buttons.sharp.setAttribute("aria-pressed", String(sharp));
    player.setSharpPixels(sharp);
  });
  window.addEventListener("resize", sizeScreen);
  sizeScreen();
} catch (error) {
  input.disabled = true;
  for (const button of Object.values(buttons)) button.disabled = true;
  for (const button of [exportButton, importButton, deleteButton]) button.disabled = true;
  showError(error.code === "insecure-context"
    ? "The player needs HTTPS or localhost. Open this page from a secure address."
    : "The player could not start. Reload the page.");
}
