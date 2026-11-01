---
phase: 02-real-core-session-and-defined-failures
plan: "02"
subsystem: testing
tags: [C, CMake, CTest, Nesturbator, real-core]

requires:
  - phase: 02-01
    provides: "Public real-core consumer, Nesturbator adapter, generated NROM session harness"
provides:
  - "Public load-failure regression mode with same-history controls and allocation failure injection"
  - "Public frame-capacity and terminal-JAM regression mode"
  - "Measured Nesturbator NTSC profile and source-to-adapter seam evidence"
affects: [02-03, real-core-failure-semantics, consumer-contract]

actuals:
  tokens: 23380
  tasks: 2
  commits: 2
commits: 2
plan_head_before: 50fa74a30fac83d045b8c871b3eb69fc5f1ecbf0
plan_head_after: 87e9c0f425f2b28c22632e6af2d3a37696a6d040

tech-stack:
  added: []
  patterns:
    - "Compare refused-operation behavior against an untouched same-history consumer"
    - "Use canaries and checked extents to verify caller buffer publication boundaries"

key-files:
  created: []
  modified:
    - CMakeLists.txt
    - tests/nesturbator_session.c
    - docs/nesturbator-profile.md
    - docs/nesturbator-seams.md

key-decisions:
  - "Keep the existing adapter implementation because the specified behavior was already present and the new consumer tests passed before production edits."
  - "Report successful cumulative ticks only as the last valid completed-frame history when JAM interrupts a later frame."
  - "Keep the CORE-03 broad unclassified parser edge and CORE-08 trust/claim constraint pending at project scope."

patterns-established:
  - "Same-history controls prove that failed loads and preflight refusals leave usable sessions unchanged."
  - "The generated JAM fixture distinguishes current-frame validity from prior completed-frame history."

requirements-completed: [REAL-01]
coverage:
  - id: D1
    description: "The pinned Nesturbator core runs through the public consumer and reports real-frame output."
    requirement: REAL-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_session (pinned source 2338608ab184f040620a30d17756f5e06a42d4e3)"
        status: pass
    human_judgment: false
  - id: D2
    description: "Named refused-load cases preserve the active session, pending input, metadata, and caller storage against a same-history control, including forwarded allocation failure."
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_load_failures"
        status: pass
    human_judgment: false
  - id: D3
    description: "Frame preflight rejection preserves state and buffers; JAM remains latched without publishing partial frame output, and successful reload recovers."
    verification:
      - kind: integration
        ref: "./scripts/check.sh — nesturbator_frame_failures"
        status: pass
    human_judgment: false
  - id: D4
    description: "The measured real-core profile and seam document report current behavior, source facts, and unrun claims separately."
    verification:
      - kind: other
        ref: "docs/nesturbator-profile.md and docs/nesturbator-seams.md reviewed against the local consumer results"
        status: pass
    human_judgment: true
    rationale: "Automation checks runtime values but cannot sign off that the profile wording is the intended host-consumer contract."

duration: 13min
completed: 2026-10-31
status: complete
---

# Phase 02 Plan 02: Real-Core Session and Defined Failures Summary

Public Nesturbator consumer tests now cover refused replacement loads, checked frame output capacities, and terminal JAM behavior against the pinned core.

## Performance

- **Duration:** 13 minutes
- **Started:** 2026-11-01T02:47:42Z
- **Completed:** 2026-11-01T03:01:07Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments

- Added the required `nesturbator_load_failures` consumer mode. It exercises malformed, unsupported, over-limit, and allocator-refused replacements against a matched control, and checks state, pending input, metadata, caller storage, ownership, and cleanup.
- Added the required `nesturbator_frame_failures` consumer mode. It checks record and extent admission, `SIZE_MAX` arithmetic, video/audio capacity boundaries, caller-buffer canaries, zero-work calls, JAM latching, failed reload preservation, and successful reload recovery.
- Expanded the profile and seam documents with measured frame/audio behavior, ownership and error postconditions, pinned-source facts, fixture provenance, and the outstanding fixture-identity recipe.
- The load-failure run observed 13 refused load cases and one forwarded load allocation. The normal real session reported 8 completed frames, 5,718,168 cumulative ticks, and 799 samples on the last frame.

## Task Commits

1. **Task 1: Preserve active sessions across refused and allocation-failed loads** — `ef5a910` (`test`)
2. **Task 2: Reject short output and report terminal partial-frame stops honestly** — `87e9c0f` (`test`)

**Plan metadata:** This summary and the resolved deviation ledger are recorded in the separate documentation commit.

