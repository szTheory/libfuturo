// SPDX-License-Identifier: Apache-2.0
// The recorded v2.5 latency baseline (history), the v2.6 after record and the
// v2.6 producer model worst, and the regression bound derived from them. Fill
// is in samples; convert with /48 at 48 kHz. Phase 24 tightens only this file.

// Headed v2.5 record (17-BASELINE.md): ring fill in ms at 48 kHz. History.
export const BASELINE = {
  recordedAt: "2026-12-19",
  source: "v2.5 shipped page at 09e093af",
  ringMedianMs: 57.7,
  ringMinMs: 41.7,
  ringMaxMs: 73.8,
  underruns: 0,
  drops: 0,
  speed: 1.00058,
  baseLatencyMs: 5.3,
  outputLatencyMs: 24.0,
};

// The v2.5 margin, kept as history. The v2.6 margin is smaller.
export const MARGIN = { ringMedianMs: 7, ringMaxMs: 10 };

// The v2.5 shipped simulateRing model's worst case over the six claimed rates,
// the three skews and the ten fixed seeds (60 Hz/-0.1% median, 59.7 Hz/-0.1%
// max). History; the v2.6 producer model supersedes it for the gate.
export const MODEL_WORST = { ringMedianMs: 61.7, ringMaxMs: 74.4 };

// The v2.6 after record (24-MEASUREMENT.md): one headed shipped-page run at the
// machine's real refresh (120.482 Hz). The picture-to-sound sum is the in-page
// estimate (ring median + baseLatency + outputLatency), not an optical
// calibration: 19.1 + 5.3 + 24.0 = 48.4 ms.
export const V26_AFTER = {
  recordedAt: "2026-12-20",
  source: "v2.6 shipped page at 7651bb0f",
  ringMedianMs: 19.1,
  ringMinMs: 7.2,
  ringMaxMs: 32.3,
  underruns: 0,
  drops: 0,
  speed: 0.99986,
  baseLatencyMs: 5.3,
  outputLatencyMs: 24.0,
  pictureToSoundEstimateMs: 48.4,
};

// The v2.6 producer model's observed maximum over the six claimed rates, the
// three skews and the ten fixed seeds (deliveryMs 4, burst 1): 59.7 Hz/-0.1%
// seed 17 for the median, seed 23 for the max. Measured, not hand-picked.
export const PRODUCER_WORST = { ringMedianMs: 14.4, ringMaxMs: 26.0 };

// The v2.6 margin: smaller than the v2.5 margin because the producer model is
// display-independent and the after run is one machine. It is not widened to
// hide a miss.
export const MARGIN_V26 = { ringMedianMs: 4, ringMaxMs: 4 };

// Bound = max(after + margin, producer worst + margin), in ms. The gate compares
// with <= (inclusive). medianFill is fills[length >> 1], the upper median for an
// even count, and the 2 s warm-up is exclusive (now > 2000).
export const BOUNDS = {
  ringMedianMs: Number(Math.max(
    V26_AFTER.ringMedianMs + MARGIN_V26.ringMedianMs,
    PRODUCER_WORST.ringMedianMs + MARGIN_V26.ringMedianMs,
  ).toFixed(1)),
  ringMaxMs: Number(Math.max(
    V26_AFTER.ringMaxMs + MARGIN_V26.ringMaxMs,
    PRODUCER_WORST.ringMaxMs + MARGIN_V26.ringMaxMs,
  ).toFixed(1)),
  underruns: 0,
  drops: 0,
};
