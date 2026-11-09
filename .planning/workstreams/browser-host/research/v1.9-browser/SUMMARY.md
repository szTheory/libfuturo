# Browser Host Research Summary

**Project:** libfuturo — v1.9 browser-host candidate  
**Domain:** One-profile WebAssembly browser host for the LibFuturo C API  
**Researched:** 2026-11-09  
**Confidence:** MEDIUM

## Decision Reconciliation (2026-11-09)

The initial synthesis recommended pinned Playwright, but the accepted v1.9 roadmap selects a smaller test harness: Node's built-in `fetch` and `WebSocket` using Chrome DevTools Protocol, with one pinned Chrome for Testing build. Do not add Playwright or ChromeDriver for the initial route. Reconsider a test-only browser dependency only if Phase 2 produces concrete flakiness or maintenance cost that outweighs the added dependency surface. This preserves the maintainer's preference for a flat dependency tree while keeping real-browser evidence mandatory.

## Executive Summary

This milestone should prove one real LibFuturo consumer running in a named Chromium build, using the already-qualified Muhtari v0.11.1 API 8 profile. Build a distinct, opt-in Muhtari-only Emscripten package and a separate C consumer; keep the browser page thin, with a small C bridge owning public `lf_*` calls and JavaScript owning file selection, keyboard input, pacing, Canvas 2D, Web Audio, and page lifecycle. Use a pinned Emscripten SDK image and bind the report to the installed package, source/core/profile, fixture, generated JS/Wasm, browser, and test result.

The decisive risk is feasibility: the project has no Wasm/browser route yet, and the Muhtari adapter uses platform APIs that have not been compiled with Emscripten. A successful Wasm build alone is not browser qualification. First prove the adapter and isolated package build; then exercise the installed consumer in a real browser over HTTP. Keep saves and snapshots out of this proof, activate audio only through a user action, and do not generalize a single Chromium result into broad browser support. This candidate does not satisfy or change the separate v1.3 Nesturbator gate.

## Key Findings

### Recommended Stack

Use the official `emscripten/emsdk:7.0.0` image pinned to index digest `sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`; record the resolved platform. It supplies a consistent C17/CMake build boundary for local Docker and Linux CI, while the current project CMake minimum (3.25) and C17 setting appear compatible in principle. A final `emcc` application link must produce the JavaScript and Wasm artifacts; a static archive alone is insufficient. The image is large and unpulled, so setup time and warm-cache cost are unknown. Keep the existing macOS native job separate.

**Core technologies:**

- **Emscripten SDK 7.0.0, digest-pinned:** compile the C SDK, exact Muhtari source, and final browser consumer with one recorded toolchain.
- **Plain HTML and JavaScript plus a small C bridge:** keep browser services in the host and public C record layouts behind a C boundary; no framework or shipped browser dependency.
- **Node built-in `fetch`/`WebSocket` with direct CDP and one pinned Chrome for Testing build:** no browser-driver package is needed for the initial launch, identity, and result checks. Keep the small protocol client test-only; add a maintained dependency only if measured complexity or flakiness justifies it.
- **Canvas 2D and Web Audio:** convert the selected 320×242 INDEX8 frame into reusable RGBA `ImageData`; schedule bounded 48 kHz mono PCM after an explicit Start/Resume gesture.

Detailed evidence and alternatives are in [STACK.md](STACK.md).

### Expected Features

**Must have (table stakes):**

- Build and relocate a real installed Wasm package, then compile a separate C consumer using only that package.
- Gate on exact `muhtari-ntsc-v2` API 8 identity, explicit `muhtari-ntsc-battery-diagnostic` configuration, output metadata, bounds, and per-call progress.
- Load only a user-selected local A78 file; reject over-limit size before reading/copying, let the core validate content, and keep bytes and filename out of requests, URLs, persistence, and logs.
- Map keyboard input explicitly and clear held buttons on blur, hidden-page transition, stop, and pagehide.
- Pace one bounded `lf_advance` unit from profile cadence; pause while hidden or audio is unavailable and resume without wall-time catch-up.
- Present indexed video with Canvas 2D and route PCM through an explicitly activated, bounded Web Audio queue.
- Verify stop, interruption, and restore-from-back-forward-cache behavior; report only the exact browser, OS, profile, fixture, toolchain, and artifact row actually exercised.
- Compare fixture input, frame, video, and PCM behavior against frozen independent literals, including relevant negative controls.

