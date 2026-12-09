# Requirements: Native macOS PAL Companion

**Defined:** 2026-11-19  
**Core Value:** Run a supported released console core through a small, native macOS host with truthful profile capabilities and observable output.

## v1 Requirements

### Product and compatibility

- [x] **PAL-01**: The PAL companion is a separate macOS app built against Muhtari API 8, with its own product identity and the `muhtari-pal-v1` profile.
- [x] **PAL-02**: The existing API 7 NTSC app retains its `muhtari-ntsc-v1` default, current two-button controls, Reset behavior, and existing product identity.
- [x] **PAL-03**: The PAL companion communicates its supported controls and unsupported Button 2, Reset, media, persistent-save, and snapshot capabilities without implying those features exist.

### PAL host behavior

- [x] **PAL-04**: The host validates and schedules the selected profile using its exact PAL geometry, rational cadence, and audio metadata rather than NTSC constants.
- [x] **PAL-05**: PAL video presentation preserves the full 320×292 indexed frame through display conversion, layer sizing, and the visible app surface.
- [x] **PAL-06**: PAL audio allocation and submission accept the profile's full 962-sample maximum in 48 kHz mono signed 16-bit format.
- [x] **PAL-07**: PAL input forwarding matches the profile mask; unsupported Button 2 and Reset bits are rejected or absent, and no Reset pulse is injected.
- [x] **PAL-08**: Open, advance, replacement, failure, stop, and app-close paths release PAL session, frame, and audio resources exactly once and leave the host recoverable where specified.

### Product qualification and claims

- [x] **PAL-09**: Product-host qualification exercises the companion against an installed/relocated API 8 package and uses generated diagnostics with independent output oracles.
- [x] **PAL-10**: The PAL product bundle has distinct identity, required license/notices, no bundled game content, and documentation that limits palette, hardware, and retail-game claims.
- [x] **PAL-11**: The existing API 7 player route remains a regression control and passes unchanged after shared host code changes.
- [x] **PAL-12**: The recurring native CI route covers PAL host behavior without duplicating the canonical API 8 core qualification or weakening existing checks; hosted execution remains bound to the exact tested source/ref/workflow.

## Deferred

- PAL hardware calibration, calibrated color palette/pixel aspect, additional PAL cores or profiles, API 7/API 8 dual-runtime linking, Button 2, console Reset, PAL saves, media, and snapshots.
- Public release until exact-source hosted qualification, signing, notarization, and artifact-identity gates are available.

## Out of Scope

| Feature | Reason |
|---|---|
| Replacing the current API 7 app with API 8 | Would change its default profile and remove currently supported Button 2 and Reset behavior. |
| Linking API 7 and API 8 into one process | Current package and adapters build one revision; shared symbols make dual linking unsupported. |
| Game media, persistent saves, and machine snapshots in the PAL companion | The selected PAL profile does not advertise these capabilities. |
| Hardware or retail-game compatibility claims | Existing evidence is a pinned software diagnostic route, not hardware or game testing. |
| Writes or operations in sibling repositories | This milestone is LibFuturo-owned; upstream remains read-only. |

## Traceability

| Requirement | Phase | Status |
|---|---|---|
| PAL-01 | Phase 2 | Complete |
| PAL-02 | Phase 1 | Complete |
| PAL-03 | Phase 1 | Complete |
| PAL-04 | Phase 1 | Complete |
| PAL-05 | Phase 1 | Complete |
| PAL-06 | Phase 1 | Complete |
| PAL-07 | Phase 1 | Complete |
| PAL-08 | Phase 1 | Complete |
| PAL-09 | Phase 2 | Complete |
| PAL-10 | Phase 2 | Complete |
| PAL-11 | Phase 2 | Complete |
| PAL-12 | Phase 2 | Complete |

**Coverage:** 12 v1 requirements; 12 mapped; 0 unmapped.

**PAL-12 outcome:** The workflow route and local contract/mutation tests satisfy the implementation requirement. No hosted run is claimed; exact tested-source/ref/workflow qualification remains deferred until that mapping is established.

---
*Requirements defined: 2026-11-19*  
*Last updated: 2026-11-19 after milestone selection.*
