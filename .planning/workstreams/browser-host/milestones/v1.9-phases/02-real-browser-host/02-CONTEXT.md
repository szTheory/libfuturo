# Phase 2: Real Browser Host - Context

**Gathered:** 2026-11-09
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver one bounded local Atari 7800 session through the installed public LibFuturo consumer in the exact pinned Chrome for Testing environment established by Phase 1. The host selects and validates a local A78 file, maps the selected Muhtari diagnostic profile's supported keyboard inputs, advances one serialized profile frame at a time, presents the exact profile video through Canvas 2D, routes generated PCM through an explicitly activated Web Audio graph, and safely pauses, resumes, and stops.

Keep this as a single-session plain HTML/JavaScript host with a small C bridge around the public `lf_*` API. Preserve the accepted Muhtari API 8 profile/configuration and generated fixture/oracle. Reject malformed/oversized content without guest progress, keep file bytes and private names local, and do not add persistence. This phase does not qualify another browser, platform, game/core, hardware audio, broad WebAssembly support, full game-content accessibility, stable ABI, or software release. Phase 3 owns the canonical local/required Linux CI route and consumer documentation.

</domain>

<decisions>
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
- Keep the Canvas backing bitmap at the profile's 320×242 dimensions. Convert INDEX8 pixels through the profile palette into reusable sRGB `ImageData`, present with Canvas 2D, and scale proportionally with pixelated CSS rendering. Reuse the existing native-host palette only with its exact source/license notice recorded; do not introduce WebGL, WebGPU, OffscreenCanvas, or a rendering dependency without measured need.
- Validate every advance result's format, bounds, requested/completed work, overshoot, input sample, video extent, and audio metadata before using output.

### Audio, Interruption, and Stop
- Create or resume `AudioContext` only inside the trusted Start/Resume user action. Advance the guest only while the context reports `running`.
- Use bounded 48 kHz mono `AudioBufferSourceNode` chunks from exact public PCM output. Keep at most four frames queued (3,204 samples at the profile maximum); verify the startup and steady sample-count sequence and real non-silent graph activity. This is graph-path evidence, not physical-speaker qualification. Defer AudioWorklet/shared-memory audio unless the pinned route shows a measured scheduling/underrun problem that needs it.
- On audio suspension/interruption, hidden visibility, or pagehide, stop guest scheduling, clear held input, and stop/disconnect stale scheduled sources. Restored pages stay paused until explicit user Resume; do not auto-resume on `visibilitychange`/`pageshow`.
- Stop first invalidates the session generation and cancels pending callbacks, then releases audio sources/buffers and calls public `lf_destroy` exactly once. A captured stale callback after Stop must make no later public call.

### Automated Verification
- Extend the existing dependency-free Node/CDP route and pinned Chrome for Testing browser; no Playwright, WebDriver, UI framework, or new shipped dependency is selected.
- Exercise the actual installed/moved JS/Wasm consumer in a fresh browser profile over loopback. Automate file input through CDP, trusted Start/Resume clicks, keyboard events, actual Canvas readback, and real browser visibility/history behavior. Synthetic lifecycle event dispatch alone is not lifecycle evidence.
- Cover exact profile metadata before content reads; oversized input with zero read/copy/load calls; empty and malformed/truncated rejection without progress; and successful valid retry. Cover all five supported control bits, releases/repeats/combined input, focus/visibility clearing, rational progress, and no hidden-time catch-up or overlapping calls.
- Compare raw indexed output and the actual 320×242 Canvas pixels against the independent fixture oracle; a deliberately changed expected pixel must fail. Compare exact startup/steady PCM counts and values, AudioBuffer rate/channel/length, and graph activity; a changed sample expectation must fail.
- Use the pinned browser's `Browser.getWindowForTarget` and `Browser.setWindowBounds` minimize/normal transition to prove page-observed hidden/visible states; verify guest work stops while hidden and remains paused after visibility returns until explicit Resume. Switching CDP targets alone leaves this page visible and is not lifecycle evidence. Exercise same-origin back/forward and require `pageshow.persisted === true` before claiming BFCache restoration; the pinned delegate may report BFCache unavailable, which does not block visibility lifecycle coverage. Stop twice, invoke a captured stale scheduler callback, and assert exactly one destroy and no later calls.
- Capture requests and sanitized outputs. Fail on non-loopback or unexpected requests, persistence writes, or any canary file name/bytes escaping into a URL, console/evidence output, or storage. Keep all required cases agent-run; no user-run UAT is planned.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- Phase 1's `tests/web-consumer/consumer.c`, `consumer.html`, and `tests/browser/cdp.mjs` provide the relocated public consumer, page shell, pinned browser identity, loopback server, and direct Node/CDP foundation.
- `docs/muhtari-profile.md`, `docs/muhtari-session-fixture.md`, and the installed-consumer Muhtari oracle/tests define the exact profile limit, input bits, rational cadence, INDEX8 output, 48 kHz mono PCM, and independent fixture expectations.
- `tests/installed-macos-host/LFInputState.m` and `docs/native-macos-host.md` establish the existing Port 0 mapping of arrows plus Space and clear-on-focus-loss behavior.
- `scripts/check-browser-package.sh` and the Phase 1 ignored `build/` reports bind the Emscripten image/platform, browser archive/version, package, and final artifact digests.

