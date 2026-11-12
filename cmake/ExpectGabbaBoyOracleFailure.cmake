if(NOT DEFINED GABBABOY_SESSION_EXE OR GABBABOY_SESSION_EXE STREQUAL "")
  message(FATAL_ERROR
    "gabbaboy_source_oracle_controls: consumer executable was not provided")
endif()
if(NOT EXISTS "${GABBABOY_SESSION_EXE}")
  message(FATAL_ERROR
    "gabbaboy_source_oracle_controls: consumer executable is unavailable")
endif()
if(NOT DEFINED GABBABOY_EXPECTED_SOURCE OR
   GABBABOY_EXPECTED_SOURCE STREQUAL "")
  message(FATAL_ERROR
    "gabbaboy_source_oracle_controls: exact source identity was not provided")
endif()

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}"
  RESULT_VARIABLE normal_result
  OUTPUT_VARIABLE normal_stdout
  ERROR_VARIABLE normal_stderr
  TIMEOUT 15
)
if(NOT "${normal_result}" STREQUAL "0")
  message(FATAL_ERROR
    "gabbaboy_source_oracle_controls: normal route failed with '${normal_result}'\n${normal_stdout}\n${normal_stderr}")
endif()
set(normal_output "${normal_stdout}\n${normal_stderr}")
set(normal_marker
  "gabbaboy_source_session: source=${GABBABOY_EXPECTED_SOURCE} profile=gabbaboy-dmg-v1 configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass")
string(FIND "${normal_output}" "${normal_marker}" normal_marker_index)
if(normal_marker_index EQUAL -1)
  message(FATAL_ERROR
    "gabbaboy_source_oracle_controls: normal route omitted its exact success marker\n${normal_output}")
endif()

foreach(kind IN ITEMS shade channel count progress)
  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" --oracle-negative "${kind}"
    RESULT_VARIABLE wrong_result
    OUTPUT_VARIABLE wrong_stdout
    ERROR_VARIABLE wrong_stderr
    TIMEOUT 15
  )
  if(NOT "${wrong_result}" STREQUAL "1")
    message(FATAL_ERROR
      "gabbaboy_source_oracle_controls: ${kind} mutation returned '${wrong_result}', expected ordinary mismatch exit 1\n${wrong_stdout}\n${wrong_stderr}")
  endif()
  set(wrong_output "${wrong_stdout}\n${wrong_stderr}")
  string(FIND "${wrong_output}"
    "gabbaboy_oracle_mismatch: kind=${kind}" mismatch_marker)
  if(mismatch_marker EQUAL -1)
    message(FATAL_ERROR
      "gabbaboy_source_oracle_controls: ${kind} mutation omitted its exact mismatch marker\n${wrong_output}")
  endif()
endforeach()

message(STATUS
  "gabbaboy_source_oracle_controls: detected shade,channel,count,progress mismatches normal-exit=0 wrong-exit=1")
