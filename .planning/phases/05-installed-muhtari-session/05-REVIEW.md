---
phase: 05-installed-muhtari-session
reviewed: 2026-11-02T19:45:31Z
depth: standard
files_reviewed: 31
files_reviewed_list:
  - CMakeLists.txt
  - README.md
  - cmake/CheckContract.cmake
  - cmake/CheckInstrumentationScope.cmake
  - cmake/CheckMuhtariTestSeam.cmake
  - cmake/ExpectMuhtariExample.cmake
  - cmake/ExpectMuhtariOracleFailure.cmake
  - cmake/ExpectMuhtariPackage.cmake
  - cmake/MuhtariProbe.cmake
  - cmake/ValidateRequiredResults.cmake
  - cmake/libfuturoConfig.cmake.in
  - cmake/muhtariConfig.cmake.in
  - docs/contract.md
  - docs/development.md
  - docs/muhtari-profile.md
  - docs/muhtari-session-fixture.md
  - examples/muhtari/main.c
  - include/libfuturo/libfuturo.h
  - scripts/check.sh
  - src/libfuturo_internal.h
  - src/muhtari_adapter.c
  - src/nesturbator_adapter.c
  - src/synthetic.c
  - tests/conformance.c
  - tests/installed-consumer/CMakeLists.txt
  - tests/installed-consumer/muhtari_disabled.c
  - tests/installed-consumer/muhtari_fixture.h
  - tests/installed-consumer/muhtari_oracle.h
  - tests/installed-consumer/muhtari_session.c
  - tests/installed-consumer/relocate-consumer.sh
  - tests/muhtari_boundaries.c
findings:
  critical: 1
  warning: 0
  info: 0
  total: 1
status: issues_found
---

# Phase 05: Code Review Report

**Reviewed:** 2026-11-02T19:45:31Z  
**Depth:** standard  
**Files Reviewed:** 31  
**Status:** issues_found

## Summary

Reviewed the resolved Phase 5 source and documentation scope. The installed package config can silently bind libfuturo to an already-defined core target from another installation, violating the package's colocated-core identity guarantee. No tests were run.

## Narrative Findings (AI reviewer)

### CR-01: Existing core targets bypass the colocated package identity check

**Classification:** BLOCKER  
**File:** `cmake/libfuturoConfig.cmake.in:15-18`  
**Issue:** The config includes the colocated Nesturbator package and then accepts any existing `nesturbator::nesturbator` target. CMake's generated targets file returns without redefining a target that already exists, so a consumer that imported a different Nesturbator target first can pass this check and link libfuturo against that other archive. The Muhtari block at lines 36-39 has the same gap. This makes the package's core identity depend on what the consumer loaded earlier and can result in an ABI-incompatible or unintended core being linked into the host.

**Fix:** Before accepting an existing target, verify that its imported archive location for every active configuration resolves to the colocated package archive; reject conflicting or non-imported targets. Apply the same check to Muhtari. Add an installed-consumer case that defines a same-named target from a different location before `find_package(libfuturo)` and verifies that the conflict is rejected.

---

_Reviewed: 2026-11-02T19:45:31Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_
