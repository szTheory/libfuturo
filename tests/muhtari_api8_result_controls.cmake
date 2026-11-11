cmake_minimum_required(VERSION 3.25)

if(NOT DEFINED PROJECT_ROOT OR NOT EXISTS "${PROJECT_ROOT}/cmake/ValidateMuhtariApi8Results.cmake")
  message(FATAL_ERROR "PROJECT_ROOT must identify the checkout's API 8 validator")
endif()
include("${PROJECT_ROOT}/cmake/ValidateMuhtariApi8Results.cmake")

set(_smoke_pal_digest "5555555555555555555555555555555555555555555555555555555555555555")

function(api8_smoke_artifact_path root route artifact_name output_path)
  if(artifact_name STREQUAL "libfuturo")
    set(_archive_name liblibfuturo.a)
  elseif(artifact_name STREQUAL "nesturbator")
    set(_archive_name libnesturbator.a)
  elseif(artifact_name STREQUAL "muhtari")
    set(_archive_name libmuhtari.a)
  endif()
  if(_archive_name)
    if(route STREQUAL "source")
      set(_path "${root}/artifacts/source-build/${_archive_name}")
    else()
      set(_path "${root}/artifacts/moved-prefix/lib/${_archive_name}")
    endif()
  elseif(artifact_name STREQUAL "pal_consumer")
    if(route STREQUAL "source")
      set(_path "${root}/artifacts/source-build/muhtari_api8_pal_consumer")
    else()
      set(_path "${root}/artifacts/installed-consumer/muhtari_api8_pal_consumer")
    endif()
  elseif(artifact_name STREQUAL "pal_consumer_source")
    if(route STREQUAL "source")
      set(_path "${root}/artifacts/source-test-sources/muhtari_pal.c")
    else()
      set(_path "${root}/artifacts/installed-test-sources/muhtari_pal.c")
    endif()
  elseif(artifact_name STREQUAL "pal_oracle")
    if(route STREQUAL "source")
      set(_path "${root}/artifacts/source-test-sources/muhtari_pal_oracle.h")
    else()
      set(_path "${root}/artifacts/installed-test-sources/muhtari_pal_oracle.h")
    endif()
  else()
    set(_path "${root}/${route}/artifacts/${artifact_name}.dat")
  endif()
  set("${output_path}" "${_path}" PARENT_SCOPE)
endfunction()

string(RANDOM LENGTH 12 ALPHABET 0123456789abcdef _nonce)
set(_scratch_root "${CMAKE_CURRENT_BINARY_DIR}/muhtari-api8-result-controls-${_nonce}")
set(_root "${_scratch_root}/linux")
file(MAKE_DIRECTORY "${_root}/baseline")
set(_source_report "${_root}/source-route.report")
set(_installed_report "${_root}/installed-route.report")
api8_create_smoke_fixture("${_root}" source "${_source_report}" Linux x86_64)
api8_create_smoke_fixture("${_root}" installed "${_installed_report}" Linux x86_64)
file(COPY_FILE "${_source_report}" "${_root}/baseline/source-route.report")
file(COPY_FILE "${_installed_report}" "${_root}/baseline/installed-route.report")
file(COPY_FILE "${_root}/source-route-report-identity.txt"
  "${_root}/baseline/source-route-report-identity.txt")
file(COPY_FILE "${_root}/installed-route-report-identity.txt"
  "${_root}/baseline/installed-route-report-identity.txt")
execute_process(COMMAND "${CMAKE_COMMAND}" -E copy_directory
  "${_root}/source/artifacts" "${_root}/baseline/source-artifacts"
  COMMAND_ERROR_IS_FATAL ANY)
execute_process(COMMAND "${CMAKE_COMMAND}" -E copy_directory
  "${_root}/installed/artifacts" "${_root}/baseline/installed-artifacts"
  COMMAND_ERROR_IS_FATAL ANY)
execute_process(COMMAND "${CMAKE_COMMAND}" -E copy_directory
  "${_root}/artifacts" "${_root}/baseline/root-artifacts"
  COMMAND_ERROR_IS_FATAL ANY)

api8_validate_pair("${_root}" "${_source_report}" "${_installed_report}"
  api8-smoke _linux_baseline_valid _linux_baseline_reason)
if(NOT _linux_baseline_valid)
  message(FATAL_ERROR
    "control Linux positive pair was rejected: ${_linux_baseline_reason}")
endif()

set(_darwin_root "${_scratch_root}/darwin")
set(_darwin_source_report "${_darwin_root}/source-route.report")
set(_darwin_installed_report "${_darwin_root}/installed-route.report")
api8_create_smoke_fixture("${_darwin_root}" source "${_darwin_source_report}" Darwin arm64)
api8_create_smoke_fixture("${_darwin_root}" installed "${_darwin_installed_report}" Darwin arm64)
api8_validate_pair("${_darwin_root}" "${_darwin_source_report}"
  "${_darwin_installed_report}" api8-smoke _darwin_baseline_valid
  _darwin_baseline_reason)
