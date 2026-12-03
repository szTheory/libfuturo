# Phase 8 Plan 01 Review

**Reviewed:** 2026-11-21 local project date
**Disposition:** Safe only as a read-only target-access gate; cannot complete Phase 8.

## Independent review findings and corrections

The initial GSD plan check found that Plan 08-01 claimed `HOST-13` and `QUAL-05` even though it only records target availability, and that the summary verification described assertions without commands. Corrections applied:

- Plan frontmatter now has `requirements: []`; it makes no Phase 8 requirement-coverage claim.
- Both `<automated>` entries contain explicit `rg`/`test` assertions for the exact evidence values, blocked summary, deferred requirements, resume trigger, and absent phase verification.
- The blocked summary now states the full VM trigger verbatim.
- The local assertion command passed against the current report and summary. `gsd_run query init.phase-op 8 --ws=macos-player` confirms one plan and no Phase 8 verification record.

The checker reported valid plan structure after the coverage correction. A final independent recheck after the assertion edits was requested but did not return within the bounded follow-up; no final checker pass is claimed for that last edit. The assertions were run directly and passed.

## Phase boundary

This plan is actionable only to record the target-access blocker. It does not satisfy the roadmap's real desktop window/fullscreen, picker/event-loop, or A78/DMG audio-stream criteria. Keep Phase 8 incomplete, `HOST-13` and `QUAL-05` deferred, and SDL 3.4.20 unselected. After the exact Ubuntu VM trigger is met, create and review a separate plan covering the native acceptance criteria.

No VM, container, native UI, audio, browser, or hardware work was attempted for this review.

## 2026-12-02 Plan 08-02 review

**Disposition:** Blocked pending a maintainer scope decision.

The independent checker found that Plan 08-02's Task 2 requires a dedicated SSM document and exact IAM grant in the private sibling AWS repository. Phase 8's accepted context explicitly defers sibling-repository operations, so the plan cannot execute as written. The checker found no requirement-coverage blocker beyond this scope conflict; HOST-13 and QUAL-05 are covered by the planned real VM scenarios, and local preflight remains distinct from desktop acceptance.

the maintainer subsequently accepted the narrow recommendation to add only this fixed, tag-scoped SSM probe operation. The scope exception is recorded in `08-CONTEXT.md`; the planner is revising 08-02 to reflect it, after which the plan must pass independent re-review before execution. The first review remains as historical evidence of the conflict under the former context. The VM is still ready; window/fullscreen, picker/event-loop, and audio behavior remain `not_run`; SDL 3.4.20 remains unselected.

## 2026-12-02 guest prerequisite amendment

the maintainer additionally authorized the exact 14-package Ubuntu allowlist recorded in `08-CONTEXT.md`, limited to missing packages installed inside the same fixed, bounded SSM invocation before the probe build. Existing package indexes must be used; `apt-get update`, any package outside the allowlist, restart/reboot, retry, and a second invocation remain excluded. This supersedes the earlier no-additional-package clause only for that allowlist. Plan 08-02 encodes the scope and stop conditions. The updated structure passed GSD validation, but the independent semantic review and runner checks remain pending before execution. Native behavior remains `not_run`.

**GSD plan-structure check (2026-12-02):** `gsd_run query verify.plan-structure .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-02-PLAN.md --ws=macos-player` returned `valid: true`, with no errors or warnings and all three tasks structurally complete. This verifies plan shape only; it does not replace the independent scope/security review or the required fresh runner preflight.

**Final independent recheck (2026-12-02):** The reviewer confirmed the exact 14-package scope is correctly limited to the same invocation, with the documented stale-index/install-failure stop and no retry. Task 1 and Task 3 native coverage remains intact. The reviewer requested a validation note stating that Task 2's checker lives in the private sibling checkout; that note is now after `<fails_when>`. A follow-up confirmed the final plan is structurally valid with no warnings. This approves the plan shape and package scope only; the private helper security review, offline controls, stack update and native behavior are still pending. Native behavior remains `not_run`.

**Final policy/recovery review (2026-12-02):** The independent plan review passed the Ubuntu 24.04 LTS target contract (`ID=ubuntu`, `VERSION_ID=24.04`), exact 14-package boundary, original-VM policy narrowing, and Task 2 restart-after-ambiguous-update requirement. The private helper review passed the generic authorization-sync binding guard, durable reservation behavior across a fresh-process restart, readback-only recovery, and complete live-policy scope controls. The full private offline checker passed. These reviews authorize proceeding with the already-approved fixed stack sync; they do not claim deployed readback or native desktop behavior. No AWS operation has run during these reviews.

