// SPDX-License-Identifier: Apache-2.0
// Fast unit test for the spike's pure helpers, the schedule math and the copied
// ring. No Chrome and no window; the browser path is run.mjs, not this file.
import assert from "node:assert/strict";
import test from "node:test";

import { LATENCY_REFRESH_RATES, timestamps } from "../web-module/pacing-sim.mjs";
import { digestedName, evaluateGate, evaluateRate, tailStats } from "./spike-helpers.mjs";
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

const CLEAN = { underruns: 0, drops: 0, speed: 1.0001, ringMedianMs: 24.9 };

test("evaluateRate passes a clean summary", () => {
  assert.deepEqual(evaluateRate(CLEAN), { pass: true, failures: [] });
});

test("evaluateRate fails and names each criterion", () => {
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
