// SPDX-License-Identifier: Apache-2.0
// Node runner for the worker spike. `--wiring` proves the end-to-end path
// headlessly and writes one machine-readable record; `--probes` answers the
// port-transfer and Emscripten-glue questions; `--plan` prints the six-rate
// matrix without opening a window; `--gate` runs the six-rate headed matrix and
// writes the gate evidence; `--soak [SECONDS]` runs one headed 60 Hz schedule of
// arbitrary length (default 300 s) through the same measurement path, so the
// gate instrument's robustness over a long single run is observable; `--key-smoke`
// proves headlessly that an arrow key changes the canvas. The six-rate gate is
// one phase-gate run, never per commit.
import { execFileSync } from "node:child_process";
import { existsSync } from "node:fs";
import { mkdir, writeFile } from "node:fs/promises";
import { release as osRelease } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

import { AudioRing } from "../../examples/browser-player/audio-worklet.mjs";
import { createPacer } from "../../examples/browser-player/pacing.mjs";
import { launchChrome, waitFor } from "../web-module/cdp.mjs";
import {
  LATENCY_REFRESH_RATES, simulateProducerClock, timestamps,
} from "../web-module/pacing-sim.mjs";
import { createSpikeServer } from "./server.mjs";
import {
  compareKeyPicture, evaluateRate, evaluateSoak, evidenceShape, modelDeliveryMs, summarizeRate,
  tailStats,
} from "./spike-helpers.mjs";

const SPIKE_ROOT = fileURLToPath(new URL(".", import.meta.url));
const REPO_ROOT = fileURLToPath(new URL("../../", import.meta.url));
const DEFAULT_WIRING_JSON = join(REPO_ROOT, ".local/playtest/spike/latest/wiring.json");
const DEFAULT_PROBES_JSON = join(REPO_ROOT, ".local/playtest/spike/latest/probes.json");
const EVIDENCE_ROOT = join(REPO_ROOT, ".local/playtest/spike");

// One fixed seed per rate for the headed run, and the ten fixed model seeds
// (the same ten Phase 17 used). The criterion says 60 s at six rates; the
// model's ten seeds are simulated, not ten headed runs per rate.
export const RATE_SEEDS = [7, 11, 13, 17, 19, 23];
export const SEEDS = [1, 2, 3, 5, 7, 11, 13, 17, 19, 23];

const LIMITS = "One 60 s headed run per rate, each with a distinct seed from RATE_SEEDS "
  + `[${RATE_SEEDS.join(", ")}], plus the Node producer-clock model over all 10 fixed seeds `
  + `[${SEEDS.join(", ")}] per rate with deliveryMs = max(p95, 1). Display callbacks are the `
  + "pacing-sim model, not a forced real display; the audio production is a pure-JS synthetic "
  + "core. One machine; the absolute picture-to-sound calibration is Phase 24 (LAT-05).";

const USAGE = "usage: node tests/web-worker-spike/run.mjs "
  + "(--wiring | --probes | --gate [--key-picture] | --key-smoke | --plan | --soak [SECONDS] "
  + "| --shipped-wiring | --shipped-gate) [--json PATH]";

export function parseSpikeArgs(argv) {
  const options = {
    wiring: false, probes: false, gate: false, keyPicture: false, plan: false, keySmoke: false,
    soak: undefined, jsonPath: undefined, shippedWiring: false, shippedGate: false,
  };
  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    if (flag === "--wiring") options.wiring = true;
    else if (flag === "--probes") options.probes = true;
    else if (flag === "--gate") options.gate = true;
    else if (flag === "--key-picture") options.keyPicture = true;
    else if (flag === "--plan") options.plan = true;
    else if (flag === "--key-smoke") options.keySmoke = true;
    else if (flag === "--shipped-wiring") options.shippedWiring = true;
    else if (flag === "--shipped-gate") options.shippedGate = true;
    else if (flag === "--soak") {
      if (options.soak !== undefined) throw new Error("--soak was given more than once");
      const value = argv[index + 1];
      if (value === undefined || value.startsWith("--")) {
        // The flag with no value means the documented default soak length.
        options.soak = 300;
      } else {
        if (!/^\d+$/.test(value) || Number(value) <= 0) {
          throw new Error(`--soak needs a positive integer number of seconds, got ${JSON.stringify(value)}`);
        }
        options.soak = Number(value);
        index += 1;
      }
    } else if (flag === "--json") {
      if (options.jsonPath !== undefined) throw new Error("--json was given more than once");
      const value = argv[index + 1];
      if (value === undefined || value.startsWith("--")) throw new Error("--json needs a path");
      options.jsonPath = value;
      index += 1;
    } else {
      throw new Error(`unknown option ${flag}`);
    }
  }
  if (options.gate && options.plan) throw new Error("--gate and --plan cannot be combined");
  if (options.gate && (options.wiring || options.probes || options.keySmoke)) {
    throw new Error("--gate cannot be combined with --wiring, --probes or --key-smoke");
  }
  if (options.shippedWiring && options.shippedGate) {
    throw new Error("--shipped-wiring and --shipped-gate cannot be combined");
  }
  if (options.shippedWiring || options.shippedGate) {
    const other = options.wiring || options.probes || options.gate || options.plan
      || options.keySmoke || options.keyPicture || options.soak !== undefined;
    if (other) {
      throw new Error("--shipped-wiring and --shipped-gate cannot be combined with "
        + "--wiring, --probes, --gate, --plan, --key-smoke, --key-picture or --soak");
    }
  }
  if (options.soak !== undefined
    && (options.gate || options.plan || options.wiring
      || options.probes || options.keySmoke || options.keyPicture)) {
    throw new Error("--soak cannot be combined with --gate, --plan, --wiring, "
      + "--probes, --key-smoke or --key-picture");
  }
  if (options.keyPicture && !options.gate) throw new Error("--key-picture needs --gate");
  return options;
}

