cmake_minimum_required(VERSION 3.25)

if(NOT DEFINED LIBFUTURO_WEB_CORE OR LIBFUTURO_WEB_CORE STREQUAL "")
  set(LIBFUTURO_WEB_CORE "muhtari")
endif()
if(NOT DEFINED EXPECTED_WEB_CORE OR EXPECTED_WEB_CORE STREQUAL "")
  set(EXPECTED_WEB_CORE "${LIBFUTURO_WEB_CORE}")
endif()
if(NOT LIBFUTURO_WEB_CORE STREQUAL "muhtari" AND
   NOT LIBFUTURO_WEB_CORE STREQUAL "nesturbator")
  message(FATAL_ERROR "LIBFUTURO_WEB_CORE must be exactly muhtari or nesturbator")
endif()
if(NOT EXPECTED_WEB_CORE STREQUAL LIBFUTURO_WEB_CORE)
  message(FATAL_ERROR
    "EXPECTED_WEB_CORE (${EXPECTED_WEB_CORE}) differs from LIBFUTURO_WEB_CORE (${LIBFUTURO_WEB_CORE})")
endif()

if(LIBFUTURO_WEB_GRAPH_ONLY)
  project(libfuturo_web_package_graph_check NONE)

  if(NOT DEFINED LIBFUTURO_WEB_BUILD_DIR OR
     NOT DEFINED LIBFUTURO_WEB_SOURCE_DIR)
    message(FATAL_ERROR
      "The web graph check requires the configured build and source directories")
  endif()

  foreach(_required_graph_file IN ITEMS
      "${LIBFUTURO_WEB_BUILD_DIR}/CMakeCache.txt"
      "${LIBFUTURO_WEB_BUILD_DIR}/CMakeFiles/TargetDirectories.txt"
      "${LIBFUTURO_WEB_BUILD_DIR}/compile_commands.json"
      "${LIBFUTURO_WEB_ARCHIVE}")
    if(NOT EXISTS "${_required_graph_file}")
      message(FATAL_ERROR
        "The web graph check is missing generated evidence: ${_required_graph_file}")
    endif()
  endforeach()

  file(READ "${LIBFUTURO_WEB_BUILD_DIR}/CMakeCache.txt" _web_cache)
  file(READ "${LIBFUTURO_WEB_BUILD_DIR}/CMakeFiles/TargetDirectories.txt"
    _web_target_directories)
  file(READ "${LIBFUTURO_WEB_BUILD_DIR}/compile_commands.json"
    _web_compile_commands)

  if(LIBFUTURO_WEB_CORE STREQUAL "muhtari")
    # The core selector itself names both choices in the cache. That metadata is
    # not a Nesturbator target or fetch, so ignore it for a Muhtari build.
    string(REGEX REPLACE
      "//Browser package core: muhtari or nesturbator\n" "" _web_cache "${_web_cache}")
    string(REGEX REPLACE
      "LIBFUTURO_WEB_CORE[^\n]*\n" "" _web_cache "${_web_cache}")
    foreach(_web_graph_text IN ITEMS
        _web_cache _web_target_directories _web_compile_commands)
      if("${${_web_graph_text}}" MATCHES "[Nn]esturbator")
        message(FATAL_ERROR
          "The browser configure/build graph exposes Nesturbator in ${_web_graph_text}")
      endif()
    endforeach()

    foreach(_forbidden_fetch_path IN ITEMS
        "${LIBFUTURO_WEB_BUILD_DIR}/_deps/nesturbator-src"
        "${LIBFUTURO_WEB_BUILD_DIR}/_deps/nesturbator-build")
      if(EXISTS "${_forbidden_fetch_path}")
        message(FATAL_ERROR
          "The browser build fetched a forbidden Nesturbator directory: ${_forbidden_fetch_path}")
      endif()
    endforeach()

    foreach(_required_source IN ITEMS
        "${LIBFUTURO_WEB_SOURCE_DIR}/src/synthetic.c"
        "${LIBFUTURO_WEB_SOURCE_DIR}/src/muhtari_adapter.c")
      string(FIND "${_web_compile_commands}" "${_required_source}" _source_index)
      if(_source_index EQUAL -1)
        message(FATAL_ERROR
          "The browser target did not configure required LibFuturo source ${_required_source}")
      endif()
    endforeach()

    file(GLOB _web_target_metadata
      "${LIBFUTURO_WEB_BUILD_DIR}/CMakeFiles/libfuturo_web.dir/*")
    foreach(_metadata_file IN LISTS _web_target_metadata)
      if(NOT IS_DIRECTORY "${_metadata_file}")
        file(READ "${_metadata_file}" _metadata_contents)
        if(_metadata_contents MATCHES "[Nn]esturbator")
          message(FATAL_ERROR
            "The browser target metadata contains a Nesturbator reference: ${_metadata_file}")
        endif()
      endif()
    endforeach()

    set(_forbidden_symbol_pattern "[Nn]esturbator")
    set(_forbidden_symbol_message
      "The browser archive exposes a Nesturbator dispatcher reference")
    set(_graph_result
      "Muhtari-only target and compile graph; Nesturbator absent")
  else()
    if("${_web_compile_commands}" MATCHES
       "muhtari_adapter\\.c|muhtari-src|muhtari::muhtari")
      message(FATAL_ERROR
        "The Nesturbator browser compile graph contains a Muhtari reference")
    endif()
    if("${_web_target_directories}" MATCHES "muhtari-src|muhtari-build")
      message(FATAL_ERROR
        "The Nesturbator browser build graph contains a Muhtari target directory")
    endif()

    foreach(_forbidden_fetch_path IN ITEMS
        "${LIBFUTURO_WEB_BUILD_DIR}/_deps/muhtari-src"
        "${LIBFUTURO_WEB_BUILD_DIR}/_deps/muhtari-build")
      if(EXISTS "${_forbidden_fetch_path}")
        message(FATAL_ERROR
          "The browser build fetched a forbidden Muhtari directory: ${_forbidden_fetch_path}")
      endif()
    endforeach()
    if(NOT EXISTS
       "${LIBFUTURO_WEB_BUILD_DIR}/_deps/nesturbator-src/nesturbator.h" AND
       NOT EXISTS
       "${LIBFUTURO_WEB_BUILD_DIR}/_deps/nesturbator-src/include/nesturbator.h")
      message(FATAL_ERROR
        "The Nesturbator browser build did not fetch the pinned core source")
    endif()

    foreach(_required_source IN ITEMS
        "${LIBFUTURO_WEB_SOURCE_DIR}/src/synthetic.c"
        "${LIBFUTURO_WEB_SOURCE_DIR}/src/nesturbator_adapter.c")
      string(FIND "${_web_compile_commands}" "${_required_source}" _source_index)
      if(_source_index EQUAL -1)
        message(FATAL_ERROR
          "The browser target did not configure required LibFuturo source ${_required_source}")
      endif()
    endforeach()
    string(FIND "${_web_compile_commands}"
      "${LIBFUTURO_WEB_BUILD_DIR}/_deps/nesturbator-src" _nesturbator_index)
    if(_nesturbator_index EQUAL -1)
      message(FATAL_ERROR
        "The Nesturbator browser build has no compiled Nesturbator source")
    endif()

    file(GLOB _web_target_metadata
      "${LIBFUTURO_WEB_BUILD_DIR}/CMakeFiles/libfuturo_web.dir/*")
    foreach(_metadata_file IN LISTS _web_target_metadata)
      if(NOT IS_DIRECTORY "${_metadata_file}")
        file(READ "${_metadata_file}" _metadata_contents)
        if(_metadata_contents MATCHES "muhtari")
          message(FATAL_ERROR
            "The browser target metadata contains a Muhtari reference: ${_metadata_file}")
        endif()
      endif()
    endforeach()

    set(_forbidden_symbol_pattern "[Mm]uhtari")
    set(_forbidden_symbol_message
      "The browser archive exposes a Muhtari dispatcher reference")
    set(_graph_result
      "Nesturbator-only target and compile graph; Muhtari absent")
  endif()

  if(NOT LIBFUTURO_WEB_NM OR NOT EXISTS "${LIBFUTURO_WEB_NM}")
    message(FATAL_ERROR "The web graph check needs the configured nm tool")
  endif()
  execute_process(
    COMMAND "${LIBFUTURO_WEB_NM}" -g "${LIBFUTURO_WEB_ARCHIVE}"
    RESULT_VARIABLE _web_nm_result
    OUTPUT_VARIABLE _web_archive_symbols
    ERROR_VARIABLE _web_nm_error)
  if(NOT _web_nm_result EQUAL 0)
    message(FATAL_ERROR
      "Could not inspect the browser archive symbols: ${_web_nm_error}")
  endif()
  if(_web_archive_symbols MATCHES "${_forbidden_symbol_pattern}")
    message(FATAL_ERROR "${_forbidden_symbol_message}")
  endif()

  message(STATUS
    "web_package_graph: ${_graph_result}; result=pass")
  return()
