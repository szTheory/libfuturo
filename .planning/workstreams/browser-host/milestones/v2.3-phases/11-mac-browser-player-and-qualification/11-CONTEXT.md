# Phase 11: Mac Browser Player and Qualification - Context

**Gathered:** 2026-11-21
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver a small, static, local-first API 7 Atari 7800 player that a Mac user can run in visible pinned Chrome. Build it on the Phase 10 installed public WebAssembly package, let the user select one local `.a78` for an in-memory session, and qualify the actual playback, controls, lifecycle, audio-state, accessibility, and narrow-layout behavior on native macOS arm64. Keep the existing Linux/amd64 API 8 eight-scenario regression as a separate evidence row.

This phase does not add PAL or save persistence, publish or release the player, broaden browser/platform claims, or revisit the stopped Firefox/API 8 fallback decisions.

</domain>

<decisions>
## Implementation Decisions

### Player surface and content
- Place the product page and built assets outside `tests/`; keep browser oracles, failure injection, test globals, and automation-only result elements in the harness.
- Use plain HTML, CSS, Canvas 2D, browser File and Web Audio APIs, the small C bridge, and Node built-ins. Add no UI framework, bundler, storage wrapper, or server dependency without concrete evidence of lower total cost.
- Provide one labeled local `.a78` picker with a clear invalid-file refusal and retry path. Read bytes only after selection, hold them for the active session, and never upload or persist bytes, file name, or path.
- Show the standard API 7 NTSC controls: directions, Button 1, Button 2, Reset, and Select. Do not expose saves, snapshots, PAL, or API 8 diagnostic controls.
- Use a compact, readable player layout with a clear playfield and grouped controls. Keep artwork and copy original and avoid bundled commercial content or unsupported compatibility promises.

### Runtime lifecycle and feedback
- Make module/Wasm readiness asynchronous and enable playback only when initialization and content selection both succeed.
- Start or resume audio from an explicit user gesture. Report the actual Web Audio context state and communicate blocked or interrupted audio without claiming physical audibility.
- Give one component ownership of the session and invalidate stale work before stop or replacement. Pause, hidden-page, stop, teardown, and reopen must clear held input and retire pending animation/audio work.
- Capture game keys only while the running playfield is focused; preserve browser/form shortcuts and a keyboard route out. Clear held keys on blur, hide, pause, stop, and teardown.

### Accessibility and layout
- Use native labeled controls, a polite live status region, visible focus, and a focusable playfield. Do not trap keyboard focus or claim full WCAG conformance or screen-reader access to arbitrary game imagery.
- Keep controls reachable and usable at 320 CSS pixels and 200% zoom.

### Qualification and evidence
- Qualify the actual installed public-consumer route in visible pinned Chrome for Testing on native macOS arm64 with a temporary profile and generated lawful fixture.
- Serve only built player assets from a stable loopback HTTP origin with `application/wasm` for Wasm. Do not use `file://`, expose the repository root, or add an upload endpoint.
- Bind source, API/core/profile/configuration, package, fixture/oracle, consumer and served bytes, browser/OS, origin/MIME, and each result. Keep local macOS evidence distinct from the separate Linux API 8 regression and hosted status.
- Keep Firefox v2.2 at exactly one attempt and zero retries. Do not substitute the materially weaker API 8 one-button diagnostic promise.

### the agent's Discretion
- Choose the smallest module and DOM structure that gives the browser lifecycle one owner and keeps product code independent from test instrumentation.
- Choose visual details, exact status copy, helper boundaries, and implementation-level timing/error details when they preserve the accepted product contract and can be verified locally.
- Prefer a small local helper over a dependency when it reduces total maintenance and security cost.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/muhtari_adapter.c` and `examples/muhtari/main.c` show the public C API and profile/instance lifecycle; the example is a console consumer, not a browser page.
- `tests/installed-consumer/api7-web-consumer/` and its consumer source provide the installed API 7 identity, fixture, and guest-oracle contract. Treat it as test evidence, not product UI.
- `tests/browser/cdp.mjs` and `tests/browser/qualification.mjs` provide the existing Node/CDP harness and API 8 qualification/report patterns. Keep their test-only controls out of shipped assets.

### Established Patterns
- CMake builds and installs the public Web package; the Phase 10 canonical route builds API 7 once before the separate API 8 route.
- Browser tests use Node built-ins and explicit report/identity validation. There is no existing product browser-player UI or frontend framework to extend.

### Integration Points
- Add a product/example asset target under an example path separate from `tests/`, linked to the installed API 7 package rather than private adapter internals.
- Extend the existing browser package/player scripts and current workflow contracts only where needed to build, serve, inspect, or qualify the actual player; preserve the existing one-job API 7/API 8 Linux route.
- Add the native macOS visible Chrome qualification as an explicit local route with temporary-profile cleanup and generated-fixture provenance.

</code_context>

<specifics>
## Specific Ideas

Use the same API 7 profile/configuration as the native macOS A78 player. The primary user journey is: build the public consumer, start a loopback server, open visible pinned Chrome, choose a local `.a78`, wait for Wasm readiness, use explicit Start/Resume audio gestures, play with standard controls, and verify safe pause/hide/stop/reopen cleanup.

</specifics>

<deferred>
## Deferred Ideas

Firefox retry or API 8 diagnostic substitution; Safari, Windows, mobile, or broad browser/platform matrices; PAL in the player; battery saves, snapshots, PWA/storage, upload, public deployment, hardware, physical-audio guarantees, commercial-title promises, crash isolation, publication, tags, and releases.

</deferred>
