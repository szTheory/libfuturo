# Phase 8 Service-State Diagnostic 01 Operation Review

**Status: PASS for one invocation under the exact bindings below.** Independent review checked this pre-dispatch artifact at SHA-256 `033d1eba7b0918f23b29b707fe81a41a295650f3412c7f827d07259b312aa62b`; all listed source and evidence hashes matched. No live operation had run at review time.

## Exact operation

After the independent review passes, run this command once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --dcv-service-state-diagnostic-01
```

The helper reserves a distinct owner-only marker, performs a fresh Roles Anywhere preflight against the already bound Ubuntu VM, pushes one ephemeral ED25519 key through the existing EC2 Instance Connect route, and opens one SSH connection through the reviewed `AWS-StartSSHSession` document. The remote program runs exactly these four read-only commands as the ordinary `ubuntu` user:

```text
systemctl is-active gdm3
systemctl is-enabled gdm3
systemctl is-active dcvserver
systemctl is-enabled dcvserver
```

It records only the four allowlisted result enums, a UTC timestamp, and an overall status. `active`/`inactive` and `enabled`/`disabled` are the exact states accepted by the installer snapshot. Other recognized systemd states, missing output, timeout, command failure, and return-code mismatches are reported as a blocked diagnostic. Unrecognized output is reduced to `other`. Raw stdout/stderr, machine identity, session identity, and credentials are not retained.

This operation does not use `sudo`, SSM Run Command, `SSM-SessionManagerRunShell`, package tools, shell arguments from outside the fixed program, service controls, Xorg/GDM changes, session controls, reboot, or GUI automation. No package is installed. The already consumed package attempt remains immutable and must not be retried under its D8-17 one-shot authorization.

The one-shot marker is reserved before cloud activity. If preflight, EIC, SSH, or result validation fails, the bounded operation is consumed and its fixed blocked result is retained; do not rerun it. A later package operation requires its own reviewed and explicitly authorized scope.

## Trigger and preserved evidence

The D8-17 package command ran once and stopped at `service_state_unavailable` with `mutation=not_started`. Its immutable result SHA-256 is `74e7de42c00cb664f16579f64b1582c017cf6e776221ef2bb38fa4c3acc0508b`; its consumed marker SHA-256 is `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`. The preflight was ready (`a02c6cda26d1ec748f1e2cc945a8213ca16e86488540f52ed5744a74be431acc`); the package/readiness result is `a1aa5524a58bd51939a401edc0fc85af3da9d868959d4f76efd68bc2af9a0d0f`. These records remain unchanged.

## Exact source binding

| Source | SHA-256 |
|---|---|
| `08-14-PLAN.md` | `54b568fd92d1c58eb1af4d292d6144d58bdc7dc1502ca16a37c385645da1eb43` |
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `25425c9729152d0de4f4831049a08ff97b11741341b95c8004aa0397d90ddf96` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `6939d18296f99112a513f33a11e13fa8b9cf971de35751f32750290ce538195f` |
| `../aws-personal/tests/test_phase8_ssh.py` | `c78ee557f5edfb3fa4ac38526bdbed70bcfb0a0a63a67201f381fafaa14c0901` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv.py` | `43b28586e81c38cac40907cdf2a5927c3a5f4dba7d4190d6fe07e77c745adc23` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv-test.py` | `157dfb3fb28eccbf5c4fcd55310de344836b1eb1d7419fdfba18675f4a374a70` |
| `08-13-OPERATION-REVIEW.md` (existing SSH grant route) | `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55` |
| `08-14-RECONCILIATION-FOLLOW-UP-02-OPERATION-REVIEW.md` | `4dd1f64edc971b7cb7a1b2c50b9c239497a141574f05aa1d55a7bcfefe5a81c1` |
| `08-14-XDCV-INSTALL-01-OPERATION-REVIEW.md` (consumed package operation) | `f4fe56b71e4deae9aeed08ab6ba4eecddd12ee98e3e551ffac66b1c51cac7013` |

The follow-up-02 reconciliation result is preserved separately at SHA-256 `9e4effdefc955f4cd1f9d938e261e55a68430d53fd66248272bff0b38ac0f36c`. It was exact for the package operation; the diagnostic still performs its own fresh target/health/heartbeat preflight. No CloudFormation, IAM, SSO, or permission change is part of this operation.

## Required independent review

Review the exact source hashes above and confirm:

1. The remote program contains only the four fixed `systemctl` reads, runs without `sudo`, and persists only the fixed schema.
2. The preflight and connection are bound to the same target and approved SSH document, with no SSM shell or public ingress.
3. The marker and result paths are distinct from all prior attempts and immutable evidence.
4. The offline tests prove output redaction, command allowlisting, state/return-code handling, fixed preflight, and one-shot behavior.
5. The operation cannot install packages or change service, desktop, or session state.

The reviewer must not run AWS, EIC, SSH, or guest commands. Update this artifact with the independent verdict and final hash check before dispatch.

## Independent review result

`phase8_ssh_review` returned **PASS** against the exact pre-dispatch artifact hash above. It confirmed the four fixed read-only `systemctl` queries, ordinary `ubuntu` execution without `sudo`, exact target and fresh preflight, one-shot reservation before network activity, and sanitized allowlisted results. It found no concrete blocker and ran no tests or live operations. The orchestrator's local focused suite passed 52 tests and both worktree `git diff --check` commands passed before this review was recorded.

## Execution result

The exact reviewed command ran once at `2026-12-05T17:48:16Z`. At dispatch, this artifact's SHA-256 was `789a33a631b5286b8672c5ced73b3f4614bb0f4fc46bf45e5491ca943c1c4b49`, the plan hash was `54b568fd92d1c58eb1af4d292d6144d58bdc7dc1502ca16a37c385645da1eb43`, and the private SSH helper, Roles Anywhere helper, and SSH test hashes matched the source table.

The fresh preflight validated as ready. The guest result was `status=blocked blocker=service_state_unavailable`; the four returned enums were `gdm3_active=inactive`, `gdm3_enabled=alias`, `dcvserver_active=active`, and `dcvserver_enabled=enabled`. Evidence hashes: preflight `86b679b2971a49652686df1ea21320b31e560ff53fdd71d9bff425277edfcaf9`; diagnostic result `f8b1c7c04d18b90aae92ae3f82ebda06c3ad010c87cc66ec2515b55206dc072b`; consumed marker `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`. The private validator accepted the record and returned nonzero because the diagnostic is intentionally blocked. The operation made no package, service, session, or desktop change. The separate D8-17 package marker remains consumed and that command must not be retried.

Systemd's `systemctl is-enabled` documentation defines `alias` as a unit name that is a symlink to another unit file and lists exit status 0. This is a valid, observable unit state; the package guard should record and compare it before/after installation rather than treating it as unavailable ([systemctl manual](https://freedesktop.org/software/systemd/man/latest/systemctl.html), `is-enabled` output table).
