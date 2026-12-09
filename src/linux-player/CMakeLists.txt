cmake_minimum_required(VERSION 3.25)
project(libfuturo_linux_player VERSION 0.1.0 LANGUAGES C)

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
option(BUILD_TESTING "Build headless player integration tests" OFF)
include(GNUInstallDirs)
include(CTest)

if(NOT CMAKE_SYSTEM_NAME STREQUAL "Linux" OR
   NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|amd64|AMD64)$" OR
   NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
  message(FATAL_ERROR "The Linux reference player currently targets Ubuntu x86_64")
endif()

set(LIBFUTURO_PACKAGE_PREFIX "" CACHE PATH
  "Relocated installed LibFuturo prefix containing the selected profiles")
set(LIBFUTURO_SDL3_ARCHIVE "" CACHE FILEPATH
  "Verified SDL 3.4.20 source archive")
set(LIBFUTURO_SDL3_LIBRARY "" CACHE FILEPATH
  "SHA-256 verified SDL 3.4.20 shared runtime")
option(LIBFUTURO_SDL3_BUILD_FROM_SOURCE
  "Build a fresh runtime from the verified SDL archive for hosted qualification" OFF)
set(LIBFUTURO_PLAYER_A78_FIXTURE "" CACHE FILEPATH
  "Generated API 7 A78 fixture for the headless player test")
set(LIBFUTURO_PLAYER_DMG_FIXTURE "" CACHE FILEPATH
  "Generated DMG battery fixture for the headless player test")

if(NOT IS_DIRECTORY "${LIBFUTURO_PACKAGE_PREFIX}")
  message(FATAL_ERROR "LIBFUTURO_PACKAGE_PREFIX must name the moved SDK prefix")
endif()
if(NOT EXISTS "${LIBFUTURO_SDL3_ARCHIVE}")
  message(FATAL_ERROR "The pinned SDL source archive is required")
endif()
if(LIBFUTURO_SDL3_BUILD_FROM_SOURCE AND LIBFUTURO_SDL3_LIBRARY)
  message(FATAL_ERROR "Source-build mode takes no prebuilt SDL library")
endif()

file(SHA256 "${LIBFUTURO_SDL3_ARCHIVE}" _sdl_archive_sha256)
if(NOT _sdl_archive_sha256 STREQUAL
   "f3bb06f55bed9557227a700af2ea62e49497ebdf58037732a731a5fb3ef8581f")
  message(FATAL_ERROR "SDL source archive does not match the qualified 3.4.20 pin")
endif()
set(_sdl_extract_root "${CMAKE_CURRENT_BINARY_DIR}/verified-sdl-source")
file(REMOVE_RECURSE "${_sdl_extract_root}")
file(MAKE_DIRECTORY "${_sdl_extract_root}")
file(ARCHIVE_EXTRACT INPUT "${LIBFUTURO_SDL3_ARCHIVE}"
  DESTINATION "${_sdl_extract_root}")
set(_sdl_source_dir "${_sdl_extract_root}/SDL3-3.4.20")
if(NOT EXISTS "${_sdl_source_dir}/include/SDL3/SDL.h" OR
   NOT EXISTS "${_sdl_source_dir}/LICENSE.txt")
  message(FATAL_ERROR "The verified SDL archive has an unexpected layout")
endif()
file(STRINGS "${_sdl_source_dir}/include/SDL3/SDL_version.h"
  _sdl_major_line REGEX "^#define SDL_MAJOR_VERSION[ \t]+[0-9]+$")
file(STRINGS "${_sdl_source_dir}/include/SDL3/SDL_version.h"
  _sdl_minor_line REGEX "^#define SDL_MINOR_VERSION[ \t]+[0-9]+$")
file(STRINGS "${_sdl_source_dir}/include/SDL3/SDL_version.h"
  _sdl_micro_line REGEX "^#define SDL_MICRO_VERSION[ \t]+[0-9]+$")
if(NOT _sdl_major_line MATCHES "([0-9]+)$" OR
   NOT CMAKE_MATCH_1 STREQUAL "3")
  message(FATAL_ERROR "SDL major version must be 3")
endif()
if(NOT _sdl_minor_line MATCHES "([0-9]+)$" OR
   NOT CMAKE_MATCH_1 STREQUAL "4")
  message(FATAL_ERROR "SDL minor version must be 4")
endif()
if(NOT _sdl_micro_line MATCHES "([0-9]+)$" OR
   NOT CMAKE_MATCH_1 STREQUAL "20")
  message(FATAL_ERROR "SDL micro version must be 20")
endif()

find_package(libfuturo CONFIG REQUIRED
  PATHS "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_LIBDIR}/cmake/libfuturo"
  NO_DEFAULT_PATH)
if(NOT TARGET libfuturo::libfuturo OR
   NOT libfuturo_MUHTARI_ENABLED OR
   NOT libfuturo_MUHTARI_API_REVISION STREQUAL "7" OR
   NOT libfuturo_MUHTARI_VERSION STREQUAL "0.10.0" OR
   NOT libfuturo_MUHTARI_SOURCE_REVISION STREQUAL
     "d5fd241e3f4d701d73867cc2e465c56a6fe6793d" OR
   NOT libfuturo_GABBABOY_ENABLED OR
   NOT libfuturo_GABBABOY_VERSION STREQUAL "0.3.0" OR
   NOT libfuturo_GABBABOY_SOURCE_REVISION STREQUAL
     "a3f3390451f9a893aa47475f15a722ada86daaa6")
  message(FATAL_ERROR "Moved LibFuturo package does not contain the exact A78 and DMG pins")
