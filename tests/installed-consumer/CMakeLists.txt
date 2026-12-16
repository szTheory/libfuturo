cmake_minimum_required(VERSION 3.25)
project(libfuturo_installed_consumer LANGUAGES C)
include(CTest)

set(CMAKE_C_STANDARD 17)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

if(NOT DEFINED EXPECTED_INSTALL_PREFIX OR EXPECTED_INSTALL_PREFIX STREQUAL "")
  message(FATAL_ERROR "EXPECTED_INSTALL_PREFIX is required")
endif()
if(NOT DEFINED EXPECTED_MUHTARI_ENABLED)
  set(EXPECTED_MUHTARI_ENABLED OFF)
endif()
if(NOT DEFINED EXPECTED_MUHTARI_API_REVISION)
  if(EXPECTED_MUHTARI_ENABLED)
    set(EXPECTED_MUHTARI_API_REVISION "7")
  else()
    set(EXPECTED_MUHTARI_API_REVISION "0")
  endif()
endif()
if(NOT DEFINED EXPECTED_MUHTARI_VERSION)
  if(EXPECTED_MUHTARI_ENABLED AND
     EXPECTED_MUHTARI_API_REVISION STREQUAL "7")
    set(EXPECTED_MUHTARI_VERSION "0.10.0")
  else()
    set(EXPECTED_MUHTARI_VERSION "")
  endif()
endif()
if(NOT DEFINED EXPECTED_MUHTARI_SOURCE_REVISION)
  if(EXPECTED_MUHTARI_ENABLED AND
     EXPECTED_MUHTARI_API_REVISION STREQUAL "7")
    set(EXPECTED_MUHTARI_SOURCE_REVISION
      "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")
  else()
    set(EXPECTED_MUHTARI_SOURCE_REVISION "")
  endif()
endif()
if(NOT DEFINED EXPECTED_GABBABOY_ENABLED)
  set(EXPECTED_GABBABOY_ENABLED OFF)
endif()
if(NOT DEFINED EXPECTED_COGMASTER_ENABLED)
  set(EXPECTED_COGMASTER_ENABLED OFF)
endif()
if(NOT DEFINED EXPECTED_INSTALL_LIBDIR OR EXPECTED_INSTALL_LIBDIR STREQUAL "")
  set(EXPECTED_INSTALL_LIBDIR "lib")
endif()
if(NOT DEFINED EXPECTED_INSTALL_DATADIR OR EXPECTED_INSTALL_DATADIR STREQUAL "")
  set(EXPECTED_INSTALL_DATADIR "share")
endif()
if(NOT DEFINED EXPECTED_GABBABOY_VERSION)
  if(EXPECTED_GABBABOY_ENABLED)
    set(EXPECTED_GABBABOY_VERSION "0.3.0")
  else()
    set(EXPECTED_GABBABOY_VERSION "")
  endif()
endif()
if(NOT DEFINED EXPECTED_GABBABOY_SOURCE_REVISION)
  if(EXPECTED_GABBABOY_ENABLED)
    set(EXPECTED_GABBABOY_SOURCE_REVISION
      "a3f3390451f9a893aa47475f15a722ada86daaa6")
  else()
    set(EXPECTED_GABBABOY_SOURCE_REVISION "")
  endif()
endif()
file(REAL_PATH "${EXPECTED_INSTALL_PREFIX}" _expected_prefix)
set(_expected_libfuturo_config_dir
  "${_expected_prefix}/${EXPECTED_INSTALL_LIBDIR}/cmake/libfuturo")

# A package config must reject a same-named imported core selected from a
# different installation before it exposes libfuturo's imported target.
if(DEFINED LIBFUTURO_PRELOADED_CORE_CONFLICT)
  set(_foreign_core_dir "${CMAKE_BINARY_DIR}/foreign-core")
  file(MAKE_DIRECTORY "${_foreign_core_dir}")
  if(LIBFUTURO_PRELOADED_CORE_CONFLICT STREQUAL "nesturbator")
    set(_foreign_core_archive "${_foreign_core_dir}/libnesturbator.a")
    file(WRITE "${_foreign_core_archive}" "foreign Nesturbator archive\n")
    add_library(nesturbator::nesturbator STATIC IMPORTED GLOBAL)
    set_target_properties(nesturbator::nesturbator PROPERTIES
      IMPORTED_CONFIGURATIONS DEBUG
      IMPORTED_LOCATION_DEBUG "${_foreign_core_archive}")
  elseif(LIBFUTURO_PRELOADED_CORE_CONFLICT STREQUAL "muhtari")
    if(NOT EXPECTED_MUHTARI_ENABLED)
      message(FATAL_ERROR
        "Muhtari target conflict requires an enabled installed package")
    endif()
    include("${_expected_prefix}/${EXPECTED_INSTALL_LIBDIR}/cmake/nesturbator/nesturbatorConfig.cmake")
    if(NOT TARGET nesturbator::nesturbator)
      message(FATAL_ERROR
        "could not preload the colocated Nesturbator target for Muhtari conflict control")
    endif()
    set(_foreign_core_archive "${_foreign_core_dir}/libmuhtari.a")
    file(WRITE "${_foreign_core_archive}" "foreign Muhtari archive\n")
    add_library(muhtari::muhtari STATIC IMPORTED GLOBAL)
    set_target_properties(muhtari::muhtari PROPERTIES
      IMPORTED_CONFIGURATIONS DEBUG
      IMPORTED_LOCATION_DEBUG "${_foreign_core_archive}")
  elseif(LIBFUTURO_PRELOADED_CORE_CONFLICT STREQUAL "gabbaboy-generic" OR
         LIBFUTURO_PRELOADED_CORE_CONFLICT STREQUAL "gabbaboy-debug")
    if(NOT EXPECTED_GABBABOY_ENABLED)
      message(FATAL_ERROR
        "GabbaBoy target conflict requires an enabled installed package")
    endif()
    set(_foreign_core_archive "${_foreign_core_dir}/libgabbaboy_core.a")
    file(WRITE "${_foreign_core_archive}" "foreign GabbaBoy archive\n")
    add_library(GabbaBoy::core STATIC IMPORTED GLOBAL)
    if(LIBFUTURO_PRELOADED_CORE_CONFLICT STREQUAL "gabbaboy-generic")
      set_target_properties(GabbaBoy::core PROPERTIES
        IMPORTED_LOCATION "${_foreign_core_archive}")
    else()
      set_target_properties(GabbaBoy::core PROPERTIES
        IMPORTED_CONFIGURATIONS DEBUG
        IMPORTED_LOCATION_DEBUG "${_foreign_core_archive}")
    endif()
  elseif(LIBFUTURO_PRELOADED_CORE_CONFLICT STREQUAL "cogmaster")
    if(NOT EXPECTED_COGMASTER_ENABLED)
      message(FATAL_ERROR
        "Cogmaster target conflict requires an enabled installed package")
    endif()
    set(_foreign_core_archive "${_foreign_core_dir}/libcogmaster.a")
    file(WRITE "${_foreign_core_archive}" "foreign Cogmaster archive\n")
    add_library(cogmaster::cogmaster STATIC IMPORTED GLOBAL)
    set_target_properties(cogmaster::cogmaster PROPERTIES
      IMPORTED_CONFIGURATIONS DEBUG
      IMPORTED_LOCATION_DEBUG "${_foreign_core_archive}")
  elseif(LIBFUTURO_PRELOADED_CORE_CONFLICT STREQUAL "genewhip")
    if(NOT EXPECTED_GENEWHIP_ENABLED)
      message(FATAL_ERROR
        "Genewhip target conflict requires an enabled installed package")
    endif()
    set(_foreign_core_archive "${_foreign_core_dir}/libgenewhip_core.a")
    file(WRITE "${_foreign_core_archive}" "foreign Genewhip archive\n")
    add_library(Genewhip::core STATIC IMPORTED GLOBAL)
    set_target_properties(Genewhip::core PROPERTIES
      IMPORTED_CONFIGURATIONS DEBUG
      IMPORTED_LOCATION_DEBUG "${_foreign_core_archive}")
  else()
    message(FATAL_ERROR
      "unsupported preloaded core conflict '${LIBFUTURO_PRELOADED_CORE_CONFLICT}'")
  endif()

  find_package(libfuturo CONFIG QUIET
    PATHS "${_expected_libfuturo_config_dir}"
    NO_DEFAULT_PATH)
  if(libfuturo_FOUND)
    message(FATAL_ERROR
      "libfuturo accepted conflicting preloaded ${LIBFUTURO_PRELOADED_CORE_CONFLICT} target")
  endif()
  if(NOT libfuturo_NOT_FOUND_MESSAGE MATCHES
      "does not resolve to the colocated archive")
    message(FATAL_ERROR
      "the ${LIBFUTURO_PRELOADED_CORE_CONFLICT} conflict was not rejected by the identity check: '${libfuturo_NOT_FOUND_MESSAGE}'")
  endif()
  if(LIBFUTURO_PRELOADED_CORE_CONFLICT STREQUAL "cogmaster")
    set(_expected_conflicting_target "cogmaster::cogmaster")
  elseif(LIBFUTURO_PRELOADED_CORE_CONFLICT STREQUAL "genewhip")
    set(_expected_conflicting_target "Genewhip::core")
  elseif(LIBFUTURO_PRELOADED_CORE_CONFLICT MATCHES "^gabbaboy-")
    set(_expected_conflicting_target "GabbaBoy::core")
  else()
    set(_expected_conflicting_target
      "${LIBFUTURO_PRELOADED_CORE_CONFLICT}::${LIBFUTURO_PRELOADED_CORE_CONFLICT}")
  endif()
  if(NOT libfuturo_NOT_FOUND_MESSAGE MATCHES "${_expected_conflicting_target}")
    message(FATAL_ERROR
      "the ${LIBFUTURO_PRELOADED_CORE_CONFLICT} conflict was rejected by the wrong core identity check: '${libfuturo_NOT_FOUND_MESSAGE}'")
  endif()
  message(STATUS
    "core_identity_conflict: core=${LIBFUTURO_PRELOADED_CORE_CONFLICT} rejected=pass")
  return()
