---
phase: 14-battery-backed-fresh-process-restore-and-save-recovery
plan: "04"
subsystem: compatibility
tags: [snapshot, battery-save, nesturbator, cmake, ctest]

# Dependency graph
requires:
  - phase: 14-03
    provides: Required source and relocated installed battery A/B evidence and report controls
provides:
  - Exact battery-backed orderly fresh-process exception documented at the public, shared, and profile-specific boundaries
  - Final identity-bound source and relocated installed evidence with truthful validation status
affects: [phase-14-verification, DOC-03, QUAL-03, snapshot-compatibility]

# Actuals (#2632) — changed diff content bytes / 4, tasks completed, task commits.
actuals:
  tokens: 8382
  tasks: 2
  commits: 2
plan_head_before: fcf29b6753735574423627203116765eb008d503
plan_head_after: ccf16b7e9af64e486fce85f63f1ddb2ec994847d

# Tech tracking
tech-stack:
  added: []
  patterns: [exact-consumer-bound-qualification, identity-bound-evidence, contract-traceability]

key-files:
  created:
    - .planning/workstreams/machine-state/phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-EVIDENCE.md
  modified:
    - include/libfuturo/libfuturo.h
    - docs/contract.md
    - docs/nesturbator-profile.md
    - docs/nesturbator-save-fixture.md
    - cmake/CheckContract.cmake
    - .planning/workstreams/machine-state/phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-VALIDATION.md
    - .planning/workstreams/machine-state/REQUIREMENTS.md

key-decisions:
  - "Document only the exact pinned Nesturbator battery MMC1 route as an orderly fresh-process exception; retain ordinary same-instance/session behavior elsewhere."
  - "Require separate current source and relocated installed consumer identities and results for qualification."
  - "Agent-run local checks provide sufficient behavior feedback; no maintainer UAT is required for this plan."

patterns-established:
  - "A compatibility exception names its exact core, profile, content, runtime and consumer boundaries."
  - "Final evidence binds report hashes and artifact identities to the current source commit and host target."

requirements-completed: [DOC-03, QUAL-03]

# Coverage metadata (#1602)
coverage:
  - id: D1
    description: "The public header, shared contract, Nesturbator profile, and fixture guidance agree on the exact battery-backed orderly fresh-process exception and its limits."
    requirement: DOC-03
    verification:
      - kind: other
        ref: "cmake -P cmake/CheckContract.cmake and CTest contract_traceability"
        status: pass
    human_judgment: false
  - id: D2
    description: "Separate source and relocated installed A/B battery consumers pass against the exact final source, core, fixture, and package identities."
    requirement: QUAL-03
    verification:
      - kind: integration
        ref: "./scripts/check.sh; build/check/required-results.tsv source_battery_fresh_process_snapshot and installed_consumer_battery_fresh_process_snapshot"
        status: pass
    human_judgment: false
  - id: D3
    description: "The evidence ledger records actual route reports, their hashes, canonical results, and the qualification limits without tracking raw save/checkpoint/ROM bytes."
    verification:
      - kind: other
        ref: ".planning/workstreams/machine-state/phases/14-battery-backed-fresh-process-restore-and-save-recovery/14-EVIDENCE.md"
        status: pass
    human_judgment: false

# Metrics
duration: 33 min
completed: 2026-11-07
status: complete
---

# Phase 14 Plan 04: Battery Fresh-Process Contract and Evidence Summary

**The exact battery-backed orderly restart exception is documented and the final source and relocated installed qualification gates pass.**

## Performance

- **Duration:** 33 min from the prior plan's recorded stop to the final Task 2 commit; earlier executor context loading preceded Task 1's first commit.
- **Started:** 2026-11-07T20:27:05Z
- **Completed:** 2026-11-07T21:00:14Z
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- Aligned the public header, shared contract, Nesturbator profile and generated fixture guidance on the exact v0.1.12 battery MMC1 fresh-process exception, including A/B ordering, receiver-local generation and host save acknowledgment custody.
- Extended contract traceability to require the exact source and relocated installed battery process handlers and canonical required-result rows.
- Recorded the final canonical run identity, separate source/installed artifact hashes, report hashes, target and measured gate stages; updated the Phase 14 validation map from pending to observed results.

