# Linux Profile-Aware Reference Host — Research Summary

- **Project:** LibFuturo (`macos-player` v1.3 candidate)
- **Domain:** Native profile-aware console reference player
- **Researched:** 2026-11-21
- **Confidence:** MEDIUM
- **Decision status:** Roadmap recommendation only; v1.3 scope and SDL are not yet approved.

## Executive Summary

The v1.2 audit established one profile-aware macOS player for the Atari 7800 and GabbaBoy DMG routes, including local DMG battery saves. The next Linux outcome should keep that product boundary and behavior while qualifying exactly one target, Ubuntu 24.04 x86_64. First prove Muhtari v0.10.0/API 7 (`muhtari-ntsc-v1`) and GabbaBoy v0.3.0 (`gabbaboy-dmg-v1`) through a relocated installed LibFuturo package and public `lf_*` consumer. Then build a separate C host under `src/linux-host/`; do not carry AppKit code over or make either core a direct player dependency.

SDL 3.4.20 is the leading versioned feasibility candidate for window, keyboard, presentation, audio-stream, and file-dialog services. It is not an approved dependency or pin: its native Ubuntu window/audio path and asynchronous picker must pass a bounded feasibility slice first. The main integration risk is callback and service lifecycle: SDL dialogs are asynchronous, callbacks may run off the UI thread, and Linux dialogs may depend on XDG Desktop Portal, DBus, and a serviced event loop. Audio device format, availability, migration, and callback threading also differ from the core’s profile format. Keep all core calls serialized in the session owner, marshal copied dialog results onto that owner, bound audio queues, and make actual Ubuntu desktop acceptance distinct from headless or virtual-device checks.

Preserve v1.2’s profile-aware behavior and identity-bound DMG battery-save lifecycle if the Linux player is described as parity: restore before guest advance, export only after guest work stops, and retain the last valid record on mismatch or write failure. A successful SDK consumer does not qualify a player, and virtual audio does not establish physical audibility. Current global priority remains the audited v2.3 Mac browser route when its Keychain safety trigger is resolved; this Linux work is the next independent milestone, not a reason to clear that stop or claim v2.3 complete.

## Key Findings

### Recommended Stack

Use the existing C17 and CMake/CTest project conventions for an optional, Linux-only player target. Start with Ubuntu 24.04 x86_64 and record the actual compiler and CMake versions used. Keep the SDK and installed public API independent of the host toolkit. SDL 3.4.20 is a candidate because its C API covers the small raster-and-keyboard host’s window, event, fullscreen, PCM stream, and dialog needs. Ubuntu 24.04 does not provide `libsdl3-dev` in its archive, so the candidate path is an exact upstream source release built only for the player. A static SDL link is the current packaging recommendation, with its zlib notice retained; it avoids a separately installed SDL3 shared library but does not remove Linux system-library requirements. Reassess this packaging choice with the actual host route.

| Technology or integration | Candidate | Recommendation and limit |
|---|---|---|
| Target OS/architecture | Ubuntu 24.04 LTS, x86_64 | The only Linux row proposed here. This is not a distro, desktop, architecture, or hardware matrix. |
| Core and host language | Existing C17 project | Add a separate C host and keep the public SDK boundary; do not port Objective-C/AppKit abstractions. |
| Build | Existing CMake/CTest; Ubuntu archive GCC 13 and CMake 3.28.3 were checked | Retain the existing minimum CMake 3.25 and capture actual tool versions in evidence. |
| Window/input/audio/dialog | SDL 3.4.20 candidate; upstream CMake target `SDL3::SDL3`; archive SHA-256 checked: `f3bb06f55bed9557227a700af2ea62e49497ebdf58037732a731a5fb3ef8581f` | Evaluate against a real Ubuntu desktop before locking the dependency. If selected, pin this exact source archive and keep SDL out of the SDK. |
| Selected cores | Exact v1.2 pins below | Use the current probe and installed-consumer path; existing API 8 Linux evidence is a different profile and does not satisfy this route. |