endif()

# A package redirect must not be able to replace the core selected by the
# installed libfuturo package config.
file(MAKE_DIRECTORY "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}")
file(WRITE "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}/nesturbator-config.cmake"
  "message(FATAL_ERROR \"Nesturbator package redirect was incorrectly selected\")\n")
file(WRITE "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}/muhtari-config.cmake"
  "message(FATAL_ERROR \"Muhtari package redirect was incorrectly selected\")\n")
file(WRITE "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}/gabbaboy-config.cmake"
  "message(FATAL_ERROR \"GabbaBoy package redirect was incorrectly selected\")\n")
file(WRITE "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}/genewhip-config.cmake"
  "message(FATAL_ERROR \"Genewhip package redirect was incorrectly selected\")\n")
if(DEFINED LIBFUTURO_FOREIGN_GABBABOY_DIR)
  set(GabbaBoy_DIR "${LIBFUTURO_FOREIGN_GABBABOY_DIR}")
endif()

if(DEFINED LIBFUTURO_EXPECTED_PACKAGE_REJECTION)
  find_package(libfuturo CONFIG QUIET
    PATHS "${_expected_libfuturo_config_dir}"
    NO_DEFAULT_PATH)
  if(libfuturo_FOUND)
    message(FATAL_ERROR
      "libfuturo accepted a mutated Cogmaster package input")
  endif()
  if(NOT libfuturo_NOT_FOUND_MESSAGE STREQUAL
     LIBFUTURO_EXPECTED_PACKAGE_REJECTION)
    message(FATAL_ERROR
      "package mutation was rejected by the wrong check: '${libfuturo_NOT_FOUND_MESSAGE}', expected '${LIBFUTURO_EXPECTED_PACKAGE_REJECTION}'")
  endif()
  if(NOT DEFINED LIBFUTURO_PACKAGE_MUTATION_MARKER OR
     LIBFUTURO_PACKAGE_MUTATION_MARKER STREQUAL "")
    set(LIBFUTURO_PACKAGE_MUTATION_MARKER cogmaster_package_mutation)
  endif()
  message(STATUS
    "${LIBFUTURO_PACKAGE_MUTATION_MARKER}: rejected='${LIBFUTURO_EXPECTED_PACKAGE_REJECTION}' result=pass")
  return()
else()
  find_package(libfuturo CONFIG REQUIRED
    PATHS "${_expected_libfuturo_config_dir}"
    NO_DEFAULT_PATH)
endif()

if(NOT TARGET libfuturo::libfuturo OR NOT TARGET nesturbator::nesturbator)
  message(FATAL_ERROR "installed package did not provide both declared targets")
endif()
if(EXPECTED_MUHTARI_ENABLED AND NOT libfuturo_MUHTARI_ENABLED)
  message(FATAL_ERROR "installed package did not report Muhtari as enabled")
elseif(NOT EXPECTED_MUHTARI_ENABLED AND libfuturo_MUHTARI_ENABLED)
  message(FATAL_ERROR "installed package enabled Muhtari unexpectedly")
endif()
if(NOT libfuturo_MUHTARI_API_REVISION STREQUAL
   EXPECTED_MUHTARI_API_REVISION OR
   NOT libfuturo_MUHTARI_VERSION STREQUAL EXPECTED_MUHTARI_VERSION OR
   NOT libfuturo_MUHTARI_SOURCE_REVISION STREQUAL
       EXPECTED_MUHTARI_SOURCE_REVISION)
  message(FATAL_ERROR
    "installed libfuturo Muhtari identity differs from expected API=${EXPECTED_MUHTARI_API_REVISION} version=${EXPECTED_MUHTARI_VERSION} source=${EXPECTED_MUHTARI_SOURCE_REVISION}; got API=${libfuturo_MUHTARI_API_REVISION} version=${libfuturo_MUHTARI_VERSION} source=${libfuturo_MUHTARI_SOURCE_REVISION}")
endif()
if(NOT EXPECTED_MUHTARI_ENABLED AND
   (NOT libfuturo_MUHTARI_API_REVISION STREQUAL "0" OR
    NOT libfuturo_MUHTARI_VERSION STREQUAL "" OR
    NOT libfuturo_MUHTARI_SOURCE_REVISION STREQUAL ""))
  message(FATAL_ERROR
    "disabled installed package claims an acquired Muhtari core")
endif()
if(EXPECTED_GABBABOY_ENABLED)
  if(NOT libfuturo_GABBABOY_ENABLED OR
     NOT libfuturo_GABBABOY_VERSION STREQUAL EXPECTED_GABBABOY_VERSION OR
     NOT libfuturo_GABBABOY_SOURCE_REVISION STREQUAL
         EXPECTED_GABBABOY_SOURCE_REVISION)
    message(FATAL_ERROR
      "installed libfuturo GabbaBoy identity differs from expected version=${EXPECTED_GABBABOY_VERSION} source=${EXPECTED_GABBABOY_SOURCE_REVISION}; got enabled=${libfuturo_GABBABOY_ENABLED} version=${libfuturo_GABBABOY_VERSION} source=${libfuturo_GABBABOY_SOURCE_REVISION}")
  endif()
elseif(libfuturo_GABBABOY_ENABLED OR
       NOT libfuturo_GABBABOY_VERSION STREQUAL "" OR
       NOT libfuturo_GABBABOY_SOURCE_REVISION STREQUAL "")
  message(FATAL_ERROR
    "default installed package claims an acquired GabbaBoy core")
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

set(_muhtari_resolution "muhtari-enabled=${libfuturo_MUHTARI_ENABLED}\n")
if(EXPECTED_MUHTARI_ENABLED)
  if(NOT TARGET muhtari::muhtari OR NOT muhtari_FOUND)
    message(FATAL_ERROR "installed package did not provide muhtari::muhtari")
  endif()
  assert_under_prefix("${muhtari_DIR}/muhtariConfig.cmake"
    "Muhtari package config")
  assert_under_prefix("${muhtari_DIR}/muhtariConfigVersion.cmake"
    "Muhtari package version config")
  file(READ "${muhtari_DIR}/muhtariConfigVersion.cmake"
    _muhtari_version_config)
  string(REPLACE "." "\\." _expected_muhtari_version_pattern
    "${EXPECTED_MUHTARI_VERSION}")
  if(NOT muhtari_API_REVISION STREQUAL EXPECTED_MUHTARI_API_REVISION OR
     NOT muhtari_VERSION STREQUAL EXPECTED_MUHTARI_VERSION OR
     NOT muhtari_SOURCE_REVISION STREQUAL
         EXPECTED_MUHTARI_SOURCE_REVISION OR
     NOT _muhtari_version_config MATCHES
       "set\\(PACKAGE_VERSION \\\"${_expected_muhtari_version_pattern}\\\"\\)")
    message(FATAL_ERROR
      "installed Muhtari package metadata differs from the selected API/version/source")
  endif()
  imported_location(muhtari::muhtari _muhtari_archive)
  assert_under_prefix("${_muhtari_archive}" "Muhtari archive")
  assert_under_prefix("${_expected_prefix}/include/muhtari.h"
    "Muhtari public header")
  assert_under_prefix("${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/licenses/muhtari/LICENSE"
    "Muhtari license")
  assert_under_prefix("${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/licenses/muhtari/THIRD-PARTY-NOTICES.md"
    "Muhtari third-party notices")
  file(RELATIVE_PATH _muhtari_archive_relative "${_expected_prefix}"
    "${_muhtari_archive}")
  file(RELATIVE_PATH _muhtari_config_relative "${_expected_prefix}"
    "${muhtari_DIR}/muhtariConfig.cmake")
  file(RELATIVE_PATH _muhtari_version_config_relative "${_expected_prefix}"
    "${muhtari_DIR}/muhtariConfigVersion.cmake")
  set(_muhtari_resolution
    "${_muhtari_resolution}muhtari-api=${muhtari_API_REVISION}\nmuhtari-version=${muhtari_VERSION}\nmuhtari-source=${muhtari_SOURCE_REVISION}\nmuhtari-archive=${_muhtari_archive_relative}\nmuhtari-config=${_muhtari_config_relative}\nmuhtari-version-config=${_muhtari_version_config_relative}\nmuhtari-header=include/muhtari.h\nmuhtari-license=${EXPECTED_INSTALL_DATADIR}/licenses/muhtari/LICENSE\nmuhtari-notices=${EXPECTED_INSTALL_DATADIR}/licenses/muhtari/THIRD-PARTY-NOTICES.md\n")
