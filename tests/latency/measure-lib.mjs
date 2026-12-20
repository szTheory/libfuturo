// SPDX-License-Identifier: Apache-2.0
// Pure helpers for the latency runner. `tests/latency/measure.mjs` runs its main
// at import time, so shared logic cannot live there; this module is importable
// by tests and by the runner itself.
import { existsSync, readdirSync } from "node:fs";
import { join } from "node:path";

// The page's own confirmation of a press (D-13): the key reached the focused
// page, the page did not pause, and the capture did not precede the paint the
// page reported. The browser leg is judged by the page, never by the native
// in-front rule: the Accessibility flag can be false while the key arrived and
// true while the page did not paint.
//
// A page log with any state other than Loading/Playing is not evidence for a
// browser run at all. The rule is then invalid and every press is excluded with
// the reason recorded, instead of silently substituting `inFront` (WR-02).
export function browserAcceptance(page, screen) {
  const invalid = reason => ({
    rule: "pageConfirms",
    valid: false,
    unconfirmed: true,
    reason,
    accepts: () => false,
  });
  if (!page) return invalid("no page log was recorded");
  const paused = (page.states ?? [])
    .find(([, word]) => word !== "Loading" && word !== "Playing");
  if (paused) return invalid(`the page log shows ${paused[1]}, not Loading/Playing`);
  return {
    rule: "pageConfirms",
    valid: true,
    unconfirmed: false,
    reason: null,
    accepts: press => {
      const key = pageKeyFor(page, screen, press);
      if (!key) return false;
      const hit = page.hits.find(entry => entry.key.dispatched === key.dispatched);
      if (!hit || press.display === undefined) return true;
      const capture = screen.clock.epoch_ms + (press.display - screen.clock.mach_ms)
        - page.timeOrigin;
      return capture >= hit.paint - 1;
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
