---
phase: 01-executable-synthetic-session
plan: "03"
subsystem: testing
tags: [C17, CMake, CTest, public-boundary, sanitizers, oracle]

requires:
  - phase: 01-executable-synthetic-session
    provides:
      - Public synthetic C API and literal session consumer from Plan 01-01
  - phase: 01-executable-synthetic-session
    provides:
      - Canonical local checks and exact-pin lifecycle probe from Plan 01-02
provides:
  - Public-boundary allocation, lifecycle, input, work, audio, video, and media-copy coverage
  - Named calibrated negative control for the independent synthetic session oracle
affects: [01-04, 01-05, phase-02-real-core-session]

actuals:
  tokens: 10741
  tasks: 2
  commits: 3
commits: 3
plan_head_before: 61aa31749f70f1a52cf8a62541e7cf833efb5dca
plan_head_after: fc0b130362aafea2c96a747948fe3f4096d74c5c

tech-stack:
  added: []
  patterns:
    - Test public failure postconditions against a clean reference instance and literal output values
    - Calibrate a consequential assertion through a bounded subprocess requiring exact exit and diagnostic

key-files:
  created:
    - tests/synthetic_boundaries.c
    - cmake/ExpectOracleFailure.cmake
  modified:
    - CMakeLists.txt
    - scripts/check.sh
    - tests/synthetic_session.c
    - docs/synthetic-profile.md

key-decisions:
  - "Keep src/synthetic.c unchanged because the public lifecycle and boundary cases passed against its existing implementation."
  - "Keep the oracle control narrow: run the same literal session comparison with only its final expected pixel changed, then require the exact mismatch result."
  - "Preserve unsupported concurrency and the open assumption rows; sequential instance interleaving is not concurrency qualification."

requirements-completed: [CORE-02, CORE-04, CORE-05, CORE-06, CORE-07, CONF-01]

coverage:
  - id: D1
    description: Partial creation failure frees the first allocation once, leaves a null output, and owning-handle destruction clears the handle and safely accepts repeat-null destruction.
    requirement: CORE-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_boundaries; test-owned allocator and repeated lifecycle cases"
        status: pass
    human_judgment: false
  - id: D2
    description: Valid input masks are sampled by the next positive advance; malformed input records and unknown mask bits preserve pending input and guest state.
    requirement: CORE-04
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_boundaries and synthetic_session"
        status: pass
    human_judgment: false
  - id: D3
    description: Zero, one, maximum four-unit, over-limit five-unit, exact eight-step lifetime, and rejected ninth-step cases report bounded synthetic guest progress without a wall-time or cancellation claim.
    requirement: CORE-05
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_boundaries"
        status: pass
    human_judgment: false
  - id: D4
    description: Gray8 dimensions, stride, touched extent, short/exact/over capacity, overflow rejection, row padding, and trailing video canaries match the public contract.
    requirement: CORE-06
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_boundaries"
        status: pass
    human_judgment: false
  - id: D5
    description: One-step and maximum-work audio capacities, ordered native signed-16 samples, produced counts, and unused sample tails match independent expectations.
    requirement: CORE-07
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_boundaries and synthetic_session"
        status: pass
    human_judgment: false
  - id: D6
    description: The public synthetic session returns literal input/execution/A/V results and bounded media copies; copies survive instance destruction without implying durable persistence.
    requirement: CONF-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_session and synthetic_boundaries"
        status: pass
    human_judgment: false
  - id: D7
    description: The same literal video comparison rejects final expected pixel 13 when the actual byte is 12, while the wrapper requires a successful normal invocation and rejects setup, timeout, crash, exit-code, or diagnostic mismatches.
    requirement: CONF-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest oracle_negative_control; normal exit 0, wrong expectation exit 1 with exact named mismatch"
        status: pass
    human_judgment: false

duration: 11 min
completed: 2026-10-31
status: complete
---

# Phase 01 Plan 03: Synthetic Boundary and Oracle Control Summary

**The public synthetic consumer now has sanitizer-backed lifecycle and boundary checks, and its literal video oracle has a bounded wrong-value control.**

## Performance

