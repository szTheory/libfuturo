<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked decision — D8-08

> the maintainer explicitly authorizes further reads needed to diagnose the existing Phase 8 attempt-3 delivery state, using only the fixed target and read APIs already granted to the existing machine role. D8-08 supersedes D8-07's one-corrected-read stop only. Read efficiently: fetch stable invocation metadata once per diagnostic pass; gather EC2 lifecycle, EC2 system/instance health, and the SSM heartbeat independently even when another read is unavailable or reports a non-`ok` state; repeat only the transient/unavailable signal(s) when a fresh observation can resolve the blocker. Preserve allowlisted EC2 health enums (`ok`, `impaired`, `initializing`, `insufficient-data`, `not-applicable`) instead of discarding non-`ok` values. Keep each snapshot immutable and separately validated. Do not add IAM actions, call console output unless its existing permission is independently established and the fixed plan needs it, access a shell/SSH/GUI, send any SSM command, alter guest state, reserve attempt 4, or replace/reboot/stop the VM. Any later guest operation remains behind the accepted read-only gates, independent review, and the separate explicit operation approval. [VERIFIED: `08-CONTEXT.md:108`; the quoted health values also appear verbatim at `scripts/check-ubuntu-desktop-feasibility.py:3530`]

### the agent's Discretion

- Use the existing Phase 7 relocated-consumer evidence as input and make only the cheapest safe target-availability check before any backend experiment.
- Keep planning and blocker evidence durable in this phase directory; do not modify product source or add SDL until the desktop gate is available. [VERIFIED: `08-CONTEXT.md:41-43`]

### Deferred Ideas (OUT OF SCOPE)

Other Linux distributions and architectures, Windows, physical hardware runs, physical-audio audibility, public release, tags, publication, and sibling-repository operations remain out of scope. [VERIFIED: `08-CONTEXT.md:174-177`]
</user_constraints>

## Summary

Plan 08-08 should change only the fixed, zero-send diagnostic and its local recorder/tests. The current helper exits on an invocation-read failure, on lifecycle-read failure, and on any EC2 status result other than two `ok` values; these early returns prevent later independent reads and collapse valid non-`ok` health into `unavailable`. [VERIFIED: `../aws-personal/scripts/libfuturo-rolesanywhere.py:4652-4678,4712-4746`]

Make one diagnostic pass that reads the pinned attempt-3 invocation once, then independently reads lifecycle, EC2 health, and the managed-node heartbeat. Preserve all allowlisted values in the sanitized observation, including valid unhealthy values; derive eligibility only after collection. Record one new immutable snapshot at a distinct Plan 08-08 path, validate it offline, and leave the 08-07 snapshots and attempt-3 evidence unchanged. [VERIFIED: `08-CONTEXT.md:108`; `scripts/check-ubuntu-desktop-feasibility.py:3435-3478,3481-3563,3627-3656`]

