---
phase: 02-real-core-session-and-defined-failures
plan: "03"
subsystem: testing
tags: [C, CMake, CTest, Nesturbator, real-core, synthetic]

requires:
  - phase: 02-02
    provides: "Public real-core failure consumers, generated NROM provenance recipe, and measured adapter profile"
provides:
  - "Deterministic synthetic capability, load-record, pressure, extent, and allocation-failure assertions"
  - "A required positive/negative control proving the real literal RGB oracle rejects a wrong expected byte"
  - "Canonical local verification requiring all nine scoped CTests and reproducible generated-fixture identity"
affects: [phase-02-verification, consumer-contract, real-core-profile]

actuals:
  tokens: 16983
  tasks: 2
  commits: 7
commits: 7
plan_head_before: 7272caca48985416902646278811e2acf1ef6660
plan_head_after: 566f3f4b2980cc2f9acdbd87c1acad9ccfe807e7

tech-stack:
  added: []
  patterns:
    - "Prove rejected-operation preservation against an untouched same-history control with caller-buffer canaries"
    - "Calibrate a literal real-core oracle by running its normal assertion and then one deliberately wrong expected byte"
    - "Require a frozen test-name set and post-CTest result evidence in the canonical verification route"

key-files:
  created:
    - cmake/ExpectNesturbatorOracleFailure.cmake
  modified:
    - tests/synthetic_boundaries.c
    - tests/nesturbator_session.c
    - src/synthetic.c
    - CMakeLists.txt
    - scripts/check.sh
    - docs/development.md
    - docs/synthetic-profile.md
    - docs/nesturbator-profile.md
    - docs/nesturbator-seams.md
    - README.md

key-decisions:
  - "Malformed or absent synthetic load records are invalid arguments; a well-formed load remains unsupported without changing session history."
  - "Only the exact selected Nesturbator pin, generated NROM and public consumer are locally qualified; hosted CI, hardware, save/restart, installed consumption, accuracy, and additional targets remain unclaimed."
  - "Keep fixture emission opt-in and place generated payloads only in ignored build output."

patterns-established:
  - "Rejected synthetic operations must initialize result records and prove unchanged continuation wherever the contract promises preservation."
  - "A negative oracle control passes only on the ordinary mismatch exit and exact expected/actual diagnostic after the normal positive run succeeds."

requirements-completed: [CONF-02, CORE-08, REAL-01]
coverage:
  - id: D1
    description: "Synthetic public-boundary checks distinguish invalid, unsupported, limit, output-pressure and controlled allocation failures while checking canaries and unchanged continuation."
    requirement: CONF-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — synthetic_boundaries"
        status: pass
    human_judgment: false
  - id: D2
    description: "The normal pinned real-session literal RGB comparison passes, and the same comparison rejects a single wrong expected byte with exit 1 and its exact mismatch diagnostic."
    requirement: REAL-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_session and nesturbator_oracle_negative_control"
        status: pass
    human_judgment: false
  - id: D3
    description: "The canonical local route requires all scoped synthetic, real-session, load-failure, frame-failure and oracle-calibration tests and records the generated fixture identity."
    requirement: CORE-08
    verification:
      - kind: integration
        ref: "./scripts/check.sh — final local run, nine required CTests"
        status: pass
      - kind: other
        ref: "docs/development.md — explicit fixture emission, deterministic regeneration, SHA256 e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235"
        status: pass
    human_judgment: false

duration: 16min
completed: 2026-11-01
status: complete
---

# Phase 02 Plan 03: Synthetic Boundaries and Real Oracle Calibration Summary

Synthetic failure and buffer-pressure behavior now has deterministic public-boundary assertions, and the required local route proves the real pinned-core RGB oracle fails on a deliberately wrong expected byte.

## Performance

- **Duration:** 16 minutes
- **Started:** 2026-11-01T03:06:49Z
- **Completed:** 2026-11-01T03:22:54Z
- **Tasks:** 2
- **Files modified:** 13 before this summary

## Accomplishments

