cmake_minimum_required(VERSION 3.25)
project(libfuturo_installed_macos_host LANGUAGES C OBJC)
include(CTest)

option(LF_HOST_PAL_PROFILE
  "Compile the host tests and product against the API 8 PAL profile" OFF)
option(LF_HOST_DUAL_PROFILE
  "Enable the selected A78 and DMG session route in dual-profile tests" OFF)
option(LF_HOST_EXPERIMENTAL_NES
  "Enable the exact locally selected experimental Nesturbator session route" OFF)
option(LF_HOST_CORE_WAVE
  "Enable the exact pinned Cogmaster and Genewhip player routes" OFF)

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
find_package(Python3 REQUIRED COMPONENTS Interpreter)

if(NOT DEFINED EXPECTED_INSTALL_PREFIX OR EXPECTED_INSTALL_PREFIX STREQUAL "")
  message(FATAL_ERROR "EXPECTED_INSTALL_PREFIX is required")
endif()
if(NOT DEFINED MUHTARI_FIXTURE_PATH OR MUHTARI_FIXTURE_PATH STREQUAL "")
  message(FATAL_ERROR "MUHTARI_FIXTURE_PATH is required")
endif()
if(NOT EXISTS "${MUHTARI_FIXTURE_PATH}")
  message(FATAL_ERROR "MUHTARI_FIXTURE_PATH does not exist")
endif()
if(LF_HOST_CORE_WAVE)
  set(_cogmaster_gg_eeprom_fixture
    "${CMAKE_CURRENT_SOURCE_DIR}/../installed-consumer/fixtures/cogmaster-v0.22.0-eeprom.gg")
  set(_cogmaster_sms_battery_fixture
    "${CMAKE_CURRENT_SOURCE_DIR}/../installed-consumer/fixtures/cogmaster-v0.22.0-battery.sms")
  if(NOT EXISTS "${_cogmaster_gg_eeprom_fixture}" OR
     NOT EXISTS "${_cogmaster_sms_battery_fixture}")
    message(FATAL_ERROR "The pinned Cogmaster battery fixtures are required")
  endif()
endif()
if(NOT DEFINED MUHTARI_ORACLE_INCLUDE_DIR OR
   NOT EXISTS "${MUHTARI_ORACLE_INCLUDE_DIR}/muhtari_oracle.h")
  message(FATAL_ERROR "MUHTARI_ORACLE_INCLUDE_DIR must contain muhtari_oracle.h")
endif()
if(LF_HOST_DUAL_PROFILE)
  foreach(_dmg_path DMG_FIXTURE_PATH DMG_STOP_FIXTURE_PATH
      DMG_CGB_ONLY_FIXTURE_PATH DMG_AUDIO_FIXTURE_PATH)
    if(NOT DEFINED ${_dmg_path} OR "${${_dmg_path}}" STREQUAL "")
      message(FATAL_ERROR "${_dmg_path} is required for dual-profile tests")
    endif()
  endforeach()
  foreach(_dmg_header gabbaboy_fixture.h gabbaboy_oracle.h)
    if(NOT EXISTS "${MUHTARI_ORACLE_INCLUDE_DIR}/${_dmg_header}")
      message(FATAL_ERROR
        "MUHTARI_ORACLE_INCLUDE_DIR must contain ${_dmg_header}")
    endif()
  endforeach()
endif()

file(REAL_PATH "${EXPECTED_INSTALL_PREFIX}" _expected_prefix)
file(MAKE_DIRECTORY "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}")
file(WRITE "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}/nesturbator-config.cmake"
  "message(FATAL_ERROR \"ambient Nesturbator redirect was selected\")\n")
file(WRITE "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}/muhtari-config.cmake"
  "message(FATAL_ERROR \"ambient Muhtari redirect was selected\")\n")

find_package(libfuturo CONFIG REQUIRED
  PATHS "${_expected_prefix}/lib/cmake/libfuturo"
  NO_DEFAULT_PATH
)
if(NOT TARGET libfuturo::libfuturo OR
   NOT TARGET nesturbator::nesturbator OR
   NOT TARGET muhtari::muhtari)
  message(FATAL_ERROR "installed package did not provide all pinned targets")
endif()
if(NOT libfuturo_MUHTARI_ENABLED)
  message(FATAL_ERROR "installed package does not enable the Muhtari profile")
endif()
if(LF_HOST_PAL_PROFILE)
  if(NOT libfuturo_MUHTARI_API_REVISION STREQUAL "8" OR
     NOT libfuturo_MUHTARI_VERSION STREQUAL "0.18.1" OR
     NOT libfuturo_MUHTARI_SOURCE_REVISION STREQUAL
       "a051a3b3e3da1464c92d1e8084465411cb1f228d")
    message(FATAL_ERROR
      "PAL host requires the exact Muhtari API 8 0.18.1 package identity")
  endif()
elseif(NOT libfuturo_MUHTARI_API_REVISION STREQUAL "7")
  message(FATAL_ERROR
    "non-PAL installed macOS host requires the API 7 package identity")
endif()

function(assert_under_prefix candidate description)
  if(NOT EXISTS "${candidate}")
    message(FATAL_ERROR "${description} does not exist")
  endif()
  file(REAL_PATH "${candidate}" _real_candidate)
  string(FIND "${_real_candidate}" "${_expected_prefix}/" _prefix_index)
  if(NOT _prefix_index EQUAL 0)
    message(FATAL_ERROR "${description} escaped the moved prefix")
  endif()
endfunction()

function(assert_imported_archive target description output_variable)
  set(_found_archive FALSE)
  foreach(property IMPORTED_LOCATION IMPORTED_LOCATION_NOCONFIG
      IMPORTED_LOCATION_DEBUG IMPORTED_LOCATION_RELEASE
      IMPORTED_LOCATION_RELWITHDEBINFO IMPORTED_LOCATION_MINSIZEREL)
    get_target_property(candidate "${target}" "${property}")
    if(candidate AND NOT candidate MATCHES "-NOTFOUND$")
      assert_under_prefix("${candidate}" "${description} archive")
      set("${output_variable}" "${candidate}" PARENT_SCOPE)
      set(_found_archive TRUE)
    endif()
  endforeach()
  if(NOT _found_archive)
    message(FATAL_ERROR "${target} has no imported archive location")
  endif()
endfunction()

function(assert_target_include_paths target description)
  get_target_property(include_directories "${target}"
    INTERFACE_INCLUDE_DIRECTORIES)
  if(NOT include_directories)
    message(FATAL_ERROR "${target} has no imported public include directories")
  endif()
  foreach(include_directory IN LISTS include_directories)
    if(NOT IS_ABSOLUTE "${include_directory}")
      message(FATAL_ERROR
        "${target} has a non-absolute installed include path: ${include_directory}")
    endif()
    assert_under_prefix("${include_directory}"
      "${description} public include directory")
  endforeach()
endfunction()

assert_under_prefix("${libfuturo_DIR}/libfuturoConfig.cmake"
  "libfuturo package config")
assert_under_prefix("${nesturbator_DIR}/nesturbatorConfig.cmake"
  "Nesturbator package config")
assert_under_prefix("${muhtari_DIR}/muhtariConfig.cmake"
  "Muhtari package config")
assert_imported_archive(libfuturo::libfuturo libfuturo _libfuturo_archive)
assert_imported_archive(nesturbator::nesturbator Nesturbator _nesturbator_archive)
assert_imported_archive(muhtari::muhtari Muhtari _muhtari_archive)
if(LF_HOST_CORE_WAVE)
  if(NOT LF_HOST_DUAL_PROFILE OR LF_HOST_PAL_PROFILE OR
     LF_HOST_EXPERIMENTAL_NES OR
     NOT libfuturo_MUHTARI_API_REVISION STREQUAL "7" OR
     NOT libfuturo_COGMASTER_ENABLED OR
     NOT libfuturo_COGMASTER_TAG STREQUAL "v0.31.0" OR
     NOT libfuturo_COGMASTER_COMMIT STREQUAL
       "4c744bd956cce682c0b96d853e50c04f3868eec6" OR
     NOT TARGET cogmaster::cogmaster OR
     NOT libfuturo_GENEWHIP_ENABLED OR
     NOT libfuturo_GENEWHIP_TAG STREQUAL "v0.6.0" OR
     NOT libfuturo_GENEWHIP_COMMIT STREQUAL
       "c21102c7f8283e53cc4b035b0763aaeb9fcbfb8e" OR
     NOT TARGET Genewhip::core)
    message(FATAL_ERROR
      "core-wave tests require exact colocated Cogmaster and Genewhip providers and exclude experimental NES")
  endif()
  assert_imported_archive(cogmaster::cogmaster Cogmaster _cogmaster_archive)
  assert_imported_archive(Genewhip::core Genewhip _genewhip_archive)
  file(RELATIVE_PATH _cogmaster_archive_relative
    "${_expected_prefix}" "${_cogmaster_archive}")
  file(RELATIVE_PATH _genewhip_archive_relative
    "${_expected_prefix}" "${_genewhip_archive}")
  file(WRITE "${CMAKE_BINARY_DIR}/core-wave-package-resolution.txt"
    "format=libfuturo-core-wave-resolution-v1\n"
    "cogmaster_target=cogmaster::cogmaster\n"
    "cogmaster_tag=${libfuturo_COGMASTER_TAG}\n"
    "cogmaster_commit=${libfuturo_COGMASTER_COMMIT}\n"
    "cogmaster_archive=${_cogmaster_archive_relative}\n"
    "genewhip_target=Genewhip::core\n"
    "genewhip_tag=${libfuturo_GENEWHIP_TAG}\n"
    "genewhip_commit=${libfuturo_GENEWHIP_COMMIT}\n"
    "genewhip_archive=${_genewhip_archive_relative}\n")
