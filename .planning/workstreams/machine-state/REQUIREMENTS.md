# Requirements: libfuturo v1.6 Battery-Free Fresh-Process Snapshot Restore

**Defined:** 2026-11-06  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## Scope Boundary

This milestone extends the existing same-process snapshot route to one orderly process restart, using battery-free content and the exact Nesturbator route already qualified by v1.4 and v1.5: release `v0.1.12` / source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, effective configuration `nesturbator-default`, and a project-generated battery-free fixture. Evidence is local macOS arm64 through both a source consumer and a relocated installed LibFuturo consumer.

Process A captures caller-owned snapshot bytes and writes them to a host-managed checkpoint. The host successfully closes the checkpoint, orderly shuts down Process A, starts Process B, reopens and checks the checkpoint, creates a fresh LibFuturo instance, loads the exact same content/configuration with the exact same LibFuturo/core build, then restores. Snapshot identity binds the envelope version, LibFuturo and core build identities, native state format, profile, effective configuration/options, and exact loaded-content digest. The per-instance successful-load epoch is not stable identity.

The host owns checkpoint file I/O and storage policy. This scope qualifies the recorded orderly close/reopen path only; it is not a crash or power-loss durability claim.

## v1 Requirements

### Orderly fresh-process restore

- [ ] **SNAP-09**: A host can write captured battery-free snapshot bytes to a host-managed checkpoint, successfully close it, orderly stop Process A, then start Process B, reopen and verify the checkpoint bytes, load the exact same content/configuration using the exact same LibFuturo/core build, and restore into a fresh instance.
- [x] **SNAP-10**: A fresh-process snapshot restore is accepted only when its identity matches the snapshot-envelope version, exact LibFuturo and core builds, native state format, profile, effective configuration/options, and exact loaded-content digest; the per-instance successful-load epoch is not used as stable identity.

### Identity refusal and receiver preservation

- [x] **SNAP-11**: The receiver refuses a snapshot with a wrong build or profile/configuration identity, or a digest for different content of the same byte length, before mutating the receiver; the receiver's independent literal continuation remains unchanged after each refusal.
- [x] **SNAP-12**: The receiver refuses corrupt and truncated checkpoint data before mutation, and independent continuation proves that each refused restore preserves the receiver state.

### Independent continuation and qualification

- [x] **SNAP-13**: After a valid restore, replaying the fixed input/work sequence in Process B matches independent literal frame, tick, video, and audio expectations; expected values do not come from the restore run itself.
- [ ] **QUAL-02**: Source and relocated installed consumers each prove Process A checkpoint write/close/orderly shutdown and Process B reopen/fresh-instance restore, with identity-bound evidence for the exact LibFuturo/core build, Nesturbator `v0.1.12` / `2338608ab184f040620a30d17756f5e06a42d4e3` pin, `nesturbator-ntsc-v1` profile, `nesturbator-default` configuration, generated battery-free content, and local macOS arm64 artifacts. Both routes include wrong-build/profile, different same-length content, corrupt/truncated input, literal continuation, and refusal-preserves-receiver controls; missing, mismatched, or failed required evidence does not qualify.
- [ ] **DOC-02**: The public snapshot contract and Nesturbator profile describe the stable identity fields, disregard of the per-instance load epoch for cross-process identity, host-owned file I/O, the orderly-restart boundary, and the evidence limits consistently.

## Future Requirements

Acknowledged, but not included in this milestone.

- Battery-backed snapshot restore across processes, including host save-revision recovery across restart.
- Restore across different LibFuturo/core builds, native state formats, core versions, profiles, configurations, platforms, or architectures.
- Qualification of another core/profile, including Muhtari API 8, or Playstead adoption.
- Crash/power-loss recovery, broader storage durability policy, rewind, rollback, replay, or netplay.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Crash, abrupt termination, or power-loss durability | Only a successful host checkpoint write/close followed by orderly process shutdown/start and reopen is qualified. |
| Battery-backed fresh-process restore | v1.5 qualifies battery-backed restore and save recovery only in the same process, instance, and successful-load session. |
| Cross-build/core/platform portability | This milestone requires the exact same LibFuturo/core build and qualified Nesturbator profile/configuration across both processes. |
| v1.3 NES release-gate work | The release-bound package/profile/scenario gate remains a separate blocked Immediate item. |
| Hosted CI, sibling-repository changes or runs, hardware, release, or publication | These existing stops and the spent hosted allowance remain unchanged. |
| Shared ABI, signature, or state-format standardization | No shared-format objective is needed to qualify this exact adapter route. |
| Playstead adoption or Muhtari API 8 qualification | No named adopter need is established for either outcome; Muhtari API 8 remains a Mid product-roadmap item. |

## Traceability

Each requirement is assigned to exactly one phase. Phase 13 established the orderly fresh-process restore workflow; Phase 13.1 closes the audit findings for capability discovery and public-header wording.

| Requirement | Phase | Status |
|-------------|-------|--------|
| SNAP-09 | Phase 13.1 | In Progress — capability gate pending |
| SNAP-10 | Phase 13 | Complete |
| SNAP-11 | Phase 13 | Complete |
| SNAP-12 | Phase 13 | Complete |
| SNAP-13 | Phase 13 | Complete |
| QUAL-02 | Phase 13.1 | In Progress — capability gate pending |
| DOC-02 | Phase 13.1 | In Progress — header wording pending |

**Coverage:**
- v1 requirements: 7 total
- Mapped to phases: 7
- Unmapped: 0

---
*Requirements defined: 2026-11-06*
*Last updated: 2026-11-06 after v1.6 Phase 13 roadmap creation*
