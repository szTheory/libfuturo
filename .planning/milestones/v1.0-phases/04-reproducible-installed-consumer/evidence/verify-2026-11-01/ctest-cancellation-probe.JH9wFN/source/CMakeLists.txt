cmake_minimum_required(VERSION 3.25)
project(ctest_cancellation_probe NONE)
enable_testing()

add_test(NAME ordinary_failure COMMAND /bin/sh -c "exit 1")
add_test(NAME ordinary_skip COMMAND /bin/sh -c "exit 77")
set_tests_properties(ordinary_skip PROPERTIES SKIP_RETURN_CODE 77)
add_test(NAME timeout_case COMMAND "${CMAKE_COMMAND}" -E sleep 5)
set_tests_properties(timeout_case PROPERTIES TIMEOUT 1)
add_test(NAME disabled_case COMMAND "${CMAKE_COMMAND}" -E echo disabled)
set_tests_properties(disabled_case PROPERTIES DISABLED TRUE)
add_test(NAME interrupted_case
  COMMAND "${CMAKE_COMMAND}"
    "-DSTART_MARKER=${CMAKE_BINARY_DIR}/interrupted.started"
    -P "${CMAKE_CURRENT_SOURCE_DIR}/interrupt.cmake")
set_tests_properties(interrupted_case PROPERTIES TIMEOUT 15)
add_test(NAME proofless_success COMMAND "${CMAKE_COMMAND}" -E echo ordinary-pass)
