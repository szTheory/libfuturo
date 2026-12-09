# Next macOS Player Milestone: Current Recommendation

**Prepared:** 2026-11-20, before selecting the next `macos-player` milestone. This is a decision memo, not an approval or milestone context.

## Recommendation

Promote the Linux profile-aware reference host to the next milestone, provisionally v1.3, for the already qualified Atari 7800 and GabbaBoy DMG profiles. Keep one reference app per platform and consume the public LibFuturo package. Make the first phase prove the two exact profiles through a native Linux source and relocated installed consumer; follow with the SDL/toolkit host only after a small Linux UI/audio/dialog feasibility check succeeds.

The work is worthwhile now because v1.2 completed the profile-aware macOS proof, while a Linux host tests whether the public core/host seam and host-owned behavior transfer to a second native OS. This advances the project’s stated native-platform goal. This is an inference from accepted project direction and current evidence, not a measured adopter demand or portability result.

## Comparison with the current roadmap

| Decision point | Current roadmap proposal | Current evidence | Updated recommendation |
|---|---|---|---|
| Outcome | Linux profile-aware host for qualified A78 and DMG | v1.2 is complete for local macOS arm64. It did not test Linux. The roadmap’s completed-macOS prerequisite is satisfied. | Keep the candidate and promote it, scoped to the two named profiles and one Linux target. |
| Exact cores | Confirm pins | The worktree pins Muhtari API 7 at v0.10.0 / `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` and GabbaBoy v0.3.0 / `a3f3390451f9a893aa47475f15a722ada86daaa6`. These are the v1.2 qualified routes, not new Linux qualification. | Record the exact tuples in requirements and bind fresh Linux evidence to them. |
| Linux toolchain | Confirm Linux toolchain | The repo has a native Ubuntu 24.04 API 8 workflow and API 8 Linux/x86_64 relocation path. That proves an existing pattern for the SDK consumer, not the selected API 7 A78 + GabbaBoy pair or a Linux player. The machine-state Linux qualification record still has its exact-source hosted gate pending. | Reuse Ubuntu 24.04/x86_64 as the first CI target, but treat it as a host qualification prerequisite, not completed support. |
| Installed consumer | Confirm relocated installed-consumer route | `relocate-muhtari-api8.sh` accepts Linux/x86_64; the general relocated consumer and GabbaBoy relocation path are Darwin/arm64 only. The player build script also explicitly requires macOS arm64. No current Linux relocated A78+DMG host route exists. | Add a Linux relocated consumer covering both selected profiles before claiming the host works. |
| Window/audio/input | Choose from current evidence | The old proposal correctly left this open. Current official SDL3 docs cover windows, keyboard/events, fullscreen, PCM audio streams, and file dialogs. Its Linux file dialog may require XDG portals, DBus, and an event loop; callback threading is asynchronous. | Use SDL3 as the leading prototype, not a frozen dependency. Test the real Ubuntu dialog/event/audio path first. Compare GTK only if discoverable accessible host controls or portal behavior do not meet the player contract. |

The proposal is **not out of date in direction**. Its prerequisite list is partly stale: macOS v1.2 is now complete; an Ubuntu 24.04/API 8 foundation exists; but neither item qualifies the exact A78+DMG Linux route. The largest remaining gap is a native Linux installed-consumer and player boundary. The latest macOS-player state still says the successor is unselected, and the v1.2 audit limits all evidence to generated fixtures on macOS arm64. See the [rolling roadmap](../../../PRODUCT-ROADMAP.md), [workstream state](../STATE.md), [v1.2 audit](../milestones/v1.2-MILESTONE-AUDIT.md), and [v1.2 archived roadmap](../milestones/v1.2-ROADMAP.md).

## Why this beats the nearest alternatives

| Alternative | Why it is weaker now |
|---|---|
| Continue polishing the macOS player | v1.2 closed its selected requirements and the recent dogfood follow-up added pause/resume. No newer high-impact product gap is recorded for this workstream. Settings/controller work is explicitly lower priority and would require new scope or device evidence. |
| Finish the earlier macOS release milestone | Its exact-source/ref/workflow binding and notarization access remain pending. The gate is separate from v1.2 and does not block independent project-owned work. Do not re-open or weaken it as part of a Linux milestone. |
| Start Playstead integration | Playstead remains parked and is not a dependency for independent LibFuturo work. |
| Continue machine-state v1.9 Linux qualification here | That is a different workstream and exact-source gate. The player milestone should not duplicate or silently take ownership of it. |

