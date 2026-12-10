---
phase: 13-deterministic-nes-replay
plan: "01"
subsystem: macos-player
tags: [macOS, AppKit, Nesturbator, NES, replay, evidence]

requires:
  - phase: 12-experimental-nes-playback-in-the-macos-player
    provides: Experimental NES host and pinned Nesturbator v0.1.20 consumer route
provides:
  - Versioned report joining a relocated package oracle with an installed-app replay
  - Exact app-instance identity, run attribution, bounded checkpoint validation and confirmed shutdown
  - Focused proof of the pre-sample input observer order for 24 guest advances
affects: [macos-player, 13-02]

actuals:
  tokens: 24766
  tasks: 2
  commits: 2
plan_head_before: 245a7f7
plan_head_after: e01ab1a

tech-stack:
  added: []
  patterns:
    - Replay reports project only bounded, allowlisted observations from each independently verified boundary
    - Session observers set scripted input synchronously before sampling and validate ordered advance events

key-files:
  created:
    - tests/installed-macos-host/replay_evidence.py
    - tests/installed-macos-host/test_replay_evidence.py
  modified:
    - scripts/check-macos-player.sh
    - src/macos-host/LFHostApplication.m
    - tests/installed-macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFHostInputTests.m
    - tests/installed-macos-host/run-native-smoke.sh

key-decisions:
  - Keep the relocated package result labeled package-oracle until the next plan adds fixed-step observations at that boundary.
  - Bind installed-app evidence to the exact test bundle, executable digest, unique run ID and confirmed supervisor termination.
  - Require each manual input sample to follow AdvanceStarted and precede CoreAdvanceStarted and AdvanceFinished.

patterns-established:
  - Versioned reports derive pass only when both separate proof boundaries validate.
  - Private report publication uses exclusive atomic creation and bounded regular-file reads.

requirements-completed: [RPLY-01, RPLY-02]

coverage:
  - id: D1
    description: The canonical command reports the relocated package result beside three exact installed-app replay checkpoints and clean shutdown.
    requirement: RPLY-01
    verification:
      - kind: e2e
        ref: "check-macos-player.sh --replay; replay_evidence.py verify --expect-app-checkpoints 3"
        status: pass
    human_judgment: false
  - id: D2
    description: Malformed, stale, incomplete and mismatched report evidence fails closed, including unsafe report destinations.
    requirement: RPLY-02
    verification:
      - kind: unit
        ref: "tests/installed-macos-host/test_replay_evidence.py (17 cases; macOS /usr/bin/python3 3.9)"
        status: pass
    human_judgment: false
  - id: D3
    description: A fresh NES session verifies the opening frame and 24 ordered manual input advances with neutral, press and release masks.
    requirement: RPLY-01
    verification:
      - kind: integration
        ref: "check-macos-player.sh --tests '^host_nes_input$'"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-08
status: complete
---

# Phase 13 Plan 01: Deterministic NES Replay Tracer Summary

**The installed NES test app now emits an attributable three-checkpoint replay report beside an independent relocated-package result.**

## Performance

- **Duration:** Not measured; execution resumed across an overnight pause.
- **Started:** 2026-12-07 (time not recorded)
- **Completed:** 2026-12-08
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments

- Added `--replay REPORT_PATH`, which verifies the exact pinned consumer package, runs the owned installed test app, and writes a private versioned report with separate `package-oracle` and `nes-replay` boundaries.
- Bound app checkpoints to the exact installed test bundle and executable, a fresh run ID, canonical scenario digest, and confirmed app termination. Validation now rejects stale, malformed, incomplete, mismatched, or unsafe report evidence.
- Extended `host_nes_input` with a fresh manual-timer session that verifies the opening frame at sequence 1 and 24 ordered advances with masks 0, 1, 0. The full canonical gate passed all 40 tests.

## Task Commits

1. **Task 1: Run one generated NROM scenario through both existing proof boundaries** — `1f3240c` (`feat`)
2. **Task 2: Verify the pre-sample session hook and observable report failures** — `e01ab1a` (`test`)

## Decisions Made

- Kept the package evidence labeled `package-oracle`; the dependent plan will make the relocated consumer execute the same fixed-step scenario.
- Used macOS system Python 3.9-compatible file and sequence handling because the supervised native test invokes `/usr/bin/python3`.

## Deviations from Plan

### Auto-fixed issues

1. The replay smoke had an inverted evidence-validation condition and expected the product bundle ID instead of the installed test bundle ID. Corrected both and added a bundle-identity regression test.
2. The consumer parser looked for video/audio facts in the profile line and frame facts in the buffer line. Moved projection into the tested evidence helper and mapped each observation to its actual verifier field.
3. Python 3.9 rejected `zip(strict=True)` and `Path.stat(follow_symlinks=False)`. Replaced those uses with compatible validation and `os.lstat`; the 17 contract cases pass under `/usr/bin/python3`.

These fixes were necessary to make the planned report fail closed; they did not expand the accepted scope.

## Verification

- `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --build` — passed all 40 tests and the package, product-boundary and installer-staging checks.
- `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 LIBFUTURO_SKIP_LOCAL_PLAYER_INSTALL=1 ./scripts/check-macos-player.sh --replay <private-report-path>` — passed with separate consumer and app boundaries; the generated report verified with three app checkpoints.
- `LIBFUTURO_MACOS_PLAYER_EXPERIMENTAL_NES=1 ./scripts/check-macos-player.sh --tests '^host_nes_input$'` — passed the opening advance and all 24 scripted advances.
- `/usr/bin/python3 -B tests/installed-macos-host/test_replay_evidence.py` — 17 cases passed.
- `bash -n scripts/check-macos-player.sh`, `sh -n tests/installed-macos-host/run-native-smoke.sh`, and `git diff --check` — passed.

## Known Limitation

The package boundary is still a `package-oracle` proof and does not yet report the same fixed guest checkpoints as the app. Plan 13-02 adds that consumer replay path and scenario variation.

## Next Plan Readiness

Plan 13-02 is ready to make both boundaries run and compare the same supplied scenario, add bounded scenario input and negative controls, and document the canonical route.

## Self-Check

- The replay report was written under a private task directory and verified with the macOS system Python.
- Task commits `1f3240c` and `e01ab1a` are the plan's two production commits.

---
*Plan: 13-01 — deterministic-nes-replay*
*Completed: 2026-12-08*
