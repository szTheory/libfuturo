// SPDX-License-Identifier: Apache-2.0
// Fast unit test for the spike's pure helpers, the schedule math and the copied
// ring. No Chrome and no window; the browser path is run.mjs, not this file.
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import test from "node:test";
import { fileURLToPath } from "node:url";

import { LATENCY_REFRESH_RATES, timestamps } from "../web-module/pacing-sim.mjs";
import { analyzeProbe, pageInternal } from "./key-picture.mjs";
import { RATE_SEEDS, SEEDS, parseSpikeArgs } from "./run.mjs";
import {
  compareKeyPicture, digestedName, evaluateGate, evaluateRate, evaluateSoak, evidenceShape,
  modelDeliveryMs, summarizeRate, tailStats,
} from "./spike-helpers.mjs";
import { AudioRing, RING_CAPACITY, RING_RATE_ADJUST, RING_TARGET } from "./spike-worklet.mjs";

// SHA-256 of "abc", a fixed digest so the naming rule is checked exactly.
const SHA = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";
const DIGEST = "ba7816bf8f01cfea";

test("digestedName uses the stem, the first 16 hex characters and the extension", () => {
  assert.equal(digestedName("spike-worker.mjs", SHA), `spike-worker.${DIGEST}.mjs`);
  assert.equal(digestedName("LICENSE", SHA), `LICENSE.${DIGEST}`);
  assert.equal(digestedName("Thing.MJS", SHA), `Thing.${DIGEST}.MJS`);
});

test("tailStats reports n, p50, p95, min and max without mutating the input", () => {
  const values = [3, 1, 4, 2, 5];
  assert.deepEqual(tailStats(values), { n: 5, p50: 3, p95: 5, max: 5, min: 1 });
  assert.deepEqual(values, [3, 1, 4, 2, 5]);
});

test("tailStats reports n 0 for an empty array", () => {
  assert.deepEqual(tailStats([]), { n: 0 });
});

const CLEAN_TAIL = { n: 1, min: 0, p50: 0, p95: 1, max: 1 };
const CLEAN = {
  underruns: 0, drops: 0, speed: 1.0001, ringMedianMs: 24.9,
  tail: CLEAN_TAIL, model: { underruns: 0 },
};

test("evaluateRate passes a clean summary", () => {
  assert.deepEqual(evaluateRate(CLEAN), { pass: true, failures: [] });
});

test("evaluateRate fails and names each numeric criterion", () => {
  for (const [change, failure] of [
    [{ underruns: 1 }, "underruns"],
    [{ drops: 1 }, "drops"],
    [{ speed: 1.006 }, "speed"],
    [{ speed: 0.994 }, "speed"],
    [{ ringMedianMs: 25.1 }, "ringMedianMs"],
  ]) {
    const result = evaluateRate({ ...CLEAN, ...change });
    assert.equal(result.pass, false);
    assert.ok(result.failures.includes(failure), `${JSON.stringify(change)} did not name ${failure}`);
  }
});

test("evaluateRate fails a tailed row with no model cross-check", () => {
  const result = evaluateRate({ ...CLEAN, model: null });
  assert.equal(result.pass, false);
  assert.ok(result.failures.includes("no-model"));
});

test("evaluateRate fails a no-warm-report, no-tail, negative tail and model underrun", () => {
  const noWarm = { ...CLEAN, failure: "no-warm-report", tail: { n: 0, p50: 0, p95: 0, max: 0 }, model: null };
  assert.ok(evaluateRate(noWarm).failures.includes("no-warm-report"));
  assert.equal(evaluateRate(noWarm).pass, false);

  const noTail = { ...CLEAN, failure: "no-tail", tail: { n: 0, p50: 0, p95: 0, max: 0 }, model: null };
  assert.ok(evaluateRate(noTail).failures.includes("no-tail"));
  assert.equal(evaluateRate(noTail).pass, false);

  const negative = { ...CLEAN, tail: { ...CLEAN_TAIL, min: -1 } };
  assert.ok(evaluateRate(negative).failures.includes("negative-tail"));
  assert.equal(evaluateRate(negative).pass, false);

  const modelUnderrun = { ...CLEAN, model: { underruns: 1 } };
  assert.ok(evaluateRate(modelUnderrun).failures.includes("model-underrun"));
  assert.equal(evaluateRate(modelUnderrun).pass, false);
});

