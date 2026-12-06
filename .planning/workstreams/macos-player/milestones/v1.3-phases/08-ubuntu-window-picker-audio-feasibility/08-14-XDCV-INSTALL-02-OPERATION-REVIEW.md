# Phase 8 D8-17 Xdcv Package Operation 02 Review

**Status: PASS — independent source review complete. The existing D8-17 package-only authorization covers this same package boundary; attempt 02 was dispatched once and is now consumed.** The user also instructed us to follow the recommendations and reduce per-step approval prompts. Attempt 01 remains immutable and consumed; this was a distinct fixed one-shot route with no added package or service action.

## Exact operation sequence

After the read-operation review passes and the owner authorizes this second package attempt, run:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --reconcile-policy-follow-up-03
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --validate-policy-reconciliation-follow-up-03
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --install-nice-xdcv-follow-up-02
```

Proceed to the install command only when the immutable follow-up-03 record validates as `exact` and is no more than five minutes old, with at most 60 seconds of future timestamp skew. The helper repeats these freshness checks before reserving package attempt 02 and again immediately before its SSH preflight. If the exact read or freshness check fails, stop before EIC/SSH and do not install anything.

The install helper uses the existing Roles Anywhere credential process, the original bound VM, a fresh EC2/SSM health preflight, one ephemeral EIC key, and the reviewed `AWS-StartSSHSession` document. It runs the existing fixed package installer as `ubuntu` through `sudo -n python3 -`; no general shell is exposed. The installer requires the guest's exact Ubuntu 24.04 x86_64 environment, derives the matching Amazon DCV archive from the installed `nice-dcv-server` version, verifies its published checksum, inspects the `.deb`, and proves APT will install only `nice-xdcv` with no extra dependency, upgrade, removal, or download. It then installs only that local package, compares the Xorg file/diversion and GDM/DCV service snapshots, and captures fresh read-only readiness.

The updated service snapshot accepts `gdm3`'s observed `alias` only when `systemctl is-enabled` exits successfully. The systemd manual defines `alias` as a unit name that is a symlink to another unit file and assigns it exit status 0. Before/after comparison still requires the service state to remain unchanged. No other package, service operation, Xorg change, session action, reboot, VM replacement, local GUI, SSM Run Command, or public ingress is included.

Package attempt 02 has distinct result, readiness, preflight, and started paths. Its marker is consumed before the guest connection; a transport failure, stale second gate, package guard failure, or ambiguous outcome consumes the attempt. Preserve that result and do not retry it. Installation success alone does not select SDL; fresh readiness and a separately reviewed readiness-bound native operation remain required.

## Trigger and prior result

The first D8-17 package invocation returned `status=blocked blocker=service_state_unavailable mutation=not_started`. Its result SHA-256 is `74e7de42c00cb664f16579f64b1582c017cf6e776221ef2bb38fa4c3acc0508b`; its consumed marker is `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60`. The separately reviewed read-only service diagnostic (`f8b1c7c04d18b90aae92ae3f82ebda06c3ad010c87cc66ec2515b55206dc072b`) found `gdm3_active=inactive`, `gdm3_enabled=alias`, `dcvserver_active=active`, and `dcvserver_enabled=enabled`. The local state parser now accepts the documented alias state with successful return status; all focused installer tests pass.

## Source binding

| Source | SHA-256 |
|---|---|
| `08-14-PLAN.md` | `d86c0b1dcd13a5800245075baf35b86b2cee182e70949ac68da4cd9dcc645b4a` |
| `08-CONTEXT.md` | `b6727d7b181a4ba0620ed12711e83907c9224fff3496f8b928cb0b40df1a9b0c` |
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `6f7361fcee93a132f55432532c563218cf665da727f10d6446e57771eab777bf` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `6939d18296f99112a513f33a11e13fa8b9cf971de35751f32750290ce538195f` |
| `../aws-personal/tests/test_phase8_ssh.py` | `d48001d76cc4b92cfa15fd23f0ddba5bf9f152bc81ac87a4e58ab7b509e36606` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv.py` | `57ce1ec8eafffc53878ec3f24cf30fe8ce3118fe52b7c75f97d528ab192e2d6e` |
| `tests/ubuntu-desktop-feasibility/install-nice-xdcv-test.py` | `2437666a7ad14c9fefa508ddc8e2c585c87742f011816b77449655ddd6f6d9dd` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `94eb9b0d6ff19db808c11657fcc6d127f50886f363dd8d6d7824e6f518640424` |
| `tests/ubuntu-desktop-feasibility/session-unlock.py` | `d1220139063a74efcb02f2d646f8312f16cc1d34ddb0340b2e0e98b4064ffde6` |
| `tests/ubuntu-desktop-feasibility/private-session-readiness-test.py` | `eb10654782d751cff5b4f419b1bfaffc3bdf097d26476a76fd83f01c2fa0cf35` |
| `08-14-RECONCILIATION-FOLLOW-UP-03-OPERATION-REVIEW.md` | `c1dacb90cc5cee3d16ff536ac90fbac259a02280603068e158c0fc889123c3b0` |
| `08-14-SERVICE-STATE-DIAGNOSTIC-01-OPERATION-REVIEW.md` | `a8c21cbe4577fbdf0fa25fefeb73c244f9b283c4115826faae6ebe4819887d40` |
| `08-14-XDCV-DIAGNOSTIC-01-OPERATION-REVIEW.md` | `95496307887d96547c4db203b9384355d644b8fb328068166c98b7eba8f50585` |
| `08-13-OPERATION-REVIEW.md` (exact SSH grant) | `7d155a73e4db43899d300973ad3b73817b895fd6e3507b62a287fd255536be55` |
| `08-14-XDCV-INSTALL-01-OPERATION-REVIEW.md` (package attempt 01) | `f4fe56b71e4deae9aeed08ab6ba4eecddd12ee98e3e551ffac66b1c51cac7013` |
| `evidence/phase8-private-xdcv-diagnostic-14-follow-up-01.json` | `d7d80ea4ba281752f0a4413b66398627a0052bec2ca23d8484a08eabbc38ff85` |
| `evidence/phase8-private-xdcv-install-14-follow-up-01.json` | `74e7de42c00cb664f16579f64b1582c017cf6e776221ef2bb38fa4c3acc0508b` |
| `evidence/phase8-private-xdcv-install-14-follow-up-01.started` | `921f69744a35b8a8b99b87a6881efda15246294d4080da3b0d369f3504907a60` |
| `evidence/phase8-private-dcv-service-state-diagnostic-14-01.json` | `f8b1c7c04d18b90aae92ae3f82ebda06c3ad010c87cc66ec2515b55206dc072b` |

