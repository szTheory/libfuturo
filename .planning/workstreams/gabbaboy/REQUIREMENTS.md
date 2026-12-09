# Requirements: GabbaBoy CGB MBC1 Battery-Backed Save Persistence

**Defined:** 2026-11-18  
**Milestone:** v1.6  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing, and failure behavior.

Research: [v1.6 CGB MBC1 research summary](research/v1.6-cgb-mbc1-battery/SUMMARY.md); decision context: [v1.6 milestone context](milestones/v1.6-MILESTONE-CONTEXT.md).

## v1 Requirements

### Profile and content

- [x] **PROFILE-11**: A public consumer can query `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` and identify CGB behavior revision 3, including the newly qualified MBC1 battery behavior, without a public API, struct, or enum change.
- [x] **CONTENT-05**: The CGB profile admits one generated native-CGB MBC1 type `$03` cartridge with `$143=$80`, `$147=$03`, `$148=$00`, and `$149=$02` (32 KiB ROM and 8 KiB battery RAM), no RTC or rumble; unsupported neighboring tuples and compatibility-mode battery content are rejected before replacing the active guest.

### Battery media

- [x] **MEDIA-07**: For the selected cartridge, `lf_copy_media` returns all 8,192 battery bytes in caller-owned storage with exact extent, generation semantics consistent with the public contract, and identity `gabbaboy-cgb-mbc1-battery-v1`, distinct from DMG MBC1 and CGB MBC5.
- [x] **MEDIA-08**: `lf_import_media` accepts only the selected CGB MBC1 identity and exact extent before positive guest advancement; invalid identity, extent, capacity, or timing is rejected without changing guest state or caller outputs where the public contract promises preservation.

### Host-owned save and restart

- [x] **SAVE-10**: A source-built public consumer saves guest-written battery bytes in consumer-owned storage; a fresh process validates and imports the complete record before its first positive guest advance, observes restored progress, and reaches a second independently specified literal checkpoint.
- [x] **SAVE-11**: Malformed, truncated, wrong-content, wrong-profile/configuration, wrong-identity, wrong-extent, and wrong-digest records are refused before import while the live guest and prior complete host save remain usable. Focused source and relocated installed CGB MBC1 cases passed.
- [x] **SAVE-12**: A controlled pre-rename save replacement failure preserves the previous complete record, which a fresh process can still restore; evidence claims orderly replacement recovery only, not crash or power-loss durability. Focused source and relocated installed CGB MBC1 recovery cases passed.

### Consumer qualification and compatibility

- [x] **CONS-07**: Source and relocated installed consumers independently pass the selected CGB MBC1 save/restart journey and refusal controls, with reports bound to exact LibFuturo and GabbaBoy sources, fixture/oracle, installation, consumer artifacts, and target; the relocated process cannot access checkout or build paths. The focused installed report records all eight cases and child denial of checkout, build, and original staging reads.
- [x] **COMPAT-07**: GabbaBoy stays optional/default-off; existing DMG ROM-only, MBC1, and MBC5 routes, CGB ROM-only, CGB MBC5, and compatibility playback, API 7/default-off, and Muhtari API 8 regressions retain established behavior without a public API/ABI or dependency-pin change. Final canonical CTest passed 90/90; the sequential API 8 source/installed CTests passed 17/17 and 7/7.
- [x] **CHECK-03**: The canonical local `scripts/check.sh` route requires current CGB MBC1 source and installed evidence, rejects missing, failed, skipped, or stale results, and retains existing CI topology unless timing evidence justifies a change. Final validation accepted 103/103 required rows; the installed report binds all eight MBC1 marker summaries and its artifacts to the current source.
- [x] **DOC-07**: The CGB guide, support record, and fixture provenance describe the exact native-CGB MBC1 topology, identity, host ownership/import ordering, local qualification evidence, and limits without implying broader CGB, game-library, hardware, platform, hosted, Playstead, or durability support. The documentation contract passes, and the support record links the final bounded qualification record.

## Future Requirements

- **CONTENT-06**: Another CGB battery type, geometry, RTC, rumble, or bank behavior may be selected later with its own exact fixture and consumer evidence.
- **STATE-02**: CGB snapshots or stronger crash/power-loss recovery may be selected later with a separate state and durability contract.

## Out of Scope

| Feature | Reason |
|---|---|
| Generic CGB battery admission or any tuple beyond native-CGB type `$03`, 32 KiB ROM, and 8 KiB RAM | The selected fixture and consumer evidence establish one software route only. |
| CGB MBC1M, alternate MBC1 bank/ROM/RAM geometries, MBC2/MBC3/MBC5 expansion, RTC, rumble, or CGB compatibility-mode battery saves | These have distinct behavior and evidence boundaries. |
| Public API/ABI changes, a LibFuturo save-file API, dependency pin changes, or new production dependencies | The existing caller-buffered media API and host-owned save envelope are sufficient for this scope. |
| CGB machine snapshots, crash/power-loss durability, cross-process locking, or portable save formats | These are separate state and recovery guarantees. |
| Retail-game compatibility, physical hardware accuracy, browser/other-platform qualification, hosted CI, Playstead interoperability, software release, tag, or publication | This milestone qualifies generated-fixture software behavior through local macOS arm64 consumers only. |

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| PROFILE-11 | Phase 7 | Complete |
| CONTENT-05 | Phase 7 | Complete |
| MEDIA-07 | Phase 7 | Complete |
| MEDIA-08 | Phase 7 | Complete |
| SAVE-10 | Phase 7 | Complete |
| SAVE-11 | Phase 7 | Complete (source and installed consumers) |
| SAVE-12 | Phase 7 | Complete (source and installed consumers) |
| CONS-07 | Phase 7 | Complete (focused installed route) |
| COMPAT-07 | Phase 7 | Complete (local canonical regressions and sequential API 8 passed) |
| CHECK-03 | Phase 7 | Complete (current paired reports and 103/103 required results passed) |
| DOC-07 | Phase 7 | Complete (documentation contract passed; scope and qualification are linked accurately) |

---
*Requirements defined: 2026-11-18.*
