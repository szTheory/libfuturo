cmake_minimum_required(VERSION 3.25)
project(wave2_package_consumer LANGUAGES C)
include(CTest)

find_package(libfuturo CONFIG REQUIRED NO_DEFAULT_PATH
  PATHS "${SDK_PREFIX}/lib/cmake/libfuturo")

add_executable(wave2_package_consumer probe.c)
target_link_libraries(wave2_package_consumer PRIVATE libfuturo::libfuturo)
foreach(core twentysixhundo colecoloco)
  if(TARGET "libfuturo::${core}")
    if(NOT EXPECT_PROVIDER STREQUAL core)
      message(FATAL_ERROR "Unexpected provider ${core}")
    endif()
    string(TOUPPER "${core}" upper)
    get_target_property(location "libfuturo::${core}" IMPORTED_LOCATION)
    if(NOT location STREQUAL "${SDK_PREFIX}/lib/lib${core}.a")
      message(FATAL_ERROR "Provider ${core} escaped the relocated SDK")
    endif()
    target_compile_definitions(wave2_package_consumer PRIVATE "VERIFY_${upper}=1")
    target_link_libraries(wave2_package_consumer PRIVATE "libfuturo::${core}")
  elseif(EXPECT_PROVIDER STREQUAL core)
    message(FATAL_ERROR "Missing requested provider ${core}")
  endif()
endforeach()

if(BUILD_TESTING)
  add_test(NAME wave2_package_consumer COMMAND wave2_package_consumer)
endif()

if(EXPECT_PROVIDER STREQUAL "colecoloco")
  add_executable(colecoloco_playback colecoloco_playback.c)
  target_link_libraries(colecoloco_playback PRIVATE libfuturo::libfuturo
    libfuturo::colecoloco)
  target_compile_options(colecoloco_playback PRIVATE -UNDEBUG)
  if(BUILD_TESTING AND DEFINED LF_COLECOLOCO_TEST_FIRMWARE AND
     DEFINED LF_COLECOLOCO_TEST_CART)
    add_test(NAME colecoloco_playback COMMAND colecoloco_playback
      "${LF_COLECOLOCO_TEST_FIRMWARE}" "${LF_COLECOLOCO_TEST_CART}")
  endif()
endif()


if(EXPECT_PROVIDER STREQUAL "twentysixhundo")
  add_executable(twentysixhundo_reference ../twentysixhundo_reference.c)
  target_link_libraries(twentysixhundo_reference PRIVATE libfuturo::libfuturo)
  if(BUILD_TESTING)
    add_test(NAME twentysixhundo_reference COMMAND twentysixhundo_reference)
  endif()
endif()
