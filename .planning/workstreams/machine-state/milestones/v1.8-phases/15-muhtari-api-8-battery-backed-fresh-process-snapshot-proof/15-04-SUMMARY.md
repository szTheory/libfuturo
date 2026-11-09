---
phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof
plan: "04"
subsystem: testing
tags: [muhtari, api-8, relocation, evidence-validation, ctest, snapshot]

requires:
  - phase: 15-03
    provides:
      - Shared public API 8 A/B consumer suite and source fresh-process lifecycle proof
      - Supervisor event records, refusal matrix, and host-save custody checks
provides:
  - Independent moved-prefix API 8 public consumer route
  - Separate source and installed route result records bound to package, core, executable, fixture, checkpoint, and report identities
  - Fail-closed API 8 production result validation and adversarial mutation controls
affects: [15-05-contract-and-final-evidence, machine-state-qualification]

actuals:
  tokens: 24933
  tasks: 3
  commits: 10
commits: 10
plan_head_before: 56674af617cd7a1254029100c45cf2342190edf8
plan_head_after: c0384b1478d0207a2858ca782f33d196e4cd7206

tech-stack:
  added: []
  patterns:
    - Relocated public consumer builds from a moved install prefix with source and build fallback disabled
    - Each source/install route validates its own artifact hashes and checkpoint lifecycle identity
    - API 8 actual-result dispatch remains separate from the existing API 7 validation path

key-files:
  created:
    - cmake/ValidateMuhtariApi8Results.cmake
    - tests/installed-consumer/relocate-muhtari-api8.sh
    - tests/installed-consumer/relocate-muhtari-api8-consumer-stage.sh
    - tests/muhtari_api8_result_controls.cmake
  modified:
    - CMakeLists.txt
    - cmake/ValidateRequiredResults.cmake
    - scripts/check-muhtari-api8.sh
    - tests/installed-consumer/CMakeLists.txt
    - tests/muhtari_fresh_process_oracle_controls.sh
    - tests/muhtari_fresh_process_supervisor.sh

key-decisions:
  - "Keep source and moved-install routes independently built and independently reported; their checkpoint payload digests are route-local."
  - "The full wrapper qualifies only after every required root group and both production-validated route rows pass; focus modes remain sampling."
  - "Add no dependencies and make no API 7 validation changes."

patterns-established:
  - "Qualification rows point to distinct route reports and identity sidecars, then re-hash route-bound artifacts and current CTest evidence."
  - "A raw supervisor event and its separately verified lifecycle record each require one occurrence when both are part of the actual report."

requirements-completed: []
requirements-covered-but-pending: [PROFILE-01, SNAP-18, SNAP-19, SNAP-20, SNAP-21, SNAP-22, SAVE-11, QUAL-04]

coverage:
  - id: D1
    description: "Source and moved-install API 8 consumers independently pass the public A/B workflow and are accepted as separate required result rows."
    requirement: QUAL-04
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh — 12 root CTests; source and installed result rows passed"
        status: pass
    human_judgment: false
  - id: D2
    description: "The moved-prefix consumer runs all six shared public downstream tests with source/build fallback unavailable."
    requirement: PROFILE-01
    verification:
      - kind: integration
        ref: "build/muhtari-api8/evidence/api8-20261108T225058Z-64170/installed-ctest-output.log"
        status: pass
    human_judgment: false
  - id: D3
    description: "The production validator rejects the planned evidence mutations, report-identity tampering, and a missing installed report."
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus evidence — 3/3 tests passed in sampling mode"
        status: pass
      - kind: integration
        ref: "build/muhtari-api8/Testing/Temporary/LastTest.log — muhtari_api8_result_controls"
        status: pass
    human_judgment: false

duration: 143min
completed: 2026-11-08
status: complete
---

# Phase 15 Plan 04: Installed API 8 Consumer and Evidence Qualification Summary

**The source and moved-prefix API 8 consumers now pass the same public A/B suite, and the production validator accepts only separate, current, artifact-bound route evidence.**

## Performance

- **Duration:** 143 minutes from the earliest retained task RED report through the final passing full command.
- **Started:** 2026-11-08T20:28:39Z (earliest retained RED evidence)
- **Completed:** 2026-11-08T22:51:57Z (full qualification command)
- **Tasks:** 3/3
- **Files changed by this plan:** 10
- **Measured implementation commits:** 10, from `56674af617cd7a1254029100c45cf2342190edf8` through `c0384b1478d0207a2858ca782f33d196e4cd7206`.

## Accomplishments

