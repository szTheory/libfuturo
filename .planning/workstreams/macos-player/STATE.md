---
gsd_state_version: "1.0"
milestone: v1.3
milestone_name: Linux Profile-Aware Reference Host
status: Awaiting next milestone
stopped_at: All v1.3 requirements, phase verifications, and integration checks passed the milestone audit.
last_updated: "2026-12-06T18:08:33.209Z"
last_activity: 2026-12-06
last_activity_desc: Milestone v1.3 completed and archived
state_head: 621411def5e40d03318d14dd1509221a468978ec
progress:
  total_phases: 4
  completed_phases: 4
  total_plans: 20
  completed_plans: 17
  percent: 100
current_phase: null
current_phase_name: null
---

# Project State

## Project Reference

See [project context](../../PROJECT.md), the [v1.3 milestone context](MILESTONE-CONTEXT.md), [archived requirements](milestones/v1.3-REQUIREMENTS.md), [research synthesis](research/v1.3-linux-profile-aware-host/SUMMARY.md), and the [current roadmap](ROADMAP.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** v1.3 is complete and archived. Select the next milestone through the project-wide portfolio review; the Windows player remains a proposal, not accepted scope.

Keep AWS identifiers, account details, credentials, raw output, and certificate fingerprints out of this repository. See [08-TARGET-ACQUISITION.md](milestones/v1.3-phases/08-ubuntu-window-picker-audio-feasibility/08-TARGET-ACQUISITION.md) and [AMI bootstrap research](milestones/v1.3-phases/08-ubuntu-window-picker-audio-feasibility/08-AMI-BOOTSTRAP-RESEARCH.md).

## Current Position

Phase: Milestone v1.3 complete
Plan: —
Status: Planning next milestone
Last activity: 2026-12-06 — Milestone v1.3 completed and archived

## Progress

**Progress:** [██████████] 100%
**Phases Complete:** 4 of 4
**Plans Complete:** 17 completion summaries across 20 plan files; retired and superseded Phase 8 routes remain preserved in the archive.
**Active Plan:** None; v1.3 is archived.

## Performance Metrics

The Phase 5 Plan 05-01 run took 46 minutes (2 tasks, 8 files). The [v1.1 phase verification](milestones/v1.1-phases/03-a78-console-select/03-VERIFICATION.md) and [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md) preserve the prior route and results.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 5 P1 | 46min | 2 tasks | 8 files |
| Phase 5 P2 | 17min | 2 tasks | 9 files |
| Phase 5 P3 | 20min | 2 tasks | 8 files |
| Phase 08 P04 | 21min | 2 tasks | 2 files |
| Phase 8 P08 | not-measured | 2 tasks | 10 files |
| Phase 08 P08-10 | 35 | 3 tasks | 10 files |

## Session Continuity

**Last session:** 2026-12-06
**Stopped At:** v1.3 was archived after all milestone requirements and phase verifications passed; four open artifacts were acknowledged and recorded as deferred.
**Resume File:** [v1.3 roadmap archive](milestones/v1.3-ROADMAP.md), [audit](milestones/v1.3-MILESTONE-AUDIT.md), and [project-wide rolling roadmap](../../PRODUCT-ROADMAP.md).
**Next actor:** Codex can start project-wide milestone selection. No new milestone scope is approved yet.
**Next command after context reset:** $gsd-new-milestone

## Decisions

- [v1.1]: Add end-to-end A78 console Select through the API 7 profile and native macOS player; require exact pinned-source and generated-fixture proof before exposing the capability.
- [v1.1 roadmap]: Use one end-to-end phase. The first plan establishes the generated guest oracle on the exact pinned core, gating all public and native menu support.
- [v1.1]: Keep work independent of Playstead.
- [v1.2]: Use one profile-aware macOS reference player for A78 and GabbaBoy DMG; Playstead and other launchers use the public SDK directly.
- [v1.2]: Requalify the exact GabbaBoy source, generated battery fixture, and relocated installed consumer against the current LibFuturo tree before host integration.
- [v1.2]: Include local battery-backed game saves only; defer machine snapshots because restore can rewind cartridge RAM.
- [v1.2]: Use arrows for DMG directions, Z=A, X=B, Return=Start, and Shift=Select; use standard macOS full-screen and defer rebind UI and physical controllers.
- [v1.2]: Keep the reference player spartan and local; no library, sync, advanced-effect, cross-platform, Playstead, CGB, or release scope.
- [v1.3]: Target only Ubuntu 24.04 LTS x86_64 with exact Muhtari API 7 A78 and GabbaBoy DMG profile commits; SDL 3.4.20 stays a candidate until native desktop feasibility passes.
- [v1.3]: Keep relocated-consumer, native desktop, headless, and hosted evidence as distinct routes; hosted acceptance requires exact tested source/ref/workflow/artifact binding.
- [v1.3]: Preserve DMG local battery-save identity and failure semantics; do not claim cross-platform save interoperability or power-loss durability.
- [Phase 8]: SDL 3.4.20 passed the complete native probe on the original managed Ubuntu X11 console and is selected for the Linux reference player.
- [Phase 8]: Do not substitute Docker, Xvfb, browser, headless, emulated, macOS, or physical-hardware evidence for the required Ubuntu desktop session.
- [Phase 01-product-a78-playback-app]: Keep the product app fixture-free and consume only the installed public LibFuturo package.
- [Phase 01-product-a78-playback-app]: Bundle only an explicit list of project, core, and palette notices; keep generated diagnostic content in build output.
- [Phase 01-product-a78-playback-app]: Describe release signing, notarization, and Applications installation as pending release gates without exposing workflow phase labels in user documentation.
- [Phase 8]: The v2-to-v3 content update and sole attempt-3 SSM send are consumed; response -1 with no guest output leaves Phase 8 blocked, and this plan must not retry. — The exact reservation readback and validated evidence record send_count=1, terminal Failed/-1, and no guest result. Any further guest operation requires a separately reviewed scope and explicit authorization.
- [Phase 08]: The delivery diagnosis is a timestamped observation snapshot and cannot authorize or dispatch a later send.
- [Phase 08]: Optional console markers remain sanitized and non-authorizing; unavailable or ambiguous reads cannot replace the heartbeat gate.
- [Phase 8, D8-06]: Add only `ssm:GetCommandInvocation` in `us-east-2` to a separate inline policy on the existing Roles Anywhere `AgentRole`; use a fixed reader for the pinned invocation. Do not grant it to the Identity Center permission set, do not add another IAM action, and preserve the separate approval before any attempt-4 send.
- [Phase 8, D8-07]: Preserve the first malformed-read snapshot and the corrected `ec2.unavailable` snapshot separately. Plan 08-07's single corrected read is complete; a new diagnostic read needs a fresh scope decision. No SSH, guest command, or further AWS call is authorized by this record.
- [Phase 8]: Plan 08-08 observed a blocked delivery gate: EC2 instance health impaired and the SSM heartbeat stale/ConnectionLost; both snapshots remain zero-send.
- [Phase 8, D8-12]: One exact attempt-4 operation was authorized after independent review and fresh current-state gates. It created its durable reservation, then stopped before send intent because final audit time exceeded `reserved_at` and the validator rejected it. The reservation is consumed, no SSM send or guest command occurred, and the helper fix is independently reviewed. This authorization does not extend to a distinct future attempt.
- [Phase 08]: Keep attempt 5 as the final SSM guest attempt; use D8-14 for a reviewed private access path.
- [Phase 8, D8-17]: On the original Ubuntu VM only, install only matching Amazon DCV `nice-xdcv` after checksum/package/apt simulation checks; use one reviewed SSH operation and capture fresh strict readiness.
- [Phase 8, D8-18]: Add a temporary policy with `GetTemplate` on the exact physical Roles Anywhere stack and IAM policy reads on its exact AgentRole. Require the exact Roles Anywhere credential process and identity, preserve the resource through normal syncs, require a fresh reconciliation before the package route, and remove the temporary resource through a separately reviewed exact cleanup after Phase 8 SSH/reboot grants are removed.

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

### Remaining Independent Gates

- The separate v1.0 signing/notarization release gates remain pending as recorded in the archived v1.0 roadmap.
- Native SDL, installed-player desktop acceptance, hosted qualification, and grant cleanup all passed for the v1.3 Ubuntu 24.04 x86_64 scope; see the [v1.3 audit](milestones/v1.3-MILESTONE-AUDIT.md).
- Phase 8's SSM attempts and one-shot reservations remain immutable historical evidence. The separate reviewed private SSH route supplied the final native result and its temporary grants were removed. The completed phase does not authorize a new AWS or guest operation; any future route needs its own scope and authorization.
- Hosted acceptance applies to the exact approved qualification commit and artifacts, not to the current dirty working tree. [Hosted receipt](milestones/v1.3-phases/10-dmg-saves-and-ubuntu-acceptance/evidence/linux-player-hosted.json)

## Operator Next Steps


- Start project-wide milestone selection with `$gsd-new-milestone`.


## Deferred Items

Items acknowledged and deferred at milestone close, most recent first:

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| quick_tasks | 261104-bj7-increase-the-outer-relocated-macos-host- | partial | 2026-12-06 | v1.3 |
| seeds | SEED-261203-268 | dormant | 2026-12-06 | v1.3 |
| seeds | SEED-261203-ddq | dormant | 2026-12-06 | v1.3 |
| seeds | SEED-261203-lqx | dormant | 2026-12-06 | v1.3 |
