---
phase: 02-real-core-session-and-defined-failures
plan: "07"
subsystem: testing
tags: [cmake, nesturbator, asan, ubsan, parser-instrumentation]

requires:
  - phase: 02-06
    provides:
      - Exact-pin Nesturbator public consumer and fixed 307-case load corpus
provides:
  - Private exact-pin Nesturbator test target with its CPU object under ASan/UBSan
  - Fail-closed actual compile/link/archive scope evidence and calibrated controls
affects: [02-08, CORE-03]

actuals:
  tokens: 9169.5
  tasks: 2
  commits: 2
plan_head_before: 888d473dbab465f1354f15316ff107419502be5
plan_head_after: 193e9b236ca1dcddddcef570c877138f293466a3

tech-stack:
  added: []
  patterns:
    - Copy the verified upstream target source list and replace its CPU object expression for test-only instrumentation
    - Match fresh compile database records to the exact target object path and source file
    - Verify ordinary archive symbols and relocated consumer behavior independently from test instrumentation

key-files:
  created:
    - cmake/NesturbatorInstrumented.cmake
    - cmake/CheckInstrumentationScope.cmake
  modified:
    - CMakeLists.txt
    - scripts/check.sh

key-decisions:
  - "Compile the exact pinned core and CPU with ASan/UBSan only in noninstalled test targets; keep normal installed targets on the ordinary archive."
  - "Treat compiler commands, target object ownership, linker command, archive symbols, and retained installed-consumer execution as separate evidence."

patterns-established:
  - "Instrumentation scope is proven from fresh compile commands for each source and its specific target object, not inferred from runtime linkage."
  - "Checker controls require a clean fixture to pass and missing flags, missing CPU records, empty evidence, wrong target ownership, and normal-target sanitizer leakage to fail."

requirements-completed:
  - CORE-08
  - REAL-01
requirements-pending:
  - CORE-03

coverage:
  - id: D1
    description: "The exact pinned parser/core and CPU object, both libfuturo test-library units, and the corpus consumer compile with ASan/UBSan and frame pointers; the corpus links the private instrumented archives."
    requirement: CORE-03
    verification:
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#instrumentation_scope; build/check/instrumentation-scope.txt"
        status: pass
      - kind: integration
        ref: "./scripts/check.sh; build/check/ctest-results.junit.xml#nesturbator_load_corpus"
        status: pass
    human_judgment: false
  - id: D2
    description: "Normal libfuturo and Nesturbator compile records and archives have no sanitizer requirements or runtime references; the relocated installed consumer still links and runs."
    requirement: CORE-08
    verification:
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#instrumentation_scope; build/check/instrumentation-scope.txt"
        status: pass
      - kind: integration
        ref: "build/check/required-results.tsv; build/check/relocation-reports/relocate-libfuturo-relocate.u85FCr.txt"
        status: pass
    human_judgment: false
  - id: D3
    description: "The required local route retains the exact-pin public consumer, full parser corpus, and relocated installed save/restart proof."
    requirement: REAL-01
    verification:
      - kind: integration
        ref: "build/check/ctest-results.junit.xml#nesturbator_load_corpus; build/check/ctest-results.junit.xml#nesturbator_load_positives"
        status: pass
      - kind: integration
        ref: "build/check/required-results.tsv#installed_consumer_save_restart"
        status: pass
    human_judgment: false

duration: 11min
completed: 2026-11-01
status: complete
---

# Phase 02 Plan 07: Isolated Parser Instrumentation Summary

**The exact pinned Nesturbator parser and CPU now run in the corpus through a private ASan/UBSan build, while installed archives remain sanitizer-free.**

## Performance

- **Duration:** 11 min
- **Started:** 2026-11-01T20:29:01Z
- **Completed:** 2026-11-01T20:39:54Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments

- Added private, noninstalled nesturbator_instrumented_cpu and nesturbator_instrumented targets from the exact verified source lists. The corpus now links this core through libfuturo_test; the installed libfuturo and ordinary Nesturbator archive stay on their existing targets.
- Added required instrumentation_scope evidence from fresh compile_commands.json records. It confirms ASan/UBSan plus frame-pointer flags on 19 pinned core units, both libfuturo_test units, and the corpus consumer, and checks the corpus link command uses the private archives.
- Added fail-closed controls for a clean fixture, missing parser flags, missing CPU record, empty evidence, wrong target ownership, and sanitizer flags on a normal target. The checker also inspects ordinary archive undefined symbols and emits a path-free report with archive digests and consumer classifications.
- The final ./scripts/check.sh passed 19/19 CTests and all 20 required result rows. The relocated installed consumer save/restart check passed.

## Task Commits

1. **Task 1: Run the corpus with the verified parser and CPU compiled under ASan/UBSan** — 736f26a (feat)
2. **Task 2: Require actual flag coverage and detect normal archive contamination** — 193e9b2 (test)

The separate plan-metadata commit records this summary and state updates.

## Files Created/Modified

- cmake/NesturbatorInstrumented.cmake — private exact-pin static target and unit manifest.
- cmake/CheckInstrumentationScope.cmake — actual compile/link/archive assertions and negative controls.
- CMakeLists.txt — compile-command export and required instrumentation-scope CTest.
- scripts/check.sh — canonical result marker and evidence digest in the verification identity.

## Decisions Made

- Keep sanitizer compile requirements private to test targets. No sanitizer settings were added to installed targets or exports.
- Require actual compiler records tied to each CMake object target, the corpus linker command, ordinary archive symbol scans, and the existing relocated consumer route.

## Deviations from Plan

None — plan executed as written.

## Issues Encountered

The first checker-control run showed that CMake wrapped a long diagnostic across lines. The checker now normalizes captured output before matching; all six controls and the final required route pass.

## User Setup Required

None.

## Next Phase Readiness

Plan 02-07 is complete. CORE-03 remains pending until Plan 02-08's focused installed proof and the phase orchestrator's final reconciliation. Phase 02 remains in progress; this plan does not mark the phase complete.

## Self-Check: PASSED

- Summary and all created implementation files exist.
- Task commits 736f26a and 193e9b2 are ancestors of the current plan head.
- The plan ledger measures two task commits from 888d473dbab465f1354f15316ff107419502be5b.