- Installed API 8 to a temporary prefix, moved that prefix, then built and ran the unchanged shared public consumer suite against only the moved package and declared dependencies. The relocated downstream suite passed 6/6 tests; the original stage was absent and source/build fallback was unavailable during its configure, build, and CTest run.
- Ran separate source and installed A/B flows. Process A recorded the R2 checkpoint and verified R3 host save; fresh Process B imported R3 before guest work, restored R2, verified pre-rename failure custody, committed only after exact readback, and replayed the frozen frame 3 video, audio, and full-span battery values.
- Added production API 8 result validation that requires current registrations, enabled/executed/passing CTest records, ordered lifecycle evidence, named refusal/oracle evidence, route-specific artifact hashes, and report identity sidecars. The API 7 validation route remains unchanged.
- Rejected all 29 planned one-field mutation controls. The same production test also rejected a report-identity hash mutation and a missing installed report.
- The full wrapper ran all 12 root CTest groups, validated both separate required-result rows, and ended with `mode=qualification`, `result=pass`. The focused evidence wrapper passed 3/3 checks and correctly reported `mode=sampling`; it does not claim qualification.

## Final Route Identities

Run ID: `api8-20261108T225058Z-64170`
Source commit: `c0384b1478d0207a2858ca782f33d196e4cd7206`
Platform: Darwin / arm64
Muhtari: v0.11.1, source `d58f125297c4d63a7a8108112a5eafff6f53a76a`
Build fingerprint: `sha256:8d1993733287617631be4d7278e01e17b5bae5731d96c10a6c5f32aa8d385250`

| Artifact identity | Source route SHA-256 | Installed route SHA-256 |
| --- | --- | --- |
| LibFuturo archive | `7130abab0cfb588dcbc09fdc54e5cde2a002126df80d26c9b5b43278b35bd536` | `420c362c672547afdcd4c4ff7678d6f466390409335048ebe48268a01c88b1a3` |
| Nesturbator archive | `731ee172ffe6b2ccf60e57280de46fff7f3a4d7f87487c2672511e9038b2fe3d` | `d8247acaa009508ffb5de3bb6c414105fc7b8c59b24ccaf28a7396841b35eb7a` |
| Muhtari archive | `9106abf90bbac6cdcff0e537e001a282a9aa022cbf760c54efc9477d95789ecf` | `3b40ce5deb46677931162295a9da4cf804362b97a65024333ab4473f13d6c4b4` |
| Public consumer executable | `5755dc239ed1500a86096499253c03a54ddb61b155d2967dc75d8c3be228e51c` | `bf2b6c1bc60b1873e22a51f2377f8ab1ad796bdc9b1f6f94e449a84de0dfa655` |
| Generated fixture, 16,512 bytes | `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e` | `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e` |
| A/B checkpoint, 46,176 bytes | `cf4b6092c6358852b91d28c8d19ac248baf83b2f9f7781359dad74a4991995a5` | `fa6053218a4e4d376fec426fd8de1e14323346dc8825a895caf206a3e6367efe` |
| Route report | `d9e290298d1fdd5d9194c7fba0bc667d38cd548b376e09f42740f37feba7edd8` | `6b3f6e144cd8c1a1700f99135b7887789e5322e869ee97dd891912ca9289ef37` |

Installed CMake package config hashes are also recorded in the installed route report: LibFuturo `a8551595b45952f2b4aee0e1a60fcfa56a1ed9c191a0848e5bfa575da4c9f262`, Muhtari `aa34b0cac30318280810afb59a5a9186f89cd3ffba621f4b64f1ea2c7d7c7d4d`, and Nesturbator `dd79da551aa2b0df7ad37913a978f2e8cfdbe0fe8dc892df4fbf1eac3fed25ed`. The source and installed checkpoint hashes intentionally differ; each report validates its own extent and digest against its close/reopen lifecycle records.

The evidence directory is `build/muhtari-api8/evidence/api8-20261108T225058Z-64170/`. Its `required-results.tsv` records both routes as `passed`, with registration, enablement, execution, and proof all `TRUE`, and references each route report plus its identity sidecar.

## Validation Results

- `./scripts/check-muhtari-api8.sh --focus evidence` — passed, 3/3 evidence checks; reported sampling mode.
- `./scripts/check-muhtari-api8.sh` — passed, 12/12 root CTest groups; production validation accepted source and installed rows and reported qualification mode.
- Relocated downstream public suite — passed, 6/6 tests.
- `muhtari_api8_result_controls` — passed 29 planned mutation controls, one additional report-identity mutation, and the absent-installed-report rejection.
- Existing CMake/CTest/shell dependencies only; no dependency was added.

### Planned Mutation Controls

The 29 planned controls were: `duplicate-route-key`, `wrong-run-id`, `failed-ctest`, `timed-out-process`, `absolute-private-artifact-ref`, `missing-a-exit`, `reordered-checkpoint-and-import`, `missing-semantic-invalid-refusal`, `duplicate-refusal`, `duplicate-test-result`, `wrong-source-installed-fixture-identity`, `swapped-route`, `missing-pre-rename-recovery`, `wrong-replay-audio`, `wrong-replay-frame`, `wrong-replay-video`, `wrong-full-span-literal`, `wrong-effective-options`, `wrong-pending-boundary`, `wrong-replay-battery-digest`, `missing-current-test-registration`, `disabled-current-test-registration`, `junit-skipped-current-test`, `process-timeout-current-test`, `current-log-failure`, `missing-wrong-oracle-controls`, `current-archive-bytes-mismatch`, `swapped-source-core-archive`, and `swapped-source-consumer`. The separate `report-identity-hash` mutation and missing installed report case were also rejected.

