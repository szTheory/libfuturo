// SPDX-License-Identifier: Apache-2.0
// Pure receipt helpers. Every assertion records the observed value, not only a
// pass/fail bit, so a failure can be diagnosed from the receipt alone.
import path from "node:path";

export function makeAssertion(id, expected, observed) {
  const status = JSON.stringify(expected) === JSON.stringify(observed) ? "pass" : "fail";
  return { id, status, expected, observed };
}

export function summarize(assertions) {
  let pass = 0;
  let fail = 0;
  for (const assertion of assertions) {
    if (assertion.status === "pass") pass += 1;
    else fail += 1;
  }
  return { pass, fail };
}

export function validateReceipt(receipt) {
  const errors = [];
  if (receipt?.schemaVersion !== 1) errors.push("schemaVersion must be 1");
  if (!Array.isArray(receipt?.assertions)) {
    errors.push("assertions must be an array");
    return { ok: false, errors };
  }
  for (const assertion of receipt.assertions) {
    if (!assertion || typeof assertion.id !== "string" || assertion.id.length === 0) {
      errors.push("every assertion needs a non-empty id");
      continue;
    }
    if (assertion.status !== "pass" && assertion.status !== "fail") {
      errors.push(`assertion ${assertion.id} status must be pass or fail`);
    }
    if (!Object.prototype.hasOwnProperty.call(assertion, "expected")) {
      errors.push(`assertion ${assertion.id} is missing expected`);
    }
    if (!Object.prototype.hasOwnProperty.call(assertion, "observed")) {
      errors.push(`assertion ${assertion.id} is missing observed`);
    }
  }
  const counts = summarize(receipt.assertions);
  if (receipt.summary?.pass !== counts.pass) errors.push("summary.pass does not match assertions");
  if (receipt.summary?.fail !== counts.fail) errors.push("summary.fail does not match assertions");
  return { ok: errors.length === 0, errors };
}

export const FUSE_WIRE_EXPECTED = Object.freeze({ "0": 48, "3": 49, "5": 49, "7": 48 });

// @electron/fuses FuseState wire bytes: 48 disable, 49 enable, 114 removed.
export function decodeFuseState(value) {
  if (value === 48) return "disabled";
  if (value === 49) return "enabled";
  if (value === 114) return "removed";
  return "unknown";
}

export function evaluateReceipt({ electron, origin, userData, sessionData, fuseWire, expectedBase }) {
  const expectedUserData = path.join(expectedBase, "LibFuturo Desktop");
  const expectedSessionData = path.join(expectedUserData, "session");
  const observedWire = {
    "0": fuseWire?.["0"],
    "3": fuseWire?.["3"],
    "5": fuseWire?.["5"],
    "7": fuseWire?.["7"],
  };
  const assertions = [
    makeAssertion("origin", "app://libfuturo", origin),
    makeAssertion("user-data", expectedUserData, userData),
    makeAssertion("session-data", expectedSessionData, sessionData),
    makeAssertion("fuse-wire", FUSE_WIRE_EXPECTED, observedWire),
  ];
  return {
    schemaVersion: 1,
    electron,
    origin,
    userData,
    sessionData,
    fuseWire,
    assertions,
    summary: summarize(assertions),
  };
}
