# Roadmap: libfuturo browser host

## Overview

v2.2 qualifies one exact Firefox release on Linux/amd64 through the existing relocated Muhtari v0.12.0/API 8 browser consumer. First preserve both profiles and all eight behavioral outcomes through Firefox's WebDriver BiDi route; then make the exact qualification evidence, recurring CI route and public guidance agree. Chrome's existing route stays intact. This is a browser-engine expansion with no new runtime dependency, public API/ABI, core, profile or save-schema change.

## Milestones

- 🚧 **v2.2 Firefox Browser Host Qualification** — Phases 8–9 (selected 2026-11-12; not started). [Milestone context](milestones/v2.2-MILESTONE-CONTEXT.md) and [requirements](REQUIREMENTS.md) own scope. Exact Firefox/driver/runtime pins are selected during Phase 8 planning; hosted source/ref/workflow binding remains pending. No release, tag or publication is selected.
- ✅ **v2.1 PAL Playback in the Browser Host** — Phases 6–7 (completed 2026-11-12; local qualification passed; hosted exact-source qualification and branch-protection enforcement remain unverified). See the [archived roadmap](milestones/v2.1-ROADMAP.md), [requirements](milestones/v2.1-REQUIREMENTS.md), [audit](milestones/v2.1-MILESTONE-AUDIT.md), and [integration check](v2.1-INTEGRATION.md). No software release, tag or publication.
- ✅ **v2.0 Browser Battery Save Persistence** — Phases 4–5 (completed 2026-11-11; local qualification passed; current-source hosted execution and branch-protection enforcement remain unverified). See the [roadmap archive](milestones/v2.0-ROADMAP.md) and [audit](milestones/v2.0-MILESTONE-AUDIT.md).
- ✅ **v1.9 Browser Host Real-Core Proof** — Phases 1–3 (completed 2026-11-10; candidate, not released). See the [roadmap archive](milestones/v1.9-ROADMAP.md) and [audit](milestones/v1.9-MILESTONE-AUDIT.md).

## Phases

- [ ] **Phase 8: Firefox Consumer and Scenario Parity** - Run the relocated NTSC/PAL consumer and all eight existing scenario outcomes through one pinned Firefox BiDi route.
- [ ] **Phase 9: Firefox Evidence, CI and Qualification Guidance** - Bind exact artifacts and execution identities, preserve fail-closed recurring Chrome/Firefox checks, and describe their separate qualification limits.

<details>
<summary>✅ v2.1 PAL Playback in the Browser Host (Phases 6–7) — completed 2026-11-12</summary>

- [x] Phase 6: Multi-Profile Browser Consumer (3/3 plans) — selected NTSC/PAL through one relocated consumer with profile-correct output, timing, audio and save boundaries.
- [x] Phase 7: PAL Browser Qualification and Guidance (3/3 plans) — eight exact-source pinned-Chrome scenarios, save compatibility proof and aligned guidance.

</details>

<details>
<summary>✅ v2.0 Browser Battery Save Persistence (Phases 4–5) — completed 2026-11-11</summary>

- [x] Phase 4: Browser Battery Save Lifecycle (3/3 plans)
- [x] Phase 5: Browser Save Qualification and Guidance (3/3 plans)

</details>

<details>
<summary>✅ v1.9 Browser Host Real-Core Proof (Phases 1–3) — completed 2026-11-10</summary>

- [x] Phase 1: Muhtari Emscripten Package and Consumer (2/2 plans)
- [x] Phase 2: Real Browser Host (3/3 plans)
- [x] Phase 3: Browser Qualification and Linux CI (5/5 plans)

</details>

## Phase Details

### Phase 8: Firefox Consumer and Scenario Parity

