// SPDX-License-Identifier: Apache-2.0
// Pure helpers for the worker spike: digest naming, tail statistics, the
// per-rate summary, the aggregate pass evaluation, the single-rate soak
// verdict, the key-to-picture comparison and the evidence shape. No Node or
// browser globals, so both the runner and the unit test can import it.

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

// The Node producer model runs with the measured p95, floored at the 1 ms
// resolution of Date.now() so a clean 0 ms tail does not run with no delivery.
export function modelDeliveryMs(p95) {
  return Number.isFinite(p95) ? Math.max(p95, 1) : 1;
}

// One 60 s run's numbers. `run` is the page's `window.__spike` record:
// `reports` (each with at/fill/underruns/drops/received), `tails` and the rAF
// `refreshHz`. Counts and fills are for the reports after the 2 s warm-up.
export function summarizeRate(run, { rate, seed, headed, displayRefresh }) {
  // The page freezes `finalReports` at `done`; prefer that snapshot so the end
  // state is the one sampled at stop, never a report that arrived afterwards.
  const reports = Array.isArray(run?.finalReports)
    ? run.finalReports
    : Array.isArray(run?.reports) ? run.reports : [];
  const tails = Array.isArray(run?.tails) ? run.tails : [];
  const startAt = Number.isFinite(run?.startAt) ? run.startAt : 0;
  const tail = tailStats(tails);
  const normalizedTail = tail.n === 0
    ? { n: 0, p50: 0, p95: 0, max: 0 }
    : { n: tail.n, p50: tail.p50, p95: tail.p95, max: tail.max, min: tail.min };
  const row = {
    rate, seed, headed, displayRefresh,
    seconds: 0,
    underruns: 0,
    drops: 0,
    speed: 0,
    ringMedianMs: 0,
    ringMinMs: 0,
    ringMaxMs: 0,
    tail: normalizedTail,
    model: null,
    pass: false,
  };

  const warmIndex = reports.findIndex(report => report.at >= startAt + 2000);
  if (warmIndex < 0) return { ...row, failure: "no-warm-report" };

  const warm = reports[warmIndex];
  const end = reports.at(-1);
  const settled = reports.slice(warmIndex + 1);
  const fills = settled.map(report => report.fill).sort((a, b) => a - b);
  const seconds = (end.at - warm.at) / 1000;
  row.seconds = seconds;
  row.underruns = end.underruns - warm.underruns;
  row.drops = end.drops - warm.drops;
  row.speed = seconds > 0 ? (end.received - warm.received) / 48000 / seconds : 0;
  if (fills.length > 0) {
    row.ringMedianMs = fills[fills.length >> 1] / 48;
    row.ringMinMs = fills[0] / 48;
    row.ringMaxMs = fills[fills.length - 1] / 48;
  }
  if (tail.n === 0) return { ...row, failure: "no-tail" };
  return row;
}

// The pre-registered per-rate criteria. `failures` names each failed check.
// The four numeric thresholds are the only tunable numbers; the rest are
// validity checks that make a missing or impossible sample fail loudly.
export function evaluateRate(summary) {
  const failures = [];
  const add = name => {
    if (!failures.includes(name)) failures.push(name);
  };
  if (summary.failure) add(summary.failure);
  if (summary.failure !== "no-warm-report") {
    if (!summary.tail || summary.tail.n === 0) add("no-tail");
    else if (summary.tail.min < 0) add("negative-tail");
  }
  // A tail means the runner had a measurement to model. If the model block is
  // missing the row was never model-checked, so it must fail rather than skip.
  if (summary.tail && summary.tail.n > 0 && !summary.model) add("no-model");
  else if (summary.model && summary.model.underruns > 0) add("model-underrun");
  if (summary.underruns !== 0) add("underruns");
  if (summary.drops !== 0) add("drops");
  if (!(Math.abs(summary.speed - 1) <= 0.005)) add("speed");
  if (!(summary.ringMedianMs <= 25)) add("ringMedianMs");
  return { pass: failures.length === 0, failures };
}

