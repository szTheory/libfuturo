# Technology Stack: Linux Profile-Aware Reference Player

**Project:** libfuturo, proposed `macos-player` v1.3 successor  
**Researched:** 2026-11-21  
**Confidence:** MEDIUM  
**Decision status:** Recommendation for milestone discussion; no platform or dependency selection is approved by this research.

## Recommendation

Target one Linux configuration: Ubuntu 24.04 LTS, x86_64. Keep the SDK and core adapters in C17, built with the existing CMake/CTest path, and add a separate, optional Linux player target. For that target, use SDL3 3.4.20 as a host-only dependency, built from its exact upstream source archive and linked statically into the player. SDL provides one C API for the window, keyboard/event loop, fullscreen, and PCM queue/conversion needs. This is a better fit for the current small raster-and-keyboard host than assembling Linux window, audio, and dialog APIs individually. This recommendation assumes the initial UI remains small; if accessible menus and native controls become a central requirement, GTK4 deserves a fresh decision.

SDL3 3.4.20 is the current stable release checked on this date, released 2026-11-03. The earlier v1.3 memo's 3.4.16 candidate is stale. Use the exact source tarball and its upstream-published SHA-256 below; do not fetch a moving branch. Ubuntu 24.04 does not publish `libsdl3-dev` in its package archive, so do not make a PPA or another unowned package source part of the build. The static link avoids requiring a separately installed `libSDL3.so` for this app, while the app still depends on the selected host's Linux display and audio runtime libraries.

This is a stack recommendation, not a Linux qualification claim. Preserve the exact v1.2 profile pins as inputs to any later Linux work:

| Core package | Exact source | API / profile | Configuration |
|---|---|---|---|
| Muhtari v0.10.0 | `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` | API 7, `muhtari-ntsc-v1` | `muhtari-ntsc-joystick-default` |
| GabbaBoy v0.3.0 | `a3f3390451f9a893aa47475f15a722ada86daaa6` | `gabbaboy-dmg-v1` | `gabbaboy-dmg-default` |

Those exact routes have v1.2 macOS evidence. Neither is Linux-qualified by that evidence or by the existing API 8 Linux checks.

## Recommended Stack

| Technology | Version / target | Purpose | Why |
|---|---|---|---|
| Ubuntu x86_64 | Ubuntu 24.04 LTS; GitHub Actions `ubuntu-24.04` | First Linux build and qualification target | One bounded distribution/architecture profile. GitHub's runner image documentation identifies this label as x64; keep the OS label explicit rather than using `ubuntu-latest`, which migrates between LTS releases. |
| GCC | GCC 13 from Ubuntu Noble; archive package currently 13.3.0 for amd64 | Compile the C SDK, adapters, and host | Matches the existing C17 project. Record the actual compiler version in qualification evidence because Ubuntu security updates and hosted images roll forward. |
| CMake / CTest | Existing minimum CMake 3.25; Ubuntu Noble archive package 3.28.3 | Configure, build, install, and test | The repository already uses CMake and CTest; no build-system migration is needed. GitHub's runner image currently provides a newer CMake, so record its actual version rather than assuming the hosted image and Noble archive are identical. |
| SDL3 | 3.4.20, stable release from 2026-11-03 | Window, keyboard events, fullscreen, PCM output, and open-file dialog | C API fits the C host. It covers the platform boundary that a local framebuffer helper cannot provide and limits direct Linux backend decisions to one dependency. Build only for the Linux player target; keep it out of the installed SDK and public API. |
| SDL CMake target | `SDL3::SDL3` | Link SDL to the player | Upstream guarantees this target for its CMake integration. Configure SDL as static for the first app artifact, so the player does not depend on the user having a separate SDL3 shared-library package installed. Revisit the packaging choice if a repository-wide Linux distribution format is selected. |

### Existing project conventions to retain

- The root build already declares C17, `C_STANDARD_REQUIRED`, and no compiler extensions, with CMake 3.25 as the minimum. Keep the Linux host in its own target and source boundary instead of adding platform APIs to the SDK.
- Existing core probes use CMake `FetchContent` with exact core identities and follow-up validation. Apply the same reproducibility rule to SDL, using its immutable release archive plus `URL_HASH` rather than a mutable branch.
- Keep the host consuming installed LibFuturo artifacts through the public API. A successful SDK build or SDL-backed synthetic window alone does not verify the selected core profiles at the public consumer boundary.

