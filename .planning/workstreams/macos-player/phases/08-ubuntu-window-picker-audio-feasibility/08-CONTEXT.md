# Phase 8: Ubuntu Window, Picker, and Audio Feasibility - Context

**Gathered:** 2026-11-21; scope amendments through 2026-12-04
**Status:** Plan 08-08 recorded two reviewed blocked zero-send snapshots: EC2 instance health is impaired and the SSM heartbeat is stale/`ConnectionLost`. Keep the VM untouched and Phase 8 stopped until fresh delivery evidence is eligible; Plan 08-06 still requires independent review and separate explicit approval before any guest command.

<domain>
## Phase Boundary

Establish whether the selected Ubuntu 24.04 x86_64 desktop services can support the profile-aware Linux host before choosing a backend. The phase must exercise a real desktop window and fullscreen path, its real picker and event-loop behavior, and candidate audio-stream behavior for the accepted A78 and DMG profiles. SDL 3.4.20 remains a candidate until the native paths pass. If the required desktop target is unavailable, record that blocker and its exact resume trigger without substituting container or headless evidence.

</domain>

<decisions>
## Implementation Decisions

### Target and evidence boundary
- Keep Ubuntu 24.04 LTS x86_64 as the only target for this feasibility decision.
- An isolated Ubuntu 24.04 x86_64 virtual-machine desktop is the in-scope target for this run, provided it has an interactive session, compositor/display, session D-Bus and portal backend, and an audio stream route. Do not use physical hardware.
- Container, Xvfb, browser, and existing API 8 Linux evidence may diagnose isolated behavior, but they do not qualify the real desktop path.
- Keep local desktop evidence separate from hosted CI and from browser-host v2.3 evidence.

### Candidate backend
- SDL 3.4.20 is a feasibility candidate, not an approved product dependency or version pin.
- Select it only after the bounded native window, picker, event-loop, and audio checks pass; otherwise record the failing contract and a narrow alternative or blocker without adding an unqualified dependency.
- Prefer the smallest local helper over a new dependency when it has lower total maintenance and security cost.

### Window, picker, and lifecycle
- Observe resize and enter/leave standard fullscreen without losing the live test session.
- Exercise the desktop's actual picker through open, cancel, retry, and quit while the event loop remains responsive.
- Preserve callback ownership: copy any accepted path before callback-owned memory expires and hand it to the serialized session owner.

### Audio contract
- Exercise each selected A78 and DMG profile's declared sample format, rate, and channel layout through the candidate stream.
- Record unavailable-device and device-loss behavior as degraded status; do not claim physical audibility.

### Current target-access blocker
- The shared host is Darwin arm64 with Docker available, but no display session, XQuartz, or installed VM manager was found in the read-only inventory.
- Do not launch native Mac Chrome, install virtualization software, or use Docker/Xvfb as a substitute for the Phase 8 desktop acceptance route.
- Resume the native feasibility check when an isolated Ubuntu 24.04 x86_64 VM desktop with compositor/display, session D-Bus/portal, and an audio stream route is accessible.

### the agent's Discretion
- Use the existing Phase 7 relocated-consumer evidence as input and make only the cheapest safe target-availability check before any backend experiment.
- Keep planning and blocker evidence durable in this phase directory; do not modify product source or add SDL until the desktop gate is available.

## 2026-12-02 Scope Amendment — Fixed VM Test Operation

the maintainer accepted the recommendation to extend this phase only for the programmatic operation required to run its desktop feasibility probe. The approved exception is a parameter-free `LibFuturo-DesktopSDLFeasibility` SSM document, an exact-tag-scoped permission for that document and the existing Phase 8 VM, its deployment through the existing private stack, and one bounded invocation/readback on the same VM after local preflights pass.

This decision supersedes the earlier sibling-repository deferral only for those exact files and the bounded operation authorized here. It authorizes the necessary minimal changes in `$HOME/projects/aws-personal`; it does not authorize a general shell, caller-provided command/arguments, SSH, public ingress, service restart, reboot, VM/image/stack replacement, additional package installation, any invocation beyond the one replacement allowed by the later amendment below, or other sibling-repository work. Keep the current VM and existing read path. If the replacement invocation is inconclusive or fails, preserve the result and stop before any further invocation.

## 2026-12-02 Guest Prerequisite Amendment — Fixed Package Allowlist

