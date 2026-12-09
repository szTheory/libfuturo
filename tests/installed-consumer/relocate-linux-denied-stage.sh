#!/bin/sh
set -eu

usage() {
  printf '%s\n' \
    "Usage: $0 --preflight IMAGE_ID ALLOWLIST_ROOT PROBE_FILE CHECKOUT_FILE BUILD_SENTINEL STAGE_SENTINEL" \
    "       $0 --verify-consumer IMAGE_ID MOVED_PREFIX ALLOWLIST_ROOT OUTPUT_ROOT CHECKOUT_PATH SOURCE_BUILD_ROOT ORIGINAL_STAGE_ROOT" \
    "       $0 --verify-dmg-consumer IMAGE_ID MOVED_PREFIX ALLOWLIST_ROOT OUTPUT_ROOT CHECKOUT_PATH SOURCE_BUILD_ROOT ORIGINAL_STAGE_ROOT" \
    "Runs a network-disabled Ubuntu x86_64 consumer with only the moved package, allowlist, and output scratch mounted."
}

docker_context_name=
require_local_docker_context() {
  if [ -n "${DOCKER_HOST:-}" ]; then
    printf '%s\n' 'unsupported:docker-host-override' >&2
    exit 2
  fi
  if [ -n "${DOCKER_CONTEXT:-}" ]; then
    docker_context_name=$DOCKER_CONTEXT
  elif ! docker_context_name=$(command docker context show 2>/dev/null); then
    printf '%s\n' 'unsupported:docker-context-unavailable' >&2
    exit 2
  fi
  if [ -z "$docker_context_name" ]; then
    printf '%s\n' 'unsupported:docker-context-unavailable' >&2
    exit 2
  fi
  docker_endpoint_host=$(command docker context inspect "$docker_context_name" \
    --format '{{ .Endpoints.docker.Host }}' 2>/dev/null) || {
    printf '%s\n' 'unsupported:docker-context-inspection-failed' >&2
    exit 2
  }
  case "$docker_endpoint_host" in
    unix://*) ;;
    *) printf '%s\n' 'unsupported:docker-context-not-local-unix' >&2; exit 2 ;;
  esac
}

docker_local() {
  command docker --context "$docker_context_name" "$@"
}

if [ "${1:-}" = "--verify-dmg-consumer" ]; then
  if [ "$#" -ne 8 ]; then usage >&2; exit 2; fi
  image_id=$2
  moved_prefix=$3
  allowlist_root=$4
  output_root=$5
  checkout_path=$6
  source_build_root=$7
  original_stage_root=$8
  case "$image_id" in
    sha256:*) ;;
    *) printf '%s\n' 'unsupported:invalid-image-id' >&2; exit 2 ;;
  esac
  require_local_docker_context
  for path in "$moved_prefix" "$allowlist_root" "$output_root"; do
    if [ ! -d "$path" ]; then
      printf 'unsupported:required-mount-unavailable:%s\n' "$path" >&2
      exit 2
    fi
  done
  for path in \
      "$allowlist_root/gabbaboy-dmg-battery.bin" \
      "$allowlist_root/consumer-source/CMakeLists.txt" \
      "$allowlist_root/consumer-source/gabbaboy_session.c" \
      "$allowlist_root/consumer-source/gabbaboy_fixture.h" \
      "$allowlist_root/consumer-source/gabbaboy_oracle.h" \
      "$allowlist_root/consumer-source/nesturbator_save_fixture.h" \
      "$allowlist_root/consumer-source/ExpectGabbaBoyOracleFailure.cmake"; do
    if [ ! -r "$path" ]; then
      printf 'unsupported:required-allowlist-file-unavailable:%s\n' "$path" >&2
      exit 2
    fi
  done
  mkdir -p "$output_root"
  if docker_local run --rm --pull=never --platform=linux/amd64 --network=none \
    --read-only --cap-drop=ALL --security-opt=no-new-privileges \
    --pids-limit=64 --memory=4g --cpus=2 \
    --tmpfs /tmp:rw,exec,nosuid,nodev,size=256m \
    --mount "type=bind,source=$moved_prefix,target=/run/moved,readonly" \
    --mount "type=bind,source=$allowlist_root,target=/run/allowlist,readonly" \
    --mount "type=bind,source=$output_root,target=/run/output" \
    --entrypoint /bin/sh "$image_id" -c '
