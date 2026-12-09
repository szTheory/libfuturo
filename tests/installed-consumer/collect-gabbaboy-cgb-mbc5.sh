#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root_dir=$(CDPATH= cd -- "$script_dir/../.." && pwd)

ctest_case_passed() {
  test_name=$1
  log_file=$2
  grep -Eq "^[[:space:]]*[0-9]+/8 Test #[0-9]+: ${test_name}[. ]+Passed([[:space:]]|$)" \
    "$log_file"
}

if [ "${1:-}" = '--check-ctest-pass-parser' ]; then
  parser_fixture=$(mktemp "${TMPDIR:-/tmp}/gabbaboy-ctest-parser.XXXXXXXX")
  trap 'rm -f -- "$parser_fixture"' EXIT HUP INT TERM
  printf '%s\n' \
    '1/8 Test #19: gabbaboy_installed_cgb_mbc5_preflight ................   Passed    0.00 sec' \
    > "$parser_fixture"
  if ! ctest_case_passed gabbaboy_installed_cgb_mbc5_preflight "$parser_fixture"; then
    echo 'installed CTest pass parser rejected dotted Passed output' >&2
    exit 1
  fi
  printf '%s\n' \
    '1/8 Test #19: gabbaboy_installed_cgb_mbc5_preflight ................***Failed  0.00 sec' \
    > "$parser_fixture"
  if ctest_case_passed gabbaboy_installed_cgb_mbc5_preflight "$parser_fixture"; then
    echo 'installed CTest pass parser accepted Failed output' >&2
    exit 1
  fi
  echo 'installed CTest pass parser: pass'
  exit 0
fi

if [ "$#" -lt 3 ] || [ "$#" -gt 4 ]; then
  echo 'usage: collect-gabbaboy-cgb-mbc5.sh ROOT BUILD_DIR SCRATCH [STAGE_ELAPSED_SECONDS]' >&2
  exit 2
fi
root_dir=$1
build_dir=$2
scratch=$3
stage_elapsed=${4:-}
canonical_root_dir=$(CDPATH= cd -- "$script_dir/../.." && pwd -P)
root_dir=$(CDPATH= cd -- "$root_dir" && pwd -P)
if [ "$root_dir" != "$canonical_root_dir" ]; then
  echo 'gabbaboy CGB MBC5 collector: ROOT does not match the script checkout' >&2
  exit 2
fi
build_dir=$(CDPATH= cd -- "$build_dir" && pwd -P)
scratch=$(CDPATH= cd -- "$scratch" && pwd -P)
run_id=$(basename "$scratch")
case "$scratch" in
  /private/tmp/libfuturo-gabbaboy-relocate.*) ;;
  *) echo "gabbaboy CGB MBC5 collector: unexpected scratch path $scratch" >&2; exit 2 ;;
esac
case "$stage_elapsed" in
  ''|*[!0-9]*) stage_elapsed= ;;
esac

report_tmp="$scratch/relocation-report.txt"
normalized_log="$scratch/normalized-ctest.log"
consumer_build="$scratch/consumer-build"
consumer_source="$scratch/consumer-source"
moved_prefix="$scratch/moved prefix"
evidence_root="$build_dir/relocation-reports/$run_id"

fail() {
  echo "gabbaboy CGB MBC5 collector: $*" >&2
  exit 5
}
report_field() {
  sed -n "s/^$1=//p" "$report_tmp"
}
for required in \
    "$report_tmp" "$normalized_log" \
    "$consumer_build.ctest.log" "$consumer_build.ctest.junit.xml" \
    "$consumer_build.ctest.inventory.json" \
    "$consumer_build.ctest-process-facts.txt" \
    "$consumer_build.object-preflight.log" \
    "$consumer_build/package-resolution.txt" \
    "$consumer_build/gabbaboy_installed_consumer" \
    "$moved_prefix/lib/liblibfuturo.a" "$moved_prefix/lib/libgabbaboy_core.a" \
    "$scratch/cgb-mbc5-battery.gb" \
    "$consumer_source/gabbaboy_cgb_mbc5_fixture.h" \
    "$consumer_source/gabbaboy_cgb_mbc5_oracle.h" \
    "$scratch/staged-consumer-preflight.log"; do
  [ -f "$required" ] || fail "required retained evidence is missing: $required"
done

