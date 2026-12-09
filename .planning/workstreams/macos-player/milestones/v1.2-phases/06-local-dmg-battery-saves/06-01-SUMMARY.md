---
phase: 06-local-dmg-battery-saves
plan: 01
subsystem: macos-host
tags: [AppKit, DMG, battery-save, restart, headless-tests]
requires:
  - phase: 05-a78-and-dmg-in-one-macos-player
    provides: [installed dual-profile app, serialized session lifecycle, generated DMG fixture]
provides:
  - Identity-bound local DMG battery save records and serialized import/export lifecycle.
  - Hidden fresh-app-process restart proof using independent guest checkpoints.
affects: [macos-player, phase-06-negative-save-evidence]
actuals:
  tokens: null # Not measured; shared uncommitted edits prevent isolating a reliable diff size.
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns:
    - Validate the complete local save identity and exact media extent before import.
    - Import after load and before guest advancement; export after quiescence and before destroy.
    - Keep app-level restart evidence hidden, backgrounded, and isolated under build output.
key-files:
  created:
    - src/macos-host/LFHostBatterySave.h
    - src/macos-host/LFHostBatterySave.m
    - tests/installed-macos-host/run-native-dmg-save-restart.sh
    - tests/installed-macos-host/run-native-dmg-save-app-restart.sh
    - .planning/workstreams/macos-player/phases/06-local-dmg-battery-saves/06-01-SUMMARY.md
  modified:
    - src/macos-host/LFHostSession.m
    - src/macos-host/LFHostApplication.m
    - src/macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFHostBatterySaveTests.m
    - tests/installed-macos-host/LFHostTests.m
    - tests/installed-macos-host/LFHostSessionTesting.h
    - tests/installed-macos-host/CMakeLists.txt
key-decisions:
  - "Keep battery saves app-private and keyed to the exact selected profile, configuration, cartridge content, and SDK media identity."
  - "Keep writes on the serialized session stop path and use same-directory replacement with readback; do not claim power-loss durability."
  - "Use a hidden app restart for lifecycle proof and a separate headless process journey for failure recovery."
patterns-established:
  - "Session owns save import/export ordering around lf_load, lf_advance, and lf_destroy."
  - "Generated save evidence stays under ignored build or scratch storage and uses independent checkpoint literals."
requirements-completed: [SAVE-07, VERIFY-05]
coverage:
  - id: D1
    description: "A matching battery save imports after successful load and before the first guest advance, then exports before instance destruction."
    requirement: SAVE-07
    verification:
      - kind: integration
        ref: "build/macos-player/Testing/Temporary/LastTest.log#host_dmg_battery_session"
        status: pass
    human_judgment: false
  - id: D2
    description: "A hidden first app process commits checkpoint 1 and a fresh app process restores it and reaches checkpoint 2."
    requirement: SAVE-07
    verification:
      - kind: e2e
        ref: "build/macos-player/Testing/Temporary/LastTest.log#native_dmg_save_app_restart"
        status: pass
    human_judgment: false
  - id: D3
    description: "Save records are identity-bound, exact-length checked, and safely rejected when malformed or from a stale session."
    requirement: VERIFY-05
    verification:
      - kind: unit
        ref: "build/macos-player/Testing/Temporary/LastTest.log#host_dmg_battery_save"
        status: pass
    human_judgment: false
duration: not isolated
completed: 2026-11-20
status: complete
---

# Phase 6 Plan 01: DMG battery save lifecycle

**The player now imports and exports identity-bound DMG battery RAM through its ordered session lifecycle and resumes progress in a fresh hidden app process.**

## Performance

- **Duration:** Not isolated from the shared session.
- **Tasks:** 2
- **Commits:** 0, per the shared-worktree instruction.
- **Files modified:** 12 planned implementation and test files; overlapping Phase 6 plan work means a unique count is not reliable.

## Accomplishments

- Added a versioned, identity-bound local record for the selected 8 KiB DMG battery span and integrated it with session load and orderly stop.
- Proved import-before-advance and export-before-destroy in a no-audio session test.
- Proved checkpoint 1 survives normal app close and is restored by a distinct fresh app process, which reaches checkpoint 2; the app stayed ordered out.

## Files Created/Modified

- `src/macos-host/LFHostBatterySave.h` and `.m` — private save identity, envelope, and store.
- `src/macos-host/LFHostSession.m` — ordered media import and export.
- `src/macos-host/LFHostApplication.m` — app save-root and lifecycle outcome wiring.
- `tests/installed-macos-host/LFHostBatterySaveTests.m` and `LFHostTests.m` — store and session cases.
- `tests/installed-macos-host/run-native-dmg-save-restart.sh` and `run-native-dmg-save-app-restart.sh` — isolated headless and hidden app restart journeys.

## Decisions Made

- Save identity includes profile, configuration, exact cartridge bytes, and SDK media identity/extent.
- Saves occur on the serialized stop path; no periodic save, snapshots, or power-loss guarantee was added.

## Deviations from Plan

None for this plan's core lifecycle and app restart work. Additional negative cases and replacement-failure rollback are recorded in Plan 03.

## Checks

- Final focused gate: 6/6 CTests passed in 1.81 seconds; evidence is in `build/macos-player/phase6/focused-ctest-final.log`.
- Session ordering and hidden app restart output are recorded in `build/macos-player/Testing/Temporary/LastTest.log`.

## Issues Encountered

The ordered-out test window receives no Core Animation presentation callback. The test-only bootstrap invoked the production presentation handler once; later scheduling, close, save, and restore used the normal app lifecycle.

## User Setup Required

None.

## Next Phase Readiness

Plan 03 adds negative save and write-failure evidence. The milestone also retains a required same-source Phase 4 qualification refresh before closeout.

## Self-Check: PASSED

- The summary and listed created files exist.
- The final focused CTest log confirms the session and app restart cases passed.
- No commits were made; timing and diff-derived token counts are explicitly unmeasured.

---
*Phase: 06-local-dmg-battery-saves*
*Completed: 2026-11-20*
