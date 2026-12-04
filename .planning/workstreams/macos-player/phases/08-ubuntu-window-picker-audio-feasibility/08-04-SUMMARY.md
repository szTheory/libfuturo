---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "04"
subsystem: testing
tags: [python, ssm, ec2, offline-diagnostics]

requires: []
provides:
  - Offline delivery diagnostic recorder and validator
  - Bounded parser for sanitized bootstrap console markers
affects: [08-05-read-only-delivery-diagnosis, 08-06-gated-feasibility-attempt]

actuals:
  tokens: 12185
  tasks: 2
  commits: 6
plan_head_before: 2cd6e44aa5b581a099ae0d53ac6ecdf39e5bef1e
plan_head_after: 1ccc503dc4fdb21cffbc13e80dff48ed56d43306

tech-stack:
  added: []
  patterns: [bounded sanitized input, pinned evidence binding, exact marker allowlist]

key-files:
  created: [tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py]
  modified: [scripts/check-ubuntu-desktop-feasibility.py]

key-decisions:
  - "Treat delivery diagnosis as a timestamped observation snapshot; it cannot authorize or dispatch a later send."
  - "Bind invocation status and response code to the immutable attempt-3 v3 document, step, target, and result facts."
  - "Keep console output optional and non-authorizing; retain only one exact marker and its validated observation timestamp."

patterns-established:
  - "Offline CLI modes accept bounded sanitized JSON and never invoke process or network entry points."
  - "Ambiguous, malformed, absent, or freshness-unproven console markers remain inconclusive."

requirements-completed: []
coverage:
  - id: D1
    description: "Record and validate a bounded delivery diagnosis without changing invocation evidence or selecting a native candidate."
    verification:
      - kind: unit
        ref: "tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py"
        status: pass
      - kind: other
        ref: "python3 scripts/check-ubuntu-desktop-feasibility.py --preflight"
        status: pass
      - kind: other
        ref: "python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-attempt-3-evidence"
        status: pass
    human_judgment: false

duration: 29min
completed: 2026-12-03
status: complete
---

# Phase 8 Plan 04: Offline Delivery Diagnosis Summary

**A bounded offline diagnostic now binds eligibility to pinned attempt-3 facts, EC2 health, and a fresh heartbeat while retaining only fixed console markers.**

## Performance

- **Duration:** 29 minutes, measured from the first task commit to completion.
- **Started:** 2026-12-03T18:48:01-05:00 (first recorded task commit).
- **Completed:** 2026-12-03T19:17:37-05:00.
- **Tasks:** 2.
- **Files modified:** 2.

## Accomplishments

- Added offline record and validate modes for a separate, owner-only delivery diagnosis file. The record derives eligibility from the required observation fields and reports the first fixed blocker.
- Added a pure parser capped at 8 KiB. It accepts only exact bootstrap marker lines and emits fixed phase/state/exit fields; malformed, ambiguous, absent, or freshness-unproven data stays inconclusive.
- Kept optional console evidence independent of invocation, EC2, and heartbeat gates. Tests confirm it cannot rescue a missing or stale required signal.
- Bound invocation `Failed` and response `-1` to the immutable attempt-3 evidence, including the exact v3 document hash, target scope, command step, and null guest result.
- Confirmed all four historical evidence byte digests remained unchanged.
- Read 08-03 only as a historical input; it is not a DAG dependency for this offline plan.

## Task Commits

1. **Task 1 test:** `958540a` — add delivery diagnostic round-trip test.
2. **Task 1 implementation:** `69c66d1` — add offline delivery diagnostic modes.
3. **Task 2 test:** `8c3d7e9` — cover delivery diagnostic refusal controls.
4. **Task 2 implementation:** `302e335` — add bounded delivery console diagnostics.
5. **Review fix:** `00070a1` — reject invalid heartbeat times on blocked reads.
6. **Code review fix:** `1ccc503` — reject unhashable diagnostic fields without tracebacks.

## Checks Run