**Should have (differentiators):**

- One canonical local/CI route that serves the actual generated JS/Wasm over localhost, tests real browser interactions, and binds outputs and test results to artifact hashes.
- A bounded visible-frame soak plus hidden/resume and audio suspend/resume coverage, with no performance threshold until measurements justify one.

**Defer (v2+ or separately accepted):**

- IndexedDB saves, machine snapshots, sync, or any claim of reload/crash/power-loss durability. The recommended scope keeps battery media in memory for the session.
- WebGL/WebGPU/OffscreenCanvas, Wasm threads, workers, gamepad/touch input, frameworks, service workers, and multi-core or multi-engine support.

Detailed behavior and acceptance candidates are in [FEATURES.md](FEATURES.md).

### Architecture Approach

Add an explicit opt-in Muhtari-only Emscripten configuration before the mandatory Nesturbator probe. Reuse the dispatcher, Muhtari adapter/probe, and build-identity machinery; conditionally compile Nesturbator dispatch and adapter code out of this target without duplicating the public API or changing the native default. Export a separate package/target identity such as `libfuturo::libfuturo_web`, then link it with a separate browser consumer to produce the final JS/Wasm. The browser-facing page calls a narrow C bridge with flat arguments and bounded buffers; the bridge owns `lf_instance` and public structs, while JavaScript refreshes heap views after possible Wasm memory growth.

**Major components:**

1. **Opt-in web build/package** — Emscripten build, Muhtari-only dependency graph, distinct identity and relocatable exports.
2. **C consumer bridge** — owns the public API session and exposes safe bounded call/results to JavaScript.
3. **Browser host** — owns file picker, keyboard, guest scheduling, canvas conversion, audio graph, and lifecycle.
4. **Qualification harness** — serves the release-shaped artifacts, runs one named browser, checks fixture oracles and failure classes, and emits identity-bound evidence.

The exact source/profile is Muhtari v0.11.1 (`d58f125297c4d63a7a8108112a5eafff6f53a76a`), profile `muhtari-ntsc-v2`, API 8, ABI 1, behavior revision 6, state format 1. Existing v1.8 evidence is native macOS arm64 only; it does not qualify Wasm or a browser. See [ARCHITECTURE.md](ARCHITECTURE.md) and the [profile contract](../../../../../docs/muhtari-profile.md).

### Critical Pitfalls

1. **Adapter/build portability is unproven** — compile the exact adapter early; inspect `<unistd.h>`, `getpid`, time APIs, and atomics before treating upstream core portability as project portability.
2. **A Wasm build is not browser qualification** — serve the exact JS/Wasm artifacts over HTTP with correct Wasm MIME, run public consumer calls in Chromium, and bind results to the generated artifact hashes.
3. **Browser time and audio policies differ from native hosts** — require a user gesture for audio; pause on hidden/suspended states; use profile cadence and bounded steps instead of callback count or catch-up loops.
4. **JS/Wasm boundaries can corrupt ownership or output** — keep public structs in C, use bounded spans, refresh views after memory growth, and verify exact metadata, outputs, and cleanup through the consumer boundary.
5. **Persistence can be overstated** — leave saves/snapshots out; if a later requirement adds IndexedDB, acknowledge only after transaction completion and exact readback, and describe it as browser-local best effort.

See [PITFALLS.md](PITFALLS.md) for controls and additional failure cases.

## Implications for Roadmap

Suggested sequence for the browser-host workstream:

### Phase 1: Emscripten Feasibility and Muhtari Package

