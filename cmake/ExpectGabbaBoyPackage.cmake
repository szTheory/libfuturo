cmake_minimum_required(VERSION 3.25)

foreach(_required_var IN ITEMS MODE PROJECT_ROOT PACKAGE_TEST_ROOT
    PACKAGE_C_COMPILER PACKAGE_SOURCE_BUILD)
  if(NOT DEFINED ${_required_var} OR "${${_required_var}}" STREQUAL "")
    message(FATAL_ERROR
      "gabbaboy_package_${MODE}: required variable ${_required_var} is missing")
  endif()
endforeach()
foreach(_optional_var IN ITEMS PACKAGE_OSX_ARCHITECTURES PACKAGE_OSX_SYSROOT)
  if(NOT DEFINED ${_optional_var})
    set(${_optional_var} "")
  endif()
endforeach()
if(NOT MODE STREQUAL "modes" AND NOT MODE STREQUAL "controls")
  message(FATAL_ERROR "unsupported GabbaBoy package test mode '${MODE}'")
endif()

string(RANDOM LENGTH 12 ALPHABET 0123456789abcdef _suffix)
set(_scratch "${PACKAGE_TEST_ROOT}/gabbaboy-package-${MODE}-${_suffix}")
if(EXISTS "${_scratch}")
  message(FATAL_ERROR "gabbaboy_package_${MODE}: scratch path already exists")
endif()
file(MAKE_DIRECTORY "${_scratch}")

function(run_checked label timeout_seconds)
  execute_process(
    COMMAND ${ARGN}
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
    TIMEOUT "${timeout_seconds}")
  if(NOT "${_result}" STREQUAL "0")
    message(FATAL_ERROR
      "gabbaboy_package_${MODE}: ${label} failed (${_result})\n${_stdout}\n${_stderr}")
  endif()
  set(_stdout "${_stdout}" PARENT_SCOPE)
  set(_stderr "${_stderr}" PARENT_SCOPE)
endfunction()

function(run_expected_failure label marker timeout_seconds)
  execute_process(
    COMMAND ${ARGN}
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr
    TIMEOUT "${timeout_seconds}")
  set(_output "${_stdout}\n${_stderr}")
  if("${_result}" STREQUAL "0")
    message(FATAL_ERROR
      "gabbaboy_package_${MODE}: ${label} unexpectedly succeeded\n${_output}")
  endif()
  string(FIND "${_output}" "${marker}" _marker_index)
  if(_marker_index EQUAL -1)
    message(FATAL_ERROR
      "gabbaboy_package_${MODE}: ${label} failed before the intended guard '${marker}' (${_result})\n${_output}")
  endif()
endfunction()

function(copy_consumer_inputs destination)
  file(MAKE_DIRECTORY "${destination}")
  foreach(_file IN ITEMS CMakeLists.txt muhtari_disabled.c
      gabbaboy_disabled.c gabbaboy_session.c gabbaboy_fixture.h
      gabbaboy_oracle.h gabbaboy_mbc5_fixture.h gabbaboy_mbc5_oracle.h
      gabbaboy_cgb_mbc5_fixture.h gabbaboy_cgb_mbc5_oracle.h
      gabbaboy_cgb_mbc1_fixture.h gabbaboy_cgb_mbc1_oracle.h
      nesturbator_save_fixture.h)
    file(COPY_FILE
      "${PROJECT_ROOT}/tests/installed-consumer/${_file}"
      "${destination}/${_file}")
  endforeach()
  file(COPY_FILE "${PROJECT_ROOT}/cmake/ExpectGabbaBoyOracleFailure.cmake"
    "${destination}/ExpectGabbaBoyOracleFailure.cmake")
  file(COPY_FILE "${PROJECT_ROOT}/cmake/ExpectGabbaBoySaveRestart.cmake"
    "${destination}/ExpectGabbaBoySaveRestart.cmake")
endfunction()

