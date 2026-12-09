#!/usr/bin/env bash
set -Eeuo pipefail

if (( $# != 7 )); then
  printf '%s\n' 'usage: check-browser-api7-consumer.sh SDK_IMAGE SDK_PLATFORM RESOLVED_PLATFORM RUN_DIR SOURCE_REVISION SOURCE_TREE SOURCE_SNAPSHOT' >&2
  exit 2
fi

readonly SDK_IMAGE="$1"
readonly SDK_PLATFORM="$2"
readonly RESOLVED_PLATFORM="$3"
readonly RUN_DIR="$(cd "$4" && pwd -P)"
readonly SOURCE_REVISION="$5"
readonly SOURCE_TREE="$6"
readonly SOURCE_SNAPSHOT="$7"
readonly PACKAGE_PREFIX="$RUN_DIR/relocated"
readonly CONSUMER_SOURCE="$RUN_DIR/consumer-source"
readonly CONSUMER_BUILD="$RUN_DIR/consumer-build"
readonly EVIDENCE_DIR="$RUN_DIR/evidence"
readonly PACKAGE_TIMINGS="$EVIDENCE_DIR/api7-package-timings.json"
readonly RUNNER_OBSERVATIONS="$EVIDENCE_DIR/runner-observations.json"
readonly CONSUMER_OUTPUT="$EVIDENCE_DIR/api7-consumer-output"
readonly LOG_PATH="$EVIDENCE_DIR/api7-relocated-consumer.log"
readonly DOCKER_NAME_PREFIX="${LIBFUTURO_DOCKER_NAME_PREFIX:-libfuturo-browser-host}"
readonly DOCKER_TASK_LABEL="${LIBFUTURO_DOCKER_TASK_LABEL:-browser-host-api7-consumer}"
readonly DOCKER_PARENT_RUN_ID="${LIBFUTURO_DOCKER_RUN_ID:-$(basename "$RUN_DIR")}"
readonly DOCKER_RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)-$$"
readonly DOCKER_CONTAINER_NAME="${DOCKER_NAME_PREFIX}-api7-consumer-${DOCKER_RUN_ID}"

for docker_identity in "$DOCKER_NAME_PREFIX" "$DOCKER_TASK_LABEL" "$DOCKER_PARENT_RUN_ID" "$DOCKER_RUN_ID"; do
  if [[ ! "$docker_identity" =~ ^[a-zA-Z0-9][a-zA-Z0-9_.-]*$ ]]; then
    printf '%s\n' 'error: Docker task identity contains unsupported characters' >&2
    exit 2
  fi
done

for required_path in \
  "$PACKAGE_PREFIX/lib/cmake/libfuturo-web/libfuturo_webConfig.cmake" \
  "$PACKAGE_PREFIX/lib/libfuturo-web.a" \
  "$PACKAGE_PREFIX/lib/libmuhtari.a" \
  "$CONSUMER_SOURCE/api7-web-consumer/CMakeLists.txt" \
  "$CONSUMER_SOURCE/muhtari_api7_web_consumer.c" \
  "$PACKAGE_TIMINGS" \
  "$RUNNER_OBSERVATIONS"; do
  if [[ ! -s "$required_path" ]]; then
    printf 'error: API7 relocated-consumer input is missing: %s\n' "$required_path" >&2
    exit 2
  fi
done

mkdir -p "$CONSUMER_BUILD" "$CONSUMER_OUTPUT"
readonly RETURN_UID="$(id -u)"
readonly RETURN_GID="$(id -g)"

docker run --rm --name "$DOCKER_CONTAINER_NAME" \
  --label 'com.libfuturo.project=libfuturo' \
  --label "com.libfuturo.task=$DOCKER_TASK_LABEL" \
  --label 'com.libfuturo.stage=api7-consumer' \
  --label "com.libfuturo.run-id=$DOCKER_RUN_ID" \
  --label "com.libfuturo.parent-run=$DOCKER_PARENT_RUN_ID" \
  --platform "$SDK_PLATFORM" \
  -e LIBFUTURO_RETURN_UID="$RETURN_UID" \
  -e LIBFUTURO_RETURN_GID="$RETURN_GID" \
  -e LIBFUTURO_SDK_IMAGE="$SDK_IMAGE" \
  -e LIBFUTURO_SDK_PLATFORM="$SDK_PLATFORM" \
  -e LIBFUTURO_SDK_RESOLVED_PLATFORM="$RESOLVED_PLATFORM" \
  -e LIBFUTURO_SOURCE_REVISION="$SOURCE_REVISION" \
  -e LIBFUTURO_SOURCE_TREE="$SOURCE_TREE" \
  -e LIBFUTURO_SOURCE_SNAPSHOT="$SOURCE_SNAPSHOT" \
  -e LIBFUTURO_RUNNER_OBSERVATIONS=/runner-observations.json \
  -e LIBFUTURO_PACKAGE_TIMINGS=/api7-package-timings.json \
  --mount "type=bind,source=$PACKAGE_PREFIX,target=/relocated,readonly" \
  --mount "type=bind,source=$CONSUMER_SOURCE,target=/consumer-source,readonly" \
  --mount "type=bind,source=$CONSUMER_BUILD,target=/consumer-build" \
  --mount "type=bind,source=$CONSUMER_OUTPUT,target=/consumer-output" \
  --mount "type=bind,source=$PACKAGE_TIMINGS,target=/api7-package-timings.json,readonly" \
  --mount "type=bind,source=$RUNNER_OBSERVATIONS,target=/runner-observations.json,readonly" \
  -w /consumer-source/api7-web-consumer \
  "$SDK_IMAGE" bash -lc '
    set -euo pipefail

    for denied_path in /work/build /work/stage; do
      if [[ -e "$denied_path" ]]; then
        printf "error: relocated consumer container can see denied path %s\\n" "$denied_path" >&2
        exit 10
      fi
    done
    if grep -Eq '\'' /src(/| )'\'' /proc/self/mountinfo; then
      printf "%s\\n" "error: relocated consumer container has a mount at the checkout path /src" >&2
      exit 10
    fi
    if [[ -d /src ]] && find /src -mindepth 1 -maxdepth 1 -print -quit | grep -q .; then
      printf "%s\\n" "error: relocated consumer container can see checkout contents under /src" >&2
      exit 10
    fi
    test ! -e /work/build
    test ! -e /work/stage
    test -d /relocated
    test -r /consumer-source/api7-web-consumer/CMakeLists.txt
    test -s /api7-package-timings.json
    test -s /runner-observations.json
    printf "%s\\n" "API7 consumer denial boundary: checkout-mount=absent checkout-contents=absent package-build=not-mounted staging=not-mounted"

    monotonic_now_ns() {
      perl -MTime::HiRes=clock_gettime,CLOCK_MONOTONIC \
        -e '\''printf "%.0f\n", clock_gettime(CLOCK_MONOTONIC) * 1e9'\''
    }
    elapsed_seconds() {
      awk -v start_ns="$1" -v end_ns="$2" \
        '\''BEGIN { delta = (end_ns - start_ns) / 1000000000; if (delta < 0) exit 2; printf "%.6f\n", delta }'\''
    }

    printf "SDK image: %s\\n" "$LIBFUTURO_SDK_IMAGE"
    printf "Requested platform: %s; resolved platform: %s; container architecture: %s\\n" \
      "$LIBFUTURO_SDK_PLATFORM" "$LIBFUTURO_SDK_RESOLVED_PLATFORM" "$(uname -m)"
    CONSUMER_CONFIGURE_START_NS="$(monotonic_now_ns)"
    emcmake cmake -S /consumer-source/api7-web-consumer \
      -B /consumer-build \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
      -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
      -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
      -DEXPECTED_INSTALL_PREFIX=/relocated \
      -DEXPECTED_MUHTARI_API_REVISION=7
    CONSUMER_CONFIGURE_END_NS="$(monotonic_now_ns)"
    CONSUMER_CONFIGURE_SECONDS="$(elapsed_seconds "$CONSUMER_CONFIGURE_START_NS" "$CONSUMER_CONFIGURE_END_NS")"

    CONSUMER_BUILD_START_NS="$(monotonic_now_ns)"
    cmake --build /consumer-build --target api7_web_consumer --verbose
    CONSUMER_BUILD_END_NS="$(monotonic_now_ns)"
    CONSUMER_BUILD_SECONDS="$(elapsed_seconds "$CONSUMER_BUILD_START_NS" "$CONSUMER_BUILD_END_NS")"

    node <<NODE
    const fs = require("node:fs");
    const entries = JSON.parse(fs.readFileSync("/consumer-build/compile_commands.json", "utf8"));
    if (!entries.length) throw new Error("API7 consumer compile database is empty");
    const forbidden = ["/src/", "/work/build/", "/work/stage/"];
    for (const entry of entries) {
      if (forbidden.some(path => entry.command.includes(path))) throw new Error("API7 consumer compile command references a denied path");
    }
    const command = entries.map(entry => entry.command).join(String.fromCharCode(32));
    if (!command.includes("/relocated/include")) throw new Error("API7 consumer did not use relocated public headers");
    console.log("api7_consumer_compile_paths: checkout=denied build=denied staging=denied relocated-headers=pass");
NODE
    LINK_COMMAND="$(cat /consumer-build/CMakeFiles/api7_web_consumer.dir/link.txt)"
    if [[ "$LINK_COMMAND" == *"/src/"* ||
          "$LINK_COMMAND" == *"/work/build/"* ||
          "$LINK_COMMAND" == *"/work/stage/"* ||
          "$LINK_COMMAND" != *"/relocated/lib/libfuturo-web.a"* ||
          "$LINK_COMMAND" != *"/relocated/lib/libmuhtari.a"* ]]; then
      printf "%s\\n" "error: API7 consumer did not link solely against the relocated package" >&2
      exit 6
    fi

    node /consumer-build/artifacts/api7_web_consumer.js > /consumer-output/api7-consumer.log
    grep -Fq \
      "api7_web_consumer: core=muhtari version=0.10.0 source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d api=7 behavior=6 profile=muhtari-ntsc-v1 configuration=muhtari-ntsc-joystick-default input_mask=0x3f3f3 fixture=generated-muhtari-a78-api7-v1 bytes=16512 sha256=783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256" \
      /consumer-output/api7-consumer.log
    grep -Fq "first_samples=54" /consumer-output/api7-consumer.log
    grep -Fq "steady_samples=801" /consumer-output/api7-consumer.log
    grep -Fq "input_cases=16 reset_guest=pass select_guest=pass media_copy=unsupported snapshot=unsupported pal=refused api8_profile=refused api8_pal_configuration=refused live_session_continued=pass result=pass" \
      /consumer-output/api7-consumer.log

    if emcmake cmake -S /consumer-source/api7-web-consumer \
        -B /consumer-build/api8-metadata-refusal \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
        -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
        -DEXPECTED_INSTALL_PREFIX=/relocated \
        -DEXPECTED_MUHTARI_API_REVISION=8 \
        > /consumer-output/api7-metadata-mismatch.log 2>&1; then
      printf "%s\\n" "error: API7 package accepted API8 expected metadata" >&2
      exit 6
    fi
    grep -Fq "installed browser package identity mismatch" /consumer-output/api7-metadata-mismatch.log

    LIBFUTURO_WEB_BUILD_ID="$(sed -nE "s/^set\\(libfuturo_web_BUILD_ID \\\"([^\\\"]+)\\\"\\)$/\\1/p" \
      /relocated/lib/cmake/libfuturo-web/libfuturo_webConfig.cmake)"
    test -n "$LIBFUTURO_WEB_BUILD_ID"
    WEB_ARCHIVE_SHA256="$(sha256sum /relocated/lib/libfuturo-web.a | cut -d " " -f 1)"
    MUHTARI_ARCHIVE_SHA256="$(sha256sum /relocated/lib/libmuhtari.a | cut -d " " -f 1)"
    CONSUMER_JS_SHA256="$(sha256sum /consumer-build/artifacts/api7_web_consumer.js | cut -d " " -f 1)"
    CONSUMER_WASM_SHA256="$(sha256sum /consumer-build/artifacts/api7_web_consumer.wasm | cut -d " " -f 1)"
    WEB_CONFIG_SHA256="$(sha256sum /relocated/lib/cmake/libfuturo-web/libfuturo_webConfig.cmake | cut -d " " -f 1)"
    CONSUMER_SOURCE_SHA256="$(sha256sum /consumer-source/muhtari_api7_web_consumer.c | cut -d " " -f 1)"
    export LIBFUTURO_WEB_BUILD_ID WEB_ARCHIVE_SHA256 MUHTARI_ARCHIVE_SHA256 \
      CONSUMER_JS_SHA256 CONSUMER_WASM_SHA256 WEB_CONFIG_SHA256 CONSUMER_SOURCE_SHA256 \
      CONSUMER_CONFIGURE_SECONDS CONSUMER_BUILD_SECONDS

    node <<NODE
    const fs = require("node:fs");
    const line = fs.readFileSync("/consumer-output/api7-consumer.log", "utf8").trim();
    const runner = JSON.parse(fs.readFileSync(process.env.LIBFUTURO_RUNNER_OBSERVATIONS, "utf8")).outer_runner;
    const packageTimings = JSON.parse(fs.readFileSync(process.env.LIBFUTURO_PACKAGE_TIMINGS, "utf8"));
    if (!line.endsWith("result=pass")) throw new Error("API7 consumer report marker missing");
    const report = {
      schema_version: 1, status: "api7-relocated-consumer-pass",
      evidence_scope: runner.kind + " runner; " + process.env.LIBFUTURO_SOURCE_SNAPSHOT + " source snapshot; API7 package/consumer only; browser not-run",
      runner,
      source: { revision: process.env.LIBFUTURO_SOURCE_REVISION, tree: process.env.LIBFUTURO_SOURCE_TREE, snapshot_kind: process.env.LIBFUTURO_SOURCE_SNAPSHOT },
      sdk: { image: process.env.LIBFUTURO_SDK_IMAGE, requested_platform: process.env.LIBFUTURO_SDK_PLATFORM, resolved_platform: process.env.LIBFUTURO_SDK_RESOLVED_PLATFORM },
      package: { target: "libfuturo::web", core: "muhtari", version: "0.10.0", source_revision: "d5fd241e3f4d701d73867cc2e465c56a6fe6793d", api_revision: 7, abi_revision: 1, behavior_revision: 6, profile_id: "muhtari-ntsc-v1", configuration_id: "muhtari-ntsc-joystick-default", profile_ids: ["muhtari-ntsc-v1"], configuration_ids: ["muhtari-ntsc-joystick-default"], libfuturo_build_id: process.env.LIBFUTURO_WEB_BUILD_ID, config_sha256: process.env.WEB_CONFIG_SHA256, web_archive_sha256: process.env.WEB_ARCHIVE_SHA256, core_archive_sha256: process.env.MUHTARI_ARCHIVE_SHA256 },
      fixture: { id: "generated-muhtari-a78-api7-v1", source: "project-owned-C-generator", bytes: 16512, sha256: "783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256", first_frame_samples: 54, first_frame_pcm_oracle: "fb41844364ec4a777d23f430416dd2ad5d8d4140824e9e56b96ded43b830854b", steady_frame_samples: 801, steady_frame_pcm_oracle: "2c8ebfc099b8c89d6b332be438b0efe5a72a957582ffa273baf3f6b1de1e829e", consumer_output: line },
      consumer: { source: "installed public headers only", source_sha256: process.env.CONSUMER_SOURCE_SHA256, javascript_sha256: process.env.CONSUMER_JS_SHA256, wasm_sha256: process.env.CONSUMER_WASM_SHA256, compile_paths: "checkout/build/staging denied; relocated headers only", linked_archives: "both resolved from relocated prefix", isolation: { checkout_path: "not-mounted", package_build_path: "not-mounted", staging_path: "not-mounted", package_prefix: "/relocated:read-only", consumer_source: "/consumer-source:read-only" }, input_cases: 16, reset_guest: "guest-output-oracle-pass", select_guest: "guest-output-oracle-pass", first_and_steady_oracles: "pass", live_session_after_refusal: "pass" },
      negative_controls: { api8_profile: "refused", pal_profile: "refused", api8_pal_configuration: "refused", api8_expected_package_metadata: "refused before consumer compile" },
      unsupported_capabilities: { in_memory_media_copy_battery_media: "unsupported", snapshot: "unsupported" },
      browser: "not-run", hosted_ci: "not-claimed-by-api7-package-route", hardware: "not-run", release: "not-run",
      timings_seconds: { ...packageTimings, consumer_configure: Number(process.env.CONSUMER_CONFIGURE_SECONDS), consumer_build: Number(process.env.CONSUMER_BUILD_SECONDS) }
    };
    fs.writeFileSync("/consumer-output/consumer-report.json", JSON.stringify(report, null, 2) + "\n", { mode: 0o600 });
NODE
    chown -R "$LIBFUTURO_RETURN_UID:$LIBFUTURO_RETURN_GID" /consumer-build /consumer-output
  ' 2>&1 | tee "$LOG_PATH"

cp "$CONSUMER_OUTPUT/consumer-report.json" "$EVIDENCE_DIR/consumer-report.json"
cp "$CONSUMER_OUTPUT/api7-consumer.log" "$EVIDENCE_DIR/api7-consumer.log"
cp "$CONSUMER_OUTPUT/api7-metadata-mismatch.log" "$EVIDENCE_DIR/api7-metadata-mismatch.log"
printf 'API7 relocated consumer: checkout=denied build=denied staging=denied report=%s\n' \
  "${EVIDENCE_DIR#"$RUN_DIR"/}/consumer-report.json"
