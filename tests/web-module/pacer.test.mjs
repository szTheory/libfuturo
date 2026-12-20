// SPDX-License-Identifier: Apache-2.0
// Speed, gap and cap of the timer pacer against simulated worker-clock
// timestamps. The display-lock suite is retired: the pacer accumulates elapsed
// time, so a fixed 4 ms deadline cadence is its natural harness (P2).
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import { createPacer } from "../../examples/browser-player/pacing.mjs";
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

// A 4 ms deadline cadence is 250 wakeups a second, the worker's producer tick.
const DEADLINE_HZ = 250;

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

// P2: a 4 ms deadline cadence with +-1 ms jitter and occasional missed wakes.
// This replaces the retired display-lock assertions: production no longer tracks
// the refresh rate, it tracks elapsed worker time.
for (const [system, fps] of [["7800", FPS_7800], ["NES", FPS_NES]]) {
  test(`${system} keeps its speed on a jittered 4 ms deadline cadence (P2)`, () => {
    const times = timestamps(DEADLINE_HZ, SECONDS, { jitterMs: 1, missEvery: 97, seed: 7 });
    const calls = run(createPacer(fps), times);
    assert.ok(speedError(total(calls), fps, elapsed(times)) <= 0.005,
      `${total(calls)} frames in ${elapsed(times)} ms`);
    assert.ok(calls.every(({ frames }) => frames <= 4), "no wake exceeds the cap");
  });
}

// nextDeadline follows the pacer's accumulated `owed` time: the caller passes
// the same timestamp it gave framesDue, so a slow advance is subtracted from the
// next delay instead of shifting the grid forward (D-09, D-10).
test("nextDeadline follows owed and self-corrects after a late wake", () => {
  const frameMs = frameMsOf(FPS_7800);
  const pacer = createPacer(FPS_7800);
  // The first call is the reset branch: one frame, and the next boundary is half
  // a console period away (owed starts at frameMs / 2).
  assert.equal(pacer.framesDue(0), 1);
  assert.equal(pacer.nextDeadline(0), frameMs / 2, "the first deadline is not half a frame");

  // A wake exactly at that deadline advances once; the next boundary is one
  // console period later.
  const first = pacer.nextDeadline(0);
  assert.equal(pacer.framesDue(first), 1);
  const second = pacer.nextDeadline(first);
  assert.ok(Math.abs(second - (first + frameMs)) < 1e-9, `deadline drift ${second - first}`);

  // A wake that fires 2 ms late still advances once, and the deadline moves back
  // by the lateness: the emission after it is on the grid again.
  const late = second + 2;
  assert.equal(pacer.framesDue(late), 1);
  const corrected = pacer.nextDeadline(late);
  assert.ok(Math.abs(corrected - (second + frameMs)) < 1e-9,
    `the 2 ms late wake shifted the grid by ${corrected - (second + frameMs)} ms`);
});

// N6: a gap over 100 ms starts again with exactly one frame; a 99 ms gap is
// accumulated like any other interval and is capped, not reset.
test("a gap over 100 ms yields one frame and 99 ms accumulates normally (N6)", () => {
  const pacer = createPacer(FPS_7800);
  assert.equal(pacer.framesDue(0), 1);
  assert.equal(pacer.framesDue(99), 4, "99 ms accumulates and is capped, not reset");
  assert.equal(pacer.framesDue(200), 1, "101 ms is a stall: exactly one frame");

  const fresh = createPacer(FPS_7800);
  assert.equal(fresh.framesDue(1000), 1);
  assert.equal(fresh.framesDue(1099), 4, "a 99 ms gap after a reset also accumulates");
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

// N7: the excess above the cap is dropped, never carried into the next call.
test("no call returns more than 4 and the excess is dropped (N7)", () => {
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

// Control: the retired player's gate, reproduced from its scheduleFrame(),
// which could not be imported without a page.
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

// N9: the retired display-lock suite is absent and the timer-cadence
// replacements are present. This is the durable half of the PACE-04 diff
// evidence; the commit diff is the other half.
test("the display-lock assertions are absent and the timer replacements present (N9)", async () => {
  const source = await readFile(new URL(import.meta.url), "utf8");
  // The N9 block names the retired assertions, so exclude it from the absence scan.
  const body = source.split("// N9: the retired display-lock suite")[0];
  for (const retired of [
    "gives one frame for each undisturbed refresh",
    "locks one frame to each refresh at",
    "is not locked, so the speed stays within 0.1%",
    "120 Hz gives one frame for two refreshes",
  ]) {
    assert.ok(!body.includes(retired), `the retired display-lock test survives: ${retired}`);
  }
  for (const replacement of [
    "keeps its speed on a jittered 4 ms deadline cadence (P2)",
    "a gap over 100 ms yields one frame and 99 ms accumulates normally (N6)",
    "no call returns more than 4 and the excess is dropped (N7)",
  ]) {
    assert.ok(source.includes(replacement), `the timer-cadence replacement is missing: ${replacement}`);
  }
  const pacer = await readFile(
    new URL("../../examples/browser-player/pacing.mjs", import.meta.url), "utf8");
  for (const retired of ["PACER_LOCK", "PACER_WINDOW", "PACER_WARMUP", "PACER_SETTLE"]) {
    assert.ok(!pacer.includes(retired), `${retired} survives in pacing.mjs`);
  }
});
