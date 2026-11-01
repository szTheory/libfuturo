cmake_minimum_required(VERSION 3.25)

get_filename_component(_project_root "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)

function(require_file relative_path description)
  if(NOT EXISTS "${_project_root}/${relative_path}")
    message(FATAL_ERROR
      "contract traceability: ${description} is missing: ${relative_path}")
  endif()
endfunction()

function(require_text relative_path marker description)
  require_file("${relative_path}" "${description}")
  file(READ "${_project_root}/${relative_path}" _content)
  string(FIND "${_content}" "${marker}" _marker_index)
  if(_marker_index EQUAL -1)
    message(FATAL_ERROR
      "contract traceability: ${description} is missing '${marker}' in ${relative_path}")
  endif()
endfunction()

set(_obligations
  LC-LIFE-01
  LC-OWN-01
  LC-LOAD-01
  LC-INPUT-01
  LC-TIME-01
  LC-LIMIT-01
  LC-ERROR-01
  LC-HOST-01
)

foreach(_path IN ITEMS
    docs/contract.md
    include/libfuturo/libfuturo.h
    docs/synthetic-profile.md
    docs/nesturbator-profile.md
    examples/synthetic/main.c)
  require_file("${_path}" "shared contract reference target")
endforeach()

foreach(_obligation IN LISTS _obligations)
  foreach(_path IN ITEMS
      docs/contract.md
      include/libfuturo/libfuturo.h
      docs/synthetic-profile.md
      docs/nesturbator-profile.md
      examples/synthetic/main.c)
    require_text("${_path}" "${_obligation}" "${_obligation} mapping")
  endforeach()
endforeach()

foreach(_keyword IN ITEMS "RFC 2119" "RFC 8174" MUST "MUST NOT" SHOULD
    "SHOULD NOT" MAY)
  require_text("docs/contract.md" "${_keyword}" "normative keyword definition")
endforeach()

# Keep these focused references tied to existing executable checks. The
# contract file links each obligation to the relevant function or CTest.
require_text("tests/synthetic_boundaries.c" "test_allocator_lifecycle"
  "lifecycle assertion")
require_text("tests/synthetic_session.c" "media output survives destruction"
  "host-owned lifetime assertion")
require_text("tests/synthetic_boundaries.c"
  "test_capability_and_synthetic_load_boundaries" "load transition assertion")
require_text("tests/synthetic_session.c" "valid output and guest-time metadata"
  "input and time assertion")
require_text("tests/synthetic_boundaries.c" "test_work_and_lifetime_boundaries"
  "work limit assertion")
require_text("tests/nesturbator_session.c" "exercise_load_failure_cases"
  "real profile error assertion")
require_text("tests/nesturbator_session.c" "exercise_frame_failures"
  "real profile frame assertion")
require_text("cmake/ExpectNesturbatorSaveRestart.cmake"
  "old-commit-old-ack-fresh-restorer" "durable host save assertion")
require_text("tests/conformance.c" "LC-LOAD-01"
  "load-preservation conformance assertion")
require_text("tests/conformance.c" "LC-TIME-01"
  "guest-time conformance assertion")
require_text("cmake/ExpectConformanceFailure.cmake"
  "unsupported-load-preservation expected=LF_OK observed=LF_INVALID_ARGUMENT"
  "load-preservation negative control")
require_text("cmake/ExpectConformanceFailure.cmake"
  "guest-unit-accounting expected=requested:1,actual:1,cumulative:1"
  "guest-time negative control")
require_text("src/synthetic.c" "LF_CONFORMANCE_VARIANT_CLEAR_ON_UNSUPPORTED_LOAD"
  "private unsupported-load variant")
require_text("src/synthetic.c" "LF_CONFORMANCE_VARIANT_DOUBLE_GUEST_UNITS"
  "private guest-time variant")
require_text("CMakeLists.txt" "add_custom_target(conformance"
  "grouped conformance target")

message(STATUS
  "contract traceability: eight shared obligations map to the public API, both profiles, example, and executable assertions")