async function writeRecord(path, record) {
  await mkdir(dirname(path), { recursive: true });
  await writeFile(path, `${JSON.stringify(record, null, 2)}\n`);
}

// Collect page exceptions, console errors/asserts and log errors, matching the
// existing smoke runner so a failed run is a recorded failure, not a timeout.
function watchConsole(page) {
  const errors = [];
  page.onEvent((method, params) => {
    if (method === "Runtime.exceptionThrown") errors.push(params.exceptionDetails.text);
    if (method === "Runtime.consoleAPICalled" && ["error", "assert"].includes(params.type)) {
      errors.push(params.args.map(arg => arg.value ?? arg.description).join(" "));
    }
    if (method === "Log.entryAdded" && params.entry.level === "error") {
      errors.push(`${params.entry.text} ${params.entry.url ?? ""}`);
    }
  });
  return errors;
}

const READ_SPIKE = `(() => {
  const s = window.__spike;
  if (!s) return null;
  return {
    ready: s.ready, done: s.done, files: s.files, crossOriginIsolated: s.crossOriginIsolated,
    sampleRate: s.sampleRate, contextState: s.contextState, startAt: s.startAt,
    reports: s.reports, finalReports: s.finalReports ?? null,
    tails: s.tails, errors: s.errors, presented: s.presented,
    refreshHz: s.refreshHz, intervals: s.intervals,
  };
})()`;

// The rate reader shared by the spike gate and the shipped-module gate: only
// `window[gateName]` differs, so the six-rate loop is not copied.
function readExpression(gateName) {
  return `(() => {
    const s = window[${JSON.stringify(gateName)}];
    if (!s) return null;
    return {
      ready: s.ready, done: s.done, files: s.files, crossOriginIsolated: s.crossOriginIsolated,
      startAt: s.startAt, reports: s.reports, finalReports: s.finalReports ?? null,
      tails: s.tails, errors: s.errors, presented: s.presented,
      refreshHz: s.refreshHz, intervals: s.intervals,
    };
  })()`;
}

function median(values) {
  const sorted = [...values].sort((a, b) => a - b);
  return sorted[sorted.length >> 1];
}

function gitHead() {
  try {
    return execFileSync("git", ["rev-parse", "HEAD"], { cwd: REPO_ROOT }).toString().trim();
  } catch {
    return "unknown";
  }
}

function macOSVersion() {
  try {
    return execFileSync("sw_vers", ["-productVersion"]).toString().trim();
  } catch {
    return osRelease();
  }
}

function printPlan() {
  const lines = [
    "spike gate plan",
    `rates (${LATENCY_REFRESH_RATES.length}, in order):`,
    ...LATENCY_REFRESH_RATES.map((rate, index) => `  ${rate} Hz  seed ${RATE_SEEDS[index]}`),
    `rate seeds: ${RATE_SEEDS.length}`,
    "run: 60 s per rate after a 2 s warm-up",
    "ring: target 1152 samples (24 ms), capacity 4800 samples (100 ms) at 48 kHz",
    "tail: Date.now() on both sides of the worker->worklet hop; p50/p95/max; a negative tail fails",
    `model: ${SEEDS.length} fixed seeds [${SEEDS.join(", ")}] per rate, deliveryMs = max(p95, 1)`,
    "key-to-picture baseline: 58.4 ms median / 75.0 ms p95 (Phase 17)",
  ];
  process.stdout.write(`${lines.join("\n")}\n`);
}

async function runWiring(options) {
  const { server, port, setSchedule } = await createSpikeServer({ root: SPIKE_ROOT });
  setSchedule({ rate: 60, seed: 7, seconds: 3, times: timestamps(60, 3, { seed: 7 }) });
  const url = `http://127.0.0.1:${port}/`;
  let chrome;
  try {
    chrome = await launchChrome(["--autoplay-policy=no-user-gesture-required"], { headed: false });
    const page = chrome.page;
    const consoleErrors = watchConsole(page);
    await page.send("Runtime.enable");
    await page.send("Log.enable");
    await page.send("Page.enable");
    await page.send("Page.navigate", { url });
    await waitFor(
      () => page.evaluate("Boolean(window.__spike && (window.__spike.done || window.__spike.errors.length > 0))"),
      "the spike to finish", 30000);

    const spike = await page.evaluate(READ_SPIKE);
    if (!spike) throw new Error("the page exposed no window.__spike");
    const summary = tailStats(spike.tails);
    const failures = [];
    if (spike.crossOriginIsolated !== false) failures.push("crossOriginIsolated is not false");
    if (!/^spike-worker\.[0-9a-f]{16}\.mjs$/.test(spike.files.worker)) {
      failures.push(`worker is not digest-renamed: ${spike.files.worker}`);
    }
    if (!(spike.reports.length > 0)) failures.push("no worklet report");
    if (!(spike.tails.length > 0)) failures.push("no tail sample");
    if (spike.errors.length !== 0) failures.push(`page/worker errors: ${spike.errors.join("; ")}`);
    if (consoleErrors.length !== 0) failures.push(`console errors: ${consoleErrors.join("; ")}`);

    const record = {
      command: "wiring",
      recordedAt: new Date().toISOString(),
      worker: spike.files.worker,
      crossOriginIsolated: spike.crossOriginIsolated,
      sampleRate: spike.sampleRate,
      contextState: spike.contextState,
      reports: spike.reports.length,
      tails: spike.tails.length,
      tail: summary,
      firstReport: spike.reports[0] ?? null,
      presented: spike.presented,
      errors: spike.errors,
      consoleErrors,
      pass: failures.length === 0,
      failures,
    };
    await writeRecord(DEFAULT_WIRING_JSON, record);
    if (options.jsonPath) await writeRecord(options.jsonPath, record);
    process.stdout.write(`${JSON.stringify(record, null, 2)}\n`);
    if (failures.length !== 0) process.exitCode = 1;
  } finally {
    if (chrome) {
      try {
        await chrome.page.evaluate("window.__spike && window.__spike.stop && window.__spike.stop()");
      } catch {
        // The page may already be gone.
      }
      await chrome.close();
    }
    await new Promise(resolveClose => server.close(resolveClose));
  }
}

