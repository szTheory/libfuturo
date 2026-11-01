cmake_minimum_required(VERSION 3.25)
project(libfuturo_installed_consumer LANGUAGES C)
include(CTest)

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

if(NOT DEFINED EXPECTED_INSTALL_PREFIX OR EXPECTED_INSTALL_PREFIX STREQUAL "")
  message(FATAL_ERROR "EXPECTED_INSTALL_PREFIX is required")
endif()
file(REAL_PATH "${EXPECTED_INSTALL_PREFIX}" _expected_prefix)

# A package redirect must not be able to replace the core selected by the
# installed libfuturo package config.
file(MAKE_DIRECTORY "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}")
file(WRITE "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}/nesturbator-config.cmake"
  "message(FATAL_ERROR \"Nesturbator package redirect was incorrectly selected\")\n")

find_package(libfuturo CONFIG REQUIRED
  PATHS "${_expected_prefix}/lib/cmake/libfuturo"
  NO_DEFAULT_PATH
)

if(NOT TARGET libfuturo::libfuturo OR NOT TARGET nesturbator::nesturbator)
  message(FATAL_ERROR "installed package did not provide both declared targets")
endif()

function(assert_under_prefix candidate description)
  if(NOT EXISTS "${candidate}")
    message(FATAL_ERROR "${description} does not exist: ${candidate}")
  endif()
  file(REAL_PATH "${candidate}" _real_candidate)
  string(FIND "${_real_candidate}" "${_expected_prefix}/" _prefix_index)
  if(NOT _prefix_index EQUAL 0)
    message(FATAL_ERROR
      "${description} escaped the moved prefix: ${_real_candidate}")
  endif()
endfunction()

function(imported_location target output_variable)
  set(_location "")
  foreach(_property IMPORTED_LOCATION IMPORTED_LOCATION_NOCONFIG
      IMPORTED_LOCATION_DEBUG IMPORTED_LOCATION_RELEASE
      IMPORTED_LOCATION_RELWITHDEBINFO IMPORTED_LOCATION_MINSIZEREL)
    get_target_property(_candidate "${target}" "${_property}")
    if(_candidate AND NOT _candidate MATCHES "-NOTFOUND$")
      set(_location "${_candidate}")
      break()
    endif()
  endforeach()
  if(_location STREQUAL "")
    message(FATAL_ERROR "${target} has no imported archive location")
  endif()
  set("${output_variable}" "${_location}" PARENT_SCOPE)
endfunction()

assert_under_prefix("${libfuturo_DIR}/libfuturoConfig.cmake"
  "libfuturo package config")
assert_under_prefix("${nesturbator_DIR}/nesturbatorConfig.cmake"
  "Nesturbator package config")
imported_location(libfuturo::libfuturo _libfuturo_archive)
imported_location(nesturbator::nesturbator _nesturbator_archive)
assert_under_prefix("${_libfuturo_archive}" "libfuturo archive")
assert_under_prefix("${_nesturbator_archive}" "Nesturbator archive")

get_target_property(_public_includes libfuturo::libfuturo
  INTERFACE_INCLUDE_DIRECTORIES)
set(_public_include "")
foreach(_include IN LISTS _public_includes)
  assert_under_prefix("${_include}/libfuturo/libfuturo.h"
    "public libfuturo header")
  set(_public_include "${_include}")
endforeach()
if(_public_include STREQUAL "")
  message(FATAL_ERROR "installed target has no public include directory")
endif()

file(RELATIVE_PATH _libfuturo_archive_relative "${_expected_prefix}"
  "${_libfuturo_archive}")
file(RELATIVE_PATH _nesturbator_archive_relative "${_expected_prefix}"
  "${_nesturbator_archive}")
file(RELATIVE_PATH _libfuturo_config_relative "${_expected_prefix}"
  "${libfuturo_DIR}/libfuturoConfig.cmake")
file(RELATIVE_PATH _nesturbator_config_relative "${_expected_prefix}"
  "${nesturbator_DIR}/nesturbatorConfig.cmake")
file(RELATIVE_PATH _public_include_relative "${_expected_prefix}"
  "${_public_include}")
file(WRITE "${CMAKE_BINARY_DIR}/package-resolution.txt"
  "libfuturo-archive=${_libfuturo_archive_relative}\n"
  "nesturbator-archive=${_nesturbator_archive_relative}\n"
  "libfuturo-config=${_libfuturo_config_relative}\n"
  "nesturbator-config=${_nesturbator_config_relative}\n"
  "public-include=${_public_include_relative}\n")

add_executable(nesturbator_installed_consumer
  nesturbator_session.c
  nesturbator_save_fixture.h
  nesturbator_save_oracle.h
)
target_link_libraries(nesturbator_installed_consumer PRIVATE
  libfuturo::libfuturo
)
target_compile_definitions(nesturbator_installed_consumer PRIVATE
  "LIBFUTURO_NESTURBATOR_SOURCE_REVISION=\"2338608ab184f040620a30d17756f5e06a42d4e3\"")
target_compile_options(nesturbator_installed_consumer PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
  -fsanitize=address,undefined -fno-omit-frame-pointer
)
target_link_options(nesturbator_installed_consumer PRIVATE
  -fsanitize=address,undefined
)

# A normal downstream link must not need sanitizer runtimes from the installed
# static archive. This target deliberately has no sanitizer compile or link flags.
add_executable(nesturbator_installed_link_check
  nesturbator_session.c
  nesturbator_save_fixture.h
  nesturbator_save_oracle.h
)
target_link_libraries(nesturbator_installed_link_check PRIVATE
  libfuturo::libfuturo
)
target_compile_definitions(nesturbator_installed_link_check PRIVATE
  "LIBFUTURO_NESTURBATOR_SOURCE_REVISION=\"2338608ab184f040620a30d17756f5e06a42d4e3\""
)
target_compile_options(nesturbator_installed_link_check PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
)

add_executable(nesturbator_installed_load
  nesturbator_load.c
  nesturbator_save_fixture.h
  nesturbator_save_oracle.h
)
target_link_libraries(nesturbator_installed_load PRIVATE
  libfuturo::libfuturo
)
target_compile_definitions(nesturbator_installed_load PRIVATE
  "LIBFUTURO_NESTURBATOR_SOURCE_REVISION=\"2338608ab184f040620a30d17756f5e06a42d4e3\"")
target_compile_options(nesturbator_installed_load PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
)
add_test(NAME nesturbator_installed_load
  COMMAND "$<TARGET_FILE:nesturbator_installed_load>")
set_tests_properties(nesturbator_installed_load PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_installed_load: refusals=7 replacement=reset continuation-frames=3 result=pass"
  TIMEOUT 30
)

get_target_property(_consumer_c_standard nesturbator_installed_consumer C_STANDARD)
get_target_property(_consumer_c_standard_required
  nesturbator_installed_consumer C_STANDARD_REQUIRED)
get_target_property(_consumer_c_extensions
  nesturbator_installed_consumer C_EXTENSIONS)
if(NOT _consumer_c_standard STREQUAL "17" OR
   NOT _consumer_c_standard_required OR _consumer_c_extensions)
  message(FATAL_ERROR
    "installed consumer must use required C17 with C extensions disabled")
endif()
file(APPEND "${CMAKE_BINARY_DIR}/package-resolution.txt"
  "c_standard=C${_consumer_c_standard}\n"
  "c_standard_required=${_consumer_c_standard_required}\n"
  "c_extensions=${_consumer_c_extensions}\n")
