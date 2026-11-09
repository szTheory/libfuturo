cmake_minimum_required(VERSION 3.25)

if(LIBFUTURO_WEB_GRAPH_ONLY)
  project(libfuturo_web_package_graph_check NONE)

  if(NOT DEFINED LIBFUTURO_WEB_BUILD_DIR OR
     NOT DEFINED LIBFUTURO_WEB_SOURCE_DIR)
    message(FATAL_ERROR
      "The web graph check requires the configured build and source directories")
  endif()

  foreach(_required_graph_file IN ITEMS
      "${LIBFUTURO_WEB_BUILD_DIR}/CMakeCache.txt"
      "${LIBFUTURO_WEB_BUILD_DIR}/CMakeFiles/TargetDirectories.txt"
      "${LIBFUTURO_WEB_BUILD_DIR}/compile_commands.json"
      "${LIBFUTURO_WEB_ARCHIVE}")
    if(NOT EXISTS "${_required_graph_file}")
      message(FATAL_ERROR
        "The web graph check is missing generated evidence: ${_required_graph_file}")
    endif()
  endforeach()

  file(READ "${LIBFUTURO_WEB_BUILD_DIR}/CMakeCache.txt" _web_cache)
  file(READ "${LIBFUTURO_WEB_BUILD_DIR}/CMakeFiles/TargetDirectories.txt"
    _web_target_directories)
  file(READ "${LIBFUTURO_WEB_BUILD_DIR}/compile_commands.json"
    _web_compile_commands)

  foreach(_web_graph_text IN ITEMS
      _web_cache _web_target_directories _web_compile_commands)
    if("${${_web_graph_text}}" MATCHES "[Nn]esturbator")
      message(FATAL_ERROR
        "The browser configure/build graph exposes Nesturbator in ${_web_graph_text}")
    endif()
  endforeach()

  foreach(_forbidden_fetch_path IN ITEMS
      "${LIBFUTURO_WEB_BUILD_DIR}/_deps/nesturbator-src"
      "${LIBFUTURO_WEB_BUILD_DIR}/_deps/nesturbator-build")
    if(EXISTS "${_forbidden_fetch_path}")
      message(FATAL_ERROR
        "The browser build fetched a forbidden Nesturbator directory: ${_forbidden_fetch_path}")
    endif()
  endforeach()

  foreach(_required_source IN ITEMS
      "${LIBFUTURO_WEB_SOURCE_DIR}/src/synthetic.c"
      "${LIBFUTURO_WEB_SOURCE_DIR}/src/muhtari_adapter.c")
    string(FIND "${_web_compile_commands}" "${_required_source}" _source_index)
    if(_source_index EQUAL -1)
      message(FATAL_ERROR
        "The browser target did not configure required LibFuturo source ${_required_source}")
    endif()
  endforeach()

  file(GLOB _web_target_metadata
    "${LIBFUTURO_WEB_BUILD_DIR}/CMakeFiles/libfuturo_web.dir/*")
  foreach(_metadata_file IN LISTS _web_target_metadata)
    if(NOT IS_DIRECTORY "${_metadata_file}")
      file(READ "${_metadata_file}" _metadata_contents)
      if(_metadata_contents MATCHES "[Nn]esturbator")
        message(FATAL_ERROR
          "The browser target metadata contains a Nesturbator reference: ${_metadata_file}")
      endif()
    endif()
  endforeach()

  if(NOT LIBFUTURO_WEB_NM OR NOT EXISTS "${LIBFUTURO_WEB_NM}")
    message(FATAL_ERROR "The web graph check needs the configured nm tool")
  endif()
  execute_process(
    COMMAND "${LIBFUTURO_WEB_NM}" -g "${LIBFUTURO_WEB_ARCHIVE}"
    RESULT_VARIABLE _web_nm_result
    OUTPUT_VARIABLE _web_archive_symbols
    ERROR_VARIABLE _web_nm_error)
  if(NOT _web_nm_result EQUAL 0)
    message(FATAL_ERROR
      "Could not inspect the browser archive symbols: ${_web_nm_error}")
  endif()
  if(_web_archive_symbols MATCHES "[Nn]esturbator")
    message(FATAL_ERROR
      "The browser archive exposes a Nesturbator dispatcher reference")
  endif()

  message(STATUS
    "web_package_graph: Muhtari-only target and compile graph; Nesturbator absent; result=pass")
  return()
endif()

message(FATAL_ERROR "Installed browser package checks are added by the package task")
