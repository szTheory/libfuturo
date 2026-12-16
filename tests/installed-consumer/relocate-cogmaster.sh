#!/bin/bash
set -euo pipefail

if [[ "${1:-}" == --consumer-stage ]]; then
  shift
  consumer_source=$1
  consumer_build=$2
  moved_prefix=$3
  original_prefix=$4
  compiler=$5
  sdk=$6
  cmake_bin=$7
  ctest_bin=$8
  generator=$9
  make_program=${10}
  root_dir=${11}
  build_dir=${12}
  scratch=${13}
  install_libdir=${14}
  install_datadir=${15}
  genewhip_enabled=${16}
  start_total=$(date +%s)
  clean_path="$(dirname "$cmake_bin"):$(dirname "$compiler"):/usr/bin:/bin:/usr/sbin:/sbin"
  generator_args=()
  make_program_args=()
  if [[ -n "$generator" ]]; then
    generator_args=(-G "$generator")
  fi
  if [[ -n "$make_program" ]]; then
    make_program_args=("-DCMAKE_MAKE_PROGRAM=$make_program")
  fi
  install_layout_args=(
    "-DEXPECTED_INSTALL_LIBDIR=$install_libdir"
    "-DEXPECTED_INSTALL_DATADIR=$install_datadir"
  )
  mkdir -p "$scratch/home" "$scratch/tmp"

  if [[ -e "$original_prefix" ]]; then
    echo "relocated consumer: original install prefix still exists: $original_prefix" >&2
    exit 21
  fi
  if [[ ! -r "$moved_prefix/$install_libdir/cmake/libfuturo/libfuturoConfig.cmake" ||
        ! -r "$moved_prefix/$install_libdir/libcogmaster.a" ]]; then
    echo 'relocated consumer: moved package is not readable' >&2
    exit 22
  fi
  if [[ -r "$root_dir/CMakeLists.txt" || -r "$build_dir/CMakeCache.txt" ]]; then
    echo 'relocated consumer: checkout/build denial control was not active' >&2
    exit 23
  fi

  configure_start=$(date +%s)
  configure_args=(
    -S "$consumer_source"
    -B "$consumer_build"
    -DEXPECTED_INSTALL_PREFIX="$moved_prefix"
    -DEXPECTED_MUHTARI_ENABLED=ON
    -DEXPECTED_MUHTARI_API_REVISION=7
    -DEXPECTED_GABBABOY_ENABLED=ON
    -DEXPECTED_COGMASTER_ENABLED=ON
    "-DEXPECTED_GENEWHIP_ENABLED=$genewhip_enabled"
    "${install_layout_args[@]}"
    -DLIBFUTURO_COGMASTER_SMS_ONLY=ON
    -DCMAKE_BUILD_TYPE=Debug
    -DCMAKE_C_COMPILER="$compiler"
    -DCMAKE_OSX_ARCHITECTURES=arm64
    -DCMAKE_OSX_SYSROOT="$sdk"
    -DCMAKE_PREFIX_PATH=
    -DCMAKE_MODULE_PATH=
    -DCMAKE_FIND_PACKAGE_NO_PACKAGE_REGISTRY=ON
    -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF
    -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF
    -DCMAKE_FIND_USE_PACKAGE_ROOT_PATH=OFF
    -DCMAKE_EXPORT_NO_PACKAGE_REGISTRY=ON
    -DFETCHCONTENT_FULLY_DISCONNECTED=ON
  )
  configure_args+=("${generator_args[@]}" "${make_program_args[@]}")
  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC "$cmake_bin" "${configure_args[@]}" \
      > "$scratch/consumer-configure.log" 2>&1; then
    :
  else
    cat "$scratch/consumer-configure.log" >&2
    exit 24
  fi
  configure_elapsed=$(( $(date +%s) - configure_start ))

  build_start=$(date +%s)
  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC "$cmake_bin" --build "$consumer_build" \
      --target cogmaster_sms_consumer cogmaster_gg_consumer \
      cogmaster_battery_consumer --parallel 2 \
      > "$scratch/consumer-build.log" 2>&1; then
    :
  else
    cat "$scratch/consumer-build.log" >&2
    exit 25
  fi
  build_elapsed=$(( $(date +%s) - build_start ))

  for target in cogmaster_sms_consumer cogmaster_gg_consumer \
      cogmaster_battery_consumer; do
    link_file="$consumer_build/CMakeFiles/$target.dir/link.txt"
    if [[ ! -r "$link_file" ]] ||
       ! grep -Fq "$moved_prefix/$install_libdir/libcogmaster.a" "$link_file" ||
       ! grep -Fq "$moved_prefix/$install_libdir/liblibfuturo.a" "$link_file" ||
       grep -Fq "$root_dir" "$link_file" ||
       grep -Fq "$build_dir" "$link_file"; then
      echo "relocated consumer: $target did not link only moved package artifacts" >&2
      exit 26
    fi
  done

  ctest_start=$(date +%s)
  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC "$ctest_bin" --test-dir "$consumer_build" \
      --no-tests=error --verbose \
      > "$scratch/consumer-ctest.log" 2>&1; then
    :
  else
    cat "$scratch/consumer-ctest.log" >&2
    exit 27
  fi
  ctest_elapsed=$(( $(date +%s) - ctest_start ))
  expected_installed_tests=(
    cogmaster_sms_installed
    cogmaster_sms_installed_oracle_controls
    cogmaster_gg_installed
    cogmaster_battery_installed_contract
    cogmaster_battery_installed
  )
  for expected_test in "${expected_installed_tests[@]}"; do
    result_pattern="^[[:space:]]*[0-9]+/5[[:space:]]+Test[[:space:]]+#[[:space:]]*[0-9]+:[[:space:]]+${expected_test}[[:space:]]+\.+[[:space:]]+Passed([[:space:]]|$)"
    passed_count=$(grep -Ec "$result_pattern" "$scratch/consumer-ctest.log" || true)
    if [[ "$passed_count" != 1 ]]; then
      cat "$scratch/consumer-ctest.log" >&2
      echo "relocated consumer: expected one passed result for $expected_test" >&2
      exit 28
    fi
  done
  if ! grep -Eq '100% tests passed(, 0 tests failed)? out of 5' \
      "$scratch/consumer-ctest.log" ||
     ! grep -Fq \
      'cogmaster_gg: profile=cogmaster-gg-ntsc-v1 crop=160x144 stereo=start-guest result=pass' \
      "$scratch/consumer-ctest.log" ||
     ! grep -Fq \
      'cogmaster_gg: video,PCM,Start oracle mutations rejected result=pass' \
      "$scratch/consumer-ctest.log" ||
     ! grep -Fq \
      'cogmaster_battery_contract: classified-copy-import=pass unknown-media-refusal=pass guard-and-continuation=pass' \
      "$scratch/consumer-ctest.log" ||
     ! grep -Fq \
      'cogmaster_battery_source_save_restart: fixture_sha256=bebe7dd486c9e0f4c903d0f2b83ddba312b5bf8c1ef1d199d372e50f4845c7fb children=5 unique_pids=pass import_diverged=pass no_import=pass partial_stage=97 preserved_bytes=32768 recovery=pass' \
      "$scratch/consumer-ctest.log"; then
    cat "$scratch/consumer-ctest.log" >&2
    echo 'relocated consumer: installed journey results or proof markers were incomplete' >&2
    exit 28
  fi

  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC \
      "$consumer_build/cogmaster_gg_consumer" --source \
      "$consumer_source/fixtures/cogmaster-v0.22.0-eeprom.gg" \
      > "$scratch/consumer-gg-eeprom.log" 2>&1; then
    :
  else
    cat "$scratch/consumer-gg-eeprom.log" >&2
    echo 'relocated consumer: real GG EEPROM journey failed' >&2
    exit 28
  fi
  gg_eeprom_marker='cogmaster_gg: verified 128-byte EEPROM fresh=1 restored=2 disabled-write=preserved result=pass'
  if ! grep -Fqx "$gg_eeprom_marker" "$scratch/consumer-gg-eeprom.log"; then
    cat "$scratch/consumer-gg-eeprom.log" >&2
    echo 'relocated consumer: exact GG EEPROM lifecycle evidence is missing' >&2
    exit 28
  fi

  mutation_start=$(date +%s)
  expected_paths=(
    "$install_libdir/libcogmaster.a"
    "$install_datadir/libfuturo/cogmaster/v0.22.0.json"
    "$install_datadir/licenses/cogmaster/LICENSE"
    "$install_datadir/licenses/cogmaster/THIRD-PARTY-NOTICES.md"
    "$install_datadir/licenses/cogmaster/PROVENANCE-NOTE.md"
  )
  mutation_count=0
  for relative_path in "${expected_paths[@]}"; do
    for mutation in missing altered; do
      mutation_prefix="$scratch/mutation-${mutation_count}-prefix"
      mutation_build="$scratch/mutation-${mutation_count}-build"
      mkdir -p "$mutation_prefix"
      cp -R "$moved_prefix/." "$mutation_prefix/"
      if [[ "$mutation" == missing ]]; then
        rm -f "$mutation_prefix/$relative_path"
        expected_message="required pinned file is missing: $relative_path"
      else
        printf x >> "$mutation_prefix/$relative_path"
        expected_message="pinned file digest differs: $relative_path"
      fi
      if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
          LANG=C LC_ALL=C TZ=UTC "$cmake_bin" \
          -S "$consumer_source" -B "$mutation_build" \
          -DEXPECTED_INSTALL_PREFIX="$mutation_prefix" \
          -DEXPECTED_MUHTARI_ENABLED=ON -DEXPECTED_MUHTARI_API_REVISION=7 \
          -DEXPECTED_GABBABOY_ENABLED=ON -DEXPECTED_COGMASTER_ENABLED=ON \
          "${install_layout_args[@]}" \
          "-DLIBFUTURO_EXPECTED_PACKAGE_REJECTION=$expected_message" \
          -DCMAKE_BUILD_TYPE=Debug "-DCMAKE_C_COMPILER=$compiler" \
          -DCMAKE_OSX_ARCHITECTURES=arm64 "-DCMAKE_OSX_SYSROOT=$sdk" \
          -DCMAKE_PREFIX_PATH= -DCMAKE_MODULE_PATH= \
          -DCMAKE_FIND_PACKAGE_NO_PACKAGE_REGISTRY=ON \
          -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
          -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
          -DCMAKE_FIND_USE_PACKAGE_ROOT_PATH=OFF \
          -DCMAKE_EXPORT_NO_PACKAGE_REGISTRY=ON \
          -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
          "${generator_args[@]}" "${make_program_args[@]}" \
          > "$scratch/mutation-${mutation_count}.log" 2>&1; then
        if ! grep -Fq "cogmaster_package_mutation: rejected='$expected_message' result=pass" \
            "$scratch/mutation-${mutation_count}.log"; then
          cat "$scratch/mutation-${mutation_count}.log" >&2
          echo "relocated consumer: mutation was not rejected as expected: $relative_path ($mutation)" >&2
          exit 29
        fi
      else
        cat "$scratch/mutation-${mutation_count}.log" >&2
        exit 30
      fi
      mutation_count=$((mutation_count + 1))
    done
  done

  escape_prefix="$scratch/mutation-escape-prefix"
  escape_build="$scratch/mutation-escape-build"
  mkdir -p "$escape_prefix"
  cp -R "$moved_prefix/." "$escape_prefix/"
  rm "$escape_prefix/$install_libdir/libcogmaster.a"
  ln -s "$moved_prefix/$install_libdir/libcogmaster.a" \
    "$escape_prefix/$install_libdir/libcogmaster.a"
  expected_message="pinned file escapes or links outside the installation: $install_libdir/libcogmaster.a"
  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC "$cmake_bin" \
      -S "$consumer_source" -B "$escape_build" \
      -DEXPECTED_INSTALL_PREFIX="$escape_prefix" \
      -DEXPECTED_MUHTARI_ENABLED=ON -DEXPECTED_MUHTARI_API_REVISION=7 \
      -DEXPECTED_GABBABOY_ENABLED=ON -DEXPECTED_COGMASTER_ENABLED=ON \
      "${install_layout_args[@]}" \
      "-DLIBFUTURO_EXPECTED_PACKAGE_REJECTION=$expected_message" \
      -DCMAKE_BUILD_TYPE=Debug "-DCMAKE_C_COMPILER=$compiler" \
      -DCMAKE_OSX_ARCHITECTURES=arm64 "-DCMAKE_OSX_SYSROOT=$sdk" \
      -DCMAKE_PREFIX_PATH= -DCMAKE_MODULE_PATH= \
      -DCMAKE_FIND_PACKAGE_NO_PACKAGE_REGISTRY=ON \
      -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
      -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
      -DCMAKE_FIND_USE_PACKAGE_ROOT_PATH=OFF \
      -DCMAKE_EXPORT_NO_PACKAGE_REGISTRY=ON \
      -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
      "${generator_args[@]}" "${make_program_args[@]}" \
      > "$scratch/mutation-escape.log" 2>&1; then
    if ! grep -Fq "cogmaster_package_mutation: rejected='$expected_message' result=pass" \
        "$scratch/mutation-escape.log"; then
      cat "$scratch/mutation-escape.log" >&2
      echo 'relocated consumer: escaping archive was rejected by the wrong check' >&2
      exit 31
    fi
  else
    cat "$scratch/mutation-escape.log" >&2
    exit 32
  fi

  conflict_build="$scratch/mutation-foreign-target-build"
  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC "$cmake_bin" \
      -S "$consumer_source" -B "$conflict_build" \
      -DEXPECTED_INSTALL_PREFIX="$moved_prefix" \
      -DEXPECTED_MUHTARI_ENABLED=ON -DEXPECTED_MUHTARI_API_REVISION=7 \
      -DEXPECTED_GABBABOY_ENABLED=ON -DEXPECTED_COGMASTER_ENABLED=ON \
      "${install_layout_args[@]}" \
      -DLIBFUTURO_PRELOADED_CORE_CONFLICT=cogmaster \
      -DCMAKE_BUILD_TYPE=Debug "-DCMAKE_C_COMPILER=$compiler" \
      -DCMAKE_OSX_ARCHITECTURES=arm64 "-DCMAKE_OSX_SYSROOT=$sdk" \
      -DCMAKE_PREFIX_PATH= -DCMAKE_MODULE_PATH= \
      -DCMAKE_FIND_PACKAGE_NO_PACKAGE_REGISTRY=ON \
      -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
      -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
      -DCMAKE_FIND_USE_PACKAGE_ROOT_PATH=OFF \
      -DCMAKE_EXPORT_NO_PACKAGE_REGISTRY=ON \
      -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
      "${generator_args[@]}" "${make_program_args[@]}" \
      > "$scratch/mutation-foreign-target.log" 2>&1; then
    if ! grep -Fq 'core_identity_conflict: core=cogmaster rejected=pass' \
        "$scratch/mutation-foreign-target.log"; then
      cat "$scratch/mutation-foreign-target.log" >&2
      echo 'relocated consumer: foreign Cogmaster target control did not run' >&2
      exit 33
    fi
  else
    cat "$scratch/mutation-foreign-target.log" >&2
    exit 34
  fi
  mutation_elapsed=$(( $(date +%s) - mutation_start ))
  total_elapsed=$(( $(date +%s) - start_total ))
  printf 'consumer_configure_seconds=%s\nconsumer_build_seconds=%s\nconsumer_ctest_seconds=%s\nconsumer_ctest_cases=5\npackage_mutation_controls=%s\npackage_mutations_seconds=%s\n' \
    "$configure_elapsed" "$build_elapsed" "$ctest_elapsed" \
    "$((mutation_count * 2 + 2))" "$mutation_elapsed" > "$scratch/consumer-report.txt"
  printf 'consumer_total_seconds=%s\n' "$total_elapsed" >> "$scratch/consumer-report.txt"
  printf 'cogmaster_gg_eeprom=%s\n' "$gg_eeprom_marker" \
    >> "$scratch/consumer-report.txt"
  exit 0
