# v1.4 Nesturbator experimental-package due diligence

**Reviewed:** 2026-12-06  
**Purpose:** Bound the v1.4 plan to current upstream release facts and this checkout's consumer/player architecture. The broad ecosystem research option was skipped; this is the targeted, read-only review requested for the approved NES experiment.

## Superseding release and qualification update — 2026-12-07

The initial research below accurately described v0.1.15 and the then-unreleased receipt; it is historical and is not a current blocker. Nesturbator v0.1.20 is now published with its immutable provider receipt. LibFuturo pinned that release's macOS arm64 archive and receipt, verified their digests and attestation, ran the relocated public consumer and native playback qualification, and installed the passing app. See the [v0.1.20 release](https://github.com/szTheory/nesturbator/releases/tag/v0.1.20), [Phase 12 verification](../../milestones/v1.4-phases/12-experimental-nes-playback-in-the-macos-player/12-VERIFICATION.md), and [final consumer evidence](../../milestones/v1.4-phases/12-experimental-nes-playback-in-the-macos-player/evidence/nesturbator-v0120-consumer-postreview.json). The app remains labelled Experimental NES because these checks establish one exact NTSC profile with generated NROM content, not broad game/board compatibility or save persistence.

## Recommendation

Proceed with the user's approved local NES experiment using the exact Nesturbator v0.1.15 macOS arm64 library archive. Treat this as an experimental integration only. Require LibFuturo to verify the downloaded archive against the release digest and its own installed-consumer and player behavior. Do not call the profile formally supported or transfer prior v0.1.12 evidence to v0.1.15.

The integration should reach the existing public LibFuturo API and the one profile-aware macOS app. Keep Nesturbator as an in-process trusted library, with no plugin loader or crash-isolation change. Start with the moved installed-package consumer so package identity and relocation fail fast before the AppKit work.

## Upstream release facts

