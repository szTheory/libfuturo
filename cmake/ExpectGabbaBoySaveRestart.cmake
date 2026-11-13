if(NOT DEFINED GABBABOY_SESSION_EXE OR GABBABOY_SESSION_EXE STREQUAL "")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: consumer executable was not provided")
endif()
if(NOT EXISTS "${GABBABOY_SESSION_EXE}")
  message(FATAL_ERROR
    "gabbaboy_source_save_restart: consumer executable is unavailable")
endif()
if(NOT DEFINED GABBABOY_SAVE_TEST_MODE OR GABBABOY_SAVE_TEST_MODE STREQUAL "")
  set(GABBABOY_SAVE_TEST_MODE "restart")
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

if(GABBABOY_SAVE_TEST_MODE STREQUAL "refusals")
  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" --save-envelope-refusals "${save_path}"
    RESULT_VARIABLE refusal_result
    OUTPUT_VARIABLE refusal_stdout
    ERROR_VARIABLE refusal_stderr
    TIMEOUT 20
  )
  set(refusal_output "${refusal_stdout}\n${refusal_stderr}")
  string(FIND "${refusal_output}"
    "gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass"
    refusal_marker)
  if(NOT "${refusal_result}" STREQUAL "0" OR refusal_marker EQUAL -1)
    fail_save_test(
      "gabbaboy_source_save_envelope_refusals: malformed-envelope assertion failed\n${refusal_output}")
  endif()
elseif(NOT GABBABOY_SAVE_TEST_MODE STREQUAL "restart")
  fail_save_test(
    "gabbaboy_source_save_restart: unknown test mode '${GABBABOY_SAVE_TEST_MODE}'")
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

if(GABBABOY_SAVE_TEST_MODE STREQUAL "refusals")
  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" --save-failed-writer "${save_path}"
    RESULT_VARIABLE failure_result
    OUTPUT_VARIABLE failure_stdout
    ERROR_VARIABLE failure_stderr
    TIMEOUT 20
  )
  set(failure_output "${failure_stdout}\n${failure_stderr}")
  string(FIND "${failure_output}"
    "gabbaboy_source_save_failure_writer: prefix-write=failed-before-rename previous-envelope=exact previous-ack=exact stage-cleanup=pass result=pass"
    failure_marker)
  if(NOT "${failure_result}" STREQUAL "0" OR failure_marker EQUAL -1)
    fail_save_test(
      "gabbaboy_source_save_envelope_refusals: failed replacement did not preserve the prior commit\n${failure_output}")
  endif()

  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" --save-restorer "${save_path}"
    RESULT_VARIABLE recovery_result
    OUTPUT_VARIABLE recovery_stdout
    ERROR_VARIABLE recovery_stderr
    TIMEOUT 20
  )
  set(recovery_output "${recovery_stdout}\n${recovery_stderr}")
  string(FIND "${recovery_output}"
    "gabbaboy_source_save_restorer: imported-byte=1 continuation=2 import-before-advance=pass"
    recovery_marker)
  if(NOT "${recovery_result}" STREQUAL "0" OR recovery_marker EQUAL -1)
    fail_save_test(
      "gabbaboy_source_save_envelope_refusals: fresh recovery process did not restore the previous commit\n${recovery_output}")
  endif()
endif()

file(REMOVE_RECURSE "${save_scratch_dir}")
if(GABBABOY_SAVE_TEST_MODE STREQUAL "restart")
  message(STATUS
    "gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass")
else()
  message(STATUS
    "gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass")
endif()