endif()
assert_target_include_paths(libfuturo::libfuturo libfuturo)
assert_target_include_paths(nesturbator::nesturbator Nesturbator)
assert_target_include_paths(muhtari::muhtari Muhtari)
assert_under_prefix("${_expected_prefix}/include/libfuturo/libfuturo.h"
  "libfuturo public header")
assert_under_prefix("${_expected_prefix}/include/muhtari.h"
  "Muhtari public header")
if(LF_HOST_DUAL_PROFILE)
  if(NOT TARGET GabbaBoy::core OR NOT libfuturo_GABBABOY_ENABLED OR
     NOT libfuturo_GABBABOY_VERSION STREQUAL "0.5.0" OR
     NOT libfuturo_GABBABOY_SOURCE_REVISION STREQUAL
       "c2a32389046334deaa2b3004b0bf1e2268777510" OR
     NOT GabbaBoy_VERSION STREQUAL "0.5.0" OR
     NOT GabbaBoy_SOURCE_REVISION STREQUAL
       "c2a32389046334deaa2b3004b0bf1e2268777510")
    message(FATAL_ERROR
      "dual-profile host requires the selected GabbaBoy 0.5.0 source pin")
  endif()
  assert_under_prefix("${GabbaBoy_DIR}/GabbaBoyConfig.cmake"
    "GabbaBoy package config")
  assert_imported_archive(GabbaBoy::core GabbaBoy _gabbaboy_archive)
  assert_target_include_paths(GabbaBoy::core GabbaBoy)
  assert_under_prefix("${_expected_prefix}/include/gabbaboy"
    "GabbaBoy public headers")
endif()

get_target_property(_nesturbator_includes nesturbator::nesturbator
  INTERFACE_INCLUDE_DIRECTORIES)
set(_nesturbator_header_found FALSE)
foreach(include_directory IN LISTS _nesturbator_includes)
  if(IS_ABSOLUTE "${include_directory}" AND IS_DIRECTORY "${include_directory}")
    file(GLOB_RECURSE _nesturbator_headers "${include_directory}/*.h")
    if(_nesturbator_headers)
      list(GET _nesturbator_headers 0 _nesturbator_header)
      assert_under_prefix("${_nesturbator_header}" "Nesturbator public header")
      set(_nesturbator_header_found TRUE)
      break()
    endif()
  endif()
endforeach()
if(NOT _nesturbator_header_found)
  message(FATAL_ERROR "installed Nesturbator public header is missing")
endif()

message(STATUS
  "installed_macos_host_packages: libfuturo=relocated Nesturbator=relocated Muhtari=relocated")

file(RELATIVE_PATH _libfuturo_package_relative
  "${_expected_prefix}" "${libfuturo_DIR}")
file(RELATIVE_PATH _nesturbator_package_relative
  "${_expected_prefix}" "${nesturbator_DIR}")
file(RELATIVE_PATH _muhtari_package_relative
  "${_expected_prefix}" "${muhtari_DIR}")
file(WRITE "${CMAKE_BINARY_DIR}/package-resolution.txt"
  "format=libfuturo-host-package-resolution-v1\n"
  "libfuturo=${_libfuturo_package_relative}\n"
  "nesturbator=${_nesturbator_package_relative}\n"
  "muhtari=${_muhtari_package_relative}\n")
if(LF_HOST_DUAL_PROFILE)
  file(RELATIVE_PATH _gabbaboy_package_relative
    "${_expected_prefix}" "${GabbaBoy_DIR}")
  file(APPEND "${CMAKE_BINARY_DIR}/package-resolution.txt"
    "gabbaboy=${_gabbaboy_package_relative}\n")
endif()

find_library(APPKIT_FRAMEWORK AppKit REQUIRED)
find_library(FOUNDATION_FRAMEWORK Foundation REQUIRED)
find_library(QUARTZCORE_FRAMEWORK QuartzCore REQUIRED)
find_library(COREGRAPHICS_FRAMEWORK CoreGraphics REQUIRED)
find_library(UNIFORMTYPEIDENTIFIERS_FRAMEWORK UniformTypeIdentifiers REQUIRED)
find_library(AVFAUDIO_FRAMEWORK AVFAudio REQUIRED)
find_library(IMAGEIO_FRAMEWORK ImageIO REQUIRED)
find_library(AVFOUNDATION_FRAMEWORK AVFoundation REQUIRED)
find_library(COREMEDIA_FRAMEWORK CoreMedia REQUIRED)
find_library(COREVIDEO_FRAMEWORK CoreVideo REQUIRED)
find_library(AUDIOTOOLBOX_FRAMEWORK AudioToolbox REQUIRED)
find_library(APPLICATIONSERVICES_FRAMEWORK ApplicationServices REQUIRED)
find_program(CODESIGN_EXECUTABLE codesign REQUIRED)

if(NOT DEFINED LF_MACOS_HOST_SOURCE_ROOT OR
   LF_MACOS_HOST_SOURCE_ROOT STREQUAL "")
  get_filename_component(LF_MACOS_HOST_SOURCE_ROOT
    "${CMAKE_CURRENT_SOURCE_DIR}/../../src/macos-host" ABSOLUTE)
endif()
include("${LF_MACOS_HOST_SOURCE_ROOT}/CMakeLists.txt")

add_executable(installed_macos_host MACOSX_BUNDLE
  main.m ${LF_MACOS_HOST_PRODUCTION_SOURCES})
if(LF_HOST_PAL_PROFILE)
  target_compile_definitions(installed_macos_host PRIVATE
    LF_HOST_PROFILE_PAL=1)
endif()
set_target_properties(installed_macos_host PROPERTIES
  MACOSX_BUNDLE_GUI_IDENTIFIER org.libfuturo.installed-host
  MACOSX_BUNDLE_BUNDLE_NAME libfuturo
  MACOSX_BUNDLE_SHORT_VERSION_STRING 0.1
  MACOSX_BUNDLE_BUNDLE_VERSION 0.4.0
)
add_custom_command(TARGET installed_macos_host POST_BUILD
  COMMAND "${CODESIGN_EXECUTABLE}" --force --sign -
    "$<TARGET_BUNDLE_DIR:installed_macos_host>"
  COMMENT "Signing the completed host app bundle"
  VERBATIM
)
target_link_libraries(installed_macos_host PRIVATE
  libfuturo::libfuturo
  "${APPKIT_FRAMEWORK}"
  "${FOUNDATION_FRAMEWORK}"
  "${QUARTZCORE_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${UNIFORMTYPEIDENTIFIERS_FRAMEWORK}"
  "${IMAGEIO_FRAMEWORK}"
  "${AVFAUDIO_FRAMEWORK}"
  "${AVFOUNDATION_FRAMEWORK}"
  "${COREMEDIA_FRAMEWORK}"
  "${COREVIDEO_FRAMEWORK}"
  "${AUDIOTOOLBOX_FRAMEWORK}"
)
target_compile_options(installed_macos_host PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)
target_compile_definitions(installed_macos_host PRIVATE
  LF_MACOS_HOST_TESTING=1
  LF_HOST_SESSION_TESTING=1
  LF_HOST_DIAGNOSTICS=1
  LF_AUDIO_OUTPUT_TESTING=1
  ${LF_HOST_BUILD_REVISION_DEFINITION})
if(LF_HOST_CORE_WAVE)
  target_compile_definitions(installed_macos_host PRIVATE LF_HOST_CORE_WAVE=1)
endif()
lf_macos_host_enable_experimental_nes(installed_macos_host)
lf_macos_host_enable_wave2(installed_macos_host)
if(LF_HOST_COLECOLOCO)
  target_sources(installed_macos_host PRIVATE
    LFHostColecoVisionTests.m LFHostVideoProbe.m)
