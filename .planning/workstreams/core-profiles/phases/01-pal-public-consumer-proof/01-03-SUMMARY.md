---
phase: 01-pal-public-consumer-proof
plan: 03
subsystem: testing
tags: [muhtari, api8, pal, installed-consumer, cmake, evidence]
requires:
  - phase: 01-pal-public-consumer-proof
    provides: API 8 PAL profile/oracle and PAL refusal plus NTSC continuation controls from Plans 01-01 and 01-02.
provides:
  - The relocated installed consumer executes the same PAL public oracle as the source route.
  - Required source and installed PAL reports bind exact core, profile, configuration, fixture, LibFuturo source/build, consumer artifacts, and results.
  - Negative controls reject absent, skipped, failed, or cross-route identity-mismatched PAL evidence.
affects: [core-profiles-phase-02, canonical-api8-route]
actuals:
  tokens: 5765
  tasks: 2
  commits: 2
plan_head_before: beed6e75ef0f9108fceb1f131b29bb1e97d60d85
plan_head_after: 1b65655075d164da5ec17a44243f4d09764f7349
commits: 2
tech-stack:
  added: []
  patterns:
    - Extend the established source/installed report model with route-specific PAL identities and validate equality fail-closed.
    - Run the same public consumer and oracle from both the source tree and relocated installed package.
key-files:
  created: []
  modified:
    - CMakeLists.txt
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh
    - tests/installed-consumer/relocate-muhtari-api8.sh
    - scripts/check-muhtari-api8.sh
    - cmake/ValidateMuhtariApi8Results.cmake
    - tests/muhtari_api8_result_controls.cmake
key-decisions:
  - "Keep the PAL source and relocated-installed routes on one consumer/oracle and one existing evidence model."
  - "Require exact Muhtari v0.12.0, PAL profile/configuration, generated fixture, LibFuturo source/build, consumer binaries, and passing source/installed results."
  - "Keep Phase 1 qualification local to macOS arm64; native Linux and hosted qualification remain pending Phase 2 and its exact-source/ref gate."
patterns-established:
  - "Validator controls exercise missing, skipped, failed, and mismatched route evidence using synthetic report fixtures."
requirements-completed: [CONS-01]
coverage:
  - id: D1
    description: "The relocated installed package passes the same PAL public consumer and oracle as the source route, with dependency resolution from the moved prefix."
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus installed (relocated PAL consumer and package-resolution audit)"
        status: pass
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh (16/16 CTests; source and relocated installed reports validated)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The API 8 validator rejects absent PAL identity fields, skipped or failed route results, and mismatched source/install PAL oracle identity."
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/muhtari-api8 -R '^muhtari_api8_result_controls$' --output-on-failure (missing-field, skipped, failed, and cross-route mismatch controls)"
        status: pass
    human_judgment: false
  - id: D3
    description: "API 7/default-off and existing API 8 compatibility checks pass in the canonical local check; Linux and hosted qualification remain pending."
    verification:
      - kind: integration
        ref: "./scripts/check.sh (host-access run: CTest 40/40 and required-result validation 51/51)"
        status: pass
    human_judgment: false
duration: 41min
completed: 2026-11-11
status: complete
---

# Phase 01 Plan 03: PAL Installed Consumer and Evidence Summary

**The relocated package now passes the shared PAL public oracle, and canonical API 8 acceptance requires matching source and installed evidence for the exact tested inputs and artifacts.**

## Performance

- **Duration:** 41 minutes (from the first task commit to summary authoring)
- **Started:** 2026-11-11T19:39:04Z
- **Completed:** 2026-11-11T20:19:45Z
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments

- Registered the shared PAL consumer and oracle in the relocated installed package route, preserved the NTSC cases, and required evidence that compile/link resolution comes from the moved prefix. Updated the top-level installed inventory expectation from six tests to seven so the new PAL case is included in its pass gate.
- Extended the canonical API 8 route and validator to require the PAL source and installed test results and bind Muhtari v0.12.0 (`363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`), PAL profile/configuration, generated fixture, LibFuturo source/build, consumer artifacts and passing results.
- Added negative controls for missing identity fields, skipped installed results, failed source results, and cross-route PAL oracle identity mismatch.
- Confirmed the final local compatibility route passes on macOS arm64. Linux and hosted qualification remain pending Phase 2.

## Task Commits

1. **Task 01-03-01: Run the shared PAL consumer against the relocated package** — `45e2b48` (`feat`).
2. **Task 01-03-02: Require exact source and installed PAL evidence** — `1b65655` (`feat`).

## Checks

