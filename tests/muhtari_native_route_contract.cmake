if(DEFINED _MUHTARI_NATIVE_ROUTE_CASE)
  if(NOT DEFINED PROJECT_ROOT OR NOT IS_DIRECTORY "${PROJECT_ROOT}")
    message(FATAL_ERROR "PROJECT_ROOT must name the LibFuturo checkout")
  endif()
  if(NOT DEFINED PROBE_PATH)
    set(PROBE_PATH "${PROJECT_ROOT}/cmake/MuhtariProbe.cmake")
  endif()
  set(LIBFUTURO_MUHTARI_API_REVISION "${_CASE_API}")
  set(LIBFUTURO_BUILD_WEB "${_CASE_WEB}")
  file(READ "${PROBE_PATH}" _probe_contents)
  string(FIND "${_probe_contents}"
    "\nif(DEFINED FETCHCONTENT_SOURCE_DIR_MUHTARI" _acquisition_boundary)
  if(_acquisition_boundary LESS 0)
    message(FATAL_ERROR
      "muhtari_api8_native_route_contract: probe acquisition boundary was not found")
  endif()
  string(SUBSTRING "${_probe_contents}" 0 ${_acquisition_boundary}
    _selector_prefix)
  cmake_language(EVAL CODE "${_selector_prefix}")

  if(NOT _muhtari_commit STREQUAL _EXPECTED_COMMIT)
    message(FATAL_ERROR
      "muhtari_api8_native_route_contract: ${_MUHTARI_NATIVE_ROUTE_CASE} selected source commit mismatch; expected '${_EXPECTED_COMMIT}', got '${_muhtari_commit}'")
  endif()
  if(NOT _muhtari_expected_version STREQUAL _EXPECTED_VERSION)
    message(FATAL_ERROR
      "muhtari_api8_native_route_contract: ${_MUHTARI_NATIVE_ROUTE_CASE} selected version mismatch; expected '${_EXPECTED_VERSION}', got '${_muhtari_expected_version}'")
  endif()
  message(STATUS
    "muhtari_api8_native_route_contract: selector ${_MUHTARI_NATIVE_ROUTE_CASE} verified")
  return()
endif()

if(NOT DEFINED PROJECT_ROOT OR NOT IS_DIRECTORY "${PROJECT_ROOT}")
  message(FATAL_ERROR "PROJECT_ROOT must name the LibFuturo checkout")
endif()
get_filename_component(PROJECT_ROOT "${PROJECT_ROOT}" ABSOLUTE)
if(NOT DEFINED BUILD_DIR OR NOT IS_DIRECTORY "${BUILD_DIR}")
  message(FATAL_ERROR "BUILD_DIR must name a configured API 8 build")
endif()
set(_contract_script "${CMAKE_CURRENT_LIST_FILE}")
set(_probe_path "${PROJECT_ROOT}/cmake/MuhtariProbe.cmake")
set(_native_api8_commit "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a")
set(_web_api8_commit "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a")
set(_api7_commit "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")

function(run_selector_case name api web expected_commit expected_version
    expected_failure expected_diagnostic probe_path)
  execute_process(
    COMMAND "${CMAKE_COMMAND}"
      "-DPROJECT_ROOT=${PROJECT_ROOT}"
      "-DPROBE_PATH=${probe_path}"
      "-D_MUHTARI_NATIVE_ROUTE_CASE=${name}"
      "-D_CASE_API=${api}"
      "-D_CASE_WEB=${web}"
      "-D_EXPECTED_COMMIT=${expected_commit}"
      "-D_EXPECTED_VERSION=${expected_version}"
      -P "${_contract_script}"
    RESULT_VARIABLE _result
    OUTPUT_VARIABLE _stdout
    ERROR_VARIABLE _stderr)
  set(_output "${_stdout}${_stderr}")
  string(REGEX REPLACE "[\r\n\t ]+" " " _normalized_output "${_output}")
  if(expected_failure)
    if(_result EQUAL 0)
      message(FATAL_ERROR
        "muhtari_api8_native_route_contract: ${name} mutation unexpectedly passed")
    endif()
    if(NOT _normalized_output MATCHES "${expected_diagnostic}")
      message(FATAL_ERROR
        "muhtari_api8_native_route_contract: ${name} failed for the wrong reason:\n${_output}")
    endif()
  elseif(NOT _result EQUAL 0)
    message(FATAL_ERROR
      "muhtari_api8_native_route_contract: ${name} selector failed:\n${_output}")
  endif()
endfunction()

run_selector_case(native-api8 8 OFF "${_native_api8_commit}" 0.12.0
  FALSE "" "${_probe_path}")
run_selector_case(web-api8 8 ON "${_web_api8_commit}" 0.12.0
  FALSE "" "${_probe_path}")
