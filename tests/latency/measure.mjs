// SPDX-License-Identifier: Apache-2.0
// Browser-versus-native comparison for one Atari 7800 cartridge (Asteroids):
// input to first visible response, and frame spacing, measured separately on
// this Mac. See scripts/measure-latency.sh for usage.
//
// Steps, each written to the evidence directory and skipped when --reuse finds
// its file there:
//   core     frames of input latency inside the core, headless (wasm and native)
//   floor    the method's own floor: a small window of this probe (~25 s)
//   browser  the browser player in a visible Chrome window (~90 s)
//   native   the installed LibFuturo app in a visible window (~90 s)
// The cartridge, its path and raw captures stay under .local/.
import { execFileSync, spawn } from "node:child_process";
import { createHash } from "node:crypto";
import {
  existsSync, mkdirSync, readFileSync, readdirSync, renameSync, statSync, writeFileSync,
} from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { setTimeout as delay } from "node:timers/promises";

import { createPlayerServer } from "../../examples/browser-player/serve.mjs";
import { launchChrome, waitFor } from "../web-module/cdp.mjs";
import { ROOT } from "../web-module/fixtures.mjs";
import { gridStats, meetsGrid } from "../web-module/frame-grid.mjs";
import { wasmCoreFrames } from "./core-frames.mjs";
import { browserAcceptance, pageKeyFor, resolveReuseDir } from "./measure-lib.mjs";

const USAGE = `Usage: scripts/measure-latency.sh [--rom FILE] [--reuse DIR|latest]
                                   [--only core,floor,browser,native]
                                   [--trials N] [--seconds S]`;
const ENV_FILE = join(ROOT, ".local/playtest.env");
const ENV_KEY = "LIBFUTURO_ASTEROIDS_ROM";
const EVIDENCE = join(ROOT, ".local/playtest/latency");
const BIN = join(ROOT, ".local/playtest/bin");
const DIST = join(ROOT, "build/browser-player/dist");
const NATIVE_PREFIX = join(ROOT, "build/macos-player-prefix");
const APP = join(homedir(), "Applications/LibFuturo.app");
const CART_BYTES = 16512;
const FRAME_MS = (1000 * 656711) / 39375000; // Atari 7800 NTSC, 59.958 Hz (16.6784 ms)
const KEY = { left: 123, right: 124, returnKey: 36, r: 15 };

function die(message) {
  console.error(`measure-latency: ${message}`);
  process.exit(2);
}

// --- arguments and configuration -------------------------------------------

function parseArguments(argv) {
  const options = { only: ["core", "floor", "browser", "native"], trials: 40, seconds: 35 };
  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    const value = argv[index + 1];
    if (flag === "--help" || flag === "-h") {
      console.log(USAGE);
      process.exit(0);
    }
    if (value === undefined || value.startsWith("--")) die(`${flag} needs a value\n${USAGE}`);
    index += 1;
    if (flag === "--rom") options.rom = value;
    else if (flag === "--reuse") options.reuse = value;
    else if (flag === "--only") options.only = value.split(",");
    else if (flag === "--trials") options.trials = Number(value);
    else if (flag === "--seconds") options.seconds = Number(value);
    else die(`unknown option ${flag}\n${USAGE}`);
  }
  if (!options.only.every(step => ["core", "floor", "browser", "native"].includes(step))) {
    die(`--only takes core, floor, browser and native\n${USAGE}`);
  }
  if (!Number.isInteger(options.trials) || options.trials < 4 || options.trials > 200) {
    die("--trials must be a whole number from 4 to 200");
  }
  if (!(options.seconds >= 10 && options.seconds <= 120)) die("--seconds must be from 10 to 120");
  return options;
}

