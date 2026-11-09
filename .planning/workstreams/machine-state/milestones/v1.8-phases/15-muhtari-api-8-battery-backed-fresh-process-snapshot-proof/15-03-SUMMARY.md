---
phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof
plan: "03"
subsystem: testing
tags: [muhtari, api-8, snapshot, battery, fresh-process, save-custody]

requires:
  - phase: 15-02
    provides:
      - Generated API 8 HSC/SaveKey fixture and independent R2/R3 literals
      - Public API 8 snapshot envelope and receiver-local generation behavior
provides:
  - Production-library source consumer A/B flow with host-owned R2/R3 file custody
  - Bounded source supervisor with exact checkpoint/save readback and orderly lifecycle checks
  - 28 envelope/native refusal cases plus a separate same-length-content control
  - Wrong-oracle, capability-denial, and supervisor lifecycle/process-tree controls
affects: [15-04-installed-api8-consumer, 15-05-contract-and-final-evidence]

actuals:
  tokens: 24897
  tasks: 3
  commits: 1
plan_head_before: 660a01e69cfee611373e38d0dfd7b34e1f87a647
plan_head_after: b6d0ef56d169aed87a31d250c3ef0237f48a0566

tech-stack:
  added: []
  patterns:
    - Same-directory temporary save replacement followed by exact reopened envelope, payload, and acknowledgment checks
    - Fresh-process supervisor accepts child output only with independently checked bytes, exit status, event order, and cleanup
    - Pinned native semantic-invalid mutation remains isolated in a test-only helper

key-files:
  created:
    - tests/installed-consumer/muhtari_snapshot_host.h
    - tests/installed-consumer/muhtari_snapshot_faults.h
    - tests/muhtari_fresh_process_supervisor.sh
    - tests/muhtari_fresh_process_oracle_controls.sh
    - tests/muhtari_supervisor_controls.sh
  modified:
    - tests/installed-consumer/muhtari_snapshot.c
    - CMakeLists.txt

key-decisions:
  - "Keep this plan process-level and source-only; the relocated installed consumer remains for Plan 15-04."
  - "Keep cross-process identity exact and generation comparisons local to Process B."
  - "Do not broaden snapshot eligibility for the altered-content control; the exact generated fixture remains the only qualified route."
  - "Keep host checkpoint/save I/O in the consumer harness and make no abrupt-exit, fsync, or power-loss claim."

patterns-established:
  - "Refusal cases use a fresh subject/control pair, check immediate full media and generation, preserve selected R3 bytes/ack, then verify independent literal continuation."
  - "Capability-denial interception is private to the source consumer executable and is absent from production archives."

requirements-completed: []
requirements-covered-but-pending: [SNAP-19, SNAP-20, SNAP-21, SNAP-22, SAVE-11]

coverage:
  - id: D1
    description: "Source Process A closes and exits after an R2 checkpoint and a later readback-verified R3 host save; fresh Process B imports R3, restores R2, verifies pre-rename failure custody, commits R2 only after readback, and continues to the R3 literal."
    requirement: SNAP-20
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus fresh-process — muhtari_api8_source_fresh_process"
        status: pass
    human_judgment: false
  - id: D2
    description: "The source B route rejects 28 malformed, identity, extent, corruption, and native-semantic candidates with immediate state/save/ack preservation and independent continuation; a separate same-length altered-content control is also verified."
    requirement: SNAP-22
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus fresh-process — named refusal rows"
        status: pass
    human_judgment: false
  - id: D3
    description: "Wrong frame/video/audio/full-media expectations, A/B capability denials, and child lifecycle, ordering, timeout, cancellation, custody, and process-tree failures fail closed."
    requirement: SNAP-21
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus fresh-process — oracle/capability controls"
        status: pass
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus evidence — supervisor controls"
        status: pass
    human_judgment: false

duration: 56min
completed: 2026-11-08
status: complete
---

# Phase 15 Plan 03: Source Fresh-Process Battery Snapshot Proof Summary

**A production-library source consumer now proves orderly R2 checkpoint recovery, R3 host-save custody, refusal preservation, and literal continuation across fresh Process A and Process B instances.**

## Performance

- **Duration:** 56 minutes from the earliest retained task RED report; plan dispatch began earlier, but its exact start time was not retained.
- **Started:** 2026-11-08T18:57:58Z (first retained task RED report)
- **Completed:** 2026-11-08T19:53:55Z (scoped implementation commit)
- **Tasks:** 3/3 implementation tasks completed
- **Files changed by this plan:** 7

## Accomplishments

- Added public `--process-a` and `--process-b` modes to the source consumer. A captures the R2 checkpoint, later commits the distinct R3 host save, closes and verifies checkpoint bytes, destroys its instance, and exits before B starts. Fresh B reopens both files, imports verified R3 before guest work, restores R2, and resumes through the frozen frame-3 video/audio/full-media literals.
- Kept durable custody host-owned. The test helper bounds exact file extents, handles short and interrupted I/O, stages files in the same directory, reopens and verifies full payloads, and acknowledges only after readback. A controlled partial pre-rename failure removes its temporary file and preserves the complete R3 save and acknowledgment; B then explicitly commits and verifies R2 before guest continuation.
- Added 28 named envelope/native refusal cases, including an outer-valid, checksum-valid Muhtari semantic-invalid state based on the pinned test recipe, plus a separate same-length altered-content control. Each case checks immediate full battery media, receiver-local generation, exact selected-save/ack custody, and independent continuation.
- Added four wrong-oracle controls and four actual-entry capability-denial controls. Added bounded supervisor fixtures covering missing, failed, duplicate, and reordered lifecycle/custody markers; nonzero exits; timeout and cancellation; and attributable process-group cleanup.
- The same-length altered A78 content is refused at the exact-fixture snapshot eligibility gate with `LF_UNSUPPORTED`. The separate wrong-content-digest candidate reaches public restore preflight and is refused while preserving state. No production eligibility rule was broadened.

