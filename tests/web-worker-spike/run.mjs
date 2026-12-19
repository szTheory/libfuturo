// SPDX-License-Identifier: Apache-2.0
// Node runner for the worker spike. `--wiring` proves the end-to-end path
// headlessly and writes one machine-readable record; `--probes` answers the
// port-transfer and Emscripten-glue questions. Both run headless and open no
// window. The six-rate gate is a later plan.
import { mkdir, writeFile } from "node:fs/promises";
import { existsSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

import { launchChrome, waitFor } from "../web-module/cdp.mjs";
import { timestamps } from "../web-module/pacing-sim.mjs";
import { createSpikeServer } from "./server.mjs";
import { tailStats } from "./spike-helpers.mjs";

const SPIKE_ROOT = fileURLToPath(new URL(".", import.meta.url));
const REPO_ROOT = fileURLToPath(new URL("../../", import.meta.url));
const DEFAULT_WIRING_JSON = join(REPO_ROOT, ".local/playtest/spike/latest/wiring.json");
const DEFAULT_PROBES_JSON = join(REPO_ROOT, ".local/playtest/spike/latest/probes.json");

const USAGE = "usage: node tests/web-worker-spike/run.mjs (--wiring | --probes) [--json PATH]";

export function parseSpikeArgs(argv) {
  const options = {
    wiring: false, probes: false, gate: false, keyPicture: false, plan: false, jsonPath: undefined,
  };
  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    if (flag === "--wiring") options.wiring = true;
    else if (flag === "--probes") options.probes = true;
    else if (flag === "--gate") options.gate = true;
    else if (flag === "--key-picture") options.keyPicture = true;
    else if (flag === "--plan") options.plan = true;
    else if (flag === "--json") {
      if (options.jsonPath !== undefined) throw new Error("--json was given more than once");
      const value = argv[index + 1];
      if (value === undefined || value.startsWith("--")) throw new Error("--json needs a path");
      options.jsonPath = value;
      index += 1;
    } else {
      throw new Error(`unknown option ${flag}`);
    }
  }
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
    reports: s.reports, tails: s.tails, errors: s.errors, presented: s.presented,
  };
})()`;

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

async function run() {
  let options;
  try {
    options = parseSpikeArgs(process.argv.slice(2));
  } catch (error) {
    process.stderr.write(`${error instanceof Error ? error.message : error}\n${USAGE}\n`);
    process.exitCode = 2;
    return;
  }
  if (options.gate || options.keyPicture || options.plan) {
    process.stderr.write("--gate, --key-picture and --plan are not implemented in Plan 18-01\n");
    process.exitCode = 2;
    return;
  }
  try {
    if (options.wiring && options.probes) throw new Error("choose one of --wiring or --probes");
    if (options.wiring) await runWiring(options);
    else if (options.probes) await runProbes(options);
    else throw new Error("choose --wiring or --probes");
  } catch (error) {
    process.stderr.write(`${error instanceof Error ? error.message : error}\n`);
    process.exitCode = 1;
  }
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  void run();
}
