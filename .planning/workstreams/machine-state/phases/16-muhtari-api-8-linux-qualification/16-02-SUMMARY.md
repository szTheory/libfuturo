---
phase: 16-muhtari-api-8-linux-qualification
plan: "02"
subsystem: testing
tags: [cmake, api8, installed-consumer, evidence-validation, linux, macos]
requires:
  - phase: 16-01
    provides: target-invariant API 8 consumer and current report identity
provides:
  - Portable moved-install consumer checks for the selected native target tuples
  - Exact API 8 source/installed report validation for current v0.12.0 evidence
affects: [16-03, 16-04]
actuals:
  tokens: 14485
  tasks: 2
  commits: 7
plan_head_before: d5f6e09633ca8a89bb010870d6bc2f21deca9b5e
plan_head_after: e3181bd9452011ac40d23c27244fd62d90160366
tech-stack:
  added: []
  patterns:
    - Verified executable target values are reported from the installed binary.
    - Evidence mutations start from a validated positive source/installed pair.
key-files:
  created:
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-02-red-evidence/result-controls.junit.xml
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-02-red-evidence/ctest-output.txt
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-02-red-evidence/red-record.json
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-02-red-evidence/implementation-first-control-run.txt
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-02-red-evidence/implementation-second-control-run.txt
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-02-red-evidence/cr01-route-path-red-green.txt
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-02-REVIEW.md
  modified:
    - tests/installed-consumer/relocate-muhtari-api8.sh
    - tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh
    - tests/installed-consumer/CMakeLists.txt
    - cmake/ExpectMuhtariApi8Package.cmake
    - cmake/ValidateMuhtariApi8Results.cmake
    - tests/muhtari_api8_result_controls.cmake
key-decisions:
  - Only Linux/x86_64 and Darwin/arm64 pairs with Muhtari v0.12.0/source 363b2e338f69ad7a71c4c7df93f76eea6e6fed0a are accepted.
  - CTest inventory, JUnit execution status, package bytes, report identities, and lifecycle facts remain required together.
  - Paired core archive digests must agree; fixture and ordered lifecycle claims must match each route's hashed CTest log.
  - Archive references must identify the route-specific source or moved-prefix artifact before its digest counts as evidence.
requirements-completed: []
requirements-deferred: [SNAP-24, QUAL-05]
coverage:
  - id: D1
    description: Moved API 8 consumer checks the installed binary and package boundary on the selected target tuples.
    requirement: SNAP-24
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus installed (Darwin/arm64, report api8-20261111T132003Z-16723)"
        status: pass
      - kind: integration
        ref: "Non-root Docker sampling run on linux/amd64 under an ARM Docker daemon; preserved report api8-20261111T132727Z-285"
        status: pass
      - kind: integration
        ref: "Native Linux x86_64 source/installed acceptance (plan 16-04)"
        status: unknown
    human_judgment: false
  - id: D2
    description: Validator binds core archive identity and route-specific paths plus fixture and ordered lifecycle claims to hashed CTest logs, and rejects target, identity, incomplete-test, and artifact mutations.
    requirement: QUAL-05
    verification:
      - kind: unit
        ref: "cmake -DPROJECT_ROOT=. -P tests/muhtari_api8_result_controls.cmake"
        status: pass
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus evidence after CR-01 route-path fix (supervisor controls, wrapper smoke, result controls; 3/3)"
        status: pass
      - kind: integration
        ref: "Canonical current source/installed pair (plan 16-04)"
        status: unknown
    human_judgment: false
duration: 38min
completed: 2026-11-11
status: complete
---

# Phase 16 Plan 02: Portable Installed Consumer and Evidence Validator Summary

The moved API 8 consumer now verifies the installed executable’s actual target format and architecture, while the validator accepts only current v0.12.0 evidence paired at Linux/x86_64 or Darwin/arm64. Post-review fixes bind core archives, fixture identity, and lifecycle claims to paired reports and hashed CTest logs.

## Performance

- **Duration:** 38 minutes
- **Completed:** 2026-11-11T13:51:25Z
- **Tasks:** 2/2
- **Source files modified:** 6

## Accomplishments

