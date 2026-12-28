// SPDX-License-Identifier: Apache-2.0
// Timer pacer: turns elapsed worker-clock time into whole emulated frames. The
// display no longer drives it, so there is no display-period estimate and no
// speed lock; it accumulates owed time from the exact rational frame period,
// resets to one frame after a stall, and caps the catch-up per call.
export const MAX_FRAMES_PER_CALLBACK = 4;
export const PACER_GAP_MS = 100; // longer than this is a stall: start again

// Decides how many emulated frames are due at each wake. Time accumulates from
// the exact rational frame period; jitter therefore averages out rather than
// flipping a per-refresh verdict. Anything above the cap is dropped, never
// caught up later, so a hitch cannot produce a burst.
export function createPacer({ fpsNum, fpsDen }) {
  const frameMs = (1000 * fpsDen) / fpsNum;
  let last;
  let owed; // ms of emulated time due

  function reset() {
    last = null;
    // Half a frame ahead, so the first interval loses none of its time.
    owed = frameMs / 2;
  }

  function framesDue(nowMs, fastForward = false) {
    if (last === null || nowMs - last > PACER_GAP_MS) {
      // A stall (or the first call) starts again with exactly one frame; the
      // elapsed time behind it is dropped, not replayed.
      reset();
      last = nowMs;
      return fastForward ? 2 : 1;
    }
    const delta = nowMs - last;
    if (delta <= 0) return 0;
    last = nowMs;
    owed += delta;
    const frames = Math.floor(owed / frameMs + 1e-9);
    // Subtract the uncapped count so the excess above the cap is dropped.
    owed -= frames * frameMs;
    return Math.min(fastForward ? frames * 2 : frames, MAX_FRAMES_PER_CALLBACK);
  }

  // The next exact frame boundary after `nowMs`. It is called immediately after
  // `framesDue(nowMs)`, so `owed` is the time still due and the boundary is
  // exactly that far away. The caller must pass the same `nowMs` it gave
  // `framesDue`: a wake that advances the core for 2 ms must not push the grid
  // 2 ms later, so the deadline comes from the tick's own timestamp and only the
  // timer delay is computed from the actual current time when the timer is set.
  function nextDeadline(nowMs) {
    return nowMs + Math.max(0, frameMs - owed);
  }

  reset();
  return { framesDue, nextDeadline, reset };
}
