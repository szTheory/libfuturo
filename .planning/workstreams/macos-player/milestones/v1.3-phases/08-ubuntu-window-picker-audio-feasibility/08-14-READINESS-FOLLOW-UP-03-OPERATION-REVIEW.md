# Phase 8 Plan 08-14 Readiness Follow-up 03 Review

**Status: APPROVED for one read-only readiness-follow-up-03 observation. No operation has run yet.**

## Exact proposed operation

After independent source and operation review, run the private helper exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --session-readiness-follow-up-03
```

The helper validates the pinned 08-13 operation review, atomically reserves a distinct mode-0600 `.started` marker before cloud activity, and performs a fresh Roles Anywhere target/health/heartbeat preflight into a separate immutable evidence path. Only if that gate passes does it push one ephemeral EIC key to the already-bound instance and open one SSH connection through the reviewed `AWS-StartSSHSession` document. The guest runs the strict read-only readiness inspection and writes a separate immutable record containing only fixed status, blocker, branch, counts, and enums.

This operation cannot create/close a DCV session, lock/unlock the desktop, install packages, change guest services/configuration, invoke SSM Run Command, reboot or replace the VM, change IAM, perform administrator SSO, or control the maintainer's local GUI. If the pin, marker, preflight, EIC push, SSH transport, or schema check fails, it records only a fixed blocker and stops. An interrupted or ambiguous attempt consumes its marker; do not retry it. A valid `blocked` readiness record remains a stop for Task 3; only a fresh validated `ready` record and a separate native-operation review can authorize further work.

## Compatibility decision

Diagnostic 04 returned `list_name_field_missing`. The diagnostic establishes only that the list line lacked a `name:` field. AWS documents `--name` as required when creating a session, and `dcv set-name --none` removes an existing name. The local parser now accepts the exact line with the entire trailing name segment omitted and normalizes the unused name field to empty. The quoted ID, owner, type, delimiters, subsequent `describe-session` ID/owner/type cross-check, and all readiness gates remain strict. No additional DCV list formats are accepted. See [starting sessions](https://docs.aws.amazon.com/dcv/latest/adminguide/managing-sessions-start.html) and [managing session names](https://docs.aws.amazon.com/dcv/latest/adminguide/managing-session-name.html).

## Preconditions and limits

- The pinned 08-13 operation review digest is `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55`.
- Diagnostic 03/04, readiness follow-up 02, and all earlier records remain unchanged. This route writes only its own preflight, readiness, and marker files.
- No intervening IAM/CloudFormation change or unresolved update is known. The local pin cannot detect out-of-band changes since readback; stop if one is known or uncertain. AWS still enforces current Roles Anywhere, EIC, and SSM authorization.
- This operation uses the existing same-instance SSH grant and Roles Anywhere machine credentials. It needs no administrator SSO or new permission.
- The strict parser self-test passed; the readiness/privacy suite passed 10 tests; the private SSH route suite passed 32 tests, including the fixed readiness-03 preflight path, immutable evidence, and one-shot marker checks. Five changed Python modules parsed successfully, and both repositories' whitespace checks passed.

## Exact source binding

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `9cd16ed11d4af92a66e81a342fe5531afe7fb593c4170dfa6ad4d761f378ca1e` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `eda1a3a66c784bfe3303c425e39568574244fa5c0953f9af44f5f713fa850e1a` |
| `../aws-personal/tests/test_phase8_ssh.py` | `42ac6c4d7bb71414104c21d2dba9ad00cb2a14b902e0b0783015550a458c5e71` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `abf89d1da2d14a86ebe2791e811c3339413a95e9219596704d9635f6b0b15a7f` |
| `tests/ubuntu-desktop-feasibility/private-session-readiness-test.py` | `f08c82f217363ac6507a9d13e47189f5a1b51ef3b8efc63bc7df866bde8f50b1` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `a21e2c25b1e3baaf3f950fb3880c460c9c340cd4a41f62c3e343f2f67ee6ac3b` |
| `08-14-PLAN.md` | `9e42da91f0e4d195cb30f4b20c61197d4d8e4bcef6c30af35f12c712b4ab3e9d` |

## Review result

Approved on 2026-12-05 after independent plan/operation, code-path, and SSH-boundary reviews. All tabled source hashes and the corrected Plan 08-14 hash were confirmed. Reviewers confirmed the fresh Roles Anywhere preflight, exact same-instance SSH binding, one-shot marker before cloud activity, separate immutable sanitized outputs, strict parser compatibility, and guest read-only boundary. The command uses one ephemeral ED25519 EIC key and invokes only `sudo -n python3 -` for read-only DCV/logind/package-capability inspection. It stops before key push/SSH when preflight fails. No AWS, SSH, or guest commands were run by reviewers.

The plan now includes the private readiness validator, which returns nonzero for a valid blocked record, and explicitly requires a fresh `status == ready` before Task 3.

## Result

The fixed readiness-follow-up-03 cloud/SSH observation ran exactly once at `2026-12-05T07:34:56Z`. Its fresh preflight validated `ready`; the private readiness validator and public schema validator accepted the record, and readiness itself returned blocked: `virtual_session_support_unknown`, with one idle Ubuntu-owned console, zero active graphical logind sessions, and Xdcv unknown. The sanitized readiness record SHA-256 is `5bcb55e0e5056cc2a8c1b971dfab02640b9bd48ab3c065fce34119d8acbf9c37`; the preflight record SHA-256 is `da92c278de0c1b6e8ea2daae234545845dceb719027198ef91b1d73348518c72`. Both files and the consumed marker are mode 0600. No guest state changed. Task 3 did not run because `status != ready`; SDL remains unselected.

The next authorized implementation step is a separately reviewed fixed read-only Xdcv package/binary diagnostic. The current exact package allowlist remains unchanged.
