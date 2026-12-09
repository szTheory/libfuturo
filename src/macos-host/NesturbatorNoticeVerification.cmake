# SPDX-License-Identifier: MIT
cmake_minimum_required(VERSION 3.25)

function(lf_macos_host_validate_nesturbator_notices
    notice_directory receipt expected_receipt_sha256 out_failed_notice)
  set("${out_failed_notice}" "release receipt" PARENT_SCOPE)
  if(NOT EXISTS "${receipt}" OR IS_DIRECTORY "${receipt}" OR IS_SYMLINK "${receipt}")
    return()
  endif()
  file(READ "${receipt}" _receipt_json LIMIT 77597)
  string(SHA256 _receipt_sha256 "${_receipt_json}")
  if(NOT _receipt_sha256 STREQUAL expected_receipt_sha256)
    return()
  endif()
  string(JSON _notices_sha256 GET "${_receipt_json}" inputs third_party_notices_sha256)
  string(JSON _dabg_sha256 GET "${_receipt_json}" inputs dabg_license_sha256)

  # The receipt directly pins the notices and DABG license. The MIT license
  # hash below is from the receipt-bound v0.1.20 archive.
  set(_notice_names LICENSE THIRD-PARTY-NOTICES.md DABG-ZLIB-LICENSE.txt)
  set(_notice_hashes
    "4cb11312555fd29cd753da2c92771282efbba5287d9b7167038146f57e869ca6"
    "${_notices_sha256}" "${_dabg_sha256}")
  foreach(_name _expected_sha256 IN ZIP_LISTS _notice_names _notice_hashes)
    set(_notice "${notice_directory}/${_name}")
    set("${out_failed_notice}" "${_name}" PARENT_SCOPE)
    if(NOT EXISTS "${_notice}" OR IS_DIRECTORY "${_notice}" OR IS_SYMLINK "${_notice}")
      return()
    endif()
    file(SHA256 "${_notice}" _sha256)
    if(NOT _sha256 STREQUAL _expected_sha256)
      return()
    endif()
  endforeach()
  set("${out_failed_notice}" "" PARENT_SCOPE)
endfunction()

if(DEFINED CMAKE_SCRIPT_MODE_FILE)
  lf_macos_host_validate_nesturbator_notices(
    "${LF_NOTICE_DIRECTORY}" "${LF_NOTICE_RECEIPT}" "${LF_NOTICE_RECEIPT_SHA256}"
    _failed_notice)
  if(_failed_notice)
    message(FATAL_ERROR
      "Nesturbator bundled notice does not match receipt-bound hash: ${_failed_notice}")
  endif()
endif()
