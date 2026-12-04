# Phase 8: Ubuntu Window, Picker, and Audio Feasibility - Discussion Log

> **Audit trail only.** Decisions are recorded in `08-CONTEXT.md`.

**Date:** 2026-11-21; updated 2026-12-04
**Phase:** 08-ubuntu-window-picker-audio-feasibility
**Areas discussed:** target/evidence boundary, candidate backend, native desktop feasibility, SSM delivery diagnosis, response to impaired VM health

---

## Target and evidence boundary

| Option | Description | Selected |
|--------|-------------|----------|
| Interactive Ubuntu 24.04 x86_64 VM desktop | Use a virtual Ubuntu guest with its actual compositor/display, session D-Bus/portal, and audio stream. | ✓ |
| Docker/Xvfb desktop substitute | Use container/headless evidence as if it qualified a real desktop session. | |
| macOS/XQuartz route | Redirect a Linux window to the shared Mac host and count it as Ubuntu desktop qualification. | |

**Selection basis:** Existing v1.3 scope and Phase 8 success criteria require real Ubuntu desktop behavior. The maintainer asked to follow recommendations without routine confirmation; this choice does not create a new product-contract decision.
**Notes:** Docker/Xvfb remains useful for isolated diagnostics only. The local host inventory has no display session or installed VM manager.

---

## Candidate backend

| Option | Description | Selected |
|--------|-------------|----------|
| SDL 3.4.20 as a conditional feasibility candidate | Run the bounded native checks first; select only if window/fullscreen, picker/event-loop, and audio paths all pass. | ✓ |
| Add SDL 3.4.20 to the product now | Commit a dependency before the native feasibility gate. | |
| Switch to a different toolkit now | Select an alternative before observing the target desktop behavior. | |

**Selection basis:** This preserves the accepted milestone decision rule.
**Notes:** No backend or version is selected by this discussion.

---

## Current environment

The local host is Darwin arm64. Docker CLI and socket exist, but `DISPLAY` and `WAYLAND_DISPLAY` are unset; XQuartz and the checked VM managers are absent. No Docker container, VM, or native app was started. The required native feasibility evidence is blocked until an interactive Ubuntu 24.04 x86_64 VM desktop with compositor/display, session D-Bus/portal, and audio stream route is accessible. No physical hardware run is authorized.

## the agent's Discretion

- Perform only the cheapest read-only target-availability check before any candidate experiment.
- Do not install virtualization software or use a headless route as a substitute.

## Scope amendment — 2026-12-02

the maintainer accepted the recommendation to include one fixed programmatic desktop-probe operation so Phase 8 can use the already-running Ubuntu VM. The exception covers only a parameter-free `LibFuturo-DesktopSDLFeasibility` SSM document, its exact-tag-scoped send permission for the existing Phase 8 VM, deployment through the existing private stack, and one bounded invocation/readback after local preflight. This narrowly supersedes the sibling-repository deferral in `08-CONTEXT.md`; no general shell, user-supplied commands, SSH, public ingress, service restart/reboot, VM replacement, additional package install, or retry/follow-up invocation is authorized.

## Fixed guest package allowlist — 2026-12-02

the maintainer authorized installing only missing Ubuntu prerequisites within the same fixed SSM invocation, before the probe build: `build-essential`, `cmake`, `pkg-config`, `libpulse-dev`, `python3-gi`, `python3-pyatspi`, `gir1.2-atspi-2.0`, `libx11-dev`, `libxext-dev`, `libxrandr-dev`, `libxcursor-dev`, `libxfixes-dev`, `libxi-dev`, and `libxss-dev`. The runner must use existing package indexes, with no `apt-get update`, and stop without retry if an index/candidate is unavailable or stale, installation fails, or the operation times out. No other package request, service restart, reboot, second SSM command, or retry is authorized. This later decision supersedes the prior no-additional-package clause only for this exact list and operation.

## Deferred Ideas

- Explore a different UI/audio toolkit only if a specific SDL contract fails on the accepted desktop target.
- Revisit virtualization setup only when an approved, target-faithful VM environment can be provided without replacing the native acceptance contract.

## Scope amendment — 2026-12-03

**Area:** Recover the existing Ubuntu desktop session without manual GUI interaction.

