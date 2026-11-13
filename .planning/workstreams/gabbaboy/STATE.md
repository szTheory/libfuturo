---
gsd_state_version: "1.0"
milestone: v1.1
milestone_name: CGB-CPU-E Profile Qualification
current_phase: 2
current_phase_name: CGB Public Consumer Qualification
status: planning
stopped_at: Phase 2 context gathered
last_updated: "2026-11-13T04:57:02.692Z"
last_activity: 2026-11-13
last_activity_desc: v1.1 roadmap maps all ten requirements to one vertical phase
state_head: 07035dbcd3d79a31924f55f243491133048e57c8
progress:
  total_phases: 1
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
workstream: gabbaboy
---

# Project State

## Project Reference

See the shared [project](../../PROJECT.md) and [workflow](../../WORKFLOW.md), active [milestone context](MILESTONE-CONTEXT.md), [requirements](REQUIREMENTS.md), and [roadmap](ROADMAP.md). Completed DMG qualification is in the [v1.0 archive](milestones/v1.0-ROADMAP.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v1.1 Phase 2 will qualify the CGB-CPU-E software profile through source and relocated installed consumers on local macOS arm64. The accumulated implementation notes below describe completed v1.0 DMG work; they are historical, not CGB qualification.

## Current Position

Phase: 2 of 2 overall; first and only phase in v1.1 — CGB Public Consumer Qualification
Plan: —
Status: Roadmap ready; phase discussion and planning next
Last activity: 2026-11-13 — v1.1 roadmap maps all ten requirements to one vertical phase

Progress: [░░░░░░░░░░] 0%

## Performance Metrics

The final canonical route passed 51/51 CTests and 64/64 required results. Configure/build/CTest took 2/4/257 seconds; the three other relocated consumer routes took 36/25/24 seconds. The API 8 compatibility route passed 17/17 CTests with configure/build/install/CTest at 1/1/0/90.48 seconds. Earlier focused-check timings are retained in Plans 01–04. These local measurements do not establish a hosted CI bottleneck; no cache, sharding, or workflow-topology change was justified.

| Phase | Completed plans | Status |
|-------|-----------------|--------|
| 2 | 0/TBD | Not started; roadmap and ten requirements defined |

## Accumulated Context

### v1.0 implementation decisions (historical)

- Pin GabbaBoy v0.3.0 source `a3f3390451f9a893aa47475f15a722ada86daaa6`; build its static C core behind a default-off opt-in and preserve MIT/third-party notices. No stable binary ABI is assumed.
- Select only `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, local macOS arm64, frame work and advance-start logical input. Do not reuse the NES half-master tick enum for GabbaBoy.
- Preserve 160x144 INDEX8 shade values and native 48 kHz interleaved stereo; capacity/max/produced sample counts mean scalar channel values, with complete stereo pairs. Public struct layout and existing mono values remain unchanged.
- Translate button edges at the core's current guest time, then queue STOP_WAKE for a newly pressed control; do not latch GabbaBoy STOP as a permanent halt. Plan 01 confirmed the bootless first VBlank at 131,328 half-dots and the steady cadence at 262,144/4,389 frames/s.
- Execute a cumulative 140,448-half-dot frame budget across native calls. Carry only request-minus-consumed instruction tail, require tail <48 half-dots, and publish only when the fresh frame timestamp proves the cumulative interval; never synthesize public ticks.
- Keep source and relocated installed proof, lawful generated ROM, independent oracles, refusal/boundary controls, documentation and current-profile regressions in one phase. All observable verification is agent-owned.
- Plan 02 added and locally verified the opt-in production adapter/source consumer and a default-off public refusal test. The consumer checks the base generated fixture; all-eight-button, STOP, malformed-load, and boundary behavior remain for Plan 03.
- Plan 03 passed visible eight-button mapping, STOP/wake versus lockup, load and preflight preservation, arithmetic/audio/video boundaries, and deliberate wrong-oracle controls. These remain source-build evidence; the same surface must pass from a relocated install in Plan 04.
- Plan 04 installs only the selected static core, its public header, exact version/source metadata, and required notices. The relocated package passed the shared six-case consumer route while checkout/build paths were inaccessible; default-off, path, redirect, foreign-target, missing-artifact, source-override, and tampered-source controls passed. Evidence is in the [Plan 04 summary](milestones/v1.0-phases/01-dmg-public-consumer-qualification/01-04-SUMMARY.md) and final [Plan 06 installed report](milestones/v1.0-phases/01-dmg-public-consumer-qualification/evidence/plan06-canonical/installed-route.report).
- Plan 05 bound source and installed reports into the existing required-result validator and canonical `scripts/check.sh` path. Plan 06 passed the final canonical route and API 8 regression. There is no user-facing app bundle in this package qualification, so no Applications install or launch smoke was due.
- CGB, sub-frame APIs, RTC catch-up, persistence, snapshots, other-target/hosted qualification and release/tag/publication remain outside scope. Other workstreams retain their existing stops.

### v1.1 selected decisions

- Add `gabbaboy-cgb-v1` / `gabbaboy-cgb-default` using the already pinned GabbaBoy v0.3.0 CGB-CPU-E software model; keep the adapter optional/default-off and preserve the v1.0 DMG profile.
- Convert core RGB555 frames to existing `LF_VIDEO_RGB24`; do not change the public ABI or enum values. Use native CGB and DMG-compatibility generated fixtures, and do not infer game, physical hardware or perceptual accuracy.
- Keep battery persistence, RTC catch-up, snapshots, other targets, hosted qualification, and app release out of this milestone. Source/ref and notarization gates on other workstreams remain route-local.

### Pending Todos

The v1.1 Phase 2 discussion must settle the exact content-admission matrix, generated fixtures and the adapter's supported CGB mode boundary from the pinned source before planning implementation.

### Blockers/Concerns

- No CGB implementation or qualification check has run yet. No in-scope technical blocker is known; the RGB24 enum and pinned CGB-CPU-E API already exist.
- The NES provider receipt, machine-state Linux/hosted source-ref, Firefox one-attempt and macOS app source-mapping/notarization gates remain unchanged. Do not reopen them or let them block this profile work.
- CGB game-level compatibility, physical/perceptual accuracy, battery persistence, RTC catch-up, snapshots, browser and other-platform evidence are outside v1.1.
- The v1.0 archived aggregate retains its original generic fingerprint alias; the GabbaBoy route pair remains consistent and validator-checked. Quick 261112-fps makes future aggregate records use distinct Nesturbator battery-snapshot and GabbaBoy build-input keys. The historical evidence is unchanged.

### Quick Tasks Completed

| # | Description | Date | Commit | Status | Directory |
|---|---|---|---|---|---|
| 261112-fps | Clarify aggregate verification fingerprint scopes | 2026-11-12 | 0c3e462 | Verified | [261112-fps summary](./quick/261112-fps-clarify-verification-fingerprint-scopes/261112-fps-SUMMARY.md) |

## Session Continuity

Last session: 2026-11-13T04:57:02.672Z
Stopped at: Phase 2 context gathered
Resume file: .planning/workstreams/gabbaboy/phases/02-cgb-public-consumer-qualification/02-CONTEXT.md
**Next actor:** The orchestrator continues the selected workstream autonomously; no maintainer UAT is assigned.
**Next command:** `$gsd-discuss-phase 2 --ws gabbaboy` — settle concrete CGB admission, fixture and adapter choices, then plan source/installed qualification.
**Context durability:** v1.1 scope, ten pending requirements, one-phase roadmap and current position are saved in this workstream. v1.0 evidence remains archived; no CGB implementation, test, support or release result is claimed. The orchestrator owns review and commit of this roadmap.
