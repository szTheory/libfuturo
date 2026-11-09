# Roadmap: libfuturo

## Milestones

- ✅ **v1.4 In-Process Machine-State Contract Proof** — Phase 11 (completed 2026-11-05; [archive](milestones/v1.4-ROADMAP.md))
- ✅ **v1.5 Battery-Backed Snapshot and Save Recovery** — Phase 12 (completed 2026-11-05; [archive](milestones/v1.5-ROADMAP.md))
- ✅ **v1.6 Battery-Free Fresh-Process Snapshot Restore** — Phases 13 and 13.1 (completed 2026-11-07; [archive](milestones/v1.6-ROADMAP.md))
- ✅ **v1.7 Battery-Backed Fresh-Process Restore and Save Recovery** — Phase 14 (completed 2026-11-07; [archive](milestones/v1.7-ROADMAP.md))
- 🚧 **v1.8** Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof

## 🚧 v1.8 — Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof

**Goal:** Prove the complete battery-backed, orderly fresh-process snapshot route for one exact Muhtari API 8 profile through source and relocated installed LibFuturo consumers on local macOS arm64.

**Scope:** Muhtari v0.11.1 / source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8, ABI 1, behavior revision 6, native state format 1, opt-in `muhtari-ntsc-v2`, and one project-generated battery-backed HSC/SaveKey A78 fixture. Preserve API 7 `muhtari-ntsc-v1` and default-off dependency behavior. The [approved requirements](REQUIREMENTS.md) govern acceptance; the [v1.8 research summary](milestones/v1.8-research/SUMMARY.md) supplies implementation context. Granularity is standard (inherited project setting); phase IDs remain sequential.

**Limits:** Host-owned save/checkpoint I/O and acknowledgment; successful checkpoint close, orderly exit, and fresh-process reopen only. No crash, abrupt-exit, `fsync`, power-loss, or post-rename uncertain-readback recovery claim. No hosted CI, hardware, browser/other-target qualification, release, publication, sibling-project actions, or change to the separate blocked v1.3 NES gate is added by this roadmap.

### Phases

<details>
<summary>✅ v1.4 In-Process Machine-State Contract Proof (Phase 11) — COMPLETE 2026-11-05</summary>

- [x] Phase 11: In-Process Snapshot Capture and Restore (4/4 plans) — completed 2026-11-05

</details>

<details>
<summary>✅ v1.5 Battery-Backed Snapshot and Save Recovery (Phase 12) — COMPLETE 2026-11-05</summary>

- [x] Phase 12: Battery-Backed Snapshot and Save Recovery (4/4 plans) — completed 2026-11-05

</details>

<details>
<summary>✅ v1.6 Battery-Free Fresh-Process Snapshot Restore (Phases 13 and 13.1) — COMPLETE 2026-11-07</summary>

- [x] Phase 13: Battery-Free Fresh-Process Snapshot Restore (5/5 plans) — completed 2026-11-06
- [x] Phase 13.1: Close v1.6 audit gaps: fresh-process snapshot contract and capability checks (1/1 plan) — completed 2026-11-07

</details>

<details>
<summary>✅ v1.7 Battery-Backed Fresh-Process Restore and Save Recovery (Phase 14) — COMPLETE 2026-11-07</summary>

- [x] Phase 14: Battery-Backed Fresh-Process Restore and Save Recovery (4/4 plans) — completed 2026-11-07

</details>

- [x] **Phase 15: Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof** — Qualify one exact API 8 profile and the complete A/B snapshot, save-custody, refusal, and installed-consumer workflow. (completed 2026-11-08)

### Phase Details

### Phase 15: Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof

**Goal**: A host can restore one exact Muhtari API 8 battery-backed machine snapshot after an orderly process restart, preserving its selected durable save until an explicit verified commit, with independent source and relocated installed consumer evidence on local macOS arm64.
**Depends on**: Phase 14 (completed and archived); no dependency on or change to the separate v1.3 NES gate.
**Requirements**: PROFILE-01, SNAP-18, SNAP-19, SNAP-20, SNAP-21, SNAP-22, SAVE-11, QUAL-04, DOC-04
**Success Criteria** (what must be TRUE):
  1. A host explicitly selects `muhtari-ntsc-v2` pinned to Muhtari v0.11.1/source `d58f125297c4d63a7a8108112a5eafff6f53a76a` and observes API 8, ABI 1, behavior revision 6, and native state format 1. Through public `lf_*` calls it queries truthful capability and exact bounded state size and captures caller-owned bytes without guest advance; API 7 `muhtari-ntsc-v1`, default-off base installation, and unsupported profiles retain their prior behavior and identity.
  2. Through both source and relocated installed consumers, Process A captures machine state with battery R2, later commits host-selected R3, successfully closes its checkpoint, and exits orderly. Fresh Process B independently reopens the checkpoint, matches exact LibFuturo/Muhtari builds, versions, profile, effective configuration/options, loaded-content digest, and extents before native restore, imports verified R3 before positive guest work, and restores R2 with independent literal frame/video/audio/full-battery-span continuation. Generation checks use only B's own pre-restore value and the profile rule; no unavailable Muhtari tick count or cross-process load-epoch identity is claimed.
  3. Process B refuses malformed, truncated, corrupt, wrong-build/profile/configuration/content, invalid-extent, and invalid native-state checkpoints before receiver mutation. Immediately after each refusal, independent continuation, the complete active battery span, B's generation, and exact host-selected R3 bytes and acknowledgment remain preserved.
  4. Snapshot restore and a controlled pre-rename save-commit failure leave the selected R3 file and acknowledgment unchanged. Only a later explicit successful host commit of restored media advances acknowledgment, after exact identity, extent, and payload are reopened and verified; LibFuturo does not take over host file I/O or durable-save policy.
  5. An integrator can inspect distinct successful source and relocated installed public-consumer results bound to each route's actual core/package, executable, fixture, checkpoint, and report identities; missing, mismatched, failed, or wrong-oracle evidence cannot qualify either route. The public contract and Muhtari profile consistently describe the API 8 identity, snapshot/battery behavior, host custody, refusal preservation, and selected local macOS arm64/orderly-restart-only limits.
**Plans**: 5/5 plans complete

Plans:
- [x] 15-01-PLAN.md — Explicit API 8 public profile and independent package identity
- [x] 15-02-PLAN.md — Generated HSC/SaveKey oracle and qualified public snapshot behavior
- [x] 15-03-PLAN.md — Source fresh-process save custody, refusal preservation and controls
- [x] 15-04-PLAN.md — Shared relocated installed proof and fail-closed route evidence
- [x] 15-05-PLAN.md — Public contract, API coverage and final local verification

### Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 15. Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof | 5/5 | Complete    | 2026-11-08 |

**Coverage:** All 9 v1.8 requirements map exactly once to Phase 15; no orphaned requirements. Historical milestones remain archived and are not requalified by this plan.
