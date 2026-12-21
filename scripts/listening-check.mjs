// SPDX-License-Identifier: Apache-2.0
// LAT-07 listening check for Phase 24. Serves the shipped player from
// build/browser-player/dist, loads the maintainer's own game, and walks through
// first start, a tab switch and a window drag while the maintainer listens. The
// harness does every mechanical step; the maintainer only listens and drags the
// window once when prompted.
//   node scripts/listening-check.mjs          interactive; opens a Chrome window
//   node scripts/listening-check.mjs --dry    headless; proves the page plays and
//                                             the audio context runs, then exits
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { setTimeout as delay } from "node:timers/promises";

import { createPlayerServer } from "../examples/browser-player/serve.mjs";
import { launchChrome, waitFor } from "../tests/web-module/cdp.mjs";
import { ROOT } from "../tests/web-module/fixtures.mjs";

const USAGE = "Usage: node scripts/listening-check.mjs [--dry]";
const ENV_KEY = "LIBFUTURO_ASTEROIDS_ROM";
const ENV_FILE = join(ROOT, ".local/playtest.env");
const DIST = join(ROOT, "build/browser-player/dist");
const LISTEN_MS = 10000;

// Records each AudioContext the player opens, so the check can prove the audio
// path is running rather than trusting the status line. Installed before the
// page's own scripts; the page's `__ring` mirror supplies the sample counters.
const OBSERVE = `(() => {
  const contexts = window.__listeningContexts = [];
  const Original = window.AudioContext;
  window.AudioContext = class extends Original {
    constructor(...args) { super(...args); contexts.push(this); }
  };
})()`;

function parseArguments(argv) {
  const options = { dry: false };
  for (const flag of argv) {
    if (flag === "--dry") options.dry = true;
    else if (flag === "--help" || flag === "-h") {
      console.log(USAGE);
      process.exit(0);
    } else {
      throw new Error(`unknown option ${flag}\n${USAGE}`);
    }
  }
  return options;
}

