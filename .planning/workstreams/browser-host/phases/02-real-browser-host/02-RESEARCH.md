# Phase 2: Real Browser Host — Research

**Researched:** 2026-11-10  
**Domain:** Browser APIs, WebAssembly host integration, real-time input/video/audio, lifecycle verification  
**Confidence:** MEDIUM

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
## Implementation Decisions

These recommendations were selected for autonomous execution within the already-approved Phase 2 requirements and user direction to keep making progress without acknowledgment loops. They do not add a new core, platform, persistence, or support promise.

### Local Content and Public Boundary
- Provide one labeled native file input for a user-selected `.a78` file; `accept=".a78"` is only a picker hint, never validation.
- Query and verify the exact profile/configuration metadata before reading content. Reject zero-byte or `File.size > max_content_bytes` (1,048,704 bytes) before `File.arrayBuffer()` or any Wasm-heap copy. Call public `lf_load` for under-limit content validation; a refusal leaves guest progress at zero and permits a valid retry.
- Keep public records, bounded buffers, and serialized `lf_*` calls in the small C bridge. JavaScript owns browser APIs and UI, not a duplicate C structure layout.
- Never upload or persist selected bytes. Do not place file bytes, file names, local paths, or content-derived user-file hashes in URLs, console output, storage, or evidence. Show a useful error without echoing the selected name.

### Controls and Accessible Host UI
- Use native labeled controls for file selection, Start/Resume, Pause, and Stop; show concise Ready, Running, Paused, and error status in visible text and an accessible status region. Do not announce frames or other high-frequency events.
- Keep the game display as a focusable, visibly focused Canvas with concise keyboard instructions and fallback text. Map the existing native host's port-0 controls: Arrow keys for directions and Space for Button 1. Listen only while the playfield is focused, ignore repeat transitions, and prevent default scrolling only for mapped keys. Clear held input on playfield focus loss, window blur, hidden visibility, pagehide, Pause, and Stop.
- Accessibility coverage establishes usable labeled controls, visible focus, and status reporting. It does not claim that the emulated game's visual or audio content has a text equivalent or that the full game experience conforms to WCAG.

### Guest Timing and Canvas Video
- Run `lf_advance` on the main thread through a single serialized controller. Use rAF timestamps with the selected profile's rational cadence (`656711 / 39375000` seconds per steady frame); at most one bounded public advance occurs per due callback. Drop overdue presentation deadlines instead of accumulating catch-up work. Pause while hidden or when audio is not running, and reset the deadline on explicit resume.
- Keep the Canvas backing bitmap at the profile's `320×242` dimensions. Convert INDEX8 pixels through the profile palette into reusable sRGB `ImageData`, present with Canvas 2D, and scale proportionally with pixelated CSS rendering. Reuse the existing native-host palette only with its exact source/license notice recorded; do not introduce WebGL, WebGPU, OffscreenCanvas, or a rendering dependency without measured need.
- Validate every advance result's format, bounds, requested/completed work, overshoot, input sample, video extent, and audio metadata before using output.

### Audio, Interruption, and Stop
- Create or resume `AudioContext` only inside the trusted Start/Resume user action. Advance the guest only while the context reports `running`.
- Use bounded `48 kHz` mono `AudioBufferSourceNode` chunks from exact public PCM output. Keep at most four frames queued (`3,204` samples at the profile maximum); verify the startup and steady sample-count sequence and real non-silent graph activity. This is graph-path evidence, not physical-speaker qualification. Defer AudioWorklet/shared-memory audio unless the pinned route shows a measured scheduling/underrun problem that needs it.
- On audio suspension/interruption, hidden visibility, or pagehide, stop guest scheduling, clear held input, and stop/disconnect stale scheduled sources. Restored pages stay paused until explicit user Resume; do not auto-resume on `visibilitychange`/`pageshow`.
- Stop first invalidates the session generation and cancels pending callbacks, then releases audio sources/buffers and calls public `lf_destroy` exactly once. A captured stale callback after Stop must make no later public call.

### Automated Verification
- Extend the existing dependency-free Node/CDP route and pinned Chrome for Testing browser; no Playwright, WebDriver, UI framework, or new shipped dependency is selected.
- Exercise the actual installed/moved JS/Wasm consumer in a fresh browser profile over loopback. Automate file input through CDP, trusted Start/Resume clicks, keyboard events, actual Canvas readback, and real browser visibility/history behavior. Use exact-pinned Browser window minimize/normal with page-observed visibility events for hide/restore; synthetic lifecycle event dispatch alone is not lifecycle evidence.
- Cover exact profile metadata before content reads; oversized input with zero read/copy/load calls; empty and malformed/truncated rejection without progress; and successful valid retry. Cover all five supported control bits, releases/repeats/combined input, focus/visibility clearing, rational progress, and no hidden-time catch-up or overlapping calls.
- Compare raw indexed output and the actual `320×242` Canvas pixels against the independent fixture oracle; a deliberately changed expected pixel must fail. Compare exact startup/steady PCM counts and values, AudioBuffer rate/channel/length, and graph activity; a changed sample expectation must fail.
- Minimize and restore the pinned browser window with `Browser.setWindowBounds` to prove page-observed hidden/visible transitions, verify guest work stops and stays paused until explicit resume. Exercise a same-origin back/forward navigation and require `pageshow.persisted === true` before claiming BFCache restoration. Stop twice, invoke a captured stale scheduler callback, and assert exactly one destroy and no later calls.
- Capture requests and sanitized outputs. Fail on non-loopback or unexpected requests, persistence writes, or any canary file name/bytes escaping into a URL, console/evidence output, or storage. Keep all required cases agent-run; no user-run UAT is planned.

### the agent's Discretion
No separate discretion areas are listed in CONTEXT.md.

