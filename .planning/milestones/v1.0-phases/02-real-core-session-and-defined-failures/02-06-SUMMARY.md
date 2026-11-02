---
phase: 02-real-core-session-and-defined-failures
plan: "06"
subsystem: testing
tags: [nesturbator, allocation-failures, load-preservation, tdd]

requires:
  - phase: 02-real-core-session-and-defined-failures
    provides:
      - Exact-pin Nesturbator public consumer and generated battery-backed fixture
      - Fixed 307-case load matrix and same-history refusal comparisons
provides:
  - Candidate-allocation failure sweep for all 21 valid load layouts
  - Separate executable load, replacement/reset, and trainer positives
  - Bounded wrong-status and subject-only state-divergence calibration
affects: [02-07, 02-08, CORE-03 closure]

actuals:
  tokens: 17897.5
  tasks: 2
  commits: 4
plan_head_before: 5bbc5bc7274bddbf7ad437b0963546d8fcd00592
plan_head_after: 708b8570ddcb9912cd97c1577e462627186671c0

tech-stack:
  added: []
  patterns:
    - Observe candidate-load allocation ordinals on a successful baseline before injecting refusal
    - Use shared public status and media-preservation comparators for negative controls

key-files:
  created:
    - cmake/ExpectNesturbatorLoadFailure.cmake
  modified:
    - tests/nesturbator_load_cases.h
    - tests/nesturbator_load_support.h
    - tests/nesturbator_load_corpus.c
    - CMakeLists.txt
    - scripts/check.sh
    - src/nesturbator_adapter.c
    - include/libfuturo/libfuturo.h
    - docs/nesturbator-profile.md

key-decisions:
  - "Fail every allocation ordinal actually observed from a successful candidate load, in both unloaded and matched battery-history sessions."
  - "Normalize the selected core's monotonically increasing save generation to the public session generation beginning at each successful load."
  - "Calibrate wrong-status and real state divergence through the same ordinary public-consumer comparisons used by normal cases."

patterns-established:
  - "Allocation evidence reports baseline request size, failed ordinal, before/after live counts, and final destroy balance per layout and history."
  - "Negative controls count only when a bounded child exits with the exact case-specific ordinary-comparator diagnostic."

requirements-completed:
  - CORE-08
  - CONF-02
  - REAL-01
requirements-pending:
  - CORE-03

coverage:
  - id: D1
    description: "All 21 valid allocation layouts are measured after a successful load, then every observed candidate allocation failure is checked against unloaded and battery-history state with ownership balance."
    requirement: CORE-08
    verification:
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#nesturbator_load_allocations; build/check/ctest-output.log allocation_baseline and allocation_observation rows"
        status: pass
      - kind: other
        ref: "./scripts/check.sh; required result inventory build/check/required-results.tsv"
        status: pass
    human_judgment: false
  - id: D2
    description: "Known executable battery content passes default and explicit configuration, replacement/reset, and the declared trainer variant with three literal frames."
    requirement: REAL-01
    verification:
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#nesturbator_load_positives"
        status: pass
      - kind: integration
        ref: "build/check/ctest-output.log; P01, P03 and P05 assertion-complete markers"
        status: pass
    human_judgment: false
  - id: D3
    description: "The normal H01-01 tracer passes; the wrong-status child reports expected 0 versus actual 1, and a real subject-only advance is detected as a media-byte change at offset 0."
    requirement: CONF-02
    verification:
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#nesturbator_load_oracle_controls; cmake/ExpectNesturbatorLoadFailure.cmake"
        status: pass
      - kind: other
        ref: "build/check/ctest-output.log; normal=pass, wrong-status=ordinary-mismatch, divergence=media-bytes offset=0"
        status: pass
    human_judgment: false
  - id: D4
    description: "The canonical local route retains all regressions and verifies the relocated installed consumer and save/restart path on the selected macOS arm64 profile."
    requirement: REAL-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/ctest-output.log: 18/18 CTests and build/check/required-results.tsv: 19/19 required rows"
        status: pass
      - kind: integration
        ref: "build/check/relocation-reports/relocate-libfuturo-relocate.tNi3kP.txt; installed-consumer save/restart"
        status: pass
    human_judgment: false

