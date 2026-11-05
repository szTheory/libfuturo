---
phase: 11-in-process-snapshot-capture-and-restore
plan: 04
subsystem: testing
tags: [snapshot, ctest, relocation, required-results, nesturbator]

requires:
  - phase: 11-in-process-snapshot-capture-and-restore
    provides: Public snapshot contract, source refusal/replay checks, and relocated installed-consumer proof.
provides:
  - Required source snapshot CTests and the installed snapshot result in the canonical local route.
  - Fail-closed report validation for source/core/profile/configuration/fixture and installed artifact identities.
affects: [snapshot, canonical-check, installed-consumer]

actuals:
  tokens: 9972
  tasks: 1
  commits: 2

tech-stack:
  added: []
  patterns:
    - Keep source snapshot cases in the canonical CTest/target inventories and installed proof in the existing relocated save/restart route.
    - Bind successful result rows to exact report fields, child completion, and hashes of relocated artifacts.

key-files:
  created: []
  modified:
    - CMakeLists.txt
    - cmake/CheckMacOSHostEvidence.cmake
    - cmake/ValidateRequiredResults.cmake
    - scripts/check.sh
    - tests/installed-consumer/relocate-consumer.sh
    - tests/nesturbator_session.c

key-decisions:
  - "Keep snapshot proof inside the single existing --save-restart relocated route; no second relocation stage was added."
  - "Match the post-install relocated LibFuturo archive to its captured installed-file hash because macOS ranlib changes the archive after the build-tree copy is made."
  - "Treat successful rejection of the deliberately wrong continuation oracle as a passing negative-control result."

requirements-completed: [SNAP-01, SNAP-02, SNAP-03, SNAP-04, SNAP-05]

coverage:
  - id: D1
    description: The canonical test and target inventories require the snapshot capability, bounded capture, and source replay/refusal cases.
    requirement: SNAP-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/required-results.tsv#nesturbator_snapshot_replay,nesturbator_snapshot_refusals"
        status: pass
    human_judgment: false
  - id: D2
    description: The canonical route requires source capture/refusal evidence and distinguishes the separate installed consumer result.
    requirement: SNAP-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/required-results.tsv#nesturbator_snapshot_refusals,installed_consumer_snapshot"
        status: pass
    human_judgment: false
  - id: D3
    description: Source and moved-prefix public consumers replay a captured checkpoint against the independent literal continuation oracle.
    requirement: SNAP-03
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/relocation-reports/relocate-libfuturo-relocate.vqTGEZ.txt#snapshot-result-marker"
        status: pass
    human_judgment: false
  - id: D4
    description: Required evidence rejects wrong-oracle, child-status, report-field, core-pin, profile/configuration, fixture, and installed-artifact identity mismatches.
    requirement: SNAP-04
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/required-results.tsv#required_result_controls,installed_consumer_snapshot"
        status: pass
    human_judgment: false
  - id: D5
    description: The canonical acceptance route includes contract traceability and requires both source and relocated snapshot evidence.
    requirement: SNAP-05
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/required-results.tsv#contract_traceability"
        status: pass
    human_judgment: false

duration: 55min
completed: 2026-11-05
status: complete
---

# Phase 11 Plan 04: Required Snapshot Evidence Summary

The canonical local route now requires source snapshot checks and the relocated installed-consumer result, with report validation bound to the accepted core and installed artifacts.

## Performance

- **Duration:** 55 minutes
- **Started:** 2026-11-05 15:19 UTC
- **Completed:** 2026-11-05 16:14 UTC
- **Tasks:** 1
- **Files modified:** 6

## Accomplishments

- Registered required source replay, refusal-preservation, and wrong-oracle CTests and kept their required target/test inventories synchronized.
- Extended the existing `--save-restart` relocated route with one required snapshot result row and exact markers, exit status, selected pin/profile/configuration/fixture, and moved archive/executable hashes.
- Added fail-closed validation and negative controls for incomplete or mismatched snapshot evidence; canonical validation reported `required=39 passed=39`.
- Updated stale macOS host marker expectations so the already-passing installed host test publishes a report accepted by the existing route validator.
- Reran the complete canonical command after commit `f78aed3`: all 33 CTests passed, the relocated save/snapshot route passed, and the report's source commit matches the checked-in implementation.