**Primary recommendation:** separate per-signal read/validation outcomes from the final gate, continue the fixed read fan-out after service-level failures or valid non-`ok` observations, and keep retries bounded to signals whose next read could resolve a transient blocker. No AWS operation was run for this research.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|---|---|---|---|
| Select attempt-3 invocation and fixed VM | Local fixed helper | — | Reservation and fixed binding supply the only request identifiers. [VERIFIED: `../aws-personal/scripts/libfuturo-rolesanywhere.py:4652-4666`] |
| Gather invocation, lifecycle, EC2 health, heartbeat | Local fixed helper | AWS control plane | Keep request arguments fixed; collect each service result independently. [VERIFIED: `08-CONTEXT.md:108`] |
| Sanitize, gate, and persist snapshot | Local evidence recorder | — | Recorder validates allowlisted fields and writes evidence exclusively. [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:3481-3563,3627-3656`] |

## Standard Stack

No package or dependency change is needed. Reuse the existing Python helper, AWS CLI adapter, phase evidence checker, and offline response-injection tests. [VERIFIED: `08-07-SUMMARY.md:18-29`; `../aws-personal/tests/test_phase8_delivery_readonly.py:135-209`]

## Architecture Patterns

```text
fixed binding + attempt-3 reservation
  ├─ pinned invocation (once)
  ├─ EC2 lifecycle
  ├─ EC2 system + instance health
  └─ SSM heartbeat
       ↓ independent sanitized observations
strict local recorder → one immutable Plan 08-08 snapshot → derived eligibility
```

Keep fixed-target validation before AWS reads. Once the target binding is valid, a failure in one service read must not skip the remaining reads. Represent lifecycle, health, and heartbeat availability separately so a missing lifecycle response does not erase a successfully observed health result. The existing helper currently returns immediately in these cases. [VERIFIED: `../aws-personal/scripts/libfuturo-rolesanywhere.py:4652-4678,4712-4761`]

Use a narrow retry policy: read the pinned terminal invocation once; retry a service timeout/unavailable/throttled response once; optionally retry EC2 `initializing` or `insufficient-data` and an SSM heartbeat that is `ConnectionLost` or stale, because a later read can change those observations. Do not retry valid `impaired`/`not-applicable` health, denied/mismatched/invalid/ambiguous responses, or a valid non-running lifecycle state. Preserve both the first and retry observations and timestamps. Keep retries under the helper's existing deadline, whose source says `deadline = time.monotonic() + 240`. [VERIFIED: `08-CONTEXT.md:108`; `../aws-personal/scripts/libfuturo-rolesanywhere.py:4613-4623`; AWS status references below]

For EC2 health, issue the documented boolean option `--include-all-instances` so a read can return health status for non-running instances too; AWS documents the default as running instances only. This is a read option and does not change VM lifecycle. Preserve the exact observed health strings; the local recorder already accepts the enum `{"ok", "impaired", "insufficient-data", "initializing", "not-applicable"}`. [CITED: [EC2 DescribeInstanceStatus](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstanceStatus.html), [AWS CLI describe-instance-status](https://docs.aws.amazon.com/cli/latest/reference/ec2/describe-instance-status.html); VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:3529-3537`]

Keep `GetCommandInvocation` fields limited to the pinned status metadata. AWS returns stdout/stderr in this response, so discard them in memory and never include them in logs, errors, or evidence. `DescribeInstanceInformation` supplies `PingStatus` and `LastPingDateTime`; AWS documents that it does not return stopped or terminated nodes, so a missing heartbeat in those lifecycle states should be recorded as unavailable without a blind repeat. The project’s five-minute freshness limit remains the gate. [CITED: [SSM GetCommandInvocation](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html), [SSM DescribeInstanceInformation](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_DescribeInstanceInformation.html); VERIFIED: `08-CONTEXT.md:100,108`; `../aws-personal/scripts/libfuturo-rolesanywhere.py:4668-4675,4752-4788`]

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---|---|---|---|
| Cloud request selection | Caller-selectable IDs, command, profile, or operation | Existing fixed binding/reservation path | It binds the read to the exact attempt-3 invocation and VM. [VERIFIED: `../aws-personal/scripts/libfuturo-rolesanywhere.py:4652-4666`] |
| Evidence durability | In-place update or reuse of an earlier diagnostic file | Existing exclusive recorder pattern plus one new fixed path | Existing writes refuse an existing path and preserve prior observations. [VERIFIED: `scripts/check-ubuntu-desktop-feasibility.py:3627-3656`] |
| Eligibility | Infer health from one successful API call | Derive it after all four signal observations validate | A blocked signal must not hide the remaining diagnostic evidence. [VERIFIED: `08-CONTEXT.md:108`] |

## Common Pitfalls