- The installed consumer supports Darwin/arm64 and Linux/x86_64, rejects explicit CMake cross-toolchain/compiler-target/emulator settings, and records verified target values from the downstream binary. macOS SDK/architecture options stay macOS-only; Linux sampling ran as UID 501.
- The production validator now requires Muhtari v0.12.0/source `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, exact selected OS/architecture pairs, complete CTest inventories, one executed JUnit case per required test, current sidecars and matching referenced bytes.
- Mutation controls build and validate separate positive pairs for both tuples before testing crossed tuples, historical identities, wrong API/ABI/behavior/state/profile/configuration/checkpoint/literals, incomplete inventory, cancellation, child-process failure and existing artifact/lifecycle regressions.

## Task Commits

1. **Task 1: Independently run the public A/B consumer from the moved installation** — `3b70388` (`feat`)
2. **Task 2 RED: Add selected-target positive baselines and preserve classifier evidence** — `7fb48a5` (`test`)
3. **Task 2 GREEN: Validate exact paired target evidence** — `ea18ce0` (`feat`)
4. **Complete plan summary and state** — `e357b4f` (`docs`)
5. **Critical review fixes CR-01/CR-02** — `06c2474` (`fix`)
6. **Record CR-01/CR-02 review resolution** — `13de21d` (`docs`)
7. **CR-01 follow-up: bind archive evidence to canonical paths** — `e3181bd` (`fix`)

## Verification

- `./scripts/check-muhtari-api8.sh --focus installed` passed on native macOS arm64. Its report is `build/muhtari-api8/evidence/api8-20261111T132003Z-16723/installed-route.report`, with verified `Darwin/arm64`, CTest exit 0, and report digest `c5b87189f6b50186c3ea9f4fadf945231e017cfda897413b274227037967413f`.
- The isolated Linux container sample passed the moved consumer and package-mode checks as a non-root process. It reported `Linux/x86_64` from the installed ELF binary and passed all six downstream registrations. The daemon was ARM and ran the linux/amd64 image through emulation, so this is sampling only. Evidence is preserved under `/private/tmp/libfuturo-api8-linux.JhgT7rLM/preserved-evidence/api8-20261111T132727Z-285/`; its report digest is `000a5c381fe934bd6a72d4cf2321d58e9e8eeff1a03e813c8c2a910205ef3bf9`.
- `cmake -DPROJECT_ROOT=. -P tests/muhtari_api8_result_controls.cmake` passed with both positive target baselines, rehashed installed-core substitution, installed-reference redirection, installed archive symlink, and consistent-report fixture/checkpoint mutations against unchanged hashed logs. The red-green record is in `16-02-red-evidence/cr01-route-path-red-green.txt`.
- After the CR-01 route-path follow-up, `./scripts/check-muhtari-api8.sh --focus evidence` passed 3/3: supervisor controls, `ValidateRequiredResults.cmake` wrapper smoke, and API 8 result controls.
- macOS and emulated Linux `--focus profile` package-mode checks passed. The first macOS package-mode attempt exposed that `CMAKE_HOST_SYSTEM_PROCESSOR` is empty in script mode; the incorrect assertion was removed while binary target verification remained. The failed attempt was diagnosed directly, then only the failed package-mode test was rerun and passed.

## TDD Evidence

- **RED:** The registered `muhtari_api8_result_controls` target ran and rejected the Linux positive pair with the existing `source-identity-or-status-platform` result. The GSD classifier returned `RED_EVIDENCE_OK` (`target_test_failed`). The unmodified JUnit report, console output and semantic record are in `16-02-red-evidence/`.
- **GREEN:** Both positive tuples and all retained/new mutation controls passed after the validator and fixture producer were updated. Two early control runs had incorrect expected reason prefixes; the validator rejected as designed. Those outputs and diagnosis are preserved in `implementation-first-control-run.txt` and `implementation-second-control-run.txt`.
- **REFACTOR:** No separate refactor commit was needed; the smoke producer now accepts explicit tuples while retaining its existing three-argument Darwin/arm64 wrapper default.

## Deviations from Plan

**1. [Rule 1 - Bug] Removed a script-mode host-processor assertion**
- **Found during:** Task 1 package-mode verification
- **Issue:** `CMAKE_HOST_SYSTEM_PROCESSOR` was empty in the package-check script despite the configured Darwin arm64 build, so the added assertion failed before the installed binary check.
- **Fix:** Kept the configured package architecture and SDK assertions, and relied on the installed executable inspection for verified target architecture.
- **Files modified:** `cmake/ExpectMuhtariApi8Package.cmake`
- **Verification:** Focused package-mode check passed on macOS and in the Linux container sample.
- **Committed in:** `3b70388`

## Post-review fixes

- **CR-01:** The source/installed pair now requires equal `libfuturo`, `nesturbator`, and `muhtari` archive digests. A control changes the installed Muhtari archive, updates its report digest and sidecar, and requires pair rejection.
- **CR-02:** Each route now matches the two fixture-identity lines in its hashed CTest log against the report and compares the complete ordered raw/verified supervisor event sequence with that log, including checkpoint close/reopen. Controls change both reports consistently and refresh sidecars while keeping logs unchanged; both are rejected.
- The synthetic source and installed core archives now contain identical bytes so positive pairs reflect the real copy relationship. Their CTest logs include the fixture and event sequence used by the same production validator.
- **Commit:** `06c2474`. Direct controls and the focused evidence group passed after these changes.
- The re-review found that digest equality still allowed the installed report to point at the source-build archive. Route validation now requires exact source-build/moved-prefix archive references, pins installed CMake config references under the moved prefix, and rejects symlink-backed paths. Positive-pair controls redirect the installed Muhtari reference to the source archive and replace the moved archive with a symlink; both are rejected.
- **Commit:** `e3181bd`. The focused evidence group passed 3/3, and the final review report is clean with zero findings.

## Issues Encountered

- The initial Docker bind-mount attempt failed the permission-isolation check because the mounted path remained traversable after chmod; it stopped before downstream configure or scenarios and is not qualification evidence. A disposable container-native source copy allowed the non-root emulated sample to run with the original source/build paths unavailable.
- Native Linux x86_64 and the canonical source/installed report pair remain unverified. Plan 16-04 owns native runner acceptance. No hosted CI or broad no-argument route ran.

## Next Phase Readiness

Plan 16-03 can proceed. SNAP-24 and QUAL-05 remain incomplete until plan 16-04 establishes the canonical current source/installed pair and native Linux x86_64 acceptance. No user setup is required for the completed local work.

---
*Phase: 16-muhtari-api-8-linux-qualification*
*Completed: 2026-11-11*

## Self-Check: PASSED

- Summary exists at the expected phase path.
- Task 1, RED, and GREEN commits are ancestors of the current plan head; RED precedes GREEN.
- Task 1, RED, GREEN, review-fix, and CR-01 route-path commits are ancestors of `plan_head_after`; RED precedes GREEN.
- Measured plan commits are 7, matching `plan_head_after`.
