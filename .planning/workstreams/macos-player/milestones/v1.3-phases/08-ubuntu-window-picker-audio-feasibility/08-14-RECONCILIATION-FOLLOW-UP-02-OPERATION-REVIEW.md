# Phase 8 D8-18 Roles Anywhere Reconciliation Follow-up 02

**Status: PENDING INDEPENDENT REVIEW; NOT DISPATCHED.** This is one fixed read-only AWS pass using the installed D8-18 policy and existing Roles Anywhere machine credential. It adds no permission and does not use administrator SSO.

Follow-up 01 returned `exact`, but its 2026-12-05T17:12:05Z timestamp exceeded the five-minute package freshness limit while the separate install review was being prepared. Its immutable record remains preserved and cannot satisfy the install gate. The new path and marker prevent overwrite and keep the second observation auditable.

The reviewed helper validates the exact IAM policy attached to the existing `AgentRole`, extracts and validates its physical stack ARN, and calls `GetTemplate` against that ARN. It compares the complete deployed template and the exact SSH role policy. It makes no `DescribeStacks` or stack-output calls. The package route's current freshness gate reads only follow-up 02.

## Exact read-only operation

After this operation review passes, run exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --reconcile-policy-follow-up-02
```

It reserves `phase8-private-ssh-policy-reconciliation-14-rolesanywhere-follow-up-02.started` before any AWS call, refuses if its result or marker already exists, and writes the owner-only immutable result `phase8-private-ssh-policy-reconciliation-14-rolesanywhere-follow-up-02.json`. A blocked or interrupted result consumes this follow-up; do not retry it. Validate with `--validate-policy-reconciliation-follow-up-02`. No SSH, SSM command, guest mutation, CloudFormation/IAM write, SSO, or local GUI operation is included.

## Bound source digests

| Source | SHA-256 |
|---|---|
| `08-14-PLAN.md` | `c1b1bb75fdb3eb810b1deadc0d98cf069a66c35f43587dbb665946e37a7b1db0` |
| `08-CONTEXT.md` | `b6727d7b181a4ba0620ed12711e83907c9224fff3496f8b928cb0b40df1a9b0c` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `6939d18296f99112a513f33a11e13fa8b9cf971de35751f32750290ce538195f` |
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `77adbbd4805270ccfb0cc2580b4bc0a205b9a7a50acea229c1ec8acbe4057aa3` |
| `../aws-personal/tests/test_phase8_ssh.py` | `8c12cf7b952cf3d3cac10901c9cf4ac51d9785d3f7b8904010363a0b06d327d9` |
| `../aws-personal/tests/test_phase8_recovery.py` | `660bd37ca9ad7e6a5f7b8eae89c77c1889413b672a345fd0f36ebb897ce0fe5f` |
| `../aws-personal/tests/test_phase8_delivery_readonly.py` | `26de939935db018a5f838c7a42156b25940b5f90516ce3579ffb3ab492df970e` |

## Review boundary

Confirm the command uses only the existing machine credential and already-installed readback policy, validates the whole policy before using its stack ARN, omits `DescribeStacks`/outputs, compares the exact complete template and SSH policy, and preserves both earlier records. Confirm its result schema contains only fixed statuses and hashes. No AWS read is part of this review.