endif()

set(_gabbaboy_resolution
  "gabbaboy-enabled=${libfuturo_GABBABOY_ENABLED}\n")
if(EXPECTED_GABBABOY_ENABLED)
  if(NOT TARGET GabbaBoy::core OR NOT GabbaBoy_FOUND)
    message(FATAL_ERROR "installed package did not provide GabbaBoy::core")
  endif()
  assert_under_prefix("${GabbaBoy_DIR}/GabbaBoyConfig.cmake"
    "GabbaBoy package config")
  assert_under_prefix("${GabbaBoy_DIR}/GabbaBoyConfigVersion.cmake"
    "GabbaBoy package version config")
  file(READ "${GabbaBoy_DIR}/GabbaBoyConfigVersion.cmake"
    _gabbaboy_version_config)
  string(REPLACE "." "\\." _expected_gabbaboy_version_pattern
    "${EXPECTED_GABBABOY_VERSION}")
  if(NOT GabbaBoy_VERSION STREQUAL EXPECTED_GABBABOY_VERSION OR
     NOT GabbaBoy_SOURCE_REVISION STREQUAL
       EXPECTED_GABBABOY_SOURCE_REVISION OR
     NOT _gabbaboy_version_config MATCHES
       "set\\(PACKAGE_VERSION \\\"${_expected_gabbaboy_version_pattern}\\\"\\)")
    message(FATAL_ERROR
      "installed GabbaBoy metadata differs from the selected version/source")
  endif()
  imported_location(GabbaBoy::core _gabbaboy_archive)
  assert_under_prefix("${_gabbaboy_archive}" "GabbaBoy archive")
  assert_under_prefix("${_expected_prefix}/include/gabbaboy/gabbaboy.h"
    "GabbaBoy public header")
  assert_under_prefix("${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/licenses/gabbaboy/LICENSE"
    "GabbaBoy license")
  assert_under_prefix("${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/licenses/gabbaboy/THIRD_PARTY_NOTICES.md"
    "GabbaBoy third-party notices")
  file(RELATIVE_PATH _gabbaboy_archive_relative "${_expected_prefix}"
    "${_gabbaboy_archive}")
  file(RELATIVE_PATH _gabbaboy_config_relative "${_expected_prefix}"
    "${GabbaBoy_DIR}/GabbaBoyConfig.cmake")
  file(RELATIVE_PATH _gabbaboy_version_config_relative "${_expected_prefix}"
    "${GabbaBoy_DIR}/GabbaBoyConfigVersion.cmake")
  set(_gabbaboy_resolution
    "${_gabbaboy_resolution}gabbaboy-version=${GabbaBoy_VERSION}\ngabbaboy-source=${GabbaBoy_SOURCE_REVISION}\ngabbaboy-archive=${_gabbaboy_archive_relative}\ngabbaboy-config=${_gabbaboy_config_relative}\ngabbaboy-version-config=${_gabbaboy_version_config_relative}\ngabbaboy-header=include/gabbaboy/gabbaboy.h\ngabbaboy-license=${EXPECTED_INSTALL_DATADIR}/licenses/gabbaboy/LICENSE\ngabbaboy-notices=${EXPECTED_INSTALL_DATADIR}/licenses/gabbaboy/THIRD_PARTY_NOTICES.md\n")
endif()

set(_cogmaster_resolution
  "cogmaster-enabled=${libfuturo_COGMASTER_ENABLED}\n")
if(EXPECTED_COGMASTER_ENABLED)
  if(NOT libfuturo_COGMASTER_ENABLED OR
     NOT TARGET cogmaster::cogmaster OR NOT cogmaster_FOUND)
    message(FATAL_ERROR
      "installed package did not expose its enabled Cogmaster dependency")
  endif()
  if(NOT libfuturo_COGMASTER_TAG STREQUAL "v0.22.0" OR
     NOT libfuturo_COGMASTER_COMMIT STREQUAL
       "7a5bb696a76ed99ac884d094f76f92f6e4f2cd96" OR
     NOT libfuturo_COGMASTER_ARCHIVE_SHA256 STREQUAL
       "4ece1fe0075836b71c959ab405a2037282e7d086c47df2630db0ffbfca876b0c" OR
     NOT libfuturo_COGMASTER_LIBRARY_SHA256 STREQUAL
       "85923f8659e761db8bc2d42d96ead5a3373eddd00c566cab005c3a27ef96c16d" OR
     NOT libfuturo_COGMASTER_LIBRARY_VERSION STREQUAL "0.22.0" OR
     NOT libfuturo_COGMASTER_API_VERSION STREQUAL "16" OR
     NOT libfuturo_COGMASTER_ABI_VERSION STREQUAL "1" OR
     NOT libfuturo_COGMASTER_BEHAVIOUR_REVISION STREQUAL "22" OR
     NOT libfuturo_COGMASTER_STATE_VERSION STREQUAL "19")
    message(FATAL_ERROR
      "installed Cogmaster release identity differs from the selected pin")
  endif()
  imported_location(cogmaster::cogmaster _cogmaster_archive)
  assert_under_prefix("${_cogmaster_archive}" "Cogmaster archive")
  file(SHA256 "${_cogmaster_archive}" _cogmaster_archive_sha256)
  if(NOT _cogmaster_archive_sha256 STREQUAL
     libfuturo_COGMASTER_LIBRARY_SHA256)
    message(FATAL_ERROR
      "installed Cogmaster archive differs from the exported digest")
  endif()
  foreach(_cogmaster_file IN ITEMS
      "${_expected_prefix}/${libfuturo_COGMASTER_RECEIPT_RELATIVE_PATH}"
      "${_expected_prefix}/${libfuturo_COGMASTER_LICENSE_RELATIVE_PATH}"
      "${_expected_prefix}/${libfuturo_COGMASTER_NOTICES_RELATIVE_PATH}"
      "${_expected_prefix}/${libfuturo_COGMASTER_PROVENANCE_RELATIVE_PATH}")
    assert_under_prefix("${_cogmaster_file}" "Cogmaster identity or notice")
  endforeach()
  file(SHA256
    "${_expected_prefix}/${libfuturo_COGMASTER_RECEIPT_RELATIVE_PATH}"
    _cogmaster_receipt_sha256)
  if(NOT _cogmaster_receipt_sha256 STREQUAL
     libfuturo_COGMASTER_RECEIPT_SHA256)
    message(FATAL_ERROR "installed Cogmaster receipt digest differs")
  endif()
  file(READ
    "${_expected_prefix}/${libfuturo_COGMASTER_RECEIPT_RELATIVE_PATH}"
    _cogmaster_receipt_json)
  string(JSON _cogmaster_receipt_library_path GET
    "${_cogmaster_receipt_json}" installed_static_library path)
  if(NOT _cogmaster_receipt_library_path STREQUAL
     libfuturo_COGMASTER_ARCHIVE_RELATIVE_PATH)
    message(FATAL_ERROR
      "installed Cogmaster receipt library path differs from the package layout")
  endif()
  file(RELATIVE_PATH _cogmaster_archive_relative "${_expected_prefix}"
    "${_cogmaster_archive}")
  set(_cogmaster_resolution
    "${_cogmaster_resolution}cogmaster-tag=${libfuturo_COGMASTER_TAG}\ncogmaster-commit=${libfuturo_COGMASTER_COMMIT}\ncogmaster-library=${_cogmaster_archive_relative}\ncogmaster-library-sha256=${_cogmaster_archive_sha256}\ncogmaster-receipt-sha256=${_cogmaster_receipt_sha256}\ncogmaster-notices=3\n")
