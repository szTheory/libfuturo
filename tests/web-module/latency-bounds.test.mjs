// SPDX-License-Identifier: Apache-2.0
// The shipped v2.5 simulateRing model against the recorded latency bound.
import assert from "node:assert/strict";
import test from "node:test";

import { AudioRing } from "../../examples/browser-player/audio-worklet.mjs";
import { createPacer } from "../../examples/browser-player/libfuturo-player.mjs";
import { LATENCY_REFRESH_RATES, simulateRing } from "./pacing-sim.mjs";
import { BASELINE, MODEL_WORST, MARGIN, BOUNDS } from "./latency-bounds.mjs";

// Phase 21 repoints this one line at the producer model.
const model = simulateRing;
const run = (hz, options = {}) => model({ AudioRing, createPacer, hz, ...options });

const within = ({ underruns, drops, medianFill, maxFill }) =>
  underruns <= BOUNDS.underruns
  && drops <= BOUNDS.drops
  && medianFill / 48 <= BOUNDS.ringMedianMs
  && maxFill / 48 <= BOUNDS.ringMaxMs;

test("the shipped model holds the recorded bound at 60 Hz", () => {
  const result = run(60, { seed: 7, skew: 0 });
  assert.ok(within(result), JSON.stringify(result));
});

const derive = (base, worst, margin) => Number(Math.max(base + margin, worst + margin).toFixed(1));

test("the bound is derived from the recorded baseline, model worst and margin", () => {
  assert.equal(BOUNDS.ringMedianMs,
    derive(BASELINE.ringMedianMs, MODEL_WORST.ringMedianMs, MARGIN.ringMedianMs));
  assert.equal(BOUNDS.ringMaxMs,
    derive(BASELINE.ringMaxMs, MODEL_WORST.ringMaxMs, MARGIN.ringMaxMs));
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

// The recorded coverage: six claimed rates, three skews and ten fixed seeds.
const SEEDS = [1, 2, 3, 5, 7, 11, 13, 17, 19, 23];
const SKEWS = [-0.001, 0, 0.001];
const matrix = [];
for (const hz of LATENCY_REFRESH_RATES) {
  for (const skew of SKEWS) {
    for (const seed of SEEDS) matrix.push({ hz, skew, seed, result: run(hz, { skew, seed }) });
  }
}

test("every claimed rate, skew and seed holds the recorded bound", () => {
  for (const { hz, skew, seed, result } of matrix) {
    assert.ok(within(result), `${hz} Hz skew ${skew} seed ${seed}: ${JSON.stringify(result)}`);
  }
});

// MODEL_WORST must be the model's own observed maximum, not a hand-picked number.
test("MODEL_WORST equals the observed model maximum", () => {
  const observedMedian = Math.max(...matrix.map(({ result }) => result.medianFill / 48));
  const observedMax = Math.max(...matrix.map(({ result }) => result.maxFill / 48));
  assert.equal(MODEL_WORST.ringMedianMs, Number(observedMedian.toFixed(1)));
  assert.equal(MODEL_WORST.ringMaxMs, Number(observedMax.toFixed(1)));
});

// Negative control: a deliberately bad config is rejected by the same predicate.
test("a 40 ms target underruns a 59.7 Hz display with a fast output clock", () => {
  const runs = [1, 2, 3, 5, 7, 11].map(seed =>
    run(59.7, { skew: 0.001, seed, target: 1920, capacity: 4800 }));
  assert.ok(runs.some(result => !within(result)), "the bad config was accepted");
});