- Test command: PYTHONDONTWRITEBYTECODE=1 python3 tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py — passed all 14 tests, including zero process/network calls, tamper/refusal controls, marker validation, malformed/future/unhashable field rejection, and historical digest preservation.
- Preflight command: PYTHONDONTWRITEBYTECODE=1 python3 scripts/check-ubuntu-desktop-feasibility.py --preflight — passed with `aws_called=false`, `network_used=false`, and `gui_launched=false`.
- Attempt-3 validation command: PYTHONDONTWRITEBYTECODE=1 python3 scripts/check-ubuntu-desktop-feasibility.py --validate-native-attempt-3-evidence — passed; the immutable attempt remains blocked and candidate-unselected.
- Temporary fixture directories were automatically removed by the tests.

## Decisions Made

- The diagnosis is a snapshot only. A later operation needs its own fresh read and the separate approval gate in Plan 08-06.
- Console markers are optional evidence of bootstrap progress, never proof of desktop/audio readiness or authority to proceed.
- `HOST-13` and `QUAL-05` remain pending because this plan performs no live Ubuntu qualification.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Bind submitted invocation fields to pinned attempt-3 facts**
- **Found during:** Task 2 review.
- **Issue:** A fabricated `verified` invocation could disagree with the immutable attempt-3 status or response code.
- **Fix:** Parse and validate the pinned record's v3 document, service hash, step, target, dispatch/readback facts, terminal status, response code, and absent guest result; reject submitted status/code contradictions.
- **Files modified:** `scripts/check-ubuntu-desktop-feasibility.py`, `tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py`.
- **Verification:** Full offline suite, preflight, and immutable attempt-3 validator passed.
- **Committed in:** `302e335`.

**2. [Rule 1 - Bug] Reject malformed or future heartbeat timestamps on blocked records**
- **Found during:** Task 2 review.
- **Issue:** An earlier invocation or heartbeat blocker could return before validating a supplied malformed/future timestamp.
- **Fix:** Parse every non-null heartbeat timestamp and reject future values before deriving any blocker; add tests for unavailable and earlier-blocked observations.
- **Files modified:** `scripts/check-ubuntu-desktop-feasibility.py`, `tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py`.
- **Verification:** Full 13-test offline suite, preflight, and immutable attempt-3 validator passed.
- **Committed in:** `00070a1`.

**3. [Rule 1 - Bug] Reject unhashable JSON classification fields without a traceback**
- **Found during:** Independent code review on 2026-12-04.
- **Issue:** Arrays or objects in set-keyed fields raised an uncaught `TypeError` instead of the CLI's fixed blocked response.
- **Fix:** Require exact string types before set membership and add CLI regressions for arrays and objects across six classification fields.
- **Files modified:** `scripts/check-ubuntu-desktop-feasibility.py`, `tests/ubuntu-desktop-feasibility/delivery-diagnostic-test.py`.
- **Verification:** Full 14-test offline suite, preflight, and immutable attempt-3 validator passed.
- **Committed in:** `1ccc503`.

**Total deviations:** 3 auto-fixed (Rule 1).
**Impact on plan:** All three fixes close correctness gaps in the planned offline evidence contract; no live scope was added.

## Issues Encountered

Git required a narrowly scoped permission escalation to update its protected index for the two exact-path task commits. Only the plan-owned test and checker files were staged.

## User Setup Required

None. No external service, browser, GUI, or workstation action is required for this plan.

## Post-completion code review follow-up

The independent [code review](08-04-CODE-REVIEW.md) found that malformed unhashable JSON field values could escape the CLI's bounded error handling. This was fixed in `1ccc503`, covered by the 14-test offline suite, and recorded in the [review fix report](08-04-REVIEW-FIX.md). The fix changes only local validation behavior; it adds no cloud or guest operation.

## Next Phase Readiness

Plan 08-05 can collect only the reviewed read-only delivery signals and feed their sanitized results into this offline validator. The native feasibility decision remains blocked until all required signals are available; no SSM send, guest operation, or native acceptance occurred here.

---
*Phase: 08-ubuntu-window-picker-audio-feasibility*
*Completed: 2026-12-03*

## Self-Check: PASSED

- The checker, test file, and summary exist.
- All six plan implementation and fix commits are ancestors of the current branch.
- The measured plan implementation commit count is 6; the saved plan head is `1ccc503dc4fdb21cffbc13e80dff48ed56d43306`.
