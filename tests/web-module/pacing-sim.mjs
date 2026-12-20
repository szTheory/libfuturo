// SPDX-License-Identifier: Apache-2.0
// Simulated clocks shared by the pacer, audio-ring and latency-bound tests.
//
// Two models live here:
//   * `simulateRing` is the retired v2.5 path: a display pacer drives
//     frame-sized pushes into the ring. It is kept as the recorded baseline and
//     the N1 frame-push negative control, with its 2400/6000 constants passed
//     explicitly (D-28). It uses `createDisplayPacer`, a test-only copy of the
//     pre-Phase-21 display-lock pacer, so the shipped timer pacer cannot change
//     its meaning.
//   * `simulateProducerClock` is the shipped v2.6 path: the worker timer drives
//     frame-granular refill into a bounded pending buffer, releases <=192-sample
//     chunks, and gates release on the worklet's 64 ms reports.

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

// A test-only copy of the pre-Phase-21 display-lock pacer (examples/browser-player/
// pacing.mjs at commit ecdce79f^). Kept verbatim so `simulateRing` reproduces the
// recorded v2.5 baseline; the shipped timer pacer is `createPacer` in pacing.mjs.
const PACER_WINDOW = 120; // refresh intervals kept for the period estimate
const PACER_WARMUP = 10;
const PACER_LOCK = 0.003;
const PACER_SETTLE = 30; // refreshes a new lock verdict must hold
const PACER_GAP_MS = 100;
const MAX_FRAMES_PER_CALLBACK = 4;

export function createDisplayPacer({ fpsNum, fpsDen }) {
  const frameMs = (1000 * fpsDen) / fpsNum;
  let last;
  let deltas;
  let owed; // ms of emulated time due, in either mode, so switching loses none
  let locked;
  let against; // refreshes in a row that disagreed with the current mode

  function reset() {
    last = null;
    deltas = [];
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
    against = fits === locked ? 0 : against + 1;
    if (against >= PACER_SETTLE || (locked && each < 1)) {
      locked = fits;
      against = 0;
    }
    owed += locked ? (Math.round(delta / refresh) * frameMs) / each : delta;
    const frames = Math.floor(owed / frameMs + 1e-9);
    owed -= frames * frameMs;
    return Math.min(frames, MAX_FRAMES_PER_CALLBACK);
  }

  reset();
  return { framesDue, reset };
}

