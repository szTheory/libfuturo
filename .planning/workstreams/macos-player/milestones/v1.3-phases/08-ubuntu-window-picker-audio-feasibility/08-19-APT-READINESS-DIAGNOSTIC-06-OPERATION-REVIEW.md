---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-19"
operation: xdcv-apt-readiness-diagnostic-follow-up-06
reviewed: 2026-12-06T00:25:26Z
executed: 2026-12-06T00:25:26Z
status: executed-and-validated
target: original-phase8-ubuntu-vm
---

# Phase 8 APT Readiness Diagnostic 06

**Operation status: EXECUTED AND VALIDATED.** The exact reviewed command ran once under the maintainer's standing D8-19 authorization. The plan check had no blockers and the independent source review was clean for the fingerprints below. No per-dispatch approval was required.

## Exact command

The single invocation from the LibFuturo checkout root was:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-apt-readiness-diagnostic-follow-up-06
```

The command validates all consumed Plan 08-17/08-18 evidence and route-specific paths before it reserves the new guest marker. It validates the consumed Plan 08-18 policy record as historical exact evidence with its marker; it then obtains a separate Roles Anywhere readback for this operation and requires that readback to be exact and no more than 300 seconds old both before marker reservation and again immediately before target preflight.

The built-in preflight must bind to the original VM, confirm both EC2 health checks are healthy, and confirm a fresh SSM `Online` heartbeat. Only after those checks may the helper issue the already authorized, per-connection ephemeral EC2 Instance Connect key and open the existing private `AWS-StartSSHSession` tunnel. The EIC key and SSH host-key scratch files are temporary and removed when the connection closes.

## Guest boundary

The fixed guest program verifies Ubuntu 24.04, amd64, the installed DCV server version, and the official matching `nice-xdcv` archive/checksum. It downloads the bounded archive to a private temporary directory, validates it incrementally, verifies package identity and metadata with bounded subprocess output, checks storage and read-only package-manager locks, and runs only:

```text
apt-get --simulate --no-download --no-install-recommends --no-upgrade --no-remove install <verified-local-deb>
```

The guest does not install a package, update package indexes, add another package, change services/session/Xorg, write persistent APT caches, alter IAM/ingress, or change VM lifecycle. Both APT output streams and SSH transport output are bounded; only fixed schema fields and allowlisted status values may reach evidence. Temporary files are removed on every exit path. The helper does not provide a general shell.

## Pre-dispatch gates

The following current local validator commands were run read-only immediately before preparing this review. Blocked install/readiness/diagnostic records are the required predecessor values; all saved exact-target preflights are ready; Plan 08-18's stage result is complete; and its historical exact policy record is valid.

- `--validate-xdcv-install-follow-up-03`: expected `blocked/apt_install_failed`, `mutation=unknown` (validator exit 1).
- `--validate-readiness-after-xdcv-install-follow-up-03`: expected `blocked`, `candidate_branch=stop` (validator exit 1).
- `--validate-preflight-xdcv-install-follow-up-03`: `ready`.
- `--validate-xdcv-install-failure-diagnostic-follow-up-03`: `observed`, blocker `none`.
- `--validate-preflight-xdcv-install-failure-diagnostic-follow-up-03`: `ready`.
- `--validate-xdcv-apt-readiness-diagnostic-follow-up-04`: expected `blocked/diagnosis_failed`, `apt_plan=unknown` (validator exit 1).
- `--validate-preflight-xdcv-apt-readiness-diagnostic-follow-up-04`: `ready`.
- `--validate-xdcv-apt-stage-diagnostic-follow-up-05`: `observed`, `stage=complete`, blocker `none`.
- `--validate-policy-reconciliation-apt-stage-diagnostic-05`: historical record `exact` with consumed marker.
- `--validate-preflight-xdcv-apt-stage-diagnostic-follow-up-05`: `ready`.

All five new Plan 08-19 policy, marker, preflight, and result paths were absent before dispatch. The helper repeated every predecessor and freshness gate internally. After dispatch, the route-specific policy record, target preflight, result, and both consumed markers exist and validate.

The ten predecessor evidence records were fingerprinted immediately before dispatch; all ten SHA-256 values still match after dispatch:

| Record | SHA-256 |
|---|---|
| install-03 result | `4535d4a35b82aa1eed617dd9a041de600f55871ee83be739e88eff047568ab50` |
| install-03 readiness | `898f220d867b543a7f2520cb61225c3e5c4b285a2eb432f32a156c428ac8d722` |
| install-03 preflight | `14396c96abec01993a9eb8e2e53183eb55443ab4b3a4d43da5c29559915903e0` |
| diagnostic-03 result | `54efbf9f71146945e4c6fd160fe72c4db38cfc6fc38a7f3a1498a716716101cc` |
| diagnostic-03 preflight | `92809701b17ae6ce433e4959b7e18c2b6b50ae7847ff79f338606ab946cb8219` |
| diagnostic-04 result | `3cccbf3903a3957e4e8ea2477a5d43a224864080de48189d00ad29f0f3050b52` |
| diagnostic-04 preflight | `7b8ac50874b2c0d8fd4dd2d6b7004cd7e2f62f8e2176607f25ad8d658cda4623` |
| diagnostic-05 result | `065271e20a7180812666218d87fdef01cb30f6333f741d7e6357eda5012045de` |
| diagnostic-05 preflight | `3f62cfd6b6f9b2462efd6b403910ce8db2de7d8bfedabe475d8fd3b231a9fa56` |
| diagnostic-05 policy readback | `d4b650f0f77dcc50313d020da6cf51c33354c96015db1d7b68241a1a86c34bf3` |

## Source and plan identity

| File | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `8e95b9cb9d9d8eea769a7c8a38383931006df91ddd5e7b9425b1fc90e1cc3184` |
| `../aws-personal/tests/test_phase8_ssh.py` | `f77fe79ef48fb5aeed6ecb285385e3abd93d3b9fc30f665d92f359ed5a5b8c84` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv.py` | `c677a3835a5d6a249e5e7329c02d50b10cd085a6d45ea3b9595165d702c9d39f` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv-test.py` | `d922e3a363d77fb2f027c2b40c751369dc28726f28c38557c873da3686785ef2` |
| `08-19-PLAN.md` | `ed12f446e41cfaa20669e5031e66c9e6c3f83ca78245b961099b09537f78c4a4` |
| `08-19-PLAN-CHECK.md` | `88fe7123ead066fca810f235a4d03a5ddb18c0c1ff14a508b66866c9f88002c5` |
| `08-19-REVIEW.md` | `3cc8551e7173d1b27a9962c2676192767a9a4d95799bcc782b55fb5ae552dbbf` |

The focused private helper suite passed 98 tests, the full private helper suite passed 190 tests, and the installer suite passed 15 tests. AST parsing, generated guest compilation (37,641 bytes), static no-mutation checks, and whitespace checks passed. All ten predecessor validators returned their expected fixed values; blocked predecessors returned exit 1 as designed. The plan check is blocker-free with one 14-file scope warning, and the independent deep source review is clean.

## Execution result

The command exited 0 and returned `status=ready`, `stage=complete`, `blocker=none`, `package_status=not_installed`, `package_version=2026.0.715-1`, `server_version=2026.0.25174-1`, `apt_plan=only_nice_xdcv`, `apt_failure_class=none`, `output_status=within_limit`, and `storage_headroom=sufficient`. The vendor archive SHA-256 is `4694071af44270952e375aceeddf402e90aaa110b2c586ae973aa3e503d907e7`; the verified `.deb` SHA-256 is `228a8c87f22a83675f24f8e1815249715e81ac51a58d2321198e309faac16f0b`. The simulation did not install the package or update indexes.

The policy record is `exact` (`observed_at=2026-12-06T00:24:14Z`, SHA-256 `1f1f31a413d266c8c70a43ea4952d879b58e3e7e17e21c51b79db5de77e2dfd6`). The original-target preflight is `ready` (`observed_at=2026-12-06T00:25:08Z`, SHA-256 `85593e8ae2aa2333c31dc44b3e792a45b069645892eeca492bb27da2643ac0ef`). The immutable result is SHA-256 `4409baaa20cfa62da2a52e5c911bd0539c2ecddfaa539f92b4d461941af3a15b`. Both one-shot markers are consumed (SHA-256 `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`).

The ten predecessor hashes above are unchanged. No package, package index, service, session, Xorg, IAM, ingress, or VM lifecycle state was changed.

## Post-operation validation

Immediately after the single invocation, all three local validators exited 0: the policy record is exact, the target preflight is ready, and the v2 result validates as ready at stage complete. A blocked stage result would also be a valid diagnosis if it passed the schema and corresponding stage/blocker invariants.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-policy-reconciliation-apt-readiness-diagnostic-06
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-preflight-xdcv-apt-readiness-diagnostic-follow-up-06
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-xdcv-apt-readiness-diagnostic-follow-up-06
```

Do not retry this route if any one-shot marker is consumed or the outcome is ambiguous. Preserve all existing evidence and record only sanitized fields. A ready simulation does not install anything; package installation remains a separate reviewed fixed route within the existing package authorization.

_Independent source review: clean. The one authorized operation ran once and its three validators passed._
