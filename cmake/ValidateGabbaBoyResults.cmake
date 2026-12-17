# Fail-closed pair validation for the exact local GabbaBoy DMG source and
# relocated installed-consumer routes. This validates retained artifacts,
# CTest/JUnit execution, and the public consumer markers; a report string alone
# is never sufficient proof.

function(gabbaboy_unique_value report key output_value output_unique)
  string(REPLACE "\r" "" _normalized "${report}")
  string(REPLACE "\n" ";" _lines "${_normalized}")
  set(_count 0)
  set(_value "")
  foreach(_line IN LISTS _lines)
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

function(gabbaboy_require_value report key expected output_ok output_reason)
  gabbaboy_unique_value("${report}" "${key}" _value _unique)
  if(_unique AND "${_value}" STREQUAL "${expected}")
    set(_ok TRUE)
    set(_reason accepted)
  else()
    set(_ok FALSE)
    set(_reason "identity-or-status-${key}")
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
  set("${output_reason}" "${_reason}" PARENT_SCOPE)
endfunction()

function(gabbaboy_validate_consumer_execution route root report inventory facts
    output_ok output_reason)
  if(route STREQUAL "source")
    set(_consumer_ref gabbaboy_source_consumer)
    set(_before_key gabbaboy_source_consumer_before_sha256)
    set(_after_key gabbaboy_source_consumer_after_sha256)
    set(_test_prefix gabbaboy_source_)
    set(_expected_tests
      gabbaboy_source_snapshot_replay
      gabbaboy_source_snapshot_capture
      gabbaboy_source_snapshot_refusals
      gabbaboy_source_snapshot_oracle_controls
      gabbaboy_source_snapshot_save_restart
      gabbaboy_source_snapshot_save_oracle_controls
      gabbaboy_source_battery_media
      gabbaboy_source_battery_refusals
      gabbaboy_source_save_restart
      gabbaboy_source_save_envelope_refusals
      gabbaboy_source_mbc5_media
      gabbaboy_source_mbc5_refusals
      gabbaboy_source_mbc5_save_restart
      gabbaboy_source_mbc5_save_envelope_refusals
      gabbaboy_source_mbc5_save_oracle_controls
      gabbaboy_source_cgb_mbc1_preflight
      gabbaboy_source_cgb_mbc1_media
      gabbaboy_source_cgb_mbc1_admission
      gabbaboy_source_cgb_mbc1_refusals
      gabbaboy_source_cgb_mbc1_save_restart
      gabbaboy_source_cgb_mbc1_save_envelope_refusals
      gabbaboy_source_cgb_mbc1_save_recovery
      gabbaboy_source_cgb_mbc1_save_oracle_controls)
  else()
    set(_consumer_ref gabbaboy_installed_consumer)
    set(_before_key gabbaboy_installed_consumer_before_sha256)
    set(_after_key gabbaboy_installed_consumer_after_sha256)
    set(_test_prefix gabbaboy_installed_)
    set(_expected_tests
      gabbaboy_installed_snapshot_replay
      gabbaboy_installed_snapshot_capture
      gabbaboy_installed_snapshot_refusals
      gabbaboy_installed_snapshot_oracle_controls
      gabbaboy_installed_snapshot_save_restart
      gabbaboy_installed_snapshot_save_oracle_controls
      gabbaboy_installed_battery_media
      gabbaboy_installed_battery_refusals
      gabbaboy_installed_save_restart
      gabbaboy_installed_save_envelope_refusals
      gabbaboy_installed_mbc5_media
      gabbaboy_installed_mbc5_refusals
      gabbaboy_installed_mbc5_save_restart
      gabbaboy_installed_mbc5_save_envelope_refusals
      gabbaboy_installed_mbc5_oracle_controls
      gabbaboy_installed_cgb_mbc1_preflight
      gabbaboy_installed_cgb_mbc1_media
      gabbaboy_installed_cgb_mbc1_admission
      gabbaboy_installed_cgb_mbc1_refusals
      gabbaboy_installed_cgb_mbc1_save_restart
      gabbaboy_installed_cgb_mbc1_save_envelope_refusals
      gabbaboy_installed_cgb_mbc1_save_recovery
      gabbaboy_installed_cgb_mbc1_save_oracle_controls)
  endif()

  set(_ok TRUE)
  set(_reason accepted)
  foreach(_spec IN ITEMS
      "consumer_executable_ref|${_consumer_ref}"
      "executed_consumer_executable_ref|${_consumer_ref}")
    string(REPLACE "|" ";" _parts "${_spec}")
    list(GET _parts 0 _key)
    list(GET _parts 1 _expected)
    gabbaboy_require_value("${report}" "${_key}" "${_expected}"
      _field_ok _field_reason)
    if(NOT _field_ok)
      set(_ok FALSE)
      set(_reason "${route}-consumer-execution-identity-${_key}")
      break()
    endif()
  endforeach()

  if(_ok)
    set(_artifact "${root}/${_consumer_ref}")
    if(NOT EXISTS "${_artifact}" OR IS_DIRECTORY "${_artifact}" OR
        IS_SYMLINK "${_artifact}")
      set(_ok FALSE)
      set(_reason "${route}-consumer-execution-artifact-missing")
    else()
      file(SHA256 "${_artifact}" _artifact_hash)
      set(_expected_hash "sha256:${_artifact_hash}")
      foreach(_key IN ITEMS consumer_executable_sha256
          executed_consumer_executable_sha256)
        gabbaboy_require_value("${report}" "${_key}" "${_expected_hash}"
          _field_ok _field_reason)
        if(NOT _field_ok)
          set(_ok FALSE)
          set(_reason "${route}-consumer-execution-identity-${_key}")
          break()
        endif()
      endforeach()
    endif()
  endif()

  if(_ok)
    gabbaboy_unique_value("${report}" executed_consumer_executable_path
      _executable_path _path_unique)
    if(NOT _path_unique)
      set(_ok FALSE)
      set(_reason "${route}-consumer-execution-path-malformed")
    elseif(route STREQUAL "source")
      if(NOT _executable_path STREQUAL "${_consumer_ref}")
        set(_ok FALSE)
        set(_reason "${route}-consumer-execution-path-malformed")
      else()
        file(REAL_PATH "${root}" _execution_root)
        set(_execution_command_path "${_execution_root}/${_consumer_ref}")
      endif()
    elseif(NOT IS_ABSOLUTE "${_executable_path}" OR
        NOT _executable_path MATCHES "/${_consumer_ref}$")
      set(_ok FALSE)
      set(_reason "${route}-consumer-execution-path-malformed")
    else()
      set(_execution_command_path "${_executable_path}")
    endif()
  endif()

  if(_ok)
    foreach(_key IN ITEMS "${_before_key}" "${_after_key}")
      gabbaboy_unique_value("${facts}" "${_key}" _recorded_hash _hash_unique)
      if(NOT _hash_unique OR NOT "${_recorded_hash}" STREQUAL "${_expected_hash}")
        set(_ok FALSE)
        set(_reason "${route}-consumer-process-identity-${_key}")
        break()
      endif()
    endforeach()
  endif()

  if(_ok)
    string(JSON _inventory_count ERROR_VARIABLE _json_error
      LENGTH "${inventory}" tests)
    if(NOT _json_error STREQUAL "NOTFOUND" OR
        NOT _inventory_count MATCHES "^[0-9]+$")
      set(_ok FALSE)
      set(_reason "${route}-consumer-execution-inventory-invalid")
    else()
      foreach(_wanted IN LISTS _expected_tests)
        set(_found_count 0)
        set(_matched_executable FALSE)
        math(EXPR _last "${_inventory_count} - 1")
        foreach(_index RANGE 0 ${_last})
          string(JSON _name ERROR_VARIABLE _name_error
            GET "${inventory}" tests ${_index} name)
          if(_name_error STREQUAL "NOTFOUND" AND _name STREQUAL _wanted)
            math(EXPR _found_count "${_found_count} + 1")
            string(JSON _command_count ERROR_VARIABLE _command_error
              LENGTH "${inventory}" tests ${_index} command)
            if(_command_error STREQUAL "NOTFOUND" AND
                _command_count MATCHES "^[0-9]+$")
              math(EXPR _command_last "${_command_count} - 1")
              foreach(_arg_index RANGE 0 ${_command_last})
                string(JSON _arg ERROR_VARIABLE _arg_error
                  GET "${inventory}" tests ${_index} command ${_arg_index})
                if(NOT _arg_error STREQUAL "NOTFOUND")
                  continue()
                endif()
                set(_uses_cmake_wrapper FALSE)
                if(_wanted MATCHES "snapshot_(save_(restart|oracle_controls)|oracle_controls)$" OR
                    _wanted MATCHES "(mbc5_)?save_(restart|envelope_refusals)$" OR
                    _wanted MATCHES "mbc5_(save_)?oracle_controls$" OR
                    _wanted MATCHES "cgb_mbc1_save_(restart|envelope_refusals|recovery|oracle_controls)$")
                  set(_uses_cmake_wrapper TRUE)
                endif()
                if((_uses_cmake_wrapper AND
                    _arg STREQUAL "-DGABBABOY_SESSION_EXE=${_execution_command_path}") OR
                    (NOT _uses_cmake_wrapper AND _arg_index EQUAL 0 AND
                    _arg STREQUAL "${_execution_command_path}"))
                  set(_matched_executable TRUE)
                endif()
              endforeach()
            endif()
          endif()
        endforeach()
        if(NOT _found_count EQUAL 1 OR NOT _matched_executable)
          set(_ok FALSE)
          set(_reason "${route}-consumer-execution-command-mismatch-${_wanted}")
          break()
        endif()
      endforeach()
    endif()
  endif()

  set("${output_ok}" "${_ok}" PARENT_SCOPE)
  set("${output_reason}" "${_reason}" PARENT_SCOPE)
endfunction()

