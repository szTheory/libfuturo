# Requirements: libfuturo v1.5 Battery-Backed Snapshot and Save Recovery

**Defined:** 2026-11-05  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## Scope Boundary

This milestone extends the v1.4 in-process snapshot proof to one exact released Nesturbator identity: release `v0.1.12`, source commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, effective configuration `nesturbator-default`, and a project-generated battery-backed MMC1 fixture. Qualification is local macOS arm64 through source and relocated installed LibFuturo consumers. Restore remains limited to the same process, live instance, and successful-load session.

The v0.1.12 release identity is separate from the blocked v1.3 released-gameplay package/profile/scenario gate. This milestone neither satisfies nor changes that gate.

## v1 Requirements

### Battery-backed snapshots

- [x] **SNAP-06**: A LibFuturo consumer can discover snapshot support and capture or restore the selected released Nesturbator profile with battery-backed MMC1 content, within the same process, live instance, and successful-load session.
- [x] **SNAP-07**: After a successful restore, the guest's battery RAM and machine state match the captured state, and fixed replay produces the independent literal progress, video, and audio expectations.
- [x] **SNAP-08**: A malformed, truncated, or incompatible battery-backed snapshot is refused before mutation; the active machine, battery media, and host's last acknowledged save revision remain unchanged.

### Battery media and durable save recovery

- [x] **SAVE-07**: When snapshot restore changes battery RAM, a LibFuturo consumer can observe the changed media generation and copy the restored battery bytes through the public media API.
- [x] **SAVE-08**: A host can commit restored battery bytes as a distinct durable save revision, while the previously acknowledged revision remains recoverable through restore and a failed replacement commit; after successful commit, the restored bytes are recoverable as the selected revision.

### Qualification and contract

- [x] **QUAL-01**: Source and relocated installed LibFuturo consumers prove the accepted behavior against release `v0.1.12` / commit `2338608ab184f040620a30d17756f5e06a42d4e3`, profile `nesturbator-ntsc-v1`, configuration `nesturbator-default`, the generated battery-backed fixture, and identity-bound local macOS arm64 artifacts; mismatched identities and missing or failed required evidence do not qualify.
- [x] **DOC-01**: The public contract and Nesturbator profile state the battery-backed restore and media-generation effects, host save-revision obligations, and same-process/same-instance/same-session limit consistently.

## Future Requirements

Acknowledged, but not included in this milestone.

- Restore after process restart or into a different instance, even when using the same core build.
- A Muhtari API 8 LibFuturo profile and consumer qualification against its exact released pin.
- Cross-build, cross-version, cross-core, cross-platform, browser, or hardware snapshot portability.
- Broader persistent-media layouts, user-provided content qualification, rewind, rollback, replay, or netplay.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Process-restart, cross-instance, or durable snapshot-file restore | This milestone resolves battery media effects within v1.4's same-process, same-instance, successful-load-session boundary. |
| Battery-backed snapshots outside the exact generated MMC1 profile route | A single fixture and profile do not qualify other battery layouts or cores. |
| v1.3 NES gameplay package/profile/scenario qualification | Its separate release-bound receipt and CI gate remains blocked; v0.1.12 is not a substitute for that gate. |
| Muhtari API 8 qualification | Released core-side state APIs are context only until an exact LibFuturo profile and consumer proof are selected and built. |
| Hosted CI, upstream CI dispatch or code changes, sibling-repository changes or runs, hardware, publication, or software release | None is authorized by this milestone. The hosted allowance and existing external stops remain unchanged. |
| Common API, ABI, or snapshot-format freeze | No measured adapter friction establishes the need for a cross-core freeze. |

## Traceability

Each requirement is assigned to exactly one phase. All seven requirements form one complete snapshot-to-save recovery workflow in Phase 12.

| Requirement | Phase | Status |
|-------------|-------|--------|
| SNAP-06 | Phase 12 | Complete |
| SNAP-07 | Phase 12 | Complete |
| SNAP-08 | Phase 12 | Complete |
| SAVE-07 | Phase 12 | Complete |
| SAVE-08 | Phase 12 | Complete |
| QUAL-01 | Phase 12 | Complete |
| DOC-01 | Phase 12 | Complete |

**Coverage:**
- v1 requirements: 7 total
- Mapped to phases: 7
- Unmapped: 0

---
*Requirements defined: 2026-11-05*
*Last updated: 2026-11-05 after roadmap creation*