function(configure_consumer label prefix build)
  run_checked("${label} configure" 60
    "${CMAKE_COMMAND}" -S "${_consumer_source}" -B "${build}"
    "-DEXPECTED_INSTALL_PREFIX=${prefix}"
    "-DEXPECTED_MUHTARI_ENABLED=${_package_muhtari_enabled}"
    "-DEXPECTED_MUHTARI_API_REVISION=${_package_muhtari_API_REVISION}"
    "-DEXPECTED_MUHTARI_VERSION=${_package_muhtari_VERSION}"
    "-DEXPECTED_MUHTARI_SOURCE_REVISION=${_package_muhtari_SOURCE_REVISION}"
    -DEXPECTED_GABBABOY_ENABLED=ON
    ${_enabled_core_expectations}
    -DEXPECTED_GABBABOY_VERSION=0.3.0
    -DEXPECTED_GABBABOY_SOURCE_REVISION=a3f3390451f9a893aa47475f15a722ada86daaa6
    -DLIBFUTURO_CONSUMER_GABBABOY_ONLY=ON
    "-DCMAKE_C_COMPILER=${PACKAGE_C_COMPILER}"
    "-DCMAKE_OSX_ARCHITECTURES=${PACKAGE_OSX_ARCHITECTURES}"
    "-DCMAKE_OSX_SYSROOT=${PACKAGE_OSX_SYSROOT}"
    ${ARGN})
endfunction()

function(install_enabled prefix)
  run_checked("enabled package install" 90
    "${CMAKE_COMMAND}" --install "${PACKAGE_SOURCE_BUILD}"
    --prefix "${prefix}")
  foreach(_artifact IN ITEMS
      "${prefix}/lib/libgabbaboy_core.a"
      "${prefix}/include/gabbaboy/gabbaboy.h"
      "${prefix}/lib/cmake/GabbaBoy/GabbaBoyConfig.cmake"
      "${prefix}/share/licenses/gabbaboy/LICENSE"
      "${prefix}/share/licenses/gabbaboy/THIRD_PARTY_NOTICES.md")
    if(NOT EXISTS "${_artifact}")
      message(FATAL_ERROR
        "gabbaboy_package_${MODE}: enabled artifact is missing: ${_artifact}")
    endif()
  endforeach()
endfunction()

file(STRINGS "${PACKAGE_SOURCE_BUILD}/CMakeCache.txt" _package_muhtari_option
  REGEX "^LIBFUTURO_ENABLE_MUHTARI:BOOL=")
if(_package_muhtari_option STREQUAL "LIBFUTURO_ENABLE_MUHTARI:BOOL=ON")
  set(_package_muhtari_enabled ON)
  foreach(_key IN ITEMS API_REVISION VERSION SOURCE_REVISION)
    file(STRINGS "${PACKAGE_SOURCE_BUILD}/CMakeCache.txt" _value_line
      REGEX "^LIBFUTURO_MUHTARI_CONFIGURED_${_key}:INTERNAL=")
    if(NOT _value_line MATCHES "^LIBFUTURO_MUHTARI_CONFIGURED_${_key}:INTERNAL=(.*)$")
      message(FATAL_ERROR
        "gabbaboy_package_${MODE}: enabled package has no verified Muhtari ${_key}")
    endif()
    set(_package_muhtari_${_key} "${CMAKE_MATCH_1}")
  endforeach()
else()
  set(_package_muhtari_enabled OFF)
  set(_package_muhtari_API_REVISION 0)
  set(_package_muhtari_VERSION "")
  set(_package_muhtari_SOURCE_REVISION "")
endif()

set(_enabled_core_expectations "")
foreach(_core IN ITEMS COGMASTER GENEWHIP)
  file(STRINGS "${PACKAGE_SOURCE_BUILD}/CMakeCache.txt" _core_option
    REGEX "^LIBFUTURO_ENABLE_${_core}:BOOL=ON$")
  if(_core_option)
    list(APPEND _enabled_core_expectations "-DEXPECTED_${_core}_ENABLED=ON")
  else()
    list(APPEND _enabled_core_expectations "-DEXPECTED_${_core}_ENABLED=OFF")
  endif()
endforeach()

file(STRINGS "${PACKAGE_SOURCE_BUILD}/CMakeCache.txt" _gabbaboy_source_line
  REGEX "^GabbaBoy_SOURCE_DIR:STATIC=")
file(STRINGS "${PACKAGE_SOURCE_BUILD}/CMakeCache.txt" _nesturbator_source_line
  REGEX "^nesturbator_SOURCE_DIR:STATIC=")
if(NOT _gabbaboy_source_line MATCHES "^GabbaBoy_SOURCE_DIR:STATIC=(.+)$" OR
   NOT _nesturbator_source_line MATCHES "^nesturbator_SOURCE_DIR:STATIC=(.+)$")
  message(FATAL_ERROR
    "gabbaboy_package_${MODE}: configured dependency source paths are unavailable")
