cmake_minimum_required(VERSION 3.25)
project(NesturbatorInstalledConsumer LANGUAGES C)

if(NOT CMAKE_BUILD_TYPE STREQUAL "Release")
  message(FATAL_ERROR "the exact-package consumer must use Release configuration")
endif()
find_package(libfuturo CONFIG REQUIRED)
if(NOT libfuturo_NESTURBATOR_PACKAGE_MODE STREQUAL "release-package" OR
   NOT libfuturo_NESTURBATOR_VERSION STREQUAL "0.1.35" OR
   NOT libfuturo_NESTURBATOR_SOURCE_REVISION STREQUAL
     "4053e59bc654997383844dc7b9de39436123d7bb" OR
   NOT libfuturo_NESTURBATOR_ZIP_SHA256 STREQUAL
     "281728b16b7cc541bf022307d580cb4629491502c3017e0d8c785ba4bb9fb0e2" OR
   NOT libfuturo_NESTURBATOR_PROFILE_ID STREQUAL "nesturbator-ntsc-v1" OR
   NOT libfuturo_NESTURBATOR_RELEASE_RECEIPT STREQUAL
     "share/libfuturo/nesturbator/provider-ntsc-release.json" OR
   NOT libfuturo_NESTURBATOR_RELEASE_RECEIPT_SHA256 STREQUAL
     "901c2bfe742436f3657ae2404e509937933b0677449d2ba1f6ec09b6eb730e3b" OR
   NOT libfuturo_BUILD_ID MATCHES "^sha256:[0-9a-f]+$")
  message(FATAL_ERROR
    "the installed LibFuturo config lacks the exact experimental package identity")
endif()
string(LENGTH "${libfuturo_BUILD_ID}" _build_id_length)
if(NOT _build_id_length EQUAL 71)
  message(FATAL_ERROR "the installed LibFuturo build identity is malformed")
endif()
if(NOT TARGET libfuturo::libfuturo OR NOT TARGET nesturbator::nesturbator)
  message(FATAL_ERROR "the installed package targets are incomplete")
endif()

file(REAL_PATH "${libfuturo_DIR}/../../.." _consumer_prefix)
file(REAL_PATH "${libfuturo_DIR}" _libfuturo_config_dir)
file(REAL_PATH "${nesturbator_DIR}" _nesturbator_config_dir)
string(FIND "${_libfuturo_config_dir}" "${_consumer_prefix}/" _libfuturo_prefix_index)
string(FIND "${_nesturbator_config_dir}" "${_consumer_prefix}/" _nesturbator_prefix_index)
if(NOT _libfuturo_prefix_index EQUAL 0 OR
   NOT _nesturbator_prefix_index EQUAL 0)
  message(FATAL_ERROR "a package config resolves outside the installed prefix")
endif()
set(_receipt_path
  "${_consumer_prefix}/${libfuturo_NESTURBATOR_RELEASE_RECEIPT}")
if(NOT EXISTS "${_receipt_path}" OR IS_DIRECTORY "${_receipt_path}" OR
   IS_SYMLINK "${_receipt_path}")
  message(FATAL_ERROR "the colocated release receipt is missing or symlinked")
endif()
file(REAL_PATH "${_receipt_path}" _receipt_real)
string(FIND "${_receipt_real}" "${_consumer_prefix}/" _receipt_prefix_index)
if(NOT _receipt_prefix_index EQUAL 0)
  message(FATAL_ERROR "the release receipt resolves outside the installed prefix")
endif()
file(SHA256 "${_receipt_real}" _receipt_actual_sha)
if(NOT _receipt_actual_sha STREQUAL
   libfuturo_NESTURBATOR_RELEASE_RECEIPT_SHA256)
  message(FATAL_ERROR "the colocated release receipt digest differs")
endif()

function(require_release_archive target output_var)
  get_target_property(_archive "${target}" IMPORTED_LOCATION_RELEASE)
  if(NOT _archive OR _archive MATCHES "-NOTFOUND$")
    message(FATAL_ERROR "${target} does not have a Release archive")
  endif()
  if(NOT EXISTS "${_archive}")
    message(FATAL_ERROR "${target} Release archive is missing")
  endif()
  file(REAL_PATH "${_archive}" _archive_real)
  string(FIND "${_archive_real}" "${_consumer_prefix}/" _prefix_index)
  if(NOT _prefix_index EQUAL 0)
    message(FATAL_ERROR "${target} Release archive resolves outside the installed prefix")
  endif()
  file(RELATIVE_PATH _archive_relative "${_consumer_prefix}" "${_archive_real}")
  set("${output_var}" "${_archive_relative}" PARENT_SCOPE)
endfunction()

require_release_archive(libfuturo::libfuturo _libfuturo_archive_relative)
require_release_archive(nesturbator::nesturbator _nesturbator_archive_relative)
if(NOT _nesturbator_archive_relative STREQUAL "lib/libnesturbator.a")
  message(FATAL_ERROR "Nesturbator did not resolve to its expected colocated archive")
endif()
file(RELATIVE_PATH _libfuturo_config_relative "${_consumer_prefix}"
  "${_libfuturo_config_dir}/libfuturoConfig.cmake")
file(RELATIVE_PATH _nesturbator_config_relative "${_consumer_prefix}"
  "${_nesturbator_config_dir}/nesturbatorConfig.cmake")
file(RELATIVE_PATH _receipt_relative "${_consumer_prefix}" "${_receipt_real}")
file(WRITE "${CMAKE_BINARY_DIR}/resolved-targets.txt"
  "libfuturo_config=${_libfuturo_config_relative}\n"
  "libfuturo_build_id=${libfuturo_BUILD_ID}\n"
  "nesturbator_receipt=${_receipt_relative}\n"
  "nesturbator_receipt_sha256=${_receipt_actual_sha}\n"
  "nesturbator_config=${_nesturbator_config_relative}\n"
  "libfuturo_archive=${_libfuturo_archive_relative}\n"
  "nesturbator_archive=${_nesturbator_archive_relative}\n")

add_executable(nesturbator_package_consumer session.c)
target_link_libraries(nesturbator_package_consumer PRIVATE libfuturo::libfuturo)
target_compile_options(nesturbator_package_consumer PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
