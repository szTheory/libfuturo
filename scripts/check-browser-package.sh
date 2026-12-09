#!/usr/bin/env bash
set -euo pipefail

monotonic_now_ns() {
  perl -MTime::HiRes=clock_gettime,CLOCK_MONOTONIC \
    -e 'printf "%.0f\n", clock_gettime(CLOCK_MONOTONIC) * 1e9'
}

elapsed_seconds() {
  awk -v start_ns="$1" -v end_ns="$2" \
    'BEGIN { delta = (end_ns - start_ns) / 1000000000; if (delta < 0) exit 2; printf "%.6f\n", delta }'
}

validate_api7_report() {
  local report_path="$1"
  local expected_revision="$2"
  local expected_tree="$3"
  local expected_snapshot="$4"
  local expected_sdk_image="$5"
  local expected_runner_kind="$6"
  LIBFUTURO_API7_REPORT_PATH="$report_path" \
  LIBFUTURO_EXPECTED_SOURCE_REVISION="$expected_revision" \
  LIBFUTURO_EXPECTED_SOURCE_TREE="$expected_tree" \
  LIBFUTURO_EXPECTED_SOURCE_SNAPSHOT="$expected_snapshot" \
  LIBFUTURO_EXPECTED_SDK_IMAGE="$expected_sdk_image" \
  LIBFUTURO_EXPECTED_RUNNER_KIND="$expected_runner_kind" \
  LIBFUTURO_EXPECTED_GITHUB_SHA="${GITHUB_SHA:-}" \
  LIBFUTURO_EXPECTED_GITHUB_REF="${GITHUB_REF:-}" \
  LIBFUTURO_EXPECTED_GITHUB_WORKFLOW_REF="${GITHUB_WORKFLOW_REF:-}" \
  LIBFUTURO_EXPECTED_GITHUB_RUN_ID="${GITHUB_RUN_ID:-}" \
  LIBFUTURO_EXPECTED_GITHUB_WORKFLOW="${GITHUB_WORKFLOW:-}" \
  LIBFUTURO_EXPECTED_GITHUB_JOB="${GITHUB_JOB:-}" \
  LIBFUTURO_EXPECTED_GITHUB_EVENT_NAME="${GITHUB_EVENT_NAME:-}" \
  node <<'NODE'
const fs = require("node:fs");
const report = JSON.parse(fs.readFileSync(process.env.LIBFUTURO_API7_REPORT_PATH, "utf8"));
const requireValue = (actual, expected, label) => {
  if (actual !== expected) throw new Error(`API7 report ${label} mismatch: ${actual}`);
};
const requireDigest = (value, label) => {
  if (typeof value !== "string" || !/^[a-f0-9]{64}$/.test(value)) {
    throw new Error(`API7 report ${label} is not a SHA-256 digest`);
  }
};
const source = report.source ?? {};
const sdk = report.sdk ?? {};
const pkg = report.package ?? {};
const fixture = report.fixture ?? {};
const consumer = report.consumer ?? {};
const runner = report.runner ?? {};
requireValue(report.schema_version, 1, "schema version");
requireValue(report.status, "api7-relocated-consumer-pass", "status");
requireValue(source.revision, process.env.LIBFUTURO_EXPECTED_SOURCE_REVISION, "source revision");
requireValue(source.tree, process.env.LIBFUTURO_EXPECTED_SOURCE_TREE, "source tree");
requireValue(source.snapshot_kind, process.env.LIBFUTURO_EXPECTED_SOURCE_SNAPSHOT, "source snapshot kind");
requireValue(sdk.image, process.env.LIBFUTURO_EXPECTED_SDK_IMAGE, "SDK image");
requireValue(sdk.requested_platform, "linux/amd64", "requested SDK platform");
requireValue(sdk.resolved_platform, "linux/amd64", "resolved SDK platform");
requireValue(runner.kind, process.env.LIBFUTURO_EXPECTED_RUNNER_KIND, "runner kind");
requireValue(report.evidence_scope,
  `${runner.kind} runner; ${source.snapshot_kind} source snapshot; API7 package/consumer only; browser not-run`,
  "evidence scope");
if (runner.kind === "github-actions") {
  const github = runner.github_actions ?? {};
  requireValue(github.sha, process.env.LIBFUTURO_EXPECTED_GITHUB_SHA, "hosted source SHA");
  requireValue(github.ref, process.env.LIBFUTURO_EXPECTED_GITHUB_REF, "hosted ref");
  requireValue(github.workflow_ref, process.env.LIBFUTURO_EXPECTED_GITHUB_WORKFLOW_REF, "hosted workflow ref");
  requireValue(github.run_id, process.env.LIBFUTURO_EXPECTED_GITHUB_RUN_ID, "hosted run ID");
  requireValue(github.workflow, process.env.LIBFUTURO_EXPECTED_GITHUB_WORKFLOW, "hosted workflow name");
  requireValue(github.job, process.env.LIBFUTURO_EXPECTED_GITHUB_JOB, "hosted job ID");
  requireValue(github.event_name, process.env.LIBFUTURO_EXPECTED_GITHUB_EVENT_NAME, "hosted event name");
  requireValue(github.run_attempt, 1, "hosted run attempt");
}
for (const [key, expected] of Object.entries({
  target: "libfuturo::web", core: "muhtari", version: "0.10.0",
  source_revision: "d5fd241e3f4d701d73867cc2e465c56a6fe6793d",
  api_revision: 7, abi_revision: 1, behavior_revision: 6,
  profile_id: "muhtari-ntsc-v1",
  configuration_id: "muhtari-ntsc-joystick-default",
})) requireValue(pkg[key], expected, `package ${key}`);
if (JSON.stringify(pkg.profile_ids) !== JSON.stringify(["muhtari-ntsc-v1"]) ||
    JSON.stringify(pkg.configuration_ids) !== JSON.stringify(["muhtari-ntsc-joystick-default"])) {
  throw new Error("API7 report profile/configuration inventory mismatch");
}
if (typeof pkg.libfuturo_build_id !== "string" || !/^sha256:[a-f0-9]{64}$/.test(pkg.libfuturo_build_id)) {
  throw new Error("API7 report build identity is malformed");
}
for (const [key, value] of Object.entries({
  config_sha256: pkg.config_sha256,
  web_archive_sha256: pkg.web_archive_sha256,
  core_archive_sha256: pkg.core_archive_sha256,
})) requireDigest(value, `package ${key}`);
requireValue(fixture.id, "generated-muhtari-a78-api7-v1", "fixture ID");
requireValue(fixture.bytes, 16512, "fixture size");
requireValue(fixture.sha256, "783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256", "fixture digest");
requireValue(fixture.first_frame_samples, 54, "first-frame sample count");
requireValue(fixture.first_frame_pcm_oracle, "fb41844364ec4a777d23f430416dd2ad5d8d4140824e9e56b96ded43b830854b", "first-frame PCM oracle");
requireValue(fixture.steady_frame_samples, 801, "steady-frame sample count");
requireValue(fixture.steady_frame_pcm_oracle, "2c8ebfc099b8c89d6b332be438b0efe5a72a957582ffa273baf3f6b1de1e829e", "steady-frame PCM oracle");
for (const key of ["source_sha256", "javascript_sha256", "wasm_sha256"]) requireDigest(consumer[key], `consumer ${key}`);
for (const [key, expected] of Object.entries({
  compile_paths: "checkout/build/staging denied; relocated headers only",
  linked_archives: "both resolved from relocated prefix",
  input_cases: 16,
  reset_guest: "guest-output-oracle-pass",
  select_guest: "guest-output-oracle-pass",
  first_and_steady_oracles: "pass",
  live_session_after_refusal: "pass",
})) requireValue(consumer[key], expected, `consumer ${key}`);
for (const [key, expected] of Object.entries({
  checkout_path: "not-mounted",
  package_build_path: "not-mounted",
  staging_path: "not-mounted",
  package_prefix: "/relocated:read-only",
  consumer_source: "/consumer-source:read-only",
})) requireValue(consumer.isolation?.[key], expected, `consumer isolation ${key}`);
requireValue(report.negative_controls?.api8_profile, "refused", "API8 profile refusal");
requireValue(report.negative_controls?.pal_profile, "refused", "PAL profile refusal");
requireValue(report.negative_controls?.api8_pal_configuration, "refused", "API8 PAL configuration refusal");
requireValue(report.negative_controls?.api8_expected_package_metadata, "refused before consumer compile", "API8 metadata refusal");
requireValue(report.unsupported_capabilities?.in_memory_media_copy_battery_media, "unsupported", "battery-media capability");
requireValue(report.unsupported_capabilities?.snapshot, "unsupported", "snapshot capability");
requireValue(report.browser, "not-run", "browser qualification boundary");
requireValue(report.hosted_ci, "not-claimed-by-api7-package-route", "hosted qualification boundary");
if (typeof fixture.consumer_output !== "string" ||
    !fixture.consumer_output.includes("reset_guest=pass select_guest=pass") ||
    !fixture.consumer_output.endsWith("result=pass")) {
  throw new Error("API7 report is missing its strict guest-output result marker");
}
for (const [key, seconds] of Object.entries(report.timings_seconds ?? {})) {
  if (!Number.isFinite(seconds) || seconds < 0) throw new Error(`API7 report timing ${key} is invalid`);
}
process.stdout.write("api7_report_binding: source=pass package=pass consumer=pass negative-controls=pass result=pass\n");
NODE
}

readonly OUTER_ROUTE_START_NS="$(monotonic_now_ns)"
readonly LIBFUTURO_RETURN_UID="$(id -u)"
readonly LIBFUTURO_RETURN_GID="$(id -g)"

readonly SDK_IMAGE='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'
readonly SDK_PLATFORM='linux/amd64'
readonly CFT_VERSION='157.0.8103.50'
readonly CFT_REVISION='1717349'
readonly CFT_ARCHIVE='chrome-headless-shell-linux64.zip'
readonly CFT_URL="https://storage.googleapis.com/chrome-for-testing-public/${CFT_VERSION}/linux64/${CFT_ARCHIVE}"
readonly CFT_SHA256='7bf0d41e424efd1d6281c4162993ab9dc5de92fac213c211614905a71c057d0f'

usage() {
  cat <<'USAGE'
Usage: scripts/check-browser-package.sh
       scripts/check-browser-package.sh --compile-only
       scripts/check-browser-package.sh --package-only
       scripts/check-browser-package.sh --consumer-only
       scripts/check-browser-package.sh --api7-package-only
       scripts/check-browser-package.sh --firefox-feasibility-only
       scripts/check-browser-package.sh --scenario=host-tracer|host-content|host-input|host-input-audio|host-lifecycle|host-saves|host-ui

Builds the exact Muhtari API 8 adapter and package archive with the digest-pinned
Emscripten 7.0.0 SDK image. The package mode also installs, relocates and inspects
the exported browser package. Consumer mode also links a relocated public
consumer into final JavaScript/WebAssembly artifacts. With no option, the full
route also serves those moved artifacts to the pinned Chrome for Testing browser
for identity and all eight host scenarios without rebuilding the package.
USAGE
}