endif()
if(BUILD_TESTING AND LF_HOST_COLECOLOCO)
  foreach(fixture LF_COLECOLOCO_TEST_FIRMWARE LF_COLECOLOCO_TEST_CART)
    if(NOT EXISTS "${${fixture}}")
      message(FATAL_ERROR "${fixture} must point to the generated ColecoVision fixture")
    endif()
  endforeach()
  add_test(NAME colecoloco_player_admission
    COMMAND "$<TARGET_FILE:installed_macos_host>" --test-colecoloco-admission
      "${LF_COLECOLOCO_TEST_FIRMWARE}" "${LF_COLECOLOCO_TEST_CART}")
  set_tests_properties(colecoloco_player_admission PROPERTIES TIMEOUT 20)
endif()
if(LF_HOST_DUAL_PROFILE)
  target_compile_definitions(installed_macos_host PRIVATE
    LF_HOST_DUAL_PROFILE=1)
endif()
target_include_directories(installed_macos_host PRIVATE
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
if(LF_HOST_DUAL_PROFILE)
  target_include_directories(installed_macos_host PRIVATE
    "${MUHTARI_ORACLE_INCLUDE_DIR}")
endif()

if(LF_HOST_PAL_PROFILE)
  set(_lf_product_target libfuturo_pal_player)
  set(_lf_product_bundle_name "LibFuturo PAL")
  set(_lf_product_bundle_identifier org.libfuturo.player.pal)
else()
  set(_lf_product_target libfuturo_player)
  set(_lf_product_bundle_name LibFuturo)
  set(_lf_product_bundle_identifier org.libfuturo.player)
endif()
add_executable(${_lf_product_target} MACOSX_BUNDLE
  ${LF_MACOS_HOST_PRODUCTION_SOURCES})
if(LF_HOST_PAL_PROFILE)
  target_compile_definitions(${_lf_product_target} PRIVATE
    LF_HOST_PROFILE_PAL=1)
endif()
set_target_properties(${_lf_product_target} PROPERTIES
  MACOSX_BUNDLE_GUI_IDENTIFIER ${_lf_product_bundle_identifier}
  MACOSX_BUNDLE_BUNDLE_NAME "${_lf_product_bundle_name}"
  MACOSX_BUNDLE_SHORT_VERSION_STRING 0.4.0
  MACOSX_BUNDLE_BUNDLE_VERSION 0.4.0
)
if(LF_HOST_PAL_PROFILE)
  set_target_properties(${_lf_product_target} PROPERTIES
    OUTPUT_NAME "${_lf_product_bundle_name}")
endif()
lf_macos_host_add_notice_resources(${_lf_product_target}
  "${EXPECTED_INSTALL_PREFIX}")
lf_macos_host_add_signing_target(${_lf_product_target}
  "${EXPECTED_INSTALL_PREFIX}")
target_link_libraries(${_lf_product_target} PRIVATE
  libfuturo::libfuturo
  "${APPKIT_FRAMEWORK}"
  "${FOUNDATION_FRAMEWORK}"
  "${QUARTZCORE_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${UNIFORMTYPEIDENTIFIERS_FRAMEWORK}"
  "${IMAGEIO_FRAMEWORK}"
  "${AVFAUDIO_FRAMEWORK}"
  "${AVFOUNDATION_FRAMEWORK}"
  "${COREMEDIA_FRAMEWORK}"
  "${COREVIDEO_FRAMEWORK}"
  "${AUDIOTOOLBOX_FRAMEWORK}"
)
target_compile_definitions(${_lf_product_target} PRIVATE
  LF_MACOS_HOST_PRODUCT_ENTRY=1
  LF_HOST_DIAGNOSTICS=1
  ${LF_HOST_BUILD_REVISION_DEFINITION})
if(LF_HOST_CORE_WAVE)
  target_compile_definitions(${_lf_product_target} PRIVATE LF_HOST_CORE_WAVE=1)
endif()
lf_macos_host_enable_experimental_nes(${_lf_product_target})
lf_macos_host_enable_wave2(${_lf_product_target})
if(LF_HOST_DUAL_PROFILE)
  target_compile_definitions(${_lf_product_target} PRIVATE
    LF_HOST_DUAL_PROFILE=1)
endif()
target_include_directories(${_lf_product_target} PRIVATE
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_compile_options(${_lf_product_target} PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

add_executable(product_app_supervisor product-app-supervisor.m)
target_link_libraries(product_app_supervisor PRIVATE
  "${APPKIT_FRAMEWORK}"
  "${FOUNDATION_FRAMEWORK}"
  "${APPLICATIONSERVICES_FRAMEWORK}"
)
target_compile_options(product_app_supervisor PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

add_executable(host_tracer
  LFHostTests.m "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}"
  "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}"
  "${LF_MACOS_HOST_CONTENT_READER_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
target_compile_definitions(host_tracer PRIVATE
  LF_HOST_SESSION_TESTING=1 LF_AUDIO_OUTPUT_TESTING=1
  LF_HOST_BATTERY_SAVE_TESTING=1)
if(LF_HOST_CORE_WAVE)
  target_compile_definitions(host_tracer PRIVATE LF_HOST_CORE_WAVE=1)
endif()
lf_macos_host_enable_experimental_nes(host_tracer)
lf_macos_host_enable_wave2(host_tracer)
if(BUILD_TESTING AND LF_HOST_TWENTYSIXHUNDO)
  if(NOT EXISTS "${LF_TWENTYSIXHUNDO_TEST_CART}")
    message(FATAL_ERROR "LF_TWENTYSIXHUNDO_TEST_CART must point to the generated Atari 2600 fixture")
  endif()
  add_test(NAME atari2600_player_admission
    COMMAND "$<TARGET_FILE:host_tracer>" --atari2600-admission
      "${LF_TWENTYSIXHUNDO_TEST_CART}")
  set_tests_properties(atari2600_player_admission PROPERTIES TIMEOUT 20)
endif()
if(LF_HOST_DUAL_PROFILE)
  target_compile_definitions(host_tracer PRIVATE LF_HOST_DUAL_PROFILE=1)
endif()
target_include_directories(host_tracer PRIVATE
  "${MUHTARI_ORACLE_INCLUDE_DIR}"
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(host_tracer PRIVATE
  libfuturo::libfuturo
  "${FOUNDATION_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${AVFAUDIO_FRAMEWORK}"
)
target_compile_options(host_tracer PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

add_executable(host_diagnostics
  LFHostDiagnosticsTests.m
  "${LF_MACOS_HOST_DIAGNOSTICS_SOURCE}"
  "${LF_MACOS_HOST_DIAGNOSTICS_STORE_SOURCE}"
  "${LF_MACOS_HOST_SUPPORT_REPORT_EXPORT_SOURCE}"
  "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}"
  "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}"
  "${LF_MACOS_HOST_CONTENT_READER_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
target_compile_definitions(host_diagnostics PRIVATE
  LF_HOST_DIAGNOSTICS=1 LF_MACOS_HOST_TESTING=1 LF_HOST_SESSION_TESTING=1
  LF_HOST_BATTERY_SAVE_TESTING=1 ${LF_HOST_BUILD_REVISION_DEFINITION})
lf_macos_host_enable_experimental_nes(host_diagnostics)
if(LF_HOST_DUAL_PROFILE)
  target_compile_definitions(host_diagnostics PRIVATE LF_HOST_DUAL_PROFILE=1)
endif()
target_include_directories(host_diagnostics PRIVATE
  "${MUHTARI_ORACLE_INCLUDE_DIR}"
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(host_diagnostics PRIVATE
  libfuturo::libfuturo
  "${FOUNDATION_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${UNIFORMTYPEIDENTIFIERS_FRAMEWORK}"
  "${IMAGEIO_FRAMEWORK}"
  "${AVFAUDIO_FRAMEWORK}"
)
target_compile_options(host_diagnostics PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

add_executable(host_capture
  LFHostCaptureTests.m
  "${LF_MACOS_HOST_CAPTURE_SOURCE}"
  "${LF_MACOS_HOST_CAPTURE_FILES_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}")
target_compile_definitions(host_capture PRIVATE LF_MACOS_HOST_TESTING=1)
target_include_directories(host_capture PRIVATE
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(host_capture PRIVATE
  "${FOUNDATION_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${UNIFORMTYPEIDENTIFIERS_FRAMEWORK}"
  "${IMAGEIO_FRAMEWORK}")
target_compile_options(host_capture PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)

add_executable(host_video_writer
  LFHostVideoWriterTests.m
  LFHostVideoProbe.m
  "${LF_MACOS_HOST_VIDEO_WRITER_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}")
target_compile_definitions(host_video_writer PRIVATE LF_MACOS_HOST_TESTING=1)
target_include_directories(host_video_writer PRIVATE
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(host_video_writer PRIVATE
  "${FOUNDATION_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${AVFOUNDATION_FRAMEWORK}"
  "${COREMEDIA_FRAMEWORK}"
  "${COREVIDEO_FRAMEWORK}"
  "${AUDIOTOOLBOX_FRAMEWORK}")
target_compile_options(host_video_writer PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)

add_executable(host_video_recorder
  LFHostVideoRecorderTests.m
  LFHostVideoProbe.m
  "${LF_MACOS_HOST_VIDEO_RECORDER_SOURCE}"
  "${LF_MACOS_HOST_VIDEO_WRITER_SOURCE}"
  "${LF_MACOS_HOST_CAPTURE_FILES_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}")
target_compile_definitions(host_video_recorder PRIVATE
  LF_MACOS_HOST_TESTING=1)
target_include_directories(host_video_recorder PRIVATE
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(host_video_recorder PRIVATE
  "${FOUNDATION_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${AVFOUNDATION_FRAMEWORK}"
  "${COREMEDIA_FRAMEWORK}"
  "${COREVIDEO_FRAMEWORK}"
  "${AUDIOTOOLBOX_FRAMEWORK}")
target_compile_options(host_video_recorder PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)

add_executable(video_media_probe
  video_media_probe.m
  LFHostVideoProbe.m
  "${LF_MACOS_HOST_VIDEO_WRITER_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}")
target_compile_definitions(video_media_probe PRIVATE LF_MACOS_HOST_TESTING=1)
target_include_directories(video_media_probe PRIVATE
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(video_media_probe PRIVATE
  "${FOUNDATION_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${AVFOUNDATION_FRAMEWORK}"
  "${COREMEDIA_FRAMEWORK}"
  "${COREVIDEO_FRAMEWORK}"
  "${AUDIOTOOLBOX_FRAMEWORK}")
target_compile_options(video_media_probe PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)

if(LF_HOST_PAL_PROFILE)
  add_executable(host_audio_pal LFHostAudioTests.m
    "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
    "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
  target_compile_definitions(host_audio_pal PRIVATE
    LF_AUDIO_OUTPUT_TESTING=1 LF_HOST_PROFILE_PAL=1)
  target_link_libraries(host_audio_pal PRIVATE
    "${FOUNDATION_FRAMEWORK}"
    "${AVFAUDIO_FRAMEWORK}")
  target_include_directories(host_audio_pal PRIVATE
    "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}")
  target_compile_options(host_audio_pal PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)

  add_executable(host_pal_session
    LFHostTests.m "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}"
    "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}"
    "${LF_MACOS_HOST_CONTENT_READER_SOURCE}"
    "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
    "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
    "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
  target_compile_definitions(host_pal_session PRIVATE
    LF_HOST_SESSION_TESTING=1 LF_HOST_PROFILE_PAL=1)
  target_include_directories(host_pal_session PRIVATE
    "${MUHTARI_ORACLE_INCLUDE_DIR}"
    "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}")
  target_link_libraries(host_pal_session PRIVATE
    libfuturo::libfuturo
    "${FOUNDATION_FRAMEWORK}"
    "${COREGRAPHICS_FRAMEWORK}"
    "${AVFAUDIO_FRAMEWORK}")
  target_compile_options(host_pal_session PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)

  add_executable(host_pal_timing LFHostTimingTests.m
    "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}"
    "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}"
    "${LF_MACOS_HOST_CONTENT_READER_SOURCE}"
    "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
    "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
    "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
  target_compile_definitions(host_pal_timing PRIVATE
    LF_HOST_SESSION_TESTING=1 LF_AUDIO_OUTPUT_TESTING=1
    LF_HOST_PROFILE_PAL=1)
  target_include_directories(host_pal_timing PRIVATE
    "${MUHTARI_ORACLE_INCLUDE_DIR}"
    "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}")
  target_link_libraries(host_pal_timing PRIVATE
    libfuturo::libfuturo
    "${APPKIT_FRAMEWORK}"
    "${FOUNDATION_FRAMEWORK}"
    "${COREGRAPHICS_FRAMEWORK}"
    "${AVFAUDIO_FRAMEWORK}")
  target_compile_options(host_pal_timing PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)

  add_executable(host_pal_controls LFInputTests.m
    "${LF_MACOS_HOST_INPUT_STATE_SOURCE}")
  target_compile_definitions(host_pal_controls PRIVATE
    LF_HOST_PROFILE_PAL=1)
  target_include_directories(host_pal_controls PRIVATE
    "${EXPECTED_INSTALL_PREFIX}/include"
    "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}")
  target_link_libraries(host_pal_controls PRIVATE
    "${APPKIT_FRAMEWORK}"
    "${FOUNDATION_FRAMEWORK}")
  target_compile_options(host_pal_controls PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)
endif()

add_executable(host_content LFContentTests.m
  "${LF_MACOS_HOST_CONTENT_READER_SOURCE}")
target_compile_definitions(host_content PRIVATE LF_CONTENT_READER_TESTING=1)
target_link_libraries(host_content PRIVATE "${FOUNDATION_FRAMEWORK}")
target_include_directories(host_content PRIVATE
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_compile_options(host_content PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

add_executable(host_input LFInputTests.m
  "${LF_MACOS_HOST_INPUT_STATE_SOURCE}")
target_link_libraries(host_input PRIVATE
  "${APPKIT_FRAMEWORK}"
  "${FOUNDATION_FRAMEWORK}"
)
target_include_directories(host_input PRIVATE
  "${EXPECTED_INSTALL_PREFIX}/include"
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_compile_options(host_input PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

if(LF_HOST_DUAL_PROFILE)
  add_executable(host_dmg_input
    LFHostInputTests.m "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}"
    "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}"
    "${MUHTARI_ORACLE_INCLUDE_DIR}/gabbaboy_fixture.h"
    "${MUHTARI_ORACLE_INCLUDE_DIR}/gabbaboy_oracle.h"
    "${LF_MACOS_HOST_CONTENT_READER_SOURCE}"
    "${LF_MACOS_HOST_INPUT_STATE_SOURCE}"
    "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
    "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
    "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
  target_compile_definitions(host_dmg_input PRIVATE
    LF_HOST_SESSION_TESTING=1 LF_HOST_DUAL_PROFILE=1)
  target_include_directories(host_dmg_input PRIVATE
    "${MUHTARI_ORACLE_INCLUDE_DIR}"
    "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}")
  target_link_libraries(host_dmg_input PRIVATE
    libfuturo::libfuturo
    "${APPKIT_FRAMEWORK}"
    "${FOUNDATION_FRAMEWORK}"
    "${COREGRAPHICS_FRAMEWORK}"
    "${AVFAUDIO_FRAMEWORK}")
  target_compile_options(host_dmg_input PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)
endif()

add_executable(host_input_session
  LFHostInputTests.m "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}"
  "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}"
  "${MUHTARI_ORACLE_INCLUDE_DIR}/muhtari_select_fixture.h"
  "${MUHTARI_ORACLE_INCLUDE_DIR}/muhtari_select_oracle.h"
  "${MUHTARI_ORACLE_INCLUDE_DIR}/muhtari_two_button_fixture.h"
  "${LF_MACOS_HOST_CONTENT_READER_SOURCE}"
  "${LF_MACOS_HOST_INPUT_STATE_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
target_compile_definitions(host_input_session PRIVATE LF_HOST_SESSION_TESTING=1)
lf_macos_host_enable_experimental_nes(host_input_session)
lf_macos_host_enable_wave2(host_input_session)
if(LF_HOST_DUAL_PROFILE)
  target_compile_definitions(host_input_session PRIVATE LF_HOST_DUAL_PROFILE=1)
endif()
target_include_directories(host_input_session PRIVATE
  "${MUHTARI_ORACLE_INCLUDE_DIR}"
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(host_input_session PRIVATE
  libfuturo::libfuturo
  "${APPKIT_FRAMEWORK}"
  "${FOUNDATION_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${AVFAUDIO_FRAMEWORK}"
)
target_compile_options(host_input_session PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

add_executable(host_timing LFHostTimingTests.m
  "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}"
  "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}"
  "${LF_MACOS_HOST_CONTENT_READER_SOURCE}")
target_compile_definitions(host_timing PRIVATE LF_HOST_SESSION_TESTING=1)
target_compile_definitions(host_timing PRIVATE LF_AUDIO_OUTPUT_TESTING=1)
lf_macos_host_enable_experimental_nes(host_timing)
target_sources(host_timing PRIVATE "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
target_include_directories(host_timing PRIVATE
  "${MUHTARI_ORACLE_INCLUDE_DIR}"
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(host_timing PRIVATE
  libfuturo::libfuturo
  "${APPKIT_FRAMEWORK}"
  "${FOUNDATION_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${AVFAUDIO_FRAMEWORK}"
)
target_compile_options(host_timing PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

add_executable(host_display
  LFDisplayTests.m "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}"
  "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}"
  "${LF_MACOS_HOST_CONTENT_READER_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
target_compile_definitions(host_display PRIVATE LF_HOST_SESSION_TESTING=1)
lf_macos_host_enable_experimental_nes(host_display)
if(LF_HOST_DUAL_PROFILE)
  target_compile_definitions(host_display PRIVATE LF_HOST_DUAL_PROFILE=1)
endif()
if(LF_HOST_PAL_PROFILE)
  target_compile_definitions(host_display PRIVATE LF_HOST_PROFILE_PAL=1)
endif()
target_include_directories(host_display PRIVATE
  "${MUHTARI_ORACLE_INCLUDE_DIR}"
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_link_libraries(host_display PRIVATE
  libfuturo::libfuturo
  "${FOUNDATION_FRAMEWORK}"
  "${COREGRAPHICS_FRAMEWORK}"
  "${QUARTZCORE_FRAMEWORK}"
  "${AVFAUDIO_FRAMEWORK}"
)
target_compile_options(host_display PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

add_executable(host_audio LFHostAudioTests.m
  "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")
target_compile_definitions(host_audio PRIVATE LF_AUDIO_OUTPUT_TESTING=1)
target_link_libraries(host_audio PRIVATE
  "${FOUNDATION_FRAMEWORK}"
  "${AVFAUDIO_FRAMEWORK}"
)
target_include_directories(host_audio PRIVATE
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_compile_options(host_audio PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

add_executable(native_smoke_supervisor
  native-smoke-supervisor.m native-smoke-protocol.c)
target_link_libraries(native_smoke_supervisor PRIVATE
  "${APPKIT_FRAMEWORK}"
  "${FOUNDATION_FRAMEWORK}"
)

add_executable(host_dmg_battery_save
  LFHostBatterySaveTests.m "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}")
target_compile_definitions(host_dmg_battery_save PRIVATE
  LF_HOST_BATTERY_SAVE_TESTING=1)
target_link_libraries(host_dmg_battery_save PRIVATE "${FOUNDATION_FRAMEWORK}")
target_include_directories(host_dmg_battery_save PRIVATE
  "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}"
  "${CMAKE_CURRENT_SOURCE_DIR}")
target_compile_options(host_dmg_battery_save PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)
target_compile_options(native_smoke_supervisor PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>
)

# This control target compiles the same protocol implementation used by the
# supervisor and deliberately links no AppKit or Foundation frameworks.
add_executable(native_smoke_protocol_controls
  test-native-smoke-protocol.c native-smoke-protocol.c)
target_compile_options(native_smoke_protocol_controls PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
)

if(BUILD_TESTING)
  if(NOT DEFINED LF_MACOS_HOST_PROJECT_ROOT OR
     LF_MACOS_HOST_PROJECT_ROOT STREQUAL "")
    get_filename_component(LF_MACOS_HOST_PROJECT_ROOT
      "${CMAKE_CURRENT_SOURCE_DIR}/../.." ABSOLUTE)
  endif()
  add_test(NAME product_documentation
    COMMAND /bin/bash
      "${LF_MACOS_HOST_PROJECT_ROOT}/scripts/check-macos-player.sh" --docs
  )
  set(_lf_checkout_root_arg)
  if(DEFINED LF_MACOS_HOST_FORBIDDEN_CHECKOUT_ROOT AND
     NOT LF_MACOS_HOST_FORBIDDEN_CHECKOUT_ROOT STREQUAL "")
    list(APPEND _lf_checkout_root_arg
      --checkout-root "${LF_MACOS_HOST_FORBIDDEN_CHECKOUT_ROOT}")
  endif()
  if(LF_HOST_PAL_PROFILE)
    add_test(NAME pal_product_launch_smoke
      COMMAND "$<TARGET_FILE:product_app_supervisor>"
        --profile pal
        "$<TARGET_BUNDLE_DIR:libfuturo_pal_player>"
    )
    add_test(NAME pal_product_bundle_boundary
      COMMAND "${Python3_EXECUTABLE}"
        "${CMAKE_CURRENT_SOURCE_DIR}/check-product-boundary.py"
        --profile pal
        --bundle "$<TARGET_BUNDLE_DIR:libfuturo_pal_player>"
        --compile-commands "${CMAKE_BINARY_DIR}/compile_commands.json"
        ${_lf_checkout_root_arg}
        --controls
        --supervisor "$<TARGET_FILE:product_app_supervisor>"
        --product-executable "$<TARGET_FILE:libfuturo_pal_player>"
    )
    set_tests_properties(pal_product_launch_smoke PROPERTIES
      TIMEOUT 45
      RESOURCE_LOCK native_app
    )
    set_tests_properties(pal_product_bundle_boundary PROPERTIES
      TIMEOUT 90
      RESOURCE_LOCK native_app
    )
  else()
    add_test(NAME product_launch_smoke
      COMMAND "$<TARGET_FILE:product_app_supervisor>"
        "$<TARGET_BUNDLE_DIR:libfuturo_player>"
    )
    add_test(NAME product_bundle_boundary
      COMMAND "${Python3_EXECUTABLE}"
        "${CMAKE_CURRENT_SOURCE_DIR}/check-product-boundary.py"
        --profile "${LF_HOST_PRODUCT_CHECK_PROFILE}"
        --bundle "$<TARGET_BUNDLE_DIR:libfuturo_player>"
        --compile-commands "${CMAKE_BINARY_DIR}/compile_commands.json"
        ${_lf_checkout_root_arg}
    )
    add_test(NAME product_bundle_boundary_controls
      COMMAND "${Python3_EXECUTABLE}"
        "${CMAKE_CURRENT_SOURCE_DIR}/check-product-boundary.py"
        --profile "${LF_HOST_PRODUCT_CHECK_PROFILE}"
        --bundle "$<TARGET_BUNDLE_DIR:libfuturo_player>"
        --compile-commands "${CMAKE_BINARY_DIR}/compile_commands.json"
        ${_lf_checkout_root_arg}
        --controls
        --supervisor "$<TARGET_FILE:product_app_supervisor>"
        --product-executable "$<TARGET_FILE:libfuturo_player>"
    )
    set_tests_properties(product_launch_smoke PROPERTIES
      TIMEOUT 45
      RESOURCE_LOCK native_app
    )
    set_tests_properties(product_bundle_boundary_controls PROPERTIES
      TIMEOUT 90
      RESOURCE_LOCK native_app
    )
  endif()

  add_test(NAME diagnostics_evidence_contract
    COMMAND "${Python3_EXECUTABLE}" -B
      "${CMAKE_CURRENT_SOURCE_DIR}/test_diagnostics_evidence.py"
  )
  set_tests_properties(diagnostics_evidence_contract PROPERTIES
    TIMEOUT 60
  )

  if(LF_HOST_EXPERIMENTAL_NES)
    add_test(NAME replay_evidence_contract
      COMMAND "${Python3_EXECUTABLE}" -B
        "${CMAKE_CURRENT_SOURCE_DIR}/test_replay_evidence.py"
    )
    add_test(NAME experimental_nes_installer_controls
      COMMAND /bin/bash
        "${CMAKE_CURRENT_SOURCE_DIR}/test-local-player-installer.sh"
        "$<TARGET_BUNDLE_DIR:libfuturo_player>"
    )
    set_tests_properties(experimental_nes_installer_controls PROPERTIES
      TIMEOUT 60
    )
  endif()

  add_test(NAME host_tracer
    COMMAND "$<TARGET_FILE:host_tracer>" "${MUHTARI_FIXTURE_PATH}"
  )

  add_test(NAME host_diagnostics COMMAND "$<TARGET_FILE:host_diagnostics>")
  set_tests_properties(host_diagnostics PROPERTIES
    PASS_REGULAR_EXPRESSION "result=pass"
    TIMEOUT 30)

  add_test(NAME host_capture COMMAND "$<TARGET_FILE:host_capture>")
  set_tests_properties(host_capture PROPERTIES
    PASS_REGULAR_EXPRESSION "result=pass"
    TIMEOUT 30)

  add_test(NAME host_video_writer COMMAND "$<TARGET_FILE:host_video_writer>")
  set_tests_properties(host_video_writer PROPERTIES
    PASS_REGULAR_EXPRESSION "result=pass"
    TIMEOUT 60)

  add_test(NAME host_video_recorder
    COMMAND "$<TARGET_FILE:host_video_recorder>")
  set_tests_properties(host_video_recorder PROPERTIES
    PASS_REGULAR_EXPRESSION "result=pass"
    TIMEOUT 300)

  add_test(NAME host_video_staging_private
    COMMAND "$<TARGET_FILE:host_video_recorder>" --staging-private)
  set_tests_properties(host_video_staging_private PROPERTIES
    PASS_REGULAR_EXPRESSION "result=pass"
    TIMEOUT 60)

  add_test(NAME video_media_probe
    COMMAND "$<TARGET_FILE:video_media_probe>" --self-test)
  set_tests_properties(video_media_probe PROPERTIES
    PASS_REGULAR_EXPRESSION "video_media_probe: self-test result=pass"
    TIMEOUT 60)

  add_test(NAME host_dmg_battery_save
    COMMAND "$<TARGET_FILE:host_dmg_battery_save>")
  set_tests_properties(host_dmg_battery_save PROPERTIES
    PASS_REGULAR_EXPRESSION
      "host_dmg_battery_save: version=1 profile,configuration,rom,media=checked extent=8192 roundtrip=pass rom-key=distinct malformed=11-preserved stale=preserved fifo=refused post-rename-readback=rollback-preserved write-failure=pre-rename-preserved missing=default result=pass"
    TIMEOUT 15)

  if(LF_HOST_CORE_WAVE)
    add_test(NAME host_core_wave_save_store
      COMMAND "$<TARGET_FILE:host_dmg_battery_save>" --core-wave)
    set_tests_properties(host_core_wave_save_store PROPERTIES TIMEOUT 30)
  endif()

  if(LF_HOST_DUAL_PROFILE)
    if(NOT LF_HOST_EXPERIMENTAL_NES)
      add_test(NAME host_regular_nes_admission
        COMMAND "$<TARGET_FILE:host_tracer>" --regular-nes-admission)
      set_tests_properties(host_regular_nes_admission PROPERTIES
        PASS_REGULAR_EXPRESSION
          "host_regular_nes_admission: unsupported-extension=refused reader-calls=0 result=pass"
        TIMEOUT 30)
    endif()
    add_test(NAME host_dmg_battery_session
      COMMAND "$<TARGET_FILE:host_tracer>" --dmg-battery-session
        "${DMG_FIXTURE_PATH}")
    set_tests_properties(host_dmg_battery_session PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_dmg_battery_session: import-before-advance=pass export-before-destroy=pass extent=8192 readback=pass refusal=default,no-import,one-warning result=pass"
      TIMEOUT 30)
    add_test(NAME host_dmg_session
      COMMAND "$<TARGET_FILE:host_tracer>" --dmg-session
        "${DMG_FIXTURE_PATH}" "${DMG_STOP_FIXTURE_PATH}"
        "${DMG_CGB_ONLY_FIXTURE_PATH}" "${MUHTARI_FIXTURE_PATH}"
        "${DMG_AUDIO_FIXTURE_PATH}")
    set_tests_properties(host_dmg_session PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_dmg_session: profiles=muhtari-ntsc-v1,gabbaboy-dmg-v1 a78=pass battery=pass dmg=pass extension=pass stop=pass cgb=pass malformed=pass metadata=channels,odd-samples-rejected result=pass"
      TIMEOUT 45)
    add_test(NAME host_dmg_audio COMMAND "$<TARGET_FILE:host_audio>" --dmg)
    set_tests_properties(host_dmg_audio PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_dmg_audio: capacity=1608 scalar frames=804 channels=2 graph=s16-interleaved-stereo,float32-planar-stereo-48000 signed=boundaries,independent zero=noop malformed=odd,oversized rejected mute=stereo-silent,restored pool=capacity5,drop-newest,drained result=pass"
      TIMEOUT 30)
    if(LF_HOST_CORE_WAVE)
      add_test(NAME host_sms_admission
        COMMAND "$<TARGET_FILE:host_tracer>" --sms-admission
          "${DMG_FIXTURE_PATH}")
      set_tests_properties(host_sms_admission PROPERTIES
        TIMEOUT 30)
      add_test(NAME host_core_wave_open_request
        COMMAND "$<TARGET_FILE:installed_macos_host>"
          --test-core-wave-open-request)
      set_tests_properties(host_core_wave_open_request PROPERTIES
        TIMEOUT 15)
      add_test(NAME host_core_wave_input
        COMMAND "$<TARGET_FILE:host_tracer>" --core-wave-input)
      set_tests_properties(host_core_wave_input PROPERTIES TIMEOUT 60)
      add_test(NAME host_core_wave_presentation
        COMMAND "$<TARGET_FILE:host_tracer>" --core-wave-presentation)
      set_tests_properties(host_core_wave_presentation PROPERTIES TIMEOUT 60)
      add_test(NAME host_core_wave_save_restart
        COMMAND "$<TARGET_FILE:host_tracer>" --core-wave-save-restart
          "${_cogmaster_gg_eeprom_fixture}"
          "${_cogmaster_sms_battery_fixture}")
      set_tests_properties(host_core_wave_save_restart PROPERTIES TIMEOUT 120)
    endif()
  endif()

  if(LF_HOST_PAL_PROFILE)
    add_test(NAME host_pal_session
      COMMAND "$<TARGET_FILE:host_pal_session>" "${MUHTARI_FIXTURE_PATH}")
    set_tests_properties(host_pal_session PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_pal_session: profile=muhtari-pal-v1 configuration=muhtari-pal-joystick-default geometry=320x292 cadence=3546894/71051 lifecycle=cleanup-once,reopen=pass input=0xF1F1 unsupported=filtered result=pass"
      TIMEOUT 30)
    add_test(NAME host_pal_timing
      COMMAND "$<TARGET_FILE:host_pal_timing>" "${MUHTARI_FIXTURE_PATH}")
    set_tests_properties(host_pal_timing PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_pal_timing: cadence=3546894/71051 boundary=minus-one,equal,plus-one overdue=skip rational=exact steady-failure=cleanup-once stale=none result=pass"
      TIMEOUT 30)
  endif()
  set_tests_properties(host_tracer PROPERTIES
    PASS_REGULAR_EXPRESSION
      "host_tracer: profile=muhtari-ntsc-v1 startup=partial steady=pass pcm=pass immutable=pass capacity=801 serialized=pass overlap=pass ownership=pass destroy=once result=pass"
    TIMEOUT 15
  )

  add_test(NAME host_content COMMAND "$<TARGET_FILE:host_content>")
  set_tests_properties(host_content PROPERTIES
    PASS_REGULAR_EXPRESSION
      "host_content: sizes=empty,1,max-minus-one,max,max-plus-one nonregular=directory,fifo unreadable=pass truncation=pass growth=pass allocation=pass eintr=pass cleanup=pass result=pass"
    TIMEOUT 15
  )

  if(LF_HOST_EXPERIMENTAL_NES)
    set(_lf_nes_fixture_emitter
      "${CMAKE_BINARY_DIR}/nesturbator-fixture-emitter/nesturbator_package_consumer")
    add_test(NAME host_nes_admission
      COMMAND "$<TARGET_FILE:host_content>" --nes-admission)
    set_tests_properties(host_nes_admission PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_nes_admission: byte-boundary=67108863,67108864,67108865 oversize=preallocation,preread result=pass"
      TIMEOUT 120)

    add_test(NAME host_nes_session
      COMMAND "$<TARGET_FILE:host_tracer>" --nes-session
        "${_lf_nes_fixture_emitter}")
    set_tests_properties(host_nes_session PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_nes_session: profile=nesturbator-ntsc-v1 core-build=nesturbator-4053e59bc654997383844dc7b9de39436123d7bb first-frame=public-api-oracle rgb24=matched pcm=mono-s16-48000 samples=[0-9]+/799 neutral=ba3100 steady=observed mutation=rejected-before-create result=pass"
      TIMEOUT 30)

    add_test(NAME host_nes_display
      COMMAND "$<TARGET_FILE:host_display>" --nes-display)
    set_tests_properties(host_nes_display PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_nes_display: rgb24=padded-asymmetric literal=opaque geometry=fit malformed=extent,stride,overflow-rejected result=pass"
      TIMEOUT 30)

    add_test(NAME host_nes_timing
      COMMAND "$<TARGET_FILE:host_timing>" --nes-timing)
    set_tests_properties(host_nes_timing PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_nes_timing: core-cadence=0/0 host-rate=60/1 deadlines=1..120,long-ordinal drift=none rounding=ceil bounded result=pass"
      TIMEOUT 30)

    add_test(NAME host_nes_audio COMMAND "$<TARGET_FILE:host_audio>" --nes)
    set_tests_properties(host_nes_audio PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_nes_audio_clock: simulated-seconds=180 input=alternating-798,799 output=800-per-interval signal=ramp queue-drift=0 gaps=0 result=pass"
      TIMEOUT 30)

    add_test(NAME host_nes_input
      COMMAND "$<TARGET_FILE:host_input_session>" --nes-input
        "${_lf_nes_fixture_emitter}")
    set_tests_properties(host_nes_input PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_nes_input: controls=z,x,return,arrows,shift repeated=pass simultaneous=pass release=pass focus-loss=app,view installed-session=pass deterministic-input-order=24 result=pass"
      TIMEOUT 45)
  endif()

  add_test(NAME host_input COMMAND "$<TARGET_FILE:host_input>")
  set_tests_properties(host_input PROPERTIES
    PASS_REGULAR_EXPRESSION
      "host_input: mappings=12 layout=letters-and-US-position aliases=independent unmapped=consumed repeats=pass focus=first-responder,window,app lost result=pass"
    TIMEOUT 15
  )

  if(LF_HOST_CORE_WAVE)
    add_test(NAME host_core_wave_keyboard
      COMMAND "$<TARGET_FILE:host_input>" --core-wave)
    set_tests_properties(host_core_wave_keyboard PROPERTIES
      TIMEOUT 15)
    add_test(NAME native_core_wave_admission
      COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-core-wave.sh"
        "$<TARGET_BUNDLE_DIR:installed_macos_host>"
        "$<TARGET_FILE:host_tracer>"
        "$<TARGET_FILE:native_smoke_supervisor>"
        "${CMAKE_BINARY_DIR}/native-core-wave-evidence")
    # The journey has its own 90-second monotonic deadline; allow startup and
    # bounded cleanup without making this a long-running UI test.
    # Without a foreground launch the journey depends on whether macOS lets the
    # app activate over whatever else is frontmost.
    set_tests_properties(native_core_wave_admission PROPERTIES
      ENVIRONMENT LF_PHASE28_FOREGROUND=1
      TIMEOUT 150
      RESOURCE_LOCK native_app)
  endif()

  if(LF_HOST_DUAL_PROFILE)
    add_test(NAME host_dmg_input_controls
      COMMAND "$<TARGET_FILE:host_input>" --dmg)
    set_tests_properties(host_dmg_input_controls PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_dmg_input_controls: buttons=arrows,z,x,return,shift shift=both-independent repeat=pass release=pass command-combo=inert focus-loss=pass transition-clear=pass result=pass"
      TIMEOUT 15)
    add_test(NAME host_dmg_input
      COMMAND "$<TARGET_FILE:host_dmg_input>" --dmg-input)
    set_tests_properties(host_dmg_input PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_dmg_input: buttons=8 guest=pass release=pass shift=both-independent focus-loss=pass fixture=generated result=pass"
      TIMEOUT 45)
  endif()

  if(NOT LF_HOST_PAL_PROFILE)
    add_test(NAME host_input_session
      COMMAND "$<TARGET_FILE:host_input_session>" "${MUHTARI_FIXTURE_PATH}"
    )
    # The executable checks one sample per advance. Frame delivery may coalesce.
    set_tests_properties(host_input_session PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_input_session: expected-steps=20 samples=[1-9][0-9]* delivered-frames=20 native=11 reset=keyboard,menu-pulse,one-frame-release=pass release=pass both=pass mixed=pass held=pass later-change=pass queue-barrier=pass focus-loss=pass call-order=pass main-sentinel=2 pcm=valid coalescing=allowed two-button-pin-session=16 keys=x,space,g,f releases=pass select-pulse=pass result=pass"
      TIMEOUT 20
    )
  endif()
  if(LF_HOST_PAL_PROFILE)
    add_test(NAME host_pal_controls COMMAND "$<TARGET_FILE:host_pal_controls>")
    set_tests_properties(host_pal_controls PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_pal_controls: mask=0xF1F1 directions=pass button1=pass button2=blocked reset=blocked focus-loss=pass result=pass"
      TIMEOUT 15)
  endif()

  add_test(NAME host_timing
    COMMAND "$<TARGET_FILE:host_timing>" "${MUHTARI_FIXTURE_PATH}"
  )
  set_tests_properties(host_timing PROPERTIES
    PASS_REGULAR_EXPRESSION
      "host_timing: startup=immediate samples=54 boundary=minus-one,equal,plus-one rational=long-ordinal overload=skip duplicate=single max-inflight=1 sentinel=pass prestop=pass reserved-stop=pass duplicate-stop=pass destroy=once overflow=checked catchup-control=detected wrong-order-control=detected stale-callbacks=filtered audio-close=reserved,disarm,owner-drain,player-stop,engine-stop,quiescent audio-mute=preopen,active,shutdown,post-stop-ignored owner-queue=pass guest=continued pcm=valid muted-advances=3 unmuted-advances=2 deadlines=1-4 stop-controls=detected result=pass"
    TIMEOUT 20
  )

  # Supervised screenshot journeys: disabled-before-frame, save through the
  # Command-Shift-S key equivalent and the menu action, paused save, clipboard
  # copy with no file write, and an unwritable destination. Each journey
  # launches the installed bundle through the exact LaunchServices supervisor.
  add_test(NAME native_screenshot
    COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-screenshot.sh"
      "$<TARGET_BUNDLE_DIR:installed_macos_host>"
      "${MUHTARI_FIXTURE_PATH}"
      "$<TARGET_FILE:native_smoke_supervisor>"
  )
  set_tests_properties(native_screenshot PROPERTIES
    PASS_REGULAR_EXPRESSION "native_screenshot: result=pass"
    TIMEOUT 240
    RESOURCE_LOCK native_app
  )

  # Supervised video-recording journeys: two start/stop cycles, pause, limits,
  # and failure feedback through the Game menu, verified by the independent
  # decoder probe. Each journey launches the installed bundle through the exact
  # LaunchServices supervisor. Fifteen of seventeen journeys open the DMG audio
  # fixture, which only exists in a dual-profile build, so a single-profile
  # suite must not register this test.
  if(LF_HOST_DUAL_PROFILE)
    add_test(NAME native_video_recording
      COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-video-recording.sh"
        "$<TARGET_BUNDLE_DIR:installed_macos_host>"
        "${MUHTARI_FIXTURE_PATH}"
        "${DMG_AUDIO_FIXTURE_PATH}"
        "$<TARGET_FILE:native_smoke_supervisor>"
        "$<TARGET_FILE:video_media_probe>"
    )
    set_tests_properties(native_video_recording PROPERTIES
      PASS_REGULAR_EXPRESSION "native_video: result=pass"
      TIMEOUT 300
      RESOURCE_LOCK native_app
    )
  endif()

  add_test(NAME host_display
    COMMAND "$<TARGET_FILE:host_display>" "${MUHTARI_FIXTURE_PATH}"
  )
  if(LF_HOST_DUAL_PROFILE)
    add_test(NAME host_dmg_display
      COMMAND "$<TARGET_FILE:host_display>" --dmg-display
        "${DMG_FIXTURE_PATH}")
    set_tests_properties(host_dmg_display PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_dmg_display: actual-profile=pass literal=pass geometry=wide,tall-scale1,2 letterbox=black nearest=pass raw-control=detected result=pass"
      TIMEOUT 45)
  endif()
  if(LF_HOST_PAL_PROFILE)
    set_tests_properties(host_display PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_display: profile=muhtari-pal-v1 rows=0,146,291 surface=rgba8 capture=layer-scale1,2 geometry=320x292 raw-control=detected truncation-control=detected result=pass"
      TIMEOUT 30
    )
  else()
    set_tests_properties(host_display PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_display: indices=13 channels=RGBA8 alpha=opaque raw=unchanged startup=partial capture=layer-scale1,2 geometry=fit,letterbox,nonmultiple,downscale,nearest mailbox=latest,one-invalidation raw-control=detected rgb-control=detected result=pass"
      TIMEOUT 30
    )
  endif()

  if(LF_HOST_PAL_PROFILE)
    add_test(NAME host_audio_pal COMMAND "$<TARGET_FILE:host_audio_pal>")
    set_tests_properties(host_audio_pal PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_audio: pool=capacity5 frames=54,961,962 bounds=checked drop=newest tokens=duplicate,stale rejected retirement=concurrent lock-free=10/10 graph=s16-core-input,float32-mono-48000"
      TIMEOUT 30
    )
  else()
    add_test(NAME host_audio COMMAND "$<TARGET_FILE:host_audio>")
    set_tests_properties(host_audio PROPERTIES
      PASS_REGULAR_EXPRESSION
        "host_audio: pool=capacity5 frames=54,800,801 bounds=checked drop=newest tokens=duplicate,stale rejected retirement=concurrent lock-free=10/10 graph=s16-core-input,float32-mono-48000 blocks=54,800,801 order=pass mute-output=silent,restored-source restore-transition=bounded,stable-after=[0-2]-of-3-blocks duplicate=stable completion=retired callback=pool-only close=lease-drained forbidden-controls=guest,player-stop-rejected result=pass"
      TIMEOUT 30
    )
  endif()

  # Launch a fresh bundle instance through LaunchServices and retain its exact
  # NSRunningApplication for normal and forced termination.
  if(LF_HOST_PAL_PROFILE)
    add_test(NAME host_pal_view
      COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-smoke.sh"
        "$<TARGET_BUNDLE_DIR:installed_macos_host>"
        "${MUHTARI_FIXTURE_PATH}"
        "$<TARGET_FILE:native_smoke_supervisor>"
        pal
    )
    set_tests_properties(host_pal_view PROPERTIES
      PASS_REGULAR_EXPRESSION
        "profile=muhtari-pal-v1 native-window=pass presentation=320x292 close=pass result=pass"
      TIMEOUT 120
    )
  else()
    add_test(NAME native_window_smoke
      COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-smoke.sh"
        "$<TARGET_BUNDLE_DIR:installed_macos_host>"
        "${MUHTARI_FIXTURE_PATH}"
        "$<TARGET_FILE:native_smoke_supervisor>"
    )
    set_tests_properties(native_window_smoke PROPERTIES
      # Inner bounds are 30 s for LaunchServices, 20 s for the result, and 14 s
      # for cleanup (two 2 s acknowledgement waits and two 5 s termination waits).
      # Keep 56 s beyond that 64 s sum for setup, scheduling, and process teardown.
      TIMEOUT 120
    )
    if(LF_HOST_DUAL_PROFILE)
      add_test(NAME native_profile_player
        COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-smoke.sh"
          "$<TARGET_BUNDLE_DIR:installed_macos_host>"
          "${MUHTARI_FIXTURE_PATH}"
          "$<TARGET_FILE:native_smoke_supervisor>"
          profile-player "${DMG_FIXTURE_PATH}"
          "${DMG_CGB_ONLY_FIXTURE_PATH}"
      )
      set_tests_properties(native_profile_player PROPERTIES
        PASS_REGULAR_EXPRESSION
          "profile-player=picker,cgb-retry,dmg,a78,dmg replacement-cancel=preserved controls=pass result=pass"
        TIMEOUT 120
        RESOURCE_LOCK native_app
      )
      if(LF_HOST_EXPERIMENTAL_NES)
        add_test(NAME native_nes_replay_context_validation
          COMMAND "${Python3_EXECUTABLE}" -B
            "${CMAKE_CURRENT_SOURCE_DIR}/test_replay_app_context.py"
            "$<TARGET_FILE:installed_macos_host>"
        )
        set_tests_properties(native_nes_replay_context_validation PROPERTIES
          TIMEOUT 30
        )
        add_test(NAME native_nes_playback
          COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-smoke.sh"
            "$<TARGET_BUNDLE_DIR:installed_macos_host>"
            "${_lf_nes_fixture_emitter}"
            "$<TARGET_FILE:native_smoke_supervisor>"
            nes-playback
        )
        set_tests_properties(native_nes_playback PROPERTIES
          TIMEOUT 180
          RESOURCE_LOCK native_app
        )
        add_test(NAME native_nes_interaction
          COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-smoke.sh"
            "$<TARGET_BUNDLE_DIR:installed_macos_host>"
            "${_lf_nes_fixture_emitter}"
            "$<TARGET_FILE:native_smoke_supervisor>"
            nes-interaction
        )
        set_tests_properties(native_nes_interaction PROPERTIES
          PASS_REGULAR_EXPRESSION
            "nes-interaction=native-cancel,input-release,errors=4,retry,live-audio result=pass"
          TIMEOUT 180
          RESOURCE_LOCK native_app
        )
        add_test(NAME native_diagnostics
          COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-diagnostics.sh"
            "$<TARGET_BUNDLE_DIR:installed_macos_host>"
            "${_lf_nes_fixture_emitter}"
            "$<TARGET_FILE:native_smoke_supervisor>"
        )
        set_tests_properties(native_diagnostics PROPERTIES
          PASS_REGULAR_EXPRESSION "native_diagnostics: result=pass"
          # twenty-seven journeys (the prior twenty-four plus save-failure-record, delete-all, and delete-all-partial); measured wall time for twenty-seven journeys: 33.1 s locally; each journey allows up to 30 s for a result plus termination/cleanup, so TIMEOUT 900 leaves wide headroom for slow hosts and teardown.
          TIMEOUT 900
          RESOURCE_LOCK native_app
        )
        add_test(NAME native_full_screen_nes
          COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-smoke.sh"
            "$<TARGET_BUNDLE_DIR:installed_macos_host>"
            "${_lf_nes_fixture_emitter}"
            "$<TARGET_FILE:native_smoke_supervisor>"
            full-screen-nes
        )
        set_tests_properties(native_full_screen_nes PROPERTIES
          PASS_REGULAR_EXPRESSION
            "full-screen=entered,exited session=preserved guest-advanced=pass result=pass"
          TIMEOUT 120
          RESOURCE_LOCK native_app
        )
      endif()
      add_test(NAME native_dmg_save_restart
        COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-dmg-save-restart.sh"
          "$<TARGET_FILE:host_tracer>"
          "${DMG_FIXTURE_PATH}"
          "${CMAKE_BINARY_DIR}/phase6"
      )
      set_tests_properties(native_dmg_save_restart PROPERTIES
        PASS_REGULAR_EXPRESSION
          "native_dmg_save_restart: processes=3 headless=no-gui isolated-save-root=pass failure=old-save-preserved shutdown=pass recovery=pass result=pass"
        TIMEOUT 30
      )
      add_test(NAME native_dmg_save_app_restart
        COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-dmg-save-app-restart.sh"
          "$<TARGET_BUNDLE_DIR:installed_macos_host>"
          "${DMG_FIXTURE_PATH}"
          "${CMAKE_BINARY_DIR}/phase6"
      )
      set_tests_properties(native_dmg_save_app_restart PROPERTIES
        PASS_REGULAR_EXPRESSION
          "native_dmg_save_app_restart: processes=2 hidden=pass save-recovered=pass result=pass"
        TIMEOUT 90
        RESOURCE_LOCK native_app
      )
      add_test(NAME native_full_screen_a78
        COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-smoke.sh"
          "$<TARGET_BUNDLE_DIR:installed_macos_host>"
          "${MUHTARI_FIXTURE_PATH}"
          "$<TARGET_FILE:native_smoke_supervisor>"
          full-screen-a78
      )
      add_test(NAME native_full_screen_dmg
        COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-smoke.sh"
          "$<TARGET_BUNDLE_DIR:installed_macos_host>"
          "${DMG_FIXTURE_PATH}"
          "$<TARGET_FILE:native_smoke_supervisor>"
          full-screen-dmg
      )
      foreach(_full_screen_test native_full_screen_a78 native_full_screen_dmg)
        set_tests_properties(${_full_screen_test} PROPERTIES
          PASS_REGULAR_EXPRESSION
            "full-screen=entered,exited session=preserved guest-advanced=pass result=pass"
          TIMEOUT 90
          RESOURCE_LOCK native_app
        )
      endforeach()
    endif()
  endif()

  add_test(NAME native_smoke_cleanup_controls
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/test-native-smoke-cleanup.sh"
  )
  set_tests_properties(native_smoke_cleanup_controls PROPERTIES
    TIMEOUT 30
  )

  add_test(NAME native_smoke_protocol_controls
    COMMAND "$<TARGET_FILE:native_smoke_protocol_controls>"
  )
  set_tests_properties(native_smoke_protocol_controls PROPERTIES
    PASS_REGULAR_EXPRESSION
      "native_smoke_protocol_controls: malformed=signed,zero,overflow,trailing nul=ignored oversized=ignored stale=rejected recovery=handled result=pass"
    TIMEOUT 10
  )

  add_test(NAME native_open_retry
    COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-open-retry.sh"
      "$<TARGET_BUNDLE_DIR:installed_macos_host>"
      "${MUHTARI_FIXTURE_PATH}"
  )
  set_tests_properties(native_open_retry PROPERTIES
    PASS_REGULAR_EXPRESSION
      "native_host_ui: result=pass"
    # Four serial app journeys allow 14 s for a result and 2 s for exit each.
    # Keep 26 s beyond that 64 s budget for setup, scheduling, and cleanup.
    TIMEOUT 90
  )

  set(_native_lifecycle_args
    "$<TARGET_BUNDLE_DIR:installed_macos_host>"
    "${MUHTARI_FIXTURE_PATH}"
  )
  if(LF_HOST_DUAL_PROFILE)
    list(APPEND _native_lifecycle_args "${DMG_FIXTURE_PATH}")
  endif()
  add_test(NAME native_lifecycle
    COMMAND "${CMAKE_CURRENT_SOURCE_DIR}/run-native-lifecycle.sh"
      ${_native_lifecycle_args}
  )
  set_tests_properties(native_lifecycle PROPERTIES
    PASS_REGULAR_EXPRESSION
      "native_lifecycle: cases=advance-close,advance-quit,load-error-close,replacement-close,replacement-quit result=pass"
    # Five sequential native cases each have a 20-second watchdog. Leave room
    # for all case budgets plus process startup and cleanup diagnostics.
    TIMEOUT 130
  )
endif()
