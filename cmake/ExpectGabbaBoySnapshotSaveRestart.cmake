if(NOT DEFINED GABBABOY_SESSION_EXE OR GABBABOY_SESSION_EXE STREQUAL "")
  message(FATAL_ERROR
    "gabbaboy_source_snapshot_save_restart: consumer executable was not provided")
endif()
if(NOT EXISTS "${GABBABOY_SESSION_EXE}" OR IS_DIRECTORY "${GABBABOY_SESSION_EXE}")
  message(FATAL_ERROR
    "gabbaboy_source_snapshot_save_restart: consumer executable is unavailable")
endif()

set(snapshot_save_fixture_digest
  "6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a")
string(RANDOM LENGTH 16 ALPHABET 0123456789abcdef snapshot_save_suffix)
set(snapshot_save_scratch_dir
  "${CMAKE_CURRENT_BINARY_DIR}/gabbaboy-snapshot-save-${snapshot_save_suffix}")
if(EXISTS "${snapshot_save_scratch_dir}")
  message(FATAL_ERROR
    "gabbaboy_source_snapshot_save_restart: unique scratch directory already exists")
endif()
file(MAKE_DIRECTORY "${snapshot_save_scratch_dir}")
file(CHMOD "${snapshot_save_scratch_dir}"
  PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE)
if(NOT IS_DIRECTORY "${snapshot_save_scratch_dir}")
  message(FATAL_ERROR
    "gabbaboy_source_snapshot_save_restart: could not create owner-only scratch directory")
endif()
set(snapshot_save_fixture
  "${snapshot_save_scratch_dir}/generated-mbc1-battery.gb")
set(snapshot_save_checkpoint
  "${snapshot_save_scratch_dir}/r2.snapshot")
set(snapshot_save_storage "${snapshot_save_scratch_dir}/storage")
file(MAKE_DIRECTORY "${snapshot_save_storage}")
file(CHMOD "${snapshot_save_storage}"
  PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE)
if(NOT IS_DIRECTORY "${snapshot_save_storage}")
  message(FATAL_ERROR
    "gabbaboy_source_snapshot_save_restart: could not create save storage directory\nscratch=${snapshot_save_scratch_dir}")
endif()
set(snapshot_save_path "${snapshot_save_storage}/selected.save")

macro(fail_snapshot_save_test failure_message)
  message(FATAL_ERROR
    "${failure_message}\nscratch=${snapshot_save_scratch_dir}")
endmacro()

function(extract_snapshot_save_field marker key output_var)
  string(REGEX MATCH "(^| )${key}=[^ ]+" field_match "${marker}")
  if(field_match STREQUAL "")
    set(${output_var} "" PARENT_SCOPE)
  else()
    string(REPLACE "${key}=" "" field_value "${field_match}")
    string(STRIP "${field_value}" field_value)
    set(${output_var} "${field_value}" PARENT_SCOPE)
  endif()
endfunction()

function(validate_snapshot_save_digest value label)
  string(LENGTH "${value}" digest_length)
  if(NOT digest_length EQUAL 64 OR value MATCHES "[^0-9a-f]")
    message(FATAL_ERROR
      "gabbaboy_source_snapshot_save_restart: ${label} is not a lowercase SHA-256 digest")
  endif()
endfunction()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --emit-battery-fixture "${snapshot_save_fixture}"
  RESULT_VARIABLE fixture_result
  OUTPUT_VARIABLE fixture_stdout
  ERROR_VARIABLE fixture_stderr
  TIMEOUT 10
)
if(NOT "${fixture_result}" STREQUAL "0")
  fail_snapshot_save_test(
    "gabbaboy_source_snapshot_save_restart: fixture generation failed with '${fixture_result}'\n${fixture_stdout}\n${fixture_stderr}")