SCENARIO=identity
SOURCE_SNAPSHOT="${LIBFUTURO_SOURCE_SNAPSHOT:-archived-head}"
FIREFOX_FEASIBILITY_ONLY=false
API7_PACKAGE_ONLY=false
if [[ $# -gt 1 ]]; then
  usage >&2
  exit 2
fi
if [[ $# -eq 1 ]]; then
  case "$1" in
    --compile-only|--package-only|--consumer-only) ;;
    --api7-package-only) API7_PACKAGE_ONLY=true ;;
    --firefox-feasibility-only) FIREFOX_FEASIBILITY_ONLY=true ;;
    --scenario=host-tracer) SCENARIO=host-tracer ;;
    --scenario=host-content|--scenario=host-input|--scenario=host-input-audio|--scenario=host-lifecycle|--scenario=host-saves|--scenario=host-ui) SCENARIO="${1#--scenario=}" ;;
    *) usage >&2; exit 2 ;;
  esac
fi
BUILD_PACKAGE=false
PACKAGE_ONLY=false
BUILD_CONSUMER=false
RUN_BROWSER=false
RUN_FULL_SUITE=false
if [[ $# -eq 0 ]]; then
  BUILD_PACKAGE=true
  BUILD_CONSUMER=true
  RUN_BROWSER=true
  RUN_FULL_SUITE=true
elif [[ "$FIREFOX_FEASIBILITY_ONLY" == true ]]; then
  BUILD_PACKAGE=true
  BUILD_CONSUMER=true
  RUN_BROWSER=true
  RUN_FULL_SUITE=false
elif [[ "$API7_PACKAGE_ONLY" == true ]]; then
  BUILD_PACKAGE=true
  PACKAGE_ONLY=true
  BUILD_CONSUMER=true
else
  case "$1" in
    --package-only)
      BUILD_PACKAGE=true
      PACKAGE_ONLY=true
      ;;
    --consumer-only)
      BUILD_PACKAGE=true
      BUILD_CONSUMER=true
      ;;
  esac
fi
if [[ "$SCENARIO" != identity ]]; then
  BUILD_PACKAGE=true
  BUILD_CONSUMER=true
  RUN_BROWSER=true
fi
readonly BUILD_PACKAGE PACKAGE_ONLY BUILD_CONSUMER RUN_BROWSER RUN_FULL_SUITE FIREFOX_FEASIBILITY_ONLY API7_PACKAGE_ONLY

readonly ROOT_DIR="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$ROOT_DIR" ]]; then
  printf '%s\n' 'error: could not determine the repository root' >&2
  exit 2
fi
readonly SOURCE_REVISION="$(git -C "$ROOT_DIR" rev-parse HEAD)"
readonly SOURCE_TREE="$(git -C "$ROOT_DIR" rev-parse "$SOURCE_REVISION^{tree}")"
if [[ -n "$(git -C "$ROOT_DIR" status --porcelain --untracked-files=all)" ]]; then
  printf '%s\n' \
    'error: browser package builds require a clean checkout so the source SHA matches the compiled files' >&2
  git -C "$ROOT_DIR" status --short >&2
  exit 2
fi

readonly BROWSER_CACHE_DIR="${LIBFUTURO_BROWSER_CACHE_DIR:-$ROOT_DIR/build/browser-host-cache}"
mkdir -p "$BROWSER_CACHE_DIR"
readonly SDK_IMAGE_DIGEST="${SDK_IMAGE##*@sha256:}"
readonly SDK_CACHE_PLATFORM="${SDK_PLATFORM//\//-}"
readonly APT_CACHE_DIR="$BROWSER_CACHE_DIR/apt-cache-v1/$SDK_CACHE_PLATFORM/$SDK_IMAGE_DIGEST"
mkdir -p "$APT_CACHE_DIR/lists/partial" "$APT_CACHE_DIR/archives/partial"
chmod 1777 "$APT_CACHE_DIR/lists/partial" "$APT_CACHE_DIR/archives/partial"
# Keep apt's authenticated package archives in this digest-keyed local cache.
# The pinned SDK image's docker-clean hook otherwise deletes the mounted .debs.
readonly APT_CACHE_CONFIG="$APT_CACHE_DIR/keep-archives.conf"
if [[ -L "$APT_CACHE_CONFIG" || ( -e "$APT_CACHE_CONFIG" && ! -f "$APT_CACHE_CONFIG" ) ]]; then
  printf '%s\n' 'error: apt archive retention config is not a regular file' >&2
  exit 2
fi
if [[ ! -e "$APT_CACHE_CONFIG" ]]; then
  (umask 022; : > "$APT_CACHE_CONFIG")
fi
if [[ -s "$APT_CACHE_CONFIG" ]]; then
  printf '%s\n' 'error: apt archive retention config must remain empty' >&2
  exit 2
fi

readonly RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)-$$"
readonly DOCKER_NAME_PREFIX="${LIBFUTURO_DOCKER_NAME_PREFIX:-libfuturo-browser-host}"
readonly DOCKER_TASK_LABEL="${LIBFUTURO_DOCKER_TASK_LABEL:-browser-host-package}"
readonly DOCKER_STAGE_LABEL="${LIBFUTURO_DOCKER_STAGE_LABEL:-$SCENARIO}"
readonly DOCKER_PARENT_RUN_ID="${LIBFUTURO_DOCKER_RUN_ID:-$RUN_ID}"
for docker_identity in "$DOCKER_NAME_PREFIX" "$DOCKER_TASK_LABEL" "$DOCKER_STAGE_LABEL" "$DOCKER_PARENT_RUN_ID"; do
  if [[ ! "$docker_identity" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]]; then
    printf '%s\n' 'error: Docker task identity contains unsupported characters' >&2
    exit 2
  fi
done
readonly DOCKER_CONTAINER_NAME="${DOCKER_NAME_PREFIX}-${DOCKER_STAGE_LABEL}-${RUN_ID}"
readonly RUN_DIR="$ROOT_DIR/build/browser-package/$RUN_ID"
readonly SOURCE_DIR="$RUN_DIR/source"
readonly EVIDENCE_DIR="$RUN_DIR/evidence"
readonly ROUTE_LOG="$EVIDENCE_DIR/compile-route.log"

if ! (cd "$ROOT_DIR" && git check-ignore -q build/browser-package/route/evidence.log); then
  printf '%s\n' 'error: build/ is not ignored; refusing to write generated browser artifacts there' >&2
  exit 2
fi
mkdir -p "$EVIDENCE_DIR" "$SOURCE_DIR"
readonly DOCKER_DAEMON_PLATFORM="$(docker info --format '{{.OSType}}/{{.Architecture}}')"
if [[ -z "$DOCKER_DAEMON_PLATFORM" ]]; then
  printf '%s\n' 'error: Docker daemon platform could not be observed' >&2
  exit 2
fi
export SOURCE_REVISION SOURCE_TREE SOURCE_SNAPSHOT DOCKER_DAEMON_PLATFORM EVIDENCE_DIR
node -e '
  const fs = require("node:fs");
  const os = require("node:os");
  const github = process.env.GITHUB_ACTIONS === "true";
  const required = ["GITHUB_SHA", "GITHUB_REF", "GITHUB_WORKFLOW_REF", "GITHUB_RUN_ID", "GITHUB_RUN_ATTEMPT", "GITHUB_WORKFLOW", "GITHUB_JOB", "GITHUB_EVENT_NAME"];
  if (github) {
    const missing = required.filter(name => !process.env[name]);
    if (missing.length) throw new Error(`missing hosted identity fields: ${missing.join(", ")}`);
    if (process.env.GITHUB_SHA !== process.env.SOURCE_REVISION) throw new Error("GITHUB_SHA does not match compiled source revision");
    if (process.env.GITHUB_RUN_ATTEMPT !== "1") throw new Error("hosted qualification requires GITHUB_RUN_ATTEMPT=1");
  }
  const fact = (name, applicable) => ({
    applicability: applicable ? (process.env[name] ? "observed" : "not-provided") : "not-applicable",
    value: applicable ? (process.env[name] || null) : null,
  });
  const record = {
    outer_runner: {
      kind: github ? "github-actions" : "local",
      os: github ? process.env.RUNNER_OS.toLowerCase() : os.platform(),
      architecture: github ? process.env.RUNNER_ARCH.toLowerCase() : os.arch(),
      runner_name: fact("RUNNER_NAME", github),
      image_version: fact("ImageVersion", github),
      github_actions: github ? {
        applicability: "applicable", sha: process.env.GITHUB_SHA,
        ref: process.env.GITHUB_REF, workflow_ref: process.env.GITHUB_WORKFLOW_REF,
        run_id: process.env.GITHUB_RUN_ID, run_attempt: Number(process.env.GITHUB_RUN_ATTEMPT),
        workflow: process.env.GITHUB_WORKFLOW, job: process.env.GITHUB_JOB,
        event_name: process.env.GITHUB_EVENT_NAME,
      } : {
        applicability: "not-applicable", sha: null, ref: null, workflow_ref: null,
        run_id: null, run_attempt: null,
        workflow: null, job: null, event_name: null,
      },
    },
    docker_daemon: { platform: process.env.DOCKER_DAEMON_PLATFORM },
  };
  if (!record.outer_runner.os || !record.outer_runner.architecture) throw new Error("runner OS and architecture are required");
  fs.writeFileSync(`${process.env.EVIDENCE_DIR}/runner-observations.json`, `${JSON.stringify(record, null, 2)}\n`, { mode: 0o600 });
'
if ! git -C "$ROOT_DIR" archive --format=tar "$SOURCE_REVISION" |
    tar -xf - -C "$SOURCE_DIR"; then
  printf '%s\n' 'error: could not materialize the committed source snapshot' >&2
  exit 1
fi

printf 'SDK image: %s\n' "$SDK_IMAGE"
printf 'Requested image platform: %s\n' "$SDK_PLATFORM"
printf 'Docker daemon platform: %s\n' "$DOCKER_DAEMON_PLATFORM"
if [[ "$DOCKER_DAEMON_PLATFORM" != "$SDK_PLATFORM" ]]; then
  printf 'Platform emulation: enabled by Docker for the %s image\n' "$SDK_PLATFORM"
fi
printf 'LibFuturo source revision: %s\n' "$SOURCE_REVISION"
printf 'Source snapshot kind: %s\n' "$SOURCE_SNAPSHOT"
printf '%s\n' 'Build source: read-only archive of that committed revision'
printf 'Run directory: %s\n' "${RUN_DIR#"$ROOT_DIR"/}"

PINNED_IMAGE_DIGEST="${SDK_IMAGE##*@sha256:}"
LOCAL_IMAGE_PLATFORM="$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$SDK_IMAGE" 2>/dev/null || true)"
LOCAL_IMAGE_REPO_DIGESTS="$(docker image inspect --format '{{json .RepoDigests}}' "$SDK_IMAGE" 2>/dev/null || true)"
if [[ "$LOCAL_IMAGE_PLATFORM" == "$SDK_PLATFORM" &&
      "$LOCAL_IMAGE_REPO_DIGESTS" == *"@sha256:$PINNED_IMAGE_DIGEST"* ]]; then
  SDK_IMAGE_CACHE_STATUS=verified-hit
  printf 'Reusing locally cached SDK image after exact digest and platform verification.\n'