elseif(libfuturo_COGMASTER_ENABLED OR TARGET cogmaster::cogmaster OR
       cogmaster_FOUND)
  message(FATAL_ERROR
    "disabled installed package exposed a Cogmaster profile or dependency")
endif()

set(_genewhip_resolution
  "genewhip-enabled=${libfuturo_GENEWHIP_ENABLED}\n")
if(libfuturo_GENEWHIP_ENABLED)
  if(DEFINED EXPECTED_GENEWHIP_ENABLED AND NOT EXPECTED_GENEWHIP_ENABLED)
    message(FATAL_ERROR
      "installed package enabled Genewhip unexpectedly")
  endif()
  if(NOT TARGET Genewhip::core OR NOT Genewhip_FOUND OR
     NOT libfuturo_GENEWHIP_TAG STREQUAL "v0.4.0" OR
     NOT libfuturo_GENEWHIP_COMMIT STREQUAL
       "089ee7caddb5231df26bae07ba3a0513c9785652" OR
     NOT libfuturo_GENEWHIP_ARCHIVE_NAME STREQUAL
       "genewhip-0.4.0-sdk-diagnostic-darwin-arm64.tar.gz" OR
     NOT libfuturo_GENEWHIP_ARCHIVE_SHA256 STREQUAL
       "0c82b6fcff7bf2320913b1d9c0af2586775f841a05efa4d82c2eb8d1a7610b9f" OR
     NOT libfuturo_GENEWHIP_LIBRARY_SHA256 STREQUAL
       "256bf043641195600c174f9f0f1e4792a7170e67d4c8c345544e6af7db6d4dbf" OR
     NOT libfuturo_GENEWHIP_QUALIFICATION_SHA256 STREQUAL
       "312ac6a5f8e2d86ea9b65242a9a923d79278211827a6ded655da07c250bbfde4" OR
     NOT libfuturo_GENEWHIP_RUNTIME_CONTENT_IDENTITY STREQUAL
       "ee27b28ad13665de641eb30cb51c55072358e1bea7c20e06be279a675f78bbd5" OR
     NOT Genewhip_API_VERSION STREQUAL "6" OR
     NOT Genewhip_SOURCE_REVISION STREQUAL
       "089ee7caddb5231df26bae07ba3a0513c9785652")
    message(FATAL_ERROR
      "installed Genewhip publisher, archive, runtime or target identity differs")
  endif()
  imported_location(Genewhip::core _genewhip_archive)
  assert_under_prefix("${_genewhip_archive}" "Genewhip archive")
  file(SHA256 "${_genewhip_archive}" _genewhip_archive_sha256)
  if(NOT _genewhip_archive_sha256 STREQUAL
     libfuturo_GENEWHIP_LIBRARY_SHA256)
    message(FATAL_ERROR "installed Genewhip archive digest differs")
  endif()
  foreach(_genewhip_relative_path IN ITEMS
      "${libfuturo_GENEWHIP_QUALIFICATION_RELATIVE_PATH}"
      "${libfuturo_GENEWHIP_LICENSE_RELATIVE_PATH}"
      "${libfuturo_GENEWHIP_SINGLESTEPTESTS_LICENSE_RELATIVE_PATH}"
      "${libfuturo_GENEWHIP_YMFM_NOTICE_RELATIVE_PATH}")
    assert_under_prefix("${_expected_prefix}/${_genewhip_relative_path}"
      "Genewhip qualification or notice")
  endforeach()
  file(SHA256
    "${_expected_prefix}/${libfuturo_GENEWHIP_QUALIFICATION_RELATIVE_PATH}"
    _genewhip_qualification_sha256)
  if(NOT _genewhip_qualification_sha256 STREQUAL
     libfuturo_GENEWHIP_QUALIFICATION_SHA256)
    message(FATAL_ERROR "installed Genewhip publisher qualification digest differs")
  endif()
  file(READ
    "${_expected_prefix}/${libfuturo_GENEWHIP_QUALIFICATION_RELATIVE_PATH}"
    _genewhip_qualification_json)
  string(JSON _genewhip_installed_release GET
    "${_genewhip_qualification_json}" release_version)
  string(JSON _genewhip_installed_source GET
    "${_genewhip_qualification_json}" source_revision)
  string(JSON _genewhip_installed_api GET
    "${_genewhip_qualification_json}" api_version)
  string(JSON _genewhip_installed_runtime GET
    "${_genewhip_qualification_json}" runtime_content_identity)
  if(NOT _genewhip_installed_release STREQUAL "0.4.0" OR
     NOT _genewhip_installed_source STREQUAL libfuturo_GENEWHIP_COMMIT OR
     NOT _genewhip_installed_api STREQUAL "6" OR
     NOT _genewhip_installed_runtime STREQUAL
       libfuturo_GENEWHIP_RUNTIME_CONTENT_IDENTITY)
    message(FATAL_ERROR
      "installed Genewhip publisher qualification fields differ")
  endif()
  file(RELATIVE_PATH _genewhip_archive_relative "${_expected_prefix}"
    "${_genewhip_archive}")
  set(_genewhip_resolution
    "${_genewhip_resolution}genewhip-tag=${libfuturo_GENEWHIP_TAG}\ngenewhip-commit=${libfuturo_GENEWHIP_COMMIT}\ngenewhip-library=${_genewhip_archive_relative}\ngenewhip-library-sha256=${_genewhip_archive_sha256}\ngenewhip-qualification=${libfuturo_GENEWHIP_QUALIFICATION_RELATIVE_PATH}\ngenewhip-qualification-sha256=${_genewhip_qualification_sha256}\ngenewhip-notices=3\n")
elseif(DEFINED EXPECTED_GENEWHIP_ENABLED AND EXPECTED_GENEWHIP_ENABLED)
  message(FATAL_ERROR "installed package did not enable Genewhip as expected")
endif()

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
  "public-include=${_public_include_relative}\n"
  "${_muhtari_resolution}"
  "${_gabbaboy_resolution}"
  "${_cogmaster_resolution}"
  "${_genewhip_resolution}")

option(LIBFUTURO_GENEWHIP_ONLY
  "Build only the public relocated Genewhip proof" OFF)
