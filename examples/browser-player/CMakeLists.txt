cmake_minimum_required(VERSION 3.25)
project(libfuturo_browser_player LANGUAGES C)

if(NOT CMAKE_SYSTEM_NAME STREQUAL "Emscripten")
  message(FATAL_ERROR "The browser player must be built with the pinned Emscripten SDK")
endif()
if(NOT DEFINED EXPECTED_INSTALL_PREFIX OR EXPECTED_INSTALL_PREFIX STREQUAL "")
  message(FATAL_ERROR "EXPECTED_INSTALL_PREFIX is required")
endif()

set(libfuturo_web_DIR
  "${EXPECTED_INSTALL_PREFIX}/lib/cmake/libfuturo-web")
find_package(libfuturo_web 0.4.0 EXACT CONFIG REQUIRED NO_DEFAULT_PATH)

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

add_executable(libfuturo_a7800 bridge.c)
target_link_libraries(libfuturo_a7800 PRIVATE libfuturo::web)
target_compile_definitions(libfuturo_a7800 PRIVATE
  "LFWEB_PROFILE_ID=\"muhtari-ntsc-v2\""
  "LFWEB_CONFIGURATION_ID=\"muhtari-ntsc-joystick-default\"")
target_compile_options(libfuturo_a7800 PRIVATE
  -Wall -Wextra -Wconversion -Wshadow -Werror)
target_link_options(libfuturo_a7800 PRIVATE
  "-sENVIRONMENT=web,node"
  "-sMODULARIZE=1"
  "-sEXPORT_ES6=1"
  "-sEXPORT_NAME=createLibFuturoA7800"
  "-sEXPORTED_FUNCTIONS=_main,_malloc,_free"
  "-sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16"
  "-sALLOW_MEMORY_GROWTH=1"
  "-sEXIT_RUNTIME=0"
  "-sSTACK_SIZE=262144"
  "-sERROR_ON_UNDEFINED_SYMBOLS=1")
set_target_properties(libfuturo_a7800 PROPERTIES
  OUTPUT_NAME libfuturo-a7800
  SUFFIX .mjs
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}")

foreach(_asset index.html page.mjs player.css libfuturo-player.mjs
    audio-worklet.mjs NOTICE-palette.md)
  configure_file("${CMAKE_CURRENT_SOURCE_DIR}/${_asset}"
    "${CMAKE_BINARY_DIR}/${_asset}" COPYONLY)
endforeach()
