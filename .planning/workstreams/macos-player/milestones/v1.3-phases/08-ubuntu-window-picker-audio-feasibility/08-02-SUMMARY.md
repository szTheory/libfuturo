---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "02"
subsystem: linux-desktop-feasibility
tags: [ubuntu-24.04, sdl3, ssm, audio, portal, evidence]
requires:
  - phase: 08-ubuntu-window-picker-audio-feasibility
    provides: Existing Ubuntu 24.04 x86_64 desktop readiness snapshot and fixed guest-runner scope
  - phase: 07-exact-a78-and-dmg-consumer-qualification
    provides: Exact A78 and DMG source/relocated-consumer evidence
provides:
  - Exact read-only recovery of the original Phase 8 command and its guest preflight blocker
  - A validated, separate recovery record with zero replacement sends and candidate unselected
  - Evidence-adapter controls that require reservation-bound SendCommand hash provenance
affects: [HOST-13, QUAL-05, macos-player-v1.3]
actuals:
  tokens: not-measured
  tasks: 3
  commits: 0
tech-stack:
  added: []
  patterns:
    - Preserve recovered command results while representing unobserved request provenance as unknown.
    - Require the request hash to match the deployed service hash before selecting a native candidate.
key-files:
  created:
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-02-SUMMARY.md
  modified:
    - scripts/check-ubuntu-desktop-feasibility.py
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement.json
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-VALIDATION.md
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-PLAN-CHECK.md
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-REVIEW.md
    - .planning/workstreams/macos-player/ROADMAP.md
    - .planning/workstreams/macos-player/STATE.md
    - .planning/workstreams/macos-player/state.json
    - ../aws-personal/scripts/libfuturo-rolesanywhere.py
    - ../aws-personal/scripts/check-libfuturo-aws-local.sh
key-decisions:
  - "The original command's exact readback remains historical; one same-VM replacement is separately authorized and gated by fresh complete audits."
  - "A missing unlocked desktop session is the actual guest blocker; package setup and native behavior are not inferred."
  - "One conditional content-only document update, bounded existing-session unlock/restore, and one replacement invocation are authorized by the amended Plan 08-02; any extra external transport is not."
patterns-established:
  - "Keep initial invocation evidence immutable and store recovered-command evidence separately."
  - "Do not copy a deployed document hash into the SendCommand hash field when the request/reservation value was not returned."
requirements-completed: []
requirements-deferred: [HOST-13, QUAL-05]
coverage:
  - id: D1
    description: "Portable payload and evidence checks reject unbound recovered-success evidence and preserve the original attempt."
    requirement: QUAL-05
    verification:
      - kind: integration
        ref: "08-VALIDATION.md"
        status: pass
      - kind: other
        ref: "08-REVIEW.md"
        status: pass
    human_judgment: false
  - id: D2
    description: "The exact original SSM result is retained as Failed/22 with missing unlocked-session blocker, cleanup pass, package setup not run, and zero replacement sends."
    requirement: HOST-13
    verification:
      - kind: integration
        ref: "evidence/desktop-feasibility-replacement.json"
        status: pass
    human_judgment: false
  - id: D3
    description: "A real Ubuntu window/fullscreen, picker/event-loop, and A78/DMG audio probe has not run; SDL selection remains blocked."
    requirement: HOST-13
    verification:
      - kind: other
        ref: "08-VALIDATION.md; exact original-command recovery and guest blocker"
        status: blocked
    human_judgment: false
duration: not-measured
completed: 2026-12-02
status: blocked
---

# Phase 8 Plan 02: Ubuntu feasibility runner and exact recovery

The fixed runner, offline safeguards, deployed document, and target policy had passed their prior checks. The exact original command was later recovered by a read-only audit. It terminated `Failed` with guest exit `22` at `unique_unlocked_desktop_session_missing`; cleanup passed, package setup was not run, and SDL was not built. The native window, picker, event-loop, and audio scenarios remain unrun. No replacement command or later VM operation was issued.

## Results

