cmake_minimum_required(VERSION 3.25)
project(libfuturo_browser_player LANGUAGES C)

if(NOT CMAKE_SYSTEM_NAME STREQUAL "Emscripten")
  message(FATAL_ERROR "The browser player must be built with the pinned Emscripten SDK")
endif()
if(NOT DEFINED EXPECTED_INSTALL_PREFIX OR EXPECTED_INSTALL_PREFIX STREQUAL "")
  message(FATAL_ERROR "EXPECTED_INSTALL_PREFIX is required")
endif()

set(LFWEB_CORE "a7800" CACHE STRING
  "Browser player core: a7800 or nes")
set_property(CACHE LFWEB_CORE PROPERTY STRINGS a7800 nes)

set(libfuturo_web_DIR
  "${EXPECTED_INSTALL_PREFIX}/lib/cmake/libfuturo-web")
find_package(libfuturo_web 0.4.0 EXACT CONFIG REQUIRED NO_DEFAULT_PATH)

# One bridge source compiled twice; each target states the exact core tuple it
# was built against and the bridge reports it as provenance.
if(LFWEB_CORE STREQUAL "a7800")
  if(NOT TARGET libfuturo::web OR
     NOT libfuturo_web_CORE STREQUAL "muhtari" OR
     NOT libfuturo_web_CORE_VERSION STREQUAL "0.18.2" OR
     NOT libfuturo_web_CORE_API_REVISION STREQUAL "8" OR
     NOT libfuturo_web_CORE_ABI_REVISION STREQUAL "1" OR
     NOT libfuturo_web_CORE_BEHAVIOR_REVISION STREQUAL "9" OR
     NOT libfuturo_web_CORE_SOURCE_REVISION STREQUAL
         "9a16023de2c5445653d877c4af3ca4ed051c451b" OR
     NOT "muhtari-ntsc-v2" IN_LIST libfuturo_web_PROFILE_IDS)
    message(FATAL_ERROR
      "installed browser package is not the exact Muhtari 0.18.2 player tuple")
  endif()
  set(_lfweb_target libfuturo_a7800)
  set(_lfweb_output libfuturo-a7800)
  set(_lfweb_export_name createLibFuturoA7800)
  set(_lfweb_profile_id "muhtari-ntsc-v2")
  set(_lfweb_configuration_id "muhtari-ntsc-proline")
  set(_lfweb_core_version "0.18.2")
elseif(LFWEB_CORE STREQUAL "nes")
  if(NOT TARGET libfuturo::web OR
     NOT libfuturo_web_CORE STREQUAL "nesturbator" OR
     NOT libfuturo_web_CORE_VERSION STREQUAL "0.1.55" OR
     NOT libfuturo_web_CORE_API_REVISION STREQUAL "1" OR
     NOT libfuturo_web_CORE_ABI_REVISION STREQUAL "1" OR
     NOT libfuturo_web_CORE_BEHAVIOR_REVISION STREQUAL "31" OR
     NOT libfuturo_web_CORE_SOURCE_REVISION STREQUAL
         "8e5eea24386821d6f9d64197fb11a2be4189f6ed" OR
     NOT "nesturbator-ntsc-v1" IN_LIST libfuturo_web_PROFILE_IDS OR
     NOT "nesturbator-pal-v1" IN_LIST libfuturo_web_PROFILE_IDS)
    message(FATAL_ERROR
      "installed browser package is not the exact Nesturbator 0.1.55 player tuple")
  endif()
  set(_lfweb_target libfuturo_nes)
  set(_lfweb_output libfuturo-nes)
  set(_lfweb_export_name createLibFuturoNes)
  set(_lfweb_profile_id "nesturbator-ntsc-v1")
  set(_lfweb_configuration_id "nesturbator-default")
  set(_lfweb_core_version "0.1.55")
else()
  message(FATAL_ERROR "LFWEB_CORE must be exactly a7800 or nes")
endif()

add_executable(${_lfweb_target} bridge.c)
target_link_libraries(${_lfweb_target} PRIVATE libfuturo::web)
target_compile_definitions(${_lfweb_target} PRIVATE
  "LFWEB_PROFILE_ID=\"${_lfweb_profile_id}\""
  "LFWEB_CONFIGURATION_ID=\"${_lfweb_configuration_id}\""
  "LFWEB_CORE_VERSION=\"${_lfweb_core_version}\""
  "LF_BUILD_ID=\"${libfuturo_web_BUILD_ID}\"")
target_compile_options(${_lfweb_target} PRIVATE
  -Wall -Wextra -Wconversion -Wshadow -Werror)
target_link_options(${_lfweb_target} PRIVATE
  "-sENVIRONMENT=web,node"
  "-sMODULARIZE=1"
  "-sEXPORT_ES6=1"
  "-sEXPORT_NAME=${_lfweb_export_name}"
  "-sEXPORTED_FUNCTIONS=_main,_malloc,_free,_lfweb_media_copy,_lfweb_media,_lfweb_media_extent,_lfweb_media_generation,_lfweb_media_identity,_lfweb_media_import,_lfweb_snapshot_size,_lfweb_snapshot_capture,_lfweb_snapshot,_lfweb_snapshot_extent,_lfweb_snapshot_restore,_lfweb_core_id,_lfweb_core_version,_lfweb_build_id,_lfweb_profile_id,_lfweb_configuration_id,_lfweb_api_revision,_lfweb_behavior_revision"
  "-sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16,UTF8ToString,stringToUTF8,lengthBytesUTF8"
  "-sALLOW_MEMORY_GROWTH=1"
  "-sEXIT_RUNTIME=0"
  "-sSTACK_SIZE=262144"
  "-sERROR_ON_UNDEFINED_SYMBOLS=1")
set_target_properties(${_lfweb_target} PROPERTIES
  OUTPUT_NAME ${_lfweb_output}
  SUFFIX .mjs
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}")

foreach(_asset index.html boot.mjs page.mjs player.css libfuturo-player.mjs
    hosted.html hosted.mjs hosted.css
    recents.mjs home.mjs locale.mjs icons.mjs saves.mjs states.mjs audio-worklet.mjs core-protocol.mjs pacing.mjs
    in-process-host.mjs core-worker.mjs worker-host.mjs NOTICE.md
    futuroplayer-logo-one-color-white.svg futuroplayer-symbol-one-color-white.svg)
  configure_file("${CMAKE_CURRENT_SOURCE_DIR}/${_asset}"
    "${CMAKE_BINARY_DIR}/${_asset}" COPYONLY)
endforeach()
# The Apache-2.0 licence lives at the repository root and ships with the folder.
configure_file("${CMAKE_CURRENT_SOURCE_DIR}/../../LICENSE"
  "${CMAKE_BINARY_DIR}/LICENSE" COPYONLY)
