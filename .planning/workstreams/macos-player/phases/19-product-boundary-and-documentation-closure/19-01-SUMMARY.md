---
phase: 19-product-boundary-and-documentation-closure
plan: 01
subsystem: macos-host-diagnostics
tags: [appkit, diagnostics, product-boundary, static-verification, documentation, calibration]

requires:
  - phase: 18-save-retention-and-verification
    provides: Plan 18-03 delete-all surface, 27-journey canonical route, and product-boundary checker
provides:
  - Product-boundary proof of the four support-report controls, their compiled action paths, and disarm behavior
  - Crash-handler absence and launch-idle (single toggleDiagnostics: capture reference) assertions with four new calibration mutations
  - Local-only, user-triggered, bounded, redacted contract and every excluded surface in the user and maintainer docs
  - Section-scoped Local diagnostics and Development status and limits docs pins
  - shipped_support_boundary marker in the canonical experimental NES gate
affects: [phase-20-or-next-milestone]

actuals:
  tokens: 3285
  tasks: 3
  commits: 3
plan_head_before: be37002a4e7dbfb8fe706d269185f4002c0ff414
plan_head_after: ae8953bb5484e8855aa6f102140882c647830b4b

tech-stack:
  added: []
  patterns:
    - "Static product-boundary evidence: required copy, selectors, compiled call paths, and launch idleness asserted on the signed binary"
    - "Calibration mutations prove each new assertion rejects its deliberate recontamination in the right category"
    - "Section-scoped docs pins lock the contract in its owning section so a whole-file match cannot hide a weakened paragraph"

key-files:
  created: []
  modified:
    - tests/installed-macos-host/check-product-boundary.py
    - scripts/check-macos-player.sh
    - docs/native-macos-host.md

key-decisions:
  - "Pin the excluded-surface facts with unique phrases (for example 'no screen capture, no system screen-recording permission') so a pre-existing line cannot satisfy a new pin"
  - "Prove launch idleness by requiring exactly one _objc_msgSend$startDiagnosticsCapture reference, inside toggleDiagnostics:, and none in applicationDidFinishLaunching: or startHost"
  - "Add exactly four calibration mutations (missing support copy, stripped support selector, reintroduced crash handler, launch-time capture) for 19 total; the code-review fix adds a symbol-table, a toggle-from-launch, and a stripped-action calibration for 22"

patterns-established:
  - "A crash-handler marker is rejected in linked framework text, binary strings, and the imported-symbol table"
  - "The non-controls boundary marker names controls, exclusions, and launch-capture fields the canonical script greps exactly"

requirements-completed: [VER-02]

coverage:
  - id: D1
    description: "The product-boundary checker proves the four support controls and their exact copy, and each compiled body calls its real product path and disarms delete"
    requirement: VER-02
    verification:
      - kind: integration
        ref: "python3 tests/installed-macos-host/check-product-boundary.py --profile nes-experimental --bundle build/macos-player-product-only-nes/libfuturo_player.app --compile-commands build/macos-player-product-only-nes/compile_commands.json --product-only --controls --supervisor build/macos-player-nes/product_app_supervisor --product-executable build/macos-player-product-only-nes/libfuturo_player.app/Contents/MacOS/libfuturo_player"
        status: pass
      - kind: integration
        ref: "ctest --test-dir build/macos-player-nes -R '^(product_documentation|product_launch_smoke|product_bundle_boundary|product_bundle_boundary_controls)$'"
        status: pass
    human_judgment: false
  - id: D2
    description: "The checker rejects every crash-handler marker and proves startDiagnosticsCapture is reachable only from toggleDiagnostics:, calibrating both with synthetic recontamination"
    requirement: VER-02
    verification:
      - kind: integration
        ref: "check-product-boundary.py --controls (mutations=22 arguments=7 cleanup=confirmed result=pass)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The user guide and maintainer notes state the local-only, bounded, redacted contract, the 10-bundle limit, and every excluded surface, pinned by section-scoped docs checks"
    requirement: VER-02
    verification:
      - kind: docs
        ref: "./scripts/check-macos-player.sh --docs"
        status: pass
    human_judgment: false
  - id: D4
    description: "The canonical experimental NES gate passes from the delivered source and the signed product-only bundle launches to its picker and terminates cleanly"
    requirement: VER-02
    verification:
      - kind: build
        ref: "LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-10
status: complete
---

# Phase 19 Plan 01: Product Boundary and Documentation Closure Summary

**The shipped saved-build boundary now proves the four support-report controls, rejects crash-handler and launch-time capture surfaces, and the user and maintainer docs state and pin the local-only contract on the exact delivered source.**

## Performance

- **Duration:** not measured (per-task durations were not captured this run)
- **Completed:** 2026-12-10
- **Tasks:** 3
- **Files modified:** 3

## Accomplishments

