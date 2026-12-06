# Phase 8 Xdcv Install Failure Diagnostic 02 Review

**Status: PASS — independently reviewed read-only invocation completed and validated.** Package attempts 01 and 02 remain consumed and immutable; the diagnostic route is also consumed.

## Exact read-only operation

The independently reviewed invocation was dispatched exactly once; its execution is recorded below:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-install-failure-diagnostic-02
```

Before reserving its one-shot marker, the helper requires the exact attempt-02 marker plus validated result `status=blocked`, `blocker=apt_install_failed`, `mutation=unknown`, `apt_plan=unknown`, expected package version, and the matching post-attempt readiness record with `xdcv=unknown`. It fails before AWS access if any prerequisite differs. The route then performs a fresh Roles Anywhere preflight against the original bound VM and uses one ephemeral EIC key with the fixed `AWS-StartSSHSession` document.

The remote program is fixed and read-only. It runs `dpkg-query` for the `nice-xdcv` status and version, checks the fixed `/usr/bin/Xdcv` path, runs `dpkg --audit`, and reads bounded tails from only `/var/log/apt/term.log` and `/var/log/dpkg.log`. The log reader rejects non-regular files and symlinks, enforces a 256 KiB read limit, and emits only fixed classifications. Result values disclose status enums and whether the version matches the expected version; raw package-manager output, log lines, credentials, instance identity, and session data are not persisted.

The route does not call `apt`, `dpkg --configure`, `systemctl`, DCV, logind, or the native probe. It cannot install/remove packages, change services, modify Xorg/session state, reboot, or replace the VM. Its distinct preflight/result/marker paths make it one-shot; preserve results and do not retry if it blocks or is interrupted.

## Trigger and immutable result

Attempt 02 validated as ready preflight (`ce221bf20111612ebd41bbe8c19c566201a40b5fc5aaac8ebb1dae884be40ea0`), then returned `apt_install_failed` with `mutation=unknown` (`56bd4b2f14956a420ac1b2c46cb55699faba2f0de13e6342917f653c8d94a925`). The post-attempt readiness is blocked at `virtual_session_support_unknown` (`c38047ec282f714443b243ca692b4d7891fe4bb91723024e0ac91d5aa0e5b430`). At review time, the failed installer path had discarded its post-command snapshot and apt output, so actual package state was unestablished. The diagnostic was designed to distinguish installed, absent, or partial package state and capture only the fixed error signal; its result is recorded below.

## Source binding

| Source | SHA-256 |
|---|---|
| `08-14-PLAN.md` | `119ba98b329ade8df12e43e849ddb379af1fb08d84ab9b7781f387b8814ea023` |
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `b608eed498d84d0e228bd0ef6e02bb2ba8dccaf80e409f12c017facac9fc3aa0` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `6939d18296f99112a513f33a11e13fa8b9cf971de35751f32750290ce538195f` |
| `../aws-personal/tests/test_phase8_ssh.py` | `fbc53b654ed36c4f525ff4bc64828c34626b3ad859c9bc120455ebd4efc1ef56` |
| `08-13-OPERATION-REVIEW.md` (exact SSH grant) | `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55` |
| `evidence/phase8-private-ssh-preflight-14-xdcv-install-follow-up-02.json` | `ce221bf20111612ebd41bbe8c19c566201a40b5fc5aaac8ebb1dae884be40ea0` |
| `evidence/phase8-private-xdcv-install-14-follow-up-02.json` | `56bd4b2f14956a420ac1b2c46cb55699faba2f0de13e6342917f653c8d94a925` |
| `evidence/phase8-private-session-readiness-14-after-xdcv-install-02.json` | `c38047ec282f714443b243ca692b4d7891fe4bb91723024e0ac91d5aa0e5b430` |
| `evidence/phase8-private-xdcv-install-14-follow-up-02.started` | `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60` |

## Required independent review

Confirm every source/evidence hash, that the exact consumed-attempt gate is checked before reservation, and that the helper performs a fresh exact-target preflight before the ephemeral EIC/SSH path. Verify the only remote commands and file reads listed above, the symlink/regular-file/size checks, fixed output enums and redaction, distinct immutable paths, and absence of any package/service/session mutation path. Do not run AWS, SSO, EIC, SSH, guest commands, or tests during review.

## Independent review result

PASS against plan SHA-256 `119ba98b329ade8df12e43e849ddb379af1fb08d84ab9b7781f387b8814ea023`. Every source and evidence hash listed above matched before invocation. The consumed attempt-02 marker and package/readiness records satisfied the described fixed prerequisite.

The CLI checks for existing diagnostic artifacts, validates the exact attempt-02 marker/result/readiness, and checks the pinned prior grant review before reserving its distinct marker. The connector then performs a fresh Roles Anywhere preflight on the fixed evidence path before creating one ephemeral key, pushing it only to the same preflight-bound instance as `ubuntu`, and using the fixed SSH-over-SSM `AWS-StartSSHSession` command on port 22. The helper never invokes the package installer or any service/session mutation command.

The remote program runs only fixed `dpkg-query` and `dpkg --audit` read commands, checks `/usr/bin/Xdcv`, and reads only the two fixed logs. It rejects non-regular files before opening, opens with `O_NOFOLLOW`, verifies the opened descriptor is regular, seeks to the tail, and reads at most 256 KiB plus one byte to detect overflow. Log content is reduced to fixed enums; package version is reduced to `expected`/`other`/`unknown`, and raw output is never serialized. Connector output has an 8 KiB cap, is parsed with duplicate-key rejection and strict schema validation, and transient stdout/stderr are cleared.

Focused tests inspected: the consumed-attempt test checks the marker, exact package blocker/version/mutation/plan, and readiness prerequisite; the connector test verifies preflight precedes key push/SSH and that target/zone/user are threaded through; the CLI test checks gate failure before reservation, immutable result mode, and repeat refusal; the remote probe test checks exact commands, redaction, symlink rejection, and that each log read requests only the bounded 256 KiB tail. The updated private SSH suite passes 60 tests, and private `git diff --check` passes.

## Execution result

The reviewed command ran exactly once at `2026-12-05T19:05:42Z` against the reviewed plan hash above. The current plan hash after recording execution is `7e80d55c8b1cd1820d1bff5c73f9fa765194c70624a77af194f4c2f386641ffa`. Its fresh preflight was ready at `2026-12-05T19:05:31Z` with fresh SSM heartbeat and both EC2 checks healthy. The validated result is `status=observed`, `package_status=not_installed`, `package_version=unknown`, `xdcv_executable=missing`, `dpkg_audit=clean`, `apt_log_signal=no_package_match`, and `dpkg_log_signal=no_package_match`; `blocker=none` means the diagnostic itself completed, not that the package is ready.

Validation passed for both `--validate-preflight-xdcv-install-failure-diagnostic-02` and `--validate-xdcv-install-failure-diagnostic-02`. The immutable preflight SHA-256 is `948f5d3a64e7f339bc855d76f1618dc5c631428ce0b0130891eaeb7b5b8ddd22`; the result SHA-256 is `4740faa1c99703cff3baf5a68afc429efb26940a20442b128dea422eae250aaf`. No package, service, session, or desktop state was changed by this diagnostic. The cause of attempt 02's apt failure remains unknown. Do not retry attempts 01 or 02. the maintainer's later D8-19 direction authorizes a distinct reviewed package route; Task 4 remains blocked until that operation succeeds and fresh readiness validates as ready.
