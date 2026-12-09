#!/bin/sh
set -eu

usage() {
  printf '%s\n' \
    "Usage: $0 --preflight-only" \
    "       $0 --profile a78" \
    "       $0 --profile dmg" \
    "       $0 --validate-evidence" \
    "Runs the fail-closed Ubuntu 24.04 x86_64 API 7 consumer qualification."
}

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root_dir=$(CDPATH= cd -- "$script_dir/.." && pwd)
phase_dir="$root_dir/.planning/workstreams/macos-player/phases/07-exact-a78-and-dmg-consumer-qualification"
evidence_dir="$phase_dir/evidence"
evidence_file="$evidence_dir/07-01-linux-target-preflight.json"
base_image_id=sha256:7da97f743f397971f35dd21cd2d19a7da070a150e0cfa3eda559e71891ec7533
adapter="$root_dir/tests/installed-consumer/relocate-linux-denied-stage.sh"
toolchain_record="$evidence_dir/07-01-toolchain-image.txt"

docker_local() {
  command docker --context "$docker_context_name" "$@"
}

record_preflight() {
  status=$1
  reason=$2
  daemon_platform=${3:-}
  image_platform=${4:-}
  execution_mode=${5:-}
  probe_status=${6:-}
  probe_log=${7:-}
  docker_context_name=${8:-}
  docker_endpoint_kind=${9:-}
  mkdir -p "$evidence_dir"
  temp_record="$evidence_file.tmp.$$"
  if [ "$status" = supported ]; then
    cat > "$temp_record" <<EOF
{"schema":"libfuturo-linux-api7-preflight-v1","status":"supported","run_id":"${run_id:-not-run}","docker_context_name":"$docker_context_name","docker_endpoint_kind":"$docker_endpoint_kind","runner_scope":"local-host-docker-unix","docker_daemon_platform":"$daemon_platform","image_id":"$base_image_id","image_platform":"$image_platform","target_os":"ubuntu","target_version":"24.04","target_arch":"x86_64","execution_mode":"$execution_mode","network":"none","rootfs":"read-only","allowlist_mounts":1,"probe_read":true,"checkout_read_denied":true,"build_read_denied":true,"stage_read_denied":true,"tool_install":"none","source_fetch":"not_started"}
EOF
  else
    cat > "$temp_record" <<EOF
{"schema":"libfuturo-linux-api7-preflight-v1","status":"unsupported","run_id":"${run_id:-not-run}","reason":"$reason","docker_context_name":"$docker_context_name","docker_endpoint_kind":"$docker_endpoint_kind","runner_scope":"unknown","docker_daemon_platform":"$daemon_platform","image_id":"$base_image_id","image_platform":"$image_platform","execution_mode":"$execution_mode","probe_status":"$probe_status","probe_log":"$probe_log","source_fetch":"not_started"}
EOF
  fi
  if [ -n "${run_id:-}" ]; then
    run_preflight_record="$evidence_dir/$run_id-preflight.json"
    cp "$temp_record" "$run_preflight_record.tmp.$$"
    mv "$run_preflight_record.tmp.$$" "$run_preflight_record"
  fi
  mv "$temp_record" "$evidence_file"
  cat "$evidence_file"
}

preflight() {
  if ! command -v docker >/dev/null 2>&1; then
    record_preflight unsupported docker-cli-unavailable
    return 2
  fi
  if [ ! -x "$adapter" ]; then
    record_preflight unsupported isolation-adapter-unavailable
    return 2
  fi
  if [ -n "${DOCKER_HOST:-}" ] || [ -n "${DOCKER_CONTEXT:-}" ]; then
    record_preflight unsupported docker-environment-override-configured
    return 2
  fi
  docker_context_name=$(docker context show 2>/dev/null) || {
    record_preflight unsupported docker-context-unavailable
    return 2
  }
  case "$docker_context_name" in
    ''|*[!A-Za-z0-9._-]*)
      record_preflight unsupported unsafe-docker-context-name '' '' '' '' '' '' unavailable
      return 2
      ;;
  esac
  docker_endpoint=$(docker_local context inspect "$docker_context_name" \
    --format '{{.Endpoints.docker.Host}}' 2>/dev/null) || {
    record_preflight unsupported docker-context-endpoint-unavailable '' '' '' '' '' "$docker_context_name" unavailable
    return 2
  }
  case "$docker_endpoint" in
    unix://*) docker_endpoint_kind=unix ;;
    *) docker_endpoint_kind=nonlocal ;;
  esac
  if [ "$docker_endpoint_kind" != unix ]; then
    record_preflight unsupported docker-endpoint-not-local-unix '' '' '' '' '' "$docker_context_name" "$docker_endpoint_kind"
    return 2
  fi
  export DOCKER_CONTEXT="$docker_context_name"
  daemon_platform=$(docker_local info --format '{{.OSType}}/{{.Architecture}}' 2>/dev/null) || {
    record_preflight unsupported docker-daemon-unavailable '' '' '' '' '' "$docker_context_name" "$docker_endpoint_kind"
    return 2
  }
  case "$daemon_platform" in
    linux/aarch64|linux/arm64) execution_mode=emulated ;;
    linux/amd64|linux/x86_64) execution_mode=native ;;
    *)
      record_preflight unsupported unsupported-daemon-platform "$daemon_platform"
      return 2
      ;;
  esac
  image_record=$(docker_local image inspect --format '{{.Id}} {{.Os}}/{{.Architecture}}' \
    "$base_image_id" 2>/dev/null) || {
    record_preflight unsupported pinned-local-image-unavailable "$daemon_platform"
    return 2
  }
  set -- $image_record
  if [ "$#" -ne 2 ] || [ "$1" != "$base_image_id" ] || [ "$2" != linux/amd64 ]; then
    record_preflight unsupported pinned-local-image-mismatch "$daemon_platform" "${2:-}"
    return 2
  fi
  image_platform=$2
  run_root=$(mktemp -d "${TMPDIR:-/private/tmp}/libfuturo-linux-api7-preflight.XXXXXX") || {
    record_preflight unsupported scratch-unavailable "$daemon_platform" "$image_platform" "$execution_mode"
    return 2
  }
  allowlist_root="$run_root/allowlist"
  build_root="$run_root/build-root"
  stage_root="$run_root/original-stage"
  mkdir -p "$allowlist_root" "$build_root" "$stage_root"
  probe_token="libfuturo-linux-api7-probe-$$"
  printf '%s\n' "$probe_token" > "$allowlist_root/probe.archive"
  printf '%s\n' 'run-owned build sentinel' > "$build_root/build-sentinel"
  printf '%s\n' 'run-owned stage sentinel' > "$stage_root/stage-sentinel"
  if probe_result=$("$adapter" --preflight "$base_image_id" "$allowlist_root" \
      "$allowlist_root/probe.archive" "$root_dir/CMakeLists.txt" \
      "$build_root/build-sentinel" "$stage_root/stage-sentinel" 2>&1); then
    if [ "$probe_result" != supported ]; then
      probe_log="$evidence_dir/07-01-preflight-probe-failure-$(date -u '+%Y%m%dT%H%M%SZ')-$$.log"
      mkdir -p "$evidence_dir"
      printf '%s\n' "$probe_result" > "$probe_log"
      record_preflight unsupported unexpected-path-probe-output "$daemon_platform" \
        "$image_platform" "$execution_mode" unexpected "$probe_log"
      rm -rf "$run_root"
      return 2
    fi
  else
    probe_status=failed
    probe_log="$evidence_dir/07-01-preflight-probe-failure-$(date -u '+%Y%m%dT%H%M%SZ')-$$.log"
    mkdir -p "$evidence_dir"
    printf '%s\n' "$probe_result" > "$probe_log"
    record_preflight unsupported path-isolation-probe-failed "$daemon_platform" \
      "$image_platform" "$execution_mode" "$probe_status" "$probe_log"
    rm -rf "$run_root"
    return 2
  fi
  rm -rf "$run_root"
  record_preflight supported none "$daemon_platform" "$image_platform" "$execution_mode" passed \
    '' "$docker_context_name" "$docker_endpoint_kind"
}

source_fingerprint() (
  . "$root_dir/scripts/source-worktree-fingerprint.sh"
  source_worktree_fingerprint "$root_dir"
)

