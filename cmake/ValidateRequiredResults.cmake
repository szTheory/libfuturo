cmake_minimum_required(VERSION 3.25)
include("${CMAKE_CURRENT_LIST_DIR}/CheckMacOSHostEvidence.cmake")

function(evaluate_result applicability outcome registered enabled executed proof report output_accepted output_required_pass)
  if(NOT applicability MATCHES "^(required|advisory|unsupported)$")
    message(FATAL_ERROR "invalid result applicability '${applicability}'")
  endif()
  if(NOT outcome MATCHES "^(passed|failed|skipped|cancelled|missing)$")
    message(FATAL_ERROR "invalid result outcome '${outcome}'")
  endif()

  set(_required_pass FALSE)
  if(applicability STREQUAL "required")
    if(outcome STREQUAL "passed" AND registered AND enabled AND executed
       AND proof AND report)
      set(_required_pass TRUE)
    endif()
    set(_accepted "${_required_pass}")
  else()
    # Optional applicability remains visible, but can never count as required proof.
    set(_accepted TRUE)
  endif()

  set("${output_accepted}" "${_accepted}" PARENT_SCOPE)
  set("${output_required_pass}" "${_required_pass}" PARENT_SCOPE)
endfunction()

function(assert_control name applicability outcome registered enabled executed proof report expected)
  evaluate_result("${applicability}" "${outcome}" "${registered}" "${enabled}"
    "${executed}" "${proof}" "${report}" _accepted _required_pass)
  if(expected STREQUAL "accept")
    if(NOT _accepted)
      message(FATAL_ERROR "required-result control '${name}' was unexpectedly rejected")
    endif()
  elseif(_accepted)
    message(FATAL_ERROR "required-result control '${name}' was unexpectedly accepted")
  endif()
  if(applicability STREQUAL "required" AND expected STREQUAL "accept"
     AND NOT _required_pass)
    message(FATAL_ERROR "required-result control '${name}' did not count as required proof")
  endif()
  if(applicability STREQUAL "required" AND expected STREQUAL "reject"
     AND _required_pass)
    message(FATAL_ERROR "required-result control '${name}' counted as required proof")
  endif()
endfunction()

function(consumer_report_value report key output_value)
  set(_value "")
  string(REPLACE "\r" "" _report_lines "${report}")
  string(REPLACE "\n" ";" _report_lines "${_report_lines}")
  foreach(_line IN LISTS _report_lines)
    if(_line MATCHES "^${key}=(.*)$")
      set(_value "${CMAKE_MATCH_1}")
    endif()
  endforeach()
  set("${output_value}" "${_value}" PARENT_SCOPE)
endfunction()

function(consumer_report_unique_value report key output_value output_unique)
  set(_value "")
  set(_count 0)
  string(REPLACE "\r" "" _report_lines "${report}")
  string(REPLACE "\n" ";" _report_lines "${_report_lines}")
  foreach(_line IN LISTS _report_lines)
    if(_line MATCHES "^${key}=(.*)$")
      math(EXPR _count "${_count} + 1")
      set(_value "${CMAKE_MATCH_1}")
    endif()
  endforeach()
  if(_count EQUAL 1)
    set(_unique TRUE)
  else()
    set(_unique FALSE)
  endif()
  set("${output_value}" "${_value}" PARENT_SCOPE)
  set("${output_unique}" "${_unique}" PARENT_SCOPE)
endfunction()

function(consumer_report_exact_line_count report expected_line output_count)
  set(_count 0)
  string(REPLACE "\r" "" _report_lines "${report}")
  string(REPLACE "\n" ";" _report_lines "${_report_lines}")
  foreach(_line IN LISTS _report_lines)
    if(_line STREQUAL "${expected_line}")
      math(EXPR _count "${_count} + 1")
    endif()
  endforeach()
  set("${output_count}" "${_count}" PARENT_SCOPE)
endfunction()

function(consumer_report_keys_are_unique report output_unique)
  set(_unique TRUE)
  foreach(_key IN LISTS ARGN)
    consumer_report_unique_value("${report}" "${_key}" _value _key_unique)
    if(NOT _key_unique)
      set(_unique FALSE)
    endif()
  endforeach()
  set("${output_unique}" "${_unique}" PARENT_SCOPE)
endfunction()

function(consumer_report_has_line report expected_line output_present)
  set(_present FALSE)
  string(REPLACE "\r" "" _report_lines "${report}")
  string(REPLACE "\n" ";" _report_lines "${_report_lines}")
  foreach(_line IN LISTS _report_lines)
    if(_line STREQUAL "${expected_line}")
      set(_present TRUE)
      break()
    endif()
  endforeach()
  set("${output_present}" "${_present}" PARENT_SCOPE)
endfunction()

