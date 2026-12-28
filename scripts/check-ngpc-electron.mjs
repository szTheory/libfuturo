#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// End-to-end check of Neo Geo Pocket Color support in Electron. It uses
// GeoSatchel's authored test cartridges and boot firmware. By default both come
// from scripts/prepare-ngpc-dev.sh; NGPC_CHECK_PAYLOAD (a built player folder)
// and NGPC_CHECK_FIXTURES point it at a release build instead. Windows appear
// on screen. Every run has its own temporary profile, and only processes
// started here are terminated. Set NGPC_CHECK_SHOTS to keep screenshots.
import { createHash } from "node:crypto";
import fs from "node:fs";
import { createRequire } from "node:module";
import os from "node:os";
import path from "node:path";
import { setTimeout as sleep } from "node:timers/promises";

import { check, focus, root, runCheck, saveStatesOff, text, until, withApp as launch }
  from "./lib/dev-electron.mjs";

const require = createRequire(path.join(root, "package.json"));
const { packageNgpc } = require("./electron/ngpc.cjs");

const fixtures = path.resolve(process.env.NGPC_CHECK_FIXTURES
  || path.join(root, ".local/ngpc/rc1/fixtures"));
const payload = path.resolve(process.env.NGPC_CHECK_PAYLOAD || path.join(root, ".local/ngpc/player"));
const bios = path.join(fixtures, "geosatchel-boot.bios");
const bootGame = path.join(fixtures, "boot-witness.ngc");
const progressGame = path.join(fixtures, "progress-witness.ngc");
// Never played in this check, so it has no save of its own.
const freshGame = path.join(fixtures, "progress-8mbit-witness.ngc");
// The one test program pair that reports a console state to carry over.
const otherBios = path.join(fixtures, "console-witness.bios");
const consoleGame = path.join(fixtures, "console-witness.ngc");
const nesGame = path.join(root, "build/browser-player/fixtures/input.nes");
const shots = process.env.NGPC_CHECK_SHOTS;

// Runs in the page before its scripts: English text for the assertions, and an
// analyser on every worklet node so the check can see the samples it plays.
function initScript() {
  try { localStorage.setItem("lf:language", "en"); } catch { /* Opaque origin. */ }
  // Record the size of every save handed to the core.
  window.__imports = [];
  const post = window.Worker.prototype.postMessage;
  window.Worker.prototype.postMessage = function (message, ...rest) {
    if (message?.type === "importMedia") window.__imports.push(message.bytes?.byteLength ?? 0);
    return post.call(this, message, ...rest);
  };
  const Worklet = window.AudioWorkletNode;
  if (!Worklet) return;
  window.__analysers = [];
  window.AudioWorkletNode = class extends Worklet {
    constructor(context, ...rest) {
      super(context, ...rest);
      const analyser = context.createAnalyser();
      analyser.fftSize = 2048;
      this.connect(analyser);
      window.__analysers.push(analyser);
    }
  };
}

const picture = page => page.evaluate(() => document.querySelector("#screen").toDataURL());
// The top-left pixel's red, or -1 while nothing opaque has been painted.
const corner = page => page.evaluate(() => {
  const data = document.querySelector("#screen").getContext("2d").getImageData(0, 0, 1, 1).data;
  return data[3] === 255 ? data[0] : -1;
});
const heard = page => page.evaluate(() => (window.__analysers ?? []).some(analyser => {
  const samples = new Float32Array(analyser.fftSize);
  analyser.getFloatTimeDomainData(samples);
  return samples.some(sample => sample !== 0);
}));
async function shot(page, name) {
  if (!shots) return;
  fs.mkdirSync(shots, { recursive: true });
  await page.screenshot({ path: path.join(shots, name + ".png") });
}

