# Phase 8 Xdcv Support Diagnostic Follow-up 01 Review

**Status: COMPLETED after independent plan, code, and SSH-route reviews.**

## Exact proposed operation

After independent source and operation review, run exactly once:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-support-diagnostic-follow-up-01
```

The fixed helper validates the pinned 08-13 policy review, reserves a distinct owner-only one-shot marker before cloud activity, and performs a fresh Roles Anywhere preflight for the original VM. Only if preflight passes does it push one ephemeral ED25519 key through EC2 Instance Connect and open one SSH connection through the reviewed `AWS-StartSSHSession` document. The remote fixed program invokes only `dpkg-query -W -f=${Status} nice-xdcv` and a `shutil.which("Xdcv")` presence check. It stores only a UTC timestamp and fixed package-query/executable enums in a separate immutable record.

This diagnostic does not inspect or alter DCV sessions, start or stop graphical services, create or close sessions, install packages, invoke SSM Run Command, change IAM, perform SSO, reboot/replace the VM, or control local GUI. If preflight, EIC, SSH, or schema validation fails, it writes only a bounded fixed result. Any interrupted/ambiguous attempt consumes its marker; do not retry.

## Trigger and scope

The completed readiness-follow-up-03 observation returned `virtual_session_support_unknown`, with valid DCV inventory containing one idle Ubuntu-owned console, no active graphical logind session, and unknown Xdcv support. Its fresh preflight passed. The immutable readiness record SHA-256 is `5bcb55e0e5056cc2a8c1b971dfab02640b9bd48ab3c065fce34119d8acbf9c37`; the preflight SHA-256 is `da92c278de0c1b6e8ea2daae234545845dceb719027198ef91b1d73348518c72`.

`nice-xdcv` is outside the already approved 14-package list. This route only identifies package database and executable state; it does not authorize package expansion or a guest change. If the diagnostic proves the package missing, stop before installation and prepare one concrete scope decision for the maintainer.

## Preconditions and limits

- The Phase 8 Role SSH grant is the same exact-instance `ubuntu` grant; no new action, target, profile, role, ingress, or public network access is introduced.
- Runtime AWS calls use the existing Roles Anywhere `credential_process`; no administrator SSO or grant resync is required.
- The earlier readiness-follow-up-03 marker/evidence remain immutable and this route uses three distinct unused paths for its own preflight, result, and marker.
- Attempts 1–5 and diagnostic 03/04 evidence remain unchanged. No SSM feasibility send is in scope.
- The active plan hash is `5aca5dcddbdc165eba65ce4c3316400cad5e9cd61bdaa61ba2a3b34512227882`.

## Exact source binding

| Source | SHA-256 |
|---|---|
| `../aws-personal/scripts/libfuturo-phase8-ssh.py` | `7590ceb4618c183a3f7430634974421c320ad76766f7c4ad4d54c3381efe8f5e` |
| `../aws-personal/scripts/libfuturo-rolesanywhere.py` | `eda1a3a66c784bfe3303c425e39568574244fa5c0953f9af44f5f713fa850e1a` |
| `../aws-personal/tests/test_phase8_ssh.py` | `49d28bf47ff7a28582404f21a073f833204d65dbffb2bbb282db56b12a842c22` |
| `tests/ubuntu-desktop-feasibility/session-recovery.py` | `94eb9b0d6ff19db808c11657fcc6d127f50886f363dd8d6d7824e6f518640424` |
| `tests/ubuntu-desktop-feasibility/private-session-readiness-test.py` | `eb10654782d751cff5b4f419b1bfaffc3bdf097d26476a76fd83f01c2fa0cf35` |
| `scripts/check-ubuntu-desktop-feasibility.py` | `f22cdd1d9c1e50c8af82dc3e2417815b45eea37d15792c17cabbc84e85f55d28` |
| `08-14-PLAN.md` | `5aca5dcddbdc165eba65ce4c3316400cad5e9cd61bdaa61ba2a3b34512227882` |

## Review result

Independent reviews passed against plan SHA-256 `5aca5dcddbdc165eba65ce4c3316400cad5e9cd61bdaa61ba2a3b34512227882`; all six source-table hashes matched the current files. The plan reviewer confirmed the Task 2 session-readiness validator is a separate `&&`-chained command, so a blocked result prevents the chain from passing. The code review confirmed the exact fixed-enum schema, no raw output or executable path persistence, and offline coverage for installed/missing/no-record/unavailable/unexpected/error outcomes plus one-shot refusal. The SSH-route review confirmed fresh preflight before EIC/SSH, same-target binding, one-shot reservation, and only the fixed read-only remote command. Reviewers ran no AWS, SSH, or guest operation.

## Result

The one-shot read-only operation ran once at `2026-12-05T07:59:51Z`. Fresh Roles Anywhere preflight validated as `ready`. The guest diagnostic returned `package_query=no_record` and `xdcv_executable=missing`. The private result, private preflight, and public result validators all passed. No guest package, service, session, or configuration changed.

Amazon's Ubuntu 24.04 X11 guide identifies `nice-xdcv` as a separate optional package required when using virtual sessions and distributes it as a DCV `.deb` ([installation guide](https://docs.aws.amazon.com/dcv/latest/adminguide/setting-up-installing-linux-x11-installation.html)). The existing private image/bootstrap installs and validates the DCV server and web viewer but omits `nice-xdcv`. Amazon's console-session guide separately documents Xorg diversion, a symlink, and a GDM restart when redirecting **console** sessions to Xdcv; that is not required by this diagnostic and is not included in the proposed virtual-session-only fix ([console-session guide](https://docs.aws.amazon.com/dcv/latest/adminguide/xdcv-console-sessions.html)).

**Scope stop:** the exact approved guest tool list has 14 packages and excludes this vendor package. No package installation or bootstrap expansion is authorized by this diagnostic. To continue toward native qualification, the maintainer must approve one bounded scope amendment: add only Amazon's `nice-xdcv` package to the private Ubuntu DCV image/bootstrap and install the matching Ubuntu 24.04 x86_64 vendor `.deb` on the existing VM after checking the installed `nice-dcv-server` version and package metadata. Keep Xorg diversion, GDM restart, reboot, other packages, IAM changes, and VM replacement outside that scope; stop if package behavior requires any of them. After the package is verified, rerun strict readiness through a separately reviewed fixed operation before any session recovery or native probe.