metrics:
  duration: 22min
  completed: 2026-11-01
status: complete
---

# Phase 02 Plan 06: Allocation Refusal and Load-Oracle Calibration Summary

**The pinned Nesturbator consumer now checks every observed allocation refusal across 21 layouts, separate executable reset positives, and exact status/media mismatch controls.**

## Performance

- **Duration:** 22 minutes
- **Started:** 2026-11-01T19:59:51Z
- **Completed:** 2026-11-01T20:22:14Z
- **Tasks:** 2
- **Files modified:** 9

## Accomplishments

- Measured candidate-load allocations for F01–F21 only after successful baselines. Each layout observed one candidate allocation, so ordinal 1 was refused in both unloaded and matched battery-history instances. The ordinary checks observed LF_RESOURCE_EXHAUSTED, unchanged ownership sets, and balanced destruction.
- Added separate positive cases for default and explicit configuration (P01), replacement/reset after three old frames and pending input (P03), and the known trainer fixture (P05). They check literal media bytes, generation, frame/tick progression, input, and trainer offsets; arbitrary classification images are not advanced.
- Added bounded oracle children that first require the normal H01-01 tracer to pass, then require the ordinary status check to report expected=0 actual=1 and the ordinary loaded-media comparison to report the first changed byte at offset 0.
- Preserved the canonical regression route. ./scripts/check.sh passed all 18 CTests, all 19 required result rows, and the relocated installed-consumer save/restart check on local macOS 26.6.2 arm64 with Apple Clang 21.0.0.

## Observed Candidate Allocation Calls

Every row had observed_count=1 and failure_ordinal=1. Each refusal was run with both unloaded and loaded histories. Live entries were unchanged by refusal (5 before/after unloaded; 6 before/after loaded), and all instances destroyed with complete balance.

| Layout | Matrix case | Requested bytes |
|---|---|---:|
| F01 | B00-01 | 24592 |
| F02 | B00-03 | 24592 |
| F03 | H04-03 | 33296 |
| F04 | B00-03+trainer | 33296 |
| F05 | B20-03 | 4202512 |
| F06 | B20-06 | 57360 |
| F07 | B30-06 | 65552 |
| F08 | B70-03 | 270352 |
| F09 | B12-01 | 40976 |
| F10 | B12-02 | 49168 |
| F11 | B12-05 | 49168 |
| F12 | B12-08 | 57360 |
| F13 | mapper1-P512-C-R-W32 | 565264 |
| F14 | B12-09 | 565264 |
| F15 | E05-01 | 57872 |
| F16 | E04-02 | 49680 |
| F17 | B41-01 | 40976 |
| F18 | B41-02 | 49168 |
| F19 | B41-03 | 49168 |
| F20 | B40-08 | 40976 |
| F21 | X03-01 | 49680 |

The largest observed candidate request was 4,202,512 bytes, below the 8 MiB per-allocation limit. The injection limits remain 32 calls, 128 live entries, and 96 MiB of owned bytes.

## Task Commits

1. **Task 1 RED:** b8ca977 — test(02-06): assert candidate allocation refusal
2. **Task 1 GREEN:** 8d265ec — feat(02-06): sweep allocation failures and reset positives
3. **Task 2 RED:** 4be2198 — test(02-06): calibrate load mismatch controls
4. **Task 2 GREEN:** 708b857 — feat(02-06): calibrate status and media mismatch assertions

The task ledger measures four commits from plan_head_before 5bbc5bc7274bddbf7ad437b0963546d8fcd00592 through plan_head_after 708b8570ddcb9912cd97c1577e462627186671c0. The final plan-metadata commit is separate.

## TDD Gate Compliance

