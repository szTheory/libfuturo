---
phase: 01-executable-synthetic-session
plan: "01"
subsystem: sdk
tags: [C17, CMake, CTest, synthetic-core, experimental-api]

requires: []
provides:
  - Experimental public C SDK and synthetic-v1 profile
  - Public C host and independent three-call session oracle
  - Canonical macOS arm64 configure/build/CTest command
affects: [01-02, 01-03, 01-04]

actuals:
  tokens: 13461
  tasks: 2
  commits: 3
plan_head_before: 1d62f267b16a5e332923b3280668a73252245865
plan_head_after: 2a4a5fc9db0f3bd6cc618ddef2e87a6806dbd981

tech-stack:
  added: [C17, CMake, CTest, Apple Clang sanitizers]
  patterns:
    - Size-tagged C records with opaque owned instances
    - Bounded synchronous calls and host-owned output buffers
    - Independent literal integration oracle

key-files:
  created:
    - .gitignore
    - CMakeLists.txt
    - include/libfuturo/libfuturo.h
    - src/synthetic.c
    - examples/synthetic/main.c
    - scripts/check.sh
    - tests/synthetic_session.c
    - tests/synthetic_oracle.h
    - docs/synthetic-profile.md
  modified: []

key-decisions:
  - "Keep the C API experimental, opaque-owned, synchronous, and serialized per instance."
  - "Define synthetic-v1 with integer steps, Gray8 video, native signed-16 mono audio, and in-memory media."

requirements-completed:
  - SPEC-02
  - SDK-01
  - CORE-01
  - CORE-02
  - CORE-04
  - CORE-05
  - CORE-06
  - CORE-07
  - CONF-01

coverage:
  - id: D1
    description: Public-only C consumers query the synthetic identity, profile limits, and supported and unsupported capabilities.
    requirement: SDK-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — synthetic_tracer and synthetic_session; generated consumer include flags"
        status: pass
    human_judgment: false
  - id: D2
    description: The independent public consumer checks all three literal input, progress, audio, video, and media rows.
    requirement: CONF-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_session"
        status: pass
    human_judgment: false
  - id: D3
    description: The profile reports its identity, capabilities, and numeric limits.
    requirement: CORE-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_session"
        status: pass
    human_judgment: false
  - id: D4
    description: Positive advances sample the literal logical input sequence at advance start.
    requirement: CORE-04
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_session"
        status: pass
    human_judgment: false
  - id: D5
    description: Each positive call reports requested and actual steps, cumulative guest time, stop reason, and zero overshoot.
    requirement: CORE-05
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_session"
        status: pass
    human_judgment: false
  - id: D6
    description: Video output carries Gray8 dimensions, byte stride, touched extent, and host-owned lifetime.
    requirement: CORE-06
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_session; host include path is public include/ only"
        status: pass
    human_judgment: false
  - id: D7
    description: Audio output carries native signed-16 encoding, 8000/1 rate, mono interleaved layout, and literal samples.
    requirement: CORE-07
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_session"
        status: pass
    human_judgment: false
  - id: D8
    description: Successful create/use/destroy clears the owner, and copied host buffers survive later calls and destruction; allocator-failure cleanup is implemented but its controlled test is assigned to Plan 03.
    requirement: CORE-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh — CTest synthetic_session"
        status: pass
    human_judgment: false
  - id: D9
    description: Normative documentation separates source API, binary ABI, behavior, media identity, and snapshot compatibility claims.
    requirement: SPEC-02
    verification:
      - kind: other
        ref: "docs/synthetic-profile.md reviewed against 01-PROFILE.md and REQUIREMENTS.md"
        status: pass
    human_judgment: false

duration: 8 min
completed: 2026-10-31
status: complete
---

# Phase 01 Plan 01: Executable Synthetic Session Summary

**An experimental C SDK and public host run the prescribed synthetic three-call session with literal A/V/media checks and explicit profile limits.**

## Performance

- **Duration:** 8 min
- **Started:** 2026-10-31T22:35:26Z
- **Completed:** 2026-10-31T22:43:28Z
- **Tasks:** 2
- **Implementation files changed:** 9, including the build-output ignore rule

## Accomplishments

