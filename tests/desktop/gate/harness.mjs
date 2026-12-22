// SPDX-License-Identifier: Apache-2.0
// Assemble a fused scratch Electron bundle around the staged v0.6.1 payload,
// run the gate entry, and turn the observed values into a pass/fail record.
//
//   node tests/desktop/gate/harness.mjs
//
// Fuses are flipped on the scratch copy only; node_modules/electron/dist stays
// at defaults so `electron .` keeps working for later phases.
import { execFileSync, spawn } from "node:child_process";
import fs from "node:fs";
import fsp from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createPackage } from "@electron/asar";
import { flipFuses, getCurrentFuseWire, FuseV1Options, FuseVersion } from "@electron/fuses";
import { buildFixtures } from "../../web-module/fixtures.mjs";
import { evaluateReceipt, evaluateWindowReceipt, evaluateLifecycleReceipt, evaluateOpenReceipt, evaluateArgvReceipt, evaluateLaunchReceipt, validateReceipt } from "./assertions.mjs";
import { createTracker, installProcessCleanup } from "./cleanup.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
export const REPO_ROOT = fs.realpathSync(path.resolve(HERE, "../../.."));
export const ELECTRON_APP = path.join(REPO_ROOT, "node_modules/electron/dist/Electron.app");
export const WORK_DIR = path.join(REPO_ROOT, ".local/phase25");
export const BUNDLE_DIR = path.join(WORK_DIR, "bundle/LibFuturo Desktop.app");
export const RECEIPT_PATH = path.join(WORK_DIR, "receipt.json");
export const CAPABILITIES_RECEIPT = path.join(WORK_DIR, "launch-capabilities.json");
export const RESTART_RECEIPT = path.join(WORK_DIR, "launch-restart.json");
export const ABSENCE_RECEIPT = path.join(WORK_DIR, "launch-absence.json");
export const PROFILE_BASE_A = path.join(WORK_DIR, "profile-a");
export const PROFILE_BASE_B = path.join(WORK_DIR, "profile-b");
export const PAYLOAD_DIR = path.join(WORK_DIR, "payload/player");
export const SYMLINK_ROOT = path.join(WORK_DIR, "symlink-root");
export const PROFILE_WINDOW = path.join(REPO_ROOT, ".local/phase26/profile-window");
export const WINDOW_RECEIPT = path.join(REPO_ROOT, ".local/phase26/window-receipt.json");
export const PROFILE_LIFECYCLE = path.join(REPO_ROOT, ".local/phase27/profile-lifecycle");
export const LIFECYCLE_RECEIPT = path.join(REPO_ROOT, ".local/phase27/lifecycle-receipt.json");
export const PROFILE_QUIT = path.join(REPO_ROOT, ".local/phase27/profile-quit");
export const QUIT_RECEIPT = path.join(REPO_ROOT, ".local/phase27/quit-receipt.json");
export const PROFILE_PREFS_MALFORMED = path.join(REPO_ROOT, ".local/phase27/profile-prefs-malformed");
export const PREFS_APPLY_RECEIPT = path.join(REPO_ROOT, ".local/phase27/prefs-apply-receipt.json");
export const PREFS_MALFORMED_RECEIPT = path.join(REPO_ROOT, ".local/phase27/prefs-malformed-receipt.json");
export const PROFILE_OPEN = path.join(REPO_ROOT, ".local/phase28/profile-open");
export const OPEN_RECEIPT = path.join(REPO_ROOT, ".local/phase28/open-receipt.json");
export const PROFILE_ARGV_FILE = path.join(REPO_ROOT, ".local/phase28/profile-argv-file");
export const PROFILE_ARGV_SPACE = path.join(REPO_ROOT, ".local/phase28/profile-argv-space");
export const ARGV_DIR = path.join(REPO_ROOT, ".local/phase28/argv");
export const ARGV_FILE_RECEIPT = path.join(REPO_ROOT, ".local/phase28/argv-file-receipt.json");
export const ARGV_SPACE_RECEIPT = path.join(REPO_ROOT, ".local/phase28/argv-space-receipt.json");
export const PROFILE_LAUNCH = path.join(REPO_ROOT, ".local/phase28/profile-launch");
export const LAUNCH_READY = path.join(REPO_ROOT, ".local/phase28/launch-ready.json");
export const LAUNCH_RECEIPT = path.join(REPO_ROOT, ".local/phase28/launch-receipt.json");
const ASAR_STAGING = path.join(WORK_DIR, "asar-staging");

// One tracker for the whole module. Every spawnGate child is tracked and killed
// on exit/SIGINT/SIGTERM so no --gate Electron process survives a run.
const tracker = createTracker();
installProcessCleanup(tracker);