endif()

project(libfuturo_web_package_export_check NONE)

if(NOT DEFINED EXPECTED_WEB_PREFIX OR EXPECTED_WEB_PREFIX STREQUAL "")
  message(FATAL_ERROR "EXPECTED_WEB_PREFIX is required")
endif()
if(NOT DEFINED EXPECTED_WEB_BUILD_ID OR EXPECTED_WEB_BUILD_ID STREQUAL "")
  message(FATAL_ERROR "EXPECTED_WEB_BUILD_ID is required")
endif()
if(NOT DEFINED EXPECTED_WEB_API_REVISION)
  message(FATAL_ERROR "EXPECTED_WEB_API_REVISION is required")
endif()
if(NOT DEFINED EXPECTED_WEB_SOURCE_REVISION OR
   EXPECTED_WEB_SOURCE_REVISION STREQUAL "")
  message(FATAL_ERROR "EXPECTED_WEB_SOURCE_REVISION is required")
endif()
file(REAL_PATH "${EXPECTED_WEB_PREFIX}" _expected_web_prefix)

find_package(libfuturo_web 0.4.0 EXACT CONFIG REQUIRED
  PATHS "${_expected_web_prefix}/lib/cmake/libfuturo-web"
  NO_DEFAULT_PATH)

if(NOT TARGET libfuturo::web)
  message(FATAL_ERROR "The installed package did not export libfuturo::web")
