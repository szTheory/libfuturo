# Phase 8 Ubuntu Desktop Access Gate

**Checked:** 2026-11-22T02:51:28Z (2026-11-21 local project date)  
**Result:** accepted Ubuntu desktop session unavailable; stop before native feasibility work.

## Read-only host inventory

| Check | Observation |
|---|---|
| Host OS / architecture | `Darwin` / `arm64` |
| `DISPLAY` | unset |
| `WAYLAND_DISPLAY` | unset |
| `/Applications/Utilities/XQuartz.app` | not found |
| `/Applications/UTM.app` | not found |
| `/Applications/VMware Fusion.app` | not found |
| `qemu-system-x86_64`, `multipass`, `lima`, `colima` | not found on command lookup |
| Accessible isolated Ubuntu 24.04 x86_64 desktop endpoint | none identified in the current session |

The Docker CLI/socket were observed in the earlier Phase 8 research inventory, but the daemon architecture was not queried. This check did not run Docker, Xvfb, a VM, a browser, a native application, or hardware. It did not install or start any service. No desktop window, portal, or audio behavior was exercised.

## Evidence status

```text
ubuntu_vm_desktop=unavailable
window_fullscreen=not_run
portal_picker=not_run
audio_stream=not_run
```

These values separate target access from behavior. They do not indicate an SDL failure or a passing Linux desktop qualification. Phase 7's relocated-consumer results remain separate from this desktop gate. No hosted result is implied.

## Resume trigger

Continue only when an isolated Ubuntu 24.04 x86_64 VM desktop session is accessible with an interactive compositor/display, session D-Bus and a desktop portal backend, and an audio stream route. Then create and review a separate Phase 8 execution plan for the real window/fullscreen, picker/event-loop, and A78/DMG audio paths.

Until then, keep SDL 3.4.20 unselected and Phase 8 incomplete. Docker, Xvfb, browser, headless, and emulated results cannot substitute for this target. No physical hardware run or user-system virtualization install is authorized by this phase.

See [Phase 8 research and primary sources](08-RESEARCH.md) for why these services are required and the bounded behaviors to verify.

## 2026-12-02 — Resume trigger met

The same Ubuntu 24.04.5 x86_64 desktop VM is now accessible through its fixed SSM/DCV path. The owner authorized and the fixed SSM document installed `pulseaudio-utils`; the exact result verified `pactl`. The immediately following readiness invocation returned:

```text
session=ready compositor=ready dbus=ready portal=ready
audio_tool=ready audio_server=ready audio_sink_count=1 audio_route=ready
```

Current target and behavior status:

```text
ubuntu_vm_desktop=ready
window_fullscreen=not_run
portal_picker=not_run
audio_stream=not_run
```

The environment trigger is met. This is service readiness only: `window_fullscreen`, `portal_picker`, and profile audio behavior remain `not_run`. Create and review a separate Phase 8 native feasibility plan before running those checks. Keep SDL 3.4.20 unselected until they pass.

## Cloud VM follow-up (2026-12-01)

A separate read-only status query through the private Roles Anywhere machine profile returned `count=1 state=running runtime_tag=absent expiry_schedule=absent category=ok`. The VM therefore exists and is running; the absent timer/tag matches the owner's explicit no-automatic-shutdown direction. The fixed-stack certificate-only probe then verified the exact CloudFormation instance, current `READY` bootstrap state, absent derived expiry schedule, and bootstrap-recorded DCV fingerprint before opening the fixed SSM port-forward. The live leaf matched that fingerprint, covered `127.0.0.1`, and had valid dates. Strict chain verification remained enabled and reported the self-signed chain as untrusted. The session closed automatically. No browser or desktop behavior was exercised, and no trust change occurred.

The authentication blocker is resolved for routine reads: Roles Anywhere credentials work without SSO. At this checkpoint, the browser-only exception had not yet been applied. Window/fullscreen, picker/event-loop, and audio remained `not_run`; SDL 3.4.20 remained unselected.

## Browser access and guest lock (2026-12-01)

The owner approved a browser-only exception for the exact live DCV leaf after the strict certificate probe matched it to the VM's bootstrap record. The exception was applied only in the project's pinned Chrome for Testing build, extracted under a task-owned temporary directory and launched with a temporary `HOME`, profile, and `--use-mock-keychain`. It was not added to macOS Keychain or system trust. The normal browser warning was followed only for `https://127.0.0.1:18444` while the fixed SSM port-forward was active.

The live DCV frame shows the Ubuntu desktop, currently at the local Ubuntu account's password prompt. The private bootstrap config enables GDM automatic login but does not disable GNOME screen locking or define a guest password. The existing SSM authorization is limited to the DCV port-forward and does not provide guest shell or command execution. No password was guessed or submitted, no SSM policy changed, and no VM lifecycle action occurred. Routine AWS access used Roles Anywhere without SSO.

The accessible desktop trigger is not yet met because the Ubuntu session cannot be unlocked. Window/fullscreen, picker/event-loop, and audio checks remain `not_run`; SDL 3.4.20 remains unselected. The owner can enter a known guest password directly in the visible DCV session, or approve a narrowly scoped fixed SSM repair action for the existing VM. The temporary CFT profile and fixed SSM port-forward are left open for this decision. Do not add an interactive shell, use SSH, or launch a replacement VM.


## Latest feasibility execution (2026-12-03)

The previously recorded service-readiness snapshot did not persist as an active graphical login session. The sole authorized feasibility replacement found no active Ubuntu graphical user session and stopped before package changes or native probes; cleanup passed. The one-send allowance is consumed. Current VM session state has not been rechecked. A new fixed session-provisioning method and another feasibility send require a reviewed scope amendment and explicit authorization. SDL remains unselected and Phase 9 remains gated.
