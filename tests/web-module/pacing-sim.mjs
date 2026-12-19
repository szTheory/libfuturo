// SPDX-License-Identifier: Apache-2.0
// Simulated display timestamps shared by the pacer and audio ring tests.

export const FPS_7800 = { fpsNum: 39375000, fpsDen: 656711 };
export const FPS_NES = { fpsNum: 39375000, fpsDen: 655171 };
export const REFRESH_RATES = [30, 50, 59.94, 60, 75, 120, 144];
// The six refresh rates the latency claims cover; 59.7 is not in REFRESH_RATES.
export const LATENCY_REFRESH_RATES = [59.7, 59.94, 60, 75, 120, 144];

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

// 60 s of the player against a simulated sound output: the pacer decides how
// many frames run at each refresh, each frame pushes its samples (delivered
// 0 to deliveryMs later, like a message to the worklet), and the output pulls
// 128 samples at a time, burst quanta at once, on a clock skew off the display's.
// Counts and fill are for the time after the first 2 s.
export function simulateRing({
  AudioRing, createPacer, fps = FPS_7800, hz, skew = 0, seed = 7, target, capacity,
  deliveryMs = 0, burst = 1, missEvery, seconds = 60,
}) {
  const RATE = 48000;
  const QUANTUM = 128;
  const ring = new AudioRing(capacity, target);
  const pacer = createPacer(fps);
  const output = new Float32Array(QUANTUM);
  const perFrame = (RATE * fps.fpsDen) / fps.fpsNum;
  const quantumMs = (1000 * QUANTUM) / (RATE * (1 + skew));
  const next = random(seed * 7919 + 1);
  const pending = [];
  let at = quantumMs * burst;
  let produced = 0;
  let frame = 0;
  let settled = null;
  const fills = [];
  const deliver = time => {
    while (pending.length && pending[0].at <= time) ring.push(pending.shift().samples);
  };
  const pullUntil = now => {
    for (; at <= now; at += quantumMs * burst) {
      deliver(at);
      for (let index = 0; index < burst; index += 1) ring.pull(output);
      if (settled) fills.push(ring.fill);
    }
  };
  const gap = missEvery ?? (hz >= 59 ? 307 : 0);
  for (const { now } of timestamps(hz, seconds, { seed, missEvery: gap })) {
    pullUntil(now);
    if (now > 2000) settled ??= { underruns: ring.underruns, drops: ring.drops };
    for (let count = pacer.framesDue(now); count > 0; count -= 1) {
      let samples = 54; // the first 7800 frame is partial
      if (frame > 0) {
        samples = Math.floor(frame * perFrame) - produced;
        produced += samples;
      }
      frame += 1;
      pending.push({ at: now + next() * deliveryMs, samples: new Int16Array(samples).fill(16384) });
      pending.sort((a, b) => a.at - b.at);
    }
  }
  fills.sort((a, b) => a - b);
  return {
    underruns: ring.underruns - settled.underruns,
    drops: ring.drops - settled.drops,
    minFill: fills[0],
    medianFill: fills[fills.length >> 1],
    maxFill: fills.at(-1),
    received: ring.received,
  };
}

// 60 s of the future design: audio chunks are produced on their own 4 ms clock
// (192 samples at 48 kHz) and delivered to the ring 0 to deliveryMs later,
// while the display only advances the pacer. The output pulls 128 samples at a
// time, burst quanta at once, on a clock skew off the display's. Audio is never
// gated on the display, so the result is independent of hz for a given seed.
export function simulateProducerClock({
  AudioRing, createPacer, fps = FPS_7800, hz, skew = 0, seed = 7, target, capacity,
  chunk = 192, deliveryMs = 0, burst = 1, seconds = 60,
}) {
  const RATE = 48000;
  const QUANTUM = 128;
  const chunkMs = (1000 * chunk) / RATE; // exactly 4 ms at 192 samples
  const quantumMs = (1000 * QUANTUM) / (RATE * (1 + skew));
  const ring = new AudioRing(capacity, target);
  const pacer = createPacer(fps);
  const output = new Float32Array(QUANTUM);
  const next = random(seed * 7919 + 1);
  const pending = [];
  let chunkAt = chunkMs;
  let at = quantumMs * burst;
  let settled = null;
  const fills = [];
  const produceUntil = time => {
    while (chunkAt <= time) {
      pending.push({ at: chunkAt + next() * deliveryMs, samples: new Int16Array(chunk).fill(16384) });
      pending.sort((a, b) => a.at - b.at);
      chunkAt += chunkMs;
    }
  };
  const deliver = time => {
    while (pending.length && pending[0].at <= time) ring.push(pending.shift().samples);
  };
  const pullUntil = now => {
    for (; at <= now; at += quantumMs * burst) {
      produceUntil(at);
      deliver(at);
      for (let index = 0; index < burst; index += 1) ring.pull(output);
      if (at > 2000) settled ??= { underruns: ring.underruns, drops: ring.drops };
      if (settled) fills.push(ring.fill);
    }
  };
  for (const { now } of timestamps(hz, seconds, { seed, missEvery: hz >= 59 ? 307 : 0 })) {
    pullUntil(now);
    pacer.framesDue(now); // video cadence only; the frame count is not used
  }
  pullUntil(seconds * 1000);
  fills.sort((a, b) => a - b);
  return {
    underruns: ring.underruns - settled.underruns,
    drops: ring.drops - settled.drops,
    minFill: fills[0],
    medianFill: fills[fills.length >> 1],
    maxFill: fills.at(-1),
    received: ring.received,
  };
}
