// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import path from "node:path";
import { evaluateReceipt, evaluateLifecycleReceipt, makeAssertion, summarize, validateReceipt } from "./gate/assertions.mjs";

function validReceipt() {
  const assertions = [
    makeAssertion("origin", "app://libfuturo", "app://libfuturo"),
    makeAssertion("wasm-mime", "application/wasm", "application/wasm"),
  ];
  return { schemaVersion: 1, assertions, summary: summarize(assertions) };
}

test("a well-formed receipt validates", () => {
  assert.deepEqual(validateReceipt(validReceipt()), { ok: true, errors: [] });
});

test("schemaVersion must be 1", () => {
  const receipt = validReceipt();
  receipt.schemaVersion = 2;
  assert.equal(validateReceipt(receipt).ok, false);
});

test("an assertion without observed is rejected", () => {
  const receipt = validReceipt();
  delete receipt.assertions[0].observed;
  const result = validateReceipt(receipt);
  assert.equal(result.ok, false);
  assert.ok(result.errors.some(error => error.includes("observed")));
});

test("an assertion without expected is rejected", () => {
  const receipt = validReceipt();
  delete receipt.assertions[0].expected;
  assert.equal(validateReceipt(receipt).ok, false);
});

test("status must be pass or fail", () => {
  const receipt = validReceipt();
  receipt.assertions[0].status = "maybe";
  assert.equal(validateReceipt(receipt).ok, false);
});

test("summary counts must match the assertions", () => {
  const receipt = validReceipt();
  receipt.summary.pass = 99;
  const result = validateReceipt(receipt);
  assert.equal(result.ok, false);
  assert.ok(result.errors.some(error => error.includes("summary.pass")));
});

test("makeAssertion records the observed value", () => {
  const assertion = makeAssertion("x", "a", "b");
  assert.deepEqual(assertion, { id: "x", status: "fail", expected: "a", observed: "b" });
  assert.equal(makeAssertion("x", "a", "a").status, "pass");
});

test("a wrong restart profile fails its own assertion instead of being deduped away", () => {
  const base = path.join(path.sep, "scratch", "appData");
  const goodUserData = path.join(base, "LibFuturo Desktop");
  const capabilities = {
    userData: goodUserData,
    sessionData: path.join(goodUserData, "session"),
    gate: {},
  };
  const wrongUserData = path.join(path.sep, "WRONG", "LibFuturo Desktop");
  const restart = {
    userData: wrongUserData,
    sessionData: path.join(wrongUserData, "session"),
    gate: {},
  };

  const receipt = evaluateReceipt({ capabilities, restart, expectedBase: base });
  const byId = id => receipt.assertions.find(assertion => assertion.id === id);

  // Distinct ids survive the dedup in evaluateReceipt.
  assert.ok(byId("user-data"), "the capabilities path assertion must be present");
  assert.ok(byId("restart-user-data"), "the restart path assertion must be present");
  assert.ok(byId("restart-session-data"), "the restart session assertion must be present");

  // The capabilities launch still passes; the wrong restart profile fails.
  assert.equal(byId("user-data").status, "pass");
  assert.equal(byId("restart-user-data").status, "fail");
  assert.equal(byId("restart-session-data").status, "fail");
  assert.equal(receipt.summary.fail >= 2, true);
});

test("the absence launch is checked against its own profile base", () => {
  const baseA = path.join(path.sep, "scratch", "profile-a");
  const baseB = path.join(path.sep, "scratch", "profile-b");
  const absenceUserData = path.join(baseB, "LibFuturo Desktop");
  const absence = {
    userData: absenceUserData,
    sessionData: path.join(absenceUserData, "session"),
    gate: {},
  };

  const receipt = evaluateReceipt({ absence, expectedBase: baseA, absenceBase: baseB });
  const byId = id => receipt.assertions.find(assertion => assertion.id === id);

  assert.equal(byId("absence-user-data").status, "pass");
  assert.equal(byId("absence-session-data").status, "pass");

  // If the absence launch is mistakenly held to base A, the check fails loudly.
  const wrong = evaluateReceipt({ absence, expectedBase: baseA });
  assert.equal(wrong.assertions.find(assertion => assertion.id === "absence-user-data").status, "fail");
});

test("about-menu accepts the placeholder or a real shell version but not a malformed one", () => {
  const lifecycleFor = applicationVersion => ({
    about: {
      options: {
        applicationName: "LibFuturo Desktop",
        applicationVersion,
        version: "0.6.1",
        credits: "Bundled browser player 0.6.1",
        copyright: "Apache-2.0",
      },
      appVersion: applicationVersion,
      menuAbout: { role: "about", accelerator: null },
      showAboutPanel: "function",
      manifestVersion: "0.6.1",
    },
  });
  const statusOf = version => evaluateLifecycleReceipt({ lifecycle: lifecycleFor(version) })
    .assertions.find(entry => entry.id === "about-menu").status;
  assert.equal(statusOf("0.0.0"), "pass", "the recorded placeholder is explicit and accepted");
  assert.equal(statusOf("1.2.3"), "pass", "a real semver is accepted");
  assert.equal(statusOf(""), "fail", "a malformed version fails");
});

test("path assertions fail closed when the profile base is missing", () => {
  const receipt = evaluateReceipt({ capabilities: { userData: "/x", sessionData: "/x/session", gate: {} } });
  const byId = id => receipt.assertions.find(assertion => assertion.id === id);
  assert.equal(byId("user-data").status, "fail");
  assert.equal(byId("session-data").status, "fail");
});

test("the capture probe fails the gate when violation capture is broken", () => {
  const capabilities = {
    gate: { csp: { playerViolations: [], captureProbe: { attempted: true, captured: false } } },
  };
  const receipt = evaluateReceipt({ capabilities });
  const probe = receipt.assertions.find(assertion => assertion.id === "violation-capture-probe");
  assert.ok(probe, "the capture probe assertion must be present");
  assert.equal(probe.status, "fail", "a broken capture must not pass on an empty player-violations list");
});
