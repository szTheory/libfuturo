import { randomBytes } from "node:crypto";
import { spawn } from "node:child_process";
import {
  closeSync,
  createWriteStream,
  existsSync,
  lstatSync,
  mkdirSync,
  openSync,
  readFileSync,
  realpathSync,
  renameSync,
  writeFileSync,
} from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

export const SCENARIO_INVENTORY = Object.freeze([
  "identity",
  "host-tracer",
  "host-content",
  "host-input",
  "host-input-audio",
  "host-lifecycle",
  "host-ui",
]);

const CHILD_TIMEOUT_MS = 180_000;
const CHILD_KILL_GRACE_MS = 5_000;
const CHILD_CLEANUP_LIMIT_MS = 12_000;
const REPORT_SCHEMA_VERSION = 1;
const SCENARIO_EVIDENCE_KEY = Object.freeze({
  identity: ["positive", "mismatch"],
  "host-tracer": ["tracer"],
  "host-content": ["content"],
  "host-input": ["input"],
  "host-input-audio": ["audio"],
  "host-lifecycle": ["lifecycle"],
  "host-ui": ["ui"],
});

function objectLike(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function nonEmptyString(value) {
  return typeof value === "string" && value.trim().length > 0;
}

function sha256(value) {
  return typeof value === "string" && /^[a-f0-9]{64}$/.test(value);
}

function isoTime(value) {
  return typeof value === "string" && Number.isFinite(Date.parse(value));
}

function clone(value) {
  return JSON.parse(JSON.stringify(value));
}

function identityFromConsumer(consumerReport, env) {
  const browserVersion = env.LIBFUTURO_BROWSER_VERSION;
  const browserArchiveSha = env.LIBFUTURO_BROWSER_ARCHIVE_SHA256;
  const browserRevision = env.LIBFUTURO_CFT_REVISION;
  const platform = env.LIBFUTURO_SDK_PLATFORM;
  return {
    source_commit: consumerReport.source_commit,
    source_snapshot_kind: env.LIBFUTURO_SOURCE_SNAPSHOT ?? "archived-head",
    package: clone(consumerReport.package),
    fixture_metadata: clone(consumerReport.fixture_metadata),
    sdk: clone(consumerReport.sdk),
    consumer: {
      javascript_sha256: consumerReport.consumer.javascript_sha256,
      wasm_sha256: consumerReport.consumer.wasm_sha256,
    },
    browser: {
      version: browserVersion,
      archive_sha256: browserArchiveSha,
      release_revision: browserRevision,
      requested_platform: platform,
    },
  };
}

function identityErrors(identity) {
  const errors = [];
  if (!objectLike(identity)) return ["identity must be a JSON object"];
  if (typeof identity.source_commit !== "string" || !/^[a-f0-9]{40}$/.test(identity.source_commit)) {
    errors.push("identity.source_commit must be a 40-character commit SHA");
  }
  if (!new Set(["archived-head", "worktree-snapshot"]).has(identity.source_snapshot_kind)) {
    errors.push("identity.source_snapshot_kind must identify archived-head or worktree-snapshot");
  }

  const pkg = identity.package;
  if (!objectLike(pkg)) {
    errors.push("identity.package must be a JSON object");
  } else {
    for (const key of ["target", "core", "core_version", "core_source_revision", "profile",
      "configuration", "libfuturo_build_id"]) {
      if (!nonEmptyString(pkg[key])) errors.push(`identity.package.${key} must be a non-empty string`);
    }
    for (const key of ["api_revision", "abi_revision", "behavior_revision"]) {
      if (!Number.isSafeInteger(pkg[key]) || pkg[key] < 1) {
        errors.push(`identity.package.${key} must be a positive integer`);
      }
    }
    for (const key of ["archive_sha256", "core_archive_sha256"]) {
      if (!sha256(pkg[key])) errors.push(`identity.package.${key} must be a SHA-256 digest`);
    }
  }

  const fixture = identity.fixture_metadata;
  if (!objectLike(fixture)) {
    errors.push("identity.fixture_metadata must be a JSON object");
  } else {
    if (!nonEmptyString(fixture.id)) errors.push("identity.fixture_metadata.id must be a non-empty string");
    if (!Number.isSafeInteger(fixture.bytes) || fixture.bytes < 1) {
      errors.push("identity.fixture_metadata.bytes must be a positive integer");
    }
    if (!sha256(fixture.sha256)) errors.push("identity.fixture_metadata.sha256 must be a SHA-256 digest");
    if (fixture.loaded_or_read !== false) errors.push("identity.fixture_metadata.loaded_or_read must be false");
  }

  const sdk = identity.sdk;
  if (!objectLike(sdk)) {
    errors.push("identity.sdk must be a JSON object");
  } else {
    if (!nonEmptyString(sdk.image) || !/@sha256:[a-f0-9]{64}$/.test(sdk.image)) {
      errors.push("identity.sdk.image must be digest-pinned");
    }
    if (sdk.requested_platform !== "linux/amd64") {
      errors.push("identity.sdk.requested_platform must be linux/amd64");
    }
    if (!nonEmptyString(sdk.container_architecture)) {
      errors.push("identity.sdk.container_architecture must be a non-empty string");
    }
    if (!nonEmptyString(sdk.compiler)) errors.push("identity.sdk.compiler must be a non-empty string");
  }

  const consumer = identity.consumer;
  if (!objectLike(consumer)) {
    errors.push("identity.consumer must be a JSON object");
  } else {
    if (!sha256(consumer.javascript_sha256)) {
      errors.push("identity.consumer.javascript_sha256 must be a SHA-256 digest");
    }
    if (!sha256(consumer.wasm_sha256)) {
      errors.push("identity.consumer.wasm_sha256 must be a SHA-256 digest");
    }
  }

  const browser = identity.browser;
  if (!objectLike(browser)) {
    errors.push("identity.browser must be a JSON object");
  } else {
    if (!nonEmptyString(browser.version)) errors.push("identity.browser.version must be a non-empty string");
    if (!sha256(browser.archive_sha256)) {
      errors.push("identity.browser.archive_sha256 must be a SHA-256 digest");
    }
    if (typeof browser.release_revision !== "string" || !/^\d+$/.test(browser.release_revision)) {
      errors.push("identity.browser.release_revision must be a numeric revision");
    }
    if (browser.requested_platform !== "linux/amd64") {
      errors.push("identity.browser.requested_platform must be linux/amd64");
    }
  }
  return errors;
}

function scenarioEvidenceErrors(scenario, browserReport) {
  const errors = [];
  const expectedKeys = SCENARIO_EVIDENCE_KEY[scenario];
  const evidence = browserReport.scenarios;
  if (!objectLike(evidence)) return ["browser report scenarios must be a JSON object"];
  for (const key of expectedKeys) {
    const value = evidence[key];
    if (!objectLike(value) || value.result !== "pass") {
      errors.push(`browser report positive CDP evidence is missing scenarios.${key}.result=pass`);
    }
  }

  if (scenario === "identity") {
    const positive = evidence.positive;
    const mismatch = evidence.mismatch;
    if (positive?.instance_created !== true || positive?.instance_destroyed !== true ||
        positive?.load_called !== false) {
      errors.push("identity positive CDP evidence lacks create/destroy/no-load assertions");
    }
    if (!Number.isSafeInteger(mismatch?.status) || mismatch.status === 0 ||
        mismatch?.load_called !== false || mismatch?.content_accessed !== false) {
      errors.push("identity mismatch CDP evidence lacks refusal-before-content assertions");
    }
  } else if (scenario === "host-tracer") {
    const tracer = evidence.tracer;
    if (tracer?.raw_index_oracle !== "pass" || tracer?.canvas_oracle !== "pass" ||
        tracer?.changed_pixel_control !== "rejected" || tracer?.start_trusted !== true ||
        tracer?.user_activation !== true || !Number.isFinite(tracer?.audio_graph_rms) ||
        tracer.audio_graph_rms <= 0 || tracer?.progress !== 2 ||
        tracer?.frame_progress !== 2 || tracer?.input_buttons !== 0) {
      errors.push("host-tracer CDP evidence lacks independent frame/audio, trusted-input, or progress checks");
    }
  } else if (scenario === "host-content") {
    const content = evidence.content;
    if (content?.valid_retry !== true || content?.valid_retry_frame_oracle !== true ||
        content?.valid_retry_frame_progress !== 2 || content?.valid_retry_input_buttons !== 0 ||
        content?.privacy_clean !== true || content?.start_trusted !== true ||
        content?.user_activation !== true) {
      errors.push("host-content CDP evidence lacks retry, frame, privacy, or trusted-input checks");
    }
  } else if (scenario === "host-input") {
    const input = evidence.input;
    if (input?.all_five_bits !== true || input?.combined_input !== true ||
        input?.repeat_ignored !== true || input?.keyup_release !== true ||
        input?.focus_loss_clear !== true || input?.hidden_clear !== true) {
      errors.push("host-input CDP evidence lacks trusted-key and input-release checks");
    }
  } else if (scenario === "host-input-audio") {
    const audio = evidence.audio;
    if (audio?.trusted_start !== true || audio?.user_activation !== true ||
        audio?.oracle_pcm_validation !== true || audio?.changed_sample_control_rejected !== true ||
        audio?.queue_bounded !== true || audio?.suspension_paused !== true ||
        audio?.no_auto_resume !== true) {
      errors.push("host-input-audio CDP evidence lacks trusted PCM and interruption checks");
    }
  } else if (scenario === "host-lifecycle") {
    const lifecycle = evidence.lifecycle;
    if (lifecycle?.stop_destroys_once !== true || lifecycle?.stale_callback_no_calls !== true ||
        lifecycle?.pagehide_paused !== true || lifecycle?.pagehide_input_cleared !== true ||
        lifecycle?.pagehide_audio_discarded !== true) {
      errors.push("host-lifecycle CDP evidence lacks exactly-once destroy or stale-callback checks");
    }
  } else if (scenario === "host-ui") {
    const ui = evidence.ui;
    if (ui?.runtime_error_state !== true || ui?.stopped_state !== true ||
        ui?.keyboard_focus !== true || ui?.semantic_contract !== true) {
      errors.push("host-ui CDP evidence lacks runtime-error, stop, keyboard, or semantic checks");
    }
  }
  return errors;
}

function safeReportReference(reference, scenario) {
  if (typeof reference !== "string" || reference.includes("\\") || path.posix.isAbsolute(reference)) {
    return false;
  }
  const parts = reference.split("/");
  return parts.length === 4 && parts[0] === "qualification" && parts[1] === "scenarios" &&
    parts[2] === scenario && parts[3] === "browser-report.json" &&
    !parts.some(part => part === "" || part === "." || part === "..");
}

function readScenarioReport(baseDirectory, reference) {
  const base = realpathSync(baseDirectory);
  const candidate = path.resolve(base, ...reference.split("/"));
  const relative = path.relative(base, candidate);
  if (relative.startsWith(`..${path.sep}`) || relative === ".." || path.isAbsolute(relative)) {
    throw new Error("browser report path escapes the evidence directory");
  }
  const realCandidate = realpathSync(candidate);
  const realRelative = path.relative(base, realCandidate);
  if (realRelative.startsWith(`..${path.sep}`) || realRelative === ".." || path.isAbsolute(realRelative)) {
    throw new Error("browser report resolves outside the evidence directory");
  }
  if (!lstatSync(realCandidate).isFile()) throw new Error("browser report is not a regular file");
  return JSON.parse(readFileSync(realCandidate, "utf8"));
}

function reportIdentityErrors(identity, browserReport) {
  const input = browserReport.input;
  const sdk = browserReport.sdk;
  const browser = browserReport.browser;
  if (!objectLike(input)) return ["browser report input identity is missing"];
  if (!objectLike(sdk)) return ["browser report SDK identity is missing"];
  if (!objectLike(browser)) return ["browser report browser identity is missing"];
  const expectedPackage = identity.package;
  const checks = [
    [input.source_snapshot_kind, identity.source_snapshot_kind, "source snapshot kind"],
    [input.source_commit, identity.source_commit, "source commit"],
    [input.target, expectedPackage.target, "package target"],
    [input.core, expectedPackage.core, "core name"],
    [input.core_version, expectedPackage.core_version, "core version"],
    [input.core_source_revision, expectedPackage.core_source_revision, "core source revision"],
    [input.package_build_id, expectedPackage.libfuturo_build_id, "package build ID"],
    [input.package_archive_sha256, expectedPackage.archive_sha256, "package archive digest"],
    [input.core_archive_sha256, expectedPackage.core_archive_sha256, "core archive digest"],
    [input.profile, expectedPackage.profile, "profile"],
    [input.configuration, expectedPackage.configuration, "configuration"],
    [input.api_revision, expectedPackage.api_revision, "API revision"],
    [input.abi_revision, expectedPackage.abi_revision, "ABI revision"],
    [input.behavior_revision, expectedPackage.behavior_revision, "behavior revision"],
    [input.fixture_metadata, identity.fixture_metadata, "fixture identity"],
    [input.javascript_sha256, identity.consumer.javascript_sha256, "consumer JavaScript digest"],
    [input.wasm_sha256, identity.consumer.wasm_sha256, "consumer Wasm digest"],
    [sdk.image, identity.sdk.image, "SDK image"],
    [sdk.requested_platform, identity.sdk.requested_platform, "SDK platform"],
    [browser.version_expected, identity.browser.version, "browser expected version"],
    [browser.archive_sha256, identity.browser.archive_sha256, "browser archive digest"],
    [browser.archive_sha256_expected, identity.browser.archive_sha256, "expected browser archive digest"],
    [browser.release_revision, identity.browser.release_revision, "browser release revision"],
    [browser.requested_platform, identity.browser.requested_platform, "browser platform"],
  ];
  const errors = [];
  for (const [actual, expected, label] of checks) {
    if (JSON.stringify(actual) !== JSON.stringify(expected)) errors.push(`browser report ${label} does not match suite identity`);
  }
  if (typeof browser.binary_version !== "string" ||
      !browser.binary_version.includes(identity.browser.version)) {
    errors.push("browser report binary version does not match suite identity");
  }
  return errors;
}

export function validateAggregate(aggregate, { baseDirectory = process.cwd() } = {}) {
  const errors = [];
  if (!objectLike(aggregate)) return { valid: false, errors: ["aggregate must be a JSON object"] };
  if (aggregate.schema_version !== REPORT_SCHEMA_VERSION) errors.push("schema_version is unsupported");
  if (aggregate.status !== "qualification-pass") errors.push("aggregate status is not qualification-pass");
  if (typeof aggregate.run_id !== "string" ||
      !/^[A-Za-z0-9][A-Za-z0-9._-]{5,127}$/.test(aggregate.run_id)) {
    errors.push("run_id is missing or malformed");
  }
  if (!isoTime(aggregate.started_at) || !isoTime(aggregate.completed_at) ||
      Date.parse(aggregate.completed_at) < Date.parse(aggregate.started_at)) {
    errors.push("aggregate start/completion timestamps are missing or inconsistent");
  }
  const aggregateIdentityErrors = identityErrors(aggregate.identity);
  errors.push(...aggregateIdentityErrors);
  if (!Array.isArray(aggregate.scenario_inventory) ||
      JSON.stringify(aggregate.scenario_inventory) !== JSON.stringify(SCENARIO_INVENTORY)) {
    errors.push("scenario_inventory does not exactly match the required ordered inventory");
  }
  if (!Array.isArray(aggregate.results)) {
    errors.push("results must be an array");
    return { valid: false, errors };
  }

  const seen = new Set();
  for (const result of aggregate.results) {
    if (!objectLike(result)) {
      errors.push("scenario result must be a JSON object");
      continue;
    }
    if (!nonEmptyString(result.scenario)) {
      errors.push("scenario result name is missing or has the wrong type");
      continue;
    }
    const scenario = result.scenario;
    if (!SCENARIO_INVENTORY.includes(scenario)) {
      errors.push(`unknown scenario result: ${scenario}`);
      continue;
    }
    if (seen.has(scenario)) {
      errors.push(`duplicate scenario result: ${scenario}`);
      continue;
    }
    seen.add(scenario);
  }
  for (const scenario of SCENARIO_INVENTORY) {
    if (!seen.has(scenario)) errors.push(`missing scenario result: ${scenario}`);
  }
  if (aggregate.results.length !== SCENARIO_INVENTORY.length) {
    errors.push("results must contain exactly seven scenario entries");
  }

  for (const result of aggregate.results) {
    if (!objectLike(result) || !SCENARIO_INVENTORY.includes(result.scenario)) continue;
    const scenario = result.scenario;
    if (result.status !== "pass") errors.push(`${scenario} result status is not pass`);
    if (result.run_id !== aggregate.run_id) errors.push(`${scenario} run_id does not match aggregate`);
    if (result.attempt !== 1) errors.push(`${scenario} attempt must equal one`);
    if (!Array.isArray(result.retry_history) || result.retry_history.length !== 0) {
      errors.push(`${scenario} retry_history must be an empty array`);
    }
    if (!objectLike(result.child)) {
      errors.push(`${scenario} child facts are missing`);
    } else {
      if (result.child.exit_code !== 0) errors.push(`${scenario} child exit_code must equal zero`);
      if (result.child.signal !== null) errors.push(`${scenario} child signal must be null`);
      if (result.child.timed_out !== false) errors.push(`${scenario} child timed_out must be false`);
      if (result.child.cancelled !== false) errors.push(`${scenario} child cancelled must be false`);
    }
    if (!isoTime(result.started_at) || !isoTime(result.completed_at) ||
        Date.parse(result.completed_at) < Date.parse(result.started_at) ||
        (isoTime(aggregate.started_at) && Date.parse(result.started_at) < Date.parse(aggregate.started_at)) ||
        (isoTime(aggregate.completed_at) && Date.parse(result.completed_at) > Date.parse(aggregate.completed_at))) {
      errors.push(`${scenario} timestamps are missing or outside the aggregate run`);
    }
    if (!Number.isFinite(result.elapsed_seconds) || result.elapsed_seconds < 0) {
      errors.push(`${scenario} elapsed_seconds must be a non-negative number`);
    }
    if (!safeReportReference(result.browser_report, scenario)) {
      errors.push(`${scenario} browser report reference is unsafe or does not identify its own report`);
      continue;
    }

    let browserReport;
    try {
      browserReport = readScenarioReport(baseDirectory, result.browser_report);
    } catch (error) {
      errors.push(`${scenario} browser report could not be read: ${error.message}`);
      continue;
    }
    const runMetadata = browserReport.qualification;
    if (!objectLike(runMetadata) || runMetadata.run_id !== aggregate.run_id ||
        runMetadata.scenario !== scenario || runMetadata.attempt !== 1 ||
        !isoTime(runMetadata.generated_at) ||
        Date.parse(runMetadata.generated_at) < Date.parse(result.started_at ?? "invalid") ||
        Date.parse(runMetadata.generated_at) > Date.parse(result.completed_at ?? "invalid")) {
      errors.push(`${scenario} browser report is stale or has mismatched run/scenario/attempt metadata`);
    }
    if (browserReport.status !== "browser-pass") {
      errors.push(`${scenario} browser report status conflicts with a passing child result`);
    }
    if (aggregateIdentityErrors.length === 0) {
      errors.push(...reportIdentityErrors(aggregate.identity, browserReport));
    }
    errors.push(...scenarioEvidenceErrors(scenario, browserReport));
  }

  return { valid: errors.length === 0, errors };
}

function relativeEvidencePath(reportPath, absolutePath) {
  return path.relative(path.dirname(reportPath), absolutePath).split(path.sep).join("/");
}

function atomicWriteJson(filePath, value) {
  const directory = path.dirname(filePath);
  mkdirSync(directory, { recursive: true });
  const temporaryPath = `${filePath}.tmp-${process.pid}-${randomBytes(6).toString("hex")}`;
  const descriptor = openSync(temporaryPath, "wx", 0o600);
  try {
    writeFileSync(descriptor, `${JSON.stringify(value, null, 2)}\n`, "utf8");
  } finally {
    closeSync(descriptor);
  }
  renameSync(temporaryPath, filePath);
}

function cleanMessage(value) {
  return String(value ?? "unknown failure")
    .replace(/(?:https?|file):\/\/[^\s)]+/g, "[url]")
    .replace(/\/(?:work|tmp|private|Users)\/[^\s)]+/g, "[path]")
    .slice(0, 320);
}

