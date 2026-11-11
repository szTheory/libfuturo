---
phase: 02-canonical-native-qualification
plan: "01"
subsystem: testing
tags: [muhtari, pal, evidence, documentation, ctest]
requires:
  - phase: 01-pal-public-consumer-proof
    provides: API 8 PAL source and relocated-installed public consumers and shared output oracle.
provides:
  - Rendered PAL profile claims and README summary are validated against the tested profile boundary.
  - Direct negative controls cover missing source/installed PAL registrations and a skipped installed PAL testcase.
  - Final local macOS arm64 source and relocated-installed API 8 route evidence is recorded.
affects: [core-profiles-phase-02, canonical-api8-route, muhtari-profile-guide]
actuals:
  tokens: 10501
  tasks: 2
  commits: 2
plan_head_before: 1c5ec7011e2d0f85cf2120896d0b27a27ff95273
plan_head_after: e86dbd942d1a95b1d5c6f83aeefebfa035dffc5d
commits: 2
tech-stack:
  added: []
  patterns:
    - Rendered and section-scoped Markdown claim validation with named negative controls.
    - PAL-specific evidence mutation against the existing CTest inventory, JUnit, and report validator.
key-files:
  created:
    - .planning/workstreams/core-profiles/phases/02-canonical-native-qualification/02-01-SUMMARY.md
    - .planning/workstreams/core-profiles/phases/02-canonical-native-qualification/deferred-items.md
  modified:
    - README.md
    - docs/muhtari-profile.md
    - cmake/ValidateMuhtariDocs.cmake
    - tests/muhtari-api8-docs-contract.cmake
    - tests/muhtari_api8_result_controls.cmake
    - .planning/workstreams/core-profiles/phases/02-canonical-native-qualification/02-VALIDATION.md
    - .planning/WINDOWS.md
key-decisions:
  - "Keep muhtari-ntsc-v2 as the API 8 default; require explicit PAL profile and configuration selection."
  - "Keep snapshots scoped to the existing NTSC configuration and describe PAL snapshots and media copy/import as unsupported."
  - "Keep CI-01 and milestone acceptance open until the exact authorized source/ref/workflow gate and native Linux evidence are satisfied."
patterns-established:
  - "Each public profile's claims are validated within its own visible, unique Markdown section."
requirements-completed: [DOC-01]
coverage:
  - id: D1
    description: "The public guide and README state the exact PAL profile facts, local/pending target split, and unsupported boundaries; mutation tests enforce the visible PAL contract."
    requirement: DOC-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^(muhtari_api8_docs_contract|muhtari_api8_result_controls)$' (both tests passed; 23.84 seconds)"
        status: pass
    human_judgment: false
  - id: D2
    description: "PAL evidence controls reject missing source/installed registration and a skipped installed PAL testcase; the local source and relocated-installed PAL consumers pass on macOS arm64. Native Linux and hosted qualification remain open, and the PAL fixture digest field in the route reports is mislabeled."
    requirement: CI-01
    verification:
      - kind: integration
        ref: "ctest --test-dir build/muhtari-api8 --output-on-failure --no-tests=error -R '^(muhtari_api8_docs_contract|muhtari_api8_result_controls)$' (PAL registration, JUnit, and documentation controls)"
        status: pass
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh; build/muhtari-api8/evidence/api8-20261111T225041Z-16009/ (Darwin arm64, source and relocated-installed reports, 17/17 CTests)"
        status: pass
      - kind: other
        ref: "Native Linux/x86_64 and hosted exact-source run are pending the authorized source/ref/workflow mapping; see 02-VALIDATION.md."
        status: unknown
    human_judgment: false
duration: 17min
completed: 2026-11-11
status: complete
---

# Phase 02 Plan 01: Canonical Native Qualification Summary

**The PAL guide and evidence mutation controls now cover the local profile contract, and the final macOS source/installed route passed while the native Linux/hosted gate remains open.**

## Performance

- **Duration:** 17 minutes from the first task commit through this summary; Task 1 editing before its commit was not separately timed.
- **Started:** 2026-11-11T22:50:19Z (first task commit; focused checks completed immediately before it).
- **Completed:** 2026-11-11T23:07:20Z.
- **Tasks:** 2.
- **Files changed:** 9 tracked files including the summary and planning evidence ledger.
- **Verification runtime:** focused pair 23.84 seconds; final route 97.52 seconds CTest time, plus 4 seconds configure/build and 0 seconds install.

## Accomplishments

- Added an authoritative API 8 `muhtari-pal-v1` profile section with exact profile/configuration, geometry, cadence, audio, generated fixture and consumer references, local macOS qualification, pending Linux/hosted status, and unsupported feature limits. Updated the README summary while retaining the default-off statement and NTSC default.
- Extended the dependency-free documentation checker to validate visible, uniquely scoped PAL claims and the README summary. Added negative controls for missing, hidden, duplicated, moved, incorrect, and overstated PAL claims.
- Added three direct evidence mutations for missing source PAL registration, missing installed PAL registration, and a skipped installed PAL JUnit testcase. The focused docs/result-control pair passed.
- Ran the unfiltered canonical API 8 route once after the source commit. Source and relocated-installed PAL consumers both ran and passed in the 17/17 CTest route.

