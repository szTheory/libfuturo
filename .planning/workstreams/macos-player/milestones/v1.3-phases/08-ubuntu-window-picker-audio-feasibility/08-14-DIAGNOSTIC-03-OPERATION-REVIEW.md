# Phase 8 Plan 08-14 DCV Diagnostic Follow-up 03 Review

**Status: APPROVED by independent code and plan/operation reviewers. Diagnostic 03 is one-shot.**

## Exact proposed operation

After independent source and operation review, run the private helper exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --dcv-inventory-diagnostic-03
```

The helper first verifies the pinned 08-13 operation review, then atomically creates a separate mode-0600 `.started` marker before any cloud request. It runs a fresh Roles Anywhere preflight to a separate immutable evidence path, pushes one ephemeral EC2 Instance Connect key to the already-bound instance, and opens one SSH connection through the previously reviewed `AWS-StartSSHSession` document. The guest runs the same strict DCV inventory parser read-only. The result is written to a distinct immutable file and contains only a fixed status/blocker/detail enum, bounded session count, schema, and timestamp.

The route cannot create or close a DCV session, lock or unlock the desktop, install packages, change guest services or configuration, invoke SSM Run Command, reboot or replace the VM, change IAM, perform administrator SSO, or control the maintainer's local GUI. If the policy pin, one-shot reservation, fresh preflight, EIC key push, SSH transport, or schema validation fails, it records a fixed blocker and stops. An interrupted or ambiguous attempt consumes its marker; do not retry it. This diagnostic cannot authorize guest changes; fresh validated readiness and a separately reviewed native operation are still required.

## Preconditions and limits

- The pinned 08-13 operation review digest is `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55`.
- Readiness follow-up 02 and diagnostics 01/02 remain immutable; diagnostic 03 writes only its separate preflight, result, and marker paths.
- No intervening IAM/CloudFormation change or unresolved update is known. This local pin cannot detect an out-of-band change after readback; stop if one is known or uncertain. AWS still enforces the current Roles Anywhere, EIC, and SSM authorization.
- The route uses the existing Roles Anywhere machine credentials and the reviewed same-instance SSH grant. It does not require another administrator SSO login.
- The local recovery parser self-test passed; the readiness/privacy suite passed 10 tests; the private SSH route suite passed 30 tests, including fixed-path, immutable-evidence, and one-shot marker checks. Five changed Python modules parsed successfully, and both repositories' whitespace checks passed.

## Exact source binding

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `15780efa515bb6845d6a8db8041d2b955bce0d58c5fe41d27630d147bc0dde67` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `eda1a3a66c784bfe3303c425e39568574244fa5c0953f9af44f5f713fa850e1a` |
| `../aws-personal/tests/test_phase8_ssh.py` | `96a7c71369c3fa9bbdd7e59995a89b9e49145d2b50f8658ac28485b9ae2b3e40` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `897a527d22a025deaada01ff242ed0b707700e9b3f4141a882fdc06dbd1581ce` |
| `tests/ubuntu-desktop-feasibility/private-session-readiness-test.py` | `e619d7ed166e721aab906443875b20e09d9fd64b583b0960cccd6f6e6bb262d7` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `bc2f07b3f020b57d527f59e5429ab59593a3f47ccc86d2afcea0456691c5a1f1` |
| `08-14-PLAN.md` | `af93210877dfe0f3b1639d8233461871123bdc1476d0ab33dddb75bc6d747cdf` |

## Review result

The independent code reviewer confirmed all seven source hashes, the exclusive one-shot marker, immutable evidence paths, fixed remote command, and sanitized output. The plan/operation reviewer confirmed the final plan hash and the same read-only boundary. Both reviews ran no AWS, SSH, or guest operation. The plan verification chain also uses the public schema validator for readiness follow-up 02, so a valid `blocked` record does not stop validation before the parser diagnostic.

## Result

The operation ran once at `2026-12-05T06:56:42Z`. Its fresh Roles Anywhere preflight was `ready`; the read-only parser diagnostic returned `status=blocked`, `blocker=dcv_inventory_invalid`, `detail=list_session_id_quoted`, `session_count=0`. The separate preflight and diagnostic validate through both private and public validators. The one-shot marker remains, and no guest or infrastructure mutation occurred.

The result is bound to the exact source hashes above. A later local change refines the diagnostic classification and does not alter this historical record or authorize a retry.
