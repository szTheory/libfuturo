#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Manual check that GitHub still serves the identities pinned in cmake/CorePins.cmake.
#
# Needs network access and an authenticated gh CLI (public reads). It is never
# called from scripts/check.sh or any workflow: public builds must work offline
# from the checkout. Run it by hand at a pin bump and record the output.
#
# For each core it resolves tag -> commit through gh, reads the release
# pre-release flag, downloads the pinned archive into a fresh temporary
# directory, recomputes sha256 and size, and for Cogmaster compiles and runs
# scripts/cogmaster-version-probe.c against the verified archive. Observed
# values then go through cmake/CheckCorePins.cmake so one comparison path serves
# the offline and online checks. Scratch directories are removed on exit and no
# path is printed.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

command -v gh >/dev/null || { echo 'error: gh is required' >&2; exit 2; }
command -v shasum >/dev/null || { echo 'error: shasum is required' >&2; exit 2; }

SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/lf-core-pins.XXXXXX")"
trap 'rm -rf "$SCRATCH"' EXIT

# Read one pinned value through cmake so the data file stays the single source
# of truth; a tiny inline script keeps this tool free of extra tracked helpers.
cat >"$SCRATCH/print-pin.cmake" <<'EOF'
include("${PINS_FILE}")
execute_process(COMMAND "${CMAKE_COMMAND}" -E echo "${${VAR}}")
EOF
pinned() {
  cmake -DPINS_FILE="$ROOT_DIR/cmake/CorePins.cmake" -DVAR="$1" \
    -P "$SCRATCH/print-pin.cmake"
}

observe_core() {
  local name="$1" upper="$2" repo="$3"
  local tag archive size dir
  tag="$(pinned "LF_${upper}_TAG")"
  archive="$(pinned "LF_${upper}_ARCHIVE_NAME")"
  size="$(pinned "LF_${upper}_ARCHIVE_SIZE")"

  local ref_type commit
  ref_type="$(gh api "repos/$repo/git/ref/tags/$tag" --jq .object.type)"
  commit="$(gh api "repos/$repo/git/ref/tags/$tag" --jq .object.sha)"
  if [[ "$ref_type" == "tag" ]]; then
    commit="$(gh api "repos/$repo/git/tags/$commit" --jq .object.sha)"
  fi
  local prerelease
  prerelease="$(gh api "repos/$repo/releases/tags/$tag" --jq .prerelease)"

  local draft
  draft="$(gh release view "$tag" -R "$repo" --json isDraft --jq .isDraft)"
  [[ "$draft" == "false" ]] || { echo "error: $name release is a draft" >&2; exit 1; }

  dir="$SCRATCH/$name"
  mkdir -p "$dir/download"
  gh release download "$tag" -R "$repo" -p "$archive" -p SHA256SUMS -D "$dir/download"
  local sha actual_size sums_line sums_sha
  sha="$(shasum -a 256 "$dir/download/$archive" | awk '{print $1}')"
  actual_size="$(wc -c <"$dir/download/$archive" | tr -d ' ')"
  sums_line="$(awk -v a="$archive" '$2 == a {print $1}' "$dir/download/SHA256SUMS")"
  sums_sha="$(shasum -a 256 "$dir/download/SHA256SUMS" | awk '{print $1}')"
  [[ "$sums_line" == "$sha" ]] || { echo "error: $name SHA256SUMS line differs from the downloaded archive" >&2; exit 1; }
  [[ "$actual_size" == "$size" ]] || { echo "error: $name archive size differs from the pin" >&2; exit 1; }
  [[ "$sums_sha" == "$(pinned "LF_${upper}_CHECKSUMS_SHA256")" ]] || { echo "error: $name SHA256SUMS digest differs from the pin" >&2; exit 1; }
  echo "$name: tag=$tag commit=$commit draft=$draft prerelease=$prerelease archive_sha256=$sha size=$actual_size"
  OBSERVED_ARGS+=("-DOBSERVED_${upper}_TAG=$tag" "-DOBSERVED_${upper}_COMMIT=$commit" "-DOBSERVED_${upper}_ARCHIVE_SHA256=$sha")
}

OBSERVED_ARGS=()
observe_core cogmaster COGMASTER szTheory/cogmaster
observe_core genewhip GENEWHIP szTheory/genewhip

# Digest was verified above; only now extract Cogmaster into its own directory.
COG="$SCRATCH/cogmaster"
mkdir -p "$COG/extract"
unzip -q "$COG/download/$(pinned LF_COGMASTER_ARCHIVE_NAME)" -d "$COG/extract"
cc_run() { if command -v xcrun >/dev/null; then xcrun clang "$@"; else cc "$@"; fi; }
cc_run -arch arm64 \
  "$ROOT_DIR/scripts/cogmaster-version-probe.c" -I"$COG/extract/include" \
  "$COG/extract/lib/libcogmaster.a" -o "$COG/probe"
probe_line="$("$COG/probe")"
echo "cogmaster probe: $probe_line"
expected="status=0 lib=$(pinned LF_COGMASTER_LIBRARY_VERSION) api=$(pinned LF_COGMASTER_API_VERSION) abi=$(pinned LF_COGMASTER_ABI_VERSION) behaviour=$(pinned LF_COGMASTER_BEHAVIOUR_REVISION) state=$(pinned LF_COGMASTER_STATE_VERSION)"
[[ "$probe_line" == "$expected" ]] || { echo "error: observed Cogmaster tuple differs from the pins" >&2; exit 1; }

# The receipt must agree with the pins (the checker compares it to the same data).
cmake "${OBSERVED_ARGS[@]}" -DMODE=verify -P "$ROOT_DIR/cmake/CheckCorePins.cmake"
echo 'core_pins_online: result=pass'