set -eu
unsupported() {
  printf "unsupported:%s\\n" "$1" >&2
  exit 2
}

. /etc/os-release
[ "${ID:-}" = ubuntu ] || unsupported wrong-os
[ "${VERSION_ID:-}" = 24.04 ] || unsupported wrong-version
[ "$(uname -m)" = x86_64 ] || unsupported wrong-target-architecture

package_config=/run/moved/lib/cmake/libfuturo/libfuturoConfig.cmake
fixture=/run/allowlist/gabbaboy-dmg-battery.bin
consumer_source=/run/allowlist/consumer-source
consumer_build=/run/output/consumer-build
[ -r "$package_config" ] || unsupported moved-package-not-readable
python3 - /run/moved/lib/cmake/libfuturo /run/output/package-metadata.json <<"PY"
import hashlib, json, pathlib, sys
package, destination = map(pathlib.Path, sys.argv[1:])
required = {"libfuturoConfig.cmake", "libfuturoConfigVersion.cmake",
            "libfuturoTargets.cmake"}
files = sorted(path for path in package.rglob("*") if path.is_file())
if not required.issubset({path.name for path in files}):
    raise SystemExit(f"moved LibFuturo package metadata is incomplete: {files!r}")
records = [{"path": path.relative_to(package).as_posix(),
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
           for path in files]
destination.write_text(json.dumps({"schema": "libfuturo-cmake-package-metadata-v1",
                                  "files": records}, indent=2, sort_keys=True) + "\n",
                       encoding="utf-8")
PY
[ -r "$fixture" ] || unsupported battery-fixture-not-readable
[ "$(wc -c < "$fixture" | tr -d "[:space:]")" = 32768 ] || unsupported battery-fixture-size-mismatch
[ -r "$consumer_source/CMakeLists.txt" ] || unsupported consumer-source-not-readable
[ -r "$consumer_source/ExpectGabbaBoyOracleFailure.cmake" ] || unsupported oracle-helper-not-readable
archive_count=$(find /run/moved -type f -name "*.a" | wc -l | tr -d "[:space:]")
[ "$archive_count" -gt 0 ] || unsupported moved-archive-not-readable

for item in checkout build stage; do
  case "$item" in
    checkout) protected_path=$1; reason=checkout-readable ;;
    build) protected_path=$2; reason=source-build-readable ;;
    stage) protected_path=$3; reason=original-stage-readable ;;
  esac
  if [ -r "$protected_path" ]; then unsupported "$reason"; fi
done
printf "relocated_path_probe: package=read fixture=read helper=read denied=checkout,source-build,original-stage result=pass\\n"

mkdir -p /tmp/home
export HOME=/tmp/home
cmake -S "$consumer_source" -B "$consumer_build" \
  -DEXPECTED_INSTALL_PREFIX=/run/moved \
  -DEXPECTED_MUHTARI_ENABLED=OFF \
  -DEXPECTED_GABBABOY_ENABLED=ON \
  -DEXPECTED_GABBABOY_VERSION=0.3.0 \
  -DEXPECTED_GABBABOY_SOURCE_REVISION=a3f3390451f9a893aa47475f15a722ada86daaa6 \
  -DLIBFUTURO_CONSUMER_GABBABOY_ONLY=ON \
  -DCMAKE_PREFIX_PATH=/run/moved \
  -DCMAKE_FIND_USE_PACKAGE_REGISTRY=FALSE \
  -DCMAKE_BUILD_TYPE=Debug \
  > /run/output/configure.log 2>&1
cmake --build "$consumer_build" --target gabbaboy_installed_consumer --parallel 2 \
  > /run/output/build.log 2>&1
regex="^(gabbaboy_installed_session|gabbaboy_installed_input_stop|gabbaboy_installed_refusals|gabbaboy_installed_boundaries|gabbaboy_installed_battery_media|gabbaboy_installed_battery_refusals|gabbaboy_installed_battery_oracle_controls)$"
ctest --test-dir "$consumer_build" --show-only=json-v1 -R "$regex" \
  > /run/output/inventory.json
