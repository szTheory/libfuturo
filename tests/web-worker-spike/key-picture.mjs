// SPDX-License-Identifier: Apache-2.0
// Key-to-picture capture for the worker spike. Copied with provenance from
// tests/latency/measure.mjs: buildProbe (120-128), runProbe (157-172), stats
// (344-354) and the latency/inFront analysis (359-389). The optical probe is
// the Phase 17 tests/latency/screen-probe binary; this file never invents a new
// method, so the full key-to-capture number is comparable to the 58.4 ms median
// / 75.0 ms p95 baseline. A page-internal number is labelled and never compared
// to the full baseline.
import { execFileSync, spawn } from "node:child_process";
import {
  existsSync, mkdirSync, readFileSync, renameSync, statSync, writeFileSync,
} from "node:fs";
import { join } from "node:path";

import { ROOT } from "../web-module/fixtures.mjs";
import { compareKeyPicture } from "./spike-helpers.mjs";

const BIN = join(ROOT, ".local/playtest/bin");
// The Phase 17 keys: left arrow, right arrow and Return (the reset key).
const KEY = { left: 123, right: 124, resetKey: 36 };
const BASELINE = { median: 58.4, p95: 75.0 };

export { compareKeyPicture };

function newer(source, built) {
  return !existsSync(built) || statSync(source).mtimeMs > statSync(built).mtimeMs;
}

/** Build the Phase 17 screen probe with swiftc when its source is newer. */
export function buildProbe() {
  const source = join(ROOT, "tests/latency/screen-probe.swift");
  const built = join(BIN, "screen-probe");
  if (newer(source, built)) {
    mkdirSync(BIN, { recursive: true });
    execFileSync("swiftc", ["-O", "-swift-version", "5", source, "-o", built], { stdio: "inherit" });
  }
  return built;
}

/** Run the probe to completion and return its JSON. A failed result is kept
 * under a `.failed.json` name so a later run cannot mistake it for done. */
export function runProbe(probe, args, out) {
  return new Promise((resolve, reject) => {
    const child = spawn(probe, [...args, "--out", out], { stdio: ["ignore", "inherit", "inherit"] });
    child.on("error", reject);
    child.on("exit", code => {
      const result = existsSync(out) ? JSON.parse(readFileSync(out, "utf8")) : null;
      if (code === 0 && result) {
        resolve(result);
        return;
      }
      if (result) renameSync(out, out.replace(/\.json$/, ".failed.json"));
      reject(new Error(result?.error ?? `screen-probe exited with ${code}`));
    });
  });
}

/** Median/p95 of a sample, rounded to 0.1 ms like the Phase 17 summary. */
export function stats(values) {
  if (values.length === 0) return { n: 0 };
  const sorted = [...values].sort((a, b) => a - b);
  const at = q => sorted[Math.min(sorted.length - 1, Math.max(0, Math.ceil(q * sorted.length) - 1))];
  const round = value => Math.round(value * 10) / 10;
  return {
    n: sorted.length, median: round(at(0.5)), p95: round(at(0.95)), p99: round(at(0.99)),
    min: round(sorted[0]), max: round(sorted.at(-1)),
    mean: round(sorted.reduce((sum, value) => sum + value, 0) / sorted.length),
  };
}

// A press counts when the target was in front. The browser probe reports
// `active` and `refocused`; the same rule Phase 17 used for the app path.
const inFront = press => press.active && !press.refocused;

// The Phase 17 browser rule (measure.mjs:pageConfirms): the page itself is the
// stronger witness, because a browser window can lose the Accessibility
// frontmost flag while still receiving the posted key. Map the probe's mach
// clock to the page's performance clock through `timeOrigin`.
function pageConfirms(probe, page, pageTimeOrigin) {
  const clock = probe?.clock;
  const epoch = value => clock.epoch_ms + (value - clock.mach_ms) - pageTimeOrigin;
  return press => {
    const t0 = epoch(press.t0);
    const key = (page.keys ?? []).find(entry => entry.at >= t0 - 2 && entry.at <= t0 + 300);
    if (!key) return false;
    const paint = (page.paints ?? []).find(entry => entry.code === key.code && entry.at >= key.at);
    if (!paint || press.display === undefined) return true;
    return epoch(press.display) >= paint.at - 1;
  };
}