async function runProbes(options) {
  const glue = join(REPO_ROOT, "build/browser-player/dist/libfuturo-a7800.mjs");
  const wasm = join(REPO_ROOT, "build/browser-player/dist/libfuturo-a7800.wasm");
  if (!existsSync(glue) || !existsSync(wasm)) {
    throw new Error(`the built glue is missing; build it first (Phase 17): ${glue}`);
  }
  const { server, port } = await createSpikeServer({ root: SPIKE_ROOT, extraAssets: { glue, wasm } });
  const url = `http://127.0.0.1:${port}/probes.html`;
  let chrome;
  try {
    chrome = await launchChrome(["--autoplay-policy=no-user-gesture-required"], { headed: false });
    const page = chrome.page;
    const consoleErrors = watchConsole(page);
    await page.send("Runtime.enable");
    await page.send("Log.enable");
    await page.send("Page.enable");
    await page.send("Page.navigate", { url });
    await waitFor(
      () => page.evaluate("Boolean(window.__probe && window.__probe.done)"),
      "the probes to finish", 60000);

    const probe = await page.evaluate(`(() => {
      const p = window.__probe;
      if (!p) return null;
      return { port: p.port, glue: p.glue, errors: p.errors, done: p.done };
    })()`);
    if (!probe) throw new Error("the page exposed no window.__probe");

    const failures = [];
    if (probe.port.negative?.name !== "DataCloneError") {
      failures.push(`negative control: ${JSON.stringify(probe.port.negative)}`);
    }
    if (probe.port.intoWorklet !== true) failures.push("a port transferred into the worklet failed");
    if (probe.port.toWorker !== true) failures.push("the node port transferred to a worker failed");
    if (probe.glue.created !== 0) failures.push(`glue _lfweb_create returned ${probe.glue.created}`);
    if (typeof probe.glue.coreId !== "string" || probe.glue.coreId.length === 0) {
      failures.push("the glue reported an empty coreId");
    }
    if (probe.errors.length !== 0) failures.push(`probe errors: ${probe.errors.join("; ")}`);
    if (consoleErrors.length !== 0) failures.push(`console errors: ${consoleErrors.join("; ")}`);

    const record = {
      command: "probes",
      recordedAt: new Date().toISOString(),
      port: probe.port,
      glue: probe.glue,
      errors: probe.errors,
      consoleErrors,
      pass: failures.length === 0,
      failures,
    };
    await writeRecord(DEFAULT_PROBES_JSON, record);
    if (options.jsonPath) await writeRecord(options.jsonPath, record);
    process.stdout.write(`${JSON.stringify(record, null, 2)}\n`);
    if (failures.length !== 0) process.exitCode = 1;
  } finally {
    if (chrome) {
      try {
        await chrome.page.evaluate("window.__probeStop && window.__probeStop()");
      } catch {
        // The page may already be gone.
      }
      await chrome.close();
    }
    await new Promise(resolveClose => server.close(resolveClose));
  }
}

// Headless proof that an arrow key changes the canvas and reaches exactly one
// key handler. The schedule has no display callbacks, so the only paint is the
// deterministic block change.
async function runKeySmoke(options) {
  const { server, port, setSchedule } = await createSpikeServer({ root: SPIKE_ROOT });
  setSchedule({ rate: 60, seed: 7, seconds: 0, stopAfterSeconds: null, times: [] });
  const url = `http://127.0.0.1:${port}/`;
  let chrome;
  try {
    chrome = await launchChrome(["--autoplay-policy=no-user-gesture-required"], { headed: false });
    const page = chrome.page;
    const consoleErrors = watchConsole(page);
    await page.send("Runtime.enable");
    await page.send("Log.enable");
    await page.send("Page.enable");
    await page.send("Page.navigate", { url });
    await waitFor(() => page.evaluate("Boolean(window.__spike && window.__spike.ready)"),
      "the spike page", 30000);

    const before = await page.evaluate("document.querySelector('#screen').toDataURL()");
    await page.send("Input.dispatchKeyEvent", {
      type: "keyDown", code: "ArrowLeft", key: "ArrowLeft",
      windowsVirtualKeyCode: 37, nativeVirtualKeyCode: 123,
    });
    await page.send("Input.dispatchKeyEvent", {
      type: "keyUp", code: "ArrowLeft", key: "ArrowLeft",
      windowsVirtualKeyCode: 37, nativeVirtualKeyCode: 123,
    });
    await waitFor(() => page.evaluate("window.__spike.keys.length >= 1"),
      "the key handler", 5000);
    const after = await page.evaluate("document.querySelector('#screen').toDataURL()");
    const keys = await page.evaluate("window.__spike.keys.length");

    const failures = [];
    if (before === after) failures.push("the arrow key did not change the canvas");
    if (keys !== 1) failures.push(`keys.length is ${keys}, expected 1`);
    if (consoleErrors.length !== 0) failures.push(`console errors: ${consoleErrors.join("; ")}`);

    const record = {
      command: "key-smoke",
      recordedAt: new Date().toISOString(),
      keys,
      changed: before !== after,
      errors: consoleErrors,
      pass: failures.length === 0,
      failures,
    };
    if (options.jsonPath) await writeRecord(options.jsonPath, record);
    process.stdout.write(`${JSON.stringify(record, null, 2)}\n`);
    if (failures.length !== 0) process.exitCode = 1;
  } finally {
    if (chrome) {
      try {
        await chrome.page.evaluate("window.__spike && window.__spike.stop && window.__spike.stop()");
        await chrome.page.evaluate("window.__spike && window.__spike.terminate && window.__spike.terminate()");
      } catch {
        // The page may already be gone.
      }
      await chrome.close();
    }
    await new Promise(resolveClose => server.close(resolveClose));
  }
}

