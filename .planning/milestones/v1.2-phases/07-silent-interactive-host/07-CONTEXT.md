# Phase 7: Silent Interactive Host - Context

**Gathered:** 2026-11-02
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver one thin native macOS host on the selected local macOS arm64 route. It consumes a relocated installed libfuturo package through only the existing muhtari-ntsc-v1 profile, accepts caller-supplied A78 content, displays the profile's 320 × 242 INDEX8 output, maps every supported joystick control to the keyboard, follows the profile's partial first interval and exact rational steady-state target cadence, and performs ordered cleanup on close and content errors.

This phase is silent. A positive lf_advance still needs its bounded host-owned PCM output buffer, but Phase 7 discards those samples and opens no audio device. Phase 8 owns native audio output. This host does not establish broad game compatibility, hardware accuracy, another platform/profile, Playstead adoption, or crash isolation.
</domain>

<decisions>
## Implementation Decisions

The maintainer selected all discussed areas and directed the workflow to follow the synthesized recommendations. The project's preference is a small, flat dependency surface; use system frameworks and a host-owned adapter where that is simpler than adding a runtime dependency.

### Content opening and failure behavior

- **D-01:** Provide a native AppKit Open panel for interactive use and an optional --content path for automation/developer runs. Both routes use the same bounded reader and the same profile/load path. The generated Muhtari diagnostic is only the automated fixture; the host has no diagnostic-specific behavior.
- **D-02:** Enforce the selected profile's 1,048,704-byte content limit before allocating. Reject empty, non-regular, unreadable, truncated, and over-limit files. An .a78 extension may filter the picker but is not validation. Free caller-owned content after successful load, which copies accepted bytes. Do not write user paths or content bytes to logs, fixtures, or planning records.
- **D-03:** An unreadable or invalid load follows the same controlled cleanup boundary as close: stop scheduling and prevent a queued call from starting, wait for any call already reserved/in flight, destroy the instance, release content/video/audio buffers, and present a native error. Leave no partial session and return to an idle state where the user can retry. Canceling the initial Open panel creates no instance. The picker is not a sandbox; the selected core remains trusted in-process and may affect its host if it fails.

### Keyboard, scheduling, and lifetime

- **D-04:** Use a fixed mapping for both profile ports: port 0 uses arrow keys and Space for Button 1; port 1 uses W/A/S/D and F for Button 1. Show a visible accessible key legend. Track key-down/up in the AppKit responder chain; do not install a global keyboard monitor or add configurable remapping.
- **D-05:** Clear held input when the game view resigns first responder, the window resigns key, or the app resigns active. Submit the latest logical mask with lf_set_input immediately before lf_advance on the serialized guest queue. Input is sampled at the profile's advance-start point; a tap shorter than one frame can be missed. Finer-time/event input is outside this phase.
- **D-06:** Keep AppKit events and presentation on the main thread. One private serial queue owns all libfuturo instance calls, input submission, session/output buffers, and destruction. This keeps synchronous guest work off the native event thread and prevents concurrent calls on an instance.
- **D-07:** Run the first partial interval immediately after successful load. Then schedule against absolute monotonic deadlines derived from the exact profile cadence, 39375000/656711 frames per second. Submit at most one frame per lf_advance and permit only one call in flight. Skip expired deadlines rather than issuing a catch-up burst; under sustained overload guest time can fall behind wall time. The cadence is the exact target schedule, not a real-time delivery guarantee from macOS timers.
- **D-08:** Make stop/call ordering linearizable: close marks the host as stopping before a queued timer handler can reserve new guest work. Cancel scheduling, wait for work already in flight, then destroy and free buffers on the serial owner queue. Keep the AppKit thread responsive while cleanup completes; shutdown cannot be promised to finish within a bound if a core call hangs.
- **D-09:** Publish an immutable latest-frame snapshot to the main thread and coalesce invalidations. Never let AppKit read a buffer while the next lf_advance can overwrite it, and do not build an unbounded queue of stale frames.
- **D-10:** Muhtari requires output capacity for up to 801 PCM samples on every positive advance, even when the host is silent. Allocate that host-owned scratch buffer, pass it to lf_advance, and discard the returned samples without starting an audio device.

### Video palette and presentation

