---
phase: 11-in-process-snapshot-capture-and-restore
plan: 02
subsystem: testing
tags: [snapshot, refusal, contract, nesturbator]

requires: []
provides:
  - Refusal tests that distinguish envelope preflight from native state-load attempts.
  - Literal continuation checks after malformed, mismatched, and core-rejected snapshots.
  - Shared and profile snapshot rules aligned with public declarations and executable traceability.
affects: [11-03, 11-04, snapshot]

actuals:
  tokens: 8762
  tasks: 2
  commits: 3

tech-stack:
  added: []
  patterns:
    - Use a test-build-only restore counter to prove adapter validation stops before native state loading.
    - Compare refused restore continuation against an untouched control and fixed public A/V/time expectations.
    - Tie normative contract clauses to public declarations, profile rules, and named consumer assertions.

key-files:
  created: []
  modified:
    - src/libfuturo_internal.h
    - src/synthetic.c
    - src/nesturbator_adapter.c
    - tests/nesturbator_session.c
    - include/libfuturo/libfuturo.h
    - docs/contract.md
    - docs/nesturbator-profile.md
    - cmake/CheckContract.cmake

key-decisions:
  - "A private test-build counter distinguishes envelope preflight refusals from calls to Nesturbator's native state loader."
  - "A generated battery-free NROM with CHR RAM exercises the post-reload extent recheck because its native state is larger than the CHR-ROM fixture."
  - "The public header, shared contract, and Nesturbator profile state exact snapshot statuses and non-durable same-instance limits."

requirements-completed: [SNAP-04, SNAP-05]

coverage:
  - id: D1
    description: Malformed, truncated, identity-mismatched, and native-rejected snapshots preserve the active literal continuation; preflight refusals do not call the native state loader.
    requirement: SNAP-04
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_session$'"
        status: pass
      - kind: integration
        ref: "nesturbator_session --snapshot-wrong-expected (expected exit 1; wrapper confirmed the nonzero result)"
        status: pass
    human_judgment: false
  - id: D2
    description: Reloading content that increases the exact native state extent makes the old capacity fail without changing canaries or guest progress.
    requirement: SNAP-04
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^nesturbator_session$'"
        status: pass
    human_judgment: false
  - id: D3
    description: The public API, shared snapshot contract, selected profile, and named executable assertions are linked by contract traceability.
    requirement: SNAP-05
    verification:
      - kind: integration
        ref: "ctest --test-dir build/check --output-on-failure -R '^contract_traceability$'"
        status: pass
    human_judgment: false

duration: 13min
completed: 2026-11-05
status: complete
---

# Phase 11 Plan 02: Snapshot Refusal and Contract Summary

Rejected snapshot inputs now preserve the next public continuation, and the public contract documents the supported route and refusal effects.

## Performance

- **Duration:** 13 minutes
- **Started:** 2026-11-05 14:49 UTC
- **Completed:** 2026-11-05 15:02 UTC
- **Tasks:** 2
- **Files modified:** 8

## Accomplishments

- Added source consumer cases for malformed and truncated envelopes, bounds overflow, profile/configuration/build/state-format/content/session mismatches, corrupt native payloads, and a valid native state from different cartridge bytes.
- Verified that envelope preflight refusals do not reach Nesturbator's native state loader, while native payload and native cartridge-identity refusals do; every refusal is followed by a frame 3, 2,144,304 half master tick continuation comparison with literal RGB and silent audio.
- Added a reload-after-query short-capacity check and a wrong-continuation-oracle negative control.
- Aligned snapshot ownership, identity, error effects, and persistence limits across the public header, shared contract, and Nesturbator profile, with traceability checks.

## Task Commits

1. **Task 1: Prove restore rejection preserves the running machine** — `7922a18` (`test(11-02): prove snapshot refusal atomicity`)
2. **Task 2: Align snapshot contract, profile, and executable traceability** — `63df6a7` (`docs(11-02): align snapshot contract and profile`)

The plan summary and tracking metadata are committed separately after these task commits.

## Files Created/Modified

- `src/nesturbator_adapter.c` — exposes a restore-attempt counter only in the private test build.
- `src/libfuturo_internal.h` and `src/synthetic.c` — connect the private restore-attempt assertion to the public consumer test build.
- `tests/nesturbator_session.c` — verifies refusal atomicity, native-call boundaries, reload capacity, and the wrong-oracle negative control.
- `include/libfuturo/libfuturo.h` — states capability discovery and unloaded/battery-backed operation statuses.
- `docs/contract.md` — defines snapshot ownership, sizing, identity, continuation, refusal, and persistence obligations.
- `docs/nesturbator-profile.md` — documents the selected profile route and exact postconditions.
- `cmake/CheckContract.cmake` — maps the snapshot clauses to declarations and executable assertions.

## Decisions Made

- Use a private test-build counter to establish whether malformed envelope input reaches native state loading.
- Use a generated battery-free NROM with CHR RAM to force the native state extent to grow after a successful reload, exercising the required capacity recheck.
- Keep native payload validation and cartridge identity checks in Nesturbator; LibFuturo preflights its envelope and commits adapter continuation only after native success.

## Deviations from Plan

The plan action needed a private native-call assertion but its file list omitted `src/libfuturo_internal.h` and `src/synthetic.c`; both were updated under the existing test-only build macro. The public header was also updated beyond the listed files so its documented statuses and capability query match the contract and profile. No public ABI changed.

## Issues Encountered

None. The focused source consumer, wrong-oracle control, and contract traceability test passed.

## User Setup Required

None.

## Next Phase Readiness

Plan 11-03 can now prove snapshot capture and restore from a consumer linked only against relocated installed artifacts.

---
*Phase: 11-in-process-snapshot-capture-and-restore*
*Completed: 2026-11-05*