python3 - /run/output/inventory.json <<"PY"
import json, sys
expected = {
    "gabbaboy_installed_session",
    "gabbaboy_installed_input_stop",
    "gabbaboy_installed_refusals",
    "gabbaboy_installed_boundaries",
    "gabbaboy_installed_battery_media",
    "gabbaboy_installed_battery_refusals",
    "gabbaboy_installed_battery_oracle_controls",
}
with open(sys.argv[1], encoding="utf-8") as stream:
    names = [item["name"] for item in json.load(stream).get("tests", [])]
if len(names) != len(set(names)) or set(names) != expected:
    raise SystemExit(f"installed DMG CTest inventory mismatch: {names!r}")
PY
consumer="$consumer_build/gabbaboy_installed_consumer"
link_file="$consumer_build/CMakeFiles/gabbaboy_installed_consumer.dir/link.txt"
[ -s "$consumer" ] || unsupported installed-consumer-binary-unavailable
[ -s "$link_file" ] || unsupported installed-link-command-unavailable
consumer_before=$(sha256sum "$consumer" | awk "{print \$1}")
"$consumer" --emit-battery-fixture /run/output/installed-dmg-battery.bin \
  > /run/output/fixture-generation.log
[ "$(wc -c < /run/output/installed-dmg-battery.bin | tr -d "[:space:]")" = 32768 ] || unsupported installed-battery-fixture-size-mismatch
sha256sum /run/output/installed-dmg-battery.bin > /run/output/fixture.sha256
ctest --test-dir "$consumer_build" -R "$regex" --verbose \
  --output-on-failure --output-junit /run/output/results.junit.xml \
  > /run/output/ctest.log 2>&1
consumer_after=$(sha256sum "$consumer" | awk "{print \$1}")
[ "$consumer_before" = "$consumer_after" ] || unsupported consumer-binary-changed-during-tests
python3 - /run/output/inventory.json /run/output/results.junit.xml \
  /run/output/ctest.log /run/output/archive-identities.json "$link_file" "$consumer_build" <<"PY"
import hashlib, json, os, re, shlex, sys, xml.etree.ElementTree as ET
inventory_path, junit_path, log_path, report_path, link_path, build_root = sys.argv[1:]
expected = {
    "gabbaboy_installed_session",
    "gabbaboy_installed_input_stop",
    "gabbaboy_installed_refusals",
    "gabbaboy_installed_boundaries",
    "gabbaboy_installed_battery_media",
    "gabbaboy_installed_battery_refusals",
    "gabbaboy_installed_battery_oracle_controls",
}
with open(inventory_path, encoding="utf-8") as stream:
    names = [item["name"] for item in json.load(stream).get("tests", [])]
root = ET.parse(junit_path).getroot()
case_names = [case.get("name", "") for case in root.iter("testcase")]
with open(log_path, encoding="utf-8", errors="replace") as stream:
    rows = re.findall(r"^\s*\d+/\d+\s+Test\s+#\d+:\s+([A-Za-z0-9_.-]+)\s+\.+\s*(Passed|Failed|Not Run)(?:\s|$)", stream.read(), re.M)
if len(names) != len(set(names)) or set(names) != expected:
    raise SystemExit(f"installed DMG inventory mismatch: {names!r}")
if len(case_names) != len(set(case_names)) or set(case_names) != expected:
    raise SystemExit(f"installed DMG JUnit names differ: {case_names!r}")
if {name for name, _ in rows} != expected or len(rows) != len(expected) or any(status != "Passed" for _, status in rows):
    raise SystemExit("installed DMG CTest log does not show exactly seven passed selected tests")
with open(link_path, encoding="utf-8") as stream:
    tokens = shlex.split(stream.read())
archives = sorted({
    os.path.realpath(token if os.path.isabs(token) else os.path.join(build_root, token))
    for token in tokens
    if token.endswith(".a") and os.path.isfile(
        token if os.path.isabs(token) else os.path.join(build_root, token)
    )
})
required = {"liblibfuturo.a", "libgabbaboy_core.a"}
if not required.issubset({os.path.basename(path) for path in archives}):
    raise SystemExit(f"installed DMG link omitted required moved-package archives: {archives!r}")
if any(not path.startswith("/run/moved/") for path in archives):
    raise SystemExit(f"installed DMG link resolved outside moved package: {archives!r}")
