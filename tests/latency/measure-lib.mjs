// SPDX-License-Identifier: Apache-2.0
// Pure helpers for the latency runner. `tests/latency/measure.mjs` runs its main
// at import time, so shared logic cannot live there; this module is importable
// by tests and by the runner itself.
import { existsSync, readdirSync } from "node:fs";
import { join } from "node:path";

// The page's own confirmation of a press (D-13, D-14): the key reached the
// focused page, the page recorded a changed-paint hit, and the capture did not
// precede that paint. The browser leg is judged by the page, never by the native
// in-front rule: the Accessibility flag can be false while the key arrived and
// true while the page did not paint.
//
// The state check is windowed to the measured press interval (D-14). A
// non-Loading/Playing state invalidates the leg only when it falls inside the
// window; states during warm-up or after the capture window are reported but do
// not invalidate. A pause that began before the window and never resumed is
// caught by the effective state per press: the last state at or before the
// press's page time. A press with no page hit is excluded (N7), not accepted.
const WINDOW_GUARD_MS = 200;

function pageTime(screen, page, machMs) {
  return screen.clock.epoch_ms + (machMs - screen.clock.mach_ms) - page.timeOrigin;
}

// The measured press window in page time: first press `t0` to the last press's
// capture, plus a guard at each end. No presses, or no captured press, means no
// window: nothing is invalidated by timestamp, and the effective-state rule
// still judges any press passed to `accepts`.
function pressWindow(page, screen) {
  const presses = screen?.presses ?? [];
  if (presses.length === 0) return null;
  const first = presses[0];
  const last = [...presses].reverse().find(press => press.display !== undefined);
  if (first?.t0 === undefined || !last) return null;
  return {
    from: pageTime(screen, page, first.t0) - WINDOW_GUARD_MS,
    to: pageTime(screen, page, last.display) + WINDOW_GUARD_MS,
  };
}

// The last page state at or before `at`, or null when the log has no state yet.
function effectiveState(states, at) {
  let word = null;
  for (const [time, stateWord] of states) {
    if (time <= at) word = stateWord;
  }
  return word;
}

export function browserAcceptance(page, screen) {
  const rule = "pageConfirms";
  const invalid = (reason, extra = {}) => ({
    rule, valid: false, unconfirmed: true, reason,
    window: null, outOfWindowStates: [], ...extra, accepts: () => false,
  });
  if (!page) return invalid("no page log was recorded");
  const states = page.states ?? [];
  const hits = page.hits ?? [];
  const window = pressWindow(page, screen);
  const inWindow = at => window !== null && at >= window.from && at <= window.to;
  const outOfWindowStates = window === null
    ? states.map(([at, word]) => [at, word])
    : states.filter(([at]) => !inWindow(at)).map(([at, word]) => [at, word]);
  const paused = states.find(([at, word]) =>
    inWindow(at) && word !== "Loading" && word !== "Playing");
  if (paused) {
    return invalid(`the page log shows ${paused[1]} inside the measured window`,
      { window, outOfWindowStates });
  }
  return {
    rule,
    valid: true,
    unconfirmed: false,
    reason: null,
    window,
    outOfWindowStates,
    accepts: press => {
      const key = pageKeyFor(page, screen, press);
      if (!key) return false;
      const hit = hits.find(entry => entry.key.dispatched === key.dispatched);
      // A press the page never confirmed with a changed-paint hit is excluded,
      // not accepted on the native in-front rule (N7).
      if (!hit) return false;
      const state = effectiveState(states, pageTime(screen, page, press.t0));
      if (state !== null && state !== "Loading" && state !== "Playing") return false;
      // A hit but no captured response is a real miss, counted as
      // no_response_within_600ms rather than excluded.
      if (press.display === undefined) return true;
      return pageTime(screen, page, press.display) >= hit.paint - 1;
    },
  };
}

// The page key event that belongs to a probe press: dispatched within the window
// that starts at the press. Also drops a capture that came before the page
// painted the change, because the probe then matched something else in its region.
export function pageKeyFor(page, screen, press) {
  const t0 = screen.clock.epoch_ms + (press.t0 - screen.clock.mach_ms) - page.timeOrigin;
  return page.keys.find(entry => entry.dispatched >= t0 - 2 && entry.dispatched <= t0 + 300);
}

// Resolve the evidence directory for `--reuse DIR|latest`. `latest` picks the
// newest timestamped directory; a missing evidence root is a diagnosis, not a
// raw ENOENT from readdirSync (IN-07).
export function resolveReuseDir(reuse, evidence, {
  exists = existsSync,
  readdir = readdirSync,
} = {}) {
  if (reuse !== "latest") return { dir: reuse };
  if (!exists(evidence)) {
    return { error: "--reuse: no evidence directory yet; run a measurement first" };
  }
  const name = readdir(evidence).filter(entry => /^\d{8}-\d{6}$/.test(entry)).sort().at(-1);
  return { dir: join(evidence, name ?? "") };
}