function(consumer_report_proof consumer_name report output_proof output_detail)
  set(_proof FALSE)
  set(_detail "required-consumer-proof-missing")
  consumer_report_value("${report}" "format" _format)
  if(consumer_name STREQUAL "installed_consumer_save_restart")
    consumer_report_value("${report}" "save-restart" _save_restart)
    if(_format STREQUAL "libfuturo-relocation-save-restart-v1"
       AND _save_restart STREQUAL "writer,committed-fresh-restorer,failed-update,fresh-restorer result=pass")
      set(_proof TRUE)
      set(_detail "save-restart-proof-complete")
    endif()
  elseif(consumer_name STREQUAL "installed_consumer_snapshot")
    consumer_report_value("${report}" "source_commit" _source_commit)
    consumer_report_value("${report}" "dependency_commit" _dependency_commit)
    consumer_report_value("${report}" "snapshot-source-commit" _snapshot_source_commit)
    consumer_report_value("${report}" "snapshot-core-source-revision" _core_revision)
    consumer_report_value("${report}" "snapshot-profile" _profile)
    consumer_report_value("${report}" "snapshot-effective-configuration" _configuration)
    consumer_report_value("${report}" "snapshot-fixture" _fixture)
    consumer_report_value("${report}" "snapshot-route" _route)
    consumer_report_value("${report}" "snapshot-child-exit" _child_exit)
    consumer_report_value("${report}" "snapshot-result-marker" _result_marker)
    consumer_report_value("${report}" "snapshot-consumer-marker" _consumer_marker)
    consumer_report_value("${report}" "snapshot-relocated-libfuturo-archive-sha256" _libfuturo_hash)
    consumer_report_value("${report}" "snapshot-relocated-core-archive-sha256" _core_hash)
    consumer_report_value("${report}" "snapshot-consumer-executable-sha256" _executable_hash)
    consumer_report_value("${report}" "consumer_executable_sha256" _reported_executable_hash)
    consumer_report_has_line("${report}"
      "isolation_stage=installed-snapshot checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _snapshot_stage)
    set(_installed_libfuturo_hash "")
    set(_installed_core_hash "")
    # CMake runs ranlib on macOS static archives during installation, so the
    # moved archive is bound to its exact post-install identity below rather
    # than to the pre-install build archive bytes.
    string(REPLACE "\r" "" _snapshot_report_lines "${report}")
    string(REPLACE "\n" ";" _snapshot_report_lines "${_snapshot_report_lines}")
    foreach(_line IN LISTS _snapshot_report_lines)
      if(_line MATCHES "^installed_file_sha256=lib/liblibfuturo[.]a sha256:([0-9a-f]+)$")
        set(_installed_libfuturo_hash "${CMAKE_MATCH_1}")
      elseif(_line MATCHES "^installed_file_sha256=lib/libnesturbator[.]a sha256:([0-9a-f]+)$")
        set(_installed_core_hash "${CMAKE_MATCH_1}")
      endif()
    endforeach()
    string(LENGTH "${_source_commit}" _source_commit_length)
    string(LENGTH "${_snapshot_source_commit}" _snapshot_source_commit_length)
    string(LENGTH "${_libfuturo_hash}" _libfuturo_hash_length)
    string(LENGTH "${_core_hash}" _core_hash_length)
    string(LENGTH "${_executable_hash}" _executable_hash_length)
    string(LENGTH "${_reported_executable_hash}" _reported_executable_hash_length)
    string(LENGTH "${_installed_libfuturo_hash}" _installed_libfuturo_hash_length)
    string(LENGTH "${_installed_core_hash}" _installed_core_hash_length)
    set(_snapshot_marker_expected
      "nesturbator_snapshot_installed_consumer: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 configuration=nesturbator-default fixture=generated-battery-free-nrom-v1 replay=frame3,ticks2144304,av-literal refusals=5,continuation-preserved result=pass")
    set(_snapshot_result_expected
      "source:2338608ab184f040620a30d17756f5e06a42d4e3 profile:nesturbator-ntsc-v1 configuration:nesturbator-default fixture:generated-battery-free-nrom-v1 child-exit:0 result:pass")
    if(_format STREQUAL "libfuturo-relocation-save-restart-v1"
       AND _child_exit STREQUAL "0"
       AND _dependency_commit STREQUAL "2338608ab184f040620a30d17756f5e06a42d4e3"
       AND _core_revision STREQUAL "2338608ab184f040620a30d17756f5e06a42d4e3"
       AND _profile STREQUAL "nesturbator-ntsc-v1"
       AND _configuration STREQUAL "nesturbator-default"
       AND _fixture STREQUAL "generated-battery-free-nrom-v1 bytes=24592"
       AND _route STREQUAL "Darwin/arm64 moved-prefix-only"
       AND _source_commit MATCHES "^[0-9a-f]+$"
       AND _source_commit_length EQUAL 40
       AND _snapshot_source_commit STREQUAL _source_commit
       AND _snapshot_source_commit_length EQUAL 40
       AND _consumer_marker STREQUAL _snapshot_marker_expected
       AND _result_marker STREQUAL _snapshot_result_expected
       AND _snapshot_stage
       AND _libfuturo_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _libfuturo_hash_length EQUAL 71
       AND _libfuturo_hash STREQUAL "sha256:${_installed_libfuturo_hash}"
       AND _core_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _core_hash_length EQUAL 71
       AND _core_hash STREQUAL "sha256:${_installed_core_hash}"
       AND _executable_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _executable_hash_length EQUAL 71
       AND _executable_hash STREQUAL _reported_executable_hash
       AND _reported_executable_hash_length EQUAL 71
       AND _installed_libfuturo_hash_length EQUAL 64
       AND _installed_core_hash_length EQUAL 64)
      set(_proof TRUE)
      set(_detail "snapshot-pin-profile-fixture-child-and-installed-artifacts-complete")
    elseif(NOT _child_exit STREQUAL "0")
      set(_detail "snapshot-child-nonzero-timeout-or-cancelled")
    elseif(NOT _dependency_commit STREQUAL "2338608ab184f040620a30d17756f5e06a42d4e3"
       OR NOT _core_revision STREQUAL "2338608ab184f040620a30d17756f5e06a42d4e3")
      set(_detail "snapshot-core-source-pin-missing-or-wrong")
    elseif(NOT _consumer_marker STREQUAL _snapshot_marker_expected
       OR NOT _result_marker STREQUAL _snapshot_result_expected)
      set(_detail "snapshot-result-marker-missing-or-wrong")
    elseif(NOT _snapshot_stage)
      set(_detail "snapshot-isolated-child-stage-missing")
    elseif(NOT _installed_libfuturo_hash_length EQUAL 64
       OR NOT _installed_core_hash_length EQUAL 64
       OR NOT _executable_hash_length EQUAL 71)
      set(_detail "snapshot-installed-artifact-identity-missing")
    else()
      set(_detail "snapshot-format-profile-configuration-fixture-or-identity-mismatch")
    endif()
  elseif(consumer_name STREQUAL "installed_consumer_battery_snapshot")
    set(_battery_keys_unique TRUE)
    consumer_report_keys_are_unique("${report}" _battery_keys_unique
      format source_commit source_worktree_fingerprint dependency_commit consumer_executable_sha256
      battery-snapshot-source-commit battery-snapshot-source-worktree
      battery-snapshot-source-worktree-fingerprint battery-snapshot-core-release
      battery-snapshot-core-source-revision battery-snapshot-profile
      battery-snapshot-effective-configuration battery-snapshot-fixture
      battery-snapshot-fixture-bytes battery-snapshot-fixture-sha256
      battery-snapshot-route battery-snapshot-build-id
      battery-snapshot-api-revision battery-snapshot-behavior-revision
      battery-snapshot-state-format-version battery-snapshot-test-inventory
      battery-snapshot-result battery-snapshot-stage-exit
      battery-snapshot-stage-elapsed-seconds battery-snapshot-recovery-status
      battery-snapshot-recovery-exit battery-snapshot-recovery-marker
      battery-snapshot-oracle-control-status battery-snapshot-oracle-control-exit
      battery-snapshot-oracle-control-marker
      battery-snapshot-relocated-libfuturo-archive-sha256
      battery-snapshot-relocated-core-archive-sha256
      battery-snapshot-consumer-executable-sha256)
    consumer_report_value("${report}" "format" _format)
    consumer_report_value("${report}" "source_commit" _source_commit)
    consumer_report_value("${report}" "source_worktree_fingerprint" _reported_worktree_fingerprint)
    consumer_report_value("${report}" "dependency_commit" _dependency_commit)
    consumer_report_value("${report}" "consumer_executable_sha256" _reported_executable_hash)
    consumer_report_value("${report}" "battery-snapshot-source-commit" _snapshot_source_commit)
    consumer_report_value("${report}" "battery-snapshot-source-worktree" _worktree)
    consumer_report_value("${report}" "battery-snapshot-source-worktree-fingerprint" _worktree_fingerprint)
    consumer_report_value("${report}" "battery-snapshot-core-release" _release)
    consumer_report_value("${report}" "battery-snapshot-core-source-revision" _core_revision)
    consumer_report_value("${report}" "battery-snapshot-profile" _profile)
    consumer_report_value("${report}" "battery-snapshot-effective-configuration" _configuration)
    consumer_report_value("${report}" "battery-snapshot-fixture" _fixture)
    consumer_report_value("${report}" "battery-snapshot-fixture-bytes" _fixture_bytes)
    consumer_report_value("${report}" "battery-snapshot-fixture-sha256" _fixture_hash)
    consumer_report_value("${report}" "battery-snapshot-route" _route)
    consumer_report_value("${report}" "battery-snapshot-build-id" _build_id)
    consumer_report_value("${report}" "battery-snapshot-api-revision" _api_revision)
    consumer_report_value("${report}" "battery-snapshot-behavior-revision" _behavior_revision)
    consumer_report_value("${report}" "battery-snapshot-state-format-version" _state_format)
    consumer_report_value("${report}" "battery-snapshot-test-inventory" _inventory)
    consumer_report_value("${report}" "battery-snapshot-result" _stage_result)
    consumer_report_value("${report}" "battery-snapshot-stage-exit" _stage_exit)
    consumer_report_value("${report}" "battery-snapshot-stage-elapsed-seconds" _stage_elapsed)
    consumer_report_value("${report}" "battery-snapshot-recovery-status" _recovery_status)
    consumer_report_value("${report}" "battery-snapshot-recovery-exit" _recovery_exit)
    consumer_report_value("${report}" "battery-snapshot-recovery-marker" _recovery_marker)
    consumer_report_value("${report}" "battery-snapshot-oracle-control-status" _oracle_status)
    consumer_report_value("${report}" "battery-snapshot-oracle-control-exit" _oracle_exit)
    consumer_report_value("${report}" "battery-snapshot-oracle-control-marker" _oracle_marker)
    consumer_report_value("${report}" "battery-snapshot-relocated-libfuturo-archive-sha256" _libfuturo_hash)
    consumer_report_value("${report}" "battery-snapshot-relocated-core-archive-sha256" _core_hash)
    consumer_report_value("${report}" "battery-snapshot-consumer-executable-sha256" _executable_hash)
    set(_installed_libfuturo_hash "")
    set(_installed_core_hash "")
    set(_installed_libfuturo_count 0)
    set(_installed_core_count 0)
    string(REPLACE "\r" "" _battery_report_lines "${report}")
    string(REPLACE "\n" ";" _battery_report_lines "${_battery_report_lines}")
    foreach(_line IN LISTS _battery_report_lines)
      if(_line MATCHES "^installed_file_sha256=lib/liblibfuturo[.]a sha256:([0-9a-f]+)$")
        set(_installed_libfuturo_hash "${CMAKE_MATCH_1}")
        math(EXPR _installed_libfuturo_count "${_installed_libfuturo_count} + 1")
      elseif(_line MATCHES "^installed_file_sha256=lib/libnesturbator[.]a sha256:([0-9a-f]+)$")
        set(_installed_core_hash "${CMAKE_MATCH_1}")
        math(EXPR _installed_core_count "${_installed_core_count} + 1")
      endif()
    endforeach()
    consumer_report_exact_line_count("${report}"
      "isolation_stage=installed-battery-snapshot checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _battery_stage_count)
    set(_recovery_marker_expected
      "nesturbator_battery_snapshot: route=installed source=2338608ab184f040620a30d17756f5e06a42d4e3 release=v0.1.12 build=nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 api=1 behavior=9 state-format=3 configuration=nesturbator-default fixture=generated-battery-mmc1-v1 bytes=40976 sha256=2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9 media=full-span-8192,restored-literal capture=2 newer=3 restored=2 replay=frame3,ticks2144280,rgb5a5a5a,audio799 generation=changed-once,identical-unchanged refusal-vector=continuation,media,generation,selected-save,ack foreign=altered-mmc1,mmc3-refused failed-replacement=prior-commit-and-ack-preserved recovery=prior-exact,restored-selected,reopened-exact result=pass")
    set(_oracle_marker_expected
      "nesturbator_battery_snapshot_oracle_control: route=installed progress,video,audio,media=rejected result=pass")
    string(LENGTH "${_source_commit}" _source_commit_length)
    string(LENGTH "${_snapshot_source_commit}" _snapshot_source_commit_length)
    string(LENGTH "${_worktree_fingerprint}" _worktree_fingerprint_length)
    string(LENGTH "${_fixture_hash}" _fixture_hash_length)
    string(LENGTH "${_libfuturo_hash}" _libfuturo_hash_length)
    string(LENGTH "${_core_hash}" _core_hash_length)
    string(LENGTH "${_executable_hash}" _executable_hash_length)
    string(LENGTH "${_reported_executable_hash}" _reported_executable_hash_length)
    string(LENGTH "${_installed_libfuturo_hash}" _installed_libfuturo_hash_length)
    string(LENGTH "${_installed_core_hash}" _installed_core_hash_length)
    if(_battery_keys_unique
       AND _format STREQUAL "libfuturo-relocation-save-restart-v1"
       AND _source_commit MATCHES "^[0-9a-f]+$" AND _source_commit_length EQUAL 40
       AND _snapshot_source_commit STREQUAL _source_commit
       AND _snapshot_source_commit_length EQUAL 40
       AND _worktree MATCHES "^(clean|dirty)$"
       AND _worktree_fingerprint MATCHES "^sha256:[0-9a-f]+$"
       AND _worktree_fingerprint_length EQUAL 71
       AND _worktree_fingerprint STREQUAL _reported_worktree_fingerprint
       AND _dependency_commit STREQUAL "2338608ab184f040620a30d17756f5e06a42d4e3"
       AND _release STREQUAL "v0.1.12"
       AND _core_revision STREQUAL "2338608ab184f040620a30d17756f5e06a42d4e3"
       AND _profile STREQUAL "nesturbator-ntsc-v1"
       AND _configuration STREQUAL "nesturbator-default"
       AND _fixture STREQUAL "generated-battery-mmc1-v1"
       AND _fixture_bytes STREQUAL "40976"
       AND _fixture_hash STREQUAL "sha256:2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9"
       AND _fixture_hash_length EQUAL 71
       AND _route STREQUAL "Darwin/arm64 moved-prefix-only"
       AND _build_id STREQUAL "nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3"
       AND _api_revision STREQUAL "1"
       AND _behavior_revision STREQUAL "9"
       AND _state_format STREQUAL "3"
       AND _inventory STREQUAL "exact"
       AND _stage_result STREQUAL "passed" AND _stage_exit STREQUAL "0"
       AND _stage_elapsed MATCHES "^[0-9]+$"
       AND _recovery_status STREQUAL "passed" AND _recovery_exit STREQUAL "0"
       AND _recovery_marker STREQUAL _recovery_marker_expected
       AND _oracle_status STREQUAL "passed" AND _oracle_exit STREQUAL "0"
       AND _oracle_marker STREQUAL _oracle_marker_expected
       AND _battery_stage_count EQUAL 1
       AND _libfuturo_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _libfuturo_hash_length EQUAL 71
       AND _libfuturo_hash STREQUAL "sha256:${_installed_libfuturo_hash}"
       AND _installed_libfuturo_count EQUAL 1 AND _installed_libfuturo_hash_length EQUAL 64
       AND _core_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _core_hash_length EQUAL 71
       AND _core_hash STREQUAL "sha256:${_installed_core_hash}"
       AND _installed_core_count EQUAL 1 AND _installed_core_hash_length EQUAL 64
       AND _executable_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _executable_hash_length EQUAL 71
       AND _executable_hash STREQUAL _reported_executable_hash
       AND _reported_executable_hash_length EQUAL 71)
      set(_proof TRUE)
      set(_detail "battery-snapshot-pin-fixture-recovery-oracle-and-installed-identities-complete")
    elseif(NOT _battery_keys_unique)
      set(_detail "battery-snapshot-duplicate-or-missing-identity-or-child-field")
    elseif(NOT _dependency_commit STREQUAL "2338608ab184f040620a30d17756f5e06a42d4e3"
       OR NOT _core_revision STREQUAL "2338608ab184f040620a30d17756f5e06a42d4e3"
       OR NOT _release STREQUAL "v0.1.12")
      set(_detail "battery-snapshot-core-release-or-source-pin-missing-or-wrong")
    elseif(NOT _recovery_marker STREQUAL _recovery_marker_expected
       OR NOT _oracle_marker STREQUAL _oracle_marker_expected)
      set(_detail "battery-snapshot-recovery-or-oracle-marker-missing-or-wrong")
    elseif(NOT _battery_stage_count EQUAL 1)
      set(_detail "battery-snapshot-isolated-child-stage-missing-or-duplicated")
    elseif(NOT _recovery_status STREQUAL "passed" OR NOT _recovery_exit STREQUAL "0"
       OR NOT _oracle_status STREQUAL "passed" OR NOT _oracle_exit STREQUAL "0"
       OR NOT _stage_result STREQUAL "passed" OR NOT _stage_exit STREQUAL "0")
      set(_detail "battery-snapshot-child-failed-skipped-timeout-or-cancelled")
    elseif(NOT _installed_libfuturo_count EQUAL 1 OR NOT _installed_core_count EQUAL 1
       OR NOT _executable_hash_length EQUAL 71)
      set(_detail "battery-snapshot-installed-artifact-identity-missing-or-duplicated")
    else()
      set(_detail "battery-snapshot-source-profile-fixture-format-or-identity-mismatch")
    endif()
  elseif(consumer_name STREQUAL "installed_consumer_load_refusal")
    # The relocation producer records load-refusal=passed only after its child
    # CTest matches the exact installed-load success marker and the isolated
    # stage returns zero.
    consumer_report_value("${report}" "load-refusal" _load_refusal)
    consumer_report_value("${report}" "load-refusal-exit" _load_exit)
    consumer_report_value("${report}" "load-refusal-executable-sha256" _load_hash)
    consumer_report_value("${report}" "load-refusal-elapsed-seconds" _load_elapsed)
    consumer_report_has_line("${report}"
      "isolation_stage=load-refusal checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _load_stage_present)
    set(_libfuturo_hash "")
    set(_nesturbator_hash "")
    string(REPLACE "\r" "" _report_lines "${report}")
    string(REPLACE "\n" ";" _report_lines "${_report_lines}")
    foreach(_line IN LISTS _report_lines)
      if(_line MATCHES "^installed_file_sha256=lib/liblibfuturo[.]a sha256:([0-9a-f]+)$")
        set(_libfuturo_hash "${CMAKE_MATCH_1}")
      elseif(_line MATCHES "^installed_file_sha256=lib/libnesturbator[.]a sha256:([0-9a-f]+)$")
        set(_nesturbator_hash "${CMAKE_MATCH_1}")
      endif()
    endforeach()
    string(LENGTH "${_load_hash}" _load_hash_length)
    string(LENGTH "${_libfuturo_hash}" _libfuturo_hash_length)
    string(LENGTH "${_nesturbator_hash}" _nesturbator_hash_length)
    if(_format STREQUAL "libfuturo-relocation-save-restart-v1"
       AND _load_refusal STREQUAL "passed"
       AND _load_exit STREQUAL "0"
       AND _load_stage_present
       AND _load_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _load_hash_length EQUAL 71
       AND _load_elapsed MATCHES "^[0-9]+$"
       AND _libfuturo_hash_length EQUAL 64
       AND _nesturbator_hash_length EQUAL 64)
      set(_proof TRUE)
      set(_detail "load-refusal-marker-child-isolation-identities-complete")
    elseif(NOT _load_refusal STREQUAL "passed")
      set(_detail "load-refusal-marker-missing")
    elseif(NOT _load_exit STREQUAL "0")
      set(_detail "load-refusal-child-nonzero")
    elseif(NOT _load_hash_length EQUAL 71 OR NOT _libfuturo_hash_length EQUAL 64
       OR NOT _nesturbator_hash_length EQUAL 64)
      set(_detail "load-refusal-artifact-identity-missing")
    else()
      set(_detail "load-refusal-stage-or-cost-missing")
    endif()
  elseif(consumer_name STREQUAL "installed_muhtari_session")
    consumer_report_value("${report}" "muhtari-session" _session)
    consumer_report_value("${report}" "muhtari-session-exit" _exit)
    consumer_report_value("${report}" "muhtari-session-executable-sha256" _hash)
    consumer_report_value("${report}" "muhtari-session-elapsed-seconds" _elapsed)
    consumer_report_value("${report}" "muhtari-session-marker" _marker)
    consumer_report_value("${report}" "muhtari-load-refusal" _refusal)
    consumer_report_value("${report}" "muhtari-load-refusal-exit" _refusal_exit)
    consumer_report_value("${report}" "muhtari-load-refusal-executable-sha256" _refusal_hash)
    consumer_report_value("${report}" "muhtari-load-refusal-elapsed-seconds" _refusal_elapsed)
    consumer_report_value("${report}" "muhtari-load-refusal-marker" _refusal_marker)
    consumer_report_value("${report}" "muhtari-frame-boundaries" _boundaries)
    consumer_report_value("${report}" "muhtari-frame-boundaries-exit" _boundaries_exit)
    consumer_report_value("${report}" "muhtari-frame-boundaries-executable-sha256" _boundaries_hash)
    consumer_report_value("${report}" "muhtari-frame-boundaries-elapsed-seconds" _boundaries_elapsed)
    consumer_report_value("${report}" "muhtari-frame-boundaries-marker" _boundaries_marker)
    consumer_report_value("${report}" "muhtari-oracle-negative-control" _oracle_control)
    consumer_report_value("${report}" "muhtari-oracle-negative-control-exit" _oracle_exit)
    consumer_report_value("${report}" "muhtari-oracle-negative-control-executable-sha256" _oracle_hash)
    consumer_report_value("${report}" "muhtari-oracle-negative-control-elapsed-seconds" _oracle_elapsed)
    consumer_report_value("${report}" "muhtari-oracle-negative-control-marker" _oracle_marker)
    consumer_report_value("${report}" "muhtari_plain_link" _plain_link)
    consumer_report_value("${report}" "muhtari_plain_executable_sha256" _plain_hash)
    consumer_report_value("${report}" "muhtari-fixture-bytes" _fixture_bytes)
    consumer_report_value("${report}" "muhtari-fixture-sha256" _fixture_hash)
    consumer_report_value("${report}" "muhtari-fixture-provenance" _fixture_provenance)
    consumer_report_value("${report}" "muhtari-fixture-generator" _fixture_generator)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-session checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _stage_present)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-fixture-generation checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _fixture_stage_present)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-load-refusal checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _refusal_stage_present)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-frame-boundaries checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _boundaries_stage_present)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-oracle-negative-control checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _oracle_stage_present)
    consumer_report_has_line("${report}" "success-marker=muhtari_installed_consumer"
      _success_marker_present)
    consumer_report_has_line("${report}" "muhtari-version=0.10.0"
      _version_present)
    consumer_report_has_line("${report}"
      "muhtari-fixture-generation: checked=16512 source=project-authored-C-generator license=Apache-2.0 output=build-only result=pass"
      _fixture_marker_present)
    set(_core_hashes 0)
    set(_libfuturo_archive_hash "")
    set(_nesturbator_archive_hash "")
    set(_muhtari_archive_hash "")
    string(REPLACE "\r" "" _report_lines "${report}")
    string(REPLACE "\n" ";" _report_lines "${_report_lines}")
    foreach(_line IN LISTS _report_lines)
      if(_line MATCHES "^installed_file_sha256=lib/liblibfuturo[.]a sha256:([0-9a-f]+)$")
        set(_libfuturo_archive_hash "${CMAKE_MATCH_1}")
        math(EXPR _core_hashes "${_core_hashes} + 1")
      elseif(_line MATCHES "^installed_file_sha256=lib/libnesturbator[.]a sha256:([0-9a-f]+)$")
        set(_nesturbator_archive_hash "${CMAKE_MATCH_1}")
        math(EXPR _core_hashes "${_core_hashes} + 1")
      elseif(_line MATCHES "^installed_file_sha256=lib/libmuhtari[.]a sha256:([0-9a-f]+)$")
        set(_muhtari_archive_hash "${CMAKE_MATCH_1}")
        math(EXPR _core_hashes "${_core_hashes} + 1")
      endif()
    endforeach()
    string(LENGTH "${_hash}" _hash_length)
    string(LENGTH "${_plain_hash}" _plain_hash_length)
    string(LENGTH "${_fixture_hash}" _fixture_hash_length)
    string(LENGTH "${_refusal_hash}" _refusal_hash_length)
    string(LENGTH "${_boundaries_hash}" _boundaries_hash_length)
    string(LENGTH "${_oracle_hash}" _oracle_hash_length)
    string(LENGTH "${_libfuturo_archive_hash}" _libfuturo_archive_hash_length)
    string(LENGTH "${_nesturbator_archive_hash}" _nesturbator_archive_hash_length)
    string(LENGTH "${_muhtari_archive_hash}" _muhtari_archive_hash_length)
    set(_refusal_expected_marker
      "cases:8 histories:loaded,unloaded continuation:3 allocation-ordinals:measured default-reset:pass")
    set(_boundaries_expected_marker
      "muhtari_frame_boundaries: rejected=14 unsupported-input-bits=6 stride=319,320,321 video-extent=minus-one,exact,plus-one stride-overflow=multiply,add audio-capacity=800,801,802 zero-work=noop result=pass")
    set(_oracle_expected_marker
      "muhtari_oracle_negative_control: detected expected indexed mismatch normal-exit=0 wrong-exit=1")
    if((_format STREQUAL "libfuturo-relocation-save-restart-v1"
         OR _format STREQUAL "libfuturo-relocation-muhtari-session-v1")
       AND _session STREQUAL "passed" AND _exit STREQUAL "0"
       AND _hash MATCHES "^sha256:[0-9a-f]+$" AND _hash_length EQUAL 71
       AND _elapsed MATCHES "^[0-9]+$"
       AND _marker STREQUAL "muhtari_session: source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d profile=muhtari-ntsc-v1 fixture=owned-a78-linear-16k ports=two first_samples=54 steady_samples=801 raw_video=INDEX8 non_silent_audio=pass result=pass"
       AND _plain_link STREQUAL "no-sanitizer-runtime-required:pass"
       AND _plain_hash MATCHES "^sha256:[0-9a-f]+$" AND _plain_hash_length EQUAL 71
       AND _fixture_bytes STREQUAL "16512"
       AND _fixture_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _fixture_hash_length EQUAL 71
       AND _fixture_provenance STREQUAL "project-authored-C-generator license=Apache-2.0 output=build-only"
       AND _fixture_generator MATCHES "^C17 Apple clang version "
       AND _refusal STREQUAL "passed" AND _refusal_exit STREQUAL "0"
       AND _refusal_hash STREQUAL _hash AND _refusal_hash_length EQUAL 71
       AND _refusal_elapsed MATCHES "^[0-9]+$"
       AND _refusal_marker STREQUAL "cases:8 histories:loaded,unloaded continuation:3 allocation-ordinals:measured default-reset:pass"
       AND _boundaries STREQUAL "passed" AND _boundaries_exit STREQUAL "0"
       AND _boundaries_hash STREQUAL _hash AND _boundaries_hash_length EQUAL 71
       AND _boundaries_elapsed MATCHES "^[0-9]+$"
       AND _boundaries_marker STREQUAL _boundaries_expected_marker
       AND _oracle_control STREQUAL "passed" AND _oracle_exit STREQUAL "0"
       AND _oracle_hash STREQUAL _hash AND _oracle_hash_length EQUAL 71
       AND _oracle_elapsed MATCHES "^[0-9]+$"
       AND _oracle_marker STREQUAL _oracle_expected_marker
       AND _stage_present AND _fixture_stage_present AND _success_marker_present
       AND _refusal_stage_present AND _boundaries_stage_present AND _oracle_stage_present
       AND _fixture_marker_present AND _version_present AND _core_hashes EQUAL 3
       AND _libfuturo_archive_hash_length EQUAL 64
       AND _nesturbator_archive_hash_length EQUAL 64
       AND _muhtari_archive_hash_length EQUAL 64)
      set(_proof TRUE)
      set(_detail "muhtari-normal-refusal-boundary-control-identities-complete")
    elseif(NOT _session STREQUAL "passed" OR NOT _success_marker_present)
      set(_detail "muhtari-session-marker-missing")
    elseif(NOT _exit STREQUAL "0")
      set(_detail "muhtari-session-child-nonzero")
    elseif(NOT _refusal_exit STREQUAL "0" OR NOT _boundaries_exit STREQUAL "0"
       OR NOT _oracle_exit STREQUAL "0")
      set(_detail "muhtari-child-nonzero-timeout-or-cancelled")
    elseif(NOT _stage_present OR NOT _fixture_stage_present
       OR NOT _refusal_stage_present OR NOT _boundaries_stage_present
       OR NOT _oracle_stage_present OR NOT _elapsed MATCHES "^[0-9]+$"
       OR NOT _refusal_elapsed MATCHES "^[0-9]+$"
       OR NOT _boundaries_elapsed MATCHES "^[0-9]+$"
       OR NOT _oracle_elapsed MATCHES "^[0-9]+$")
      set(_detail "muhtari-stage-or-child-cost-missing")
    elseif(NOT _version_present OR NOT _fixture_marker_present
       OR NOT (_fixture_hash_length EQUAL 71)
       OR NOT (_fixture_bytes STREQUAL "16512")
       OR _fixture_generator STREQUAL "")
      set(_detail "muhtari-fixture-or-package-version-missing")
    elseif(_core_hashes LESS 3 OR NOT (_hash_length EQUAL 71)
       OR NOT (_plain_hash_length EQUAL 71)
       OR NOT (_refusal_hash_length EQUAL 71)
       OR NOT (_boundaries_hash_length EQUAL 71)
       OR NOT (_oracle_hash_length EQUAL 71)
       OR NOT (_libfuturo_archive_hash_length EQUAL 64)
       OR NOT (_nesturbator_archive_hash_length EQUAL 64)
       OR NOT (_muhtari_archive_hash_length EQUAL 64))
      set(_detail "muhtari-session-artifact-identity-missing")
    elseif(NOT _refusal STREQUAL "passed" OR NOT _boundaries STREQUAL "passed"
       OR NOT _oracle_control STREQUAL "passed")
      set(_detail "muhtari-required-refusal-boundary-or-control-proof-missing")
    else()
      set(_detail "muhtari-normal-link-or-marker-incomplete")
    endif()
  elseif(consumer_name STREQUAL "installed_muhtari_save_restart")
    consumer_report_value("${report}" "muhtari_dependency_commit" _source_pin)
    consumer_report_value("${report}" "muhtari-save-fixture-source-commit" _fixture_source)
    consumer_report_value("${report}" "muhtari-save-fixture-license" _fixture_license)
    consumer_report_value("${report}" "muhtari-save-fixture-bytes" _fixture_bytes)
    consumer_report_value("${report}" "muhtari-save-fixture-sha256" _fixture_hash)
    consumer_report_value("${report}" "muhtari-save-restart" _save_result)
    consumer_report_value("${report}" "muhtari-save-writer" _writer)
    consumer_report_value("${report}" "muhtari-save-writer-exit" _writer_exit)
    consumer_report_value("${report}" "muhtari-save-writer-elapsed-seconds" _writer_elapsed)
    consumer_report_value("${report}" "muhtari-save-writer-marker" _writer_marker)
    consumer_report_value("${report}" "muhtari-save-fresh-restorer" _restorer)
    consumer_report_value("${report}" "muhtari-save-restorer-exit" _restorer_exit)
    consumer_report_value("${report}" "muhtari-save-restorer-elapsed-seconds" _restorer_elapsed)
    consumer_report_value("${report}" "muhtari-save-restorer-marker" _restorer_marker)
    consumer_report_value("${report}" "muhtari-save-rejections-marker" _rejection_marker)
    consumer_report_value("${report}" "muhtari-save-failed-update" _failure)
    consumer_report_value("${report}" "muhtari-save-failed-update-exit" _failure_exit)
    consumer_report_value("${report}" "muhtari-save-failed-update-elapsed-seconds" _failure_elapsed)
    consumer_report_value("${report}" "muhtari-save-failure-marker" _failure_marker)
    consumer_report_value("${report}" "muhtari-save-recovery" _recovery)
    consumer_report_value("${report}" "muhtari-save-recovery-exit" _recovery_exit)
    consumer_report_value("${report}" "muhtari-save-recovery-elapsed-seconds" _recovery_elapsed)
    consumer_report_value("${report}" "muhtari-save-recovery-marker" _recovery_marker)
    consumer_report_value("${report}" "muhtari-save-executable-sha256" _executable_hash)
    consumer_report_value("${report}" "muhtari-save-libfuturo-archive-sha256" _libfuturo_hash)
    consumer_report_value("${report}" "muhtari-save-core-archive-sha256" _core_hash)
    consumer_report_value("${report}" "muhtari-save-oracle-negative-control" _oracle_control)
    consumer_report_value("${report}" "muhtari-save-oracle-negative-control-exit" _oracle_exit)
    consumer_report_value("${report}" "muhtari-save-oracle-negative-control-elapsed-seconds" _oracle_elapsed)
    consumer_report_value("${report}" "muhtari-save-oracle-negative-control-executable-sha256" _oracle_executable_hash)
    consumer_report_value("${report}" "muhtari-save-oracle-negative-control-marker" _oracle_marker)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-save-writer checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _writer_stage)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-save-fresh-restorer checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _restorer_stage)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-save-failed-update checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _failure_stage)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-save-recovery checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _recovery_stage)
    consumer_report_has_line("${report}"
      "isolation_stage=muhtari-save-oracle-negative-control checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed"
      _oracle_stage)
    set(_writer_marker_expected
      "muhtari_save_writer: source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d fixture=4642ded6d026f456acf798a43efb081b76987018@10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4 license=MIT extent=34816 progress=1/1 committed=rename-readback generation=core-token-only")
    set(_restorer_marker_expected
      "muhtari_save_restorer: source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d fixture=4642ded6d026f456acf798a43efb081b76987018@10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4 configuration=muhtari-ntsc-battery-diagnostic media=muhtari-battery-v1 extent=34816 import=before-guest-work restored=1/1 continuation=2/2 result=pass")
    set(_rejection_marker_expected
      "muhtari_save_rejections: cases=10 invalid-imports=0 unchanged-live-span=34816 valid-import=before-guest-work result=pass")
    set(_failure_marker_expected
      "muhtari_save_failure_writer: prefix-write=failed-before-rename committed-file=previous-exact host-ack=previous-exact previous=1/1 attempted=2/2 generation-ack=preserved stage-cleanup=pass result=pass")
    set(_recovery_marker_expected
      "muhtari_save_recovery: prior-commit=1/1 recovered=1/1 continuation=2/2 process=fresh result=pass")
    set(_oracle_marker_expected
      "muhtari_save_oracle_negative_control: detected expected full-span mismatch normal-exit=0 wrong-exit=1")
    set(_writer_marker_present FALSE)
    set(_restorer_marker_present FALSE)
    set(_rejection_marker_present FALSE)
    set(_failure_marker_present FALSE)
    set(_recovery_marker_present FALSE)
    set(_oracle_marker_present FALSE)
    if(_writer_marker STREQUAL _writer_marker_expected)
      set(_writer_marker_present TRUE)
    endif()
    if(_restorer_marker STREQUAL _restorer_marker_expected)
      set(_restorer_marker_present TRUE)
    endif()
    if(_rejection_marker STREQUAL _rejection_marker_expected)
      set(_rejection_marker_present TRUE)
    endif()
    if(_failure_marker STREQUAL _failure_marker_expected)
      set(_failure_marker_present TRUE)
    endif()
    if(_recovery_marker STREQUAL _recovery_marker_expected)
      set(_recovery_marker_present TRUE)
    endif()
    if(_oracle_marker STREQUAL _oracle_marker_expected)
      set(_oracle_marker_present TRUE)
    endif()
    set(_installed_libfuturo_hash "")
    set(_installed_muhtari_hash "")
    string(REPLACE "\r" "" _report_lines "${report}")
    string(REPLACE "\n" ";" _report_lines "${_report_lines}")
    foreach(_line IN LISTS _report_lines)
      if(_line MATCHES "^installed_file_sha256=lib/liblibfuturo[.]a sha256:([0-9a-f]+)$")
        set(_installed_libfuturo_hash "${CMAKE_MATCH_1}")
      elseif(_line MATCHES "^installed_file_sha256=lib/libmuhtari[.]a sha256:([0-9a-f]+)$")
        set(_installed_muhtari_hash "${CMAKE_MATCH_1}")
      endif()
    endforeach()
    string(LENGTH "${_fixture_hash}" _fixture_hash_length)
    string(LENGTH "${_executable_hash}" _executable_hash_length)
    string(LENGTH "${_libfuturo_hash}" _libfuturo_hash_length)
    string(LENGTH "${_core_hash}" _core_hash_length)
    string(LENGTH "${_installed_libfuturo_hash}" _installed_libfuturo_hash_length)
    string(LENGTH "${_installed_muhtari_hash}" _installed_muhtari_hash_length)
    if(_source_pin STREQUAL "d5fd241e3f4d701d73867cc2e465c56a6fe6793d"
       AND _fixture_source STREQUAL "4642ded6d026f456acf798a43efb081b76987018"
       AND _fixture_license STREQUAL "MIT" AND _fixture_bytes STREQUAL "16512"
       AND _fixture_hash STREQUAL "sha256:10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4"
       AND _save_result STREQUAL "writer,committed-fresh-restorer,failed-update,fresh-recovery result=pass"
       AND _writer STREQUAL "passed" AND _writer_exit STREQUAL "0"
       AND _writer_elapsed MATCHES "^[0-9]+$" AND _writer_marker_present
       AND _restorer STREQUAL "passed" AND _restorer_exit STREQUAL "0"
       AND _restorer_elapsed MATCHES "^[0-9]+$" AND _restorer_marker_present
       AND _rejection_marker_present
       AND _failure STREQUAL "passed" AND _failure_exit STREQUAL "0"
       AND _failure_elapsed MATCHES "^[0-9]+$" AND _failure_marker_present
       AND _recovery STREQUAL "passed" AND _recovery_exit STREQUAL "0"
       AND _recovery_elapsed MATCHES "^[0-9]+$" AND _recovery_marker_present
       AND _oracle_control STREQUAL "passed" AND _oracle_exit STREQUAL "0"
       AND _oracle_elapsed MATCHES "^[0-9]+$" AND _oracle_marker_present
       AND _oracle_executable_hash STREQUAL _executable_hash
       AND _writer_stage AND _restorer_stage AND _failure_stage AND _recovery_stage
       AND _oracle_stage
       AND _executable_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _executable_hash_length EQUAL 71
       AND _libfuturo_hash MATCHES "^sha256:[0-9a-f]+$"
       AND _libfuturo_hash_length EQUAL 71
       AND _core_hash MATCHES "^sha256:[0-9a-f]+$" AND _core_hash_length EQUAL 71
       AND _installed_libfuturo_hash_length EQUAL 64
       AND _installed_muhtari_hash_length EQUAL 64
       AND _libfuturo_hash STREQUAL "sha256:${_installed_libfuturo_hash}"
       AND _core_hash STREQUAL "sha256:${_installed_muhtari_hash}"
       AND (_format STREQUAL "libfuturo-relocation-save-restart-v1"
         OR _format STREQUAL "libfuturo-relocation-muhtari-save-restart-v1"))
      set(_proof TRUE)
      set(_detail "muhtari-save-source-fixture-four-stages-installed-identities-complete")
    elseif(NOT _source_pin STREQUAL "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")
      set(_detail "muhtari-save-source-pin-missing-or-wrong")
    elseif(NOT _writer_exit STREQUAL "0" OR NOT _restorer_exit STREQUAL "0"
       OR NOT _failure_exit STREQUAL "0" OR NOT _recovery_exit STREQUAL "0"
       OR NOT _oracle_exit STREQUAL "0")
      set(_detail "muhtari-save-child-nonzero-timeout-or-cancelled")
    elseif(NOT _writer_stage OR NOT _restorer_stage OR NOT _failure_stage
       OR NOT _recovery_stage OR NOT _writer_marker_present
       OR NOT _restorer_marker_present OR NOT _rejection_marker_present
       OR NOT _failure_marker_present OR NOT _recovery_marker_present
       OR NOT _oracle_stage OR NOT _oracle_marker_present)
      set(_detail "muhtari-save-stage-or-marker-incomplete")
    elseif(NOT _executable_hash_length EQUAL 71
       OR NOT _libfuturo_hash_length EQUAL 71 OR NOT _core_hash_length EQUAL 71
       OR NOT _installed_libfuturo_hash_length EQUAL 64
       OR NOT _installed_muhtari_hash_length EQUAL 64)
      set(_detail "muhtari-save-installed-artifact-identity-missing")
    else()
      set(_detail "muhtari-save-fixture-or-child-proof-incomplete")
    endif()
  elseif(consumer_name STREQUAL "installed_macos_host")
    if(DEFINED MACOS_HOST_ARTIFACT_ROOT)
      macos_host_report_proof("${report}" "${MACOS_HOST_ARTIFACT_ROOT}"
        _proof _detail)
    else()
      set(_proof FALSE)
      set(_detail "host-evidence-artifact-root-missing")
    endif()
  else()
    set(_detail "unknown-consumer-name")
  endif()
  set("${output_proof}" "${_proof}" PARENT_SCOPE)
  set("${output_detail}" "${_detail}" PARENT_SCOPE)
