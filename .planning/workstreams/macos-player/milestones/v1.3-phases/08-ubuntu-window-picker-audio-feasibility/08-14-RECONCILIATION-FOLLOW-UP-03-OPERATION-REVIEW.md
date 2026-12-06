# Phase 8 Roles Anywhere Reconciliation Follow-up 03 Review

**Status: PASS — independent read-only review complete. No invocation has run.**

## Exact read-only operation

After review passes, run exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --reconcile-policy-follow-up-03
```

The helper atomically reserves a new owner-only marker, uses the existing Roles Anywhere machine credential process, and reads the exact deployed policy/template state through the already installed D8-18 read-only grant. The path derives the physical stack ARN from the exact AgentRole policy, validates the full expected SSH policy and deployed template, and calls `cloudformation:GetTemplate` for that physical stack. It does not call `DescribeStacks`, change IAM/CloudFormation, perform SSO, connect to SSH, or run a guest command.

The result is a distinct immutable sanitized record with status, blocker, source type, exact-template/policy enums, and hashes only. It contains no account, role, stack, instance, credential, or raw AWS response values. A blocked or interrupted read consumes this marker; preserve the record and do not retry this route.

This observation exists only to refresh the five-minute gate for a possible package operation. A result other than `status=exact`, an invalid record, or a stale timestamp blocks package attempt 02.

## Source binding

| Source | SHA-256 |
|---|---|
| `08-14-PLAN.md` | `d86c0b1dcd13a5800245075baf35b86b2cee182e70949ac68da4cd9dcc645b4a` |
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `6f7361fcee93a132f55432532c563218cf665da727f10d6446e57771eab777bf` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `6939d18296f99112a513f33a11e13fa8b9cf971de35751f32750290ce538195f` |
| `../aws-personal/tests/test_phase8_ssh.py` | `d48001d76cc4b92cfa15fd23f0ddba5bf9f152bc81ac87a4e58ab7b509e36606` |
| `08-13-OPERATION-REVIEW.md` (exact SSH grant review) | `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55` |
| `08-14-RECONCILIATION-FOLLOW-UP-02-OPERATION-REVIEW.md` | `4dd1f64edc971b7cb7a1b2c50b9c239497a141574f05aa1d55a7bcfefe5a81c1` |
| Follow-up 02 exact reconciliation result | `9e4effdefc955f4cd1f9d938e261e55a68430d53fd66248272bff0b38ac0f36c` |

## Required independent review

Confirm the command writes only to the distinct follow-up-03 result/marker paths; its AWS calls are read-only and use the authorized exact stack and AgentRole; the helper requires the fixed Roles Anywhere credential process; and no guest/SSH/package operation is reachable from this CLI branch. Verify every source hash above. Do not run AWS, SSO, EIC, SSH, or guest commands during review.

## Independent review result

PASS against plan SHA-256 `d86c0b1dcd13a5800245075baf35b86b2cee182e70949ac68da4cd9dcc645b4a`. All source and prior-evidence hashes in this packet matched the current files. The helper reserves only `phase8-private-ssh-policy-reconciliation-14-rolesanywhere-follow-up-03.started` and writes only its distinct result record; both paths are currently absent.

`reconcile_policy()` requires the existing Roles Anywhere profile's exact `credential_process` and `region` keys, checks the isolated AWS environment, and uses `direct_sso=False`. It resolves the physical stack ARN from the AgentRole's readback policy, validates the ARN and complete expected policy before passing the ARN to `GetTemplate`, then compares canonical bytes for the full deployed and expected templates. The branch makes no `DescribeStacks` or stack-output call, has no IAM/CloudFormation write, SSO, EIC, SSH, or guest path, and emits only the fixed schema, status/blocker enums, and SHA-256 fields.

Reviewed focused coverage in `test_phase8_ssh.py`: `test_reconciliation_uses_rolesanywhere_and_binds_exact_template_and_role_policy` asserts no DescribeStacks/outputs, `direct_sso=False`, exact role-policy readback, and full template comparison; `test_policy_reconciliation_followup_is_one_shot_and_preserves_its_record` checks all follow-up markers and duplicate refusal; record tests reject extra identity fields. Tests were not rerun for this review.