- **Duration:** 11 min
- **Started:** 2026-10-31T22:56:36Z
- **Completed:** 2026-10-31T23:07:43Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Added `synthetic_boundaries`, a public-header-only test for default and test-owned allocation, first/second allocation failure, cleanup accounting, null-handle destruction, sequentially interleaved instances, invalid records/masks, and preflight failure preservation.
- Covered work `0/1/4/5`, the exact eight-step lifetime and rejected ninth step, video capacities and strides including `SIZE_MAX`, audio sample capacities/order, media-copy `3/4/5` capacities, and guarded row padding/tails.
- Added `oracle_negative_control`. Its wrapper first requires the ordinary literal session to pass, then requires the same comparison path to exit with the exact video mismatch for expected pixel `13` versus actual `12`.
- Updated the canonical required-test list and documented the synthetic profile's integer arithmetic, representative boundary results, and lack of asynchronous cancellation guarantees.

## Verification

- The final `./scripts/check.sh` run passed all five required CTests: `synthetic_tracer`, `synthetic_session`, `oracle_negative_control`, `synthetic_boundaries`, and `nesturbator_probe`. The script confirmed every required test was registered and passed, and reported no AddressSanitizer or UndefinedBehaviorSanitizer diagnostics.
- The oracle control's positive invocation exited `0` with the normal session success marker. Its deliberate wrong-value invocation exited `1` and reported `synthetic_session: video mismatch at row 2 pixel 3 expected=13 actual=12`. The production library and session inputs were unchanged.
- The canonical run used macOS 26.6.2 arm64, Apple Clang 21.0.0.21000101, CMake/CTest 4.4.3, and macOS SDK 26.5. This is evidence for that local target only; no hosted CI, other target, or upstream test campaign ran.
- Task 2's RED run failed only the named `oracle_negative_control` assertion because the pre-change session executable returned `0` for the wrong-value mode. `gsd_run check tdd-red-evidence` classified the saved JUnit report as `RED_EVIDENCE_OK`; the report and record are under the ignored `build/check/` directory.

## Task Commits

1. **Task 1:** `da4dfc8` — `test(01-03): cover synthetic lifecycle and boundaries`
2. **Task 2 RED:** `d36902a` — `test(01-03): calibrate wrong-result oracle`
3. **Task 2 GREEN:** `fc0b130` — `feat(01-03): detect wrong synthetic session expectation`

## TDD Gate Compliance

- **Task 1:** The public-boundary suite was written before any production edit and passed on its first run against the existing implementation. The cases were checked against the profile contract and compare observable outputs with literals and a clean reference instance. No source defect was found, so no artificial failure or production change was introduced.
- **Task 2 RED:** `oracle_negative_control` failed because the old `main(void)` ignored the requested wrong-value mode, returned `0`, and therefore did not demonstrate assertion sensitivity. The machine classifier accepted the named CTest failure and JUnit evidence as `RED_EVIDENCE_OK`.
- **Task 2 GREEN:** The test now accepts only `--wrong-expected-video`, changes the final expected pixel from `12` to `13`, and uses the ordinary video comparison path to emit a stable mismatch diagnostic and return `1`. The final canonical route passed.

## Unresolved Assumptions and Evidence Limits

The statuses in [01-ASSUMPTIONS.md](./01-ASSUMPTIONS.md) remain unchanged and unresolved. In particular, this work does not establish CORE-02 idempotency or concurrent-call safety, CORE-02/CORE-05 concurrency or interruption behavior, or general CORE-07/CONF-01 boundary and precision claims. The sequential two-instance interleaving test does not exercise concurrent access; concurrent use remains explicitly unsupported. The boundary evidence applies to `synthetic-v1` and does not qualify arbitrary native pointers, other profiles, durable media, or real-core output.

## Deviations from Plan

None in scope. Task 1 required no implementation correction because the existing public implementation met the tested lifecycle and preflight contract. Task 2 followed RED → GREEN with separate commits.

## Issues Encountered

The default sandbox denied writes to `.git/index` and the plan ledger. The task authorization allowed the repository-local escalation path; commits completed with normal Git hooks. Existing orchestration changes in `.planning/config.json`, `.planning/milestone.lock`, and `.planning/state.json` were preserved and were not staged.

## User Setup Required

None.

## Next Phase Readiness

Plan 01-04 can proceed with the synthetic boundary suite and calibrated oracle retained as required regressions. The assumption rows above remain open, and this plan does not alter the real-core evidence or authorization boundaries.

---
*Phase: 01-executable-synthetic-session*
*Completed: 2026-10-31*

## Self-Check: PASSED

All created and modified plan artifacts exist; task commits `da4dfc8`, `d36902a`, and `fc0b130` are ancestors of the current branch; the persisted plan ledger measures three task commits from `61aa31749f70f1a52cf8a62541e7cf833efb5dca` through `fc0b130362aafea2c96a747948fe3f4096d74c5c`.
