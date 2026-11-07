---
phase: 13-battery-free-fresh-process-snapshot-restore
plan: 02
subsystem: machine-state
tags: [snapshot, process-restart, installed-consumer, nesturbator]
requires:
  - phase: 13-01
    provides: Stable snapshot identity, source Process A/B consumer, and bounded shared lifecycle supervisor.
provides:
  - Relocated installed public Process A/B snapshot restore proof.
  - Shared source and relocated lifecycle supervision with checkpoint byte verification.
  - Canonical bounded CTest entry for source fresh-process snapshot restore.
affects: [phase-13, snapshot-qualification, installed-consumer]
actuals:
  tokens: 3614
  tasks: 2
  commits: 2
tech-stack:
  added: []
  patterns:
    - Reuse one lifecycle supervisor across source and relocated installed consumers.
    - Let the supervisor hash installed-consumer checkpoint bytes across Process B while the consumer uses only the public API.
key-files:
  created:
    - cmake/ExpectNesturbatorFreshProcessSnapshot.cmake
  modified:
    - CMakeLists.txt
    - tests/installed-consumer/nesturbator_session.c
    - tests/installed-consumer/relocate-consumer.sh
    - tests/nesturbator_fresh_process_supervisor.sh
key-decisions:
  - "Keep file hashing in the shared host supervisor for the installed consumer; the installed route verifies exact byte length through its public consumer and avoids a private crypto helper dependency."
patterns-established:
  - "Source and installed routes call the same bounded A/B lifecycle supervisor while resolving their consumer and package paths independently."
requirements-completed: [SNAP-09, SNAP-13, QUAL-02]
coverage:
  - id: D1
    description: "The relocated installed public consumer captures in A, closes and destroys before exit, then restores the checkpoint in fresh process B and matches the fixed literal continuation; a wrong oracle is rejected."
    requirement: SNAP-09
    verification:
      - kind: integration
        ref: "./tests/installed-consumer/relocate-consumer.sh --fresh-process-snapshot"
        status: pass
    human_judgment: false
  - id: D2
    description: "The relocated proof runs with checkout, build, and staging unavailable and records moved package, consumer, supervisor, and helper identities with matching checkpoint hashes before and after B."
    requirement: QUAL-02
    verification:
      - kind: integration
        ref: "./tests/installed-consumer/relocate-consumer.sh --fresh-process-snapshot"
        status: pass
    human_judgment: false
  - id: D3
    description: "The source fresh-process lifecycle uses the shared supervisor through the required bounded CTest wrapper and fails on supervisor errors or missing success evidence."
    requirement: SNAP-13
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^nesturbator_fresh_process_snapshot$' --output-on-failure"
        status: pass
    human_judgment: false
duration: 15min
completed: 2026-11-06
status: complete
---

# Phase 13 Plan 02: Relocated Installed Fresh-Process Snapshot Restore Summary

**The relocated installed consumer now restores a host checkpoint in a fresh process through the shared bounded A/B supervisor and fixed continuation oracle.**

## Performance

- **Duration:** 15 min
- **Started:** 2026-11-06T13:43:43Z
- **Completed:** 2026-11-06T13:58:18Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Added installed-consumer Process A/B modes using the public `lf_*` API, the same generated battery-free fixture/configuration, and the fixed frame, tick, video, and audio continuation oracle.
- Extended the shared supervisor to verify checkpoint length and SHA-256 before B and again after B; the installed consumer reports exact lengths without acquiring a private crypto dependency.
- Added the relocated package route. Its report records successful A/B exits, wrong-oracle rejection, artifact hashes, and matching 5,290-byte checkpoint digests while checkout, build, and staging paths are unavailable.
- Registered the shared source lifecycle under `nesturbator_fresh_process_snapshot` through a bounded CMake wrapper that requires explicit supervisor-success evidence.

## Task Commits

Each task was committed atomically:

1. **Task 1: Run installed public Process A and B through the shared supervisor** — `88edeb7` (`feat`)
2. **Task 2: Expose the source lifecycle as the canonical quick CTest** — `2e8e625` (`test`)

## Files Created/Modified

- `tests/installed-consumer/nesturbator_session.c` — public Process A capture and fresh Process B restore modes with the literal oracle and wrong-oracle control.
- `tests/installed-consumer/relocate-consumer.sh` — moved-package lifecycle run and artifact-bound report fields.
- `tests/nesturbator_fresh_process_supervisor.sh` — shared close/reopen byte checks, including before/after B hashes.
- `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake` — bounded source-test wrapper with nonzero and success-marker enforcement.
- `CMakeLists.txt` — registers the source lifecycle test through the wrapper.

## Decisions Made

- Keep exact file hashing in the host supervisor for the installed route. The public consumer checks the checkpoint length, while the supervisor independently checks SHA-256 before and after B without adding a private crypto dependency to the downstream test consumer.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] Register the wrapper in the root CMake test list**
- **Found during:** Task 2 (Expose the source lifecycle as the canonical quick CTest)
- **Issue:** The task file list omitted `CMakeLists.txt`, but the acceptance criteria require the existing CTest name to invoke the new shared-supervisor wrapper.
- **Fix:** Updated the root CMake registration to pass the built session executable to the wrapper.
- **Files modified:** `CMakeLists.txt`
- **Verification:** `ctest --test-dir build/check -R '^nesturbator_fresh_process_snapshot$' --output-on-failure` passed.
- **Committed in:** `2e8e625` (Task 2 commit)

---

**Total deviations:** 1 auto-fixed (1 missing critical integration file).
**Impact on plan:** Required to expose the planned wrapper under the canonical CTest name; no scope expansion.

## Issues Encountered

None. Shell syntax, source CTest, and the relocated installed route passed.

## User Setup Required

None — no external service configuration is required.

## Next Phase Readiness

Plan 13-02 is complete. Plan 13-03 can proceed with the next refusal and preservation coverage; Phase 13 remains in progress. No hosted CI, hardware, release, publication, or sibling-repository work was performed.

---
*Phase: 13-battery-free-fresh-process-snapshot-restore*
*Completed: 2026-11-06*

## Self-Check: PASSED

- Required created artifact exists: `cmake/ExpectNesturbatorFreshProcessSnapshot.cmake`.
- Both task commits are present on this branch.
- Relocated consumer acceptance and source CTest passed after the final code change.
- Structured coverage classifies all three deliverables as agent-verifiable with passing evidence.
