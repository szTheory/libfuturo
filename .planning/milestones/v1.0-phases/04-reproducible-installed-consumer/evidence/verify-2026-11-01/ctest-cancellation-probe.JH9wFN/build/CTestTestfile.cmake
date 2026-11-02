# CMake generated Testfile for 
# Source directory: $HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source
# Build directory: $HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/build
# 
# This file includes the relevant testing commands required for 
# testing this directory and lists subdirectories to be tested as well.
add_test("ordinary_failure" "/bin/sh" "-c" "exit 1")
set_tests_properties("ordinary_failure" PROPERTIES  _BACKTRACE_TRIPLES "$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;5;add_test;$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;0;")
add_test("ordinary_skip" "/bin/sh" "-c" "exit 77")
set_tests_properties("ordinary_skip" PROPERTIES  SKIP_RETURN_CODE "77" _BACKTRACE_TRIPLES "$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;6;add_test;$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;0;")
add_test("timeout_case" "/opt/homebrew/bin/cmake" "-E" "sleep" "5")
set_tests_properties("timeout_case" PROPERTIES  TIMEOUT "1" _BACKTRACE_TRIPLES "$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;8;add_test;$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;0;")
add_test("disabled_case" "/opt/homebrew/bin/cmake" "-E" "echo" "disabled")
set_tests_properties("disabled_case" PROPERTIES  DISABLED "TRUE" _BACKTRACE_TRIPLES "$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;10;add_test;$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;0;")
add_test("interrupted_case" "/opt/homebrew/bin/cmake" "-DSTART_MARKER=$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/build/interrupted.started" "-P" "$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/interrupt.cmake")
set_tests_properties("interrupted_case" PROPERTIES  TIMEOUT "15" _BACKTRACE_TRIPLES "$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;12;add_test;$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;0;")
add_test("proofless_success" "/opt/homebrew/bin/cmake" "-E" "echo" "ordinary-pass")
set_tests_properties("proofless_success" PROPERTIES  _BACKTRACE_TRIPLES "$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;17;add_test;$HOME/projects/libfuturo/build/check/ctest-cancellation-probe.JH9wFN/source/CMakeLists.txt;0;")
