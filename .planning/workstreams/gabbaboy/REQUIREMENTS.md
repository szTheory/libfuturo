# Requirements: GabbaBoy CGB-CPU-E Profile Current-Baseline Requalification

**Milestone:** v1.4  
**Workstream:** `gabbaboy`  
**Status:** Phase blocked — source/installed qualification incomplete  
**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing, and failure behavior.

## Context and decision

The v1.1 archive records successful generated-fixture CGB source and relocated-consumer qualification. The current committed LibFuturo baseline is DMG-only, however, and the CGB adapter, tests, and support record are present only as dirty worktree changes. The archived evidence remains historical; it does not establish that today's committed package exposes CGB. This milestone makes the selected CGB profile durable in the current source and requalifies it through the public consumer boundary.

The scope is one generated native-CGB and one generated DMG-compatibility fixture for the pinned GabbaBoy v0.3.0 CGB-CPU-E software model, on local macOS arm64. The existing API, dependency pin, optional/default-off build, and CI job topology remain unchanged. CGB battery persistence, RTC, snapshots, game-level compatibility, physical hardware, browser, other platforms, hosted qualification, and release/tag/publication are excluded.

No additional domain research is planned: this is a source-baseline requalification of the already selected profile and uses the pinned dependency and archived design decisions.

## v1 requirements

### Profile and content

- [x] **PROFILE-09**: A consumer can select `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` from the current LibFuturo source and installed package and query the pinned core/build identity, frame/input semantics, RGB24 video, native stereo audio, cadence, bounds, and supported operations without a public ABI or enum change.
- [x] **CONTENT-03**: The ROM header selects native CGB or DMG-compatibility behavior within the CGB profile; the consumer has no separate mode switch, and unsupported mode/content or failed replacement preserves the previously loaded guest.

### Playback behavior

- [x] **OUTPUT-04**: Generated fixtures produce the expected frame progress, logical input response, bounded complete stereo samples, and deterministic RGB555-to-RGB24 channel expansion; independent literal checks cover row stride, output capacity, and relevant arithmetic boundaries.
- [x] **REFUSAL-01**: Invalid output spans, unsupported media/snapshot operations, and rejected content return the documented status before mutation and preserve caller spans and the selected guest wherever the public contract promises preservation.

### Installed consumer and compatibility

- [ ] **CONS-05**: Source and relocated installed consumers pass the native-CGB and DMG-compatibility scenarios with evidence bound to the current LibFuturo source, pinned GabbaBoy source, generated fixtures, installed artifacts, and consumer results; the relocated process cannot read or write checkout/build paths.
- [ ] **COMPAT-05**: The CGB profile remains optional/default-off; existing DMG ROM-only, MBC1 and MBC5 battery-save behavior, API 7/default-off, and Muhtari API 8 NTSC/PAL regressions pass without a public API/ABI change or dependency-pin change.

### Automation and support guidance

- [ ] **CHECK-01**: The canonical local `scripts/check.sh` route requires the CGB source and installed results, validates current source/fixture/package identities and negative controls, and keeps the existing CI job topology.
- [x] **DOC-05**: The GabbaBoy profile guide and support ledger describe the selected CGB-CPU-E software model, generated fixtures, RGB24 mapping, local macOS arm64 evidence, and explicit limits without implying retail-game, hardware, perceptual, persistence, browser, or other-platform support.

## Future requirements

- CGB battery-backed media and host-owned save persistence; RTC policy; snapshots.
- Additional GabbaBoy versions, CGB game-library compatibility, physical hardware, perceptual validation, and platform/browser qualification.

## Out of scope

| Feature | Reason |
|---------|--------|
| CGB battery media, saves, RTC, or snapshots | These are separate state and persistence capabilities; this milestone requalifies playback only. |
| Commercial games, BIOS content, physical hardware, perceptual accuracy, or broad compatibility | The selected evidence uses generated fixtures and a pinned software model only. |
| Linux, Windows, browser, hosted qualification, or release/tag/publication | The accepted evidence target is local macOS arm64; other route gates remain independent. |
| Public API/ABI changes, a new dependency or CI job, speculative caching/sharding, or sibling-repository operations | Existing public operations and pinned dependency suffice; no timing evidence justifies topology changes. |

## Traceability

The roadmap assigns every requirement to exactly one phase.

| Requirement | Phase | Status |
|-------------|-------|--------|
| PROFILE-09 | Phase 5 | Complete |
| CONTENT-03 | Phase 5 | Complete |
| OUTPUT-04 | Phase 5 | Complete |
| REFUSAL-01 | Phase 5 | Complete |
| CONS-05 | Phase 5 | Pending |
| COMPAT-05 | Phase 5 | Pending |
| CHECK-01 | Phase 5 | Pending |
| DOC-05 | Phase 5 | Complete |

## Verification limits

Only local macOS arm64 source and relocated installed evidence is selected. Generated fixtures do not establish CGB game-level compatibility or hardware/perceptual accuracy. No CGB persistence, RTC, snapshot, browser, other-platform, hosted, or release claim follows.

`CONS-05`, `COMPAT-05`, and `CHECK-01` remain pending. Plan 05-03's failed route remains historical and spent. Plan 05-04's MBC5 preflight passed, but its sole canonical invocation exited 1 after final required-result validation rejected both `source_gabbaboy_dmg` and `installed_gabbaboy_dmg`: the source route report omitted a separate target identity. The Plan 05-04 invocation is spent; D-08 authorizes no retry. A new plan and authorization are needed before another canonical route.
