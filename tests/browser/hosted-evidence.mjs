import { createHash } from "node:crypto";
import { readFileSync, statSync } from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { SCENARIO_INVENTORY, validateAggregate } from "./qualification.mjs";

const BEGIN_MARKER = "=== LIBFUTURO_BROWSER_QUALIFICATION_BEGIN ===";
const END_MARKER = "=== LIBFUTURO_BROWSER_QUALIFICATION_END ===";
const FINAL_BEGIN_MARKER = "=== LIBFUTURO_BROWSER_QUALIFICATION_FINAL_BEGIN ===";
const FINAL_END_MARKER = "=== LIBFUTURO_BROWSER_QUALIFICATION_FINAL_END ===";
const HOSTED_ARTIFACT_MARKERS = Object.freeze({
  api7Consumer: ["=== LIBFUTURO_API7_CONSUMER_BEGIN ===", "=== LIBFUTURO_API7_CONSUMER_END ==="],
  api8Consumer: ["=== LIBFUTURO_API8_CONSUMER_BEGIN ===", "=== LIBFUTURO_API8_CONSUMER_END ==="],
  canonicalRoute: ["=== LIBFUTURO_CANONICAL_ROUTE_BEGIN ===", "=== LIBFUTURO_CANONICAL_ROUTE_END ==="],
});
const MAX_EVIDENCE_FILE_BYTES = 16 * 1024 * 1024;
const REPOSITORY = "szTheory/libfuturo";
const ROUTES = Object.freeze({
  browser: {
    workflow: "Browser qualification",
    workflowPath: ".github/workflows/browser.yml",
    jobId: "browser",
    jobName: "Linux browser qualification",
    canonicalStep: "Run canonical browser qualification",
  },
  native: {
    workflow: "Native validation",
    workflowPath: ".github/workflows/native.yml",
    jobId: "native",
    jobName: "macOS arm64 native checks",
    canonicalStep: "Run canonical checks",
  },
});
const ALLOWED_EVENTS = new Set(["pull_request", "push", "workflow_dispatch", "merge_group"]);
const AUTHORIZED_BASE_BRANCH = "main";
const AUTHORIZED_MAIN_REF = `refs/heads/${AUTHORIZED_BASE_BRANCH}`;
const MERGE_QUEUE_REF_PREFIX = `refs/heads/gh-readonly-queue/${AUTHORIZED_BASE_BRANCH}/`;

