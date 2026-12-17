#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  scripts/check-nesturbator-package.sh --smoke
  scripts/check-nesturbator-package.sh --verify [--evidence PATH] [--replay-context PATH]

Builds the exact Nesturbator v0.1.33 macOS arm64 release package, installs
LibFuturo, moves the prefix, and verifies a public consumer without repository,
build-tree, or original-stage access. --verify adds refusal controls. Evidence
contains identifiers and results only; the generated cartridge stays in memory.
USAGE
}

MODE=
EVIDENCE_PATH=
REPLAY_CONTEXT_PATH=
REPLAY_ARGUMENTS_PATH=
REPLAY_OUTPUT_PATH=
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
    --replay-context)
      [[ $# -ge 2 && -z "$REPLAY_CONTEXT_PATH" ]] || { usage >&2; exit 2; }
      REPLAY_CONTEXT_PATH=$2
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
[[ -z "$REPLAY_CONTEXT_PATH" || ( "$MODE" == verify && -n "$EVIDENCE_PATH" ) ]] || {
  printf '%s\n' '--replay-context requires --verify and --evidence' >&2
  exit 2
}

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd -P)
if [[ -n "$EVIDENCE_PATH" && "$EVIDENCE_PATH" != /* ]]; then
  EVIDENCE_PATH="$ROOT_DIR/$EVIDENCE_PATH"
fi
if [[ -n "$REPLAY_CONTEXT_PATH" && "$REPLAY_CONTEXT_PATH" != /* ]]; then
  REPLAY_CONTEXT_PATH="$ROOT_DIR/$REPLAY_CONTEXT_PATH"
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
. "$ROOT_DIR/scripts/nesturbator-package-acquisition.sh"
. "$ROOT_DIR/tests/installed-consumer/relocate-bounded-stage.sh"

EXPECTED_URL='https://github.com/szTheory/nesturbator/releases/download/v0.1.33/nesturbator-0.1.33-library-macos-arm64.zip'
EXPECTED_ARCHIVE='nesturbator-0.1.33-library-macos-arm64.zip'
EXPECTED_SHA256='cca9cef4a904ffeef43a6558dff3fa4ecd5704fa91ca0f150bef91f1dff6dfb3'
EXPECTED_SOURCE='08333b81439d586cb9ca24863fcd955123831d1f'
EXPECTED_ARCHIVE_BYTES=147080
EXPECTED_RECEIPT_URL='https://github.com/szTheory/nesturbator/releases/download/v0.1.33/provider-ntsc-release.json'
EXPECTED_RECEIPT='provider-ntsc-release.json'
EXPECTED_RECEIPT_SHA256='9c6cbd5d0dcf6d166a3884e6ed1c29a47b255c8719d955d18ab90c81dd78d80a'
EXPECTED_RECEIPT_BYTES=78163
EXPECTED_RELEASE_RUN=50034970773
# The release workflow runs from main; the tag names the resulting commit.
EXPECTED_RELEASE_SOURCE_REF='refs/heads/main'
EXPECTED_SIGNER_WORKFLOW='szTheory/nesturbator/.github/workflows/release.yml'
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
# Unauthenticated api.github.com calls share a per-IP rate limit that hosted
# runners exhaust; send the job token when one is supplied. The header lives in
# a private file so it never appears in a command line or log.
GITHUB_API_AUTH=()
if [[ -n "${GITHUB_TOKEN:-}" ]]; then
  printf 'Authorization: Bearer %s\n' "$GITHUB_TOKEN" > "$SCRATCH/github-api-header"
  GITHUB_API_AUTH=(-H "@$SCRATCH/github-api-header")
fi
BUILD_DIR="$SCRATCH/package-build"
STAGE_ROOT="$BUILD_DIR/stage"
STAGE_PREFIX="$STAGE_ROOT/prefix"
MOVED_PREFIX="$SCRATCH/moved-prefix"
CONSUMER_SOURCE="$SCRATCH/consumer-source"
CONSUMER_BUILD="$SCRATCH/consumer-build"
ARCHIVE_PARTIAL="$SCRATCH/$EXPECTED_ARCHIVE.partial"
ARCHIVE_PATH="$SCRATCH/$EXPECTED_ARCHIVE"
RECEIPT_PARTIAL="$SCRATCH/$EXPECTED_RECEIPT.partial"
RECEIPT_PATH="$SCRATCH/$EXPECTED_RECEIPT"
PROFILE_PATH="$SCRATCH/path-isolation.sb"
REPORT_PATH="$SCRATCH/report.txt"
REPORT_TMP="$REPORT_PATH"
REPLAY_ARGUMENTS_PATH="$SCRATCH/consumer-replay-arguments.txt"
REPLAY_OUTPUT_PATH="$SCRATCH/consumer-replay.log"
KEEP_SCRATCH=0
EVIDENCE_TEMP=
RUN_READY=0
UPSTREAM_RELEASE_STATUS=unverified
UPSTREAM_RELEASE_RUN_STATUS=unverified
UPSTREAM_RELEASE_BUILD_STATUS=unverified
UPSTREAM_ARCHIVE_ATTESTATION_STATUS=unverified
UPSTREAM_RECEIPT_ATTESTATION_STATUS=unverified
LOCAL_ARCHIVE_ATTESTATION_STATUS=unavailable
LOCAL_RECEIPT_ATTESTATION_STATUS=unavailable
LOCAL_ATTESTATION_REASON=not-run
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
  if [[ "$cleanup_status" != 0 ]]; then
    printf 'nesturbator_exact_package: mode=%s result=fail status=%s ready=%s\n' \
      "$MODE" "$cleanup_status" "$RUN_READY" >&2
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
  local http_code=none
  if [[ -s "$error_file" ]]; then
    http_code=$(sed -n 's/.*returned error: \([0-9][0-9][0-9]\).*/\1/p' "$error_file" | head -1)
    [[ -n "$http_code" ]] || http_code=none
  fi
  printf 'nesturbator_exact_package: stage=%s result=fail status=%s http=%s authenticated=%s\n' \
    "$label" "$status" "$http_code" "$([[ -n "${GITHUB_TOKEN:-}" ]] && echo yes || echo no)" >&2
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

refuse_package_configuration() {
  local case_name=$1 reason=$2 archive=$3 receipt=$4
  shift 4
  local build="$SCRATCH/controls/$case_name-build"
  run_expected_refusal "$case_name" 45 "$reason" \
    cmake -S "$ROOT_DIR" -B "$build" \
      -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_ARCHITECTURES=arm64 \
      -DLIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE=ON \
      -DLIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE="$archive" \
      -DLIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT="$receipt" \
      -DLIBFUTURO_ENABLE_MUHTARI=OFF -DLIBFUTURO_ENABLE_GABBABOY=OFF \
      -DLIBFUTURO_BUILD_WEB=OFF -DBUILD_TESTING=OFF "$@"
  if [[ -e "$build/_libfuturo_nesturbator_v0.1.33" || -e "$build/$EXPECTED_ARCHIVE" ]]; then
    printf 'nesturbator exact package: %s reached archive acquisition\n' "$case_name" >&2
    return 1
  fi
}

refuse_oversized_player_input() {
  local kind=$1 archive=$2 receipt=$3
  local temp_root="$SCRATCH/controls/player-$kind-tmp"
  mkdir "$temp_root"
  run_expected_refusal "player-oversized-$kind" 45 \
    "the Nesturbator $kind byte length differs from the approved pin" \
    env TMPDIR="$temp_root" LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 \
      LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE="$archive" \
      LIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT="$receipt" \
      bash "$ROOT_DIR/scripts/check-macos-player.sh" --build
  rmdir "$temp_root"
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
  refuse_package_configuration wrong-zip \
    'archive SHA-256 differs from the selected release asset' "$modified_zip" "$RECEIPT_PATH"
  refuse_package_configuration missing-receipt 'receipt is missing' \
    "$ARCHIVE_PATH" "$control_root/missing.json"

  local modified_receipt="$control_root/$EXPECTED_RECEIPT"
  cp "$RECEIPT_PATH" "$modified_receipt"
  python3 - "$modified_receipt" <<'PY'
import pathlib, sys
path = pathlib.Path(sys.argv[1])
data = bytearray(path.read_bytes())
data[-2] = ord(' ')
path.write_bytes(data)
PY
  refuse_package_configuration modified-receipt \
    'receipt SHA-256 differs from the selected release receipt' "$ARCHIVE_PATH" "$modified_receipt"

  ln -s "$RECEIPT_PATH" "$control_root/symlinked-receipt.json"
  mkfifo "$control_root/fifo-receipt.json"
  cp "$RECEIPT_PATH" "$control_root/oversized-receipt.json"
  printf x >> "$control_root/oversized-receipt.json"
  cp "$ARCHIVE_PATH" "$control_root/oversized-archive.zip"
  printf x >> "$control_root/oversized-archive.zip"
  refuse_oversized_player_input archive "$control_root/oversized-archive.zip" "$RECEIPT_PATH"
  refuse_oversized_player_input receipt "$ARCHIVE_PATH" "$control_root/oversized-receipt.json"
  local label
  for label in symlinked-receipt fifo-receipt; do
    refuse_package_configuration "$label" 'receipt is missing, not a regular file, or symlinked' \
      "$ARCHIVE_PATH" "$control_root/$label.json"
  done
  refuse_package_configuration oversized-receipt \
    'receipt byte length differs from the selected release receipt' \
    "$ARCHIVE_PATH" "$control_root/oversized-receipt.json"
  refuse_package_configuration nondefault-datadir 'package mode requires CMAKE_INSTALL_DATADIR=share' \
    "$ARCHIVE_PATH" "$RECEIPT_PATH" -DCMAKE_INSTALL_DATADIR=custom/data
  refuse_package_configuration nondefault-libdir 'package mode requires CMAKE_INSTALL_LIBDIR=lib' \
    "$ARCHIVE_PATH" "$RECEIPT_PATH" -DCMAKE_INSTALL_LIBDIR=lib64
  refuse_package_configuration combined-nondefault-libdir 'package mode requires CMAKE_INSTALL_LIBDIR=lib' \
    "$ARCHIVE_PATH" "$RECEIPT_PATH" -DCMAKE_INSTALL_LIBDIR=lib64 \
    -DLIBFUTURO_ENABLE_MUHTARI=ON -DLIBFUTURO_ENABLE_GABBABOY=ON \
    -DLIBFUTURO_MUHTARI_API_REVISION=7
  for label in symlinked-receipt fifo-receipt oversized-receipt nondefault-datadir \
    nondefault-libdir combined-nondefault-libdir; do
    if [[ -e "$control_root/$label-build/$EXPECTED_RECEIPT" ]]; then
      printf 'nesturbator exact package: %s reached receipt copy\n' "$label" >&2
      return 1
    fi
  done

  run_expected_refusal outside-mode-receipt 120 \
    'package archive and receipt require LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE=ON' \
    cmake -S "$ROOT_DIR" -B "$control_root/outside-mode-build" \
      -DLIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT="$RECEIPT_PATH"

  local parser_driver="$control_root/receipt-parser-control.cmake"
  printf '%s\n' \
    "include(\"$ROOT_DIR/cmake/NesturbatorReleaseReceipt.cmake\")" \
    'file(READ "${RECEIPT_CONTROL_JSON}" receipt_json)' \
    'lf_nesturbator_validate_release_receipt_json("${receipt_json}")' \
    'message(FATAL_ERROR "receipt parser unexpectedly accepted control")' \
    > "$parser_driver"
  local parser_controls="$control_root/parser"
  mkdir -p "$parser_controls"
  python3 - "$RECEIPT_PATH" "$parser_controls" <<'PY'
import copy, json, pathlib, sys
source = json.loads(pathlib.Path(sys.argv[1]).read_text())
root = pathlib.Path(sys.argv[2])
cases = {"malformed": b'{"schema_version":'}
wrong_source = copy.deepcopy(source)
wrong_source["release"]["source_commit"] = "0000000000000000000000000000000000000000"
cases["wrong-source"] = json.dumps(wrong_source).encode()
wrong_package = copy.deepcopy(source)
for asset in wrong_package["release"]["assets"]:
    if asset["name"] == "nesturbator-0.1.33-library-macos-arm64.zip":
        asset["name"] = "nesturbator-0.1.33-library-macos-arm64-wrong.zip"
cases["wrong-package"] = json.dumps(wrong_package).encode()
rom_included = copy.deepcopy(source)
rom_included["distribution"]["rom_in_component_archives"] = True
cases["rom-in-archive"] = json.dumps(rom_included).encode()
for name, data in cases.items():
    (root / (name + ".json")).write_bytes(data)
PY
  run_expected_refusal parser-malformed 30 \
    'missing or mistyped schema_version' \
    cmake -DRECEIPT_CONTROL_JSON="$parser_controls/malformed.json" \
      -P "$parser_driver"
  run_expected_refusal parser-wrong-source 30 \
    'release.source_commit differs from the pinned release' \
    cmake -DRECEIPT_CONTROL_JSON="$parser_controls/wrong-source.json" \
      -P "$parser_driver"
  run_expected_refusal parser-wrong-package 30 \
    'expected exactly one matching macOS arm64 library asset' \
    cmake -DRECEIPT_CONTROL_JSON="$parser_controls/wrong-package.json" \
      -P "$parser_driver"
  run_expected_refusal parser-rom-in-archive 30 \
    'distribution.rom_in_component_archives differs from the pinned release' \
    cmake -DRECEIPT_CONTROL_JSON="$parser_controls/rom-in-archive.json" \
      -P "$parser_driver"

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

  local receipt_prefix="$control_root/receipt-prefix"
  cp -R "$MOVED_PREFIX" "$receipt_prefix"
  python3 - "$receipt_prefix/share/libfuturo/nesturbator/provider-ntsc-release.json" <<'PY'
import pathlib, sys
path = pathlib.Path(sys.argv[1])
data = bytearray(path.read_bytes())
data[-2] = ord(' ')
path.write_bytes(data)
PY
  run_consumer_refusal receipt-replacement "$receipt_prefix" \
    'pinned file digest differs: share/libfuturo/nesturbator/provider-ntsc-release.json'

  local notice_prefix="$control_root/notice-prefix"
  cp -R "$MOVED_PREFIX" "$notice_prefix"
  python3 - "$notice_prefix/THIRD-PARTY-NOTICES.md" <<'PY'
import pathlib, sys
path = pathlib.Path(sys.argv[1])
data = bytearray(path.read_bytes())
data[0] ^= 1
path.write_bytes(data)
PY
  run_consumer_refusal notice-replacement "$notice_prefix" \
    'pinned file digest differs: THIRD-PARTY-NOTICES.md'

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
  printf 'consumer.controls=wrong-zip,missing-receipt,modified-receipt,symlinked-receipt,fifo-receipt,oversized-receipt,player-oversized-archive,player-oversized-receipt,nondefault-datadir,nondefault-libdir,combined-nondefault-libdir,outside-mode-receipt,parser-malformed,parser-wrong-source,parser-wrong-package,parser-rom-in-archive,arm64-architecture,x86_64-refusal,metadata-replacement,receipt-replacement,notice-replacement,archive-replacement,legacy-config,foreign-target,stale-location\n' \
    >> "$REPORT_PATH"
}

validate_release_metadata() {
  python3 - "$SCRATCH" "$EXPECTED_SOURCE" "$EXPECTED_SHA256" \
    "$EXPECTED_ARCHIVE" "$EXPECTED_ARCHIVE_BYTES" "$EXPECTED_RECEIPT" \
    "$EXPECTED_RECEIPT_SHA256" "$EXPECTED_RECEIPT_BYTES" "$EXPECTED_RELEASE_RUN" "$1" <<'PY'
import json, pathlib, sys
root = pathlib.Path(sys.argv[1])
source, archive_sha, archive_name, archive_size = sys.argv[2:6]
receipt_name, receipt_sha, receipt_size, run_id = sys.argv[6:10]
release = json.loads(pathlib.Path(sys.argv[10]).read_text())
run = json.loads((root / "release-run-api.json").read_text())
jobs = json.loads((root / "release-jobs-api.json").read_text()).get("jobs", [])
if release.get("tag_name") != "v0.1.33" or release.get("target_commitish") != source or \
   release.get("draft") is not False or release.get("prerelease") is not False:
    raise SystemExit("published release tag/source metadata differs")
if release.get("immutable") is not True:
    raise SystemExit("published release is missing GitHub's immutable flag")
assets = {asset.get("name"): asset for asset in release.get("assets", [])}
for name, size, sha in ((archive_name, int(archive_size), archive_sha),
                        (receipt_name, int(receipt_size), receipt_sha)):
    asset = assets.get(name)
    if not asset or asset.get("size") != size or asset.get("digest") != "sha256:" + sha:
        raise SystemExit("published release asset identity differs: " + name)
if run.get("id") != int(run_id) or run.get("head_sha") != source or \
   run.get("event") != "push" or run.get("head_branch") != "main" or \
   run.get("path") != ".github/workflows/release.yml" or \
   run.get("status") != "completed" or run.get("conclusion") != "success":
    raise SystemExit("release-source workflow identity or final status differs")
by_name = {job.get("name"): job for job in jobs}
build_name = "ci / build-hosts (macos-15, ci, ci-build, macos, arm64)"
build = by_name.get(build_name)
if not build or build.get("conclusion") != "success":
    raise SystemExit("release-source macOS arm64 build did not succeed")
build_steps = {step.get("name"): step.get("conclusion") for step in build.get("steps", [])}
if build_steps.get("Run cmake --workflow --preset ci-build") != "success":
    raise SystemExit("release-source macOS arm64 canonical build step did not succeed")
publish = by_name.get("publish")
if not publish or publish.get("conclusion") != "success":
    raise SystemExit("release publish job did not succeed")
publish_steps = {step.get("name"): step.get("conclusion") for step in publish.get("steps", [])}
required = (
    "Each archive verifies", "Attest provider receipt",
    "Verify provider receipt attestation", "Upload the provider receipt asset",
    "Publish the release", "Verify published release metadata",
)
if any(publish_steps.get(name) != "success" for name in required):
    raise SystemExit("release archive/receipt attestation or publish step did not succeed")
print("upstream_release_metadata=pass")
print("upstream_release_run=completed-success")
print("upstream_macos_arm64_build=completed-success")
print("upstream_archive_attestation=verified")
print("upstream_receipt_attestation=verified")
PY
}

verify_public_release_metadata() {
  run_stage release-metadata 45 curl --fail --silent --show-error --location \
    --retry 0 --connect-timeout 15 --max-time 30 \
    -H 'Accept: application/vnd.github+json' \
    -H 'X-GitHub-Api-Version: 2022-11-28' \
    ${GITHUB_API_AUTH[@]+"${GITHUB_API_AUTH[@]}"} \
    'https://api.github.com/repos/szTheory/nesturbator/releases/tags/v0.1.33' \
    --output "$SCRATCH/release-api.json"
  run_stage release-source-run 45 curl --fail --silent --show-error --location \
    --retry 0 --connect-timeout 15 --max-time 30 \
    -H 'Accept: application/vnd.github+json' \
    -H 'X-GitHub-Api-Version: 2022-11-28' \
    ${GITHUB_API_AUTH[@]+"${GITHUB_API_AUTH[@]}"} \
    "https://api.github.com/repos/szTheory/nesturbator/actions/runs/$EXPECTED_RELEASE_RUN" \
    --output "$SCRATCH/release-run-api.json"
  run_stage release-source-jobs 45 curl --fail --silent --show-error --location \
    --retry 0 --connect-timeout 15 --max-time 30 \
    -H 'Accept: application/vnd.github+json' \
    -H 'X-GitHub-Api-Version: 2022-11-28' \
    ${GITHUB_API_AUTH[@]+"${GITHUB_API_AUTH[@]}"} \
    "https://api.github.com/repos/szTheory/nesturbator/actions/runs/$EXPECTED_RELEASE_RUN/jobs?per_page=100" \
    --output "$SCRATCH/release-jobs-api.json"
  validate_release_metadata "$SCRATCH/release-api.json"
  python3 - "$SCRATCH" <<'PY'
import json, pathlib, sys
root = pathlib.Path(sys.argv[1])
release = json.loads((root / "release-api.json").read_text())
release["immutable"] = False
(root / "mutable-release.json").write_text(json.dumps(release))
del release["immutable"]
(root / "missing-immutable.json").write_text(json.dumps(release))
PY
  local label
  for label in mutable-release missing-immutable; do
    run_expected_refusal "$label" 15 "published release is missing GitHub's immutable flag" \
      validate_release_metadata "$SCRATCH/$label.json"
  done
  UPSTREAM_RELEASE_STATUS=verified
  UPSTREAM_RELEASE_RUN_STATUS=completed-success
  UPSTREAM_RELEASE_BUILD_STATUS=completed-success
  UPSTREAM_ARCHIVE_ATTESTATION_STATUS=verified
  UPSTREAM_RECEIPT_ATTESTATION_STATUS=verified
  cat "$SCRATCH/release-metadata.log" "$SCRATCH/release-source-run.log" \
    "$SCRATCH/release-source-jobs.log"
}

validate_verified_attestation() {
  python3 - "$1" "$2" "$3" "$EXPECTED_SIGNER_WORKFLOW" "$EXPECTED_SOURCE" \
    "$EXPECTED_RELEASE_SOURCE_REF" <<'PY'
import json, pathlib, sys
result_path, artifact_name, sha256, workflow, commit, ref = sys.argv[1:]
results = json.loads(pathlib.Path(result_path).read_text())
identity = {
    "issuer": "https://token.actions.githubusercontent.com",
    "subjectAlternativeName": f"https://github.com/{workflow}@{ref}",
    "sourceRepositoryURI": "https://github.com/szTheory/nesturbator",
    "sourceRepositoryDigest": commit,
    "sourceRepositoryRef": ref,
}
for item in results:
    result = item.get("verificationResult", {})
    certificate = result.get("signature", {}).get("certificate", {})
    if any(certificate.get(key) != value for key, value in identity.items()):
        continue
    statement = result.get("statement", {})
    if statement.get("predicateType") != "https://slsa.dev/provenance/v1":
        continue
    if any(subject.get("name") == artifact_name and
           subject.get("digest", {}).get("sha256") == sha256
           for subject in statement.get("subject", [])):
        break
else:
    raise SystemExit("verified certificate and statement do not match the pinned release")
PY
}

verify_one_local_attestation() {
  local artifact_label=$1 artifact_path=$2 expected_sha=$3 status_var=$4
  local error_file="$SCRATCH/$artifact_label-attestation.error"
  if run_bounded "$artifact_label-attestation" 90 gh attestation verify "$artifact_path" \
      --repo szTheory/nesturbator --signer-workflow "$EXPECTED_SIGNER_WORKFLOW" \
      --source-digest "$EXPECTED_SOURCE" --source-ref "$EXPECTED_RELEASE_SOURCE_REF" \
      --format json 2>"$error_file"; then
    validate_verified_attestation "$SCRATCH/$artifact_label-attestation.log" \
      "${artifact_path##*/}" "$expected_sha" || return 1
    printf -v "$status_var" '%s' verified
    return 0
  fi
  if /usr/bin/grep -Eiq 'no valid sigstore verifiers|sigstore.*no valid.*initialized|sigstore.*could not be initialized|sigstore[^[:alnum:]]*(initiali[sz]|init)|initiali[sz].*sigstore|could not initialize sigstore|failed to initialize sigstore' \
      "$error_file" "$SCRATCH/$artifact_label-attestation.log" 2>/dev/null; then
    printf -v "$status_var" '%s' unavailable
    LOCAL_ATTESTATION_REASON=sigstore-initialization-failed
    return 0
  fi
  if /usr/bin/grep -Eiq 'HTTP (401|403)([^0-9]|$)|not logged in|gh auth login' \
      "$error_file" "$SCRATCH/$artifact_label-attestation.log" 2>/dev/null; then
    printf -v "$status_var" '%s' unavailable
    LOCAL_ATTESTATION_REASON=gh-authentication-unavailable
    return 0
  fi
  printf 'nesturbator exact package: local %s attestation verification failed\n' \
    "$artifact_label" >&2
  [[ ! -s "$error_file" ]] || redact_text "$error_file" >&2
  [[ ! -f "$SCRATCH/$artifact_label-attestation.log" ]] || \
    redact_text "$SCRATCH/$artifact_label-attestation.log" >&2
  return 1
}

# Exercise status reporting and signer policy even on a host without Sigstore.
# All simulated gh output and status variables are confined to this subshell.
verify_attestation_policy_controls() (
  local control="$SCRATCH/attestation-controls" response status
  mkdir -p "$control"
  python3 - "$control" "$EXPECTED_RECEIPT" "$EXPECTED_RECEIPT_SHA256" \
    "$EXPECTED_SIGNER_WORKFLOW" "$EXPECTED_SOURCE" "$EXPECTED_RELEASE_SOURCE_REF" <<'PY'
import json, pathlib, sys
directory, artifact, digest, workflow, commit, ref = sys.argv[1:]
certificate = {
    "issuer": "https://token.actions.githubusercontent.com",
    "subjectAlternativeName": f"https://github.com/{workflow}@{ref}",
    "sourceRepositoryURI": "https://github.com/szTheory/nesturbator",
    "sourceRepositoryDigest": commit,
    "sourceRepositoryRef": ref,
}
statement = {"predicateType": "https://slsa.dev/provenance/v1",
             "subject": [{"name": artifact, "digest": {"sha256": digest}}]}
for case, change in (("verified", {}), ("wrong-signer", {"subjectAlternativeName": "another-workflow"}),
                     ("wrong-source", {"sourceRepositoryDigest": "0" * 40})):
    result = {"signature": {"certificate": dict(certificate, **change)}, "statement": statement}
    (pathlib.Path(directory) / case).write_text(json.dumps([{"verificationResult": result}]))
PY
  gh() {
    if [[ "$#" != 13 || "$1 $2" != "attestation verify" || "$3" != "$RECEIPT_PATH" ||
          "$4" != --repo || "$5" != szTheory/nesturbator ||
          "$6" != --signer-workflow || "$7" != "$EXPECTED_SIGNER_WORKFLOW" ||
          "$8" != --source-digest || "$9" != "$EXPECTED_SOURCE" ||
          "${10}" != --source-ref || "${11}" != "$EXPECTED_RELEASE_SOURCE_REF" ||
          "${12}" != --format || "${13}" != json ]]; then
      return 1
    fi
    if [[ "$response" == unavailable ]]; then
      printf 'error creating Sigstore verifier: no valid Sigstore verifiers could be initialized\n' >&2
      return 1
    fi
    cat "$control/$response"
  }
  for response in verified unavailable; do
    status=pending
    verify_one_local_attestation policy-control "$RECEIPT_PATH" "$EXPECTED_RECEIPT_SHA256" status
    [[ "$status" == "$response" ]] || return 1
  done
  for response in wrong-signer wrong-source; do
    status=pending
    if verify_one_local_attestation policy-control "$RECEIPT_PATH" "$EXPECTED_RECEIPT_SHA256" status \
        >"$control/$response.log" 2>&1; then
      printf 'nesturbator exact package: local policy accepted %s\n' "$response" >&2
      return 1
    fi
    grep -Fxq 'verified certificate and statement do not match the pinned release' \
      "$control/$response.log" || return 1
    [[ "$status" == pending ]] || return 1
  done
  printf 'attestation.policy-controls=verified,unavailable,wrong-signer,wrong-source\n' >> "$REPORT_PATH"
)

verify_attestation() {
  if ! command -v gh >/dev/null 2>&1; then
    LOCAL_ARCHIVE_ATTESTATION_STATUS=unavailable
    LOCAL_RECEIPT_ATTESTATION_STATUS=unavailable
    LOCAL_ATTESTATION_REASON=gh-cli-unavailable
    return 0
  fi
  verify_one_local_attestation archive "$ARCHIVE_PATH" "$EXPECTED_SHA256" LOCAL_ARCHIVE_ATTESTATION_STATUS
  verify_one_local_attestation receipt "$RECEIPT_PATH" "$EXPECTED_RECEIPT_SHA256" LOCAL_RECEIPT_ATTESTATION_STATUS
  if [[ "$LOCAL_ARCHIVE_ATTESTATION_STATUS" == verified &&
        "$LOCAL_RECEIPT_ATTESTATION_STATUS" == verified ]]; then
    LOCAL_ATTESTATION_REASON=none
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
  local receipt_relative
  receipt_relative=$(sed -n 's/^nesturbator_receipt=//p' \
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
    "cmake/NesturbatorReleaseReceipt.cmake",
    "cmake/libfuturoConfig.cmake.in", "scripts/check-nesturbator-package.sh",
    "scripts/check-macos-player.sh", "scripts/check-nesturbator-archive-architecture.sh",
    "scripts/nesturbator-package-acquisition.sh",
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
  local receipt_installed_sha
  receipt_installed_sha=$(shasum -a 256 \
    "$MOVED_PREFIX/$receipt_relative" | awk '{print $1}')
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
  LIBFUTURO_EXPECTED_RECEIPT_URL="$EXPECTED_RECEIPT_URL" \
  LIBFUTURO_RECEIPT_PATH="$RECEIPT_PATH" \
  LIBFUTURO_ARCHIVE_SHA="$actual_sha" \
  LIBFUTURO_ARCHIVE_BYTES="$actual_bytes" \
  LIBFUTURO_RECEIPT_SHA="$actual_receipt_sha" \
  LIBFUTURO_RECEIPT_BYTES="$actual_receipt_bytes" \
  LIBFUTURO_RECEIPT_INSTALLED_SHA="$receipt_installed_sha" \
  LIBFUTURO_RECEIPT_RELATIVE="$receipt_relative" \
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
  LIBFUTURO_REPLAY_CONTEXT_PATH="$REPLAY_CONTEXT_PATH" \
  LIBFUTURO_REPLAY_OUTPUT_PATH="$REPLAY_OUTPUT_PATH" \
  LIBFUTURO_CMAKE_VERSION="$cmake_version" \
  LIBFUTURO_COMPILER_VERSION="$compiler_version" \
  LIBFUTURO_SDK_VERSION="$sdk_version" \
  LIBFUTURO_OS="$OS_NAME" \
  LIBFUTURO_ARCH="$ARCH_NAME" \
  LIBFUTURO_UPSTREAM_RELEASE_STATUS="$UPSTREAM_RELEASE_STATUS" \
  LIBFUTURO_UPSTREAM_RELEASE_RUN_STATUS="$UPSTREAM_RELEASE_RUN_STATUS" \
  LIBFUTURO_UPSTREAM_RELEASE_BUILD_STATUS="$UPSTREAM_RELEASE_BUILD_STATUS" \
  LIBFUTURO_UPSTREAM_ARCHIVE_ATTESTATION_STATUS="$UPSTREAM_ARCHIVE_ATTESTATION_STATUS" \
  LIBFUTURO_UPSTREAM_RECEIPT_ATTESTATION_STATUS="$UPSTREAM_RECEIPT_ATTESTATION_STATUS" \
  LIBFUTURO_LOCAL_ARCHIVE_ATTESTATION_STATUS="$LOCAL_ARCHIVE_ATTESTATION_STATUS" \
  LIBFUTURO_LOCAL_RECEIPT_ATTESTATION_STATUS="$LOCAL_RECEIPT_ATTESTATION_STATUS" \
  LIBFUTURO_LOCAL_ATTESTATION_REASON="$LOCAL_ATTESTATION_REASON" \
  LIBFUTURO_ELAPSED_SECONDS="$elapsed_seconds" \
  LIBFUTURO_REPORT_PATH="$REPORT_PATH" \
  write_verified_evidence
}

prepare_consumer_replay_arguments() {
  [[ -n "$REPLAY_CONTEXT_PATH" ]] || return 0
  if ! python3 - "$ROOT_DIR/tests/installed-macos-host/replay_evidence.py" \
      "$REPLAY_CONTEXT_PATH" "$REPLAY_ARGUMENTS_PATH" >/dev/null <<'PY'
import importlib.util, sys
helper_path, context_path, arguments_path = sys.argv[1:]
spec = importlib.util.spec_from_file_location("replay_evidence", helper_path)
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)
context = helper.read_replay_context(context_path)
if not context["run_id"].startswith("consumer:"):
    raise SystemExit("consumer replay context has the wrong boundary identity")
helper.write_consumer_arguments(context_path, arguments_path)
print(context["run_id"])
PY
  then
    printf 'nesturbator exact package: replay context refused before package verification\n' >&2
    return 1
  fi
}

run_consumer_replay() {
  [[ -n "$REPLAY_CONTEXT_PATH" ]] || return 0
  local -a replay_arguments=()
  local argument
  while IFS= read -r argument || [[ -n "$argument" ]]; do
    [[ -n "$argument" ]] || {
      printf 'nesturbator exact package: replay argument file contains an empty token\n' >&2
      return 1
    }
    replay_arguments+=("$argument")
  done < "$REPLAY_ARGUMENTS_PATH"
  [[ ${#replay_arguments[@]} -ge 17 ]] || {
    printf 'nesturbator exact package: replay argument file is incomplete\n' >&2
    return 1
  }
  run_isolated_stage consumer-replay 60 \
    "$CONSUMER_BUILD/nesturbator_package_consumer" "${replay_arguments[@]}"
}

verify_missing_refusal_blocks_evidence() {
  local writer=$1 key=refusal.player-oversized-archive
  local report="$SCRATCH/evidence-refusal.report"
  local destination="$SCRATCH/evidence-refusal.json"
  local pending="$SCRATCH/evidence-refusal.pending"
  local log="$SCRATCH/evidence-refusal.log"
  awk -v key="$key" 'index($0, key "=") != 1' "$REPORT_PATH" > "$report"
  if LIBFUTURO_REPORT_PATH="$report" LIBFUTURO_EVIDENCE_PATH="$destination" \
    LIBFUTURO_EVIDENCE_TEMP="$pending" python3 "$writer" > "$log" 2>&1; then
    printf 'nesturbator exact package: evidence writer accepted missing result %s\n' "$key" >&2
    return 1
  fi
  if [[ -e "$pending" || -e "$destination" ]] ||
    ! /usr/bin/grep -Fxq "required refusal result is missing or mismatched: $key" "$log"; then
    printf 'nesturbator exact package: evidence refusal failed for missing result %s\n' "$key" >&2
    redact_text "$log" >&2
    return 1
  fi
  printf 'evidence.required_refusals=missing-result-refused\n'
}

write_verified_evidence() {
  local writer="$SCRATCH/evidence-writer.py"
  cat > "$writer" <<'PY'
import importlib.util, json, os, pathlib, re, sys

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
    "refusal.missing-receipt": "expected:receipt is missing",
    "refusal.modified-receipt": "expected:receipt SHA-256 differs from the selected release receipt",
    "refusal.symlinked-receipt": "expected:receipt is missing, not a regular file, or symlinked",
    "refusal.fifo-receipt": "expected:receipt is missing, not a regular file, or symlinked",
    "refusal.oversized-receipt": "expected:receipt byte length differs from the selected release receipt",
    "refusal.player-oversized-archive": "expected:the Nesturbator archive byte length differs from the approved pin",
    "refusal.player-oversized-receipt": "expected:the Nesturbator receipt byte length differs from the approved pin",
    "refusal.nondefault-datadir": "expected:package mode requires CMAKE_INSTALL_DATADIR=share",
    "refusal.nondefault-libdir": "expected:package mode requires CMAKE_INSTALL_LIBDIR=lib",
    "refusal.combined-nondefault-libdir": "expected:package mode requires CMAKE_INSTALL_LIBDIR=lib",
    "attestation.policy-controls": "verified,unavailable,wrong-signer,wrong-source",
    "refusal.mutable-release": "expected:published release is missing GitHub's immutable flag",
    "refusal.missing-immutable": "expected:published release is missing GitHub's immutable flag",
    "refusal.outside-mode-receipt": "expected:package archive and receipt require LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE=ON",
    "refusal.parser-malformed": "expected:missing or mistyped schema_version",
    "refusal.parser-wrong-source": "expected:release.source_commit differs from the pinned release",
    "refusal.parser-wrong-package": "expected:expected exactly one matching macOS arm64 library asset",
    "refusal.parser-rom-in-archive": "expected:distribution.rom_in_component_archives differs from the pinned release",
    "architecture.arm64": "expected:arm64 actual:arm64 result=pass",
    "refusal.architecture-x86_64": "expected:expected=arm64 actual=x86_64 result=refused",
    "refusal.metadata-replacement": "expected:pinned file digest differs: docs/provider-ntsc.json",
    "refusal.receipt-replacement": "expected:pinned file digest differs: share/libfuturo/nesturbator/provider-ntsc-release.json",
    "refusal.notice-replacement": "expected:pinned file digest differs: THIRD-PARTY-NOTICES.md",
    "refusal.archive-replacement": "expected:pinned file digest differs: lib/libnesturbator.a",
    "refusal.legacy-config": "expected:lacks the exact experimental package identity",
    "refusal.foreign-target": "expected:does not resolve to the colocated archive",
    "refusal.stale-import-location": "expected:does not resolve to the colocated archive",
    "ambient.redirected.provider": "not-selected",
}
for key, expected in required_refusals.items():
    if report.get(key) != expected:
        raise SystemExit(f"required refusal result is missing or mismatched: {key}")
if report.get("consumer.controls") != (
    "wrong-zip,missing-receipt,modified-receipt,symlinked-receipt,fifo-receipt,"
    "oversized-receipt,player-oversized-archive,player-oversized-receipt,"
    "nondefault-datadir,nondefault-libdir,combined-nondefault-libdir,outside-mode-receipt,"
    "parser-malformed,parser-wrong-source,parser-wrong-package,parser-rom-in-archive,"
    "arm64-architecture,x86_64-refusal,metadata-replacement,receipt-replacement,"
    "notice-replacement,archive-replacement,legacy-config,foreign-target,stale-location"
):
    raise SystemExit("refusal controls did not complete as a full set")
evidence = {
    "schema_version": 1,
    "status": "exact-package-moved-consumer-pass",
    "scope": {
        "platform": "macOS arm64 local",
        "claim": "experimental local consumer only",
        "formal_nes_support": False,
        "formal_support_gate": "independent LibFuturo gameplay and host qualification remains required",
        "receipt": provider_metadata["qualification"],
    },
    "artifact": {
        "release": "Nesturbator v0.1.33",
        "asset": "nesturbator-0.1.33-library-macos-arm64.zip",
        "url": os.environ["LIBFUTURO_EXPECTED_URL"],
        "sha256": os.environ["LIBFUTURO_ARCHIVE_SHA"],
        "bytes": int(os.environ["LIBFUTURO_ARCHIVE_BYTES"]),
        "tag": "v0.1.33",
        "tag_commit": os.environ["LIBFUTURO_TAG_COMMIT"],
        "tag_commit_check": "passed",
        "archive_to_source_binding": "schema-v3 provider receipt binds archive digest and release source commit",
        "provider_receipt": {
            "asset": "provider-ntsc-release.json",
            "url": os.environ["LIBFUTURO_EXPECTED_RECEIPT_URL"],
            "sha256": os.environ["LIBFUTURO_RECEIPT_SHA"],
            "bytes": int(os.environ["LIBFUTURO_RECEIPT_BYTES"]),
            "installed_path": os.environ["LIBFUTURO_RECEIPT_RELATIVE"],
            "installed_sha256": os.environ["LIBFUTURO_RECEIPT_INSTALLED_SHA"],
            "release_source_run": 50034970773,
        },
    },
    "provider_package": {
        "version": "0.1.33",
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
        "missing_receipt": report["refusal.missing-receipt"],
        "modified_receipt": report["refusal.modified-receipt"],
        "symlinked_receipt": report["refusal.symlinked-receipt"],
        "fifo_receipt": report["refusal.fifo-receipt"],
        "oversized_receipt": report["refusal.oversized-receipt"],
        "player_oversized_archive": report["refusal.player-oversized-archive"],
        "player_oversized_receipt": report["refusal.player-oversized-receipt"],
        "nondefault_data_directory": report["refusal.nondefault-datadir"],
        "nondefault_library_directory": report["refusal.nondefault-libdir"],
        "combined_nondefault_library_directory": report["refusal.combined-nondefault-libdir"],
        "local_attestation_policy": report["attestation.policy-controls"],
        "mutable_release": report["refusal.mutable-release"],
        "missing_immutable_flag": report["refusal.missing-immutable"],
        "receipt_when_mode_disabled": report["refusal.outside-mode-receipt"],
        "malformed_receipt": report["refusal.parser-malformed"],
        "wrong_source_receipt": report["refusal.parser-wrong-source"],
        "wrong_package_receipt": report["refusal.parser-wrong-package"],
        "receipt_claiming_rom_in_archive": report["refusal.parser-rom-in-archive"],
        "arm64_archive_control": report["architecture.arm64"],
        "x86_64_archive_control": report["refusal.architecture-x86_64"],
        "altered_provider_version_profile_metadata": report["refusal.metadata-replacement"],
        "receipt_replacement": report["refusal.receipt-replacement"],
        "notice_replacement": report["refusal.notice-replacement"],
        "same_path_provider_archive_replacement": report["refusal.archive-replacement"],
        "legacy_libfuturo_config": report["refusal.legacy-config"],
        "foreign_preloaded_provider_target": report["refusal.foreign-target"],
        "stale_imported_location": report["refusal.stale-import-location"],
        "ambient_or_redirected_provider": report["ambient.redirected.provider"],
    },
    "attestation": {
        "upstream": {
            "release_source_run": 50034970773,
            "release_status": os.environ["LIBFUTURO_UPSTREAM_RELEASE_STATUS"],
            "run_status": os.environ["LIBFUTURO_UPSTREAM_RELEASE_RUN_STATUS"],
            "macos_arm64_build_status": os.environ["LIBFUTURO_UPSTREAM_RELEASE_BUILD_STATUS"],
            "archive_attestation_status": os.environ["LIBFUTURO_UPSTREAM_ARCHIVE_ATTESTATION_STATUS"],
            "receipt_attestation_status": os.environ["LIBFUTURO_UPSTREAM_RECEIPT_ATTESTATION_STATUS"],
        },
        "local_sigstore_verification": {
            "expected_signer_workflow": "szTheory/nesturbator/.github/workflows/release.yml",
            "expected_source_commit": os.environ["LIBFUTURO_TAG_COMMIT"],
            "expected_source_ref": "refs/heads/main",
            "archive_status": os.environ["LIBFUTURO_LOCAL_ARCHIVE_ATTESTATION_STATUS"],
            "receipt_status": os.environ["LIBFUTURO_LOCAL_RECEIPT_ATTESTATION_STATUS"],
            "reason": os.environ["LIBFUTURO_LOCAL_ATTESTATION_REASON"],
        },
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
if os.environ.get("LIBFUTURO_REPLAY_CONTEXT_PATH"):
    helper_path = root / "tests/installed-macos-host/replay_evidence.py"
    spec = importlib.util.spec_from_file_location("replay_evidence", helper_path)
    helper = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(helper)
    context = helper.read_replay_context(os.environ["LIBFUTURO_REPLAY_CONTEXT_PATH"])
    replay_log = pathlib.Path(os.environ["LIBFUTURO_REPLAY_OUTPUT_PATH"])
    lines = [line.split("nesturbator_replay_result: ", 1)[1]
             for line in replay_log.read_text().splitlines()
             if line.startswith("nesturbator_replay_result: ")]
    if len(lines) != 1:
        raise SystemExit("fixed guest replay result missing or duplicated")
    payload = json.loads(lines[0], object_pairs_hook=helper.unique_json_object)
    if set(payload) != {
        "run_id", "scenario_sha256", "fixture", "profile_id", "core_build_id",
        "video_format", "audio_format", "checkpoints",
    }:
        raise SystemExit("fixed guest replay fields differ from the allowlist")
    replay = {
        "status": "fixed-guest-replay-pass",
        **payload,
        "isolation": {
            "checkout": "denied", "build": "denied",
            "original_stage": "absent", "moved_prefix": "used",
            "replay_stage": "passed",
        },
    }
    if payload.get("run_id") != context["run_id"] or \
       payload.get("scenario_sha256") != context["scenario_sha256"]:
        raise SystemExit("fixed guest replay identity differs from its private context")
    replay_stage = report.get("isolation_stage", "")
    if replay_stage != (
        "consumer-replay checked_paths=checkout,build,staging "
        "availability=unavailable,unavailable,unavailable result=passed"
    ):
        raise SystemExit("fixed guest replay isolation stage did not pass")
    evidence["consumer"]["replay"] = replay
    expected_release = {
        "package_asset_sha256": "cca9cef4a904ffeef43a6558dff3fa4ecd5704fa91ca0f150bef91f1dff6dfb3",
        "receipt_sha256": "9c6cbd5d0dcf6d166a3884e6ed1c29a47b255c8719d955d18ab90c81dd78d80a",
        "release_tag": "v0.1.33",
        "core_build_id": "nesturbator-08333b81439d586cb9ca24863fcd955123831d1f",
        "profile_id": "nesturbator-ntsc-v1",
    }
    if helper.consumer_boundary_from_evidence(
        evidence, "0" * 64, context["run_id"], expected_release,
        context["scenario"],
    ) is None:
        raise SystemExit("fixed guest replay observations do not match the validated scenario")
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
  verify_missing_refusal_blocks_evidence "$writer"
  python3 "$writer"
}

if [[ -n "$REPLAY_CONTEXT_PATH" ]] && ! prepare_consumer_replay_arguments; then
  exit 2
fi

started=$(date +%s)
lf_acquire_nesturbator_asset download "$EXPECTED_URL" "$ARCHIVE_PARTIAL" "$EXPECTED_ARCHIVE_BYTES" archive
lf_acquire_nesturbator_asset download "$EXPECTED_RECEIPT_URL" "$RECEIPT_PARTIAL" "$EXPECTED_RECEIPT_BYTES" receipt
actual_sha=$(shasum -a 256 "$ARCHIVE_PARTIAL" | awk '{print $1}')
actual_bytes=$(stat -f '%z' "$ARCHIVE_PARTIAL")
actual_receipt_sha=$(shasum -a 256 "$RECEIPT_PARTIAL" | awk '{print $1}')
actual_receipt_bytes=$(stat -f '%z' "$RECEIPT_PARTIAL")
if [[ "$actual_sha" != "$EXPECTED_SHA256" ||
      "$actual_bytes" != "$EXPECTED_ARCHIVE_BYTES" ||
      "$actual_receipt_sha" != "$EXPECTED_RECEIPT_SHA256" ||
      "$actual_receipt_bytes" != "$EXPECTED_RECEIPT_BYTES" ]]; then
  printf 'nesturbator exact package: archive or receipt identity mismatch result=refused\n' >&2
  exit 1
fi
archive_safety_check "$ARCHIVE_PARTIAL"
mv "$ARCHIVE_PARTIAL" "$ARCHIVE_PATH"
mv "$RECEIPT_PARTIAL" "$RECEIPT_PATH"
tag_line=$(git ls-remote https://github.com/szTheory/nesturbator.git 'refs/tags/v0.1.33')
tag_commit=${tag_line%%$'\t'*}
if [[ "$tag_commit" != "$EXPECTED_SOURCE" ]]; then
  printf 'nesturbator exact package: release tag commit differs result=refused\n' >&2
  exit 1
fi
printf 'artifact.sha256=%s\nartifact.bytes=%s\nreceipt.sha256=%s\nreceipt.bytes=%s\ntag.source_revision=%s\n' \
  "$actual_sha" "$actual_bytes" "$actual_receipt_sha" \
  "$actual_receipt_bytes" "$tag_commit" >> "$REPORT_PATH"
if [[ "$MODE" == verify ]]; then
  verify_public_release_metadata
fi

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
  -DLIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT="$RECEIPT_PATH" \
  -DLIBFUTURO_ENABLE_MUHTARI=OFF \
  -DLIBFUTURO_ENABLE_GABBABOY=OFF \
  -DLIBFUTURO_BUILD_WEB=OFF
run_stage package-build 240 cmake --build "$BUILD_DIR" --target libfuturo --parallel 2
run_stage package-install 120 cmake --install "$BUILD_DIR" --prefix "$STAGE_PREFIX"
if [[ ! -f "$STAGE_PREFIX/lib/cmake/libfuturo/libfuturoConfig.cmake" ||
      ! -f "$STAGE_PREFIX/lib/libnesturbator.a" ||
      ! -f "$STAGE_PREFIX/share/libfuturo/nesturbator/provider-ntsc-release.json" ]]; then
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
  'core_build_id=nesturbator-08333b81439d586cb9ca24863fcd955123831d1f' \
  'api=1 behavior=26 config=nesturbator-default' \
  'video=RGB24/256x240 bpp=3 stride_min=768' \
  'audio=s16-native-mono/48000/1 capacity=799' \
  'license=Apache-2.0 storage=memory-only' \
  'neutral_rgb=ba3100 pressed_rgb=690a00 audio_oracle=silence result=pass' \
  'nesturbator_public_consumer: route=installed-prefix result=pass'; do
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
   ! /usr/bin/grep -Fxq \
     'nesturbator_receipt=share/libfuturo/nesturbator/provider-ntsc-release.json' \
     "$CONSUMER_BUILD/resolved-targets.txt" ||
   ! /usr/bin/grep -Fxq \
     "nesturbator_receipt_sha256=$EXPECTED_RECEIPT_SHA256" \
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
  verify_attestation_policy_controls
  verify_attestation
  run_consumer_replay
  write_evidence
fi
RUN_READY=1
