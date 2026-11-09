# Requirements: libfuturo v1.8 Muhtari API 8 Battery-Backed Fresh-Process Snapshot Proof

**Defined:** 2026-11-08
**Status:** Approved scope; mapped to Phase 15; implementation not started
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## Scope Boundary

This milestone extends the machine-state proof to one contrasting released core API: Muhtari v0.11.1, source commit `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8, ABI 1, behavior revision 6, and native state format 1. It adds a separately identified opt-in profile `muhtari-ntsc-v2` while preserving the API 7 `muhtari-ntsc-v1` profile and the SDK's default-off Muhtari dependency behavior.

Qualification uses one project-generated battery-backed HSC/SaveKey A78 fixture and local macOS arm64. Distinct source and relocated installed LibFuturo consumers prove the complete orderly A/B route. Process A captures machine state with battery payload R2, later commits host-selected save R3, successfully closes the checkpoint, and exits orderly. Fresh Process B reopens and validates the checkpoint, loads the exact matching profile/configuration/content/build, imports R3 before positive guest work, and restores the captured machine state. The host-selected save and acknowledgment stay at R3 until an explicit successful commit is reopened and verified.

This is a maintainer-selected compatibility proof; it does not establish independent adopter demand or change the separate v1.3 NES gate. Host file I/O and durable acknowledgments remain host-owned. The proof does not claim crash, abrupt-exit, `fsync`, power-loss, or post-rename uncertain-readback recovery.

## v1 Requirements

### API 8 profile and package identity

- [x] **PROFILE-01**: A host can explicitly opt into the separately identified `muhtari-ntsc-v2` profile pinned to Muhtari v0.11.1/source `d58f125297c4d63a7a8108112a5eafff6f53a76a`; it reports API 8, ABI 1, behavior revision 6, and state format 1, while the existing API 7 `muhtari-ntsc-v1` profile and default-off base installation retain their prior behavior and identity.

### Snapshot capability and identity

- [x] **SNAP-18**: A host can query truthful snapshot capability and exact bounded state size for the qualified API 8 profile/configuration, then capture caller-owned snapshot bytes through the public `lf_*` API without advancing guest execution; other profiles remain unsupported unless separately qualified.
- [x] **SNAP-19**: A cross-process checkpoint is accepted only when its envelope matches the exact LibFuturo and Muhtari builds, API/ABI/behavior/state-format versions, profile, effective configuration/options, loaded-content digest, and declared extents. The LibFuturo envelope is checked before native restore; a per-instance generation or load epoch is not cross-process identity.

### Battery-backed fresh-process restore

- [x] **SNAP-20**: Through both public consumer routes, Process A can capture machine state at battery payload R2, later commit a distinct host-selected payload R3, successfully close the host-managed checkpoint, and exit orderly; a fresh Process B reopens the checkpoint, loads the exact matching profile/configuration/content/build, validates and imports R3 before positive guest work, and restores the captured machine state.
- [x] **SNAP-21**: Successful Process B restore reproduces independent literal frame, video, audio, and full battery-span expectations for the selected fixture. Any media-generation check is relative only to Process B's own pre-restore value and follows the qualified profile rule; no source tick count is claimed when Muhtari does not expose one.
- [x] **SNAP-22**: Process B refuses malformed, truncated, corrupt, wrong-build/profile/configuration, wrong-content, and invalid native-state checkpoints before receiver mutation. Each refusal preserves independent continuation, the complete active battery span, Process B's generation value, and the exact host-selected R3 bytes and acknowledgment.

### Host save custody, qualification and contract

- [x] **SAVE-11**: The host-selected R3 file and acknowledgment remain unchanged through snapshot restore and a controlled pre-rename commit failure. A later explicit commit of restored media advances acknowledgment only after exact identity, extent, and payload are reopened and verified.
- [x] **QUAL-04**: Source and relocated installed public consumers independently prove the complete API 8 A/B route on local macOS arm64, each bound to its actual core/package, executable, fixture, checkpoint, and report identities. Missing, mismatched, failed, or wrong-oracle evidence cannot qualify the route.
- [x] **DOC-04**: The public contract and Muhtari profile describe the API 8 profile identity, snapshot and battery behavior, host-owned checkpoint/save boundary, restore refusal behavior, and orderly-restart-only evidence limits consistently.

## Future Requirements

Acknowledged, but not included in this milestone.

- Abrupt-process-exit, crash, `fsync`, power-loss, startup reconciliation, or uncertain post-rename save/checkpoint recovery.
- Restore across LibFuturo or Muhtari builds, state formats, profile/configuration identities, cores, platforms, or architectures.
- Qualification of additional Muhtari configurations, A78 boards/devices, cores, regions, hardware, browser consumers, or Playstead.
- Stable API/ABI or portable snapshot-format policy; rewind, rollback, netplay, or host-provided snapshot-file APIs.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Crash, abrupt-exit, `fsync`, or power-loss durability | This route proves successful checkpoint close, orderly exit, and fresh-process reopen only. |
| Post-rename uncertain-readback recovery | The accepted host-save behavior covers the established pre-rename failure and successful reopen/readback path. |
| Cross-build, cross-version, cross-core, or cross-platform restore | API 8 is qualified only for one exact released profile/build and local macOS arm64 consumers. |
| General Muhtari/A78 snapshot support | One generated battery-backed configuration does not qualify other cartridge, device, BIOS, or media layouts. |
| Stable ABI or native state-format promise | Exact build and format matching is required; this milestone does not freeze compatibility policy. |
| LibFuturo-owned checkpoint or save-file I/O | Hosts retain ownership of file operations, replacement, recovery, and durable acknowledgment. |
| Separate v1.3 NES gameplay gate, hardware/browser qualification, release, or publication | These outcomes have independent prerequisites and are not satisfied by this machine-state proof. |

## Traceability

All approved v1.8 requirements belong to the complete vertical Phase 15 workflow.

| Requirement | Phase | Status |
|-------------|-------|--------|
| PROFILE-01 | Phase 15 | Complete |
| SNAP-18 | Phase 15 | Complete |
| SNAP-19 | Phase 15 | Complete |
| SNAP-20 | Phase 15 | Complete |
| SNAP-21 | Phase 15 | Complete |
| SNAP-22 | Phase 15 | Complete |
| SAVE-11 | Phase 15 | Complete |
| QUAL-04 | Phase 15 | Complete |
| DOC-04 | Phase 15 | Complete |

**Coverage:** 9 v1 requirements; 9 mapped exactly once; 0 unmapped.

---
*Requirements defined: 2026-11-08*
*Last updated: 2026-11-08 after v1.8 roadmap mapping*
