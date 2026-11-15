# Requirements: GabbaBoy DMG MBC5 Battery-Backed Save Persistence

**Defined:** 2026-11-14  
**Workstream:** `gabbaboy`  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing, and failure behavior.

## v1 Requirements

Requirements for milestone v1.3. Each maps to one roadmap phase.

### Profile and content

- [x] **PROFILE-08**: A consumer can query the existing `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` profile and learn its MBC5 battery-media capability, exact supported topology, media ownership, and unchanged public API/ABI contract.
- [x] **CONTENT-02**: The DMG profile accepts one generated 32 KiB MBC5 type `$1B` cartridge with 8 KiB RAM (ROM-size code `$00`, RAM-size code `$02`) and rejects other MBC5 types/geometries without replacing the active guest.

### Public media operations

- [x] **MEDIA-03**: For the selected MBC5 cartridge, `lf_copy_media` returns an independent caller-owned copy of exactly 8,192 battery bytes, a mapper-specific media identity, exact extent, and profile-defined guest generation; ROM-only behavior remains unchanged.
- [x] **MEDIA-04**: `lf_import_media` accepts only the selected MBC5 identity and exact extent, validates before mutation, preserves live guest/media and caller outputs on refusal, and remains limited to the established pre-advance import boundary.

### Host-owned save and restart

- [x] **SAVE-04**: A source-built public consumer saves fixture-derived MBC5 progress in consumer-owned storage; a fresh process validates the record, imports all bytes before positive guest advancement, observes restored progress, and reaches a second independent literal checkpoint.
- [x] **SAVE-05**: Malformed, truncated, wrong-content, wrong-profile/configuration, wrong-media-identity, wrong-extent, and wrong-payload records are rejected before import while the previously committed host save and live guest remain usable.
- [x] **SAVE-06**: A controlled pre-rename save failure preserves the prior complete record and a fresh process restores it. The evidence claims orderly replacement recovery only, not crash or power-loss durability.

### Consumers, compatibility, and guidance

- [x] **CONS-04**: Source and relocated installed consumers independently pass the selected MBC5 save journey and refusal controls, with evidence bound to the exact source, fixture, installed package, consumer artifacts, media identity, and oracle result; the relocated route cannot access checkout/build paths.
- [x] **COMPAT-04**: GabbaBoy stays optional/default-off; ROM-only and MBC1 `$03` behavior, API 7/default-off, and Muhtari API 8 NTSC/PAL regressions remain intact, with no public struct, enum, or API revision change.
- [x] **CI-03**: The canonical local `scripts/check.sh` route requires the MBC5 source and installed results and rejects missing, failed, or unexpectedly skipped evidence; retain the existing job topology and run the API 8 regression route sequentially.
- [x] **DOC-04**: The GabbaBoy guide and support record document the exact MBC5 `$1B`/8 KiB media layout, fixture provenance, caller ownership, host import ordering, local evidence, and limits without implying general MBC5, retail-game, rumble, hardware, or power-loss support.

## Future Requirements

- Other MBC5 header types, ROM/RAM sizes, RAM-bank layouts, or rumble type `$1E`.
- MBC2/MBC3 media, RTC wall-clock catch-up, CGB battery saves, snapshots, other platforms, hosted qualification, or broader game compatibility.
- Crash/power-loss durability, `fsync` guarantees, cross-device sync, or a public save-file format.

## Out of Scope

| Feature | Reason |
|---------|--------|
| Any MBC5 topology beyond the exact generated `$1B`, 32 KiB ROM, and 8 KiB RAM fixture | One route establishes only its selected geometry and save behavior. |
| `$1E` rumble, MBC2/MBC3, RTC catch-up, CGB battery media, snapshots, or sub-frame APIs | Each adds a separate capability and evidence boundary. |
| Retail-game, physical hardware, broad compatibility, other-platform, hosted, or release claims | The milestone is a generated-fixture local macOS arm64 software qualification. |
| Public API/ABI changes, new dependencies, new CI jobs, speculative caching/sharding, or sibling-repository operations | Existing APIs and the pinned core suffice; current timings do not establish a CI bottleneck. |
| Modifying or staging the pre-existing dirty CGB profile changes as v1.3 work | Those changes are outside this MBC5 milestone and must remain preserved separately. |

## Traceability

Populated by the v1.3 roadmap after phase creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| PROFILE-08 | Phase 4 | Complete |
| CONTENT-02 | Phase 4 | Complete |
| MEDIA-03 | Phase 4 | Complete |
| MEDIA-04 | Phase 4 | Complete |
| SAVE-04 | Phase 4 | Complete |
| SAVE-05 | Phase 4 | Complete |
| SAVE-06 | Phase 4 | Complete |
| CONS-04 | Phase 4 | Complete |
| COMPAT-04 | Phase 4 | Complete |
| CI-03 | Phase 4 | Complete |
| DOC-04 | Phase 4 | Complete |

**Coverage:** 11/11 v1 requirements mapped exactly once to Phase 4; no orphans or duplicates.

## Research Basis

See the [v1.3 research summary](research/v1.3-mbc5/SUMMARY.md). The exact GabbaBoy v0.3.0 pin exposes MBC5 battery APIs, but the committed LibFuturo adapter does not yet admit MBC5. The pinned MBC5 emulator corpus does not test RAM; LibFuturo qualification is the purpose of this milestone.