function(gabbaboy_log_contains_test_marker log test_name marker output_ok)
  string(REPLACE "\r" "" _normalized "${log}")
  string(REPLACE "\n" ";" _lines "${_normalized}")
  set(_active FALSE)
  set(_found FALSE)
  foreach(_line IN LISTS _lines)
    if(_line MATCHES "^ *Start +[0-9]+: ([A-Za-z0-9_]+) *$")
      if(CMAKE_MATCH_1 STREQUAL "${test_name}")
        set(_active TRUE)
      else()
        set(_active FALSE)
      endif()
    endif()
    if(_active)
      string(FIND "${_line}" "${marker}" _marker_position)
      if(NOT _marker_position EQUAL -1)
        set(_found TRUE)
        break()
      endif()
    endif()
  endforeach()
  set("${output_ok}" "${_found}" PARENT_SCOPE)
endfunction()

function(gabbaboy_safe_artifact root report ref_key hash_key expected_ref output_ok)
  gabbaboy_unique_value("${report}" "${ref_key}" _relative _ref_unique)
  gabbaboy_unique_value("${report}" "${hash_key}" _expected_hash _hash_unique)
  set(_ok FALSE)
  if(_ref_unique AND _hash_unique AND _relative STREQUAL "${expected_ref}" AND
      NOT IS_ABSOLUTE "${_relative}" AND NOT _relative MATCHES "(^|/)\.\.(/|$)" AND
      _expected_hash MATCHES "^sha256:[0-9a-f]+$")
    string(LENGTH "${_expected_hash}" _expected_hash_length)
    if(NOT _expected_hash_length EQUAL 71)
      set(_ref_unique FALSE)
    endif()
  endif()
  if(_ref_unique AND _hash_unique AND _relative STREQUAL "${expected_ref}" AND
      NOT IS_ABSOLUTE "${_relative}" AND NOT _relative MATCHES "(^|/)\.\.(/|$)" AND
      _expected_hash MATCHES "^sha256:[0-9a-f]+$")
    set(_root "${root}")
    file(REAL_PATH "${_root}" _root_real)
    set(_candidate "${_root_real}/${_relative}")
    if(EXISTS "${_candidate}" AND NOT IS_DIRECTORY "${_candidate}" AND
        NOT IS_SYMLINK "${_candidate}")
      file(REAL_PATH "${_candidate}" _candidate_real)
      cmake_path(NORMAL_PATH _candidate OUTPUT_VARIABLE _candidate_normalized)
      string(FIND "${_candidate_real}" "${_root_real}/" _inside)
      if(_inside EQUAL 0 AND _candidate_real STREQUAL _candidate_normalized)
        file(SHA256 "${_candidate_real}" _actual_hash)
        if("sha256:${_actual_hash}" STREQUAL "${_expected_hash}")
          set(_ok TRUE)
        endif()
      endif()
    endif()
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
endfunction()

function(gabbaboy_validate_evidence_rows root report output_ok)
  set(_expected
    GabbaBoyConfig.cmake
    gabbaboy_installed_consumer
    gabbaboy_installed_link_check
    installed-consumer.inventory.json
    installed-consumer.junit.xml
    installed-consumer.log
    installed-consumer.process-facts.txt
    cgb-mbc1-battery.gb
    cgb-mbc1-fixture-builder.h
    cgb-mbc1-fixture-check.c
    cgb-mbc1-oracle.h
    libfuturoConfig.cmake
    libgabbaboy_core.a
    liblibfuturo.a
    package-resolution.txt)
  set(_actual)
  set(_seen)
  set(_ok TRUE)
  string(REPLACE "\r" "" _normalized "${report}")
  string(REPLACE "\n" ";" _lines "${_normalized}")
  foreach(_line IN LISTS _lines)
    if(_line MATCHES "^evidence=(.*)$")
      set(_record "${CMAKE_MATCH_1}")
      if(NOT _record MATCHES "^([^|]+)\\|sha256:([0-9a-f]+)$")
        set(_ok FALSE)
        break()
      endif()
      set(_relative "${CMAKE_MATCH_1}")
      set(_expected_hash "${CMAKE_MATCH_2}")
      string(LENGTH "${_expected_hash}" _hash_length)
      list(FIND _seen "${_relative}" _duplicate_index)
      if(NOT _hash_length EQUAL 64 OR _duplicate_index GREATER_EQUAL 0 OR
          IS_ABSOLUTE "${_relative}" OR _relative MATCHES "(^|/)\.\.(/|$)")
        set(_ok FALSE)
        break()
      endif()
      list(APPEND _seen "${_relative}")
      list(APPEND _actual "${_relative}")
      set(_root "${root}")
      file(REAL_PATH "${_root}" _root_real)
      set(_candidate "${_root_real}/${_relative}")
      if(NOT EXISTS "${_candidate}" OR IS_DIRECTORY "${_candidate}" OR
          IS_SYMLINK "${_candidate}")
        set(_ok FALSE)
        break()
      endif()
      file(REAL_PATH "${_candidate}" _candidate_real)
      cmake_path(NORMAL_PATH _candidate OUTPUT_VARIABLE _candidate_normalized)
      string(FIND "${_candidate_real}" "${_root_real}/" _inside)
      if(NOT _inside EQUAL 0 OR NOT _candidate_real STREQUAL _candidate_normalized)
        set(_ok FALSE)
        break()
      endif()
      file(SHA256 "${_candidate_real}" _actual_hash)
      if(NOT "${_actual_hash}" STREQUAL "${_expected_hash}")
        set(_ok FALSE)
        break()
      endif()
    endif()
  endforeach()
  list(SORT _actual)
  list(SORT _expected)
  if(NOT _actual STREQUAL _expected)
    set(_ok FALSE)
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
endfunction()

function(gabbaboy_validate_package_resolution resolution output_ok output_reason)
  set(_expected
    "libfuturo-archive|lib/liblibfuturo.a"
    "nesturbator-archive|lib/libnesturbator.a"
    "gabbaboy-archive|lib/libgabbaboy_core.a"
    "libfuturo-config|lib/cmake/libfuturo/libfuturoConfig.cmake"
    "nesturbator-config|lib/cmake/nesturbator/nesturbatorConfig.cmake"
    "public-include|include"
    "muhtari-enabled|TRUE"
    "muhtari-api|7"
    "muhtari-version|0.10.0"
    "muhtari-source|d5fd241e3f4d701d73867cc2e465c56a6fe6793d"
    "muhtari-archive|lib/libmuhtari.a"
    "muhtari-config|lib/cmake/muhtari/muhtariConfig.cmake"
    "muhtari-version-config|lib/cmake/muhtari/muhtariConfigVersion.cmake"
    "muhtari-header|include/muhtari.h"
    "muhtari-license|share/licenses/muhtari/LICENSE"
    "muhtari-notices|share/licenses/muhtari/THIRD-PARTY-NOTICES.md"
    "gabbaboy-enabled|TRUE"
    "gabbaboy-config|lib/cmake/GabbaBoy/GabbaBoyConfig.cmake"
    "gabbaboy-version|0.5.0"
    "gabbaboy-source|c2a32389046334deaa2b3004b0bf1e2268777510"
    "gabbaboy-version-config|lib/cmake/GabbaBoy/GabbaBoyConfigVersion.cmake"
    "gabbaboy-header|include/gabbaboy/gabbaboy.h"
    "gabbaboy-license|share/licenses/gabbaboy/LICENSE"
    "gabbaboy-notices|share/licenses/gabbaboy/THIRD_PARTY_NOTICES.md")
  # Older GabbaBoy reports predate these providers. When a newer report
  # declares either provider, validate its complete enabled or disabled tuple.
  if(resolution MATCHES "(^|\n)cogmaster-")
    if(resolution MATCHES "(^|\n)cogmaster-enabled=TRUE(\r?\n|$)")
      list(APPEND _expected
        "cogmaster-enabled|TRUE"
        "cogmaster-tag|v0.31.0"
        "cogmaster-commit|4c744bd956cce682c0b96d853e50c04f3868eec6"
        "cogmaster-library|lib/libcogmaster.a"
        "cogmaster-library-sha256|f79dbe9df15b0e9dc6366f4297177e2e46a435379185da39d9e9a2aefad76822"
        "cogmaster-receipt-sha256|2a77ca6490e4ca5c6baa17567f4d9eb8989ecbdcc263e5a385a1481d9138b274"
        "cogmaster-notices|3")
    else()
      list(APPEND _expected "cogmaster-enabled|FALSE")
    endif()
  endif()
  if(resolution MATCHES "(^|\n)genewhip-")
    if(resolution MATCHES "(^|\n)genewhip-enabled=TRUE(\r?\n|$)")
      list(APPEND _expected
        "genewhip-enabled|TRUE"
        "genewhip-tag|v0.6.0"
        "genewhip-commit|c21102c7f8283e53cc4b035b0763aaeb9fcbfb8e"
        "genewhip-library|lib/libgenewhip_core.a"
        "genewhip-library-sha256|7bc02de4fe7a288a57b49ab75b0be5d8a52e2b8cc805c31de4d9f948c568a0f0"
        "genewhip-qualification|share/libfuturo/genewhip/genewhip-0.6.0-sdk-diagnostic-darwin-arm64.tar.gz.qualification.json"
        "genewhip-qualification-sha256|55f9e2a567bfd9c67bbee43b765140c6f6ded5af28f73c0c4a0dc1a84267e00e"
        "genewhip-notices|3")
    else()
      list(APPEND _expected "genewhip-enabled|FALSE")
    endif()
  endif()
  set(_actual)
  set(_seen)
  set(_ok TRUE)
  set(_reason accepted)
  string(REPLACE "\r" "" _normalized "${resolution}")
  string(REPLACE "\n" ";" _lines "${_normalized}")
  foreach(_line IN LISTS _lines)
    if(_line STREQUAL "")
      continue()
    endif()
    if(NOT _line MATCHES "^([^=]+)=(.*)$")
      set(_ok FALSE)
      set(_reason package-resolution-malformed)
      break()
    endif()
    set(_key "${CMAKE_MATCH_1}")
    set(_value "${CMAKE_MATCH_2}")
    list(FIND _seen "${_key}" _duplicate_index)
    if(NOT _duplicate_index EQUAL -1)
      set(_ok FALSE)
      set(_reason "package-resolution-duplicate-${_key}")
      break()
    endif()
    list(APPEND _seen "${_key}")
    set(_matched FALSE)
    foreach(_spec IN LISTS _expected)
      string(REPLACE "|" ";" _parts "${_spec}")
      list(GET _parts 0 _expected_key)
      list(GET _parts 1 _expected_value)
      if(_key STREQUAL _expected_key)
        set(_matched TRUE)
        if(NOT _value STREQUAL _expected_value)
          set(_ok FALSE)
          set(_reason "package-resolution-identity-${_key}")
        else()
          list(APPEND _actual "${_key}|${_value}")
        endif()
        break()
      endif()
    endforeach()
    if(NOT _ok)
      break()
    endif()
    if(NOT _matched)
      set(_ok FALSE)
      set(_reason "package-resolution-unknown-${_key}")
      break()
    endif()
  endforeach()
  if(_ok)
    list(SORT _actual)
    set(_sorted_expected "${_expected}")
    list(SORT _sorted_expected)
    if(NOT _actual STREQUAL _sorted_expected)
      set(_ok FALSE)
      set(_reason package-resolution-required-key-set-mismatch)
    endif()
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
  set("${output_reason}" "${_reason}" PARENT_SCOPE)
