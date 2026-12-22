// SPDX-License-Identifier: Apache-2.0
// The manual update table: the URL validator, the message copy and the
// response-0/1 handoff. Fake dialog/shell objects are passed in, so this table
// never imports Electron. A source read proves the module makes no network
// request and imports no updater package.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  RELEASES_URL,
  RELEASES_PATH,
  isAllowedReleaseUrl,
  buildUpdateMessage,
  showUpdateDialog,
} = require("../../electron/updates.cjs");

const REJECT_URLS = [
  "http://github.com/szTheory/libfuturo/releases",
  "https://github.com.evil/szTheory/libfuturo/releases",
  "https://user:pass@github.com/szTheory/libfuturo/releases",
  "https://github.com:8443/szTheory/libfuturo/releases",
  "https://github.com/szTheory/libfuturo/releases/latest",
  "https://github.com/szTheory/libfuturo/releases/latest/",
  "https://github.com/szTheory/libfuturo/releases/latestx",
  "https://github.com/szTheory/libfuturo/releases-evil",
  "https://github.com/szTheory/libfuturo/releasesXYZ",
  "https://github.com/szTheory/libfuturo/releases%2Flatest",
  "https://github.com/szTheory/libfuturo/releases",
  "https://github.com/szTheory/libfuturo/releases?q=desktop-v&expanded=false",
  "javascript:alert(1)",
  "file:///etc/hosts",
  "not a url",
  "",
  null,
  undefined,
  42,
];

test("isAllowedReleaseUrl accepts only the exact desktop releases URL", () => {
  assert.equal(RELEASES_URL, "https://github.com/szTheory/libfuturo/releases?q=desktop-v&expanded=true");
  assert.equal(RELEASES_PATH, "/szTheory/libfuturo/releases");
  assert.equal(isAllowedReleaseUrl(RELEASES_URL), true);
});

test("isAllowedReleaseUrl rejects scheme, host, credentials, port, sibling paths and queries", () => {
  for (const url of REJECT_URLS) {
    assert.equal(isAllowedReleaseUrl(url), false, JSON.stringify(url));
  }
});

test("buildUpdateMessage names both versions and states the manual path", () => {
  const { message, detail } = buildUpdateMessage({ appVersion: "0.1.0", playerVersion: "0.6.1" });
  assert.equal(message, "LibFuturo Desktop 0.1.0");
  assert.match(detail, /Bundled browser player 0\.6\.1/);
  assert.match(detail, /Updates are manual/i);
  assert.match(detail, /download the new version and replace the app/i);
  assert.match(detail, /no automatic update check/i);
  assert.doesNotMatch(`${message} ${detail}`, /up to date/i);
});

test("buildUpdateMessage renders unknown for a missing manifest, never null", () => {
  const { message, detail } = buildUpdateMessage({ appVersion: "0.1.0", playerVersion: null });
  assert.match(detail, /Bundled browser player unknown/);
  assert.doesNotMatch(`${message} ${detail}`, /null/);
});

test("showUpdateDialog contains a rejected message box", async () => {
  const dialog = { showMessageBox: async () => { throw new Error("parent destroyed"); } };
  const shell = { openExternal: async () => {} };
  const result = await showUpdateDialog({
    dialog,
    win: {},
    shell,
    appVersion: "0.0.0",
    playerVersion: "0.6.1",
  });
  assert.deepEqual(result, { opened: false });
});

test("showUpdateDialog opens the validated URL only for response 0", async () => {
  const opened = [];
  const options = [];
  const dialog = {
    showMessageBox: async (win, opts) => {
      options.push(opts);
      return { response: 0 };
    },
  };
  const shell = { openExternal: async url => opened.push(url) };
  const result = await showUpdateDialog({
    dialog,
    win: { id: 1 },
    shell,
    appVersion: "0.0.0",
    playerVersion: "0.6.1",
  });
  assert.deepEqual(result, { opened: true });
  assert.deepEqual(opened, [RELEASES_URL]);
  assert.equal(options[0].type, "info");
  assert.equal(options[0].title, "Check for Updates");
  assert.deepEqual(options[0].buttons, ["Open Releases Page", "Close"]);
  assert.equal(options[0].defaultId, 0);
  assert.equal(options[0].cancelId, 1);
});

test("showUpdateDialog opens nothing for response 1", async () => {
  const opened = [];
  const dialog = { showMessageBox: async () => ({ response: 1 }) };
  const shell = { openExternal: async url => opened.push(url) };
  const result = await showUpdateDialog({
    dialog,
    win: {},
    shell,
    appVersion: "0.0.0",
    playerVersion: "0.6.1",
  });
  assert.deepEqual(result, { opened: false });
  assert.deepEqual(opened, []);
});

test("showUpdateDialog refuses an unvalidated URL even on response 0", async () => {
  const opened = [];
  const dialog = { showMessageBox: async () => ({ response: 0 }) };
  const shell = { openExternal: async url => opened.push(url) };
  const result = await showUpdateDialog({
    dialog,
    win: {},
    shell,
    appVersion: "0.0.0",
    playerVersion: "0.6.1",
    releasesUrl: "https://github.com.evil/szTheory/libfuturo/releases",
  });
  assert.deepEqual(result, { opened: false });
  assert.deepEqual(opened, []);
});

test("showUpdateDialog swallows a rejected handoff and still reports opened", async () => {
  const dialog = { showMessageBox: async () => ({ response: 0 }) };
  const shell = { openExternal: async () => { throw new Error("no handler"); } };
  const result = await showUpdateDialog({
    dialog,
    win: {},
    shell,
    appVersion: "0.0.0",
    playerVersion: "0.6.1",
  });
  assert.deepEqual(result, { opened: true });
});

test("electron/updates.cjs contains no network request or updater package", () => {
  const source = fs.readFileSync(new URL("../../electron/updates.cjs", import.meta.url), "utf8");
  assert.equal(/fetch\s*\(/.test(source), false);
  assert.equal(/net\.request/.test(source), false);
  assert.equal(/electron-updater/.test(source), false);
  assert.equal(/autoUpdater/.test(source), false);
});
