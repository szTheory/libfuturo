# Phase 8: Ubuntu Window, Picker, and Audio Feasibility - Research

**Researched:** 2026-12-03  
**Domain:** SSM delivery diagnosis and bounded Ubuntu native-host qualification  
**Confidence:** MEDIUM overall. The local phase evidence is directly verified; AWS API semantics are cited from official documentation at the available source tier. Active permissions and target state were not queried.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

### Implementation Decisions

#### Target and evidence boundary
- Keep Ubuntu 24.04 LTS x86_64 as the only target for this feasibility decision.
- An isolated Ubuntu 24.04 x86_64 virtual-machine desktop is the in-scope target for this run, provided it has an interactive session, compositor/display, session D-Bus and portal backend, and an audio stream route. Do not use physical hardware.
- Container, Xvfb, browser, and existing API 8 Linux evidence may diagnose isolated behavior, but they do not qualify the real desktop path.
- Keep local desktop evidence separate from hosted CI and from browser-host v2.3 evidence.

#### Candidate backend
- SDL 3.4.20 is a feasibility candidate, not an approved product dependency or version pin.
- Select it only after the bounded native window, picker, event-loop, and audio checks pass; otherwise record the failing contract and a narrow alternative or blocker without adding an unqualified dependency.
- Prefer the smallest local helper over a new dependency when it has lower total maintenance and security cost.

#### Window, picker, and lifecycle
- Observe resize and enter/leave standard fullscreen without losing the live test session.
- Exercise the desktop's actual picker through open, cancel, retry, and quit while the event loop remains responsive.
- Preserve callback ownership: copy any accepted path before callback-owned memory expires and hand it to the serialized session owner.

#### Audio contract
- Exercise each selected A78 and DMG profile's declared sample format, rate, and channel layout through the candidate stream.
- Record unavailable-device and device-loss behavior as degraded status; do not claim physical audibility.

#### Current target-access blocker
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

Use only the same original VM, same fixed parameter-free SSM document and existing IAM policy/permissions, with the exact 14 requested package names above. No new document capability, permission, target, VM, stack, ingress, shell, or service operation is approved. The already approved private stack/IaC path may update the content of this same fixed document only as needed to apply the authorized package amendment and correct the demonstrated guest-boundary/readback defects; its effective IAM policy and stack identity must remain unchanged. If a required change needs a new capability, permission, target, package request, service restart/reboot, or broader stack change, stop before deployment or invocation.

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

Attempt 3 has an exact terminal readback of SSM `Failed`, response code `-1`, no guest result, and `send_count=1`. It consumed Plan 08-03's send allowance. AWS defines `-1` as a command that did not start on the managed node or was not received. No package setup or native desktop behavior is evidenced; SDL remains unselected.

The next plan starts with read-only delivery diagnosis on the same VM and uses only permissions already present in the approved helper. Reconcile attempt 3's exact invocation metadata, including `StatusDetails`, through the existing reservation/readback path; preserve attempt 3 evidence byte-for-byte. Check the exact target's current EC2 instance and status health, and collect SSM managed-node heartbeat/last-ping data only if the current approved permissions already allow it. Do not add `ssm:DescribeInstanceInformation` or any other IAM action: that read was declined because the API cannot be scoped to a single managed node in IAM.

Use EC2 console output only if `ec2:GetConsoleOutput` is already present in the active approved policy. Treat it as supplementary, buffered evidence; extract only validated fixed bootstrap marker fields in memory, never persist or log the raw buffer, and treat absent markers as inconclusive. The marker path is documented in [08-CONSOLE-DIAGNOSTIC-RESEARCH.md](08-CONSOLE-DIAGNOSTIC-RESEARCH.md).

A later fixed guest attempt is eligible only after every available read-only signal is complete and consistent: exact prior invocation details, a running EC2 instance with both status checks passing, and a fresh SSM `PingStatus=Online`/last ping within five minutes when already permitted. Missing, stale, ambiguous, or unavailable evidence stops the plan without a send; console markers cannot substitute for an SSM heartbeat. The refreshed plan may prepare one additional fixed feasibility attempt on the same original VM, with its own durable one-shot reservation, but dispatch still requires completed local preflight and independent review followed by the maintainer's explicit approval. Any post-reservation failure, ambiguity, timeout, or missing terminal result consumes that one opportunity. No new IAM permission, package, guest capability, document update, general shell, SSH, public ingress, service restart, reboot, VM replacement, or GUI interaction is authorized by this amendment.

### Deferred Ideas (OUT OF SCOPE)
Other Linux distributions and architectures, Windows, physical hardware runs, physical-audio audibility, public release, tags, publication, and sibling-repository operations remain out of scope.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| HOST-13 | “A user receives the selected profile's audio through the qualified Linux stream path with the expected sample format, rate, and channels; unavailable or lost audio is reported truthfully, with no claim of physical audibility.” [VERIFIED: `.planning/workstreams/macos-player/REQUIREMENTS.md:22`] | No audio conclusion is available from attempt 3. Keep this requirement pending until the later native stream probe produces exact profile format/rate/channel observations and device-unavailable/loss behavior. |
| QUAL-05 | “A maintainer can run a bounded native Ubuntu 24.04 x86_64 backend qualification that records window/fullscreen, real picker open/cancel/retry/quit, and selected-profile audio-stream behavior; mocked or headless-only results are not reported as desktop acceptance.” [VERIFIED: `.planning/workstreams/macos-player/REQUIREMENTS.md:28`] | The diagnosis can only establish delivery and guest-readiness signals. It cannot select SDL or satisfy desktop acceptance. |
</phase_requirements>

