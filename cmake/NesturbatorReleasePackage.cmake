# Experimental, digest-pinned Nesturbator release package for local macOS arm64.
# The archive and paired release receipt bind the exact source and package;
# provider candidate-only semantics and experimental NES scope remain intact.

include("${CMAKE_CURRENT_LIST_DIR}/NesturbatorReleaseReceipt.cmake")

set(_nesturbator_package_version "0.1.20")
set(_nesturbator_package_source_revision
  "939bfbed1c72586fa101959794b60039f31754e8")
set(_nesturbator_package_archive_name
  "nesturbator-0.1.20-library-macos-arm64.zip")
set(_nesturbator_package_archive_sha256
  "a9d148778738d3946b03d9bfbfa3942ec456df709e4ce5c0607d87216994194f")
set(_nesturbator_package_profile_id "nesturbator-ntsc-v1")

function(_lf_nesturbator_package_fail message_text)
  message(FATAL_ERROR "Nesturbator experimental package: ${message_text}")
endfunction()

# The release archive ships its CMake exports and library under lib. The
# installed SDK and native player also use the canonical receipt/notice layout.
if(NOT CMAKE_INSTALL_LIBDIR STREQUAL "lib")
  _lf_nesturbator_package_fail("package mode requires CMAKE_INSTALL_LIBDIR=lib")
endif()
if(NOT CMAKE_INSTALL_DATADIR STREQUAL "share")
  _lf_nesturbator_package_fail("package mode requires CMAKE_INSTALL_DATADIR=share")
endif()

if(NOT DEFINED LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE OR
   "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}" STREQUAL "")
  _lf_nesturbator_package_fail(
    "LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE is required when package mode is enabled")
endif()
if(NOT DEFINED LIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT OR
   "${LIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT}" STREQUAL "")
  _lf_nesturbator_package_fail(
    "LIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT is required when package mode is enabled")
endif()
if(NOT EXISTS "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}" OR
   IS_DIRECTORY "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}")
  _lf_nesturbator_package_fail("the selected archive is missing or not a file")
endif()
get_filename_component(_nesturbator_archive_name
  "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}" NAME)
if(NOT _nesturbator_archive_name STREQUAL _nesturbator_package_archive_name)
  _lf_nesturbator_package_fail(
    "archive name differs from the selected release asset")
endif()
file(SIZE "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}" _nesturbator_archive_size)
if(NOT _nesturbator_archive_size EQUAL 126686)
  _lf_nesturbator_package_fail(
    "archive byte length differs from the selected release asset")
endif()
file(SHA256 "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}"
  _nesturbator_archive_sha256)
if(NOT _nesturbator_archive_sha256 STREQUAL
   _nesturbator_package_archive_sha256)
  _lf_nesturbator_package_fail(
    "archive SHA-256 differs from the selected release asset; no fallback is allowed")
endif()

if(NOT APPLE OR NOT CMAKE_SYSTEM_NAME STREQUAL "Darwin")
  _lf_nesturbator_package_fail("only a native macOS build is accepted")
endif()
execute_process(COMMAND uname -m
  RESULT_VARIABLE _nesturbator_host_arch_result
  OUTPUT_VARIABLE _nesturbator_host_arch
  OUTPUT_STRIP_TRAILING_WHITESPACE
  ERROR_QUIET)