records = [{"path": path, "sha256": hashlib.sha256(open(path, "rb").read()).hexdigest()} for path in archives]
with open(report_path, "w", encoding="utf-8") as stream:
    json.dump({"link_command": open(link_path, encoding="utf-8").read().strip(), "archives": records}, stream, indent=2)
    stream.write("\n")
PY
sha256sum "$consumer" | awk "{print \$1}" > /run/output/consumer.sha256
printf "relocated_consumer: source=a3f3390451f9a893aa47475f15a722ada86daaa6 profile=gabbaboy-dmg-v1 configuration=gabbaboy-dmg-default tests=7 result=pass\\n"
' sh "$checkout_path" "$source_build_root" "$original_stage_root" \
    > "$output_root/driver.stdout" 2> "$output_root/driver.stderr"; then
    :
  else
    rc=$?
    cat "$output_root/driver.stdout" >&2 || true
    cat "$output_root/driver.stderr" >&2 || true
    exit "$rc"
  fi
  cat "$output_root/driver.stdout"
  cp "$output_root/consumer-build/CMakeFiles/gabbaboy_installed_consumer.dir/link.txt" \
    "$output_root/link.txt"
  exit 0
fi

if [ "${1:-}" = "--verify-consumer" ]; then
  if [ "$#" -ne 8 ]; then usage >&2; exit 2; fi
  image_id=$2
  moved_prefix=$3
  allowlist_root=$4
  output_root=$5
  checkout_path=$6
  source_build_root=$7
  original_stage_root=$8
  case "$image_id" in
    sha256:*) ;;
    *) printf '%s\n' 'unsupported:invalid-image-id' >&2; exit 2 ;;
  esac
  require_local_docker_context
  for path in "$moved_prefix" "$allowlist_root" "$output_root"; do
    if [ ! -d "$path" ]; then
      printf 'unsupported:required-mount-unavailable:%s\n' "$path" >&2
      exit 2
    fi
  done
  for path in "$allowlist_root/a78.bin" \
              "$allowlist_root/consumer-source/CMakeLists.txt" \
              "$allowlist_root/consumer-source/ExpectMuhtariOracleFailure.cmake"; do
    if [ ! -r "$path" ]; then
      printf 'unsupported:required-allowlist-file-unavailable:%s\n' "$path" >&2
      exit 2
    fi
  done
  mkdir -p "$output_root"
  if docker_local run --rm --pull=never --platform=linux/amd64 --network=none \
    --read-only --cap-drop=ALL --security-opt=no-new-privileges \
    --pids-limit=64 --memory=4g --cpus=2 \
    --tmpfs /tmp:rw,exec,nosuid,nodev,size=256m \
    --mount "type=bind,source=$moved_prefix,target=/run/moved,readonly" \
    --mount "type=bind,source=$allowlist_root,target=/run/allowlist,readonly" \
    --mount "type=bind,source=$output_root,target=/run/output" \
    --entrypoint /bin/sh "$image_id" -c '
set -eu
unsupported() {
  printf "unsupported:%s\n" "$1" >&2
  exit 2
}

. /etc/os-release
[ "${ID:-}" = ubuntu ] || unsupported wrong-os
[ "${VERSION_ID:-}" = 24.04 ] || unsupported wrong-version
[ "$(uname -m)" = x86_64 ] || unsupported wrong-target-architecture

package_config=/run/moved/lib/cmake/libfuturo/libfuturoConfig.cmake
fixture=/run/allowlist/a78.bin
oracle_helper=/run/allowlist/consumer-source/ExpectMuhtariOracleFailure.cmake
consumer_source=/run/allowlist/consumer-source
consumer_build=/run/output/consumer-build
[ -r "$package_config" ] || unsupported moved-package-not-readable
python3 - /run/moved/lib/cmake/libfuturo /run/output/package-metadata.json <<"PY"
import hashlib, json, pathlib, sys
package, destination = map(pathlib.Path, sys.argv[1:])
required = {"libfuturoConfig.cmake", "libfuturoConfigVersion.cmake",
            "libfuturoTargets.cmake"}
files = sorted(path for path in package.rglob("*") if path.is_file())
if not required.issubset({path.name for path in files}):
    raise SystemExit(f"moved LibFuturo package metadata is incomplete: {files!r}")
