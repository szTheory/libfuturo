---
phase: 02-companion-packaging-and-installed-qualification
reviewed: 2026-11-19T10:27:13Z
depth: standard
files_reviewed: 9
files_reviewed_list:
  - src/macos-host/CMakeLists.txt
  - tests/installed-macos-host/CMakeLists.txt
  - tests/installed-macos-host/check-product-boundary.py
  - tests/installed-macos-host/product-app-supervisor.m
  - scripts/check-macos-player-pal.sh
  - scripts/check-macos-player.sh
  - .github/workflows/native.yml
  - cmake/CheckWorkflow.cmake
  - tests/browser/workflow-contract.test.mjs
findings:
  critical: 0
  warning: 1
  info: 0
  total: 1
  necessity: 0
status: issues_found
---

# Phase 02: Code Review Report

**Reviewed:** 2026-11-19T10:27:13Z  
**Depth:** standard  
**Files Reviewed:** 9  
**Status:** issues_found

## Summary

Reviewed all nine scoped source files against the Phase 2 plans, requirements, workflow policy, and existing execution summaries. The API 7/API 8 separation, final-bundle signing order, moved-prefix safeguards, and workflow contract are consistent with the planned boundaries. One packaging-name mismatch remains: the PAL bundle's display name is correct, but its produced `.app` filename does not match the planned product name. Existing summaries report successful local PAL/API 7 and workflow checks; no tests were rerun during this review.

## Warnings

### WR-01: PAL app bundle filename differs from its planned product name

**File:** `tests/installed-macos-host/CMakeLists.txt:218-229`
**Issue:** The PAL target is named `libfuturo_pal_player`, and CMake emits its bundle as `libfuturo_pal_player.app`; `MACOSX_BUNDLE_BUNDLE_NAME` sets the Info.plist display name, not the `.app` output basename. The existing build tree confirms that path. The plan requires the app bundle to be named `LibFuturo PAL.app`, while the product boundary checker only checks `CFBundleName`, identifier, and executable, so the current tests accept this mismatch.
**Fix:** Set the generated PAL bundle's output basename to `LibFuturo PAL.app` independently of the `libfuturo_pal_player` executable, and assert the bundle path basename in the product-boundary check. Keep `CFBundleExecutable=libfuturo_pal_player` and the existing bundle identifier.

---

_Reviewed: 2026-11-19T10:27:13Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_