if(NOT _darwin_baseline_valid)
  message(FATAL_ERROR
    "control Darwin positive pair was rejected: ${_darwin_baseline_reason}")
endif()

function(restore_pair)
  foreach(_name IN ITEMS source installed)
    file(COPY_FILE "${_root}/baseline/${_name}-route.report"
      "${_root}/${_name}-route.report")
    file(COPY_FILE "${_root}/baseline/${_name}-route-report-identity.txt"
      "${_root}/${_name}-route-report-identity.txt")
    execute_process(COMMAND "${CMAKE_COMMAND}" -E copy_directory
      "${_root}/baseline/${_name}-artifacts" "${_root}/${_name}/artifacts"
      COMMAND_ERROR_IS_FATAL ANY)
  endforeach()
  execute_process(COMMAND "${CMAKE_COMMAND}" -E copy_directory
    "${_root}/baseline/root-artifacts" "${_root}/artifacts"
    COMMAND_ERROR_IS_FATAL ANY)
endfunction()

function(assert_baseline name)
  api8_validate_pair("${_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _valid _reason)
  if(NOT _valid)
    message(FATAL_ERROR "control ${name} has no passing positive baseline: ${_reason}")
  endif()
endfunction()

function(refresh_report_identity route)
  file(SHA256 "${_root}/${route}-route.report" _hash)
  file(WRITE "${_root}/${route}-route-report-identity.txt"
    "report_sha256=sha256:${_hash}\n")
endfunction()

function(expect_rejected name)
  api8_validate_pair("${_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _valid _reason)
  if(_valid)
    message(FATAL_ERROR "control ${name} reached production validator but was accepted")
  endif()
  message(STATUS "api8 evidence mutation rejected: ${name} (${_reason})")
endfunction()

function(assert_target_field_mutation name platform architecture route old new expected_reason)
  set(_case_root "${_scratch_root}/mutation-${name}")
  set(_source_report "${_case_root}/source-route.report")
  set(_installed_report "${_case_root}/installed-route.report")
  api8_create_smoke_fixture("${_case_root}" source "${_source_report}" "${platform}" "${architecture}")
  api8_create_smoke_fixture("${_case_root}" installed "${_installed_report}" "${platform}" "${architecture}")
  api8_validate_pair("${_case_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _baseline_valid _baseline_reason)
  if(NOT _baseline_valid)
    message(FATAL_ERROR "target control ${name} lacks a passing positive baseline: ${_baseline_reason}")
  endif()
  set(_report_path "${_case_root}/${route}-route.report")
  file(READ "${_report_path}" _report)
  string(REPLACE "${old}" "${new}" _changed "${_report}")
  if(_changed STREQUAL _report)
    message(FATAL_ERROR "target control ${name} could not find its one-field mutation target")
  endif()
  file(WRITE "${_report_path}" "${_changed}")
  file(SHA256 "${_report_path}" _report_hash)
  file(WRITE "${_case_root}/${route}-route-report-identity.txt"
    "report_sha256=sha256:${_report_hash}\n")
  if(expected_reason MATCHES "^source-installed-identity-mismatch-")
    set(_qualified_expected_reason "${expected_reason}")
  else()
    set(_qualified_expected_reason "${route}-${expected_reason}")
  endif()
  api8_validate_pair("${_case_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _valid _reason)
  if(_valid OR NOT _reason STREQUAL _qualified_expected_reason)
    message(FATAL_ERROR
      "target control ${name} expected rejection '${_qualified_expected_reason}', got valid=${_valid} reason='${_reason}'")
  endif()
  message(STATUS "api8 target mutation rejected for intended reason: ${name} (${_reason})")
  file(REMOVE_RECURSE "${_case_root}")
endfunction()

function(assert_target_artifact_mutation name platform architecture route artifact_name old new hash_key expected_reason)
  set(_case_root "${_scratch_root}/mutation-${name}")
  set(_source_report "${_case_root}/source-route.report")
  set(_installed_report "${_case_root}/installed-route.report")
  api8_create_smoke_fixture("${_case_root}" source "${_source_report}" "${platform}" "${architecture}")
  api8_create_smoke_fixture("${_case_root}" installed "${_installed_report}" "${platform}" "${architecture}")
  api8_validate_pair("${_case_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _baseline_valid _baseline_reason)
  if(NOT _baseline_valid)
    message(FATAL_ERROR "target control ${name} lacks a passing positive baseline: ${_baseline_reason}")
  endif()
  api8_smoke_artifact_path("${_case_root}" "${route}" "${artifact_name}" _artifact)
  file(READ "${_artifact}" _artifact_contents)
  string(REPLACE "${old}" "${new}" _changed "${_artifact_contents}")
  if(_changed STREQUAL _artifact_contents)
    message(FATAL_ERROR "target control ${name} could not find its artifact mutation target")
  endif()
  file(WRITE "${_artifact}" "${_changed}")
  file(SHA256 "${_artifact}" _artifact_hash)
  set(_report_path "${_case_root}/${route}-route.report")
  file(READ "${_report_path}" _report)
  string(REGEX REPLACE "${hash_key}=sha256:[0-9a-f]+"
    "${hash_key}=sha256:${_artifact_hash}" _report "${_report}")
  file(WRITE "${_report_path}" "${_report}")
  file(SHA256 "${_report_path}" _report_hash)
  file(WRITE "${_case_root}/${route}-route-report-identity.txt"
    "report_sha256=sha256:${_report_hash}\n")
  set(_qualified_expected_reason "${route}-${expected_reason}")
  api8_validate_pair("${_case_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _valid _reason)
  if(_valid OR NOT _reason STREQUAL _qualified_expected_reason)
    message(FATAL_ERROR
      "target control ${name} expected rejection '${_qualified_expected_reason}', got valid=${_valid} reason='${_reason}'")
  endif()
  message(STATUS "api8 target artifact rejected for intended reason: ${name} (${_reason})")
  file(REMOVE_RECURSE "${_case_root}")
endfunction()

function(assert_mixed_target_pair name source_platform source_architecture installed_platform installed_architecture expected_reason)
  set(_case_root "${_scratch_root}/mutation-${name}")
  set(_source_report "${_case_root}/source-route.report")
  set(_installed_report "${_case_root}/installed-route.report")
  api8_create_smoke_fixture("${_case_root}" source "${_source_report}" "${source_platform}" "${source_architecture}")
  api8_create_smoke_fixture("${_case_root}" installed "${_installed_report}" "${source_platform}" "${source_architecture}")
  api8_validate_pair("${_case_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _baseline_valid _baseline_reason)
  if(NOT _baseline_valid)
    message(FATAL_ERROR "target control ${name} lacks a passing positive baseline: ${_baseline_reason}")
  endif()
  file(READ "${_installed_report}" _report)
  string(REGEX REPLACE "platform=[^\n]+" "platform=${installed_platform}" _report "${_report}")
  string(REGEX REPLACE "architecture=[^\n]+" "architecture=${installed_architecture}" _report "${_report}")
  file(WRITE "${_installed_report}" "${_report}")
  file(SHA256 "${_installed_report}" _report_hash)
  file(WRITE "${_case_root}/installed-route-report-identity.txt"
    "report_sha256=sha256:${_report_hash}\n")
  api8_validate_pair("${_case_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _valid _reason)
  if(_valid OR NOT _reason STREQUAL expected_reason)
    message(FATAL_ERROR
      "target control ${name} expected rejection '${expected_reason}', got valid=${_valid} reason='${_reason}'")
  endif()
  message(STATUS "api8 mixed target pair rejected for intended reason: ${name} (${_reason})")
  file(REMOVE_RECURSE "${_case_root}")
endfunction()

function(mutate_report name route old new)
  restore_pair()
  assert_baseline("${name}")
  set(_path "${_root}/${route}-route.report")
  file(READ "${_path}" _report)
  string(REPLACE "${old}" "${new}" _changed "${_report}")
  if(_changed STREQUAL _report)
    message(FATAL_ERROR "control ${name} could not find its one-field mutation target")
  endif()
  file(WRITE "${_path}" "${_changed}")
  refresh_report_identity("${route}")
  expect_rejected("${name}")
endfunction()

function(mutate_artifact name route artifact_name old new hash_key)
  restore_pair()
  assert_baseline("${name}")
  api8_smoke_artifact_path("${_root}" "${route}" "${artifact_name}" _artifact)
  file(READ "${_artifact}" _contents)
  string(REPLACE "${old}" "${new}" _changed "${_contents}")
  if(_changed STREQUAL _contents)
    message(FATAL_ERROR "control ${name} could not find its artifact mutation target")
  endif()
  file(WRITE "${_artifact}" "${_changed}")
  file(SHA256 "${_artifact}" _artifact_hash)
  set(_report_path "${_root}/${route}-route.report")
  file(READ "${_report_path}" _report)
  string(REGEX REPLACE "${hash_key}=sha256:[0-9a-f]+"
    "${hash_key}=sha256:${_artifact_hash}" _report "${_report}")
  if(ARGC GREATER 7)
    set(_normalized_hash_key "${ARGV7}")
    string(SHA256 _normalized_hash "${_changed}")
    string(REGEX REPLACE "${_normalized_hash_key}=sha256:[0-9a-f]+"
      "${_normalized_hash_key}=sha256:${_normalized_hash}" _report "${_report}")
  endif()
  file(WRITE "${_report_path}" "${_report}")
  refresh_report_identity("${route}")
  if(ARGC GREATER 6)
    set(_expected_reason "${ARGV6}")
    api8_validate_pair("${_root}" "${_source_report}" "${_installed_report}"
      api8-smoke _valid _reason)
    if(_valid OR NOT _reason STREQUAL _expected_reason)
      message(FATAL_ERROR
        "control ${name} expected rejection '${_expected_reason}', got valid=${_valid} reason='${_reason}'")
    endif()
    message(STATUS "api8 evidence mutation rejected for intended reason: ${name} (${_reason})")
  else()
    expect_rejected("${name}")
  endif()
endfunction()

function(mutate_pair_reports name old new expected_reason)
  restore_pair()
  assert_baseline("${name}")
  foreach(_route IN ITEMS source installed)
    set(_report_path "${_root}/${_route}-route.report")
    file(READ "${_report_path}" _report)
    string(REPLACE "${old}" "${new}" _changed "${_report}")
    if(_changed STREQUAL _report)
      message(FATAL_ERROR "control ${name} could not find its pair-report mutation target")
    endif()
    file(WRITE "${_report_path}" "${_changed}")
    refresh_report_identity("${_route}")
  endforeach()
  api8_validate_pair("${_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _valid _reason)
  if(_valid OR NOT _reason STREQUAL expected_reason)
    message(FATAL_ERROR
      "control ${name} expected rejection '${expected_reason}', got valid=${_valid} reason='${_reason}'")
  endif()
  message(STATUS "api8 pair mutation rejected for intended reason: ${name} (${_reason})")
endfunction()

function(mutate_pair_checkpoint_claims name)
  restore_pair()
  assert_baseline("${name}")
  foreach(_route IN ITEMS source installed)
    set(_report_path "${_root}/${_route}-route.report")
    file(READ "${_report_path}" _report)
    api8_unique_value("${_report}" checkpoint_bytes _old_bytes _bytes_unique)
    api8_unique_value("${_report}" checkpoint_sha256 _old_digest _digest_unique)
    if(NOT _bytes_unique OR NOT _digest_unique)
      message(FATAL_ERROR "control ${name} could not read the positive checkpoint identity")
    endif()
    math(EXPR _new_bytes "${_old_bytes} + 1")
    if(_route STREQUAL "source")
      set(_new_digest "5555555555555555555555555555555555555555555555555555555555555555")
    else()
      set(_new_digest "6666666666666666666666666666666666666666666666666666666666666666")
    endif()
    string(REPLACE "sha256:" "" _old_event_digest "${_old_digest}")
    string(REPLACE
      "checkpoint_bytes=${_old_bytes}\ncheckpoint_sha256=${_old_digest}"
      "checkpoint_bytes=${_new_bytes}\ncheckpoint_sha256=sha256:${_new_digest}"
      _report "${_report}")
    string(REPLACE "bytes=${_old_bytes} sha256=${_old_event_digest}"
      "bytes=${_new_bytes} sha256=${_new_digest}" _report "${_report}")
    file(WRITE "${_report_path}" "${_report}")
    refresh_report_identity("${_route}")
  endforeach()
  api8_validate_pair("${_root}" "${_source_report}" "${_installed_report}"
    api8-smoke _valid _reason)
  if(_valid OR NOT _reason STREQUAL "source-ctest-log-lifecycle-mismatch")
    message(FATAL_ERROR
      "control ${name} expected rejection 'source-ctest-log-lifecycle-mismatch', got valid=${_valid} reason='${_reason}'")
  endif()
  message(STATUS "api8 pair mutation rejected for intended reason: ${name} (${_reason})")
endfunction()

function(mutate_artifact_without_report name route artifact_name old new)
  restore_pair()
  assert_baseline("${name}")
  api8_smoke_artifact_path("${_root}" "${route}" "${artifact_name}" _artifact)
  file(READ "${_artifact}" _contents)
  string(REPLACE "${old}" "${new}" _changed "${_contents}")
  if(_changed STREQUAL _contents)
    message(FATAL_ERROR "control ${name} could not find its artifact mutation target")
  endif()
  file(WRITE "${_artifact}" "${_changed}")
  expect_rejected("${name}")
endfunction()

function(mutate_installed_archive_reference_to_source name)
  restore_pair()
  assert_baseline("${name}")
  set(_report_path "${_root}/installed-route.report")
  file(READ "${_report_path}" _report)
  string(REPLACE
    "muhtari_ref=artifacts/moved-prefix/lib/libmuhtari.a"
    "muhtari_ref=artifacts/source-build/libmuhtari.a"
    _changed "${_report}")
  if(_changed STREQUAL _report)
    message(FATAL_ERROR "control ${name} could not find the installed Muhtari archive reference")
  endif()
  file(WRITE "${_report_path}" "${_changed}")
  refresh_report_identity(installed)
  expect_rejected("${name}")
endfunction()

function(mutate_installed_archive_symlink_to_source name)
  restore_pair()
  assert_baseline("${name}")
  set(_source_archive "${_root}/artifacts/source-build/libmuhtari.a")
  set(_installed_archive "${_root}/artifacts/moved-prefix/lib/libmuhtari.a")
  file(REMOVE "${_installed_archive}")
  file(CREATE_LINK "${_source_archive}" "${_installed_archive}" SYMBOLIC RESULT _link_result)
  if(NOT _link_result STREQUAL "0")
    message(FATAL_ERROR "control ${name} could not create the installed archive symlink: ${_link_result}")
  endif()
  expect_rejected("${name}")
endfunction()

assert_baseline(initial-positive-pair)

mutate_artifact(rehashed-installed-muhtari-archive installed muhtari
  "controlled shared API 8 core archive muhtari"
  "substituted shared API 8 core archive muhtari"
  muhtari_sha256 source-installed-identity-mismatch-muhtari_normalized_sha256
  muhtari_normalized_sha256)
mutate_pair_reports(fixture-identity-claims-not-in-ctest-log
  "fixture_bytes=16512\nfixture_sha256=sha256:2222222222222222222222222222222222222222222222222222222222222222\n"
  "fixture_bytes=16513\nfixture_sha256=sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n"
  source-fixture-report-log-identity-mismatch)
assert_target_field_mutation(source-pal-fixture-digest-not-in-own-log Darwin arm64 source
  "pal_fixture_sha256=sha256:5555555555555555555555555555555555555555555555555555555555555555\n"
  "pal_fixture_sha256=sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n"
  fixture-report-log-identity-mismatch)
assert_target_field_mutation(installed-pal-fixture-digest-not-in-own-log Darwin arm64 installed
  "pal_fixture_sha256=sha256:5555555555555555555555555555555555555555555555555555555555555555\n"
  "pal_fixture_sha256=sha256:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb\n"
  fixture-report-log-identity-mismatch)
assert_target_field_mutation(source-pal-fixture-size-not-in-own-log Darwin arm64 source
  "pal_fixture_bytes=16513\n" "pal_fixture_bytes=16514\n"
  fixture-report-log-identity-mismatch)
mutate_pair_reports(shared-false-pal-digest-still-disagrees-with-logs
  "pal_fixture_sha256=sha256:5555555555555555555555555555555555555555555555555555555555555555\n"
  "pal_fixture_sha256=sha256:cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc\n"
  source-fixture-report-log-identity-mismatch)
mutate_artifact(missing-source-pal-identity-output source ctest_log
  "7: muhtari_api8_pal_fixture_identity: bytes=16513 sha256=${_smoke_pal_digest}\n8: muhtari_api8_pal_fixture_identity: bytes=16513 sha256=${_smoke_pal_digest}\n"
  "" ctest_log_sha256 source-fixture-report-log-identity-mismatch)
mutate_artifact(unanchored-source-pal-identity-output source ctest_log
  "7: muhtari_api8_pal_fixture_identity: bytes=16513 sha256=${_smoke_pal_digest}\n8: muhtari_api8_pal_fixture_identity: bytes=16513 sha256=${_smoke_pal_digest}\n"
  "7: unrelated diagnostic text muhtari_api8_pal_fixture_identity: bytes=16513 sha256=${_smoke_pal_digest}\n8: unrelated diagnostic text muhtari_api8_pal_fixture_identity: bytes=16513 sha256=${_smoke_pal_digest}\n"
  ctest_log_sha256 source-fixture-report-log-identity-mismatch)
mutate_artifact(conflicting-installed-pal-identity-output installed ctest_log
  "8: muhtari_api8_pal_fixture_identity: bytes=16513 sha256=${_smoke_pal_digest}\n"
  "8: muhtari_api8_pal_fixture_identity: bytes=16513 sha256=${_smoke_pal_digest}\n9: muhtari_api8_pal_fixture_identity: bytes=16513 sha256=dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd\n"
  ctest_log_sha256 installed-fixture-report-log-identity-mismatch)
mutate_pair_checkpoint_claims(checkpoint-claims-not-in-ctest-log)
mutate_installed_archive_reference_to_source(installed-muhtari-reference-points-to-source-build)
mutate_installed_archive_symlink_to_source(installed-muhtari-archive-symlink-to-source-build)

assert_target_field_mutation(linux-arm64-is-unselected Linux x86_64 source
  "architecture=x86_64\n" "architecture=arm64\n" unselected-target-platform-architecture)
assert_target_field_mutation(darwin-x86-64-is-unselected Darwin arm64 source
  "architecture=arm64\n" "architecture=x86_64\n" unselected-target-platform-architecture)
assert_mixed_target_pair(linux-source-darwin-installed Linux x86_64 Darwin arm64
  source-installed-identity-mismatch-platform)
assert_mixed_target_pair(darwin-source-linux-installed Darwin arm64 Linux x86_64
  source-installed-identity-mismatch-platform)

foreach(_target IN ITEMS "Linux|x86_64" "Darwin|arm64")
  string(REPLACE "|" ";" _tuple "${_target}")
  list(GET _tuple 0 _platform)
  list(GET _tuple 1 _architecture)
  string(TOLOWER "${_platform}" _target_tag)
  assert_target_field_mutation(${_target_tag}-historical-version ${_platform} ${_architecture} source
    "muhtari_version=0.12.0\n" "muhtari_version=0.11.1\n" identity-or-status-muhtari_version)
  assert_target_field_mutation(${_target_tag}-historical-source ${_platform} ${_architecture} installed
    "muhtari_source_revision=363b2e338f69ad7a71c4c7df93f76eea6e6fed0a\n"
    "muhtari_source_revision=d58f125297c4d63a7a8108112a5eafff6f53a76a\n"
    identity-or-status-muhtari_source_revision)
  assert_target_field_mutation(${_target_tag}-wrong-api ${_platform} ${_architecture} source
    "api_revision=8\n" "api_revision=7\n" identity-or-status-api_revision)
  assert_target_field_mutation(${_target_tag}-wrong-abi ${_platform} ${_architecture} installed
    "api_abi=1\n" "api_abi=2\n" identity-or-status-api_abi)
  assert_target_field_mutation(${_target_tag}-wrong-behavior ${_platform} ${_architecture} source
    "behavior_revision=6\n" "behavior_revision=7\n" identity-or-status-behavior_revision)
  assert_target_field_mutation(${_target_tag}-wrong-state-format ${_platform} ${_architecture} installed
    "state_format=1\n" "state_format=2\n" identity-or-status-state_format)
  assert_target_field_mutation(${_target_tag}-wrong-profile ${_platform} ${_architecture} source
    "profile=muhtari-ntsc-v2\n" "profile=other-profile\n" identity-or-status-profile)
  assert_target_field_mutation(${_target_tag}-wrong-configuration ${_platform} ${_architecture} installed
    "configuration=muhtari-ntsc-battery-diagnostic\n" "configuration=other-configuration\n"
    identity-or-status-configuration)
  assert_target_field_mutation(${_target_tag}-wrong-checkpoint-digest ${_platform} ${_architecture} source
    "checkpoint_sha256=sha256:3333333333333333333333333333333333333333333333333333333333333333\n"
    "checkpoint_sha256=sha256:9999999999999999999999999999999999999999999999999999999999999999\n"
    checkpoint-close-reopen-report-mismatch)
  assert_target_field_mutation(${_target_tag}-stale-run ${_platform} ${_architecture} installed
    "run_id=api8-smoke\n" "run_id=api8-stale\n" identity-or-status-run_id)
  assert_target_field_mutation(${_target_tag}-cancelled-ctest ${_platform} ${_architecture} source
    "ctest_signal=none\n" "ctest_signal=SIGTERM\n" identity-or-status-ctest_signal)
  assert_target_field_mutation(${_target_tag}-ctest-timeout ${_platform} ${_architecture} installed
    "ctest_timed_out=no\n" "ctest_timed_out=yes\n" identity-or-status-ctest_timed_out)
  assert_target_field_mutation(${_target_tag}-wrong-literal ${_platform} ${_architecture} source
    "replay_pcm_sha256=09474df08fabeb22495ea69a6becd73374879d6840862382d0691c6e7a13a13f\n"
    "replay_pcm_sha256=19474df08fabeb22495ea69a6becd73374879d6840862382d0691c6e7a13a13f\n"
    identity-or-status-replay_pcm_sha256)
  assert_target_field_mutation(${_target_tag}-installed-fixture-claim-without-log ${_platform} ${_architecture} installed
    "fixture_sha256=sha256:2222222222222222222222222222222222222222222222222222222222222222\n"
    "fixture_sha256=sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n"
    fixture-report-log-identity-mismatch)
  assert_target_artifact_mutation(${_target_tag}-focused-inventory ${_platform} ${_architecture} installed
    ctest_inventory
    "{\"name\":\"muhtari_api8_installed_oracle_controls\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]}]}"
    "{\"name\":\"muhtari_api8_unexpected_test\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]}]}" ctest_inventory_sha256
    test-not-registered-executed-passing-or-junit-not-run-muhtari_api8_installed_oracle_controls)
  assert_target_artifact_mutation(${_target_tag}-cancelled-junit-test ${_platform} ${_architecture} installed
    ctest_junit "<testcase name=\"muhtari_api8_profile\" status=\"run\"/>"
    "<testcase name=\"muhtari_api8_profile\" status=\"cancelled\"/>"
    ctest_junit_sha256 test-not-registered-executed-passing-or-junit-not-run-muhtari_api8_profile)
  assert_target_artifact_mutation(${_target_tag}-child-process-failure ${_platform} ${_architecture} installed
    ctest_process_facts "exit_status=0" "exit_status=1" ctest_process_facts_sha256
    ctest-process-not-successful)
endforeach()

mutate_report(duplicate-route-key source "route=source\n" "route=source\nroute=source\n")
mutate_report(wrong-run-id installed "run_id=api8-smoke\n" "run_id=api8-stale\n")
mutate_report(failed-ctest source "ctest_exit_status=0\n" "ctest_exit_status=8\n")
mutate_report(timed-out-process installed "ctest_timed_out=no\n" "ctest_timed_out=yes\n")
mutate_report(absolute-private-artifact-ref source
  "libfuturo_ref=artifacts/source-build/liblibfuturo.a"
  "libfuturo_ref=/private/tmp/libfuturo.a")
mutate_report(missing-a-exit installed
  "lifecycle_event=verified_lifecycle=event=a-exit status=0\n" "")
mutate_report(reordered-checkpoint-and-import source
  "lifecycle_event=verified_lifecycle=event=selected-save-imported-r3 sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa bytes=35176 generation=0 before-positive-advance=pass result=pass\nlifecycle_event=verified_lifecycle=event=battery-restore-r2 bytes=34816 generation=1 selected-r3-preserved=pass result=pass\n"
  "lifecycle_event=verified_lifecycle=event=battery-restore-r2 bytes=34816 generation=1 selected-r3-preserved=pass result=pass\nlifecycle_event=verified_lifecycle=event=selected-save-imported-r3 sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa bytes=35176 generation=0 before-positive-advance=pass result=pass\n")
mutate_report(missing-semantic-invalid-refusal installed
  "lifecycle_event=verified_lifecycle=event=battery-b-refusal name=native_semantic_invalid status=1 preservation=continuation,full-media,generation,selected-save,ack result=pass\n"
  "")
mutate_report(duplicate-refusal source
  "lifecycle_event=verified_lifecycle=event=battery-b-refusal name=zero_extent status=1 preservation=continuation,full-media,generation,selected-save,ack result=pass\n"
  "lifecycle_event=verified_lifecycle=event=battery-b-refusal name=zero_extent status=1 preservation=continuation,full-media,generation,selected-save,ack result=pass\nlifecycle_event=verified_lifecycle=event=battery-b-refusal name=zero_extent status=1 preservation=continuation,full-media,generation,selected-save,ack result=pass\n")
mutate_report(absent-pal-configuration installed
  "pal_configuration=muhtari-pal-joystick-default\n" "")
mutate_report(skipped-pal-result installed
  "test_result=muhtari_api8_installed_pal_profile|passed\n"
  "test_result=muhtari_api8_installed_pal_profile|skipped\n")
mutate_report(failed-pal-result source
  "test_result=muhtari_api8_pal_profile|passed\n"
  "test_result=muhtari_api8_pal_profile|failed\n")
mutate_artifact(mismatched-pal-oracle installed pal_oracle
  "controlled shared API 8 source pal_oracle"
  "altered API 8 PAL oracle" pal_oracle_sha256
  source-installed-identity-mismatch-pal_oracle_sha256)
mutate_report(duplicate-test-result installed
  "test_result=muhtari_api8_profile|passed\n"
  "test_result=muhtari_api8_profile|passed\ntest_result=muhtari_api8_profile|passed\n")
mutate_report(wrong-source-installed-fixture-identity installed
  "fixture_sha256=sha256:2222222222222222222222222222222222222222222222222222222222222222\n"
  "fixture_sha256=sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n")
mutate_report(swapped-route source "route=source\n" "route=installed\n")
mutate_report(missing-pre-rename-recovery installed
  "lifecycle_event=verified_lifecycle=event=pre-rename-failure-preserved-r3 sha256=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa bytes=35176 stage-cleanup=pass result=pass\n"
  "")
mutate_report(wrong-replay-audio installed
  "pcm=09474df08fabeb22495ea69a6becd73374879d6840862382d0691c6e7a13a13f"
  "pcm=wrong")
mutate_report(wrong-replay-frame source "frame=3 video=" "frame=4 video=")
mutate_report(wrong-replay-video installed
  "video=59b78332303fa3c631ae7cd522ad45627f739b49a48e8c0b0c07f45ea79bd225"
  "video=wrong")
mutate_report(wrong-full-span-literal source
  "battery=full-span-r3" "battery=short-span-r3")
mutate_report(wrong-effective-options installed
  "effective_options=none\n" "effective_options=other\n")
mutate_report(wrong-pending-boundary source
  "snapshot_boundary=R2-frame2-pending-savekey-write\n"
  "snapshot_boundary=R2-frame2-completed-savekey-write\n")
mutate_report(wrong-replay-battery-digest installed
  "replay_battery_sha256=495ead1f5e803049666b25490aa47495e529eda7c8516eb3513947b403b4a583\n"
  "replay_battery_sha256=595ead1f5e803049666b25490aa47495e529eda7c8516eb3513947b403b4a583\n")

mutate_artifact(missing-current-test-registration source ctest_inventory
  "{\"name\":\"muhtari_api8_source_fresh_process\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]}]},"
  "" ctest_inventory_sha256)
mutate_artifact(missing-source-pal-registration source ctest_inventory
  ",{\"name\":\"muhtari_api8_pal_profile\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]}]}"
  ",{\"name\":\"muhtari_api8_pal_registration_replacement\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]}]}"
  ctest_inventory_sha256
  source-test-not-registered-executed-passing-or-junit-not-run-muhtari_api8_pal_profile)
mutate_artifact(missing-installed-pal-registration installed ctest_inventory
  ",{\"name\":\"muhtari_api8_installed_pal_profile\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]}]}"
  ",{\"name\":\"muhtari_api8_installed_pal_registration_replacement\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]}]}"
  ctest_inventory_sha256
  installed-test-not-registered-executed-passing-or-junit-not-run-muhtari_api8_installed_pal_profile)
mutate_artifact(skipped-installed-pal-testcase installed ctest_junit
  "<testcase name=\"muhtari_api8_installed_pal_profile\" status=\"run\"/>"
  "<testcase name=\"muhtari_api8_installed_pal_profile\" status=\"skip\"/>"
  ctest_junit_sha256
  installed-test-not-registered-executed-passing-or-junit-not-run-muhtari_api8_installed_pal_profile)
mutate_artifact(disabled-current-test-registration source ctest_inventory
  "{\"name\":\"muhtari_api8_profile\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]}]}"
  "{\"name\":\"muhtari_api8_profile\",\"properties\":[{\"name\":\"LABELS\",\"value\":[\"muhtari-api8-smoke\"]},{\"name\":\"DISABLED\",\"value\":true}]}"
  ctest_inventory_sha256)
mutate_artifact(junit-skipped-current-test installed ctest_junit
  "skipped=\"0\"" "skipped=\"1\"" ctest_junit_sha256)
mutate_artifact(junit-count-does-not-match-selected-test-inventory source ctest_junit
  "tests=\"8\"" "tests=\"9\"" ctest_junit_sha256
  source-junit-count-does-not-match-selected-test-inventory)
mutate_artifact(process-timeout-current-test installed ctest_process_facts
  "timed_out=no" "timed_out=yes" ctest_process_facts_sha256)
mutate_artifact(current-log-failure source ctest_log
  "100% tests passed" "90% tests passed" ctest_log_sha256)
mutate_artifact(missing-wrong-oracle-controls installed ctest_log
  "frame,video,audio,media,capability denied" "frame,video" ctest_log_sha256)
mutate_artifact_without_report(current-archive-bytes-mismatch installed muhtari
  "controlled shared API 8 core archive muhtari"
  "altered shared API 8 core archive muhtari")
mutate_artifact_without_report(swapped-source-core-archive installed muhtari
  "controlled shared API 8 core archive muhtari"
  "foreign source API 8 core archive muhtari")
mutate_artifact_without_report(swapped-source-consumer installed consumer
  "controlled artifact installed consumer" "controlled artifact source consumer")

restore_pair()
assert_baseline(report-identity-hash)
file(WRITE "${_root}/source-route-report-identity.txt" "report_sha256=sha256:bad\n")
expect_rejected(report-identity-hash)

restore_pair()
assert_baseline(final-positive-pair)
api8_validate_pair("${_root}" "${_source_report}"
  "${_root}/missing-installed-route.report" api8-smoke _missing_valid _missing_reason)
if(_missing_valid)
  message(FATAL_ERROR "control missing-installed-report reached production validator but was accepted")
endif()

message(STATUS "muhtari_api8_result_controls: positive pair accepted; evidence mutations rejected result=pass")
file(REMOVE_RECURSE "${_scratch_root}")
