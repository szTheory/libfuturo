// SPDX-License-Identifier: Apache-2.0
// The latency runner's pure acceptance rule and evidence-directory resolution.
// The full measurement is a phase-gate run; this covers the D-13 browser rule
// (never the native in-front fallback) and the --reuse diagnosis.
import assert from "node:assert/strict";
import test from "node:test";

import { browserAcceptance, resolveReuseDir } from "../latency/measure-lib.mjs";

const screen = { clock: { epoch_ms: 0, mach_ms: 0 } };

test("a clean page log judges the browser by page confirmation (D-13)", () => {
  const page = {
    timeOrigin: 0,
    states: [["0", "Loading"], ["1", "Playing"]],
    keys: [{ dispatched: 10 }],
    hits: [{ key: { dispatched: 10 }, paint: 50 }],
  };
  const acceptance = browserAcceptance(page, screen);
  assert.equal(acceptance.rule, "pageConfirms");
  assert.equal(acceptance.valid, true);
  assert.equal(acceptance.unconfirmed, false);
  assert.equal(acceptance.reason, null);
  // The key reached the page and the capture did not precede the paint.
  assert.equal(acceptance.accepts({ t0: 10, display: 50 }), true);
  // A capture before the paint matched something else in the probe's region.
  assert.equal(acceptance.accepts({ t0: 10, display: 40 }), false);
  // No page key event matches the press.
  assert.equal(acceptance.accepts({ t0: 500, display: 50 }), false);
});

test("a paused page invalidates the browser leg instead of falling back to inFront (WR-02)", () => {
  const page = {
    timeOrigin: 0,
    states: [["0", "Playing"], ["1", "Paused"], ["2", "Playing"]],
    keys: [{ dispatched: 10 }],
    hits: [{ key: { dispatched: 10 }, paint: 50 }],
  };
  const presses = [
    { active: true, refocused: false, t0: 10, display: 50 },
    { active: true, refocused: false, t0: 20, display: 60 },
  ];
  const acceptance = browserAcceptance(page, { ...screen, presses });
  assert.equal(acceptance.rule, "pageConfirms", "the rule used is recorded");
  assert.equal(acceptance.valid, false, "a paused page was accepted");
  assert.equal(acceptance.unconfirmed, true);
  assert.match(acceptance.reason, /Paused/, "the exclusion reason is recorded");
  // The native rule would have accepted both presses; the browser rule must not.
  assert.equal(presses.filter(press => press.active && !press.refocused).length, presses.length);
  assert.equal(presses.filter(press => acceptance.accepts(press)).length, 0,
    "a press passed the native fallback after the page paused");
});

test("a missing page log invalidates the browser leg", () => {
  const acceptance = browserAcceptance(null, screen);
  assert.equal(acceptance.valid, false);
  assert.equal(acceptance.unconfirmed, true);
  assert.match(acceptance.reason, /no page log/);
  assert.equal(acceptance.accepts({ t0: 10, display: 50 }), false);
});

test("a state during warm-up or after the capture window is reported, not invalidating (D-14)", () => {
  const page = {
    timeOrigin: 0,
    states: [["0", "Paused"], ["700", "Playing"]],
    keys: [{ dispatched: 1000 }],
    hits: [{ key: { dispatched: 1000 }, paint: 1040 }],
  };
  const presses = [{ t0: 1000, display: 1050 }];
  const acceptance = browserAcceptance(page, { ...screen, presses });
  assert.equal(acceptance.valid, true, "an out-of-window state invalidated the leg");
  assert.equal(acceptance.reason, null);
  assert.deepEqual(acceptance.window, { from: 800, to: 1250 }, "the measured press window");
  assert.equal(acceptance.outOfWindowStates.length, 2, "out-of-window states are reported");
  assert.equal(acceptance.accepts(presses[0]), true);
});

test("a state inside the measured window invalidates the browser leg (D-14)", () => {
  const page = {
    timeOrigin: 0,
    states: [["0", "Playing"], ["1000", "Paused"]],
    keys: [{ dispatched: 1000 }],
    hits: [{ key: { dispatched: 1000 }, paint: 1040 }],
  };
  const presses = [{ t0: 1000, display: 1050 }];
  const acceptance = browserAcceptance(page, { ...screen, presses });
  assert.equal(acceptance.valid, false, "a pause inside the window was accepted");
  assert.equal(acceptance.unconfirmed, true);
  assert.match(acceptance.reason, /Paused/);
  assert.equal(acceptance.accepts(presses[0]), false);
});

test("a pause before the window that never resumed is caught by the effective state (D-14)", () => {
  const page = {
    timeOrigin: 0,
    states: [["0", "Paused"]],
    keys: [{ dispatched: 1000 }],
    hits: [{ key: { dispatched: 1000 }, paint: 1040 }],
  };
  const presses = [{ t0: 1000, display: 1050 }];
  const acceptance = browserAcceptance(page, { ...screen, presses });
  // The pause began before the window, so the leg is not invalidated by
  // timestamp; the effective state at the press excludes it instead.
  assert.equal(acceptance.valid, true);
  assert.equal(acceptance.accepts(presses[0]), false,
    "a press under a pause that never resumed was accepted");
});

test("a press with no page hit is excluded, not accepted (N7)", () => {
  const page = {
    timeOrigin: 0,
    states: [["0", "Playing"]],
    keys: [{ dispatched: 10 }],
    hits: [],
  };
  const acceptance = browserAcceptance(page, screen);
  assert.equal(acceptance.accepts({ t0: 10, display: 50 }), false,
    "a press the page never confirmed with a hit was accepted");
});

test("a capture before the page's paint is excluded (N7)", () => {
  const page = {
    timeOrigin: 0,
    states: [["0", "Playing"]],
    keys: [{ dispatched: 10 }],
    hits: [{ key: { dispatched: 10 }, paint: 50 }],
  };
  const acceptance = browserAcceptance(page, screen);
  assert.equal(acceptance.accepts({ t0: 10, display: 40 }), false,
    "a capture that preceded the paint was accepted");
});

test("--reuse latest names a missing evidence directory instead of throwing ENOENT (IN-07)", () => {
  assert.deepEqual(
    resolveReuseDir("latest", "/evidence", { exists: () => false, readdir: () => [] }),
    { error: "--reuse: no evidence directory yet; run a measurement first" });
  assert.deepEqual(
    resolveReuseDir("latest", "/evidence", {
      exists: () => true,
      readdir: () => ["20260101-000000", "20260202-111111", "not-a-run"],
    }),
    { dir: "/evidence/20260202-111111" });
  // An explicit directory is passed through untouched.
  assert.deepEqual(
    resolveReuseDir("/given/dir", "/evidence", { exists: () => false, readdir: () => [] }),
    { dir: "/given/dir" });
  // No timestamped directory resolves to the root, which the runner rejects.
  assert.deepEqual(
    resolveReuseDir("latest", "/evidence", { exists: () => true, readdir: () => ["junk"] }),
    { dir: "/evidence" });
});
