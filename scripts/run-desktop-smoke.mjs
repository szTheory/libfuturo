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
import { spawn } from "node:child_process";
import { fileURLToPath } from "node:url";
import { SMOKE_TIMEOUT_MS, validateSmokeReceipt } from "../electron/smoke.cjs";

const EXIT_GRACE_MS = 10000;

/** The argv the app receives for a smoke launch, in order. */
export function smokeArgs({ receipt, profile }) {
  return ["--smoke", "--smoke-receipt", receipt, "--smoke-profile", profile];
}

/** True when a receipt text carries no home directory or file: URL. */
export function receiptIsPathFree(text) {
  if (typeof text !== "string") return false;
  return !/\/Users\//.test(text) && !/C:\\+Users/i.test(text) && !/file:/i.test(text);
}

function usage() {
  process.stderr.write(
    "usage: run-desktop-smoke.mjs --app <binary> --receipt <path> [--profile <dir>] [--timeout <ms>]\n",
  );
}

function parseArgs(argv) {
  const args = { app: null, receipt: null, profile: null, timeout: SMOKE_TIMEOUT_MS };
  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    if (flag === "--app" || flag === "--receipt" || flag === "--profile" || flag === "--timeout") {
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

  const binary = path.resolve(args.app);
  const receipt = path.resolve(args.receipt);
  const profile = args.profile
    ? path.resolve(args.profile)
    : fs.mkdtempSync(path.join(os.tmpdir(), "lf-smoke-"));

  if (!fs.existsSync(binary)) fail(`the app binary is missing: ${path.basename(binary)}`);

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
