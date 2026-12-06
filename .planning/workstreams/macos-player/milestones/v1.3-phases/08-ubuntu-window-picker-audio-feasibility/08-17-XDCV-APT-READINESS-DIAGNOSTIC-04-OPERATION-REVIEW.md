---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-17"
operation: xdcv-apt-readiness-diagnostic-follow-up-04
reviewed: 2026-12-05T21:55:00Z
executed: 2026-12-05T21:55:54Z
status: executed-and-validated
target: original-phase8-ubuntu-vm
---

# Phase 8 Read-Only APT Readiness Diagnostic 04

**Review verdict: EXECUTED AND VALIDATED.** The source review is clean and the plan check found no blockers. The unique follow-up-05 Roles Anywhere result was exact and fresh when dispatch began. This fixed read-only diagnostic ran once, passed both evidence validators, and blocked before APT simulation with `diagnosis_failed`. No package installation occurred.

## Exact operation

After all listed pre-operation gates pass, run this command once from the LibFuturo checkout root:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-apt-readiness-diagnostic-follow-up-04
```

The helper requires the exact follow-up-05 policy record to remain no older than five minutes immediately before consuming this diagnostic's unique marker and again immediately before fresh EC2/SSM preflight. Preflight must pass on the original running VM, both EC2 checks must be healthy, the SSM heartbeat must be online and fresh, and the agent version must meet the bound minimum before EIC key creation and SSH-through-SSM. The EIC key is ephemeral and the connection uses the fixed `AWS-StartSSHSession` document. A local or transport failure after reservation consumes this diagnostic; do not retry it.

The guest program reads only the installed DCV/package state and the checksum-verified matching vendor package in a temporary directory, checks bounded storage headroom, holds shared read-only POSIX apt/dpkg record locks, and invokes only exact `apt-get --simulate --no-download` dependency planning with persistent cache generation disabled. It does not install packages, update indexes, or change guest services, sessions, Xorg, IAM, ingress, VM lifecycle, or persistent guest state. Output is capped and sanitized; temporary files are removed.

After dispatch, validate only the fixed records:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-preflight-xdcv-apt-readiness-diagnostic-follow-up-04
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-xdcv-apt-readiness-diagnostic-follow-up-04
```

## Exact pre-operation gates

- Install-03 result is immutable and validates blocked with `apt_install_failed`, `mutation=unknown`, and `apt_failure_class=unknown`; SHA-256 `4535d4a35b82aa1eed617dd9a041de600f55871ee83be739e88eff047568ab50`.
- Install-03 readiness is immutable and blocked on `stop`; SHA-256 `898f220d867b543a7f2520cb61225c3e5c4b285a2eb432f32a156c428ac8d722`.
- Diagnostic-03 result is immutable and confirms package absent, Xdcv missing, clean dpkg, no matching apt/dpkg logs, and unknown failure class; SHA-256 `54efbf9f71146945e4c6fd160fe72c4db38cfc6fc38f7a3f1498a716716101cc`.
- Diagnostic-03 exact-target preflight is ready; SHA-256 `92809701b17ae6ce433e4959b7e18c2b6b50ae7847ff79f338606ab946cb8219`.
- Install-03 and diagnostic-03 markers remain consumed and unchanged; their fixed marker-content digest is `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`.
- Diagnostic-04 marker, result, and preflight paths are absent before dispatch.
- Follow-up-05 policy readback validates exact with `credential_source=rolesanywhere`, `template_status=exact`, `ssh_policy_status=installed`, and matching template hashes at `2026-12-05T21:52:16Z`; SHA-256 `f47ef8c7d980b6494a523bc698aa3d9c40ea2b5ed17f90594ecd7833d780334d`. Its one-shot marker is consumed and immutable; SHA-256 `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`.
- The route enforced the readback's five-minute age before diagnostic reservation and again immediately before SSH preflight. The independent source review is clean with zero findings; the plan review found no blockers. The latest local private helper suite passed 84 tests, including the contradictory-result and policy-freshness gates.

## Source fingerprints

| File | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `177f379cdbf0c9474c92b8dd966e24a696df3f8c0d691e4d330a35c66bb65c7b` |
| `../aws-personal/tests/test_phase8_ssh.py` | `21076ea7d351d225dca1c18dec9e3f3124f4202685da3ff2db315dd027c34962` |
| `08-17-PLAN.md` | `8547b98c116020aa1bd9c9dd5a5d633d0e86032ae998fd9a50a87d11ae23249b` |
| `08-17-PLAN-CHECK.md` | `20f9c60d898e0babff9e842eee0e6ffc04b2290775270c4fbf76a8d06adc99e4` |
| `08-17-REVIEW.md` | `af1dfe934214781050823bf895f30587d1091fff198bd5ccd85e5a15053d354f` |
| `08-17-POLICY-RECONCILIATION-05-OPERATION-REVIEW.md` | `6ae6632cd375be7ff3219f60e5b3d6994461ae50d5046580e82e836da8443ff1` |

## Execution result

The diagnostic command ran once at `2026-12-05T21:55:54Z`. Its fresh exact-target preflight validated `ready` (SHA-256 `7b8ac50874b2c0d8fd4dd2d6b7004cd7e2f62f8e2176607f25ad8d658cda4623`). The immutable result validated as `blocked/diagnosis_failed` with `server_version=2026.0.25174-1`, package state and hashes unknown, `apt_plan=unknown`, `apt_failure_class=not_applicable`, and `output_status=not_run` (SHA-256 `3cccbf3903a3957e4e8ea2477a5d43a224864080de48189d00ad29f0f3050b52`). The one-shot marker is consumed (SHA-256 `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`); do not retry this route.

The result shows the APT simulation did not start. No package, service, session, Xorg, IAM, ingress, or VM lifecycle mutation occurred. It does not provide a new package-state observation. The fixed remote program uses a temporary directory and cleanup path; the result did not report a cleanup failure. The underlying exception was intentionally not serialized and remains to be localized by a distinct reviewed read-only diagnostic.

A valid `apt_plan=only_nice_xdcv` result was not produced, so no package mutation follows from this operation.

## Independent operation review

At `2026-12-05T21:55:00Z`, the referenced follow-up-05 record was present with the stated digest, `status=exact`, `credential_source=rolesanywhere`, matching template hashes, and `ssh_policy_status=installed`. Its observation at `2026-12-05T21:52:16Z` was 164 seconds old, within the 300-second gate. The diagnostic-04 marker, result, and preflight paths were absent. I confirmed the helper checks this exact follow-up-05 record before reservation and again immediately before fresh target preflight, and that the operation's source/test/plan/review fingerprints match the current files. The package operation remains read-only and bounded as documented. No tests, AWS calls, SSH sessions, or guest commands were run by this reviewer.

_Independent operation review: READY for the fixed diagnostic command while the helper's freshness gate continues to pass._