**Goal**: A host integrator can use the same relocated browser host interface and verify its existing NTSC/PAL behavior through one exact Firefox release on Linux/amd64 without losing Chrome's route.
**Depends on**: Phase 7 (completed v2.1 installed consumer and eight-scenario Chrome baseline)
**Requirements**: HOST-10, VERIFY-05
**Success Criteria** (what must be TRUE):
  1. A host integrator can load the relocated Muhtari v0.12.0/API 8 consumer in the selected Firefox release on Linux/amd64 and select both existing NTSC and PAL profiles through the public LibFuturo boundary.
  2. The Firefox consumer preserves the profile-correct rendering and cadence, trusted audio activation and PCM behavior, focused input, lifecycle cleanup, and existing save/restore/refusal behavior established by Chrome; engine-specific automation does not replace the independent product oracles.
  3. The unfiltered Firefox route executes all eight existing browser scenarios with their negative controls in one attempt and reports failure for a failed, missing, skipped or cancelled scenario, with no automatic retries or smoke-only qualification.
  4. The existing Chrome route still exercises its original full behavior and independent oracles after Firefox automation is added; both routes consume the same relocated package/profile set.
**Plans**: 0/3 plans executed
- [ ] 08-01-PLAN.md
- [ ] 08-02-PLAN.md
- [ ] 08-03-PLAN.md
**UI hint**: yes

**Planning constraints**: Select and bind the exact Firefox release, compatible driver, Node runtime and Linux/amd64 execution image before execution. Prefer Node built-ins and a focused BiDi adapter; justify any test-only dependency with concrete reliability or maintenance benefit and add no runtime dependency. If preserving the eight oracles requires fragile or disproportionate machinery, record the limitation and stop before weakening coverage. Source implementation and permitted local checks may proceed while hosted binding is pending.

### Phase 9: Firefox Evidence, CI and Qualification Guidance

**Goal**: A host integrator can distinguish reproducible exact-version Firefox qualification from incomplete or hosted-unbound evidence, alongside the preserved Chrome qualification row.
**Depends on**: Phase 8
**Requirements**: VERIFY-06, CI-02, DOC-04
**Success Criteria** (what must be TRUE):
  1. A reviewer can trace a Firefox result to the exact LibFuturo source/build, Muhtari release/source, selected profile/configuration, generated fixture, relocated consumer and served-artifact digests, Firefox/driver versions, Linux/amd64 execution image, all eight scenario results, and final validator result.
  2. The final validator rejects missing, failed, skipped, cancelled, mismatched or stale evidence; deliberate invalid evidence cannot produce an accepted qualification result.
  3. The canonical browser package route and recurring Linux CI configuration run the full Firefox qualification while preserving Chrome's existing route. A hosted pass is accepted only when its tested source commit, authorized ref, selected workflow and artifacts match; absent binding remains visibly pending and is never counted as a hosted pass.
  4. A host integrator can read guidance identifying the separate exact pinned Chrome and Firefox qualification rows, verified NTSC/PAL profiles, targets and evidence status, including any pending hosted gate, without inferring Safari, mobile, hardware or general browser/OS portability support.
**Plans**: TBD

**Execution constraints**: Reuse shared package-build stages where supported by the canonical route; do not duplicate builds or introduce retries, broad caching or sharding without measured justification. Before any hosted dispatch, establish the exact source/ref/workflow mapping under the standing workflow policy. Preserve that external gate if unavailable, continue independent source work, and leave hosted qualification pending. No software release, tag, publication, sibling-repository operation or hardware run is selected.

## Progress

**Execution order:** Phase 8 → Phase 9. Pending hosted source/ref binding does not block independent source implementation or permitted local verification.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 8. Firefox Consumer and Scenario Parity | 0/3 | Planned     | - |
| 9. Firefox Evidence, CI and Qualification Guidance | 0/TBD | Not started | - |

**Coverage:** All 5 v2.2 requirements map to exactly one phase: HOST-10 and VERIFY-05 → Phase 8; VERIFY-06, CI-02 and DOC-04 → Phase 9. No orphaned or duplicated requirements. Qualification remains unrun until execution evidence is recorded.