const withApp = ({ appData, biosPath = bios, playerDir = payload }, run) => launch({
  entry: "scripts/ngpc-dev-main.cjs",
  appData,
  payload: playerDir,
  initScript,
  variables: biosPath ? { FUTUROPLAYER_NGPC_BIOS: biosPath } : {},
}, run);

// Opens a cartridge and waits until exactly that BIOS and cartridge package is
// the loaded, running game.
async function play({ app, page, open }, file, firmware = bios) {
  const packed = await packageNgpc(fs.readFileSync(file), firmware);
  const digest = createHash("sha256").update(packed.bytes).digest("hex");
  await focus(app);
  await open(file);
  return until(() => page.evaluate(hash => window.__state?.identity?.contentSha256 === hash
    && /^Playing/.test(document.querySelector("#status")?.textContent ?? ""), digest));
}

async function controlsGuide({ page }) {
  await page.evaluate(() => document.querySelector("#quick-menu").click());
  const focused = () => page.evaluate(() => document.activeElement?.id);
  await page.evaluate(() => document.querySelector("#menu-resume").focus());
  for (let step = 0; step < 3; step += 1) await page.keyboard.press("ArrowRight");
  check("the keyboard moves past the unavailable tiles", await focused() === "menu-controls", await focused());
  await page.evaluate(() => document.querySelector("#menu-resume").focus());
  check("unavailable tiles are drawn dimmed", await until(() => page.evaluate(() => {
    const color = id => getComputedStyle(document.querySelector(id)).color;
    return color("#menu-save-state") !== color("#menu-controls")
      && color("#menu-restore-state") !== color("#menu-controls");
  })));
  await shot(page, "menu");
  await page.evaluate(() => document.querySelector("#menu-restore-state").click());
  check("restore says why and opens nothing",
    await until(async () => (await text(page, "#save-warning")).includes("support save states"))
    && await page.evaluate(() => document.querySelector("#menu-view-tiles").checkVisibility()),
    await text(page, "#save-warning"));
  await page.evaluate(() => document.querySelector("#dismiss-save-warning").click());
  await page.evaluate(() => document.querySelector("#menu-controls").click());
  const guide = await until(() => page.evaluate(() => [...document.querySelectorAll(
    "#game-controls-map dd")].map(item => item.textContent).join("|")));
  check("controls guide lists Move, A, B and Option without Select",
    /^Move\|A\|B\|Option\|/.test(guide ?? "") && !guide.includes("Select"), String(guide));
  check("keyboard help names Enter as Option",
    (await text(page, "#menu-controls-text")).includes("Enter: Option."));
  await shot(page, "controls");
}

async function videoInputAndAudio(session) {
  const { page } = session;
  if (!check("boot cartridge plays", await play(session, bootGame), await text(page, "#status"))) return;
  check("the status names the system",
    await text(page, "#status") === "Playing Neo Geo Pocket Color.", await text(page, "#status"));
  check("the rail names the system",
    (await text(page, "#rail-meta")).includes("Neo Geo Pocket Color"), await text(page, "#rail-meta"));
  check("audio is not silent", await until(() => heard(page)));
  await sleep(1000);
  const idle = await picture(page);
  await sleep(500);
  check("picture is still without input", idle === await picture(page));
  await shot(page, "boot");
  await page.focus("#screen");
  await page.keyboard.down("KeyZ");
  await page.keyboard.down("ArrowRight");
  check("picture changes while A and Right are held",
    await until(async () => idle !== await picture(page), 5000));
  await page.keyboard.up("ArrowRight");
  await page.keyboard.up("KeyZ");
  await saveStatesOff(session);
  await controlsGuide(session);
}

async function writeProgress(session) {
  const { page } = session;
  if (!check("progress cartridge plays", await play(session, progressGame), await text(page, "#status"))) return;
  check("progress starts empty", await until(async () => await corner(page) === 0));
  await page.focus("#screen");
  await page.keyboard.down("KeyZ");
  check("A records progress", await until(async () => await corner(page) === 255, 5000));
  await page.keyboard.up("KeyZ");
  check("game save is written during play", await until(async () => await text(page, "#save") === "Saved"),
    `"${await text(page, "#save")}"`);
  await shot(page, "progress");
}

