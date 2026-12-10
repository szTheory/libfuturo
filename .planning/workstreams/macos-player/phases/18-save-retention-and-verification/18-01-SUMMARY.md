---
phase: 18-save-retention-and-verification
plan: 01
subsystem: macos-host-diagnostics
tags: [appkit, nssavepanel, atomic-publication, diagnostics, accessibility, python-verifier]

requires:
  - phase: 17-support-report-generation-and-copy
    provides: bundle-internal report.txt/report.json pair and the bounded private-read copy path
provides:
  - Foundation-only LFSupportReportExport with bounded private read and atomic pair publication
  - Game > Save Support Report… action and NSSavePanel seam with a single-owner in-flight guard
  - save-report-new / save-report-existing / save-cancel / save-failure installed-player journeys
  - diagnostics_evidence.py verify-save oracle and its accept/reject matrix
affects: [phase-18-rest, phase-19-product-boundary]

actuals:
  tokens: 25861
  tasks: 3
  commits: 3
plan_head_before: 5892e95ec2904e02549aa7630cbeef0669b67af3
plan_head_after: 09ee6f0

tech-stack:
  added: []
  patterns:
    - "Atomic pair publication: exclusive directory rename for a new folder, backup/rollback for an existing folder"
    - "Test-only publication failure seam consumed once per call"
    - "Standalone saved-pair verification distinct from the bundle verifier"

key-files:
  created:
    - src/macos-host/LFSupportReportExport.h
    - src/macos-host/LFSupportReportExport.m
  modified:
    - src/macos-host/LFHostApplication.m
    - src/macos-host/CMakeLists.txt
    - tests/installed-macos-host/LFHostDiagnosticsTests.m
    - tests/installed-macos-host/diagnostics_evidence.py
    - tests/installed-macos-host/test_diagnostics_evidence.py
    - tests/installed-macos-host/run-native-diagnostics.sh
    - tests/installed-macos-host/CMakeLists.txt

key-decisions:
  - "Publish a new destination folder with one renamex_np(..., RENAME_EXCL) so the pair is all-or-nothing"
  - "Replace an existing folder with staged temps plus hidden backups and roll back on any failure"
  - "Treat the NSSavePanel result as a folder path (create when absent, reuse an existing real directory), per the approved research correction"
  - "Resolve the journey's source bundle from a test-only save-source progress record instead of an assumed single bundle, because the active-capture check adds a second bundle"

patterns-established:
  - "Pair publication never re-serializes the report: it copies the exact bounded private bytes"
  - "A second save invocation while the panel is open is ignored; the panel is the only in-flight state"
  - "Every save outcome announces at NSAccessibilityPriorityMedium and never presents an NSAlert"

requirements-completed: [SHR-02, VER-01]

coverage:
  - id: D1
    description: "Save the report pair into a new, created folder; byte-identical pair; source bundle unchanged; exact success announcement"
    requirement: SHR-02
    verification:
      - kind: integration
        ref: "ctest -R native_diagnostics#save-report-new"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_export_new_folder"
        status: pass
    human_judgment: false
  - id: D2
    description: "Replace an existing folder atomically; cancel writes nothing; a forced failure preserves the prior pair and leaves no staged or backup file"
    requirement: SHR-02
    verification:
      - kind: integration
        ref: "ctest -R native_diagnostics#save-report-existing,save-cancel,save-failure"
        status: pass
      - kind: unit
        ref: "tests/installed-macos-host/LFHostDiagnosticsTests.m#lf_test_export_existing_folder,symlink,regular-file,forced-failure"
        status: pass
    human_judgment: false
  - id: D3
    description: "Save enablement from the bounded pair read, medium-priority announcements with no NSAlert, last-used folder reuse, and the verify-save accept/reject matrix"
    requirement: VER-01
    verification:
      - kind: unit
        ref: "ctest -R host_diagnostics#lf_test_export_pair_readability"
        status: pass
      - kind: unit
        ref: "ctest -R diagnostics_evidence_contract#SavedPairContractTests"
        status: pass
      - kind: integration
        ref: "ctest -R native_diagnostics#save-report-new,save-report-existing"
        status: pass
    human_judgment: false

duration: not-measured
completed: 2026-12-10
status: complete
---

# Phase 18 Plan 01: Save, Retention, and Verification Summary

**A user can save the finalized report.txt/report.json pair into a chosen folder with exact confirmation, atomic replacement, and no partial artifacts on cancel or failure — proven end-to-end by the installed player and a standalone saved-pair verifier.**

## Performance

- **Duration:** not measured (per-task durations were not captured this run)
- **Completed:** 2026-12-10T19:49Z
- **Tasks:** 3
- **Files modified:** 9

## Accomplishments

