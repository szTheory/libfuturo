# Roadmap: libfuturo

## v1.0 — Game Boy DMG Profile Qualification — completed 2026-11-12

**Workstream:** `gabbaboy`  
**Selected:** 2026-11-12  
**Scope:** One optional/default-off local macOS arm64 DMG-CPU-B profile through source and relocated installed LibFuturo consumers.

## Overview

A host integrator can opt into one GabbaBoy DMG profile, load a project-owned generated ROM, advance frames with logical input, and receive bounded indexed pixels and native stereo PCM through the existing public API. The default package remains free of the optional core. The same behavior must work from a relocated installed package, with exact source/artifact identity, refusal controls, existing-profile regressions and accurate guidance. These requirements form one vertical qualification outcome; a separate packaging, test or documentation phase would leave that outcome incomplete.

The selected dependency is GabbaBoy v0.3.0 source `a3f3390451f9a893aa47475f15a722ada86daaa6`, built as a static C core with its MIT and required third-party notices. The [milestone context](MILESTONE-CONTEXT.md), [archived requirements](milestones/v1.0-REQUIREMENTS.md), and [research](research/v1.0-SUMMARY.md) own the decision and evidence limits.

## Phases

- [x] **Phase 1: DMG Public Consumer Qualification** - Qualified one exact-source DMG profile, its generated-ROM behavior and refusal boundaries through source and relocated installed consumers while preserving existing profiles.

## Phase Details

### Phase 1: DMG Public Consumer Qualification

**Goal**: A host integrator can use one explicitly selected GabbaBoy DMG-CPU-B profile through public LibFuturo source and installed artifacts, with predictable frame/input/output behavior and truthful local qualification limits.
**Depends on**: Nothing (first phase in this independent workstream; existing profile and packaging paths are the regression baseline)
**Requirements**: PROFILE-01, PROFILE-02, PROFILE-03, CONS-01, COMPAT-01, CI-01, DOC-01
**Success Criteria** (what must be TRUE):
  1. A consumer can query `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` and identify the exact released core/source, supported eight-button mask, frame work and timing rules, 160x144 `LF_VIDEO_INDEX8` shades, 48 kHz interleaved stereo S16 audio, applicable bounds and supported capabilities without inferring CGB or persistence support.
  2. Separate source-build and relocated installed consumers can load the same project-generated lawful ROM, apply input at advance start, advance one documented frame interval at a time and match independent literal pixel/audio/progress assertions. Output remains caller-owned; audio capacities, maxima and produced counts count scalar channel samples in interleaved order and preserve complete stereo pairs.
  3. A consumer can distinguish malformed and unsupported profile/content/operation requests from output-capacity and work-limit failures; the specified rejected loads and preflight failures preserve the live continuation, guest progress and caller output spans. Deliberate boundary and wrong-oracle controls cannot pass as a valid route.
  4. The existing canonical check path requires the new source and relocated-consumer results, rejects missing, failed or unexpectedly skipped proof, and passes the applicable existing Nesturbator, Muhtari API 7/default-off and API 8 NTSC/PAL regressions without a public struct/ABI change or another workflow job. Accepted results identify the exact tested source, fixture, build and installed artifacts.
  5. An integrator can read the profile and audio-count guidance, retain the required dependency/fixture notices, and distinguish the verified local macOS arm64 route from unrun targets and excluded capabilities; the guide makes no CGB, snapshot, battery-persistence, sub-frame-input, browser, hardware or broader platform claim.
**Plans**: 6/6 complete
- [x] 01-01-PLAN.md — exact-source feasibility passed
- [x] 01-02-PLAN.md — opt-in DMG adapter, source consumer, default-off refusal, and contract checks passed
- [x] 01-03-PLAN.md — eight-button, STOP, refusal/boundary, overflow, and wrong-oracle routes passed
- [x] 01-04-PLAN.md — relocated installed consumer, default-off artifacts, and package/source substitution controls passed
- [x] 01-05-PLAN.md — canonical source/installed evidence integration and mutation controls passed
- [x] 01-06-PLAN.md — final local compatibility route and documentation passed