if(LIBFUTURO_GENEWHIP_ONLY)
  if(NOT EXPECTED_GENEWHIP_ENABLED OR NOT libfuturo_GENEWHIP_ENABLED OR
     NOT TARGET Genewhip::core)
    message(FATAL_ERROR
      "Genewhip installed consumer requires the exact enabled package")
  endif()
  add_executable(genewhip_installed_consumer genewhip.c sha256.c)
  target_link_libraries(genewhip_installed_consumer PRIVATE
    libfuturo::libfuturo)
  target_compile_options(genewhip_installed_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME genewhip_installed
    COMMAND "$<TARGET_FILE:genewhip_installed_consumer>")
  set_tests_properties(genewhip_installed PROPERTIES
    TIMEOUT 60)
  add_executable(genewhip_sram_installed_consumer genewhip_sram.c sha256.c)
  target_link_libraries(genewhip_sram_installed_consumer PRIVATE
    libfuturo::libfuturo)
  target_compile_options(genewhip_sram_installed_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -Wno-unused-function
    -UNDEBUG)
  add_test(NAME genewhip_sram_installed_contract
    COMMAND "$<TARGET_FILE:genewhip_sram_installed_consumer>" --contract)
  set_tests_properties(genewhip_sram_installed_contract PROPERTIES
    TIMEOUT 30)
  add_test(NAME genewhip_sram_installed_source
    COMMAND "${CMAKE_COMMAND}"
      "-DEXECUTABLE=$<TARGET_FILE:genewhip_sram_installed_consumer>"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGenewhipSramRestart.cmake")
  set_tests_properties(genewhip_sram_installed_source PROPERTIES
    TIMEOUT 60
    RUN_SERIAL TRUE)
  return()
endif()

option(LIBFUTURO_COGMASTER_SMS_ONLY
  "Build only the public relocated Cogmaster SMS, Game Gear, and battery proofs" OFF)
if(LIBFUTURO_COGMASTER_SMS_ONLY)
  if(NOT EXPECTED_COGMASTER_ENABLED)
    message(FATAL_ERROR
      "Cogmaster installed consumers require EXPECTED_COGMASTER_ENABLED=ON")
  endif()
  add_executable(cogmaster_sms_consumer cogmaster_sms.c sha256.c)
  target_link_libraries(cogmaster_sms_consumer PRIVATE libfuturo::libfuturo)
  target_compile_options(cogmaster_sms_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME cogmaster_sms_installed COMMAND cogmaster_sms_consumer)
  add_test(NAME cogmaster_sms_installed_oracle_controls
    COMMAND cogmaster_sms_consumer --oracle-controls)
  set_tests_properties(cogmaster_sms_installed
    cogmaster_sms_installed_oracle_controls PROPERTIES TIMEOUT 60)

  add_executable(cogmaster_gg_consumer cogmaster_gg.c sha256.c)
  target_link_libraries(cogmaster_gg_consumer PRIVATE libfuturo::libfuturo)
  target_compile_options(cogmaster_gg_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME cogmaster_gg_installed COMMAND /bin/bash -c
    "\"\$1\" && \"\$1\" --oracle-controls"
    _ "$<TARGET_FILE:cogmaster_gg_consumer>")
  set_tests_properties(cogmaster_gg_installed PROPERTIES TIMEOUT 60)

  set(_cogmaster_battery_fixture
    "${CMAKE_CURRENT_SOURCE_DIR}/fixtures/cogmaster-v0.22.0-battery.sms")
  set(_cogmaster_battery_runner
    "${CMAKE_CURRENT_SOURCE_DIR}/ExpectCogmasterBatteryRestart.cmake")
  if(NOT EXISTS "${_cogmaster_battery_fixture}" OR
     NOT EXISTS "${_cogmaster_battery_runner}")
    message(FATAL_ERROR
      "Cogmaster installed battery proof is missing its stage-local fixture or runner")
  endif()
  add_executable(cogmaster_battery_consumer cogmaster_battery.c sha256.c)
  target_link_libraries(cogmaster_battery_consumer PRIVATE libfuturo::libfuturo)
  target_compile_options(cogmaster_battery_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME cogmaster_battery_installed_contract
    COMMAND cogmaster_battery_consumer --contract
      "${_cogmaster_battery_fixture}")
  set_tests_properties(cogmaster_battery_installed_contract PROPERTIES
    TIMEOUT 60)
  add_test(NAME cogmaster_battery_installed
    COMMAND "${CMAKE_COMMAND}"
      "-DEXECUTABLE=$<TARGET_FILE:cogmaster_battery_consumer>"
      "-DFIXTURE=${_cogmaster_battery_fixture}"
      -P "${_cogmaster_battery_runner}")
  set_tests_properties(cogmaster_battery_installed PROPERTIES
    TIMEOUT 90
    RUN_SERIAL TRUE)
  return()
endif()

option(LIBFUTURO_CONSUMER_PACKAGE_ONLY
  "Build only a small public package-boundary consumer" OFF)
if(LIBFUTURO_CONSUMER_PACKAGE_ONLY)
  if(EXPECTED_MUHTARI_ENABLED OR libfuturo_MUHTARI_ENABLED)
    message(FATAL_ERROR
      "package-only control expected the default Muhtari-disabled package")
  endif()
  if(TARGET muhtari::muhtari OR muhtari_FOUND)
    message(FATAL_ERROR
      "default installed package exposed a Muhtari imported target")
  endif()
  if(EXPECTED_GABBABOY_ENABLED OR libfuturo_GABBABOY_ENABLED OR
     TARGET GabbaBoy::core OR GabbaBoy_FOUND)
    message(FATAL_ERROR
      "default installed package exposed a GabbaBoy target or profile")
  endif()
  if(EXPECTED_COGMASTER_ENABLED OR libfuturo_COGMASTER_ENABLED OR
     TARGET cogmaster::cogmaster OR cogmaster_FOUND)
    message(FATAL_ERROR
      "default installed package exposed a Cogmaster target or profile")
  endif()
  if(EXPECTED_GENEWHIP_ENABLED OR libfuturo_GENEWHIP_ENABLED OR
     TARGET Genewhip::core OR Genewhip_FOUND)
    message(FATAL_ERROR
      "default installed package exposed a Genewhip target or profile")
  endif()
  foreach(_forbidden IN ITEMS
      "${_expected_prefix}/include/muhtari.h"
      "${_expected_prefix}/${EXPECTED_INSTALL_LIBDIR}/libmuhtari.a"
      "${_expected_prefix}/${EXPECTED_INSTALL_LIBDIR}/cmake/muhtari"
      "${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/licenses/muhtari"
      "${_expected_prefix}/include/gabbaboy/gabbaboy.h"
      "${_expected_prefix}/${EXPECTED_INSTALL_LIBDIR}/libgabbaboy_core.a"
      "${_expected_prefix}/${EXPECTED_INSTALL_LIBDIR}/cmake/GabbaBoy"
      "${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/licenses/gabbaboy"
      "${_expected_prefix}/${EXPECTED_INSTALL_LIBDIR}/libcogmaster.a"
      "${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/libfuturo/cogmaster"
      "${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/licenses/cogmaster"
      "${_expected_prefix}/${EXPECTED_INSTALL_LIBDIR}/libgenewhip_core.a"
      "${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/libfuturo/genewhip"
      "${_expected_prefix}/${EXPECTED_INSTALL_DATADIR}/licenses/genewhip")
    if(EXISTS "${_forbidden}")
      message(FATAL_ERROR
        "default installed package contains an optional core artifact: ${_forbidden}")
    endif()
  endforeach()
  get_target_property(_base_link_requirements libfuturo::libfuturo
    INTERFACE_LINK_LIBRARIES)
  if(_base_link_requirements MATCHES "[Mm]uhtari|[Gg]abba[Bb]oy|[Cc]ogmaster|[Gg]enewhip")
    message(FATAL_ERROR
      "default installed package links an optional core dependency: ${_base_link_requirements}")
  endif()

  add_executable(muhtari_disabled_consumer muhtari_disabled.c)
  target_link_libraries(muhtari_disabled_consumer PRIVATE
    libfuturo::libfuturo)
  target_compile_options(muhtari_disabled_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME muhtari_disabled_consumer
    COMMAND "$<TARGET_FILE:muhtari_disabled_consumer>")
  set_tests_properties(muhtari_disabled_consumer PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_disabled: unknown-profile=explicit base-profile=usable result=pass"
    TIMEOUT 30)
  add_executable(gabbaboy_disabled_consumer gabbaboy_disabled.c)
  target_link_libraries(gabbaboy_disabled_consumer PRIVATE
    libfuturo::libfuturo)
  target_compile_options(gabbaboy_disabled_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME gabbaboy_disabled_consumer
    COMMAND "$<TARGET_FILE:gabbaboy_disabled_consumer>")
  set_tests_properties(gabbaboy_disabled_consumer PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_disabled: unknown-profile=explicit base-profile=usable result=pass"
    TIMEOUT 30)
  return()
endif()

if(EXPECTED_GABBABOY_ENABLED)
  add_library(gabbaboy_installed_consumer_objects OBJECT EXCLUDE_FROM_ALL
    gabbaboy_session.c gabbaboy_fixture.h gabbaboy_oracle.h
    gabbaboy_cgb_mbc5_fixture.h gabbaboy_cgb_mbc5_oracle.h
    gabbaboy_cgb_mbc1_fixture.h gabbaboy_cgb_mbc1_oracle.h)
  target_link_libraries(gabbaboy_installed_consumer_objects PRIVATE
    libfuturo::libfuturo)
  target_compile_definitions(gabbaboy_installed_consumer_objects PRIVATE
    "LIBFUTURO_GABBABOY_SOURCE_REVISION=\"${EXPECTED_GABBABOY_SOURCE_REVISION}\"")
  target_compile_options(gabbaboy_installed_consumer_objects PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_executable(gabbaboy_installed_consumer
    $<TARGET_OBJECTS:gabbaboy_installed_consumer_objects>)
  target_link_libraries(gabbaboy_installed_consumer PRIVATE
    libfuturo::libfuturo)
  add_test(NAME gabbaboy_installed_session
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>")
  set_tests_properties(gabbaboy_installed_session PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_session: source=${EXPECTED_GABBABOY_SOURCE_REVISION} profile=gabbaboy-dmg-v1 configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_battery_media
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --battery-media)
  set_tests_properties(gabbaboy_installed_battery_media PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_battery_refusals
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --battery-media-refusals)
  set_tests_properties(gabbaboy_installed_battery_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_battery_refusals: copy=0,8191,8192,8193 import=identity,extent,generation,advance replacement=loaded,unloaded,topology,content result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_save_restart PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_save_restart: fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_installed_save_envelope_refusals
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_MODE=refusals
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_save_envelope_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass"
    TIMEOUT 120)
  add_test(NAME gabbaboy_installed_cgb_session
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-session)
  set_tests_properties(gabbaboy_installed_cgb_session PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_cgb_source_session: source=${EXPECTED_GABBABOY_SOURCE_REVISION} profile=gabbaboy-cgb-v1 configuration=gabbaboy-cgb-default interval=140448 fixture=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac video=rgb24 input=A audio=stereo-s16 result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_cgb_refusals
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-refusals)
  set_tests_properties(gabbaboy_installed_cgb_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_cgb_source_refusals: modes=native,compat pgb,content,replacement,media,snapshot=pass result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_cgb_boundaries
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-boundaries)
  set_tests_properties(gabbaboy_installed_cgb_boundaries PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_cgb_source_boundaries: video-stride=479,480 audio=1607,1608 extent=minus-one,exact overflow=multiply,add speed-switch=pass result=pass"
    TIMEOUT 30)
  foreach(_case IN ITEMS input-stop refusals boundaries)
    string(REPLACE "-" "_" _case_suffix "${_case}")
    add_test(NAME "gabbaboy_installed_${_case_suffix}"
      COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" "--${_case}")
  endforeach()
  set_tests_properties(gabbaboy_installed_input_stop PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_input_stop: buttons=8 held=release=resume=stop,lockup=pass result=pass"
    TIMEOUT 30)
  set_tests_properties(gabbaboy_installed_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_refusals: loaded,unloaded,content,media,snapshot=pass result=pass"
    TIMEOUT 30)
  set_tests_properties(gabbaboy_installed_boundaries PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_boundaries: work=0,1,2 audio=0,1606..1610 video=159,160,161 overflow=multiply,add result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      "-DGABBABOY_EXPECTED_SOURCE=${EXPECTED_GABBABOY_SOURCE_REVISION}"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoyOracleFailure.cmake")
  set_tests_properties(gabbaboy_installed_oracle_controls PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_oracle_controls: detected dmg=shade,channel,count,progress cgb=channel,mode,count,progress mismatches normal-exit=0 wrong-exit=1"
    TIMEOUT 50)
  add_test(NAME gabbaboy_installed_battery_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      "-DGABBABOY_EXPECTED_SOURCE=${EXPECTED_GABBABOY_SOURCE_REVISION}"
      -DGABBABOY_ORACLE_ROUTE=installed
      -DGABBABOY_BATTERY_ONLY=ON
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoyOracleFailure.cmake")
  set_tests_properties(gabbaboy_installed_battery_oracle_controls PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_installed_battery_oracle_controls: route=installed wrong=progress,tail,identity ordinary-mismatch=1"
    TIMEOUT 50)

  add_test(NAME gabbaboy_installed_mbc5_media
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --mbc5-media)
  set_tests_properties(gabbaboy_installed_mbc5_media PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed\\+1 result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_mbc5_refusals
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --mbc5-refusals)
  set_tests_properties(gabbaboy_installed_mbc5_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,advance preservation=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_mbc5_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=mbc5
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_mbc5_save_restart PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_save_restart: fixture-digest=sha256:912d7a478e61814fee8badcb1429ad2df1c52d8b052bfc2249a81de3501ef197 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_installed_mbc5_save_envelope_refusals
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=mbc5
      -DGABBABOY_SAVE_TEST_MODE=refusals
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_mbc5_save_envelope_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_installed_mbc5_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=mbc5
      -DGABBABOY_SAVE_TEST_MODE=oracle-controls
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_mbc5_oracle_controls PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_mbc5_save_oracle_controls: literal=full-span wrong=progress,tail,identity ordinary-mismatch=1 result=pass"
    TIMEOUT 30)

  add_test(NAME gabbaboy_installed_snapshot_replay
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --snapshot-replay)
  set_tests_properties(gabbaboy_installed_snapshot_replay PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_replay: capability=default,null unloaded=invalid frame=2,3 restore=continuation stop-ceiling=restorable media-generation=changed-once,identical-stable result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_snapshot_capture
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --snapshot-capture)
  set_tests_properties(gabbaboy_installed_snapshot_capture PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_capture: size=197880 native=197368 preadvance=empty-and-imported-media-self-restore bounds=0,minus1,exact,plus1 zero-work=control-media-preserved caller-storage=overwritten result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_snapshot_refusals
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --snapshot-refusals)
  set_tests_properties(gabbaboy_installed_snapshot_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_refusals: vectors=46 status=exact checksum-repair=independent native-domain=GBBS-ram-enabled continuation=pre-frame,running,stopped media=full-span generation=receiver-local result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_snapshot_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySnapshotFailure.cmake")
  set_tests_properties(gabbaboy_installed_snapshot_oracle_controls PROPERTIES
    TIMEOUT 45)
  add_test(NAME gabbaboy_installed_snapshot_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySnapshotSaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_snapshot_save_restart PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_save_restart: producer-pid=[0-9]+ restorer-pid=[0-9]+ fixture-digest=sha256:6a390ee39a3a8d72d84d924241332e6308aebe32a3b34d489ec44e8ddeb85c1a import-before-advance=pass restore-before-advance=pass selected-r3=exact pre-rename=failed r3-envelope=exact r3-ack=exact live-r2=exact stage-cleanup=pass r2-restaged=pass r2-reopen-before-ack=pass continuation=literal result=pass"
    TIMEOUT 60)
  add_test(NAME gabbaboy_installed_snapshot_save_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SNAPSHOT_SAVE_MODE=oracle-controls
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySnapshotSaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_snapshot_save_oracle_controls PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_snapshot_save_oracle_controls: positive=writer,restorer wrong=restored-media,selected-envelope,acknowledgment,continuation ordinary-mismatch=1 positive-markers=absent result=pass"
    TIMEOUT 240)

  add_test(NAME gabbaboy_installed_cgb_mbc5_preflight
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-mbc5-preflight)
  set_tests_properties(gabbaboy_installed_cgb_mbc5_preflight PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_cgb_mbc5_media
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-mbc5-media)
  set_tests_properties(gabbaboy_installed_cgb_mbc5_media PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed\\+1 result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_cgb_mbc5_admission
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-mbc5-admission)
  set_tests_properties(gabbaboy_installed_cgb_mbc5_admission PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_cgb_mbc5_refusals
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-mbc5-refusals)
  set_tests_properties(gabbaboy_installed_cgb_mbc5_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_cgb_mbc5_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc5
      -DGABBABOY_SAVE_TEST_MODE=restart
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_cgb_mbc5_save_restart PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_save_restart: fixture-digest=sha256:0ae72990f785d63a4f7723edcf6c7c3833c7ffb2c4d1cf72a60c75a393537808 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass idempotent=byte-identical result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_installed_cgb_mbc5_save_envelope_refusals
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc5
      -DGABBABOY_SAVE_TEST_MODE=refusals
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_cgb_mbc5_save_envelope_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_installed_cgb_mbc5_save_recovery
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc5
      -DGABBABOY_SAVE_TEST_MODE=recovery
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_cgb_mbc5_save_recovery PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_save_recovery: writer-pid=[0-9]+ first-restorer-pid=[0-9]+ failed-writer-pid=[0-9]+ recovery-pid=[0-9]+ processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass result=pass"
    TIMEOUT 120)
  add_test(NAME gabbaboy_installed_cgb_mbc5_save_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc5
      -DGABBABOY_SAVE_TEST_MODE=oracle-controls
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_cgb_mbc5_save_oracle_controls PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc5_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failures=copy-import,replacement-matrix result=pass"
    TIMEOUT 90)

  add_test(NAME gabbaboy_installed_cgb_mbc1_preflight
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-mbc1-preflight)
  set_tests_properties(gabbaboy_installed_cgb_mbc1_preflight PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass"
    TIMEOUT 30)
  add_test(NAME gabbaboy_installed_cgb_mbc1_media
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-mbc1-media)
  set_tests_properties(gabbaboy_installed_cgb_mbc1_media PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed\\+1 identical=stable ownership=isolated result=pass"
    TIMEOUT 45)
  add_test(NAME gabbaboy_installed_cgb_mbc1_admission
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-mbc1-admission)
  set_tests_properties(gabbaboy_installed_cgb_mbc1_admission PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass"
    TIMEOUT 45)
  add_test(NAME gabbaboy_installed_cgb_mbc1_refusals
    COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-mbc1-refusals)
  set_tests_properties(gabbaboy_installed_cgb_mbc1_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass"
    TIMEOUT 45)
  add_test(NAME gabbaboy_installed_cgb_mbc1_save_restart
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc1
      -DGABBABOY_SAVE_TEST_MODE=restart
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_cgb_mbc1_save_restart PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_save_restart: fixture-digest=sha256:650f7d8d7782862ea07db1bcdf0c4c48ca72c096051af3d8ef51f266473d4fc2 writer-pid=[0-9]+ restorer-pid=[0-9]+ writer-restorer=distinct-process import-before-advance=pass retained-record=byte-identical idempotent=byte-identical result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_installed_cgb_mbc1_save_envelope_refusals
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc1
      -DGABBABOY_SAVE_TEST_MODE=refusals
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_cgb_mbc1_save_envelope_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass"
    TIMEOUT 90)
  add_test(NAME gabbaboy_installed_cgb_mbc1_save_recovery
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc1
      -DGABBABOY_SAVE_TEST_MODE=recovery
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_cgb_mbc1_save_recovery PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_save_recovery: writer-pid=[0-9]+ first-restorer-pid=[0-9]+ failed-writer-pid=[0-9]+ recovery-pid=[0-9]+ processes=distinct previous-envelope=exact previous-ack=exact stage-cleanup=pass import-before-advance=pass retained-record=byte-identical result=pass"
    TIMEOUT 120)
  add_test(NAME gabbaboy_installed_cgb_mbc1_save_oracle_controls
    COMMAND "${CMAKE_COMMAND}"
      "-DGABBABOY_SESSION_EXE=$<TARGET_FILE:gabbaboy_installed_consumer>"
      -DGABBABOY_SAVE_TEST_PROFILE=cgb-mbc1
      -DGABBABOY_SAVE_TEST_MODE=oracle-controls
      -P "${CMAKE_CURRENT_SOURCE_DIR}/ExpectGabbaBoySaveRestart.cmake")
  set_tests_properties(gabbaboy_installed_cgb_mbc1_save_oracle_controls PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_cgb_mbc1_save_oracle_controls: positive=writer,restorer wrong=progress,tail,identity ordinary-mismatch=1 refusal-helper-failure=selected-record result=pass"
    TIMEOUT 90)

  # This second consumer proves the production archive links without sanitizer
  # runtimes even when a downstream app uses ordinary toolchain flags.
  add_executable(gabbaboy_installed_link_check
    gabbaboy_session.c gabbaboy_fixture.h gabbaboy_oracle.h
    gabbaboy_cgb_mbc5_fixture.h gabbaboy_cgb_mbc5_oracle.h
    gabbaboy_cgb_mbc1_fixture.h gabbaboy_cgb_mbc1_oracle.h)
  target_link_libraries(gabbaboy_installed_link_check PRIVATE
    libfuturo::libfuturo)
  target_compile_definitions(gabbaboy_installed_link_check PRIVATE
    "LIBFUTURO_GABBABOY_SOURCE_REVISION=\"${EXPECTED_GABBABOY_SOURCE_REVISION}\"")
  target_compile_options(gabbaboy_installed_link_check PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME gabbaboy_installed_unsanitized_link
    COMMAND "$<TARGET_FILE:gabbaboy_installed_link_check>")
  set_tests_properties(gabbaboy_installed_unsanitized_link PROPERTIES
    PASS_REGULAR_EXPRESSION
      "gabbaboy_source_session: source=${EXPECTED_GABBABOY_SOURCE_REVISION} profile=gabbaboy-dmg-v1 configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass"
    TIMEOUT 30)
endif()

option(LIBFUTURO_CONSUMER_GABBABOY_ONLY
  "Configure only the GabbaBoy public installed-consumer route" OFF)
if(LIBFUTURO_CONSUMER_GABBABOY_ONLY)
  if(NOT EXPECTED_GABBABOY_ENABLED)
    message(FATAL_ERROR
      "GabbaBoy-only consumer mode requires an enabled installed package")
  endif()
  return()
endif()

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
add_test(NAME nesturbator_installed_snapshot
  COMMAND "$<TARGET_FILE:nesturbator_installed_consumer>" --snapshot-proof)
set_tests_properties(nesturbator_installed_snapshot PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_snapshot_installed_consumer: source=2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 configuration=nesturbator-default fixture=generated-battery-free-nrom-v1 replay=frame3,ticks2144304,av-literal refusals=5,continuation-preserved result=pass"
  TIMEOUT 45)
add_test(NAME nesturbator_installed_battery_snapshot
  COMMAND "$<TARGET_FILE:nesturbator_installed_consumer>" --snapshot-battery)
set_tests_properties(nesturbator_installed_battery_snapshot PROPERTIES
  PASS_REGULAR_EXPRESSION
    "nesturbator_battery_snapshot: route=installed source=2338608ab184f040620a30d17756f5e06a42d4e3 release=v0.1.12 build=nesturbator-2338608ab184f040620a30d17756f5e06a42d4e3 profile=nesturbator-ntsc-v1 api=1 behavior=9 state-format=3 configuration=nesturbator-default fixture=generated-battery-mmc1-v1 bytes=40976 sha256=2282919ee95a168d9f37e972bce7858758eccc724bb3e40279b01735244673a9 media=full-span-8192,restored-literal capture=2 newer=3 restored=2 replay=frame3,ticks2144280,rgb5a5a5a,audio799 generation=changed-once,identical-unchanged refusal-vector=continuation,media,generation,selected-save,ack foreign=altered-mmc1,mmc3-refused failed-replacement=prior-commit-and-ack-preserved recovery=prior-exact,restored-selected,reopened-exact result=pass"
  TIMEOUT 45)
add_test(NAME nesturbator_installed_battery_snapshot_oracle_control
  COMMAND "$<TARGET_FILE:nesturbator_installed_consumer>"
    --snapshot-battery-wrong-expected)
set_tests_properties(nesturbator_installed_battery_snapshot_oracle_control
  PROPERTIES
    PASS_REGULAR_EXPRESSION
      "nesturbator_battery_snapshot_oracle_control: route=installed progress,video,audio,media=rejected result=pass"
    TIMEOUT 45)

if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/nesturbator_fresh_process_supervisor.sh"
   AND EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/process-tree-cleanup.sh")
  add_test(NAME nesturbator_installed_battery_fresh_process_snapshot
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/nesturbator_fresh_process_supervisor.sh"
      "$<TARGET_FILE:nesturbator_installed_consumer>" --battery-oracle-controls)
  set_tests_properties(nesturbator_installed_battery_fresh_process_snapshot
    PROPERTIES
      PASS_REGULAR_EXPRESSION
        "event=supervisor-success"
      ENVIRONMENT
        "LF_PROCESS_TREE_HELPER=${CMAKE_CURRENT_SOURCE_DIR}/process-tree-cleanup.sh;LF_FRESH_PROCESS_TIMEOUT_SECONDS=25"
      TIMEOUT 180)
endif()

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

if(EXPECTED_MUHTARI_ENABLED AND
   EXPECTED_MUHTARI_API_REVISION STREQUAL "7")
  set(_muhtari_source_revision "d5fd241e3f4d701d73867cc2e465c56a6fe6793d")
  set(_muhtari_a78_fixture_args)
  set(_muhtari_oracle_fixture_args)
  if(DEFINED LIBFUTURO_MUHTARI_A78_FIXTURE_FILE AND
     NOT "${LIBFUTURO_MUHTARI_A78_FIXTURE_FILE}" STREQUAL "")
    list(APPEND _muhtari_a78_fixture_args
      --fixture "${LIBFUTURO_MUHTARI_A78_FIXTURE_FILE}")
    list(APPEND _muhtari_oracle_fixture_args
      "-DMUHTARI_FIXTURE_FILE=${LIBFUTURO_MUHTARI_A78_FIXTURE_FILE}")
  endif()
  set(_muhtari_oracle_helper
    "${CMAKE_CURRENT_SOURCE_DIR}/ExpectMuhtariOracleFailure.cmake")
  if(DEFINED LIBFUTURO_MUHTARI_ORACLE_HELPER AND
     NOT "${LIBFUTURO_MUHTARI_ORACLE_HELPER}" STREQUAL "")
    set(_muhtari_oracle_helper "${LIBFUTURO_MUHTARI_ORACLE_HELPER}")
  endif()
  add_executable(muhtari_installed_consumer
    muhtari_session.c muhtari_fixture.h muhtari_oracle.h
    muhtari_two_button_fixture.h muhtari_select_fixture.h
    muhtari_select_oracle.h)
  target_link_libraries(muhtari_installed_consumer PRIVATE
    libfuturo::libfuturo)
  target_compile_definitions(muhtari_installed_consumer PRIVATE
    "LIBFUTURO_MUHTARI_SOURCE_REVISION=\"${_muhtari_source_revision}\"")
  target_compile_options(muhtari_installed_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    -fsanitize=address,undefined -fno-omit-frame-pointer)
  target_link_options(muhtari_installed_consumer PRIVATE
    -fsanitize=address,undefined)
  add_test(NAME muhtari_installed_consumer
    COMMAND "$<TARGET_FILE:muhtari_installed_consumer>"
      ${_muhtari_a78_fixture_args})
  set_tests_properties(muhtari_installed_consumer PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_session: source=${_muhtari_source_revision} profile=muhtari-ntsc-v1 fixture=owned-a78-linear-16k ports=two first_samples=54 steady_samples=801 raw_video=INDEX8 non_silent_audio=pass two-button-pins=16 result=pass"
    TIMEOUT 30)
  add_test(NAME muhtari_installed_load_refusals
    COMMAND "$<TARGET_FILE:muhtari_installed_consumer>"
      ${_muhtari_a78_fixture_args} --load-refusals)
  set_tests_properties(muhtari_installed_load_refusals PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_load_refusals: cases=8 histories=loaded,unloaded continuation=3 allocation-ordinals=measured default-reset=pass result=pass"
    TIMEOUT 30)
  add_test(NAME muhtari_installed_frame_boundaries
    COMMAND "$<TARGET_FILE:muhtari_installed_consumer>"
      ${_muhtari_a78_fixture_args} --frame-boundaries)
  set_tests_properties(muhtari_installed_frame_boundaries PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_frame_boundaries: rejected=14 unsupported-input-bits=4 stride=319,320,321 video-extent=minus-one,exact,plus-one stride-overflow=multiply,add audio-capacity=800,801,802 zero-work=noop result=pass"
    TIMEOUT 90)
  add_test(NAME muhtari_installed_oracle_negative_control
    COMMAND "${CMAKE_COMMAND}"
      "-DMUHTARI_SESSION_EXE=$<TARGET_FILE:muhtari_installed_consumer>"
      ${_muhtari_oracle_fixture_args}
      -P "${_muhtari_oracle_helper}")
  set_tests_properties(muhtari_installed_oracle_negative_control PROPERTIES
    PASS_REGULAR_EXPRESSION
      "muhtari_oracle_negative_control: detected expected indexed mismatch normal-exit=0 wrong-exit=1"
    TIMEOUT 50)

  # This downstream link intentionally has no sanitizer runtime flags.
  add_executable(muhtari_installed_link_check
    muhtari_session.c muhtari_fixture.h muhtari_oracle.h
    muhtari_two_button_fixture.h muhtari_select_fixture.h
    muhtari_select_oracle.h)
  target_link_libraries(muhtari_installed_link_check PRIVATE
    libfuturo::libfuturo)
  target_compile_definitions(muhtari_installed_link_check PRIVATE
    "LIBFUTURO_MUHTARI_SOURCE_REVISION=\"${_muhtari_source_revision}\"")
  target_compile_options(muhtari_installed_link_check PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)

  add_executable(muhtari_save_installed_consumer
    muhtari_save.c muhtari_save_oracle.h muhtari_oracle.h)
  target_link_libraries(muhtari_save_installed_consumer PRIVATE
    libfuturo::libfuturo)
  target_compile_definitions(muhtari_save_installed_consumer PRIVATE
    "LIBFUTURO_MUHTARI_SOURCE_REVISION=\"${_muhtari_source_revision}\"")
  target_compile_options(muhtari_save_installed_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG
    -fsanitize=address,undefined -fno-omit-frame-pointer)
  target_link_options(muhtari_save_installed_consumer PRIVATE
    -fsanitize=address,undefined)
elseif(EXPECTED_MUHTARI_ENABLED AND
       EXPECTED_MUHTARI_API_REVISION STREQUAL "8")
  add_executable(muhtari_api8_consumer
    muhtari_snapshot.c
    muhtari_fixture.h
    muhtari_snapshot_fixture.h
    muhtari_snapshot_oracle.h
    muhtari_snapshot_host.h
    muhtari_snapshot_faults.h)
  target_link_libraries(muhtari_api8_consumer PRIVATE
    libfuturo::libfuturo)
  target_compile_options(muhtari_api8_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME muhtari_api8_profile
    COMMAND "$<TARGET_FILE:muhtari_api8_consumer>")
  set_tests_properties(muhtari_api8_profile PROPERTIES
    LABELS "muhtari-api8-profile"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_profile: source=363b2e338f69ad7a71c4c7df93f76eea6e6fed0a version=0.12.0 api=8 abi=1 behavior=6 state-format=1 profile=muhtari-ntsc-v2 fixture=owned-a78-linear-16k input=1 frame=1 video=INDEX8 audio=S16_NATIVE result=pass"
    TIMEOUT 30)
  add_executable(muhtari_api8_pal_consumer
    muhtari_pal.c
    muhtari_fixture.h
    muhtari_pal_oracle.h)
  target_link_libraries(muhtari_api8_pal_consumer PRIVATE
    libfuturo::libfuturo)
  target_compile_options(muhtari_api8_pal_consumer PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wshadow -UNDEBUG)
  add_test(NAME muhtari_api8_installed_pal_profile
    COMMAND "$<TARGET_FILE:muhtari_api8_pal_consumer>")
  set_tests_properties(muhtari_api8_installed_pal_profile PROPERTIES
    LABELS "muhtari-api8-installed;muhtari-api8-pal-profile"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_pal_profile: profile=muhtari-pal-v1 configuration=muhtari-pal-joystick-default geometry=320x292 fps=3546894/71051 audio=48000/1x1 capacity=962 first=960 steady=961/962 input=0x10 fresh_sessions=2 refusals=config,video,audio,snapshot,media failed_load=PAL-config ntsc_control_frames=4 ntsc=muhtari-ntsc-v2 result=pass"
    TIMEOUT 30)
  add_test(NAME muhtari_api8_fixture_boundary
    COMMAND "$<TARGET_FILE:muhtari_api8_consumer>" --fixture-boundary)
  set_tests_properties(muhtari_api8_fixture_boundary PROPERTIES
    LABELS "muhtari-api8-installed;muhtari-api8-fixture"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_fixture_boundary: R2 frame 2 pending page and R3 frame 3 published; full-span literals verified"
    TIMEOUT 30)
  add_test(NAME muhtari_api8_fixture_oracle_controls
    COMMAND "$<TARGET_FILE:muhtari_api8_consumer>" --fixture-oracle-controls)
  set_tests_properties(muhtari_api8_fixture_oracle_controls PROPERTIES
    LABELS "muhtari-api8-installed;muhtari-api8-fixture"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_fixture_oracle_controls: frame,video,audio,battery literals rejected"
    TIMEOUT 30)
  add_test(NAME muhtari_api8_snapshot_contract
    COMMAND "$<TARGET_FILE:muhtari_api8_consumer>" --snapshot-contract)
  set_tests_properties(muhtari_api8_snapshot_contract PROPERTIES
    LABELS "muhtari-api8-installed;muhtari-api8-snapshot"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_snapshot_contract: capability, bounded capture, identity preflight, cross-instance replay, stale-load rejection, and receiver-local battery generation verified"
    TIMEOUT 30)
  add_test(NAME muhtari_api8_installed_fresh_process
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/muhtari_fresh_process_supervisor.sh"
      "$<TARGET_FILE:muhtari_api8_consumer>")
  set_tests_properties(muhtari_api8_installed_fresh_process PROPERTIES
    LABELS "muhtari-api8-installed;muhtari-api8-fresh-process"
    PASS_REGULAR_EXPRESSION
      "event=supervisor-success route=installed result=pass"
    ENVIRONMENT
      "LF_PROCESS_TREE_HELPER=${CMAKE_CURRENT_SOURCE_DIR}/process-tree-cleanup.sh;LF_FRESH_PROCESS_ROUTE=installed;LF_FRESH_PROCESS_TIMEOUT_SECONDS=30"
    TIMEOUT 90)
  add_test(NAME muhtari_api8_installed_oracle_controls
    COMMAND /bin/sh
      "${CMAKE_CURRENT_SOURCE_DIR}/muhtari_fresh_process_oracle_controls.sh"
      "$<TARGET_FILE:muhtari_api8_consumer>"
      "${CMAKE_CURRENT_SOURCE_DIR}/muhtari_fresh_process_supervisor.sh")
  set_tests_properties(muhtari_api8_installed_oracle_controls PROPERTIES
    LABELS "muhtari-api8-installed;muhtari-api8-fresh-process"
    PASS_REGULAR_EXPRESSION
      "muhtari_api8_installed_oracle_controls: frame,video,audio,media,capability denied result=pass"
    ENVIRONMENT
      "LF_PROCESS_TREE_HELPER=${CMAKE_CURRENT_SOURCE_DIR}/process-tree-cleanup.sh;LF_FRESH_PROCESS_ROUTE=installed;LF_FRESH_PROCESS_TIMEOUT_SECONDS=30"
    TIMEOUT 90)
elseif(EXPECTED_MUHTARI_ENABLED)
  message(FATAL_ERROR
    "unsupported EXPECTED_MUHTARI_API_REVISION '${EXPECTED_MUHTARI_API_REVISION}'")
endif()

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
  TIMEOUT 60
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
