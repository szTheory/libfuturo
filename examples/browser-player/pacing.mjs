// SPDX-License-Identifier: Apache-2.0
// Display-refresh pacer moved verbatim out of the player; no DOM or Node globals.
export const MAX_FRAMES_PER_CALLBACK = 4;
export const PACER_WINDOW = 120; // refresh intervals kept for the period estimate
export const PACER_WARMUP = 10;
// Largest speed error accepted for locking. Much above this, a locked display
// drains or fills the audio ring faster than its rate control can follow.
export const PACER_LOCK = 0.003;
export const PACER_SETTLE = 30; // refreshes a new lock verdict must hold
export const PACER_GAP_MS = 100; // longer than this is a stall: start again

// Decides how many emulated frames are due at each display refresh. When a whole
// number of refreshes lasts within 0.3% of one frame, it runs exactly one frame
// per that many refreshes, so timestamp jitter cannot make 0 and 2 patterns;
// otherwise it accumulates elapsed time.
export function createPacer({ fpsNum, fpsDen }) {
  const frameMs = (1000 * fpsDen) / fpsNum;
  let last;
  let deltas;
  let owed; // ms of emulated time due, in either mode, so switching loses none
  let locked;
  let against; // refreshes in a row that disagreed with the current mode

  function reset() {
    last = null;
    deltas = [];
    // Half a frame ahead, so jitter around one frame per refresh stays at one.
    owed = frameMs / 2;
    locked = false;
    against = 0;
  }

  // Missed refreshes span several periods, so divide each by how many it spans.
  function period() {
    const median = [...deltas].sort((a, b) => a - b)[deltas.length >> 1];
    return deltas.reduce((sum, delta) =>
      sum + delta / Math.max(1, Math.round(delta / median)), 0) / deltas.length;
  }

  function framesDue(nowMs) {
    if (last === null || nowMs - last > PACER_GAP_MS) {
      reset();
      last = nowMs;
      return 1;
    }
    const delta = nowMs - last;
    if (delta <= 0) return 0;
    last = nowMs;
    deltas.push(delta);
    if (deltas.length > PACER_WINDOW) deltas.shift();

    const refresh = deltas.length < PACER_WARMUP ? 0 : period();
    const each = refresh ? Math.round(frameMs / refresh) : 0;
    const fits = each >= 1 && Math.abs(each * refresh - frameMs) / frameMs <= PACER_LOCK;
    // A noisy estimate near the limit must not flip the mode back and forth.
    against = fits === locked ? 0 : against + 1;
    if (against >= PACER_SETTLE || (locked && each < 1)) {
      locked = fits;
      against = 0;
    }
    // Locked, every refresh is worth exactly its share of a frame.
    owed += locked ? (Math.round(delta / refresh) * frameMs) / each : delta;
    const frames = Math.floor(owed / frameMs + 1e-9);
    owed -= frames * frameMs;
    // Anything above the cap is dropped, never caught up later.
    return Math.min(frames, MAX_FRAMES_PER_CALLBACK);
  }

  reset();
  return { framesDue, reset };
}