function stamp() {
  return new Date().toISOString().replace(/:/g, "-").replace(/\..*$/, "");
}

// One headed rate run: set the schedule, navigate behind a per-run token
// barrier, wait for the worker's stop/flush, then summarize, model-cross-check
// and evaluate. The six-rate gate, the single-rate soak and the shipped-module
// gate all call this, so the measurement logic (navigation barrier, the rate
// reader, summarizeRate, evaluateRate, model) is shared rather than copied.
// `gateName` selects `window.__spike` (Phase 18) or `window.__gate` (shipped).
async function measureRate({
  page, url, setSchedule, rate, seed, seconds, runId, gateName = "__spike",
}) {
  setSchedule({
    runId, rate, seed, seconds, stopAfterSeconds: seconds,
    times: timestamps(rate, seconds, { seed }),
  });
  await page.send("Page.navigate", { url });
  await page.send("Page.bringToFront");
  await waitFor(
    () => page.evaluate(`Boolean(window[${JSON.stringify(gateName)}] &&
      window[${JSON.stringify(gateName)}].ready &&
      window[${JSON.stringify(gateName)}].runId === ${JSON.stringify(runId)})`),
    `the ${rate} Hz page`, 30000);
  const visible = await page.evaluate("document.visibilityState");
  // Allow the 2 s warm-up and the stop/flush after a run of any length; the
  // gate's 60 s run keeps its 90 s bound.
  await waitFor(
    () => page.evaluate(`Boolean(window[${JSON.stringify(gateName)}] &&
      window[${JSON.stringify(gateName)}].runId === ${JSON.stringify(runId)} &&
      window[${JSON.stringify(gateName)}].done)`),
    `the ${rate} Hz run`, Math.max(90000, (seconds + 30) * 1000));
  const run = await page.evaluate(readExpression(gateName));
  if (!run) throw new Error(`the page exposed no window.${gateName}`);

  const row = summarizeRate(run, { rate, seed, headed: true, displayRefresh: run.refreshHz });
  if (row.tail.n > 0) {
    const deliveryMs = modelDeliveryMs(row.tail.p95);
    let worstMinFillMs = Infinity;
    let modelUnderruns = 0;
    for (const modelSeed of SEEDS) {
      const model = simulateProducerClock({
        AudioRing, createPacer, hz: rate, seed: modelSeed,
        target: 1152, capacity: 4800, deliveryMs, seconds,
      });
      worstMinFillMs = Math.min(worstMinFillMs, model.minFill / 48);
      modelUnderruns += model.underruns;
    }
    row.model = {
      deliveryMs,
      deliverySource: "max(p95, 1)",
      worstMinFillMs,
      underruns: modelUnderruns,
    };
  }
  row.pass = evaluateRate(row).pass;
  return { row, run, visible };
}