**Rationale:** This is the critical path and the highest-uncertainty item. The current build graph mandates Nesturbator, and the selected adapter has not been compiled with Emscripten.  
**Delivers:** A digest-pinned toolchain route; an early opt-in Muhtari-only CMake branch; a distinct relocatable web package; a separate C consumer built only against installed artifacts; and evidence that the native default remains Nesturbator-backed and unchanged.  
**Addresses:** Installed Wasm consumer, exact source/profile/config identity, package isolation, and reproducible build inputs.  
**Avoids:** Duplicate public API/build graph, Nesturbator fetch or symbols in the browser target, false package identity, and mistaking core source portability for adapter compatibility.

### Phase 2: One-Profile Browser Host

**Rationale:** Once the installed package and bridge are real, prove browser-owned behavior through the actual user boundary instead of a mocked or Node-only route.  
**Delivers:** The thin JS host and C bridge; local bounded content selection; keyboard mapping; profile-paced visible/hidden lifecycle; Canvas 2D output; user-activated Web Audio; and explicit stop/release behavior in a named Chromium build.  
**Addresses:** Profile gate, content error/retry cases, input, A/V, lifecycle, browser event-loop behavior, and fixture oracle.  
**Avoids:** Broad browser claims, unbounded catch-up, stale input/audio, ROM upload, and UI/GPU/threading scope without measured need.

### Phase 3: Qualification and Linux CI Route

**Rationale:** Preserve the working proof as a repeatable gate tied to the exact artifacts and browser binary.  
**Delivers:** A canonical local script and pinned Linux build/browser job design, served artifact checks, identity-bound report, required failure/skip handling, a bounded visible-frame soak, and hidden/audio interruption controls. Keep it separate from the existing macOS native job; the machine-state hosted-test authorization does not itself authorize browser-host hosted runs.  
**Addresses:** Artifact drift, installation leakage, browser launch/MIME failures, flaky or missing evidence, and repeatable qualification.  
**Avoids:** Treating retries, skips, stale build outputs, or native/Node runs as a browser pass.

### Phase Ordering Rationale

- Prove the exact adapter/toolchain/package first because failure there invalidates the browser host work built on top.
- Keep package/consumer, browser host, and qualification as successive vertical seams; each depends on real artifacts from the previous seam.
- Retain the native regression and its default dependency graph while adding an opt-in target.
- If the selected product acceptance requires a save to survive reload, add a separate, narrow IndexedDB requirement and failure/readback journey. Do not fold snapshots or native durability claims into this host proof.
- Root project context still lists browser qualification as a longer-horizon outcome and v1.3 as the selected blocked NES milestone. Roadmap creation should make the workstream promotion/priority explicit; this browser work neither clears nor replaces that gate.

### Research Flags

Phases likely needing deeper research or executable prototypes:

- **Phase 1:** Prove Emscripten compilation of the exact adapter, confirm package relocation and CMake export identity, and establish the Linux container/Actions/optional `act` wiring. Documentation cannot settle these project-specific facts.
- **Phase 2:** Prototype browser audio activation/interruption and verify frame/audio behavior in the pinned browser. Standards explain the APIs, but runtime policy and target behavior need execution.
- **Phase 3:** Targeted research only if containerized Playwright launch, Linux runner choice, or CI artifact upload/identity changes the design; otherwise established CI patterns should suffice.

Standard patterns that can use existing documentation without separate research:

- **Phase 2 Canvas and file APIs:** Canvas 2D `ImageData`, local file selection, and HTML visibility APIs are established; verify against the exact profile and bytes.
- **Phase 3 result aggregation:** deterministic identity checks, required-row failure/skip handling, and canonical local/CI script reuse follow existing project verification patterns.

## Confidence Assessment

