# Linux Profile-Aware Host Architecture

**Scope:** Proposed `macos-player` v1.3 outcome: one Linux x86_64 reference player for the v1.2-qualified Atari 7800 and GabbaBoy DMG profiles.

**Recommendation:** Build a Linux-specific C host under `src/linux-host/`, consuming the relocated public LibFuturo package. Reuse the v1.2 behavior contract, fixtures, oracles, profile selection rules, and save identity invariants. Do not try to compile the existing AppKit host on Linux or extract a generalized cross-platform player framework first. SDL3 is the leading window/input/audio/dialog candidate for a short feasibility slice, not a locked dependency. The repository makes this distinction clear: the macOS target is Objective-C/AppKit/CoreGraphics/AVFAudio and GCD based, while its public consumer boundary is C.

**Confidence:** Medium for the toolkit recommendation: current SDL3 official documentation covers the needed APIs, but no Linux desktop runtime has been exercised. High for the repo boundary and pins: these are directly recorded in current CMake, profile, and v1.2 evidence.

## Current Evidence and Boundary

- Preserve these exact selected integrations: Muhtari **0.10.0**, API 7, `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, profile `muhtari-ntsc-v1`, configuration `muhtari-ntsc-joystick-default`; GabbaBoy **0.3.0**, `a3f3390451f9a893aa47475f15a722ada86daaa6`, profile `gabbaboy-dmg-v1`, configuration `gabbaboy-dmg-default`. These are the v1.2 pins, not new Linux qualifications. See [Muhtari profile](../../../../../docs/muhtari-profile.md), [GabbaBoy profile](../../../../../docs/gabbaboy-profile.md), and the [v1.2 context](../../milestones/v1.2-MILESTONE-CONTEXT.md).
- The current macOS host session imports Foundation and dispatch, represents frames and callbacks with Objective-C objects/blocks, and coordinates the session on a serial dispatch queue. Display, keyboard, and audio adapters use CoreGraphics, AppKit, and AVFAudio. The standalone CMake target requires those frameworks and codesign. This is a real platform implementation boundary, not a switchable backend; see [macOS host CMake](../../../../../src/macos-host/CMakeLists.txt), [host session interface](../../../../../src/macos-host/LFHost.h), and [host session implementation](../../../../../src/macos-host/LFHostSession.m).
- The root package already supports optional Muhtari and GabbaBoy cores and exports CMake imported targets. The player must link the installed `libfuturo::libfuturo` target and call only public `lf_*` APIs; it should not link directly to either core. Keep profile selection at the session boundary and expose one profile-aware Linux executable, not one executable per console. The v1.2 boundary and limits are recorded in the [milestone context](../../milestones/v1.2-MILESTONE-CONTEXT.md).
- Linux precedent is narrower: [the existing Ubuntu 24.04 workflow](../../../../../.github/workflows/muhtari-api8-linux.yml) and [`check-muhtari-api8.sh`](../../../../../scripts/check-muhtari-api8.sh) exercise a different API 8 Muhtari package/consumer. They establish a useful Linux x86_64 build and relocation pattern, not API 7 A78, GabbaBoy DMG, or player qualification.

## Recommended Shape

```text
Linux desktop process
┌──────────────────────────────────────────────────────────────┐
│ SDL3 candidate: main-thread events, window, pixel presentation│
│ keyboard map, fullscreen, async open-file dialog, audio stream│
└──────────────────────────┬───────────────────────────────────┘
                           │ copied commands / immutable frames
┌──────────────────────────▼───────────────────────────────────┐
│ Linux player session owner (one serialized worker)            │
│ bounded content read → profile/config selection → lf_* calls  │
│ validated metadata → paced advance → battery save lifecycle   │
└──────────────────────────┬───────────────────────────────────┘
                           │ public C ABI only
┌──────────────────────────▼───────────────────────────────────┐
│ relocated installed libfuturo::libfuturo                      │
│ exact Muhtari API 7 + GabbaBoy selected archives               │
└──────────────────────────────────────────────────────────────┘

