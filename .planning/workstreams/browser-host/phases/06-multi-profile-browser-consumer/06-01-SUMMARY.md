---
phase: 06-multi-profile-browser-consumer
plan: "01"
subsystem: browser-consumer
tags: [cmake, emscripten, muhtari, profiles]
requires:
  - phase: 05-installed-muhtari-session
    provides: Installed public-consumer patterns and the Muhtari API 8 contract
provides:
  - Ordered NTSC/PAL profile pairs bound into the Muhtari v0.12.0 web package identity
  - Public-header C consumer profile selection, descriptor validation, bounds and media capability guards
affects: [06-02, 06-03, browser-host]
actuals:
  tokens: 10923
  tasks: 2
  commits: 3
commits: 3
plan_head_before: 4c4891ff7c9fe99c02e245e1fc7a00fbd7de72d6
plan_head_after: 2e6f3f51b6cc2dd599ba938edded27549b6fc02b
tech-stack:
  added: []
  patterns:
    - Validate exported profile metadata against exact public API descriptors before guest operations
    - Bind the ordered supported profile/configuration set into the installed package fingerprint
key-files:
  created:
    - tests/browser/profile-contract.test.mjs
  modified:
    - CMakeLists.txt
    - cmake/MuhtariProbe.cmake
    - cmake/libfuturoWebConfig.cmake.in
    - docs/browser-host.md
    - scripts/check-browser-package.sh
    - tests/browser/battery-save-contract.test.mjs
    - tests/browser/browser-docs-contract.test.mjs
    - tests/web-consumer/CMakeLists.txt
    - tests/web-consumer/consumer.c
    - tests/web-package/CMakeLists.txt
key-decisions:
  - "Keep scalar package identity fields as explicit NTSC defaults while exporting both ordered profile/configuration pairs."
  - "Keep the native Muhtari pin and shared adapter unchanged while selecting v0.12.0 only for the browser package."
  - "Use the released PAL oracle for fixture PCM checks and preserve the fixture's original source/license provenance."
requirements-completed: [BUILD-04]
coverage:
  - id: D1
    description: "The relocated Muhtari v0.12.0 browser package binds both ordered profile/configuration pairs and links the existing NTSC consumer."
    requirement: BUILD-04
    verification:
      - kind: unit
        ref: "node --test tests/browser/browser-docs-contract.test.mjs (10/10 pass)"
        status: pass
      - kind: integration
        ref: "./scripts/check-browser-package.sh --consumer-only at 3b6cf3b4ce8d49333c36c19d3385064b77748c79"
        status: pass
    human_judgment: false
  - id: D2
    description: "The public-header consumer compiles the bounded profile selector, exact descriptor checks, active output limits and PAL media refusal; fast contracts cover those bridge requirements. Runtime browser behavior remains for later Phase 6 plans."
    verification:
      - kind: unit
        ref: "node --test tests/browser/profile-contract.test.mjs tests/browser/battery-save-contract.test.mjs (33/33 pass)"
        status: pass
      - kind: integration
        ref: "./scripts/check-browser-package.sh --consumer-only at 2e6f3f51b6cc2dd599ba938edded27549b6fc02b"
        status: pass
    human_judgment: false
duration: 29min
completed: 2026-11-11
status: complete
---

# Phase 06 Plan 01: Multi-Profile Browser Consumer Summary

**Muhtari v0.12.0 browser package identity now binds the ordered NTSC/PAL profiles and compiles a guarded profile-aware C consumer.**

## Performance

- **Duration:** 29 min
- **Started:** 2026-11-12T01:38:43Z (first task commit)
- **Completed:** 2026-11-12T02:07:24Z
- **Tasks:** 2
- **Files modified:** 11

## Accomplishments

- Exported the exact ordered NTSC and PAL profile/configuration pairs and bound them into the browser package fingerprint and installed report.
- Updated the browser-only core source to Muhtari v0.12.0/API 8 while preserving the native pin, default NTSC identity, and existing adapter.
- Added numeric profile selection and public descriptor checks in the installed C consumer, with active geometry/audio bounds and PAL media refusal before media API calls.
- Preserved the generated-fixture NTSC oracle and added the release-bound PAL sample oracle without changing the fixture's recorded provenance.

## Task Commits

1. **Task 1: Consume the v0.12.0 two-profile artifact through the relocated NTSC path** — `3b6cf3b` (`feat`)
2. **Task 2 RED: Add profile bridge contracts** — `a295baa` (`test`)
3. **Task 2 GREEN: Validate both browser profile descriptors** — `2e6f3f5` (`feat`)