the maintainer authorized the fixed guest runner, within the bounded replacement SSM invocation described below, to install only missing entries from this exact Ubuntu package allowlist before compiling or running the native probe: `build-essential`, `cmake`, `pkg-config`, `libpulse-dev`, `python3-gi`, `python3-pyatspi`, `gir1.2-atspi-2.0`, `libx11-dev`, `libxext-dev`, `libxrandr-dev`, `libxcursor-dev`, `libxfixes-dev`, `libxi-dev`, and `libxss-dev`. This supersedes only the earlier prohibition on additional package installation. The runner must use the package indexes already present on the VM and must not run `apt-get update`; if a needed package has no usable candidate, the indexes are unavailable/stale, installation fails, or the bounded operation times out, report a named blocker and stop that invocation. Do not retry package setup within the invocation or issue any further SSM command after the single replacement; install no other requested package, restart no service, and do not reboot. Record sanitized installed package versions in the result.

## 2026-12-02 Replacement and Safety Amendment — One Invocation

the maintainer authorized amending Phase 8 to make one replacement attempt after offline preflights and a corrected, bounded, read-only overlap check. Preserve the first attempt's evidence and private reservation unchanged. The replacement needs its own durable exclusive reservation and evidence destination; any failure after reserving consumes that one opportunity. Never infer that the first command was absent from the previous helper's lookup: its predicates required fields that AWS SSM does not return. The replacement check must use the actual AWS response shapes, paginate to completion, stop on active or ambiguous command state, and bind document integrity through the exact numeric `DescribeDocument` version and `SendCommand` request. If a matching command is found, recover that exact command read-only instead of sending another.

The preserved first public evidence record currently has SHA-256 `2040ded31f602861da2286df6cc38f3fb23d621b37095983512078c8ad0a1f6a`; keep it byte-for-byte unchanged even though the corrected probe payload and fixed-document digest will change.

Use only the same original VM, same fixed parameter-free SSM document and existing IAM policy/permissions, with the exact 14 requested package names above. No new document capability, permission, target, VM, stack, ingress, shell, or service operation is approved. The already approved private stack/IaC path may update the content of this same fixed document only as needed to apply the authorized package amendment and correct the demonstrated guest-boundary/readback defects; its effective IAM policy and stack identity must remain unchanged. The replacement's deployed hash must match the reviewed payload. If a required change needs a new capability, permission, target, package request, service restart/reboot, or broader stack change, stop before deployment or invocation.

Before any AWS write, the fixed guest runner must keep root-created output and source files outside desktop-user-writable paths, hold a root-owned single-run lock from before package setup through cleanup, and establish cleanup handlers before any package action. Package preflight must use existing indexes only, install only the missing allowlisted requests with recommends disabled, and fail closed on planned upgrades or removals; it must not refresh indexes or request other package names. Do not accept package/setup completion unless transaction, cleanup, runner exit, SSM terminal invocation, and sanitized evidence agree. The earlier attempt may have changed guest state; that remains unknown unless recovered through exact readback.

## 2026-12-03 Recovered-Command Session-Unlock Amendment

After the exact original command was recovered as terminal `Failed` / guest exit `22` at `unique_unlocked_desktop_session_missing`, the maintainer authorized one revised fixed-document update if required and one bounded operation on the same existing VM. This is the single still-unused replacement opportunity; the recovered command remains immutable, and its zero replacement-send count stays in the separate recovery record. No retry or second replacement is authorized.

The revised runner may inspect all existing active graphical user sessions and proceed only when there is exactly one, and it is the existing `ubuntu` X11 session on the accepted remote desktop. If `LockedHint=yes`, it may call `loginctl unlock-session` for that exact session ID only. It must re-read the same session and the complete active-graphical-session set and verify that the session is still unique, active, and unlocked before any package setup. Missing or ambiguous sessions, unknown lock state, unsupported unlock, failed unlock, changed session identity, or an unobserved unlocked state stop the invocation before packages or probe execution. Do not guess or submit a password, create a session, unlock another session, launch a UI, or emit session identifiers.

If the session was locked before this run, the runner must restore that same session's locked state during bounded cleanup and verify the restoration; it must never lock a session that began unlocked. Cleanup failure prevents a passing result. Keep the approved 14-package allowlist, existing-index-only policy, native probe, 900-second guest limit, root-owned lock, and same-VM/document/identity boundaries unchanged.

