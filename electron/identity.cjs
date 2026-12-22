// SPDX-License-Identifier: Apache-2.0
"use strict";

const fs = require("node:fs");
const path = require("node:path");

// Frozen storage identity. These literals are one-way: changing either after
// 0.1.0 ships orphans every IndexedDB save silently, because the profile is
// keyed by userData and IndexedDB is keyed by origin. Never derive them from
// app.getName() or the display name, so a queued rename cannot move the profile.
const PROFILE_DIR_NAME = "LibFuturo Desktop";
const SESSION_DIR_NAME = "session";

function profilePaths(base) {
  const userData = path.join(base, PROFILE_DIR_NAME);
  const sessionData = path.join(userData, SESSION_DIR_NAME);
  return { userData, sessionData };
}

// Return the token immediately after `name` only when it exists and is not
// itself a long switch. Used for --smoke-receipt and --smoke-profile so a
// missing value never consumes the next flag as a path. A path that merely
// starts with one dash (for example -receipt.json) is a legitimate value; the
// old startsWith("-") test dropped it silently and no receipt was written.
function flagValue(argv, name) {
  if (!Array.isArray(argv)) return null;
  const index = argv.indexOf(name);
  if (index === -1) return null;
  const value = argv[index + 1];
  if (typeof value !== "string" || value.startsWith("--")) return null;
  return value;
}

// The gate needs to substitute the profile base to prove the third-launch
// absence control; --user-data-dir and HOME cannot move appData on macOS. The
// substitution is gated on --gate so production always uses appData.
//
// A smoke run must never touch the real profile: it honors --smoke-profile
// before the single-instance lock and before ready (applyProfilePaths), so a
// smoke on a machine with the app open neither fails the lock nor writes the
// user's real profile. It fails closed when the flag is absent rather than
// silently falling through to appData.
function resolveProfileBase(app) {
  if (process.argv.includes("--smoke")) {
    const smokeProfile = flagValue(process.argv, "--smoke-profile");
    if (!smokeProfile) throw new Error("--smoke requires --smoke-profile <dir>");
    return path.resolve(smokeProfile);
  }
  const gate = process.argv.includes("--gate");
  const override = process.env.LIBFUTURO_DESKTOP_PROFILE_BASE;
  if (gate && typeof override === "string" && override.length > 0) return override;
  return app.getPath("appData");
}

// Must run before app.requestSingleInstanceLock() (the lock is scoped to
// userData) and before ready. setPath does not create the directory on 45.8.2.
function applyProfilePaths(app) {
  const base = resolveProfileBase(app);
  const { userData, sessionData } = profilePaths(base);
  fs.mkdirSync(sessionData, { recursive: true });
  app.setPath("userData", userData);
  app.setPath("sessionData", sessionData);
  return { base, userData, sessionData };
}

module.exports = {
  PROFILE_DIR_NAME,
  SESSION_DIR_NAME,
  profilePaths,
  flagValue,
  resolveProfileBase,
  applyProfilePaths,
};