// Every production module is packed, so a later phase's menu.cjs or
// fullscreen.cjs is included without another harness edit.
function electronModules() {
  return fs.readdirSync(path.join(REPO_ROOT, "electron"))
    .filter(name => name.endsWith(".cjs"))
    .sort();
}

// Static source claims that belong in the same open receipt as the runtime
// claims. Plain fs only: the harness stays Node-only and never imports the
// production modules it inspects.
//
// preloadHasWorkerSignal matches a real dataset.worker property access, not the
// prose literal: the preload's explanatory comment names the deadlock on
// purpose, and a naive substring search would flag the documentation instead of
// a regression.
function readOpenSources() {
  const read = name => fs.readFileSync(path.join(REPO_ROOT, "electron", name), "utf8");
  const intake = read("intake.cjs");
  const preload = read("preload.cjs");
  const main = read("main.cjs");
  return {
    intakeHasElectronImport: /require\(\s*["']electron["']\s*\)/.test(intake),
    preloadHasWorkerSignal: /\.\s*dataset\s*\??\.\s*worker\b/.test(preload),
    mainHasGlobalShortcut: /globalShortcut/.test(main),
    mainHasRecentDocument: /addRecentDocument/.test(main),
  };
}

function copyTree(source, destination) {
  execFileSync("ditto", [source, destination], { stdio: "inherit" });
}

// The gate assembles a macOS .app bundle from Electron.app, so it is macOS-only
// for now. Per-platform launch smokes are Phase 29.
function bundleBinary() {
  return path.join(BUNDLE_DIR, "Contents/MacOS/Electron");
}

function bundleResources() {
  return path.join(BUNDLE_DIR, "Contents/Resources");
}

// Scratch root for the symlink controls: one link escapes the root, one stays
// inside it. The handler must refuse both, mirroring serve.mjs.
async function prepareSymlinkRoot() {
  await fsp.rm(SYMLINK_ROOT, { recursive: true, force: true });
  await fsp.mkdir(SYMLINK_ROOT, { recursive: true });
  await fsp.writeFile(path.join(SYMLINK_ROOT, "real.mjs"), "export const value = 1;\n");
  await fsp.symlink("real.mjs", path.join(SYMLINK_ROOT, "inside.mjs"));
  await fsp.symlink("/etc/hosts", path.join(SYMLINK_ROOT, "escape.mjs"));
}

export async function assembleBundle({ payloadDir = PAYLOAD_DIR } = {}) {
  if (process.platform !== "darwin") {
    throw new Error(
      "the desktop gate currently supports macOS only (it assembles an Electron.app bundle); " +
        "per-platform launch smokes are Phase 29",
    );
  }
  if (!fs.existsSync(ELECTRON_APP)) {
    throw new Error("Electron dist is missing; run npm ci before the gate");
  }
  if (!fs.existsSync(path.join(payloadDir, "manifest.json"))) {
    throw new Error("the staged payload is missing; run scripts/stage-desktop-payload.sh first");
  }

  await fsp.rm(path.dirname(BUNDLE_DIR), { recursive: true, force: true });
  await fsp.mkdir(path.dirname(BUNDLE_DIR), { recursive: true });
  copyTree(ELECTRON_APP, BUNDLE_DIR);

  const resources = bundleResources();
  await fsp.rm(ASAR_STAGING, { recursive: true, force: true });
  await fsp.mkdir(path.join(ASAR_STAGING, "tests/desktop/gate"), { recursive: true });
  await fsp.mkdir(path.join(ASAR_STAGING, "electron"), { recursive: true });
  await fsp.writeFile(
    path.join(ASAR_STAGING, "package.json"),
    `${JSON.stringify(
      { name: "libfuturo-gate", version: "0.0.0", private: true, main: "tests/desktop/gate/main.cjs" },
      null,
      2,
    )}\n`,
  );
  for (const name of electronModules()) {
    await fsp.copyFile(path.join(REPO_ROOT, "electron", name), path.join(ASAR_STAGING, "electron", name));
  }
  await fsp.copyFile(path.join(HERE, "main.cjs"), path.join(ASAR_STAGING, "tests/desktop/gate/main.cjs"));

  const asarPath = path.join(resources, "app.asar");
  await fsp.rm(asarPath, { force: true });
  await createPackage(ASAR_STAGING, asarPath);

  await fsp.rm(path.join(resources, "player"), { recursive: true, force: true });
  copyTree(payloadDir, path.join(resources, "player"));

  // The gate-owned worker is a real file next to the payload, served through
  // the reserved route so it carries the same CSP header as the shipped worker.
  await fsp.rm(path.join(resources, "gate"), { recursive: true, force: true });
  await fsp.mkdir(path.join(resources, "gate"), { recursive: true });
  await fsp.copyFile(
    path.join(HERE, "fixtures/gate-worker.mjs"),
    path.join(resources, "gate/worker.mjs"),
  );

  const binary = bundleBinary();
  await flipFuses(binary, {
    version: FuseVersion.V1,
    resetAdHocDarwinSignature: true,
    [FuseV1Options.RunAsNode]: false,
    // NODE_OPTIONS=--require would otherwise inject code into the privileged
    // main process. CLI-inspect (index 3) stays enabled on purpose: the ROADMAP
    // records the inspector fuse as debt for this milestone (DEL-04).
    [FuseV1Options.EnableNodeOptionsEnvironmentVariable]: false,
    [FuseV1Options.GrantFileProtocolExtraPrivileges]: false,
    [FuseV1Options.OnlyLoadAppFromAsar]: true,
  });

  return { bundleDir: BUNDLE_DIR, binary, resources, asarPath };
}

export function readFuseWire(binary) {
  return getCurrentFuseWire(binary);
}

function readLaunchReceipt(receiptPath) {
  return JSON.parse(fs.readFileSync(receiptPath, "utf8"));
}

function gateEnv({ base, receiptPath, stage, fixture = "", readyPath = "" }) {
  return {
    ...process.env,
    ELECTRON_FORCE_IS_PACKAGED: "1",
    LIBFUTURO_DESKTOP_PROFILE_BASE: base,
    LIBFUTURO_GATE_RECEIPT: receiptPath,
    LIBFUTURO_GATE_STAGE: stage,
    LIBFUTURO_GATE_FIXTURE: fixture,
    // The launch stage's second pre-ready path: the Atari 7800 fixture next to
    // the NES fixture. Empty when there is no fixture.
    LIBFUTURO_GATE_FIXTURE_A78: fixture ? path.join(path.dirname(fixture), "input.a78") : "",
    LIBFUTURO_GATE_READY: readyPath,
    LIBFUTURO_GATE_WORKER: path.join(bundleResources(), "gate", "worker.mjs"),
    LIBFUTURO_GATE_SYMLINK_ROOT: SYMLINK_ROOT,
  };
}

export function spawnGate({ binary, stage, base, receiptPath, fixture = "", readyPath = "", args = ["--gate"] }) {
  const child = spawn(binary, args, {
    cwd: REPO_ROOT,
    env: gateEnv({ base, receiptPath, stage, fixture, readyPath }),
    stdio: ["ignore", "pipe", "pipe"],
  });
  // Track at spawn time, before any await: a SIGINT/SIGTERM arriving during
  // setup must still see and kill this child.
  tracker.track(child);
  let stdout = "";
  let stderr = "";
  child.stdout.on("data", chunk => {
    stdout += chunk;
  });
  child.stderr.on("data", chunk => {
    stderr += chunk;
  });
  const done = new Promise((resolve, reject) => {
    child.on("error", reject);
    child.on("close", code => resolve({ code, stdout, stderr }));
  });
  return { child, done };
}

async function waitForFile(file, timeoutMs, label) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    if (fs.existsSync(file)) return;
    await new Promise(resolve => setTimeout(resolve, 50));
  }
  throw new Error(`timed out waiting for ${label}`);
}