run_selector_case(native-api7 7 OFF "${_api7_commit}" 0.10.0
  FALSE "" "${_probe_path}")
run_selector_case(invalid-api 9 OFF "" "" TRUE
  "LIBFUTURO_MUHTARI_API_REVISION must be exactly 7 or 8" "${_probe_path}")

file(READ "${PROJECT_ROOT}/tests/installed-consumer/relocate-consumer.sh"
  _generic_relocation_script)
set(_generic_api8_tuple
  "8:0.12.0:${_native_api8_commit})")
string(FIND "${_generic_relocation_script}" "${_generic_api8_tuple}"
  _generic_api8_tuple_position)
if(_generic_api8_tuple_position LESS 0 OR
   _generic_relocation_script MATCHES
     "8:0\\.11\\.1:d58f125297c4d63a7a8108112a5eafff6f53a76a")
  message(FATAL_ERROR
    "muhtari_api8_native_route_contract: generic relocated consumer must accept only the current API 8 version/source tuple")
endif()

set(_mutation_dir "${BUILD_DIR}/muhtari-native-route-contract")
file(MAKE_DIRECTORY "${_mutation_dir}")
file(READ "${_probe_path}" _original_probe)
set(_wrong_native_assignment
  "set(_muhtari_commit \"${_native_api8_commit}\")")
string(FIND "${_original_probe}" "${_wrong_native_assignment}"
  _native_assignment_position)
if(_native_assignment_position LESS 0)
  message(FATAL_ERROR
    "muhtari_api8_native_route_contract: expected native API 8 pin is not in the production selector")
endif()
string(REPLACE "${_wrong_native_assignment}"
  "set(_muhtari_commit \"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\")"
  _wrong_native_probe "${_original_probe}")
set(_wrong_native_probe_path "${_mutation_dir}/wrong-native-pin.cmake")
file(WRITE "${_wrong_native_probe_path}" "${_wrong_native_probe}")
run_selector_case(wrong-native-pin 8 OFF "${_native_api8_commit}" 0.12.0
  TRUE "selected source commit" "${_wrong_native_probe_path}")

set(_stale_web_assignment
  "set(_muhtari_commit \"${_web_api8_commit}\")")
string(FIND "${_original_probe}" "${_stale_web_assignment}"
  _web_assignment_position)
if(_web_assignment_position LESS 0)
  message(FATAL_ERROR
    "muhtari_api8_native_route_contract: current web API 8 pin is not in the production selector")
endif()
set(_stale_web_commit "d58f125297c4d63a7a8108112a5eafff6f53a76a")
string(REPLACE "${_stale_web_assignment}"
  "set(_muhtari_commit \"${_stale_web_commit}\")"
  _stale_web_probe "${_original_probe}")
string(REPLACE "set(_muhtari_expected_version \"0.12.0\")"
  "set(_muhtari_expected_version \"0.11.1\")"
  _stale_web_probe "${_stale_web_probe}")
set(_stale_web_probe_path "${_mutation_dir}/stale-web-pin.cmake")
file(WRITE "${_stale_web_probe_path}" "${_stale_web_probe}")
run_selector_case(stale-web-api8-pin 8 ON
  "${_web_api8_commit}" 0.12.0 TRUE "selected source commit"
  "${_stale_web_probe_path}")

file(READ "${PROJECT_ROOT}/src/muhtari_adapter.c" _adapter_source_text)
string(FIND "${_adapter_source_text}" "#if defined(__linux__)" _linux_guard)
string(FIND "${_adapter_source_text}" "#define _POSIX_C_SOURCE 200809L"
  _posix_definition)
string(FIND "${_adapter_source_text}" "#elif _POSIX_C_SOURCE < 200809L"
  _posix_minimum)
string(FIND "${_adapter_source_text}" "incompatible _POSIX_C_SOURCE"
  _posix_diagnostic)
string(FIND "${_adapter_source_text}" "#if defined(__EMSCRIPTEN__)"
  _emscripten_guard)
string(FIND "${_adapter_source_text}" "#include" _first_include)
string(FIND "${_adapter_source_text}" "clock_gettime(CLOCK_MONOTONIC"
  _monotonic_clock)
if(NOT _linux_guard EQUAL 0 OR
   _posix_definition LESS 0 OR
   _posix_minimum LESS 0 OR
   _posix_diagnostic LESS 0 OR
   _emscripten_guard LESS _posix_diagnostic OR
   _first_include LESS _emscripten_guard OR
   _monotonic_clock LESS 0)
  message(FATAL_ERROR
    "muhtari_api8_native_route_contract: Linux POSIX guard must be first, private, clear on incompatible values, and precede all includes while retaining the monotonic clock")
