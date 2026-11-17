if(NOT DEFINED GABBABOY_SESSION_EXE OR GABBABOY_SESSION_EXE STREQUAL "")
  message(FATAL_ERROR
    "gabbaboy_source_snapshot_oracle_controls: consumer executable was not provided")
endif()
if(NOT EXISTS "${GABBABOY_SESSION_EXE}")
  message(FATAL_ERROR
    "gabbaboy_source_snapshot_oracle_controls: consumer executable is unavailable")
endif()

function(require_snapshot_success mode marker)
  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" "${mode}"
    RESULT_VARIABLE result
    OUTPUT_VARIABLE stdout
    ERROR_VARIABLE stderr
    TIMEOUT 15
  )
  if(NOT "${result}" STREQUAL "0")
    message(FATAL_ERROR
      "gabbaboy_source_snapshot_oracle_controls: ${mode} returned '${result}', expected ordinary exit 0\n${stdout}\n${stderr}")
  endif()
  set(output "${stdout}\n${stderr}")
  string(FIND "${output}" "${marker}" marker_index)
  if(marker_index EQUAL -1)
    message(FATAL_ERROR
      "gabbaboy_source_snapshot_oracle_controls: ${mode} omitted its exact success marker\n${output}")
  endif()
endfunction()

function(require_snapshot_failure mode kind diagnostic success_marker)
  execute_process(
    COMMAND "${GABBABOY_SESSION_EXE}" "${mode}" "${kind}"
    RESULT_VARIABLE result
    OUTPUT_VARIABLE stdout
    ERROR_VARIABLE stderr
    TIMEOUT 15
  )
  if(NOT "${result}" STREQUAL "1")
    message(FATAL_ERROR
      "gabbaboy_source_snapshot_oracle_controls: ${kind} returned '${result}', expected ordinary exit 1\n${stdout}\n${stderr}")
  endif()
  set(output "${stdout}\n${stderr}")
  string(FIND "${output}" "${diagnostic}" diagnostic_index)
  if(diagnostic_index EQUAL -1)
    message(FATAL_ERROR
      "gabbaboy_source_snapshot_oracle_controls: ${kind} omitted its exact diagnostic\n${output}")
  endif()
  string(FIND "${output}" "${success_marker}" success_index)
  if(NOT success_index EQUAL -1)
    message(FATAL_ERROR
      "gabbaboy_source_snapshot_oracle_controls: ${kind} emitted the normal success marker\n${output}")
  endif()
endfunction()

require_snapshot_success(
  "--snapshot-replay"
  "gabbaboy_source_snapshot_replay: capability=default,null unloaded=invalid frame=2,3 restore=continuation stop-ceiling=restorable media-generation=changed-once,identical-stable result=pass")
require_snapshot_success(
  "--snapshot-refusals"
  "gabbaboy_source_snapshot_refusals: vectors=46 status=exact checksum-repair=independent native-domain=GBBS-ram-enabled continuation=pre-frame,running,stopped media=full-span generation=receiver-local result=pass")

foreach(kind IN ITEMS status progress input video audio media-tail generation)
  require_snapshot_failure(
    "--snapshot-oracle-negative" "${kind}"
    "snapshot_oracle_mismatch: kind=${kind} vector=wrong-magic"
    "gabbaboy_source_snapshot_refusals:")
endforeach()

foreach(kind IN ITEMS wrapper-refusal native-refusal)
  require_snapshot_failure(
    "--snapshot-refusals-fail" "${kind}"
    "snapshot_refusal_injection: kind=${kind}"
    "gabbaboy_source_snapshot_refusals:")
endforeach()

message(STATUS
  "gabbaboy_source_snapshot_oracle_controls: wrong=status,progress,input,video,audio,media-tail,generation refusal-failures=wrapper-refusal,native-refusal ordinary-exit=1")
