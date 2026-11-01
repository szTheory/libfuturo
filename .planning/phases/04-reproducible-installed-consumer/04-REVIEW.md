---
phase: 04-reproducible-installed-consumer
reviewed: 2026-11-01T15:59:42Z
depth: standard
files_reviewed: 20
files_reviewed_list:
  - CMakeLists.txt
  - cmake/CheckContract.cmake
  - cmake/ExpectConformanceFailure.cmake
  - cmake/ValidateRequiredResults.cmake
  - cmake/libfuturoConfig.cmake.in
  - docs/contract.md
  - docs/development.md
  - docs/nesturbator-profile.md
  - docs/synthetic-profile.md
  - examples/synthetic/main.c
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - scripts/probe-ctest-cancellation.sh
  - src/synthetic.c
  - tests/conformance.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/nesturbator_save_fixture.h
  - tests/installed-consumer/nesturbator_save_oracle.h
  - tests/installed-consumer/nesturbator_session.c
  - tests/installed-consumer/relocate-consumer.sh
findings:
  critical: 2
  warning: 3
  info: 0
  total: 5
status: issues_found
---

# Phase 04: Code Review Report

**Reviewed:** 2026-11-01T15:59:42Z
**Depth:** standard
**Files Reviewed:** 20
**Status:** issues_found

## Summary

The installed-consumer package path and its conformance/result controls were reviewed against the phase plans and recorded security boundary. Two blockers affect ordinary package consumption and exact dependency selection. Three warnings affect cancellation cleanup and the accuracy or coverage of the independent consumer's build profile. This was a source review; no tests were run.

## Critical Issues

### CR-01: Package config can select a different Nesturbator core (BLOCKER)

**Classification:** BLOCKER
**File:** `cmake/libfuturoConfig.cmake.in:4`
**Issue:** `find_dependency(nesturbator CONFIG REQUIRED)` uses the caller's ambient CMake package search state. A pre-set `nesturbator_DIR` or an earlier prefix can select another package that exports `nesturbator::nesturbator`, even though this installed libfuturo archive was built against the pinned source. The relocation test avoids this case by restricting lookup to the moved prefix, so the public package config itself does not preserve the exact-core trust boundary for ordinary consumers. A different archive can fail to link or supply incompatible native code.
**Fix:** Resolve Nesturbator from the colocated package directory under `${PACKAGE_PREFIX_DIR}` with default package search disabled, and add a consumer control with a conflicting ambient `nesturbator_DIR` that proves the imported archive still comes from the installed prefix.

### CR-02: Installed static archive has undeclared sanitizer runtime requirements (BLOCKER)

**Classification:** BLOCKER
**File:** `CMakeLists.txt:253-257`; `tests/installed-consumer/CMakeLists.txt:99-101`
**Issue:** The unconditional compile options instrument `libfuturo` with AddressSanitizer and UBSan, and that target is the archive installed and exported to consumers. Its exported target does not declare sanitizer link requirements. The standalone consumer adds `-fsanitize=address,undefined` manually, masking the dependency; a normal consumer linking only `libfuturo::libfuturo` can fail with unresolved sanitizer runtime symbols.
**Fix:** Keep the installed `libfuturo` archive uninstrumented by default. Apply sanitizers to private test builds (or an explicit test-only instrumented library) so local checks retain coverage without imposing undeclared runtime dependencies on package consumers.

## Warnings

### WR-01: CTest cancellation can leave the child process unreaped

**Classification:** WARNING
**File:** `scripts/check.sh:257-289`
**Issue:** The signal trap sends `TERM` to CTest, but Bash can return from `wait` as soon as the trapped signal is handled. The script then writes process facts and clears `CTEST_PID` without waiting again for CTest to exit. A live CTest process or test child can continue after the route reports cancellation, and the recorded report may be captured before the child has finished writing its final output.
**Fix:** Keep the PID until CTest is reaped. After forwarding the signal, wait for termination with a bounded cleanup path that also terminates remaining descendants; write process facts only after the final status is known.

### WR-02: Relocated consumer does not select the claimed C17 mode

**Classification:** WARNING
**File:** `tests/installed-consumer/CMakeLists.txt:1-3`; `tests/installed-consumer/relocate-consumer.sh:454-455`
**Issue:** The consumer is a separate CMake configure and does not set `CMAKE_C_STANDARD`, `CMAKE_C_STANDARD_REQUIRED`, or `CMAKE_C_EXTENSIONS`. It therefore compiles using the selected compiler's default dialect, while the relocation report unconditionally records `c_standard=C17`. The root project's C17 settings do not carry into this separate configure, so the reported consumer profile is not enforced.
**Fix:** Set C17 as required with extensions disabled in the installed-consumer project, and derive the identity field from that configured target or its compile command.

### WR-03: Consumer source is linked with sanitizer runtimes but not instrumented

**Classification:** WARNING
**File:** `tests/installed-consumer/CMakeLists.txt:95-101`
**Issue:** The consumer target adds sanitizer flags only at link time. Its C translation unit, including the fixture and save-envelope code, is not compiled with AddressSanitizer or UBSan instrumentation. Linking the runtimes satisfies the instrumented installed archive but does not detect memory errors in the consumer code itself.
**Fix:** Add the sanitizer flags to the consumer target's compile options as well, or label the evidence explicitly as instrumentation of the installed library only.

---

_Reviewed: 2026-11-01T15:59:42Z_
_Reviewer: the agent (gsd-code-reviewer)_
_Depth: standard_