// Full key-to-capture against the Phase 17 baseline. A null or undefined
// result is a missing capture, never a pass; a worker that stopped before or
// during the capture is not a producing-worker comparison.
export function compareKeyPicture(result, baseline = { median: 58.4, p95: 75.0 }) {
  if (result === null || result === undefined) {
    return { pass: false, failures: ["missing"], comparison: null, baseline };
  }
  const failures = [];
  if (!(result.n > 0)) failures.push("n");
  if (!(result.median <= baseline.median)) failures.push("median");
  if (!(result.p95 <= baseline.p95)) failures.push("p95");
  if (result.workerState !== undefined && result.workerState !== "producing") {
    failures.push("workerState");
  }
  return {
    pass: failures.length === 0,
    failures,
    comparison: { n: result.n, median: result.median, p95: result.p95 },
    baseline,
  };
}

// A single failing rate fails the gate, and a supplied rate with no row fails
// it too. The rate list is a parameter so this helper imports neither the
// display model nor a browser global. Called with two arguments it is the
// rate-only contract (SC-2); with three, the key-to-picture block is required
// and a null capture is a recorded `key-picture-missing` failure.
export function evaluateGate(rows, rates, keyPicture) {
  // Rows are keyed by the requested rate. `displayRefresh` is the measured
  // display, a separate field, never the row key. A row that is not an
  // explicit pass (a missing `pass` included) fails closed.
  const byRate = new Map(rows.map(row => [row.rate, row]));
  const failures = [];
  const missing = [];
  for (const rate of rates) {
    const row = byRate.get(rate);
    if (!row) {
      missing.push(rate);
      continue;
    }
    if (row.pass !== true) failures.push(rate);
  }
  if (arguments.length >= 3) {
    if (keyPicture === null || keyPicture === undefined) {
      failures.push("key-picture-missing");
      return { pass: false, failures, missing, keyPicture: null };
    }
    const comparison = compareKeyPicture(keyPicture, { median: 58.4, p95: 75.0 });
    if (!comparison.pass) failures.push("key-picture");
    return {
      pass: failures.length === 0 && missing.length === 0,
      failures,
      missing,
      keyPicture: comparison,
    };
  }
  return { pass: failures.length === 0 && missing.length === 0, failures, missing };
}

// The single-rate soak verdict. It applies the same per-row criteria as the
// gate (`evaluateRate`: the four numeric thresholds plus tail/model validity)
// and then fails closed on any recorded page/console error, a non-isolated
// page, or an extra caller-supplied failure such as a hidden window. A missing
// row is a failure, never a pass.
export function evaluateSoak(row, {
  errors = [], consoleErrors = [], crossOriginIsolated, extraFailures = [],
} = {}) {
  const failures = row ? [...evaluateRate(row).failures] : ["no-row"];
  const add = name => {
    if (!failures.includes(name)) failures.push(name);
  };
  for (const failure of extraFailures) add(failure);
  if (errors.length > 0) add("errors");
  if (consoleErrors.length > 0) add("consoleErrors");
  if (crossOriginIsolated !== false) add("crossOriginIsolated");
  return { pass: failures.length === 0, failures };
}

// The machine-readable gate record. Pure: the caller supplies the metadata and
// the rate list, so this helper imports no pacing module. A `keyPicture` of
// `undefined` means the capture was not requested; `null` means it was
// requested and produced no result.
export function evidenceShape(rows, meta, rates, keyPicture = undefined) {
  return {
    recordedAt: meta.recordedAt,
    head: meta.head,
    macOS: meta.macOS,
    chrome: meta.chrome,
    node: meta.node,
    displayRefresh: meta.displayRefresh,
    limits: meta.limits,
    headed: meta.headed,
    crossOriginIsolated: meta.crossOriginIsolated,
    files: meta.files,
    errors: meta.errors,
    consoleErrors: meta.consoleErrors,
    rates: rows,
    keyPicture: keyPicture === undefined ? null : keyPicture,
    gate: keyPicture === undefined
      ? evaluateGate(rows, rates)
      : evaluateGate(rows, rates, keyPicture),
  };
}
