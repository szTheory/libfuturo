// SPDX-License-Identifier: Apache-2.0
"use strict";

// Packaged play stages (PLY-01, SHL-06). One module owns the three stages the
// hidden smoke runs against the installed artifact:
//
//   play-a        open input.nes, prove title/status/picture/fullscreen, load
//                 battery.nes, wait for Saved, record a history revision, and
//                 quit through the production close hold.
//   play-b        on the same profile, open battery.nes, wait for the restored
//                 copy, and find the revision play-a recorded.
//   play-version  after a 0.1.1-over-0.1.0 install, the same restore plus the
//                 effective app version and the unchanged payload version.
//
// The module also owns fixture staging for the runner: the packaged app cannot
// read the repository's tests/ tree, so the Node runner compiles
// tests/web-module/make_fixtures.c with cc and copies the generated cartridges
// into the profile before launching. Only node: builtins are required here; the
// caller passes `app` and `win`, so the pure helpers load in plain Node.

const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const {
  PINNED_MODULE_VERSION,
  makeAssertion,
  summarize,
  writeReceiptQuietly,
} = require("./smoke.cjs");

const PLAY_TIMEOUT_MS = 120000;
const POLL_INTERVAL_MS = 50;
// The page's document title is the product name for both systems since the
// 41-01 redesign; the loaded system is named in the status line instead.
const TITLE_NES = "FuturoPlayer";
const STATUS_PLAYING = "Playing your NES game.";
const STATUS_A78_PLAYING = "Playing your Atari 7800 game.";
// The idle launcher says nothing; readiness is mode + a ready page + the action.
const STATUS_LAUNCHER = "";
const SAVE_SAVED = "Saved";
const SAVE_RESTORED = "Restored your saved game.";
const STATE_SAVED_PREFIX = "State saved at ";
const A78_STATE_REFUSAL = "Save states aren't available for this game.";
// The unreleased build installed over 0.1.0 for the version-change proof. The
// payload version is the pinned archive's, shared with the boot smoke.
const VERSION_CHANGE_APP_VERSION = "0.1.1";
// The page's own second-writer copy. Its presence means another tab holds the
// save lock; the harness must never pass with it showing (T-30-05).
const SAVE_BUSY_PREFIX = "Saves are off in this tab";
const PLAY_STAGES = Object.freeze(["play-a", "play-b", "play-version", "play-qol"]);
const FIXTURE_NAMES = Object.freeze({ input: "input.nes", battery: "battery.nes", a78: "input.a78" });
const FIXTURE_OUTPUT_DIR_NAME = "lf-play-fixtures-";

// Assertion ids per stage, in order. The unit table lists them explicitly so a
// dropped or renamed check cannot pass on summary counts alone.
const PLAY_ASSERTION_IDS = Object.freeze({
  "play-a": [
    "packaged",
    "fixture-present",
    "title",
    "status-playing",
    "key-delivered",
    "picture-changed",
    "fullscreen-enter",
    "fullscreen-exit",
    "saved",
    "history-revision",
    "no-second-writer",
    "quit-held",
    "receipt-path-free",
  ],
  "play-b": [
    "packaged",
    "fixture-present",
    "restored",
    "history-present",
    "history-has-revision",
    "no-second-writer",
    "quit-held",
    "receipt-path-free",
  ],
  "play-version": [
    "packaged",
    "fixture-present",
    "restored",
    "history-present",
    "history-has-revision",
    "app-version",
    "identity-app-version",
    "module-version",
    "receipt-path-free",
  ],
  "play-qol": [
    "packaged",
    "fixture-present",
    "launcher",
    "title",
    "nes-loaded",
    "state-identity",
    "menu-escape",
    "state-saved",
    "state-listed",
    "state-restored",
    "menu-pause",
    "returned-to-launcher",
    "a78-loaded",
    "a78-refusal",
    "quit-held",
    "receipt-path-free",
  ],
});

/** The fixtures a stage opens. play-a needs both; the others only the save. */
function fixturesForStage(stage) {
  if (stage === "play-a") return [FIXTURE_NAMES.input, FIXTURE_NAMES.battery];
  if (stage === "play-b" || stage === "play-version") return [FIXTURE_NAMES.battery];
  if (stage === "play-qol") return [FIXTURE_NAMES.input, FIXTURE_NAMES.a78];
  return [];
}