record_route_failure() {
  failure_stage=$1
  failure_status=$2
  shift 2
  failure_reason=$*
  route_evidence="$evidence_dir/$run_id"
  mkdir -p "$route_evidence/source-evidence" "$route_evidence/relocated-output"
  if [ -d "$run_root/source-evidence" ]; then
    cp -R "$run_root/source-evidence/." "$route_evidence/source-evidence/" 2>/dev/null || true
  fi
  if [ -d "$run_root/relocated-output" ]; then
    cp -R "$run_root/relocated-output/." "$route_evidence/relocated-output/" 2>/dev/null || true
  fi
  if [ -f "$run_root/preflight.json" ]; then
    cp "$run_root/preflight.json" "$route_evidence/preflight.json" 2>/dev/null || true
  elif [ -f "${run_preflight_record:-}" ]; then
    cp "$run_preflight_record" "$route_evidence/preflight.json" 2>/dev/null || true
  fi
  if [ -f "$toolchain_record" ]; then
    cp "$toolchain_record" "$route_evidence/toolchain-image-and-packages.txt" 2>/dev/null || true
  fi
  {
    printf 'status=failed\nstage=%s\nexit_status=%s\nreason=%s\n' \
      "$failure_stage" "$failure_status" "$failure_reason"
    printf 'source_commit=%s\n' "${source_commit:-not-captured}"
    printf 'source_fingerprint_before=%s\n' "${source_fp_before:-not-captured}"
    printf 'source_fingerprint_after_source_route=%s\n' "${source_fp_after:-not-captured}"
    printf 'source_fingerprint_after_relocated_route=%s\n' "${source_fp_final:-not-captured}"
    printf 'source_fetch_started=%s\n' "${source_fetch_started:-no}"
    printf 'retained_scratch=%s\n' "$run_root"
  } > "$route_evidence/${route_profile_name:-a78}-status.txt"
  printf 'error: %s (exit %s); retained evidence: %s; scratch: %s\n' \
    "$failure_reason" "$failure_status" "$route_evidence" "$run_root" >&2
}

toolchain_layers_match_base() {
  docker_local run --rm --pull=never --platform=linux/amd64 --network=none \
    --read-only --cap-drop=ALL --security-opt=no-new-privileges \
    --pids-limit=16 --memory=256m --entrypoint python3 "$1" -c \
    'import json, sys; base=json.loads(sys.argv[1]); toolchain=json.loads(sys.argv[2]); sys.exit(0 if base and len(toolchain)>len(base) and toolchain[:len(base)]==base else 1)' \
    "$2" "$3"
}

read_sha256_line() {
  awk 'NR == 1 && length($0) == 64 && $0 !~ /[^0-9a-f]/ { digest = $0 }
       END { if (NR != 1 || digest == "") exit 1; print digest }' "$1"
}

read_sha256sum_value() {
  awk 'NR == 1 && length($1) == 64 && $1 !~ /[^0-9a-f]/ { digest = $1 }
       END { if (NR != 1 || digest == "") exit 1; print digest }' "$1"
}

is_sha256_value() {
  [ "${#1}" -eq 64 ] || return 1
  case "$1" in *[!0-9a-f]*) return 1 ;; esac
}