## TDD Evidence

- Task 15-04-01 RED: `build/muhtari-api8/tdd-red-15-04-01.json` records the relocated consumer failing its downstream test-inventory assertion because the shared fixture, snapshot, installed A/B, and oracle tests were not yet registered. `gsd_run check tdd-red-evidence` returned `RED_EVIDENCE_OK`.
- Task 15-04-02 RED: `build/muhtari-api8/tdd-red-15-04-02.json` records the validator smoke failing because the production dispatcher did not yet accept the API 8 smoke case. `gsd_run check tdd-red-evidence` returned `RED_EVIDENCE_OK`.
- Full and focused runs also exposed report-parser and validator mismatches before their corrections; those outputs were used to make the corresponding route fixture fail before updating the validator. No separate structured `tdd-red-15-04-03.json` was retained.

## Requirements Status

`PROFILE-01`, `SNAP-18`, `SNAP-19`, `SNAP-20`, `SNAP-21`, `SNAP-22`, `SAVE-11`, and `QUAL-04` are covered by this plan's local source/installed evidence but remain pending until the final phase plan and workstream closeout. No requirement is marked complete here, and Plan 15-05 was not started.

## Task Commits

1. `22f2835` — `test(15-04): qualify relocated API 8 route evidence`
2. `509fb6a` — `fix(15-04): select relocated suite aggregator`
3. `b5f1e39` — `fix(15-04): collect source route scripts`
4. `88db886` — `fix(15-04): finish source report parsing`
5. `eba2397` — `fix(15-04): distinguish exit evidence records`
6. `2258922` — `fix(15-04): avoid early pipe termination`
7. `8b2b690` — `fix(15-04): validate B exit evidence pair`
8. `94c895d` — `fix(15-04): validate checkpoint close pair`
9. `0f4af92` — `fix(15-04): validate installed link audit`
10. `c0384b1` — `fix(15-04): keep checkpoint identities route local`

The parent agent will commit this summary and update workstream bookkeeping after verification.

## Files Created and Modified

- `tests/installed-consumer/relocate-muhtari-api8.sh` and `relocate-muhtari-api8-consumer-stage.sh` — moved-prefix API 8 package installation, isolated public consumer build, nested CTest run, and installed artifact identities.
- `cmake/ValidateMuhtariApi8Results.cmake` — API 8 route/report/artifact validation, smoke fixture, and pair-level identity rules.
- `cmake/ValidateRequiredResults.cmake` — narrow API 8 smoke and actual-result dispatch while preserving existing API 7 handling.
- `tests/muhtari_api8_result_controls.cmake` — production-validator mutation controls.
- `scripts/check-muhtari-api8.sh` — full manifest qualification, source route evidence capture, focus sampling semantics, and current result generation.
- `CMakeLists.txt`, `tests/installed-consumer/CMakeLists.txt`, `tests/muhtari_fresh_process_supervisor.sh`, and `tests/muhtari_fresh_process_oracle_controls.sh` — CTest registration, downstream route setup, and shared supervisor evidence.

## Deviations from Plan

### Auto-fixed Issues

1. Corrected the root wrapper manifest to require the root relocation aggregator; the installed route report still proves the six nested downstream tests and artifact identities.
2. Fixed source-route report assembly to use the source test scripts and to consume the full CTest log under `pipefail`, avoiding `sed` SIGPIPE from early `grep -m 1` termination.
3. Updated event cardinality checks for the supervisor's intentionally separate raw and verified records for A exit, B exit, and checkpoint close. Each route now requires exactly one record of each type, with lifecycle ordering still checked.
4. Matched installed resolution validation to the actual evidence layout: moved-prefix and unavailable-fallback markers are in the link-audit record, while package resolution retains config/API/version/pin facts.
5. Kept source and installed checkpoint identities independent. Each route still validates its own checkpoint extent/digest against its lifecycle, while the pair validator compares shared fixture and replay identities only.

**Total deviations:** 5 scoped corrections found during end-to-end runs; all were fixed and retested. No architectural change or scope expansion was made.

## Limitations

- Qualification is local to macOS Darwin/arm64 and the pinned Muhtari v0.11.1 source revision. It does not establish hosted CI, hardware, release, or other-platform results.
- No hosted CI, hardware, release, sibling repository, or API 7 gate run/change was made.
- Checkpoint/save payloads are not retained in the evidence directory; only their checked byte extents and SHA-256 identities are recorded.
- Focus mode remains sampling and cannot substitute for the full qualification command.

## Self-Check: PASSED

- Summary and all listed created files exist.
- All 10 plan implementation commits are ancestors of `c0384b1478d0207a2858ca782f33d196e4cd7206`; measured count from `56674af617cd7a1254029100c45cf2342190edf8` is 10.
- `gsd_run verify-summary` passed with no file or commit errors.