## Summary

Attempt 3 is a consumed send with SSM `Failed`, response code `-1`, no guest result, and no evidence that packages or native checks ran. The existing public evidence record quotes the exact values `"terminal_status":"Failed"`, `"guest_response_code":-1`, `"guest_result":null`, and `"send_count":1` [VERIFIED: `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement-attempt-3.json:1`]. AWS defines response code `-1` as the command not having started on the managed node or not having been received. AWS also distinguishes the top-level `Status` from `StatusDetails`, and documents eventual consistency for invocation reads; therefore the next plan must reconcile the exact reserved command's `StatusDetails` before drawing a delivery conclusion. [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html]

This refresh performed no AWS API calls, guest operations, or tests. The next plan should start with a local review of the approved helper and permission set; only if the exact read actions are already allowed should a later gated operation collect the invocation metadata, current target EC2 lifecycle and both status checks, and SSM heartbeat. Apply five minutes because this is the user-selected threshold; do not label it an AWS-defined freshness threshold. Optional console markers are useful only when `ec2:GetConsoleOutput` is already permitted; console output is buffered and may be stale, so markers are supplementary and their absence is inconclusive. Missing, stale, mismatched, ambiguous, or unavailable required evidence ends the plan without a send. [VERIFIED: `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-CONTEXT.md:90-98`] [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_GetConsoleOutput.html] [CITED: https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/troubleshoot-unreachable-instance.html]

**Primary recommendation:** Plan a sanitized, read-only delivery diagnosis on the same VM with existing permissions only; preserve every attempt and reservation. Do not add IAM, modify the guest document, or send during diagnosis. A future fixed attempt remains a separate one-shot decision requiring complete gates, local preflight, independent review, and the maintainer's explicit approval. SDL remains unselected and HOST-13 / QUAL-05 remain pending. [VERIFIED: `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-CONTEXT.md:90-98`]

## Attempt History and Evidence Preservation

| Record | Observed result | Planning consequence |
|--------|-----------------|----------------------|
| Initial local result | The original record contains `"run_state":"attempt_inconclusive"` and `"readback_terminal":false,"send_count":1`; target binding is `"target_binding":"unknown"`. [VERIFIED: `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility.json:1`] | The initial send was consumed even though its local wrapper did not have a terminal result. Do not use its old incomplete lookup as proof that no command existed. [VERIFIED: `08-CONTEXT.md:51-58`] |
| Recovered original command | A separate readback record contains `"outcome":"recovered_prior"`, `"send_count":0`, and the guest blocker `"blocker":"unique_unlocked_desktop_session_missing"`; the readback reports `"ssm_response_code":22,"ssm_terminal_status":"Failed"`. [VERIFIED: `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement.json:1`] | This was read-only recovery of the original command, not another guest send. Preserve its record and reservation. |
| Attempt 2 | Its record contains `"send_count":1`, `"ssm_response_code":22,"ssm_terminal_status":"Failed"`, `"blocker":"desktop_session_missing"`, `"state":"not_run"`, and `"sdl_runtime_version":"not_built"`. [VERIFIED: `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement-attempt-2.json:1`] | Attempt 2 was a distinct consumed send; no SDL or native desktop test ran. Keep the evidence and reservation immutable. |
| Attempt 3 | Its record contains `"terminal_status":"Failed"`, `"guest_response_code":-1`, `"guest_result":null`, and `"send_count":1`. [VERIFIED: `.planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-replacement-attempt-3.json:1`] | Plan 08-03's send allowance is consumed. The next action is read-only diagnosis, not a resend. |

Do not combine, rewrite, overwrite, or reclassify these records. The delivery diagnostic should be a separate sanitized artifact; keep command identity and private reservation details inside the existing private readback boundary. [VERIFIED: `08-CONTEXT.md:51-58,85-98`]

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Attempt-3 command reconciliation | Local diagnostic helper / AWS Systems Manager control plane | Sanitized evidence file | The existing owner-only reservation/readback path binds the invocation; only an allowlisted summary belongs in the repository. [VERIFIED: `08-CONTEXT.md:94`] |
| Target lifecycle and infrastructure health | AWS EC2 control plane | Local helper | `DescribeInstances` and `DescribeInstanceStatus` describe the target and EC2 checks; they do not prove desktop readiness. [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstances.html] [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstanceStatus.html] |
| Managed-node heartbeat | AWS Systems Manager control plane | Local helper | `DescribeInstanceInformation` exposes ping state and last-ping time, but use it only if the existing approved permission allows it. [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_DescribeInstanceInformation.html] |
| Optional bootstrap marker inspection | EC2 console-output API | In-memory marker parser | Console output is buffered, can be stale, and proves only the fixed phase markers that were observed. [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_GetConsoleOutput.html] |
| Window, picker, and audio qualification | Ubuntu desktop guest and native feasibility probe | Local evidence validator | These guest behaviors require the real Ubuntu session and remain untested until a future approved fixed attempt reaches the guest. [VERIFIED: `.planning/workstreams/macos-player/REQUIREMENTS.md:22,28`] |

