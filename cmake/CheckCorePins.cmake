cmake_minimum_required(VERSION 3.25)

# Offline checker for the pinned Cogmaster and Genewhip identities.
#
#   cmake -P cmake/CheckCorePins.cmake                     (MODE=verify)
#
# verify: formats of every pinned value, plus a comparison of each pinned tag,
# commit and archive sha256 against an observed value when OBSERVED_<CORE>_TAG,
# OBSERVED_<CORE>_COMMIT or OBSERVED_<CORE>_ARCHIVE_SHA256 is defined. An
# undefined observed value defaults to the pinned one, so the plain run proves
# format and internal consistency; a caller that fetched real bytes passes the
# real observed values (scripts/verify-core-pins-online.sh does).
#
# Limit: this proves internal consistency and rejection of wrong values. Only
# the online verifier and the Phase 24/26 acquisition steps prove upstream bytes.

set(_checker_file "${CMAKE_CURRENT_LIST_FILE}")
get_filename_component(_checker_dir "${_checker_file}" DIRECTORY)

if(NOT DEFINED MODE)
  set(MODE verify)
endif()
if(NOT DEFINED PINS_FILE)
  set(PINS_FILE "${_checker_dir}/CorePins.cmake")
endif()

function(pins_fail core field reason)
  message(FATAL_ERROR "core pins: ${core} ${field} ${reason}")
endfunction()

function(pins_say line)
  execute_process(COMMAND "${CMAKE_COMMAND}" -E echo "${line}")
endfunction()

function(check_format core side field value regex)
  if(NOT "${value}" MATCHES "${regex}")
    pins_fail("${core}" "${side} ${field}" "malformed")
  endif()
endfunction()

# CMake regular expressions have no {n} quantifier, so exact lengths are checked
# separately from the character class.
function(check_hex core side field value length)
  string(LENGTH "${value}" _length)
  if(NOT "${value}" MATCHES "^[0-9a-f]+$" OR NOT _length EQUAL length)
    pins_fail("${core}" "${side} ${field}" "malformed")
  endif()
endfunction()

# side is "pinned" or "observed"; the message names it so controls can tell the
# two format checks apart from a mismatch.
function(check_identity core side tag commit sha256)
  check_format("${core}" "${side}" tag "${tag}" "^v[0-9]+\\.[0-9]+\\.[0-9]+$")
  check_hex("${core}" "${side}" commit "${commit}" 40)
  check_hex("${core}" "${side}" "archive sha256" "${sha256}" 64)
endfunction()

function(compare_core core upper)
  set(_pinned_tag "${LF_${upper}_TAG}")
  set(_pinned_commit "${LF_${upper}_COMMIT}")
  set(_pinned_sha "${LF_${upper}_ARCHIVE_SHA256}")
  check_identity("${core}" pinned "${_pinned_tag}" "${_pinned_commit}" "${_pinned_sha}")
  check_hex("${core}" pinned "checksums sha256" "${LF_${upper}_CHECKSUMS_SHA256}" 64)
  check_format("${core}" pinned "archive size" "${LF_${upper}_ARCHIVE_SIZE}" "^[1-9][0-9]*$")
  if(NOT "${LF_${upper}_ARCHIVE_NAME}" MATCHES "^[A-Za-z0-9._-]+$")
    pins_fail("${core}" "pinned archive name" "malformed")
  endif()

  set(_observed_tag "${_pinned_tag}")
  set(_observed_commit "${_pinned_commit}")
  set(_observed_sha "${_pinned_sha}")
  if(DEFINED OBSERVED_${upper}_TAG)
    set(_observed_tag "${OBSERVED_${upper}_TAG}")
  endif()
  if(DEFINED OBSERVED_${upper}_COMMIT)
    set(_observed_commit "${OBSERVED_${upper}_COMMIT}")
  endif()
  if(DEFINED OBSERVED_${upper}_ARCHIVE_SHA256)
    set(_observed_sha "${OBSERVED_${upper}_ARCHIVE_SHA256}")
  endif()
  check_identity("${core}" observed "${_observed_tag}" "${_observed_commit}" "${_observed_sha}")

  if(NOT "${_observed_tag}" STREQUAL "${_pinned_tag}")
    pins_fail("${core}" tag "mismatch")
  endif()
  if(NOT "${_observed_commit}" STREQUAL "${_pinned_commit}")
    pins_fail("${core}" commit "mismatch")
  endif()
  if(NOT "${_observed_sha}" STREQUAL "${_pinned_sha}")
    pins_fail("${core}" "archive sha256" "mismatch")
  endif()
endfunction()

function(check_tuple_formats)
  foreach(_field LIBRARY_VERSION API_VERSION ABI_VERSION BEHAVIOUR_REVISION STATE_VERSION)
    if(NOT DEFINED LF_COGMASTER_${_field})
      pins_fail(cogmaster "pinned ${_field}" "malformed")
    endif()
  endforeach()
  check_format(cogmaster pinned "library version" "${LF_COGMASTER_LIBRARY_VERSION}"
    "^[0-9]+\\.[0-9]+\\.[0-9]+$")
  foreach(_field API_VERSION ABI_VERSION BEHAVIOUR_REVISION STATE_VERSION)
    check_format(cogmaster pinned "${_field}" "${LF_COGMASTER_${_field}}" "^[0-9]+$")
  endforeach()
  check_format(genewhip pinned "API version" "${LF_GENEWHIP_API_VERSION}" "^[0-9]+$")
  check_hex(genewhip pinned "qualification sha256" "${LF_GENEWHIP_QUALIFICATION_SHA256}" 64)
endfunction()

function(run_verify)
  if(NOT EXISTS "${PINS_FILE}")
    pins_fail(pins file "missing")
  endif()
  include("${PINS_FILE}")
  compare_core(cogmaster COGMASTER)
  compare_core(genewhip GENEWHIP)
  check_tuple_formats()
  pins_say("core_pins: pins=cogmaster,genewhip formats=checked result=pass")
endfunction()

if(MODE STREQUAL "verify")
  run_verify()
else()
  message(FATAL_ERROR "core pins: unknown MODE ${MODE}")
endif()
