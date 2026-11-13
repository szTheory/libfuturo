if(NOT DEFINED GABBABOY_SESSION_EXE OR GABBABOY_SESSION_EXE STREQUAL "")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: consumer executable was not provided")
endif()
if(NOT EXISTS "${GABBABOY_SESSION_EXE}")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: consumer executable is unavailable")
endif()
string(RANDOM LENGTH 16 ALPHABET 0123456789abcdef save_suffix)
set(save_scratch_dir
    "${CMAKE_CURRENT_BINARY_DIR}/gabbaboy-save-${save_suffix}")
if(EXISTS "${save_scratch_dir}")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: unique scratch directory already exists")
endif()
file(MAKE_DIRECTORY "${save_scratch_dir}")
if(NOT IS_DIRECTORY "${save_scratch_dir}")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: could not create scratch directory")
endif()
set(fixture_path "${save_scratch_dir}/generated-mbc1-battery.gb")
set(save_work_dir "${save_scratch_dir}/storage")
file(MAKE_DIRECTORY "${save_work_dir}")
if(NOT IS_DIRECTORY "${save_work_dir}")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: could not create storage directory")
endif()
set(save_path "${save_work_dir}/selected.save")
macro(fail_save_test failure_message)
  message(FATAL_ERROR "${failure_message}\nscratch=${save_scratch_dir}")
endmacro()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --emit-battery-fixture "${fixture_path}"
  RESULT_VARIABLE fixture_result
  OUTPUT_VARIABLE fixture_stdout
  ERROR_VARIABLE fixture_stderr
  TIMEOUT 10
)
if(NOT "${fixture_result}" STREQUAL "0")
  fail_save_test(
    "gabbaboy_source_save_restart: fixture generation failed with '${fixture_result}'\n${fixture_stdout}\n${fixture_stderr}")
endif()
execute_process(
  COMMAND "${CMAKE_COMMAND}" -E sha256sum "${fixture_path}"
  RESULT_VARIABLE hash_result
  OUTPUT_VARIABLE hash_stdout
  ERROR_VARIABLE hash_stderr
  TIMEOUT 10
)
string(FIND "${hash_stdout}"
  "6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a"
  hash_marker)
if(NOT "${hash_result}" STREQUAL "0" OR hash_marker EQUAL -1)
  fail_save_test(
    "gabbaboy_source_save_restart: generated fixture digest did not match its independent literal\n${hash_stdout}\n${hash_stderr}")
endif()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --save-writer "${save_work_dir}"
  RESULT_VARIABLE writer_result
  OUTPUT_VARIABLE writer_stdout
  ERROR_VARIABLE writer_stderr
  TIMEOUT 20
)
set(writer_output "${writer_stdout}\n${writer_stderr}")
string(FIND "${writer_output}"
  "gabbaboy_source_save_writer: guest-byte=1 generation=2 committed-payload=exact idempotent-commit=byte-identical result=pass"
  writer_marker)
if(NOT "${writer_result}" STREQUAL "0" OR writer_marker EQUAL -1)
  fail_save_test(
    "gabbaboy_source_save_restart: successful writer or exact acknowledgment marker failed\n${writer_output}")
endif()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --save-restorer "${save_path}"
  RESULT_VARIABLE restorer_result
  OUTPUT_VARIABLE restorer_stdout
  ERROR_VARIABLE restorer_stderr
  TIMEOUT 20
)
set(restorer_output "${restorer_stdout}\n${restorer_stderr}")
string(FIND "${restorer_output}"
  "gabbaboy_source_save_restorer: imported-byte=1 continuation=2 import-before-advance=pass"
  restorer_marker)
if(NOT "${restorer_result}" STREQUAL "0" OR restorer_marker EQUAL -1)
  fail_save_test(
    "gabbaboy_source_save_restart: distinct restorer did not recover the committed checkpoint\n${restorer_output}")
endif()

file(REMOVE_RECURSE "${save_scratch_dir}")
message(STATUS
  "gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass")
