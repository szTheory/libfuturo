cmake_minimum_required(VERSION 3.25)
if(NOT DEFINED PROJECT_ROOT AND DEFINED LIBFUTURO_SOURCE_DIR)
  set(PROJECT_ROOT "${LIBFUTURO_SOURCE_DIR}")
endif()
if(NOT DEFINED LIBFUTURO_SOURCE_DIR AND DEFINED PROJECT_ROOT)
  set(LIBFUTURO_SOURCE_DIR "${PROJECT_ROOT}")
endif()
if(NOT DEFINED PROJECT_ROOT OR
    NOT EXISTS "${PROJECT_ROOT}/cmake/ValidateGabbaBoyResults.cmake")
  message(FATAL_ERROR "PROJECT_ROOT must identify the LibFuturo checkout")
endif()
set(GABBABOY_EXPECTED_SOURCE_COMMIT
  "0123456789abcdef0123456789abcdef01234567")
set(GABBABOY_EXPECTED_SOURCE_FINGERPRINT
  "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef")
include("${PROJECT_ROOT}/cmake/ValidateGabbaBoyResults.cmake")
file(READ "${PROJECT_ROOT}/scripts/check.sh" _canonical_check_script)
set(_synthetic_fixture_dir "${PROJECT_ROOT}/build/gabbaboy-result-controls")
set(_synthetic_fixture "${_synthetic_fixture_dir}/cgb-mbc1-battery.gb")
execute_process(
  COMMAND bash "${PROJECT_ROOT}/scripts/check-gabbaboy-cgb-mbc1-preflight.sh"
    --fixture-only "${_synthetic_fixture}"
  RESULT_VARIABLE _fixture_status
  OUTPUT_VARIABLE _fixture_output
  ERROR_VARIABLE _fixture_error)
if(NOT _fixture_status EQUAL 0)
  message(FATAL_ERROR
    "could not generate synthetic-control MBC1 fixture: ${_fixture_output}${_fixture_error}")
endif()
file(SHA256 "${_synthetic_fixture}" _cgb_mbc1_fixture_hash)

# The validator's required test list is the inventory authority. Protect the
# canonical producer from stale 16-, 19-, 27-, 29-, and 33-test markers and confirm the
# CTest/relocation markers agree with its current source and installed routes.
gabbaboy_expected_tests(source _expected_source_tests
  _expected_source_markers _expected_source_result_key)
list(LENGTH _expected_source_tests _expected_source_count)
if(NOT _expected_source_count EQUAL 43)
  message(FATAL_ERROR
    "source route inventory changed unexpectedly: expected 43, found ${_expected_source_count}")
endif()
gabbaboy_expected_tests(installed _expected_installed_tests
  _expected_installed_markers _expected_installed_result_key)
list(LENGTH _expected_installed_tests _expected_installed_count)
if(NOT _expected_installed_count EQUAL 41)
  message(FATAL_ERROR
    "installed route inventory changed unexpectedly: expected 41, found ${_expected_installed_count}")
endif()
file(READ "${PROJECT_ROOT}/CMakeLists.txt" _canonical_cmake)
file(READ "${PROJECT_ROOT}/tests/installed-consumer/relocate-gabbaboy.sh"
  _relocation_script)
execute_process(
  COMMAND sh
    "${PROJECT_ROOT}/tests/installed-consumer/relocate-gabbaboy.sh"
    --check-ctest-pass-parser
  RESULT_VARIABLE _ctest_parser_status
  OUTPUT_VARIABLE _ctest_parser_output
  ERROR_VARIABLE _ctest_parser_error)
if(NOT _ctest_parser_status EQUAL 0 OR
   NOT _ctest_parser_output MATCHES "gabbaboy_ctest_pass_parser:.*result=pass")
  message(FATAL_ERROR
    "installed CTest pass parser control failed: ${_ctest_parser_output}${_ctest_parser_error}")
endif()
foreach(_candidate_count IN ITEMS 16 19 27 29 33 41)
  set(_candidate_marker
    "gabbaboy_installed_consumer|gabbaboy_installed_consumer: route=installed tests=${_candidate_count} result=pass")
  string(FIND "${_canonical_check_script}" "${_candidate_marker}" _check_marker_offset)
  if("${_candidate_count}" STREQUAL "${_expected_installed_count}")
    if(_check_marker_offset EQUAL -1)
      message(FATAL_ERROR
        "scripts/check.sh must accept the ${_candidate_count}-test installed result marker")
    endif()
  elseif(NOT _check_marker_offset EQUAL -1)
    message(FATAL_ERROR
      "scripts/check.sh still accepts the stale ${_candidate_count}-test installed result marker")
  endif()
endforeach()
foreach(_producer_marker IN ITEMS
    "gabbaboy_installed_consumer: route=installed tests=${_expected_installed_count} result=pass"
    "installed_tests=${_expected_installed_count}"
    "test_count=${_expected_installed_count}")
  if(_producer_marker MATCHES "^gabbaboy_installed_consumer:")
    set(_producer_script "${_canonical_cmake}")
  else()
    set(_producer_script "${_relocation_script}")
  endif()
  string(FIND "${_producer_script}" "${_producer_marker}" _producer_marker_offset)
  if(_producer_marker_offset EQUAL -1)
    message(FATAL_ERROR
      "installed CTest/relocation inventory is missing marker ${_producer_marker}")
  endif()
endforeach()

# Keep the canonical producer wired to the validator's newly required MBC5
# fields. The positive/negative report fixtures below exercise validation but
# cannot detect a missing field in scripts/check.sh itself.
foreach(_producer_contract IN ITEMS
    "tests=[0-9]+ result=pass report="
    "mbc5_fixture_bytes=32768"
    "mbc5_fixture_provenance_ref=tests/installed-consumer/gabbaboy_mbc5_fixture.h"
    "fixture_license=Apache-2.0"
    "mbc5_media_identity=gabbaboy-dmg-mbc5-battery-v1"
    "gabbaboy_source_mbc5_profile"
    "gabbaboy_source_mbc5_admission"
    "gabbaboy_source_mbc5_save_oracle_controls"
    "cgb_mbc5_api_revision=1"
    "cgb_mbc5_behavior_revision=3"
    "cgb_mbc5_profile=gabbaboy-cgb-v1"
    "cgb_mbc5_configuration=gabbaboy-cgb-default"
    "cgb_mbc5_fixture_bytes=32768"
    "cgb_mbc5_fixture_sha256=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808"
    "cgb_mbc5_fixture_builder_sha256"
    "cgb_mbc5_fixture_check_sha256"
    "cgb_mbc5_oracle_sha256"
    "cgb_mbc5_media_identity=gabbaboy-cgb-mbc5-battery-v1"
    "cgb_mbc5_media_extent=8192"
    "gabbaboy_source_cgb_mbc5_save_recovery"
    "gabbaboy_source_cgb_mbc5_save_oracle_controls")
  string(FIND "${_canonical_check_script}" "${_producer_contract}" _producer_contract_offset)
  if(_producer_contract_offset EQUAL -1)
    message(FATAL_ERROR
      "canonical scripts/check.sh is missing GabbaBoy MBC5 report contract: ${_producer_contract}")
  endif()
endforeach()

foreach(_producer_contract IN ITEMS
    "cgb_mbc1_api_revision=1"
    "cgb_mbc1_behavior_revision=3"
    "cgb_mbc1_fixture_sha256=sha256:%s"
    "cgb_mbc1_fixture_artifact_ref=cgb-mbc1-battery.gb"
    "cgb_mbc1_fixture_builder_artifact_ref=cgb-mbc1-fixture-builder.h"
    "cgb_mbc1_fixture_check_artifact_ref=cgb-mbc1-fixture-check.c"
    "cgb_mbc1_oracle_artifact_ref=cgb-mbc1-oracle.h"
    "gabbaboy_source_cgb_mbc1_save_recovery")
  string(FIND "${_canonical_check_script}" "${_producer_contract}" _contract_offset)
  if(_contract_offset EQUAL -1)
    message(FATAL_ERROR "canonical source report is missing CGB MBC1 evidence: ${_producer_contract}")
  endif()
  string(FIND "${_relocation_script}" "${_producer_contract}" _contract_offset)
  if(_contract_offset EQUAL -1)
    message(FATAL_ERROR "installed report is missing CGB MBC1 evidence: ${_producer_contract}")
  endif()
endforeach()
file(READ "${PROJECT_ROOT}/scripts/check-gabbaboy-cgb-mbc1-preflight.sh"
  _fixture_preflight_script)
string(FIND "${_fixture_preflight_script}"
  "650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2"
  _fixture_digest_offset)
if(_fixture_digest_offset EQUAL -1)
  message(FATAL_ERROR "standalone fixture preflight lacks the reviewed CGB MBC1 digest")
endif()

# The installed producer must emit the exact normalized recovery field that
# the strict validator requires. The raw CTest log separately retains all four
# process IDs; this report field summarizes their verified distinctness.
set(_installed_cgb_recovery_printf
  "printf 'cgb_mbc5_recovery_marker=gabbaboy_source_cgb_mbc5_save_recovery: processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass\\n'")
string(FIND "${_relocation_script}" "${_installed_cgb_recovery_printf}"
  _installed_cgb_recovery_printf_offset)
if(_installed_cgb_recovery_printf_offset EQUAL -1)
  message(FATAL_ERROR
    "installed relocation producer CGB MBC5 recovery marker differs from the validator contract")
endif()

# The source report's target identity must start on its own line. Assert the
# producer's exact printf includes the escaped newline before the closing quote.
set(_mbc5_oracle_printf
  "printf 'mbc5_oracle_marker=gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass\\n'")
string(FIND "${_canonical_check_script}" "${_mbc5_oracle_printf}"
  _mbc5_oracle_printf_offset)
if(_mbc5_oracle_printf_offset EQUAL -1)
  message(FATAL_ERROR
    "canonical scripts/check.sh MBC5 oracle marker must end with an escaped newline")
endif()

file(STRINGS "${PROJECT_ROOT}/scripts/check.sh" _canonical_check_lines)
set(_source_route_declaration_count 0)
set(_source_route_in_array FALSE)
set(_source_route_array_closed FALSE)
set(_source_route_here_doc_delimiter "")
set(_source_route_here_doc_strip_tabs FALSE)
set(_produced_source_tests "")
foreach(_canonical_line IN LISTS _canonical_check_lines)
  string(STRIP "${_canonical_line}" _canonical_line_trimmed)
  if(NOT _source_route_here_doc_delimiter STREQUAL "")
    set(_here_doc_candidate "${_canonical_line}")
    if(_source_route_here_doc_strip_tabs)
      string(REGEX REPLACE "^\t+" "" _here_doc_candidate "${_here_doc_candidate}")
    endif()
    if(_here_doc_candidate STREQUAL "${_source_route_here_doc_delimiter}")
      set(_source_route_here_doc_delimiter "")
      set(_source_route_here_doc_strip_tabs FALSE)
    endif()
    continue()
  endif()

  if(_canonical_line_trimmed STREQUAL "" OR _canonical_line_trimmed MATCHES "^#")
    continue()
  endif()

  if(NOT _source_route_in_array)
    string(REGEX MATCH "<<-?['\"]?([A-Za-z_][A-Za-z0-9_]*)['\"]?"
      _here_doc_start "${_canonical_line}")
    if(NOT _here_doc_start STREQUAL "")
      set(_source_route_here_doc_delimiter "${CMAKE_MATCH_1}")
      if(_here_doc_start MATCHES "^<<-")
        set(_source_route_here_doc_strip_tabs TRUE)
      endif()
      continue()
    endif()
    if(_canonical_line_trimmed MATCHES "^source_route_tests[ \t]*=[ \t]*\\([ \t]*$")
      math(EXPR _source_route_declaration_count "${_source_route_declaration_count} + 1")
      set(_source_route_in_array TRUE)
    endif()
    continue()
  endif()

  if(_canonical_line_trimmed MATCHES "^\\)[ \t]*$")
    set(_source_route_in_array FALSE)
    set(_source_route_array_closed TRUE)
    continue()
  endif()
  if(_canonical_line_trimmed STREQUAL "" OR _canonical_line_trimmed MATCHES "^#")
    continue()
  endif()
  string(REGEX REPLACE "[ \t]+#.*$" "" _source_route_entry "${_canonical_line_trimmed}")
  string(STRIP "${_source_route_entry}" _source_route_entry)
  if(_source_route_entry MATCHES "^gabbaboy_[A-Za-z0-9_]+$")
    list(APPEND _produced_source_tests "${_source_route_entry}")
  else()
    message(FATAL_ERROR
      "canonical source route contains an unexpected inventory entry: ${_source_route_entry}")
  endif()
endforeach()
if(NOT _source_route_declaration_count EQUAL 1 OR
   NOT _source_route_array_closed)
  message(FATAL_ERROR
    "canonical source route must have exactly one active, closed source_route_tests array")
endif()
gabbaboy_expected_tests(source _expected_source_tests _source_markers _source_result_key)
list(SORT _produced_source_tests)
list(SORT _expected_source_tests)
if(NOT "${_produced_source_tests}" STREQUAL "${_expected_source_tests}")
  message(FATAL_ERROR
    "canonical source route inventory differs from validator; expected=${_expected_source_tests}; produced=${_produced_source_tests}")
endif()

