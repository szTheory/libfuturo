---
phase: 13-battery-free-fresh-process-snapshot-restore
plan: 05
subsystem: docs
tags: [snapshots, fresh-process, nesturbator, contract]

# Dependency graph
requires:
  - phase: 13-04
    provides: Fail-closed source and installed fresh-process identity, lifecycle, and artifact evidence.
provides:
  - Public snapshot contract and Nesturbator profile documentation aligned with the implemented fresh-process identity and evidence boundary.
affects: [machine-state, snapshot-contract]

# Actuals
actuals:
  tokens: 3822
  tasks: 2
  commits: 1

# Tech tracking
tech-stack:
  added: []
  patterns:
    - Public contract and selected-profile documentation name the same stable snapshot identity and exact qualification boundary.

key-files:
  created: []
  modified:
    - docs/contract.md
    - docs/nesturbator-profile.md

key-decisions:
  - "Treat the successful-load epoch as same-instance stale-state protection; cross-process restore uses stable build, profile, configuration, options, native-format, and content identity."
  - "Keep checkpoint file I/O and durable revisions host-owned, and limit evidence to successful close and orderly process restart."
  - "Describe digests as identity and corruption checks, not authentication, and retain the trusted in-process core boundary."

patterns-established:
  - "Snapshot documentation separates exact qualified routes from unsupported portability and durability claims."

requirements-completed:
  - DOC-02
  - QUAL-02

coverage:
  - id: D1
    description: The public contract and Nesturbator profile agree on stable cross-process identity, same-instance epoch use, restore ordering, and refusal preservation.
    requirement: DOC-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/ctest-results.junit.xml#contract_traceability"
        status: pass
    human_judgment: false
  - id: D2
    description: Documentation states host-owned checkpoint I/O and the exact orderly-stop/start qualification limits for the pinned battery-free route.
    requirement: QUAL-02
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/verification-identity.txt; build/check/fresh-process-source-report.txt; build/check/relocation-reports/relocate-libfuturo-relocate.A5MuJY.txt"
        status: pass
    human_judgment: false

# Metrics
duration: 12 min
completed: 2026-11-06
status: complete
---

# Phase 13 Plan 05 Summary

**The public contract and Nesturbator profile now define the exact stable identity and orderly fresh-process restore boundary.**

## Performance

- **Duration:** about 12 minutes
- **Started:** 2026-11-06T15:38:42Z
- **Completed:** 2026-11-06T15:50:22Z
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments

- Documented the LFSNAP2 version, exact LibFuturo and Nesturbator builds, native format, profile/configuration/options, and exact loaded-content identity used for fresh-process restore.
- Clarified that the successful-load epoch only guards stale snapshots on the same instance, while the exact battery-free route permits the qualified fresh-instance restore.
- Stated host ownership of checkpoint I/O and the evidence limits: orderly close and restart only, with no crash/power-loss durability, authentication, shared-format portability, or process isolation claim.

## Task Commits

1. **Document the cross-process identity and host storage boundary** — `302731b` (`docs(13-05): clarify fresh-process snapshot contract`)

The second task ran the required final canonical gate and made no additional source edits.

## Files Created/Modified

- `docs/contract.md` — public snapshot identity, restore, host I/O, and qualification contract.
- `docs/nesturbator-profile.md` — exact profile identity, process lifecycle, and evidence limits.

## Decisions Made

- Kept battery-backed MMC1 qualification limited to same-process, same-live-instance restore.
- Kept checkpoint bytes distinct from host-managed durable revisions; host storage remains responsible for write, close, reopen, and verification.
- Described SHA-256 and native CRC-32 as identity/corruption checks, not authentication.

## Deviations from Plan

None — plan executed as written.

## Issues Encountered

None.

## User Setup Required

None — no external service configuration is required.

## Gate Results

- The final `./scripts/check.sh` passed after the documentation edits: build succeeded, all 37 CTests passed, source and relocated installed fresh-process routes passed, and all 46 required-result checks passed.
- Contract traceability passed, and the source and installed reports recorded the exact core/profile/configuration/content identity, ordered Process A close/exit before Process B restore, literal continuation, refusal preservation, and wrong-oracle rejection.
- Hosted CI, other targets, hardware, browser behavior, abrupt termination, `fsync`, power-loss durability, release, and publication remain outside this qualification.

## Next Phase Readiness

- Plans 13-01 through 13-05 are complete. Phase 13 is ready for its phase-goal verification and audit gates.
- The separate v1.3 release gate remains blocked and unchanged; no hosted CI or release work was performed.

## Self-Check: PASSED

- Both modified documentation files exist and the task commit contains only those files.
- The canonical check passed after the final documentation edits; its evidence identity records passing source and relocated installed routes and all required result rows.
- The summary records only the exact local macOS arm64 qualification and its stated limitations.

---
*Phase: 13-battery-free-fresh-process-snapshot-restore*
*Plan: 05*
*Completed: 2026-11-06*
