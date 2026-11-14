---
phase: 03-dmg-battery-save-consumer-proof
plan: "04"
subsystem: testing
tags: [gabbaboy, dmgbattery, ctest, cmake, provenance]
requires:
  - phase: 03-dmg-battery-save-consumer-proof
    provides: DMG battery media, generated fixture/oracle, and source/installed restart journeys from Plans 03-01 through 03-03
provides:
  - Accurate DMG battery media, host persistence, and fixture provenance guidance
  - ASVS L1 review and bounded final local qualification evidence
affects: [gabbaboy-support, compatibility-qualification, phase-verification]
actuals:
  tokens: 7220.25
  tasks: 2
  commits: 2
commits: 2
plan_head_before: f28884a815d7171b997976778fd0bdc76c43a0c1
plan_head_after: bc8bad0dbdc4cc72564190b79c8966a3afd4a850
tech-stack:
  added: []
  patterns: [evidence validators bind route identity to the exact report and CTest execution]
key-files:
  created:
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-REVIEW.md
    - .planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md
  modified:
    - docs/gabbaboy-profile.md
    - docs/contract.md
    - tests/fixtures/gabbaboy/README.md
    - cmake/ValidateGabbaBoyResults.cmake
    - scripts/check.sh
key-decisions:
  - "Keep the DMG battery topology limited to the selected MBC1 type 0x03 8 KiB medium; profile-level extent remains content-dependent."
  - "Keep the host save envelope and orderly restart proof in the test consumer rather than defining a public LibFuturo save format."
patterns-established:
  - "Persisted route evidence names exact report, inventory, JUnit, process facts, and content identity for source and installed consumers independently."
requirements-completed: [DOC-03]
coverage:
  - id: D1
    description: "DMG media support, fixture authorship, independent oracle provenance, host import ordering, and durability limits are documented."
    requirement: DOC-03
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check -R '^(contract_traceability|gabbaboy_source_battery_media|gabbaboy_source_save_restart)$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false
  - id: D2
    description: "Current local source and relocated installed routes pass while preserving existing compatibility and API 8 routes."
    requirement: COMPAT-03
    verification:
      - kind: e2e
        ref: "bash scripts/check.sh"
        status: pass
      - kind: e2e
        ref: "bash scripts/check-muhtari-api8.sh"
        status: pass
    human_judgment: false
  - id: D3
    description: "The review records the in-scope threat assessment, fixed findings, unsupported claims, and unresolved fallback flags."
    verification:
      - kind: other
        ref: ".planning/workstreams/gabbaboy/phases/03-dmg-battery-save-consumer-proof/03-REVIEW.md"
        status: pass
    human_judgment: false
duration: 96min
completed: 2026-11-13
status: complete
---

# Phase 03 Plan 04: DMG Battery Guidance and Final Qualification Summary

**Published precise DMG MBC1 battery guidance and qualified the final source and relocated consumer evidence on local macOS arm64.**

## Performance

- **Duration:** about 96 minutes
- **Started:** approximately 2026-11-13T22:14:30Z
- **Completed:** 2026-11-13T23:50:07Z
- **Tasks:** 2
- **Files modified:** 11

## Accomplishments

- Documented the selected DMG MBC1 type `0x03` / ROM code `0x00` / RAM code `0x02`, complete caller-owned media span, import/generation rules, independent fixture provenance, host envelope ordering, and bounded failure-recovery claim.
- Reviewed the adapter, consumer, independent oracle, evidence validators, negative controls, and threat boundaries; fixed the package-mode scratch-input omission and stale/misattributed route evidence checks.
- Passed both canonical local routes: 60/60 CTests with 73/73 required results, then 17/17 Muhtari API 8 CTests; retained exact source/installed reports, logs, inventories, JUnit, process facts, identities, and timing records.

## Task Commits

1. **Task 1: Publish precise DMG media guidance and lawful fixture provenance** - `465118e` (`docs`)
2. **Task 2: Review and qualify the final local source and installed compatibility routes** - `bc8bad0` (`fix`)

The workstream `STATE.md` and `ROADMAP.md` currently record 4/4 plans complete with independent verification pending. They remain uncommitted because their diffs include the broader pre-existing v1.2 transition. `REQUIREMENTS.md` remains uncommitted with all requirement checkboxes pending until the verifier passes. This closeout commit contains only this summary.

