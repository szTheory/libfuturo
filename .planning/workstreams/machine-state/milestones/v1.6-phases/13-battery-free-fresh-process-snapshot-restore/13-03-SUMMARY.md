---
phase: 13-battery-free-fresh-process-snapshot-restore
plan: 03
subsystem: testing
tags: [c, snapshots, fresh-process, nesturbator]

# Dependency graph
requires:
  - phase: 13-02
    provides: Source and relocated installed Process A/B lifecycle around a caller-owned checkpoint.
provides:
  - Per-case snapshot identity and malformed-input refusal evidence in source and installed Process B.
  - Same-length battery-free content identity control with literal receiver continuation after refusal.
  - Named installed refusal rows retained in the relocation consumer report.
affects: [13-04 fail-closed report validation, fresh-process snapshot evidence]

# Actuals
actuals:
  tokens: 5867
  tasks: 2
  commits: 3

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Named status and continuation rows are checked by the process supervisor and retained in the installed report.
    - The source-only private restore-attempt seam records pre-native identity refusal; installed evidence stays at the public API boundary.

key-files:
  created:
    - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-03-SUMMARY.md
    - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-03-RED-source.json
    - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-03-RED-installed.json
    - .planning/workstreams/machine-state/phases/13-battery-free-fresh-process-snapshot-restore/13-03-installed-relocation-report.txt
  modified:
    - tests/nesturbator_session.c
    - tests/installed-consumer/nesturbator_session.c
    - tests/nesturbator_fresh_process_supervisor.sh
    - tests/installed-consumer/relocate-consumer.sh

key-decisions:
  - "Only the source consumer reports native restore-attempt deltas; the installed consumer reports public status and continuation results."
  - "Use a one-byte CHR change in the generated battery-free NROM fixture for the same-length content identity control."
  - "Keep pinned-core validate-before-apply behavior as the native payload corruption safety guarantee; add no envelope checksum or clone rollback."

patterns-established:
  - "Each refused candidate restores the subject and control baselines, checks the expected status, then compares literal frame, tick, full video, and audio continuation."
  - "The supervisor requires one named result per case before accepting Process B and forwards those rows to the installed relocation report."

requirements-completed:
  - SNAP-11
  - SNAP-12

coverage:
  - id: D1
    description: Both fresh-process routes refuse wrong build, profile, configuration/options, native format, and same-length different-content identity while preserving literal receiver continuation.
    requirement: SNAP-11
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^nesturbator_fresh_process_snapshot$' (source Process B); see 13-03-source-fresh-process.log"
        status: pass
      - kind: integration
        ref: "./tests/installed-consumer/relocate-consumer.sh --fresh-process-snapshot; see 13-03-installed-relocation-report.txt"
        status: pass
    human_judgment: false
  - id: D2
    description: Both routes distinguish truncated envelopes from full-length corrupted native payloads and refuse malformed, short, oversized, and overflowing extents without changing receiver continuation; exact valid extent restores.
    requirement: SNAP-12
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^nesturbator_fresh_process_snapshot$' (source Process B); see 13-03-source-fresh-process.log"
        status: pass
      - kind: integration
        ref: "./tests/installed-consumer/relocate-consumer.sh --fresh-process-snapshot; see 13-03-installed-relocation-report.txt"
        status: pass
    human_judgment: false

# Metrics
duration: 20 min
completed: 2026-11-06
status: complete
---

# Phase 13 Plan 03 Summary

**Fresh-process snapshot identity and malformed-input refusals now preserve the receiver through both source and relocated installed consumers.**

## Performance

- **Duration:** about 20 minutes
- **Tasks:** 2
- **Files changed:** 4 source and harness files

## Accomplishments

- Added named refusal cases for LibFuturo/core build, profile, effective configuration/options, format, content identity, continuation metadata, and input extent bounds.
- After every refusal, independently advanced the receiver and control to the literal frame 3, tick 2,144,304, video, and audio oracle.
- Verified 26 named cases in the installed Process B report. The generated alternate NROM remains battery-free and route-eligible, is 24,592 bytes like the original, and has a different SHA-256 digest.
- The source route's private counter records zero native restore attempts for identity and extent preflight failures, and one for the full-length corrupted native payload. The installed route makes no internal guard or native-entry claim.

## TDD Evidence