endif()

find_package(Threads REQUIRED)
if(LIBFUTURO_SDL3_BUILD_FROM_SOURCE)
  set(SDL_INSTALL OFF)
  set(SDL_TEST_LIBRARY OFF)
  set(SDL_TESTS OFF)
  set(SDL_EXAMPLES OFF)
  set(SDL_SHARED ON)
  set(SDL_STATIC OFF)
  set(SDL_WAYLAND OFF)
  set(SDL_PULSEAUDIO ON)
  set(SDL_PULSEAUDIO_SHARED ON)
  set(SDL_PIPEWIRE OFF)
  set(SDL_ALSA OFF)
  add_subdirectory("${_sdl_source_dir}" sdl-build EXCLUDE_FROM_ALL)
  set(_sdl_runtime "$<TARGET_FILE:SDL3-shared>")
else()
  if(NOT EXISTS "${LIBFUTURO_SDL3_LIBRARY}")
    message(FATAL_ERROR "The qualified SDL shared runtime is required")
  endif()
  file(SHA256 "${LIBFUTURO_SDL3_LIBRARY}" _sdl_library_sha256)
  if(NOT _sdl_library_sha256 STREQUAL
     "c87da4040036abfe480f5721fb4f2b1bdbc46c98579d68dbe9410c82f1d8320e")
    message(FATAL_ERROR "SDL runtime does not match the qualified 3.4.20 build")
  endif()
  add_library(SDL3::SDL3 SHARED IMPORTED GLOBAL)
  set_target_properties(SDL3::SDL3 PROPERTIES
    IMPORTED_LOCATION "${LIBFUTURO_SDL3_LIBRARY}"
    INTERFACE_INCLUDE_DIRECTORIES "${_sdl_source_dir}/include")
  set(_sdl_runtime "${LIBFUTURO_SDL3_LIBRARY}")
endif()

set(_player_sources
  main.c
  player_session.c
  player_save.c
  ../sha256.c)

function(lf_configure_player_target target)
  target_include_directories(${target} PRIVATE
    "${CMAKE_CURRENT_LIST_DIR}"
    "${CMAKE_CURRENT_LIST_DIR}/..")
  target_link_libraries(${target} PRIVATE
    libfuturo::libfuturo SDL3::SDL3 Threads::Threads)
  target_compile_definitions(${target} PRIVATE
    lf_sha256_bytes=player_sha256_bytes)
  target_compile_options(${target} PRIVATE
    -Wall -Wextra -Werror -Wpedantic -Wconversion -Wshadow
    -Wstrict-prototypes)
endfunction()

add_executable(libfuturo-player ${_player_sources})
lf_configure_player_target(libfuturo-player)
set_target_properties(libfuturo-player PROPERTIES
  INSTALL_RPATH "$ORIGIN/../${CMAKE_INSTALL_LIBDIR}")

if(BUILD_TESTING)
  add_executable(player_test
    player_test.c
    player_session.c
    player_save.c
    ../sha256.c)
  lf_configure_player_target(player_test)
  # The test translation unit includes main.c to exercise its production
  # behavior directly, so event-loop-only static helpers are intentionally idle.
  target_compile_options(player_test PRIVATE -Wno-unused-function)
  if(NOT EXISTS "${LIBFUTURO_PLAYER_A78_FIXTURE}" OR
     NOT EXISTS "${LIBFUTURO_PLAYER_DMG_FIXTURE}")
    message(FATAL_ERROR
      "BUILD_TESTING requires the generated A78 and DMG fixture paths")
  endif()
  add_test(NAME linux_player_profiles
    COMMAND "$<TARGET_FILE:player_test>" profiles
      "${LIBFUTURO_PLAYER_A78_FIXTURE}"
      "${LIBFUTURO_PLAYER_DMG_FIXTURE}")
  set_tests_properties(linux_player_profiles PROPERTIES
    ENVIRONMENT
      "SDL_VIDEODRIVER=dummy;SDL_AUDIODRIVER=dummy;XDG_DATA_HOME=${CMAKE_CURRENT_BINARY_DIR}/profile-xdg"
    TIMEOUT 45)
endif()

install(TARGETS libfuturo-player
  RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}")
install(FILES "${_sdl_runtime}"
  DESTINATION "${CMAKE_INSTALL_LIBDIR}" RENAME "libSDL3.so.0")
install(FILES "${_sdl_source_dir}/LICENSE.txt"
  DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/libfuturo-player/SDL3"
  RENAME "LICENSE.txt")
foreach(_license IN ITEMS
    "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/libfuturo/LICENSE"
    "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/muhtari/LICENSE"
    "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/muhtari/THIRD-PARTY-NOTICES.md"
    "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/gabbaboy/LICENSE"
    "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/gabbaboy/THIRD_PARTY_NOTICES.md"
    "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/nesturbator/LICENSE"
    "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/nesturbator/THIRD-PARTY-NOTICES.md")
  if(NOT EXISTS "${_license}")
    message(FATAL_ERROR "Required installed core license or notice missing: ${_license}")
  endif()
endforeach()
install(DIRECTORY
  "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/libfuturo"
  "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/muhtari"
  "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/gabbaboy"
  "${LIBFUTURO_PACKAGE_PREFIX}/${CMAKE_INSTALL_DATADIR}/licenses/nesturbator"
  DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/libfuturo-player")
install(FILES "${CMAKE_CURRENT_LIST_DIR}/../macos-host/MUHTARI-PALETTE-NOTICES.md"
  DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/libfuturo-player"
  RENAME "MUHTARI-PALETTE-NOTICES.md")