endif()
set(_gabbaboy_source "${CMAKE_MATCH_1}")
set(_nesturbator_source "${CMAKE_MATCH_1}")
# The second regex above overwrote CMAKE_MATCH_1; read each value directly.
string(REGEX REPLACE "^GabbaBoy_SOURCE_DIR:STATIC=" ""
  _gabbaboy_source "${_gabbaboy_source_line}")
string(REGEX REPLACE "^nesturbator_SOURCE_DIR:STATIC=" ""
  _nesturbator_source "${_nesturbator_source_line}")
if(NOT IS_DIRECTORY "${_gabbaboy_source}" OR
   NOT IS_DIRECTORY "${_nesturbator_source}")
  message(FATAL_ERROR
    "gabbaboy_package_${MODE}: dependency sources are unavailable")
endif()

set(_consumer_source "${_scratch}/consumer-source")
copy_consumer_inputs("${_consumer_source}")

if(MODE STREQUAL "modes")
  set(_default_build "${_scratch}/default-build")
  set(_default_prefix "${_scratch}/default-prefix")
  file(MAKE_DIRECTORY "${_default_build}/_deps")
  execute_process(
    COMMAND git clone --local --no-hardlinks "${_nesturbator_source}"
      "${_default_build}/_deps/nesturbator-src"
    RESULT_VARIABLE _copy_result OUTPUT_VARIABLE _copy_output
    ERROR_VARIABLE _copy_error TIMEOUT 60)
  if(NOT "${_copy_result}" STREQUAL "0")
    message(FATAL_ERROR "gabbaboy_package_modes: could not seed the pinned base dependency")
  endif()
  execute_process(
    COMMAND git -C "${_default_build}/_deps/nesturbator-src"
      remote set-url origin "https://github.com/szTheory/nesturbator.git"
    RESULT_VARIABLE _remote_result)
  if(NOT "${_remote_result}" STREQUAL "0")
    message(FATAL_ERROR "gabbaboy_package_modes: could not establish base dependency origin")
  endif()
  run_checked("fresh default-off configure" 300
    "${CMAKE_COMMAND}" -S "${PROJECT_ROOT}" -B "${_default_build}"
    -DCMAKE_BUILD_TYPE=Debug
    "-DCMAKE_C_COMPILER=${PACKAGE_C_COMPILER}"
    "-DCMAKE_OSX_ARCHITECTURES=${PACKAGE_OSX_ARCHITECTURES}"
    "-DCMAKE_OSX_SYSROOT=${PACKAGE_OSX_SYSROOT}"
    -DFETCHCONTENT_FULLY_DISCONNECTED=ON
    -DLIBFUTURO_ENABLE_GABBABOY=OFF
    -DLIBFUTURO_ENABLE_MUHTARI=OFF)
  foreach(_cache_line IN ITEMS
      "LIBFUTURO_ENABLE_GABBABOY:BOOL=OFF"
      "LIBFUTURO_ENABLE_MUHTARI:BOOL=OFF")
    file(STRINGS "${_default_build}/CMakeCache.txt" _found_line
      REGEX "^${_cache_line}")
    if(NOT _found_line STREQUAL _cache_line)
      message(FATAL_ERROR
        "gabbaboy_package_modes: fresh default cache is missing ${_cache_line}")
    endif()
  endforeach()
  if(EXISTS "${_default_build}/_deps/gabbaboy-src")
    message(FATAL_ERROR
      "gabbaboy_package_modes: default-off configure acquired GabbaBoy source")
  endif()
  run_checked("default-off library build" 180
    "${CMAKE_COMMAND}" --build "${_default_build}"
    --target libfuturo --parallel 2)
  run_checked("default-off install" 60
    "${CMAKE_COMMAND}" --install "${_default_build}"
    --prefix "${_default_prefix}")
  foreach(_artifact IN ITEMS
      "${_default_prefix}/include/libfuturo/libfuturo.h"
      "${_default_prefix}/lib/liblibfuturo.a"
      "${_default_prefix}/lib/cmake/libfuturo/libfuturoConfig.cmake")
    if(NOT EXISTS "${_artifact}")
      message(FATAL_ERROR
        "gabbaboy_package_modes: default package is missing ${_artifact}")
    endif()
  endforeach()
  foreach(_artifact IN ITEMS
      "${_default_prefix}/include/gabbaboy/gabbaboy.h"
      "${_default_prefix}/lib/libgabbaboy_core.a"
      "${_default_prefix}/lib/cmake/GabbaBoy"
      "${_default_prefix}/share/licenses/gabbaboy")
    if(EXISTS "${_artifact}")
      message(FATAL_ERROR
        "gabbaboy_package_modes: default package contains optional artifact ${_artifact}")
    endif()
  endforeach()
  run_checked("default-off consumer configure" 60
    "${CMAKE_COMMAND}" -S "${_consumer_source}"
    -B "${_scratch}/default-consumer"
    "-DEXPECTED_INSTALL_PREFIX=${_default_prefix}"
    -DEXPECTED_MUHTARI_ENABLED=OFF
    -DEXPECTED_GABBABOY_ENABLED=OFF
    -DEXPECTED_COGMASTER_ENABLED=OFF
    -DEXPECTED_GENEWHIP_ENABLED=OFF
    -DLIBFUTURO_CONSUMER_PACKAGE_ONLY=ON
    "-DCMAKE_C_COMPILER=${PACKAGE_C_COMPILER}"
    "-DCMAKE_OSX_ARCHITECTURES=${PACKAGE_OSX_ARCHITECTURES}"
    "-DCMAKE_OSX_SYSROOT=${PACKAGE_OSX_SYSROOT}")
  run_checked("default-off public consumer build" 90
    "${CMAKE_COMMAND}" --build "${_scratch}/default-consumer"
    --target gabbaboy_disabled_consumer --parallel 2)
  run_checked("default-off public consumer" 45
    "${CMAKE_CTEST_COMMAND}" --test-dir "${_scratch}/default-consumer"
    -R "^gabbaboy_disabled_consumer$" --verbose --output-on-failure
    --no-tests=error)
  string(FIND "${_stdout}\n${_stderr}"
    "gabbaboy_disabled: unknown-profile=explicit base-profile=usable result=pass"
    _disabled_marker)
  if(_disabled_marker EQUAL -1)
    message(FATAL_ERROR
      "gabbaboy_package_modes: default-off installed consumer omitted its success marker")
  endif()

  set(_pipe_prefix "${_scratch}/enabled|prefix")
  install_enabled("${_pipe_prefix}")
  configure_consumer("pipe-prefix consumer" "${_pipe_prefix}"
    "${_scratch}/pipe-consumer")
  set(_space_prefix "${_scratch}/enabled prefix")
  file(COPY "${_pipe_prefix}/" DESTINATION "${_space_prefix}")
  configure_consumer("space-prefix consumer" "${_space_prefix}"
    "${_scratch}/space-consumer")
  run_checked("space-prefix public consumer build" 90
    "${CMAKE_COMMAND}" --build "${_scratch}/space-consumer"
    --target gabbaboy_installed_consumer --parallel 2)
  run_checked("space-prefix public session" 45
    "${CMAKE_CTEST_COMMAND}" --test-dir "${_scratch}/space-consumer"
    -R "^gabbaboy_installed_session$" --verbose --output-on-failure
    --no-tests=error)

  set(_foreign_dir "${_scratch}/foreign-GabbaBoy")
  file(MAKE_DIRECTORY "${_foreign_dir}")
  file(WRITE "${_foreign_dir}/GabbaBoyConfig.cmake"
    "message(FATAL_ERROR \"foreign GabbaBoy_DIR was selected\")\n")
  configure_consumer("redirect and foreign-directory controls" "${_pipe_prefix}"
    "${_scratch}/foreign-dir-consumer"
    "-DLIBFUTURO_FOREIGN_GABBABOY_DIR=${_foreign_dir}")

  foreach(_conflict IN ITEMS gabbaboy-generic gabbaboy-debug)
    run_checked("${_conflict} preloaded target control" 60
      "${CMAKE_COMMAND}" -S "${_consumer_source}"
      -B "${_scratch}/${_conflict}-consumer"
      "-DEXPECTED_INSTALL_PREFIX=${_pipe_prefix}"
      "-DEXPECTED_MUHTARI_ENABLED=${_package_muhtari_enabled}"
      "-DEXPECTED_MUHTARI_API_REVISION=${_package_muhtari_API_REVISION}"
      "-DEXPECTED_MUHTARI_VERSION=${_package_muhtari_VERSION}"
      "-DEXPECTED_MUHTARI_SOURCE_REVISION=${_package_muhtari_SOURCE_REVISION}"
      -DEXPECTED_GABBABOY_ENABLED=ON
      ${_enabled_core_expectations}
      "-DLIBFUTURO_PRELOADED_CORE_CONFLICT=${_conflict}"
      -DCMAKE_BUILD_TYPE=Debug
      "-DCMAKE_C_COMPILER=${PACKAGE_C_COMPILER}"
      "-DCMAKE_OSX_ARCHITECTURES=${PACKAGE_OSX_ARCHITECTURES}"
      "-DCMAKE_OSX_SYSROOT=${PACKAGE_OSX_SYSROOT}")
    string(FIND "${_stdout}\n${_stderr}"
      "core_identity_conflict: core=${_conflict} rejected=pass"
      _conflict_marker)
    if(_conflict_marker EQUAL -1)
      message(FATAL_ERROR
        "gabbaboy_package_modes: ${_conflict} control omitted its rejection marker")
    endif()
  endforeach()
  message(STATUS
    "gabbaboy_package_modes: fresh-default=off,unacquired,unlinked enabled=pipe,space redirect,foreign-dir=ignored result=pass")
  file(REMOVE_RECURSE "${_scratch}")
  return()