- `./scripts/check-muhtari-api8.sh --focus installed` — passed after the installed inventory expected count was updated to seven.
- `ctest --test-dir build/muhtari-api8 -R '^muhtari_api8_result_controls$' --output-on-failure` — passed 1/1, including absent, skipped, failed, and mismatched evidence controls.
- First unfiltered `./scripts/check-muhtari-api8.sh` run executed 16/16 CTests but the report validator rejected CTest's padded `Start  9:` output. The parser was corrected to accept the emitted whitespace; an independent validation of that run's reports then passed.
- Final unfiltered `./scripts/check-muhtari-api8.sh` — passed 16/16 CTests and source/installed report identity validation (CTest 74.85 seconds).
- Sandboxed `./scripts/check.sh` — failed 38/40 CTests. `installed_macos_host` aborted because AVFAudio reported `AVAudioPlayerNode` component initialization with `comp != nullptr` false; dependent `process_tree_cleanup` then failed and retained its test scratch. A read-only `AudioComponentCount` probe returned 0 in the sandbox and 134 with host access. Process inspection found no attributable LibFuturo test process remaining; the retained scratch was preserved.
- Final host-access `./scripts/check.sh` — passed 40/40 CTests and 51/51 required results. This was the single canonical rerun after confirming the restricted-environment failure and checking process provenance. The two sandbox failures were not hidden or treated as passing.
- `git diff --check`, `bash -n scripts/check-muhtari-api8.sh`, and `sh -n tests/installed-consumer/relocate-muhtari-api8.sh` — passed.

## Files Created/Modified

- `tests/installed-consumer/CMakeLists.txt` — registers PAL consumer tests in the installed project.
- `tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh` and `tests/installed-consumer/relocate-muhtari-api8.sh` — stage and run the shared PAL consumer after relocation and retain resolution evidence.
- `CMakeLists.txt` — expects the expanded seven-test installed inventory.
- `scripts/check-muhtari-api8.sh` — requires PAL source evidence and forwards source/installed report identities to validation.
- `cmake/ValidateMuhtariApi8Results.cmake` — fails closed on missing, skipped, failed, or mismatched PAL evidence.
- `tests/muhtari_api8_result_controls.cmake` — exercises the negative validator cases.

## Decisions Made

The existing public consumer and report path remain canonical for both routes. The installed route must prove that its moved prefix supplies dependencies. Phase 1 is local macOS arm64 evidence only; Phase 2 owns native Linux and hosted qualification.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking integration issue] Updated the installed inventory pass-gate count**

- **Found during:** Task 01-03-01.
- **Issue:** The root pass gate still expected six installed tests, so adding the required PAL test would make the existing gate fail its truthful inventory check.
- **Fix:** Updated the exact expected installed test count to seven.
- **Files modified:** `CMakeLists.txt`.
- **Verification:** Focused installed route passed and the final canonical check passed.
- **Committed in:** `45e2b48`.

**2. [Rule 1 - Bug] Accepted padded CTest start numbering in result parsing**

- **Found during:** First unfiltered API 8 route.
- **Issue:** The result validator rejected valid CTest output formatted as `Start  9:` despite all 16 tests passing.
- **Fix:** Updated the parser to accept CTest's padded start-number field and added that form to the smoke control.
- **Files modified:** `cmake/ValidateMuhtariApi8Results.cmake`, `tests/muhtari_api8_result_controls.cmake`.
- **Verification:** Validator controls passed; final unfiltered API 8 route passed and validated both reports.
- **Committed in:** `1b65655`.

**Total deviations:** 2 auto-fixed (one blocking inventory integration correction and one result-parser bug). No dependencies, CI jobs, retries, sibling repository operations, hardware tests, or hosted dispatch were added.

## Issues Encountered

The first unfiltered API 8 run exposed a CTest output parsing issue and was rerun after the parser fix. The initial sandboxed compatibility check exposed unavailable AVFAudio components and a dependent process-tree test failure; after the read-only host probe and process inspection, the one host-access canonical rerun passed. The retained process-tree scratch remains available for diagnosis and was not deleted.

## User Setup Required

None.

## Next Phase Readiness

Phase 1 source and relocated installed PAL consumer evidence is complete locally. Phase 2 can reuse the same route, oracle, controls and evidence. Native Linux and hosted qualification are still pending the exact-source/ref/workflow gate; no Linux or hosted result is claimed.

## Self-Check: PASSED

- This summary was written after verifying both task commits are ancestors of plan head `1b65655`.
- The plan-head ledger measured two commits from `beed6e75` through `1b65655`.
- The final API 8 and host-access compatibility routes passed as recorded above.

*Phase: 01-pal-public-consumer-proof*
*Completed: 2026-11-11*