function createInitialResult(scenario, runId, reportPath, evidenceDirectory) {
  const scenarioDirectory = path.join(evidenceDirectory, "scenarios", scenario);
  return {
    scenario,
    status: "not-run",
    run_id: runId,
    attempt: 1,
    retry_history: [],
    child: { exit_code: null, signal: null, timed_out: false, cancelled: false },
    browser_report: relativeEvidencePath(reportPath,
      path.join(scenarioDirectory, "browser-report.json")),
    logs: {
      stdout: relativeEvidencePath(reportPath, path.join(scenarioDirectory, "runner.stdout.log")),
      stderr: relativeEvidencePath(reportPath, path.join(scenarioDirectory, "runner.stderr.log")),
      browser: relativeEvidencePath(reportPath, path.join(scenarioDirectory, "browser-process.log")),
    },
    started_at: null,
    completed_at: null,
    elapsed_seconds: null,
  };
}

function finishWriteStreams(streams) {
  return Promise.all(streams.map(stream => new Promise(resolve => {
    if (stream.closed || stream.destroyed) return resolve();
    stream.end(resolve);
  })));
}

export async function runBrowserChild(spec, { signal, timeoutMs = CHILD_TIMEOUT_MS } = {}) {
  const stdoutStream = createWriteStream(spec.stdoutPath, { flags: "wx", mode: 0o600 });
  const stderrStream = createWriteStream(spec.stderrPath, { flags: "wx", mode: 0o600 });
  let child;
  try {
    child = spawn(spec.executable, spec.args, {
      env: spec.env,
      stdio: ["ignore", "pipe", "pipe"],
    });
  } catch (error) {
    await finishWriteStreams([stdoutStream, stderrStream]);
    return { exitCode: null, signal: null, timedOut: false, cancelled: false, spawnError: cleanMessage(error.message) };
  }
  child.stdout.pipe(stdoutStream);
  child.stderr.pipe(stderrStream);

  return new Promise(resolve => {
    let settled = false;
    let timedOut = false;
    let cancelled = false;
    let spawnError = null;
    let escalationTimer = null;
    let cleanupTimer = null;
    const finish = async (exitCode, exitSignal, cleanupTimedOut = false) => {
      if (settled) return;
      settled = true;
      clearTimeout(timeoutTimer);
      clearTimeout(escalationTimer);
      clearTimeout(cleanupTimer);
      signal?.removeEventListener("abort", abortChild);
      await finishWriteStreams([stdoutStream, stderrStream]);
      resolve({
        exitCode,
        signal: exitSignal ?? null,
        timedOut,
        cancelled,
        cleanupTimedOut,
        ...(spawnError ? { spawnError } : {}),
      });
    };
    const requestStop = kind => {
      if (kind === "timeout") timedOut = true;
      if (kind === "cancel") cancelled = true;
      if (child.exitCode !== null || child.signalCode !== null) return;
      try { child.kill("SIGTERM"); } catch { /* close/error handlers provide the final child facts */ }
      escalationTimer = setTimeout(() => {
        if (child.exitCode === null && child.signalCode === null) {
          try { child.kill("SIGKILL"); } catch { /* final bounded cleanup below */ }
        }
      }, CHILD_KILL_GRACE_MS);
      cleanupTimer = setTimeout(() => {
        child.unref?.();
        void finish(child.exitCode, child.signalCode ?? (timedOut ? "SIGKILL" : "SIGTERM"), true);
      }, CHILD_CLEANUP_LIMIT_MS);
    };
    const abortChild = () => requestStop("cancel");
    const timeoutTimer = setTimeout(() => requestStop("timeout"), timeoutMs);
    child.once("error", error => { spawnError = cleanMessage(error.message); });
    child.once("close", (code, childSignal) => { void finish(code, childSignal); });
    if (signal?.aborted) abortChild();
    else signal?.addEventListener("abort", abortChild, { once: true });
  });
}

