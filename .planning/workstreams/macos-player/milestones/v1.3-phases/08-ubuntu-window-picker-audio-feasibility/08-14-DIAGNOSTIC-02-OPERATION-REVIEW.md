# Phase 8 Plan 08-14 DCV Diagnostic Follow-up 02 Review

**Status: APPROVED AND COMPLETED. ONE READ-ONLY SSH OBSERVATION; NO GUEST CHANGE.**

## Purpose

The 08-14 readiness record stopped at `dcv_inventory_invalid`. The first fixed-stage diagnostic safely returned `list_line_invalid`, which does not distinguish the known line-format mismatch classes. This follow-up uses the same strict parser with a bounded set of more specific enums. It preserves the first diagnostic and writes its result to a separate immutable evidence path.

## Exact proposed operation

After this source and operation receive independent review, run the private helper exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --dcv-inventory-diagnostic-02
```

The route validates the pinned 08-13 policy review, atomically creates the separate `.started` reservation marker before any cloud request, performs a fresh Roles Anywhere target/health/SSM-heartbeat preflight to a distinct evidence path, pushes one ephemeral EIC key to the bound instance, and opens one SSH session through the already-reviewed `AWS-StartSSHSession` document. The marker is exclusive-create (`O_CREAT|O_EXCL`, no-follow, mode `0600`) and remains after completion or interruption; every concurrent/repeated invocation stops locally before AWS/SSH. The guest command evaluates the current `session-recovery.py` strict DCV parser read-only. The returned record contains only a fixed status/blocker/detail enum, bounded inventory count, schema, and timestamp. It cannot include a DCV session ID, owner, name, display, authority path, raw output, account values, or key material.

This operation does not create/close sessions, lock/unlock the desktop, install packages, change services, call SSM Run Command, reboot, touch the local GUI, change IAM, perform SSO login, or replace the VM. If the policy pin, reservation, fresh preflight, EIC key push, SSH transport, or schema validation fails, the helper records only a fixed blocker and stops. The marker is intentionally retained after a blocked or interrupted operation; do not retry it. This diagnostic result cannot authorize a guest change; a later readiness record and separate operation review are still required.

## Preconditions and limits

- The already-approved 08-13 operation review is pinned at SHA-256 `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55`.
- The initial 08-14 preflight, readiness, and diagnostic 01 evidence are preserved and are not overwritten. The second preflight and diagnostic use distinct paths and reject overwrite.
- The atomic `.started` marker prevents concurrent or repeated diagnostic-02 calls, including after an ambiguous interruption. If the marker exists without a diagnostic result, treat the operation as consumed and stop rather than retrying.
- No intervening IAM/CloudFormation write or unresolved update is known. This route cannot detect an out-of-band change after the pinned readback; stop if such a change is known or uncertain. AWS still enforces current authorization on EIC/SSM requests.
- Existing SSH uses Roles Anywhere plus short-lived EIC access; no administrator SSO refresh is needed.
- Local regression checks passed before this updated review: recovery self-test; 10 readiness/privacy tests; 26 private SSH route tests, including a simultaneous reservation race and refusal of a later call; AST parsing of four modules; whitespace check. One attempted test path named by the earlier draft did not exist; that stale path was removed from the plan and its coverage is already provided by the readiness/privacy and route tests.

## Exact source binding

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `9b4412bad9f6e27fa679b57eccb69a883881864b403f5a5dc7c1dede9f240fe7` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `eda1a3a66c784bfe3303c425e39568574244fa5c0953f9af44f5f713fa850e1a` |
| `../aws-personal/tests/test_phase8_ssh.py` | `b71cbb7483b48de0eb299135b6b43e54cbcdcc857e781c2b2bf6127b7327521c` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `813825a319aebb1e41da2689e58ecb843e1130866ee1c61a2d7e78e92cc979f8` |
| `tests/ubuntu-desktop-feasibility/private-session-readiness-test.py` | `f37ab0889c5d7e455d871f7a921a1b1b090fa97c72ca1aa975d5004bd2e5b51c` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `0741d68ff74628d993acb4c49e8f0499787568b584a32ba7038f8669e947f578` |
| `08-14-PLAN.md` | `cb76bc89294d7d0a3f557bde169032620228376006285495535f2ba1b7f07025` |

## Independent review result

The implementation reviewer passed the atomic marker, output, privacy, and mutation-boundary review against the exact hashes above. The plan/operation reviewer confirmed every source digest and the pinned 08-13 review digest, and approved the exact operation with the remaining out-of-band IAM drift limitation documented above. The reviews ran no AWS, SSH, or guest operation.

## Result

The operation ran once at `2026-12-05T06:23:51Z`. The fresh Roles Anywhere preflight was `ready`; the remote strict parser returned `status=blocked`, `blocker=dcv_inventory_invalid`, `detail=list_session_id_quoted`, `session_count=0`. The distinct preflight and diagnostic records validate through both private and public validators. The atomic attempt marker remains. No guest or infrastructure mutation occurred, no administrator SSO login was used, and no raw guest output was retained.

The source-binding table above is the exact source reviewed and executed for this diagnostic. A later, separate parser fix does not change the historical binding or this result.

