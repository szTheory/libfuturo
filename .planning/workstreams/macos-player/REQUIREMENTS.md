# Requirements: macOS player v1.4 — Experimental Nesturbator Support

**Defined:** 2026-12-06  
**Workstream:** `macos-player`  
**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.

This milestone adds a local experimental NES route to the existing macOS reference player. It uses only Nesturbator v0.1.15's immutable macOS arm64 library archive. It does not claim formal NES support: that remains gated on a later immutable release-bound provider receipt and LibFuturo's independent qualification. See the [due diligence and decision record](research/v1.4-nesturbator-experimental-package/DECISIONS.md).

## v1.4 Requirements

### Exact released-package consumer

- [x] **PKG-01**: A maintainer can configure and build the NES adapter against exactly Nesturbator v0.1.15 from the immutable macOS arm64 library archive `nesturbator-0.1.15-library-macos-arm64.zip`, pinned to source commit `9bc313fcf4e128fb1655ec2d68759f0f33a82734` and archive SHA-256 `886e5a4ac71e0243f4ae02f5446c0441896a52256a8ba6c924e6bafd4028f50c`; a mismatched archive, architecture, or package identity fails before use, with no floating version or silent source fallback.
- [x] **PKG-02**: A fresh consumer using the public LibFuturo API can run generated/licensed NROM content through the exact v0.1.15 archive from a relocated installation; evidence binds the release, source commit, downloaded archive digest, imported target/archive, fixture and consumer, proves both packages resolve within the moved prefix, and rejects stale-path or wrong-identity use.

### Experimental macOS NES playback

- [ ] **PLAYER-01**: A user can open local `.nes` content through the exact `nesturbator-ntsc-v1` profile after bounded content validation up to the verified v0.1.15 limit; malformed, unsupported, oversized, or mismatched-profile content receives truthful retryable feedback.
- [ ] **PLAYER-02**: The macOS player presents the verified Nesturbator video format and audio stream correctly through AppKit/CoreGraphics and the existing native audio path; the exact profile metadata, first-frame pixels, raster geometry, audio format/capacity and generated-fixture output are checked before the player claims the route works.
- [ ] **PLAYER-03**: A user can control NES directions, A, B, Start and Select with an accessible, documented fixed keyboard map; focus loss, replacement, error and close release held input, and the host uses an explicit nominal 60/1-Hz pacing policy identified as host presentation timing rather than a core-reported cadence.
- [ ] **PLAYER-04**: A user can distinguish the **Experimental NES** route from formally supported profiles; the guide and app bundle identify the exact profile and package, include its required license/notices, explain the host-timing and no-persistent-save limits, and do not bundle ROM content.
- [ ] **PLAYER-05**: Canceling the content picker preserves the active session; an invalid or unsupported replacement leaves the player in a retryable idle/error state with no stale video, audio, or held input, and error feedback does not disclose the selected path or ROM bytes.

## Future Requirements

- Formal Nesturbator/NES support after a later immutable upstream release publishes the provider receipt and LibFuturo passes its independent exact-package consumer and macOS-host qualification.
- Additional NES profiles, boards, named titles, PAL behavior, save persistence, snapshots, controllers, platforms or launchers, each with their own selected scope and acceptance evidence.
- A broader local core-candidate portfolio assessment for other maintainer-owned emulators; it remains separate from this already selected v1.4 NES route.

## Out of Scope

| Feature | Reason |
|---|---|
| Claiming formal Nesturbator or broad NES support | v0.1.15 has no published release-bound receipt; this is only the explicitly approved local experiment. |
| Editing Nesturbator or approving, merging, tagging, or publishing its PR/release | These are upstream-owner actions; this milestone only consumes the immutable v0.1.15 package. |
| Floating “latest”, an unpinned source checkout, or silent fallback to another package | The experimental result must stay tied to the exact immutable package bytes. |
| NES save persistence, battery RAM continuity, snapshots, rewind, or cross-core save compatibility | Existing v0.1.12 evidence does not transfer to v0.1.15; the player has no accepted v0.1.15 persistence contract yet. |
| Bundling ROMs or storing commercial ROM/BIOS bytes in source, fixtures, logs, app bundles, or evidence | The app opens user-selected local content; automated behavior uses generated/licensed NROM data. |
| Linux, Windows, browser, public release, notarization, hosted qualification, physical controllers, remapping, or broad title/board compatibility | These are independent qualification or product outcomes, not prerequisites to local macOS dogfooding. |
| Player diagnostics/crash reporting | Captured as a future seed; not part of the approved v1.4 scope. |

## Traceability

| Requirement | Phase | Status |
|---|---|---|
| PKG-01 | Phase 11 | Complete |
| PKG-02 | Phase 11 | Complete |
| PLAYER-01 | Phase 12 | Pending |
| PLAYER-02 | Phase 12 | Pending |
| PLAYER-03 | Phase 12 | Pending |
| PLAYER-04 | Phase 12 | Pending |
| PLAYER-05 | Phase 12 | Pending |
