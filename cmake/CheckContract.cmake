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
foreach(_path IN ITEMS
    docs/muhtari-profile.md
    examples/muhtari/main.c
    tests/installed-consumer/muhtari_session.c)
  require_file("${_path}" "Muhtari format/cadence reference target")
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

# INDEX8 and cadence are profile declarations rather than new LC obligations.
# Keep their shared wording tied to the actual profile, example, consumer, and
# the existing profiles' explicit undeclared-cadence assertions.
require_text("docs/contract.md" "LF_VIDEO_INDEX8"
  "raw indexed-byte contract")
require_text("docs/contract.md" "means cadence is undeclared or inapplicable"
  "undeclared cadence contract")
require_text("docs/muhtari-profile.md" "39375000/656711"
  "Muhtari exact cadence declaration")
require_text("examples/muhtari/main.c" "profile.video_format != LF_VIDEO_INDEX8"
  "public example indexed-format assertion")
require_text("examples/muhtari/main.c" "expected_samples[2] = {54U, 801U}"
  "public example startup and steady sample assertion")
require_text("tests/installed-consumer/muhtari_session.c"
  "profile->video_format == LF_VIDEO_INDEX8"
  "installed Muhtari indexed-format assertion")
require_text("tests/installed-consumer/muhtari_session.c"
  "profile->frame_rate_numerator == 39375000U"
  "installed Muhtari exact-cadence assertion")
require_text("tests/installed-consumer/muhtari_session.c"
  "indexed_image_matches" "installed raw-index image assertion")
require_text("tests/conformance.c" "profile.frame_rate_numerator != 0U"
  "existing profiles undeclared-cadence assertion")
require_text("tests/conformance.c" "LF_VIDEO_RGB24"
  "existing real profile format assertion")

# Snapshot contract and refusal rules are tied to the public declarations,
# profile postconditions, and the generated real-core continuation controls.
require_text("docs/contract.md" "LC-SNAPSHOT-01"
  "snapshot ownership and capability contract")
require_text("docs/contract.md" "LC-SNAPSHOT-05"
  "snapshot persistence boundary contract")
require_text("include/libfuturo/libfuturo.h" "lf_get_snapshot_size"
  "public snapshot declarations")
require_text("include/libfuturo/libfuturo.h" "LF_INVALID_ARGUMENT"
  "public unloaded snapshot status")
require_text("include/libfuturo/libfuturo.h" "LF_UNSUPPORTED"
  "public battery-backed snapshot status")
require_text("docs/nesturbator-profile.md"
  "Machine snapshot capture and restore" "Nesturbator snapshot profile rules")
require_text("docs/nesturbator-profile.md" "128 MiB"
  "Nesturbator snapshot extent limit")
require_text("tests/nesturbator_session.c"
  "snapshot envelope rejection preserves literal continuation"
  "snapshot refusal continuation assertion")
require_text("tests/nesturbator_session.c" "corrupt native payload"
  "native snapshot payload refusal case")
require_text("tests/nesturbator_session.c"
  "native content identity mismatch" "native snapshot content identity refusal case")
require_text("tests/nesturbator_session.c"
  "snapshot short capacity after reload preserves canaries and progress"
  "snapshot reload capacity assertion")
require_text("tests/nesturbator_session.c"
  "snapshot wrong continuation oracle" "snapshot negative oracle control")

message(STATUS
  "contract traceability: shared obligations, INDEX8/cadence, and snapshot rules map to the public API, profiles, examples, and executable assertions")

include("${CMAKE_CURRENT_LIST_DIR}/ValidateMuhtariDocs.cmake")
