cmake_minimum_required(VERSION 3.25)
project(libfuturo VERSION 0.4.0 LANGUAGES C)

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
include(CTest)
include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

option(LIBFUTURO_ENABLE_MUHTARI
  "Build and install the optional Muhtari profile" OFF)
option(LIBFUTURO_ENABLE_GABBABOY
  "Build and install the optional GabbaBoy DMG profile" OFF)
option(LIBFUTURO_ENABLE_COGMASTER
  "Build the optional Cogmaster SMS II profile on macOS arm64" OFF)
option(LIBFUTURO_ENABLE_GENEWHIP
  "Build the optional Genewhip Genesis profile on macOS arm64" OFF)
option(LIBFUTURO_ENABLE_TWENTYSIXHUNDO
  "Build the optional twentysixhundo provider on macOS arm64" OFF)
option(LIBFUTURO_ENABLE_COLECOLOCO
  "Build the optional ColecoLoco provider on macOS arm64" OFF)
option(LIBFUTURO_BUILD_WEB
  "Build the opt-in Emscripten package for the exact selected Muhtari API profiles" OFF)
# Keep native-only options out of the browser configure graph: the product
# boundary check requires the browser cache to carry no Nesturbator reference.
if(NOT LIBFUTURO_BUILD_WEB)
  option(LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE
    "Use the exact Nesturbator v0.1.35 macOS arm64 release package experimentally" OFF)
  set(LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE "" CACHE FILEPATH
    "Exact Nesturbator v0.1.35 macOS arm64 release ZIP")
  # FILEPATH cache conversion can open a FIFO before the bounded receipt reader.
  set(LIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT "" CACHE STRING
    "Paired immutable Nesturbator v0.1.35 provider release receipt")
endif()

if(LIBFUTURO_ENABLE_TWENTYSIXHUNDO OR LIBFUTURO_ENABLE_COLECOLOCO)
  if(LIBFUTURO_BUILD_WEB OR LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE OR
     NOT CMAKE_SYSTEM_NAME STREQUAL "Darwin" OR
     (CMAKE_OSX_ARCHITECTURES AND NOT CMAKE_OSX_ARCHITECTURES STREQUAL "arm64") OR
     (NOT CMAKE_OSX_ARCHITECTURES AND NOT CMAKE_SYSTEM_PROCESSOR STREQUAL "arm64"))
    message(FATAL_ERROR "The Wave 2 providers require the ordinary Darwin arm64 SDK build")
  endif()
endif()

