---
gsd_state_version: "1.0"
milestone: v1.3
milestone_name: Linux Profile-Aware Reference Host
current_phase: 8
current_phase_name: Ubuntu Window, Picker, and Audio Feasibility
current_plan: 5
status: In Progress; Plans 08-04–08-06 are reviewed, with native qualification still gated on read-only delivery signals and a separate approval before any new send
stopped_at: Completed 08-04 offline delivery diagnosis
last_updated: "2026-12-04T00:33:56.000Z"
last_activity: 2026-12-03
state_head: 1ccc503dc4fdb21cffbc13e80dff48ed56d43306
progress:
  total_phases: 4
  completed_phases: 1
  total_plans: 6
  completed_plans: 4
  percent: 25
---

# Project State

## Project Reference

See [project context](../../PROJECT.md), the [v1.3 milestone context](MILESTONE-CONTEXT.md), [requirements](REQUIREMENTS.md), [research synthesis](research/v1.3-linux-profile-aware-host/SUMMARY.md), and the [current roadmap](ROADMAP.md).

**Core value:** A core and host can integrate correctly from explicit, testable rules, with predictable ownership, timing and failure behavior.
**Current focus:** Phase 8 — Ubuntu Window, Picker, and Audio Feasibility

Keep AWS identifiers, account details, credentials, raw output, and certificate fingerprints out of this repository. See [08-TARGET-ACQUISITION.md](phases/08-ubuntu-window-picker-audio-feasibility/08-TARGET-ACQUISITION.md) and [AMI bootstrap research](phases/08-ubuntu-window-picker-audio-feasibility/08-AMI-BOOTSTRAP-RESEARCH.md).

## Current Position

Current Plan: 5
Total Plans in Phase: 6

**Historical Phase 8 readiness and deployment checkpoint (2026-12-02):** Admin SSO was restored, readiness recorded the active compositor/session services and audio route, and the fixed feasibility document plus original-VM policy passed prior private readback. The 14-package allowlist was authorized inside one bounded feasibility invocation using existing package indexes only. That readiness snapshot did not guarantee an unlocked session at invocation time. Keep the VM and its state; no current guest operation is running.

**Historical initial Phase 8 reconciliation (2026-12-02):** The first local result was inconclusive after the private helper and workspace used different envelope schemas. An earlier bounded lookup found no exact command, but the later complete read-only audit recovered the original command. The prior “not found” state is superseded. The original byte-pinned evidence and first reservation remain preserved in [the first-attempt summary](phases/08-ubuntu-window-picker-audio-feasibility/08-02-FIRST-ATTEMPT-SUMMARY.md).

**Phase 8 result after attempt 2 (2026-12-03):** The authorized content-only stack update completed once. The fixed feasibility document reads back as version 2 with the expected digest; stack identity and effective IAM policy are unchanged, and temporary S3 transport cleanup passed. The sole approved replacement was then sent once after the complete prior-command and overlap audit. Its terminal result is `Failed`/22 with blocker `desktop_session_missing`; cleanup passed, package setup was `not_run`, SDL was not built, and the window, picker, event-loop, and audio probes did not run. Attempt-2 evidence is saved separately and validates as `blocked`, `candidate_selected=false`; the original byte-pinned evidence remains unchanged. The private helper's offline suite and the local Phase 8 preflight pass after fixing empty S3 responses, AWS CLI body-path handling, and operation-deadline budgeting. The one-replacement allowance from 08-02 is consumed. The 08-03 amendment separately authorizes one content update and one attempt on the same VM, subject to its gates. See [Plan 08-02 summary](phases/08-ubuntu-window-picker-audio-feasibility/08-02-SUMMARY.md), [attempt-2 evidence](phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement-attempt-2.json), [validation](phases/08-ubuntu-window-picker-audio-feasibility/08-VALIDATION.md), and [plan check](phases/08-ubuntu-window-picker-audio-feasibility/08-PLAN-CHECK.md).

**Phase 8 Plan 08-03 result (2026-12-03):** The owner restored the configured admin session; no further login is needed now. The authorized v2-to-v3 content-only update completed once. Exact document content/version readback passed, the existing stack identity and effective policy were unchanged, and temporary S3 transport cleanup passed. The sole attempt-3 SSM send then reached terminal `Failed` with response code `-1` and no guest result. The private reservation-aware readback recovered the sanitized terminal record without another send. The evidence validator now passes with `status=blocked`, `candidate_selected=false`, `send_count=1`; attempt-1/2 records remain pinned. AWS documents response `-1` as a command that has not started on the managed node or was not received. No package setup, SDL build, window, picker, event-loop or audio probe is evidenced. See [Plan 08-03 summary](phases/08-ubuntu-window-picker-audio-feasibility/08-03-SUMMARY.md), [attempt-3 evidence](phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement-attempt-3.json), and [validation](phases/08-ubuntu-window-picker-audio-feasibility/08-VALIDATION.md).

