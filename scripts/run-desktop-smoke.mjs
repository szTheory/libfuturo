#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// Launch a packaged LibFuturo Desktop binary in its hidden --smoke mode, wait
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
import { SMOKE_TIMEOUT_MS, validateSmokeReceipt } from "../electron/smoke.cjs";

const EXIT_GRACE_MS = 10000;
const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const INSTALL_SCRIPT = path.join(SCRIPT_DIR, "install-desktop-app.sh");

/** The argv the app receives for a smoke launch, in order. */
export function smokeArgs({ receipt, profile }) {
  return ["--smoke", "--smoke-receipt", receipt, "--smoke-profile", profile];
}

/**
 * The argv for the install step. The default destination is beside the native
 * player; the native player's own path is refused here as well as in the shell
 * installer, so both enforce the same separation rule.
 */
export function installCommand({ platform, artifact, home, destination }) {
  if (typeof artifact !== "string" || artifact.length === 0) {
    throw new Error("installCommand needs an artifact");
  }
  const base = home ?? os.homedir();
  const resolvedDestination = destination ?? path.join(base, "Applications", "LibFuturo Desktop.app");
  const native = path.join(base, "Applications", "LibFuturo.app");
  if (path.resolve(resolvedDestination) === path.resolve(native)) {
    throw new Error("refusing to install over the native player at ~/Applications/LibFuturo.app");
  }
  const isDmg = artifact.toLowerCase().endsWith(".dmg");
  return [INSTALL_SCRIPT, isDmg ? "--dmg" : "--app", artifact, "--dest", resolvedDestination];
}

/** True when a receipt text carries no home directory or file: URL. */
export function receiptIsPathFree(text) {
  if (typeof text !== "string") return false;
  return !/\/Users\//.test(text) && !/C:\\+Users/i.test(text) && !/file:/i.test(text);
}

function usage() {
  process.stderr.write(
    "usage: run-desktop-smoke.mjs --app <binary> --receipt <path> [--profile <dir>] [--timeout <ms>] [--install|--skip-install] [--dmg <path>]\n",
  );
}

function parseArgs(argv) {
  const args = {
    app: null,
    receipt: null,
    profile: null,
    timeout: SMOKE_TIMEOUT_MS,
    install: false,
    skipInstall: false,
    dmg: null,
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
    if (
      flag === "--app" ||
      flag === "--receipt" ||
      flag === "--profile" ||
      flag === "--timeout" ||
      flag === "--dmg"
    ) {
      const value = argv[index + 1];
      if (value === undefined) throw new Error(`${flag} needs a value`);
      const key = flag.slice(2);
      args[key] = key === "timeout" ? Number(value) : value;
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

function waitForExit(child, deadline) {
  return new Promise(resolve => {
    let settled = false;
    const timer = setTimeout(() => {
      if (settled) return;
      settled = true;
      // Bound the launch: kill only the process this runner started.
      try {
        child.kill("SIGKILL");
      } catch {
        // The process may already be gone.
      }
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

async function main() {
  let args;
  try {
    args = parseArgs(process.argv.slice(2));
  } catch (error) {
    process.stderr.write(`${error.message}\n`);
    usage();
    process.exit(2);
  }
  if (!args.app || !args.receipt) {
    usage();
    process.exit(2);
  }

  let binary = path.resolve(args.app);
  const receipt = path.resolve(args.receipt);
  const profile = args.profile
    ? path.resolve(args.profile)
    : fs.mkdtempSync(path.join(os.tmpdir(), "lf-smoke-"));

  if (!fs.existsSync(binary)) fail(`the app binary is missing: ${path.basename(binary)}`);

  if (shouldInstall(args)) {
    const artifact = args.dmg ? path.resolve(args.dmg) : bundleFromBinary(binary);
    let installArgv;
    try {
      installArgv = installCommand({
        platform: process.platform,
        artifact,
        home: os.homedir(),
      });
    } catch (error) {
      fail(error.message);
    }
    const install = spawnSync(installArgv[0], installArgv.slice(1), { stdio: "inherit" });
    if (install.error) fail(`could not run the installer: ${install.error.message}`);
    if (install.status !== 0) fail("the install step failed");
    binary = path.join(
      os.homedir(),
      "Applications",
      "LibFuturo Desktop.app",
      "Contents",
      "MacOS",
      "LibFuturo Desktop",
    );
    process.stdout.write("ok install LibFuturo Desktop.app\n");
  }

  // Remove a stale receipt so a missing file is distinguishable from an old pass.
  fs.rmSync(receipt, { force: true });

  const child = spawn(binary, smokeArgs({ receipt, profile }), {
    stdio: ["ignore", "inherit", "inherit"],
  });
  const exit = await waitForExit(child, Date.now() + args.timeout + EXIT_GRACE_MS);

  if (exit.error) fail(`could not launch the app: ${exit.error.message}`);

  let text;
  try {
    text = fs.readFileSync(receipt, "utf8");
  } catch {
    fail(`no receipt was written (${path.basename(receipt)})${exit.timedOut ? " after a timeout" : ""}`);
  }
  if (text.trim().length === 0) fail("the receipt is empty");
  let parsed;
  try {
    parsed = JSON.parse(text);
  } catch {
    fail("the receipt is not valid JSON");
  }
  const validation = validateSmokeReceipt(parsed);
  if (!validation.ok) {
    const failing = Array.isArray(parsed?.assertions)
      ? parsed.assertions.filter(assertion => assertion?.status !== "pass").map(assertion => assertion.id)
      : [];
    const detail = failing.length > 0 ? ` (failing: ${failing.join(", ")})` : "";
    fail(`the receipt is invalid: ${validation.errors.join("; ")}${detail}`);
  }
  const failing = parsed.assertions.filter(assertion => assertion.status !== "pass").map(assertion => assertion.id);
  if (failing.length > 0) fail(`assertions failed: ${failing.join(", ")}`);
  if (!receiptIsPathFree(text)) fail("the receipt contains an absolute path or a file: URL");
  if (exit.timedOut) fail("the app did not exit before the timeout");

  process.stdout.write(
    `ok smoke ${path.basename(receipt)} ${parsed.summary.pass} assertions pass\n`,
  );
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(error => {
    process.stderr.write(`FAIL: ${error?.message ?? error}\n`);
    process.exit(1);
  });
}
