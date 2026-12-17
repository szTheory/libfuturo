// SPDX-License-Identifier: Apache-2.0
// The page owns all visible text and the file picker.
import { createPlayer } from "./libfuturo-player.mjs";

const input = document.querySelector("#file");
const choose = document.querySelector("label[for=file]");
const status = document.querySelector("#status");
const canvas = document.querySelector("#screen");
let fileName = "";

function message({ state, code, detail }) {
  if (state === "loading") return "Loading game...";
  if (state === "playing") return `Playing ${fileName}.`;
  if (state === "paused") return "Paused. Select Resume to continue.";
  if (state === "suspended") return "Paused while you are away.";
  if (state !== "error") return "No game loaded. Choose a .a78 file to play.";
  if (code === "unsupported") {
    return `This cartridge is not supported: ${detail}. Choose another file.`;
  }
  if (detail === "startup") return "The player could not start. Reload the page.";
  if (detail === "stopped") {
    return "The game stopped unexpectedly. Choose a file to start again.";
  }
  return "This file is not an Atari 7800 game that can be loaded. Choose another .a78 file.";
}

function show(update) {
  status.textContent = message(update);
  const failed = update.state === "error";
  status.setAttribute("role", failed ? "alert" : "status");
  status.classList.toggle("error", failed);
  if (update.state === "playing") choose.classList.remove("primary");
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
} catch (error) {
  input.disabled = true;
  if (error.code === "insecure-context") {
    status.textContent = "The player needs HTTPS or localhost. Open this page from a secure address.";
  } else {
    status.textContent = "The player could not start. Reload the page.";
  }
  status.setAttribute("role", "alert");
  status.classList.add("error");
}
