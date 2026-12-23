#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// Launch a packaged FuturoPlayer binary in its hidden --smoke mode, wait
// for a receipt, and validate it. Exit 0 only when the receipt exists, parses,
// validates, every assertion is `pass`, and the raw text carries no absolute
// path. The app and the runner share one validator, so they cannot drift.
//
//   node scripts/run-desktop-smoke.mjs --app <binary> --receipt <path>
//     [--profile <dir>] [--timeout <ms>]
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { SMOKE_TIMEOUT_MS, validateSmokeReceipt, receiptTextIsPathFree } from "../electron/smoke.cjs";
import {
  PLAY_TIMEOUT_MS,
  PLAY_STAGES,
  fixturesForStage,
  stageFixtures,
  revisionFromReceipt,
  expectedRevisionForStage,
} from "../electron/play-smoke.cjs";
import { profilePaths } from "../electron/identity.cjs";

const EXIT_GRACE_MS = 10000;
const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const ROOT_DIR = path.resolve(SCRIPT_DIR, "..");
const INSTALL_SCRIPT = path.join(SCRIPT_DIR, "install-desktop-app.sh");

/** The argv the app receives for a smoke launch, in order. */
export function smokeArgs({ receipt, profile, stage = "boot", expectRevision = null, shotDir = null }) {
  const args = ["--smoke", "--stage", stage, "--smoke-receipt", receipt, "--smoke-profile", profile];
  // The play-b/play-version cross-receipt link: a UUID, never a path.
  if (typeof expectRevision === "string" && expectRevision.length > 0) {
    args.push("--smoke-expect-revision", expectRevision);
  }
  // Evidence screenshots for the QoL stage. The directory is a harness input;
  // no path is ever written into the receipt.
  if (typeof shotDir === "string" && shotDir.length > 0) {
    args.push("--smoke-shot-dir", shotDir);
  }
  return args;
}

/** Canonical platform names: the CLI uses macos/windows/linux. */
export function normalizePlatform(platform = process.platform) {
  if (platform === "darwin" || platform === "macos") return "macos";
  if (platform === "win32" || platform === "windows") return "windows";
  if (platform === "linux") return "linux";
  return platform;
}

function platformExtension(platform) {
  switch (normalizePlatform(platform)) {
    case "macos":
      return ".dmg";
    case "windows":
      return ".exe";
    case "linux":
      return ".deb";
    default:
      throw new Error(`unsupported platform: ${platform}`);
  }
}

function globMatches(pattern, name) {
  const parts = pattern.split("*");
  if (parts.length === 1) return pattern === name;
  if (!name.startsWith(parts[0]) || !name.endsWith(parts[parts.length - 1])) return false;
  let index = parts[0].length;
  for (const part of parts.slice(1, -1)) {
    const found = name.indexOf(part, index);
    if (found === -1) return false;
    index = found + part.length;
  }
  return true;
}

/**
 * Turn a matrix artifact glob (or an explicit path) into exactly one artifact.
 * A missing or ambiguous match is an error that lists what was found, so a
 * stale artifact in desktop-dist cannot be mistaken for the one this row built.
 */
export function resolveArtifact({
  artifact = null,
  platform = process.platform,
  dir = "desktop-dist",
  readdir = fs.readdirSync,
  exists = fs.existsSync,
} = {}) {
  const list = searchDir => {
    try {
      return readdir(searchDir);
    } catch {
      return [];
    }
  };

  if (artifact) {
    if (!artifact.includes("*") && exists(artifact)) return artifact;
    if (artifact.includes("*")) {
      const pattern = path.basename(artifact);
      const searchDir = path.dirname(artifact) === "." ? dir : path.dirname(artifact);
      const listing = list(searchDir);
      const matches = listing.filter(name => globMatches(pattern, name));
      if (matches.length === 1) return path.join(searchDir, matches[0]);
      throw new Error(
        `expected exactly one artifact matching ${pattern} in ${searchDir}, found ${matches.length}: ${listing.join(", ") || "(empty)"}`,
      );
    }
    throw new Error(`the artifact is missing: ${artifact}`);
  }

  const extension = platformExtension(platform);
  const listing = list(dir);
  const matches = listing.filter(name => name.toLowerCase().endsWith(extension));
  if (matches.length === 1) return path.join(dir, matches[0]);
  throw new Error(
    `expected exactly one ${extension} artifact in ${dir}, found ${matches.length}: ${listing.join(", ") || "(empty)"}`,
  );
}

