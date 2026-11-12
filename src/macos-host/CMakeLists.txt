# SPDX-License-Identifier: MIT
cmake_minimum_required(VERSION 3.25)

set(LF_MACOS_HOST_APPLICATION_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostApplication.m")
set(LF_MACOS_HOST_SESSION_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostSession.m")
set(LF_MACOS_HOST_CONTENT_READER_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFContentReader.m")
set(LF_MACOS_HOST_INPUT_STATE_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFInputState.m")
set(LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFDisplayAdapter.m")
set(LF_MACOS_HOST_DISPLAY_ADAPTER_HEADER
  "${CMAKE_CURRENT_LIST_DIR}/LFDisplayAdapter.h")
set(LF_MACOS_HOST_AUDIO_METADATA_HEADER
  "${CMAKE_CURRENT_LIST_DIR}/LFHostAudioMetadata.h")
set(LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFAudioOutput.m")
set(LF_MACOS_HOST_AUDIO_OUTPUT_HEADER
  "${CMAKE_CURRENT_LIST_DIR}/LFAudioOutput.h")
set(LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFAudioBufferPool.c")
set(LF_MACOS_HOST_AUDIO_BUFFER_POOL_HEADER
  "${CMAKE_CURRENT_LIST_DIR}/LFAudioBufferPool.h")
set(LF_MACOS_HOST_APPLICATION_INCLUDE_DIR
  "${CMAKE_CURRENT_LIST_DIR}")
set(LF_MACOS_HOST_SOURCE_ROOT "${CMAKE_CURRENT_LIST_DIR}")
set(LF_MACOS_HOST_PRODUCTION_SOURCES
  "${LF_MACOS_HOST_APPLICATION_SOURCE}"
  "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_CONTENT_READER_SOURCE}"
  "${LF_MACOS_HOST_INPUT_STATE_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}")

function(lf_macos_host_add_notice_resources target package_prefix)
  get_filename_component(_lf_install_prefix "${package_prefix}" REALPATH)
  set(_lf_notice_libfuturo
    "${_lf_install_prefix}/share/licenses/libfuturo/LICENSE")
  set(_lf_notice_muhtari
    "${_lf_install_prefix}/share/licenses/muhtari/LICENSE")
  set(_lf_notice_muhtari_third_party
    "${_lf_install_prefix}/share/licenses/muhtari/THIRD-PARTY-NOTICES.md")
  set(_lf_notice_palette
    "${LF_MACOS_HOST_SOURCE_ROOT}/MUHTARI-PALETTE-NOTICES.md")
  set(_lf_notice_resources
    "${_lf_notice_libfuturo}"
    "${_lf_notice_muhtari}"
    "${_lf_notice_muhtari_third_party}"
    "${_lf_notice_palette}")
  foreach(_lf_notice IN LISTS _lf_notice_resources)
    if(NOT EXISTS "${_lf_notice}")
      message(FATAL_ERROR "required product notice is missing: ${_lf_notice}")
    endif()
  endforeach()
  set_source_files_properties("${_lf_notice_libfuturo}" PROPERTIES
    MACOSX_PACKAGE_LOCATION Resources/Notices/LibFuturo)
  set_source_files_properties("${_lf_notice_muhtari}" PROPERTIES
    MACOSX_PACKAGE_LOCATION Resources/Notices/Muhtari)
  set_source_files_properties("${_lf_notice_muhtari_third_party}" PROPERTIES
    MACOSX_PACKAGE_LOCATION Resources/Notices/Muhtari)
  set_source_files_properties("${_lf_notice_palette}" PROPERTIES
    MACOSX_PACKAGE_LOCATION Resources/Notices)
  target_sources("${target}" PRIVATE ${_lf_notice_resources})
endfunction()

# This file is both the reusable source manifest consumed by the test project
# and a standalone product build when configured from src/macos-host itself.
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_LIST_DIR)
  project(libfuturo_player LANGUAGES C OBJC)
  include(CTest)

  set(CMAKE_C_STANDARD 17)
  set(CMAKE_C_STANDARD_REQUIRED ON)
  set(CMAKE_C_EXTENSIONS OFF)

  if(NOT DEFINED LF_MACOS_HOST_INSTALL_PREFIX OR
     LF_MACOS_HOST_INSTALL_PREFIX STREQUAL "")
    message(FATAL_ERROR "LF_MACOS_HOST_INSTALL_PREFIX is required")
  endif()
  file(REAL_PATH "${LF_MACOS_HOST_INSTALL_PREFIX}" _lf_install_prefix)
  find_package(libfuturo CONFIG REQUIRED
    PATHS "${_lf_install_prefix}/lib/cmake/libfuturo"
    NO_DEFAULT_PATH)
  if(NOT TARGET libfuturo::libfuturo OR
     NOT TARGET nesturbator::nesturbator OR
     NOT TARGET muhtari::muhtari)
    message(FATAL_ERROR "installed LibFuturo package is missing public targets")
  endif()
  if(NOT libfuturo_MUHTARI_ENABLED)
    message(FATAL_ERROR "installed LibFuturo package lacks Muhtari support")
  endif()

  find_library(APPKIT_FRAMEWORK AppKit REQUIRED)
  find_library(FOUNDATION_FRAMEWORK Foundation REQUIRED)
  find_library(QUARTZCORE_FRAMEWORK QuartzCore REQUIRED)
  find_library(COREGRAPHICS_FRAMEWORK CoreGraphics REQUIRED)
  find_library(UNIFORMTYPEIDENTIFIERS_FRAMEWORK UniformTypeIdentifiers REQUIRED)
  find_library(AVFAUDIO_FRAMEWORK AVFAudio REQUIRED)
  find_program(CODESIGN_EXECUTABLE codesign REQUIRED)

  add_executable(libfuturo_player MACOSX_BUNDLE
    ${LF_MACOS_HOST_PRODUCTION_SOURCES})
  lf_macos_host_add_notice_resources(libfuturo_player "${_lf_install_prefix}")
  set_target_properties(libfuturo_player PROPERTIES
    MACOSX_BUNDLE_GUI_IDENTIFIER org.libfuturo.player
    MACOSX_BUNDLE_BUNDLE_NAME LibFuturo
    MACOSX_BUNDLE_SHORT_VERSION_STRING 0.1.0
    MACOSX_BUNDLE_BUNDLE_VERSION 0.1.0)
  add_custom_command(TARGET libfuturo_player POST_BUILD
    COMMAND "${CODESIGN_EXECUTABLE}" --force --sign -
      "$<TARGET_BUNDLE_DIR:libfuturo_player>"
    COMMENT "Signing the local development player bundle"
    VERBATIM)
  target_link_libraries(libfuturo_player PRIVATE
    libfuturo::libfuturo
    "${APPKIT_FRAMEWORK}"
    "${FOUNDATION_FRAMEWORK}"
    "${QUARTZCORE_FRAMEWORK}"
    "${COREGRAPHICS_FRAMEWORK}"
    "${UNIFORMTYPEIDENTIFIERS_FRAMEWORK}"
    "${AVFAUDIO_FRAMEWORK}")
  target_compile_definitions(libfuturo_player PRIVATE
    LF_MACOS_HOST_PRODUCT_ENTRY=1)
  target_include_directories(libfuturo_player PRIVATE
    "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}")
  target_compile_options(libfuturo_player PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)
endif()
