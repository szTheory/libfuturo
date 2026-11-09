# Feature Landscape: v1.9 Browser Host

**Domain:** One-profile browser host for the libfuturo C API  
**Researched:** 2026-11-09  
**Confidence:** MEDIUM overall — repository evidence is strong for the selected profile and existing host contract; browser-platform behavior is documented by current specifications, but no WebAssembly/browser route exists in this checkout and no browser execution was performed.

## Recommendation

Build one small browser consumer around a separately installed WebAssembly build of LibFuturo and Muhtari. Keep the browser-facing host in plain HTML and JavaScript. Put public `lf_*` calls in a small C consumer wrapper compiled against the installed package, so JavaScript never has to mirror public C structure layouts. The wrapper owns one `lf_instance`, bounded output buffers, and exact profile checks; the page owns file selection, input events, pacing, canvas presentation, Web Audio, and lifecycle.

Use the exact upstream release and project profile already evidenced by v1.8:

| Field | Selection |
|---|---|
| Upstream core | Muhtari v0.11.1, source `d58f125297c4d63a7a8108112a5eafff6f53a76a` |
| LibFuturo profile | `muhtari-ntsc-v2`, API 8, ABI 1, behavior revision 6, native state format 1 |
| Effective configuration | `muhtari-ntsc-battery-diagnostic`, explicitly selected, no extra options |
| Test content | Project-generated 16,512-byte A78 fixture; SHA-256 `136cbead3da4bde24ea23acf36eb8daacced88074bbe021888aa4e17d987195e` |
| Target qualification | One pinned Chromium build initially; report its exact version with the artifact and test result |