User data: XDG_DATA_HOME/libfuturo-player/saves/<identity-key>
```

The SDL main thread owns every window, renderer, event pump, and dialog call. A serial session worker owns all LibFuturo instance operations, content replacement, guest advances, battery import/export, and ordered close. It publishes owned frame/audio records to bounded handoff queues; it never passes a borrowed SDK buffer to the UI thread. The main loop consumes queued frames and handles focus, resize, and close events. Audio submission must follow the validated profile tuple and have bounded buffering. On quit or content replacement, stop accepting work, serialize final battery export and instance destruction, then destroy SDL resources. This mirrors v1.2's serialized lifecycle without importing AppKit/GCD types.

### Host interfaces

| Interface | Linux implementation and contract |
|---|---|
| Profile/session | One worker owns profile lookup, create/load, input publication, advance, save operations, and stop. Keep guest time and profile metadata as the timing authority. Reject unsupported profile/config/media tuples before creating the core. |
| Window/events | SDL event loop on the main thread. Map SDL scancodes to the same fixed A78 and DMG logical buttons; use key down/up and clear held buttons on focus loss, close, and replacement. Preserve A78 Select, Reset, Pause/Resume, and DMG controls from the guide. |
| Picture | Convert the profile-reported indexed pixels to the existing A78/DMG palette and render at the reported dimensions (A78 320×242; DMG 160×144), preserving aspect ratio and nearest-neighbor pixel edges. Use software rendering/readback for deterministic pixel evidence; hardware acceleration is a separate runtime choice. |
| Audio | Validate encoding, layout, rate, and channel count before handing samples to the host. For the selected DMG route this includes signed 16-bit interleaved stereo at 48 kHz. Feed a bounded SDL audio stream and preserve mute, pause, and stop ordering. Do not let a backend silently redefine the SDK tuple. |
| Content picker | Use an asynchronous open-file dialog if SDL proves suitable. The callback may run on another thread: copy the selected path/result and post it to the SDL event loop; cancellation leaves the active session untouched. The worker then performs a bounded immutable read and profile selection. |
| Save storage | Use `$XDG_DATA_HOME/libfuturo-player/saves/` (default `~/.local/share/libfuturo-player/saves/`); ignore relative XDG values per the specification. Retain the v1.2 identity ingredients: profile, effective configuration, media identity/extent, content length and full content digest. For the MBC1 fixture these are `gabbaboy-dmg-v1`, `gabbaboy-dmg-default`, `mbc1-battery-ram-v1`, and 8,192 bytes. Never key by source filename or process ID. Import before first guest advance; atomically replace only after validation and preserve the previous record after mismatch or write failure. Test restart with a fresh process. |

The save directory and process-restart behavior are Linux-local by default. Matching identity fields do not alone promise macOS/Linux file interoperability; only make that promise if a portable record format and cross-platform acceptance are explicitly selected. Keep battery-backed game RAM distinct from whole-machine snapshots, and do not claim power-loss durability.

### SDL3 decision

Use SDL3 for the first feasibility prototype because one C API covers the host's main window/event/input, fullscreen, pixel presentation, PCM stream, and native file dialog needs, with a straightforward `find_package(SDL3 CONFIG)` CMake target. The official release list shows SDL 3.4.20 as current stable on the research date; recheck the version during planning and pin only if the spike passes. Its official Linux guide warns that enabled backends depend on installed libraries and runtime capabilities. Its file-dialog API is asynchronous, must be invoked on the main thread, can call back on another thread, and on Linux may require XDG Portal, DBus, and a running event loop. Those details make a small SDL event-loop/portal experiment a required decision point.

SDL is not a high-level application widget toolkit. A keyboard-driven local player with an open-file action and visible status/error feedback is a plausible initial surface. If menus or accessible on-screen controls are a required part of this host, compare GTK before freezing SDL; do not add GTK around SDL by default. Sources: [SDL 3.4.20 release](https://github.com/libsdl-org/SDL/releases/tag/release-3.4.20), [SDL CMake](https://wiki.libsdl.org/SDL3/README-cmake), [SDL Linux build/runtime notes](https://wiki.libsdl.org/SDL3/README-linux), [SDL video](https://wiki.libsdl.org/SDL3/CategoryVideo), [SDL events](https://wiki.libsdl.org/SDL3/CategoryEvents), [SDL audio streams](https://wiki.libsdl.org/SDL3/CategoryAudio), [SDL open-file dialog](https://wiki.libsdl.org/SDL3/SDL_ShowOpenFileDialog), and [XDG Base Directory](https://specifications.freedesktop.org/basedir/).

## Build and Integration Order

1. **Prove the exact Linux core/profile package first.** On Ubuntu 24.04 x86_64, build LibFuturo with the two v1.2 pins and options selected for Muhtari API 7 and GabbaBoy. Generate the original fixtures in the build tree. Run public source consumers against independent A78 and DMG oracles; verify reported metadata, input effects, video, audio, and media bounds. This is a hard gate before player code, matching v1.2's exact-source-first order.
2. **Prove the installed boundary.** Install, move the prefix, then build a separate consumer and a small session probe from that moved prefix. Deny access to checkout, build, and original staging paths for the consuming process. Bind the result to source/worktree identity, core pins, generated fixture hashes, package/archive hashes, consumer binary hashes, and oracle results. Extend the current installed-consumer pattern; do not count the existing API 8 run as this proof.
3. **Run a bounded SDL feasibility slice.** Against Ubuntu 24.04, verify a resizable software-rendered window, full-screen transitions, injected keyboard/focus events, bounded S16 audio submission, and open/cancel/error callback handoff with an active SDL/DBus event pump. Decide on SDL only after these calls work with a real portal backend in a logged-in Ubuntu desktop session and the lightweight reference UI remains acceptable. Keep GTK as the alternative only if this surface or portal behavior fails a requirement.
4. **Integrate one Linux player against the moved SDK.** Implement the SDL main-thread shell and serialized session worker; expose A78 and DMG via one normal open path. Preserve visible error/retry, input release, pause/reset, clean close/replacement, exact pixels, and truthful audio handling. Use generated fixtures and independent oracles, not fixtures packaged in the app.
5. **Finish the DMG save lifecycle and Linux evidence.** Set a scratch `XDG_DATA_HOME`; write one observed battery checkpoint, close, then launch a new process and verify import-before-first-advance and continuation. Cover wrong profile/content/media identity and a write failure while comparing the previous committed bytes. Update the host guide, supported tuple, dependency/build prerequisites, and evidence report; rerun the macOS A78+DMG regression route after any intentionally shared semantic code changes.
6. **Add the exact-source Ubuntu hosted gate.** Give the route a canonical bounded command and required-result validator. The hosted job must record `GITHUB_SHA`, authorized ref, and workflow ref, and bind artifacts and test results to the exact tested source. Dispatch only after that source commit is present on the authorized remote ref with the selected workflow. Preserve the independent v1.0 macOS release gate; this host work does not close it.

## CI Evidence and Limits

Ubuntu 24.04 x86_64 CI can prove the native ELF target, exact package/profile identities, both pinned core integrations, source and relocated installed consumers, generated-fixture oracle behavior, SDK error/boundary cases, deterministic software pixels, synthetic/injected input mapping, audio format and queue submission, orderly process lifecycle, and DMG save identity across fresh processes. Xvfb with the SDL X11 driver can exercise window creation, rendering, resizing, and state transitions without a physical display; a dummy audio driver can exercise the PCM submission path. These are Linux code-path tests, not desktop-device tests.

A virtual display or container does not prove a real compositor/window-manager experience, Wayland behavior, physical keyboard focus, actual portal picker UX, native default-audio-device behavior, GPU presentation, sound reaching speakers, latency, or audible channel separation. An injected dialog callback proves cancellation/result handling but not XDG portal integration. Keep these limits explicit. If the acceptance claims a normal Linux desktop player, add one session-backed Ubuntu 24.04 desktop run with an actual window manager/compositor, portal backend, and available audio service; report physical audibility/device qualification separately. No other distribution, architecture, desktop stack, controller, or Linux hardware is implied.

## Main Risks

| Risk | Mitigation |
|---|---|
| Accidental reuse of AppKit code creates framework/runtime dependencies or weakens the macOS route | Keep `src/linux-host/` separate initially; share only narrow, platform-neutral contracts/helpers whose tests prove value. Do not rewrite the qualified macOS app as part of the Linux milestone. |
| SDL dialog relies on portal/DBus state missing from CI or ordinary desktops | Keep dialog callbacks asynchronous and main-loop-owned; test cancel/error; validate a real logged-in portal path before selecting SDL. The test seam is not native-dialog evidence. |
| SDL host mixes profile sample assumptions with device format | Validate full SDK metadata tuple before opening/queueing audio; record submitted format/counts and test both mono/stereo-capable host paths as needed. Dummy audio is not audibility evidence. |
| Linux save key changes or save path accidentally makes same-name games share progress | Keep profile/config/media/content identity binding, hash exact cartridge bytes, use atomic replace and cross-process conflict checks, and test fresh-process restore plus refusal/failure preservation. |
| CI result is mistaken for general Linux support | Scope the claim to Ubuntu 24.04 x86_64 and the tested SDL/backend path. Bind hosted output to exact source/ref/workflow and preserve desktop-service gaps as explicit limitations. |

## Repository and Primary Sources

- [v1.2 milestone context](../../milestones/v1.2-MILESTONE-CONTEXT.md), [v1.2 roadmap](../../milestones/v1.2-ROADMAP.md), and [v1.2 audit](../../milestones/v1.2-MILESTONE-AUDIT.md) — accepted profile, host behavior, save rules, and platform evidence limits.
- [macOS host CMake](../../../../../src/macos-host/CMakeLists.txt), [session interface](../../../../../src/macos-host/LFHost.h), [session source](../../../../../src/macos-host/LFHostSession.m), and [save-store interface](../../../../../src/macos-host/LFHostBatterySave.h) — present platform boundary and behavior to mirror.
- [Linux API 8 workflow](../../../../../.github/workflows/muhtari-api8-linux.yml), [Linux route script](../../../../../scripts/check-muhtari-api8.sh), and [installed consumer CMake](../../../../../tests/installed-consumer/CMakeLists.txt) — reusable Linux/relocation precedent, explicitly not this profile qualification.
- [SDL official release and API sources](https://github.com/libsdl-org/SDL/releases/tag/release-3.4.20), [CMake integration](https://wiki.libsdl.org/SDL3/README-cmake), [Linux backend/build notes](https://wiki.libsdl.org/SDL3/README-linux), [video](https://wiki.libsdl.org/SDL3/CategoryVideo), [events](https://wiki.libsdl.org/SDL3/CategoryEvents), [audio](https://wiki.libsdl.org/SDL3/CategoryAudio), [open-file dialog](https://wiki.libsdl.org/SDL3/SDL_ShowOpenFileDialog), and [XDG Base Directory specification](https://specifications.freedesktop.org/basedir/).

**Research limits:** Read-only repository and official-documentation review only. No code, build, test, Docker, Linux runtime, or desktop action was performed.
