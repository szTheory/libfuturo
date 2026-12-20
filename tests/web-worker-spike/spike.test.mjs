// SPDX-License-Identifier: Apache-2.0
// Fast unit test for the spike's pure helpers, the schedule math and the copied
// ring. No Chrome and no window; the browser path is run.mjs, not this file.
import assert from "node:assert/strict";
import test from "node:test";

import { LATENCY_REFRESH_RATES, timestamps } from "../web-module/pacing-sim.mjs";
import { analyzeProbe, pageInternal } from "./key-picture.mjs";
import { RATE_SEEDS, SEEDS } from "./run.mjs";
import {
  compareKeyPicture, digestedName, evaluateGate, evaluateRate, evidenceShape,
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

test("evaluateGate passes six clean rows", () => {
  const rows = LATENCY_REFRESH_RATES.map(refreshHz => ({ refreshHz, pass: true }));
  assert.deepEqual(evaluateGate(rows, LATENCY_REFRESH_RATES),
    { pass: true, failures: [], missing: [] });
});

test("evaluateGate fails and names one failing rate", () => {
  const rows = LATENCY_REFRESH_RATES.map(refreshHz => ({ refreshHz, pass: refreshHz !== 75 }));
  const result = evaluateGate(rows, LATENCY_REFRESH_RATES);
  assert.equal(result.pass, false);
  assert.deepEqual(result.failures, [75]);
  assert.deepEqual(result.missing, []);
});

test("evaluateGate fails and names a missing rate", () => {
  const rows = LATENCY_REFRESH_RATES
    .filter(rate => rate !== 120)
    .map(refreshHz => ({ refreshHz, pass: true }));
  const result = evaluateGate(rows, LATENCY_REFRESH_RATES);
  assert.equal(result.pass, false);
  assert.deepEqual(result.failures, []);
  assert.deepEqual(result.missing, [120]);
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