- **D-11:** Copy the warm NTSC palette table from the exact pinned Muhtari host helper into the host-owned display adapter. The helper is not exported by the installed muhtari::muhtari package, so do not add a runtime dependency or resolve it from a source/build tree. Preserve its exact source pin and the required MIT and BSD-3-Clause copyright/license notices.
- **D-12:** Keep source INDEX8 bytes unchanged for the raw-frame oracle; apply the palette only to a separate presentation surface. The table uses 0x00RRGGBB values, so verify host bitmap channel packing explicitly. Describe the displayed colors as an emulator palette approximation, not calibrated Atari hardware output.
- **D-13:** Preserve the exposed 320:242 raster ratio, letterbox the image, and use nearest-neighbor scaling. Use integer backing-pixel scaling where possible. The profile has no pixel-aspect metadata, so do not silently stretch to 4:3 or claim CRT accuracy.
- **D-14:** Verify raw-index output and mapped RGB presentation independently. Use literal RGB expectations for the diagnostic's distinct indices, including the partial startup image; the upstream palette test only spot-checks its NTSC values and is not a complete independent NTSC oracle.

### The agent's Discretion

- Keep Objective-C/AppKit and any required Apple framework linkage on the host target only; do not change the SDK's public C contract or mandatory link surface. The root project currently declares C only, so prefer a separate installed-consumer host project/target if enabling Objective-C globally would couple the SDK to the UI. Use a .app bundle only if an early local launch smoke check shows the selected installed-consumer launch form needs one.
- Choose NSView/Core Graphics versus a layer-backed presentation surface based on deterministic offscreen verification and correct backing-scale behavior. Keep the raw frame and prepared display snapshot owned and race-free.
- Keep the window, Open flow, key legend, and error presentation minimal. No library, recents, multi-game manager, or full player UX is required.

</decisions>

<canonical_refs>
## Canonical References

The active roadmap does not declare a separate phase-specific Canonical refs list. These project-owned files govern this phase and the consumer boundary:

### Scope, architecture, and verification
- [.planning/ROADMAP.md](.planning/ROADMAP.md) § Phase 7 and Scope and Acceptance Limits — accepted boundary, requirements, and authority limits.
- [.planning/REQUIREMENTS.md](.planning/REQUIREMENTS.md) § HOST-01–HOST-07 and Dogfood Path — required host behaviors and fixture/content limits.
- [.planning/PROJECT.md](.planning/PROJECT.md) § Current Milestone, Context, Constraints, and Out of Scope — selected trust model, profile, and project boundaries.
- [.planning/PRODUCT-ROADMAP.md](.planning/PRODUCT-ROADMAP.md) § Immediate — native interactive reference host — rolling product context.
- [.planning/WORKFLOW.md](.planning/WORKFLOW.md) — evidence, agent-owned verification, and project workflow defaults.
- [docs/bootstrap/architecture.md](docs/bootstrap/architecture.md) — ownership, serialized calls, guest time/input, trusted in-process cores, and host/core boundary.
- [docs/bootstrap/verification.md](docs/bootstrap/verification.md) — consumer-boundary tests, generated fixtures, independent oracles, and limits on claims.

### Contract, profile, fixture, and installed package
- [docs/contract.md](docs/contract.md) — shared lifecycle, input, time, output, ownership, and failure contract.
- [docs/muhtari-profile.md](docs/muhtari-profile.md) — selected profile input mask, sample point, frame cadence, first interval, raw video, limits, and PCM capacity.
- [docs/muhtari-session-fixture.md](docs/muhtari-session-fixture.md) — generated diagnostic, raw pixel expectations, input sequence, provenance, and existing oracle limits.
- [examples/muhtari/main.c](examples/muhtari/main.c) — existing public C consumer and bounded content/session handling pattern.
- [tests/installed-consumer/CMakeLists.txt](tests/installed-consumer/CMakeLists.txt) and [tests/installed-consumer/relocate-consumer.sh](tests/installed-consumer/relocate-consumer.sh) — installed package resolution and relocated consumer pattern.
- [CMakeLists.txt](CMakeLists.txt) — current project enables C only and keeps optional Muhtari integration explicit.

