// SPDX-License-Identifier: Apache-2.0
"use strict";

// Display preferences (WIN-10). Mute and Sharp pixels are stored as two strict
// booleans in <userData>/display-preferences.json. The file is read once at
// attach, written only on a genuine transition, and a malformed or hostile file
// reads as the page defaults without a crash or a rewrite. The preload owns the
// DOM observation and the one-click application; this module owns the I/O and
// validates the sender.

const fs = require("node:fs");
const path = require("node:path");
const { isAuthorizedEvent } = require("./window.cjs");

const PREFS_FILE_NAME = "display-preferences.json";
const PREFS_CHANGE_CHANNEL = "lf:prefs-change";
const PREFS_STATE_CHANNEL = "lf:prefs";
const DEFAULT_PREFERENCES = Object.freeze({ muted: false, sharp: false });

function defaults() {
  return { muted: false, sharp: false };
}

/**
 * Return a fresh { muted, sharp } with each field true only when it is strictly
 * true. Null, a non-object, an array, a missing field or a non-boolean value all
 * become false; extra keys are dropped.
 */
function normalizePreferences(value) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return defaults();
  return { muted: value.muted === true, sharp: value.sharp === true };
}

/**
 * Read the stored preferences. A missing, unreadable, invalid-JSON or malformed
 * file reads as the defaults. Never throws.
 */
function readDisplayPreferences(file) {
  try {
    return normalizePreferences(JSON.parse(fs.readFileSync(file, "utf8")));
  } catch {
    return defaults();
  }
}

/**
 * Write the normalized preferences atomically: create the parent directory,
 * write a temp file and rename it over the target so a reader never sees a
 * partial file. Returns the normalized object that was written.
 */
function writeDisplayPreferences(file, prefs) {
  const normalized = normalizePreferences(prefs);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  const temp = `${file}.tmp`;
  fs.writeFileSync(temp, `${JSON.stringify(normalized)}\n`);
  fs.renameSync(temp, file);
  return normalized;
}

/**
 * Seed current from disk, accept lf:prefs-change only from this window's main
 * app frame, write only on a genuine transition, send the stored value on
 * did-finish-load and once at attach. Returns a disposer that removes every
 * listener it added.
 */
function attachPreferenceIpc({ ipc, win, file, onPreferences = null } = {}) {
  let current = readDisplayPreferences(file);

  const send = () => {
    if (win.isDestroyed()) return;
    win.webContents.send(PREFS_STATE_CHANNEL, current);
  };

  const handler = (event, payload) => {
    if (!isAuthorizedEvent(event, win)) return;
    const next = normalizePreferences(payload);
    if (typeof onPreferences === "function") onPreferences(next);
    if (next.muted === current.muted && next.sharp === current.sharp) return;
    try {
      current = writeDisplayPreferences(file, next);
    } catch {
      // Persistence is best effort; a full disk must not crash the main
      // process. Keep the in-memory value so a later report can retry.
    }
  };

  ipc.on(PREFS_CHANGE_CHANNEL, handler);
  win.webContents.on("did-finish-load", send);
  send();

  return () => {
    ipc.removeListener(PREFS_CHANGE_CHANNEL, handler);
    win.webContents.removeListener("did-finish-load", send);
  };
}

module.exports = {
  PREFS_FILE_NAME,
  PREFS_CHANGE_CHANNEL,
  PREFS_STATE_CHANNEL,
  DEFAULT_PREFERENCES,
  normalizePreferences,
  readDisplayPreferences,
  writeDisplayPreferences,
  attachPreferenceIpc,
};
