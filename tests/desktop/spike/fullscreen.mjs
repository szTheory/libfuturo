// SPDX-License-Identifier: Apache-2.0
// Fullscreen spike driver (macOS only). It owns exactly one Electron child:
// it kills only that pid on timeout, on exit, on SIGINT and on SIGTERM, and
// waits for the close. One invocation is the documented run — there is no
// second visible fullscreen transition.
import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { buildFixtures } from "../../web-module/fixtures.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = fs.realpathSync(path.resolve(HERE, "../../.."));
const ELECTRON_BINARY = path.join(REPO_ROOT, "node_modules/electron/dist/Electron.app/Contents/MacOS/Electron");
const SPIKE_MAIN = path.join(HERE, "main.cjs");
const PAYLOAD = path.join(REPO_ROOT, ".local/phase25/payload/player");
const RECEIPT = path.join(REPO_ROOT, ".local/phase26/spike-receipt.json");
const SHOTS = path.join(REPO_ROOT, ".local/phase26/spike");
const TIMEOUT_MS = 120000;

// The driver owns exactly one child. Every exit path stops it by pid; nothing
// else is ever signalled.
let activeChild = null;
function stopActive(signal) {
  if (!activeChild) return;
  try {
    activeChild.kill(signal);
  } catch {
    // Already gone.
  }
}
process.on("exit", () => stopActive("SIGKILL"));

function fail(message) {
  process.stderr.write(`error: ${message}\n`);
  process.exit(1);
}

function row(label, value) {
  process.stdout.write(`${label}: ${JSON.stringify(value)}\n`);
}

async function main() {
  if (process.platform !== "darwin") {
    fail("the fullscreen spike currently supports macOS only; per-platform evidence is Phase 29");
  }
  if (!fs.existsSync(ELECTRON_BINARY)) {
    fail("the pinned Electron dist is missing; run npm ci before the spike");
  }
  if (!fs.existsSync(path.join(PAYLOAD, "manifest.json"))) {
    fail("the staged payload is missing; run scripts/stage-desktop-payload.sh first");
  }

  const fixture = buildFixtures().nesInput;
  fs.rmSync(RECEIPT, { force: true });
  fs.rmSync(SHOTS, { recursive: true, force: true });
  fs.mkdirSync(SHOTS, { recursive: true });

  const child = spawn(ELECTRON_BINARY, [SPIKE_MAIN], {
    cwd: REPO_ROOT,
    env: {
      ...process.env,
      LIBFUTURO_SPIKE_PAYLOAD: PAYLOAD,
      LIBFUTURO_SPIKE_FIXTURE: fixture,
      LIBFUTURO_SPIKE_SHOTS: SHOTS,
      LIBFUTURO_SPIKE_RECEIPT: RECEIPT,
    },
    stdio: ["ignore", "pipe", "pipe"],
  });

  let exited = false;
  let stdout = "";
  let stderr = "";
  activeChild = child;
  const stopChild = signal => {
    if (exited) return;
    try {
      child.kill(signal);
    } catch {
      // Already gone.
    }
  };
  const onSignal = () => stopChild("SIGTERM");
  process.on("SIGINT", onSignal);
  process.on("SIGTERM", onSignal);
  const timer = setTimeout(() => stopChild("SIGKILL"), TIMEOUT_MS);

  child.stdout.on("data", chunk => {
    stdout += chunk;
  });
  child.stderr.on("data", chunk => {
    stderr += chunk;
  });

  const { code, signal } = await new Promise((resolve, reject) => {
    child.on("error", reject);
    child.on("close", (exitCode, exitSignal) => resolve({ code: exitCode, signal: exitSignal }));
  });
  exited = true;
  activeChild = null;
  clearTimeout(timer);
  process.off("SIGINT", onSignal);
  process.off("SIGTERM", onSignal);

  if (!fs.existsSync(RECEIPT)) {
    fail(`the spike wrote no receipt (exit ${code}, signal ${signal}): ${stderr.trim()}`);
  }
  const receipt = JSON.parse(fs.readFileSync(RECEIPT, "utf8"));

  row("electron", receipt.electron);
  row("display", receipt.display);
  row("entered", receipt.entered);
  row("immediateIsFullScreen", receipt.immediateIsFullScreen);
  row("msToEnter", receipt.msToEnter);
  row("fullscreenBounds", receipt.fullscreenBounds);
  row("normalBoundsBefore", receipt.normalBoundsBefore);
  row("normalBoundsInFullscreen", receipt.normalBoundsInFullscreen);
  row("visibleChildren", receipt.domInFullscreen?.visibleChildren);
  row("screenRect", receipt.domInFullscreen?.screenRect);
  row("viewport", receipt.domInFullscreen?.viewport);
  row("documentFullscreenElement", receipt.domInFullscreen?.documentFullscreenElement);
  row("background", receipt.domInFullscreen?.background);
  row("classPresent", receipt.domInFullscreen?.classPresent);
  row("stylesheet", receipt.stylesheet);
  row("escapes", receipt.escapes);
  row("leftFullScreen", receipt.leftFullScreen);
  row("classAfterExit", receipt.classAfterExit);
  row("isFullScreenAfterExit", receipt.isFullScreenAfterExit);
  row("escapeExited", receipt.escapeExited);

  const problems = [];
  if (receipt.error) problems.push(`receipt error: ${receipt.error}`);
  if (receipt.entered !== true) problems.push("entered is not true");
  if (receipt.onlyScreenVisible !== true) problems.push("onlyScreenVisible is not true");
  if (receipt.escapeExited !== true) problems.push("escapeExited is not true");
  for (const name of ["normal.png", "fullscreen.png"]) {
    const file = path.join(SHOTS, name);
    if (!fs.existsSync(file) || fs.statSync(file).size === 0) problems.push(`${name} is missing or empty`);
  }
  if (code !== 0) problems.push(`the spike exited ${code}${signal ? ` (${signal})` : ""}: ${stderr.trim()}`);

  if (problems.length > 0) {
    process.stderr.write(`spike failed:\n- ${problems.join("\n- ")}\n`);
    process.exit(1);
  }
  process.stdout.write(`Spike passed: receipt at ${path.relative(REPO_ROOT, RECEIPT)}, screenshots in ${path.relative(REPO_ROOT, SHOTS)}\n`);
}

main().catch(error => {
  stopActive("SIGTERM");
  process.stderr.write(`${(error && error.stack) || error}\n`);
  process.exit(1);
});
