# Phase 6 test environment options

## Observed result

**Decision:** The native macOS host-shell route worked. No Docker container or
VM was needed.

A disposable scratch control from the native host shell showed that the existing
per-process deny profile blocked a child from accessing the denied paths while
the parent retained access. The final canonical and installed consumer routes
then passed with the same isolation control. The earlier sandbox_apply:
Operation not permitted failure was associated with the restricted Codex
execution context; the contrast supports that explanation but does not prove
the precise operating-system cause.

The final paired GabbaBoy source and installed reports both bind to source
fingerprint
sha256:885882db8abad9a8af0deaff50cd29e7217a3a7351b180572b5d8fcd30059932.
The canonical route passed 75/75 CTests and 88/88 required evidence rows; the
sequential API 8 route passed 17/17 on the same fingerprint. Full details and
hashes are in
[Phase 6 qualification](../phases/06-cgb-mbc5-battery-save-and-restart/06-QUALIFICATION.md).

## Acceptance target

Phase 6 requires current-source and relocated-installed evidence on local macOS
arm64. The installed consumer must run the actual native macOS host checks and
show that its child cannot read the checkout or build directory under
per-process isolation, without changing permissions. The selected topology is
native CGB MBC5 type $1B, 32 KiB ROM and 8 KiB battery RAM, on pinned
GabbaBoy 0.3.0. The qualification does not make claims for other platforms or
hardware.

## Route comparison

| Route | Can it meet the target? | Pros, costs, and evidence limits | Assessment |
|---|---|---|---|
| **Docker Desktop container** | **No for this phase.** Docker Desktop on Mac runs Linux containers inside a Linux VM. An arm64 Linux container remains Linux and cannot establish Darwin/AppKit window, presentation, native audio, LaunchServices, or macOS per-process sandbox results. Docker isolation is not a substitute for the required child deny profile. | Fast to provision for Linux/headless checks, reproducible userland, and resource controls. It adds Docker Desktop/VM lifecycle and bind-mount translation. The daemon had 25 unrelated running containers, so a generic docker compose down or cleanup would have risked unrelated work. Docker's Linux VM and macOS install details are in the [Mac FAQ](https://docs.docker.com/desktop/troubleshoot-and-support/faqs/macfaqs/), [platform FAQ](https://docs.docker.com/faqs/platform/), [Mac permission requirements](https://docs.docker.com/desktop/setup/install/mac-permission-requirements), and [install requirements](https://docs.docker.com/desktop/setup/install/mac-install/). | Not a qualification route. Use Docker separately for measured Linux/headless portability, with narrowly scoped mounts and no daemon socket or privileged mode. |
| **Apple-silicon macOS VM** | **Potentially.** A macOS guest can run Darwin/arm64 code and AppKit. It counts only if the guest's per-process deny profile works and GUI/audio host cases pass. | Isolated guest and repeatable OS image. Requires a compatible restore image, VM disk/RAM/CPU, GUI/audio devices, setup and ongoing maintenance. A custom Virtualization-framework app needs Apple's virtualization entitlement. Guest behavior does not establish physical-host audio/device behavior. See [Virtualize macOS on a Mac](https://developer.apple.com/documentation/virtualization/virtualize-macos-on-a-mac), [Virtualization framework](https://developer.apple.com/documentation/virtualization), and [macOS Tahoe license §2B(iii)](https://www.apple.com/legal/sla/docs/macOSTahoe.pdf). | Viable fallback if the native route stops working or a separate guest is specifically needed. Unnecessary for this completed run. |
| **Native host shell outside Codex's process sandbox** | **Yes; completed.** It runs the exact local Darwin/arm64 host, native AppKit checks, and the existing per-process deny profile. | Lowest setup cost and closest match to the selected target. The route depends on sandbox-exec, which Apple marks deprecated and does not support as a third-party development API; treat it as an observed host mechanism, not a durable platform guarantee. See [Apple DTS guidance](https://developer.apple.com/forums/thread/661939). | Selected and passed. If a future host cannot apply the profile, stop and report the failed control; do not substitute chmod, a waiver, or container-level access controls. |

## Docker practices for a separate Linux target

If a Linux portability target is added later, keep the container check narrow:
pin the base image by digest, run as an unprivileged user, give the source a
read-only mount and the build output a separate writable volume, cap CPU/memory,
and avoid --privileged, host PID/network access, and mounting the Docker
socket. Keep that route separately labeled as Linux evidence. On Apple silicon,
emulation does not qualify native x86_64 Linux behavior.

These controls improve repeatability and reduce accidental host access. They
still do not test macOS frameworks or reproduce the phase's process-level
sandbox.

## Footguns and lessons

- A container's filesystem view can make checkout/build paths unavailable for
  reasons unrelated to the child process deny policy. The required proof is
  the actual consumer child attempting and failing those reads under the
  configured macOS profile.
- Never change permissions on the live checkout/build tree to demonstrate
  denial. Keep permission restoration experiments in disposable scratch only.
- Do not stop or prune an existing Docker daemon to make a one-off test easier;
  inspect named resources first. Here, 25 unrelated containers were active.
- Do not use a whole VM's isolation as evidence for per-process isolation. A
  VM could be a separate host target, but the profile must still be tested
  inside it.
- sandbox-exec is deprecated. A passing run qualifies the recorded local
  environment and does not guarantee future macOS versions or other hosts.
- The first native canonical run exposed a real staging omission: the installed
  macOS consumer needed the new fixture and oracle headers copied into its
  source tree. The staged inputs and contract assertion were fixed, then the
  exact-source canonical route passed.

## Recommendation

For this Phase 6 result, keep the native macOS route and report its exact
identity. Docker is a useful separate Linux check, not a macOS substitute. The
macOS VM remains the fallback if the native environment becomes unavailable;
it is not required now. No container, VM, host setting, or unrelated daemon
resource was changed during this work.