function objectLike(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function nonEmptyString(value) {
  return typeof value === "string" && value.trim().length > 0;
}

function sha256(value) {
  return createHash("sha256").update(value).digest("hex");
}

function reportSha256(value) {
  return sha256(`${JSON.stringify(value, null, 2)}\n`);
}

function markedArtifact(text, label, markers) {
  if (typeof text !== "string") return null;
  const [beginMarker, endMarker] = markers;
  const beginCount = text.split(beginMarker).length - 1;
  const endCount = text.split(endMarker).length - 1;
  if (beginCount === 0 && endCount === 0) return null;
  if (beginCount !== 1 || endCount !== 1) {
    throw new Error(`${label} log must contain exactly one artifact marker pair`);
  }
  const begin = text.indexOf(beginMarker) + beginMarker.length;
  const end = text.indexOf(endMarker);
  if (end < begin) throw new Error(`${label} artifact end marker precedes its begin marker`);
  try { return JSON.parse(text.slice(begin, end).trim()); }
  catch { throw new Error(`${label} marked artifact is not valid JSON`); }
}

function artifactFromInput(input, label, markers, fallbackText, errors) {
  if (objectLike(input)) return input;
  const text = typeof input === "string" ? input : fallbackText;
  try {
    const artifact = markedArtifact(text, label, markers);
    if (artifact) return artifact;
  } catch (error) {
    errors.push(error.message);
    return null;
  }
  errors.push(`${label} report is missing or malformed`);
  return null;
}

function stringId(value) {
  if (typeof value === "string" && value.length > 0) return value;
  if (Number.isSafeInteger(value) && value > 0) return String(value);
  return null;
}

function timestampDuration(startValue, endValue, label, errors) {
  if (startValue === undefined || startValue === null || endValue === undefined || endValue === null) {
    return { status: "not-provided", seconds: null };
  }
  if (typeof startValue !== "string" || typeof endValue !== "string" ||
      !Number.isFinite(Date.parse(startValue)) || !Number.isFinite(Date.parse(endValue))) {
    errors.push(`${label} timestamps are present but invalid`);
    return { status: "invalid", seconds: null };
  }
  const delta = Date.parse(endValue) - Date.parse(startValue);
  if (delta < 0) {
    errors.push(`${label} end timestamp precedes its start timestamp`);
    return { status: "invalid", seconds: null };
  }
  return { status: "observed", seconds: delta / 1000 };
}

function oneStep(job, name, label, errors) {
  if (!Array.isArray(job?.steps)) {
    errors.push(`${label} job steps are missing`);
    return null;
  }
  const matching = job.steps.filter(step => step?.name === name);
  if (matching.length !== 1) {
    errors.push(`${label} must contain exactly one '${name}' step`);
    return null;
  }
  const step = matching[0];
  if (step.status !== "completed" || step.conclusion !== "success") {
    errors.push(`${label} '${name}' step must have completed with success`);
  }
  return step;
}

function validateRoute({ routeName, run, jobs, expectedSource, errors }) {
  const spec = ROUTES[routeName];
  if (!objectLike(run)) {
    errors.push(`${routeName} run metadata is missing or malformed`);
    return null;
  }
  if (!objectLike(jobs) || !Array.isArray(jobs.jobs)) {
    errors.push(`${routeName} jobs metadata is missing or malformed`);
    return null;
  }

  const runId = stringId(run.id);
  if (!runId) errors.push(`${routeName} run ID is missing or invalid`);
  if (run.name !== spec.workflow) errors.push(`${routeName} workflow name does not match '${spec.workflow}'`);
  if (run.repository?.full_name !== REPOSITORY) {
    errors.push(`${routeName} workflow run repository does not match '${REPOSITORY}'`);
  }
  const workflowRefSeparator = typeof run.path === "string" ? run.path.lastIndexOf("@") : -1;
  const workflowPath = workflowRefSeparator >= 0 ? run.path.slice(0, workflowRefSeparator) : "";
  const workflowRef = workflowRefSeparator >= 0 ? run.path.slice(workflowRefSeparator + 1) : null;
  const acceptedWorkflowPaths = new Set([spec.workflowPath, `${REPOSITORY}/${spec.workflowPath}`]);
  if (!acceptedWorkflowPaths.has(workflowPath)) {
    errors.push(`${routeName} workflow path does not identify '${spec.workflowPath}'`);
  }
  if (run.status !== "completed" || run.conclusion !== "success") {
    errors.push(`${routeName} workflow run must have completed with success`);
  }
  if (run.run_attempt !== 1) {
    errors.push(`${routeName} workflow run must be the first attempt (run_attempt=1)`);
  }
  if (!ALLOWED_EVENTS.has(run.event)) errors.push(`${routeName} run event is not one of the recurring workflow triggers`);
  if (run.head_sha !== expectedSource) {
    errors.push(`${routeName} run head SHA does not match the expected candidate source`);
  }
  const pullRequests = Array.isArray(run.pull_requests) ? run.pull_requests : [];
  if (run.event === "pull_request") {
    const matchingPullRequests = pullRequests.filter(pr => pr?.head?.sha === expectedSource);
    if (matchingPullRequests.length !== 1) {
      errors.push(`${routeName} pull_request metadata must bind exactly one PR head to the expected candidate SHA`);
    } else {
      const pullRequest = matchingPullRequests[0];
      if (pullRequest.base?.ref !== AUTHORIZED_BASE_BRANCH) {
        errors.push(`${routeName} pull_request must target the authorized base ref '${AUTHORIZED_BASE_BRANCH}'`);
      }
      if (!Number.isSafeInteger(pullRequest.number) || workflowRef !== `refs/pull/${pullRequest.number}/merge`) {
        errors.push(`${routeName} pull_request workflow ref must match its authorized merge ref`);
      }
    }
  } else if (run.event === "push" || run.event === "workflow_dispatch") {
    if (workflowRef !== AUTHORIZED_MAIN_REF || run.head_branch !== AUTHORIZED_BASE_BRANCH) {
      errors.push(`${routeName} ${run.event} must use the authorized main ref ${AUTHORIZED_MAIN_REF}`);
    }
  } else if (run.event === "merge_group") {
    const queueBranch = typeof workflowRef === "string" && workflowRef.startsWith("refs/heads/")
      ? workflowRef.slice("refs/heads/".length)
      : null;
    if (!workflowRef?.startsWith(MERGE_QUEUE_REF_PREFIX) ||
        workflowRef.length === MERGE_QUEUE_REF_PREFIX.length ||
        run.head_branch !== queueBranch) {
      errors.push(`${routeName} merge_group must use its authorized main merge-queue ref`);
    }
  }

  if (jobs.total_count !== jobs.jobs.length) {
    errors.push(`${routeName} jobs total_count does not match the returned job list`);
  }
  if (jobs.jobs.length !== 1) errors.push(`${routeName} run must contain exactly one job`);
  const namedJobs = jobs.jobs.filter(job => job?.name === spec.jobName);
  if (namedJobs.length !== 1) errors.push(`${routeName} run must contain exactly one '${spec.jobName}' job`);
  const job = namedJobs.length === 1 ? namedJobs[0] : null;
  if (!job) return null;

  if (!Number.isSafeInteger(job.id) || job.id <= 0) errors.push(`${routeName} job ID is missing or invalid`);
  if (stringId(job.run_id) !== runId) errors.push(`${routeName} job run ID does not match its workflow run`);
  if (job.head_sha !== expectedSource) errors.push(`${routeName} job source SHA does not match the expected source`);
  if (job.status !== "completed" || job.conclusion !== "success") {
    errors.push(`${routeName} job must have completed with success`);
  }
  if (job.run_attempt !== undefined && job.run_attempt !== run.run_attempt) {
    errors.push(`${routeName} job attempt does not match workflow run attempt`);
  }

  const checkout = oneStep(job, "Check out source", routeName, errors);
  const canonical = oneStep(job, spec.canonicalStep, routeName, errors);
  const jobTiming = timestampDuration(job.started_at, job.completed_at, `${routeName} job execution`, errors);
  const queueTiming = timestampDuration(run.created_at, job.started_at, `${routeName} queue`, errors);
  const setupTiming = checkout
    ? timestampDuration(checkout.started_at, checkout.completed_at, `${routeName} checkout setup`, errors)
    : { status: "not-provided", seconds: null };
  const commandTiming = canonical
    ? timestampDuration(canonical.started_at, canonical.completed_at, `${routeName} canonical step`, errors)
    : { status: "not-provided", seconds: null };

  return {
    run_id: runId,
    workflow: run.name,
    event: run.event,
    authorized_ref: workflowRef,
    authorized_base_branch: AUTHORIZED_BASE_BRANCH,
    candidate_head_sha: run.head_sha,
    pull_requests: pullRequests.map(pr => ({
      number: Number.isSafeInteger(pr?.number) ? pr.number : null,
      head_sha: typeof pr?.head?.sha === "string" ? pr.head.sha : null,
      base_sha: typeof pr?.base?.sha === "string" ? pr.base.sha : null,
      merge_commit_sha: typeof pr?.merge_commit_sha === "string" ? pr.merge_commit_sha : null,
    })),
    attempt: run.run_attempt,
    job_id: stringId(job.id),
    job_name: job.name,
    status: job.status,
    conclusion: job.conclusion,
    steps: {
      checkout: { name: checkout?.name ?? "Check out source", ...setupTiming },
      canonical: { name: canonical?.name ?? spec.canonicalStep, ...commandTiming },
    },
    timings: {
      queue: {
        ...queueTiming,
        definition: "workflow run created_at to required job started_at",
      },
      job_execution: {
        ...jobTiming,
        definition: "required job started_at to completed_at",
      },
      setup_seconds: setupTiming.seconds,
      canonical_step_seconds: commandTiming.seconds,
    },
  };
}

function validatePullRequestBinding({ run, pullRequest, expectedSource, label, errors }) {
  if (run?.event !== "pull_request") return null;
  if (!objectLike(pullRequest)) {
    errors.push(`${label} pull_request event requires saved Pull Request API metadata`);
    return null;
  }
  const runReferences = (Array.isArray(run.pull_requests) ? run.pull_requests : [])
    .filter(pr => pr?.head?.sha === expectedSource);
  if (runReferences.length !== 1) {
    errors.push(`${label} Actions run must identify exactly one PR whose head matches the expected candidate SHA`);
    return null;
  }
  const runPr = runReferences[0];
  if (pullRequest.head?.sha !== expectedSource) {
    errors.push(`${label} Pull Request API head SHA does not match the expected candidate SHA`);
  }
  if (!Number.isSafeInteger(pullRequest.number) || pullRequest.number !== runPr.number) {
    errors.push(`${label} Pull Request API number does not match the Actions run metadata`);
  }
  if (pullRequest.head?.ref !== runPr.head?.ref) {
    errors.push(`${label} Pull Request API head ref does not match the Actions run metadata`);
  }
  if (pullRequest.base?.ref !== runPr.base?.ref || pullRequest.base?.sha !== runPr.base?.sha) {
    errors.push(`${label} Pull Request API base ref/SHA does not match the Actions run metadata`);
  }
  const mergeSha = pullRequest.merge_commit_sha;
  if (pullRequest.mergeable !== true) {
    errors.push(`${label} Pull Request API mergeability must be true before accepting merge SHA evidence`);
  }
  if (pullRequest.merged !== false) {
    errors.push(`${label} Pull Request API must represent an unmerged PR test merge commit`);
  }
  if (typeof mergeSha !== "string" || !/^[a-f0-9]{40}$/.test(mergeSha)) {
    errors.push(`${label} Pull Request API merge_commit_sha is missing or malformed`);
  }
  return {
    number: pullRequest.number ?? null,
    head_sha: pullRequest.head?.sha ?? null,
    base_sha: pullRequest.base?.sha ?? null,
    base_ref: pullRequest.base?.ref ?? null,
    merge_commit_sha: typeof mergeSha === "string" ? mergeSha : null,
    mergeable: pullRequest.mergeable ?? null,
    merged: pullRequest.merged ?? null,
  };
}

export function extractQualification(text) {
  if (typeof text !== "string") throw new Error("qualification evidence must be text");
  const beginCount = text.split(BEGIN_MARKER).length - 1;
  const endCount = text.split(END_MARKER).length - 1;
  const finalBeginCount = text.split(FINAL_BEGIN_MARKER).length - 1;
  const finalEndCount = text.split(FINAL_END_MARKER).length - 1;
  const hasFinal = finalBeginCount > 0 || finalEndCount > 0;
  if (hasFinal) {
    if (finalBeginCount !== 1 || finalEndCount !== 1) {
      throw new Error("qualification log must contain exactly one final aggregate marker pair");
    }
    if (beginCount !== endCount || beginCount > 1) {
      throw new Error("qualification log contains malformed or duplicate provisional aggregate markers");
    }
    const begin = text.indexOf(FINAL_BEGIN_MARKER) + FINAL_BEGIN_MARKER.length;
    const end = text.indexOf(FINAL_END_MARKER);
    if (end < begin) throw new Error("final qualification aggregate end marker precedes its begin marker");
    const jsonText = text.slice(begin, end).trim();
    try {
      return { aggregate: JSON.parse(jsonText), jsonText, marker: "final" };
    } catch {
      throw new Error("final marked qualification aggregate is not valid JSON");
    }
  }
  if (beginCount === 0 && endCount === 0) {
    const trimmed = text.trim();
    try {
      return { aggregate: JSON.parse(trimmed), jsonText: trimmed };
    } catch {
      throw new Error("qualification evidence is neither JSON nor a marked browser aggregate");
    }
  }
  if (beginCount !== 1 || endCount !== 1) {
    throw new Error("qualification log must contain exactly one aggregate begin/end marker pair");
  }
  const begin = text.indexOf(BEGIN_MARKER) + BEGIN_MARKER.length;
  const end = text.indexOf(END_MARKER);
  if (end < begin) throw new Error("qualification aggregate end marker precedes its begin marker");
  const jsonText = text.slice(begin, end).trim();
  try {
    return { aggregate: JSON.parse(jsonText), jsonText, marker: "provisional-or-legacy" };
  } catch {
    throw new Error("marked qualification aggregate is not valid JSON");
  }
}

function qualificationFrom(input) {
  if (typeof input === "string") return extractQualification(input);
  if (objectLike(input)) {
    const jsonText = JSON.stringify(input);
    return { aggregate: input, jsonText };
  }
  throw new Error("qualification report is missing or malformed");
}

function validateBrowserAggregate({ aggregate, jsonText, run, pullRequestBinding, expectedSource, errors }) {
  const validation = validateAggregate(aggregate, {
    baseDirectory: process.cwd(),
    requireEmbeddedScenarioReports: true,
  });
  errors.push(...validation.errors.map(error => `qualification: ${error}`));

  if (aggregate?.status !== "qualification-pass") errors.push("qualification aggregate is not a passing report");
  const executedSource = aggregate?.identity?.source_commit;
  if (typeof executedSource !== "string" || !/^[a-f0-9]{40}$/.test(executedSource)) {
    errors.push("qualification executed source SHA is missing or malformed");
  }
  if (aggregate?.identity?.source_snapshot_kind !== "archived-head") {
    errors.push("qualification source must be an archived committed HEAD");
  }
  const runner = aggregate?.identity?.outer_runner;
  const github = runner?.github_actions;
  if (runner?.kind !== "github-actions") errors.push("qualification report must identify a GitHub Actions runner");
  if (runner?.os !== "linux" || runner?.architecture !== "x64") {
    errors.push("qualification report outer runner must be Linux x64");
  }
  if (github?.sha !== executedSource) errors.push("qualification source SHA does not match the recorded GITHUB_SHA");
  const workflowPath = typeof run?.path === "string"
    ? (run.path.startsWith(`${REPOSITORY}/`) ? run.path : `${REPOSITORY}/${run.path}`)
    : null;
  if (github?.workflow_ref !== workflowPath) {
    errors.push("qualification workflow ref does not match the Actions API workflow path/ref");
  }
  const workflowRefSeparator = typeof github?.workflow_ref === "string"
    ? github.workflow_ref.lastIndexOf("@")
    : -1;
  const workflowRefValue = workflowRefSeparator >= 0
    ? github.workflow_ref.slice(workflowRefSeparator + 1)
    : null;
  if (github?.ref !== workflowRefValue) {
    errors.push("qualification GITHUB_REF does not match the Actions API workflow ref");
  }
  if (run?.event === "pull_request") {
    if (pullRequestBinding?.merge_commit_sha !== executedSource) {
      errors.push("qualification executed merge SHA does not match the Pull Request API merge_commit_sha");
    }
  } else if (executedSource !== expectedSource || github?.sha !== expectedSource) {
    errors.push("qualification executed source SHA does not match the expected non-PR candidate SHA");
  }
  if (stringId(github?.run_id) !== stringId(run?.id)) errors.push("qualification GitHub run ID does not match the API run");
  if (github?.run_attempt !== 1 || github?.run_attempt !== run?.run_attempt) {
    errors.push("qualification GitHub run attempt does not match the first-attempt API run");
  }
  if (github?.workflow !== run?.name) errors.push("qualification workflow name does not match the API run");
  if (github?.job !== ROUTES.browser.jobId) errors.push("qualification GitHub job ID does not match the stable browser job");
  if (github?.event_name !== run?.event) errors.push("qualification event name does not match the API run");

  return {
    status: "validated",
    candidate_head_sha: expectedSource,
    executed_source_sha: executedSource ?? null,
    source_tree: aggregate?.identity?.source_tree ?? null,
    pull_request: pullRequestBinding,
    aggregate_run_id: aggregate?.run_id ?? null,
    scenario_count: aggregate?.results?.length ?? null,
    scenario_inventory: aggregate?.scenario_inventory ?? null,
    report_sha256: sha256(jsonText),
    timings: aggregate?.timings ?? null,
  };
}

function validateArtifactRunner(label, runner, { run, executedSource }, errors) {
  const github = runner?.github_actions;
  if (runner?.kind !== "github-actions" || runner?.os !== "linux" || runner?.architecture !== "x64") {
    errors.push(`${label} runner must identify the Linux x64 GitHub Actions runner`);
  }
  const workflowPath = typeof run?.path === "string"
    ? (run.path.startsWith(`${REPOSITORY}/`) ? run.path : `${REPOSITORY}/${run.path}`)
    : null;
  const separator = typeof workflowPath === "string" ? workflowPath.lastIndexOf("@") : -1;
  const workflowRefValue = separator >= 0 ? workflowPath.slice(separator + 1) : null;
  const requireMatch = (actual, expected, field) => {
    if (actual !== expected) errors.push(`${label} ${field} does not match the browser Actions run`);
  };
  if (!objectLike(github)) {
    errors.push(`${label} runner is missing GitHub Actions identity`);
    return;
  }
  requireMatch(github.sha, executedSource, "source SHA");
  requireMatch(github.ref, workflowRefValue, "ref");
  requireMatch(github.workflow_ref, workflowPath, "workflow ref");
  requireMatch(stringId(github.run_id), stringId(run?.id), "GitHub run ID");
  requireMatch(github.run_attempt, run?.run_attempt, "run attempt");
  requireMatch(github.workflow, run?.name, "workflow name");
  requireMatch(github.job, ROUTES.browser.jobId, "job ID");
  requireMatch(github.event_name, run?.event, "event name");
}

function validateBrowserRouteArtifacts({
  api7Consumer,
  api8Consumer,
  canonicalRoute,
  qualification,
  run,
  expectedSource,
  errors,
}) {
  if (!api7Consumer) errors.push("API7 consumer report is missing or malformed");
  if (!api8Consumer) errors.push("API8 consumer report is missing or malformed");
  if (!canonicalRoute) errors.push("canonical route report is missing or malformed");
  if (!api7Consumer || !api8Consumer || !canonicalRoute || !qualification) return null;

  const executedSource = qualification.aggregate?.identity?.source_commit;
  const sourceTree = qualification.aggregate?.identity?.source_tree;
  const sourceSnapshot = qualification.aggregate?.identity?.source_snapshot_kind;
  const runnerBinding = { run, executedSource };
  const compare = (actual, expected, message) => {
    if (actual !== expected) errors.push(message);
  };
  const compareJson = (actual, expected, message) => {
    if (JSON.stringify(actual) !== JSON.stringify(expected)) errors.push(message);
  };

  compare(api7Consumer.status, "api7-relocated-consumer-pass", "API7 consumer report is not a passing report");
  compare(api7Consumer.source?.revision, executedSource, "API7 consumer source SHA does not match the executed qualification source");
  compare(api7Consumer.source?.tree, sourceTree, "API7 consumer source tree does not match the executed qualification source");
  compare(api7Consumer.source?.snapshot_kind, "archived-head", "API7 consumer source is not an archived committed HEAD");
  compare(api7Consumer.package?.core, "muhtari", "API7 consumer core identity is not Muhtari");
  compare(api7Consumer.package?.target, "libfuturo::web", "API7 consumer target is not libfuturo::web");
  compare(api7Consumer.package?.version, "0.10.0", "API7 consumer core version is not 0.10.0");
  compare(api7Consumer.package?.source_revision, "d5fd241e3f4d701d73867cc2e465c56a6fe6793d", "API7 consumer core source revision is not the accepted version");
  compare(api7Consumer.package?.api_revision, 7, "API7 consumer package revision is not API 7");
  compare(api7Consumer.package?.abi_revision, 1, "API7 consumer ABI revision is not 1");
  compare(api7Consumer.package?.behavior_revision, 6, "API7 consumer behavior revision is not 6");
  compare(api7Consumer.package?.profile_id, "muhtari-ntsc-v1", "API7 consumer profile identity is not the accepted NTSC profile");
  compare(api7Consumer.package?.configuration_id, "muhtari-ntsc-joystick-default", "API7 consumer configuration identity is not the accepted joystick configuration");
  compareJson(api7Consumer.package?.profile_ids, ["muhtari-ntsc-v1"], "API7 consumer profile inventory does not match the accepted API 7 profile");
  compareJson(api7Consumer.package?.configuration_ids, ["muhtari-ntsc-joystick-default"], "API7 consumer configuration inventory does not match the accepted configuration");
  compare(api7Consumer.fixture?.id, "generated-muhtari-a78-api7-v1", "API7 consumer fixture identity is not the generated A78 fixture");
  compare(api7Consumer.fixture?.source, "project-owned-C-generator", "API7 consumer fixture source is not the project generator");
  compare(api7Consumer.fixture?.bytes, 16512, "API7 consumer fixture size does not match the generated fixture");
  compare(api7Consumer.fixture?.sha256, "783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256", "API7 consumer fixture digest does not match the generated fixture");
  compare(api7Consumer.fixture?.first_frame_samples, 54, "API7 consumer first-frame sample count does not match the guest oracle");
  compare(api7Consumer.fixture?.first_frame_pcm_oracle, "fb41844364ec4a777d23f430416dd2ad5d8d4140824e9e56b96ded43b830854b", "API7 consumer first-frame PCM oracle does not match");
  compare(api7Consumer.fixture?.steady_frame_samples, 801, "API7 consumer steady-frame sample count does not match the guest oracle");
  compare(api7Consumer.fixture?.steady_frame_pcm_oracle, "2c8ebfc099b8c89d6b332be438b0efe5a72a957582ffa273baf3f6b1de1e829e", "API7 consumer steady-frame PCM oracle does not match");
  if (typeof api7Consumer.fixture?.consumer_output !== "string" ||
      !api7Consumer.fixture.consumer_output.includes("reset_guest=pass select_guest=pass") ||
      !api7Consumer.fixture.consumer_output.endsWith("result=pass")) {
    errors.push("API7 consumer fixture output is missing its strict guest-oracle pass markers");
  }
  compare(api7Consumer.consumer?.input_cases, 16, "API7 consumer input case count is not 16");
  compare(api7Consumer.consumer?.reset_guest, "guest-output-oracle-pass", "API7 consumer Reset guest oracle did not pass");
  compare(api7Consumer.consumer?.select_guest, "guest-output-oracle-pass", "API7 consumer Select guest oracle did not pass");
  compare(api7Consumer.consumer?.first_and_steady_oracles, "pass", "API7 consumer first and steady frame oracles did not pass");
  compare(api7Consumer.consumer?.live_session_after_refusal, "pass", "API7 consumer did not preserve the live session after refusal");
  compare(api7Consumer.consumer?.compile_paths, "checkout/build/staging denied; relocated headers only", "API7 consumer compile path boundary is missing");
  compare(api7Consumer.consumer?.linked_archives, "both resolved from relocated prefix", "API7 consumer linked archives are not bound to the relocated package");
  for (const key of ["source_sha256", "javascript_sha256", "wasm_sha256"]) {
    if (typeof api7Consumer.consumer?.[key] !== "string" || !/^[a-f0-9]{64}$/.test(api7Consumer.consumer[key])) {
      errors.push(`API7 consumer ${key} is missing or malformed`);
    }
  }
  for (const [key, expected] of Object.entries({
    checkout_path: "not-mounted",
    package_build_path: "not-mounted",
    staging_path: "not-mounted",
    package_prefix: "/relocated:read-only",
    consumer_source: "/consumer-source:read-only",
  })) compare(api7Consumer.consumer?.isolation?.[key], expected, `API7 consumer isolation ${key} is invalid`);
  compare(api7Consumer.negative_controls?.api8_profile, "refused", "API7 consumer did not refuse the API8 profile negative control");
  compare(api7Consumer.negative_controls?.pal_profile, "refused", "API7 consumer did not refuse the PAL profile negative control");
  compare(api7Consumer.negative_controls?.api8_pal_configuration, "refused", "API7 consumer did not refuse the crossed profile/configuration negative control");
  compare(api7Consumer.negative_controls?.api8_expected_package_metadata, "refused before consumer compile", "API7 consumer did not reject API8 package metadata before compilation");
  compare(api7Consumer.unsupported_capabilities?.in_memory_media_copy_battery_media, "unsupported", "API7 consumer in-memory battery-media capability boundary is missing");
  compare(api7Consumer.unsupported_capabilities?.snapshot, "unsupported", "API7 consumer snapshot capability boundary is missing");
  compare(api7Consumer.browser, "not-run", "API7 consumer incorrectly claims a browser run");
  compare(api7Consumer.hosted_ci?.status, "not-claimed-by-api7-package-route", "API7 consumer incorrectly claims hosted qualification");
  validateArtifactRunner("API7 consumer", api7Consumer.runner, runnerBinding, errors);

  compare(api8Consumer.status, "consumer-build-pass", "API8 consumer report is not a passing report");
  compare(api8Consumer.source_commit, executedSource, "API8 consumer source SHA does not match the executed qualification source");
  compare(api8Consumer.source_tree, sourceTree, "API8 consumer source tree does not match the executed qualification source");
  compare(api8Consumer.source_snapshot_kind, "archived-head", "API8 consumer source is not an archived committed HEAD");
  compare(api8Consumer.package?.core, "muhtari", "API8 consumer core identity is not Muhtari");
  compare(api8Consumer.package?.core_version, "0.12.0", "API8 consumer core version is not 0.12.0");
  compare(api8Consumer.package?.api_revision, 8, "API8 consumer package revision is not API 8");
  compare(api8Consumer.package?.abi_revision, 1, "API8 consumer ABI revision is not 1");
  compare(api8Consumer.package?.behavior_revision, 6, "API8 consumer behavior revision is not 6");
  compareJson(api8Consumer.package?.profile_configurations, [
    { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" },
    { profile: "muhtari-pal-v1", configuration: "muhtari-pal-joystick-default" },
  ], "API8 consumer profile/configuration inventory does not match the canonical route");
  compare(api8Consumer.browser?.status, "qualification-pass", "API8 consumer browser qualification did not pass");
  compare(api8Consumer.browser?.requested_platform, "linux/amd64", "API8 consumer browser platform is not Linux/amd64");
  compareJson(qualification.aggregate.identity?.package, api8Consumer.package,
    "qualification package identity does not match the API8 consumer report");
  validateArtifactRunner("API8 consumer", api8Consumer.outer_runner, runnerBinding, errors);

  compare(canonicalRoute.status, "canonical-api7-api8-browser-route-pass", "canonical route report is not a passing report");
  compare(canonicalRoute.source?.revision, executedSource, "canonical route source SHA does not match the executed qualification source");
  compare(canonicalRoute.source?.tree, sourceTree, "canonical route source tree does not match the executed qualification source");
  compare(canonicalRoute.source?.snapshot_kind, sourceSnapshot, "canonical route source snapshot does not match the executed qualification source");
  validateArtifactRunner("canonical route", canonicalRoute.runner, runnerBinding, errors);
  compare(canonicalRoute.api7?.status, api7Consumer.status, "canonical route API7 status does not match the API7 consumer report");
  compare(canonicalRoute.api7?.report_sha256, reportSha256(api7Consumer), "canonical route API7 report digest does not match the API7 consumer report");
  compareJson(canonicalRoute.api7?.identity, api7Consumer.package, "canonical route API7 package identity does not match the API7 consumer report");
  compare(canonicalRoute.api8?.status, "qualification-pass", "canonical route API8 status is not passing");
  compare(canonicalRoute.api8?.consumer_report_sha256, reportSha256(api8Consumer), "canonical route API8 consumer report digest does not match the API8 consumer report");
  compare(canonicalRoute.api8?.qualification_report_sha256, reportSha256(qualification.aggregate), "canonical route qualification report digest does not match the qualification aggregate");
  compareJson(canonicalRoute.api8?.identity, api8Consumer.package, "canonical route API8 package identity does not match the API8 consumer report");
  compareJson(canonicalRoute.api8?.browser, api8Consumer.browser, "canonical route browser identity does not match the API8 consumer report");
  const qualificationScenarios = Array.isArray(qualification.aggregate.results)
    ? qualification.aggregate.results.map(result => objectLike(result)
      ? ({ scenario: result.scenario, status: result.status, attempt: result.attempt, elapsed_seconds: result.elapsed_seconds })
      : null)
    : null;
  compareJson(canonicalRoute.api8?.scenarios, qualificationScenarios,
    "canonical route scenarios do not match the qualification aggregate");
  compare(canonicalRoute.firefox?.status, "stopped", "canonical route does not preserve the Firefox stop");
  compare(canonicalRoute.firefox?.v2_2_attempts, 1, "canonical route does not preserve the single Firefox API7 attempt");
  compare(canonicalRoute.firefox?.retries, 0, "canonical route records a Firefox retry");

  if (executedSource !== expectedSource && run?.event !== "pull_request") {
    errors.push("API7/API8 route source does not match the expected hosted source");
  }
  return {
    status: canonicalRoute.status,
    source_revision: executedSource ?? null,
    source_tree: sourceTree ?? null,
    api7_report_sha256: reportSha256(api7Consumer),
    api8_consumer_report_sha256: reportSha256(api8Consumer),
    qualification_report_sha256: reportSha256(qualification.aggregate),
    canonical_route_report_sha256: reportSha256(canonicalRoute),
    scenario_count: qualification.aggregate.results?.length ?? null,
  };
}

export function validateHostedEvidence({
  run,
  jobs,
  qualification,
  api7Consumer = undefined,
  api8Consumer = undefined,
  canonicalRoute = undefined,
  expectedSource,
  pullRequest = undefined,
  nativeRun = undefined,
  nativeJobs = undefined,
} = {}) {
  const errors = [];
  if (typeof expectedSource !== "string" || !/^[a-f0-9]{40}$/.test(expectedSource)) {
    errors.push("expected source must be a 40-character lowercase commit SHA");
  }
  const source = typeof expectedSource === "string" ? expectedSource : "";
  const browser = validateRoute({ routeName: "browser", run, jobs, expectedSource: source, errors });
  const browserPullRequest = validatePullRequestBinding({
    run,
    pullRequest,
    expectedSource: source,
    label: "browser",
    errors,
  });
  let parsedQualification = null;
  try {
    parsedQualification = qualificationFrom(qualification);
  } catch (error) {
    errors.push(error.message);
  }
  let browserQualification = null;
  if (parsedQualification) {
    browserQualification = validateBrowserAggregate({
      aggregate: parsedQualification.aggregate,
      jsonText: parsedQualification.jsonText,
      run,
      pullRequestBinding: browserPullRequest,
      expectedSource: source,
      errors,
    });
  }

  const qualificationLog = typeof qualification === "string" ? qualification : null;
  const routeArtifacts = {
    api7Consumer: artifactFromInput(api7Consumer, "API7 consumer", HOSTED_ARTIFACT_MARKERS.api7Consumer, qualificationLog, errors),
    api8Consumer: artifactFromInput(api8Consumer, "API8 consumer", HOSTED_ARTIFACT_MARKERS.api8Consumer, qualificationLog, errors),
    canonicalRoute: artifactFromInput(canonicalRoute, "canonical route", HOSTED_ARTIFACT_MARKERS.canonicalRoute, qualificationLog, errors),
  };
  let browserRoute = null;
  if (parsedQualification) {
    browserRoute = validateBrowserRouteArtifacts({
      ...routeArtifacts,
      qualification: parsedQualification,
      run,
      expectedSource: source,
      errors,
    });
  }

  const nativeProvided = nativeRun !== undefined || nativeJobs !== undefined;
  let native = null;
  if (nativeProvided) {
    if (nativeRun === undefined || nativeJobs === undefined) {
      errors.push("native evidence requires both --native-run and --native-jobs");
    } else {
      native = validateRoute({ routeName: "native", run: nativeRun, jobs: nativeJobs, expectedSource: source, errors });
      const nativePullRequest = validatePullRequestBinding({
        run: nativeRun,
        pullRequest,
        expectedSource: source,
        label: "native",
        errors,
      });
      if (nativePullRequest && browserPullRequest &&
          (nativePullRequest.number !== browserPullRequest.number ||
           nativePullRequest.head_sha !== browserPullRequest.head_sha ||
           nativePullRequest.base_sha !== browserPullRequest.base_sha ||
           nativePullRequest.merge_commit_sha !== browserPullRequest.merge_commit_sha)) {
        errors.push("native and browser workflow evidence do not resolve to the same PR head/base/merge SHA");
      }
      if (native && nativePullRequest) native.pull_request = nativePullRequest;
    }
  }

  return {
    valid: errors.length === 0,
    errors,
    evidence: errors.length === 0 ? {
      schema_version: 1,
      expected_source: source,
      browser: {
        ...browser,
        qualification: browserQualification,
        route: browserRoute,
        source_resolution: browserQualification ? {
          event: run?.event ?? null,
          candidate_head_sha: expectedSource,
          executed_source_sha: browserQualification.executed_source_sha,
          source_tree: browserQualification.source_tree,
          merge_sha_from_api: browserPullRequest?.merge_commit_sha ?? null,
          pull_request_number: browserPullRequest?.number ?? null,
          pull_request_base_sha: browserPullRequest?.base_sha ?? null,
          pull_request_base_ref: browserPullRequest?.base_ref ?? null,
          executed_identity_basis: "report GITHUB_SHA equals archived checkout HEAD; report tree and all eight embedded scenario identities validate against that SHA/tree",
        } : null,
      },
      native,
      timing_definitions: {
        queue: "workflow run created_at to required job started_at; includes orchestration and runner wait",
        job_execution: "required job started_at to completed_at",
        setup_seconds: "Check out source step started_at to completed_at",
        canonical_step_seconds: "canonical run step started_at to completed_at",
        qualification_stages: "validated aggregate timings; stage clock domains and nested intervals are preserved from the report",
      },
      limitations: [
        "Jobs API exposes only the latest attempt; the workflow run's run_attempt is checked explicitly and must equal one.",
        "For pull_request events, the Actions API head SHA identifies the PR candidate; GITHUB_SHA identifies the checked-out merge commit. Saved Pull Request API metadata binds head/base and merge_commit_sha to the report's executed SHA.",
        "GitHub Actions evidence binds source lineage and result identity; it is not authentication or a security attestation.",
        "Branch-protection enforcement is not observable from these run/job records.",
      ],
    } : null,
  };
}

function parseArguments(args) {
  if (args[0] !== "--validate") throw new Error("expected --validate");
  const values = new Map();
  for (let index = 1; index < args.length; index += 2) {
    const name = args[index];
    const value = args[index + 1];
    if (!name?.startsWith("--") || value === undefined || value.startsWith("--")) {
      throw new Error("arguments must be --name FILE pairs");
    }
    if (!new Set(["--run", "--jobs", "--qualification", "--expected-source", "--pull-request", "--native-run", "--native-jobs"]).has(name)) {
      throw new Error(`unsupported option ${name}`);
    }
    if (values.has(name)) throw new Error(`duplicate option ${name}`);
    values.set(name, value);
  }
  for (const required of ["--run", "--jobs", "--qualification", "--expected-source"]) {
    if (!values.has(required)) throw new Error(`missing required option ${required}`);
  }
  if (values.has("--native-run") !== values.has("--native-jobs")) {
    throw new Error("native evidence requires both --native-run and --native-jobs");
  }
  return values;
}

function readEvidence(pathname, label, { text = false } = {}) {
  const absolute = path.resolve(pathname);
  const stat = statSync(absolute);
  if (!stat.isFile() || stat.size > MAX_EVIDENCE_FILE_BYTES) {
    throw new Error(`${label} evidence must be a regular file no larger than 16 MiB`);
  }
  const contents = readFileSync(absolute, "utf8");
  if (text) return contents;
  try { return JSON.parse(contents); }
  catch { throw new Error(`${label} evidence is not valid JSON`); }
}

function usage() {
  return "Usage: node tests/browser/hosted-evidence.mjs --validate --run RUN.json --jobs JOBS.json --qualification BROWSER_JOB.log --expected-source SHA [--pull-request PR.json] [--native-run RUN.json --native-jobs JOBS.json] (job log must contain the final aggregate plus API7_CONSUMER, API8_CONSUMER, and CANONICAL_ROUTE markers)";
}

async function runCli() {
  try {
    const options = parseArguments(process.argv.slice(2));
    const result = validateHostedEvidence({
      run: readEvidence(options.get("--run"), "browser run"),
      jobs: readEvidence(options.get("--jobs"), "browser jobs"),
      qualification: readEvidence(options.get("--qualification"), "browser job log", { text: true }),
      expectedSource: options.get("--expected-source"),
      ...(options.has("--pull-request") ? { pullRequest: readEvidence(options.get("--pull-request"), "pull request") } : {}),
      ...(options.has("--native-run") ? {
        nativeRun: readEvidence(options.get("--native-run"), "native run"),
        nativeJobs: readEvidence(options.get("--native-jobs"), "native jobs"),
      } : {}),
    });
    if (!result.valid) {
      process.stderr.write(`Hosted evidence validation: FAIL\n${result.errors.map(error => `- ${error}`).join("\n")}\n`);
      process.exitCode = 1;
      return;
    }
    process.stdout.write(`${JSON.stringify(result.evidence, null, 2)}\n`);
  } catch (error) {
    process.stderr.write(`Hosted evidence validation: FAIL (${error.message})\n${usage()}\n`);
    process.exitCode = 2;
  }
}

if (process.argv[1] && pathToFileURL(path.resolve(process.argv[1])).href === import.meta.url) {
  await runCli();
}
