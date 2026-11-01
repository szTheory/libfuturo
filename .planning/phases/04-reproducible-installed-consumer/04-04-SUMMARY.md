---
phase: 04-reproducible-installed-consumer
plan: 04
subsystem: testing
tags: [cmake, ctest, installed-consumer, identity, macos]

requires:
  - phase: 04-reproducible-installed-consumer
    provides: Relocated consumer save/restart journey and shared normative conformance baseline.
provides:
  - Calibrated required-result validator with separate applicability, outcome, and failure detail.
  - One canonical local route for required CTests and the relocated real-core save/restart consumer.
  - Relative-path source, dependency, toolchain, fixture, installed-file, executable, and result identity record.
  - Updated reproduction and evidence-limit documentation.
affects: [phase verification, future downstream integrators]

actuals:
  tokens: 12731
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns: [CTest process sidecar for cancellation, fail-closed required-result aggregation, relative-path byte identity]

key-files:
  created:
    - cmake/ValidateRequiredResults.cmake
    - scripts/probe-ctest-cancellation.sh
  modified:
    - CMakeLists.txt
    - scripts/check.sh
    - tests/installed-consumer/relocate-consumer.sh
    - docs/development.md

key-decisions:
  - "Classify CTest cancellation using parent-process signal and exit facts alongside fresh inventory and JUnit; JUnit alone cannot identify an interrupted run."
  - "Record exact installed bytes with sorted relative SHA-256 digests and the consumer executable digest, while explicitly making no authenticity or reproducible-build claim."
  - "Keep the current hosted profile unsupported for this local run; the spent hosted-dispatch allowance remains unchanged."

patterns-established:
  - "Required CTest results use fresh JSON-v1 registration, JUnit case status, process facts, CTest pass output, and expected proof markers."
  - "The relocated consumer report records package resolution, per-stage path isolation, fixture provenance, and exact artifact hashes without absolute local paths or save payloads."

requirements-completed: [CONS-01, CONS-02, AUTO-01, AUTO-02, AUTO-03]
coverage:
  - id: D7
    description: "Controlled CTest evidence distinguishes signal-driven cancellation from ordinary failure, test timeout, disabled or missing registration, absent report, and missing proof; required negative outcomes fail closed."
    requirement: AUTO-03
    verification:
      - kind: integration
        ref: "sh scripts/probe-ctest-cancellation.sh build/check && cmake -DRESULT_CASES=all -P cmake/ValidateRequiredResults.cmake"
        status: pass
      - kind: integration
        ref: "required_result_controls in ./scripts/check.sh"
        status: pass
    human_judgment: false
  - id: D8
    description: "A separate consumer builds and runs the real Nesturbator A/V and generated save/restart journey using the moved installed package while checkout, build, and staging paths are unavailable during its stages."
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/relocation-reports/relocate-libfuturo-relocate.ECw6f8.txt"
        status: pass
    human_judgment: false
  - id: D9
    description: "The single local route covers all 14 required CTests, including conformance, process-group cleanup, and contract traceability, plus the relocated consumer save/restart journey."
    requirement: AUTO-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/ctest-results.junit.xml"
        status: pass
    human_judgment: false
  - id: D10
    description: "Every required route result has a truthful applicability, outcome, registration, execution, proof, detail, and relative result reference; the unrun hosted profile remains explicitly unsupported."
    requirement: AUTO-02
    verification:
      - kind: other
        ref: "build/check/required-results.tsv"
        status: pass
    human_judgment: false
  - id: D11
    description: "The identity record and developer guide state the exact local source/core/toolchain profile, fixture identity, installed-file and executable digests, reproduction inputs, and evidence limits without absolute paths or raw saves."
    requirement: CONS-02
    verification:
      - kind: other
        ref: "build/check/verification-identity.txt; docs/development.md"
        status: pass
    human_judgment: false

duration: 17min
completed: 2026-11-01
status: complete
---

# Phase 4 Plan 4: Canonical Identity-Bound Verification Summary

**The canonical macOS arm64 route now validates 14 required CTests and the relocated real-core save/restart consumer, with fail-closed results and exact artifact identity.**