### Exact pinned palette and platform references
- [Muhtari host/palette.c at the selected source pin](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/host/palette.c) — warm NTSC table and 0x00RRGGBB channel convention.
- [Muhtari THIRD-PARTY-NOTICES.md at the selected source pin](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/THIRD-PARTY-NOTICES.md) — source provenance and MIT/BSD-3-Clause obligations for the palette.
- [Muhtari CMakeLists.txt at the selected source pin](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/CMakeLists.txt) — distinguishes the installed core package from the separate non-installed host helper.
- [Muhtari palette test at the selected source pin](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/tests/host/test_palette.c) — useful reference, but its NTSC cases are not a complete independent oracle.
- [Atari 7800 Software Guide](https://www.atarihq.com/danb/files/7800%20Software%20Guide.pdf) — color/luminance encoding context; it does not define calibrated RGB output.
- Apple [NSOpenPanel](https://developer.apple.com/documentation/appkit/nsopenpanel), [NSAlert](https://developer.apple.com/documentation/appkit/nsalert), [NSEvent](https://developer.apple.com/documentation/appkit/nsevent), [NSResponder resignation](https://developer.apple.com/documentation/appkit/nsresponder/resignfirstresponder), [window resign-key notification](https://developer.apple.com/documentation/appkit/nswindowdelegate/windowdidresignkey%28_%3A%29), [application resign-active notification](https://developer.apple.com/documentation/appkit/nsapplicationdelegate/applicationdidresignactive%28_%3A%29), and [AppKit accessibility](https://developer.apple.com/documentation/appkit/accessibility-for-appkit) — native content selection, keyboard/focus, error, and accessible status patterns.
- Apple [delayed application termination](https://developer.apple.com/documentation/appkit/nsapplicationdelegate/applicationshouldterminate%28_%3A%29), [dispatch timer scheduling](https://developer.apple.com/documentation/dispatch/dispatch_source_set_timer), [monotonic DispatchTime](https://developer.apple.com/documentation/dispatch/dispatchtime), [dispatch cancellation handlers](https://developer.apple.com/documentation/dispatch/dispatchsourceprotocol/setcancelhandler%28handler%3A%29), and [app responsiveness](https://developer.apple.com/documentation/xcode/improving-app-responsiveness) — asynchronous scheduling, monotonic deadlines, teardown, and UI-thread behavior.
- Apple [Core Animation scaling filters](https://developer.apple.com/documentation/quartzcore/scaling-filters) — explicit nearest-neighbor presentation behavior.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- examples/muhtari/main.c demonstrates querying the selected profile, checking bounded input, creating/loading an instance, providing output buffers, advancing one frame, and destroying the instance. It is a headless CLI example, not native UI code.
- tests/installed-consumer/muhtari_session.c, muhtari_fixture.h, and muhtari_oracle.h provide the owned diagnostic, literal session expectations, and raw INDEX8 validation. They prove the existing public API route, not the new window/palette rendering.
- tests/installed-consumer/CMakeLists.txt and relocate-consumer.sh provide the relocated installed-package consumer, package-path assertions, and public-link pattern.

### Established Patterns
- Consumer targets use find_package(libfuturo CONFIG REQUIRED) and link libfuturo::libfuturo from the staged/moved prefix; they must not reach into source/build trees.
- The Muhtari profile is optional and selected explicitly for the canonical installed proof. The generated diagnostic is test data; the host must remain content-agnostic.
- Instance calls are serialized, guest work is frame-granular, raw video and PCM are host-provided bounded buffers, and the host owns all returned/session buffer lifetimes.
- Source/core libraries are trusted in-process. Error cleanup and size checks do not provide crash containment or a sandbox.
- No existing AppKit, Objective-C, display, keyboard, or audio-device host implementation was found. Top-level CMake currently enables only C17.

### Integration Points
- Add the macOS host as a separate installed-package consumer and keep AppKit/Objective-C linkage outside libfuturo's SDK target.
- Reuse the generated Muhtari session path in the host's automated acceptance, then add distinct checks for keyboard mapping, cadence/lifecycle, and palette-rendered output.
- Keep the output frame snapshot separate from the buffer written by lf_advance so drawing cannot race guest work.
</code_context>

<specifics>
## Specific Ideas

The maintainer prefers copying a small, understandable helper over adding a dependency. For this phase, the exact pinned Muhtari warm NTSC palette is the recommended host-owned table, provided its provenance and MIT/BSD-3-Clause notices travel with it. The appearance is an emulator approximation. Keep user content outside the repository and logs; use only the generated diagnostic for automated acceptance. The selected user instruction was to review all three areas from relevant perspectives and follow the synthesized recommendations.
</specifics>

<deferred>
## Deferred Ideas

No new capability was added. Keep configurable key remapping, Finder document registration/drag-and-drop, palette settings, calibrated 4:3/CRT presentation, broader player features, new profiles/platforms, and crash isolation outside this phase. Phase 8 adds audio.

## User-Observed Execution Feedback (2026-11-03)

The maintainer reports that the native window opens with a black canvas and visible port legend, but pressing W/A/S/D/F produces an OS-style alert beep. Treat the key response as a concrete 07-03 responder/focus symptom to reproduce and resolve through the native view. The screenshot alone does not establish a rendering defect; 07-05 owns the separate displayed-surface and palette oracle.

</deferred>

---

*Phase: 7-Silent Interactive Host*
*Context gathered: 2026-11-02*
