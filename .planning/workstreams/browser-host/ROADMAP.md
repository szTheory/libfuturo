# Roadmap: libfuturo

## Milestones

- 🚧 **v1.9 Browser Host Real-Core Proof** - Phases 1–3 (planned)

## v1.9 — Browser Host Real-Core Proof

Prove one actual Chromium consumer of the public `lf_*` boundary using released Muhtari v0.11.1/API 8, profile `muhtari-ntsc-v2`, and the generated battery-diagnostic A78 fixture. First establish a distinct, opt-in Muhtari-only Emscripten package and relocated consumer; then prove the minimal browser host; finally preserve that journey in one canonical local command and the same required Linux CI row. These three delivery boundaries fit the shared `standard` granularity without adding a separate setup or polish phase. No browser behavior is qualified yet.

This dedicated workstream resets numbering to Phase 1 by explicit selection. Shared project history remains in the other workstreams; this roadmap neither replaces nor clears the separately blocked v1.3 NES gate.

## Accepted Boundaries

- Use Muhtari v0.11.1 at `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8, ABI 1, behavior revision 6, profile `muhtari-ntsc-v2`, with the explicit `muhtari-ntsc-battery-diagnostic` configuration. Reuse the generated fixture and frozen independent oracle recorded in [research](research/v1.9-browser/FEATURES.md).
- Start with `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`; record the resolved image platform and actual compiler/link settings. Phase 1 selects and pins one exact Chromium build and establishes its working delivery/launch environment. The installed system Chrome sandbox abort is an environment question, not a product verdict.
- Prefer a small test-only Chrome DevTools Protocol client using Node's built-in `WebSocket` and `fetch`. Use a short executable prototype to validate launch, trusted input, visibility and result collection; consider a pinned test-only Playwright dependency only if concrete flakiness or maintenance evidence favors it. Compiler, browser and automation tools stay outside the shipped library.
- Keep one public implementation, a distinct browser package/target identity, and a separate C consumer built only from relocated installed artifacts. Preserve native defaults, the API 7/default-off regression route, and existing API/ABI policy. Do not fetch or link Nesturbator in the browser build.
- The plain HTML/JavaScript host owns bounded local content selection, keyboard input, rational-cadence scheduling, Canvas 2D, Web Audio and lifecycle. A small C bridge owns public records, buffers and serialized `lf_*` calls. Battery media is session-only; browser snapshots and persistent saves are excluded.
- Qualification is limited to the executed Chromium/OS/architecture/profile/fixture row. A Wasm compile, native test, Node run or headless audio graph cannot establish another browser, hardware audibility, broad Wasm portability, stable ABI, software release or publication. Keep existing macOS native CI separate. No sibling-project operations are selected.

## Phases

**Phase Numbering:** Integer phases are planned work; decimal phases are reserved for later insertions. Execution order is 1 → 2 → 3.

- [x] **Phase 1: Muhtari Emscripten Package and Consumer** - A separate integrator can build and relocate the exact Muhtari-only browser package without changing native defaults. (completed 2026-11-09)
- [x] **Phase 2: Real Browser Host** - A user can load local content, control the real core, observe literal video and activated audio, and stop or pause safely in the selected Chromium build. (completed 2026-11-10)
- [ ] **Phase 3: Browser Qualification and Linux CI** - The maintainer can reproduce the exact browser proof locally and in required Linux CI with identity-bound results and honest consumer documentation.

## Phase Details

### Phase 1: Muhtari Emscripten Package and Consumer

**Goal**: A host integrator can build a distinct Muhtari-only Emscripten package, move its installed artifacts, and link a public C consumer whose final JavaScript/WebAssembly starts in the selected Chromium environment, while the existing native route remains intact.
**Depends on**: Nothing (first phase in this workstream; reuses the released API 8 pin and generated fixture established by v1.8)
**Requirements**: BUILD-01, BUILD-02, BUILD-03
**Success Criteria** (what must be TRUE):
  1. An integrator can explicitly select the Emscripten route and obtain only the exact Muhtari API 8 real-core profile, without a Nesturbator fetch, target or linked archive; the existing native default, optional/default-off Muhtari behavior and required native checks still pass.
  2. A separate C consumer can configure and link through the browser package's own exported target after installation and relocation, using public `lf_*` calls and the exact Muhtari pin with checkout, build-tree and original staging paths unavailable.
  3. The consumer produces final JavaScript and WebAssembly with recorded SDK, compiler, target, memory/export and link settings; it accepts the exact profile/build identity and rejects a mismatched identity before content loading.
  4. The moved consumer artifacts load over loopback HTTP in one recorded, exact Chromium build and report the expected public profile identity, establishing a usable browser launch path without claiming the later host journey is qualified.
**Plans**: 2/2 plans complete
- [x] 01-01-PLAN.md
- [x] 01-02-PLAN.md

**Early feasibility and continuation rule:** The first executable check compiles the exact released core and LibFuturo API 8 adapter under the starting SDK pin, including its POSIX/time/atomic identity code. A narrow LibFuturo-owned portability correction can proceed when it preserves native semantics and the public contract. If a concrete diagnostic justifies testing another supported SDK, record the reason and replacement pin before qualification. If the route instead requires an upstream change, a different core/profile, weakened identity/capabilities or an API/ABI policy change, keep Phase 1 incomplete, preserve the diagnostics and native-safe preparation, and bring the concrete choice to the maintainer. Do not start dependent browser phases or substitute a synthetic/Node-only pass for the real browser proof. This blocks only work that depends on Phase 1: keep advancing other valuable project-owned LibFuturo work from the rolling roadmap instead of waiting on this route.

### Phase 2: Real Browser Host

**Goal**: A user can run one bounded local A78 session through the installed public consumer in the selected Chromium build, with responsive keyboard control, profile-correct Canvas video, explicitly activated Web Audio and safe interruption/stop behavior.
**Depends on**: Phase 1
**Requirements**: HOST-01, HOST-02, HOST-03, HOST-04, HOST-05
**Success Criteria** (what must be TRUE):
  1. A user can select a local A78 file; over-limit content is rejected before reading/copying into Wasm memory, empty or malformed/truncated content is refused without guest progress, and a valid retry runs the generated fixture. Content bytes and private filenames stay out of requests, URLs, persistence and evidence logs.
  2. Browser key down/up events drive the supported logical buttons and frozen input expectations. Each due advance requests and completes one profile frame with valid bounds, held input clears on blur/hidden/stop, and profile-rational rAF scheduling performs no hidden-time catch-up or overlapping core calls.
  3. The actual host canvas presents the profile's 320×242 indexed video with the checked output metadata and matches independent frozen frame/pixel expectations; a changed expected pixel or input response is detected.
  4. Audio remains inactive until the user activates Start/Resume, then exact produced PCM/sample counts and real Web Audio graph activity match independent expectations within a bounded queue. Suspension/interruption pauses guest work and discards stale audio before explicit resume; no physical-speaker result is inferred.
  5. Hiding or pagehide pauses scheduled guest/audio work and clears input; a restored page remains paused until explicit resume. Stop cancels pending work, releases audio/buffers and destroys the instance exactly once, and deliberately stale callbacks make no later input, advance or destroy calls.
**Plans**: 3/3 plans complete
**Wave 1**
- [x] 02-01-PLAN.md — Trace local fixture loading and profile-correct Canvas output through the installed consumer

**Wave 2**
- [x] 02-02-PLAN.md — Implement serialized input, rational cadence, trusted audio and interruption handling

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 02-03-PLAN.md — Complete lifecycle-safe teardown and approved accessible host UI
**UI hint**: yes

### Phase 3: Browser Qualification and Linux CI

**Goal**: The maintainer can reproduce and assess the exact browser host page and public-consumer journey from one canonical local command and the same required Linux CI route, with artifact identity, failure visibility and accurate consumer instructions.
**Depends on**: Phase 2
**Requirements**: VERIFY-01, VERIFY-02, DOC-01
**Success Criteria** (what must be TRUE):
  1. From this checkout and declared public inputs, the maintainer can run one canonical browser command that builds, installs, relocates and serves the final JS/Wasm over HTTP, then runs the actual public consumer in the pinned Chromium build. Its report binds source, core, profile/configuration, generated fixture, SDK/platform/link settings, package and JS/Wasm digests, browser/runner identity and required results, including bounded visible-frame and interruption coverage.
  2. A required Linux browser CI job runs that same command and rejects missing, skipped, cancelled, failed, mismatched or unexpectedly retried required results; deliberate aggregation controls demonstrate these refusals. The existing macOS native gate remains separate and required as before. Recorded setup/build/browser timings and available queue time distinguish observed costs before any CI optimization is proposed.
  3. Consumer and profile documentation let an integrator reproduce the exact qualified route and understand its scope: session-only battery media, no browser snapshot/persistent-save path, one named Chromium target, Web Audio graph evidence without hardware-audio qualification, and no stable ABI, cross-browser, broad Wasm or release promise.
**Plans**: 5 plans; 4/5 complete

- [x] 03-01-PLAN.md — Run one-build full browser suite and reject malformed aggregate results
- [x] 03-02-PLAN.md — Bind observed provenance, actual link settings and stage timings
- [x] 03-03-PLAN.md — Add separate recurring Linux/native workflows and compatible contract checks
- [x] 03-04-PLAN.md — Publish exact-route browser instructions with documentation drift controls
- [ ] 03-05-PLAN.md — Review and establish clean-source local/hosted evidence with automated UAT
**UI hint**: yes

## Coverage

All 11 v1 requirements are assigned exactly once: three build requirements in Phase 1, five host requirements in Phase 2, and two verification requirements plus documentation in Phase 3. [REQUIREMENTS.md](REQUIREMENTS.md#traceability) owns the per-requirement status. BUILD-01, BUILD-02 and BUILD-03 are complete for the exact local API 8/Chrome for Testing route recorded in Phase 1 verification. Phase 2 plans 02-01 through 02-03 implemented and exercised HOST-01 through HOST-05 through the installed consumer and pinned browser; phase-level verification passed at 9/9 truths and its nine automated UAT rows pass. Phase 3 workflow configuration and documentation checks are implemented; clean-source browser qualification, hosted Linux evidence and final phase acceptance remain pending in Plan 03-05.

## Progress

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Muhtari Emscripten Package and Consumer | 2/2 | Complete    | 2026-11-09 |
| 2. Real Browser Host | 3/3 | Complete    | 2026-11-10 |
| 3. Browser Qualification and Linux CI | 4/5 | In Progress | - |

---
*Created: 2026-11-09 for v1.9 in the browser-host workstream; shared standard granularity and sequential phase convention.*
