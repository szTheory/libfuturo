---
phase: "5"
slug: "a78-and-dmg-in-one-macos-player"
researched: "2026-11-19"
confidence: HIGH
---

# Phase 5: A78 and DMG in One macOS Player — Research

<user_constraints>
## User Constraints

### Locked Decisions
- **D-01:** Keep one profile-aware reference app and use the existing file-open entry point to route A78 and the selected DMG profile through LibFuturo's public SDK. Keep Playstead a separate direct SDK consumer.
- **D-02:** Offer only the selected Muhtari A78 and GabbaBoy DMG routes in this app. Report CGB-only content as unsupported; do not expose a CGB route or claim broader game compatibility.
- **D-03:** Preserve local single-file content selection and the current native AppKit interaction style. Keep PAL companion work as a separate product path; do not add it to this A78/DMG profile selector.
- **D-04:** Present the DMG's profile-reported 160×144 output with the selected profile's expected pixel colors and aspect-preserving scaling. Preserve the existing A78 dimensions, palette, scaling, and production-view behavior.
- **D-05:** Use this fixed DMG keyboard map: Arrow keys for directions, Z for A, X for B, Return for Start, and Shift for Select. Document the map and make it available with the in-app control help. Do not add rebinding UI or physical-controller support.
- **D-06:** Release held input when focus is lost or the session closes. Preserve the established A78 controls, console Select/Reset, pause/resume, mute, open/close, and ordered shutdown behavior.
- **D-07:** Submit GabbaBoy's signed 16-bit, 48 kHz stereo output with left/right channels preserved. Keep the established A78 audio and mute behavior.
- **D-08:** Use ordinary native macOS full-screen entry and exit for both profiles. Keep the same active session and guest progress across the transition.

### Agent Discretion
- Choose the smallest AppKit-native presentation changes needed to show profile-appropriate control help and errors while preserving the existing window hierarchy and accessibility behavior.
- Choose the internal adapter boundaries needed to handle the two supported profiles' reported video and audio formats without changing the public SDK contract.
- Use generated fixture and test-only seams to verify real profile routing, literal production-view output, channel preservation, input release, and full-screen lifecycle.

### Deferred / Out of Scope
- Local DMG battery persistence, identity refusal, and write-failure recovery are Phase 6 work.
- Machine snapshots, CGB support, rebind UI, physical controllers, library management, and cross-platform support are outside this milestone.
</user_constraints>

<architectural_responsibility_map>
## Architectural Responsibility Map

Single-tier native macOS application. AppKit owns file selection, window lifecycle, controls, and presentation. The LibFuturo public SDK and its selected in-process cores own profile/session semantics; host adapters translate profile output for AppKit/AVFAudio. No service or database is introduced.
</architectural_responsibility_map>

<research_summary>
## Summary

The host currently validates one compile-time Muhtari profile, maps indexed pixels through a fixed A78 palette, configures mono S16 input to AVAudioEngine, and uses a fixed A78 input map. The shared-player change should select one of two explicitly supported public profiles at the session boundary, validate the full profile tuple before using its buffers, and carry profile metadata to display, input, and audio adapters. Keep the serialized core session lifecycle and bounded audio callback model already established by the app.

The DMG profile reports 160×144 `LF_VIDEO_INDEX8`, with a raw shade byte per pixel, and signed-16 interleaved stereo at 48 kHz. Its documented steady cadence is 262,144 / 4,389 frames per second, and positive advances can return zero work while CPU STOP waits for a VBlank. Its documentation explicitly leaves the four-shade color table to the host; the public profile does not provide RGB values. The app therefore needs a documented four-entry DMG display table and literal production-view tests. `audio_produced_samples` is a count of scalar channel values, so stereo frame count is `count / 2`; preserve interleaved left/right order and retain the existing A78 mono route.

**Primary recommendation:** Add a profile descriptor selected by the existing open flow, keep session/profile validation authoritative, and pass the validated descriptor through input, display, and audio adapters. Use AppKit's native full-screen collection behavior and transition while leaving the active session untouched.
</research_summary>

<standard_stack>
## Standard Stack

| Existing component | Purpose | Phase 5 use |
|---|---|---|
| C17 / Objective-C | SDK and macOS host implementation | Preserve existing implementation languages |
| AppKit | Native window, picker, menu, alerts, and key events | Extend the current single-window player |
| AVFAudio / AVAudioEngine | Buffered native audio output | Configure channel-aware formats for mono A78 and stereo DMG |
| CMake / CTest | Installed SDK host build and focused checks | Extend the canonical macOS player harness |

No new dependency or UI framework is warranted.
</standard_stack>

<architecture_patterns>
## Architecture Patterns

### Data flow

