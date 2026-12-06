# Phase 8 Plan 08-14 Strict DCV Diagnostic Operation Review

**Status: COMPLETED. ONE READ-ONLY DIAGNOSTIC OBSERVATION; NO GUEST CHANGE.**

## Why this follow-up exists

The first 08-14 SSH readiness observation passed fresh Roles Anywhere preflight and reached the guest, then stopped at the strict parser with `dcv_inventory_invalid`. The validated readiness record is SHA-256 `472fe9917145fcd9d808eed9e6019ed7698adb5e1f4fecfd21ddf94b123f928a`. The result does not reveal which strict parser stage failed. This follow-up gathers only a fixed parser-stage category and inventory count; it does not relax the parser or select a guest repair.

## Exact proposed operation

Run the private helper once with `--dcv-inventory-diagnostic`. The helper verifies the same pinned prior-policy review (`08-13-OPERATION-REVIEW.md`, SHA-256 `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55`), obtains a fresh Roles Anywhere target/health/heartbeat/version preflight into a separate evidence file, pushes a one-use EIC key to the bound Ubuntu instance, and opens one SSH-over-SSM connection with the fixed `AWS-StartSSHSession` document. The remote program invokes the existing strict `_dcv_list` parser read-only and returns only `status`, fixed `blocker`, fixed `detail`, a bounded count, and timestamp. Raw output, identifiers, names, owners, displays, authority paths, keys, or logs are never persisted or printed.

No session creation/closure, lock/unlock, service/package change, SSM command, reboot, local GUI, public ingress, policy write, or SSO login is allowed. The operation stops on failed review pin, stale/unhealthy preflight, authorization, host-key, transport, parser-schema, or evidence validation. A parser-stage result alone cannot authorize mutation; Task 3 still requires a separately reviewed, validated `ready` readiness record and exact branch.

## Preconditions and known limits

- The Plan 08-13 exact policy/template readback is bound by the digest above. No intervening IAM/CloudFormation write is known; the prior cached-profile failure did not read or write the stack/policy.
- The initial readiness evidence remains immutable and preserved.
- As accepted by the independent plan review, this route does not detect out-of-band policy broadening after the saved readback. Stop if any intervening change is known or uncertain. AWS still enforces the exact target/document authorization when EIC/SSM requests are made.
- The independent source/operation reviewer confirmed the pin is checked before fresh preflight and EIC/SSH; the command reuses the strict parser without relaxing it; raw output and identity cannot enter evidence; private/public blocked-record enums agree; and the result cannot authorize mutation. The reviewer ran no AWS, SSH, or guest command.
- This review concerns one diagnostic read only. It approves no guest mutation or Phase 8 completion.

## Source binding

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `30f88051f3c3a84d9a0ff3ddee17280678e234a74c51173983781e0181f95384` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `844669354320882bf812586145881a5e416c399253cdf1c864a67b98f9ac76a9` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `a261396ed34afcb187a49f2aa7cdd8da9e6784488b29c4a9d15aa8c0d8369d90` |
| `../aws-personal/tests/test_phase8_ssh.py` | `9e905beef00a7d759e51e4ada9742672efd4916037cf50178f3b207a3e134667` |
| `tests/ubuntu-desktop-feasibility/private-session-readiness-test.py` | `c67bd2585ef06f290212cb36f84b69ad26df63cb3d14fc5c16797cf456f6d3bc` |
| `08-14-PLAN.md` | `1ae26b91537d82a1f990c7bf9e3ad4d8d11dd2cd7eb8ad2741cc78871ae73587` |

## Result

The approved observation completed after a fresh Roles Anywhere preflight. The validated result was `status=blocked`, `blocker=dcv_inventory_invalid`, `detail=list_line_invalid`, `session_count=0`; no guest mutation occurred. It narrowed the failure to the strict text-list parser but did not distinguish the exact line shape. The separate diagnostic-02 review covers the one bounded follow-up with additional fixed line categories. The first preflight and diagnostic remain immutable.