endif()

file(READ "${PROJECT_ROOT}/CMakeLists.txt" _root_cmake)
if(NOT _root_cmake MATCHES "set\\(CMAKE_C_STANDARD 17\\)" OR
   NOT _root_cmake MATCHES "set\\(CMAKE_C_EXTENSIONS OFF\\)")
  message(FATAL_ERROR
    "muhtari_api8_native_route_contract: strict C17 with extensions disabled is required")
endif()

file(READ "${PROJECT_ROOT}/scripts/check-muhtari-api8.sh" _native_checker)
foreach(_target_check_marker IN ITEMS
    "CMAKE_TOOLCHAIN_FILE"
    "CMAKE_C_COMPILER_TARGET"
    "CMAKE_CROSSCOMPILING_EMULATOR"
    "ELF64"
    "Advanced Micro Devices X86-64"
    "-archs"
    "\"$TARGET_OS\" \"$TARGET_ARCH\"")
  string(FIND "${_native_checker}" "${_target_check_marker}"
    _target_check_marker_position)
  if(_target_check_marker_position LESS 0)
    message(FATAL_ERROR
      "muhtari_api8_native_route_contract: canonical checker is missing target verification marker '${_target_check_marker}'")
  endif()
endforeach()

set(_consumer_binary "${BUILD_DIR}/muhtari_api8_consumer")
if(NOT EXISTS "${_consumer_binary}")
  message(FATAL_ERROR
    "muhtari_api8_native_route_contract: public consumer executable is missing")
endif()
if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
  find_program(_readelf_program NAMES readelf REQUIRED)
  execute_process(
    COMMAND "${_readelf_program}" -h "${_consumer_binary}"
    RESULT_VARIABLE _target_inspection_result
    OUTPUT_VARIABLE _target_header
    ERROR_VARIABLE _target_inspection_error)
  if(NOT _target_inspection_result EQUAL 0 OR
     NOT _target_header MATCHES "Class:[ \t]+ELF64" OR
     NOT _target_header MATCHES
       "Machine:[ \t]+Advanced Micro Devices X86-64")
    message(FATAL_ERROR
      "muhtari_api8_native_route_contract: consumer must be an ELF64 Linux/x86_64 executable; inspection failed: ${_target_inspection_error}${_target_header}")
  endif()
elseif(CMAKE_HOST_SYSTEM_NAME STREQUAL "Darwin")
  find_program(_xcrun_program NAMES xcrun REQUIRED)
  execute_process(
    COMMAND "${_xcrun_program}" --find lipo
    RESULT_VARIABLE _lipo_lookup_result
    OUTPUT_VARIABLE _lipo_program
    ERROR_VARIABLE _lipo_lookup_error
    OUTPUT_STRIP_TRAILING_WHITESPACE)
  if(NOT _lipo_lookup_result EQUAL 0 OR NOT _lipo_program)
    message(FATAL_ERROR
      "muhtari_api8_native_route_contract: cannot find lipo for native consumer inspection: ${_lipo_lookup_error}")
  endif()
  execute_process(
    COMMAND "${_lipo_program}" -archs "${_consumer_binary}"
    RESULT_VARIABLE _target_inspection_result
    OUTPUT_VARIABLE _target_architectures
    ERROR_VARIABLE _target_inspection_error
    OUTPUT_STRIP_TRAILING_WHITESPACE)
  if(NOT _target_inspection_result EQUAL 0 OR
     NOT _target_architectures STREQUAL "arm64")
    message(FATAL_ERROR
      "muhtari_api8_native_route_contract: consumer must contain only the native arm64 slice; inspection failed: ${_target_inspection_error}${_target_architectures}")
  endif()
else()
  message(FATAL_ERROR
    "muhtari_api8_native_route_contract: unsupported host system ${CMAKE_HOST_SYSTEM_NAME}")
endif()

set(_cache_file "${BUILD_DIR}/CMakeCache.txt")
if(NOT EXISTS "${_cache_file}")
  message(FATAL_ERROR "Configured API 8 CMake cache is missing")
endif()
file(STRINGS "${_cache_file}" _api8_cache_line
  REGEX "^LIBFUTURO_MUHTARI_API_REVISION:STRING=8$")
if(NOT _api8_cache_line)
  message(FATAL_ERROR "BUILD_DIR is not configured for Muhtari API 8")
endif()

set(_compile_commands_file "${BUILD_DIR}/compile_commands.json")
if(NOT EXISTS "${_compile_commands_file}")
  message(FATAL_ERROR "CMAKE_EXPORT_COMPILE_COMMANDS output is missing")
