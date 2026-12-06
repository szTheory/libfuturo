# Phase 8 Xdcv install continuation

Install-04 stopped before target preflight, with only its policy marker consumed. A separate read-only machine-role check returned exact for the deployed policy and confirmed the SSH grant. This continuation uses unique records and requires the old blocked policy record plus the absence of any install-04 guest intent.

The fixed follow-up repeats the original target health and delivery preflight, obtains its own fresh exact policy readback, and uses the existing private SSH path. The guest pins the DCV server version, `nice-xdcv` version, vendor archive digest, and package digest to Plan 08-19's validated simulation before APT runs. The install uses the previously reviewed package-only simulation, no-download transaction, and separate readiness inspection. The standing Phase 8 authorization applies.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --install-nice-xdcv-follow-up-05
```

The private helper suite and installer suite passed. The offline continuation check used the real consumed evidence, redirected new evidence to temporary paths, mocked network boundaries, and confirmed policy validation, marker order, duplicate refusal, and package binding in the generated program. Independent source review passed and verified the helper and installer hashes below.

The operation exited 1. The runtime policy readback was exact, the original target preflight was ready, and the guest reached the real APT invocation. It returned `apt_install_failed` with unknown mutation and no recognized APT failure class. The readiness record is `blocked/virtual_session_support_unknown` with one console, zero active graphical sessions, and no accepted branch. Both markers are consumed. The command produced no native probe evidence. A separate bounded read-only check will reconcile current package state and package-specific transaction signals.

| Input | SHA-256 |
|---|---|
| Private SSH helper | `883993b49d5818e16bc6230156809ff5168650a5b1ffd2d61aa5003c5a6abba1` |
| Package installer | `44883ad1da8a32dda1281996e7c65bf3d1c6dafa5c380fe9546b7c0c987359bd` |
| Session unlock helper | `d1220139063a74efcb02f2d646f8312f16cc1d34ddb0340b2e0e98b4064ffde6` |
| Session recovery helper | `94eb9b0d6ff19db808c11657fcc6d127f50886f363dd8d6d7824e6f518640424` |

## Read-only transaction reconciliation

The separate fixed diagnostic requires the consumed install-05 marker, validated failed APT result, and validated original-target preflight. It compares the bounded package logs to the install-05 time window, reads only package state, Xdcv presence and dpkg audit, and records fixed status values. It uses unique marker and output paths and obtains a fresh original-target preflight before SSH.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-install-failure-diagnostic-after-install-05
```

The independent source review passed against helper SHA-256 `9775dbb74b08fd8f5f807b8f9f3ad779cf6f62c4c9bf5f9d547e6434801c5e28`. The focused suite passed. One unrelated attempt-5 test hit a wall-clock second boundary during the full suite. The full rerun passed. A mocked dispatch used the actual install-05 records and confirmed payload compilation, marker ordering, and duplicate refusal.

The diagnostic returned `observed` after a fresh ready preflight. The package is absent, `/usr/bin/Xdcv` is missing, dpkg audit is clean, and neither bounded transaction log contained matching package activity. This resolves current package state after the ambiguous APT result. The exact APT failure remains unclassified. The diagnostic marker is consumed.

