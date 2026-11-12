# v1.0 — Game Boy DMG Profile Qualification

**Selected:** 2026-11-12  
**Status:** Completed 2026-11-12; local macOS arm64 qualification passed
**Workstream:** `gabbaboy`

## Goal

Add a third real core and one bounded Game Boy DMG profile through LibFuturo's public API and relocated installed consumer, using GabbaBoy v0.3.0's exact released source. This tests a new console family and distinct input/video/audio implementation without waiting on Linux, browser, or Nesturbator external gates.

## Selected boundary

- Pin GabbaBoy v0.3.0 source commit `a3f3390451f9a893aa47475f15a722ada86daaa6`; build its C core statically from source. The release identifies MIT licensing and provides release/source receipts and notices. Preserve required notices. Do not rely on a stable binary ABI; GabbaBoy makes no stable ABI promise.
- Keep GabbaBoy optional and default-off through a dedicated CMake option, matching Muhtari and preserving the base dependency surface. The canonical route explicitly enables the profile.
- Expose only its DMG-CPU-B software profile through one explicit `gabbaboy-dmg-v1` LibFuturo profile and `gabbaboy-dmg-default` configuration.
- Map one LibFuturo frame advance to one cumulative nominal DMG interval (140,448 half-dots). Report completed work as `LF_TIME_FRAME`, sample LibFuturo's eight logical button bits at advance start, and do not expose sub-frame input events or GabbaBoy half-dot counts through the current NES-specific tick enum. The source probe confirmed the frame timestamp and steady cadence (262,144/4,389 frames per second).
- Translate logical button edges explicitly to GabbaBoy's button enum at the current guest timestamp. Queue press edges before one `STOP_WAKE` event for a newly pressed button; STOP is resumable and must not be latched as permanent halt. The bootless first VBlank is at 131,328 half-dots. The core can leave an instruction tail below 48 half-dots; carry it privately into the next request and publish only when the fresh frame timestamp advances by exactly 140,448 half-dots.
- Report 160x144 one-byte profile shade indices as `LF_VIDEO_INDEX8`; the host owns palette conversion. Preserve GabbaBoy's native 48 kHz interleaved stereo S16 output.
- Define audio capacities, maxima and produced counts as scalar `int16_t` channel samples in interleaved order. For stereo, the reported scalar count is divisible by `audio_channels`; callers derive sample frames by division. This makes the existing mono behavior explicit without changing its values or the public struct layout.
- GabbaBoy's native audio call counts stereo frames, so the adapter must convert to/from LibFuturo's scalar channel values and preserve complete left/right pairs. The conservative maximum for one nominal 140,448-half-dot interval plus at most 47 carried instruction-tail half-dots is 804 frames / 1,608 scalar values; the exact-source probe confirmed phase and carry behavior.
- Use a project-owned generated ROM fixture with source and rights recorded in this workstream. Prove the selected profile through source and relocated installed consumers on local macOS arm64. Preserve exact source, build, fixture and installed artifact identities.
- Check normal frame progress, independently derived pixels/audio, frame-boundary input, content rejection, output-span bounds, failure preservation, and existing profile regressions. Keep all checks automated; no maintainer UAT is needed for these local behaviors.

## Exclusions

- No CGB-CPU-E or RGB555 profile, game-level CGB claim, additional core behavior, or physical hardware accuracy claim.
- No public C ABI or struct-layout change, half-dot/timestamped-input API, wall-clock RTC catch-up, battery persistence, or machine snapshots.
- No Linux, Windows, hosted, browser, or hardware qualification. Other workstreams' open gates remain separate.
- No new runtime dependency, package-manager dependency, release/tag/publication, upstream workflow dispatch, or sibling-repository change.

## Decision review

