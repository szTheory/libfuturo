---
gsd_state_version: "1.0"
milestone: v1.2
milestone_name: "Unified macOS Reference Player: GabbaBoy DMG"
status: planning
last_updated: "2026-11-19T23:51:17.973Z"
last_activity: 2026-11-19
progress:
  total_phases: 0
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See [project context](../../PROJECT.md), the [v1.2 milestone context](milestones/v1.2-MILESTONE-CONTEXT.md), and the [current roadmap](ROADMAP.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Freshly qualify the exact GabbaBoy DMG profile through generated-fixture and relocated installed-consumer evidence before integrating it into the shared macOS reference app.

## Current Position

Phase: Not started (defining requirements)
Plan: —
Status: Defining requirements
Last activity: 2026-11-19 — Milestone v1.2 started


## Progress

**Phases Complete:** 0 of 0 (roadmap being written)
**Plans Complete:** 0 of 0
**Current Plan:** —

## Performance Metrics

No v1.2 plans have run yet. v1.1's phase metrics and final route are preserved in the [archived v1.1 state](milestones/v1.1-STATE.md) and [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md).

## Session Continuity

**Last session:** 2026-11-19 — v1.2 selection and requirements
**Stopped At:** Defining the v1.2 phase roadmap after the maintainer approved the scope.
**Resume File:** [v1.2 requirements](REQUIREMENTS.md) and [scope context](milestones/v1.2-MILESTONE-CONTEXT.md)
**Next actor:** The GSD roadmapper creates the v1.2 phases; the maintainer has already approved the product scope and fixed-keyboard-map recommendation.
**Next command:** `$gsd-autonomous --ws macos-player` after the roadmap is committed — discuss, plan, and execute each approved phase, then audit and close the milestone. Phase 5 app work must not start until Phase 4's fresh source/fixture/installed-consumer gate passes.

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

- Finish creating and committing the v1.2 roadmap, then run `$gsd-autonomous --ws macos-player` to discuss, plan, execute, and verify its approved phases through milestone audit. Do not bypass the Phase 4 entry gate.