ensure_toolchain() {
  base_rootfs_layers=$(docker_local image inspect --format '{{json .RootFS.Layers}}' "$base_image_id" 2>/dev/null) || {
    printf '%s\n' 'error: the pinned local Ubuntu image layers are unavailable' >&2
    return 2
  }
  if [ -f "$toolchain_record" ]; then
    saved_image=$(sed -n 's/^toolchain_image_id=//p' "$toolchain_record")
    saved_base=$(sed -n 's/^base_image_id=//p' "$toolchain_record")
    saved_base_layers=$(sed -n 's/^base_rootfs_layers=//p' "$toolchain_record")
    saved_toolchain_layers=$(sed -n 's/^toolchain_rootfs_layers=//p' "$toolchain_record")
    if [ "$saved_base" = "$base_image_id" ] &&
       [ -n "$saved_image" ] &&
       toolchain_info=$(docker_local image inspect --format '{{.Id}} {{.Os}}/{{.Architecture}} {{json .RootFS.Layers}}' \
         "$saved_image" 2>/dev/null); then
      set -- $toolchain_info
      if [ "$#" -eq 3 ] && [ "$1" = "$saved_image" ] &&
         [ "$2" = linux/amd64 ] &&
         { [ -z "$saved_toolchain_layers" ] || [ "$3" = "$saved_toolchain_layers" ]; } &&
         { [ -z "$saved_base_layers" ] || [ "$saved_base_layers" = "$base_rootfs_layers" ]; } &&
         toolchain_layers_match_base "$saved_image" "$base_rootfs_layers" "$3"; then
        toolchain_image_id=$saved_image
        toolchain_rootfs_layers=$3
        if [ -z "$saved_base_layers" ] || [ -z "$saved_toolchain_layers" ]; then
          printf 'base_rootfs_layers=%s\ntoolchain_rootfs_layers=%s\n' \
            "$base_rootfs_layers" "$toolchain_rootfs_layers" >> "$toolchain_record"
        fi
        return 0
      fi
    fi
  fi

  context="$run_root/toolchain-context"
  mkdir -p "$context"
  base_alias_tag="libfuturo-phase7-base:$run_id"
  if ! docker_local image tag "$base_image_id" "$base_alias_tag"; then
    printf '%s\n' 'error: could not create a run-owned local alias for the pinned Ubuntu image' >&2
    return 2
  fi
  alias_image_id=$(docker_local image inspect --format '{{.Id}}' "$base_alias_tag" 2>/dev/null) || {
    docker_local image rm "$base_alias_tag" >/dev/null 2>&1 || true
    printf '%s\n' 'error: run-owned Ubuntu image alias could not be verified' >&2
    return 2
  }
  if [ "$alias_image_id" != "$base_image_id" ]; then
    docker_local image rm "$base_alias_tag" >/dev/null 2>&1 || true
    printf '%s\n' 'error: run-owned Ubuntu image alias does not resolve to the pinned image ID' >&2
    return 2
  fi
  cat > "$context/Dockerfile" <<EOF
FROM $base_alias_tag
LABEL org.libfuturo.phase7.base-image="$base_image_id"
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    build-essential cmake ninja-build git ca-certificates python3 binutils pkg-config && \
    dpkg-query -W -f='\${binary:Package}\t\${Version}\n' \
      build-essential cmake ninja-build git ca-certificates python3 binutils pkg-config \
      > /usr/local/share/libfuturo-phase7-packages.tsv && \
    cp /etc/apt/sources.list.d/ubuntu.sources /usr/local/share/libfuturo-phase7-ubuntu.sources && \
    sha256sum /usr/local/share/libfuturo-phase7-ubuntu.sources \
      > /usr/local/share/libfuturo-phase7-apt-sources.sha256 && \
    rm -rf /var/lib/apt/lists/*
EOF
  toolchain_tag="libfuturo-phase7-toolchain:$(date -u '+%Y%m%d%H%M%S')-$$"
  buildx_config="$run_root/buildx-config"
  mkdir -p "$buildx_config"
  if ! BUILDX_CONFIG="$buildx_config" docker_local build --pull=false --platform=linux/amd64 --tag "$toolchain_tag" \
      "$context" > "$run_root/toolchain-build.log" 2>&1; then
    mkdir -p "$evidence_dir"
    cp "$run_root/toolchain-build.log" "$evidence_dir/07-01-toolchain-build-failed-$run_id.log"
    docker_local image rm "$base_alias_tag" >/dev/null 2>&1 || true
    printf '%s\n' 'error: disposable Ubuntu toolchain provisioning failed; source fetch has not started' >&2
    return 2
  fi
  alias_image_after=$(docker_local image inspect --format '{{.Id}}' "$base_alias_tag" 2>/dev/null) || alias_image_after=unavailable
  docker_local image rm "$base_alias_tag" >/dev/null 2>&1 || true
  if [ "$alias_image_after" != "$base_image_id" ]; then
    printf '%s\n' 'error: run-owned Ubuntu base alias changed during toolchain build' >&2
    return 2
  fi
  toolchain_image_id=$(docker_local image inspect --format '{{.Id}}' "$toolchain_tag")
  toolchain_info=$(docker_local image inspect --format '{{.Id}} {{.Os}}/{{.Architecture}} {{json .RootFS.Layers}}' \
    "$toolchain_image_id")
  set -- $toolchain_info
  if [ "$#" -ne 3 ] || [ "$1" != "$toolchain_image_id" ] ||
     [ "$2" != linux/amd64 ] || ! toolchain_layers_match_base "$toolchain_image_id" "$base_rootfs_layers" "$3"; then
    printf '%s\n' 'error: toolchain image layers do not prove ancestry from the pinned Ubuntu image' >&2
    return 2
  fi
  toolchain_rootfs_layers=$3
  {
    printf 'base_image_id=%s\n' "$base_image_id"
    printf 'base_rootfs_layers=%s\n' "$base_rootfs_layers"
    printf 'toolchain_image_id=%s\n' "$toolchain_image_id"
    printf 'toolchain_rootfs_layers=%s\n' "$toolchain_rootfs_layers"
    printf 'toolchain_tag=%s\n' "$toolchain_tag"
    printf 'toolchain_platform=linux/amd64\n'
    printf 'provisioner=apt-from-signed-Ubuntu-repositories\n'
    printf 'packages_begin\n'
    docker_local run --rm --pull=never --platform=linux/amd64 --network=none \
      --read-only --cap-drop=ALL --security-opt=no-new-privileges \
      --entrypoint /bin/cat "$toolchain_image_id" \
      /usr/local/share/libfuturo-phase7-packages.tsv
    printf 'packages_end\nrepositories_begin\n'
    docker_local run --rm --pull=never --platform=linux/amd64 --network=none \
      --read-only --cap-drop=ALL --security-opt=no-new-privileges \
      --entrypoint /bin/cat "$toolchain_image_id" \
      /usr/local/share/libfuturo-phase7-ubuntu.sources
    printf 'repositories_end\nrepository_source_digest='
    docker_local run --rm --pull=never --platform=linux/amd64 --network=none \
      --read-only --cap-drop=ALL --security-opt=no-new-privileges \
      --entrypoint /bin/cat "$toolchain_image_id" \
      /usr/local/share/libfuturo-phase7-apt-sources.sha256 | awk '{print $1}'
  } > "$toolchain_record"
}

run_a78() {
  route_profile_name=a78
  run_id="linux-api7-a78-$(date -u '+%Y%m%dT%H%M%SZ')-$$"
  if ! preflight; then
    printf '%s\n' 'error: target/path preflight did not pass; no source work was started' >&2
    return 2
  fi
  run_root=$(mktemp -d "${TMPDIR:-/private/tmp}/libfuturo-$run_id.XXXXXX") || {
    printf '%s\n' 'error: run-owned scratch is unavailable' >&2
    return 2
  }
  mkdir -p "$run_root/allowlist/consumer-source" "$run_root/source-build" \
    "$run_root/original-stage" "$run_root/relocated-output" \
    "$run_root/source-evidence"
  if [ -f "${run_preflight_record:-}" ]; then
    cp "$run_preflight_record" "$run_root/preflight.json"
  else
    printf '%s\n' 'error: run-scoped Docker preflight evidence is missing' >&2
    return 2
  fi
  # The downstream CMake file declares several unselected consumer targets
  # before the focused A78 tests. These configure-only sources must exist for
  # CMake generation, but only the two Muhtari A78 targets are built or run.
  for file in CMakeLists.txt muhtari_session.c muhtari_fixture.h muhtari_oracle.h \
      muhtari_two_button_fixture.h muhtari_select_fixture.h muhtari_select_oracle.h \
      muhtari_save.c muhtari_save_oracle.h nesturbator_session.c \
      nesturbator_load.c nesturbator_save_fixture.h nesturbator_save_oracle.h; do
    cp "$root_dir/tests/installed-consumer/$file" \
      "$run_root/allowlist/consumer-source/$file"
  done
  cp "$root_dir/tests/installed-consumer/CMakeLists.txt" \
    "$run_root/allowlist/consumer-source/CMakeLists.txt"
  cp "$root_dir/cmake/ExpectMuhtariOracleFailure.cmake" \
    "$run_root/allowlist/consumer-source/ExpectMuhtariOracleFailure.cmake"
  source_commit=$(git -C "$root_dir" rev-parse HEAD) || return 2
  source_fetch_started=no
  if ! source_fp_before=$(source_fingerprint 2> "$run_root/source-fingerprint-before.stderr"); then
    record_route_failure host-fingerprint-before-source 2 'could not compute the selected build-input fingerprint before source work'
    return 2
  fi
  if ! ensure_toolchain; then
    record_route_failure toolchain-provisioning 2 'Ubuntu toolchain provisioning did not pass identity checks'
    return 2
  fi
  if ! source_fp_before=$(source_fingerprint 2> "$run_root/source-fingerprint-before.stderr"); then
    record_route_failure host-fingerprint-before-source 2 'could not compute the selected build-input fingerprint after toolchain provisioning'
    return 2
  fi

  source_fetch_started=yes
  cat > "$run_root/source-run.sh" <<'SH'
#!/bin/sh
set -eu
expected_commit=$1
run_id=$2
source_root=/workspace
work_root=/run/work
build_root=$work_root/source-build
stage_root=$work_root/original-stage
output_root=$work_root/source-evidence
fixture_path=$work_root/allowlist/a78.bin
mkdir -p "$output_root"
mkdir -p /tmp/home
export HOME=/tmp/home
actual_commit=$(git -C "$source_root" rev-parse HEAD)
[ "$actual_commit" = "$expected_commit" ] || {
  printf '%s\n' 'read-only workspace commit differs from the host-bound source commit' >&2
  exit 3
}

copy_manifest="$output_root/consumer-source-copy-manifest.txt"
: > "$copy_manifest"
for file in CMakeLists.txt muhtari_session.c muhtari_fixture.h muhtari_oracle.h \
    muhtari_two_button_fixture.h muhtari_select_fixture.h muhtari_select_oracle.h \
    muhtari_save.c muhtari_save_oracle.h nesturbator_session.c \
    nesturbator_load.c nesturbator_save_fixture.h nesturbator_save_oracle.h; do
  source_file="$source_root/tests/installed-consumer/$file"
  copied_file="$work_root/allowlist/consumer-source/$file"
  cmp -s "$source_file" "$copied_file" || {
    printf 'allowlisted consumer source differs from read-only checkout: %s\n' "$file" >&2
    exit 4
  }
  sha256sum "$copied_file" >> "$copy_manifest"
done
cmp -s "$source_root/cmake/ExpectMuhtariOracleFailure.cmake" \
  "$work_root/allowlist/consumer-source/ExpectMuhtariOracleFailure.cmake" || {
  printf '%s\n' 'allowlisted Muhtari oracle helper differs from the read-only checkout' >&2
  exit 4
}
sha256sum "$work_root/allowlist/consumer-source/ExpectMuhtariOracleFailure.cmake" >> "$copy_manifest"

cmake -S "$source_root" -B "$build_root" -G Ninja \
  -DCMAKE_BUILD_TYPE=Debug -DBUILD_TESTING=ON \
  -DLIBFUTURO_ENABLE_MUHTARI=ON \
  -DLIBFUTURO_ENABLE_GABBABOY=OFF \
  -DLIBFUTURO_MUHTARI_API_REVISION=7 \
  -DLIBFUTURO_MUHTARI_A78_FIXTURE_FILE="$fixture_path" \
  -DCMAKE_INSTALL_PREFIX="$stage_root" \
  > "$output_root/configure.log" 2>&1
cmake --build "$build_root" --target muhtari_session --parallel 2 \
  > "$output_root/build.log" 2>&1
"$build_root/muhtari_session" --emit-fixture "$fixture_path" \
  > "$output_root/fixture-generation.log"
fixture_bytes=$(wc -c < "$fixture_path" | tr -d '[:space:]')
fixture_sha=$(sha256sum "$fixture_path" | awk '{print $1}')
[ "$fixture_bytes" = 16512 ] || {
  printf 'A78 fixture has %s bytes, expected 16512\n' "$fixture_bytes" >&2
  exit 4
}

regex='^(muhtari_session|muhtari_load_refusals|muhtari_frame_boundaries|muhtari_oracle_negative_control)$'
ctest --test-dir "$build_root" --show-only=json-v1 -R "$regex" \
  > "$output_root/source-ctest.inventory.json"
python3 - "$output_root/source-ctest.inventory.json" <<'PY'
import json, sys
expected = {
    "muhtari_session",
    "muhtari_load_refusals",
    "muhtari_frame_boundaries",
    "muhtari_oracle_negative_control",
}
with open(sys.argv[1], encoding="utf-8") as stream:
    names = [item["name"] for item in json.load(stream).get("tests", [])]
if len(names) != len(set(names)) or set(names) != expected:
    raise SystemExit(f"source CTest inventory mismatch: {names!r}")
PY
binary="$build_root/muhtari_session"
ninja -C "$build_root" -t commands muhtari_session \
  > "$output_root/source-command-list.txt"
python3 - "$output_root/source-command-list.txt" "$output_root/source-link.txt" <<'PY'
import pathlib, re, sys
commands_path, link_path = map(pathlib.Path, sys.argv[1:])
commands = commands_path.read_text(encoding="utf-8").splitlines()
links = [command for command in commands
         if re.search(r"\s-o\s+muhtari_session(?:\s|$)", command)]
if len(links) != 1:
    raise SystemExit(f"expected one Ninja link command for muhtari_session; found {len(links)}")
link_path.write_text(links[0] + "\n", encoding="utf-8")
PY
link_file="$output_root/source-link.txt"
[ -s "$binary" ] && [ -s "$link_file" ]
binary_before=$(sha256sum "$binary" | awk '{print $1}')
ctest --test-dir "$build_root" -R "$regex" --verbose \
  --output-on-failure --output-junit "$output_root/source-ctest.junit.xml" \
  > "$output_root/source-ctest.log" 2>&1
binary_after=$(sha256sum "$binary" | awk '{print $1}')
[ "$binary_before" = "$binary_after" ] || {
  printf '%s\n' 'source consumer binary changed during the CTest route' >&2
  exit 5
}
fixture_sha_after=$(sha256sum "$fixture_path" | awk '{print $1}')
[ "$fixture_sha_after" = "$fixture_sha" ] || {
  printf '%s\n' 'shared A78 fixture changed during the source consumer route' >&2
  exit 5
}
python3 - "$output_root/source-ctest.inventory.json" \
  "$output_root/source-ctest.junit.xml" "$output_root/source-ctest.log" \
  "$output_root/source-archives.json" "$link_file" "$build_root" <<'PY'
import hashlib, json, os, re, shlex, sys, xml.etree.ElementTree as ET
inventory_path, junit_path, log_path, archive_path, link_path, build_root = sys.argv[1:]
expected = {
    "muhtari_session",
    "muhtari_load_refusals",
    "muhtari_frame_boundaries",
    "muhtari_oracle_negative_control",
}
with open(inventory_path, encoding="utf-8") as stream:
    inventory_names = {item["name"] for item in json.load(stream).get("tests", [])}
root = ET.parse(junit_path).getroot()
junit_names = {case.get("name", "") for case in root.iter("testcase")}
if inventory_names != expected or junit_names != expected:
    raise SystemExit("source inventory and JUnit names differ from the exact route")
for suite in [root, *list(root.iter("testsuite"))]:
    if suite.tag in ("testsuite", "testsuites"):
        if any(int(suite.get(k, "0")) != 0 for k in ("failures", "errors", "skipped")):
            raise SystemExit("source JUnit includes failed, errored, or skipped tests")
with open(log_path, encoding="utf-8", errors="replace") as stream:
    rows = re.findall(r"^\s*\d+/\d+\s+Test\s+#\d+:\s+([A-Za-z0-9_.-]+)\s+\.+\s*(Passed|Failed|Not Run)(?:\s|$)", stream.read(), re.M)
if {name for name, _ in rows} != expected or len(rows) != len(expected) or any(status != "Passed" for _, status in rows):
    raise SystemExit("source CTest log does not show exactly four passed selected tests")
with open(link_path, encoding="utf-8") as stream:
    tokens = shlex.split(stream.read())
archives = sorted({
    os.path.realpath(token if os.path.isabs(token) else os.path.join(build_root, token))
    for token in tokens
    if token.endswith(".a") and os.path.isfile(
        token if os.path.isabs(token) else os.path.join(build_root, token)
    )
})
required = {"liblibfuturo.a", "libmuhtari.a", "libnesturbator.a"}
if not required.issubset({os.path.basename(path) for path in archives}):
    raise SystemExit(f"source link omitted pinned static archives: {archives!r}")
if any(not path.startswith("/run/work/source-build/") for path in archives):
    raise SystemExit(f"source link resolved an archive outside the fresh build: {archives!r}")
records = [{"path": path, "sha256": hashlib.sha256(open(path, "rb").read()).hexdigest()} for path in archives]
with open(archive_path, "w", encoding="utf-8") as stream:
    json.dump({"link_command": open(link_path, encoding="utf-8").read().strip(), "archives": records}, stream, indent=2)
    stream.write("\n")
PY
cmake --install "$build_root" --prefix "$stage_root" \
  > "$output_root/install.log" 2>&1
python3 - "$stage_root" "$output_root/source-package-metadata.json" <<'PY'
import hashlib, json, pathlib, sys
prefix, destination = map(pathlib.Path, sys.argv[1:])
package = prefix / "lib/cmake/libfuturo"
required = {"libfuturoConfig.cmake", "libfuturoConfigVersion.cmake",
            "libfuturoTargets.cmake"}
files = sorted(path for path in package.rglob("*") if path.is_file())
if not required.issubset({path.name for path in files}):
    raise SystemExit(f"installed LibFuturo package metadata is incomplete: {files!r}")
records = [{"path": path.relative_to(package).as_posix(),
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
           for path in files]
destination.write_text(json.dumps({"schema": "libfuturo-cmake-package-metadata-v1",
                                  "files": records}, indent=2, sort_keys=True) + "\n",
                       encoding="utf-8")
PY
mv "$stage_root" "$work_root/moved-prefix"
core_revision=$(git -C "$build_root/_deps/muhtari-src" rev-parse HEAD)
[ "$core_revision" = d5fd241e3f4d701d73867cc2e465c56a6fe6793d ] || {
  printf 'unexpected Muhtari revision: %s\n' "$core_revision" >&2
  exit 6
}
core_status=$(git -C "$build_root/_deps/muhtari-src" status --porcelain=v1 --untracked-files=all)
[ -z "$core_status" ] || {
  printf '%s\n' 'pinned Muhtari source worktree is not clean' >&2
  exit 6
}
binary_sha=$(sha256sum "$binary" | awk '{print $1}')
printf 'fixture_path=run-owned/allowlist/a78.bin\nfixture_bytes=%s\nfixture_sha256=%s\n' \
  "$fixture_bytes" "$fixture_sha" > "$output_root/fixture-identity.txt"
sha256sum "$source_root/tests/installed-consumer/muhtari_session.c" \
  "$source_root/tests/installed-consumer/muhtari_fixture.h" \
  "$source_root/tests/installed-consumer/muhtari_oracle.h" \
  "$source_root/cmake/ExpectMuhtariOracleFailure.cmake" \
  > "$output_root/fixture-builder-oracle-source-sha256.txt"
printf '%s\n' "$binary_sha" > "$output_root/source-consumer.sha256"
printf 'run_id=%s\nsource_commit=%s\nsource_fingerprint_authority=host-selected-build-inputs\nworkspace_mount=/workspace-read-only\ncontainer_git_commit=%s\ncore_origin=https://github.com/szTheory/muhtari.git\ncore_version=0.10.0\ncore_revision=%s\nprofile=muhtari-ntsc-v1\nconfiguration=muhtari-ntsc-joystick-default\napi_revision=7\nfixture_bytes=%s\nfixture_sha256=%s\nsource_consumer_sha256=%s\n' \
  "$run_id" "$actual_commit" "$actual_commit" \
  "$core_revision" "$fixture_bytes" "$fixture_sha" "$binary_sha" \
  > "$output_root/source-route.txt"
{
  printf 'cmake='; cmake --version | sed -n '1p'
  printf 'ctest='; ctest --version | sed -n '1p'
  printf 'ninja='; ninja --version
  printf 'compiler='; gcc --version | sed -n '1p'
  printf 'git='; git --version
} > "$output_root/tool-versions.txt"
SH
  if docker_local run --rm --pull=never --platform=linux/amd64 --network=bridge \
      --read-only --cap-drop=ALL --security-opt=no-new-privileges \
      --pids-limit=128 --memory=6g --cpus=2 \
      --tmpfs /tmp:rw,exec,nosuid,nodev,size=512m \
      --mount "type=bind,source=$root_dir,target=/workspace,readonly" \
      --mount "type=bind,source=$run_root,target=/run/work" \
      --mount "type=bind,source=$run_root/allowlist/consumer-source,target=/run/work/allowlist/consumer-source,readonly" \
      --mount "type=bind,source=$run_root/source-run.sh,target=/run/source-run.sh,readonly" \
      --entrypoint /bin/sh "$toolchain_image_id" \
      /run/source-run.sh "$source_commit" "$run_id"; then
    :
  else
    rc=$?
    record_route_failure source-consumer "$rc" 'source build or consumer route failed'
    return "$rc"
  fi
  if ! source_fp_after=$(source_fingerprint 2> "$run_root/source-fingerprint-after-source.stderr"); then
    record_route_failure host-fingerprint-after-source 2 'could not compute the selected build-input fingerprint after the source route'
    return 2
  fi
  if [ "$source_fp_after" != "$source_fp_before" ]; then
    record_route_failure host-fingerprint-after-source 2 'selected build-input fingerprint changed during the source route'
    return 2
  fi

  output_root="$run_root/relocated-output"
  if "$adapter" --verify-consumer "$toolchain_image_id" \
      "$run_root/moved-prefix" "$run_root/allowlist" "$output_root" \
      "$root_dir" "$run_root/source-build" "$run_root/original-stage"; then
    :
  else
    rc=$?
    record_route_failure relocated-consumer "$rc" 'relocated consumer route failed'
    return "$rc"
  fi
  if ! cmp -s "$run_root/source-evidence/source-package-metadata.json" \
      "$output_root/package-metadata.json"; then
    record_route_failure package-metadata-comparison 2 'source and moved package metadata differ'
    return 2
  fi
  if ! source_consumer_sha=$(read_sha256_line "$run_root/source-evidence/source-consumer.sha256") ||
     ! relocated_consumer_sha=$(read_sha256_line "$output_root/consumer.sha256"); then
    record_route_failure consumer-binary-identity 2 'source or relocated consumer digest is not one valid SHA-256 value'
    return 2
  fi

  if ! source_fp_final=$(source_fingerprint 2> "$run_root/source-fingerprint-after-relocated.stderr"); then
    record_route_failure host-fingerprint-after-relocated 2 'could not compute the selected build-input fingerprint after the relocated route'
    return 2
  fi
  if [ "$source_fp_final" != "$source_fp_before" ]; then
    record_route_failure host-fingerprint-after-relocated 2 'selected build-input fingerprint changed during the relocated route'
    return 2
  fi
  source_fp_after=$source_fp_final

  source_fixture_bytes=$(sed -n 's/^fixture_bytes=//p' "$run_root/source-evidence/fixture-identity.txt")
  source_fixture_sha=$(sed -n 's/^fixture_sha256=//p' "$run_root/source-evidence/fixture-identity.txt")
  relocated_fixture_sha=$(awk 'NR == 1 { print $1 }' "$output_root/fixture.sha256")
  if [ "$source_fixture_bytes" != 16512 ] ||
     ! is_sha256_value "$source_fixture_sha" ||
     ! is_sha256_value "$relocated_fixture_sha" ||
     [ "$source_fixture_sha" != "$relocated_fixture_sha" ]; then
    printf 'status=failed\nsource_fixture_bytes=%s\nsource_fixture_sha256=%s\nrelocated_fixture_sha256=%s\n' \
      "$source_fixture_bytes" "$source_fixture_sha" "$relocated_fixture_sha" \
      > "$run_root/source-evidence/fixture-comparison.txt"
    record_route_failure fixture-identity-comparison 2 'source and relocated consumers did not use the same 16,512-byte A78 fixture'
    return 2
  fi
  printf 'status=matched\nfixture_bytes=%s\nsource_fixture_sha256=%s\nrelocated_fixture_sha256=%s\n' \
    "$source_fixture_bytes" "$source_fixture_sha" "$relocated_fixture_sha" \
    > "$run_root/source-evidence/fixture-comparison.txt"

  cat > "$run_root/compare-archives.py" <<'PY'
import json, os, re, sys
source_path, relocated_path = sys.argv[1:]
required = {"liblibfuturo.a", "libmuhtari.a", "libnesturbator.a"}
def archive_map(path):
    with open(path, encoding="utf-8") as stream:
        records = json.load(stream).get("archives", [])
    result = {}
    for record in records:
        name = os.path.basename(record.get("path", ""))
        digest = record.get("sha256", "")
        if not name or name in result or not re.fullmatch(r"[0-9a-f]{64}", digest):
            raise SystemExit(f"invalid or duplicate archive identity in {path}: {record!r}")
        result[name] = digest
    return result
source = archive_map(source_path)
relocated = archive_map(relocated_path)
if not required.issubset(source) or not required.issubset(relocated):
    raise SystemExit("source or relocated link omitted a required LibFuturo/Muhtari/Nesturbator archive")
if source != relocated:
    raise SystemExit(f"source and relocated archive identities differ: source={source!r} relocated={relocated!r}")
print(json.dumps({"status": "matched", "required_archives": sorted(required),
                  "source_archives": source, "relocated_archives": relocated},
                 indent=2, sort_keys=True))
PY
  if ! docker_local run --rm --pull=never --platform=linux/amd64 --network=none \
      --read-only --cap-drop=ALL --security-opt=no-new-privileges --pids-limit=16 --memory=256m \
      --mount "type=bind,source=$run_root/source-evidence,target=/run/source,readonly" \
      --mount "type=bind,source=$output_root,target=/run/relocated,readonly" \
      --mount "type=bind,source=$run_root/compare-archives.py,target=/run/compare-archives.py,readonly" \
      --entrypoint python3 "$toolchain_image_id" /run/compare-archives.py \
      /run/source/source-archives.json /run/relocated/archive-identities.json \
      > "$run_root/source-evidence/archive-comparison.json"; then
    record_route_failure archive-identity-comparison 2 'source and relocated static archive identity comparison failed'
    return 2
  fi

  route_evidence="$evidence_dir/$run_id"
  mkdir -p "$route_evidence"
  cp "$run_root/source-evidence/source-route.txt" "$route_evidence/a78-source-route.txt"
  cp "$run_root/source-evidence/consumer-source-copy-manifest.txt" "$route_evidence/a78-consumer-source-copy-manifest.txt"
  cp "$run_root/preflight.json" "$route_evidence/a78-preflight.json"
  printf 'source_commit=%s\nsource_fingerprint_scope=CMakeLists.txt,cmake/,src/,include/,scripts/,tests/\nsource_fingerprint_before=%s\nsource_fingerprint_after_source_route=%s\nsource_fingerprint_after_relocated_route=%s\nworkspace_mount=read-only\n' \
    "$source_commit" "$source_fp_before" "$source_fp_after" "$source_fp_final" \
    > "$route_evidence/a78-source-worktree-identity.txt"
  cp "$run_root/source-evidence/source-archives.json" "$route_evidence/a78-source-archives.json"
  cp "$run_root/source-evidence/source-consumer.sha256" "$route_evidence/a78-source-consumer.sha256"
  cp "$run_root/source-evidence/source-package-metadata.json" "$route_evidence/a78-source-package-metadata.json"
  cp "$output_root/package-metadata.json" "$route_evidence/a78-relocated-package-metadata.json"
  cp "$run_root/source-evidence/fixture-builder-oracle-source-sha256.txt" "$route_evidence/a78-fixture-builder-oracle-source-sha256.txt"
  cp "$run_root/source-evidence/fixture-identity.txt" "$route_evidence/a78-fixture-identity.txt"
  cp "$run_root/source-evidence/fixture-comparison.txt" "$route_evidence/a78-fixture-comparison.txt"
  cp "$run_root/source-evidence/archive-comparison.json" "$route_evidence/a78-archive-comparison.json"
  cp "$run_root/source-evidence/tool-versions.txt" "$route_evidence/tool-versions.txt"
  cp "$run_root/source-evidence/source-ctest.inventory.json" "$route_evidence/a78-source-ctest.inventory.json"
  cp "$run_root/source-evidence/source-ctest.junit.xml" "$route_evidence/a78-source-ctest.junit.xml"
  cp "$run_root/source-evidence/source-ctest.log" "$route_evidence/a78-source-ctest.log"
  cp "$run_root/source-evidence/configure.log" "$route_evidence/a78-source-configure.log"
  cp "$run_root/source-evidence/build.log" "$route_evidence/a78-source-build.log"
  cp "$output_root/driver.stdout" "$route_evidence/a78-relocated-driver.stdout"
  cp "$output_root/inventory.json" "$route_evidence/a78-relocated-ctest.inventory.json"
  cp "$output_root/results.junit.xml" "$route_evidence/a78-relocated-ctest.junit.xml"
  cp "$output_root/ctest.log" "$route_evidence/a78-relocated-ctest.log"
  cp "$output_root/archive-identities.json" "$route_evidence/a78-relocated-archives.json"
  cp "$output_root/consumer.sha256" "$route_evidence/a78-relocated-consumer.sha256"
  cp "$output_root/fixture.sha256" "$route_evidence/a78-relocated-fixture.sha256"
  cp "$output_root/link.txt" "$route_evidence/a78-relocated-link.txt"
  cp "$toolchain_record" "$route_evidence/toolchain-image-and-packages.txt"
  cat > "$route_evidence/a78-status.txt" <<EOF
status=passed
execution=local-$execution_mode-Ubuntu-24.04-x86_64
run_id=$run_id
source_commit=$source_commit
source_fingerprint=$source_fp_after
source_fingerprint_scope=CMakeLists.txt,cmake/,src/,include/,scripts/,tests/
core_origin=https://github.com/szTheory/muhtari.git
core_version=0.10.0
core_revision=d5fd241e3f4d701d73867cc2e465c56a6fe6793d
profile=muhtari-ntsc-v1
configuration=muhtari-ntsc-joystick-default
api_revision=7
fixture_identity=matched
fixture_bytes=16512
fixture_sha256=$source_fixture_sha
archive_identities=matched
package_metadata=matched
source_consumer_sha256=$source_consumer_sha
relocated_consumer_sha256=$relocated_consumer_sha
runner_scope=local-host-docker-unix
docker_context_name=$docker_context_name
docker_endpoint_kind=$docker_endpoint_kind
source_tests=4/4-passed
relocated_tests=4/4-passed
hosted=not-run
desktop=not-run
hardware=not-run
EOF
  rm -rf "$run_root"
  printf 'A78 source and relocated public consumers passed; evidence: %s\n' "$route_evidence"
}

run_dmg() {
  route_profile_name=dmg
  run_id="linux-api7-dmg-$(date -u '+%Y%m%dT%H%M%SZ')-$$"
  if ! preflight; then
    printf '%s\n' 'error: target/path preflight did not pass; no source work was started' >&2
    return 2
  fi
  run_root=$(mktemp -d "${TMPDIR:-/private/tmp}/libfuturo-$run_id.XXXXXX") || {
    printf '%s\n' 'error: run-owned scratch is unavailable' >&2
    return 2
  }
  mkdir -p "$run_root/allowlist/consumer-source" "$run_root/source-build" \
    "$run_root/original-stage" "$run_root/relocated-output" \
    "$run_root/source-evidence"
  if [ -f "${run_preflight_record:-}" ]; then
    cp "$run_preflight_record" "$run_root/preflight.json"
  else
    printf '%s\n' 'error: run-scoped Docker preflight evidence is missing' >&2
    return 2
  fi
  # These headers are declared by the consumer target for CMake generation;
  # only the exact DMG test names below are built and executed.
  for file in CMakeLists.txt gabbaboy_session.c gabbaboy_fixture.h \
      gabbaboy_oracle.h gabbaboy_mbc5_fixture.h gabbaboy_mbc5_oracle.h \
      gabbaboy_cgb_mbc5_fixture.h gabbaboy_cgb_mbc5_oracle.h \
      gabbaboy_cgb_mbc1_fixture.h gabbaboy_cgb_mbc1_oracle.h \
      nesturbator_save_fixture.h; do
    cp "$root_dir/tests/installed-consumer/$file" \
      "$run_root/allowlist/consumer-source/$file"
  done
  cp "$root_dir/tests/installed-consumer/CMakeLists.txt" \
    "$run_root/allowlist/consumer-source/CMakeLists.txt"
  cp "$root_dir/cmake/ExpectGabbaBoyOracleFailure.cmake" \
    "$run_root/allowlist/consumer-source/ExpectGabbaBoyOracleFailure.cmake"
  source_commit=$(git -C "$root_dir" rev-parse HEAD) || return 2
  source_fetch_started=no
  if ! source_fp_before=$(source_fingerprint 2> "$run_root/source-fingerprint-before.stderr"); then
    record_route_failure host-fingerprint-before-source 2 'could not compute selected build-input fingerprint before source work'
    return 2
  fi
  if ! ensure_toolchain; then
    record_route_failure toolchain-provisioning 2 'Ubuntu toolchain provisioning did not pass identity checks'
    return 2
  fi
  if ! source_fp_before=$(source_fingerprint 2> "$run_root/source-fingerprint-before.stderr"); then
    record_route_failure host-fingerprint-before-source 2 'could not compute selected build-input fingerprint after toolchain provisioning'
    return 2
  fi

  source_fetch_started=yes
  cat > "$run_root/source-run.sh" <<'SH'
#!/bin/sh
set -eu
expected_commit=$1
run_id=$2
source_root=/workspace
work_root=/run/work
build_root=$work_root/source-build
stage_root=$work_root/original-stage
output_root=$work_root/source-evidence
fixture_path=$work_root/allowlist/gabbaboy-dmg-battery.bin
mkdir -p "$output_root" /tmp/home
export HOME=/tmp/home
actual_commit=$(git -C "$source_root" rev-parse HEAD)
[ "$actual_commit" = "$expected_commit" ] || {
  printf '%s\n' 'read-only workspace commit differs from the host-bound source commit' >&2
  exit 3
}

copy_manifest="$output_root/consumer-source-copy-manifest.txt"
: > "$copy_manifest"
for file in CMakeLists.txt gabbaboy_session.c gabbaboy_fixture.h \
    gabbaboy_oracle.h gabbaboy_mbc5_fixture.h gabbaboy_mbc5_oracle.h \
    gabbaboy_cgb_mbc5_fixture.h gabbaboy_cgb_mbc5_oracle.h \
    gabbaboy_cgb_mbc1_fixture.h gabbaboy_cgb_mbc1_oracle.h \
    nesturbator_save_fixture.h; do
  source_file="$source_root/tests/installed-consumer/$file"
  copied_file="$work_root/allowlist/consumer-source/$file"
  cmp -s "$source_file" "$copied_file" || {
    printf 'allowlisted consumer source differs from read-only checkout: %s\n' "$file" >&2
    exit 4
  }
  sha256sum "$copied_file" >> "$copy_manifest"
done
cmp -s "$source_root/cmake/ExpectGabbaBoyOracleFailure.cmake" \
  "$work_root/allowlist/consumer-source/ExpectGabbaBoyOracleFailure.cmake" || {
  printf '%s\n' 'allowlisted GabbaBoy oracle helper differs from read-only checkout' >&2
  exit 4
}
sha256sum "$work_root/allowlist/consumer-source/ExpectGabbaBoyOracleFailure.cmake" >> "$copy_manifest"

cmake -S "$source_root" -B "$build_root" -G Ninja \
  -DCMAKE_BUILD_TYPE=Debug -DBUILD_TESTING=ON \
  -DLIBFUTURO_ENABLE_MUHTARI=OFF \
  -DLIBFUTURO_ENABLE_GABBABOY=ON \
  > "$output_root/configure.log" 2>&1
cmake --build "$build_root" --target gabbaboy_source_consumer --parallel 2 \
  > "$output_root/build.log" 2>&1
consumer="$build_root/gabbaboy_source_consumer"
"$consumer" --emit-battery-fixture "$fixture_path" \
  > "$output_root/fixture-generation.log"
fixture_bytes=$(wc -c < "$fixture_path" | tr -d '[:space:]')
fixture_sha=$(sha256sum "$fixture_path" | awk '{print $1}')
[ "$fixture_bytes" = 32768 ] || {
  printf 'generated DMG battery fixture has %s bytes, expected 32768\n' "$fixture_bytes" >&2
  exit 4
}

regex='^(gabbaboy_source_session|gabbaboy_source_input_stop|gabbaboy_source_refusals|gabbaboy_source_boundaries|gabbaboy_source_battery_media|gabbaboy_source_battery_refusals|gabbaboy_source_battery_oracle_controls)$'
ctest --test-dir "$build_root" --show-only=json-v1 -R "$regex" \
  > "$output_root/source-ctest.inventory.json"
python3 - "$output_root/source-ctest.inventory.json" <<'PY'
import json, sys
expected = {
    "gabbaboy_source_session",
    "gabbaboy_source_input_stop",
    "gabbaboy_source_refusals",
    "gabbaboy_source_boundaries",
    "gabbaboy_source_battery_media",
    "gabbaboy_source_battery_refusals",
    "gabbaboy_source_battery_oracle_controls",
}
with open(sys.argv[1], encoding="utf-8") as stream:
    names = [item["name"] for item in json.load(stream).get("tests", [])]
if len(names) != len(set(names)) or set(names) != expected:
    raise SystemExit(f"source DMG CTest inventory mismatch: {names!r}")
PY
ninja -C "$build_root" -t commands gabbaboy_source_consumer \
  > "$output_root/source-command-list.txt"
python3 - "$output_root/source-command-list.txt" "$output_root/source-link.txt" <<'PY'
import pathlib, re, sys
commands_path, link_path = map(pathlib.Path, sys.argv[1:])
commands = commands_path.read_text(encoding="utf-8").splitlines()
links = [command for command in commands
         if re.search(r"\s-o\s+gabbaboy_source_consumer(?:\s|$)", command)]
if len(links) != 1:
    raise SystemExit(f"expected one Ninja link command for gabbaboy_source_consumer; found {len(links)}")
link_path.write_text(links[0] + "\n", encoding="utf-8")
PY
[ -s "$consumer" ] && [ -s "$output_root/source-link.txt" ]
consumer_before=$(sha256sum "$consumer" | awk '{print $1}')
ctest --test-dir "$build_root" -R "$regex" --verbose \
  --output-on-failure --output-junit "$output_root/source-ctest.junit.xml" \
  > "$output_root/source-ctest.log" 2>&1
consumer_after=$(sha256sum "$consumer" | awk '{print $1}')
[ "$consumer_before" = "$consumer_after" ] || {
  printf '%s\n' 'source consumer binary changed during the DMG CTest route' >&2
  exit 5
}
fixture_sha_after=$(sha256sum "$fixture_path" | awk '{print $1}')
[ "$fixture_sha_after" = "$fixture_sha" ] || {
  printf '%s\n' 'generated DMG fixture changed during the source route' >&2
  exit 5
}
python3 - "$output_root/source-ctest.inventory.json" \
  "$output_root/source-ctest.junit.xml" "$output_root/source-ctest.log" \
  "$output_root/source-archives.json" "$output_root/source-link.txt" "$build_root" <<'PY'
import hashlib, json, os, re, shlex, sys, xml.etree.ElementTree as ET
inventory_path, junit_path, log_path, archive_path, link_path, build_root = sys.argv[1:]
expected = {
    "gabbaboy_source_session",
    "gabbaboy_source_input_stop",
    "gabbaboy_source_refusals",
    "gabbaboy_source_boundaries",
    "gabbaboy_source_battery_media",
    "gabbaboy_source_battery_refusals",
    "gabbaboy_source_battery_oracle_controls",
}
with open(inventory_path, encoding="utf-8") as stream:
    inventory_names = [item["name"] for item in json.load(stream).get("tests", [])]
root = ET.parse(junit_path).getroot()
junit_names = [case.get("name", "") for case in root.iter("testcase")]
for suite in [root, *list(root.iter("testsuite"))]:
    if suite.tag in ("testsuite", "testsuites") and any(
        int(suite.get(key, "0")) != 0 for key in ("failures", "errors", "skipped")
    ):
        raise SystemExit("source DMG JUnit includes failed, errored, or skipped tests")
with open(log_path, encoding="utf-8", errors="replace") as stream:
    rows = re.findall(r"^\s*\d+/\d+\s+Test\s+#\d+:\s+([A-Za-z0-9_.-]+)\s+\.+\s*(Passed|Failed|Not Run)(?:\s|$)", stream.read(), re.M)
if len(inventory_names) != len(set(inventory_names)) or set(inventory_names) != expected:
    raise SystemExit(f"source DMG inventory mismatch: {inventory_names!r}")
if len(junit_names) != len(set(junit_names)) or set(junit_names) != expected:
    raise SystemExit(f"source DMG JUnit names differ: {junit_names!r}")
if {name for name, _ in rows} != expected or len(rows) != len(expected) or any(status != "Passed" for _, status in rows):
    raise SystemExit("source DMG CTest log does not show exactly seven passed selected tests")
with open(link_path, encoding="utf-8") as stream:
    tokens = shlex.split(stream.read())
archives = sorted({
    os.path.realpath(token if os.path.isabs(token) else os.path.join(build_root, token))
    for token in tokens
    if token.endswith(".a") and os.path.isfile(
        token if os.path.isabs(token) else os.path.join(build_root, token)
    )
})
required = {"liblibfuturo.a", "libgabbaboy_core.a", "libnesturbator.a"}
if not required.issubset({os.path.basename(path) for path in archives}):
    raise SystemExit(f"source DMG link omitted required pinned archives: {archives!r}")
if any(not path.startswith("/run/work/source-build/") for path in archives):
    raise SystemExit(f"source DMG link resolved outside fresh build: {archives!r}")
records = [{"path": path, "sha256": hashlib.sha256(open(path, "rb").read()).hexdigest()} for path in archives]
with open(archive_path, "w", encoding="utf-8") as stream:
    json.dump({"link_command": open(link_path, encoding="utf-8").read().strip(), "archives": records}, stream, indent=2, sort_keys=True)
    stream.write("\n")
PY
cmake --install "$build_root" --prefix "$stage_root" \
  > "$output_root/install.log" 2>&1
python3 - "$stage_root" "$output_root/source-package-metadata.json" <<'PY'
import hashlib, json, pathlib, sys
prefix, destination = map(pathlib.Path, sys.argv[1:])
package = prefix / "lib/cmake/libfuturo"
required = {"libfuturoConfig.cmake", "libfuturoConfigVersion.cmake",
            "libfuturoTargets.cmake"}
files = sorted(path for path in package.rglob("*") if path.is_file())
if not required.issubset({path.name for path in files}):
    raise SystemExit(f"installed LibFuturo package metadata is incomplete: {files!r}")
records = [{"path": path.relative_to(package).as_posix(),
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
           for path in files]
destination.write_text(json.dumps({"schema": "libfuturo-cmake-package-metadata-v1",
                                  "files": records}, indent=2, sort_keys=True) + "\n",
                       encoding="utf-8")
PY
mv "$stage_root" "$work_root/moved-prefix"
core_source=$(sed -n 's/^GabbaBoy_SOURCE_DIR:STATIC=//p' "$build_root/CMakeCache.txt")
[ -d "$core_source" ] || {
  printf '%s\n' 'CMake did not expose its pinned GabbaBoy source directory' >&2
  exit 6
}
core_origin=$(git -C "$core_source" remote get-url origin)
core_revision=$(git -C "$core_source" rev-parse HEAD)
core_status=$(git -C "$core_source" status --porcelain=v1 --untracked-files=all --ignore-submodules=none)
[ "$core_origin" = https://github.com/szTheory/gabbaboy.git ] &&
[ "$core_revision" = a3f3390451f9a893aa47475f15a722ada86daaa6 ] &&
[ -z "$core_status" ] || {
  printf 'unexpected GabbaBoy source identity origin=%s revision=%s status=%s\n' \
    "$core_origin" "$core_revision" "$core_status" >&2
  exit 6
}
binary_sha=$(sha256sum "$consumer" | awk '{print $1}')
printf 'fixture_path=run-owned/allowlist/gabbaboy-dmg-battery.bin\nfixture_bytes=%s\nfixture_sha256=%s\n' \
  "$fixture_bytes" "$fixture_sha" > "$output_root/fixture-identity.txt"
printf '%s\n' "$binary_sha" > "$output_root/source-consumer.sha256"
sha256sum "$source_root/tests/installed-consumer/gabbaboy_session.c" \
  "$source_root/tests/installed-consumer/gabbaboy_fixture.h" \
  "$source_root/tests/installed-consumer/gabbaboy_oracle.h" \
  "$source_root/cmake/ExpectGabbaBoyOracleFailure.cmake" \
  > "$output_root/fixture-builder-oracle-source-sha256.txt"
printf 'run_id=%s\nsource_commit=%s\nsource_fingerprint_authority=host-selected-build-inputs\nworkspace_mount=/workspace-read-only\ncontainer_git_commit=%s\ncore_origin=%s\ncore_version=0.3.0\ncore_revision=%s\nprofile=gabbaboy-dmg-v1\nconfiguration=gabbaboy-dmg-default\napi_revision=7\nfixture_bytes=%s\nfixture_sha256=%s\nsource_consumer_sha256=%s\n' \
  "$run_id" "$actual_commit" "$actual_commit" "$core_origin" \
  "$core_revision" "$fixture_bytes" "$fixture_sha" "$binary_sha" \
  > "$output_root/source-route.txt"
{
  printf 'cmake='; cmake --version | sed -n '1p'
  printf 'ctest='; ctest --version | sed -n '1p'
  printf 'ninja='; ninja --version
  printf 'compiler='; gcc --version | sed -n '1p'
  printf 'git='; git --version
} > "$output_root/tool-versions.txt"
SH
  if docker_local run --rm --pull=never --platform=linux/amd64 --network=bridge \
      --read-only --cap-drop=ALL --security-opt=no-new-privileges \
      --pids-limit=128 --memory=6g --cpus=2 \
      --tmpfs /tmp:rw,exec,nosuid,nodev,size=512m \
      --mount "type=bind,source=$root_dir,target=/workspace,readonly" \
      --mount "type=bind,source=$run_root,target=/run/work" \
      --mount "type=bind,source=$run_root/allowlist/consumer-source,target=/run/work/allowlist/consumer-source,readonly" \
      --mount "type=bind,source=$run_root/source-run.sh,target=/run/source-run.sh,readonly" \
      --entrypoint /bin/sh "$toolchain_image_id" \
      /run/source-run.sh "$source_commit" "$run_id"; then
    :
  else
    rc=$?
    record_route_failure source-consumer "$rc" 'DMG source build or consumer route failed'
    return "$rc"
  fi
  if ! source_fp_after=$(source_fingerprint 2> "$run_root/source-fingerprint-after-source.stderr"); then
    record_route_failure host-fingerprint-after-source 2 'could not compute selected build-input fingerprint after the DMG source route'
    return 2
  fi
  if [ "$source_fp_after" != "$source_fp_before" ]; then
    record_route_failure host-fingerprint-after-source 2 'selected build-input fingerprint changed during the DMG source route'
    return 2
  fi

  output_root="$run_root/relocated-output"
  if "$adapter" --verify-dmg-consumer "$toolchain_image_id" \
      "$run_root/moved-prefix" "$run_root/allowlist" "$output_root" \
      "$root_dir" "$run_root/source-build" "$run_root/original-stage"; then
    :
  else
    rc=$?
    record_route_failure relocated-consumer "$rc" 'relocated DMG consumer route failed'
    return "$rc"
  fi
  if ! cmp -s "$run_root/source-evidence/source-package-metadata.json" \
      "$output_root/package-metadata.json"; then
    record_route_failure package-metadata-comparison 2 'source and moved DMG package metadata differ'
    return 2
  fi
  if ! source_consumer_sha=$(read_sha256_line "$run_root/source-evidence/source-consumer.sha256") ||
     ! relocated_consumer_sha=$(read_sha256_line "$output_root/consumer.sha256"); then
    record_route_failure consumer-binary-identity 2 'DMG source or relocated consumer digest is not one valid SHA-256 value'
    return 2
  fi
  if ! source_fp_final=$(source_fingerprint 2> "$run_root/source-fingerprint-after-relocated.stderr"); then
    record_route_failure host-fingerprint-after-relocated 2 'could not compute selected build-input fingerprint after the relocated DMG route'
    return 2
  fi
  if [ "$source_fp_final" != "$source_fp_before" ]; then
    record_route_failure host-fingerprint-after-relocated 2 'selected build-input fingerprint changed during the relocated DMG route'
    return 2
  fi
  source_fixture_bytes=$(sed -n 's/^fixture_bytes=//p' "$run_root/source-evidence/fixture-identity.txt")
  source_fixture_sha=$(sed -n 's/^fixture_sha256=//p' "$run_root/source-evidence/fixture-identity.txt")
  relocated_fixture_sha=$(read_sha256sum_value "$output_root/fixture.sha256") || relocated_fixture_sha=
  if [ "$source_fixture_bytes" != 32768 ] ||
     ! is_sha256_value "$source_fixture_sha" ||
     ! is_sha256_value "$relocated_fixture_sha" ||
     [ "$source_fixture_sha" != "$relocated_fixture_sha" ]; then
    printf 'status=failed\nsource_fixture_bytes=%s\nsource_fixture_sha256=%s\nrelocated_fixture_sha256=%s\n' \
      "$source_fixture_bytes" "$source_fixture_sha" "$relocated_fixture_sha" \
      > "$run_root/source-evidence/fixture-comparison.txt"
    record_route_failure fixture-identity-comparison 2 'source and relocated DMG consumers did not use the same 32,768-byte generated battery fixture'
    return 2
  fi
  printf 'status=matched\nfixture_bytes=%s\nsource_fixture_sha256=%s\nrelocated_fixture_sha256=%s\n' \
    "$source_fixture_bytes" "$source_fixture_sha" "$relocated_fixture_sha" \
    > "$run_root/source-evidence/fixture-comparison.txt"

  cat > "$run_root/compare-archives.py" <<'PY'
import json, os, re, sys
source_path, relocated_path = sys.argv[1:]
required = {"liblibfuturo.a", "libgabbaboy_core.a", "libnesturbator.a"}
def archive_map(path):
    with open(path, encoding="utf-8") as stream:
        records = json.load(stream).get("archives", [])
    result = {}
    for record in records:
        name = os.path.basename(record.get("path", ""))
        digest = record.get("sha256", "")
        if not name or name in result or not re.fullmatch(r"[0-9a-f]{64}", digest):
            raise SystemExit(f"invalid or duplicate archive identity in {path}: {record!r}")
        result[name] = digest
    return result
source = archive_map(source_path)
relocated = archive_map(relocated_path)
if not required.issubset(source) or not required.issubset(relocated):
    raise SystemExit("source or relocated DMG link omitted a required LibFuturo/GabbaBoy/Nesturbator archive")
if source != relocated:
    raise SystemExit(f"source and relocated DMG archive identities differ: source={source!r} relocated={relocated!r}")
print(json.dumps({"status": "matched", "required_archives": sorted(required),
                  "source_archives": source, "relocated_archives": relocated},
                 indent=2, sort_keys=True))
PY
  if ! docker_local run --rm --pull=never --platform=linux/amd64 --network=none \
      --read-only --cap-drop=ALL --security-opt=no-new-privileges --pids-limit=16 --memory=256m \
      --mount "type=bind,source=$run_root/source-evidence,target=/run/source,readonly" \
      --mount "type=bind,source=$output_root,target=/run/relocated,readonly" \
      --mount "type=bind,source=$run_root/compare-archives.py,target=/run/compare-archives.py,readonly" \
      --entrypoint python3 "$toolchain_image_id" /run/compare-archives.py \
      /run/source/source-archives.json /run/relocated/archive-identities.json \
      > "$run_root/source-evidence/archive-comparison.json"; then
    record_route_failure archive-identity-comparison 2 'source and relocated DMG static archive identity comparison failed'
    return 2
  fi

  route_evidence="$evidence_dir/$run_id"
  mkdir -p "$route_evidence"
  cp "$run_root/preflight.json" "$route_evidence/dmg-preflight.json"
  cp "$run_root/source-evidence/source-route.txt" "$route_evidence/dmg-source-route.txt"
  cp "$run_root/source-evidence/consumer-source-copy-manifest.txt" "$route_evidence/dmg-consumer-source-copy-manifest.txt"
  cp "$run_root/source-evidence/source-archives.json" "$route_evidence/dmg-source-archives.json"
  cp "$run_root/source-evidence/source-consumer.sha256" "$route_evidence/dmg-source-consumer.sha256"
  cp "$run_root/source-evidence/source-package-metadata.json" "$route_evidence/dmg-source-package-metadata.json"
  cp "$output_root/package-metadata.json" "$route_evidence/dmg-relocated-package-metadata.json"
  cp "$run_root/source-evidence/fixture-identity.txt" "$route_evidence/dmg-fixture-identity.txt"
  cp "$run_root/source-evidence/fixture-comparison.txt" "$route_evidence/dmg-fixture-comparison.txt"
  cp "$run_root/source-evidence/fixture-builder-oracle-source-sha256.txt" "$route_evidence/dmg-fixture-builder-oracle-source-sha256.txt"
  cp "$run_root/source-evidence/archive-comparison.json" "$route_evidence/dmg-archive-comparison.json"
  cp "$run_root/source-evidence/tool-versions.txt" "$route_evidence/dmg-tool-versions.txt"
  cp "$run_root/source-evidence/source-ctest.inventory.json" "$route_evidence/dmg-source-ctest.inventory.json"
  cp "$run_root/source-evidence/source-ctest.junit.xml" "$route_evidence/dmg-source-ctest.junit.xml"
  cp "$run_root/source-evidence/source-ctest.log" "$route_evidence/dmg-source-ctest.log"
  cp "$run_root/source-evidence/configure.log" "$route_evidence/dmg-source-configure.log"
  cp "$run_root/source-evidence/build.log" "$route_evidence/dmg-source-build.log"
  cp "$run_root/source-evidence/install.log" "$route_evidence/dmg-source-install.log"
  cp "$output_root/driver.stdout" "$route_evidence/dmg-relocated-driver.stdout"
  cp "$output_root/inventory.json" "$route_evidence/dmg-relocated-ctest.inventory.json"
  cp "$output_root/results.junit.xml" "$route_evidence/dmg-relocated-ctest.junit.xml"
  cp "$output_root/ctest.log" "$route_evidence/dmg-relocated-ctest.log"
  cp "$output_root/configure.log" "$route_evidence/dmg-relocated-configure.log"
  cp "$output_root/build.log" "$route_evidence/dmg-relocated-build.log"
  cp "$output_root/fixture-generation.log" "$route_evidence/dmg-relocated-fixture-generation.log"
  cp "$output_root/archive-identities.json" "$route_evidence/dmg-relocated-archives.json"
  cp "$output_root/consumer.sha256" "$route_evidence/dmg-relocated-consumer.sha256"
  cp "$output_root/fixture.sha256" "$route_evidence/dmg-relocated-fixture.sha256"
  cp "$output_root/link.txt" "$route_evidence/dmg-relocated-link.txt"
  cp "$toolchain_record" "$route_evidence/toolchain-image-and-packages.txt"
  printf 'source_commit=%s\nsource_fingerprint_scope=CMakeLists.txt,cmake/,src/,include/,scripts/,tests/\nsource_fingerprint_before=%s\nsource_fingerprint_after_source_route=%s\nsource_fingerprint_after_relocated_route=%s\nworkspace_mount=read-only\n' \
    "$source_commit" "$source_fp_before" "$source_fp_after" "$source_fp_final" \
    > "$route_evidence/dmg-source-worktree-identity.txt"
  cat > "$route_evidence/dmg-status.txt" <<EOF
status=passed
execution=local-$execution_mode-Ubuntu-24.04-x86_64
run_id=$run_id
source_commit=$source_commit
source_fingerprint=$source_fp_final
source_fingerprint_scope=CMakeLists.txt,cmake/,src/,include/,scripts/,tests/
core_origin=https://github.com/szTheory/gabbaboy.git
core_version=0.3.0
core_revision=a3f3390451f9a893aa47475f15a722ada86daaa6
profile=gabbaboy-dmg-v1
configuration=gabbaboy-dmg-default
api_revision=7
fixture_identity=matched
fixture_bytes=32768
fixture_sha256=$source_fixture_sha
archive_identities=matched
package_metadata=matched
source_consumer_sha256=$source_consumer_sha
relocated_consumer_sha256=$relocated_consumer_sha
runner_scope=local-host-docker-unix
docker_context_name=$docker_context_name
docker_endpoint_kind=$docker_endpoint_kind
source_tests=7/7-passed
relocated_tests=7/7-passed
hosted=not-run
desktop=not-run
hardware=not-run
save_lifecycle=not-run
EOF
  rm -rf "$run_root"
  printf 'DMG source and relocated public consumers passed; evidence: %s\n' "$route_evidence"
}

if [ "$#" -eq 1 ] && [ "$1" = "--preflight-only" ]; then
  preflight
  exit $?
fi
if [ "$#" -eq 1 ] && [ "$1" = "--validate-evidence" ]; then
  command -v python3 >/dev/null 2>&1 || {
    printf '%s\n' 'error: Python 3 is required for standard-library evidence validation' >&2
    exit 2
  }
  exec python3 "$root_dir/scripts/validate-linux-api7-qualification.py" \
    "$root_dir" "$evidence_dir"
fi
if [ "$#" -eq 2 ] && [ "$1" = "--profile" ] && [ "$2" = "a78" ]; then
  run_root=
  run_a78
  exit $?
fi
if [ "$#" -eq 2 ] && [ "$1" = "--profile" ] && [ "$2" = "dmg" ]; then
  run_root=
  run_dmg
  exit $?
fi
usage >&2
exit 2