/**
 * The one-click NSIS install directory is the sanitized package name, not the
 * product name, so the exe is found by search under %LOCALAPPDATA%\Programs.
 */
export function locateWindowsExecutable({
  localAppData = process.env.LOCALAPPDATA,
  exists = fs.existsSync,
  readdir = fs.readdirSync,
} = {}) {
  const root = path.join(localAppData ?? "", "Programs");
  if (!exists(root)) throw new Error(`no Programs directory under ${root}`);
  const stack = [root];
  while (stack.length > 0) {
    const current = stack.pop();
    let names;
    try {
      names = readdir(current);
    } catch {
      continue;
    }
    for (const name of names) {
      if (name === "FuturoPlayer.exe") return path.join(current, name);
      const full = path.join(current, name);
      if (exists(full)) stack.push(full);
    }
  }
  throw new Error(`FuturoPlayer.exe was not found under ${root}`);
}

/** Resolve symlinks when the path exists; otherwise normalize lexically. */
function realPathOrResolved(target) {
  try {
    return fs.realpathSync(target);
  } catch {
    return path.resolve(target);
  }
}

/**
 * The argv for the install step. macOS installs beside the native player with
 * the shell installer; Windows runs the NSIS installer silently (/S); Linux
 * installs the deb with --no-install-recommends (the deb Recommends
 * libappindicator3-1, which Ubuntu 24.04 replaced). The native player's own
 * path is refused on macOS, so both this builder and the shell installer
 * enforce the same separation rule.
 */
export function installCommand({ platform, artifact, home, destination }) {
  if (typeof artifact !== "string" || artifact.length === 0) {
    throw new Error("installCommand needs an artifact");
  }
  const canonical = normalizePlatform(platform);
  if (canonical === "windows") return [artifact, "/S"];
  if (canonical === "linux") {
    // apt treats a bare relative path as a package/release pair ("Unable to
    // locate package desktop-dist"), so a local deb must start with ./ or /.
    const local =
      artifact.startsWith("/") || artifact.startsWith("./") ? artifact : `./${artifact}`;
    return ["sudo", "apt-get", "install", "-y", "--no-install-recommends", local];
  }
  const base = home ?? os.homedir();
  const resolvedDestination = destination ?? path.join(base, "Applications", "FuturoPlayer.app");
  const native = path.join(base, "Applications", "LibFuturo.app");
  if (path.resolve(resolvedDestination) === path.resolve(native)) {
    throw new Error("refusing to install over the native player at ~/Applications/LibFuturo.app");
  }
  // The source bundle and the destination must be different physical paths:
  // installing the already-installed app over itself would rm -rf the source
  // and leave ditto with nothing to copy, deleting the installed app.
  if (realPathOrResolved(artifact) === realPathOrResolved(resolvedDestination)) {
    throw new Error("refusing to install the app over itself");
  }
  const isDmg = artifact.toLowerCase().endsWith(".dmg");
  return [INSTALL_SCRIPT, isDmg ? "--dmg" : "--app", artifact, "--dest", resolvedDestination];
}

/**
 * The argv for the launch step. Linux runs under xvfb-run with no
 * sandbox-disable switch; when the AppArmor profile cannot load in CI, the
 * documented CI-only chrome-sandbox SUID fallback is the alternative.
 */
export function launchCommand({ platform, binary, receipt, profile, stage = "boot", expectRevision = null, shotDir = null }) {
  const canonical = normalizePlatform(platform);
  const args = smokeArgs({ receipt, profile, stage, expectRevision, shotDir });
  if (canonical === "linux") {
    return ["xvfb-run", "-a", binary ?? "/opt/FuturoPlayer/futuroplayer", ...args];
  }
  if (typeof binary !== "string" || binary.length === 0) {
    throw new Error("launchCommand needs a binary");
  }
  return [binary, ...args];
}

/**
 * True when a receipt text carries no home directory or file: URL. This is the
 * one implementation, imported from electron/smoke.cjs so the app and the runner
 * cannot drift (WR-06, IN-04).
 */
export const receiptIsPathFree = receiptTextIsPathFree;