- `check-product-boundary.py` now requires `Inspect Incomplete Diagnostics`, `Copy Support Report`, `Save Support Report`, and `Delete All Local Diagnostics` and their selectors, and asserts each compiled body calls its real path (`revealDiagnosticsBundleURL:`, `performSupportReportCopy`, `presentSavePanel`, `deleteAllBundlesUnderRootURL:`) plus `disarmDeleteAll`.
- `CRASH_HANDLER_MARKERS` plus `require_absent_crash_handler` reject Crashpad, Breakpad, PLCrashReporter, Sentry, NSExceptionHandler, and NSSetUncaughtExceptionHandler in linked text, binary strings, or the imported-symbol table.
- `require_launch_idle` requires exactly one `_objc_msgSend$startDiagnosticsCapture` reference, inside `toggleDiagnostics:`, none in `applicationDidFinishLaunching:` or `startHost` (both must exist), and none in any implemented lifecycle callback; every compiled `toggleDiagnostics:` send is rejected.
- Four new calibration mutations (missing support copy, stripped support selector, reintroduced crash handler, launch-time capture) raise the controls run to 19 mutations; the code-review fix adds three (imported crash-handler symbol, toggle-from-launch, stripped action path) for 22; the non-controls marker now reports `controls=copy,save,delete,inspect exclusions=upload,network,capture,crash-handler launch-capture=idle`.
- `docs/native-macos-host.md` gains an explicit excluded-surface paragraph in Local diagnostics and a static shipped-boundary paragraph in Development status and limits, pinned by `require_local_diagnostics_text` and the new `require_status_limits_text`.
- The canonical `build_experimental_nes_player` emits `shipped_support_boundary: ... result=pass` after the product-only controls and before CTest.

## Task Commits

1. **Task 1: Prove the shipped support controls, excluded surfaces, and launch idleness** - `0c9f4ce` (test)
2. **Task 2: Document the local-only contract and pin every excluded surface** - `4d1c93c` (docs)
3. **Task 3: Run the canonical closure gate on the delivered source** - `ae8953b` (test)

## Files Created/Modified

- `tests/installed-macos-host/check-product-boundary.py` - four required controls/selectors, compiled-path assertions, crash-handler absence, launch-idle, four calibration mutations, extended marker
- `scripts/check-macos-player.sh` - `require_status_limits_text`, extended Local diagnostics pins, status-limits pins, updated boundary marker grep, `shipped_support_boundary` marker
- `docs/native-macos-host.md` - excluded-surface paragraph and shipped-boundary paragraph

## Decisions Made

- Chose unique, single-line pinned phrases (for example "no screen capture, no system screen-recording permission") so an earlier privacy sentence cannot satisfy a new pin.
- Put the crash-handler check beside `require_absent_capture_network` and run it on both binary strings and linked framework text.
- Proved launch idleness statically from the disassembly rather than by enumerating another process's menu at runtime.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Reformatted the prose so multi-word pins sit on one line**
- **Found during:** Task 2
- **Issue:** The first drafts wrapped phrases such as "no crash handler" and "Starting the app does not start a capture" across newlines; `grep -Fq` on the section string cannot match a space against a newline, so the pins would fail.
- **Fix:** Broke the Local diagnostics and Development status paragraphs at deliberate line boundaries so each pinned phrase is contiguous.
- **Files modified:** `docs/native-macos-host.md`
- **Commit:** `4d1c93c`

### Process deviations

**2. [Process] Plan ledger created after Task 1 commit**
- **Found during:** Commit preparation
- **Issue:** The plan head-before ledger was recorded after the first task commit had already landed.
- **Fix:** Set the ledger base to the pre-plan HEAD `be37002` read from the commit graph, so the measured commit count is still accurate.
- **Impact:** No behavior or scope change; measurement is correct.

## Issues Encountered

None. The focused CTest selection passed 4/4 and the canonical build passed 44/44 tests, with `native_diagnostics` running 27/27 journeys in 41.86 s.

## Canonical verification

- `python3 -m py_compile tests/installed-macos-host/check-product-boundary.py` — pass.
- Direct controls run — `product_bundle_boundary_controls: profile=nes-experimental identity=org.libfuturo.player mutations=22 arguments=7 cleanup=confirmed result=pass`.
- Non-controls marker — `product_bundle_boundary: ... controls=copy,save,delete,inspect exclusions=upload,network,capture,crash-handler launch-capture=idle compile-boundary=pass result=pass`.
- `./scripts/check-macos-player.sh --docs` — `product_documentation: result=pass`.
- `ctest --test-dir build/macos-player-nes --no-tests=error -R '^(product_documentation|product_launch_smoke|product_bundle_boundary|product_bundle_boundary_controls)$'` — 4/4 passed.
- `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build` — exit 0, 44/44 tests, `shipped_support_boundary` and `macos_player_experimental_nes` markers present. The script's internal greps cover the product_bundle_boundary, supervisor, and controls scratch markers.

## Residual limit

The launch smoke proves process identity, picker visibility, and clean termination on the exact signed bundle. Control presence and launch idleness are proven statically on that same binary rather than by enumerating another process's menu at runtime. That is the accepted static-evidence pattern from the phase context.

## Known Stubs

None.

## Threat Flags

None — no new network, auth, or trust-boundary surface; this plan only tightens static assertions and documentation.

---
*Phase: 19-product-boundary-and-documentation-closure*
*Completed: 2026-12-10*

## Self-Check: PASSED

- Modified files exist: `tests/installed-macos-host/check-product-boundary.py`, `scripts/check-macos-player.sh`, `docs/native-macos-host.md`
- Commits exist on HEAD: `0c9f4ce`, `4d1c93c`, `ae8953b`