// A cartridge with no save starts from the console as it was last saved under
// this BIOS: the whole cartridge and the console state reach the core.
async function seedNewCartridge(temp) {
  await withApp({ appData: path.join(temp, "seeded"), biosPath: otherBios }, async session => {
    const { page } = session;
    if (!check("the console cartridge plays", await play(session, consoleGame, otherBios),
      await text(page, "#status"))) return;
    await sleep(2500); // long enough for the console clock to move on
    await page.evaluate(() => { window.__imports = []; });
    if (!check("a never-played cartridge starts", await play(session, freshGame, otherBios),
      await text(page, "#status"))) return;
    const expected = fs.statSync(freshGame).size + 16755;
    const imports = await page.evaluate(() => window.__imports);
    check("it is seeded with the console state before play", imports.join() === String(expected),
      `[${imports.join()}], expected ${expected}`);
    check("no other game's progress comes with it", await until(async () => await corner(page) === 0));
  });
}

async function restoreProgress(session) {
  const { page } = session;
  check("the home screen lists a recent ngpc game", await until(() => page.evaluate(() =>
    Boolean(document.querySelector('.recents-item[data-game-system="ngpc"]')))));
  await shot(page, "home");
  if (!check("progress cartridge reopens", await play(session, progressGame), await text(page, "#status"))) return;
  check("progress is restored after relaunch without input",
    await until(async () => await corner(page) === 255, 5000), await text(page, "#save"));
}

// Stands in for the native file dialogs: the next open dialog answers with
// `file`, or is cancelled, and every call is counted.
const answerDialogs = (app, file) => app.evaluate(({ dialog }, chosen) => {
  globalThis.openDialogs ??= 0;
  globalThis.messageBoxes ??= [];
  dialog.showOpenDialog = async () => {
    globalThis.openDialogs += 1;
    return chosen ? { canceled: false, filePaths: [chosen] } : { canceled: true, filePaths: [] };
  };
  dialog.showMessageBox = async (...args) => {
    globalThis.messageBoxes.push(args.at(-1).message);
    return { response: 0 };
  };
}, file);
const openDialogs = app => app.evaluate(() => globalThis.openDialogs);
const storedBios = async app => path.join(
  await app.evaluate(({ app }) => app.getPath("userData")), "ngpc-color-bios.bin");

const NEEDS_BIOS = "Neo Geo Pocket Color needs your own Color BIOS file (65536 bytes).";
const BAD_BIOS = "Neo Geo Pocket Color needs a 65536-byte Color BIOS, and that file is not one.";