async function runGate(options) {
  if (RATE_SEEDS.length !== LATENCY_REFRESH_RATES.length) {
    throw new Error(`RATE_SEEDS has ${RATE_SEEDS.length} seeds, expected ${LATENCY_REFRESH_RATES.length}`);
  }
  const dir = join(EVIDENCE_ROOT, stamp());
  const latest = join(EVIDENCE_ROOT, "latest");
  await mkdir(dir, { recursive: true });
  await mkdir(latest, { recursive: true });

  const { server, port, setSchedule, files } = await createSpikeServer({ root: SPIKE_ROOT });
  const url = `http://127.0.0.1:${port}/`;
  const rows = [];
  const pageErrors = [];
  const gateFailures = [];
  let consoleErrors = [];
  let keyPicture;
  let rawKeyPicture = null;
  let crossOriginIsolated = false;
  let chromeVersion = "";
  let chrome;

  const launchArgs = [
    "--window-size=1280,900",
    "--autoplay-policy=no-user-gesture-required",
    "--disable-backgrounding-occluded-windows",
    "--disable-renderer-backgrounding",
  ];

  try {
    chrome = await launchChrome(launchArgs, { headed: true });
    const page = chrome.page;
    consoleErrors = watchConsole(page);
    await page.send("Runtime.enable");
    await page.send("Log.enable");
    await page.send("Page.enable");
    try {
      chromeVersion = (await page.send("Browser.getVersion")).product;
    } catch {
      chromeVersion = await page.evaluate("navigator.userAgent");
    }

    for (let index = 0; index < LATENCY_REFRESH_RATES.length; index += 1) {
      const rate = LATENCY_REFRESH_RATES[index];
      const seed = RATE_SEEDS[index];
      // A per-run token makes the same-URL reload observable. `Page.navigate`
      // returns at navigation start, so without it a read can land on the
      // previous run's `ready:true, done:true` document.
      const runId = `rate-${index}-${rate}-${seed}`;
      try {
        const { row, run, visible } = await measureRate({
          page, url, setSchedule, rate, seed, seconds: 60, runId,
        });
        if (visible !== "visible") gateFailures.push(`visibility:${rate}`);
        crossOriginIsolated = run.crossOriginIsolated;
        for (const error of run.errors) pageErrors.push(`${rate}: ${error}`);
        rows.push(row);
      } catch (error) {
        pageErrors.push(`${rate}: ${error instanceof Error ? error.message : error}`);
        rows.push({
          rate, seed, headed: true, displayRefresh: 0, seconds: 0,
          underruns: 0, drops: 0, speed: 0, ringMedianMs: 0, ringMinMs: 0, ringMaxMs: 0,
          tail: { n: 0, p50: 0, p95: 0, max: 0 }, model: null, pass: false, failure: "run-error",
        });
      }
    }

    if (options.keyPicture) {
      // The dedicated 60 Hz run stays open until the capture completes; the
      // comparison is the full key-to-capture path against the Phase 17 baseline.
      const seed = RATE_SEEDS[2];
      const keyRunId = `key-picture-${seed}`;
      setSchedule({
        runId: keyRunId, rate: 60, seed, seconds: 120, stopAfterSeconds: null,
        times: timestamps(60, 120, { seed }),
      });
      await page.send("Page.navigate", { url });
      await page.send("Page.bringToFront");
      await waitFor(
        () => page.evaluate(`Boolean(window.__spike && window.__spike.ready &&
          window.__spike.runId === ${JSON.stringify(keyRunId)})`),
        "the key-to-picture page", 30000);
      const visible = await page.evaluate("document.visibilityState");
      if (visible !== "visible") gateFailures.push("visibility:key-picture");
      // Let the ring prime before the probe's 6 s warm-up and timed presses.
      await new Promise(resolveWait => setTimeout(resolveWait, 6000));
      const before = await page.evaluate(`(() => {
        const s = window.__spike;
        return { done: s.done, reports: s.reports.length, errors: s.errors };
      })()`);
      if (before.done || before.reports === 0 || before.errors.length > 0) {
        keyPicture = null;
        for (const error of before.errors) pageErrors.push(`key-picture: ${error}`);
        if (before.done) gateFailures.push("key-picture-worker-stopped");
      } else {
        try {
          const { captureKeyPicture } = await import("./key-picture.mjs");
          // The page log is read after the probe so its key/paint record can
          // confirm the presses (the Phase 17 browser rule); it is also the
          // labelled page-internal component.
          const captured = await captureKeyPicture({
            chromePid: chrome.pid, dir, rate: 60, seed, workerState: "producing",
            readPage: async () => {
              const pageLog = await page.evaluate(
                "({ timeOrigin: performance.timeOrigin, keys: window.__spike.keys, paints: window.__spike.paints })");
              await writeRecord(join(dir, "browser-page.json"), pageLog);
              return { page: pageLog, pageTimeOrigin: pageLog.timeOrigin };
            },
          });
          const after = await page.evaluate(`(() => {
            const s = window.__spike;
            return { done: s.done, reports: s.reports.length, errors: s.errors };
          })()`);
          for (const error of after.errors) pageErrors.push(`key-picture: ${error}`);
          if (after.done || after.reports === 0) {
            captured.workerState = "stopped";
            captured.comparison = compareKeyPicture(captured);
          }
          await writeRecord(join(dir, "key-picture.json"), captured);
          if (captured.n === 0) {
            // A requested capture that produced no accepted result is the
            // plan's null/no-result case, never a scoped pass. Keep the raw
            // file for diagnosis and record the missing capture.
            rawKeyPicture = captured;
            keyPicture = null;
            gateFailures.push("key-picture-no-accepted-presses");
          } else {
            keyPicture = captured;
          }
        } catch (error) {
          keyPicture = null;
          pageErrors.push(`key-picture: ${error instanceof Error ? error.message : error}`);
        }
      }
      // Stop only after the capture; the worker produced throughout.
      try {
        await page.evaluate("window.__spike.stop()");
        await waitFor(() => page.evaluate("Boolean(window.__spike.done)"),
          "the key-to-picture run to stop", 10000);
      } catch {
        // The page may already be gone; the finally still cleans up.
      }
    }

    // Terminate the last worker and let the page release the audio graph.
    try {
      await page.evaluate("window.__spike && window.__spike.terminate && window.__spike.terminate()");
    } catch {
      // The page may already be gone.
    }

    const refresh = rows.map(row => row.displayRefresh).filter(value => Number.isFinite(value) && value > 0);
    const meta = {
      recordedAt: new Date().toISOString(),
      head: gitHead(),
      macOS: macOSVersion(),
      chrome: chromeVersion,
      node: process.version,
      displayRefresh: refresh.length > 0 ? median(refresh) : 0,
      limits: LIMITS,
      headed: true,
      crossOriginIsolated,
      files,
      errors: pageErrors,
      consoleErrors,
    };
    const evidence = keyPicture === undefined
      ? evidenceShape(rows, meta, LATENCY_REFRESH_RATES)
      : evidenceShape(rows, meta, LATENCY_REFRESH_RATES, keyPicture);
    for (const failure of gateFailures) evidence.gate.failures.push(failure);
    if (gateFailures.length > 0) evidence.gate.pass = false;
    if (pageErrors.length > 0) {
      evidence.gate.failures.push("errors");
      evidence.gate.pass = false;
    }
    if (consoleErrors.length > 0) {
      evidence.gate.failures.push("consoleErrors");
      evidence.gate.pass = false;
    }
    if (crossOriginIsolated !== false) {
      evidence.gate.failures.push("crossOriginIsolated");
      evidence.gate.pass = false;
    }

    const summary = {
      recordedAt: evidence.recordedAt,
      command: "gate",
      pass: evidence.gate.pass,
      failures: evidence.gate.failures,
      missing: evidence.gate.missing,
      rates: rows.map(row => ({
        rate: row.rate, seed: row.seed, pass: row.pass,
        underruns: row.underruns, drops: row.drops, speed: row.speed,
        ringMedianMs: row.ringMedianMs, tail: row.tail, model: row.model,
      })),
      keyPicture: keyPicture === undefined ? null : keyPicture,
      keyPictureRaw: rawKeyPicture,
    };

    await writeRecord(join(dir, "gate.json"), evidence);
    await writeRecord(join(latest, "gate.json"), evidence);
    await writeRecord(join(dir, "summary.json"), summary);
    await writeRecord(join(latest, "summary.json"), summary);
    if (options.keyPicture) {
      // Always replace `latest/`: a requested capture that produced no result
      // must not leave a previous run's key-picture block in place.
      const latestKeyPicture = keyPicture ?? rawKeyPicture ?? {
        rate: 60, seed: RATE_SEEDS[2], n: 0, median: 0, p95: 0,
        baseline: { median: 58.4, p95: 75.0 },
        comparison: compareKeyPicture(null),
        noResult: "the key-picture capture produced no result",
      };
      await writeRecord(join(latest, "key-picture.json"), latestKeyPicture);
    }
    if (options.jsonPath) await writeRecord(options.jsonPath, evidence);

    const table = rows.map(row => ({
      rate: row.rate,
      underruns: row.underruns,
      drops: row.drops,
      speed: Number(row.speed.toFixed(6)),
      ringMedianMs: Number(row.ringMedianMs.toFixed(2)),
      ringMinMs: Number(row.ringMinMs.toFixed(2)),
      ringMaxMs: Number(row.ringMaxMs.toFixed(2)),
      tailP50: row.tail.p50,
      tailP95: row.tail.p95,
      tailMax: row.tail.max,
      modelUnderruns: row.model ? row.model.underruns : null,
      pass: row.pass,
    }));
    process.stdout.write(`${JSON.stringify({
      command: "gate",
      evidence: dir.slice(REPO_ROOT.length),
      pass: evidence.gate.pass,
      failures: evidence.gate.failures,
      keyPicture: evidence.keyPicture
        ? { n: evidence.keyPicture.n, median: evidence.keyPicture.median, p95: evidence.keyPicture.p95 }
        : null,
      rates: table,
    }, null, 2)}\n`);
    if (!evidence.gate.pass) process.exitCode = 1;
  } finally {
    if (chrome) await chrome.close().catch(() => {});
    await new Promise(resolveClose => server.close(resolveClose));
  }
}