async function runToCompletion({ binary, stage, base, receiptPath, fixture = "", readyPath = "", args = ["--gate"], timeoutMs = 90000 }) {
  const { child, done } = spawnGate({ binary, stage, base, receiptPath, fixture, readyPath, args });
  const timer = setTimeout(() => {
    try {
      process.kill(child.pid, "SIGKILL");
    } catch {
      // Already gone.
    }
  }, timeoutMs);
  const result = await done;
  clearTimeout(timer);
  if (result.code !== 0) {
    throw new Error(`${stage} launch exited ${result.code}: ${result.stderr.trim()}`);
  }
  if (!fs.existsSync(receiptPath)) {
    throw new Error(`${stage} launch wrote no receipt: ${result.stderr.trim()}`);
  }
  return result;
}

// Await a spawned child's exit with a deadline. A hang must fail the gate, not
// block it: on timeout, SIGKILL the child (the tracker also sweeps it) and
// reject. Used for the waits that are not already bounded by runToCompletion.
function awaitExit({ child, done }, timeoutMs, label) {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => {
      try {
        process.kill(child.pid, "SIGKILL");
      } catch {
        // Already gone.
      }
      reject(new Error(`${label} did not exit within ${timeoutMs} ms`));
    }, timeoutMs);
    done.then(
      result => {
        clearTimeout(timer);
        resolve(result);
      },
      error => {
        clearTimeout(timer);
        reject(error);
      },
    );
  });
}