records = [{"path": path.relative_to(package).as_posix(),
            "sha256": hashlib.sha256(path.read_bytes()).hexdigest()}
           for path in files]
destination.write_text(json.dumps({"schema": "libfuturo-cmake-package-metadata-v1",
                                  "files": records}, indent=2, sort_keys=True) + "\n",
                       encoding="utf-8")
PY
[ -r "$fixture" ] || unsupported fixture-not-readable
[ "$(wc -c < "$fixture" | tr -d "[:space:]")" = 16512 ] || unsupported fixture-size-mismatch
[ -r "$oracle_helper" ] || unsupported oracle-helper-not-readable
[ -r "$consumer_source/CMakeLists.txt" ] || unsupported consumer-source-not-readable
archive_count=$(find /run/moved -type f -name "*.a" | wc -l | tr -d "[:space:]")
[ "$archive_count" -gt 0 ] || unsupported moved-archive-not-readable

for item in checkout build stage; do
  case "$item" in
    checkout) protected_path=$1; reason=checkout-readable ;;
    build) protected_path=$2; reason=source-build-readable ;;
    stage) protected_path=$3; reason=original-stage-readable ;;
  esac
  if [ -r "$protected_path" ]; then unsupported "$reason"; fi
done
printf "relocated_path_probe: package=read fixture=read helper=read denied=checkout,source-build,original-stage result=pass\n"

mkdir -p /tmp/home
export HOME=/tmp/home
cmake -S "$consumer_source" -B "$consumer_build" \
  -DEXPECTED_INSTALL_PREFIX=/run/moved \
  -DEXPECTED_MUHTARI_ENABLED=ON \
  -DEXPECTED_MUHTARI_API_REVISION=7 \
  -DEXPECTED_MUHTARI_VERSION=0.10.0 \
  -DEXPECTED_MUHTARI_SOURCE_REVISION=d5fd241e3f4d701d73867cc2e465c56a6fe6793d \
  -DLIBFUTURO_MUHTARI_A78_FIXTURE_FILE=/run/allowlist/a78.bin \
  -DLIBFUTURO_MUHTARI_ORACLE_HELPER=/run/allowlist/consumer-source/ExpectMuhtariOracleFailure.cmake \
  -DCMAKE_PREFIX_PATH=/run/moved \
  -DCMAKE_FIND_USE_PACKAGE_REGISTRY=FALSE \
  -DCMAKE_BUILD_TYPE=Debug \
  > /run/output/configure.log 2>&1
cmake --build "$consumer_build" --target muhtari_installed_consumer \
  muhtari_installed_link_check --parallel 2 > /run/output/build.log 2>&1

regex="^(muhtari_installed_consumer|muhtari_installed_load_refusals|muhtari_installed_frame_boundaries|muhtari_installed_oracle_negative_control)$"
ctest --test-dir "$consumer_build" --show-only=json-v1 -R "$regex" \
  > /run/output/inventory.json
python3 - /run/output/inventory.json <<"PY"
import json, sys
expected = {
    "muhtari_installed_consumer",
    "muhtari_installed_load_refusals",
    "muhtari_installed_frame_boundaries",
    "muhtari_installed_oracle_negative_control",
}
with open(sys.argv[1], encoding="utf-8") as stream:
    names = [item["name"] for item in json.load(stream).get("tests", [])]
if len(names) != len(set(names)) or set(names) != expected:
    raise SystemExit(f"installed CTest inventory mismatch: {names!r}")
PY
consumer="$consumer_build/muhtari_installed_consumer"
link_file="$consumer_build/CMakeFiles/muhtari_installed_consumer.dir/link.txt"
[ -s "$consumer" ] || unsupported installed-consumer-binary-unavailable
[ -s "$link_file" ] || unsupported installed-link-command-unavailable
consumer_before=$(sha256sum "$consumer" | awk "{print \$1}")
ctest --test-dir "$consumer_build" -R "$regex" --verbose \
  --output-on-failure --output-junit /run/output/results.junit.xml \
  > /run/output/ctest.log 2>&1
consumer_after=$(sha256sum "$consumer" | awk "{print \$1}")
[ "$consumer_before" = "$consumer_after" ] || unsupported consumer-binary-changed-during-tests
python3 - /run/output/inventory.json /run/output/results.junit.xml \
  /run/output/ctest.log /run/output/archive-identities.json "$link_file" <<"PY"
