# Phase 8 Programmatic Desktop Readiness Proposal

**Date:** 2026-12-01
**Status:** Readiness and audio-tools documents are synced. The fixed package operation installed `pulseaudio-utils`; exact readback confirms a working audio server and one sink. The desktop service trigger is met; native behavior remains untested.

## Current evidence

- The existing fixed SSM unlock and DCV tunnel reached an unlocked Ubuntu 24.04.5 desktop.
- The fixed DCV tunnel was re-established after runtime recovery; its local listener is active.
- The maintainer accepted the browser-only HTTPS exception. System trust and Keychain were not changed.
- The owner authorized the parameter-free readiness document and restored the existing administrator SSO identity. The scoped CloudFormation sync completed successfully (`changed=yes`).
- An earlier coarse probe reported one active Ubuntu session, compositor, D-Bus, and portal ready, with audio unavailable.
- The owner authorized a one-time read of the exact SSM invocation. It succeeded with exit code 0 and returned a valid readiness record: session, compositor, D-Bus, and portal ready; `pactl` unavailable. The SSM command runs successfully, but the EC2 serial-console route does not expose the marker to the Roles Anywhere helper.
- The current bootstrap installs `pipewire-pulse` but omits `pulseaudio-utils`, which provides `/usr/bin/pactl` on Ubuntu 24.04. The PulseAudio-compatible server and sink count are therefore unmeasured, not confirmed absent.
- No guest configuration was changed. The current Roles Anywhere policy still has no `ssm:GetCommandInvocation` permission.
- No window/fullscreen, picker, event-loop, or audio behavior has been tested.

## Implemented change

The private AWS helper/IaC contains one parameter-free, fixed SSM document. The helper discovers the unique running Phase 8 VM by its fixed tags and stack identity, then invokes only that document. It reports fixed status fields for the active Ubuntu desktop session, compositor, session D-Bus, portal, and audio route. It changes no guest configuration and restarts or installs no services. It emits an immediate unknown-state marker and a final sanitized marker to the EC2 serial console; the helper reads through the existing tag-scoped `ec2:GetConsoleOutput` permission. It does not add `ssm:GetCommandInvocation` or any other machine-role read permission. Raw console text stays in memory and only validated fields are retained.

The owner approved one exact-document `ssm:SendCommand` permission in the private AWS checkout, tag-scoped to this project VM. It does not authorize SSH or a general shell. The local helper/document/policy and future bootstrap/image changes pass the offline preflight. The CloudFormation sync requires the existing admin SSO token, which was unavailable before any AWS request; the document and permission are not yet deployed. The same VM and fixed tunnel remain in place.

## What this unblocks

The result will tell us whether the running desktop has the required services for the separate Phase 8 native-feasibility plan. A readiness pass does not count as a window, picker, or audio pass; those still need an automated test harness running against the real Ubuntu desktop. No user-driven desktop setup is part of the path.

## CI path

The repository already has hosted Ubuntu 24.04 workflows for Muhtari API 8 and browser qualification. Its native player workflow currently runs macOS only. After the Ubuntu window/picker/audio harness works on this VM, carry its portable build and API checks into the existing Ubuntu job; keep desktop behavior in a separate runner job that provides a real GNOME session, portal, and audio route. Bind hosted results to the exact source, core pins, package, fixtures, binary, and workflow identity required by `QUAL-04`. The current browser and headless jobs do not count as desktop acceptance.

## Authorization and deployment status

The owner authorized the private helper/IaC change, scoped CloudFormation sync, one package install on the current VM, and direct reads of both exact SSM results. The full offline preflight passed. The sync stopped locally at `sso.token credentials-unavailable`, before an AWS request, so no AWS stack or guest state changed and the package remains absent. The same fixed tunnel was reopened and its loopback listener verified without a browser or desktop UI. The next actor is the maintainer restoring the existing admin SSO session; the assistant then resumes the already-authorized sync, install, and readbacks. No additional approval, VM replacement, SSH, general shell, or service restart is in scope.

## Latest readiness result

The subsequent authorized run completed the stack sync (`changed=yes`), installed `pulseaudio-utils` with the fixed document, and read both exact SSM invocations. The install result was `status=ready package=installed pactl=ready`; readiness was `session=ready compositor=ready dbus=ready portal=ready audio_tool=ready audio_server=ready audio_sink_count=1 audio_route=ready`. The same VM and tunnel were used. No UI, shell, reboot, service restart, or VM lifecycle action occurred. The access trigger is met; create and review the separate native feasibility plan before behavior checks.
