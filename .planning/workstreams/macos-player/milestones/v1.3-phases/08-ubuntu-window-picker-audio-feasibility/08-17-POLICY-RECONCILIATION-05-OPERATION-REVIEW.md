---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-17"
operation: policy-reconciliation-follow-up-05
reviewed: 2026-12-05T21:51:23Z
executed: 2026-12-05T21:52:16Z
status: executed-and-validated
target: original-phase8-ubuntu-vm-policy-scope
---

# Phase 8 Read-Only Roles Anywhere Policy Reconciliation 05

**Review verdict: EXECUTED AND VALIDATED.** This operation refreshed the exact Phase 8 template and SSH-role policy readback required by D8-18. The prior exact readback had aged beyond the five-minute freshness window. The fixed Roles Anywhere route was independently reviewed and run once; no SSO login or user action was required.

## Exact operation

After the exact source and operation reviews pass, run once from the LibFuturo checkout root:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --reconcile-policy-follow-up-05
```

Then validate the immutable result:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-policy-reconciliation-follow-up-05
```

The fixed command reserves its own mode-0600 one-shot marker before the read. It uses the existing Roles Anywhere credential process and approved read-only `cloudformation:GetTemplate`/role-policy-read grant, and writes only the allowlisted template/policy hashes, status, and credential-source enum. It does not use administrator SSO, make AWS writes, inspect guest state, open SSH, alter permissions, or change the VM. The result must validate as `status=exact`, `credential_source=rolesanywhere`, matching exact template digests, and installed exact SSH policy. If it is blocked or ambiguous, preserve the marker and result and do not run the diagnostic until a separately reviewed recovery route exists.

## Exact pre-operation gates

- The immutable install-03 result validates as `blocked/apt_install_failed/mutation=unknown/apt_failure_class=unknown`; SHA-256 `4535d4a35b82aa1eed617dd9a041de600f55871ee83be739e88eff047568ab50`.
- Install-03 readiness validates as blocked on the stop branch; SHA-256 `898f220d867b543a7f2520cb61225c3e5c4b285a2eb432f32a156c428ac8d722`.
- The immutable diagnostic-03 result validates as observed with package absent, Xdcv missing, clean dpkg, no matching apt/dpkg logs, and unknown prior apt failure; SHA-256 `54efbf9f71146945e4c6fd160fe72c4db38cfc6fc38a7f3a1498a716716101cc`.
- Its exact-target preflight validates ready; SHA-256 `92809701b17ae6ce433e4959b7e18c2b6b50ae7847ff79f338606ab946cb8219`.
- Existing one-shot markers for install 03 and diagnostic 03 remain consumed and immutable; each marker SHA-256 is `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`.
- The follow-up-05 result and marker are absent before dispatch. The apt-diagnostic-04 result, marker, and preflight are also absent.
- The existing follow-up-04 policy readback is exact but stale; it is not used to authorize the later diagnostic.
- The latest local full private helper suite passed 84 tests. It did not contact AWS, SSH, or the guest.

## Source fingerprints

These hashes bind the current fixed route, tests, and plan. Refresh this section if any source or plan changes before dispatch.

| File | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `177f379cdbf0c9474c92b8dd966e24a696df3f8c0d691e4d330a35c66bb65c7b` |
| `../aws-personal/tests/test_phase8_ssh.py` | `21076ea7d351d225dca1c18dec9e3f3124f4202685da3ff2db315dd027c34962` |
| `08-17-PLAN.md` | `8547b98c116020aa1bd9c9dd5a5d633d0e86032ae998fd9a50a87d11ae23249b` |
| `08-17-PLAN-CHECK.md` | `20f9c60d898e0babff9e842eee0e6ffc04b2290775270c4fbf76a8d06adc99e4` |

## Execution result

The exact read-only command ran once after source and operation review. Its validator returned `status=exact`; the record reports `credential_source=rolesanywhere`, `template_status=exact`, `ssh_policy_status=installed`, and matching template hashes at `2026-12-05T21:52:16Z` (SHA-256 `f47ef8c7d980b6494a523bc698aa3d9c40ea2b5ed17f90594ecd7833d780334d`). Its unique one-shot marker is consumed (SHA-256 `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`). The operation used Roles Anywhere only. It made no AWS writes, SSH connection, guest change, IAM change, or SSO login. The diagnostic route checks this exact record's freshness again before reservation and immediately before EC2/SSM preflight.

## Independent review

The helper and test hashes match the current source review. The fixed route checks the prior operation review, reserves its unique marker before AWS reads, uses the existing Roles Anywhere identity and read-only template/role-policy readback calls, validates the strict result, and writes only its fixed immutable evidence record. The diagnostic-04 route requires this result to be exact and no older than 300 seconds both before its own marker reservation and again before EC2/SSM preflight. The stale follow-up-04 readback is not used to authorize diagnostic-04. Its fresh result and the diagnostic-04 marker/result/preflight are absent at review time. No AWS, SSH, or guest operation was run by this reviewer.

_Independent review: READY for follow-up-05 only; diagnostic-04 still requires the fresh exact follow-up-05 record and its own operation review._