function attachQualificationMetadata(report, result, runId, generatedAt) {
  report.qualification = {
    run_id: runId,
    scenario: result.scenario,
    attempt: result.attempt,
    generated_at: generatedAt,
  };
  return report;
}

function printAggregate(report) {
  process.stdout.write("=== LIBFUTURO_BROWSER_QUALIFICATION_BEGIN ===\n");
  process.stdout.write(`${JSON.stringify(report, null, 2)}\n`);
  process.stdout.write("=== LIBFUTURO_BROWSER_QUALIFICATION_END ===\n");
}

export async function runQualification({
  reportPath,
  evidenceDirectory,
  consumerReport,
  consumerReportPath,
  cdpScriptPath,
  env = process.env,
  runId = `${Date.now()}-${process.pid}-${randomBytes(5).toString("hex")}`,
  spawnScenario = runBrowserChild,
  signal,
  timeoutMs = CHILD_TIMEOUT_MS,
  now = () => new Date(),
  emit = () => {},
} = {}) {
  if (!nonEmptyString(reportPath) || !nonEmptyString(evidenceDirectory)) {
    throw new Error("qualification report and evidence paths are required");
  }
  if (existsSync(reportPath)) throw new Error("qualification report path already exists; refusing stale report reuse");
  if (existsSync(evidenceDirectory)) {
    throw new Error("qualification evidence directory already exists; refusing stale scenario evidence reuse");
  }
  if (!objectLike(consumerReport) || consumerReport.status !== "consumer-build-pass") {
    throw new Error("a passing relocated consumer report is required before browser qualification");
  }
  if (!/^[A-Za-z0-9][A-Za-z0-9._-]{5,127}$/.test(runId)) throw new Error("run_id is malformed");
  const aggregateStarted = now().toISOString();
  const identity = identityFromConsumer(consumerReport, env);
  const report = {
    schema_version: REPORT_SCHEMA_VERSION,
    status: "qualification-running",
    run_id: runId,
    started_at: aggregateStarted,
    completed_at: null,
    elapsed_seconds: null,
    identity,
    scenario_inventory: [...SCENARIO_INVENTORY],
    results: SCENARIO_INVENTORY.map(scenario =>
      createInitialResult(scenario, runId, reportPath, evidenceDirectory)),
  };
  mkdirSync(evidenceDirectory, { recursive: true });
  atomicWriteJson(reportPath, report);
  const startedClock = now().getTime();
  let failureMessage = null;

  for (let index = 0; index < SCENARIO_INVENTORY.length; index += 1) {
    const scenario = SCENARIO_INVENTORY[index];
    const result = report.results[index];
    if (signal?.aborted) {
      result.status = "cancelled";
      result.child.cancelled = true;
      result.completed_at = now().toISOString();
      failureMessage = "qualification was cancelled before the next browser scenario";
      for (const remaining of report.results.slice(index + 1)) remaining.status = "not-run";
      break;
    }

    const scenarioDirectory = path.join(evidenceDirectory, "scenarios", scenario);
    mkdirSync(scenarioDirectory, { recursive: true });
    const browserReportPath = path.join(scenarioDirectory, "browser-report.json");
    result.status = "running";
    result.started_at = now().toISOString();
    atomicWriteJson(reportPath, report);
    const spec = {
      scenario,
      runId,
      attempt: 1,
      executable: process.execPath,
      args: [cdpScriptPath ?? path.join(path.dirname(fileURLToPath(import.meta.url)), "cdp.mjs")],
      reportPath: browserReportPath,
      stdoutPath: path.join(scenarioDirectory, "runner.stdout.log"),
      stderrPath: path.join(scenarioDirectory, "runner.stderr.log"),
      browserProcessLogPath: path.join(scenarioDirectory, "browser-process.log"),
      env: {
        ...env,
        ...(consumerReportPath ? { LIBFUTURO_CONSUMER_REPORT: consumerReportPath } : {}),
        LIBFUTURO_BROWSER_SCENARIO: scenario,
        LIBFUTURO_BROWSER_REPORT: browserReportPath,
        LIBFUTURO_BROWSER_PROCESS_LOG: path.join(scenarioDirectory, "browser-process.log"),
        LIBFUTURO_BROWSER_RUN_ID: runId,
        LIBFUTURO_BROWSER_ATTEMPT: "1",
      },
    };
    const childStarted = now().getTime();
    let outcome;
    try {
      outcome = await spawnScenario(spec, { signal, timeoutMs });
    } catch (error) {
      outcome = {
        exitCode: null,
        signal: null,
        timedOut: false,
        cancelled: signal?.aborted === true,
        spawnError: cleanMessage(error.message),
      };
    }
    const childCompleted = now();
    result.completed_at = childCompleted.toISOString();
    result.elapsed_seconds = Math.max(0, Math.round((childCompleted.getTime() - childStarted) / 100) / 10);
    result.child = {
      exit_code: Number.isInteger(outcome?.exitCode) ? outcome.exitCode : null,
      signal: typeof outcome?.signal === "string" ? outcome.signal : null,
      timed_out: outcome?.timedOut === true,
      cancelled: outcome?.cancelled === true || signal?.aborted === true,
      ...(outcome?.cleanupTimedOut === true ? { cleanup_timed_out: true } : {}),
      ...(outcome?.spawnError ? { spawn_error: cleanMessage(outcome.spawnError) } : {}),
    };

    let browserReport = outcome?.browserReport;
    if (!browserReport && existsSync(browserReportPath)) {
      try { browserReport = JSON.parse(readFileSync(browserReportPath, "utf8")); }
      catch (error) { result.report_error = `browser report JSON could not be parsed: ${cleanMessage(error.message)}`; }
    }
    if (objectLike(browserReport)) {
      attachQualificationMetadata(browserReport, result, runId, childCompleted.toISOString());
      atomicWriteJson(browserReportPath, browserReport);
    }
    if (objectLike(browserReport) && result.child.exit_code === 0 && result.child.signal === null &&
        result.child.timed_out === false && result.child.cancelled === false &&
        browserReport.status === "browser-pass") {
      result.status = "pass";
    } else {
      result.status = result.child.cancelled ? "cancelled" : "failed";
      failureMessage = result.report_error ?? result.child.spawn_error ??
        (result.child.timed_out ? `${scenario} browser child timed out` :
          result.child.cancelled ? `${scenario} browser child was cancelled` :
            `${scenario} browser child did not produce a passing report and zero exit`);
      for (const remaining of report.results.slice(index + 1)) remaining.status = "not-run";
      break;
    }
    atomicWriteJson(reportPath, report);
  }

  report.completed_at = now().toISOString();
  report.elapsed_seconds = Math.max(0, Math.round((now().getTime() - startedClock) / 100) / 10);
  if (failureMessage) {
    report.status = "qualification-failed";
    report.failure = { message: cleanMessage(failureMessage) };
    atomicWriteJson(reportPath, report);
    emit(report);
    return report;
  }

  const candidate = { ...report, status: "qualification-pass" };
  const validation = validateAggregate(candidate, { baseDirectory: path.dirname(reportPath) });
  if (!validation.valid) {
    report.status = "qualification-failed";
    report.failure = { message: "aggregate failed strict validation", validation_errors: validation.errors };
    atomicWriteJson(reportPath, report);
    emit(report);
    return report;
  }

  report.status = "qualification-pass";
  atomicWriteJson(reportPath, report);
  if (consumerReportPath && existsSync(consumerReportPath)) {
    const currentConsumerReport = JSON.parse(readFileSync(consumerReportPath, "utf8"));
    currentConsumerReport.browser = {
      ...(currentConsumerReport.browser ?? {}),
      status: "qualification-pass",
      qualification_report: relativeEvidencePath(consumerReportPath, reportPath),
      scenario_count: SCENARIO_INVENTORY.length,
      scenarios: SCENARIO_INVENTORY.map(scenario => ({ name: scenario, status: "pass" })),
      elapsed_seconds: report.elapsed_seconds,
    };
    atomicWriteJson(consumerReportPath, currentConsumerReport);
  }
  emit(report);
  return report;
}

