---
phase: 11-mac-browser-player-and-qualification
reviewed: 2026-11-22T02:12:00Z
depth: standard
files_reviewed: 2
files_reviewed_list:
  - tests/browser/api7-headless-readiness.mjs
  - tests/browser/api7-headless-readiness.test.mjs
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
  necessity: 0
status: clean
---

# Phase 11: Code Review Report

**Reviewed:** 2026-11-22T02:12:00Z  
**Depth:** standard  
**Files Reviewed:** 2  
**Status:** clean

## Summary

The follow-up review checked all five findings against the current helper and tests; all are resolved. Schema version 2 requires the 320px content-width measurement and rejects a missing value, while schema version 1 remains accepted for the already-captured report that predates that observation. That report's missing `clientWidth` is a legacy evidence limit, not an open code defect. The parent reports its cheap checks passed; this review was source-only and did not run capture or tests.

## Resolved Findings

### CR-01: RESOLVED — Finalizer can publish outside the evidence directory through a symlinked parent

**File:** `tests/browser/api7-headless-readiness.mjs:92-114,1206-1264,1275-1279`; `tests/browser/api7-headless-readiness.test.mjs:179-194`  
**Disposition:** `assertUiCaptureReportPathSafe` now checks every parent component, requires the evidence directory to be its exact real path, and is called before finalizer reads, before each publication write, before report replacement, and before verification reads. A scratch symlink regression rejects a symlinked evidence parent. No live path mutation or capture was performed during this re-review.

### WR-01: RESOLVED — Finalizer does not require the report to identify the requested failed run

**File:** `tests/browser/api7-headless-readiness.mjs:132-135`; `tests/browser/api7-headless-readiness.test.mjs:153-175`  
**Disposition:** Finalization now requires the requested run ID to be non-empty and exactly match the report, plus `first_stage.status === "failed"`. Tests cover missing ID and non-failed publication status.

### WR-03: RESOLVED — Missing or mismatched source bundle exits without the planned unavailable-stage report

**File:** `tests/browser/api7-headless-readiness.mjs:374-383,596-604,674-684`; `tests/browser/api7-headless-readiness.test.mjs:255-262`  
**Disposition:** The capture mode now creates a truthful `not-run` setup report when bundle validation fails, after validating the exact safe output destination. The report leaves source identity unavailable and does not claim capture success; a contract test checks this shape.

### WR-04: RESOLVED — PNG validator accepts a truncated IHDR-only file

**File:** `tests/browser/api7-headless-readiness.mjs:162-215`; `tests/browser/api7-headless-readiness.test.mjs:19-54,143-150`  
**Disposition:** The parser now validates chunk lengths and CRCs, inflates the image payload with a bound, and requires IDAT/IEND. Tests use a valid PNG fixture and reject both a 24-byte truncation and corrupted CRC. This resolves the previously reported false acceptance.

## Warnings

### WR-02: RESOLVED — Capture report can omit narrow-overflow measurements and still validate

**File:** `tests/browser/api7-headless-readiness.mjs:594-600`; `tests/browser/api7-headless-readiness.test.mjs:225-235`  
**Disposition:** Schema v2 fails validation if the 320px screenshot is missing `horizontal_scroll_client_width`, validates the `scrollWidth <= clientWidth` relation, and has regression coverage for both overflow and a missing width. Schema v1 is explicitly retained for legacy evidence compatibility. The existing 11-06 report is v1 and has no recorded `clientWidth`; its original test against `window.innerWidth` does not prove the stricter overflow condition. Preserve that historical evidence limit and require v2 for future captures.

---

_Reviewed: 2026-11-22T02:12:00Z_  
_Reviewer: the agent (gsd-code-reviewer)_  
_Depth: standard_