/** The app's default appData base on this platform, before the frozen dir. */
export function defaultProfileBase({ platform = process.platform, home = os.homedir(), env = process.env } = {}) {
  const canonical = normalizePlatform(platform);
  if (canonical === "macos") return path.join(home, "Library", "Application Support");
  if (canonical === "windows") return env.APPDATA ?? path.join(home, "AppData", "Roaming");
  return env.XDG_CONFIG_HOME ?? path.join(home, ".config");
}

/**
 * Refuse an explicit --profile that would write into the real FuturoPlayer
 * profile (T-30-01): the app's default appData base, its frozen `LibFuturo Desktop`
 * directory, or that directory's `session` child. Any other profile must live
 * under the OS temp directory unless the caller passes
 * --allow-profile-outside-temp. The runner never deletes an explicit profile, so
 * a refusal keeps a mistake from staging fixtures into the user's real saves.
 */
export function assertSafeProfile({
  profile,
  platform = process.platform,
  home = os.homedir(),
  env = process.env,
  tempRoot = os.tmpdir(),
  allowOutsideTemp = false,
} = {}) {
  const resolved = path.resolve(profile);
  const base = path.resolve(defaultProfileBase({ platform, home, env }));
  const userData = path.join(base, "LibFuturo Desktop");
  const realProfilePaths = [base, userData, path.join(userData, "session")];
  if (realProfilePaths.some(candidate => path.resolve(candidate) === resolved)) {
    throw new Error(`refusing --profile ${resolved}: it is the real FuturoPlayer profile`);
  }
  const temp = path.resolve(tempRoot);
  const underTemp = resolved === temp || resolved.startsWith(temp + path.sep);
  if (!underTemp && allowOutsideTemp !== true) {
    throw new Error(
      `refusing --profile ${resolved}: an explicit profile outside ${temp} needs --allow-profile-outside-temp`,
    );
  }
  return resolved;
}

function usage() {
  process.stderr.write(
    "usage: run-desktop-smoke.mjs --receipt <path> [--app <binary> | --artifact <path-or-glob>]\n" +
      "         [--platform macos|windows|linux] [--artifact-dir <dir>] [--profile <dir>] [--timeout <ms>]\n" +
      "         [--stage boot|play-a|play-b|play-version|play-qol] [--play] [--receipt-dir <dir>]\n" +
      "         [--shot-dir <dir>] [--install|--skip-install] [--dmg <path>] [--print-plan]\n" +
      "         [--allow-profile-outside-temp]\n",
  );
}

/**
 * The stages a run executes. --play with no explicit stage is the two-launch
 * sequence on one profile; an explicit --stage runs just that stage.
 */
export function playStagesFor({ play = false, stage = "boot", stageExplicit = false } = {}) {
  if (!play) return [stage];
  if (stageExplicit) return [stage];
  return ["play-a", "play-b"];
}

/**
 * The receipt path for one stage. --receipt-dir writes <dir>/<stage>.json so a
 * two-launch run never overwrites its own evidence; a single-stage run may use
 * --receipt instead.
 */
export function stageReceiptPath({ receiptDir = null, receipt = null, stage, multi = false } = {}) {
  if (receiptDir) return path.join(path.resolve(receiptDir), `${stage}.json`);
  if (multi) throw new Error("--play needs --receipt-dir so each stage writes its own receipt");
  if (!receipt) throw new Error("a receipt path is required: pass --receipt or --receipt-dir");
  return path.resolve(receipt);
}