test("evaluateSoak passes a clean row with no recorded errors", () => {
  const verdict = evaluateSoak({ ...CLEAN, pass: true },
    { errors: [], consoleErrors: [], crossOriginIsolated: false });
  assert.deepEqual(verdict, { pass: true, failures: [] });
});

test("evaluateSoak fails the same four numeric criteria for the single row", () => {
  for (const [change, failure] of [
    [{ underruns: 1 }, "underruns"],
    [{ drops: 1 }, "drops"],
    [{ speed: 1.006 }, "speed"],
    [{ speed: 0.994 }, "speed"],
    [{ ringMedianMs: 25.1 }, "ringMedianMs"],
  ]) {
    const verdict = evaluateSoak({ ...CLEAN, ...change },
      { errors: [], consoleErrors: [], crossOriginIsolated: false });
    assert.equal(verdict.pass, false, `${JSON.stringify(change)} passed`);
    assert.ok(verdict.failures.includes(failure),
      `${JSON.stringify(change)} did not name ${failure}`);
  }
});

test("evaluateSoak fails closed on errors, console errors and a non-isolated page", () => {
  const cleanRow = { ...CLEAN, pass: true };
  const cases = [
    [{ errors: ["boom"], consoleErrors: [], crossOriginIsolated: false }, "errors"],
    [{ errors: [], consoleErrors: ["csp"], crossOriginIsolated: false }, "consoleErrors"],
    [{ errors: [], consoleErrors: [], crossOriginIsolated: true }, "crossOriginIsolated"],
    [{ errors: [], consoleErrors: [], crossOriginIsolated: undefined }, "crossOriginIsolated"],
  ];
  for (const [extra, failure] of cases) {
    const verdict = evaluateSoak(cleanRow, extra);
    assert.equal(verdict.pass, false, `${JSON.stringify(extra)} passed`);
    assert.ok(verdict.failures.includes(failure), `${JSON.stringify(extra)} did not name ${failure}`);
  }
});

test("evaluateSoak fails a missing row and keeps an extra failure", () => {
  const missing = evaluateSoak(null, { errors: [], consoleErrors: [], crossOriginIsolated: false });
  assert.equal(missing.pass, false);
  assert.ok(missing.failures.includes("no-row"));

  const hidden = evaluateSoak({ ...CLEAN, pass: true }, {
    errors: [], consoleErrors: [], crossOriginIsolated: false,
    extraFailures: ["visibility:60"],
  });
  assert.equal(hidden.pass, false);
  assert.ok(hidden.failures.includes("visibility:60"));
});

test("modelDeliveryMs floors the measured p95 at the 1 ms clock resolution", () => {
  assert.equal(modelDeliveryMs(0), 1);
  assert.equal(modelDeliveryMs(1), 1);
  assert.equal(modelDeliveryMs(3.2), 3.2);
});

test("RATE_SEEDS has one seed per rate and the model uses the ten fixed seeds", () => {
  assert.equal(RATE_SEEDS.length, 6);
  assert.equal(RATE_SEEDS.length, LATENCY_REFRESH_RATES.length);
  assert.deepEqual(RATE_SEEDS, [7, 11, 13, 17, 19, 23]);
  assert.deepEqual(SEEDS, [1, 2, 3, 5, 7, 11, 13, 17, 19, 23]);
});

test("the soak rate is 60 Hz with the gate's 60 Hz seed", () => {
  assert.equal(RATE_SEEDS[LATENCY_REFRESH_RATES.indexOf(60)], 13);
});

test("--soak defaults to 300 s, takes a positive integer and rejects bad values", () => {
  assert.equal(parseSpikeArgs(["--soak"]).soak, 300);
  assert.equal(parseSpikeArgs(["--soak", "60"]).soak, 60);
  assert.equal(parseSpikeArgs(["--soak", "300"]).soak, 300);
  assert.equal(parseSpikeArgs(["--soak", "3600"]).soak, 3600);
  assert.equal(parseSpikeArgs(["--soak", "60", "--json", "/tmp/soak.json"]).soak, 60);
  // A following flag means the flag carried no value, so it takes the default.
  assert.equal(parseSpikeArgs(["--soak", "--json", "/tmp/soak.json"]).soak, 300);
  for (const bad of ["0", "-1", "1.5", "abc", "", "12s"]) {
    assert.throws(() => parseSpikeArgs(["--soak", bad]), /positive integer/,
      `--soak ${JSON.stringify(bad)} was accepted`);
  }
  assert.throws(() => parseSpikeArgs(["--soak", "60", "--soak", "120"]), /more than once/);
});