endif()
file(READ "${_compile_commands_file}" _compile_commands)
string(JSON _compile_count LENGTH "${_compile_commands}")
math(EXPR _compile_last "${_compile_count} - 1")
set(_adapter_compiler "")
set(_adapter_directory "")
set(_adapter_args "")
set(_consumer_command "")
foreach(_index RANGE 0 ${_compile_last})
  string(JSON _directory GET "${_compile_commands}" ${_index} directory)
  string(JSON _source GET "${_compile_commands}" ${_index} file)
  get_filename_component(_source_absolute "${_source}" ABSOLUTE
    BASE_DIR "${_directory}")
  string(JSON _command ERROR_VARIABLE _command_error GET
    "${_compile_commands}" ${_index} command)
  if(_command_error)
    message(FATAL_ERROR
      "Unable to read compiler command from compile_commands.json: ${_command_error}")
  endif()
  if(_source_absolute STREQUAL "${PROJECT_ROOT}/src/muhtari_adapter.c")
    separate_arguments(_parsed_command NATIVE_COMMAND "${_command}")
    list(POP_FRONT _parsed_command _adapter_compiler)
    set(_adapter_directory "${_directory}")
    set(_drop_next FALSE)
    foreach(_argument IN LISTS _parsed_command)
      if(_drop_next)
        set(_drop_next FALSE)
      elseif(_argument STREQUAL "-o")
        set(_drop_next TRUE)
      elseif(_argument STREQUAL "-c" OR
             _argument STREQUAL "${_source}" OR
             _argument STREQUAL "${_source_absolute}")
      else()
        list(APPEND _adapter_args "${_argument}")
      endif()
    endforeach()
  elseif(_source_absolute STREQUAL
      "${PROJECT_ROOT}/tests/installed-consumer/muhtari_snapshot.c")
    set(_consumer_command "${_command}")
  endif()
endforeach()
if(NOT _adapter_compiler OR NOT _adapter_directory OR NOT _adapter_args)
  message(FATAL_ERROR
    "The API 8 adapter compile command is missing from compile_commands.json")
endif()
if(NOT _consumer_command)
  message(FATAL_ERROR
    "The API 8 public consumer compile command is missing from compile_commands.json")
endif()
foreach(_argument IN LISTS _adapter_args)
  if(_argument MATCHES "^-D_POSIX_C_SOURCE(=|$)")
    message(FATAL_ERROR
      "_POSIX_C_SOURCE must remain private to src/muhtari_adapter.c")
  endif()
endforeach()
if(_consumer_command MATCHES "-D_POSIX_C_SOURCE(=|$)")
  message(FATAL_ERROR
    "_POSIX_C_SOURCE must not be a public consumer compile definition")
endif()
if(NOT "${_adapter_args}" MATCHES "-std=c17" OR
   "${_adapter_args}" MATCHES "-std=gnu17")
  message(FATAL_ERROR
    "The adapter must use strict C17 with compiler extensions disabled")
endif()

if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
  get_filename_component(_adapter_absolute
    "${PROJECT_ROOT}/src/muhtari_adapter.c" ABSOLUTE)
  function(check_adapter_syntax label posix_level expect_success)
    set(_arguments ${_adapter_args})
    if(NOT posix_level STREQUAL "")
      list(APPEND _arguments "-D_POSIX_C_SOURCE=${posix_level}")
    endif()
    list(APPEND _arguments -fsyntax-only "${_adapter_absolute}")
    execute_process(
      COMMAND "${_adapter_compiler}" ${_arguments}
      WORKING_DIRECTORY "${_adapter_directory}"
      RESULT_VARIABLE _compile_result
      OUTPUT_VARIABLE _compile_stdout
      ERROR_VARIABLE _compile_stderr)
    set(_compile_output "${_compile_stdout}${_compile_stderr}")
    if(expect_success)
      if(NOT _compile_result EQUAL 0)
        message(FATAL_ERROR
          "muhtari_api8_native_route_contract: Linux ${label} syntax compile failed:\n${_compile_output}")
      endif()
    else()
      if(_compile_result EQUAL 0 OR
         NOT _compile_output MATCHES "incompatible _POSIX_C_SOURCE")
        message(FATAL_ERROR
          "muhtari_api8_native_route_contract: Linux ${label} predefinition was not rejected with the intended diagnostic:\n${_compile_output}")
      endif()
    endif()
  endfunction()
  check_adapter_syntax(absent "" TRUE)
  check_adapter_syntax(compatible 200809L TRUE)
  check_adapter_syntax(incompatible 199309L FALSE)
  set(_linux_compile_status "pass")
else()
  set(_linux_compile_status "deferred-to-linux-target")
endif()

message(STATUS
  "muhtari_api8_native_route_contract: selectors, private Linux POSIX declarations, and mutation controls verified (Linux syntax controls=${_linux_compile_status})")
