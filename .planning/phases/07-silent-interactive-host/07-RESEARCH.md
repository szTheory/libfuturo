# Phase 7: Silent Interactive Host — Research

**Researched:** 2026-11-02  
**Domain:** macOS AppKit host, installed C consumer, pixel presentation, serialized emulator scheduling  
**Confidence:** MEDIUM

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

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

### Deferred Ideas (OUT OF SCOPE)

No new capability was added. Keep configurable key remapping, Finder document registration/drag-and-drop, palette settings, calibrated 4:3/CRT presentation, broader player features, new profiles/platforms, and crash isolation outside this phase. Phase 8 adds audio.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description (verbatim) | Research support |
|----|------------------------|-----------------|
| HOST-01 | “A separate macOS host can configure and link against a relocated installation of `libfuturo::libfuturo` without resolving headers, libraries, or dependencies from the source or build tree.” [VERIFIED: .planning/REQUIREMENTS.md:13] | New standalone installed consumer, moved-prefix path assertions and blocked original paths. |
| HOST-02 | “The host accepts a caller-supplied A78 path through only the default `muhtari-ntsc-v1` profile and does not require diagnostic-specific content or output; automated acceptance uses the project-authored Muhtari diagnostic.” [VERIFIED: .planning/REQUIREMENTS.md:14] | One bounded reader/profile path for Open and --content; reuse fixture generator for acceptance. |
| HOST-03 | “The host presents Muhtari's 320 × 242 INDEX8 frames using a documented, deterministic host palette mapping while preserving the source pixel indices.” [VERIFIED: .planning/REQUIREMENTS.md:18] | Existing raw index oracle plus new literal RGB, channel-order and presentation checks. |
| HOST-04 | “Keyboard input maps to every logical joystick control supported by the selected profile and is applied at the profile's documented advance-start sampling point.” [VERIFIED: .planning/REQUIREMENTS.md:19] | Test every mapped key, held/released/mixed masks and focus-loss clearing at the host-to-core boundary. |
| HOST-06 | “The host keeps native event handling independent of serialized guest work, submits at most one frame per `lf_advance`, uses the profile's exact `39375000/656711` steady-state cadence, and respects the documented first-interval rule without synthesizing guest ticks.” [VERIFIED: .planning/REQUIREMENTS.md:21] | Injected-clock scheduler tests for immediate partial startup, absolute deadlines, one in-flight call, and skipped late deadlines. |
| HOST-07 | “Closing the host stops new scheduling and audio, waits for any in-flight guest call to return, then destroys the libfuturo instance and releases owned session/content buffers; unreadable or invalid content produces a controlled error and the same cleanup.” [VERIFIED: .planning/REQUIREMENTS.md:22] | Barrier-controlled close race plus invalid-file matrix; Phase 7 has no audio device to stop. |
</phase_requirements>

## Summary

Build a small Objective-C/AppKit host as a separate installed consumer. Keep the SDK C-only. Resolve and link only the relocated package, with Apple frameworks on the host target. The interactive panel and --content must converge on one bounded file reader and one default Muhtari profile/load path. [VERIFIED: .planning/phases/07-silent-interactive-host/07-CONTEXT.md:21-23,44-46; CMakeLists.txt:1-2; tests/installed-consumer/CMakeLists.txt:80-87,224-230]

Keep AppKit handling and display on the main thread and all libfuturo calls/buffers/destruction on one private serial queue. Run the first partial interval immediately, then use monotonic absolute deadlines; late frames are skipped. Pass the profile-required PCM capacity and discard samples. Publish immutable latest-frame data so drawing cannot race the next synchronous advance. [VERIFIED: .planning/phases/07-silent-interactive-host/07-CONTEXT.md:27-33; docs/muhtari-profile.md:81-110]

For video, copy the exact pinned warm NTSC table with its notices, preserve raw INDEX8, and make a separate mapped display surface. A layer-backed NSView is the best starting point because Core Animation has an explicit nearest filter and aspect-preserving content gravity, while Core Graphics describes interpolation quality as a hint. Gate that choice with a deterministic offscreen test at the actual backing scale. [CITED: Apple Core Animation scaling filters, CALayer.contentsGravity, CALayer.contentsScale, CGContext.interpolationQuality; Muhtari host/palette.c at the selected pin]

The existing canonical command is ./scripts/check.sh. Extend its required results with the new host consumer and local host checks; keep all acceptance agent-runnable on the selected macOS arm64 environment. Do not introduce hosted CI, hardware, publication, release, sibling-project work, audio output or user-run UAT. [VERIFIED: docs/development.md:22-50; .planning/ROADMAP.md:73-79; .planning/WORKFLOW.md:25-31]

**Primary recommendation:** Add a dedicated CMake/CTest installed-host consumer with a host-only Objective-C language declaration. Reuse the moved-prefix consumer pattern, and add focused deterministic tests for file loading, palette mapping, keyboard state, cadence and teardown before wiring the complete host route into ./scripts/check.sh. [CITED: CMake project documentation; VERIFIED: CMakeLists.txt:1-2; docs/development.md:26-49]

## Architectural Responsibility Map