## 2026-12-02 replacement plan check

**Disposition:** The revised plan has valid structure and covers both Phase 8 requirements. The replacement remains gated by implementation checks and fresh AWS readback. Prior reviews apply to the original revision.

- The original evidence and reservation are preserved. The earlier lookup alone cannot prove whether the command reached the VM. The model-shaped history audit exhausts its bounded pages before any deployment. An exact terminal original proceeds only through exact readback. Active, ambiguous, incomplete, or unavailable history stops the operation.
- If recovery finds no original match or overlap, a necessary safety update may change only the content of the existing fixed document through the approved private stack path. The original deployment reservation, effective IAM policy, resource identities, and original tagged VM are the baseline. A second audit immediately before reservation/send guards the one replacement. A lost response permits exact readback only.
- The fixed payload isolates root capture and source from desktop-user writes, holds the root-owned lock through cleanup, and installs cleanup handlers before package work. The same 14 requested package names and existing indexes apply. The transaction must reject upgrades or removals and establish restart suppression before installation.
- SDL selection requires a zero runner exit, an exact successful SSM terminal result and zero guest exit, exact payload and target identities, complete real Ubuntu window/picker/audio observations, and verified cleanup. Recovery cannot claim guest safeguards introduced only in the replacement payload.

**Checked:** OpenGSD `verify.plan-structure` and `frontmatter.validate --schema plan` both passed for `08-02-PLAN.md` in `macos-player`. The planner checked the revised task order, scope amendments and roadmap coverage. Independent plan and implementation review, offline controls, and bounded history readback remain pending before any cloud mutation. This revision performed no AWS requests or guest actions. Phase 8 remains incomplete and SDL remains unselected.

**Execution routing:** The original 08-02 summary is historical and remains on disk. OpenGSD's plan index treats 08-02 as summarized and offers only the old 08-01 gate in its default runnable set. Continue the approved 08-02 recovery explicitly and retain both historical summaries.

## 2026-12-02 original-command recovery

The exact first SSM command was recovered by the complete read-only audit. It terminated `Failed` with guest exit 22 at `unique_unlocked_desktop_session_missing`; cleanup passed, package setup and native probes did not run. The separate evidence record preserves the exact terminal status, response code, target binding, and zero replacement sends. The byte-pinned first evidence remains unchanged.

This result takes the amended plan's explicit recovered-command branch: exact readback only, no replacement send. The earlier readiness result is a time-specific service snapshot and does not override the invocation's missing unlocked session. Phase 8's desktop behavior criteria remain unqualified. Any further guest invocation is outside the current authorization and needs a new scope decision and reviewed plan.

## 2026-12-02 post-recovery review and handoff

The local evidence adapter now preserves the actual original result without claiming that the SendCommand request hash was observed. If a future recovery result supplies a send hash, the adapter requires it to match both the deployed service hash and the value recorded with the reservation. Candidate selection also requires a non-null matching pair. The follow-up standard code review is clean; its previous provenance and path-disclosure findings are closed. Portable preflight and the pinned SDL archive check pass.

The private helper now reports the stored reservation hash through the sanitized result, and its offline checker asserts the hash on recovered and sent routes. Its offline checker previously stopped before those assertions on a stale proposal contract. That mismatch is being repaired under the approved scope; no AWS request resulted from the failure.

## 2026-12-02 final re-review after scope approval

**Disposition:** Plan 08-02 passes the independent scope and structure review after the exact package-transaction correction and explicit `session-unlock.py` ownership. Apt simulation and installation reject any package addition outside the exact 14 approved names, including dependency resolution. Only the exact recovered Failed/22 missing-session invocation qualifies as the prior attempt; a single durable reservation and complete second history/policy/document/target audit gate the sole same-VM replacement. The existing IAM policy and VM identity remain fixed, and the only permitted stack delta is document content if required. The explicit runtime-policy-baseline stop remains in force.

The remaining review flag was stale roadmap/state wording; those artifacts are now reconciled to the user's approval and current execution position. Plan structure passes with three complete task records. Offline local controls pass. The private checker and helper review remain pending; no AWS request or guest action has run in this resumed execution.

## 2026-12-03 TemplateURL amendment review