endif()

set(_enabled_prefix "${_scratch}/enabled-prefix")
install_enabled("${_enabled_prefix}")

# A missing optional archive or package config makes the enabled SDK fail
# closed during its direct colocated include.
foreach(_missing IN ITEMS archive config)
  set(_broken_prefix "${_scratch}/missing-${_missing}-prefix")
  file(COPY "${_enabled_prefix}/" DESTINATION "${_broken_prefix}")
  if(_missing STREQUAL "archive")
    file(REMOVE "${_broken_prefix}/lib/libgabbaboy_core.a")
    set(_expected_marker "libgabbaboy_core.a")
  else()
    file(REMOVE_RECURSE "${_broken_prefix}/lib/cmake/GabbaBoy")
    set(_expected_marker "The colocated GabbaBoy package is missing")
  endif()
  run_expected_failure("missing-${_missing} package" "${_expected_marker}"
    60 "${CMAKE_COMMAND}" -S "${_consumer_source}"
    -B "${_scratch}/missing-${_missing}-consumer"
    "-DEXPECTED_INSTALL_PREFIX=${_broken_prefix}"
    "-DEXPECTED_MUHTARI_ENABLED=${_package_muhtari_enabled}"
    "-DEXPECTED_MUHTARI_API_REVISION=${_package_muhtari_API_REVISION}"
    "-DEXPECTED_MUHTARI_VERSION=${_package_muhtari_VERSION}"
    "-DEXPECTED_MUHTARI_SOURCE_REVISION=${_package_muhtari_SOURCE_REVISION}"
    -DEXPECTED_GABBABOY_ENABLED=ON
    ${_enabled_core_expectations}
    -DEXPECTED_GABBABOY_VERSION=0.3.0
    -DEXPECTED_GABBABOY_SOURCE_REVISION=a3f3390451f9a893aa47475f15a722ada86daaa6
    -DLIBFUTURO_CONSUMER_GABBABOY_ONLY=ON
    "-DCMAKE_C_COMPILER=${PACKAGE_C_COMPILER}"
    "-DCMAKE_OSX_ARCHITECTURES=${PACKAGE_OSX_ARCHITECTURES}"
    "-DCMAKE_OSX_SYSROOT=${PACKAGE_OSX_SYSROOT}")
