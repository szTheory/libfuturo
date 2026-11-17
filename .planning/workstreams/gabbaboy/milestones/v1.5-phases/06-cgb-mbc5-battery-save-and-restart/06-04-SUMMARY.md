---
phase: "06"
plan: "04"
subsystem: gabbaboy
tags: [cgb, mbc5, battery-save, qualification]
requirements-completed: [COMPAT-06, CHECK-02, DOC-06, CONS-06]
dependency_graph:
  requires: [06-03]
  provides: [bounded-cgb-mbc5-support-contract, current-source-qualification]
  affects: [gabbaboy-support-docs, package-mode-consumer-staging, phase-06-validation]
tech_stack:
  added: []
  patterns: [exact-topology-support-boundary, fingerprint-bound-evidence]
key_files:
  created:
    - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-QUALIFICATION.md
    - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-REVIEW.md
    - .planning/workstreams/gabbaboy/phases/06-cgb-mbc5-battery-save-and-restart/06-SECURITY.md
  modified:
    - cmake/CheckContract.cmake
    - docs/gabbaboy-profile.md
    - docs/support/gabbaboy-cgb-v1.md
    - tests/fixtures/gabbaboy/README.md
    - tests/gabbaboy_result_controls.cmake
    - tests/installed-consumer/relocate-consumer.sh
decisions:
  - CGB battery support is limited to native CGB MBC5 type $1B with 32 KiB ROM and 8 KiB RAM.
  - Local macOS arm64 source and relocated-installed evidence qualify only the stated generated-fixture software scope.
  - Docker and a new VM are not qualification routes for this macOS gate.
metrics:
  completed: 2026-11-15
  duration: not recorded
  commits: 0
  plan_head_before: 74afa7daa9b46fd1b8b9729b0925c0e1f30f00e5
  plan_head_after: 74afa7daa9b46fd1b8b9729b0925c0e1f30f00e5
actuals:
  tokens: not-measured
  tasks: 2
  commits: 0
coverage:
  - id: bounded-support-contract
    description: Public support wording and its contract describe the exact native CGB MBC5 topology, host ownership, ordering, and limits.
    requirement: DOC-06
    verification:
      - kind: unit
        ref: cmake -DPROJECT_ROOT=. -P cmake/CheckContract.cmake
        status: pass
    human_judgment: false
  - id: evidence-controls
    description: Paired evidence controls reject malformed, missing, failed, substituted, stale, and evidence-free reports.
    requirement: CHECK-02
    verification:
      - kind: unit
        ref: cmake -DPROJECT_ROOT=. -P tests/gabbaboy_result_controls.cmake
        status: pass
    human_judgment: false
  - id: package-mode-compatibility
    description: Package-mode consumers stage the CGB fixture and oracle headers, and the current relocated macOS consumer passes.
    requirement: COMPAT-06
    verification:
      - kind: unit
        ref: build/check/ctest-results.junit.xml#contract_traceability
        status: pass
      - kind: integration
        ref: build/check/relocation-reports/libfuturo-gabbaboy-relocate.BafUKIPD/installed-route.report
        status: pass
    human_judgment: false
  - id: current-installed-qualification
    description: Current-source installed CGB battery cases pass with actual per-process checkout/build denial and matching source/package identities.
    requirement: CONS-06
    verification:
      - kind: integration
        ref: build/check/source-route.report
        status: pass
      - kind: integration
        ref: build/check/relocation-reports/libfuturo-gabbaboy-relocate.BafUKIPD/installed-route.report
        status: pass
      - kind: integration
        ref: build/check/verification-identity.txt
        status: pass
    human_judgment: false
  - id: api8-compatibility
    description: The sequential API 8 source and installed compatibility route passes on the same final source fingerprint.
    requirement: COMPAT-06
    verification:
      - kind: integration
        ref: build/muhtari-api8/evidence/api8-20261116T005540Z-6713/source-route.report
        status: pass
      - kind: integration
        ref: build/muhtari-api8/evidence/api8-20261116T005540Z-6713/installed-route.report
        status: pass
    human_judgment: false
status: complete
current_source_refresh: incomplete
---

# Phase 06 Plan 04: CGB MBC5 Battery Save and Restart Summary