## Validation Results

- `./scripts/check-muhtari-api8.sh --focus fresh-process` — passed, 2/2 CTests (source A/B and oracle/capability controls).
- `./scripts/check-muhtari-api8.sh --focus evidence` — passed, 1/1 CTest (supervisor lifecycle and process-tree controls).
- `git diff --check` — clean on the scoped implementation.
- Both required groups were rerun after the last implementation change. The evidence remains process-level and source-only; the installed route and final qualification are pending Plans 15-04 and 15-05.
- No hosted CI, hardware, release, sibling-repository, or API 7 gate work was run or changed.

## TDD Evidence

- Task 15-03-01 RED: the registered source A/B test failed at Process A before the public process entry modes existed. The report is `build/muhtari-api8/tdd-red-15-03-01.json`.
- Task 15-03-02 RED: the A/B route completed, then the supervisor failed because the required `zero_extent` refusal row was absent. The report is `build/muhtari-api8/tdd-red-15-03-02.json`.
- Task 15-03-03 RED: the newly registered oracle-control CTest initially failed because its control script had not yet been added. During GREEN, the evidence control also caught a non-executable injected fixture (exit 126); its executable mode was corrected and the final evidence group passed.
- The two retained task reports passed `gsd_run check tdd-red-evidence` with `RED_EVIDENCE_OK`.

## Requirements Status

- **SNAP-19, SNAP-20, SNAP-21, SNAP-22, and SAVE-11: covered by the source route, pending full milestone completion.** Their approved requirements include both source and relocated installed consumers or final qualification. Plan 15-04 will run the installed route; Plan 15-05 will record final route-bound evidence. No requirement is marked complete here.

## Task Commit

- `b6d0ef5` — `test(15-03): prove source fresh-process snapshot flow` (one scoped implementation commit covering the three plan tasks and seven planned source files).

**Plan metadata:** The parent will add the planning metadata commit and update workstream bookkeeping after this summary is verified.

## Files Created/Modified

- `tests/installed-consumer/muhtari_snapshot.c` — source A/B consumer flow, refusal matrix, same-length-content control, oracle controls, and source-only capability instrumentation.
- `tests/installed-consumer/muhtari_snapshot_host.h` — bounded host checkpoint/save transactions and exact readback acknowledgment.
- `tests/installed-consumer/muhtari_snapshot_faults.h` — named outer/native fault construction and pinned semantic-invalid recipe.
- `tests/muhtari_fresh_process_supervisor.sh` — private scratch custody, ordered A/B lifecycle, independent file hashes, refusal-row checks, and bounded child cleanup.
- `tests/muhtari_fresh_process_oracle_controls.sh` — wrong-oracle and capability-denial entry controls.
- `tests/muhtari_supervisor_controls.sh` — injected lifecycle, custody, timeout, cancellation, and process-group controls.
- `CMakeLists.txt` — source fresh-process, oracle-control, and evidence-control CTest registrations.

## Decisions Made

- Keep source and relocated installed consumers as independent qualification routes; this plan proves only the source route.
- Keep native layout knowledge in a test-only helper, with provenance to the pinned MIT-licensed Muhtari source and no copied upstream CRC implementation.
- Treat `LF_UNSUPPORTED` for altered same-length content as the current exact-fixture eligibility behavior; use the wrong-content-digest envelope case to exercise in-route public restore preflight.
- Compare only Process B's generation before and after restore. Do not claim a Muhtari source tick count or cross-process generation identity.

## Deviations from Plan

### Auto-fixed Issues

**1. Rule 1 — corrected the checkpoint digest variable used in the B reopen comparison**
- **Found during:** Task 15-03-03 supervisor controls
- **Issue:** The shell supervisor referenced an unset digest variable under `set -u`, preventing it from completing its comparison.
- **Fix:** Compare the reopened digest to A's recorded checkpoint digest.
- **Files modified:** `tests/muhtari_fresh_process_supervisor.sh`
- **Verification:** Both required focused groups passed.

**2. Rule 3 — made the injected supervisor fixture executable**
- **Found during:** Task 15-03-03 evidence controls
- **Issue:** The supervisor launches the injected fixture directly; without its executable bit the child exited 126 before the control ran.
- **Fix:** Set the fixture script executable.
- **Files modified:** `tests/muhtari_supervisor_controls.sh`
- **Verification:** The evidence group passed, including timeout/cancellation cleanup checks.

**Total deviations:** 2 auto-fixed issues. Both were directly required for reliable supervisor verification and did not broaden the plan's scope.

## Issues Encountered

- The exact-fixture API 8 route returns `LF_UNSUPPORTED` for a same-length title-mutated A78 before snapshot restore preflight. The test preserves this existing eligibility rule and separately verifies that a wrong content digest in a valid envelope is refused by the public restore path.
- No `fsync`, abrupt-exit, crash, or post-rename uncertain-readback behavior is claimed.

## User Setup Required

None.

## Next Phase Readiness

The source A/B implementation is ready to be reused unchanged by Plan 15-04's independently relocated consumer. Installed qualification, final source/installed artifact-bound evidence, and the shared requirements remain pending. Do not infer milestone completion from this source-only plan.

## Self-Check: PASSED

`node $HOME/.codex/gsd-core/bin/gsd-tools.cjs verify-summary .planning/workstreams/machine-state/phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-03-SUMMARY.md` passed. The summary exists, both sampled file claims exist, the implementation commit is present, and no errors were reported.

---
*Phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof*
*Completed: 2026-11-08*