```text
Open picker (.a78 / .gb / .gbc convenience)
  -> selected supported profile + bounded file read
  -> public SDK create / load / input / advance on serialized session queue
     -> indexed pixels -> profile palette -> immutable RGBA surface -> AppKit game view
     -> S16 interleaved PCM -> channel-aware bounded buffers -> AVAudioEngine
  -> standard NSWindow full-screen transition (same session remains active)
```

Extensions are picker conveniences; they do not establish that content is supported. Keep DMG and CGB routes separate: only the selected DMG profile is offered, and unsupported content must reach a retryable unsupported/error path. Do not call a core directly from the UI.

### Existing analogs to extend

| Concern | Existing implementation | Evidence and direction |
|---|---|---|
| Profile validation / session ownership | `src/macos-host/LFHostSession.m:340-381, 905-945, 967+` | Exact profile tuple checks and serialized create/load lifecycle; replace build-time-only selection with an explicit supported-profile descriptor while retaining strict validation. |
| Video conversion / fit | `src/macos-host/LFDisplayAdapter.m:91-136` and geometry routines later in the file | Dimension-aware indexed-to-RGBA conversion already validates strides; add profile palette selection, keep A78 palette unchanged, preserve aspect-fit/nearest-neighbor behavior. |
| Audio buffering | `src/macos-host/LFAudioOutput.m:132-189, 433-476`; `LFAudioBufferPool.*` | Existing fixed mono S16-to-float engine and bounded pool; make channel/frame semantics explicit and keep scheduling/callback ownership bounded. |
| Input state | `src/macos-host/LFInputState.m:14-76, 94-127, 140-183` | Key tracking, supported-mask filter, focus clearing already exist; select a fixed mapping by profile and preserve key-up/focus release. Use key codes for Return/Shift and arrows. |
| AppKit shell | `src/macos-host/LFHostApplication.m:1278-1318` plus picker/menu construction | Preserve the existing one-window/picker hierarchy; mark the player window `fullScreenPrimary`, use standard View > Enter Full Screen action, and do not restart the guest on transition. |
| Installed-host checks | `tests/installed-macos-host/CMakeLists.txt:606-739` | Existing input, display, audio, native-window, open-retry, and lifecycle executables are the preferred extension points. Add generated DMG fixture routing and full-screen/session continuity evidence. |
| Canonical build | `scripts/check-macos-player.sh:142-203` | Current build pins Muhtari API 7 and disables GabbaBoy; update this canonical command for both selected profiles and retain product-only versus test-host separation. |

### Apple framework guidance