export function runLockProbe({ binary, base, timeoutMs = 30000 }) {
  return new Promise((resolve, reject) => {
    // --gate is required so the gate-only profile base is honoured; without it
    // the probe would read the real appData profile.
    const child = spawn(binary, ["--gate", "--lock-probe"], {
      cwd: REPO_ROOT,
      env: gateEnv({ base, receiptPath: path.join(WORK_DIR, "lock-probe.json"), stage: "lock-probe" }),
      stdio: ["ignore", "pipe", "pipe"],
    });
    // Track at spawn time so a SIGINT/SIGTERM during the probe kills it; the
    // probe is not otherwise reachable by the harness cleanup.
    tracker.track(child);
    let stdout = "";
    let stderr = "";
    let settled = false;
    let timedOut = false;
    const finish = (fn, value) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      fn(value);
    };
    const timer = setTimeout(() => {
      timedOut = true;
      try {
        process.kill(child.pid, "SIGKILL");
      } catch {
        // Already gone.
      }
    }, timeoutMs);
    child.stdout.on("data", chunk => {
      stdout += chunk;
    });
    child.stderr.on("data", chunk => {
      stderr += chunk;
    });
    child.on("error", error => finish(reject, error));
    child.on("close", code => {
      // On timeout the SIGKILL above is what makes `close` fire; reject only
      // after the child is reaped so no probe survives the harness.
      if (timedOut) {
        finish(reject, new Error("the lock probe timed out"));
        return;
      }
      const match = stdout.match(/LOCK_PROBE (true|false)/);
      if (!match) {
        finish(reject, new Error(`the lock probe printed no result (exit ${code}): ${stderr.trim()}`));
        return;
      }
      finish(resolve, match[1] === "true");
    });
  });
}

export async function runGateSuite({ payloadDir = PAYLOAD_DIR } = {}) {
  const { binary } = await assembleBundle({ payloadDir });
  await prepareSymlinkRoot();
  const fuseWire = await readFuseWire(binary);
  const fixtures = buildFixtures();

  await fsp.rm(PROFILE_BASE_A, { recursive: true, force: true });
  await fsp.rm(PROFILE_BASE_B, { recursive: true, force: true });
  for (const file of [CAPABILITIES_RECEIPT, RESTART_RECEIPT, ABSENCE_RECEIPT, RECEIPT_PATH]) {
    await fsp.rm(file, { force: true });
  }

  // Launch 1 stays alive holding the single-instance lock while the harness
  // probes a same-profile and a different-profile launch.
  const first = spawnGate({
    binary,
    stage: "capabilities",
    base: PROFILE_BASE_A,
    receiptPath: CAPABILITIES_RECEIPT,
    fixture: fixtures.nesInput,
  });
  // Fail fast with the child's stderr instead of waiting out the receipt timeout
  // when the launch crashes before writing one.
  const firstExited = first.done.then(result => {
    if (!fs.existsSync(CAPABILITIES_RECEIPT)) {
      throw new Error(
        `capabilities launch exited ${result.code} without a receipt: ${result.stderr.trim()}`,
      );
    }
    return result;
  });
  await Promise.race([
    waitForFile(CAPABILITIES_RECEIPT, 120000, "the capabilities receipt"),
    firstExited,
  ]);
  const sameProfile = await runLockProbe({ binary, base: PROFILE_BASE_A });
  const differentProfile = await runLockProbe({ binary, base: PROFILE_BASE_B });
  await tracker.killAll();
  const firstResult = await first.done;
  if (tracker.size() !== 0) throw new Error("the gate tracker still owns a child after killAll");
  const capabilities = readLaunchReceipt(CAPABILITIES_RECEIPT);

  // Launch 2 reads the sentinel launch 1 wrote on the same profile.
  const secondResult = await runToCompletion({
    binary,
    stage: "restart",
    base: PROFILE_BASE_A,
    receiptPath: RESTART_RECEIPT,
  });
  const restart = readLaunchReceipt(RESTART_RECEIPT);

  // Launch 3 reads the same key on a different profile: absence.
  const thirdResult = await runToCompletion({
    binary,
    stage: "absence",
    base: PROFILE_BASE_B,
    receiptPath: ABSENCE_RECEIPT,
  });
  const absence = readLaunchReceipt(ABSENCE_RECEIPT);

  const receipt = evaluateReceipt({
    capabilities,
    restart,
    absence,
    fuseWire,
    expectedBase: PROFILE_BASE_A,
    absenceBase: PROFILE_BASE_B,
    singleInstance: { sameProfile, differentProfile },
    zeroNetwork: capabilities.gate?.zeroNetwork,
  });
  const validation = validateReceipt(receipt);
  if (!validation.ok) throw new Error(`invalid receipt: ${validation.errors.join("; ")}`);
  fs.writeFileSync(RECEIPT_PATH, `${JSON.stringify(receipt, null, 2)}\n`);
  return { receipt, results: [firstResult, secondResult, thirdResult], fuseWire };
}

