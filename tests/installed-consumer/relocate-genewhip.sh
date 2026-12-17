#!/bin/bash
set -euo pipefail

if [[ "${1:-}" != --consumer-stage ]]; then
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
root_dir=$(cd -- "$script_dir/../.." && pwd)
build_dir=${1:?usage: relocate-genewhip.sh BUILD_DIR}
build_dir=$(cd -- "$build_dir" && pwd)
read_cache() {
  sed -n "s/^$1:[^=]*=//p" "$build_dir/CMakeCache.txt" | head -n 1
}
cmake_bin=$(command -v cmake)
ctest_bin=$(command -v ctest)
nm_tool=$(command -v nm || true)
compiler=$(read_cache CMAKE_C_COMPILER)
sdk=$(read_cache CMAKE_OSX_SYSROOT)
generator=$(sed -n 's/^CMAKE_GENERATOR:INTERNAL=//p' \
  "$build_dir/CMakeCache.txt" | head -n 1)
make_program=$(sed -n 's/^CMAKE_MAKE_PROGRAM:FILEPATH=//p' \
  "$build_dir/CMakeCache.txt" | head -n 1)
install_libdir=$(read_cache CMAKE_INSTALL_LIBDIR)
install_datadir=$(read_cache CMAKE_INSTALL_DATADIR)
install_libdir=${install_libdir:-lib}
install_datadir=${install_datadir:-share}
if [[ -z "$compiler" || -z "$sdk" || "$install_libdir" == /* ||
      "$install_datadir" == /* ]]; then
  echo 'genewhip relocation: missing native toolchain or relative install layout' >&2
  exit 3
fi
if [[ -z "$nm_tool" || ! -r "$build_dir/liblibfuturo.a" ]] ||
   ! public_symbols=$("$nm_tool" -g "$build_dir/liblibfuturo.a"); then
  echo 'genewhip relocation: could not inspect the public archive symbols' >&2
  exit 3
fi
if grep -Eq '_?lf_genewhip_set_output_fault_for_testing$' <<< "$public_symbols"; then
  echo 'genewhip relocation: private output-fault selector entered the public archive' >&2
  exit 3
fi

scratch=$(mktemp -d /private/tmp/libfuturo-genewhip-relocate.XXXXXX)
original_prefix="$scratch/original-prefix"
moved_prefix="$scratch/moved-prefix"
consumer_source="$scratch/consumer-source"
consumer_build="$scratch/consumer-build"
stage_root="$scratch/absent-isolation-stage"
report_tmp="$scratch/relocation-report.txt"
stage_script="$scratch/consumer-stage.sh"
ROOT_DIR=$root_dir
BUILD_DIR=$build_dir
SCRATCH=$scratch
STAGE_ROOT=$stage_root
REPORT_TMP=$report_tmp
. "$root_dir/scripts/process-tree-cleanup.sh"
. "$script_dir/relocate-bounded-stage.sh"

cleanup() {
  status=$?
  trap - EXIT HUP INT TERM
  rm -rf -- "$scratch"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -p "$original_prefix" "$consumer_source"
cp "$script_dir/CMakeLists.txt" "$script_dir/genewhip.c" \
  "$script_dir/genewhip_fixture.h" "$script_dir/genewhip_oracle.h" \
  "$script_dir/genewhip_sram.c" "$script_dir/genewhip_sram_fixture.h" \
  "$root_dir/src/sha256.c" "$root_dir/src/sha256.h" "$consumer_source/"
cp "$root_dir/cmake/ExpectGenewhipSramRestart.cmake" \
  "$consumer_source/ExpectGenewhipSramRestart.cmake"
for input in CMakeLists.txt genewhip.c genewhip_fixture.h \
    genewhip_oracle.h genewhip_sram.c genewhip_sram_fixture.h \
    ExpectGenewhipSramRestart.cmake sha256.c sha256.h; do
  if [[ "$input" == sha256.c || "$input" == sha256.h ]]; then
    source_file="$root_dir/src/$input"
  elif [[ "$input" == ExpectGenewhipSramRestart.cmake ]]; then
    source_file="$root_dir/cmake/$input"
  else
    source_file="$script_dir/$input"
  fi
  if ! cmp -s "$consumer_source/$input" "$source_file"; then
    echo "genewhip relocation: staged source differs: $input" >&2
    exit 4
  fi
done

sdk_root="$build_dir/_deps/genewhip-v0.6.0/verified/genewhip-0.6.0-sdk-diagnostic-darwin-arm64"
qualification="$build_dir/_deps/genewhip-v0.6.0/genewhip-0.6.0-sdk-diagnostic-darwin-arm64.tar.gz.qualification.json"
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
    "$sdk_root/lib/libgenewhip_core.a|$original_prefix/$install_libdir/libgenewhip_core.a" \
    "$qualification|$original_prefix/$install_datadir/libfuturo/genewhip/$(basename "$qualification")" \
    "$root_dir/notices/genewhip/LICENSE|$original_prefix/$install_datadir/licenses/genewhip/LICENSE" \
    "$root_dir/notices/genewhip/SingleStepTests-LICENSE|$original_prefix/$install_datadir/licenses/genewhip/SingleStepTests-LICENSE" \
    "$root_dir/notices/genewhip/THIRD-PARTY-ymfm.txt|$original_prefix/$install_datadir/licenses/genewhip/THIRD-PARTY-ymfm.txt"; do
  source_file=${installed_pair%%|*}
  installed_file=${installed_pair#*|}
  if [[ ! -f "$installed_file" ]] || ! cmp -s "$source_file" "$installed_file"; then
    echo "genewhip relocation: installed bytes differ: ${installed_file#"$original_prefix/"}" >&2
    exit 6
  fi
done
if find "$original_prefix" \( -name 'libfuturo_genewhip_output_faults.a' \
    -o -name 'genewhip_output_faults' \) -print | grep -q .; then
  echo 'genewhip relocation: private output-fault target was installed' >&2
  exit 6
fi
mv "$original_prefix" "$moved_prefix"
if [[ -e "$original_prefix" ||
      ! -r "$moved_prefix/$install_libdir/cmake/libfuturo/libfuturoConfig.cmake" ]]; then
  echo 'genewhip relocation: moved install prefix is not independent' >&2
  exit 7
fi

# Verify the ineffective-denial control is sensitive before using the real
# profile. It must detect that the checkout is readable when the deny is absent.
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
  echo 'genewhip relocation: missing-denial control did not fail as expected' >&2
  printf '%s\n' "$bad_probe_output" >&2
  exit 8
fi

cp "$script_dir/relocate-genewhip.sh" "$stage_script"
chmod +x "$stage_script"
cd "$scratch"
run_isolated_stage genewhip-relocated 480 /bin/bash "$stage_script" \
  --consumer-stage "$consumer_source" "$consumer_build" "$moved_prefix" \
  "$original_prefix" "$compiler" "$sdk" "$cmake_bin" "$ctest_bin" \
  "$generator" "$make_program" "$root_dir" "$build_dir" "$scratch" \
  "$install_libdir" "$install_datadir"
printf 'install_seconds=%s\n' "$install_elapsed" >> "$report_tmp"
cat "$report_tmp"
printf 'genewhip_relocated: package=relocated profile=genewhip-ntsc-v1 assertions=228 h32=verified sram=verified denial=verified mutations=archive,qualification,notice,target private-seam=absent result=pass\n'
exit 0
fi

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
  report_tmp="$scratch/consumer-report.txt"
  clean_path="$(dirname "$cmake_bin"):$(dirname "$compiler"):/usr/bin:/bin:/usr/sbin:/sbin"
  generator_args=()
  make_program_args=()
  if [[ -n "$generator" ]]; then generator_args=(-G "$generator"); fi
  if [[ -n "$make_program" ]]; then
    make_program_args=("-DCMAKE_MAKE_PROGRAM=$make_program")
  fi
  layout_args=("-DEXPECTED_INSTALL_LIBDIR=$install_libdir"
    "-DEXPECTED_INSTALL_DATADIR=$install_datadir")
  mkdir -p "$scratch/home" "$scratch/tmp"
  [[ ! -e "$original_prefix" ]] || { echo 'original prefix remained'; exit 21; }
  qualification_name=genewhip-0.6.0-sdk-diagnostic-darwin-arm64.tar.gz.qualification.json
  [[ -r "$moved_prefix/$install_libdir/libgenewhip_core.a" &&
     -r "$moved_prefix/$install_datadir/libfuturo/genewhip/$qualification_name" ]] || {
    echo 'moved Genewhip package is incomplete' >&2; exit 22;
  }
  [[ ! -r "$root_dir/CMakeLists.txt" && ! -r "$build_dir/CMakeCache.txt" ]] || {
    echo 'checkout/build denial lookup was readable' >&2; exit 23;
  }

  configure_args=(-S "$consumer_source" -B "$consumer_build"
    -DEXPECTED_INSTALL_PREFIX="$moved_prefix"
    -DEXPECTED_MUHTARI_ENABLED=ON -DEXPECTED_MUHTARI_API_REVISION=7
    -DEXPECTED_GABBABOY_ENABLED=ON -DEXPECTED_COGMASTER_ENABLED=ON
    -DEXPECTED_GENEWHIP_ENABLED=ON "${layout_args[@]}"
    -DLIBFUTURO_GENEWHIP_ONLY=ON -DCMAKE_BUILD_TYPE=Debug
    -DCMAKE_C_COMPILER="$compiler" -DCMAKE_OSX_ARCHITECTURES=arm64
    -DCMAKE_OSX_SYSROOT="$sdk" -DCMAKE_PREFIX_PATH= -DCMAKE_MODULE_PATH=
    -DCMAKE_FIND_PACKAGE_NO_PACKAGE_REGISTRY=ON
    -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF
    -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF
    -DCMAKE_FIND_USE_PACKAGE_ROOT_PATH=OFF
    -DCMAKE_EXPORT_NO_PACKAGE_REGISTRY=ON
    -DFETCHCONTENT_FULLY_DISCONNECTED=ON)
  configure_args+=("${generator_args[@]}" "${make_program_args[@]}")
  started=$(date +%s)
  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC "$cmake_bin" "${configure_args[@]}" \
      > "$scratch/consumer-configure.log" 2>&1; then :
  else cat "$scratch/consumer-configure.log" >&2; exit 24; fi
  configure_elapsed=$(( $(date +%s) - started ))
  started=$(date +%s)
  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC "$cmake_bin" --build "$consumer_build" \
      --target genewhip_installed_consumer genewhip_sram_installed_consumer \
      --parallel 2 \
      > "$scratch/consumer-build.log" 2>&1; then :
  else cat "$scratch/consumer-build.log" >&2; exit 25; fi
  build_elapsed=$(( $(date +%s) - started ))
  link_file="$consumer_build/CMakeFiles/genewhip_installed_consumer.dir/link.txt"
  sram_link_file="$consumer_build/CMakeFiles/genewhip_sram_installed_consumer.dir/link.txt"
  if [[ ! -r "$link_file" ]] ||
     ! grep -Fq "$moved_prefix/$install_libdir/libgenewhip_core.a" "$link_file" ||
     ! grep -Fq "$moved_prefix/$install_libdir/liblibfuturo.a" "$link_file" ||
     grep -Fq "$root_dir" "$link_file" || grep -Fq "$build_dir" "$link_file" ||
     grep -Eq '/_deps/|/opt/homebrew/|/usr/local/lib/lib(genewhip|cogmaster|muhtari)' "$link_file"; then
    echo 'Genewhip consumer link escaped the moved SDK' >&2; cat "$link_file" >&2; exit 26
  fi
  if [[ ! -r "$sram_link_file" ]] ||
     ! grep -Fq "$moved_prefix/$install_libdir/libgenewhip_core.a" "$sram_link_file" ||
     ! grep -Fq "$moved_prefix/$install_libdir/liblibfuturo.a" "$sram_link_file" ||
     grep -Fq "$root_dir" "$sram_link_file" ||
     grep -Fq "$build_dir" "$sram_link_file" ||
     grep -Eq '/_deps/|/opt/homebrew/|/usr/local/lib/lib(genewhip|cogmaster|muhtari)' "$sram_link_file"; then
    echo 'Genewhip SRAM consumer link escaped the moved SDK' >&2
    cat "$sram_link_file" >&2
    exit 26
  fi
  if ! grep -Fq "genewhip-library=$install_libdir/libgenewhip_core.a" \
      "$consumer_build/package-resolution.txt"; then
    echo 'package config did not resolve Genewhip inside the moved SDK' >&2; exit 26
  fi
  registered=$(env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
    LANG=C LC_ALL=C TZ=UTC "$ctest_bin" --test-dir "$consumer_build" \
    --no-tests=error -N -R '^genewhip_(installed|sram_installed_(contract|source))$' 2>&1)
  if [[ $(printf '%s\n' "$registered" | grep -Ec 'Test #[0-9]+: genewhip_(installed|sram_installed_(contract|source))$') -ne 3 ]]; then
    printf '%s\n' "$registered" >&2; echo 'installed test registration missing' >&2; exit 27
  fi
  started=$(date +%s)
  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC "$ctest_bin" --test-dir "$consumer_build" \
      --no-tests=error --verbose \
      -R '^genewhip_(installed|sram_installed_(contract|source))$' \
      > "$scratch/consumer-ctest.log" 2>&1; then :
  else cat "$scratch/consumer-ctest.log" >&2; exit 27; fi
  ctest_elapsed=$(( $(date +%s) - started ))
  passed_rows=$(grep -Ec \
    '^[[:space:]]*[0-9]+/3[[:space:]]+Test[[:space:]]+#[[:space:]]*[0-9]+:[[:space:]]+genewhip_(installed|sram_installed_(contract|source))[[:space:]]+\.+[[:space:]]+Passed([[:space:]]|$)' \
    "$scratch/consumer-ctest.log" || true)
  if [[ "$passed_rows" != 3 ]] ||
     ! grep -Eq '100% tests passed(, 0 tests failed)? out of 3' \
       "$scratch/consumer-ctest.log" ||
     ! grep -Fq '1..228' "$scratch/consumer-ctest.log" ||
     ! grep -Fq '# genewhip_source_h32: fields=2 native_width=256 public=320x224 active=pinned sidebands=black mutations=detected result=pass' \
       "$scratch/consumer-ctest.log" ||
     ! grep -Fq '1..34' "$scratch/consumer-ctest.log" ||
     ! grep -Fq '# genewhip_sram_contract: config=explicit extent=8192 slot=genewhip-sram8k-v1 import=pre-advance generation=0,1,stable refusals=preserved result=pass' \
       "$scratch/consumer-ctest.log" ||
     ! grep -Fq 'genewhip_sram_source: fixture=sha256:4087e3a1063bc4d89d8460813cb76f7de7471e6afda5d0b8d71a87507134d243 bytes=8192 children=A,B,C,no-import,wrong-rom,linear-record unique-pids=pass records=exact-full-length-and-digests continuation=0001,0002,0003 wrong-rom=pre-import-refusal linear-record=unsupported result=pass' \
       "$scratch/consumer-ctest.log"; then
    cat "$scratch/consumer-ctest.log" >&2
    echo 'installed Genewhip CTest result or assertion marker was incomplete' >&2
    exit 28
  fi

  conflict_build="$scratch/foreign-target-build"
  if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
      LANG=C LC_ALL=C TZ=UTC "$cmake_bin" -S "$consumer_source" \
      -B "$conflict_build" -DEXPECTED_INSTALL_PREFIX="$moved_prefix" \
      -DEXPECTED_GENEWHIP_ENABLED=ON -DLIBFUTURO_PRELOADED_CORE_CONFLICT=genewhip \
      "${layout_args[@]}" -DCMAKE_BUILD_TYPE=Debug "-DCMAKE_C_COMPILER=$compiler" \
      -DCMAKE_OSX_ARCHITECTURES=arm64 "-DCMAKE_OSX_SYSROOT=$sdk" \
      -DCMAKE_PREFIX_PATH= -DCMAKE_FIND_PACKAGE_NO_PACKAGE_REGISTRY=ON \
      -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
      -DCMAKE_FIND_USE_PACKAGE_ROOT_PATH=OFF -DCMAKE_EXPORT_NO_PACKAGE_REGISTRY=ON \
      -DFETCHCONTENT_FULLY_DISCONNECTED=ON "${generator_args[@]}" \
      "${make_program_args[@]}" > "$scratch/foreign-target.log" 2>&1; then :
  else cat "$scratch/foreign-target.log" >&2; exit 29; fi
  grep -Fq 'core_identity_conflict: core=genewhip rejected=pass' "$scratch/foreign-target.log" || {
    cat "$scratch/foreign-target.log" >&2; echo 'foreign target control did not reject Genewhip' >&2; exit 29;
  }

  mutation_number=0
  for relative_path in "$install_libdir/libgenewhip_core.a" \
      "$install_datadir/libfuturo/genewhip/$qualification_name" \
      "$install_datadir/licenses/genewhip/LICENSE"; do
    mutation_prefix="$scratch/mutation-$mutation_number-prefix"
    mutation_build="$scratch/mutation-$mutation_number-build"
    mkdir -p "$mutation_prefix"
    cp -R "$moved_prefix/." "$mutation_prefix/"
    case "$mutation_number" in
      0) printf x >> "$mutation_prefix/$relative_path"; expected="pinned file digest differs: $relative_path" ;;
      *) rm -f "$mutation_prefix/$relative_path"; expected="required pinned file is missing: $relative_path" ;;
    esac
    if env -i PATH="$clean_path" HOME="$scratch/home" TMPDIR="$scratch/tmp" \
        LANG=C LC_ALL=C TZ=UTC "$cmake_bin" -S "$consumer_source" \
        -B "$mutation_build" -DEXPECTED_INSTALL_PREFIX="$mutation_prefix" \
        -DEXPECTED_GENEWHIP_ENABLED=ON "${layout_args[@]}" \
        "-DLIBFUTURO_EXPECTED_PACKAGE_REJECTION=$expected" \
        -DLIBFUTURO_PACKAGE_MUTATION_MARKER=genewhip_package_mutation \
        -DCMAKE_BUILD_TYPE=Debug "-DCMAKE_C_COMPILER=$compiler" \
        -DCMAKE_OSX_ARCHITECTURES=arm64 "-DCMAKE_OSX_SYSROOT=$sdk" \
        -DCMAKE_PREFIX_PATH= -DCMAKE_FIND_PACKAGE_NO_PACKAGE_REGISTRY=ON \
        -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
        -DCMAKE_FIND_USE_PACKAGE_ROOT_PATH=OFF -DCMAKE_EXPORT_NO_PACKAGE_REGISTRY=ON \
        -DFETCHCONTENT_FULLY_DISCONNECTED=ON "${generator_args[@]}" \
        "${make_program_args[@]}" > "$scratch/mutation-$mutation_number.log" 2>&1; then :
    else cat "$scratch/mutation-$mutation_number.log" >&2; exit 30; fi
    grep -Fq "genewhip_package_mutation: rejected='$expected' result=pass" \
      "$scratch/mutation-$mutation_number.log" || {
      cat "$scratch/mutation-$mutation_number.log" >&2; echo 'package mutation not observed' >&2; exit 30;
    }
    mutation_number=$((mutation_number + 1))
  done
  printf 'relocated_consumer=passed configure_seconds=%s build_seconds=%s ctest_seconds=%s mutations=3 foreign_target=passed denial=observed\n' \
    "$configure_elapsed" "$build_elapsed" "$ctest_elapsed" > "$report_tmp"
  exit 0
fi

echo 'genewhip relocation: internal consumer stage was not selected' >&2
exit 3