| Area | Confidence | Notes |
|-------|------------|-------|
| Stack | MEDIUM | Official version/toolchain details are sourced, but the image was not pulled; CMake/emcc versions and adapter build remain unverified. |
| Features | MEDIUM | Strong exact-profile and project-consumer evidence; no browser/Wasm implementation or browser execution exists yet. |
| Architecture | MEDIUM | Current CMake, dispatcher, and Muhtari pin are inspected; Emscripten compilation, exports, and browser runtime are inferred, not proven. |
| Pitfalls | MEDIUM | Standards and vendor docs substantiate behavior classes; browser/version differences require a real named-browser run. |

**Overall confidence:** MEDIUM. The selected scope and architecture are well bounded, but its core build/browser seam is still untested.

### Gaps to Address

- **Emscripten compatibility:** compile the exact Muhtari adapter, including POSIX/time/atomic use; make only the narrow portability change the evidence requires.
- **Package graph:** demonstrate that configuration avoids Nesturbator fetch/targets and that an installed consumer relocates without source/build/staging paths.
- **Browser execution environment:** select and verify a pinned Chrome for Testing binary that launches in the local Docker environment and can be used by Linux CI; the current host browser setup is mismatched and sandbox launch has failed.
- **Automation choice:** the roadmap selects Node's built-in CDP client; verify that direct CDP stays reliable for the required checks before considering any test-only package.
- **Acceptance boundary:** record whether session-only battery media is acceptable. The research recommendation defers persistence; adding reload save changes the requirement and failure model.
- **Roadmap priority:** browser is a long-horizon project outcome while root v1.3 remains selected and externally blocked. Keep milestone/workstream priority and NES gate status distinct.

## Sources

### Primary toolchain and project sources

- [Emscripten SDK release tags](https://github.com/emscripten-core/emsdk/blob/main/emscripten-releases-tags.json), [official image tags/digests](https://hub.docker.com/r/emscripten/emsdk/tags), and [CMake build guidance](https://emscripten.org/docs/compiling/Building-Projects.html).
- [Emscripten JavaScript/C interop and memory guidance](https://emscripten.org/docs/porting/connecting_cpp_and_javascript/Interacting-with-code.html), [CMake relocatable package guidance](https://cmake.org/cmake/help/v3.25/guide/importing-exporting/index.html), and [Playwright browser versioning](https://playwright.dev/docs/browsers).
- [Muhtari v0.11.1](https://github.com/szTheory/muhtari/releases/tag/v0.11.1) and the exact [API 8 source pin](https://github.com/szTheory/muhtari/tree/d58f125297c4d63a7a8108112a5eafff6f53a76a).
- Project evidence: [v1.8 Muhtari profile](../../../../../docs/muhtari-profile.md), [public API](../../../../../include/libfuturo/libfuturo.h), and the v1.8 source/relocated-consumer reports linked from [FEATURES.md](FEATURES.md).

### Primary browser platform sources

- [HTML animation frames](https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html#animation-frames), [Canvas pixel manipulation](https://html.spec.whatwg.org/multipage/canvas.html#pixel-manipulation), [Page Visibility](https://html.spec.whatwg.org/multipage/interaction.html#page-visibility), and [File API](https://w3c.github.io/FileAPI/).
- [Web Audio API 1.1](https://www.w3.org/TR/webaudio-1.1/), [Storage Standard](https://storage.spec.whatwg.org/), [IndexedDB 3.0](https://www.w3.org/TR/IndexedDB/), and [Playwright local web server](https://playwright.dev/docs/test-webserver).

### Research reports synthesized

- [STACK.md](STACK.md) — pinned compiler/build environment and browser runner options.
- [FEATURES.md](FEATURES.md) — profile-bound host behavior, MVP, acceptance and deferrals.
- [ARCHITECTURE.md](ARCHITECTURE.md) — CMake/package seams, dispatcher constraints, and browser boundaries.
- [PITFALLS.md](PITFALLS.md) — browser policy, identity, storage, and verification failure modes.

---
*Research completed: 2026-11-09*  
*Ready for roadmap: yes, with Phase 1 feasibility validation retained as the first gate.*