## Task Commits

1. **Task 1: Align the exact battery fresh-process contract and executable references** — `3076219` (docs)
2. **Task 2: Record final canonical consumer evidence and validation for phase review** — `ccf16b7` (docs)

## Files Created/Modified

- `include/libfuturo/libfuturo.h` — public scope, ordering, custody and nonqualification wording.
- `docs/contract.md` — normative exact battery exception and its identity boundary.
- `docs/nesturbator-profile.md` — core-specific identity, generation and orderly-exit evidence.
- `docs/nesturbator-save-fixture.md` — source and installed A/B journey and reproduction commands.
- `cmake/CheckContract.cmake` — traceability checks for the exception and both battery evidence routes.
- `14-VALIDATION.md` — completed validation map with current commands and outcomes.
- `14-EVIDENCE.md` — final source/installed identities, digests, command outcome and limitations.
- `.planning/workstreams/machine-state/REQUIREMENTS.md` — marked DOC-03 and QUAL-03 complete through the supported requirements command.

## Verification

- `git diff --check` passed.
- `cmake -P cmake/CheckContract.cmake` passed after Task 1.
- The unchanged canonical `./scripts/check.sh` completed through the authorized host path with exit 0: all 40 CTests and all 51 required-result validations passed, including separate source and relocated installed battery A/B rows and `installed_macos_host`.
- The canonical CTest run took 168.65 seconds; configure, required build and battery relocation were recorded at 1, 5 and 21 seconds. The script does not report a single aggregate wall duration.
- The final identity and evidence artifact hashes are recorded in [14-EVIDENCE.md](14-EVIDENCE.md). Raw save, checkpoint and ROM bytes remain untracked.

## Decisions Made

- The battery-backed fresh-process exception applies only to the exact recorded Nesturbator v0.1.12 build, profile, configuration, options, native state format, generated MMC1 content and local macOS arm64 source plus relocated installed consumers.
- The earlier battery-free exception remains separate. Other routes keep the ordinary same-instance/session rule and do not inherit fresh-process support.
- This evidence establishes orderly close and process exit only; it does not qualify crash, abrupt termination, `fsync`, power loss, post-rename recovery, portability, hardware, browser runtime, stable ABI/format, another core/profile, or the separate v1.3 gate.
- No human verification step is needed for the behaviors covered by this plan; agent-run checks supply the acceptance feedback.

## Deviations from Plan

None. The stale contract-checker expectations were replaced with assertions for the current public rule and evidence markers as requested by the plan.

## Issues Encountered

- The preceding restricted-shell canonical attempt could not initialize a macOS AVFAudio component. The unchanged canonical command passed through the host escalation path in this plan; no check was weakened or skipped.
- The requirements rows used `Not started`, which `requirements.mark-complete` cannot transition. `requirements.ready-ids` confirmed both IDs were safe after all declaring plans had summaries; the rows were normalized to `Pending`, then the supported command completed DOC-03 and QUAL-03 with both checkbox and traceability surfaces applied.
- The canonical identity record reports `source_worktree=dirty` because untracked workspace artifacts were present, while its tracked-source fingerprint is the empty-diff digest. Those unrelated artifacts were left untouched.

## User Setup Required

None. All planned checks ran locally; no maintainer UAT is required.

## Next Phase Readiness

Plan 14-04 is complete and its evidence is ready for the orchestrator's code review, security review and goal verification. This summary does not mark the phase or milestone closed; those workflow steps remain with the orchestrator. No raw save/checkpoint/ROM bytes were added to tracked files.

## Self-Check: PASSED

The summary, evidence ledger, and validation map exist. Task commits `3076219` and `ccf16b7` are ancestors of HEAD.

---
*Phase: 14-battery-backed-fresh-process-restore-and-save-recovery*
*Completed: 2026-11-07*
