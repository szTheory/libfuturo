# SPDX-License-Identifier: MIT
cmake_minimum_required(VERSION 3.25)

set(LF_MACOS_HOST_APPLICATION_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostApplication.m")
set(LF_MACOS_HOST_SESSION_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostSession.m")
set(LF_MACOS_HOST_BATTERY_SAVE_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostBatterySave.m")
set(LF_MACOS_HOST_CONTENT_READER_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFContentReader.m")
set(LF_MACOS_HOST_INPUT_STATE_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFInputState.m")
set(LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFDisplayAdapter.m")
set(LF_MACOS_HOST_FRAME_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostFrame.m")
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
set(LF_MACOS_HOST_DIAGNOSTICS_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostDiagnostics.m")
set(LF_MACOS_HOST_DIAGNOSTICS_STORE_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostDiagnosticsStore.m")
set(LF_MACOS_HOST_SUPPORT_REPORT_EXPORT_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFSupportReportExport.m")
set(LF_MACOS_HOST_CAPTURE_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostCapture.m")
set(LF_MACOS_HOST_CAPTURE_FILES_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostCaptureFiles.m")
set(LF_MACOS_HOST_VIDEO_WRITER_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostVideoWriter.m")
set(LF_MACOS_HOST_VIDEO_RECORDER_SOURCE
  "${CMAKE_CURRENT_LIST_DIR}/LFHostVideoRecorder.m")
set(LF_MACOS_HOST_APPLICATION_INCLUDE_DIR
  "${CMAKE_CURRENT_LIST_DIR}")
set(LF_MACOS_HOST_SOURCE_ROOT "${CMAKE_CURRENT_LIST_DIR}")
if(NOT DEFINED LF_HOST_BUILD_REVISION OR LF_HOST_BUILD_REVISION STREQUAL "")
  execute_process(
    COMMAND git rev-parse HEAD
    WORKING_DIRECTORY "${LF_MACOS_HOST_SOURCE_ROOT}"
    OUTPUT_VARIABLE _lf_host_git_revision
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET
    RESULT_VARIABLE _lf_host_git_result)
  if(NOT _lf_host_git_result EQUAL 0 OR _lf_host_git_revision STREQUAL "")
    set(LF_HOST_BUILD_REVISION "unknown")
  else()
    string(SUBSTRING "${_lf_host_git_revision}" 0 7 LF_HOST_BUILD_REVISION)
  endif()
endif()
set(LF_HOST_BUILD_REVISION_DEFINITION
  "LF_HOST_BUILD_REVISION=\"${LF_HOST_BUILD_REVISION}\"")
set(LF_MACOS_HOST_PRODUCTION_SOURCES
  "${LF_MACOS_HOST_APPLICATION_SOURCE}"
  "${LF_MACOS_HOST_SESSION_SOURCE}"
  "${LF_MACOS_HOST_BATTERY_SAVE_SOURCE}"
  "${LF_MACOS_HOST_CONTENT_READER_SOURCE}"
  "${LF_MACOS_HOST_INPUT_STATE_SOURCE}"
  "${LF_MACOS_HOST_DISPLAY_ADAPTER_SOURCE}"
  "${LF_MACOS_HOST_FRAME_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_BUFFER_POOL_SOURCE}"
  "${LF_MACOS_HOST_AUDIO_OUTPUT_SOURCE}"
  "${LF_MACOS_HOST_DIAGNOSTICS_SOURCE}"
  "${LF_MACOS_HOST_DIAGNOSTICS_STORE_SOURCE}"
  "${LF_MACOS_HOST_SUPPORT_REPORT_EXPORT_SOURCE}"
  "${LF_MACOS_HOST_CAPTURE_SOURCE}"
  "${LF_MACOS_HOST_CAPTURE_FILES_SOURCE}"
  "${LF_MACOS_HOST_VIDEO_WRITER_SOURCE}"
  "${LF_MACOS_HOST_VIDEO_RECORDER_SOURCE}")

option(LF_HOST_EXPERIMENTAL_NES
  "Enable the exact locally selected experimental Nesturbator session route" OFF)
option(LF_HOST_CORE_WAVE
  "Enable the exact pinned Cogmaster and Genewhip player routes" OFF)

option(LF_HOST_TWENTYSIXHUNDO
  "Enable the pinned Atari 2600 player route" OFF)
option(LF_HOST_COLECOLOCO
  "Enable the pinned ColecoVision player route" OFF)

if(LF_HOST_TWENTYSIXHUNDO AND LF_HOST_COLECOLOCO)
  set(LF_HOST_PRODUCT_CHECK_PROFILE wave2)
elseif(LF_HOST_TWENTYSIXHUNDO)
  set(LF_HOST_PRODUCT_CHECK_PROFILE wave2-atari)
elseif(LF_HOST_COLECOLOCO)
  set(LF_HOST_PRODUCT_CHECK_PROFILE wave2-coleco)
elseif(LF_HOST_CORE_WAVE)
  set(LF_HOST_PRODUCT_CHECK_PROFILE core-wave)
elseif(LF_HOST_EXPERIMENTAL_NES)
  set(LF_HOST_PRODUCT_CHECK_PROFILE nes-experimental)
else()
  set(LF_HOST_PRODUCT_CHECK_PROFILE api7)
endif()

function(lf_macos_host_enable_wave2 target)
  foreach(provider twentysixhundo colecoloco)
    string(TOUPPER "${provider}" name)
    if(LF_HOST_${name})
      if(NOT LF_HOST_DUAL_PROFILE OR NOT LF_HOST_CORE_WAVE OR
         LF_HOST_PROFILE_PAL OR LF_HOST_PAL_PROFILE OR
         NOT libfuturo_${name}_ENABLED OR NOT TARGET "libfuturo::${provider}")
        message(FATAL_ERROR
          "The ${provider} player route requires its pinned provider in the profile-aware SDK")
      endif()
      target_compile_definitions("${target}" PRIVATE "LF_HOST_${name}=1")
      target_include_directories("${target}" PRIVATE "${LF_MACOS_HOST_SOURCE_ROOT}/..")
    endif()
  endforeach()
endfunction()

function(lf_macos_host_enable_experimental_nes target)
  if(NOT LF_HOST_EXPERIMENTAL_NES)
    return()
  endif()
  if(NOT LF_HOST_DUAL_PROFILE)
    message(FATAL_ERROR
      "Experimental NES requires LF_HOST_DUAL_PROFILE=ON")
  endif()
  if(NOT APPLE OR NOT CMAKE_SYSTEM_NAME STREQUAL "Darwin" OR
     NOT libfuturo_NESTURBATOR_PACKAGE_MODE STREQUAL "release-package" OR
     NOT libfuturo_NESTURBATOR_EXPERIMENTAL OR
     NOT libfuturo_NESTURBATOR_VERSION STREQUAL "0.1.20" OR
     NOT libfuturo_NESTURBATOR_SOURCE_REVISION STREQUAL
       "939bfbed1c72586fa101959794b60039f31754e8" OR
     NOT libfuturo_NESTURBATOR_ZIP_SHA256 STREQUAL
       "a9d148778738d3946b03d9bfbfa3942ec456df709e4ce5c0607d87216994194f" OR
     NOT libfuturo_NESTURBATOR_RELEASE_RECEIPT_SHA256 STREQUAL
       "1cc746f36378156af9a089072b8bf90c4846c04b8f77ac19dea926f0bedd8a66" OR
     NOT libfuturo_NESTURBATOR_RELEASE_RECEIPT STREQUAL
       "share/libfuturo/nesturbator/provider-ntsc-release.json" OR
     NOT libfuturo_NESTURBATOR_PROFILE_ID STREQUAL "nesturbator-ntsc-v1" OR
     NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(arm64|aarch64)$" OR
     (DEFINED CMAKE_OSX_ARCHITECTURES AND
      NOT CMAKE_OSX_ARCHITECTURES STREQUAL "" AND
      NOT CMAKE_OSX_ARCHITECTURES STREQUAL "arm64"))
    message(FATAL_ERROR
      "Experimental NES requires the exact receipt-bound v0.1.20 release package and native macOS arm64")
  endif()
  target_compile_definitions(${target} PRIVATE LF_HOST_EXPERIMENTAL_NES=1)
endfunction()

include("${CMAKE_CURRENT_LIST_DIR}/NesturbatorNoticeVerification.cmake")

function(lf_macos_host_add_signing_target target package_prefix)
  set(_bundle "$<TARGET_BUNDLE_DIR:${target}>")
  set(_notice_check "")
  if(LF_HOST_EXPERIMENTAL_NES)
    set(_notice_check
      COMMAND "${CMAKE_COMMAND}"
        "-DLF_NOTICE_DIRECTORY=${_bundle}/Contents/Resources/Notices/Nesturbator"
        "-DLF_NOTICE_RECEIPT=${package_prefix}/${libfuturo_NESTURBATOR_RELEASE_RECEIPT}"
        "-DLF_NOTICE_RECEIPT_SHA256=${libfuturo_NESTURBATOR_RELEASE_RECEIPT_SHA256}"
        -P "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/NesturbatorNoticeVerification.cmake")
  endif()
  add_custom_target(sign_${target} ALL
    ${_notice_check}
    COMMAND "${CODESIGN_EXECUTABLE}" --force --sign - "${_bundle}"
    COMMENT "Signing the completed local development player bundle"
    VERBATIM)
  add_dependencies(sign_${target} ${target})
endfunction()

function(lf_macos_host_add_notice_resources target package_prefix)
  get_filename_component(_lf_install_prefix "${package_prefix}" REALPATH)
  set(_lf_notice_libfuturo
    "${_lf_install_prefix}/share/licenses/libfuturo/LICENSE")
  set(_lf_notice_muhtari
    "${_lf_install_prefix}/share/licenses/muhtari/LICENSE")
  set(_lf_notice_muhtari_third_party
    "${_lf_install_prefix}/share/licenses/muhtari/THIRD-PARTY-NOTICES.md")
  set(_lf_notice_gabbaboy
    "${_lf_install_prefix}/share/licenses/gabbaboy/LICENSE")
  set(_lf_notice_gabbaboy_third_party
    "${_lf_install_prefix}/share/licenses/gabbaboy/THIRD_PARTY_NOTICES.md")
  set(_lf_notice_cogmaster_license
    "${_lf_install_prefix}/share/licenses/cogmaster/LICENSE")
  set(_lf_notice_cogmaster_third_party
    "${_lf_install_prefix}/share/licenses/cogmaster/THIRD-PARTY-NOTICES.md")
  set(_lf_notice_cogmaster_provenance
    "${_lf_install_prefix}/share/licenses/cogmaster/PROVENANCE-NOTE.md")
  set(_lf_notice_genewhip_license
    "${_lf_install_prefix}/share/licenses/genewhip/LICENSE")
  set(_lf_notice_genewhip_singlestep
    "${_lf_install_prefix}/share/licenses/genewhip/SingleStepTests-LICENSE")
  set(_lf_notice_genewhip_ymfm
    "${_lf_install_prefix}/share/licenses/genewhip/THIRD-PARTY-ymfm.txt")
  set(_lf_notice_palette
    "${LF_MACOS_HOST_SOURCE_ROOT}/MUHTARI-PALETTE-NOTICES.md")
  set(_lf_notice_resources
    "${_lf_notice_libfuturo}"
    "${_lf_notice_muhtari}"
    "${_lf_notice_muhtari_third_party}"
    "${_lf_notice_palette}")
  if(LF_HOST_DUAL_PROFILE)
    list(APPEND _lf_notice_resources
      "${_lf_notice_gabbaboy}"
      "${_lf_notice_gabbaboy_third_party}")
  endif()
  if(LF_HOST_CORE_WAVE)
    list(APPEND _lf_notice_resources
      "${_lf_notice_cogmaster_license}"
      "${_lf_notice_cogmaster_third_party}"
      "${_lf_notice_cogmaster_provenance}"
      "${_lf_notice_genewhip_license}"
      "${_lf_notice_genewhip_singlestep}"
      "${_lf_notice_genewhip_ymfm}")
  endif()
  if(LF_HOST_EXPERIMENTAL_NES)
    set(_lf_notice_nesturbator_license
      "${_lf_install_prefix}/share/licenses/nesturbator/LICENSE")
    set(_lf_notice_nesturbator_third_party
      "${_lf_install_prefix}/share/licenses/nesturbator/THIRD-PARTY-NOTICES.md")
    set(_lf_notice_nesturbator_dabg
      "${_lf_install_prefix}/share/licenses/nesturbator/DABG-ZLIB-LICENSE.txt")
    lf_macos_host_validate_nesturbator_notices(
      "${_lf_install_prefix}/share/licenses/nesturbator"
      "${_lf_install_prefix}/${libfuturo_NESTURBATOR_RELEASE_RECEIPT}"
      "${libfuturo_NESTURBATOR_RELEASE_RECEIPT_SHA256}"
      _lf_nesturbator_failed_notice)
    if(_lf_nesturbator_failed_notice)
      message(FATAL_ERROR
        "Nesturbator app resource does not match receipt-bound hash: ${_lf_nesturbator_failed_notice}")
    endif()

    # Mutate a scratch install prefix during test configurations to prove that
    # the packaging gate rejects altered notice sources without touching the SDK.
    get_property(_lf_notice_control_ran GLOBAL PROPERTY
      LF_MACOS_HOST_NOTICE_HASH_CONTROL_RAN)
    if(BUILD_TESTING AND NOT _lf_notice_control_ran)
      set(_lf_notice_control_prefix
        "${CMAKE_CURRENT_BINARY_DIR}/lf-nesturbator-notice-source-control")
      set(_lf_notice_control_receipt
        "${_lf_notice_control_prefix}/${libfuturo_NESTURBATOR_RELEASE_RECEIPT}")
      set(_lf_notice_control_dir
        "${_lf_notice_control_prefix}/share/licenses/nesturbator")
      file(REMOVE_RECURSE "${_lf_notice_control_prefix}")
      file(MAKE_DIRECTORY "${_lf_notice_control_dir}")
      file(MAKE_DIRECTORY
        "${_lf_notice_control_prefix}/share/libfuturo/nesturbator")
      file(COPY_FILE "${_lf_install_prefix}/${libfuturo_NESTURBATOR_RELEASE_RECEIPT}"
        "${_lf_notice_control_receipt}")
      foreach(_lf_notice_control_name LICENSE THIRD-PARTY-NOTICES.md
          DABG-ZLIB-LICENSE.txt)
        file(COPY_FILE
          "${_lf_install_prefix}/share/licenses/nesturbator/${_lf_notice_control_name}"
          "${_lf_notice_control_dir}/${_lf_notice_control_name}")
      endforeach()
      file(APPEND
        "${_lf_notice_control_dir}/THIRD-PARTY-NOTICES.md"
        "\nmutation control\n")
      lf_macos_host_validate_nesturbator_notices(
        "${_lf_notice_control_dir}" "${_lf_notice_control_receipt}"
        "${libfuturo_NESTURBATOR_RELEASE_RECEIPT_SHA256}" _lf_mutated_failed_notice)
      file(REMOVE_RECURSE "${_lf_notice_control_prefix}")
      if(NOT "${_lf_mutated_failed_notice}" STREQUAL "THIRD-PARTY-NOTICES.md")
        message(FATAL_ERROR
          "Nesturbator notice source mutation control did not reject changed bytes")
      endif()
      set_property(GLOBAL PROPERTY LF_MACOS_HOST_NOTICE_HASH_CONTROL_RAN TRUE)
    endif()
    list(APPEND _lf_notice_resources
      "${_lf_notice_nesturbator_license}"
      "${_lf_notice_nesturbator_third_party}"
      "${_lf_notice_nesturbator_dabg}")
  endif()
  foreach(provider twentysixhundo colecoloco)
    string(TOUPPER "${provider}" name)
    if(LF_HOST_${name})
      set(files LICENSE NOTICE)
      if(provider STREQUAL "colecoloco")
        list(APPEND files THIRD-PARTY-NOTICES.md third_party/NOTICE.z80)
      endif()
      foreach(file IN LISTS files)
        set(path "${_lf_install_prefix}/share/licenses/${provider}/${file}")
        get_filename_component(subdir "${file}" DIRECTORY)
        set_source_files_properties("${path}" PROPERTIES
          MACOSX_PACKAGE_LOCATION "Resources/Notices/${provider}/${subdir}")
        list(APPEND _lf_notice_resources "${path}")
      endforeach()
    endif()
  endforeach()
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
  if(LF_HOST_DUAL_PROFILE)
    set_source_files_properties("${_lf_notice_gabbaboy}" PROPERTIES
      MACOSX_PACKAGE_LOCATION Resources/Notices/GabbaBoy)
    set_source_files_properties("${_lf_notice_gabbaboy_third_party}" PROPERTIES
      MACOSX_PACKAGE_LOCATION Resources/Notices/GabbaBoy)
  endif()
  if(LF_HOST_CORE_WAVE)
    foreach(_lf_core_wave_notice
        "${_lf_notice_cogmaster_license}"
        "${_lf_notice_cogmaster_third_party}"
        "${_lf_notice_cogmaster_provenance}")
      set_source_files_properties("${_lf_core_wave_notice}" PROPERTIES
        MACOSX_PACKAGE_LOCATION Resources/Notices/Cogmaster)
    endforeach()
    foreach(_lf_core_wave_notice
        "${_lf_notice_genewhip_license}"
        "${_lf_notice_genewhip_singlestep}"
        "${_lf_notice_genewhip_ymfm}")
      set_source_files_properties("${_lf_core_wave_notice}" PROPERTIES
        MACOSX_PACKAGE_LOCATION Resources/Notices/Genewhip)
    endforeach()
  endif()
  if(LF_HOST_EXPERIMENTAL_NES)
    foreach(_lf_nesturbator_notice
        "${_lf_notice_nesturbator_license}"
        "${_lf_notice_nesturbator_third_party}"
        "${_lf_notice_nesturbator_dabg}")
      set_source_files_properties("${_lf_nesturbator_notice}" PROPERTIES
        MACOSX_PACKAGE_LOCATION Resources/Notices/Nesturbator)
    endforeach()
  endif()
  target_sources("${target}" PRIVATE ${_lf_notice_resources})
endfunction()

# This file is both the reusable source manifest consumed by the test project
# and a standalone product build when configured from src/macos-host itself.
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_LIST_DIR)
  option(LF_HOST_DUAL_PROFILE
    "Build the profile-aware A78 and DMG product player" OFF)
  if(LF_HOST_EXPERIMENTAL_NES AND NOT LF_HOST_DUAL_PROFILE)
    message(FATAL_ERROR
      "Experimental NES requires LF_HOST_DUAL_PROFILE=ON")
  endif()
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
  if(LF_HOST_CORE_WAVE)
    if(NOT LF_HOST_DUAL_PROFILE OR LF_HOST_EXPERIMENTAL_NES OR
       NOT libfuturo_MUHTARI_API_REVISION STREQUAL "7" OR
       NOT libfuturo_COGMASTER_ENABLED OR
       NOT libfuturo_COGMASTER_TAG STREQUAL "v0.22.0" OR
       NOT libfuturo_COGMASTER_COMMIT STREQUAL
         "7a5bb696a76ed99ac884d094f76f92f6e4f2cd96" OR
       NOT TARGET cogmaster::cogmaster OR
       NOT libfuturo_GENEWHIP_ENABLED OR
       NOT libfuturo_GENEWHIP_TAG STREQUAL "v0.4.0" OR
       NOT libfuturo_GENEWHIP_COMMIT STREQUAL
         "089ee7caddb5231df26bae07ba3a0513c9785652" OR
       NOT TARGET Genewhip::core)
      message(FATAL_ERROR
        "core-wave player requires the exact colocated Cogmaster and Genewhip providers and excludes experimental NES")
    endif()
    foreach(_lf_core_target cogmaster::cogmaster Genewhip::core)
      get_target_property(_lf_core_archive "${_lf_core_target}"
        IMPORTED_LOCATION)
      if(NOT _lf_core_archive OR NOT EXISTS "${_lf_core_archive}")
        message(FATAL_ERROR "${_lf_core_target} archive is missing")
      endif()
      file(REAL_PATH "${_lf_core_archive}" _lf_core_real_archive)
      string(FIND "${_lf_core_real_archive}" "${_lf_install_prefix}/"
        _lf_core_prefix_index)
      if(NOT _lf_core_prefix_index EQUAL 0)
        message(FATAL_ERROR "${_lf_core_target} archive escaped its prefix")
      endif()
    endforeach()
  endif()
  if(LF_HOST_DUAL_PROFILE)
    if(NOT TARGET GabbaBoy::core OR NOT libfuturo_GABBABOY_ENABLED OR
       NOT libfuturo_GABBABOY_VERSION STREQUAL "0.3.0" OR
       NOT libfuturo_GABBABOY_SOURCE_REVISION STREQUAL
         "a3f3390451f9a893aa47475f15a722ada86daaa6")
      message(FATAL_ERROR
        "dual-profile player requires the selected GabbaBoy 0.3.0 source pin")
    endif()
    get_target_property(_lf_gabbaboy_location GabbaBoy::core
      IMPORTED_LOCATION)
    if(NOT _lf_gabbaboy_location)
      foreach(_lf_gabbaboy_config IMPORTED_LOCATION_NOCONFIG
          IMPORTED_LOCATION_DEBUG IMPORTED_LOCATION_RELEASE
          IMPORTED_LOCATION_RELWITHDEBINFO IMPORTED_LOCATION_MINSIZEREL)
        get_target_property(_lf_gabbaboy_candidate GabbaBoy::core
          "${_lf_gabbaboy_config}")
        if(_lf_gabbaboy_candidate AND
           NOT _lf_gabbaboy_candidate MATCHES "-NOTFOUND$")
          set(_lf_gabbaboy_location "${_lf_gabbaboy_candidate}")
          break()
        endif()
      endforeach()
    endif()
    if(NOT _lf_gabbaboy_location OR NOT EXISTS "${_lf_gabbaboy_location}")
      message(FATAL_ERROR "installed GabbaBoy archive is missing")
    endif()
    file(REAL_PATH "${_lf_gabbaboy_location}" _lf_gabbaboy_real_archive)
    string(FIND "${_lf_gabbaboy_real_archive}" "${_lf_install_prefix}/"
      _lf_gabbaboy_prefix_index)
    if(NOT _lf_gabbaboy_prefix_index EQUAL 0)
      message(FATAL_ERROR "installed GabbaBoy archive escaped its prefix")
    endif()
  endif()
  if(NOT libfuturo_MUHTARI_ENABLED)
    message(FATAL_ERROR "installed LibFuturo package lacks Muhtari support")
  endif()
  if(libfuturo_MUHTARI_API_REVISION STREQUAL "8")
    if(NOT libfuturo_MUHTARI_VERSION STREQUAL "0.12.0" OR
       NOT libfuturo_MUHTARI_SOURCE_REVISION STREQUAL
         "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a")
      message(FATAL_ERROR "API 8 PAL host requires pinned Muhtari 0.12.0")
    endif()
    set(LF_HOST_PROFILE_DEFINITION LF_HOST_PROFILE_PAL=1)
    set(LF_MACOS_HOST_PRODUCT_TARGET libfuturo_pal_player)
    set(LF_MACOS_HOST_PRODUCT_BUNDLE_NAME "LibFuturo PAL")
    set(LF_MACOS_HOST_PRODUCT_BUNDLE_IDENTIFIER org.libfuturo.player.pal)
  elseif(NOT libfuturo_MUHTARI_API_REVISION STREQUAL "7")
    message(FATAL_ERROR "unsupported Muhtari API revision for macOS host")
  else()
    set(LF_MACOS_HOST_PRODUCT_TARGET libfuturo_player)
    set(LF_MACOS_HOST_PRODUCT_BUNDLE_NAME LibFuturo)
    set(LF_MACOS_HOST_PRODUCT_BUNDLE_IDENTIFIER org.libfuturo.player)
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
  find_program(CODESIGN_EXECUTABLE codesign REQUIRED)

  add_executable(${LF_MACOS_HOST_PRODUCT_TARGET} MACOSX_BUNDLE
    ${LF_MACOS_HOST_PRODUCTION_SOURCES})
  lf_macos_host_add_notice_resources(
    ${LF_MACOS_HOST_PRODUCT_TARGET} "${_lf_install_prefix}")
  set_target_properties(${LF_MACOS_HOST_PRODUCT_TARGET} PROPERTIES
    MACOSX_BUNDLE_GUI_IDENTIFIER ${LF_MACOS_HOST_PRODUCT_BUNDLE_IDENTIFIER}
    MACOSX_BUNDLE_BUNDLE_NAME "${LF_MACOS_HOST_PRODUCT_BUNDLE_NAME}"
    MACOSX_BUNDLE_SHORT_VERSION_STRING 0.2.0
    MACOSX_BUNDLE_BUNDLE_VERSION 0.2.0)
  if(libfuturo_MUHTARI_API_REVISION STREQUAL "8")
    set_target_properties(${LF_MACOS_HOST_PRODUCT_TARGET} PROPERTIES
      OUTPUT_NAME "${LF_MACOS_HOST_PRODUCT_BUNDLE_NAME}")
  endif()
  lf_macos_host_add_signing_target(
    ${LF_MACOS_HOST_PRODUCT_TARGET} "${_lf_install_prefix}")
  target_link_libraries(${LF_MACOS_HOST_PRODUCT_TARGET} PRIVATE
    libfuturo::libfuturo
    "${APPKIT_FRAMEWORK}"
    "${FOUNDATION_FRAMEWORK}"
    "${QUARTZCORE_FRAMEWORK}"
    "${COREGRAPHICS_FRAMEWORK}"
    "${UNIFORMTYPEIDENTIFIERS_FRAMEWORK}"
    "${IMAGEIO_FRAMEWORK}"
    "${COREGRAPHICS_FRAMEWORK}"
    "${AVFAUDIO_FRAMEWORK}"
    "${AVFOUNDATION_FRAMEWORK}"
    "${COREMEDIA_FRAMEWORK}"
    "${COREVIDEO_FRAMEWORK}"
    "${AUDIOTOOLBOX_FRAMEWORK}")
  target_compile_definitions(${LF_MACOS_HOST_PRODUCT_TARGET} PRIVATE
    ${LF_HOST_PROFILE_DEFINITION}
    LF_MACOS_HOST_PRODUCT_ENTRY=1
    LF_HOST_DIAGNOSTICS=1
    ${LF_HOST_BUILD_REVISION_DEFINITION})
  if(LF_HOST_CORE_WAVE)
    target_compile_definitions(${LF_MACOS_HOST_PRODUCT_TARGET} PRIVATE
      LF_HOST_CORE_WAVE=1)
  endif()
  lf_macos_host_enable_experimental_nes(${LF_MACOS_HOST_PRODUCT_TARGET})
  lf_macos_host_enable_wave2(${LF_MACOS_HOST_PRODUCT_TARGET})
  if(LF_HOST_DUAL_PROFILE)
    target_compile_definitions(${LF_MACOS_HOST_PRODUCT_TARGET} PRIVATE
      LF_HOST_DUAL_PROFILE=1)
  endif()
  target_include_directories(${LF_MACOS_HOST_PRODUCT_TARGET} PRIVATE
    "${LF_MACOS_HOST_APPLICATION_INCLUDE_DIR}")
  target_compile_options(${LF_MACOS_HOST_PRODUCT_TARGET} PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    $<$<COMPILE_LANGUAGE:OBJC>:-fobjc-arc>)
endif()

get_property(_lf_host_config_control_ran GLOBAL PROPERTY
  LF_MACOS_HOST_CONFIG_CONTROL_ADDED)
if(BUILD_TESTING AND NOT _lf_host_config_control_ran)
  set(_lf_host_config_control_script
    "${CMAKE_CURRENT_BINARY_DIR}/lf-host-experimental-nes-config-control.cmake")
  file(WRITE "${_lf_host_config_control_script}" [=[
file(REMOVE_RECURSE "${LF_HOST_CONFIG_CONTROL_BINARY}")
execute_process(
  COMMAND "${CMAKE_COMMAND}" -S "${LF_HOST_CONFIG_CONTROL_SOURCE}"
    -B "${LF_HOST_CONFIG_CONTROL_BINARY}"
    -DLF_HOST_EXPERIMENTAL_NES=ON -DLF_HOST_DUAL_PROFILE=OFF
  RESULT_VARIABLE _result
  OUTPUT_VARIABLE _stdout
  ERROR_VARIABLE _stderr)
set(_output "${_stdout}\n${_stderr}")
file(REMOVE_RECURSE "${LF_HOST_CONFIG_CONTROL_BINARY}")
if(_result EQUAL 0 OR
   NOT _output MATCHES "Experimental NES requires LF_HOST_DUAL_PROFILE=ON")
  message(FATAL_ERROR
    "Experimental NES dual-profile-off control failed: ${_output}")
endif()
message(STATUS
  "host_config_control: experimental-nes=requires-dual-profile result=pass")
]=])
  add_test(NAME macos_host_experimental_nes_requires_dual_profile
    COMMAND "${CMAKE_COMMAND}"
      "-DLF_HOST_CONFIG_CONTROL_SOURCE=${LF_MACOS_HOST_SOURCE_ROOT}"
      "-DLF_HOST_CONFIG_CONTROL_BINARY=${CMAKE_CURRENT_BINARY_DIR}/lf-host-config-control"
      -P "${_lf_host_config_control_script}")
  set_tests_properties(macos_host_experimental_nes_requires_dual_profile
    PROPERTIES RUN_SERIAL TRUE)
  set_property(GLOBAL PROPERTY LF_MACOS_HOST_CONFIG_CONTROL_ADDED TRUE)
endif()
