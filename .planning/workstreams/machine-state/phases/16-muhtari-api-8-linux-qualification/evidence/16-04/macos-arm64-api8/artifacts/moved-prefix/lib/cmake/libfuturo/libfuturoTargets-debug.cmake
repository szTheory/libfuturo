#----------------------------------------------------------------
# Generated CMake target import file for configuration "Debug".
#----------------------------------------------------------------

# Commands may need to know the format version.
set(CMAKE_IMPORT_FILE_VERSION 1)

# Import target "libfuturo::libfuturo" for configuration "Debug"
set_property(TARGET libfuturo::libfuturo APPEND PROPERTY IMPORTED_CONFIGURATIONS DEBUG)
set_target_properties(libfuturo::libfuturo PROPERTIES
  IMPORTED_LINK_INTERFACE_LANGUAGES_DEBUG "C"
  IMPORTED_LOCATION_DEBUG "${_IMPORT_PREFIX}/lib/liblibfuturo.a"
  )

list(APPEND _cmake_import_check_targets libfuturo::libfuturo )
list(APPEND _cmake_import_check_files_for_libfuturo::libfuturo "${_IMPORT_PREFIX}/lib/liblibfuturo.a" )

# Commands beyond this point should not need to know the version.
set(CMAKE_IMPORT_FILE_VERSION)
