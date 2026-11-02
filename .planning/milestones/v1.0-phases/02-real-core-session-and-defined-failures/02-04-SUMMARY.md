---
phase: 02-real-core-session-and-defined-failures
plan: "04"
subsystem: testing
tags: [nesturbator, real-core, public-api, load-admission, tdd]
requires:
  - phase: 02-real-core-session-and-defined-failures
    provides:
      - Exact-pin Nesturbator adapter and generated MMC1 save fixture
      - Named refused-load and same-history continuation checks
provides:
  - Public battery-session replacement refusal tracer with immediate media observations
  - Fixed 66-case A/H admission and header corpus with bounded generated spans
  - Ordered content and canonical manifest SHA-256 identities
affects: [02-05, CORE-03 closure]

actuals:
  tokens: 21312
  tasks: 2
  commits: 4
plan_head_before: bcdd5aa2fe8480df49fabf4d542bfc7c37d8596e
plan_head_after: 0ff85457ef0d3fd7ec7c3d6f710f1258f6146f1b

tech-stack:
  added: []
  patterns:
    - Public consumer regression corpus with descriptor-owned literal expected statuses
    - Deterministic bounded content generator and owned allocation accounting
key-files:
  created:
    - tests/nesturbator_load_corpus.c
    - tests/nesturbator_load_cases.h
    - tests/nesturbator_load_support.h
  modified:
    - CMakeLists.txt
    - scripts/check.sh
key-decisions:
  - "Accepted classification-only content is loaded and destroyed without guest advancement."
  - "Refused replacement cases compare full battery media before any continuation, then compare three matched frames."
requirements-completed:
  - CORE-08
  - REAL-01
# CORE-03 remains pending: later Phase 02 plans complete the broader parser-input partition audit.
coverage:
  - id: D1
    description: "A refused H01-01 replacement preserves the loaded battery session before and after three matched continuation frames."
    requirement: CORE-03
    verification:
      - kind: integration
        ref: "./scripts/check.sh: nesturbator_load_corpus --admission, H01-01"
        status: pass
    human_judgment: false
  - id: D2
    description: "The 66 fixed A/H admission descriptors return their literal statuses across unloaded and warmed public-instance histories."
    requirement: CORE-08
    verification:
      - kind: integration
        ref: "./scripts/check.sh: nesturbator_load_corpus executed=66/expected=66"
        status: pass
      - kind: other
        ref: "build/check/nesturbator_load_corpus --manifest: 66 rows and canonical SHA-256"
        status: pass
    human_judgment: false
  - id: D3
    description: "The exact pinned Nesturbator source remains exercised through the public consumer route."
    requirement: REAL-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh: exact source marker 2338608ab184f040620a30d17756f5e06a42d4e3"
        status: pass
    human_judgment: false

metrics:
  duration: 22min
  completed: 2026-11-01
status: complete
---

# Phase 02 Plan 04: Public Load Refusal and Admission Corpus Summary

**The exact-pin Nesturbator consumer now proves battery-media preservation across refused replacement and executes the fixed 66-case A/H admission corpus.**

## Performance

- **Duration:** 22 minutes
- **Started:** 2026-11-01T19:08:55Z
- **Completed:** 2026-11-01T19:30:22Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- Added a public H01-01 refused-replacement tracer. It observes all 8192 battery-media bytes, identity, extent, and generation immediately after refusal and before guest continuation, then compares three subsequent frames with an untouched peer.
- Added 66 literal A/H descriptors for request/result record shapes, configuration selection, content spans around 64 MiB, and NES header admission. Refused cases exercise unloaded and warmed instances; accepted classification cases load and destroy without guest advancement.
- Added bounded deterministic content generation and a --manifest route that emits ordered descriptor details, per-case content digests, and a canonical manifest SHA-256. The observed manifest identity was fab01a904dc628eb79ae6f417265daf63dbdadd682094551f45191fb7b062f03.
- Registered the corpus in the required target/test inventories and retained the existing canonical consumer checks.

## Task Commits

1. **Task 1 RED:** 6e9adaa — test(02-04): add real battery refusal tracer and marker assertion
2. **Task 1 GREEN:** 71375ba — feat(02-04): emit tracer completion marker after cleanup
3. **Task 2 RED:** 2eb8f17 — test(02-04): freeze 66 admission and header cases
4. **Task 2 GREEN:** 0ff8545 — feat(02-04): execute fixed admission and header corpus

## Verification

- ./scripts/check.sh passed after the final implementation edit: all 15 required CTests passed, including the 66/66 A/H corpus and the relocated installed-consumer save/restart check.
- build/check/nesturbator_load_corpus --manifest emitted 66 well-formed rows, one content SHA-256 per row, and the canonical SHA-256 recorded above.
- Task 1 RED evidence returned RED_EVIDENCE_OK; the tracer target failed only because its expected completion marker was absent. Task 2 RED evidence returned RED_EVIDENCE_OK; the admission target executed and reported 0/66 before the runner existed. Both target failures were semantically inspected and followed by their corresponding passing GREEN commits.

## TDD Gate Compliance

| Task | RED commit and evidence | Semantic RED assessment | GREEN commit | Result |
|---|---|---|---|---|
| 1 | 6e9adaa; build/check/tdd-red-task1.json (RED_EVIDENCE_OK) | The named public tracer ran its assertions and failed only on the planned missing completion marker. | 71375ba | Passed |
| 2 | 2eb8f17; build/check/tdd-red-task2.json (RED_EVIDENCE_OK) | The named admission target ran and exposed 0 executions against the committed 66-case inventory; no setup or fixture failure occurred. | 0ff8545 | Passed |

No separate refactor commit was needed. CORE-03 remains unchecked until the remaining Phase 02 gap plans and verification reconcile the full parser-input space.

## Deviations from Plan

None. The implementation stayed within the planned test-only public-consumer scope.

## Issues Encountered

The first implementation build exposed two local C harness mistakes, which were corrected before the tracer gate passed. The later canonical run passed without changing any expected status.

The roadmap progress command checked off 02-04 but left the phase count prose at 3/8; the phase entry was reconciled to 4/8, with plans 02-05 through 02-08 still pending.

## User Setup Required

None.

## Next Phase Readiness

Plan 02-04's tracer and 66-case A/H evidence are complete. Phase 02 remains in progress: CORE-03 and runtime phase verification are still pending the remaining gap plans. The canonical route is local to macOS 26.6.2 arm64; no hosted, hardware, or other-target qualification is claimed.

---
*Phase: 02-real-core-session-and-defined-failures*
*Plan: 04*
*Completed: 2026-11-01*

## Self-Check: PASSED

- Summary file exists at the expected phase path.
- Task commits 6e9adaa, 71375ba, 2eb8f17, and 0ff8545 are ancestors of HEAD.
