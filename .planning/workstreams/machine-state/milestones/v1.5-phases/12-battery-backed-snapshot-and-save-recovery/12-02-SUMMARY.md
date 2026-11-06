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
  - Fail-closed refusal of same-size alternate MMC1 and MMC3 battery layouts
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
    - src/nesturbator_adapter.c
    - CMakeLists.txt
    - cmake/ValidateRequiredResults.cmake
    - scripts/check.sh
    - tests/nesturbator_save_fixture.h
    - tests/installed-consumer/nesturbator_save_fixture.h
    - tests/nesturbator_session.c
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/nesturbator_session.c
    - tests/installed-consumer/relocate-consumer.sh

key-decisions:
  - "Preserve the public API and native snapshot format; restrict battery snapshots to the complete generated MMC1 fixture identity."
  - "Refuse alternate MMC1 content and MMC3 battery layouts before capture or native restore, preserving caller buffers and live machine continuation."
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
    description: Same-size alternate MMC1 content and a real battery-backed MMC3 layout are refused before capture or native restore; caller buffers, continuation, and complete battery media remain unchanged.
    requirement: SNAP-08
    verification:
      - kind: integration
        ref: "source and installed battery journey marker: foreign=altered-mmc1,mmc3-refused"
        status: pass
      - kind: integration
        ref: "source and relocated installed public-API checks; unsupported-route continuation compared with untouched control"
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
    description: The exact generated MMC1 fixture passes identity-bound source and relocated installed qualification on local macOS arm64, including required-result controls and host timing/audio evidence.
    requirement: QUAL-01
    verification:
      - kind: other
        ref: "./scripts/check.sh; build/check/verification-identity.txt#battery-snapshot-result, required-results"
        status: pass
    human_judgment: false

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
- Added a same-size alternate MMC1 fixture and a battery-backed MMC3 fixture. Both consumers now prove that unqualified battery layouts return `LF_UNSUPPORTED` before caller buffers or machine continuation change; the installed route uses only public APIs.
- Added four deliberate wrong-expected controls for progress, active video, audio, and the last byte of complete media. Each produces its named assertion failure through the actual replay oracle; neither the source nor installed positive marker is emitted by the dedicated control mode.
- Tightened adapter eligibility after code review so battery snapshots require the complete generated MMC1 fixture and pinned build identity. Source and installed controls prove altered MMC1 and MMC3 routes return `LF_UNSUPPORTED` before caller buffers or machine state change.

## Task Commits

1. **Task 1: Compare the complete pre-call state vector after each refusal** — `a2eff67`
2. **Task 2: Reach foreign-content refusal and calibrate the literal oracle** — `8e6a099`

**Plan metadata:** recorded separately after state and coverage bookkeeping.

## Files Created/Modified

- `tests/nesturbator_session.c` — source refusal vector, native-attempt proof, alternate-content refusal, and wrong-oracle control.
- `tests/installed-consumer/nesturbator_session.c` — public-only installed versions of the same refusal and oracle checks.
- `src/nesturbator_adapter.c` — exact-fixture and pinned-build eligibility preflight for battery-backed snapshots.
- `cmake/ValidateRequiredResults.cmake`, `tests/installed-consumer/relocate-consumer.sh` — updated required marker and alternate-route refusal evidence.
- `tests/nesturbator_save_fixture.h` — same-size alternate generated MMC1 fixture builder.
- `tests/installed-consumer/nesturbator_save_fixture.h` — matching builder used by the relocated installed consumer.

## Decisions Made

The foreign content remains a negative refusal input only. No identity or checksum is rewritten to make it restore successfully, and no cross-instance restore route is introduced.

## Deviations from Plan

The installed-consumer fixture header was also updated, although it was omitted from the plan's file list. The relocation route copies and builds that consumer independently, so it needs the alternate fixture builder mirrored locally. This keeps source and installed evidence equivalent without changing the shipped API. A later code review found that the adapter accepted battery-backed layouts outside the exact qualified fixture. The reviewed fix narrows snapshot eligibility to the complete generated fixture identity, which makes a native-identity restore from a different battery layout unreachable through the public API; the source and installed controls now verify early `LF_UNSUPPORTED` refusal for alternate MMC1 and MMC3 routes.

**Total deviations:** 2: the required installed-consumer fixture mirror and the post-review substitution of public eligibility refusals for the now-unreachable cross-layout native-identity route. No public API or native state format changed.

## Issues Encountered

The original plan used a same-size alternate MMC1 image to reach native ROM-identity refusal. Code review found that the documented qualification boundary permits battery snapshots only for the exact generated fixture. The plan acceptance was revised to require adapter eligibility refusal before native access; both public consumers check that behavior and compare subsequent continuation and battery media with untouched controls. The installed marker and required-result validator were updated. The final route is not a native-identity attempt and does not rewrite core identity or payload checksums.

## User Setup Required

None.

## Next Phase Readiness

The final canonical gate has since passed after a cause-specific environment check showed the workspace sandbox hid the AudioToolbox component registry. Phase 12 qualification now covers only the exact generated fixture and local macOS arm64 route; hosted CI, other targets, and other content routes remain unqualified.

---
*Phase: 12-battery-backed-snapshot-and-save-recovery*
*Plan: 02*
*Completed: 2026-11-05*