function parseArgs(argv) {
  const args = {
    app: null,
    receipt: null,
    receiptDir: null,
    profile: null,
    timeout: SMOKE_TIMEOUT_MS,
    timeoutExplicit: false,
    install: false,
    skipInstall: false,
    dmg: null,
    platform: null,
    artifact: null,
    artifactDir: "desktop-dist",
    stage: "boot",
    stageExplicit: false,
    shotDir: null,
    play: false,
    printPlan: false,
    allowProfileOutsideTemp: false,
  };
  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    if (flag === "--install") {
      args.install = true;
      continue;
    }
    if (flag === "--skip-install") {
      args.skipInstall = true;
      continue;
    }
    if (flag === "--print-plan") {
      args.printPlan = true;
      continue;
    }
    if (flag === "--play") {
      args.play = true;
      continue;
    }
    if (flag === "--allow-profile-outside-temp") {
      args.allowProfileOutsideTemp = true;
      continue;
    }
    if (
      flag === "--app" ||
      flag === "--receipt" ||
      flag === "--receipt-dir" ||
      flag === "--profile" ||
      flag === "--timeout" ||
      flag === "--dmg" ||
      flag === "--platform" ||
      flag === "--artifact" ||
      flag === "--artifact-dir" ||
      flag === "--stage" ||
      flag === "--shot-dir"
    ) {
      const value = argv[index + 1];
      // A following --flag is a missing value, not a path: accepting it would
      // set app="--receipt" and then fail on the real value with a confusing
      // "unknown argument" message.
      if (value === undefined || value.startsWith("--")) {
        throw new Error(`${flag} needs a value`);
      }
      const key = flag === "--artifact-dir"
        ? "artifactDir"
        : flag === "--receipt-dir" ? "receiptDir"
          : flag === "--shot-dir" ? "shotDir" : flag.slice(2);
      args[key] = key === "timeout" ? Number(value) : value;
      if (flag === "--timeout") args.timeoutExplicit = true;
      if (flag === "--stage") args.stageExplicit = true;
      index += 1;
    } else {
      throw new Error(`unknown argument: ${flag}`);
    }
  }
  if (!Number.isFinite(args.timeout) || args.timeout <= 0) {
    throw new Error("--timeout must be a positive number of milliseconds");
  }
  return args;
}

function bundleFromBinary(binary) {
  const marker = `${path.sep}Contents${path.sep}MacOS${path.sep}`;
  const index = binary.indexOf(marker);
  return index === -1 ? null : binary.slice(0, index);
}

function discoverDmg(explicit) {
  if (explicit) return path.resolve(explicit);
  const dir = path.resolve("desktop-dist");
  try {
    const names = fs.readdirSync(dir).filter(name => name.toLowerCase().endsWith(".dmg"));
    if (names.length === 1) return path.join(dir, names[0]);
  } catch {
    // No desktop-dist directory yet.
  }
  return null;
}

// Install by default on macOS when --app names a built bundle and a DMG is
// present, so the common local run smokes the installed location. --skip-install
// always wins; other platforms pass --install explicitly.
function shouldInstall(args) {
  if (args.skipInstall) return false;
  if (args.install) return true;
  if (process.platform !== "darwin") return false;
  const bundle = bundleFromBinary(path.resolve(args.app));
  if (!bundle || !fs.existsSync(bundle)) return false;
  return discoverDmg(args.dmg) !== null;
}

/**
 * Kill the launched process and anything it started. On POSIX the child is
 * spawned detached, so it leads its own process group; killing the group also
 * reaches the Electron process a wrapper such as xvfb-run launched. Windows has
 * no process groups here, so taskkill /T walks the tree instead. Only this
 * runner's own pid is ever targeted.
 */
function killTree(child) {
  if (!child.pid) return;
  if (process.platform === "win32") {
    spawnSync("taskkill", ["/pid", String(child.pid), "/T", "/F"], { stdio: "ignore" });
    return;
  }
  try {
    process.kill(-child.pid, "SIGKILL");
  } catch {
    // The process group may already be gone.
  }
  try {
    child.kill("SIGKILL");
  } catch {
    // The direct child may already be gone.
  }
}

function waitForExit(child, deadline) {
  return new Promise(resolve => {
    let settled = false;
    const timer = setTimeout(() => {
      if (settled) return;
      settled = true;
      // Bound the launch: kill only the process tree this runner started.
      killTree(child);
      resolve({ timedOut: true, code: null, signal: "SIGKILL" });
    }, Math.max(0, deadline - Date.now()));
    child.once("exit", (code, signal) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      resolve({ timedOut: false, code, signal });
    });
    child.once("error", error => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      resolve({ timedOut: false, code: null, signal: null, error });
    });
  });
}

function fail(message) {
  process.stderr.write(`FAIL: ${message}\n`);
  process.exit(1);
}

/**
 * The failure message for a finished launch, or null when it exited cleanly. A
 * valid receipt is not enough: a wrapper (for example xvfb-run) that returns
 * non-zero after the app wrote a passing receipt still means the launch failed.
 */
export function exitFailure(exit) {
  if (exit.error) return `could not launch the app: ${exit.error.message}`;
  if (exit.timedOut) return "the app did not exit before the timeout";
  if (exit.code !== 0) return `the app exited with code ${exit.code ?? exit.signal}`;
  return null;
}

