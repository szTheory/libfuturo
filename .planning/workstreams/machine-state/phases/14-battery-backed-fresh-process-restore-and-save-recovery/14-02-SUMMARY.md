---
phase: 14-battery-backed-fresh-process-restore-and-save-recovery
plan: "02"
subsystem: testing
tags: [installed-consumer, battery-backed, fresh-process, snapshot, save-recovery]
requires:
  - phase: 14-01
    provides: source battery A/B consumer and shared fresh-process supervisor contract
provides:
  - relocated installed public consumer for battery checkpoint capture and fresh-process restore
  - installed refusal-preservation matrix, wrong-oracle controls, and identity-bound report
affects: [14-03, 14-04, QUAL-03]
actuals:
  tokens: 15235
  tasks: 2
  commits: 4
tech-stack:
  added: []
  patterns: [public-api-only installed consumer, moved-prefix process isolation, supervisor-validated lifecycle evidence]
key-files:
  created: []
  modified:
    - tests/installed-consumer/nesturbator_session.c
    - tests/installed-consumer/relocate-consumer.sh
    - tests/installed-consumer/CMakeLists.txt
key-decisions:
  - "Keep installed A/B and wrong-oracle handlers in the separate relocated consumer, using only the installed public API."
  - "Use the supervisor's completion events in the outer report because it validates child markers and captures child output privately."
patterns-established:
  - "Process A closes the checkpoint and destroys its instance before Process B starts."
  - "Each refusal compares receiver continuation, complete media span, B-local generation, exact selected-save bytes, and acknowledgment."
requirements-completed: [SNAP-14, SNAP-15, SNAP-16, SAVE-09, SAVE-10, SNAP-17, QUAL-03]
coverage:
  - id: D1
    description: "The moved installed consumer completes A/B checkpoint restore, import-before-advance, R2/R3 custody, failed replacement, exact R2 readback, and literal full-span replay."
    requirement: SNAP-14
    verification:
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --battery-fresh-process-snapshot; report relocate-libfuturo-relocate.jzznAF.txt"
        status: pass
    human_judgment: false
  - id: D2
    description: "Installed B rejects every named malformed or mismatched checkpoint and preserves all selected-save state through repeated invalid input."
    requirement: SNAP-17
    verification:
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --battery-fresh-process-snapshot; report relocate-libfuturo-relocate.cZnayh.txt"
        status: pass
    human_judgment: false
  - id: D3
    description: "Installed wrong progress, video, audio, and full-media literals fail independently after a passing baseline, with selected R3 unchanged."
    verification:
      - kind: integration
        ref: "sh tests/installed-consumer/relocate-consumer.sh --battery-fresh-process-snapshot; report relocate-libfuturo-relocate.cZnayh.txt"
        status: pass
    human_judgment: false
commits: 4
plan_head_before: b3570bc987b0b64d9cb6fc958047d967c10211ce
plan_head_after: e48789825831c741ef0ed98fd3caa205ec4a7368
duration: 25 min
completed: 2026-11-07
status: complete
---

# Phase 14 Plan 02: Relocated Installed Battery Fresh-Process Consumer Summary

**The moved installed consumer now proves battery-backed checkpoint capture, fresh-process restore and save custody, including all named refusal cases and four isolated wrong-oracle controls.**

## Performance

- **Duration:** 25 min from the first recorded RED run (context loading preceded it)
- **Started:** 2026-11-07T18:30:59Z
- **Completed:** 2026-11-07T18:56:15Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments

- Added installed Process A and B handlers using the moved `libfuturo::libfuturo` target and public `lf_*` calls only. A captures R2, commits and reopens selected R3, closes the checkpoint, destroys its instance and exits; B imports R3 before positive work, restores R2, verifies its own generation and complete 8192-byte media span, then replays the literal frame 3 / tick 2144280 / RGB `5a5a5a` / 799 silent-sample oracle.
- Verified all 22 named B refusal rows, including zero and null-zero extents, malformed and wrong-identity envelopes, native corruption, and two consecutive invalid restores. Every row preserves continuation, full media, B-local generation, selected R3 bytes, and acknowledgment.
- Exercised a controlled pre-rename failure that preserves R3, then reopened and verified exact R2 identity, extent and payload before its acknowledgment advanced. Wrong progress, video, audio and full-media controls each failed at the intended oracle assertion after a passing baseline.
- Bound the run to the local Darwin arm64 moved-prefix route. The report records the installed package, library/core archives, CMake target files, consumer executable, supervisor and helper hashes separately from the source identity; checkout, build and staging paths were inaccessible during configure, build and execution.

## Task Commits

Each TDD task has a failing-test commit followed by its passing implementation commit:

1. **Task 1: Run the battery checkpoint and save selection journey from a moved package**
   - `7b2d9ad` — `test(14-02): add failing relocated battery consumer route`
   - `a7b7925` — `feat(14-02): run relocated installed battery journey`
2. **Task 2: Make installed B refusal and wrong-oracle controls independently decisive**
   - `f5c0859` — `test(14-02): require installed fresh-process oracle controls`
   - `e487898` — `feat(14-02): validate installed battery wrong-oracle controls`

## Files Created/Modified

- `tests/installed-consumer/nesturbator_session.c` — installed A/B lifecycle, public refusal preservation and wrong-oracle handlers.
- `tests/installed-consumer/CMakeLists.txt` — relocated battery supervisor CTest and fail-closed supervisor completion condition.
- `tests/installed-consumer/relocate-consumer.sh` — moved-prefix report parsing, CTest event normalization, lifecycle checks and wrong-oracle evidence.

## Verification

- Task 1: `sh tests/installed-consumer/relocate-consumer.sh --battery-fresh-process-snapshot` passed. Installed report: `build/check/relocation-reports/relocate-libfuturo-relocate.jzznAF.txt`; JUnit: `relocate-libfuturo-relocate.jzznAF-battery-fresh-process.junit.xml`.
- Task 2: the same exact command passed with the wrong-oracle child enabled. Installed report: `build/check/relocation-reports/relocate-libfuturo-relocate.cZnayh.txt`; JUnit: `relocate-libfuturo-relocate.cZnayh-battery-fresh-process.junit.xml`.
- TDD RED reports were classified `RED_EVIDENCE_OK` for both tasks. Task 2's report is `build/check/relocation-reports/relocate-libfuturo-relocate.oScm1f-battery-fresh-process.junit.xml`; the classifier record is `build/check/tdd-red-14-02-task2.json`.
- The final installed report contains separate `battery-oracle-baseline` and four `battery-oracle-control` rows. The supervisor validates the exact child markers and emits `event=supervisor-success` only after all child, refusal, order, timeout and cleanup checks pass.

## TDD Gate Compliance

| Task | RED | RED evidence | GREEN | Result |
|---|---|---|---|---|
| 1 | `7b2d9ad` | `RED_EVIDENCE_OK`; Process A failed because its planned installed entrypoint was absent | `a7b7925` | Exact relocated A/B route passed |
| 2 | `f5c0859` | `RED_EVIDENCE_OK`; normal A/B and refusal checks passed, then missing oracle-controls child failed | `e487898` | Exact relocated route plus all four wrong-oracle controls passed |

No TDD gate violations. No tests were skipped or left unrun.

## Decisions Made

- The supervisor captures child output and validates its exact A/B markers internally, so the CTest and report wrapper use the supervisor's final success event and its aggregate custody event as their outer evidence.
- Preserve the moved-prefix-only contract and existing public API; no library symbol, ABI, format, dependency or source-consumer change was needed.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Aligned relocated wrapper checks with supervisor output**
- **Found during:** Task 1
- **Issue:** CTest output contains numbered verbose prefixes, and the supervisor keeps consumer markers in child logs instead of forwarding them. The initial wrapper searched for unprefixed child markers in supervisor output and rejected a route whose exact child and lifecycle assertions had passed.
- **Fix:** Normalize CTest's numbered event lines, check the supervisor's success and ordered-custody events, and keep exact child-marker validation inside the supervisor.
- **Files modified:** `tests/installed-consumer/CMakeLists.txt`, `tests/installed-consumer/relocate-consumer.sh`
- **Verification:** The exact relocation command passed after the wrapper correction and emitted the moved-artifact report.
- **Committed in:** `a7b7925`

**Total deviations:** 1 auto-fixed wrapper issue.
**Impact on plan:** Kept the fail-closed route and artifact report intact; the supervisor remains responsible for checking exact child output, refusal counts, event order, status, timeout and cleanup.

## Issues Encountered

- The first red harness attempt used an unsupported CTest output option and stopped before the target ran. The option was corrected; the subsequent report showed the intended missing Process A behavior and passed the RED evidence classifier.
- A compile attempt exposed a missing test-only little-endian read helper needed to inspect installed envelope identity. It was added locally to the installed consumer and the full route then passed.

## User Setup Required

None.

## Next Phase Readiness

Plan 14-02 is complete and committed. Plan 14-03 may now consume the source and relocated installed evidence to build its fail-closed aggregation. Plans 14-03 and 14-04 were not started here.

## Self-Check

PASSED — summary exists, all four task commits are ancestors of HEAD, and both installed-route reports exist.

---
*Phase: 14-battery-backed-fresh-process-restore-and-save-recovery*
*Completed: 2026-11-07*