/** The cartridge path: --rom, else the environment, else .local/playtest.env. */
function cartridgePath(options) {
  if (options.rom) return { path: options.rom, source: "--rom" };
  if (process.env[ENV_KEY]) return { path: process.env[ENV_KEY], source: `${ENV_KEY} in the environment` };
  if (!existsSync(ENV_FILE)) {
    die(`no cartridge configured. Put ${ENV_KEY}=/path/to/file.a78 in .local/playtest.env `
      + "(Git-ignored), or pass --rom FILE.");
  }
  for (const line of readFileSync(ENV_FILE, "utf8").split("\n")) {
    const match = /^\s*(?:export\s+)?([A-Z0-9_]+)\s*=\s*(.*?)\s*$/.exec(line);
    if (match && match[1] === ENV_KEY) {
      return { path: match[2].replace(/^(["'])(.*)\1$/, "$2"), source: ".local/playtest.env" };
    }
  }
  die(`.local/playtest.env has no ${ENV_KEY}= line; add one or pass --rom FILE.`);
}

/** Checks that the file is the expected NTSC Atari 7800 cartridge. Never prints the path. */
function checkCartridge({ path, source }) {
  let bytes;
  try {
    if (!statSync(path).isFile()) throw new Error();
    bytes = readFileSync(path);
  } catch {
    die(`the cartridge named by ${source} does not exist or cannot be read.`);
  }
  if (bytes.subarray(1, 10).toString("latin1") !== "ATARI7800") {
    die(`the file named by ${source} is not an .a78 cartridge (no ATARI7800 header).`);
  }
  if (bytes[57] !== 0) die(`the file named by ${source} is not NTSC (header byte 57 is ${bytes[57]}).`);
  if (bytes.length !== CART_BYTES) {
    die(`the file named by ${source} is ${bytes.length} bytes, not the expected ${CART_BYTES}`
      + " (NTSC Asteroids).");
  }
  const sha256 = createHash("sha256").update(bytes).digest("hex");
  return { path, bytes: new Uint8Array(bytes), sha256 };
}

// --- tools ------------------------------------------------------------------

function newer(source, built) {
  return !existsSync(built) || statSync(source).mtimeMs > statSync(built).mtimeMs;
}

function buildProbe() {
  const source = join(ROOT, "tests/latency/screen-probe.swift");
  const built = join(BIN, "screen-probe");
  if (newer(source, built)) {
    mkdirSync(BIN, { recursive: true });
    execFileSync("swiftc", ["-O", "-swift-version", "5", source, "-o", built], { stdio: "inherit" });
  }
  return built;
}

function buildNativeCoreFrames() {
  const source = join(ROOT, "tests/latency/core_frames.c");
  const built = join(BIN, "core_frames_native");
  const lib = join(NATIVE_PREFIX, "lib");
  if (!existsSync(join(lib, "libmuhtari.a"))) return null;
  if (newer(source, built) || newer(join(lib, "libmuhtari.a"), built)) {
    mkdirSync(BIN, { recursive: true });
    const archives = readdirSync(lib).filter(name => name.endsWith(".a")).map(name => join(lib, name));
    execFileSync("cc", ["-O2", "-std=c11", "-Wall", "-Wextra", "-Werror",
      "-I", join(NATIVE_PREFIX, "include"), source, "-o", built, ...archives], { stdio: "inherit" });
  }
  return built;
}

function checkDist() {
  // Every shipped source file this phase can change, not only the four the v2.5
  // route needed: a stale worker or protocol module would otherwise be measured
  // silently. scripts/play-web.sh --build-only copies them all.
  for (const name of [
    "libfuturo-player.mjs", "audio-worklet.mjs", "page.mjs", "index.html",
    "home.mjs", "locale.mjs", "core-worker.mjs", "core-protocol.mjs", "worker-host.mjs", "in-process-host.mjs",
    "pacing.mjs", "saves.mjs", "boot.mjs", "player.css",
  ]) {
    const built = join(DIST, name);
    if (!existsSync(built)
        || !readFileSync(built).equals(readFileSync(join(ROOT, "examples/browser-player", name)))) {
      die(`build/browser-player/dist is missing or older than the source (${name}). `
        + "Run scripts/play-web.sh --build-only first.");
    }
  }
  if (!existsSync(join(DIST, "libfuturo-a7800.wasm"))) die("run scripts/play-web.sh --build-only first.");
}

/** Runs the probe to completion and returns its JSON. */
function runProbe(probe, args, out) {
  return new Promise((resolve, reject) => {
    const child = spawn(probe, [...args, "--out", out], { stdio: ["ignore", "inherit", "inherit"] });
    child.on("error", reject);
    child.on("exit", code => {
      const result = existsSync(out) ? JSON.parse(readFileSync(out, "utf8")) : null;
      if (code === 0 && result) {
        resolve(result);
        return;
      }
      // Kept for diagnosis, under a name that --reuse does not take as done.
      if (result) renameSync(out, out.replace(/\.json$/, ".failed.json"));
      reject(new Error(result?.error ?? `screen-probe exited with ${code}`));
    });
  });
}

// --- steps ------------------------------------------------------------------

async function coreStep(dir, cart) {
  const wasm = await wasmCoreFrames(join(DIST, "libfuturo-a7800.mjs"), cart.bytes);
  writeFileSync(join(dir, "core-wasm.json"), JSON.stringify(wasm));
  const tool = buildNativeCoreFrames();
  if (tool) {
    const output = execFileSync(tool, ["muhtari-ntsc-v1", "muhtari-ntsc-joystick-default"],
      { input: cart.bytes, maxBuffer: 1 << 20 });
    writeFileSync(join(dir, "core-native.json"), output);
  } else {
    console.log("not run  native core frames: build/macos-player-prefix has no libmuhtari.a "
      + "(scripts/check-macos-player.sh --build makes it)");
  }
}

async function floorStep(dir, probe) {
  console.log("Opening a small probe window for about 25 s (the method's floor)...");
  await runProbe(probe, ["--selftest", "--trials", "20"], join(dir, "floor-screen.json"));
}

// Records, inside the page, the key events, each animation frame, the ring
// mirror's cumulative advances and frame times, and the first painted change of
// the option text after each arrow key. performance.now() throughout; timeOrigin
// maps to epoch. The v3 worker transfers the audio port, so the instrument reads
// the page's __ring/__rings mirror, never the port (D-18): one bounded compact
// ring array and one merged frame-time array, not hundreds of full ring objects.
const INSTRUMENT = `(() => {
  const advancesNow = () => (window.__ring && Number.isInteger(window.__ring.advances)
    ? window.__ring.advances : 0);
  const lat = window.__lat = { timeOrigin: performance.timeOrigin, keys: [], rafs: [],
    hits: [], rings: [], frameTimes: [], states: [], paints: 0 };
  const frameMap = new Map();
  const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = callback => raf(stamp => {
    const start = performance.now();
    const advances = advancesNow();
    const paints = lat.paints;
    callback(stamp);
    lat.rafs.push([stamp, start, advancesNow() - advances, lat.paints - paints]);
    const ring = window.__ring;
    if (!ring) return;
    const last = lat.rings.at(-1);
    if (!last || last.advances !== ring.advances) {
      lat.rings.push({ at: performance.now(), advances: ring.advances, fill: ring.fill,
        underruns: ring.underruns, drops: ring.drops, received: ring.received });
      if (lat.rings.length > 4096) lat.rings.shift();
    }
    if (Array.isArray(ring.frameTimes)) {
      let added = false;
      for (const entry of ring.frameTimes) {
        if (!frameMap.has(entry.at)) { frameMap.set(entry.at, entry); added = true; }
      }
      if (added) lat.frameTimes = [...frameMap.values()].sort((a, b) => a.at - b.at);
    }
  });
  // The option text sits in source rows 194-198; watch 190-202 of the widened picture.
  const FIRST = 190, LAST = 202;
  let lastBand = null;
  let armed = null;
  const put = CanvasRenderingContext2D.prototype.putImageData;
  CanvasRenderingContext2D.prototype.putImageData = function (image, ...rest) {
    put.call(this, image, ...rest);
    if (image.height !== 242) return;
    lat.paints += 1;
    const band = image.data.slice(FIRST * image.width * 4, (LAST + 1) * image.width * 4);
    if (armed && armed.base.length === band.length) {
      let changed = 0;
      for (let at = 0; at < band.length; at += 4) {
        if (Math.abs(band[at] - armed.base[at]) > 24 || Math.abs(band[at + 1] - armed.base[at + 1]) > 24
            || Math.abs(band[at + 2] - armed.base[at + 2]) > 24) changed += 1;
      }
      if (changed >= 8) {
        lat.hits.push({ key: armed.key, paint: performance.now(), advances: advancesNow() - armed.advances });
        armed = null;
      }
    }
    lastBand = band;
  };
  addEventListener("keydown", event => {
    if (event.repeat || (event.code !== "ArrowLeft" && event.code !== "ArrowRight")) return;
    const key = { stamp: event.timeStamp, dispatched: performance.now(), code: event.code,
      advances: advancesNow() };
    lat.keys.push(key);
    if (lastBand) armed = { key, base: lastBand, advances: key.advances };
  }, true);
  document.addEventListener("DOMContentLoaded", () => {
    const status = document.querySelector("#status");
    new MutationObserver(() => lat.states.push([performance.now(), status.textContent.split(" ")[0]]))
      .observe(status, { childList: true });
  });
})()`;

async function browserStep(dir, cart, probe, options) {
  checkDist();
  const server = await createPlayerServer({ root: DIST, port: 0 });
  const url = `http://127.0.0.1:${server.address().port}/`;
  console.log("Opening a Chrome window for about 90 s. Leave it in front and do not type into it.");
  const chrome = await launchChrome([
    "--window-size=1280,900", "--autoplay-policy=no-user-gesture-required",
    // Phase 17 finding: an unfocused or occluded headed window is treated as
    // backgrounded, which stops rAF and pauses the game mid-measurement.
    "--disable-backgrounding-occluded-windows", "--disable-renderer-backgrounding",
  ], { headed: true });
  try {
    const { page } = chrome;
    await page.send("Runtime.enable");
    await page.send("Page.enable");
    await page.send("Page.bringToFront");
    await page.send("Page.addScriptToEvaluateOnNewDocument", { source: INSTRUMENT });
    await page.send("Page.navigate", { url });
    await waitFor(() => page.evaluate(
      "document.readyState === 'complete' && !!document.querySelector('#file')"), "the page");
    const { root } = await page.send("DOM.getDocument");
    const { nodeId } = await page.send("DOM.querySelector", { nodeId: root.nodeId, selector: "#file" });
    await page.send("DOM.setFileInputFiles", { nodeId, files: [cart.path] });
    await waitFor(() => page.evaluate(
      "document.querySelector('#status').textContent.startsWith('Playing ')"), "the game to play", 30000);
    // Mute with a real click; the page hands focus back to the canvas.
    const { x, y } = await page.evaluate(`(() => {
      const rect = document.querySelector("#mute").getBoundingClientRect();
      return { x: rect.left + rect.width / 2, y: rect.top + rect.height / 2 };
    })()`);
    for (const type of ["mousePressed", "mouseReleased"]) {
      await page.send("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 });
    }
    const loadedAt = await page.evaluate("performance.now()");
    const screen = await runProbe(probe, [
      "--pid", String(chrome.pid), "--trials", String(options.trials), "--seconds", String(options.seconds),
      "--key", String(KEY.left), "--alt-key", String(KEY.right), "--reset-key", String(KEY.returnKey),
      "--warmup-ms", "6000",
    ], join(dir, "browser-screen.json"));
    const pageLog = await page.evaluate(`({ ...window.__lat, loadedAt: ${loadedAt},
      focused: document.hasFocus(), crossOriginIsolated: window.crossOriginIsolated })`);
    writeFileSync(join(dir, "browser-page.json"), JSON.stringify(pageLog));
    return screen;
  } finally {
    await chrome.close().catch(() => {});
    server.close();
  }
}

function pids(name) {
  try {
    return new Set(execFileSync("pgrep", ["-x", name]).toString().trim().split("\n").filter(Boolean).map(Number));
  } catch {
    return new Set();
  }
}

async function nativeStep(dir, cart, probe, options) {
  if (!existsSync(join(APP, "Contents/MacOS/libfuturo_player"))) {
    die("the LibFuturo app is not installed in ~/Applications (scripts/check-macos-player.sh --build installs it).");
  }
  const before = pids("libfuturo_player");
  console.log("Opening the LibFuturo app for about 90 s. Leave it in front and do not type into it.");
  execFileSync("open", ["-n", "-a", APP, "--args", "--content", cart.path]);
  const pid = await waitFor(() => [...pids("libfuturo_player")].find(id => !before.has(id)),
    "the LibFuturo app to start", 15000);
  try {
    return await runProbe(probe, [
      "--pid", String(pid), "--trials", String(options.trials), "--seconds", String(options.seconds),
      "--key", String(KEY.left), "--alt-key", String(KEY.right), "--reset-key", String(KEY.r),
      "--warmup-ms", "6000",
    ], join(dir, "native-screen.json"));
  } catch (error) {
    throw new Error(`${error.message}. If macOS asked whether LibFuturo may open files in the `
      + "folder that holds the cartridge, allow it (System Settings > Privacy & Security > "
      + "Files and Folders), then run again with --reuse latest --only native.");
  } finally {
    // Only the instance this run opened.
    try {
      process.kill(pid, "SIGTERM");
      await waitFor(() => !pids("libfuturo_player").has(pid), "the app to quit", 10000);
    } catch {
      try { process.kill(pid, "SIGKILL"); } catch { /* already gone */ }
    }
  }
}

// --- analysis ---------------------------------------------------------------

function stats(values) {
  if (values.length === 0) return { n: 0 };
  const sorted = [...values].sort((a, b) => a - b);
  const at = q => sorted[Math.min(sorted.length - 1, Math.max(0, Math.ceil(q * sorted.length) - 1))];
  const round = value => Math.round(value * 10) / 10;
  return {
    n: sorted.length, median: round(at(0.5)), p95: round(at(0.95)), p99: round(at(0.99)),
    min: round(sorted[0]), max: round(sorted.at(-1)),
    mean: round(sorted.reduce((sum, value) => sum + value, 0) / sorted.length),
  };
}

// A press counts for the native run when the target was in front: by
// Accessibility for the app. The browser leg never uses this rule (D-13); it
// uses `browserAcceptance`, which requires the page itself to confirm (WR-02).
const inFront = press => press.active && !press.refocused;

function latency(screen, counts = inFront) {
  const presses = screen.presses ?? [];
  const valid = presses.filter(press => counts(press) && press.display !== undefined);
  return {
    presses: presses.length,
    excluded: presses.filter(press => !counts(press)).length,
    no_response_within_600ms: presses.filter(press => counts(press) && press.display === undefined).length,
    key_to_capture_ms: stats(valid.map(press => press.display - press.t0)),
  };
}

/** Spacing of distinct pictures in the captured window. */
function cadence(screen, ideal) {
  const frames = screen.cadence.frames.filter(frame => frame[2] > 0);
  const intervals = frames.slice(1).map((frame, index) => frame[0] - frames[index][0]);
  const seconds = (screen.cadence.end - screen.cadence.start) / 1000;
  const bins = { under_12ms: 0, one_frame: 0, two_frames: 0, three_frames: 0, four_or_more: 0 };
  const offGrid = [];
  for (const interval of intervals) {
    const k = interval / FRAME_MS;
    if (interval < 12) bins.under_12ms += 1;
    else if (k < 1.5) bins.one_frame += 1;
    else if (k < 2.5) bins.two_frames += 1;
    else if (k < 3.5) bins.three_frames += 1;
    else bins.four_or_more += 1;
    if (interval >= 12) offGrid.push(Math.abs(interval - Math.round(k) * FRAME_MS));
  }
  const result = {
    seconds: Math.round(seconds * 10) / 10,
    distinct_pictures: frames.length,
    distinct_per_second: Math.round((frames.length / seconds) * 100) / 100,
    interval_ms: stats(intervals),
    interval_bins: bins,
    long_over_36ms: intervals.filter(value => value > 36).length,
    distance_from_frame_grid_ms: stats(offGrid),
    in_front_at_end: screen.cadence.active_at_end,
  };
  if (ideal) {
    // The game itself changes the picture on only some frames (core, no input).
    const changes = Object.values(ideal).reduce((sum, count) => sum + count, 0) + 1;
    result.core_changes_per_second = Math.round((changes / 2100) * (1000 / FRAME_MS) * 100) / 100;
  }
  return result;
}

// Emulated frames per second from the worker-clock frame times: the advance
// delta over the emission-time span. No display quantization and no port.
function emulatedFps(frameTimes) {
  if (!frameTimes || frameTimes.length < 2) return null;
  const first = frameTimes[0];
  const last = frameTimes[frameTimes.length - 1];
  const seconds = (last.at - first.at) / 1000;
  if (!(seconds > 0)) return null;
  return Math.round(((last.advances - first.advances) / seconds) * 100) / 100;
}

// The console-grid block (D-10, W4). The frame times are on the worker's clock;
// the ring's own `at` is wall-clock and is not a clock reference. Align the two
// clocks with the last ring and the last frame-time entry it already covers,
// then keep only the entries inside the probe's capture window. No aligned pair,
// or an empty window, is n: 0 and a failure, never a vacuous pass.
function gridBlock(page, cadenceFrom, cadenceTo, refreshIntervalMs) {
  const frameTimes = page.frameTimes ?? [];
  const lastRing = (page.rings ?? []).at(-1);
  let align = null;
  let offset = null;
  if (lastRing && frameTimes.length > 0) {
    for (let index = frameTimes.length - 1; index >= 0; index -= 1) {
      const entry = frameTimes[index];
      if (entry.advances <= lastRing.advances) {
        offset = lastRing.at - entry.at;
        align = {
          ring_advances: lastRing.advances,
          entry_advances: entry.advances,
          lag_advances: lastRing.advances - entry.advances,
        };
        break;
      }
    }
  }
  const windowed = offset === null ? [] : frameTimes
    .map(entry => ({ at: entry.at + offset, advances: entry.advances }))
    .filter(entry => entry.at >= cadenceFrom && entry.at <= cadenceTo);
  const grid = gridStats(windowed, FRAME_MS);
  const round = value => Math.round(value * 10) / 10;
  return {
    from_page_ms: round(cadenceFrom),
    to_page_ms: round(cadenceTo),
    seconds: round((cadenceTo - cadenceFrom) / 1000),
    warmup_ms: 6000,
    offset_ms: offset === null ? null : Math.round(offset * 10) / 10,
    align,
    ...grid,
    pass: meetsGrid(grid, refreshIntervalMs),
  };
}

function browserPage(page, screen) {
  const probeEpoch = time => screen.clock.epoch_ms + (time - screen.clock.mach_ms);
  const start = page.timeOrigin + 0;
  const cadenceFrom = probeEpoch(screen.cadence.start) - start;
  const cadenceTo = probeEpoch(screen.cadence.end) - start;
  const rafs = page.rafs.filter(([stamp]) => stamp >= cadenceFrom && stamp <= cadenceTo);
  const refresh = rafs.slice(1).map((raf, index) => raf[0] - rafs[index][0]);
  const perRefresh = {};
  for (const raf of rafs) perRefresh[raf[2]] = (perRefresh[raf[2]] ?? 0) + 1;
  const sorted = [...refresh].sort((a, b) => a - b);
  const refreshInterval = sorted.length ? sorted[sorted.length >> 1] : null;
  const rings = (page.rings ?? []).filter(ring => ring.at >= cadenceFrom && ring.at <= cadenceTo);
  const result = {
    display_refresh_hz: refreshInterval ? Math.round((1000 / refreshInterval) * 100) / 100 : null,
    refresh_interval_ms: stats(refresh),
    emulated_frames_per_refresh: perRefresh,
    emulated_fps: emulatedFps(page.frameTimes),
    audio_underruns: rings.length ? rings.at(-1).underruns - rings[0].underruns : null,
    audio_drops: rings.length ? rings.at(-1).drops - rings[0].drops : null,
    audio_ring_fill_ms: stats(rings.map(ring => ring.fill / 48)),
    states_seen: [...new Set(page.states.map(state => state[1]))],
    crossOriginIsolated: page.crossOriginIsolated ?? null,
  };

  // Each valid timed press: where its time went, on the page's clock. The
  // retired "wait for the sampling rAF" component is gone: the key is posted at
  // the event (D-01, D-18).
  const parts = { key_to_dispatch: [], event_stamp_vs_post: [], dispatch_to_changed_paint: [],
    key_to_changed_paint: [], paint_to_capture: [], emulated_frames: [] };
  for (const press of screen.presses ?? []) {
    if (press.display === undefined) continue;
    const t0 = probeEpoch(press.t0) - start;
    const key = pageKeyFor(page, screen, press);
    if (!key) continue;
    const hit = page.hits.find(entry => entry.key.dispatched === key.dispatched);
    if (!hit) continue;
    parts.key_to_dispatch.push(key.dispatched - t0);
    parts.event_stamp_vs_post.push(key.stamp - t0);
    parts.dispatch_to_changed_paint.push(hit.paint - key.dispatched);
    parts.key_to_changed_paint.push(hit.paint - t0);
    // Only where the capture followed the paint: earlier ones matched something else.
    const toCapture = probeEpoch(press.display) - start - hit.paint;
    if (toCapture >= -1) parts.paint_to_capture.push(toCapture);
    parts.emulated_frames.push(hit.advances);
  }
  result.press_breakdown_ms = Object.fromEntries(
    Object.entries(parts).map(([name, values]) => [name, stats(values)]));
  result.grid = gridBlock(page, cadenceFrom, cadenceTo, refreshInterval);
  return result;
}

// The accepted key-to-capture values per host, in trial order. The browser uses
// `browserAcceptance` and the native run `active && !refocused` (D-13).
function acceptedLatencies(screen, counts) {
  return (screen?.presses ?? [])
    .filter(press => counts(press) && press.display !== undefined)
    .map(press => press.display - press.t0);
}

// INP-02's acceptance statistic (D-14): median(browser) - median(native) over
// the accepted presses, with n per host. The per-index paired differences and
// the p95 delta are secondary; no p95 threshold is invented. The floor's median
// is the method floor beside both.
function deltaSummary(browser, native, browserRule, floor) {
  if (!browser || !native) return null;
  const browserValues = acceptedLatencies(browser, browserRule);
  const nativeValues = acceptedLatencies(native, inFront);
  const browserStats = stats(browserValues);
  const nativeStats = stats(nativeValues);
  const paired = [];
  for (let index = 0; index < Math.min(browserValues.length, nativeValues.length); index += 1) {
    paired.push(browserValues[index] - nativeValues[index]);
  }
  const floorStats = floor ? latency(floor).key_to_capture_ms : null;
  const medianDelta = browserStats.n > 0 && nativeStats.n > 0
    ? Math.round((browserStats.median - nativeStats.median) * 10) / 10 : null;
  const pairedStats = paired.length ? stats(paired) : null;
  return {
    median_ms: medianDelta,
    browser_n: browserStats.n,
    native_n: nativeStats.n,
    paired_median_ms: pairedStats?.median ?? null,
    paired_p95_ms: pairedStats?.p95 ?? null,
    floor_median_ms: floorStats?.n ? floorStats.median : null,
    bound_ms: 5.0,
    pass: medianDelta !== null && medianDelta <= 5.0
      && browserStats.n >= 30 && nativeStats.n >= 30,
  };
}

function floorSummary(screen) {
  const { interval_ms: intervals, interval_bins: bins, distance_from_frame_grid_ms: grid } =
    cadence(screen, null);
  return { ...latency(screen), bar_60hz_interval_ms: intervals, bar_60hz_interval_bins: bins,
    bar_60hz_distance_from_grid_ms: grid, display_max_fps: screen.display_max_fps };
}

function coreSummary(core) {
  if (!core) return null;
  const frames = list => stats(list.map(j => j + 1));
  return {
    build: core.build ?? "wasm",
    title_left_frames: frames(core.title), option_right_frames: frames(core.menu),
    game_rotate_frames: frames(core.game), game_picture_change_gaps: core.game_change_gaps,
  };
}

function readJson(dir, name) {
  const file = join(dir, name);
  return existsSync(file) ? JSON.parse(readFileSync(file, "utf8")) : null;
}

function summarize(dir, cart) {
  const coreWasm = readJson(dir, "core-wasm.json");
  const coreNative = readJson(dir, "core-native.json");
  const floor = readJson(dir, "floor-screen.json");
  const browser = readJson(dir, "browser-screen.json");
  const page = readJson(dir, "browser-page.json");
  const native = readJson(dir, "native-screen.json");
  // The browser leg is judged only by the page (D-13). A null page log or a
  // paused page invalidates the leg and excludes every press; it never falls
  // back to the native in-front rule (WR-02).
  const browserAccept = browser ? browserAcceptance(page, browser) : null;
  const browserRule = browserAccept ? browserAccept.accepts : null;
  const summary = {
    cartridge: { system: "Atari 7800 NTSC", bytes: CART_BYTES, sha256_prefix: cart.sha256.slice(0, 12) },
    frame_ms: Math.round(FRAME_MS * 1000) / 1000,
    method: "CGEvent key posted to the app's pid; ScreenCaptureKit window capture (points, BGRA); "
      + "times from mach_absolute_time. Capture time is when WindowServer composited the window, "
      + "not panel scanout.",
    core: { browser_wasm: coreSummary(coreWasm), native: coreSummary(coreNative) },
    floor: floor ? floorSummary(floor) : null,
    browser: browser ? {
      ...latency(browser, browserRule),
      // The rule actually used and whether the page confirmed it. A paused page
      // inside the measured window is recorded as invalid with its reason, not
      // silently swapped for the native rule (WR-02, D-14).
      rule: browserAccept.rule,
      unconfirmed: browserAccept.unconfirmed,
      exclusion_reason: browserAccept.reason,
      active_at_start: browser.active_at_start,
      // States outside the measured press window are reported, not invalidating.
      window: browserAccept.window,
      states_outside_window: browserAccept.outOfWindowStates.length,
      states_outside_window_words: [...new Set(browserAccept.outOfWindowStates.map(([, word]) => word))],
      cadence: cadence(browser, coreWasm?.game_change_gaps),
      page: page ? browserPage(page, browser) : null,
      window_points: browser.window_points,
    } : null,
    native: native ? {
      ...latency(native),
      cadence: cadence(native, coreNative?.game_change_gaps ?? coreWasm?.game_change_gaps),
      window_points: native.window_points,
    } : null,
    delta: deltaSummary(browser, native, browserRule, floor),
  };
  writeFileSync(join(dir, "summary.json"), `${JSON.stringify(summary, null, 2)}\n`);
  return summary;
}

// --- main -------------------------------------------------------------------

const options = parseArguments(process.argv.slice(2));
const cart = checkCartridge(cartridgePath(options));
console.log(`cartridge OK: NTSC Atari 7800, ${CART_BYTES} bytes, sha256 ${cart.sha256.slice(0, 12)}...`);

let dir;
if (options.reuse) {
  const resolved = resolveReuseDir(options.reuse, EVIDENCE);
  if (resolved.error) die(resolved.error);
  dir = resolved.dir;
  if (!existsSync(dir) || dir === EVIDENCE) die("--reuse: no such evidence directory");
} else {
  const stamp = new Date().toISOString().replace(/[-:]/g, "").replace("T", "-").slice(0, 15);
  dir = join(EVIDENCE, stamp);
  mkdirSync(dir, { recursive: true });
}
const have = name => existsSync(join(dir, name));
const steps = options.only;
const probe = steps.some(step => step !== "core") ? buildProbe() : null;

if (steps.includes("core") && !have("core-wasm.json")) {
  checkDist();
  console.log("Core frames of latency, headless (about a minute)...");
  await coreStep(dir, cart);
}
if (steps.includes("floor") && !have("floor-screen.json")) await floorStep(dir, probe);
if (steps.includes("browser") && !have("browser-screen.json")) {
  let screen;
  try {
    screen = await browserStep(dir, cart, probe, options);
  } catch (error) {
    // The probe exits non-zero with the named error, so the guard below never
    // runs on that path; surface the recovery hint here instead.
    if (/target_not_frontmost/.test(error.message)) {
      die("the browser target was not frontmost (target_not_frontmost); "
        + "close other Chrome instances and grant the terminal Accessibility");
    }
    throw error;
  }
  // The probe records whether the target was frontmost at start. A browser leg
  // that ran on an unfocused or occluded page is a named failure before any
  // press analysis, never a silent 0/40 (D-13, N8).
  if (screen.active_at_start !== true) {
    die("the browser target was not frontmost (target_not_frontmost); "
      + "close other Chrome instances and grant the terminal Accessibility");
  }
}
if (steps.includes("native") && !have("native-screen.json")) {
  await delay(1000);
  await nativeStep(dir, cart, probe, options);
}

const summary = summarize(dir, cart);
console.log(JSON.stringify(summary, null, 2));
console.log(`evidence: ${dir.slice(ROOT.length)}`);