## Task Commits

1. **Task 1: Enforce truthful PAL claims and direct required-evidence rejection end to end** — `00822d0`.
2. **Task 2: Qualify final local source and preserve the pending hosted boundary** — `e86dbd9`.

**Plan metadata:** recorded separately after this summary.

## Files Created/Modified

- `README.md` — PAL-aware profile summary and authoritative guide link.
- `docs/muhtari-profile.md` — exact PAL qualification scope and limitations.
- `cmake/ValidateMuhtariDocs.cmake` — rendered, section-scoped PAL claim checks.
- `tests/muhtari-api8-docs-contract.cmake` — copied-document PAL negative controls.
- `tests/muhtari_api8_result_controls.cmake` — direct PAL registration and JUnit-status negative controls.
- `02-VALIDATION.md` — measured checks, report caveat, and open native Linux/hosted gate.
- `deferred-items.md` and `.planning/WINDOWS.md` — durable record of the route report's mislabeled PAL fixture digest.

## Verification Evidence

The focused command passed both `muhtari_api8_docs_contract` and `muhtari_api8_result_controls` in 23.84 seconds. The final unfiltered command `./scripts/check-muhtari-api8.sh` passed on Darwin arm64. Its CTest stage ran 17/17 tests in 97.52 seconds; configure took 2 seconds, build 2 seconds, and install 0 seconds.

The final route is `api8-20261111T225041Z-16009` under `build/muhtari-api8/evidence/`. It records source commit `00822d0500ccfa7cf160200ed8c0279e5234360d`, worktree fingerprint `sha256:fba0082d2923f7da8211a1dbfc91f2ad2178abedab58579d3a3df31adc44a1a7`, build fingerprint `sha256:02a74b67158335ae93deee02c70c12bc4490adc046fcc0ff13d771a058a703`, Muhtari v0.12.0 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`, API 8/ABI 1/behavior 6/state format 1, PAL profile `muhtari-pal-v1`, and configuration `muhtari-pal-joystick-default`. The source and installed reports separately hash the PAL consumer source, executable, and oracle. The evidence bundle remains in ignored build output and was not committed.

**Evidence limitation:** The reports' `pal_fixture_sha256` field currently repeats the NTSC snapshot fixture digest from the first fixture identity line in the combined CTest log. The PAL consumer loads the base generated fixture; the snapshot fixture builder modifies that base title and ROM. PAL source, executable, and oracle identities remain recorded, so the fixture-generation code is identifiable, but that field is not a measured digest of PAL's loaded bytes. The route script and production validator were expressly outside this plan's edit scope. The issue is recorded in `deferred-items.md` and `.planning/WINDOWS.md`; do not use that field as PAL input-byte evidence.

Phase 1 API 7/default-off evidence remains valid and was reused without rerunning the complete API 7 route. No hosted CI was dispatched and no UAT is required.

## Decisions Made

- Kept the existing profile/configuration identity model and default NTSC selection.
- Kept PAL snapshots and media copy/import unsupported; existing snapshot qualification remains NTSC-specific.
- Kept CI-01, Phase 2 acceptance, and milestone acceptance open pending the exact authorized source/ref/workflow mapping and native Linux evidence.

## Deviations from Plan

**1. [Rule 3 — Out-of-scope evidence defect recorded, not changed] PAL fixture digest field is mislabeled**
- **Found during:** Task 2 report review.
- **Issue:** The canonical route derives `pal_fixture_sha256` from an NTSC snapshot fixture log line, while the PAL consumer constructs the base fixture.
- **Handling:** Preserved the route/validator scope and recorded the evidence limitation and recommended correction in `deferred-items.md` and `.planning/WINDOWS.md`.
- **Impact:** Local PAL consumer results pass and source/artifact identities are available. The PAL input-byte digest field remains inaccurate; native Linux/hosted qualification is separately pending.

**Total deviations:** 1 recorded evidence issue; no source-scope expansion.

## Issues Encountered

The focused and unfiltered checks passed. Review found the report-field caveat described above; it does not invalidate the test execution, but it remains an open evidence-integrity defect.

## User Setup Required

None for the local plan. The exact authorized remote ref/workflow mapping is an external gate owned by the maintainer; after that mapping exists, the agent runs the existing native Linux workflow.

## Next Phase Readiness

DOC-01 is complete. Local CI-01 controls and macOS source/installed consumer checks pass, but the PAL digest field should be corrected before treating that field as fixture-byte evidence. Native Linux/x86_64 and hosted CI-01 remain pending the exact-source/ref/workflow gate. The phase and milestone are incomplete; the orchestrator owns selection of independent LibFuturo work while that gate remains closed.

---
*Phase: 02-canonical-native-qualification*
*Completed: 2026-11-11*

## Self-Check: PASSED

- SUMMARY and validation files exist.
- Task commits `00822d0` and `e86dbd9` are ancestors of the current plan head.
- Two task commits are measured between plan base `1c5ec7011e2d0f85cf2120896d0b27a27ff95273` and task head `e86dbd942d1a95b1d5c6f83aeefebfa035dffc5d`.
