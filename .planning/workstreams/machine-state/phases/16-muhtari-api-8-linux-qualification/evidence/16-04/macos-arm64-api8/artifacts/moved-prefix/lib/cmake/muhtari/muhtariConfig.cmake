
####### Expanded from @PACKAGE_INIT@ by configure_package_config_file() #######
####### Any changes to this file will be overwritten by the next CMake run ####
####### The input file was muhtariConfig.cmake.in                            ########

get_filename_component(PACKAGE_PREFIX_DIR "${CMAKE_CURRENT_LIST_DIR}/../../../" ABSOLUTE)

macro(set_and_check _var _file)
  set(${_var} "${_file}")
  if(NOT EXISTS "${_file}")
    message(FATAL_ERROR "File or directory ${_file} referenced by variable ${_var} does not exist !")
  endif()
endmacro()

macro(check_required_components _NAME)
  foreach(comp ${${_NAME}_FIND_COMPONENTS})
    if(NOT ${_NAME}_${comp}_FOUND)
      if(${_NAME}_FIND_REQUIRED_${comp})
        set(${_NAME}_FOUND FALSE)
      endif()
    endif()
  endforeach()
endmacro()

####################################################################################

include("${CMAKE_CURRENT_LIST_DIR}/muhtariTargets.cmake")
if(NOT TARGET muhtari::muhtari)
  set(muhtari_FOUND FALSE)
  set(muhtari_NOT_FOUND_MESSAGE
    "The installed Muhtari package did not provide muhtari::muhtari")
  return()
endif()
set(muhtari_API_REVISION "8")
set(muhtari_VERSION "0.12.0")
set(muhtari_SOURCE_REVISION
  "363b2e338f69ad7a71c4c7df93f76eea6e6fed0a")
check_required_components(muhtari)
