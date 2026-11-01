---
phase: 04-reproducible-installed-consumer
plan: 03
subsystem: testing
tags: [contract, conformance, cmake, c17]

requires:
  - phase: 04-reproducible-installed-consumer
    provides: Relocated real-core consumer journey and profile-specific lifecycle, ownership, time, input, and media behavior.
provides:
  - Shared normative baseline with stable obligation IDs and traceability to declarations, examples, profiles, and assertions.
  - Public-boundary positive conformance plus two targeted, obligation-specific implementation variants.
affects: [04-04, canonical verification]

actuals:
  tokens: 8808
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns: [Stable contract obligation IDs, exact-mismatch negative controls]

key-files:
  created:
    - docs/contract.md
    - cmake/CheckContract.cmake
    - tests/conformance.c
    - cmake/ExpectConformanceFailure.cmake
  modified:
    - CMakeLists.txt
    - include/libfuturo/libfuturo.h
    - docs/synthetic-profile.md
    - docs/nesturbator-profile.md
    - examples/synthetic/main.c
    - src/synthetic.c

key-decisions:
  - "Use stable IDs for shared contract obligations and keep profile-specific values in profile documentation."
  - "Calibrate failed-load state preservation and guest-unit accounting with private test-only variants that reuse the same public assertions."

patterns-established:
  - "Each shared obligation points to public declarations, an example, the owning profile rule, and executable assertions."
  - "Negative controls require the normal executable to pass and exact obligation-linked observed-versus-expected mismatches from isolated variants."

requirements-completed: [SPEC-01, CONF-03]
coverage:
  - id: D5
    description: "The shared normative baseline defines stable lifecycle, ownership, load, input, time, limit, error, and host-postcondition obligations, with a traceability checker covering declarations, examples, both profiles, and assertions."
    requirement: SPEC-01
    verification:
      - kind: other
        ref: "cmake -P cmake/CheckContract.cmake && git diff --check HEAD"
        status: pass
    human_judgment: false
  - id: D6
    description: "The same public conformance assertions pass against the normal implementation and detect isolated failed-load and guest-time defects with their exact obligation IDs and mismatches."
    requirement: CONF-03
    verification:
      - kind: integration
        ref: "cmake --build build/check --target conformance && ctest --test-dir build/check --output-on-failure -R conformance --no-tests=error"
        status: pass
      - kind: other
        ref: "build/check/Testing/Temporary/LastTest.log"
        status: pass
    human_judgment: false

duration: 10min
completed: 2026-11-01
status: complete
---

# Phase 4 Plan 3: Shared Contract and Conformance Summary

**A stable, cross-referenced shared contract now has a passing public conformance baseline and two targeted negative controls.**

## Performance

- **Duration:** 10 min
- **Started:** 2026-11-01T15:20:30Z
- **Completed:** 2026-11-01T15:30:22Z
- **Tasks:** 2
- **Files modified:** 10

## Accomplishments

- Defined eight normative obligations and linked each to public declarations, the synthetic example, profile-specific documentation, and executable assertions without duplicating profile values.
- Added a traceability checker that validates obligation IDs, normative keywords, and mapped assertion targets.
- Added public API checks for unsupported-load state preservation and exact synthetic guest-unit accounting. The normal implementation passes; two private implementation variants fail at the intended assertions with exact IDs and observed-versus-expected values.
- Kept both behavior variants outside install/export targets and registered conformance in the required-result manifest.

## Task Commits

1. **Task 1: Define and cross-reference the shared normative obligations** — `fa404b0` (`docs: define shared normative contract`)
2. **Task 2: Calibrate obligation-linked positive and negative conformance** — `6822a6a` (`test: calibrate contract conformance violations`)

**Plan metadata:** Pending commit below.

## Files Created/Modified

- `docs/contract.md` — normative obligations and stable-ID cross-reference index.
- `cmake/CheckContract.cmake` — verifies obligation references and traceability.
- `tests/conformance.c` — public-boundary positive assertions shared by normal and variant builds.
- `cmake/ExpectConformanceFailure.cmake` — requires a passing baseline and exact negative-control failures.
- `CMakeLists.txt` — adds the grouped conformance target, private variants, CTest, and required-result entry.
- `include/libfuturo/libfuturo.h` — points public declarations to relevant contract obligations.
- `docs/synthetic-profile.md` and `docs/nesturbator-profile.md` — link profile rules to the shared baseline.
- `examples/synthetic/main.c` — maps the example to its obligations.
- `src/synthetic.c` — contains the two compile-time-only test variants; normal target behavior is unchanged.

## Decisions Made

- Assigned stable IDs to shared rules while leaving numeric and core-specific rules in their existing profile documents.
- Chose failed-load state preservation and one-unit guest-time accounting as two materially different, high-consequence conformance controls.

## Deviations from Plan

None — both tasks were implemented as specified.

## Issues Encountered

None. Verification stayed within the approved local macOS arm64 profile; no hosted dispatch or sibling-repository operation was performed.

## User Setup Required

None.

## Next Plan Readiness

Plan 04-04 is ready to add the canonical evidence route, required-result validation, and cancellation controls.

---
*Phase: 04-reproducible-installed-consumer*
*Completed: 2026-11-01*
