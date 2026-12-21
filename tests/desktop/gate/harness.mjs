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
import { evaluateReceipt, validateReceipt } from "./assertions.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
export const REPO_ROOT = fs.realpathSync(path.resolve(HERE, "../../.."));
export const ELECTRON_APP = path.join(REPO_ROOT, "node_modules/electron/dist/Electron.app");
export const WORK_DIR = path.join(REPO_ROOT, ".local/phase25");
export const BUNDLE_DIR = path.join(WORK_DIR, "bundle/LibFuturo Desktop.app");
export const RECEIPT_PATH = path.join(WORK_DIR, "receipt.json");
export const PROFILE_BASE = path.join(WORK_DIR, "profile");
export const PAYLOAD_DIR = path.join(WORK_DIR, "payload/player");
const ASAR_STAGING = path.join(WORK_DIR, "asar-staging");

const ELECTRON_MODULES = ["main.cjs", "protocol.cjs", "security.cjs", "identity.cjs"];

function copyTree(source, destination) {
  if (process.platform === "darwin") {
    execFileSync("ditto", [source, destination], { stdio: "inherit" });
    return;
  }
  fs.cpSync(source, destination, { recursive: true });
}

function bundleBinary() {
  if (process.platform === "darwin") {
    return path.join(BUNDLE_DIR, "Contents/MacOS/Electron");
  }
  if (process.platform === "win32") {
    return path.join(BUNDLE_DIR, "electron.exe");
  }
  return path.join(BUNDLE_DIR, "electron");
}

export async function assembleBundle({ payloadDir = PAYLOAD_DIR } = {}) {
  if (!fs.existsSync(ELECTRON_APP)) {
    throw new Error("Electron dist is missing; run npm ci before the gate");
  }
  if (!fs.existsSync(path.join(payloadDir, "manifest.json"))) {
    throw new Error("the staged payload is missing; run scripts/stage-desktop-payload.sh first");
  }

  await fsp.rm(path.dirname(BUNDLE_DIR), { recursive: true, force: true });
  await fsp.mkdir(path.dirname(BUNDLE_DIR), { recursive: true });
  copyTree(ELECTRON_APP, BUNDLE_DIR);

  const resources = path.join(BUNDLE_DIR, "Contents/Resources");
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
  for (const name of ELECTRON_MODULES) {
    await fsp.copyFile(path.join(REPO_ROOT, "electron", name), path.join(ASAR_STAGING, "electron", name));
  }
  await fsp.copyFile(path.join(HERE, "main.cjs"), path.join(ASAR_STAGING, "tests/desktop/gate/main.cjs"));

  const asarPath = path.join(resources, "app.asar");
  await fsp.rm(asarPath, { force: true });
  await createPackage(ASAR_STAGING, asarPath);

  await fsp.rm(path.join(resources, "player"), { recursive: true, force: true });
  copyTree(payloadDir, path.join(resources, "player"));

  const binary = bundleBinary();
  await flipFuses(binary, {
    version: FuseVersion.V1,
    resetAdHocDarwinSignature: true,
    [FuseV1Options.RunAsNode]: false,
    [FuseV1Options.GrantFileProtocolExtraPrivileges]: false,
    [FuseV1Options.OnlyLoadAppFromAsar]: true,
  });

  return { bundleDir: BUNDLE_DIR, binary, resources, asarPath };
}

export function runGate({
  binary,
  stage = "capabilities",
  base = PROFILE_BASE,
  receiptPath = RECEIPT_PATH,
  fixture = "",
  timeoutMs = 90000,
} = {}) {
  return new Promise((resolve, reject) => {
    const child = spawn(binary, ["--gate"], {
      cwd: REPO_ROOT,
      env: {
        ...process.env,
        ELECTRON_FORCE_IS_PACKAGED: "1",
        LIBFUTURO_DESKTOP_PROFILE_BASE: base,
        LIBFUTURO_GATE_RECEIPT: receiptPath,
        LIBFUTURO_GATE_STAGE: stage,
        LIBFUTURO_GATE_FIXTURE: fixture,
      },
      stdio: ["ignore", "pipe", "pipe"],
    });
    let stdout = "";
    let stderr = "";
    let settled = false;
    const finish = (fn, value) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      fn(value);
    };
    const timer = setTimeout(() => {
      try {
        process.kill(child.pid, "SIGKILL");
      } catch {
        // The process may already have exited.
      }
      finish(reject, new Error("the gate timed out"));
    }, timeoutMs);
    child.stdout.on("data", chunk => {
      stdout += chunk;
    });
    child.stderr.on("data", chunk => {
      stderr += chunk;
    });
    child.on("error", error => finish(reject, error));
    child.on("close", code => finish(resolve, { code, stdout, stderr }));
  });
}

export function readFuseWire(binary) {
  return getCurrentFuseWire(binary);
}

function readLaunchReceipt(receiptPath) {
  return JSON.parse(fs.readFileSync(receiptPath, "utf8"));
}

export async function runGateOnce({ payloadDir = PAYLOAD_DIR } = {}) {
  const { binary } = await assembleBundle({ payloadDir });
  const fuseWire = await readFuseWire(binary);
  const fixtures = buildFixtures();

  await fsp.rm(PROFILE_BASE, { recursive: true, force: true });
  await fsp.rm(RECEIPT_PATH, { force: true });
  const result = await runGate({ binary, receiptPath: RECEIPT_PATH, fixture: fixtures.nesInput });
  if (!fs.existsSync(RECEIPT_PATH)) {
    throw new Error(`the gate wrote no receipt (exit ${result.code}): ${result.stderr.trim()}`);
  }
  const observed = readLaunchReceipt(RECEIPT_PATH);
  const receipt = evaluateReceipt({
    capabilities: observed,
    fuseWire,
    expectedBase: PROFILE_BASE,
  });
  const validation = validateReceipt(receipt);
  if (!validation.ok) throw new Error(`invalid receipt: ${validation.errors.join("; ")}`);
  fs.writeFileSync(RECEIPT_PATH, `${JSON.stringify(receipt, null, 2)}\n`);
  return { receipt, result, fuseWire };
}

async function main() {
  const { receipt, result } = await runGateOnce();
  for (const assertion of receipt.assertions) {
    process.stdout.write(`${assertion.status === "pass" ? "ok" : "not ok"} ${assertion.id}\n`);
  }
  process.stdout.write(
    `Gate: ${receipt.summary.pass} passed, ${receipt.summary.fail} failed (exit ${result.code})\n`,
  );
  const failed = receipt.summary.fail > 0 || result.code !== 0;
  if (failed && result.stderr.trim().length > 0) {
    process.stderr.write(`${result.stderr.trim()}\n`);
  }
  process.exit(failed ? 1 : 0);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(error => {
    process.stderr.write(`${error?.stack ?? error}\n`);
    process.exit(1);
  });
}