- `NSWindowCollectionBehaviorFullScreenPrimary` marks the main player window as able to enter full-screen. AppKit exposes `toggleFullScreen:` for entry and exit; keep transition delegates free of session close/recreate behavior. See [NSWindow collection behavior](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct/fullscreenprimary) and [NSWindow](https://developer.apple.com/documentation/appkit/nswindow).
- `AVAudioFormat` accepts common format, sample rate, channel count, and interleaving. Build source/engine formats from the validated profile's channels; do not reinterpret stereo scalar values as frames. See [AVAudioFormat initializer](https://developer.apple.com/documentation/avfaudio/avaudioformat/init%28commonformat%3Asamplerate%3Achannels%3Ainterleaved%3A%29?language=objc).

### Pitfalls

- **Apply the A78 palette to DMG indices:** the A78 palette is a 256-entry color table; DMG indices are four raw shades. Select a separate, explicit four-color host table and test exact RGBA output.
- **Count interleaved values as frames:** a DMG maximum is 1,608 scalar S16 values (804 stereo frames). Validate even counts, convert complete frames, and preserve left/right channel identity.
- **Assume every positive advance returns one frame:** a DMG STOP wait can return zero work before the next VBlank. Treat the documented no-work result as a valid wait, retain the last displayed frame, and keep input capable of waking the guest.
- **Let profile IDs drift from metadata:** validate core/profile/configuration, API revision, input mask, video tuple, rate, channels, and audio bound before allocation or interpretation.
- **Restart on full-screen callbacks:** AppKit changes window state; it must not trigger open, stop, reset, or new SDK instance creation.
- **Map non-character keys through text:** arrows, Return, and Shift should use stable AppKit key codes; ensure key-up releases the same tracked key and focus loss clears all bits.
</architecture_patterns>

<dont_hand_roll>
## Don't Hand-Roll

| Problem | Avoid | Use |
|---|---|---|
| Window full-screen transitions | Custom borderless-window resizing or replacement windows | AppKit `fullScreenPrimary` collection behavior and `toggleFullScreen:` |
| Profile capability discovery | Guessing by raster size or extension alone | `lf_get_profile` plus explicit tuple validation; use file extension only as picker convenience |
| Audio unit conversion | Treating scalar values as frames or collapsing channels | Validated profile channel count and AVAudioFormat's channel/interleaving representation |
| Save/snapshot behavior in this phase | Ad-hoc persistence or host snapshots | No persistence here; local game RAM is Phase 6 and snapshots are deferred |
</dont_hand_roll>

<validation_architecture>
## Validation Architecture

Use the existing macOS arm64 installed-host path. `./scripts/check-macos-player.sh --build` configures/builds the SDK, installs a local prefix, builds the product-only app, then builds installed-host tests. Run the focused CTest subsets for profile/session, display, input, audio, and native full-screen/lifecycle; run the complete host CTest suite and canonical docs/product checks after integrating. Generate the DMG fixture in the build tree from the existing project-authored fixture builder; do not track ROM bytes. Keep the product-only build free of fixture dependencies.

| Acceptance area | Evidence |
|---|---|
| A78 + DMG selection and CGB refusal | Public SDK installed-host session tests using generated A78 and DMG fixtures; assert selected IDs, exact metadata, unsupported status, and lifecycle cleanup. |
| Picture and scaling | Production display-view tests capture literal A78 and DMG RGBA pixels, dimensions, letterboxing, and nearest-neighbor fit. |
| Fixed controls / release | Input-state and session tests cover each DMG button, multiple held keys, key-up, focus loss, replacement, and close; preserve A78 map and console actions. |
| Audio | Audio tests assert 48 kHz S16 stereo format, complete interleaved frames, distinct left/right channel values at output, mute behavior, bounded buffer ownership, and A78 mono regression. |
| Full-screen continuity | Native app harness enters and exits standard full-screen with each fixture and confirms the same session generation/instance, advancing guest sequence, and no close/reopen/reset. |
| Product boundary and docs | Product-only build has no fixture inputs; docs enumerate only the supported profiles and fixed key map. |

The current harness already contains focused input/display/audio and native lifecycle tests but no full-screen continuity assertion. Existing tests are the extension points; no separate framework is needed.
</validation_architecture>

<security_notes>
## Security Notes

ROM files are untrusted input to trusted in-process selected cores. Preserve the profile maximum-content bound, do not log or expose full paths/content bytes, and keep content parsing and core calls on the existing session boundary. CGB is not a profile-selection option. Full-screen must not broaden privileges or alter the in-process trust model. Phase 5 does not persist save data; Phase 6 owns that boundary.
</security_notes>

<open_questions>
## Open Questions

No architectural blocker remains. The SDK intentionally supplies shade indices rather than an RGB palette; planning should choose and lock one app-owned four-shade DMG table, then make it a literal test oracle and label it as a host display palette in docs. All other scope decisions are recorded in `05-CONTEXT.md`.
</open_questions>

<sources>
## Sources

### Primary
- `docs/gabbaboy-profile.md:96-123, 207-222` — selected DMG dimensions, raw indexed shade output, S16 interleaved stereo bounds, host-owned palette, supported media limits.
- `include/libfuturo/libfuturo.h:48-60, 82-92, 153-154, 169-215, 318+` — public video/audio/input/profile/session contract.
- `src/macos-host/LFHostSession.m`, `LFDisplayAdapter.m`, `LFAudioOutput.m`, `LFInputState.m`, `LFHostApplication.m` — current host patterns described above.
- `tests/installed-macos-host/CMakeLists.txt` and `scripts/check-macos-player.sh` — current installed-host checks and canonical macOS arm64 build.
- [Apple AppKit `fullScreenPrimary`](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct/fullscreenprimary), [Apple `NSWindow`](https://developer.apple.com/documentation/appkit/nswindow), and [Apple `AVAudioFormat` initializer](https://developer.apple.com/documentation/avfaudio/avaudioformat/init%28commonformat%3Asamplerate%3Achannels%3Ainterleaved%3A%29?language=objc) — current native full-screen and channel-format APIs.
</sources>

<metadata>
## Metadata

**Research scope:** Existing AppKit player; public profile/session boundary; indexed DMG video; interleaved stereo conversion; keyboard routing; native full-screen; installed-host validation.

**Confidence:** HIGH for SDK and current code contracts; HIGH for the Apple API behavior verified in current official documentation; MEDIUM for the app-owned DMG color table because the public profile deliberately leaves this choice to the host.

**Research date:** 2026-11-19
**Valid until:** 2026-12-19 for stable native APIs and current-tree architecture; recheck source facts if host files change before execution.
</metadata>

---

*Phase: 05-a78-and-dmg-in-one-macos-player*
*Research completed: 2026-11-19*
*Ready for planning: yes*