if(NOT _nesturbator_host_arch_result EQUAL 0 OR
   NOT _nesturbator_host_arch STREQUAL "arm64" OR
   NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(arm64|aarch64)$")
  _lf_nesturbator_package_fail("the host and target must both be arm64")
endif()
if(DEFINED CMAKE_OSX_ARCHITECTURES AND
   NOT "${CMAKE_OSX_ARCHITECTURES}" STREQUAL "" AND
   NOT "${CMAKE_OSX_ARCHITECTURES}" STREQUAL "arm64")
  _lf_nesturbator_package_fail("CMAKE_OSX_ARCHITECTURES must be unset or arm64")
endif()
if(LIBFUTURO_BUILD_WEB)
  _lf_nesturbator_package_fail("the native release package is not a web route")
endif()
if((LIBFUTURO_ENABLE_MUHTARI OR LIBFUTURO_ENABLE_GABBABOY) AND
   (NOT LIBFUTURO_ENABLE_MUHTARI OR NOT LIBFUTURO_ENABLE_GABBABOY OR
    NOT LIBFUTURO_MUHTARI_API_REVISION STREQUAL "7"))
  _lf_nesturbator_package_fail(
    "the combined player route requires Muhtari API 7 and the selected GabbaBoy profile together")
endif()

foreach(_source_override
    FETCHCONTENT_SOURCE_DIR_NESTURBATOR nesturbator_DIR NESTURBATOR_DIR
    Nesturbator_DIR NESTURBATOR_ROOT NESTURBATOR_SOURCE_DIR)
  if(DEFINED ${_source_override} AND
     NOT "${${_source_override}}" STREQUAL "")
    _lf_nesturbator_package_fail(
      "${_source_override} is not allowed in package mode")
  endif()
endforeach()
if(TARGET nesturbator::nesturbator)
  _lf_nesturbator_package_fail(
    "a preselected nesturbator::nesturbator target is not allowed")
endif()
if(NOT CMAKE_BUILD_TYPE STREQUAL "Release")
  _lf_nesturbator_package_fail(
    "use a fresh dedicated Release build directory for package mode")
endif()

set(_nesturbator_private_receipt
  "${CMAKE_BINARY_DIR}/provider-ntsc-release.json")
lf_nesturbator_prepare_release_receipt(
  "${LIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT}"
  "${_nesturbator_private_receipt}"
  LIBFUTURO_NESTURBATOR_RECEIPT_SHA256)
file(READ "${_nesturbator_private_receipt}" _nesturbator_release_receipt_json)
set(LIBFUTURO_NESTURBATOR_RECEIPT_RELATIVE_PATH
  "${CMAKE_INSTALL_DATADIR}/libfuturo/nesturbator/provider-ntsc-release.json")

set(_nesturbator_package_root
  "${CMAKE_BINARY_DIR}/_libfuturo_nesturbator_v0.1.20")
if(EXISTS "${_nesturbator_package_root}")
  _lf_nesturbator_package_fail(
    "the extraction directory already exists; configure with a fresh build directory")
endif()
file(MAKE_DIRECTORY "${_nesturbator_package_root}")
# Copy the caller input into private build scratch, then rehash the copy. The
# archive tool consumes only the bytes that passed this second check.
set(_nesturbator_checked_archive
  "${CMAKE_BINARY_DIR}/${_nesturbator_package_archive_name}")
if(EXISTS "${_nesturbator_checked_archive}")
  _lf_nesturbator_package_fail(
    "the private checked-archive path already exists; use a fresh build directory")
endif()
file(COPY_FILE "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}"
  "${_nesturbator_checked_archive}")
file(SHA256 "${_nesturbator_checked_archive}" _nesturbator_copy_sha256)
if(NOT _nesturbator_copy_sha256 STREQUAL
   _nesturbator_package_archive_sha256)
  _lf_nesturbator_package_fail(
    "the private archive copy changed during acquisition; no extraction was attempted")
endif()
file(ARCHIVE_EXTRACT
  INPUT "${_nesturbator_checked_archive}"
  DESTINATION "${_nesturbator_package_root}")
file(REAL_PATH "${_nesturbator_package_root}" _nesturbator_package_root_real)

set(_nesturbator_required_files
  LICENSE
  THIRD-PARTY-NOTICES.md
  docs/licenses/DABG-ZLIB-LICENSE.txt
  docs/nrom-gameplay.md
  docs/provider-ntsc.json
  docs/provider-ntsc.md
  include/nesturbator.h
  lib/cmake/nesturbator/nesturbatorConfig.cmake
  lib/cmake/nesturbator/nesturbatorConfigVersion.cmake
  lib/cmake/nesturbator/nesturbatorTargets-release.cmake
  lib/cmake/nesturbator/nesturbatorTargets.cmake
  lib/libnesturbator.a
  lib/pkgconfig/nesturbator.pc)
file(GLOB_RECURSE _nesturbator_extracted_files LIST_DIRECTORIES false
  RELATIVE "${_nesturbator_package_root}" "${_nesturbator_package_root}/*")
list(SORT _nesturbator_extracted_files)
list(SORT _nesturbator_required_files)
if(NOT "${_nesturbator_extracted_files}" STREQUAL
   "${_nesturbator_required_files}")
  _lf_nesturbator_package_fail(
    "the extracted tree does not match the reviewed release layout")
endif()
foreach(_relative_path IN LISTS _nesturbator_required_files)
  set(_entry "${_nesturbator_package_root}/${_relative_path}")
  if(NOT EXISTS "${_entry}" OR IS_DIRECTORY "${_entry}")
    _lf_nesturbator_package_fail("required package member is missing: ${_relative_path}")
  endif()
  if(IS_SYMLINK "${_entry}")
    _lf_nesturbator_package_fail("symlink package member refused: ${_relative_path}")
  endif()
  file(REAL_PATH "${_entry}" _entry_real)
  string(FIND "${_entry_real}" "${_nesturbator_package_root_real}/" _entry_prefix)
  if(NOT _entry_prefix EQUAL 0)
    _lf_nesturbator_package_fail("package member escapes extraction root: ${_relative_path}")
  endif()
endforeach()

# Receipt member hashes are checked after the exact archive has been extracted
# and before the provider config or imported target is loaded.
lf_nesturbator_validate_release_receipt_members(
  "${_nesturbator_private_receipt}" "${_nesturbator_package_root}")

set(_nesturbator_provider_json
  "${_nesturbator_package_root}/docs/provider-ntsc.json")
file(READ "${_nesturbator_provider_json}" _nesturbator_provider_metadata)
string(JSON _provider_name ERROR_VARIABLE _provider_json_error
  GET "${_nesturbator_provider_metadata}" provider)
if(_provider_json_error OR NOT _provider_name STREQUAL "Nesturbator")
  _lf_nesturbator_package_fail("provider metadata does not identify Nesturbator")
endif()
string(JSON _provider_release_status ERROR_VARIABLE _provider_status_error
  GET "${_nesturbator_provider_metadata}" qualification status)
if(_provider_status_error OR NOT _provider_release_status STREQUAL "candidate-only")
  _lf_nesturbator_package_fail("provider metadata has an unexpected qualification status")
endif()
string(JSON _provider_release_binding ERROR_VARIABLE _provider_binding_error
  GET "${_nesturbator_provider_metadata}" qualification release_binding)
if(_provider_binding_error OR NOT _provider_release_binding STREQUAL "pending")
  _lf_nesturbator_package_fail("provider release-binding status differs from the reviewed package")
endif()
string(JSON _provider_abi ERROR_VARIABLE _provider_abi_error
  GET "${_nesturbator_provider_metadata}" compatibility abi)
string(JSON _provider_behavior ERROR_VARIABLE _provider_behavior_error
  GET "${_nesturbator_provider_metadata}" compatibility behaviour_revision)
string(JSON _provider_timing_route ERROR_VARIABLE _provider_route_error
  GET "${_nesturbator_provider_metadata}" region route)
string(JSON _provider_fps_num ERROR_VARIABLE _provider_fps_num_error
  GET "${_nesturbator_provider_metadata}" timing fps_num)
string(JSON _provider_fps_den ERROR_VARIABLE _provider_fps_den_error
  GET "${_nesturbator_provider_metadata}" timing fps_den)
string(JSON _provider_video_width ERROR_VARIABLE _provider_video_width_error
  GET "${_nesturbator_provider_metadata}" video width)
string(JSON _provider_video_height ERROR_VARIABLE _provider_video_height_error
  GET "${_nesturbator_provider_metadata}" video height)
string(JSON _provider_video_format ERROR_VARIABLE _provider_video_format_error
  GET "${_nesturbator_provider_metadata}" video format)
string(JSON _provider_audio_rate ERROR_VARIABLE _provider_audio_rate_error
  GET "${_nesturbator_provider_metadata}" audio sample_rate_num)
string(JSON _provider_audio_channels ERROR_VARIABLE _provider_audio_channels_error
  GET "${_nesturbator_provider_metadata}" audio channels)
string(JSON _provider_audio_min ERROR_VARIABLE _provider_audio_min_error
  GET "${_nesturbator_provider_metadata}" audio minimum_samples_per_ntsc_frame)
string(JSON _provider_audio_max ERROR_VARIABLE _provider_audio_max_error
  GET "${_nesturbator_provider_metadata}" audio maximum_samples_per_ntsc_frame)
if(_provider_abi_error OR NOT _provider_abi EQUAL 1 OR
   _provider_behavior_error OR NOT _provider_behavior EQUAL 10 OR
   _provider_route_error OR NOT _provider_timing_route STREQUAL "ntsc-only-base-api" OR
   _provider_fps_num_error OR NOT _provider_fps_num EQUAL 39375000 OR
   _provider_fps_den_error OR NOT _provider_fps_den EQUAL 655171 OR
   _provider_video_width_error OR NOT _provider_video_width EQUAL 256 OR
   _provider_video_height_error OR NOT _provider_video_height EQUAL 240 OR
   _provider_video_format_error OR
     NOT _provider_video_format STREQUAL "caller-owned uint16_t native pixels" OR
   _provider_audio_rate_error OR NOT _provider_audio_rate EQUAL 48000 OR
   _provider_audio_channels_error OR NOT _provider_audio_channels EQUAL 1 OR
   _provider_audio_min_error OR NOT _provider_audio_min EQUAL 798 OR
   _provider_audio_max_error OR NOT _provider_audio_max EQUAL 799)
  _lf_nesturbator_package_fail(
    "provider ABI, behavior, NTSC video, audio, or timing differs from the reviewed profile")
endif()

set(_nesturbator_header "${_nesturbator_package_root}/include/nesturbator.h")
file(STRINGS "${_nesturbator_header}" _nesturbator_header_identity
  REGEX "^#define NESTURBATOR_(VERSION_MAJOR|VERSION_MINOR|VERSION_PATCH|ABI_VERSION|BEHAVIOUR_REVISION) ")
string(JOIN "\n" _nesturbator_header_identity_text
  ${_nesturbator_header_identity})
if(NOT _nesturbator_header_identity_text MATCHES
   "NESTURBATOR_VERSION_MAJOR 0" OR
   NOT _nesturbator_header_identity_text MATCHES
   "NESTURBATOR_VERSION_MINOR 1" OR
   NOT _nesturbator_header_identity_text MATCHES
   "NESTURBATOR_VERSION_PATCH 20" OR
   NOT _nesturbator_header_identity_text MATCHES
   "NESTURBATOR_ABI_VERSION 1" OR
   NOT _nesturbator_header_identity_text MATCHES
   "NESTURBATOR_BEHAVIOUR_REVISION 10")
  _lf_nesturbator_package_fail("public header identity differs from v0.1.20")
endif()

find_program(_nesturbator_bash NAMES bash REQUIRED)
set(_nesturbator_architecture_checker
  "${CMAKE_CURRENT_LIST_DIR}/../scripts/check-nesturbator-archive-architecture.sh")
execute_process(COMMAND "${_nesturbator_bash}"
    "${_nesturbator_architecture_checker}"
    "${_nesturbator_package_root}/lib/libnesturbator.a" arm64
  RESULT_VARIABLE _nesturbator_lipo_result
  OUTPUT_VARIABLE _nesturbator_archive_arches
  ERROR_VARIABLE _nesturbator_lipo_error
  OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT _nesturbator_lipo_result EQUAL 0 OR
   NOT _nesturbator_archive_arches MATCHES
     "nesturbator_archive_architecture: expected=arm64 actual=arm64 result=pass")
  _lf_nesturbator_package_fail(
    "the imported static archive is not an arm64-only Mach-O archive: ${_nesturbator_lipo_error}${_nesturbator_archive_arches}")
endif()

set(_nesturbator_package_config_dir
  "${_nesturbator_package_root}/lib/cmake/nesturbator")
set(nesturbator_DIR "${_nesturbator_package_config_dir}")
set(nesturbator_FOUND TRUE)
include("${_nesturbator_package_config_dir}/nesturbatorConfig.cmake")
if(NOT TARGET nesturbator::nesturbator OR NOT nesturbator_FOUND)
  _lf_nesturbator_package_fail("the provider package did not define its imported target")
endif()
get_target_property(_nesturbator_imported_location
  nesturbator::nesturbator IMPORTED_LOCATION_RELEASE)
if(NOT _nesturbator_imported_location OR
   _nesturbator_imported_location MATCHES "-NOTFOUND$")
  get_target_property(_nesturbator_imported_location
    nesturbator::nesturbator IMPORTED_LOCATION)
endif()
if(NOT EXISTS "${_nesturbator_imported_location}")
  _lf_nesturbator_package_fail("the imported archive path is missing")
endif()
file(REAL_PATH "${_nesturbator_imported_location}" _nesturbator_imported_location_real)
file(REAL_PATH "${_nesturbator_package_root}/lib/libnesturbator.a"
  _nesturbator_expected_archive_real)
if(NOT _nesturbator_imported_location_real STREQUAL
   _nesturbator_expected_archive_real)
  _lf_nesturbator_package_fail("the imported target points outside the verified package archive")
endif()
file(SHA256 "${_nesturbator_expected_archive_real}"
  LIBFUTURO_NESTURBATOR_ARCHIVE_SHA256)
file(SHA256 "${_nesturbator_provider_json}"
  LIBFUTURO_NESTURBATOR_PROVIDER_JSON_SHA256)
file(SHA256 "${_nesturbator_header}"
  LIBFUTURO_NESTURBATOR_HEADER_SHA256)
foreach(_provider_cmake_file
    nesturbatorConfig.cmake nesturbatorConfigVersion.cmake
    nesturbatorTargets.cmake nesturbatorTargets-release.cmake)
  file(SHA256 "${_nesturbator_package_config_dir}/${_provider_cmake_file}"
    _provider_cmake_sha)
  if(_provider_cmake_file STREQUAL "nesturbatorConfig.cmake")
    set(LIBFUTURO_NESTURBATOR_CONFIG_SHA256 "${_provider_cmake_sha}")
  elseif(_provider_cmake_file STREQUAL "nesturbatorConfigVersion.cmake")
    set(LIBFUTURO_NESTURBATOR_CONFIG_VERSION_SHA256 "${_provider_cmake_sha}")
  elseif(_provider_cmake_file STREQUAL "nesturbatorTargets.cmake")
    set(LIBFUTURO_NESTURBATOR_TARGETS_SHA256 "${_provider_cmake_sha}")
  else()
    set(LIBFUTURO_NESTURBATOR_TARGETS_RELEASE_SHA256
      "${_provider_cmake_sha}")
  endif()
endforeach()

set(_nesturbator_verified_revision "${_nesturbator_package_source_revision}")
set(LIBFUTURO_NESTURBATOR_PACKAGE_MODE "release-package")
set(LIBFUTURO_NESTURBATOR_PACKAGE_VERSION "${_nesturbator_package_version}")
set(LIBFUTURO_NESTURBATOR_SOURCE_REVISION "${_nesturbator_package_source_revision}")
set(LIBFUTURO_NESTURBATOR_ZIP_SHA256 "${_nesturbator_archive_sha256}")
set(LIBFUTURO_NESTURBATOR_PROFILE_ID "${_nesturbator_package_profile_id}")
set(LIBFUTURO_NESTURBATOR_PACKAGE_ROOT "${_nesturbator_package_root}")
