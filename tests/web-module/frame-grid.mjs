// SPDX-License-Identifier: Apache-2.0
// The console-grid criterion (D-10), one pure definition shared by the latency
// runner and its tests. No imports: `tests/latency/measure.mjs` runs its main at
// import time, so it cannot be the shared home for a function; this module can.
//
// "On the console grid" means: for consecutive frame emissions whose `advances`
// delta is 1, the distance between the emission interval and the exact console
// frame period has median at most 1.0 ms and p95 at most the run's measured
// display refresh interval. Emissions with delta > 1 are catch-ups (one wake
// covered several advances): counted, reported and excluded. A delta of 0 is
// malformed and never a sample.

export const GRID_MEDIAN_MAX_MS = 1.0;

// The exact console period from the core's rational rate (7800 NTSC 16.6784 ms
// / 59.958 Hz, NES NTSC 16.639 ms). Never a display estimate: the criterion is
// about the console's own cadence.
export function consoleFrameMs({ fpsNum, fpsDen }) {
  return (1000 * fpsDen) / fpsNum;
}

// Union every ring's frameTimes into one ascending list. The same emission
// appears in several rings (the worker repeats its 64-entry list on each ring),
// so dedupe by `at` with the last copy winning. The list is bounded per ring but
// a whole run spans many rings.
export function unionFrameTimes(rings) {
  const byAt = new Map();
  for (const ring of rings ?? []) {
    for (const entry of ring?.frameTimes ?? []) byAt.set(entry.at, entry);
  }
  return [...byAt.values()].sort((left, right) => left.at - right.at);
}

// The runner's nearest-rank percentile and one-decimal rounding
// (tests/latency/measure.mjs `stats`), copied so the runner and the test cannot
// disagree about the number.
function stats(values) {
  if (values.length === 0) return { n: 0 };
  const sorted = [...values].sort((left, right) => left - right);
  const at = q => sorted[Math.min(sorted.length - 1, Math.max(0, Math.ceil(q * sorted.length) - 1))];
  const round = value => Math.round(value * 10) / 10;
  return {
    n: sorted.length,
    median: round(at(0.5)),
    p95: round(at(0.95)),
    min: round(sorted[0]),
    max: round(sorted.at(-1)),
  };
}

// The grid statistic. Entries are deduped by `at` and sorted; consecutive pairs
// whose `advances` delta is 1 become one distance sample, delta > 1 pairs are
// counted as catch-ups and excluded, and delta 0 (or negative) is malformed and
// ignored. `frameMs` is `consoleFrameMs(...)`.
export function gridStats(frameTimes, frameMs) {
  const entries = [...new Map((frameTimes ?? []).map(entry => [entry.at, entry])).values()]
    .sort((left, right) => left.at - right.at);
  const distances = [];
  let catchUps = 0;
  for (let index = 1; index < entries.length; index += 1) {
    const delta = entries[index].advances - entries[index - 1].advances;
    if (delta > 1) {
      catchUps += 1;
      continue;
    }
    if (delta !== 1) continue; // delta 0 is malformed; never a grid sample
    distances.push(Math.abs((entries[index].at - entries[index - 1].at) - frameMs));
  }
  const result = stats(distances);
  if (result.n === 0) return { n: 0, median: null, p95: null, max: null, catchUps };
  return { n: result.n, median: result.median, p95: result.p95, max: result.max, catchUps };
}

// The pass rule: a real sample exists, the median is on the grid, and the p95 is
// within one measured display refresh. `n === 0` is a failure, never a vacuous
// pass (W4).
export function meetsGrid(result, refreshIntervalMs) {
  return Boolean(result) && result.n > 0
    && result.median <= GRID_MEDIAN_MAX_MS
    && result.p95 <= refreshIntervalMs;
}