endfunction()

function(gabbaboy_identity_sidecar_matches report_path route output_ok)
  get_filename_component(_root "${report_path}" DIRECTORY)
  set(_identity_path "${_root}/${route}-route-report-identity.txt")
  set(_ok FALSE)
  if(EXISTS "${report_path}" AND NOT IS_DIRECTORY "${report_path}" AND
      EXISTS "${_identity_path}" AND NOT IS_DIRECTORY "${_identity_path}")
    file(SHA256 "${report_path}" _report_hash)
    file(READ "${_identity_path}" _identity)
    gabbaboy_unique_value("${_identity}" report_sha256 _recorded _unique)
    if(_unique AND "${_recorded}" STREQUAL "sha256:${_report_hash}")
      set(_ok TRUE)
    endif()
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
endfunction()

function(gabbaboy_junit_case_passed junit test_name output_ok)
  string(REGEX MATCHALL "<testcase[^>]*name=\"${test_name}\"" _starts "${junit}")
  list(LENGTH _starts _count)
  set(_ok FALSE)
  if(_count EQUAL 1)
    string(FIND "${junit}" "<testcase name=\"${test_name}\"" _start)
    if(NOT _start EQUAL -1)
      string(SUBSTRING "${junit}" ${_start} -1 _tail)
      string(FIND "${_tail}" "</testcase>" _relative_end)
      if(NOT _relative_end EQUAL -1)
        math(EXPR _length "${_relative_end} + 11")
        string(SUBSTRING "${_tail}" 0 ${_length} _case)
        if(NOT _case MATCHES "<failure|<error|<skipped|status=\"(notrun|disabled)\"")
          set(_ok TRUE)
        endif()
      endif()
    endif()
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
endfunction()