## Task Commits

1. **Task 1: Require complete source and relocated snapshot evidence** — `f78aed3` (`test(11-04): require snapshot evidence in canonical route`)

Plan metadata and summary are committed separately after review and phase verification.

## Files Created/Modified

- `CMakeLists.txt` — registers the focused required snapshot tests and route-result row.
- `cmake/ValidateRequiredResults.cmake` — validates snapshot report fields and hashes and exercises identity mismatch controls.
- `scripts/check.sh` — makes the snapshot tests and relocated result mandatory on the canonical route.
- `tests/nesturbator_session.c` — exposes distinct replay/refusal/oracle test modes to CTest.
- `tests/installed-consumer/relocate-consumer.sh` — expects the current host-evidence marker format.
- `cmake/CheckMacOSHostEvidence.cmake` — expects the current host timing/audio evidence marker values.

## Decisions Made

- Kept the snapshot proof in the existing relocated `--save-restart` route so save and snapshot results share one staging and report pipeline.
- Compared the installed LibFuturo archive against the hash captured from that installed artifact. The pre-install build archive cannot be byte-compared because macOS `ranlib` transforms the installed archive.
- The wrong-oracle mode exits successfully only when the deliberately wrong expected continuation is rejected, so the negative-control CTest can use a positive pass marker.

## Deviations from Plan

### Auto-fixed Issues

**1. Added distinct source test modes and fixed the wrong-oracle expected stage**
- **Found during:** Task 1
- **Issue:** The plan listed three focused source CTests, but the source session executable did not yet expose a distinct mode for each check; the wrong-oracle expected stage also needed to reflect the actual failed comparison.
- **Fix:** Added the focused modes to the session test, corrected the expected failure stage, and made detected wrong-oracle rejection a successful negative-control process result.
- **Files modified:** `tests/nesturbator_session.c`, `CMakeLists.txt`
- **Verification:** All focused snapshot CTests passed in the canonical run.
- **Committed in:** `f78aed3`

**2. Bound installed artifact identity after install-time archive transformation**
- **Found during:** Task 1
- **Issue:** Comparing the pre-install build-tree archive hash to the relocated installed archive failed because macOS `ranlib` changes archive bytes during installation.
- **Fix:** Validate the relocated archive against its exact post-install hash captured in the report and installed-file inventory.
- **Files modified:** `cmake/ValidateRequiredResults.cmake`
- **Verification:** The relocated route and identity controls passed; both archive hash fields matched their captured installed-file hashes.
- **Committed in:** `f78aed3`

**3. Corrected stale installed macOS host marker expectations**
- **Found during:** Task 1
- **Issue:** The host CTest passed, but stale timing/audio marker strings caused report publication to fail validation.
- **Fix:** Updated shell and CMake expectations to the fields emitted by the current host evidence check.
- **Files modified:** `tests/installed-consumer/relocate-consumer.sh`, `cmake/CheckMacOSHostEvidence.cmake`
- **Verification:** The required host evidence report was published and accepted during the full canonical run.
- **Committed in:** `f78aed3`

**Total deviations:** 3 necessary fixes. **Impact:** These changes make the planned evidence observable and validate the actual installed package identity without adding routes or changing the accepted core scope.

## Issues Encountered

- The default sandbox could not create the AVFAudio component needed by the native macOS host test. The focused route and final canonical `./scripts/check.sh` both passed with elevated sandbox execution.
- One earlier `process_tree_cleanup` run exceeded its four-second setup deadline; the isolated rerun and final canonical run passed.

## User Setup Required

None.

## Next Phase Readiness

All five snapshot requirements have source and relocated consumer evidence in the required local route. The phase verifier passed 5/5 roadmap truths. Standard-depth code review is clean, security has zero open threats, and Nyquist validation is compliant. The canonical report records `source_worktree=dirty` because pre-existing untracked files were preserved; it records source commit `f78aed302aac43c525abd640473129e67aef34e0` and exact installed artifact hashes. Phase 11 is complete; the next actor is the maintainer at the milestone audit boundary.

---
*Phase: 11-in-process-snapshot-capture-and-restore*
*Completed: 2026-11-05*