endfunction()

function(assert_consumer_control name consumer_name report expected)
  consumer_report_proof("${consumer_name}" "${report}" _proof _detail)
  if(expected STREQUAL "accept" AND NOT _proof)
    message(FATAL_ERROR "consumer-result control '${name}' was unexpectedly rejected")
  elseif(expected STREQUAL "reject" AND _proof)
    message(FATAL_ERROR "consumer-result control '${name}' was unexpectedly accepted")
  endif()
endfunction()

if(RESULT_CASES STREQUAL "all")
  assert_control(baseline required passed TRUE TRUE TRUE TRUE TRUE accept)
  assert_control(missing_registration required missing FALSE FALSE FALSE FALSE FALSE reject)
  assert_control(missing_report required passed TRUE TRUE TRUE TRUE FALSE reject)
  assert_control(disabled required skipped TRUE FALSE FALSE FALSE TRUE reject)
  assert_control(failure required failed TRUE TRUE TRUE FALSE TRUE reject)
  assert_control(skip required skipped TRUE TRUE TRUE FALSE TRUE reject)
  assert_control(cancellation required cancelled TRUE TRUE FALSE FALSE TRUE reject)
  assert_control(evidence_free required passed TRUE TRUE TRUE FALSE TRUE reject)
  assert_control(advisory_pass advisory passed TRUE TRUE TRUE TRUE TRUE accept)
  assert_control(advisory_failure advisory failed TRUE TRUE TRUE FALSE TRUE accept)
  assert_control(unsupported_missing unsupported missing FALSE FALSE FALSE FALSE FALSE accept)
  set(MACOS_HOST_ARTIFACT_ROOT
    "${CMAKE_CURRENT_BINARY_DIR}/macos-host-evidence-controls")
  macos_host_run_controls()
  set(_save_consumer_report
    "format=libfuturo-relocation-save-restart-v1\nsave-restart=writer,committed-fresh-restorer,failed-update,fresh-restorer result=pass\n")
  set(_load_consumer_report
    "${_save_consumer_report}load-refusal=passed\nload-refusal-exit=0\nload-refusal-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nload-refusal-elapsed-seconds=4\nisolation_stage=load-refusal checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\ninstalled_file_sha256=lib/liblibfuturo.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\ninstalled_file_sha256=lib/libnesturbator.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n")
  assert_consumer_control(save_restart_row installed_consumer_save_restart
    "${_save_consumer_report}" accept)
  assert_consumer_control(load_complete installed_consumer_load_refusal
    "${_load_consumer_report}" accept)
  assert_consumer_control(load_missing_marker installed_consumer_load_refusal
    "${_save_consumer_report}" reject)
  assert_consumer_control(load_nonzero_child installed_consumer_load_refusal
    "${_load_consumer_report}load-refusal-exit=8\n" reject)
  assert_consumer_control(load_timeout installed_consumer_load_refusal
    "${_load_consumer_report}load-refusal=timed-out\nload-refusal-exit=124\n" reject)
  assert_consumer_control(load_cancelled installed_consumer_load_refusal
    "${_load_consumer_report}load-refusal=cancelled\nload-refusal-exit=143\n" reject)
  assert_consumer_control(save_only_is_not_load installed_consumer_load_refusal
    "${_save_consumer_report}" reject)
  assert_consumer_control(complete_save_row installed_consumer_save_restart
    "${_load_consumer_report}" accept)
  assert_consumer_control(unknown_consumer unknown_required_consumer
    "${_load_consumer_report}" reject)
  set(_muhtari_consumer_report
    "format=libfuturo-relocation-muhtari-session-v1\nmuhtari-session=passed\nmuhtari-session-exit=0\nmuhtari-session-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nmuhtari-session-elapsed-seconds=4\nmuhtari-session-marker=muhtari_session: source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d profile=muhtari-ntsc-v1 fixture=owned-a78-linear-16k ports=two first_samples=54 steady_samples=801 raw_video=INDEX8 non_silent_audio=pass result=pass\nmuhtari-load-refusal=passed\nmuhtari-load-refusal-exit=0\nmuhtari-load-refusal-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nmuhtari-load-refusal-elapsed-seconds=4\nmuhtari-load-refusal-marker=cases:8 histories:loaded,unloaded continuation:3 allocation-ordinals:measured default-reset:pass\nmuhtari-frame-boundaries=passed\nmuhtari-frame-boundaries-exit=0\nmuhtari-frame-boundaries-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nmuhtari-frame-boundaries-elapsed-seconds=4\nmuhtari-frame-boundaries-marker=muhtari_frame_boundaries: rejected=14 unsupported-input-bits=6 stride=319,320,321 video-extent=minus-one,exact,plus-one stride-overflow=multiply,add audio-capacity=800,801,802 zero-work=noop result=pass\nmuhtari-oracle-negative-control=passed\nmuhtari-oracle-negative-control-exit=0\nmuhtari-oracle-negative-control-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nmuhtari-oracle-negative-control-elapsed-seconds=4\nmuhtari-oracle-negative-control-marker=muhtari_oracle_negative_control: detected expected indexed mismatch normal-exit=0 wrong-exit=1\nmuhtari_plain_link=no-sanitizer-runtime-required:pass\nmuhtari_plain_executable_sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nmuhtari-fixture-bytes=16512\nmuhtari-fixture-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nmuhtari-fixture-provenance=project-authored-C-generator license=Apache-2.0 output=build-only\nmuhtari-fixture-generator=C17 Apple clang version 21.0.0\nisolation_stage=muhtari-session checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\nisolation_stage=muhtari-fixture-generation checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\nisolation_stage=muhtari-load-refusal checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\nisolation_stage=muhtari-frame-boundaries checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\nisolation_stage=muhtari-oracle-negative-control checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\nsuccess-marker=muhtari_installed_consumer\nmuhtari-version=0.10.0\nmuhtari-fixture-generation: checked=16512 source=project-authored-C-generator license=Apache-2.0 output=build-only result=pass\ninstalled_file_sha256=lib/liblibfuturo.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\ninstalled_file_sha256=lib/libnesturbator.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\ninstalled_file_sha256=lib/libmuhtari.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n")
  assert_consumer_control(muhtari_complete installed_muhtari_session
    "${_muhtari_consumer_report}" accept)
  assert_consumer_control(muhtari_missing_marker installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-session-marker=corrupt\n" reject)
  assert_consumer_control(muhtari_nonzero_child installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-session-exit=8\n" reject)
  assert_consumer_control(muhtari_missing_normal_link installed_muhtari_session
    "${_muhtari_consumer_report}muhtari_plain_link=missing\n" reject)
  assert_consumer_control(muhtari_legacy_only installed_muhtari_session
    "${_save_consumer_report}" reject)
  assert_consumer_control(muhtari_missing_normal installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-session=missing\n" reject)
  assert_consumer_control(muhtari_missing_refusal installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-load-refusal=missing\n" reject)
  assert_consumer_control(muhtari_missing_boundaries installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-frame-boundaries=missing\n" reject)
  assert_consumer_control(muhtari_missing_oracle_control installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-oracle-negative-control=missing\n" reject)
  string(REPLACE
    "installed_file_sha256=lib/libmuhtari.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    "" _muhtari_without_archive "${_muhtari_consumer_report}")
  assert_consumer_control(muhtari_missing_archive_identity installed_muhtari_session
    "${_muhtari_without_archive}" reject)
  assert_consumer_control(muhtari_nonzero_boundary_child installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-frame-boundaries-exit=8\n" reject)
  assert_consumer_control(muhtari_timeout_boundary_child installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-frame-boundaries=timed-out\nmuhtari-frame-boundaries-exit=124\n" reject)
  assert_consumer_control(muhtari_cancelled_boundary_child installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-frame-boundaries=cancelled\nmuhtari-frame-boundaries-exit=143\n" reject)
  assert_consumer_control(muhtari_unexpected_unsupported installed_muhtari_session
    "${_muhtari_consumer_report}muhtari-frame-boundaries=unsupported\n" reject)
  set(_muhtari_save_report
    "format=libfuturo-relocation-save-restart-v1\nmuhtari_dependency_commit=d5fd241e3f4d701d73867cc2e465c56a6fe6793d\nmuhtari-save-fixture-source-commit=4642ded6d026f456acf798a43efb081b76987018\nmuhtari-save-fixture-license=MIT\nmuhtari-save-fixture-bytes=16512\nmuhtari-save-fixture-sha256=sha256:10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4\nmuhtari-save-writer=passed\nmuhtari-save-writer-exit=0\nmuhtari-save-writer-elapsed-seconds=2\nmuhtari-save-writer-marker=muhtari_save_writer: source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d fixture=4642ded6d026f456acf798a43efb081b76987018@10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4 license=MIT extent=34816 progress=1/1 committed=rename-readback generation=core-token-only\nmuhtari-save-fresh-restorer=passed\nmuhtari-save-restorer-exit=0\nmuhtari-save-restorer-elapsed-seconds=3\nmuhtari-save-restorer-marker=muhtari_save_restorer: source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d fixture=4642ded6d026f456acf798a43efb081b76987018@10f5bc279d8147b3348e102ca9f7e4dc496dd31b5099adb2ef64320e987fb4d4 configuration=muhtari-ntsc-battery-diagnostic media=muhtari-battery-v1 extent=34816 import=before-guest-work restored=1/1 continuation=2/2 result=pass\nmuhtari-save-rejections-marker=muhtari_save_rejections: cases=10 invalid-imports=0 unchanged-live-span=34816 valid-import=before-guest-work result=pass\nmuhtari-save-failed-update=passed\nmuhtari-save-failed-update-exit=0\nmuhtari-save-failed-update-elapsed-seconds=4\nmuhtari-save-failure-marker=muhtari_save_failure_writer: prefix-write=failed-before-rename committed-file=previous-exact host-ack=previous-exact previous=1/1 attempted=2/2 generation-ack=preserved stage-cleanup=pass result=pass\nmuhtari-save-recovery=passed\nmuhtari-save-recovery-exit=0\nmuhtari-save-recovery-elapsed-seconds=5\nmuhtari-save-recovery-marker=muhtari_save_recovery: prior-commit=1/1 recovered=1/1 continuation=2/2 process=fresh result=pass\nmuhtari-save-restart=writer,committed-fresh-restorer,failed-update,fresh-recovery result=pass\nmuhtari-save-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nmuhtari-save-libfuturo-archive-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nmuhtari-save-core-archive-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nisolation_stage=muhtari-save-writer checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\nisolation_stage=muhtari-save-fresh-restorer checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\nisolation_stage=muhtari-save-failed-update checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\nisolation_stage=muhtari-save-recovery checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\ninstalled_file_sha256=lib/liblibfuturo.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\ninstalled_file_sha256=lib/libmuhtari.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n")
  string(APPEND _muhtari_save_report
    "muhtari-save-oracle-negative-control=passed\nmuhtari-save-oracle-negative-control-exit=0\nmuhtari-save-oracle-negative-control-elapsed-seconds=3\nmuhtari-save-oracle-negative-control-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nmuhtari-save-oracle-negative-control-marker=muhtari_save_oracle_negative_control: detected expected full-span mismatch normal-exit=0 wrong-exit=1\nisolation_stage=muhtari-save-oracle-negative-control checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\n")
  assert_consumer_control(muhtari_save_complete installed_muhtari_save_restart
    "${_muhtari_save_report}" accept)
  assert_consumer_control(muhtari_save_missing_marker installed_muhtari_save_restart
    "${_muhtari_save_report}muhtari-save-recovery-marker=missing\n" reject)
  assert_consumer_control(muhtari_save_wrong_source_pin installed_muhtari_save_restart
    "${_muhtari_save_report}muhtari_dependency_commit=wrong\n" reject)
  string(REPLACE
    "installed_file_sha256=lib/libmuhtari.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    "" _muhtari_save_without_archive "${_muhtari_save_report}")
  assert_consumer_control(muhtari_save_missing_archive_identity
    installed_muhtari_save_restart "${_muhtari_save_without_archive}" reject)
  string(REPLACE
    "muhtari-save-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    "" _muhtari_save_without_executable "${_muhtari_save_report}")
  assert_consumer_control(muhtari_save_missing_executable_identity
    installed_muhtari_save_restart "${_muhtari_save_without_executable}" reject)
  assert_consumer_control(muhtari_save_missing_oracle_control
    installed_muhtari_save_restart
    "${_muhtari_save_report}muhtari-save-oracle-negative-control=missing\n" reject)
  assert_consumer_control(muhtari_save_wrong_oracle_marker
    installed_muhtari_save_restart
    "${_muhtari_save_report}muhtari-save-oracle-negative-control-marker=wrong\n" reject)
  assert_consumer_control(muhtari_save_oracle_nonzero_child
    installed_muhtari_save_restart
    "${_muhtari_save_report}muhtari-save-oracle-negative-control-exit=143\n" reject)
  assert_consumer_control(muhtari_save_nonzero_child installed_muhtari_save_restart
    "${_muhtari_save_report}muhtari-save-failed-update-exit=8\n" reject)
  assert_consumer_control(muhtari_save_cancelled_child installed_muhtari_save_restart
    "${_muhtari_save_report}muhtari-save-recovery=cancelled\nmuhtari-save-recovery-exit=143\n" reject)
  set(_snapshot_consumer_report
    "format=libfuturo-relocation-save-restart-v1\nsource_commit=0123456789abcdef0123456789abcdef01234567\ndependency_commit=2338608ab184f040620a30d17756f5e06a42d4e3\nconsumer_executable_sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nsnapshot-source-commit=0123456789abcdef0123456789abcdef01234567\nsnapshot-core-source-revision=2338608ab184f040620a30d17756f5e06a42d4e3\nsnapshot-profile=nesturbator-ntsc-v1\nsnapshot-effective-configuration=nesturbator-default\nsnapshot-fixture=generated-battery-free-nrom-v1 bytes=24592\nsnapshot-route=Darwin/arm64 moved-prefix-only\nsnapshot-child-exit=0\nsnapshot-result-marker=source:2338608ab184f040620a30d17756f5e06a42d4e3 profile:nesturbator-ntsc-v1 configuration:nesturbator-default fixture:generated-battery-free-nrom-v1 child-exit:0 result:pass\nsnapshot-consumer-marker=nesturbator_snapshot_installed_consumer: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 configuration=nesturbator-default fixture=generated-battery-free-nrom-v1 replay=frame3,ticks2144304,av-literal refusals=5,continuation-preserved result=pass\nsnapshot-relocated-libfuturo-archive-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nsnapshot-relocated-core-archive-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nsnapshot-consumer-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nisolation_stage=installed-snapshot checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\ninstalled_file_sha256=lib/liblibfuturo.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\ninstalled_file_sha256=lib/libnesturbator.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n")
  assert_consumer_control(snapshot_complete installed_consumer_snapshot
    "${_snapshot_consumer_report}" accept)
  assert_consumer_control(snapshot_missing_marker installed_consumer_snapshot
    "${_snapshot_consumer_report}snapshot-result-marker=missing\n" reject)
  assert_consumer_control(snapshot_wrong_core_pin installed_consumer_snapshot
    "${_snapshot_consumer_report}dependency_commit=wrong\n" reject)
  assert_consumer_control(snapshot_wrong_profile installed_consumer_snapshot
    "${_snapshot_consumer_report}snapshot-profile=wrong\n" reject)
  assert_consumer_control(snapshot_wrong_configuration installed_consumer_snapshot
    "${_snapshot_consumer_report}snapshot-effective-configuration=wrong\n" reject)
  assert_consumer_control(snapshot_wrong_fixture installed_consumer_snapshot
    "${_snapshot_consumer_report}snapshot-fixture=wrong\n" reject)
  assert_consumer_control(snapshot_wrong_format installed_consumer_snapshot
    "${_snapshot_consumer_report}format=wrong\n" reject)
  string(REPLACE
    "isolation_stage=installed-snapshot checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\n"
    "" _snapshot_without_stage "${_snapshot_consumer_report}")
  assert_consumer_control(snapshot_missing_stage installed_consumer_snapshot
    "${_snapshot_without_stage}" reject)
  string(REPLACE
    "installed_file_sha256=lib/liblibfuturo.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    "" _snapshot_without_libfuturo "${_snapshot_consumer_report}")
  assert_consumer_control(snapshot_missing_archive_identity
    installed_consumer_snapshot "${_snapshot_without_libfuturo}" reject)
  string(REPLACE
    "installed_file_sha256=lib/libnesturbator.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    "" _snapshot_without_core "${_snapshot_consumer_report}")
  assert_consumer_control(snapshot_missing_core_identity
    installed_consumer_snapshot "${_snapshot_without_core}" reject)
  string(REPLACE
    "snapshot-consumer-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    "" _snapshot_without_executable "${_snapshot_consumer_report}")
  assert_consumer_control(snapshot_missing_executable_identity
    installed_consumer_snapshot "${_snapshot_without_executable}" reject)
  string(REPLACE
    "snapshot-relocated-libfuturo-archive-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    "snapshot-relocated-libfuturo-archive-sha256=sha256:fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210\n"
    _snapshot_wrong_libfuturo_identity "${_snapshot_consumer_report}")
  assert_consumer_control(snapshot_wrong_libfuturo_identity
    installed_consumer_snapshot "${_snapshot_wrong_libfuturo_identity}" reject)
  string(REPLACE
    "snapshot-relocated-core-archive-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    "snapshot-relocated-core-archive-sha256=sha256:fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210\n"
    _snapshot_wrong_core_identity "${_snapshot_consumer_report}")
  assert_consumer_control(snapshot_wrong_core_identity
    installed_consumer_snapshot "${_snapshot_wrong_core_identity}" reject)
  string(REPLACE
    "snapshot-consumer-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    "snapshot-consumer-executable-sha256=sha256:fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210\n"
    _snapshot_wrong_executable_identity "${_snapshot_consumer_report}")
  assert_consumer_control(snapshot_wrong_executable_identity
    installed_consumer_snapshot "${_snapshot_wrong_executable_identity}" reject)
  assert_consumer_control(snapshot_nonzero_child installed_consumer_snapshot
    "${_snapshot_consumer_report}snapshot-child-exit=8\n" reject)
  assert_consumer_control(snapshot_timeout_child installed_consumer_snapshot
    "${_snapshot_consumer_report}snapshot-child-exit=124\n" reject)
  assert_consumer_control(snapshot_cancelled_child installed_consumer_snapshot
    "${_snapshot_consumer_report}snapshot-child-exit=143\n" reject)
  assert_control(battery_missing_registration required passed
    FALSE FALSE FALSE FALSE FALSE reject)
  assert_control(battery_missing_report required passed
    TRUE TRUE TRUE FALSE FALSE reject)
  set(_battery_consumer_report
    "format=libfuturo-relocation-save-restart-v1\nsource_commit=0123456789abcdef0123456789abcdef01234567\ndependency_commit=2338608ab184f040620a30d17756f5e06a42d4e3\nconsumer_executable_sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nbattery-snapshot-source-commit=0123456789abcdef0123456789abcdef01234567\nbattery-snapshot-source-worktree=dirty\nbattery-snapshot-source-worktree-fingerprint=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nbattery-snapshot-core-release=v0.1.12\nbattery-snapshot-core-source-revision=2338608ab184f040620a30d17756f5e06a42d4e3\nbattery-snapshot-profile=nesturbator-ntsc-v1\nbattery-snapshot-effective-configuration=nesturbator-default\nbattery-snapshot-fixture=generated-battery-mmc1-v1\nbattery-snapshot-fixture-bytes=40976\nbattery-snapshot-fixture-sha256=sha256:2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9\nbattery-snapshot-route=Darwin/arm64 moved-prefix-only\nbattery-snapshot-build-id=nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3\nbattery-snapshot-api-revision=1\nbattery-snapshot-behavior-revision=9\nbattery-snapshot-state-format-version=3\nbattery-snapshot-test-inventory=exact\nbattery-snapshot-result=passed\nbattery-snapshot-stage-exit=0\nbattery-snapshot-stage-elapsed-seconds=1\nbattery-snapshot-recovery-status=passed\nbattery-snapshot-recovery-exit=0\nbattery-snapshot-recovery-marker=nesturbator_battery_snapshot: route=installed source=2338608ab184f040620a30d17756f5e06a42d4e3 release=v0.1.12 build=nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 api=1 behavior=9 state-format=3 configuration=nesturbator-default fixture=generated-battery-mmc1-v1 bytes=40976 sha256=2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9 media=full-span-8192,restored-literal capture=2 newer=3 restored=2 replay=frame3,ticks2144280,rgb5a5a5a,audio799 generation=changed-once,identical-unchanged refusal-vector=continuation,media,generation,selected-save,ack foreign=altered-mmc1,mmc3-refused failed-replacement=prior-commit-and-ack-preserved recovery=prior-exact,restored-selected,reopened-exact result=pass\nbattery-snapshot-oracle-control-status=passed\nbattery-snapshot-oracle-control-exit=0\nbattery-snapshot-oracle-control-marker=nesturbator_battery_snapshot_oracle_control: route=installed progress,video,audio,media=rejected result=pass\nbattery-snapshot-relocated-libfuturo-archive-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nbattery-snapshot-relocated-core-archive-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nbattery-snapshot-consumer-executable-sha256=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\nisolation_stage=installed-battery-snapshot checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\ninstalled_file_sha256=lib/liblibfuturo.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\ninstalled_file_sha256=lib/libnesturbator.a sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n")
  string(REPLACE
    "source_commit=0123456789abcdef0123456789abcdef01234567\n"
    "source_commit=0123456789abcdef0123456789abcdef01234567\nsource_worktree_fingerprint=sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef\n"
    _battery_consumer_report "${_battery_consumer_report}")
  assert_consumer_control(battery_complete installed_consumer_battery_snapshot
    "${_battery_consumer_report}" accept)
  foreach(_key IN ITEMS battery-snapshot-result)
    string(REGEX REPLACE "${_key}=[^\n]*\n" "" _battery_without_result
      "${_battery_consumer_report}")
    assert_consumer_control(battery_missing_${_key}
      installed_consumer_battery_snapshot "${_battery_without_result}" reject)
  endforeach()
  macro(assert_battery_field_rejected name key old_value new_value)
    string(REPLACE "${key}=${old_value}\n" "${key}=${new_value}\n"
      _battery_mutated_report "${_battery_consumer_report}")
    assert_consumer_control(${name} installed_consumer_battery_snapshot
      "${_battery_mutated_report}" reject)
  endmacro()
  assert_battery_field_rejected(battery_wrong_core_pin dependency_commit
    2338608ab184f040620a30d17756f5e06a42d4e3 wrong)
  assert_battery_field_rejected(battery_wrong_release battery-snapshot-core-release
    v0.1.12 v0.1.11)
  assert_battery_field_rejected(battery_wrong_profile battery-snapshot-profile
    nesturbator-ntsc-v1 wrong-profile)
  assert_battery_field_rejected(battery_wrong_configuration
    battery-snapshot-effective-configuration nesturbator-default wrong-config)
  assert_battery_field_rejected(battery_wrong_fixture battery-snapshot-fixture
    generated-battery-mmc1-v1 wrong-fixture)
  assert_battery_field_rejected(battery_wrong_fixture_digest
    battery-snapshot-fixture-sha256
    sha256:2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9
    sha256:1282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9)
  assert_battery_field_rejected(battery_wrong_fixture_extent
    battery-snapshot-fixture-bytes 40976 40975)
  assert_battery_field_rejected(battery_wrong_target battery-snapshot-route
    "Darwin/arm64 moved-prefix-only" "Linux/x86_64 build-prefix")
  assert_battery_field_rejected(battery_wrong_state_format
    battery-snapshot-state-format-version 3 6)
  assert_battery_field_rejected(battery_wrong_api_revision
    battery-snapshot-api-revision 1 2)
  assert_battery_field_rejected(battery_wrong_behavior_revision
    battery-snapshot-behavior-revision 9 10)
  assert_battery_field_rejected(battery_wrong_build_id battery-snapshot-build-id
    nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3 wrong-build)
  assert_battery_field_rejected(battery_wrong_source_commit source_commit
    0123456789abcdef0123456789abcdef01234567 1123456789abcdef0123456789abcdef01234567)
  assert_battery_field_rejected(battery_wrong_source_fingerprint
    battery-snapshot-source-worktree-fingerprint
    sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
    sha256:1123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef)
  assert_battery_field_rejected(battery_wrong_libfuturo_hash
    battery-snapshot-relocated-libfuturo-archive-sha256
    sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
    sha256:1123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef)
  assert_battery_field_rejected(battery_wrong_core_hash
    battery-snapshot-relocated-core-archive-sha256
    sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
    sha256:1123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef)
  assert_battery_field_rejected(battery_wrong_executable_hash
    battery-snapshot-consumer-executable-sha256
    sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
    sha256:1123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef)
  foreach(_key IN ITEMS battery-snapshot-relocated-libfuturo-archive-sha256
      battery-snapshot-relocated-core-archive-sha256
      battery-snapshot-consumer-executable-sha256 consumer_executable_sha256)
    string(REGEX REPLACE "${_key}=[^\n]*\n" "" _battery_without_hash
      "${_battery_consumer_report}")
    assert_consumer_control(battery_missing_${_key}
      installed_consumer_battery_snapshot "${_battery_without_hash}" reject)
  endforeach()
  foreach(_archive IN ITEMS lib/liblibfuturo.a lib/libnesturbator.a)
    string(REGEX REPLACE "installed_file_sha256=${_archive} sha256:[^\n]*\n" ""
      _battery_without_installed_archive "${_battery_consumer_report}")
    assert_consumer_control(battery_missing_${_archive}_installed_record
      installed_consumer_battery_snapshot "${_battery_without_installed_archive}" reject)
  endforeach()
  string(REPLACE
    "isolation_stage=installed-battery-snapshot checked_paths=checkout,build,staging availability=unavailable,unavailable,unavailable result=passed\n"
    "" _battery_without_stage "${_battery_consumer_report}")
  assert_consumer_control(battery_missing_stage installed_consumer_battery_snapshot
    "${_battery_without_stage}" reject)
  macro(assert_battery_marker_fragment_rejected name old_fragment new_fragment)
    string(REPLACE "${old_fragment}" "${new_fragment}"
      _battery_mutated_marker_report "${_battery_consumer_report}")
    assert_consumer_control(${name} installed_consumer_battery_snapshot
      "${_battery_mutated_marker_report}" reject)
  endmacro()
  assert_battery_marker_fragment_rejected(battery_wrong_replay_literal
    "replay=frame3,ticks2144280,rgb5a5a5a,audio799"
    "replay=frame4,ticks2144280,rgb5a5a5a,audio799")
  assert_battery_marker_fragment_rejected(battery_wrong_full_media_literal
    "media=full-span-8192,restored-literal" "media=extent-only")
  assert_battery_marker_fragment_rejected(battery_wrong_generation_delta
    "generation=changed-once,identical-unchanged" "generation=unchanged")
  assert_battery_marker_fragment_rejected(battery_wrong_refusal_vector
    "refusal-vector=continuation,media,generation,selected-save,ack"
    "refusal-vector=continuation-only")
  assert_battery_marker_fragment_rejected(battery_unqualified_route_refusal
    "foreign=altered-mmc1,mmc3-refused" "foreign=not-checked")
  assert_battery_marker_fragment_rejected(battery_wrong_failed_replacement
    "failed-replacement=prior-commit-and-ack-preserved"
    "failed-replacement=not-checked")
  assert_battery_marker_fragment_rejected(battery_wrong_successful_reopen
    "recovery=prior-exact,restored-selected,reopened-exact"
    "recovery=prior-exact,restored-selected")
  foreach(_key IN ITEMS battery-snapshot-recovery-marker
      battery-snapshot-oracle-control-marker)
    string(REGEX REPLACE "${_key}=[^\n]*\n" "" _battery_without_marker
      "${_battery_consumer_report}")
    assert_consumer_control(battery_missing_${_key}
      installed_consumer_battery_snapshot "${_battery_without_marker}" reject)
  endforeach()
  assert_battery_field_rejected(battery_recovery_nonzero_child
    battery-snapshot-recovery-exit 0 8)
  assert_battery_field_rejected(battery_recovery_skipped_child
    battery-snapshot-recovery-status passed skipped)
  assert_battery_field_rejected(battery_oracle_nonzero_child
    battery-snapshot-oracle-control-exit 0 8)
  assert_battery_field_rejected(battery_recovery_timeout_child
    battery-snapshot-recovery-status passed timed-out)
  assert_battery_field_rejected(battery_recovery_cancelled_child
    battery-snapshot-recovery-status passed cancelled)
  assert_battery_field_rejected(battery_oracle_skipped_child
    battery-snapshot-oracle-control-status passed skipped)
  assert_battery_field_rejected(battery_oracle_cancelled_child
    battery-snapshot-oracle-control-status passed cancelled)
  assert_battery_field_rejected(battery_stage_failed
    battery-snapshot-result passed failed)
  assert_battery_marker_fragment_rejected(battery_wrong_oracle_marker
    "nesturbator_battery_snapshot_oracle_control: route=installed progress,video,audio,media=rejected result=pass"
    "nesturbator_battery_snapshot_oracle_control: wrong")
  string(APPEND _battery_consumer_report
    "battery-snapshot-profile=nesturbator-ntsc-v1\n")
  assert_consumer_control(battery_duplicate_identity
    installed_consumer_battery_snapshot "${_battery_consumer_report}" reject)
  string(APPEND _battery_consumer_report
    "battery-snapshot-recovery-exit=0\n")
  assert_consumer_control(battery_duplicate_child_exit
    installed_consumer_battery_snapshot "${_battery_consumer_report}" reject)
  assert_consumer_control(battery_legacy_snapshot_only
    installed_consumer_battery_snapshot "${_snapshot_consumer_report}" reject)
  assert_consumer_control(battery_save_only
    installed_consumer_battery_snapshot "${_save_consumer_report}" reject)
  message(STATUS
    "required_result_validator: controls=required-positive,missing-registration,missing-report,disabled,failed,skipped,cancelled,evidence-free,advisory-pass,advisory-failure,unsupported,distinct-save-load,missing-load-marker,nonzero-child,timeout,cancelled-child,save-only,unknown-consumer,muhtari-complete,muhtari-missing-marker,muhtari-nonzero-child,muhtari-missing-normal-link,muhtari-legacy-only,muhtari-missing-normal,muhtari-missing-refusal,muhtari-missing-boundaries,muhtari-missing-oracle-control,muhtari-missing-archive,muhtari-nonzero-boundary,muhtari-timeout-boundary,muhtari-cancelled-boundary,muhtari-unexpected-unsupported,muhtari-save-complete,muhtari-save-missing-marker,muhtari-save-wrong-source-pin,muhtari-save-missing-archive,muhtari-save-missing-executable,muhtari-save-missing-oracle-control,muhtari-save-wrong-oracle-marker,muhtari-save-oracle-nonzero-child,muhtari-save-nonzero-child,muhtari-save-cancelled-child,snapshot-complete,snapshot-missing-marker,snapshot-wrong-pin-profile-configuration-fixture-format,snapshot-missing-stage-and-archive-executable-identities,snapshot-wrong-libfuturo-identity,snapshot-wrong-core-identity,snapshot-wrong-executable-identity,snapshot-nonzero-timeout-cancelled-child,battery-complete,missing-registration-report-result,battery-wrong-pin-release-profile-configuration-fixture-digest-extent-target,wrong-state-format-api-behavior-build,wrong-source-commit-fingerprint,wrong-libfuturo-core-executable-hash,missing-source-and-installed-artifact-hashes,wrong-replay-full-media-generation-refusal-native-identity,wrong-failed-replacement-or-successful-reopen,missing-stage-recovery-oracle-marker,wrong-oracle-marker,recovery-nonzero-skipped-timeout-cancelled,oracle-nonzero-skipped-cancelled,stage-failed,duplicate-identity-child-exit,legacy-snapshot-save-only result=pass")
  return()
endif()

if(NOT RESULT_CASES STREQUAL "actual")
  message(FATAL_ERROR "RESULT_CASES must be 'all' or 'actual'")
endif()

foreach(_required_var RESULT_MANIFEST EXPECTED_MARKERS_FILE CTEST_INVENTORY
    CTEST_JUNIT CTEST_LOG CTEST_PROCESS_FACTS RELOCATION_REPORT RESULT_OUTPUT
    MACOS_HOST_REPORT MACOS_HOST_ARTIFACT_ROOT RESULT_BASE_DIR PRIVATE_ROOT)
  if(NOT DEFINED ${_required_var} OR "${${_required_var}}" STREQUAL "")
    message(FATAL_ERROR "${_required_var} is required for actual result validation")
  endif()
endforeach()

set(_route_ok TRUE)
set(_ctest_inventory_present FALSE)
set(_ctest_junit_present FALSE)
set(_ctest_log_present FALSE)
set(_consumer_report_present FALSE)
if(EXISTS "${CTEST_INVENTORY}" AND NOT IS_DIRECTORY "${CTEST_INVENTORY}")
  file(READ "${CTEST_INVENTORY}" _inventory)
  string(JSON _inventory_kind ERROR_VARIABLE _inventory_error GET "${_inventory}" kind)
  if(_inventory_error STREQUAL "NOTFOUND" AND _inventory_kind STREQUAL "ctestInfo")
    set(_ctest_inventory_present TRUE)
  endif()
endif()
if(EXISTS "${CTEST_JUNIT}" AND NOT IS_DIRECTORY "${CTEST_JUNIT}")
  file(READ "${CTEST_JUNIT}" _junit)
  if(_junit MATCHES "<testsuite" OR _junit MATCHES "<testsuites")
    set(_ctest_junit_present TRUE)
  endif()
endif()
if(EXISTS "${CTEST_LOG}" AND NOT IS_DIRECTORY "${CTEST_LOG}")
  file(READ "${CTEST_LOG}" _ctest_log)
  set(_ctest_log_present TRUE)
endif()
if(EXISTS "${CTEST_PROCESS_FACTS}" AND NOT IS_DIRECTORY "${CTEST_PROCESS_FACTS}")
  file(STRINGS "${CTEST_PROCESS_FACTS}" _process_facts)
else()
  set(_process_facts "")
endif()

set(_ctest_exit_status "unknown")
set(_ctest_signal "none")
set(_ctest_timed_out "no")
set(_sanitizer_diagnostics "no")
foreach(_fact IN LISTS _process_facts)
  if(_fact MATCHES "^exit_status=([0-9]+)$")
    set(_ctest_exit_status "${CMAKE_MATCH_1}")
  elseif(_fact MATCHES "^signal=([A-Za-z0-9_-]+)$")
    set(_ctest_signal "${CMAKE_MATCH_1}")
  elseif(_fact MATCHES "^timed_out=(yes|no)$")
    set(_ctest_timed_out "${CMAKE_MATCH_1}")
  elseif(_fact MATCHES "^sanitizer_diagnostics=(yes|no)$")
    set(_sanitizer_diagnostics "${CMAKE_MATCH_1}")
  endif()
endforeach()
if(NOT _ctest_inventory_present OR NOT _ctest_log_present
   OR _ctest_exit_status STREQUAL "unknown"
   OR _sanitizer_diagnostics STREQUAL "yes")
  set(_route_ok FALSE)
endif()

file(STRINGS "${RESULT_MANIFEST}" _route_rows)
file(STRINGS "${EXPECTED_MARKERS_FILE}" _expected_markers)
file(WRITE "${RESULT_OUTPUT}"
  "kind|name|applicability|outcome|detail|registered|enabled|executed|proof|result_ref\n")
set(_required_rows 0)
set(_failed_required_rows 0)

function(inventory_test_state inventory test_name output_registered output_enabled)
  set(_registered FALSE)
  set(_enabled FALSE)
  if(_ctest_inventory_present)
    string(JSON _test_count ERROR_VARIABLE _tests_error LENGTH "${inventory}" tests)
    if(_tests_error STREQUAL "NOTFOUND" AND _test_count GREATER 0)
      math(EXPR _test_last "${_test_count} - 1")
      foreach(_index RANGE 0 ${_test_last})
        string(JSON _inventory_name GET "${inventory}" tests ${_index} name)
        if(_inventory_name STREQUAL "${test_name}")
          set(_registered TRUE)
          set(_enabled TRUE)
          string(JSON _property_count ERROR_VARIABLE _properties_error
            LENGTH "${inventory}" tests ${_index} properties)
          if(_properties_error STREQUAL "NOTFOUND" AND _property_count GREATER 0)
            math(EXPR _property_last "${_property_count} - 1")
            foreach(_property_index RANGE 0 ${_property_last})
              string(JSON _property_name GET "${inventory}" tests ${_index}
                properties ${_property_index} name)
              if(_property_name STREQUAL "DISABLED")
                string(JSON _disabled GET "${inventory}" tests ${_index}
                  properties ${_property_index} value)
                if(_disabled)
                  set(_enabled FALSE)
                endif()
              endif()
            endforeach()
          endif()
          break()
        endif()
      endforeach()
    endif()
  endif()
  set("${output_registered}" "${_registered}" PARENT_SCOPE)
  set("${output_enabled}" "${_enabled}" PARENT_SCOPE)
endfunction()

function(junit_test_state junit_present junit test_name output_seen output_status output_failure)
  set(_seen FALSE)
  set(_status "")
  set(_failure "")
  if(junit_present)
    string(REPLACE "\r" "" _junit_lines "${junit}")
    string(REPLACE "\n" ";" _junit_lines "${_junit_lines}")
    set(_in_testcase FALSE)
    foreach(_line IN LISTS _junit_lines)
      if(_line MATCHES "<testcase[ ]+name=\"${test_name}\"")
        set(_seen TRUE)
        set(_in_testcase TRUE)
        if(_line MATCHES "status=\"([^\"]+)\"")
          set(_status "${CMAKE_MATCH_1}")
        endif()
      elseif(_in_testcase AND _line MATCHES "<failure[ ]+message=\"([^\"]*)\"")
        set(_failure "${CMAKE_MATCH_1}")
      elseif(_in_testcase AND _line MATCHES "</testcase>")
        set(_in_testcase FALSE)
      endif()
    endforeach()
  endif()
  set("${output_seen}" "${_seen}" PARENT_SCOPE)
  set("${output_status}" "${_status}" PARENT_SCOPE)
  set("${output_failure}" "${_failure}" PARENT_SCOPE)
endfunction()

foreach(_row IN LISTS _route_rows)
  if(_row STREQUAL "")
    continue()
  endif()
  string(REPLACE "|" ";" _columns "${_row}")
  list(LENGTH _columns _column_count)
  if(NOT _column_count EQUAL 3)
    message(FATAL_ERROR "invalid required route manifest row '${_row}'")
  endif()
  list(GET _columns 0 _kind)
  list(GET _columns 1 _name)
  list(GET _columns 2 _applicability)
  if(NOT _applicability MATCHES "^(required|advisory|unsupported)$")
    message(FATAL_ERROR "invalid applicability in route manifest row '${_row}'")
  endif()

  set(_registered FALSE)
  set(_enabled FALSE)
  set(_executed FALSE)
  set(_proof FALSE)
  set(_report FALSE)
  set(_outcome "missing")
  set(_detail "")
  set(_result_ref "")

  if(_kind STREQUAL "ctest")
    inventory_test_state("${_inventory}" "${_name}" _registered _enabled)
    set(_result_ref "ctest-results.junit.xml#${_name}")
    junit_test_state("${_ctest_junit_present}" "${_junit}" "${_name}"
      _junit_seen _junit_status _junit_failure)
    if(_ctest_junit_present)
      set(_report TRUE)
    endif()
    if(_junit_seen)
      set(_executed TRUE)
      if(_junit_status STREQUAL "disabled")
        set(_enabled FALSE)
        set(_executed FALSE)
        set(_outcome "skipped")
        set(_detail "disabled")
      elseif(_junit_status STREQUAL "notrun")
        set(_outcome "skipped")
        set(_detail "skipped")
      elseif(_junit_status STREQUAL "fail")
        set(_outcome "failed")
        if(NOT _junit_failure STREQUAL "")
          set(_detail "${_junit_failure}")
        else()
          set(_detail "failed")
        endif()
      elseif(_junit_status STREQUAL "run")
        set(_outcome "passed")
      endif()
    elseif(_ctest_signal MATCHES "^(INT|TERM|HUP|QUIT|SIGINT|SIGTERM|SIGHUP|SIGQUIT)$")
      set(_outcome "cancelled")
      set(_detail "signal-${_ctest_signal}")
    elseif(_ctest_timed_out STREQUAL "yes")
      set(_outcome "failed")
      set(_detail "parent-timeout")
    elseif(NOT _registered)
      set(_detail "registration-missing")
    elseif(NOT _ctest_junit_present)
      set(_detail "report-missing")
    else()
      set(_detail "case-record-missing")
    endif()

    if(_outcome STREQUAL "passed")
      if(NOT _ctest_log MATCHES "[0-9]+/[0-9]+ Test[ ]+#[0-9]+: ${_name}.*Passed")
        set(_proof FALSE)
        set(_outcome "failed")
        set(_detail "ctest-pass-marker-missing")
      else()
        set(_proof TRUE)
      endif()
    endif()
    foreach(_marker_row IN LISTS _expected_markers)
      string(REPLACE "|" ";" _marker_columns "${_marker_row}")
      list(LENGTH _marker_columns _marker_column_count)
      if(_marker_column_count EQUAL 2)
        list(GET _marker_columns 0 _marker_name)
        list(GET _marker_columns 1 _marker_text)
        if(_marker_name STREQUAL "${_name}")
          string(FIND "${_ctest_log}" "${_marker_text}" _marker_index)
          if(_marker_index EQUAL -1)
            set(_proof FALSE)
            if(_outcome STREQUAL "passed")
              set(_outcome "failed")
              set(_detail "expected-proof-missing")
            endif()
          endif()
        endif()
      endif()
    endforeach()
  elseif(_kind STREQUAL "consumer")
    if(NOT _name STREQUAL "installed_consumer_save_restart"
       AND NOT _name STREQUAL "installed_consumer_snapshot"
       AND NOT _name STREQUAL "installed_consumer_battery_snapshot"
       AND NOT _name STREQUAL "installed_consumer_load_refusal"
       AND NOT _name STREQUAL "installed_muhtari_session"
       AND NOT _name STREQUAL "installed_muhtari_save_restart"
       AND NOT _name STREQUAL "installed_macos_host")
      message(FATAL_ERROR "unknown required consumer result name '${_name}'")
    endif()
    set(_registered TRUE)
    set(_enabled TRUE)
    set(_result_ref "")
    if(_name STREQUAL "installed_macos_host")
      set(_consumer_report_path "${MACOS_HOST_REPORT}")
    else()
      set(_consumer_report_path "${RELOCATION_REPORT}")
    endif()
    if(EXISTS "${_consumer_report_path}" AND
       NOT IS_DIRECTORY "${_consumer_report_path}")
      set(_executed TRUE)
      set(_report TRUE)
      file(READ "${_consumer_report_path}" _consumer_report)
      consumer_report_proof("${_name}" "${_consumer_report}" _proof _detail)
      file(RELATIVE_PATH _result_ref "${RESULT_BASE_DIR}" "${_consumer_report_path}")
      if(_result_ref MATCHES "^([.][.]|/)")
        set(_proof FALSE)
        set(_detail "outside-result-base-report")
      endif()
      string(FIND "${_consumer_report}" "${PRIVATE_ROOT}" _private_path_index)
      if(NOT _private_path_index EQUAL -1)
        set(_proof FALSE)
        set(_detail "absolute-local-path-in-report")
      endif()
      if(_proof)
        set(_outcome "passed")
      else()
        set(_outcome "failed")
      endif()
    else()
      set(_detail "report-missing")
    endif()
  elseif(_kind STREQUAL "unsupported")
    set(_outcome "missing")
    set(_detail "not-qualified-for-selected-profile")
    set(_result_ref "selected-profile=Darwin-arm64")
  else()
    message(FATAL_ERROR "unsupported route result kind '${_kind}'")
  endif()

  evaluate_result("${_applicability}" "${_outcome}" "${_registered}"
    "${_enabled}" "${_executed}" "${_proof}" "${_report}"
    _accepted _required_pass)
  if(_applicability STREQUAL "required")
    math(EXPR _required_rows "${_required_rows} + 1")
    if(NOT _required_pass)
      math(EXPR _failed_required_rows "${_failed_required_rows} + 1")
      set(_route_ok FALSE)
    endif()
  endif()
  file(APPEND "${RESULT_OUTPUT}"
    "${_kind}|${_name}|${_applicability}|${_outcome}|${_detail}|${_registered}|${_enabled}|${_executed}|${_proof}|${_result_ref}\n")
endforeach()

if(NOT _ctest_exit_status STREQUAL "0")
  set(_route_ok FALSE)
endif()
if(_required_rows EQUAL 0 OR _failed_required_rows GREATER 0)
  set(_route_ok FALSE)
endif()

if(NOT _route_ok)
  message(FATAL_ERROR
    "required result validation failed: required=${_required_rows}, failed=${_failed_required_rows}, ctest_exit=${_ctest_exit_status}, signal=${_ctest_signal}; see ${RESULT_OUTPUT}")
endif()
message(STATUS
  "required_result_validation: required=${_required_rows} passed=${_required_rows} advisory_and_unsupported=separate result=pass")