test("--soak cannot be combined with another mode", () => {
  for (const other of ["--gate", "--plan", "--wiring", "--probes", "--key-smoke", "--key-picture"]) {
    assert.throws(() => parseSpikeArgs(["--soak", "60", other]), /--soak cannot be combined/,
      `--soak with ${other} was accepted`);
  }
});

test("summarizeRate measures after the 2 s warm-up and reports the tail", () => {
  const startAt = 1_000_000;
  const reports = [
    { at: startAt + 100, fill: 100, underruns: 0, drops: 0, received: 4800 },
    { at: startAt + 2100, fill: 1152, underruns: 0, drops: 0, received: 105600 },
    { at: startAt + 4100, fill: 1152, underruns: 0, drops: 0, received: 201600 },
  ];
  const row = summarizeRate(
    { startAt, reports, tails: [0, 1, 2, 3] },
    { rate: 60, seed: 7, headed: true, displayRefresh: 120.4 });
  assert.equal(row.rate, 60);
  assert.equal(row.seed, 7);
  assert.equal(row.headed, true);
  assert.equal(row.displayRefresh, 120.4);
  assert.equal(row.seconds, 2);
  assert.equal(row.speed, 1);
  assert.equal(row.ringMedianMs, 24);
  assert.equal(row.ringMinMs, 24);
  assert.equal(row.ringMaxMs, 24);
  assert.equal(row.tail.n, 4);
  assert.equal(row.tail.p50, 1);
  assert.equal(row.tail.p95, 3);
  assert.equal(row.model, null);
  assert.equal(row.pass, false); // the runner sets the verdict after the model
});

test("summarizeRate fails a run with no warm report", () => {
  const row = summarizeRate(
    { startAt: 1000, reports: [{ at: 2000, fill: 0, underruns: 0, drops: 0, received: 0 }], tails: [] },
    { rate: 60, seed: 7, headed: true, displayRefresh: 120 });
  assert.equal(row.failure, "no-warm-report");
  assert.deepEqual(row.tail, { n: 0, p50: 0, p95: 0, max: 0 });
  assert.equal(row.model, null);
  assert.ok(evaluateRate(row).failures.includes("no-warm-report"));
});

test("summarizeRate fails a run with no tail sample", () => {
  const startAt = 1_000_000;
  const reports = [
    { at: startAt + 2100, fill: 1152, underruns: 0, drops: 0, received: 105600 },
    { at: startAt + 4100, fill: 1152, underruns: 0, drops: 0, received: 201600 },
  ];
  const row = summarizeRate({ startAt, reports, tails: [] },
    { rate: 60, seed: 7, headed: true, displayRefresh: 120 });
  assert.equal(row.failure, "no-tail");
  assert.ok(evaluateRate(row).failures.includes("no-tail"));
});

test("summarizeRate reports a negative tail sample so it can fail", () => {
  const startAt = 1_000_000;
  const reports = [
    { at: startAt + 2100, fill: 1152, underruns: 0, drops: 0, received: 105600 },
    { at: startAt + 4100, fill: 1152, underruns: 0, drops: 0, received: 201600 },
  ];
  const row = summarizeRate({ startAt, reports, tails: [-1, 0, 1] },
    { rate: 60, seed: 7, headed: true, displayRefresh: 120 });
  assert.equal(row.tail.min, -1);
  assert.ok(evaluateRate(row).failures.includes("negative-tail"));
});

test("evaluateGate passes six clean rows keyed by the requested rate", () => {
  const rows = LATENCY_REFRESH_RATES.map(rate => ({ rate, pass: true }));
  assert.deepEqual(evaluateGate(rows, LATENCY_REFRESH_RATES),
    { pass: true, failures: [], missing: [] });
});

