---
phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof
plan: "01"
subsystem: api
tags: [muhtari, api-8, cmake, package-identity, local-verification]
requires: []
provides:
  - Explicit Muhtari API 8 profile selection and public profile/load/frame tracer
  - API-specific package identity checks and an installed API 8 profile consumer
  - Focused API 8 local check entry point with selector and package controls
affects: [phase-15-snapshot-qualification, installed-consumer, api-7-relocation]
actuals:
  tokens: 12249
  tasks: 3
  commits: 3
plan_head_before: e8bd7f3b340e641ee281e1ef9b96349a6b38442c
plan_head_after: 592eda32300b193601838ec091f7cf702e3225de
tech-stack:
  added: []
  patterns:
    - Exact source pin and API/version validation before exposing a linked core
    - Consumer checks compare package metadata and imported paths under the selected prefix
    - Focused API 8 checks report sampling separately from full qualification
key-files:
  created:
    - cmake/ExpectMuhtariApi8Package.cmake
    - scripts/check-muhtari-api8.sh
    - tests/installed-consumer/muhtari_snapshot.c
    - .planning/workstreams/machine-state/phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/deferred-items.md
  modified:
    - CMakeLists.txt
    - cmake/MuhtariProbe.cmake
    - cmake/libfuturoConfig.cmake.in
    - cmake/muhtariConfig.cmake.in
    - src/muhtari_adapter.c
    - src/synthetic.c
    - tests/installed-consumer/CMakeLists.txt
    - tests/installed-consumer/relocate-consumer.sh
key-decisions:
  - "API 7 remains the default; API 8 requires explicit selector 8 and its exact accepted source pin."
  - "The API 8 package smoke verifies installed identity, but does not qualify snapshot or relocated fresh-process behavior."
  - "The API 8 runner labels focused runs as sampling and reserves qualification for the complete future result manifest."
requirements-completed: []
requirements-covered-but-pending: [PROFILE-01, QUAL-04]
coverage:
  - id: D1
    description: "Explicit API 8 selection runs the API 8 public profile/load/input/frame/destruction path, while package controls preserve API 7 and default-off selection."
    requirement: PROFILE-01
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus profile; muhtari_api8_profile and muhtari_api8_package_modes"
        status: pass
    human_judgment: false
  - id: D2
    description: "An installed API 8 consumer checks exact API/version/source metadata and prefix-contained package artifacts, then runs the public profile smoke; this is not relocated qualification."
    verification:
      - kind: integration
        ref: "muhtari_api8_package_modes; API 8 downstream consumer build and muhtari_api8_profile"
        status: pass
    human_judgment: false
  - id: D3
    description: "A local API 8 runner exposes allowlisted focused sampling and a contract check, and rejects unsupported selectors and foreign package identities."
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus profile"
        status: pass
      - kind: other
        ref: "./scripts/check-muhtari-api8.sh --focus contract"
        status: pass
    human_judgment: false
duration: 33min
completed: 2026-11-08
status: complete
---

# Phase 15 Plan 01: API 8 Profile and Package Identity Summary

**Muhtari API 8 is selectable by its exact accepted pin and runs through the public `lf_*` consumer, with API-specific installed package identity checks.**

## Performance

- **Duration:** 33 minutes from the earliest recorded source edit; plan dispatch began earlier and its exact timestamp was not retained.
- **Started:** 2026-11-08T17:03:15Z (earliest changed source file)
- **Completed:** 2026-11-08T17:36:06Z
- **Tasks:** 3/3 implementation tasks completed
- **Files changed by this plan:** 12, including the deferred verification note

## Accomplishments

- Added an exact API selector: API 7 remains the default and API 8 selects Muhtari 0.11.1 at `d58f125297c4d63a7a8108112a5eafff6f53a76a`. Configure-time source checks retain the official origin, clean-tree, build-tree and override protections; runtime validation checks API 8, ABI 1, behavior 6 and state format 1.
- Added a public API 8 lifecycle consumer and exported selected API, version and source identity through both package configs. The installed consumer checks real artifact paths under its expected prefix and runs the same public profile smoke.
- Added a focused local API 8 runner and package-mode controls for the disabled selector, unsupported selectors, both supported package identities, and foreign config/archive resolution. The runner labels focus runs as sampling and does not claim full API 8 qualification.
- Kept API 7-only test registration and API 7 relocation expectations attached to API 7 selection. The relocation route now reads validated selected-source metadata rather than a single hardcoded pin declaration.

## Validation Results