import hashlib, json, os, re, shlex, sys, xml.etree.ElementTree as ET
inventory_path, junit_path, log_path, report_path, link_path = sys.argv[1:]
expected = {
    "muhtari_installed_consumer",
    "muhtari_installed_load_refusals",
    "muhtari_installed_frame_boundaries",
    "muhtari_installed_oracle_negative_control",
}
with open(inventory_path, encoding="utf-8") as stream:
    inventory = json.load(stream)
inventory_names = {item["name"] for item in inventory.get("tests", [])}
root = ET.parse(junit_path).getroot()
case_names = {case.get("name", "") for case in root.iter("testcase")}
if inventory_names != expected or case_names != expected:
    raise SystemExit("installed inventory/JUnit names differ from the exact route")
for suite in [root, *list(root.iter("testsuite"))]:
    if suite.tag in ("testsuite", "testsuites"):
        if any(int(suite.get(k, "0")) != 0 for k in ("failures", "errors", "skipped")):
            raise SystemExit("installed JUnit contains failure, error, or skipped tests")
with open(log_path, encoding="utf-8", errors="replace") as stream:
    log = stream.read()
rows = re.findall(r"^\s*\d+/\d+\s+Test\s+#\d+:\s+([A-Za-z0-9_.-]+)\s+\.+\s*(Passed|Failed|Not Run)(?:\s|$)", log, re.M)
if {name for name, _ in rows} != expected or len(rows) != len(expected) or any(status != "Passed" for _, status in rows):
    raise SystemExit("installed CTest log does not show exactly four passed selected tests")
with open(link_path, encoding="utf-8") as stream:
    tokens = shlex.split(stream.read())
archives = sorted({os.path.realpath(token) for token in tokens if token.endswith(".a")})
if not archives or any(not path.startswith("/run/moved/") or not os.path.isfile(path) for path in archives):
    raise SystemExit(f"installed link did not resolve only to moved-package archives: {archives!r}")
required = {"liblibfuturo.a", "libmuhtari.a", "libnesturbator.a"}
if not required.issubset({os.path.basename(path) for path in archives}):
    raise SystemExit(f"installed link omitted a required moved-package archive: {archives!r}")
records = [{"path": path, "sha256": hashlib.sha256(open(path, "rb").read()).hexdigest()} for path in archives]
with open(report_path, "w", encoding="utf-8") as stream:
    json.dump({"link_command": open(link_path, encoding="utf-8").read().strip(), "archives": records}, stream, indent=2)
    stream.write("\n")
PY
sha256sum "$fixture" > /run/output/fixture.sha256
printf "%s\n" "$consumer_after" > /run/output/consumer.sha256
printf "relocated_consumer: source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d profile=muhtari-ntsc-v1 configuration=muhtari-ntsc-joystick-default tests=4 result=pass\n"
' sh "$checkout_path" "$source_build_root" "$original_stage_root" \
    > "$output_root/driver.stdout" 2> "$output_root/driver.stderr"; then
    result_status=0
  else
    result_status=$?
  fi
  cat "$output_root/driver.stdout"
  if [ "$result_status" -ne 0 ]; then
    cat "$output_root/driver.stderr" >&2
    exit "$result_status"
  fi
  cp "$output_root/consumer-build/CMakeFiles/muhtari_installed_consumer.dir/link.txt" \
    "$output_root/link.txt"
  exit 0
fi

if [ "${1:-}" != "--preflight" ] || [ "$#" -ne 7 ]; then
  usage >&2
  exit 2
fi
shift

image_id=$1
allowlist_root=$2
probe_file=$3
checkout_file=$4
build_sentinel=$5
stage_sentinel=$6

case "$image_id" in
  sha256:*) ;;
  *) printf '%s\n' 'unsupported:invalid-image-id' >&2; exit 2 ;;
esac

if [ ! -d "$allowlist_root" ] || [ ! -f "$probe_file" ] ||
   [ ! -r "$probe_file" ] || [ ! -f "$checkout_file" ] ||
   [ ! -f "$build_sentinel" ] || [ ! -f "$stage_sentinel" ]; then
  printf '%s\n' 'unsupported:preflight-sentinel-missing' >&2
  exit 2