The only permitted private deployment change is a content-only update to the existing fixed feasibility document if the emitted, reviewed payload differs. Keep the existing CloudFormation stack, document resource identity, effective IAM policy, target VM, and permission set unchanged. The prior `libfuturo-scoped-setup.py` attempt stopped at runtime-policy-baseline validation before temporary-scope creation or workload writes; do not repeat that deployment path. Before a Phase 8 document update or send, use only the already available read-only policy and target readbacks. If any exact baseline, identity, policy, or history check is incomplete or mismatched, stop before the next write/send and preserve sanitized evidence. The maintainer is not expected to use a GUI or manage the VM manually.

## 2026-12-03 TemplateURL Transport Amendment

the maintainer authorized one temporary private S3 bucket/object and the minimal private-helper/checker changes required to transport the same 54,659-byte content-only CloudFormation proposal through `TemplateURL`. This is transport only: preserve the single permitted `DesktopSDLFeasibilityDocument.Properties.Content` delta, stack/resource identity, complete effective policy, target VM, document scope, package list, and one replacement limit. Keep the 51,200-byte inline guard and the 1 MiB S3-template limit. The transport journal must be owner-only and durable before bucket creation; it binds the unique bucket/object, exact uploaded bytes/checksum, baseline and proposed stack hashes, and stable CloudFormation request token. Create and use only the journaled bucket/object with bucket-owner-enforced ownership, all four S3 public-access blocks, SSE-S3, no ACL, and verified token/hash/size/checksum readback. If bucket creation or upload has an ambiguous result, perform readback only; never retry an upload. Delete only the exact checksum-verified object and task-created bucket, verify both deletions, and retain the journal on identity mismatch or unresolved state. For an ambiguous stack update, retain the object and journal until exact terminal stack/template readback resolves the outcome; a baseline readback also needs a terminal stack event bound to the persisted ClientRequestToken and exact stack ID. The helper must never submit a second stack update. No new IAM permission or SSM capability is authorized by this amendment.


## 2026-12-03 Fixed Session Recovery Amendment

After attempt 2 was sent once and returned `Failed`/22 at `desktop_session_missing`, the maintainer authorized one additional content-only update to the same fixed feasibility document and exactly one further bounded invocation on the same original VM. This is attempt 3; any failure, ambiguity, or result without exact terminal readback consumes the opportunity. Keep the original attempt, attempt-2 evidence, and both prior reservations unchanged. Save attempt-3 evidence at `evidence/desktop-feasibility-replacement-attempt-3.json` with its own durable reservation.

The fixed guest document may inspect `dcv list-sessions`, client connections, and active `loginctl` graphical user sessions. Reuse a single accepted active Ubuntu X11 session under the existing unlock/restore rules. If no active user session exists, it may create exactly one Ubuntu-owned X11 DCV session when no DCV session exists; it may first close one Ubuntu-owned console session only when inventory proves there are no connected clients and no active user session. Fail closed for any other or ambiguous session state, connected client, owner/type mismatch, incomplete inventory, or unverified session startup. Never close an unrelated or connected session. After the probe, close only the session created by this invocation and verify cleanup; session cleanup failure prevents candidate selection.

Run only the existing fixed feasibility probe and 14-package allowlist, using the VM's existing package indexes. Preserve the 900-second guest execution cap, root-owned lock, source/output boundaries, and all native acceptance criteria. The document change is limited to its existing content field; preserve stack/resource identity, effective IAM policy, exact target scope, fixed document name, and permission set. Use a separate durable owner-only reservation for this v2-to-v3 content update and the existing private S3 transport controls; do not reuse or retry the completed v1-to-v2 update reservation. Add a separate attempt-3 reservation/readback chain that verifies both known prior results (the immutable original v1 result and attempt 2's exact v2 `Failed`/22 result) and rejects any other, active, or ambiguous same-target command before its one send.

