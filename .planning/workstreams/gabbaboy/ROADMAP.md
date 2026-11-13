# Roadmap: libfuturo

## v1.1 — CGB-CPU-E Profile Qualification

**Workstream:** `gabbaboy`  
**Selected:** 2026-11-13
**Scope:** One optional/default-off GabbaBoy v0.3.0 CGB-CPU-E software profile through public source and relocated installed consumers on local macOS arm64.

## Overview

A host integrator can select a distinct CGB-CPU-E profile, load project-owned generated content, advance frames with logical input, and receive bounded RGB24 video and native stereo PCM through LibFuturo's existing API. The profile follows the pinned core's header-selected native CGB or DMG-compatibility mode and converts completed RGB555 pixels with the documented channel expansion. The same behavior must pass from a relocated installed package with independent fixture-derived oracles, refusal controls and exact source/artifact identity.

The selected dependency remains GabbaBoy v0.3.0 source `a3f3390451f9a893aa47475f15a722ada86daaa6`. The [milestone context](MILESTONE-CONTEXT.md) owns the selection and claim limits; [requirements](REQUIREMENTS.md) own the ten accepted behaviors. Completed DMG qualification remains in the [v1.0 archive](milestones/v1.0-ROADMAP.md). Source implementation, fixture proof, package proof, regressions and guidance form one vertical outcome; none is a separate delivered feature.

## Phases

- [ ] **Phase 2: CGB Public Consumer Qualification** - Qualify the selected CGB-CPU-E profile, its generated-content RGB/input/audio behavior and failure boundaries through source and relocated installed consumers while preserving the DMG and existing-core routes.

## Phase Details

### Phase 2: CGB Public Consumer Qualification

**Goal**: A host integrator can use one explicitly selected GabbaBoy CGB-CPU-E software profile through public LibFuturo source and installed artifacts, with correct RGB24 conversion, predictable frame/input/audio behavior and truthful local qualification limits.
**Depends on**: Completed v1.0 Phase 1 DMG qualification (existing adapter, optional dependency, package and evidence paths are the regression baseline)
**Requirements**: PROFILE-04, PROFILE-05, PROFILE-06, OUTPUT-01, OUTPUT-02, OUTPUT-03, CONS-02, COMPAT-02, CI-02, DOC-02
**Success Criteria** (what must be TRUE):
  1. A consumer can query and create `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` and identify the exact pinned model/source/build, frame-level logical input, 160x144 R/G/B-byte `LF_VIDEO_RGB24` output with minimum stride 480, stereo S16 audio, cadence, extents, limits and capabilities without a public ABI or enum change.
  2. Source and relocated installed public consumers can load the generated native-CGB and DMG-compatibility fixtures, observe header-selected behavior, advance documented frame intervals with selected input, and match independent literal RGB-channel, progress and stereo-output assertions while retaining caller ownership and complete audio pairs.
  3. A consumer can distinguish invalid, unsupported and over-limit requests from insufficient output capacity; rejected replacement loads and contract-defined preflight failures preserve live continuation and caller spans. Wrong-color, wrong-mode, wrong-count, identity and buffer-bound controls cannot pass as valid proof.
  4. The canonical route requires matching CGB source and relocated installed evidence, rejects missing or stale identity/result records, and passes default-off, existing DMG, API 7 and Muhtari API 8 NTSC/PAL regressions with the existing dependency and CI job topology.
  5. An integrator can read the profile and support guidance, reproduce the selected local route, retain fixture/dependency rights and notices, and distinguish generated-fixture software-model evidence from unqualified CGB games, hardware, perceptual fidelity, persistence, snapshots, browser and other-platform behavior.
**Plans**: TBD

**Planning constraints**:

- Keep GabbaBoy optional and default-off, preserve `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, and add no public struct/ABI change, new enum value, production/test dependency or workflow job.
- Start with a focused exact-source fixture/adapter feasibility slice. Establish the CGB profile's startup/frame timestamps, master-half-dot budget behavior, bounded instruction-tail/STOP/speed-switch behavior and stereo bounds before reusing DMG constants. Select and document the CGB content-admission matrix and limit explicitly; do not silently widen the existing DMG profile.
- Preserve the pinned core's ROM-header mode selection. Exercise generated native-CGB and DMG-compatibility cases and an unsupported execution-mode case; probe and validate profile/content restrictions before committing a replacement load. Keep battery persistence, RTC catch-up and snapshots unsupported.
- Stage aligned native-endian RGB555 values privately and expand each five-bit channel with `(c << 3) | (c >> 2)` into R/G/B bytes. Apply no perceptual correction. Validate stride, byte extent, arithmetic and capacity before guest work, and check row padding/tails with independent colors that detect channel-order and expansion errors.
- Keep frame work as `LF_TIME_FRAME`, input at advance start, and native 48 kHz interleaved stereo S16 output with scalar channel-sample counts and complete pairs. Use only pinned source semantics; do not infer hardware accuracy or finer-time input.
- Use project-owned generated source with recorded rights/digests and a fixture-derived literal oracle. A native-core-versus-adapter comparison may diagnose a seam but cannot replace the independent oracle or establish gameplay/hardware support.
- Reuse the current source consumer, installed-package isolation, required-result validator and negative-control patterns. Bind exact source/build, fixture, selected profile/mode, package and reports; an installed proof must run without checkout/build reachability.
- Run focused background checks during development, then one final relevant `scripts/check.sh` route and the required `scripts/check-muhtari-api8.sh` compatibility route after the final relevant change. Repeat only for a new change, failure or unresolved concern; all selected acceptance is agent-verifiable.
- Keep actual time bounds and record incremental setup/build/test cost. Current timing evidence does not justify cache, sharding, concurrency or topology changes. A hosted run is not selected and cannot be dispatched without exact tested-source/ref/workflow binding.
- No CGB game-level, physical hardware, perceptual color/audio, battery/RTC persistence, snapshot, sub-frame, browser, Linux, Windows or hosted claim is selected. No app bundle, Applications install, software release, tag, publication or sibling-repository operation is part of this phase; assess release suitability at milestone close.

## Requirement Coverage

| Requirement | Owning phase | Acceptance focus |
|-------------|--------------|------------------|
| PROFILE-04 | Phase 2 | Explicit CGB profile/configuration, pinned identity, semantics and bounds |
| PROFILE-05 | Phase 2 | Existing RGB24 format, byte layout, stride and cadence without ABI changes |
| PROFILE-06 | Phase 2 | Header-selected CGB/compatibility behavior and unsupported-mode rejection |
| OUTPUT-01 | Phase 2 | Independent RGB555 expansion and caller-span boundaries |
| OUTPUT-02 | Phase 2 | Fixture-derived frame/input/stereo behavior through the public source consumer |
| OUTPUT-03 | Phase 2 | Status, refusal, preflight continuation and output preservation |
| CONS-02 | Phase 2 | Matching source and relocated installed public-consumer proof |
| COMPAT-02 | Phase 2 | Default-off, DMG, API 7 and API 8 NTSC/PAL regressions |
| CI-02 | Phase 2 | Required canonical results and identity rejection with current topology |
| DOC-02 | Phase 2 | Exact profile/conversion/rights guidance and truthful local evidence limits |

All 10 requirements map to exactly one phase. No requirement is orphaned or duplicated. Implementation and qualification remain unrun.

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 2. CGB Public Consumer Qualification | 0/TBD | Not started — ready for discussion and planning | - |

**Next command:** `$gsd-discuss-phase 2 --ws gabbaboy` — settle the phase's concrete admission, fixture and adapter choices, then plan the single vertical qualification route.
