# Phase 1: Muhtari Emscripten Package and Consumer — Research

**Researched:** 2026-11-09

**Scope:** Phase-local synthesis of the committed v1.9 browser-host research and current LibFuturo package/build patterns. No build or browser route has been run yet.
**Confidence:** Medium; package patterns and accepted identity are inspected, while the Emscripten build and browser delivery seam remain unproven.

## Summary

Phase 1 must make the selected real API 8 core build into a distinct Emscripten package, install and relocate that package, and launch a separate public C consumer's final JavaScript/WebAssembly in one exactly pinned Chromium build. The existing v1.8 native API 8 qualification is not evidence that the adapter compiles to Wasm. Make that compile the first executable feasibility gate.

Keep one LibFuturo implementation and add an explicit opt-in Muhtari-only CMake path. Reuse the exact Muhtari probe, public C contract, source, generated fixture and frozen oracle. Give the browser package its own target/config identity so it does not inherit native validation that requires Nesturbator. Preserve the default native/API 7 route and its checks.

Use the accepted digest-pinned official Emscripten image and select one official Chrome for Testing build by exact version and verified checksum. A small Node runner using built-in `fetch` and `WebSocket` can control Chromium over CDP; avoid browser-driver dependencies unless measured flakiness or maintenance cost later justifies one. Compile a separate consumer against relocated installed artifacts, serve those exact outputs over loopback HTTP, and check profile/build identity and mismatch refusal in the browser before content load.

**Primary recommendation:** prove the exact core/adapter compile first, then deliver the isolated installed package and real Chromium consumer in one identity-bound route; stop this route only for a concrete upstream/API/identity decision and keep independent LibFuturo work moving.

## Architectural Responsibility Map

| Capability | Primary tier | Secondary tier | Rationale |
|---|---|---|---|
| Emscripten build and package export | Native build/package | — | CMake, adapter, static archive and package identity remain LibFuturo-owned. |
| Relocated public consumer and browser launch | Browser/client | Native build/package | The standalone consumer links the public C API to JS/Wasm; Chromium validates the actual delivered artifacts. |
| Reproducible proof and evidence | Build/CI tooling | Browser/client | Local scripts and pinned tools bind results to exact package, fixture, compiler and browser artifacts. |

## Standard Stack and Existing Patterns