async function runSoak(options) {
  const seconds = options.soak;
  const rate = 60;
  const seed = RATE_SEEDS[LATENCY_REFRESH_RATES.indexOf(rate)];
  if (seed === undefined) throw new Error(`no RATE_SEEDS entry for ${rate} Hz`);

  const dir = join(EVIDENCE_ROOT, stamp());
  const latest = join(EVIDENCE_ROOT, "latest");
  await mkdir(dir, { recursive: true });
  await mkdir(latest, { recursive: true });

  const { server, port, setSchedule, files } = await createSpikeServer({ root: SPIKE_ROOT });
  const url = `http://127.0.0.1:${port}/`;
  const launchArgs = [
    "--window-size=1280,900",
    "--autoplay-policy=no-user-gesture-required",
    "--disable-backgrounding-occluded-windows",
    "--disable-renderer-backgrounding",
  ];
  const pageErrors = [];
  const visibilityFailures = [];
  let consoleErrors = [];
  let crossOriginIsolated = false;
  let chromeVersion = "";
  let row = null;
  let chrome;

  try {
    chrome = await launchChrome(launchArgs, { headed: true });
    const page = chrome.page;
    consoleErrors = watchConsole(page);
    await page.send("Runtime.enable");
    await page.send("Log.enable");
    await page.send("Page.enable");
    try {
      chromeVersion = (await page.send("Browser.getVersion")).product;
    } catch {
      chromeVersion = await page.evaluate("navigator.userAgent");
    }

    const runId = `soak-${rate}-${seed}-${seconds}`;
    try {
      const measured = await measureRate({
        page, url, setSchedule, rate, seed, seconds, runId,
      });
      row = measured.row;
      if (measured.visible !== "visible") visibilityFailures.push(`visibility:${rate}`);
      crossOriginIsolated = measured.run.crossOriginIsolated;
      for (const error of measured.run.errors) pageErrors.push(`${rate}: ${error}`);
    } catch (error) {
      pageErrors.push(`${rate}: ${error instanceof Error ? error.message : error}`);
      row = {
        rate, seed, headed: true, displayRefresh: 0, seconds: 0,
        underruns: 0, drops: 0, speed: 0, ringMedianMs: 0, ringMinMs: 0, ringMaxMs: 0,
        tail: { n: 0, p50: 0, p95: 0, max: 0 }, model: null, pass: false, failure: "run-error",
      };
    }

    // Terminate the worker and let the page release the audio graph.
    try {
      await page.evaluate("window.__spike && window.__spike.terminate && window.__spike.terminate()");
    } catch {
      // The page may already be gone.
    }

    const verdict = evaluateSoak(row, {
      errors: pageErrors,
      consoleErrors,
      crossOriginIsolated,
      extraFailures: visibilityFailures,
    });
    const evidence = {
      recordedAt: new Date().toISOString(),
      head: gitHead(),
      macOS: macOSVersion(),
      chrome: chromeVersion,
      node: process.version,
      displayRefresh: Number.isFinite(row.displayRefresh) && row.displayRefresh > 0
        ? row.displayRefresh
        : 0,
      limits: LIMITS,
      headed: true,
      crossOriginIsolated,
      files,
      errors: pageErrors,
      consoleErrors,
      soak: { rate, seed, seconds },
      row,
      gate: { pass: verdict.pass, failures: verdict.failures },
    };

    await writeRecord(join(dir, "soak.json"), evidence);
    await writeRecord(join(latest, "soak.json"), evidence);
    if (options.jsonPath) await writeRecord(options.jsonPath, evidence);

    process.stdout.write(`${JSON.stringify({
      command: "soak",
      evidence: dir.slice(REPO_ROOT.length),
      pass: evidence.gate.pass,
      failures: evidence.gate.failures,
      rate,
      seed,
      seconds,
      row,
    }, null, 2)}\n`);
    if (!evidence.gate.pass) process.exitCode = 1;
  } finally {
    if (chrome) await chrome.close().catch(() => {});
    await new Promise(resolveClose => server.close(resolveClose));
  }
}

