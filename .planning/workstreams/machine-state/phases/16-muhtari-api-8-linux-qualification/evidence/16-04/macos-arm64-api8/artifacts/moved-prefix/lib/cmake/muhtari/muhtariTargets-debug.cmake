#----------------------------------------------------------------
# Generated CMake target import file for configuration "Debug".
#----------------------------------------------------------------

# Commands may need to know the format version.
set(CMAKE_IMPORT_FILE_VERSION 1)

# Import target "muhtari::muhtari" for configuration "Debug"
set_property(TARGET muhtari::muhtari APPEND PROPERTY IMPORTED_CONFIGURATIONS DEBUG)
set_target_properties(muhtari::muhtari PROPERTIES
  IMPORTED_LINK_INTERFACE_LANGUAGES_DEBUG "C"
  IMPORTED_LOCATION_DEBUG "${_IMPORT_PREFIX}/lib/libmuhtari.a"
  )

list(APPEND _cmake_import_check_targets muhtari::muhtari )
list(APPEND _cmake_import_check_files_for_muhtari::muhtari "${_IMPORT_PREFIX}/lib/libmuhtari.a" )

# Commands beyond this point should not need to know the version.
set(CMAKE_IMPORT_FILE_VERSION)