else
  SDK_IMAGE_CACHE_STATUS=miss
  printf 'Fetching pinned SDK image because the exact digest/platform is not cached locally.\n'
  if ! docker pull --platform "$SDK_PLATFORM" "$SDK_IMAGE" >"$EVIDENCE_DIR/image-pull.log" 2>&1; then
    cat "$EVIDENCE_DIR/image-pull.log" >&2
    printf 'error: could not pull required SDK image; diagnostics: %s\n' \
      "${EVIDENCE_DIR#"$ROOT_DIR"/}/image-pull.log" >&2
    exit 1
  fi
  cat "$EVIDENCE_DIR/image-pull.log"
fi

readonly RESOLVED_IMAGE_PLATFORM="$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$SDK_IMAGE")"
if [[ "$RESOLVED_IMAGE_PLATFORM" != "$SDK_PLATFORM" ]]; then
  printf 'error: pinned image resolved to %s, expected %s\n' \
    "$RESOLVED_IMAGE_PLATFORM" "$SDK_PLATFORM" >&2
  exit 1
fi
printf 'Resolved image platform: %s\n' "$RESOLVED_IMAGE_PLATFORM"

readonly OUTER_SETUP_END_NS="$(monotonic_now_ns)"
readonly OUTER_SETUP_SECONDS="$(elapsed_seconds "$OUTER_ROUTE_START_NS" "$OUTER_SETUP_END_NS")"

