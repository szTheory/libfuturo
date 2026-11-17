# Requirements — Playstead GB/MBC1 Snapshot Readiness

**Status:** Approved by maintainer
**Workstream:** `playstead-integration`
**Milestone:** v1.3
**Scope source:** Maintainer-approved milestone direction and the read-only Playstead comparison summarized in [PRODUCT-ROADMAP.md](../../PRODUCT-ROADMAP.md).

## v1 Requirements

### Profile and snapshot contract

- [x] **PROFILE-01**: A host integrator can query snapshot availability for `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`; snapshot operations accept only the selected DMG MBC1 type `$03`, 32 KiB ROM, 8 KiB battery RAM, no-RTC topology, and report unsupported for other loaded content.
- [x] **SNAP-01**: After each successful load of the selected cartridge, a host can query the exact opaque snapshot extent and capture it into caller-owned storage; sizing and capture do not advance guest execution, and short capacity leaves the complete destination and machine unchanged.
- [x] **SNAP-02**: The public snapshot API restores the selected route only when the LibFuturo build, pinned GabbaBoy source/build, profile/configuration, native state format, content identity and exact bounds match the profile's declared compatibility identity.
- [ ] **SNAP-03**: A valid snapshot captured by a source consumer can be restored by a fresh process using the same qualified build, profile/configuration and exact generated content, then continue to an independent literal checkpoint.
- [x] **SNAP-04**: Malformed, truncated, over-limit, wrong-build, wrong-profile, wrong-configuration, or wrong-content snapshots are rejected before publishing outputs or mutating native state, adapter continuation, guest media, or generation; unsupported operations return `LF_UNSUPPORTED` without mutation.

### Game-save and snapshot separation

- [ ] **SAVE-01**: Restoring a machine snapshot may rewind the cartridge RAM inside the emulated machine, but it does not write or acknowledge a host-managed game-save revision; the host can retain a newer selected save independently.
- [ ] **SAVE-02**: The generated consumer journey captures machine state with media R2, selects and records newer save revision R3, restores the checkpoint in a fresh process after importing R3, and preserves R3 and its acknowledgment until an explicit successful R2 commit is reopened and verified.

### Consumer proof and compatibility

- [ ] **CONS-01**: A source-built public consumer proves the selected generated DMG MBC1 snapshot/save journey, refusal controls, and continuation against independent literal expectations.
- [ ] **CONS-02**: A relocated installed public consumer independently proves the same journey and refusal controls without access to the checkout, build tree, or staging directory; its evidence identifies the exact package, source, fixture and consumer results.
- [x] **COMPAT-01**: Snapshot support remains optional/default-off, and the canonical regression route preserves existing GabbaBoy DMG battery-save behavior, CGB behavior, other qualified core/profile routes, and unsupported declarations.

### Documentation and adoption boundary

- [ ] **DOC-01**: Public guidance documents snapshot ownership, exact compatibility identity, orderly fresh-process limits, and the separation between machine snapshots and durable game-save revisions; it does not claim a stable portable state format or crash/power-loss durability.
- [ ] **ADOPT-01**: The support record identifies this as a LibFuturo SDK capability for one exact GabbaBoy route; it does not claim Playstead cutover, mGBA save/state interoperability, or broad Game Boy compatibility.

## Future requirements

- A Playstead runtime cutover or process-isolated LibFuturo host, after a separate architecture and trust-boundary decision.
- Additional GabbaBoy cartridge topologies, CGB snapshots, cores, platforms, or broader game compatibility.
- A LibFuturo Player Game Boy interface, controller support, Pause/Select, Settings, or library/catalogue features.
- Cross-core or cross-build snapshot migration, a stable shared state format, abrupt-exit/crash/power-loss recovery, and cross-device synchronization.

## Out of scope

- Changes to the Playstead repository, replacement of its managed mGBA runtime, or migration of existing mGBA snapshots.
- Any claim that same-sized mGBA and GabbaBoy battery data is interchangeable; any claim that GabbaBoy snapshots load in mGBA.
- Commercial ROM/BIOS fixtures, hardware qualification, browser/Linux/Windows qualification, hosted CI, release, tag, or publication.
- A general-purpose multi-system player, Playstead library/import/custody UI, or cloud/revision service in LibFuturo.
- Crash isolation or sandboxing; the linked core remains trusted in-process native code.

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| PROFILE-01 | Phase 9 | Complete |
| SNAP-01 | Phase 9 | Complete |
| SNAP-02 | Phase 9 | Complete |
| SNAP-03 | Phase 10 | Pending |
| SNAP-04 | Phase 9 | Complete |
| SAVE-01 | Phase 10 | Pending |
| SAVE-02 | Phase 10 | Pending |
| CONS-01 | Phase 10 | Pending |
| CONS-02 | Phase 11 | Pending |
| COMPAT-01 | Phase 9 | Complete |
| DOC-01 | Phase 11 | Pending |
| ADOPT-01 | Phase 11 | Pending |

**Coverage:** 12/12 requirements map exactly once. Phase 9 requirements are complete for the exact local macOS arm64 source-consumer route documented in [09-QUALIFICATION.md](phases/09-qualified-dmg-mbc1-snapshot-contract/09-QUALIFICATION.md); Phase 10 and 11 requirements remain pending their fresh-process and relocated installed acceptance routes.
