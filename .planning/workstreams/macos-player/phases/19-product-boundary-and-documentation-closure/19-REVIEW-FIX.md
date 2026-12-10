---
phase: 19-product-boundary-and-documentation-closure
fixed_at: 2026-12-10T22:51:57Z
review_path: .planning/workstreams/macos-player/phases/19-product-boundary-and-documentation-closure/19-REVIEW.md
iteration: 1
findings_in_scope: 3
fixed: 3
skipped: 0
status: all_fixed
---

# Phase 19: Code Review Fix Report

**Fixed at:** 2026-12-10T22:51:57Z
**Source review:** `.planning/workstreams/macos-player/phases/19-product-boundary-and-documentation-closure/19-REVIEW.md`
**Iteration:** 1

**Summary:**
- Findings in scope: 3 (1 critical, 2 warning)
- Fixed: 3
- Skipped: 0

Verification ran in the main checkout (`workflow.use_worktrees=false`).

## Fixed Issues

### CR-01: Crash-handler check misses imported symbols

**Files modified:** `tests/installed-macos-host/check-product-boundary.py`
**Commit:** `a705f35`
**Applied fix:** `require_absent_crash_handler` now accepts the `nm -u` imported-symbol text and rejects every `CRASH_HANDLER_MARKERS` entry against it in addition to `strings -a` and `otool -L` output. The call site passes the already-collected `symbols_result.stdout`. Added a synthetic symbol-table calibration (`_NSSetUncaughtExceptionHandler`) expecting `binary-crash-handler`.

### WR-01: Launch-idle proof only covers two lifecycle methods

**Files modified:** `tests/installed-macos-host/check-product-boundary.py`
**Commit:** `952e717`
**Applied fix:** `require_launch_idle` now fails closed when `applicationDidFinishLaunching:` or `startHost` is absent (no more `or ""`), checks `applicationWillFinishLaunching:` and `applicationDidBecomeActive:` when a build implements them, requires a compiled `toggleDiagnostics:` body, and rejects every compiled `_objc_msgSend$toggleDiagnostics:` call so a capture cannot start from any launch/lifecycle callback. Added a toggle-from-launch calibration.

### WR-02: New calibration mutations do not exercise the compiled action-path assertions

**Files modified:** `tests/installed-macos-host/check-product-boundary.py`
**Commit:** `45c6c5f`
**Applied fix:** Added a synthetic disassembly whose `copySupportReport:` body lacks `performSupportReportCopy`, run through `method_disassembly`/`require_call` and expected to fail as `binary-diagnostics-method`.

### Plan and documentation markers

**Files modified:** `19-01-PLAN.md`, `19-01-SUMMARY.md`, `19-VALIDATION.md`, `19-SECURITY.md`
**Commit:** `8591311`
**Applied fix:** Updated the expected controls count from 19 to 22 (the three added calibrations) and described the hardened crash-handler and launch-idle checks.

## Out-of-scope findings

- **IN-01** (duplicated local-only paragraphs) and **IN-02** (unused `str` branch) were not in scope for `fix_scope: critical_warning` and remain in REVIEW.md. IN-01 was intentionally left alone because the section-scoped pins rely on the second paragraph.

## Verification

- `python3 -m py_compile tests/installed-macos-host/check-product-boundary.py` — pass.
- `./scripts/check-macos-player.sh --docs` — `product_documentation: result=pass`.
- Direct controls run — `product_bundle_boundary_controls: profile=nes-experimental identity=org.libfuturo.player mutations=22 arguments=7 cleanup=confirmed result=pass`.
- `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(product_documentation|product_launch_smoke|product_bundle_boundary|product_bundle_boundary_controls)$' --output-on-failure` — 4/4 passed.

---

_Fixed: 2026-12-10T22:51:57Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
