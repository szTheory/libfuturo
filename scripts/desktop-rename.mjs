#!/usr/bin/env node
// SPDX-License-Identifier: Apache-2.0
// Rename-leftover guard. The desktop product is FuturoPlayer; the old name
// `LibFuturo Desktop` survives only in three frozen internals (the profile
// directory, the npm package and the bundle id) and in the historical published
// 0.1.0 artifact names. This scanner fails on any other user-visible occurrence
// and on nothing else, so a stray old label cannot ship while the frozen
// identity stays exactly where the upgrade and save paths expect it.
//
//   node scripts/desktop-rename.mjs --check
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = path.resolve(SCRIPT_DIR, "..");

// Both spellings of the retired name. `LibFuturo Player` (the page-owned game
// title), `LibFuturo.app`, `libfuturo`, `libfuturo-desktop`, `org.libfuturo.desktop`
// and `app://libfuturo` deliberately do not match.
const OLD_NAME = /LibFuturo Desktop|LibFuturo-Desktop/;

// The surfaces a user can read. The browser payload, docs, and the native app
// are out of scope: this guard is about the desktop shell's own copy.
export const SCAN_TARGETS = [
  "package.json",
  "electron",
  "scripts/package-desktop.sh",
  "scripts/install-desktop-app.sh",
  "scripts/run-desktop-smoke.mjs",
  "scripts/record-desktop-artifact.mjs",
  "scripts/desktop-release.mjs",
  "scripts/release-desktop.sh",
  "scripts/check-desktop-gate.sh",
  "scripts/check-desktop-window.sh",
  "scripts/check-desktop-package.sh",
  "scripts/check-desktop-release.sh",
  "scripts/check-desktop-sources.sh",
  "scripts/check-desktop-clean-stage.sh",
  "scripts/verify-desktop-payload.sh",
  "scripts/stage-desktop-payload.sh",
  "scripts/desktop-archive.mjs",
  "tests/desktop",
  "README.md",
  "desktop-resources/README.md",
  ".github/workflows/desktop.yml",
];

// The scanner and its test carry old-name fixtures on purpose.
const EXCLUDED_BASENAMES = new Set(["desktop-rename.mjs", "rename.test.mjs"]);

/**
 * The exact lines that may keep the old name. Each rule names the file and a
 * substring the line must contain, so a new old-name line in the same file
 * still fails. The entries are the three frozen internals, the tests that pin
 * them, the frozen profile paths in the packaging scripts, and the historical
 * 0.1.0 artifact names in the README.
 */
export const ALLOWLIST = [
  // Frozen storage identity and the smoke's expected paths.
  { file: "electron/identity.cjs", lineIncludes: 'PROFILE_DIR_NAME = "LibFuturo Desktop"' },
  { file: "electron/smoke.cjs", lineIncludes: 'path.resolve(profileBase), "LibFuturo Desktop"' },
  { file: "electron/smoke.cjs", lineIncludes: 'path.basename(actualUserData) === "LibFuturo Desktop"' },

  // The smoke runner's profile guard.
  { file: "scripts/run-desktop-smoke.mjs", lineIncludes: "frozen `LibFuturo Desktop`" },
  { file: "scripts/run-desktop-smoke.mjs", lineIncludes: 'path.join(base, "LibFuturo Desktop")' },

  // Installer: the frozen profile path and the exact retired-bundle path it
  // removes after a verified install.
  { file: "scripts/install-desktop-app.sh", lineIncludes: "DESKTOP_STORAGE=" },
  { file: "scripts/install-desktop-app.sh", lineIncludes: "OLD_DESKTOP_APP=" },

  // Packaged preflight: the frozen profile and the retired-bundle absence check.
  { file: "scripts/check-desktop-package.sh", lineIncludes: "REAL_PROFILE=" },
  { file: "scripts/check-desktop-package.sh", lineIncludes: "OLD_DESKTOP_APP=" },

  // Release check: the frozen profile paths and the note that the historical
  // released stage still installs the old 0.1.0 artifact.
  { file: "scripts/check-desktop-release.sh", lineIncludes: "historical desktop-v0.1.0 artifact still carries the retired" },
  { file: "scripts/check-desktop-release.sh", lineIncludes: "local state_file=" },
  { file: "scripts/check-desktop-release.sh", lineIncludes: '"$PLAY_PROFILE/LibFuturo Desktop"' },

  // Gate expectations for the frozen profile paths.
  { file: "tests/desktop/gate/assertions.mjs", lineIncludes: 'path.join(expectedBase, "LibFuturo Desktop")' },
  { file: "tests/desktop/identity.test.mjs", lineIncludes: "LibFuturo Desktop" },
  { file: "tests/desktop/constants.test.mjs", lineIncludes: "LibFuturo Desktop" },
  { file: "tests/desktop/receipt-schema.test.mjs", lineIncludes: "LibFuturo Desktop" },
  // The release test asserts the rendered notes never mention the old name.
  { file: "tests/desktop/release.test.mjs", lineIncludes: "/LibFuturo Desktop/" },

  // README: the frozen save path and the real published 0.1.0 artifact names.
  { file: "README.md", lineIncludes: "Application Support/LibFuturo Desktop" },
  { file: "README.md", lineIncludes: "LibFuturo-Desktop-0.1.0-" },
];

/** True when this exact file/line pair is deliberately allowed. */
export function isAllowed(file, line) {
  return ALLOWLIST.some(rule => rule.file === file && line.includes(rule.lineIncludes));
}

/**
 * The old-name violations in one text. `file` must be repo-relative so the
 * allowlist keys match. Returns [{ file, line, text }] with 1-based lines.
 */
export function scanText(text, file) {
  const violations = [];
  String(text).split(/\r?\n/).forEach((line, index) => {
    if (!OLD_NAME.test(line)) return;
    if (isAllowed(file, line)) return;
    violations.push({ file, line: index + 1, text: line.trim() });
  });
  return violations;
}

function collectFiles(root, target, files) {
  const full = path.join(root, target);
  const stat = fs.statSync(full);
  if (!stat.isDirectory()) {
    files.push(target);
    return;
  }
  const entries = fs
    .readdirSync(full, { withFileTypes: true })
    .sort((left, right) => left.name.localeCompare(right.name));
  for (const entry of entries) {
    if (EXCLUDED_BASENAMES.has(entry.name)) continue;
    const relative = path.join(target, entry.name);
    if (entry.isDirectory()) collectFiles(root, relative, files);
    else if (entry.isFile()) files.push(relative);
  }
}

/** Scan every configured surface under `root` and return the violations. */
export function scanRepository({ root = REPO_ROOT } = {}) {
  const files = [];
  for (const target of SCAN_TARGETS) collectFiles(root, target, files);
  const violations = [];
  for (const file of files) {
    violations.push(...scanText(fs.readFileSync(path.join(root, file), "utf8"), file));
  }
  return violations;
}

function main() {
  if (!process.argv.includes("--check")) {
    process.stderr.write("usage: desktop-rename.mjs --check\n");
    process.exit(2);
  }
  const violations = scanRepository({ root: REPO_ROOT });
  if (violations.length > 0) {
    for (const violation of violations) {
      process.stderr.write(`${violation.file}:${violation.line}: ${violation.text}\n`);
    }
    process.stderr.write(`FAIL: ${violations.length} user-visible old product name(s) remain\n`);
    process.exit(1);
  }
  process.stdout.write("No rename leftovers: user-visible desktop surfaces read FuturoPlayer\n");
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main();
}
