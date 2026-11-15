# Requirements: GabbaBoy CGB MBC5 Battery-Backed Save Persistence

**Defined:** 2026-11-15  
**Milestone:** v1.5  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing, and failure behavior.

Research: [v1.5 synthesis](research/v1.5-cgb-mbc5-battery/SUMMARY.md), [features](research/v1.5-cgb-mbc5-battery/FEATURES.md), and [architecture](research/v1.5-cgb-mbc5-battery/ARCHITECTURE.md).

## v1 Requirements

### Profile and content

- [x] **PROFILE-10**: A public consumer can query `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` and identify the CGB battery-media behavior revision without a public API, struct, or enum change.
- [x] **CONTENT-04**: The CGB profile admits one generated native-CGB MBC5 type `$1B` cartridge with a 32 KiB ROM, 8 KiB battery RAM, and no RTC or rumble; unsupported neighboring topologies and compatibility-mode battery content are rejected before replacing the active guest.

### Battery media

- [x] **MEDIA-05**: For the selected cartridge, `lf_copy_media` returns all 8,192 battery bytes in caller-owned storage with an exact extent, a CGB-specific identity distinct from DMG MBC5, and generation data consistent with the public contract.
- [x] **MEDIA-06**: `lf_import_media` accepts only the selected CGB identity and exact extent before positive guest advancement; invalid identity, extent, capacity, or timing is rejected without changing the guest or caller outputs where the public contract promises preservation.

### Host-owned save and restart

- [x] **SAVE-07**: A source-built public consumer saves guest-written bytes in consumer-owned storage; a fresh process validates and imports the complete record before its first positive guest advance, then observes restored progress and reaches a second independent literal checkpoint.
- [ ] **SAVE-08**: Malformed, truncated, wrong-content, wrong-profile/configuration, wrong-identity, wrong-extent, and wrong-digest records are refused before import while the live guest and prior complete host save remain usable.
- [ ] **SAVE-09**: A controlled pre-rename save replacement failure preserves the previous complete record, which a fresh process can still restore; evidence claims orderly replacement recovery only, not crash or power-loss durability.

### Consumer qualification and compatibility

- [ ] **CONS-06**: Source and relocated installed consumers independently pass the selected CGB MBC5 save/restart journey and refusal controls, with reports bound to exact LibFuturo and GabbaBoy sources, fixture/oracle, install, consumer artifacts, and target; the relocated process cannot access checkout or build paths.
- [ ] **COMPAT-06**: GabbaBoy stays optional/default-off; existing DMG ROM-only, MBC1 and MBC5 saves, CGB ROM-only and compatibility playback, API 7/default-off, and Muhtari API 8 regressions retain established behavior without a public API/ABI or dependency-pin change.
- [ ] **CHECK-02**: The canonical local `scripts/check.sh` route requires current CGB MBC5 source and installed evidence, rejects missing, failed, skipped, or stale results, and retains the existing CI topology unless timing evidence justifies a change.
- [ ] **DOC-06**: The GabbaBoy guide, support record, and fixture provenance describe the exact CGB MBC5 topology, host ownership/import ordering, local qualification evidence, and limitations without implying broader CGB, game-library, hardware, platform, hosted, or durability support.

## Future Requirements

### Additional persistence and cartridge profiles

- **CONTENT-05**: A future selected milestone may qualify another CGB battery cartridge type, geometry, RTC, rumble, or bank behavior with its own exact fixture and consumer evidence.
- **STATE-01**: A future selected milestone may add CGB snapshots or stronger crash/power-loss recovery guarantees with a separately specified state and durability contract.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Generic CGB battery admission or any topology beyond type `$1B`, 32 KiB ROM, and 8 KiB RAM | The selected core and consumer evidence cover only one generated topology. |
| RTC, rumble, MBC2/MBC3, other MBC5 ROM/RAM sizes, additional bank behavior, or CGB compatibility-mode battery saves | These require separate behavior and evidence boundaries. |
| A LibFuturo save-file/filesystem API or a public API/ABI revision | The host owns persistence; the existing caller-buffered media API is sufficient. |
| CGB machine snapshots, crash/power-loss durability, or cross-process locking | These are different state and recovery guarantees. |
| Retail-game compatibility, hardware/perceptual claims, browser, other-platform, hosted qualification, software release, tag, or publication | The selected target is generated-fixture source and relocated-installed evidence on local macOS arm64. |
| Dependency pin, CI job topology, caching, or sharding changes without measured benefit | No new dependency is needed and current timings do not demonstrate a repeatable improvement. |

## Traceability

The roadmapper assigns each v1 requirement to exactly one phase.

| Requirement | Phase | Status |
|-------------|-------|--------|
| PROFILE-10 | Phase 6 | Complete |
| CONTENT-04 | Phase 6 | Complete |
| MEDIA-05 | Phase 6 | Complete |
| MEDIA-06 | Phase 6 | Complete |
| SAVE-07 | Phase 6 | Complete |
| SAVE-08 | Phase 6 | Pending |
| SAVE-09 | Phase 6 | Pending |
| CONS-06 | Phase 6 | Pending |
| COMPAT-06 | Phase 6 | Pending |
| CHECK-02 | Phase 6 | Pending |
| DOC-06 | Phase 6 | Pending |

**Coverage:**
- v1 requirements: 11 total
- Mapped to phases: 11
- Unmapped: 0

---
*Requirements defined: 2026-11-15*
*Last updated: 2026-11-15 after Plan 06-02; SAVE-08 and SAVE-09 remain open for installed-consumer qualification.*