This is a good first browser target because this exact released core/profile already has successful public-consumer and relocated-installed-consumer evidence. The existing evidence is local macOS native evidence; it does not qualify WebAssembly, a browser, another profile, or browser save durability. See [v1.8 route evidence](../../../machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/evidence/local-macos-arm64.md), [the profile contract](../../../../../docs/muhtari-profile.md), and the [Muhtari v0.11.1 release](https://github.com/szTheory/muhtari/releases/tag/v0.11.1).

Keep the first proof focused on one local user-selected A78 file, one keyboard mapping, one rendered profile frame at a time, software video, and audible Web Audio output after an explicit user action. Do not claim general browser support from one Chromium row. Do not implement machine snapshots in the browser host. A durable battery-save journey is also not required to establish the browser input/video/audio boundary; if the selected product acceptance requires saves, add a separate, narrow IndexedDB media-copy/restore requirement and label browser storage as evictable best-effort storage.

## Product Boundary and Minimal Data Flow

```text
file picker ──size check/read──> JavaScript host ──bytes──> C consumer wrapper
keyboard ──button bitset───────> JavaScript host ──input──> lf_set_input
requestAnimationFrame ─────────> JavaScript host ──frame──> lf_advance
                                                             │
                             LibFuturo + pinned Muhtari <─────┘
                                   │ indexed video + S16 PCM
                                   ├── palette expansion ──> Canvas 2D
                                   └── bounded audio queue ─> Web Audio destination
```

The host and core remain separate owners. JavaScript supplies data and browser services; the C wrapper calls the public API and exposes bounded spans/results; `lf_instance` owns its accepted core session. The selected profile reports `LF_TIME_FRAME`, maximum one work unit per call, zero overshoot, input sampled at advance start, INDEX8 video at 320×242, mono S16 audio at 48 kHz, up to 801 samples per call, and a 1,048,704-byte content maximum. The generated fixture and prior API 8 route exercise first-frame audio as well as steady output, so tests must honor the reported `audio_produced_samples` instead of assuming every frame produces exactly 801 samples. Current public profile fields and call ownership are in [`libfuturo.h`](../../../../../include/libfuturo/libfuturo.h).

## Table Stakes

| Feature | Why expected | Complexity | Recommendation and measurable behavior |
|---|---|---:|---|
| Real installed WebAssembly consumer | A browser build alone does not prove JavaScript bindings, module loading, browser services, or consumer packaging. | High | Build the SDK/core with a pinned Emscripten toolchain; install it to a fresh prefix; compile a separate C consumer against that prefix; run the served `.wasm` and generated JS in the pinned browser. Record source, toolchain, package/config identity, WebAssembly and JavaScript digests, browser version, fixture digest, and result identity. No source-tree include/library paths may satisfy the consumer. Emscripten documents `emcmake` for CMake and a cooperating JS runtime plus `.wasm` output. |
| Exact profile/configuration gate | Metadata drift can make the host interpret output or input incorrectly. | Medium | Query profile before loading; require the exact IDs, API/behavior revisions, input mask `0xF1`, work unit and bounds, INDEX8 320×242 video, S16 interleaved mono 48 kHz audio, and rational frame cadence. Reject a missing or mismatched profile before creating a session. Re-check each `lf_advance` result’s formats, extent/stride, valid flags, work progress, and produced sample count. |
| Bounded local content load | Browser file APIs read selected bytes into memory; picker filters do not validate file data. | Medium | Accept a user-selected file only. Read `lf_profile.max_content_bytes` from the profile and reject larger files before `arrayBuffer()` or Wasm-heap allocation; then pass exact bytes to `lf_load` and let the real core validate format/topology. Test zero length, truncated/malformed, valid generated fixture, and max+1 bytes. The HTML `accept` attribute may guide the picker but is only a hint. Do not upload, persist, or put file bytes/name in URLs or logs. |
| Keyboard input through the browser | The host must own physical/browser input and map it explicitly into `lf_input`. | Low | Use keydown/keyup to maintain a bounded bitset for the API 8 diagnostic profile’s supported A/directions; snapshot that bitset before each advance. Ignore repeats for state tracking and clear all held buttons on window blur, `visibilitychange` to hidden, stop, and pagehide. Test each mapped control and key release; after focus/visibility loss the next run input must be zero. |
| Profile-paced guest scheduling | Browser callback cadence is not guest time; hidden-page throttling is normal. | Medium | Use `requestAnimationFrame` as the presentation clock and the profile’s rational 39,375,000/656,711 Hz cadence for a bounded deadline/phase accumulator. Make at most one `lf_advance` unit call per due frame. Skip missed presentation deadlines rather than running an unbounded catch-up burst. Hidden pages pause guest advancement; resume starts from the next eligible deadline with no hidden-time guest catch-up. Verify exact cumulative frame units and no concurrent calls. |
| Software video presentation | The profile returns indexed pixels rather than browser-ready RGBA. | Medium | Use one 2D canvas at the profile’s 320×242 logical size. Reuse an `ImageData`/`Uint8ClampedArray`, expand each palette index to RGBA in one bounded pass, and call `putImageData`; scale the canvas in CSS with pixelated rendering. Verify the canvas dimensions and literal expected pixels after a frame. Preserve the source/license notice for any palette table copied from the existing host. |
| Browser audio start, pacing, and interruption | Raw PCM must reach a browser-owned audio graph, and autoplay/interruption policies are observable runtime behavior. | Medium | Create or resume `AudioContext` from the explicit Start/Resume user action. For the first profile, schedule bounded 48 kHz mono `AudioBufferSourceNode` chunks from each frame; this keeps the implementation smaller than an AudioWorklet and lets Web Audio handle context/device-rate conversion. Bound scheduled lookahead (recommend at most four frames); expose mute and stop. Pause guest advance when the context is not running, discard stale queued audio on hide/interruption, and resume only after the context is running again. Verify a fresh context does not mark audio active before the gesture, becomes running after it, processes non-silent fixture audio, and closes on explicit stop. This proves the browser graph path, not speaker hardware or subjective audibility. |
| Explicit lifecycle and interruption behavior | A tab can become hidden, audio can be suspended/interrupted, and a page can be restored from the back/forward cache. | Medium | Explicit Stop cancels scheduled frames, clears input, stops/disconnects source nodes, destroys the instance exactly once, and releases buffers. On hidden/pagehide pause and clear input; if `pageshow` reports a restored page, show a paused state and require a user action to resume audio. A destroyed or stopped session must never receive a later input/advance callback. Do not promise cleanup on abrupt process kill or power loss. |
| Honest browser support row | Source portability and successful Wasm compilation do not establish browser operation. | Medium | The release/test report names the exact browser, operating system, toolchain, artifact digests, profile, and generated fixture. Pass only when the installed consumer actually runs in that browser and the browser APIs above are used. An unavailable, skipped, or mocked browser check is not a pass. |

## Rendering, Audio, and Input Choices

| Concern | Choice | Alternatives and tradeoffs |
|---|---|---|
| Canvas | **Canvas 2D `ImageData` / `putImageData`** | Lowest setup cost for 77,440 INDEX8 bytes per 320×242 frame; one palette conversion gives a 309,760-byte RGBA buffer. `OffscreenCanvas` moves work to a worker but adds worker transfer, shutdown, and browser-support paths; use only after a measured main-thread bottleneck. WebGL can use a palette texture and nearest filtering, but adds shaders, GPU state, and context-loss recovery without a demonstrated need at this size. WebGPU adds device negotiation and another support surface; no 3D, compute, or measured workload justifies it here. No performance threshold is inferred from these byte counts. |
| Audio | **Web Audio with explicit activation and bounded scheduled buffers** | This profile emits PCM, so `<audio>` with encoded media is the wrong boundary. `AudioBufferSourceNode` is the smaller initial path and integrates with the browser’s audio clock; test for queue underrun/latency in-browser. `AudioWorklet` is the next option if measured object scheduling or jitter is inadequate; it needs a real-time-safe worklet and bounded producer/consumer transport. Avoid `SharedArrayBuffer` initially because it brings cross-origin-isolation deployment requirements. |
| Input | **Keyboard first** | It is browser-owned, deterministic to automate, and enough to prove the profile’s logical input mapping. The W3C Gamepad draft hides `getGamepads()` data until user interaction to reduce fingerprinting and exposes connection/lifecycle behavior that needs separate browser/device coverage. Add Gamepad only when a product requirement needs controller support; it is not needed for this single-profile proof. |

## Conditional Persistence Decision

Do not implement snapshots in this milestone. They add state identity, size, version, restore atomicity, and cross-build questions that do not help prove browser scheduling or presentation. The v1.8 Muhtari snapshot exception is native macOS evidence for a specific build/fixture; it does not carry over to WebAssembly.

Do not silently claim durable battery saves either. The chosen API 8 diagnostic configuration exposes a 34,816-byte HSC/SaveKey span, and the existing generated scenario changes a SaveKey byte. If the milestone’s product acceptance requires that write to survive a reload, add exactly one host-owned IndexedDB save-copy/import round trip: key by core/profile/configuration/content identity; import before positive guest work; commit the copied bytes in a transaction; acknowledge only after transaction completion and readback; fail visibly on quota or transaction error. The Storage Standard starts origins in best-effort mode and permits clearing best-effort data under storage pressure. Therefore even this narrow extension establishes browser-local best-effort save behavior, not native filesystem durability, cloud sync, crash/power-loss recovery, or a stable cross-build save format. Avoid storing the user’s ROM alongside saves. The selected recommendation for this first browser-host proof is to defer persistence and state that the session’s battery media is in-memory only.

## Failure Classes and Independent Oracle

| Failure class | Distinct proof | Independent oracle/control |
|---|---|---|
| Wrong artifact, exports, loader MIME, or stale package | Browser fails before presenting the session or profile identity differs. | Consumer compiles against installed Wasm package; browser loads the exact `.wasm` and JS digest from the test artifact. Deliberately substitute a profile/package identity and require startup rejection. |
| JS/C ABI and linear-memory lifetime | Bad offsets, stale heap views after memory growth, incorrect struct layout, or buffer aliasing corrupt one call. | Keep public records and output allocations inside C wrapper; refresh JS views from current module memory after each C call; use one fixed-size output span. Compare wrapper status/metadata and copied output bytes against the C oracle. Exercise a controlled memory-growth/rebind case if growth is enabled. |
| Oversized or malformed user content | Memory blowup, parser failure, or a failed load being reported as playable. | Check max+1 before reading/copying; a generated malformed file under the cap must be refused by `lf_load`; then load the valid fixture successfully. An `accept` extension or MIME string is not the oracle. |
| Input mapping or stuck buttons | Input disappears, maps to the wrong logical bit, or remains held after focus loss. | Browser-sent keydown/keyup events drive the fixture’s distinct expected input responses; a wrong-bit negative control must fail. Blur/hidden/stop followed by one frame must report zero buttons. |
| Scheduler drift, hidden-page work, or catch-up burst | One rAF callback equals a frame incorrectly, guest time jumps after a hidden tab, or asynchronous callbacks interleave calls. | Compare cumulative `LF_TIME_FRAME` units and fixture output to exact expected frame indices. Open another tab to make the subject hidden; require advancement to stop, zero input on return, and bounded one-call resumption. |
| Canvas conversion or palette mismatch | Correct core indices appear as wrong colors/rows, stale image, or bad dimensions. | Check browser canvas readback against literal RGBA pixels derived from the exact fixture/profile palette and check selected full-frame index digest against the existing v1.8 oracle. Change one expected pixel in a negative-control mode and require failure. The existing host palette carries MIT/BSD-3 provenance; preserve notices if reused. |
| Web Audio policy, interruption, underflow, or stale queue | Browser blocks start, audio context stops, or old queued PCM plays after resume. | In a fresh browser context require Start gesture before `running`; after start, check actual analyser/graph activity and exact produced PCM/sample counts against a static fixture oracle. Suspend or background the context, require guest pacing to pause and stale queue to clear, then resume through the user path. This does not test physical speakers. |
| Lifecycle races | Stop/pagehide is followed by a late callback, double destroy, or buffers used after release. | Instrument lifecycle counters at the C wrapper boundary: one terminal `lf_destroy`, no input/advance after stop, no queued browser callback after completion, and zero retained session buffers. Use `pageshow.persisted` to confirm restored pages remain paused. |
| Storage and privacy confusion | A file or save is uploaded, logs reveal private names/bytes, or an IndexedDB commit is presented as indestructible. | For the recommended transient scope, assert no non-local requests, no IndexedDB writes, no file bytes/name in URL/console evidence. If save persistence is later accepted, transaction failure must not advance host acknowledgment and the UI must call the storage browser-local/best-effort. |

The existing [API 8 oracle](../../../machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-RESEARCH.md) uses project-generated content, literal frame/media values, video hashes, PCM hashes, and wrong-oracle controls. Reuse those frozen expected values as a test oracle independent of the browser run; do not generate expected browser values during the run under test. Comparing the WebAssembly result with the native route is useful for detecting browser-build divergence, but both use the same upstream core and therefore do not establish hardware accuracy. The selected milestone claims integration consistency for this exact profile and fixture, not system-wide emulation accuracy.

## Anti-Features

| Anti-feature | Why avoid it | Do instead |
|---|---|---|
| React/Vue or a broad player shell | No current browser code or user flow requires a framework. It increases runtime dependencies before the host contract is proven. | One static page with native controls and a small JavaScript module. |
| WebGL/WebGPU/OffscreenCanvas at launch | Adds GPU/worker ownership, capability and recovery paths for a low-resolution software frame without measured need. | Canvas 2D first; profile and measure the real browser route before changing. |
| Wasm threads or shared memory | Requires cross-origin isolation headers and affects embedding/deployment. No parallel core use is needed for one serialized instance. | Main-thread frame calls, separate browser audio graph, no shared memory. |
| Core calls from AudioWorklet or per-pixel JS/Wasm calls | Audio worklet is a real-time thread; fine-grained FFI magnifies ownership and timing overhead. | Call `lf_advance` once per due frame from the host scheduler and transfer/convert whole bounded buffers. |
| Automatic autoplay or implicit audio resume | Browsers can keep a context suspended and users should control audible output. | Explicit Start/Resume button and visible muted/paused state. |
| Trusting file extension/MIME or reading first, checking size later | Picker metadata is not content validation; reading first can waste memory on an over-limit file. | Check `File.size` before read, enforce profile max again at the C API, let `lf_load` validate. |
| Uploading ROMs or persisting them with saves | Expands privacy/security scope and is unnecessary for a local host proof. | Process the user-selected file locally and release it after successful load. |
| Snapshot UI, remote saves, accounts, or sync | Not required to prove browser core hosting; each creates distinct identity, security, and durability obligations. | Defer; if batteries are required, use a separate exact IndexedDB save acceptance with honest best-effort semantics. |
| Supporting multiple cores/browser families in the first row | Obscures the actual proof and multiplies unresolved profile/runtime behavior. | One exact core/profile, one pinned browser, one named operating-system/browser build. |

## Measurable MVP Acceptance

These are recommendations for the next milestone’s acceptance contract, not evidence already achieved.

1. Configure and build a pinned Emscripten target; install its package; compile a separate C consumer using only the installed package; stage that consumer and page away from the source tree. Bind the report to source revision, toolchain version, package/core/profile identity, JS/Wasm digests, browser version, fixture hash, and test result.
2. Run the delivered page in the pinned Chromium browser through a local HTTP server with correct Wasm response headers. The browser itself must instantiate and call the module. A Wasm compile, Node execution, native browser mock, or screenshots of a mock do not pass this criterion.
3. On the real profile, query and match `muhtari-ntsc-v2` plus the explicit `muhtari-ntsc-battery-diagnostic` selector. Reject a changed core/API/profile identity before loading.
4. Load the exact project-generated 16,512-byte fixture selected through a browser file picker. Refuse empty, malformed/truncated, and `max_content_bytes + 1` content without advancing a guest frame; accept the fixture and allow a valid retry. Do not make any external request containing the file or filename.
5. Send down/up for every supported logical input through real browser keyboard events. Confirm fixture frame/video results for each selected button, and confirm zero sampled buttons after blur/hidden/stop.
6. For every successful call, require exactly one requested/actual frame, zero overshoot, correct profile timing units, valid INDEX8 frame extent and 320×242 dimensions, valid S16 mono 48 kHz audio metadata, and produced audio no greater than the reported profile maximum. Compare expected frame, video, and PCM literals to the independent static fixture oracle.
7. Run at least 300 visible guest frames. At 60 Hz presentation this gives an approximately five-second bounded soak. Report actual frame count and elapsed browser time; do not impose a performance threshold before measuring target variation. There must be no overlapping `lf_*` calls or queue growth beyond the configured bound.
8. Hide the page by activating another browser tab. While hidden, guest frames and sampled input remain unchanged/cleared. Return to the page; it resumes with no catch-up burst and audio remains paused until `AudioContext.state` is running after the user path. Exercise a programmatic suspend/resume and `pagehide`/`pageshow.persisted` path; label OS-level audio interruption and hardware-device behavior unverified unless actually exercised.
9. Explicit Stop cancels pending rAF work, stops/disconnects audio sources, destroys the one instance once, and frees output buffers. After completion, deliberately deliver a stale scheduler callback in a test control and require no new input/advance/destroy.
10. The default first proof writes no browser save or snapshot data. Report that selected profile battery media is session-only. If product acceptance later decides that a save must survive reload, add that as a separate requirement rather than claiming native durability from IndexedDB transaction completion.

## Dependencies

| Dependency | Use | Recommendation |
|---|---|---|
| Emscripten SDK | Compile existing CMake SDK/core and browser consumer to Wasm. | Build-time toolchain only; pin version and record it with the artifact. Do not ship compiler/runtime infrastructure as an app dependency. |
| Plain HTML/JavaScript | Browser services and small host UI. | No framework; use the browser APIs directly. |
| Playwright Test | Launch and automate the delivered page in a real browser, including local server, keyboard, tab visibility, browser state, and artifact checks. | Add only as a pinned development dependency because the repository currently has no browser/Wasm consumer or browser harness. Pin its bundled Chromium together and record exact versions. No Playwright code ships in the host. |
| Canvas 2D / Web Audio APIs | Presentation and PCM output. | Native browser APIs; no UI, rendering, or audio wrapper library. |

## Unknowns and Phase Research Flags

- **High priority:** Whether the current CMake export/install path and Muhtari static dependency can produce a relocatable Emscripten consumer without platform-only assumptions or source-tree leakage. Research/build this on the selected toolchain; repository inspection cannot establish it.
- **High priority:** Which stable Emscripten version and linker settings work for this exact core/profile. Pin from an actual build and browser run; current Emscripten documentation describes `emcmake` but does not prove this project’s target compatibility.
- **High priority:** Whether the generated v1.8 fixture/oracle is cleanly reusable by the browser consumer and what supported color palette source belongs to the v0.11.1 profile. Preserve license provenance for palette code and verify the rendered canvas result in the browser.
- **Medium priority:** Browser sample rate/device output, audio queue lead, and rAF jitter vary by target; verify a pinned Chromium browser first and make no device-latency claim from a headless test.
- **Medium priority:** Actual background-tab and `AudioContext` interruption behavior can vary with operating system and browser lifecycle. Browser simulation can cover hidden/resume and programmatic suspend, but not all OS focus/audio-route changes.
- **Decision if product scope changes:** Whether browser users need battery media to survive reload in the first supported consumer. The current recommendation defers saves and snapshots, so v1.9 acceptance should say that plainly. If save is required, test exact identity-bound IndexedDB commit/readback and quota/error behavior; do not fold snapshots into that requirement.
- **Not established:** Browser accessibility/usability, mobile touchscreen behavior, gamepad behavior, Safari/Firefox support, performance thresholds, stable WebAssembly ABI, package publication, or browser storage durability.

## Sources

### Primary browser specifications and platform documentation

- [WHATWG HTML: animation frames](https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html#animation-frames) and [page visibility](https://html.spec.whatwg.org/multipage/interaction.html#page-visibility) — current 2026-11-09 HTML Living Standard.
- [WHATWG HTML: Canvas 2D and pixel manipulation](https://html.spec.whatwg.org/multipage/canvas.html#pixel-manipulation) — `ImageData`, `putImageData`, and OffscreenCanvas definitions.
- [WHATWG HTML: file upload input](https://html.spec.whatwg.org/multipage/input.html) and [W3C File API](https://w3c.github.io/FileAPI/) — user-selected files, byte reads, and the picker’s `accept` hint.
- [W3C Web Audio API 1.1](https://www.w3.org/TR/webaudio-1.1/) — 2026-09-22 Working Draft covering AudioContext start/state and AudioWorklet; [Chrome autoplay policy](https://developer.chrome.com/blog/autoplay) documents the browser-specific user-gesture path.
- [W3C Gamepad API](https://www.w3.org/TR/gamepad/) — 2025-07-10 Working Draft; gamepad exposure and interaction details remain a separate platform feature.
- [WHATWG Storage Standard](https://storage.spec.whatwg.org/) and [MDN browser storage quota and eviction documentation](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria) — quota estimates, best-effort/persistent mode, and browser eviction behavior.
- [WebAssembly JavaScript API](https://www.w3.org/TR/wasm-js-api-2/) and [Emscripten CMake project documentation](https://emscripten.org/docs/compiling/Building-Projects.html) — browser module/JS boundary and `emcmake` route.
- [Playwright browser versions](https://playwright.dev/docs/browsers) and [local web server configuration](https://playwright.dev/docs/test-webserver) — browser binary versions are tied to the selected Playwright package and can run a local application for browser tests.

### Repository evidence

- [Project scope and current external gate](../../../../PROJECT.md)
- [v1.8 machine-state result](../../../machine-state/MILESTONES.md)
- [v1.8 exact API 8 browser-relevant evidence](../../../machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/evidence/local-macos-arm64.md)
- [API 8 profile details](../../../../../docs/muhtari-profile.md)
- [Public C API and ownership rules](../../../../../include/libfuturo/libfuturo.h)
- [Native host input, scheduling, audio and display seams](../../../../../tests/installed-macos-host/LFHostSession.m), [input state](../../../../../tests/installed-macos-host/LFInputState.m), [audio output](../../../../../tests/installed-macos-host/LFAudioOutput.m), [display conversion and palette notices](../../../../../tests/installed-macos-host/LFDisplayAdapter.m)
- [API 8 static fixture oracle and negative controls](../../../../../tests/installed-consumer/muhtari_snapshot_oracle.h)

**Research-store confidence:** Web platform digests were classified MEDIUM through the project confidence seam; local profile and acceptance evidence is HIGH, while Emscripten/browser build feasibility remains UNKNOWN until a real browser consumer runs.