## Suggested boundary and evidence

- **Target:** one native Linux x86_64 configuration, starting with Ubuntu 24.04 CI. This does not claim support for all distributions, architectures, window systems, or physical devices.
- **Profiles:** Muhtari API 7 `muhtari-ntsc-v1` and GabbaBoy `gabbaboy-dmg-v1` / `gabbaboy-dmg-default`, at the exact pins above. Keep generated fixtures, current licenses/notices, and source/package identities bound to results.
- **Consumer seam:** build and install LibFuturo, move the prefix, deny the consumer access to checkout/build/staging, then exercise both profiles through public `lf_*` calls. Do not treat existing API 8 Linux checks as A78 or DMG evidence.
- **Player behavior:** open/cancel/replace content safely; present generated video, map the documented keyboard controls, submit the named audio formats, and verify pause/reset/fullscreen/quit lifecycle. Preserve DMG battery-save identity and fresh-process restore if the Linux host is presented as parity with v1.2.
- **UI/library candidate:** prototype SDL 3.4.16 first for window/input/audio and open-file dialog. SDL’s official Linux guide lists platform-specific build packages and runtime-enabled features, so pin the actual toolchain and test setup instead of claiming broad distro coverage. The SDL file-dialog API is asynchronous and Linux can depend on XDG Portal + DBus; assert cancellation, callback-thread handoff, retry, and shutdown behavior. If a discoverable accessible control surface is required beyond keyboard shortcuts and the system picker, evaluate GTK as an explicit alternative before freezing this dependency.
- **Verification:** execute on native Ubuntu x86_64, bind source ref/workflow to the tested commit, and capture generated-oracle outputs plus install/consumer/player identities. A virtual display/audio sink can verify Linux code paths but cannot establish physical display, sound, controller, or desktop-compositor behavior; keep those claims out unless separately evidenced. Preserve the macOS regression route.

## Current unknowns and risks

1. **No native Linux run for these two profiles:** API 8 Linux work is partial, and its own hosted exact-source gate is pending. A native Ubuntu A78+DMG run remains necessary.
2. **UI semantics:** SDL3 has no general application widget/menu layer in the inspected APIs. A minimal keyboard-driven player is a reasonable reference surface; if accessible discoverability requires menus or controls, GTK may be the better frontend despite the larger UI/audio integration surface.
3. **Dialog services:** SDL’s Linux picker may rely on portal/DBus services that a bare CI runner does not supply. Decide whether to install a portal backend in CI, use a narrowly scoped test seam for the picker callback, or use another native-dialog path. Do not call a mock picker proof of the desktop picker.
4. **Local environment:** this worktree’s recent source/roadmap changes are uncommitted. Hosted execution must wait until the exact tested commit is on an authorized remote ref containing the workflow; the standing CI authorization does not remove this binding.

## Current official SDL sources checked

- [SDL 3.4.16 release](https://github.com/libsdl-org/SDL/releases/tag/release-3.4.16) — stable bug-fix release dated 2026-09-02. Used as a candidate version only; recheck when planning/building.
- [SDL video API](https://wiki.libsdl.org/SDL3/CategoryVideo) — windowing, fullscreen, and input interaction events.
- [SDL events API](https://wiki.libsdl.org/SDL3/CategoryEvents) — keyboard and window event loop.
- [SDL audio API](https://wiki.libsdl.org/SDL3/CategoryAudio) — PCM streams, conversion, device binding and default-device migration.
- [SDL file dialogs](https://wiki.libsdl.org/SDL3/SDL_ShowOpenFileDialog) — async callback; Linux portal/DBus/event-loop caveat.
- [SDL CMake integration](https://wiki.libsdl.org/SDL3/README-cmake) — `find_package(SDL3 CONFIG)` and `SDL3::SDL3` target.
- [SDL Linux build guide](https://wiki.libsdl.org/SDL3/README-linux) — Linux packages vary by platform/backend; features may be enabled at runtime depending on available libraries.

## Decision requested

I recommend promoting the Linux player candidate with the prerequisites and evidence boundary above. If selected, the next GSD step is to confirm the milestone goal and choose whether to research the SDL/GTK integration first; then requirements can keep the toolkit decision open until its feasibility check is decisive.
