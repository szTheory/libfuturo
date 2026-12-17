// SPDX-License-Identifier: Apache-2.0
// Simulated display timestamps shared by the pacer and audio ring tests.

export const FPS_7800 = { fpsNum: 39375000, fpsDen: 656711 };
export const FPS_NES = { fpsNum: 39375000, fpsDen: 655171 };
export const REFRESH_RATES = [30, 50, 59.94, 60, 75, 120, 144];

// Park-Miller, so every run sees the same jitter.
export function random(seed) {
  let state = seed;
  return () => {
    state = (state * 48271) % 2147483647;
    return state / 2147483647;
  };
}

// Callback times in ms: a fixed refresh, up to jitterMs early or late, and a
// skipped refresh every missEvery callbacks (0 for none).
export function timestamps(hz, seconds, { jitterMs = 1, missEvery = 97, seed = 7 } = {}) {
  const next = random(seed);
  const times = [];
  let refresh = 0;
  for (let index = 0; refresh * 1000 / hz <= seconds * 1000; index += 1) {
    const missed = missEvery > 0 && index % missEvery === missEvery - 1;
    if (missed) refresh += 1;
    times.push({ now: refresh * 1000 / hz + (next() * 2 - 1) * jitterMs, missed });
    refresh += 1;
  }
  return times;
}
