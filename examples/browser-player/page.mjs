// SPDX-License-Identifier: Apache-2.0
// The page owns all visible text, the file picker and fullscreen.
import { createPlayer } from "./libfuturo-player.mjs";

const find = selector => document.querySelector(selector);
const input = find("#file");
const choose = find("label[for=file]");
const status = find("#status");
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
const SCREEN_LABELS = {
  a78: "Atari 7800 game screen",
  nes: "NES game screen",
};
const HELP = {
  a78: "Arrows move. Z or Space: button 1. X: button 2. Enter: Reset. Right Shift: Select. A standard game controller also works.",
  nes: "Arrows move. Z or Space: A. X: B. Enter: Start. Right Shift: Select. A standard game controller also works.",
};
let fileName = "";
let systemName = "a78"; // until a loaded game says otherwise
let latest = { state: "idle", muted: false };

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

function show(update) {
  latest = update;
  const { state, muted, audioBlocked } = update;
  if (update.system) systemName = update.system;
  const loaded = state === "playing" || state === "paused" || state === "suspended";
  if (state === "error") {
    showError(message(update));
  } else {
    status.textContent = message(update);
    status.setAttribute("role", "status");
    status.classList.remove("error");
  }
  buttons.pause.disabled = buttons.reset.disabled = buttons.mute.disabled = !loaded;
  buttons.pause.textContent = state === "paused" ? "Resume" : "Pause";
  buttons.mute.textContent = muted ? "Unmute" : "Mute";
  buttons.sound.hidden = !(state === "playing" && audioBlocked);
  // The NES has no Reset control in this phase.
  buttons.reset.hidden = systemName === "nes";
  document.title = TITLES[systemName];
  heading.textContent = TITLES[systemName];
  canvas.setAttribute("aria-label", SCREEN_LABELS[systemName]);
  help.textContent = HELP[systemName];
  if (state !== "loading") choose.classList.toggle("primary", !loaded);
  if (loaded) canvas.classList.remove("empty");
}

// The box must hold the picture at 1x, which needs more CSS pixels when the
// browser is zoomed out.
function sizeScreen() {
  const scale = Math.min(1, window.devicePixelRatio || 1);
  screen.style.minWidth = `${320 / scale}px`;
  screen.style.minHeight = `${244 / scale}px`;
}

try {
  const player = createPlayer(canvas, {
    assetBase: new URL("./", import.meta.url).href,
    onState: show,
  });
  input.addEventListener("change", async () => {
    const [file] = input.files;
    input.value = ""; // Choosing the same file again reloads it.
    if (!file) return;
    fileName = file.name;
    try {
      await player.load(file);
      canvas.focus();
    } catch {
      // onState already shows the reason.
    }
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
  showError(error.code === "insecure-context"
    ? "The player needs HTTPS or localhost. Open this page from a secure address."
    : "The player could not start. Reload the page.");
}