/**
 * Run only the window stage. The gate child writes the raw receipt and exits;
 * we terminate only that child by pid, then evaluate and rewrite the receipt.
 * `binary` reuses an already-assembled bundle (the `--all` path assembles once).
 */
export async function runWindowSuite({ payloadDir = PAYLOAD_DIR, binary = null } = {}) {
  const assembled = binary === null ? await assembleBundle({ payloadDir }) : null;
  const target = binary ?? assembled.binary;
  const fuseWire = await readFuseWire(target);
  const fixtures = buildFixtures();

  await fsp.rm(PROFILE_WINDOW, { recursive: true, force: true });
  await fsp.rm(WINDOW_RECEIPT, { force: true });

  const run = spawnGate({
    binary: target,
    stage: "window",
    base: PROFILE_WINDOW,
    receiptPath: WINDOW_RECEIPT,
    fixture: fixtures.nesInput,
  });
  const exited = run.done.then(result => {
    if (!fs.existsSync(WINDOW_RECEIPT)) {
      throw new Error(
        `window launch exited ${result.code} without a receipt: ${result.stderr.trim()}`,
      );
    }
    return result;
  });
  await Promise.race([waitForFile(WINDOW_RECEIPT, 120000, "the window receipt"), exited]);
  await tracker.killAll();
  if (tracker.size() !== 0) throw new Error("the gate tracker still owns a child after killAll");

  const observed = readLaunchReceipt(WINDOW_RECEIPT);
  const receipt = evaluateWindowReceipt({
    window: observed.window,
    fuseWire,
    electron: observed.electron,
    userData: observed.userData,
    sessionData: observed.sessionData,
  });
  const validation = validateReceipt(receipt);
  if (!validation.ok) throw new Error(`invalid receipt: ${validation.errors.join("; ")}`);
  fs.writeFileSync(WINDOW_RECEIPT, `${JSON.stringify(receipt, null, 2)}\n`);
  return { receipt, fuseWire };
}

/**
 * Run only the hidden open stage (OPEN-01). It composes the production intake,
 * dialog wrapper and menu item with a stub dialog; no window is shown. The
 * child writes the raw receipt and exits; terminate only that child by pid.
 */
export async function runOpenSuite({ payloadDir = PAYLOAD_DIR, binary = null } = {}) {
  const assembled = binary === null ? await assembleBundle({ payloadDir }) : null;
  const target = binary ?? assembled.binary;
  const fuseWire = await readFuseWire(target);
  const fixtures = buildFixtures();

  await fsp.rm(PROFILE_OPEN, { recursive: true, force: true });
  await fsp.rm(OPEN_RECEIPT, { force: true });

  const run = spawnGate({
    binary: target,
    stage: "open",
    base: PROFILE_OPEN,
    receiptPath: OPEN_RECEIPT,
    fixture: fixtures.nesInput,
  });
  const exited = run.done.then(result => {
    if (!fs.existsSync(OPEN_RECEIPT)) {
      throw new Error(
        `open launch exited ${result.code} without a receipt: ${result.stderr.trim()}`,
      );
    }
    return result;
  });
  await Promise.race([waitForFile(OPEN_RECEIPT, 120000, "the open receipt"), exited]);
  await tracker.killAll();
  if (tracker.size() !== 0) throw new Error("the gate tracker still owns a child after killAll");

  const observed = readLaunchReceipt(OPEN_RECEIPT);
  const receipt = evaluateOpenReceipt({
    open: observed.open,
    sources: readOpenSources(),
    electron: observed.electron,
    userData: observed.userData,
    sessionData: observed.sessionData,
  });
  const validation = validateReceipt(receipt);
  if (!validation.ok) throw new Error(`invalid receipt: ${validation.errors.join("; ")}`);
  fs.writeFileSync(OPEN_RECEIPT, `${JSON.stringify(receipt, null, 2)}\n`);
  return { receipt, fuseWire };
}


/**
 * Run only the hidden argv stage (OPEN-04). Two launches: a plain fixture and a
 * fixture whose name contains a space, each passed as a single argv element.
 * No window is shown.
 */
