// SPDX-License-Identifier: Apache-2.0
// The rename-leftover guard and the positive FuturoPlayer surfaces. The scanner
// is pure, so the synthetic rows run in plain Node; the real-tree row is the
// same check `scripts/check-desktop-sources.sh` runs in CI.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";
import { scanText, scanRepository } from "../../scripts/desktop-rename.mjs";
import { RELEASE_TITLE } from "../../scripts/desktop-release.mjs";

const require = createRequire(import.meta.url);
const { ABOUT_NAME } = require("../../electron/about.cjs");
const { PROFILE_DIR_NAME } = require("../../electron/identity.cjs");
const { buildUpdateMessage } = require("../../electron/updates.cjs");
const { APP_ORIGIN_PREFIX } = require("../../electron/protocol.cjs");

const REPO_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const PKG = JSON.parse(fs.readFileSync(path.join(REPO_ROOT, "package.json"), "utf8"));

test("the scanner flags a user-visible old product name", () => {
  const violations = scanText('window.setTitle("LibFuturo Desktop");', "electron/window.cjs");
  assert.equal(violations.length, 1);
  assert.deepEqual(
    { file: violations[0].file, line: violations[0].line },
    { file: "electron/window.cjs", line: 1 },
  );
});

test("the scanner flags the hyphenated artifact spelling", () => {
  const violations = scanText("download LibFuturo-Desktop-0.2.0-arm64.dmg", "README.md");
  assert.equal(violations.length, 1);
});

test("the scanner ignores the frozen profile literal in its own file", () => {
  assert.deepEqual(
    scanText('const PROFILE_DIR_NAME = "LibFuturo Desktop";', "electron/identity.cjs"),
    [],
  );
});

test("the allowlist is file-specific, so the same line elsewhere fails", () => {
  const violations = scanText('const PROFILE_DIR_NAME = "LibFuturo Desktop";', "electron/main.cjs");
  assert.equal(violations.length, 1);
});

test("the scanner ignores the page-owned LibFuturo Player title", () => {
  assert.deepEqual(scanText('win.setTitle("LibFuturo Player");', "electron/window.cjs"), []);
});

test("the real tree has no rename leftovers", () => {
  assert.deepEqual(scanRepository({ root: REPO_ROOT }), []);
});

test("the build config carries the FuturoPlayer product and artifact names", () => {
  assert.equal(PKG.build.productName, "FuturoPlayer");
  assert.equal(PKG.build.artifactName, "FuturoPlayer-${version}-${arch}.${ext}");
  assert.equal(PKG.build.linux.executableName, "futuroplayer");
  assert.equal(PKG.build.deb.packageName, "futuroplayer");
});

test("the runtime surfaces read FuturoPlayer", () => {
  assert.equal(ABOUT_NAME, "FuturoPlayer");
  const mainSource = fs.readFileSync(path.join(REPO_ROOT, "electron/main.cjs"), "utf8");
  assert.match(mainSource, /app\.setName\("FuturoPlayer"\)/);
  assert.equal(
    buildUpdateMessage({ appVersion: "0.1.0", playerVersion: "0.6.1" }).message,
    "FuturoPlayer 0.1.0",
  );
  // The title derives from the one version constant, so it cannot drift.
  assert.match(RELEASE_TITLE, /^FuturoPlayer \d+\.\d+\.\d+$/);
});

test("the frozen upgrade and save identity is unchanged", () => {
  assert.equal(PKG.name, "libfuturo-desktop");
  assert.equal(PKG.build.appId, "org.libfuturo.desktop");
  assert.equal(PROFILE_DIR_NAME, "LibFuturo Desktop");
  assert.equal(APP_ORIGIN_PREFIX, "app://libfuturo/");
  assert.equal(PKG.version, "0.2.3");
});
