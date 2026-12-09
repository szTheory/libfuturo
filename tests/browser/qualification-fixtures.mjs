import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { parseGeneratedLinkCommand, runQualification } from "./qualification.mjs";

function consumerTimings() {
  const ns = seconds => seconds * 1e9;
  const interval = (start, end) => ({ start: ns(start), end: ns(end), unit: "nanoseconds" });
  return {
    schema_version: 1,
    finalized: false,
    clock_domains: {
      outer: "host CLOCK_MONOTONIC via Perl Time::HiRes",
      container: "SDK container CLOCK_MONOTONIC via Perl Time::HiRes",
      scenarios: "Node qualification-process performance.now()",
    },
    stage_clock_domains: {
      outer_setup_image_acquisition: "outer", docker_run: "outer",
      package_configure: "container", package_build: "container",
      package_install_relocation: "container", consumer_configure: "container",
      consumer_build: "container", browser_setup: "container",
      scenario_execution: "scenarios", scenarios: "scenarios", total: "outer",
    },
    durations_seconds: {
      outer_setup_image_acquisition: 2, package_configure: 1, package_build: 2,
      package_install_relocation: 3, consumer_configure: 1, consumer_build: 2,
      browser_setup: 1, scenario_execution: null, scenarios: {}, docker_run: null, total: null,
    },
    intervals: {
      outer_setup_image_acquisition: interval(0, 2), docker_run: null, total: null,
      package_configure: interval(3, 4), package_build: interval(4, 6),
      package_install_relocation: interval(6, 9), consumer_configure: interval(9, 10),
      consumer_build: interval(10, 12), browser_setup: interval(12, 13), scenarios: {},
    },
    cache_observations: {
      sdk_image: "verified-hit", browser_archive: "verified-hit", apt_packages: "not-claimed-unverified",
    },
    queue: {
      status: "not-available-locally", seconds: null,
      source: "hosted GitHub Actions run/job records only (Plan 03-05)",
    },
    nesting: {
      total_includes: ["outer_setup_image_acquisition", "docker_run"],
      docker_run_contains: ["package_configure", "package_build", "package_install_relocation",
        "consumer_configure", "consumer_build", "browser_setup", "scenario_execution"],
      scenario_execution: "sum-of-serial-scenario-intervals",
      warning: "container and scenario stage durations are nested inside docker_run; do not add them to total",
    },
  };
}

export const browserEnv = Object.freeze({
  LIBFUTURO_SOURCE_SNAPSHOT: "worktree-snapshot",
  LIBFUTURO_BROWSER_VERSION: "157.0.8103.50",
  LIBFUTURO_BROWSER_ARCHIVE_SHA256: "2".repeat(64),
  LIBFUTURO_CFT_REVISION: "1717349",
  LIBFUTURO_SDK_PLATFORM: "linux/amd64",
});

