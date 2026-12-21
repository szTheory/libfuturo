// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";
import { decodeFuseState, FUSE_WIRE_EXPECTED } from "./gate/assertions.mjs";

const require = createRequire(import.meta.url);
const { CSP, SECURITY_HEADERS } = require("../../electron/security.cjs");
const { PROFILE_DIR_NAME, SESSION_DIR_NAME, profilePaths } = require("../../electron/identity.cjs");

const REPO_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

function shippedMeta() {
  const html = fs.readFileSync(path.join(REPO_ROOT, "examples/browser-player/index.html"), "utf8");
  const match = html.match(/<meta http-equiv="Content-Security-Policy" content="([^"]+)">/);
  assert.ok(match, "the shipped page must carry a meta CSP");
  return match[1];
}

test("the response CSP is the shipped meta string plus frame-ancestors", () => {
  const meta = shippedMeta();
  assert.ok(CSP.startsWith(`${meta}; `), "the meta string must be an exact prefix");
  assert.ok(CSP.endsWith("; frame-ancestors 'none'"));
  assert.equal(CSP, `${meta}; frame-ancestors 'none'`);
});

test("SECURITY_HEADERS carries exactly the five companion headers", () => {
  assert.deepEqual(Object.keys(SECURITY_HEADERS).sort(), [
    "Cache-Control",
    "Content-Security-Policy",
    "Referrer-Policy",
    "X-Content-Type-Options",
    "X-Frame-Options",
  ]);
  assert.equal(SECURITY_HEADERS["Cache-Control"], "no-store");
  assert.equal(SECURITY_HEADERS["Content-Security-Policy"], CSP);
  assert.equal(SECURITY_HEADERS["Referrer-Policy"], "no-referrer");
  assert.equal(SECURITY_HEADERS["X-Content-Type-Options"], "nosniff");
  assert.equal(SECURITY_HEADERS["X-Frame-Options"], "DENY");
});

test("profilePaths composes the frozen literal without app.getName()", () => {
  const base = path.join(path.sep, "scratch", "appData");
  assert.deepEqual(profilePaths(base), {
    userData: path.join(base, PROFILE_DIR_NAME),
    sessionData: path.join(base, PROFILE_DIR_NAME, SESSION_DIR_NAME),
  });
  assert.equal(PROFILE_DIR_NAME, "LibFuturo Desktop");
  assert.equal(SESSION_DIR_NAME, "session");
});

test("the fuse wire decodes 48, 49 and 114", () => {
  assert.equal(decodeFuseState(48), "disabled");
  assert.equal(decodeFuseState(49), "enabled");
  assert.equal(decodeFuseState(114), "removed");
  assert.equal(decodeFuseState(0), "unknown");
});

test("the expected fuse wire disables NODE_OPTIONS and keeps CLI-inspect on", () => {
  assert.equal(FUSE_WIRE_EXPECTED["0"], 48, "RunAsNode must be disabled");
  assert.equal(FUSE_WIRE_EXPECTED["2"], 48, "NODE_OPTIONS must be disabled");
  assert.equal(FUSE_WIRE_EXPECTED["3"], 49, "CLI-inspect stays enabled (DEL-04)");
  assert.equal(FUSE_WIRE_EXPECTED["5"], 49, "OnlyLoadAppFromAsar must be enabled");
  assert.equal(FUSE_WIRE_EXPECTED["7"], 48, "GrantFileProtocolExtraPrivileges must be disabled");
});