- `LFSupportReportExport` (Foundation-only) reads the pair through the bounded private check and publishes it: a new folder via one exclusive directory rename, an existing folder via staged temps + hidden backups with rollback; symlink and non-directory destinations are rejected without writing.
- `Game > Save Support Report…` with an `NSSavePanel` seam, a single-owner in-flight guard, and exact `NSAccessibilityPriorityMedium` announcements. Save is enabled only while both report files pass the bounded read, stays enabled for an earlier report while a new capture records, and a disabled invocation says so without I/O.
- Four installed-player journeys (`save-report-new`, `save-report-existing`, `save-cancel`, `save-failure`) assert filesystem truth: byte-identical pair, exact entry set, prior-pair preservation, no staged/backup file, unchanged source digest/mtime, and the exact announcement string.
- `diagnostics_evidence.py verify-save` validates a standalone saved pair (entries, bounds, timing when fully included, schema, privacy) with a 22-case accept/reject unit matrix; both successful journeys run it.

## Task Commits

1. **Task 1: Save a completed report pair to a new folder end-to-end** — `958ddae` (feat)
2. **Task 2: Replace an existing folder atomically; prove cancel and failure leave no partial pair** — `3be49fc` (feat)
3. **Task 3: Save menu state, exact announcements, and the verify-save reject matrix** — `09ee6f0` (feat)

## Files Created/Modified

- `src/macos-host/LFSupportReportExport.h` / `.m` — bounded private read and atomic pair publication
- `src/macos-host/LFHostApplication.m` — Save menu item, panel seam, save/complete methods, test modes and save drivers
- `src/macos-host/CMakeLists.txt` — add the export source to the production source list
- `tests/installed-macos-host/LFHostDiagnosticsTests.m` — publication, rejection, cleanup, and readability unit tests
- `tests/installed-macos-host/diagnostics_evidence.py` — `verify-save` and the standalone report validator
- `tests/installed-macos-host/test_diagnostics_evidence.py` — saved-pair accept/reject matrix
- `tests/installed-macos-host/run-native-diagnostics.sh` — four save journeys
- `tests/installed-macos-host/CMakeLists.txt` — link the export source into `host_diagnostics`; journey-count note

## Decisions Made

- Treat the `NSSavePanel` result as the destination folder path (create when absent, reuse an existing directory), per the approved research correction; no AppKit directory-selection mode exists.
- New folder publishes with one `renamex_np(..., RENAME_EXCL)`; an existing folder uses staged temps plus hidden backups and rolls back on any failure so the end state is the old pair or the new pair.
- The journey resolves its source bundle from a test-only `save-source:` progress record rather than a single-bundle assumption, because the active-capture check legitimately creates a second bundle.

## Deviations from Plan

### Auto-fixed / process notes

**1. [Process] TDD Task 2 tests are characterization, not RED-first**
- **Found during:** Task 2
- **Issue:** The tracer Task 1 necessarily delivered `LFSupportReportExport` with both the new-folder and existing-folder publication paths plus the forced-failure seam, so writing Task 2's unit tests afterward produced immediate green tests rather than a failing RED step.
- **Fix:** Wrote the full unit matrix (new, existing, symlink destination, regular-file destination, symlinked final file, forced-failure cleanup) as regression locks and ran them; recorded the limitation here rather than fabricating RED evidence.
- **Impact:** No behavior gap; the tests are real and pass. Future planner note: keep the helper's existing-folder path for the expansion task so its tests can start RED.

**2. [Scope] Existing-folder publication landed in Task 1**
- **Found during:** Task 1
- **Issue:** Task 1's action described only the new-folder path, but the acceptance criteria required an existing real directory to be reused and Task 2 extends the same file.
- **Fix:** Implemented the existing-folder publication in the helper during Task 1; Task 2 added its tests and journeys.
- **Impact:** Slightly larger Task 1 commit; no scope creep beyond SHR-02.

## Issues Encountered

- Two unit assertions tripped the `LF_CHECK` macro because array literals contain top-level commas; wrapped the conditions in parentheses.
- The saved-pair symlink test initially left a `report-real.json` entry that the entry allowlist rejected before the symlink read; switched the symlink target outside the folder so the symlink-rejection path is exercised.
- One combined `ctest` invocation showed a transient failure in the unchanged `copy-report-failure` journey (`app terminated before writing its result`, in-app assertion at phase 0). It passed on 5 of 6 isolated and combined runs; the failing assertion is in pre-existing open-failure alert code untouched by this plan. Recorded as an intermittent native-journey flake, not a save regression; not reproduced on three subsequent isolated runs.

## User Setup Required

None.

## Next Phase Readiness

- SHR-02 is delivered; VER-01 gains the save half. No new dependency, network, upload, or screen-capture surface was added.
- Retention pruning (18-02) and delete-all (18-03) remain; they extend the same `--test-diagnostics` mode table and journey script without touching the save surface.

---
*Phase: 18-save-retention-and-verification*
*Completed: 2026-12-10*

## Self-Check: PASSED

- Created files exist: `src/macos-host/LFSupportReportExport.h`, `src/macos-host/LFSupportReportExport.m`
- Commits exist on HEAD: `958ddae`, `3be49fc`, `09ee6f0`
