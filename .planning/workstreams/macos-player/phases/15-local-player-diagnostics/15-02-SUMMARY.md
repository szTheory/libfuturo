---
phase: 15-local-player-diagnostics
plan: "02"
subsystem: native-macos-host
tags: [objc, appkit, diagnostics, accessibility, testing, cmake]

requires:
  - phase: 15-local-player-diagnostics
    plan: "01"
    provides: bounded LFHostDiagnostics writer, LFHostSession diagnostics observer seam, retained content digest
  - phase: 15-local-player-diagnostics
    plan: "03"
    provides: diagnostics bundle verifier and contract tests
provides:
  - Game-menu Start/Stop Diagnostics toggle, footer recording segment and reserved width, exact approved alerts and announcements
  - Finder reveal and finalize-on-open/quit hooks with a clean-quit complete bundle
  - deterministic core/app frame pairs captured from the presented frame
  - --test-diagnostics journeys for success, limit, write-failure, interrupt, start-failure, quit-finalize, and open-while-recording
  - supervised native_diagnostics CTest
affects: [15-04]

tech-stack:
  added: []
  patterns:
    - "Diagnostics UI state derives from one active-writer flag; the observer is installed only at capture start and nil otherwise."
    - "Frame pairs are written from the presented frame so core and app identities always match despite main-queue invalidation coalescing."
    - "Test-only injectors and read hooks live behind LF_MACOS_HOST_TESTING; product behavior is gated only by LF_HOST_DIAGNOSTICS."

key-files:
  created: []
  modified:
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/run-native-diagnostics.sh
    - tests/installed-macos-host/CMakeLists.txt

key-decisions:
  - "Write the core/app frame pair from the presentation handler's presented frame rather than from separate observer/presentation callbacks."
  - "Clamp the bounded logical raster scale when the recording-widened window exceeds the 1024 px cap, keeping the pair available."
  - "Wait for the dispatched limit/write-failure finalize before asserting test outcomes to avoid a main-queue ordering race."

patterns-established:
  - "A test journey waits on finalize completion (writer released) before reading manifest and announcement state."

requirements-completed: [DIAG-01, DIAG-02]

actuals:
  tokens: 20481
  tasks: 2
  commits: 2

coverage:
  - id: D1
    description: "Game > Start/Stop Diagnostics toggle, footer recording segment with reserved width, exact start/write/reveal alerts with Dismiss Error, announcements, Finder reveal, and finalize on open-new-content and quit."
    requirement: DIAG-01
    verification:
      - kind: integration
        ref: "cmake --build build/macos-player-nes --target installed_macos_host libfuturo_player --parallel 2"
        status: pass
      - kind: integration
        ref: "ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure (success/quit/open modes)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Supervised native journeys prove success, limit, write-failure, interrupt, start-failure, quit-finalize, and open-while-recording outcomes, and every produced bundle is accepted by the Phase 15 verifier."
    requirement: DIAG-02
    verification:
      - kind: integration
        ref: "ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure"
        status: pass
    human_judgment: false

duration: not-measured (interrupted run resumed)
completed: 2026-12-09
status: complete
plan_head_before: 38ef835
plan_head_after: a5bd0f7
---

# Phase 15 Plan 02: Local Player Diagnostics UI and Native Journeys Summary

**Opt-in Game-menu diagnostics with a footer recording indicator, exact approved alerts and announcements, finalize-on-open/quit, deterministic core/app frame pairs, and a seven-journey supervised native CTest that the Phase 15 verifier accepts.**

## Performance

- **Duration:** not-measured; the plan was interrupted by a provider rate limit and resumed from WIP commit `d508a81`.
- **Tasks:** 2/2
- **Files modified:** 3
- **Measured commits:** 2 (`38ef835..a5bd0f7`), plus the recovered WIP checkpoint `d508a81`.

## Accomplishments

- Finished the Game menu toggle (`Start Diagnostics` / `Stop Diagnostics`) after `Pause`, disabled until the session is operable, with the footer `● Diagnostics: Recording` segment, reserved width, and battery-warning preservation.
- Implemented the exact 15-UI-SPEC copy for start, write, and reveal failures with a single `Dismiss Error` button; failures name only the app-owned diagnostics folder.
- Wired Finder reveal and synchronous finalize on user stop, bound reached, open-new-content, and quit; a clean quit never leaves `INCOMPLETE`.
- Installed the diagnostics observer only while recording; ordinary playback leaves it nil, so no diagnostics work or allocation occurs.
- Captured core/app frame pairs from the presented frame on the 1/2/3 checkpoint cadence, and clamped the bounded raster so the recording-widened window still fits the 1024 px cap.
- Added `--test-diagnostics` modes and a supervisor-driven `native_diagnostics` CTest that verifies menu/footer/announcement transitions, bundle shapes, verifier acceptance, and stable post-finalize events.

## Task Commits

1. **Task 1: Wire the control surface and native capture** - `6cb4f36` (feat)
2. **Task 2: Add the supervised native diagnostics CTest** - `a5bd0f7` (test)

**Recovery checkpoint:** `d508a81` (wip: preserve interrupted diagnostics UI work, authored before this resumed run).

## Files Created/Modified

- `src/macos-host/LFHostApplication.m` - menu toggle, footer segment and width reservation, alerts/announcements, reveal, lifecycle finalize, paired frame capture, `--test-diagnostics` journeys, test hooks.
- `tests/installed-macos-host/run-native-diagnostics.sh` - seven supervised journeys plus verifier invocation and single pass sentinel.
- `tests/installed-macos-host/CMakeLists.txt` - `native_diagnostics` registration beside `native_nes_playback`.

