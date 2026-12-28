#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// End-to-end check of Game Boy and Game Boy Color in Electron, with
// project-authored cartridges built here. It uses the release build
// (scripts/play-web.sh --build-only), or the folder GB_CHECK_PAYLOAD names.
// Windows appear on screen. Every run has its own temporary profile, and only
// processes started here are terminated.
import { createHash } from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

import { check, focus, root, runCheck, saveStatesOff, text, until, withApp as launch }
  from "./lib/dev-electron.mjs";
import { CGB_MBC5_2MIB, gbRom } from "./lib/gb-fixtures.mjs";

const payload = path.resolve(process.env.GB_CHECK_PAYLOAD || path.join(root, "build/browser-player/dist"));

// English text for the assertions.
function initScript() {
  try { localStorage.setItem("lf:language", "en"); } catch { /* Opaque origin. */ }
}

const withApp = (appData, run) =>
  launch({ entry: "scripts/gb-dev-main.cjs", appData, payload, initScript }, run);

// The strongest channel of the top-left pixel, or "" before anything is drawn.
const colour = page => page.evaluate(() => {
  const data = document.querySelector("#screen").getContext("2d").getImageData(0, 0, 1, 1).data;
  if (data[3] !== 255) return "";
  const rgb = [data[0], data[1], data[2]];
  return "rgb"[rgb.indexOf(Math.max(...rgb))];
});

async function play({ app, page, open }, file, system) {
  const digest = createHash("sha256").update(fs.readFileSync(file)).digest("hex");
  await focus(app);
  await open(file);
  return until(() => page.evaluate(([hash, status]) => window.__state?.identity?.contentSha256 === hash
    && document.querySelector("#status")?.textContent === status, [digest, `Playing ${system}.`]));
}

async function main() {
  if (!fs.existsSync(path.join(payload, "libfuturo-gb.wasm"))) {
    throw new Error("run scripts/play-web.sh --build-only first");
  }
  const temp = fs.mkdtempSync(path.join(os.tmpdir(), "lf-gb-check-"));
  const write = (name, bytes) => {
    const file = path.join(temp, name);
    fs.writeFileSync(file, bytes);
    return file;
  };
  try {
    const colourGame = write("colour.gbc", gbRom(CGB_MBC5_2MIB));
    const plainGame = write("plain.gb", gbRom({ type: 0x03, ramCode: 2, blink: true }));
    const freeGame = write("free.gbc", gbRom({ cgb: 0xc0, blink: true }));
    const rumbleGame = write("rumble.gb", gbRom({ type: 0x1e, ramCode: 3 }));
    const appData = path.join(temp, "profile");

    await withApp(appData, async session => {
      const { page } = session;
      if (!check("the Game Boy Color cartridge plays",
        await play(session, colourGame, "Game Boy Color"), await text(page, "#status"))) return;
      check("it starts without a save", await until(async () => await colour(page) === "b"));
      await page.focus("#screen");
      await page.keyboard.down("KeyZ");
      check("A reaches the game", await until(async () => await colour(page) === "r", 5000));
      await page.keyboard.up("KeyZ");
      check("the save is written", await until(async () => await text(page, "#save") === "Saved"),
        `"${await text(page, "#save")}"`);
      await saveStatesOff(session);

      check("the Game Boy cartridge plays", await play(session, plainGame, "Game Boy"),
        await text(page, "#status"));
      check("the battery-free cartridge plays", await play(session, freeGame, "Game Boy Color"),
        await text(page, "#status"));
      check("it offers save states", await until(() => page.evaluate(() => ["#menu-save-state",
        "#menu-restore-state"].every(id => document.querySelector(id).getAttribute("aria-disabled") !== "true"))));

      await focus(session.app);
      await session.open(rumbleGame);
      check("a rumble cartridge is refused with a reason", await until(async () =>
        (await text(page, "body")).includes("this Game Boy cartridge type is not supported")));
    });

    await withApp(appData, async session => {
      const { page } = session;
      if (!check("the Game Boy Color cartridge reopens",
        await play(session, colourGame, "Game Boy Color"), await text(page, "#status"))) return;
      check("its save is restored after relaunch",
        await until(async () => await colour(page) === "g", 5000), await text(page, "#save"));
    });
  } finally {
    fs.rmSync(temp, { recursive: true, force: true });
  }
}

await runCheck(main);
