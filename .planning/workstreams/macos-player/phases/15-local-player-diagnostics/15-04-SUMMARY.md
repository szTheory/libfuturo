---
phase: 15-local-player-diagnostics
plan: "04"
subsystem: native-macos-host
tags: [python, boundary-checker, docs, privacy, diagnostics]

requires:
  - phase: 15-local-player-diagnostics
    plan: "02"
    provides: registered diagnostics controls, native capture, and the installed test target
  - phase: 15-local-player-diagnostics
    plan: "01"
    provides: LFHostDiagnostics writer and LF_HOST_DIAGNOSTICS compile route
provides:
  - Product-boundary assertions for the diagnostics controls, approved copy, selectors, and compile record
  - Negative linkage/symbol assertions against screen-capture and network/socket surfaces
  - Calibration mutations for each new rejection category
  - A Local diagnostics documentation section pinned by the docs gate
affects: []

tech-stack:
  added: []
  patterns:
    - "Objective-C literals are searched as UTF-8 and UTF-16 because a non-ASCII ellipsis forces the bundled reveal-failure string into UTF-16."
    - "Bundle-string calibrations use the raw Mach-O bytes as the override base so every other required literal remains present."

key-files:
  created: []
  modified:
    - tests/installed-macos-host/check-product-boundary.py
    - scripts/check-macos-player.sh
    - docs/native-macos-host.md

key-decisions:
  - "Search raw product bytes for required diagnostics literals, accepting UTF-8 and both UTF-16 byte orders, instead of relying only on `strings` ASCII output."
  - "Calibrate the compile-macro and capture-symbol rejections against the same require/inspect functions the product run uses; keep mutations=14 and arguments=7."

requirements-completed: [DIAG-01, PRIV-01]

actuals:
  tokens: 4456
  tasks: 2
  commits: 2

plan_head_before: ac7da3a
plan_head_after: 636ad76
status: complete
completed: 2026-12-09
---

# Phase 15 Plan 04: Product Diagnostics Boundary and Documentation Summary

**The product-boundary checker now proves the shipped player exposes the diagnostics controls and approved copy, rejects the diagnostics test route, compiles LFHostDiagnostics.m with LF_HOST_DIAGNOSTICS only, and links no screen-capture or network surface; the maintainer guide states the local, bounded, redacted contract and the docs gate pins each fact.**

## Performance

- **Tasks:** 2/2
- **Files modified:** 3
- **Measured commits:** 2 (`ac7da3a..636ad76`).

## Accomplishments

- Added `LFHostDiagnostics.m` to `PRODUCT_SOURCES`, requiring `LF_HOST_DIAGNOSTICS` in the product record and no test define; mirrored the source check through the `installed_macos_host` test target record.
- Added `--test-diagnostics` to `FORBIDDEN_ARGUMENTS` and `diagnostics-test: ` to `FORBIDDEN_WRITER_MARKERS`; left `setDiagnosticsObserver:` and `toggleDiagnostics:` out of `FORBIDDEN_SELECTORS` and reconfirmed the existing forbidden initializer is still absent.
- Added positive checks for `Start Diagnostics`, `Stop Diagnostics`, `Diagnostics: Recording`, `libfuturo/diagnostics`, `Dismiss Error`, `toggleDiagnostics:`, and `setDiagnosticsObserver:`, plus disassembly checks that `toggleDiagnostics:` starts/stops capture, `stopDiagnosticsByUser` finalizes and reveals, and `validateMenuItem:` validates and retitles the diagnostics item.
- Added negative linkage/imported-symbol checks: no `ScreenCaptureKit`/`AVFoundation.framework` linkage, no `CGDisplayStream`/`AVCaptureScreenInput`, and no Network/CFNetwork/NSURLSession/upload/socket/listen/accept/bind symbols.
- Extended calibration with four mutations (missing copy, stripped selector, reintroduced test macro, reintroduced capture symbol); `mutations=14 arguments=7 cleanup=confirmed result=pass`.
- Documented the Local diagnostics contract and added 27 `require_doc_text` entries covering the menu, bundle path, artifacts, bounds, identity, privacy, and INCOMPLETE wording.

