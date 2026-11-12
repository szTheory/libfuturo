# Requirements: libfuturo

**Milestone:** v2.1 PAL Playback in the Browser Host  
**Defined:** 2026-11-12  
**Core Value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

## v2.1 Requirements

### Browser Package and Profiles

- [x] **BUILD-04**: The relocated browser package pins released Muhtari v0.12.0/API 8 and declares the exact supported profile/configuration set: `muhtari-ntsc-v2` with `muhtari-ntsc-battery-diagnostic`, and `muhtari-pal-v1` with `muhtari-pal-joystick-default`; package/build identity binds that ordered set.
- [x] **HOST-06**: A browser user can explicitly select NTSC or PAL through a visibly labeled native control that defaults to NTSC; the selected profile/configuration is validated through the public API before content bytes are read or the guest advances, and a profile change cannot reuse stale session state.
- [x] **HOST-07**: The selected PAL session renders the complete 320×292 INDEX8 output through the exact released PAL RGB palette, advances at the exact 3,546,894/71,051 frame cadence, and emits bounded 48 kHz mono S16 audio with a 962-sample maximum; output, timing, and audio are driven by the validated PAL profile, while the existing NTSC host behavior remains intact. An automated pixel oracle checks PAL color mapping against the pinned table.
- [x] **HOST-08**: PAL browser sessions visibly report battery saves as unsupported, keep save controls unavailable, and make no media-copy or IndexedDB calls; machine snapshots remain unsupported.

### Save Compatibility

- [x] **HOST-09**: When same-content IndexedDB data was written under Muhtari v0.11.1, the v0.12.0 host refuses it as an exact-build mismatch, preserves it until the user explicitly deletes it, and retains the existing option to start without saving; no automatic cross-build migration or overwrite occurs. After explicit deletion, a new v0.12.0 NTSC save/reload remains functional.

### Qualification and Guidance

- [x] **VERIFY-04**: The canonical relocated-consumer route exercises NTSC and PAL in the pinned Chrome for Testing 157 Linux/amd64 row, including PAL raster/cadence/audio, zero PAL media/IndexedDB calls, old-build NTSC save refusal/preservation, and the existing NTSC save/reload regressions; strict evidence binds package/profile-set, selected profile, source/build, fixture, browser, served artifacts and results, and rejects missing, failed, skipped or mismatched scenarios without retry.
- [x] **DOC-03**: Browser guidance explains explicit profile choice, exact supported identities and measured PAL output, PAL's unsupported battery saves/snapshots, the incompatible-but-preserved v0.11.1 save behavior, and the exact Chrome/target qualification limits without broader browser, hardware, gameplay or portability claims.

## Future Requirements

- Support PAL battery media or machine snapshots only through a separately scoped capability, identity, persistence and recovery proof.
- Offer cross-build migration or multiple versioned save rows only through a separately scoped IndexedDB identity/schema migration.
- Qualify additional browser engines, platforms, mobile devices, hardware output, broader titles or regions only with distinct exact consumers and repeatable evidence.

## Out of Scope

| Feature | Reason |
|---|---|
| Automatic region/profile detection from filenames or content bytes | No accepted reliable detection contract; selection remains explicit and fail-closed. |
| PAL battery persistence, save import/export, or snapshots | The selected PAL configuration has no qualified battery media; keep host persistence and machine state distinct. |
| Cross-build save migration or coexistence of multiple core-build rows per content digest | Existing same-content v0.11.1 rows are surfaced as incompatible and preserved; a composite-key migration is materially larger. |
| More browser engines, versions, OS/device rows, or a broad Wasm support claim | Qualification remains limited to the existing pinned Chrome for Testing 157 Linux/amd64 row. |
| Hardware calibration, retail-game compatibility, or pixel-aspect claims | This is a deterministic generated-fixture browser qualification, not hardware or broad gameplay validation. |
| New production/test dependencies, duplicate CI jobs, scenario retries, or speculative caching/sharding | The current stack and one-job route suffice; no measured critical-path evidence justifies extra infrastructure. |
| Nesturbator/NES gate changes, sibling-repository operations, or publication | The v1.3 external gate is independent; upstream work and publication require their own evidence and authority. |

## Traceability

Every v2.1 requirement is assigned to exactly one phase in the [v2.1 roadmap](ROADMAP.md). Status remains pending until implementation and agent-run verification establish completion.

| Requirement | Phase | Status |
|---|---|---|
| BUILD-04 | Phase 6 | Complete |
| HOST-06 | Phase 6 | Complete |
| HOST-07 | Phase 6 | Complete |
| HOST-08 | Phase 6 | Complete |
| HOST-09 | Phase 7 | Complete |
| VERIFY-04 | Phase 7 | Complete |
| DOC-03 | Phase 7 | Complete |

**Coverage:** 7 requirements; 7 complete in plan execution evidence; 7 mapped; 0 unmapped; 0 duplicate phase assignments. Phase 6 owns four requirements and Phase 7 owns three. Independent v2.1 milestone verification/audit remains pending.

---
*Requirements defined: 2026-11-12*  
*Research: [v2.1 browser PAL synthesis](research/v2.1-browser-pal/SUMMARY.md)*