- **Task 1 RED:** build/check/tdd-red-task1.json was classified RED_EVIDENCE_OK. The named allocation test executed and failed its intended semantic assertion: layout F01/B00-01 expected LF_RESOURCE_EXHAUSTED but observed LF_OK. It did not fail during setup, build, or discovery. RED commit b8ca977.
- **Task 1 GREEN:** the observed-allocation sweep and reset positives passed focused checks and the final canonical route. GREEN commit 8d265ec.
- **Task 2 RED:** build/check/tdd-red-02-06-task2.json was classified RED_EVIDENCE_OK. The normal tracer passed; the wrong-status path reached the expected/actual status comparison and the subject-only public advance changed loaded state. The wrapper rejected the old generic diagnostics, which was the planned assertion gap. RED commit 4be2198.
- **Task 2 GREEN:** shared status and media-byte comparators now emit the exact case and first differing offset, and the bounded wrapper accepts only the normal pass and both intended exit-1 diagnostics. Focused and canonical checks passed. GREEN commit 708b857.
- No REFACTOR gate was needed.

## Files Created/Modified

- cmake/ExpectNesturbatorLoadFailure.cmake — bounded normal and negative-control child checks.
- tests/nesturbator_load_cases.h — candidate allocation class descriptors.
- tests/nesturbator_load_support.h — bounded candidate-only allocator tracking and injection.
- tests/nesturbator_load_corpus.c — allocation sweep, known executable positives, and shared status/media comparators.
- CMakeLists.txt and scripts/check.sh — required tests, markers, and inventories.
- src/nesturbator_adapter.c, include/libfuturo/libfuturo.h, and docs/nesturbator-profile.md — per-successful-load public media-generation behavior.

## Decisions Made

- Use only successfully loaded known fixtures for guest advancement; classification inputs remain load-and-destroy cases.
- Keep the selected core's monotonically increasing internal save generation private and expose generation relative to the most recent successful load, matching the documented session behavior and replacement/reset oracle.
- Keep concurrency, cancellation, signal safety, crash recovery, broad gameplay accuracy, and other target qualification outside this plan's evidence.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Reset public media generation at successful replacement**
- **Found during:** Task 1 (known executable replacement/reset positive)
- **Issue:** The selected core's save generation is monotonic for the lifetime of its instance and does not reset on cartridge replacement, so the public media generation remained nonzero immediately after a successful new load.
- **Fix:** Record the core generation at successful load and report the delta since that baseline. Reject a raw generation that moves below the baseline.
- **Files modified:** src/nesturbator_adapter.c, include/libfuturo/libfuturo.h, docs/nesturbator-profile.md
- **Verification:** P03 checks zero media/generation immediately after replacement, then three fresh matched frames; the canonical route passed.
- **Committed in:** 8d265ec

**Total deviations:** 1 auto-fixed bug (Rule 1). The fix was required for the planned reset behavior and stayed within the adapter contract.

## Issues Encountered

The required plan ledger is stored under .git. Its narrowly scoped Git metadata write and normal task commits used the authorized escalation path; repository hooks ran and no hook bypass was used.

## User Setup Required

None.

## Remaining Scope

CORE-03 remains pending. These checks cover the 21 declared valid allocation classes and all observed candidate allocation positions for the selected pin; they do not prove hidden-state equality for arbitrary inputs or complete the remaining parser-input, instrumentation, and focused installed-proof work assigned to Plans 02-07 and 02-08. Evidence is local to the selected macOS arm64 profile.

## Next Phase Readiness

Plan 02-06 is complete and its allocation and oracle evidence is committed. The sequential phase orchestrator may continue with Plan 02-07. Do not mark Phase 02 complete from this plan.

---
*Phase: 02-real-core-session-and-defined-failures*
*Completed: 2026-11-01*

## Self-Check: PASSED

- SUMMARY exists at the required phase path.
- Task commits b8ca977, 8d265ec, 4be2198, and 708b857 are ancestors of HEAD.
- Structured coverage parsed without errors; all four deliverables have passing automated evidence.
