if(NOT DEFINED NESTURBATOR_SESSION_EXE OR
   NESTURBATOR_SESSION_EXE STREQUAL "")
  message(FATAL_ERROR
    "nesturbator_save_restart: session executable was not provided")
endif()
if(NOT EXISTS "${NESTURBATOR_SESSION_EXE}")
  message(FATAL_ERROR
    "nesturbator_save_restart: executable does not exist: ${NESTURBATOR_SESSION_EXE}")
endif()
if(NOT DEFINED NESTURBATOR_SAVE_FIXTURE OR
   NESTURBATOR_SAVE_FIXTURE STREQUAL "")
  message(FATAL_ERROR
    "nesturbator_save_restart: fixture output path was not provided")
endif()

execute_process(
  COMMAND "${NESTURBATOR_SESSION_EXE}" --emit-save-fixture
          "${NESTURBATOR_SAVE_FIXTURE}"
  RESULT_VARIABLE fixture_result
  OUTPUT_VARIABLE fixture_stdout
  ERROR_VARIABLE fixture_stderr
  TIMEOUT 10
)
if(NOT "${fixture_result}" STREQUAL "0")
  message(FATAL_ERROR
    "nesturbator_save_restart: fixture generation failed with '${fixture_result}'\n${fixture_stdout}\n${fixture_stderr}")
endif()
set(fixture_output "${fixture_stdout}\n${fixture_stderr}")
set(expected_fixture_marker
  "nesturbator_session: emitted generated-mmc1-battery bytes=40976 sha256=2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9")
string(FIND "${fixture_output}" "${expected_fixture_marker}" fixture_marker)
if(fixture_marker EQUAL -1)
  message(FATAL_ERROR
    "nesturbator_save_restart: required generated fixture digest marker is missing or incorrect\n${fixture_output}")
endif()
execute_process(
  COMMAND "${CMAKE_COMMAND}" -E sha256sum "${NESTURBATOR_SAVE_FIXTURE}"
  RESULT_VARIABLE hash_result
  OUTPUT_VARIABLE hash_stdout
  ERROR_VARIABLE hash_stderr
  TIMEOUT 10
)
if(NOT "${hash_result}" STREQUAL "0" OR
   NOT hash_stdout MATCHES
     "^2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9[ \t]")
  message(FATAL_ERROR
    "nesturbator_save_restart: generated fixture file digest did not match its exact marker\n${hash_stdout}\n${hash_stderr}")
endif()

execute_process(
  COMMAND "${NESTURBATOR_SESSION_EXE}" --save-restart
  RESULT_VARIABLE journey_result
  OUTPUT_VARIABLE journey_stdout
  ERROR_VARIABLE journey_stderr
  TIMEOUT 45
)
if(NOT "${journey_result}" STREQUAL "0")
  message(FATAL_ERROR
    "nesturbator_save_restart: save/restart journey failed with '${journey_result}'\n${journey_stdout}\n${journey_stderr}")
endif()
set(journey_output "${journey_stdout}\n${journey_stderr}")
foreach(required_marker IN ITEMS
    "nesturbator_save_writer: guest-byte=3"
    "nesturbator_save_restorer: imported-byte=3 continuation=4"
    "nesturbator_save_session: failed-write-recovery=old-commit-old-ack-fresh-restorer result=pass")
  string(FIND "${journey_output}" "${required_marker}" marker_position)
  if(marker_position EQUAL -1)
    message(FATAL_ERROR
      "nesturbator_save_restart: required result marker is missing: ${required_marker}\n${journey_output}")
  endif()
endforeach()

message(STATUS
  "nesturbator_save_restart: fixture-sha256=2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9 save-restart=pass failed-write-recovery=pass result=pass")
file(REMOVE "${NESTURBATOR_SAVE_FIXTURE}")
