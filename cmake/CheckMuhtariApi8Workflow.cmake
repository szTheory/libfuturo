cmake_minimum_required(VERSION 3.25)

if(NOT DEFINED PROJECT_ROOT OR PROJECT_ROOT STREQUAL "")
  get_filename_component(PROJECT_ROOT "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
endif()
get_filename_component(_project_root "${PROJECT_ROOT}" REALPATH)
if(NOT DEFINED WORKFLOW_FILE OR WORKFLOW_FILE STREQUAL "")
  set(WORKFLOW_FILE
    "${_project_root}/.github/workflows/muhtari-api8-linux.yml")
elseif(NOT IS_ABSOLUTE "${WORKFLOW_FILE}")
  set(WORKFLOW_FILE "${_project_root}/${WORKFLOW_FILE}")
endif()
if(NOT EXISTS "${WORKFLOW_FILE}" OR IS_DIRECTORY "${WORKFLOW_FILE}")
  message(FATAL_ERROR
    "muhtari_api8_workflow_checker: reason=input workflow file is missing: ${WORKFLOW_FILE}")
endif()

function(workflow_fail reason detail)
  message(FATAL_ERROR
    "muhtari_api8_workflow_checker: reason=${reason}: ${detail}")
endfunction()

# This intentionally accepts a small YAML subset. Every structural line is
# recognized at its required indentation and counted; extra keys and values
# fail closed instead of being ignored as comments or scalar text.
set(_expected_lines
  "name: Muhtari API 8 Linux qualification"
  "on:"
  "  pull_request:"
  "  push:"
  "    branches: [main]"
  "  workflow_dispatch:"
  "  merge_group:"
  "    types: [checks_requested]"
  "permissions:"
  "  contents: read"
  "jobs:"
  "  api8-linux:"
  "    name: Linux API 8 qualification"
  "    runs-on: ubuntu-24.04"
  "    timeout-minutes: 20"
  "    steps:"
  "      - name: Check out source"
  "        uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1"
  "        with:"
  "          persist-credentials: false"
  "      - name: Run canonical API 8 qualification"
  "        run: ./scripts/check-muhtari-api8.sh"
)
set(_expected_reasons
  "structure"
  "trigger" "trigger" "trigger" "trigger" "trigger" "trigger" "trigger"
  "permissions" "permissions"
  "jobs" "jobs"
  "jobs" "runner" "timeout" "steps"
  "steps" "checkout" "checkout" "checkout"
  "steps" "command"
)
list(LENGTH _expected_lines _expected_count)
list(LENGTH _expected_reasons _reason_count)
if(NOT _expected_count EQUAL _reason_count)
  message(FATAL_ERROR
    "muhtari_api8_workflow_checker: reason=internal expected-field map is inconsistent")
endif()
math(EXPR _last_expected "${_expected_count} - 1")
foreach(_index RANGE 0 ${_last_expected})
  set(_seen_${_index} 0)
endforeach()

file(READ "${WORKFLOW_FILE}" _workflow)
string(REPLACE "\r\n" "\n" _workflow "${_workflow}")
if(_workflow MATCHES "\t")
  workflow_fail(structure "tabs are not allowed in the accepted workflow subset")
endif()

set(_line_number 0)
set(_remaining "${_workflow}")
while(TRUE)
  string(FIND "${_remaining}" "\n" _newline)
  if(_newline EQUAL -1)
    set(_line "${_remaining}")
    set(_remaining "")
    set(_has_more FALSE)
  else()
    string(SUBSTRING "${_remaining}" 0 ${_newline} _line)
    math(EXPR _after_newline "${_newline} + 1")
    string(SUBSTRING "${_remaining}" ${_after_newline} -1 _remaining)
    set(_has_more TRUE)
  endif()
  math(EXPR _line_number "${_line_number} + 1")

  # YAML comments are discarded before key recognition, so comment text cannot
  # satisfy a required field. Inline comments are safe because accepted values
  # themselves contain no '#' characters.
  if(_line MATCHES "^[ ]*#")
    set(_line "")
  else()
    string(REGEX REPLACE "[ ]+#.*$" "" _line "${_line}")
    string(REGEX REPLACE "[ ]+$" "" _line "${_line}")
  endif()

  if(NOT _line STREQUAL "")
    list(FIND _expected_lines "${_line}" _field_index)
    if(_field_index GREATER_EQUAL 0)
      math(EXPR _new_seen "${_seen_${_field_index}} + 1")
      set(_seen_${_field_index} "${_new_seen}")
      if(_new_seen GREATER 1)
        list(GET _expected_reasons ${_field_index} _reason)
        workflow_fail("${_reason}"
          "duplicate accepted YAML field at line ${_line_number}: ${_line}")
      endif()
    elseif(_line MATCHES "^[ ]*(pull_request|pull_request_target|push|workflow_dispatch|merge_group|branches|branches-ignore|paths|types):")
      workflow_fail(trigger
        "unexpected, filtered, or incorrectly valued event structure at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*(permissions|contents):")
      workflow_fail(permissions
        "unexpected or elevated permission structure at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*runs-on:")
      workflow_fail(runner
        "unexpected runner at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*timeout-minutes:")
      workflow_fail(timeout
        "unexpected timeout at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*(uses|with|persist-credentials):")
      workflow_fail(checkout
        "unexpected checkout or credential setting at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*run:")
      workflow_fail(command
        "unexpected command or wrapper at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*(if|continue-on-error|strategy|matrix|concurrency|shell|env|defaults|needs):")
      workflow_fail(unconditional
        "unexpected conditional, masking, or job-control key at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*-[ ]+name:")
      workflow_fail(steps
        "unexpected or extra step at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^jobs:" OR _line MATCHES "^  [A-Za-z0-9_-]+:")
      workflow_fail(jobs
        "unexpected or extra job at line ${_line_number}: ${_line}")
    else()
      workflow_fail(structure
        "unsupported YAML key or scalar at line ${_line_number}: ${_line}")
    endif()
  endif()

  if(NOT _has_more)
    break()
  endif()
endwhile()

foreach(_index RANGE 0 ${_last_expected})
  if(NOT _seen_${_index} EQUAL 1)
    list(GET _expected_lines ${_index} _field)
    list(GET _expected_reasons ${_index} _reason)
    workflow_fail("${_reason}"
      "expected exactly one structural field '${_field}', found ${_seen_${_index}}")
  endif()
endforeach()

message(STATUS
  "muhtari_api8_workflow_checker: accepted; four triggers, one read-only job, pinned checkout, and one canonical qualification step verified")
