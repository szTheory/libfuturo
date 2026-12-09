import test from "node:test";
import assert from "node:assert/strict";
import {
  ProbeFailure,
  REQUIRED_CAPABILITIES,
  createCapabilityReport,
  performTrustedPointerThenKeyboard,
} from "./firefox-feasibility.mjs";

const sha = "a".repeat(64);
const commit = "b".repeat(40);
const identity = {
  firefox_version: "160.0",
  firefox_build_id: "20261110000000",
  firefox_archive_sha256: sha,
  geckodriver_version: "0.37.1",
  geckodriver_archive_sha256: sha,
  geckodriver_verified_release_commit: commit,
  node_version: "v24.19.0",
  node_platform: "linux",
  node_architecture: "x64",
  sdk_image: "emscripten/emsdk:7.0.0@sha256:" + sha,
  sdk_platform: "linux/amd64",
  source_revision: commit,
  source_tree: commit,
  consumer_js_sha256: sha,
  consumer_host_sha256: sha,
  consumer_wasm_sha256: sha,
  fixture_bytes: 16512,
  fixture_sha256: sha,
};

const allChecks = () => Object.fromEntries(REQUIRED_CAPABILITIES.map(name => [name, true]));

test("required capability inventory is unique and includes product-boundary checks", () => {
  assert.equal(new Set(REQUIRED_CAPABILITIES).size, REQUIRED_CAPABILITIES.length);
  assert.ok(REQUIRED_CAPABILITIES.includes("trusted-pointer-and-keyboard-actions"));
  assert.ok(REQUIRED_CAPABILITIES.includes("real-hidden-visible-consumer-lifecycle"));
  assert.ok(REQUIRED_CAPABILITIES.includes("network-request-response-failure-and-received-bytes"));
});

test("a passing report requires every capability and records one attempt", () => {
  const report = createCapabilityReport({
    status: "pass",
    checks: allChecks(),
    identity,
    runtimePackages: ["libc6:amd64=2.39-0ubuntu8.5"],
    eventCounts: { "network.responseCompleted": 1 },
  });
  assert.equal(report.attempt, 1);
  assert.equal(report.retries, 0);
  assert.equal(report.first_failure, null);
  assert.ok(Object.values(report.checks).every(Boolean));
});

test("unsupported capability is recorded as the first failure without retries", () => {
  const checks = allChecks();
  checks["real-hidden-visible-consumer-lifecycle"] = false;
  const report = createCapabilityReport({
    status: "unsupported",
    checks,
    firstFailure: { capability: "real-hidden-visible-consumer-lifecycle", code: "visibility-not-observed" },
    identity,
    runtimePackages: [],
    eventCounts: {},
  });
  assert.deepEqual(report.first_failure, {
    capability: "real-hidden-visible-consumer-lifecycle",
    code: "visibility-not-observed",
  });
  assert.equal(report.retries, 0);
  assert.equal(report.checks["real-hidden-visible-consumer-lifecycle"], false);
});

test("reports cannot claim pass with missing capability or unsupported without a failure", () => {
  const checks = allChecks();
  checks["trusted-file-selection"] = false;
  assert.throws(() => createCapabilityReport({
    status: "pass", checks, identity, runtimePackages: [], eventCounts: {},
  }), /must pass every required capability/);
  assert.throws(() => createCapabilityReport({
    status: "unsupported", checks, identity, runtimePackages: [], eventCounts: {},
  }), /must name its first failed capability/);
});

test("report excludes raw paths, messages, fixture bytes, and malformed metadata", () => {
  const report = createCapabilityReport({
    status: "unsupported",
    checks: {},
    firstFailure: { capability: "real-hidden-visible-consumer-lifecycle", code: "/private/tmp/local-profile" },
    identity: { ...identity, local_path: "/private/tmp/local-profile", raw_content: "private-game-data" },
    runtimePackages: ["libc6:amd64=2.39-0ubuntu8.5", "/private/tmp/profile"],
    eventCounts: { "network.responseCompleted": 1, "https://local/path": 1 },
  });
  const serialized = JSON.stringify(report);
  assert.equal(report.first_failure.code, "command-failed");
  assert.equal("local_path" in report.identity, false);
  assert.equal("raw_content" in report.identity, false);
  assert.deepEqual(report.runtime_packages, ["libc6:amd64=2.39-0ubuntu8.5"]);
  assert.equal("https://local/path" in report.event_counts, false);
  assert.doesNotMatch(serialized, /private\/tmp|private-game-data/);
});

test("probe failures carry a stable capability and code without exposing raw diagnostics", () => {
  const failure = new ProbeFailure("trusted-file-selection", "unsupported operation");
  assert.equal(failure.capability, "trusted-file-selection");
  assert.equal(failure.code, "unsupported operation");
});

test("trusted pointer click completes before keyboard input so the target receives the key events", async () => {
  const calls = [];
  await performTrustedPointerThenKeyboard(async (method, params) => {
    calls.push({ method, params });
  }, "context-1");
  assert.deepEqual(calls.map(call => call.method), [
    "input.performActions", "input.performActions", "input.releaseActions",
  ]);
  assert.equal(calls[0].params.actions[0].type, "pointer");
  assert.equal(calls[1].params.actions[0].type, "key");
  assert.equal(calls[0].params.context, "context-1");
  assert.equal(calls[1].params.context, "context-1");
});
