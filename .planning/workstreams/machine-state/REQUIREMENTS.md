# Requirements: libfuturo v1.4 Machine-State Contract Proof

**Defined:** 2026-11-04  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

**Scope boundary:** One exact existing Nesturbator pin (`2338608ab184f040620a30d17756f5e06a42d4e3`), profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, and the project-generated battery-free NROM fixture. The first proof captures and restores state within one process and one live instance.

## v1 Requirements

### Snapshot capability

- [x] **SNAP-01**: A host can query snapshot capability before use; the selected Nesturbator profile reports support for this milestone's accepted scope, while profiles without qualified support remain unsupported.

### Capture and restore

- [x] **SNAP-02**: A host can determine the bounded storage required and capture a machine snapshot at a defined API-call boundary into caller-owned storage without advancing guest execution.

- [x] **SNAP-03**: A host can restore a valid captured snapshot into the same live instance; replaying the same input and work sequence reproduces the independent literal frame/tick progress and video/audio outputs.

### Identity, failure, and compatibility

- [x] **SNAP-04**: A snapshot is bound to the selected profile/configuration, exact core build and state format, and loaded content; malformed, truncated, or mismatched snapshots are rejected before mutation, leaving the active machine unchanged.

- [x] **SNAP-05**: The public contract describes the accepted snapshot identity and same-process compatibility limits, and distinguishes machine state from battery-backed media and host-managed durable storage.

## Future Requirements

Acknowledged but not included in this milestone.

- Durable snapshot files and restore after process restart.
- Snapshot behavior for battery-backed content and its effect on host save generations.
- Cross-build, cross-version, cross-core, or cross-platform snapshot portability.
- Additional profiles/cores, rewind, rollback, replay, and netplay.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Nesturbator candidate package or reported commit | v1.4 uses the existing exact pin and does not alter or qualify the blocked v1.3 release candidate. |
| Hosted CI, upstream CI dispatch, or upstream code changes | The accepted proof is local and project-owned; existing CI limits and upstream workflow boundaries remain unchanged. |
| Stable API/ABI or software release | The public interface remains experimental; this milestone does not authorize publication. |
| Battery-backed snapshot restore | The first proof uses a battery-free fixture; interaction with persistent media and save-generation changes needs separate acceptance. |
| Durable files, process-restart recovery, or crash/power-loss safety | The selected outcome is in-process capture/restore, not host persistence. |

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| SNAP-01 | Phase 11 | Complete |
| SNAP-02 | Phase 11 | Complete |
| SNAP-03 | Phase 11 | Complete |
| SNAP-04 | Phase 11 | Complete |
| SNAP-05 | Phase 11 | Complete |

**Coverage:**
- v1 requirements: 5 total
- Mapped to phases: 5
- Unmapped: 0

---
*Requirements defined: 2026-11-04*
*Last updated: 2026-11-05 after Phase 11 verification*