No new IAM action, general shell, caller-controlled command/arguments, SSH, public ingress, service restart, reboot, VM/image/stack replacement, or additional package is authorized. The prior authorization for minimal `$HOME/projects/aws-personal` helper/IaC changes applies only to the existing fixed document v2-to-v3 update and attempt-3 reservation/readback path; do not modify `scripts/libfuturo-scoped-setup.py` or unrelated sibling-project files. Complete local preflight, exact document and policy readback, full read-only target/history/overlap audits, and independent review before update or send. If any check is incomplete or mismatched, stop before the next write/send. The maintainer is not expected to open a GUI or manage the VM manually. Vendor reference: [Starting Amazon DCV sessions](https://docs.aws.amazon.com/dcv/latest/adminguide/managing-sessions-start.html) and [Understanding Amazon DCV sessions](https://docs.aws.amazon.com/dcv/latest/adminguide/managing-sessions-intro.html).

## 2026-12-03 SSM Delivery Diagnosis Amendment

### SSM Delivery Diagnosis

- **D8-01:** Attempt 3 has an exact terminal readback of SSM `Failed`, response code `-1`, no guest result, and `send_count=1`. It consumed Plan 08-03's send allowance. AWS defines `-1` as a command that did not start on the managed node or was not received. No package setup or native desktop behavior is evidenced; SDL remains unselected.

- **D8-02:** The next plan starts with read-only delivery diagnosis on the same VM. Reconcile attempt 3's exact invocation metadata, including `StatusDetails`, through its saved reservation; preserve attempt 3 evidence byte-for-byte. Check the exact target's current EC2 instance and status health, and require a fresh SSM managed-node heartbeat/last-ping signal before considering another guest command. Do not add `ssm:DescribeInstanceInformation` or any other IAM action: that read was declined because the API cannot be scoped to a single managed node in IAM. D8-06 separately authorizes only the invocation-read action described there.

- **D8-03:** Use EC2 console output only if `ec2:GetConsoleOutput` is already present in the active approved policy. Treat it as supplementary, buffered evidence; extract only validated fixed bootstrap marker fields in memory, never persist or log the raw buffer, and treat absent markers as inconclusive. The marker path is documented in [08-CONSOLE-DIAGNOSTIC-RESEARCH.md](08-CONSOLE-DIAGNOSTIC-RESEARCH.md).

- **D8-04:** A later fixed guest attempt is eligible only after every available read-only signal is complete and consistent: exact prior invocation details, a running EC2 instance with both status checks passing, and a fresh SSM `PingStatus=Online`/last ping within five minutes when already permitted. Missing, stale, ambiguous, or unavailable evidence stops the plan without a send; console markers cannot substitute for an SSM heartbeat. The refreshed plan may prepare one additional fixed feasibility attempt on the same original VM, with its own durable one-shot reservation, but dispatch still requires completed local preflight and independent review followed by the maintainer's explicit approval. Any post-reservation failure, ambiguity, timeout, or missing terminal result consumes that one opportunity. No new IAM permission, package, guest capability, document update, general shell, SSH, public ingress, service restart, reboot, VM replacement, or GUI interaction is authorized by this amendment.

- **D8-05 (2026-12-04):** the maintainer authorized a tracked, fixed read-only delivery adapter in the private AWS tooling repository only if it uses permissions already approved. No IAM change or cloud request is authorized by this adapter decision. The untracked local policy source inspected during follow-up does not list `ssm:GetCommandInvocation`, and does not prove effective permissions; therefore no adapter or AWS read was attempted. AWS's [Systems Manager service authorization reference](https://docs.aws.amazon.com/service-authorization/latest/reference/list_ssm.html) lists no resource type for `GetCommandInvocation`; if the current identity lacks the action, adding it would require `Resource: "*"`, which is outside the existing-permissions decision. Keep Phase 8 stopped unless an already-approved grant is established or the maintainer separately changes that boundary.

- **D8-06 (2026-12-03 America/New_York):** After reviewing the exact AWS scope, the maintainer authorized exactly one additional read action for the Phase 8 machine identity: `ssm:GetCommandInvocation`, `Resource: "*"`, with `aws:RequestedRegion` fixed to `us-east-2`. AWS does not support command- or instance-level IAM scoping for this action, so the grant can read invocation output for any command in that account and Region; the fixed helper must select only the pinned attempt-3 invocation, discard stdout/stderr, and emit allowlisted status fields. Attach this as a separate second inline policy only to the existing Roles Anywhere `AgentRole` used by `AGENT_PROFILE`. Do not modify the shared provisioner policy source or grant the action to the separate Identity Center permission set. Deploy through the existing authorization sync only after offline validation, independent review, and an exact CloudFormation delta check proving the only template change is this policy on `AgentRole`. This supersedes only D8-05's no-new-permission stop. The existing separate approval before any attempt-4 guest command remains required; no SSH, public ingress, guest command, or GUI action is authorized here.

- **D8-07 execution correction (2026-12-04):** The authorized AgentRole policy sync completed. The first fixed read-only diagnostic reached AWS but recorded `ec2.unavailable`: the private helper passed `--include-all-instances false`, which is invalid AWS CLI boolean syntax, so EC2 health was not observed and the heartbeat read was not reached. Preserve this first sanitized snapshot unchanged. Correct the helper to the explicit `--no-include-all-instances` form, assert the exact arguments offline, and after tests and independent review run one corrected read-only diagnostic into the distinct `desktop-feasibility-delivery-diagnostic-authorized-read-retry-2.json` path. This is the same approved four-read route and adds no permission or guest operation. Do not repeat it again if any signal is blocked. SSH remains outside the accepted no-ingress/no-SSH boundary, and the separate approval for any attempt-4 guest command remains in force.

- **D8-08 read-only diagnostic continuation (2026-12-04):** the maintainer explicitly authorizes further reads needed to diagnose the existing Phase 8 attempt-3 delivery state, using only the fixed target and read APIs already granted to the existing machine role. D8-08 supersedes D8-07's one-corrected-read stop only. Read efficiently: fetch stable invocation metadata once per diagnostic pass; gather EC2 lifecycle, EC2 system/instance health, and the SSM heartbeat independently even when another read is unavailable or reports a non-`ok` state; repeat only the transient/unavailable signal(s) when a fresh observation can resolve the blocker. Preserve allowlisted EC2 health enums (`ok`, `impaired`, `initializing`, `insufficient-data`, `not-applicable`) instead of discarding non-`ok` values. Keep each snapshot immutable and separately validated. The minimal code changes to the already-approved fixed private helper and its offline tests are limited to completing this same read-only route; no other sibling-repository files or operations are authorized. Do not add IAM actions, call console output unless its existing permission is independently established and the fixed plan needs it, access a shell/SSH/GUI, send any SSM command, alter guest state, reserve attempt 4, or replace/reboot/stop the VM. Any later guest operation remains behind the accepted read-only gates, independent review, and the separate explicit operation approval. AWS references: [DescribeInstanceStatus](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstanceStatus.html), [EC2 CLI boolean syntax](https://docs.aws.amazon.com/cli/latest/reference/ec2/describe-instance-status.html), and [DescribeInstanceInformation](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_DescribeInstanceInformation.html).

- **D8-09 (2026-12-04):** After the two Plan 08-08 snapshots confirmed EC2 instance health `impaired` and SSM heartbeat `ConnectionLost` with a stale last ping, the maintainer chose to keep the original VM untouched and retain the read-only stop. Do not add a reboot, stop/start, guest repair, replacement, new IAM permission, or periodic polling. Do not reserve or dispatch attempt 4 while any required delivery signal remains blocked. Resume only when a later fixed read is useful and shows the same VM running with both EC2 checks `ok`, the exact attempt-3 invocation fields consistent, and SSM `Online` with a last ping no older than five minutes. Keep Plan 08-06's independent review and separate explicit operation approval before any attempt-4 guest command. This decision does not claim that the target recovered or qualify HOST-13/QUAL-05.

- **D8-10 progress update (2026-12-04):** After the maintainer asked to actively unblock Phase 8, one more invocation of the reviewed fixed read-only diagnostic was completed. Immutable follow-up 02 again shows the same VM `running`, system health `ok`, instance health `impaired`, and SSM `ConnectionLost` with a stale last ping; attempt 3 remains `Failed`/`Undeliverable`/`-1`. The stop remains blocked and no further read is useful without an external state change. D8-09 is unchanged: no reboot, guest repair, new IAM permission, replacement, or attempt-4 send has been authorized. The recommended recovery for discussion is one EC2 reboot of the same instance followed by one fixed health verification; it interrupts the remote desktop and may become a hard reboot if Ubuntu does not shut down cleanly. The existing role's effective permission for `ec2:RebootInstances` has not been established. Even if recovery succeeds, attempt 4 remains a separate gate requiring fresh evidence, independent review, and explicit operation approval. AWS references: [EC2 status checks](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/monitoring-system-instance-status-check.html), [Linux status-check troubleshooting](https://docs.aws.amazon.com/us_en/AWSEC2/latest/UserGuide/TroubleshootingInstances.html), and [RebootInstances](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_RebootInstances.html).

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Accepted scope and workflow
- `.planning/PROJECT.md` — Project boundaries and current product direction.
- `.planning/WORKFLOW.md` — Standing rules for Phase 8 recovery, permission boundaries, cloud operations, and approval gates.
- `.planning/workstreams/macos-player/REQUIREMENTS.md` — Locked v1.3 requirements and exact Ubuntu target.
- `.planning/workstreams/macos-player/ROADMAP.md` — Phase 8 acceptance criteria and Phase 9/10 dependency gates.
- `.planning/workstreams/macos-player/STATE.md` — Current blocked outcome and next-action ownership.

### Phase 8 decisions and evidence
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-CONTEXT.md` — Prior accepted target, native acceptance criteria, attempt-3 scope, and this delivery-diagnosis amendment.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-03-PLAN.md` — Consumed attempt-3 scope and one-send stop.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-03-SUMMARY.md` — Exact attempt-3 blocked outcome and no-guest-result finding.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-VALIDATION.md` — Offline preflight, exact readback, and attempt-3 evidence history.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement-attempt-3.json` — Sanitized immutable terminal result.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-CONSOLE-DIAGNOSTIC-RESEARCH.md` — Limits and safe handling for optional EC2 bootstrap markers.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-03-RESEARCH.md` — Existing guest lifecycle, package, and one-shot safety patterns.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-06-PLAN.md` — Conditional attempt-4 preparation, read-only eligibility gates, independent review, and separate operation approval.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-08-SUMMARY.md` — Two reviewed blocked diagnostic passes and the exact current stop.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-08-REVIEW.md` — Independent review of the fixed read-only helper and evidence recorder.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-delivery-diagnostic-08-08.json` — Immutable base observation of invocation, EC2 health, and SSM heartbeat.
- `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-delivery-diagnostic-08-08-follow-up-01.json` — Immutable follow-up observation confirming the same blocked health signals.

### Reusable implementation and evidence patterns
- `scripts/check-ubuntu-desktop-feasibility.py` — Fixed payload builder, offline preflight, and fail-closed evidence validation; future evidence must capture sanitized `StatusDetails` without rewriting attempt-3 history.
- `tests/ubuntu-desktop-feasibility/run-guest.sh` — Existing bounded 900-second fixed guest runner and exact 14-package allowlist; it is not a delivery-diagnosis path.
- `tests/ubuntu-desktop-feasibility/session-recovery.py` — Existing fail-closed DCV/logind session lifecycle helper; it only runs after SSM reaches the guest.

### Primary AWS references
- [GetCommandInvocation](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html) — Defines response code `-1` and command execution status semantics.
- [DescribeInstanceInformation](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_DescribeInstanceInformation.html) — Documents available managed-node heartbeat, last-ping, and agent-version fields.
- [AWS Systems Manager Service Authorization Reference](https://docs.aws.amazon.com/service-authorization/latest/reference/list_ssm.html) — Shows that `DescribeInstanceInformation` has no resource type for IAM scoping.
- [EC2 Service Authorization Reference](https://docs.aws.amazon.com/service-authorization/latest/reference/list_ec2.html) — Documents EC2 Describe action scoping limits.
- [EC2 DescribeInstanceStatus](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstanceStatus.html) — Defines system and instance health observations.
</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- Phase 7 source and relocated-consumer qualification for exact Muhtari API 7 A78 and GabbaBoy DMG profiles.
- Existing macOS host lifecycle, audio, and evidence contracts as behavior references; do not port AppKit code directly.
- Existing Linux API 8 evidence is a route precedent only, not profile or desktop qualification.

### Established Patterns
- C17/CMake/CTest, exact source and package identity, generated fixtures, independent oracles, and evidence validators.
- Keep all public `lf_*` core calls serialized in the session owner and callbacks bounded.
- The attempt-3 validator preserves terminal status and response code but not `StatusDetails`; capture that field as an allowlisted value in any new diagnostic record, leaving the old record immutable.

### Integration Points
- Phase 7 installed package tuple feeds a separate future `src/linux-host/` target only after Phase 8 selects a backend.
- XDG Desktop Portal, D-Bus activation environment, desktop compositor, and audio stream are target services that must be present in the accepted session.
- `run-guest.sh` and `session-recovery.py` are usable only after an SSM command reaches the guest; the next recovery step must establish delivery readiness before invoking them.

</code_context>

<specifics>
## Specific Ideas

Do not let the existing Docker or headless route silently become a substitute for real Ubuntu desktop evidence. Keep the SDL decision explicitly conditional and the user-facing audio claim limited to the observed stream path.
Keep raw EC2 console output and identifying data out of repository evidence; record only validated marker/status fields from already-authorized read paths.

</specifics>

<deferred>
## Deferred Ideas

Other Linux distributions and architectures, Windows, physical hardware runs, physical-audio audibility, public release, tags, publication, and sibling-repository operations remain out of scope.

</deferred>