**Disposition:** Pass for the amended Phase 8 plan and private transport implementation. The independent plan recheck confirmed the maintainer's explicit TemplateURL amendment is limited to the same 54,659-byte content-only document proposal. The independent helper reviews passed the owner-only pre-write journal, exact bucket/object binding, public-access/encryption controls, checksum-bound readback and cleanup, one stable CloudFormation request token, no-repeat behavior after ambiguous results, and retention until exact terminal stack/template reconciliation. The full private offline checker and focused failure-injection suite passed. The inline 51,200-byte request cap and 1 MiB TemplateURL limit remain enforced.

This review authorizes only the already-approved content-only update and its temporary private transport. It does not claim AWS write/readback, replacement send, or native desktop acceptance. No AWS request or guest operation was run for the review. Phase 8 remains incomplete and SDL remains unselected.

## 2026-12-03 response and auth-refresh follow-up

**Disposition:** Pass. Independent helper review confirmed that empty successful output is accepted only for the five S3 operations whose modeled response has no body, after a successful CLI exit; all other empty responses still fail closed. It also confirmed the noninteractive SSO refresh fallback is gated to the direct bridge's exact pre-request `sso.token/credentials-unavailable` status. The fallback runs one deadline-bounded standard AWS CLI `sts get-caller-identity` call using the selected admin profile, with prompts disabled, stdin closed, and CLI attempts capped at one. It verifies the existing caller matcher before retrying the original direct operation once with refresh disabled. No `aws sso login`, device-code flow, credential output, or other error fallback is allowed.

The focused transport regression, expanded inline controls, and full private offline checker pass. These are local checks only; no CloudFormation update, S3 object upload, or guest action is claimed here.

## 2026-12-03 Plan 08-03 final review

**Disposition:** Pass for the exact fixed session-recovery scope. Independent review confirms the plan preserves the same VM, fixed document and effective policy; one content-only v2-to-v3 update; one further SSM send; the exact existing 14-package development allowlist; immutable attempt 1/2 evidence; and the stop against package expansion, SSH/general shell, service restart, reboot, or replacement VM.

The guest operation checks `nice-xdcv` and DCV/logind state inside that already-authorized send before any guest mutation. If virtual-session support is missing or the session/client state is ambiguous, it records a named blocker and consumes the attempt without installing packages or changing sessions. The plan does not require an additional guest query or IAM permission. Reuse keeps the existing `Remote=yes` requirement; a newly created session is accepted only when the unique active Ubuntu X11 logind session's exact display matches DCV JSON `x11-display`. Each deferred validation command has one `[UNVALIDATABLE]` record after its failure criteria. Plan structure and final independent review report zero blockers and zero warnings; the one-way operation is covered by the explicit authorization in `08-CONTEXT.md`.

No source, AWS, SSM, or GUI action was performed during this plan review. The offline lifecycle, private-helper and transport checks, exact cloud readbacks, and guest result remain pending execution. This is plan approval only; it is not evidence of a working Ubuntu desktop or SDL qualification.

## 2026-12-03 delivery-diagnosis replan

**Disposition:** Pass for active Plans 08-04 through 08-06. The independent goal-backward review found no remaining blockers, warnings, or informational findings after the bounded revision.

- The first review's research finding is resolved: each current open question maps to the maintainer's D8-01 through D8-04 decisions. The research leaves active permissions, tracked read-route availability, current VM health, heartbeat, and console-marker delivery explicitly unverified. It directs the executor to stop without a send if a required read is unavailable, and records no IAM expansion.
- The first review's command-validation finding is resolved: all 13 runnable verification commands have one notation after their failure direction. Ten shell bodies passed `bash -n` in inert temporary files; three future Python fixture targets are specifically marked unvalidatable because their plan task creates those files.
- All four D8 decisions are covered. Attempts 1–3 and their evidence remain historical and unchanged. Missing, stale, ambiguous, or unavailable required signals stop before any send. A future fixed operation remains conditional on local preflight, independent review, and the maintainer's separate explicit approval.
- Phase 9 and Phase 10 remain gated until the real Ubuntu native criteria are established.

The active plans pass GSD structure checks. Decision coverage passes 4/4; API coverage declares no external integration; `git diff --check` passes. The phase-wide failing-direction probe retains one historical finding in completed Plan 08-03 Task 2; the active plans have no such finding. No AWS, SSM, guest, GUI, or test command body ran during this planning review. This is plan approval only and does not establish current cloud permissions, VM health, or native desktop acceptance.