APT dependency simulation and archive acquisition need separate evidence. The [APT 2.7.14 acquisition code](https://github.com/Debian/apt/blob/2.7.14/apt-pkg/acquire-item.cc#L3308-L3348) distinguishes an archive already in its cache from an archive that must be queued. Its [install path](https://github.com/Debian/apt/blob/2.7.14/apt-private/private-install.cc#L88-L105) filters queued items with `--no-download`. This is a lead for an acquisition preflight, not proof that the VM hit that path. The latest VM result did not identify the cause. A local Docker client is present but its daemon is unavailable, so no independent Linux package-manager reproduction ran locally.

## Archive acquisition comparison

The fixed probe compares the exact previously verified package with an empty private APT cache and with that same package staged in the cache. Both calls use `--download-only --no-download`, read installed package metadata, and use an isolated APT configuration with host hooks and remote repositories disabled. Scratch archives and configuration are removed on exit. An empty-cache failure with a staged-cache pass would establish the distinction on the VM before any further package install.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-apt-acquisition-probe-01
```

Offline dispatch against the real predecessor records passed with mocked transport, including the distinct marker and duplicate refusal. The generated guest code compiled and the acquisition output classifier returned fixed status without retaining APT output. Focused helper tests passed. The independent source review passed on the recorded helper and probe hashes.

The acquisition comparison is bound to private helper `4400936133ee4bed6dbd39314f92e549a9e0b8f302efb4db01781b153d0c1109`, probe `f8ffdc8aae0210490a7d137907bd4fe2aca39818cf2f08be670bbaee57cad1cc`, and the same installer as the install operation above. The generated program uses the exact server version, package version, archive digest and DEB digest from the validated simulation record. Its three new evidence paths were absent before review.

The original VM returned `observed`, with `empty_cache=ready` and `staged_cache=ready`. This proves the isolated acquisition check succeeds on the exact package without pre-staging the cache. It does not exercise the host APT configuration, hooks, or dpkg's installation work. The acquisition marker is consumed. Inspect the effective host APT configuration with a read-only enum-based check and isolate the installation handoff before another package attempt. Native checks and milestone closeout remain pending.

## Effective configuration check

The next fixed command runs only `apt-config dump` in the same guest environment as the installer. The guest parses bounded output and returns presence flags for APT install hooks, dpkg hooks and options, and an alternate dpkg executable. No configuration values, hook commands, or raw output are persisted. This check does not execute hooks or start a transaction.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-apt-config-probe-01
```

The command requires both successful acquisition results and a fresh original-target preflight. The parser fixture, generated payload compilation, actual predecessor validation and one-shot refusal passed with mocked transport. The focused private helper suite and independent review passed. Helper SHA-256 `daff674a7ceeb3ca235c10d83161bcaee7da1218992af4de5770d56aea61cc48`; config probe SHA-256 `668684c98e5c4827e9e8b7ed9a081acd23bb38282ec778850005b8629d1800f2`.

The VM returned `observed`. It has pre- and post-dpkg hooks, with no APT install hooks in the inspected families, no dpkg options, and no alternate dpkg executable. Hook presence distinguishes the host APT configuration from the acquisition probe configuration but does not identify the original failure. The config marker is consumed.

## Guarded dpkg handoff

The separate handoff probe uses the exact prior package digests and the same private APT settings as the acquisition probe. It adds a temporary dpkg stub that rejects package actions, delegates only single-argument read-only architecture, version, or feature queries, and emits a fixed signal immediately before refusing an unpack of the exact verified DEB. APT writes logs, archives, and extended package state only under the temporary directory. This distinguishes APT reaching its real dpkg handoff from APT succeeding only in acquisition mode. It does not test dpkg unpacking or claim the earlier hook caused the failure.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-apt-handoff-probe-01
```

Offline execution of the stub verified that it refuses both the exact unpack and other package actions and only emits the signal for the single verified DEB. The mocked route passed the actual configuration evidence, generated payload compilation, marker order, and duplicate refusal. Independent source review passed against helper SHA-256 `65e1bfb49730397403033e6ce30b9a899f11bed67cacb7ac64abbea27b269e57` and probe SHA-256 `e21b1309850c2e9157eb3346adca19cd7698aa895e85017c41aff899f50aa522`. The live result was `observed/unknown`, with the marker consumed. The output could not distinguish absence of a dpkg call from output lost inside APT.

The guarded trace follow-up requires that exact consumed `unknown` result. It keeps the same stub and config isolation and writes only an exclusive, fixed category in scratch before refusing the first dpkg package action. It also classifies permission, file, storage, and subprocess errors when there is no trace. Offline tests verified exact and unexpected unpack, other package actions, missing files, the actual predecessor gate and duplicate refusal. Independent source review passed against helper `a41ebd9e8e2d89c151b30259645b3142d50536d9e7829cd417630952cbd02001` and probe `535d82a30485908eb5cd6593083ee204c3706e0c14d7b4e9280f3917ed700bbe`.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-apt-handoff-trace-01
```

The trace follow-up returned `observed/unknown` without a recorded package-action trace. That leaves a failure before the stub records a write request, even with host hooks excluded. The [APT unpack ordering code](https://github.com/Debian/apt/blob/2.7.14/apt-pkg/packagemanager.cc#L1008-L1030) can return failure without an error message if no package archive is mapped at unpack time. The earlier download-only probe exits before this ordering path. The staged handoff comparison keeps the instrumented stub and changes only the presence of an independently hash-verified copy at APT's private cache location. The stub rejects all writes and will only recognize a single archive at the original or staged path.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-apt-handoff-staged-01
```

Compiled payload, staged single-archive and multiple-archive refusal fixtures, actual predecessor gate with mocked network, duplicate refusal and focused helper tests passed. The independent review passed on helper `cd298f1ba2752bfbcba9695d98a58cb1ce9285409d485441c1e78627d8819da8` and probe `c89948b9a2aa278550fa188116b9d5f17f789347e60c010a7abc06c89b6ad8df`.

The staged VM run returned `observed/unpack_reached`. The stub intercepted unpack of the exact verified package. The unstaged trace returned `unknown` and never recorded a package action. This isolates the cache staging difference up to APT's call to dpkg and justifies staging the verified archive for the fixed install. It does not establish that the real unpack or desktop probe will pass.

## Staged install

The new route requires the successful staged handoff, its original-target preflight, and the preceding clean package audit. It checks fresh policy and original instance health before SSH. The installer revalidates the exact archive, package metadata and payload, rejects all package maintainer scripts and triggers, and stages a byte-identical DEB under APT's private cache name. It refuses unrecognized APT hooks and direct dpkg invocation hooks before running either transaction command. The temporary configuration excludes host APT hooks and sources, preserving normal dpkg database locking. Both the exact single-package simulation and no-download transaction use this same cache and configuration, and the files are removed on exit. `NEEDRESTART_SUSPEND=1` is scoped to the two child processes. [Ubuntu needrestart manual](https://manpages.ubuntu.com/manpages/noble/man1/needrestart.1.html)

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --install-nice-xdcv-staged-06
```

The local installer and full private helper suites passed. The staged installer fixture verifies the archive exists and matches during both APT calls, the normal lock remains enabled, and scratch is removed. Negative fixtures reject unrecognized APT pre/post and dpkg hooks. The stubbed dispatch verified actual predecessor evidence, generated staged payload, fresh policy, marker order and duplicate refusal. Final source review passed on helper `15b97793152d951bd5d6a794d8e1dfd54a0c5398f19806d4797dead7ef7088b0` and installer `d7228aeeff340427ae5ea362e1c12593b52791c35939fe28b6e598888f1eaada`.

The real install-06 route exited `blocked/package_hooks_unverified`, with `mutation=not_started`. It stopped before either APT transaction command. The staged handoff result remains valid, but it does not supply evidence that an unrecognized host hook can be excluded. Both install-06 markers are consumed.

The fixed hook policy probe reads the same effective configuration, categorizes only unverified command families and checks direct dpkg config. It returns no command, file path, or configuration value. Its offline fixture, actual no-mutation predecessor, payload compilation and duplicate refusal passed. Independent source review passed on helper `f31aec0f484571974acc8bfa2cc549a7543708a29659d9c18cd93c6d1eff07e4`, installer `9a88f9bd9ed4694290723648bbe676f40cfcfdf22b935038990fcc561c429f36`, and probe `874668f7ee31c379db5b1effdeb6f2695b3e237e9de8faea6e6bf6166fb1beb6`. The VM reported only `dbus_signal`, and direct dpkg configuration was `accepted`. The hook probe marker is consumed.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --xdcv-package-hook-policy-probe-01
```

## Staged install after the hook diagnosis

The follow-up additionally requires install-06's no-mutation stop and the fresh-target-backed D-Bus-only diagnostic. I inspected `20packagekit` from Ubuntu noble's published [PackageKit package](https://packages.ubuntu.com/noble/packagekit), version `1.2.8-2ubuntu1.5`, using the official security archive and a second mirror. The two conffiles had identical SHA-256 `549185db9256e57eaa25406d25ff52c339155cba1e5318148f1893bf728463c3`. The guard recognizes only its complete packaged `DPkg::Post-Invoke` cache notification. The family result does not authorize unknown variants. The private APT configuration still excludes the hook itself, and the broader install boundary and fresh gates are unchanged.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --install-nice-xdcv-staged-07
```

Both offline suites passed. The negative fixtures reject a suffix on the stock command and the stock command under the wrong key. The stubbed route validated the actual staged and hook evidence, policy freshness, generated guest program, marker order and duplicate refusal. Independent source review passed on helper `8deec0b56c92b77938e26be268856ffec3796d757241a5fc05258440f720a7be` and installer `a724933878f997f0b91eb6a5b3d07d8e4fda9ce199b83c8ee88e8769ff36de7f`.

Install-07 stopped with `policy_reconciliation_not_exact` before target preflight, before SSH, and before reserving the guest marker. Its independent policy readback record is `blocked/reconciliation_failed`, with template and SSH grant status unknown. The policy marker remains consumed. An in-memory trace of the existing read-only validator returned exact policy and grant under machine credentials. It did not reproduce the initial fault or invoke the guest.

## Fresh continuation after the interrupted policy read

Install-08 requires the consumed install-07 readback failure and absence of all install-07 guest evidence and intent. The already reviewed staged install code and hook guard are unchanged. The only retry is one read-only reconciliation on a confirmed local read timeout, before any guest marker or target access. An unclassified failure, stale evidence, or policy mismatch still stops. The distinct install marker is consumed before any guest attempt and cannot be repeated.

```sh
PYTHONDONTWRITEBYTECODE=1 python3 -B ../aws-personal/scripts/libfuturo-phase8-ssh.py --install-nice-xdcv-staged-08
```

Offline dispatch verified exact timeout classification, no retry for the previous unclassified result, a single retry producing exact readback, actual predecessor evidence, marker ordering and duplicate refusal. The full private suite passed. Independent source review passed on helper `bff8fd79e9f68a42d8d5d38418b7089d840f40f75c68e71696640077cfdfd299`, with the installer unchanged from install-07.

Install-08 returned `installed/none/completed`. The exact `nice-xdcv` version `2026.0.715-1` was the only package delta. The result confirms unchanged Xorg, diversions and tracked service invariants. Fresh original-target preflight and install and desktop readiness validators passed. The readiness inventory is one Ubuntu-owned idle console, no virtual session, no connected clients, no active graphical user session, and Xdcv present. Its candidate is `close_idle_console_create_virtual`, which the current native operation plan excludes. Native evidence remains absent. Preserve the console and both install markers.