Example dependency declaration for a later implementation plan (not executed here):

```cmake
include(FetchContent)
FetchContent_Declare(SDL3
  URL https://github.com/libsdl-org/SDL/releases/download/release-3.4.20/SDL3-3.4.20.tar.gz
  URL_HASH SHA256=f3bb06f55bed9557227a700af2ea62e49497ebdf58037732a731a5fb3ef8581f
)
set(SDL_SHARED OFF CACHE BOOL "" FORCE)
set(SDL_STATIC ON CACHE BOOL "" FORCE)
FetchContent_MakeAvailable(SDL3)
target_link_libraries(linux_player PRIVATE SDL3::SDL3)
```

## SDL Integration Boundary and Maintenance Cost

Use SDL for operating-system services only. Keep session policy, profile identity, guest-time handling, battery-save ownership, and SDK semantics in existing LibFuturo code. A small project-owned adapter around SDL events and audio submission is appropriate; it should translate SDL callbacks/events into the host's existing serialized session operations instead of allowing dialog callbacks or device threads to call into a core session directly.

SDL3 has the relevant window and keyboard event APIs and can use either its 2D renderer or the window surface; a GPU API is not required for the selected pixel-raster host. Its audio API is based on `SDL_AudioStream`, which accepts queued interleaved PCM and can convert formats. Do not add a separate renderer or audio package for this scope without evidence that SDL's built-in path is insufficient.

Treat the file dialog as the main Linux-specific integration risk. `SDL_ShowOpenFileDialog` is asynchronous; its callback may run on another thread. On Linux, SDL documents that dialogs may depend on XDG Desktop Portal, DBus, and an active event loop, with portal and Zenity as Unix dialog-driver choices. Marshal the chosen path back to the host event loop and retain the existing safe content replacement/error behavior. A mocked callback can verify host state transitions, but only a native Ubuntu desktop run can verify the actual dialog backend. Headless CI or Xvfb does not qualify desktop portals or real audio devices.

The dependency cost is one additional upstream library to pin, build, review for updates, and credit in any distributed app. Its upstream license is zlib; preserve its notice in a packaged artifact. The return is avoiding separate host implementations for X11/Wayland window/input, PipeWire/PulseAudio/ALSA audio, and portal/D-Bus dialogs. SDL runs in the same trusted process as the selected core and is not a sandbox or crash boundary; keep the existing in-process trust statement unchanged.

## Alternatives Considered

| Choice | Maintenance and security cost | Use when | Recommendation |
|---|---|---|---|
| Small local helper only | Cheap for pixel scaling, keyboard-map translation, and event-to-session state; it cannot create a Linux window, submit audio, or provide a native file picker. Those gaps still require platform APIs. | Implementing project-owned logic above a platform backend. | Keep small helpers where ownership is clear; do not present one as a replacement for SDL. |
| Direct Linux APIs | No SDL dependency, but splits the app across X11 and Wayland display/input, audio APIs such as PipeWire or PulseAudio, and desktop file-picker/portal DBus protocols. More code paths and service integration must be owned and tested. | A measured requirement cannot be met by SDL or a concrete deployment needs a specific backend. | Not the lowest-maintenance first route. |
| GTK4 | A mature C/GObject desktop toolkit with accessible controls and an asynchronous `GtkFileDialog` (available since GTK 4.10); it supplies more native widget structure, but brings a wider toolkit/runtime surface, and audio still needs a separate decision. | The app requires discoverable menus, buttons, focus behavior, or native desktop accessibility beyond a small raster view and fixed keyboard controls. | Reconsider before implementation if the accepted UI contract needs these widgets. Do not add GTK just for one file dialog. |
| SDL3 3.4.20 | One host-only third-party dependency and an SDL update obligation; official Noble packages do not include SDL3, so pin/build the source and retain its notice. SDL abstracts the necessary window/input/audio surfaces in one C API. | Small profile-aware native player with raster output, keyboard input, PCM audio, and a file-open journey. | Recommended candidate. Keep optional and outside the SDK. |

## Installation and Build Notes

There is no `apt install libsdl3-dev` route on Ubuntu 24.04 according to the current Ubuntu package index; it lists SDL3 development packages for later Ubuntu releases, not Noble. For a reproducible Ubuntu 24.04 build, fetch the exact SDL 3.4.20 source archive with the SHA-256 above and build it as part of the optional player dependency graph. SDL's own Linux build guide lists feature-specific development packages; choose only the dependencies needed by the configured SDL backends rather than installing the full “all features” list by default.

