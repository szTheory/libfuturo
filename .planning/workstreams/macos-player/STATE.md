---
gsd_state_version: "1.0"
milestone: v1.3
milestone_name: Linux Profile-Aware Reference Host
status: planning
last_updated: "2026-11-21T20:00:57.798Z"
last_activity: 2026-11-21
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
**Current focus:** v1.2 is audited and archived. The Linux profile-aware player remains a proposed successor for the next milestone discussion; preserve the separate v1.0 release gates.

## Current Position

Phase: Not started (defining requirements)
Plan: —
Status: Defining requirements
Last activity: 2026-11-21 — Milestone v1.3 started


## Progress

**Phases Complete:** 3 of 3
**Plans Complete:** 12 of 12 (Phase 4: 1/1; Phase 5: 8/8; Phase 6: 3/3)
**Current Plan:** No active phase or implementation plan; v1.2 is archived

## Performance Metrics

The Phase 5 Plan 05-01 run took 46 minutes (2 tasks, 8 files). The [v1.1 phase verification](milestones/v1.1-phases/03-a78-console-select/03-VERIFICATION.md) and [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md) preserve the prior route and results.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 5 P1 | 46min | 2 tasks | 8 files |
| Phase 5 P2 | 17min | 2 tasks | 9 files |
| Phase 5 P3 | 20min | 2 tasks | 8 files |

## Session Continuity

**Last session:** 2026-11-20 — v1.2 audit and archive complete
**Stopped At:** All 3 phases and 12 plans verified and archived; the milestone audit passed.
**Resume File:** .planning/workstreams/macos-player/milestones/v1.2-MILESTONE-AUDIT.md
**Next actor:** The maintainer selects whether to start a new milestone.
**Next command:** $gsd-new-milestone --ws macos-player

## Decisions

- [v1.1]: Add end-to-end A78 console Select through the API 7 profile and native macOS player; require exact pinned-source and generated-fixture proof before exposing the capability.
- [v1.1 roadmap]: Use one end-to-end phase. The first plan establishes the generated guest oracle on the exact pinned core, gating all public and native menu support.
- [v1.1]: Keep work independent of Playstead.
- [v1.2]: Use one profile-aware macOS reference player for A78 and GabbaBoy DMG; Playstead and other launchers use the public SDK directly.
- [v1.2]: Requalify the exact GabbaBoy source, generated battery fixture, and relocated installed consumer against the current LibFuturo tree before host integration.
- [v1.2]: Include local battery-backed game saves only; defer machine snapshots because restore can rewind cartridge RAM.
- [v1.2]: Use arrows for DMG directions, Z=A, X=B, Return=Start, and Shift=Select; use standard macOS full-screen and defer rebind UI and physical controllers.
- [v1.2]: Keep the reference player spartan and local; no library, sync, advanced-effect, cross-platform, Playstead, CGB, or release scope.
- [Phase 01-product-a78-playback-app]: Keep the product app fixture-free and consume only the installed public LibFuturo package.
- [Phase 01-product-a78-playback-app]: Bundle only an explicit list of project, core, and palette notices; keep generated diagnostic content in build output.
- [Phase 01-product-a78-playback-app]: Describe release signing, notarization, and Applications installation as pending release gates without exposing workflow phase labels in user documentation.

## Verified Evidence and Remaining Gates

- v1.2 Phase 4's current-source exact-pin, generated-fixture, source and relocated installed-consumer gate passed after Phase 6. See [the current qualification refresh](milestones/v1.2-phases/04-gabbaboy-dmg-consumer-qualification/04-POST-PHASE6-REFRESH.md), [manifest](milestones/v1.2-phases/04-gabbaboy-dmg-consumer-qualification/evidence/qualification-manifest.json), and [verification](milestones/v1.2-phases/04-gabbaboy-dmg-consumer-qualification/04-VERIFICATION.md).
- GSD's post-archive verification lookup reports stale because each report's `covered_files` still points at its former active-phase path. The reports themselves remain passed and unchanged under `milestones/v1.2-phases/`; do not repeat phase checks just to compensate for the archive move. See the [milestone audit](milestones/v1.2-MILESTONE-AUDIT.md).
- v1.1 is archived with all 8 requirements and 7/7 verification truths passed. Its integration/UI evidence suggestions are advisory, not v1.2 blockers; see the [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md).
- The earlier v1.0 release still requires exact source/ref/workflow binding and Apple notarization access. See the [archived v1.0 roadmap](milestones/v1.0-ROADMAP.md#phase-2-verified-macos-release-and-dogfood-install).

## Cleanup

- Phases 3 and 4–6 are archived under `milestones/v1.1-phases/` and `milestones/v1.2-phases/`; no active phase directories or locally known stale branches remain.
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

- v1.2 has no remaining milestone blocker. The audit records all 11 requirements, three passing phase verifications, complete integration paths, and scoped evidence limits; see [the audit](milestones/v1.2-MILESTONE-AUDIT.md).
- Phase 5's 24/24 installed-host run and maintainer-confirmed A78/DMG full-screen transitions remain preserved under `milestones/v1.2-phases/`; Phase 6's focused current-source suite covers the shared session changes.
- The separate v1.0 signing/notarization release gates remain pending as recorded above.

## Operator Next Steps


- Start the next milestone discussion with `$gsd-new-milestone --ws macos-player`; the Linux reference host remains a candidate, not approved scope.
