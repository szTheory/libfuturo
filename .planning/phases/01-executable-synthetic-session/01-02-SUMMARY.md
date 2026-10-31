---
phase: 01-executable-synthetic-session
plan: "02"
subsystem: build-integration
tags: [C17, CMake, CTest, FetchContent, nesturbator]

requires:
  - phase: 01-executable-synthetic-session
    provides:
      - Public C SDK and synthetic consumer from Plan 01-01
provides:
  - Exact public nesturbator source pin built as an embedded static library
  - Required C create/destroy probe with source identity marker
  - Source-grounded compatibility and adapter seam map
affects: [01-03, phase-02-real-core-session, phase-03-game-progress]

actuals:
  tokens: 3367
  tasks: 2
  commits: 3
commits: 3
plan_head_before: d989904595a695cacad523dc5d6b0edf7b550b88
plan_head_after: 986bf9cfbb69c1e3b64ceacea098388e34c7ef33

tech-stack:
  added: [Pinned CMake FetchContent dependency, CTest lifecycle probe]
  patterns:
    - Verify embedded source origin and full commit before using its target
    - Require a project-owned public-header consumer lifecycle marker

key-files:
  created:
    - cmake/NesturbatorProbe.cmake
    - tests/nesturbator_probe.c
    - docs/nesturbator-seams.md
  modified:
    - CMakeLists.txt
    - scripts/check.sh

key-decisions:
  - "Use only public nesturbator commit 2338608ab184f040620a30d17756f5e06a42d4e3 through the embedded static target."
  - "Keep this probe to create/destroy; frame, output, and durable-save behavior remain later acceptance work."
  - "Treat source API, binary ABI, core behavior, persistent media, and snapshot compatibility as separate claims."

patterns-established:
  - "An exact-source lifecycle probe checks the acquired public revision and exercises the public C ownership boundary."

requirements-completed:
  - SPEC-02

coverage:
  - id: D1
    description: The exact pinned static library builds and the public C probe creates and destroys an owned instance with a distinct source identity marker.
    requirement: SPEC-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest nesturbator_probe; pinned SHA and lifecycle marker"
        status: pass
    human_judgment: false
  - id: D2
    description: Compatibility axes and later input, timing, A/V, save, and snapshot boundaries are documented with source observations separated from runtime evidence.
    requirement: SPEC-02
    verification:
      - kind: other
        ref: "docs/nesturbator-seams.md reviewed against the acquired public header, top-level CMakeLists.txt, LICENSE, and retained source reviews"
        status: pass
    human_judgment: false

duration: 7 min
completed: 2026-10-31
status: complete
---

# Phase 01 Plan 02: Pinned Nesturbator Lifecycle Probe Summary

**A bounded public-source probe builds the exact nesturbator pin, creates and destroys one instance, and documents the later adapter seams.**

## Performance

- **Duration:** 7 min
- **Started:** 2026-10-31T22:48:14Z
- **Completed:** 2026-10-31T22:55:14Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Fetched nesturbator commit `2338608ab184f040620a30d17756f5e06a42d4e3` from its public HTTPS origin into the local build tree. CMake rejects a source-directory override and verifies the checkout origin and full SHA.
- Built the embedded static library and a libfuturo-owned C17 probe against its public header. The required `nesturbator_probe` CTest created an instance with the header-prescribed zeroed configuration, destroyed it, and emitted the exact revision/lifecycle marker.
- Added configure/fetch, build, Git connection/low-speed, and probe-test bounds to the canonical script. The script builds only the required project targets and the embedded library target.
- Documented MIT notice handling, distinct compatibility axes, and source-observed input, guest-time, video, audio, battery-memory, and save-generation seams.

## Verification