- **Short-circuiting after an error:** current early returns skip heartbeat or later reads. Collect per-signal results, then derive the blocker. [VERIFIED: `../aws-personal/scripts/libfuturo-rolesanywhere.py:4677-4678,4720-4725,4736-4746,4760-4766`]
- **Conflating observed-but-unhealthy with unavailable:** a valid enum other than `ok` is evidence. Preserve it and let the gate block eligibility. [VERIFIED: `../aws-personal/scripts/libfuturo-rolesanywhere.py:4739-4750`; `scripts/check-ubuntu-desktop-feasibility.py:3530-3537`]
- **Hiding non-running status:** the CLI defaults to running instances unless `IncludeAllInstances` is true. Use the explicit positive boolean option and cover it with an argument assertion. [CITED: [AWS CLI describe-instance-status](https://docs.aws.amazon.com/cli/latest/reference/ec2/describe-instance-status.html)]
- **Retrying stable or unsafe results:** read attempt-3 metadata once per pass. Do not retry denied, mismatched, malformed, or ambiguous results; only retry a transient/unavailable signal when another read could resolve it, while retaining both observations. [VERIFIED: `08-CONTEXT.md:108`]
- **Losing snapshot history:** add a new write-once evidence path and validator; reject overwrite and prove earlier snapshots remain byte-for-byte unchanged. [VERIFIED: `08-CONTEXT.md:108`; `tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py:152-193`]

## Validation Architecture

Nyquist validation is enabled; the config contains the exact value `"nyquist_validation": true`. [VERIFIED: `.planning/config.json:21-26`]

Extend the existing injected-response tests; do not call AWS from tests. Cover all four reads in one pass when invocation/EC2/heartbeat is unavailable or health is non-`ok`; assert invocation is read once, retry scope is limited, every EC2 enum is retained, and eligibility remains blocked unless all accepted gates pass. Also assert no send/lifecycle/guest operation, no identifiers or invocation output in captured output, and immutable write-once evidence. [VERIFIED: `../aws-personal/tests/test_phase8_delivery_readonly.py:135-209`; `tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py:232-254,338-378`]

Suggested offline commands from the project root:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/tests/test_phase8_delivery_readonly.py
PYTHONDONTWRITEBYTECODE=1 python3 tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py
```

These are plan verification steps, not checks run during this research.

## Project Constraints (from AGENTS.md)

- Preserve other repositories’ workflows and safety stops; research does not authorize their operational runs or writes. [VERIFIED: `AGENTS.md:29,42`]
- Keep PII, credentials, and raw output out of tracked files, logs, and fixtures. [VERIFIED: `AGENTS.md:43`; `.planning/WORKFLOW.md:5,9`]
- Keep verification evidence aligned with the code and report unrun checks distinctly. [VERIFIED: `AGENTS.md:39-41`]
- For this plan, D8-08 narrows work to existing fixed read APIs and explicitly bars new IAM, sends, SSH, GUI, guest state changes, and VM lifecycle changes. [VERIFIED: `08-CONTEXT.md:108`]

## Security Domain

Treat reservation/binding data and AWS responses as sensitive inputs. Keep command/instance IDs and complete service responses in memory only; discard invocation output; sanitize fixed error categories; disable debug logging; accept only fixed request targets and allowlisted enums. The adapter has no send, write, shell, SSH, GUI, or VM lifecycle route in this plan. [VERIFIED: `08-CONTEXT.md:108`; `08-07-PLAN.md:93-97`; `../aws-personal/scripts/libfuturo-rolesanywhere.py:4668-4709,4790-4796`]

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|---|---|---|
| A1 | Use a new fixed path such as `evidence/desktop-feasibility-delivery-diagnostic-08-08.json`; do not overwrite either 08-07 snapshot. [ASSUMED] | Architecture Patterns | An existing path or recorder contract could conflict; plan must check and pin the actual new path before implementation. |
| A2 | Bound retries to one additional read per retryable signal within the helper’s existing 240-second deadline; always retain first and later observations. [ASSUMED; source says `deadline = time.monotonic() + 240` at `../aws-personal/scripts/libfuturo-rolesanywhere.py:4621-4624`] | Common Pitfalls | A different cap could waste time or fail to observe a transient recovery; keep the bound explicit in the plan. |

## Sources

### Primary

- [EC2 DescribeInstanceStatus API](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_DescribeInstanceStatus.html) — default instance selection, valid health states, and response behavior.
- [AWS CLI ec2 describe-instance-status](https://docs.aws.amazon.com/cli/latest/reference/ec2/describe-instance-status.html) — explicit boolean flag form.
- [SSM DescribeInstanceInformation API](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_DescribeInstanceInformation.html) — heartbeat fields and stopped/terminated-node behavior.
- [SSM GetCommandInvocation API](https://docs.aws.amazon.com/systems-manager/latest/APIReference/API_GetCommandInvocation.html) — plugin status, status details, response code, and output fields.

### Project sources

- `08-CONTEXT.md` — D8-08 decision and operational boundaries.
- `08-07-PLAN.md`, `08-07-SUMMARY.md` — fixed route and the unavailable EC2-health observation.
- `../aws-personal/scripts/libfuturo-rolesanywhere.py` — fixed adapter and early-return behavior.
- `scripts/check-ubuntu-desktop-feasibility.py` and `tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py` — recorder schema, immutable write pattern, and offline test seams.

## Metadata

**Confidence:** HIGH for local helper/recorder behavior; MEDIUM for AWS API details from current official documentation.

**Research date:** 2026-12-04
**Valid until:** 2027-01-03
