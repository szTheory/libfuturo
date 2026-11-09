---
phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof
plan: "02"
subsystem: api
tags: [muhtari, api-8, snapshot, battery, tdd]
requires:
  - phase: 15-01
    provides:
      - Selected API 8 profile and installed public consumer
provides:
  - Generated HSC plus SaveKey fixture with independent full-span and frame output vectors
  - Qualified API 8 public caller-owned snapshot size, capture, and restore
  - Exact-build/content preflight and same-instance stale-load protection
affects: [api8-snapshot-validation, fresh-process-restore]
actuals:
  tokens: 20074
  tasks: 2
  commits: 1
plan_head_before: 4654711a77772316fd59ac8a47423fb866bce31b
plan_head_after: d08d84fc3424dcb66c4ddf2605422bdb969f6ba6
tech-stack:
  added: []
  patterns:
    - Versioned fixed-width envelope with bounded exact native state extent
    - Exact fixture digest and effective topology gate snapshot eligibility
    - Receiver-local battery generation on changed versus identical restore
key-files:
  created:
    - docs/muhtari-snapshot-fixture.md
    - tests/installed-consumer/muhtari_snapshot_fixture.h
    - tests/installed-consumer/muhtari_snapshot_oracle.h
  modified:
    - CMakeLists.txt
    - src/libfuturo_internal.h
    - src/muhtari_adapter.c
    - src/synthetic.c
    - tests/installed-consumer/muhtari_snapshot.c
key-decisions:
  - "Use frame 2 as R2 while SaveKey is pending, and frame 3 as R3 after the public boundary publishes 0x5A."
  - "Advertise snapshot capability only for the selected API 8 battery diagnostic profile; capture and restore also require the exact generated fixture and topology."
  - "Keep generation receiver-local: a changed battery restore increments the receiving value once, while an identical restore leaves it unchanged."
patterns-established:
  - "Preflight exact builds, versions, profile, configuration, content digest, extents, and continuation before native restore."
  - "Preserve host import restrictions across restore and serialize only public frame units because Muhtari exposes no source tick count."
requirements-completed: [SNAP-18]
requirements-covered-but-pending: [SNAP-19, SNAP-21]
coverage:
  - id: D1
    description: "Generated HSC/SaveKey fixture and independent frame, PCM, and complete battery-span literals establish R2 at public frame 2 and SaveKey publication at R3/frame 3."
    requirement: SNAP-21
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus fixture (muhtari_api8_fixture_boundary and muhtari_api8_fixture_oracle_controls)"
        status: pass
    human_judgment: false
  - id: D2
    description: "The selected API 8 battery diagnostic route exposes bounded caller-owned snapshot size/capture/restore only for the exact fixture digest and HSC/SaveKey topology."
    requirement: SNAP-18
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus snapshot (muhtari_api8_snapshot_contract)"
        status: pass
    human_judgment: false
  - id: D3
    description: "The snapshot envelope rejects mismatched identity, extents, continuation and invalid native state before receiver mutation; same-process cross-instance replay resumes R2 to the literal R3 vector with receiver-local generation."
    requirement: SNAP-19
    verification:
      - kind: integration
        ref: "./scripts/check-muhtari-api8.sh --focus snapshot (muhtari_api8_snapshot_contract)"
        status: pass
    human_judgment: false
duration: 38min
completed: 2026-11-08
status: complete
---

# Phase 15 Plan 02: API 8 Battery Snapshot Proof Summary

**A project-generated HSC/SaveKey fixture now anchors exact API 8 caller-owned snapshots and a repeatable R2-to-R3 public replay.**

## Performance

- **Duration:** 38 minutes from the earliest retained task evidence; plan dispatch began earlier, but its exact timestamp was not retained.
- **Started:** 2026-11-08T18:05:54Z (first retained task RED report)
- **Completed:** 2026-11-08T18:44:12Z
- **Tasks:** 2/2 implementation tasks completed
- **Files changed by this plan:** 8

## Accomplishments

