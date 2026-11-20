---
gsd_state_version: "1.0"
milestone: v1.2
milestone_name: "Unified macOS Reference Player: GabbaBoy DMG"
current_phase: 5
current_phase_name: A78 and DMG in One macOS Player
current_plan: —
status: planning
stopped_at: Phase 4 verified; continuing with Phase 5 discussion
last_updated: "2026-11-20T01:46:10.698Z"
last_activity: 2026-11-19
last_activity_desc: Phase 4 complete, transitioned to Phase 5
state_head: 2566c33b1cea3b0e3c00f14c8bda9a6ab3b03509
progress:
  total_phases: 3
  completed_phases: 1
  total_plans: 1
  completed_plans: 1
  percent: 33
---

# Project State

## Project Reference

See [project context](../../PROJECT.md), the [v1.2 milestone context](milestones/v1.2-MILESTONE-CONTEXT.md), and the [current roadmap](ROADMAP.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Integrate the selected DMG route into the shared A78 and DMG macOS player.

## Current Position

Phase: 5 — A78 and DMG in One macOS Player
Plan: Not started
Status: Ready to plan
Last activity: 2026-11-19 — Phase 4 complete, transitioned to Phase 5

## Progress

**Phases Complete:** 1 of 3
**Plans Complete:** 1 (current planned total; Phases 5–6 plan counts TBD)
**Current Plan:** —

## Performance Metrics

No v1.2 plans have run yet. The [v1.1 phase verification](milestones/v1.1-phases/03-a78-console-select/03-VERIFICATION.md) and [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md) preserve the prior route and results.

## Session Continuity

**Last session:** 2026-11-20T01:45:39.898Z
**Stopped At:** Phase 4 verified; continuing with Phase 5 discussion
**Resume File:** ROADMAP.md#phase-5-a78-and-dmg-in-one-macos-player
**Next actor:** The agent continues with Phase 5 discussion, planning, implementation, and verification.
**Next command:** $gsd-autonomous --ws macos-player

## Decisions

- [v1.1]: Add end-to-end A78 console Select through the API 7 profile and native macOS player; require exact pinned-source and generated-fixture proof before exposing the capability.
- [v1.1 roadmap]: Use one end-to-end phase. The first plan establishes the generated guest oracle on the exact pinned core, gating all public and native menu support.
- [v1.1]: Keep work independent of Playstead.
- [v1.2]: Use one profile-aware macOS reference player for A78 and GabbaBoy DMG; Playstead and other launchers use the public SDK directly.
- [v1.2]: Requalify the exact GabbaBoy source, generated battery fixture, and relocated installed consumer against the current LibFuturo tree before host integration.
- [v1.2]: Include local battery-backed game saves only; defer machine snapshots because restore can rewind cartridge RAM.
- [v1.2]: Use fixed DMG keyboard controls and standard macOS full-screen; defer rebind UI and physical controllers.
- [v1.2]: Keep the reference player spartan and local; no library, sync, advanced-effect, cross-platform, Playstead, CGB, or release scope.
- [Phase 01-product-a78-playback-app]: Keep the product app fixture-free and consume only the installed public LibFuturo package.
- [Phase 01-product-a78-playback-app]: Bundle only an explicit list of project, core, and palette notices; keep generated diagnostic content in build output.
- [Phase 01-product-a78-playback-app]: Describe release signing, notarization, and Applications installation as pending release gates without exposing workflow phase labels in user documentation.

## Pending Evidence and Gates

- v1.2 Phase 4 must freshly qualify the pinned DMG profile and current-tree source/installed consumer before any DMG player integration. Existing records are historical only.
- v1.1 is archived with all 8 requirements and 7/7 verification truths passed. Its integration/UI evidence suggestions are advisory, not v1.2 blockers; see the [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md).
- The earlier v1.0 release still requires exact source/ref/workflow binding and Apple notarization access. See the [archived v1.0 roadmap](milestones/v1.0-ROADMAP.md#phase-2-verified-macos-release-and-dogfood-install).

## Cleanup

- Phase 3 is archived under `milestones/v1.1-phases/`; no active phase directories or locally known stale branches remain.
- The maintainer chose to keep all five existing Quick task directories in place because they have no milestone provenance; they were not bucketed into v1.1.

## Quick Task Tracking

### Quick Tasks Completed

| # | Description | Date | Commit | Status | Directory |
|---|-------------|------|--------|--------|-----------|
| 261115-uvx | Add standard macOS Quit and Command-Q to the player menu | 2026-11-15 | — | Verified | [261115-uvx-add-standard-macos-quit-and-command-q-to](./quick/261115-uvx-add-standard-macos-quit-and-command-q-to/) |
| 261115-vsl | Diagnose and fix Atari 7800 game-start controls, focusing on Commando | 2026-11-15 | — | Verified | [261115-vsl-diagnose-and-fix-atari-7800-game-start-c](./quick/261115-vsl-diagnose-and-fix-atari-7800-game-start-c/) |
| 261115-xbn | Expose Atari 7800 Button 2 on both ports for Double Dragon and Commando | 2026-11-16 | — | Verified | [261115-xbn-expose-atari-7800-button-2-on-both-ports](./quick/261115-xbn-expose-atari-7800-button-2-on-both-ports/) |
| 261116-dey | Add Z/X two-button keyboard controls for single-player Atari 7800 gameplay | 2026-11-16 | — | Verified | [261116-dey-add-z-x-two-button-keyboard-controls-for](./quick/261116-dey-add-z-x-two-button-keyboard-controls-for/) |
| 261118-hpr | Add ready-session Game menu Pause/Resume with queued-audio retention | 2026-11-18 | — | Verified | [261118-hpr-host-pause-resume](./quick/261118-hpr-host-pause-resume/) |

### Blockers

- None currently. The v1.2 Phase 4 qualification is a hard entry gate for app integration; a failure must be resolved before Phase 5 begins. The separate v1.0 signing/notarization release gates remain pending as recorded above.

## Operator Next Steps

- In a fresh session, run `$gsd-autonomous --ws macos-player`. A passing current-tree Phase 4 report is required to begin Phase 5.
