// SPDX-License-Identifier: Apache-2.0
// The audio ring on its own, then fed by the pacer against a simulated output.
import assert from "node:assert/strict";
import test from "node:test";

import {
  AudioRing, RING_CAPACITY, RING_RATE_ADJUST, RING_TARGET,
} from "../../examples/browser-player/audio-worklet.mjs";
import { createPacer } from "../../examples/browser-player/libfuturo-player.mjs";
import { REFRESH_RATES, simulateRing } from "./pacing-sim.mjs";

const RATE = 48000;
const QUANTUM = 128;
const loud = length => new Int16Array(length).fill(16384);

test("the ring has a 50 ms target and a 125 ms cap", () => {
  assert.deepEqual([RING_TARGET, RING_CAPACITY, RING_RATE_ADJUST], [2400, 6000, 0.005]);
});

test("silent until the target, then plays", () => {
  const ring = new AudioRing();
  const output = new Float32Array(QUANTUM);
  ring.push(loud(RING_TARGET - 1));
  ring.pull(output);
  assert.ok(output.every(value => value === 0));
  assert.equal(ring.report().fill, RING_TARGET - 1);
  ring.push(loud(1));
  ring.pull(output);
  assert.ok(output.every(value => value === 0.5));
});

test("an underrun outputs zeros, counts once and primes again", () => {
  const ring = new AudioRing();
  const output = new Float32Array(QUANTUM);
  ring.push(loud(RING_TARGET));
  for (let index = 0; index < 40; index += 1) ring.pull(output);
  assert.equal(ring.underruns, 1);
  assert.ok(output.every(value => value === 0));
  ring.push(loud(QUANTUM));
  ring.pull(output);
  assert.ok(output.every(value => value === 0), "not primed again yet");
  assert.equal(ring.underruns, 1);
});

test("overflow drops the oldest samples and counts them", () => {
  const ring = new AudioRing();
  ring.push(new Int16Array(100).fill(-16384));
  ring.push(loud(RING_CAPACITY));
  assert.deepEqual(ring.report(),
    { fill: RING_CAPACITY, underruns: 0, drops: 100, received: RING_CAPACITY + 100 });
  const output = new Float32Array(1);
  ring.pull(output);
  assert.equal(output[0], 0.5);
});

test("flush empties and primes again without counting", () => {
  const ring = new AudioRing();
  const output = new Float32Array(QUANTUM);
  ring.push(loud(RING_TARGET));
  ring.pull(output);
  ring.flush();
  ring.pull(output);
  assert.ok(output.every(value => value === 0));
  assert.deepEqual([ring.underruns, ring.drops, ring.fill], [0, 0, 0]);
});

test("the read step follows the fill by at most 0.5%, interpolating", () => {
  for (const [fill, step] of [
    [2400, 1], [3600, 1.0025], [4800, 1.005], [6000, 1.005], [1200, 0.9975],
  ]) {
    const ring = new AudioRing();
    ring.primed = true; // also below the target, where it would not start
    ring.push(Int16Array.from({ length: fill }, (_, at) => at));
    const output = new Float32Array(3);
    ring.pull(output);
    assert.ok(Math.abs(output[1] * 32768 - step) < 1e-3, `fill ${fill}: ${output[1] * 32768}`);
    assert.ok(Math.abs(output[2] * 32768 - 2 * step) < 1e-3, `fill ${fill}`);
  }
});

// 60 s of the player (see simulateRing in pacing-sim.mjs).
const simulate = (hz, options = {}) => {
  const { underruns, drops, medianFill } = simulateRing({ AudioRing, createPacer, hz, ...options });
  return { underruns, drops, medianFill };
};
const quiet = ({ underruns, drops }) => ({ underruns, drops });

const clean = { underruns: 0, drops: 0 };
const SEEDS = [1, 2, 3, 5, 7, 11, 13, 17, 19, 23];

for (const hz of REFRESH_RATES) {
  test(`${hz} Hz: no underrun or drop after 2 s, output clock 0.1% off`, () => {
    for (const skew of [-0.001, 0.001]) {
      for (const seed of SEEDS) {
        assert.deepEqual(quiet(simulate(hz, { skew, seed })), clean, `skew ${skew}, seed ${seed}`);
      }
    }
  });
}

// Displays about 0.45% off the console: too far to lock, so the pacer keeps the
// console's speed and the ring stays near its target.
for (const hz of [60.25, 59.7]) {
  test(`${hz} Hz: no underrun or drop after 2 s on a display the pacer does not lock to`, () => {
    for (const seed of SEEDS) assert.deepEqual(quiet(simulate(hz, { seed })), clean, `seed ${seed}`);
  });
}

// Sound that arrives late: each frame's samples delayed up to 8 ms, and the
// output taking four quanta (10.7 ms) at a time. Beyond what the player claims.
test("late delivery and bursty output stay clean at every rate", () => {
  for (const hz of REFRESH_RATES.filter(rate => rate >= 59)) {
    for (const skew of [-0.001, 0, 0.001]) {
      for (const seed of [1, 2, 3, 5, 7]) {
        const run = simulate(hz, { skew, seed, deliveryMs: 8, burst: 4 });
        assert.deepEqual(quiet(run), clean, `${hz} Hz, skew ${skew}, seed ${seed}`);
      }
    }
  }
});

test("the ring sits near its target, not 60 ms behind", () => {
  for (const hz of [59.94, 60, 120]) {
    const { medianFill } = simulate(hz);
    assert.ok(medianFill <= 55 * 48, `${hz} Hz: median ${(medianFill / 48).toFixed(1)} ms`);
  }
});

// Negative control: the simulation does see a target that is too small.
test("a 40 ms target underruns a 59.7 Hz display with a fast output clock", () => {
  const runs = [1, 2, 3, 5, 7, 11].map(seed =>
    simulate(59.7, { skew: 0.001, seed, target: 1920, capacity: 4800 }));
  assert.ok(runs.some(run => run.underruns > 0), "no underrun at 40 ms");
});