export async function runArgvSuite({ payloadDir = PAYLOAD_DIR, binary = null } = {}) {
  const assembled = binary === null ? await assembleBundle({ payloadDir }) : null;
  const target = binary ?? assembled.binary;
  const fuseWire = await readFuseWire(target);
  const fixtures = buildFixtures();

  await fsp.rm(ARGV_DIR, { recursive: true, force: true });
  await fsp.mkdir(ARGV_DIR, { recursive: true });
  const plain = path.join(ARGV_DIR, "input.nes");
  const spaced = path.join(ARGV_DIR, "my game.nes");
  await fsp.copyFile(fixtures.nesInput, plain);
  await fsp.copyFile(fixtures.nesInput, spaced);

  const rows = [
    { kind: "argv-file", base: PROFILE_ARGV_FILE, receipt: ARGV_FILE_RECEIPT, file: plain, expectedBasename: "input.nes" },
    { kind: "argv-space", base: PROFILE_ARGV_SPACE, receipt: ARGV_SPACE_RECEIPT, file: spaced, expectedBasename: "my game.nes" },
  ];
  const receipts = [];
  for (const row of rows) {
    await fsp.rm(row.base, { recursive: true, force: true });
    await fsp.rm(row.receipt, { force: true });
    await runToCompletion({
      binary: target,
      stage: "argv",
      base: row.base,
      receiptPath: row.receipt,
      fixture: row.file,
      args: ["--gate", row.file],
    });
    const observed = readLaunchReceipt(row.receipt);
    const receipt = evaluateArgvReceipt({
      argv: observed.argv,
      kind: row.kind,
      expectedBasename: row.expectedBasename,
      electron: observed.electron,
      userData: observed.userData,
      sessionData: observed.sessionData,
    });
    const validation = validateReceipt(receipt);
    if (!validation.ok) throw new Error(`invalid ${row.kind} receipt: ${validation.errors.join("; ")}`);
    fs.writeFileSync(row.receipt, `${JSON.stringify(receipt, null, 2)}\n`);
    receipts.push(receipt);
  }
  if (tracker.size() !== 0) throw new Error("the gate tracker still owns a child after the argv runs");
  return { receipts, fuseWire };
}

function parseSecondExit(result) {
  const match = result.stdout.match(/SECOND_INSTANCE_EXIT lock=(\w+) ready=(\w+) windows=(\d+) file=(\w+)/);
  if (!match) {
    throw new Error(
      `the second launch printed no marker (exit ${result.code}): ${result.stdout.trim()} ${result.stderr.trim()}`,
    );
  }
  return {
    lock: match[1] === "true",
    ready: match[2] === "true",
    windows: Number(match[3]),
    file: match[4] === "true",
  };
}

/**
 * Run only the hidden launch stage (OPEN-02/OPEN-03). The primary stays alive
 * holding the lock after writing its readiness marker; a real second process
 * (the same bundle, same profile base, the fixture as an argv element) fails
 * the lock, prints its marker and exits. The primary then records the forwarded
 * file, the focus count and the final window count and writes its receipt.
 */
export async function runLaunchSuite({ payloadDir = PAYLOAD_DIR, binary = null } = {}) {
  const assembled = binary === null ? await assembleBundle({ payloadDir }) : null;
  const target = binary ?? assembled.binary;
  const fuseWire = await readFuseWire(target);
  const fixtures = buildFixtures();

  await fsp.rm(PROFILE_LAUNCH, { recursive: true, force: true });
  await fsp.rm(LAUNCH_READY, { force: true });
  await fsp.rm(LAUNCH_RECEIPT, { force: true });

  const primary = spawnGate({
    binary: target,
    stage: "launch",
    base: PROFILE_LAUNCH,
    receiptPath: LAUNCH_RECEIPT,
    fixture: fixtures.nesInput,
    readyPath: LAUNCH_READY,
  });
  const primaryExited = primary.done.then(result => {
    if (!fs.existsSync(LAUNCH_READY)) {
      throw new Error(`the launch primary exited ${result.code} before readiness: ${result.stderr.trim()}`);
    }
    return result;
  });
  await Promise.race([
    waitForFile(LAUNCH_READY, 120000, "the launch readiness marker"),
    primaryExited,
  ]);

  // The primary is alive holding the lock; spawn the real second process.
  const second = spawnGate({
    binary: target,
    stage: "launch",
    base: PROFILE_LAUNCH,
    receiptPath: LAUNCH_RECEIPT,
    fixture: fixtures.nesInput,
    readyPath: LAUNCH_READY,
    args: ["--gate", fixtures.nesInput],
  });
  const secondResult = await awaitExit(second, 30000, "the second launch");
  if (secondResult.code !== 0) {
    throw new Error(`the second launch exited ${secondResult.code}: ${secondResult.stderr.trim()}`);
  }
  const marker = parseSecondExit(secondResult);

  const receiptExited = primary.done.then(result => {
    if (!fs.existsSync(LAUNCH_RECEIPT)) {
      throw new Error(`the launch primary exited ${result.code} without a receipt: ${result.stderr.trim()}`);
    }
    return result;
  });
  await Promise.race([waitForFile(LAUNCH_RECEIPT, 60000, "the launch receipt"), receiptExited]);
  await tracker.killAll();
  if (tracker.size() !== 0) throw new Error("the gate tracker still owns a child after the launch run");

  const observed = readLaunchReceipt(LAUNCH_RECEIPT);
  const receipt = evaluateLaunchReceipt({
    launch: { ...observed.launch, secondExit: { code: secondResult.code, marker } },
    electron: observed.electron,
    userData: observed.userData,
    sessionData: observed.sessionData,
  });
  const validation = validateReceipt(receipt);
  if (!validation.ok) throw new Error(`invalid receipt: ${validation.errors.join("; ")}`);
  fs.writeFileSync(LAUNCH_RECEIPT, `${JSON.stringify(receipt, null, 2)}\n`);
  return { receipt, fuseWire };
}


