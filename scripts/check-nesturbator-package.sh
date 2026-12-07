#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  scripts/check-nesturbator-package.sh --smoke
  scripts/check-nesturbator-package.sh --verify [--evidence PATH]

Builds the exact Nesturbator v0.1.15 macOS arm64 release package, installs
LibFuturo, moves the prefix, and verifies a public consumer without repository,
build-tree, or original-stage access. --verify adds refusal controls. Evidence
contains identifiers and results only; the generated cartridge stays in memory.
USAGE
}

MODE=
EVIDENCE_PATH=
while (($#)); do
  case "$1" in
    --smoke|--verify)
      [[ -z "$MODE" ]] || { usage >&2; exit 2; }
      MODE=${1#--}
      shift
      ;;
    --evidence)
      [[ $# -ge 2 && -z "$EVIDENCE_PATH" ]] || { usage >&2; exit 2; }
      EVIDENCE_PATH=$2
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
done
[[ "$MODE" == smoke || "$MODE" == verify ]] || { usage >&2; exit 2; }
[[ -z "$EVIDENCE_PATH" || "$MODE" == verify ]] || {
  printf '%s\n' '--evidence requires --verify' >&2
  exit 2
}

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd -P)
if [[ -n "$EVIDENCE_PATH" && "$EVIDENCE_PATH" != /* ]]; then
  EVIDENCE_PATH="$ROOT_DIR/$EVIDENCE_PATH"
fi
resolve_evidence_path() {
  python3 - "$ROOT_DIR" "$1" <<'PY'
import os
import sys

root = os.path.realpath(sys.argv[1])
destination = os.path.realpath(os.path.abspath(sys.argv[2]))
try:
    contained = os.path.commonpath((root, destination)) == root
except ValueError:
    contained = False
if not contained or destination == root:
    raise SystemExit(1)
print(destination)
PY
}
if [[ -n "$EVIDENCE_PATH" ]]; then
  if ! EVIDENCE_PATH=$(resolve_evidence_path "$EVIDENCE_PATH"); then
    printf 'nesturbator exact package: evidence destination escapes this repository\n' >&2
    exit 2
  fi
fi
if [[ -n "$EVIDENCE_PATH" && ( -e "$EVIDENCE_PATH" || -L "$EVIDENCE_PATH" ) ]]; then
  printf 'nesturbator exact package: evidence destination already exists result=refused\n' >&2
  exit 2
fi
. "$ROOT_DIR/scripts/process-tree-cleanup.sh"
. "$ROOT_DIR/tests/installed-consumer/relocate-bounded-stage.sh"

EXPECTED_URL='https://github.com/szTheory/nesturbator/releases/download/v0.1.15/nesturbator-0.1.15-library-macos-arm64.zip'
EXPECTED_ARCHIVE='nesturbator-0.1.15-library-macos-arm64.zip'
EXPECTED_SHA256='886e5a4ac71e0243f4ae02f5446c0441896a52256a8ba6c924e6bafd4028f50c'
EXPECTED_SOURCE='9bc313fcf4e128fb1655ec2d68759f0f33a82734'
EXPECTED_ARCHIVE_BYTES=126460
OS_NAME=$(uname -s)
ARCH_NAME=$(uname -m)
if [[ "$OS_NAME" != Darwin || "$ARCH_NAME" != arm64 ]]; then
  printf 'nesturbator exact package: required=Darwin/arm64 found=%s/%s result=unrun\n' \
    "$OS_NAME" "$ARCH_NAME" >&2
  exit 2
fi
for tool in cmake curl shasum unzip python3 git xcrun lipo sandbox-exec; do
  command -v "$tool" >/dev/null 2>&1 || {
    printf 'nesturbator exact package: missing prerequisite=%s result=unrun\n' \
      "$tool" >&2
    exit 2
  }
done
if [[ -n "$EVIDENCE_PATH" && ( -e "$EVIDENCE_PATH" || -L "$EVIDENCE_PATH" ) ]]; then
  printf 'nesturbator exact package: evidence destination already exists result=refused\n' >&2
  exit 2
fi

umask 077
SCRATCH=$(mktemp -d /private/tmp/libfuturo-nesturbator-package.XXXXXX)
BUILD_DIR="$SCRATCH/package-build"
STAGE_ROOT="$BUILD_DIR/stage"
STAGE_PREFIX="$STAGE_ROOT/prefix"
MOVED_PREFIX="$SCRATCH/moved-prefix"
CONSUMER_SOURCE="$SCRATCH/consumer-source"
CONSUMER_BUILD="$SCRATCH/consumer-build"
ARCHIVE_PARTIAL="$SCRATCH/$EXPECTED_ARCHIVE.partial"
ARCHIVE_PATH="$SCRATCH/$EXPECTED_ARCHIVE"
PROFILE_PATH="$SCRATCH/path-isolation.sb"
REPORT_PATH="$SCRATCH/report.txt"
KEEP_SCRATCH=0
EVIDENCE_TEMP=
RUN_READY=0
cleanup() {
  cleanup_status=$?
  trap - EXIT HUP INT TERM
  if [[ -n "${LF_PROCESS_TREE_ACTIVE_PID:-}" ]]; then
    lf_process_tree_terminate "$LF_PROCESS_TREE_ACTIVE_PID" || cleanup_status=1
    LF_PROCESS_TREE_ACTIVE_PID=
  fi
  if [[ "$KEEP_SCRATCH" == 1 ]]; then
    printf 'nesturbator exact package: scratch retained for diagnosis\n' >&2
  else
    if ! /bin/rm -rf "$SCRATCH" || [[ -e "$SCRATCH" ]]; then
      printf 'nesturbator exact package: scratch cleanup failed\n' >&2
      cleanup_status=1
    fi
  fi
  if [[ -n "$EVIDENCE_TEMP" ]]; then
    if [[ "$cleanup_status" == 0 && "$RUN_READY" == 1 ]]; then
      if /bin/ln "$EVIDENCE_TEMP" "$EVIDENCE_PATH"; then
        /bin/rm -f "$EVIDENCE_TEMP" || cleanup_status=1
        if [[ "$cleanup_status" == 0 ]]; then
          printf 'evidence.atomic_publish=pass\n'
        fi
      else
        printf 'nesturbator exact package: atomic evidence publication failed\n' >&2
        cleanup_status=1
      fi
    else
      /bin/rm -f "$EVIDENCE_TEMP" || cleanup_status=1
    fi
  fi
  if [[ "$cleanup_status" == 0 && "$RUN_READY" == 1 ]]; then
    printf 'nesturbator_exact_package: mode=%s result=pass\n' "$MODE"
  fi
  exit "$cleanup_status"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
printf 'format=libfuturo-nesturbator-exact-package-v1\n' > "$REPORT_PATH"

redact_text() {
  sed -e "s|$ROOT_DIR|<checkout>|g" -e "s|$SCRATCH|<scratch>|g" \
    -e "s|$HOME|<home>|g" "$1"
}

run_stage() {
  local label=$1 timeout_seconds=$2
  shift 2
  local error_file="$SCRATCH/$label.error"
  local status=0
  run_bounded "$label" "$timeout_seconds" "$@" 2>"$error_file" || status=$?
  [[ "$status" == 0 ]] && return 0
  if [[ -f "$SCRATCH/$label.log" ]]; then
    redact_text "$SCRATCH/$label.log" >&2
  fi
  if [[ -s "$error_file" ]]; then
    redact_text "$error_file" >&2
  fi
  return "$status"
}

run_expected_refusal() {
  local label=$1 timeout_seconds=$2 expected_reason=$3
  shift 3
  local error_file="$SCRATCH/$label.error"
  local normalized_log="$SCRATCH/$label.normalized.log"
  local status=0
  if run_bounded "$label" "$timeout_seconds" "$@" 2>"$error_file"; then
    status=0
  else
    status=$?
  fi
  if [[ "$status" == 0 ]]; then
    printf 'nesturbator exact package: refusal case=%s unexpectedly succeeded\n' "$label" >&2
    return 1
  fi
  if [[ "$status" != 1 ]]; then
    printf 'nesturbator exact package: refusal case=%s exited=%s; expected an ordinary refusal exit\n' \
      "$label" "$status" >&2
    return 1
  fi
  if [[ -f "$SCRATCH/$label.log" ]]; then
    tr '\r\n' '  ' < "$SCRATCH/$label.log" | tr -s ' ' > "$normalized_log"
  fi
  if [[ ! -f "$normalized_log" ]] ||
     ! /usr/bin/grep -Fq "$expected_reason" "$normalized_log"; then
    printf 'nesturbator exact package: refusal case=%s lacked reason=%s\n' \
      "$label" "$expected_reason" >&2
    [[ ! -f "$SCRATCH/$label.log" ]] || redact_text "$SCRATCH/$label.log" >&2
    [[ ! -s "$error_file" ]] || redact_text "$error_file" >&2
    return 1
  fi
  if /usr/bin/grep -Eq 'nesturbator_public_consumer:.*result=pass|nesturbator_exact_package:.*result=pass' \
      "$SCRATCH/$label.log"; then
    printf 'nesturbator exact package: refusal case=%s emitted a later-stage success marker\n' "$label" >&2
    return 1
  fi
  printf 'refusal.%s=expected:%s\n' "$label" "$expected_reason" >> "$REPORT_PATH"
}

archive_safety_check() {
  python3 - "$1" <<'PY'
import pathlib, stat, sys, zipfile
archive = pathlib.Path(sys.argv[1])
required = {
    "LICENSE", "THIRD-PARTY-NOTICES.md", "docs/licenses/DABG-ZLIB-LICENSE.txt",
    "docs/nrom-gameplay.md", "docs/provider-ntsc.json", "docs/provider-ntsc.md",
    "include/nesturbator.h", "lib/cmake/nesturbator/nesturbatorConfig.cmake",
    "lib/cmake/nesturbator/nesturbatorConfigVersion.cmake",
    "lib/cmake/nesturbator/nesturbatorTargets-release.cmake",
    "lib/cmake/nesturbator/nesturbatorTargets.cmake", "lib/libnesturbator.a",
    "lib/pkgconfig/nesturbator.pc",
}
directories = {"docs", "docs/licenses", "include", "lib", "lib/cmake",
               "lib/cmake/nesturbator", "lib/pkgconfig"}
with zipfile.ZipFile(archive) as package:
    entries = package.infolist()
    names = [entry.filename for entry in entries]
    if len(names) != len(set(names)):
        raise SystemExit("duplicate ZIP member")
    for entry in entries:
        name = entry.filename
        path = pathlib.PurePosixPath(name)
        kind = (entry.external_attr >> 16) & 0o170000
        if (name.startswith("/") or "\\" in name or ".." in path.parts or
                path.is_absolute() or kind == stat.S_IFLNK or entry.flag_bits & 1):
            raise SystemExit(f"unsafe ZIP member: {name}")
    files = {name.rstrip("/") for name in names if not name.endswith("/")}
    actual_directories = {name.rstrip("/") for name in names if name.endswith("/")}
    if files != required:
        raise SystemExit("ZIP members differ from the reviewed exact package layout")
    if actual_directories != directories:
        raise SystemExit("ZIP directories differ from the reviewed exact package layout")
    if sum(entry.file_size for entry in entries) > 5_000_000:
        raise SystemExit("uncompressed package exceeds the bounded inspection limit")
PY
}

run_consumer_refusal() {
  local label=$1 prefix=$2 expected_reason=$3
  shift 3
  local build="$SCRATCH/controls/$label-build"
  mkdir -p "$SCRATCH/controls"
  run_expected_refusal "$label" 180 "$expected_reason" \
    "$SANDBOX_EXEC" -f "$PROFILE_PATH" \
    cmake -S "$CONSUMER_SOURCE" -B "$build" \
      -DCMAKE_BUILD_TYPE=Release \
      -Dlibfuturo_DIR="$prefix/lib/cmake/libfuturo" \
      -DCMAKE_PREFIX_PATH="$prefix" \
      -DCMAKE_FIND_PACKAGE_NO_PACKAGE_REGISTRY=ON \
      -DCMAKE_FIND_PACKAGE_NO_SYSTEM_PACKAGE_REGISTRY=ON "$@"
}

verify_refusals() {
  local control_root="$SCRATCH/controls"
  mkdir -p "$control_root"

  local modified_zip="$control_root/$EXPECTED_ARCHIVE"
  cp "$ARCHIVE_PATH" "$modified_zip"
  python3 - "$modified_zip" <<'PY'
import pathlib, sys
path = pathlib.Path(sys.argv[1])
with path.open("r+b") as stream:
    stream.seek(100)
    value = stream.read(1)
    if not value:
        raise SystemExit("short archive")
    stream.seek(100)
    stream.write(bytes([value[0] ^ 1]))
PY
  local modified_build="$control_root/wrong-zip-build"
  run_expected_refusal wrong-zip 180 \
    "archive SHA-256 differs from the selected release asset" \
    cmake -S "$ROOT_DIR" -B "$modified_build" \
      -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=arm64 \
      -DLIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE=ON \
      -DLIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE="$modified_zip" \
      -DLIBFUTURO_ENABLE_MUHTARI=OFF -DLIBFUTURO_ENABLE_GABBABOY=OFF \
      -DLIBFUTURO_BUILD_WEB=OFF -DBUILD_TESTING=OFF
  if [[ -e "$modified_build/_libfuturo_nesturbator_v0.1.15" ||
        -e "$modified_build/$EXPECTED_ARCHIVE" ]]; then
    printf 'nesturbator exact package: wrong ZIP reached extraction/copy\n' >&2
    return 1
  fi

  local architecture_source="$control_root/archive-architecture.c"
  local arm_object="$control_root/archive-arm64.o"
  local x86_object="$control_root/archive-x86_64.o"
  local arm_archive="$control_root/archive-arm64.a"
  local x86_archive="$control_root/archive-x86_64.a"
  run_stage architecture-fixtures 90 /bin/sh -c '
    set -eu
    source_file=$1
    arm_object=$2
    x86_object=$3
    arm_archive=$4
    x86_archive=$5
    printf "int nesturbator_architecture_probe(void) { return 1; }\\n" > "$source_file"
    xcrun --sdk macosx clang -arch arm64 -c "$source_file" -o "$arm_object"
    xcrun --sdk macosx clang -arch x86_64 -c "$source_file" -o "$x86_object"
    /usr/bin/libtool -static -o "$arm_archive" "$arm_object"
    /usr/bin/libtool -static -o "$x86_archive" "$x86_object"
  ' architecture-fixtures "$architecture_source" "$arm_object" \
    "$x86_object" "$arm_archive" "$x86_archive"
  run_stage architecture-arm64 30 bash \
    "$ROOT_DIR/scripts/check-nesturbator-archive-architecture.sh" \
    "$arm_archive" arm64
  /usr/bin/grep -Fq \
    'nesturbator_archive_architecture: expected=arm64 actual=arm64 result=pass' \
    "$SCRATCH/architecture-arm64.log"
  printf 'architecture.arm64=expected:arm64 actual:arm64 result=pass\n' \
    >> "$REPORT_PATH"
  run_expected_refusal architecture-x86_64 30 \
    'expected=arm64 actual=x86_64 result=refused' bash \
    "$ROOT_DIR/scripts/check-nesturbator-archive-architecture.sh" \
    "$x86_archive" arm64

  local metadata_prefix="$control_root/metadata-prefix"
  cp -R "$MOVED_PREFIX" "$metadata_prefix"
  python3 - "$metadata_prefix/docs/provider-ntsc.json" <<'PY'
import json, pathlib, sys
path = pathlib.Path(sys.argv[1])
data = json.loads(path.read_text())
data["compatibility"]["behaviour_revision"] = 9
data["region"]["route"] = "pal-only"
path.write_text(json.dumps(data, indent=2) + "\n")
PY
  run_consumer_refusal metadata-replacement "$metadata_prefix" \
    'pinned file digest differs: docs/provider-ntsc.json'

  local archive_prefix="$control_root/archive-prefix"
  cp -R "$MOVED_PREFIX" "$archive_prefix"
  python3 - "$archive_prefix/lib/libnesturbator.a" <<'PY'
import pathlib, sys
path = pathlib.Path(sys.argv[1])
with path.open("r+b") as stream:
    stream.seek(32)
    value = stream.read(1)
    if not value:
        raise SystemExit("short archive")
    stream.seek(32)
    stream.write(bytes([value[0] ^ 1]))
PY
  run_consumer_refusal archive-replacement "$archive_prefix" \
    'pinned file digest differs: lib/libnesturbator.a'

  local legacy_prefix="$control_root/legacy-prefix"
  cp -R "$MOVED_PREFIX" "$legacy_prefix"
  local legacy_source="$control_root/legacy-config-writer"
  mkdir -p "$legacy_source"
  git -C "$ROOT_DIR" show HEAD:cmake/libfuturoConfig.cmake.in \
    > "$control_root/libfuturoConfig-legacy.in"
  printf '%s\n' \
    'cmake_minimum_required(VERSION 3.25)' \
    'project(LegacyLibFuturoConfig NONE)' \
    'include(CMakePackageConfigHelpers)' \
    "set(LIBFUTURO_NESTURBATOR_CMAKE_DIR \"lib/cmake/nesturbator\")" \
    "set(LIBFUTURO_MUHTARI_CMAKE_DIR \"lib/cmake/muhtari\")" \
    "set(LIBFUTURO_GABBABOY_CMAKE_DIR \"lib/cmake/GabbaBoy\")" \
    'set(LIBFUTURO_MUHTARI_ENABLED FALSE)' \
    'set(LIBFUTURO_MUHTARI_PACKAGE_API_REVISION 0)' \
    'set(LIBFUTURO_MUHTARI_PACKAGE_VERSION "")' \
    'set(LIBFUTURO_MUHTARI_PACKAGE_SOURCE_REVISION "")' \
    'set(LIBFUTURO_GABBABOY_ENABLED FALSE)' \
    'set(LIBFUTURO_GABBABOY_PACKAGE_VERSION "")' \
    'set(LIBFUTURO_GABBABOY_PACKAGE_SOURCE_REVISION "")' \
    'configure_package_config_file(' \
    "  \"$control_root/libfuturoConfig-legacy.in\"" \
    "  \"$legacy_prefix/lib/cmake/libfuturo/libfuturoConfig.cmake\"" \
    '  INSTALL_DESTINATION lib/cmake/libfuturo' \
    '  PATH_VARS LIBFUTURO_NESTURBATOR_CMAKE_DIR LIBFUTURO_MUHTARI_CMAKE_DIR' \
    '    LIBFUTURO_GABBABOY_CMAKE_DIR)' \
    > "$legacy_source/CMakeLists.txt"
  run_stage legacy-config-render 60 cmake -S "$legacy_source" \
    -B "$control_root/legacy-writer-build" \
    -DCMAKE_INSTALL_PREFIX="$legacy_prefix"
  run_consumer_refusal legacy-config "$legacy_prefix" \
    'lacks the exact experimental package identity'

  local foreign_archive="$control_root/foreign-libnesturbator.a"
  cp "$MOVED_PREFIX/lib/libnesturbator.a" "$foreign_archive"
  local foreign_hook="$control_root/foreign-target.cmake"
  printf '%s\n' \
    'add_library(nesturbator::nesturbator STATIC IMPORTED GLOBAL)' \
    "set_target_properties(nesturbator::nesturbator PROPERTIES IMPORTED_LOCATION_RELEASE \"$foreign_archive\")" \
    > "$foreign_hook"
  run_consumer_refusal foreign-target "$MOVED_PREFIX" \
    'does not resolve to the colocated archive' \
    "-DCMAKE_PROJECT_INCLUDE=$foreign_hook"

  local stale_archive="$control_root/stale-libnesturbator.a"
  cp "$MOVED_PREFIX/lib/libnesturbator.a" "$stale_archive"
  local stale_hook="$control_root/stale-target.cmake"
  printf '%s\n' \
    "set(nesturbator_DIR \"$MOVED_PREFIX/lib/cmake/nesturbator\")" \
    'set(nesturbator_FOUND TRUE)' \
    "include(\"$MOVED_PREFIX/lib/cmake/nesturbator/nesturbatorConfig.cmake\")" \
    "set_property(TARGET nesturbator::nesturbator PROPERTY IMPORTED_LOCATION_RELEASE \"$stale_archive\")" \
    > "$stale_hook"
  run_consumer_refusal stale-import-location "$MOVED_PREFIX" \
    'does not resolve to the colocated archive' \
    "-DCMAKE_PROJECT_INCLUDE=$stale_hook"

  printf 'ambient.redirected.provider=not-selected\n' >> "$REPORT_PATH"
  printf 'consumer.controls=wrong-zip,arm64-architecture,x86_64-refusal,metadata-replacement,archive-replacement,legacy-config,foreign-target,stale-location\n' \
    >> "$REPORT_PATH"
}

verify_attestation() {
  ATTESTATION_STATUS=unavailable
  ATTESTATION_REASON=gh-cli-unavailable
  ATTESTATION_CLAIMS=none
  if ! command -v gh >/dev/null 2>&1; then
    return 0
  fi
  local error_file="$SCRATCH/attestation.error"
  local attestation_status=0
  if run_bounded attestation 60 gh attestation verify "$ARCHIVE_PATH" \
      --repo szTheory/nesturbator --source-ref refs/tags/v0.1.15 \
      --format json 2>"$error_file"; then
    attestation_status=0
  else
    attestation_status=$?
  fi
  if [[ "$attestation_status" != 0 ]]; then
    ATTESTATION_STATUS=unavailable
    if [[ -f "$SCRATCH/attestation.log" ]] &&
       /usr/bin/grep -Eiq 'no attestations|no provenance|not found' \
         "$SCRATCH/attestation.log"; then
      ATTESTATION_REASON=no-applicable-attestation
    elif [[ -f "$SCRATCH/attestation.log" ]] &&
         /usr/bin/grep -Eiq '401|403|authentication|unauthorized' \
           "$SCRATCH/attestation.log"; then
      ATTESTATION_REASON=gh-could-not-verify-with-current-identity
    else
      ATTESTATION_REASON=gh-verifier-could-not-confirm
    fi
    return 0
  fi
  if python3 - "$SCRATCH/attestation.log" "$EXPECTED_SHA256" <<'PY'
import json, pathlib, sys
payload = json.loads(pathlib.Path(sys.argv[1]).read_text())
expected = sys.argv[2]
if not isinstance(payload, list) or not payload:
    raise SystemExit("no verified attestations")
for item in payload:
    statement = item.get("verificationResult", {}).get("statement", {})
    subjects = statement.get("subject", [])
    if not any(subject.get("digest", {}).get("sha256") == expected
               for subject in subjects):
        raise SystemExit("verified attestation did not name the pinned archive digest")
PY
  then
    ATTESTATION_STATUS=verified
    ATTESTATION_REASON=none
    ATTESTATION_CLAIMS='repository=szTheory/nesturbator;source_ref=refs/tags/v0.1.15;subject_sha256=886e5a4ac71e0243f4ae02f5446c0441896a52256a8ba6c924e6bafd4028f50c'
  else
    ATTESTATION_STATUS=unverifiable
    ATTESTATION_REASON=verified-output-did-not-bind-pinned-archive
  fi
}

write_evidence() {
  [[ -n "$EVIDENCE_PATH" ]] || return 0
  local evidence_destination_real
  if ! evidence_destination_real=$(resolve_evidence_path "$EVIDENCE_PATH"); then
    printf 'nesturbator exact package: evidence destination escapes this repository\n' >&2
    return 1
  fi
  EVIDENCE_PATH=$evidence_destination_real
  local evidence_parent_real
  evidence_parent_real=$(dirname "$EVIDENCE_PATH")
  [[ ! -e "$EVIDENCE_PATH" && ! -L "$EVIDENCE_PATH" ]] || {
    printf 'nesturbator exact package: evidence destination already exists result=refused\n' >&2
    return 1
  }
  mkdir -p "$evidence_parent_real"
  EVIDENCE_TEMP=$(mktemp "$evidence_parent_real/.exact-package-consumer.XXXXXX")

  local libfuturo_archive_relative
  libfuturo_archive_relative=$(sed -n 's/^libfuturo_archive=//p' \
    "$CONSUMER_BUILD/resolved-targets.txt")
  local libfuturo_build_id
  libfuturo_build_id=$(sed -n 's/^libfuturo_build_id=//p' \
    "$CONSUMER_BUILD/resolved-targets.txt")
  local libfuturo_archive_sha
  libfuturo_archive_sha=$(shasum -a 256 "$MOVED_PREFIX/$libfuturo_archive_relative" | awk '{print $1}')
  local libfuturo_config_sha
  libfuturo_config_sha=$(shasum -a 256 \
    "$MOVED_PREFIX/lib/cmake/libfuturo/libfuturoConfig.cmake" | awk '{print $1}')
  local nesturbator_archive_sha
  nesturbator_archive_sha=$(shasum -a 256 "$MOVED_PREFIX/lib/libnesturbator.a" | awk '{print $1}')
  local nesturbator_header_sha
  nesturbator_header_sha=$(shasum -a 256 "$MOVED_PREFIX/include/nesturbator.h" | awk '{print $1}')
  local provider_json_sha
  provider_json_sha=$(shasum -a 256 "$MOVED_PREFIX/docs/provider-ntsc.json" | awk '{print $1}')
  local config_sha config_version_sha targets_sha targets_release_sha
  config_sha=$(shasum -a 256 "$MOVED_PREFIX/lib/cmake/nesturbator/nesturbatorConfig.cmake" | awk '{print $1}')
  config_version_sha=$(shasum -a 256 "$MOVED_PREFIX/lib/cmake/nesturbator/nesturbatorConfigVersion.cmake" | awk '{print $1}')
  targets_sha=$(shasum -a 256 "$MOVED_PREFIX/lib/cmake/nesturbator/nesturbatorTargets.cmake" | awk '{print $1}')
  targets_release_sha=$(shasum -a 256 "$MOVED_PREFIX/lib/cmake/nesturbator/nesturbatorTargets-release.cmake" | awk '{print $1}')
  local consumer_source_sha consumer_binary_sha source_commit source_dirty
  consumer_source_sha=$(python3 - "$CONSUMER_SOURCE" <<'PY'
import hashlib, json, pathlib, sys
root = pathlib.Path(sys.argv[1])
items = [{"path": name, "sha256": hashlib.sha256((root / name).read_bytes()).hexdigest()}
         for name in ("CMakeLists.txt", "session.c")]
print(hashlib.sha256(json.dumps(items, sort_keys=True, separators=(",", ":")).encode()).hexdigest())
PY
)
  consumer_binary_sha=$(shasum -a 256 "$CONSUMER_BUILD/nesturbator_package_consumer" | awk '{print $1}')
  source_commit=$(git -C "$ROOT_DIR" rev-parse HEAD)
  if [[ -n "$(git -C "$ROOT_DIR" status --porcelain=v1 --untracked-files=all)" ]]; then
    source_dirty=dirty
  else
    source_dirty=clean
  fi
  local source_manifest_sha
  source_manifest_sha=$(LIBFUTURO_ROOT="$ROOT_DIR" python3 - <<'PY'
import hashlib, json, os, pathlib
root = pathlib.Path(os.environ["LIBFUTURO_ROOT"])
paths = [
    "CMakeLists.txt", "cmake/NesturbatorReleasePackage.cmake",
    "cmake/libfuturoConfig.cmake.in", "scripts/check-nesturbator-package.sh",
    "scripts/check-nesturbator-archive-architecture.sh",
    "include/libfuturo/libfuturo.h", "src/synthetic.c",
    "src/nesturbator_adapter.c", "src/sha256.c",
    "tests/installed-consumer/nesturbator-package/CMakeLists.txt",
    "tests/installed-consumer/nesturbator-package/session.c",
]
paths.extend(sorted(str(path.relative_to(root)) for path in (root / "src").glob("*.h")))
items = [{"path": name, "sha256": hashlib.sha256((root / name).read_bytes()).hexdigest()}
         for name in paths]
manifest = json.dumps(items, sort_keys=True, separators=(",", ":")).encode()
print(hashlib.sha256(manifest).hexdigest())
PY
)
  local fixture_sha fixture_bytes
  fixture_sha=$(sed -n 's/.*sha256=\([0-9a-f]\{64\}\).*/\1/p' "$SCRATCH/consumer-run.log")
  fixture_bytes=$(sed -n 's/.*bytes=\([0-9][0-9]*\) sha256=.*/\1/p' "$SCRATCH/consumer-run.log")
  local profile_line media_line frame_line
  profile_line=$(sed -n 's/^nesturbator_profile: //p' "$SCRATCH/consumer-run.log")
  media_line=$(sed -n 's/^nesturbator_media: //p' "$SCRATCH/consumer-run.log")
  frame_line=$(sed -n 's/^nesturbator_frame_result: //p' "$SCRATCH/consumer-run.log")
  local cmake_version compiler_version sdk_version elapsed_seconds
  cmake_version=$(cmake --version | head -1)
  compiler_version=$(xcrun --sdk macosx clang --version | head -1)
  sdk_version=$(xcrun --sdk macosx --show-sdk-version)
  elapsed_seconds=$(( $(date +%s) - started ))
  local nesturbator_license_sha notice_sha dabg_license_sha
  nesturbator_license_sha=$(shasum -a 256 "$MOVED_PREFIX/LICENSE" | awk '{print $1}')
  notice_sha=$(shasum -a 256 "$MOVED_PREFIX/THIRD-PARTY-NOTICES.md" | awk '{print $1}')
  dabg_license_sha=$(shasum -a 256 \
    "$MOVED_PREFIX/docs/licenses/DABG-ZLIB-LICENSE.txt" | awk '{print $1}')
  local actual_archive_arches
  actual_archive_arches=$(lipo -archs "$MOVED_PREFIX/lib/libnesturbator.a")
  [[ "$actual_archive_arches" == arm64 ]] || {
    printf 'nesturbator exact package: installed archive architecture changed\n' >&2
    return 1
  }
  local tag_commit_checked="$tag_commit"

  LIBFUTURO_EVIDENCE_PATH="$EVIDENCE_PATH" \
  LIBFUTURO_EVIDENCE_TEMP="$EVIDENCE_TEMP" \
  LIBFUTURO_ROOT="$ROOT_DIR" \
  LIBFUTURO_MOVED_PREFIX="$MOVED_PREFIX" \
  LIBFUTURO_EXPECTED_URL="$EXPECTED_URL" \
  LIBFUTURO_ARCHIVE_SHA="$actual_sha" \
  LIBFUTURO_ARCHIVE_BYTES="$actual_bytes" \
  LIBFUTURO_TAG_COMMIT="$tag_commit_checked" \
  LIBFUTURO_HEAD_COMMIT="$source_commit" \
  LIBFUTURO_SOURCE_DIRTY="$source_dirty" \
  LIBFUTURO_SOURCE_MANIFEST_SHA="$source_manifest_sha" \
  LIBFUTURO_BUILD_ID="$libfuturo_build_id" \
  LIBFUTURO_LIBFUTURO_ARCHIVE_SHA="$libfuturo_archive_sha" \
  LIBFUTURO_LIBFUTURO_CONFIG_SHA="$libfuturo_config_sha" \
  LIBFUTURO_NESTURBATOR_ARCHIVE_SHA="$nesturbator_archive_sha" \
  LIBFUTURO_NESTURBATOR_HEADER_SHA="$nesturbator_header_sha" \
  LIBFUTURO_NESTURBATOR_LICENSE_SHA="$nesturbator_license_sha" \
  LIBFUTURO_THIRD_PARTY_NOTICE_SHA="$notice_sha" \
  LIBFUTURO_DABG_LICENSE_SHA="$dabg_license_sha" \
  LIBFUTURO_NESTURBATOR_ARCHES="$actual_archive_arches" \
  LIBFUTURO_PROVIDER_JSON_SHA="$provider_json_sha" \
  LIBFUTURO_PROVIDER_CONFIG_SHA="$config_sha" \
  LIBFUTURO_PROVIDER_CONFIG_VERSION_SHA="$config_version_sha" \
  LIBFUTURO_PROVIDER_TARGETS_SHA="$targets_sha" \
  LIBFUTURO_PROVIDER_TARGETS_RELEASE_SHA="$targets_release_sha" \
  LIBFUTURO_LIBFUTURO_ARCHIVE_RELATIVE="$libfuturo_archive_relative" \
  LIBFUTURO_CONSUMER_SOURCE_SHA="$consumer_source_sha" \
  LIBFUTURO_CONSUMER_BINARY_SHA="$consumer_binary_sha" \
  LIBFUTURO_FIXTURE_SHA="$fixture_sha" \
  LIBFUTURO_FIXTURE_BYTES="$fixture_bytes" \
  LIBFUTURO_PROFILE_LINE="$profile_line" \
  LIBFUTURO_MEDIA_LINE="$media_line" \
  LIBFUTURO_FRAME_LINE="$frame_line" \
  LIBFUTURO_CMAKE_VERSION="$cmake_version" \
  LIBFUTURO_COMPILER_VERSION="$compiler_version" \
  LIBFUTURO_SDK_VERSION="$sdk_version" \
  LIBFUTURO_OS="$OS_NAME" \
  LIBFUTURO_ARCH="$ARCH_NAME" \
  LIBFUTURO_ATTESTATION_STATUS="$ATTESTATION_STATUS" \
  LIBFUTURO_ATTESTATION_REASON="$ATTESTATION_REASON" \
  LIBFUTURO_ATTESTATION_CLAIMS="$ATTESTATION_CLAIMS" \
  LIBFUTURO_ELAPSED_SECONDS="$elapsed_seconds" \
  LIBFUTURO_REPORT_PATH="$REPORT_PATH" \
  python3 - <<'PY'
import json, os, pathlib, re

destination = pathlib.Path(os.environ["LIBFUTURO_EVIDENCE_PATH"])
temporary = pathlib.Path(os.environ["LIBFUTURO_EVIDENCE_TEMP"])
root = pathlib.Path(os.environ["LIBFUTURO_ROOT"])
report_path = pathlib.Path(os.environ["LIBFUTURO_REPORT_PATH"])
report = {}
for line in report_path.read_text().splitlines():
    if "=" in line:
        key, value = line.split("=", 1)
        report[key] = value
profile_line = os.environ["LIBFUTURO_PROFILE_LINE"]
media_line = os.environ["LIBFUTURO_MEDIA_LINE"]
frame_line = os.environ["LIBFUTURO_FRAME_LINE"]
if any(path in (profile_line + media_line + frame_line)
       for path in ("/Users/", "/private/tmp/", str(root))):
    raise SystemExit("profile output contains a private path")
if not re.fullmatch(r"sha256:[0-9a-f]{64}", os.environ["LIBFUTURO_BUILD_ID"]):
    raise SystemExit("LibFuturo build identity is malformed")
if os.environ["LIBFUTURO_FIXTURE_SHA"] != "e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235" or \
   os.environ["LIBFUTURO_FIXTURE_BYTES"] != "24592":
    raise SystemExit("generated fixture identity differs from the authored NROM recipe")

provider_metadata = json.loads((pathlib.Path(os.environ["LIBFUTURO_MOVED_PREFIX"]) /
                                "docs/provider-ntsc.json").read_text())
required_refusals = {
    "refusal.wrong-zip": "expected:archive SHA-256 differs from the selected release asset",
    "architecture.arm64": "expected:arm64 actual:arm64 result=pass",
    "refusal.architecture-x86_64": "expected:expected=arm64 actual=x86_64 result=refused",
    "refusal.metadata-replacement": "expected:pinned file digest differs: docs/provider-ntsc.json",
    "refusal.archive-replacement": "expected:pinned file digest differs: lib/libnesturbator.a",
    "refusal.legacy-config": "expected:lacks the exact experimental package identity",
    "refusal.foreign-target": "expected:does not resolve to the colocated archive",
    "refusal.stale-import-location": "expected:does not resolve to the colocated archive",
    "ambient.redirected.provider": "not-selected",
}
for key, expected in required_refusals.items():
    if report.get(key) != expected:
        raise SystemExit(f"required refusal result is missing or mismatched: {key}")
if report.get("consumer.controls") != \
   "wrong-zip,arm64-architecture,x86_64-refusal,metadata-replacement,archive-replacement,legacy-config,foreign-target,stale-location":
    raise SystemExit("refusal controls did not complete as a full set")
evidence = {
    "schema_version": 1,
    "status": "exact-package-moved-consumer-pass",
    "scope": {
        "platform": "macOS arm64 local",
        "claim": "experimental local consumer only",
        "formal_nes_support": False,
        "formal_support_gate": "later immutable release with provider receipt plus independent LibFuturo qualification",
        "receipt": provider_metadata["qualification"],
    },
    "artifact": {
        "release": "Nesturbator v0.1.15",
        "asset": "nesturbator-0.1.15-library-macos-arm64.zip",
        "url": os.environ["LIBFUTURO_EXPECTED_URL"],
        "sha256": os.environ["LIBFUTURO_ARCHIVE_SHA"],
        "bytes": int(os.environ["LIBFUTURO_ARCHIVE_BYTES"]),
        "tag": "v0.1.15",
        "tag_commit": os.environ["LIBFUTURO_TAG_COMMIT"],
        "tag_commit_check": "passed",
        "archive_to_source_binding": "not established by provider receipt",
    },
    "provider_package": {
        "version": "0.1.15",
        "source_revision_pin": os.environ["LIBFUTURO_TAG_COMMIT"],
        "profile_id": "nesturbator-ntsc-v1",
        "abi": int(provider_metadata["compatibility"]["abi"]),
        "behavior_revision": int(provider_metadata["compatibility"]["behaviour_revision"]),
        "state_format": int(provider_metadata["compatibility"]["state_format"]),
        "ntsc_timing": {
            "fps_num": int(provider_metadata["timing"]["fps_num"]),
            "fps_den": int(provider_metadata["timing"]["fps_den"]),
            "nominal_ticks_per_frame": int(provider_metadata["clock"]["nominal_ticks_per_ntsc_frame"]),
            "tick_unit": provider_metadata["clock"]["tick_unit"],
        },
        "native_video": provider_metadata["video"],
        "native_audio": provider_metadata["audio"],
        "input": provider_metadata["input"],
        "archive_sha256": os.environ["LIBFUTURO_NESTURBATOR_ARCHIVE_SHA"],
        "archive_architectures": os.environ["LIBFUTURO_NESTURBATOR_ARCHES"],
        "header_sha256": os.environ["LIBFUTURO_NESTURBATOR_HEADER_SHA"],
        "license_sha256": os.environ["LIBFUTURO_NESTURBATOR_LICENSE_SHA"],
        "third_party_notice_sha256": os.environ["LIBFUTURO_THIRD_PARTY_NOTICE_SHA"],
        "dabg_license_sha256": os.environ["LIBFUTURO_DABG_LICENSE_SHA"],
        "provider_json_sha256": os.environ["LIBFUTURO_PROVIDER_JSON_SHA"],
        "cmake_sha256": {
            "config": os.environ["LIBFUTURO_PROVIDER_CONFIG_SHA"],
            "config_version": os.environ["LIBFUTURO_PROVIDER_CONFIG_VERSION_SHA"],
            "targets": os.environ["LIBFUTURO_PROVIDER_TARGETS_SHA"],
            "targets_release": os.environ["LIBFUTURO_PROVIDER_TARGETS_RELEASE_SHA"],
        },
        "installed_import_paths_relative_to_moved_prefix": {
            "libfuturo_archive": os.environ["LIBFUTURO_LIBFUTURO_ARCHIVE_RELATIVE"],
            "nesturbator_archive": "lib/libnesturbator.a",
            "libfuturo_config": "lib/cmake/libfuturo/libfuturoConfig.cmake",
            "nesturbator_config": "lib/cmake/nesturbator/nesturbatorConfig.cmake",
        },
        "libfuturo_build_id": os.environ["LIBFUTURO_BUILD_ID"],
        "libfuturo_archive_sha256": os.environ["LIBFUTURO_LIBFUTURO_ARCHIVE_SHA"],
        "libfuturo_config_sha256": os.environ["LIBFUTURO_LIBFUTURO_CONFIG_SHA"],
    },
    "consumer": {
        "source_sha256": os.environ["LIBFUTURO_CONSUMER_SOURCE_SHA"],
        "executable_sha256": os.environ["LIBFUTURO_CONSUMER_BINARY_SHA"],
        "profile_observation": profile_line,
        "buffer_observation": media_line,
        "frame_observation": frame_line,
        "fixture": {
            "id": "generated-project-nrom",
            "generator_provenance": "project-authored iNES header and 6502 PRG; 8 KiB zeroed CHR; assembled in the consumer process from the existing conformance recipe",
            "bytes": int(os.environ["LIBFUTURO_FIXTURE_BYTES"]),
            "sha256": os.environ["LIBFUTURO_FIXTURE_SHA"],
            "license": "Apache-2.0",
            "storage": "memory-only",
        },
        "result": "pass",
        "isolation": "checkout, package build tree and original staging path denied; moved prefix used",
    },
    "refusal_controls": {
        "modified_exact_named_zip": report["refusal.wrong-zip"],
        "arm64_archive_control": report["architecture.arm64"],
        "x86_64_archive_control": report["refusal.architecture-x86_64"],
        "altered_provider_version_profile_metadata": report["refusal.metadata-replacement"],
        "same_path_provider_archive_replacement": report["refusal.archive-replacement"],
        "legacy_libfuturo_config": report["refusal.legacy-config"],
        "foreign_preloaded_provider_target": report["refusal.foreign-target"],
        "stale_imported_location": report["refusal.stale-import-location"],
        "ambient_or_redirected_provider": report["ambient.redirected.provider"],
    },
    "attestation": {
        "status": os.environ["LIBFUTURO_ATTESTATION_STATUS"],
        "reason": os.environ["LIBFUTURO_ATTESTATION_REASON"],
        "claims": os.environ["LIBFUTURO_ATTESTATION_CLAIMS"],
        "provider_receipt": "unavailable in v0.1.15; later receipt-bearing release remains required",
    },
    "libfuturo_source": {
        "head_commit": os.environ["LIBFUTURO_HEAD_COMMIT"],
        "worktree": os.environ["LIBFUTURO_SOURCE_DIRTY"],
        "tested_source_manifest_sha256": os.environ["LIBFUTURO_SOURCE_MANIFEST_SHA"],
    },
    "environment": {
        "os": os.environ["LIBFUTURO_OS"],
        "architecture": os.environ["LIBFUTURO_ARCH"],
        "cmake": os.environ["LIBFUTURO_CMAKE_VERSION"],
        "compiler": os.environ["LIBFUTURO_COMPILER_VERSION"],
        "macos_sdk": os.environ["LIBFUTURO_SDK_VERSION"],
    },
    "duration_seconds": int(os.environ["LIBFUTURO_ELAPSED_SECONDS"]),
}
destination.parent.mkdir(parents=True, exist_ok=True)
if destination.exists() or destination.is_symlink():
    raise SystemExit("evidence destination already exists")
with temporary.open("w", encoding="utf-8") as stream:
    json.dump(evidence, stream, indent=2, sort_keys=True)
    stream.write("\n")
    stream.flush()
    os.fsync(stream.fileno())
os.chmod(temporary, 0o600)
PY
}

started=$(date +%s)
curl --fail --location --proto '=https' --tlsv1.2 --connect-timeout 15 \
  --max-time 120 --retry 0 "$EXPECTED_URL" --output "$ARCHIVE_PARTIAL"
actual_sha=$(shasum -a 256 "$ARCHIVE_PARTIAL" | awk '{print $1}')
actual_bytes=$(stat -f '%z' "$ARCHIVE_PARTIAL")
if [[ "$actual_sha" != "$EXPECTED_SHA256" ||
      "$actual_bytes" != "$EXPECTED_ARCHIVE_BYTES" ]]; then
  printf 'nesturbator exact package: archive identity mismatch result=refused\n' >&2
  exit 1
fi
archive_safety_check "$ARCHIVE_PARTIAL"
mv "$ARCHIVE_PARTIAL" "$ARCHIVE_PATH"
tag_line=$(git ls-remote https://github.com/szTheory/nesturbator.git 'refs/tags/v0.1.15')
tag_commit=${tag_line%%$'\t'*}
if [[ "$tag_commit" != "$EXPECTED_SOURCE" ]]; then
  printf 'nesturbator exact package: release tag commit differs result=refused\n' >&2
  exit 1
fi
printf 'artifact.sha256=%s\nartifact.bytes=%s\ntag.source_revision=%s\n' \
  "$actual_sha" "$actual_bytes" "$tag_commit" >> "$REPORT_PATH"

if [[ -e "$BUILD_DIR" ]]; then
  printf 'nesturbator exact package: build path was not fresh result=refused\n' >&2
  exit 1
fi
run_stage package-configure 180 cmake -S "$ROOT_DIR" -B "$BUILD_DIR" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_OSX_ARCHITECTURES=arm64 \
  -DCMAKE_INSTALL_PREFIX="$STAGE_PREFIX" \
  -DBUILD_TESTING=OFF \
  -DLIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE=ON \
  -DLIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE="$ARCHIVE_PATH" \
  -DLIBFUTURO_ENABLE_MUHTARI=OFF \
  -DLIBFUTURO_ENABLE_GABBABOY=OFF \
  -DLIBFUTURO_BUILD_WEB=OFF
run_stage package-build 240 cmake --build "$BUILD_DIR" --target libfuturo --parallel 2
run_stage package-install 120 cmake --install "$BUILD_DIR" --prefix "$STAGE_PREFIX"
if [[ ! -f "$STAGE_PREFIX/lib/cmake/libfuturo/libfuturoConfig.cmake" ||
      ! -f "$STAGE_PREFIX/lib/libnesturbator.a" ]]; then
  printf 'nesturbator exact package: installed prefix is incomplete result=fail\n' >&2
  exit 1
fi
mv "$STAGE_PREFIX" "$MOVED_PREFIX"
rmdir "$STAGE_ROOT"
if [[ -e "$STAGE_PREFIX" || -e "$STAGE_ROOT" ]]; then
  printf 'nesturbator exact package: original stage remained after relocation\n' >&2
  exit 1
fi
cp -R "$ROOT_DIR/tests/installed-consumer/nesturbator-package" "$CONSUMER_SOURCE"

# The child sandbox intentionally denies the checkout and package build tree.
# Give sandboxed CMake a permitted working directory before launching it.
cd "$SCRATCH"
AMBIENT_PROVIDER="$SCRATCH/ambient-nesturbator"
REDIRECT_DIR="$SCRATCH/nesturbator-redirects"
PROVIDER_CONTROL_HOOK="$SCRATCH/provider-search-control.cmake"
mkdir -p "$AMBIENT_PROVIDER" "$REDIRECT_DIR"
printf 'message(FATAL_ERROR "ambient Nesturbator package was selected")\n' \
  > "$AMBIENT_PROVIDER/nesturbatorConfig.cmake"
printf 'message(FATAL_ERROR "redirected Nesturbator package was selected")\n' \
  > "$REDIRECT_DIR/nesturbator-config.cmake"
printf 'message(FATAL_ERROR "redirected Nesturbator package was selected")\n' \
  > "$REDIRECT_DIR/nesturbatorConfig.cmake"
printf 'set(CMAKE_FIND_PACKAGE_REDIRECTS_DIR "%s")\n' "$REDIRECT_DIR" \
  > "$PROVIDER_CONTROL_HOOK"
BUILD_DIR="$BUILD_DIR"
STAGE_ROOT="$STAGE_PREFIX"
write_isolation_profile "$PROFILE_PATH"
if ! probe_original_paths "$(command -v sandbox-exec)" "$PROFILE_PATH" \
    "$ROOT_DIR" "$BUILD_DIR" "$STAGE_ROOT" \
    "$ROOT_DIR/CMakeLists.txt" "$BUILD_DIR/CMakeCache.txt" \
    "$STAGE_PREFIX/lib/cmake/libfuturo/libfuturoConfig.cmake"; then
  printf 'nesturbator exact package: checkout/build/stage isolation preflight failed\n' >&2
  exit 1
fi
printf 'isolation.probe=checkout-build-stage-unavailable\n' >> "$REPORT_PATH"

SANDBOX_EXEC=$(command -v sandbox-exec)
run_stage consumer-configure 180 "$SANDBOX_EXEC" -f "$PROFILE_PATH" \
  cmake -S "$CONSUMER_SOURCE" -B "$CONSUMER_BUILD" \
    -DCMAKE_BUILD_TYPE=Release \
    -Dlibfuturo_DIR="$MOVED_PREFIX/lib/cmake/libfuturo" \
    -DCMAKE_PREFIX_PATH="$MOVED_PREFIX" \
    -Dnesturbator_DIR="$AMBIENT_PROVIDER" \
    -DCMAKE_PROJECT_INCLUDE="$PROVIDER_CONTROL_HOOK" \
    -DCMAKE_FIND_PACKAGE_NO_PACKAGE_REGISTRY=ON \
    -DCMAKE_FIND_PACKAGE_NO_SYSTEM_PACKAGE_REGISTRY=ON
if [[ -e "$SCRATCH/ambient-provider-selected" ||
      -e "$SCRATCH/redirect-provider-selected" ]]; then
  printf 'nesturbator exact package: ambient provider search changed state\n' >&2
  exit 1
fi
run_stage consumer-build 180 "$SANDBOX_EXEC" -f "$PROFILE_PATH" \
  cmake --build "$CONSUMER_BUILD" --target nesturbator_package_consumer --parallel 2
run_stage consumer-run 60 "$SANDBOX_EXEC" -f "$PROFILE_PATH" \
  "$CONSUMER_BUILD/nesturbator_package_consumer"

for marker in \
  'nesturbator_profile: id=nesturbator-ntsc-v1 core=nesturbator' \
  'api=1 behavior=10 config=nesturbator-default' \
  'video=RGB24/256x240 bpp=3 stride_min=768' \
  'audio=s16-native-mono/48000/1 capacity=799' \
  'license=Apache-2.0 storage=memory-only' \
  'neutral_rgb=ba3100 pressed_rgb=690a00 audio_oracle=silence result=pass' \
  'nesturbator_public_consumer: route=moved-prefix result=pass'; do
  if ! /usr/bin/grep -Fq "$marker" "$SCRATCH/consumer-run.log"; then
    printf 'nesturbator exact package: public consumer marker missing\n' >&2
    redact_text "$SCRATCH/consumer-run.log" >&2
    exit 1
  fi
done
cat "$SCRATCH/consumer-run.log"
if [[ ! -f "$CONSUMER_BUILD/resolved-targets.txt" ]] ||
   ! /usr/bin/grep -Fxq 'nesturbator_archive=lib/libnesturbator.a' \
     "$CONSUMER_BUILD/resolved-targets.txt" ||
   ! /usr/bin/grep -Fxq 'libfuturo_archive=lib/liblibfuturo.a' \
     "$CONSUMER_BUILD/resolved-targets.txt"; then
  printf 'nesturbator exact package: resolved archive paths are not colocated in moved prefix\n' >&2
  [[ ! -f "$CONSUMER_BUILD/resolved-targets.txt" ]] ||
    cat "$CONSUMER_BUILD/resolved-targets.txt" >&2
  exit 1
fi
printf 'consumer.positive=moved-prefix public-api frames rgb24 pcm input=pass\n' \
  >> "$REPORT_PATH"

if [[ "$MODE" == verify ]]; then
  verify_refusals
  verify_attestation
  write_evidence
fi
RUN_READY=1
