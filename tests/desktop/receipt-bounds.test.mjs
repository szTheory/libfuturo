// SPDX-License-Identifier: Apache-2.0
// Bounds assertions must not pass vacuously when an observation is missing.
// `makeAssertion` compares with JSON.stringify, so a null-vs-null pair would
// otherwise report a pass (IN-01).
import test from "node:test";
import assert from "node:assert/strict";
import { evaluateWindowReceipt } from "./gate/assertions.mjs";

function statusOf(window, id) {
  const receipt = evaluateWindowReceipt({ window });
  const assertion = receipt.assertions.find(entry => entry.id === id);
  assert.ok(assertion, `${id} is missing from the evaluated receipt`);
  return assertion.status;
}

const RECT = { x: 10, y: 20, width: 1280, height: 800 };

test("bounds assertions fail when both sides are null", () => {
  const window = {
    boundsSave: { normal: null, saved: null },
    boundsRestore: { saved: null, observed: null },
    boundsOffscreen: { expected: null, observed: null },
  };
  for (const id of ["window-bounds-save", "window-bounds-restore", "window-bounds-offscreen"]) {
    assert.equal(statusOf(window, id), "fail", `${id} must fail on null observations`);
  }
});

test("bounds assertions fail when only the observation is null", () => {
  const window = {
    boundsSave: { normal: RECT, saved: null },
    boundsRestore: { saved: RECT, observed: null },
    boundsOffscreen: { expected: RECT, observed: null },
  };
  for (const id of ["window-bounds-save", "window-bounds-restore", "window-bounds-offscreen"]) {
    assert.equal(statusOf(window, id), "fail", `${id} must fail on a missing observation`);
  }
});

test("bounds assertions pass when both sides match", () => {
  const window = {
    boundsSave: { normal: RECT, saved: RECT },
    boundsRestore: { saved: RECT, observed: RECT },
    boundsOffscreen: { expected: RECT, observed: RECT },
  };
  for (const id of ["window-bounds-save", "window-bounds-restore", "window-bounds-offscreen"]) {
    assert.equal(statusOf(window, id), "pass", `${id} must pass on equal rects`);
  }
});