1. **Portable payload and evidence adapter — pass.** The offline preflight passed, including controls for missing or contradictory SendCommand hash provenance, successful-but-unbound recovered output, evidence tampering, and candidate selection. The pinned SDL 3.4.20 archive digest passed. The standard follow-up code review is clean.
2. **Private runner and exact resource binding — incomplete.** The previous deployed document/version, effective policy, and original VM readback passed. The private helper now reports the hash held in the original reservation and checks it against the service hash. Its current full offline checker stops before the helper assertions because the checked private proposal document is stale relative to the helper's expected canonical content (`contract-mismatch`); no AWS request was made by the checker.
3. **Original command recovery — blocked.** The completed audit found the exact original terminal command. The original sanitized result did not include the reservation-bound SendCommand hash, so the new evidence records `document.send_sha256: null` rather than inferring it from the deployed document. It preserves terminal status `Failed`, response code `22`, guest blocker, cleanup, and zero replacement sends. The validator reports `status=blocked`, `candidate_selected=false`.

## Remaining acceptance

`HOST-13` and `QUAL-05` remain deferred. The phase does not select SDL and cannot start Phase 9. The current plan explicitly makes an exact original-command match readback-only. The next proposed route is one revised, fixed operation on the same VM: inspect session state, unlock exactly one existing graphical session programmatically if required, verify it is uniquely unlocked, then run the already approved 14-package feasibility probe. Stop if there is no session or if it is ambiguous. Refresh only the existing fixed document content if required; preserve the current IAM policy, stack identity, VM, no-SSH/no-ingress boundary, and package allowlist. Do not retry.

This route changes the VM screen-lock state and goes beyond the current recovered-command authorization. It requires `$gsd-discuss-phase 8 --ws macos-player`, followed by a reviewed scope amendment and plan before any document deployment or guest action. The owner does not need to open Chrome, use a GUI, or manage a workstation for the proposed operation.

## Checks and evidence

- The portable preflight passed with no AWS, network, or GUI use; the pinned SDL archive digest passed.
- The recovery evidence is structurally valid and remains blocked with candidate false.
- The fixed-path CLI failure control passed; output contains only a generic local-operation reason.
- The private offline checker stopped before its later helper checks on the stale proposal's `contract-mismatch`; it issued no AWS request.
- Python syntax and private checker shell syntax passed. Exact commands and results are in [validation](08-VALIDATION.md).

## Evidence limits and handoff

The preserved first evidence file remains byte-for-byte unchanged. The separate recovery artifact contains only sanitized command facts and does not include AWS identifiers, raw output, or credentials. The recovery artifact and updated `.planning` records are saved in the shared worktree but are not committed; many unrelated workstream changes were already present, so no broad staging or commit was attempted.

## Resumed authorization and blocker (2026-12-02)

The maintainer approved the revised fixed operation, including one exact existing-session unlock/restore and the 14-package allowlist. The earlier scope-decision handoff above is superseded. The immutable recovered original record stays at `evidence/desktop-feasibility-replacement.json`; the single replacement result has its own `evidence/desktop-feasibility-replacement-attempt-2.json` path, so it cannot overwrite historical evidence.

Local preflight, runner safety controls, syntax checks, and SDL archive verification pass. The private offline checker reaches all fixture groups but exits at its CloudFormation inline-body limit: 54,659 bytes exceeds the 51,200-byte direct request cap. After the maintainer restored the exact admin-profile SSO session, the read-only AWS audit recovered the original Failed/22 command with zero replacement sends. The guarded content update failed locally before reservation or CloudFormation submission. No stack update, S3 write, or replacement send occurred. The historical original and its byte-pinned evidence remain unchanged.

The maintainer need not sign in again for this active session. Routine guest operations use the scoped machine role. The former TemplateURL scope decision is superseded by the explicit 2026-12-03 authorization recorded in `08-CONTEXT.md`.

---
*Phase: 08-ubuntu-window-picker-audio-feasibility*
*Plan: 02*
*Recorded: 2026-12-02*

## 2026-12-03 authorized transport continuation

The authorized private helper now stages the same 54,659-byte content-only CloudFormation proposal through a temporary private S3 `TemplateURL`, preserving the existing stack, resource, effective policy, document scope, target, package allowlist, and one-replacement limit. The durable owner-only transport journal, no-repeat ambiguity handling, checksum-bound readback/cleanup, stable request token, and terminal stack/template reconciliation are covered by focused failure injection. Independent helper review, amended plan recheck, and the full private offline checker pass. The earlier handoff asking whether to authorize this transport is superseded; the maintainer has authorized it.