export function consumerReport({
  sourceCommit = "a".repeat(40),
  sourceTree = "9".repeat(40),
  sourceSnapshotKind = "worktree-snapshot",
  outerRunner = null,
} = {}) {
  const linkCommand = parseGeneratedLinkCommand(
    "emcc -O3 -sENVIRONMENT=web -sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString -sEXIT_RUNTIME=0 CMakeFiles/libfuturo_web_consumer.dir/consumer.c.o -o artifacts/consumer.js /work/relocated/lib/libfuturo-web.a /work/relocated/lib/libmuhtari.a\n",
    { buildDirectory: "/work/consumer-build", relocatedPrefix: "/work/relocated" },
  );
  return {
    schema_version: 2,
    status: "consumer-build-pass",
    source_commit: sourceCommit,
    source_tree: sourceTree,
    source_snapshot_kind: sourceSnapshotKind,
    outer_runner: outerRunner ?? {
      kind: "local", os: "darwin", architecture: "arm64",
      runner_name: { applicability: "not-applicable", value: null },
      image_version: { applicability: "not-applicable", value: null },
      github_actions: {
        applicability: "not-applicable", sha: null, ref: null, workflow_ref: null,
        run_id: null, run_attempt: null,
        workflow: null, job: null, event_name: null,
      },
    },
    docker_daemon: { platform: "linux/aarch64" },
    container: {
      os_name: "Ubuntu 24.04.3 LTS", architecture: "x86_64",
      node_version: "v22.15.0", node_platform: "linux", node_architecture: "x64",
      node_versions: { modules: "127", v8: "12.4.254.21-node.22", uv: "1.50.0" },
    },
    package: {
      target: "libfuturo::web",
      core: "muhtari",
      core_version: "0.12.0",
      core_source_revision: "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
      api_revision: 8,
      abi_revision: 1,
      behavior_revision: 6,
      profile: "muhtari-ntsc-v2",
      configuration: "muhtari-ntsc-battery-diagnostic",
      profile_configurations: [
        { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" },
        { profile: "muhtari-pal-v1", configuration: "muhtari-pal-joystick-default" },
      ],
      libfuturo_build_id: "web-build-test",
      archive_sha256: "b".repeat(64),
      core_archive_sha256: "c".repeat(64),
    },
    fixture_metadata: {
      id: "generated-muhtari-a78-api8-v1",
      bytes: 16512,
      sha256: "d".repeat(64),
      loaded_by_consumer_build: false,
    },
    save_fixture_metadata: {
      id: "muhtari-battery-diagnostic-a78-v1",
      source_path: "tests/diag/battery.a78",
      manifest_path: "tests/roms/manifest.txt",
      bytes: 16512,
      sha256: "10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4",
      fixture_source_commit: "4642ded6d026f456acf798a43efb081b76987018",
      core_source_revision: "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a",
      license: "MIT",
      loaded_by_consumer_build: false,
    },
    sdk: {
      image: "emscripten/emsdk:7.0.0@sha256:" + "e".repeat(64),
      requested_platform: "linux/amd64",
      resolved_platform: "linux/amd64",
      container_architecture: "x86_64",
      compiler: "emcc (Emscripten gcc/clang-like replacement) 4.0.0",
    },
    consumer: {
      javascript_sha256: "f".repeat(64),
      host_controller_sha256: "8".repeat(64),
      wasm_sha256: "1".repeat(64),
      battery_saves_sha256: "7".repeat(64),
      link_command: linkCommand,
    },
    browser: {
      runtime_packages_classification: "installed-unpinned",
      runtime_packages: ["libc6=2.39-0ubuntu8", "libglib2.0-0t64=2.80.0-6ubuntu3.1"],
    },
    timings: consumerTimings(),
  };
}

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
      audio_graph_rms: 0.25, progress: 2, frame_progress: 2, input_buttons: 0,
      selected_profiles: [
        { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" },
        { profile: "muhtari-pal-v1", configuration: "muhtari-pal-joystick-default" },
        { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" },
      ],
      c_profile_configurations: [
        { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" },
        { profile: "muhtari-pal-v1", configuration: "muhtari-pal-joystick-default" },
      ],
      crossed_pairs_refused_before_load: true,
      pal: {
        profile: "muhtari-pal-v1", configuration: "muhtari-pal-joystick-default",
        video_width: 320, video_height: 292, raw_pixel_count: 93440,
        last_row_checked: true, last_pixel_checked: true,
        raw_index_oracle: "pass", canvas_oracle: "pass", palette_differs_from_ntsc: true,
        frame_rate_numerator: 3546894, frame_rate_denominator: 71051,
        scheduler_60hz_advances: 50, scheduler_no_catch_up: true,
        audio_rate: 48000, audio_sample_counts: [960, 962, 961, 962, 961, 962],
        max_audio_samples: 962, audio_queue_peak_frames: 4, pcm_oracle: "pass",
        audio_queue_peak_samples: 3848,
        input_mask: 0x0000f1f1, offered_input_mask: 0x10, unsupported_input_ignored: true,
        host_media_copy_calls: 0, media_identity_operations: 0,
        c_media_copy_api_calls: 0, c_media_import_api_calls: 0, indexeddb_open_calls: 0,
        indexeddb_transaction_calls: 0, indexeddb_object_store_calls: 0,
        save_unavailable_notice: true, save_controls_disabled: true,
        selector_disabled_running: true, selector_enabled_stopped: true,
        stale_callback_no_calls: true, fresh_content_after_switch: true,
        relocated_palette_notice_valid: true,
      },
      returned_ntsc: {
        profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic",
        video_width: 320, video_height: 242, fresh_content_loaded: true,
        raw_index_oracle: "pass", canvas_oracle: "pass",
      },
    } };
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
      oracle_pcm_validation: true, oracle_frames_verified: 15, oracle_frames_expected: 15,
      changed_sample_control_rejected: true, queue_bounded: true,
      suspension_paused: true, no_auto_resume: true } };
  }
  if (scenario === "host-lifecycle") {
    return { lifecycle: { result: "pass", stop_destroys_once: true, stop_diagnostics_cleared: true,
      stale_callback_no_calls: true,
      pagehide_paused: true, pagehide_input_cleared: true, pagehide_audio_discarded: true,
      audio_retirement: { queued_before_hide: true, queue_frames_before_hide: 1,
        queue_samples_before_hide: 800, sources_stopped_before_hide: 4,
        sources_stopped_after_hide: 5, source_retired_on_hide: true },
      media_copy: { calls: 16, advances: 16, failures: 0, bytes: 557056,
        duration_total_ms: 0.48, duration_max_ms: 0.06, extent_bytes: 34816,
        identity_valid: true } } };
  }
  if (scenario === "host-saves") {
    return { saves: { result: "pass", save_status: "saved", transaction_complete: true,
      exact_fresh_readback: true, saved_media_oracle: true, saved_media_matches_live: true,
      save_revision_count: 3, saved_extent_bytes: 34816, same_page_target: true,
      same_origin: true, new_javascript_realm: true, fixture_reselected: true,
      restore_status: "restored", restore_before_advance: true, restore_media_oracle: true,
      restore_progress: 0, advanced_progress: 2, positive_advance: true,
      continuation_media_oracle: true, continuation_transaction_complete: true,
      continuation_exact_fresh_readback: true, continuation_revision_count: 4,
      abort_after_put_success: true, abort_transaction_no_complete: true,
      abort_prior_row_preserved: true, abort_ack_preserved: true,
      stale_writer_conflict: true, stale_writer_preserved_r2: true,
      stale_writer_ack_unchanged: true, legacy_identity_valid: true,
      legacy_build_mismatch_refused: true, legacy_row_preserved_on_refusal: true,
      no_save_start_trusted: true, no_save_positive_advance: true, no_save_no_import: true,
      no_save_no_replace: true, no_save_row_preserved: true, no_save_ack_cleared: true,
      post_delete_current_save: true, post_delete_current_restore_before_advance: true,
      refusal_no_import: true, refusal_no_advance: true,
      refusal_no_replace: true, refusal_ack_cleared: true, refusal_delete_enabled: true,
      delete_confirmed: true, delete_selected_only: true,
      privacy_scan_complete: true, privacy_clean: true } };
  }
  return { ui: { result: "pass", runtime_error_state: true, stopped_state: true,
    keyboard_focus: true, semantic_contract: true, surface_contract: true } };
}