- Extended synthetic coverage for unsupported and invalid capability/load records, work and cumulative limits, checked video extents, audio pressure, padding/canaries, and allocation failure at each existing create allocation. Rejected work preserves valid result initialization, input history, and continuation against a same-history control.
- Fixed synthetic load validation so absent or malformed records return `LF_INVALID_ARGUMENT`, while a valid but unavailable load returns `LF_UNSUPPORTED`; updated the real consumer to supply a valid request for the latter assertion.
- Added `nesturbator_oracle_negative_control`, which runs the ordinary pinned-core RGB check once successfully and then changes one literal expected red byte to require the ordinary mismatch diagnostic and exit status.
- Added opt-in generated-fixture emission, verified the two generated outputs were byte-identical at 24,592 bytes, and recorded their SHA256 identity and exact local reproduction details.
- Froze the nine required tests in `scripts/check.sh`; it rejects absent or failed CTest results and checks the positive, failure-mode, and calibration markers only after the test log exists.
- Reconciled Phase 02 validation and requirement records to the local evidence. CORE-03 remains pending for its broad parser-input space.

## Task Commits

Each implementation or evidence update was committed atomically with repository hooks enabled:

1. **Task 1: Add synthetic boundary failure assertions** — `602e490` (`test`)
2. **Task 1: Validate synthetic load request records** — `1c06b1f` (`fix`)
3. **Task 1: Describe tested profile boundaries** — `1e9bdb8` (`docs`)
4. **Task 1: Use a valid record for unsupported synthetic load** — `cf4189c` (`fix`)
5. **Task 2: Require real oracle negative control** — `e729c86` (`test`)
6. **Task 2: Calibrate real oracle and fixture identity** — `4b7cad3` (`feat`)
7. **Task 2: Record local verification and fixture identity** — `566f3f4` (`docs`)

## Files Created/Modified

- `tests/synthetic_boundaries.c` — deterministic boundary, buffer-pressure, state-preservation and allocation-failure assertions.
- `src/synthetic.c` — validates and initializes synthetic load request/result records.
- `tests/nesturbator_session.c` — same-path wrong-byte oracle mode and opt-in generated fixture output.
- `cmake/ExpectNesturbatorOracleFailure.cmake` — bounded positive and negative oracle calibration.
- `CMakeLists.txt` — required calibration CTest and timeout.
- `scripts/check.sh` — fixed required-test set, complete-result checks and mode markers.
- `docs/synthetic-profile.md`, `docs/nesturbator-profile.md`, `docs/nesturbator-seams.md`, `docs/development.md`, `README.md` — scoped behavior, fixture provenance, verification route and evidence limitations.
- `.planning/phases/02-real-core-session-and-defined-failures/02-VALIDATION.md`, `.planning/REQUIREMENTS.md` — evidence-backed Phase 02 validation and completion records.

## Decisions Made

- The public synthetic load API treats malformed or absent records as invalid; unsupported describes only a well-formed request that the synthetic backend cannot fulfill.
- The wrong-answer check modifies exactly one expected byte in the existing literal comparison. The wrapper accepts only a successful positive run followed by the exact mismatch exit and diagnostic.
- Fixture bytes remain generated, opt-in, and untracked; the deterministic file identity is documented for the pinned source and current local environment.
- Requirement completion is limited to CONF-02, CORE-08's documented Phase 02 behavior, and REAL-01 for the selected pin/profile. CORE-03's broader parser space remains pending.

## TDD Evidence

Both plan tasks had `tdd="true"` and were exercised with separate RED and GREEN runs. Task 1's focused RED run failed on the absent synthetic load-record distinction; Task 2's RED run failed because the calibration wrapper rejected the then-unrecognized mode. The GSD evidence classifier accepted both as `RED_EVIDENCE_OK` with `target_test_failed`. The corresponding evidence is retained under ignored `build/check/02-03-task{1,2}-red.junit.xml` and `build/check/02-03-task{1,2}-red-evidence.json`. The focused GREEN suites and final canonical command passed after the fixes.

## Verification

