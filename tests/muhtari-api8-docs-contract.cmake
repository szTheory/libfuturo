cmake_minimum_required(VERSION 3.25)

if(NOT DEFINED PROJECT_ROOT OR PROJECT_ROOT STREQUAL "")
  get_filename_component(PROJECT_ROOT "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
endif()
get_filename_component(_project_root "${PROJECT_ROOT}" REALPATH)
set(_validator "${_project_root}/cmake/ValidateMuhtariDocs.cmake")
if(NOT EXISTS "${_validator}")
  message(FATAL_ERROR
    "muhtari_api8_docs_contract: production documentation validator is missing")
endif()

string(RANDOM LENGTH 12 ALPHABET 0123456789abcdef _scratch_id)
if(DEFINED ENV{TMPDIR} AND NOT "$ENV{TMPDIR}" STREQUAL "")
  set(_temporary_directory "$ENV{TMPDIR}")
else()
  set(_temporary_directory "/tmp")
endif()
set(_scratch "${_temporary_directory}/muhtari-api8-docs-contract-${_scratch_id}")
file(MAKE_DIRECTORY "${_scratch}")

function(copy_document_baseline target_root)
  file(MAKE_DIRECTORY "${target_root}")
  file(COPY "${_project_root}/docs" DESTINATION "${target_root}")
endfunction()

copy_document_baseline("${_scratch}/baseline")
execute_process(
  COMMAND "${CMAKE_COMMAND}" "-DROOT=${_scratch}/baseline" -P "${_validator}"
  RESULT_VARIABLE _baseline_result
  OUTPUT_VARIABLE _baseline_stdout
  ERROR_VARIABLE _baseline_stderr
)
if(NOT _baseline_result EQUAL 0 OR
   NOT "${_baseline_stdout}${_baseline_stderr}" MATCHES
      "muhtari_api8_documentation_contract: exact profile, fixture, pending-page route, host custody, and limits verified")
  file(REMOVE_RECURSE "${_scratch}")
  message(FATAL_ERROR
    "muhtari_api8_docs_contract: valid baseline rejected: ${_baseline_stdout}${_baseline_stderr}")
endif()

function(assert_duplicate_heading_rejected name heading contradictory_claim expected_reason)
  set(_mutation_root "${_scratch}/${name}")
  copy_document_baseline("${_mutation_root}")
  file(APPEND "${_mutation_root}/docs/muhtari-profile.md"
    "\n${heading}\n${contradictory_claim}\n")
  execute_process(
    COMMAND "${CMAKE_COMMAND}" "-DROOT=${_mutation_root}" -P "${_validator}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  if(_result EQUAL 0)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} contradictory duplicate heading was accepted")
  endif()
  string(FIND "${_output}" "duplicate ${expected_reason}" _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} rejected for the wrong reason: ${_output}")
  endif()
endfunction()

assert_duplicate_heading_rejected(api8
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "This duplicate section falsely claims Muhtari v0.11.1."
  "API 8 profile section heading")
assert_duplicate_heading_rejected(browser
  "## Browser execution qualification"
  "This duplicate section falsely claims Muhtari v0.12.0."
  "browser profile section heading")

file(REMOVE_RECURSE "${_scratch}")
message(STATUS
  "muhtari_api8_docs_contract: valid baseline accepted and contradictory duplicate profile headings rejected")