endforeach()

# Source overrides remain closed even when the override is a disposable copy.
set(_override_dir "${_scratch}/source-override")
file(MAKE_DIRECTORY "${_override_dir}")
run_expected_failure("source override gate"
  "FETCHCONTENT_SOURCE_DIR_GABBABOY is not allowed" 60
  "${CMAKE_COMMAND}" -S "${PROJECT_ROOT}"
  -B "${_scratch}/override-build"
  -DLIBFUTURO_ENABLE_GABBABOY=ON
  "-DFETCHCONTENT_SOURCE_DIR_GABBABOY=${_override_dir}"
  "-DCMAKE_C_COMPILER=${PACKAGE_C_COMPILER}"
  "-DCMAKE_OSX_ARCHITECTURES=${PACKAGE_OSX_ARCHITECTURES}"
  "-DCMAKE_OSX_SYSROOT=${PACKAGE_OSX_SYSROOT}")

function(clone_dependency source destination expected_origin)
  get_filename_component(_destination_parent "${destination}" DIRECTORY)
  file(MAKE_DIRECTORY "${_destination_parent}")
  execute_process(COMMAND git clone --local --no-hardlinks "${source}"
      "${destination}"
    RESULT_VARIABLE _clone_result OUTPUT_VARIABLE _clone_output
    ERROR_VARIABLE _clone_error TIMEOUT 60)
  if(NOT "${_clone_result}" STREQUAL "0")
    message(FATAL_ERROR
      "gabbaboy_package_controls: disposable source clone failed\n${_clone_output}\n${_clone_error}")
  endif()
  execute_process(COMMAND git -C "${destination}" remote set-url origin
      "${expected_origin}"
    RESULT_VARIABLE _remote_result)
  if(NOT "${_remote_result}" STREQUAL "0")
    message(FATAL_ERROR
      "gabbaboy_package_controls: could not set disposable origin")
  endif()
