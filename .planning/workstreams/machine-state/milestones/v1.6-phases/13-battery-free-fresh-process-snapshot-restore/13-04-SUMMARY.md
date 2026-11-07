---
phase: 13-battery-free-fresh-process-snapshot-restore
plan: 04
subsystem: testing
tags: [cmake, shell, snapshots, fresh-process, installed-consumer]

# Dependency graph
requires:
  - phase: 13-03
    provides: Source and relocated installed Process A/B lifecycle, refusal matrix, and literal continuation evidence.
provides:
  - Fail-closed source and installed fresh-process snapshot evidence with unique lifecycle, identity, and artifact fields.
  - Required-result controls and canonical gate integration for both snapshot routes.
affects: [13-05 public contract and Nesturbator profile documentation]

# Actuals
actuals:
  tokens: 20108
  tasks: 2
  commits: 2

# Tech tracking
tech-stack:
  added: []
  patterns:
    - The shared supervisor validates the checkpoint envelope before Process B and emits a deterministic ordered event sequence.
    - Installed evidence binds moved library/core/package configuration and the exact downstream fresh-process executable to unique report fields.

key-files:
  created: []
  modified:
    - CMakeLists.txt
    - cmake/CheckContract.cmake
    - cmake/CheckInstrumentationScope.cmake
    - cmake/ExpectNesturbatorFreshProcessSnapshot.cmake
    - cmake/ValidateRequiredResults.cmake
    - scripts/check.sh
    - tests/installed-consumer/relocate-consumer.sh
    - tests/nesturbator_fresh_process_supervisor.sh
    - tests/nesturbator_supervisor_controls.sh

key-decisions:
  - "Keep runtime checkpoint identity separate from hashes of the libraries, package files, supervisor, helper, and consumers actually used."
  - "Compare the installed route's fresh-process executable hash with its own executable field; the general relocation consumer is a different program."
  - "Preserve the exact orderly close and restart boundary; checkpoint digests identify bytes but do not authenticate them or prove crash durability."

patterns-established:
  - "Source and installed reports use one ordered lifecycle and refusal schema, with route-specific artifact checks."
  - "Required-result controls exercise missing, mismatched, reordered, failed, skipped, timeout, cancellation, bad-hash, and wrong-oracle evidence."

requirements-completed:
  - QUAL-02
  - SNAP-09
  - SNAP-10
  - SNAP-11
  - SNAP-12
  - SNAP-13

coverage:
  - id: D1
    description: Both source and relocated installed routes report the ordered A/B lifecycle, checkpoint identity, stable runtime identity, and exact artifacts used.
    requirement: QUAL-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/verification-identity.txt references the source report and the installed report at build/check/relocation-reports/relocate-libfuturo-relocate.hMiihl.txt"
        status: pass
    human_judgment: false
  - id: D2
    description: Required-result validation rejects incomplete, mismatched, reordered, failed, skipped, timed out, cancelled, bad-hash, and wrong-oracle evidence.
    requirement: QUAL-02
    verification:
      - kind: unit
        ref: "ctest --test-dir build/check -R '^required_result_controls$' and cmake -DRESULT_CASES=all -P cmake/ValidateRequiredResults.cmake"
        status: pass
    human_judgment: false
  - id: D3
    description: The canonical local gate requires and validates both source and relocated installed fresh-process routes alongside the existing phase tests.
    requirement: SNAP-09
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/required-results.tsv records 46/46 required results passed and CTest reports 37/37 passed"
        status: pass
    human_judgment: false

# Metrics
duration: 57 min
completed: 2026-11-06
status: complete
---

# Phase 13 Plan 04 Summary

**Source and installed fresh-process snapshot routes now require ordered lifecycle, checkpoint, runtime identity, and artifact evidence.**

## Performance

- **Duration:** about 57 minutes
- **Started:** 2026-11-06T14:38:40Z
- **Completed:** 2026-11-06T15:35:14Z
- **Tasks:** 2
- **Files modified:** 9

## Accomplishments

- The shared supervisor parses the saved LFSNAP2 header and records envelope/native format, exact core and LibFuturo builds, profile, configuration/options, content length/digest, and checkpoint size/digest before it starts Process B.
- Source and relocated reports retain the same ordered process/refusal events and bind the actual libraries, core, executable, package target files, supervisor, and helper used by each route.
- The required-result validator cross-checks route identity, event ordering, checkpoint bytes/hash, refusal continuation, negative oracle, and artifact hashes. Synthetic controls prove that incomplete or invalid evidence fails closed.
- `scripts/check.sh` now requires both fresh-process routes and includes their report references and digests in the verification identity.
- The full local gate passed on macOS arm64: build succeeded, 37/37 CTests passed, and all 46 required results passed, including installed host/audio and both relocated consumer routes.

## Task Commits