Use the existing SDK options for Muhtari API 7 and GabbaBoy, with their exact revisions validated by the current probe logic. The future Linux consumer must build/install those profiles, relocate the install prefix, deny access to checkout/build/staging paths, and exercise both profiles through public `lf_*` calls before the host is considered useful. The player then adds a distinct native window/audio/dialog acceptance path on the same exact pins.

## Uncertainty and Evidence Gaps

- The proposed milestone is not selected yet, and SDL is not an approved project dependency.
- Ubuntu 24.04 x86_64 is a recommended first target, not an established support row. The exact hosted runner image and compiler patch revisions change; capture them from each run.
- Ubuntu's archive lacks SDL3 development files. The static-link choice avoids a separate SDL runtime install, but final Linux app packaging and its remaining shared system-library dependencies are not yet selected.
- Portal/DBus and real audio behavior need a native Ubuntu desktop acceptance environment. Existing Linux API 8 consumer evidence is not evidence for Muhtari API 7, GabbaBoy DMG, or a visible player.
- SDL's file dialog has asynchronous callback/thread behavior. A focused host adapter and a cancellation/retry/shutdown prototype should establish that SDL's callback model fits the existing host lifecycle before broadening app work.
- If accessible native controls become required, compare GTK4 against the accepted UI contract before coding the interface; SDL alone is not a widget toolkit.

## Sources Checked on 2026-11-21

External factual claims use official upstream, Ubuntu, GitHub, or toolkit documentation. The source-provider confidence classifier returned MEDIUM for cross-checked web findings; recommendation-level judgments are inferences from those sources and the repository's existing boundaries.

- [SDL 3.4.20 upstream release](https://github.com/libsdl-org/SDL/releases/tag/release-3.4.20) — latest stable release checked; released 2026-11-03; upstream archive SHA-256 used above.
- [SDL3 window and video API](https://wiki.libsdl.org/SDL3/CategoryVideo) — windowing, fullscreen, event interaction, renderer/surface options.
- [SDL3 audio API](https://wiki.libsdl.org/SDL3/CategoryAudio) — PCM streams, audio queueing, conversion, and device binding.
- [SDL3 open-file dialog API](https://wiki.libsdl.org/SDL3/SDL_ShowOpenFileDialog) and [dialog driver hint](https://wiki.libsdl.org/SDL3/SDL_HINT_FILE_DIALOG_DRIVER) — asynchronous callbacks and Unix portal/Zenity driver behavior.
- [SDL3 CMake integration](https://wiki.libsdl.org/SDL3/README-cmake) — system or source integration and `SDL3::SDL3` target.
- [SDL3 Linux build guide](https://wiki.libsdl.org/SDL3/README-linux) — backend/build dependencies and runtime feature availability.
- [Ubuntu package search for `libsdl3-dev`](https://packages.ubuntu.com/libsdl3-dev), [Ubuntu Noble CMake package](https://packages.ubuntu.com/noble/cmake), and [Ubuntu Noble GCC 13 package](https://packages.ubuntu.com/noble/amd64/gcc-13) — target distribution package availability and compiler/build-tool versions.
- [GitHub Actions runner image inventory](https://github.com/actions/runner-images) and [Ubuntu 24.04 image software list](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2404-Readme.md) — runner labels, x64 architecture, and rolling tool inventory.
- [GTK4 `GtkFileDialog`](https://docs.gtk.org/gtk4/class.FileDialog.html) — asynchronous GTK file-picker API available since GTK 4.10.
- [XDG Desktop Portal documentation](https://flatpak.github.io/xdg-desktop-portal/docs/) — D-Bus portal interfaces and desktop-specific backends.
- [PipeWire API documentation](https://docs.pipewire.org/page_api.html) — direct stream/client API alternative for audio.
- [SDL upstream repository](https://github.com/libsdl-org/SDL) — upstream identifies the project license as zlib.

Repository conventions checked: [`CMakeLists.txt`](../../../../../CMakeLists.txt), [`MuhtariProbe.cmake`](../../../../../cmake/MuhtariProbe.cmake), [`GabbaBoyProbe.cmake`](../../../../../cmake/GabbaBoyProbe.cmake), and the existing [`muhtari-api8-linux.yml`](../../../../../.github/workflows/muhtari-api8-linux.yml). No build, test, Linux run, or dependency change was performed for this research task.
