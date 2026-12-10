---
phase: 18-save-retention-and-verification
plan: 02
subsystem: macos-host-diagnostics
tags: [appkit, diagnostics, retention, pruning, filesystem, fts, objective-c]

requires:
  - phase: 18-save-retention-and-verification
    provides: Phase 18 Plan 01 save surface and verify-save oracle
  - phase: 15-diagnostics-capture
    provides: bundle naming, private 0700 dirs, manifest status vocabulary, incomplete scan rules
provides:
  - Foundation-only LFHostDiagnosticsStore for bundle enumeration, classification, and pruning
  - Prune-before-create at both capture-start and failure-record creation (10-bundle cap)
  - Inspected-bundle protection via _inspectedDiagnosticsBundleURL
  - retention-prune and retention-prune-failure installed-player journeys
  - Retention unit matrix for ordering, protection, quarantine failure, absent root, and non-bundle preservation
affects: [phase-18-plan-03-delete-all, phase-19-product-boundary]

actuals:
  tokens: 13271
  tasks: 2
  commits: 2
plan_head_before: 714dc1053979a8d5661c3b36daa98f8c8d99e414
plan_head_after: 26ce4f2827dccb0031d478a211b80dc0526cc81f

tech-stack:
  added: []
  patterns:
    - "Retention policy lives in a Foundation-only store so it is unit-testable without AppKit"
    - "Rename a bundle to a hidden quarantine, delete physically with FTS_PHYSICAL, restore the name on failure"
    - "Prune before bundle creation so the bundle being created can never be selected"

key-files:
  created:
    - src/macos-host/LFHostDiagnosticsStore.h
    - src/macos-host/LFHostDiagnosticsStore.m
  modified:
    - src/macos-host/LFHostApplication.m
    - src/macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFHostDiagnosticsTests.m
    - tests/installed-macos-host/run-native-diagnostics.sh
    - tests/installed-macos-host/CMakeLists.txt

key-decisions:
  - "Prune to nine existing bundles before creation, so the absolute cap is 10 for both capture and failure records"
  - "Classify finalized only for status complete/stopped-at-limit with no INCOMPLETE marker; malformed manifests are incomplete"
  - "Delete whole bundles by rename-to-hidden-quarantine then FTS_PHYSICAL walk; restore the original name on a failed delete"
  - "Set _inspectedDiagnosticsBundleURL early from --test-inspected-bundle so a launch-time failure prune protects it deterministically"

patterns-established:
  - "Bundle enumeration requires a current-user real directory with no group/other bits and a private regular manifest.json"
  - "Pruning is silent; the driver records announcement delta and footer change and asserts both are zero/NO"
  - "The real Inspect action must populate the protected URL and fire the reveal recorder, or the retention journey fails"

requirements-completed: [RET-01, VER-01]

coverage:
  - id: D1
    description: "Capture start prunes older bundles to nine, protects the inspected bundle, and leaves exactly ten after the new bundle"
    requirement: RET-01
    verification:
      - kind: integration
        ref: "ctest -R native_diagnostics#retention-prune"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_store_finalized_before_incomplete"
        status: pass
    human_judgment: false
  - id: D2
    description: "Failure-record creation applies the same prune, and the ordering/protection/quarantine/absent-root/malformed/non-bundle matrix passes"
    requirement: RET-01
    verification:
      - kind: integration
        ref: "ctest -R native_diagnostics#retention-prune-failure"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_store_matrix"
        status: pass
    human_judgment: false
  - id: D3
    description: "Whole-bundle removal never leaves a half-deleted bundle under its real name, and non-bundle files, private non-bundle dirs, and the root survive"
    requirement: RET-01
    verification:
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_store_deletion_failure,lf_test_store_non_bundle_preservation"
        status: pass
      - kind: integration
        ref: "ctest -R native_diagnostics#retention-prune"
        status: pass
    human_judgment: false
  - id: D4
    description: "The canonical installed-player route proves pruning for both creation paths (VER-01 pruning half)"
    requirement: VER-01
    verification:
      - kind: integration
        ref: "ctest -R '^(host_diagnostics|native_diagnostics)$'"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-10
status: complete
---

# Phase 18 Plan 02: Diagnostics Retention Pruning Summary