| Core package | Exact source | Public profile/configuration |
|---|---|---|
| Muhtari v0.10.0, API 7 | `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | `muhtari-ntsc-v1` / `muhtari-ntsc-joystick-default` |
| GabbaBoy v0.3.0 | `a3f3390451f9a893aa47475f15a722ada86daaa6` | `gabbaboy-dmg-v1` / `gabbaboy-dmg-default` |

### Expected Features

**Must have (table stakes):**

- **Relocated public-consumer proof first** — install and move the SDK prefix, deny the consumer access to checkout/build/original staging paths, and exercise both exact profiles using generated fixtures and independent oracles.
- **One app with two explicit profiles** — preserve the v1.2 player model, route from validated content and profile metadata, and reject CGB-only DMG content with a retryable error.
- **Local open and recovery** — initial cancel remains idle; canceled replacement preserves the active session; invalid, truncated, unreadable, or over-limit content produces bounded feedback and a usable retry path. File filters are convenience only.
- **Profile-correct picture and controls** — preserve A78 presentation and maps; show the DMG’s 160×144 raster and colors with aspect-preserving nearest scaling. DMG keys remain arrows, Z=A, X=B, Return=Start, Shift=Select. Clear held input on focus loss and close.
- **Profile-correct audio and lifecycle** — honor the exact sample tuple, including DMG signed 16-bit stereo at 48 kHz with channels preserved. Keep core calls out of audio callbacks, bound queued audio, and define pause/mute/reset/fullscreen/replacement/quit ordering.
- **v1.2 DMG save semantics for parity** — use host-owned local battery saves tied to exact profile/configuration and cartridge identity. Restore before advance; export after guest work stops and before core destruction; failed writes/refusals preserve the last valid record. Verify continuation in a fresh process.
- **Truthful user guidance** — document the two exact routes, fixed controls, local save behavior, and Ubuntu qualification boundary.

**Should have (quality evidence):**

- Deterministic callback seams for dialog success, cancel, error, stale results, repeated opens, and shutdown races, plus a separate real Portal-backed open/cancel/retry/quit path.
- Generated sample and pixel oracles with negative controls, plus device-loss and bounded-queue checks. A virtual sink can prove the submitted stream path, not physical output or audibility.
- Clear retry/degraded behavior when an audio device cannot open or disappears; never report audio as ready without evidence that the chosen stream path was accepted.

**Defer (v2+):**

- Other distributions, architectures, compositors, handhelds, controllers, physical-audio qualification, CGB, extra cores/profiles, or named-title compatibility.
- Machine snapshots, rewind, save history, remapping/settings UI, library/catalogue, accounts, cloud sync, Playstead integration, universal UI frameworks, release/publication, and sibling-repository work.

### Architecture Approach

Keep a Linux-specific C host and a narrow platform boundary. The main/UI thread owns the SDL window, event pump, fullscreen changes, dialog launch, and presentation. A serialized session owner handles bounded content reads, profile selection, all public `lf_*` calls, guest time, DMG battery import/export, and ordered destruction. Exchange copied commands and owned frame/audio data through bounded queues tagged with session generations. The save store follows the v1.2 identity and failure-preservation semantics under `$XDG_DATA_HOME/libfuturo-player/saves/` (default `~/.local/share/libfuturo-player/saves/`); relative XDG paths are ignored. Matching identity fields alone do not promise cross-platform save-file interoperability or power-loss durability.

```text
SDL main thread: window/events/dialog/presentation/audio submission
                         │ owned commands/results and bounded buffers
Linux C session owner: bounded read → profile → lf_* → save/ordered stop
                         │ public C API only