### Established Patterns
- C bridge owns public records and bounded output spans; the host serializes one `lf_instance` and copies validated output before using it.
- The browser route uses the digest-pinned Emscripten SDK and official Chrome for Testing headless shell 157.0.8103.50 in the same Linux/amd64 container/network namespace, with a verified archive hash and bounded official Ubuntu runtime packages.
- Existing tests use generated licensed fixtures and independent literals, fail-closed required results, no retries that hide a first-run error, and sanitized identity-bound evidence.
- Native browser-like host work uses one logical input map and explicit focus/lifecycle cleanup. It does not establish browser audio, Canvas, or page lifecycle behavior.

### Integration Points
- Extend the installed C consumer/bridge and browser shell/Node runner while keeping all Wasm calls behind public `lf_*` functions.
- Extend the Phase 1 package check (or its scoped successor) for browser-host scenarios; Phase 3 will own the one canonical full local command and matching Linux CI job.
- Keep implementation and user instructions aligned with `docs/muhtari-profile.md`, generated fixture/oracle records, `include/libfuturo/libfuturo.h`, and the Phase 1 verification report.

</code_context>

<specifics>
## Specific Ideas

Use the existing minimal native host's control mapping and plain controls as the starting convention. Put controls and status before the playfield in document order, show visible focus, and keep the session state understandable without a screenshot or audio device. No branded theme or visual reference was selected; favor a compact, high-contrast utility layout with no framework.

Use current primary sources when planning implementation: the WHATWG HTML Living Standard for Canvas, animation frames, page visibility, file inputs, and focus; the W3C File API for `Blob.size` and byte-reading methods; WCAG 2.2 status-message guidance; and the Web Audio API 1.1 Working Draft plus Chrome's autoplay policy. The W3C Page Visibility Level 2 document linked by earlier research is retired and must not be cited as current guidance. Pin behavior claims to the selected Chrome route.

References:
- [HTML Standard: user interaction, page visibility, and focus](https://html.spec.whatwg.org/multipage/interaction.html)
- [HTML Standard: Canvas pixel manipulation](https://html.spec.whatwg.org/multipage/canvas.html#pixel-manipulation)
- [HTML Standard: animation frames](https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html#animation-frames)
- [W3C File API](https://www.w3.org/TR/FileAPI/)
- [WCAG 2.2: status messages](https://www.w3.org/WAI/WCAG22/Understanding/status-messages.html)
- [Web Audio API 1.1](https://www.w3.org/TR/webaudio-1.1/)
- [Chrome autoplay policy](https://developer.chrome.com/blog/autoplay/)

</specifics>

<deferred>
## Deferred Ideas

- IndexedDB, persistent battery media, browser machine snapshots, cloud sync, or crash/power-loss recovery.
- AudioWorklet, shared memory, workers, OffscreenCanvas, WebGL/WebGPU, and performance optimization without measured need.
- Physical-speaker/audio-device qualification, other browsers/operating systems/devices, mobile, gamepad/touch, broad Wasm portability, and general game compatibility.
- Full accessibility semantics for emulated game contents, localization, full WCAG conformance, UI framework, and product branding.
- Browser host support for Nesturbator or another core; stable public ABI/state format; software release or publication claim.

</deferred>

---

*Phase: 2-Real Browser Host*  
*Context gathered: 2026-11-09*
