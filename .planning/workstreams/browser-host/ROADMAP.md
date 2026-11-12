# Roadmap: libfuturo

## Milestones

- ✅ **v1.9 Browser Host Real-Core Proof** — Phases 1–3 (completed 2026-11-10; candidate, not released). See the [roadmap archive](milestones/v1.9-ROADMAP.md) and [audit](milestones/v1.9-MILESTONE-AUDIT.md).
- ✅ **v2.0 Browser Battery Save Persistence** — Phases 4–5 (completed 2026-11-11; local qualification passed; current-source hosted execution and branch-protection enforcement remain unverified). See the [roadmap archive](milestones/v2.0-ROADMAP.md) and [audit](milestones/v2.0-MILESTONE-AUDIT.md).
- 🚧 **v2.1 PAL Playback in the Browser Host** — Phases 6–7 (selected 2026-11-12; Phase 6 verified 2026-11-12; Phase 7 qualification pending).

## Overview

A browser user can explicitly choose the existing Muhtari NTSC profile or the released PAL profile through one relocated public LibFuturo consumer. The package and host must use truthful profile identities, dimensions, rational cadence, audio bounds and save capabilities. The Muhtari v0.12.0 upgrade also needs an explicit save-compatibility proof: old same-content v0.11.1 records are refused and preserved, while the user can start without saving or explicitly delete the incompatible row before creating a new save.

Two phases follow the delivery boundary between a functioning profile-aware consumer and final qualification of that consumer. Standard granularity does not justify more phases for seven requirements. Phase numbering continues from v2.0 Phase 5.

## Phases

<details>
<summary>✅ v1.9 Browser Host Real-Core Proof (Phases 1–3) — completed 2026-11-10</summary>

- [x] Phase 1: Muhtari Emscripten Package and Consumer (2/2 plans)
- [x] Phase 2: Real Browser Host (3/3 plans)
- [x] Phase 3: Browser Qualification and Linux CI (5/5 plans)

</details>

<details>
<summary>✅ v2.0 Browser Battery Save Persistence (Phases 4–5) — completed 2026-11-11</summary>

- [x] Phase 4: Browser Battery Save Lifecycle (3/3 plans)
- [x] Phase 5: Browser Save Qualification and Guidance (3/3 plans)

</details>

### v2.1 — PAL Playback in the Browser Host

- [x] **Phase 6: Multi-Profile Browser Consumer** - A user can select and run the explicit NTSC or PAL profile through one installed browser package with profile-correct output and save availability.
- [ ] **Phase 7: PAL Browser Qualification and Guidance** - The pinned Chrome route proves PAL behavior, old-build save refusal and current NTSC persistence, with strict evidence and accurate guidance.

## Accepted Boundaries

- Pin released Muhtari v0.12.0/API 8 at `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`. One web artifact declares and fingerprints the ordered pairs `muhtari-ntsc-v2` / `muhtari-ntsc-battery-diagnostic` and `muhtari-pal-v1` / `muhtari-pal-joystick-default`. Do not change the public LibFuturo API or introduce separate profile builds.
- Keep a visibly labeled native profile selector with NTSC as the default. Validate the selected public profile/configuration before reading content or advancing the guest; do not infer a region from filenames or bytes. A profile change requires fresh content/session state.
- PAL uses 320x292 INDEX8 video, 3,546,894/71,051 fps, 48 kHz mono S16 and a 962-sample maximum. Verify the full raster and independent generated-fixture audio/timing expectations. Do not infer hardware calibration, pixel aspect ratio or retail-game compatibility.
- PAL battery saves and machine snapshots remain unsupported. The host shows unavailable save controls and bypasses media-copy, save identity construction, restore lookup and IndexedDB access. Keep the existing NTSC persistence and lifecycle behavior as regression obligations.
- IndexedDB remains keyed by content digest and validates the full exact build/profile identity. Same-content v0.11.1 rows are found and refused after the v0.12.0 upgrade, remain intact until explicit deletion, and block replacement. Preserve the existing start-without-saving choice. Do not silently migrate, overwrite or delete them.
- Reuse the existing project-generated A78 fixture for deterministic output and the exact licensed battery diagnostic for NTSC persistence. Keep media bytes, filenames, paths and content digests out of requests, URLs, reports and logs; only the content digest may appear in local IndexedDB identity metadata.
- Qualify only Chrome for Testing Headless Shell 157.0.8103.50 on Linux/amd64 through the relocated installed consumer, the existing `./scripts/check-browser-package.sh` command and the existing single Linux workflow/job. Keep the Emscripten image, Node/CDP harness and native regression gates. Add no dependency, browser row, duplicate job, scenario retry or speculative cache/shard/timeout change.
- Use focused checks during development and one final unfiltered canonical route after the final relevant source is committed. Bind the report to exact source/build, package/profile set, selected profile, fixture, browser and served artifacts. Agent-run checks cover acceptance; no maintainer UAT is planned.
- Hosted execution requires an authorized remote ref containing the exact tested source and selected workflow. That mapping is currently absent. Record hosted results as pending until it exists; local Docker execution does not establish a hosted result. The gate does not block local implementation or independent work, and unchanged remote discovery must not be repeated.
- Machine-state/core-profiles native Linux gates and the Nesturbator v1.3 release gate remain independent. No sibling-repository operations, hardware run or software publication is selected. At milestone close assess release suitability against the exact artifact gates; do not infer a release from OpenGSD milestone completion.

## Phase Details

### Phase 6: Multi-Profile Browser Consumer

