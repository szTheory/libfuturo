cmake_minimum_required(VERSION 3.25)

if(NOT DEFINED PROJECT_ROOT OR PROJECT_ROOT STREQUAL "")
  get_filename_component(PROJECT_ROOT "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
endif()
get_filename_component(_project_root "${PROJECT_ROOT}" REALPATH)
set(_workflow_file
  "${_project_root}/.github/workflows/muhtari-api8-linux.yml")
set(_checker_file "${_project_root}/cmake/CheckMuhtariApi8Workflow.cmake")
if(NOT EXISTS "${_workflow_file}" OR NOT EXISTS "${_checker_file}")
  message(FATAL_ERROR
    "muhtari_api8_workflow_contract: workflow and production checker must exist")
endif()

file(READ "${_workflow_file}" _baseline)
string(RANDOM LENGTH 12 ALPHABET 0123456789abcdef _scratch_id)
if(DEFINED ENV{TMPDIR} AND NOT "$ENV{TMPDIR}" STREQUAL "")
  set(_temporary_directory "$ENV{TMPDIR}")
else()
  set(_temporary_directory "/tmp")
endif()
set(_scratch "${_temporary_directory}/muhtari-api8-workflow-contract-${_scratch_id}")
file(MAKE_DIRECTORY "${_scratch}")

function(assert_rejected name old new expected_reason)
  set(_content "${_baseline}")
  string(FIND "${_content}" "${old}" _old_start)
  if(_old_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_workflow_contract: ${name} source token was not found")
  endif()
  string(LENGTH "${old}" _old_length)
  math(EXPR _after_start "${_old_start} + ${_old_length}")
  string(SUBSTRING "${_content}" ${_after_start} -1 _after_old)
  string(FIND "${_after_old}" "${old}" _duplicate_start)
  if(NOT _duplicate_start EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_workflow_contract: ${name} source token is not unique")
  endif()
  string(REPLACE "${old}" "${new}" _content "${_content}")
  set(_mutation_file "${_scratch}/${name}.yml")
  file(WRITE "${_mutation_file}" "${_content}")
  execute_process(
    COMMAND "${CMAKE_COMMAND}"
      "-DPROJECT_ROOT=${_project_root}"
      "-DWORKFLOW_FILE=${_mutation_file}"
      -P "${_checker_file}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
  )
  set(_output "${_stdout}${_stderr}")
  if(_result EQUAL 0)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_workflow_contract: ${name} mutation was accepted")
  endif()
  string(FIND "${_output}" "reason=${expected_reason}" _reason_index)
  if(_reason_index EQUAL -1)
    file(REMOVE_RECURSE "${_scratch}")
    message(FATAL_ERROR
      "muhtari_api8_workflow_contract: ${name} rejected for the wrong reason; expected ${expected_reason}: ${_output}")
  endif()
endfunction()

execute_process(
  COMMAND "${CMAKE_COMMAND}"
    "-DPROJECT_ROOT=${_project_root}"
    "-DWORKFLOW_FILE=${_workflow_file}"
    -P "${_checker_file}"
  RESULT_VARIABLE _baseline_result
  OUTPUT_VARIABLE _baseline_stdout
  ERROR_VARIABLE _baseline_stderr
)
if(NOT _baseline_result EQUAL 0 OR
   NOT "${_baseline_stdout}${_baseline_stderr}" MATCHES
      "muhtari_api8_workflow_checker: accepted")
  file(REMOVE_RECURSE "${_scratch}")
  message(FATAL_ERROR
    "muhtari_api8_workflow_contract: valid positive baseline rejected: ${_baseline_stdout}${_baseline_stderr}")
endif()

assert_rejected(missing-pull-request "  pull_request:" "" trigger)
assert_rejected(missing-push "  push:\n    branches: [main]\n" "" trigger)
assert_rejected(missing-workflow-dispatch "  workflow_dispatch:" "" trigger)
assert_rejected(missing-merge-group
  "  merge_group:\n    types: [checks_requested]\n" "" trigger)
assert_rejected(wrong-main-branch "branches: [main]" "branches: [release]" trigger)
assert_rejected(wrong-merge-event "types: [checks_requested]" "types: [opened]" trigger)
assert_rejected(path-filter
  "    branches: [main]\n" "    branches: [main]\n    paths: ['**']\n" trigger)
assert_rejected(pull-request-target "  pull_request:" "  pull_request_target:" trigger)
assert_rejected(comment-only-trigger
  "  workflow_dispatch:" "  # workflow_dispatch:" trigger)
assert_rejected(trigger-string
  "  pull_request:\n" "  event: \"pull_request\"\n" trigger)

assert_rejected(wrong-runner "runs-on: ubuntu-24.04" "runs-on: ubuntu-latest" runner)
assert_rejected(wrong-timeout "timeout-minutes: 20" "timeout-minutes: 30" timeout)
assert_rejected(missing-permission "  contents: read\n" "" permissions)
assert_rejected(write-permission "contents: read" "contents: write" permissions)
assert_rejected(changed-checkout-pin
  "actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1"
  "actions/checkout@v7" checkout)
assert_rejected(missing-persist-credentials
  "          persist-credentials: false\n" "" checkout)
assert_rejected(persist-credentials-true
  "persist-credentials: false" "persist-credentials: true" checkout)

assert_rejected(changed-command
  "run: ./scripts/check-muhtari-api8.sh"
  "run: ./scripts/check.sh" command)
assert_rejected(focused-command
  "run: ./scripts/check-muhtari-api8.sh"
  "run: ./scripts/check-muhtari-api8.sh --focus evidence" command)
assert_rejected(success-masking
  "run: ./scripts/check-muhtari-api8.sh"
  "run: ./scripts/check-muhtari-api8.sh || true" command)
assert_rejected(retry-wrapper
  "run: ./scripts/check-muhtari-api8.sh"
  "run: for attempt in 1 2; do ./scripts/check-muhtari-api8.sh && break; done" command)
assert_rejected(job-condition
  "    name: Linux API 8 qualification\n"
  "    if: \${{ github.event_name == 'push' }}\n    name: Linux API 8 qualification\n"
  unconditional)
assert_rejected(step-condition
  "      - name: Run canonical API 8 qualification\n"
  "      - name: Run canonical API 8 qualification\n        if: \${{ always() }}\n"
  unconditional)
assert_rejected(continue-on-error
  "        run: ./scripts/check-muhtari-api8.sh\n"
  "        run: ./scripts/check-muhtari-api8.sh\n        continue-on-error: true\n"
  unconditional)
assert_rejected(extra-job
  "jobs:\n" "jobs:\n  duplicate:\n    runs-on: ubuntu-24.04\n" jobs)
assert_rejected(duplicate-job
  "jobs:\n" "jobs:\n  api8-linux:\n" jobs)
assert_rejected(extra-step
  "        run: ./scripts/check-muhtari-api8.sh\n"
  "        run: ./scripts/check-muhtari-api8.sh\n      - name: Extra acceptance step\n        run: true\n"
  steps)

file(REMOVE_RECURSE "${_scratch}")
message(STATUS
  "muhtari_api8_workflow_contract: positive baseline and 27 structural mutations rejected")