fi

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <configured source build directory>" >&2
  exit 2
fi

script_dir=$(cd -- "$(dirname -- "$0")" && pwd -P)
root_dir=$(cd -- "$script_dir/../.." && pwd -P)
build_dir=$1
if [[ "$build_dir" != /* ]]; then
  build_dir="$root_dir/$build_dir"
fi
if [[ ! -d "$build_dir" ]]; then
  echo "relocated consumer: configured source build directory is missing: $build_dir" >&2
  exit 2
fi
build_dir=$(cd -- "$build_dir" && pwd -P)
if [[ ! -r "$build_dir/CMakeCache.txt" || ! -r "$build_dir/CMakeFiles/Export" ]]; then
  echo 'relocated consumer: configure the source build with Cogmaster before running this test' >&2
  exit 2
fi
case "$(uname -s)/$(uname -m)" in
  Darwin/arm64) ;;
  *) echo "relocated consumer: unsupported native target $(uname -s)/$(uname -m)" >&2; exit 2 ;;
esac
for expected in \
    'LIBFUTURO_ENABLE_COGMASTER:BOOL=ON' \
    'LIBFUTURO_ENABLE_MUHTARI:BOOL=ON' \
    'LIBFUTURO_ENABLE_GABBABOY:BOOL=ON'; do
  if ! grep -Fqx "$expected" "$build_dir/CMakeCache.txt"; then
    echo "relocated consumer: source build is missing required option $expected" >&2
    exit 3
  fi
done

archive="$build_dir/_deps/cogmaster-v0.22.0/cogmaster-library-macos-arm64.zip"
genewhip_enabled=$(sed -n 's/^LIBFUTURO_ENABLE_GENEWHIP:BOOL=//p' \
  "$build_dir/CMakeCache.txt")
library="$build_dir/_deps/cogmaster-v0.22.0/verified/lib/libcogmaster.a"
receipt="$build_dir/cogmaster-v0.22.0-receipt.json"
install_libdir=$(sed -n 's/^CMAKE_INSTALL_LIBDIR:[^=]*=//p' \
  "$build_dir/CMakeCache.txt" | head -n 1)
install_datadir=$(sed -n 's/^CMAKE_INSTALL_DATADIR:[^=]*=//p' \
  "$build_dir/CMakeCache.txt" | head -n 1)
install_libdir=${install_libdir:-lib}
install_datadir=${install_datadir:-share}
if [[ "$install_libdir" == /* || "$install_datadir" == /* ]]; then
  echo 'relocated consumer: Cogmaster proof requires relative CMake install directories' >&2
  exit 3
fi
if [[ ! -r "$archive" || ! -r "$library" || ! -r "$receipt" ||
      ! -r "$root_dir/CMakeLists.txt" ||
      ! -r "$build_dir/CMakeCache.txt" ]]; then
  echo 'relocated consumer: host-side source/build positive access check failed' >&2
  exit 3
fi
cmake_bin=$(command -v cmake)
ctest_bin=$(command -v ctest)
compiler=$(sed -n 's/^CMAKE_C_COMPILER:[^=]*=//p' "$build_dir/CMakeCache.txt" | head -n 1)
sdk=$(sed -n 's/^CMAKE_OSX_SYSROOT:[^=]*=//p' "$build_dir/CMakeCache.txt" | head -n 1)
generator=$(sed -n 's/^CMAKE_GENERATOR:INTERNAL=//p' "$build_dir/CMakeCache.txt" | head -n 1)
make_program=$(sed -n 's/^CMAKE_MAKE_PROGRAM:FILEPATH=//p' "$build_dir/CMakeCache.txt" | head -n 1)
if [[ -z "$compiler" || -z "$sdk" ]]; then
  echo 'relocated consumer: configured compiler or SDK is missing' >&2
  exit 3
fi

scratch=$(mktemp -d /private/tmp/libfuturo-cogmaster-relocate.XXXXXX)
total_start=$(date +%s)
original_prefix="$scratch/original-prefix"
moved_prefix="$scratch/moved-prefix"
consumer_source="$scratch/consumer-source"
consumer_build="$scratch/consumer-build"
stage_script="$scratch/consumer-stage.sh"
report_tmp="$scratch/relocation-report.txt"
STAGE_ROOT="$scratch/absent-isolation-stage"
ROOT_DIR=$root_dir
BUILD_DIR=$build_dir
SCRATCH=$scratch
REPORT_TMP=$report_tmp
header_recovery_needed=0
header_extract_dir="$build_dir/_deps/cogmaster-v0.22.0/verified"
header_cache_file=
. "$root_dir/scripts/process-tree-cleanup.sh"
. "$script_dir/relocate-bounded-stage.sh"

cleanup() {
  status=$?
  trap - EXIT HUP INT TERM
  if [[ "$header_recovery_needed" -eq 1 &&
        -n "$header_extract_dir" && -n "$archive" ]]; then
    mkdir -p "$header_extract_dir"
    if ! (cd "$header_extract_dir" && "$cmake_bin" -E tar xf "$archive"); then
      echo 'relocated consumer: failed to restore the verified Cogmaster extraction' >&2
      status=1
    fi
  fi
  rm -rf -- "$scratch"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -p "$original_prefix" "$consumer_source/fixtures"
cp "$script_dir/CMakeLists.txt" "$consumer_source/CMakeLists.txt"
cp "$script_dir/cogmaster_sms.c" \
  "$script_dir/cogmaster_sms_fixture.h" \
  "$script_dir/cogmaster_sms_oracle.h" \
  "$script_dir/cogmaster_gg.c" \
  "$script_dir/cogmaster_gg_fixture.h" \
  "$script_dir/cogmaster_gg_oracle.h" \
  "$script_dir/cogmaster_battery.c" "$consumer_source/"
cp "$script_dir/fixtures/cogmaster-v0.22.0-battery.sms" \
  "$consumer_source/fixtures/"
cp "$script_dir/fixtures/cogmaster-v0.22.0-eeprom.gg" \
  "$consumer_source/fixtures/"
cp "$root_dir/cmake/ExpectCogmasterBatteryRestart.cmake" \
  "$consumer_source/ExpectCogmasterBatteryRestart.cmake"
cp "$root_dir/src/sha256.c" "$root_dir/src/sha256.h" "$consumer_source/"
for input in CMakeLists.txt cogmaster_sms.c cogmaster_sms_fixture.h \
    cogmaster_sms_oracle.h cogmaster_gg.c cogmaster_gg_fixture.h \
    cogmaster_gg_oracle.h cogmaster_battery.c; do
  if ! cmp -s "$consumer_source/$input" "$script_dir/$input"; then
    echo "relocated consumer: staged consumer input differs from source: $input" >&2
    exit 4
  fi
done
if ! cmp -s "$consumer_source/ExpectCogmasterBatteryRestart.cmake" \
    "$root_dir/cmake/ExpectCogmasterBatteryRestart.cmake" ||
   ! cmp -s "$consumer_source/fixtures/cogmaster-v0.22.0-battery.sms" \
    "$script_dir/fixtures/cogmaster-v0.22.0-battery.sms" ||
   ! cmp -s "$consumer_source/fixtures/cogmaster-v0.22.0-eeprom.gg" \
    "$script_dir/fixtures/cogmaster-v0.22.0-eeprom.gg"; then
  echo 'relocated consumer: staged battery runner or fixture differs from source' >&2
  exit 4
fi
for input in sha256.c sha256.h; do
  if ! cmp -s "$consumer_source/$input" "$root_dir/src/$input"; then
    echo "relocated consumer: staged hash helper differs from source: $input" >&2
    exit 4
  fi
done

# Prove that a modified extracted header is discarded when the verified ZIP
# is reprocessed on configure. Keep a clean archive extraction for both the
# comparison and recovery if the test itself fails.
header_reference="$scratch/cogmaster-header-reference"
mkdir -p "$header_reference"
if ! (cd "$header_reference" && "$cmake_bin" -E tar xf "$archive"); then
  echo 'relocated consumer: could not extract the pinned Cogmaster header reference' >&2
  exit 4
fi
header_reference_file="$header_reference/include/cogmaster.h"
header_cache_file="$header_extract_dir/include/cogmaster.h"
if [[ ! -r "$header_reference_file" || ! -r "$header_cache_file" ||
      -L "$header_cache_file" ]]; then
  echo 'relocated consumer: Cogmaster header reconfigure control inputs are missing' >&2
  exit 4
fi
header_recovery_needed=1
printf '\n/* configure must replace modified extracted headers */\n' \
  >> "$header_cache_file"
if "$cmake_bin" -S "$root_dir" -B "$build_dir" \
    > "$scratch/header-reconfigure.log" 2>&1; then
  :
else
  cat "$scratch/header-reconfigure.log" >&2
  echo 'relocated consumer: source configure failed after the header tamper control' >&2
  exit 4
fi
if ! cmp -s "$header_reference_file" "$header_cache_file"; then
  echo 'relocated consumer: modified Cogmaster header survived reconfigure' >&2
  exit 4
fi
header_recovery_needed=0
printf 'header_tamper_reconfigure=restored\n' >> "$report_tmp"

install_start=$(date +%s)
if "$cmake_bin" --install "$build_dir" --prefix "$original_prefix" \
    > "$scratch/install.log" 2>&1; then
  :
else
  cat "$scratch/install.log" >&2
  exit 5
fi
install_elapsed=$(( $(date +%s) - install_start ))
for installed_pair in \
    "$library|$original_prefix/$install_libdir/libcogmaster.a" \
    "$receipt|$original_prefix/$install_datadir/libfuturo/cogmaster/v0.22.0.json" \
    "$root_dir/notices/cogmaster/LICENSE|$original_prefix/$install_datadir/licenses/cogmaster/LICENSE" \
    "$root_dir/notices/cogmaster/THIRD-PARTY-NOTICES.md|$original_prefix/$install_datadir/licenses/cogmaster/THIRD-PARTY-NOTICES.md" \
    "$root_dir/notices/cogmaster/PROVENANCE-NOTE.md|$original_prefix/$install_datadir/licenses/cogmaster/PROVENANCE-NOTE.md"; do
  source_file=${installed_pair%%|*}
  installed_file=${installed_pair#*|}
  if [[ ! -f "$installed_file" ]] || ! cmp -s "$source_file" "$installed_file"; then
    echo "relocated consumer: enabled install bytes differ: ${installed_file#"$original_prefix/"}" >&2
    exit 6
  fi
done
mv "$original_prefix" "$moved_prefix"
if [[ -e "$original_prefix" ||
      ! -r "$moved_prefix/$install_libdir/cmake/libfuturo/libfuturoConfig.cmake" ]]; then
  echo 'relocated consumer: install relocation did not remove the original prefix' >&2
  exit 7
fi

bad_profile="$scratch/no-denial.sandbox.sb"
cat > "$bad_profile" <<'EOF'
(version 1)
(allow default)
EOF
set +e
bad_probe_output=$("$(command -v sandbox-exec)" -f "$bad_profile" /bin/sh -c \
  'if [ -r "$1/CMakeLists.txt" ]; then echo "missing-denial-control: checkout remained readable"; exit 41; fi; exit 0' \
  probe "$root_dir" 2>&1)
bad_probe_status=$?
set -e
if [[ $bad_probe_status -ne 41 ]] ||
   [[ "$bad_probe_output" != *'missing-denial-control: checkout remained readable'* ]]; then
  echo 'relocated consumer: missing-denial negative control did not fail as expected' >&2
  printf '%s\n' "$bad_probe_output" >&2
  exit 8
fi

cp "$script_dir/relocate-cogmaster.sh" "$stage_script"
chmod +x "$stage_script"
# The isolated profile denies the source build tree. Start the child from its
# disposable staging area so its inherited working directory remains usable.
cd "$scratch"
if run_isolated_stage cogmaster-relocated 480 /bin/bash "$stage_script" \
    --consumer-stage "$consumer_source" "$consumer_build" "$moved_prefix" \
    "$original_prefix" "$compiler" "$sdk" "$cmake_bin" "$ctest_bin" \
    "$generator" "$make_program" "$root_dir" "$build_dir" "$scratch" \
    "$install_libdir" "$install_datadir" "${genewhip_enabled:-OFF}"; then
  :
else
  stage_status=$?
  exit "$stage_status"
fi
total_elapsed=$(( $(date +%s) - total_start ))
printf 'install_seconds=%s\nrelocation_total_seconds=%s\n' \
  "$install_elapsed" "$total_elapsed" >> "$report_tmp"
if [[ -r "$scratch/consumer-report.txt" ]]; then
  cat "$scratch/consumer-report.txt" >> "$report_tmp"
fi
cat "$report_tmp"
printf 'cogmaster_sms_relocated: source=public consumer=relocated denial=verified mutations=complete result=pass\n'
printf 'cogmaster_gg_installed: package=relocated profile=cogmaster-gg-ntsc-v1 crop=160x144 stereo=interleaved Start=guest oracle=pass denial=verified result=pass\n'
printf 'cogmaster_gg_eeprom: verified 128-byte EEPROM fresh=1 restored=2 disabled-write=preserved result=pass\n'
printf 'cogmaster_battery_installed: package=relocated fixture=cogmaster-v0.22.0-battery.sms bytes=65536 sram=32768 children=5 unique-pids=pass failed-replacement=97-byte prior=preserved recovery=pass denial=verified result=pass\n'
