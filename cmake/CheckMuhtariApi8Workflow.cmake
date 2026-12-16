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

# This accepts a deliberately small YAML subset in its reviewed order. Every
# structural line must appear at its expected indentation; unknown keys,
# duplicate fields, and values hidden in comments or scalar text fail closed.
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
  "          submodules: false"
  "      - name: Run canonical API 8 qualification"
  "        run: ./scripts/check-muhtari-api8.sh"
)
set(_expected_reasons
  "structure"
  "trigger" "trigger" "trigger" "trigger" "trigger" "trigger" "trigger"
  "permissions" "permissions"
  "jobs" "jobs"
  "jobs" "runner" "timeout" "steps"
  "steps" "checkout" "checkout" "checkout" "checkout"
  "steps" "command"
)
list(LENGTH _expected_lines _expected_count)
list(LENGTH _expected_reasons _reason_count)
if(NOT _expected_count EQUAL _reason_count)
  workflow_fail(structure "internal expected-field map is inconsistent")
endif()
math(EXPR _last_expected "${_expected_count} - 1")

file(READ "${WORKFLOW_FILE}" _workflow)
string(REPLACE "\r\n" "\n" _workflow "${_workflow}")
if(_workflow MATCHES "\t")
  workflow_fail(structure "tabs are not allowed in the accepted workflow subset")
endif()

set(_line_number 0)
set(_field_index 0)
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

  # Strip comments before matching keys. Text that appears only in a comment
  # or value can never satisfy a required event, permission, job, or step.
  if(_line MATCHES "^[ ]*#")
    set(_line "")
  else()
    string(REGEX REPLACE "[ ]+#.*$" "" _line "${_line}")
    string(REGEX REPLACE "[ ]+$" "" _line "${_line}")
  endif()

  if(NOT _line STREQUAL "")
    if(_field_index GREATER_EQUAL _expected_count)
      if(_line MATCHES "^[ ]*(pull_request|pull_request_target|push|workflow_dispatch|merge_group|branches|branches-ignore|paths|types):")
        workflow_fail(trigger
          "unexpected, filtered, or duplicate event structure at line ${_line_number}: ${_line}")
      elseif(_line MATCHES "^[ ]*(permissions|contents):")
        workflow_fail(permissions
          "unexpected or elevated permission structure at line ${_line_number}: ${_line}")
      elseif(_line MATCHES "^[ ]*(if|continue-on-error|strategy|matrix|concurrency|shell|env|defaults|needs):")
        workflow_fail(unconditional
          "unexpected conditional, masking, or job-control key at line ${_line_number}: ${_line}")
      elseif(_line MATCHES "^[ ]*-[ ]+name:")
        workflow_fail(steps
          "unexpected or extra step at line ${_line_number}: ${_line}")
      elseif(_line MATCHES "^  [A-Za-z0-9_-]+:")
        workflow_fail(jobs
          "unexpected or extra job at line ${_line_number}: ${_line}")
      else()
        workflow_fail(structure
          "extra YAML structure at line ${_line_number}: ${_line}")
      endif()
    endif()

    list(GET _expected_lines ${_field_index} _expected_line)
    list(GET _expected_reasons ${_field_index} _expected_reason)
    list(FIND _expected_lines "${_line}" _line_expected_index)
    if(_line STREQUAL _expected_line)
      math(EXPR _field_index "${_field_index} + 1")
    elseif(_line_expected_index GREATER _field_index)
      workflow_fail("${_expected_reason}"
        "missing '${_expected_line}' before later structural field '${_line}' at line ${_line_number}")
    elseif(_line MATCHES "^[ ]*(pull_request|pull_request_target|push|workflow_dispatch|merge_group|branches|branches-ignore|paths|types):")
      workflow_fail(trigger
        "unexpected, filtered, duplicated, or misplaced trigger at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*(permissions|contents):")
      workflow_fail(permissions
        "unexpected or elevated permission structure at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*(if|continue-on-error|strategy|matrix|concurrency|shell|env|defaults|needs):")
      workflow_fail(unconditional
        "unexpected conditional, masking, or job-control key at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*runs-on:")
      workflow_fail(runner
        "unexpected runner at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*timeout-minutes:")
      workflow_fail(timeout
        "unexpected timeout at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*(uses|with|persist-credentials|submodules):")
      workflow_fail(checkout
        "unexpected checkout or credential setting at line ${_line_number}: ${_line}")
    elseif(_line MATCHES "^[ ]*run:")
      workflow_fail(command
        "unexpected command or wrapper at line ${_line_number}: ${_line}")
    elseif(_expected_reason STREQUAL "steps" AND
        _line MATCHES "^[ ]*-[ ]+name:")
      workflow_fail(steps
        "unexpected or extra step at line ${_line_number}: ${_line}")
    elseif(_expected_reason STREQUAL "jobs" AND
        _line MATCHES "^[ ]*[A-Za-z0-9_-]+:")
      workflow_fail(jobs
        "unexpected or duplicate job at line ${_line_number}: ${_line}")
    else()
      workflow_fail("${_expected_reason}"
        "expected '${_expected_line}' at line ${_line_number}, found '${_line}'")
    endif()
  endif()

  if(NOT _has_more)
    break()
  endif()
endwhile()

if(NOT _field_index EQUAL _expected_count)
  list(GET _expected_lines ${_field_index} _missing_line)
  list(GET _expected_reasons ${_field_index} _missing_reason)
  workflow_fail("${_missing_reason}"
    "expected structural field '${_missing_line}' at end of workflow")
endif()

message(STATUS
  "muhtari_api8_workflow_checker: accepted; four triggers, one read-only job, pinned checkout, and one canonical qualification step verified")
