---
phase: 03-game-progress-across-process-restart
plan: 03
subsystem: testing
tags: [C, nesturbator, save-envelope, process-restart, cmake-ctest]

requires:
  - phase: 03-02
    provides: Public media import, loaded-span metadata, and serialized per-instance media calls.
provides:
  - Bounded fixed-endian host save envelopes with exact post-rename payload/generation acknowledgments.
  - Required local writer, failed-update, and fresh-restorer process evidence for the pinned MMC1 fixture.
affects: [phase-4, save-recovery, conformance]

actuals:
  tokens: 11058.5
  tasks: 2
  commits: 3
plan_head_before: 1547408984fb0a445af8fa7b49774ee40bcdadee
plan_head_after: c48998911583d19466a2eec79373cdec52dc9615

tech-stack:
  added: []
  patterns:
    - Fixed-endian host envelope parsing validates bounds and exact total file length before import.
    - A unique same-directory stage and successful rename define the ordinary local commit point.

key-files:
  created: []
  modified:
    - tests/nesturbator_session.c
    - cmake/ExpectNesturbatorSaveRestart.cmake
    - CMakeLists.txt
    - scripts/check.sh
    - docs/nesturbator-seams.md

key-decisions:
  - "Keep file identity and commit policy in the host consumer; source guest generation is not a durable host revision."
  - "Limit the recovery claim to sequential writers, ordinary process relaunch, and a controlled pre-rename failure."

patterns-established:
  - "A save acknowledgment is issued only after rename and references the exact copied bytes and captured guest generation."
  - "Required process evidence runs through the canonical local check route and checks exact fixture and recovery markers."

requirements-completed: [SAVE-03, SAVE-04, REAL-02]
coverage:
  - id: D1
    description: "A fresh process restores the committed game-written MMC1 bytes and observes the independent continuation after an ordinary writer exit."
    requirement: SAVE-03
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_save_restart writer/failure/restorer route and continuation marker"
        status: pass
    human_judgment: false
  - id: D2
    description: "A successful acknowledgment names the exact copied payload and source generation, while an injected pre-rename failure preserves the prior commit and acknowledgment."
    requirement: SAVE-04
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_save_restart exact acknowledgment, byte-identical repeated commit, and failed-write recovery markers"
        status: pass
    human_judgment: false
  - id: D3
    description: "The real save fixture's generated identity and digest are checked and recorded with its rights and generation inputs."
    requirement: REAL-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_save_restart fixture digest marker"
        status: pass
      - kind: other
        ref: "docs/nesturbator-save-fixture.md — generator inputs, content identity, digest, and rights"
        status: pass
    human_judgment: false

duration: 18min
completed: 2026-11-01
metrics:
  duration: 18min
  completed: 2026-11-01
status: complete
---

# Phase 3 Plan 3: Save Commit and Fresh-Process Recovery Summary

**Host saves now use bounded envelopes committed by same-directory rename, with exact acknowledgments and fresh-process recovery after a controlled pre-rename failure.**

## Performance

- **Duration:** 17 min 42 sec
- **Started:** 2026-11-01T12:48:20Z
- **Completed:** 2026-11-01T13:06:02Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Added a bounded fixed-endian envelope parser and same-directory staging writer; successful acknowledgments follow rename and name the exact copied bytes and captured guest generation.
- Proved byte-identical repeated commits, preservation of the previous file and acknowledgment after an injected prefix-write failure, and recovery/continuation in a fresh process.
- Registered the process route as required in CTest and `./scripts/check.sh`, and documented the measured MMC1 save mapping, fixture identity, and bounded recovery scope.

## Task Commits

1. **Task 1 RED: Add the pre-rename recovery assertion** — `7e20ac0` (`test`)
2. **Task 1 GREEN: Persist exact save envelopes and recover the previous commit** — `c08e8cf` (`feat`)
3. **Task 2: Document measured save restart and failure scope** — `c489989` (`docs`)

The summary commit and the final state/roadmap commit follow the production commits.

## Files Created/Modified

- `tests/nesturbator_session.c` — bounded envelope serialization/parsing, exact acknowledgment, repeated commit, failure injection, and writer/update/restorer modes.
- `cmake/ExpectNesturbatorSaveRestart.cmake` — ordered fixture, writer, failed-update, and fresh-restorer process driver.
- `CMakeLists.txt` — required process-level CTest and explicit timeout.
- `scripts/check.sh` — required-test discovery and exact save/restart markers.
- `docs/nesturbator-seams.md` — runtime span mapping, fixture identity, process evidence, and limits.

## Decisions Made

- Keep content/configuration identity, serialization, file staging, and durable acknowledgment in the host consumer; the core's guest-write generation is not a host revision.
- Treat same-directory rename as the commit point only for this ordinary local process flow, with one serialized writer and no broader recovery guarantee.

## Test Results

- **RED:** The new `nesturbator_save_restart` target ran before implementation and exited 8 because its required old-commit recovery assertion was absent; the writer and two restorers already passed. `gsd_run check tdd-red-evidence` returned `RED_EVIDENCE_OK` for `build/check/tdd-red-03-03-task1.json` and its JUnit report.
- **GREEN:** The focused `nesturbator_save_restart` CTest passed after implementation.
- `./scripts/check.sh` passed after Task 1 and after Task 2; each run configured and built the local targets and passed all 10 required CTests, including the fixture digest, successful save, failed update, fresh restore, existing negative controls, and other required checks.
- The final closeout `./scripts/check.sh` also passed after summary, state, roadmap, and requirements updates; all 10 required CTests passed again.
- `git diff --check` passed for the implementation and documentation changes.

## TDD Notes

Task 1 used a test-first RED commit followed by the implementation commit. The project's `workflow.tdd_mode` is false, so this summary does not claim phase-wide RED-commit gate enforcement. No separate refactor was useful after GREEN.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Match CTest's aligned test numbers in the canonical aggregator**
- **Found during:** Task 1 canonical verification
- **Issue:** Adding the tenth required CTest caused CTest 4.4 to right-align test numbers with extra spaces; both required-test discovery and result checks expected exactly one space and rejected valid output.
- **Fix:** Allow one or more spaces before `#` in both canonical matchers while retaining the exact test-name and passing-result checks.
- **Files modified:** `scripts/check.sh`
- **Verification:** `./scripts/check.sh` passed with all 10 required CTests and the exact save markers.
- **Committed in:** `c08e8cf`

**Total deviations:** 1 auto-fixed (Rule 1)
**Impact on plan:** The matcher correction was required for the newly added test to run and aggregate; no scope was added.

## Issues Encountered

The first focused harness attempt placed its generated fixture beside the save file, so the temporary-file cleanup assertion saw the fixture as an extra entry. The driver now places the save in a child `storage` directory; the focused and canonical tests then passed.

## User Setup Required

None.

## Next Phase Readiness

Phase 3's real save/restart and controlled pre-rename recovery plan is complete. Phase 4 has not been started. The open CORE-03 broad parser-input gap remains a milestone-close follow-up; hosted CI, hardware, other targets, and crash or power-loss recovery remain outside this evidence.

---
*Phase: 03-game-progress-across-process-restart*
*Completed: 2026-11-01*

## Self-Check: PASSED

- The summary file exists at the expected phase path.
- Task commits `7e20ac0`, `c08e8cf`, and `c489989`, plus summary commit `637c9aa`, are ancestors of the current HEAD.

## Execution Guard Note

The guard invocation immediately before appending the self-check passed, but its non-absolute-root fallback diagnostic differed from the supplied guard text. The pinned and actual roots still matched. This was caught during closeout; all remaining writes and commits use the supplied guard verbatim.