endif()
if(EXPECTED_WEB_CORE STREQUAL "muhtari")
  if(TARGET libfuturo::libfuturo OR TARGET nesturbator::nesturbator)
    message(FATAL_ERROR
      "The browser package exposed a native LibFuturo or Nesturbator target")
  endif()
  if(EXPECTED_WEB_API_REVISION STREQUAL "7")
    set(_expected_core_version "0.10.0")
    set(_expected_core_revision "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")
    set(_expected_behavior "6")
    set(_expected_profile "muhtari-ntsc-v1")
    set(_expected_configuration "muhtari-ntsc-joystick-default")
    set(_expected_profiles "muhtari-ntsc-v1")
    set(_expected_configurations "muhtari-ntsc-joystick-default")
  elseif(EXPECTED_WEB_API_REVISION STREQUAL "8")
    set(_expected_core_version "0.18.1")
    set(_expected_core_revision "a051a3b3e3da1464c92d1e8084465411cb1f228d")
    set(_expected_behavior "8")
    set(_expected_profile "muhtari-ntsc-v2")
    set(_expected_configuration "muhtari-ntsc-battery-diagnostic")
    set(_expected_profiles "muhtari-ntsc-v2;muhtari-pal-v1")
    set(_expected_configurations
      "muhtari-ntsc-battery-diagnostic;muhtari-pal-joystick-default")
  else()
    message(FATAL_ERROR "EXPECTED_WEB_API_REVISION must be exactly 7 or 8")
  endif()
  set(_expected_core "muhtari")
else()
  if(TARGET libfuturo::libfuturo OR TARGET muhtari::muhtari)
    message(FATAL_ERROR
      "The browser package exposed a native LibFuturo or Muhtari target")
  endif()
  if(NOT EXPECTED_WEB_API_REVISION STREQUAL "1")
    message(FATAL_ERROR "The Nesturbator browser package uses API revision 1")
  endif()
  set(_expected_core "nesturbator")
  set(_expected_core_version "0.1.55")
  set(_expected_core_revision "8e5eea24386821d6f9d64197fb11a2be4189f6ed")
  set(_expected_behavior "31")
  set(_expected_profile "nesturbator-ntsc-v1")
  set(_expected_configuration "nesturbator-default")
  set(_expected_profiles "nesturbator-ntsc-v1;nesturbator-pal-v1")
  set(_expected_configurations "nesturbator-default;nesturbator-default")