/** The key-to-capture sample from one probe JSON, with exclusions. When a page
 * log and its `timeOrigin` are supplied, use the Phase 17 browser confirmation;
 * otherwise fall back to the in-front rule. */
export function analyzeProbe(probe, { page, pageTimeOrigin } = {}) {
  const presses = Array.isArray(probe?.presses) ? probe.presses : [];
  const counts = page && Number.isFinite(pageTimeOrigin)
    ? pageConfirms(probe, page, pageTimeOrigin)
    : inFront;
  const valid = presses.filter(press => counts(press) && press.display !== undefined);
  return {
    presses: presses.length,
    excluded: presses.filter(press => !counts(press)).length,
    no_response_within_600ms: presses.filter(press => counts(press) && press.display === undefined).length,
    key_to_capture_ms: stats(valid.map(press => press.display - press.t0)),
  };
}

/** The page's own key-to-paint sample. Labelled: it excludes the capture path
 * and is not comparable to the full key-to-capture baseline. */
export function pageInternal(pageLog) {
  const keys = Array.isArray(pageLog?.keys) ? pageLog.keys : [];
  const paints = Array.isArray(pageLog?.paints) ? pageLog.paints : [];
  const values = [];
  for (const key of keys) {
    const paint = paints.find(entry => entry.code === key.code && entry.at >= key.at);
    if (paint) values.push(paint.at - key.at);
  }
  return {
    label: "page-internal key-to-paint; not comparable to the full key-to-capture baseline",
    n: values.length,
    key_to_paint_ms: stats(values),
  };
}

/**
 * Run the Phase 17 capture against the headed Chrome window. The worker is
 * producing throughout; a capture that ran while it was not is not a pass.
 * Writes `key-picture.json` under `dir` and returns the result.
 */
export async function captureKeyPicture({
  chromePid, dir, trials = 40, seconds = 35, rate = 60, seed, workerState, readPage,
}) {
  const probe = buildProbe();
  const screen = await runProbe(probe, [
    "--pid", String(chromePid), "--trials", String(trials), "--seconds", String(seconds),
    "--key", String(KEY.left), "--alt-key", String(KEY.right), "--reset-key", String(KEY.resetKey),
    "--warmup-ms", "6000",
  ], join(dir, "spike-screen.json"));

  // The page log arrives after the capture; read it once the probe is done and
  // use its own key/paint record as the Phase 17 browser confirmation.
  const pageInfo = readPage ? await readPage() : null;
  const analysis = analyzeProbe(screen, pageInfo
    ? { page: pageInfo.page, pageTimeOrigin: pageInfo.pageTimeOrigin }
    : {});
  const timing = analysis.key_to_capture_ms;
  const result = {
    rate,
    seed,
    workerState,
    trials,
    presses: analysis.presses,
    excluded: analysis.excluded,
    no_response_within_600ms: analysis.no_response_within_600ms,
    n: timing.n ?? 0,
    median: timing.median ?? 0,
    p95: timing.p95 ?? 0,
    baseline: BASELINE,
    comparison: null,
  };
  result.comparison = compareKeyPicture(result, BASELINE);
  result.baseline = result.comparison.baseline;
  writeFileSync(join(dir, "key-picture.json"), `${JSON.stringify(result, null, 2)}\n`);

  // Attach the labelled page-internal component. The page log is either the
  // one just read for confirmation or a browser-page.json already on disk.
  let pageLog = pageInfo?.page ?? null;
  if (!pageLog) {
    const pageFile = join(dir, "browser-page.json");
    if (existsSync(pageFile)) {
      try {
        pageLog = JSON.parse(readFileSync(pageFile, "utf8"));
      } catch {
        // A malformed page log must not hide the full-capture result.
      }
    }
  }
  if (pageLog) {
    result.pageInternal = pageInternal(pageLog);
    writeFileSync(join(dir, "key-picture.json"), `${JSON.stringify(result, null, 2)}\n`);
  }
  return result;
}