test("evaluateGate fails and names one failing rate", () => {
  const rows = LATENCY_REFRESH_RATES.map(rate => ({ rate, pass: rate !== 75 }));
  const result = evaluateGate(rows, LATENCY_REFRESH_RATES);
  assert.equal(result.pass, false);
  assert.deepEqual(result.failures, [75]);
  assert.deepEqual(result.missing, []);
});

test("evaluateGate fails and names a missing rate", () => {
  const rows = LATENCY_REFRESH_RATES
    .filter(rate => rate !== 120)
    .map(rate => ({ rate, pass: true }));
  const result = evaluateGate(rows, LATENCY_REFRESH_RATES);
  assert.equal(result.pass, false);
  assert.deepEqual(result.failures, []);
  assert.deepEqual(result.missing, [120]);
});

test("evaluateGate fails closed when a row has no explicit pass", () => {
  const rows = LATENCY_REFRESH_RATES.map(rate => ({ rate, pass: rate !== 75 }));
  rows[LATENCY_REFRESH_RATES.indexOf(75)] = { rate: 75 };
  const result = evaluateGate(rows, LATENCY_REFRESH_RATES);
  assert.equal(result.pass, false);
  assert.deepEqual(result.failures, [75]);
});

const PASSING_KEY_PICTURE = { n: 40, median: 50, p95: 70, workerState: "producing" };
const GATE_ROWS = LATENCY_REFRESH_RATES.map(rate => ({ rate, pass: true }));

test("evaluateGate with a passing key-picture passes", () => {
  const result = evaluateGate(GATE_ROWS, LATENCY_REFRESH_RATES, PASSING_KEY_PICTURE);
  assert.equal(result.pass, true);
  assert.deepEqual(result.failures, []);
  assert.equal(result.keyPicture.pass, true);
});

test("evaluateGate with a missing key-picture fails with key-picture-missing", () => {
  for (const missing of [null, undefined]) {
    const result = evaluateGate(GATE_ROWS, LATENCY_REFRESH_RATES, missing);
    assert.equal(result.pass, false);
    assert.ok(result.failures.includes("key-picture-missing"));
  }
});

test("evaluateGate with a failing key-picture median or p95 fails", () => {
  for (const change of [{ median: 58.5 }, { p95: 75.1 }]) {
    const result = evaluateGate(GATE_ROWS, LATENCY_REFRESH_RATES,
      { ...PASSING_KEY_PICTURE, ...change });
    assert.equal(result.pass, false);
    assert.ok(result.failures.includes("key-picture"));
  }
});

test("evaluateGate with a stopped worker fails the key-picture comparison", () => {
  const result = evaluateGate(GATE_ROWS, LATENCY_REFRESH_RATES,
    { ...PASSING_KEY_PICTURE, workerState: "stopped" });
  assert.equal(result.pass, false);
  assert.ok(result.failures.includes("key-picture"));
});

test("compareKeyPicture passes a result under the baseline and fails each field", () => {
  const passing = compareKeyPicture({ n: 40, median: 50, p95: 70 });
  assert.equal(passing.pass, true);
  assert.deepEqual(passing.baseline, { median: 58.4, p95: 75.0 });

  assert.deepEqual(compareKeyPicture(null).failures, ["missing"]);
  for (const [result, failure] of [
    [{ n: 0, median: 50, p95: 70 }, "n"],
    [{ n: 40, median: 58.5, p95: 70 }, "median"],
    [{ n: 40, median: 50, p95: 75.1 }, "p95"],
    [{ n: 40, p95: 70 }, "median"],
    [{ n: 40, median: 50 }, "p95"],
  ]) {
    const comparison = compareKeyPicture(result);
    assert.equal(comparison.pass, false);
    assert.ok(comparison.failures.includes(failure), `${JSON.stringify(result)} did not name ${failure}`);
  }
});

