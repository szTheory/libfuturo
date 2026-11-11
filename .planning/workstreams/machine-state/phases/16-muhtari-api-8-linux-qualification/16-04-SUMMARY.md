---
phase: 16-muhtari-api-8-linux-qualification
plan: "04"
subsystem: qualification-and-hosted-ci
tags: [muhtari-api8, linux, macos, ctest, github-actions]
requires:
  - phase: 16-01
    provides: Current API 8 source consumer and canonical route
  - phase: 16-02
    provides: Relocated consumer and paired evidence validation
  - phase: 16-03
    provides: Linux workflow contract and native support guidance
provides:
  - Complete local macOS arm64 API 8 source/installed result and API 7 regression
  - CMake 3.28-compatible documentation validator with scoped indented-heading boundaries and mutation coverage
  - Preserved emulation failure evidence and exact hosted-source access blocker
affects: [COMPAT-01, CI-01]
key-files:
  created:
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-LOCAL-QUALIFICATION.md
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-HOSTED-CI.md
  modified:
    - cmake/ValidateMuhtariDocs.cmake
    - docs/muhtari-profile.md
    - tests/muhtari-api8-docs-contract.cmake
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-04-REVIEW.md
    - .planning/workstreams/machine-state/phases/16-muhtari-api-8-linux-qualification/16-VALIDATION.md
    - .planning/workstreams/machine-state/STATE.md
requirements-completed: []
requirements-deferred: [COMPAT-01, CI-01]
coverage:
  - id: P04-MAC-API8
    description: Full Muhtari v0.12.0 API 8 source and relocated-installed routes pass on macOS arm64 with independent reports.
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh; run api8-20261111T161705Z-49282; evidence/16-04/macos-arm64-api8/"
        status: pass
    human_judgment: false
  - id: P04-MAC-API7
    description: Existing API 7/default-off macOS regression passes on the same source commit.
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "./scripts/check.sh; 40/40 CTests and 51/51 required rows; evidence/16-04/macos-arm64-api7/"
        status: pass
    human_judgment: false
  - id: P04-DOCS-CMAKE
    description: Documentation and public-contract checks pass with minimum-version CMake regex handling, truthful route status, and indented section-boundary mutation coverage.
    requirement: DOC-05
    verification:
      - kind: contract
        ref: "all four muhtari-api8-contract CTests pass on macOS/CMake 4.4.3 and Ubuntu 24.04/CMake 3.28.3 under ARM-host linux/amd64 emulation; logs in evidence/16-04/"
        status: pass
    human_judgment: false
  - id: P04-LINUX-EMULATION
    description: ARM-host linux/amd64 emulation exposed a CMake 3.28 docs-parser bug and a 60-second supervisor-controls timeout; it is diagnostic only.
    requirement: COMPAT-01
    verification:
      - kind: integration
        ref: "evidence/16-04/linux-arm64-emulation/full-route-failed.log; fixed docs contracts pass separately; native x86_64 remains unrun"
        status: fail
    human_judgment: false
  - id: P04-HOSTED-CI
    description: No exact-source hosted Linux run is available because the local commit has no matching remote branch or PR workflow path.
    requirement: CI-01
    verification:
      - kind: hosted
        ref: "16-HOSTED-CI.md; exact commit absent from szTheory/libfuturo; current draft PR #1 is a different browser-host candidate"
        status: blocked
    human_judgment: false
status: partial
---

# Phase 16 Plan 04: Local results and hosted gate

Plan 16-04 is incomplete. The final local macOS API 8 route and API 7/default-off
regression pass, and the documentation contracts now pass on both macOS and
Ubuntu/CMake 3.28. The full Linux/x86_64 route has not passed, and no hosted run
could be bound to the current source commit. The evidence and next actor are in
[the local qualification record](16-LOCAL-QUALIFICATION.md) and
[the hosted-CI gate](16-HOSTED-CI.md).

## Delivered locally

- Fixed the documentation parser's minimum-version CMake incompatibility by
  scanning leading spaces explicitly. The final full API 8 source and
  relocated-installed routes passed on macOS arm64 at commit
  `079499f3a506f26fcb3a38e16e08ff252e174b19`.
- Closed the review warning about indented section headings by using the same
  Markdown heading rule for section boundaries and adding a mutation test.
  All four focused API 8 contract CTests pass on macOS and on Ubuntu/CMake
  3.28 in ARM-host emulation; this is not native Linux qualification.
- The API 7/default-off canonical macOS regression also passed at that source
  commit. Final support guidance now distinguishes this evidence from the
  unrun native Linux route and non-qualifying ARM-host emulation.
- Preserved the failed Docker emulation run and the subsequent focused Linux
  contract passes. The emulated supervisor timeout was not retried or given a
  longer bound.

## Incomplete acceptance

- **COMPAT-01:** Full native Linux/x86_64 source and relocated-installed
  qualification is still required. macOS and focused CMake 3.28 checks do not
  substitute.
- **CI-01:** Exact-source hosted Linux CI remains pending. The local commit is
  absent from the connected repository, no matching machine-state branch is
  available, and the existing draft PR is for another milestone.

Do not mark Plan 16-04 or Phase 16 complete, and do not create a software
release from this partial result. The hosted blocker is local to this route;
continue independent project work while the remote source/ref mapping remains
unavailable.