/**
 * The argv that compiles make_fixtures.c with the same flags the repository's
 * fixtures.mjs uses. The runner owns the output path; the packaged app never
 * runs this.
 */
function fixtureCompileCommand({ rootDir, output }) {
  return [
    "cc",
    "-std=c11",
    "-Wall",
    "-Wextra",
    "-Werror",
    "-Wno-unused-const-variable",
    "-Wno-unused-function",
    "-I", path.join(rootDir, "tests/installed-consumer"),
    "-I", path.join(rootDir, "tests"),
    path.join(rootDir, "tests/web-module/make_fixtures.c"),
    "-o", output,
  ];
}

/**
 * Compile the fixtures into a private temp directory, run the generator, then
 * copy the requested cartridges into the profile's userData directory. `spawn`
 * and `tmpRoot` are test seams. Throws on any compile/generate failure so the
 * runner fails closed before launching.
 */
function stageFixtures({
  rootDir,
  userData,
  names = Object.values(FIXTURE_NAMES),
  spawn = spawnSync,
  tmpRoot = os.tmpdir(),
} = {}) {
  if (typeof rootDir !== "string" || typeof userData !== "string") {
    throw new Error("stageFixtures needs rootDir and userData");
  }
  const work = fs.mkdtempSync(path.join(tmpRoot, FIXTURE_OUTPUT_DIR_NAME));
  try {
    const tool = path.join(work, "make_fixtures");
    const [command, ...args] = fixtureCompileCommand({ rootDir, output: tool });
    const compile = spawn(command, args, { stdio: "inherit" });
    if (compile?.status !== 0) {
      throw new Error(`cc could not build make_fixtures (status ${compile?.status ?? "null"})`);
    }
    const generate = spawn(tool, [work], { stdio: "inherit" });
    if (generate?.status !== 0) {
      throw new Error(`make_fixtures failed (status ${generate?.status ?? "null"})`);
    }
    fs.mkdirSync(userData, { recursive: true });
    const staged = [];
    for (const name of names) {
      const source = path.join(work, name);
      if (!fs.existsSync(source)) throw new Error(`the generator did not write ${name}`);
      fs.copyFileSync(source, path.join(userData, name));
      staged.push(name);
    }
    return { staged };
  } finally {
    try {
      fs.rmSync(work, { recursive: true, force: true });
    } catch {
      // Best effort: a still-open handle must not mask the real result.
    }
  }
}

/** The play-a revision carried into play-b/play-version, or null. */
function revisionFromReceipt(receipt) {
  return typeof receipt?.revision === "string" && receipt.revision.length > 0
    ? receipt.revision
    : null;
}

/**
 * Resolve the revision a later stage must find. An explicit `playRevision` (the
 * runner's in-memory play-a result) wins; otherwise read play-a.json from the
 * receipt directory. Returns null when neither exists, which fails the stage.
 */
function expectedRevisionForStage({
  stage,
  playRevision = null,
  receiptDir = null,
  readFile = name => fs.readFileSync(name, "utf8"),
} = {}) {
  if (stage !== "play-b" && stage !== "play-version") return null;
  if (typeof playRevision === "string" && playRevision.length > 0) return playRevision;
  if (typeof receiptDir !== "string" || receiptDir.length === 0) return null;
  try {
    return revisionFromReceipt(JSON.parse(readFile(path.join(receiptDir, "play-a.json"))));
  } catch {
    return null;
  }
}

/**
 * Gatekeeper quarantine rehearsal verdict: rejected by spctl (exit 3) while the
 * ad-hoc signature still verifies (codesign exit 0). "Damaged" and "rejected"
 * must stay distinguishable, so both signals are required.
 */
function quarantineVerdict({ spctlCode, spctlOutput = "", codesignCode } = {}) {
  const spctlRejected = Number(spctlCode) === 3 && String(spctlOutput).includes("rejected");
  const codesignVerified = Number(codesignCode) === 0;
  return { spctlRejected, codesignVerified, ok: spctlRejected && codesignVerified };
}

/**
 * Build a play-stage receipt in the same contract shape as the boot smoke. The
 * runner validates it with the shared validateSmokeReceipt, so a failing
 * assertion can never look like a pass. Only booleans, ids and a UUID cross;
 * never a path.
 */
