---
gsd_state_version: "1.0"
milestone: v1.6
milestone_name: Shareable Player Support Reports
current_phase: 19
current_phase_name: Product Boundary and Documentation Closure
current_plan: 1
status: verifying
stopped_at: Completed 19-01-PLAN.md
last_updated: "2026-12-10T22:28:56.003Z"
last_activity: 2026-12-10
last_activity_desc: Phase 19 execution started
state_head: ae8953bb5484e8855aa6f102140882c647830b4b
progress:
  total_phases: 4
  completed_phases: 3
  total_plans: 10
  completed_plans: 10
  percent: 75
---

# Project State

## Project Reference

See the [v1.6 roadmap](ROADMAP.md), [requirements](REQUIREMENTS.md), and [accepted diagnostics due diligence](research/v1.5-player-repro-diagnostics/DUE-DILIGENCE.md). The [project context](../../PROJECT.md) and [v1.5 milestone audit](milestones/v1.5-MILESTONE-AUDIT.md) preserve the existing project direction and installed Experimental NES baseline.

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 19 — Product Boundary and Documentation Closure

Keep AWS identifiers, account details, credentials, raw output, and certificate fingerprints out of this repository. See [08-TARGET-ACQUISITION.md](milestones/v1.3-phases/08-ubuntu-window-picker-audio-feasibility/08-TARGET-ACQUISITION.md) and [AMI bootstrap research](milestones/v1.3-phases/08-ubuntu-window-picker-audio-feasibility/08-AMI-BOOTSTRAP-RESEARCH.md).

## Current Position

Phase: 19 (Product Boundary and Documentation Closure) — EXECUTING
Plan: 1 of 1
Status: Phase complete — ready for verification
Last activity: 2026-12-10 — Phase 19 execution started


## Progress

**Progress:** [████████░░] 75%
**Phases Complete:** 0 of 4
**Plans Complete:** 6 of 9 total v1.6 plans.
**Current Plan:** 1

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
| Phase 11 P01 | 64min | 3 tasks | 9 files |
| Phase 12 P12-01 | 6h15m | 2 tasks | 13 files |
| Phase 12 P12-02 | 115min | 3 tasks | 6 files |
| Phase 12 P03 | 83min | 2 tasks | 8 files |
| Phase 13 P1 | not-measured | 2 tasks | 7 files |
| Phase 13 P02 | not-measured | 3 tasks | 12 files |
| Phase 14 P01 | not-measured | 2 tasks | 10 files |
| Phase 14 P02 | not-measured | 2 tasks | 10 files |
| Phase 15 P01 | not-measured | 2 tasks | 7 files |
| Phase 15 P03 | not-measured | 2 tasks | 3 files |
| Phase 15 P02 | not-measured | 2 tasks | 3 files |
| Phase 17 P03 | not-measured | 3 tasks | 9 files |
| Phase 18 P01 | not-measured | 3 tasks | 9 files |
| Phase 18 P02 | not-measured | 2 tasks | 7 files |
| Phase 18 P03 | not-measured | 3 tasks | 10 files |
| Phase 19 P01 | not-measured | 3 tasks | 3 files |

## Session Continuity

**Last session:** 2026-12-10T22:28:55.579Z
**Stopped At:** Completed 19-01-PLAN.md
**Resume File:** None
**Next actor:** Executor for Phase 18
**Next command:** $gsd-execute-phase 18 --ws macos-player

## Decisions

- [v1.6 roadmap]: Use four phases — 16 failure-path evidence, 17 support report generation and copy, 18 save/retention/verification, 19 product boundary and docs. Failure-path capture is first because the diagnostics writer currently requires session identity at init and a failure record needs a session-independent shape; that is the riskiest contract change.
- [v1.6 roadmap]: Attach privacy and verification to the surface they prove. PRIV-03 closes with the full report surface in Phase 17; failure-record privacy is a Phase 16 success criterion. SHR-01 (copy summary) also closes in Phase 17 for an earlier visible result. VER-01 closes in Phase 18 once save, pruning, and delete-all exist; VER-02 and documentation close in Phase 19.
- [2026-12-09, imported lessons]: Checked the owner-supplied cross-project advice against this tree with five read-only lenses and recorded the result in [LESSONS-CROSS-PROJECT-2026-12-09.md](../../LESSONS-CROSS-PROJECT-2026-12-09.md). Adopted: last-N failure events (the v1.5 writer keeps the first 2,048 and records no stage), an explicit owner-local failure lane, SHR-01 moved to Phase 17, and process brakes (fingerprint scope, commit batching, three-plan cap, no new test infrastructure). Rejected a stable-ABI change and per-phase releases. Pending owner decisions: remote/push policy (the repo has no remote), v1.7 direction, and whether to delete the 6.9 GB build tree.
- [v1.6 roadmap]: Keep support reports local-only and user-triggered; no upload, network, crash handler, or screen capture. Content is identified only by SHA-256 digest and bounded byte length. The existing Experimental NES route, core, profile, and platform stay unchanged, with no new dependency and no public release or tag.
- [2026-12-09, reconciliation]: Committed the in-progress working tree in three recovery commits (ignore rules, planning archive/state, source/build/tests checkpoint) before resuming phase work. The tree is clean and the canonical check passes 103/103.
- [Phase 13]: Refresh verification on the reconciled tree. Fixed the open/load path to reject content that cannot match the selected profile before creating a core, restoring the panel oracle's no-core-on-detection-error invariant.
- [Phase 13]: Non-3-step replay scenarios are now refused before launch (`replay_scenario: status=refused`) instead of crashing the report path after guest work. The definition schema keeps 1–16 for forward compatibility; the command layer enforces the installed app's exact-3 checkpoint contract.
- [Phase 13]: Fixed the staging temp-file/fd leak on report publication failure and the Python 3.9 annotation regression; the canonical `/usr/bin/python3` contract suite passes 56/56.
- [Phase 13]: Three info-level review items remain open and non-blocking (log-cap wording, `schema=1` diagnostic, consumer-skip capture message).