**Phase 8 delivery-diagnosis replan (2026-12-03):** the maintainer selected read-only attempt-3/EC2/heartbeat diagnosis with existing approved permissions only. Console markers may be read only when already authorized, are supplementary, and are filtered in memory. Any missing, stale, ambiguous, or unavailable required signal blocks further dispatch. Plans 08-04–08-06 passed structure and independent review; the first review findings were resolved. No active AWS permissions, current VM health, heartbeat, or console marker availability have been checked in this planning work. Plan 08-04 is the next step: implement and validate the offline diagnostic evidence contract, followed by bounded read-only route diagnosis. Any additional guest operation still requires a separate explicit approval after fresh gates and independent review.

**Phase 8 plan graph repair (2026-12-03):** GSD correctly treated blocked summaries for the already-consumed 08-02/08-03 attempts as non-completion records, which left 08-04 not ready. Those two plans are now marked `status: superseded`; their blocked summaries and attempt evidence remain unchanged and hash-pinned in the [retirement record](phases/08-ubuntu-window-picker-audio-feasibility/08-RETIREMENT.md). The active graph is 08-04 → 08-05 → 08-06, with the separate explicit approval before any future send unchanged. This graph repair made no cloud or guest request.

**Phase 8 Plan 08-04 code review follow-up (2026-12-04):** An independent review found that unhashable JSON field values could produce a traceback. Commit `1ccc503` adds exact string guards and CLI refusal cases; all 14 offline tests, preflight, and attempt-3 validation pass. See the [code review](phases/08-ubuntu-window-picker-audio-feasibility/08-04-CODE-REVIEW.md), [fix report](phases/08-ubuntu-window-picker-audio-feasibility/08-04-REVIEW-FIX.md), and [updated Plan 08-04 summary](phases/08-ubuntu-window-picker-audio-feasibility/08-04-SUMMARY.md). No AWS, SSM, guest, or GUI operation occurred. Plan 08-05 remains next.

**Historical launch diagnostic (2026-11-30):** The filtered authorization decode succeeded. It reports `allowed=no`, `explicit_deny=no`, action `ec2:RunInstances`, and resource type `ec2:instance`. The launch-template context and `IsLaunchTemplateResource=true` condition matched, and the exact reviewed `RunInstances` Allow statement matched as a whole. This excludes that statement's action/resource/condition fields as the explanation, but does not identify another effective-policy layer. The persistent `GetRole` diagnostic passed its focused checker and full offline preflight. An earlier noninteractive SSO refresh succeeded; the SDK GetRole call then timed out before an IAM response, while a TLS-only endpoint probe succeeded. The corrected refresh-enabled CLI path passed offline tests but its single live attempt returned `invalid-request` during SSO refresh, before IAM GetRole. Static request/cache review found no reproducible local mismatch; because the server explanation was discarded, a fresh sign-in may be needed but is not proven necessary. No service-level result has been obtained, so boundary presence remains unknown. No browser login, policy change, or VM operation occurred; VM status is unverified. Temporary SDK and in-memory credential cleanup were verified.

**Historical November 30 no-login stop (superseded for the authorized fixed-stack deployment):** The earlier DryRun still denies authorization without an explicit-deny marker, and its reviewed Allow statement matches; the effective-policy cause remains unknown. The exact-role SDK read timed out before a service response, and the corrected refresh-enabled CLI read stopped at SSO refresh with `invalid-request`. The no-refresh split-decoder route stopped at `sso.token` with `credentials-unavailable`, before role credentials, DryRun, or decode. Do not change policy or use the older policy-mutating decoder path. Preserve the no-login stop; once the maintainer explicitly chooses to restore identity, repeat the same no-write diagnostic. Do not launch a VM until the denial is concrete and reviewed.
Phase: 8 (Ubuntu Window, Picker, and Audio Feasibility) — IN PROGRESS, BLOCKED
Plan: 08-05 of 6 (halted before cloud access)
Status: The sanitized delivery record validates as blocked because no tracked, reviewed read-only invocation route could be proven. No AWS call, guest send, or GUI action occurred. Native behavior remains unqualified.
Last activity: 2026-12-04
Owner direction (2026-11-29, refined 2026-12-02): Keep one VM running through the entire Phase 8 validation with no automatic guest shutdown or account-side expiry; explicitly terminate and verify cleanup only after all checks complete. Do not terminate/recreate for ordinary diagnostics. Do not repeat sign-in without local evidence. Keep least privilege, no public ingress/SSH, and keep all AWS identifiers, credentials, challenge material, and raw output out of this repository.
Next action: The adapter is authorized only within existing permissions. The untracked local policy source omits `ssm:GetCommandInvocation`, and effective permission is unverified. Do not change IAM or make a cloud request to probe access. Keep 08-05 stopped until a reviewed source proves the exact read is already allowed; otherwise a separate scope decision is needed for any permission change. Do not start 08-06 or send a guest command; SDL stays unselected and Phases 9/10 stay gated. No sign-in, browser, Chrome, GUI, or manual workstation action is needed.