/**
 * Run only the hidden lifecycle stage (WIN-07). It opens no visible window: the
 * notices window is constructed with show:false and every player window is
 * hidden. Terminate only the stage child, by pid.
 */
export async function runLifecycleSuite({ payloadDir = PAYLOAD_DIR, binary = null } = {}) {
  const assembled = binary === null ? await assembleBundle({ payloadDir }) : null;
  const target = binary ?? assembled.binary;
  const fuseWire = await readFuseWire(target);
  const fixtures = buildFixtures();

  await fsp.rm(PROFILE_LIFECYCLE, { recursive: true, force: true });
  await fsp.rm(LIFECYCLE_RECEIPT, { force: true });

  const run = spawnGate({
    binary: target,
    stage: "lifecycle",
    base: PROFILE_LIFECYCLE,
    receiptPath: LIFECYCLE_RECEIPT,
    // The 27-01 notices steps needed no fixture; every 27-02 close step does.
    fixture: fixtures.battery,
  });
  const exited = run.done.then(result => {
    if (!fs.existsSync(LIFECYCLE_RECEIPT)) {
      throw new Error(
        `lifecycle launch exited ${result.code} without a receipt: ${result.stderr.trim()}`,
      );
    }
    return result;
  });
  await Promise.race([waitForFile(LIFECYCLE_RECEIPT, 120000, "the lifecycle receipt"), exited]);
  try {
    process.kill(run.child.pid, "SIGTERM");
  } catch {
    // Already exited after writing the receipt.
  }
  await awaitExit(run, 15000, "the lifecycle stage after SIGTERM");
  if (tracker.size() !== 0) throw new Error("the gate tracker still owns a child after the lifecycle run");

  // The quit stage is a separate launch: it drives the real app.quit() path and
  // writes its receipt on will-quit, so the lifecycle stage stays alive.
  await fsp.rm(PROFILE_QUIT, { recursive: true, force: true });
  await fsp.rm(QUIT_RECEIPT, { force: true });
  await runToCompletion({
    binary: target,
    stage: "quit",
    base: PROFILE_QUIT,
    receiptPath: QUIT_RECEIPT,
    fixture: fixtures.battery,
  });
  if (tracker.size() !== 0) throw new Error("the gate tracker still owns a child after the quit run");

  // prefs-apply runs on the same profile as the lifecycle stage, so it reads the
  // file the prefs-write step wrote. prefs-malformed runs on a fresh profile;
  // its stage writes the malformed file before the window exists.
  await fsp.rm(PREFS_APPLY_RECEIPT, { force: true });
  await runToCompletion({
    binary: target,
    stage: "prefs-apply",
    base: PROFILE_LIFECYCLE,
    receiptPath: PREFS_APPLY_RECEIPT,
    fixture: fixtures.battery,
  });
  if (tracker.size() !== 0) {
    throw new Error("the gate tracker still owns a child after the prefs-apply run");
  }

  await fsp.rm(PROFILE_PREFS_MALFORMED, { recursive: true, force: true });
  await fsp.rm(PREFS_MALFORMED_RECEIPT, { force: true });
  await runToCompletion({
    binary: target,
    stage: "prefs-malformed",
    base: PROFILE_PREFS_MALFORMED,
    receiptPath: PREFS_MALFORMED_RECEIPT,
    fixture: fixtures.battery,
  });
  if (tracker.size() !== 0) {
    throw new Error("the gate tracker still owns a child after the prefs-malformed run");
  }

  const observed = readLaunchReceipt(LIFECYCLE_RECEIPT);
  const quitObserved = readLaunchReceipt(QUIT_RECEIPT);
  const prefsApplyObserved = readLaunchReceipt(PREFS_APPLY_RECEIPT);
  const prefsMalformedObserved = readLaunchReceipt(PREFS_MALFORMED_RECEIPT);
  // Scoped to the lifecycle module: main.cjs's startup error path legitimately
  // uses the forced-exit call, so the shared source guard cannot forbid it.
  const lifecycleSource = fs.readFileSync(path.join(REPO_ROOT, "electron/lifecycle.cjs"), "utf8");
  const sourcesLifecycleForcedExit = /app\.exit\s*\(/.test(lifecycleSource);
  const receipt = evaluateLifecycleReceipt({
    lifecycle: observed.lifecycle,
    quit: quitObserved.lifecycle,
    prefsApply: prefsApplyObserved.prefsApply,
    prefsMalformed: prefsMalformedObserved.prefsMalformed,
    sourcesLifecycleForcedExit,
    electron: observed.electron,
    userData: observed.userData,
    sessionData: observed.sessionData,
  });
  const validation = validateReceipt(receipt);
  if (!validation.ok) throw new Error(`invalid receipt: ${validation.errors.join("; ")}`);
  fs.writeFileSync(LIFECYCLE_RECEIPT, `${JSON.stringify(receipt, null, 2)}\n`);
  return { receipt, fuseWire };
}

function printReceipt(receipt) {
  for (const assertion of receipt.assertions) {
    process.stdout.write(`${assertion.status === "pass" ? "ok" : "not ok"} ${assertion.id}\n`);
  }
  process.stdout.write(`Gate: ${receipt.summary.pass} passed, ${receipt.summary.fail} failed\n`);
}

async function main() {
  if (process.argv.includes("--window-only")) {
    const { receipt } = await runWindowSuite();
    printReceipt(receipt);
    process.exit(receipt.summary.fail > 0 ? 1 : 0);
    return;
  }
  if (process.argv.includes("--lifecycle-only")) {
    const { receipt } = await runLifecycleSuite();
    printReceipt(receipt);
    process.exit(receipt.summary.fail > 0 ? 1 : 0);
    return;
  }
  if (process.argv.includes("--open-only")) {
    const { receipt } = await runOpenSuite();
    printReceipt(receipt);
    process.exit(receipt.summary.fail > 0 ? 1 : 0);
    return;
  }
  if (process.argv.includes("--argv-only")) {
    const { receipts } = await runArgvSuite();
    for (const receipt of receipts) printReceipt(receipt);
    process.exit(receipts.some(receipt => receipt.summary.fail > 0) ? 1 : 0);
    return;
  }
  if (process.argv.includes("--launch-only")) {
    const { receipt } = await runLaunchSuite();
    printReceipt(receipt);
    process.exit(receipt.summary.fail > 0 ? 1 : 0);
    return;
  }
  if (process.argv.includes("--all")) {
    // Assemble once, then run the hidden lifecycle, open, argv and launch stages
    // before the window stage, whose one visible fullscreen transition stays last.
    const { binary } = await assembleBundle();
    const lifecycle = await runLifecycleSuite({ binary });
    const open = await runOpenSuite({ binary });
    const argv = await runArgvSuite({ binary });
    const launch = await runLaunchSuite({ binary });
    const window = await runWindowSuite({ binary });
    printReceipt(lifecycle.receipt);
    printReceipt(open.receipt);
    for (const receipt of argv.receipts) printReceipt(receipt);
    printReceipt(launch.receipt);
    printReceipt(window.receipt);
    const argvFailed = argv.receipts.reduce((sum, receipt) => sum + receipt.summary.fail, 0);
    const failed = lifecycle.receipt.summary.fail +
      open.receipt.summary.fail +
      argvFailed +
      launch.receipt.summary.fail +
      window.receipt.summary.fail;
    process.exit(failed > 0 ? 1 : 0);
  }
  const { receipt, results } = await runGateSuite();
  for (const assertion of receipt.assertions) {
    process.stdout.write(`${assertion.status === "pass" ? "ok" : "not ok"} ${assertion.id}\n`);
  }
  process.stdout.write(
    `Gate: ${receipt.summary.pass} passed, ${receipt.summary.fail} failed\n`,
  );
  const failed = receipt.summary.fail > 0;
  if (failed) {
    const stderr = results.map(result => result.stderr.trim()).filter(Boolean).join("\n");
    if (stderr.length > 0) process.stderr.write(`${stderr}\n`);
  }
  process.exit(failed ? 1 : 0);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(error => {
    process.stderr.write(`${error?.stack ?? error}\n`);
    process.exit(1);
  });
}