function(gabbaboy_smoke_write_route root route)
  set(_artifacts
    liblibfuturo.a libgabbaboy_core.a ctest-output.log
    ctest-results.junit.xml ctest-inventory.json ctest-process-facts.txt)
  if(route STREQUAL "source")
    list(APPEND _artifacts gabbaboy_probe gabbaboy_source_consumer)
    set(_consumer_ref gabbaboy_source_consumer)
    set(_execution_path gabbaboy_source_consumer)
    set(_execution_command_path "${root}/gabbaboy_source_consumer")
    set(_inventory_name ctest-inventory.json)
    set(_log_name ctest-output.log)
    set(_junit_name ctest-results.junit.xml)
    set(_process_name ctest-process-facts.txt)
  else()
    list(APPEND _artifacts gabbaboy_installed_consumer
      gabbaboy_installed_link_check libfuturoConfig.cmake
      GabbaBoyConfig.cmake package-resolution.txt
      installed-consumer.inventory.json installed-consumer.log
      installed-consumer.junit.xml installed-consumer.process-facts.txt)
    set(_consumer_ref gabbaboy_installed_consumer)
    set(_execution_path "${root}/consumer-build/gabbaboy_installed_consumer")
    set(_execution_command_path "${_execution_path}")
    set(_inventory_name installed-consumer.inventory.json)
    set(_log_name installed-consumer.log)
    set(_junit_name installed-consumer.junit.xml)
    set(_process_name installed-consumer.process-facts.txt)
  endif()
  file(MAKE_DIRECTORY "${root}")
  foreach(_artifact IN LISTS _artifacts)
    if(_artifact MATCHES "^ctest-")
      continue()
    endif()
    if(_artifact STREQUAL "liblibfuturo.a" OR
        _artifact STREQUAL "libgabbaboy_core.a")
      file(WRITE "${root}/${_artifact}" "gabbaboy smoke package archive ${_artifact}\n")
    else()
      file(WRITE "${root}/${_artifact}" "gabbaboy smoke evidence ${route} ${_artifact}\n")
    endif()
  endforeach()
  file(COPY_FILE "${_synthetic_fixture}" "${root}/cgb-mbc1-battery.gb")
  foreach(_fixture_file IN ITEMS
      gabbaboy_cgb_mbc1_fixture.h
      gabbaboy_cgb_mbc1_fixture_check.c
      gabbaboy_cgb_mbc1_oracle.h)
    if(_fixture_file STREQUAL "gabbaboy_cgb_mbc1_fixture.h")
      set(_retained_name cgb-mbc1-fixture-builder.h)
    elseif(_fixture_file STREQUAL "gabbaboy_cgb_mbc1_fixture_check.c")
      set(_retained_name cgb-mbc1-fixture-check.c)
    else()
      set(_retained_name cgb-mbc1-oracle.h)
    endif()
    file(COPY_FILE
      "${LIBFUTURO_SOURCE_DIR}/tests/installed-consumer/${_fixture_file}"
      "${root}/${_retained_name}")
  endforeach()
  if(route STREQUAL "source")
    file(MAKE_DIRECTORY "${root}/_deps/gabbaboy-build")
    file(WRITE "${root}/_deps/gabbaboy-build/libgabbaboy_core.a"
      "gabbaboy smoke package archive libgabbaboy_core.a\n")
    set(_gabbaboy_archive_ref "_deps/gabbaboy-build/libgabbaboy_core.a")
  else()
    set(_gabbaboy_archive_ref libgabbaboy_core.a)
  endif()
  file(SHA256 "${LIBFUTURO_SOURCE_DIR}/tests/installed-consumer/gabbaboy_mbc5_fixture.h"
    _mbc5_provenance_hash)
  file(SHA256 "${LIBFUTURO_SOURCE_DIR}/tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h"
    _cgb_mbc5_builder_hash)
  file(SHA256 "${LIBFUTURO_SOURCE_DIR}/tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h"
    _cgb_mbc5_oracle_hash)
  file(SHA256 "${LIBFUTURO_SOURCE_DIR}/tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c"
    _cgb_mbc5_fixture_check_hash)
  file(SHA256 "${LIBFUTURO_SOURCE_DIR}/tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h"
    _cgb_mbc1_builder_hash)
  file(SHA256 "${LIBFUTURO_SOURCE_DIR}/tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c"
    _cgb_mbc1_fixture_check_hash)
  file(SHA256 "${LIBFUTURO_SOURCE_DIR}/tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h"
    _cgb_mbc1_oracle_hash)
  file(SHA256 "${LIBFUTURO_SOURCE_DIR}/LICENSE" _fixture_license_hash)
  file(SHA256 "${root}/${_gabbaboy_archive_ref}" _package_archive_hash)

  gabbaboy_expected_tests("${route}" _tests _markers _result_key)
  list(LENGTH _tests _expected_count)
  set(_inventory "{\"kind\":\"ctestInfo\",\"tests\":[")
  set(_junit "<testsuites><testsuite>")
  set(_log "")
  set(_index 0)
  foreach(_test IN LISTS _tests)
    math(EXPR _index "${_index} + 1")
    if(_index GREATER 1)
      string(APPEND _inventory ",")
    endif()
    set(_command "[]")
    if(_test MATCHES "snapshot_save_(restart|oracle_controls)$" OR
        _test MATCHES "snapshot_oracle_controls$" OR
        _test MATCHES "(mbc5_)?save_(restart|envelope_refusals)$" OR
        _test MATCHES "mbc5_(save_)?oracle_controls$" OR
        _test MATCHES "cgb_mbc[15]_save_(restart|envelope_refusals|recovery|oracle_controls)$")
      set(_command "[\"/usr/bin/cmake\",\"-DGABBABOY_SESSION_EXE=${_execution_command_path}\"]")
    elseif(_test MATCHES "snapshot_(replay|capture|refusals)$" OR
        _test MATCHES "battery_(media|refusals)$" OR
        _test MATCHES "save_envelope_refusals$" OR
        _test MATCHES "mbc5_(media|refusals)$" OR
        _test MATCHES "cgb_mbc[15]_(preflight|media|admission|refusals)$")
      set(_command "[\"${_execution_command_path}\"]")
    endif()
    string(APPEND _inventory "{\"name\":\"${_test}\",\"command\":${_command}}")
    string(APPEND _junit
      "<testcase name=\"${_test}\" status=\"run\" time=\"0.001\"></testcase>")
    string(APPEND _log "test ${_index}\n      Start ${_index}: ${_test}\n")
    foreach(_spec IN LISTS _markers)
      string(REPLACE "|" ";" _parts "${_spec}")
      list(GET _parts 0 _marker_name)
      if(_marker_name STREQUAL "${_test}")
        list(GET _parts 1 _marker)
        if(NOT _test MATCHES "cgb_mbc[15]_save_(restart|recovery)$" AND
            NOT _test MATCHES "gabbaboy_(source|installed)_snapshot_save_restart$")
          string(APPEND _log "${_marker}\n")
        endif()
      endif()
    endforeach()
    if(_test MATCHES "gabbaboy_(source|installed)_snapshot_save_restart$")
      string(APPEND _log
        "gabbaboy_source_snapshot_save_restart: producer-pid=101 restorer-pid=102 fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a import-before-advance=pass restore-before-advance=pass selected-r3=exact pre-rename=failed r3-envelope=exact r3-ack=exact live-r2=exact stage-cleanup=pass r2-restaged=pass r2-reopen-before-ack=pass continuation=literal result=pass\n")
    elseif(_test MATCHES "cgb_mbc5_save_restart$")
      string(APPEND _log
        "gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-pid=101 restorer-pid=102 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass\n")
    elseif(_test MATCHES "cgb_mbc5_save_recovery$")
      string(APPEND _log
        "gabbaboy_source_cgb_mbc5_save_recovery: writer-pid=201 first-restorer-pid=202 failed-writer-pid=203 recovery-pid=204 processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass\n")
    elseif(_test MATCHES "cgb_mbc1_save_restart$")
      string(APPEND _log
        "gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-pid=301 restorer-pid=302 writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass\n")
    elseif(_test MATCHES "cgb_mbc1_save_recovery$")
      string(APPEND _log
        "gabbaboy_source_cgb_mbc1_save_recovery: writer-pid=303 first-restorer-pid=304 failed-writer-pid=305 recovery-pid=306 processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass\n")
    endif()
    if(_test STREQUAL "gabbaboy_source_session" OR
        _test STREQUAL "gabbaboy_installed_session" OR
        _test STREQUAL "gabbaboy_installed_unsanitized_link")
      string(APPEND _log
        "gabbaboy_build_id: sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n")
    endif()
    string(APPEND _log "${_index}/${_expected_count} Test #${_index}: ${_test} Passed 0.01 sec\n")
  endforeach()
  string(APPEND _inventory "]}")
  string(APPEND _junit "</testsuite></testsuites>")
  file(WRITE "${root}/${_inventory_name}" "${_inventory}\n")
  file(WRITE "${root}/${_junit_name}" "${_junit}\n")
  file(WRITE "${root}/${_log_name}" "${_log}")
  file(SHA256 "${root}/${_consumer_ref}" _consumer_hash)
  if(route STREQUAL "source")
    set(_process_consumer_name gabbaboy_source_consumer)
  else()
    set(_process_consumer_name gabbaboy_installed_consumer)
  endif()
  file(WRITE "${root}/${_process_name}"
    "format=libfuturo-gabbaboy-ctest-process-v1\nexit_status=0\nsignal=none\ntimed_out=no\n${_process_consumer_name}_before_sha256=sha256:${_consumer_hash}\n${_process_consumer_name}_after_sha256=sha256:${_consumer_hash}\n")

  if(route STREQUAL "installed")
    file(WRITE "${root}/package-resolution.txt"
      "libfuturo-archive=lib/liblibfuturo.a\n"
      "nesturbator-archive=lib/libnesturbator.a\n"
      "gabbaboy-archive=lib/libgabbaboy_core.a\n"
      "libfuturo-config=lib/cmake/libfuturo/libfuturoConfig.cmake\n"
      "nesturbator-config=lib/cmake/nesturbator/nesturbatorConfig.cmake\n"
      "public-include=include\n"
      "muhtari-enabled=TRUE\n"
      "muhtari-api=7\n"
      "muhtari-version=0.10.0\n"
      "muhtari-source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d\n"
      "muhtari-archive=lib/libmuhtari.a\n"
      "muhtari-config=lib/cmake/muhtari/muhtariConfig.cmake\n"
      "muhtari-version-config=lib/cmake/muhtari/muhtariConfigVersion.cmake\n"
      "muhtari-header=include/muhtari.h\n"
      "muhtari-license=share/licenses/muhtari/LICENSE\n"
      "muhtari-notices=share/licenses/muhtari/THIRD-PARTY-NOTICES.md\n"
      "gabbaboy-enabled=TRUE\n"
      "gabbaboy-config=lib/cmake/GabbaBoy/GabbaBoyConfig.cmake\n"
      "gabbaboy-version-config=lib/cmake/GabbaBoy/GabbaBoyConfigVersion.cmake\n"
      "gabbaboy-header=include/gabbaboy/gabbaboy.h\n"
      "gabbaboy-license=share/licenses/gabbaboy/LICENSE\n"
      "gabbaboy-notices=share/licenses/gabbaboy/THIRD_PARTY_NOTICES.md\n"
      "gabbaboy-version=0.3.0\n"
      "gabbaboy-source=a3f3390451f9a893aa47475f15a722ada86daaa6\n")
  endif()

  string(CONCAT _report
    "format=libfuturo-gabbaboy-${route}-route-v1\n"
    "route=${route}\nroute_status=passed\n"
    "source_commit=${GABBABOY_EXPECTED_SOURCE_COMMIT}\n"
    "source_worktree_fingerprint=sha256:${GABBABOY_EXPECTED_SOURCE_FINGERPRINT}\n"
    "core_origin=https://github.com/szTheory/gabbaboy.git\n"
    "core_version=0.3.0\ncore_revision=a3f3390451f9a893aa47475f15a722ada86daaa6\n"
    "profile=gabbaboy-dmg-v1\nconfiguration=gabbaboy-dmg-default\n"
    "fixture_bytes=32768\nfixture_sha256=sha256:50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db\n"
    "cgb_profile=gabbaboy-cgb-v1\ncgb_configuration=gabbaboy-cgb-default\n"
    "cgb_fixture_bytes=32768\ncgb_fixture_sha256=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac\n"
    "compatibility_fixture_bytes=32768\ncompatibility_fixture_sha256=sha256:50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db\n"
    "battery_fixture_bytes=32768\nbattery_fixture_sha256=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a\n"
    "mbc5_fixture_bytes=32768\nmbc5_fixture_sha256=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197\n"
    "mbc5_fixture_provenance_ref=tests/installed-consumer/gabbaboy_mbc5_fixture.h\nmbc5_fixture_provenance_sha256=sha256:${_mbc5_provenance_hash}\n"
    "fixture_license=Apache-2.0\nfixture_license_sha256=sha256:${_fixture_license_hash}\n"
    "battery_media_identity=mbc1-battery-ram-v1\nbattery_media_extent=8192\ndmg_api_revision=1\ndmg_behavior_revision=4\n"
    "battery_media_marker=gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass\n"
    "battery_media_refusal_marker=gabbaboy_source_battery_refusals: copy=0,8191,8192,8193 import=identity,extent,generation,advance replacement=loaded,unloaded,topology,content result=pass\n"
    "battery_restart_marker=gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass\n"
    "battery_envelope_refusal_marker=gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass\n"
    "battery_failure_recovery_marker=gabbaboy_source_save_failure_writer: prefix-write=failed-before-rename previous-envelope=exact previous-ack=exact stage-cleanup=pass result=pass\n"
    "battery_fresh_recovery_marker=gabbaboy_source_save_recovery: fresh-restorer=imported-byte-1,continuation-2 import-before-advance=pass result=pass\n"
    "battery_oracle_marker=gabbaboy_${route}_battery_oracle_controls: route=${route} wrong=progress,tail,identity ordinary-mismatch=1\n"
    "mbc5_media_identity=gabbaboy-dmg-mbc5-battery-v1\nmbc5_media_extent=8192\n"
    "mbc5_media_marker=gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass\n"
    "mbc5_refusal_marker=gabbaboy_source_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,advance preservation=pass\n"
    "mbc5_restart_marker=gabbaboy_source_mbc5_save_restart_result: fixture-digest=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass\n"
    "mbc5_envelope_refusal_marker=gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass\n"
    "mbc5_failure_recovery_marker=gabbaboy_source_mbc5_save_failure: pre-rename=failed previous-envelope=exact previous-ack=exact stage-cleanup=pass fresh-restore=pass result=pass\n"
    "mbc5_oracle_marker=gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass\n"
    "cgb_mbc5_api_revision=1\ncgb_mbc5_behavior_revision=3\ncgb_mbc5_profile=gabbaboy-cgb-v1\ncgb_mbc5_configuration=gabbaboy-cgb-default\n"
    "cgb_mbc5_fixture_bytes=32768\ncgb_mbc5_fixture_sha256=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808\ncgb_mbc5_fixture_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h\n"
    "cgb_mbc5_fixture_builder_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h\ncgb_mbc5_fixture_builder_sha256=sha256:${_cgb_mbc5_builder_hash}\n"
    "cgb_mbc5_fixture_check_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c\ncgb_mbc5_fixture_check_sha256=sha256:${_cgb_mbc5_fixture_check_hash}\n"
    "cgb_mbc5_oracle_ref=tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h\ncgb_mbc5_oracle_sha256=sha256:${_cgb_mbc5_oracle_hash}\n"
    "cgb_mbc5_media_identity=gabbaboy-cgb-mbc5-battery-v1\ncgb_mbc5_media_extent=8192\n"
    "cgb_mbc5_preflight_marker=gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass\n"
    "cgb_mbc5_media_marker=gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass\n"
    "cgb_mbc5_admission_marker=gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass\n"
    "cgb_mbc5_refusal_marker=gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass\n"
    "cgb_mbc5_restart_marker=gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass\n"
    "cgb_mbc5_envelope_refusal_marker=gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass\n"
    "cgb_mbc5_recovery_marker=gabbaboy_source_cgb_mbc5_save_recovery: processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass\n"
    "cgb_mbc5_oracle_marker=gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass\n"
    "cgb_mbc1_api_revision=1\ncgb_mbc1_behavior_revision=3\ncgb_mbc1_profile=gabbaboy-cgb-v1\ncgb_mbc1_configuration=gabbaboy-cgb-default\n"
    "cgb_mbc1_fixture_bytes=32768\ncgb_mbc1_fixture_sha256=sha256:${_cgb_mbc1_fixture_hash}\ncgb_mbc1_fixture_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h\n"
    "cgb_mbc1_fixture_builder_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h\ncgb_mbc1_fixture_builder_sha256=sha256:${_cgb_mbc1_builder_hash}\ncgb_mbc1_fixture_builder_source_sha256=sha256:${_cgb_mbc1_builder_hash}\ncgb_mbc1_fixture_builder_artifact_ref=cgb-mbc1-fixture-builder.h\ncgb_mbc1_fixture_builder_artifact_sha256=sha256:${_cgb_mbc1_builder_hash}\n"
    "cgb_mbc1_fixture_check_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c\ncgb_mbc1_fixture_check_sha256=sha256:${_cgb_mbc1_fixture_check_hash}\ncgb_mbc1_fixture_check_source_sha256=sha256:${_cgb_mbc1_fixture_check_hash}\ncgb_mbc1_fixture_check_artifact_ref=cgb-mbc1-fixture-check.c\ncgb_mbc1_fixture_check_artifact_sha256=sha256:${_cgb_mbc1_fixture_check_hash}\n"
    "cgb_mbc1_oracle_ref=tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h\ncgb_mbc1_oracle_sha256=sha256:${_cgb_mbc1_oracle_hash}\ncgb_mbc1_oracle_source_sha256=sha256:${_cgb_mbc1_oracle_hash}\ncgb_mbc1_oracle_artifact_ref=cgb-mbc1-oracle.h\ncgb_mbc1_oracle_artifact_sha256=sha256:${_cgb_mbc1_oracle_hash}\n"
    "cgb_mbc1_fixture_artifact_ref=cgb-mbc1-battery.gb\ncgb_mbc1_fixture_artifact_sha256=sha256:${_cgb_mbc1_fixture_hash}\n"
    "cgb_mbc1_media_identity=gabbaboy-cgb-mbc1-battery-v1\ncgb_mbc1_media_extent=8192\n"
    "cgb_mbc1_preflight_marker=gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass\n"
    "cgb_mbc1_media_marker=gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass\n"
    "cgb_mbc1_admission_marker=gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass\n"
    "cgb_mbc1_refusal_marker=gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass\n"
    "cgb_mbc1_restart_marker=gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass\n"
    "cgb_mbc1_envelope_refusal_marker=gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass\n"
    "cgb_mbc1_recovery_marker=gabbaboy_source_cgb_mbc1_save_recovery: processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass\n"
    "cgb_mbc1_oracle_marker=gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass\n"
    "target=Darwin/arm64\nbuild_id=sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n"
    "installed_package_identity=gabbaboy-0.3.0@a3f3390451f9a893aa47475f15a722ada86daaa6/archive=sha256:${_package_archive_hash}\n"
    "ctest_exit=0\nctest_signal=none\nctest_timed_out=no\n"
    "suite_ctest_exit=0\nsuite_ctest_signal=none\nsuite_ctest_timed_out=no\n"
    "test_count=${_expected_count}\n")
  foreach(_test IN LISTS _tests)
    string(APPEND _report "${_result_key}=${_test}|passed\n")
  endforeach()
  foreach(_spec IN ITEMS
      "libfuturo_archive_ref|liblibfuturo.a|libfuturo_archive_sha256"
      "gabbaboy_archive_ref|${_gabbaboy_archive_ref}|gabbaboy_archive_sha256")
    string(REPLACE "|" ";" _parts "${_spec}")
    list(GET _parts 0 _ref_key)
    list(GET _parts 1 _ref)
    list(GET _parts 2 _hash_key)
    file(SHA256 "${root}/${_ref}" _hash)
    string(APPEND _report "${_ref_key}=${_ref}\n${_hash_key}=sha256:${_hash}\n")
  endforeach()
  if(route STREQUAL "source")
    set(_consumer_ref gabbaboy_source_consumer)
    file(SHA256 "${root}/gabbaboy_probe" _probe_hash)
    string(APPEND _report
      "probe_executable_ref=gabbaboy_probe\nprobe_executable_sha256=sha256:${_probe_hash}\n")
  else()
    set(_consumer_ref gabbaboy_installed_consumer)
    string(APPEND _report
      "consumer_stage_exit=0\nconsumer_stage_signal=none\nconsumer_stage_timed_out=no\n"
      "isolation_stage=gabbaboy-downstream checked_paths=checkout,build,staging outside_read=passed,passed,passed child_read=denied,denied,denied availability=unavailable,unavailable,unavailable result=passed\n")
  endif()
  string(APPEND _report
    "consumer_executable_ref=${_consumer_ref}\nconsumer_executable_sha256=sha256:${_consumer_hash}\n"
    "executed_consumer_executable_ref=${_consumer_ref}\nexecuted_consumer_executable_sha256=sha256:${_consumer_hash}\n"
    "executed_consumer_executable_path=${_execution_path}\n")
  if(route STREQUAL "installed")
    file(SHA256 "${root}/gabbaboy_installed_link_check" _link_hash)
    file(SHA256 "${root}/libfuturoConfig.cmake" _lib_config_hash)
    file(SHA256 "${root}/GabbaBoyConfig.cmake" _gb_config_hash)
    file(SHA256 "${root}/package-resolution.txt" _resolution_hash)
    file(SHA256 "${root}/${_inventory_name}" _inventory_hash)
    string(APPEND _report
      "unsanitized_link_executable_ref=gabbaboy_installed_link_check\n"
      "unsanitized_link_executable_sha256=sha256:${_link_hash}\n"
      "libfuturo_config_ref=libfuturoConfig.cmake\nlibfuturo_config_sha256=sha256:${_lib_config_hash}\n"
      "gabbaboy_config_ref=GabbaBoyConfig.cmake\ngabbaboy_config_sha256=sha256:${_gb_config_hash}\n"
      "package_resolution_ref=package-resolution.txt\npackage_resolution_sha256=sha256:${_resolution_hash}\n"
      "ctest_inventory_ref=${_inventory_name}\nctest_inventory_sha256=sha256:${_inventory_hash}\n")
    foreach(_evidence IN ITEMS
        installed-consumer.log installed-consumer.junit.xml
        installed-consumer.inventory.json installed-consumer.process-facts.txt
        package-resolution.txt gabbaboy_installed_consumer
        gabbaboy_installed_link_check liblibfuturo.a libgabbaboy_core.a
        libfuturoConfig.cmake GabbaBoyConfig.cmake cgb-mbc1-battery.gb
        cgb-mbc1-fixture-builder.h cgb-mbc1-fixture-check.c
        cgb-mbc1-oracle.h)
      file(SHA256 "${root}/${_evidence}" _evidence_hash)
      string(APPEND _report "evidence=${_evidence}|sha256:${_evidence_hash}\n")
    endforeach()
  else()
    file(SHA256 "${root}/${_inventory_name}" _inventory_hash)
    string(APPEND _report
      "ctest_inventory_ref=${_inventory_name}\nctest_inventory_sha256=sha256:${_inventory_hash}\n")
  endif()
  foreach(_spec IN ITEMS
      "ctest_log_ref|${_log_name}|ctest_log_sha256"
      "ctest_junit_ref|${_junit_name}|ctest_junit_sha256"
      "ctest_process_ref|${_process_name}|ctest_process_sha256")
    string(REPLACE "|" ";" _parts "${_spec}")
    list(GET _parts 0 _ref_key)
    list(GET _parts 1 _ref)
    list(GET _parts 2 _hash_key)
    file(SHA256 "${root}/${_ref}" _hash)
    string(APPEND _report "${_ref_key}=${_ref}\n${_hash_key}=sha256:${_hash}\n")
  endforeach()
  if(route STREQUAL "installed")
    string(APPEND _report "installed_tests=${_expected_count}\n")
  endif()
  set(_report_path "${root}/${route}-route.report")
  file(WRITE "${_report_path}" "${_report}")
  file(SHA256 "${_report_path}" _report_hash)
  file(WRITE "${root}/${route}-route-report-identity.txt"
    "report_sha256=sha256:${_report_hash}\n")
