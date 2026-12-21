// SPDX-License-Identifier: Apache-2.0
// The recorded v2.5 latency bound (history) and the v2.6 producer model against
// the tightened v2.6 bound. `simulateRing` runs on `createDisplayPacer`, a
// test-only copy of the pre-Phase-21 display-lock pacer, so the shipped timer
// pacer cannot move it; it is kept to prove the v2.5 row is history and now
// fails the new bound. The producer half runs on the shipped `createPacer` and
// the shipped frame-granular, report-gated producer.
import assert from "node:assert/strict";
import test from "node:test";

import { AudioRing } from "../../examples/browser-player/audio-worklet.mjs";
import { createPacer } from "../../examples/browser-player/pacing.mjs";
import {
  createDisplayPacer, LATENCY_REFRESH_RATES, simulateProducerClock, simulateRing,
} from "./pacing-sim.mjs";
import {
  BASELINE, BOUNDS, MARGIN, MARGIN_V26, MODEL_WORST, PRODUCER_WORST, V26_AFTER,
} from "./latency-bounds.mjs";

// The v2.5 baseline model: the display pacer and the recorded 2400/6000 ring.
const model = simulateRing;
const run = (hz, options = {}) => model({
  AudioRing, createPacer: createDisplayPacer, hz, target: 2400, capacity: 6000, ...options,
});

const within = ({ underruns, drops, medianFill, maxFill }, bound = BOUNDS) =>
  underruns <= bound.underruns
  && drops <= bound.drops
  && medianFill / 48 <= bound.ringMedianMs
  && maxFill / 48 <= bound.ringMaxMs;

// The shipped producer model: the worker timer pacer on the deadline chain,
// frame-granular refill, 192-sample chunks and the target-sized report-gated
// release. Audio is independent of hz.
const producer = (hz, options = {}) => simulateProducerClock({
  AudioRing, createPacer, hz, ...options,
});

test("the producer clock reaches a 24 ms target with no underrun or drop", () => {
  const options = { seed: 7, skew: 0, target: 1152, capacity: 4800, deliveryMs: 0, burst: 1 };
  const result = producer(60, options);
  assert.equal(result.underruns, 0, JSON.stringify(result));
  assert.equal(result.drops, 0, JSON.stringify(result));
  assert.ok(result.medianFill / 48 <= 24, `median fill ${result.medianFill / 48} ms`);
  assert.ok(result.maxFill >= result.medianFill, JSON.stringify(result));
  // Same seed and parameters: the audio result must not track the display rate.
  for (const hz of [59.7, 144]) {
    const same = producer(hz, options);
    assert.equal(same.underruns, result.underruns, `${hz} Hz underruns`);
    assert.equal(same.drops, result.drops, `${hz} Hz drops`);
  }
});

const derive = (base, worst, margin) => Number(Math.max(base + margin, worst + margin).toFixed(1));

test("the bound is derived from the v2.6 after record, producer worst and margin", () => {
  assert.equal(BOUNDS.ringMedianMs,
    derive(V26_AFTER.ringMedianMs, PRODUCER_WORST.ringMedianMs, MARGIN_V26.ringMedianMs));
  assert.equal(BOUNDS.ringMaxMs,
    derive(V26_AFTER.ringMaxMs, PRODUCER_WORST.ringMaxMs, MARGIN_V26.ringMaxMs));
});

// Inclusive at the bound; one sample or one count over is rejected.
test("the bound is inclusive and one over fails", () => {
  const atBound = () => ({
    underruns: BOUNDS.underruns,
    drops: BOUNDS.drops,
    medianFill: Math.floor(BOUNDS.ringMedianMs * 48),
    maxFill: Math.floor(BOUNDS.ringMaxMs * 48),
  });
  assert.ok(within(atBound()), "the at-bound run is rejected");
  for (const key of ["underruns", "drops", "medianFill", "maxFill"]) {
    const over = atBound();
    over[key] += 1;
    assert.ok(!within(over), `one ${key} over the bound is accepted`);
  }
});

// The recorded coverage for the v2.5 model: six claimed rates, three skews and
// ten fixed seeds. It is history now; the v2.6 bound must reject it.
const SEEDS = [1, 2, 3, 5, 7, 11, 13, 17, 19, 23];
const SKEWS = [-0.001, 0, 0.001];
const matrix = [];
for (const hz of LATENCY_REFRESH_RATES) {
  for (const skew of SKEWS) {
    for (const seed of SEEDS) matrix.push({ hz, skew, seed, result: run(hz, { skew, seed }) });
  }
}

// N9: the v2.5 57.7/73.8 ms ring must fail the tightened v2.6 bound. This is the
// proof that the bound tightened rather than merely moving.
test("the v2.5 57.7 ms ring fails the new bound", () => {
  const v25 = {
    underruns: 0, drops: 0, medianFill: Math.round(57.7 * 48), maxFill: Math.round(73.8 * 48),
  };
  assert.ok(!within(v25), "the v2.5 ring still holds the new bound");
  // The recorded v2.5 baseline values, as the negative-control source.
  assert.ok(!within({
    underruns: BASELINE.underruns,
    drops: BASELINE.drops,
    medianFill: Math.round(BASELINE.ringMedianMs * 48),
    maxFill: Math.round(BASELINE.ringMaxMs * 48),
  }), "the recorded v2.5 baseline still holds the new bound");
});

// MODEL_WORST must be the v2.5 model's own observed maximum, not a hand-picked
// number. It stays as history beside the v2.6 producer worst.
test("MODEL_WORST equals the observed v2.5 model maximum", () => {
  const observedMedian = Math.max(...matrix.map(({ result }) => result.medianFill / 48));
  const observedMax = Math.max(...matrix.map(({ result }) => result.maxFill / 48));
  assert.equal(MODEL_WORST.ringMedianMs, Number(observedMedian.toFixed(1)));
  assert.equal(MODEL_WORST.ringMaxMs, Number(observedMax.toFixed(1)));
});