test("analyzeProbe yields n, median and p95 from the full capture", () => {
  const probe = {
    presses: [
      { t0: 100, display: 150, active: true, refocused: false },
      { t0: 200, display: 260, active: true, refocused: false },
      { t0: 300, display: 360, active: true, refocused: false },
      { t0: 400, active: true, refocused: false },
      { t0: 500, display: 560, active: false, refocused: false },
    ],
  };
  const analysis = analyzeProbe(probe);
  assert.equal(analysis.presses, 5);
  assert.equal(analysis.excluded, 1);
  assert.equal(analysis.no_response_within_600ms, 1);
  assert.equal(analysis.key_to_capture_ms.n, 3);
  assert.equal(analysis.key_to_capture_ms.median, 60);
  assert.equal(analysis.key_to_capture_ms.p95, 60);
  assert.equal(analysis.key_to_capture_ms.min, 50);
  assert.equal(analysis.key_to_capture_ms.max, 60);
});

test("analyzeProbe uses the page key/paint record when supplied", () => {
  const probe = {
    clock: { mach_ms: 1000, epoch_ms: 1_000_000 },
    presses: [
      { t0: 1010, display: 1060, active: false, refocused: true },
      { t0: 2010, display: 2020, active: false, refocused: true },
    ],
  };
  const page = {
    timeOrigin: 990_000,
    keys: [{ code: "ArrowLeft", at: 10_012 }, { code: "ArrowRight", at: 20_012 }],
    paints: [{ code: "ArrowLeft", at: 10_030 }, { code: "ArrowRight", at: 20_040 }],
  };
  // Press 1: capture at 10_060 followed the paint at 10_030, so it counts.
  // Press 2: capture at 20_020 came before the paint at 20_040, so it does not.
  const analysis = analyzeProbe(probe, { page, pageTimeOrigin: page.timeOrigin });
  assert.equal(analysis.excluded, 1);
  assert.equal(analysis.key_to_capture_ms.n, 1);
  assert.equal(analysis.key_to_capture_ms.median, 50);
});

test("analyzeProbe accepts page-confirmed presses the in-front rule excludes", () => {
  // The recorded browser-page.json shape: a flat page log of keys and paints
  // with no probe metadata. The presses below carry the recorded
  // active:false, refocused:true shape, which the old in-front rule excluded
  // for all 40 presses (the recorded n=0). The committed page-confirmation
  // path must accept them.
  const pageTimeOrigin = 990_000;
  const probe = {
    clock: { mach_ms: 1000, epoch_ms: 1_000_000 },
    presses: [
      { t0: 1010, display: 1060, active: false, refocused: true },
      { t0: 2010, display: 2060, active: false, refocused: true },
    ],
  };
  const page = {
    keys: [{ code: "ArrowLeft", at: 10_012 }, { code: "ArrowRight", at: 11_012 }],
    paints: [{ code: "ArrowLeft", at: 10_030 }, { code: "ArrowRight", at: 11_030 }],
  };
  assert.equal(analyzeProbe(probe).excluded, 2);
  const analysis = analyzeProbe(probe, { page, pageTimeOrigin });
  assert.equal(analysis.excluded, 0);
  assert.equal(analysis.key_to_capture_ms.n, 2);
  assert.equal(analysis.key_to_capture_ms.median, 50);
});

test("an empty probe result has n 0 and fails the comparison", () => {
  const analysis = analyzeProbe({ presses: [] });
  assert.equal(analysis.key_to_capture_ms.n, 0);
  const comparison = compareKeyPicture({
    n: analysis.key_to_capture_ms.n, median: 0, p95: 0,
  });
  assert.equal(comparison.pass, false);
  assert.ok(comparison.failures.includes("n"));
});

test("pageInternal is labelled page-internal and is not the full baseline", () => {
  const breakdown = pageInternal({
    keys: [{ code: "ArrowLeft", at: 100 }],
    paints: [{ code: "ArrowLeft", at: 120 }],
  });
  assert.match(breakdown.label, /page-internal/);
  assert.match(breakdown.label, /not comparable/);
  assert.equal(breakdown.n, 1);
  assert.equal(breakdown.key_to_paint_ms.median, 20);
});

