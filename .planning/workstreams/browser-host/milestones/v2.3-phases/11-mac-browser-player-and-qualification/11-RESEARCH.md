# Phase 11 Research — Mac Browser Player and Qualification

**Researched:** 2026-11-21  
**Status:** Ready for planning  
**Scope:** The accepted v2.3 API 7 NTSC local player and its visible macOS Chrome qualification. This document does not reopen the API 7 product decision.

## Decision Summary

Build a small product page and host against the Phase 10 installed `libfuturo::web` API 7 package. Use semantic HTML, CSS, Canvas 2D, browser File/Web Audio APIs, and a narrow C bridge. Serve an explicit asset allowlist on loopback HTTP, with `application/wasm` for Wasm. Keep the selected `.a78` bytes only in the current tab's memory. Do not add a framework, dependency, upload endpoint, IndexedDB, save workflow, service worker, or general-purpose file server.

Phase 10 already passed the exact Muhtari v0.10.0/API 7 package, relocation, and public consumer proof. The first decisive Phase 11 checks are therefore cheap source/asset contract tests and the generated fixture in the actual product bridge, followed by one visible pinned Chrome for Testing run on native macOS arm64. Keep the Linux/amd64 API 8 eight-scenario regression as a separate row. Do not run Firefox.

## Current Repository Evidence

- `tests/installed-consumer/api7-web-consumer/` and `scripts/check-browser-api7-consumer.sh` establish the installed API 7 identity and relocated link boundary. The package is Muhtari 0.10.0 at `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`, profile `muhtari-ntsc-v1`, configuration `muhtari-ntsc-joystick-default`, API 7 / behavior 6.
- The selected profile is 320×242 INDEX8, 48 kHz mono S16 audio, maximum 801 audio samples per frame, directions plus two fire buttons, Reset and Select, and a 1,048,704-byte maximum content length. It exposes no battery-media copy/import or snapshot capability.
- The generated fixture is 16,512 bytes with SHA-256 `783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256`; it has independent first-frame and steady-frame video/PCM oracles and guest-visible Reset/Select behavior.
- `tests/web-consumer/consumer.html` and `consumer-host.js` are API 8 test harnesses. Reuse only their narrow patterns for semantic controls, focus, bounded Canvas work, session generations, input release, and explicit audio activation. Do not copy result flags, test globals, counters, failure injection, profile/PAL controls, or storage flows into the player.
- `tests/browser/cdp.mjs` and `scripts/check-browser-package.sh` provide loopback/CDP, explicit static-asset serving, MIME/CSP, temporary profile, pinning, and strict evidence patterns. The current route is Linux/headless and cannot be reused as the macOS visible-browser evidence row.

## Chrome for Testing Pin

The official Chrome for Testing last-known-good feed was checked on 2026-11-21. Stable was `158.0.8127.36`, revision `1727472`, and listed the native `mac-arm64` Chrome archive:

- URL: `https://storage.googleapis.com/chrome-for-testing-public/158.0.8127.36/mac-arm64/chrome-mac-arm64.zip`
- Verified archive size: 200,339,070 bytes
- Verified SHA-256: `b86d3b393def1f87d369b022abff0a51acb015d6fcb79ddfd1c379c9d72fbbe2`

Treat the version, URL, and checksum as fixed route inputs; do not resolve a moving `stable` alias during qualification. The route should verify the archive digest before extraction and record the browser-reported version and host architecture. The current official feed is a primary source for asset availability, not a durable checksum source; the pinned digest is checked against the downloaded archive.

## Implementation Guidance

### Product boundary and data handling

1. Put the page and production host outside `tests/` (the accepted candidate is `examples/web-player/`). Build/link through the installed API 7 package identity, not private adapter symbols.
2. Use a single native file input labeled `Choose local .a78 file`. Check nonempty bytes, the API 7 size limit, extension and load result. Keep the byte array and core session only in memory; never upload, persist, log, or put the selected filename/path into reports. Clear the input and release the session on stop so choosing the same file again works.
3. Keep runtime readiness and content-load readiness as separate state. Do not enable Start until both are true. Refusals leave a useful choose-again path and must not leave a partial live session.
4. Map only supported API 7 controls: arrows, Z/Space for Button 1, X for Button 2, plus named Reset and Select buttons. Only capture game keys while the running Canvas is focused; preserve Tab, Escape, modifiers, and browser shortcuts. Clear held input on blur, hidden page, pause, stop, replacement, and teardown.

### Runtime, rendering, and audio