// 60 s of the v2.5 player against a simulated sound output: the display pacer
// decides how many frames run at each refresh, each frame pushes its samples
// (delivered 0 to deliveryMs later), and the output pulls 128 samples at a time,
// burst quanta at once, on a clock skew off the display's. Counts and fill are
// for the time after the first 2 s.
export function simulateRing({
  AudioRing, createPacer = createDisplayPacer, fps = FPS_7800, hz, skew = 0, seed = 7,
  target, capacity, deliveryMs = 0, burst = 1, missEvery, seconds = 60,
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

// 60 s of the shipped v2.6 producer. The worker wakes at the pacer's next exact
// frame deadline (one console period), runs the timer pacer, appends each
// advance's samples (frame-granular) to a bounded pending buffer, and releases up
// to `ceil(target / 192)` chunks, gated on the worklet's reports. `maxRelease`
// overrides that bound for the negative control. The output pulls 128 samples at
// a time on a clock skew off 48 kHz. Audio is independent of the display, so the
// result does not vary with `hz`.
export function simulateProducerClock({
  AudioRing, createPacer, fps = FPS_7800, hz, skew = 0, seed = 7, target, capacity,
  deliveryMs = 0, burst = 1, seconds = 60, maxRelease,
}) {
  const RATE = 48000;
  const QUANTUM = 128;
  const RELEASE = 192;
  // The full ring target in one wake: six 192-sample chunks at the 24 ms target.
  const MAX_RELEASE = maxRelease ?? Math.ceil(target / RELEASE);
  const REPORT_MS = 64;
  const PENDING_CAP = 4096;
  const ring = new AudioRing(capacity, target);
  const pacer = createPacer(fps);
  const output = new Float32Array(QUANTUM);
  const perFrame = (RATE * fps.fpsDen) / fps.fpsNum;
  const quantumMs = (1000 * QUANTUM) / (RATE * (1 + skew));
  const next = random(seed * 7919 + 1);
  const deliveries = [];
  let at = quantumMs * burst;
  let settled = null;
  const fills = [];
  const deliver = time => {
    while (deliveries.length && deliveries[0].at <= time) ring.push(deliveries.shift().samples);
  };
  const pullUntil = time => {
    for (; at <= time; at += quantumMs * burst) {
      deliver(at);
      for (let index = 0; index < burst; index += 1) ring.pull(output);
      if (at > 2000) settled ??= { underruns: ring.underruns, drops: ring.drops };
      if (settled) fills.push(ring.fill);
    }
  };

  let frame = 0;
  let produced = 0; // samples produced so far (frame-granular accumulation)
  let pending = 0; // samples waiting in the bounded buffer
  let overflow = 0; // samples dropped by the pending-buffer cap
  let sentSinceReport = 0;
  let lastReport = null;
  // The worklet's first report lands ~64 ms in (24 quanta), so release is free
  // for the first interval while the ring primes (D-12, W8).
  let lastReportAt = 0;
  const end = seconds * 1000;
  // The display refreshes at `hz` and posts input on each refresh. The shipped
  // worker's input never advances frames (D-16), so these posts are counted but
  // deliberately do not produce. The six-rate test compares the audio result
  // across rates while this count changes, so the equality is not a tautology.
  const displayMs = hz > 0 ? 1000 / hz : Infinity;
  let displayAt = displayMs;
  let displayPosts = 0;
  // The first wake is the pacer's next deadline (half a console period); each
  // following wake is the next exact frame boundary.
  for (let now = pacer.nextDeadline(0); now <= end + 1e-9; now = pacer.nextDeadline(now)) {
    while (displayAt <= now + 1e-9) {
      displayPosts += 1;
      displayAt += displayMs;
    }
    pullUntil(now);
    // The pacer decides the frames; each advance refills frame-granular samples.
    for (let count = pacer.framesDue(now); count > 0; count -= 1) {
      const nextProduced = Math.floor((frame + 1) * perFrame);
      let samples = nextProduced - produced;
      produced = nextProduced;
      frame += 1;
      if (pending + samples > PENDING_CAP) {
        const drop = pending + samples - PENDING_CAP;
        pending -= drop;
        overflow += drop;
      }
      pending += samples;
    }
    // A report every 64 ms; it is the gate's only fill source.
    if (now - lastReportAt >= REPORT_MS - 1e-9) {
      lastReport = { fill: ring.fill, workerAt: now };
      sentSinceReport = 0;
      lastReportAt = now;
    }
    // Release only below the target, freely before the first report; up to the
    // full ring target in one wake, each chunk at most 192 samples.
    for (let count = 0; count < MAX_RELEASE; count += 1) {
      if (pending <= 0) break;
      let fill = null;
      if (lastReport) {
        const consumed = Math.max(0, (now - lastReport.workerAt) * RATE / 1000);
        fill = lastReport.fill + sentSinceReport - consumed;
      }
      if (fill !== null && fill >= target) break;
      const size = Math.min(RELEASE, pending);
      pending -= size;
      sentSinceReport += size;
      deliveries.push({ at: now + next() * deliveryMs, samples: new Int16Array(size).fill(16384) });
      deliveries.sort((a, b) => a.at - b.at);
    }
  }
  pullUntil(end);
  fills.sort((a, b) => a - b);
  return {
    underruns: ring.underruns - settled.underruns,
    drops: ring.drops - settled.drops,
    minFill: fills[0],
    medianFill: fills[fills.length >> 1],
    maxFill: fills.at(-1),
    received: ring.received,
    overflow,
    displayPosts,
  };
}