| Candidate | Value | Cost / limit | Decision |
|---|---|---|---|
| GabbaBoy v0.3.0 DMG profile | Adds a third real core and Game Boy DMG through the existing frame-oriented public contract; exact released source and license evidence exist. | New adapter, generated ROM fixture, stereo-output coverage and package/notice integration. CGB, sub-frame input and persistence stay out. | **Select.** |
| Requalify Muhtari v0.13.1 | Checks a newer released package identity. | Public source comparison has no `include/` or `src/` changes from v0.12.0; release work is Emscripten/libretro packaging, so this adds little core behavior evidence. | Defer. |
| Resume Nesturbator v1.3 | Could qualify a second console through a gameplay provider. | v0.1.13 is published and the current exact-candidate, resulting-main, release-PR and release-source CI runs pass. The profile remains candidate-only and the release-bound receipt is absent; the PR #64 failure is historical. | Preserve receipt gate; do not pin. |
| Retry Firefox v2.2 | Could settle the corrected trusted-input probe. | Phase 8 explicitly stopped after its one actual attempt. Restarting the same gate would bypass that stop. | Do not retry in v2.2. |

## Technical and product findings

- The current public contract already represents frame work, eight logical input bits, indexed pixels, interleaved S16 audio, channel count, bounded output and dynamic media extent. A frame-level DMG profile does not require a new API.
- GabbaBoy v0.3.0's header describes DMG-CPU-B and CGB-CPU-E separately, outputs 160x144 DMG shade bytes, supports frame-timed run budgets and eight logical buttons, and emits stereo 48 kHz audio. The release specifically says CGB game-level evidence is absent; this milestone selects DMG only.
- `audio_capacity_samples`, `max_audio_samples_per_call`, and `audio_produced_samples` have only been exercised with mono profiles. Their scalar-value interpretation will be made explicit in the contract and verified using stereo output; current mono counts remain identical.
- A generated homebrew ROM avoids commercial content and upstream fixture rights. Its display/input/audio behavior must make an independent literal consumer oracle practical; if not, adjust the fixture design without copying copyrighted ROM bytes.
- A static source dependency is justified by its size and canonical ownership. Copying the emulator would create a second implementation to maintain without improving the dependency surface.

## Research sources

- [GabbaBoy v0.3.0 release and release receipts](https://github.com/szTheory/gabbaboy/releases/tag/v0.3.0)
- [GabbaBoy v0.3.0 public C header](https://github.com/szTheory/gabbaboy/blob/v0.3.0/include/gabbaboy/gabbaboy.h)
- [GabbaBoy v0.3.0 support limits](https://github.com/szTheory/gabbaboy/blob/v0.3.0/docs/support/v0.3.0.md)
- [GabbaBoy v0.3.0 license](https://github.com/szTheory/gabbaboy/blob/v0.3.0/LICENSE)
- Local API and adapter seams: [public LibFuturo API](../../../include/libfuturo/libfuturo.h), [contract](../../../docs/contract.md), [Nesturbator adapter](../../../src/nesturbator_adapter.c), and [Muhtari adapter](../../../src/muhtari_adapter.c).
- Cross-project comparison: [next-milestone ecosystem context](../../../../docs/coordination/next-milestone-ecosystem-context-2026-11-02.md).

## Recommendation and confidence

Proceed with one vertical DMG profile qualification through the public source and relocated installed consumers. Keep the public contract frame-granular. Define stereo counts as interleaved scalar channel values and test that contract explicitly. The exact-source probe passed, establishing the generated-ROM oracle, startup/cadence, stereo bounds, STOP wake and bounded instruction-tail behavior; confidence is high in those facts and medium in the remaining adapter/package integration effort.

## Closeout

The selected profile and generated ROM passed source and relocated installed-consumer qualification on local macOS arm64. All seven requirements and the one phase passed; see the [phase verification](phases/01-dmg-public-consumer-qualification/01-VERIFICATION.md), [integration audit](phases/01-dmg-public-consumer-qualification/01-INTEGRATION.md), and [v1.0 milestone audit](milestones/v1.0-MILESTONE-AUDIT.md). Hosted CI and other targets remain unqualified. The SDK/static-core package contains no user-facing app bundle, so there was nothing to install in `~/Applications`. No software release, tag, or publication was selected.
