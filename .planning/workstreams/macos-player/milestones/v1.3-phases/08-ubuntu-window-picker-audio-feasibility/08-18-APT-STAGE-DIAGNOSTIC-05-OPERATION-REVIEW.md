---
phase: 08-ubuntu-window-picker-audio-feasibility
plan: "08-18"
operation: xdcv-apt-stage-diagnostic-follow-up-05
reviewed: 2026-12-05T22:36:24Z
executed: 2026-12-05T22:38:06Z
status: executed-and-validated
target: original-phase8-ubuntu-vm
---

# Phase 8 Read-Only APT Stage Diagnostic 05

**Review verdict: EXECUTED AND VALIDATED.** The source review is clean, the plan check has no blockers, all predecessor evidence validated, and this route used its distinct fresh Roles Anywhere readback, guest marker, preflight, and result path. The fixed guest program completed the pre-APT checks and confirmed `nice-xdcv` is absent. It did not run APT or install anything.

## Exact operation

Run once from the LibFuturo checkout root after checking the helper fingerprints below:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-apt-stage-diagnostic-follow-up-05
```

The command validates the consumed install-03, diagnostic-03, and diagnostic-04 records and both predecessor preflights before reserving either new marker. It then makes one read-only Roles Anywhere policy/template reconciliation and stores its fixed result, requires that exact result to be no more than 300 seconds old, reserves the separate guest marker, and checks freshness again immediately before fresh exact-target preflight. EC2 health and SSM heartbeat gates must pass on the original VM before an ephemeral EIC key is pushed and SSH proceeds through the existing private `AWS-StartSSHSession` path.

The guest program reads only Ubuntu release, architecture, DCV server version/release mapping, and `nice-xdcv` package state. It uses fixed commands and bounded capture and emits only fixed enum/version fields. It does not download vendor content, create a guest temporary directory, invoke APT, install or update packages, or change the guest's services, session, Xorg, IAM, ingress, or VM lifecycle. The host creates a temporary directory only for the ephemeral SSH key and removes it when the connection closes. No administrator SSO is used.

After the command, validate the immutable policy readback, target preflight, and stage result using local-only commands:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-policy-reconciliation-apt-stage-diagnostic-05
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-preflight-xdcv-apt-stage-diagnostic-follow-up-05
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-xdcv-apt-stage-diagnostic-follow-up-05
```

The one-shot marker is consumed on any dispatch after reservation. Preserve it and all result records; never retry this route. If it returns a fixed blocker, diagnose that blocker in a distinct reviewed route. Do not repeat the consumed diagnostic-04 operation here.

## Exact pre-operation gates

- Install-03 validates as the expected prior blocked package attempt (`apt_install_failed`, `mutation=unknown`); its readiness record remains on the stop branch.
- Diagnostic-03 validates as observed, and its saved exact-target preflight validates `ready`.
- Diagnostic-04 validates as `blocked/diagnosis_failed`, `apt_plan=unknown`, `output_status=not_run`; its saved exact-target preflight validates `ready`.
- The Plan 08-18 source review is clean with no findings. The plan check reports no blockers. Its only warning is that the single plan lists 11 closely related helper, test, review, and immutable evidence files.
- The focused Phase 8 helper suite passed 91 tests; full private helper discovery passed 183 tests. AST parsing, generated guest payload compilation, fixed-read-only token checks, and diff checks passed. No AWS, SSH, or guest operation was run by these checks.
- All five new Plan 08-18 policy-readback, guest-marker, result, and preflight paths are absent before dispatch.

The diagnostic command internally repeated all prerequisite checks. The independent pre-operation review confirmed the exact fresh-readback order, distinct markers, clean sanitized schemas, original-target health gates, and the existing ephemeral EIC/SSH route. It made no persistent cloud or guest change beyond the temporary EIC key bootstrap required for the already authorized private connection.

## Source fingerprints

| File | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `7f8073ccbdd5ee5ba28f4a1561bdbc7804c4291437a92dfa500b3a053ff96bcb` |
| `../aws-personal/tests/test_phase8_ssh.py` | `2ab7661c062c44cbfe00b176e7c35ebb39e3be5b70825f772800e516094895d2` |
| `08-18-PLAN.md` | `7fe7b27edda5f839b737660b99928eb4f3ad370926e734dd8429969c10892662` |
| `08-18-PLAN-CHECK.md` | `4058c33d3167e8f6600cdef592d248980f20c81146135b39e5d9ca7bed3c95de` |
| `08-18-REVIEW.md` | `f64ea56a3a4c9c6fab6fe37a8757e9c86c86fe3ad622417294ef4cc677fa8486` |

## Execution result

The exact command ran once and exited successfully. The dedicated read-only policy record validated `exact` with `credential_source=rolesanywhere`, `template_status=exact`, and `ssh_policy_status=installed` (observed `2026-12-05T22:37:11Z`, SHA-256 `d4b650f0f77dcc50313d020da6cf51c33354c96015db1d7b68241a1a86c34bf3`). Its one-shot marker is consumed (SHA-256 `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`).

The exact-target preflight validated `ready` at `2026-12-05T22:37:56Z` (SHA-256 `3f62cfd6b6f9b2462efd6b403910ce8db2de7d8bfedabe475d8fd3b231a9fa56`). The stage record validated `observed`, `stage=complete`, `blocker=none`, `ubuntu_release=ubuntu_24_04`, `architecture=amd64`, `server_version=2026.0.25174-1`, supported stream `2026.0`/build `25174`, and `package_status=not_installed` (observed `2026-12-05T22:38:06Z`, SHA-256 `065271e20a7180812666218d87fdef01cb30f6333f741d7e6357eda5012045de`). The guest marker is consumed (SHA-256 `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`).

No APT simulation, vendor download, package change, service/session/Xorg change, IAM/ingress change, or VM lifecycle operation occurred. This result shows the fixed pre-APT checks now complete successfully; it does not explain the earlier generic `diagnosis_failed` or establish that the vendor package and exact APT plan are ready. The next step is a separately reviewed, read-only APT readiness follow-up. Do not install until that result validates the exact `nice-xdcv`-only simulated plan.

_Independent operation review: READY for one invocation of the exact command above while all built-in freshness and target-health gates continue to pass._