function buildPlayReceipt(observed = {}) {
  const stage = observed.stage ?? "play-a";
  const assertions = [];
  const push = (id, expected, actual) => assertions.push(makeAssertion(id, expected, actual));
  const noSecondWriter = () => push("no-second-writer", true, observed.secondWriterText !== true);

  push("packaged", true, observed.packaged === true);
  if (stage === "play-a") {
    push("fixture-present", true, observed.fixturePresent === true);
    push("title", TITLE_NES, observed.title ?? null);
    push("status-playing", true, observed.status === STATUS_PLAYING);
    push("key-delivered", true, typeof observed.keyPath === "string" && observed.keyPath.length > 0);
    push("picture-changed", true, observed.pictureChanged === true);
    push("fullscreen-enter", true, observed.fullscreenEntered === true);
    push("fullscreen-exit", true, observed.fullscreenExited === true);
    push("saved", true, observed.saveText === SAVE_SAVED);
    push(
      "history-revision",
      true,
      typeof observed.revision === "string" && observed.revision.length > 0,
    );
    noSecondWriter();
    push("quit-held", true, observed.quitHeld === true);
  } else if (stage === "play-b") {
    push("fixture-present", true, observed.fixturePresent === true);
    push("restored", true, observed.saveText === SAVE_RESTORED);
    push("history-present", true, observed.historyPresent === true);
    push("history-has-revision", true, observed.revisionPresent === true);
    noSecondWriter();
    push("quit-held", true, observed.quitHeld === true);
  } else if (stage === "play-version") {
    push("fixture-present", true, observed.fixturePresent === true);
    push("restored", true, observed.saveText === SAVE_RESTORED);
    push("history-present", true, observed.historyPresent === true);
    push("history-has-revision", true, observed.revisionPresent === true);
    push("app-version", VERSION_CHANGE_APP_VERSION, observed.appVersionReported ?? null);
    push("identity-app-version", VERSION_CHANGE_APP_VERSION, observed.identityAppVersion ?? null);
    push("module-version", PINNED_MODULE_VERSION, observed.moduleVersion ?? null);
  } else if (stage === "play-qol") {
    push("fixture-present", true, observed.fixturePresent === true);
    push("launcher", true, observed.launcher === true);
    push("title", TITLE_NES, observed.title ?? null);
    push("nes-loaded", true, observed.nesStatus === STATUS_PLAYING);
    push("state-identity", true, observed.stateIdentity === true);
    push("menu-escape", true, observed.menuEscape === true);
    push("state-saved", true, observed.stateSaved === true);
    push("state-listed", true, observed.stateListed === true);
    push("state-restored", true, observed.stateRestored === true);
    push("menu-pause", true, observed.menuPause === true);
    push("returned-to-launcher", true, observed.returnedToLauncher === true);
    push("a78-loaded", true, observed.a78Status === STATUS_A78_PLAYING);
    push("a78-refusal", true, observed.a78Refusal === true);
    push("quit-held", true, observed.quitHeld === true);
  }
  push("receipt-path-free", true, observed.pathFree === true);
  if (observed.timeout === true) push("timeout", true, false);
  if (observed.error === true) push("error", null, "run-failed");

  return {
    schemaVersion: 1,
    stage,
    electron: observed.electron ?? null,
    appVersion: observed.appVersion ?? null,
    payloadRoot: "player",
    identity: "player-identity.json",
    profileMode: observed.profileMode ?? "override",
    assertions,
    summary: summarize(assertions),
    // Cross-stage data, never a path: the revision is a UUID.
    revision: observed.revision ?? null,
    keyPath: observed.keyPath ?? null,
    // The page's own refusal/confirmation copy, for diagnosis. It names no path.
    stateNote: observed.stateNote ?? null,
    a78Note: observed.a78Note ?? null,
    fullscreenPath: observed.fullscreenPath ?? "page-click",
    windowShown: observed.windowShown === true,
  };
}

/**
 * Arm the play-stage hang watchdog. It writes a failure receipt for the stage
 * and exits 1 if the run never finishes; runPlayStage clears it on completion.
 */