**Recommendation:** Use the existing fixed SSM document on the same VM. Update only its content if necessary so the guest runner inspects sessions, unlocks only one uniquely identified existing `ubuntu` X11 remote session when locked, verifies that same session is uniquely unlocked before package setup, runs the bounded native probe, and restores the original lock state during cleanup. Stop before packages on missing, ambiguous, unsupported, or unverifiable session state. Keep the existing policy, stack identity, VM identity, package allowlist, and one-invocation limit.

**Maintainer selection:** Approved — “yes do it go for it” and “Yes, I authorize that. Unblock us.” This supersedes the recovered-command readback-only branch only for the one revised fixed operation. It does not authorize another retry, general shell, SSH, a new IAM permission, broader packages, service restart, reboot, UI interaction, or VM/stack replacement.

**Execution gate:** Correct and review the guest payload and private offline contract; independently review the amended plan; complete read-only policy, document, target, and command-history checks; perform a content-only update only if needed; then use at most the single remaining SSM invocation. Any policy drift, identity ambiguity, incomplete audit, or failed check stops before a write or send.

## SSM delivery diagnosis — 2026-12-03

| Option | Description | Selected |
|--------|-------------|----------|
| Use only current read permissions | Reconcile the existing invocation and inspect currently authorized target/health evidence; if the current role cannot establish a required signal, stop. | ✓ |
| Add a broad SSM managed-node read permission | Add `ssm:DescribeInstanceInformation` to obtain heartbeat and agent version; IAM cannot scope this action to one managed node. | |
| Include console output conditionally | Use `ec2:GetConsoleOutput` only if it is already in the active approved policy, filter fixed marker fields, and treat missing markers as inconclusive. | ✓ |
| Add or apply a new console-output permission | Change the active IAM policy to expose the raw console buffer. | |

**User's choices:** Use existing permissions only; include console markers only when the permission is already active, with filtering; require all available health signals and stop if SSM heartbeat is unavailable; prepare one further fixed same-VM attempt behind the read-only gates and independent review, with explicit approval still required before dispatch.

**Notes:** Attempt 3's existing exact terminal result is `Failed`/`-1`, `send_count=1`, with no guest result. The prior attempt and evidence remain immutable. The next plan must preserve the 14-package allowlist and the original VM, add no IAM action, and make no SSM send until the exact read-only gates pass and the user approves the concrete operation. If an existing permission or status is absent, stale, or ambiguous, stop before sending.

## Read-only diagnostic continuation — 2026-12-04

the maintainer clarified that repeated reads through already approved permissions do not need another approval. Use the fixed Phase 8 attempt-3 and VM bindings, collect invocation, EC2 lifecycle/health, and SSM heartbeat as independent signals, preserve valid allowlisted non-`ok` EC2 statuses, and repeat only signals whose state is transient or unavailable when another observation could resolve it. D8-08 supersedes D8-07's one-corrected-read stop. It does not authorize a new IAM action, console-output read without confirmed existing permission, guest command/send, attempt-4 reservation, SSH, GUI, guest-state mutation, or VM lifecycle change. See D8-08 in `08-CONTEXT.md`.

## Response to impaired VM health — 2026-12-04

| Option | Description | Selected |
|--------|-------------|----------|
| Keep the current read-only stop | Leave the original VM untouched; resume only after a useful fresh read shows both EC2 health checks `ok` and a fresh SSM `Online` heartbeat. | ✓ |
| Prepare a same-VM recovery action | Add a separately reviewed recovery operation, such as a reboot, which would interrupt the guest and require new permission and later explicit approval. | |

**User's choice:** Keep the current read-only stop.
**Notes:** The two 08-08 snapshots both show the instance running, system status `ok`, instance status `impaired`, and SSM heartbeat `ConnectionLost` with a stale last ping. Do not add a VM or guest recovery operation, new permission, or polling loop. Do not reserve or dispatch attempt 4 while the delivery gates remain blocked; it remains separately gated after fresh eligible evidence and independent review. No recovery or qualification is claimed.

## the agent's Discretion

- Store `StatusDetails` only as an allowlisted sanitized value in new diagnostic evidence; preserve attempt-3 evidence byte-for-byte.
- Use an existing console-output response only as supplementary evidence and keep raw output in memory, never in planning artifacts or logs.