// The shipped-module gate retargets the Phase 18 method at the shipped worker,
// worklet, protocol, pacer and host, with the completed synthetic core. The
// fixed page files and the synthetic core live beside the runner; the shipped
// modules live in examples/browser-player, so `root` points there and only the
// spike-local files are absolute paths.
function shippedSources() {
  return {
    root: join(REPO_ROOT, "examples/browser-player"),
    sources: {
      fixed: [join(SPIKE_ROOT, "shipped.html"), join(SPIKE_ROOT, "shipped-main.mjs")],
      digested: {
        worker: "core-worker.mjs",
        audioWorklet: "audio-worklet.mjs",
        coreProtocol: "core-protocol.mjs",
        pacing: "pacing.mjs",
        host: "in-process-host.mjs",
        workerHost: "worker-host.mjs",
        syntheticCore: join(SPIKE_ROOT, "synthetic-core.mjs"),
      },
      index: join(SPIKE_ROOT, "shipped.html"),
    },
  };
}

const SHIPPED_LIMITS = "The six rates are simulated display callbacks from the pacing-sim "
  + "model, not a forced physical display; the core is a pure-JS scheduling stand-in that "
  + "implements the shipped host's _lfweb_* surface; one 60 s headed run per rate; the ten-seed "
  + "Node producer model with deliveryMs = max(p95, 1). The real display refresh is recorded "
  + "separately. One machine, one Chrome.";

// Headless proof that the shipped worker, worklet, protocol, pacer and host are
// wired end to end through the adapter with the synthetic core. One 3 s run.
async function runShippedWiring(options) {
  const { server, port, setSchedule, files } = await createSpikeServer(shippedSources());
  setSchedule({ rate: 60, seed: 7, seconds: 3, stopAfterSeconds: 3, times: timestamps(60, 3, { seed: 7 }) });
  const url = `http://127.0.0.1:${port}/`;
  let chrome;
  try {
    chrome = await launchChrome(["--autoplay-policy=no-user-gesture-required"], { headed: false });
    const page = chrome.page;
    const consoleErrors = watchConsole(page);
    await page.send("Runtime.enable");
    await page.send("Log.enable");
    await page.send("Page.enable");
    await page.send("Page.navigate", { url });
    await waitFor(
      () => page.evaluate(
        "Boolean(window.__gate && (window.__gate.done || window.__gate.errors.length > 0))"),
      "the shipped gate to finish", 30000);

    const gate = await page.evaluate(readExpression("__gate"));
    if (!gate) throw new Error("the page exposed no window.__gate");

    const failures = [];
    if (gate.crossOriginIsolated !== false) failures.push("crossOriginIsolated is not false");
    if (!gate.ready) failures.push("the shipped gate never became ready");
    if (!(gate.startAt > 0)) failures.push("startAt is not Date.now()");
    for (const [role, name] of Object.entries(files)) {
      if (gate.files?.[role] !== name) {
        failures.push(`digest name for ${role}: ${gate.files?.[role]} != ${name}`);
      }
    }
    if (!/^core-worker\.[0-9a-f]{16}\.mjs$/.test(gate.files?.worker ?? "")) {
      failures.push(`worker is not digest-renamed: ${gate.files?.worker}`);
    }
    if (!(gate.reports.length > 0)) failures.push("no worklet report");
    if (!(gate.tails.length > 0)) failures.push("no tail sample");
    if (gate.errors.length !== 0) failures.push(`page/worker errors: ${gate.errors.join("; ")}`);
    if (consoleErrors.length !== 0) failures.push(`console errors: ${consoleErrors.join("; ")}`);

    const record = {
      command: "shipped-wiring",
      recordedAt: new Date().toISOString(),
      files: gate.files,
      crossOriginIsolated: gate.crossOriginIsolated,
      startAt: gate.startAt,
      reports: gate.reports.length,
      tails: gate.tails.length,
      presented: gate.presented,
      errors: gate.errors,
      consoleErrors,
      pass: failures.length === 0,
      failures,
    };
    const target = options.jsonPath ?? join(REPO_ROOT, ".local/phase24/shipped-wiring.json");
    await writeRecord(target, record);
    process.stdout.write(`${JSON.stringify(record, null, 2)}\n`);
    if (failures.length !== 0) process.exitCode = 1;
  } finally {
    if (chrome) {
      try {
        await chrome.page.evaluate(
          "window.__gate && window.__gate.terminate && window.__gate.terminate()");
      } catch {
        // The page may already be gone.
      }
      await chrome.close();
    }
    await new Promise(resolveClose => server.close(resolveClose));
  }
}

