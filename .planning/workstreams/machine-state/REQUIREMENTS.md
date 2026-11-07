# Requirements: libfuturo v1.7 Battery-Backed Fresh-Process Restore and Save Recovery

**Defined:** 2026-11-07
**Status:** Approved; phase roadmap awaiting maintainer approval
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## Scope Boundary

This milestone combines the battery-backed snapshot/save behavior proven in v1.5 with the orderly same-build fresh-process restore proven in v1.6. It qualifies one exact Nesturbator route: released `v0.1.12` / source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, effective configuration `nesturbator-default`, generated battery-backed MMC1 content, and local macOS arm64 source plus relocated installed LibFuturo consumers.

Process A captures a checkpoint while battery media is R2, then advances and commits newer host-selected media R3, closes the checkpoint successfully, and exits orderly. Process B creates a fresh instance with the same exact identity, validates and imports selected save R3 before any positive guest advance, then restores the checkpoint to guest media R2. The host file and acknowledgment remain R3 until an explicit successful host commit selects the restored R2 payload after reopen and readback.

This is a maintainer-selected compatibility question; no independent adopter has been named. Hosted LibFuturo runs are authorized as needed for this accepted scope, but do not broaden the qualification target. The v1.3 NES release gate remains separate and unchanged.

## v1 Requirements

### Fresh-process battery-backed snapshot

- [ ] **SNAP-14**: A host can capture battery-backed machine state in Process A, successfully write and close a host-managed checkpoint, exit orderly, then reopen and restore it in a fresh Process B instance using the exact same LibFuturo/core build, native format, profile, effective configuration/options, and loaded-content identity.
- [ ] **SNAP-15**: A cross-process checkpoint is accepted only when its stable identity matches the envelope version, exact LibFuturo/core builds, native state format, profile, effective configuration/options, and exact loaded-content digest; the per-instance successful-load epoch is not used as cross-process identity. A mismatch is rejected before receiver mutation.
- [ ] **SNAP-16**: A valid restore in Process B restores both machine continuation and the captured battery bytes. Source and relocated installed consumers compare the independent literal frame, tick, video and audio expectations and the complete expected battery span; any generation check is relative only to Process B's own pre-restore value and follows the exact profile rule.

### Host save custody across restart

- [ ] **SAVE-09**: When Process A captures snapshot S2 with battery media R2 and later commits a distinct newer host-selected payload R3, Process B can validate and import R3 after content load and before positive guest work, then restore S2 to R2 while leaving the host-selected save file and acknowledgment exactly at R3 until an explicit host commit.
- [ ] **SAVE-10**: A controlled pre-rename staging-write failure while committing restored media leaves the selected R3 file and host acknowledgment unchanged. A later successful commit of R2 is reopened and verified by exact identity, extent and payload before the host acknowledgment advances. Distinct payload bytes represent distinct revisions; revision IDs and save history are not required.

### Refusal, qualification and contract

- [ ] **SNAP-17**: Process B refuses malformed, truncated, corrupt, wrong-build/profile/configuration or wrong-content checkpoint data before mutation. Each refusal preserves independent continuation, the complete active battery span, Process B's generation value, and the exact host-selected save bytes and acknowledgment.
- [ ] **QUAL-03**: Source and relocated installed LibFuturo consumers both prove the accepted A/B battery-backed workflow against the exact Nesturbator pin/profile/configuration, generated fixture and identity-bound local macOS arm64 artifacts. Missing, mismatched, failed, or wrong-oracle evidence does not qualify.
- [ ] **DOC-03**: The public contract and Nesturbator profile explain battery-backed fresh-process restore, host-owned checkpoint/save files, import-before-advance, per-instance guest generation versus host-selected payload/acknowledgment, and the exact orderly-restart and compatibility limits consistently.

## Future Requirements

Acknowledged, but not included in this milestone.

- Recovery after crash, abrupt termination, power loss, or a failed/uncertain readback after rename; broader storage journaling or startup reconciliation.
- Restore across different LibFuturo/core builds, native state formats, core versions, profiles, configurations, content identities, platforms, or architectures.
- Another core/profile, including Muhtari API 8; Playstead adoption; browser or hardware qualification.
- Host revision-ID/history formats, multi-writer coordination, or cross-profile save compatibility.
- Stable API/ABI or portable snapshot-format policy.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Crash, abrupt-exit, `fsync`, or power-loss durability | This milestone qualifies successful checkpoint close followed by orderly process exit and reopen only. |
| Post-rename uncertain-readback recovery | Existing evidence covers the pre-rename failure boundary; the selected route must not claim broader rollback. |
| Other cores, builds, profiles, formats, targets or platforms | One exact route is enough to establish the cross-process battery-backed behavior without generalizing compatibility. |
| v1.3 NES gameplay release-gate work | Its separate release-bound package/profile/scenario and installed-gameplay gate remains blocked and unchanged. |
| Upstream/sibling repository changes or runs, hardware, release or publication | These actions are outside this LibFuturo workstream authorization. |
| New API/ABI, revision-ID scheme, snapshot format freeze, or dependency | Existing public operations and host-owned payload identities are sufficient unless implementation evidence demonstrates otherwise. |

## Traceability

All eight approved requirements map to the proposed Phase 14. Implementation remains pending; the roadmap awaits maintainer approval.

| Requirement | Phase | Status |
|-------------|-------|--------|
| SNAP-14 | Phase 14 | Pending |
| SNAP-15 | Phase 14 | Pending |
| SNAP-16 | Phase 14 | Pending |
| SAVE-09 | Phase 14 | Pending |
| SAVE-10 | Phase 14 | Pending |
| SNAP-17 | Phase 14 | Pending |
| QUAL-03 | Phase 14 | Pending |
| DOC-03 | Phase 14 | Pending |

**Coverage:** 8/8 requirements mapped exactly once; no orphaned or duplicated requirements.
*Requirements drafted: 2026-11-07*
