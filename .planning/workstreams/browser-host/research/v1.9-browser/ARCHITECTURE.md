# Architecture Research: Muhtari-Only Emscripten Browser Target

**Project:** libfuturo v1.9 browser-host candidate  
**Researched:** 2026-11-09  
**Confidence:** MEDIUM overall; HIGH for current LibFuturo/CMake and exact pinned Muhtari source facts; MEDIUM for Emscripten compatibility inferred from source; unverified for an Emscripten build or real-browser runtime.

## Recommendation

Add an explicit opt-in Muhtari API 8 browser build mode that selects only the existing `muhtari-ntsc-v2` profile, while leaving the default native configuration and its Nesturbator dependency graph intact. Put the mode branch before `NesturbatorProbe.cmake` is included. Reuse the public dispatcher, Muhtari adapter, exact Muhtari probe, and build-identity machinery; conditionally compile out the Nesturbator dispatch/adapter only in this browser target. Do not maintain a second copy of the public API implementation.

The browser mode should build two artifacts from the same configuration:

1. A separately named static LibFuturo target containing the public `lf_*` implementation and only the pinned Muhtari core.
2. A small browser consumer executable that links those archives and produces the final JavaScript/Wasm (or HTML/JavaScript/Wasm) application artifacts.

A static `.a` file alone does not prove a browser application. Emscripten’s documented CMake path is `emcmake` configuration followed by the normal CMake build; the final executable link emits the runnable browser glue and Wasm module. Keep the browser host thin, with a small JavaScript-to-C shim that calls the existing public C API. Do not change the public `lf_*` ABI solely for JavaScript exposure. [Emscripten CMake and output guidance](https://emscripten.org/docs/compiling/Building-Projects.html#cmake-based-projects)

Give the browser build a distinct CMake package and imported target name, such as `libfuturo::libfuturo_web`. The logical profile can remain `muhtari-ntsc-v2`; the LibFuturo build ID and package identity must distinguish the Wasm toolchain, target settings, exact Muhtari source, and selected profile set. The existing installed `libfuturo::libfuturo` package cannot simply be reused: its config unconditionally finds and validates colocated Nesturbator, and its current target includes both the Nesturbator adapter and optional Muhtari adapter.

Keep `LIBFUTURO_ENABLE_MUHTARI` default-off and preserve the ordinary native target exactly as a Nesturbator-backed build. The new browser mode is an explicit target selection, not a change to the meaning or default of that option. It neither advances nor satisfies the separate NES release-bound gate.

## Current CMake and Dispatch Blockers

Nesturbator is mandatory today by construction:

- Root [`CMakeLists.txt`](../../../../../CMakeLists.txt#L24-L28) includes `NesturbatorProbe.cmake` and creates the instrumented Nesturbator targets unconditionally. The optional Muhtari probe runs afterward.
- The production `libfuturo` target always compiles `src/nesturbator_adapter.c` and links `nesturbator::nesturbator`; enabling Muhtari only appends `src/muhtari_adapter.c` and a second core dependency ([`CMakeLists.txt`](../../../../../CMakeLists.txt#L278-L318)).
- `libfuturo_test` and the registered Nesturbator consumer, parser, snapshot, and save tests also depend on the instrumented Nesturbator target. A web configuration must avoid entering this native verification graph, not merely avoid building one native executable.
- The dispatcher in [`src/synthetic.c`](../../../../../src/synthetic.c#L247-L270) recognizes Nesturbator as a compiled profile; create falls through to Nesturbator after synthetic and Muhtari checks ([lines 352–429](../../../../../src/synthetic.c#L352-L429)); later input, load, advance, media, and snapshot routes call Nesturbator directly. Thus linking only Muhtari without compiling out those references cannot produce a Muhtari-only target.
- Installed [`libfuturoConfig.cmake.in`](../../../../../cmake/libfuturoConfig.cmake.in#L102-L132) insists on the colocated Nesturbator package. Existing installed-consumer checks likewise require both `libfuturo::libfuturo` and `nesturbator::nesturbator` ([`tests/installed-consumer/CMakeLists.txt`](../../../../../tests/installed-consumer/CMakeLists.txt#L109-L120)).

The least disruptive route is an early, opt-in CMake branch for a Muhtari-only Emscripten configuration. Keep the native branch’s default target and tests unchanged. Guard the Nesturbator-specific source and dispatch with an explicit build definition (for example, `LF_HAS_NESTURBATOR`), enabled in native builds and disabled in the Muhtari-only build. Factor common target setup into a small CMake module if needed, so both branches compile the same `src/synthetic.c`, `src/muhtari_adapter.c`, and `src/sha256.c` without copying their implementation or package logic. The browser branch should call the existing [`MuhtariProbe.cmake`](../../../../../cmake/MuhtariProbe.cmake), which already validates the public repository origin, exact source revision, version/API metadata, and clean fetched tree.

Do not treat `-DLIBFUTURO_ENABLE_MUHTARI=ON` and API revision 8 as sufficient. That only adds Muhtari to today’s all-native target; it still fetches, configures, instruments, packages, and dispatches Nesturbator.

## Exact Muhtari Pin and Emscripten Likelihood

The selected source is Muhtari v0.11.1, commit `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8, ABI 1, behavior revision 6, native state format 1, profile `muhtari-ntsc-v2`. This is the exact existing API 8 selector in [`MuhtariProbe.cmake`](../../../../../cmake/MuhtariProbe.cmake#L3-L10) and the v1.8 profile record ([requirements](../../../../workstreams/machine-state/milestones/v1.8-REQUIREMENTS.md#L18-L30)). The exact public source was inspected from a clean temporary checkout at that full commit; no build or test was run.

The pinned upstream CMake source declares C only and C17, builds a static `muhtari` target from core C source plus its CRC32/SHA-256 helpers, and declares no external library link dependency. When embedded through `add_subdirectory`, it returns before enabling C++, building the runner/tests, or adding the libretro target. Its `MUHTARI_BUILD_LIBRETRO` default therefore does not pull libretro into this embedded LibFuturo target. The selected core files use standard C headers and memory/string operations; this scan found no OS-specific includes or direct host file/network APIs in those core translation units. The upstream package is MIT-licensed and ships `THIRD-PARTY-NOTICES.md`; preserve both notices in browser distribution metadata/artifacts.

That makes the exact Muhtari core a plausible Emscripten candidate, not a qualified one. The current LibFuturo API 8 adapter itself has extra platform questions: it includes `<unistd.h>` and `<stdatomic.h>`, and its API 8 snapshot instance identity uses `getpid()`, `clock_gettime()`, `timespec_get()`, and a C atomic sequence ([`src/muhtari_adapter.c`](../../../../../src/muhtari_adapter.c#L1-L10), [lines 95–112](../../../../../src/muhtari_adapter.c#L95-L112)). These calls are outside the upstream core and must be checked with the selected Emscripten toolchain; source inspection alone does not prove their compile/runtime behavior or identity quality in a browser. Emscripten’s compiler wrapper and toolchain are the supported CMake entry point, and its static archive format is supported. [Emscripten build guidance](https://emscripten.org/docs/compiling/Building-Projects.html)

The current build fingerprint already records C compiler identity/version, target system, compile and link properties, source revision, and Muhtari API/source revision in its API 8 route ([`CMakeLists.txt`](../../../../../CMakeLists.txt#L238-L270)). A web variant must retain those fields and explicitly include the Emscripten SDK/toolchain version, Wasm target/features, selected profile set, and browser link settings. Do not leave the fingerprint’s Nesturbator source record as an empty placeholder. Bind the final `.js`/`.wasm` artifacts and browser consumer executable by hashes in the route report.

## Component Boundaries and Data Flow

```text
Browser UI and input events
        |
        v
Small JS-to-C host shim ---- browser file/network/storage APIs
        |
        v
Public lf_* API in libfuturo_web
        |
        v
Muhtari API 8 adapter
        |
        v
Exact pinned Muhtari static core
```

| Component | Responsibility | Boundary |
|---|---|---|
| Browser host | User input, browser lifecycle, file selection/fetch, display, audio scheduling, and host-owned persistence. | JavaScript/browser APIs; no core state or emulator policy. |
| C bridge | Export a narrow set of functions needed by the page and translate flat arguments/buffers into the existing public API. | C-compatible functions called by JS; preserve `lf_*` ownership and status rules. Emscripten keeps only explicitly exported C functions under dead-code elimination. [Interop guidance](https://emscripten.org/docs/porting/connecting_cpp_and_javascript/Interacting-with-code.html) |
| `libfuturo_web` | Public `lf_*` dispatcher plus only the Muhtari adapter and shared hashing code. | Distinct target/package identity; no Nesturbator symbols or transitive archive. |
| Muhtari source | Exact API 8 core and native state implementation. | Exact upstream pin and license/notices; no fork or vendored modifications. |
| Browser consumer evidence | Loads the final JS/Wasm artifacts in an actual browser and exercises the public real-core route. | Must bind source, core archive, app artifacts, generated fixture, runtime, and independent oracle. |

JavaScript should acquire or receive content asynchronously and pass caller-owned bytes across the bridge to `lf_load`; do not assume browser code can synchronously open arbitrary local files. Each game step should return to the browser event loop so rendering and input continue. For video/audio, the host consumes the profile’s advertised output format and owns any palette conversion or PCM scheduling. If Wasm memory growth is enabled, JavaScript must recreate typed-array views after calls that can grow memory; Emscripten documents that old views become invalid after growth. [Memory interop guidance](https://emscripten.org/docs/porting/connecting_cpp_and_javascript/Interacting-with-code.html#accessing-memory)

Keep persistent game saves, snapshots, and browser storage as separate host-owned concepts. A browser filesystem shim or in-memory MEMFS is not durable storage evidence. If this milestone only proves play, leave snapshot persistence out of scope; if save persistence is included, select and verify the exact browser storage and recovery contract separately. Emscripten’s browser file-system behavior differs from native local-file access. [API limitations](https://emscripten.org/docs/porting/guidelines/api_limitations.html#file-systems)

## Alternatives Considered

| Option | Assessment | Recommendation |
|---|---|---|
| Early opt-in browser mode in root CMake with guarded per-core dispatch | Reuses one public implementation and existing exact Muhtari probe; keeps native default configure intact. Requires a few explicit source guards and a distinct browser package path. | **Choose this.** It solves the mandatory Nesturbator fetch at configure time and avoids source/API duplication. |
| Separate `browser/` project that copies source lists, dispatcher, or package rules | Initially isolates the experiment, but creates two independently maintained build graphs and can silently diverge in compile definitions, identity, or installed-consumer behavior. | Use only for a throwaway feasibility spike if target refactoring is postponed; not as the milestone’s maintained delivery. |
| Build both cores under Emscripten and select Muhtari at runtime | Does not remove mandatory Nesturbator fetch/compilation and broadens the browser artifact/package unnecessarily. | Reject for a Muhtari-only proof. |
| Generalize to plugin loading or dynamically choose installed cores | Adds runtime loader, ABI, isolation, and trust-model scope. Existing deployment is trusted in-process linked libraries. | Defer; unnecessary for this browser target. |

## Risks and Mitigations

- **Native default drift:** preserve `LIBFUTURO_ENABLE_MUHTARI=OFF`, the API 7 selector default, the existing native target, and its Nesturbator dependency. The existing native regression and installed-consumer route should remain required in the same change.
- **False browser package identity:** do not export the web target as the current `libfuturo::libfuturo`. Its CMake config hardcodes a Nesturbator package dependency. Give the browser target/config its own namespace and bind its exact Emscripten and Muhtari inputs.
- **Adapter portability mistaken for core portability:** the core source contains no obvious host API, but the LibFuturo adapter does. Compile and exercise the exact selected adapter with Emscripten before claiming support; if a portability branch is needed, keep it narrowly scoped to snapshot instance identity and preserve native semantics.
- **A Wasm compile mistaken for browser qualification:** a static archive or Node run does not prove page startup, JS exports, event-loop behavior, display, audio, or browser storage. Run the final moved/release-shaped JS/Wasm artifacts under a real browser served over HTTP and record the browser/runtime identity.
- **Browser lifecycle and buffer hazards:** advance in bounded steps and yield to the event loop; re-create JS heap views after operations that can grow Wasm memory; test allocator failure and `lf_destroy` cleanup at the public boundary.
- **Source and rights boundary:** use only the public exact pin, preserve Muhtari MIT license and third-party notices, and keep generated/licensed fixtures independent of commercial ROM/BIOS bytes. No sibling repository changes, workflow runs, or operational tests are implied by this research.
- **NES gate confusion:** a Muhtari Atari-core browser proof does not alter the separate Nesturbator release receipt, profile, candidate/main CI, or installed-consumer requirements. Do not mark any NES gate item complete from this route.

## Verifiable Acceptance for Planning

1. Default native configuration remains opt-in for Muhtari and still provides its Nesturbator-backed public target and required consumer tests; an API 7/default-off regression passes after the CMake/source changes.
2. The browser configure uses `emcmake` and succeeds without creating/fetching a Nesturbator source/target or instrumented Nesturbator target. Its only real core is Muhtari at `d58f125297c4d63a7a8108112a5eafff6f53a76a`; metadata reports API 8, ABI 1, behavior 6, state format 1, and `muhtari-ntsc-v2`.
3. The installed/exported browser target has its own package identity and relocates with only the Muhtari archive and required headers/notices; a consumer links it through the public API with source tree, build tree, and staging paths unavailable.
4. The CMake final application target emits the browser launcher/JS glue and `.wasm` outputs. The browser page loads those exact artifacts from a static HTTP origin; execution in a native CLI or Node-only runner does not satisfy this criterion.
5. The browser consumer exercises a generated owned diagnostic fixture through the public `lf_*` calls and checks profile identity, input response, frame/video output, and any audio path included in the selected product scope against independent literals. It verifies the advertised output format and bounded per-frame work.
6. Required browser negatives cover wrong core/build/profile identity, unsupported capability or configuration, rejected content, insufficient output capacity, and failed cleanup; failures must not publish stale output or claim an accepted route.
7. The final evidence binds the exact LibFuturo source, Muhtari pin, Emscripten SDK/compiler/toolchain, Wasm flags, exported target/package, fixture digest, JavaScript/Wasm hashes, browser runtime, and test report. Unrun OS/browser combinations remain explicitly unsupported.

No build or test was run for this report, so Emscripten compilation and browser execution remain unverified.

## Primary Sources

- [Muhtari v0.11.1 release](https://github.com/szTheory/muhtari/releases/tag/v0.11.1) and [exact API 8 CMake source at commit `d58f125`](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/CMakeLists.txt).
- [Muhtari API 8 public header](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/include/muhtari.h) and [exact state source](https://github.com/szTheory/muhtari/blob/d58f125297c4d63a7a8108112a5eafff6f53a76a/src/state.c).
- [Emscripten CMake build guidance](https://emscripten.org/docs/compiling/Building-Projects.html#cmake-based-projects), [browser event-loop guidance](https://emscripten.org/docs/compiling/best_practices.html#asynchronous-code-execution-and-main-thread-blocking), [JavaScript/C interop](https://emscripten.org/docs/porting/connecting_cpp_and_javascript/Interacting-with-code.html), and [file-system limits](https://emscripten.org/docs/porting/guidelines/api_limitations.html#file-systems).
- [CMake 3.25 import/export and relocatable package guide](https://cmake.org/cmake/help/v3.25/guide/importing-exporting/index.html).
- Local implementation evidence: [`CMakeLists.txt`](../../../../../CMakeLists.txt), [`NesturbatorProbe.cmake`](../../../../../cmake/NesturbatorProbe.cmake), [`MuhtariProbe.cmake`](../../../../../cmake/MuhtariProbe.cmake), [`synthetic.c`](../../../../../src/synthetic.c), [`muhtari_adapter.c`](../../../../../src/muhtari_adapter.c), and [`libfuturoConfig.cmake.in`](../../../../../cmake/libfuturoConfig.cmake.in).