test("evidenceShape carries the six rows, the metadata and the key-picture gate", () => {
  const meta = {
    recordedAt: "2026-12-19T20:00:00.000Z",
    head: "abc123",
    macOS: "26.6.2",
    chrome: "Chrome/159.0.8154.110",
    node: "v26.10.0",
    displayRefresh: 120.4,
    limits: "test limits",
    headed: true,
    crossOriginIsolated: false,
    files: { worker: "spike-worker.0123456789abcdef.mjs" },
    errors: [],
    consoleErrors: [],
  };
  const evidence = evidenceShape(GATE_ROWS, meta, LATENCY_REFRESH_RATES, PASSING_KEY_PICTURE);
  assert.equal(evidence.rates.length, 6);
  for (const key of ["limits", "headed", "crossOriginIsolated", "files", "errors", "consoleErrors"]) {
    assert.ok(key in evidence, `evidence is missing ${key}`);
  }
  assert.equal(evidence.headed, true);
  assert.equal(evidence.crossOriginIsolated, false);
  assert.equal(evidence.gate.pass, true);
  assert.equal(evidence.keyPicture.n, 40);

  const rateOnly = evidenceShape(GATE_ROWS, meta, LATENCY_REFRESH_RATES);
  assert.equal(rateOnly.keyPicture, null);
  assert.equal(rateOnly.gate.pass, true);
  assert.ok(!("keyPicture" in rateOnly.gate));
});

test("the six-rate schedule is non-decreasing and covers the full minute", () => {
  assert.deepEqual(LATENCY_REFRESH_RATES, [59.7, 59.94, 60, 75, 120, 144]);
  for (const hz of LATENCY_REFRESH_RATES) {
    const times = timestamps(hz, 60, { seed: 7 });
    assert.ok(times.length > 0, `${hz} Hz produced no timestamps`);
    for (let index = 1; index < times.length; index += 1) {
      assert.ok(times[index].now >= times[index - 1].now, `${hz} Hz went backwards at ${index}`);
    }
    const last = times.at(-1).now;
    assert.ok(Math.abs(60000 - last) <= 1000 / hz + 2, `${hz} Hz ended at ${last}`);
  }
});

test("the ring constants are the copied release values", () => {
  assert.deepEqual([RING_TARGET, RING_CAPACITY, RING_RATE_ADJUST], [2400, 6000, 0.005]);
});

test("an AudioRing built with the spike values reports the passed values", () => {
  const ring = new AudioRing(4800, 1152);
  assert.equal(ring.data.length, 4800);
  assert.equal(ring.target, 1152);
  assert.deepEqual(ring.report(), { fill: 0, underruns: 0, drops: 0, received: 0 });
});

test("starvation increments underruns", () => {
  const ring = new AudioRing(4800, 1152);
  const output = new Float32Array(128);
  ring.push(new Int16Array(1152).fill(16384));
  ring.pull(output); // primes
  assert.equal(ring.underruns, 0);
  for (let index = 0; index < 40; index += 1) ring.pull(output);
  assert.ok(ring.underruns > 0, "no underrun after draining the ring");
});

test("overfill increments drops", () => {
  const ring = new AudioRing(4800, 1152);
  ring.push(new Int16Array(4800 + 100).fill(16384));
  assert.ok(ring.drops > 0, "no drop after pushing past capacity");
});

test("a normal push and pull leaves both counters at zero", () => {
  const ring = new AudioRing(4800, 1152);
  ring.push(new Int16Array(1152).fill(16384));
  ring.pull(new Float32Array(128));
  assert.deepEqual([ring.underruns, ring.drops], [0, 0]);
});

// SC-1 says the worker starts "under the shipped meta CSP". The wiring run
// proves it starts under the page's CSP; this test proves the page's CSP is the
// shipped one, so a divergence cannot hide behind a passing wiring run.
test("the spike page carries the release meta CSP verbatim", () => {
  const cspOf = path => {
    const html = readFileSync(fileURLToPath(new URL(path, import.meta.url)), "utf8");
    const match = html.match(
      /<meta http-equiv="Content-Security-Policy" content="([^"]+)">/);
    assert.ok(match, `${path} has no meta CSP`);
    return match[1];
  };
  const release = cspOf("../../examples/browser-player/index.html");
  assert.equal(cspOf("./index.html"), release);
  assert.equal(cspOf("./probes.html"), release);
});