endif()
execute_process(
  COMMAND "${CMAKE_COMMAND}" -E sha256sum "${snapshot_save_fixture}"
  RESULT_VARIABLE fixture_hash_result
  OUTPUT_VARIABLE fixture_hash_stdout
  ERROR_VARIABLE fixture_hash_stderr
  TIMEOUT 10
)
string(FIND "${fixture_hash_stdout}" "${snapshot_save_fixture_digest}" fixture_hash_match)
if(NOT "${fixture_hash_result}" STREQUAL "0" OR fixture_hash_match EQUAL -1)
  fail_snapshot_save_test(
    "gabbaboy_source_snapshot_save_restart: fixture digest differs from its literal\n${fixture_hash_stdout}\n${fixture_hash_stderr}")
endif()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --snapshot-save-producer
    "${snapshot_save_checkpoint}" "${snapshot_save_storage}"
  RESULT_VARIABLE producer_result
  OUTPUT_VARIABLE producer_stdout
  ERROR_VARIABLE producer_stderr
  TIMEOUT 20
)
set(producer_output "${producer_stdout}\n${producer_stderr}")
string(REGEX MATCHALL
  "gabbaboy_source_snapshot_save_producer:[^\r\n]*"
  producer_markers "${producer_output}")
list(LENGTH producer_markers producer_marker_count)
if(NOT "${producer_result}" STREQUAL "0" OR
   NOT producer_marker_count EQUAL 1)
  fail_snapshot_save_test(
    "gabbaboy_source_snapshot_save_restart: producer failed or emitted an ambiguous marker (exit='${producer_result}')\n${producer_output}")
endif()
list(GET producer_markers 0 producer_marker)
foreach(required IN ITEMS "result=pass")
  string(FIND "${producer_marker}" "${required}" required_index)
  if(required_index EQUAL -1)
    fail_snapshot_save_test(
      "gabbaboy_source_snapshot_save_restart: producer marker lacks ${required}\n${producer_output}")
  endif()
endforeach()
foreach(field IN ITEMS profile configuration build fixture snapshot r2-payload
                       r3-payload r2-envelope r3-envelope-digest producer-pid)
  extract_snapshot_save_field("${producer_marker}" "${field}" "producer_${field}")
  if(producer_${field} STREQUAL "")
    fail_snapshot_save_test(
      "gabbaboy_source_snapshot_save_restart: producer marker lacks ${field}\n${producer_output}")
  endif()
endforeach()
foreach(field IN ITEMS fixture snapshot r2-payload r3-payload r2-envelope
                       r3-envelope-digest)
  validate_snapshot_save_digest("${producer_${field}}" "producer ${field}")
endforeach()
string(LENGTH "${producer_build}" producer_build_length)
if(NOT producer_fixture STREQUAL snapshot_save_fixture_digest OR
   NOT producer_profile STREQUAL "gabbaboy-dmg-v1" OR
   NOT producer_configuration STREQUAL "gabbaboy-dmg-default" OR
   NOT producer_build MATCHES "^sha256:[0-9a-f]+$" OR
   NOT producer_build_length EQUAL 71 OR
   producer_r2_payload STREQUAL producer_r3_payload OR
   producer_r2-envelope STREQUAL producer_r3-envelope-digest OR
   NOT producer_producer-pid MATCHES "^[1-9][0-9]*$")
  fail_snapshot_save_test(
    "gabbaboy_source_snapshot_save_restart: producer identity, payload, envelope, or PID evidence differs\n${producer_output}")
endif()

if(NOT EXISTS "${snapshot_save_checkpoint}" OR
   NOT EXISTS "${snapshot_save_path}")
  fail_snapshot_save_test(
    "gabbaboy_source_snapshot_save_restart: producer did not leave the snapshot and selected save")
endif()
file(GLOB storage_entries LIST_DIRECTORIES false "${snapshot_save_storage}/*")
list(LENGTH storage_entries storage_entry_count)
if(NOT storage_entry_count EQUAL 1 OR
   NOT storage_entries STREQUAL snapshot_save_path)
  fail_snapshot_save_test(
    "gabbaboy_source_snapshot_save_restart: storage contains files other than selected.save")