1. **Emit complete lifecycle and artifact-bound process evidence** — `b3ff796` (`feat(13-04): emit exact fresh-process artifact evidence`)
2. **Require Phase 13 evidence and rejection controls in the canonical gate** — `b0f4ba4` (`test(13-04): fail closed on snapshot evidence`)

## Files Created/Modified

- `tests/nesturbator_fresh_process_supervisor.sh` — parses the checkpoint header and emits exact runtime identity with ordered process events.
- `tests/installed-consumer/relocate-consumer.sh` — writes the moved-package route report and records distinct, unique evidence fields for the fresh-process executable and artifacts.
- `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake` — runs the source route and records source artifact identities.
- `cmake/ValidateRequiredResults.cmake` — validates both reports and exercises fail-closed controls.
- `scripts/check.sh` — requires both routes and includes their reports in the verification identity.
- `CMakeLists.txt` — wires source artifacts and adds both route registrations.
- `tests/nesturbator_supervisor_controls.sh` — supplies a valid minimal checkpoint envelope to supervisor controls.
- `cmake/CheckInstrumentationScope.cmake` — updates the compile inventory and fixtures for the third `libfuturo_test` translation unit (`src/sha256.c`).
- `cmake/CheckContract.cmake` — checks the content-digest field actually used by the snapshot refusal test and adapter.

## Decisions Made

- Runtime identity remains separate from artifact hashes: one describes the checkpoint’s declared compatibility fields; the others identify the exact executables and package files exercised.
- The installed fresh-process consumer hash is checked against its own report field. The ordinary relocation consumer is a separate executable and must not be used as its identity.
- The scope remains successful checkpoint close followed by orderly Process A exit and Process B restore. No crash/power-loss durability, authentication, portability, or isolation claim is added.

## Deviations from Plan

### Auto-fixed Issues

**1. Added source report wiring omitted from the declared file list**
- **Found during:** Task 1 (source artifact evidence)
- **Issue:** The source route needed a CMake wrapper to retain the supervisor output and hash the actual source archives, executable, supervisor, and helper.
- **Fix:** Extended `ExpectNesturbatorFreshProcessSnapshot.cmake` and passed its source artifact paths and report location from CTest.
- **Verification:** The canonical source route report passed actual required-result validation.
- **Committed in:** `b3ff796`

**2. Repaired the supervisor control fixture for envelope validation**
- **Found during:** Task 2 (canonical controls)
- **Issue:** The existing positive supervisor fixture wrote arbitrary text, which correctly failed once the supervisor began parsing the snapshot header.
- **Fix:** The fixture now writes a minimal valid LFSNAP2 header for the positive case.
- **Verification:** `nesturbator_fresh_process_supervisor_controls` passed in the canonical CTest run.
- **Committed in:** `b3ff796`

**3. Reconciled stale canonical checker expectations**
- **Found during:** Task 2 (full canonical gate)
- **Issue:** Instrumentation scope still expected two LibFuturo test units although `src/sha256.c` added a third, and contract traceability searched for wording no longer present in the content-digest refusal test.
- **Fix:** Updated actual/fixture source inventories and CTest marker to three units; changed traceability to check the content-digest field and adapter offset.
- **Verification:** `instrumentation_scope`, `contract_traceability`, and the full canonical gate passed.
- **Committed in:** `b0f4ba4`

**Total deviations:** 3 auto-fixed (missing source report wiring, stale control fixture, stale checker expectations)
**Impact on plan:** These changes connect the planned source report to actual build artifacts and keep existing gate controls aligned with the current implementation.

## Issues Encountered

- The sandboxed full check initially aborted while creating an AVAudioPlayerNode because system audio components were unavailable there. The unchanged canonical gate passed with host component access; no audio test was weakened or skipped.
- Initial canonical runs exposed report-schema and fixture mismatches. The installed report now has unique identity keys and its fresh-process executable hash is checked against the correct consumer. The final canonical run passed all required results.

## User Setup Required

None.

## Next Phase Readiness

- Plan 13-04 is complete. Plan 13-05 can align the public contract and selected Nesturbator profile with the now-validated report fields and scope boundary.
- No user action is needed before continuing the authorized Phase 13 execution.

## Self-Check: PASSED

- The final `./scripts/check.sh` run passed the build, 37/37 CTests, source and relocated installed fresh-process routes, and all 46 required-result checks.
- `cmake -DRESULT_CASES=all -P cmake/ValidateRequiredResults.cmake` passed its negative-control suite after the final validator change.
- `gsd_run check evaluation-scope --plan 13-04 --commits-only --milestone-bound --max-commits 30 --raw` found both task commits on the current branch.
- All listed modified files exist and the working-tree diff check passed before task commits.

---
*Phase: 13-battery-free-fresh-process-snapshot-restore*
*Plan: 04*
*Completed: 2026-11-06*
