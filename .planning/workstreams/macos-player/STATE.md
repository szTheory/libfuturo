---
gsd_state_version: "1.0"
milestone: v1.1
milestone_name: A78 Console Select Support
current_phase: "03"
status: planning
stopped_at: Phase 3 not started after approved roadmap
last_updated: "2026-11-19T16:13:56.861Z"
last_activity: 2026-11-19
progress:
  total_phases: 1
  completed_phases: 0
  total_plans: 0
  completed_plans: 0
  percent: 0
---

# Project State

## Project Reference

See [project context](../../PROJECT.md) and [macos-player v1.1 milestone context](MILESTONE-CONTEXT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 3, A78 Console Select.

## Current Position

Phase: 3 (A78 Console Select)
Plan: TBD
Status: Roadmap approved; Phase 3 not started
Last activity: 2026-11-19 — Approved the v1.1 one-phase roadmap.

## Progress

**Phases Complete:** 0 of 1 (0%)
**Current Plan:** Not started; Phase 3 awaits autonomous discussion and planning.

## Performance Metrics

**Plans completed:** 0. Phase execution timing will be recorded after the first plan.

## Session Continuity

**Last session:** 2026-11-19 — Approved the v1.1 one-phase roadmap and mapped each requirement.
**Stopped At:** Planning is complete; Phase 3 has not started.
**Resume File:** [ROADMAP.md](ROADMAP.md)
**Next actor:** The maintainer starts the approved autonomous workflow after context reset.
**Next command:** `$gsd-autonomous --ws macos-player` — discuss, plan, and execute Phase 3.

## Decisions

- [v1.1]: Add end-to-end A78 console Select through the API 7 profile and native macOS player; require exact pinned-source and generated-fixture proof before exposing the capability.
- [v1.1 roadmap]: Use one end-to-end phase. The first plan establishes the generated guest oracle on the exact pinned core, gating all public and native menu support.
- [v1.1]: Keep work independent of Playstead.
- [Phase 01-product-a78-playback-app]: Keep the product app fixture-free and consume only the installed public LibFuturo package.
- [Phase 01-product-a78-playback-app]: Bundle only an explicit list of project, core, and palette notices; keep generated diagnostic content in build output.
- [Phase 01-product-a78-playback-app]: Describe release signing, notarization, and Applications installation as pending release gates without exposing workflow phase labels in user documentation.

## Pending Evidence and Gates

- Phase 3 implementation starts with the pinned-core timing probe. If the guest oracle cannot establish the steady-state pulse and release, record the result and stop before exposing Select.
- The earlier v1.0 release still requires exact source/ref/workflow binding and Apple notarization access. See the [archived v1.0 roadmap](milestones/v1.0-ROADMAP.md#phase-2-verified-macos-release-and-dogfood-install).

## Quick Task Tracking

### Quick Tasks Completed

| # | Description | Date | Commit | Status | Directory |
|---|-------------|------|--------|--------|-----------|
| 261115-uvx | Add standard macOS Quit and Command-Q to the player menu | 2026-11-15 | — | Verified | [261115-uvx-add-standard-macos-quit-and-command-q-to](./quick/261115-uvx-add-standard-macos-quit-and-command-q-to/) |
| 261115-vsl | Diagnose and fix Atari 7800 game-start controls, focusing on Commando | 2026-11-15 | — | Verified | [261115-vsl-diagnose-and-fix-atari-7800-game-start-c](./quick/261115-vsl-diagnose-and-fix-atari-7800-game-start-c/) |
| 261115-xbn | Expose Atari 7800 Button 2 on both ports for Double Dragon and Commando | 2026-11-16 | — | Verified | [261115-xbn-expose-atari-7800-button-2-on-both-ports](./quick/261115-xbn-expose-atari-7800-button-2-on-both-ports/) |
| 261116-dey | Add Z/X two-button keyboard controls for single-player Atari 7800 gameplay | 2026-11-16 | — | Verified | [261116-dey-add-z-x-two-button-keyboard-controls-for](./quick/261116-dey-add-z-x-two-button-keyboard-controls-for/) |
| 261118-hpr | Add ready-session Game menu Pause/Resume with queued-audio retention | 2026-11-18 | — | Verified | [261118-hpr-host-pause-resume](./quick/261118-hpr-host-pause-resume/) |