The plan now qualifies the exact native CGB MBC5 battery-save contract on local
macOS arm64. Source and relocated-installed reports match the final fingerprint
sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932.

## Completed work

- Documented the selected $143=$80/$147=$1B/$148=$00/$149=$02 topology,
  32 KiB ROM, 8 KiB RAM, distinct CGB battery identity, API revision 1,
  behavior revision 2, host ownership, validation/import order, orderly
  pre-rename recovery boundary, and unsupported scope.
- Updated the support record from pending to qualified for the exact local
  source and relocated-installed consumer scope. The public API, ABI, enum, and
  dependency pin remain unchanged.
- Added the CGB MBC5 fixture and oracle headers to the staged macOS consumer
  source and asserted those inputs in the documentation/contract check.
- Ran final exact-fingerprint qualification after the support-contract update:
  the canonical CTest suite passed 75/75, required-results passed 88/88, and
  the sequential API 8 route passed 17/17.
- The source route passed 28 tests and the installed route passed 27 tests;
  all eight CGB MBC5 cases passed on both routes with matching source identity.
  The required denial control and preserved-host-access control passed.
- Completed final review, security, and validation gates: see the phase review
  and verification artifacts for their independent results.

## Qualification limits

Qualification covers generated software fixtures through public source and
relocated-installed consumers on local macOS arm64 with GabbaBoy 0.3.0 pinned
at a3f3390451f9a893aa47475f15a722ada86daaa6. Other CGB topologies,
compatibility-mode battery, RTC/rumble, snapshots, cross-process locking,
crash/power-loss durability, hardware, browser and other platforms, hosted
qualification, game-level compatibility, and release/publication remain
unqualified.

## Environment decision

The native macOS host-shell route worked with actual per-process checkout/build
denial and host access preserved. Docker Desktop would run Linux and cannot
exercise this macOS gate; its daemon already had 25 unrelated running
containers. No container or VM was started. The macOS VM fallback is
unnecessary for this target while the native route works. See the
[environment comparison](../../research/phase6-test-environment-options.md).

## Repository state

No commit was created: .git is read-only in this workspace. The shared
worktree remains dirty across workstreams; unrelated edits, retained test
evidence, and failure scratch were preserved. No cleanup or reset was run.

## Next action

After the phase verifier accepts the goal and the workstream state is reconciled,
continue with the exact next GSD command recorded in STATE.md.

## Self-Check: PASSED

The source and installed reports, required-results inventory, process facts,
validation map, and support record identify the same final fingerprint and
qualified scope.

## Later current-source refresh (2026-11-17)

The qualification above remains historical for fingerprint
`885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932`. On the
later source snapshot `a63a932a0e66a5a788ee7170ae876eeb4a5242eafeab671b813bd112b7461884`,
the preflight, eight focused CGB source tests, and 27-test installed consumer
passed. The repaired full route had not passed at the time that summary was
written; the staging repair passed in isolation. See the [current qualification
record](06-QUALIFICATION.md) for the final authorized attempt recorded below.

## Final authorized current-source attempt (2026-11-17)

After maintainer authorization, the exact-source preflight passed and all eight
focused CGB MBC5 source cases passed. The one authorized `bash scripts/check.sh`
then completed 82 CTests in 278.10 seconds: 79 passed and three failed:
`gabbaboy_installed_consumer`, `installed_macos_host`, and
`process_tree_cleanup`. Each failure followed `sandbox-exec` reporting
`sandbox_apply: Operation not permitted`; required-results validation reported
95 required rows and 15 failures. The source route report binds to current
fingerprint `sha256:a63a932a0e66a5a788ee7170ae876eeb4a5242eafeab671b813bd112b7461884`,
but installed isolation evidence did not qualify. The exact OS cause remains
unproven.

API 8 was not run because the canonical route failed. The additional canonical
attempt authorized on 2026-11-17 is spent; no further canonical or API 8 run is
authorized by that decision. Logs and result hashes are recorded in
`06-QUALIFICATION.md`. The historical v1.5 qualification remains intact, while
the current-source refresh remains incomplete. The current verifier now has a
valid GSD fingerprint and reports `gaps_found`; it identifies the failed
canonical gate and unrun current-source API 8 as the remaining evidence gaps.
