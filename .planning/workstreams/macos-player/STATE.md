---
gsd_state_version: "1.0"
milestone: v1.1
milestone_name: A78 Console Select Support
current_phase: 03
current_phase_name: A78 Console Select
current_plan: "03-02"
status: in_progress
stopped_at:
last_updated: "2026-11-19T19:21:40Z"
last_activity: 2026-11-19
last_activity_desc: Reconciled the documented 800/801 full-frame cadence and reran the direct-core Select gate successfully; continuing with Plan 03-02.
state_head: ae41e3ee675a5bc4b0ad2d9e21ae3459d3daa316
progress:
  total_phases: 1
  completed_phases: 0
  total_plans: 4
  completed_plans: 1
  percent: 25
---

# Project State

## Project Reference

See [project context](../../PROJECT.md) and [macos-player v1.1 milestone context](MILESTONE-CONTEXT.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 3, A78 Console Select.

## Current Position

Phase: 3 (A78 Console Select)
Plan: 03-02 (public API and installed consumer)
Status: In progress. The exact pinned-core generated-guest gate passed; see the [gate receipt](phases/03-a78-console-select/03-SELECT-GATE.md).
Last activity: 2026-11-19 — The rerun proved high/low/high with complete guest images and the documented 800/801-sample range.

## Progress

**Phases Complete:** 0 of 1 (0%)
**Current Plan:** 03-02. Plans 03 and 04 remain sequenced behind their dependencies.

## Performance Metrics

**Plans completed:** 1 of 4. Plan 03-01's exact pinned-core gate passed after the sample-count criterion was aligned with the source contract.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 03 P01 | 23m + 0.6s focused rerun | 2 tasks | 9 plan-owned implementation/evidence files |

## Session Continuity

**Last session:** 2026-11-19T19:21:40Z
**Stopped At:** Plan 03-01 passed after its full-frame sample-count check was aligned with the pinned core's documented cadence.
**Resume File:** phases/03-a78-console-select/03-02-PLAN.md
**Next actor:** Codex continues Plan 03-02; no maintainer action is needed.
**Next command:** `$gsd-execute-phase --ws macos-player 03` — execute the remaining API, consumer, unsupported-profile, native host and documentation plans.

## Decisions

- [v1.1]: Add end-to-end A78 console Select through the API 7 profile and native macOS player; require exact pinned-source and generated-fixture proof before exposing the capability.
- [v1.1 roadmap]: Use one end-to-end phase. The first plan establishes the generated guest oracle on the exact pinned core, gating all public and native menu support.
- [v1.1]: Keep work independent of Playstead.
- [Phase 01-product-a78-playback-app]: Keep the product app fixture-free and consume only the installed public LibFuturo package.
- [Phase 01-product-a78-playback-app]: Bundle only an explicit list of project, core, and palette notices; keep generated diagnostic content in build output.
- [Phase 01-product-a78-playback-app]: Describe release signing, notarization, and Applications installation as pending release gates without exposing workflow phase labels in user documentation.

## Pending Evidence and Gates

- Plan 03-01 is complete: the guest oracle observed high/low/high with markers `0x35/0x62/0x35`, all three successful steady intervals returned the documented 800-or-801 sample count, and both negative controls produced the intended ordinary interval-specific mismatches. Plan 02 may now expose the API bit only after preserving the approved profile scope and its consumer checks.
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

- None. The direct-core gate passed; continue the sequenced Phase 3 plans.
