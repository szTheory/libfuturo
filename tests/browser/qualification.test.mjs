import assert from "node:assert/strict";
import { mkdtempSync, writeFileSync } from "node:fs";
import { test } from "node:test";
import os from "node:os";
import path from "node:path";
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

const browserEnv = {
  LIBFUTURO_SOURCE_SNAPSHOT: "worktree-snapshot",
  LIBFUTURO_BROWSER_VERSION: "157.0.8103.50",
  LIBFUTURO_BROWSER_ARCHIVE_SHA256: "2".repeat(64),
  LIBFUTURO_CFT_REVISION: "1717349",
  LIBFUTURO_SDK_PLATFORM: "linux/amd64",
};

function scenarioEvidence(scenario) {
  if (scenario === "identity") {
    return {
      positive: { result: "pass", instance_created: true, instance_destroyed: true, load_called: false },
      mismatch: { result: "pass", status: 1, load_called: false, content_accessed: false },
    };
  }
  if (scenario === "host-tracer") {
    return { tracer: { result: "pass", raw_index_oracle: "pass", canvas_oracle: "pass",
      changed_pixel_control: "rejected", start_trusted: true, user_activation: true,
      audio_graph_rms: 0.25, progress: 2, frame_progress: 2, input_buttons: 0 } };
  }
  if (scenario === "host-content") {
    return { content: { result: "pass", valid_retry: true, valid_retry_frame_oracle: true,
      valid_retry_frame_progress: 2, valid_retry_input_buttons: 0,
      privacy_clean: true, start_trusted: true, user_activation: true } };
  }
  if (scenario === "host-input") {
    return { input: { result: "pass", all_five_bits: true, combined_input: true,
      repeat_ignored: true, keyup_release: true, focus_loss_clear: true, hidden_clear: true } };
  }
  if (scenario === "host-input-audio") {
    return { audio: { result: "pass", trusted_start: true, user_activation: true,
      oracle_pcm_validation: true, changed_sample_control_rejected: true, queue_bounded: true,
      suspension_paused: true, no_auto_resume: true } };
  }
  if (scenario === "host-lifecycle") {
    return { lifecycle: { result: "pass", stop_destroys_once: true, stale_callback_no_calls: true,
      pagehide_paused: true, pagehide_input_cleared: true, pagehide_audio_discarded: true } };
  }
  return { ui: { result: "pass", runtime_error_state: true, stopped_state: true,
    keyboard_focus: true, semantic_contract: true } };
}

function browserReportFor(scenario, consumer) {
  return {
    schema_version: 1,
    status: "browser-pass",
    sdk: { image: consumer.sdk.image, requested_platform: consumer.sdk.requested_platform },
    browser: {
      version_expected: browserEnv.LIBFUTURO_BROWSER_VERSION,
      binary_version: `Chrome for Testing Headless Shell ${browserEnv.LIBFUTURO_BROWSER_VERSION}`,
      archive_sha256: browserEnv.LIBFUTURO_BROWSER_ARCHIVE_SHA256,
      archive_sha256_expected: browserEnv.LIBFUTURO_BROWSER_ARCHIVE_SHA256,
      release_revision: browserEnv.LIBFUTURO_CFT_REVISION,
      requested_platform: browserEnv.LIBFUTURO_SDK_PLATFORM,
    },
    input: {
      source_snapshot_kind: browserEnv.LIBFUTURO_SOURCE_SNAPSHOT,
      source_commit: consumer.source_commit,
      package_build_id: consumer.package.libfuturo_build_id,
      package_archive_sha256: consumer.package.archive_sha256,
      core_archive_sha256: consumer.package.core_archive_sha256,
      profile: consumer.package.profile,
      configuration: consumer.package.configuration,
      api_revision: consumer.package.api_revision,
      behavior_revision: consumer.package.behavior_revision,
      fixture_metadata: consumer.fixture_metadata,
      javascript_sha256: consumer.consumer.javascript_sha256,
      wasm_sha256: consumer.consumer.wasm_sha256,
    },
    scenarios: scenarioEvidence(scenario),
  };
}

test("uses the exact seven-scenario browser qualification inventory", () => {
  assert.deepEqual(SCENARIO_INVENTORY, expectedScenarios);
});

test("runs every scenario once, serially, against one consumer identity", async () => {
  const calls = [];
  const consumer = consumerReport();
  const runId = "run-control-01";
  const root = mkdtempSync(path.join(os.tmpdir(), "browser-qualification-test-"));
  const reportPath = path.join(root, "browser-qualification.json");
  const evidenceDirectory = path.join(root, "qualification");
  const report = await runQualification({
    reportPath,
    evidenceDirectory,
    consumerReport: consumer,
    runId,
    env: browserEnv,
    spawnScenario: async spec => {
      calls.push(spec.scenario);
      writeFileSync(spec.stdoutPath, "", { mode: 0o600 });
      writeFileSync(spec.stderrPath, "", { mode: 0o600 });
      writeFileSync(spec.browserProcessLogPath, "", { mode: 0o600 });
      return {
        exitCode: 0,
        signal: null,
        timedOut: false,
        cancelled: false,
        browserReport: browserReportFor(spec.scenario, consumer),
      };
    },
  });

  assert.equal(report.status, "qualification-pass");
  assert.deepEqual(calls, expectedScenarios);
  assert.deepEqual(report.results.map(result => result.scenario), expectedScenarios);
  assert.ok(report.results.every(result => result.attempt === 1));
  assert.ok(report.results.every(result => result.run_id === runId));
  assert.ok(report.results.every(result => result.status === "pass"));
});
