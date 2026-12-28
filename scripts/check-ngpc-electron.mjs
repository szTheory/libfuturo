#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// End-to-end check of the local Neo Geo Pocket Color support in Electron. Run
// scripts/prepare-ngpc-dev.sh first: this uses the candidate's own test
// cartridges and boot firmware from .local/ngpc/rc1. Windows appear on screen.
// Every run has its own temporary profile, and only processes started here are
// terminated. Set NGPC_CHECK_SHOTS to a directory to keep screenshots.
import { createHash } from "node:crypto";
import fs from "node:fs";
import { createRequire } from "node:module";
import os from "node:os";
import path from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const require = createRequire(path.join(root, "package.json"));
const { _electron } = createRequire(path.join(root, "ui/package.json"))("playwright");
const { packageNgpc } = require("./electron/ngpc.cjs");
const electronPath = require("electron");

const fixtures = path.join(root, ".local/ngpc/rc1/fixtures");
const payload = path.join(root, ".local/ngpc/player");
const bios = path.join(fixtures, "geosatchel-boot.bios");
const bootGame = path.join(fixtures, "boot-witness.ngc");
const progressGame = path.join(fixtures, "progress-witness.ngc");
const nesGame = path.join(root, "build/browser-player/fixtures/input.nes");
const WAIT_MS = 20000;
const shots = process.env.NGPC_CHECK_SHOTS;

let failures = 0;
const running = new Set();

function check(name, ok, detail = "") {
  if (!ok) failures += 1;
  console.log(`${ok ? "PASS" : "FAIL"} ${name}${!ok && detail ? ": " + detail : ""}`);
  return Boolean(ok);
}

async function until(produce, ms = WAIT_MS) {
  const deadline = Date.now() + ms;
  for (;;) {
    let value = null;
    try { value = await produce(); } catch { /* Not ready yet. */ }
    if (value || Date.now() > deadline) return value;
    await sleep(100);
  }
}

