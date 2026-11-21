cmake_minimum_required(VERSION 3.25)
project(libfuturo_web_player LANGUAGES C)

if(NOT CMAKE_SYSTEM_NAME STREQUAL "Emscripten")
  message(FATAL_ERROR "The reference player must be built with the pinned Emscripten SDK")
endif()

foreach(_required EXPECTED_INSTALL_PREFIX EXPECTED_MUHTARI_API_REVISION)
  if(NOT DEFINED ${_required} OR "${${_required}}" STREQUAL "")
    message(FATAL_ERROR "${_required} is required")
  endif()
endforeach()

if(NOT EXPECTED_MUHTARI_API_REVISION STREQUAL "7")
  message(FATAL_ERROR "The Mac reference player requires Muhtari API 7")
endif()

set(libfuturo_web_DIR
  "${EXPECTED_INSTALL_PREFIX}/lib/cmake/libfuturo-web")
find_package(libfuturo_web 0.1.0 EXACT CONFIG REQUIRED NO_DEFAULT_PATH)

if(NOT TARGET libfuturo::web OR
   NOT libfuturo_web_CORE STREQUAL "muhtari" OR
   NOT libfuturo_web_CORE_VERSION STREQUAL "0.10.0" OR
   NOT libfuturo_web_CORE_API_REVISION STREQUAL "7" OR
   NOT libfuturo_web_CORE_ABI_REVISION STREQUAL "1" OR
   NOT libfuturo_web_CORE_BEHAVIOR_REVISION STREQUAL "6" OR
   NOT libfuturo_web_CORE_SOURCE_REVISION STREQUAL
       "d5fd241e3f4d701d73867cc2e465c56a6fe6793d" OR
   NOT libfuturo_web_PROFILE_IDS STREQUAL "muhtari-ntsc-v1" OR
   NOT libfuturo_web_CONFIGURATION_IDS STREQUAL
       "muhtari-ntsc-joystick-default")
  message(FATAL_ERROR "installed browser package is not the exact API 7 player tuple")
endif()

add_executable(libfuturo_web_player player.c)
target_link_libraries(libfuturo_web_player PRIVATE libfuturo::web)
target_compile_options(libfuturo_web_player PRIVATE
  -Wall -Wextra -Wconversion -Wshadow -Werror)
target_link_options(libfuturo_web_player PRIVATE
  "-sENVIRONMENT=web"
  "-sMODULARIZE=1"
  "-sEXPORT_ES6=1"
  "-sEXPORT_NAME=createLibFuturoWebPlayer"
  "-sEXPORTED_FUNCTIONS=_main,_malloc,_free"
  "-sEXPORTED_RUNTIME_METHODS=HEAPU8,HEAP16"
  "-sALLOW_MEMORY_GROWTH=1"
  "-sEXIT_RUNTIME=0"
  "-sSTACK_SIZE=262144"
  "-sERROR_ON_UNDEFINED_SYMBOLS=1")
set_target_properties(libfuturo_web_player PROPERTIES
  OUTPUT_NAME player-wasm
  SUFFIX .mjs
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/assets")

foreach(_asset index.html player.mjs player.css)
  configure_file("${CMAKE_CURRENT_SOURCE_DIR}/${_asset}"
    "${CMAKE_BINARY_DIR}/assets/${_asset}" COPYONLY)
endforeach()
configure_file("${CMAKE_CURRENT_SOURCE_DIR}/../../src/macos-host/MUHTARI-PALETTE-NOTICES.md"
  "${CMAKE_BINARY_DIR}/assets/NOTICE-palette.md" COPYONLY)