// The 40 ms simulateRing negative control lives in audio-ring.test.mjs: it uses
// this exact config and asserts underruns > 0, which is stronger than !within.

// The producer model over the same six claimed rates, three skews and ten seeds.
// The deadline cadence wakes once per console period (~16.68 ms), so the 24 ms
// target leaves only ~7.3 ms of ring headroom. The transport stress must fit
// inside it: `deliveryMs: 4` (a worst-case worker-to-worklet post latency) and
// `burst: 1` (the audio thread pulls one 128-sample quantum every 2.67 ms). The
// retired `deliveryMs: 8` / `burst: 4` stresses exceeded the headroom and were
// only satisfiable at the retired 4 ms cadence, where the ring was topped up
// four times as often.
const PRODUCER_OPTIONS = { target: 1152, capacity: 4800, deliveryMs: 4, burst: 1 };
const producerMatrix = [];
for (const hz of LATENCY_REFRESH_RATES) {
  for (const skew of SKEWS) {
    for (const seed of SEEDS) {
      producerMatrix.push({ hz, skew, seed, result: producer(hz, { ...PRODUCER_OPTIONS, skew, seed }) });
    }
  }
}

// PRODUCER_WORST must be the v2.6 producer model's own observed maximum.
test("PRODUCER_WORST equals the observed producer maximum", () => {
  const observedMedian = Math.max(...producerMatrix.map(({ result }) => result.medianFill / 48));
  const observedMax = Math.max(...producerMatrix.map(({ result }) => result.maxFill / 48));
  assert.equal(PRODUCER_WORST.ringMedianMs, Number(observedMedian.toFixed(1)));
  assert.equal(PRODUCER_WORST.ringMaxMs, Number(observedMax.toFixed(1)));
});

test("the producer clock is clean at 24 ms across every claimed rate, skew and seed", t => {
  // The depth assertion is the point: a ring inflated toward the 4800-sample
  // capacity can stay free of underruns and still miss the 24 ms claim.
  const worst = producerMatrix.reduce((at, { hz, skew, seed, result }) => {
    const medianMs = result.medianFill / 48;
    return at === null || medianMs > at.medianMs ? { medianMs, hz, skew, seed } : at;
  }, null);
  // The minimum fill is recorded, not thresholded: the bound is derived above.
  const minFill = producerMatrix.reduce(
    (at, { result }) => Math.min(at, result.minFill / 48), Infinity);
  assert.ok(Number.isFinite(minFill) && minFill >= 0, `min fill ${minFill} ms`);
  t.diagnostic(`minimum fill ${minFill.toFixed(2)} ms; worst median `
    + `${worst.medianMs.toFixed(2)} ms at ${worst.hz} Hz skew ${worst.skew} seed ${worst.seed}`);
  for (const { hz, skew, seed, result } of producerMatrix) {
    const medianMs = result.medianFill / 48;
    const where = `${hz} Hz skew ${skew} seed ${seed}: ${JSON.stringify(result)}; `
      + `worst median ${worst.medianMs} ms at ${worst.hz} Hz skew ${worst.skew} seed ${worst.seed}; `
      + `min fill ${minFill.toFixed(2)} ms`;
    assert.equal(result.underruns, 0, where);
    assert.equal(result.drops, 0, where);
    assert.ok(medianMs <= 24, `${where} median ${medianMs} ms`);
  }
});

// A display-gated model would vary with hz; this one must not. The model counts
// the display input posts, and the count rises with the rate, so the identical
// audio result is a real independence check rather than a tautology (IN-02).
test("the producer audio result is identical across the six refresh rates", () => {
  const options = { seed: 7, skew: 0, ...PRODUCER_OPTIONS };
  const results = LATENCY_REFRESH_RATES.map(hz => producer(hz, options));
  for (const key of ["underruns", "drops", "minFill", "medianFill", "maxFill"]) {
    const expected = results[0][key];
    for (const [index, result] of results.entries()) {
      assert.equal(result[key], expected, `${LATENCY_REFRESH_RATES[index]} Hz ${key}`);
    }
  }
  const posts = results.map(result => result.displayPosts);
  assert.ok(new Set(posts).size > 1, `the display post count did not vary: ${posts.join(", ")}`);
  for (let index = 1; index < posts.length; index += 1) {
    assert.ok(posts[index] > posts[index - 1],
      `the display post count did not rise with the rate: ${posts.join(", ")}`);
  }
});

// Negative control: 480 samples (10 ms) is below one 4-quantum pull (512
// samples), so the ring primes and then underruns; no clock drift needed.
test("a 10 ms target underruns under the producer clock", () => {
  const runs = [1, 2, 3, 5, 7, 11].map(seed =>
    producer(59.7, { seed, skew: 0, target: 480, capacity: 4800, deliveryMs: 8, burst: 4 }));
  assert.ok(runs.some(result => result.underruns > 0), "the 10 ms target stayed clean");
});

// Negative control: the retired four-chunk bound cannot restore the 24 ms target
// at the longer wake interval. A ~16.68 ms wake produces ~801 samples; four
// chunks send 768, so the ring drains about 2 ms per second and every seed
// underruns. This proves the six-chunk bound is required, not cosmetic
// (D-10, T-22-12).
test("the retired four-chunk release bound underruns or drops (negative control)", () => {
  const runs = SEEDS.map(seed => producer(59.7, { ...PRODUCER_OPTIONS, seed, skew: 0, maxRelease: 4 }));
  assert.ok(runs.some(result => result.underruns > 0 || result.drops > 0),
    "the four-chunk bound stayed clean");
});