- [Phase 14]: Accepted the producer-side overrun-trim test gap (WR-05) as fail-closed and non-blocking. The validator rejects any over-limit stream, so a broken trim cannot produce a false pass. Follow-up: extract the trim into a testable helper when the shared host test source is next edited.
- [Phase 14]: Native CI now builds the experimental NES replay host before the replay step; the plan's assumption that the existing build produced it was falsified. A clean local build measured 80 s, so the 20-minute job timeout is retained.

- [Phase 15]: Diagnostics frame pairs are written together from the presented frame so core and app identities match despite main-queue coalescing; the bounded logical raster is scaled down when the recording-reserved footer pushes the window past 1024 px.

- [v1.5]: Start with generated NROM and the exact Nesturbator v0.1.20 `nesturbator-ntsc-v1` profile. Keep independent fixture expectations at the relocated public consumer and installed player boundaries, and use a versioned evidence format reusable by later profiles.
- [v1.5]: Use bounded structured timing and selected core-output and app-render frames for diagnosis. Consider an encoded clip or new dependency only if the available evidence leaves a concrete need.
- [v1.5]: Keep user-content diagnostics opt-in, local, bounded, and redacted, including partial sidecars after abnormal exits. Retain generated-fixture failure evidence in CI and verify cleanup of run-owned resources.
- [v1.4]: The final local experiment uses the pinned immutable Nesturbator v0.1.20 macOS arm64 release archive and paired provider receipt. Phase 11's v0.1.15 consumer result is historical; the v0.1.20 relocated consumer passed before player adoption.
- [v1.4]: Label the player route Experimental NES. The host owns nominal 60/1 Hz pacing and the guide states the limits on save persistence.
- [v1.4, superseding initial package research]: Nesturbator v0.1.20's published receipt, LibFuturo relocated-consumer checks, and native macOS host qualification all passed. Keep this one-profile/generated-NROM route experimental because broad game/board compatibility and NES save behavior were not qualified. The separate NES workstream must assess its own package pin and acceptance scope; no upstream receipt wait remains.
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
- [Phase 12]: Keep NES explicitly experimental after the v0.1.20 receipt, relocated consumer, host suite and installed-app checks pass. Those checks prove the generated cartridge and the local host path, not broad title/board compatibility or persistent NES saves.
- [Phase 13]: Keep Phase 13 replay scenarios on the exact Nesturbator v0.1.20 profile and generated NROM fixture. — This gives both independent boundaries fixture-owned expected outcomes without expanding compatibility claims.
- [Phase 13]: Use one validated scenario snapshot with distinct consumer and app run IDs; skip the app when the relocated consumer fails. — Exact identities and ordered observations prevent stale or mismatched evidence from producing a passing replay report.
- [Phase 13]: Treat visible error alerts during refusal and retry controls as expected negative-test behavior; a successful replay should not show one. — Native checks deliberately trigger an error path, validate the alert copy, dismiss it, and then verify recovery.
- [Phase 14]: Keep the first-frame production oracle at native backing scale; use bounded 1x raster only for selected replay evidence PNGs.
- [Phase 14]: Keep images diagnostic; require independent relocated-consumer and installed-player fixture oracles.
- [Phase 14]: Leave CI-01 pending until Plan 14-02 implements failure-artifact retention.
- [Phase 15]: Promoted the Phase 14 PNG/SHA-256/replay-record mechanics into an always-compiled LF_HOST_DIAGNOSTICS writer, not a test seam.
- [Phase 15]: Retained the at-open content SHA-256 and bounded byte length even when capture is inactive, so Start can identify content without re-reading.
- [Phase 15]: Typed the dual installed-test diagnostics slot with the existing test observer block, avoiding a change to LFHostSessionTesting.h.
- [Phase 15]: Branch the diagnostics bundle shape on manifest status plus INCOMPLETE/events.jsonl cross-checks so inconsistent marker/status combinations fail both ways.
- [Phase 15]: Mirror the writer's exact event-record contract without replay lifecycle ordering because an arbitrary user session has no fixed scenario.
- [Phase 15]: Verifier is self-contained stdlib-only and reuses only the PNG-reopen approach, not the schema-2 replay report validator.
- [Phase 17]: A report-write failure never publishes a partial report: a capture stays an interrupted bundle with no report pair and a failure record publishes nothing; the mid-pair stage writes report.json first then removes it.
- [Phase 17]: Verifier bounds are mechanically tied to the compiled writer by a restricted integer-product parser that fails by constant name on drift.
- [Phase 18 planning]: Use three sequential tracer-led plans — save pair and `verify-save`; retention store and prune; delete-all and canonical route. Keep the save publication and diagnostics store Foundation-only so they are unit-testable in `host_diagnostics`, preserve the three-plan cap, and keep every existing journey unchanged.
- [Phase 18]: Save publishes the report pair with one exclusive directory rename for a new folder and staged backups with rollback for an existing folder; the save panel result is treated as the destination folder path.
- [Phase 18]: Retention prunes to nine existing bundles before both capture start and failure-record creation, so the absolute cap is ten for either path.
- [Phase 18]: Whole-bundle removal renames to a hidden quarantine, deletes with FTS_PHYSICAL, and restores the original name on failure; non-bundle files and the root are never touched.
- [Phase 18]: Delete-all removes enumerated real bundles only, sums regular-file bytes for fully removed bundles, and rmdir's the root only when empty.
- [Phase 18]: Arm state is in-process and disarms on Start/Stop, Inspect, Copy, Save, and capture start; verify-save validates failure reports with the failure-event shape.
- [Phase 19]: Pin excluded-surface facts with unique single-line phrases so earlier prose cannot satisfy a new docs pin.
- [Phase 19]: Prove launch idleness statically: exactly one _objc_msgSend$startDiagnosticsCapture reference, inside toggleDiagnostics:, and none in applicationDidFinishLaunching: or startHost.
- [Phase 19]: Add four calibration mutations (missing support copy, stripped support selector, reintroduced crash handler, launch-time capture) for 19 total.

