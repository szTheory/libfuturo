include(FetchContent)

set(_gabbaboy_repository "https://github.com/szTheory/gabbaboy.git")
set(_gabbaboy_commit "a3f3390451f9a893aa47475f15a722ada86daaa6")
set(_gabbaboy_expected_version "0.3.0")

if(DEFINED FETCHCONTENT_SOURCE_DIR_GABBABOY
   AND NOT FETCHCONTENT_SOURCE_DIR_GABBABOY STREQUAL "")
  message(FATAL_ERROR
    "FETCHCONTENT_SOURCE_DIR_GABBABOY is not allowed; use the pinned public source")
endif()

FetchContent_Declare(gabbaboy
  GIT_REPOSITORY "${_gabbaboy_repository}"
  GIT_TAG "${_gabbaboy_commit}"
  GIT_SHALLOW FALSE
  GIT_PROGRESS TRUE
  GIT_CONFIG
    http.connectTimeout=15
    http.lowSpeedLimit=1024
    http.lowSpeedTime=30
)
FetchContent_GetProperties(gabbaboy)
if(NOT gabbaboy_POPULATED)
  cmake_policy(PUSH)
  if(POLICY CMP0169)
    cmake_policy(SET CMP0169 OLD)
  endif()
  FetchContent_Populate(gabbaboy)
  cmake_policy(POP)
endif()

cmake_path(IS_PREFIX CMAKE_BINARY_DIR "${gabbaboy_SOURCE_DIR}" NORMALIZE
  _gabbaboy_source_in_build_tree)
if(NOT _gabbaboy_source_in_build_tree)
  message(FATAL_ERROR
    "gabbaboy must be acquired inside the local build tree: ${gabbaboy_SOURCE_DIR}")
endif()

file(STRINGS "${gabbaboy_SOURCE_DIR}/CMakeLists.txt" _gabbaboy_version_line
  REGEX "^project\\(GabbaBoy VERSION [0-9]+\\.[0-9]+\\.[0-9]+ LANGUAGES C\\)")
if(NOT _gabbaboy_version_line MATCHES
   "VERSION ${_gabbaboy_expected_version} LANGUAGES C")
  message(FATAL_ERROR "Pinned GabbaBoy source version is not ${_gabbaboy_expected_version}")
endif()

find_package(Git REQUIRED)
execute_process(
  COMMAND "${GIT_EXECUTABLE}" -C "${gabbaboy_SOURCE_DIR}" remote get-url origin
  RESULT_VARIABLE _gabbaboy_origin_result
  OUTPUT_VARIABLE _gabbaboy_origin
  OUTPUT_STRIP_TRAILING_WHITESPACE
  ERROR_VARIABLE _gabbaboy_origin_error
)
if(NOT _gabbaboy_origin_result EQUAL 0
   OR NOT _gabbaboy_origin STREQUAL _gabbaboy_repository)
  message(FATAL_ERROR
    "Expected gabbaboy public origin ${_gabbaboy_repository}; got '${_gabbaboy_origin}': ${_gabbaboy_origin_error}")
endif()

execute_process(
  COMMAND "${GIT_EXECUTABLE}" -C "${gabbaboy_SOURCE_DIR}" rev-parse HEAD
  RESULT_VARIABLE _gabbaboy_revision_result
  OUTPUT_VARIABLE _gabbaboy_revision
  OUTPUT_STRIP_TRAILING_WHITESPACE
  ERROR_VARIABLE _gabbaboy_revision_error
)
if(NOT _gabbaboy_revision_result EQUAL 0
   OR NOT _gabbaboy_revision STREQUAL _gabbaboy_commit)
  message(FATAL_ERROR
    "Expected gabbaboy ${_gabbaboy_commit}; got '${_gabbaboy_revision}': ${_gabbaboy_revision_error}")
endif()

execute_process(
  COMMAND "${GIT_EXECUTABLE}" -C "${gabbaboy_SOURCE_DIR}"
    status --porcelain=v1 --untracked-files=all --ignore-submodules=none
  RESULT_VARIABLE _gabbaboy_status_result
  OUTPUT_VARIABLE _gabbaboy_status
  OUTPUT_STRIP_TRAILING_WHITESPACE
  ERROR_VARIABLE _gabbaboy_status_error
)
if(NOT _gabbaboy_status_result EQUAL 0)
  message(FATAL_ERROR
    "Could not inspect gabbaboy worktree status: ${_gabbaboy_status_error}")
endif()
if(NOT _gabbaboy_status STREQUAL "")
  message(FATAL_ERROR
    "Pinned gabbaboy source must be clean, including untracked files:\n${_gabbaboy_status}")
endif()

set(_gabbaboy_saved_build_testing "${BUILD_TESTING}")
set(BUILD_TESTING OFF)
set(GABBABOY_BUILD_PLAYER OFF CACHE BOOL "Build the optional SDL3 player" FORCE)
set(GABBABOY_ENABLE_SANITIZERS OFF CACHE BOOL
  "Enable AddressSanitizer and UndefinedBehaviorSanitizer on Linux" FORCE)
add_subdirectory("${gabbaboy_SOURCE_DIR}" "${gabbaboy_BINARY_DIR}" EXCLUDE_FROM_ALL)
set(BUILD_TESTING "${_gabbaboy_saved_build_testing}")

if(NOT TARGET GabbaBoy::core)
  message(FATAL_ERROR "Pinned gabbaboy did not provide GabbaBoy::core")
endif()
set(_gabbaboy_verified_revision "${_gabbaboy_revision}")
set(_gabbaboy_verified_version "${_gabbaboy_expected_version}")
