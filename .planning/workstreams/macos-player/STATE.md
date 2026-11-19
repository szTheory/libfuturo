---
gsd_state_version: "1.0"
milestone: v1.1
milestone_name: A78 Console Select Support
current_phase: 03
current_phase_name: A78 Console Select
current_plan: "03-01 (halted at direct-core gate)"
status: blocked
stopped_at: Halted 03-01 after the third steady full frame returned 800 samples (801 required)
last_updated: "2026-11-19T19:07:10.974Z"
last_activity: 2026-11-19
last_activity_desc: Executed Plan 03-01; direct-core gate halted after the release interval returned 800 samples.
state_head: fc05d4db2808091221b9c7c4980e30e62099dd8b
progress:
  total_phases: 1
  completed_phases: 0
  total_plans: 4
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
Plan: 03-01 (halted at direct-core gate)
Status: Blocked pending reconciliation of the measured 800/801-sample cadence with the plan's 801-sample condition.
Last activity: 2026-11-19 — The exact pinned-core probe and both negative controls ran; see the [gate receipt](phases/03-a78-console-select/03-SELECT-GATE.md).

## Progress

**Phases Complete:** 0 of 1 (0%)
**Current Plan:** 03-01 halted; Plans 02-04 must not start until the direct-core gate criterion is reconciled and rerun.

## Performance Metrics

**Plans completed:** 0 of 4. Plan 03-01 recorded a failed gate result and does not count as complete.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 03 P01 | 16m | 2 tasks | 6 files |

## Session Continuity

**Last session:** 2026-11-19T19:07:10.949Z
**Stopped At:** Halted 03-01 after the third steady full frame returned 800 samples (801 required)
**Resume File:** phases/03-a78-console-select/03-SELECT-GATE.md
**Next actor:** The maintainer/planner reconciles the measured 800/801 full-frame cadence with the accepted gate condition. Plans 02-04 remain blocked.
**Next command:** `$gsd-discuss-phase --ws macos-player 03` — revisit the gate criterion using the recorded exact-source observations before replanning the probe.

## Decisions

- [v1.1]: Add end-to-end A78 console Select through the API 7 profile and native macOS player; require exact pinned-source and generated-fixture proof before exposing the capability.
- [v1.1 roadmap]: Use one end-to-end phase. The first plan establishes the generated guest oracle on the exact pinned core, gating all public and native menu support.
- [v1.1]: Keep work independent of Playstead.
- [Phase 01-product-a78-playback-app]: Keep the product app fixture-free and consume only the installed public LibFuturo package.
- [Phase 01-product-a78-playback-app]: Bundle only an explicit list of project, core, and palette notices; keep generated diagnostic content in build output.
- [Phase 01-product-a78-playback-app]: Describe release signing, notarization, and Applications installation as pending release gates without exposing workflow phase labels in user documentation.

## Pending Evidence and Gates

- Plan 03-01 is halted: the guest oracle observed high/low/high with markers `0x35/0x62/0x35`, but the three successful steady intervals returned `801/801/800` samples against the required `801/801/801`. Both negative controls passed as ordinary interval-specific mismatches. Do not expose public or host Select support until the gate acceptance is reconciled and rerun.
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

### Blockers

- Phase 3 direct-core Select gate failed: pinned Muhtari 0.10.0/API 7 returned 800 samples on the third successful steady frame; plan requires 801. Keep public and host Select plans blocked pending gate-criteria reconciliation.