function(gabbaboy_cgb_mbc5_process_markers_valid log output_ok)
  set(_ok FALSE)
  string(REGEX MATCH
    "gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-pid=([0-9]+) restorer-pid=([0-9]+) writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    _restart_marker "${log}")
  set(_restart_writer "${CMAKE_MATCH_1}")
  set(_restart_restorer "${CMAKE_MATCH_2}")
  if(NOT _restart_marker STREQUAL "" AND
     NOT _restart_writer STREQUAL "" AND
     NOT _restart_restorer STREQUAL "" AND
     NOT _restart_writer STREQUAL _restart_restorer)
    string(REGEX MATCH
      "gabbaboy_source_cgb_mbc5_save_recovery: writer-pid=([0-9]+) first-restorer-pid=([0-9]+) failed-writer-pid=([0-9]+) recovery-pid=([0-9]+) processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass"
      _recovery_marker "${log}")
    set(_recovery_pids "${CMAKE_MATCH_1};${CMAKE_MATCH_2};${CMAKE_MATCH_3};${CMAKE_MATCH_4}")
    if(NOT _recovery_marker STREQUAL "")
      list(REMOVE_DUPLICATES _recovery_pids)
      list(LENGTH _recovery_pids _recovery_pid_count)
      if(_recovery_pid_count EQUAL 4)
        set(_ok TRUE)
      endif()
    endif()
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
endfunction()

function(gabbaboy_cgb_mbc1_process_markers_valid log output_ok)
  set(_ok FALSE)
  string(REGEX MATCH
    "gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-pid=([0-9]+) restorer-pid=([0-9]+) writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass"
    _restart_marker "${log}")
  set(_restart_pids "${CMAKE_MATCH_1};${CMAKE_MATCH_2}")
  set(_restart_writer "${CMAKE_MATCH_1}")
  set(_restart_restorer "${CMAKE_MATCH_2}")
  set(_restart_pids "${_restart_writer};${_restart_restorer}")
  if(NOT _restart_marker STREQUAL "")
    list(REMOVE_DUPLICATES _restart_pids)
    list(LENGTH _restart_pids _restart_pid_count)
    if(_restart_pid_count EQUAL 2 AND NOT "${_restart_writer}" STREQUAL "${_restart_restorer}")
      string(REGEX MATCH
        "gabbaboy_source_cgb_mbc1_save_recovery: writer-pid=([0-9]+) first-restorer-pid=([0-9]+) failed-writer-pid=([0-9]+) recovery-pid=([0-9]+) processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass"
        _recovery_marker "${log}")
      set(_recovery_pids
        "${CMAKE_MATCH_1};${CMAKE_MATCH_2};${CMAKE_MATCH_3};${CMAKE_MATCH_4}")
      if(NOT _recovery_marker STREQUAL "")
        set(_all_pids ${_recovery_pids} ${_restart_pids})
        list(REMOVE_DUPLICATES _all_pids)
        list(LENGTH _all_pids _all_pid_count)
        if(_all_pid_count EQUAL 6)
          set(_ok TRUE)
        endif()
      endif()
    endif()
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
endfunction()

function(gabbaboy_battery_proof_fields report route output_ok output_reason)
  set(_battery_oracle_marker
    "gabbaboy_${route}_battery_oracle_controls: route=${route} wrong=progress,tail,identity ordinary-mismatch=1")
  set(_fixture_source_root "${LIBFUTURO_SOURCE_DIR}")
  if(_fixture_source_root STREQUAL "" AND DEFINED PROJECT_ROOT)
    set(_fixture_source_root "${PROJECT_ROOT}")
  endif()
  if(NOT IS_DIRECTORY "${_fixture_source_root}" OR
      NOT EXISTS "${_fixture_source_root}/tests/installed-consumer/gabbaboy_fixture.h" OR
      NOT EXISTS "${_fixture_source_root}/tests/installed-consumer/gabbaboy_mbc5_fixture.h" OR
      NOT EXISTS "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h" OR
      NOT EXISTS "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h" OR
      NOT EXISTS "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c" OR
      NOT EXISTS "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h" OR
      NOT EXISTS "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h" OR
      NOT EXISTS "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c" OR
      NOT EXISTS "${_fixture_source_root}/LICENSE")
    set("${output_ok}" FALSE PARENT_SCOPE)
    set("${output_reason}" "${route}-fixture-provenance-source-unavailable" PARENT_SCOPE)
    return()
  endif()
  file(SHA256 "${_fixture_source_root}/tests/installed-consumer/gabbaboy_mbc5_fixture.h"
    _mbc5_provenance_sha256)
  file(SHA256 "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h"
    _cgb_mbc5_builder_sha256)
  file(SHA256 "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h"
    _cgb_mbc5_oracle_sha256)
  file(SHA256 "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c"
    _cgb_mbc5_fixture_check_sha256)
  file(SHA256 "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h"
    _cgb_mbc1_builder_sha256)
  file(SHA256 "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h"
    _cgb_mbc1_oracle_sha256)
  file(SHA256 "${_fixture_source_root}/tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c"
    _cgb_mbc1_fixture_check_sha256)
  file(SHA256 "${_fixture_source_root}/LICENSE" _fixture_license_sha256)
  set(_specs
    "battery_fixture_bytes|32768"
    "battery_fixture_sha256|sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a"
    "battery_media_identity|mbc1-battery-ram-v1"
    "battery_media_extent|8192"
    "dmg_api_revision|1"
    "dmg_behavior_revision|4"
    "battery_media_marker|gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass"
    "battery_media_refusal_marker|gabbaboy_source_battery_refusals: copy=0,8191,8192,8193 import=identity,extent,generation,advance replacement=loaded,unloaded,topology,content result=pass"
    "battery_restart_marker|gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    "battery_envelope_refusal_marker|gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass"
    "battery_failure_recovery_marker|gabbaboy_source_save_failure_writer: prefix-write=failed-before-rename previous-envelope=exact previous-ack=exact stage-cleanup=pass result=pass"
    "battery_fresh_recovery_marker|gabbaboy_source_save_recovery: fresh-restorer=imported-byte-1,continuation-2 import-before-advance=pass result=pass"
    "battery_oracle_marker|${_battery_oracle_marker}"
    "mbc5_fixture_bytes|32768"
    "mbc5_fixture_sha256|sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197"
    "mbc5_fixture_provenance_ref|tests/installed-consumer/gabbaboy_mbc5_fixture.h"
    "mbc5_fixture_provenance_sha256|sha256:${_mbc5_provenance_sha256}"
    "fixture_license|Apache-2.0"
    "fixture_license_sha256|sha256:${_fixture_license_sha256}"
    "mbc5_media_identity|gabbaboy-dmg-mbc5-battery-v1"
    "mbc5_media_extent|8192"
    "mbc5_media_marker|gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass"
    "mbc5_refusal_marker|gabbaboy_source_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,advance preservation=pass"
    "mbc5_restart_marker|gabbaboy_source_mbc5_save_restart_result: fixture-digest=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    "mbc5_envelope_refusal_marker|gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
    "mbc5_failure_recovery_marker|gabbaboy_source_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass"
    "mbc5_oracle_marker|gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass"
    "cgb_mbc5_api_revision|1"
    "cgb_mbc5_behavior_revision|3"
    "cgb_mbc5_profile|gabbaboy-cgb-v1"
    "cgb_mbc5_configuration|gabbaboy-cgb-default"
    "cgb_mbc5_fixture_bytes|32768"
    "cgb_mbc5_fixture_sha256|sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808"
    "cgb_mbc5_fixture_ref|tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h"
    "cgb_mbc5_fixture_builder_ref|tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h"
    "cgb_mbc5_fixture_builder_sha256|sha256:${_cgb_mbc5_builder_sha256}"
    "cgb_mbc5_fixture_check_ref|tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c"
    "cgb_mbc5_fixture_check_sha256|sha256:${_cgb_mbc5_fixture_check_sha256}"
    "cgb_mbc5_oracle_ref|tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h"
    "cgb_mbc5_oracle_sha256|sha256:${_cgb_mbc5_oracle_sha256}"
    "cgb_mbc5_media_identity|gabbaboy-cgb-mbc5-battery-v1"
    "cgb_mbc5_media_extent|8192"
    "cgb_mbc5_preflight_marker|gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass"
    "cgb_mbc5_media_marker|gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass"
    "cgb_mbc5_admission_marker|gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass"
    "cgb_mbc5_refusal_marker|gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass"
    "cgb_mbc5_restart_marker|gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    "cgb_mbc5_envelope_refusal_marker|gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
    "cgb_mbc5_recovery_marker|gabbaboy_source_cgb_mbc5_save_recovery: processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass"
    "cgb_mbc5_oracle_marker|gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass"
    "cgb_mbc1_api_revision|1"
    "cgb_mbc1_behavior_revision|3"
    "cgb_mbc1_profile|gabbaboy-cgb-v1"
    "cgb_mbc1_configuration|gabbaboy-cgb-default"
    "cgb_mbc1_fixture_bytes|32768"
    "cgb_mbc1_fixture_sha256|sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2"
    "cgb_mbc1_fixture_ref|tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h"
    "cgb_mbc1_fixture_builder_ref|tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h"
    "cgb_mbc1_fixture_builder_sha256|sha256:${_cgb_mbc1_builder_sha256}"
    "cgb_mbc1_fixture_builder_source_sha256|sha256:${_cgb_mbc1_builder_sha256}"
    "cgb_mbc1_fixture_builder_artifact_ref|cgb-mbc1-fixture-builder.h"
    "cgb_mbc1_fixture_builder_artifact_sha256|sha256:${_cgb_mbc1_builder_sha256}"
    "cgb_mbc1_fixture_check_ref|tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c"
    "cgb_mbc1_fixture_check_sha256|sha256:${_cgb_mbc1_fixture_check_sha256}"
    "cgb_mbc1_fixture_check_source_sha256|sha256:${_cgb_mbc1_fixture_check_sha256}"
    "cgb_mbc1_fixture_check_artifact_ref|cgb-mbc1-fixture-check.c"
    "cgb_mbc1_fixture_check_artifact_sha256|sha256:${_cgb_mbc1_fixture_check_sha256}"
    "cgb_mbc1_oracle_ref|tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h"
    "cgb_mbc1_oracle_sha256|sha256:${_cgb_mbc1_oracle_sha256}"
    "cgb_mbc1_oracle_source_sha256|sha256:${_cgb_mbc1_oracle_sha256}"
    "cgb_mbc1_oracle_artifact_ref|cgb-mbc1-oracle.h"
    "cgb_mbc1_oracle_artifact_sha256|sha256:${_cgb_mbc1_oracle_sha256}"
    "cgb_mbc1_fixture_artifact_ref|cgb-mbc1-battery.gb"
    "cgb_mbc1_fixture_artifact_sha256|sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2"
    "cgb_mbc1_media_identity|gabbaboy-cgb-mbc1-battery-v1"
    "cgb_mbc1_media_extent|8192"
    "cgb_mbc1_preflight_marker|gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass"
    "cgb_mbc1_media_marker|gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass"
    "cgb_mbc1_admission_marker|gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass"
    "cgb_mbc1_refusal_marker|gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass"
    "cgb_mbc1_restart_marker|gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass"
    "cgb_mbc1_envelope_refusal_marker|gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass"
    "cgb_mbc1_recovery_marker|gabbaboy_source_cgb_mbc1_save_recovery: processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass"
    "cgb_mbc1_oracle_marker|gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass")
  set(_ok TRUE)
  set(_reason accepted)
  foreach(_spec IN LISTS _specs)
    string(REPLACE "|" ";" _parts "${_spec}")
    list(GET _parts 0 _key)
    list(GET _parts 1 _expected)
    gabbaboy_unique_value("${report}" "${_key}" _value _unique)
    if(NOT _unique OR NOT "${_value}" STREQUAL "${_expected}")
      set(_ok FALSE)
      set(_reason "battery-proof-field-mismatch-${_key}")
      break()
    endif()
  endforeach()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
  set("${output_reason}" "${_reason}" PARENT_SCOPE)
endfunction()

function(gabbaboy_expected_tests route output_tests output_markers output_result_key)
  if(route STREQUAL "source")
    set(_tests
      gabbaboy_feasibility
      gabbaboy_source_session
      gabbaboy_source_snapshot_replay
      gabbaboy_source_snapshot_capture
      gabbaboy_source_snapshot_refusals
      gabbaboy_source_snapshot_oracle_controls
      gabbaboy_source_snapshot_save_restart
      gabbaboy_source_snapshot_save_oracle_controls
      gabbaboy_source_battery_media
      gabbaboy_source_battery_refusals
      gabbaboy_source_save_restart
      gabbaboy_source_save_envelope_refusals
      gabbaboy_source_battery_oracle_controls
      gabbaboy_source_mbc5_media
      gabbaboy_source_mbc5_refusals
      gabbaboy_source_mbc5_save_restart
      gabbaboy_source_mbc5_save_envelope_refusals
      gabbaboy_source_mbc5_save_oracle_controls
      gabbaboy_source_input_stop
      gabbaboy_source_refusals
      gabbaboy_source_boundaries
      gabbaboy_source_oracle_controls
      gabbaboy_cgb_source_session
      gabbaboy_cgb_source_stop_compat
      gabbaboy_cgb_source_refusals
      gabbaboy_cgb_source_boundaries
      gabbaboy_source_cgb_mbc5_preflight
      gabbaboy_source_cgb_mbc5_media
      gabbaboy_source_cgb_mbc5_admission
      gabbaboy_source_cgb_mbc5_refusals
      gabbaboy_source_cgb_mbc5_save_restart
      gabbaboy_source_cgb_mbc5_save_envelope_refusals
      gabbaboy_source_cgb_mbc5_save_recovery
      gabbaboy_source_cgb_mbc5_save_oracle_controls
      gabbaboy_source_cgb_mbc1_preflight
      gabbaboy_source_cgb_mbc1_media
      gabbaboy_source_cgb_mbc1_admission
      gabbaboy_source_cgb_mbc1_refusals
      gabbaboy_source_cgb_mbc1_save_restart
      gabbaboy_source_cgb_mbc1_save_envelope_refusals
      gabbaboy_source_cgb_mbc1_save_recovery
      gabbaboy_source_cgb_mbc1_save_oracle_controls
      gabbaboy_cumulative_overflow)
    set(_markers
      "gabbaboy_feasibility|public_av source=c2a32389046334deaa2b3004b0bf1e2268777510"
      "gabbaboy_source_session|gabbaboy_source_session: source=c2a32389046334deaa2b3004b0bf1e2268777510 profile=gabbaboy-dmg-v1 configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass"
      "gabbaboy_source_snapshot_replay|gabbaboy_source_snapshot_replay: capability=default,null unloaded=invalid frame=2,3 restore=continuation stop-ceiling=restorable media-generation=changed-once,identical-stable result=pass"
      "gabbaboy_source_snapshot_capture|gabbaboy_source_snapshot_capture: size=198386 native=197874 preadvance=empty-and-imported-media-self-restore bounds=0,minus1,exact,plus1 zero-work=control-media-preserved caller-storage=overwritten result=pass"
      "gabbaboy_source_snapshot_refusals|gabbaboy_source_snapshot_refusals: vectors=46 status=exact checksum-repair=independent native-domain=GBBS-ram-enabled continuation=pre-frame,running,stopped media=full-span generation=receiver-local result=pass"
      "gabbaboy_source_snapshot_oracle_controls|gabbaboy_source_snapshot_oracle_controls: wrong=status,progress,input,video,audio,media-tail,generation refusal-failures=wrapper-refusal,native-refusal ordinary-exit=1"
      "gabbaboy_source_snapshot_save_restart|gabbaboy_source_snapshot_save_restart: producer-pid="
      "gabbaboy_source_snapshot_save_oracle_controls|gabbaboy_source_snapshot_save_oracle_controls: positive=writer,restorer wrong=restored-media,selected-envelope,acknowledgment,continuation ordinary-mismatch=1 positive-markers=absent result=pass"
      "gabbaboy_source_battery_media|gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass"
      "gabbaboy_source_battery_refusals|gabbaboy_source_battery_refusals: copy=0,8191,8192,8193 import=identity,extent,generation,advance replacement=loaded,unloaded,topology,content result=pass"
      "gabbaboy_source_save_restart|gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
      "gabbaboy_source_save_envelope_refusals|gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass"
      "gabbaboy_source_save_envelope_refusals|gabbaboy_source_save_failure_writer: prefix-write=failed-before-rename previous-envelope=exact previous-ack=exact stage-cleanup=pass result=pass"
      "gabbaboy_source_save_envelope_refusals|gabbaboy_source_save_recovery: fresh-restorer=imported-byte-1,continuation-2 import-before-advance=pass result=pass"
      "gabbaboy_source_input_stop|gabbaboy_source_input_stop: buttons=8 held=release=resume=stop,lockup=pass result=pass"
      "gabbaboy_source_refusals|gabbaboy_source_refusals: loaded,unloaded,content,media,snapshot=pass result=pass"
      "gabbaboy_source_boundaries|gabbaboy_source_boundaries: work=0,1,2 audio=0,1606..1610 video=159,160,161 overflow=multiply,add result=pass"
      "gabbaboy_source_oracle_controls|gabbaboy_source_oracle_controls: detected dmg=shade,channel,count,progress cgb=channel,mode,count,progress mismatches normal-exit=0 wrong-exit=1"
      "gabbaboy_source_battery_oracle_controls|gabbaboy_source_battery_oracle_controls: route=source wrong=progress,tail,identity ordinary-mismatch=1"
      "gabbaboy_cgb_source_session|gabbaboy_cgb_source_session: source=c2a32389046334deaa2b3004b0bf1e2268777510 profile=gabbaboy-cgb-v1 configuration=gabbaboy-cgb-default interval=140448 fixture=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac video=rgb24 input=A audio=stereo-s16 result=pass"
      "gabbaboy_cgb_source_stop_compat|gabbaboy_cgb_source_stop_compat: behavior=3 vblank-before-stop=zero-work buffers=unchanged result=pass"
      "gabbaboy_cgb_source_refusals|gabbaboy_cgb_source_refusals: modes=native,compat pgb,content,replacement,media,snapshot=pass result=pass"
      "gabbaboy_cgb_source_boundaries|gabbaboy_cgb_source_boundaries: video-stride=479,480 audio=1607,1608 extent=minus-one,exact overflow=multiply,add speed-switch=pass result=pass"
      "gabbaboy_source_mbc5_media|gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass"
      "gabbaboy_source_mbc5_refusals|gabbaboy_source_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,advance preservation=pass"
      "gabbaboy_source_mbc5_save_restart|gabbaboy_source_mbc5_save_restart_result: fixture-digest=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
      "gabbaboy_source_mbc5_save_restart|gabbaboy_source_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass"
      "gabbaboy_source_mbc5_save_envelope_refusals|gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
      "gabbaboy_source_mbc5_save_oracle_controls|gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass"
      "gabbaboy_source_cgb_mbc5_preflight|gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass"
      "gabbaboy_source_cgb_mbc5_media|gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass"
      "gabbaboy_source_cgb_mbc5_admission|gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass"
      "gabbaboy_source_cgb_mbc5_refusals|gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass"
      "gabbaboy_source_cgb_mbc5_save_restart|gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-pid="
      "gabbaboy_source_cgb_mbc5_save_envelope_refusals|gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
      "gabbaboy_source_cgb_mbc5_save_recovery|gabbaboy_source_cgb_mbc5_save_recovery: writer-pid="
      "gabbaboy_source_cgb_mbc5_save_oracle_controls|gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass"
      "gabbaboy_source_cgb_mbc1_preflight|gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass"
      "gabbaboy_source_cgb_mbc1_media|gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass"
      "gabbaboy_source_cgb_mbc1_admission|gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass"
      "gabbaboy_source_cgb_mbc1_refusals|gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass"
      "gabbaboy_source_cgb_mbc1_save_restart|gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-pid="
      "gabbaboy_source_cgb_mbc1_save_envelope_refusals|gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass"
      "gabbaboy_source_cgb_mbc1_save_recovery|gabbaboy_source_cgb_mbc1_save_recovery: writer-pid="
      "gabbaboy_source_cgb_mbc1_save_oracle_controls|gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass"
      "gabbaboy_cumulative_overflow|gabbaboy_cumulative_overflow: rejected-before-core result=pass")
    set(_result_key source_test_result)
  else()
    set(_tests
      gabbaboy_installed_session
      gabbaboy_installed_battery_media
      gabbaboy_installed_battery_refusals
      gabbaboy_installed_snapshot_replay
      gabbaboy_installed_snapshot_capture
      gabbaboy_installed_snapshot_refusals
      gabbaboy_installed_snapshot_oracle_controls
      gabbaboy_installed_snapshot_save_restart
      gabbaboy_installed_snapshot_save_oracle_controls
      gabbaboy_installed_save_restart
      gabbaboy_installed_save_envelope_refusals
      gabbaboy_installed_battery_oracle_controls
      gabbaboy_installed_mbc5_media
      gabbaboy_installed_mbc5_refusals
      gabbaboy_installed_mbc5_save_restart
      gabbaboy_installed_mbc5_save_envelope_refusals
      gabbaboy_installed_mbc5_oracle_controls
      gabbaboy_installed_input_stop
      gabbaboy_installed_refusals
      gabbaboy_installed_boundaries
      gabbaboy_installed_oracle_controls
      gabbaboy_installed_cgb_session
      gabbaboy_installed_cgb_refusals
      gabbaboy_installed_cgb_boundaries
      gabbaboy_installed_cgb_mbc5_preflight
      gabbaboy_installed_cgb_mbc5_media
      gabbaboy_installed_cgb_mbc5_admission
      gabbaboy_installed_cgb_mbc5_refusals
      gabbaboy_installed_cgb_mbc5_save_restart
      gabbaboy_installed_cgb_mbc5_save_envelope_refusals
      gabbaboy_installed_cgb_mbc5_save_recovery
      gabbaboy_installed_cgb_mbc5_save_oracle_controls
      gabbaboy_installed_cgb_mbc1_preflight
      gabbaboy_installed_cgb_mbc1_media
      gabbaboy_installed_cgb_mbc1_admission
      gabbaboy_installed_cgb_mbc1_refusals
      gabbaboy_installed_cgb_mbc1_save_restart
      gabbaboy_installed_cgb_mbc1_save_envelope_refusals
      gabbaboy_installed_cgb_mbc1_save_recovery
      gabbaboy_installed_cgb_mbc1_save_oracle_controls
      gabbaboy_installed_unsanitized_link)
    set(_markers
      "gabbaboy_installed_session|gabbaboy_source_session: source=c2a32389046334deaa2b3004b0bf1e2268777510 profile=gabbaboy-dmg-v1 configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass"
      "gabbaboy_installed_battery_media|gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass"
      "gabbaboy_installed_battery_refusals|gabbaboy_source_battery_refusals: copy=0,8191,8192,8193 import=identity,extent,generation,advance replacement=loaded,unloaded,topology,content result=pass"
      "gabbaboy_installed_snapshot_replay|gabbaboy_source_snapshot_replay: capability=default,null unloaded=invalid frame=2,3 restore=continuation stop-ceiling=restorable media-generation=changed-once,identical-stable result=pass"
      "gabbaboy_installed_snapshot_capture|gabbaboy_source_snapshot_capture: size=198386 native=197874 preadvance=empty-and-imported-media-self-restore bounds=0,minus1,exact,plus1 zero-work=control-media-preserved caller-storage=overwritten result=pass"
      "gabbaboy_installed_snapshot_refusals|gabbaboy_source_snapshot_refusals: vectors=46 status=exact checksum-repair=independent native-domain=GBBS-ram-enabled continuation=pre-frame,running,stopped media=full-span generation=receiver-local result=pass"
      "gabbaboy_installed_snapshot_oracle_controls|gabbaboy_source_snapshot_oracle_controls: wrong=status,progress,input,video,audio,media-tail,generation refusal-failures=wrapper-refusal,native-refusal ordinary-exit=1"
      "gabbaboy_installed_snapshot_save_restart|gabbaboy_source_snapshot_save_restart: producer-pid="
      "gabbaboy_installed_snapshot_save_oracle_controls|gabbaboy_source_snapshot_save_oracle_controls: positive=writer,restorer wrong=restored-media,selected-envelope,acknowledgment,continuation ordinary-mismatch=1 positive-markers=absent result=pass"
      "gabbaboy_installed_save_restart|gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
      "gabbaboy_installed_save_envelope_refusals|gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass"
      "gabbaboy_installed_save_envelope_refusals|gabbaboy_source_save_failure_writer: prefix-write=failed-before-rename previous-envelope=exact previous-ack=exact stage-cleanup=pass result=pass"
      "gabbaboy_installed_save_envelope_refusals|gabbaboy_source_save_recovery: fresh-restorer=imported-byte-1,continuation-2 import-before-advance=pass result=pass"
      "gabbaboy_installed_input_stop|gabbaboy_source_input_stop: buttons=8 held=release=resume=stop,lockup=pass result=pass"
      "gabbaboy_installed_refusals|gabbaboy_source_refusals: loaded,unloaded,content,media,snapshot=pass result=pass"
      "gabbaboy_installed_boundaries|gabbaboy_source_boundaries: work=0,1,2 audio=0,1606..1610 video=159,160,161 overflow=multiply,add result=pass"
      "gabbaboy_installed_oracle_controls|gabbaboy_source_oracle_controls: detected dmg=shade,channel,count,progress cgb=channel,mode,count,progress mismatches normal-exit=0 wrong-exit=1"
      "gabbaboy_installed_battery_oracle_controls|gabbaboy_installed_battery_oracle_controls: route=installed wrong=progress,tail,identity ordinary-mismatch=1"
      "gabbaboy_installed_cgb_session|gabbaboy_cgb_source_session: source=c2a32389046334deaa2b3004b0bf1e2268777510 profile=gabbaboy-cgb-v1 configuration=gabbaboy-cgb-default interval=140448 fixture=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac video=rgb24 input=A audio=stereo-s16 result=pass"
      "gabbaboy_installed_cgb_refusals|gabbaboy_cgb_source_refusals: modes=native,compat pgb,content,replacement,media,snapshot=pass result=pass"
      "gabbaboy_installed_cgb_boundaries|gabbaboy_cgb_source_boundaries: video-stride=479,480 audio=1607,1608 extent=minus-one,exact overflow=multiply,add speed-switch=pass result=pass"
      "gabbaboy_installed_mbc5_media|gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass"
      "gabbaboy_installed_mbc5_refusals|gabbaboy_source_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,advance preservation=pass"
      "gabbaboy_installed_mbc5_save_restart|gabbaboy_source_mbc5_save_restart_result: fixture-digest=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
      "gabbaboy_installed_mbc5_save_restart|gabbaboy_source_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass"
      "gabbaboy_installed_mbc5_save_envelope_refusals|gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
      "gabbaboy_installed_mbc5_oracle_controls|gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass"
      "gabbaboy_installed_cgb_mbc5_preflight|gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass"
      "gabbaboy_installed_cgb_mbc5_media|gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass"
      "gabbaboy_installed_cgb_mbc5_admission|gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass"
      "gabbaboy_installed_cgb_mbc5_refusals|gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass"
      "gabbaboy_installed_cgb_mbc5_save_restart|gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-pid="
      "gabbaboy_installed_cgb_mbc5_save_envelope_refusals|gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
      "gabbaboy_installed_cgb_mbc5_save_recovery|gabbaboy_source_cgb_mbc5_save_recovery: writer-pid="
      "gabbaboy_installed_cgb_mbc5_save_oracle_controls|gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass"
      "gabbaboy_installed_cgb_mbc1_preflight|gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass"
      "gabbaboy_installed_cgb_mbc1_media|gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass"
      "gabbaboy_installed_cgb_mbc1_admission|gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass"
      "gabbaboy_installed_cgb_mbc1_refusals|gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass"
      "gabbaboy_installed_cgb_mbc1_save_restart|gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-pid="
      "gabbaboy_installed_cgb_mbc1_save_envelope_refusals|gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass"
      "gabbaboy_installed_cgb_mbc1_save_recovery|gabbaboy_source_cgb_mbc1_save_recovery: writer-pid="
      "gabbaboy_installed_cgb_mbc1_save_oracle_controls|gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass"
      "gabbaboy_installed_unsanitized_link|gabbaboy_source_session: source=c2a32389046334deaa2b3004b0bf1e2268777510 profile=gabbaboy-dmg-v1 configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass")
    set(_result_key installed_test_result)
  endif()
  set("${output_tests}" "${_tests}" PARENT_SCOPE)
  set("${output_markers}" "${_markers}" PARENT_SCOPE)
  set("${output_result_key}" "${_result_key}" PARENT_SCOPE)
endfunction()

function(gabbaboy_validate_route root report_path route output_ok output_reason)
  set(_ok TRUE)
  set(_reason accepted)
  if(NOT EXISTS "${report_path}" OR IS_DIRECTORY "${report_path}" OR
      IS_SYMLINK "${report_path}")
    set(_ok FALSE)
    set(_reason report-missing-or-unsafe)
  else()
    file(READ "${report_path}" _report)
  endif()

  set(_expected_fields
    "format|libfuturo-gabbaboy-${route}-route-v1"
    "route|${route}"
    "route_status|passed"
    "source_commit|${GABBABOY_EXPECTED_SOURCE_COMMIT}"
    "source_worktree_fingerprint|sha256:${GABBABOY_EXPECTED_SOURCE_FINGERPRINT}"
    "core_origin|https://github.com/szTheory/gabbaboy.git"
    "core_version|0.5.0"
    "core_revision|c2a32389046334deaa2b3004b0bf1e2268777510"
    "profile|gabbaboy-dmg-v1"
    "configuration|gabbaboy-dmg-default"
    "fixture_bytes|32768"
    "fixture_sha256|sha256:50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db"
    "cgb_profile|gabbaboy-cgb-v1"
    "cgb_configuration|gabbaboy-cgb-default"
    "cgb_fixture_bytes|32768"
    "cgb_fixture_sha256|sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac"
    "compatibility_fixture_bytes|32768"
    "compatibility_fixture_sha256|sha256:50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db"
    "target|Darwin/arm64"
    "ctest_exit|0"
    "ctest_signal|none"
    "ctest_timed_out|no")
  foreach(_spec IN LISTS _expected_fields)
    string(REPLACE "|" ";" _parts "${_spec}")
    list(GET _parts 0 _key)
    list(GET _parts 1 _expected)
    gabbaboy_require_value("${_report}" "${_key}" "${_expected}" _field_ok _field_reason)
    if(NOT _field_ok)
      set(_ok FALSE)
      set(_reason "${route}-${_field_reason}")
      break()
    endif()
  endforeach()

  if(_ok)
    gabbaboy_battery_proof_fields("${_report}" "${route}"
      _battery_fields_ok _battery_fields_reason)
    if(NOT _battery_fields_ok)
      set(_ok FALSE)
      set(_reason "${_battery_fields_reason}")
    endif()
  endif()

  if(_ok)
    gabbaboy_unique_value("${_report}" suite_ctest_exit _suite_ctest_exit _suite_exit_unique)
    gabbaboy_unique_value("${_report}" suite_ctest_signal _suite_ctest_signal _suite_signal_unique)
    gabbaboy_unique_value("${_report}" suite_ctest_timed_out _suite_ctest_timed_out _suite_timeout_unique)
    if(NOT _suite_exit_unique OR NOT _suite_ctest_exit MATCHES "^[0-9]+$" OR
        NOT _suite_signal_unique OR
        NOT _suite_ctest_signal MATCHES "^(none|INT|TERM|HUP|QUIT)$" OR
        NOT _suite_timeout_unique OR
        NOT _suite_ctest_timed_out MATCHES "^(yes|no)$")
      set(_ok FALSE)
      set(_reason "${route}-suite-ctest-status-malformed")
    endif()
  endif()

  if(_ok)
    gabbaboy_unique_value("${_report}" build_id _build_id _build_id_unique)
    string(LENGTH "${_build_id}" _build_id_length)
    if(NOT _build_id_unique OR NOT _build_id MATCHES "^sha256:[0-9a-f]+$" OR
        NOT _build_id_length EQUAL 71)
      set(_ok FALSE)
      set(_reason "${route}-build-identity-malformed")
    endif()
  endif()

  if(_ok AND route STREQUAL "installed")
    foreach(_spec IN ITEMS
        "consumer_stage_exit|0" "consumer_stage_signal|none"
        "consumer_stage_timed_out|no"
        "isolation_stage|gabbaboy-downstream checked_paths=checkout,build,staging outside_read=passed,passed,passed child_read=denied,denied,denied availability=unavailable,unavailable,unavailable result=passed")
      string(REPLACE "|" ";" _parts "${_spec}")
      list(GET _parts 0 _key)
      list(GET _parts 1 _expected)
      gabbaboy_require_value("${_report}" "${_key}" "${_expected}" _field_ok _field_reason)
      if(NOT _field_ok)
        set(_ok FALSE)
        set(_reason "installed-${_field_reason}")
        break()
      endif()
    endforeach()
  endif()

  if(_ok)
    gabbaboy_expected_tests("${route}" _tests _markers _result_key)
    gabbaboy_unique_value("${_report}" test_count _test_count _count_unique)
    list(LENGTH _tests _expected_count)
    if(NOT _count_unique OR NOT "${_test_count}" STREQUAL "${_expected_count}")
      set(_ok FALSE)
      set(_reason "${route}-test-count-mismatch")
    endif()
    if(_ok)
      set(_actual_results)
      string(REPLACE "\r" "" _normalized_report "${_report}")
      string(REPLACE "\n" ";" _report_lines "${_normalized_report}")
      foreach(_line IN LISTS _report_lines)
        if(_line MATCHES "^${_result_key}=(.*)$")
          list(APPEND _actual_results "${CMAKE_MATCH_1}")
        endif()
      endforeach()
      set(_expected_results)
      foreach(_test IN LISTS _tests)
        list(APPEND _expected_results "${_test}|passed")
      endforeach()
      list(SORT _actual_results)
      list(SORT _expected_results)
      if(NOT _actual_results STREQUAL _expected_results)
        set(_ok FALSE)
        set(_reason "${route}-test-result-inventory-mismatch")
      endif()
    endif()
  endif()

  if(_ok)
    if(route STREQUAL "source")
      set(_expected_artifacts
        "libfuturo_archive_ref|libfuturo_archive_sha256|liblibfuturo.a"
        "gabbaboy_archive_ref|gabbaboy_archive_sha256|_deps/gabbaboy-build/libgabbaboy_core.a"
        "probe_executable_ref|probe_executable_sha256|gabbaboy_probe"
        "consumer_executable_ref|consumer_executable_sha256|gabbaboy_source_consumer")
    else()
      set(_expected_artifacts
        "libfuturo_archive_ref|libfuturo_archive_sha256|liblibfuturo.a"
        "gabbaboy_archive_ref|gabbaboy_archive_sha256|libgabbaboy_core.a"
        "consumer_executable_ref|consumer_executable_sha256|gabbaboy_installed_consumer"
        "unsanitized_link_executable_ref|unsanitized_link_executable_sha256|gabbaboy_installed_link_check")
    endif()
    foreach(_spec IN LISTS _expected_artifacts)
      string(REPLACE "|" ";" _parts "${_spec}")
      list(GET _parts 0 _ref_key)
      list(GET _parts 1 _hash_key)
      list(GET _parts 2 _expected_ref)
      gabbaboy_safe_artifact("${root}" "${_report}" "${_ref_key}" "${_hash_key}"
        "${_expected_ref}" _artifact_ok)
      if(NOT _artifact_ok)
        set(_ok FALSE)
        set(_reason "${route}-artifact-mismatch-${_ref_key}")
        break()
      endif()
    endforeach()
  endif()

  if(_ok)
    foreach(_spec IN ITEMS
        "cgb_mbc1_fixture_artifact_ref|cgb_mbc1_fixture_artifact_sha256|cgb-mbc1-battery.gb"
        "cgb_mbc1_fixture_builder_artifact_ref|cgb_mbc1_fixture_builder_artifact_sha256|cgb-mbc1-fixture-builder.h"
        "cgb_mbc1_fixture_check_artifact_ref|cgb_mbc1_fixture_check_artifact_sha256|cgb-mbc1-fixture-check.c"
        "cgb_mbc1_oracle_artifact_ref|cgb_mbc1_oracle_artifact_sha256|cgb-mbc1-oracle.h")
      string(REPLACE "|" ";" _parts "${_spec}")
      list(GET _parts 0 _ref_key)
      list(GET _parts 1 _hash_key)
      list(GET _parts 2 _expected_ref)
      gabbaboy_safe_artifact("${root}" "${_report}" "${_ref_key}" "${_hash_key}"
        "${_expected_ref}" _artifact_ok)
      if(NOT _artifact_ok)
        set(_ok FALSE)
        set(_reason "${route}-cgb-mbc1-artifact-mismatch-${_ref_key}")
        break()
      endif()
    endforeach()
  endif()

  if(_ok AND route STREQUAL "installed")
    gabbaboy_unique_value("${_report}" gabbaboy_archive_sha256
      _installed_core_hash _installed_core_hash_unique)
    if(_installed_core_hash_unique AND
        _installed_core_hash MATCHES "^sha256:[0-9a-f]+$")
      set(_expected_package_identity
        "gabbaboy-0.5.0@c2a32389046334deaa2b3004b0bf1e2268777510/archive=${_installed_core_hash}")
    else()
      set(_expected_package_identity "invalid")
    endif()
    gabbaboy_require_value("${_report}" installed_package_identity
      "${_expected_package_identity}" _package_identity_ok _package_identity_reason)
    if(NOT _package_identity_ok)
      set(_ok FALSE)
      set(_reason "installed-package-identity-mismatch")
    endif()
  endif()

  if(_ok AND route STREQUAL "installed")
    set(_installed_artifacts
      "package_resolution_ref|package_resolution_sha256|package-resolution.txt"
      "ctest_inventory_ref|ctest_inventory_sha256|installed-consumer.inventory.json"
      "libfuturo_config_ref|libfuturo_config_sha256|libfuturoConfig.cmake"
      "gabbaboy_config_ref|gabbaboy_config_sha256|GabbaBoyConfig.cmake")
    foreach(_spec IN LISTS _installed_artifacts)
      string(REPLACE "|" ";" _parts "${_spec}")
      list(GET _parts 0 _ref_key)
      list(GET _parts 1 _hash_key)
      list(GET _parts 2 _expected_ref)
      gabbaboy_safe_artifact("${root}" "${_report}" "${_ref_key}" "${_hash_key}"
        "${_expected_ref}" _artifact_ok)
      if(NOT _artifact_ok)
        set(_ok FALSE)
        set(_reason "installed-artifact-mismatch-${_ref_key}")
        break()
      endif()
    endforeach()
    if(_ok)
      set(_package_resolution "${root}/package-resolution.txt")
      file(READ "${_package_resolution}" _resolution)
      gabbaboy_validate_package_resolution("${_resolution}"
        _resolution_ok _resolution_reason)
      if(NOT _resolution_ok)
        set(_ok FALSE)
        set(_reason "${_resolution_reason}")
      endif()
    endif()
    if(_ok)
      gabbaboy_validate_evidence_rows("${root}" "${_report}" _evidence_ok)
      if(NOT _evidence_ok)
        set(_ok FALSE)
        set(_reason installed-evidence-rows-invalid)
      endif()
    endif()
  endif()

  if(_ok)
    set(_log_ref ctest_log_ref)
    set(_log_hash ctest_log_sha256)
    set(_junit_ref ctest_junit_ref)
    set(_junit_hash ctest_junit_sha256)
    set(_process_ref ctest_process_ref)
    set(_process_hash ctest_process_sha256)
    if(route STREQUAL "source")
      set(_log_file ctest-output.log)
      set(_junit_file ctest-results.junit.xml)
      set(_inventory_ref ctest_inventory_ref)
      set(_inventory_hash ctest_inventory_sha256)
      set(_inventory_file ctest-inventory.json)
      set(_process_file ctest-process-facts.txt)
    else()
      set(_log_file installed-consumer.log)
      set(_junit_file installed-consumer.junit.xml)
      set(_inventory_file installed-consumer.inventory.json)
      set(_process_file installed-consumer.process-facts.txt)
    endif()
    foreach(_spec IN ITEMS
        "${_log_ref}|${_log_hash}|${_log_file}"
        "${_junit_ref}|${_junit_hash}|${_junit_file}")
      string(REPLACE "|" ";" _parts "${_spec}")
      list(GET _parts 0 _ref_key)
      list(GET _parts 1 _hash_key)
      list(GET _parts 2 _expected_ref)
      gabbaboy_safe_artifact("${root}" "${_report}" "${_ref_key}" "${_hash_key}"
        "${_expected_ref}" _artifact_ok)
      if(NOT _artifact_ok)
        set(_ok FALSE)
        set(_reason "${route}-ctest-artifact-mismatch-${_ref_key}")
        break()
      endif()
    endforeach()
    if(_ok AND route STREQUAL "source")
      gabbaboy_safe_artifact("${root}" "${_report}" "${_inventory_ref}"
        "${_inventory_hash}" "${_inventory_file}" _artifact_ok)
      if(NOT _artifact_ok)
        set(_ok FALSE)
        set(_reason source-ctest-inventory-mismatch)
      endif()
    endif()
    if(_ok)
      gabbaboy_unique_value("${_report}" "${_process_ref}" _process_relative _process_ref_unique)
      gabbaboy_unique_value("${_report}" "${_process_hash}" _process_expected_hash _process_hash_unique)
      set(_process_path "${root}/${_process_relative}")
      if(NOT _process_ref_unique OR NOT _process_hash_unique OR
          NOT _process_relative STREQUAL "${_process_file}" OR
          IS_ABSOLUTE "${_process_relative}" OR
          _process_relative MATCHES "(^|/)\\.\\.(/|$)" OR
          NOT EXISTS "${_process_path}" OR IS_DIRECTORY "${_process_path}" OR
          IS_SYMLINK "${_process_path}")
        set(_ok FALSE)
        set(_reason "${route}-ctest-process-evidence-missing")
      else()
        file(SHA256 "${_process_path}" _process_actual_hash)
        if(NOT "sha256:${_process_actual_hash}" STREQUAL "${_process_expected_hash}")
          set(_ok FALSE)
          set(_reason "${route}-ctest-process-evidence-hash-mismatch")
        endif()
      endif()
    endif()
    if(_ok)
      set(_process_facts "${root}/${_process_file}")
      file(READ "${_process_facts}" _facts)
      gabbaboy_unique_value("${_facts}" exit_status _facts_exit _facts_exit_unique)
      gabbaboy_unique_value("${_facts}" signal _facts_signal _facts_signal_unique)
      gabbaboy_unique_value("${_facts}" timed_out _facts_timed_out _facts_timeout_unique)
      gabbaboy_unique_value("${_report}" suite_ctest_exit _reported_suite_exit _reported_suite_exit_unique)
      gabbaboy_unique_value("${_report}" suite_ctest_signal _reported_suite_signal _reported_suite_signal_unique)
      gabbaboy_unique_value("${_report}" suite_ctest_timed_out _reported_suite_timed_out _reported_suite_timeout_unique)
      if(NOT _facts_exit_unique OR NOT _facts_exit MATCHES "^[0-9]+$" OR
          NOT _facts_signal_unique OR
          NOT _facts_signal MATCHES "^(none|INT|TERM|HUP|QUIT)$" OR
          NOT _facts_timeout_unique OR NOT _facts_timed_out MATCHES "^(yes|no)$")
        set(_ok FALSE)
        set(_reason "${route}-ctest-process-evidence-malformed")
      elseif(NOT _reported_suite_exit_unique OR
          NOT _reported_suite_signal_unique OR NOT _reported_suite_timeout_unique OR
          NOT "${_facts_exit}" STREQUAL "${_reported_suite_exit}" OR
          NOT "${_facts_signal}" STREQUAL "${_reported_suite_signal}" OR
          NOT "${_facts_timed_out}" STREQUAL "${_reported_suite_timed_out}")
        set(_ok FALSE)
        set(_reason "${route}-ctest-process-evidence-mismatch")
      elseif(NOT "${_facts_signal}" STREQUAL "none" OR
          NOT "${_facts_timed_out}" STREQUAL "no" OR
          (route STREQUAL "installed" AND NOT "${_facts_exit}" STREQUAL "0"))
        # The source route is scoped to its own required passing CTest cases; a
        # different test in the same full-suite invocation may fail. The
        # installed route runs its own isolated CTest invocation, so it must
        # still have a successful process exit.
        set(_ok FALSE)
        set(_reason "${route}-ctest-process-not-successful")
      endif()
    endif()
  endif()

  if(_ok)
    set(_junit_path "${root}/${_junit_file}")
    set(_log_path "${root}/${_log_file}")
    set(_inventory_path "${root}/${_inventory_file}")
    file(READ "${_junit_path}" _junit)
    file(READ "${_log_path}" _log)
    file(READ "${_inventory_path}" _inventory)
    file(READ "${root}/${_process_file}" _facts)
    gabbaboy_validate_consumer_execution("${route}" "${root}" "${_report}"
      "${_inventory}" "${_facts}" _execution_ok _execution_reason)
    if(NOT _execution_ok)
      set(_ok FALSE)
      set(_reason "${_execution_reason}")
    endif()
    string(REPLACE "\r" "" _normalized_log "${_log}")
    string(REPLACE "\n" ";" _log_lines "${_normalized_log}")
    set(_current_test "")
    set(_build_id_marker_count 0)
    set(_source_session_build_id_count 0)
    set(_installed_session_build_id_count 0)
    set(_installed_link_build_id_count 0)
    set(_build_id_marker_mismatch FALSE)
    foreach(_line IN LISTS _log_lines)
      if(_line MATCHES "^ *Start +[0-9]+: ([A-Za-z0-9_]+) *$")
        set(_current_test "${CMAKE_MATCH_1}")
      endif()
      if(_line MATCHES "^([0-9]+: )?gabbaboy_build_id: ([^ ]+)$")
        math(EXPR _build_id_marker_count "${_build_id_marker_count} + 1")
        set(_marker_build_id "${CMAKE_MATCH_2}")
        if(NOT _marker_build_id STREQUAL "${_build_id}")
          set(_build_id_marker_mismatch TRUE)
        endif()
        if(route STREQUAL "source")
          if(_current_test STREQUAL "gabbaboy_source_session")
            math(EXPR _source_session_build_id_count
              "${_source_session_build_id_count} + 1")
          else()
            set(_build_id_marker_mismatch TRUE)
          endif()
        elseif(_current_test STREQUAL "gabbaboy_installed_session")
          math(EXPR _installed_session_build_id_count
            "${_installed_session_build_id_count} + 1")
        elseif(_current_test STREQUAL "gabbaboy_installed_unsanitized_link")
          math(EXPR _installed_link_build_id_count
            "${_installed_link_build_id_count} + 1")
        else()
          set(_build_id_marker_mismatch TRUE)
        endif()
      elseif(_line MATCHES "gabbaboy_build_id:")
        set(_build_id_marker_mismatch TRUE)
      endif()
    endforeach()
    if(route STREQUAL "source")
      if(NOT _build_id_marker_count EQUAL 1 OR
          NOT _source_session_build_id_count EQUAL 1)
        set(_build_id_marker_mismatch TRUE)
      endif()
    elseif(NOT _build_id_marker_count EQUAL 2 OR
        NOT _installed_session_build_id_count EQUAL 1 OR
        NOT _installed_link_build_id_count EQUAL 1)
      set(_build_id_marker_mismatch TRUE)
    endif()
    if(_build_id_marker_mismatch)
      set(_ok FALSE)
      set(_reason "${route}-build-identity-log-mismatch")
    endif()
    foreach(_test IN LISTS _tests)
      gabbaboy_junit_case_passed("${_junit}" "${_test}" _case_ok)
      if(NOT _case_ok)
        set(_ok FALSE)
        set(_reason "${route}-junit-case-not-passed-${_test}")
        break()
      endif()
      string(REGEX MATCHALL "\"name\"[ \t]*:[ \t]*\"${_test}\"" _inventory_hits "${_inventory}")
      list(LENGTH _inventory_hits _inventory_count)
      if(NOT _inventory_count EQUAL 1)
        set(_ok FALSE)
        set(_reason "${route}-test-registration-missing-or-duplicate-${_test}")
        break()
      endif()
    endforeach()
    if(_ok)
      foreach(_spec IN LISTS _markers)
        string(REPLACE "|" ";" _parts "${_spec}")
        list(GET _parts 0 _test_name)
        list(GET _parts 1 _marker)
        gabbaboy_log_contains_test_marker("${_log}" "${_test_name}"
          "${_marker}" _marker_attributed)
        if(NOT _marker_attributed)
          set(_ok FALSE)
          set(_reason "${route}-expected-consumer-marker-missing-or-misattributed-${_test_name}")
          break()
        endif()
      endforeach()
    endif()
    if(_ok AND route STREQUAL "installed")
      # The installed save-restart case is a separate-process proof, not merely
      # a test name plus a prefix marker. Bind its full recovery semantics and
      # require distinct producer/restorer process identities.
      set(_snapshot_restart_pattern
        "gabbaboy_source_snapshot_save_restart: producer-pid=([0-9]+) restorer-pid=([0-9]+) fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a import-before-advance=pass restore-before-advance=pass selected-r3=exact pre-rename=failed r3-envelope=exact r3-ack=exact live-r2=exact stage-cleanup=pass r2-restaged=pass r2-reopen-before-ack=pass continuation=literal result=pass")
      string(REGEX MATCHALL "${_snapshot_restart_pattern}" _snapshot_restart_hits
        "${_log}")
      list(LENGTH _snapshot_restart_hits _snapshot_restart_count)
      if(NOT _snapshot_restart_count EQUAL 1)
        set(_ok FALSE)
        set(_reason
          "installed-snapshot-save-restart-semantics-missing-or-duplicate")
      else()
        list(GET _snapshot_restart_hits 0 _snapshot_restart_hit)
        string(REGEX MATCH
          "producer-pid=([0-9]+) restorer-pid=([0-9]+)"
          _snapshot_restart_pids "${_snapshot_restart_hit}")
        if(NOT _snapshot_restart_pids OR
            CMAKE_MATCH_1 STREQUAL CMAKE_MATCH_2)
          set(_ok FALSE)
          set(_reason "installed-snapshot-save-restart-processes-not-distinct")
        endif()
      endif()
    endif()
    if(_ok)
      gabbaboy_cgb_mbc5_process_markers_valid("${_log}" _cgb_process_markers_ok)
      if(NOT _cgb_process_markers_ok)
        set(_ok FALSE)
        set(_reason "${route}-cgb-mbc5-process-identities-missing-or-not-distinct")
      endif()
    endif()
    if(_ok)
      gabbaboy_cgb_mbc1_process_markers_valid("${_log}" _cgb_mbc1_process_markers_ok)
      if(NOT _cgb_mbc1_process_markers_ok)
        set(_ok FALSE)
        set(_reason "${route}-cgb-mbc1-process-identities-missing-or-not-distinct")
      endif()
    endif()
  endif()

  if(_ok)
    gabbaboy_identity_sidecar_matches("${report_path}" "${route}" _identity_ok)
    if(NOT _identity_ok)
      set(_ok FALSE)
      set(_reason "${route}-report-identity-mismatch")
    endif()
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
  set("${output_reason}" "${_reason}" PARENT_SCOPE)
endfunction()

function(gabbaboy_validate_pair source_root source_report installed_root installed_report
    expected_commit expected_fingerprint output_ok output_reason)
  set(_ok FALSE)
  set(_reason source-report-invalid)
  gabbaboy_validate_route("${source_root}" "${source_report}" source _source_ok _source_reason)
  if(_source_ok)
    gabbaboy_validate_route("${installed_root}" "${installed_report}" installed
      _installed_ok _installed_reason)
    if(_installed_ok)
      file(READ "${source_report}" _source)
      file(READ "${installed_report}" _installed)
      # Compare route identities, not archive bytes: macOS CMake install runs
      # ranlib on copied static archives. Each route independently verifies its
      # recorded archive hashes against the artifacts it retains.
      set(_pair_fields source_commit source_worktree_fingerprint core_origin
        core_version core_revision profile configuration fixture_bytes fixture_sha256
        battery_fixture_bytes battery_fixture_sha256 battery_media_identity
        battery_media_extent dmg_behavior_revision mbc5_fixture_bytes
        mbc5_fixture_sha256 mbc5_fixture_provenance_ref
        mbc5_fixture_provenance_sha256 fixture_license
        fixture_license_sha256 mbc5_media_identity mbc5_media_extent
        cgb_mbc5_api_revision cgb_mbc5_behavior_revision cgb_mbc5_profile
        cgb_mbc5_configuration cgb_mbc5_fixture_bytes cgb_mbc5_fixture_sha256
        cgb_mbc5_fixture_ref cgb_mbc5_fixture_builder_ref
        cgb_mbc5_fixture_builder_sha256 cgb_mbc5_fixture_check_ref
        cgb_mbc5_fixture_check_sha256 cgb_mbc5_oracle_ref
        cgb_mbc5_oracle_sha256 cgb_mbc5_media_identity cgb_mbc5_media_extent
        cgb_mbc1_api_revision cgb_mbc1_behavior_revision cgb_mbc1_profile
        cgb_mbc1_configuration cgb_mbc1_fixture_bytes cgb_mbc1_fixture_sha256
        cgb_mbc1_fixture_ref cgb_mbc1_fixture_builder_ref
        cgb_mbc1_fixture_builder_sha256 cgb_mbc1_fixture_builder_source_sha256
        cgb_mbc1_fixture_builder_artifact_ref cgb_mbc1_fixture_builder_artifact_sha256
        cgb_mbc1_fixture_check_ref cgb_mbc1_fixture_check_sha256
        cgb_mbc1_fixture_check_source_sha256 cgb_mbc1_fixture_check_artifact_ref
        cgb_mbc1_fixture_check_artifact_sha256 cgb_mbc1_oracle_ref
        cgb_mbc1_oracle_sha256 cgb_mbc1_oracle_source_sha256
        cgb_mbc1_oracle_artifact_ref cgb_mbc1_oracle_artifact_sha256
        cgb_mbc1_fixture_artifact_ref cgb_mbc1_fixture_artifact_sha256
        cgb_mbc1_media_identity cgb_mbc1_media_extent
        target build_id)
      set(_ok TRUE)
      set(_reason accepted)
      foreach(_key IN LISTS _pair_fields)
        gabbaboy_unique_value("${_source}" "${_key}" _source_value _source_unique)
        gabbaboy_unique_value("${_installed}" "${_key}" _installed_value _installed_unique)
        if(NOT _source_unique OR NOT _installed_unique OR
            NOT "${_source_value}" STREQUAL "${_installed_value}")
          set(_ok FALSE)
          set(_reason "source-installed-identity-mismatch-${_key}")
          break()
        endif()
      endforeach()
      if(_ok)
        gabbaboy_unique_value("${_source}" consumer_executable_sha256
          _source_consumer_hash _source_consumer_hash_unique)
        gabbaboy_unique_value("${_installed}" consumer_executable_sha256
          _installed_consumer_hash _installed_consumer_hash_unique)
        if(NOT _source_consumer_hash_unique OR
            NOT _installed_consumer_hash_unique OR
            "${_source_consumer_hash}" STREQUAL "${_installed_consumer_hash}")
          set(_ok FALSE)
          set(_reason "source-installed-consumer-executable-not-distinct")
        endif()
      endif()
      if(_ok)
        gabbaboy_unique_value("${_source}" source_commit _commit _commit_unique)
        gabbaboy_unique_value("${_source}" source_worktree_fingerprint _fingerprint _fingerprint_unique)
        if(NOT _commit_unique OR NOT _fingerprint_unique OR
            NOT "${_commit}" STREQUAL "${expected_commit}" OR
            NOT "${_fingerprint}" STREQUAL "sha256:${expected_fingerprint}")
          set(_ok FALSE)
          set(_reason expected-source-identity-mismatch)
        endif()
      endif()
    else()
      set(_reason "installed-${_installed_reason}")
    endif()
  else()
    set(_reason "source-${_source_reason}")
  endif()
  set("${output_ok}" "${_ok}" PARENT_SCOPE)
  set("${output_reason}" "${_reason}" PARENT_SCOPE)
endfunction()