endfunction()

function(configure_tampered_source name expected_marker mutation)
  set(_build "${_scratch}/tampered-${name}-build")
  set(_deps "${_build}/_deps")
  set(_gbb_copy "${_deps}/gabbaboy-src")
  clone_dependency("${_nesturbator_source}" "${_deps}/nesturbator-src"
    "https://github.com/szTheory/nesturbator.git")
  clone_dependency("${_gabbaboy_source}" "${_gbb_copy}"
    "https://github.com/szTheory/gabbaboy.git")
  if(mutation STREQUAL "origin")
    execute_process(COMMAND git -C "${_gbb_copy}" remote set-url origin
        "https://example.invalid/foreign-gabbaboy.git"
      RESULT_VARIABLE _mutation_result)
  elseif(mutation STREQUAL "revision")
    execute_process(COMMAND git -c user.name=Control -c user.email=control@example.invalid
        -C "${_gbb_copy}" commit --allow-empty -m "tampered package-control revision"
      RESULT_VARIABLE _mutation_result OUTPUT_VARIABLE _mutation_output
      ERROR_VARIABLE _mutation_error TIMEOUT 30)
  elseif(mutation STREQUAL "worktree")
    file(APPEND "${_gbb_copy}/include/gabbaboy/gabbaboy.h"
      "\n/* package-control dirty-tree sentinel */\n")
    set(_mutation_result 0)
  else()
    message(FATAL_ERROR "unknown disposable source mutation '${mutation}'")
  endif()
  if(NOT "${_mutation_result}" STREQUAL "0")
    message(FATAL_ERROR
      "gabbaboy_package_controls: source mutation setup failed for ${name}")
  endif()
  run_expected_failure("tampered-${name} source"
    "${expected_marker}" 90
    "${CMAKE_COMMAND}" -S "${PROJECT_ROOT}" -B "${_build}"
    -DCMAKE_BUILD_TYPE=Debug
    "-DCMAKE_C_COMPILER=${PACKAGE_C_COMPILER}"
    "-DCMAKE_OSX_ARCHITECTURES=${PACKAGE_OSX_ARCHITECTURES}"
    "-DCMAKE_OSX_SYSROOT=${PACKAGE_OSX_SYSROOT}"
    -DFETCHCONTENT_FULLY_DISCONNECTED=ON
    "-DFETCHCONTENT_BASE_DIR=${_deps}"
    -DLIBFUTURO_ENABLE_GABBABOY=ON
    -DLIBFUTURO_ENABLE_MUHTARI=OFF)
endfunction()

configure_tampered_source(origin
  "Expected gabbaboy public origin" origin)
configure_tampered_source(revision
  "Expected gabbaboy a3f3390451f9a893aa47475f15a722ada86daaa6" revision)
configure_tampered_source(worktree
  "Pinned gabbaboy source must be clean" worktree)

message(STATUS
  "gabbaboy_package_controls: missing-archive,missing-config,source-override,tampered-origin,revision,worktree rejected result=pass")
file(REMOVE_RECURSE "${_scratch}")