API7_GATE_SECONDS=0
API7_GATE_RUN_DIR_REL=""
API7_GATE_REPORT=""
API7_GATE_REPORT_SHA256=""
if [[ $# -eq 0 ]]; then
  API7_GATE_START_NS="$(monotonic_now_ns)"
  API7_GATE_LOG="$EVIDENCE_DIR/api7-preflight.log"
  set +e
  LIBFUTURO_SOURCE_SNAPSHOT="$SOURCE_SNAPSHOT" \
    LIBFUTURO_BROWSER_CACHE_DIR="$BROWSER_CACHE_DIR" \
    "$ROOT_DIR/scripts/check-browser-package.sh" --api7-package-only 2>&1 |
    tee "$API7_GATE_LOG"
  API7_GATE_STATUS="${PIPESTATUS[0]}"
  set -e
  if (( API7_GATE_STATUS != 0 )); then
    printf 'error: API7 package feasibility gate failed (status %s); diagnostics: %s\n' \
      "$API7_GATE_STATUS" "${API7_GATE_LOG#"$ROOT_DIR"/}" >&2
    exit "$API7_GATE_STATUS"
  fi
  mapfile -t API7_ROUTE_DIRS < <(
    sed -n 's/^Run directory: //p' "$API7_GATE_LOG"
  )
  if (( ${#API7_ROUTE_DIRS[@]} != 1 )); then
    printf '%s\n' 'error: API7 preflight did not report exactly one route directory' >&2
    exit 6
  fi
  API7_GATE_RUN_DIR_REL="${API7_ROUTE_DIRS[0]}"
  if [[ ! "$API7_GATE_RUN_DIR_REL" =~ ^build/browser-package/[0-9]{8}T[0-9]{6}Z-[0-9]+$ ]]; then
    printf 'error: API7 preflight reported an unexpected route directory: %s\n' \
      "$API7_GATE_RUN_DIR_REL" >&2
    exit 6
  fi
  API7_GATE_REPORT="$ROOT_DIR/$API7_GATE_RUN_DIR_REL/evidence/consumer-report.json"
  if [[ ! -s "$API7_GATE_REPORT" ]]; then
    printf '%s\n' 'error: API7 preflight report is missing' >&2
    exit 6
  fi
  EXPECTED_RUNNER_KIND=local
  if [[ "${GITHUB_ACTIONS:-}" == true ]]; then EXPECTED_RUNNER_KIND=github-actions; fi
  validate_api7_report "$API7_GATE_REPORT" "$SOURCE_REVISION" "$SOURCE_TREE" \
    "$SOURCE_SNAPSHOT" "$SDK_IMAGE" "$EXPECTED_RUNNER_KIND"
  API7_GATE_REPORT_SHA256="$(shasum -a 256 "$API7_GATE_REPORT" | awk '{print $1}')"
  API7_GATE_END_NS="$(monotonic_now_ns)"
  API7_GATE_SECONDS="$(elapsed_seconds "$API7_GATE_START_NS" "$API7_GATE_END_NS")"
  printf 'API7 feasibility preflight: status=pass report=%s sha256=%s elapsed=%s seconds\n' \
    "${API7_GATE_REPORT#"$ROOT_DIR"/}" "$API7_GATE_REPORT_SHA256" \
    "$API7_GATE_SECONDS"
fi

set +e
docker run --rm --name "$DOCKER_CONTAINER_NAME" \
  --label 'com.libfuturo.project=libfuturo' \
  --label "com.libfuturo.task=$DOCKER_TASK_LABEL" \
  --label "com.libfuturo.stage=$DOCKER_STAGE_LABEL" \
  --label "com.libfuturo.run-id=$RUN_ID" \
  --label "com.libfuturo.parent-run=$DOCKER_PARENT_RUN_ID" \
  --platform "$SDK_PLATFORM" \
  -e LIBFUTURO_RETURN_UID="$LIBFUTURO_RETURN_UID" \
  -e LIBFUTURO_RETURN_GID="$LIBFUTURO_RETURN_GID" \
  -e LIBFUTURO_SDK_IMAGE="$SDK_IMAGE" \
  -e LIBFUTURO_SDK_PLATFORM="$SDK_PLATFORM" \
  -e LIBFUTURO_SDK_RESOLVED_PLATFORM="$RESOLVED_IMAGE_PLATFORM" \
  -e LIBFUTURO_OUTER_SETUP_SECONDS="$OUTER_SETUP_SECONDS" \
  -e LIBFUTURO_OUTER_SETUP_START_NS="$OUTER_ROUTE_START_NS" \
  -e LIBFUTURO_OUTER_SETUP_END_NS="$OUTER_SETUP_END_NS" \
  -e LIBFUTURO_API7_PREFLIGHT_STATUS="$([[ $# -eq 0 ]] && printf pass || printf not-run)" \
  -e LIBFUTURO_API7_PREFLIGHT_SECONDS="$API7_GATE_SECONDS" \
  -e LIBFUTURO_API7_REPORT_PATH="${API7_GATE_REPORT#"$ROOT_DIR"/}" \
  -e LIBFUTURO_API7_REPORT_SHA256="$API7_GATE_REPORT_SHA256" \
  -e LIBFUTURO_API7_RUN_DIR="$API7_GATE_RUN_DIR_REL" \
  -e LIBFUTURO_SDK_IMAGE_CACHE_STATUS="$SDK_IMAGE_CACHE_STATUS" \
  -e LIBFUTURO_SOURCE_REVISION="$SOURCE_REVISION" \
  -e LIBFUTURO_SOURCE_TREE="$SOURCE_TREE" \
  -e LIBFUTURO_RUNNER_OBSERVATIONS=/work/evidence/runner-observations.json \
  -e LIBFUTURO_BUILD_PACKAGE="$BUILD_PACKAGE" \
  -e LIBFUTURO_PACKAGE_ONLY="$PACKAGE_ONLY" \
  -e LIBFUTURO_BUILD_CONSUMER="$BUILD_CONSUMER" \
  -e LIBFUTURO_RUN_BROWSER="$RUN_BROWSER" \
  -e LIBFUTURO_BROWSER_FULL_SUITE="$RUN_FULL_SUITE" \
  -e LIBFUTURO_FIREFOX_FEASIBILITY_ONLY="$FIREFOX_FEASIBILITY_ONLY" \
  -e LIBFUTURO_API7_PACKAGE_ONLY="$API7_PACKAGE_ONLY" \
  -e LIBFUTURO_BROWSER_SCENARIO="$SCENARIO" \
  -e LIBFUTURO_SOURCE_SNAPSHOT="$SOURCE_SNAPSHOT" \
  -e LIBFUTURO_BROWSER_CACHE_DIR=/browser-cache \
  -e LIBFUTURO_CFT_VERSION="$CFT_VERSION" \
  -e LIBFUTURO_CFT_REVISION="$CFT_REVISION" \
  -e LIBFUTURO_CFT_ARCHIVE="$CFT_ARCHIVE" \
  -e LIBFUTURO_CFT_URL="$CFT_URL" \
  -e LIBFUTURO_CFT_SHA256="$CFT_SHA256" \
  -v "$SOURCE_DIR:/src:ro" \
  -v "$RUN_DIR:/work" \
  -v "$BROWSER_CACHE_DIR:/browser-cache" \
  -v "$APT_CACHE_DIR/lists:/var/lib/apt/lists" \
  -v "$APT_CACHE_DIR/archives:/var/cache/apt/archives" \
  -v "$APT_CACHE_CONFIG:/etc/apt/apt.conf.d/docker-clean:ro" \
  -w /src \
  "$SDK_IMAGE" \
  bash -lc '
    set -euo pipefail

    monotonic_now_ns() {
      perl -MTime::HiRes=clock_gettime,CLOCK_MONOTONIC \
        -e '"'"'printf "%.0f\n", clock_gettime(CLOCK_MONOTONIC) * 1e9'"'"'
    }

    elapsed_seconds() {
      awk -v start_ns="$1" -v end_ns="$2" \
        '"'"'BEGIN { delta = (end_ns - start_ns) / 1000000000; if (delta < 0) exit 2; printf "%.6f\n", delta }'"'"'
    }

    PACKAGE_CONFIGURE_SECONDS=0
    PACKAGE_BUILD_SECONDS=0
    PACKAGE_INSTALL_RELOCATION_SECONDS=0
    CONSUMER_CONFIGURE_SECONDS=0
    CONSUMER_BUILD_SECONDS=0
    BROWSER_SETUP_SECONDS=0
    printf "SDK image: %s\n" "$LIBFUTURO_SDK_IMAGE"
    printf "Requested platform: %s\n" "$LIBFUTURO_SDK_PLATFORM"
    printf "Container architecture: %s\n" "$(uname -m)"
    . /etc/os-release
    CONTAINER_OS_NAME="${PRETTY_NAME:-${NAME:-Linux}}"
    printf "emcc version:\n"
    emcc --version
    printf "Emscripten version: %s\n" "$(emcc --version | sed -n "1p")"
    printf "CMake version:\n"
    cmake --version | sed -n "1p"

    mapfile -t CONTRACT_TESTS < <(
      find /src/tests/browser -maxdepth 1 -type f \
        -name "*-contract.test.mjs" ! -name "host-lifecycle.tdd.test.mjs" \
        ! -name "workflow-contract.test.mjs" -print |
        LC_ALL=C sort
    )
    if (( ${#CONTRACT_TESTS[@]} == 0 )); then
      printf "%s\n" "error: no browser contract tests were discovered" >&2
      exit 2
    fi
    if [[ "$LIBFUTURO_API7_PACKAGE_ONLY" == true ]]; then
      printf "%s\n" "Running the focused API7 package/profile contract before compilation."
      node --test --test-reporter=tap /src/tests/browser/profile-contract.test.mjs
    else
      printf "Running browser qualification and %s discovered contract test file(s) before compilation.\n" \
        "${#CONTRACT_TESTS[@]}"
      node --test --test-reporter=tap \
        /src/tests/browser/qualification.test.mjs "${CONTRACT_TESTS[@]}"
      printf "%s\n" "Running browser-specific assertions from the shared workflow contract suite."
      node --test --test-reporter=tap --test-name-pattern=browser \
        /src/tests/browser/workflow-contract.test.mjs
    fi

    WEB_API_REVISION=8
    WEB_IDENTITY_TEST="$LIBFUTURO_BUILD_PACKAGE"
    if [[ "$LIBFUTURO_API7_PACKAGE_ONLY" == true ]]; then
      WEB_API_REVISION=7
      WEB_IDENTITY_TEST=false
    fi

    CONFIGURE_PACKAGE_FLAGS=()
    if [[ "$LIBFUTURO_BUILD_PACKAGE" == true ]]; then
      CONFIGURE_PACKAGE_FLAGS+=(
        -DCMAKE_INSTALL_PREFIX=/work/stage
        -DLIBFUTURO_WEB_TEST_PREFIX=/work/relocated
      )
    fi
    PACKAGE_CONFIGURE_START_NS="$(monotonic_now_ns)"
    emcmake cmake -S /src -B /work/build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
      -DBUILD_TESTING=ON \
      -DFETCHCONTENT_QUIET=OFF \
      -DLIBFUTURO_BUILD_WEB=ON \
      -DLIBFUTURO_ENABLE_MUHTARI=ON \
      "-DLIBFUTURO_MUHTARI_API_REVISION=$WEB_API_REVISION" \
      "-DLIBFUTURO_WEB_TEST_IDENTITY=$WEB_IDENTITY_TEST" \
      "-DLIBFUTURO_WEB_SDK_IMAGE=$LIBFUTURO_SDK_IMAGE" \
      "-DLIBFUTURO_WEB_SDK_PLATFORM=$LIBFUTURO_SDK_PLATFORM" \
      "-DLIBFUTURO_WEB_SOURCE_REVISION=$LIBFUTURO_SOURCE_REVISION" \
      "${CONFIGURE_PACKAGE_FLAGS[@]}"
    PACKAGE_CONFIGURE_END_NS="$(monotonic_now_ns)"
    PACKAGE_CONFIGURE_SECONDS="$(elapsed_seconds "$PACKAGE_CONFIGURE_START_NS" "$PACKAGE_CONFIGURE_END_NS")"

    printf "\nEffective CMake compiler and flags:\n"
    grep -E "^(CMAKE_C_COMPILER:FILEPATH|CMAKE_C_COMPILER:STRING|CMAKE_C_FLAGS(:|_)|CMAKE_EXE_LINKER_FLAGS(:|_)|CMAKE_STATIC_LINKER_FLAGS(:|_)|CMAKE_SYSTEM_NAME:|CMAKE_SYSTEM_PROCESSOR:)" /work/build/CMakeCache.txt || true
    printf "\nActual selected source compile commands:\n"
    grep -n -A 4 -E "src/(synthetic|muhtari_adapter)\\.c|muhtari-src/.*/src/.*\\.c" /work/build/compile_commands.json

    PACKAGE_BUILD_START_NS="$(monotonic_now_ns)"
    cmake --build /work/build --target libfuturo_web --verbose
    PACKAGE_BUILD_END_NS="$(monotonic_now_ns)"
    PACKAGE_BUILD_SECONDS="$(elapsed_seconds "$PACKAGE_BUILD_START_NS" "$PACKAGE_BUILD_END_NS")"

    test -s /work/build/libfuturo-web.a
    find /work/build/CMakeFiles/libfuturo_web.dir -type f \
      -name "*muhtari_adapter.c.o" -print -quit | grep -q .
    grep -Fq "/src/src/muhtari_adapter.c" /work/build/compile_commands.json
    if ! grep -Eq "muhtari-src/.*/src/[^\"]+\\.c" /work/build/compile_commands.json; then
      printf "%s\n" "error: the selected Muhtari source has no actual compiler entry" >&2
      exit 3
    fi

    ctest --test-dir /work/build -R "^web_package_graph$" --output-on-failure

    if [[ "$LIBFUTURO_BUILD_PACKAGE" == true ]]; then
      PACKAGE_INSTALL_START_NS="$(monotonic_now_ns)"
      if [[ "$LIBFUTURO_API7_PACKAGE_ONLY" != true ]]; then
        cmake --build /work/build --target web_snapshot_identity_probe --verbose
        ctest --test-dir /work/build -R "^web_snapshot_cross_runtime_identity$" --output-on-failure
      fi
      cmake --install /work/build --prefix /work/stage
      test -s /work/stage/lib/libfuturo-web.a
      test -s /work/stage/lib/libmuhtari.a
      test -f /work/stage/lib/cmake/libfuturo-web/libfuturo_webConfig.cmake
      test -f /work/stage/lib/cmake/muhtari/muhtariConfig.cmake
      if find /work/stage -iname "*nesturbator*" -print -quit | grep -q .; then
        printf "%s\n" "error: browser staging prefix contains a Nesturbator artifact" >&2
        exit 4
      fi
      mv /work/stage /work/relocated
      ctest --test-dir /work/build -R "^web_package_export$" --output-on-failure
      PACKAGE_INSTALL_END_NS="$(monotonic_now_ns)"
      PACKAGE_INSTALL_RELOCATION_SECONDS="$(elapsed_seconds "$PACKAGE_INSTALL_START_NS" "$PACKAGE_INSTALL_END_NS")"
    fi

    if [[ "$LIBFUTURO_API7_PACKAGE_ONLY" == true ]]; then
      mkdir -p /work/consumer-source/api7-web-consumer
      cp /src/tests/installed-consumer/api7-web-consumer/CMakeLists.txt \
        /work/consumer-source/api7-web-consumer/CMakeLists.txt
      cp /src/tests/installed-consumer/muhtari_api7_web_consumer.c \
        /work/consumer-source/muhtari_api7_web_consumer.c
      cp /src/tests/installed-consumer/muhtari_web_fixture.h \
        /work/consumer-source/muhtari_web_fixture.h
      cp /src/tests/installed-consumer/muhtari_fixture.h \
        /work/consumer-source/muhtari_fixture.h
      cp /src/tests/installed-consumer/muhtari_two_button_fixture.h \
        /work/consumer-source/muhtari_two_button_fixture.h
      cp /src/tests/installed-consumer/muhtari_reset_fixture.h \
        /work/consumer-source/muhtari_reset_fixture.h
      cp /src/tests/installed-consumer/muhtari_select_fixture.h \
        /work/consumer-source/muhtari_select_fixture.h
      cp /src/tests/installed-consumer/muhtari_select_oracle.h \
        /work/consumer-source/muhtari_select_oracle.h
      cp /src/tests/installed-consumer/muhtari_oracle.h \
        /work/consumer-source/muhtari_oracle.h
      printf "{\"package_configure\":%s,\"package_build\":%s,\"package_install_relocation\":%s}\\n" \
        "$PACKAGE_CONFIGURE_SECONDS" "$PACKAGE_BUILD_SECONDS" \
        "$PACKAGE_INSTALL_RELOCATION_SECONDS" \
        > /work/evidence/api7-package-timings.json
      chown -R "$LIBFUTURO_RETURN_UID:$LIBFUTURO_RETURN_GID" \
        /work/consumer-source /work/relocated /work/evidence
      printf "%s\n" "API7 package build and relocation: prepared for isolated consumer"
      exit 0
    fi

    if [[ "$LIBFUTURO_BUILD_CONSUMER" == true ]]; then
      HOST_SAVES_FIXTURE_SOURCE=/work/build/_deps/muhtari-src/tests/diag/battery.a78
      HOST_SAVES_FIXTURE_MANIFEST=/work/build/_deps/muhtari-src/tests/roms/manifest.txt
      HOST_SAVES_FIXTURE_STAGED=/work/host-saves-fixture.a78
      HOST_SAVES_FIXTURE_CORE_REVISION=$(git -C /work/build/_deps/muhtari-src rev-parse HEAD)
      HOST_SAVES_FIXTURE_BYTES=$(wc -c < "$HOST_SAVES_FIXTURE_SOURCE" | tr -d "[:space:]")
      HOST_SAVES_FIXTURE_SHA256=$(sha256sum "$HOST_SAVES_FIXTURE_SOURCE" | cut -d " " -f 1)
      if [[ "$HOST_SAVES_FIXTURE_CORE_REVISION" != 363b2e338f69ad7a71c4c7df93f76eea6e6fed0a ||
            "$HOST_SAVES_FIXTURE_BYTES" != 16512 ||
            "$HOST_SAVES_FIXTURE_SHA256" != 10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4 ]]; then
        printf "error: pinned Muhtari battery fixture identity mismatch (core=%s bytes=%s sha256=%s)\\n" \
          "$HOST_SAVES_FIXTURE_CORE_REVISION" "$HOST_SAVES_FIXTURE_BYTES" \
          "$HOST_SAVES_FIXTURE_SHA256" >&2
        exit 6
      fi
      if ! awk -F "\t" "\$1 == \"tests/diag/battery.a78\" && \$2 == \"this-repo\" && \$3 == \"4642ded6d026f456acf798a43efb081b76987018\" && \$4 == \"MIT\" && \$5 == \"10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4\" && \$6 == \"-\" { found = 1 } END { exit !found }" "$HOST_SAVES_FIXTURE_MANIFEST"; then
        printf "%s\\n" "error: pinned Muhtari battery fixture manifest does not confirm its path, source, license, and digest" >&2
        exit 6
      fi
      cp "$HOST_SAVES_FIXTURE_SOURCE" "$HOST_SAVES_FIXTURE_STAGED"
      printf "Verified browser save fixture: core=%s path=tests/diag/battery.a78 manifest=tests/roms/manifest.txt fixture_source=4642ded6d026f456acf798a43efb081b76987018 bytes=%s sha256=%s license=MIT\\n" \
        "$HOST_SAVES_FIXTURE_CORE_REVISION" "$HOST_SAVES_FIXTURE_BYTES" \
        "$HOST_SAVES_FIXTURE_SHA256"
    fi

    if [[ "$LIBFUTURO_BUILD_CONSUMER" == true ]]; then
      cp -R /src/tests/web-consumer /work/consumer-source
      # The browser host calls the exported C API after main returns, so keep
      # the runtime alive in this isolated consumer build used by the route.
      sed -i "s/\"-sEXIT_RUNTIME=1\"/\"-sEXIT_RUNTIME=0\"/" /work/consumer-source/CMakeLists.txt
      if grep -Fq -- -sEXIT_RUNTIME=1 /work/consumer-source/CMakeLists.txt ||
         ! grep -Fq -- -sEXIT_RUNTIME=0 /work/consumer-source/CMakeLists.txt; then
        printf "%s\\n" "error: browser consumer must keep the Emscripten runtime alive after main" >&2
        exit 6
      fi
      cp /src/tests/installed-consumer/muhtari_fixture.h /work/consumer-source/muhtari_fixture.h
      cp /src/tests/installed-consumer/muhtari_oracle.h /work/consumer-source/muhtari_oracle.h
      cp /src/tests/installed-consumer/muhtari_pal_oracle.h /work/consumer-source/muhtari_pal_oracle.h
      mkdir -p /work/installed-macos-host
      cp /src/src/macos-host/MUHTARI-PALETTE-NOTICES.md /work/installed-macos-host/MUHTARI-PALETTE-NOTICES.md
      rm -rf /work/build
      test ! -e /work/build
      test ! -e /work/stage
      test -d /work/relocated

      CONSUMER_CONFIGURE_START_NS="$(monotonic_now_ns)"
      emcmake cmake -S /work/consumer-source -B /work/consumer-build \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
        -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
        -DEXPECTED_INSTALL_PREFIX=/work/relocated \
        -DEXPECTED_MUHTARI_VERSION=0.12.0 \
        -DEXPECTED_MUHTARI_API_REVISION=8 \
        -DEXPECTED_MUHTARI_SOURCE_REVISION=363b2e338f69ad7a71c4c7df93f76eea6e6fed0a \
        "-DEXPECTED_LIBFUTURO_SOURCE_REVISION=$LIBFUTURO_SOURCE_REVISION" \
        -DEXPECTED_PROFILE_ID=muhtari-ntsc-v2 \
        -DEXPECTED_CONFIGURATION_ID=muhtari-ntsc-battery-diagnostic \
        "-DEXPECTED_SDK_IMAGE=$LIBFUTURO_SDK_IMAGE" \
        "-DEXPECTED_SDK_PLATFORM=$LIBFUTURO_SDK_PLATFORM" \
        -DEXPECTED_FIXTURE_SHA256=136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e
      CONSUMER_CONFIGURE_END_NS="$(monotonic_now_ns)"
      CONSUMER_CONFIGURE_SECONDS="$(elapsed_seconds "$CONSUMER_CONFIGURE_START_NS" "$CONSUMER_CONFIGURE_END_NS")"
      CONSUMER_BUILD_START_NS="$(monotonic_now_ns)"
      cmake --build /work/consumer-build --target libfuturo_web_consumer --verbose
      CONSUMER_BUILD_END_NS="$(monotonic_now_ns)"
      CONSUMER_BUILD_SECONDS="$(elapsed_seconds "$CONSUMER_BUILD_START_NS" "$CONSUMER_BUILD_END_NS")"

      cp /work/host-saves-fixture.a78 /work/consumer-build/artifacts/host-saves-fixture.a78
      test "$(wc -c < /work/consumer-build/artifacts/host-saves-fixture.a78 | tr -d "[:space:]" )" = 16512
      test "$(sha256sum /work/consumer-build/artifacts/host-saves-fixture.a78 | cut -d " " -f 1)" = \
        10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4

      test -s /work/consumer-build/artifacts/consumer.js
      test -s /work/consumer-build/artifacts/consumer.wasm
      test -s /work/consumer-build/artifacts/consumer.html
      test -s /work/consumer-build/artifacts/consumer-host.js
      test -s /work/consumer-build/artifacts/MUHTARI-PALETTE-NOTICES.md
      node -e "\
        const fs = require(\"node:fs\");\
        const entries = JSON.parse(fs.readFileSync(\"/work/consumer-build/compile_commands.json\", \"utf8\"));\
        if (!entries.length) throw new Error(\"consumer compile database is empty\");\
        for (const entry of entries) {\
          if (entry.command.includes(\"/src/\") || entry.command.includes(\"/work/build/\") || entry.command.includes(\"/work/stage/\")) throw new Error(\"consumer compile consulted an unavailable source/build/staging path\");\
        }\
        const command = entries.map(entry => entry.command).join(String.fromCharCode(32));\
        if (!command.includes(\"/work/relocated/include\")) throw new Error(\"consumer did not use the relocated public headers\");\
        console.log(\"consumer_compile_paths: checkout=absent build=absent staging=absent relocated-headers=pass\");\
      "
      LINK_COMMAND=$(cat /work/consumer-build/CMakeFiles/libfuturo_web_consumer.dir/link.txt)
      if [[ "$LINK_COMMAND" == *"/src/"* ||
            "$LINK_COMMAND" == *"/work/build/"* ||
            "$LINK_COMMAND" == *"/work/stage/"* ]]; then
        printf "%s\n" "error: consumer link consulted an unavailable source/build/staging path" >&2
        exit 6
      fi
      if [[ "$LINK_COMMAND" != *"/work/relocated/lib/libfuturo-web.a"* ||
            "$LINK_COMMAND" != *"/work/relocated/lib/libmuhtari.a"* ]]; then
        printf "%s\n" "error: consumer link did not resolve both colocated installed archives" >&2
        exit 6
      fi

      LIBFUTURO_WEB_BUILD_ID=$(sed -nE "s/^set\\(libfuturo_web_BUILD_ID \\\"([^\\\"]+)\\\"\\)$/\\1/p" \
        /work/relocated/lib/cmake/libfuturo-web/libfuturo_webConfig.cmake)
      test -n "$LIBFUTURO_WEB_BUILD_ID"
      WEB_ARCHIVE_SHA256=$(sha256sum /work/relocated/lib/libfuturo-web.a | cut -d " " -f 1)
      MUHTARI_ARCHIVE_SHA256=$(sha256sum /work/relocated/lib/libmuhtari.a | cut -d " " -f 1)
      CONSUMER_JS_SHA256=$(sha256sum /work/consumer-build/artifacts/consumer.js | cut -d " " -f 1)
      CONSUMER_HOST_SHA256=$(sha256sum /work/consumer-build/artifacts/consumer-host.js | cut -d " " -f 1)
      CONSUMER_WASM_SHA256=$(sha256sum /work/consumer-build/artifacts/consumer.wasm | cut -d " " -f 1)
      BATTERY_SAVES_SHA256=$(sha256sum /src/tests/web-consumer/battery-saves.js | cut -d " " -f 1)
      EMCC_VERSION=$(emcc --version | sed -n "1p")
      CONTAINER_ARCH=$(uname -m)
      CONTAINER_OS_NAME=${CONTAINER_OS_NAME}
      export LIBFUTURO_WEB_BUILD_ID WEB_ARCHIVE_SHA256 MUHTARI_ARCHIVE_SHA256 \
        CONSUMER_JS_SHA256 CONSUMER_HOST_SHA256 CONSUMER_WASM_SHA256 BATTERY_SAVES_SHA256 EMCC_VERSION CONTAINER_ARCH CONTAINER_OS_NAME \
        HOST_SAVES_FIXTURE_BYTES HOST_SAVES_FIXTURE_SHA256 HOST_SAVES_FIXTURE_CORE_REVISION
      export LIBFUTURO_TIMING_PACKAGE_CONFIGURE_SECONDS="$PACKAGE_CONFIGURE_SECONDS" \
        LIBFUTURO_TIMING_PACKAGE_BUILD_SECONDS="$PACKAGE_BUILD_SECONDS" \
        LIBFUTURO_TIMING_PACKAGE_INSTALL_RELOCATION_SECONDS="$PACKAGE_INSTALL_RELOCATION_SECONDS" \
        LIBFUTURO_TIMING_CONSUMER_CONFIGURE_SECONDS="$CONSUMER_CONFIGURE_SECONDS" \
        LIBFUTURO_TIMING_CONSUMER_BUILD_SECONDS="$CONSUMER_BUILD_SECONDS" \
        LIBFUTURO_TIMING_PACKAGE_CONFIGURE_START_NS="$PACKAGE_CONFIGURE_START_NS" \
        LIBFUTURO_TIMING_PACKAGE_CONFIGURE_END_NS="$PACKAGE_CONFIGURE_END_NS" \
        LIBFUTURO_TIMING_PACKAGE_BUILD_START_NS="$PACKAGE_BUILD_START_NS" \
        LIBFUTURO_TIMING_PACKAGE_BUILD_END_NS="$PACKAGE_BUILD_END_NS" \
        LIBFUTURO_TIMING_PACKAGE_INSTALL_START_NS="$PACKAGE_INSTALL_START_NS" \
        LIBFUTURO_TIMING_PACKAGE_INSTALL_END_NS="$PACKAGE_INSTALL_END_NS" \
        LIBFUTURO_TIMING_CONSUMER_CONFIGURE_START_NS="$CONSUMER_CONFIGURE_START_NS" \
        LIBFUTURO_TIMING_CONSUMER_CONFIGURE_END_NS="$CONSUMER_CONFIGURE_END_NS" \
        LIBFUTURO_TIMING_CONSUMER_BUILD_START_NS="$CONSUMER_BUILD_START_NS" \
        LIBFUTURO_TIMING_CONSUMER_BUILD_END_NS="$CONSUMER_BUILD_END_NS"
      cp /work/consumer-build/CMakeFiles/libfuturo_web_consumer.dir/link.txt /work/evidence/generated-link-command.txt
      node --input-type=module -e "\
        const { readFileSync, writeFileSync } = await import(\"node:fs\");\
        const { parseGeneratedLinkCommand } = await import(\"file:///src/tests/browser/qualification.mjs\");\
        const observations = JSON.parse(readFileSync(process.env.LIBFUTURO_RUNNER_OBSERVATIONS, \"utf8\"));\
        const linkCommand = parseGeneratedLinkCommand(readFileSync(\"/work/evidence/generated-link-command.txt\", \"utf8\"), { buildDirectory: \"/work/consumer-build\", relocatedPrefix: \"/work/relocated\" });\
        const report = {\
          schema_version: 2, status: \"consumer-build-pass\",\
          source_commit: process.env.LIBFUTURO_SOURCE_REVISION,\
          source_tree: process.env.LIBFUTURO_SOURCE_TREE,\
          source_snapshot_kind: process.env.LIBFUTURO_SOURCE_SNAPSHOT,\
          outer_runner: observations.outer_runner, docker_daemon: observations.docker_daemon,\
          container: { os_name: process.env.CONTAINER_OS_NAME, architecture: process.env.CONTAINER_ARCH, node_version: process.version, node_platform: process.platform, node_architecture: process.arch, node_versions: process.versions },\
          timings: {\
            schema_version: 1, finalized: false,\
            clock_domains: { outer: \"host CLOCK_MONOTONIC via Perl Time::HiRes\", container: \"SDK container CLOCK_MONOTONIC via Perl Time::HiRes\", scenarios: \"Node qualification-process performance.now()\" },\
            stage_clock_domains: { outer_setup_image_acquisition: \"outer\", docker_run: \"outer\", package_configure: \"container\", package_build: \"container\", package_install_relocation: \"container\", consumer_configure: \"container\", consumer_build: \"container\", browser_setup: \"container\", scenario_execution: \"scenarios\", scenarios: \"scenarios\", total: \"outer\" },\
            durations_seconds: { outer_setup_image_acquisition: Number(process.env.LIBFUTURO_OUTER_SETUP_SECONDS), package_configure: Number(process.env.LIBFUTURO_TIMING_PACKAGE_CONFIGURE_SECONDS), package_build: Number(process.env.LIBFUTURO_TIMING_PACKAGE_BUILD_SECONDS), package_install_relocation: Number(process.env.LIBFUTURO_TIMING_PACKAGE_INSTALL_RELOCATION_SECONDS), consumer_configure: Number(process.env.LIBFUTURO_TIMING_CONSUMER_CONFIGURE_SECONDS), consumer_build: Number(process.env.LIBFUTURO_TIMING_CONSUMER_BUILD_SECONDS), browser_setup: null, scenario_execution: null, scenarios: {}, docker_run: null, total: null },\
            intervals: { outer_setup_image_acquisition: { start: Number(process.env.LIBFUTURO_OUTER_SETUP_START_NS), end: Number(process.env.LIBFUTURO_OUTER_SETUP_END_NS), unit: \"nanoseconds\" }, docker_run: null, total: null, package_configure: { start: Number(process.env.LIBFUTURO_TIMING_PACKAGE_CONFIGURE_START_NS), end: Number(process.env.LIBFUTURO_TIMING_PACKAGE_CONFIGURE_END_NS), unit: \"nanoseconds\" }, package_build: { start: Number(process.env.LIBFUTURO_TIMING_PACKAGE_BUILD_START_NS), end: Number(process.env.LIBFUTURO_TIMING_PACKAGE_BUILD_END_NS), unit: \"nanoseconds\" }, package_install_relocation: { start: Number(process.env.LIBFUTURO_TIMING_PACKAGE_INSTALL_START_NS), end: Number(process.env.LIBFUTURO_TIMING_PACKAGE_INSTALL_END_NS), unit: \"nanoseconds\" }, consumer_configure: { start: Number(process.env.LIBFUTURO_TIMING_CONSUMER_CONFIGURE_START_NS), end: Number(process.env.LIBFUTURO_TIMING_CONSUMER_CONFIGURE_END_NS), unit: \"nanoseconds\" }, consumer_build: { start: Number(process.env.LIBFUTURO_TIMING_CONSUMER_BUILD_START_NS), end: Number(process.env.LIBFUTURO_TIMING_CONSUMER_BUILD_END_NS), unit: \"nanoseconds\" }, browser_setup: null, scenarios: {} },\
            cache_observations: { sdk_image: process.env.LIBFUTURO_SDK_IMAGE_CACHE_STATUS, browser_archive: \"not-observed\", apt_packages: \"not-claimed-unverified\" },\
            queue: { status: \"not-available-locally\", seconds: null, source: \"hosted GitHub Actions run/job records only (Plan 03-05)\" },\
            nesting: { total_includes: [\"outer_setup_image_acquisition\", \"docker_run\"], docker_run_contains: [\"package_configure\", \"package_build\", \"package_install_relocation\", \"consumer_configure\", \"consumer_build\", \"browser_setup\", \"scenario_execution\"], scenario_execution: \"sum-of-serial-scenario-intervals\", warning: \"container and scenario stage durations are nested inside docker_run; do not add them to total\" }\
          },\

          package: { target: \"libfuturo::web\", core: \"muhtari\", core_version: \"0.12.0\", core_source_revision: \"363b2e338f69ad7a71c4c7df93f76eea6e6fed0a\", api_revision: 8, abi_revision: 1, behavior_revision: 6, profile: \"muhtari-ntsc-v2\", configuration: \"muhtari-ntsc-battery-diagnostic\", profile_configurations: [{ profile: \"muhtari-ntsc-v2\", configuration: \"muhtari-ntsc-battery-diagnostic\" }, { profile: \"muhtari-pal-v1\", configuration: \"muhtari-pal-joystick-default\" }], libfuturo_build_id: process.env.LIBFUTURO_WEB_BUILD_ID, archive_sha256: process.env.WEB_ARCHIVE_SHA256, core_archive_sha256: process.env.MUHTARI_ARCHIVE_SHA256 },\
          fixture_metadata: { id: \"generated-muhtari-a78-api8-v1\", bytes: 16512, sha256: \"136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e\", loaded_by_consumer_build: false },\
          save_fixture_metadata: { id: \"muhtari-battery-diagnostic-a78-v1\", source_path: \"tests/diag/battery.a78\", manifest_path: \"tests/roms/manifest.txt\", bytes: Number(process.env.HOST_SAVES_FIXTURE_BYTES), sha256: process.env.HOST_SAVES_FIXTURE_SHA256, fixture_source_commit: \"4642ded6d026f456acf798a43efb081b76987018\", core_source_revision: process.env.HOST_SAVES_FIXTURE_CORE_REVISION, license: \"MIT\", loaded_by_consumer_build: false },\
          sdk: { image: process.env.LIBFUTURO_SDK_IMAGE, requested_platform: process.env.LIBFUTURO_SDK_PLATFORM, resolved_platform: process.env.LIBFUTURO_SDK_RESOLVED_PLATFORM, container_architecture: process.env.CONTAINER_ARCH, compiler: process.env.EMCC_VERSION },\
          consumer: { source: \"public-header-only\", target: \"libfuturo_web_consumer\", javascript_sha256: process.env.CONSUMER_JS_SHA256, host_controller_sha256: process.env.CONSUMER_HOST_SHA256, wasm_sha256: process.env.CONSUMER_WASM_SHA256, battery_saves_sha256: process.env.BATTERY_SAVES_SHA256, link_command: linkCommand, positive_identity: \"built-not-yet-run\", mismatch_before_load: \"built-not-yet-run\" },\
          browser: { status: \"not-run-in-consumer-only-mode\", runtime_packages_classification: \"installed-unpinned\", runtime_packages: [] }\
        };\
        writeFileSync(\"/work/evidence/consumer-report.json\", JSON.stringify(report, null, 2) + \"\\n\", { mode: 0o600 });\
      "
      printf "Relocated consumer: profile=muhtari-ntsc-v2 api=8 behavior=6 js=%s wasm=%s\\n" \
        "$CONSUMER_JS_SHA256" "$CONSUMER_WASM_SHA256"

      if [[ "$LIBFUTURO_RUN_BROWSER" == true ]]; then
        if [[ "$LIBFUTURO_FIREFOX_FEASIBILITY_ONLY" == true ]]; then
          printf "Firefox feasibility gate: Firefox 160.0 / geckodriver 0.37.1; one attempt; no retries\\n"
          bash /src/scripts/check-browser-firefox-feasibility.sh
        else
        printf "Official browser artifact: Chrome for Testing headless shell %s (%s)\\n" \
          "$LIBFUTURO_CFT_VERSION" "$LIBFUTURO_CFT_ARCHIVE"
        BROWSER_START_SECONDS=$(date +%s)
        BROWSER_SETUP_START_NS="$(monotonic_now_ns)"
        CHROME_ARCHIVE="$LIBFUTURO_BROWSER_CACHE_DIR/chrome-headless-shell-linux64-${LIBFUTURO_CFT_VERSION}.zip"
        CHROME_DOWNLOAD=/work/evidence/chrome-headless-shell-linux64.download.zip
        CHROME_ROOT=/work/chrome
        CFT_CACHE_STATUS=downloaded
        CFT_DOWNLOAD_START_SECONDS=$(date +%s)
        if [[ -s "$CHROME_ARCHIVE" ]]; then
          CACHED_CFT_SHA256=$(sha256sum "$CHROME_ARCHIVE" | cut -d " " -f 1)
          if [[ "$CACHED_CFT_SHA256" == "$LIBFUTURO_CFT_SHA256" ]]; then
            CFT_CACHE_STATUS=verified-hit
            printf "Reused cached official browser archive after SHA-256 verification.\\n"
          else
            printf "Cached official browser archive failed SHA-256; downloading the pinned artifact.\\n"
            rm -f "$CHROME_ARCHIVE"
          fi
        fi
        if [[ ! -s "$CHROME_ARCHIVE" ]]; then
          if ! curl --fail --location --retry 0 --max-time 300 \
              "$LIBFUTURO_CFT_URL" --output "$CHROME_DOWNLOAD"; then
            printf "%s\\n" "error: could not fetch the pinned official browser artifact" >&2
            exit 7
          fi
          DOWNLOADED_CFT_SHA256=$(sha256sum "$CHROME_DOWNLOAD" | cut -d " " -f 1)
          if [[ "$DOWNLOADED_CFT_SHA256" != "$LIBFUTURO_CFT_SHA256" ]]; then
            printf "error: official browser archive SHA-256 was %s, expected %s\\n" \
              "$DOWNLOADED_CFT_SHA256" "$LIBFUTURO_CFT_SHA256" >&2
            exit 7
          fi
          CHROME_ARCHIVE_TMP=$(mktemp "$CHROME_ARCHIVE.tmp.XXXXXX")
          cp "$CHROME_DOWNLOAD" "$CHROME_ARCHIVE_TMP"
          mv -f "$CHROME_ARCHIVE_TMP" "$CHROME_ARCHIVE"
        fi
        ACTUAL_CFT_SHA256=$(sha256sum "$CHROME_ARCHIVE" | cut -d " " -f 1)
        if [[ "$ACTUAL_CFT_SHA256" != "$LIBFUTURO_CFT_SHA256" ]]; then
          printf "error: official browser archive SHA-256 was %s, expected %s\\n" \
            "$ACTUAL_CFT_SHA256" "$LIBFUTURO_CFT_SHA256" >&2
          exit 7
        fi
        printf "Verified official browser archive SHA-256: %s\\n" "$ACTUAL_CFT_SHA256"
        CFT_DOWNLOAD_END_SECONDS=$(date +%s)
        printf "Pinned browser archive acquisition elapsed: %s seconds\\n" \
          "$((CFT_DOWNLOAD_END_SECONDS - CFT_DOWNLOAD_START_SECONDS))"

        dpkg-query -W --showformat="\${binary:Package}=\${Version}\\n" | LC_ALL=C sort \
          > /work/evidence/browser-runtime-packages-before.txt
        APT_SOURCES=/etc/apt/sources.list.d/ubuntu.sources
        if [[ ! -f "$APT_SOURCES" ]]; then
          printf "%s\\n" "error: the pinned SDK image no longer has its expected Ubuntu deb822 sources" >&2
          exit 7
        fi
        mkdir -p /var/lib/apt/lists/partial /var/cache/apt/archives/partial
        chmod 1777 /var/lib/apt/lists/partial /var/cache/apt/archives/partial
        sed -i \
          -e "s#http://archive.ubuntu.com/#https://archive.ubuntu.com/#g" \
          -e "s#http://security.ubuntu.com/#https://security.ubuntu.com/#g" \
          "$APT_SOURCES"
        if ! grep -Fq "URIs: https://archive.ubuntu.com/ubuntu/" "$APT_SOURCES" ||
           ! grep -Fq "URIs: https://security.ubuntu.com/ubuntu/" "$APT_SOURCES"; then
          printf "%s\\n" "error: could not switch the pinned Ubuntu sources to HTTPS" >&2
          exit 7
        fi
        APT_UPDATE_START_SECONDS=$(date +%s)
        timeout 300s apt-get update -qq -o Acquire::ForceIPv4=true
        APT_UPDATE_END_SECONDS=$(date +%s)
        printf "Pinned browser apt index update elapsed: %s seconds\\n" \
          "$((APT_UPDATE_END_SECONDS - APT_UPDATE_START_SECONDS))"
        APT_INSTALL_START_SECONDS=$(date +%s)
        timeout 300s env DEBIAN_FRONTEND=noninteractive apt-get install \
          -o Acquire::ForceIPv4=true -o APT::Keep-Downloaded-Packages=true \
          -y --no-install-recommends \
          libglib2.0-0t64 \
          libatk1.0-0t64 \
          libatk-bridge2.0-0t64 \
          libatspi2.0-0t64 \
          libdbus-1-3 \
          libgbm1 \
          libx11-6 \
          libxcomposite1 \
          libxdamage1 \
          libxext6 \
          libxfixes3 \
          libxrandr2 \
          libxcb1 \
          libxkbcommon0 \
          libasound2t64 \
          fontconfig \
          fonts-liberation
        APT_INSTALL_END_SECONDS=$(date +%s)
        printf "Pinned browser runtime package install elapsed: %s seconds\\n" \
          "$((APT_INSTALL_END_SECONDS - APT_INSTALL_START_SECONDS))"
        dpkg-query -W --showformat="\${binary:Package}=\${Version}\\n" | LC_ALL=C sort \
          > /work/evidence/browser-runtime-packages-after.txt
        cp /work/evidence/browser-runtime-packages-after.txt /work/evidence/browser-runtime-packages.txt
        printf "\\nFull resolved SDK container package inventory (installed and unpinned):\\n"
        cat /work/evidence/browser-runtime-packages.txt
        mkdir -p "$CHROME_ROOT"
        timeout 60s unzip -q "$CHROME_ARCHIVE" -d "$CHROME_ROOT"
        CHROME_BINARY="$CHROME_ROOT/chrome-headless-shell-linux64/chrome-headless-shell"
        if ldd "$CHROME_BINARY" | grep -q "not found"; then
          printf "%s\\n" "error: the pinned browser has unresolved runtime libraries" >&2
          exit 7
        fi
        CHROME_VERSION_OUTPUT=$("$CHROME_BINARY" --version)
        if [[ "$CHROME_VERSION_OUTPUT" != *"$LIBFUTURO_CFT_VERSION"* ]]; then
          printf "error: browser binary reported %s, expected %s\\n" \
            "$CHROME_VERSION_OUTPUT" "$LIBFUTURO_CFT_VERSION" >&2
          exit 7
        fi
        printf "Verified browser binary: %s\\n" "$CHROME_VERSION_OUTPUT"
        node --input-type=module -e "\
          import { readFileSync, writeFileSync } from \"node:fs\";\
          const reportPath = \"/work/evidence/consumer-report.json\";\
          const report = JSON.parse(readFileSync(reportPath, \"utf8\"));\
          report.browser = { status: \"browser-setup-pass\", version: process.env.LIBFUTURO_CFT_VERSION, archive_sha256: process.env.LIBFUTURO_CFT_SHA256, release_revision: process.env.LIBFUTURO_CFT_REVISION, requested_platform: process.env.LIBFUTURO_SDK_PLATFORM, runtime_packages_classification: \"installed-unpinned\", runtime_packages: readFileSync(\"/work/evidence/browser-runtime-packages.txt\", \"utf8\").trimEnd().split(\"\\n\") };\
          writeFileSync(reportPath, JSON.stringify(report, null, 2) + \"\\n\", { mode: 0o600 });\
        "
        BROWSER_SETUP_END_NS="$(monotonic_now_ns)"
        BROWSER_SETUP_SECONDS="$(elapsed_seconds "$BROWSER_SETUP_START_NS" "$BROWSER_SETUP_END_NS")"
        export LIBFUTURO_TIMING_BROWSER_SETUP_SECONDS="$BROWSER_SETUP_SECONDS"
        export LIBFUTURO_TIMING_BROWSER_SETUP_START_NS="$BROWSER_SETUP_START_NS" \
          LIBFUTURO_TIMING_BROWSER_SETUP_END_NS="$BROWSER_SETUP_END_NS" \
          LIBFUTURO_BROWSER_ARCHIVE_CACHE_STATUS="$CFT_CACHE_STATUS"
        node -e "const fs=require(\"node:fs\"); const p=\"/work/evidence/consumer-report.json\"; const r=JSON.parse(fs.readFileSync(p,\"utf8\")); r.timings.durations_seconds.browser_setup=Number(process.env.LIBFUTURO_TIMING_BROWSER_SETUP_SECONDS); r.timings.intervals.browser_setup={start:Number(process.env.LIBFUTURO_TIMING_BROWSER_SETUP_START_NS),end:Number(process.env.LIBFUTURO_TIMING_BROWSER_SETUP_END_NS),unit:\"nanoseconds\"}; r.timings.cache_observations.browser_archive=process.env.LIBFUTURO_BROWSER_ARCHIVE_CACHE_STATUS; fs.writeFileSync(p,JSON.stringify(r,null,2)+\"\\n\",{mode:0o600});"
        export LIBFUTURO_BROWSER_BINARY="$CHROME_BINARY"
        export LIBFUTURO_BROWSER_VERSION="$LIBFUTURO_CFT_VERSION"
        export LIBFUTURO_BROWSER_ARCHIVE="$CHROME_ARCHIVE"
        export LIBFUTURO_BROWSER_ARCHIVE_SHA256="$LIBFUTURO_CFT_SHA256"
        export LIBFUTURO_BROWSER_RUNTIME_PACKAGES=/work/evidence/browser-runtime-packages.txt
        export LIBFUTURO_CONSUMER_DIR=/work/consumer-build/artifacts
        export LIBFUTURO_CONSUMER_REPORT=/work/evidence/consumer-report.json
            export LIBFUTURO_HOST_SAVES_FIXTURE=/work/consumer-build/artifacts/host-saves-fixture.a78
        export LIBFUTURO_SDK_IMAGE
        export LIBFUTURO_SDK_PLATFORM
        export LIBFUTURO_SOURCE_REVISION
        export LIBFUTURO_BROWSER_SCENARIO
        if [[ "$LIBFUTURO_BROWSER_FULL_SUITE" == true ]]; then
          export LIBFUTURO_BROWSER_QUALIFICATION_REPORT=/work/evidence/browser-qualification.json
          export LIBFUTURO_BROWSER_QUALIFICATION_EVIDENCE=/work/evidence/qualification
          node /src/tests/browser/qualification.mjs --run
        else
          export LIBFUTURO_BROWSER_REPORT=/work/evidence/browser-report.json
          export LIBFUTURO_BROWSER_PROCESS_LOG=/work/evidence/browser-process.log
          node /src/tests/browser/cdp.mjs
        fi
        BROWSER_END_SECONDS=$(date +%s)
        BROWSER_SECONDS=$((BROWSER_END_SECONDS - BROWSER_START_SECONDS))
        printf "Browser setup and execution elapsed: %s seconds\\n" "$BROWSER_SECONDS"
        fi
      fi
    fi

    printf "\nExact package compile result: source=%s api=8 revision=%s archive=libfuturo-web.a graph=pass\n" \
      "$LIBFUTURO_SOURCE_REVISION" \
      "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a"
    if [[ "$LIBFUTURO_BUILD_PACKAGE" == true ]]; then
      printf "Relocated package result: prefix=/work/relocated identity=pass nesturbator=absent\n"
    fi
    chown -R "$LIBFUTURO_RETURN_UID:$LIBFUTURO_RETURN_GID" /work/evidence
  ' 2>&1 | tee "$ROUTE_LOG"
route_status=${PIPESTATUS[0]}
set -e

if (( route_status != 0 )); then
  printf 'error: browser package or qualification route failed (status %s); diagnostics: %s\n' \
    "$route_status" "${ROUTE_LOG#"$ROOT_DIR"/}" >&2
  exit "$route_status"
fi

if [[ "$API7_PACKAGE_ONLY" == true ]]; then
  LIBFUTURO_DOCKER_NAME_PREFIX="$DOCKER_NAME_PREFIX" \
  LIBFUTURO_DOCKER_TASK_LABEL="$DOCKER_TASK_LABEL" \
  LIBFUTURO_DOCKER_RUN_ID="$DOCKER_PARENT_RUN_ID" \
  bash "$ROOT_DIR/scripts/check-browser-api7-consumer.sh" \
    "$SDK_IMAGE" "$SDK_PLATFORM" "$RESOLVED_IMAGE_PLATFORM" "$RUN_DIR" \
    "$SOURCE_REVISION" "$SOURCE_TREE" "$SOURCE_SNAPSHOT"
  EXPECTED_RUNNER_KIND=local
  if [[ "${GITHUB_ACTIONS:-}" == true ]]; then EXPECTED_RUNNER_KIND=github-actions; fi
  validate_api7_report "$EVIDENCE_DIR/consumer-report.json" \
    "$SOURCE_REVISION" "$SOURCE_TREE" "$SOURCE_SNAPSHOT" \
    "$SDK_IMAGE" "$EXPECTED_RUNNER_KIND"
fi

if [[ "$RUN_BROWSER" == true && "$RUN_FULL_SUITE" == true ]]; then
  OUTER_ROUTE_END_NS="$(monotonic_now_ns)"
  node "$SOURCE_DIR/tests/browser/qualification.mjs" --finalize-timings \
    "$EVIDENCE_DIR/browser-qualification.json" "$EVIDENCE_DIR/consumer-report.json" \
    "$OUTER_ROUTE_START_NS" "$OUTER_SETUP_END_NS" "$OUTER_ROUTE_END_NS"
fi

if [[ $# -eq 0 ]]; then
  API8_ROUTE_REPORT="$EVIDENCE_DIR/consumer-report.json"
  API8_QUALIFICATION_REPORT="$EVIDENCE_DIR/browser-qualification.json"
  if [[ ! -s "$API8_ROUTE_REPORT" || ! -s "$API8_QUALIFICATION_REPORT" ]]; then
    printf '%s\n' 'error: canonical API8 consumer or qualification report is missing' >&2
    exit 6
  fi
  LIBFUTURO_API7_REPORT_PATH="$API7_GATE_REPORT" \
  LIBFUTURO_API8_REPORT_PATH="$API8_ROUTE_REPORT" \
  LIBFUTURO_API8_QUALIFICATION_REPORT_PATH="$API8_QUALIFICATION_REPORT" \
  LIBFUTURO_API7_REPORT_SHA256="$API7_GATE_REPORT_SHA256" \
  LIBFUTURO_API7_RUN_DIR="$API7_GATE_RUN_DIR_REL" \
  LIBFUTURO_API7_PREFLIGHT_SECONDS="$API7_GATE_SECONDS" \
  LIBFUTURO_API8_RUN_DIR="${RUN_DIR#"$ROOT_DIR"/}" \
  LIBFUTURO_EXPECTED_SOURCE_REVISION="$SOURCE_REVISION" \
  LIBFUTURO_EXPECTED_SOURCE_TREE="$SOURCE_TREE" \
  LIBFUTURO_EXPECTED_SOURCE_SNAPSHOT="$SOURCE_SNAPSHOT" \
  LIBFUTURO_EXPECTED_SDK_IMAGE="$SDK_IMAGE" \
  LIBFUTURO_EXPECTED_CHROME_VERSION="$CFT_VERSION" \
  LIBFUTURO_EXPECTED_CHROME_SHA256="$CFT_SHA256" \
  LIBFUTURO_RUNNER_OBSERVATIONS="$EVIDENCE_DIR/runner-observations.json" \
  LIBFUTURO_CANONICAL_ROUTE_REPORT="$EVIDENCE_DIR/canonical-route-report.json" \
  node <<'NODE'
const { createHash } = require("node:crypto");
const fs = require("node:fs");
const digestFile = path => createHash("sha256").update(fs.readFileSync(path)).digest("hex");
const read = path => JSON.parse(fs.readFileSync(path, "utf8"));
const requireValue = (actual, expected, label) => {
  if (actual !== expected) throw new Error(`${label} mismatch: ${actual}`);
};
const requireDigest = (value, label) => {
  if (typeof value !== "string" || !/^[a-f0-9]{64}$/.test(value)) {
    throw new Error(`${label} is not a SHA-256 digest`);
  }
};
const source = {
  revision: process.env.LIBFUTURO_EXPECTED_SOURCE_REVISION,
  tree: process.env.LIBFUTURO_EXPECTED_SOURCE_TREE,
  snapshot_kind: process.env.LIBFUTURO_EXPECTED_SOURCE_SNAPSHOT,
};
const api7 = read(process.env.LIBFUTURO_API7_REPORT_PATH);
const api8 = read(process.env.LIBFUTURO_API8_REPORT_PATH);
const qualification = read(process.env.LIBFUTURO_API8_QUALIFICATION_REPORT_PATH);
const runner = read(process.env.LIBFUTURO_RUNNER_OBSERVATIONS).outer_runner;
requireValue(api7.source?.revision, source.revision, "API7 source revision");
requireValue(api7.source?.tree, source.tree, "API7 source tree");
requireValue(api7.source?.snapshot_kind, source.snapshot_kind, "API7 snapshot kind");
requireValue(api8.source_commit, source.revision, "API8 source revision");
requireValue(api8.source_tree, source.tree, "API8 source tree");
requireValue(api8.source_snapshot_kind, source.snapshot_kind, "API8 snapshot kind");
requireValue(api8.status, "consumer-build-pass", "API8 consumer status");
requireValue(api8.package?.core, "muhtari", "API8 core");
requireValue(api8.package?.core_version, "0.12.0", "API8 core version");
requireValue(api8.package?.core_source_revision, "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a", "API8 core source");
requireValue(api8.package?.api_revision, 8, "API8 API revision");
requireValue(api8.package?.abi_revision, 1, "API8 ABI revision");
requireValue(api8.package?.behavior_revision, 6, "API8 behavior revision");
if (JSON.stringify(api8.package?.profile_configurations) !== JSON.stringify([
  { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic" },
  { profile: "muhtari-pal-v1", configuration: "muhtari-pal-joystick-default" },
])) throw new Error("API8 profile/configuration identity mismatch");
for (const [label, value] of Object.entries({
  API8_build_id: api8.package?.libfuturo_build_id?.replace(/^sha256:/, ""),
  API8_archive: api8.package?.archive_sha256,
  API8_core_archive: api8.package?.core_archive_sha256,
})) requireDigest(value, label);
requireValue(api8.sdk?.image, process.env.LIBFUTURO_EXPECTED_SDK_IMAGE, "API8 SDK image");
requireValue(api8.sdk?.requested_platform, "linux/amd64", "API8 SDK platform");
requireValue(api7.runner?.kind, runner.kind, "API7 runner kind");
requireValue(api8.outer_runner?.kind, runner.kind, "API8 runner kind");
requireValue(qualification.identity?.outer_runner?.kind, runner.kind, "qualification runner kind");
for (const key of ["sha", "ref", "workflow_ref", "run_id", "run_attempt", "workflow", "job", "event_name"]) {
  requireValue(api7.runner?.github_actions?.[key], runner.github_actions?.[key], `API7 runner ${key}`);
  requireValue(api8.outer_runner?.github_actions?.[key], runner.github_actions?.[key], `API8 runner ${key}`);
  requireValue(qualification.identity?.outer_runner?.github_actions?.[key],
    runner.github_actions?.[key], `qualification runner ${key}`);
}
requireValue(api8.browser?.status, "qualification-pass", "API8 browser status");
requireValue(api8.browser?.version,
  `Google Chrome for Testing ${process.env.LIBFUTURO_EXPECTED_CHROME_VERSION}`, "Chrome version");
requireValue(api8.browser?.archive_sha256, process.env.LIBFUTURO_EXPECTED_CHROME_SHA256, "Chrome archive digest");
const inventory = ["identity", "host-tracer", "host-content", "host-input", "host-input-audio", "host-lifecycle", "host-saves", "host-ui"];
requireValue(qualification.status, "qualification-pass", "API8 qualification status");
requireValue(qualification.identity?.source_commit, source.revision, "qualification source revision");
requireValue(qualification.identity?.source_tree, source.tree, "qualification source tree");
requireValue(qualification.identity?.source_snapshot_kind, source.snapshot_kind, "qualification snapshot kind");
if (JSON.stringify(qualification.scenario_inventory) !== JSON.stringify(inventory)) {
  throw new Error("API8 qualification scenario inventory mismatch");
}
if (!Array.isArray(qualification.results) || qualification.results.length !== inventory.length ||
    qualification.results.some((result, index) => result.scenario !== inventory[index] ||
      result.status !== "pass" || result.attempt !== 1 ||
      !Array.isArray(result.retry_history) || result.retry_history.length !== 0 ||
      result.child?.exit_code !== 0 || result.child?.signal !== null ||
      result.child?.timed_out !== false || result.child?.cancelled !== false)) {
  throw new Error("API8 qualification contains missing, skipped, retried, or failed scenarios");
}
requireValue(qualification.timings?.finalized, true, "API8 timing finalization");
const api7ReportSha256 = digestFile(process.env.LIBFUTURO_API7_REPORT_PATH);
requireValue(api7ReportSha256, process.env.LIBFUTURO_API7_REPORT_SHA256, "API7 report digest");
const routeReport = {
  schema_version: 1,
  status: "canonical-api7-api8-browser-route-pass",
  evidence_scope: `${runner.kind} runner; ${source.snapshot_kind} source snapshot; API7/API8 package and consumer gates plus API8 Linux Chrome scenarios; authorized hosted source/ref/workflow validation pending`,
  source,
  runner,
  sdk: { image: process.env.LIBFUTURO_EXPECTED_SDK_IMAGE, platform: "linux/amd64" },
  api7: {
    status: api7.status,
    run_directory: process.env.LIBFUTURO_API7_RUN_DIR,
    report_path: `${process.env.LIBFUTURO_API7_RUN_DIR}/evidence/consumer-report.json`,
    report_sha256: api7ReportSha256,
    identity: api7.package,
    fixture: api7.fixture,
    consumer: api7.consumer,
    negative_controls: api7.negative_controls,
    unsupported_capabilities: api7.unsupported_capabilities,
    preflight_elapsed_seconds: Number(process.env.LIBFUTURO_API7_PREFLIGHT_SECONDS),
    package_timings_seconds: api7.timings_seconds,
  },
  api8: {
    status: qualification.status,
    run_directory: process.env.LIBFUTURO_API8_RUN_DIR,
    consumer_report_path: `${process.env.LIBFUTURO_API8_RUN_DIR}/evidence/consumer-report.json`,
    consumer_report_sha256: digestFile(process.env.LIBFUTURO_API8_REPORT_PATH),
    qualification_report_path: `${process.env.LIBFUTURO_API8_RUN_DIR}/evidence/browser-qualification.json`,
    qualification_report_sha256: digestFile(process.env.LIBFUTURO_API8_QUALIFICATION_REPORT_PATH),
    identity: api8.package,
    browser: api8.browser,
    scenarios: qualification.results.map(({ scenario, status, attempt, elapsed_seconds }) =>
      ({ scenario, status, attempt, elapsed_seconds })),
    timings_seconds: api8.timings.durations_seconds,
  },
  hosted: { status: "pending", reason: "separate authorized-ref source/ref/workflow evidence validation is pending" },
  firefox: { status: "stopped", v2_2_attempts: 1, retries: 0 },
  hardware: "not-run",
  release: "not-run",
};
if (!Number.isFinite(routeReport.api7.preflight_elapsed_seconds) || routeReport.api7.preflight_elapsed_seconds < 0) {
  throw new Error("API7 preflight timing is invalid");
}
fs.writeFileSync(process.env.LIBFUTURO_CANONICAL_ROUTE_REPORT,
  `${JSON.stringify(routeReport, null, 2)}\n`, { mode: 0o600 });
process.stdout.write("Canonical route binding: API7=pass API8=pass scenarios=8/8 hosted=pending firefox=not-retried\n");
NODE
  LIBFUTURO_API7_HOSTED_REPORT="$API7_GATE_REPORT" \
  LIBFUTURO_API8_HOSTED_REPORT="$API8_ROUTE_REPORT" \
  LIBFUTURO_CANONICAL_HOSTED_REPORT="$EVIDENCE_DIR/canonical-route-report.json" \
  node <<'NODE'
const fs = require("node:fs");
const artifacts = [
  ["API7_CONSUMER", process.env.LIBFUTURO_API7_HOSTED_REPORT],
  ["API8_CONSUMER", process.env.LIBFUTURO_API8_HOSTED_REPORT],
  ["CANONICAL_ROUTE", process.env.LIBFUTURO_CANONICAL_HOSTED_REPORT],
];
for (const [name, pathname] of artifacts) {
  const text = fs.readFileSync(pathname, "utf8");
  process.stdout.write(`=== LIBFUTURO_${name}_BEGIN ===\n`);
  process.stdout.write(text.endsWith("\n") ? text : `${text}\n`);
  process.stdout.write(`=== LIBFUTURO_${name}_END ===\n`);
}
NODE
fi

printf 'Result: PASS; compile log: %s\n' "${ROUTE_LOG#"$ROOT_DIR"/}"