function installedBinary(platform, home) {
  switch (platform) {
    case "macos":
      return path.join(home, "Applications", "FuturoPlayer.app", "Contents", "MacOS", "FuturoPlayer");
    case "windows":
      return locateWindowsExecutable({ localAppData: process.env.LOCALAPPDATA });
    case "linux":
      return "/opt/FuturoPlayer/futuroplayer";
    default:
      throw new Error(`unsupported platform: ${platform}`);
  }
}

// A dry-run must not require an install, so Windows falls back to the
// documented one-click location when the app is not present on this host.
function plannedBinary(platform, home) {
  if (platform === "windows") {
    try {
      return locateWindowsExecutable({ localAppData: process.env.LOCALAPPDATA });
    } catch {
      return path.join(
        process.env.LOCALAPPDATA ?? "%LOCALAPPDATA%",
        "Programs",
        "libfuturo-desktop",
        "FuturoPlayer.exe",
      );
    }
  }
  return installedBinary(platform, home);
}

async function main() {
  let args;
  try {
    args = parseArgs(process.argv.slice(2));
  } catch (error) {
    process.stderr.write(`${error.message}\n`);
    usage();
    process.exit(2);
  }
  const platform = normalizePlatform(args.platform ?? process.platform);
  const home = os.homedir();

  if (args.printPlan) {
    let artifact;
    try {
      artifact = resolveArtifact({ artifact: args.artifact, platform, dir: args.artifactDir });
    } catch (error) {
      fail(error.message);
    }
    const install = installCommand({ platform, artifact, home });
    const binary = plannedBinary(platform, home);
    const receipt = args.receipt
      ? path.resolve(args.receipt)
      : path.resolve(args.artifactDir, `smoke-${platform}.json`);
    const profile = args.profile ? path.resolve(args.profile) : "<profile>";
    const launch = launchCommand({ platform, binary, receipt, profile, stage: args.stage });
    process.stdout.write(`${JSON.stringify({ install, launch }, null, 2)}\n`);
    return;
  }

  const stages = playStagesFor(args);
  const multi = stages.length > 1;
  const isPlayRun = stages.some(stage => PLAY_STAGES.includes(stage));

  if ((!args.receipt && !args.receiptDir) || (!args.app && !args.artifact)) {
    usage();
    process.exit(2);
  }
  if (multi && !args.receiptDir) {
    fail("--play needs --receipt-dir so each stage writes its own receipt");
  }

  const createdProfile = !args.profile;
  let profile;
  if (args.profile) {
    try {
      profile = assertSafeProfile({
        profile: args.profile,
        platform,
        home,
        allowOutsideTemp: args.allowProfileOutsideTemp,
      });
    } catch (error) {
      fail(error.message);
    }
  } else {
    profile = fs.mkdtempSync(path.join(os.tmpdir(), "lf-smoke-"));
  }
  if (createdProfile) {
    // The runner owns this directory, so remove it on every exit path,
    // including fail()'s process.exit. An explicitly supplied --profile is
    // never deleted: check-desktop-release.sh keeps it across play and the
    // version-change proof.
    process.on("exit", () => {
      try {
        fs.rmSync(profile, { recursive: true, force: true });
      } catch {
        // Best effort: a still-open handle must not mask the real result.
      }
    });
  }

  let binary;
  if (args.app) {
    binary = path.resolve(args.app);
    if (!fs.existsSync(binary)) fail(`the app binary is missing: ${path.basename(binary)}`);
  }

  // An explicit artifact always installs it first; an app on macOS installs by
  // default when a DMG is present. Both end at the installed location.
  let installArtifact = null;
  if (args.artifact) {
    try {
      installArtifact = resolveArtifact({ artifact: args.artifact, platform, dir: args.artifactDir });
    } catch (error) {
      fail(error.message);
    }
  } else if (shouldInstall(args)) {
    installArtifact = args.dmg ? path.resolve(args.dmg) : bundleFromBinary(binary);
  }

  if (installArtifact) {
    let installArgv;
    try {
      installArgv = installCommand({ platform, artifact: installArtifact, home });
    } catch (error) {
      fail(error.message);
    }
    const install = spawnSync(installArgv[0], installArgv.slice(1), { stdio: "inherit" });
    if (install.error) fail(`could not run the installer: ${install.error.message}`);
    if (install.status !== 0) fail("the install step failed");
    binary = installedBinary(platform, home);
    process.stdout.write(`ok install ${path.basename(binary)}\n`);
  }

  if (!binary) fail("no launch binary: pass --app or --artifact");

  // Play stages open real generated cartridges. The packaged app cannot read
  // the repository's tests/ tree, so the runner compiles make_fixtures.c with cc
  // and copies the cartridges into this profile's userData before launch.
  if (isPlayRun) {
    const { userData } = profilePaths(profile);
    const names = [...new Set(stages.flatMap(stage => fixturesForStage(stage)))];
    try {
      stageFixtures({ rootDir: ROOT_DIR, userData, names });
    } catch (error) {
      fail(`could not stage the play fixtures: ${error.message}`);
    }
  }

  const playReceipts = new Map();
  for (const stage of stages) {
    let receipt;
    try {
      receipt = stageReceiptPath({ receiptDir: args.receiptDir, receipt: args.receipt, stage, multi });
    } catch (error) {
      fail(error.message);
    }
    // Remove a stale receipt so a missing file is distinguishable from an old pass.
    fs.rmSync(receipt, { force: true });

    const timeout = args.timeoutExplicit
      ? args.timeout
      : PLAY_STAGES.includes(stage) ? PLAY_TIMEOUT_MS : SMOKE_TIMEOUT_MS;
    const expectRevision = expectedRevisionForStage({
      stage,
      playRevision: playReceipts.get("play-a") ?? null,
      receiptDir: args.receiptDir ? path.resolve(args.receiptDir) : null,
    });
    const launchArgv = launchCommand({
      platform,
      binary,
      receipt,
      profile,
      stage,
      expectRevision,
      shotDir: args.shotDir ? path.resolve(args.shotDir) : null,
    });
    const child = spawn(launchArgv[0], launchArgv.slice(1), {
      stdio: ["ignore", "inherit", "inherit"],
      // A detached POSIX child leads its own process group, so the timeout can
      // sweep a wrapper (xvfb-run) and the app it launched together.
      detached: process.platform !== "win32",
    });
    const exit = await waitForExit(child, Date.now() + timeout + EXIT_GRACE_MS);

    const exitFailureMessage = exitFailure(exit);
    if (exitFailureMessage) fail(`${stage}: ${exitFailureMessage}`);

    let text;
    try {
      text = fs.readFileSync(receipt, "utf8");
    } catch {
      fail(`${stage}: no receipt was written (${path.basename(receipt)})`);
    }
    if (text.trim().length === 0) fail(`${stage}: the receipt is empty`);
    let parsed;
    try {
      parsed = JSON.parse(text);
    } catch {
      fail(`${stage}: the receipt is not valid JSON`);
    }
    // A stale installed build can ignore --stage and write a boot receipt. The
    // requested stage must match the receipt, or a play claim would pass on a
    // boot run (T-30-07).
    if (parsed?.stage !== stage) {
      fail(`${stage}: the receipt is for stage '${parsed?.stage ?? "unknown"}', not '${stage}'`);
    }
    const validation = validateSmokeReceipt(parsed);
    if (!validation.ok) {
      const failing = Array.isArray(parsed?.assertions)
        ? parsed.assertions.filter(assertion => assertion?.status !== "pass").map(assertion => assertion.id)
        : [];
      const detail = failing.length > 0 ? ` (failing: ${failing.join(", ")})` : "";
      fail(`${stage}: the receipt is invalid: ${validation.errors.join("; ")}${detail}`);
    }
    const failing = parsed.assertions.filter(assertion => assertion.status !== "pass").map(assertion => assertion.id);
    if (failing.length > 0) fail(`${stage}: assertions failed: ${failing.join(", ")}`);
    if (!receiptIsPathFree(text)) fail(`${stage}: the receipt contains an absolute path or a file: URL`);

    // The cross-receipt link: play-b and play-version must find the revision
    // this play-a recorded.
    if (stage === "play-a") {
      const revision = revisionFromReceipt(parsed);
      if (revision) playReceipts.set("play-a", revision);
    }

    process.stdout.write(
      `ok smoke ${path.basename(receipt)} ${parsed.summary.pass} assertions pass\n`,
    );
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(error => {
    process.stderr.write(`FAIL: ${error?.message ?? error}\n`);
    process.exit(1);
  });
}