expected_run_id=$(report_field run_id)
source_commit=$(report_field source_commit)
source_worktree=$(report_field source_worktree_fingerprint)
[ "$expected_run_id" = "$run_id" ] || fail 'scratch and report run identities differ'
[ -n "$source_commit" ] && [ -n "$source_worktree" ] || fail 'source identity is missing'
printf '%s\n' "$source_commit" | grep -Eq '^[0-9a-f]{40}$' || fail 'source commit is malformed'
printf '%s\n' "$source_worktree" | grep -Eq '^sha256:[0-9a-f]{64}$' || fail 'source fingerprint is malformed'
[ "$(report_field core_origin)" = 'https://github.com/szTheory/gabbaboy.git' ] || fail 'core origin differs'
[ "$(report_field core_version)" = '0.3.0' ] || fail 'core version differs'
[ "$(report_field core_revision)" = 'a3f3390451f9a893aa47475f15a722ada86daaa6' ] || fail 'core revision differs'
grep -Fqx 'isolation_stage=gabbaboy-downstream checked_paths=checkout,build,staging outside_read=passed,passed,passed child_read=denied,denied,denied availability=unavailable,unavailable,unavailable result=passed' "$report_tmp" ||
  fail 'checkout/build denial evidence is missing'

cgb_mbc5_tests='gabbaboy_installed_cgb_mbc5_preflight gabbaboy_installed_cgb_mbc5_media gabbaboy_installed_cgb_mbc5_admission gabbaboy_installed_cgb_mbc5_refusals gabbaboy_installed_cgb_mbc5_save_restart gabbaboy_installed_cgb_mbc5_save_envelope_refusals gabbaboy_installed_cgb_mbc5_save_recovery gabbaboy_installed_cgb_mbc5_save_oracle_controls'
for test_name in $cgb_mbc5_tests; do
  if ! ctest_case_passed "$test_name" "$normalized_log"; then
    fail "installed CGB MBC5 case did not pass: $test_name"
  fi
  if [ "$(grep -Ec "^[[:space:]]*[0-9]+/8 Test #[0-9]+: ${test_name}[. ]+Passed([[:space:]]|$)" "$normalized_log")" -ne 1 ]; then
    fail "installed CGB MBC5 pass row is missing or duplicated: $test_name"
  fi
  if [ "$(grep -Ec "\"name\"[[:space:]]*:[[:space:]]*\"${test_name}\"" "$consumer_build.ctest.inventory.json")" -ne 1 ]; then
    fail "installed CTest inventory row is missing or duplicated: $test_name"
  fi
  if [ "$(grep -Ec "<testcase name=\"${test_name}\"" "$consumer_build.ctest.junit.xml")" -ne 1 ]; then
    fail "installed JUnit case is missing or duplicated: $test_name"
  fi
done
grep -Eq '100% tests passed(, 0 tests failed)? out of 8' "$normalized_log" || fail 'CTest summary is not 8/8'
grep -Eq 'tests="8"' "$consumer_build.ctest.junit.xml" || fail 'JUnit inventory is not eight tests'
grep -Eq 'failures="0"' "$consumer_build.ctest.junit.xml" || fail 'JUnit records test failures'
grep -Eq 'skipped="0"' "$consumer_build.ctest.junit.xml" || fail 'JUnit records skipped tests'
if grep -Eq '<(skipped|failure|error)([[:space:]>]|/)' "$consumer_build.ctest.junit.xml"; then
  fail 'JUnit contains skipped, failed, or errored cases'
fi

for marker in \
    'gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass' \
    'gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass' \
    'gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass' \
    'gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass' \
    'gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass' \
    'gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass'; do
  grep -Fq "$marker" "$normalized_log" || fail "installed test marker is missing: $marker"
done
grep -Eq 'gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass' "$normalized_log" ||
  fail 'fresh-process restart marker is missing'
grep -Eq 'gabbaboy_source_cgb_mbc5_save_recovery: writer-pid=[0-9]+ first-restorer-pid=[0-9]+ failed-writer-pid=[0-9]+ recovery-pid=[0-9]+ processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass' "$normalized_log" ||
  fail 'fresh-process recovery marker is missing'

grep -Fqx 'format=libfuturo-gabbaboy-ctest-process-v1' "$consumer_build.ctest-process-facts.txt" || fail 'CTest process facts have an unknown format'
grep -Fqx 'exit_status=0' "$consumer_build.ctest-process-facts.txt" || fail 'CTest process did not exit successfully'
grep -Fqx 'signal=none' "$consumer_build.ctest-process-facts.txt" || fail 'CTest process was signaled'
grep -Fqx 'timed_out=no' "$consumer_build.ctest-process-facts.txt" || fail 'CTest process timed out'
installed_consumer_sha=$(shasum -a 256 "$consumer_build/gabbaboy_installed_consumer" | awk '{print $1}')
process_before_sha=$(sed -n 's/^gabbaboy_installed_consumer_before_sha256=sha256://p' "$consumer_build.ctest-process-facts.txt")
process_after_sha=$(sed -n 's/^gabbaboy_installed_consumer_after_sha256=sha256://p' "$consumer_build.ctest-process-facts.txt")
[ "$process_before_sha" = "$installed_consumer_sha" ] &&
  [ "$process_after_sha" = "$installed_consumer_sha" ] ||
  fail 'retained executable differs from the executed installed consumer'

current_fixture_sha=$(shasum -a 256 "$scratch/cgb-mbc5-battery.gb" | awk '{print $1}')
[ "$current_fixture_sha" = '0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808' ] || fail 'generated CGB fixture digest differs'
cmp -s "$script_dir/gabbaboy_cgb_mbc5_fixture.h" "$consumer_source/gabbaboy_cgb_mbc5_fixture.h" || fail 'staged CGB fixture builder differs from its source'
cmp -s "$script_dir/gabbaboy_cgb_mbc5_oracle.h" "$consumer_source/gabbaboy_cgb_mbc5_oracle.h" || fail 'staged CGB oracle differs from its source'

mkdir -p "$evidence_root"
for pair in \
    "$normalized_log|cgb-mbc5-installed.log" \
    "$consumer_build.ctest.junit.xml|cgb-mbc5-installed.junit.xml" \
    "$consumer_build.ctest.inventory.json|cgb-mbc5-installed.inventory.json" \
    "$consumer_build.ctest-process-facts.txt|cgb-mbc5-installed.process-facts.txt" \
    "$consumer_build.object-preflight.log|cgb-mbc5-installed-object-preflight.log" \
    "$consumer_build/package-resolution.txt|cgb-mbc5-package-resolution.txt" \
    "$consumer_build/gabbaboy_installed_consumer|gabbaboy_installed_consumer" \
    "$moved_prefix/lib/liblibfuturo.a|liblibfuturo.a" \
    "$moved_prefix/lib/libgabbaboy_core.a|libgabbaboy_core.a" \
    "$scratch/cgb-mbc5-battery.gb|cgb-mbc5-battery.gb" \
    "$consumer_source/gabbaboy_cgb_mbc5_fixture.h|gabbaboy_cgb_mbc5_fixture.h" \
    "$consumer_source/gabbaboy_cgb_mbc5_oracle.h|gabbaboy_cgb_mbc5_oracle.h"; do
  source_file=${pair%%|*}
  destination_file=${pair#*|}
  cp "$source_file" "$evidence_root/$destination_file"
done

libfuturo_archive_sha=$(shasum -a 256 "$evidence_root/liblibfuturo.a" | awk '{print $1}')
core_archive_sha=$(shasum -a 256 "$evidence_root/libgabbaboy_core.a" | awk '{print $1}')
fixture_sha=$(shasum -a 256 "$evidence_root/cgb-mbc5-battery.gb" | awk '{print $1}')
junit_sha=$(shasum -a 256 "$evidence_root/cgb-mbc5-installed.junit.xml" | awk '{print $1}')
inventory_sha=$(shasum -a 256 "$evidence_root/cgb-mbc5-installed.inventory.json" | awk '{print $1}')
process_sha=$(shasum -a 256 "$evidence_root/cgb-mbc5-installed.process-facts.txt" | awk '{print $1}')
resolution_sha=$(shasum -a 256 "$evidence_root/cgb-mbc5-package-resolution.txt" | awk '{print $1}')
builder_sha=$(shasum -a 256 "$evidence_root/gabbaboy_cgb_mbc5_fixture.h" | awk '{print $1}')
oracle_sha=$(shasum -a 256 "$evidence_root/gabbaboy_cgb_mbc5_oracle.h" | awk '{print $1}')
fixture_check_sha=$(shasum -a 256 "$script_dir/gabbaboy_cgb_mbc5_fixture_check.c" | awk '{print $1}')
[ "$(report_field libfuturo_archive_sha256)" = "sha256:$libfuturo_archive_sha" ] || fail 'retained LibFuturo archive identity differs from package report'
[ "$(report_field gabbaboy_archive_sha256)" = "sha256:$core_archive_sha" ] || fail 'retained GabbaBoy archive identity differs from package report'
[ "$(report_field cgb_mbc5_fixture_builder_sha256)" = "sha256:$builder_sha" ] || fail 'fixture builder identity differs from package report'
[ "$(report_field cgb_mbc5_oracle_sha256)" = "sha256:$oracle_sha" ] || fail 'oracle identity differs from package report'
[ "$(report_field cgb_mbc5_fixture_check_sha256)" = "sha256:$fixture_check_sha" ] || fail 'fixture checker identity differs from package report'

focused_report="$evidence_root/installed-cgb-mbc5-preflight.report"
{
  printf 'format=libfuturo-gabbaboy-installed-cgb-mbc5-focused-v1\n'
  printf 'route=installed-cgb-mbc5-preflight\nroute_status=passed\nrun_id=%s\n' "$run_id"
  printf 'source_commit=%s\nsource_worktree_fingerprint=%s\ntarget=%s/%s\n' \
    "$source_commit" "$source_worktree" "$(uname -s)" "$(uname -m)"
  printf 'core_origin=%s\ncore_version=%s\ncore_revision=%s\n' \
    "$(report_field core_origin)" "$(report_field core_version)" "$(report_field core_revision)"
  printf 'api_revision=1\nbehavior_revision=3\nprofile=gabbaboy-cgb-v1\nconfiguration=gabbaboy-cgb-default\n'
  printf 'fixture_bytes=32768\nfixture_sha256=sha256:%s\nmedia_identity=gabbaboy-cgb-mbc5-battery-v1\nmedia_extent=8192\n' "$fixture_sha"
  printf 'fixture_builder_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h\nfixture_builder_sha256=sha256:%s\n' "$builder_sha"
  printf 'fixture_oracle_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h\nfixture_oracle_sha256=sha256:%s\n' "$oracle_sha"
  printf 'fixture_check_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c\nfixture_check_sha256=sha256:%s\n' "$fixture_check_sha"
  printf 'libfuturo_archive_ref=liblibfuturo.a\nlibfuturo_archive_sha256=sha256:%s\ngabbaboy_archive_ref=libgabbaboy_core.a\ngabbaboy_archive_sha256=sha256:%s\n' "$libfuturo_archive_sha" "$core_archive_sha"
  printf 'consumer_executable_ref=gabbaboy_installed_consumer\nconsumer_executable_sha256=sha256:%s\n' "$installed_consumer_sha"
  printf 'ctest_log_ref=cgb-mbc5-installed.log\nctest_junit_ref=cgb-mbc5-installed.junit.xml\nctest_inventory_ref=cgb-mbc5-installed.inventory.json\nctest_process_ref=cgb-mbc5-installed.process-facts.txt\npackage_resolution_ref=cgb-mbc5-package-resolution.txt\n'
  printf 'ctest_junit_sha256=sha256:%s\nctest_inventory_sha256=sha256:%s\nctest_process_sha256=sha256:%s\npackage_resolution_sha256=sha256:%s\n' "$junit_sha" "$inventory_sha" "$process_sha" "$resolution_sha"
  printf 'test_count=8\ninstalled_tests=8\n'
  for test_name in $cgb_mbc5_tests; do printf 'installed_test_result=%s|passed\n' "$test_name"; done
  grep '^isolation_stage=gabbaboy-downstream ' "$report_tmp"
  printf 'staged_consumer_compile=passed\ninstalled_consumer_object_preflight=passed\n'
  printf 'installed_consumer_before_sha256=sha256:%s\ninstalled_consumer_after_sha256=sha256:%s\n' "$process_before_sha" "$process_after_sha"
  printf 'fixture_digest=sha256:%s\n' "$fixture_sha"
  printf 'consumer_stage_exit=0\nconsumer_stage_signal=none\nconsumer_stage_timed_out=no\n'
  if [ -n "$stage_elapsed" ]; then printf 'consumer_stage_elapsed_seconds=%s\n' "$stage_elapsed"; fi
  printf 'ctest_exit=0\nctest_signal=none\nctest_timed_out=no\n'
} > "$focused_report"
report_sha=$(shasum -a 256 "$focused_report" | awk '{print $1}')
printf 'gabbaboy_installed_cgb_mbc5_preflight: tests=8 checkout=denied build=denied report=%s report_sha256=sha256:%s result=pass\n' \
  "$focused_report" "$report_sha"
