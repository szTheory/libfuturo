---
phase: 13-deterministic-nes-replay
plan: "02"
subsystem: macos-player
tags: [macOS, AppKit, Nesturbator, NES, replay, evidence]

requires:
  - phase: 13-deterministic-nes-replay
    provides: Versioned app replay evidence and bounded checkpoint validation
provides:
  - The same bounded scenario replayed and independently checked by the relocated public consumer and installed test app
  - Strict custom scenario validation, repeat comparison, and a documented canonical command
  - A wrong-output control that fails at its exact consumer checkpoint and skips the app stage
affects: [macos-player, phase-14-correlated-replay-and-ci-evidence]

actuals:
  tokens: 25741
  tasks: 3
  commits: 1

tech-stack:
  added: []
  patterns:
    - One validated canonical scenario snapshot and digest feed distinct consumer and app run contexts
    - The app replay runs only after the isolated public consumer passes; aggregation uses allowlisted observations and exact run identities
    - Invalid and mismatched scenarios fail closed before a passing report can be written

key-files:
  created: []
  modified:
    - scripts/check-macos-player.sh
    - scripts/check-nesturbator-package.sh
    - tests/installed-consumer/nesturbator-package/session.c
    - tests/installed-macos-host/replay_evidence.py
    - tests/installed-macos-host/test_replay_evidence.py
    - tests/installed-macos-host/check-product-boundary.py
    - tests/installed-macos-host/product-app-supervisor.m
    - tests/installed-macos-host/run-native-smoke.sh
    - src/macos-host/LFHostApplication.m
    - docs/native-macos-host.md

key-decisions:
  - Keep the scenario profile-specific and bounded, with generated NROM as the only fixture for this milestone phase.
  - Bind each proof to its own fresh run ID while comparing the same fixture, scenario digest, and guest observations.
  - Treat visible error alerts from native refusal and retry controls as expected negative-test behavior; those controls validate and dismiss the alert before checking recovery.

patterns-established:
  - Consumer evidence proves actual public-API advances, input samples, video pixels, and audio output after isolated relocation.
  - Repeat comparison ignores per-run app generation data but requires identical scenario and guest observations.

requirements-completed: [RPLY-01, RPLY-02]
coverage:
  - id: D1
    description: The canonical command runs one supplied scenario through the isolated relocated consumer and installed test app and binds both outcomes to the exact pinned profile and artifacts.
    requirement: RPLY-01
    verification:
      - kind: integration
        ref: "test_replay_evidence.py --integration; canonical replay report"
        status: pass
    human_judgment: false
  - id: D2
    description: Bounded scenario definitions, report identities, and guest observations are validated; malformed and contradictory evidence cannot pass.
    requirement: RPLY-02
    verification:
      - kind: unit
        ref: "\/usr\/bin\/python3 -B tests/installed-macos-host/test_replay_evidence.py (28 cases)"
        status: pass
    human_judgment: false
  - id: D3
    description: Two runs of the supplied scenario compare equal with distinct identities; a wrong RGB checkpoint fails at checkpoint 1 and skips the app; invalid input is refused before native work.
    requirement: RPLY-01
    verification:
      - kind: integration
        ref: "test_replay_evidence.py --integration"
        status: pass
    human_judgment: false
  - id: D4
    description: The local command, evidence boundaries, generated-fixture scope, and product-only refusal are documented and checked.
    requirement: RPLY-02
    verification:
      - kind: other
        ref: "./scripts/check-macos-player.sh --docs; product-boundary CTest in canonical build"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-08
status: complete
---

# Phase 13 Plan 02: Fixed-Scenario Consumer and App Replay Summary

**The relocated public consumer and installed test app now replay the same supplied NES scenario and compare independently attributed guest observations.**

## Performance

- **Duration:** Not measured; execution resumed across multiple sessions.
- **Started:** 2026-12-08
- **Completed:** 2026-12-08
- **Tasks:** 3
- **Files modified:** 10

## Accomplishments

- Added bounded versioned scenario input with strict fields, integer and size limits, a pinned profile and generated fixture, and exact expected video/audio facts.
- Extended the relocated consumer to replay each fixed guest advance through public LibFuturo calls and check input, guest progress, video pixels, audio output, buffers, and isolation.
- Added conditional fixed-replay consumer evidence and canonical report aggregation with separate run IDs, scenario identity, actual observations, and confirmed app shutdown.
- Added serial repeat comparison, invalid-definition refusal, and a real wrong-RGB control that fails at checkpoint 1 before the app is launched.
- Documented the canonical build and replay workflow. The replay command skips local app installation when requested.

## Task Commit

- **Replay the same scenario through consumer and app** — `d8765e6` (`feat`)

## Verification

- `/usr/bin/python3 -B tests/installed-macos-host/test_replay_evidence.py` — 28 contract tests passed.
- `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 python3 -B tests/installed-macos-host/test_replay_evidence.py --integration` — two repeated canonical app/consumer runs matched, app shutdown was confirmed, the wrong-output control failed at checkpoint 1 with the app skipped, the invalid scenario was refused early, and task scratch was removed.
- `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build` — all 40 CTests and package/product controls passed; local app installation was skipped.
- `./scripts/check-macos-player.sh --docs`, shell syntax checks, focused CMake builds, and scoped `git diff --check` — passed.
- Task-owned scratch directories and reports were removed and their absence verified.

## Deviations and Issues

- The first integration attempt exposed an evidence-binding mismatch: the scenario digest is carried by the app's separate replay result record. The aggregator now validates that record and binds it to the native replay evidence.
- The negative-control test initially checked an internal checkpoint marker instead of the canonical command's public diagnostic. Its assertion now checks the emitted checkpoint number and app-skipped status.
- Native refusal/retry tests intentionally open an error alert and verify its dismissal and recovery state. The successful replay itself completed without an error alert.

These changes corrected the verification path without expanding the accepted scope.

## User Setup Required

None.

## Next Phase Readiness

Phase 13's two requirements are covered at the installed-app and relocated-consumer boundaries. The resulting replay contract is ready for Phase 14's timing, selected-frame, and CI evidence work. This phase covers only the pinned Nesturbator v0.1.20 profile and generated NROM fixture.

---
*Phase: 13-deterministic-nes-replay*
*Completed: 2026-12-08*