Relocated installed LibFuturo package: exact Muhtari API 7 + GabbaBoy pins
```

For dialogs, own each request record and generation. Copy selected paths before SDL releases callback-owned memory; then dispatch to the event/session owner. Never call the core or destroy UI/session resources from a dialog or audio callback. GTK4 is a credible alternative if accessible widgets become required or SDL’s portal integration fails; it brings a broader toolkit surface and does not settle audio. Direct Linux APIs avoid SDL but split ownership across X11/Wayland, audio backends, and portal/DBus protocols, which is more code and maintenance for this host. Do not add GTK merely to obtain one file picker.

### Critical Pitfalls

1. **Calling a Linux consumer a player qualification** — a relocated consumer proves the SDK seam, not the native window, dialog, input, or audio journey. Require both gates separately; only a session-backed Ubuntu desktop proves the full picker/window route.
2. **Treating the SDL dialog as synchronous** — the callback can run on another thread, callback memory is temporary, and Linux may need Portal/DBus plus a live event loop. Copy results, marshal to the owner, keep request/filter storage alive, and test cancel/replacement/quit with real portal evidence.
3. **Routing from filename or filter** — validate bounded file bytes and exact profile/configuration; do not expose “Ready” until load, first bounded advance, and a valid frame pass. Reject malformed, unsupported, and CGB-only content without stranding the active route.
4. **Assuming profile PCM equals the output device** — validate format/rate/layout/channels, preserve DMG left/right, let the host stream convert if necessary, handle device loss, and cap queued audio. Keep core calls off audio threads. Do not claim physical audibility from a virtual sink.
5. **Regressing save identity or teardown** — key saves by profile/configuration and exact content/media identity, not path; preserve prior bytes on failed validation/write. Quiesce guest/audio work, release input, finish eligible export, then destroy the core. Discard stale callback/frame/save work by generation.

## Implications for Roadmap

This is a **candidate v1.3 sequence**, conditional on the next `macos-player` milestone discussion and global portfolio refresh. It is not approved scope yet.

### Portfolio ordering and preserved gates

1. **Resume browser-host v2.3 first when its safety trigger is resolved.** Its audit remains `gaps_found`: native visible macOS Chrome qualification and current rendered UI evidence are missing, and the Keychain prompt has no process attribution. Keep native launches stopped until a safe attributable isolation path is established; then collect the exact native and rendered evidence (including keyboard/layout at 320 CSS pixels and 200% zoom). Do not treat the Linux player as resolving this blocker or close/archive v2.3.
2. **Advance the Linux profile-aware A78/DMG host as the next independent milestone.** Its actionable target and acceptance gates are now defined here. Linux evidence cannot replace the v2.3 native/rendered checks.
3. **Hold Windows** until concrete adopter demand and a feasible native input/audio/window route exist.
4. **Keep core-profiles PAL and machine-state Linux at their own exact-source/native Linux gates.** They are independent; neither is a prerequisite for this player. NES remains blocked on its publisher-owned release-bound receipt. Playstead remains paused until the maintainer says it is ready to drive or unblock work. The separate macos-player v1.0 release gates remain pending and are not closed by v1.3.

### Phase 1: Ubuntu A78 + DMG Consumer Gate

- **Rationale:** Profile/source truth and the public installed seam must be established before UI integration, matching v1.2’s evidence-first order. The existing API 8 Linux route is not evidence for either selected profile here.
- **Delivers:** Exact-pin Ubuntu 24.04 x86_64 source and relocated installed-consumer evidence for both profiles, built with generated fixtures and independent expected results. The relocated consumer cannot read checkout, build, or original staging paths.
- **Addresses:** Core/profile metadata, load/error behavior, input effects, literal pixels, audio samples/channels, progress, media bounds, cleanup, and negative controls. Record source/package/fixture/oracle/consumer identities.
- **Avoids:** Mistaking source-tree, API 8, Docker/Xvfb, or browser results for this API 7 + DMG public-consumer result.
- **Promotion trigger:** Both exact tuples pass the relocated public consumer with independent oracles; otherwise stop before player integration and resolve the failed profile/boundary.

### Phase 2: SDL 3.4.20 Desktop Feasibility

- **Rationale:** Toolkit, event threading, portal behavior, and audio-device expectations are the largest unresolved Linux-specific decisions. Evaluate them before committing to SDL.
- **Delivers:** A bounded decision record for a windowed/resizable software presentation path, fullscreen, fixed keyboard/focus handling, bounded audio-stream submission/device-failure policy, and real open/cancel/retry/quit dialog behavior on a logged-in Ubuntu desktop.
- **Uses:** SDL 3.4.20 only as a versioned candidate from its exact upstream release source. Keep a small owned callback adapter and main-thread event loop. Test virtual audio submission; do not test or claim physical audibility.
- **Avoids:** Locking a dependency from documentation alone, using mocks/Xvfb to claim portal behavior, or calling core/session code on SDL callbacks.
- **Promotion trigger:** The candidate meets the accepted keyboard-led UI, native dialog, window, and stream contract. If not, compare GTK4 or direct APIs against the specific failed requirement before selecting an alternative; do not silently broaden dependencies.

### Phase 3: Profile-Aware Linux C Player

- **Rationale:** With both profiles and the host backend separately proven, integrate one small app against the relocated SDK without perturbing the qualified macOS host.
- **Delivers:** One Linux executable with normal local open, automatic validated profile routing, recoverable errors, A78/DMG-specific picture and keys, mute/pause/reset/fullscreen, and generation-safe replacement and shutdown.
- **Implements:** A Linux-only main-thread shell plus serialized session owner, bounded content reader, independent production-view oracle, and owned frame/audio handoff.
- **Avoids:** Separate apps per core, direct core linkage, unchecked media/buffer sizes, stale callback use-after-free, and claiming container/window tests as desktop acceptance.

### Phase 4: DMG Save Parity, User Guidance, and Final Acceptance

- **Rationale:** Add persistent state only after the running profile/session lifecycle is stable, then qualify the complete user journey. v1.2 treats cartridge battery RAM as different from machine snapshots.
- **Delivers:** Identity-bound DMG save under the selected XDG data directory; restore-before-advance and orderly export; fresh-process checkpoint continuation; refusal/write-failure preservation; support guidance; and one full local Ubuntu 24.04 x86_64 player run with a real Portal-backed picker. Audio evidence is limited to the tested stream/device path, without a physical-audibility claim.
- **Avoids:** Filename-keyed saves, replacing good bytes after failure, snapshot or save-history scope creep, claims for other platforms, and cross-platform save interoperability not explicitly qualified.
- **Pending evidence gate:** The hosted qualification row remains required and pending; this research did not run it and does not claim completion. Before an authorized dispatch, bind the exact tested LibFuturo commit to an authorized remote ref containing the selected workflow, then bind results to the exact source, cores, package, fixtures, consumer/player binaries, and observed Ubuntu/tool versions. This condition does not authorize a hosted run under this research task.

### Phase Ordering Rationale

- Exact pins and relocated public-consumer evidence gate all player work; the real desktop feasibility slice gates toolkit choice.
- The separate C host and serialized session owner preserve platform boundaries while retaining the proven profile/save semantics.
- Save restore/export follows stable session lifecycle; real Portal acceptance is separate from test callback seams; physical audio, broad distro support, and unrelated workstream gates remain outside this outcome.

### Research Flags

Likely needs targeted `$gsd-plan-phase --research-phase` work:

- **Phase 2:** Confirm the current SDL release and API contracts at planning time, then validate the actual Ubuntu Portal/DBus and audio-service path. Current evidence is official documentation only; no runtime has been exercised.
- **Phase 3:** Revisit callback ownership, worker/event-loop dispatch, and error presentation after the Phase 2 toolkit decision; do not create a generic cross-platform framework.
- **Phase 4:** Research only any newly selected save-format portability or durability promise. For v1.2 parity on this one host, reuse its identity and failure semantics; no cross-platform file portability or power-loss guarantee follows.

Patterns already established; no extra research phase is needed unless the target changes:

- **Phase 1:** Existing CMake probes, public consumer, relocation denial, fixture/oracle, and evidence-binding patterns can be reused. Reconfirm exact pins and the actual Ubuntu toolchain during planning.

## Confidence Assessment

| Area | Confidence | Notes |
|---|---|---|
| Stack | MEDIUM | Official SDL, Ubuntu, and XDG documentation was checked; SDL has not been exercised on the target desktop and remains a candidate. |
| Features | HIGH for inherited contract; MEDIUM for Linux | v1.2 is audited at 11/11 requirements, but the Linux consumer and full player have not run. |
| Architecture | MEDIUM-HIGH for boundaries; MEDIUM for toolkit | Repository APIs and macOS ownership seams are directly inspected; Linux-specific SDL/Portal/audio behavior is unproven. |
| Pitfalls | MEDIUM | Strong source-backed risks for callback lifetime, format conversion, bounded reads, saves, and evidence separation; actual Ubuntu failure modes remain to be observed. |

**Overall confidence:** MEDIUM.

### Gaps to Address

- **No Linux runtime evidence for the exact pins:** Phase 1 must establish the two exact-profile consumers before UI integration.
- **SDL/Portal behavior is not proven:** Phase 2 must run in the named Ubuntu desktop session with DBus and an active event pump; headless callbacks cannot settle the native picker choice.
- **Audio device policy and packaging remain open:** decide only after stream/device feasibility; record exact conversion and failure behavior. Do not infer speaker output or include physical audio qualification.
- **Linux save path compatibility is unqualified:** preserve v1.2 identity and failure semantics, but make no cross-platform save-file interoperability or power-loss promise.
- **Hosted result binding is a required pending gate:** no hosted execution or completion is claimed; require exact source/ref/workflow/artifact identity before a later authorized dispatch.
- **Broader support and independent gates remain separate:** other distros, hardware, core profiles, browser Keychain/native/rendered acceptance, NES receipt, Playstead, and the macOS v1.0 release do not inherit this outcome.

## Sources

### Project evidence

- [v1.2 milestone audit](../../milestones/v1.2-MILESTONE-AUDIT.md) and [v1.2 milestone context](../../milestones/v1.2-MILESTONE-CONTEXT.md) — accepted profile-aware player and audited DMG save semantics.
- [Linux profile-aware feature landscape](FEATURES.md), [architecture analysis](ARCHITECTURE.md), [stack research](STACK.md), and [pitfalls review](PITFALLS.md) — candidate scope, boundaries, alternatives, and evidence gates.
- [Global product roadmap](../../../../PRODUCT-ROADMAP.md), [macos-player state](../../STATE.md), and [browser-host v2.3 audit](../../../browser-host/milestones/v2.3-MILESTONE-AUDIT.md) — current portfolio ordering and preserved blocker.
- [Muhtari profile](../../../../../docs/muhtari-profile.md), [GabbaBoy profile](../../../../../docs/gabbaboy-profile.md), [GabbaBoy source pin](../../../../../cmake/GabbaBoyProbe.cmake), [DMG fixture provenance](../../../../../tests/fixtures/gabbaboy/README.md), and [existing API 8 Linux workflow](../../../../../.github/workflows/muhtari-api8-linux.yml) — exact integrations and the distinct Linux precedent.

### Primary platform sources checked by the research on 2026-11-21

- [SDL 3.4.20 upstream release](https://github.com/libsdl-org/SDL/releases/tag/release-3.4.20), [SDL CMake integration](https://wiki.libsdl.org/SDL3/README-cmake), and [SDL Linux build/runtime guide](https://wiki.libsdl.org/SDL3/README-linux) — candidate version, target, build options, and backend dependencies.
- [SDL video API](https://wiki.libsdl.org/SDL3/CategoryVideo), [event API](https://wiki.libsdl.org/SDL3/CategoryEvents), [audio API](https://wiki.libsdl.org/SDL3/CategoryAudio), [audio-device API](https://wiki.libsdl.org/SDL3/SDL_OpenAudioDevice), and [audio-stream callback contract](https://wiki.libsdl.org/SDL3/SDL_AudioStreamCallback) — host services, device conversion, event and callback threading.
- [SDL open-file dialog API](https://wiki.libsdl.org/SDL3/SDL_ShowOpenFileDialog), [dialog callback contract](https://wiki.libsdl.org/SDL3/SDL_DialogFileCallback), [SDL event polling](https://wiki.libsdl.org/SDL3/SDL_PollEvent), and [SDL development FAQ](https://wiki.libsdl.org/SDL3/FAQDevelopment) — async callback lifetime and main-thread/event-pump constraints.
- [XDG Desktop Portal FileChooser](https://flatpak.github.io/xdg-desktop-portal/docs/doc-org.freedesktop.portal.FileChooser.html), [Portal Request interface](https://flatpak.github.io/xdg-desktop-portal/docs/doc-org.freedesktop.portal.Request.html), and [XDG Base Directory specification](https://specifications.freedesktop.org/basedir/latest/) — picker completion/cancellation, advisory filters, and save directory rules.
- [Ubuntu package search for `libsdl3-dev`](https://packages.ubuntu.com/libsdl3-dev), [Ubuntu Noble CMake package](https://packages.ubuntu.com/noble/cmake), [Ubuntu Noble GCC 13 package](https://packages.ubuntu.com/noble/amd64/gcc-13), and [GTK4 `GtkFileDialog`](https://docs.gtk.org/gtk4/class.FileDialog.html) — package availability, target toolchain, and toolkit alternative.

---
*Research completed: 2026-11-21*

*Ready for roadmap discussion: yes; v1.3 and SDL dependency remain unselected.*
