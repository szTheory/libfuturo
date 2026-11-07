# Roadmap: libfuturo

## Milestones

- ✅ **v1.4 In-Process Machine-State Contract Proof** — Phase 11 (shipped 2026-11-05; [archive](milestones/v1.4-ROADMAP.md))
- ✅ **v1.5 Battery-Backed Snapshot and Save Recovery** — Phase 12 (shipped 2026-11-05; [archive](milestones/v1.5-ROADMAP.md))
- ✅ **v1.6 Battery-Free Fresh-Process Snapshot Restore** — Phases 13 and 13.1 (shipped 2026-11-07; [archive](milestones/v1.6-ROADMAP.md))
- 📋 **v1.7 Battery-Backed Fresh-Process Restore and Save Recovery** — Phase 14 (approved; not started)

## Phases

<details>
<summary>✅ v1.4 In-Process Machine-State Contract Proof (Phase 11) — SHIPPED 2026-11-05</summary>

- [x] Phase 11: In-Process Snapshot Capture and Restore (4/4 plans) — completed 2026-11-05

</details>

<details>
<summary>✅ v1.5 Battery-Backed Snapshot and Save Recovery (Phase 12) — SHIPPED 2026-11-05</summary>

- [x] Phase 12: Battery-Backed Snapshot and Save Recovery (4/4 plans) — completed 2026-11-05

</details>

<details>
<summary>✅ v1.6 Battery-Free Fresh-Process Snapshot Restore (Phases 13 and 13.1) — SHIPPED 2026-11-07</summary>

- [x] Phase 13: Battery-Free Fresh-Process Snapshot Restore (5/5 plans) — completed 2026-11-06
- [x] Phase 13.1: Close v1.6 audit gaps: fresh-process snapshot contract and capability checks (1/1 plan) — completed 2026-11-07

</details>

### v1.7 Battery-Backed Fresh-Process Restore and Save Recovery

**Milestone goal:** A host can restore older battery-backed machine state after an orderly same-build process restart while retaining its newer selected save until an explicit, verified host commit.

**Status:** All four Phase 14 plans have completed. Contract traceability and the final canonical run passed, including separate source and relocated installed battery A/B consumers. Phase review and goal verification remain before phase closure.

- [x] **Phase 14: Battery-Backed Fresh-Process Restore and Save Recovery** — Complete the A/B checkpoint, save-custody, refusal and recovery journey through source and relocated installed consumers. (completed 2026-11-07)

## Phase Details

### Phase 14: Battery-Backed Fresh-Process Restore and Save Recovery

**Goal**: Host integrators can restore a battery-backed checkpoint in a fresh process, observe the captured machine and battery state, and explicitly commit restored save bytes without silently replacing a newer selected host save.
**Depends on**: Phase 13.1 (completed v1.6 fresh-process contract and capability checks), with completed Phase 12 battery-backed restore and save-recovery behavior reused.
**Requirements**: SNAP-14, SNAP-15, SNAP-16, SAVE-09, SAVE-10, SNAP-17, QUAL-03, DOC-03
**Success Criteria** (what must be TRUE):
  1. Through both the source and relocated installed public consumer boundaries, a host can capture snapshot S2 in Process A while battery media is R2, later commit a distinct newer host-selected payload R3, successfully write and close the checkpoint, and exit orderly. A separate fresh Process B reopens the checkpoint, loads the exact matching content and configuration, and validates and imports selected save R3 before any positive guest work.
  2. Process B can restore S2 to the complete expected R2 battery span and independently verify literal frame, tick, video and audio continuation through both consumer boundaries. The selected host save file and acknowledgment stay exactly at R3; any generation comparison uses only B's own pre-restore value and the exact profile rule, never A's counter or a guest-derived durable revision.
  3. A host attempting to commit restored R2 can observe a controlled pre-rename staging-write failure that leaves selected R3 bytes and the host acknowledgment unchanged, then explicitly commit R2 successfully. The host reopens and verifies the exact save identity, extent and payload before advancing its acknowledgment; distinct payloads suffice without revision IDs or save history.
  4. At both consumer boundaries, Process B refuses malformed, truncated, corrupt and identity-incompatible checkpoints before receiver mutation, preserving independent continuation, the complete active battery span, B's generation, and exact selected save bytes and acknowledgment. Acceptance binds envelope version, exact LibFuturo/core builds, native state format, profile, effective configuration/options and exact loaded-content digest; the successful-load epoch is not cross-process identity. Wrong build, profile, configuration and content are exercised as refusals.
  5. Host integrators can find consistent public contract and Nesturbator profile guidance for this complete journey and its limits. Qualification requires identity-bound local macOS arm64 results for both source and relocated installed artifacts; missing, mismatched, failed or wrong-oracle evidence cannot qualify either route.
**Plans**: 4/4 plans complete
**Wave 1**
- [x] 14-01-PLAN.md

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 14-02-PLAN.md

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 14-03-PLAN.md

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 14-04-PLAN.md

### Acceptance boundary

- Qualify only released Nesturbator `v0.1.12` / source `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, generated battery-backed MMC1 content, and local macOS arm64 source plus relocated installed consumers. Process A and B use the exact same LibFuturo/core builds, native format, profile, effective configuration/options and content identity.
- Keep checkpoint capture at R2, A's later selected-save commit of R3 and orderly exit, B's import of R3 before positive guest work, restore to R2, failed pre-rename replacement, and successful explicit R2 commit/readback as separately observable boundaries. The host owns checkpoint/save file I/O and acknowledgment; `guest_generation` remains instance-local.
- Qualify successful checkpoint close and orderly same-build/profile/content restart only. Do not claim crash, abrupt-exit, `fsync`, power-loss or post-rename uncertain-readback recovery; another core, profile, build, platform or architecture; ABI or state-format stability; or a new dependency, revision-ID scheme or save-history format.
- Hosted LibFuturo tests are authorized as needed for this accepted scope and do not broaden its target claim. Preserve the separate blocked v1.3 NES gate. No upstream/sibling-project operations, hardware, release or publication are authorized here.

### Coverage

All eight approved requirements map to Phase 14 exactly once. Success criteria cover restart/import (SNAP-14, SAVE-09), identity and refusals (SNAP-15, SNAP-17), literal continuation and complete battery state (SNAP-16), explicit commit/recovery (SAVE-10), both identity-bound consumer routes (QUAL-03), and consistent contract/profile guidance (DOC-03). No requirement was added, deferred or duplicated.

**Granularity:** Standard (inherited from project configuration); one complete vertical workflow, without separate internal implementation, documentation or qualification phases.

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 14. Battery-Backed Fresh-Process Restore and Save Recovery | 4/4 | Complete    | 2026-11-07 |
