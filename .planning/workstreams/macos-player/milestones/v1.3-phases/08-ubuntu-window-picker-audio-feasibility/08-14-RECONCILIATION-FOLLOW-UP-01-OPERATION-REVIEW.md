# Phase 8 D8-18 Roles Anywhere Reconciliation Follow-up 01

**Status: PENDING INDEPENDENT REVIEW; NOT DISPATCHED.** This is one fixed read-only AWS pass using the already-installed D8-18 policy and existing Roles Anywhere machine credentials. No administrator SSO, IAM/CloudFormation write, SSH, SSM guest command, package change, or GUI action is included.

## Why this follow-up exists

The one-time D8-18 policy sync succeeded and its exact stack template, policy, and unchanged outputs were read back. The first machine-role v2 reconciliation was written to its immutable original path and returned `blocked` with `stack_readback_unavailable`. The helper then requested `cloudformation:DescribeStacks`, which the approved policy does not grant. The deployed policy intentionally grants `cloudformation:GetTemplate` on the exact physical stack ARN and IAM policy reads on the exact `AgentRole`.

The corrected helper reads the exact role policy with `iam:GetRolePolicy`, extracts its stack ARN, validates the ARN against the fixed Region/account/stack name, and compares the complete policy document against the expected exact stack and AgentRole resources. It then calls `GetTemplate` only against that physical ARN. It makes no `DescribeStacks` or stack-output call. The complete deployed template must still match the exact expected template, which includes the stored Roles Anywhere identity and the approved SSH/reboot policy state. The helper uses only the existing machine credential process and records fixed statuses and SHA-256 digests; it does not persist AWS responses or identities.

## Exact read-only operation

After this operation and source review passes, run exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --reconcile-policy-follow-up-01
```

The route atomically reserves `phase8-private-ssh-policy-reconciliation-14-rolesanywhere-follow-up-01.started` before AWS reads and writes a distinct owner-only immutable result at `phase8-private-ssh-policy-reconciliation-14-rolesanywhere-follow-up-01.json`. It refuses if either path already exists. A blocked or interrupted attempt consumes this follow-up; do not retry it. The earlier `rolesanywhere-01.json` record remains unchanged (SHA-256 `57a86c769cd9681d4a357a159012a01f7b0ed60dbb23f0032b34a77ab7baf967`) and is historical blocked evidence. The legacy `--reconcile-policy` command is disabled and the old evidence path is immutable. The install path accepts only the new exact record and checks that its timestamp is within five minutes, with at most 60 seconds of future skew, before reservation and again immediately before SSH preflight.

This command does not use SSO, send SSM commands, open SSH, or change guest or cloud state. It is not a grant to install the package: D8-17 still requires the new exact reconciliation, a separate current-source package-operation review, and all fresh install preflight gates before its one-shot guest package operation.

## Bound source digests

| Source | SHA-256 |
|---|---|
| `08-14-PLAN.md` | `2b3ab6d2ad953f6939a07f71af8b89b42b9ffb95b97edee330052c29c7da938d` |
| `08-CONTEXT.md` | `b6727d7b181a4ba0620ed12711e83907c9224fff3496f8b928cb0b40df1a9b0c` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `6939d18296f99112a513f33a11e13fa8b9cf971de35751f32750290ce538195f` |
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `94cd6685483b61361b6453363eb1a71154515a176ed2308640ad8924358d140c` |
| `../aws-personal/tests/test_phase8_ssh.py` | `8f2b719d6df2356031fb2279d4bcc4fd91ae29d521f5c53377b79383b7cdfc30` |
| `../aws-personal/tests/test_phase8_recovery.py` | `660bd37ca9ad7e6a5f7b8eae89c77c1889413b672a345fd0f36ebb897ce0fe5f` |
| `../aws-personal/tests/test_phase8_delivery_readonly.py` | `26de939935db018a5f838c7a42156b25940b5f90516ce3579ffb3ab492df970e` |

## Review boundary

Review the exact source digests and verify the helper has no `DescribeStacks`/stack-output dependency on this route, validates the full IAM policy before using its embedded physical stack ARN, reads the template only from that exact ARN, and preserves immutable one-shot behavior. Confirm the fixed record carries no account, role, instance, stack, policy document, or raw AWS response fields. No AWS read is dispatched as part of this review.