- [Nesturbator v0.1.15](https://github.com/szTheory/nesturbator/releases/tag/v0.1.15) is published and immutable at source commit `9bc313fcf4e128fb1655ec2d68759f0f33a82734`.
- The selected asset is `nesturbator-0.1.15-library-macos-arm64.zip`, 126,460 bytes. GitHub release metadata reports SHA-256 `886e5a4ac71e0243f4ae02f5446c0441896a52256a8ba6c924e6bafd4028f50c`.
- The v0.1.15 NTSC profile says `candidate-only` and `release_binding: pending`; the release-bound `provider-ntsc-release.json` is absent at the v0.1.15 tag.
- [PR #79](https://github.com/szTheory/nesturbator/pull/79) is still open, draft, and unmerged. Its head is `5a1c028958d04bb4813a0ca0e32ddbe5b4e54f0c`. The live head has 18 successful check runs, but green checks do not publish the receipt or approve the draft. The PR description still says checks are pending, which is stale.
- The proposed [release workflow](https://github.com/szTheory/nesturbator/blob/5a1c028958d04bb4813a0ca0e32ddbe5b4e54f0c/.github/workflows/release.yml) and [receipt helper](https://github.com/szTheory/nesturbator/blob/5a1c028958d04bb4813a0ca0e32ddbe5b4e54f0c/tests/cmake/provider_receipt.cmake) describe a schema-v3 receipt on the next normal Release Please release. It is built and attested on the draft release, then uploaded as a release asset before the 20-asset set is verified and published. It binds package/source/profile/gameplay/rights data and the candidate, resulting-main, Release Please, and release-source CI identities. The next release remains subject to its ordinary upstream approval.

**Evidence limit:** The archive was not downloaded or rehashed during this review. Its SHA above is GitHub's release metadata, not a local hash result. No v0.1.15 artifact attestation was independently verified. v1.4 must record the actual downloaded-byte hash and only claim an attestation check if it runs and passes. The release digest and tag commit are separate pinned identities until the future receipt binds them.

## LibFuturo integration facts

- The production path currently fetches Nesturbator source commit `2338608ab184f040620a30d17756f5e06a42d4e3` rather than consuming a released library archive (`cmake/NesturbatorProbe.cmake`). The v0.1.12 source consumer and its test-only instrumented source build are not proof of the v0.1.15 binary package.
- The installed package config already checks imported core archives remain within the installation prefix. The relocation driver currently derives Nesturbator identity from the source probe/cache, so it must be deliberately updated to assert the new package's version, source commit, archive digest, architecture, target and moved-prefix paths. No floating latest or silent source fallback is acceptable.
- Existing v0.1.12 snapshot/save evidence is pinned to the old version/source and must not be carried forward. This milestone makes no NES save, snapshot, or restart-persistence claim.
- Root CMake installs Nesturbator's license and third-party notices, but the macOS app bundle currently copies LibFuturo, Muhtari, palette and optional GabbaBoy notices only. The v0.1.15 license/notice files need to be identified from the package and included in the app bundle.

## macOS player gap and recommended order

The app currently recognizes A78 and Game Boy content, reads at most 1,048,704 bytes to identify a profile, validates indexed video and known profile IDs, and converts A78/DMG palette-index buffers. The local Nesturbator adapter/profile describes a different contract: 256x240 RGB24, mono S16 audio at 48 kHz, up to 799 audio samples per frame, a 64 MiB content limit, and no declared frame rate (`0/0`). Confirm every field from the exact v0.1.15 package before relying on the older local profile documentation.

Consequences for the host:

1. Check the package artifact identity, metadata, architecture and notices; fail before player changes if they disagree with the accepted pins.
2. Adapt the public consumer and prove it from a relocated install with generated/licensed NROM content, expected video/audio, and wrong-identity/stale-path refusal controls.
3. Add bounded `.nes` routing, exact-profile/result validation, RGB24 presentation, NES input masks, and accessible fixed keyboard help. Preserve the existing serial lifecycle and 48 kHz audio path only after v0.1.15 confirms those fields.
4. Because the profile reports no cadence, recommend an explicit host-owned nominal 60/1-Hz pacing policy for this dogfood player. Identify it in documentation as host presentation pacing, not a core-reported rate or timing-accuracy result.
5. A failed/unsupported replacement should leave a retryable idle error state with no stale frame, audio or held input. The current code stops the previous session before reading the replacement, so do not promise preservation of the prior game. Do not echo local paths or ROM bytes in feedback.
6. Use generated NROM content for automated proof; do not bundle a ROM or check commercial ROM bytes into the app, repository, logs, or evidence.

## Support and scope boundary

- The app and guide must label this route **Experimental NES** and identify the exact v0.1.15 NTSC package/profile. A working generated fixture or one user-owned game proves only the exercised path, not broad NES/board/title compatibility.
- The app does not persist Nesturbator battery RAM or machine snapshots in this milestone. Document that game-written progress may be lost when the session closes.
- The approved route is local macOS arm64 dogfooding. No public release, notarization claim, hosted qualification, Linux/Windows/browser route, other Nesturbator version, or upstream repository edit is authorized by this milestone.
- Formal support remains a later outcome requiring a published immutable receipt-bearing upstream release **and** LibFuturo's own exact-package consumer and macOS-host qualification. The absent receipt does not block the explicitly approved local experiment.

## Reviewed lenses and primary sources

This synthesis combines a read-only upstream release/CI/receipt review, a local CMake/public-consumer/macOS host map, and an adversarial product/security/UX pass. The meaningful alternatives were: wait for the future receipt (would delay the explicitly approved experiment); use a floating/source checkout (would weaken release identity and reproducibility); or pin the immutable v0.1.15 archive for experimental use (recommended, with the receipt gate preserved for formal support). Additional ecosystem research would not change this scoped choice.

Primary sources: [v0.1.15 release](https://github.com/szTheory/nesturbator/releases/tag/v0.1.15), [PR #79](https://github.com/szTheory/nesturbator/pull/79), [proposed release workflow at the reviewed commit](https://github.com/szTheory/nesturbator/blob/5a1c028958d04bb4813a0ca0e32ddbe5b4e54f0c/.github/workflows/release.yml), [receipt helper at the reviewed commit](https://github.com/szTheory/nesturbator/blob/5a1c028958d04bb4813a0ca0e32ddbe5b4e54f0c/tests/cmake/provider_receipt.cmake).