- Final `./scripts/check.sh` passed all nine required local CTests, including the existing workflow contract check, on macOS 26.6.2 arm64 with Apple Clang 21.0.1.101, CMake/CTest 4.4.3 and SDK 26.5.
- Final CTest execution completed in 2.61 seconds; the full warm canonical route took 5.1 seconds. Another warm run took 6.7 seconds.
- After code review found that synthetic load classified missing or empty content spans as unsupported, the implementation now returns `LF_INVALID_ARGUMENT` for both malformed spans. Public-boundary checks verify initialized results and unchanged continuation, and the real-session test now uses a valid non-empty span when asserting `LF_UNSUPPORTED`.
- The canonical `./scripts/check.sh` was rerun after this review fix and passed all nine required CTests.
- The pinned source identity was `2338608ab184f040620a30d17756f5e06a42d4e3`. Two explicit fixture emissions were each 24,592 bytes and had SHA256 `e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235`.
- `git diff --check` and `bash -n scripts/check.sh` passed. The new test code also passed the configured sanitizer checks through the canonical route.
- Evidence is local to the selected macOS arm64 profile. No hosted action, hardware execution, sibling-repository operation, installed-consumer qualification, save/restart proof, general compatibility or accuracy claim was made.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Validate synthetic load records before returning unsupported**
- **Found during:** Task 1 RED verification.
- **Issue:** The synthetic backend returned `LF_UNSUPPORTED` for absent or malformed request records, collapsing invalid input into the unsupported class.
- **Fix:** Initialize the result, validate required request fields and return `LF_INVALID_ARGUMENT` for malformed input; keep valid requests unsupported. Update the real consumer assertion to pass a valid request.
- **Files modified:** `src/synthetic.c`, `tests/synthetic_boundaries.c`, `tests/nesturbator_session.c`.
- **Verification:** Focused tests and final `./scripts/check.sh` passed.
- **Committed in:** `1c06b1f`, `cf4189c`.

**2. [Rule 1 - Test correction] Align an invalid-record helper with initialized result semantics**
- **Found during:** Task 1 GREEN verification.
- **Issue:** The assertion helper expected a requested-work field to be copied for invalid records, while the API contract requires invalid outputs to stay initialized.
- **Fix:** Assert zero initialized output fields for rejected invalid records.
- **Files modified:** `tests/synthetic_boundaries.c`.
- **Verification:** Focused and canonical suites passed.
- **Committed in:** `1c06b1f`.

**3. [Rule 2 - Evidence accuracy] Reconcile dependent profile and validation records**
- **Found during:** Task 2 evidence review.
- **Issue:** Existing profile/seam docs still described fixture identity as pending, and phase records had not yet reflected this plan's observed local fixture and required-test results.
- **Fix:** Record the reproduced hash and required oracle calibration, update `02-VALIDATION.md` with scoped local evidence and limits, and mark only CONF-02, CORE-08 and REAL-01 complete in `REQUIREMENTS.md`.
- **Files modified:** `docs/development.md`, `docs/nesturbator-profile.md`, `docs/nesturbator-seams.md`, `.planning/phases/02-real-core-session-and-defined-failures/02-VALIDATION.md`, `.planning/REQUIREMENTS.md`.
- **Verification:** Final `./scripts/check.sh` passed all nine required tests; documentation records the exact profile and remaining limits.
- **Committed in:** `566f3f4`.

**Total deviations:** 3 (two correctness/assertion fixes and one evidence reconciliation).
**Impact on plan:** Changes directly support the planned status distinction and accurate evidence trail; no package, target, public symbol, deployment, or external-operation scope was added.

## Issues Encountered

- The first full canonical run after the load-status contract changed exposed an older real-consumer call that passed a null request while expecting unsupported. That call was corrected to use a valid request and the canonical route then passed.
- The required `.git` plan-head ledger could not be written because git metadata is read-only in this sandbox. The measured base was recorded under ignored `build/check/plan-head-before-02-03`; the commit count and plan-head values above were measured from it.
- Shared `STATE.md` and `ROADMAP.md` are intentionally left for the phase orchestrator's post-wave gate.

## Threat Flags

| Flag | File | Description |
|------|------|-------------|
| threat_flag: file-write | `tests/nesturbator_session.c` | The explicit `--emit-fixture` test mode writes generated fixture bytes only to the caller-requested destination and reports open, write, or close failure; documented invocations target ignored build output. |

## User Setup Required

None — local checks use the exact pinned in-checkout dependency and generated test content.

## Next Phase Readiness

Phase 02's scoped local implementation evidence is ready for `$gsd-verify-work 2`. CORE-03's broad parser-input requirement remains pending; hosted CI, hardware, persistence, installed consumption and additional targets remain outside this evidence. The orchestrator should update shared state/roadmap after the post-wave gate; Phase 03 execution is not authorized by this plan.

---
*Phase: 02-real-core-session-and-defined-failures*
*Completed: 2026-11-01*

## Self-Check: PASSED

- Summary file exists.
- All seven plan commits are ancestors of the current HEAD.
- Stub scan found no TODO, FIXME, placeholder, or unwired-data entries in the plan's changed files.
