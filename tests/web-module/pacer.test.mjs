// SPDX-License-Identifier: Apache-2.0
// Speed of the frame pacer against simulated, uneven display timestamps.
import assert from "node:assert/strict";
import test from "node:test";

import { createPacer } from "../../examples/browser-player/libfuturo-player.mjs";
import { FPS_7800, FPS_NES, REFRESH_RATES, timestamps } from "./pacing-sim.mjs";

const SECONDS = 30;
const frameMsOf = ({ fpsNum, fpsDen }) => (1000 * fpsDen) / fpsNum;
const speedError = (frames, { fpsNum, fpsDen }, elapsedMs) =>
  Math.abs(frames - (elapsedMs * fpsNum) / (fpsDen * 1000)) / ((elapsedMs * fpsNum) / (fpsDen * 1000));

function run(pacer, times) {
  return times.map(({ now, missed }) => ({ frames: pacer.framesDue(now), missed }));
}
const total = calls => calls.reduce((sum, { frames }) => sum + frames, 0);
const elapsed = times => times.at(-1).now - times[0].now;

for (const [system, fps] of [["7800", FPS_7800], ["NES", FPS_NES]]) {
  for (const hz of REFRESH_RATES) {
    test(`${system} keeps its speed at ${hz} Hz with jitter and missed refreshes`, () => {
      const times = timestamps(hz, SECONDS);
      const calls = run(createPacer(fps), times);
      assert.ok(speedError(total(calls), fps, elapsed(times)) <= 0.005,
        `${total(calls)} frames in ${elapsed(times)} ms`);
      assert.ok(calls.every(({ frames }) => frames <= 4));
    });
  }
}

// NES at 59.94 Hz is 0.26% off, too near the lock limit to promise this.
for (const [system, fps, hz] of [
  ["7800", FPS_7800, 60], ["7800", FPS_7800, 59.94], ["NES", FPS_NES, 60],
]) {
  test(`${system} at ${hz} Hz gives one frame for each undisturbed refresh`, () => {
    for (const seed of [3, 7, 11, 1234]) {
      const calls = run(createPacer(fps), timestamps(hz, SECONDS, { seed }));
      const uneven = calls.filter(({ frames, missed }) => !missed && frames !== 1);
      assert.equal(uneven.length, 0, `seed ${seed}: ${uneven.length} uneven callbacks`);
    }
  });
}

// Locked, every refresh is exactly one frame for as long as it runs. Elapsed
// time accumulation would drop or double one within these two minutes.
for (const [system, fps, hz] of [
  ["7800", FPS_7800, 60], ["7800", FPS_7800, 59.94], ["NES", FPS_NES, 60],
]) {
  test(`${system} locks one frame to each refresh at ${hz} Hz`, () => {
    for (const seed of [3, 7, 11, 1234]) {
      const calls = run(createPacer(fps), timestamps(hz, 120, { seed, missEvery: 0 }));
      assert.equal(total(calls.slice(300)), calls.length - 300, `seed ${seed}`);
    }
  });
}

// Further off than the lock allows, the console's own speed is kept.
for (const hz of [59.7, 60.25]) {
  test(`${hz} Hz is not locked, so the speed stays within 0.1%`, () => {
    for (const seed of [3, 7, 11, 1234]) {
      const times = timestamps(hz, 120, { seed });
      const calls = run(createPacer(FPS_7800), times);
      assert.ok(speedError(total(calls), FPS_7800, elapsed(times)) <= 0.001, `seed ${seed}`);
    }
  });
}

test("120 Hz gives one frame for two refreshes, without 0 and 2 patterns", () => {
  const all = run(createPacer(FPS_7800), timestamps(120, SECONDS, { missEvery: 0 }));
  assert.ok(all.every(({ frames }) => frames === 0 || frames === 1));
  // Settled within 1 s: the warm-up, then the lock holding its verdict.
  const calls = all.slice(120);
  assert.ok(calls.every(({ frames }, at) => at === 0 || frames !== calls[at - 1].frames));
});

test("a gap over 100 ms or reset() yields one frame, not a burst", () => {
  const pacer = createPacer(FPS_7800);
  assert.equal(pacer.framesDue(1000), 1);
  for (let index = 1; index <= 40; index += 1) pacer.framesDue(1000 + index * 1000 / 60);
  assert.equal(pacer.framesDue(9000), 1);
  pacer.framesDue(9000 + 1000 / 60);
  pacer.reset();
  assert.equal(pacer.framesDue(9050), 1);
});

test("no call returns more than 4 and the excess is dropped", () => {
  const pacer = createPacer(FPS_7800);
  pacer.framesDue(0);
  assert.equal(pacer.framesDue(99), 4);
  assert.ok(pacer.framesDue(99 + frameMsOf(FPS_7800)) <= 1);
});

test("a first delta that is a missed refresh does not leave the estimate wrong", () => {
  const pacer = createPacer(FPS_7800);
  pacer.framesDue(0);
  pacer.framesDue(2000 / 60);
  const after = [];
  for (let index = 3; index < 600; index += 1) after.push(pacer.framesDue(index * 1000 / 60));
  assert.ok(after.slice(20).every(frames => frames === 1));
});

// Control: the frozen player's gate, reproduced from scheduleFrame() in
// examples/web-player/player.mjs, which cannot be imported without a page.
function legacyPacer(fps) {
  const FRAME_MS = frameMsOf(fps);
  let nextFrameAt = 0;
  return {
    framesDue(now) {
      if (now >= nextFrameAt) {
        nextFrameAt = now + FRAME_MS;
        return 1;
      }
      return 0;
    },
  };
}

test("negative control: the old gate misses the speed on the same harness", () => {
  const times = timestamps(60, SECONDS);
  const calls = run(legacyPacer(FPS_7800), times);
  assert.ok(speedError(total(calls), FPS_7800, elapsed(times)) > 0.005);
});
