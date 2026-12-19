// SPDX-License-Identifier: Apache-2.0
// Pure helpers for the worker spike: digest naming, tail statistics and the
// per-rate and aggregate pass evaluation. No Node or browser globals, so both
// the runner and the unit test can import it.

// The release digest rule: stem + "." + the first 16 hex characters + the
// original extension. A name with no dot keeps no trailing dot.
export function digestedName(name, sha256) {
  const dot = name.lastIndexOf(".");
  const stem = dot > 0 ? name.slice(0, dot) : name;
  const extension = dot > 0 ? name.slice(dot) : "";
  return `${stem}.${sha256.slice(0, 16)}${extension}`;
}

// Quantiles with the latency capture's rule: index ceil(q * n) - 1, clamped to
// the last element. The input array is copied, never mutated.
export function tailStats(values) {
  if (values.length === 0) return { n: 0 };
  const sorted = [...values].sort((a, b) => a - b);
  const at = q => sorted[Math.min(sorted.length - 1, Math.max(0, Math.ceil(q * sorted.length) - 1))];
  return {
    n: sorted.length,
    p50: at(0.5),
    p95: at(0.95),
    max: sorted.at(-1),
    min: sorted[0],
  };
}

// The pre-registered per-rate criteria. `failures` names each failed check.
export function evaluateRate(summary) {
  const failures = [];
  if (summary.underruns !== 0) failures.push("underruns");
  if (summary.drops !== 0) failures.push("drops");
  if (!(Math.abs(summary.speed - 1) <= 0.005)) failures.push("speed");
  if (!(summary.ringMedianMs <= 25)) failures.push("ringMedianMs");
  return { pass: failures.length === 0, failures };
}

// A single failing rate fails the gate, and a supplied rate with no row fails
// it too. The rate list is a parameter so this helper imports neither the
// display model nor a browser global.
export function evaluateGate(rows, rates) {
  const byRate = new Map(rows.map(row => [row.refreshHz, row]));
  const failures = [];
  const missing = [];
  for (const rate of rates) {
    const row = byRate.get(rate);
    if (!row) {
      missing.push(rate);
      continue;
    }
    if (row.pass === false) failures.push(rate);
  }
  return { pass: failures.length === 0 && missing.length === 0, failures, missing };
}