// Runs in the page before its scripts: English text for the assertions, and an
// analyser on every worklet node so the check can see the samples it plays.
function initScript() {
  try { localStorage.setItem("lf:language", "en"); } catch { /* Opaque origin. */ }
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

const text = (page, selector) => page.evaluate(
  target => document.querySelector(target)?.textContent ?? "", selector);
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

const focus = app => app.evaluate(({ app, BrowserWindow }) => {
  const win = BrowserWindow.getAllWindows()[0];
  if (!win) return;
  win.show();
  app.focus({ steal: true });
  win.focus();
});

async function withApp({ appData, biosPath = bios, playerDir = payload }, run) {
  const env = {
    ...process.env,
    FUTUROPLAYER_DEV_APPDATA: appData,
    FUTUROPLAYER_DEV_PAYLOAD: playerDir,
    FUTUROPLAYER_MEDIA_DIRECTORY: path.join(appData, "no-media"),
  };
  for (const name of ["ELECTRON_RUN_AS_NODE", "LIBFUTURO_SWITCH_PRO_DEV", "LIBFUTURO_SWITCH2_PYTHON",
    "FUTUROPLAYER_NGPC_BIOS", "FUTUROPLAYER_SCREENSCRAPER_ID", "FUTUROPLAYER_SCREENSCRAPER_PASSWORD"]) {
    delete env[name];
  }
  if (biosPath) env.FUTUROPLAYER_NGPC_BIOS = biosPath;
  const app = await _electron.launch({
    executablePath: electronPath,
    args: [path.join(root, "scripts/ngpc-dev-main.cjs")],
    cwd: root,
    env,
    timeout: WAIT_MS,
  });
  const child = app.process();
  running.add(child);
  try {
    await app.context().addInitScript(initScript);
    const page = await app.firstWindow();
    const ready = () => page.waitForFunction(
      () => document.documentElement.dataset.player === "ready", null, { timeout: WAIT_MS });
    await ready();
    await page.reload(); // the init script applies from here
    await ready();
    await focus(app);
    await run({
      app,
      page,
      open: file => app.evaluate(
        ({ app }, target) => { app.emit("open-file", { preventDefault() {} }, target); }, file),
    });
  } finally {
    await Promise.race([app.close().catch(() => {}), sleep(15000, null, { ref: false })]);
    if (child.exitCode === null && child.signalCode === null) child.kill("SIGKILL");
    running.delete(child);
  }
}

// Opens a cartridge and waits until exactly that BIOS and cartridge package is
// the loaded, running game.
async function play({ app, page, open }, file) {
  const packed = await packageNgpc(fs.readFileSync(file), bios);
  const digest = createHash("sha256").update(packed.bytes).digest("hex");
  await focus(app);
  await open(file);
  return until(() => page.evaluate(hash => window.__state?.identity?.contentSha256 === hash
    && /^Playing/.test(document.querySelector("#status")?.textContent ?? ""), digest));
}

// The module reports save states unsupported: nothing may offer them.
async function saveStatesOff({ app, page }) {
  check("in-game save state and restore are marked unavailable", await until(() => page.evaluate(() =>
    ["#menu-save-state", "#menu-restore-state"]
      .every(id => document.querySelector(id).getAttribute("aria-disabled") === "true"))));
  check("quick save, quick restore and rewind are not offered", await page.evaluate(() =>
    document.querySelector(".quick-actions").classList.contains("no-states")
    && !document.querySelector("#quick-save").checkVisibility()
    && !document.querySelector("#quick-restore").checkVisibility()
    && !document.querySelector("#quick-rewind").checkVisibility()));
  const enabled = await app.evaluate(({ Menu }) => ["game-save-state", "game-restore-state"]
    .map(id => Menu.getApplicationMenu()?.getMenuItemById(id)?.enabled));
  check("system menu save state and restore are disabled",
    enabled.every(value => value === false), String(enabled));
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
  check("game save is written", await until(async () => await text(page, "#save") === "Saved"),
    await text(page, "#save"));
  await shot(page, "progress");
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

// A refused NGPC file says why, and the player goes on to play something else.
async function refusal(temp, name, options, reason) {
  await withApp({ appData: path.join(temp, name), ...options }, async ({ app, page, open }) => {
    const status = () => text(page, "#status");
    await focus(app);
    await open(progressGame);
    const refused = `This cartridge is not supported: ${reason}.`;
    check(`${name}: ngpc is refused with its reason`,
      await until(async () => await status() === refused), await status());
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
  for (const file of [bios, bootGame, progressGame, nesGame, path.join(payload, "manifest.json")]) {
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
    await refusal(temp, "no-bios", { biosPath: null },
      "Neo Geo Pocket Color needs your 65536-byte Color BIOS; set FUTUROPLAYER_NGPC_BIOS");
    const shortBios = path.join(temp, "short.bios");
    fs.writeFileSync(shortBios, Buffer.alloc(1000, 7));
    await refusal(temp, "bad-bios", { biosPath: shortBios },
      "the Color BIOS in FUTUROPLAYER_NGPC_BIOS is not a 65536-byte file");
    await refusal(temp, "not-installed", { playerDir: payloadWithoutNgpc(temp) },
      "the Neo Geo Pocket Color core is not installed");
  } finally {
    fs.rmSync(temp, { recursive: true, force: true });
  }
}

// A hung step must not leave a window on screen.
const watchdog = setTimeout(() => {
  console.log("FAIL the check did not finish in 5 minutes");
  for (const child of running) child.kill("SIGKILL");
  process.exit(1);
}, 5 * 60000);

try {
  await main();
} catch (error) {
  check("check ran to the end", false, error?.message?.split("\n")[0] ?? String(error));
} finally {
  clearTimeout(watchdog);
}
console.log(failures ? `FAIL ${failures} assertion(s)` : "PASS all assertions");
process.exit(failures ? 1 : 0);
