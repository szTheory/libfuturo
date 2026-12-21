// SPDX-License-Identifier: Apache-2.0
import test from "node:test";
import assert from "node:assert/strict";
import { makeAssertion, summarize, validateReceipt } from "./gate/assertions.mjs";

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
