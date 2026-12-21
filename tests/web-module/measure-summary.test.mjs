// SPDX-License-Identifier: Apache-2.0
// Fast unit test for the measurement summary builder, writer and flag parser.
// The full 30 s measurement is a phase-gate run, not part of this test.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

import { parseArgs, summarize, writeSummary } from "./measure-summary.mjs";

const RUN = {
  refresh: 120.48,
  intervals: 3600,
  start: { at: 1000, received: 48000, underruns: 0, drops: 0 },
  end: { at: 31000, received: 48000 + 48000 * 30, underruns: 2, drops: 0 },
  interrupted: [],
  fills: [2400, 2500, 2880],
  baseLatency: 0.005,
  outputLatency: 0.024,
};

test("summarize carries every field and converts units", () => {
  const summary = summarize(RUN, { headed: true, source: "test page" });
  assert.equal(summary.source, "test page");
  assert.equal(summary.headed, true);
  assert.equal(summary.refreshHz, 120.48);
  assert.equal(summary.intervals, 3600);
  assert.equal(summary.seconds, 30);
  assert.equal(summary.speed, 1);
  assert.equal(summary.underruns, 2);
  assert.equal(summary.drops, 0);
  // fills are samples at 48 kHz: 48 samples to the millisecond.
  assert.equal(summary.ringMedianMs, 2500 / 48);
  assert.equal(summary.ringMinMs, 2400 / 48);
  assert.equal(summary.ringMaxMs, 2880 / 48);
  // browser latencies are seconds; the record is milliseconds.
  assert.equal(summary.baseLatencyMs, 0.005 * 1000);
  assert.equal(summary.outputLatencyMs, 0.024 * 1000);
  assert.equal(
    summary.pictureToSoundEstimateMs,
    2500 / 48 + 0.005 * 1000 + 0.024 * 1000);
  assert.deepEqual(summary.interrupted, []);
  assert.match(summary.recordedAt, /^\d{4}-\d{2}-\d{2}T/);
});

test("summarize carries an interruption through", () => {
  const summary = summarize({ ...RUN, interrupted: ["Tab"] }, { headed: true, source: "test" });
  assert.deepEqual(summary.interrupted, ["Tab"]);
});

test("a missing browser latency is null and drops the estimate", () => {
  const summary = summarize({ ...RUN, baseLatency: undefined }, { headed: false, source: "test" });
  assert.equal(summary.baseLatencyMs, null);
  assert.equal(summary.outputLatencyMs, 0.024 * 1000);
  assert.equal(summary.pictureToSoundEstimateMs, null);
  assert.equal(summary.headed, false);
});

// N4: the v2.5 ring plus the browser latencies is 87.0 ms and fails the 60 ms
// wired bound; the v2.6 24 ms ring is 53.3 ms and passes. The three components
// are reported separately, and the sum is an in-page estimate.
const shaped = fills => ({
  refresh: 120.48,
  intervals: 3600,
  start: { at: 1000, received: 0, underruns: 0, drops: 0 },
  end: { at: 31000, received: 48000 * 30, underruns: 0, drops: 0 },
  interrupted: [],
  fills,
  baseLatency: 0.0053,
  outputLatency: 0.024,
});

test("the N4 picture-to-sound control: v2.5 fails 60 ms and v2.6 passes", () => {
  const v25 = summarize(shaped([2770]), { headed: true, source: "v2.5 control" });
  assert.ok(Math.abs(v25.pictureToSoundEstimateMs - 87.0) < 0.05,
    `v2.5 estimate ${v25.pictureToSoundEstimateMs}`);
  assert.ok(v25.pictureToSoundEstimateMs > 60,
    `v2.5 estimate ${v25.pictureToSoundEstimateMs} did not exceed 60`);
  const v26 = summarize(shaped([1152]), { headed: true, source: "v2.6 control" });
  assert.ok(Math.abs(v26.pictureToSoundEstimateMs - 53.3) < 0.05,
    `v2.6 estimate ${v26.pictureToSoundEstimateMs}`);
  assert.ok(v26.pictureToSoundEstimateMs <= 60,
    `v2.6 estimate ${v26.pictureToSoundEstimateMs} exceeded 60`);
});

test("summarize refuses a run that collected no audio reports", () => {
  assert.throws(
    () => summarize({ ...RUN, start: undefined, end: undefined },
      { headed: false, source: "test" }),
    /collected no audio reports/);
});

test("writeSummary writes valid JSON ending in a newline", async () => {
  const directory = await mkdtemp(join(tmpdir(), "measure-summary-"));
  try {
    const jsonPath = join(directory, "nested", "summary.json");
    const summary = summarize(RUN, { headed: true, source: "test" });
    await writeSummary(jsonPath, summary);
    const text = await readFile(jsonPath, "utf8");
    assert.ok(text.endsWith("\n"));
    assert.deepEqual(JSON.parse(text), summary);
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
});

test("parseArgs accepts the documented forms and rejects bad input", () => {
  // Both documented forms measure; --headed alone is the documented shortcut.
  assert.deepEqual(parseArgs(["--measure"]),
    { headed: false, measuring: true, jsonPath: undefined });
  assert.deepEqual(parseArgs(["--headed"]),
    { headed: true, measuring: true, jsonPath: undefined });
  assert.deepEqual(parseArgs(["--measure", "--json", "out.json"]),
    { headed: false, measuring: true, jsonPath: "out.json" });
  assert.deepEqual(parseArgs(["--headed", "--measure", "--json", "a.json"]),
    { headed: true, measuring: true, jsonPath: "a.json" });
  assert.throws(() => parseArgs(["--bogus"]), /unknown option/);
  assert.throws(() => parseArgs(["--json"]), /needs a path/);
  assert.throws(() => parseArgs(["--json", "--headed"]), /needs a path/);
  assert.throws(() => parseArgs(["--json", "a", "--json", "b"]), /more than once/);
  // A JSON summary without a measurement would be silently discarded.
  assert.throws(() => parseArgs(["--json", "out.json"]), /needs --measure/);
});

test("the CLI exits 2 with a usage line on a bad flag", () => {
  const cli = fileURLToPath(new URL("./smoke.mjs", import.meta.url));
  for (const argv of [["--bogus"], ["--json", "out.json"]]) {
    assert.throws(
      () => execFileSync(process.execPath, [cli, ...argv], { stdio: "pipe" }),
      error => error.status === 2
        && /Usage:.*--headed implies --measure/.test(String(error.stderr)));
  }
});
