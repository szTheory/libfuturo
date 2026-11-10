# Phase 1: Muhtari Emscripten Package and Consumer - Context

**Gathered:** 2026-11-09  
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver an opt-in, Muhtari-only Emscripten package for the exact released Muhtari v0.11.1/API 8 profile, plus a separate public C consumer built from installed and relocated artifacts. The consumer must link final JavaScript/WebAssembly and start in one pinned Chromium build over loopback HTTP, proving the expected profile/build identity and rejecting a mismatched identity before content load.

Keep the existing native default, default-off/API 7 route, and required native checks intact. This phase does not implement the browser player's file picker, keyboard controls, frame pacing, Canvas video, Web Audio, or page lifecycle; those belong to Phase 2. The full canonical local/required Linux CI route belongs to Phase 3.

</domain>

<decisions>
## Implementation Decisions

All four phase-specific areas were selected in `--auto` mode and resolved to the recommended option, following the maintainer's standing instruction to continue with coherent recommendations without acknowledgment loops.

### Build Isolation and Package Graph
- **D-01:** Use an explicit opt-in Emscripten/Muhtari-only route in the existing CMake project. Reuse shared source and package logic; do not maintain a duplicated browser implementation or build graph.
- **D-02:** Keep Nesturbator out of the browser configuration graph entirely: no fetch, target, archive, instrumented library, or dispatcher reference. Guard core-specific adapter dispatch for the selected target while preserving the existing native path and the default-off/API 7 checks.
- **D-03:** Export a distinct browser package target and identity. A separate installed C consumer must configure and link it after relocation with the checkout, build tree, and original staging prefix unavailable.
- **D-04:** Reuse the existing exact-pin Muhtari probe and preserve its source, version, API metadata, clean-tree, license, and notice checks. Do not copy the adapter/core implementation into a second package.

### Adapter Feasibility and Identity
- **D-05:** Make the first executable feasibility check compile the exact Muhtari v0.11.1/API 8 source and current LibFuturo API 8 adapter with the pinned Emscripten SDK. Source inspection is not sufficient evidence.
- **D-06:** If diagnostics require a change, make the smallest LibFuturo-owned platform adaptation that preserves native snapshot identity behavior and the existing public contract. Keep native behavior covered by its current checks.
- **D-07:** Do not weaken, remove, or replace snapshot identity just to obtain a Wasm compile. If the route needs an upstream change, a different core/profile, or a new identity/API policy, preserve the diagnostics and stop this route for that concrete decision; do not claim Phase 1 complete or substitute a Node-only pass.

### Browser Runtime and Automation
- **D-08:** Use one official Chrome for Testing build pinned by exact version and verified artifact checksum. Select the exact release during implementation from official metadata and record the resolved platform; the host-installed Chrome and stale ChromeDriver are not the qualification runtime.
- **D-09:** Use Node's built-in `fetch` and `WebSocket` for the small direct Chrome DevTools Protocol client. Do not add Playwright, ChromeDriver, or another browser automation dependency initially. Reconsider a test-only client only if Phase 2 provides concrete flakiness or maintenance evidence that justifies the dependency.
- **D-10:** Run the local HTTP server and Chromium in the same container/network namespace, use a temporary isolated browser profile, and exercise the moved consumer artifacts. Keep the pinned Emscripten image/platform and Chromium identity in the report.

### Consumer Acceptance Boundary
- **D-11:** Phase 1 acceptance requires the exact real-core package, relocated installed consumer, final JavaScript/WebAssembly link, actual browser page load over HTTP, expected public profile/build identity, and an identity-mismatch refusal before content load. A successful compiler or Node execution alone is insufficient.
- **D-12:** Keep the browser user's full host journey and the one required Linux CI browser job in their assigned later phases. Do not add a partial required CI route before the final canonical browser command exists; make any earlier recurring check part of that canonical route rather than duplicating setup.
- **D-13:** Preserve the exact API 8 profile `muhtari-ntsc-v2`, explicit configuration `muhtari-ntsc-battery-diagnostic`, exact released source pin, and generated fixture/oracle. Browser battery media remains session-only; snapshots and persistent saves are out of scope.

### the agent's Discretion
- Choose target/package names, CMake helper boundaries, compiler flags, export lists, and the exact Chrome for Testing version using existing naming conventions and measured compatibility. Record all output-affecting toolchain/link settings and hashes.
- Add only the smallest bridge, launcher, test seam, or dependency needed to prove the selected public consumer boundary. Retain relevant negative controls; do not create extra evidence machinery without a distinct fault class.
- Use the same canonical commands locally and in CI once Phase 3 owns the completed route. Measure setup and critical-path time before proposing CI optimization.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Accepted phase and product scope
- `.planning/workstreams/browser-host/ROADMAP.md` — accepted v1.9 phase goals, boundaries, toolchain starting pin, and early feasibility rule.
- `.planning/workstreams/browser-host/REQUIREMENTS.md` — BUILD-01 through BUILD-03 and milestone traceability.
- `.planning/PROJECT.md` — accepted architecture, ownership, trust model, dependencies, and product direction.
- `.planning/WORKFLOW.md` — rolling-work authorization, discussion/research defaults, verification policy, and CI/release constraints.
- `.planning/PRODUCT-ROADMAP.md` — immediate/near/mid/long product priorities and separate blocked NES route.