if(LIBFUTURO_ENABLE_COGMASTER)
  if(LIBFUTURO_BUILD_WEB)
    message(FATAL_ERROR
      "LIBFUTURO_ENABLE_COGMASTER is native-only and cannot be combined with LIBFUTURO_BUILD_WEB")
  endif()
  if(LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE)
    message(FATAL_ERROR
      "LIBFUTURO_ENABLE_COGMASTER cannot be combined with the Nesturbator experimental package route")
  endif()
  if(NOT APPLE OR NOT CMAKE_SYSTEM_NAME STREQUAL "Darwin")
    message(FATAL_ERROR
      "LIBFUTURO_ENABLE_COGMASTER requires a Darwin target")
  endif()
  if(CMAKE_OSX_ARCHITECTURES)
    if(NOT CMAKE_OSX_ARCHITECTURES STREQUAL "arm64")
      message(FATAL_ERROR
        "LIBFUTURO_ENABLE_COGMASTER requires CMAKE_OSX_ARCHITECTURES=arm64 (got '${CMAKE_OSX_ARCHITECTURES}')")
    endif()
  elseif(NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(arm64|aarch64)$")
    message(FATAL_ERROR
      "LIBFUTURO_ENABLE_COGMASTER requires a Darwin arm64 target (got '${CMAKE_SYSTEM_PROCESSOR}')")
  endif()

  include(cmake/CorePins.cmake)
  string(LENGTH "${LF_COGMASTER_ARCHIVE_SHA256}" _cogmaster_sha256_length)
  if(NOT LF_COGMASTER_TAG STREQUAL "v0.31.0" OR
     NOT LF_COGMASTER_ARCHIVE_NAME STREQUAL
       "cogmaster-library-macos-arm64.zip" OR
     NOT LF_COGMASTER_ARCHIVE_SIZE STREQUAL "148558" OR
     NOT _cogmaster_sha256_length EQUAL 64 OR
     NOT LF_COGMASTER_ARCHIVE_SHA256 MATCHES "^[0-9a-f]+$" OR
     NOT LF_COGMASTER_LIBRARY_VERSION MATCHES "^[0-9]+\\.[0-9]+\\.[0-9]+$")
    message(FATAL_ERROR
      "Cogmaster pin inputs are malformed; verify cmake/CorePins.cmake before enabling the profile")
  endif()
  string(REPLACE "." ";" _cogmaster_version_parts
    "${LF_COGMASTER_LIBRARY_VERSION}")
  list(LENGTH _cogmaster_version_parts _cogmaster_version_part_count)
  if(NOT _cogmaster_version_part_count EQUAL 3)
    message(FATAL_ERROR "Cogmaster library version must be major.minor.patch")
  endif()
  list(GET _cogmaster_version_parts 0 LF_COGMASTER_LIBRARY_MAJOR)
  list(GET _cogmaster_version_parts 1 LF_COGMASTER_LIBRARY_MINOR)
  list(GET _cogmaster_version_parts 2 LF_COGMASTER_LIBRARY_PATCH)

  set(_cogmaster_root "${CMAKE_BINARY_DIR}/_deps/cogmaster-${LF_COGMASTER_TAG}")
  set(_cogmaster_archive "${_cogmaster_root}/${LF_COGMASTER_ARCHIVE_NAME}")
  set(_cogmaster_extract "${_cogmaster_root}/verified")
  file(MAKE_DIRECTORY "${_cogmaster_root}")
  if(EXISTS "${_cogmaster_archive}")
    file(SHA256 "${_cogmaster_archive}" _cogmaster_existing_sha256)
    if(NOT _cogmaster_existing_sha256 STREQUAL LF_COGMASTER_ARCHIVE_SHA256)
      message(FATAL_ERROR
        "Existing Cogmaster archive at ${_cogmaster_archive} does not match the pinned SHA-256")
    endif()
  else()
    set(_cogmaster_url
      "https://github.com/szTheory/cogmaster/releases/download/${LF_COGMASTER_TAG}/${LF_COGMASTER_ARCHIVE_NAME}")
    file(DOWNLOAD "${_cogmaster_url}" "${_cogmaster_archive}"
      EXPECTED_HASH "SHA256=${LF_COGMASTER_ARCHIVE_SHA256}"
      TLS_VERIFY ON STATUS _cogmaster_download_status)
    list(GET _cogmaster_download_status 0 _cogmaster_download_result)
    if(NOT _cogmaster_download_result EQUAL 0)
      list(GET _cogmaster_download_status 1 _cogmaster_download_error)
      message(FATAL_ERROR
        "Could not download the pinned Cogmaster archive: ${_cogmaster_download_error}")
    endif()
  endif()
  file(SIZE "${_cogmaster_archive}" _cogmaster_archive_size)
  file(SHA256 "${_cogmaster_archive}" _cogmaster_archive_sha256)
  if(NOT _cogmaster_archive_size EQUAL LF_COGMASTER_ARCHIVE_SIZE OR
     NOT _cogmaster_archive_sha256 STREQUAL LF_COGMASTER_ARCHIVE_SHA256)
    message(FATAL_ERROR
      "Cogmaster archive size or SHA-256 differs from cmake/CorePins.cmake")
  endif()
  # The archive is the pinned trust root. Rebuild the extracted tree on every
  # configure so a stale or modified public header can never outlive the
  # verified ZIP identity in the build directory.
  file(REMOVE_RECURSE "${_cogmaster_extract}")
  file(ARCHIVE_EXTRACT INPUT "${_cogmaster_archive}"
    DESTINATION "${_cogmaster_extract}")
  if(NOT EXISTS "${_cogmaster_extract}/include/cogmaster.h" OR
     NOT EXISTS "${_cogmaster_extract}/lib/libcogmaster.a")
    message(FATAL_ERROR
      "Verified Cogmaster archive is missing its pinned public header or static library")
  endif()
  file(SHA256 "${_cogmaster_extract}/lib/libcogmaster.a"
    _cogmaster_library_sha256)
  if(NOT _cogmaster_library_sha256 STREQUAL LF_COGMASTER_LIBRARY_SHA256)
    message(FATAL_ERROR
      "Extracted Cogmaster static library differs from its installed-library pin")
  endif()
  add_library(cogmaster::cogmaster STATIC IMPORTED GLOBAL)
  set_target_properties(cogmaster::cogmaster PROPERTIES
    IMPORTED_LOCATION "${_cogmaster_extract}/lib/libcogmaster.a"
    INTERFACE_INCLUDE_DIRECTORIES "${_cogmaster_extract}/include")
endif()

if(LIBFUTURO_ENABLE_GENEWHIP)
  if(LIBFUTURO_BUILD_WEB)
    message(FATAL_ERROR
      "LIBFUTURO_ENABLE_GENEWHIP is native-only and cannot be combined with LIBFUTURO_BUILD_WEB")
  endif()
  if(LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE)
    message(FATAL_ERROR
      "LIBFUTURO_ENABLE_GENEWHIP cannot be combined with the Nesturbator experimental package route")
  endif()
  if(NOT APPLE OR NOT CMAKE_SYSTEM_NAME STREQUAL "Darwin")
    message(FATAL_ERROR
      "LIBFUTURO_ENABLE_GENEWHIP requires a Darwin target")
  endif()
  if(CMAKE_OSX_ARCHITECTURES)
    if(NOT CMAKE_OSX_ARCHITECTURES STREQUAL "arm64")
      message(FATAL_ERROR
        "LIBFUTURO_ENABLE_GENEWHIP requires CMAKE_OSX_ARCHITECTURES=arm64 (got '${CMAKE_OSX_ARCHITECTURES}')")
    endif()
  elseif(NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(arm64|aarch64)$")
    message(FATAL_ERROR
      "LIBFUTURO_ENABLE_GENEWHIP requires a Darwin arm64 target (got '${CMAKE_SYSTEM_PROCESSOR}')")
  endif()

  include(cmake/CorePins.cmake)
  string(LENGTH "${LF_GENEWHIP_ARCHIVE_SHA256}" _genewhip_archive_sha256_length)
  string(LENGTH "${LF_GENEWHIP_QUALIFICATION_SHA256}"
    _genewhip_qualification_sha256_length)
  string(LENGTH "${LF_GENEWHIP_LIBRARY_SHA256}"
    _genewhip_library_sha256_length)
  if(NOT LF_GENEWHIP_TAG STREQUAL "v0.6.0" OR
     NOT LF_GENEWHIP_ARCHIVE_NAME STREQUAL
       "genewhip-0.6.0-sdk-diagnostic-darwin-arm64.tar.gz" OR
     NOT LF_GENEWHIP_ARCHIVE_SIZE STREQUAL "166406" OR
     NOT _genewhip_archive_sha256_length EQUAL 64 OR
     NOT LF_GENEWHIP_ARCHIVE_SHA256 MATCHES "^[0-9a-f]+$" OR
     NOT _genewhip_qualification_sha256_length EQUAL 64 OR
     NOT LF_GENEWHIP_QUALIFICATION_SHA256 MATCHES "^[0-9a-f]+$" OR
     NOT _genewhip_library_sha256_length EQUAL 64 OR
     NOT LF_GENEWHIP_LIBRARY_SHA256 MATCHES "^[0-9a-f]+$" OR
     NOT LF_GENEWHIP_API_VERSION STREQUAL "7")
    message(FATAL_ERROR
      "Genewhip pin inputs are malformed; verify cmake/CorePins.cmake before enabling the profile")
  endif()

  set(_genewhip_root "${CMAKE_BINARY_DIR}/_deps/genewhip-${LF_GENEWHIP_TAG}")
  set(_genewhip_archive "${_genewhip_root}/${LF_GENEWHIP_ARCHIVE_NAME}")
  set(_genewhip_qualification
    "${_genewhip_root}/${LF_GENEWHIP_QUALIFICATION_NAME}")
  set(_genewhip_extract "${_genewhip_root}/verified")
  file(MAKE_DIRECTORY "${_genewhip_root}")
  foreach(_asset IN ITEMS archive qualification)
    if(_asset STREQUAL "archive")
      set(_asset_path "${_genewhip_archive}")
      set(_asset_name "${LF_GENEWHIP_ARCHIVE_NAME}")
      set(_asset_hash "${LF_GENEWHIP_ARCHIVE_SHA256}")
    else()
      set(_asset_path "${_genewhip_qualification}")
      set(_asset_name "${LF_GENEWHIP_QUALIFICATION_NAME}")
      set(_asset_hash "${LF_GENEWHIP_QUALIFICATION_SHA256}")
    endif()
    if(EXISTS "${_asset_path}")
      file(SHA256 "${_asset_path}" _existing_asset_hash)
      if(NOT _existing_asset_hash STREQUAL _asset_hash)
        message(FATAL_ERROR
          "Existing Genewhip ${_asset} at ${_asset_path} does not match its pinned SHA-256")
      endif()
    else()
      set(_asset_url
        "https://github.com/szTheory/genewhip/releases/download/${LF_GENEWHIP_TAG}/${_asset_name}")
      file(DOWNLOAD "${_asset_url}" "${_asset_path}"
        EXPECTED_HASH "SHA256=${_asset_hash}"
        TLS_VERIFY ON STATUS _asset_download_status)
      list(GET _asset_download_status 0 _asset_download_result)
      if(NOT _asset_download_result EQUAL 0)
        list(GET _asset_download_status 1 _asset_download_error)
        message(FATAL_ERROR
          "Could not download the pinned Genewhip ${_asset}: ${_asset_download_error}")
      endif()
    endif()
    file(SHA256 "${_asset_path}" _verified_asset_hash)
    if(NOT _verified_asset_hash STREQUAL _asset_hash)
      message(FATAL_ERROR
        "Genewhip ${_asset} SHA-256 differs from cmake/CorePins.cmake")
    endif()
  endforeach()
  file(SIZE "${_genewhip_archive}" _genewhip_archive_size)
  if(NOT _genewhip_archive_size EQUAL LF_GENEWHIP_ARCHIVE_SIZE)
    message(FATAL_ERROR
      "Genewhip SDK archive size differs from cmake/CorePins.cmake")
  endif()
  file(READ "${_genewhip_qualification}" _genewhip_qualification_json)
  string(JSON _genewhip_qualification_api ERROR_VARIABLE
    _genewhip_qualification_api_error GET "${_genewhip_qualification_json}"
    api_version)
  string(JSON _genewhip_qualification_outcome ERROR_VARIABLE
    _genewhip_qualification_outcome_error GET "${_genewhip_qualification_json}"
    outcome)
  string(JSON _genewhip_qualification_archive ERROR_VARIABLE
    _genewhip_qualification_archive_error GET
    "${_genewhip_qualification_json}" archive)
  string(JSON _genewhip_qualification_archive_sha ERROR_VARIABLE
    _genewhip_qualification_archive_sha_error GET
    "${_genewhip_qualification_json}" archive_sha256)
  string(JSON _genewhip_qualification_version ERROR_VARIABLE
    _genewhip_qualification_version_error GET
    "${_genewhip_qualification_json}" release_version)
  string(JSON _genewhip_qualification_source ERROR_VARIABLE
    _genewhip_qualification_source_error GET
    "${_genewhip_qualification_json}" source_revision)
  string(JSON _genewhip_qualification_source_state ERROR_VARIABLE
    _genewhip_qualification_source_state_error GET
    "${_genewhip_qualification_json}" source_state)
  string(JSON _genewhip_qualification_runtime_identity ERROR_VARIABLE
    _genewhip_qualification_runtime_identity_error GET
    "${_genewhip_qualification_json}" runtime_content_identity)
  string(JSON _genewhip_qualification_publication ERROR_VARIABLE
    _genewhip_qualification_publication_error GET
    "${_genewhip_qualification_json}" publication)
  string(JSON _genewhip_qualification_smoke_outcome ERROR_VARIABLE
    _genewhip_qualification_smoke_outcome_error GET
    "${_genewhip_qualification_json}" smoke outcome)
  string(JSON _genewhip_qualification_smoke_digest ERROR_VARIABLE
    _genewhip_qualification_smoke_digest_error GET
    "${_genewhip_qualification_json}" smoke package_digest)
  string(JSON _genewhip_qualification_smoke_source ERROR_VARIABLE
    _genewhip_qualification_smoke_source_error GET
    "${_genewhip_qualification_json}" smoke source_revision)
  string(JSON _genewhip_qualification_smoke_source_state ERROR_VARIABLE
    _genewhip_qualification_smoke_source_state_error GET
    "${_genewhip_qualification_json}" smoke source_state)
  string(JSON _genewhip_qualification_smoke_inventory ERROR_VARIABLE
    _genewhip_qualification_smoke_inventory_error GET
    "${_genewhip_qualification_json}" smoke inventory)
  string(JSON _genewhip_qualification_smoke_relocated ERROR_VARIABLE
    _genewhip_qualification_smoke_relocated_error GET
    "${_genewhip_qualification_json}" smoke relocated)
  if(_genewhip_qualification_api_error OR
     _genewhip_qualification_outcome_error OR
     _genewhip_qualification_archive_error OR
     _genewhip_qualification_archive_sha_error OR
     _genewhip_qualification_version_error OR
     _genewhip_qualification_source_error OR
     _genewhip_qualification_source_state_error OR
     _genewhip_qualification_runtime_identity_error OR
     _genewhip_qualification_publication_error OR
     _genewhip_qualification_smoke_outcome_error OR
     _genewhip_qualification_smoke_digest_error OR
     _genewhip_qualification_smoke_source_error OR
     _genewhip_qualification_smoke_source_state_error OR
     _genewhip_qualification_smoke_inventory_error OR
     _genewhip_qualification_smoke_relocated_error OR
     NOT _genewhip_qualification_api STREQUAL LF_GENEWHIP_API_VERSION OR
     NOT _genewhip_qualification_outcome STREQUAL "pass" OR
     NOT _genewhip_qualification_archive STREQUAL LF_GENEWHIP_ARCHIVE_NAME OR
     NOT _genewhip_qualification_archive_sha STREQUAL LF_GENEWHIP_ARCHIVE_SHA256 OR
     NOT _genewhip_qualification_version STREQUAL "0.6.0" OR
     NOT _genewhip_qualification_source STREQUAL LF_GENEWHIP_COMMIT OR
     NOT _genewhip_qualification_source_state STREQUAL "clean" OR
     NOT _genewhip_qualification_runtime_identity STREQUAL
       "cb612ebc860607485a84dfe125fddbfdcfbb02704b8cd5513a257d183246b10a" OR
     NOT _genewhip_qualification_publication STREQUAL
       "not published; local exact-byte 0.6.0 qualification" OR
     NOT _genewhip_qualification_smoke_outcome STREQUAL "pass" OR
     NOT _genewhip_qualification_smoke_digest STREQUAL LF_GENEWHIP_ARCHIVE_SHA256 OR
     NOT _genewhip_qualification_smoke_source STREQUAL LF_GENEWHIP_COMMIT OR
     NOT _genewhip_qualification_smoke_source_state STREQUAL "clean" OR
     NOT _genewhip_qualification_smoke_inventory STREQUAL "exact" OR
     NOT _genewhip_qualification_smoke_relocated)
    message(FATAL_ERROR
      "Pinned Genewhip publisher qualification does not match the exact API, source, archive and passing relocated-consumer identity")
  endif()

  # The verified release bytes are the trust root. Rebuild this task-owned
  # extracted tree every configure so stale headers cannot outlive the pin.
  file(REMOVE_RECURSE "${_genewhip_extract}")
  file(ARCHIVE_EXTRACT INPUT "${_genewhip_archive}"
    DESTINATION "${_genewhip_extract}")
  set(_genewhip_sdk_root
    "${_genewhip_extract}/genewhip-0.6.0-sdk-diagnostic-darwin-arm64")
  if(NOT EXISTS "${_genewhip_sdk_root}/include/genewhip/genewhip.h" OR
     NOT EXISTS "${_genewhip_sdk_root}/lib/libgenewhip_core.a" OR
     NOT EXISTS "${_genewhip_sdk_root}/metadata.json")
    message(FATAL_ERROR
      "Verified Genewhip archive is missing its pinned public header, static library or metadata")
  endif()
  file(SHA256 "${_genewhip_sdk_root}/lib/libgenewhip_core.a"
    _genewhip_library_sha256)
  file(READ "${_genewhip_sdk_root}/metadata.json" _genewhip_metadata_json)
  string(JSON _genewhip_metadata_api ERROR_VARIABLE
    _genewhip_metadata_api_error GET "${_genewhip_metadata_json}" api_version)
  string(JSON _genewhip_metadata_version ERROR_VARIABLE
    _genewhip_metadata_version_error GET "${_genewhip_metadata_json}" version)
  string(JSON _genewhip_metadata_source ERROR_VARIABLE
    _genewhip_metadata_source_error GET "${_genewhip_metadata_json}"
    source_revision)
  string(JSON _genewhip_metadata_source_state ERROR_VARIABLE
    _genewhip_metadata_source_state_error GET "${_genewhip_metadata_json}"
    source_state)
  string(JSON _genewhip_metadata_runtime_identity ERROR_VARIABLE
    _genewhip_metadata_runtime_identity_error GET "${_genewhip_metadata_json}"
    runtime_content_identity)
  string(JSON _genewhip_metadata_architecture ERROR_VARIABLE
    _genewhip_metadata_architecture_error GET "${_genewhip_metadata_json}"
    architecture)
  string(JSON _genewhip_metadata_system ERROR_VARIABLE
    _genewhip_metadata_system_error GET "${_genewhip_metadata_json}" system)
  if(NOT _genewhip_library_sha256 STREQUAL LF_GENEWHIP_LIBRARY_SHA256 OR
     _genewhip_metadata_api_error OR _genewhip_metadata_version_error OR
     _genewhip_metadata_source_error OR
     _genewhip_metadata_source_state_error OR
     _genewhip_metadata_runtime_identity_error OR
     _genewhip_metadata_architecture_error OR _genewhip_metadata_system_error OR
     NOT _genewhip_metadata_api STREQUAL LF_GENEWHIP_API_VERSION OR
     NOT _genewhip_metadata_version STREQUAL "0.6.0" OR
     NOT _genewhip_metadata_source STREQUAL LF_GENEWHIP_COMMIT OR
     NOT _genewhip_metadata_source_state STREQUAL "clean" OR
     NOT _genewhip_metadata_runtime_identity STREQUAL
       _genewhip_qualification_runtime_identity OR
     NOT _genewhip_metadata_architecture STREQUAL "arm64" OR
     NOT _genewhip_metadata_system STREQUAL "Darwin")
    message(FATAL_ERROR
      "Extracted Genewhip library or SDK metadata differs from the pinned release identity")
  endif()
  add_library(Genewhip::core STATIC IMPORTED GLOBAL)
  set_target_properties(Genewhip::core PROPERTIES
    IMPORTED_LOCATION "${_genewhip_sdk_root}/lib/libgenewhip_core.a"
    INTERFACE_INCLUDE_DIRECTORIES "${_genewhip_sdk_root}/include")
endif()
set(LIBFUTURO_WEB_SDK_IMAGE "" CACHE STRING
  "Pinned SDK image identity included in the browser package fingerprint")
set(LIBFUTURO_WEB_SDK_PLATFORM "" CACHE STRING
  "Pinned SDK image platform included in the browser package fingerprint")
set(LIBFUTURO_WEB_SOURCE_REVISION "" CACHE STRING
  "Source commit identity supplied by the pinned browser build driver")
set(LIBFUTURO_WEB_CORE "muhtari" CACHE STRING
  "Browser package core: muhtari or nesturbator")
set_property(CACHE LIBFUTURO_WEB_CORE PROPERTY STRINGS muhtari nesturbator)
option(LIBFUTURO_WEB_TEST_IDENTITY
  "Build and run the Emscripten cross-runtime snapshot identity control" OFF)

set(LIBFUTURO_MUHTARI_API_REVISION "7" CACHE STRING
  "Select the supported Muhtari API revision (7 or 8)")
set_property(CACHE LIBFUTURO_MUHTARI_API_REVISION PROPERTY STRINGS 7 8)
set(LIBFUTURO_MUHTARI_A78_FIXTURE_FILE "" CACHE FILEPATH
  "Optional run-owned A78 fixture shared by the API 7 consumer tests")
if(NOT LIBFUTURO_MUHTARI_API_REVISION STREQUAL "7" AND
   NOT LIBFUTURO_MUHTARI_API_REVISION STREQUAL "8")
  message(FATAL_ERROR
    "LIBFUTURO_MUHTARI_API_REVISION must be exactly 7 or 8")
endif()
option(LIBFUTURO_WEB_PLAYER_CORE
  "Browser player core pin (Muhtari 0.18.2, behaviour revision 9)" OFF)
if(LIBFUTURO_WEB_PLAYER_CORE AND
   (NOT LIBFUTURO_BUILD_WEB OR
    NOT LIBFUTURO_MUHTARI_API_REVISION STREQUAL "8"))
  message(FATAL_ERROR
    "LIBFUTURO_WEB_PLAYER_CORE requires LIBFUTURO_BUILD_WEB=ON and API revision 8")
endif()

find_package(Git QUIET)
set(LIBFUTURO_GIT_REVISION "unversioned")
if(GIT_FOUND)
  execute_process(
    COMMAND "${GIT_EXECUTABLE}" rev-parse HEAD
    WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
    RESULT_VARIABLE _git_revision_result
    OUTPUT_VARIABLE LIBFUTURO_GIT_REVISION
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_QUIET
  )
  if(NOT _git_revision_result EQUAL 0 OR
     LIBFUTURO_GIT_REVISION STREQUAL "")
    set(LIBFUTURO_GIT_REVISION "unversioned")
  endif()
endif()

if(NOT LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE AND
   (NOT "${LIBFUTURO_NESTURBATOR_PACKAGE_ARCHIVE}" STREQUAL "" OR
    NOT "${LIBFUTURO_NESTURBATOR_PACKAGE_RECEIPT}" STREQUAL ""))
  message(FATAL_ERROR
    "Nesturbator package archive and receipt require LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE=ON")
endif()

# Keep the browser graph separate at configure time. The selected static
# library shares LibFuturo's dispatcher and Muhtari adapter sources, while
# excluding every native-only Nesturbator probe, instrumented library and
# adapter source before any of those targets can be configured or fetched.
if(LIBFUTURO_BUILD_WEB)
  if(NOT EMSCRIPTEN)
    message(FATAL_ERROR
      "LIBFUTURO_BUILD_WEB requires the Emscripten CMake toolchain (emcmake)")
  endif()
  if(NOT LIBFUTURO_WEB_CORE STREQUAL "muhtari" AND
     NOT LIBFUTURO_WEB_CORE STREQUAL "nesturbator")
    message(FATAL_ERROR
      "LIBFUTURO_WEB_CORE must be exactly muhtari or nesturbator")
  endif()
  if(LIBFUTURO_ENABLE_GABBABOY)
    message(FATAL_ERROR
      "LIBFUTURO_BUILD_WEB does not include the native-only GabbaBoy profile")
  endif()

  # One package per selected core: each build fetches, links and installs only
  # its own core, so the exact-core identity rule covers the pair.
  if(LIBFUTURO_WEB_CORE STREQUAL "muhtari")
    if(NOT LIBFUTURO_ENABLE_MUHTARI OR
       (NOT LIBFUTURO_MUHTARI_API_REVISION STREQUAL "7" AND
        NOT LIBFUTURO_MUHTARI_API_REVISION STREQUAL "8"))
      message(FATAL_ERROR
        "The Muhtari browser core requires LIBFUTURO_ENABLE_MUHTARI=ON and API revision 7 or 8")
    endif()
    include(cmake/MuhtariProbe.cmake)
  else()
    if(LIBFUTURO_ENABLE_MUHTARI)
      message(FATAL_ERROR
        "The Nesturbator browser core requires LIBFUTURO_ENABLE_MUHTARI=OFF")
    endif()
    include(cmake/NesturbatorProbe.cmake)
  endif()

  if(NOT LIBFUTURO_WEB_SOURCE_REVISION STREQUAL "")
    set(LIBFUTURO_GIT_REVISION "${LIBFUTURO_WEB_SOURCE_REVISION}")
  endif()

  if(LIBFUTURO_WEB_CORE STREQUAL "muhtari")
    if(_muhtari_verified_api_revision STREQUAL "7")
      set(LIBFUTURO_WEB_PROFILE_IDS "muhtari-ntsc-v1")
      set(LIBFUTURO_WEB_CONFIGURATION_IDS "muhtari-ntsc-joystick-default")
      set(LIBFUTURO_WEB_BEHAVIOR_REVISION "6")
    else()
      set(LIBFUTURO_WEB_PROFILE_IDS "muhtari-ntsc-v2;muhtari-pal-v1")
      set(LIBFUTURO_WEB_CONFIGURATION_IDS
        "muhtari-ntsc-battery-diagnostic;muhtari-pal-joystick-default")
      set(LIBFUTURO_WEB_BEHAVIOR_REVISION "8")
    endif()
    if(LIBFUTURO_WEB_PLAYER_CORE)
      set(LIBFUTURO_WEB_BEHAVIOR_REVISION "9")
    endif()
    set(_libfuturo_web_core_version "${_muhtari_verified_version}")
    set(_libfuturo_web_core_api_revision "${_muhtari_verified_api_revision}")
    set(_libfuturo_web_core_source_revision "${_muhtari_verified_revision}")
    set(_libfuturo_web_core_cmake_dir "${CMAKE_INSTALL_LIBDIR}/cmake/muhtari")
    set(_libfuturo_web_core_target "muhtari::muhtari")
    set(_libfuturo_web_sources
      src/synthetic.c
      src/muhtari_adapter.c
      src/sha256.c
    )
    set(_libfuturo_web_definitions
      LF_WEB_BUILD=1
      LF_HAS_MUHTARI=1
      "LF_MUHTARI_API_REVISION=${_muhtari_verified_api_revision}"
      "LF_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\"")
    set(_libfuturo_web_forbidden_core_pattern "[Nn]esturbator")
    set(_libfuturo_web_forbidden_core_name "Nesturbator")
  else()
    set(LIBFUTURO_WEB_PROFILE_IDS "nesturbator-ntsc-v1")
    set(LIBFUTURO_WEB_CONFIGURATION_IDS "nesturbator-default")
    set(LIBFUTURO_WEB_BEHAVIOR_REVISION "26")
    set(_libfuturo_web_core_version "${_nesturbator_verified_version}")
    set(_libfuturo_web_core_api_revision "1")
    set(_libfuturo_web_core_source_revision "${_nesturbator_verified_revision}")
    set(_libfuturo_web_core_cmake_dir
      "${CMAKE_INSTALL_LIBDIR}/cmake/nesturbator")
    set(_libfuturo_web_core_target "nesturbator::nesturbator")
    set(_libfuturo_web_sources
      src/synthetic.c
      src/nesturbator_adapter.c
      src/sha256.c
    )
    set(_libfuturo_web_definitions
      LF_WEB_BUILD=1
      LF_HAS_NESTURBATOR=1
      "LF_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")
    set(_libfuturo_web_forbidden_core_pattern "[Mm]uhtari")
    set(_libfuturo_web_forbidden_core_name "Muhtari")
  endif()
  list(GET LIBFUTURO_WEB_PROFILE_IDS 0 LIBFUTURO_WEB_DEFAULT_PROFILE_ID)
  list(GET LIBFUTURO_WEB_CONFIGURATION_IDS 0
    LIBFUTURO_WEB_DEFAULT_CONFIGURATION_ID)
  list(LENGTH LIBFUTURO_WEB_PROFILE_IDS _libfuturo_web_profile_count)
  list(LENGTH LIBFUTURO_WEB_CONFIGURATION_IDS
    _libfuturo_web_configuration_count)
  if(NOT "${_libfuturo_web_profile_count}" STREQUAL
     "${_libfuturo_web_configuration_count}")
    message(FATAL_ERROR
      "The browser package profile and configuration lists must be paired")
  endif()
  math(EXPR _libfuturo_web_profile_last_index
    "${_libfuturo_web_profile_count} - 1")
  set(_libfuturo_web_profile_set_identity "")
  foreach(_profile_index RANGE 0 ${_libfuturo_web_profile_last_index})
    list(GET LIBFUTURO_WEB_PROFILE_IDS ${_profile_index} _profile_id)
    list(GET LIBFUTURO_WEB_CONFIGURATION_IDS ${_profile_index}
      _configuration_id)
    string(APPEND _libfuturo_web_profile_set_identity
      "profile[${_profile_index}]=${_profile_id}\n"
      "configuration[${_profile_index}]=${_configuration_id}\n")
  endforeach()

  set(_libfuturo_web_identity
    "package=libfuturo-web\ncore=${LIBFUTURO_WEB_CORE}\napi=${_libfuturo_web_core_api_revision}\nversion=${_libfuturo_web_core_version}\nsource=${_libfuturo_web_core_source_revision}\nprofile=${LIBFUTURO_WEB_DEFAULT_PROFILE_ID}\nconfiguration=${LIBFUTURO_WEB_DEFAULT_CONFIGURATION_ID}\n${_libfuturo_web_profile_set_identity}sdk-image=${LIBFUTURO_WEB_SDK_IMAGE}\nsdk-platform=${LIBFUTURO_WEB_SDK_PLATFORM}\n")
  foreach(_web_identity_variable
      CMAKE_SYSTEM_NAME CMAKE_SYSTEM_PROCESSOR CMAKE_C_COMPILER_ID
      CMAKE_C_COMPILER_VERSION CMAKE_C_COMPILER_TARGET CMAKE_C_FLAGS
      CMAKE_C_FLAGS_DEBUG CMAKE_C_FLAGS_RELEASE CMAKE_EXE_LINKER_FLAGS
      CMAKE_EXE_LINKER_FLAGS_DEBUG CMAKE_EXE_LINKER_FLAGS_RELEASE
      CMAKE_STATIC_LINKER_FLAGS EMSCRIPTEN_VERSION)
    if(DEFINED ${_web_identity_variable})
      string(APPEND _libfuturo_web_identity
        "${_web_identity_variable}=${${_web_identity_variable}}\n")
    else()
      string(APPEND _libfuturo_web_identity
        "${_web_identity_variable}=<unset>\n")
    endif()
  endforeach()
  string(SHA256 LIBFUTURO_WEB_TOOLCHAIN_ID "${_libfuturo_web_identity}")
  string(SHA256 _libfuturo_web_build_fingerprint
    "${_libfuturo_web_identity}source-tree=${LIBFUTURO_GIT_REVISION}")
  set(LIBFUTURO_WEB_BUILD_ID "sha256:${_libfuturo_web_build_fingerprint}")

  add_library(libfuturo_web STATIC
    ${_libfuturo_web_sources}
  )
  add_library(libfuturo::web ALIAS libfuturo_web)
  set_target_properties(libfuturo_web PROPERTIES
    OUTPUT_NAME futuro-web
    EXPORT_NAME web
  )
  target_link_libraries(libfuturo_web PRIVATE ${_libfuturo_web_core_target})
  target_include_directories(libfuturo_web PUBLIC
    "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>"
    "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>")
  target_compile_definitions(libfuturo_web PRIVATE
    ${_libfuturo_web_definitions}
    "LF_BUILD_ID=\"${LIBFUTURO_WEB_BUILD_ID}\"")
  if(LIBFUTURO_WEB_CORE STREQUAL "muhtari" AND LIBFUTURO_WEB_PLAYER_CORE)
    target_compile_definitions(libfuturo_web PRIVATE
      LF_MUHTARI_BEHAVIOR_REVISION=9U)
  endif()

  function(lf_assert_web_graph_directory directory_path)
    get_property(_graph_targets DIRECTORY "${directory_path}"
      PROPERTY BUILDSYSTEM_TARGETS)
    foreach(_graph_target IN LISTS _graph_targets)
      if(_graph_target MATCHES "${_libfuturo_web_forbidden_core_pattern}")
        message(FATAL_ERROR
          "The browser build graph contains forbidden target ${_graph_target}")
      endif()
      foreach(_graph_property LINK_LIBRARIES INTERFACE_LINK_LIBRARIES)
        get_target_property(_graph_links "${_graph_target}" "${_graph_property}")
        if(_graph_links AND
           _graph_links MATCHES "${_libfuturo_web_forbidden_core_pattern}")
          message(FATAL_ERROR
            "The browser build target ${_graph_target} has a forbidden ${_libfuturo_web_forbidden_core_name} dependency")
        endif()
      endforeach()
    endforeach()
    get_property(_graph_subdirectories DIRECTORY "${directory_path}"
      PROPERTY SUBDIRECTORIES)
    foreach(_graph_subdirectory IN LISTS _graph_subdirectories)
      lf_assert_web_graph_directory("${_graph_subdirectory}")
    endforeach()
  endfunction()

  lf_assert_web_graph_directory("${CMAKE_CURRENT_SOURCE_DIR}")
  get_target_property(_web_core_links libfuturo_web LINK_LIBRARIES)
  if(_web_core_links MATCHES "${_libfuturo_web_forbidden_core_pattern}")
    message(FATAL_ERROR
      "The browser target must link only the selected ${LIBFUTURO_WEB_CORE} core")
  endif()

  if(BUILD_TESTING)
    add_test(NAME web_package_graph
      COMMAND "${CMAKE_COMMAND}"
        "-DLIBFUTURO_WEB_GRAPH_ONLY=ON"
        "-DLIBFUTURO_WEB_BUILD_DIR=${CMAKE_BINARY_DIR}"
        "-DLIBFUTURO_WEB_SOURCE_DIR=${CMAKE_CURRENT_SOURCE_DIR}"
        "-DLIBFUTURO_WEB_ARCHIVE=${CMAKE_CURRENT_BINARY_DIR}/${CMAKE_STATIC_LIBRARY_PREFIX}futuro-web${CMAKE_STATIC_LIBRARY_SUFFIX}"
        "-DLIBFUTURO_WEB_NM=${CMAKE_NM}"
        "-DLIBFUTURO_WEB_CORE=${LIBFUTURO_WEB_CORE}"
        "-DEXPECTED_WEB_CORE=${LIBFUTURO_WEB_CORE}"
        -S "${CMAKE_CURRENT_SOURCE_DIR}/tests/web-package"
        -B "${CMAKE_BINARY_DIR}/web-package-graph-check")
    set_tests_properties(web_package_graph PROPERTIES TIMEOUT 30)

    if(DEFINED LIBFUTURO_WEB_TEST_PREFIX AND
       NOT LIBFUTURO_WEB_TEST_PREFIX STREQUAL "")
      add_test(NAME web_package_export
        COMMAND "${CMAKE_COMMAND}"
          "-DEXPECTED_WEB_PREFIX=${LIBFUTURO_WEB_TEST_PREFIX}"
          "-DEXPECTED_WEB_API_REVISION=${_libfuturo_web_core_api_revision}"
          "-DEXPECTED_WEB_BUILD_ID=${LIBFUTURO_WEB_BUILD_ID}"
          "-DEXPECTED_WEB_SOURCE_REVISION=${LIBFUTURO_GIT_REVISION}"
          "-DEXPECTED_WEB_CORE=${LIBFUTURO_WEB_CORE}"
          -S "${CMAKE_CURRENT_SOURCE_DIR}/tests/web-package"
          -B "${CMAKE_BINARY_DIR}/web-package-export-check")
      set_tests_properties(web_package_export PROPERTIES TIMEOUT 30)
    endif()

    if(LIBFUTURO_WEB_TEST_IDENTITY)
      find_program(LIBFUTURO_WEB_NODE_EXECUTABLE NAMES node nodejs REQUIRED)
      add_executable(web_snapshot_identity_probe
        tests/web-package/snapshot_identity_probe.c)
      target_include_directories(web_snapshot_identity_probe PRIVATE
        "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
      target_link_libraries(web_snapshot_identity_probe PRIVATE libfuturo_web)
      target_link_options(web_snapshot_identity_probe PRIVATE
        "-Wl,--no-entry"
        "-sMODULARIZE=1"
        "-sEXPORT_NAME=createSnapshotIdentityModule"
        "-sEXPORTED_RUNTIME_METHODS=HEAPU8")
      add_test(NAME web_snapshot_cross_runtime_identity
        COMMAND "${LIBFUTURO_WEB_NODE_EXECUTABLE}"
          "${CMAKE_CURRENT_SOURCE_DIR}/tests/web-package/snapshot_identity_probe.cjs"
          "$<TARGET_FILE:web_snapshot_identity_probe>")
      set_tests_properties(web_snapshot_cross_runtime_identity
        PROPERTIES TIMEOUT 30)
    endif()
  endif()

  set(_libfuturo_web_cmake_dir "${CMAKE_INSTALL_LIBDIR}/cmake/libfuturo-web")
  set(LIBFUTURO_WEB_CORE_CMAKE_DIR "${_libfuturo_web_core_cmake_dir}")
  set(LIBFUTURO_WEB_PACKAGE_CORE "${LIBFUTURO_WEB_CORE}")
  set(LIBFUTURO_WEB_PACKAGE_API_REVISION
    "${_libfuturo_web_core_api_revision}")
  set(LIBFUTURO_WEB_PACKAGE_BEHAVIOR_REVISION
    "${LIBFUTURO_WEB_BEHAVIOR_REVISION}")
  set(LIBFUTURO_WEB_PACKAGE_VERSION "${_libfuturo_web_core_version}")
  set(LIBFUTURO_WEB_PACKAGE_SOURCE_REVISION
    "${_libfuturo_web_core_source_revision}")
  set(LIBFUTURO_WEB_PACKAGE_LIBFUTURO_SOURCE_REVISION
    "${LIBFUTURO_GIT_REVISION}")
  set(LIBFUTURO_WEB_PACKAGE_PROFILE_ID
    "${LIBFUTURO_WEB_DEFAULT_PROFILE_ID}")
  set(LIBFUTURO_WEB_PACKAGE_CONFIGURATION_ID
    "${LIBFUTURO_WEB_DEFAULT_CONFIGURATION_ID}")
  set(LIBFUTURO_WEB_PACKAGE_PROFILE_IDS
    "${LIBFUTURO_WEB_PROFILE_IDS}")
  set(LIBFUTURO_WEB_PACKAGE_CONFIGURATION_IDS
    "${LIBFUTURO_WEB_CONFIGURATION_IDS}")
  if(LIBFUTURO_WEB_CORE STREQUAL "muhtari")
    set(LIBFUTURO_MUHTARI_PACKAGE_API_REVISION
      "${_muhtari_verified_api_revision}")
    set(LIBFUTURO_MUHTARI_PACKAGE_VERSION "${_muhtari_verified_version}")
    set(LIBFUTURO_MUHTARI_PACKAGE_SOURCE_REVISION
      "${_muhtari_verified_revision}")
  endif()
  configure_package_config_file(
    cmake/libfuturoWebConfig.cmake.in
    "${CMAKE_CURRENT_BINARY_DIR}/libfuturo_webConfig.cmake"
    INSTALL_DESTINATION "${_libfuturo_web_cmake_dir}"
    PATH_VARS LIBFUTURO_WEB_CORE_CMAKE_DIR)
  write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/libfuturo_webConfigVersion.cmake"
    VERSION "${PROJECT_VERSION}"
    COMPATIBILITY ExactVersion)
  install(TARGETS libfuturo_web EXPORT libfuturoWebTargets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    INCLUDES DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
  install(FILES include/libfuturo/libfuturo.h
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/libfuturo")
  install(EXPORT libfuturoWebTargets FILE libfuturoWebTargets.cmake
    NAMESPACE libfuturo:: DESTINATION "${_libfuturo_web_cmake_dir}")
  install(FILES
      "${CMAKE_CURRENT_BINARY_DIR}/libfuturo_webConfig.cmake"
      "${CMAKE_CURRENT_BINARY_DIR}/libfuturo_webConfigVersion.cmake"
    DESTINATION "${_libfuturo_web_cmake_dir}")

  if(LIBFUTURO_WEB_CORE STREQUAL "muhtari")
    set(_muhtari_web_cmake_dir "${CMAKE_INSTALL_LIBDIR}/cmake/muhtari")
    configure_package_config_file(
      cmake/muhtariConfig.cmake.in
      "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfig.cmake"
      INSTALL_DESTINATION "${_muhtari_web_cmake_dir}")
    write_basic_package_version_file(
      "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfigVersion.cmake"
      VERSION "${LIBFUTURO_WEB_PACKAGE_VERSION}"
      COMPATIBILITY ExactVersion)
    install(TARGETS muhtari EXPORT muhtariTargets
      ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
      INCLUDES DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
    install(FILES "${muhtari_SOURCE_DIR}/include/muhtari.h"
      DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
    install(EXPORT muhtariTargets FILE muhtariTargets.cmake
      NAMESPACE muhtari:: DESTINATION "${_muhtari_web_cmake_dir}")
    install(FILES
        "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfig.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfigVersion.cmake"
      DESTINATION "${_muhtari_web_cmake_dir}")
    install(FILES
        "${muhtari_SOURCE_DIR}/LICENSE"
        "${muhtari_SOURCE_DIR}/THIRD-PARTY-NOTICES.md"
      DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/muhtari")
  endif()
  install(FILES LICENSE
    DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/libfuturo")

  message(STATUS
    "libfuturo web package: core=${LIBFUTURO_WEB_CORE} ${_libfuturo_web_core_version} API=${_libfuturo_web_core_api_revision} source=${_libfuturo_web_core_source_revision}")
  message(STATUS "libfuturo web toolchain identity: ${LIBFUTURO_WEB_TOOLCHAIN_ID}")
  message(STATUS "libfuturo web build identity: ${LIBFUTURO_WEB_BUILD_ID}")
  return()
endif()

if(LIBFUTURO_NESTURBATOR_EXPERIMENTAL_PACKAGE)
  set(_libfuturo_combined_release_package FALSE)
  if(LIBFUTURO_ENABLE_MUHTARI OR LIBFUTURO_ENABLE_GABBABOY)
    if(NOT LIBFUTURO_ENABLE_MUHTARI OR NOT LIBFUTURO_ENABLE_GABBABOY OR
       NOT LIBFUTURO_MUHTARI_API_REVISION STREQUAL "7")
      message(FATAL_ERROR
        "combined Nesturbator package mode requires Muhtari API 7 and GabbaBoy together")
    endif()
    set(_libfuturo_combined_release_package TRUE)
  endif()
  include(cmake/NesturbatorReleasePackage.cmake)

  if(_libfuturo_combined_release_package)
    include(cmake/MuhtariProbe.cmake)
    include(cmake/GabbaBoyProbe.cmake)

    add_library(libfuturo STATIC
      src/synthetic.c
      src/nesturbator_adapter.c
      src/muhtari_adapter.c
      src/gabbaboy_adapter.c
      src/sha256.c)
    add_library(libfuturo::libfuturo ALIAS libfuturo)
    target_link_libraries(libfuturo PRIVATE
      nesturbator::nesturbator muhtari::muhtari GabbaBoy::core)
    target_include_directories(libfuturo PUBLIC
      "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>"
      "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>")
    target_compile_definitions(libfuturo PRIVATE
      LF_HAS_MUHTARI=1
      LF_HAS_GABBABOY=1
      "LF_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\""
      "LF_MUHTARI_API_REVISION=${_muhtari_verified_api_revision}"
      "LF_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\""
      "LF_GABBABOY_SOURCE_REVISION=\"${_gabbaboy_verified_revision}\""
      "LF_GABBABOY_VERSION=\"${_gabbaboy_verified_version}\"")

    # These pinned consumer executables are build-only fixture generators for
    # the experimental macOS player route. The exact-package build does not
    # register the legacy source and instrumentation test suite.
    add_executable(muhtari_session
      tests/installed-consumer/muhtari_session.c
      tests/installed-consumer/muhtari_two_button_fixture.h)
    target_link_libraries(muhtari_session PRIVATE libfuturo)
    target_compile_definitions(muhtari_session PRIVATE
      "LIBFUTURO_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\"")
    target_compile_options(muhtari_session PRIVATE
      -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)

    add_executable(gabbaboy_source_consumer
      tests/installed-consumer/gabbaboy_session.c
      tests/installed-consumer/gabbaboy_fixture.h
      tests/installed-consumer/gabbaboy_oracle.h
      tests/installed-consumer/gabbaboy_mbc5_fixture.h
      tests/installed-consumer/gabbaboy_mbc5_oracle.h
      tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h
      tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h
      tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h
      tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h)
    target_link_libraries(gabbaboy_source_consumer PRIVATE libfuturo)
    target_compile_definitions(gabbaboy_source_consumer PRIVATE
      "LIBFUTURO_GABBABOY_SOURCE_REVISION=\"${_gabbaboy_verified_revision}\"")
    target_compile_options(gabbaboy_source_consumer PRIVATE
      -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)

    set(LIBFUTURO_NESTURBATOR_ENABLED TRUE)
    set(LIBFUTURO_MUHTARI_ENABLED TRUE)
    set(LIBFUTURO_MUHTARI_PACKAGE_API_REVISION
      "${_muhtari_verified_api_revision}")
    set(LIBFUTURO_MUHTARI_PACKAGE_VERSION "${_muhtari_verified_version}")
    set(LIBFUTURO_MUHTARI_PACKAGE_SOURCE_REVISION
      "${_muhtari_verified_revision}")
    set(LIBFUTURO_GABBABOY_ENABLED TRUE)
    set(LIBFUTURO_GABBABOY_PACKAGE_VERSION "${_gabbaboy_verified_version}")
    set(LIBFUTURO_GABBABOY_PACKAGE_SOURCE_REVISION
      "${_gabbaboy_verified_revision}")

    set(_combined_identity
      "route=release-package\nversion=${LIBFUTURO_NESTURBATOR_PACKAGE_VERSION}\nsource=${LIBFUTURO_NESTURBATOR_SOURCE_REVISION}\nzip=${LIBFUTURO_NESTURBATOR_ZIP_SHA256}\nreceipt=${LIBFUTURO_NESTURBATOR_RECEIPT_SHA256}\nprovider-archive=${LIBFUTURO_NESTURBATOR_ARCHIVE_SHA256}\nprofile=${LIBFUTURO_NESTURBATOR_PROFILE_ID}\nmuhtari-api=${_muhtari_verified_api_revision}\nmuhtari-version=${_muhtari_verified_version}\nmuhtari-source=${_muhtari_verified_revision}\ngabbaboy-version=${_gabbaboy_verified_version}\ngabbaboy-source=${_gabbaboy_verified_revision}\nbase-revision=${LIBFUTURO_GIT_REVISION}\n")
    set(_combined_identity_files
      CMakeLists.txt
      cmake/NesturbatorReleasePackage.cmake
      cmake/NesturbatorReleaseReceipt.cmake
      cmake/MuhtariProbe.cmake
      cmake/GabbaBoyProbe.cmake
      cmake/libfuturoConfig.cmake.in
      include/libfuturo/libfuturo.h
      src/synthetic.c
      src/nesturbator_adapter.c
      src/muhtari_adapter.c
      src/gabbaboy_adapter.c
      src/sha256.c)
    file(GLOB_RECURSE _combined_headers CONFIGURE_DEPENDS
      RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}"
      "${CMAKE_CURRENT_SOURCE_DIR}/src/*.h"
      "${CMAKE_CURRENT_SOURCE_DIR}/include/*.h")
    list(APPEND _combined_identity_files ${_combined_headers})
    list(REMOVE_DUPLICATES _combined_identity_files)
    list(SORT _combined_identity_files)
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
      ${_combined_identity_files})
    foreach(_identity_file IN LISTS _combined_identity_files)
      if(NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${_identity_file}")
        message(FATAL_ERROR "Missing combined release build input: ${_identity_file}")
      endif()
      file(SHA256 "${CMAKE_CURRENT_SOURCE_DIR}/${_identity_file}"
        _identity_file_sha)
      string(APPEND _combined_identity
        "file/${_identity_file}=${_identity_file_sha}\n")
    endforeach()
    foreach(_toolchain_variable CMAKE_C_COMPILER_ID CMAKE_C_COMPILER_VERSION
        CMAKE_C_COMPILER_TARGET CMAKE_SYSTEM_NAME CMAKE_SYSTEM_PROCESSOR
        CMAKE_OSX_ARCHITECTURES CMAKE_OSX_DEPLOYMENT_TARGET CMAKE_BUILD_TYPE
        CMAKE_C_FLAGS CMAKE_C_FLAGS_RELEASE)
      if(DEFINED ${_toolchain_variable})
        string(APPEND _combined_identity
          "${_toolchain_variable}=${${_toolchain_variable}}\n")
      endif()
    endforeach()
    string(SHA256 _combined_build_fingerprint "${_combined_identity}")
    set(LIBFUTURO_BUILD_ID "sha256:${_combined_build_fingerprint}")
    target_compile_definitions(libfuturo PRIVATE
      "LF_BUILD_ID=\"${LIBFUTURO_BUILD_ID}\"")

    set(LIBFUTURO_NESTURBATOR_CMAKE_DIR
      "${CMAKE_INSTALL_LIBDIR}/cmake/nesturbator")
    set(LIBFUTURO_MUHTARI_CMAKE_DIR
      "${CMAKE_INSTALL_LIBDIR}/cmake/muhtari")
    set(LIBFUTURO_GABBABOY_CMAKE_DIR
      "${CMAKE_INSTALL_LIBDIR}/cmake/GabbaBoy")
    set(_libfuturo_cmake_dir "${CMAKE_INSTALL_LIBDIR}/cmake/libfuturo")
    configure_package_config_file(
      cmake/libfuturoConfig.cmake.in
      "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfig.cmake"
      INSTALL_DESTINATION "${_libfuturo_cmake_dir}"
      PATH_VARS LIBFUTURO_NESTURBATOR_CMAKE_DIR
        LIBFUTURO_MUHTARI_CMAKE_DIR LIBFUTURO_GABBABOY_CMAKE_DIR)
    write_basic_package_version_file(
      "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfigVersion.cmake"
      VERSION "${PROJECT_VERSION}" COMPATIBILITY ExactVersion)
    install(TARGETS libfuturo EXPORT libfuturoTargets
      ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
      INCLUDES DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
    install(FILES include/libfuturo/libfuturo.h
      DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/libfuturo")
    install(EXPORT libfuturoTargets FILE libfuturoTargets.cmake
      NAMESPACE libfuturo:: DESTINATION "${_libfuturo_cmake_dir}")
    install(FILES
        "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfig.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfigVersion.cmake"
      DESTINATION "${_libfuturo_cmake_dir}")
    install(FILES LICENSE
      DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/libfuturo")
    install(DIRECTORY "${LIBFUTURO_NESTURBATOR_PACKAGE_ROOT}/"
      DESTINATION ".")
    install(FILES "${_nesturbator_private_receipt}"
      DESTINATION "${CMAKE_INSTALL_DATADIR}/libfuturo/nesturbator")
    install(FILES
        "${LIBFUTURO_NESTURBATOR_PACKAGE_ROOT}/LICENSE"
        "${LIBFUTURO_NESTURBATOR_PACKAGE_ROOT}/THIRD-PARTY-NOTICES.md"
        "${LIBFUTURO_NESTURBATOR_PACKAGE_ROOT}/docs/licenses/DABG-ZLIB-LICENSE.txt"
      DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/nesturbator")

    set(_muhtari_cmake_dir "${LIBFUTURO_MUHTARI_CMAKE_DIR}")
    configure_package_config_file(
      cmake/muhtariConfig.cmake.in
      "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfig.cmake"
      INSTALL_DESTINATION "${_muhtari_cmake_dir}")
    write_basic_package_version_file(
      "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfigVersion.cmake"
      VERSION "${LIBFUTURO_MUHTARI_PACKAGE_VERSION}"
      COMPATIBILITY ExactVersion)
    install(TARGETS muhtari EXPORT muhtariTargets
      ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
      INCLUDES DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
    install(FILES "${muhtari_SOURCE_DIR}/include/muhtari.h"
      DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
    install(EXPORT muhtariTargets FILE muhtariTargets.cmake
      NAMESPACE muhtari:: DESTINATION "${_muhtari_cmake_dir}")
    install(FILES
        "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfig.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfigVersion.cmake"
      DESTINATION "${_muhtari_cmake_dir}")
    install(FILES
        "${muhtari_SOURCE_DIR}/LICENSE"
        "${muhtari_SOURCE_DIR}/THIRD-PARTY-NOTICES.md"
      DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/muhtari")

    set(LIBFUTURO_GABBABOY_ARCHIVE_RELATIVE
      "${CMAKE_INSTALL_LIBDIR}/${CMAKE_STATIC_LIBRARY_PREFIX}gabbaboy_core${CMAKE_STATIC_LIBRARY_SUFFIX}")
    set(LIBFUTURO_GABBABOY_INCLUDE_RELATIVE
      "${CMAKE_INSTALL_INCLUDEDIR}")
    configure_package_config_file(
      cmake/GabbaBoyConfig.cmake.in
      "${CMAKE_CURRENT_BINARY_DIR}/GabbaBoyConfig.cmake"
      INSTALL_DESTINATION "${LIBFUTURO_GABBABOY_CMAKE_DIR}")
    write_basic_package_version_file(
      "${CMAKE_CURRENT_BINARY_DIR}/GabbaBoyConfigVersion.cmake"
      VERSION "${LIBFUTURO_GABBABOY_PACKAGE_VERSION}"
      COMPATIBILITY ExactVersion)
    install(TARGETS gabbaboy_core
      ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}")
    install(DIRECTORY "${gabbaboy_SOURCE_DIR}/include/gabbaboy"
      DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
    install(FILES
        "${CMAKE_CURRENT_BINARY_DIR}/GabbaBoyConfig.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/GabbaBoyConfigVersion.cmake"
      DESTINATION "${LIBFUTURO_GABBABOY_CMAKE_DIR}")
    install(FILES
        "${gabbaboy_SOURCE_DIR}/LICENSE"
        "${gabbaboy_SOURCE_DIR}/THIRD_PARTY_NOTICES.md"
      DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/gabbaboy")

    message(STATUS
      "libfuturo combined experimental package: Nesturbator ${LIBFUTURO_NESTURBATOR_PACKAGE_VERSION}, Muhtari API ${_muhtari_verified_api_revision}, GabbaBoy ${_gabbaboy_verified_version}")
    message(STATUS
      "Nesturbator v0.1.35 release receipt: ${LIBFUTURO_NESTURBATOR_RECEIPT_SHA256}; formal NES support remains unqualified")
    return()
  endif()

  add_library(libfuturo STATIC
    src/synthetic.c
    src/nesturbator_adapter.c
    src/sha256.c)
  add_library(libfuturo::libfuturo ALIAS libfuturo)
  target_link_libraries(libfuturo PRIVATE nesturbator::nesturbator)
  target_include_directories(libfuturo PUBLIC
    "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>"
    "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>")
  target_compile_definitions(libfuturo PRIVATE
    "LF_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")

  set(_nesturbator_identity_manifest
    "route=release-package\nversion=${LIBFUTURO_NESTURBATOR_PACKAGE_VERSION}\nsource=${LIBFUTURO_NESTURBATOR_SOURCE_REVISION}\nzip=${LIBFUTURO_NESTURBATOR_ZIP_SHA256}\nreceipt=${LIBFUTURO_NESTURBATOR_RECEIPT_SHA256}\nprovider-archive=${LIBFUTURO_NESTURBATOR_ARCHIVE_SHA256}\nprofile=${LIBFUTURO_NESTURBATOR_PROFILE_ID}\nbase-revision=${LIBFUTURO_GIT_REVISION}\n")
  set(_nesturbator_identity_files
    CMakeLists.txt
    cmake/NesturbatorReleasePackage.cmake
    cmake/NesturbatorReleaseReceipt.cmake
    scripts/check-nesturbator-archive-architecture.sh
    cmake/libfuturoConfig.cmake.in
    include/libfuturo/libfuturo.h
    src/synthetic.c
    src/nesturbator_adapter.c
    src/sha256.c)
  file(GLOB _nesturbator_private_headers CONFIGURE_DEPENDS
    RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.h")
  list(APPEND _nesturbator_identity_files ${_nesturbator_private_headers})
  list(REMOVE_DUPLICATES _nesturbator_identity_files)
  list(SORT _nesturbator_identity_files)
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    ${_nesturbator_identity_files})
  foreach(_identity_file IN LISTS _nesturbator_identity_files)
    if(NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${_identity_file}")
      message(FATAL_ERROR "Missing experimental package build input: ${_identity_file}")
    endif()
    file(SHA256 "${CMAKE_CURRENT_SOURCE_DIR}/${_identity_file}"
      _identity_file_sha)
    string(APPEND _nesturbator_identity_manifest
      "file/${_identity_file}=${_identity_file_sha}\n")
  endforeach()
  foreach(_toolchain_variable CMAKE_C_COMPILER_ID CMAKE_C_COMPILER_VERSION
      CMAKE_C_COMPILER_TARGET CMAKE_SYSTEM_NAME CMAKE_SYSTEM_PROCESSOR
      CMAKE_OSX_ARCHITECTURES CMAKE_OSX_DEPLOYMENT_TARGET CMAKE_BUILD_TYPE
      CMAKE_C_FLAGS CMAKE_C_FLAGS_RELEASE)
    if(DEFINED ${_toolchain_variable})
      string(APPEND _nesturbator_identity_manifest
        "${_toolchain_variable}=${${_toolchain_variable}}\n")
    endif()
  endforeach()
  string(SHA256 _nesturbator_build_fingerprint
    "${_nesturbator_identity_manifest}")
  set(_nesturbator_build_id "sha256:${_nesturbator_build_fingerprint}")
  set(LIBFUTURO_BUILD_ID "${_nesturbator_build_id}")
  target_compile_definitions(libfuturo PRIVATE
    "LF_BUILD_ID=\"${_nesturbator_build_id}\"")

  set(LIBFUTURO_NESTURBATOR_ENABLED TRUE)
  set(LIBFUTURO_MUHTARI_ENABLED FALSE)
  set(LIBFUTURO_MUHTARI_PACKAGE_API_REVISION "0")
  set(LIBFUTURO_MUHTARI_PACKAGE_VERSION "")
  set(LIBFUTURO_MUHTARI_PACKAGE_SOURCE_REVISION "")
  set(LIBFUTURO_GABBABOY_ENABLED FALSE)
  set(LIBFUTURO_GABBABOY_PACKAGE_VERSION "")
  set(LIBFUTURO_GABBABOY_PACKAGE_SOURCE_REVISION "")

  set(_libfuturo_cmake_dir "${CMAKE_INSTALL_LIBDIR}/cmake/libfuturo")
  set(LIBFUTURO_NESTURBATOR_CMAKE_DIR
    "${CMAKE_INSTALL_LIBDIR}/cmake/nesturbator")
  set(LIBFUTURO_MUHTARI_CMAKE_DIR
    "${CMAKE_INSTALL_LIBDIR}/cmake/muhtari")
  set(LIBFUTURO_GABBABOY_CMAKE_DIR
    "${CMAKE_INSTALL_LIBDIR}/cmake/GabbaBoy")
  configure_package_config_file(
    cmake/libfuturoConfig.cmake.in
    "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfig.cmake"
    INSTALL_DESTINATION "${_libfuturo_cmake_dir}"
    PATH_VARS LIBFUTURO_NESTURBATOR_CMAKE_DIR
      LIBFUTURO_MUHTARI_CMAKE_DIR LIBFUTURO_GABBABOY_CMAKE_DIR)
  write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfigVersion.cmake"
    VERSION "${PROJECT_VERSION}" COMPATIBILITY ExactVersion)
  install(TARGETS libfuturo EXPORT libfuturoTargets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    INCLUDES DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
  install(FILES include/libfuturo/libfuturo.h
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/libfuturo")
  install(EXPORT libfuturoTargets FILE libfuturoTargets.cmake
    NAMESPACE libfuturo:: DESTINATION "${_libfuturo_cmake_dir}")
  install(FILES
      "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfig.cmake"
      "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfigVersion.cmake"
    DESTINATION "${_libfuturo_cmake_dir}")
  install(FILES LICENSE
    DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/libfuturo")
  install(DIRECTORY "${LIBFUTURO_NESTURBATOR_PACKAGE_ROOT}/"
    DESTINATION ".")
  install(FILES "${_nesturbator_private_receipt}"
    DESTINATION "${CMAKE_INSTALL_DATADIR}/libfuturo/nesturbator")

  message(STATUS
    "libfuturo experimental Nesturbator package: v${LIBFUTURO_NESTURBATOR_PACKAGE_VERSION} profile=${LIBFUTURO_NESTURBATOR_PROFILE_ID} source=${LIBFUTURO_NESTURBATOR_SOURCE_REVISION}")
  message(STATUS
    "Nesturbator v0.1.35 release receipt: ${LIBFUTURO_NESTURBATOR_RECEIPT_SHA256}; formal NES support remains unqualified")
  return()
endif()

include(cmake/NesturbatorProbe.cmake)
include(cmake/NesturbatorInstrumented.cmake)
add_instrumented_nesturbator()
if(LIBFUTURO_ENABLE_MUHTARI)
  include(cmake/MuhtariProbe.cmake)
endif()
if(LIBFUTURO_ENABLE_GABBABOY)
  include(cmake/GabbaBoyProbe.cmake)
endif()

set(_required_tests "${CMAKE_BINARY_DIR}/required-tests.txt")
set(_required_targets "${CMAKE_BINARY_DIR}/required-targets.txt")
set(_required_route_results "${CMAKE_BINARY_DIR}/required-route-results.txt")
set(_muhtari_api8_required_tests
  "${CMAKE_BINARY_DIR}/muhtari-api8-required-tests.txt")
set(_muhtari_api8_required_targets
  "${CMAKE_BINARY_DIR}/muhtari-api8-required-targets.txt")
file(WRITE "${_required_tests}" "")
file(WRITE "${_required_targets}" "libfuturo\nlibfuturo_test\n")
if(LIBFUTURO_ENABLE_MUHTARI AND
   LIBFUTURO_MUHTARI_API_REVISION STREQUAL "8")
  file(WRITE "${_muhtari_api8_required_tests}" "")
  file(WRITE "${_muhtari_api8_required_targets}" "")
endif()

function(add_required_consumer_test test_name target_name)
  add_test(NAME "${test_name}" COMMAND "$<TARGET_FILE:${target_name}>" ${ARGN})
  set_tests_properties("${test_name}" PROPERTIES TIMEOUT 30)
  file(APPEND "${_required_tests}" "${test_name}\n")
  file(APPEND "${_required_targets}" "${target_name}\n")
endfunction()

function(add_muhtari_api8_consumer_test test_name target_name)
  add_required_consumer_test("${test_name}" "${target_name}" ${ARGN})
  file(APPEND "${_muhtari_api8_required_tests}" "${test_name}\n")
  file(APPEND "${_muhtari_api8_required_targets}" "${target_name}\n")
endfunction()

function(lf_build_fingerprint_record records_var record_name record_value)
  string(SHA256 _record_hash "${record_value}")
  set(_records "${${records_var}}")
  list(APPEND _records "${record_name}=${_record_hash}")
  set(${records_var} "${_records}" PARENT_SCOPE)
endfunction()

function(lf_compute_build_fingerprint target_name result_var)
  set(_records "")
  get_target_property(_target_sources "${target_name}" SOURCES)
  if(NOT _target_sources OR _target_sources MATCHES "-NOTFOUND$")
    message(FATAL_ERROR "Could not enumerate ${target_name} sources for its build identity")
  endif()
  set(_source_labels "")
  foreach(_source IN LISTS _target_sources)
    if(_source MATCHES "\\$<" OR IS_ABSOLUTE "${_source}")
      message(FATAL_ERROR
        "${target_name} source is not a repository-relative build input: ${_source}")
    endif()
    list(APPEND _source_labels "${_source}")
  endforeach()
  list(SORT _source_labels)
  string(JOIN "\n" _source_manifest ${_source_labels})
  lf_build_fingerprint_record(_records "target/${target_name}/sources"
    "${_source_manifest}")

  file(GLOB_RECURSE _project_headers CONFIGURE_DEPENDS
    RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}/include/*.h"
    "${CMAKE_CURRENT_SOURCE_DIR}/src/*.h")
  set(_fingerprint_files
    ${_source_labels}
    ${_project_headers}
    CMakeLists.txt
    cmake/NesturbatorProbe.cmake
    cmake/NesturbatorInstrumented.cmake)
  if(LIBFUTURO_ENABLE_MUHTARI)
    list(APPEND _fingerprint_files cmake/MuhtariProbe.cmake)
  endif()
  if(LIBFUTURO_ENABLE_GABBABOY)
    list(APPEND _fingerprint_files
      tests/installed-consumer/gabbaboy_session.c
      tests/installed-consumer/gabbaboy_fixture.h
      tests/installed-consumer/gabbaboy_oracle.h
      tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h
      tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h
      tests/installed-consumer/gabbaboy_cgb_mbc5_fixture_check.c
      tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h
      tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h
      tests/installed-consumer/gabbaboy_cgb_mbc1_fixture_check.c
      cmake/ExpectGabbaBoySaveRestart.cmake
      cmake/ExpectGabbaBoyOracleFailure.cmake)
  endif()
  if(LIBFUTURO_ENABLE_GABBABOY AND
     "src/gabbaboy_adapter.c" IN_LIST _source_labels)
    list(APPEND _fingerprint_files cmake/GabbaBoyProbe.cmake)
  endif()
  if(LIBFUTURO_ENABLE_COGMASTER AND
     "src/cogmaster_adapter.c" IN_LIST _source_labels)
    list(APPEND _fingerprint_files
      cmake/CorePins.cmake
      docs/receipts/cogmaster-v0.31.0.json
      notices/cogmaster/LICENSE
      notices/cogmaster/THIRD-PARTY-NOTICES.md
      src/cogmaster_adapter.c
      tests/installed-consumer/cogmaster_sms.c)
    foreach(_cogmaster_fixture_file
        tests/installed-consumer/cogmaster_gg.c
        tests/installed-consumer/cogmaster_gg_fixture.h
        tests/installed-consumer/cogmaster_gg_oracle.h
        tests/cogmaster_sms_reference.c
        tests/installed-consumer/cogmaster_sms.c
        tests/installed-consumer/cogmaster_sms_fixture.h
        tests/installed-consumer/cogmaster_sms_oracle.h
        tests/installed-consumer/cogmaster_battery.c
        tests/installed-consumer/fixtures/cogmaster-v0.22.0-battery.sms
        cmake/ExpectCogmasterBatteryRestart.cmake)
      if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${_cogmaster_fixture_file}")
        list(APPEND _fingerprint_files "${_cogmaster_fixture_file}")
      endif()
    endforeach()
  endif()
  list(REMOVE_DUPLICATES _fingerprint_files)
  list(SORT _fingerprint_files)
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    ${_fingerprint_files})
  foreach(_input IN LISTS _fingerprint_files)
    if(NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${_input}")
      message(FATAL_ERROR "Missing ${target_name} build identity input: ${_input}")
    endif()
    file(SHA256 "${CMAKE_CURRENT_SOURCE_DIR}/${_input}" _input_hash)
    lf_build_fingerprint_record(_records "file/${_input}" "${_input_hash}")
  endforeach()

  foreach(_property COMPILE_DEFINITIONS COMPILE_OPTIONS LINK_LIBRARIES
      INCLUDE_DIRECTORIES SYSTEM_INCLUDE_DIRECTORIES COMPILE_FEATURES
      LINK_OPTIONS LINK_DIRECTORIES C_STANDARD C_STANDARD_REQUIRED
      C_EXTENSIONS POSITION_INDEPENDENT_CODE C_VISIBILITY_PRESET
      INTERPROCEDURAL_OPTIMIZATION)
    get_target_property(_value "${target_name}" "${_property}")
    if(NOT _value OR _value MATCHES "-NOTFOUND$")
      set(_value "")
    endif()
    string(JOIN "\n" _joined_value ${_value})
    string(REPLACE "${CMAKE_CURRENT_SOURCE_DIR}" "<source>" _joined_value
      "${_joined_value}")
    string(REPLACE "${CMAKE_BINARY_DIR}" "<build>" _joined_value
      "${_joined_value}")
    lf_build_fingerprint_record(_records
      "target/${target_name}/${_property}" "${_joined_value}")
  endforeach()

  if("src/gabbaboy_adapter.c" IN_LIST _source_labels)
    lf_build_fingerprint_record(_records "selection/gabbaboy"
      "enabled;version=${_gabbaboy_verified_version};source=${_gabbaboy_verified_revision};profile=gabbaboy-dmg-v1;configuration=gabbaboy-dmg-default;adapter-api=1;adapter-behavior=1")
    get_target_property(_gabbaboy_target_sources gabbaboy_core SOURCES)
    get_target_property(_gabbaboy_source_dir gabbaboy_core SOURCE_DIR)
    set(_gabbaboy_fingerprint_files
      "${_gabbaboy_source_dir}/CMakeLists.txt")
    foreach(_gabbaboy_source IN LISTS _gabbaboy_target_sources)
      if(IS_ABSOLUTE "${_gabbaboy_source}")
        list(APPEND _gabbaboy_fingerprint_files "${_gabbaboy_source}")
      else()
        list(APPEND _gabbaboy_fingerprint_files
          "${_gabbaboy_source_dir}/${_gabbaboy_source}")
      endif()
    endforeach()
    file(GLOB_RECURSE _gabbaboy_public_headers CONFIGURE_DEPENDS
      "${_gabbaboy_source_dir}/include/gabbaboy/*.h")
    list(APPEND _gabbaboy_fingerprint_files ${_gabbaboy_public_headers})
    list(REMOVE_DUPLICATES _gabbaboy_fingerprint_files)
    list(SORT _gabbaboy_fingerprint_files)
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
      ${_gabbaboy_fingerprint_files})
    foreach(_gabbaboy_input IN LISTS _gabbaboy_fingerprint_files)
      if(NOT EXISTS "${_gabbaboy_input}")
        message(FATAL_ERROR
          "Missing GabbaBoy fingerprint input: ${_gabbaboy_input}")
      endif()
      file(SHA256 "${_gabbaboy_input}" _gabbaboy_input_hash)
      file(RELATIVE_PATH _gabbaboy_input_label "${_gabbaboy_source_dir}"
        "${_gabbaboy_input}")
      lf_build_fingerprint_record(_records
        "dependency/gabbaboy/${_gabbaboy_input_label}"
        "${_gabbaboy_input_hash}")
    endforeach()
    foreach(_property COMPILE_DEFINITIONS COMPILE_OPTIONS LINK_LIBRARIES
        INCLUDE_DIRECTORIES SYSTEM_INCLUDE_DIRECTORIES COMPILE_FEATURES
        LINK_OPTIONS C_STANDARD C_STANDARD_REQUIRED C_EXTENSIONS)
      get_target_property(_gabbaboy_value gabbaboy_core "${_property}")
      if(NOT _gabbaboy_value OR _gabbaboy_value MATCHES "-NOTFOUND$")
        set(_gabbaboy_value "")
      endif()
      string(JOIN "\n" _gabbaboy_joined_value ${_gabbaboy_value})
      lf_build_fingerprint_record(_records
        "dependency/gabbaboy/target/${_property}"
        "${_gabbaboy_joined_value}")
    endforeach()
  else()
    lf_build_fingerprint_record(_records "selection/gabbaboy" "omitted")
  endif()

  if("src/cogmaster_adapter.c" IN_LIST _source_labels)
    lf_build_fingerprint_record(_records "selection/cogmaster"
      "enabled;tag=${LF_COGMASTER_TAG};commit=${LF_COGMASTER_COMMIT};archive=${_cogmaster_archive_sha256};installed-library=${_cogmaster_library_sha256};receipt=${LIBFUTURO_COGMASTER_RECEIPT_SHA256};license=${LF_COGMASTER_LICENSE_SHA256};notices=${LF_COGMASTER_THIRD_PARTY_NOTICES_SHA256};library=${LF_COGMASTER_LIBRARY_VERSION};api=${LF_COGMASTER_API_VERSION};abi=${LF_COGMASTER_ABI_VERSION};behaviour=${LF_COGMASTER_BEHAVIOUR_REVISION};state=${LF_COGMASTER_STATE_VERSION};profile=cogmaster-sms-ntsc-v1;configuration=sms2-export-ntsc-fm-off;profile=cogmaster-gg-ntsc-v1;configuration=gg-export-ntsc-native-fm-off;adapter-api=1;adapter-behavior=1")
  else()
    lf_build_fingerprint_record(_records "selection/cogmaster" "omitted")
  endif()

  if("src/genewhip_adapter.c" IN_LIST _source_labels)
    lf_build_fingerprint_record(_records "selection/genewhip"
      "enabled;tag=${LF_GENEWHIP_TAG};commit=${LF_GENEWHIP_COMMIT};archive=${LF_GENEWHIP_ARCHIVE_SHA256};checksums=${LF_GENEWHIP_CHECKSUMS_SHA256};qualification=${LF_GENEWHIP_QUALIFICATION_SHA256};installed-library=${_genewhip_library_sha256};runtime=${_genewhip_qualification_runtime_identity};license=${LF_GENEWHIP_LICENSE_SHA256};singlestep-tests=${LF_GENEWHIP_SINGLESTEPTESTS_LICENSE_SHA256};ymfm=${LF_GENEWHIP_YMFM_NOTICE_SHA256};api=${LF_GENEWHIP_API_VERSION};profile=genewhip-ntsc-v1;configuration=genewhip-va3-ntsc-u-linear;adapter-api=1;adapter-behavior=2")
    list(APPEND _fingerprint_files
      cmake/CorePins.cmake
      tests/installed-consumer/genewhip.c
      tests/installed-consumer/genewhip_fixture.h
      tests/installed-consumer/genewhip_oracle.h
      tests/genewhip_reference.c)
  else()
    lf_build_fingerprint_record(_records "selection/genewhip" "omitted")
  endif()

  if(target_name STREQUAL "libfuturo")
    foreach(_provider TWENTYSIXHUNDO COLECOLOCO)
      if(LIBFUTURO_ENABLE_${_provider})
        lf_build_fingerprint_record(_records "selection/${_provider}"
          "${LF_${_provider}_COMMIT};${LF_${_provider}_SOURCE_SHA256};${LF_${_provider}_VERSIONS}")
      endif()
    endforeach()
  endif()

  foreach(_variable CMAKE_BUILD_TYPE CMAKE_CONFIGURATION_TYPES CMAKE_C_STANDARD
      CMAKE_C_STANDARD_REQUIRED CMAKE_C_EXTENSIONS CMAKE_C_COMPILER_ID
      CMAKE_C_COMPILER_VERSION CMAKE_C_COMPILER_TARGET
      CMAKE_C_COMPILER_ARCHITECTURE_ID CMAKE_C_COMPILER_FRONTEND_VARIANT
      CMAKE_C_COMPILER_ARG1 CMAKE_C_COMPILER_LAUNCHER
      CMAKE_C_COMPILER_EXTERNAL_TOOLCHAIN CMAKE_C_FLAGS CMAKE_C_FLAGS_DEBUG
      CMAKE_C_FLAGS_RELEASE CMAKE_C_FLAGS_RELWITHDEBINFO
      CMAKE_C_FLAGS_MINSIZEREL CMAKE_SYSTEM_NAME CMAKE_SYSTEM_PROCESSOR
      CMAKE_SIZEOF_VOID_P CMAKE_C_BYTE_ORDER CMAKE_OSX_ARCHITECTURES
      CMAKE_OSX_DEPLOYMENT_TARGET CMAKE_INTERPROCEDURAL_OPTIMIZATION
      CMAKE_STATIC_LINKER_FLAGS CMAKE_STATIC_LINKER_FLAGS_DEBUG
      CMAKE_STATIC_LINKER_FLAGS_RELEASE)
    if(DEFINED ${_variable})
      set(_value "${${_variable}}")
    else()
      set(_value "")
    endif()
    string(REPLACE "${CMAKE_CURRENT_SOURCE_DIR}" "<source>" _value "${_value}")
    string(REPLACE "${CMAKE_BINARY_DIR}" "<build>" _value "${_value}")
    lf_build_fingerprint_record(_records "toolchain/${_variable}" "${_value}")
  endforeach()

  if(DEFINED CMAKE_C_COMPILER_LAUNCHER AND
     NOT "${CMAKE_C_COMPILER_LAUNCHER}" STREQUAL "")
    foreach(_launcher IN LISTS CMAKE_C_COMPILER_LAUNCHER)
      get_filename_component(_launcher_name "${_launcher}" NAME)
      execute_process(COMMAND "${_launcher}" --version
        RESULT_VARIABLE _launcher_result
        OUTPUT_VARIABLE _launcher_output
        ERROR_VARIABLE _launcher_error
        OUTPUT_STRIP_TRAILING_WHITESPACE
        ERROR_STRIP_TRAILING_WHITESPACE)
      lf_build_fingerprint_record(_records "toolchain/compiler-launcher/name"
        "${_launcher_name}")
      lf_build_fingerprint_record(_records "toolchain/compiler-launcher/version"
        "${_launcher_result}:${_launcher_output}:${_launcher_error}")
    endforeach()
  endif()

  foreach(_variable CMAKE_OSX_SYSROOT CMAKE_SYSROOT CMAKE_SYSROOT_COMPILE
      CMAKE_SYSROOT_LINK)
    if(DEFINED ${_variable} AND NOT "${${_variable}}" STREQUAL "")
      get_filename_component(_value "${${_variable}}" NAME)
    else()
      set(_value "default")
    endif()
    lf_build_fingerprint_record(_records "toolchain/${_variable}" "${_value}")
  endforeach()

  get_filename_component(_compiler_name "${CMAKE_C_COMPILER}" NAME)
  lf_build_fingerprint_record(_records "toolchain/compiler-name" "${_compiler_name}")
  execute_process(COMMAND "${CMAKE_C_COMPILER}" --version
    RESULT_VARIABLE _compiler_version_result
    OUTPUT_VARIABLE _compiler_version_output
    ERROR_VARIABLE _compiler_version_error
    OUTPUT_STRIP_TRAILING_WHITESPACE
    ERROR_STRIP_TRAILING_WHITESPACE)
  lf_build_fingerprint_record(_records "toolchain/compiler-version-result"
    "${_compiler_version_result}")
  lf_build_fingerprint_record(_records "toolchain/compiler-version-output"
    "${_compiler_version_output}\n${_compiler_version_error}")

  foreach(_tool CMAKE_AR CMAKE_RANLIB)
    if(DEFINED ${_tool} AND NOT "${${_tool}}" STREQUAL "")
      get_filename_component(_tool_name "${${_tool}}" NAME)
      execute_process(COMMAND "${${_tool}}" --version
        RESULT_VARIABLE _tool_version_result
        OUTPUT_VARIABLE _tool_version_output
        ERROR_VARIABLE _tool_version_error
        OUTPUT_STRIP_TRAILING_WHITESPACE
        ERROR_STRIP_TRAILING_WHITESPACE)
      lf_build_fingerprint_record(_records "toolchain/${_tool}/name"
        "${_tool_name}")
      lf_build_fingerprint_record(_records "toolchain/${_tool}/version-result"
        "${_tool_version_result}")
      lf_build_fingerprint_record(_records "toolchain/${_tool}/version-output"
        "${_tool_version_output}\n${_tool_version_error}")
    endif()
  endforeach()

  if(APPLE)
    foreach(_sdk_query --show-sdk-version --show-sdk-build-version)
      execute_process(COMMAND xcrun --sdk macosx "${_sdk_query}"
        RESULT_VARIABLE _sdk_result
        OUTPUT_VARIABLE _sdk_output
        ERROR_VARIABLE _sdk_error
        OUTPUT_STRIP_TRAILING_WHITESPACE
        ERROR_STRIP_TRAILING_WHITESPACE)
      lf_build_fingerprint_record(_records "toolchain/macos-sdk/${_sdk_query}"
        "${_sdk_result}:${_sdk_output}:${_sdk_error}")
    endforeach()
  endif()

  lf_build_fingerprint_record(_records "source/git-revision"
    "${LIBFUTURO_GIT_REVISION}")
  lf_build_fingerprint_record(_records "source/nesturbator-revision"
    "${_nesturbator_verified_revision}")
  if(LIBFUTURO_ENABLE_MUHTARI AND target_name STREQUAL "libfuturo")
    lf_build_fingerprint_record(_records "source/muhtari-api-revision"
      "${_muhtari_verified_api_revision}")
    lf_build_fingerprint_record(_records "source/muhtari-revision"
      "${_muhtari_verified_revision}")
    foreach(_property IN ITEMS SOURCES COMPILE_DEFINITIONS COMPILE_OPTIONS
        INCLUDE_DIRECTORIES SYSTEM_INCLUDE_DIRECTORIES COMPILE_FEATURES
        LINK_LIBRARIES INTERFACE_COMPILE_DEFINITIONS
        INTERFACE_COMPILE_OPTIONS INTERFACE_INCLUDE_DIRECTORIES
        INTERFACE_LINK_LIBRARIES LINK_OPTIONS C_STANDARD C_STANDARD_REQUIRED
        C_EXTENSIONS POSITION_INDEPENDENT_CODE)
      get_target_property(_muhtari_value muhtari "${_property}")
      if(NOT _muhtari_value OR _muhtari_value MATCHES "-NOTFOUND$")
        set(_muhtari_value "")
      endif()
      string(JOIN "\n" _muhtari_joined_value ${_muhtari_value})
      lf_build_fingerprint_record(_records
        "muhtari-target/${_property}" "${_muhtari_joined_value}")
    endforeach()
    get_cmake_property(_muhtari_cache_variables CACHE_VARIABLES)
    foreach(_muhtari_cache_variable IN LISTS _muhtari_cache_variables)
      if(_muhtari_cache_variable MATCHES "^MUHTARI_")
        get_property(_muhtari_cache_value CACHE
          "${_muhtari_cache_variable}" PROPERTY VALUE)
        lf_build_fingerprint_record(_records
          "muhtari-option/${_muhtari_cache_variable}"
          "${_muhtari_cache_value}")
      endif()
    endforeach()
  endif()
  list(SORT _records)
  string(JOIN "\n" _manifest ${_records})
  string(SHA256 _fingerprint "${_manifest}")
  set(${result_var} "sha256:${_fingerprint}" PARENT_SCOPE)
endfunction()

add_library(libfuturo STATIC
  src/synthetic.c
  src/nesturbator_adapter.c
  src/sha256.c
)
add_library(libfuturo::libfuturo ALIAS libfuturo)
target_link_libraries(libfuturo PRIVATE nesturbator::nesturbator)
if(LIBFUTURO_ENABLE_MUHTARI)
  target_sources(libfuturo PRIVATE src/muhtari_adapter.c)
  target_link_libraries(libfuturo PRIVATE muhtari::muhtari)
  target_compile_definitions(libfuturo PRIVATE
    LF_HAS_MUHTARI=1
    "LF_MUHTARI_API_REVISION=${_muhtari_verified_api_revision}"
    "LF_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\"")
  set(LIBFUTURO_MUHTARI_ENABLED TRUE)
  set(LIBFUTURO_MUHTARI_PACKAGE_API_REVISION
    "${_muhtari_verified_api_revision}")
  set(LIBFUTURO_MUHTARI_PACKAGE_VERSION "${_muhtari_verified_version}")
  set(LIBFUTURO_MUHTARI_PACKAGE_SOURCE_REVISION
    "${_muhtari_verified_revision}")
else()
  set(LIBFUTURO_MUHTARI_ENABLED FALSE)
  set(LIBFUTURO_MUHTARI_PACKAGE_API_REVISION "0")
  set(LIBFUTURO_MUHTARI_PACKAGE_VERSION "")
  set(LIBFUTURO_MUHTARI_PACKAGE_SOURCE_REVISION "")
endif()
if(LIBFUTURO_ENABLE_GABBABOY)
  target_sources(libfuturo PRIVATE src/gabbaboy_adapter.c)
  target_link_libraries(libfuturo PRIVATE GabbaBoy::core)
  target_compile_definitions(libfuturo PRIVATE
    LF_HAS_GABBABOY=1
    "LF_GABBABOY_SOURCE_REVISION=\"${_gabbaboy_verified_revision}\""
    "LF_GABBABOY_VERSION=\"${_gabbaboy_verified_version}\"")
  set(LIBFUTURO_GABBABOY_ENABLED TRUE)
  set(LIBFUTURO_GABBABOY_PACKAGE_VERSION "${_gabbaboy_verified_version}")
  set(LIBFUTURO_GABBABOY_PACKAGE_SOURCE_REVISION
    "${_gabbaboy_verified_revision}")
else()
  set(LIBFUTURO_GABBABOY_ENABLED FALSE)
  set(LIBFUTURO_GABBABOY_PACKAGE_VERSION "")
  set(LIBFUTURO_GABBABOY_PACKAGE_SOURCE_REVISION "")
endif()
if(LIBFUTURO_ENABLE_COGMASTER)
  target_sources(libfuturo PRIVATE src/cogmaster_adapter.c)
  target_link_libraries(libfuturo PRIVATE cogmaster::cogmaster)
  target_compile_definitions(libfuturo PRIVATE
    LF_HAS_COGMASTER=1
    "LF_COGMASTER_PIN_LIBRARY_MAJOR=${LF_COGMASTER_LIBRARY_MAJOR}"
    "LF_COGMASTER_PIN_LIBRARY_MINOR=${LF_COGMASTER_LIBRARY_MINOR}"
    "LF_COGMASTER_PIN_LIBRARY_PATCH=${LF_COGMASTER_LIBRARY_PATCH}"
    "LF_COGMASTER_PIN_API_VERSION=${LF_COGMASTER_API_VERSION}"
    "LF_COGMASTER_PIN_ABI_VERSION=${LF_COGMASTER_ABI_VERSION}"
    "LF_COGMASTER_PIN_BEHAVIOUR_REVISION=${LF_COGMASTER_BEHAVIOUR_REVISION}"
    "LF_COGMASTER_PIN_STATE_VERSION=${LF_COGMASTER_STATE_VERSION}")
endif()
if(LIBFUTURO_ENABLE_GENEWHIP)
  target_sources(libfuturo PRIVATE src/genewhip_adapter.c)
  target_link_libraries(libfuturo PRIVATE Genewhip::core)
  target_compile_definitions(libfuturo PRIVATE
    LF_HAS_GENEWHIP=1
    "LF_GENEWHIP_PIN_API_VERSION=${LF_GENEWHIP_API_VERSION}")
endif()
if(LIBFUTURO_ENABLE_TWENTYSIXHUNDO OR LIBFUTURO_ENABLE_COLECOLOCO)
  include(cmake/CorePins.cmake)
  include(cmake/Wave2Providers.cmake)
endif()
if(LIBFUTURO_ENABLE_TWENTYSIXHUNDO)
  lf_add_wave2_provider(twentysixhundo twentysixhundo twentysixhundo/twentysixhundo.h
    LICENSE NOTICE)
  target_sources(libfuturo PRIVATE src/twentysixhundo_adapter.c)
  target_compile_definitions(libfuturo PRIVATE LF_HAS_TWENTYSIXHUNDO=1
    "LF_TWENTYSIXHUNDO_SOURCE_REVISION=\"${LF_TWENTYSIXHUNDO_COMMIT}\"")
  if(BUILD_TESTING)
    add_executable(twentysixhundo_reference tests/twentysixhundo_reference.c)
    target_link_libraries(twentysixhundo_reference PRIVATE libfuturo)
    add_test(NAME twentysixhundo_reference COMMAND twentysixhundo_reference)
    set_tests_properties(twentysixhundo_reference PROPERTIES TIMEOUT 20)
  endif()
endif()
if(LIBFUTURO_ENABLE_COLECOLOCO)
  lf_add_wave2_provider(colecoloco colecoloco_core colecoloco.h
    LICENSE NOTICE THIRD-PARTY-NOTICES.md third_party/NOTICE.z80)
  target_sources(libfuturo PRIVATE src/colecoloco_adapter.c)
  target_compile_definitions(libfuturo PRIVATE LF_HAS_COLECOLOCO=1)
  if(BUILD_TESTING)
    add_executable(colecoloco_playback tests/wave2-package/colecoloco_playback.c)
    target_link_libraries(colecoloco_playback PRIVATE libfuturo ColecoLoco::core)
    target_compile_options(colecoloco_playback PRIVATE -UNDEBUG)
    find_package(Python3 REQUIRED COMPONENTS Interpreter)
    set(_coleco_fixture_dir "${CMAKE_CURRENT_BINARY_DIR}/colecoloco-fixtures")
    set(_coleco_firmware "${_coleco_fixture_dir}/firmware.bin")
    set(_coleco_cart "${_coleco_fixture_dir}/gem-grid.col")
    add_custom_command(OUTPUT "${_coleco_firmware}" "${_coleco_cart}"
      COMMAND "${CMAKE_COMMAND}" -E env PYTHONDONTWRITEBYTECODE=1
        "${Python3_EXECUTABLE}" "${LF_COLECOLOCO_VERIFIED_SOURCE}/fixtures/emit.py"
        --out-dir "${_coleco_fixture_dir}" --include "${_coleco_fixture_dir}/shim.inc"
      COMMAND "${CMAKE_COMMAND}" -E copy
        "${_coleco_fixture_dir}/gem-grid.bin" "${_coleco_cart}"
      DEPENDS "${LF_COLECOLOCO_VERIFIED_SOURCE}/fixtures/emit.py"
      VERBATIM)
    add_custom_target(colecoloco_playback_fixtures
      DEPENDS "${_coleco_firmware}" "${_coleco_cart}")
    add_dependencies(colecoloco_playback colecoloco_playback_fixtures)
    add_test(NAME colecoloco_playback COMMAND colecoloco_playback
      "${_coleco_firmware}" "${_coleco_cart}")
    set_tests_properties(colecoloco_playback PROPERTIES TIMEOUT 20)
  endif()
endif()
set(LIBFUTURO_GABBABOY_CONFIGURED_VERSION
  "${LIBFUTURO_GABBABOY_PACKAGE_VERSION}" CACHE INTERNAL
  "Verified GabbaBoy version selected for this configured build" FORCE)
set(LIBFUTURO_GABBABOY_CONFIGURED_SOURCE_REVISION
  "${LIBFUTURO_GABBABOY_PACKAGE_SOURCE_REVISION}" CACHE INTERNAL
  "Verified GabbaBoy source revision selected for this configured build" FORCE)

set(LIBFUTURO_COGMASTER_PACKAGE_CMAKE_DIR
  "${CMAKE_INSTALL_LIBDIR}/cmake/cogmaster")
set(LIBFUTURO_GENEWHIP_PACKAGE_CMAKE_DIR
  "${CMAKE_INSTALL_LIBDIR}/cmake/genewhip")
if(LIBFUTURO_ENABLE_COGMASTER)
  set(LIBFUTURO_COGMASTER_ENABLED TRUE)
  set(LIBFUTURO_COGMASTER_TAG "${LF_COGMASTER_TAG}")
  set(LIBFUTURO_COGMASTER_COMMIT "${LF_COGMASTER_COMMIT}")
  set(LIBFUTURO_COGMASTER_ARCHIVE_SHA256 "${LF_COGMASTER_ARCHIVE_SHA256}")
  set(LIBFUTURO_COGMASTER_LIBRARY_SHA256 "${_cogmaster_library_sha256}")
  set(LIBFUTURO_COGMASTER_LIBRARY_VERSION "${LF_COGMASTER_LIBRARY_VERSION}")
  set(LIBFUTURO_COGMASTER_API_VERSION "${LF_COGMASTER_API_VERSION}")
  set(LIBFUTURO_COGMASTER_ABI_VERSION "${LF_COGMASTER_ABI_VERSION}")
  set(LIBFUTURO_COGMASTER_BEHAVIOUR_REVISION
    "${LF_COGMASTER_BEHAVIOUR_REVISION}")
  set(LIBFUTURO_COGMASTER_STATE_VERSION "${LF_COGMASTER_STATE_VERSION}")
  set(LIBFUTURO_COGMASTER_ARCHIVE_RELATIVE_PATH
    "${CMAKE_INSTALL_LIBDIR}/libcogmaster.a")
  set(LIBFUTURO_COGMASTER_RECEIPT_RELATIVE_PATH
    "${CMAKE_INSTALL_DATADIR}/libfuturo/cogmaster/${LF_COGMASTER_TAG}.json")
  set(LIBFUTURO_COGMASTER_LICENSE_RELATIVE_PATH
    "${CMAKE_INSTALL_DATADIR}/licenses/cogmaster/LICENSE")
  set(LIBFUTURO_COGMASTER_NOTICES_RELATIVE_PATH
    "${CMAKE_INSTALL_DATADIR}/licenses/cogmaster/THIRD-PARTY-NOTICES.md")
  file(READ "${CMAKE_CURRENT_SOURCE_DIR}/docs/receipts/cogmaster-v0.31.0.json"
    _cogmaster_receipt_json)
  string(JSON _cogmaster_receipt_json SET "${_cogmaster_receipt_json}"
    installed_static_library path
    "\"${LIBFUTURO_COGMASTER_ARCHIVE_RELATIVE_PATH}\"")
  set(_cogmaster_configured_receipt
    "${CMAKE_CURRENT_BINARY_DIR}/cogmaster-${LF_COGMASTER_TAG}-receipt.json")
  file(WRITE "${_cogmaster_configured_receipt}"
    "${_cogmaster_receipt_json}\n")
  file(SHA256 "${_cogmaster_configured_receipt}"
    LIBFUTURO_COGMASTER_RECEIPT_SHA256)
else()
  set(LIBFUTURO_COGMASTER_ENABLED FALSE)
  foreach(_cogmaster_package_value IN ITEMS TAG COMMIT ARCHIVE_SHA256
      LIBRARY_SHA256 LIBRARY_VERSION API_VERSION ABI_VERSION
      BEHAVIOUR_REVISION STATE_VERSION ARCHIVE_RELATIVE_PATH
      RECEIPT_RELATIVE_PATH LICENSE_RELATIVE_PATH NOTICES_RELATIVE_PATH
      RECEIPT_SHA256)
    set("LIBFUTURO_COGMASTER_${_cogmaster_package_value}" "")
  endforeach()
endif()
if(LIBFUTURO_ENABLE_GENEWHIP)
  set(LIBFUTURO_GENEWHIP_ENABLED TRUE)
  set(LIBFUTURO_GENEWHIP_TAG "${LF_GENEWHIP_TAG}")
  set(LIBFUTURO_GENEWHIP_COMMIT "${LF_GENEWHIP_COMMIT}")
  set(LIBFUTURO_GENEWHIP_ARCHIVE_NAME "${LF_GENEWHIP_ARCHIVE_NAME}")
  set(LIBFUTURO_GENEWHIP_ARCHIVE_SHA256 "${LF_GENEWHIP_ARCHIVE_SHA256}")
  set(LIBFUTURO_GENEWHIP_CHECKSUMS_SHA256
    "${LF_GENEWHIP_CHECKSUMS_SHA256}")
  set(LIBFUTURO_GENEWHIP_LIBRARY_SHA256 "${_genewhip_library_sha256}")
  set(LIBFUTURO_GENEWHIP_QUALIFICATION_SHA256
    "${LF_GENEWHIP_QUALIFICATION_SHA256}")
  set(LIBFUTURO_GENEWHIP_RUNTIME_CONTENT_IDENTITY
    "${_genewhip_qualification_runtime_identity}")
  set(LIBFUTURO_GENEWHIP_API_VERSION "${LF_GENEWHIP_API_VERSION}")
  set(LIBFUTURO_GENEWHIP_ARCHIVE_RELATIVE_PATH
    "${CMAKE_INSTALL_LIBDIR}/libgenewhip_core.a")
  set(LIBFUTURO_GENEWHIP_QUALIFICATION_RELATIVE_PATH
    "${CMAKE_INSTALL_DATADIR}/libfuturo/genewhip/${LF_GENEWHIP_QUALIFICATION_NAME}")
  set(LIBFUTURO_GENEWHIP_LICENSE_RELATIVE_PATH
    "${CMAKE_INSTALL_DATADIR}/licenses/genewhip/LICENSE")
  set(LIBFUTURO_GENEWHIP_SINGLESTEPTESTS_LICENSE_RELATIVE_PATH
    "${CMAKE_INSTALL_DATADIR}/licenses/genewhip/SingleStepTests-LICENSE")
  set(LIBFUTURO_GENEWHIP_YMFM_NOTICE_RELATIVE_PATH
    "${CMAKE_INSTALL_DATADIR}/licenses/genewhip/THIRD-PARTY-ymfm.txt")
else()
  set(LIBFUTURO_GENEWHIP_ENABLED FALSE)
  foreach(_genewhip_package_value IN ITEMS TAG COMMIT ARCHIVE_SHA256
      ARCHIVE_NAME CHECKSUMS_SHA256 LIBRARY_SHA256 QUALIFICATION_SHA256
      RUNTIME_CONTENT_IDENTITY API_VERSION
      ARCHIVE_RELATIVE_PATH QUALIFICATION_RELATIVE_PATH
      LICENSE_RELATIVE_PATH SINGLESTEPTESTS_LICENSE_RELATIVE_PATH
      YMFM_NOTICE_RELATIVE_PATH)
    set("LIBFUTURO_GENEWHIP_${_genewhip_package_value}" "")
  endforeach()
endif()
set(LIBFUTURO_MUHTARI_CONFIGURED_API_REVISION
  "${LIBFUTURO_MUHTARI_PACKAGE_API_REVISION}" CACHE INTERNAL
  "Verified Muhtari API revision selected for this configured build" FORCE)
set(LIBFUTURO_MUHTARI_CONFIGURED_VERSION
  "${LIBFUTURO_MUHTARI_PACKAGE_VERSION}" CACHE INTERNAL
  "Verified Muhtari version selected for this configured build" FORCE)
set(LIBFUTURO_MUHTARI_CONFIGURED_SOURCE_REVISION
  "${LIBFUTURO_MUHTARI_PACKAGE_SOURCE_REVISION}" CACHE INTERNAL
  "Verified Muhtari source revision selected for this configured build" FORCE)
target_include_directories(libfuturo PUBLIC
  "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>"
  "$<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>"
)
target_compile_definitions(libfuturo PRIVATE
  "LF_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")

# Keep the installed library free of test-only sanitizer runtime requirements.
# Local conformance and behavior tests link this private instrumented build.
add_library(libfuturo_test STATIC
  src/synthetic.c
  src/nesturbator_adapter.c
  src/sha256.c
)
target_link_libraries(libfuturo_test PRIVATE nesturbator_instrumented)
target_include_directories(libfuturo_test PUBLIC
  "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>"
)
target_compile_definitions(libfuturo_test PRIVATE
  LF_NESTURBATOR_TESTING=1
  "LF_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")
if(LIBFUTURO_ENABLE_GABBABOY)
  target_sources(libfuturo_test PRIVATE src/gabbaboy_adapter.c)
  target_link_libraries(libfuturo_test PRIVATE GabbaBoy::core)
  target_compile_definitions(libfuturo_test PRIVATE
    LF_HAS_GABBABOY=1
    LF_GABBABOY_TESTING=1
    "LF_GABBABOY_SOURCE_REVISION=\"${_gabbaboy_verified_revision}\""
    "LF_GABBABOY_VERSION=\"${_gabbaboy_verified_version}\"")
endif()

lf_compute_build_fingerprint(libfuturo _libfuturo_build_id)
lf_compute_build_fingerprint(libfuturo_test _libfuturo_test_build_id)
target_compile_definitions(libfuturo PRIVATE
  "LF_BUILD_ID=\"${_libfuturo_build_id}\"")
target_compile_definitions(libfuturo_test PRIVATE
  "LF_BUILD_ID=\"${_libfuturo_test_build_id}\"")

set(_libfuturo_cmake_dir "${CMAKE_INSTALL_LIBDIR}/cmake/libfuturo")
set(LIBFUTURO_NESTURBATOR_CMAKE_DIR
  "${CMAKE_INSTALL_LIBDIR}/cmake/nesturbator")
set(LIBFUTURO_MUHTARI_CMAKE_DIR
  "${CMAKE_INSTALL_LIBDIR}/cmake/muhtari")
set(LIBFUTURO_GABBABOY_CMAKE_DIR
  "${CMAKE_INSTALL_LIBDIR}/cmake/GabbaBoy")
configure_package_config_file(
  cmake/libfuturoConfig.cmake.in
  "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfig.cmake"
  INSTALL_DESTINATION "${_libfuturo_cmake_dir}"
  PATH_VARS LIBFUTURO_NESTURBATOR_CMAKE_DIR LIBFUTURO_MUHTARI_CMAKE_DIR
    LIBFUTURO_GABBABOY_CMAKE_DIR LIBFUTURO_COGMASTER_PACKAGE_CMAKE_DIR
    LIBFUTURO_GENEWHIP_PACKAGE_CMAKE_DIR
)
write_basic_package_version_file(
  "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfigVersion.cmake"
  VERSION "${PROJECT_VERSION}"
  COMPATIBILITY ExactVersion
)
install(TARGETS libfuturo EXPORT libfuturoTargets
  ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
  INCLUDES DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
)
install(FILES include/libfuturo/libfuturo.h
  DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/libfuturo"
)
install(EXPORT libfuturoTargets FILE libfuturoTargets.cmake
  NAMESPACE libfuturo:: DESTINATION "${_libfuturo_cmake_dir}"
)
install(FILES
    "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfig.cmake"
    "${CMAKE_CURRENT_BINARY_DIR}/libfuturoConfigVersion.cmake"
  DESTINATION "${_libfuturo_cmake_dir}"
)
install(FILES LICENSE DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/libfuturo")
install(FILES
    "${nesturbator_SOURCE_DIR}/LICENSE"
    "${nesturbator_SOURCE_DIR}/THIRD-PARTY-NOTICES.md"
  DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/nesturbator")

if(LIBFUTURO_ENABLE_COGMASTER)
  install(FILES "${_cogmaster_extract}/lib/libcogmaster.a"
    DESTINATION "${CMAKE_INSTALL_LIBDIR}")
  install(FILES "${_cogmaster_configured_receipt}"
    DESTINATION "${CMAKE_INSTALL_DATADIR}/libfuturo/cogmaster"
    RENAME "${LF_COGMASTER_TAG}.json")
  # The default enabled install carries the same exact notices as the
  # separately selectable lf_core_notices component below.
  install(FILES
      notices/cogmaster/LICENSE
      notices/cogmaster/THIRD-PARTY-NOTICES.md
    DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/cogmaster")
endif()

if(LIBFUTURO_ENABLE_GENEWHIP)
  install(FILES "${_genewhip_sdk_root}/lib/libgenewhip_core.a"
    DESTINATION "${CMAKE_INSTALL_LIBDIR}")
  install(FILES "${_genewhip_qualification}"
    DESTINATION "${CMAKE_INSTALL_DATADIR}/libfuturo/genewhip")
  install(FILES
      notices/genewhip/LICENSE
      notices/genewhip/SingleStepTests-LICENSE
      notices/genewhip/THIRD-PARTY-ymfm.txt
    DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/genewhip")
endif()

if(LIBFUTURO_ENABLE_MUHTARI)
  set(_muhtari_cmake_dir "${CMAKE_INSTALL_LIBDIR}/cmake/muhtari")
  configure_package_config_file(
    cmake/muhtariConfig.cmake.in
    "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfig.cmake"
    INSTALL_DESTINATION "${_muhtari_cmake_dir}")
  write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfigVersion.cmake"
    VERSION "${LIBFUTURO_MUHTARI_PACKAGE_VERSION}"
    COMPATIBILITY ExactVersion)
  install(TARGETS muhtari EXPORT muhtariTargets
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    INCLUDES DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
  install(FILES "${muhtari_SOURCE_DIR}/include/muhtari.h"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
  install(EXPORT muhtariTargets FILE muhtariTargets.cmake
    NAMESPACE muhtari:: DESTINATION "${_muhtari_cmake_dir}")
  install(FILES
      "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfig.cmake"
      "${CMAKE_CURRENT_BINARY_DIR}/muhtariConfigVersion.cmake"
    DESTINATION "${_muhtari_cmake_dir}")
  install(FILES
      "${muhtari_SOURCE_DIR}/LICENSE"
      "${muhtari_SOURCE_DIR}/THIRD-PARTY-NOTICES.md"
    DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/muhtari")
endif()

if(LIBFUTURO_ENABLE_GABBABOY)
  set(_gabbaboy_cmake_dir "${LIBFUTURO_GABBABOY_CMAKE_DIR}")
  set(LIBFUTURO_GABBABOY_ARCHIVE_RELATIVE
    "${CMAKE_INSTALL_LIBDIR}/${CMAKE_STATIC_LIBRARY_PREFIX}gabbaboy_core${CMAKE_STATIC_LIBRARY_SUFFIX}")
  set(LIBFUTURO_GABBABOY_INCLUDE_RELATIVE
    "${CMAKE_INSTALL_INCLUDEDIR}")
  configure_package_config_file(
    cmake/GabbaBoyConfig.cmake.in
    "${CMAKE_CURRENT_BINARY_DIR}/GabbaBoyConfig.cmake"
    INSTALL_DESTINATION "${_gabbaboy_cmake_dir}")
  write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/GabbaBoyConfigVersion.cmake"
    VERSION "${LIBFUTURO_GABBABOY_PACKAGE_VERSION}"
    COMPATIBILITY ExactVersion)
  install(TARGETS gabbaboy_core
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}")
  install(DIRECTORY "${gabbaboy_SOURCE_DIR}/include/gabbaboy"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
  install(FILES
      "${CMAKE_CURRENT_BINARY_DIR}/GabbaBoyConfig.cmake"
      "${CMAKE_CURRENT_BINARY_DIR}/GabbaBoyConfigVersion.cmake"
    DESTINATION "${_gabbaboy_cmake_dir}")
  install(FILES
      "${gabbaboy_SOURCE_DIR}/LICENSE"
      "${gabbaboy_SOURCE_DIR}/THIRD_PARTY_NOTICES.md"
    DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/gabbaboy")
endif()

add_executable(synthetic_host examples/synthetic/main.c)
target_link_libraries(synthetic_host PRIVATE libfuturo_test)
add_required_consumer_test(synthetic_tracer synthetic_host)

add_executable(synthetic_session tests/synthetic_session.c)
target_link_libraries(synthetic_session PRIVATE libfuturo_test)
add_required_consumer_test(synthetic_session synthetic_session)

if(BUILD_TESTING AND LIBFUTURO_ENABLE_COGMASTER)
  set(_cogmaster_gg_eeprom_fixture
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer/fixtures/cogmaster-v0.22.0-eeprom.gg")
  add_executable(cogmaster_gg_source_consumer
    tests/installed-consumer/cogmaster_gg.c
    src/sha256.c)
  target_link_libraries(cogmaster_gg_source_consumer PRIVATE libfuturo)
  target_include_directories(cogmaster_gg_source_consumer PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
  target_compile_options(cogmaster_gg_source_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME cogmaster_gg_source
    COMMAND cogmaster_gg_source_consumer --source
      "${_cogmaster_gg_eeprom_fixture}")
  file(APPEND "${_required_tests}" "cogmaster_gg_source\n")
  file(APPEND "${_required_targets}" "cogmaster_gg_source_consumer\n")
  set_tests_properties(cogmaster_gg_source PROPERTIES
    LABELS "cogmaster-profile"
    TIMEOUT 30)

  add_test(NAME cogmaster_gg_oracle_controls
    COMMAND cogmaster_gg_source_consumer --oracle-controls)
  set_tests_properties(cogmaster_gg_oracle_controls PROPERTIES
    LABELS "cogmaster-profile"
    TIMEOUT 30)

  set(_cogmaster_battery_fixture
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer/fixtures/cogmaster-v0.22.0-battery.sms")
  add_executable(cogmaster_battery_source_consumer
    tests/installed-consumer/cogmaster_battery.c
    src/sha256.c)
  target_link_libraries(cogmaster_battery_source_consumer PRIVATE libfuturo)
  target_include_directories(cogmaster_battery_source_consumer PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
  target_compile_options(cogmaster_battery_source_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME cogmaster_battery_contract
    COMMAND cogmaster_battery_source_consumer --contract
      "${_cogmaster_battery_fixture}")
  file(APPEND "${_required_tests}" "cogmaster_battery_contract\n")
  file(APPEND "${_required_targets}" "cogmaster_battery_source_consumer\n")
  set_tests_properties(cogmaster_battery_contract PROPERTIES
    LABELS "cogmaster-profile"
    TIMEOUT 30)
  add_test(NAME cogmaster_battery_source
    COMMAND "${CMAKE_COMMAND}"
      "-DEXECUTABLE=$<TARGET_FILE:cogmaster_battery_source_consumer>"
      "-DFIXTURE=${_cogmaster_battery_fixture}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectCogmasterBatteryRestart.cmake")
  file(APPEND "${_required_tests}" "cogmaster_battery_source\n")
  file(APPEND "${_required_targets}" "cogmaster_battery_source_consumer\n")
  set_tests_properties(cogmaster_battery_source PROPERTIES
    LABELS "cogmaster-profile"
    TIMEOUT 90
    RUN_SERIAL TRUE)

  add_executable(cogmaster_sms_source_consumer
    tests/installed-consumer/cogmaster_sms.c
    src/sha256.c)
  target_link_libraries(cogmaster_sms_source_consumer PRIVATE libfuturo)
  target_include_directories(cogmaster_sms_source_consumer PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
  target_compile_options(cogmaster_sms_source_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME cogmaster_sms_source COMMAND cogmaster_sms_source_consumer)
  file(APPEND "${_required_tests}" "cogmaster_sms_source\n")
  file(APPEND "${_required_targets}" "cogmaster_sms_source_consumer\n")
  set_tests_properties(cogmaster_sms_source PROPERTIES
    LABELS "cogmaster-profile"
    TIMEOUT 30)

  add_test(NAME cogmaster_sms_oracle_controls
    COMMAND cogmaster_sms_source_consumer --oracle-controls)
  file(APPEND "${_required_tests}" "cogmaster_sms_oracle_controls\n")
  file(APPEND "${_required_targets}" "cogmaster_sms_source_consumer\n")
  set_tests_properties(cogmaster_sms_oracle_controls PROPERTIES
    LABELS "cogmaster-profile"
    TIMEOUT 30)

  add_library(libfuturo_cogmaster_version_mismatch STATIC
    src/synthetic.c
    src/nesturbator_adapter.c
    src/cogmaster_adapter.c
    src/sha256.c)
  target_link_libraries(libfuturo_cogmaster_version_mismatch PRIVATE
    nesturbator::nesturbator
    "$<BUILD_INTERFACE:cogmaster::cogmaster>")
  target_include_directories(libfuturo_cogmaster_version_mismatch PUBLIC
    "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>")
  target_include_directories(libfuturo_cogmaster_version_mismatch PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src")
  target_compile_definitions(libfuturo_cogmaster_version_mismatch PRIVATE
    LF_HAS_COGMASTER=1
    LF_COGMASTER_TEST_RUNTIME_VERSION_MISMATCH=1
    "LF_COGMASTER_PIN_LIBRARY_MAJOR=${LF_COGMASTER_LIBRARY_MAJOR}"
    "LF_COGMASTER_PIN_LIBRARY_MINOR=${LF_COGMASTER_LIBRARY_MINOR}"
    "LF_COGMASTER_PIN_LIBRARY_PATCH=${LF_COGMASTER_LIBRARY_PATCH}"
    "LF_COGMASTER_PIN_API_VERSION=${LF_COGMASTER_API_VERSION}"
    "LF_COGMASTER_PIN_ABI_VERSION=${LF_COGMASTER_ABI_VERSION}"
    "LF_COGMASTER_PIN_BEHAVIOUR_REVISION=${LF_COGMASTER_BEHAVIOUR_REVISION}"
    "LF_COGMASTER_PIN_STATE_VERSION=${LF_COGMASTER_STATE_VERSION}")
  target_compile_options(libfuturo_cogmaster_version_mismatch PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_executable(cogmaster_version_mismatch
    tests/cogmaster_sms_reference.c)
  target_compile_definitions(cogmaster_version_mismatch PRIVATE
    LF_COGMASTER_TEST_VERSION_MISMATCH=1)
  target_link_libraries(cogmaster_version_mismatch PRIVATE
    libfuturo_cogmaster_version_mismatch)
  target_compile_options(cogmaster_version_mismatch PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_required_consumer_test(cogmaster_version_mismatch
    cogmaster_version_mismatch)
  set_tests_properties(cogmaster_version_mismatch PROPERTIES TIMEOUT 30)

  add_executable(cogmaster_sms_reference
    tests/cogmaster_sms_reference.c
    src/sha256.c)
  target_link_libraries(cogmaster_sms_reference PRIVATE cogmaster::cogmaster)
  target_include_directories(cogmaster_sms_reference PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests")
  target_compile_options(cogmaster_sms_reference PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME cogmaster_sms_reference COMMAND cogmaster_sms_reference)
  file(APPEND "${_required_tests}" "cogmaster_sms_reference\n")
  file(APPEND "${_required_targets}" "cogmaster_sms_reference\n")
  set_tests_properties(cogmaster_sms_reference PROPERTIES
    LABELS "cogmaster-profile"
    TIMEOUT 30)

  add_test(NAME cogmaster_battery_reference
    COMMAND cogmaster_sms_reference --battery "${_cogmaster_battery_fixture}")
  file(APPEND "${_required_tests}" "cogmaster_battery_reference\n")
  file(APPEND "${_required_targets}" "cogmaster_sms_reference\n")
  set_tests_properties(cogmaster_battery_reference PROPERTIES
    LABELS "cogmaster-profile"
    TIMEOUT 30)

  add_test(NAME cogmaster_gg_reference
    COMMAND cogmaster_sms_reference --gg)
  file(APPEND "${_required_tests}" "cogmaster_gg_reference\n")
  file(APPEND "${_required_targets}" "cogmaster_sms_reference\n")
  set_tests_properties(cogmaster_gg_reference PROPERTIES
    LABELS "cogmaster-profile"
    TIMEOUT 30)

  add_test(NAME cogmaster_sms_relocated
    COMMAND /bin/bash
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer/relocate-cogmaster.sh"
      "${CMAKE_BINARY_DIR}")
  file(APPEND "${_required_tests}" "cogmaster_sms_relocated\n")
  file(APPEND "${_required_targets}" "libfuturo\n")
  set_tests_properties(cogmaster_sms_relocated PROPERTIES
    LABELS "cogmaster-profile;cogmaster-installed"
    # The script's isolated-process supervisor stops at 480s, leaving 120s
    # for install, report writing, and its bounded process-group cleanup.
    TIMEOUT 600
    RUN_SERIAL TRUE)
endif()

if(BUILD_TESTING AND LIBFUTURO_ENABLE_GENEWHIP)
  add_executable(genewhip_source_consumer
    tests/installed-consumer/genewhip.c
    src/sha256.c)
  target_link_libraries(genewhip_source_consumer PRIVATE libfuturo)
  target_include_directories(genewhip_source_consumer PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
  target_compile_options(genewhip_source_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_required_consumer_test(genewhip_source genewhip_source_consumer)
  set_tests_properties(genewhip_source PROPERTIES
    LABELS "genewhip-profile")

  add_executable(genewhip_reference
    tests/genewhip_reference.c
    src/sha256.c)
  target_link_libraries(genewhip_reference PRIVATE Genewhip::core)
  target_include_directories(genewhip_reference PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
  target_compile_options(genewhip_reference PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_required_consumer_test(genewhip_reference genewhip_reference)
  set_tests_properties(genewhip_reference PROPERTIES
    LABELS "genewhip-profile")

  add_executable(genewhip_sram_consumer
    tests/installed-consumer/genewhip_sram.c
    src/sha256.c)
  target_link_libraries(genewhip_sram_consumer PRIVATE libfuturo)
  target_include_directories(genewhip_sram_consumer PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
  target_compile_options(genewhip_sram_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -Wno-unused-function
    -UNDEBUG)
  add_test(NAME genewhip_sram_contract
    COMMAND genewhip_sram_consumer --contract)
  file(APPEND "${_required_tests}" "genewhip_sram_contract\n")
  file(APPEND "${_required_targets}" "genewhip_sram_consumer\n")
  set_tests_properties(genewhip_sram_contract PROPERTIES
    LABELS "genewhip-profile"
    TIMEOUT 30)
  add_test(NAME genewhip_sram_source
    COMMAND "${CMAKE_COMMAND}"
      "-DEXECUTABLE=$<TARGET_FILE:genewhip_sram_consumer>"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGenewhipSramRestart.cmake")
  file(APPEND "${_required_tests}" "genewhip_sram_source\n")
  file(APPEND "${_required_targets}" "genewhip_sram_consumer\n")
  set_tests_properties(genewhip_sram_source PROPERTIES
    LABELS "genewhip-profile"
    TIMEOUT 90
    RUN_SERIAL TRUE)

  add_library(libfuturo_genewhip_output_faults STATIC
    src/synthetic.c
    src/nesturbator_adapter.c
    src/sha256.c
    src/genewhip_adapter.c)
  target_link_libraries(libfuturo_genewhip_output_faults PRIVATE
    nesturbator::nesturbator Genewhip::core)
  target_include_directories(libfuturo_genewhip_output_faults PUBLIC
    "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>")
  target_include_directories(libfuturo_genewhip_output_faults PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src")
  target_compile_definitions(libfuturo_genewhip_output_faults PRIVATE
    LF_HAS_GENEWHIP=1
    LF_GENEWHIP_TEST_OUTPUT_FAULTS=1
    "LF_GENEWHIP_PIN_API_VERSION=${LF_GENEWHIP_API_VERSION}"
    "LF_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")
  target_compile_options(libfuturo_genewhip_output_faults PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)

  add_executable(genewhip_output_faults
    tests/installed-consumer/genewhip.c
    src/sha256.c)
  target_link_libraries(genewhip_output_faults PRIVATE
    libfuturo_genewhip_output_faults)
  target_include_directories(genewhip_output_faults PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
  target_compile_definitions(genewhip_output_faults PRIVATE
    LF_HAS_GENEWHIP=1
    LF_GENEWHIP_OUTPUT_FAULT_TEST=1
    LF_GENEWHIP_TEST_OUTPUT_FAULTS=1)
  target_compile_options(genewhip_output_faults PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_required_consumer_test(genewhip_output_faults genewhip_output_faults)
  set_tests_properties(genewhip_output_faults PROPERTIES
    LABELS "genewhip-profile")

  add_test(
    NAME genewhip_relocated
    COMMAND /bin/bash
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer/relocate-genewhip.sh"
      "${CMAKE_BINARY_DIR}")
  file(APPEND "${_required_tests}" "genewhip_relocated\n")
  file(APPEND "${_required_targets}" "libfuturo\n")
  set_tests_properties(genewhip_relocated PROPERTIES
    LABELS "genewhip-profile;genewhip-installed"
    # The isolated stage shares the existing bounded 480s supervisor window,
    # leaving time for its process-tree cleanup and final report.
    TIMEOUT 600
    RUN_SERIAL TRUE)
endif()

if(BUILD_TESTING AND NOT LIBFUTURO_ENABLE_GENEWHIP)
  add_executable(genewhip_disabled tests/installed-consumer/genewhip.c)
  target_compile_definitions(genewhip_disabled PRIVATE
    LF_GENEWHIP_EXPECT_DISABLED=1)
  target_link_libraries(genewhip_disabled PRIVATE libfuturo)
  target_compile_options(genewhip_disabled PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_required_consumer_test(genewhip_disabled genewhip_disabled)
  set_tests_properties(genewhip_disabled PROPERTIES LABELS "genewhip-profile")
endif()

if(BUILD_TESTING AND NOT LIBFUTURO_ENABLE_COGMASTER)
  add_executable(cogmaster_disabled
    tests/installed-consumer/cogmaster_sms.c)
  target_compile_definitions(cogmaster_disabled PRIVATE
    LF_COGMASTER_EXPECT_DISABLED=1)
  target_link_libraries(cogmaster_disabled PRIVATE libfuturo)
  target_include_directories(cogmaster_disabled PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
  target_compile_options(cogmaster_disabled PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME cogmaster_disabled COMMAND cogmaster_disabled)
  set_tests_properties(cogmaster_disabled PROPERTIES TIMEOUT 30)
endif()

if(NOT LIBFUTURO_ENABLE_GABBABOY)
  add_executable(gabbaboy_disabled tests/gabbaboy_disabled.c)
  target_link_libraries(gabbaboy_disabled PRIVATE libfuturo)
  target_compile_options(gabbaboy_disabled PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_required_consumer_test(gabbaboy_disabled gabbaboy_disabled)
  set_tests_properties(gabbaboy_disabled PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_disabled: profile=unavailable result=pass")
endif()

if(LIBFUTURO_ENABLE_GABBABOY)
  add_executable(gabbaboy_probe
    tests/gabbaboy_probe.c
    tests/installed-consumer/gabbaboy_fixture.h
    tests/installed-consumer/gabbaboy_oracle.h)
  target_link_libraries(gabbaboy_probe PRIVATE GabbaBoy::core)
  target_include_directories(gabbaboy_probe PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer")
  target_compile_options(gabbaboy_probe PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_required_consumer_test(gabbaboy_feasibility gabbaboy_probe)
  set_tests_properties(gabbaboy_feasibility PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "public_av source=${_gabbaboy_verified_revision}"
    TIMEOUT 30)

  add_executable(gabbaboy_source_consumer
    tests/installed-consumer/gabbaboy_session.c
    tests/installed-consumer/gabbaboy_fixture.h
    tests/installed-consumer/gabbaboy_oracle.h
    tests/installed-consumer/gabbaboy_mbc5_fixture.h
    tests/installed-consumer/gabbaboy_mbc5_oracle.h
    tests/installed-consumer/gabbaboy_cgb_mbc5_fixture.h
    tests/installed-consumer/gabbaboy_cgb_mbc5_oracle.h
    tests/installed-consumer/gabbaboy_cgb_mbc1_fixture.h
    tests/installed-consumer/gabbaboy_cgb_mbc1_oracle.h)
  target_link_libraries(gabbaboy_source_consumer PRIVATE libfuturo)
  target_compile_options(gabbaboy_source_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  target_compile_definitions(gabbaboy_source_consumer PRIVATE
    "LIBFUTURO_GABBABOY_SOURCE_REVISION=\"${_gabbaboy_verified_revision}\"")
  add_required_consumer_test(gabbaboy_source_session gabbaboy_source_consumer)
  set_tests_properties(gabbaboy_source_session PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_session: source=${_gabbaboy_verified_revision} profile=gabbaboy-dmg-v1 configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_snapshot_replay
    gabbaboy_source_consumer --snapshot-replay)
  set_tests_properties(gabbaboy_source_snapshot_replay PROPERTIES
    LABELS "gabbaboy-snapshot"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_replay: capability=default,null unloaded=invalid frame=2,3 restore=continuation stop-ceiling=restorable media-generation=changed-once,identical-stable result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_snapshot_capture
    gabbaboy_source_consumer --snapshot-capture)
  set_tests_properties(gabbaboy_source_snapshot_capture PROPERTIES
    LABELS "gabbaboy-snapshot"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_capture: size=198386 native=197874 preadvance=empty-and-imported-media-self-restore bounds=0,minus1,exact,plus1 zero-work=control-media-preserved caller-storage=overwritten result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_snapshot_refusals
    gabbaboy_source_consumer --snapshot-refusals)
  set_tests_properties(gabbaboy_source_snapshot_refusals PROPERTIES
    LABELS "gabbaboy-snapshot"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_refusals: vectors=46 status=exact checksum-repair=independent native-domain=GBBS-ram-enabled continuation=pre-frame,running,stopped media=full-span generation=receiver-local result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_source_snapshot_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySnapshotFailure.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_snapshot_oracle_controls\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_snapshot_oracle_controls PROPERTIES
    LABELS "gabbaboy-snapshot"
    TIMEOUT 45)
  add_required_consumer_test(gabbaboy_source_battery_media
    gabbaboy_source_consumer --battery-media)
  set_tests_properties(gabbaboy_source_battery_media PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_battery_refusals
    gabbaboy_source_consumer --battery-media-refusals)
  set_tests_properties(gabbaboy_source_battery_refusals PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_battery_refusals: copy=0,8191,8192,8193 import=identity,extent,generation,advance replacement=loaded,unloaded,topology,content result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_mbc5_profile
    gabbaboy_source_consumer --mbc5-profile)
  set_tests_properties(gabbaboy_source_mbc5_profile PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_profile: api=1 behavior=3 capability=caller-media-copy extent=content-selected result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_mbc5_admission
    gabbaboy_source_consumer --mbc5-admission)
  set_tests_properties(gabbaboy_source_mbc5_admission PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_admission: accepted=\\$1B/00/02 rejected=other-topology active=preserved result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_mbc5_media
    gabbaboy_source_consumer --mbc5-media)
  set_tests_properties(gabbaboy_source_mbc5_media PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed\\+1 result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_mbc5_refusals
    gabbaboy_source_consumer --mbc5-refusals)
  set_tests_properties(gabbaboy_source_mbc5_refusals PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,advance preservation=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_source_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}" "gabbaboy_source_save_restart\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_save_restart PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_source_snapshot_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySnapshotSaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_snapshot_save_restart\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_snapshot_save_restart PROPERTIES
    LABELS "gabbaboy-snapshot;gabbaboy-snapshot-save"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_save_restart: producer-pid=[0-9]+ restorer-pid=[0-9]+ fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a import-before-advance=pass restore-before-advance=pass selected-r3=exact pre-rename=failed r3-envelope=exact r3-ack=exact live-r2=exact stage-cleanup=pass r2-restaged=pass r2-reopen-before-ack=pass continuation=literal result=pass"
    TIMEOUT 60)
  add_test(NAME gabbaboy_source_snapshot_save_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SNAPSHOT_SAVE_MODE=oracle-controls
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySnapshotSaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_snapshot_save_oracle_controls\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_snapshot_save_oracle_controls PROPERTIES
    LABELS "gabbaboy-snapshot;gabbaboy-snapshot-save"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_save_oracle_controls: positive=writer,restorer wrong=restored-media,selected-envelope,acknowledgment,continuation ordinary-mismatch=1 positive-markers=absent result=pass"
    TIMEOUT 240)
  add_test(NAME gabbaboy_source_save_envelope_refusals
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_MODE=refusals
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_save_envelope_refusals\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_save_envelope_refusals PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_source_mbc5_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=mbc5
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}" "gabbaboy_source_mbc5_save_restart\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_mbc5_save_restart PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_save_restart: fixture-digest=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_source_mbc5_save_envelope_refusals
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=mbc5
      -DGABBABOY_SAVE_TEST_MODE=refusals
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_mbc5_save_envelope_refusals\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_mbc5_save_envelope_refusals PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_source_mbc5_save_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=mbc5
      -DGABBABOY_SAVE_TEST_MODE=oracle-controls
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_mbc5_save_oracle_controls\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_mbc5_save_oracle_controls PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_cgb_mbc5_preflight
    gabbaboy_source_consumer --cgb-mbc5-preflight)
  set_tests_properties(gabbaboy_source_cgb_mbc5_preflight PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_cgb_mbc5_media
    gabbaboy_source_consumer --cgb-mbc5-media)
  set_tests_properties(gabbaboy_source_cgb_mbc5_media PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed\\+1 result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_cgb_mbc5_admission
    gabbaboy_source_consumer --cgb-mbc5-admission)
  set_tests_properties(gabbaboy_source_cgb_mbc5_admission PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass"
    TIMEOUT 45)
  add_required_consumer_test(gabbaboy_source_cgb_mbc5_refusals
    gabbaboy_source_consumer --cgb-mbc5-refusals)
  set_tests_properties(gabbaboy_source_cgb_mbc5_refusals PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass"
    TIMEOUT 45)
  add_required_consumer_test(gabbaboy_source_cgb_mbc1_preflight
    gabbaboy_source_consumer --cgb-mbc1-preflight)
  set_tests_properties(gabbaboy_source_cgb_mbc1_preflight PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_cgb_mbc1_media
    gabbaboy_source_consumer --cgb-mbc1-media)
  set_tests_properties(gabbaboy_source_cgb_mbc1_media PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed\\+1 identical=stable ownership=isolated result=pass"
    TIMEOUT 45)
  add_required_consumer_test(gabbaboy_source_cgb_mbc1_admission
    gabbaboy_source_consumer --cgb-mbc1-admission)
  set_tests_properties(gabbaboy_source_cgb_mbc1_admission PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass"
    TIMEOUT 45)
  add_required_consumer_test(gabbaboy_source_cgb_mbc1_refusals
    gabbaboy_source_consumer --cgb-mbc1-refusals)
  set_tests_properties(gabbaboy_source_cgb_mbc1_refusals PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass"
    TIMEOUT 45)
  add_test(NAME gabbaboy_source_cgb_mbc1_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc1
      -DGABBABOY_SAVE_TEST_MODE=restart
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_cgb_mbc1_save_restart\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_cgb_mbc1_save_restart PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_source_cgb_mbc1_save_envelope_refusals
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc1
      -DGABBABOY_SAVE_TEST_MODE=refusals
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_cgb_mbc1_save_envelope_refusals\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_cgb_mbc1_save_envelope_refusals PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_source_cgb_mbc1_save_recovery
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc1
      -DGABBABOY_SAVE_TEST_MODE=recovery
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_cgb_mbc1_save_recovery\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_cgb_mbc1_save_recovery PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_save_recovery: writer-pid=[0-9]+ first-restorer-pid=[0-9]+ failed-writer-pid=[0-9]+ recovery-pid=[0-9]+ processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass"
    TIMEOUT 120)
  add_test(NAME gabbaboy_source_cgb_mbc1_save_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc1
      -DGABBABOY_SAVE_TEST_MODE=oracle-controls
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_cgb_mbc1_save_oracle_controls\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_cgb_mbc1_save_oracle_controls PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_source_cgb_mbc5_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc5
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}" "gabbaboy_source_cgb_mbc5_save_restart\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_cgb_mbc5_save_restart PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_source_cgb_mbc5_save_envelope_refusals
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc5
      -DGABBABOY_SAVE_TEST_MODE=refusals
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_cgb_mbc5_save_envelope_refusals\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_cgb_mbc5_save_envelope_refusals PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_source_cgb_mbc5_save_recovery
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc5
      -DGABBABOY_SAVE_TEST_MODE=recovery
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_cgb_mbc5_save_recovery\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_cgb_mbc5_save_recovery PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_save_recovery: writer-pid=[0-9]+ first-restorer-pid=[0-9]+ failed-writer-pid=[0-9]+ recovery-pid=[0-9]+ processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_source_cgb_mbc5_save_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc5
      -DGABBABOY_SAVE_TEST_MODE=oracle-controls
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoySaveRestart.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_cgb_mbc5_save_oracle_controls\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_cgb_mbc5_save_oracle_controls PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass"
    TIMEOUT 90)
  add_required_consumer_test(gabbaboy_cgb_source_session
    gabbaboy_source_consumer --cgb-session)
  set_tests_properties(gabbaboy_cgb_source_session PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_cgb_source_session: source=${_gabbaboy_verified_revision} profile=gabbaboy-cgb-v1 configuration=gabbaboy-cgb-default interval=140448 fixture=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac video=rgb24 input=A audio=stereo-s16 result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_cgb_source_stop_compat
    gabbaboy_source_consumer --cgb-stop-compat)
  set_tests_properties(gabbaboy_cgb_source_stop_compat PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_cgb_source_stop_compat: behavior=3 vblank-before-stop=zero-work buffers=unchanged result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_cgb_source_refusals
    gabbaboy_source_consumer --cgb-refusals)
  set_tests_properties(gabbaboy_cgb_source_refusals PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_cgb_source_refusals: modes=native,compat pgb,content,replacement,media,snapshot=pass result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_cgb_source_boundaries
    gabbaboy_source_consumer --cgb-boundaries)
  set_tests_properties(gabbaboy_cgb_source_boundaries PROPERTIES
    LABELS "gabbaboy-profile"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_cgb_source_boundaries: video-stride=479,480 audio=1607,1608 extent=minus-one,exact overflow=multiply,add speed-switch=pass result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_input_stop
    gabbaboy_source_consumer --input-stop)
  set_tests_properties(gabbaboy_source_input_stop PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_input_stop: buttons=8 held=release=resume=stop,lockup=pass result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_refusals
    gabbaboy_source_consumer --refusals)
  set_tests_properties(gabbaboy_source_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_refusals: loaded,unloaded,content,media,snapshot=pass result=pass"
    TIMEOUT 30)
  add_required_consumer_test(gabbaboy_source_boundaries
    gabbaboy_source_consumer --boundaries)
  set_tests_properties(gabbaboy_source_boundaries PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_boundaries: work=0,1,2 audio=0,1606..1610 video=159,160,161 overflow=multiply,add result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_source_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      "-DGABBABOY_EXPECTED_SOURCE=${_gabbaboy_verified_revision}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoyOracleFailure.cmake")
  file(APPEND "${_required_tests}" "gabbaboy_source_oracle_controls\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_oracle_controls PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_oracle_controls: detected dmg=shade,channel,count,progress cgb=channel,mode,count,progress mismatches normal-exit=0 wrong-exit=1"
    TIMEOUT 50)
  add_test(NAME gabbaboy_source_battery_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_source_consumer>"
      "-DGABBABOY_EXPECTED_SOURCE=${_gabbaboy_verified_revision}"
      "-DGABBABOY_ORACLE_ROUTE=source"
      -DGABBABOY_BATTERY_ONLY=ON
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoyOracleFailure.cmake")
  file(APPEND "${_required_tests}"
    "gabbaboy_source_battery_oracle_controls\n")
  file(APPEND "${_required_targets}" "gabbaboy_source_consumer\n")
  set_tests_properties(gabbaboy_source_battery_oracle_controls PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_battery_oracle_controls: route=source wrong=progress,tail,identity ordinary-mismatch=1"
    TIMEOUT 50)

  add_executable(gabbaboy_cumulative_overflow
    tests/gabbaboy_cumulative_overflow.c)
  target_link_libraries(gabbaboy_cumulative_overflow PRIVATE libfuturo_test)
  target_include_directories(gabbaboy_cumulative_overflow PRIVATE src)
  target_compile_definitions(gabbaboy_cumulative_overflow PRIVATE
    LF_GABBABOY_TESTING=1
    LF_HAS_GABBABOY=1)
  target_compile_options(gabbaboy_cumulative_overflow PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    -fsanitize=address,undefined -fno-omit-frame-pointer)
  target_link_options(gabbaboy_cumulative_overflow PRIVATE
    -fsanitize=address,undefined)
  add_required_consumer_test(gabbaboy_cumulative_overflow
    gabbaboy_cumulative_overflow)
  set_tests_properties(gabbaboy_cumulative_overflow PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_cumulative_overflow: rejected-before-core result=pass")

  add_test(NAME gabbaboy_installed_consumer
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer/relocate-gabbaboy.sh"
      "${CMAKE_BINARY_DIR}")
  file(APPEND "${_required_tests}" "gabbaboy_installed_consumer\n")
  set_tests_properties(gabbaboy_installed_consumer PROPERTIES
    LABELS "gabbaboy-installed"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_installed_consumer: route=installed tests=41 result=pass"
    TIMEOUT 1200
    RUN_SERIAL TRUE)

  foreach(_package_mode IN ITEMS modes controls)
    add_test(NAME "gabbaboy_package_${_package_mode}"
      COMMAND "${CMAKE_COMMAND}"
        "-DMODE=${_package_mode}"
        "-DPROJECT_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
        "-DPACKAGE_TEST_ROOT=${CMAKE_BINARY_DIR}"
        "-DPACKAGE_C_COMPILER=${CMAKE_C_COMPILER}"
        "-DPACKAGE_OSX_ARCHITECTURES=${CMAKE_OSX_ARCHITECTURES}"
        "-DPACKAGE_OSX_SYSROOT=${CMAKE_OSX_SYSROOT}"
        "-DPACKAGE_SOURCE_BUILD=${CMAKE_BINARY_DIR}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectGabbaBoyPackage.cmake")
    file(APPEND "${_required_tests}"
      "gabbaboy_package_${_package_mode}\n")
    if(_package_mode STREQUAL "modes")
      set(_package_marker
        "gabbaboy_package_modes: fresh-default=off,unacquired,unlinked enabled=pipe,space redirect,foreign-dir=ignored result=pass")
      set(_package_timeout 900)
    else()
      set(_package_marker
        "gabbaboy_package_controls: missing-archive,missing-config,source-override,tampered-origin,revision,worktree rejected result=pass")
      set(_package_timeout 300)
    endif()
    set_tests_properties("gabbaboy_package_${_package_mode}" PROPERTIES
      LABELS "gabbaboy-package"
      PASS_REGULAR_EXPRESSION "${_package_marker}"
      TIMEOUT "${_package_timeout}"
      RUN_SERIAL TRUE)
  endforeach()

  add_test(NAME gabbaboy_result_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DPROJECT_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/tests/gabbaboy_result_controls.cmake")
  file(APPEND "${_required_tests}" "gabbaboy_result_controls\n")
  set_tests_properties(gabbaboy_result_controls PROPERTIES
    LABELS "gabbaboy-evidence"
    PASS_REGULAR_EXPRESSION
      "gabbaboy_result_controls: valid and reindexed pairs accepted; unrelated full-suite test failure isolated; inconsistent, malformed, missing, failed and substituted evidence rejected result=pass"
    # The full control matrix fits 90 seconds locally but exceeded it on a
    # loaded CI runner while still making progress.
    TIMEOUT 180)

  add_test(NAME verification_identity_fields
    COMMAND /bin/bash
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/verification_identity_fields.sh")
  file(APPEND "${_required_tests}" "verification_identity_fields\n")
  set_tests_properties(verification_identity_fields PROPERTIES
    LABELS "gabbaboy-evidence"
    PASS_REGULAR_EXPRESSION
      "verification_identity_fields_controls: missing,duplicate,malformed-battery,malformed-gabbaboy=rejected result=pass"
    TIMEOUT 30)
endif()

if(LIBFUTURO_ENABLE_MUHTARI AND
   LIBFUTURO_MUHTARI_API_REVISION STREQUAL "8")
  add_executable(muhtari_api8_consumer
    tests/installed-consumer/muhtari_snapshot.c
    tests/installed-consumer/muhtari_fixture.h
    tests/installed-consumer/muhtari_snapshot_fixture.h
    tests/installed-consumer/muhtari_snapshot_oracle.h
    tests/installed-consumer/muhtari_snapshot_host.h
    tests/installed-consumer/muhtari_snapshot_faults.h)
  target_link_libraries(muhtari_api8_consumer PRIVATE libfuturo)
  target_compile_options(muhtari_api8_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_muhtari_api8_consumer_test(muhtari_api8_profile
    muhtari_api8_consumer)
  set_tests_properties(muhtari_api8_profile PROPERTIES
    LABELS "muhtari-api8-profile"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_profile: source=a051a3b3e3da1464c92d1e8084465411cb1f228d version=0.18.1 api=8 abi=1 behavior=8 state-format=1 profile=muhtari-ntsc-v2 fixture=owned-a78-linear-16k input=1 frame=1 video=INDEX8 audio=S16_NATIVE result=pass"
    TIMEOUT 30)
  add_executable(muhtari_api8_pal_consumer
    tests/installed-consumer/muhtari_pal.c
    tests/installed-consumer/muhtari_fixture.h
    tests/installed-consumer/muhtari_pal_oracle.h)
  target_link_libraries(muhtari_api8_pal_consumer PRIVATE libfuturo)
  target_compile_options(muhtari_api8_pal_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_muhtari_api8_consumer_test(muhtari_api8_pal_profile
    muhtari_api8_pal_consumer)
  set_tests_properties(muhtari_api8_pal_profile PROPERTIES
    LABELS "muhtari-api8-profile;muhtari-api8-fixture"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_pal_profile: profile=muhtari-pal-v1 configuration=muhtari-pal-joystick-default geometry=320x292 fps=3546894/71051 audio=48000/1x1 capacity=962 first=960 steady=961/962 input=0x10 fresh_sessions=2 refusals=config,video,audio,snapshot,media failed_load=PAL-config ntsc_control_frames=4 ntsc=muhtari-ntsc-v2 result=pass"
    TIMEOUT 30)
  add_muhtari_api8_consumer_test(muhtari_api8_fixture_boundary
    muhtari_api8_consumer --fixture-boundary)
  set_tests_properties(muhtari_api8_fixture_boundary PROPERTIES
    LABELS "muhtari-api8-fixture"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_fixture_boundary: R2 frame 2 pending page and R3 frame 3 published; full-span literals verified"
    TIMEOUT 30)
  add_muhtari_api8_consumer_test(muhtari_api8_fixture_oracle_controls
    muhtari_api8_consumer --fixture-oracle-controls)
  set_tests_properties(muhtari_api8_fixture_oracle_controls PROPERTIES
    LABELS "muhtari-api8-fixture"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_fixture_oracle_controls: frame,video,audio,battery literals rejected"
    TIMEOUT 30)
  add_muhtari_api8_consumer_test(muhtari_api8_snapshot_contract
    muhtari_api8_consumer --snapshot-contract)
  set_tests_properties(muhtari_api8_snapshot_contract PROPERTIES
    LABELS "muhtari-api8-snapshot"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_snapshot_contract: capability, bounded capture, identity preflight, cross-instance replay, stale-load rejection, and receiver-local battery generation verified"
    TIMEOUT 30)
  add_test(
    NAME muhtari_api8_source_fresh_process
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari_fresh_process_supervisor.sh"
      "$<TARGET_FILE:muhtari_api8_consumer>")
  file(APPEND "${_required_tests}" "muhtari_api8_source_fresh_process\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_source_fresh_process\n")
  file(APPEND "${_muhtari_api8_required_targets}"
    "muhtari_api8_consumer\n")
  set_tests_properties(muhtari_api8_source_fresh_process PROPERTIES
    LABELS "muhtari-api8-fresh-process"
    PASS_REGULAR_EXPRESSION
      "event=supervisor-success route=source result=pass"
    TIMEOUT 60)
  add_test(
    NAME muhtari_api8_source_oracle_controls
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari_fresh_process_oracle_controls.sh"
      "$<TARGET_FILE:muhtari_api8_consumer>"
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari_fresh_process_supervisor.sh")
  file(APPEND "${_required_tests}" "muhtari_api8_source_oracle_controls\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_source_oracle_controls\n")
  set_tests_properties(muhtari_api8_source_oracle_controls PROPERTIES
    LABELS "muhtari-api8-fresh-process"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_source_oracle_controls: frame,video,audio,media,capability denied result=pass"
    TIMEOUT 60)
  add_test(
    NAME muhtari_api8_supervisor_controls
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari_supervisor_controls.sh"
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari_fresh_process_supervisor.sh"
      "$<TARGET_FILE:muhtari_api8_consumer>")
  file(APPEND "${_required_tests}" "muhtari_api8_supervisor_controls\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_supervisor_controls\n")
  set_tests_properties(muhtari_api8_supervisor_controls PROPERTIES
    LABELS "muhtari-api8-evidence"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_supervisor_controls: lifecycle,ordering,custody,cleanup faults rejected result=pass"
    TIMEOUT 60)

  add_test(
    NAME muhtari_api8_validator_smoke
    COMMAND "${CMAKE_COMMAND}"
      -DRESULT_CASES=muhtari-api8-validator-smoke
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ValidateRequiredResults.cmake")
  file(APPEND "${_required_tests}" "muhtari_api8_validator_smoke\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_validator_smoke\n")
  set_tests_properties(muhtari_api8_validator_smoke PROPERTIES
    LABELS "muhtari-api8-evidence"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_validator_smoke: positive source-and-installed pair accepted; smoke does not qualify"
    TIMEOUT 30)

  add_test(
    NAME muhtari_api8_result_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DPROJECT_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari_api8_result_controls.cmake")
  file(APPEND "${_required_tests}" "muhtari_api8_result_controls\n")
  file(APPEND "${_muhtari_api8_required_tests}" "muhtari_api8_result_controls\n")
  set_tests_properties(muhtari_api8_result_controls PROPERTIES
    LABELS "muhtari-api8-evidence"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_result_controls: positive pair accepted; evidence mutations rejected result=pass"
    TIMEOUT 60)

  add_test(
    NAME muhtari_api8_source_fingerprint_controls
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari_api8_source_fingerprint_controls.sh")
  file(APPEND "${_required_tests}"
    "muhtari_api8_source_fingerprint_controls\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_source_fingerprint_controls\n")
  set_tests_properties(muhtari_api8_source_fingerprint_controls PROPERTIES
    LABELS "muhtari-api8-contract"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_source_fingerprint_controls: tracked=6 staged=covered untracked=6 ignored=covered stable=true outside=excluded fail-closed=true sentinel=hidden result=pass"
    TIMEOUT 120)

  add_test(
    NAME muhtari_api8_relocated_consumer
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer/relocate-muhtari-api8.sh"
      "${CMAKE_BINARY_DIR}")
  file(APPEND "${_required_tests}" "muhtari_api8_relocated_consumer\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_relocated_consumer\n")
  set_tests_properties(muhtari_api8_relocated_consumer PROPERTIES
    LABELS "muhtari-api8-installed"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_relocated_consumer: route=installed tests=7 result=pass"
    TIMEOUT 1200
    RUN_SERIAL TRUE)
endif()

if(LIBFUTURO_ENABLE_MUHTARI AND
   LIBFUTURO_MUHTARI_API_REVISION STREQUAL "8")
  add_test(
    NAME muhtari_api8_package_modes
    COMMAND "${CMAKE_COMMAND}"
      "-DPROJECT_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
      "-DPACKAGE_TEST_ROOT=${CMAKE_BINARY_DIR}"
      "-DPACKAGE_C_COMPILER=${CMAKE_C_COMPILER}"
      "-DPACKAGE_OSX_ARCHITECTURES=${CMAKE_OSX_ARCHITECTURES}"
      "-DPACKAGE_OSX_SYSROOT=${CMAKE_OSX_SYSROOT}"
      "-DPACKAGE_API8_BUILD=${CMAKE_BINARY_DIR}"
      "-DPACKAGE_API8_PREFIX=${CMAKE_INSTALL_PREFIX}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectMuhtariApi8Package.cmake")
  file(APPEND "${_required_tests}" "muhtari_api8_package_modes\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_package_modes\n")
  set_tests_properties(muhtari_api8_package_modes PROPERTIES
    LABELS "muhtari-api8-profile"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_package_modes: default-off=api8-selector,invalid=reject api7=exact-metadata api8=exact-metadata foreign-archive=config-rejected foreign-config=redirect-rejected result=pass"
    TIMEOUT 900)

  add_test(
    NAME muhtari_api8_contract
    COMMAND "${CMAKE_COMMAND}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CheckContract.cmake")
  file(APPEND "${_required_tests}" "muhtari_api8_contract\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_contract\n")
  set_tests_properties(muhtari_api8_contract PROPERTIES
    LABELS "muhtari-api8-contract"
    PASS_REGULAR_EXPRESSION
      "muhtari_documentation_contract: selectors, topology, media ownership, fixture provenance, pre-rename boundary, and recovery limits verified"
    TIMEOUT 30)

  add_test(
    NAME muhtari_api8_docs_contract
    COMMAND "${CMAKE_COMMAND}"
      "-DPROJECT_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari-api8-docs-contract.cmake")
  file(APPEND "${_required_tests}" "muhtari_api8_docs_contract\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_docs_contract\n")
  set_tests_properties(muhtari_api8_docs_contract PROPERTIES
    LABELS "muhtari-api8-contract"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_docs_contract: valid baseline accepted; duplicate and hidden headings/claims rejected"
    TIMEOUT 60)

  add_test(
    NAME muhtari_api8_native_route_contract
    COMMAND "${CMAKE_COMMAND}"
      "-DPROJECT_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
      "-DBUILD_DIR=${CMAKE_BINARY_DIR}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari_native_route_contract.cmake")
  file(APPEND "${_required_tests}"
    "muhtari_api8_native_route_contract\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_native_route_contract\n")
  set_tests_properties(muhtari_api8_native_route_contract PROPERTIES
    LABELS "muhtari-api8-contract"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_native_route_contract: selectors, private Linux POSIX declarations, and mutation controls verified"
    TIMEOUT 60)

  add_test(
    NAME muhtari_api8_workflow_contract
    COMMAND "${CMAKE_COMMAND}"
      "-DPROJECT_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/tests/muhtari-api8-workflow-contract.cmake")
  file(APPEND "${_required_tests}"
    "muhtari_api8_workflow_contract\n")
  file(APPEND "${_muhtari_api8_required_tests}"
    "muhtari_api8_workflow_contract\n")
  set_tests_properties(muhtari_api8_workflow_contract PROPERTIES
    LABELS "muhtari-api8-contract"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_workflow_contract: positive baseline and 27 structural mutations rejected"
    TIMEOUT 60)
endif()

if(LIBFUTURO_ENABLE_MUHTARI AND
   LIBFUTURO_MUHTARI_API_REVISION STREQUAL "7")
  set(_muhtari_a78_fixture_args)
  set(_muhtari_oracle_fixture_args)
  if(DEFINED LIBFUTURO_MUHTARI_A78_FIXTURE_FILE AND
     NOT "${LIBFUTURO_MUHTARI_A78_FIXTURE_FILE}" STREQUAL "")
    list(APPEND _muhtari_a78_fixture_args
      --fixture "${LIBFUTURO_MUHTARI_A78_FIXTURE_FILE}")
    list(APPEND _muhtari_oracle_fixture_args
      "-DMUHTARI_FIXTURE_FILE=${LIBFUTURO_MUHTARI_A78_FIXTURE_FILE}")
  endif()
  add_executable(muhtari_session
    tests/installed-consumer/muhtari_session.c
    tests/installed-consumer/muhtari_two_button_fixture.h)
  target_link_libraries(muhtari_session PRIVATE libfuturo)
  target_compile_definitions(muhtari_session PRIVATE
    "LIBFUTURO_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\"")
  target_compile_options(muhtari_session PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    -fsanitize=address,undefined -fno-omit-frame-pointer)
  target_link_options(muhtari_session PRIVATE -fsanitize=address,undefined)
  add_required_consumer_test(muhtari_session muhtari_session
    ${_muhtari_a78_fixture_args})
  set_tests_properties(muhtari_session PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_session: source=${_muhtari_verified_revision} profile=muhtari-ntsc-v1 fixture=owned-a78-linear-16k ports=two first_samples=54 steady_samples=801 raw_video=INDEX8 non_silent_audio=pass two-button-pins=16 result=pass"
    TIMEOUT 30)
  add_required_consumer_test(muhtari_load_refusals muhtari_session
    ${_muhtari_a78_fixture_args} --load-refusals)
  set_tests_properties(muhtari_load_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_load_refusals: cases=8 histories=loaded,unloaded continuation=3 allocation-ordinals=measured default-reset=pass result=pass"
    TIMEOUT 60)
  add_required_consumer_test(muhtari_frame_boundaries muhtari_session
    ${_muhtari_a78_fixture_args} --frame-boundaries)
  set_tests_properties(muhtari_frame_boundaries PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_frame_boundaries: rejected=14 unsupported-input-bits=4 stride=319,320,321 video-extent=minus-one,exact,plus-one stride-overflow=multiply,add audio-capacity=800,801,802 zero-work=noop result=pass"
    TIMEOUT 90)
  add_test(
    NAME muhtari_oracle_negative_control
    COMMAND "${CMAKE_COMMAND}"
      "-DMUHTARI_SESSION_EXE=$<TARGET_FILE:muhtari_session>"
      ${_muhtari_oracle_fixture_args}
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectMuhtariOracleFailure.cmake"
  )
  file(APPEND "${_required_tests}" "muhtari_oracle_negative_control\n")
  file(APPEND "${_required_targets}" "muhtari_session\n")
  set_tests_properties(muhtari_oracle_negative_control PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_oracle_negative_control: detected expected indexed mismatch normal-exit=0 wrong-exit=1"
    TIMEOUT 50)

  add_executable(muhtari_save_oracle_probe
    tests/installed-consumer/muhtari_save.c
    tests/installed-consumer/muhtari_oracle.h
    tests/installed-consumer/muhtari_save_oracle.h
  )
  target_link_libraries(muhtari_save_oracle_probe PRIVATE libfuturo)
  target_compile_definitions(muhtari_save_oracle_probe PRIVATE
    "LIBFUTURO_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\"")
  target_compile_options(muhtari_save_oracle_probe PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    -fsanitize=address,undefined -fno-omit-frame-pointer
  )
  target_link_options(muhtari_save_oracle_probe PRIVATE
    -fsanitize=address,undefined
  )
  add_test(
    NAME muhtari_save_oracle_negative_control
    COMMAND "${CMAKE_COMMAND}"
      "-DMUHTARI_SAVE_EXE=$<TARGET_FILE:muhtari_save_oracle_probe>"
      "-DMUHTARI_SAVE_FIXTURE=${muhtari_SOURCE_DIR}/tests/diag/battery.a78"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectMuhtariOracleFailure.cmake"
  )
  file(APPEND "${_required_tests}" "muhtari_save_oracle_negative_control\n")
  file(APPEND "${_required_targets}" "muhtari_save_oracle_probe\n")
  set_tests_properties(muhtari_save_oracle_negative_control PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_save_oracle_negative_control: detected expected full-span mismatch normal-exit=0 wrong-exit=1"
    TIMEOUT 70
  )
  add_custom_target(muhtari_save_oracle_negative_control
    DEPENDS muhtari_save_oracle_probe
  )

  add_executable(muhtari_host examples/muhtari/main.c)
  target_link_libraries(muhtari_host PRIVATE libfuturo)
  target_compile_options(muhtari_host PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(
    NAME muhtari_example
    COMMAND "${CMAKE_COMMAND}"
      "-DMUHTARI_SESSION_EXE=$<TARGET_FILE:muhtari_session>"
      "-DMUHTARI_HOST_EXE=$<TARGET_FILE:muhtari_host>"
      "-DMUHTARI_TEST_ROOT=${CMAKE_BINARY_DIR}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectMuhtariExample.cmake"
  )
  file(APPEND "${_required_tests}" "muhtari_example\n")
  file(APPEND "${_required_targets}" "muhtari_host\n")
  set_tests_properties(muhtari_example PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_example: fixture=owned-a78-linear-16k bytes=16512 sha256=783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256 source=project-authored-C-generator license=Apache-2.0 example=partial-and-steady-public-session result=pass"
    TIMEOUT 60)

  add_test(
    NAME installed_macos_host
    COMMAND sh
      "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer/relocate-consumer.sh"
      --macos-host
  )
  file(APPEND "${_required_tests}" "installed_macos_host\n")
  if(LIBFUTURO_ENABLE_COGMASTER AND LIBFUTURO_ENABLE_GENEWHIP)
    # Keep the original 300-second baseline for provider-off builds. The
    # combined provider route adds a 90-second native journey after a baseline
    # that has taken 250 seconds in the hosted gate, plus cold configure/build
    # work. Leave 480 seconds so the outer CTest watchdog does not preempt the
    # route's more specific inner bounds.
    set(_installed_macos_host_timeout 480)
  else()
    set(_installed_macos_host_timeout 300)
  endif()
  set_tests_properties(installed_macos_host PROPERTIES
    RUN_SERIAL TRUE
    TIMEOUT "${_installed_macos_host_timeout}")

  # The cumulative guest-limit seam is compiled into this private adapter
  # archive only; neither it nor its test symbol is installed or exported.
  add_library(muhtari_test_adapter STATIC src/muhtari_adapter.c)
  target_include_directories(muhtari_test_adapter PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/include"
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
  )
  target_link_libraries(muhtari_test_adapter PRIVATE muhtari::muhtari)
  target_compile_definitions(muhtari_test_adapter PRIVATE
    LF_MUHTARI_TESTING=1
    "LF_MUHTARI_API_REVISION=${_muhtari_verified_api_revision}"
    "LF_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\"")
  target_compile_options(muhtari_test_adapter PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    -fsanitize=address,undefined -fno-omit-frame-pointer)

  add_executable(muhtari_boundaries tests/muhtari_boundaries.c)
  target_include_directories(muhtari_boundaries PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/include"
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests")
  target_link_libraries(muhtari_boundaries PRIVATE muhtari_test_adapter)
  target_compile_options(muhtari_boundaries PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    -fsanitize=address,undefined -fno-omit-frame-pointer)
  target_link_options(muhtari_boundaries PRIVATE -fsanitize=address,undefined)
  add_required_consumer_test(muhtari_guest_limit muhtari_boundaries)
  set_tests_properties(muhtari_guest_limit PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_guest_limit: cumulative=UINT32_MAX exact one-over=rejected zero-work=noop next-native-interval=oracle-match allocation-free-advances=4 create-failure-ordinals=complete setup-allocations=measured result=pass"
    TIMEOUT 45)

  add_test(
    NAME muhtari_test_seam_scope
    COMMAND "${CMAKE_COMMAND}"
      "-DNM_TOOL=${CMAKE_NM}"
      "-DPRODUCTION_ARCHIVE=$<TARGET_FILE:libfuturo>"
      "-DTEST_ADAPTER_ARCHIVE=$<TARGET_FILE:muhtari_test_adapter>"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CheckMuhtariTestSeam.cmake"
  )
  file(APPEND "${_required_tests}" "muhtari_test_seam_scope\n")
  file(APPEND "${_required_targets}" "muhtari_test_adapter\n")
  set_tests_properties(muhtari_test_seam_scope PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_test_seam_scope: production=absent test=private result=pass"
    TIMEOUT 15)

  add_test(
    NAME muhtari_package_modes
    COMMAND "${CMAKE_COMMAND}"
      "-DPROJECT_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
      "-DPACKAGE_TEST_ROOT=${CMAKE_BINARY_DIR}"
      "-DPACKAGE_C_COMPILER=${CMAKE_C_COMPILER}"
      "-DPACKAGE_OSX_ARCHITECTURES=${CMAKE_OSX_ARCHITECTURES}"
      "-DPACKAGE_OSX_SYSROOT=${CMAKE_OSX_SYSROOT}"
      "-DPACKAGE_SOURCE_BUILD=${CMAKE_BINARY_DIR}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectMuhtariPackage.cmake"
  )
  file(APPEND "${_required_tests}" "muhtari_package_modes\n")
  set_tests_properties(muhtari_package_modes PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_package_modes: default-off=consumer,artifacts,profile-unavailable core-target-conflicts=nesturbator,muhtari pipe-prefix=accepted override=exact-source-gate result=pass"
    TIMEOUT 600)
endif()
set(_muhtari_archive_argument "")
if(LIBFUTURO_ENABLE_MUHTARI)
  set(_muhtari_archive_argument "$<TARGET_FILE:muhtari>")
endif()
set(_gabbaboy_archive_argument "")
if(LIBFUTURO_ENABLE_GABBABOY)
  set(_gabbaboy_archive_argument "$<TARGET_FILE:gabbaboy_core>")
endif()
add_test(
  NAME oracle_negative_control
  COMMAND "${CMAKE_COMMAND}"
    "-DSYNTHETIC_SESSION_EXE=$<TARGET_FILE:synthetic_session>"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectOracleFailure.cmake"
)
file(APPEND "${_required_tests}" "oracle_negative_control\n")
set_tests_properties(oracle_negative_control PROPERTIES TIMEOUT 15)

add_executable(synthetic_boundaries tests/synthetic_boundaries.c)
target_link_libraries(synthetic_boundaries PRIVATE libfuturo_test)
add_required_consumer_test(synthetic_boundaries synthetic_boundaries)

add_executable(nesturbator_probe tests/nesturbator_probe.c)
target_link_libraries(nesturbator_probe PRIVATE nesturbator::nesturbator)
target_compile_definitions(nesturbator_probe PRIVATE
  "LIBFUTURO_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")
add_required_consumer_test(nesturbator_probe nesturbator_probe)
set_tests_properties(nesturbator_probe PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_probe: source=2338608ab184f040620a30d17756f5e06a42d4e3 lifecycle=create,destroy result=pass"
  TIMEOUT 15
)

add_executable(nesturbator_session tests/nesturbator_session.c)
target_link_libraries(nesturbator_session PRIVATE libfuturo_test)
target_include_directories(nesturbator_session PRIVATE
  "${CMAKE_CURRENT_SOURCE_DIR}/src"
)
target_compile_definitions(nesturbator_session PRIVATE
  LF_NESTURBATOR_TESTING=1
  "LIBFUTURO_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")
add_required_consumer_test(nesturbator_session nesturbator_session)
set_tests_properties(nesturbator_session PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_session: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 fixture=generated-nrom load,input,frame,av,close result=pass"
  TIMEOUT 30
)
add_executable(nesturbator_source_snapshot_capability_controls
  tests/nesturbator_snapshot_capability_controls.c)
target_link_libraries(nesturbator_source_snapshot_capability_controls PRIVATE
  libfuturo_test)
target_include_directories(nesturbator_source_snapshot_capability_controls
  PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/src")
target_compile_definitions(nesturbator_source_snapshot_capability_controls
  PRIVATE
    LF_NESTURBATOR_TESTING=1
    "LIBFUTURO_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")
add_required_consumer_test(nesturbator_source_snapshot_capability_controls
  nesturbator_source_snapshot_capability_controls)
set_tests_properties(nesturbator_source_snapshot_capability_controls
  PROPERTIES PASS_REGULAR_EXPRESSION
    "snapshot_capability_controls: route=source entries=A,B denied=zero-snapshot-calls result=pass"
  TIMEOUT 30)

add_executable(nesturbator_installed_snapshot_capability_controls
  tests/nesturbator_snapshot_capability_controls.c)
target_link_libraries(nesturbator_installed_snapshot_capability_controls
  PRIVATE libfuturo)
target_include_directories(nesturbator_installed_snapshot_capability_controls
  PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/tests")
target_compile_definitions(nesturbator_installed_snapshot_capability_controls
  PRIVATE
    SNAPSHOT_CONTROL_INSTALLED=1
    "LIBFUTURO_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")
add_required_consumer_test(nesturbator_installed_snapshot_capability_controls
  nesturbator_installed_snapshot_capability_controls)
set_tests_properties(nesturbator_installed_snapshot_capability_controls
  PROPERTIES PASS_REGULAR_EXPRESSION
    "snapshot_capability_controls: route=installed entries=A,B denied=zero-snapshot-calls result=pass"
  TIMEOUT 30)

add_required_consumer_test(nesturbator_snapshot_replay nesturbator_session
  --snapshot-replay
)
set_tests_properties(nesturbator_snapshot_replay PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_snapshot_replay: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 fixture=generated-nrom capability,capture,replay=frame3,ticks2144304,av-literal result=pass"
  TIMEOUT 60
)
add_test(
  NAME nesturbator_fresh_process_snapshot
  COMMAND "${CMAKE_COMMAND}"
    "-DNESTURBATOR_SESSION_EXE=$<TARGET_FILE:nesturbator_session>"
    "-DSOURCE_LIBFUTURO_ARCHIVE=$<TARGET_FILE:libfuturo_test>"
    "-DSOURCE_NESTURBATOR_ARCHIVE=$<TARGET_FILE:nesturbator::nesturbator>"
    "-DSOURCE_SUPERVISOR=${CMAKE_CURRENT_SOURCE_DIR}/tests/nesturbator_fresh_process_supervisor.sh"
    "-DSOURCE_PROCESS_HELPER=${CMAKE_CURRENT_SOURCE_DIR}/scripts/process-tree-cleanup.sh"
    "-DSOURCE_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
    "-DSOURCE_REPORT=${CMAKE_CURRENT_BINARY_DIR}/fresh-process-source-report.txt"
    "-DSOURCE_COMMIT=${LIBFUTURO_GIT_REVISION}"
    "-DSOURCE_LIBFUTURO_BUILD_ID=${_libfuturo_test_build_id}"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectNesturbatorFreshProcessSnapshot.cmake"
)
file(APPEND "${_required_tests}" "nesturbator_fresh_process_snapshot\n")
file(APPEND "${_required_targets}" "nesturbator_session\n")
set_tests_properties(nesturbator_fresh_process_snapshot PROPERTIES
  PASS_REGULAR_EXPRESSION "event=supervisor-success"
  TIMEOUT 120
)
add_test(
  NAME nesturbator_battery_fresh_process_snapshot
  COMMAND "${CMAKE_COMMAND}"
    "-DNESTURBATOR_SESSION_EXE=$<TARGET_FILE:nesturbator_session>"
    "-DSOURCE_LIBFUTURO_ARCHIVE=$<TARGET_FILE:libfuturo_test>"
    "-DSOURCE_NESTURBATOR_ARCHIVE=$<TARGET_FILE:nesturbator::nesturbator>"
    "-DSOURCE_SUPERVISOR=${CMAKE_CURRENT_SOURCE_DIR}/tests/nesturbator_fresh_process_supervisor.sh"
    "-DSOURCE_PROCESS_HELPER=${CMAKE_CURRENT_SOURCE_DIR}/scripts/process-tree-cleanup.sh"
    "-DSOURCE_ROOT=${CMAKE_CURRENT_SOURCE_DIR}"
    "-DSOURCE_REPORT=${CMAKE_CURRENT_BINARY_DIR}/battery-fresh-process-source-report.txt"
    "-DSOURCE_MODE=battery"
    "-DSOURCE_COMMIT=${LIBFUTURO_GIT_REVISION}"
    "-DSOURCE_LIBFUTURO_BUILD_ID=${_libfuturo_test_build_id}"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectNesturbatorFreshProcessSnapshot.cmake"
)
set_tests_properties(nesturbator_battery_fresh_process_snapshot PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_battery_fresh_process_snapshot: result=pass"
  TIMEOUT 180
)
file(APPEND "${_required_tests}" "nesturbator_battery_fresh_process_snapshot\n")
file(APPEND "${_required_targets}" "nesturbator_session\n")
add_test(
  NAME nesturbator_fresh_process_supervisor_controls
  COMMAND /bin/sh
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/nesturbator_supervisor_controls.sh"
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/nesturbator_fresh_process_supervisor.sh"
)
file(APPEND "${_required_tests}"
  "nesturbator_fresh_process_supervisor_controls\n")
file(APPEND "${_required_targets}" "nesturbator_session\n")
set_tests_properties(nesturbator_fresh_process_supervisor_controls PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_supervisor_controls: failure-stops, battery-failure-stops, valid-order-starts-b result=pass"
  TIMEOUT 60
)
add_required_consumer_test(nesturbator_snapshot_refusals nesturbator_session
  --snapshot-refusals
)
set_tests_properties(nesturbator_snapshot_refusals PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_snapshot_refusals: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 fixture=generated-nrom cases=envelope,native,foreign-content,battery,session-overflow,reloaded-capacity continuation=literal result=pass"
  TIMEOUT 60
)
add_required_consumer_test(nesturbator_snapshot_oracle_control nesturbator_session
  --snapshot-wrong-expected
)
set_tests_properties(nesturbator_snapshot_oracle_control PROPERTIES
  PASS_REGULAR_EXPRESSION "snapshot replay failed at stage 5"
  TIMEOUT 45
)
add_required_consumer_test(nesturbator_battery_snapshot_recovery
  nesturbator_session --snapshot-battery)
set_tests_properties(nesturbator_battery_snapshot_recovery PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_battery_snapshot: route=source source=2338608ab184f040620a30d17756f5e06a42d4e3 release=v0.1.12 build=nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 api=1 behavior=9 state-format=3 configuration=nesturbator-default fixture=generated-battery-mmc1-v1 bytes=40976 sha256=2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9 media=full-span-8192,restored-literal capture=2 newer=3 restored=2 replay=frame3,ticks2144280,rgb5a5a5a,audio799 generation=changed-once,identical-unchanged refusal-vector=continuation,media,generation,selected-save,ack foreign=altered-mmc1,mmc3-refused failed-replacement=prior-commit-and-ack-preserved recovery=prior-exact,restored-selected,reopened-exact result=pass"
  TIMEOUT 60
)
add_required_consumer_test(nesturbator_battery_snapshot_oracle_control
  nesturbator_session --snapshot-battery-wrong-expected)
set_tests_properties(nesturbator_battery_snapshot_oracle_control PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_battery_snapshot_oracle_control: route=source progress,video,audio,media=rejected result=pass"
  TIMEOUT 45
)
add_executable(nesturbator_load_corpus tests/nesturbator_load_corpus.c)
target_link_libraries(nesturbator_load_corpus PRIVATE libfuturo_test)
target_compile_definitions(nesturbator_load_corpus PRIVATE
  "LIBFUTURO_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\"")
add_required_consumer_test(nesturbator_load_corpus nesturbator_load_corpus
  --all
)
set_tests_properties(nesturbator_load_corpus PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_load_corpus: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 recipe=lf-load-matrix-1 mode=all executed=307/expected=307 immediate-media=full continuation-frames=3 assertion-complete=true result=pass"
  # The full 307-case matrix measured 168.85 seconds locally; allow headroom
  # for slower CI runners while keeping the exhaustive check bounded.
  TIMEOUT 240
)
add_required_consumer_test(nesturbator_load_allocations nesturbator_load_corpus
  --allocations
)
set_tests_properties(nesturbator_load_allocations PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_load_corpus: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 recipe=lf-load-matrix-1 mode=allocations layout_count=21 observed_ordinals=complete histories=unloaded,loaded ownership-balanced=true assertion-complete=true result=pass"
  TIMEOUT 180
)
add_required_consumer_test(nesturbator_load_positives nesturbator_load_corpus
  --positives
)
set_tests_properties(nesturbator_load_positives PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_load_corpus: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 recipe=lf-load-matrix-1 mode=positives cases=default-explicit,replacement-reset,trainer-p05 assertion-complete=true result=pass"
  TIMEOUT 30
)
add_required_consumer_test(nesturbator_ines_legacy_chr_ram nesturbator_load_corpus
  --ines-legacy-chr-ram
)
set_tests_properties(nesturbator_ines_legacy_chr_ram PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_load_corpus: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 mode=ines-v1-implicit-chr-ram case=I04-01 status=LF_OK continuation-frames=3 result=pass"
  TIMEOUT 30
)
add_test(
  NAME nesturbator_load_oracle_controls
  COMMAND "${CMAKE_COMMAND}"
    "-DNESTURBATOR_LOAD_CORPUS_EXE=$<TARGET_FILE:nesturbator_load_corpus>"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectNesturbatorLoadFailure.cmake"
)
file(APPEND "${_required_tests}" "nesturbator_load_oracle_controls\n")
file(APPEND "${_required_targets}" "nesturbator_load_corpus\n")
set_tests_properties(nesturbator_load_oracle_controls PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_load_oracle_controls: normal=pass wrong-status=ordinary-mismatch divergence=media-bytes offset=0 result=pass"
  TIMEOUT 50
)
add_test(
  NAME instrumentation_scope
  COMMAND "${CMAKE_COMMAND}"
    "-DMODE=all"
    "-DCOMPILE_COMMANDS=${CMAKE_BINARY_DIR}/compile_commands.json"
    "-DUNIT_LIST=${CMAKE_BINARY_DIR}/instrumented-core-units.txt"
    "-DPROJECT_SOURCE_DIR=${CMAKE_CURRENT_SOURCE_DIR}"
    "-DNESTURBATOR_SOURCE_DIR=${nesturbator_SOURCE_DIR}"
    "-DBUILD_DIR=${CMAKE_BINARY_DIR}"
    "-DSCOPE_OUTPUT=${CMAKE_BINARY_DIR}/instrumentation-scope.txt"
    "-DLIBFUTURO_ARCHIVE=$<TARGET_FILE:libfuturo>"
    "-DNESTURBATOR_ARCHIVE=$<TARGET_FILE:nesturbator>"
    "-DINSTRUMENTED_ARCHIVE=$<TARGET_FILE:nesturbator_instrumented>"
    "-DNM_TOOL=${CMAKE_NM}"
    "-DCORPUS_LINK_COMMAND=${CMAKE_BINARY_DIR}/CMakeFiles/nesturbator_load_corpus.dir/link.txt"
    "-DCORPUS_EXECUTABLE=$<TARGET_FILE:nesturbator_load_corpus>"
    "-DNESTURBATOR_REVISION=${_nesturbator_verified_revision}"
    "-DLIBFUTURO_MUHTARI_ENABLED=${LIBFUTURO_ENABLE_MUHTARI}"
    "-DMUHTARI_SOURCE_DIR=${muhtari_SOURCE_DIR}"
    "-DMUHTARI_REVISION=${_muhtari_verified_revision}"
    "-DMUHTARI_ARCHIVE=${_muhtari_archive_argument}"
    "-DLIBFUTURO_GABBABOY_ENABLED=${LIBFUTURO_ENABLE_GABBABOY}"
    "-DLIBFUTURO_COGMASTER_ENABLED=${LIBFUTURO_ENABLE_COGMASTER}"
    "-DLIBFUTURO_GENEWHIP_ENABLED=${LIBFUTURO_ENABLE_GENEWHIP}"
    "-DGABBABOY_SOURCE_DIR=${gabbaboy_SOURCE_DIR}"
    "-DGABBABOY_REVISION=${_gabbaboy_verified_revision}"
    "-DGABBABOY_ARCHIVE=${_gabbaboy_archive_argument}"
    "-DCOMPILER_ID=${CMAKE_C_COMPILER_ID}"
    "-DCOMPILER_VERSION=${CMAKE_C_COMPILER_VERSION}"
    "-DTARGET_PROFILE=${CMAKE_SYSTEM_NAME}-${CMAKE_SYSTEM_PROCESSOR}-${CMAKE_OSX_ARCHITECTURES}"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CheckInstrumentationScope.cmake"
)
file(APPEND "${_required_tests}" "instrumentation_scope\n")
if(LIBFUTURO_ENABLE_GABBABOY)
  set(_instrumentation_expected_units 24)
else()
  set(_instrumentation_expected_units 23)
endif()
set(_normal_libfuturo_expected_units 3)
foreach(_normal_adapter_enabled IN ITEMS
    LIBFUTURO_ENABLE_MUHTARI LIBFUTURO_ENABLE_GABBABOY
    LIBFUTURO_ENABLE_COGMASTER LIBFUTURO_ENABLE_GENEWHIP)
  if(${_normal_adapter_enabled})
    math(EXPR _normal_libfuturo_expected_units
      "${_normal_libfuturo_expected_units} + 1")
  endif()
endforeach()
set_tests_properties(instrumentation_scope PROPERTIES
  PASS_REGULAR_EXPRESSION
    "instrumentation_scope: controls=10 actual_units=${_instrumentation_expected_units} normal_libfuturo_units=${_normal_libfuturo_expected_units} normal_archives=clean assertion-complete=true result=pass"
  # Ten isolated CMake negative-control runs plus archive inspection measured
  # 19.87 seconds locally but exceeded 30 seconds on a loaded CI runner.
  TIMEOUT 90
)
# Upstream license texts for the pinned cores.
# A non-default component: nothing links these cores yet, so a default install
# must not claim them. Phases 24 and 26 attach this component to real packages;
# core_notices proves it through a staged install.
install(FILES
    notices/cogmaster/LICENSE
    notices/cogmaster/THIRD-PARTY-NOTICES.md
  DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/cogmaster"
  COMPONENT lf_core_notices
  EXCLUDE_FROM_ALL)
install(FILES
    notices/genewhip/LICENSE
    notices/genewhip/SingleStepTests-LICENSE
    notices/genewhip/THIRD-PARTY-ymfm.txt
  DESTINATION "${CMAKE_INSTALL_DATADIR}/licenses/genewhip"
  COMPONENT lf_core_notices
  EXCLUDE_FROM_ALL)
add_test(
  NAME core_pins
  COMMAND "${CMAKE_COMMAND}"
    "-DMODE=verify"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CheckCorePins.cmake"
)
file(APPEND "${_required_tests}" "core_pins\n")
set_tests_properties(core_pins PROPERTIES
  PASS_REGULAR_EXPRESSION
    "core_pins: pins=cogmaster,genewhip formats=checked receipt=cogmaster-bound notices=digest-bound result=pass"
  # Pure CMake format and comparison checks; measured 0.02 seconds locally; 30 leaves ample loaded-runner margin.
  TIMEOUT 30
)
add_test(
  NAME core_pins_controls
  COMMAND "${CMAKE_COMMAND}"
    "-DMODE=controls"
    "-DBUILD_DIR=${CMAKE_BINARY_DIR}"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CheckCorePins.cmake"
)
file(APPEND "${_required_tests}" "core_pins_controls\n")
set_tests_properties(core_pins_controls PROPERTIES
  PASS_REGULAR_EXPRESSION
    "core_pins_controls: controls=13 tag,commit,digest=rejected cores=cogmaster,genewhip malformed=observed,pinned receipt=tuple,commit,digest result=pass"
  # Thirteen isolated cmake -P sub-invocations measured 0.2 seconds locally;
  # 60 leaves margin for a loaded runner.
  TIMEOUT 60
)
add_test(
  NAME core_notices
  COMMAND "${CMAKE_COMMAND}"
    "-DMODE=install"
    "-DBUILD_DIR=${CMAKE_BINARY_DIR}"
    "-DNOTICE_INSTALL_DATADIR=${CMAKE_INSTALL_DATADIR}"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CheckCorePins.cmake"
)
file(APPEND "${_required_tests}" "core_notices\n")
set_tests_properties(core_notices PROPERTIES
  PASS_REGULAR_EXPRESSION
    "core_notices: staged-install=cogmaster,genewhip files=5 digests=pinned anchors=mit,emu2413,bsd3-ymfm controls=2 result=pass"
  # A staged component install plus two controls measured 0.13 seconds locally; 60 leaves loaded-runner margin.
  TIMEOUT 60
)
add_test(
  NAME nesturbator_save_restart
  COMMAND "${CMAKE_COMMAND}"
    "-DNESTURBATOR_SESSION_EXE=$<TARGET_FILE:nesturbator_session>"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectNesturbatorSaveRestart.cmake"
)
file(APPEND "${_required_tests}" "nesturbator_save_restart\n")
file(APPEND "${_required_targets}" "nesturbator_session\n")
# The fixture, digest, and four consumer-process budgets total 100 seconds;
# leave 50 seconds for CMake and CTest overhead and cleanup diagnostics.
set_tests_properties(nesturbator_save_restart PROPERTIES TIMEOUT 150)
add_required_consumer_test(nesturbator_load_failures nesturbator_session --load-failures)
set_tests_properties(nesturbator_load_failures PROPERTIES TIMEOUT 60)
add_required_consumer_test(nesturbator_frame_failures nesturbator_session
  --frame-failures
)
set_tests_properties(nesturbator_frame_failures PROPERTIES TIMEOUT 30)
add_test(
  NAME nesturbator_oracle_negative_control
  COMMAND "${CMAKE_COMMAND}"
    "-DNESTURBATOR_SESSION_EXE=$<TARGET_FILE:nesturbator_session>"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectNesturbatorOracleFailure.cmake"
)
file(APPEND "${_required_tests}" "nesturbator_oracle_negative_control\n")
set_tests_properties(nesturbator_oracle_negative_control PROPERTIES TIMEOUT 60)

add_executable(conformance_positive tests/conformance.c)
target_link_libraries(conformance_positive PRIVATE libfuturo_test)

# Keep these deliberate implementation defects in private test-only libraries.
# The install/export rules above continue to publish only the normal target.
function(add_conformance_variant executable_name library_name variant_definition)
  add_library(${library_name} STATIC
    src/synthetic.c
    src/nesturbator_adapter.c
    src/sha256.c
  )
  target_link_libraries(${library_name} PRIVATE nesturbator::nesturbator)
  target_include_directories(${library_name} PUBLIC
    "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>"
  )
  target_compile_definitions(${library_name} PRIVATE
    "LF_NESTURBATOR_SOURCE_REVISION=\"${_nesturbator_verified_revision}\""
    "${variant_definition}=1"
  )
  lf_compute_build_fingerprint(${library_name} _variant_build_id)
  target_compile_definitions(${library_name} PRIVATE
    "LF_BUILD_ID=\"${_variant_build_id}\"")
  add_executable(${executable_name} tests/conformance.c)
  target_link_libraries(${executable_name} PRIVATE ${library_name})
endfunction()

add_conformance_variant(conformance_clear_on_unsupported_load
  conformance_clear_on_unsupported_load_core
  LF_CONFORMANCE_VARIANT_CLEAR_ON_UNSUPPORTED_LOAD
)
add_conformance_variant(conformance_double_guest_units
  conformance_double_guest_units_core
  LF_CONFORMANCE_VARIANT_DOUBLE_GUEST_UNITS
)
add_custom_target(conformance DEPENDS
  conformance_positive
  conformance_clear_on_unsupported_load
  conformance_double_guest_units
)
add_test(
  NAME conformance
  COMMAND "${CMAKE_COMMAND}"
    "-DCONFORMANCE_EXE=$<TARGET_FILE:conformance_positive>"
    "-DCONFORMANCE_LOAD_VARIANT_EXE=$<TARGET_FILE:conformance_clear_on_unsupported_load>"
    "-DCONFORMANCE_TIME_VARIANT_EXE=$<TARGET_FILE:conformance_double_guest_units>"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ExpectConformanceFailure.cmake"
)
file(APPEND "${_required_tests}" "conformance\n")
file(APPEND "${_required_targets}" "conformance\n")
set_tests_properties(conformance PROPERTIES TIMEOUT 45)

add_test(
  NAME required_result_controls
  COMMAND "${CMAKE_COMMAND}"
    -DRESULT_CASES=all
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ValidateRequiredResults.cmake"
)
file(APPEND "${_required_tests}" "required_result_controls\n")
set_tests_properties(required_result_controls PROPERTIES TIMEOUT 15)
add_custom_target(required_result_controls
  COMMAND "${CMAKE_COMMAND}"
    -DRESULT_CASES=all
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/ValidateRequiredResults.cmake"
  VERBATIM
)

add_test(
  NAME process_tree_cleanup
  COMMAND sh "${CMAKE_CURRENT_SOURCE_DIR}/scripts/probe-process-tree-cleanup.sh"
)
file(APPEND "${_required_tests}" "process_tree_cleanup\n")
set_tests_properties(process_tree_cleanup PROPERTIES TIMEOUT 36)

add_test(
  NAME contract_traceability
  COMMAND "${CMAKE_COMMAND}"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CheckContract.cmake"
)
file(APPEND "${_required_tests}" "contract_traceability\n")
set_tests_properties(contract_traceability PROPERTIES TIMEOUT 15)

file(STRINGS "${_required_tests}" _registered_required_tests)
foreach(test_name IN LISTS _registered_required_tests)
  get_property(_test_timeout_is_set TEST "${test_name}" PROPERTY TIMEOUT SET)
  if(NOT _test_timeout_is_set)
    message(FATAL_ERROR
      "Required CTest '${test_name}' must have an explicit execution timeout")
  endif()
  get_property(_test_timeout TEST "${test_name}" PROPERTY TIMEOUT)
  if(NOT _test_timeout MATCHES "^[1-9][0-9]*$")
    message(FATAL_ERROR
      "Required CTest '${test_name}' has invalid execution timeout '${_test_timeout}'")
  endif()
endforeach()

file(WRITE "${_required_route_results}" "")
foreach(test_name IN LISTS _registered_required_tests)
  file(APPEND "${_required_route_results}" "ctest|${test_name}|required\n")
endforeach()
file(APPEND "${_required_route_results}"
  "consumer|installed_consumer_save_restart|required\n"
  "consumer|installed_consumer_snapshot|required\n"
  "consumer|source_fresh_process_snapshot|required\n"
  "consumer|installed_consumer_fresh_process_snapshot|required\n"
  "consumer|source_battery_fresh_process_snapshot|required\n"
  "consumer|installed_consumer_battery_fresh_process_snapshot|required\n"
  "consumer|installed_consumer_battery_snapshot|required\n"
  "consumer|installed_consumer_load_refusal|required\n"
  "consumer|installed_muhtari_session|required\n"
  "consumer|installed_muhtari_save_restart|required\n"
  "consumer|installed_macos_host|required\n"
  "unsupported|hosted_current_profile|unsupported\n"
)
if(LIBFUTURO_ENABLE_GABBABOY)
  file(APPEND "${_required_route_results}"
    "consumer|source_gabbaboy_dmg|required\n"
    "consumer|installed_gabbaboy_dmg|required\n")
endif()

set(_owned_c_targets
  libfuturo_test synthetic_host synthetic_session synthetic_boundaries nesturbator_probe
  nesturbator_session nesturbator_source_snapshot_capability_controls
  nesturbator_installed_snapshot_capability_controls nesturbator_load_corpus conformance_positive
  conformance_clear_on_unsupported_load_core conformance_clear_on_unsupported_load
  conformance_double_guest_units_core conformance_double_guest_units
)
foreach(target_name IN LISTS _owned_c_targets)
  target_compile_options("${target_name}" PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    -fsanitize=address,undefined -fno-omit-frame-pointer
  )
endforeach()
target_link_options(synthetic_host PRIVATE -fsanitize=address,undefined)
target_link_options(synthetic_session PRIVATE -fsanitize=address,undefined)
target_link_options(synthetic_boundaries PRIVATE -fsanitize=address,undefined)
target_link_options(nesturbator_probe PRIVATE -fsanitize=address,undefined)
target_link_options(nesturbator_session PRIVATE -fsanitize=address,undefined)
target_link_options(nesturbator_source_snapshot_capability_controls PRIVATE
  -fsanitize=address,undefined)
target_link_options(nesturbator_installed_snapshot_capability_controls PRIVATE
  -fsanitize=address,undefined)
target_link_options(nesturbator_load_corpus PRIVATE
  -fsanitize=address,undefined
)
target_link_options(conformance_positive PRIVATE -fsanitize=address,undefined)
target_link_options(conformance_clear_on_unsupported_load PRIVATE
  -fsanitize=address,undefined
)
target_link_options(conformance_double_guest_units PRIVATE
  -fsanitize=address,undefined
)

if(BUILD_TESTING AND LIBFUTURO_ENABLE_GABBABOY AND
   LIBFUTURO_ENABLE_MUHTARI)
  set(_phase9_snapshot_explicit_tests
    gabbaboy_feasibility
    gabbaboy_cumulative_overflow
    synthetic_tracer
    synthetic_session
    synthetic_boundaries
    nesturbator_session
    nesturbator_snapshot_replay
    nesturbator_snapshot_refusals
    nesturbator_snapshot_oracle_control
    nesturbator_battery_snapshot_recovery
    nesturbator_battery_snapshot_oracle_control
  )
  if(LIBFUTURO_MUHTARI_API_REVISION STREQUAL "7")
    list(APPEND _phase9_snapshot_explicit_tests
      muhtari_session
      muhtari_load_refusals
      muhtari_frame_boundaries
      muhtari_guest_limit
    )
  else()
    list(APPEND _phase9_snapshot_explicit_tests
      muhtari_api8_profile
      muhtari_api8_pal_profile
      muhtari_api8_fixture_boundary
      muhtari_api8_fixture_oracle_controls
      muhtari_api8_snapshot_contract
    )
  endif()
  get_property(_phase9_snapshot_registered_tests DIRECTORY PROPERTY TESTS)
  foreach(_phase9_test_name IN LISTS _phase9_snapshot_explicit_tests)
    if(NOT _phase9_test_name IN_LIST _phase9_snapshot_registered_tests)
      message(FATAL_ERROR
        "Phase 9 source regression is not registered: ${_phase9_test_name}")
    endif()
  endforeach()

  set(_phase9_snapshot_tests ${_phase9_snapshot_explicit_tests})
  foreach(_phase9_test_name IN LISTS _phase9_snapshot_registered_tests)
    if(_phase9_test_name MATCHES
        "^(gabbaboy_source_|gabbaboy_cgb_source_)")
      list(APPEND _phase9_snapshot_tests "${_phase9_test_name}")
    endif()
  endforeach()
  list(REMOVE_DUPLICATES _phase9_snapshot_tests)
  list(SORT _phase9_snapshot_tests)

  set(_phase9_snapshot_target_map
    "${CMAKE_BINARY_DIR}/phase9-source-test-targets.tsv")
  file(WRITE "${_phase9_snapshot_target_map}" "")
  foreach(_phase9_test_name IN LISTS _phase9_snapshot_tests)
    get_property(_phase9_labels TEST "${_phase9_test_name}" PROPERTY LABELS)
    if(_phase9_labels STREQUAL "_phase9_labels-NOTFOUND")
      set(_phase9_labels "")
    endif()
    list(APPEND _phase9_labels "gabbaboy-snapshot-phase9-regression")
    list(REMOVE_DUPLICATES _phase9_labels)
    set_tests_properties("${_phase9_test_name}" PROPERTIES
      LABELS "${_phase9_labels}")

    if(_phase9_test_name STREQUAL "gabbaboy_feasibility")
      set(_phase9_target_name gabbaboy_probe)
    elseif(_phase9_test_name STREQUAL "gabbaboy_cumulative_overflow")
      set(_phase9_target_name gabbaboy_cumulative_overflow)
    elseif(_phase9_test_name MATCHES
        "^(gabbaboy_source_|gabbaboy_cgb_source_)")
      set(_phase9_target_name gabbaboy_source_consumer)
    elseif(_phase9_test_name STREQUAL "synthetic_tracer")
      set(_phase9_target_name synthetic_host)
    elseif(_phase9_test_name STREQUAL "synthetic_session")
      set(_phase9_target_name synthetic_session)
    elseif(_phase9_test_name STREQUAL "synthetic_boundaries")
      set(_phase9_target_name synthetic_boundaries)
    elseif(_phase9_test_name MATCHES "^nesturbator_")
      set(_phase9_target_name nesturbator_session)
    elseif(_phase9_test_name STREQUAL "muhtari_guest_limit")
      set(_phase9_target_name muhtari_boundaries)
    elseif(_phase9_test_name MATCHES "^muhtari_api8_")
      set(_phase9_target_name muhtari_api8_consumer)
    elseif(_phase9_test_name MATCHES "^muhtari_")
      set(_phase9_target_name muhtari_session)
    else()
      message(FATAL_ERROR
        "Phase 9 CTest '${_phase9_test_name}' has no source target mapping")
    endif()
    if(NOT TARGET "${_phase9_target_name}")
      message(FATAL_ERROR
        "Phase 9 CTest '${_phase9_test_name}' maps to missing target '${_phase9_target_name}'")
    endif()
    file(APPEND "${_phase9_snapshot_target_map}"
      "${_phase9_test_name}\t${_phase9_target_name}\n")
  endforeach()
endif()

if(BUILD_TESTING AND LIBFUTURO_ENABLE_MUHTARI AND
   LIBFUTURO_MUHTARI_API_REVISION STREQUAL "7")
  add_executable(muhtari_select_probe EXCLUDE_FROM_ALL
    tests/installed-consumer/muhtari_select_probe.c
    tests/installed-consumer/muhtari_select_fixture.h
    tests/installed-consumer/muhtari_select_oracle.h)
  target_link_libraries(muhtari_select_probe PRIVATE muhtari::muhtari)
  target_compile_definitions(muhtari_select_probe PRIVATE
    "LIBFUTURO_MUHTARI_SOURCE_REVISION=\"${_muhtari_verified_revision}\"")
  target_compile_definitions(muhtari_select_probe PRIVATE
    "LIBFUTURO_MUHTARI_EXPECTED_VERSION=\"${_muhtari_verified_version}\"")
  target_compile_options(muhtari_select_probe PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow)
  add_custom_target(check_muhtari_select_probe
    COMMAND "${CMAKE_COMMAND}"
      "-DMUHTARI_SELECT_EXE=$<TARGET_FILE:muhtari_select_probe>"
      "-DMUHTARI_SELECT_SOURCE_DIR=${muhtari_SOURCE_DIR}"
      "-DMUHTARI_SELECT_PIN=${_muhtari_verified_revision}"
      "-DMUHTARI_SELECT_API=${_muhtari_verified_api_revision}"
      "-DMUHTARI_SELECT_VERSION=${_muhtari_verified_version}"
      "-DMUHTARI_SELECT_CMAKE_VERSION=${CMAKE_VERSION}"
      "-DMUHTARI_SELECT_ARCH=${CMAKE_OSX_ARCHITECTURES}"
      "-DMUHTARI_SELECT_COMPILER=${CMAKE_C_COMPILER}"
      "-DMUHTARI_SELECT_SYSROOT=${CMAKE_OSX_SYSROOT}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CheckMuhtariSelectProbe.cmake"
    DEPENDS muhtari_select_probe
    VERBATIM)
endif()