## Progress

**Progress:** [███░░░░░░░] 25%
**Phases Complete:** 1 of 4
**Plans Complete:** 4 of 6 active plan summaries (Phase 7: 2; Phase 8: 08-01 and 08-04). Retired attempts 08-02 and 08-03 remain historical evidence, not live plans.
**Active Plan:** 08-05 (halted; awaiting a tracked, reviewed read-only route)

## Performance Metrics

The Phase 5 Plan 05-01 run took 46 minutes (2 tasks, 8 files). The [v1.1 phase verification](milestones/v1.1-phases/03-a78-console-select/03-VERIFICATION.md) and [milestone audit](milestones/v1.1-MILESTONE-AUDIT.md) preserve the prior route and results.
**Per-Plan Metrics:**

| Plan | Duration | Tasks | Files |
|------|----------|-------|-------|
| Phase 5 P1 | 46min | 2 tasks | 8 files |
| Phase 5 P2 | 17min | 2 tasks | 9 files |
| Phase 5 P3 | 20min | 2 tasks | 8 files |
| Phase 08 P04 | 21min | 2 tasks | 2 files |

## Session Continuity

**Last session:** 2026-12-04T01:05:18.000Z
**Stopped At:** 08-05 blocked before any AWS read; no tracked, reviewed invocation route exists in this checkout
**Resume File:** .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-05-PLAN.md
**Next actor:** the maintainer acts only if choosing to change the existing permission boundary. The authorized adapter is not implemented because the local permission source omits the exact invocation-read action and effective permissions are unknown. No cloud action is pending. If the maintainer retains the current boundary, work remains stopped; any later guest send still needs separate explicit approval.
**Next command after context reset:** `$gsd-discuss-phase 8 --ws macos-player` — revisit whether to keep the current permission boundary or authorize the unscoped invocation-read action. No AWS call or guest send occurs in that discussion.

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
- [Phase 8]: Keep SDL 3.4.20 unselected until real Ubuntu desktop window/fullscreen, picker/event-loop, and A78/DMG audio paths pass in the accepted isolated VM session.
- [Phase 8]: Do not substitute Docker, Xvfb, browser, headless, emulated, macOS, or physical-hardware evidence for the required Ubuntu desktop session.
- [Phase 01-product-a78-playback-app]: Keep the product app fixture-free and consume only the installed public LibFuturo package.
- [Phase 01-product-a78-playback-app]: Bundle only an explicit list of project, core, and palette notices; keep generated diagnostic content in build output.
- [Phase 01-product-a78-playback-app]: Describe release signing, notarization, and Applications installation as pending release gates without exposing workflow phase labels in user documentation.
- [Phase 8]: The v2-to-v3 content update and sole attempt-3 SSM send are consumed; response -1 with no guest output leaves Phase 8 blocked, and this plan must not retry. — The exact reservation readback and validated evidence record send_count=1, terminal Failed/-1, and no guest result. Any further guest operation requires a separately reviewed scope and explicit authorization.
- [Phase 08]: The delivery diagnosis is a timestamped observation snapshot and cannot authorize or dispatch a later send.
- [Phase 08]: Optional console markers remain sanitized and non-authorizing; unavailable or ambiguous reads cannot replace the heartbeat gate.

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
- v1.3 has not qualified Linux desktop behavior. Phase 8 requires a real Ubuntu 24.04 desktop window, picker, event loop, and audio stream; a macOS or headless result cannot substitute.
- Phase 8 attempt 1 and attempt 2 both stopped at guest preflight (`Failed`/22); attempt 3 returned `Failed`/`-1` with no guest result. Its exact sanitized record validates as blocked, and the Plan 08-03 send is consumed. No package changes or native probes are evidenced; SDL remains unselected. Plans 08-04–08-06 add offline validation and read-only diagnosis, followed by a conditional one-shot operation only after a separate review and explicit approval.
- Hosted v1.3 acceptance remains pending until the exact tested LibFuturo source commit is present on an authorized remote ref containing the selected workflow and results are bound to the exact artifacts.

## Operator Next Steps

- Execute the reviewed Phase 8 plans in order. Preserve the original VM, least privilege, no-SSH/no-ingress boundary, and package allowlist; stop before any send if a required existing read route or signal is unavailable.
