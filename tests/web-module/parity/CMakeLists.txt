# Host build of exactly what the browser package compiles, for comparing the
# wasm player against native output. Configured by parity.test.mjs.
cmake_minimum_required(VERSION 3.25)
project(libfuturo_web_parity C)

set(ROOT "${CMAKE_CURRENT_SOURCE_DIR}/../../..")
if(NOT DEFINED MUHTARI_SOURCE_DIR OR NOT DEFINED MUHTARI_COMMIT)
  message(FATAL_ERROR "MUHTARI_SOURCE_DIR and MUHTARI_COMMIT are required")
endif()
set(MUHTARI_BUILD_LIBRETRO OFF)
set(MUHTARI_TESTS OFF)
add_subdirectory("${MUHTARI_SOURCE_DIR}" muhtari EXCLUDE_FROM_ALL)

add_executable(dump
  dump.c
  "${ROOT}/src/synthetic.c"
  "${ROOT}/src/muhtari_adapter.c"
  "${ROOT}/src/sha256.c")
target_include_directories(dump PRIVATE
  "${ROOT}/include"
  "${ROOT}/src"
  "${ROOT}/examples/browser-player")
# The libfuturo_web definitions, with the player's behaviour revision.
target_compile_definitions(dump PRIVATE
  LF_WEB_BUILD=1
  LF_HAS_MUHTARI=1
  LF_MUHTARI_API_REVISION=8
  "LF_MUHTARI_SOURCE_REVISION=\"${MUHTARI_COMMIT}\""
  "LF_BUILD_ID=\"parity\""
  LF_MUHTARI_BEHAVIOR_REVISION=9U)
target_link_libraries(dump PRIVATE muhtari::muhtari)
set_target_properties(dump PROPERTIES C_STANDARD 11)
