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

if(GABBABOY_BATTERY_ONLY)
  if(NOT DEFINED GABBABOY_ORACLE_ROUTE OR
     NOT GABBABOY_ORACLE_ROUTE MATCHES "^(source|installed)$")
    set(GABBABOY_ORACLE_ROUTE source)
  endif()
  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" --battery-media
    RESULT_VARIABLE battery_normal_result
    OUTPUT_VARIABLE battery_normal_stdout
    ERROR_VARIABLE battery_normal_stderr
    TIMEOUT 15
  )
  if(NOT "${battery_normal_result}" STREQUAL "0")
    message(FATAL_ERROR
      "gabbaboy_${GABBABOY_ORACLE_ROUTE}_battery_oracle_controls: normal battery route failed with '${battery_normal_result}'\n${battery_normal_stdout}\n${battery_normal_stderr}")
  endif()
  set(battery_normal_output "${battery_normal_stdout}\n${battery_normal_stderr}")
  set(battery_normal_marker
    "gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass")
  string(FIND "${battery_normal_output}" "${battery_normal_marker}"
    battery_normal_marker_index)
  if(battery_normal_marker_index EQUAL -1)
    message(FATAL_ERROR
      "gabbaboy_${GABBABOY_ORACLE_ROUTE}_battery_oracle_controls: normal battery route omitted its exact success marker\n${battery_normal_output}")
  endif()

  foreach(kind IN ITEMS progress tail identity)
    execute_process(
      COMMAND "${GABBABOY_SESSION_EXE}" --battery-oracle-negative "${kind}"
      RESULT_VARIABLE battery_wrong_result
      OUTPUT_VARIABLE battery_wrong_stdout
      ERROR_VARIABLE battery_wrong_stderr
      TIMEOUT 15
    )
    if(NOT "${battery_wrong_result}" STREQUAL "1")
      message(FATAL_ERROR
        "gabbaboy_${GABBABOY_ORACLE_ROUTE}_battery_oracle_controls: ${kind} mutation returned '${battery_wrong_result}', expected ordinary mismatch exit 1\n${battery_wrong_stdout}\n${battery_wrong_stderr}")
    endif()
    set(battery_wrong_output
      "${battery_wrong_stdout}\n${battery_wrong_stderr}")
    string(FIND "${battery_wrong_output}"
      "gabbaboy_battery_oracle_mismatch: kind=${kind}"
      battery_mismatch_marker)
    if(battery_mismatch_marker EQUAL -1)
      message(FATAL_ERROR
        "gabbaboy_${GABBABOY_ORACLE_ROUTE}_battery_oracle_controls: ${kind} mutation omitted its exact mismatch marker\n${battery_wrong_output}")
    endif()
  endforeach()

  foreach(kind IN ITEMS copy-import replacement-matrix)
    execute_process(
      COMMAND "${GABBABOY_SESSION_EXE}"
        --battery-media-refusals-fail "${kind}"
      RESULT_VARIABLE refusal_failure_result
      OUTPUT_VARIABLE refusal_failure_stdout
      ERROR_VARIABLE refusal_failure_stderr
      TIMEOUT 15
    )
    if(NOT "${refusal_failure_result}" STREQUAL "1")
      message(FATAL_ERROR
        "gabbaboy_${GABBABOY_ORACLE_ROUTE}_battery_oracle_controls: injected ${kind} refusal failure returned '${refusal_failure_result}', expected ordinary failure exit 1\n${refusal_failure_stdout}\n${refusal_failure_stderr}")
    endif()
    set(refusal_failure_output
      "${refusal_failure_stdout}\n${refusal_failure_stderr}")
    string(FIND "${refusal_failure_output}"
      "gabbaboy_battery_refusal_injection: kind=${kind}"
      refusal_failure_marker)
    if(refusal_failure_marker EQUAL -1)
      message(FATAL_ERROR
        "gabbaboy_${GABBABOY_ORACLE_ROUTE}_battery_oracle_controls: injected ${kind} refusal failure omitted its diagnostic\n${refusal_failure_output}")
    endif()
    string(FIND "${refusal_failure_output}"
      "gabbaboy_source_battery_refusals:" refusal_success_marker)
    if(NOT refusal_success_marker EQUAL -1)
      message(FATAL_ERROR
        "gabbaboy_${GABBABOY_ORACLE_ROUTE}_battery_oracle_controls: injected ${kind} refusal failure emitted the success marker\n${refusal_failure_output}")
    endif()
  endforeach()

  message(STATUS
    "gabbaboy_${GABBABOY_ORACLE_ROUTE}_battery_oracle_controls: route=${GABBABOY_ORACLE_ROUTE} wrong=progress,tail,identity ordinary-mismatch=1 refusal-failures=copy-import,replacement-matrix")
  return()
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

execute_process(
  COMMAND "${GABBABOY_SESSION_EXE}" --cgb-session
  RESULT_VARIABLE cgb_normal_result
  OUTPUT_VARIABLE cgb_normal_stdout
  ERROR_VARIABLE cgb_normal_stderr
  TIMEOUT 15
)
if(NOT "${cgb_normal_result}" STREQUAL "0")
  message(FATAL_ERROR
    "gabbaboy_source_oracle_controls: positive CGB route failed with '${cgb_normal_result}'\n${cgb_normal_stdout}\n${cgb_normal_stderr}")
endif()
set(cgb_normal_output "${cgb_normal_stdout}\n${cgb_normal_stderr}")
set(cgb_normal_marker
  "gabbaboy_cgb_source_session: source=${GABBABOY_EXPECTED_SOURCE} profile=gabbaboy-cgb-v1 configuration=gabbaboy-cgb-default interval=140448 fixture=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac video=rgb24 input=A audio=stereo-s16 result=pass")
string(FIND "${cgb_normal_output}" "${cgb_normal_marker}"
  cgb_normal_marker_index)
if(cgb_normal_marker_index EQUAL -1)
  message(FATAL_ERROR
    "gabbaboy_source_oracle_controls: positive CGB route omitted its exact success marker\n${cgb_normal_output}")
endif()

foreach(kind IN ITEMS channel mode count progress)
  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" --cgb-oracle-negative "${kind}"
    RESULT_VARIABLE wrong_result
    OUTPUT_VARIABLE wrong_stdout
    ERROR_VARIABLE wrong_stderr
    TIMEOUT 15
  )
  if(NOT "${wrong_result}" STREQUAL "1")
    message(FATAL_ERROR
      "gabbaboy_source_oracle_controls: CGB ${kind} mutation returned '${wrong_result}', expected ordinary mismatch exit 1\n${wrong_stdout}\n${wrong_stderr}")
  endif()
  set(wrong_output "${wrong_stdout}\n${wrong_stderr}")
  string(FIND "${wrong_output}"
    "gabbaboy_oracle_mismatch: profile=cgb kind=${kind}" mismatch_marker)
  if(mismatch_marker EQUAL -1)
    message(FATAL_ERROR
      "gabbaboy_source_oracle_controls: CGB ${kind} mutation omitted its exact mismatch marker\n${wrong_output}")
  endif()
endforeach()

message(STATUS
  "gabbaboy_source_oracle_controls: detected dmg=shade,channel,count,progress cgb=channel,mode,count,progress mismatches normal-exit=0 wrong-exit=1")
