// SPDX-License-Identifier: Apache-2.0
// Pure builders for the headed measurement record: turn one run into the JSON
// summary, write it, and parse the smoke.mjs command line. No process state.
import { mkdir, writeFile } from "node:fs/promises";
import { dirname } from "node:path";

const SAMPLES_PER_MS = 48; // 48 kHz

/** One run as measured on the page -> the machine-readable summary. */
export function summarize(run, { headed, source }) {
  if (!run.start || !run.end) throw new Error("the measurement collected no audio reports");
  const seconds = (run.end.at - run.start.at) / 1000;
  const speed = (run.end.received - run.start.received) / 48000 / seconds;
  const latencyMs = value => (typeof value === "number" ? value * 1000 : null);
  const baseLatencyMs = latencyMs(run.baseLatency);
  const outputLatencyMs = latencyMs(run.outputLatency);
  const ringMedianMs = run.fills[run.fills.length >> 1] / SAMPLES_PER_MS;
  return {
    recordedAt: new Date().toISOString(),
    source,
    headed,
    refreshHz: run.refresh,
    intervals: run.intervals,
    seconds,
    speed,
    underruns: run.end.underruns - run.start.underruns,
    drops: run.end.drops - run.start.drops,
    ringMedianMs,
    ringMinMs: run.fills[0] / SAMPLES_PER_MS,
    ringMaxMs: run.fills.at(-1) / SAMPLES_PER_MS,
    baseLatencyMs,
    outputLatencyMs,
    pictureToSoundEstimateMs: baseLatencyMs === null || outputLatencyMs === null
      ? null
      : ringMedianMs + baseLatencyMs + outputLatencyMs,
    interrupted: run.interrupted,
  };
}

/** Write the summary as JSON, creating the parent directory first. */
export async function writeSummary(jsonPath, summary) {
  await mkdir(dirname(jsonPath), { recursive: true });
  await writeFile(jsonPath, JSON.stringify(summary, null, 2) + "\n");
}

/**
 * Parse the smoke.mjs command line. `--headed` implies measuring; `--json`
 * takes a path and requires measuring. Throws on an unknown token, a valueless
 * `--json`, a `--json` followed by a flag, a second `--json`, or `--json`
 * without `--measure`/`--headed`; the caller maps the throw to exit 2.
 */
export function parseArgs(argv) {
  const options = { headed: false, measuring: false, jsonPath: undefined };
  for (let index = 0; index < argv.length; index += 1) {
    const flag = argv[index];
    if (flag === "--headed") {
      options.headed = true;
      options.measuring = true;
    } else if (flag === "--measure") {
      options.measuring = true;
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
  if (options.jsonPath !== undefined && !options.measuring) {
    throw new Error("--json needs --measure (or --headed)");
  }
  return options;
}