## Files Created/Modified

- `docs/gabbaboy-profile.md` - selected DMG topology, media ownership, persistence and support boundaries.
- `docs/contract.md` - LC-HOST-01 evidence mapping for the GabbaBoy source and installed consumer.
- `tests/fixtures/gabbaboy/README.md` - generated fixture provenance and independent literal oracle derivation.
- `cmake/ExpectGabbaBoyPackage.cmake` - copy the fixture helper required by the package-mode scratch consumer.
- `cmake/ValidateGabbaBoyResults.cmake`, `scripts/check.sh`, `scripts/verification-identity-fields.sh`, `tests/verification_identity_fields.sh`, and `tests/gabbaboy_result_controls.cmake` - correct route path/inventory and build-identity evidence validation.
- `03-REVIEW.md` and `03-QUALIFICATION.md` - bounded review disposition and exact final-source evidence.

## Decisions Made

- Kept profile-level media extent at zero because loaded cartridge content determines whether the exact 8,192-byte span exists.
- Kept the host save envelope and restart protocol test-only; no public save serialization or crash/power-loss guarantee was introduced.
- Kept the CGB support/provenance additions already present in the shared working tree intact and outside this plan's task commit.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking issue] Added the missing helper to package-mode scratch inputs**
- **Found during:** Task 2
- **Issue:** `gabbaboy_session.c` included `nesturbator_save_fixture.h`, but the package-mode scratch consumer did not copy it.
- **Fix:** Added that helper to the package-mode consumer input list.
- **Files modified:** `cmake/ExpectGabbaBoyPackage.cmake`
- **Verification:** `gabbaboy_package_modes` passed after the correction and in the final canonical route.
- **Committed in:** `bc8bad0`.

**2. [Rule 1 - Evidence validator bug] Matched route evidence to actual emitted paths, counts, and test attribution**
- **Found during:** Task 2
- **Issue:** The source report emitted a relative executable reference, installed route count had grown to 14, identity control marker had changed, installed execution used two expected default-mode tests, and the validator's single un-attributed build-ID expectation rejected valid source/installed reports.
- **Fix:** Validate the relative source reference against its resolved command path; match both save wrapper tests; update current counts and identity controls; attribute exactly one source build ID and one each for the two installed default-mode tests; update smoke evidence and battery fingerprint input validation.
- **Files modified:** `cmake/ValidateGabbaBoyResults.cmake`, `scripts/check.sh`, `scripts/verification-identity-fields.sh`, `tests/gabbaboy_result_controls.cmake`, `tests/verification_identity_fields.sh`.
- **Verification:** Focused evidence preflight passed 5/5; final source/installed route rows passed in `bash scripts/check.sh`.
- **Committed in:** `bc8bad0`.

**Total deviations:** 2 auto-fixed issues (Rule 3: 1, Rule 1: 1). The fixes were limited to test evidence and package-mode inputs; no public API or CI topology change was made.

## Issues Encountered

- An initial restricted-sandbox native run stopped with `sandbox-exec: sandbox_apply: Operation not permitted`. The accepted outside-restricted-sandbox route completed without changing checkout/build permissions.
- A first complete route exposed stale package-mode and evidence-validator inputs. Those concrete issues were diagnosed and corrected before the final successful canonical rerun.

## User Setup Required

None.

## Next Phase Readiness

Plan work and local qualification are complete; independent phase verification remains pending. The workstream state and roadmap record 4/4 plans complete, while the requirements remain unchecked and these shared files stay uncommitted with the broader pre-existing v1.2 transition. The phase verifier can assess the durable output and fallback records. Qualification remains limited to pinned source, generated fixtures, source and relocated installed consumers, and local macOS arm64; no hosted, other-platform, hardware, retail-game, or release qualification is claimed. The SDK/test work creates no user-facing application bundle.

---
*Phase: 03-dmg-battery-save-consumer-proof*
*Completed: 2026-11-13*

## Self-Check: PASSED

- `03-04-SUMMARY.md`, `03-REVIEW.md`, and `03-QUALIFICATION.md` exist.
- Task commits `465118e` and `bc8bad0` are present in the plan history.