endfunction()

function(gabbaboy_smoke_create_pair root)
  file(MAKE_DIRECTORY "${root}")
  gabbaboy_smoke_write_route("${root}/source" source)
  gabbaboy_smoke_write_route("${root}/installed" installed)
endfunction()

function(gabbaboy_smoke_refresh_installed_evidence root evidence_file)
  set(_artifact "${root}/installed/${evidence_file}")
  file(SHA256 "${_artifact}" _hash)
  set(_report_path "${root}/installed/installed-route.report")
  file(READ "${_report_path}" _report)
  if(evidence_file STREQUAL "installed-consumer.log")
    set(_hash_key ctest_log_sha256)
  elseif(evidence_file STREQUAL "installed-consumer.junit.xml")
    set(_hash_key ctest_junit_sha256)
  else()
    set(_hash_key ctest_inventory_sha256)
  endif()
  gabbaboy_unique_value("${_report}" "${_hash_key}" _old_hash _unique)
  if(NOT _unique)
    message(FATAL_ERROR "snapshot mutation cannot find ${_hash_key}")
  endif()
  string(REPLACE "${_hash_key}=${_old_hash}"
    "${_hash_key}=sha256:${_hash}" _report "${_report}")
  string(REPLACE "evidence=${evidence_file}|${_old_hash}"
    "evidence=${evidence_file}|sha256:${_hash}" _report "${_report}")
  file(WRITE "${_report_path}" "${_report}")
  file(SHA256 "${_report_path}" _report_hash)
  file(WRITE "${root}/installed/installed-route-report-identity.txt"
    "report_sha256=sha256:${_report_hash}\n")
endfunction()