| Capability | Primary tier | Secondary tier | Rationale |
|------------|--------------|----------------|-----------|
| Open panel, keyboard events, error UI, key legend | Native host / AppKit main thread | — | AppKit owns native events and presentation; never wait for guest work on this thread. |
| A78 path validation and profile load | Host adapter | libfuturo profile | The host owns path/file bounds and buffers; profile load validates content and copies accepted bytes. |
| Session calls, input submission, scheduling, destruction | Host guest-work queue | libfuturo C API | Synchronous calls on one serial owner prevent concurrent instance access. |
| Raw video and PCM outputs | Host session buffers | Muhtari profile | Host provides bounded outputs; raw indices remain the oracle input and the PCM scratch is discarded. |
| Palette conversion and display | Host display adapter | AppKit / Core Animation | Convert into an independent immutable surface; AppKit reads only published snapshots. |
| Installed package resolution | Standalone consumer build | CMake package config | The actual proof is the moved installed package, with source/build paths unavailable. |

## Project Constraints (from AGENTS.md)

- Read and follow .planning/WORKFLOW.md for phase work; its default is agent-owned validation and zero user-run verification tasks. [VERIFIED: AGENTS.md:13-14; .planning/WORKFLOW.md:25-31]
- Keep the C contract independent of UI/device APIs; the selected core remains trusted in-process, and error cleanup is not crash containment. The guidance says: “The accepted initial deployment uses selected trusted core libraries linked into the host process. Independently installable native plugins and crash isolation are deferred; an in-process core failure can affect its host.” [VERIFIED: AGENTS.md:29-31]
- Preserve the flat dependency surface. If copying the palette, include its exact source provenance and MIT/BSD-3-Clause notices. The guidance says: “Copy small understandable helpers only with provenance, license and maintenance ownership; justify complex dependencies by concrete benefit and lifetime cost.” [VERIFIED: AGENTS.md:32,41; .planning/phases/07-silent-interactive-host/07-CONTEXT.md:37]
- Keep documents, API declarations, examples, tests and compatibility policy aligned; test installed artifacts separately from source tests. The instruction says verbatim: “Keep documentation, interface declarations, examples, tests and compatibility policy aligned. Test installed artifacts separately from source tests.” [VERIFIED: AGENTS.md:39]
- Use generated/licensed test content and keep user content out of tracked files, logs and fixtures. The instruction says verbatim: “Keep PII, credentials, raw saves, commercial ROM/BIOS bytes, protected SDKs and confidential records out of tracked files, logs and fixtures. Use generated/licensed test content.” [VERIFIED: AGENTS.md:41; .planning/REQUIREMENTS.md:24-27]
- Stay within the local Phase 7 boundary: no sibling-repository edits or operational runs, hosted CI, hardware checks, publication, release, or Phase 8 work. [VERIFIED: AGENTS.md:27,40; .planning/ROADMAP.md:73-79]

## Standard Stack

### Core

| Technology | Version | Purpose | Why |
|------------|---------|---------|-----|
| C and libfuturo public API | C17 | Host calls the selected profile without changing the public contract. | Root project is C-only; the public consumer links the installed imported target. |
| Objective-C + AppKit / Foundation | Apple SDK selected by xcrun | Minimal native window, Open panel, responder input, and errors. | User-selected system frameworks; keeps runtime package surface flat. |
| Grand Central Dispatch | macOS system API | Private serial guest queue and timer source. | Synchronous guest calls stay off the AppKit thread; no added runtime dependency. |
| Core Animation | macOS system API | Layer content gravity and explicit nearest filtering. | Nearest is an explicit filter; Core Graphics interpolation is only a hint. |
| CMake + CTest | CMake 3.25 minimum; 4.4.3 observed here | Separate host consumer, test registration, and canonical checks. | Existing project minimum and test framework; current toolchain is present. |

The existing files state exactly: “project(libfuturo VERSION 0.1.0 LANGUAGES C)” [VERIFIED: CMakeLists.txt:1-2] and “CMake 3.25 or newer, including CTest.” [VERIFIED: docs/development.md:12-15] The local probe found cmake version 4.4.3, Apple clang version 21.0.0, xcrun version 72, and git version 2.41.0. [VERIFIED: environment probe, 2026-11-02]

