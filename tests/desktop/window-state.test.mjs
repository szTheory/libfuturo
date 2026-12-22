// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  STATE_FILE_NAME,
  DEFAULT_SIZE,
  MIN_SIZE,
  intersects,
  restoreBounds,
  readWindowState,
  writeWindowState,
} = require("../../electron/window-state.cjs");

// Synthetic displays so the table never depends on the host screen.
const PRIMARY = { x: 0, y: 33, width: 1512, height: 883 };
const SECONDARY = { x: 1512, y: 33, width: 1920, height: 1057 };
const DISPLAYS = [{ workArea: PRIMARY }, { workArea: SECONDARY }];
const DEFAULT_BOUNDS = { x: 116, y: 75, width: 1280, height: 800 };

function tempStateFile() {
  const directory = fs.mkdtempSync(path.join(os.tmpdir(), "libfuturo-window-state-"));
  return { directory, file: path.join(directory, STATE_FILE_NAME) };
}

test("constants pin the default and minimum sizes", () => {
  assert.deepEqual(DEFAULT_SIZE, { width: 1280, height: 800 });
  assert.deepEqual(MIN_SIZE, { width: 960, height: 600 });
  assert.equal(STATE_FILE_NAME, "window-state.json");
});

test("intersects is true only for overlapping rects", () => {
  assert.equal(intersects({ x: 0, y: 0, width: 100, height: 100 }, { x: 50, y: 50, width: 100, height: 100 }), true);
  assert.equal(intersects({ x: 0, y: 0, width: 100, height: 100 }, { x: 200, y: 200, width: 100, height: 100 }), false);
  assert.equal(intersects({ x: 0, y: 0, width: 0, height: 100 }, { x: 0, y: 0, width: 100, height: 100 }), false);
  assert.equal(intersects(null, PRIMARY), false);
});

test("restoreBounds(null) centers the default size on the primary work area", () => {
  assert.deepEqual(restoreBounds(null, DISPLAYS), DEFAULT_BOUNDS);
});

test("a supplied primary area overrides display enumeration order", () => {
  // getAllDisplays() has no documented ordering, so the primary can be second.
  assert.deepEqual(
    restoreBounds(null, DISPLAYS, DEFAULT_SIZE, MIN_SIZE, SECONDARY),
    { x: 1832, y: 162, width: 1280, height: 800 },
  );
});

test("a malformed primary area falls back to the first display", () => {
  assert.deepEqual(
    restoreBounds(null, DISPLAYS, DEFAULT_SIZE, MIN_SIZE, { x: 0 }),
    DEFAULT_BOUNDS,
  );
});

test("an intersecting rect is clamped inside its work area", () => {
  assert.deepEqual(
    restoreBounds({ x: -50, y: -50, width: 1000, height: 700 }, DISPLAYS),
    { x: 0, y: 33, width: 1000, height: 700 },
  );
});

test("an accepted rect is raised to the minimum size", () => {
  assert.deepEqual(
    restoreBounds({ x: 100, y: 100, width: 500, height: 400 }, DISPLAYS),
    { x: 100, y: 100, width: 960, height: 600 },
  );
});

test("an off-screen rect falls back to the default", () => {
  assert.deepEqual(
    restoreBounds({ x: -5000, y: -5000, width: 1280, height: 800 }, DISPLAYS),
    DEFAULT_BOUNDS,
  );
});

test("a rect on the secondary display restores there", () => {
  assert.deepEqual(
    restoreBounds({ x: 1600, y: 100, width: 1200, height: 800 }, DISPLAYS),
    { x: 1600, y: 100, width: 1200, height: 800 },
  );
});

test("a rect larger than the work area is clamped to it", () => {
  assert.deepEqual(
    restoreBounds({ x: 0, y: 0, width: 5000, height: 5000 }, DISPLAYS),
    { x: 0, y: 33, width: 1512, height: 883 },
  );
});

test("missing, NaN, zero and negative dimensions fall back to the default", () => {
  const cases = [
    { x: 10, y: 10, width: 1200 },
    { x: 10, y: 10, width: Number.NaN, height: 800 },
    { x: 10, y: 10, width: 0, height: 800 },
    { x: 10, y: 10, width: -1200, height: 800 },
    { x: 10, y: 10, width: 1200, height: 0 },
  ];
  for (const saved of cases) {
    assert.deepEqual(restoreBounds(saved, DISPLAYS), DEFAULT_BOUNDS, JSON.stringify(saved));
  }
});

test("readWindowState returns null for a missing file and never throws", t => {
  const { directory, file } = tempStateFile();
  t.after(() => fs.rmSync(directory, { recursive: true, force: true }));
  assert.equal(readWindowState(file), null);
});

test("readWindowState returns null for invalid JSON, an array and non-numeric fields", () => {
  const { directory, file } = tempStateFile();
  fs.writeFileSync(file, "{not json");
  assert.equal(readWindowState(file), null);
  fs.writeFileSync(file, "[1,2,3]");
  assert.equal(readWindowState(file), null);
  fs.writeFileSync(file, JSON.stringify({ x: 1, y: 2, width: "1280", height: 800 }));
  assert.equal(readWindowState(file), null);
  fs.rmSync(directory, { recursive: true, force: true });
});

test("writeWindowState writes valid JSON that readWindowState reads back unchanged", () => {
  const { directory, file } = tempStateFile();
  const bounds = { x: 120, y: 80, width: 1280, height: 800 };
  writeWindowState(file, bounds);
  assert.deepEqual(JSON.parse(fs.readFileSync(file, "utf8")), bounds);
  assert.deepEqual(readWindowState(file), bounds);
  fs.rmSync(directory, { recursive: true, force: true });
});