## Recommended Plan Sequence

1. **Audit locally first.** Confirm that the reservation/readback route is tracked, reviewed and already approved, and that each planned read falls within the existing permissions. Confirm only the available facts without contacting AWS during this local preflight or changing the sibling repository. [VERIFIED: `AGENTS.md:29`; `08-CONTEXT.md` D8-02 and D8-04]
2. **Reconcile attempt 3 read-only.** Through the existing exact reservation, request the same command/plugin's terminal `StatusDetails` and reconcile it with the stored terminal result. Save only an allowlisted status in a separate sanitized diagnostic record. If the exact readback is missing or inconsistent, stop without a send. [VERIFIED: `08-CONTEXT.md:94`; `scripts/check-ubuntu-desktop-feasibility.py:1347-1353`] [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html]
3. **Read current EC2 state.** Only if the existing permission permits, verify that the exact original instance is `running` and both status checks pass. A different, missing, ambiguous, or not-yet-healthy target is a stop condition. [VERIFIED: `08-CONTEXT.md:94,98`] [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstances.html] [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstanceStatus.html]
4. **Read heartbeat under current permission only.** If the existing approved permission allows `DescribeInstanceInformation`, require one exact matching node with `PingStatus=Online` and a `LastPingDateTime` no more than five minutes old. If it is not permitted or the record is stale/missing/ambiguous, do not add IAM and do not send. [VERIFIED: `08-CONTEXT.md:94,98`] [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_InstanceInformation.html] [CITED: https://docs.aws.amazon.com/service-authorization/latest/reference/list_ssm.html]
5. **Optionally inspect console markers.** Only if the active policy already allows `GetConsoleOutput`, parse the fixed markers in memory and save recognized marker enum/state and timestamp status only. A missing/stale marker is inconclusive; do not claim bootstrap failure or treat it as evidence that replaces heartbeat. If available evidence remains ambiguous, the no-send gate remains. [VERIFIED: `08-CONTEXT.md:96,98`] [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:27-37`] [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_GetConsoleOutput.html]
6. **Keep any future send separate.** Only if every required signal is complete and consistent may the plan prepare one fixed same-VM attempt, after local preflight and independent review. It needs its own durable one-shot reservation. Dispatch waits for the maintainer's explicit approval; any failure after reservation, ambiguity, timeout, or missing terminal result consumes the opportunity. No new IAM, document update, package request, or guest capability is allowed. [VERIFIED: `08-CONTEXT.md:98`]

The diagnostic can explain only what the readback actually supports. `StatusDetails` can distinguish a delivery timeout from execution timeout; healthy EC2 checks establish EC2 check health; heartbeat establishes agent liveness at its timestamp; console markers establish only recognized buffered marker progress. None proves the GUI, portal, picker, window/fullscreen, or audio behavior needed for HOST-13 and QUAL-05. [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html] [CITED: https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/monitoring-system-instance-status-check.html] [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_InstanceInformation.html] [VERIFIED: `.planning/workstreams/macos-player/REQUIREMENTS.md:22,28`]

## Project Constraints (from AGENTS.md)

- Current phase decisions and the active workstream's requirements, roadmap, and state control scope. [VERIFIED: `AGENTS.md:7`; quote: “Explicit current user decisions govern.”]
- Keep integration research in the selected workstream; it does not authorize sibling-repository writes or operations. [VERIFIED: `AGENTS.md:29`; quote: “integration research does not authorize edits or operational runs there.”]
- Keep account identifiers, credentials, raw output, and confidential records out of tracked files and logs. [VERIFIED: `AGENTS.md:43`; quote: “Keep PII, credentials, raw saves, commercial ROM/BIOS bytes, protected SDKs and confidential records out of tracked files, logs and fixtures.”]
- Preserve the project's preference for small dependencies and explicit domain boundaries when the later native backend is considered. [VERIFIED: `AGENTS.md:34`; quote: “Prefer a small flat dependency surface and explicit domain boundaries.”]
- Keep unrun, unsupported, and failed checks distinct; only native Ubuntu evidence can qualify this phase. [VERIFIED: `AGENTS.md:40`; quote: “Keep unrun, unsupported and failed checks distinct.”] [VERIFIED: `.planning/workstreams/macos-player/REQUIREMENTS.md:28`; quote: “mocked or headless-only results are not reported as desktop acceptance.”]

## Operational Constraints (from WORKFLOW.md and CONTEXT.md)

- Use only read actions already allowed by the active approved helper policy; do not add IAM actions. [VERIFIED: `08-CONTEXT.md:94` and `08-CONTEXT.md:98`]
- Preserve the original VM and existing records. Do not restart, reboot, replace, or send a general shell/SSH operation. [VERIFIED: `08-CONTEXT.md:51-58,85-98`]
- If any required signal is missing or ambiguous, stop without a send. A later attempt needs every gate, local preflight, independent review, and the maintainer's explicit approval. [VERIFIED: `08-CONTEXT.md:98`]
- Keep raw console output and identifiers out of repository evidence; retain only validated static marker/status fields. [VERIFIED: `08-CONTEXT.md:96`; `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:27-31`]

## Standard Stack

### Core

| Library / service | Version | Purpose | Why Standard |
|-------------------|---------|---------|--------------|
| Existing Phase 8 Python helper | Existing checkout version | Offline validation and sanitized diagnostic-envelope validation | It already owns the fixed payload and evidence validation seam; extend only through a separate diagnostic schema/path if needed. [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:1-3,1347-1353`] |
| Existing tracked, reviewed AWS read path | Current route and permissions unverified | Read exact invocation, EC2 status, required heartbeat and optional console fields | Use only verified routes and already approved permissions. Stop on a missing required read. [VERIFIED: `08-CONTEXT.md` D8-02 through D8-04] |

### Supporting

No new library, package, SSM document capability, or dependency is required for this delivery-diagnosis plan. The later native experiment retains SDL 3.4.20 as a candidate only, not a selected stack item. [VERIFIED: `08-CONTEXT.md:18-27`]

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Current exact invocation readback | A new broad SSM inventory permission | Rejected: no new IAM action is authorized, and AWS's authorization table lists no resource type for `DescribeInstanceInformation`. [CITED: https://docs.aws.amazon.com/service-authorization/latest/reference/list_ssm.html] |
| Optional EC2 console markers | Guest shell or SSH inspection | Out of scope and not authorized; marker data is already a limited supplemental path. [VERIFIED: `08-CONTEXT.md:90-98`] |

**Installation:** None for this research or the read-only diagnosis.

## Package Legitimacy Audit

No external package is proposed or installed for delivery diagnosis, so the package legitimacy gate is not applicable. Preserve the already-approved 14-name guest allowlist only for a future fixed feasibility attempt; do not expand it. [VERIFIED: `08-CONTEXT.md:51-53,90-97`]

## Architecture Patterns

### System Architecture Diagram

```text
Local preflight and policy inspection
              |
              v
Existing reservation/readback --> exact SSM invocation + StatusDetails
              |
              +--> existing EC2 read --> exact instance + system/instance health
              |
              +--> optional permitted SSM read --> PingStatus + last ping
              |
              +--> optional permitted EC2 console read --> in-memory fixed markers
              |
              v
      sanitized local diagnostic record
              |
       all gates complete?
          /          \
        no            yes
        |              |
  stop, no send     local preflight + independent review
                           |
                    the maintainer explicit approval
                           |
                    one reserved fixed attempt
                           |
                real Ubuntu native qualification
```

### Recommended Project Structure

The checker defines the existing paths verbatim: `PHASE_DIR = ROOT / ".planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility"`, `EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility.json"`, `ORIGINAL_RECOVERY_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement.json"`, `REPLACEMENT_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement-attempt-2.json"`, `ATTEMPT3_EVIDENCE_PATH = PHASE_DIR / "evidence/desktop-feasibility-replacement-attempt-3.json"`, and `PROBE_DIR = ROOT / "tests/ubuntu-desktop-feasibility"`. [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:31-36`] The writer creates the parent and refuses to overwrite one-shot records before linking the exclusive evidence file. [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:3144-3170`] Keep any new sanitized diagnosis separate from those immutable attempt paths, and do not change the private reservations or fixed guest document as part of read-only diagnosis.

### Pattern 1: Read-only exact-command reconciliation

**What:** Read only the exact attempt-3 command and plugin using the owner-only reservation/readback chain. Persist a sanitized `StatusDetails` value alongside existing non-identifying terminal facts in a separate diagnostic record. Keep command and instance identifiers in the private readback boundary only. [VERIFIED: `08-CONTEXT.md:90-98`]

**When to use:** First step of the refreshed plan, before any new one-shot reservation or dispatch consideration.

**Source facts:** AWS documents that `ResponseCode=-1` means the command has not started on the managed node or was not received; `Status` and `StatusDetails` may differ, and invocation reads are eventually consistent. `GetCommandInvocation` reports one plugin result. [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html]

**Interpretation:** Reconcile the stored result against exact service readback and reservation binding. `DeliveryTimedOut` means the command was not delivered before its delivery deadline; `ExecutionTimedOut` means it started but did not finish before its execution deadline. Do not infer which happened from `Failed`/`-1` alone. If `StatusDetails` cannot be recovered exactly, record the gap and stop; do not resend to clarify. [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html]

### Pattern 2: Require independent current health signals

**What:** Check the same original EC2 target is `running` and both EC2 status checks are healthy; when already permitted, require exactly one matching managed-node heartbeat record with `PingStatus=Online` and last ping age no more than five minutes. This five-minute value is the user-selected threshold; do not label it an AWS-defined freshness threshold. [VERIFIED: `08-CONTEXT.md:98`] [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstanceStatus.html] [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_InstanceInformation.html]

**Inference from the documented scopes:** EC2 checks assess host and guest reachability dimensions; SSM heartbeat reports the agent's connection state and last ping. These are distinct observations. Passing EC2 checks do not prove SSM delivery, graphical-session availability, portal readiness, or audio. A fresh SSM heartbeat does not prove that a later command will execute. [CITED: https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/monitoring-system-instance-status-check.html] [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_InstanceInformation.html]

**Unavailable behavior:** Use no new IAM. If heartbeat permission is absent, stale, denied, or yields zero/multiple matching records, the required future-send gate remains unsatisfied and the plan stops without a send. AWS's service-authorization table shows no resource type for `DescribeInstanceInformation`; inference from that table: an API-side instance filter does not provide resource-level IAM scoping. [VERIFIED: `08-CONTEXT.md:92-98`] [CITED: https://docs.aws.amazon.com/service-authorization/latest/reference/list_ssm.html]

### Pattern 3: Optional buffered marker parsing

Use EC2 console output only when `ec2:GetConsoleOutput` already appears in the active approved policy. If used, read the latest output through the approved path, keep the raw response in memory, and parse only the fixed allowlist below; never persist or log the raw response. AWS describes this as buffered output and provides a last-updated time, so missing or stale markers are inconclusive. The exact Ubuntu AMI's marker-delivery path remains unverified. [VERIFIED: `08-CONTEXT.md:96,98`] [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:7-13,27-37`] [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_GetConsoleOutput.html]

The older console note says the permission was approved at that time, but the current amendment makes use conditional on its presence in the active approved policy; check current local approval evidence rather than treating the older note as proof of present permission. [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:31`] [VERIFIED: `08-CONTEXT.md:96`]

The existing marker examples are quoted verbatim: `LIBFUTURO_BOOTSTRAP phase=apt_update state=start`; `LIBFUTURO_BOOTSTRAP phase=apt_update state=ok exit=0`; `LIBFUTURO_BOOTSTRAP phase=dcv_install state=start`; `LIBFUTURO_BOOTSTRAP phase=dcv_install state=failed exit=1`; `LIBFUTURO_BOOTSTRAP phase=desktop_ready state=ready`. [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:17-25`]

Markers may locate bootstrap progress only after freshness and marker delivery are established. They cannot prove a desktop session, DCV TLS, session D-Bus, portal, or audio route; they cannot replace the SSM heartbeat gate. [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:27-37`] [VERIFIED: `08-CONTEXT.md:98`]

### Anti-Patterns to Avoid

- **Treating `Failed`/`-1` as proof of one delivery cause:** first recover exact `StatusDetails`; keep contradictions and missing data inconclusive. [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html]
- **Treating EC2 `running` or healthy checks as application readiness:** they do not establish agent heartbeat or desktop services. [CITED: https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/monitoring-system-instance-status-check.html]
- **Adding `DescribeInstanceInformation` or any other IAM action:** the current amendment forbids it; unavailable heartbeat means no later send. [VERIFIED: `08-CONTEXT.md:94,98`]
- **Persisting console output or identifiers:** save only schema-validated, fixed status/marker fields; raw buffer and identifying values remain private/in-memory. [VERIFIED: `08-CONTEXT.md:96`] [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:27-31`]
- **Editing the attempt-3 record to add missing metadata:** use a separate diagnostic record and preserve all attempt records and reservations byte-for-byte. [VERIFIED: `08-CONTEXT.md:94`]
- **Retrying to resolve ambiguity:** any failure after a future reservation, timeout, ambiguous send, or missing terminal readback consumes that one opportunity. [VERIFIED: `08-CONTEXT.md:98`]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|------------|-------------|-----|
| SSM terminal and delivery-state semantics | A status-name heuristic or guessed retry rule | AWS's exact `GetCommandInvocation` fields, especially `StatusDetails` | `Status` and `StatusDetails` can differ; response `-1` alone is intentionally limited. [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html] |
| EC2 infrastructure health | A guest-shell health probe | Existing `DescribeInstanceStatus` read | It returns system and instance status dimensions without requiring guest execution. [CITED: https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstanceStatus.html] |
| Heartbeat freshness | A local ping or manual time estimate | AWS `PingStatus` plus `LastPingDateTime`, applying the locked five-minute threshold | This is the approved signal; it is optional only if already authorized and otherwise blocks a future send. [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_InstanceInformation.html] [VERIFIED: `08-CONTEXT.md:98`] |
| Console output redaction | A generic log scrubber over persisted raw output | In-memory parser accepting only the existing fixed markers | Raw console data may include sensitive details and IAM does not filter the response body. [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:27-31`] |

**Key insight:** A read-only signal is useful only for the property AWS actually documents: invocation detail, EC2 infrastructure health, agent heartbeat, or buffered bootstrap progress. None alone proves that the desktop or native audio contract works.

## Common Pitfalls

### Pitfall 1: Assuming top-level command status is enough

**What goes wrong:** The plan treats `Failed`/`-1` as a complete diagnosis and cannot distinguish not-started/not-received from a more specific delivery terminal state.

**Why it happens:** The current attempt-3 public record preserves terminal status and response code but not `StatusDetails`; the local allowlist has no such field. The exact field set is quoted verbatim: `"contract", "attempt_number", "outcome", "document_name", "document_sha256", "document_service_sha256", "send_document_hash_sha256", "document_hash_type", "document_version", "readback_step_name", "target_scope", "dispatch_state", "send_count", "terminal_status", "readback_status", "guest_result", "guest_response_code", "error", "prior_attempts", "preflight_audit", "send_error"`. [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:1347-1353`]

**How to avoid:** Read the exact prior invocation with existing reservation data and preserve attempt 3 unchanged. Add `StatusDetails` only to a distinct, strict diagnostic schema/path; do not widen the old attempt validator implicitly. The validator checks exact keys with `if (not isinstance(value, dict) or set(value) != ATTEMPT3_PRIVATE_FIELDS` [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:1419-1425`].

**Warning signs:** Missing `StatusDetails`, multiple invocation/plugin candidates, eventual-consistency gaps, or disagreement between reservation and service readback. Stop without a send.

### Pitfall 2: Treating infrastructure health as proof the guest operation is ready

**What goes wrong:** A running VM with both EC2 checks passing is taken as proof that SSM can receive a command or that a desktop session exists.

**Why it happens:** EC2 checks cover host and instance reachability; they do not describe SSM agent freshness or GUI services. [CITED: https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/monitoring-system-instance-status-check.html]

**How to avoid:** Keep EC2 status, SSM heartbeat, and optional marker observations separate in evidence. Require all user-specified gates; report no guest readiness conclusion from EC2 status alone.

### Pitfall 3: Mistaking absent console markers for failed bootstrap

**What goes wrong:** A stale or absent buffered response is interpreted as evidence a stage never ran.

**Why it happens:** Console output is buffered and the exact Ubuntu AMI's stdout route is unverified. [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:7-13,35-37`]

**How to avoid:** Treat marker values as supplementary. Record `not_observed`/inconclusive without persisting raw output; never let markers satisfy the heartbeat gate.

### Pitfall 4: Reusing the consumed attempt's invocation allowance

**What goes wrong:** A diagnostic read is accidentally converted into a second SSM send or a new reservation is made before diagnostic gates are established.

**Why it happens:** Previous plans contain several historical one-send authorizations, but the current amendment says Plan 08-03's allowance is consumed.

**How to avoid:** Start with reads only. If every signal later passes, prepare a separately reviewed one-shot proposal; dispatch still waits for the maintainer's explicit approval. Any post-reservation failure consumes it. [VERIFIED: `08-CONTEXT.md:98`]

## Code Examples

No AWS request code is included because this research did not establish the active permission set or inspect the exact approved adapter. Use this state-machine sketch as the offline validation contract only; it performs no AWS call and does not dispatch:

```text
require exact attempt-3 reservation binding
require exact terminal StatusDetails readback
require current original EC2 target state == "running"
require both EC2 status checks to pass
require already-permitted SSM PingStatus == "Online"
require LastPingDateTime age <= five minutes
if GetConsoleOutput is already permitted:
    parse only the fixed marker allowlist in memory
    never persist raw output
if any required signal is missing, stale, ambiguous, or inconsistent:
    stop without a send
else:
    allow local review of one future one-shot attempt
```

The exact source wording is: “a running EC2 instance with both status checks passing, and a fresh SSM `PingStatus=Online`/last ping within five minutes when already permitted.” [VERIFIED: `08-CONTEXT.md:98`] The later plan should add offline fixtures for status-detail parsing, mismatched or missing records, health/heartbeat gates, marker allowlisting, and zero-send refusal. Keep command IDs, instance identifiers, raw response bodies, and raw console output out of committed evidence. [VERIFIED: `08-CONTEXT.md:90-98`] [VERIFIED: `AGENTS.md:43`]

## State of the Art

| Previous Evidence Shape | Current Requirement | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Attempt-3 summary contains terminal status and response code | Reconcile exact `StatusDetails` through the existing invocation reservation/readback | 2026-12-03 context amendment | Adds delivery detail without another send. [VERIFIED: `08-CONTEXT.md:92,94`] [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html] |
| Treat console output as a bootstrap log | Treat it as optional buffered supplementary marker evidence | Existing console research; re-locked 2026-12-03 | Missing/stale markers remain inconclusive. [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:7-13,27-37`] |

**Deprecated/outdated:** Plan 08-03's one-send authorization is consumed. Its historical plan is not authority to send again. [VERIFIED: `08-CONTEXT.md:92,98`]

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Existing approved EC2 lifecycle and status permissions and a tracked, reviewed route are unverified. | Environment Availability | An unavailable read stops diagnosis before a send. |
| A2 | Existing SSM heartbeat permission, reviewed route and actual VM heartbeat are unverified. | Pattern 2 | An unavailable, stale or ambiguous heartbeat blocks the later attempt. |
| A3 | Active EC2 console-output permission and a tracked, reviewed route are unverified. | Pattern 3 | Skip the optional read if either is unavailable. |
| A4 | A tracked, reviewed reservation-bound route exposing exact attempt-3 `StatusDetails` is unverified. The historical public schema omits the field. | Pattern 1 | If exact readback is unavailable, preserve attempt 3 and stop. |
| A5 | Delivery and freshness of fixed markers from the exact Ubuntu image remain unverified. | Pattern 3 | Absent markers remain inconclusive. |
| A6 | The five-minute heartbeat threshold is selected by the user; this research does not attribute it to AWS. [VERIFIED: `08-CONTEXT.md:98`] | Pattern 2 | Mislabeling it as AWS-defined could create false confidence about delivery readiness. |

## Resolved Decisions and Execution Conditions

1. **Can the existing approved helper read attempt-3 `StatusDetails` without changing its send behavior?**
   - **Resolved in D8-01, D8-02 and D8-04.** Attempt 3 consumed its send, and its `Failed`/`-1` evidence stays byte-identical. Reconcile the command's exact `StatusDetails` only through an existing tracked, reviewed reservation-bound read route with already approved permissions. If the route or exact detail is unavailable, record the blocker and stop without a send or an IAM change. [VERIFIED: `08-CONTEXT.md` D8-01, D8-02 and D8-04]
   - **Execution condition.** AWS exposes `StatusDetails`, and the historical public schema omits it. Availability of the requisite private route and the exact service detail remain unverified. [CITED: https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html] [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:1347-1353`]

2. **Which of the EC2 status, SSM heartbeat, and optional console reads are already permitted?**
   - **Resolved in D8-02, D8-03 and D8-04.** Use only tracked, reviewed routes and permissions that are already approved. Require readable current EC2 lifecycle and both status checks, and a matching SSM heartbeat with `PingStatus=Online` and last ping at most five minutes old. Record an unavailable required read and stop before dispatch, with no IAM expansion, including no addition of `ssm:DescribeInstanceInformation`. Stale, ambiguous, inconsistent or failing required signals also stop dispatch. Console output is supplementary and optional. Continue to local preflight, independent review and the maintainer's explicit approval only if the required gates pass for a distinct one-shot attempt. [VERIFIED: `08-CONTEXT.md` D8-02 through D8-04]
   - **Execution condition.** Current effective permissions, tracked private route availability, and the original VM's actual EC2 and heartbeat status remain unverified.

3. **Does the exact Ubuntu image expose the fixed markers in `GetConsoleOutput`?**
   - **Resolved in D8-03 and D8-04.** Use the buffered console read only through an existing tracked, reviewed route with `ec2:GetConsoleOutput` already authorized. Parse only fixed validated marker fields in memory. Persist no raw buffer and write it to no log. Absent markers remain inconclusive. The optional console read supplies no substitute for heartbeat or desktop evidence. [VERIFIED: `08-CONTEXT.md` D8-03 and D8-04]
   - **Execution condition.** Actual marker delivery and freshness on the exact VM remain unverified. [VERIFIED: `08-CONSOLE-DIAGNOSTIC-RESEARCH.md:7-13`]

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| Existing reviewed local preflight | Before any future reservation | Defined in source; not executed in this research | — | None; keep this as the deterministic local gate. [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:3364-3377`] |
| Existing approved EC2 read permissions | Current-target lifecycle and health | Not checked in this research | — | If not already allowed, stop without IAM changes. |
| Existing approved SSM invocation read path | Attempt-3 status reconciliation | Not checked in this research | — | If exact invocation details cannot be recovered, stop without another send. |
| Existing approved `ssm:DescribeInstanceInformation` | Fresh SSM heartbeat gate | Not checked; must not be added | — | No fallback: heartbeat unavailable means no future attempt. [VERIFIED: `08-CONTEXT.md:94,98`] |
| Existing approved `ec2:GetConsoleOutput` | Optional marker supplement | Not checked; only use if already allowed | — | Skip markers; do not use them as a heartbeat substitute. [VERIFIED: `08-CONTEXT.md:96,98`] |
| Ubuntu native desktop | Future HOST-13 / QUAL-05 checks | Historical readiness is not current proof; no AWS/guest check in this research | — | No container/headless substitute for acceptance. [VERIFIED: `.planning/workstreams/macos-player/STATE.md:34,40,50`] |

**Missing dependencies with no fallback:** Any required current signal that is not already permitted or cannot be read exactly blocks the future send.

**Missing dependencies with fallback:** Console marker access can be skipped if unapproved because it is supplementary; no other signal substitutes for the locked heartbeat gate.

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Python standard-library checks and existing helper self-tests; exact interpreter version not checked in this research. [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:4-25`] |
| Config file | None required for the existing preflight. |
| Quick run command | `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight` [VERIFIED: `08-03-PLAN.md:98-103`] |
| Full suite command | The project config quotes `"test_command": "./scripts/check.sh"`; phase planning should run the focused preflight after edits, then the canonical gate at phase close. [VERIFIED: `.planning/config.json:42`; `08-03-PLAN.md:98-103`] |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| HOST-13 | Profile format/rate/channels and unavailable/lost device degradation on real Ubuntu stream | Native integration; only after delivery gates | Existing guest probe through the future single fixed invocation; exact current acceptance may need plan mapping | Yes, probe exists; audio behavior unrun after attempt 3. |
| QUAL-05 | Real Ubuntu window/fullscreen, actual picker open/cancel/retry/quit, responsive event loop and stream observations | Native integration | `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight` verifies local safety only; native acceptance requires the future approved guest path | Yes, feasibility probe exists; desktop acceptance unrun. |
| Delivery diagnosis | Exact attempt-3 `StatusDetails`, current EC2 health, required fresh heartbeat, optional sanitized markers, and no-send refusal | Offline unit/model tests plus bounded read-only service reads | Add a focused offline diagnostic-validation command to the plan; no existing diagnostic-specific command verified | New local schema and fixtures are planned. Availability of tracked, reviewed routes and existing permissions remains unverified. |

### Sampling Rate

- **Per diagnostic-schema change:** run focused offline parser and refusal fixtures.
- **Per local planning/preflight change:** `python3 scripts/check-ubuntu-desktop-feasibility.py --preflight`.
- **Before any future reservation:** complete independent review and exact local preflight; dispatch remains separately gated on the maintainer's explicit approval.
- **Phase gate:** all native requirements remain blocked until exact real-desktop evidence exists; no test pass here can replace it.

### Wave 0 Gaps

- [ ] Add a separate diagnostic evidence schema/validator that accepts only allowlisted `StatusDetails`, EC2 statuses, heartbeat status/age, and fixed marker tokens; preserve the old attempt-3 schema and evidence bytes.
- [ ] Add offline controls for missing/stale/mismatched/ambiguous invocation and health records, marker parsing/redaction, optional reads disabled by policy, and assertions that no send path is reachable.
- [ ] Add a local-policy fixture that proves no AWS permission additions are proposed or required.

## Security Domain

By scope, this task concerns privileged cloud control-plane reads and sanitized evidence, not a web application. ASVS is an application-control taxonomy; the mapping below is a planning cross-check only, not an ASVS compliance claim. [VERIFIED: `08-CONTEXT.md:90-98`] [CITED: https://devguide.owasp.org/en/03-requirements/05-asvs/]

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | Yes, to the already-selected cloud principal | Reuse exact existing identity path; do not trigger a new sign-in during this research. |
| V3 Session Management | No | No application user-session management is part of this cloud-read plan. |
| V4 Access Control | Yes | Existing least-privilege policy only; no new action or scope. |
| V5 Input Validation | Yes | Strictly parse known AWS response fields and fixed markers; reject malformed, extra, duplicate, or ambiguous fields. |
| V6 Cryptography | Limited | Preserve existing reservation/evidence integrity checks; do not implement custom cryptography. |
| V9 Communications | Yes | Use existing AWS SDK/CLI HTTPS path; no alternate transport or public ingress. |

### Known Threat Patterns for the diagnostic path

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Wrong command or target readback | Spoofing / Tampering | Bind exact command and original target in private reservation; emit no IDs publicly. |
| Raw console or service response leakage | Information disclosure | Parse in memory and persist only validated fixed fields. |
| Ambiguous result causes duplicate send | Repudiation / Denial of service | Stop on ambiguity; any future one-shot reservation is consumed after reservation failure. |
| Broad IAM expansion to obtain heartbeat | Elevation of privilege | Do not add permissions; unavailable required read blocks dispatch. |

## Sources

### Local Primary Sources (HIGH confidence)

- `08-CONTEXT.md`, `STATE.md`, `REQUIREMENTS.md`, attempt evidence, `scripts/check-ubuntu-desktop-feasibility.py`, and `08-CONSOLE-DIAGNOSTIC-RESEARCH.md` — opened during this research; used for exact local decisions, status, requirements, schema fields, and attempt history.

### Official AWS Primary Documentation (MEDIUM confidence per source lookup tier)

- [AWS Systems Manager `GetCommandInvocation`](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html) — Response code `-1`, status details, plugin readback, eventual consistency.
- [EC2 `DescribeInstances`](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstances.html) — Current instance lifecycle state.
- [EC2 `DescribeInstanceStatus`](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstanceStatus.html) — System and instance health fields.
- [EC2 status-check guide](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/monitoring-system-instance-status-check.html) — Host versus instance check scope and timing.
- [SSM `DescribeInstanceInformation`](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_DescribeInstanceInformation.html) and [InstanceInformation fields](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_InstanceInformation.html) — Ping status and last ping.
- [SSM service authorization reference](https://docs.aws.amazon.com/service-authorization/latest/reference/list_ssm.html) — Resource-level scope limitation for `DescribeInstanceInformation`.
- [EC2 `GetConsoleOutput`](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_GetConsoleOutput.html) and [unreachable-instance troubleshooting](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/troubleshoot-unreachable-instance.html) — Buffered output and timestamp caveats.

### Security Reference (MEDIUM confidence per source lookup tier)

- [OWASP ASVS mapping](https://devguide.owasp.org/en/03-requirements/05-asvs/) — Applicability context for the security-domain mapping; no compliance determination made.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH for local code structure; current permissions not queried.
- Architecture: MEDIUM — official AWS docs cover each read surface, but active helper implementation is not established.
- Pitfalls: MEDIUM — official AWS semantics plus exact local attempt history.
- Current AWS state and active permissions: LOW — deliberately not queried in this planning-only refresh.

**Research date:** 2026-12-03  
**Valid until:** 2026-12-10 (AWS service semantics are stable, but current policy and VM state can change quickly).