**Starting a capture or recording an open failure now prunes older diagnostics bundles to a 10-bundle cap — oldest finalized first, incomplete only after, and never the bundle the user is inspecting.**

## Performance

- **Duration:** not measured (per-task durations were not captured this run)
- **Completed:** 2026-12-10
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments

- `LFHostDiagnosticsStore` (Foundation-only) enumerates real private bundle directories, classifies finalized vs incomplete through the bounded manifest read, and prunes oldest finalized bundles first, then incomplete bundles only after finalized exhaustion. Protected URLs are never removed and still count toward the cap.
- Pruning runs before both bundle-creation paths: capture start and failure-record creation. Each takes at most nine existing bundles so the absolute cap is ten after creation.
- Whole-bundle removal renames the bundle to a hidden quarantine, deletes it with an `FTS_PHYSICAL` walk that never follows symlinks, and restores the original name if deletion fails. Non-bundle files, private non-bundle directories, non-private directories, and the root are never touched.
- `retention-prune` and `retention-prune-failure` installed journeys seed twelve bundles plus a private non-bundle directory, assert the inspected oldest finalized bundle survives, assert exactly ten bundles remain, verify the new writer/failure bundle, and assert a zero announcement delta and no footer change.
- The unit matrix covers ordering, both protection cases, forced quarantine-deletion failure, absent/empty roots, malformed manifests, non-bundle preservation, and finalized classification.

## Task Commits

1. **Task 1: Capture-start prune, store, and inspected-bundle protection** — `ca2d15e` (feat)
2. **Task 2: Failure-path prune and the retention unit matrix** — `26ce4f2` (test)

## Files Created/Modified

- `src/macos-host/LFHostDiagnosticsStore.h` / `.m` — enumeration, finalization classification, oldest-first pruning, quarantine deletion
- `src/macos-host/LFHostApplication.m` — prune hook in `startDiagnosticsCapture` and `recordOpenFailure`, `_inspectedDiagnosticsBundleURL`, retention test modes, `--test-inspected-bundle`
- `src/macos-host/CMakeLists.txt` — add the store to the production source list
- `tests/installed-macos-host/LFHostDiagnosticsTests.m` — retention unit matrix
- `tests/installed-macos-host/run-native-diagnostics.sh` — seeded retention roots and the two retention journeys
- `tests/installed-macos-host/CMakeLists.txt` — link the store into `host_diagnostics`; journey-count note

## Decisions Made

- Prune to nine existing bundles before creation. That keeps the absolute cap at ten for both the capture and failure paths rather than special-casing only capture start.
- A bundle is finalized only when the manifest status is `complete` or `stopped-at-limit` and no `INCOMPLETE` marker exists. A malformed or unknown manifest classifies incomplete, so it can only be pruned after finalized exhaustion.
- Set the protected URL from `--test-inspected-bundle` at host start, before any launch-time open failure can prune, so the failure journey is deterministic. The capture journey additionally proves the real Inspect action populates it.

## Deviations from Plan

### Process deviations

**1. [Process] Task 2's failure path and failure journey landed in the Task 1 commit**
- **Found during:** Commit preparation
- **Issue:** Task 1 and Task 2 both edit `LFHostApplication.m` and `run-native-diagnostics.sh`. Per-hunk staging is unavailable in this executor, so a strict per-task split was not possible without reverting and re-applying work.
- **Fix:** Committed the store, both prune hooks, both journeys, and the build wiring together (`ca2d15e`); committed the retention unit matrix separately (`26ce4f2`). All code and tests are present and pass.
- **Impact:** No behavior gap. The failure path is covered by both its journey and the unit matrix; only the commit boundary shifted.

## Issues Encountered

None.

## User Setup Required

None.

## Next Phase Readiness

- RET-01 is delivered: at most ten bundles, oldest finalized first, inspected bundle protected, silent. VER-01 gains the pruning half.
- No new dependency, network, upload, or screen-capture surface was added. Delete-all remains in Plan 18-03 and can reuse the store enumeration.

---

*Phase: 18-save-retention-and-verification*
*Completed: 2026-12-10*

## Self-Check: PASSED

- Created files exist: `src/macos-host/LFHostDiagnosticsStore.h`, `src/macos-host/LFHostDiagnosticsStore.m`
- Commits exist on HEAD: `ca2d15e`, `26ce4f2`
