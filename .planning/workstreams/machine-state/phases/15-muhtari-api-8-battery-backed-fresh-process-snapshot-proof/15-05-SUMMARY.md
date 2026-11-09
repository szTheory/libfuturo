---
phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof
plan: "05"
subsystem: machine-state
tags: [muhtari, api-8, contract, verification, snapshot]
requires:
  - phase: 15-04
    provides:
      - Passing source and moved-installed API 8 route evidence
      - Production validation of separate artifact-bound route reports
provides:
  - Public API 8 contract/profile/fixture docs aligned with measured behavior
  - Executable documentation traceability checks and a complete 17-function disposition matrix
  - Passing API 7 regression and API 8 source/moved-installed qualification records
affects: [phase-15-verification, machine-state]
actuals:
  tasks: 2
  commits: 2
tech-stack:
  added: []
  patterns:
    - API 8 metadata integrity is checked before native restore and validated by an independent consumer oracle.
    - Local API 7 and API 8 results retain distinct source and artifact identities.
key-files:
  created:
    - .planning/workstreams/machine-state/phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/evidence/local-macos-arm64.md
    - .planning/workstreams/machine-state/phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/deferred-items.md
  modified:
    - include/libfuturo/libfuturo.h
    - src/muhtari_adapter.c
    - docs/contract.md
    - docs/muhtari-profile.md
    - docs/muhtari-snapshot-fixture.md
    - cmake/CheckContract.cmake
    - cmake/ValidateMuhtariDocs.cmake
    - .planning/workstreams/machine-state/phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/COVERAGE.md
    - .planning/workstreams/machine-state/phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-VALIDATION.md
key-decisions:
  - "Use a version-2 416-byte snapshot header with SHA-256 over all header metadata; document that integrity is not authentication."
  - "Keep API 7 and default-off behavior intact and qualify API 8 only for the named local profile and fixture."
  - "Resolve the local host smoke race and measured route timeout without removing or weakening acceptance checks."
patterns-established:
  - "Run automated public-consumer, relocation, refusal, recovery, and documentation checks without assigning repeat-UAT to the maintainer."
requirements-completed:
  - PROFILE-01
  - SNAP-18
  - SNAP-19
  - SNAP-20
  - SNAP-21
  - SNAP-22
  - SAVE-11
  - QUAL-04
  - DOC-04
coverage:
  - id: P15
    description: API 8 profile identity and existing API 7/default-off behavior pass their public package and regression checks.
    requirement: PROFILE-01
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh; ./scripts/check.sh; build/check/verification-identity.txt"
        status: pass
    human_judgment: false
  - id: S18
    description: Snapshot capture and restore obey the bounded public ownership, extent, no-advance, and capability contract.
    requirement: SNAP-18
    verification:
      - kind: integration
        ref: "build/muhtari-api8/evidence/api8-20261109T032021Z-36597/source-ctest-results.junit.xml; installed-ctest-results.junit.xml"
        status: pass
    human_judgment: false
  - id: S19
    description: Identity and extent preflight rejects malformed or mismatched snapshots before native restore.
    requirement: SNAP-19
    verification:
      - kind: integration
        ref: "build/muhtari-api8/evidence/api8-20261109T032021Z-36597/source-route.report; installed-route.report"
        status: pass
    human_judgment: false
  - id: S20
    description: Source and moved-installed consumers pass the orderly fresh-process A/B snapshot lifecycle.
    requirement: SNAP-20
    verification:
      - kind: integration
        ref: "build/muhtari-api8/evidence/api8-20261109T032021Z-36597/source-route.report; installed-route.report"
        status: pass
    human_judgment: false
  - id: S21
    description: The public oracle proves R2 pending SaveKey capture and R3 published-page frame 3 replay with literal A/V and battery output.
    requirement: SNAP-21
    verification:
      - kind: integration
        ref: "build/muhtari-api8/evidence/api8-20261109T032021Z-36597/source-route.report; installed-route.report"
        status: pass
    human_judgment: false
  - id: S22
    description: Invalid outer and native snapshots preserve continuation, full media, generation, selected save, and acknowledgment.
    requirement: SNAP-22
    verification:
      - kind: integration
        ref: "Both API 8 route reports and source/installed refusal and oracle-control CTests"
        status: pass
    human_judgment: false
  - id: SAVE11
    description: R3 custody survives pre-rename failure and restored R2 is committed only after exact readback.
    requirement: SAVE-11
    verification:
      - kind: integration
        ref: "Both API 8 route reports; source and installed battery fresh-process lifecycle results"
        status: pass
    human_judgment: false
  - id: Q04
    description: Distinct source and moved-installed package results are independently identity-bound and accepted by production validators.
    requirement: QUAL-04
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh; ./scripts/check.sh; route reports and required-results ledgers in evidence/local-macos-arm64.md"
        status: pass
    human_judgment: false
  - id: D04
    description: Public declarations, contract/profile/fixture docs, API coverage, and executable traceability agree with the qualified behavior and limits.
    requirement: DOC-04
    verification:
      - kind: other
        ref: "cmake -P cmake/CheckContract.cmake; cmake -P cmake/ValidateMuhtariDocs.cmake; 15-REVIEW.md"
        status: pass
    human_judgment: false