As of this continuation, no AWS write or replacement send has occurred in the resumed run. The next action is the already-authorized single content-only stack update through the exact-profile helper. If it returns an ambiguous result, do not resubmit; retain the journal/object and reconcile by readback. After successful exact document/policy/resource readback and verified temporary-object/bucket cleanup, repeat the complete pre-send audit and use the sole authorized same-VM replacement. Native Phase 8 behavior remains unqualified; Phases 9 and 10 remain gated.

## 2026-12-03 transport failure diagnosis and toil reduction

The first authorized update invocation stopped while configuring its temporary bucket. AWS CLI succeeded at a no-body S3 operation, but the helper incorrectly required JSON output; cleanup hit the same parser defect. Read-only `HeadBucket` confirmed that the exact temporary bucket was absent afterward. The local transport journal was then removed through the fixed cleanup command. The upload had not begun, no content-update reservation was written, and CloudFormation was not called; the authorized content update remains unused.

The private helper now accepts empty successful responses only for its five known no-body S3 calls and retains readback checks after cleanup. For auth, the first audit found the cached access token expired while the refresh token remained available. A normal read-only AWS CLI STS identity call refreshed that existing session; no sign-in or browser was needed. The helper now uses that same supported refresh-on-use path only after the exact pre-request cached-credentials failure, validates the exact admin principal, and retries the direct operation once with refresh disabled. If the refresh session itself is no longer valid, the operation stops for explicit authentication rather than starting a hidden login flow.

The new failure-injection cases and the complete private offline checker pass after these fixes. No CloudFormation write, template upload, or guest replacement has occurred. A fresh audit remains inside the next single authorized content-update invocation.


## 2026-12-03 replacement outcome and current stop

The authorized one-time content-only stack update completed successfully. The fixed document is version 2 with the expected content digest; stack identity and effective IAM policy are unchanged, and the temporary S3 object/bucket transport was cleaned up and verified. The private helper was corrected to accept only known empty no-body S3 successes, pass a plain filesystem path to AWS CLI `s3api put-object`, and separate preflight time from the 900-second guest window while respecting the shared SSO worker's per-call deadline. It also silently refreshes the exact cached SSO profile through a bounded read-only STS identity check only when the cached access credentials are unavailable before a service request; it does not start a browser or login flow. Its focused tests, full offline checker, and independent review pass.

The sole approved same-VM replacement was sent exactly once after complete command-history and overlap audits. Exact readback returned terminal `Failed`/22 with blocker `desktop_session_missing`. Guest cleanup passed. Package setup was `not_run`, installed count was zero, SDL was not built, and the native window, fullscreen, picker, event-loop, and audio probe did not run. Candidate selection is false. The original byte-pinned evidence is unchanged; the sanitized result is recorded in [attempt-2 evidence](evidence/desktop-feasibility-replacement-attempt-2.json).

The current fixed operation can unlock and restore one existing graphical Ubuntu X11 session. It cannot create a session. AWS documents the supported Linux `dcv create-session` lifecycle, including console sessions, and allows only one console session at a time; console and virtual sessions cannot coexist. Any proposed provisioner must inventory sessions/connections and fail closed on ambiguity. See [Starting Amazon DCV sessions](https://docs.aws.amazon.com/dcv/latest/adminguide/managing-sessions-start.html) and [Understanding Amazon DCV sessions](https://docs.aws.amazon.com/dcv/latest/adminguide/managing-sessions-intro.html). The one-send limit is consumed, so no further guest command is authorized under this plan. Phase 8 remains blocked and Phases 9–10 remain gated. The recommended next step is to discuss and review one parameter-free session-provisioning operation on the existing VM, fail closed on ambiguity, and use a separately authorized bounded feasibility run. This is a new guest-operation scope and requires explicit authorization; no login or manual GUI action is required now.

Validation completed: `--validate-native-replacement-evidence` returned `status=blocked`, `candidate_selected=false`; original recovery validation remained blocked as expected; `--preflight` passed with `aws_called=false`, `network_used=false`, and `gui_launched=false`. The first evidence SHA-256 remains `2040ded31f602861da2286df6cc38f3fb23d621b37095983512078c8ad0a1f6a`.