## Decisions Made

- Frame pairs are written together from the presented frame in `diagnosticsCaptureAppFrameIfNeeded:`. The original split (core in the session observer, app in the presentation handler) lost the app frame whenever the main-queue invalidation coalesced the first frame, producing core-only bundles.
- The bounded logical raster now scales down when the recording-reserved footer makes the window wider than 1024 logical pixels; previously the capture was refused and no app frame existed for any recording session.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] App-rendered frame was lost to invalidation coalescing**
- **Found during:** Task 2 first native run (`frames=1` on every bundle)
- **Issue:** The observer wrote the core frame and then set a pending app checkpoint keyed to that exact frame generation/sequence. When the main queue coalesced the frame, a later frame presented, the identity check failed, and no app frame was ever written.
- **Fix:** Moved both core and app writes into the presentation handler for the presented frame, so a pair always shares one frame identity. Cadence (1 / ≥5 s / ≥10 s, max three pairs) is unchanged.
- **Files modified:** `src/macos-host/LFHostApplication.m`
- **Commit:** `6cb4f36`

**2. [Rule 1 - Bug] Recording footer pushed the window past the 1024 px app-frame cap**
- **Found during:** Manual success-mode run (`production-view: raster=logical-1x pixels=1132x480 refused=dimension-cap`)
- **Issue:** Reserving the recording segment in `maximumAudioFooterWidth` widened the NES window beyond the bounded-raster cap, so the existing production-view capture refused every app frame.
- **Fix:** For `boundedLogicalRaster`, scale the raster down when the largest logical dimension exceeds 1023 px. Windows already within the cap keep scale 1.0, so existing production-view tests are unchanged.
- **Files modified:** `src/macos-host/LFHostApplication.m`
- **Commit:** `6cb4f36`

**3. [Rule 1 - Bug] Test driver read finalize state before the dispatched finalize ran**
- **Found during:** Review of the limit and write-failure drivers
- **Issue:** `diagnosticsDidReachStopReason:` clears the active flag and then dispatches finalize to the main queue. The timer tick could observe inactive state first and assert stale manifest/announcement values.
- **Fix:** The limit and write-failure phases now wait until the writer is released (`_diagnostics == nil`) before asserting, with a bounded failure fallback.
- **Files modified:** `src/macos-host/LFHostApplication.m`
- **Commit:** `6cb4f36`

**4. [Rule 3 - Blocking] Termination wait raced the supervisor's first status write**
- **Found during:** First `native_diagnostics` CTest run, interrupt mode
- **Issue:** `native_smoke_wait_for_app_termination` returns 2 immediately when the freshly truncated status file is still empty, so the interrupt journey failed before the supervisor published `starting`.
- **Fix:** The diagnostics script polls status states itself, tolerating the launch window, and closes the control FIFO only after cleanup has had a chance to stop the app.
- **Files modified:** `tests/installed-macos-host/run-native-diagnostics.sh`
- **Commit:** `a5bd0f7`

**5. [Adjustment] Removed a duplicate interrupt verification**
- **Found during:** CTest output review (eight verifier invocations instead of seven)
- **Issue:** `run_mode interrupt` asserted the bundle and the caller asserted it again.
- **Fix:** The mode now only waits for termination and reaps; the caller performs the single verification.
- **Files modified:** `tests/installed-macos-host/run-native-diagnostics.sh`
- **Commit:** `a5bd0f7`

**Total deviations:** 4 auto-fixed bugs, 1 test-scope adjustment. No behavior outside the plan's declared diagnostics surface.

## Verification Evidence

- `cmake --build build/macos-player-nes --target installed_macos_host libfuturo_player --parallel 2` — pass (`TASK1_EXIT=0`).
- `cmake --build build/macos-player-nes --target installed_macos_host native_smoke_supervisor --parallel 2 && ctest --test-dir build/macos-player-nes -R '^native_diagnostics$' --output-on-failure` — pass, `1/1 Test #35: native_diagnostics ... Passed`, sentinel `native_diagnostics: result=pass` (`TASK2_EXIT=0`). Two consecutive runs passed in 7.5-7.9 s.
- Verifier lines accepted all seven bundles: complete/stopped-at-limit with two frames for success, limit, quit-finalize, and both open-while-recording bundles; incomplete for write-failure and interrupt.
- Regression spot check: `ctest -R '^(native_window_smoke|native_nes_playback|native_nes_interaction)$'` — all three pass.
- Product boundary: `strings` on `libfuturo_player` shows `Start Diagnostics` / `Stop Diagnostics` and no diagnostics `ForTesting` selector. The pre-existing `_batterySaveRootURLForTesting` symbol is unrelated to this plan.

## Known Stubs

None.

## Remaining Limitation

- The app-rendered frame can still be refused for an individual checkpoint when the window is not visible or the view cannot render at that instant (one of eight produced bundles across two runs recorded the core frame only). The core frame and event stream are always retained, and the Phase 15 verifier accepts a complete bundle with a single frame.
- Finder reveal in the success journey assumes Finder is running in the GUI session, matching the 15-UI-SPEC reveal-failure behavior; the observed runs had Finder active.

## Threat Flags

None. No new network, auth, or file-access surface beyond the app-owned diagnostics bundle directory already in the plan's threat model.

---
*Phase: 15-local-player-diagnostics*
*Completed: 2026-12-09*

## Self-Check: PASSED

- All three modified files exist.
- Commits `6cb4f36` and `a5bd0f7` are ancestors of HEAD.
