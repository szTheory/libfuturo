# Phase 8 Roles Anywhere Reconciliation Follow-up 04 Operation Review

**Status: PASS.** This is a fixed, read-only reconciliation on the already configured Roles Anywhere identity and original Phase 8 VM binding. The maintainer authorized continuing the bounded Phase 8 scope without per-dispatch approvals. This operation performs no IAM, CloudFormation, S3, guest, package, service, session, or VM writes.

## Exact operation

Run the unique route once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --reconcile-policy-follow-up-04
```

Then validate its immutable result:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-policy-reconciliation-follow-up-04
```

The route first rejects any existing result, symlink, or consumed marker, then atomically reserves the unique follow-up-04 marker before cloud reads. Its credential source is the preconfigured Roles Anywhere process; it does not use administrator SSO. Reconciliation validates the caller identity, the original instance binding, the installed exact-instance SSH permission, and the deployed stack template against the expected fixed template. It records only fixed status fields and SHA-256 values. It does not call the stack update path.

The subsequent install operation may proceed only when this record validates as `status=exact`, is at most 300 seconds old, and is no more than 60 seconds in the future. An absent, invalid, stale, or blocked result consumes this reconciliation route and stops the sequence. Never rerun follow-up 04 or overwrite its result.

## Source and evidence bindings

| Source | SHA-256 |
|---|---|
| `08-15-PLAN.md` | `d1ae96896fe5da47fe25d1ac78da5a44cb218c824c69dffd9bfef5c882386d96` |
| `08-CONTEXT.md` | `53b4a13ff5f2a37519d15bb14f41fdff02cf57b5b1cb9ee571d8735adbb4fb83` |
| `08-15-REVIEW.md` | `33ce180c0ee93d55263e05d62a18f0ea4e306529692bb557d278281ef15e6fb4` |
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `4cefc72409e23b92dc2cba219cc3cc1764f050ddc8225bdb0a4fb50fad9b97f4` |
| `../aws-personal/tests/test_phase8_ssh.py` | `e44aa4a757ad90db3e2bcabc6599e0000b473a750666f86ad4e4eba59c5551b5` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv.py` | `44aa686a507c37a6009bd79771202c921f54d8a9efbdaed529a3410fa5d0c47b` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv-test.py` | `abf1568cfab4487e8c48c4cb5c722db9be4900e1b215f8dc5aad126adbc0328f` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `e358b212bb410f0eb461c89b57e8f3e36f044cd9d73c2c1eb03197eeaf71f4a4` |
| `08-13-OPERATION-REVIEW.md` (existing SSH grant) | `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55` |
| `08-14-XDCV-INSTALL-FAILURE-DIAGNOSTIC-02-OPERATION-REVIEW.md` | `699e9d33a4e1b0104896b7b68d9de0ad1bf4ce1a279c4d24e1fd2fe01ab0d225` |

## Offline verification

- Private SSH helper: 68 tests passed, including the immutable one-shot route, source gates, exact target, and reconciliation age checks.
- Private recovery helpers: 13 tests passed.
- Installer and public validators: 11 tests passed, including legacy v1 compatibility, v2 failure enums, raw-output exclusion, and consistent APT mutation states.
- Public preflight passed with `aws_called=false`, `network_used=false`, and `gui_launched=false`.
- `git diff --check` is clean for the scoped implementation and planning files.

No AWS, SSH, or guest operation was run while reviewing this route. Result and marker paths are unique and fixed in the helper; the actual operation outcome is appended after the single read.

## Execution result

The route ran once through Roles Anywhere at `2026-12-05T19:52:49Z` and returned `status=exact`, `template_status=exact`, and `ssh_policy_status=installed`. The validator passed. Result SHA-256: `b92148b4eee715c9041bd9138e93d68e6d9bb5958dd32ad2f25088f4341b84b3`; consumed marker SHA-256: `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`. The read-only route made no AWS or guest changes.
