# Phase 8 Xdcv Package Install Follow-up 03 Operation Review

**Review verdict: PASS.** This operation is within D8-17's exact `nice-xdcv` package boundary on the original Phase 8 Ubuntu VM. The maintainer authorized this existing fixed package scope without per-dispatch approval. The operation uses the existing Roles Anywhere credential process and fixed SSH-through-SSM route; it does not need administrator SSO. The actual install-03 execution is recorded below and was blocked by APT with an unknown sanitized failure class.

## Exact operation sequence

First run the read-only follow-up-04 reconciliation and its validator, as specified in [the reconciliation review](08-15-RECONCILIATION-04-OPERATION-REVIEW.md). Continue only for an immutable exact result no older than 300 seconds and no more than 60 seconds in the future. Then run the unique package route once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --install-nice-xdcv-follow-up-03
```

Validate all four fixed results without dispatching anything:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-preflight-xdcv-install-follow-up-03
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-xdcv-install-follow-up-03
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-readiness-after-xdcv-install-follow-up-03
```

Before reservation, the helper requires the exact consumed attempt-02 marker and result (`apt_install_failed`, `mutation=unknown`, expected package version), the exact attempt-02 blocked readiness, the consumed diagnostic-02 marker/result proving `nice-xdcv` absent, Xdcv missing, and dpkg audit clean, and the fresh exact follow-up-04 record. The helper rechecks reconciliation freshness immediately before reserving the unique attempt-03 marker and again immediately before a fresh exact-target EC2/SSM preflight. A blocked gate stops before EIC/SSH. Once the marker is reserved, any subsequent failure consumes it; no retry is allowed.

The route uses the fixed `AWS-StartSSHSession` transport, a per-connection ephemeral EIC key, the existing original-VM identity and `ubuntu` SSH user, and the already reviewed exact-target policy. It sends only the fixed installer/readiness program through `sudo -n python3 -`; it does not provide a general shell. The installer checks Ubuntu 24.04/amd64, fetches only the Amazon DCV archive and checksum matching the installed server release, verifies archive/deb metadata and payload, and simulates an APT transaction that must install only the local `nice-xdcv` deb. The only package mutation is `apt-get install` of that local checksum-verified deb with `--no-download`; there is no `apt-get update`, other package, service control, session mutation, Xorg action, reboot, VM replacement, IAM change, ingress change, or GUI automation.

APT stdout/stderr is drained with a 256,000-byte combined capture ceiling, reduced in memory to a fixed allowlisted failure class, and cleared before serialization. A simulation failure must report `mutation=not_started`; a nonzero install must report `mutation=unknown`. The validator enforces both state pairings and keeps prior v1 evidence valid. An install success must include the package version/digests, exactly one package delta, unchanged Xorg/diversion/services, and an executable Xdcv. Fresh session readiness remains a separate result: Plan 08-14 Task 4 proceeds only when package status is installed/already-installed and readiness is `ready`.

On any blocked, stale, invalid, or ambiguous result, preserve all immutable records and stop this route. Diagnose only sanitized status and failure enum locally; do not repeat attempt 03 or reuse attempts 01/02. Any later distinct recovery must first resolve the returned cause and follow Plan 08-14's already reviewed session-recovery gates, still without asking for per-dispatch approval.

## Pre-operation facts

- Attempt 01 remains consumed and validates as `blocked/service_state_unavailable/mutation=not_started`.
- Attempt 02 remains consumed and validates as `blocked/apt_install_failed/mutation=unknown`; its fresh readiness is blocked at `virtual_session_support_unknown`.
- The separately reviewed read-only diagnostic 02 validates as `observed`, `package_status=not_installed`, `xdcv_executable=missing`, and `dpkg_audit=clean`. No matching apt/dpkg log signal was found; the original failure cause remains unknown.
- Existing attempt and diagnostic result/marker hashes are preserved in this document and in the previous immutable operation reviews. Their unique files are not rewritten by attempt 03.

## Source review and offline verification

The deep source review in [08-15-REVIEW.md](08-15-REVIEW.md) is clean with zero findings. Its exact source hashes are:

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `4cefc72409e23b92dc2cba219cc3c1764f050ddc8225bdb0a4fb50fad9b97f4` |
| `../aws-personal/tests/test_phase8_ssh.py` | `e44aa4a757ad90db3e2bcabc6599e0000b473a750666f86ad4e4eba59c5551b5` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv.py` | `44aa686a507c37a6009bd79771202c921f54d8a9efbdaed529a3410fa5d0c47b` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv-test.py` | `abf1568cfab4487e8c48c4cb5c722db9be4900e1b215f8dc5aad126adbc0328f` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `e358b212bb410f0eb461c89b57e8f3e36f044cd9d73c2c1eb03197eeaf71f4a4` |
| `08-15-PLAN.md` | `d1ae96896fe5da47fe25d1ac78da5a44cb218c824c69dffd9bfef5c882386d96` |
| `08-CONTEXT.md` | `53b4a13ff5f2a37519d15bb14f41fdff02cf57b5b1cb9ee571d8735adbb4fb83` |
| `08-15-REVIEW.md` (deep source review) | `33ce180c0ee93d55263e05d62a18f0ea4e306529692bb557d278281ef15e6fb4` |
| `08-13-OPERATION-REVIEW.md` (existing SSH grant) | `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55` |
| `08-14-XDCV-INSTALL-FAILURE-DIAGNOSTIC-02-OPERATION-REVIEW.md` | `699e9d33a4e1b0104896b7b68d9de0ad1bf4ce1a279c4d24e1fd2fe01ab0d225` |

The final offline checks passed: private route 68 tests, recovery 13 tests, installer 11 tests, public preflight (`aws_called=false`, `network_used=false`, `gui_launched=false`), and `git diff --check`. No AWS, SSH, or guest operation occurred during review.

## Execution result

The unique install-03 route ran once. Its fresh preflight validated `status=ready` (SHA-256 `14396c96abec01993a9eb8e2e53183eb55443ab4b3a4d43da5c29559915903e0`). The installer returned a valid v2 record with `status=blocked`, `blocker=apt_install_failed`, `mutation=unknown`, `apt_failure_class=unknown`, and `apt_plan=unknown` (SHA-256 `4535d4a35b82aa1eed617dd9a041de600f55871ee83be739e88eff047568ab50`). Fresh readiness is valid but blocked at branch `stop` (SHA-256 `898f220d867b543a7f2520cb61225c3e5c4b285a2eb432f32a156c428ac8d722`). The one-shot marker is consumed (SHA-256 `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`); attempt 03 will not be repeated. Since the apt class is `unknown` and mutation state is unknown, current package state is not asserted. Plan 08-15 Task 3 adds a distinct read-only diagnostic before any next repair is selected.

The previous consumed package attempt 01/02 and diagnostic-02 records and their one-shot markers retain the same pre-operation SHA-256 values; none was overwritten by reconciliation 04 or install 03.