function emitCliAggregate(report) {
  printAggregate(report);
}

async function runCli() {
  const args = process.argv.slice(2);
  if (args.length === 2 && args[0] === "--validate") {
    const reportPath = path.resolve(args[1]);
    let aggregate;
    try { aggregate = JSON.parse(readFileSync(reportPath, "utf8")); }
    catch (error) {
      process.stderr.write(`Qualification validation: FAIL (${cleanMessage(error.message)})\n`);
      process.exitCode = 1;
      return;
    }
    const validation = validateAggregate(aggregate, { baseDirectory: path.dirname(reportPath) });
    if (!validation.valid) {
      process.stderr.write(`Qualification validation: FAIL\n${validation.errors.map(error => `- ${error}`).join("\n")}\n`);
      process.exitCode = 1;
      return;
    }
    process.stdout.write(`Qualification validation: PASS (${SCENARIO_INVENTORY.length} scenarios)\n`);
    return;
  }
  if (args.length !== 1 || args[0] !== "--run") {
    process.stderr.write("Usage: qualification.mjs --run | --validate REPORT\n");
    process.exitCode = 2;
    return;
  }

  const reportPath = process.env.LIBFUTURO_BROWSER_QUALIFICATION_REPORT ??
    "/work/evidence/browser-qualification.json";
  const evidenceDirectory = process.env.LIBFUTURO_BROWSER_QUALIFICATION_EVIDENCE ??
    path.join(path.dirname(reportPath), "qualification");
  const consumerReportPath = process.env.LIBFUTURO_CONSUMER_REPORT;
  if (!consumerReportPath) {
    process.stderr.write("error: missing LIBFUTURO_CONSUMER_REPORT\n");
    process.exitCode = 2;
    return;
  }
  let consumerReport;
  try { consumerReport = JSON.parse(readFileSync(consumerReportPath, "utf8")); }
  catch (error) {
    process.stderr.write(`error: consumer report could not be read (${cleanMessage(error.message)})\n`);
    process.exitCode = 2;
    return;
  }

  const controller = new AbortController();
  let receivedSignal = null;
  const onInterrupt = () => {
    receivedSignal = "SIGINT";
    controller.abort(receivedSignal);
  };
  const onTerminate = () => {
    receivedSignal = "SIGTERM";
    controller.abort(receivedSignal);
  };
  process.once("SIGINT", onInterrupt);
  process.once("SIGTERM", onTerminate);
  try {
    const aggregate = await runQualification({
      reportPath,
      evidenceDirectory,
      consumerReport,
      consumerReportPath,
      cdpScriptPath: fileURLToPath(new URL("./cdp.mjs", import.meta.url)),
      env: process.env,
      signal: controller.signal,
      emit: emitCliAggregate,
    });
    if (aggregate.status !== "qualification-pass") process.exitCode = receivedSignal === "SIGINT" ? 130 : receivedSignal === "SIGTERM" ? 143 : 1;
  } catch (error) {
    process.stderr.write(`error: browser qualification could not complete (${cleanMessage(error.message)})\n`);
    process.exitCode = 1;
  } finally {
    process.removeListener("SIGINT", onInterrupt);
    process.removeListener("SIGTERM", onTerminate);
  }
}

if (process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url) {
  await runCli();
}
