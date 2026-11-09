# Browser Build Stack

**Project:** libfuturo v1.9 browser-host candidate  
**Researched:** 2026-11-09  
**Confidence:** MEDIUM — current version and interface facts are from official sources; this image was not pulled and no browser/build workflow was run.

## Recommendation

Use the official Emscripten SDK container as the shared Linux build environment for local Docker iteration, a separate Linux `act` job, and hosted browser-build CI. Pin the official `emscripten/emsdk:7.0.0` image to multi-platform index digest `sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894`, and record the resolved platform (`linux/arm64` on this Apple Silicon host; `linux/amd64` on a standard hosted Linux runner). The official release metadata and Docker Hub currently identify 7.0.0 as latest stable; the tag alone can move, while the digest fixes the image bytes. Docker Hub lists about 800–826 MB compressed across the two platforms, so the first pull is a real cost, but no pull time or repeat-run cost was measured. The host reports that this image is not cached.

This image can supply the same Emscripten/CMake build environment locally, under `act`, and in a Linux Actions job container. It does **not** include a documented Chromium installation, so it cannot alone run the required real-browser test. Add a separate pinned Chrome for Testing binary/driver or browser service when implementing that job. `act` and the service/container wiring have not been exercised here; treat those as implementation questions. Keep the existing `macos-15` native job separate: `act` is Docker-based and cannot provide its macOS/arm64 host.

## Recommended Stack

| Technology | Version / pin | Purpose | Rationale |
|---|---|---|---|
| Emscripten SDK | 7.0.0; `emscripten/emsdk:7.0.0@sha256:6bd7aef93408b10bf7b36642cb7c91119b302f720b9ec2d20439f73cf07fe894` | Cross-compile C core and final browser consumer | Official multi-platform image gives local/CI/`act` one toolchain boundary. Pin the index digest and record selected architecture. |
| CMake | Project minimum 3.25; verify `cmake --version` in the pinned image | Configure the Emscripten build | Emscripten documents `emcmake cmake` with its own toolchain file, then regular `cmake --build`. The official image installs CMake and GNU Make. Its CMake apt package is not independently version-pinned, but is frozen by the image digest. CMake 4.2's built-in Emscripten system-name support is newer convenience; it is not required for Emscripten's toolchain-file flow. |
| C standard | C17 (`C_STANDARD 17`, extensions off) | Build the current C library and candidate core | Emscripten uses Clang, which accepts `-std=c17`; CMake can keep requesting the project's existing standard. This is source/toolchain compatibility, not proof that adapter code compiles. |
| Browser test driver | Chrome for Testing plus its same-version ChromeDriver, pinned to one exact release | Exercise JS/Wasm in actual Chromium | Chrome publishes versioned test binaries and corresponding drivers. The emsdk image does not provide a browser. |
| Test control | Node built-in `fetch`/`WebSocket` or a dev-only browser client | Launch/check browser and collect public-consumer results | The SDK image bundles Node 24.19.0; host Node 26.10.0 also has built-in `fetch`/`WebSocket`. A small direct CDP/WebDriver client needs no shipped library dependency, though CDP protocol maintenance is extra harness work. |

The root project currently sets `cmake_minimum_required(VERSION 3.25)`, `C_STANDARD 17`, and `C_EXTENSIONS OFF`. Emscripten documents that `emcmake` supplies `Emscripten.cmake`; this is compatible in principle with the existing CMake minimum and does not require raising it to 4.2. The SDK can produce static archives, but a static `.a` alone is not a browser artifact: the final consumer must be linked by `emcc` to emit JavaScript/Wasm. The v1.9 architecture research also flags adapter calls that still need an actual Emscripten compile.

## Alternatives and Cost