export function browserReportFor(scenario, consumer, env = browserEnv) {
  const scenarios = scenarioEvidence(scenario);
  scenarios.selected_profiles = scenario === "host-tracer"
    ? structuredClone(scenarios.tracer.selected_profiles)
    : [{ profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" }];
  return {
    schema_version: 2,
    status: "browser-pass",
    sdk: {
      image: consumer.sdk.image,
      requested_platform: consumer.sdk.requested_platform,
      resolved_platform: consumer.sdk.resolved_platform,
      container_architecture: consumer.sdk.container_architecture,
      compiler: consumer.sdk.compiler,
    },
    source_tree: consumer.source_tree,
    outer_runner: consumer.outer_runner,
    docker_daemon: consumer.docker_daemon,
    container: consumer.container,
    identity_assurance: "lineage-and-mismatch-detection; not authentication or attestation",
    browser: {
      version_expected: env.LIBFUTURO_BROWSER_VERSION,
      binary_version: `Chrome for Testing Headless Shell ${env.LIBFUTURO_BROWSER_VERSION}`,
      archive_sha256: env.LIBFUTURO_BROWSER_ARCHIVE_SHA256,
      archive_sha256_expected: env.LIBFUTURO_BROWSER_ARCHIVE_SHA256,
      release_revision: env.LIBFUTURO_CFT_REVISION,
      requested_platform: env.LIBFUTURO_SDK_PLATFORM,
      container_architecture: consumer.sdk.container_architecture,
      runtime_packages_classification: consumer.browser.runtime_packages_classification,
      runtime_packages: consumer.browser.runtime_packages,
    },
    input: {
      source_snapshot_kind: env.LIBFUTURO_SOURCE_SNAPSHOT,
      source_commit: consumer.source_commit,
      source_tree: consumer.source_tree,
      target: consumer.package.target,
      core: consumer.package.core,
      core_version: consumer.package.core_version,
      core_source_revision: consumer.package.core_source_revision,
      package_build_id: consumer.package.libfuturo_build_id,
      package_archive_sha256: consumer.package.archive_sha256,
      core_archive_sha256: consumer.package.core_archive_sha256,
      profile: consumer.package.profile,
      configuration: consumer.package.configuration,
      profile_configurations: consumer.package.profile_configurations,
      api_revision: consumer.package.api_revision,
      abi_revision: consumer.package.abi_revision,
      behavior_revision: consumer.package.behavior_revision,
      fixture_metadata: consumer.fixture_metadata,
      save_fixture_metadata: consumer.save_fixture_metadata,
      javascript_sha256: consumer.consumer.javascript_sha256,
      host_controller_sha256: consumer.consumer.host_controller_sha256,
      wasm_sha256: consumer.consumer.wasm_sha256,
      battery_saves_sha256: consumer.consumer.battery_saves_sha256,
      link_command: consumer.consumer.link_command,
    },
    served_artifact_hashes: {
      "/battery-saves.js": consumer.consumer.battery_saves_sha256,
      "/consumer-host.js": consumer.consumer.host_controller_sha256,
      "/consumer.js": consumer.consumer.javascript_sha256,
      "/consumer.wasm": consumer.consumer.wasm_sha256,
    },
    scenarios,
  };
}

export function makeLogFiles(spec) {
  writeFileSync(spec.stdoutPath, "", { mode: 0o600 });
  writeFileSync(spec.stderrPath, "", { mode: 0o600 });
  writeFileSync(spec.browserProcessLogPath, "", { mode: 0o600 });
}

export async function createPassingRun({
  sourceCommit = "a".repeat(40),
  sourceTree = "9".repeat(40),
  sourceSnapshotKind = "worktree-snapshot",
  outerRunner = null,
  runId = "run-valid-control-01",
} = {}) {
  const root = mkdtempSync(path.join(os.tmpdir(), "browser-qualification-valid-"));
  try {
    const env = { ...browserEnv, LIBFUTURO_SOURCE_SNAPSHOT: sourceSnapshotKind };
    const consumer = consumerReport({ sourceCommit, sourceTree, sourceSnapshotKind, outerRunner });
    const consumerReportPath = path.join(root, "consumer-report.json");
    writeFileSync(consumerReportPath, JSON.stringify(consumer));
    const reportPath = path.join(root, "browser-qualification.json");
    const evidenceDirectory = path.join(root, "qualification");
    const provisional = await runQualification({
      reportPath,
      evidenceDirectory,
      consumerReport: consumer,
      consumerReportPath,
      runId,
      env,
      spawnScenario: async spec => {
        makeLogFiles(spec);
        return {
          exitCode: 0,
          signal: null,
          timedOut: false,
          cancelled: false,
          browserReport: browserReportFor(spec.scenario, consumer, env),
        };
      },
    });
    if (provisional.status !== "qualification-finalizing") {
      throw new Error(`synthetic qualification failed: ${provisional.failure?.message ?? provisional.status}`);
    }
    const cli = fileURLToPath(new URL("./qualification.mjs", import.meta.url));
    const finalized = spawnSync(process.execPath,
      [cli, "--finalize-timings", reportPath, consumerReportPath, "0", String(2e9), String(20e9)],
      { encoding: "utf8" });
    if (finalized.status !== 0) throw new Error(finalized.stderr || "synthetic qualification finalization failed");
    const report = JSON.parse(readFileSync(reportPath, "utf8"));
    if (report.status !== "qualification-pass") throw new Error("synthetic qualification did not pass");
    return {
      root,
      reportPath,
      evidenceDirectory,
      consumerReport: consumer,
      report,
      finalizeOutput: finalized.stdout,
      cleanup: () => rmSync(root, { recursive: true, force: true }),
    };
  } catch (error) {
    rmSync(root, { recursive: true, force: true });
    throw error;
  }
}
