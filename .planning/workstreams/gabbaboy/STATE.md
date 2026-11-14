---
gsd_state_version: "1.0"
milestone: v1.3
milestone_name: GabbaBoy DMG MBC5 Battery-Backed Save Persistence
current_phase: 4
current_phase_name: DMG MBC5 Battery Save Consumer Proof
status: verifying
stopped_at: Plan 04-03 code and review complete; installed-consumer runtime is blocked by host Seatbelt profile application
last_updated: "2026-11-14T09:17:04.985Z"
last_activity: 2026-11-14
last_activity_desc: Plan 04-03 implementation and code review complete; relocated installed verification awaits a host that permits nested Seatbelt.
state_head: 5614048aa1a6f612195e9c22894628653e8419ee
progress:
  total_phases: 1
  completed_phases: 0
  total_plans: 4
  completed_plans: 3
  percent: 0
---

# Project State

## Project Reference

See the shared [project](../../PROJECT.md) and [workflow](../../WORKFLOW.md), the completed [v1.2 context](milestones/v1.2-MILESTONE-CONTEXT.md), [requirements](milestones/v1.2-REQUIREMENTS.md), [roadmap](milestones/v1.2-ROADMAP.md), and [audit](milestones/v1.2-MILESTONE-AUDIT.md). Earlier profile milestones remain archived in [v1.1](milestones/v1.1-ROADMAP.md) and [v1.0](milestones/v1.0-ROADMAP.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 4 — DMG MBC5 Battery Save Consumer Proof

## Current Position

Phase: 4 (DMG MBC5 Battery Save Consumer Proof) — EXECUTING
Plan: 3 of 4
Status: verifying
Progress: [░░░░░░░░░░] 0%
Last activity: 2026-11-14 — Plan 04-03 code and review complete; installed verification awaits a host that permits nested Seatbelt.


## Performance Metrics

Phase 3 Plans 03-01 through 03-05 are complete and archived. Independent verification passed all six observable truths and ten requirements; the three scope judgments are recorded against the prior approval in [03-UAT.md](milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-UAT.md). The latest `scripts/check.sh` run passed 60/60 CTests and 73/73 required results (410.65 seconds CTest); the sequential Muhtari API 8 route passed 17/17 CTests (100.70 seconds). Both bind to final source fingerprint `4d17e9c…`; exact route identities and artifacts are in [03-QUALIFICATION.md](milestones/v1.2-phases/03-dmg-battery-save-consumer-proof/03-QUALIFICATION.md). The security review closed all 15 threats and Nyquist validation covers all ten requirements. These local measurements do not establish a hosted CI bottleneck; no CI topology change was justified. Historical v1.1 metrics remain in the archived milestone.

| Phase | Completed plans | Status |
|-------|-----------------|--------|
| 3 | 5/5 | Complete — phase verification passed |

The completed Phase 2 metrics and evidence remain in the v1.1 archive; they are a regression baseline, not v1.2 acceptance.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 03 P01 | 33m | 2 tasks | 9 files |
| Phase 03 P02 | 36m | 2 tasks | 7 files |
| Phase 03 P03 | 101m | 3 tasks | 9 files |
| Phase 03 P04 | 96min | 2 tasks | 11 files |
| Phase 03 P05 | 40min | 2 tasks | 5 files |
| Phase 4 P1 | 16min | 2 tasks | 7 files |
| Phase 4 P02 | 36m | 3 tasks | 3 files |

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

### v1.2 accepted decisions

- The maintainer explicitly authorized the recommended scope on 2026-11-13 after the v1.1 audit/archive: one generated 32 KiB DMG-only MBC1 type `$03` / 8 KiB RAM battery route; host-owned save and orderly fresh-process restore; CGB battery media and RTC catch-up excluded.
- Keep `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` and existing public media operations; do not change public structs, enums, API revision, dependency pin, or CI topology. Preserve ROM-only DMG, CGB, default-off, API 7, and API 8 NTSC/PAL behavior.
- Keep guest media identity/generation separate from host content/profile/configuration identity, staged save replacement, and durable acknowledgment. The consumer's envelope is not a LibFuturo save-file format.
- Phase 3 is one vertical public-consumer outcome encompassing source behavior, independent fixture/media oracle, failed-save recovery, relocated artifacts, compatibility, and guidance. All ten requirements map exactly once to it.
- Use short focused preflights before long background native checks. Never change live checkout/build permissions for isolation; retain the per-process deny/scratch approach and native host cleanup rules.
- Source and installed evidence will be local macOS arm64 only. Hosted/other-platform, CGB persistence, RTC, snapshots, broad game/hardware, crash/power-loss, release/tag/publication, and sibling-repository operations remain outside this milestone.

### v1.3 accepted scope and constraints

- Qualify one generated 32 KiB DMG MBC5 type `$1B` cartridge with 8 KiB battery RAM through existing `lf_copy_media` / `lf_import_media` APIs and source plus relocated installed consumers. Map all eleven v1.3 requirements to the single vertical Phase 4.
- Keep the existing GabbaBoy v0.3.0 pin, optional/default-off packaging, public API/ABI, dependency surface, and CI topology. Preserve ROM-only and MBC1 `$03` behavior, API 7/default-off, and Muhtari API 8 NTSC/PAL regressions.
- Keep save envelope and durable acknowledgment host-owned. Validate identity, geometry, and payload before import; import before positive guest advance. A controlled pre-rename failure supports only orderly replacement recovery, not crash or power-loss claims.
- Run short fixture/load/media preflights before the several-minute canonical check. Preserve per-process isolation; never change live checkout/build permissions.
- The pre-existing uncommitted CGB implementation diff is not committed baseline and is outside v1.3. Do not modify it or include it in v1.3 artifacts or commits. Evidence must identify committed source independently of that diff.
- Local macOS arm64 is the sole target. Other MBC5 topologies, rumble, CGB battery media, snapshots, hardware/retail-game/broad compatibility, hosted/other-platform qualification, new CI jobs/dependencies, speculative optimization, and sibling-repository operations remain out of scope.

### Pending Todos

- Execute Phase 4 plans 04-02 through 04-04. Run short source and relocated-installed preflights before the canonical local route.

### Blockers/Concerns

- No v1.2 scope or authorization blocker remains. Its audit accepted bounded planning/traceability debt; verification, security, validation, integration, and both final canonical local routes are complete and archived.
- Safe-resume lookups for numeric plans 03-01 through 03-03 found unrelated Browser Host commits with matching IDs; each commit path was checked. GabbaBoy Plans 03-01 through 03-03 now have summaries and verified task commits.
- CGB battery media, RTC catch-up, snapshots, game-level and physical/perceptual accuracy, browser, other-platform and hosted evidence remain unqualified or outside scope. Other workstreams retain their route-local gates.
- The shared worktree remains dirty. Scoped GabbaBoy commits contain only plan task changes; unrelated edits remain unstaged. No cleanup, reset, stash, or live checkout/build permission change occurred.
- The v1.0 archived aggregate retains its original generic fingerprint alias; the GabbaBoy route pair remains consistent and validator-checked. Quick 261112-fps makes future aggregate records use distinct Nesturbator battery-snapshot and GabbaBoy build-input keys. The historical evidence is unchanged.
- Phase 4 Plan 04-03 installed-consumer verification is gated: this macOS host rejects nested Seatbelt profile application (sandbox_apply: Operation not permitted) before downstream configure/build/CTest. Do not retry here or weaken isolation; resume the short preflight on a host that supports the per-process deny profile.

### Quick Tasks Completed

| # | Description | Date | Commit | Status | Directory |
|---|---|---|---|---|---|
| 261112-fps | Clarify aggregate verification fingerprint scopes | 2026-11-12 | 0c3e462 | Verified | [261112-fps summary](./quick/261112-fps-clarify-verification-fingerprint-scopes/261112-fps-SUMMARY.md) |

## Session Continuity

Last session: 2026-11-14T09:17:04.963Z
Stopped at: Plan 04-03 code and review complete; installed-consumer runtime is blocked by host Seatbelt profile application
Resume file: phases/04-dmg-mbc5-battery-save-consumer-proof/04-03-SUMMARY.md
**Next actor:** Maintainer on a host that supports per-process Seatbelt profile application
**Next command:** bash tests/installed-consumer/relocate-gabbaboy.sh --preflight-mbc5 — rerun on a host that supports the per-process deny profile, then continue with $gsd-execute-phase 4 --ws gabbaboy
**Context durability:** Plan 04-03 code is committed in six scoped commits through 5614048; its halted summary, final code review, and host gate are recorded in .planning/workstreams/gabbaboy. Unrelated shared dirty changes remain untouched and unstaged.

## Operator Next Steps


- Continue Phase 4 at Plan 04-02, then proceed sequentially through the remaining plans and final local qualification.


## Decisions

- [Phase 03]: GabbaBoy DMG media support is limited to type 0x03, 32 KiB ROM, and 8 KiB RAM; other battery topologies remain unsupported.
- [Phase 03]: Keep profile media_extent_bytes at 0 because the loaded cartridge determines the span; increment only the DMG behavior revision to 2.
- [Phase 03]: Keep media bytes caller-owned and expose the loaded save only through public copy/import calls; make no public layout changes.
- [Phase 03]: Keep the versioned envelope inside the test host; LibFuturo continues to expose only caller-owned media copy/import.
- [Phase 03]: Track host acknowledgment revision separately from guest generation and claim only orderly restart plus an injected pre-rename failure.
- [Phase 03]: Source and installed route validators must attribute each GabbaBoy build ID to its expected CTest section.
- [Phase 03]: Keep Plan 03-04 qualification local to Darwin/arm64; local timings do not justify a CI topology change.
- [Phase 03]: Battery refusal checks now use live post-frame media state, return boolean results, and independently gate the success marker.
- [Phase 4]: MBC1 and MBC5 battery media use distinct mapper identities selected from the loaded cartridge. — A consumer can reject cross-mapper saves without changing the public media API.
- [Phase 4]: Admit only DMG MBC5 type $1B with 32 KiB ROM and 8 KiB battery RAM; keep API revision 1 and public ABI unchanged. — This bounds the new contract to the generated and independently verified consumer topology.