## Required independent review

Verify every source hash and confirm both operation commands use only distinct immutable paths; the fresh reconciliation runs before package attempt 02; package attempt 02 enforces freshness before reservation and again before SSH; the new route cannot modify services or packages beyond the single matching `nice-xdcv` `.deb`; and an exhausted marker blocks repeats. Review the before/after `alias` handling, exact APT transaction, privacy protections, and no-mutation paths. Do not run AWS, SSO, EIC, SSH, or guest commands during review.

## Independent review result

PASS against plan SHA-256 `d86c0b1dcd13a5800245075baf35b86b2cee182e70949ac68da4cd9dcc645b4a`. Every source and evidence digest listed above matched at review time. The execution artifacts were absent when the review ran; their later immutable results are recorded below.

The CLI validates the exact Roles Anywhere reconciliation and missing-Xdcv diagnostic before reserving the attempt-02 marker. `connect_and_install_xdcv()` repeats the <=300-second/<=60-second-future-skew reconciliation gate at entry before the fresh preflight, EIC key push, and SSH. Preflight rebinds the original instance and current health; the EIC key is ephemeral and pushed only for `ubuntu` on that same instance. SSH uses the fixed SSM `AWS-StartSSHSession` path on port 22 and sends only `sudo -n python3 -` with the fixed embedded installer/readiness program. `ssh -F /dev/null` uses the one-shot temporary key and isolated `known_hosts`; the response is schema validated and only sanitized enums, version strings, and hashes are persisted. A failed second freshness gate consumes the marker and stops before EIC/SSH; all other failure paths remain one-shot.

The installer checks Ubuntu 24.04 and amd64, selects the fixed vendor archive from the installed DCV server version, verifies the matching SHA-256 sidecar, validates the `.deb` control/data members and package metadata, and rejects an APT simulation with any action beyond installing only `nice-xdcv`. Its only package mutation is installing that local `.deb`; before/after checks reject any additional package delta and require `/usr/bin/Xorg`, its diversion, and the GDM/DCV states to remain unchanged. `alias` is accepted only for `systemctl is-enabled` with return code 0. The post-install `inspect_readiness()` path only reads DCV inventory, logind session data, `nice-xdcv` package status, and executable presence; it does not call session creation, unlock, cleanup, service control, or other mutation functions. The embedded `session-recovery.py` and `session-unlock.py` sources are now bound above.

Reviewed focused coverage includes the private tests for fresh-exact reconciliation, rejected missing follow-up-03 before reservation, fixed follow-up-03 path, distinct one-shot output paths, and freshness ordering before preflight/EIC/SSH. Installer tests cover server-version/archive selection, checksum/name binding, exact APT plan, package scripts/payload rejection, service `alias` status codes, and sanitized public result validation. Tests were not rerun for this review.

## Execution result

The reviewed follow-up-03 reconciliation ran once through Roles Anywhere and validated `status=exact` at `2026-12-05T18:22:19Z` (result SHA-256 `759417c9b206bf2436a2ab548e2a64bc5efde6bcf236c32052d3ba33c8ece990`). The fixed install-02 preflight validated `status=ready` (SHA-256 `ce221bf20111612ebd41bbe8c19c566201a40b5fc5aaac8ebb1dae884be40ea0`). Install attempt 02 ran once at `2026-12-05T18:24:57Z` and returned `status=blocked`, `blocker=apt_install_failed`, `mutation=unknown` (SHA-256 `56bd4b2f14956a420ac1b2c46cb55699faba2f0de13e6342917f653c8d94a925`). Its readiness record validated as blocked at `virtual_session_support_unknown` (SHA-256 `c38047ec282f714443b243ca692b4d7891fe4bb91723024e0ac91d5aa0e5b430`). Both one-shot markers exist and are consumed; preserve all records and do not retry attempt 01 or 02.

The sanitized result does not establish whether APT partially installed the package. The installer captures and then discards APT output and the post-command package snapshot on the nonzero-return path, so a separately reviewed read-only guest-state diagnostic is being prepared. No service, Xorg, session, or VM recovery action was attempted.
