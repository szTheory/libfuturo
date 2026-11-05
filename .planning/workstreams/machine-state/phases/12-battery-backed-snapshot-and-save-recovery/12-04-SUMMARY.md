---
phase: 12-battery-backed-snapshot-and-save-recovery
plan: "04"
subsystem: testing-and-qualification
tags: [nesturbator, battery-snapshot, save-recovery, macos-arm64, installed-consumer]

requires:
  - phase: 12-battery-backed-snapshot-and-save-recovery
    provides: Battery snapshot behavior, refusal controls, and public contract/profile rules from plans 12-01 through 12-03
provides:
  - Required identity-bound source and relocated installed battery snapshot recovery evidence
  - Fail-closed validation and negative controls for incomplete, mismatched, or false qualification evidence
  - Passing canonical Phase 12 evidence for battery recovery and the installed macOS host
affects: [v1.5-qualification, milestone-closeout]

actuals:
  tokens: 15470
  tasks: 3
  commits: 4

tech-stack:
  added: []
  patterns: [Dedicated required-consumer evidence, Single relocated install/report route, Identity-bound artifact validation]

key-files:
  created:
    - .planning/workstreams/machine-state/phases/12-battery-backed-snapshot-and-save-recovery/12-04-SUMMARY.md
  modified:
    - CMakeLists.txt
    - cmake/ValidateRequiredResults.cmake
    - scripts/check.sh
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/nesturbator_session.c
    - tests/installed-consumer/relocate-consumer.sh
    - tests/nesturbator_session.c

key-decisions:
  - "Keep battery recovery and wrong-oracle checks on dedicated source and installed routes, separate from the existing battery-free snapshot checks."
  - "Keep the required AVFAudio host evidence intact; on this managed macOS host, run native host qualification outside the workspace sandbox after confirming the sandbox hides the system component registry."

patterns-established:
  - "Required battery evidence binds core/source/profile/configuration/fixture identity, child results, and moved installed archive/executable hashes in the existing relocation report."
  - "An environment-level AVFAudio component lookup failure is checked against AudioToolbox component availability before considering product or test changes."

requirements-completed: [SNAP-06, SNAP-07, SNAP-08, SAVE-07, SAVE-08, QUAL-01, DOC-01]
coverage:
  - id: D1
    description: Source consumer battery snapshot restore, full-span media, fixed replay, refusal preservation, failed replacement preservation, and wrong-oracle rejection pass for the selected Nesturbator pin.
    requirement: SNAP-06
    verification:
      - kind: integration
        ref: "build/check/ctest-output.log#nesturbator_battery_snapshot_recovery, nesturbator_battery_snapshot_oracle_control"
        status: pass
    human_judgment: false
  - id: D2
    description: The relocated installed consumer proves the same battery restore and save recovery behavior and binds the result to the moved package archives and consumer executable.
    requirement: SAVE-08
    verification:
      - kind: integration
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.d90ZfC.txt#battery-snapshot-recovery-marker"
        status: pass
    human_judgment: false
  - id: D3
    description: The public contract and exact Nesturbator profile rules remain connected to consumer evidence, while wrong identities, incomplete reports, false markers, and failed child routes are rejected.
    requirement: DOC-01
    verification:
      - kind: integration
        ref: "build/check/ctest-output.log#contract_traceability, required_result_controls"
        status: pass
      - kind: integration
        ref: "build/check/verification-identity.txt#required-results"
        status: pass
    human_judgment: false
  - id: D4
    description: The installed macOS host timing/audio lifecycle route and real playback evidence pass as part of the canonical Darwin/arm64 gate.
    requirement: QUAL-01
    verification:
      - kind: integration
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.tzQ0a0.txt#macos-host-timing-marker, macos-host-audio-evidence"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh; build/check/verification-identity.txt (35/35 CTests, 42/42 required results)"
        status: pass
    human_judgment: false

duration: 39min
completed: 2026-11-05
status: complete
---

# Phase 12 Plan 04: Required Battery Qualification

**Source and relocated installed battery snapshot recovery now pass the identity-bound canonical gate, including installed macOS host timing and playback evidence.**

## Performance

- **Duration:** 39 min, including the canonical run after its environment cause was established
- **Started:** 2026-11-05 17:29 EDT
- **Completed:** 2026-11-05 18:08 EDT
- **Tasks:** 3
- **Files modified by the plan:** 7

## Accomplishments

- Registered dedicated required source and installed battery snapshot recovery and wrong-oracle routes, while keeping the legacy battery-free snapshot checks separate.
- Added fail-closed result validation for exact source/core/profile/configuration/fixture identities, child outcomes, recovery markers, and relocated artifact hashes.
- Completed the canonical source, installed-consumer, and macOS host gate. Source and installed battery evidence, the host timing/audio lifecycle tests, and actual playback evidence all passed.

## Task Commits

1. **Task 1: Register source and relocated battery evidence** — `725a252`.
2. **Task 2: Require identity-bound installed battery proof** — `494e700`.
3. **Task 3: Separate routes and tighten full recovery evidence** — `7b586d6`, `749c725`.

The blocker handoff was recorded separately in `ca7fdf6` and is superseded by this passing verification.

## Files Created/Modified

- `CMakeLists.txt` — required source recovery/oracle tests and result inventory.
- `cmake/ValidateRequiredResults.cmake` — identity-bound installed battery result validation and negative controls.
- `scripts/check.sh` — canonical test/marker inventory and final result validation.
- `tests/installed-consumer/CMakeLists.txt` — required installed recovery/oracle tests.
- `tests/installed-consumer/nesturbator_session.c` — installed consumer recovery and oracle assertions.
- `tests/installed-consumer/relocate-consumer.sh` — recovery report fields, child stages, and installed artifact identities.
- `tests/nesturbator_session.c` — source recovery and oracle assertions.

## Decisions Made

Keep the AVFAudio acceptance test real and required. The failure came from the execution environment: the workspace sandbox reported zero registered AudioToolbox components, while the same read-only probe outside the sandbox found 129, including player and output components. Running the unchanged canonical gate with system audio-component access passed; no test was skipped or weakened.

## Deviations from Plan

None in implementation. The canonical gate was run outside the workspace sandbox after the controlled component-registry comparison established why the sandboxed invocation could not create `AVAudioPlayerNode`.

## Issues Encountered

The initial sandboxed canonical attempt aborted in AVFAudio before playback. A targeted `AudioComponentCount` probe returned zero in the sandbox and 129 outside it. The rerun passed `host_timing`, `host_audio`, real installed playback, all source and installed battery routes, 35/35 CTests, and 42/42 required result rows.

## User Setup Required

None.

## Next Phase Readiness

Phase 12 requirements SNAP-06–08, SAVE-07–08, QUAL-01, and DOC-01 have passing source, installed, contract, and host evidence. Qualification remains limited to the exact Nesturbator v0.1.12 route on local macOS arm64; hosted CI, other hardware/platforms, process-restart restore, release, and publication were not performed or authorized.

---
*Phase: 12-battery-backed-snapshot-and-save-recovery*
*Completed: 2026-11-05*
