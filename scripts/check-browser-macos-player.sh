#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf '%s\n' 'Usage: scripts/check-browser-macos-player.sh --build-only|--smoke|--qualify' >&2
}

if [[ $# -ne 1 || ! "$1" =~ ^(--build-only|--smoke|--qualify)$ ]]; then
  usage
  exit 2
fi
readonly MODE="${1#--}"

readonly ROOT_DIR="$(git rev-parse --show-toplevel 2>/dev/null || true)"
readonly CHECKOUT_ROOT="${LIBFUTURO_CHECKOUT_ROOT:-$ROOT_DIR}"
readonly BROWSER_CACHE_DIR="${LIBFUTURO_BROWSER_CACHE_DIR:-$ROOT_DIR/build/browser-host-cache}"
if [[ -z "$ROOT_DIR" ]]; then
  printf '%s\n' 'error: could not determine the repository root' >&2
  exit 2
fi
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
  printf '%s\n' 'error: the Mac browser player build route requires native macOS arm64' >&2
  exit 2
fi
if ! git -C "$ROOT_DIR" check-ignore -q build/browser-macos-player/route/assets/index.html; then
  printf '%s\n' 'error: build/ is not ignored; refusing to write player artifacts there' >&2
  exit 2
fi
if [[ "$MODE" != build-only ]] &&
   ! git -C "$CHECKOUT_ROOT" check-ignore -q "$BROWSER_CACHE_DIR/cft-cache-check.zip"; then
  printf '%s\n' 'error: build/ is not ignored; refusing to write the pinned browser cache there' >&2
  exit 2
fi
if ! command -v docker >/dev/null 2>&1; then
  printf '%s\n' 'error: Docker is required for the pinned Emscripten build' >&2
  exit 2
fi

readonly SDK_IMAGE='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'
readonly SDK_PLATFORM='linux/amd64'
readonly CFT_VERSION='158.0.8127.36'
readonly CFT_ARCHIVE_NAME='chrome-mac-arm64.zip'
readonly CFT_URL="https://storage.googleapis.com/chrome-for-testing-public/${CFT_VERSION}/mac-arm64/${CFT_ARCHIVE_NAME}"
readonly CFT_SHA256='b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2'
readonly CFT_ARCHIVE_PATH="$BROWSER_CACHE_DIR/cft-${CFT_VERSION}-mac-arm64.zip"
readonly CFT_DOWNLOAD_TEMP="$BROWSER_CACHE_DIR/cft-${CFT_VERSION}-mac-arm64.zip.partial-$$"
readonly SOURCE_REVISION="$(git -C "$ROOT_DIR" rev-parse HEAD)"
readonly SOURCE_TREE="$(git -C "$ROOT_DIR" rev-parse 'HEAD^{tree}')"
readonly SOURCE_SNAPSHOT="${LIBFUTURO_SOURCE_SNAPSHOT:-committed-head}"
readonly RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)-$$"
readonly DOCKER_PARENT_RUN_ID="${LIBFUTURO_DOCKER_RUN_ID:-$RUN_ID}"
readonly RUN_DIR="$ROOT_DIR/build/browser-macos-player/$RUN_ID"
readonly PLAYER_SOURCE="$RUN_DIR/source"
readonly PLAYER_BUILD="$RUN_DIR/player-build"
readonly ASSET_DIR="$PLAYER_BUILD/assets"
readonly EVIDENCE_DIR="$RUN_DIR/evidence"
readonly SOURCE_CHECKOUT_HEAD="${LIBFUTURO_CHECKOUT_HEAD:-$SOURCE_REVISION}"
FIXTURE_DIR=""
CHROME_EXTRACT_DIR=""
TEMPORARY_PLAYER_INPUTS_CLEANED=0
cleanup_temporary_player_inputs() {
  local cleanup_status=0 path status
  if (( TEMPORARY_PLAYER_INPUTS_CLEANED != 0 )); then return 0; fi
  for path in "$FIXTURE_DIR" "$CHROME_EXTRACT_DIR"; do
    if [[ -n "$path" && ( -e "$path" || -L "$path" ) ]]; then
      if rm -rf "$path"; then
        :
      else
        status="$?"
        printf 'error: could not remove temporary Mac player input: %s (status %s)\n' \
          "$path" "$status" >&2
        if (( cleanup_status == 0 )); then cleanup_status="$status"; fi
      fi
    fi
  done
  if [[ -e "$CFT_DOWNLOAD_TEMP" || -L "$CFT_DOWNLOAD_TEMP" ]]; then
    if rm -f "$CFT_DOWNLOAD_TEMP"; then
      :
    else
      status="$?"
      printf "error: could not remove this run's partial Chrome archive: %s (status %s)\n" \
        "$CFT_DOWNLOAD_TEMP" "$status" >&2
      if (( cleanup_status == 0 )); then cleanup_status="$status"; fi
    fi
  fi
  TEMPORARY_PLAYER_INPUTS_CLEANED=1
  return "$cleanup_status"
}
cleanup_on_exit() {
  local route_status="$?" cleanup_status=0
  trap - EXIT
  if cleanup_temporary_player_inputs; then
    :
  else
    cleanup_status="$?"
  fi
  if (( route_status != 0 )); then exit "$route_status"; fi
  exit "$cleanup_status"
}
finish_browser_route() {
  local browser_status="$1" report_path="$2"
  local fixture_cleanup_path="$FIXTURE_DIR" chrome_cleanup_path="$CHROME_EXTRACT_DIR"
  local cleanup_status=0 report_status=0
  if cleanup_temporary_player_inputs; then
    :
  else
    cleanup_status="$?"
  fi
  FIXTURE_DIR=""
  CHROME_EXTRACT_DIR=""
  if node - "$report_path" "$fixture_cleanup_path" "$chrome_cleanup_path" <<'NODE'
const fs = require("node:fs");
const reportPath = process.argv[2];
const report = JSON.parse(fs.readFileSync(reportPath, "utf8"));
const exists = target => {
  try { fs.lstatSync(target); return true; }
  catch (error) { if (error.code === "ENOENT") return false; throw error; }
};
report.cleanup.generated_fixtures_removed = !exists(process.argv[3]);
report.cleanup.browser_extraction_removed = !exists(process.argv[4]);
const cleanupScenario = report.scenarios?.find(row => row.name === "cleanup" || row.name === "smoke_cleanup");
if (cleanupScenario) cleanupScenario.details = { ...report.cleanup };
fs.writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`, { mode: 0o600 });
NODE
  then
    :
  else
    report_status="$?"
    printf 'error: could not update Mac player cleanup evidence (status %s)\n' "$report_status" >&2
  fi
  if (( browser_status != 0 )); then
    printf 'error: Mac player browser route failed (status %s); cleanup report is at %s\n' \
      "$browser_status" "${report_path#"$ROOT_DIR"/}" >&2
    return "$browser_status"
  fi
  if (( cleanup_status != 0 )); then
    printf 'error: Mac player temporary-input cleanup failed (status %s)\n' "$cleanup_status" >&2
    return "$cleanup_status"
  fi
  if (( report_status != 0 )); then return "$report_status"; fi
  return 0
}
trap cleanup_on_exit EXIT

if [[ "$SOURCE_SNAPSHOT" != worktree-snapshot &&
      -n "$(git -C "$ROOT_DIR" status --porcelain --untracked-files=all)" ]]; then
  printf '%s\n' 'error: direct Mac player builds require a clean checkout; use the worktree wrapper for dirty-source evidence' >&2
  exit 2
fi

if [[ -e "$RUN_DIR" ]]; then
  printf 'error: refusing to replace existing Mac player run %s\n' "$RUN_ID" >&2
  exit 2
fi
mkdir -p "$PLAYER_SOURCE/examples/web-player" \
  "$PLAYER_SOURCE/src/macos-host" "$PLAYER_BUILD" "$EVIDENCE_DIR"

printf 'Mac player build: scope=API7 browser-assets-only source=%s snapshot=%s\n' \
  "$SOURCE_REVISION" "$SOURCE_SNAPSHOT"
printf 'Mac player build output: %s\n' "${RUN_DIR#"$ROOT_DIR"/}"
printf 'Pinned SDK: %s platform=%s\n' "$SDK_IMAGE" "$SDK_PLATFORM"

node --check "$ROOT_DIR/examples/web-player/player.mjs"
node --check "$ROOT_DIR/examples/web-player/serve.mjs"
node --test "$ROOT_DIR/tests/browser/mac-player-build.test.mjs" \
  "$ROOT_DIR/tests/browser/mac-player-host.test.mjs"
cc -std=c17 -Wall -Wextra -Wconversion -Wshadow -Werror \
  -I "$ROOT_DIR/tests/installed-consumer" -fsyntax-only \
  "$ROOT_DIR/tests/browser/mac-player-fixtures.c"

readonly PACKAGE_LOG="$EVIDENCE_DIR/api7-package-route.log"
set +e
(cd "$ROOT_DIR" && \
  LIBFUTURO_DOCKER_NAME_PREFIX=libfuturo-browser-host-mac-player \
  LIBFUTURO_DOCKER_TASK_LABEL=browser-host-mac-player \
  LIBFUTURO_DOCKER_STAGE_LABEL=api7-package \
  LIBFUTURO_DOCKER_RUN_ID="$RUN_ID" \
  LIBFUTURO_SOURCE_SNAPSHOT="$SOURCE_SNAPSHOT" \
  scripts/check-browser-package.sh --api7-package-only) 2>&1 | tee "$PACKAGE_LOG"
readonly PACKAGE_STATUS="${PIPESTATUS[0]}"
set -e
if (( PACKAGE_STATUS != 0 )); then
  printf 'error: the API 7 package/consumer gate failed (status %s)\n' "$PACKAGE_STATUS" >&2
  exit "$PACKAGE_STATUS"
fi

PACKAGE_RUN_DIRS=()
while IFS= read -r package_run; do
  PACKAGE_RUN_DIRS+=("$package_run")
done < <(sed -n 's/^Run directory: //p' "$PACKAGE_LOG")
if (( ${#PACKAGE_RUN_DIRS[@]} != 1 )) ||
   [[ ! "${PACKAGE_RUN_DIRS[0]}" =~ ^build/browser-package/[0-9]{8}T[0-9]{6}Z-[0-9]+$ ]]; then
  printf '%s\n' 'error: API 7 package route did not identify exactly one fresh package run' >&2
  exit 6
fi
readonly API7_RUN_DIR="$ROOT_DIR/${PACKAGE_RUN_DIRS[0]}"
readonly API7_REPORT="$API7_RUN_DIR/evidence/consumer-report.json"
readonly API7_PREFIX="$API7_RUN_DIR/relocated"
if [[ ! -s "$API7_REPORT" || ! -s "$API7_PREFIX/lib/libfuturo-web.a" ||
      ! -s "$API7_PREFIX/lib/libmuhtari.a" ||
      ! -s "$API7_PREFIX/include/libfuturo/libfuturo.h" ]]; then
  printf '%s\n' 'error: the fresh relocated API 7 package is incomplete' >&2
  exit 6
fi

node - "$API7_REPORT" "$SOURCE_REVISION" "$SOURCE_TREE" "$SOURCE_SNAPSHOT" <<'NODE'
const fs = require("node:fs");
const report = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
const expected = { revision: process.argv[3], tree: process.argv[4], snapshot_kind: process.argv[5] };
const pkg = report.package ?? {};
if (report.status !== "api7-relocated-consumer-pass" ||
    report.source?.revision !== expected.revision ||
    report.source?.tree !== expected.tree ||
    report.source?.snapshot_kind !== expected.snapshot_kind ||
    pkg.core !== "muhtari" || pkg.version !== "0.10.0" || pkg.api_revision !== 7 ||
    pkg.profile_id !== "muhtari-ntsc-v1" ||
    pkg.configuration_id !== "muhtari-ntsc-joystick-default") {
  throw new Error("fresh API 7 consumer report does not match this player source snapshot");
}
NODE

for file in CMakeLists.txt player.c index.html player.mjs player.css serve.mjs; do
  cp -p "$ROOT_DIR/examples/web-player/$file" "$PLAYER_SOURCE/examples/web-player/$file"
done
cp -p "$ROOT_DIR/src/macos-host/MUHTARI-PALETTE-NOTICES.md" \
  "$PLAYER_SOURCE/src/macos-host/MUHTARI-PALETTE-NOTICES.md"

readonly DOCKER_DAEMON_PLATFORM="$(docker info --format '{{.OSType}}/{{.Architecture}}')"
readonly SDK_RESOLVED_PLATFORM="$(docker image inspect --format '{{.Os}}/{{.Architecture}}' "$SDK_IMAGE")"
if [[ "$SDK_RESOLVED_PLATFORM" != "$SDK_PLATFORM" ]]; then
  printf 'error: pinned SDK platform mismatch: wanted %s, got %s\n' \
    "$SDK_PLATFORM" "$SDK_RESOLVED_PLATFORM" >&2
  exit 2
fi

docker run --rm --name "libfuturo-browser-host-mac-player-build-${RUN_ID}" \
  --label 'com.libfuturo.project=libfuturo' \
  --label 'com.libfuturo.task=browser-host-mac-player' \
  --label 'com.libfuturo.stage=player-build' \
  --label "com.libfuturo.run-id=$RUN_ID" \
  --label "com.libfuturo.parent-run=$DOCKER_PARENT_RUN_ID" \
  --platform "$SDK_PLATFORM" \
  --mount "type=bind,source=$PLAYER_SOURCE,target=/player-source,readonly" \
  --mount "type=bind,source=$API7_PREFIX,target=/relocated,readonly" \
  --mount "type=bind,source=$PLAYER_BUILD,target=/player-build" \
  -w /player-source/examples/web-player \
  "$SDK_IMAGE" bash -lc '
    set -euo pipefail
    test -r /player-source/examples/web-player/CMakeLists.txt
    test -r /player-source/src/macos-host/MUHTARI-PALETTE-NOTICES.md
    test -r /relocated/lib/cmake/libfuturo-web/libfuturo_webConfig.cmake
    if grep -Eq '\'' /src(/| )'\'' /proc/self/mountinfo; then
      printf "%s\\n" "error: player build container has a checkout mount at /src" >&2
      exit 10
    fi
    test ! -e /work/build
    test ! -e /work/stage
    emcmake cmake -S /player-source/examples/web-player -B /player-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
      -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
      -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
      -DEXPECTED_INSTALL_PREFIX=/relocated \
      -DEXPECTED_MUHTARI_API_REVISION=7
    cmake --build /player-build --target libfuturo_web_player --verbose
    test -s /player-build/assets/index.html
    test -s /player-build/assets/player.mjs
    test -s /player-build/assets/player.css
    test -s /player-build/assets/player-wasm.mjs
    test -s /player-build/assets/player-wasm.wasm
    test -s /player-build/assets/NOTICE-palette.md
    grep -Fq /relocated/include /player-build/compile_commands.json
    grep -Fq /relocated/lib/libfuturo-web.a /player-build/CMakeFiles/libfuturo_web_player.dir/link.txt
    grep -Fq /relocated/lib/libmuhtari.a /player-build/CMakeFiles/libfuturo_web_player.dir/link.txt
    if grep -Eq "/src/|/work/build/|/work/stage/" \
        /player-build/compile_commands.json \
        /player-build/CMakeFiles/libfuturo_web_player.dir/link.txt; then
      printf "%s\\n" "error: player build references a denied checkout, build, or staging path" >&2
      exit 10
    fi
    printf "%s\\n" "mac_player_package_paths: checkout=denied build=denied staging=denied relocated-headers-and-archives=pass"
  ' 2>&1 | tee "$EVIDENCE_DIR/player-build.log"

node - "$PLAYER_BUILD/compile_commands.json" \
  "$PLAYER_BUILD/CMakeFiles/libfuturo_web_player.dir/link.txt" <<'NODE'
const fs = require("node:fs");
const entries = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
if (entries.length !== 1) throw new Error("player compile database must contain one translation unit");
const compile = entries[0].command;
const link = fs.readFileSync(process.argv[3], "utf8");
for (const denied of ["/src/", "/work/build/", "/work/stage/"]) {
  if (compile.includes(denied) || link.includes(denied)) {
    throw new Error(`player build references denied path ${denied}`);
  }
}
for (const expected of ["/relocated/include"]) {
  if (!compile.includes(expected)) throw new Error(`player compile did not use ${expected}`);
}
for (const expected of ["/relocated/lib/libfuturo-web.a", "/relocated/lib/libmuhtari.a"]) {
  if (!link.includes(expected)) throw new Error(`player link did not use ${expected}`);
}
process.stdout.write("mac_player_package_paths: checkout=denied build=denied staging=denied relocated-headers-and-archives=pass\n");
NODE

node - "$ROOT_DIR" "$RUN_DIR" "$API7_REPORT" "$API7_PREFIX" \
  "$SOURCE_REVISION" "$SOURCE_TREE" "$SOURCE_SNAPSHOT" "$SOURCE_CHECKOUT_HEAD" \
  "$SDK_IMAGE" "$SDK_PLATFORM" "$SDK_RESOLVED_PLATFORM" "$DOCKER_DAEMON_PLATFORM" <<'NODE'
const crypto = require("node:crypto");
const fs = require("node:fs");
const path = require("node:path");
const [root, runDir, api7ReportPath, api7Prefix, revision, tree, snapshot, checkoutHead,
  sdkImage, sdkPlatform, sdkResolvedPlatform, dockerDaemonPlatform] = process.argv.slice(2);
const digest = file => crypto.createHash("sha256").update(fs.readFileSync(file)).digest("hex");
const api7Report = JSON.parse(fs.readFileSync(api7ReportPath, "utf8"));
const assetsDir = path.join(runDir, "player-build/assets");
const assetNames = ["index.html", "player.mjs", "player.css", "player-wasm.mjs", "player-wasm.wasm", "NOTICE-palette.md"];
const assets = {};
for (const name of assetNames) {
  const assetPath = path.join(assetsDir, name);
  const stat = fs.lstatSync(assetPath);
  if (!stat.isFile() || stat.isSymbolicLink()) throw new Error(`player asset is not a regular file: ${name}`);
  assets[name] = { bytes: stat.size, sha256: digest(assetPath) };
}
const sourceFiles = [
  "examples/web-player/CMakeLists.txt", "examples/web-player/player.c",
  "examples/web-player/index.html", "examples/web-player/player.mjs",
  "examples/web-player/player.css", "examples/web-player/serve.mjs",
  "src/macos-host/MUHTARI-PALETTE-NOTICES.md",
];
const sourceBundle = sourceFiles.map(name => `${name}\0${digest(path.join(runDir, "source", name))}\n`).join("");
const packageFiles = {
  config: path.join(api7Prefix, "lib/cmake/libfuturo-web/libfuturo_webConfig.cmake"),
  web_archive: path.join(api7Prefix, "lib/libfuturo-web.a"),
  core_archive: path.join(api7Prefix, "lib/libmuhtari.a"),
};
for (const [name, file] of Object.entries(packageFiles)) {
  if (digest(file) !== api7Report.package[`${name === "config" ? "config" : name === "web_archive" ? "web_archive" : "core_archive"}_sha256`]) {
    throw new Error(`relocated package ${name} digest differs from its consumer report`);
  }
}
const report = {
  schema_version: 1,
  status: "mac-player-build-pass",
  evidence_scope: "local native macOS arm64 API 7 player build; browser qualification not-run",
  run_id: path.basename(runDir),
  source: { revision, tree, snapshot_kind: snapshot, checkout_head: checkoutHead },
  host: { os: "macOS", architecture: "arm64", browser: "not-run", hardware: "not-run" },
  sdk: { image: sdkImage, requested_platform: sdkPlatform, resolved_platform: sdkResolvedPlatform, docker_daemon_platform: dockerDaemonPlatform },
  package: { ...api7Report.package, consumer_report_sha256: digest(api7ReportPath) },
  player_source: { files: sourceFiles, bundle_sha256: crypto.createHash("sha256").update(sourceBundle).digest("hex") },
  assets: { directory: path.relative(root, assetsDir), files: assets },
  boundaries: { relocated_prefix: "read-only", checkout_mount: "absent-in-player-container", package_build_path: "not-mounted", original_staging_path: "not-mounted", upload: "not-present", persistence: "not-present" },
  browser: "not-run", hosted_ci: "not-claimed", hardware: "not-run", release: "not-run",
};
fs.writeFileSync(path.join(runDir, "evidence/mac-player-build.json"), `${JSON.stringify(report, null, 2)}\n`, { mode: 0o600 });
NODE

cp -p "$API7_REPORT" "$EVIDENCE_DIR/api7-consumer-report.json"
shasum -a 256 "$API7_REPORT" "$ASSET_DIR"/* > "$EVIDENCE_DIR/artifact-sha256.txt"
printf 'Mac player build result: status=pass assets=%s report=%s browser=not-run\n' \
  "${ASSET_DIR#"$ROOT_DIR"/}" "${RUN_DIR#"$ROOT_DIR"/}/evidence/mac-player-build.json"

if [[ "$MODE" != build-only ]]; then
  node --check "$ROOT_DIR/tests/browser/mac-player.mjs"
  node --check "$ROOT_DIR/tests/browser/mac-player-evidence.mjs"
  node --test "$ROOT_DIR/tests/browser/mac-player-evidence.test.mjs"

  mkdir -p "$BROWSER_CACHE_DIR"
  if [[ -e "$CFT_ARCHIVE_PATH" ]]; then
    printf 'Using cached pinned Chrome archive: %s\n' \
      "${CFT_ARCHIVE_PATH#"$ROOT_DIR"/}"
    CFT_ACTUAL_SHA256="$(shasum -a 256 "$CFT_ARCHIVE_PATH" | awk '{print $1}')"
  else
    printf 'Downloading pinned Chrome archive: version=%s platform=mac-arm64\n' \
      "$CFT_VERSION"
    curl --fail --location --silent --show-error \
      --connect-timeout 20 --max-time 900 \
      --output "$CFT_DOWNLOAD_TEMP" "$CFT_URL"
    CFT_ACTUAL_SHA256="$(shasum -a 256 "$CFT_DOWNLOAD_TEMP" | awk '{print $1}')"
    if [[ "$CFT_ACTUAL_SHA256" != "$CFT_SHA256" ]]; then
      printf 'error: pinned Chrome archive digest mismatch: expected=%s actual=%s\n' \
        "$CFT_SHA256" "$CFT_ACTUAL_SHA256" >&2
      exit 2
    fi
    mv "$CFT_DOWNLOAD_TEMP" "$CFT_ARCHIVE_PATH"
  fi
  if [[ "$CFT_ACTUAL_SHA256" != "$CFT_SHA256" ]]; then
    printf 'error: pinned Chrome archive digest mismatch: expected=%s actual=%s\n' \
      "$CFT_SHA256" "$CFT_ACTUAL_SHA256" >&2
    exit 2
  fi

  CHROME_EXTRACT_DIR="$(mktemp -d "$RUN_DIR/chrome.XXXXXX")"
  node - "$CFT_ARCHIVE_PATH" <<'NODE'
const { execFileSync } = require("node:child_process");
const archive = process.argv[2];
const entries = execFileSync("unzip", ["-Z1", archive], { encoding: "utf8" })
  .split("\n").filter(Boolean);
const binary = "chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing";
const infoPlist = "chrome-mac-arm64/Google Chrome for Testing.app/Contents/Info.plist";
if (!entries.includes(binary)) throw new Error("pinned Chrome archive does not contain its expected native binary");
if (!entries.includes(infoPlist)) throw new Error("pinned Chrome archive does not contain its expected bundle metadata");
for (const entry of entries) {
  if (entry.startsWith("/") || entry.split("/").some(part => part === "..")) {
    throw new Error("pinned Chrome archive contains an unsafe extraction path");
  }
  if (!entry.startsWith("chrome-mac-arm64/")) {
    throw new Error("pinned Chrome archive contains an unexpected top-level path");
  }
}
NODE
  ditto -x -k "$CFT_ARCHIVE_PATH" "$CHROME_EXTRACT_DIR"
  readonly CHROME_APP="$CHROME_EXTRACT_DIR/chrome-mac-arm64/Google Chrome for Testing.app"
  readonly CHROME_BINARY="$CHROME_APP/Contents/MacOS/Google Chrome for Testing"
  readonly CHROME_CONTENTS_DIR="$CHROME_APP/Contents"
  readonly CHROME_INFO_PLIST="$CHROME_APP/Contents/Info.plist"
  readonly CHROME_REAL_BINARY="$(node -e 'process.stdout.write(require("node:fs").realpathSync(process.argv[1]))' "$CHROME_BINARY")"
  case "$CHROME_REAL_BINARY" in
    "$CHROME_EXTRACT_DIR"/*) ;;
    *) printf '%s\n' 'error: pinned Chrome binary escaped its extraction directory' >&2; exit 2 ;;
  esac
  if [[ -L "$CHROME_INFO_PLIST" || ! -f "$CHROME_INFO_PLIST" ]]; then
    printf '%s\n' 'error: pinned Chrome Info.plist must be a regular non-symlink file' >&2
    exit 2
  fi
  readonly CHROME_REAL_CONTENTS="$(node -e 'process.stdout.write(require("node:fs").realpathSync(process.argv[1]))' "$CHROME_CONTENTS_DIR")"
  readonly CHROME_REAL_INFO_PLIST="$(node -e 'process.stdout.write(require("node:fs").realpathSync(process.argv[1]))' "$CHROME_INFO_PLIST")"
  case "$CHROME_REAL_CONTENTS" in
    "$CHROME_EXTRACT_DIR"/*/Contents) ;;
    *) printf '%s\n' 'error: pinned Chrome Contents escaped its extraction directory' >&2; exit 2 ;;
  esac
  case "$CHROME_REAL_INFO_PLIST" in
    "$CHROME_REAL_CONTENTS"/*) ;;
    *) printf '%s\n' 'error: pinned Chrome Info.plist escaped its Contents directory' >&2; exit 2 ;;
  esac
  if ! CHROME_BUNDLE_VERSION="$(/usr/bin/plutil -extract CFBundleShortVersionString raw -expect string -o - "$CHROME_INFO_PLIST")"; then
    printf '%s\n' 'error: could not read the pinned Chrome bundle version metadata' >&2
    exit 2
  fi
  if [[ "$CHROME_BUNDLE_VERSION" != "$CFT_VERSION" ]]; then
    printf 'error: pinned Chrome bundle version mismatch: expected=%s actual=%s\n' \
      "$CFT_VERSION" "$CHROME_BUNDLE_VERSION" >&2
    exit 2
  fi

  FIXTURE_DIR="$(mktemp -d "$RUN_DIR/fixtures.XXXXXX")"
  readonly FIXTURE_TOOL="$EVIDENCE_DIR/mac-player-fixtures"
  cc -std=c17 -Wall -Wextra -Wconversion -Wshadow -Werror \
    -I "$ROOT_DIR/tests/installed-consumer" \
    "$ROOT_DIR/tests/browser/mac-player-fixtures.c" -o "$FIXTURE_TOOL"
  (umask 077; "$FIXTURE_TOOL" "$FIXTURE_DIR")
  readonly BROWSER_REPORT="$EVIDENCE_DIR/mac-player-qualification.json"
  set +e
  LIBFUTURO_MAC_PLAYER_MODE="$MODE" \
  LIBFUTURO_MAC_PLAYER_ASSET_DIR="$ASSET_DIR" \
  LIBFUTURO_MAC_PLAYER_FIXTURE_DIR="$FIXTURE_DIR" \
  LIBFUTURO_MAC_PLAYER_BUILD_REPORT="$EVIDENCE_DIR/mac-player-build.json" \
  LIBFUTURO_MAC_PLAYER_REPORT="$BROWSER_REPORT" \
  LIBFUTURO_MAC_PLAYER_BROWSER_APP="$CHROME_APP" \
  LIBFUTURO_MAC_PLAYER_BROWSER_BINARY="$CHROME_BINARY" \
  LIBFUTURO_MAC_PLAYER_BROWSER_VERSION="$CFT_VERSION" \
  LIBFUTURO_MAC_PLAYER_BROWSER_ARCHIVE="$CFT_ARCHIVE_PATH" \
  LIBFUTURO_MAC_PLAYER_BROWSER_ARCHIVE_SHA256="$CFT_ACTUAL_SHA256" \
  node "$ROOT_DIR/tests/browser/mac-player.mjs"
  readonly BROWSER_STATUS="$?"
  set -e

  if finish_browser_route "$BROWSER_STATUS" "$BROWSER_REPORT"; then
    :
  else
    readonly BROWSER_FINISH_STATUS="$?"
    exit "$BROWSER_FINISH_STATUS"
  fi
  node "$ROOT_DIR/tests/browser/mac-player-evidence.mjs" \
    "$MODE" "$EVIDENCE_DIR/mac-player-build.json" "$BROWSER_REPORT"
  printf 'Mac player browser result: mode=%s status=%s report=%s browser=%s archive_sha256=%s\n' \
    "$MODE" "$([[ "$MODE" == smoke ]] && printf smoke-only || printf qualified)" \
    "${BROWSER_REPORT#"$ROOT_DIR"/}" "$CFT_VERSION" "$CFT_ACTUAL_SHA256"
fi
