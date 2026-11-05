---
phase: 12-battery-backed-snapshot-and-save-recovery
plan: "02"
subsystem: snapshots
tags: [nesturbator, battery-ram, snapshot-refusal, qualification]

requires:
  - phase: 12-battery-backed-snapshot-and-save-recovery
    provides: Battery-backed restore journey and literal replay through source and relocated installed consumers
provides:
  - Full active and durable state preservation checks after malformed and incompatible battery snapshot refusals
  - Same-size foreign-content native identity refusal proof
  - Deliberate wrong-literal controls for progress, video, audio, and complete battery media
affects: [12-03, 12-04, battery-snapshot-qualification]

actuals:
  tokens: 12800
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns: [Complete refusal state-vector comparison, Named negative controls through the real consumer oracle]

key-files:
  created: []
  modified:
    - tests/nesturbator_save_fixture.h
    - tests/installed-consumer/nesturbator_save_fixture.h
    - tests/nesturbator_session.c
    - tests/installed-consumer/nesturbator_session.c

key-decisions:
  - "Preserve the public API and native snapshot format; use equal-size generated MMC1 content to exercise native identity refusal."
  - "Keep the installed consumer on public APIs while source-only instrumentation proves that the native restore call was reached."
  - "Run intentional false expectations through the same battery replay assertion used by positive source and installed journeys."

patterns-established:
  - "Refusal evidence compares continuation, complete media and generation, selected save bytes, and exact host acknowledgment before and after one fixed replay."
  - "Negative oracle controls count only the intended named assertion failure; setup failures cannot pass the control."

requirements-completed: [SNAP-07, SNAP-08, SAVE-07, SAVE-08, QUAL-01]
coverage:
  - id: D1
    description: Both consumers refuse malformed, truncated, incompatible, and native-corrupt snapshots while preserving active and durable state.
    requirement: SNAP-07
    verification:
      - kind: integration
        ref: "cmake --build build/check --target nesturbator_session; ctest --test-dir build/check --output-on-failure --no-tests=error -R '^nesturbator_snapshot_replay$'"
        status: pass
      - kind: integration
        ref: "./tests/installed-consumer/relocate-consumer.sh --save-restart"
        status: pass
    human_judgment: false
  - id: D2
    description: An equal-size alternate MMC1 snapshot with a distinct native ROM identity reaches native refusal and preserves the subject state vector.
    requirement: SNAP-08
    verification:
      - kind: integration
        ref: "source and installed battery journey marker: foreign=equal-size-native-rejected"
        status: pass
      - kind: integration
        ref: "source native restore-attempt counter; installed public-API refusal route"
        status: pass
    human_judgment: false
  - id: D3
    description: Wrong progress, video, audio, and final complete-media byte expectations fail through the actual replay oracle.
    requirement: QUAL-01
    verification:
      - kind: integration
        ref: "--snapshot-battery-wrong-expected; nesturbator_battery_snapshot_oracle_assertion for progress, video, audio, media"
        status: pass
    human_judgment: false
  - id: D4
    description: Phase-level exact identity qualification remains pending until the final canonical source and installed evidence gates.
    requirement: QUAL-01
    verification:
      - kind: other
        ref: "./scripts/check.sh result recorded in 12-01-SUMMARY.md; installed_macos_host/host_timing aborts during AVAudioPlayerNode construction before playback"
        status: fail
    human_judgment: true
    rationale: "The in-scope plan checks pass, but the full host qualification route has a known platform audio-construction failure and final identity-bound qualification belongs to plan 12-04."

duration: 26min
completed: 2026-11-05
status: complete
---

# Phase 12 Plan 02: Refusal Preservation and Oracle Controls

**Both public consumer routes now prove that refused battery snapshots preserve machine, media, and acknowledged-save state, while deliberate false replay literals are rejected.**

## Performance

- **Duration:** 26 min
- **Started:** 2026-11-05 21:39 UTC
- **Completed:** 2026-11-05 22:05 UTC
- **Tasks:** 2
- **Files modified:** 4 (including the installed-consumer fixture mirror)

## Accomplishments

- Added complete refusal-vector checks for malformed headers, truncation, incompatible identity, oversized envelopes, and corrupt native payloads. Source and installed routes verify continuation, full battery media and generation, selected save bytes, and every acknowledgment field before and after a fixed advance.
- Added a same-size generated alternate MMC1 fixture. Its content and native ROM CRC differ while the LibFuturo envelope header remains equal; the subject rejects it after reaching native restore. The source attempt counter confirms the native call, and the installed route uses only public APIs.
- Added four deliberate wrong-expected controls for progress, active video, audio, and the last byte of complete media. Each produces its named assertion failure through the actual replay oracle; neither the source nor installed positive marker is emitted by the dedicated control mode.

## Task Commits

1. **Task 1: Compare the complete pre-call state vector after each refusal** — `a2eff67`
2. **Task 2: Reach foreign-content refusal and calibrate the literal oracle** — `8e6a099`

**Plan metadata:** recorded separately after state and coverage bookkeeping.

## Files Created/Modified

- `tests/nesturbator_session.c` — source refusal vector, native-attempt proof, alternate-content refusal, and wrong-oracle control.
- `tests/installed-consumer/nesturbator_session.c` — public-only installed versions of the same refusal and oracle checks.
- `tests/nesturbator_save_fixture.h` — same-size alternate generated MMC1 fixture builder.
- `tests/installed-consumer/nesturbator_save_fixture.h` — matching builder used by the relocated installed consumer.

## Decisions Made

The foreign snapshot remains a negative refusal input only. No identity or checksum is rewritten to make it restore successfully, and no cross-instance restore route is introduced.

## Deviations from Plan

The installed-consumer fixture header was also updated, although it was omitted from the plan's file list. The relocation route copies and builds that consumer independently, so it needs the alternate fixture builder mirrored locally. This keeps source and installed evidence equivalent without changing the shipped API.

**Total deviations:** 1 required test-fixture mirror. No scope expansion.

## Issues Encountered

An explicit native ROM CRC comparison was added after inspecting the pinned native state header layout. This makes the identity difference directly observable in addition to proving that the full native payload differs. Final source build/CTest and a fresh installed relocation passed with this assertion present.

## User Setup Required

None.

## Next Phase Readiness

Plan 12-03 can now align the shared contract, profile, generated fixture oracle documentation, and requirement traceability. Phase qualification remains pending for plan 12-04; the canonical check's `installed_macos_host/host_timing` row still aborts while constructing `AVAudioPlayerNode`, before playback, as recorded by plan 12-01.

---
*Phase: 12-battery-backed-snapshot-and-save-recovery*
*Plan: 02*
*Completed: 2026-11-05*