endif()
if(NOT libfuturo_web_TARGET STREQUAL "libfuturo::web" OR
   NOT libfuturo_web_CORE STREQUAL _expected_core OR
   NOT libfuturo_web_CORE_VERSION STREQUAL _expected_core_version OR
   NOT libfuturo_web_CORE_API_REVISION STREQUAL EXPECTED_WEB_API_REVISION OR
   NOT libfuturo_web_CORE_ABI_REVISION STREQUAL "1" OR
   NOT libfuturo_web_CORE_BEHAVIOR_REVISION STREQUAL _expected_behavior OR
   NOT libfuturo_web_CORE_SOURCE_REVISION STREQUAL _expected_core_revision OR
   NOT libfuturo_web_PROFILE_ID STREQUAL _expected_profile OR
   NOT libfuturo_web_CONFIGURATION_ID STREQUAL _expected_configuration OR
   NOT libfuturo_web_BUILD_ID STREQUAL EXPECTED_WEB_BUILD_ID OR
   NOT libfuturo_web_SOURCE_REVISION STREQUAL EXPECTED_WEB_SOURCE_REVISION OR
   libfuturo_web_TOOLCHAIN_ID STREQUAL "" OR
   NOT libfuturo_web_SDK_IMAGE STREQUAL
       "emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894" OR
   NOT libfuturo_web_SDK_PLATFORM STREQUAL "linux/amd64")
  message(FATAL_ERROR
    "The installed browser package identity does not match the selected ${EXPECTED_WEB_CORE}/Emscripten build")
endif()
if(NOT "${libfuturo_web_PROFILE_IDS}" STREQUAL _expected_profiles OR
   NOT "${libfuturo_web_CONFIGURATION_IDS}" STREQUAL _expected_configurations)
  message(FATAL_ERROR
    "The installed browser package profile/configuration set is missing or out of order")
endif()

function(assert_under_web_prefix path description)
  if(NOT EXISTS "${path}")
    message(FATAL_ERROR "${description} does not exist: ${path}")
  endif()
  file(REAL_PATH "${path}" _real_path)
  string(FIND "${_real_path}" "${_expected_web_prefix}/" _prefix_index)
  if(NOT _prefix_index EQUAL 0)
    message(FATAL_ERROR
      "${description} escaped the relocated package prefix: ${_real_path}")
  endif()
endfunction()

function(imported_archive target output_variable)
  foreach(_property IMPORTED_LOCATION IMPORTED_LOCATION_NOCONFIG
      IMPORTED_LOCATION_DEBUG IMPORTED_LOCATION_RELEASE
      IMPORTED_LOCATION_RELWITHDEBINFO IMPORTED_LOCATION_MINSIZEREL)
    get_target_property(_candidate "${target}" "${_property}")
    if(_candidate AND NOT _candidate MATCHES "-NOTFOUND$")
      set("${output_variable}" "${_candidate}" PARENT_SCOPE)
      return()
    endif()
  endforeach()
  message(FATAL_ERROR "${target} has no imported archive location")
endfunction()

assert_under_web_prefix(
  "${libfuturo_web_DIR}/libfuturo_webConfig.cmake"
  "browser package config")
assert_under_web_prefix(
  "${_expected_web_prefix}/lib/libfuturo-web.a"
  "browser archive")
assert_under_web_prefix("${_expected_web_prefix}/include/libfuturo/libfuturo.h"
  "LibFuturo public header")
imported_archive(libfuturo::web _web_archive)
assert_under_web_prefix("${_web_archive}" "imported browser target")