### Browser-host research and evidence
- `.planning/workstreams/browser-host/research/v1.9-browser/SUMMARY.md` — synthesized scope and reconciled browser automation recommendation.
- `.planning/workstreams/browser-host/research/v1.9-browser/ARCHITECTURE.md` — build/package graph, public boundaries, exact core pin, and browser evidence identity.
- `.planning/workstreams/browser-host/research/v1.9-browser/STACK.md` — pinned Emscripten starting environment, Chromium runner, and direct-CDP constraints.
- `.planning/workstreams/browser-host/research/v1.9-browser/FEATURES.md` — fixture/oracle and browser acceptance boundaries.
- `.planning/workstreams/browser-host/research/v1.9-browser/PITFALLS.md` — required negative controls and known browser/build failure modes.

### Current implementation and compatibility record
- `CMakeLists.txt` — current build graph, unconditional native core integration, fingerprints, exported packages, and test routes.
- `cmake/MuhtariProbe.cmake` — exact public Muhtari pin and source metadata/worktree verification.
- `cmake/libfuturoConfig.cmake.in` — current installed package/core identity validation that the browser package must not inherit unchanged if it requires Nesturbator.
- `src/synthetic.c` — public core dispatch and the integration point for excluding Nesturbator from the browser target.
- `src/muhtari_adapter.c` — API 8 adapter, snapshot identity, and POSIX/time calls requiring actual Emscripten compilation.
- `src/libfuturo_internal.h` — internal adapter interface and compile-time feature boundaries.
- `include/libfuturo/libfuturo.h` — shipped public C contract; no public API changes are selected.
- `tests/installed-consumer/CMakeLists.txt` — installed-consumer identity and relocation patterns to adapt.
- `scripts/check-muhtari-api8.sh` — existing exact-pin API 8 consumer route and report conventions.
- `docs/muhtari-profile.md` — selected profile/configuration contract and generated fixture details.
- `.planning/workstreams/machine-state/milestones/v1.8-MILESTONE-AUDIT.md` — limits and evidence of the already-qualified native API 8 route.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `cmake/MuhtariProbe.cmake` fetches and verifies the exact public source revision, version/API metadata, origin, and clean checkout. Reuse it instead of introducing a second pin/acquisition mechanism.
- `src/muhtari_adapter.c`, `src/synthetic.c`, and `src/sha256.c` are the implementation source to compile for the browser package; do not fork them.
- `tests/installed-consumer/` and `cmake/libfuturoConfig.cmake.in` contain the existing installed-package, core-identity, and relocation patterns.
- `scripts/check-muhtari-api8.sh` and the API 8 generated fixture/oracle provide a starting point for exact-source verification and evidence.

### Established Patterns
- The current default build sets C17, Muhtari off, and API revision 7. Its root CMake unconditionally probes and instruments Nesturbator, and `src/synthetic.c` dispatches to the native adapters; simply enabling Muhtari does not create a browser-only graph.
- Installed core packages are exported and checked for colocated archive identity. The current `libfuturo` config requires Nesturbator, so the browser package needs its own config/target identity and relocation checks.
- Build fingerprints bind compiler, target, flags, source revision, and selected core metadata. The browser identity must additionally bind the Emscripten SDK/platform and final JS/Wasm outputs without recording a false Nesturbator identity.

### Integration Points
- Root `CMakeLists.txt`, `cmake/MuhtariProbe.cmake`, package config/export code, and `src/synthetic.c` control whether the target is genuinely Muhtari-only.
- `src/muhtari_adapter.c` contains API 8 identity calls (`getpid`, `clock_gettime`, `timespec_get`, C atomics) that must compile and behave under the selected target without changing the native contract.
- The separate browser C consumer should use only `include/libfuturo/libfuturo.h` and the installed browser target; the actual page loads its final Emscripten-generated JS/Wasm over HTTP.

</code_context>

<specifics>
## Specific Ideas

Keep the browser build and automation dependency surface small. Use plain browser APIs, a small C bridge, and Node's built-in CDP first. A real browser must load the relocated artifacts; compiler-only and Node-only checks do not establish Phase 1's browser startup criterion.

</specifics>

<deferred>
## Deferred Ideas

- Full browser file selection, input, cadence, Canvas video, Web Audio, pause/resume, and stop lifecycle — Phase 2.
- One canonical local plus required Linux CI end-to-end browser route and consumer documentation — Phase 3.
- Persistent browser saves, machine snapshots, multi-browser/mobile support, GPU rendering, workers/threads, and broader Wasm claims — separate scope/evidence.
- Nesturbator browser qualification — remains separate from this Muhtari proof and its external v1.3 release gate.

</deferred>

---

*Phase: 1-Muhtari Emscripten Package and Consumer*  
*Context gathered: 2026-11-09*