### Deferred Ideas (OUT OF SCOPE)
- IndexedDB, persistent battery media, browser machine snapshots, cloud sync, or crash/power-loss recovery.
- AudioWorklet, shared memory, workers, OffscreenCanvas, WebGL/WebGPU, and performance optimization without measured need.
- Physical-speaker/audio-device qualification, other browsers/operating systems/devices, mobile, gamepad/touch, broad Wasm portability, and general game compatibility.
- Full accessibility semantics for emulated game contents, localization, full WCAG conformance, UI framework, and product branding.
- Browser host support for Nesturbator or another core; stable public ABI/state format; software release or publication claim.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| HOST-01 | “The browser host accepts a user-selected local A78 file, checks the profile content limit before copying bytes to WebAssembly memory, and refuses malformed or oversized content without guest progress while allowing a valid retry.” [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:17] | Use File.size before reading; public lf_load remains format authority; observe bridge read/copy/load/progress counters and retry with generated fixture. |
| HOST-02 | “Browser keyboard input maps to the selected profile's supported logical buttons, clears held buttons on blur/hidden/stop, and drives bounded guest advances paced by the profile's rational cadence; hidden time does not cause catch-up work.” [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:18] | Map only the locked port-0 keys; serialize one advance per due rAF; check real hidden lifecycle plus deterministic timestamp/deadline cases. |
| HOST-03 | “The browser presents the selected profile's indexed video through Canvas 2D and matches frozen independent pixel/frame expectations for the generated fixture.” [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:19] | Compare validated INDEX8 bytes and sRGB Canvas readback against the existing independent oracle; include a deliberate oracle mutation control. |
| HOST-04 | “The browser sends the selected profile's PCM through a bounded Web Audio graph started by explicit user action; produced samples and graph activity match frozen independent expectations, and audio interruption is handled without stale queued output.” [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:20] | Assert user activation and AudioContext state, bounded one-shot source queue, exact PCM conversion/sample counts, and interruption cleanup; do not claim speaker output. |
| HOST-05 | “Stop, page hiding, and page restoration leave the session paused or destroyed as specified, clear input, stop audio, cancel scheduled work, and destroy the LibFuturo instance exactly once with no later calls through stale callbacks.” [VERIFIED: .planning/workstreams/browser-host/REQUIREMENTS.md:21] | Generation invalidation + captured stale callback prove no post-stop public call; direct visibility/history observation proves hidden and restored behavior. |
</phase_requirements>

## Summary

Phase 1 proves the relocated installed consumer and exact browser binary, not a session host. Phase 2 should extend that same moved JavaScript/WebAssembly consumer and Node/CDP harness with a thin C boundary around the public API. Keep browser state and rendering in plain DOM/JavaScript, while the C bridge owns public records, bounded spans and serialized calls. No package or framework is needed. [VERIFIED: .planning/workstreams/browser-host/phases/02-real-browser-host/02-CONTEXT.md:55-69] “The browser route uses the digest-pinned Emscripten SDK and official Chrome for Testing headless shell 157.0.8103.50 in the same Linux/amd64 container/network namespace, with a verified archive hash and bounded official Ubuntu runtime packages.”

