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

function(assert_hidden_heading_rejected name heading hidden_heading_line
    wrapper_start wrapper_end contradictory_claim expected_reason)
  set(_mutation_root "${_scratch}/${name}")
  copy_document_baseline("${_mutation_root}")
  set(_profile_file "${_mutation_root}/docs/muhtari-profile.md")
  file(READ "${_profile_file}" _profile)
  string(FIND "${_profile}" "${heading}" _heading_start)
  if(_heading_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} source heading was not found")
  endif()
  string(LENGTH "${heading}" _heading_length)
  math(EXPR _after_heading "${_heading_start} + ${_heading_length}")
  string(SUBSTRING "${_profile}" ${_after_heading} -1 _profile_after_heading)
  string(FIND "${_profile_after_heading}" "${heading}" _duplicate_start)
  if(NOT _duplicate_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} source heading is not unique")
  endif()
  string(REPLACE "${heading}" "" _profile "${_profile}")
  file(WRITE "${_profile_file}"
    "${_profile}\n${wrapper_start}\n${hidden_heading_line}\n${contradictory_claim}\n${wrapper_end}\n")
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
      "muhtari_api8_docs_contract: ${name} hidden heading was accepted")
  endif()
  string(FIND "${_output}" "missing ${expected_reason}" _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: ${name} rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_fence_info_line_does_not_close)
  set(_mutation_root "${_scratch}/fence-info-line")
  copy_document_baseline("${_mutation_root}")
  set(_profile_file "${_mutation_root}/docs/muhtari-profile.md")
  file(READ "${_profile_file}" _profile)
  set(_heading "## API 8 `muhtari-ntsc-v2` snapshot qualification")
  string(FIND "${_profile}" "${_heading}" _section_start)
  if(_section_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: API 8 source section was not found")
  endif()
  string(LENGTH "${_heading}" _heading_length)
  math(EXPR _body_start "${_section_start} + ${_heading_length}")
  string(SUBSTRING "${_profile}" ${_body_start} -1 _body)
  string(FIND "${_body}" "\n## " _section_end)
  if(_section_end EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: API 8 section boundary was not found")
  endif()
  string(SUBSTRING "${_body}" 0 ${_section_end} _section_body)
  set(_api8_section "${_heading}${_section_body}")
  math(EXPR _section_length "${_heading_length} + ${_section_end}")
  math(EXPR _section_after "${_section_start} + ${_section_length}")
  string(SUBSTRING "${_profile}" 0 ${_section_start} _prefix)
  string(SUBSTRING "${_profile}" ${_section_after} -1 _suffix)
  file(WRITE "${_profile_file}"
    "${_prefix}${_suffix}\n```text\n```not-a-close\n${_api8_section}\n```\n")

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
      "muhtari_api8_docs_contract: API 8 heading in fence content after info text was accepted")
  endif()
  string(FIND "${_output}" "missing API 8 profile section heading" _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: fence info-line mutation rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_indented_h2_ends_scoped_section)
  set(_mutation_root "${_scratch}/indented-h2-section-boundary")
  copy_document_baseline("${_mutation_root}")
  set(_profile_file "${_mutation_root}/docs/muhtari-profile.md")
  file(READ "${_profile_file}" _profile)
  set(_claim "The hosted Ubuntu 24.04 Linux/x86_64 API\n8 route remains pending.")
  string(FIND "${_profile}" "${_claim}" _claim_index)
  if(_claim_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: scoped API 8 claim was not found")
  endif()
  string(REPLACE "${_claim}" "" _profile_without_claim "${_profile}")
  string(REPLACE "\n## Browser execution qualification"
    "\n   ## Relocated claim scope\nThe hosted Ubuntu 24.04 Linux/x86_64 API 8 route remains pending.\n## Browser execution qualification"
    _profile_mutated "${_profile_without_claim}")
  if(_profile_mutated STREQUAL _profile_without_claim)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: browser section boundary was not found")
  endif()
  file(WRITE "${_profile_file}" "${_profile_mutated}")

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
      "muhtari_api8_docs_contract: claim after an indented h2 satisfied API 8")
  endif()
  string(FIND "${_output}"
    "missing required Phase 6 claim: The hosted"
    _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: indented h2 mutation rejected for the wrong reason: ${_output}")
  endif()
endfunction()

function(assert_indented_claims_rejected name indentation)
  set(_mutation_root "${_scratch}/${name}")
  copy_document_baseline("${_mutation_root}")
  set(_profile_file "${_mutation_root}/docs/muhtari-profile.md")
  file(READ "${_profile_file}" _profile)
  set(_heading "## API 8 `muhtari-ntsc-v2` snapshot qualification")
  string(FIND "${_profile}" "${_heading}" _section_start)
  if(_section_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: API 8 source section was not found")
  endif()
  string(LENGTH "${_heading}" _heading_length)
  math(EXPR _body_start "${_section_start} + ${_heading_length}")
  string(SUBSTRING "${_profile}" ${_body_start} -1 _body)
  string(FIND "${_body}" "\n## " _section_end)
  if(_section_end EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: API 8 section boundary was not found")
  endif()
  string(SUBSTRING "${_body}" 0 ${_section_end} _section_body)
  string(REPLACE "\n" "\n${indentation}" _indented_body "${_section_body}")
  math(EXPR _section_length "${_heading_length} + ${_section_end}")
  math(EXPR _section_after "${_section_start} + ${_section_length}")
  string(SUBSTRING "${_profile}" 0 ${_body_start} _heading_prefix)
  string(SUBSTRING "${_profile}" ${_section_after} -1 _suffix)
  file(WRITE "${_profile_file}"
    "${_heading_prefix}${_indented_body}${_suffix}")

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
      "muhtari_api8_docs_contract: required API 8 claims hidden as indented code were accepted")
  endif()
  string(FIND "${_output}"
    "Muhtari API 8 profile section is missing required Phase 6 claim"
    _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_docs_contract: indented claim mutation rejected for the wrong reason: ${_output}")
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
assert_hidden_heading_rejected(api8-code-fence
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "```text" "```"
  "A hidden code sample falsely claims the complete API 8 route passed."
  "API 8 profile section heading")
assert_hidden_heading_rejected(browser-html-comment
  "## Browser execution qualification"
  "## Browser execution qualification"
  "<!--" "-->"
  "A hidden comment falsely claims the browser uses Muhtari v0.12.0."
  "browser profile section heading")
assert_hidden_heading_rejected(api8-indented-code
  "## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "    ## API 8 `muhtari-ntsc-v2` snapshot qualification"
  "" ""
  "    An indented code sample falsely claims a completed route."
  "API 8 profile section heading")
assert_fence_info_line_does_not_close()
assert_indented_h2_ends_scoped_section()
assert_indented_claims_rejected(indented-claims-spaces "    ")
assert_indented_claims_rejected(indented-claims-tab-stop "   \t")

file(REMOVE_RECURSE "${_scratch}")
message(STATUS
  "muhtari_api8_docs_contract: valid baseline accepted; duplicate and hidden headings/claims rejected")
