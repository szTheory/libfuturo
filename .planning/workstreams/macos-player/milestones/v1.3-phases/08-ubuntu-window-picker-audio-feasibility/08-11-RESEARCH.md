---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-11"
subsystem: infrastructure-access
tags: [phase8, ubuntu, ssm, session-manager, private-shell]
---

# Phase 8 Plan 08-11 Research: Private Interactive Access

## Recommendation

Use the AWS `SSM-SessionManagerRunShell` standard-stream session on the existing Ubuntu instance as the private interactive terminal. This gives the maintainer the direct command-line access requested without configuring `sshd`, distributing a key, opening inbound TCP/22, or adding a public endpoint. AWS requires the caller's `ssm:StartSession` policy to include both the exact managed instance and the session document ARN. The existing Session Manager lifecycle policy already limits resume, termination, and data-channel access to sessions started by the same identity.

## Existing Route

- `../aws-personal/infra/libfuturo-provisioner-policy.json` currently grants `ssm:StartSession` on instances with the LibFuturo project/environment tags and separately restricts the allowed document to `LibFuturo-DCVPortForward`.
- The existing policy has no shell-document grant. Adding the shell document to the tag-wide statement would authorize shell sessions on every matching VM. Add a separate statement whose resource pair is the physical ARN of the original Phase 8 instance and the account/Region's `SSM-SessionManagerRunShell` document.
- Confirm the runtime permission set's account assignments before updating it. The extra shell permission must be available only to the intended administrator; if a group or additional principal inherits the permission set and no stable caller condition can narrow the added statement, stop before sync.
- Do not change the fixed DCV port-forward grant, owner-only session lifecycle permissions, security groups, image, guest SSH configuration, SSM command document v3, or package allowlist.
- The existing default session document carries session preferences, including optional S3/CloudWatch destinations, encryption settings, and Run As behavior. Read and validate those preferences before changing IAM or opening a shell. AWS documents that configured session preferences retain command/output transcripts; CloudTrail session lifecycle records are not shell command logs. Require an existing encrypted S3 or CloudWatch transcript sink. If the exact document/preferences or audit path is missing, malformed, or outside the approved private scope, stop and record the missing condition; do not alter account-wide preferences in this plan.
- Keep account, role, principal, instance, and session identifiers in memory only. Persist only a fixed `session_started`/`session_terminated` outcome, audit/logging mode, and allowlisted guest observations.

## Primary References

- [AWS: Start a default shell session by specifying the default session document in IAM policies](https://docs.aws.amazon.com/systems-manager/latest/userguide/getting-started-default-session-document.html)
- [AWS: Sample IAM policies for Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/getting-started-restrict-access-quickstart.html)
- [AWS: Enabling and disabling Session Manager logging](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-logging.html)

## Evidence Limits

A successful session proves access to the same managed node, not desktop feasibility. Use the shell to inspect the exact `dcv_inventory_invalid` preflight condition and return only sanitized fixed observations. Do not claim HOST-13 or QUAL-05, select SDL, or replace the real X11/DCV window, picker/event-loop, and audio-stream evidence with shell-only checks.

No AWS, SSM, guest, IAM, SSH, or GUI operation was performed during this research.
