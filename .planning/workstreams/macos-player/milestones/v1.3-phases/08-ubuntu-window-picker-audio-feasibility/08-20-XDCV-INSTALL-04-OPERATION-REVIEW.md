---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-20"
operation: xdcv-install-follow-up-04
reviewed: 2026-12-06T01:17:22Z
executed: 2026-12-06
status: blocked-before-guest-access
target: original-phase8-ubuntu-vm
---

# Phase 8 DCV-matched Xdcv install 04

**Operation status: BLOCKED BEFORE GUEST ACCESS.** The reviewed command ran once and exited 1 at `policy_reconciliation_not_exact`. The saved Roles Anywhere readback is `blocked/reconciliation_failed`; both template and SSH policy status are `unknown`. The policy readback marker is consumed. The install marker, target preflight, package result, and desktop readiness record are absent. The helper stopped before contacting the guest or installing the package.

## Exact command

Run once from the LibFuturo checkout root:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --install-nice-xdcv-follow-up-04
```

The helper first verifies the consumed Plan 08-19 chain, then obtains a unique Roles Anywhere policy readback no older than 300 seconds. It validates that readback before reserving the install marker and again immediately before original-target preflight. The preflight requires the original VM, both EC2 health checks healthy, and a fresh SSM `Online` heartbeat. Only then may it send a per-connection ephemeral EC2 Instance Connect key and use the existing private SSH session route. There is no SSO, GUI, public ingress, IAM update, reboot, or VM replacement in this operation.

## Guest boundary

The sole permitted package is the official DCV-matched `nice-xdcv` version `2026.0.715-1` for server version `2026.0.25174-1`. The fixed guest program independently verifies the Ubuntu release and architecture, downloads and checksum-verifies the official archive, checks package control scripts and payload paths, confirms the package is absent, and reruns the exact APT simulation. It installs only the verified local `.deb` using `--yes --no-download --no-install-recommends --no-upgrade --no-remove`; it does not update package indexes or request another package. Any package-plan, checksum, metadata, freshness, or readiness mismatch records a blocker and stops.

Plan 08-19 recorded `nice-xdcv` absent. Therefore install-04 accepts only a result proving this invocation installed the package. A matching-version `already_installed` result fails the operation validator because it skips the required install and invariant checks. The helper separately records strict fresh desktop readiness; that result does not constitute native window, picker, event-loop, or audio acceptance and does not select SDL.

## Pre-dispatch checks

- Focused private helper suite: 103 tests passed.
- Full private helper suite: 195 tests passed.
- Guest installer safety suite: 16 tests passed, including a child-process timeout cleanup check.
- Independent source review: clean, no blockers. It confirmed bounded SSH capture, process-group cleanup, strict install status, actual Plan 08-19 predecessor validation in the dispatch regression, exact fresh-policy ordering, and duplicate-dispatch refusal.
- `--validate-prior-policy-review`: valid.
- `--validate-prior-xdcv-install-chain-follow-up-04`: ready.
- All six install-04 result, marker, readiness, target-preflight, policy-record, and policy-marker paths are absent.

The 13 consumed predecessor result records were fingerprinted before dispatch. Recompute these hashes after the operation and verify they remain unchanged:

| Record | SHA-256 |
|---|---|
| install-03 result | `4535d4a35b82aa1eed617dd9a041de600f55871ee83be739e88eff047568ab50` |
| install-03 readiness | `898f220d867b543a7f2520cb61225c3e5c4b285a2eb432f32a156c428ac8d722` |
| install-03 preflight | `14396c96abec01993a9eb8e2e53183eb55443ab4b3a4d43da5c29559915903e0` |
| diagnostic-03 result | `54efbf9f71146945e4c6fd160fe72c4db38cfc6fc38a7f3a1498a716716101cc` |
| diagnostic-03 preflight | `92809701b17ae6ce433e4959b7e18c2b6b50ae7847ff79f338606ab946cb8219` |
| diagnostic-04 result | `3cccbf3903a3957e4e8ea2477a5d43a224864080de48189d00ad29f0f3050b52` |
| diagnostic-04 preflight | `7b8ac50874b2c0d8fd4dd2d6b7004cd7e2f62f8e2176607f25ad8d658cda4623` |
| stage-05 result | `065271e20a7180812666218d87fdef01cb30f6333f741d7e6357eda5012045de` |
| stage-05 policy readback | `d4b650f0f77dcc50313d020da6cf51c33354c96015db1d7b68241a1a86c34bf3` |
| stage-05 preflight | `3f62cfd6b6f9b2462efd6b403910ce8db2de7d8bfedabe475d8fd3b231a9fa56` |
| diagnostic-06 result | `4409baaa20cfa62da2a52e5c911bd0539c2ecddfaa539f92b4d461941af3a15b` |
| diagnostic-06 policy readback | `1f1f31a413d266c8c70a43ea4952d879b58e3e7e17e21c51b79db5de77e2dfd6` |
| diagnostic-06 preflight | `85593e8ae2aa2333c31dc44b3e792a45b069645892eeca492bb27da2643ac0ef` |

## Reviewed source identity

| File | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `fb643cc16d50ba7ef954fe13a055f33d56a417cf7b65c84c0af1de35571cb8f7` |
| `../aws-personal/tests/test_phase8_ssh.py` | `5c106e63ea213a2cd8a025e98e4cf8daaaf8361bb78d36ecaab39565dba85cce` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv.py` | `e9245874175d5d7b07d08cbd5c8409d39f57951f56546976e45c7bd9d3d65d9d` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv-test.py` | `1ce05a39939a1cc8b93b24a02f711c1105450a14e4ada1255431e0bbc68d1776` |
| `08-20-PLAN.md` | `24cfda03cb76db968e74b4fd83c9ecc0c4e97a3e3c65e5ec585a3f4fce3b2e53` |
| `08-20-PLAN-CHECK.md` | `1b127f2b79032be39e057d7704df9fb0e6aa6add47d8f141f844de7f0163d040` |
| `08-20-REVIEW.md` | `8d98693b3ade29f3b45e7cf0108d03fc99e9059335d899356f064f1dbac0b62e` |

## Execution and result

The separate read-only follow-up returned `exact / none / exact / installed` using the same Roles Anywhere credential and policy read path. It performed no guest operation and did not write to any route evidence path. The original failure has no recorded underlying exception stage. This follow-up confirms the expected policy can be read again and that no administrator action or policy change is indicated. A new install operation requires its own evidence paths, review, fresh policy readback, and target preflight.

The helper consumes unique markers before any corresponding remote request. Do not rerun if the install marker is consumed or the command result is ambiguous. Immediately after the single invocation, run all three route validators:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-xdcv-install-follow-up-04
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-readiness-after-xdcv-install-follow-up-04
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-preflight-xdcv-install-follow-up-04
```

Record only the sanitized result fields, route markers, validator statuses, hashes, and remaining blocker. Preserve all predecessor fingerprints and do not retain raw guest or cloud output. If the exact package install and fresh readiness validate, continue directly to Plan 08-14 Task 4's reviewed native feasibility route. Otherwise, retain the immutable blocker and leave native acceptance pending.
