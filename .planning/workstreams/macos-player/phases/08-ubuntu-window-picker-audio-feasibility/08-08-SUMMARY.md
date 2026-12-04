---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08"
subsystem: testing
tags: [phase8, evidence, ubuntu, aws-read-only]
requires:
  - phase: 08-07
    provides: immutable attempt-3 binding and prior diagnostic evidence
provides:
  - Fixed independent read-only attempt-3 and VM diagnostic with bounded retries
  - Strict immutable 08-08 base and append-only follow-up evidence
affects: [08-06, HOST-13, QUAL-05]
plan_head_before: 10b898e1f02824ebbd921c44fa0684de04665cc7
plan_head_after: 10b898e1f02824ebbd921c44fa0684de04665cc7
actuals:
  tokens: null
  tasks: 2
  commits: 0
tech-stack:
  added: []
  patterns: [fixed-path append-only evidence sequence, independent read observations, per-call retry cap]
key-files:
  created:
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-08-REVIEW.md
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/08-08-SUMMARY.md
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-delivery-diagnostic-08-08.json
    - .planning/workstreams/macos-player/phases/08-ubuntu-window-picker-audio-feasibility/evidence/desktop-feasibility-delivery-diagnostic-08-08-follow-up-01.json
  modified:
    - ../aws-personal/scripts/libfuturo-rolesanywhere.py
    - ../aws-personal/tests/test_phase8_delivery_readonly.py
    - scripts/check-ubuntu-desktop-feasibility.py
    - tests/ubuntu-desktop-feasibility/delivery-diagnostic-read-route-test.py
    - .planning/workstreams/macos-player/STATE.md
    - .planning/workstreams/macos-player/ROADMAP.md
decisions:
  - "Keep the new evidence blocked: EC2 instance health is impaired and the managed-node heartbeat remains stale and ConnectionLost."
  - "Do not start Plan 08-06 or claim HOST-13/QUAL-05 without eligible fresh evidence and its separate operation gates."
requirements-completed: []
duration: not-measured
completed: 2026-12-04
status: complete
---

# Phase 8 Plan 08: D8-08 Read-Only Diagnostic Summary

**Added the fixed, bounded diagnostic and immutable evidence path; two reviewed read-only passes confirmed the target remains blocked, with zero sends and no candidate selection.**

## Result

The helper validates the pinned attempt-3 binding, reads invocation metadata once, and independently collects EC2 lifecycle, EC2 health, and the SSM heartbeat. Each AWS CLI request uses `max_attempts=1`; the helper owns the only bounded retry per retryable signal. The output keeps only validated status fields. The fixed recorder wrote a base snapshot and one append-only follow-up; both validate as `blocked` with `send_count=0` and `candidate_selected=false`.

Both passes observed invocation `Failed` / `Undeliverable` with response code `-1`, EC2 lifecycle `running`, system health `ok`, instance health `impaired`, and heartbeat `ConnectionLost` with the same stale last-ping time. `state=verified` means the signal and value were accurately observed; it does not mean the VM is healthy. The first blocker is `ec2.instance_status`.

No console output, guest command, attempt-4 reservation, SSH, GUI, guest change, or VM lifecycle operation occurred. Existing diagnostic snapshots and attempt-3 evidence were not written by this plan; their historical validators still pass.

## Verification

- **Passed:** private helper offline suite — 13 tests, including independent observations, non-ok enum retention, redaction, zero-send controls, bounded retry, and `max_attempts=1` for all four fixed reads.
- **Passed:** LibFuturo delivery-diagnostic route suite — 13 tests, including immutable base/follow-up behavior, symlink rejection, and history preservation.
- **Passed:** Phase 8 preflight — local-only checks, with no AWS, network, or GUI activity.
- **Passed:** historical delivery, authorized-read, retry-2, and attempt-3 validators.
- **Passed:** new 08-08 base validator and follow-up sequence validator; one follow-up record is present.
- **Passed:** independent review of both local recorder/test files and both private helper/test files. The reviewer’s medium retry-count concern was fixed by setting `max_attempts=1` only for this diagnostic and adding an injected regression assertion; final review found no blocker or high-severity finding. See [08-08-REVIEW.md](./08-08-REVIEW.md).

## Deviations and fixes

- Defined the helper’s bounded invocation/status-detail allowlists to match the strict local validator after offline tests exposed missing helper constants.
- Resolved the review finding about AWS CLI internal retries by applying `max_attempts=1` only within the diagnostic observer and verifying the setting in the injected tests.
- The first independent review of the local recorder also found an ancestor-symlink gap. The recorder now checks each fixed evidence-directory ancestor up to the checkout root; its regression test passes.

## Remaining gate

Plan 08-06 remains blocked because the newest diagnostic is ineligible. It may start only after a fresh eligible snapshot and its own independent operation review and explicit approval. HOST-13 and QUAL-05 remain pending; this diagnostic does not demonstrate a native Ubuntu window, picker, or audio result. No further read is needed for this 08-08 result.

## Execution record

Both plan tasks are complete. No commit was made: the shared LibFuturo checkout contains pre-existing unrelated changes, and the two authorized sibling-repository files remain unstaged and uncommitted. The exact token cost cannot be measured from the mixed pre-existing working tree and untracked sibling files, so `actuals.tokens` is null rather than estimated. The plan changes and evidence remain present in the workspace.

## Self-Check: PASSED

- The helper, tests, local recorder, route tests, review report, summary, and both new evidence files exist.
- Base, follow-up, and historical validators pass.
- `plan_head_before` and `plan_head_after` match; no commit is claimed.
- No requirement is marked complete, and Plan 08-06 remains gated.

## Follow-up after the maintainer requested active unblocking (2026-12-04)

One additional invocation of the reviewed fixed read-only diagnostic was performed and appended as immutable [follow-up 02](./evidence/desktop-feasibility-delivery-diagnostic-08-08-follow-up-02.json). It again observed attempt 3 as `Failed`/`Undeliverable`/`-1`, the original VM as `running` with system health `ok` and instance health `impaired`, and SSM as `ConnectionLost` with a stale last ping. The record validates as `blocked`, `send_count=0`, and `candidate_selected=false`; its SHA-256 is `4aba27acf5d1de674e7e9ba6480b63273a70f97e0b23c5be408059171d60952b`. No send, reservation, console read, guest operation, reboot, SSH, or GUI action occurred.

The exact gate is still instance-health impairment plus a stale SSM heartbeat; another read has no value without an external state change. D8-09 remains in force and does not authorize recovery. The recommended way to unblock is one same-VM EC2 reboot followed by one health verification. That interrupts the remote desktop and may become a hard reboot if Ubuntu does not shut down cleanly. It may not fix the issue. AWS documents an EC2 instance reboot as asynchronous and warns it can become a hard reboot when the OS does not shut down within a few minutes; failed instance checks are guest-side problems that can require recovery. See [EC2 status checks](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/monitoring-system-instance-status-check.html), [Linux status-check troubleshooting](https://docs.aws.amazon.com/us_en/AWSEC2/latest/UserGuide/TroubleshootingInstances.html), and [RebootInstances](https://docs.aws.amazon.com/AWSEC2/latest/APIReference/API_RebootInstances.html). The existing role's effective permission for `ec2:RebootInstances` has not been established; if missing, a new instance-scoped grant would be needed. Even after recovery, attempt 4 remains behind its own fresh read, independent review, and separate approval. No Phase 8 requirement is complete.

---
*Phase: 08-ubuntu-window-picker-audio-feasibility*
*Recorded: 2026-12-04*