if(EXPECTED_WEB_CORE STREQUAL "muhtari")
  assert_under_web_prefix("${muhtari_DIR}/muhtariConfig.cmake"
    "colocated Muhtari config")
  assert_under_web_prefix("${_expected_web_prefix}/lib/libmuhtari.a"
    "colocated Muhtari archive")
  assert_under_web_prefix("${_expected_web_prefix}/include/muhtari.h"
    "Muhtari public header")
  if(EXISTS "${_expected_web_prefix}/lib/libnesturbator.a" OR
     EXISTS "${_expected_web_prefix}/lib/cmake/nesturbator/nesturbatorConfig.cmake")
    message(FATAL_ERROR
      "The browser package installed an unwanted Nesturbator archive or config")
  endif()
  imported_archive(muhtari::muhtari _muhtari_archive)
  assert_under_web_prefix("${_muhtari_archive}" "imported Muhtari target")
  get_target_property(_web_links libfuturo::web INTERFACE_LINK_LIBRARIES)
  if(NOT _web_links MATCHES "muhtari::muhtari" OR
     _web_links MATCHES "[Nn]esturbator")
    message(FATAL_ERROR
      "The browser target does not link exclusively to its selected Muhtari dependency")
  endif()

  file(READ "${libfuturo_web_DIR}/libfuturo_webConfig.cmake" _web_config_text)
  if(NOT _web_config_text MATCHES "set\\(libfuturo_web_CORE \"muhtari\"\\)")
    message(FATAL_ERROR
      "The browser package config does not select the Muhtari core")
  endif()
  if(_web_config_text MATCHES "PACKAGE_LIBFUTURO_WEB_MUHTARI_CMAKE_DIR")
    message(FATAL_ERROR
      "The browser package config still carries the retired Muhtari path variable")
  endif()
else()
  assert_under_web_prefix("${nesturbator_DIR}/nesturbatorConfig.cmake"
    "colocated Nesturbator config")
  assert_under_web_prefix("${_expected_web_prefix}/lib/libnesturbator.a"
    "colocated Nesturbator archive")
  assert_under_web_prefix("${_expected_web_prefix}/include/nesturbator.h"
    "Nesturbator public header")
  assert_under_web_prefix("${_expected_web_prefix}/lib/cmake/nesturbator/nesturbatorConfig.cmake"
    "Nesturbator package config")
  if(EXISTS "${_expected_web_prefix}/lib/libmuhtari.a" OR
     EXISTS "${_expected_web_prefix}/lib/cmake/muhtari/muhtariConfig.cmake")
    message(FATAL_ERROR
      "The browser package installed an unwanted Muhtari archive or config")
  endif()
  if(NOT TARGET nesturbator::nesturbator)
    message(FATAL_ERROR
      "The browser package did not load the colocated Nesturbator target")
  endif()
  imported_archive(nesturbator::nesturbator _nesturbator_archive)
  assert_under_web_prefix("${_nesturbator_archive}" "imported Nesturbator target")
  get_target_property(_web_links libfuturo::web INTERFACE_LINK_LIBRARIES)
  if(NOT _web_links MATCHES "nesturbator::nesturbator" OR
     _web_links MATCHES "[Mm]uhtari")
    message(FATAL_ERROR
      "The browser target does not link exclusively to its selected Nesturbator dependency")
  endif()

  file(READ "${libfuturo_web_DIR}/libfuturo_webConfig.cmake" _web_config_text)
  if(NOT _web_config_text MATCHES "set\\(libfuturo_web_CORE \"nesturbator\"\\)")
    message(FATAL_ERROR
      "The browser package config does not select the Nesturbator core")
  endif()
  if(_web_config_text MATCHES "PACKAGE_LIBFUTURO_WEB_MUHTARI_CMAKE_DIR")
    message(FATAL_ERROR
      "The browser package config still carries the retired Muhtari path variable")
  endif()
  file(REAL_PATH "${nesturbator_DIR}" _nesturbator_dir_real)
  set(_expected_nesturbator_dir
    "${_expected_web_prefix}/lib/cmake/nesturbator")
  file(REAL_PATH "${_expected_nesturbator_dir}" _expected_nesturbator_dir_real)
  if(NOT _nesturbator_dir_real STREQUAL _expected_nesturbator_dir_real)
    message(FATAL_ERROR
      "The browser package resolved Nesturbator outside its colocated directory: ${_nesturbator_dir_real}")
  endif()
endif()

message(STATUS
  "web_package_export: relocated libfuturo::web identity and colocated ${EXPECTED_WEB_CORE} archive verified; other core absent; result=pass")
