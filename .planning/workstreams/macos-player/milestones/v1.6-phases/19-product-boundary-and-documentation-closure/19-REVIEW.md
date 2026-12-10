---
phase: 19-product-boundary-and-documentation-closure
reviewed: 2026-12-10T22:46:59Z
depth: standard
files_reviewed: 3
files_reviewed_list:
  - docs/native-macos-host.md
  - scripts/check-macos-player.sh
  - tests/installed-macos-host/check-product-boundary.py
findings:
  critical: 1
  warning: 2
  info: 2
  total: 5
  necessity: 1
status: issues_found
---

# Phase 19: Code Review Report

**Reviewed:** 2026-12-10T22:46:59Z
**Depth:** standard
**Files Reviewed:** 3
**Status:** issues_found

## Summary

Reviewed the Phase 19 change set: the four new support-control requirements and
compiled action-path assertions, crash-handler rejection, the `startDiagnosticsCapture`
launch-idle proof, four new calibration mutations (19 total), the canonical
`shipped_support_boundary` marker, and the new local-only/excluded-surface
documentation with section-scoped pins.

The implementation matches the plan and the four support controls in the actual
product source (`src/macos-host/LFHostApplication.m`) do satisfy every new
`require_call` assertion, so this change set will build. I also confirmed the
otool label format assumed by `method_disassembly` (including the trailing `]:`
for no-argument selectors such as `startHost` and `stopDiagnosticsByUser`) and
that `require_launch_idle` correctly rejects capture-in-launch, a second capture
reference, and a capture reference outside `toggleDiagnostics:`.

The material defect is in the crash-handler guard: it does not detect the
imported-symbol form of one of its own markers. Two calibration/coverage gaps
weaken the new guarantees. No source files were modified.

## Critical Issues

### CR-01: Crash-handler check misses imported symbols — `NSSetUncaughtExceptionHandler` is not detected

**File:** `tests/installed-macos-host/check-product-boundary.py:245-253` (call site `:555`)
**Category:** security
**Issue:** `require_absent_crash_handler` receives only the `strings -a` output and
the `otool -L` load-path text. `/usr/bin/strings` on a Mach-O file iterates
*sections* and does not emit names from the `__LINKEDIT` symbol table, so an
imported C function appears only in `nm -u` output. The same function already
collects `symbols_result.stdout` (`:545-553`) and passes it to
`require_absent_capture_network` — but not to the crash-handler check. I
reproduced this on this macOS host: a program that calls
`NSSetUncaughtExceptionHandler` yields `nm -u` → `_NSSetUncaughtExceptionHandler`,
`otool -L` → no match, and `/usr/bin/strings -a` → 0 matches (raw bytes do
contain the name; `/usr/bin/strings - <file` finds it, but the checker uses the
file-argument form). Therefore a product that installs a custom uncaught-exception
handler would pass `inspect_bundle` even though `NSSetUncaughtExceptionHandler` is
explicitly listed in `CRASH_HANDLER_MARKERS` (`:90-97`). This makes the
documented guarantee "The product binary must ... link no ... crash-handler
surface" (`docs/native-macos-host.md:546`) and "There is no crash handler"
(`docs/native-macos-host.md:439`) unverifiable for the most direct way to add one.
The calibration at `:802-806` masks the gap because it only exercises the
string-marker path with `b"Crashpad"`.
**Fix:** Include the imported-symbol table in the check:
```python
def require_absent_crash_handler(binary_strings, linked_text, symbols_text=""):
    strings = (binary_strings.decode("utf-8", errors="replace")
               if isinstance(binary_strings, (bytes, bytearray))
               else binary_strings)
    for marker in CRASH_HANDLER_MARKERS:
        require(marker not in strings
                and marker not in linked_text
                and marker not in symbols_text,
                "binary-crash-handler",
                f"product contains a crash-handler marker: {marker}")
```
and pass the already-collected symbols: `require_absent_crash_handler(binary_strings,
linked.stdout, symbols_result.stdout)`. Add a calibration that feeds
`b"_NSSetUncaughtExceptionHandler"` through the symbols argument so the branch is
proven.

## Warnings

### WR-01: Launch-idle proof only covers two lifecycle methods; a capture started from another launch-time callback would pass