endif()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --snapshot-save-restorer
    "${snapshot_save_checkpoint}" "${snapshot_save_path}"
  RESULT_VARIABLE restorer_result
  OUTPUT_VARIABLE restorer_stdout
  ERROR_VARIABLE restorer_stderr
  TIMEOUT 20
)
set(restorer_output "${restorer_stdout}\n${restorer_stderr}")
string(REGEX MATCHALL
  "gabbaboy_source_snapshot_save_restorer:[^\r\n]*"
  restorer_markers "${restorer_output}")
list(LENGTH restorer_markers restorer_marker_count)
if(NOT "${restorer_result}" STREQUAL "0" OR
   NOT restorer_marker_count EQUAL 1)
  fail_snapshot_save_test(
    "gabbaboy_source_snapshot_save_restart: restorer failed or emitted an ambiguous marker (exit='${restorer_result}')\n${restorer_output}")
endif()
list(GET restorer_markers 0 restorer_marker)
foreach(required IN ITEMS
    "import-before-advance=pass" "restore-before-advance=pass"
    "selected-r3=exact" "pre-rename=failed" "r3-envelope=exact"
    "r3-ack=exact" "live-r2=exact" "stage-cleanup=pass"
    "r2-restaged=pass" "r2-reopen-before-ack=pass"
    "continuation=literal" "result=pass")
  string(FIND "${restorer_marker}" "${required}" required_index)
  if(required_index EQUAL -1)
    fail_snapshot_save_test(
      "gabbaboy_source_snapshot_save_restart: restorer marker lacks ${required}\n${restorer_output}")
  endif()
endforeach()
foreach(field IN ITEMS profile configuration build fixture snapshot r2-payload
                       r3-payload r3-envelope-digest r2-commit-envelope
                       restorer-pid)
  extract_snapshot_save_field("${restorer_marker}" "${field}" "restorer_${field}")
  if(restorer_${field} STREQUAL "")
    fail_snapshot_save_test(
      "gabbaboy_source_snapshot_save_restart: restorer marker lacks ${field}\n${restorer_output}")
  endif()
endforeach()
foreach(field IN ITEMS fixture snapshot r2-payload r3-payload
                       r3-envelope-digest r2-commit-envelope)
  validate_snapshot_save_digest("${restorer_${field}}" "restorer ${field}")
endforeach()
string(LENGTH "${restorer_build}" restorer_build_length)
if(NOT restorer_profile STREQUAL producer_profile OR
   NOT restorer_configuration STREQUAL producer_configuration OR
   NOT restorer_build STREQUAL producer_build OR
   NOT restorer_fixture STREQUAL producer_fixture OR
   NOT restorer_snapshot STREQUAL producer_snapshot OR
   NOT restorer_r2-payload STREQUAL producer_r2-payload OR
   NOT restorer_r3-payload STREQUAL producer_r3-payload OR
   NOT restorer_r3-envelope-digest STREQUAL producer_r3-envelope-digest OR
   NOT restorer_build MATCHES "^sha256:[0-9a-f]+$" OR
   NOT restorer_build_length EQUAL 71 OR
   NOT restorer_restorer-pid MATCHES "^[1-9][0-9]*$" OR
   restorer_restorer-pid STREQUAL producer_producer-pid OR
   restorer_r2-commit-envelope STREQUAL restorer_r3-envelope-digest)
  fail_snapshot_save_test(
    "gabbaboy_source_snapshot_save_restart: restorer identity, exact payload/envelope, or distinct-PID evidence differs\n${restorer_output}")
endif()

file(REMOVE_RECURSE "${snapshot_save_scratch_dir}")
message(STATUS
  "gabbaboy_source_snapshot_save_restart: producer-pid=${producer_producer-pid} restorer-pid=${restorer_restorer-pid} fixture-digest=sha256:${snapshot_save_fixture_digest} import-before-advance=pass restore-before-advance=pass selected-r3=exact pre-rename=failed r3-envelope=exact r3-ack=exact live-r2=exact stage-cleanup=pass r2-restaged=pass r2-reopen-before-ack=pass continuation=literal result=pass")
