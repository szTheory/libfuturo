// SPDX-License-Identifier: Apache-2.0
// The recorded v2.5 latency baseline and the regression bound derived from it.

// Headed v2.5 record (17-BASELINE.md): ring fill in ms at 48 kHz.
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

// Room for a headed run on a different day; a margin, not a target.
export const MARGIN = { ringMedianMs: 7, ringMaxMs: 10 };

// The shipped simulateRing model's worst case over the six claimed rates, the
// three skews and the ten fixed seeds (60 Hz/-0.1% median, 59.7 Hz/-0.1% max).
// A bound pinned to the browser median alone would fail this model.
export const MODEL_WORST = { ringMedianMs: 61.7, ringMaxMs: 74.4 };

// Bound = max(recorded baseline + margin, model worst + margin), in ms.
// Fill is in samples; convert with /48 at 48 kHz. The gate compares with <=
// (inclusive). medianFill is fills[length >> 1], the upper median for an even
// count, and the 2 s warm-up is exclusive (now > 2000). Phase 24 tightens only
// this file.
export const BOUNDS = {
  ringMedianMs: Number(Math.max(
    BASELINE.ringMedianMs + MARGIN.ringMedianMs,
    MODEL_WORST.ringMedianMs + MARGIN.ringMedianMs,
  ).toFixed(1)),
  ringMaxMs: Number(Math.max(
    BASELINE.ringMaxMs + MARGIN.ringMaxMs,
    MODEL_WORST.ringMaxMs + MARGIN.ringMaxMs,
  ).toFixed(1)),
  underruns: 0,
  drops: 0,
};