- Generated a 16,512-byte A78 HSC/SaveKey fixture with SHA-256 `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e` and independent frame, canonical PCM, and all 34,816 battery-byte expectations. The observed boundary is R2/frame 2 with the EEPROM write pending (`0xFF`) and R3/frame 3 with byte `0x5A` published at aggregate offset 2051. Full literals and derivation are in [muhtari-snapshot-fixture.md](../../../../../docs/muhtari-snapshot-fixture.md).
- Added API 8 public snapshot capability, size, capture, and restore dispatch for the battery diagnostic configuration. Capture requires the exact content digest and battery topology, preserves caller suffix bytes, and does not advance guest execution.
- Added a versioned, bounded envelope containing the LibFuturo build fingerprint, Muhtari source/version identity, effective profile/configuration/options, content identity, extents, producer provenance, frame/input continuation, and halt state. Outer identity and continuation validation precedes native restore; a same-instance successful reload invalidates an older snapshot.
- Verified same-process cross-instance restore after destroying the producer. Restoring changed battery bytes increments the receiver's generation once; restoring identical bytes leaves it unchanged. Restoring R2 resumes the pending SaveKey operation and produces the independent R3 vector. No source tick count is claimed.

## Validation Results

- `./scripts/check-muhtari-api8.sh --focus snapshot` — passed, 1/1 CTest.
- `./scripts/check-muhtari-api8.sh --focus fixture` — passed, 2/2 CTests.
- `git diff --check` — passed on the implementation commit.
- Both task RED reports passed `check tdd-red-evidence` with `RED_EVIDENCE_OK`. Task 15-02-01 first observed `0xFF` at the initially probed frame-1 boundary, leading the empirical experiment to the stable R2/frame-2 pending and R3/frame-3 published boundary. Task 15-02-02 first failed because the API 8 battery profile returned `LF_UNSUPPORTED` for snapshot capability.

## Requirements Status

- **SNAP-18 completed:** public API capability and bounded caller-owned capture are qualified for the exact selected route.
- **SNAP-19 and SNAP-21 covered but pending:** this plan verifies the envelope and replay across instances in one process. Full fresh-process checkpoint transport and Process B qualification remain in later Phase 15 work.

## Task Commits

- `d08d84f` — `feat(15-02): add API 8 snapshot proof` (one scoped implementation commit covering both tasks and all eight planned files).

The parent will add the plan metadata commit with the workstream roadmap, state, and requirements bookkeeping. This executor did not stage or commit planning files.

## Files Created/Modified

- `tests/installed-consumer/muhtari_snapshot_fixture.h` — project-authored generated HSC/SaveKey A78 image.
- `tests/installed-consumer/muhtari_snapshot_oracle.h` — independent fixed frame/audio/battery vectors.
- `tests/installed-consumer/muhtari_snapshot.c` — fixture controls and public snapshot contract checks.
- `src/muhtari_adapter.c` — exact-route qualification and API 8 snapshot envelope implementation.
- `src/synthetic.c`, `src/libfuturo_internal.h`, and `CMakeLists.txt` — capability, dispatch, declarations, and focused CTest registration.
- `docs/muhtari-snapshot-fixture.md` — provenance, output vectors, boundary experiment, and snapshot semantics.

## Decisions Made

- Use the reproducible R2 pending / R3 published public-frame boundary; pending behavior is empirically supported for this exact generated transaction and schedule.
- Keep other profiles, configurations, and content unsupported for snapshot operations. The API 8 capability query describes the selected configuration; actual snapshot operations additionally require the exact fixture and topology.
- Treat the producer generation as non-transferable. Muhtari's pinned API 8 source increments generation only when restored battery bytes differ from receiver bytes.

## Deviations from Plan

None — the empirical boundary selection and exact fixture qualification were part of the plan. The implementation commit contains both planned tasks because Git metadata writes were recovered by the parent after sandbox denial.

## Issues Encountered

- The sandbox initially denied creation of the per-plan Git head ledger. The parent recovered the scoped implementation commit and measured the one-commit range; planning-state bookkeeping remains with the parent.
- No stubs or skipped checks were found in the files changed by this plan.

## User Setup Required

None.

## Next Phase Readiness

Plan 15-02 provides the exact generated fixture, stable public boundary, and tested snapshot envelope for the remaining Phase 15 process-level proof. It does not establish fresh-process transport or end-to-end host checkpoint behavior. Do not infer those outcomes from the same-process cross-instance test.

## Self-Check: PASSED

- This summary exists at the requested workstream phase path.
- Implementation commit `d08d84f` is an ancestor of the current `HEAD`.
- The measured implementation range contains one commit, from `4654711a77772316fd59ac8a47423fb866bce31b` through `d08d84fc3424dcb66c4ddf2605422bdb969f6ba6`.

---
*Phase: 15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof*
*Plan: 02*
*Completed: 2026-11-08*