/** The cartridge path: the environment, else .local/playtest.env. Never printed. */
function cartridgePath() {
  if (process.env[ENV_KEY]) return process.env[ENV_KEY];
  if (existsSync(ENV_FILE)) {
    for (const line of readFileSync(ENV_FILE, "utf8").split("\n")) {
      const match = /^\s*(?:export\s+)?([A-Z0-9_]+)\s*=\s*(.*?)\s*$/.exec(line);
      if (match && match[1] === ENV_KEY) {
        return match[2].replace(/^(["'])(.*)\1$/, "$2");
      }
    }
  }
  throw new Error(`no cartridge configured: put ${ENV_KEY}=/path/to/file.a78 in `
    + `.local/playtest.env (Git-ignored), or set it in the environment.`);
}

/** The shipped build's identity for the listening-check record. */
function buildIdentity() {
  const bytes = readFileSync(join(DIST, "manifest.json"));
  const manifest = JSON.parse(bytes);
  return {
    moduleVersion: manifest.moduleVersion,
    manifestSha256: createHash("sha256").update(bytes).digest("hex").slice(0, 12),
  };
}

let server = null;
let chrome = null;

async function cleanup() {
  const closing = chrome;
  chrome = null;
  if (closing) await closing.close().catch(() => {});
  if (server) {
    server.closeAllConnections?.();
    server.close();
    server = null;
  }
}

for (const signal of ["SIGINT", "SIGTERM"]) {
  process.once(signal, () => {
    void cleanup().finally(() => process.exit(signal === "SIGINT" ? 130 : 143));
  });
}

async function run({ dry }) {
  if (!existsSync(join(DIST, "index.html"))) {
    throw new Error("build/browser-player/dist is missing; run scripts/play-web.sh --build-only first.");
  }
  const cart = cartridgePath();
  if (!existsSync(cart)) {
    throw new Error(`the cartridge named by ${ENV_KEY} does not exist.`);
  }
  const identity = buildIdentity();

  server = await createPlayerServer({ root: DIST, port: 0 });
  const url = `http://127.0.0.1:${server.address().port}/`;
  chrome = await launchChrome([
    "--window-size=1280,900",
    "--autoplay-policy=no-user-gesture-required",
    // A headed window behind another one is treated as occluded: rAF stops and
    // the player suspends. Keep it live whether or not it is frontmost.
    "--disable-backgrounding-occluded-windows", "--disable-renderer-backgrounding",
  ], { headed: !dry });
  const { page } = chrome;
  await page.send("Runtime.enable");
  await page.send("Page.enable");
  await page.send("Page.bringToFront");
  await page.send("Page.addScriptToEvaluateOnNewDocument", { source: OBSERVE });
  await page.send("Page.navigate", { url });
  await waitFor(() => page.evaluate(
    "document.readyState === 'complete' && !!document.querySelector('#file')"), "the page");
  await waitFor(() => page.evaluate("document.visibilityState === 'visible'"),
    "the Chrome page to be visible", 5000);
  const { root } = await page.send("DOM.getDocument");
  const { nodeId } = await page.send("DOM.querySelector", { nodeId: root.nodeId, selector: "#file" });
  await page.send("DOM.setFileInputFiles", { nodeId, files: [cart] });
  // "Playing without sound..." also starts with "Playing"; require the game line.
  await waitFor(() => page.evaluate(
    "document.querySelector('#status').textContent.startsWith('Playing your ')"),
  "the game to play", 30000);
  await waitFor(() => page.evaluate(
    "window.__listeningContexts?.[0]?.state === 'running'"), "the audio context", 10000);
  await waitFor(() => page.evaluate("(window.__ring?.received ?? 0) > 0"),
    "PCM in the worklet", 10000);

  const counters = () => page.evaluate(`(() => {
    const ring = window.__ring ?? {};
    return { received: ring.received ?? 0, underruns: ring.underruns ?? 0, drops: ring.drops ?? 0,
      status: document.querySelector('#status').textContent };
  })()`);

  if (dry) {
    const at = await counters();
    console.log(`listening-check: dry pass — Playing, audio context running, `
      + `${at.received} samples received`);
    return;
  }

  console.log(`listening-check: module ${identity.moduleVersion}, `
    + `manifest sha256 ${identity.manifestSha256}`);
  const before = await counters();

  console.log("LISTEN: first start — the game is playing; just listen for 10 s.");
  await delay(LISTEN_MS);

  // The harness switches tabs itself: the player should pause while away and
  // resume on return without a burst or catch-up fast-forward.
  console.log("TAB: switching away for 2 s, then back.");
  const second = await chrome.newPage("about:blank");
  await second.send("Page.bringToFront");
  // The resume claim is only meaningful if the page actually became hidden.
  const becameHidden = await waitFor(() => page.evaluate(
    "document.visibilityState === 'hidden'"), "the first page to hide", 3000)
    .then(() => true, () => false);
  await delay(2000);
  await page.send("Page.bringToFront");
  const resumed = becameHidden && await waitFor(() => page.evaluate(
    "document.querySelector('#status').textContent.startsWith('Playing your ')"),
  "the game to resume", 10000).then(() => true, () => false);
  console.log("LISTEN: after tab switch — sound should be back without a burst; listen for 10 s.");
  await delay(LISTEN_MS);

  console.log("DRAG: move the window for ~5 s, then leave it alone.");
  await delay(LISTEN_MS);

  const after = await counters();
  const audio = await page.evaluate(
    "window.__listeningContexts?.[0]?.state === 'running'");
  const playing = after.status.startsWith("Playing your ");
  console.log(`listening-check: done — `
    + `${playing ? "playing" : `status "${after.status}"`}, `
    + `${resumed ? "resumed after tab switch" : becameHidden
      ? "did not resume after tab switch" : "tab switch was not observed (page stayed visible)"}, `
    + `audio ${audio ? "running" : "not running"}, `
    + `+${after.received - before.received} samples, `
    + `+${after.underruns - before.underruns} underruns, `
    + `+${after.drops - before.drops} drops`);
  // A harness that cannot see the page play must not report success.
  if (!playing || !resumed || !audio) process.exitCode = 1;
}

try {
  await run(parseArguments(process.argv.slice(2)));
} catch (error) {
  console.error(`listening-check: ${error.message}`);
  process.exitCode = 1;
} finally {
  await cleanup();
}
