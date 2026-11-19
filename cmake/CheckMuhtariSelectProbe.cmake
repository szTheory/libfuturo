set(_muhtari_select_expected_pin "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")

foreach(_required_var
    MUHTARI_SELECT_EXE
    MUHTARI_SELECT_SOURCE_DIR
    MUHTARI_SELECT_PIN
    MUHTARI_SELECT_API
    MUHTARI_SELECT_VERSION
    MUHTARI_SELECT_CMAKE_VERSION
    MUHTARI_SELECT_ARCH
    MUHTARI_SELECT_COMPILER
    MUHTARI_SELECT_SYSROOT)
  if(NOT DEFINED ${_required_var} OR "${${_required_var}}" STREQUAL "")
    message(FATAL_ERROR
      "muhtari_select_gate: missing required value ${_required_var}")
  endif()
endforeach()

if(NOT MUHTARI_SELECT_PIN STREQUAL _muhtari_select_expected_pin OR
   NOT MUHTARI_SELECT_API STREQUAL "7" OR
   NOT MUHTARI_SELECT_VERSION STREQUAL "0.10.0" OR
   NOT MUHTARI_SELECT_ARCH STREQUAL "arm64")
  message(FATAL_ERROR
    "muhtari_select_gate: wrong build identity pin=${MUHTARI_SELECT_PIN} "
    "api=${MUHTARI_SELECT_API} version=${MUHTARI_SELECT_VERSION} "
    "arch=${MUHTARI_SELECT_ARCH}")
endif()
if(NOT EXISTS "${MUHTARI_SELECT_EXE}" OR
   NOT EXISTS "${MUHTARI_SELECT_SOURCE_DIR}/include/muhtari.h" OR
   NOT IS_DIRECTORY "${MUHTARI_SELECT_SYSROOT}")
  message(FATAL_ERROR
    "muhtari_select_gate: executable, pinned headers, or SDK is missing")
endif()

execute_process(
  COMMAND git -C "${MUHTARI_SELECT_SOURCE_DIR}" rev-parse HEAD
  RESULT_VARIABLE _revision_result
  OUTPUT_VARIABLE _revision
  OUTPUT_STRIP_TRAILING_WHITESPACE
  ERROR_VARIABLE _revision_error)
if(NOT _revision_result EQUAL 0 OR
   NOT _revision STREQUAL _muhtari_select_expected_pin)
  message(FATAL_ERROR
    "muhtari_select_gate: source revision check failed: '${_revision}' "
    "${_revision_error}")
endif()
execute_process(
  COMMAND git -C "${MUHTARI_SELECT_SOURCE_DIR}" remote get-url origin
  RESULT_VARIABLE _origin_result
  OUTPUT_VARIABLE _origin
  OUTPUT_STRIP_TRAILING_WHITESPACE
  ERROR_VARIABLE _origin_error)
if(NOT _origin_result EQUAL 0 OR
   NOT _origin STREQUAL "https://github.com/szTheory/muhtari.git")
  message(FATAL_ERROR
    "muhtari_select_gate: source origin check failed: '${_origin}' "
    "${_origin_error}")
endif()
execute_process(
  COMMAND git -C "${MUHTARI_SELECT_SOURCE_DIR}"
    status --porcelain=v1 --untracked-files=all --ignore-submodules=none
  RESULT_VARIABLE _status_result
  OUTPUT_VARIABLE _source_status
  OUTPUT_STRIP_TRAILING_WHITESPACE
  ERROR_VARIABLE _status_error)
if(NOT _status_result EQUAL 0 OR NOT _source_status STREQUAL "")
  message(FATAL_ERROR
    "muhtari_select_gate: pinned source is dirty or status unavailable: "
    "${_source_status} ${_status_error}")
endif()

file(STRINGS "${MUHTARI_SELECT_SOURCE_DIR}/version.txt" _source_version
  LIMIT_COUNT 1)
file(STRINGS "${MUHTARI_SELECT_SOURCE_DIR}/include/muhtari.h"
  _source_api_line
  REGEX "^[ \t]*#define[ \t]+MUHTARI_API_VERSION[ \t]+[0-9]+[ \t]*$")
if(NOT _source_version STREQUAL "0.10.0" OR
   NOT _source_api_line MATCHES "MUHTARI_API_VERSION[ \t]+7$")
  message(FATAL_ERROR
    "muhtari_select_gate: source metadata changed version='${_source_version}' "
    "api='${_source_api_line}'")
endif()

execute_process(
  COMMAND "${MUHTARI_SELECT_EXE}"
  RESULT_VARIABLE _positive_result
  OUTPUT_VARIABLE _positive_stdout
  ERROR_VARIABLE _positive_stderr
  TIMEOUT 60)
set(_positive_output "${_positive_stdout}\n${_positive_stderr}")
execute_process(
  COMMAND "${MUHTARI_SELECT_EXE}" --wrong-assertion
  RESULT_VARIABLE _wrong_assertion_result
  OUTPUT_VARIABLE _wrong_assertion_stdout
  ERROR_VARIABLE _wrong_assertion_stderr
  TIMEOUT 60)
