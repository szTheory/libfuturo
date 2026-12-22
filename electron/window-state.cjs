// SPDX-License-Identifier: Apache-2.0
"use strict";

// Pure window-bounds predicate and atomic JSON store. No Electron import: the
// restore table is unit-tested in plain Node and the main process only supplies
// display work areas and the frozen-profile path.

const fs = require("node:fs");
const path = require("node:path");

const STATE_FILE_NAME = "window-state.json";
const DEFAULT_SIZE = Object.freeze({ width: 1280, height: 800 });
const MIN_SIZE = Object.freeze({ width: 960, height: 600 });

const RECT_FIELDS = ["x", "y", "width", "height"];

function isRect(value) {
  return Boolean(value) && typeof value === "object" && !Array.isArray(value) &&
    RECT_FIELDS.every(key => Number.isFinite(value[key]));
}

function intersects(a, b) {
  if (!isRect(a) || !isRect(b)) return false;
  return a.x < b.x + b.width && a.x + a.width > b.x &&
    a.y < b.y + b.height && a.y + a.height > b.y;
}

function workAreaOf(display, fallback) {
  if (display && isRect(display.workArea)) return display.workArea;
  return fallback;
}

function centered(area, defaultSize, minSize) {
  const width = Math.max(minSize.width, Math.min(defaultSize.width, area.width));
  const height = Math.max(minSize.height, Math.min(defaultSize.height, area.height));
  return {
    x: area.x + Math.round((area.width - width) / 2),
    y: area.y + Math.round((area.height - height) / 2),
    width,
    height,
  };
}

function clampTo(candidate, area, minSize) {
  const width = Math.max(minSize.width, Math.min(candidate.width, area.width));
  const height = Math.max(minSize.height, Math.min(candidate.height, area.height));
  return {
    x: Math.min(Math.max(candidate.x, area.x), area.x + area.width - width),
    y: Math.min(Math.max(candidate.y, area.y), area.y + area.height - height),
    width,
    height,
  };
}

/**
 * Accept a saved rect only when it has finite positive dimensions and touches a
 * display work area, then clamp it fully inside that work area. Anything else
 * (missing, off-screen, malformed) falls back to the default size centered on
 * the primary work area. `primaryArea` is the display the caller resolved via
 * `screen.getPrimaryDisplay()`; `getAllDisplays()` has no documented ordering,
 * so the first entry is only a fallback.
 */
function restoreBounds(
  saved,
  displays,
  defaultSize = DEFAULT_SIZE,
  minSize = MIN_SIZE,
  primaryArea = null,
) {
  const list = Array.isArray(displays) ? displays.filter(display => display && isRect(display.workArea)) : [];
  const fallbackArea = isRect(primaryArea)
    ? primaryArea
    : (list.length > 0
      ? list[0].workArea
      : { x: 0, y: 0, width: defaultSize.width, height: defaultSize.height });
  const candidate = isRect(saved) && saved.width > 0 && saved.height > 0 ? saved : null;
  const display = candidate ? list.find(entry => intersects(candidate, entry.workArea)) : undefined;
  if (!display) return centered(workAreaOf(display, fallbackArea), defaultSize, minSize);
  return clampTo(candidate, display.workArea, minSize);
}

/**
 * Read the saved rect. Returns null for a missing file, invalid JSON, a
 * non-object (including an array) or a rect with non-numeric fields, and never
 * throws, so a hostile or corrupt profile cannot stop the window from opening.
 */
function readWindowState(file) {
  try {
    const parsed = JSON.parse(fs.readFileSync(file, "utf8"));
    return isRect(parsed) ? parsed : null;
  } catch {
    return null;
  }
}

/** Write the rect atomically: temp file in the same directory, then rename. */
function writeWindowState(file, bounds) {
  const directory = path.dirname(file);
  fs.mkdirSync(directory, { recursive: true });
  const temp = `${file}.${process.pid}.tmp`;
  try {
    fs.writeFileSync(temp, `${JSON.stringify(bounds, null, 2)}\n`);
    fs.renameSync(temp, file);
  } catch (error) {
    try {
      fs.unlinkSync(temp);
    } catch {
      // The temp file may not exist; the original error is the one that matters.
    }
    throw error;
  }
}

module.exports = {
  STATE_FILE_NAME,
  DEFAULT_SIZE,
  MIN_SIZE,
  intersects,
  restoreBounds,
  readWindowState,
  writeWindowState,
};
