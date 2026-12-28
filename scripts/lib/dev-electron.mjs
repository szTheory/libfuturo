// SPDX-License-Identifier: Apache-2.0
// Shared by the Electron checks of the local, unreleased cores. Windows appear
// on screen. Every launch gets the caller's temporary profile, and only
// processes started here are terminated.
import { createRequire } from "node:module";
import path from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { fileURLToPath } from "node:url";

export const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const require = createRequire(path.join(root, "package.json"));
const { _electron } = createRequire(path.join(root, "ui/package.json"))("playwright");
const electronPath = require("electron");

export const WAIT_MS = 20000;

let failures = 0;
const running = new Set();

export function check(name, ok, detail = "") {
  if (!ok) failures += 1;
  console.log(`${ok ? "PASS" : "FAIL"} ${name}${!ok && detail ? ": " + detail : ""}`);
  return Boolean(ok);
}

export async function until(produce, ms = WAIT_MS) {
  const deadline = Date.now() + ms;
  for (;;) {
    let value = null;
    try { value = await produce(); } catch { /* Not ready yet. */ }
    if (value || Date.now() > deadline) return value;
    await sleep(100);
  }
}

export const text = (page, selector) => page.evaluate(
  target => document.querySelector(target)?.textContent ?? "", selector);

export const focus = app => app.evaluate(({ app, BrowserWindow }) => {
  const win = BrowserWindow.getAllWindows()[0];
  if (!win) return;
  win.show();
  app.focus({ steal: true });
  win.focus();
});

// Launches a development entry and hands the ready page to `run`. `initScript`
// runs in the page before its own scripts; `variables` are added to the
// environment after the developer's own settings are removed from it.
export async function withApp({ entry, appData, payload, initScript, variables = {} }, run) {
  const env = { ...process.env };
  for (const name of ["ELECTRON_RUN_AS_NODE", "LIBFUTURO_SWITCH_PRO_DEV", "LIBFUTURO_SWITCH2_PYTHON",
    "FUTUROPLAYER_NGPC_BIOS", "FUTUROPLAYER_SCREENSCRAPER_ID", "FUTUROPLAYER_SCREENSCRAPER_PASSWORD"]) {
    delete env[name];
  }
  Object.assign(env, {
    FUTUROPLAYER_DEV_APPDATA: appData,
    FUTUROPLAYER_DEV_PAYLOAD: payload,
    FUTUROPLAYER_MEDIA_DIRECTORY: path.join(appData, "no-media"),
  }, variables);
  const app = await _electron.launch({
    executablePath: electronPath,
    args: [path.join(root, entry)],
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

// The module reports save states unsupported: nothing may offer them.
export async function saveStatesOff({ app, page }) {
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

// Runs one check script to its verdict and exit code. A hung step must not
// leave a window on screen.
export async function runCheck(main, minutes = 5) {
  const watchdog = setTimeout(() => {
    console.log(`FAIL the check did not finish in ${minutes} minutes`);
    for (const child of running) child.kill("SIGKILL");
    process.exit(1);
  }, minutes * 60000);
  try {
    await main();
  } catch (error) {
    check("check ran to the end", false, error?.message?.split("\n")[0] ?? String(error));
  } finally {
    clearTimeout(watchdog);
  }
  console.log(failures ? `FAIL ${failures} assertion(s)` : "PASS all assertions");
  process.exit(failures ? 1 : 0);
}