- **RED, source:** The focused CTest reached successful Process A and B exits, then failed the new supervisor assertion because Process B lacked the `valid_exact_extent` result row. The persisted JUnit report and record passed `gsd_run check tdd-red-evidence` with `RED_EVIDENCE_OK`.
- **RED, installed:** A unittest wrapper ran the real relocation consumer and failed on the missing installed Process B result row; the supervisor confirmed both child processes exited successfully before the expected refusal-evidence failure. Its persisted record also passed the GSD RED evidence check.
- **GREEN:** The final focused source CTest passed, and the relocated installed consumer completed with all 26 case rows and one content-control row in its report.
- **Refactor:** None needed.

The raw RED records are [source JSON](13-03-RED-source.json), [source JUnit](13-03-RED-source.xml), [installed JSON](13-03-RED-installed.json), and [installed unittest output](13-03-RED-installed.txt). The GREEN source output and installed report are [source CTest output](13-03-source-fresh-process.log) and [installed relocation report](13-03-installed-relocation-report.txt).

## Task Commits

1. **RED evidence gate:** `b417dd5` (`test(13-03): require fresh-process refusal result markers`)
2. **Source refusal matrix:** `265f5e2` (`feat(13-03): prove source fresh-process snapshot refusals`)
3. **Installed refusal matrix and report rows:** `cdc3cb0` (`feat(13-03): prove installed fresh-process snapshot refusals`)

## Files Created/Modified

- `tests/nesturbator_session.c` — source matrix, SHA-256 content control, and private native-attempt assertions.
- `tests/installed-consumer/nesturbator_session.c` — public API matrix and per-case installed result/status output.
- `tests/nesturbator_fresh_process_supervisor.sh` — requires each case and the battery-free content-control row before accepting Process B.
- `tests/installed-consumer/relocate-consumer.sh` — retains named rows in the installed relocation report.
- The linked RED/GREEN evidence files preserve the actual reports and test records for this plan.

## Decisions Made

- The source test alone attributes digest-preflight ordering using the private restore-attempt counter. Installed proof remains limited to public refusal status and unchanged continuation.
- A changed CHR byte preserves the selected generated NROM's structure and battery-free flag while producing the same content length and a distinct digest.
- Full-length native payload corruption continues to rely on the exact pinned Nesturbator loader's validate-before-apply guarantee.

## Deviations from Plan

### Auto-fixed Issues

**1. Rule 2 - Missing Critical: per-case report integration**
- **Found during:** Task 2 (installed refusal matrix)
- **Issue:** The plan named the two consumer C files, but the installed acceptance criterion also requires every named status/result in the consumer report. The existing supervisor discarded child output rows.
- **Fix:** The shared supervisor validates and forwards every required case row, and the relocation script stores those rows with the installed report.
- **Files modified:** `tests/nesturbator_fresh_process_supervisor.sh`, `tests/installed-consumer/relocate-consumer.sh`
- **Verification:** Both source CTest and relocated installed consumer passed with all expected rows; the installed report has 26 case rows and one content-control row.
- **Committed in:** `cdc3cb0`

**Total deviations:** 1 auto-fixed (missing critical integration)
**Impact on plan:** Added only the reporting path needed to make the planned installed evidence complete and consumable by Plan 13-04.

## Issues Encountered

- The first installed RED record used a class-qualified unittest target that the evidence checker did not match to the emitted method name. Updating the record to the exact emitted method name produced `RED_EVIDENCE_OK`; the underlying run was unchanged.

## User Setup Required

None.

## Next Phase Readiness

- Plan 13-03 is complete. The named per-case rows are ready for Plan 13-04's fail-closed report validator.
- The source focused CTest and relocated installed consumer were both run after the final relevant changes. Broader phase checks remain for their planned phase gate.

## Self-Check: PASSED

- All four modified source/harness files, the summary, and the linked RED/GREEN evidence artifacts exist.
- `gsd_run check evaluation-scope --plan 13-03 --commits-only --raw --ws machine-state` resolved the three task commits on this branch with no missing or unreachable commits.
- Final source CTest, relocated installed consumer, shell syntax, and whitespace checks passed.

---
*Phase: 13-battery-free-fresh-process-snapshot-restore*
*Plan: 03*
*Completed: 2026-11-06*
