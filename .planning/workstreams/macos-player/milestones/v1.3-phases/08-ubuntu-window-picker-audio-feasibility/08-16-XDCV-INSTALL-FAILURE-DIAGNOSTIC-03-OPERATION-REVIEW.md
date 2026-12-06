---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-16"
operation: xdcv-install-failure-diagnostic-follow-up-03
reviewed: 2026-12-05T20:43:51Z
executed: 2026-12-05T20:45:17Z
status: executed-and-validated
target: original-phase8-ubuntu-vm
---

# Phase 8 Read-Only Install Failure Diagnostic 03

**Review verdict: READY for one read-only operation.** D8-21 and the existing D8-19/D8-20 direction authorize this distinct fixed diagnostic on the original VM without per-dispatch approval. It uses the existing Roles Anywhere machine credential and reviewed SSH-through-SSM path; administrator SSO, a permission update, ingress change, reboot, replacement, service/session change, or package change is not involved.

## Exact operation

After the local evidence gates below, run this command once from the LibFuturo checkout root:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-install-failure-diagnostic-follow-up-03
```

The helper must reserve only the unique diagnostic-03 marker, then perform a fresh exact-target EC2/SSM preflight before generating the ephemeral EIC key and opening the fixed `AWS-StartSSHSession` transport. A failed or unavailable preflight stops before SSH. Once reserved, the diagnostic marker is consumed even if the operation later blocks or fails; do not retry it.

The fixed root program is read-only. It inspects only `nice-xdcv` package state, `/usr/bin/Xdcv` state, bounded `dpkg --audit` output, and bounded apt/dpkg log context tied to install attempt 03. The SSH connector caps stdout and stderr while streaming (4 KiB each) and stops the child on overflow. The remote log reads are capped; only fixed package/status fields and the allowlisted apt failure enum are serialized. Raw command output, logs, paths, package lists, host identity, and session identifiers are not included.

It makes no package, APT index, service, session, Xorg, IAM, ingress, reboot, replacement-VM, or other guest change. It does not provide a general shell or use a local GUI. Follow the command with the two fixed validators only; they read immutable local evidence and dispatch nothing:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-preflight-xdcv-install-failure-diagnostic-follow-up-03
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-xdcv-install-failure-diagnostic-follow-up-03
```

If the validated diagnostic is blocked, stale, oversized, incomplete, or ambiguous, preserve its marker and evidence and choose the next action only from the sanitized result. No consumed package or diagnostic route is reused.

## Exact pre-operation gates

- The immutable install-03 package record validates as `blocked/apt_install_failed/mutation=unknown/apt_failure_class=unknown` (SHA-256 `4535d4a35b82aa1eed617dd9a041de600f55871ee83be739e88eff047568ab50`). Its readiness record validates as blocked on the `stop` branch (SHA-256 `898f220d867b543a7f2520cb61225c3e5c4b285a2eb432f32a156c428ac8d722`).
- The install-03 one-shot marker remains consumed and unchanged (SHA-256 `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`). Its regular-file, owner, mode, and no-symlink checks bind the UTC marker mtime used to prevent a previous apt transaction from being mistaken for attempt 03.
- The fresh diagnostic-03 marker, result, and preflight paths are all absent. The preflight and result are unique to this diagnostic.
- The local exact-evidence validator passed: reconciliation follow-up 04 is `exact`; install-03 preflight is `ready`; the install result and blocked readiness match the required route gate. A fresh target preflight is still required inside the operation immediately before SSH.
- No diagnostic-03 cloud, SSH, or guest operation has run.

## Execution result

The exact command ran once. Its fresh preflight validated `status=ready` (SHA-256 `92809701b17ae6ce433e4959b7e18c2b6b50ae7847ff79f338606ab946cb8219`). The immutable diagnostic validated as `status=observed`, `blocker=none`, `package_status=not_installed`, `xdcv_executable=missing`, `dpkg_audit=clean`, `apt_log_signal=no_package_match`, `dpkg_log_signal=no_package_match`, and `apt_failure_class=unknown` at `2026-12-05T20:45:17Z` (SHA-256 `54efbf9f71146945e4c6fd160fe72c4db38cfc6fc38a7f3a1498a716716101cc`). The one-shot marker is consumed (SHA-256 `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`); do not retry it. Both fixed validators passed. The result confirms the package is absent and dpkg is clean, but it does not explain attempt 03's APT failure. No package, service, session, Xorg, IAM, ingress, or VM mutation occurred.

## Reviewed source and verification

The independent deep source review is clean with zero findings; see [08-16-REVIEW.md](08-16-REVIEW.md). The reviewer's source hashes match the current files:

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `f153d61f5a983061ca593cccd4b349402862c5024b9134506b0876367121f823` |
| `../aws-personal/tests/test_phase8_ssh.py` | `37a156564c7dd12fb905854dfe9b3d22d57028e707a7a25d200d50c13664053d` |
| `08-16-PLAN.md` | `899ea5cd766c9e351bee5055f355c4a6d3bdcf37b1c055d32a524af7d64bf14a` |
| `08-16-REVIEW.md` | `fc8bf5f5af4190b7a106173ce53097be5450372828379cee6fd0040442bc2667` |

The route author reports 74 passing private helper tests, passing AST/whitespace checks, generated v1/v2 remote-program checks, bounded-capture checks, and regressions for incomplete or missing latest apt history plus stdout/stderr overflow. The independent reviewer made no source changes and ran no live operations.