// The shipped-module six-rate gate: one headed window, six 60 s rates with the
// fixed seeds and the ten-seed producer model. A failed rate is the finding;
// it is never retried for a better sample.
async function runShippedGate(options) {
  if (RATE_SEEDS.length !== LATENCY_REFRESH_RATES.length) {
    throw new Error(`RATE_SEEDS has ${RATE_SEEDS.length} seeds, expected ${LATENCY_REFRESH_RATES.length}`);
  }
  const dir = join(REPO_ROOT, ".local/phase24/gate");
  await mkdir(dir, { recursive: true });

  const { server, port, setSchedule, files } = await createSpikeServer(shippedSources());
  const url = `http://127.0.0.1:${port}/`;
  const rows = [];
  const pageErrors = [];
  const gateFailures = [];
  let consoleErrors = [];
  let crossOriginIsolated = false;
  let chromeVersion = "";
  let chrome;

  const launchArgs = [
    "--window-size=1280,900",
    "--autoplay-policy=no-user-gesture-required",
    "--disable-backgrounding-occluded-windows",
    "--disable-renderer-backgrounding",
  ];

  try {
    chrome = await launchChrome(launchArgs, { headed: true });
    const page = chrome.page;
    consoleErrors = watchConsole(page);
    await page.send("Runtime.enable");
    await page.send("Log.enable");
    await page.send("Page.enable");
    try {
      chromeVersion = (await page.send("Browser.getVersion")).product;
    } catch {
      chromeVersion = await page.evaluate("navigator.userAgent");
    }

    for (let index = 0; index < LATENCY_REFRESH_RATES.length; index += 1) {
      const rate = LATENCY_REFRESH_RATES[index];
      const seed = RATE_SEEDS[index];
      // A per-run token makes the same-URL reload observable.
      const runId = `shipped-${index}-${rate}-${seed}`;
      try {
        const { row, run, visible } = await measureRate({
          page, url, setSchedule, rate, seed, seconds: 60, runId, gateName: "__gate",
        });
        if (visible !== "visible") gateFailures.push(`visibility:${rate}`);
        crossOriginIsolated = run.crossOriginIsolated;
        for (const error of run.errors) pageErrors.push(`${rate}: ${error}`);
        rows.push(row);
      } catch (error) {
        pageErrors.push(`${rate}: ${error instanceof Error ? error.message : error}`);
        rows.push({
          rate, seed, headed: true, displayRefresh: 0, seconds: 0,
          underruns: 0, drops: 0, speed: 0, ringMedianMs: 0, ringMinMs: 0, ringMaxMs: 0,
          tail: { n: 0, p50: 0, p95: 0, max: 0 }, model: null, pass: false, failure: "run-error",
        });
      }
    }

    // Terminate the last worker and let the page release the audio graph.
    try {
      await page.evaluate("window.__gate && window.__gate.terminate && window.__gate.terminate()");
    } catch {
      // The page may already be gone.
    }

    const refresh = rows.map(row => row.displayRefresh)
      .filter(value => Number.isFinite(value) && value > 0);
    const meta = {
      recordedAt: new Date().toISOString(),
      head: gitHead(),
      macOS: macOSVersion(),
      chrome: chromeVersion,
      node: process.version,
      displayRefresh: refresh.length > 0 ? median(refresh) : 0,
      limits: SHIPPED_LIMITS,
      headed: true,
      crossOriginIsolated,
      files,
      errors: pageErrors,
      consoleErrors,
    };
    const evidence = evidenceShape(rows, meta, LATENCY_REFRESH_RATES);
    evidence.windows = 1;
    for (const failure of gateFailures) evidence.gate.failures.push(failure);
    if (gateFailures.length > 0) evidence.gate.pass = false;
    if (pageErrors.length > 0) {
      evidence.gate.failures.push("errors");
      evidence.gate.pass = false;
    }
    if (consoleErrors.length > 0) {
      evidence.gate.failures.push("consoleErrors");
      evidence.gate.pass = false;
    }
    if (crossOriginIsolated !== false) {
      evidence.gate.failures.push("crossOriginIsolated");
      evidence.gate.pass = false;
    }

    const target = options.jsonPath ?? join(REPO_ROOT, ".local/phase24/rate-gate.json");
    await writeRecord(target, evidence);
    await writeRecord(join(dir, "gate.json"), evidence);

    const table = rows.map(row => ({
      rate: row.rate,
      seed: row.seed,
      underruns: row.underruns,
      drops: row.drops,
      speed: Number(row.speed.toFixed(6)),
      ringMedianMs: Number(row.ringMedianMs.toFixed(2)),
      ringMinMs: Number(row.ringMinMs.toFixed(2)),
      ringMaxMs: Number(row.ringMaxMs.toFixed(2)),
      tailP50: row.tail.p50,
      tailP95: row.tail.p95,
      tailMax: row.tail.max,
      modelUnderruns: row.model ? row.model.underruns : null,
      pass: row.pass,
    }));
    process.stdout.write(`${JSON.stringify({
      command: "shipped-gate",
      evidence: target.slice(REPO_ROOT.length),
      pass: evidence.gate.pass,
      failures: evidence.gate.failures,
      displayRefresh: meta.displayRefresh,
      rates: table,
    }, null, 2)}\n`);
    if (!evidence.gate.pass) process.exitCode = 1;
  } finally {
    if (chrome) await chrome.close().catch(() => {});
    await new Promise(resolveClose => server.close(resolveClose));
  }
}

async function run() {
  let options;
  try {
    options = parseSpikeArgs(process.argv.slice(2));
  } catch (error) {
    process.stderr.write(`${error instanceof Error ? error.message : error}\n${USAGE}\n`);
    process.exitCode = 2;
    return;
  }
  try {
    if (options.plan) printPlan();
    else if (options.gate) await runGate(options);
    else if (options.soak !== undefined) await runSoak(options);
    else if (options.keySmoke) await runKeySmoke(options);
    else if (options.shippedWiring) await runShippedWiring(options);
    else if (options.shippedGate) await runShippedGate(options);
    else if (options.wiring && options.probes) throw new Error("choose one of --wiring or --probes");
    else if (options.wiring) await runWiring(options);
    else if (options.probes) await runProbes(options);
    else throw new Error("choose --wiring, --probes, --gate, --key-smoke, --plan, --soak, "
      + "--shipped-wiring or --shipped-gate");
  } catch (error) {
    process.stderr.write(`${error instanceof Error ? error.message : error}\n`);
    process.exitCode = 1;
  }
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  void run();
}
