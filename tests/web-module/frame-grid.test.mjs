// SPDX-License-Identifier: Apache-2.0
// The console-grid criterion against the shipped pacer and its two controls
// (D-10, D-11). The exact pacer passes; the retired 0/2 display-lock pattern,
// built as the recorded delta-1 0/33.2 series, fails the median; 20 ms of wake
// jitter fails the naive model's p95 while the accumulator keeps speed. The
// controls live in Node, never in a second headed run.
import assert from "node:assert/strict";
import test from "node:test";

import { createPacer } from "../../examples/browser-player/pacing.mjs";
import {
  consoleFrameMs, gridStats, GRID_MEDIAN_MAX_MS, meetsGrid, unionFrameTimes,
} from "./frame-grid.mjs";
import { timestamps } from "./pacing-sim.mjs";

const FPS_7800 = { fpsNum: 39375000, fpsDen: 656711 };
const FRAME_MS = consoleFrameMs(FPS_7800);
const REFRESH_INTERVAL_MS = 1000 / 120.482; // the run's measured display refresh
const DEADLINE_HZ = 250; // one 4 ms worker wake per call
const SECONDS = 30;

// One frame time per wake that returned at least one advance, with the
// cumulative advance count.
function frameTimesFromPacer(pacer, times) {
  const frameTimes = [];
  let advances = 0;
  for (const { now } of times) {
    const frames = pacer.framesDue(now);
    if (frames <= 0) continue;
    advances += frames;
    frameTimes.push({ at: now, advances });
  }
  return frameTimes;
}

test("the exact 4 ms pacer stays on the console grid (P4)", () => {
  // A fixed 4 ms deadline cadence, no jitter and no missed wakes: the pacer's
  // natural harness. Not a refresh rate: production no longer tracks the display.
  const times = timestamps(DEADLINE_HZ, SECONDS, { jitterMs: 0, missEvery: 0 });
  const frameTimes = frameTimesFromPacer(createPacer(FPS_7800), times);
  const result = gridStats(frameTimes, FRAME_MS);
  assert.ok(result.n > 0, "no delta-1 sample");
  assert.equal(result.catchUps, 0, "an exact 4 ms cadence produced a catch-up");
  assert.ok(result.median <= GRID_MEDIAN_MAX_MS, `median ${result.median} ms`);
  assert.ok(result.p95 <= REFRESH_INTERVAL_MS, `p95 ${result.p95} ms`);
  assert.equal(meetsGrid(result, REFRESH_INTERVAL_MS), true);
});

test("the 0/33.2 delta-1 series fails the median for the retired display-lock reason (N6)", () => {
  // D-11 names the retired display-lock policy: two advances at one refresh and
  // none at the next. Under D-09/D-10 one entry is recorded per frame event, so a
  // literal 0/2-per-refresh pattern emits only delta-2 events, which the grid
  // definition excludes; that construction would be vacuous. The recorded
  // equivalent is this delta-1 series whose intervals alternate ~0 ms and
  // 33.2 ms, which fails the median for the same reason: the picture lands twice
  // at one instant and then misses a whole console period.
  //
  // The two entries "at one instant" carry distinct `at` values 0.01 ms apart so
  // they survive the union's dedupe-by-`at`; the separation is far below any real
  // frame interval and does not change the verdict.
  const frameTimes = [];
  let advances = 0;
  let at = 0;
  for (let index = 0; index < 200; index += 1) {
    advances += 1;
    frameTimes.push({ at, advances });
    advances += 1;
    frameTimes.push({ at: at + 0.01, advances });
    at += 33.2;
  }
  const result = gridStats(frameTimes, FRAME_MS);
  assert.ok(result.n > 0, "the control produced no delta-1 sample");
  assert.ok(result.median > GRID_MEDIAN_MAX_MS,
    `the display-lock series passed the median at ${result.median} ms`);
  assert.equal(meetsGrid(result, REFRESH_INTERVAL_MS), false);
});

test("20 ms wake jitter fails the naive p95 while the accumulator keeps speed (N7)", () => {
  // Wake times with +-20 ms of deterministic jitter (a fixed seed), sorted into
  // the order the event loop would run them.
  const wakes = timestamps(DEADLINE_HZ, SECONDS, { jitterMs: 20, missEvery: 0, seed: 11 })
    .map(({ now }) => now)
    .sort((left, right) => left - right);

  // The naive one-frame-per-wake model: each wake emits one advance. Its frame
  // intervals are the wake intervals, so the criterion is sensitive to the
  // jitter and the p95 fails.
  const naive = wakes.map((now, index) => ({ at: now, advances: index + 1 }));
  const naiveResult = gridStats(naive, FRAME_MS);
  assert.ok(naiveResult.p95 > REFRESH_INTERVAL_MS,
    `the jittered naive model passed the p95 at ${naiveResult.p95} ms`);
  assert.equal(meetsGrid(naiveResult, REFRESH_INTERVAL_MS), false);

  // The shipped pacer on the same wake series: the accumulator governs how many
  // advances are due, not when the wake fires, so it keeps speed and the cap.
  const pacer = createPacer(FPS_7800);
  let frames = 0;
  let most = 0;
  for (const now of wakes) {
    const due = pacer.framesDue(now);
    frames += due;
    most = Math.max(most, due);
  }
  const elapsed = wakes.at(-1) - wakes[0];
  const expected = (elapsed * FPS_7800.fpsNum) / (FPS_7800.fpsDen * 1000);
  assert.ok(Math.abs(frames - expected) / expected <= 0.005,
    `${frames} frames against ${expected.toFixed(1)} expected`);
  assert.ok(most <= 4, `a wake returned ${most} frames`);
});

test("catch-ups are counted and excluded and delta 0 is malformed", () => {
  const series = [
    { at: 0, advances: 1 },
    { at: 16.68, advances: 2 }, // delta 1: sample, distance 0
    { at: 33.36, advances: 5 }, // delta 3: catch-up, excluded
    { at: 50.04, advances: 5 }, // delta 0: malformed, ignored
    { at: 66.72, advances: 6 }, // delta 1: sample, distance 0
  ];
  const result = gridStats(series, 16.68);
  assert.equal(result.n, 2);
  assert.equal(result.catchUps, 1);
  assert.equal(result.median, 0);
  assert.equal(result.max, 0);
});

test("the union dedupes by at (last wins) and sorts ascending", () => {
  const union = unionFrameTimes([
    { frameTimes: [{ at: 2, advances: 2 }, { at: 1, advances: 1 }] },
    { frameTimes: [{ at: 2, advances: 7 }, { at: 3, advances: 3 }] },
    { frameTimes: [] },
    {},
  ]);
  assert.deepEqual(union, [
    { at: 1, advances: 1 },
    { at: 2, advances: 7 },
    { at: 3, advances: 3 },
  ]);
  // An empty union is a failure, never a vacuous pass (W4).
  assert.equal(gridStats([], FRAME_MS).n, 0);
  assert.equal(meetsGrid(gridStats([], FRAME_MS), REFRESH_INTERVAL_MS), false);
});
