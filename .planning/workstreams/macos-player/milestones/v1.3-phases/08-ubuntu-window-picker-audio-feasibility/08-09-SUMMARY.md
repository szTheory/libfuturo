---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-09"
subsystem: infrastructure-recovery
tags: [phase8, ubuntu, ec2, ssm, recovery]
provides:
  - Exact, tag-scoped EC2 reboot permission applied and read back through the existing stack
  - One same-instance reboot request and one fixed post-reboot diagnostic, with sanitized immutable evidence
affects: [08-06, HOST-13, QUAL-05]
requirements-completed: []
completed: 2026-12-04
status: complete
result: partial-recovery-blocked
---

# Phase 8 Plan 08-09 Summary: Same-VM Recovery

**The bounded recovery ran to its one-shot limit. SSM is online again, but EC2 still reports impaired instance health, so attempt 4 and the native desktop probe remain blocked.**

## Result

The exact instance-scoped `ec2:RebootInstances` policy was applied through the existing CloudFormation stack path. Exact policy and stack readbacks passed; existing effective permissions were unchanged, and the private S3 template transport was verified and cleaned. The immutable earlier record of the first authentication failure remains in [permission-sync history](evidence/phase8-recovery-permission-status-08-09.json); the successful apply is recorded separately in [permission-applied evidence](evidence/phase8-recovery-permission-applied-08-09.json).

One reboot request was submitted for the original VM. Its response could not be verified, so the one-shot reservation is consumed and the reboot must not be retried. The single authorized post-reboot diagnostic observed:

- Attempt 3: `Failed` / `Undeliverable` / response `-1`.
- EC2: lifecycle `running`, system status `ok`, instance status `impaired`.
- SSM: heartbeat `Online`, last ping fresh within five minutes.
- Attempt 4: ineligible.

The exact remaining blocker is `ec2-instance-status-impaired`. The sanitized observation is preserved in [post-request evidence](evidence/phase8-recovery-post-request-08-09.json). The original VM remains the selected target. This result does not establish whether the reboot completed or repaired the guest because the reboot response is unverified and instance health remains impaired.

## Verification

- **Passed:** private helper recovery suite — 10 tests.
- **Passed:** private delivery/readback suite — 13 tests.
- **Passed:** Python compilation, shell syntax, and `git diff --check` for the reviewed helper changes.
- **Passed:** independent review of the exact helper, wrapper, policy inputs, and tests; see [08-09 review](08-09-REVIEW.md).
- **Passed:** exact permission and stack readbacks, unchanged existing permission state, and temporary-template cleanup.
- **Observed:** one reboot request and one post-request diagnostic; the diagnostic is blocked by impaired EC2 instance health.

No attempt-4 reservation or send was created. No guest command, shell, SSH, GUI interaction, VM replacement, stop/start, or second reboot occurred. The private AWS helper changes remain locally preserved and uncommitted in the sibling `aws-personal` checkout; this LibFuturo worktree was not staged or committed.

## Remaining gate and next action

Plan 08-09 is complete because its objective allowed recording the precise blocker when recovery did not restore readiness. Its one reboot and one verification are consumed. HOST-13, QUAL-05, SDL selection, and Plan 08-06 remain pending. Any further live diagnosis or recovery needs a separately scoped and reviewed plan; it cannot be inferred from D8-11.

Next, reopen Phase 8 discussion to choose a bounded path from the impaired-instance result. No login or manual VM operation is needed now.

---
*Recorded: 2026-12-04*