The planning risk was exact headless browser lifecycle behavior. The pinned route has now demonstrated trusted activation and page-observed hidden/visible transitions through Browser window minimize/normal; target activation itself does not hide. Same-origin history did not use BFCache and reports the delegate disable reason. Keep the bounded Wave 0 check to guard this behavior in the executable harness and preserve BFCache as unclaimed. Do not substitute synthetic lifecycle events. [CITED: https://chromedevtools.github.io/devtools-protocol/tot/Target/] [CITED: https://chromedevtools.github.io/devtools-protocol/tot/Page/]

**Primary recommendation:** Preserve Phase 1's no-dependency installed-consumer route. Add a single-session controller with profile metadata checked before file reads, bounded public API calls, rAF-driven one-unit scheduling, exact INDEX8-to-sRGB Canvas conversion, and an AudioContext created/resumed only from the actual Start/Resume action. Stop and every interruption invalidate the session before releasing resources.

+## Existing Contract Evidence

The approved browser UI pins the exact real-core identity and keeps the session boundary narrow. [VERIFIED: .planning/workstreams/browser-host/phases/02-real-browser-host/02-UI-SPEC.md:31-40] “Use Muhtari v0.11.1 at `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8, ABI 1, behavior revision 6, profile `muhtari-ntsc-v2`, and explicit configuration `muhtari-ntsc-battery-diagnostic` with its generated fixture and frozen independent oracle.”

The exact battery-diagnostic input, cadence, video and PCM contract must be read from the profile at runtime and checked on each public advance. [VERIFIED: docs/muhtari-profile.md:97-107] “| Input mask (battery diagnostic configuration) | `0xF1`: port 0 bit 0 Button 1 and bits 4–7 Up/Down/Left/Right; no port 1 input bits are supported. |” / “| Cadence | Steady state is `39375000/656711` frames per second. This rational cadence does not make the first partial interval a full-length frame. |” / “| Video | `320 × 242`, one byte per pixel, `LF_VIDEO_INDEX8`. Raw MARIA color-number bytes are copied unchanged; no palette or RGB conversion is applied. |” / “| Audio | Native-endian signed 16-bit mono interleaved PCM at `48000/1` Hz; maximum 801 samples per positive call. |”

The browser key map follows the existing native host and converts only the accepted port-0 bits. [VERIFIED: tests/installed-macos-host/LFInputState.m:13-22] “case 49U: /* Space: port 0 Button 1 */
      return UINT32_C(0x0001);
    case 126U: /* Up: port 0 Up */
      return UINT32_C(0x0010);
    case 125U: /* Down: port 0 Down */
      return UINT32_C(0x0020);
    case 123U: /* Left: port 0 Left */
      return UINT32_C(0x0040);
    case 124U: /* Right: port 0 Right */
      return UINT32_C(0x0080);”

Do not mistake the first PCM chunk for a full steady interval. [VERIFIED: docs/muhtari-profile.md:109-115] “The first successful interval after load is a partial startup interval of
8,190 guest ticks and 54 samples. Later steady intervals cover 119,402 ticks
and produce 800 or 801 samples. These source timing figures explain expected
observations; they are not exposed as source tick measurements. The first
image is partial: rows not scanned since load are zero-filled.”

The approved page contract also fixes hierarchy and accessible behavior: controls and status precede the playfield, the focused Canvas has a name/description/fallback, all controls have visible labels and focus, and status updates only for meaningful state changes. [VERIFIED: .planning/workstreams/browser-host/phases/02-real-browser-host/02-UI-SPEC.md:58-73] “Use a single main region with this document order so controls and session status appear before the playfield for keyboard and assistive-technology users:” / “A focusable Canvas playfield with an accessible name, the instructions as its description, and fallback text for browsers without Canvas support.” / “Every control has a visible label, a minimum 44px hit area, and an obvious keyboard focus outline using the system highlight color.” / “The status element is visible text and a polite accessible status region (`role="status"`, atomic updates). Update it on Ready, file validation, Running, Paused, audio interruption, Error, and Stopped only; never announce frames, sample counts, or other high-frequency changes.”


## Project Constraints (from AGENTS.md)

- Keep one canonical machine implementation per core with a thin adapter; this phase uses the already-selected Muhtari profile only.
- Keep core semantics independent of browser/device/UI APIs. The browser page owns UI and device APIs; the public C API remains the boundary.
- The selected core is linked in-process; this is not a sandbox or crash-isolation boundary. WebAssembly compilation does not qualify browser behavior.
- Specify ownership, guest time, lifetimes, errors, limits and side effects. Keep session battery media distinct from persistent saves and snapshots.
- Prefer few dependencies. Any copied helper or palette must have source, license and maintenance ownership recorded.
- Keep public builds/tests runnable from this checkout and declared public dependencies. Verify the installed consumer boundary, positive/error/boundary paths and negative controls.
- Use generated or licensed fixtures. Do not put PII, credentials, raw saves, commercial ROM/BIOS bytes or confidential data in tracked files, logs or fixtures.
- Align docs, interface, examples and tests. Report unrun, failed and unsupported checks distinctly; never mark unrun work complete.
- Follow the selected browser-host workstream in all GSD commands. Phase 3 owns the canonical local command, required Linux CI job and consumer documentation; Phase 2 must not silently claim those deliverables.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Local file selection and UI status | Browser / Client | API / Backend | Browser owns picker, user gesture and status; C bridge/public loader owns profile-specific validation. |
| Profile identity and content load | API / Backend | Browser / Client | The installed public API owns profile/configuration and load semantics; browser checks size before any byte read. |
| Input and guest pacing | Browser / Client | API / Backend | DOM focus/lifecycle and rAF are browser concerns; one serialized public advance owns bounded guest work. |
| Indexed video conversion and presentation | Browser / Client | API / Backend | Core returns indexed pixels; Canvas 2D applies the existing profile palette and presents them. |
| PCM scheduling and interruption | Browser / Client | API / Backend | Web Audio and activation are browser-owned; C returns bounded exact PCM per advance. |
| Session lifetime and Stop | Browser / Client | API / Backend | JS invalidates callbacks and releases browser resources; the bridge calls public destroy once. |
| Persistence | — | — | No browser persistence is in this phase. |

## Standard Stack

### Core

| Technology | Version | Purpose | Why Standard |
|------------|---------|---------|--------------|
| Plain HTML, CSS and JavaScript | Browser-native | Labeled controls, focusable Canvas, status and lifecycle controller | Matches the approved UI contract and creates no framework dependency. [VERIFIED: .planning/workstreams/browser-host/phases/02-real-browser-host/02-UI-SPEC.md:8-18] “Component library \| none; use native HTML controls and semantic elements” |
| Public LibFuturo C API behind a small bridge | Installed Phase 1 package | Metadata, create/load/input/advance/destroy and bounded output | Keeps JS from duplicating C layouts. [VERIFIED: include/libfuturo/libfuturo.h:304-318] “lf_status lf_destroy(lf_instance **owned);” / “lf_status lf_set_input(lf_instance *instance, const lf_input *input);” / “lf_status lf_load(lf_instance *instance, const lf_load_request *request,” / “lf_status lf_advance(lf_instance *instance, const lf_run_request *request,” |
| Canvas 2D + File API + requestAnimationFrame + Web Audio | Pinned Chromium only | Pixel presentation, local file bytes, display pacing and browser audio graph | These are browser platform APIs directly covered by the locked requirements; no wrapper library is needed. [CITED: https://html.spec.whatwg.org/multipage/canvas.html] [CITED: https://www.w3.org/TR/FileAPI/] [CITED: https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html] [CITED: https://www.w3.org/TR/webaudio-1.1/] |
| Existing Node/CDP harness | Existing pinned runtime | Loopback server, exact browser launch, protocol assertions and sanitized report | The current runner already uses Node's built-in WebSocket and standard libraries. [VERIFIED: tests/browser/cdp.mjs:1-7] “node:crypto” / “node:http” / “node:fs” / “node:events” / “node:path” / “node:util” |
| Existing Emscripten browser build | Exact Phase 1 image and target | Build installed/moved JS/Wasm consumer | Reuse the already-recorded digest-pinned toolchain and same browser route. [VERIFIED: scripts/check-browser-package.sh:4-10] “readonly SDK_IMAGE='emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894'” / “readonly SDK_PLATFORM='linux/amd64'” / “readonly CFT_VERSION='157.0.8103.50'” / “readonly CFT_REVISION='1717349'” / “readonly CFT_ARCHIVE='chrome-headless-shell-linux64.zip'” |

### Supporting

| Technology | Version | Purpose | When to Use |
|------------|---------|---------|-------------|
| Chrome DevTools Protocol | Runtime schema from pinned browser | Assign fixture files, input, lifecycle and browser-version evidence | Fetch /json/protocol from the launched browser and use only methods actually present there; do not assume the moving “tot” schema is the pinned schema. [CITED: https://chromedevtools.github.io/devtools-protocol/] |
| WCAG 2.2 status/focus guidance | WCAG 2.2 | Keep status announcements concise and keyboard focus visible | Apply to host controls and status only; do not claim game-content accessibility. [CITED: https://www.w3.org/WAI/WCAG22/Understanding/status-messages.html] [CITED: https://www.w3.org/WAI/WCAG22/Understanding/focus-visible] |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Native Canvas 2D | WebGL/WebGPU or OffscreenCanvas | Adds rendering/context/lifecycle complexity outside this measured proof; deferred by the locked decision. |
| Bounded AudioBufferSourceNode queue | AudioWorklet/shared memory | Better for measured real-time scheduling pressure, but adds threading and lifecycle obligations; defer unless the pinned route demonstrates need. |
| Existing Node/CDP harness | Playwright/WebDriver | Adds packages and a second browser control layer. No concrete capability gap has been shown; extend the current harness. |
| Public C bridge | JavaScript mirror of C structs | Duplicates ABI/layout assumptions and raises memory-view lifetime risk; keep all public records/calls in C. |

**Installation:** None. Do not add a UI, browser automation, or audio package for this phase.

**Package Legitimacy Audit:** Not applicable; the locked stack adds no external package.

## Architecture Patterns

### System Architecture Diagram

    User-selected local A78
       │
       ├── profile/config metadata mismatch or File.size invalid ──> privacy-safe error; no read, copy, load or guest work
       │
       └── File.arrayBuffer after prechecks
              │
              v
       JS single-session controller
              │ serialized wrappers, no C layout in JS
              v
       C bridge ──> public lf_* API ──> selected Muhtari instance
              │                         │
              │ validated INDEX8 + PCM  │ one bounded advance
              v                         v
       Canvas 2D / Web Audio <── validated output
              │
              ├── hidden / audio not running / Pause ──> clear input; stop sources; reset deadline
              └── Stop ──> invalidate generation; cancel callbacks; release audio; destroy once

ASCII is the architecture diagram; follow this main-thread flow and keep every guest call serialized.

### Recommended Project Structure

Extend Phase 1's installed C consumer, page shell and Node/CDP runner. Keep host code alongside the browser consumer and C bridge; keep fixture/oracle data in existing generated/licensed test infrastructure. Do not add a framework or cross-phase CI ownership. Exact new filenames are a planning decision.

### Pattern 1: Profile-first file handling

**What:** Query the exact selected profile/configuration through the bridge before reading a File. Reject empty or over-limit File.size first; only then call File.arrayBuffer and pass a temporary byte span to the public loader. Never log filename/path/content/hash.  
**When to use:** Every selection and retry.  
**Example:**

    async function loadSelectedFile(file, profile) {
      if (!file || file.size === 0 || file.size > profile.max_content_bytes) {
        return showPrivacySafeLoadError();
      }
      const bytes = new Uint8Array(await file.arrayBuffer());
      return bridge.load(bytes);
    }

The browser File API exposes Blob size and byte-reading methods; the profile loader still decides whether content is valid. [CITED: https://www.w3.org/TR/FileAPI/] [VERIFIED: docs/muhtari-profile.md:53-58] “The adapter enforces the 1,048,704-byte limit before parsing.”

### Pattern 2: One serialized, profile-paced controller

**What:** One main-thread state machine owns input, next deadline, the live instance, queued audio and callback generation. At each due rAF callback, make at most one public advance, validate all result metadata, copy outputs into host-owned storage, then render/schedule. Drop overdue deadlines and reset on explicit Resume. Do not let event handlers, audio callbacks or stale rAF callbacks call the public API concurrently.  
**When to use:** All Running, Pause, interruption, pagehide and Stop transitions.  
**Example:**

    function onAnimationFrame(timestamp) {
      if (!isCurrentRunningGeneration()) return;
      if (timestamp < nextDeadline) return scheduleNextAnimationFrame();
      nextDeadline = nextDeadlineAfterCurrentTimestamp(timestamp);
      const output = bridge.advanceOne(currentButtons);
      validateAndCopy(output);
      presentCanvas(output.video);
      enqueueBoundedAudio(output.pcm);
      scheduleNextAnimationFrame();
    }

The HTML Standard defines the animation-frame callback timestamp and document visibility model; use actual page state and the browser timestamp rather than timer-count assumptions. [CITED: https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html] [CITED: https://html.spec.whatwg.org/multipage/interaction.html]

### Pattern 3: Copy validated output at the bridge boundary

**What:** Keep profile/run records and bounded scratch buffers in C. JS passes simple scalar arguments or bounded byte spans to wrappers; copy fresh output before another public call. Reacquire Emscripten heap views after calls that might grow memory. Do not retain raw pointers across calls or async callbacks.  
**When to use:** Every public API exchange.  
**Example:**

    const bridge = {
      queryProfile,
      createSession,
      load,
      setButtons,
      advanceOne,
      destroySession
    };

Emscripten documents direct JS/compiled-code interop and warns that memory growth can replace heap views; the approved bridge avoids making browser code responsible for public C structure layout. [CITED: https://emscripten.org/docs/porting/connecting_cpp_and_javascript/index.html] [CITED: https://emscripten.org/docs/porting/connecting_cpp_and_javascript/Interacting-with-code.html]

### Pattern 4: Explicit audio activation and bounded source lifetime

**What:** Create/resume AudioContext inside the Start/Resume event handler. Treat every state other than running as paused. Convert exact signed PCM into AudioBuffer channel data and schedule one-shot sources through a queue capped at the locked limit. On statechange, hidden state, pagehide or Stop, stop/disconnect current sources and invalidate callbacks.  
**When to use:** Start/Resume, Running, interruption and teardown.  
**Caveat:** CDP input dispatch is not sufficient proof of activation. Assert the page sees a trusted click and active user activation at the handler, then observe the AudioContext transition to running. Never disable Chrome's autoplay policy to make the test pass. [CITED: https://developer.chrome.com/blog/autoplay/] [CITED: https://www.w3.org/TR/webaudio-1.1/] [CITED: https://chromedevtools.github.io/devtools-protocol/tot/Input/]

### Anti-Patterns to Avoid

- Reading or copying file bytes before profile identity and File.size checks.
- Handling cartridge syntax in JS or treating the accept attribute as validation.
- Duplicating C enums/struct layouts in JavaScript or keeping Wasm heap views across potentially reallocating calls.
- Scheduling one public advance per rAF unconditionally, accumulating overdue work, or calling public APIs from overlapping event/audio callbacks.
- Treating synthetic visibility/pagehide/pageshow dispatch as browser lifecycle evidence.
- Starting AudioContext on page load, muting autoplay policy, using unbounded source queues, or claiming physical audio from graph evidence.
- Rendering palette indices as grayscale, resizing the Canvas backing bitmap to CSS/DPR dimensions, or changing the copied palette without its notice/license.
- Echoing selected file details in status, logs, URL, storage or evidence.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| A78 validation | A second JS cartridge parser | Public profile's lf_load path | It is the accepted parser/compatibility authority and already checks supported topology. |
| Core records/API | JS ABI mirror | Small C bridge over public lf_* | Avoids duplicate layouts and lets C validate bounded records. |
| Browser timing | Custom wall-clock loop | rAF timestamps + explicit rational deadline | Browser owns display cadence; cap work to one public advance and drop overdue deadlines. |
| Pixel drawing | Bespoke GPU pipeline | Canvas 2D plus existing profile palette | Satisfies the locked route with less state and dependency cost. |
| Audio device output | Host audio system or audio worklet | Web Audio graph with bounded AudioBufferSourceNode queue | Phase proves browser graph processing only. |
| Test-browser automation | New browser driver dependency | Existing Node built-ins + CDP | Reuses the exact pinned browser and loopback package route. |

**Key insight:** The phase's risk is ownership and lifecycle across asynchronous browser APIs, not the cost of drawing 320×242 pixels. Keep state in one controller and make the bridge the only route to the public instance.

## Common Pitfalls

### Pitfall 1: Treating picker metadata as trust

**What goes wrong:** A renamed, empty, truncated or unsupported image reaches Wasm or is treated as loaded.  
**How to avoid:** Size-check before any read/copy; call public load; verify refusal leaves progress at zero; then prove a valid retry.

### Pitfall 2: Assuming the hidden lifecycle is testable in Headless Shell

**What goes wrong:** Target activation or a CDP event is mistaken for a real hidden document; HOST-05 appears covered without browser-observed visibility change.  
**How to avoid:** In Wave 0, start the exact pinned shell, minimize its browser window through the runtime-supported Browser protocol, and read page-observed visibility state/events. Target activation alone leaves the document visible. Do not synthesize the signal or broaden browser support.
**Warning sign:** Only CDP command success is captured, with no page-observed hidden state.

### Pitfall 3: Faking trusted activation

**What goes wrong:** Tests pass only because the browser is launched with a weakened autoplay policy or a page script calls resume directly.  
**How to avoid:** Use CDP input on the visible native Start/Resume control; assert event.isTrusted, navigator.userActivation.isActive and AudioContext state. The locked target and autoplay settings stay unchanged.  
**Warning sign:** The context reports running before the action or the test never checks activation.

### Pitfall 4: Heap-view lifetime and output ownership

**What goes wrong:** JS reads stale views after Wasm memory growth or the core overwrites output while asynchronous Canvas/audio work still references it.  
**How to avoid:** Copy and validate each bounded output before another public call, and reacquire Module heap views after possible growth. Emscripten's docs explicitly warn about refreshed views after memory growth. [CITED: https://emscripten.org/docs/porting/connecting_cpp_and_javascript/Interacting-with-code.html]

### Pitfall 5: Queue growth and stale playback

**What goes wrong:** Slow browser scheduling accumulates input/output and later plays old game audio after pause, hide or Stop.  
**How to avoid:** Enforce the locked four-frame cap, stop/disconnect sources on every interruption, gate guest advances on AudioContext running, and tie source/callback cleanup to the current session generation. Do not create an unbounded queue to hide underruns.

### Pitfall 6: A “green” pixel or lifecycle check with no negative control

**What goes wrong:** A test only observes that some output exists, so a wrong palette, stale frame, skipped branch or fake browser event goes unnoticed.  
**How to avoid:** Compare both INDEX8 bytes and Canvas readback to the frozen oracle; mutate one expected pixel/sample in a harness control and prove that assertion fails. Require actual hidden/restored state for lifecycle evidence.

### Pitfall 7: Overstating the browser trust boundary

**What goes wrong:** In-process Wasm is described as isolating the host from parser/core faults.  
**How to avoid:** Keep the size limit and API bounds, but describe Wasm as the build target only. The accepted trust model remains a linked trusted core running in the host process.

## Code Examples

These are implementation patterns grounded in the official APIs; they are not claims that this code already exists.

### File handling

    if (isEmpty(file) || file.size > profile.max_content_bytes) {
      return rejectWithoutReading();
    }
    const bytes = new Uint8Array(await file.arrayBuffer());
    return bridge.load(bytes);

[CITED: https://www.w3.org/TR/FileAPI/] File.size is available before asynchronous byte reading. Use the public profile loader for format validation.

### Canvas conversion

    const image = createProfileSrgbImageData(profile, indexed, palette);
    context.putImageData(image, originX, originY);

[CITED: https://html.spec.whatwg.org/multipage/canvas.html] Keep the backing bitmap at profile dimensions; scale the CSS presentation proportionally and compare actual Canvas readback.

### Safe teardown

    function stopSession(session) {
      session.generation = nextGeneration(session.generation);
      cancelAnimationFrame(session.frameHandle);
      stopAndDisconnectSources(session);
      session.bridge.destroySession();
      session.state = "destroyed";
    }

[CITED: https://www.w3.org/TR/webaudio-1.1/] In implementation, make destroy idempotent and have every captured callback verify its generation before any bridge call.

## State of the Art

| Older or weaker approach | Recommended approach | Practical effect |
|--------------------------|----------------------|------------------|
| setInterval or one-step-per-callback timing | rAF timestamp plus rational deadline and one bounded advance | Presentation follows the browser callback; a delayed tab cannot create a backlog. [CITED: https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html] |
| Treating Web Audio construction as permission to play | Explicit Start/Resume activation and AudioContext state check | Matches Chrome autoplay behavior and makes the test prove the user's action. [CITED: https://developer.chrome.com/blog/autoplay/] |
| Testing hidden behavior with dispatched DOM events | Actual target/page transition observed inside the page | Verifies the real browser lifecycle rather than a handler in isolation. [CITED: https://html.spec.whatwg.org/multipage/interaction.html] |
| Assuming the moving CDP schema matches pinned Chrome | Read the exact launched browser's protocol schema and version | Avoids dependency on protocol methods absent from the pinned build. [CITED: https://chromedevtools.github.io/devtools-protocol/] |

**Deprecated/outdated:**
- Do not use the retired W3C Page Visibility Level 2 draft as current normative guidance; use the HTML Standard's page visibility model. [CITED: https://html.spec.whatwg.org/multipage/interaction.html]

## Security Domain

Security enforcement is enabled at ASVS Level 1. Use current OWASP ASVS 5.0 chapter names; the older V2/V3/V4/V5/V6 template labels do not match the current chapter mapping. ASVS 5.0's versioned IDs should be tied to 5.0.0. [CITED: https://asvs.owasp.org/] [CITED: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x11-V2-Validation-and-Business-Logic.md]

### Applicable ASVS Categories

| ASVS 5.0 category | Applies | Standard control for this phase |
|-------------------|---------|---------------------------------|
| V1 Encoding and Sanitization | Yes | Keep filenames/errors as text; do not interpolate file data into HTML, script, URL or logs. [CITED: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x10-V1-Encoding-and-Sanitization.md] |
| V2 Validation and Business Logic | Yes | Check exact profile, size and bounded state before reads/calls; test refusal before guest work. [CITED: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x11-V2-Validation-and-Business-Logic.md] |
| V3 Web Frontend Security | Yes | Keep served consumer assets same-origin; deny unexpected external requests; use the route's restrictive CSP. [CITED: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x12-V3-Web-Frontend-Security.md] |
| V5 File Handling | Yes | Treat A78 bytes as untrusted; define type/size; reject before reading when over limit and use the public parser. [CITED: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x14-V5-File-Handling.md] |
| V13 Configuration | Yes | Keep local server bound to loopback, exact browser/policy pinned, and external destinations absent from the route. [CITED: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x22-V13-Configuration.md] |
| V14 Data Protection | Yes | No file persistence or upload; exclude file identifiers/bytes/hashes from outputs and retained evidence. [CITED: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x23-V14-Data-Protection.md] |
| V15 Secure Coding and Architecture | Yes | One owner serializes calls; callbacks must be generation-guarded; document that Wasm is not isolation. [CITED: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x24-V15-Secure-Coding-and-Architecture.md] |
| V16 Security Logging and Error Handling | Error-copy guidance only | Keep consumer errors generic and private; this chapter's listed requirements begin above Level 1, so do not represent it as an L1 gate. [CITED: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x25-V16-Security-Logging-and-Error-Handling.md] |
| V6 Authentication, V7 Session Management, V8 Authorization, V9 Tokens, V10 OAuth/OIDC, V11 Cryptography, V12 Secure Communication, V17 WebRTC | No, for this local host scope | No account, remote auth/session, authorization, token, cryptographic user-data, external service or WebRTC flow is selected. Reassess only if scope changes. [CITED: https://asvs.org/] |

### Known Threat Patterns

| Pattern | STRIDE | Mitigation |
|---------|--------|------------|
| Oversized/malformed image consumes browser/Wasm memory or reaches parser too early | Denial of Service / Tampering | Pre-read size guard, public load validation, bounded buffers, refusal-progress assertions. |
| Filename/content leaks to logs, URLs, storage or test report | Information Disclosure | Never echo; use generated canary fixture and scan each captured output surface. |
| Stale rAF/audio callback calls a destroyed instance | Tampering / availability | Invalidate generation first; every callback checks it; call destroy once; assert no later bridge calls. |
| Unexpected network requests or remote content | Information Disclosure / Tampering | Loopback-only server, restrictive CSP, capture and fail unexpected requests. |
| Treating Wasm as parser sandbox | Elevation / availability | Preserve in-process trust statement; do not promise crash isolation. |

## Environment Availability

| Dependency | Required by | Available | Version / evidence | Fallback |
|------------|-------------|-----------|-------------------|----------|
| Node.js | CDP runner | Yes | v26.10.0 from local runtime probe; runner checks built-in WebSocket [VERIFIED: tests/browser/cdp.mjs:26-32] | None; use the pinned runtime selected by Phase 1. |
| Docker | Emscripten/CFT route | Yes | Local daemon reports linux/aarch64; the exact CFT probe completed inside `docker run --platform linux/amd64` | Use the pinned linux/amd64 container route from this daemon; preserve requested platform and container identity in evidence. |
| CMake / CTest | Browser package and target tests | Yes | Local probes: CMake 4.4.3, CTest 4.4.3 | None for this route. |
| Chrome for Testing Headless Shell | Exact-browser execution | Pinned by script | Version 157.0.8103.50, revision 1717349 [VERIFIED: scripts/check-browser-package.sh:6-10] | No alternate browser is in scope. |
| New npm/browser/audio packages | — | Not required | No package installation selected in CONTEXT/UI spec | None. |

Availability records current host probes only; no builds, tests, or sibling-repository operations were run for this research. The Phase 1 verification report establishes the prior exact browser/package route, but Phase 2 behavior is unverified.

## Validation Architecture

Nyquist validation is enabled. No tests were run during this research task.

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Existing custom Node/CDP runner; built-in Node libraries; no added framework/package |
| Config file | None |
| Fast command | `scripts/check-browser-host-worktree.sh <scenario>` is planned for warmed single-scenario runs over current uncommitted code; measure duration before setting any latency gate. |
| Full suite | scripts/check-browser-package.sh after Phase 2 extension; full rebuild/download route is expected to exceed 30 seconds and has no measured timing here. Phase 3 owns the canonical command. |

### Phase Requirements → Test Map

| Req ID | Behavior | Test type | Automated command / seam | File exists? |
|--------|----------|-----------|---------------------------|--------------|
| HOST-01 | Profile-first, pre-read size, malformed/oversized no progress, valid retry | Browser integration + public consumer | Extend installed consumer scenario in tests/browser/cdp.mjs; assert reads/copies/load/progress and retry | Partial: Phase 1 consumer only verifies identity/mismatch before load |
| HOST-02 | Key mapping, releases/repeats/combined, clear on blur/hidden/stop, cadence/no catch-up/no overlap, visible focus and accessible labels/status | Browser integration + deterministic scheduler control | CDP input, DOM/accessibility assertions, and timestamp-controlled scheduler seam plus actual hidden-page observation | Missing |
| HOST-03 | Exact indexed output and actual Canvas2D pixels | Browser integration | Compare raw output and getImageData readback with independent oracle; deliberate pixel mutation must fail | Partial: fixture/oracle exists; Canvas host absent |
| HOST-04 | Trusted Start, running AudioContext, exact bounded samples, interruption cleanup | Browser integration | CDP click + page userActivation/isTrusted/state evidence; inspect AudioBuffer properties and graph output; suspend/state transition cleanup | Missing |
| HOST-05 | Stop twice, hidden/restored, source cleanup, destroy once, stale callback no later calls | Browser integration | Minimize/restore pinned Headless Shell window and assert page-observed visibility; capture `Page.backForwardCacheNotUsed`; pagehide and captured stale callback controls | Minimize/restore confirmed; BFCache disabled on current route |

### Sampling Rate

- Per task: use a scenario-specific browser runner after package setup; keep deterministic state/deadline checks separate from real browser lifecycle checks.
- Per wave: rerun all affected installed-consumer scenarios against the same moved JS/Wasm artifacts and fresh browser profile.
- Phase gate: all five HOST requirements have passing agent-run evidence through the installed consumer. Do not replace this with source-only unit tests.

### Wave 0 Gaps

- Add bridge instrumentation for read/copy/load/advance/destroy counts and ensure it cannot expose user content.
- Prove trusted CDP click activation and graph activity with the executable Start control. For hidden/visible transitions, query exact `/json/protocol`, use `Browser.getWindowForTarget` plus `Browser.setWindowBounds(windowState:"minimized")`, then restore `windowState:"normal"`; require page-observed hidden/visible states and visibilitychange events. Also retain Page.setWebLifecycleState frozen as a hidden-only control. Attempt same-origin BFCache and capture `Page.backForwardCacheNotUsed`; current evidence reports `BrowsingInstanceNotSwapped` and `BackForwardCacheDisabledForDelegate`, so BFCache stays unclaimed unless a genuine persisted restoration is observed.
- Add a worktree-aware path that runs one named pinned-CFT scenario against current code without requiring commits, while retaining the strict clean archived-HEAD final route. Measure cold setup and warmed scenario time before setting a feedback-latency threshold.
- Wire generated fixture/oracle to raw INDEX8 and Canvas readback, with a deliberate pixel mutation control.
- Add exact startup/steady PCM oracle, AudioBuffer/graph assertions and interruption/Stop source cleanup.
- Add deterministic callback capture/generation checks and actual privacy/request/persistence capture.
- Assert approved document order, accessible control names, focus visibility, Canvas name/description/fallback and concise status updates; do not assert or claim full game-content WCAG conformance.

**Manual-only:** None selected. A physical speaker check is explicitly out of scope; report graph activity only.

## Assumptions Log

| # | Claim | Section | Risk if wrong |
|---|-------|---------|---------------|
| A1 | Activating another target makes the original Headless Shell page hidden. [RESOLVED FALSE on tested route] Target activation stayed `visible`; Browser window minimize/normal was separately confirmed to produce hidden/visible states and events. | Common Pitfalls / HOST-05 | Do not treat target activation as hidden lifecycle evidence; use the confirmed minimize/normal transition. |
| A2 | Same-origin back/forward can restore through BFCache in the pinned route. [RESOLVED FALSE on tested route] `persisted=false`; `Page.backForwardCacheNotUsed` reports `BrowsingInstanceNotSwapped` and `BackForwardCacheDisabledForDelegate`. | HOST-05 | Keep BFCache restoration unclaimed; still implement lifecycle handlers and teardown. |
| A3 | CDP-dispatched pointer input reaches Start as trusted with active user activation. [RESOLVED TRUE on tested route] `isTrusted=true`, active user activation, and click-created 48 kHz context enters running. | Audio pattern / HOST-04 | Verify the final UI's real Start action, not direct script resume. |
| A4 | A warmed single-scenario CFT run can finish in under 30 seconds. [ASSUMED] | Validation Architecture | Do not optimize or gate on this threshold until measured; full package build is longer. |
| A5 | Local Docker can emulate the pinned linux/amd64 image from its linux/aarch64 daemon. [RESOLVED TRUE on exact route] The pinned CFT probe succeeded inside `docker run --platform linux/amd64`. | Environment Availability | Continue using the pinned container route; report the requested platform and runtime identity. |

## Open Questions (RESOLVED)

1. **Can the exact pinned browser produce BFCache restoration?**
   - What we know: minimized/normal produced page-observed hidden then visible and corresponding visibilitychange events; same-origin history reports `persisted=false`; `Page.backForwardCacheNotUsed` reports `BrowsingInstanceNotSwapped` and `BackForwardCacheDisabledForDelegate`.
   - What's unclear: no Phase 2 behavior depends on BFCache. This exact delegate reports it disabled.
   - Recommendation: keep BFCache restoration unclaimed and out of Phase 2's acceptance criteria. Do not weaken or replace the exact route to force a persisted result.
   - Status: resolved for this route as unsupported; same-origin history reported `persisted=false` with `BrowsingInstanceNotSwapped` and `BackForwardCacheDisabledForDelegate`. BFCache is not a Phase 2 acceptance requirement; continue the actual visibility lifecycle, pagehide and teardown checks.


## Follow-up Exact-Route Feasibility Evidence

**Observed in a disposable probe on the maintainer's local exact-route environment, using the pinned Emscripten container and Chrome for Testing Headless Shell 157.0.8103.50.** These observations update the assumptions above; they do not establish Phase 2 acceptance or waive any requirement.

| Probe | Exact observation | Planning consequence |
|-------|-------------------|----------------------|
| Trusted activation and graph | A CDP-dispatched click on the actual button yielded `event.isTrusted=true` and `navigator.userActivation.isActive=true`. The click-created `AudioContext` reached `running` at 48 kHz. An `AnalyserNode` reported RMS `0.200000003` for constant `0.2` PCM. | Put an executable Start control and graph path in the tracer before Wave 0; then use the same trusted route for Muhtari PCM checks. This is browser-graph evidence, not physical-speaker evidence. |
| Target activation | Activating another target left the original document `visibilityState="visible"` and emitted no `visibilitychange`. | Do not treat target activation as a hidden-page test. |
| Visibility emulation | `Emulation.setPageVisibilityState` is not implemented. `Page.setWebLifecycleState({state:"frozen"})` produced hidden and a real visibilitychange but `active` did not restore visible. `Browser.getWindowForTarget` plus `Browser.setWindowBounds(windowState:"minimized")` produced page-observed `{state:hidden, hidden:true, events:[hidden]}`; restoring `windowState:"normal"` produced `{state:visible, hidden:false, events:[hidden,visible]}`. | Use minimize/normal as the exact pinned-browser hidden/visible lifecycle control. Verify the session remains paused after visibility returns, until explicit Resume. Target activation alone is not a hidden test; keep the transition mechanism labeled precisely. |
| BFCache | Same-origin `/` → `/next` → back emitted `pagehide/pageshow` with `persisted=false`; `Page.backForwardCacheNotUsed` reported `BrowsingInstanceNotSwapped` and `BackForwardCacheDisabledForDelegate`. | Keep BFCache restoration unclaimed; this does not block visibility hide/restore lifecycle coverage or other Phase 2 tasks. |

The minimize/normal result was confirmed in one disposable probe in the maintainer's local environment using the pinned Headless Shell 157.0.8103.50 route. Upstream Chromium's official [headless protocol test](https://chromium.googlesource.com/chromium/src/%2B/af2192d5c35f0d946a26260e34d1b89d85596a12) and [window-minimize test change](https://chromium.googlesource.com/chromium/src/%2B/0a28e61edb261746ce68922b2f5fcbfc43fabd1d%5E%21/) support this mechanism. Keep a runtime `/json/protocol` check and page-observed hidden/visible assertions in the executable scenario.

## Sources

### Primary

- [WHATWG HTML Standard: Canvas pixel manipulation](https://html.spec.whatwg.org/multipage/canvas.html#pixel-manipulation) — Canvas bitmap, pixel APIs and color-space model.
- [WHATWG HTML Standard: animation frames](https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html#animation-frames) — rAF callbacks/timestamps.
- [WHATWG HTML Standard: interaction and page visibility](https://html.spec.whatwg.org/multipage/interaction.html) — visibility and focus behavior.
- [W3C File API](https://www.w3.org/TR/FileAPI/) — Blob size and asynchronous reads.
- [Web Audio API 1.1](https://www.w3.org/TR/webaudio-1.1/) and [Chrome autoplay policy](https://developer.chrome.com/blog/autoplay/) — context lifecycle, buffers and activation.
- [Chrome DevTools Protocol](https://chromedevtools.github.io/devtools-protocol/) — runtime schema; [DOM file input](https://chromedevtools.github.io/devtools-protocol/tot/DOM/), [input](https://chromedevtools.github.io/devtools-protocol/tot/Input/), [Page lifecycle](https://chromedevtools.github.io/devtools-protocol/tot/Page/), [Target](https://chromedevtools.github.io/devtools-protocol/tot/Target/).
- [Chrome for Testing availability](https://googlechromelabs.github.io/chrome-for-testing/) — official browser artifact metadata.
- [Emscripten JS/C interop](https://emscripten.org/docs/porting/connecting_cpp_and_javascript/index.html) and [interacting with code](https://emscripten.org/docs/porting/connecting_cpp_and_javascript/Interacting-with-code.html) — bridge and heap-view lifetime.
- [WCAG 2.2 status messages](https://www.w3.org/WAI/WCAG22/Understanding/status-messages.html), [focus visible](https://www.w3.org/WAI/WCAG22/Understanding/focus-visible).
- [OWASP ASVS 5.0](https://asvs.org/) — current level/version and category structure.

### In-repository

- Phase 2 context, requirements, approved UI contract, workflow and project instructions.
- include/libfuturo/libfuturo.h; docs/muhtari-profile.md; tests/installed-consumer fixture/oracle; Phase 1 verification, consumer, CDP runner and browser package script.
- tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md — copied palette source/license notice; preserve with any reused palette.

## Metadata

**Confidence breakdown:**
- Standard stack: MEDIUM — approved context and installed route are explicit; platform APIs are grounded in official primary documentation.
- Architecture: MEDIUM — public ownership and tier mapping are clear; minimize/normal visibility transitions passed one exact-route probe, while BFCache is disabled by this headless delegate.
- Pitfalls: MEDIUM — normative API hazards and feasibility behavior are sourced and probed; integrated host pause/restore, actual Muhtari PCM, and warmed scenario timing still need implementation evidence.

**Research date:** 2026-11-10  
**Valid until:** 2026-12-09, or sooner if the pinned browser, profile contract or workflow changes.