- Added a C17 public header, opaque owned instance, synthetic-v1 profile, explicit capability and limit queries, bounded input/advance/media operations, and the public C host.
- Added a canonical macOS arm64 `./scripts/check.sh` that reports the active OS/toolchain/SDK, builds named project targets, rejects missing/disabled/skipped checks, and runs project-owned C targets with AddressSanitizer and UndefinedBehaviorSanitizer.
- Expanded the host to all three prescribed calls and added a separate public-only C test with expected values stored as independent literals.
- Documented input sampling, guest-time limits, buffer ownership, errors, trusted in-process consequences, compatibility axes, and the limits of the synthetic evidence.

## Verification

- `./scripts/check.sh` passed after the final commit: `synthetic_tracer` and `synthetic_session` both ran and passed on macOS 26.6.2 arm64 with Apple Clang 21.0.0.21000101, CMake/CTest 4.4.3, and macOS SDK 26.5.
- The final CTest report recorded 2 tests, 0 failures, 0 disabled, and 0 skipped.
- Both consumer compile configurations contain only the public `include/` path; neither receives a private implementation include directory.
- Direct runs of `synthetic_host` printed the prescribed outputs: progress 1, 3, 4; video `[1,1,0,2]`, `[3,5,1,8]`, `[4,8,2,12]`; audio `[16,-16]`, `[48,-48,80,-80]`, `[128,-128]`; and matching four-byte media/generation values.
- Task 1 RED evidence was accepted by `gsd-tools check tdd-red-evidence`: `synthetic_tracer` executed, failed its profile-query assertion as planned, and observed `LF_INVALID_ARGUMENT`. The Task 1 GREEN run and post-commit tracer feedback run passed.

## Task Commits

1. **Task 1 RED:** `d63e06b` — `test(01-01): add failing public synthetic tracer assertion`
2. **Task 1 GREEN:** `6ced3d9` — `feat(01-01): implement synthetic profile operations`
3. **Task 2:** `2a4a5fc` — `feat(01-01): exercise and document three-call session`

## TDD Gate Compliance

Task 1 followed RED → GREEN: the named host assertion failed because the profile query returned `LF_INVALID_ARGUMENT`; GSD validated the JUnit evidence, then the public synthetic implementation made the tracer pass.

Task 2 is marked `tdd="true"`, but Task 1 already implemented the full multi-call operation shape as required. The new independent three-row test passed on its first execution. No artificial expectation or temporary behavior defect was introduced to manufacture a RED result; Task 2 added the missing independent coverage, host output, and documentation.

## Deviations from Plan

- **Local branch adaptation:** The orchestrator moved this checkout from protected `main` to `gsd/phase-01-executable-synthetic-session`. Execution remained sequential in the supplied checkout, and all task commits were made on that local phase branch.
- **Generated build output:** Added `.gitignore` with `/build/` after the canonical script created an untracked build tree; this keeps routine verification output out of task commits.
- **Task 2 RED note:** The requested behavior was already implemented in Task 1, so Task 2's literal test was green on first execution. The TDD reason and evidence are recorded above.

## Issues Encountered

The default sandbox denied Git metadata writes for the task ledger and index. The explicitly authorized escalation path allowed the three commits to run with normal Git hooks; no staged changes were lost. Existing orchestration changes in `.planning/STATE.md` and `.planning/config.json`, plus `.planning/milestone.lock` and `.planning/state.json`, were present before implementation and were preserved.

## Deferred Verification

The successful ownership path is checked here. The controlled second-allocation failure, hostile buffer/record boundaries, and deliberate wrong-value control remain assigned to Plan 03. This plan does not claim a real-core run, durable save behavior, installed/relocated acceptance, browser support, or qualification on another target.

## Next Phase Readiness

Plan 01-01 is complete and Plan 01-02 can proceed under its own authorization and safety limits. The phase's real-core acceptance gate remains pending.

## Self-Check: PASSED

All nine implementation artifacts exist; the three task commits are ancestors of the current phase branch; the plan ledger measures three commits from the recorded base; the final canonical command passed both named tests; and GSD classified all nine coverage entries without schema errors.

---
*Phase: 01-executable-synthetic-session*
*Completed: 2026-10-31*