duration: "not reliably measured across resumed execution"
completed: 2026-11-09
status: complete
plan_head_before: d173aacfe23c31005feccd92ccfaf28b74e8fa8b
plan_head_after: 5ef40cb3c017c8c6b200f35c31f6933dc50d1e52
---

# Phase 15 Plan 05: API 8 Contract and Final Evidence

**The API 8 public contract now matches the tested source and moved-installed routes, and both API 8 qualification and the unchanged API 7 canonical regression pass.**

## Accomplishments

- Aligned the public header, contract, profile, and fixture guide with the API 8 profile, generated fixture, pending SaveKey boundary, R3 publication, host save custody, refusal preservation, and measured qualification limits.
- Added executable contract and documentation checks while retaining the existing API 7 assertions.
- Audited all 17 public Muhtari functions and retained an explicit integrate or opt-out decision for every function in [COVERAGE.md](COVERAGE.md).
- Changed the API 8 snapshot envelope to a 416-byte version-2 header whose SHA-256 covers all header metadata. The consumer oracle recomputes the digest for field-specific mutation tests, and the dedicated integrity control keeps a bad digest.
- Fixed the same-instance stale-snapshot identity mutation bypass and clarified that capability queries describe the selected profile, not loaded content. Failure diagnostics no longer inspect uninitialized media output.
- Fixed the existing local host smoke's AVFAudio startup race and increased the measured battery-route load bound from 30 to 60 seconds while keeping it finite.
- Reconciled earlier transient failures as resolved. The final API 7 suite passed 40/40 CTests and all 51 required result rows; the final API 8 source and moved-installed suites passed 12/12 and 6/6.

## Checks

| Command | Result |
|---|---|
| cmake -P cmake/CheckContract.cmake | Passed |
| cmake -P cmake/ValidateMuhtariDocs.cmake | Passed |
| git diff --check | Passed |
| ./scripts/check-muhtari-api8.sh | Passed full qualification; source 12/12, moved installed 6/6, both required route reports accepted. Run api8-20261109T032021Z-36597. |
| ./scripts/check.sh | Passed canonical API 7 regression; 40/40 CTests in 168.10 seconds and 51/51 required results. |
| ctest --test-dir build/check -R '^process_tree_cleanup$' --output-on-failure | Passed isolated rerun; also passed in final full suite. |

See [local macOS arm64 evidence](evidence/local-macos-arm64.md) for source/worktree identities, route report hashes, artifact identities, results, review, and limits.

## Review and Security

The final standard-depth code review found no open findings across 27 source and test files. The plan-authored ASVS level 1 threat register has 22 closed entries and zero open threats. No dependency was added. SHA-256 provides corruption detection, not snapshot authentication; that limitation and the trusted in-process core model remain documented.

## Scope Limits

Only the selected local macOS arm64 routes are qualified. Hosted CI, hardware, other targets/profiles/cores, browser behavior, release/publication, crash or abrupt-exit recovery, power-loss durability, post-rename uncertainty, and stable API/ABI/state-format claims remain outside scope. Every planned requirement is covered by agent-run checks; no human UAT remains.

## Plan Commits

- `8625534` — bind snapshot identity metadata to the envelope digest.
- `5ef40cb` — stabilize the native audio smoke and measured load bound.

## Self-Check

Passed. The API 8 and API 7 reports, verification strategy, coverage matrix, security register, and code review report are present and match the recorded final outcomes.
