// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import path from "node:path";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const {
  PROFILE_DIR_NAME,
  SESSION_DIR_NAME,
  profilePaths,
  flagValue,
  resolveProfileBase,
} = require("../../electron/identity.cjs");

const APP_DATA = path.join(path.sep, "scratch", "appData");
const GATE_BASE = path.join(path.sep, "scratch", "gate-profile");
const fakeApp = { getPath: name => (name === "appData" ? APP_DATA : null) };

function withArguments(argumentsList, envValue, run) {
  const savedArgv = process.argv;
  const savedEnv = process.env.LIBFUTURO_DESKTOP_PROFILE_BASE;
  process.argv = ["node", "gate", ...argumentsList];
  if (envValue === undefined) delete process.env.LIBFUTURO_DESKTOP_PROFILE_BASE;
  else process.env.LIBFUTURO_DESKTOP_PROFILE_BASE = envValue;
  try {
    return run();
  } finally {
    process.argv = savedArgv;
    if (savedEnv === undefined) delete process.env.LIBFUTURO_DESKTOP_PROFILE_BASE;
    else process.env.LIBFUTURO_DESKTOP_PROFILE_BASE = savedEnv;
  }
}

test("profilePaths composes the frozen literals under any base", () => {
  assert.equal(PROFILE_DIR_NAME, "LibFuturo Desktop");
  assert.equal(SESSION_DIR_NAME, "session");
  assert.deepEqual(profilePaths(APP_DATA), {
    userData: path.join(APP_DATA, "LibFuturo Desktop"),
    sessionData: path.join(APP_DATA, "LibFuturo Desktop", "session"),
  });
});

test("the gate-only base is honoured when --gate is present", () => {
  const base = withArguments(["--gate"], GATE_BASE, () => resolveProfileBase(fakeApp));
  assert.equal(base, GATE_BASE);
});

test("the env base is ignored without --gate", () => {
  const base = withArguments([], GATE_BASE, () => resolveProfileBase(fakeApp));
  assert.equal(base, APP_DATA);
});

test("the env base is ignored with --gate when unset", () => {
  const base = withArguments(["--gate"], undefined, () => resolveProfileBase(fakeApp));
  assert.equal(base, APP_DATA);
});

test("the env base is ignored with --gate when empty", () => {
  const base = withArguments(["--gate"], "", () => resolveProfileBase(fakeApp));
  assert.equal(base, APP_DATA);
});

test("a smoke run uses the explicit profile base", () => {
  const smokeBase = path.join(path.sep, "scratch", "smoke-profile");
  const base = withArguments(
    ["--smoke", "--smoke-profile", smokeBase],
    undefined,
    () => resolveProfileBase(fakeApp),
  );
  assert.equal(base, path.resolve(smokeBase));
});

test("flagValue accepts a single-dash value but not a following switch", () => {
  assert.equal(flagValue(["--smoke-receipt", "-receipt.json"], "--smoke-receipt"), "-receipt.json");
  assert.equal(flagValue(["--smoke-receipt", "--smoke-profile", "x"], "--smoke-receipt"), null);
  assert.equal(flagValue(["--smoke-receipt"], "--smoke-receipt"), null);
});

test("a smoke run without --smoke-profile fails closed", () => {
  assert.throws(
    () => withArguments(["--smoke"], undefined, () => resolveProfileBase(fakeApp)),
    /--smoke requires --smoke-profile/,
  );
});