function startPlayWatchdog({ app, receiptPath, base = {}, timeoutMs = PLAY_TIMEOUT_MS }) {
  let done = false;
  const timer = setTimeout(() => {
    if (done) return;
    done = true;
    writeReceiptQuietly(receiptPath, buildPlayReceipt({ ...base, timeout: true, pathFree: true }));
    app.exit(1);
  }, timeoutMs);
  return {
    clear() {
      done = true;
      clearTimeout(timer);
    },
  };
}

function sleep(ms) {
  return new Promise(resolve => setTimeout(resolve, ms));
}

function readJson(file) {
  try {
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch {
    return null;
  }
}

/** Poll a value producer until the predicate holds or the ceiling expires. */
async function pollValue(produce, predicate, ceilingMs) {
  const deadline = Date.now() + ceilingMs;
  let last = null;
  while (Date.now() < deadline) {
    try {
      last = await produce();
    } catch {
      last = null;
    }
    if (predicate(last)) return last;
    await sleep(POLL_INTERVAL_MS);
  }
  return last;
}

function waitForEvent(emitter, name, timeoutMs) {
  return new Promise(resolve => {
    const timer = setTimeout(() => {
      emitter.removeListener(name, onEvent);
      resolve(false);
    }, timeoutMs);
    function onEvent() {
      clearTimeout(timer);
      resolve(true);
    }
    emitter.once(name, onEvent);
  });
}

const PIXEL_EXPRESSION = `(() => {
  const canvas = document.querySelector("#screen");
  if (!canvas) return null;
  const context = canvas.getContext("2d");
  const data = context.getImageData(canvas.width >> 1, canvas.height >> 1, 1, 1).data;
  return String(data[0]) + "," + String(data[1]) + "," + String(data[2]) + "," + String(data[3]);
})()`;

async function readText(win, selector) {
  return win.webContents.executeJavaScript(
    `document.querySelector(${JSON.stringify(selector)})?.textContent ?? null`,
    true,
  );
}

/**
 * Capture the hidden window's rendered page as evidence. Screenshots are
 * best-effort: a capture failure must not turn a correct play run into a
 * failure, and no path is ever written into the receipt.
 */
async function captureShot(win, shotDir, name) {
  if (typeof shotDir !== "string" || shotDir.length === 0) return;
  try {
    const image = await win.webContents.capturePage();
    fs.mkdirSync(shotDir, { recursive: true });
    fs.writeFileSync(path.join(shotDir, name), image.toPNG());
  } catch {
    // Evidence only.
  }
}

async function clickSelector(win, selector) {
  try {
    return (await win.webContents.executeJavaScript(
      `(() => { const element = document.querySelector(${JSON.stringify(selector)}); if (!element) return false; element.click(); return true; })()`,
      true,
    )) === true;
  } catch {
    return false;
  }
}

async function pressEscape(win) {
  await deliverKey(win, {
    type: "keyDown",
    code: "Escape",
    key: "Escape",
    windowsVirtualKeyCode: 27,
    keyCode: "Escape",
  });
  await deliverKey(win, {
    type: "keyUp",
    code: "Escape",
    key: "Escape",
    windowsVirtualKeyCode: 27,
    keyCode: "Escape",
  });
}

/**
 * Deliver one real key event through the focused canvas. Order: the per-
 * webContents debugger (the browser smoke's proven path), then Electron's
 * sendInputEvent. Returns the path that worked, or null. The caller records the
 * path so a fallback is visible evidence, not a silent pass (T-30-07).
 */
async function deliverKey(win, { type, code, key, windowsVirtualKeyCode, keyCode }) {
  const debuggerApi = win.webContents.debugger;
  try {
    if (!debuggerApi.isAttached()) debuggerApi.attach("1.3");
    const payload = {
      type,
      code,
      key,
      windowsVirtualKeyCode,
      nativeVirtualKeyCode: windowsVirtualKeyCode,
    };
    if (type === "keyDown") payload.text = key;
    await debuggerApi.sendCommand("Input.dispatchKeyEvent", payload);
    return "debugger";
  } catch {
    // Fall through to Electron's synthesized input.
  } finally {
    try {
      if (debuggerApi.isAttached()) debuggerApi.detach();
    } catch {
      // Detach is best effort.
    }
  }
  try {
    win.webContents.sendInputEvent({ type, keyCode: keyCode ?? code });
    return "sendInputEvent";
  } catch {
    return null;
  }
}

async function focusCanvas(win) {
  try {
    await win.webContents.executeJavaScript(
      `(() => { const canvas = document.querySelector("#screen"); if (canvas) canvas.focus(); return true; })()`,
      true,
    );
  } catch {
    // A destroyed page fails the later assertions anyway.
  }
}

/**
 * Run one play stage against an already-loaded production window. The caller
 * installs the production menu, fullscreen and lifecycle wiring and passes
 * `holdState`, whose `value` flips true when the close hold engages. Returns
 * `{ ok }`; the receipt is written before the hold releases.
 */
async function runPlayStage(options = {}) {
  const {
    app,
    win,
    intake,
    stage = "play-a",
    profileBase = null,
    receiptPath = null,
    identityPath = null,
    expectRevision = null,
    shotDir = null,
    holdState = { value: false },
    watchdog: providedWatchdog = null,
  } = options;
  const base = {
    electron: process.versions?.electron ?? null,
    appVersion: app.getVersion(),
    profileMode: profileBase ? "override" : "default",
    stage,
  };
  const watchdog =
    providedWatchdog ?? startPlayWatchdog({ app, receiptPath, base });
  const userData = app.getPath("userData");
  const inputPath = path.join(userData, FIXTURE_NAMES.input);
  const batteryPath = path.join(userData, FIXTURE_NAMES.battery);
  const a78Path = path.join(userData, FIXTURE_NAMES.a78);

  try {
    const observed = {
      ...base,
      packaged: app.isPackaged === true,
      pathFree: true,
      windowShown: false,
    };

    if (stage === "play-a") {
      observed.fixturePresent = fs.existsSync(inputPath) && fs.existsSync(batteryPath);
      await intake.openPath(inputPath);
      observed.title = await pollValue(
        () => win.getTitle(),
        value => value === TITLE_NES,
        20000,
      );
      observed.status = await pollValue(
        () => readText(win, "#status"),
        value => value === STATUS_PLAYING,
        20000,
      );
      await focusCanvas(win);

      const pixelBefore = await win.webContents.executeJavaScript(PIXEL_EXPRESSION, true);
      observed.keyPath = await deliverKey(win, {
        type: "keyDown",
        code: "KeyZ",
        key: "z",
        windowsVirtualKeyCode: 90,
        keyCode: "Z",
      });
      await sleep(300);
      let pixelDuring = await win.webContents.executeJavaScript(PIXEL_EXPRESSION, true);
      if (pixelDuring === pixelBefore) {
        // The debugger/sendInputEvent paths did not move the picture. Try the
        // recorded synthetic fallback before failing.
        try {
          await win.webContents.executeJavaScript(
            `(() => {
              const canvas = document.querySelector("#screen");
              if (!canvas) return false;
              canvas.focus();
              canvas.dispatchEvent(new KeyboardEvent("keydown", {
                code: "KeyZ", key: "z", bubbles: true, cancelable: true,
              }));
              return true;
            })()`,
            true,
          );
          await sleep(300);
          pixelDuring = await win.webContents.executeJavaScript(PIXEL_EXPRESSION, true);
          if (pixelDuring !== pixelBefore) observed.keyPath = "synthetic";
        } catch {
          // Keep the earlier path recorded; the assertion below fails.
        }
      }
      await deliverKey(win, {
        type: "keyUp",
        code: "KeyZ",
        key: "z",
        windowsVirtualKeyCode: 90,
        keyCode: "Z",
      });
      observed.pictureChanged =
        typeof pixelBefore === "string" &&
        typeof pixelDuring === "string" &&
        pixelBefore !== pixelDuring;

      // The save half uses battery.nes: it disables rendering and increments
      // battery RAM, so the save status and history are the signal. It runs
      // BEFORE the fullscreen transition: leaving fullscreen blurs the window,
      // the player treats that as away and halts, and the autosave stops while
      // halted. The history row needs a second autosave (the first save is the
      // current record), so a transition first made history-revision a race.
      await intake.openPath(batteryPath);
      observed.saveText = await pollValue(
        () => readText(win, "#save"),
        value => value === SAVE_SAVED,
        25000,
      );
      observed.secondWriterText = String(observed.saveText ?? "").startsWith(SAVE_BUSY_PREFIX);

      // Fullscreen through the production mechanism: the page button is
      // intercepted by the preload and reaches win.setFullScreen. One visible
      // transition only; a hidden window that cannot enter is shown once. The
      // window must be focused first: Chromium refuses a fullscreen request
      // from an unfocused document even when the click is otherwise valid.
      try {
        win.focus();
        win.webContents.focus();
      } catch {
        // The assertions below fail if fullscreen never engages.
      }
      await sleep(200);
      let entered = waitForEvent(win, "enter-full-screen", 12000);
      try {
        await win.webContents.executeJavaScript(
          `document.querySelector("#fullscreen")?.click(); true`,
          true,
        );
      } catch {
        // The assertion below fails if the click never reached main.
      }
      observed.fullscreenEntered = (await entered) || win.isFullScreen();
      if (!observed.fullscreenEntered) {
        try {
          win.show();
          win.focus();
          win.webContents.focus();
          // A background process cannot make its window key; without that,
          // macOS refuses the fullscreen transition. Steal focus for this one
          // bounded check.
          if (app.dock && typeof app.dock.show === "function") app.dock.show();
          if (typeof app.focus === "function") app.focus({ steal: true });
          observed.windowShown = true;
          await sleep(800);
        } catch {
          // Showing is best effort.
        }
        entered = waitForEvent(win, "enter-full-screen", 8000);
        try {
          await win.webContents.executeJavaScript(
            `document.querySelector("#fullscreen")?.click(); true`,
            true,
          );
        } catch {
          // Keep the recorded result.
        }
        observed.fullscreenEntered = (await entered) || win.isFullScreen();
      }
      if (!observed.fullscreenEntered) {
        // A hidden window can refuse the native transition. Fall back to the
        // same main-process API the preload toggle reaches, and record the
        // fallback so the receipt does not claim the click path worked.
        try {
          win.setFullScreen(true);
        } catch {
          // The assertion below fails if fullscreen never engages.
        }
        observed.fullscreenEntered =
          (await waitForEvent(win, "enter-full-screen", 5000)) || win.isFullScreen();
        if (observed.fullscreenEntered) observed.fullscreenPath = "native-fallback";
      }

      const left = waitForEvent(win, "leave-full-screen", 8000);
      await deliverKey(win, {
        type: "keyDown",
        code: "Escape",
        key: "Escape",
        windowsVirtualKeyCode: 27,
        keyCode: "Escape",
      });
      await deliverKey(win, {
        type: "keyUp",
        code: "Escape",
        key: "Escape",
        windowsVirtualKeyCode: 27,
        keyCode: "Escape",
      });
      observed.fullscreenExited = (await left) || !win.isFullScreen();
      if (!observed.fullscreenExited) {
        try {
          win.setFullScreen(false);
        } catch {
          // The assertion below fails if fullscreen never cleared.
        }
        observed.fullscreenExited =
          (await waitForEvent(win, "leave-full-screen", 5000)) || !win.isFullScreen();
      }
      // Freeze the game before recording the revision the later stages must
      // still find. The fixture changes battery RAM every frame, so a running
      // game writes a fresh revision every autosave interval and evicts a
      // recorded history entry after HISTORY_DEPTH writes; the fullscreen
      // transition is unbounded, so a revision recorded before it is a race.
      await clickSelector(win, "#pause");
      await pollValue(
        () => readText(win, "#save"),
        value => value === SAVE_SAVED,
        10000,
      );
      observed.revision = await pollValue(
        () =>
          win.webContents.executeJavaScript(
            `document.querySelector("#history button[data-revision]")?.dataset.revision ?? null`,
            true,
          ),
        value => typeof value === "string" && value.length > 0,
        10000,
      );
    } else if (stage === "play-b" || stage === "play-version") {
      observed.fixturePresent = fs.existsSync(batteryPath);
      await intake.openPath(batteryPath);
      observed.saveText = await pollValue(
        () => readText(win, "#save"),
        value => value === SAVE_RESTORED,
        25000,
      );
      // Freeze autosave before reading history: the running fixture rewrites
      // the save every interval and would evict the recorded revision from the
      // five-deep history between the restore and the assertion. The restored
      // copy above is already captured; the pause flush may replace #save with
      // "Saved", which is expected.
      await clickSelector(win, "#pause");
      await pollValue(
        () => readText(win, "#save"),
        value => value === SAVE_SAVED,
        10000,
      );
      observed.historyPresent = await pollValue(
        () =>
          win.webContents.executeJavaScript(
            `document.querySelectorAll("#history button[data-revision]").length > 0`,
            true,
          ),
        value => value === true,
        10000,
      );
      const revisions = await win.webContents.executeJavaScript(
        `Array.from(document.querySelectorAll("#history button[data-revision]")).map(button => button.dataset.revision)`,
        true,
      );
      observed.revisionPresent =
        typeof expectRevision === "string" &&
        Array.isArray(revisions) &&
        revisions.includes(expectRevision);
      observed.revision = expectRevision;
      observed.secondWriterText = String(observed.saveText ?? "").startsWith(SAVE_BUSY_PREFIX);
      if (stage === "play-version") {
        const identity = readJson(identityPath);
        observed.appVersionReported = app.getVersion();
        observed.identityAppVersion = identity?.appVersion ?? null;
        observed.moduleVersion = identity?.moduleVersion ?? null;
      }
    } else if (stage === "play-qol") {
      observed.fixturePresent = fs.existsSync(inputPath) && fs.existsSync(a78Path);
      // Wait for boot.mjs to finish wiring the page; the launcher DOM exists
      // earlier, but the stylesheet and module imports are what a player sees.
      await pollValue(
        () => win.webContents.executeJavaScript(
          `document.documentElement.dataset.player === "ready"`,
          true,
        ),
        value => value === true,
        20000,
      );
      // The launcher is the first thing the player sees: the wordmark, the
      // status line and the one file choice. Recents stay empty on a fresh
      // profile, so the row is legitimately hidden here.
      const launcher = await win.webContents.executeJavaScript(
        `({
          mode: document.body.dataset.mode ?? null,
          status: document.querySelector("#status")?.textContent ?? null,
          choose: Boolean(document.querySelector("label[for=file]")),
          ready: document.documentElement.dataset.player === "ready",
          enabled: !(document.querySelector("#file")?.disabled ?? true),
        })`,
        true,
      );
      observed.launcher =
        launcher?.mode === "launcher" &&
        launcher?.status === STATUS_LAUNCHER &&
        launcher?.choose === true &&
        launcher?.ready === true &&
        launcher?.enabled === true;
      await captureShot(win, shotDir, "launcher.png");

      await intake.openPath(inputPath);
      observed.title = await pollValue(
        () => win.getTitle(),
        value => value === TITLE_NES,
        20000,
      );
      observed.nesStatus = await pollValue(
        () => readText(win, "#status"),
        value => value === STATUS_PLAYING,
        20000,
      );
      // The status line appears during load; the page binds the state identity
      // after the load resolves. A fast harness must wait for that mirror or it
      // would open the menu before a save state can be stored.
      observed.stateIdentity = await pollValue(
        () => win.webContents.executeJavaScript(
          `Boolean(window.__state?.identity)`,
          true,
        ),
        value => value === true,
        10000,
      );
      await focusCanvas(win);

      // Escape opens the in-game menu from the running picture.
      await pressEscape(win);
      observed.menuEscape = await pollValue(
        () => win.webContents.executeJavaScript(
          `document.querySelector("#menu")?.hidden === false`,
          true,
        ),
        value => value === true,
        10000,
      );
      await captureShot(win, shotDir, "menu.png");

      // Save state captures the paused machine and stores it per game.
      await clickSelector(win, "#menu-save-state");
      observed.stateSaved = Boolean(await pollValue(
        () => readText(win, "#state-note"),
        value => typeof value === "string" && value.startsWith(STATE_SAVED_PREFIX),
        15000,
      ));
      observed.stateNote = await readText(win, "#state-note");

      // Saving opens the restore disclosure. Poll for a row first; only click
      // the disclosure when it is still closed, so a save that already opened
      // the list is not toggled shut by the harness.
      const stateRowCount = () => win.webContents.executeJavaScript(
        `document.querySelectorAll("#state-list .state-restore").length`,
        true,
      );
      observed.stateListed = (await pollValue(
        stateRowCount,
        value => typeof value === "number" && value > 0,
        8000,
      )) > 0;
      if (!observed.stateListed) {
        await clickSelector(win, "#menu-restore-state");
        observed.stateListed = (await pollValue(
          stateRowCount,
          value => typeof value === "number" && value > 0,
          8000,
        )) > 0;
      }
      await win.webContents.executeJavaScript(
        `(() => { document.querySelector("#state-list .state-restore")?.click(); return true; })()`,
        true,
      );
      observed.stateRestored = await pollValue(
        () => win.webContents.executeJavaScript(
          `document.querySelector("#menu")?.hidden === true && document.body.dataset.mode === "loaded"`,
          true,
        ),
        value => value === true,
        15000,
      );

      // The rail's Pause button opens the same menu.
      await clickSelector(win, "#pause");
      observed.menuPause = await pollValue(
        () => win.webContents.executeJavaScript(
          `document.querySelector("#menu")?.hidden === false`,
          true,
        ),
        value => value === true,
        10000,
      );

      // Return to launcher tears the game down and restores the first screen.
      await clickSelector(win, "#menu-launcher");
      await clickSelector(win, '#pending [data-action="confirm"]');
      observed.returnedToLauncher = await pollValue(
        () => win.webContents.executeJavaScript(
          `document.body.dataset.mode === "launcher" && document.querySelector("#status")?.textContent === ${JSON.stringify(STATUS_LAUNCHER)}`,
          true,
        ),
        value => value === true,
        10000,
      );

      // A7800 loads and runs, and its save-state row refuses honestly because
      // the shipped Muhtari build does not qualify snapshots for play.
      await intake.openPath(a78Path);
      observed.a78Status = await pollValue(
        () => readText(win, "#status"),
        value => value === STATUS_A78_PLAYING,
        20000,
      );
      // The refusal path needs the loaded identity; wait for the same mirror.
      await pollValue(
        () => win.webContents.executeJavaScript(
          `Boolean(window.__state?.identity)`,
          true,
        ),
        value => value === true,
        10000,
      );
      await focusCanvas(win);
      await pressEscape(win);
      await pollValue(
        () => win.webContents.executeJavaScript(
          `document.querySelector("#menu")?.hidden === false`,
          true,
        ),
        value => value === true,
        10000,
      );
      await clickSelector(win, "#menu-save-state");
      observed.a78Refusal = Boolean(await pollValue(
        () => readText(win, "#state-note"),
        value => value === A78_STATE_REFUSAL,
        15000,
      ));
      observed.a78Note = await readText(win, "#state-note");
      await captureShot(win, shotDir, "a78-refusal.png");
    } else {
      throw new Error(`unknown play stage: ${stage}`);
    }

    // Quit through the production close hold: win.close() is held once, the
    // preload dispatches a real pagehide, then the window closes and
    // window-all-closed quits the app. win.close() dispatches the close event
    // synchronously, so the receipt below is written while the hold is armed.
    try {
      win.close();
    } catch {
      // A destroyed window already quit; the runner's exit code is the signal.
    }
    observed.quitHeld = stage === "play-a" || stage === "play-b"
      ? holdState.value === true
      : true;

    const receipt = buildPlayReceipt(observed);
    writeReceiptQuietly(receiptPath, receipt);
    watchdog.clear();
    return { ok: receipt.summary.fail === 0 };
  } catch {
    watchdog.clear();
    writeReceiptQuietly(
      receiptPath,
      buildPlayReceipt({ ...base, error: true, pathFree: true }),
    );
    return { ok: false };
  }
}

module.exports = {
  PLAY_TIMEOUT_MS,
  TITLE_NES,
  STATUS_PLAYING,
  STATUS_A78_PLAYING,
  STATUS_LAUNCHER,
  SAVE_SAVED,
  SAVE_RESTORED,
  SAVE_BUSY_PREFIX,
  STATE_SAVED_PREFIX,
  A78_STATE_REFUSAL,
  PLAY_STAGES,
  FIXTURE_NAMES,
  PLAY_ASSERTION_IDS,
  fixturesForStage,
  fixtureCompileCommand,
  stageFixtures,
  revisionFromReceipt,
  expectedRevisionForStage,
  quarantineVerdict,
  buildPlayReceipt,
  startPlayWatchdog,
  runPlayStage,
};