- Keep one lifecycle owner. Increment/invalidate its generation before releasing a session or audio node; every asynchronous runtime, file-read, animation, and audio completion must check that generation before publishing output.
- Schedule guest frames from the profile cadence with bounded work. Copy profile-bounded video and PCM into application-owned output buffers before returning them to JavaScript. Resize Canvas to preserve 320:242, render nearest-neighbor pixels, and do not infer success from a callback alone; verify the fixture's literal output oracles.
- Create/resume `AudioContext` only from the explicit Start/Resume gesture. Check its actual state after the promise resolves or on `statechange`. Audio interruption must be visible and retryable; video/input may continue when the session contract permits. Claim browser graph activity only, never physical audibility.
- On hide, pause and release inputs; on explicit resume restart from current monotonic time. Stop/teardown must retire scheduled frames, audio sources, event listeners and core resources exactly once. A reopened session must not receive callbacks or held input from the prior generation.

### Serving and automation

- Serve on `127.0.0.1`/`::1` with a fixed route-to-file map; reject path traversal, unknown routes, directory listing, upload methods and non-loopback peers. Return Wasm as `application/wasm`, HTML/JS/CSS with explicit MIME, and restrictive same-origin CSP compatible with the chosen Emscripten loader.
- Use a fresh temporary Chrome profile and the pinned native macOS arm64 Chrome binary in visible mode. The route may use CDP to drive the generated fixture and collect DOM/Canvas/report evidence, but launch must omit headless mode. Browser startup and route cleanup must run in a background process and terminate only processes created by that route.
- Bind source snapshot, installed package identity, fixture/oracle, web assets, browser archive/version, macOS architecture, exact loopback origin/MIME, and each outcome in a strict aggregate. Missing, mismatched, cancelled, or skipped required evidence fails. Keep macOS API 7 and Linux API 8 aggregates distinct.
- Update `scripts/check-browser-host-worktree.sh`'s allowlist and evidence preservation for every new untracked product, test, and script file. That runner snapshots tracked dirty edits plus an explicit allowlist; without this update it would omit the Phase 11 implementation and its reports.

## Cheapest Useful Checks

1. Static HTML/CSS/JS checks for the explicit API 7 tuple, local-only copy, no storage/upload surface, focus and lifecycle hooks, fixed-asset server boundary, and forbidden API 8 test controls.
2. JavaScript syntax and Node built-in route-contract tests; no browser process for these checks.
3. Compile the production C bridge against the Phase 10 relocated API 7 package and compile/run the generated fixture oracle before a visible browser launch.
4. Run the dedicated native macOS arm64 visible Chrome route once on the generated fixture. Inspect exact report, served asset hashes, DOM states, Canvas oracle, controls, refusal/retry, focus/key release, audio state, hide/stop/reopen, and 320 CSS-pixel / 200% layout checks.
5. Run the established Linux/amd64 API 8 eight-scenario canonical route separately after focused fixes. Do not retry the Firefox campaign or infer Firefox support.

## Preserved Gates and Evidence Limits

- The v2.2 Firefox attempt remains consumed. Do not launch, retry, skip, or reinterpret Firefox as part of this phase.
- API 7 feasibility passed in Phase 10; the materially weaker API 8 one-button diagnostic is not a substitute.
- Hosted CI remains pending until the exact tested source can be matched to an authorized remote ref containing the workflow. A dirty-worktree synthetic snapshot is local evidence and does not establish hosted evidence.
- No sibling repository writes/operations, hardware, public website, product release, tag, or publication is in scope. No actual user file or commercial content is required.
- A visible Chrome/Canvas/Web Audio route does not establish physical sound, broad game compatibility, arbitrary-title operation, browser portability, or public hosting.

## Primary Sources

- [Chrome for Testing official last-known-good versions with downloads](https://googlechromelabs.github.io/chrome-for-testing/last-known-good-versions-with-downloads.json) — current channel/version/platform availability.
- [Emscripten: Building to WebAssembly](https://emscripten.org/docs/compiling/WebAssembly.html), [Building Projects](https://emscripten.org/docs/compiling/Building-Projects.html), and [Deploying Pages](https://emscripten.org/docs/compiling/Deploying-Pages.html) — asynchronous runtime, CMake/static libraries, and browser delivery.
- [Chrome autoplay policy](https://developer.chrome.com/blog/autoplay) — explicit user activation for Web Audio.
- [WHATWG HTML file-upload state](https://html.spec.whatwg.org/multipage/input.html#file-upload-state-(type=file)) and [W3C File API](https://www.w3.org/TR/FileAPI/) — user-mediated local file access.
- [W3C WCAG 2.2](https://www.w3.org/TR/WCAG22/) — keyboard operation, focus visibility, and reflow checks used within the scoped ACCESS-01 boundary.
- [Web Audio API specification](https://www.w3.org/TR/webaudio-1.0/) — context lifecycle and graph behavior; not physical output.
- [v2.3 Chrome macOS player research synthesis](../../../research/v2.3-chrome-macos-player/SUMMARY.md), [Phase 11 context](11-CONTEXT.md), [requirements](../../v2.3-REQUIREMENTS.md), and [workflow defaults](../../../../../WORKFLOW.md) — accepted project-specific decisions and evidence limits.
