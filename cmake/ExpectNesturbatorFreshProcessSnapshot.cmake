if(NOT DEFINED NESTURBATOR_SESSION_EXE OR
   NESTURBATOR_SESSION_EXE STREQUAL "")
  message(FATAL_ERROR
    "nesturbator_fresh_process_snapshot: session executable was not provided")
endif()
if(NOT EXISTS "${NESTURBATOR_SESSION_EXE}")
  message(FATAL_ERROR
    "nesturbator_fresh_process_snapshot: executable does not exist: ${NESTURBATOR_SESSION_EXE}")
endif()

set(supervisor
  "${CMAKE_CURRENT_LIST_DIR}/../tests/nesturbator_fresh_process_supervisor.sh")
if(NOT EXISTS "${supervisor}")
  message(FATAL_ERROR
    "nesturbator_fresh_process_snapshot: shared supervisor does not exist: ${supervisor}")
endif()

execute_process(
  COMMAND /bin/sh "${supervisor}" "${NESTURBATOR_SESSION_EXE}"
  RESULT_VARIABLE supervisor_result
  OUTPUT_VARIABLE supervisor_output
  ERROR_VARIABLE supervisor_error
  TIMEOUT 105
)
if(NOT "${supervisor_result}" STREQUAL "0")
  message(FATAL_ERROR
    "nesturbator_fresh_process_snapshot: supervisor failed (${supervisor_result})\n${supervisor_output}\n${supervisor_error}")
endif()
if(NOT "${supervisor_output}" MATCHES "event=supervisor-success")
  message(FATAL_ERROR
    "nesturbator_fresh_process_snapshot: supervisor success evidence is missing\n${supervisor_output}\n${supervisor_error}")
endif()
message(STATUS "${supervisor_output}")