**File:** `tests/installed-macos-host/check-product-boundary.py:256-272`
**Issue:** `require_launch_idle` forbids `_objc_msgSend$toggleDiagnostics:` in
`applicationDidFinishLaunching:` and `startHost` only. The whole-binary
`total == 1` count only guards the *direct* `startDiagnosticsCapture` call, which
still resides once inside `toggleDiagnostics:`. So `applicationDidBecomeActive:` —
or any other callback that fires during an ordinary launch — could call
`toggleDiagnostics:`, start a capture at launch, and still satisfy
`total == 1` and `toggle.count(capture_symbol) == 1`. The docs assert the stronger
claim "It must reference `startDiagnosticsCapture` only from the user's
`toggleDiagnostics:` action, so an ordinary launch starts no capture"
(`docs/native-macos-host.md:547-548`). Additionally, `body = method_disassembly(...)
or ""` treats a *missing* launch method as idle, so renaming `startHost` silently
removes that half of the protection instead of failing closed.
**Fix:** Count `_objc_msgSend$toggleDiagnostics:` references in the whole
disassembly and require they occur only in menu construction / `validateMenuItem:`,
or explicitly require an empty body for every launch/lifecycle method
(`applicationDidFinishLaunching:`, `applicationWillFinishLaunching:`,
`applicationDidBecomeActive:`, `startHost`). Replace `or ""` with
`require(body is not None, "binary-launch-capture", f"{method} is missing")`.

### WR-02: New calibration mutations do not exercise the new compiled action-path assertions

**File:** `tests/installed-macos-host/check-product-boundary.py:331-348` (calibrations `:792-818`)
**Issue:** The four new mutations are: strip `Copy Support Report` copy
(`binary-diagnostics-copy`), strip `copySupportReport:` selector
(`binary-diagnostics-selector`), a string crash marker (`binary-crash-handler`),
and capture-in-`applicationDidFinishLaunching:`. None of them exercises the new
`support_controls` loop (`require_call(body, "performSupportReportCopy")`,
`"presentSavePanel"`, `"deleteAllBundlesUnderRootURL:"`,
`"revealDiagnosticsBundleURL:"`, and `disarmDeleteAll`). The "stripped selector"
mutation trips `binary_contains` in `REQUIRED_DIAGNOSTICS_SELECTORS`, not the
`method_disassembly`/`require_call` path. If that path regressed (e.g., method
boundary slicing or the `_objc_msgSend$` token format changed under a different
`otool`), the four action-path assertions could pass vacuously and no calibration
would fail. This is the same class of gap the phase set out to close for the other
checks.
**Fix:** Add at least one calibration that mutates a disassembly so a support
control body no longer contains its required call, and run it through
`method_disassembly`/`require_call` expecting `binary-diagnostics-method` (a
synthetic disassembly string is sufficient). Add a symbol-table mutation for
CR-01 as well.

## Info

### IN-01: Documentation repeats the local-only privacy guarantees in adjacent paragraphs

**File:** `docs/native-macos-host.md:431-441`
**Issue:** The pre-existing paragraph (`:431-434`: "no screen capture, no system
screen-recording permission, no upload, no network listener, and no background
capture after the session ends") is immediately followed by the new paragraph
(`:436-441`: "no upload path, no network listener or server ... no screen capture,
no system screen-recording permission, and no WindowServer recording"). Four
guarantees are stated twice. The new section-scoped pins (`scripts/check-macos-player.sh:234-253`)
rely on the second copy, so this is not a pin failure, but the duplication invites
future drift where one copy is updated and the other is not.
**Fix:** Either fold the two paragraphs into one canonical statement that the pins
target, or add a short lead-in making clear the second paragraph is the normative
local-only contract.

### IN-02: Necessity — `require_absent_crash_handler` `str` branch is never instantiated

**File:** `tests/installed-macos-host/check-product-boundary.py:245-249`
**Category:** necessity
**Issue:** Subtype: generality without instantiation. The function accepts
`bytes | str` and branches on `isinstance(binary_strings, (bytes, bytearray))`,
but every caller passes `bytes`: the product path (`:555`) passes
`strings_result.stdout`, and the calibration (`:805`) passes `b"Crashpad"`.
`check-product-archive.py` only reaches it through `PRODUCT_BOUNDARY.inspect_bundle`,
which also passes bytes. The `str` path is never exercised.
**Fix:** Either drop the `str` branch (accept `bytes` only) or keep it and add a
comment stating where a `str` caller is expected; do not remove it purely for
count reduction without confirming no future caller needs it.

---

_Reviewed: 2026-12-10T22:46:59Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
