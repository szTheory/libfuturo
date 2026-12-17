cmake_minimum_required(VERSION 3.25)
project(libfuturo_api7_web_consumer LANGUAGES C)

foreach(_required EXPECTED_INSTALL_PREFIX EXPECTED_MUHTARI_API_REVISION)
  if(NOT DEFINED ${_required} OR "${${_required}}" STREQUAL "")
    message(FATAL_ERROR "${_required} is required")
  endif()
endforeach()

if(EXPECTED_MUHTARI_API_REVISION STREQUAL "7")
  set(_expected_version "0.10.0")
  set(_expected_source "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")
  set(_expected_behavior "6")
  set(_expected_profile "muhtari-ntsc-v1")
  set(_expected_configuration "muhtari-ntsc-joystick-default")
  set(_expected_profiles "muhtari-ntsc-v1")
  set(_expected_configurations "muhtari-ntsc-joystick-default")
elseif(EXPECTED_MUHTARI_API_REVISION STREQUAL "8")
  set(_expected_version "0.18.1")
  set(_expected_source "a051a3b3e3da1464c92d1e8084465411cb1f228d")
  set(_expected_behavior "8")
  set(_expected_profile "muhtari-ntsc-v2")
  set(_expected_configuration "muhtari-ntsc-battery-diagnostic")
  set(_expected_profiles "muhtari-ntsc-v2;muhtari-pal-v1")
  set(_expected_configurations
    "muhtari-ntsc-battery-diagnostic;muhtari-pal-joystick-default")
else()
  message(FATAL_ERROR "EXPECTED_MUHTARI_API_REVISION must be exactly 7 or 8")
endif()

set(libfuturo_web_DIR
  "${EXPECTED_INSTALL_PREFIX}/lib/cmake/libfuturo-web")
find_package(libfuturo_web 0.3.0 EXACT CONFIG REQUIRED NO_DEFAULT_PATH)
if(NOT TARGET libfuturo::web OR
   NOT libfuturo_web_CORE STREQUAL "muhtari" OR
   NOT libfuturo_web_CORE_VERSION STREQUAL _expected_version OR
   NOT libfuturo_web_CORE_API_REVISION STREQUAL EXPECTED_MUHTARI_API_REVISION OR
   NOT libfuturo_web_CORE_BEHAVIOR_REVISION STREQUAL _expected_behavior OR
   NOT libfuturo_web_CORE_SOURCE_REVISION STREQUAL _expected_source OR
   NOT libfuturo_web_PROFILE_ID STREQUAL _expected_profile OR
   NOT libfuturo_web_CONFIGURATION_ID STREQUAL _expected_configuration OR
   NOT "${libfuturo_web_PROFILE_IDS}" STREQUAL "${_expected_profiles}" OR
   NOT "${libfuturo_web_CONFIGURATION_IDS}" STREQUAL
       "${_expected_configurations}")
  message(FATAL_ERROR "installed browser package identity mismatch")
endif()
if(EXPECTED_MUHTARI_API_REVISION STREQUAL "7" AND
   (libfuturo_web_PROFILE_IDS MATCHES "muhtari-ntsc-v2|muhtari-pal-v1" OR
    libfuturo_web_CONFIGURATION_IDS MATCHES
      "muhtari-ntsc-battery-diagnostic|muhtari-pal-joystick-default"))
  message(FATAL_ERROR "API7 package selected an API8 profile or configuration")
endif()

file(REAL_PATH "${EXPECTED_INSTALL_PREFIX}" _expected_prefix)
foreach(_artifact IN ITEMS
    "${_expected_prefix}/lib/libfuturo-web.a"
    "${_expected_prefix}/lib/libmuhtari.a"
    "${_expected_prefix}/include/libfuturo/libfuturo.h"
    "${_expected_prefix}/include/muhtari.h")
  if(NOT EXISTS "${_artifact}")
    message(FATAL_ERROR "relocated package artifact is missing: ${_artifact}")
  endif()
  file(REAL_PATH "${_artifact}" _real_artifact)
  string(FIND "${_real_artifact}" "${_expected_prefix}/" _prefix_index)
  if(NOT _prefix_index EQUAL 0)
    message(FATAL_ERROR "relocated package artifact escaped its prefix: ${_real_artifact}")
  endif()
endforeach()

add_executable(api7_web_consumer ../muhtari_api7_web_consumer.c)
target_include_directories(api7_web_consumer PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/..")
target_link_libraries(api7_web_consumer PRIVATE libfuturo::web)
set_target_properties(api7_web_consumer PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/artifacts")
target_link_options(api7_web_consumer PRIVATE
  "-sENVIRONMENT=node"
  "-sEXIT_RUNTIME=1"
  "-sSTACK_SIZE=262144"
  "-sERROR_ON_UNDEFINED_SYMBOLS=1")
