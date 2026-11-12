---
phase: 01-dmg-public-consumer-qualification
plan: "06"
subsystem: testing
tags: [cmake, c, gabbaboy, muhtari, ctest, installed-consumer]

requires:
  - phase: 01-dmg-public-consumer-qualification
    provides: canonical paired source/installed evidence and fail-closed result validation
provides:
  - Complete GabbaBoy DMG integrator and audio-count guidance
  - Final local source and relocated installed qualification evidence
  - Current Muhtari API 8 v0.12.0 selector and relocation regression coverage
affects: [canonical-check, gabbaboy-profile, api8-relocation]

actuals:
  tokens: 17000
  tasks: 2
  commits: 2

tech-stack:
  added: []
  patterns:
    - Preserve source and installed route reports, exact input fingerprints, artifact hashes, JUnit, inventory, and required-result manifests.
    - Check current exact dependency tuples at both selector and generic relocation contract seams.

key-files:
  created:
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/01-QUALIFICATION.md
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/evidence/plan06-canonical/
    - .planning/workstreams/gabbaboy/phases/01-dmg-public-consumer-qualification/evidence/plan06-api8/
  modified:
    - README.md
    - docs/contract.md
    - docs/gabbaboy-profile.md
    - tests/installed-consumer/relocate-consumer.sh
    - tests/muhtari_native_route_contract.cmake

key-decisions:
  - "Keep GabbaBoy opt-in and default-off; no public struct/ABI expansion, CGB, persistence, snapshots, broad retail-game claim, or platform claim was added."
  - "Preserve the established canonical macOS job and local commands; the measured local runs did not establish a hosted CI bottleneck that justifies topology or cache changes."
  - "Treat v1.0 as a completed OpenGSD qualification milestone, not a software release. No user-facing app bundle exists to install in Applications."

patterns-established:
  - "A final qualification record points to committed copies of original source/installed reports, JUnit, CTest inventory/logs, process facts, and required-result manifests."
  - "A changed upstream source pin must stay consistent across the native/web selector, relocated package consumer, and mutation contract."

requirements-completed: [DOC-01, COMPAT-01, CI-01, CONS-01, PROFILE-01, PROFILE-02, PROFILE-03]
coverage:
  - id: D1
    description: "The exact GabbaBoy source route and an independent moved installed-package consumer reproduce the generated-ROM DMG assertions."
    requirement: CONS-01
    verification:
      - kind: integration
        ref: "bash scripts/check.sh; 7 source tests and 6 relocated installed tests; evidence/plan06-canonical/source-route.report and installed-route.report"
        status: pass
    human_judgment: false
  - id: D2
    description: "Profile metadata, input/STOP behavior, bounds, refusal preservation, and independent pixel/audio/progress oracles pass through the public consumer."
    requirement: PROFILE-01
    verification:
      - kind: integration
        ref: "bash scripts/check.sh; CTest 51/51 including gabbaboy_feasibility, gabbaboy_source_session, input/STOP, refusal, boundary, oracle, and cumulative-overflow checks"
        status: pass
    human_judgment: false
  - id: D3
    description: "Default-off packaging, exact artifact/source identity, fail-closed required results, and existing-profile compatibility pass."
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "bash scripts/check.sh; canonical required results 64/64; API 7/default-off and all existing selected routes passed"
        status: pass
      - kind: integration
        ref: "bash scripts/check-muhtari-api8.sh; source and relocated API 8 NTSC/PAL regressions 17/17"
        status: pass
    human_judgment: false
  - id: D4
    description: "Profile, stereo scalar-count, fixture provenance, and support-limit documentation matches executable contract checks."
    requirement: DOC-01
    verification:
      - kind: integration
        ref: "contract_traceability in bash scripts/check.sh; gabbaboy_source_session"
        status: pass
    human_judgment: false
  - id: D5
    description: "The generic relocated consumer accepts only the current Muhtari API 8 v0.12.0 source tuple and its regression test rejects stale tuple drift."
    requirement: CI-01
    verification:
      - kind: unit
        ref: "ctest --test-dir build/muhtari-api8 -R '^muhtari_api8_native_route_contract$' --output-on-failure --no-tests=error"
        status: pass
    human_judgment: false

duration: 87min
completed: 2026-11-12
status: complete
---

# Phase 1 Plan 06 Summary

**GabbaBoy v0.3.0 now passes the complete local DMG source and relocated installed-consumer qualification with existing API 7 and API 8 compatibility routes intact.**

## Performance

- **Duration:** about 87 minutes
- **Started:** 2026-11-12T17:35:00Z (after Plan 05)
- **Completed:** 2026-11-12T19:02:00Z
- **Tasks:** 2
- **Implementation/test paths:** 14
- **Local canonical route:** 51/51 CTests and 64/64 required results
- **API 8 route:** 17/17 CTests, with source and installed routes independently accepted

## Accomplishments

- Completed the opt-in profile guide, shared audio-count contract, generated fixture provenance, and exact exclusions.
- Ran the final canonical route with GabbaBoy explicitly enabled. The source consumer passed seven focused checks and the moved installed package passed six, including an unsanitized downstream link.
- Preserved existing Nesturbator, Muhtari API 7/default-off, and Muhtari API 8 NTSC/PAL regressions through the canonical and API 8 commands.
- Fixed a stale API 8 source tuple in the generic relocation script and added a contract assertion so selector and relocation pins cannot drift silently.
- Preserved the raw report, JUnit, CTest inventory/log, process facts, required-results manifest, and report identities for both local qualification runs under `evidence/`.
- The combined code review is clean after the API 8 tuple fix was re-reviewed.

## Task Commits

1. **Plan 06 implementation, compatibility, and documentation** — `12c79f3` (`feat: qualify GabbaBoy DMG public consumer`)
2. **Plan 06 evidence and workstream closeout** — recorded with the milestone closeout commit.

## Deviations from Plan

### Auto-fixed issues

**1. API 8 relocation tuple was stale.**

- **Found during:** Plan 06 code review.
- **Issue:** The generic relocation helper accepted Muhtari v0.11.1 / `d58f125...` while current API 8 qualification uses v0.12.0 / `363b2e338...`.
- **Fix:** Updated the exact tuple and extended the API 8 route contract to reject stale relocation-pin drift.
- **Verification:** Focused contract passed; the complete API 8 route passed 17/17 and the final canonical route passed 51/51 CTests plus all 64 required results.
- **Committed in:** `12c79f3`.

**Total deviations:** 1 correctness fix discovered during review. No new dependency, API, workflow job, hosted operation, or release scope was added.

## Release and Dogfooding

This milestone installs an SDK package and static core for downstream developers; it does not create a user-facing macOS `.app`. Therefore there is no artifact to place in `~/Applications`, no launch smoke to run, and no software tag or publication. The standing Applications dogfooding policy remains active for a future gated release that includes a macOS app bundle.

## Next Phase Readiness

The selected one-phase GabbaBoy milestone is fully qualified locally and ready to archive. Unqualified targets and behaviors remain outside scope; no maintainer UAT is assigned.

---
*Phase: 01-dmg-public-consumer-qualification*
*Completed: 2026-11-12*
