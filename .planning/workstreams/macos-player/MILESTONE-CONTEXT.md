# Milestone Context: v1.3 Linux Profile-Aware Reference Host

**Selected:** 2026-11-21 from the rolling portfolio ranking.

## Goal

Extend the one-player-per-platform reference-host approach to one qualified Linux target: Ubuntu 24.04 LTS on x86_64. Preserve the exact A78 and GabbaBoy DMG profile contracts already accepted on macOS, with a fresh relocated public-consumer gate before native host integration.

## Accepted scope

- Muhtari v0.10.0/API 7 commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, profile `muhtari-ntsc-v1`, configuration `muhtari-ntsc-joystick-default`.
- GabbaBoy v0.3.0 commit `a3f3390451f9a893aa47475f15a722ada86daaa6`, profile `gabbaboy-dmg-v1`, configuration `gabbaboy-dmg-default`.
- Source and relocated installed-consumer proof using generated fixtures and independent oracles.
- A Linux-specific C host, user-selected local content, profile-correct rendering and keyboard controls, bounded audio submission, recoverable replacement/errors, and ordered shutdown.
- Preserve the v1.2 local DMG battery-save behavior for profile parity: identity-bound storage under the XDG data directory, restore before guest advance, export after guest work stops, and preserve valid data after refusal or write failure.
- Qualify a native Ubuntu window, picker, keyboard, event, and audio-stream path. SDL 3.4.20 is a feasibility candidate only; do not lock it in before the bounded native slice passes.
- Keep local desktop evidence separate from hosted CI. Hosted results require the exact tested LibFuturo commit, authorized remote ref, selected workflow, and bound artifact/test evidence.

## Evidence and selection rationale

The v2.3 Mac Browser Player audit is `gaps_found`: the exact current-source API 7 build/consumer and isolated headless readiness/admission pass locally, but native visible Chrome remains stopped because the screenshot's Keychain-dialog source is unknown. Current rendered 320 CSS-pixel and actual 200% UI evidence is also absent. Preserve that stop and resume v2.3 when attributable evidence resolves it.

The Linux outcome is the next independent candidate after the portfolio rank across active workstreams. The dedicated v1.3 research synthesis recommends Ubuntu 24.04 x86_64 and exact A78/DMG pins above. It finds SDL 3.4.20 promising but unqualified: the Linux portal-backed asynchronous picker, event loop, window, and audio stream need a real Ubuntu desktop feasibility run. See [research](research/v1.3-linux-profile-aware-host/SUMMARY.md) and the [rolling roadmap](../../PRODUCT-ROADMAP.md).

## Explicit limits and preserved stops

- No other Linux distribution/architecture, Windows, physical-audio audibility, hardware, named-title compatibility, public release, tag, or publication claim.
- No cross-platform save-file interoperability or power-loss durability promise.
- Do not run or modify sibling repositories, or resume Playstead.
- Preserve browser-host v2.2's one-attempt Firefox stop and do not substitute its weaker API 8 one-button diagnostic for API 7.
- Preserve the NES release-receipt gate and exact-source hosted binding.
- Do not reset the user's Keychain or launch native Chrome until the earlier prompt source and safe isolation path are diagnosed.

## Decision rule

If the real Ubuntu desktop feasibility gate cannot establish a safe, maintainable native path, keep SDL unselected and record the failed contract plus the narrow next trigger. Do not silently expand toolkit dependencies or platform claims. Continue independent in-scope local work where it does not depend on the blocked gate.