## Verified Evidence and Remaining Gates

- Phase 14 passed goal verification with all four roadmap success criteria met. 55/55 replay contract tests, the canonical replay integration (`result=pass`), the exact canonical replay command, `host_nes_input`, the workflow contract checker (15 negative controls), docs, and actionlint passed. The clean experimental build measured 80 s. See [verification](phases/14-correlated-replay-and-ci-evidence/14-VERIFICATION.md), [review disposition](phases/14-correlated-replay-and-ci-evidence/14-02-REVIEW-DISPOSITION.md), and [Plan 14-02 summary](phases/14-correlated-replay-and-ci-evidence/14-02-SUMMARY.md). The hosted native workflow has not been run in this session; its wiring is contract-checked and the same commands pass locally.

- Phase 12 passed all six requirements: exact v0.1.20 release/receipt and relocated consumer checks, 39/39 host-capable native CTests, 14/14 installer controls, and matching signed candidate/installed-app readback. The installed app was opened to its no-content screen and closed. Earlier restricted-workspace Cocoa/AVFAudio failures are historical and superseded. See [verification](milestones/v1.4-phases/12-experimental-nes-playback-in-the-macos-player/12-VERIFICATION.md), [Plan 12-05 summary](milestones/v1.4-phases/12-experimental-nes-playback-in-the-macos-player/12-05-SUMMARY.md), [UI review](milestones/v1.4-phases/12-experimental-nes-playback-in-the-macos-player/12-UI-REVIEW.md), and [final evidence](milestones/v1.4-phases/12-experimental-nes-playback-in-the-macos-player/evidence/experimental-nes-v0120-native.json).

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


- Execute Phase 18 with `$gsd-execute-phase 18 --ws macos-player`; it will run the three planned waves (save pair and verify-save, retention pruning, delete-all and canonical route) with the installed-player checks.
- Then continue through Phase 19 under the standing rolling-progress authorization.


## Deferred Items

Items acknowledged and deferred at milestone close, most recent first:

| Category | Item | Status | Deferred At | Milestone |
|----------|------|--------|-------------|-----------|
| quick_tasks | 261104-bj7-increase-the-outer-relocated-macos-host- | partial | 2026-12-06 | v1.3 |
| seeds | SEED-261203-268 | dormant | 2026-12-06 | v1.3 |
| seeds | SEED-261203-ddq | dormant | 2026-12-06 | v1.3 |
| seeds | SEED-261203-lqx | dormant | 2026-12-06 | v1.3 |

### Blockers

No active product blockers. v1.5 shipped and is archived; the v1.6 roadmap is defined and Phases 16–17 are complete. Phase 18 is planned and ready to execute.