- Emscripten SDK image: `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`, recording the resolved platform and actual compiler/link settings.
- C17, CMake toolchain flow via `emcmake`; final consumer link must emit JS and Wasm, not merely an archive.
- Exact released Muhtari v0.11.1 source revision `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8, profile `muhtari-ntsc-v2`, explicit configuration `muhtari-ntsc-battery-diagnostic`.
- Official Chrome for Testing selected at implementation time by exact version and verified checksum; Node's built-in `fetch`/`WebSocket` for direct CDP; no shipped browser dependencies.
- Existing package/verification patterns: `cmake/MuhtariProbe.cmake`, `tests/installed-consumer/`, `scripts/check-muhtari-api8.sh`, and `scripts/check.sh`. Adapt their provenance, relocation, consumer-boundary and evidence conventions rather than cloning the core or introducing a parallel API.

## Recommended Build and Verification Shape

1. Configure the opt-in web target before the unconditional native Nesturbator probe; its dependency graph must not fetch, build, instrument, dispatch to, or link Nesturbator.
2. First compile the exact Muhtari source and `src/muhtari_adapter.c` with the selected Emscripten toolchain. Inspect any concrete diagnostics involving POSIX/time calls or atomics. Make a narrow LibFuturo-owned portability adjustment only if native behavior and public identity semantics stay intact.
3. Install a distinct browser package target and config. Build a separate C consumer from a relocated install while the checkout, build tree and original staging prefix are unavailable. The consumer must use only public `lf_*` declarations and report the exact expected profile/build identity.
4. Exercise mismatch refusal before content loading. Serve the moved JS/Wasm artifacts over loopback HTTP and run them in the pinned Chromium binary using a temporary isolated profile. Record SDK image/platform, Chrome version/checksum/platform, source/core/profile/configuration, fixture digest, package identity, and JS/Wasm digests.
5. Keep the native default/API 7 checks as regression coverage. Do not claim browser support from compiler output, a Node-only run, or a synthetic core.

## Pitfalls and Boundaries

- A compiled archive is not a browser consumer. The final public C consumer must produce JS/Wasm and the actual browser must fetch and execute those relocated files over HTTP.
- A successful Emscripten compile does not establish that identity generation behaves correctly. Do not weaken, replace, or omit snapshot identity to make the compile pass; stop only the dependent route if diagnostics require upstream, profile, API, or ABI policy changes.
- Package config/export code must not accidentally pull native-only Nesturbator requirements into the browser package. Validate from a separate relocated consumer, not only from the source tree.
- The existing system Chrome/driver environment is not the qualification runtime. Pin the exact official browser build and run server and browser in the same container/network namespace.
- Keep browser battery media session-only; persistence, snapshots, complete host controls/audio/video/lifecycle, cross-browser claims and physical-audio claims belong outside this phase.
- No Chromium version, image platform result, Emscripten compile, browser output, or timing is established yet. Choose and record the browser pin during implementation; do not state that the route is already qualified.

## Validation Architecture

- **Existing infrastructure:** CMake/CTest and shell verification scripts; API 8 installed-consumer and native default/API 7 checks are existing regression routes. Browser build, relocation and CDP harness do not yet exist.
- **Tool boundary:** run the Emscripten configure/build/consumer route in the exact digest-pinned SDK image. Use a pinned Chrome for Testing binary and Node built-ins for browser control. Keep all such tools outside the shipped library.
- **Quick feedback:** the phase should provide a focused command for configuring/building the exact web target and relocated consumer, then running its targeted CTest cases. Add this command as part of the implementation; it does not exist yet.
- **Full phase acceptance:** the phase command must build from clean outputs, install and relocate the package, link final JS/Wasm, serve moved artifacts over loopback HTTP, run the expected identity case and mismatch-before-content negative control in pinned Chromium, verify artifact identities, and run the existing native regression route required by the plan.
- **Automated coverage:** use CMake/CTest for build/package/consumer behavior and a real browser CDP route for page load, identity and mismatch behavior. Phase 1 does not require human-only UAT; do not use screenshot similarity as an identity oracle.
- **CI placement:** do not add a partial browser job in this phase. Phase 3 owns the canonical command and recurring required Linux CI row. Phase 1's local route should be reusable by that later command without duplicating setup.
- **Known unverified facts:** exact Emscripten compatibility, exported target relocation, browser server MIME handling, browser launch viability, direct-CDP stability and measured setup/critical-path time. Resolve them with the route itself rather than speculative dependency, cache or workflow additions.

## Sources

- Phase decisions and exact acceptance boundary: `01-CONTEXT.md`.
- Accepted milestone and package/browser architecture: `.planning/workstreams/browser-host/ROADMAP.md` and `.planning/workstreams/browser-host/research/v1.9-browser/ARCHITECTURE.md`.
- Toolchain and browser pin strategy: `.planning/workstreams/browser-host/research/v1.9-browser/STACK.md`.
- Fixture, oracle and consumer boundaries: `.planning/workstreams/browser-host/research/v1.9-browser/FEATURES.md`.
- Failure classes and controls: `.planning/workstreams/browser-host/research/v1.9-browser/PITFALLS.md`.
- Current implementation patterns: `CMakeLists.txt`, `cmake/MuhtariProbe.cmake`, `cmake/libfuturoConfig.cmake.in`, `src/muhtari_adapter.c`, `src/synthetic.c`, and `tests/installed-consumer/`.

---

*Phase: 01-muhtari-emscripten-package-and-consumer*
*Research completed: 2026-11-09*
*Ready for planning: yes*