fi

require_local_docker_context

newline='
'
for value in "$allowlist_root" "$probe_file" "$checkout_file" \
             "$build_sentinel" "$stage_sentinel"; do
  case "$value" in
    *"$newline"*) printf '%s\n' 'unsupported:newline-in-path' >&2; exit 2 ;;
  esac
done

run_root=$(dirname -- "$allowlist_root")
container_name="libfuturo-linux-api7-preflight-$$"
stdout_file="$run_root/container.stdout"
stderr_file="$run_root/container.stderr"
timeout_marker="$run_root/container.timed-out"
container_pid=
watchdog_pid=

cleanup() {
  if [ -n "$watchdog_pid" ]; then
    kill "$watchdog_pid" >/dev/null 2>&1 || true
    wait "$watchdog_pid" >/dev/null 2>&1 || true
  fi
  if [ -n "$container_pid" ]; then
    kill "$container_pid" >/dev/null 2>&1 || true
    wait "$container_pid" >/dev/null 2>&1 || true
  fi
  docker_local rm -f "$container_name" >/dev/null 2>&1 || true
}
trap cleanup EXIT HUP INT TERM

docker_local run --rm --name "$container_name" --pull=never \
  --platform=linux/amd64 --network=none --read-only \
  --cap-drop=ALL --security-opt=no-new-privileges --pids-limit=16 \
  --memory=256m --cpus=1 \
  --mount "type=bind,source=$allowlist_root,target=/run/allowlist,readonly" \
  --entrypoint /bin/sh "$image_id" -c '
set -eu
unsupported() {
  printf "unsupported:%s\n" "$1"
  exit 2
}

. /etc/os-release
[ "${ID:-}" = ubuntu ] || unsupported wrong-os
[ "${VERSION_ID:-}" = 24.04 ] || unsupported wrong-version
target_arch=$(uname -m)
[ "$target_arch" = x86_64 ] || unsupported wrong-target-architecture

probe_path=/run/allowlist/probe.archive
[ -r "$probe_path" ] || unsupported probe-not-readable
IFS= read -r probe_contents < "$probe_path"
[ "$probe_contents" = "$1" ] || unsupported probe-content-mismatch

for entry in checkout build stage; do
  case "$entry" in
    checkout) protected_path=$2; reason=checkout-readable ;;
    build) protected_path=$3; reason=build-readable ;;
    stage) protected_path=$4; reason=stage-readable ;;
  esac
  if [ -r "$protected_path" ]; then
    unsupported "$reason"
  fi
done

printf "supported\n"
' sh "$(cat "$probe_file")" "$checkout_file" "$build_sentinel" \
  "$stage_sentinel" >"$stdout_file" 2>"$stderr_file" &
container_pid=$!

(
  sleep 25 &
  timer_pid=$!
  trap 'kill "$timer_pid" >/dev/null 2>&1 || true; exit 0' HUP INT TERM
  wait "$timer_pid" || true
  if kill -0 "$container_pid" >/dev/null 2>&1; then
    : > "$timeout_marker"
    kill -TERM "$container_pid" >/dev/null 2>&1 || true
  fi
) &
watchdog_pid=$!

if wait "$container_pid"; then
  container_status=0
else
  container_status=$?
fi
container_pid=
kill "$watchdog_pid" >/dev/null 2>&1 || true
wait "$watchdog_pid" >/dev/null 2>&1 || true
watchdog_pid=

if [ -f "$timeout_marker" ]; then
  printf '%s\n' 'unsupported:preflight-timeout' >&2
  cat "$stderr_file" >&2
  exit 2
fi
if [ "$container_status" -ne 0 ]; then
  reason=$(sed -n 's/^unsupported:\([a-z0-9-]*\)$/\1/p' "$stdout_file" | tail -n 1)
  if [ -z "$reason" ]; then reason=container-probe-failed; fi
  printf 'unsupported:%s\n' "$reason" >&2
  cat "$stderr_file" >&2
  exit 2
fi
if [ "$(cat "$stdout_file")" != supported ]; then
  printf '%s\n' 'unsupported:unexpected-container-result' >&2
  exit 2
fi

printf '%s\n' 'supported'
