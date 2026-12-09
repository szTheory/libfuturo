---
phase: 05-a78-and-dmg-in-one-macos-player
plan: "07"
subsystem: macos-host
tags: [appkit, lifecycle, audio, native-tests]
requires:
  - phase: 05-a78-and-dmg-in-one-macos-player
    provides: Shared app host, serialized session owner, and installed native lifecycle harness from plan 05-06
provides:
  - AppKit close and quit join teardown of a session retiring during replacement
  - Deterministic installed-host replacement-close and replacement-quit coverage
affects: [phase-05-security-reaudit, phase-05-verification-refresh]
actuals:
  tokens: 7200
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns: [retiring-session ownership, coalesced stop completion, barrier-driven AppKit lifecycle tests]
key-files:
  created: [.planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-07-SUMMARY.md]
  modified: [src/macos-host/LFHostApplication.m, tests/installed-macos-host/run-native-lifecycle.sh, tests/installed-macos-host/CMakeLists.txt]
key-decisions:
  - "Keep the retiring session strongly owned by LFHostApplication until its stop callback has completed, and let close/quit coalesce onto that stop."
  - "Use the existing owner barrier and AppKit sentinel for both replacement subcases; pass the generated DMG fixture only when the dual-profile test target provides it."
patterns-established:
  - "Replacement clears the active slot only after retaining the prior owner in a dedicated retiring slot."
  - "Lifecycle tests release the held owner only after a bounded common-mode AppKit sentinel proves close or termination is pending."
requirements-completed: [HOST-07, HOST-09, REG-02]
coverage:
  - id: D1
    description: "Window close waits for a replacement's retiring session to finish ordered teardown."
    requirement: HOST-09
    verification:
      - kind: integration
        ref: "native_lifecycle CTest, replacement-close subcase; build/macos-player/05-07-native-lifecycle-current.log"
        status: pass
    human_judgment: false
  - id: D2
    description: "App-menu quit waits for the same retiring owner and replies to AppKit once."
    requirement: REG-02
    verification:
      - kind: integration
        ref: "native_lifecycle CTest, replacement-quit subcase (DMG to A78 in dual-profile configuration); build/macos-player/05-07-native-lifecycle-current.log"
        status: pass
    human_judgment: false
  - id: D3
    description: "The signed fixture-free product retains the production lifecycle boundary without test controls."
    requirement: HOST-07
    verification:
      - kind: integration
        ref: "product_bundle_boundary CTest; build/macos-player/05-07-product-boundary.log"
        status: pass
    human_judgment: false
duration: "continued execution; exact start time not captured"
completed: 2026-11-20
status: complete
---

# Phase 05 Plan 07: A78 and DMG in One macOS Player Summary

**Window close and app-menu quit now join the retiring session's serialized teardown during content replacement.**

## Accomplishments

- Retained the previous `LFHostSession` in a strong app-owned retirement slot before clearing the active session. Window close and quit now join the already-running stop, and the replacement start remains guarded against late callbacks.
- Added deterministic replacement-close and replacement-quit cases using the existing owner barrier. They verify held-input clearing, quiescent audio, one core destruction and buffer release, no replacement session load, and AppKit completion only after owner drain.
- Wired the optional generated DMG fixture into `native_lifecycle` for the dual-profile target while preserving the script's two-argument route for configurations without that fixture.
- Reused existing full-screen evidence. The user confirmed that both A78 and DMG full-screen transitions worked; neither journey was rerun.

## Verification

- **RED:** Before the production ownership change, replacement-close demonstrated the gap: while the retiring owner was held, app completion and window-close/termination callbacks ran before owner destruction and buffer release. Evidence: `build/macos-player/05-07-red-native-lifecycle.log`.
- **GREEN:** `native_lifecycle` passed after the implementation and final targeted rebuild: `1/1` test passed. This run includes the replacement-close and replacement-quit cases. Evidence: `build/macos-player/05-07-native-lifecycle-current.log`.
- **Product boundary:** `product_bundle_boundary` passed: `1/1` test. Evidence: `build/macos-player/05-07-product-boundary.log`.
- **Build and script syntax:** `cmake --build build/macos-player --target installed_macos_host --parallel 2` and `sh -n tests/installed-macos-host/run-native-lifecycle.sh` passed.
- Full-screen transitions were not rerun, in accordance with the existing accepted evidence and user confirmation.

## Files Created/Modified

- `src/macos-host/LFHostApplication.m` — holds and joins a retiring session across replacement and shutdown.
- `tests/installed-macos-host/run-native-lifecycle.sh` — runs isolated replacement-close and replacement-quit cases with optional DMG-to-A78 input.
- `tests/installed-macos-host/CMakeLists.txt` — passes the dual-profile DMG fixture and requires both new result markers.
- `.planning/workstreams/macos-player/phases/05-a78-and-dmg-in-one-macos-player/05-07-SUMMARY.md` — records the plan result.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking issue] Kept the replacement test helper out of the product build.**
- **Found during:** Task 2, signed product build.
- **Issue:** A test-only replacement helper call was visible to the fixture-free production compilation path.
- **Fix:** Guarded the call with `LF_MACOS_HOST_TESTING`.
- **Files modified:** `src/macos-host/LFHostApplication.m`.
- **Verification:** Signed target build and `product_bundle_boundary` passed.
- **Committed in:** Not committed; parent requested no Git writes in this shared worktree.

**2. [Rule 3 - Blocking issue] Avoided configuring a second audio factory for the manual replacement-test output.**
- **Found during:** Task 1, focused native lifecycle run.
- **Issue:** The dual-profile test factory attempted audio setup after the replacement case had already supplied its manual output, setting the test failure flag.
- **Fix:** Configure the factory only when audio is enabled and no output was supplied.
- **Files modified:** `src/macos-host/LFHostApplication.m`.
- **Verification:** Final `native_lifecycle` CTest passed.
- **Committed in:** Not committed; parent requested no Git writes in this shared worktree.

**Total deviations:** 2 auto-fixed blocking issues. Both were directly exposed by the plan's focused build and test route; scope stayed within the three owned files.

## Issues Encountered

The first post-fix native runs exposed the test audio setup collision described above. After correcting it, the targeted lifecycle run passed. The initial regression result remains preserved as the red baseline.

## Metrics and Handoff

- **Tasks:** 2 completed.
- **Files changed for this plan:** 3 implementation/test files, plus this summary.
- **Commits:** 0. The parent explicitly reserved Git operations and shared state/roadmap reconciliation.
- **Token actual:** 7,200 is an estimate of this plan's added changes. The shared checkout contains uncommitted work from earlier plans, so the full file diff cannot isolate this plan's character count.
- **Remaining Phase 5 work:** Run the planned security re-audit and refresh verification coverage after plan 05-08.
- **Next actor:** Parent executor reconciles shared state and dispatches plan 05-08 serially.

## Self-Check: PASSED

- Summary exists at the required path.
- The three owned source/test files exist.
- Final `native_lifecycle`, product boundary, targeted build, and shell syntax checks passed.
- No commits or shared `STATE.md` / `ROADMAP.md` edits were made, per the parent assignment.

---
*Phase: 05-a78-and-dmg-in-one-macos-player*
*Completed: 2026-11-20*