The task ledger was based on Task 1's direct parent, `4c4891ff7c9fe99c02e245e1fc7a00fbd7de72d6`; it records three plan task commits.

## Files Created/Modified

- `CMakeLists.txt`, `cmake/libfuturoWebConfig.cmake.in`, and `tests/web-package/CMakeLists.txt` — ordered pair identity and exported package metadata.
- `cmake/MuhtariProbe.cmake` — browser-only v0.12.0/API 8 source pin.
- `scripts/check-browser-package.sh` and `tests/web-consumer/CMakeLists.txt` — stage the PAL oracle and check the complete installed profile set.
- `tests/web-consumer/consumer.c` — validated profile selection, bounds, capability reporting, output storage, and media refusal.
- `tests/browser/profile-contract.test.mjs` — new bridge/profile contracts.
- `tests/browser/browser-docs-contract.test.mjs`, `tests/browser/battery-save-contract.test.mjs`, and `docs/browser-host.md` — keep preflight, regressions, and current-source guidance aligned.

## Verification

- `node --test tests/browser/browser-docs-contract.test.mjs` — passed 10/10 before the Task 1 commit.
- Task 1 clean-clone `./scripts/check-browser-package.sh --consumer-only` at source `3b6cf3b4ce8d49333c36c19d3385064b77748c79` — passed; relocated package identity and NTSC link succeeded. Evidence: `/private/tmp/libfuturo-06-01-verify/build/browser-package/20261112T013950Z-67651/evidence/consumer-report.json`.
- TDD RED: `node --test --test-reporter=tap tests/browser/profile-contract.test.mjs` failed all four new target assertions before implementation; `gsd_run check tdd-red-evidence build/06-01-task2-red-evidence.json --raw` classified the failures as `RED_EVIDENCE_OK` / `target_test_failed`.
- `node --test tests/browser/profile-contract.test.mjs tests/browser/battery-save-contract.test.mjs` — passed 33/33; `git diff --check` and `bash -n scripts/check-browser-package.sh` passed before the Task 2 commit.
- Task 2 clean-clone `./scripts/check-browser-package.sh --consumer-only` at source `2e6f3f51b6cc2dd599ba938edded27549b6fc02b` — passed. The pinned Emscripten 7.0.0 build, package graph test, relocated package checks, and public-header consumer compile/link succeeded. Evidence: `/private/tmp/libfuturo-06-01-task2-verify/build/browser-package/20261112T020143Z-8997/evidence/consumer-report.json`.

The consumer-only checks compile and link the public consumer; they do not execute browser profile changes or prove runtime PAL rendering. Plan 06-03 owns that runtime evidence.

## Requirement Status

BUILD-04 is complete: the relocated package report and link check establish the exact release and ordered package identity. HOST-06, HOST-07, and HOST-08 remain pending until the later phase plans complete the visible selector, runtime output/timing, and save-capability behavior.

## Decisions Made

- Kept the scalar package profile/configuration identity as the explicit NTSC default while adding the full ordered profile set.
- Scoped Muhtari v0.12.0 to the browser route; native/API 7 remains unchanged.
- Used the existing release-bound PAL oracle and retained its independent relationship to the licensed battery fixture.

## Deviations from Plan

### Necessary supporting changes

1. Updated `cmake/MuhtariProbe.cmake`, which was omitted from the plan's `files_modified` list, so the web route actually selects the specified v0.12.0 source while native configuration retains its previous pin.
2. Updated `tests/browser/browser-docs-contract.test.mjs` because its package preflight checks the current guide/source identity before building.
3. Updated `tests/browser/battery-save-contract.test.mjs` to retain the existing teardown and audio-oracle regression checks after per-profile state cleanup moved into a shared helper.

These changes support the planned identity and cleanup behavior; no dependencies, workflow jobs, retries, or timeouts were added.

## Issues Encountered

The initial Git index update was denied by the sandbox. The same scoped task commit succeeded after the required Git operation was approved; no unrelated files were staged. The clean-clone package checks were run locally. Hosted CI was not dispatched because the exact tested-source/ref/workflow mapping is not available, as the plan directs.

## User Setup Required

None.

## Next Phase Readiness

The package and guarded C consumer are ready for Plan 06-02's browser host integration. Plan 06-03 must still prove runtime public profile queries and PAL/NTSC host behavior. The phase-level HOST requirements remain open until that work is verified.

## Self-Check: PASSED

The summary file exists, and all three task commits are ancestors of the current branch head.

---
*Phase: 06-multi-profile-browser-consumer*
*Completed: 2026-11-11*
