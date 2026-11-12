cmake_minimum_required(VERSION 3.25)
project(libfuturo_gabbaboy_probe LANGUAGES C)

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
include(CTest)

set(BUILD_TESTING "${BUILD_TESTING}" CACHE BOOL "Enable tests" FORCE)
include("${CMAKE_CURRENT_LIST_DIR}/../../cmake/GabbaBoyProbe.cmake")

add_executable(gabbaboy_probe ../gabbaboy_probe.c
  ../installed-consumer/gabbaboy_fixture.h
  ../installed-consumer/gabbaboy_oracle.h)
target_link_libraries(gabbaboy_probe PRIVATE GabbaBoy::core)
target_include_directories(gabbaboy_probe PRIVATE
  "${CMAKE_CURRENT_LIST_DIR}/../installed-consumer")
target_compile_options(gabbaboy_probe PRIVATE
  -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)

if(BUILD_TESTING)
  add_test(NAME gabbaboy_feasibility COMMAND gabbaboy_probe)
  set_tests_properties(gabbaboy_feasibility PROPERTIES TIMEOUT 30)
endif()
