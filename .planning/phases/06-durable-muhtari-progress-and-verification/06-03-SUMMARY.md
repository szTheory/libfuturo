---
phase: 06-durable-muhtari-progress-and-verification
plan: 03
subsystem: testing
tags: [cmake, ctest, muhtari, installed-consumer, save-oracle]

requires:
  - phase: 06-02
    provides: Four-process battery save journey and controlled pre-rename failure evidence.
  - phase: 06-04
    provides: Configuration-aware profile and capability queries preserving defaults.
provides:
  - Separate required relocated Muhtari save/restart evidence bound to the fixture, source pin, child outcomes, markers, and installed artifact identities.
  - Required normal-first save-oracle negative control that fails through the same byte/progress comparator as the positive run.
affects: [Phase 06 verification, AUTO-04]

actuals:
  tokens: 8800
  tasks: 2
  commits: 2
commits: 2
plan_head_before: c5418b7f090487d04388a1c89417d73330b6396b
plan_head_after: f485043a398f2e1c7d268e832e1bbf64e89840ab

tech-stack:
  added: []
  patterns:
    - Distinct required-result rows for independent installed session and save evidence.
    - Normal-first oracle calibration using the production comparator and an exact expected mismatch.
key-files:
  created: []
  modified:
    - CMakeLists.txt
    - cmake/ExpectMuhtariOracleFailure.cmake
    - cmake/ValidateRequiredResults.cmake
    - scripts/check.sh
    - tests/installed-consumer/muhtari_save.c
    - tests/installed-consumer/relocate-consumer.sh
key-decisions:
  - "Bind required save evidence to pinned diagnostic provenance, relocated archives, executable identity, child results, and unique markers."
  - "Run the ordinary save oracle before the deliberate mismatch and retain the separate INDEX8 mismatch control."
patterns-established:
  - "Required save reports carry independent fixture/provenance and installed-artifact identity evidence."
  - "An expected negative oracle result is proof only after its normal run passes and the same comparator emits its exact mismatch."
requirements-completed: [AUTO-04]

coverage:
  - id: D1
    description: "The canonical route requires a distinct relocated Muhtari save/restart proof with source, child, marker, and installed-artifact identity checks."
    requirement: AUTO-04
    verification:
      - kind: integration
        ref: "./scripts/check.sh (29/29 CTests; 33/33 required results)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The normal save comparator succeeds, while an intentionally wrong byte/progress expectation fails and is accepted only by its normal-first required wrapper."
    requirement: AUTO-04
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^(required_result_controls|muhtari_save_oracle_negative_control)$' --no-tests=error (2/2)"
        status: pass
    human_judgment: false

duration: 21min
completed: 2026-11-02
status: complete
---

# Phase 06 Plan 03: Identity-Bound Muhtari Save Proof and Calibrated Oracle Summary

**The canonical check now requires distinct relocated Muhtari save evidence and a normal-first same-comparator proof that rejects an intentional battery-byte or progress mismatch.**

## Performance

- **Duration:** 21 min
- **Started:** approximately 2026-11-02T22:47:20Z (estimated from the preceding state timestamp; exact start was not captured)
- **Completed:** approximately 2026-11-02T23:08:43Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Added a separate required `installed_muhtari_save_restart` result beside the existing installed Muhtari session result. The validator now binds this proof to the pinned diagnostic fixture, all four child outcomes and markers, relocated archive identities, and the installed consumer executable.
- Added a normal-first save-oracle control: the unmodified public consumer succeeds, then a deliberately wrong full-span byte/progress expectation fails through the same comparator with the expected mismatch diagnostic.
- Routed the oracle control through the relocated installed consumer report and kept the existing INDEX8 negative control and required-result classifications intact.
- Preserved the package-mode source-copy repair from `c5418b7`; the final canonical check passed after all Plan 06-03 implementation changes.

## Verification

- `cmake -S . -B build/check -DLIBFUTURO_ENABLE_MUHTARI=ON` refreshed the generated build after adding the new test registrations.
- `cmake --build build/check --target required_result_controls muhtari_save_oracle_negative_control` — passed.
- `ctest --test-dir build/check --output-on-failure -R '^(required_result_controls|muhtari_save_oracle_negative_control)$' --no-tests=error` — passed, 2/2.
- `./scripts/check.sh` — passed, 29/29 CTests and 33/33 required result rows, including the relocated consumer, package modes, save journey, and both separate mismatch controls.
- `git diff --check` — passed.

## Task Commits

Each task was committed atomically:

1. **Task 1: Require distinct identity-bound Muhtari save evidence** — `eccad11` (`test`)
2. **Task 2: Calibrate the save oracle mismatch through canonical verification** — `f485043` (`test`)

## Files Created/Modified

- `CMakeLists.txt` — registers the distinct required save result, controls, and build targets.
- `cmake/ExpectMuhtariOracleFailure.cmake` — runs the normal save oracle before requiring the exact deliberate mismatch.
- `cmake/ValidateRequiredResults.cmake` — validates save-proof identity, child outcomes, markers, and oracle-control evidence.
- `scripts/check.sh` — includes the new required targets and tests in the canonical route.
- `tests/installed-consumer/muhtari_save.c` — exposes the positive and deliberately wrong expected-value paths through the same comparator.
- `tests/installed-consumer/relocate-consumer.sh` — reports the save journey and runs the oracle wrapper against relocated installed artifacts.

## Decisions Made

- Keep save/restart evidence distinct from the installed session result and bind it to pinned source provenance and relocated artifacts.
- Require a successful normal comparator run before accepting the exact deliberate wrong-oracle failure; keep INDEX8 mismatch evidence separate.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Corrected the new result route and control proof marker.**
- **Found during:** Task 1
- **Issue:** The first canonical run showed that the required-result route allowlist rejected the new consumer identity and a self-control expected a marker the harness did not emit.
- **Fix:** Aligned the route allowlist and validator self-control with the emitted proof marker.
- **Files modified:** `CMakeLists.txt`, `cmake/ValidateRequiredResults.cmake`, `scripts/check.sh`.
- **Verification:** The focused controls and final canonical route passed.
- **Committed in:** `eccad11`.

**2. [Rule 2 - Missing critical functionality] Added a same-comparator save-oracle path to the installed consumer.**
- **Found during:** Task 2
- **Issue:** The plan's changed-file list omitted the consumer and relocation script changes needed to execute a deliberate wrong byte/progress expectation through the normal save comparator at the installed boundary.
- **Fix:** Added controlled positive and negative consumer modes and ran the wrapper against relocated artifacts, preserving its exact mismatch check.
- **Files modified:** `tests/installed-consumer/muhtari_save.c`, `tests/installed-consumer/relocate-consumer.sh`, plus the planned wrapper, result validator, CMake registrations, and canonical script.
- **Verification:** The save-oracle CTest and final canonical route passed.
- **Committed in:** `f485043`.

## Deferred Issues

None.

## Self-Check: PASSED

- The summary file exists at the required phase path.
- Task commits `eccad11` and `f485043`, plus the initial summary commit `6c875c6`, are ancestors of HEAD.

