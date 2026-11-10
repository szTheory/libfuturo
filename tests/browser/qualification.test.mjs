import assert from "node:assert/strict";
import { test } from "node:test";
import { SCENARIO_INVENTORY, runQualification } from "./qualification.mjs";

const expectedScenarios = [
  "identity",
  "host-tracer",
  "host-content",
  "host-input",
  "host-input-audio",
  "host-lifecycle",
  "host-ui",
];

function consumerReport() {
  return {
    schema_version: 1,
    status: "consumer-build-pass",
    source_commit: "a".repeat(40),
    package: {
      target: "libfuturo::web",
      core: "muhtari",
      core_version: "0.11.1",
      core_source_revision: "d58f125297c4d63a7a8108112a5eafff6f53a76a",
      api_revision: 8,
      abi_revision: 1,
      behavior_revision: 6,
      profile: "muhtari-ntsc-v2",
      configuration: "muhtari-ntsc-battery-diagnostic",
      libfuturo_build_id: "web-build-test",
      archive_sha256: "b".repeat(64),
      core_archive_sha256: "c".repeat(64),
    },
    fixture_metadata: {
      id: "generated-muhtari-a78-api8-v1",
      bytes: 16512,
      sha256: "d".repeat(64),
      loaded_or_read: false,
    },
    sdk: {
      image: "emscripten/emsdk:7.0.0@sha256:" + "e".repeat(64),
      requested_platform: "linux/amd64",
      container_architecture: "x86_64",
      compiler: "emcc (Emscripten gcc/clang-like replacement) 4.0.0",
    },
    consumer: {
      javascript_sha256: "f".repeat(64),
      wasm_sha256: "1".repeat(64),
    },
  };
}

test("uses the exact seven-scenario browser qualification inventory", () => {
  assert.deepEqual(SCENARIO_INVENTORY, expectedScenarios);
});

test("runs every scenario once, serially, against one consumer identity", async () => {
  const calls = [];
  const consumer = consumerReport();
  const runId = "run-control-01";
  const report = await runQualification({
    reportPath: "/tmp/browser-qualification.json",
    evidenceDirectory: "/tmp/browser-qualification-control",
    consumerReport: consumer,
    runId,
    spawnScenario: async spec => {
      calls.push(spec.scenario);
      return {
        exitCode: 0,
        signal: null,
        timedOut: false,
        cancelled: false,
        browserReport: {
          schema_version: 1,
          status: "browser-pass",
          input: {
            source_commit: consumer.source_commit,
            javascript_sha256: consumer.consumer.javascript_sha256,
            wasm_sha256: consumer.consumer.wasm_sha256,
          },
          scenarios: { [spec.scenario]: { result: "pass" } },
        },
      };
    },
  });

  assert.deepEqual(calls, expectedScenarios);
  assert.deepEqual(report.results.map(result => result.scenario), expectedScenarios);
  assert.ok(report.results.every(result => result.attempt === 1));
  assert.ok(report.results.every(result => result.run_id === runId));
  assert.ok(report.results.every(result => result.status === "pass"));
});