| Approach | Assessment |
|---|---|
| **Pinned official SDK container (recommended)** | One digest can be used by local Docker, a Linux `act` job container, and hosted Linux Actions. It includes the SDK, Node, CMake, Python, Git, and Make. First pull is large; warm-cache and bind-mount performance are unmeasured. Keep separate CMake build directories if container source paths differ. |
| Host `emsdk install 7.0.0` | Lower container friction and potentially quicker native arm64 iteration, with the same Emscripten release. It creates a separate macOS tool environment from Linux CI and does not help reproduce a Linux job under `act`. The speed advantage is unmeasured; use it if container iteration proves costly. |
| Official `emscripten-core/setup-emsdk@v15` action | Clean CI setup with `version: 7.0.0` and an optional emsdk cache. It is a reasonable alternative when using hosted runners directly, but it is a distinct setup path from a shared digest-pinned job container; pin the action by commit SHA under project CI policy. Cache benefit is unmeasured. |

Do not add Emscripten, Node, Chromium, or browser automation packages to the shipped library. Keep them build/test tools. The browser-build route can use GNU Make already present in the SDK image; Ninja is installed on the maintainer host but is not listed by the official image Dockerfile, so do not require it for the canonical route.

## Browser Automation Available Now

The host has Node 26.10.0 with built-in `WebSocket` and `fetch`, and a `chromedriver` executable at 152.0.7977.64. The maintainer reports Google Chrome 157.0.8103.38, whose headless launch aborts inside the managed sandbox. The shell's `/opt/homebrew/bin/chromium` wrapper points to a missing Chromium app, so it is not a usable binary here. The installed ChromeDriver is five major versions behind the reported Chrome; do not rely on that pair. For deterministic automation, select a Chrome for Testing version and its correspondingly versioned driver. Chrome 136+ requires a non-default `--user-data-dir` for remote-debugging switches; use a temporary isolated profile in any case. Direct CDP through Node's built-in WebSocket avoids an extra client package but couples the test harness to the evolving CDP protocol. A maintained dev-only client remains an implementation choice, not a library runtime dependency.

## Version Checks for the Canonical Route

At setup, record and validate `emcc --version`, `emcc -v`, `cmake --version` (at least 3.25), `make --version`, `node --version`, browser version, and ChromeDriver version. Fail on an unexpected/mismatched browser-driver pair. Also record the image digest and platform. Keep the generated JS/Wasm hashes and browser result tied to the exact source/core/fixture as specified in the existing browser architecture research.

## Sources

- [Emscripten stable release tags](https://github.com/emscripten-core/emsdk/blob/main/emscripten-releases-tags.json) and [official image tags/digests](https://hub.docker.com/r/emscripten/emsdk/tags).
- [Upstream emsdk Dockerfile](https://raw.githubusercontent.com/emscripten-core/emsdk/main/docker/Dockerfile) and [Emscripten CMake build guidance](https://emscripten.org/docs/compiling/Building-Projects.html#cmake-based-projects).
- [CMake toolchain manual](https://cmake.org/cmake/help/v4.2/manual/cmake-toolchains.7.html#cross-compiling-for-emscripten), [Clang C17 support](https://clang.llvm.org/c_status.html#c17-implementation-status), and [Clang language modes](https://clang.llvm.org/docs/UsersManual.html#c-language-features).
- [Official setup-emsdk action](https://github.com/emscripten-core/setup-emsdk), [act job-container implementation](https://github.com/nektos/act/blob/master/pkg/runner/run_context.go), [Chrome DevTools Protocol](https://chromedevtools.github.io/devtools-protocol/), and [Node WebSocket docs](https://nodejs.org/api/globals.html#class-websocket).
- [Chrome remote-debugging security change](https://developer.chrome.com/blog/remote-debugging-port) and [Chrome for Testing / matching driver guidance](https://developer.chrome.com/docs/automation-and-testing?authuser=163).
- Local scope evidence: [.github/workflows/native.yml](../../../../../.github/workflows/native.yml), [scripts/check.sh](../../../../../scripts/check.sh), [CMakeLists.txt](../../../../../CMakeLists.txt), and [browser architecture research](ARCHITECTURE.md).

**Unverified implementation questions:** confirm the pinned image's resolved CMake version and `emcc` output on both platforms; confirm the project's adapter compiles; verify the exact GitHub Actions `container` plus `act` job-service shape; select/pin the Chromium delivery mechanism; and establish a browser launch environment not subject to the current sandbox abort. No image was pulled and no builds, tests, or CI runs were performed for this report.