**Goal**: A browser user can explicitly select NTSC or PAL through one relocated public consumer and receive the selected profile's correct display, timing, audio and save availability without stale session state.
**Depends on**: v2.0 Phase 5 and the locally verified core-profiles PAL public contract; its native Linux/hosted gate is not an entry condition
**Requirements**: BUILD-04, HOST-06, HOST-07, HOST-08
**Success Criteria** (what must be TRUE):
  1. A downstream consumer resolves one relocated web package pinned to Muhtari v0.12.0 whose package/build identity declares the exact ordered NTSC and PAL profile/configuration pairs, and can query each pair through the public API.
  2. A user sees a visibly labeled native NTSC/PAL selector with NTSC selected initially. The chosen pair is validated before file reads or guest advancement, and changing it cannot retain a prior profile's loaded content, callbacks, output buffers or save state.
  3. A PAL session presents all 320x292 pixels and produces the selected profile's exact rational frame cadence and bounded 48 kHz mono S16 output, including the first and steady sample intervals; its canvas/image storage, pacing and audio limits follow validated PAL metadata.
  4. A PAL user sees that battery saves are unavailable, save controls remain unavailable, and the session makes no media-copy or IndexedDB calls. Browser machine snapshots remain unsupported.
  5. The same artifact still runs the existing NTSC input, video, audio and lifecycle behavior against the new exact core build; profile selection does not weaken the pre-existing NTSC save path.

**Plans**: 3/3 plans executed; all five phase truths passed goal-backward verification on 2026-11-12. See [Phase 6 verification](phases/06-multi-profile-browser-consumer/06-VERIFICATION.md).
- [x] 06-01-PLAN.md
- [x] 06-02-PLAN.md
- [x] 06-03-PLAN.md
**UI hint**: yes

**Execution boundary**: Deliver the complete package/consumer/host behavior with focused automated evidence, including explicit selection and capability boundaries. Reuse existing public APIs and test patterns. Phase 7 adds final canonical PAL qualification, the old-build save compatibility scenario and aligned guidance; it must not require a second profile package or a duplicate PAL host.

### Phase 7: PAL Browser Qualification and Guidance

**Goal**: The maintainer can reproduce the exact NTSC/PAL browser journeys and assess save compatibility from strict current-source evidence and accurate user guidance.
**Depends on**: Phase 6
**Requirements**: HOST-09, VERIFY-04, DOC-03
**Success Criteria** (what must be TRUE):
  1. The canonical relocated-consumer route runs PAL in the pinned Chrome row with the generated fixture and independently verifies the complete raster, rational cadence, bounded PCM and zero PAL media-copy/IndexedDB activity; it also retains the existing NTSC playback, lifecycle and save/reload scenarios against Muhtari v0.12.0.
  2. A same-content v0.11.1 NTSC save is found and refused because its exact build identity differs; the stored row stays unchanged through refusal and start-without-saving. Explicit user deletion removes only the selected incompatible row, after which a new v0.12.0 NTSC save can be persisted and restored after an orderly reload.
  3. Final reports separately identify the declared package profile set and the profile exercised by each scenario, bind exact source/build, fixture, browser and served artifacts, and reject missing, failed, skipped, cancelled or mismatched required results without scenario retry.
  4. The existing single Linux browser job still invokes the same canonical command with no new dependency or job. Actual hosted execution is attempted only after exact authorized source/ref/workflow binding; absent binding remains visibly pending and cannot be reported as passing CI or a release gate.
  5. Browser guidance explains profile choice, exact identities and PAL bounds, unavailable PAL saves/snapshots, the preserved incompatible v0.11.1 row and explicit user choices, and the one pinned browser/target evidence limit without broader hardware, gameplay, browser or portability claims.

**Plans**: 3/3 plans executed
**Wave 1**
- [x] 07-01-PLAN.md — Runtime-selected profile evidence and strict negative controls

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 07-02-PLAN.md — Historical-save refusal, non-persistent play, selected deletion and current-save reload

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 07-03-PLAN.md — Source-bound guidance and final exact-source canonical qualification

**Validation strategy**: [07-VALIDATION.md](phases/07-pal-browser-qualification-and-guidance/07-VALIDATION.md) maps every task to fast contracts, focused browser evidence and final canonical acceptance. All three plan results and the final local route are recorded in their summaries/evidence; independent goal-backward phase verification remains next, and hosted execution remains pending its exact source/ref/workflow gate.

**Verification boundary**: Run acceptance at the actual relocated public consumer and pinned browser seam with intentional negative controls, then one final unfiltered canonical run after the final relevant committed source. Reuse the existing NTSC IndexedDB controls and report validators. Measure route stages before proposing performance changes; current historical timings do not justify extra infrastructure. Keep unrun hosted qualification distinct from passing local evidence and record its exact gate at close.

## Coverage

All seven v2.1 requirements are assigned exactly once. Phase 6 delivers the selectable profile-aware package/consumer; Phase 7 qualifies the final journeys, save compatibility and guidance. See [requirements traceability](REQUIREMENTS.md#traceability).

| Requirement | Phase |
|---|---|
| BUILD-04 | Phase 6 |
| HOST-06 | Phase 6 |
| HOST-07 | Phase 6 |
| HOST-08 | Phase 6 |
| HOST-09 | Phase 7 |
| VERIFY-04 | Phase 7 |
| DOC-03 | Phase 7 |

## Progress

| Phase | Plans Complete | Status | Completed |
|---|---|---|---|
| 6. Multi-Profile Browser Consumer | 3/3 | Complete | 2026-11-12 |
| 7. PAL Browser Qualification and Guidance | 3/3 | In Progress | - |

---
*Created: 2026-11-12 for v2.1 in the browser-host workstream; standard granularity and sequential phase numbering continue from v2.0 Phase 5.*