function(gabbaboy_smoke_expect_rejected name mutation)
  string(RANDOM LENGTH 8 ALPHABET 0123456789abcdef _nonce)
  set(_root "${CMAKE_CURRENT_BINARY_DIR}/gabbaboy-result-controls-${_nonce}-${name}")
  gabbaboy_smoke_create_pair("${_root}")
  if(mutation MATCHES "^test-row:(source|installed):(missing|duplicate|failed):([A-Za-z0-9_]+)$")
    set(_route "${CMAKE_MATCH_1}")
    set(_action "${CMAKE_MATCH_2}")
    set(_test_name "${CMAKE_MATCH_3}")
    if(_route STREQUAL "source")
      set(_key source_test_result)
      set(_row "source_test_result=${_test_name}|passed")
    else()
      set(_key installed_test_result)
      set(_row "installed_test_result=${_test_name}|passed")
    endif()
    if(_action STREQUAL "missing")
      set(_remove "${_row}\n")
    elseif(_action STREQUAL "duplicate")
      set(_append "${_row}\n")
    else()
      set(_old "${_test_name}|passed")
      set(_new "${_test_name}|failed")
    endif()
    set(_expected_reason "${_route}-${_route}-test-result-inventory-mismatch")
  elseif(mutation MATCHES "^snapshot-test-row:(missing|duplicate|failed):(gabbaboy_installed_snapshot_[A-Za-z0-9_]+)$")
    set(_route installed)
    set(_action "${CMAKE_MATCH_1}")
    set(_test_name "${CMAKE_MATCH_2}")
    set(_key installed_test_result)
    set(_row "installed_test_result=${_test_name}|passed")
    if(_action STREQUAL "missing")
      set(_remove "${_row}\n")
    elseif(_action STREQUAL "duplicate")
      set(_append "${_row}\n")
    else()
      set(_old "${_test_name}|passed")
      set(_new "${_test_name}|failed")
    endif()
    set(_expected_reason "installed-installed-test-result-inventory-mismatch")
  elseif(mutation MATCHES "^snapshot-registration:(gabbaboy_installed_snapshot_[A-Za-z0-9_]+)$")
    set(_test_name "${CMAKE_MATCH_1}")
    set(_inventory_path "${_root}/installed/installed-consumer.inventory.json")
    file(READ "${_inventory_path}" _inventory)
    string(REPLACE "\"name\":\"${_test_name}\""
      "\"name\":\"unregistered_${_test_name}\"" _inventory "${_inventory}")
    if(_inventory STREQUAL "")
      message(FATAL_ERROR "snapshot registration mutation removed its inventory")
    endif()
    file(WRITE "${_inventory_path}" "${_inventory}")
    gabbaboy_smoke_refresh_installed_evidence("${_root}"
      installed-consumer.inventory.json)
    set(_expected_reason
      "installed-installed-test-registration-missing-or-duplicate-${_test_name}")
  elseif(mutation MATCHES "^cgb-mbc1-registration:(gabbaboy_installed_cgb_mbc1_[A-Za-z0-9_]+)$")
    set(_test_name "${CMAKE_MATCH_1}")
    set(_inventory_path "${_root}/installed/installed-consumer.inventory.json")
    file(READ "${_inventory_path}" _inventory)
    string(REPLACE "\"name\":\"${_test_name}\""
      "\"name\":\"unregistered_${_test_name}\"" _inventory "${_inventory}")
    if(_inventory STREQUAL "")
      message(FATAL_ERROR "CGB MBC1 registration mutation removed its inventory")
    endif()
    file(WRITE "${_inventory_path}" "${_inventory}")
    gabbaboy_smoke_refresh_installed_evidence("${_root}"
      installed-consumer.inventory.json)
    set(_expected_reason
      "installed-installed-test-registration-missing-or-duplicate-${_test_name}")
  elseif(mutation MATCHES "^cgb-mbc1-junit:(skipped|failed):(gabbaboy_installed_cgb_mbc1_[A-Za-z0-9_]+)$")
    set(_state "${CMAKE_MATCH_1}")
    set(_test_name "${CMAKE_MATCH_2}")
    set(_junit_path "${_root}/installed/installed-consumer.junit.xml")
    file(READ "${_junit_path}" _junit)
    set(_passed "<testcase name=\"${_test_name}\" status=\"run\" time=\"0.001\"></testcase>")
    if(_state STREQUAL "skipped")
      set(_changed "<testcase name=\"${_test_name}\" status=\"notrun\" time=\"0.001\"><skipped/></testcase>")
    else()
      set(_changed "<testcase name=\"${_test_name}\" status=\"run\" time=\"0.001\"><failure/></testcase>")
    endif()
    string(REPLACE "${_passed}" "${_changed}" _junit "${_junit}")
    if(_junit MATCHES "${_passed}")
      message(FATAL_ERROR "CGB MBC1 JUnit mutation did not alter ${_test_name}")
    endif()
    file(WRITE "${_junit_path}" "${_junit}")
    gabbaboy_smoke_refresh_installed_evidence("${_root}"
      installed-consumer.junit.xml)
    set(_expected_reason "installed-installed-junit-case-not-passed-${_test_name}")
  elseif(mutation MATCHES "^cgb-mbc1-marker:(missing|wrong):(gabbaboy_installed_cgb_mbc1_[A-Za-z0-9_]+)$")
    set(_state "${CMAKE_MATCH_1}")
    set(_test_name "${CMAKE_MATCH_2}")
    set(_log_path "${_root}/installed/installed-consumer.log")
    file(READ "${_log_path}" _log)
    gabbaboy_expected_tests(installed _tests _markers _result_key)
    set(_expected_marker "")
    foreach(_spec IN LISTS _markers)
      string(REPLACE "|" ";" _parts "${_spec}")
      list(GET _parts 0 _marker_test)
      if(_marker_test STREQUAL "${_test_name}")
        list(GET _parts 1 _expected_marker)
        break()
      endif()
    endforeach()
    if(_expected_marker STREQUAL "")
      message(FATAL_ERROR "CGB MBC1 marker mutation cannot find ${_test_name}")
    endif()
    string(FIND "${_log}" "${_expected_marker}" _marker_offset)
    if(_marker_offset EQUAL -1)
      message(FATAL_ERROR "CGB MBC1 marker control cannot locate ${_test_name}")
    endif()
    string(SUBSTRING "${_log}" ${_marker_offset} -1 _marker_tail)
    string(FIND "${_marker_tail}" "\n" _marker_line_end)
    if(_marker_line_end EQUAL -1)
      set(_marker_line "${_marker_tail}")
    else()
      string(SUBSTRING "${_marker_tail}" 0 ${_marker_line_end} _marker_line)
    endif()
    if(_state STREQUAL "missing")
      string(REPLACE "${_marker_line}\n" "" _log "${_log}")
    else()
      string(REPLACE "result=pass" "result=fail" _wrong_line "${_marker_line}")
      if(_wrong_line STREQUAL _marker_line)
        message(FATAL_ERROR "CGB MBC1 marker control cannot corrupt ${_test_name}")
      endif()
      string(REPLACE "${_marker_line}" "${_wrong_line}" _log "${_log}")
    endif()
    file(WRITE "${_log_path}" "${_log}")
    gabbaboy_smoke_refresh_installed_evidence("${_root}"
      installed-consumer.log)
    if(_test_name MATCHES "cgb_mbc1_save_(restart|recovery)$" AND
        _state STREQUAL "wrong")
      set(_expected_reason
        "installed-installed-cgb-mbc1-process-identities-missing-or-not-distinct")
    else()
      set(_expected_reason
        "installed-installed-expected-consumer-marker-missing-or-misattributed-${_test_name}")
    endif()
  elseif(mutation MATCHES "^snapshot-junit:(skipped|disabled|failed):(gabbaboy_installed_snapshot_[A-Za-z0-9_]+)$")
    set(_state "${CMAKE_MATCH_1}")
    set(_test_name "${CMAKE_MATCH_2}")
    set(_junit_path "${_root}/installed/installed-consumer.junit.xml")
    file(READ "${_junit_path}" _junit)
    set(_passed "<testcase name=\"${_test_name}\" status=\"run\" time=\"0.001\"></testcase>")
    if(_state STREQUAL "skipped")
      set(_changed "<testcase name=\"${_test_name}\" status=\"notrun\" time=\"0.001\"><skipped/></testcase>")
    elseif(_state STREQUAL "disabled")
      set(_changed "<testcase name=\"${_test_name}\" status=\"disabled\" time=\"0.001\"></testcase>")
    else()
      set(_changed "<testcase name=\"${_test_name}\" status=\"run\" time=\"0.001\"><failure/></testcase>")
    endif()
    string(REPLACE "${_passed}" "${_changed}" _junit "${_junit}")
    if(_junit MATCHES "${_passed}")
      message(FATAL_ERROR "snapshot JUnit mutation did not alter ${_test_name}")
    endif()
    file(WRITE "${_junit_path}" "${_junit}")
    gabbaboy_smoke_refresh_installed_evidence("${_root}"
      installed-consumer.junit.xml)
    set(_expected_reason "installed-installed-junit-case-not-passed-${_test_name}")
  elseif(mutation MATCHES "^snapshot-marker:(missing|wrong):(gabbaboy_installed_snapshot_[A-Za-z0-9_]+)$")
    set(_state "${CMAKE_MATCH_1}")
    set(_test_name "${CMAKE_MATCH_2}")
    set(_log_path "${_root}/installed/installed-consumer.log")
    file(READ "${_log_path}" _log)
    gabbaboy_expected_tests(installed _tests _markers _result_key)
    set(_expected_marker "")
    foreach(_spec IN LISTS _markers)
      string(REPLACE "|" ";" _parts "${_spec}")
      list(GET _parts 0 _marker_test)
      if(_marker_test STREQUAL "${_test_name}")
        list(GET _parts 1 _expected_marker)
        break()
      endif()
    endforeach()
    if(_expected_marker STREQUAL "")
      message(FATAL_ERROR "snapshot marker mutation cannot find ${_test_name}")
    endif()
    if(_test_name STREQUAL "gabbaboy_installed_snapshot_save_restart")
      if(_state STREQUAL "missing")
        string(REGEX REPLACE
          "gabbaboy_source_snapshot_save_restart: producer-pid=[^\r\n]*" ""
          _log "${_log}")
      else()
        string(REPLACE "r2-reopen-before-ack=pass"
          "r2-reopen-before-ack=fail" _log "${_log}")
      endif()
    elseif(_state STREQUAL "missing")
      string(REPLACE "${_expected_marker}\n" "" _log "${_log}")
    else()
      if(_expected_marker MATCHES "result=pass$")
        string(REPLACE "result=pass" "result=fail" _wrong_marker
          "${_expected_marker}")
      elseif(_expected_marker MATCHES "ordinary-exit=1$")
        string(REPLACE "ordinary-exit=1" "ordinary-exit=0" _wrong_marker
          "${_expected_marker}")
      else()
        message(FATAL_ERROR "snapshot wrong-marker control lacks a known semantic suffix")
      endif()
      string(REPLACE "${_expected_marker}" "${_wrong_marker}"
        _log "${_log}")
    endif()
    if(_log STREQUAL "")
      message(FATAL_ERROR "snapshot marker mutation erased the whole CTest log")
    endif()
    file(WRITE "${_log_path}" "${_log}")
    gabbaboy_smoke_refresh_installed_evidence("${_root}"
      installed-consumer.log)
    if(_test_name STREQUAL "gabbaboy_installed_snapshot_save_restart" AND
        _state STREQUAL "wrong")
      set(_expected_reason
        "installed-installed-snapshot-save-restart-semantics-missing-or-duplicate")
    else()
      set(_expected_reason
        "installed-installed-expected-consumer-marker-missing-or-misattributed-${_test_name}")
    endif()
  elseif(mutation STREQUAL "wrong-installed-test-count")
    set(_route installed)
    set(_key test_count)
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _installed_report)
    gabbaboy_unique_value("${_installed_report}" "${_key}" _old _unique)
    if(NOT _unique OR NOT "${_old}" STREQUAL "${_expected_installed_count}")
      message(FATAL_ERROR
        "installed-count control expected a unique ${_expected_installed_count} test count")
    endif()
    set(_new 26)
    set(_expected_reason "installed-installed-test-count-mismatch")
  elseif(mutation STREQUAL "historical-installed-19")
    set(_route installed)
    set(_key test_count)
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _report)
    gabbaboy_unique_value("${_report}" test_count _old _unique)
    if(NOT _unique OR NOT "${_old}" STREQUAL "${_expected_installed_count}")
      message(FATAL_ERROR "historical 19-test control lacks current installed inventory")
    endif()
    set(_new 19)
    set(_expected_reason "installed-installed-test-count-mismatch")
  elseif(mutation MATCHES "^historical-installed-(27|29|33)$")
    set(_route installed)
    set(_key test_count)
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _report)
    gabbaboy_unique_value("${_report}" test_count _old _unique)
    if(NOT _unique OR NOT "${_old}" STREQUAL "${_expected_installed_count}")
      message(FATAL_ERROR "historical installed control lacks current 41-test evidence")
    endif()
    set(_new "${CMAKE_MATCH_1}")
    set(_expected_reason "installed-installed-test-count-mismatch")
  elseif(mutation STREQUAL "dmg-behavior-revision-3")
    set(_route installed)
    set(_key dmg_behavior_revision)
    set(_old 4)
    set(_new 3)
    set(_expected_reason "installed-battery-proof-field-mismatch-dmg_behavior_revision")
  elseif(mutation MATCHES "^wrong-battery-field:([A-Za-z0-9_]+)$")
    set(_route installed)
    set(_key "${CMAKE_MATCH_1}")
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _battery_report)
    gabbaboy_unique_value("${_battery_report}" "${_key}" _old _unique)
    if(NOT _unique)
      message(FATAL_ERROR "battery-field control cannot find unique ${_key}")
    endif()
    set(_new "${_old}-corrupted")
    set(_expected_reason "installed-battery-proof-field-mismatch-${_key}")
  elseif(mutation MATCHES "^missing-battery-field:([A-Za-z0-9_]+)$")
    set(_route installed)
    set(_key "${CMAKE_MATCH_1}")
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _battery_report)
    gabbaboy_unique_value("${_battery_report}" "${_key}" _old _unique)
    if(NOT _unique)
      message(FATAL_ERROR "missing battery-field control cannot find unique ${_key}")
    endif()
    set(_remove "${_key}=${_old}\n")
    set(_expected_reason "installed-battery-proof-field-mismatch-${_key}")
  elseif(mutation MATCHES "^duplicate-battery-field:([A-Za-z0-9_]+)$")
    set(_route installed)
    set(_key "${CMAKE_MATCH_1}")
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _battery_report)
    gabbaboy_unique_value("${_battery_report}" "${_key}" _old _unique)
    if(NOT _unique)
      message(FATAL_ERROR "duplicate battery-field control cannot find unique ${_key}")
    endif()
    set(_append "${_key}=${_old}\n")
    set(_expected_reason "installed-battery-proof-field-mismatch-${_key}")
  elseif(mutation STREQUAL "foreign-cgb-mbc5-identity")
    set(_route installed)
    set(_key cgb_mbc5_media_identity)
    set(_old gabbaboy-cgb-mbc5-battery-v1)
    set(_new gabbaboy-dmg-mbc5-battery-v1)
    set(_expected_reason "installed-battery-proof-field-mismatch-cgb_mbc5_media_identity")
  elseif(mutation MATCHES "^duplicate-battery-field:([A-Za-z0-9_]+)$")
    set(_route installed)
    set(_key "${CMAKE_MATCH_1}")
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _battery_report)
    gabbaboy_unique_value("${_battery_report}" "${_key}" _old _unique)
    if(NOT _unique)
      message(FATAL_ERROR "duplicate battery-field control cannot find unique ${_key}")
    endif()
    set(_append "${_key}=${_old}\n")
    set(_expected_reason "installed-battery-proof-field-mismatch-${_key}")
  elseif(mutation STREQUAL "wrong-installed-package-identity")
    set(_route installed)
    set(_key installed_package_identity)
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _package_report)
    gabbaboy_unique_value("${_package_report}" "${_key}" _old _unique)
    if(NOT _unique)
      message(FATAL_ERROR "installed-package control cannot find unique package identity")
    endif()
    set(_new "${_old}-substituted")
    set(_expected_reason "installed-installed-package-identity-mismatch")
  elseif(mutation STREQUAL "missing-installed-isolation")
    set(_route installed)
    set(_key isolation_stage)
    set(_remove "isolation_stage=gabbaboy-downstream checked_paths=checkout,build,staging outside_read=passed,passed,passed child_read=denied,denied,denied availability=unavailable,unavailable,unavailable result=passed\n")
    set(_expected_reason "installed-installed-identity-or-status-isolation_stage")
  elseif(mutation STREQUAL "old-two-path-isolation")
    set(_route installed)
    set(_key isolation_stage)
    set(_old "gabbaboy-downstream checked_paths=checkout,build,staging outside_read=passed,passed,passed child_read=denied,denied,denied availability=unavailable,unavailable,unavailable result=passed")
    set(_new "gabbaboy-downstream checked_paths=checkout,build availability=unavailable,unavailable result=passed")
    set(_expected_reason "installed-installed-identity-or-status-isolation_stage")
  elseif(mutation STREQUAL "missing-cgb-mbc5-recovery-marker" OR
      mutation STREQUAL "missing-cgb-mbc5-oracle-marker")
    set(_route installed)
    set(_log_path "${_root}/installed/installed-consumer.log")
    file(READ "${_log_path}" _log_contents)
    if(mutation STREQUAL "missing-cgb-mbc5-recovery-marker")
      set(_marker_line
        "gabbaboy_source_cgb_mbc5_save_recovery: writer-pid=201 first-restorer-pid=202 failed-writer-pid=203 recovery-pid=204 processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass\n")
      set(_expected_reason "installed-installed-expected-consumer-marker-missing-or-misattributed-gabbaboy_installed_cgb_mbc5_save_recovery")
    else()
      set(_marker_line
        "gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass\n")
      set(_expected_reason "installed-installed-expected-consumer-marker-missing-or-misattributed-gabbaboy_installed_cgb_mbc5_save_oracle_controls")
    endif()
    string(REPLACE "${_marker_line}" "" _log_contents "${_log_contents}")
    file(WRITE "${_log_path}" "${_log_contents}")
    file(SHA256 "${_log_path}" _new_hash)
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _report)
    gabbaboy_unique_value("${_report}" ctest_log_sha256 _old_hash _hash_unique)
    if(NOT _hash_unique)
      message(FATAL_ERROR "CGB MBC5 marker control has no recorded CTest log hash")
    endif()
    string(REPLACE "evidence=installed-consumer.log|${_old_hash}"
      "evidence=installed-consumer.log|sha256:${_new_hash}" _report "${_report}")
    file(WRITE "${_report_path}" "${_report}")
    set(_key ctest_log_sha256)
    set(_old "${_old_hash}")
    set(_new "sha256:${_new_hash}")
  elseif(mutation MATCHES "^cgb-mbc1-process:(restart|recovery)-pid-reused$")
    set(_log_path "${_root}/installed/installed-consumer.log")
    file(READ "${_log_path}" _log)
    if(CMAKE_MATCH_1 STREQUAL "restart")
      string(REPLACE "writer-pid=301 restorer-pid=302"
        "writer-pid=301 restorer-pid=301" _log "${_log}")
    else()
      string(REPLACE "writer-pid=303 first-restorer-pid=304 failed-writer-pid=305 recovery-pid=306"
        "writer-pid=303 first-restorer-pid=304 failed-writer-pid=303 recovery-pid=306"
        _log "${_log}")
    endif()
    file(WRITE "${_log_path}" "${_log}")
    gabbaboy_smoke_refresh_installed_evidence("${_root}"
      installed-consumer.log)
    set(_expected_reason
      "installed-installed-cgb-mbc1-process-identities-missing-or-not-distinct")
  elseif(mutation STREQUAL "wrong-executed-consumer-hash")
    set(_route source)
    set(_key executed_consumer_executable_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new sha256:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb)
    set(_expected_reason source-consumer-execution-identity-executed_consumer_executable_sha256)
  elseif(mutation STREQUAL "wrong-executed-consumer-path")
    set(_route source)
    set(_key executed_consumer_executable_path)
    set(_old gabbaboy_source_consumer)
    set(_new "/tmp/other/gabbaboy_source_consumer")
    set(_expected_reason source-consumer-execution-path-malformed)
  elseif(mutation STREQUAL "wrong-inventory-consumer-command")
    set(_route source)
    set(_file "ctest-inventory.json")
    file(READ "${_root}/source/${_file}" _contents)
    string(REPLACE "\"command\":[\"${_root}/source/gabbaboy_source_consumer\"]"
      "\"command\":[\"/tmp/other/gabbaboy_source_consumer\"]" _contents "${_contents}")
    file(WRITE "${_root}/source/${_file}" "${_contents}")
    file(SHA256 "${_root}/source/${_file}" _hash)
    set(_key ctest_inventory_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
    set(_expected_reason source-consumer-execution-command-mismatch-gabbaboy_source_battery_media)
  elseif(mutation STREQUAL "missing-source-report")
    file(REMOVE "${_root}/source/source-route.report")
  elseif(mutation STREQUAL "missing-installed-report")
    file(REMOVE "${_root}/installed/installed-route.report")
  elseif(mutation STREQUAL "source-profile")
    set(_route source)
    set(_key profile)
    set(_old gabbaboy-dmg-v1)
    set(_new other-profile)
  elseif(mutation STREQUAL "installed-configuration")
    set(_route installed)
    set(_key configuration)
    set(_old gabbaboy-dmg-default)
    set(_new gabbaboy-cgb)
  elseif(mutation STREQUAL "fixture-extent")
    set(_route source)
    set(_key fixture_bytes)
    set(_old 32768)
    set(_new 32769)
  elseif(mutation STREQUAL "fixture-digest")
    set(_route installed)
    set(_key fixture_sha256)
    set(_old sha256:50ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db)
    set(_new sha256:60ba02df4b36f99ace5dd1d3201110560b26e9e10b89d796300162103b46f4db)
  elseif(mutation STREQUAL "cgb-profile")
    set(_route source)
    set(_key cgb_profile)
    set(_old gabbaboy-cgb-v1)
    set(_new other-cgb-profile)
  elseif(mutation STREQUAL "cgb-fixture-digest")
    set(_route installed)
    set(_key cgb_fixture_sha256)
    set(_old sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac)
    set(_new sha256:320b77da64df9bef5362a87919b995336f949c2f5e950dd332521508d6d83da2)
  elseif(mutation STREQUAL "battery-fixture-digest")
    set(_route installed)
    set(_key battery_fixture_sha256)
    set(_old sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a)
    set(_new sha256:7a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a)
    set(_expected_reason installed-battery-proof-field-mismatch-battery_fixture_sha256)
  elseif(mutation STREQUAL "source-commit")
    set(_route source)
    set(_key source_commit)
    set(_old "${GABBABOY_EXPECTED_SOURCE_COMMIT}")
    set(_new f123456789abcdef0123456789abcdef01234567)
  elseif(mutation STREQUAL "wrong-origin")
    set(_route installed)
    set(_key core_origin)
    set(_old https://github.com/szTheory/gabbaboy.git)
    set(_new https://example.invalid/gabbaboy.git)
  elseif(mutation STREQUAL "wrong-version")
    set(_route source)
    set(_key core_version)
    set(_old 0.3.0)
    set(_new 0.3.1)
  elseif(mutation STREQUAL "wrong-core-revision")
    set(_route installed)
    set(_key core_revision)
    set(_old a3f3390451f9a893aa47475f15a722ada86daaa6)
    set(_new b3f3390451f9a893aa47475f15a722ada86daaa6)
  elseif(mutation STREQUAL "source-fingerprint")
    set(_route installed)
    set(_key source_worktree_fingerprint)
    set(_old "sha256:${GABBABOY_EXPECTED_SOURCE_FINGERPRINT}")
    set(_new sha256:1123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef)
  elseif(mutation STREQUAL "pair-build-id")
    set(_route installed)
    set(_key build_id)
    set(_old sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa)
    set(_new sha256:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb)
  elseif(mutation STREQUAL "wrong-target")
    set(_route installed)
    set(_key target)
    set(_old Darwin/arm64)
    set(_new Linux/x86_64)
  elseif(mutation STREQUAL "duplicate-key")
    set(_route source)
    set(_key profile)
    set(_append "profile=gabbaboy-dmg-v1\n")
  elseif(mutation STREQUAL "failed-status")
    set(_route installed)
    set(_key ctest_exit)
    set(_old 0)
    set(_new 8)
  elseif(mutation STREQUAL "timeout")
    set(_route installed)
    set(_key consumer_stage_timed_out)
    set(_old no)
    set(_new yes)
  elseif(mutation STREQUAL "stage-nonzero")
    set(_route installed)
    set(_key consumer_stage_exit)
    set(_old 0)
    set(_new 9)
  elseif(mutation STREQUAL "stage-cancelled")
    set(_route installed)
    set(_key consumer_stage_signal)
    set(_old none)
    set(_new TERM)
  elseif(mutation STREQUAL "cancelled")
    set(_route source)
    set(_key ctest_signal)
    set(_old none)
    set(_new TERM)
  elseif(mutation STREQUAL "failed-test-row")
    set(_route source)
    set(_key source_test_result)
    set(_old "gabbaboy_source_boundaries|passed")
    set(_new "gabbaboy_source_boundaries|failed")
  elseif(mutation STREQUAL "duplicate-test-row")
    set(_route installed)
    set(_key installed_test_result)
    set(_append "installed_test_result=gabbaboy_installed_session|passed\n")
  elseif(mutation STREQUAL "missing-test-row")
    set(_route source)
    set(_key source_test_result)
    set(_remove "source_test_result=gabbaboy_source_refusals|passed\n")
  elseif(mutation STREQUAL "traversal-reference")
    set(_route source)
    set(_key libfuturo_archive_ref)
    set(_old liblibfuturo.a)
    set(_new ../../outside.a)
  elseif(mutation STREQUAL "absolute-reference")
    set(_route installed)
    set(_key gabbaboy_archive_ref)
    set(_old libgabbaboy_core.a)
    set(_new /tmp/libgabbaboy_core.a)
  elseif(mutation STREQUAL "bad-artifact-hash")
    file(APPEND "${_root}/source/liblibfuturo.a" "tampered\n")
  elseif(mutation STREQUAL "missing-cgb-mbc1-fixture-artifact")
    file(REMOVE "${_root}/installed/cgb-mbc1-battery.gb")
    set(_expected_reason
      "installed-installed-cgb-mbc1-artifact-mismatch-cgb_mbc1_fixture_artifact_ref")
  elseif(mutation STREQUAL "changed-cgb-mbc1-fixture-artifact")
    file(APPEND "${_root}/installed/cgb-mbc1-battery.gb" "substituted\n")
    set(_expected_reason
      "installed-installed-cgb-mbc1-artifact-mismatch-cgb_mbc1_fixture_artifact_ref")
  elseif(mutation STREQUAL "cgb-mbc1-equal-consumer")
    file(COPY_FILE "${_root}/source/gabbaboy_source_consumer"
      "${_root}/installed/gabbaboy_installed_consumer")
    file(SHA256 "${_root}/installed/gabbaboy_installed_consumer" _same_hash)
    file(READ "${_root}/installed/installed-route.report" _report)
    foreach(_key IN ITEMS consumer_executable_sha256 executed_consumer_executable_sha256)
      gabbaboy_unique_value("${_report}" "${_key}" _old_hash _unique)
      if(NOT _unique)
        message(FATAL_ERROR "equal-consumer control cannot find ${_key}")
      endif()
      string(REPLACE "${_key}=${_old_hash}"
        "${_key}=sha256:${_same_hash}" _report "${_report}")
    endforeach()
    string(REGEX REPLACE
      "evidence=gabbaboy_installed_consumer[|]sha256:[0-9a-f]+"
      "evidence=gabbaboy_installed_consumer|sha256:${_same_hash}"
      _report "${_report}")
    file(READ "${_root}/installed/installed-consumer.process-facts.txt" _facts)
    string(REGEX REPLACE
      "gabbaboy_installed_consumer_before_sha256=sha256:[0-9a-f]+"
      "gabbaboy_installed_consumer_before_sha256=sha256:${_same_hash}"
      _facts "${_facts}")
    string(REGEX REPLACE
      "gabbaboy_installed_consumer_after_sha256=sha256:[0-9a-f]+"
      "gabbaboy_installed_consumer_after_sha256=sha256:${_same_hash}"
      _facts "${_facts}")
    file(WRITE "${_root}/installed/installed-consumer.process-facts.txt" "${_facts}")
    file(SHA256 "${_root}/installed/installed-consumer.process-facts.txt" _facts_hash)
    gabbaboy_unique_value("${_report}" ctest_process_sha256 _old_facts_hash _unique)
    if(NOT _unique)
      message(FATAL_ERROR "equal-consumer control cannot find process facts hash")
    endif()
    string(REPLACE "ctest_process_sha256=${_old_facts_hash}"
      "ctest_process_sha256=sha256:${_facts_hash}" _report "${_report}")
    string(REPLACE "evidence=installed-consumer.process-facts.txt|${_old_facts_hash}"
      "evidence=installed-consumer.process-facts.txt|sha256:${_facts_hash}"
      _report "${_report}")
    file(WRITE "${_root}/installed/installed-route.report" "${_report}")
    file(SHA256 "${_root}/installed/installed-route.report" _report_hash)
    file(WRITE "${_root}/installed/installed-route-report-identity.txt"
      "report_sha256=sha256:${_report_hash}\n")
    set(_expected_reason "source-installed-consumer-executable-not-distinct")
  elseif(mutation STREQUAL "installed-package-archive-mismatch")
    set(_route installed)
    file(APPEND "${_root}/installed/libgabbaboy_core.a" "substituted\n")
    file(SHA256 "${_root}/installed/libgabbaboy_core.a" _hash)
    set(_key gabbaboy_archive_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "missing-unsanitized-link")
    set(_route installed)
    file(REMOVE "${_root}/installed/gabbaboy_installed_link_check")
  elseif(mutation STREQUAL "missing-registration")
    set(_route installed)
    set(_file "installed-consumer.inventory.json")
    file(READ "${_root}/installed/${_file}" _contents)
    string(REPLACE "\"name\":\"gabbaboy_installed_boundaries\""
      "\"unregistered\":\"gabbaboy_installed_boundaries\""
      _contents "${_contents}")
    file(WRITE "${_root}/installed/${_file}" "${_contents}")
    file(SHA256 "${_root}/installed/${_file}" _hash)
    set(_key ctest_inventory_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "stale-log-failing-junit")
    set(_route source)
    file(READ "${_root}/source/ctest-results.junit.xml" _contents)
    string(REPLACE
      "<testcase name=\"gabbaboy_source_session\" status=\"run\" time=\"0.001\"></testcase>"
      "<testcase name=\"gabbaboy_source_session\" status=\"run\" time=\"0.001\"><failure/></testcase>"
      _contents "${_contents}")
    file(WRITE "${_root}/source/ctest-results.junit.xml" "${_contents}")
    file(SHA256 "${_root}/source/ctest-results.junit.xml" _hash)
    set(_key ctest_junit_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "junit-skipped")
    set(_route installed)
    set(_junit_path "${_root}/installed/installed-consumer.junit.xml")
    file(READ "${_junit_path}" _contents)
    string(REPLACE
      "<testcase name=\"gabbaboy_installed_mbc5_media\" status=\"run\" time=\"0.001\"></testcase>"
      "<testcase name=\"gabbaboy_installed_mbc5_media\" status=\"notrun\" time=\"0.001\"><skipped/></testcase>"
      _contents "${_contents}")
    file(WRITE "${_junit_path}" "${_contents}")
    file(SHA256 "${_junit_path}" _hash)
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _report)
    gabbaboy_unique_value("${_report}" ctest_junit_sha256 _old_hash _hash_unique)
    if(NOT _hash_unique)
      message(FATAL_ERROR "MBC5 skipped-row control has no recorded JUnit hash")
    endif()
    string(REPLACE "evidence=installed-consumer.junit.xml|${_old_hash}"
      "evidence=installed-consumer.junit.xml|sha256:${_hash}" _report "${_report}")
    file(WRITE "${_report_path}" "${_report}")
    set(_key ctest_junit_sha256)
    set(_old "${_old_hash}")
    set(_new "sha256:${_hash}")
    set(_expected_reason "installed-installed-junit-case-not-passed-gabbaboy_installed_mbc5_media")
  elseif(mutation STREQUAL "junit-disabled")
    set(_route source)
    file(READ "${_root}/source/ctest-results.junit.xml" _contents)
    string(REPLACE "status=\"run\"" "status=\"disabled\"" _contents "${_contents}")
    file(WRITE "${_root}/source/ctest-results.junit.xml" "${_contents}")
    file(SHA256 "${_root}/source/ctest-results.junit.xml" _hash)
    set(_key ctest_junit_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "process-nonzero")
    set(_route source)
    file(READ "${_root}/source/ctest-process-facts.txt" _contents)
    string(REPLACE "exit_status=0" "exit_status=8" _contents "${_contents}")
    file(WRITE "${_root}/source/ctest-process-facts.txt" "${_contents}")
    file(SHA256 "${_root}/source/ctest-process-facts.txt" _hash)
    set(_key ctest_process_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "duplicate-junit-case")
    set(_route installed)
    file(READ "${_root}/installed/installed-consumer.junit.xml" _contents)
    string(REPLACE "</testsuite>"
      "<testcase name=\"gabbaboy_installed_session\" status=\"run\" time=\"0.001\"></testcase></testsuite>"
      _contents "${_contents}")
    file(WRITE "${_root}/installed/installed-consumer.junit.xml" "${_contents}")
    file(SHA256 "${_root}/installed/installed-consumer.junit.xml" _hash)
    set(_key ctest_junit_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "duplicate-inventory-case")
    set(_route source)
    file(READ "${_root}/source/ctest-inventory.json" _contents)
    string(REPLACE "]}" ",{\"name\":\"gabbaboy_source_session\"}]}"
      _contents "${_contents}")
    file(WRITE "${_root}/source/ctest-inventory.json" "${_contents}")
    file(SHA256 "${_root}/source/ctest-inventory.json" _hash)
    set(_key ctest_inventory_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "wrong-channel-order")
    set(_route source)
    file(READ "${_root}/source/ctest-output.log" _contents)
    string(REPLACE "audio=stereo-s16" "audio=swapped-stereo-s16" _contents "${_contents}")
    file(WRITE "${_root}/source/ctest-output.log" "${_contents}")
    file(SHA256 "${_root}/source/ctest-output.log" _hash)
    set(_key ctest_log_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "wrong-oracle")
    set(_route installed)
    file(READ "${_root}/installed/installed-consumer.log" _contents)
    string(REPLACE "gabbaboy_source_oracle_controls:" "wrong_oracle:" _contents "${_contents}")
    file(WRITE "${_root}/installed/installed-consumer.log" "${_contents}")
    file(SHA256 "${_root}/installed/installed-consumer.log" _hash)
    set(_key ctest_log_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "wrong-package-resolution")
    set(_route installed)
    file(READ "${_root}/installed/package-resolution.txt" _contents)
    string(REPLACE "lib/libgabbaboy_core.a" "elsewhere/libgabbaboy_core.a"
      _contents "${_contents}")
    file(WRITE "${_root}/installed/package-resolution.txt" "${_contents}")
    file(SHA256 "${_root}/installed/package-resolution.txt" _hash)
    set(_key package_resolution_sha256)
    set(_old "sha256:[0-9a-f]+")
    set(_new "sha256:${_hash}")
  elseif(mutation STREQUAL "duplicate-package-resolution")
    set(_route installed)
    set(_resolution_path "${_root}/installed/package-resolution.txt")
    file(APPEND "${_resolution_path}"
      "gabbaboy-archive=elsewhere/libgabbaboy_core.a\n")
    file(SHA256 "${_resolution_path}" _hash)
    set(_key package_resolution_sha256)
    set(_new "sha256:${_hash}")
    set(_report_path "${_root}/installed/installed-route.report")
    file(READ "${_report_path}" _report)
    gabbaboy_unique_value("${_report}" package_resolution_sha256
      _old_hash _hash_unique)
    if(NOT _hash_unique)
      message(FATAL_ERROR "duplicate package-resolution control has no recorded hash")
    endif()
    string(REPLACE "evidence=package-resolution.txt|${_old_hash}"
      "evidence=package-resolution.txt|${_new}" _updated_report "${_report}")
    if(_updated_report STREQUAL _report)
      message(FATAL_ERROR "duplicate package-resolution control did not update its evidence hash")
    endif()
    set(_report "${_updated_report}")
    file(WRITE "${_report_path}" "${_report}")
    set(_old "${_old_hash}")
  elseif(mutation STREQUAL "missing-identity-sidecar")
    file(REMOVE "${_root}/installed/installed-route-report-identity.txt")
  else()
    message(FATAL_ERROR "unknown GabbaBoy result mutation '${mutation}'")
  endif()

  if(DEFINED _route AND DEFINED _key)
    set(_report_path "${_root}/${_route}/${_route}-route.report")
    file(READ "${_report_path}" _report)
    if(DEFINED _append)
      string(APPEND _report "${_append}")
    elseif(DEFINED _remove)
      string(REPLACE "${_remove}" "" _report "${_report}")
    else()
      string(REPLACE "${_key}=${_old}" "${_key}=${_new}" _changed "${_report}")
      if(_changed STREQUAL _report)
        string(REGEX REPLACE "${_key}=sha256:[0-9a-f]+"
          "${_key}=${_new}" _changed "${_report}")
      endif()
      if(_changed STREQUAL _report)
        message(FATAL_ERROR "mutation ${mutation} did not alter ${_key}")
      endif()
      set(_report "${_changed}")
    endif()
    file(WRITE "${_report_path}" "${_report}")
    file(SHA256 "${_report_path}" _report_hash)
    file(WRITE "${_root}/${_route}/${_route}-route-report-identity.txt"
      "report_sha256=sha256:${_report_hash}\n")
  endif()

  gabbaboy_validate_pair("${_root}/source" "${_root}/source/source-route.report"
    "${_root}/installed" "${_root}/installed/installed-route.report"
    "${GABBABOY_EXPECTED_SOURCE_COMMIT}" "${GABBABOY_EXPECTED_SOURCE_FINGERPRINT}"
    _valid _reason)
  if(_valid)
    message(FATAL_ERROR "mutation ${mutation} unexpectedly passed GabbaBoy validation")
  endif()
  if(DEFINED _expected_reason AND NOT _reason STREQUAL _expected_reason)
    message(FATAL_ERROR
      "mutation ${mutation} failed for the wrong reason: expected ${_expected_reason}, got ${_reason}")
  endif()
  if(mutation STREQUAL "duplicate-package-resolution" AND
      NOT _reason STREQUAL "installed-package-resolution-duplicate-gabbaboy-archive")
    message(FATAL_ERROR
      "duplicate package-resolution control failed for the wrong reason: ${_reason}")
  endif()
  message(STATUS "gabbaboy evidence mutation rejected: ${name} (${_reason})")
  file(REMOVE_RECURSE "${_root}")
endfunction()

function(gabbaboy_smoke_expect_reindexed_pair_accepted root)
  gabbaboy_smoke_create_pair("${root}")
  set(_report_path "${root}/installed/installed-route.report")
  file(READ "${_report_path}" _report)
  foreach(_spec IN ITEMS
      "liblibfuturo.a|libfuturo_archive_sha256"
      "libgabbaboy_core.a|gabbaboy_archive_sha256")
    string(REPLACE "|" ";" _parts "${_spec}")
    list(GET _parts 0 _archive)
    list(GET _parts 1 _hash_key)
    file(APPEND "${root}/installed/${_archive}" "install-time ranlib index\n")
    file(SHA256 "${root}/installed/${_archive}" _hash)
    gabbaboy_unique_value("${_report}" "${_hash_key}" _old_hash _hash_unique)
    if(NOT _hash_unique)
      message(FATAL_ERROR "reindexed-pair control is missing ${_hash_key}")
    endif()
    string(REPLACE "${_hash_key}=${_old_hash}"
      "${_hash_key}=sha256:${_hash}" _report "${_report}")
    string(REPLACE "evidence=${_archive}|${_old_hash}"
      "evidence=${_archive}|sha256:${_hash}" _report "${_report}")
    if(_archive STREQUAL "libgabbaboy_core.a")
      gabbaboy_unique_value("${_report}" installed_package_identity
        _old_package_identity _package_identity_unique)
      if(NOT _package_identity_unique)
        message(FATAL_ERROR "reindexed package control is missing installed package identity")
      endif()
      set(_new_package_identity
        "gabbaboy-0.3.0@a3f3390451f9a893aa47475f15a722ada86daaa6/archive=sha256:${_hash}")
      string(REPLACE "installed_package_identity=${_old_package_identity}"
        "installed_package_identity=${_new_package_identity}" _report "${_report}")
    endif()
  endforeach()
  file(WRITE "${_report_path}" "${_report}")
  file(SHA256 "${_report_path}" _report_hash)
  file(WRITE "${root}/installed/installed-route-report-identity.txt"
    "report_sha256=sha256:${_report_hash}\n")
  gabbaboy_validate_pair("${root}/source" "${root}/source/source-route.report"
    "${root}/installed" "${_report_path}"
    "${GABBABOY_EXPECTED_SOURCE_COMMIT}"
    "${GABBABOY_EXPECTED_SOURCE_FINGERPRINT}" _valid _reason)
  if(NOT _valid)
    message(FATAL_ERROR "valid reindexed source/installed pair was rejected: ${_reason}")
  endif()
  file(REMOVE_RECURSE "${root}")
endfunction()

function(gabbaboy_smoke_expect_unrelated_suite_failure_accepted root)
  gabbaboy_smoke_create_pair("${root}")
  set(_process_path "${root}/source/ctest-process-facts.txt")
  file(READ "${_process_path}" _process_facts)
  string(REPLACE "exit_status=0" "exit_status=8" _process_facts "${_process_facts}")
  file(WRITE "${_process_path}" "${_process_facts}")
  file(SHA256 "${_process_path}" _process_hash)

  set(_report_path "${root}/source/source-route.report")
  file(READ "${_report_path}" _report)
  string(REPLACE "suite_ctest_exit=0" "suite_ctest_exit=8" _report "${_report}")
  string(REGEX REPLACE "ctest_process_sha256=sha256:[0-9a-f]+"
    "ctest_process_sha256=sha256:${_process_hash}" _report "${_report}")
  file(WRITE "${_report_path}" "${_report}")
  file(SHA256 "${_report_path}" _report_hash)
  file(WRITE "${root}/source/source-route-report-identity.txt"
    "report_sha256=sha256:${_report_hash}\n")
  gabbaboy_validate_pair("${root}/source" "${_report_path}"
    "${root}/installed" "${root}/installed/installed-route.report"
    "${GABBABOY_EXPECTED_SOURCE_COMMIT}"
    "${GABBABOY_EXPECTED_SOURCE_FINGERPRINT}" _valid _reason)
  if(NOT _valid)
    message(FATAL_ERROR
      "passing GabbaBoy route was rejected when an unrelated suite test failed: ${_reason}")
  endif()
  file(REMOVE_RECURSE "${root}")
endfunction()

string(RANDOM LENGTH 8 ALPHABET 0123456789abcdef _nonce)
set(_positive_root "${CMAKE_CURRENT_BINARY_DIR}/gabbaboy-result-controls-positive-${_nonce}")
gabbaboy_smoke_create_pair("${_positive_root}")
gabbaboy_validate_pair("${_positive_root}/source"
  "${_positive_root}/source/source-route.report"
  "${_positive_root}/installed"
  "${_positive_root}/installed/installed-route.report"
  "${GABBABOY_EXPECTED_SOURCE_COMMIT}"
  "${GABBABOY_EXPECTED_SOURCE_FINGERPRINT}" _positive_ok _positive_reason)
if(NOT _positive_ok)
  message(FATAL_ERROR "positive GabbaBoy source/installed pair was rejected: ${_positive_reason}")
endif()
file(REMOVE_RECURSE "${_positive_root}")
set(_reindexed_root "${CMAKE_CURRENT_BINARY_DIR}/gabbaboy-result-controls-reindexed-${_nonce}")
gabbaboy_smoke_expect_reindexed_pair_accepted("${_reindexed_root}")
set(_unrelated_failure_root
  "${CMAKE_CURRENT_BINARY_DIR}/gabbaboy-result-controls-unrelated-suite-${_nonce}")
gabbaboy_smoke_expect_unrelated_suite_failure_accepted("${_unrelated_failure_root}")

set(_mutations
  missing_source_report|missing-source-report
  missing_installed_report|missing-installed-report
  wrong_profile|source-profile
  wrong_configuration|installed-configuration
  wrong_fixture_extent|fixture-extent
  wrong_fixture_digest|fixture-digest
  wrong_cgb_profile|cgb-profile
  wrong_cgb_fixture_digest|cgb-fixture-digest
  wrong_battery_fixture_bytes|wrong-battery-field:battery_fixture_bytes
  wrong_battery_fixture_digest|wrong-battery-field:battery_fixture_sha256
  wrong_battery_media_identity|wrong-battery-field:battery_media_identity
  wrong_battery_media_extent|wrong-battery-field:battery_media_extent
  wrong_dmg_api_revision|wrong-battery-field:dmg_api_revision
  stale_dmg_behavior_revision|dmg-behavior-revision-3
  wrong_dmg_behavior_revision|wrong-battery-field:dmg_behavior_revision
  wrong_battery_media_marker|wrong-battery-field:battery_media_marker
  wrong_battery_media_refusal_marker|wrong-battery-field:battery_media_refusal_marker
  wrong_battery_restart_marker|wrong-battery-field:battery_restart_marker
  wrong_battery_envelope_refusal_marker|wrong-battery-field:battery_envelope_refusal_marker
  wrong_battery_failure_recovery_marker|wrong-battery-field:battery_failure_recovery_marker
  wrong_battery_fresh_recovery_marker|wrong-battery-field:battery_fresh_recovery_marker
  wrong_battery_oracle_marker|wrong-battery-field:battery_oracle_marker
  wrong_mbc5_fixture_bytes|wrong-battery-field:mbc5_fixture_bytes
  wrong_mbc5_fixture_digest|wrong-battery-field:mbc5_fixture_sha256
  wrong_mbc5_provenance_reference|wrong-battery-field:mbc5_fixture_provenance_ref
  wrong_mbc5_provenance_digest|wrong-battery-field:mbc5_fixture_provenance_sha256
  wrong_fixture_license|wrong-battery-field:fixture_license
  wrong_fixture_license_digest|wrong-battery-field:fixture_license_sha256
  wrong_mbc5_media_identity|wrong-battery-field:mbc5_media_identity
  wrong_mbc5_media_extent|wrong-battery-field:mbc5_media_extent
  wrong_mbc5_media_marker|wrong-battery-field:mbc5_media_marker
  wrong_mbc5_refusal_marker|wrong-battery-field:mbc5_refusal_marker
  wrong_mbc5_restart_marker|wrong-battery-field:mbc5_restart_marker
  wrong_mbc5_envelope_refusal_marker|wrong-battery-field:mbc5_envelope_refusal_marker
  wrong_mbc5_failure_recovery_marker|wrong-battery-field:mbc5_failure_recovery_marker
  wrong_mbc5_oracle_marker|wrong-battery-field:mbc5_oracle_marker
  wrong_cgb_mbc5_api_revision|wrong-battery-field:cgb_mbc5_api_revision
  wrong_cgb_mbc5_behavior_revision|wrong-battery-field:cgb_mbc5_behavior_revision
  wrong_cgb_mbc5_profile|wrong-battery-field:cgb_mbc5_profile
  wrong_cgb_mbc5_configuration|wrong-battery-field:cgb_mbc5_configuration
  wrong_cgb_mbc5_fixture_bytes|wrong-battery-field:cgb_mbc5_fixture_bytes
  wrong_cgb_mbc5_fixture_digest|wrong-battery-field:cgb_mbc5_fixture_sha256
  wrong_cgb_mbc5_fixture_reference|wrong-battery-field:cgb_mbc5_fixture_ref
  wrong_cgb_mbc5_builder_hash|wrong-battery-field:cgb_mbc5_fixture_builder_sha256
  wrong_cgb_mbc5_fixture_check_hash|wrong-battery-field:cgb_mbc5_fixture_check_sha256
  wrong_cgb_mbc5_oracle_reference|wrong-battery-field:cgb_mbc5_oracle_ref
  wrong_cgb_mbc5_oracle_hash|wrong-battery-field:cgb_mbc5_oracle_sha256
  wrong_cgb_mbc5_media_identity|wrong-battery-field:cgb_mbc5_media_identity
  wrong_cgb_mbc5_media_extent|wrong-battery-field:cgb_mbc5_media_extent
  wrong_cgb_mbc5_preflight_marker|wrong-battery-field:cgb_mbc5_preflight_marker
  wrong_cgb_mbc5_media_marker|wrong-battery-field:cgb_mbc5_media_marker
  wrong_cgb_mbc5_admission_marker|wrong-battery-field:cgb_mbc5_admission_marker
  wrong_cgb_mbc5_refusal_marker|wrong-battery-field:cgb_mbc5_refusal_marker
  wrong_cgb_mbc5_restart_marker|wrong-battery-field:cgb_mbc5_restart_marker
  wrong_cgb_mbc5_envelope_marker|wrong-battery-field:cgb_mbc5_envelope_refusal_marker
  wrong_cgb_mbc5_recovery_marker|wrong-battery-field:cgb_mbc5_recovery_marker
  wrong_cgb_mbc5_oracle_marker|wrong-battery-field:cgb_mbc5_oracle_marker
  duplicate_cgb_mbc5_api_revision|duplicate-battery-field:cgb_mbc5_api_revision
  wrong_cgb_mbc1_api_revision|wrong-battery-field:cgb_mbc1_api_revision
  wrong_cgb_mbc1_behavior_revision|wrong-battery-field:cgb_mbc1_behavior_revision
  wrong_cgb_mbc1_profile|wrong-battery-field:cgb_mbc1_profile
  wrong_cgb_mbc1_configuration|wrong-battery-field:cgb_mbc1_configuration
  wrong_cgb_mbc1_fixture_bytes|wrong-battery-field:cgb_mbc1_fixture_bytes
  wrong_cgb_mbc1_fixture_digest|wrong-battery-field:cgb_mbc1_fixture_sha256
  missing_cgb_mbc1_summary_marker|missing-battery-field:cgb_mbc1_preflight_marker
  wrong_cgb_mbc1_fixture_reference|wrong-battery-field:cgb_mbc1_fixture_ref
  wrong_cgb_mbc1_builder_reference|wrong-battery-field:cgb_mbc1_fixture_builder_ref
  wrong_cgb_mbc1_builder_hash|wrong-battery-field:cgb_mbc1_fixture_builder_sha256
  wrong_cgb_mbc1_builder_source_hash|wrong-battery-field:cgb_mbc1_fixture_builder_source_sha256
  wrong_cgb_mbc1_checker_hash|wrong-battery-field:cgb_mbc1_fixture_check_sha256
  wrong_cgb_mbc1_checker_source_hash|wrong-battery-field:cgb_mbc1_fixture_check_source_sha256
  wrong_cgb_mbc1_oracle_reference|wrong-battery-field:cgb_mbc1_oracle_ref
  wrong_cgb_mbc1_oracle_hash|wrong-battery-field:cgb_mbc1_oracle_sha256
  wrong_cgb_mbc1_oracle_source_hash|wrong-battery-field:cgb_mbc1_oracle_source_sha256
  wrong_cgb_mbc1_rom_artifact_reference|wrong-battery-field:cgb_mbc1_fixture_artifact_ref
  wrong_cgb_mbc1_rom_artifact_hash|wrong-battery-field:cgb_mbc1_fixture_artifact_sha256
  wrong_cgb_mbc1_media_identity|wrong-battery-field:cgb_mbc1_media_identity
  wrong_cgb_mbc1_media_extent|wrong-battery-field:cgb_mbc1_media_extent
  wrong_cgb_mbc1_preflight_marker|wrong-battery-field:cgb_mbc1_preflight_marker
  wrong_cgb_mbc1_media_marker|wrong-battery-field:cgb_mbc1_media_marker
  wrong_cgb_mbc1_admission_marker|wrong-battery-field:cgb_mbc1_admission_marker
  wrong_cgb_mbc1_refusal_marker|wrong-battery-field:cgb_mbc1_refusal_marker
  wrong_cgb_mbc1_restart_marker|wrong-battery-field:cgb_mbc1_restart_marker
  wrong_cgb_mbc1_envelope_marker|wrong-battery-field:cgb_mbc1_envelope_refusal_marker
  wrong_cgb_mbc1_recovery_marker|wrong-battery-field:cgb_mbc1_recovery_marker
  wrong_cgb_mbc1_oracle_marker|wrong-battery-field:cgb_mbc1_oracle_marker
  duplicate_cgb_mbc1_api_revision|duplicate-battery-field:cgb_mbc1_api_revision
  missing_source_cgb_mbc1_case|test-row:source:missing:gabbaboy_source_cgb_mbc1_preflight
  failed_source_cgb_mbc1_case|test-row:source:failed:gabbaboy_source_cgb_mbc1_save_restart
  missing_installed_cgb_mbc1_case|test-row:installed:missing:gabbaboy_installed_cgb_mbc1_preflight
  failed_installed_cgb_mbc1_case|test-row:installed:failed:gabbaboy_installed_cgb_mbc1_save_restart
  skipped_installed_cgb_mbc1_case|cgb-mbc1-junit:skipped:gabbaboy_installed_cgb_mbc1_media
  missing_installed_cgb_mbc1_registration|cgb-mbc1-registration:gabbaboy_installed_cgb_mbc1_save_restart
  missing_installed_cgb_mbc1_marker|cgb-mbc1-marker:missing:gabbaboy_installed_cgb_mbc1_save_restart
  wrong_installed_cgb_mbc1_process_marker|cgb-mbc1-marker:wrong:gabbaboy_installed_cgb_mbc1_save_recovery
  reused_installed_cgb_mbc1_restart_pid|cgb-mbc1-process:restart-pid-reused
  reused_installed_cgb_mbc1_recovery_pid|cgb-mbc1-process:recovery-pid-reused
  missing_installed_cgb_mbc1_fixture_artifact|missing-cgb-mbc1-fixture-artifact
  changed_installed_cgb_mbc1_fixture_artifact|changed-cgb-mbc1-fixture-artifact
  equal_source_installed_consumer_proof|cgb-mbc1-equal-consumer
  foreign_cgb_mbc5_identity|foreign-cgb-mbc5-identity
  wrong_installed_package_identity|wrong-installed-package-identity
  missing_source_battery_media_row|test-row:source:missing:gabbaboy_source_battery_media
  duplicate_source_battery_media_row|test-row:source:duplicate:gabbaboy_source_battery_media
  failed_source_battery_media_row|test-row:source:failed:gabbaboy_source_battery_media
  missing_source_battery_refusals_row|test-row:source:missing:gabbaboy_source_battery_refusals
  duplicate_source_battery_refusals_row|test-row:source:duplicate:gabbaboy_source_battery_refusals
  failed_source_battery_refusals_row|test-row:source:failed:gabbaboy_source_battery_refusals
  missing_source_battery_restart_row|test-row:source:missing:gabbaboy_source_save_restart
  duplicate_source_battery_restart_row|test-row:source:duplicate:gabbaboy_source_save_restart
  failed_source_battery_restart_row|test-row:source:failed:gabbaboy_source_save_restart
  missing_source_battery_envelope_row|test-row:source:missing:gabbaboy_source_save_envelope_refusals
  duplicate_source_battery_envelope_row|test-row:source:duplicate:gabbaboy_source_save_envelope_refusals
  failed_source_battery_envelope_row|test-row:source:failed:gabbaboy_source_save_envelope_refusals
  missing_installed_battery_media_row|test-row:installed:missing:gabbaboy_installed_battery_media
  duplicate_installed_battery_media_row|test-row:installed:duplicate:gabbaboy_installed_battery_media
  failed_installed_battery_media_row|test-row:installed:failed:gabbaboy_installed_battery_media
  missing_installed_battery_refusals_row|test-row:installed:missing:gabbaboy_installed_battery_refusals
  duplicate_installed_battery_refusals_row|test-row:installed:duplicate:gabbaboy_installed_battery_refusals
  failed_installed_battery_refusals_row|test-row:installed:failed:gabbaboy_installed_battery_refusals
  missing_installed_battery_restart_row|test-row:installed:missing:gabbaboy_installed_save_restart
  duplicate_installed_battery_restart_row|test-row:installed:duplicate:gabbaboy_installed_save_restart
  failed_installed_battery_restart_row|test-row:installed:failed:gabbaboy_installed_save_restart
  missing_installed_battery_envelope_row|test-row:installed:missing:gabbaboy_installed_save_envelope_refusals
  duplicate_installed_battery_envelope_row|test-row:installed:duplicate:gabbaboy_installed_save_envelope_refusals
  failed_installed_battery_envelope_row|test-row:installed:failed:gabbaboy_installed_save_envelope_refusals
  missing_source_mbc5_media_row|test-row:source:missing:gabbaboy_source_mbc5_media
  duplicate_source_mbc5_media_row|test-row:source:duplicate:gabbaboy_source_mbc5_media
  failed_source_mbc5_media_row|test-row:source:failed:gabbaboy_source_mbc5_media
  missing_source_mbc5_refusals_row|test-row:source:missing:gabbaboy_source_mbc5_refusals
  duplicate_source_mbc5_refusals_row|test-row:source:duplicate:gabbaboy_source_mbc5_refusals
  failed_source_mbc5_refusals_row|test-row:source:failed:gabbaboy_source_mbc5_refusals
  missing_source_mbc5_restart_row|test-row:source:missing:gabbaboy_source_mbc5_save_restart
  duplicate_source_mbc5_restart_row|test-row:source:duplicate:gabbaboy_source_mbc5_save_restart
  failed_source_mbc5_restart_row|test-row:source:failed:gabbaboy_source_mbc5_save_restart
  missing_source_mbc5_envelope_row|test-row:source:missing:gabbaboy_source_mbc5_save_envelope_refusals
  duplicate_source_mbc5_envelope_row|test-row:source:duplicate:gabbaboy_source_mbc5_save_envelope_refusals
  failed_source_mbc5_envelope_row|test-row:source:failed:gabbaboy_source_mbc5_save_envelope_refusals
  missing_source_mbc5_oracle_row|test-row:source:missing:gabbaboy_source_mbc5_save_oracle_controls
  duplicate_source_mbc5_oracle_row|test-row:source:duplicate:gabbaboy_source_mbc5_save_oracle_controls
  failed_source_mbc5_oracle_row|test-row:source:failed:gabbaboy_source_mbc5_save_oracle_controls
  missing_installed_mbc5_media_row|test-row:installed:missing:gabbaboy_installed_mbc5_media
  duplicate_installed_mbc5_media_row|test-row:installed:duplicate:gabbaboy_installed_mbc5_media
  failed_installed_mbc5_media_row|test-row:installed:failed:gabbaboy_installed_mbc5_media
  missing_installed_mbc5_refusals_row|test-row:installed:missing:gabbaboy_installed_mbc5_refusals
  duplicate_installed_mbc5_refusals_row|test-row:installed:duplicate:gabbaboy_installed_mbc5_refusals
  failed_installed_mbc5_refusals_row|test-row:installed:failed:gabbaboy_installed_mbc5_refusals
  missing_installed_mbc5_restart_row|test-row:installed:missing:gabbaboy_installed_mbc5_save_restart
  duplicate_installed_mbc5_restart_row|test-row:installed:duplicate:gabbaboy_installed_mbc5_save_restart
  failed_installed_mbc5_restart_row|test-row:installed:failed:gabbaboy_installed_mbc5_save_restart
  missing_installed_mbc5_envelope_row|test-row:installed:missing:gabbaboy_installed_mbc5_save_envelope_refusals
  duplicate_installed_mbc5_envelope_row|test-row:installed:duplicate:gabbaboy_installed_mbc5_save_envelope_refusals
  failed_installed_mbc5_envelope_row|test-row:installed:failed:gabbaboy_installed_mbc5_save_envelope_refusals
  missing_installed_mbc5_oracle_row|test-row:installed:missing:gabbaboy_installed_mbc5_oracle_controls
  duplicate_installed_mbc5_oracle_row|test-row:installed:duplicate:gabbaboy_installed_mbc5_oracle_controls
  failed_installed_mbc5_oracle_row|test-row:installed:failed:gabbaboy_installed_mbc5_oracle_controls
  missing_source_cgb_mbc5_preflight_row|test-row:source:missing:gabbaboy_source_cgb_mbc5_preflight
  missing_source_cgb_mbc5_media_row|test-row:source:missing:gabbaboy_source_cgb_mbc5_media
  missing_source_cgb_mbc5_admission_row|test-row:source:missing:gabbaboy_source_cgb_mbc5_admission
  missing_source_cgb_mbc5_refusals_row|test-row:source:missing:gabbaboy_source_cgb_mbc5_refusals
  missing_source_cgb_mbc5_restart_row|test-row:source:missing:gabbaboy_source_cgb_mbc5_save_restart
  missing_source_cgb_mbc5_envelope_row|test-row:source:missing:gabbaboy_source_cgb_mbc5_save_envelope_refusals
  missing_source_cgb_mbc5_recovery_row|test-row:source:missing:gabbaboy_source_cgb_mbc5_save_recovery
  missing_source_cgb_mbc5_oracle_row|test-row:source:missing:gabbaboy_source_cgb_mbc5_save_oracle_controls
  missing_installed_cgb_mbc5_preflight_row|test-row:installed:missing:gabbaboy_installed_cgb_mbc5_preflight
  missing_installed_cgb_mbc5_media_row|test-row:installed:missing:gabbaboy_installed_cgb_mbc5_media
  missing_installed_cgb_mbc5_admission_row|test-row:installed:missing:gabbaboy_installed_cgb_mbc5_admission
  missing_installed_cgb_mbc5_refusals_row|test-row:installed:missing:gabbaboy_installed_cgb_mbc5_refusals
  missing_installed_cgb_mbc5_restart_row|test-row:installed:missing:gabbaboy_installed_cgb_mbc5_save_restart
  missing_installed_cgb_mbc5_envelope_row|test-row:installed:missing:gabbaboy_installed_cgb_mbc5_save_envelope_refusals
  missing_installed_cgb_mbc5_recovery_row|test-row:installed:missing:gabbaboy_installed_cgb_mbc5_save_recovery
  missing_installed_cgb_mbc5_oracle_row|test-row:installed:missing:gabbaboy_installed_cgb_mbc5_save_oracle_controls
  missing_installed_recovery_marker|missing-cgb-mbc5-recovery-marker
  missing_installed_oracle_marker|missing-cgb-mbc5-oracle-marker
  missing_installed_isolation|missing-installed-isolation
  missing_installed_isolation_for_cgb_mbc1|missing-installed-isolation
  historical_19_test_installed_evidence|historical-installed-19
  skipped_installed_mbc5_media|junit-skipped
  wrong_installed_test_count|wrong-installed-test-count
  historical_33_test_installed_evidence|historical-installed-33
  wrong_commit|source-commit
  wrong_origin|wrong-origin
  wrong_version|wrong-version
  wrong_core_revision|wrong-core-revision
  wrong_fingerprint|source-fingerprint
  wrong_build_identity|pair-build-id
  wrong_target|wrong-target
  duplicate_identity|duplicate-key
  nonzero_child|failed-status
  timeout|timeout
  stage_nonzero|stage-nonzero
  stage_cancelled|stage-cancelled
  cancellation|cancelled
  failed_case|failed-test-row
  duplicate_case|duplicate-test-row
  missing_case|missing-test-row
  traversal_path|traversal-reference
  absolute_path|absolute-reference
  bad_artifact_hash|bad-artifact-hash
  installed_package_archive_mismatch|installed-package-archive-mismatch
  missing_unsanitized_link|missing-unsanitized-link
  missing_registration|missing-registration
  stale_log_with_failing_junit|stale-log-failing-junit
  junit_skipped|junit-skipped
  junit_disabled|junit-disabled
  nonzero_process_with_passing_log|process-nonzero
  duplicate_junit_identity|duplicate-junit-case
  duplicate_inventory_identity|duplicate-inventory-case
  wrong_oracle|wrong-oracle
  wrong_channel_order|wrong-channel-order
  wrong_package_path|wrong-package-resolution
  duplicate_package_resolution|duplicate-package-resolution
  old_two_path_isolation|old-two-path-isolation
  historical_27_test_installed_evidence|historical-installed-27
  historical_29_test_installed_evidence|historical-installed-29
  historical_33_test_installed_evidence|historical-installed-33
  missing_identity_sidecar|missing-identity-sidecar)
foreach(_snapshot_test IN ITEMS
    gabbaboy_installed_snapshot_replay
    gabbaboy_installed_snapshot_capture
    gabbaboy_installed_snapshot_refusals
    gabbaboy_installed_snapshot_oracle_controls
    gabbaboy_installed_snapshot_save_restart
    gabbaboy_installed_snapshot_save_oracle_controls)
  foreach(_row_action IN ITEMS missing duplicate failed)
    list(APPEND _mutations
      "${_snapshot_test}_${_row_action}_row|snapshot-test-row:${_row_action}:${_snapshot_test}")
  endforeach()
  list(APPEND _mutations
    "${_snapshot_test}_missing_registration|snapshot-registration:${_snapshot_test}")
  foreach(_junit_state IN ITEMS skipped disabled failed)
    list(APPEND _mutations
      "${_snapshot_test}_junit_${_junit_state}|snapshot-junit:${_junit_state}:${_snapshot_test}")
  endforeach()
  foreach(_marker_state IN ITEMS missing wrong)
    list(APPEND _mutations
      "${_snapshot_test}_semantic_${_marker_state}|snapshot-marker:${_marker_state}:${_snapshot_test}")
  endforeach()
endforeach()
set(_snapshot_restart_wrong_control
  "gabbaboy_installed_snapshot_save_restart_semantic_wrong|snapshot-marker:wrong:gabbaboy_installed_snapshot_save_restart")
list(FIND _mutations "${_snapshot_restart_wrong_control}"
  _snapshot_restart_wrong_index)
if(NOT _snapshot_restart_wrong_index EQUAL -1)
  list(REMOVE_AT _mutations ${_snapshot_restart_wrong_index})
  list(PREPEND _mutations "${_snapshot_restart_wrong_control}")
endif()
foreach(_spec IN LISTS _mutations)
  string(REPLACE "|" ";" _parts "${_spec}")
  list(GET _parts 0 _name)
  list(GET _parts 1 _mutation)
  gabbaboy_smoke_expect_rejected("${_name}" "${_mutation}")
endforeach()
message(STATUS
  "gabbaboy_result_controls: valid and reindexed pairs accepted; unrelated full-suite test failure isolated; inconsistent, malformed, missing, failed and substituted evidence rejected result=pass")