**Planning constraints**:

- Keep GabbaBoy default-off, matching the optional Muhtari dependency policy; explicitly enable it in the canonical qualification build and test that the default package does not leak the core.
- Begin with a focused exact-source build and adapter/fixture feasibility slice. Establish precise frame cadence/startup, stereo sample bounds, instruction overshoot, STOP wake, and early-stop behavior before publishing profile declarations; research or a prototype must settle these facts rather than inventing values.
- Keep `LF_TIME_FRAME` and `LF_INPUT_AT_ADVANCE_START`. Translate the pending logical mask at the core's current guest time, including press-edge then STOP_WAKE ordering; do not expose half-dot or timestamped-input APIs, or reuse the NES-specific tick unit for GabbaBoy. The selected frame budget is 140,448 half-dots; the bootless first VBlank at 131,328 half-dots and any completion/early-stop caveat must remain visible in the profile and results.
- Preserve native stereo without a mixdown. Clarify scalar sample-count semantics in the existing contract/declarations and test both channel ordering and capacity arithmetic without changing public struct layout or current mono values.
- Use project-owned generated ROM source with a concise provenance record and an independent consumer oracle. A core-versus-adapter comparison alone does not establish the oracle or hardware accuracy.
- Reuse current CMake/CTest, installed-package isolation, required-result controls and canonical commands. Select focused development checks, then run the final relevant canonical compatibility routes after the last relevant source change. Run checks in the background and keep all observable acceptance agent-owned; no maintainer UAT is required.
- Keep the current workflow/job topology and actual time bounds. Record added setup/build/test cost before proposing caching, sharding, parallel jobs or time-limit changes. Hosted execution remains unrun until an authorized exact source/ref/workflow mapping exists; that mapping is not a milestone entry gate or a local qualification substitute.
- No CGB/RGB555, public ABI/struct expansion, sub-frame/half-dot API, RTC wall-time catch-up, battery persistence, snapshots, Linux/Windows/browser/hardware qualification, package-manager/runtime dependency, software release/tag/publication, upstream CI or sibling-repository operation is selected.

## Requirement Coverage

| Requirement | Owning phase | Acceptance focus |
|-------------|--------------|------------------|
| PROFILE-01 | Phase 1 | Explicit profile/configuration identity, formats, timing, limits and capabilities |
| PROFILE-02 | Phase 1 | Generated-ROM frame/input/output behavior and caller ownership |
| PROFILE-03 | Phase 1 | Refusal, bounds and live-state/output preservation |
| CONS-01 | Phase 1 | Independent source and relocated installed public consumers |
| COMPAT-01 | Phase 1 | Existing profiles and public ABI preserved; excluded claims remain excluded |
| CI-01 | Phase 1 | Mandatory fail-closed canonical results with existing workflow topology |
| DOC-01 | Phase 1 | Exact profile/audio semantics, rights and truthful local evidence limits |

All 7 requirements map to exactly one phase. The final source and relocated-installed routes, required-result validator, default-off/package substitution controls, and compatibility routes passed. See [phase verification](phases/01-dmg-public-consumer-qualification/01-VERIFICATION.md), [Nyquist validation](phases/01-dmg-public-consumer-qualification/01-VALIDATION.md), [security audit](phases/01-dmg-public-consumer-qualification/01-SECURITY.md), [integration audit](phases/01-dmg-public-consumer-qualification/01-INTEGRATION.md), and [milestone audit](milestones/v1.0-MILESTONE-AUDIT.md).

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. DMG Public Consumer Qualification | 6/6 | Complete — local macOS arm64 qualification passed | 2026-11-12 |

**Next command:** `$gsd-new-milestone --ws gabbaboy` — define a new Gabbaboy outcome when one is selected; v1.0 is closed.