## Performance

- **Duration:** 17 min
- **Started:** 2026-11-01T15:30:22Z
- **Completed:** 2026-11-01T15:47:36Z
- **Tasks:** 2
- **Files modified:** 6

## Accomplishments

- Probed CTest failure, skip, disabled/missing registration, timeout, signal interruption, absent report, and missing-proof cases. The interrupted CTest process exited 143 after SIGTERM and wrote no JUnit report; its process sidecar and fresh JSON inventory preserve the cancellation evidence.
- Added a CMake-native validator that rejects every required missing or negative result and keeps advisory/unsupported applicability separate from outcome.
- Extended `./scripts/check.sh` to verify exact required test, target, and route manifests; run CTest and the relocated consumer save/restart journey; and emit a path-free identity record.
- The committed-source canonical run passed 13 CTests and 14 required route checks. Its identity record names source commit `88587f52f3c5abfa70cc55d8dd3b5bf6bb05f743`, the exact Nesturbator pin, local toolchain/profile, fixture digest, 16 installed-file digests, consumer executable digest, and relative result references.
- After phase-level review fixes, the canonical route passed all 14 CTests and all 15 required result rows, including installed-consumer A/V and save/restart. The route now also checks package redirect resistance, plain consumer linking without sanitizer runtimes, required C17 mode, and cleanup of a TERM-resistant descendant created during cancellation. Current evidence is in `build/check/verification-identity.txt`.
- Updated `docs/development.md` with the full test inventory, reproduction command, result files, and unrun/unsupported evidence boundaries.

## Task Commits

1. **Task 1: Probe and implement truthful required-result normalization** — `c2d89e7` (`test: calibrate required result normalization`)
2. **Task 2: Bind package identity and every acceptance result to the canonical route** — `88587f5` (`feat: add canonical identity-bound verification route`)

**Plan metadata:** Pending commit below.

## Files Created/Modified

- `scripts/probe-ctest-cancellation.sh` — bounded CTest/JUnit and process-signal probe with inspectable sidecar facts.
- `cmake/ValidateRequiredResults.cmake` — controlled negative-result validator and canonical route aggregator.
- `CMakeLists.txt` — registers result-control and contract-traceability tests and generates the route manifest.
- `scripts/check.sh` — runs the full required inventory, relocated consumer, result validation, and identity record generation.
- `tests/installed-consumer/relocate-consumer.sh` — records source/core/toolchain identity and hashes the installed files and tested executable.
- `docs/development.md` — documents the reproducible route and precise evidence limits.

## Decisions Made

- CTest's JUnit report alone cannot distinguish a signal-interrupted run. The normalizer uses the recorded parent exit/signal facts together with JSON inventory, JUnit, CTest output, and proof markers.
- SHA-256 values identify the exact bytes tested. They do not claim authenticity or reproducible builds.
- The hosted current-profile row stays unsupported and missing for this local run; the prior hosted-run allowance remains spent.

## Deviations from Plan

None — both tasks and their required checks completed within the selected local macOS arm64 profile.

## Issues Encountered

An early validator iteration rejected successful CTest rows because its log matcher omitted CTest's dot padding. The matcher was corrected, and the full canonical route passed again against the committed source revision.

## Phase-Level Review and Regression

- The final standard-depth review found no remaining issues. The disposition ledger records fixes for all findings from earlier review iterations.
- The final local route passed 14/14 required CTests and 15/15 required result rows on macOS 26.6.2 arm64 with Apple Clang 21, CMake/CTest 4.4.3, and SDK 26.5. Hosted current-profile verification remains explicitly unsupported.
- The Nesturbator package redirect controls, C17 consumer settings, plain non-sanitized link, and late-descendant process-group cleanup are recorded in the current identity and relocation reports.

## User Setup Required

None.

## Next Phase Readiness

The plan implementation, final code review, security record, and regression gate are complete. The phase-goal verdict is recorded in `04-VERIFICATION.md`; no Phase 5 work is included.

---
*Phase: 04-reproducible-installed-consumer*
*Completed: 2026-11-01*