- `./scripts/check-muhtari-api8.sh --focus profile` — passed; the public API 8 tracer and package-mode controls both passed. The package-mode test also built and ran the downstream API 7 and API 8 consumers, checked default-off behavior, and rejected foreign package identities.
- `./scripts/check-muhtari-api8.sh --focus contract` — passed.
- Task 1 direct configure/build/profile CTest and Task 2 install/downstream configure/build/profile CTest — passed.
- Task 3 selector guard RED mutation — `muhtari_api8_package_modes` failed on the intended assertion when a temporary mutation allowed selector 9; `gsd_run check tdd-red-evidence build/muhtari-api8/task3-red.json --raw` returned `RED_EVIDENCE_OK`. The selector source was restored and the profile/package group passed again.
- Initial sandboxed `./scripts/check.sh` — exited 1: 39/40 CTests passed; `installed_macos_host` could not construct `AVAudioPlayerNode` because the sandbox had no registered audio component. This failure was isolated to the sandboxed host-test environment.
- Host-access `./scripts/check.sh` rerun — passed: 40/40 CTests and 51/51 required results, including relocated save/restart, fresh-process snapshot and battery fresh-process snapshot routes. The repository workflow's read-only host probe confirmed audio components outside the sandbox; no host code or test requirement was changed.
- Static whitespace and shell syntax checks passed; commands: git diff --check and bash -n scripts/check-muhtari-api8.sh tests/installed-consumer/relocate-consumer.sh.

The full API 8 result manifest is intentionally not available in this plan. Snapshot, moved-consumer and complete A/B qualification remain assigned to later Plan 15-02 through 15-05 work.

## TDD Evidence

- **Task 15-01-01 RED:** The new public profile tracer returned `LF_INVALID_ARGUMENT` for `muhtari-ntsc-v2` before API 8 dispatch was wired. The target test executed and failed for the intended missing-profile behavior; `gsd_run check tdd-red-evidence` accepted its captured report.
- **Task 15-01-01 GREEN:** The exact API 8 source and profile dispatch were wired; the public tracer then passed through the final `--focus profile` run.
- **Task 15-01-03 RED/GREEN:** The package-mode negative control was mutation-tested against selector 9. The targeted CTest failed at its intended assertion under the temporary bad allowlist, the evidence validator accepted it, and the restored selector passed in the subsequent profile/package run.

## Task Commits

- `e464a3f` — `feat(15-01-01): select Muhtari API 8 and add public tracer`
- `3312487` — `feat(15-01-02): export Muhtari API package identity`
- `592eda3` — `test(15-01-03): add focused Muhtari API 8 route`

The GSD executor initially could not write Git metadata in the workspace sandbox. The orchestrator recovered the three scoped task commits above after the in-scope host checks passed. The plan summary and state/roadmap bookkeeping remain to be committed with the planning artifacts.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Kept package-mode dependency sources inside each local build tree**

- **Found during:** Task 15-01-03 package-mode verification.
- **Issue:** The default-off and API 7 package sub-builds pointed `FETCHCONTENT_BASE_DIR` at dependency directories outside their own build trees, so the project’s exact source-location guard correctly rejected configure.
- **Fix:** Removed the shared dependency-directory overrides; each CMake sub-build now owns its dependency source beneath its own build directory.
- **Files modified:** `cmake/ExpectMuhtariApi8Package.cmake`.
- **Verification:** `./scripts/check-muhtari-api8.sh --focus profile` passed after the fix.
- **Commit:** `592eda3` (`test(15-01-03): add focused Muhtari API 8 route`).

**Total deviations:** 1 auto-fixed test-harness bug. No dependency was added, no hosted workflow was changed or run, and no sibling repository was accessed.

## Issues Encountered

- The first sandboxed API 7 canonical run could not instantiate an AVFAudio component. The unchanged command passed after rerunning with host audio access, so no implementation item remains deferred.
- The summary self-check and state/roadmap advancement follow the successful task commits; the phase remains in progress at Plan 15-01.

## Requirements

This plan contributes profile and package-route evidence for `PROFILE-01` and `QUAL-04`, but it does not complete either phase-level requirement. The phase validation assigns additional profile result validation and relocated source/installed A/B evidence to Plans 15-04 and 15-05; therefore neither requirement was marked complete here.

## Next Phase Readiness

The API 8 profile and its exact installed package identity are ready for snapshot implementation. Plan 15-02 becomes runnable after the orchestrator records this plan’s progress. Do not treat the API 8 sampling command as qualification.

---
*Phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof*
*Completed: 2026-11-08*

## Self-Check: PASSED

- All 13 plan output/source artifacts listed above exist.
- Task commits `e464a3f`, `3312487`, and `592eda3` are present after `plan_head_before`; current plan code head is `592eda32300b193601838ec091f7cf702e3225de`.
- `./scripts/check.sh` passed with host audio access: 40/40 CTests and 51/51 required results.
- The phase remains in progress. The orchestrator will update roadmap/state after validating this summary and continue with Plan 15-02.
