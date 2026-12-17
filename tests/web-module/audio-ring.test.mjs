// SPDX-License-Identifier: Apache-2.0
// The audio ring on its own, then fed by the pacer against a simulated output.
import assert from "node:assert/strict";
import test from "node:test";

import {
  AudioRing, RING_CAPACITY, RING_RATE_ADJUST, RING_TARGET,
} from "../../examples/browser-player/audio-worklet.mjs";
import { createPacer } from "../../examples/browser-player/libfuturo-player.mjs";
import { FPS_7800, REFRESH_RATES, timestamps } from "./pacing-sim.mjs";

const RATE = 48000;
const QUANTUM = 128;
const loud = length => new Int16Array(length).fill(16384);

test("the ring has a 60 ms target and a 150 ms cap", () => {
  assert.deepEqual([RING_TARGET, RING_CAPACITY, RING_RATE_ADJUST], [2880, 7200, 0.005]);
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
    [2880, 1], [4320, 1.0025], [5760, 1.005], [7200, 1.005], [1440, 0.9975],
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

// 60 s of the player: the pacer decides how many frames run at each refresh,
// each frame pushes its samples, and the output takes 128 at a time on a clock
// that may run fast or slow against the display's.
function simulate(hz, { skew = 0, seed = 7 } = {}) {
  const ring = new AudioRing();
  const pacer = createPacer(FPS_7800);
  const output = new Float32Array(QUANTUM);
  const perFrame = (RATE * FPS_7800.fpsDen) / FPS_7800.fpsNum;
  const quantumMs = (1000 * QUANTUM) / (RATE * (1 + skew));
  let next = quantumMs;
  let produced = 0;
  let frame = 0;
  let settled = null;
  // A doubled 30 Hz refresh is longer than the 60 ms target, so only 60 Hz and
  // faster displays claim to ride through a missed one.
  const missEvery = hz >= 59 ? 307 : 0;
  for (const { now } of timestamps(hz, 60, { seed, missEvery })) {
    for (; next <= now; next += quantumMs) ring.pull(output);
    if (now > 2000) settled ??= { underruns: ring.underruns, drops: ring.drops };
    for (let count = pacer.framesDue(now); count > 0; count -= 1) {
      let samples = 54; // the first 7800 frame is partial
      if (frame > 0) {
        samples = Math.floor(frame * perFrame) - produced;
        produced += samples;
      }
      frame += 1;
      ring.push(loud(samples));
    }
  }
  assert.ok(ring.received > 59 * RATE, "the simulation did not produce a minute of sound");
  return {
    underruns: ring.underruns - settled.underruns,
    drops: ring.drops - settled.drops,
  };
}

const clean = { underruns: 0, drops: 0 };
const SEEDS = [1, 2, 3, 7, 11];

for (const hz of REFRESH_RATES) {
  test(`${hz} Hz: no underrun or drop after 2 s, output clock 0.1% off`, () => {
    for (const skew of [-0.001, 0.001]) {
      for (const seed of SEEDS) {
        assert.deepEqual(simulate(hz, { skew, seed }), clean, `skew ${skew}, seed ${seed}`);
      }
    }
  });
}

// At 59.7 Hz the pacer locks and runs 0.43% slow. The ring then settles near
// 400 samples while each frame swings it by 800, so it can still underrun: a
// known failure, recorded in .planning/WINDOWS.md and awaiting a decision.
for (const [hz, todo] of [[60.25, false], [59.7, "underruns at the slow edge of the lock"]]) {
  test(`${hz} Hz: no underrun or drop after 2 s at the edge of the lock`, { todo }, () => {
    for (const seed of SEEDS) assert.deepEqual(simulate(hz, { seed }), clean, `seed ${seed}`);
  });
}