// The tracked decision record is written from the ignored gate evidence. These
// tests keep the record honest without Chrome: shape, decision and the numbers.
const RESULT_PATH = fileURLToPath(new URL(
  "../../.planning/workstreams/browser-host/phases/18-worker-prototype-gate/18-RESULT.md",
  import.meta.url,
));
const EVIDENCE_PATH = fileURLToPath(new URL(
  "../../.local/playtest/spike/latest/gate.json",
  import.meta.url,
));
const RESULT = existsSync(RESULT_PATH) ? readFileSync(RESULT_PATH, "utf8") : null;
const EVIDENCE = existsSync(EVIDENCE_PATH) ? JSON.parse(readFileSync(EVIDENCE_PATH, "utf8")) : null;
const RECORD_SKIP = RESULT ? false : "18-RESULT.md is not present";
// The numeric cross-check needs the ignored gate evidence. On a clean checkout
// the tracked record exists without it, so skip with a clear reason rather
// than fail; when the evidence is present the cross-check is unchanged.
const EVIDENCE_SKIP = !RESULT
  ? RECORD_SKIP
  : (!EVIDENCE ? "gate evidence .local/playtest/spike/latest/gate.json is not present" : false);

test("18-RESULT.md has the required headings, six rate rows in order and the baseline strings",
  { skip: RECORD_SKIP }, () => {
    for (const heading of [
      "# Phase 18 result: worker prototype gate",
      "## Run metadata",
      "## Per-rate table",
      "## The three answers",
      "## Key-to-picture",
      "## Decision",
      "## Limits",
    ]) {
      assert.ok(RESULT.includes(heading), `missing heading: ${heading}`);
    }

    for (const heading of [
      "### 1. Port transfer into `AudioWorkletGlobalScope`",
      "### 2. `postMessage` delivery tail",
      "### 3. Emscripten glue in a module worker",
    ]) {
      assert.ok(RESULT.includes(heading), `missing answer heading: ${heading}`);
    }

    const rates = [...RESULT.matchAll(/^\|\s*(\d+(?:\.\d+)?)\s*Hz\s*\|/gm)]
      .map(match => Number(match[1]));
    assert.deepEqual(rates, LATENCY_REFRESH_RATES);

    assert.ok(RESULT.includes("58.4"), "missing the 58.4 ms baseline median");
    assert.ok(RESULT.includes("75.0"), "missing the 75.0 ms baseline p95");
  });

const ROADMAP_PATH = fileURLToPath(new URL(
  "../../.planning/workstreams/browser-host/ROADMAP.md",
  import.meta.url,
));
const ROADMAP = existsSync(ROADMAP_PATH) ? readFileSync(ROADMAP_PATH, "utf8") : null;

test("the ROADMAP carries the Phase 18 decision, links the record and re-scopes on fallback",
  { skip: RECORD_SKIP }, () => {
    if (!ROADMAP) {
      assert.fail("18-RESULT.md exists but the browser-host ROADMAP.md is absent; the decision must be linked from the active roadmap");
    }
    const decision = RESULT.match(/Primary design confirmed|Fallback selected/)[0];
    assert.ok(ROADMAP.includes("18-RESULT.md"), "the ROADMAP does not link 18-RESULT.md");

    const phaseLine = ROADMAP.split("\n")
      .find(line => line.startsWith("- [x] **Phase 18: Worker Prototype Gate**"));
    assert.ok(phaseLine, "the ROADMAP does not mark Phase 18 complete");
    assert.ok(phaseLine.toLowerCase().includes(decision.toLowerCase()),
      `the Phase 18 line does not carry "${decision}"`);
    assert.match(ROADMAP, /^\|\s*18\. Worker Prototype Gate\s*\|\s*3\/3\s*\|\s*Complete\s*\|/m,
      "the progress row is not 3/3 Complete");

    if (decision === "Fallback selected") {
      const marker = "**Phase 18 result (fallback):**";
      const at = ROADMAP.indexOf(marker);
      assert.ok(at >= 0, "the fallback result paragraph is missing");
      const end = ROADMAP.indexOf("\n\n", at);
      const paragraph = ROADMAP.slice(at, end < 0 ? ROADMAP.length : end);
      for (const id of ["LAT-01", "LAT-02", "AUD-01", "AUD-02", "PACE-03", "PACE-04", "SAVE-06"]) {
        assert.ok(paragraph.includes(id), `the fallback paragraph does not re-scope ${id}`);
      }
    }
    // Written when Phase 18 closed: the roadmap must not pre-claim work that has
    // not happened. Later phases do legitimately complete, so the durable
    // invariant is that a completed Phase 19 is backed by its own summary.
    if (ROADMAP.includes("- [x] **Phase 19: Host Seam**")) {
      const summary = fileURLToPath(new URL(
        "../../.planning/workstreams/browser-host/phases/19-host-seam/19-01-SUMMARY.md",
        import.meta.url,
      ));
      assert.ok(existsSync(summary),
        "Phase 19 is marked complete with no summary artifact");
    }
  });