- The final `./scripts/check.sh` run passed all three registered tests: `synthetic_tracer`, `synthetic_session`, and `nesturbator_probe`. The probe output reported the pinned SHA and `lifecycle=create,destroy result=pass`.
- The generated target list contains the synthetic project targets, the embedded `nesturbator` static library and its required CPU object, and the local probe. CTest registered no upstream runner, tool, or test.
- The check ran on macOS 26.6.2 arm64 with Apple Clang 21.0.0.21000101, CMake/CTest 4.4.3, and macOS SDK 26.5. The first cold FetchContent populate/configure took 3.2 seconds. The latest warm `./scripts/check.sh` run took 2.4 seconds.
- Task 1 RED evidence was classified by GSD as `RED_EVIDENCE_OK`: the named probe ran and failed its source-revision assertion while the identity definition was absent. The GREEN run passed all three tests after CMake supplied the verified revision. No cartridge, frame, A/V, save-span, snapshot, upstream test, or campaign operation ran.

## Task Commits

1. **Task 1 RED:** `2807b02` — `test(01-02): add pinned nesturbator lifecycle probe assertion`
2. **Task 1 GREEN:** `fd7b414` — `feat(01-02): report exact nesturbator probe identity`
3. **Task 2:** `986bf9c` — `docs(01-02): map nesturbator compatibility and adapter seams`

## Task 1 TDD Cycle

- **RED:** The probe compiled and ran, then failed the independent assertion that its reported source identity equal the exact public commit. GSD validated the named-test failure and JUnit report; the run also passed both synthetic tests.
- **GREEN:** CMake supplied the revision only after validating the fetched source directory, origin, and `HEAD`. The required probe then passed create/destroy and printed its marker.
- **REFACTOR:** No further cleanup was needed after the passing canonical run.

## Files Created/Modified

- `cmake/NesturbatorProbe.cmake` — public full-SHA FetchContent declaration, source-override rejection, and source identity checks.
- `tests/nesturbator_probe.c` — public-header create/destroy consumer and lifecycle result marker.
- `CMakeLists.txt` — required probe target, CTest registration, identity assertion, and sanitizer options.
- `scripts/check.sh` — bounded configure/fetch and build steps plus required probe-marker verification.
- `docs/nesturbator-seams.md` — license, compatibility boundaries, source seams, and evidence limits.

## Decisions Made

- Kept the dependency as the exact public source commit linked into the host process; no package manager, private checkout, or moving tag is used.
- Limited actual runtime evidence to create/destroy. Phase 2 still owns the real frame/session path, and Phase 3 owns durable save recovery.
- Kept the upstream MIT license with the fetched source and documented notice preservation for any later redistribution; no upstream code or fixture was copied.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Check the lifecycle marker after CTest output exists**
- **Found during:** Task 1 (Build and exercise only the pinned public core lifecycle)
- **Issue:** The first script draft referenced `CTEST_LOG` before assigning it, so `set -u` stopped the canonical route before CTest ran.
- **Fix:** Moved marker verification after CTest and enabled verbose CTest output so the required success marker is observable.
- **Files modified:** `scripts/check.sh`
- **Verification:** The valid RED run reached the probe assertion; subsequent GREEN and final canonical runs passed all three tests.
- **Committed in:** `2807b02`

**Total deviations:** 1 auto-fixed bug (Rule 1). The planned scope and evidence limits are unchanged.

## Issues Encountered

The sandbox denied writes to Git metadata for the plan ledger and task commits. The explicitly authorized escalation path succeeded with normal hooks; no commit or staged change was skipped.

## User Setup Required

None.

## Next Phase Readiness

The exact-pin build/create/destroy prerequisite and seam map are ready for later adapter work. The real-core frame/session gate, persistent save behavior, and installed-consumer journey remain pending; this probe does not complete them.

---
*Phase: 01-executable-synthetic-session*
*Completed: 2026-10-31*

## Self-Check: PASSED

All five plan artifacts exist; all three measured task commits are ancestors of the phase branch; the plan ledger measures three commits; the final canonical command passed all three tests; and GSD classified both coverage entries as automated with no schema errors.
