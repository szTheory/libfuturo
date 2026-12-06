# Phase 8 Plan 08-14 DCV Diagnostic Follow-up 04 Review

**Status: APPROVED by independent code and plan/operation reviewers. Diagnostic 04 is one-shot.**

## Exact proposed operation

After independent source and operation review, run the private helper exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --dcv-inventory-diagnostic-04
```

The helper validates the pinned 08-13 operation review, atomically reserves a distinct mode-0600 `.started` marker before any cloud request, performs a fresh Roles Anywhere target/health preflight into a separate immutable record, pushes one ephemeral EIC key to the already-bound instance, and opens one SSH connection through the reviewed `AWS-StartSSHSession` document. The guest runs only the strict DCV inventory diagnostic. Its result is limited to fixed blocker/detail enums, a bounded count, schema, and timestamp.

Diagnostic 03 reported `list_session_id_quoted`. Local tests showed the main parser accepts valid balanced quote wrappers, while its diagnostic classifier labeled every quoted value the same way, including values outside the established ID alphabet. The updated classifier strips only a balanced wrapper in memory, then reports invalid shape or the next field mismatch without retaining any ID. The existing `[A-Za-z0-9_-]{1,64}` acceptance rule remains unchanged. AWS documentation calls the session ID a string and gives examples but does not establish a broader character regex, so this observation will not authorize widening the accepted alphabet. See [starting DCV sessions](https://docs.aws.amazon.com/dcv/latest/adminguide/managing-sessions-start.html) and [viewing DCV sessions](https://docs.aws.amazon.com/dcv/latest/adminguide/managing-sessions-lifecycle-view.html).

This route cannot create or close a DCV session, lock or unlock the desktop, install packages, change guest services or configuration, invoke SSM Run Command, reboot or replace the VM, change IAM, perform administrator SSO, or control the maintainer's local GUI. If its policy pin, marker, fresh preflight, EIC key push, SSH transport, or schema validation fails, it records only a fixed blocker and stops. The marker remains after completion or interruption; do not retry it. The diagnostic cannot authorize a guest change; fresh validated readiness and a separate native-operation review remain required.

## Preconditions and limits

- The pinned 08-13 operation review digest is `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55`.
- Diagnostic 03 and its preflight are immutable history; diagnostic 04 writes only the separate paths named in Plan 08-14.
- No intervening IAM/CloudFormation change or unresolved update is known. The local review pin cannot detect an out-of-band change after readback; stop if one is known or uncertain. AWS still enforces current Roles Anywhere, EIC, and SSM authorization.
- The operation uses the existing same-instance SSH grant and Roles Anywhere machine credentials. No administrator SSO refresh or new permission is in scope.
- The updated recovery parser self-test passed; the readiness/privacy suite passed 10 tests; the private SSH route suite passed 31 tests, including fixed-path, immutable-evidence, and one-shot marker coverage. Five changed Python modules parsed successfully, and both repositories' whitespace checks passed.

## Exact source binding

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `d1a8b6df58fb41f7a5733aca34d8171fc637fb0e3fcc7b092e48d6b7a099596b` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `eda1a3a66c784bfe3303c425e39568574244fa5c0953f9af44f5f713fa850e1a` |
| `../aws-personal/tests/test_phase8_ssh.py` | `729436cb091b9f9088bc5e47a7263d95a8f033711561736d339a5473836d7fb8` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `82dfc78c1eb84602af348cf716b33d409a45c7b97ca583e785f993a82a7147ad` |
| `tests/ubuntu-desktop-feasibility/private-session-readiness-test.py` | `78083c8296d6d913393f2b3dc8e8a8f09e021356d5a92fef0f0831de4a2b6475` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `e2e980cbebb3fa37c324340db4175fc096718c7d8d6f6f1aec881174f64c3714` |
| `08-14-PLAN.md` | `f2da9c0f63d1cbaa8732226ea23e83518c2e03df8c58b5f2c65e092d5f1fc269` |

## Review result

The code reviewer confirmed all seven hashes and the corrected classifier behavior: valid balanced wrappers normalize for analysis, malformed wrappers remain rejected, and the accepted ID alphabet is unchanged. The plan/operation reviewer confirmed the final plan/source binding, separate evidence paths, exclusive marker before cloud activity, fresh Roles Anywhere preflight, fixed remote command, and no guest mutation authority. Both reviewers ran no AWS, SSH, or guest operation.

## Result

The operation ran once at `2026-12-05T07:12:39Z`. Its fresh Roles Anywhere preflight was `ready`; the strict read-only diagnostic returned `status=blocked`, `blocker=dcv_inventory_invalid`, `detail=list_name_field_missing`, `session_count=0`. The preflight and diagnostic validate through their private and public validators. Its one-shot marker remains, and no guest or infrastructure mutation occurred.

The reviewed source bindings above are historical and match the exact code that produced this result. A later local parser change accepts the exact omitted optional-name segment and does not alter this record or authorize a retry.