CMake 4.4.3 documents OBJC as a supported project language, added in CMake 3.16. Declare it only in the standalone host consumer project; do not enable it in the root SDK project. [CITED: https://cmake.org/cmake/help/latest/command/project.html; VERIFIED: .planning/phases/07-silent-interactive-host/07-CONTEXT.md:44; CMakeLists.txt:1-2]

### Supporting

| System API | Purpose | Use |
|------------|---------|-----|
| NSOpenPanel / NSSavePanel | Interactive path selection and cancellation | Configure as a single-file A78 picker; selection completion routes to shared reader. |
| NSResponder / NSEvent | Key-down and key-up state | Capture in the game view responder chain; do not use a global monitor. |
| NSWindowDelegate and NSApplication notifications | Clear held controls on window/app focus loss | Clear all logical keys on each of the three selected resign events. |
| DispatchSourceTimer / DispatchTime | Monotonic pacing | Recompute deadlines from an origin; do not accumulate a floating interval. |
| CALayer | Pixel presentation | Use resizeAspect and nearest magnification/minification; validate backing scale. |

Apple documents the panel completion callback after user dismissal and advises configuring the panel before showing it. AppKit responders provide keyDown/keyUp; the app-resign notification runs on the main actor. A repeating dispatch timer can be deferred for system power/performance, and zero leeway still does not guarantee exact delivery. [CITED: https://developer.apple.com/documentation/appkit/nssavepanel/beginsheetmodal%28for%3Acompletionhandler%3A; https://developer.apple.com/documentation/appkit/nsresponder; https://developer.apple.com/documentation/appkit/nswindowdelegate/windowdidresignkey%28_%3A%29; https://developer.apple.com/documentation/appkit/nsapplication/didresignactivenotification; https://developer.apple.com/documentation/dispatch/dispatchsourcetimer/schedule%28deadline%3Arepeating%3Aleeway%3A%29-24w9r; https://developer.apple.com/documentation/dispatch/dispatch_source_set_timer]

### Alternatives Considered

| Instead of | Use | Tradeoff |
|------------|-----|-----------|
| Enabling Objective-C in the root project | Dedicated host consumer CMake project | Maintains the SDK's existing C-only configuration and keeps framework linkage off the SDK target. |
| Implicit/Core Graphics interpolation | CALayer with kCAFilterNearest | Core Graphics quality is a hint; Core Animation explicitly names nearest-neighbor. Check the actual offscreen/backing-scale behavior before locking it. |
| Runtime Muhtari palette helper | Host-owned copied palette table with notices | The helper is not in the installed core package; copying preserves relocatability and avoids a source/build-tree dependency. |
| SDL or another host framework | AppKit/Foundation/Core Animation | Avoids a new dependency for a single macOS host; no cross-platform promise is added. |

**No package installation is recommended.** Use Apple system frameworks and the already selected source-pinned Muhtari package via the installed libfuturo consumer.

## Package Legitimacy Audit

No new registry package or host runtime dependency is proposed, so the npm/PyPI/crates legitimacy gate does not apply. The existing profile pin is the project-owned dependency boundary; the source file says verbatim: “Profile / core | muhtari-ntsc-v1 / muhtari” and “Source origin / commit | https://github.com/szTheory/muhtari.git / d5fd241e3f4d701d73867cc2e465c56a6fe6793d.” [VERIFIED: docs/muhtari-profile.md:20-25] Do not replace or broaden that pin in this phase.

## Architecture Patterns

### System flow

    Local path ── Open panel OR --content ──> bounded shared reader
                                                   │
                                                   v
                                       default muhtari-ntsc-v1 load
                                                   │
                             load success ─────────┴──── load error
                                  │                          │
                                  v                          v
                           first partial now          stop / clear / destroy
                                  │                          │
                                  v                          v
                        serial guest queue             native error + idle
                 input snapshot → lf_set_input
                  → one lf_advance per call
                     ├─ INDEX8 → raw oracle
                     ├─ 801-sample PCM scratch → discard
                     └─ immutable latest display snapshot
                                  │
                                  v
                      coalesced main-thread invalidation
                                  │
                                  v
                       nearest-filter letterboxed view

Close path: mark stopping before timer work reserves a call → cancel timer → finish any in-flight call on the guest queue → destroy instance → release buffers → complete AppKit close/termination.

### Recommended host boundary

Place the new host in a dedicated installed-consumer CMake project alongside the existing consumer infrastructure. Link only libfuturo::libfuturo from the relocated package. Keep the SDK target, public header and mandatory links unchanged. Add AppKit/Foundation/QuartzCore to the host executable only. Existing CMake already asserts that the imported package, archive, and include path resolve beneath the expected moved prefix. [VERIFIED: tests/installed-consumer/CMakeLists.txt:80-87,94-104,123-175,224-230]

The existing CMake consumer uses this pattern (verbatim package/target names): [VERIFIED: tests/installed-consumer/CMakeLists.txt:80-86,224-226]

    find_package(libfuturo CONFIG REQUIRED
      PATHS "${_expected_prefix}/lib/cmake/libfuturo"
      NO_DEFAULT_PATH
    )
    target_link_libraries(muhtari_disabled_consumer PRIVATE
      libfuturo::libfuturo)

Keep Objective-C in the standalone consumer. CMake lists OBJC as a project language; root currently declares only C. [CITED: https://cmake.org/cmake/help/latest/command/project.html; VERIFIED: CMakeLists.txt:1-2]

### Content and session lifecycle

- Initialize the small AppKit shell; if no --content path was provided, show NSOpenPanel. Cancel before creating an instance.
- Both selected URLs and CLI paths enter the same bounded reader. Check the selected profile limit before allocation, reject empty/non-regular/unreadable/truncated/oversized input, then call only the default muhtari-ntsc-v1 profile. Do not use file extension as validation. [VERIFIED: .planning/phases/07-silent-interactive-host/07-CONTEXT.md:21-23; docs/muhtari-profile.md:20-25,50-75]
- After successful load, release caller content because Muhtari copies it. Start first partial advance immediately; do not wait a full period or synthesize guest ticks. The profile says verbatim: “The first packet is applied before fast boot's first opcode. Later packets are sampled at the start of the next positive advance, at VBLANK. lf_set_input alone does no guest work.” [VERIFIED: docs/muhtari-profile.md:52-57,96-110]
- Every positive call supplies video and audio output spans. The exact profile rows are “Video | 320 × 242, one byte per pixel, LF_VIDEO_INDEX8. Raw MARIA color-number bytes are copied unchanged; no palette or RGB conversion is applied.” and “Audio | Native-endian signed 16-bit mono interleaved PCM at 48000/1 Hz; maximum 801 samples per positive call.” [VERIFIED: docs/muhtari-profile.md:103-106]
- Use an 801-sample host-owned audio buffer on every positive advance and discard samples; never create an audio device in Phase 7. [VERIFIED: .planning/phases/07-silent-interactive-host/07-CONTEXT.md:33]
- On error/close, main thread sets the stopping flag first and cancels scheduling. Queue destruction behind existing guest work; no new timer handler may reserve a call after stop. Destroy and free only on the serial owner queue. Keep AppKit responsive; a hung core call has no bounded shutdown guarantee. [VERIFIED: .planning/phases/07-silent-interactive-host/07-CONTEXT.md:23,29-33; docs/contract.md:30-35,40-46]

### Scheduler

The profile’s exact quote is: “Steady state is 39375000/656711 frames per second. This rational cadence does not make the first partial interval a full-length frame.” The startup rule is: “The first successful interval after load is a partial startup interval of 8,190 guest ticks and 54 samples. Later steady intervals cover 119,402 ticks and produce 800 or 801 samples.” [VERIFIED: docs/muhtari-profile.md:99-110]

Recommended implementation: use integer rational arithmetic to derive every next deadline from the session origin in monotonic time; never add a rounded floating-point period repeatedly. First call is immediate. Submit the latest input immediately before each positive advance, at most one work unit, one call in flight. If the next deadline has expired after a call, skip to the next future deadline instead of enqueuing a catch-up loop. Timer delivery remains best-effort, not a real-time promise. [VERIFIED: .planning/phases/07-silent-interactive-host/07-CONTEXT.md:28-31; CITED: https://developer.apple.com/documentation/dispatch/dispatchsourcetimer/schedule%28deadline%3Arepeating%3Aleeway%3A%29-24w9r]

For AppKit close or app termination, do not synchronously wait on the UI thread. Cancel scheduling, complete the guest-queue barrier, then finish close/termination on the main thread. If app termination must be delayed, Apple supports terminateLater followed by reply(toApplicationShouldTerminate:) after cleanup. Cancellation itself is asynchronous. [CITED: https://developer.apple.com/documentation/appkit/nsapplicationdelegate/applicationshouldterminate%28_%3A%29; https://developer.apple.com/documentation/appkit/nsapplication/reply%28toapplicationshouldterminate%3A%29; https://developer.apple.com/documentation/dispatch/dispatchsourceprotocol/setcancelhandler%28handler%3A%29]

### Keyboard

Maintain a main-thread logical mask from responder-chain keyDown/keyUp events. Immediately before every lf_advance, read the latest mask on the serial guest queue, submit it through lf_set_input, and then advance. Verify the two Button 1 keys and all eight direction keys one at a time plus mixed/held/released cases. Clear all held keys on view responder resignation, windowDidResignKey, and application didResignActive. A short tap can legitimately fall between advances because the profile samples only at advance start. [VERIFIED: .planning/phases/07-silent-interactive-host/07-CONTEXT.md:27-29; docs/muhtari-profile.md:96-99; CITED: https://developer.apple.com/documentation/appkit/nsresponder; https://developer.apple.com/documentation/appkit/nsresponder/resignfirstresponder%28%29?changes=_3_5; https://developer.apple.com/documentation/appkit/nswindowdelegate/windowdidresignkey%28_%3A%29; https://developer.apple.com/documentation/appkit/nsapplication/didresignactivenotification]

### Video and palette oracle

The exact pinned source describes the warm NTSC table as direct byte indexing in 0x00RRGGBB form. The fixture's raw values come from its existing literal input table. [CITED: https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/host/palette.c; VERIFIED: docs/muhtari-session-fixture.md:56-72]

| Diagnostic raw index | Expected warm NTSC RGB |
|----------------------|------------------------|
| 0x00 | 0x000000 |
| 0x11 | 0x3A2B00 |
| 0x22 | 0x662800 |
| 0x33 | 0x842700 |
| 0x44 | 0x942D41 |
| 0x51 | 0x5B0047 |
| 0x52 | 0x6B0059 |
| 0x53 | 0x7A1169 |
| 0x54 | 0x892878 |
| 0x61 | 0x420077 |
| 0x62 | 0x530086 |
| 0x63 | 0x641994 |
| 0x64 | 0x732FA2 |

For the first partial image, assert the raw-index oracle and mapped RGB independently: rows 0–223 are index 0x00; in row 224 pixels 0–63 are 0x00 and pixels 64–319 are 0x11; rows 225–241 are 0x11. The project oracle says verbatim: “pixels 0..63 were already emitted; the remaining pixels of row 224 and rows 225..241 use $11” and “Rows 0..223 have not been scanned since load and are cleared by Muhtari.” [VERIFIED: tests/installed-consumer/muhtari_oracle.h:245-279; docs/muhtari-session-fixture.md:89-95] Map 0x00 to RGB 0x000000 and 0x11 to RGB 0x3A2B00. Check the steady fixture colors against the table, and check raw INDEX8 bytes remain unchanged after conversion.

The copied helper must keep its source pin and both required notices; the installed core package does not export the helper. Explicitly test channel byte order, alpha/skip byte handling, stride, row orientation, and the RGB value after bitmap creation. Do not assume a packed host integer equals in-memory RGBA bytes. Describe output as a warm emulator palette approximation, never calibrated hardware color. [CITED: https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/host/palette.c; https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/THIRD-PARTY-NOTICES.md; VERIFIED: .planning/phases/07-silent-interactive-host/07-CONTEXT.md:37-40]

Prefer a view-backed CALayer with resizeAspect gravity and nearest magnification/minification filters. Apple documents that resizeAspect preserves content aspect and centers in the partial axis; a view-attached layer receives an appropriate contentsScale. Core Graphics interpolation quality is only a hint and some contexts may not support all quality values, so it is a weaker deterministic contract. Test a known pixel pattern through the actual presentation path at integral and non-integral backing scales; letterbox bars and 320:242 geometry must be visible in the oracle. [CITED: https://developer.apple.com/documentation/QuartzCore/CALayerContentsGravity/resizeAspect; https://developer.apple.com/documentation/quartzcore/scaling-filters; https://developer.apple.com/documentation/quartzcore/calayer/magnificationfilter; https://developer.apple.com/documentation/quartzcore/calayer/contentsscale; https://developer.apple.com/documentation/coregraphics/cgcontext/interpolationquality]

### Anti-patterns to avoid

- Do not enable Objective-C in the root SDK project or link AppKit into libfuturo.
- Do not treat .a78 as proof of valid A78 content; picker extension filtering is only UI convenience.
- Do not confuse the project-owned Muhtari input diagnostic fixture with the separate Muhtari battery-diagnostic configuration. The profile table states verbatim: “NULL or muhtari-ntsc-joystick-default | 0xF1F1 | NTSC, no BIOS, joystick on both ports, HSC off, expansion off” and “muhtari-ntsc-battery-diagnostic | 0xF1 | NTSC, no BIOS, joystick on Muhtari port 1 (libfuturo input port 0), HSC plus SaveKey on Muhtari port 2.” Use the default selector and two-port control map. [VERIFIED: docs/muhtari-profile.md:20-39]
- Do not perform guest work on the main event thread, create a call per timer tick, execute catch-up bursts, or let drawing hold a mutable guest output buffer.
- Do not skip PCM allocation in the silent phase: every positive advance still needs capacity for 801 samples.
- Do not add audio frameworks, device output, external host frameworks, configurable mappings, or diagnostic-specific display logic.

## Don't Hand-Roll

| Problem | Don't build | Use |
|---------|------------|-----|
| A78 profile validation and guest behavior | Host-side format/parser fork or title allowlist | Default muhtari-ntsc-v1 public profile load |
| Palette | New or approximate Atari color table | Exact pinned warm NTSC table copied with provenance/notices |
| Timer precision and overload behavior | Floating interval accumulation or frame catch-up loop | Absolute monotonic deadlines and overdue-deadline skip |
| UI/guest concurrency | Shared mutable frame buffer read during advance | Serial guest owner plus immutable latest-frame mailbox |
| Audio | Phase 7 output callback/device | Bounded 801-sample scratch buffer, then discard |
| Cross-platform windowing | SDL or another new runtime package | AppKit and Apple system frameworks |

## Common Pitfalls

1. **Stale frame after load or close.** The first partial image is meaningful and must publish after the immediate advance. On stop, prevent queued timer work from reserving another call before teardown.
2. **Lost key-up.** If focus changes after key-down, the responder might not see the release. Clear the whole logical mask on each selected resignation callback. Check mask immediately before advance, not when rendering.
3. **Timer drift or burst.** Repeated relative intervals accumulate rounding and timer delivery is not real-time. Compute from absolute monotonic deadlines, never advance more than one unit per call, and skip missed deadlines.
4. **Lifetime race.** AppKit may draw after the guest output buffer is reused or released. Publish immutable snapshots and coalesce invalidations; cleanup on the guest owner queue after in-flight work returns.
5. **False color oracle.** The palette integer is 0x00RRGGBB; bitmap byte order and row orientation are separate concerns. Assert mapped channel bytes and the actual presentation result while retaining a raw-index assertion.
6. **Unbounded or racy file loading.** Validate regularity and declared size before allocation, use the same opened file for validation/read, and reject short reads. Keep caller content only through successful load. Using one opened file for validation and read is an implementation recommendation inferred from the accepted bounds; verify the exact reader design with file-boundary tests. [ASSUMED]
7. **Diagnostic configuration confusion.** The fixture is used with the default two-port profile; it is not a request to select Muhtari's battery-diagnostic configuration. [VERIFIED: docs/muhtari-profile.md:36-42; docs/muhtari-session-fixture.md:11-15]
8. **Silent path still lacks audio output capacity.** Omitting an audio device does not omit the 801-sample output span required by the profile. [VERIFIED: docs/muhtari-profile.md:103-110]

## Code Examples

Use the existing installed-consumer package pattern. The quoted package config call and imported target are verbatim from the current consumer: [VERIFIED: tests/installed-consumer/CMakeLists.txt:80-86,224-226]

    find_package(libfuturo CONFIG REQUIRED
      PATHS "${_expected_prefix}/lib/cmake/libfuturo"
      NO_DEFAULT_PATH
    )
    target_link_libraries(muhtari_disabled_consumer PRIVATE
      libfuturo::libfuturo)

The host consumer should extend this shape with its own Objective-C source and Apple framework linkage, while the SDK project remains C-only. The root project contains the exact declaration “project(libfuturo VERSION 0.1.0 LANGUAGES C)”. [VERIFIED: CMakeLists.txt:1-2]

## State of the Art

| Old approach | Current approach | Impact |
|--------------|------------------|--------|
| Poll/advance inside AppKit event or draw callback | Dedicated serial guest queue; main thread consumes immutable snapshots | Slow synchronous core calls do not block native event delivery or race presentation. |
| Assume timer interval equals delivered guest cadence | Absolute monotonic targets with one-frame advances and skipped expired deadlines | Preserves the selected cadence target without claiming macOS real-time scheduling. |
| Let renderer choose default interpolation | Explicit nearest filter and independently verified pixel/channel output | Avoids silently defaulting to linear interpolation or treating packed words as channel bytes. |

The project still has a C-only SDK and no existing AppKit host. This is phase-specific integration work, not a new public API. [VERIFIED: CMakeLists.txt:1-6; .planning/phases/07-silent-interactive-host/07-CONTEXT.md:84-102]

## Assumptions Log

| # | Claim | Section | Risk if wrong |
|---|-------|---------|---------------|
| A1 | [ASSUMED] A standalone host consumer can build and link the Objective-C/AppKit target with the existing relocated libfuturo package using the current selected Xcode/SDK. | Standard Stack | Toolchain/framework linkage issue would require a narrow host-project adjustment; SDK changes are still out of scope. |
| A2 | [ASSUMED] The view-backed CALayer filter can be verified deterministically offscreen at the relevant backing scales. | Video | If not, choose a small host-owned nearest-neighbor raster surface and test it directly. |
| A3 | [ASSUMED] The local canonical verification environment can launch and programmatically close the native host for a fixture smoke without user-run UAT. | Validation Architecture | Need an agent-operated AppKit/UI harness or a short-lived non-diagnostic automation control. |
| A4 | [ASSUMED] A plain executable launch is sufficient; the agreed early smoke check will determine whether a .app bundle is needed. | Open Questions | Packaging could add a small launch/Info.plist step. |
| A5 | [ASSUMED] V2 authentication, V3 session management and V6 stored cryptography are not applicable to this local host's accepted scope. | Security Domain | A future account, remote-session, or secret-storage feature would change the threat surface. |
| A6 | [ASSUMED] Validating and reading through one opened descriptor is the simplest safe bounded-reader implementation for this host. | Common Pitfalls | Another reader design may provide equivalent guarantees and should be evaluated from its tests. |

## Open Questions

1. **Can the chosen CALayer path pass the offscreen and backing-scale oracle?**
   - **Status: resolved for planning; runtime evidence pending.** Plan 07-05 task 1 selects the layer-backed view with resizeAspect and explicit nearest filters. Its registered host_display CTest captures the actual surface offscreen at backing scales 1 and 2 and compares literal RGB/channel/startup pixels and letterbox/nearest geometry. Only if that oracle fails to provide repeatable evidence does the executor replace the private surface with the named host-owned software nearest-neighbor raster and rerun the same oracle. These are the two bounded implementation choices; failure of both is a failed acceptance check, not permission to omit native evidence. This follows D-09 and D-11–D-14 without changing the exposed raster or palette.
2. **Does the selected host entry point need a .app bundle?**
   - **Status: resolved for planning; runtime evidence pending.** Plan 07-01 task 1 attempts the moved-package plain executable launch smoke first. Keep that form if a visible native window, completed presentation and ordinary programmatic close pass. Add a minimal .app bundle only if the smoke demonstrates that AppKit launch/activation requires it, using consumer-local CMake bundle metadata, then rerun the identical smoke. These are the two bounded launch choices; failure of both remains a local acceptance failure. No SDK language/framework change or broader packaging promise is permitted by this resolution.
3. **How will canonical CTest drive close/failure in the native process?**
   - **Status: resolved for planning.** The canonical local installed_macos_host CTest launches the relocated host through its ordinary --content route with the generated fixture. A test-owned programmatic close trigger exercises the same window-close/application-termination delegates, observes the real child termination and verifies ordered cleanup. Plan 07-02 task 2 launches invalid generated content through that same --content reader/profile path, then its test-owned AppKit driver exercises the native error completion/dismissal and valid-content retry through the same production open command, asserting idle state, destruction/resource counts and a later presented frame. No diagnostic-aware production branch or second loader is introduced. Plan 07-04 task 2 adds finite controlled barriers for close/error races and responsiveness; the harness always releases them and fails on child timeout rather than claiming core cancellation. Plans 07-01/07-02/07-04 acceptance criteria enforce this selected route; Plan 07-06 requires its fresh process/evidence records. All driving and judgment remain agent-owned, with no user-run UAT, hosted job or new operational allowance.

## Environment Availability

| Dependency | Required by | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| macOS / Apple Silicon | Selected host profile | Yes | Darwin / arm64 | None in this phase |
| Apple Clang, Xcode SDK, xcrun | C and Objective-C host | Yes | Apple clang 21.0.0; xcrun 72; Xcode developer path selected | None |
| CMake / CTest | Host consumer and tests | Yes | 4.4.3; project minimum 3.25 | None |
| Git | Source/pin identity | Yes | 2.41.0 | None |
| Muhtari source pin | Existing profile build | Not build-probed | d5fd241e3f4d701d73867cc2e465c56a6fe6793d | None; another core/profile is out of scope |
| AppKit / Core Animation | Native UI and presentation | System SDK selected; build not run | Not independently queried | None |

The host and source builds were not run during research. Network access succeeded for reading the exact pinned palette source; whether the source is already present for a later build was not checked.

## Validation Architecture

Nyquist validation is enabled: the project config says verbatim “`nyquist_validation`: true” and “`test_command`: `./scripts/check.sh`.” [VERIFIED: .planning/config.json:21-25,42] The existing framework is CMake + CTest, and ./scripts/check.sh is the canonical complete command. It currently establishes the relocated package and headless Muhtari consumer path; Phase 7 must add distinct host and display evidence to that same canonical route. [VERIFIED: docs/development.md:22-50]

### Test Framework

| Property | Value |
|----------|-------|
| Framework | CMake / CTest; C17 baseline, Objective-C only in host consumer |
| Config | Root CMakeLists.txt; separate host consumer CMake project needed |
| Quick and full command | ./scripts/check.sh after host CTests and relocated host route are registered |
| Focused host consumer | ctest --test-dir <host-consumer-build> --output-on-failure --no-tests=error |

### Phase Requirements → Test Map

| Req ID | Behavior | Test type | Automated command | Existing? |
|--------|----------|-----------|-------------------|-----------|
| HOST-01 | Configure/link host from moved package; assert config/include/archive under moved prefix; block checkout/build/stage paths during configure, build and run. | Installed consumer | Full ./scripts/check.sh; focused host-consumer CTest. | New host consumer and relocation route required. |
| HOST-02 | Generate the owned A78 fixture, pass it through --content, and exercise the same load path as the Open-panel selection; include empty, directory/non-regular, unreadable, truncated and over-limit cases. | Integration + boundary | Full ./scripts/check.sh; fixture generator is existing muhtari_session --emit-fixture. | Fixture exists; host route/reader checks are new. |
| HOST-03 | Preserve all raw index bytes; independently compare literal RGB for the first partial image and all distinct fixture colors; assert bitmap channels, row stride, orientation, aspect ratio, letterbox and nearest scaling. | Unit + offscreen native presentation | Focused host-consumer CTest; full ./scripts/check.sh. | Raw oracle exists; RGB/presentation tests are Wave 0. |
| HOST-04 | Every profile key maps to one logical control; released, held, mixed and each focus-loss path clear mask; latest mask is submitted just before advance. | Unit + native event integration | Focused host-consumer CTest; full ./scripts/check.sh. | New key-state/event coverage required. |
| HOST-06 | Immediate first partial call, absolute rational cadence, max one frame/call, one in-flight call, no catch-up burst, main-thread responsiveness. | Deterministic scheduler + integration | Focused host-consumer CTest using an injectable clock/barrier; full ./scripts/check.sh. | New scheduler coverage required. |
| HOST-07 | Close and invalid content stop reservation, wait for in-flight work, destroy once, release owned buffers, show controlled error and return idle. | Lifecycle + file boundary | Focused host-consumer CTest with a blocked-call barrier; full ./scripts/check.sh. | New lifecycle/error matrix required. |

Use the generated project diagnostic only; keep user-supplied title bytes and paths outside fixtures, logs and reports. Do not ask the maintainer to run UAT. Any AppKit launch/screenshot/close verification is an agent-owned local check; hosted CI and hardware are not authorized. [VERIFIED: .planning/REQUIREMENTS.md:24-27; .planning/WORKFLOW.md:25-31; .planning/ROADMAP.md:73-79]

### Wave 0 Gaps

- Dedicated CMake/CTest host consumer with host-only Objective-C and Apple framework linkage.
- Relocated installed host route with imported target/include/archive path assertions and original-path blocking.
- Literal palette/RGB/channel-packing and first-partial-frame display oracle, separate from the existing raw INDEX8 oracle.
- Injectable scheduler/clock and controlled in-flight-call barrier for deadline skipping and close ordering.
- Shared bounded file-reader cases and automated native error/idle retry assertions.
- Add host targets/results to the required inventory in scripts/check.sh so missing or skipped host evidence fails the canonical check.

## Security Domain

Security enforcement is enabled at level 1 in project config; the exact values are `"security_enforcement": true` and `"security_asvs_level": 1`. [VERIFIED: .planning/config.json:50-51] OWASP ASVS is a web application standard; use the relevant file/resource controls as a tailored design reference, not as a claim that this native host conforms to a web standard. ASVS 5.0.0 is the current stable release; its file-handling chapter requires an accepted-file size bound and content-type validation. [CITED: https://asvs.owasp.org/; https://cornucopia.owasp.org/taxonomy/asvs-5.0/05-file-handling-and-content]

| ASVS area | Applies | Phase control |
|------------|---------|---------------|
| V1 Architecture / threat model | Yes | Preserve trusted in-process boundary; error cleanup is not isolation. |
| V2 Authentication | No [ASSUMED] | No account feature is in the accepted phase scope. |
| V3 Session management | No [ASSUMED] | No remote/authenticated session is in the accepted phase scope. |
| V4 Access control | No separate app policy [ASSUMED] | OS file permissions apply; the picker is not a sandbox. |
| V5 Validation, sanitization, encoding | Yes | Size limit before allocation; profile validates content; extension only filters picker. |
| V6 Stored cryptography | No [ASSUMED] | No host credential or secret handling is in the accepted phase scope. |
| V7 Error handling and logging | Yes | Native error, no user path/content in logs. |
| V8 Data protection | Yes | Keep user content outside tracked files, fixtures, reports and logs. |
| V12 Files and resources | Yes | Reject empty/non-regular/unreadable/truncated/over-limit input; bound PCM/video spans. |

### Known Threat Patterns

| Pattern | STRIDE | Mitigation |
|---------|--------|------------|
| Oversized or malformed local content | Denial of service / tampering | Validate file kind and declared size before allocation; bounded exact read; let only the selected profile parse it. |
| Path or ROM bytes leaked to logs/fixtures | Information disclosure | Do not log user paths or content; test only generated fixture under ignored/scratch output. |
| Core failure or hang inside the process | Denial of service | Keep selected core trusted in-process as accepted; perform work off the UI thread. Do not describe cleanup as crash containment or promise bounded shutdown. |
| Reused output memory read concurrently | Tampering / availability | Immutable latest snapshot; one serial owner for instance calls, output buffers and destruction. |

## Sources

### In-repository primary sources

- .planning/phases/07-silent-interactive-host/07-CONTEXT.md — accepted behavior and implementation decisions.
- .planning/REQUIREMENTS.md and .planning/ROADMAP.md — HOST-01/02/03/04/06/07 and phase acceptance boundary.
- .planning/WORKFLOW.md — agent-owned validation and canonical command policy.
- docs/contract.md and docs/muhtari-profile.md — lifecycle, ownership, selected profile values and limits.
- docs/muhtari-session-fixture.md, tests/installed-consumer/muhtari_fixture.h, tests/installed-consumer/muhtari_oracle.h — generated content, raw index sequence and independent startup image.
- CMakeLists.txt, tests/installed-consumer/CMakeLists.txt, tests/installed-consumer/relocate-consumer.sh, docs/development.md — C-only SDK, moved package consumer and current commands.
- AGENTS.md and .planning/config.json — project constraints, Nyquist and ASVS workflow settings.

### Primary external documentation (CITED, medium confidence)

- Apple AppKit: [NSOpenPanel](https://developer.apple.com/documentation/appkit/nsopenpanel), [NSSavePanel sheet completion](https://developer.apple.com/documentation/appkit/nssavepanel/beginsheetmodal%28for%3Acompletionhandler%3A), [NSResponder](https://developer.apple.com/documentation/appkit/nsresponder), [first-responder resignation](https://developer.apple.com/documentation/appkit/nsresponder/resignfirstresponder%28%29?changes=_3_5), [window resign-key callback](https://developer.apple.com/documentation/appkit/nswindowdelegate/windowdidresignkey%28_%3A%29), [app resign-active notification](https://developer.apple.com/documentation/appkit/nsapplication/didresignactivenotification), [application termination](https://developer.apple.com/documentation/appkit/nsapplicationdelegate/applicationshouldterminate%28_%3A%29), [termination reply](https://developer.apple.com/documentation/appkit/nsapplication/reply%28toapplicationshouldterminate%3A%29).
- Apple Dispatch / Core Animation / Core Graphics: [DispatchSourceTimer](https://developer.apple.com/documentation/dispatch/dispatchsourcetimer/schedule%28deadline%3Arepeating%3Aleeway%3A%29-24w9r), [dispatch timer API](https://developer.apple.com/documentation/dispatch/dispatch_source_set_timer), [cancel handler](https://developer.apple.com/documentation/dispatch/dispatchsourceprotocol/setcancelhandler%28handler%3A%29), [CMake project language list](https://cmake.org/cmake/help/latest/command/project.html), [nearest scaling filters](https://developer.apple.com/documentation/quartzcore/scaling-filters), [aspect-preserving layer gravity](https://developer.apple.com/documentation/QuartzCore/CALayerContentsGravity/resizeAspect), [layer scale](https://developer.apple.com/documentation/quartzcore/calayer/contentsscale), [Core Graphics interpolation hint](https://developer.apple.com/documentation/coregraphics/cgcontext/interpolationquality).
- Selected palette and notices: [Muhtari host/palette.c at d5fd241e3f4d701d73867cc2e465c56a6fe6793d](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/host/palette.c), [Muhtari third-party notices at the same pin](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/THIRD-PARTY-NOTICES.md).
- Security: [OWASP ASVS 5.0.0](https://asvs.owasp.org/), [ASVS file handling and content](https://cornucopia.owasp.org/taxonomy/asvs-5.0/05-file-handling-and-content).

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — the repository sets the CMake/C17 baseline and the local macOS toolchain is present; Apple API behavior is cited.
- Architecture: HIGH — phase decisions and public C consumer boundary are explicit.
- Pitfalls: MEDIUM — Apple scheduling and rendering APIs are sourced, but no host implementation or build was run.

**Research date:** 2026-11-02  
**Valid until:** 2026-12-02 for the stable, local macOS implementation surface; re-check exact Apple API behavior if the host target or deployment range changes.

