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

function(receipt_read json out_value expected_type)
  set(_path ${ARGN})
  string(JSON _type ERROR_VARIABLE _type_error TYPE "${json}" ${_path})
  string(JSON _value ERROR_VARIABLE _value_error GET "${json}" ${_path})
  if(_type_error OR _value_error OR NOT "${_type}" STREQUAL "${expected_type}")
    string(JOIN "." _path_text ${_path})
    pins_fail(receipt "${_path_text}" "missing or mistyped")
  endif()
  set("${out_value}" "${_value}" PARENT_SCOPE)
endfunction()

function(receipt_expect json expected_type expected_value)
  set(_path ${ARGN})
  receipt_read("${json}" _actual "${expected_type}" ${_path})
  if(NOT "${_actual}" STREQUAL "${expected_value}")
    string(JOIN "." _path_text ${_path})
    pins_fail(receipt "${_path_text}" "differs from the pinned value")
  endif()
endfunction()

function(check_receipt)
  if(NOT DEFINED RECEIPT_FILE)
    set(RECEIPT_FILE "${_checker_dir}/../docs/receipts/cogmaster-v0.22.0.json")
  endif()
  if(NOT EXISTS "${RECEIPT_FILE}")
    pins_fail(receipt file "missing")
  endif()
  file(READ "${RECEIPT_FILE}" _json)
  string(JSON _probe_error ERROR_VARIABLE _json_error LENGTH "${_json}")
  if(NOT _json_error STREQUAL "NOTFOUND")
    pins_fail(receipt file "is not valid JSON")
  endif()
  receipt_expect("${_json}" NUMBER 1 schema_version)
  receipt_expect("${_json}" STRING "libfuturo-authored-identity-receipt" receipt_kind)
  receipt_expect("${_json}" STRING "LibFuturo" authored_by)
  receipt_expect("${_json}" STRING "cogmaster" core)
  receipt_expect("${_json}" STRING "${LF_COGMASTER_TAG}" release tag)
  receipt_expect("${_json}" STRING "${LF_COGMASTER_COMMIT}" release commit)
  receipt_expect("${_json}" BOOLEAN OFF release prerelease)
  receipt_expect("${_json}" STRING "${LF_COGMASTER_ARCHIVE_NAME}" archive name)
  receipt_expect("${_json}" NUMBER "${LF_COGMASTER_ARCHIVE_SIZE}" archive size_bytes)
  receipt_expect("${_json}" STRING "${LF_COGMASTER_ARCHIVE_SHA256}" archive sha256)
  receipt_expect("${_json}" STRING "${LF_COGMASTER_CHECKSUMS_SHA256}" checksums_asset_sha256)
  receipt_expect("${_json}" STRING "${LF_COGMASTER_LIBRARY_VERSION}" version_tuple library)
  receipt_expect("${_json}" NUMBER "${LF_COGMASTER_API_VERSION}" version_tuple api)
  receipt_expect("${_json}" NUMBER "${LF_COGMASTER_ABI_VERSION}" version_tuple abi)
  receipt_expect("${_json}" NUMBER "${LF_COGMASTER_BEHAVIOUR_REVISION}" version_tuple behaviour)
  receipt_expect("${_json}" NUMBER "${LF_COGMASTER_STATE_VERSION}" version_tuple state)
  foreach(_field method platform observed_on probe_source_sha256)
    receipt_read("${_json}" _ignored STRING observation ${_field})
  endforeach()
  foreach(_field binds does_not_prove)
    receipt_read("${_json}" _ignored STRING claims ${_field})
  endforeach()
endfunction()

function(run_verify)
  if(NOT EXISTS "${PINS_FILE}")
    pins_fail(pins file "missing")
  endif()
  include("${PINS_FILE}")
  compare_core(cogmaster COGMASTER)
  compare_core(genewhip GENEWHIP)
  check_tuple_formats()
  check_receipt()
  pins_say("core_pins: pins=cogmaster,genewhip formats=checked receipt=cogmaster-bound result=pass")
endfunction()

# One isolated verify sub-invocation that must fail with a specific message.
function(expect_rejected name expected_message)
  execute_process(
    COMMAND "${CMAKE_COMMAND}" -DMODE=verify ${ARGN} -P "${_checker_file}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _out
    ERROR_VARIABLE _err)
  if(_result EQUAL 0)
    message(FATAL_ERROR "core pins controls: ${name} was accepted")
  endif()
  string(FIND "${_err}" "${expected_message}" _at)
  if(_at EQUAL -1)
    message(FATAL_ERROR
      "core pins controls: ${name} failed for the wrong reason (expected '${expected_message}'): ${_err}")
  endif()
endfunction()

function(mutate_file source destination from to)
  file(READ "${source}" _text)
  string(FIND "${_text}" "${from}" _at)
  if(_at EQUAL -1)
    message(FATAL_ERROR "core pins controls: mutation anchor '${from}' not found in ${source}")
  endif()
  string(REPLACE "${from}" "${to}" _text "${_text}")
  file(WRITE "${destination}" "${_text}")
endfunction()