// Without the development variable the app asks for the BIOS itself, keeps a
// private copy and does not ask again.
async function chooseBios(temp, shortBios) {
  const appData = path.join(temp, "chosen");
  await withApp({ appData, biosPath: null }, async session => {
    const { app, page, open } = session;
    const status = () => text(page, "#status");
    const retry = () => page.evaluate(() => document.querySelector("#refusal-retry").click());
    await answerDialogs(app, null);
    await focus(app);
    await open(progressGame);
    check("cancelling the BIOS dialog refuses with what is needed",
      await until(async () => await status() === NEEDS_BIOS), await status());
    check("the dialog was shown once", await openDialogs(app) === 1, String(await openDialogs(app)));
    check("the refusal offers Try again",
      await page.evaluate(() => document.querySelector("#refusal-retry").checkVisibility()));
    await shot(page, "needs-bios");

    await answerDialogs(app, shortBios);
    await retry();
    check("a wrong file is refused as not a Color BIOS",
      await until(async () => await status() === BAD_BIOS), await status());
    check("a wrong file is not kept", !fs.existsSync(await storedBios(app)));

    await answerDialogs(app, bios);
    await retry();
    check("choosing the BIOS plays the game",
      await until(async () => await status() === "Playing Neo Geo Pocket Color."), await status());
    const copy = await storedBios(app);
    check("a private copy is kept", fs.existsSync(copy)
      && fs.readFileSync(copy).equals(fs.readFileSync(bios))
      && (fs.statSync(copy).mode & 0o777) === 0o600);
  });
  await withApp({ appData, biosPath: null }, async session => {
    const { app, page } = session;
    await answerDialogs(app, null);
    check("after relaunch the game plays with the kept BIOS",
      await play(session, progressGame), await text(page, "#status"));
    check("and no dialog is shown", await openDialogs(app) === 0, String(await openDialogs(app)));

    await answerDialogs(app, otherBios);
    await app.evaluate(({ Menu }) => {
      Menu.getApplicationMenu().getMenuItemById("file-choose-ngpc-bios").click();
    });
    const copy = await storedBios(app);
    check("the File menu replaces the kept BIOS",
      await until(() => fs.readFileSync(copy).equals(fs.readFileSync(otherBios))));
    check("and says so", await until(async () => (await app.evaluate(
      () => globalThis.messageBoxes)).includes("Color BIOS saved")));
  });
}

// A refused NGPC file says why, and the player goes on to play something else.
async function refusal(temp, name, options, message) {
  await withApp({ appData: path.join(temp, name), ...options }, async ({ app, page, open }) => {
    const status = () => text(page, "#status");
    await answerDialogs(app, null);
    await focus(app);
    await open(progressGame);
    check(`${name}: ngpc is refused with its reason`,
      await until(async () => await status() === message), await status());
    check(`${name}: no dialog is shown`, await openDialogs(app) === 0);
    await shot(page, name);
    await focus(app);
    await open(nesGame);
    check(`${name}: another system still plays`,
      await until(async () => await status() === "Playing your NES game."), await status());
  });
}

// The same payload with the ngpc module taken out.
function payloadWithoutNgpc(temp) {
  const copy = path.join(temp, "bare-payload");
  fs.cpSync(payload, copy, { recursive: true });
  const manifestPath = path.join(copy, "manifest.json");
  const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
  for (const file of manifest.files.filter(entry => entry.role.startsWith("ngpc-"))) {
    fs.rmSync(path.join(copy, file.name));
  }
  manifest.files = manifest.files.filter(entry => !entry.role.startsWith("ngpc-"));
  manifest.cores = manifest.cores.filter(entry => entry.core !== "geosatchel");
  fs.writeFileSync(manifestPath, JSON.stringify(manifest, null, 2) + "\n");
  return copy;
}

async function main() {
  for (const file of [bios, otherBios, consoleGame, bootGame, progressGame, freshGame, nesGame,
    path.join(payload, "manifest.json")]) {
    if (!fs.existsSync(file)) throw new Error("run scripts/prepare-ngpc-dev.sh first");
  }
  const temp = fs.mkdtempSync(path.join(os.tmpdir(), "lf-ngpc-check-"));
  try {
    const appData = path.join(temp, "played");
    await withApp({ appData }, async session => {
      await videoInputAndAudio(session);
      await writeProgress(session);
    });
    await withApp({ appData }, restoreProgress);
    await seedNewCartridge(temp);
    const shortBios = path.join(temp, "short.bios");
    fs.writeFileSync(shortBios, Buffer.alloc(1000, 7));
    await chooseBios(temp, shortBios);
    await refusal(temp, "bad-override", { biosPath: shortBios }, BAD_BIOS);
    await refusal(temp, "not-installed", { playerDir: payloadWithoutNgpc(temp) },
      "This cartridge is not supported: the Neo Geo Pocket Color core is not installed.");
  } finally {
    fs.rmSync(temp, { recursive: true, force: true });
  }
}

await runCheck(main);