set(_wrong_assertion_output
  "${_wrong_assertion_stdout}\n${_wrong_assertion_stderr}")
execute_process(
  COMMAND "${MUHTARI_SELECT_EXE}" --missing-release
  RESULT_VARIABLE _missing_release_result
  OUTPUT_VARIABLE _missing_release_stdout
  ERROR_VARIABLE _missing_release_stderr
  TIMEOUT 60)
set(_missing_release_output
  "${_missing_release_stdout}\n${_missing_release_stderr}")
string(REGEX MATCH
  "muhtari_select_oracle: interval=assertion row=[0-9]+ pixel=[0-9]+ expected=0x[0-9a-fA-F][0-9a-fA-F] observed=0x[0-9a-fA-F][0-9a-fA-F]"
  _wrong_assertion_diagnostic "${_wrong_assertion_output}")
string(REGEX MATCH
  "muhtari_select_oracle: interval=release row=[0-9]+ pixel=[0-9]+ expected=0x[0-9a-fA-F][0-9a-fA-F] observed=0x[0-9a-fA-F][0-9a-fA-F]"
  _missing_release_diagnostic "${_missing_release_output}")
message(STATUS "muhtari_select_gate: source revision=${_revision} origin=${_origin} version=${_source_version} api=7 CMake=${MUHTARI_SELECT_CMAKE_VERSION} arch=${MUHTARI_SELECT_ARCH} compiler=${MUHTARI_SELECT_COMPILER} sysroot=${MUHTARI_SELECT_SYSROOT}")
message(STATUS "muhtari_select_gate: positive output\n${_positive_output}")
message(STATUS "muhtari_select_gate: wrong-assertion output\n${_wrong_assertion_output}")
message(STATUS "muhtari_select_gate: missing-release output\n${_missing_release_output}")
message(STATUS "muhtari_select_gate: wrong-assertion exit=${_wrong_assertion_result} diagnostic=${_wrong_assertion_diagnostic}")
message(STATUS "muhtari_select_gate: missing-release exit=${_missing_release_result} diagnostic=${_missing_release_diagnostic}")

if(NOT "${_wrong_assertion_result}" STREQUAL "1")
  message(FATAL_ERROR
    "muhtari_select_gate: wrong-assertion child returned "
    "'${_wrong_assertion_result}', expected ordinary comparator exit 1\n"
    "${_wrong_assertion_output}")
endif()
if(_wrong_assertion_diagnostic STREQUAL "")
  message(FATAL_ERROR
    "muhtari_select_gate: wrong-assertion lacked its ordinary assertion "
    "mismatch diagnostic\n${_wrong_assertion_output}")
endif()

if(NOT "${_missing_release_result}" STREQUAL "1")
  message(FATAL_ERROR
    "muhtari_select_gate: missing-release child returned "
    "'${_missing_release_result}', expected ordinary comparator exit 1\n"
    "${_missing_release_output}")
endif()
if(_missing_release_diagnostic STREQUAL "")
  message(FATAL_ERROR
    "muhtari_select_gate: missing-release lacked its ordinary release "
    "mismatch diagnostic\n${_missing_release_output}")
endif()

if(NOT "${_positive_result}" STREQUAL "0")
  message(FATAL_ERROR
    "muhtari_select_gate: positive child returned '${_positive_result}', "
    "expected 0\n${_positive_output}")
endif()
foreach(_positive_marker
    "muhtari_select_probe: source=${_muhtari_select_expected_pin} api=7 version=0.10.0"
    "muhtari_select_probe: partial samples=54 evidence=discarded"
    "muhtari_select_probe: signal=high,low,high partial=discarded partial_samples=54 steady_samples=800-or-801 markers=0x35,0x62,0x35 result=pass")
  string(FIND "${_positive_output}" "${_positive_marker}" _positive_marker_at)
  if(_positive_marker_at EQUAL -1)
    message(FATAL_ERROR
      "muhtari_select_gate: positive child omitted '${_positive_marker}'\n"
      "${_positive_output}")
  endif()
endforeach()

foreach(_positive_observation
    "muhtari_select_probe: observation interval=baseline pin=high samples=(800|801) marker=0x35"
    "muhtari_select_probe: observation interval=assertion pin=low samples=(800|801) marker=0x62"
    "muhtari_select_probe: observation interval=release pin=high samples=(800|801) marker=0x35")
  string(REGEX MATCH "${_positive_observation}" _positive_observation_match
    "${_positive_output}")
  if(_positive_observation_match STREQUAL "")
    message(FATAL_ERROR
      "muhtari_select_gate: positive child omitted a valid full-frame observation matching '${_positive_observation}'\n"
      "${_positive_output}")
  endif()
endforeach()

message(STATUS
  "muhtari_select_gate: pin=${_muhtari_select_expected_pin} api=7 "
  "partial=discarded signal=high,low,high "
  "wrong-assertion=ordinary-mismatch missing-release=ordinary-mismatch "
  "result=pass")