## Task Commits

1. **Task 1: Assert the product carries diagnostics and no test hooks or capture/network linkage** - `2052b7f` (test)
2. **Task 2: Document the local, bounded, redacted diagnostics contract and gate it** - `636ad76` (docs)

## Files Created/Modified

- `tests/installed-macos-host/check-product-boundary.py` - diagnostics compile-record, copy, selector, disassembly, linkage/symbol checks and four calibration mutations.
- `scripts/check-macos-player.sh` - `check_docs` entries pinning every Local diagnostics fact.
- `docs/native-macos-host.md` - new `## Local diagnostics` section.

## Decisions Made

- The reveal-failure informative text contains a non-ASCII ellipsis, so Clang stores the contiguous `libfuturo/diagnostics` literal as UTF-16. The checker searches UTF-8, UTF-16LE, and UTF-16BE for required literals; relying on `strings -a` alone would produce a false failure.
- Calibration copies the raw executable bytes as the string-override base. This preserves all other required literals while removing exactly the targeted one, so a failing mutation is attributable to the new check.

## Deviations from Plan

### Adjustments

**1. [Adjustment] Rebuilt the product bundle before verifying**
- **Found during:** Pre-edit inspection
- **Issue:** `build/macos-player-nes/libfuturo_player.app` was 29 seconds older than `LFHostApplication.m`, and its `presentDiagnosticsAlert:` strings were stale.
- **Fix:** Ran `cmake --build build/macos-player-nes --target libfuturo_player installed_macos_host` and `sign_libfuturo_player`; no source change.
- **Files modified:** none
- **Commit:** n/a (build artifact only)

**2. [Adjustment] UTF-16-aware literal matching**
- **Found during:** First product-boundary run (`binary-diagnostics-copy: libfuturo/diagnostics`)
- **Issue:** `strings -a` does not emit the UTF-16 reveal-failure literal, so the contiguous path was reported missing even though it ships.
- **Fix:** Added `binary_contains` (UTF-8/UTF-16LE/UTF-16BE) and pass the raw executable bytes to the literal checks.
- **Files modified:** `tests/installed-macos-host/check-product-boundary.py` (within Task 1)
- **Commit:** `2052b7f`

**Total deviations:** two build/verification adjustments; no product behavior change and no weakened assertion.

## Verification Evidence

Task 1 (`cd build/macos-player-nes && ctest -R '^product_bundle_boundary' --output-on-failure`):

```
1/2 Test #4: product_bundle_boundary ............   Passed    0.24 sec
2/2 Test #5: product_bundle_boundary_controls ...   Passed    0.98 sec

100% tests passed, 0 tests failed out of 2
```

Direct controls marker:

```
product_bundle_boundary_controls: profile=nes-experimental identity=org.libfuturo.player mutations=14 arguments=7 cleanup=confirmed result=pass
```

Task 2 (`./scripts/check-macos-player.sh --docs`):

```
product_documentation: result=pass
```

## Known Stubs

None.

## Threat Flags

None. The new assertions mitigate T-15-08 (no capture/network linkage or symbols) and T-15-09 (clean LF_HOST_DIAGNOSTICS compile record, forbidden test argument and markers, forbidden initializer retained).

## Remaining Limitations

- The `product_bundle_boundary_controls` test depends on `compile_commands.json` containing the product `LFHostDiagnostics.m` record; a configuration that omits compile commands would fail calibration rather than silently skip it.
- The mutation calibration runs against the CTest-configured test build; the product-only `--controls` path is exercised by the package/experimental build scripts, not by `product_bundle_boundary_controls`.
- Documentation bound phrases such as `15 seconds` and `2,048` also appear in the replay section; the added `## Local diagnostics` heading entry ensures the new section itself remains required.

---

*Phase: 15-local-player-diagnostics*
*Completed: 2026-12-09*

## Self-Check: PASSED

- All three modified files exist.
- Commits `2052b7f` and `636ad76` are ancestors of HEAD.
