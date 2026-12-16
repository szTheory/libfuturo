# Build the upstream native library and install it alongside
# libfuturo. EXCLUDE_FROM_ALL keeps upstream install rules and test programs
# outside the SDK.
function(lf_add_wave2_provider core target header)
  string(TOUPPER "${core}" pin)
  set(tag "${LF_${pin}_TAG}")
  set(commit "${LF_${pin}_COMMIT}")
  set(digest "${LF_${pin}_SOURCE_SHA256}")
  set(version "${LF_${pin}_VERSION}")
  set(root "${CMAKE_CURRENT_BINARY_DIR}/_deps/${core}-${commit}")
  set(archive "${root}/source.tar.gz")
  set(source "${root}/${core}-${commit}")
  file(MAKE_DIRECTORY "${root}")
  if(NOT EXISTS "${archive}")
    file(DOWNLOAD "https://codeload.github.com/szTheory/${core}/tar.gz/${commit}"
      "${archive}.partial" EXPECTED_HASH "SHA256=${digest}"
      TLS_VERIFY ON TIMEOUT 120 INACTIVITY_TIMEOUT 30)
    file(RENAME "${archive}.partial" "${archive}")
  endif()
  file(SHA256 "${archive}" actual_digest)
  if(NOT actual_digest STREQUAL digest)
    message(FATAL_ERROR "${core} source archive SHA-256 mismatch")
  endif()
  if(NOT EXISTS "${root}/${digest}.extracted")
    file(ARCHIVE_EXTRACT INPUT "${archive}" DESTINATION "${root}")
    file(TOUCH "${root}/${digest}.extracted")
  endif()

  set(BUILD_TESTING OFF)
  set(TWX_ENABLE_SANITIZERS OFF)
  set(TWX_BUILD_LIBRETRO OFF)
  set(COLECO_ENABLE_ASAN OFF)
  set(COLECO_ENABLE_UBSAN OFF)
  add_subdirectory("${source}" "${root}/build" EXCLUDE_FROM_ALL)
  get_directory_property(observed DIRECTORY "${source}" DEFINITION PROJECT_VERSION)
  if(NOT observed VERSION_EQUAL version)
    message(FATAL_ERROR "${core} native package version ${observed} differs from ${version}")
  endif()

  target_link_libraries(libfuturo PRIVATE
    "$<BUILD_INTERFACE:${target}>" "$<INSTALL_INTERFACE:libfuturo::${core}>")
  set(record_dir "${CMAKE_INSTALL_DATADIR}/libfuturo/providers")
  set(license_dir "${CMAKE_INSTALL_DATADIR}/licenses/${core}")
  install(FILES "$<TARGET_FILE:${target}>"
    DESTINATION "${CMAKE_INSTALL_LIBDIR}")
  get_filename_component(header_dir "${header}" DIRECTORY)
  install(FILES "${source}/include/${header}"
    DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/${header_dir}")

  string(JOIN "," notices ${ARGN})
  set(record "release=${tag}\ncommit=${commit}\nsource-sha256=${digest}\nversion=${version}\n${LF_${pin}_VERSIONS}\nlicense=${LF_${pin}_LICENSE}\nnotices=${notices}\n")
  set(verified_files "")
  foreach(notice IN LISTS ARGN)
    get_filename_component(notice_dir "${notice}" DIRECTORY)
    install(FILES "${source}/${notice}" DESTINATION "${license_dir}/${notice_dir}")
    file(SHA256 "${source}/${notice}" notice_digest)
    list(APPEND verified_files "${license_dir}/${notice}|${notice_digest}")
  endforeach()
  file(SHA256 "${source}/include/${header}" header_digest)
  list(APPEND verified_files "${CMAKE_INSTALL_INCLUDEDIR}/${header}|${header_digest}")
  install(CODE "
    file(SHA256 \"$<TARGET_FILE:${target}>\" archive_digest)
    file(WRITE \"\$ENV{DESTDIR}\${CMAKE_INSTALL_PREFIX}/${record_dir}/${core}.txt\"
      \"${record}archive-sha256=\${archive_digest}\\n\")
  ")
  set("LF_${pin}_PACKAGE_NOTICES" "${notices}" PARENT_SCOPE)
  set("LF_${pin}_VERIFIED_SOURCE" "${source}" PARENT_SCOPE)
  set("LF_${pin}_INSTALLED_FILES" "${verified_files}" PARENT_SCOPE)
endfunction()
