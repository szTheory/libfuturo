// SPDX-License-Identifier: Apache-2.0
// The About panel mapping and the manifest read. No Electron import: the module
// takes app and payloadRoot as arguments, so these rows run in plain Node.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const { ABOUT_NAME, COPYRIGHT, readPlayerVersion, buildAboutOptions, installAbout } =
  require("../../electron/about.cjs");

function tempPayload(t) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "libfuturo-about-"));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  return dir;
}

test("readPlayerVersion returns the manifest moduleVersion", t => {
  const dir = tempPayload(t);
  fs.writeFileSync(path.join(dir, "manifest.json"), JSON.stringify({ moduleVersion: "0.6.1" }));
  assert.equal(readPlayerVersion(dir), "0.6.1");
});

test("readPlayerVersion returns null for a missing manifest", t => {
  const dir = tempPayload(t);
  assert.equal(readPlayerVersion(dir), null);
});

test("readPlayerVersion returns null for invalid JSON and never throws", t => {
  const dir = tempPayload(t);
  fs.writeFileSync(path.join(dir, "manifest.json"), "{ not json");
  assert.equal(readPlayerVersion(dir), null);
});

test("readPlayerVersion returns null for a non-string or empty moduleVersion", t => {
  for (const moduleVersion of [null, 61, {}, "", []]) {
    const dir = tempPayload(t);
    fs.writeFileSync(path.join(dir, "manifest.json"), JSON.stringify({ moduleVersion }));
    assert.equal(readPlayerVersion(dir), null, `moduleVersion ${JSON.stringify(moduleVersion)}`);
  }
});

test("buildAboutOptions maps the five measured fields", () => {
  assert.deepEqual(buildAboutOptions({ appVersion: "0.1.0", playerVersion: "0.6.1" }), {
    applicationName: "LibFuturo Desktop",
    applicationVersion: "0.1.0",
    version: "0.6.1",
    credits: "Bundled browser player 0.6.1",
    copyright: "Apache-2.0",
  });
  assert.equal(ABOUT_NAME, "LibFuturo Desktop");
  assert.equal(COPYRIGHT, "Apache-2.0");
});

test("a null player version yields unknown in version and credits", () => {
  const options = buildAboutOptions({ appVersion: "0.1.0", playerVersion: null });
  assert.equal(options.version, "unknown");
  assert.equal(options.credits, "Bundled browser player unknown");
  assert.equal(options.applicationVersion, "0.1.0");
});

test("installAbout sets the built options and returns them", t => {
  const dir = tempPayload(t);
  fs.writeFileSync(path.join(dir, "manifest.json"), JSON.stringify({ moduleVersion: "0.6.1" }));
  const calls = [];
  const app = {
    getVersion: () => "0.0.0",
    setAboutPanelOptions: options => calls.push(options),
  };
  const returned = installAbout({ app, payloadRoot: dir });
  assert.deepEqual(calls, [returned]);
  assert.deepEqual(returned, buildAboutOptions({ appVersion: "0.0.0", playerVersion: "0.6.1" }));
});