test("18-RESULT.md records exactly one unambiguous decision", { skip: RECORD_SKIP }, () => {
  const decisionLines = RESULT
    .split("\n")
    .filter(line => /Primary design confirmed|Fallback selected/.test(line));
  assert.equal(decisionLines.length, 1, `expected one decision line, found ${decisionLines.length}`);
  const decision = decisionLines[0].match(/Primary design confirmed|Fallback selected/)[0];
  if (decision === "Fallback selected") {
    for (const id of ["LAT-01", "LAT-02", "AUD-01", "AUD-02", "PACE-03", "PACE-04", "SAVE-06"]) {
      assert.ok(RESULT.includes(id), `fallback decision is missing the re-scoped ${id}`);
    }
  }
});

test("the per-rate table matches the gate evidence", { skip: EVIDENCE_SKIP }, () => {
  assert.equal(EVIDENCE.rates.length, 6);
  const rows = RESULT
    .split("\n")
    .map(line => line.trim())
    .filter(line => /^\|\s*\d+(?:\.\d+)?\s*Hz\s*\|/.test(line))
    .map(line => line.split("|").slice(1, -1).map(cell => cell.trim()));
  assert.equal(rows.length, 6);

  const close = (actual, expected, tolerance, label) => assert.ok(
    Math.abs(actual - expected) <= tolerance,
    `${label}: record ${actual} vs evidence ${expected}`,
  );
  rows.forEach((cells, index) => {
    const evidence = EVIDENCE.rates[index];
    assert.equal(Number.parseFloat(cells[0]), evidence.rate);
    assert.equal(Number(cells[1]), evidence.seed);
    assert.equal(Number(cells[2]), evidence.underruns);
    assert.equal(Number(cells[3]), evidence.drops);
    close(Number(cells[4]), evidence.speed, 5.1e-6, `${evidence.rate} Hz speed`);
    close(Number.parseFloat(cells[5]), evidence.ringMedianMs, 0.051, `${evidence.rate} Hz ring median`);
    close(Number.parseFloat(cells[6]), evidence.ringMinMs, 0.051, `${evidence.rate} Hz ring min`);
    close(Number.parseFloat(cells[7]), evidence.ringMaxMs, 0.051, `${evidence.rate} Hz ring max`);
    close(Number.parseFloat(cells[8]), evidence.tail.p50, 0.051, `${evidence.rate} Hz tail p50`);
    close(Number.parseFloat(cells[9]), evidence.tail.p95, 0.051, `${evidence.rate} Hz tail p95`);
    close(Number.parseFloat(cells[10]), evidence.tail.max, 0.051, `${evidence.rate} Hz tail max`);
    close(Number.parseFloat(cells[11]), evidence.model.worstMinFillMs, 0.051,
      `${evidence.rate} Hz model worst min fill`);
    assert.equal(Number(cells[12]), evidence.model.underruns);
    assert.equal(cells[13].replaceAll("*", ""), evidence.pass ? "pass" : "fail");
  });

  const decision = RESULT.match(/Primary design confirmed|Fallback selected/)[0];
  assert.equal(decision, EVIDENCE.gate.pass ? "Primary design confirmed" : "Fallback selected");
});

test("18-RESULT.md carries no absolute path, Windows drive path or byte-like blob",
  { skip: RECORD_SKIP }, () => {
    assert.doesNotMatch(RESULT,
      /(?:^|[\s("'])\/(?:Users|home|private|tmp|var|Volumes|mnt|opt|Applications|Library)\//m);
    assert.doesNotMatch(RESULT, /(?:^|[\s("'`])[A-Za-z]:[\\/]/m);
    assert.doesNotMatch(RESULT, /[A-Za-z0-9+/]{64,}/);
  });
