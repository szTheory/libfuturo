# Phase 8 D8-18 Temporary Policy-Readback Operation

**Status: PENDING INDEPENDENT REVIEW; NOT DISPATCHED.**

This operation applies the user-approved temporary no-SSO policy-readback capability to the existing Roles Anywhere CloudFormation stack. The purpose is to let the fixed machine profile verify the deployed template and exact role-policy state, so subsequent Phase 8 SSH operations do not depend on repeated administrator SSO.

## Fixed change

Run only after an independent reviewer has checked this operation and the bound source digests:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-rolesanywhere.py --sync-phase8-policy-readback
```

The helper uses an already-cached administrator credential for this one CloudFormation sync. It does not launch a browser or start an SSO login. If that exact cache is unavailable, the helper stops before stack update; preserve the blocker and continue local work.

The sole template delta is an `AWS::IAM::Policy` resource named `Phase8PolicyReadback`, attached to the existing `AgentRole`. The policy contains exactly:

| Action | Resource scope |
|---|---|
| `cloudformation:GetTemplate` | Exact physical Roles Anywhere stack ARN from `AWS::StackId` |
| `iam:ListRolePolicies` | The `AgentRole` ARN produced by the stack |
| `iam:GetRolePolicy` | The `AgentRole` ARN produced by the stack |
| `iam:ListAttachedRolePolicies` | The `AgentRole` ARN produced by the stack |

The helper requires exact current stack outputs and role identity, exact existing Phase 8 SSH/reboot policies, and no deployed template drift. The generated policy resolves `AWS::StackId` to the current physical stack ARN, so a later stack incarnation does not inherit this grant. It validates the proposed template and proves the only resource delta is this readback policy before updating. If the serialized stack template exceeds CloudFormation's 51,200-byte inline limit, the helper uses the existing private, journaled S3 `TemplateURL` transport. The journal binds the physical stack, baseline and proposed template digests, uploaded object checksum, and stable request token. The task-created private object and bucket are removed only after unchanged stack outputs and a complete deployed-template readback match the proposal; an unresolved update leaves the journal and transport intact for read-only reconciliation. Afterward, it reads back the installed policy. An already-installed invocation is accepted only when both the exact template and policy readback match. Resource-level scoping for the stack and role is documented in the [CloudFormation](https://docs.aws.amazon.com/service-authorization/latest/reference/list_cloudformation.html) and [IAM](https://docs.aws.amazon.com/service-authorization/latest/reference/list_iam.html) authorization references.

## Boundaries and lifecycle

This operation does not change the desktop VM, SSH grant, role trust, SSM document, public ingress, package state, running sessions, or SSM command history. It does not grant any write action. No guest or native operation is included.

Ordinary authorization sync now preserves and verifies this temporary resource instead of implicitly dropping it or failing on it. At Phase 8 close, first use a separately reviewed fixed operation to remove only the exact SSH and reboot grants while retaining the readback grant. Then a separate reviewed `--remove-phase8-policy-readback` cleanup removes only `Phase8PolicyReadback`, uses an idempotent request token, and verifies unchanged stack outputs, the complete template, and the remaining provisioner/invocation-read policy. The readback cleanup is implemented and offline-tested, but it is not run while Phase 8 remains active; the grant-removal helper is a Task 5 implementation item and must be tested and reviewed before use.

## Current evidence

- The independent source/operation review must bind the active Plan 08-14 digest, this artifact, `scripts/libfuturo-rolesanywhere.py`, `scripts/libfuturo-phase8-ssh.py`, and their focused tests.
- Offline tests cover exact policy scope, exact add/remove template deltas, regular-sync preservation, Roles Anywhere identity/profile validation, five-minute freshness checks at the reservation and preflight gates, cleanup idempotency, and the oversized-template S3 fallback/cleanup order.
- The earlier saved policy reconciliation is immutable historical evidence and remains blocked. The new no-SSO reconciliation record has not yet been produced.
- No CloudFormation update, SSH request, guest package change, service restart, or session mutation has occurred.

| Bound source | SHA-256 |
|---|---|
| `08-14-PLAN.md` | `e607964863e23bc622c782dc29ddb56f67a3f79fd61dd4d9694bffaee3fa6876` |
| `08-CONTEXT.md` | `5c44ae7d712a12044ca55e47aa61263be8a893ea6421269e5eb35d81191418f7` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `b4ccb06377753b9be660e4dade1f84a7b239b690067b0ea3ee14f51883a87926` |
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `077ded61ce16c50b6cd294d0afb759f660cad565c0597956f3b9780a614571cb` |
| `../aws-personal/tests/test_phase8_ssh.py` | `91347644d892bc8aef09587232787352cdddb21f64fd4f373f37868e85166837` |
| `../aws-personal/tests/test_phase8_recovery.py` | `660bd37ca9ad7e6a5f7b8eae89c77c1889413b672a345fd0f36ebb897ce0fe5f` |
| `../aws-personal/tests/test_phase8_delivery_readonly.py` | `26de939935db018a5f838c7a42156b25940b5f90516ce3579ffb3ab492df970e` |

## Decision

The maintainer approved this exact temporary read-only capability on 2026-12-05. No further user action is required before local review. The next actor is the independent reviewer; after a pass, Codex may run the one fixed stack sync using only the cached administrator credential and then perform the sanitized Roles Anywhere reconciliation. The D8-17 package operation remains blocked until that fresh record validates and its separate exact-source operation review passes.