## Files Created/Modified

- `CMakeLists.txt` — registers both required real-core failure consumer modes and bounded timeouts.
- `tests/nesturbator_session.c` — adds load/failure and frame/JAM scenarios using generated in-memory fixtures and same-history controls.
- `docs/nesturbator-profile.md` — records the measured profile, limits, ownership, errors, and result postconditions.
- `docs/nesturbator-seams.md` — separates source facts, local measurements, fixture provenance, and claims not yet run.

## Decisions Made

- The adapter already implemented the tested transaction and frame-stop behavior, so no production adapter changes were needed. The plan adds consumer evidence rather than changing correct implementation code.
- A JAM stop invalidates current-frame A/V and tick progress but retains the previous successful cumulative tick count solely as last-valid history.
- Only `REAL-01` is marked complete. CORE-03's broad unclassified parser edge and CORE-08's project-level trust/claim constraint remain pending, as recorded by the prior plan and the current plan's flagged assumption/prohibition.

## TDD Gate Compliance

Both tasks followed the TDD applicability requirement, but their intended RED runs unexpectedly passed against the existing adapter before any production implementation edits. The canonical evidence classifier returned `INVALID_RED (unexpected_green)` for both runs:

- Task 1: `build/check/02-02-task1-red-evidence.json` and `build/check/build/check/02-02-task1-red.junit.xml`.
- Task 2: `build/check/02-02-task2-red-evidence.json` and `build/check/build/check/02-02-task2-red.junit.xml`.

The source and public behavior were inspected; the behavior was already supplied by the prior real-core implementation and pinned dependency. No adapter change or synthetic RED claim was introduced. The final canonical check passed with the new required consumer cases included. This is not evidence of a fail-before/fix-after TDD cycle for these behaviors.

## Deviations from Plan

**1. No adapter implementation edit was necessary.**
- **Found during:** Task 1 RED verification.
- **Issue:** The targeted failure behaviors were already present, so the planned tests passed before the implementation step and the RED evidence classifier rejected them as `unexpected_green`.
- **Resolution:** Inspected the existing adapter and pinned dependency contract, retained the implementation, and added regression coverage and profile documentation. The same outcome applied to Task 2's initial RED target.
- **Files modified:** `CMakeLists.txt`, `tests/nesturbator_session.c`, `docs/nesturbator-profile.md`, `docs/nesturbator-seams.md`.
- **Verification:** `./scripts/check.sh` passed all 8 required local tests.
- **Commits:** `ef5a910`, `87e9c0f`.

**Total deviations:** 1 (implementation work was already present).
**Impact on plan:** No behavior was omitted; both requested suites now protect the existing behavior at the public consumer boundary. CORE-03 and CORE-08 retain their explicitly pending broad scope.

## Issues Encountered

- Initial test setup did not trigger the intended malformed request and JAM fixture path. The request extent and generated serial-input branch were corrected before acceptance; the final targeted and canonical runs passed.
- Writing the standard plan-head ledger under `.git` was denied by the sandbox. The measured base and start time were stored in ignored `build/check` files instead; commit count and plan-head values above are measured from that base.

## Verification Environment and Limits

- `./scripts/check.sh` passed all 8 required tests on macOS 26.6.2 arm64 with Apple Clang 21.0.1.101, CMake 4.4.3, CTest 4.4.3, and macOS SDK 26.5.
- Nesturbator was consumed only from the pinned checkout dependency at `2338608ab184f040620a30d17756f5e06a42d4e3`; the canonical script confirmed the requested ref. No upstream test suite was run.
- No hosted CI dispatch or retry, hardware execution, sibling-repository operation, installed-consumer qualification, persistence, or snapshot claim was made.
- The file-based generated-fixture hash and `--emit-fixture` recipe remain for Plan 02-03 Task 2 to implement and verify; this plan produced no tracked ROM bytes and does not claim that hash as observed.

## User Setup Required

None — the checks use the pinned in-checkout dependency and generated test content.

## Next Phase Readiness

The new local consumer evidence and current profile documentation are ready for Plan 02-03. That plan still owns the file-based fixture identity command and verified hash. The broad CORE-03 parser edge and CORE-08 project constraint remain uncompleted.

---
*Phase: 02-real-core-session-and-defined-failures*
*Completed: 2026-10-31*

## Self-Check: PASSED

- Summary file exists.
- Task commits `ef5a910` and `87e9c0f` are ancestors of the current HEAD.
- The broken-windows ledger has no open entries.