function(run_controls)
  if(NOT DEFINED BUILD_DIR)
    message(FATAL_ERROR "core pins controls: BUILD_DIR is required")
  endif()
  include("${PINS_FILE}")
  if(NOT DEFINED RECEIPT_FILE)
    set(RECEIPT_FILE "${_checker_dir}/../docs/receipts/cogmaster-v0.22.0.json")
  endif()
  set(_scratch "${BUILD_DIR}/core-pins-controls")
  file(REMOVE_RECURSE "${_scratch}")
  file(MAKE_DIRECTORY "${_scratch}")

  # Positive control: the unmodified data must pass.
  execute_process(
    COMMAND "${CMAKE_COMMAND}" -DMODE=verify -P "${_checker_file}"
    RESULT_VARIABLE _positive_result OUTPUT_VARIABLE _positive_out ERROR_VARIABLE _positive_err)
  string(FIND "${_positive_out}" "result=pass" _positive_at)
  if(NOT _positive_result EQUAL 0 OR _positive_at EQUAL -1)
    message(FATAL_ERROR "core pins controls: unmodified verify did not pass: ${_positive_err}")
  endif()

  set(_other_commit "1111111111111111111111111111111111111111")
  set(_other_digest "2222222222222222222222222222222222222222222222222222222222222222")
  # 1-6: well-formed observed values that differ from the pins, each core.
  expect_rejected("cogmaster wrong tag" "cogmaster tag mismatch" -DOBSERVED_COGMASTER_TAG=v0.22.1)
  expect_rejected("cogmaster wrong commit" "cogmaster commit mismatch" -DOBSERVED_COGMASTER_COMMIT=${_other_commit})
  expect_rejected("cogmaster wrong digest" "cogmaster archive sha256 mismatch" -DOBSERVED_COGMASTER_ARCHIVE_SHA256=${_other_digest})
  expect_rejected("genewhip wrong tag" "genewhip tag mismatch" -DOBSERVED_GENEWHIP_TAG=v0.4.1)
  expect_rejected("genewhip wrong commit" "genewhip commit mismatch" -DOBSERVED_GENEWHIP_COMMIT=${_other_commit})
  expect_rejected("genewhip wrong digest" "genewhip archive sha256 mismatch" -DOBSERVED_GENEWHIP_ARCHIVE_SHA256=${_other_digest})
  # 7-8: malformed observed values must not be reported as mismatches.
  string(SUBSTRING "${LF_COGMASTER_COMMIT}" 0 39 _short_commit)
  expect_rejected("observed 39-hex commit" "cogmaster observed commit malformed" -DOBSERVED_COGMASTER_COMMIT=${_short_commit})
  string(TOUPPER "${LF_GENEWHIP_ARCHIVE_SHA256}" _upper_digest)
  expect_rejected("observed uppercase digest" "genewhip observed archive sha256 malformed" -DOBSERVED_GENEWHIP_ARCHIVE_SHA256=${_upper_digest})
  # 9-10: malformed pinned values through a scratch copy of the pins file.
  mutate_file("${PINS_FILE}" "${_scratch}/pins-short-commit.cmake" "${LF_COGMASTER_COMMIT}" "${_short_commit}")
  expect_rejected("pinned 39-hex commit" "cogmaster pinned commit malformed" -DPINS_FILE=${_scratch}/pins-short-commit.cmake)
  string(TOUPPER "${LF_GENEWHIP_ARCHIVE_SHA256}" _upper_pin)
  mutate_file("${PINS_FILE}" "${_scratch}/pins-upper-digest.cmake" "${LF_GENEWHIP_ARCHIVE_SHA256}" "${_upper_pin}")
  expect_rejected("pinned uppercase digest" "genewhip pinned archive sha256 malformed" -DPINS_FILE=${_scratch}/pins-upper-digest.cmake)
  # 11-13: receipt mutations through scratch copies.
  mutate_file("${RECEIPT_FILE}" "${_scratch}/receipt-tuple.json" "\"api\": ${LF_COGMASTER_API_VERSION}" "\"api\": 17")
  expect_rejected("receipt tuple" "receipt version_tuple.api differs" -DRECEIPT_FILE=${_scratch}/receipt-tuple.json)
  mutate_file("${RECEIPT_FILE}" "${_scratch}/receipt-commit.json" "\"commit\": \"${LF_COGMASTER_COMMIT}\"" "\"commit\": \"${_other_commit}\"")
  expect_rejected("receipt commit" "receipt release.commit differs" -DRECEIPT_FILE=${_scratch}/receipt-commit.json)
  mutate_file("${RECEIPT_FILE}" "${_scratch}/receipt-digest.json" "\"sha256\": \"${LF_COGMASTER_ARCHIVE_SHA256}\"" "\"sha256\": \"${_other_digest}\"")
  expect_rejected("receipt digest" "receipt archive.sha256 differs" -DRECEIPT_FILE=${_scratch}/receipt-digest.json)

  file(REMOVE_RECURSE "${_scratch}")
  pins_say("core_pins_controls: controls=13 tag,commit,digest=rejected cores=cogmaster,genewhip malformed=observed,pinned receipt=tuple,commit,digest result=pass")
endfunction()

if(MODE STREQUAL "verify")
  run_verify()
elseif(MODE STREQUAL "controls")
  run_controls()
else()
  message(FATAL_ERROR "core pins: unknown MODE ${MODE}")
endif()
