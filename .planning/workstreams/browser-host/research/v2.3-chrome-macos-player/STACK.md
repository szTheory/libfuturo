# Technology Stack: Visible macOS Chrome Player

**Project:** libfuturo browser host
**Milestone candidate:** v2.3, Chrome on macOS arm64
**Researched:** 2026-11-20
**Confidence:** Medium-high for the documented build/browser capabilities; the visible macOS route itself still needs a real run.

**Synthesis update (2026-11-20):** This initial stack pass prioritized reuse of the existing API 8 browser consumer. Cross-role product and profile review found that API 8's current browser profiles expose only one fire button and lack Reset/Select, while the standard API 7 profile matches the native Mac player's two-button A78 contract. The final v2.3 recommendation is therefore an API 7 `muhtari-ntsc-v1` package feasibility gate, followed by an API 7 player if it passes. API 8-specific package, IndexedDB and profile notes below describe the preserved Linux regression and a possible explicitly limited fallback; they are not the selected player contract.

## Initial Stack-Level Recommendation (Superseded by Synthesis Update)

The initial stack-only recommendation was to productize the existing Muhtari API 8 browser consumer as a small static web app, and qualify it in a pinned **Chrome for Testing macOS arm64** build. Keep the existing pinned Linux/amd64 headless Chrome suite as the fast regression route. Add no runtime or test dependency unless a concrete failure proves the current plain HTML/JavaScript and Node built-in CDP approach cannot meet an acceptance criterion.

This is a browser-host outcome for Muhtari v0.12.0/API 8 NTSC and PAL. It does not make the current macOS A78/API 7 + GabbaBoy DMG app available in the browser. That would require separate profile/core qualification.

## Current project stack to reuse

| Layer | Existing route | Recommendation |
|---|---|---|
| Core and public package | Muhtari v0.12.0 / API 8; browser package exposes `muhtari-ntsc-v2` and `muhtari-pal-v1` through the public LibFuturo consumer boundary. | Preserve this exact source and profile set for the first player slice. Do not add GabbaBoy or another core here. |
| Wasm toolchain | `scripts/check-browser-package.sh` uses the digest-pinned `emscripten/emsdk:7.0.0` image on `linux/amd64`. | Reuse the pinned package build. No macOS-specific Wasm rebuild is needed; the new evidence is about running the resulting browser package in native macOS Chrome. This is an inference from the existing web-target build and browser runtime boundary. |
| Browser assets | Emscripten emits a JavaScript loader paired with a separate `.wasm` binary; this project links with `-sENVIRONMENT=web`, exports the host-facing runtime methods, and keeps the runtime alive after `main`. | Keep the generated loader and Wasm together and wait for asynchronous runtime initialization before enabling the player. Avoid `-sSINGLE_FILE` as a workaround for `file://`; it bypasses the route the project intends to qualify. |
| UI and host | `tests/web-consumer/consumer.html`, `consumer-host.js`, and `battery-saves.js` are plain HTML/CSS/JavaScript and Canvas. The host already handles local content selection, profiles, start/pause/stop, Web Audio, and NTSC battery-save flows. | Build a separate user-facing page from these behaviors. Keep test-only result controls, memory oracles, and scenario selectors in `tests/`; do not expose them as player UI. Reuse code only where the test seam and product seam genuinely match. |
| Browser automation | `tests/browser/cdp.mjs` implements Chrome DevTools Protocol calls with Node built-ins. The current route downloads a digest-pinned Chrome for Testing Headless Shell for Linux/amd64. | Extend the existing harness for a headful macOS arm64 Chrome run. Keep Node built-ins and the current server/CDP helpers before considering Puppeteer, Playwright, or another dependency. |
| Save storage | The existing API 8 NTSC route uses IndexedDB with exact build/profile/content identity checks. PAL save controls are unavailable. | Preserve the current safe contract. IndexedDB is origin-scoped; use one stable loopback origin and port for the local app so reload tests see the same save store. Document storage as browser-managed, user-clearable, and best-effort. |

## Browser and local serving choice

Use a **pinned Chrome for Testing `mac-arm64` binary** for reproducible qualification, launched headful with a dedicated temporary user-data directory. The official availability dashboard listed a Stable `mac-arm64` build (`158.0.8127.36`) on 2026-11-20; resolve the exact version and archive digest when implementing, rather than tracking `stable` dynamically. Chrome documents Chrome for Testing as an automation build, not the normal consumer download. A regular installed Chrome smoke can be useful for dogfooding, but it must not replace the pinned evidence row or attach debugging to the maintainer's normal profile. [Chrome for Testing downloads](https://developer.chrome.com/docs/automation-and-testing/download-test-binaries), [availability dashboard](https://googlechromelabs.github.io/chrome-for-testing/)

Keep the existing Linux/amd64 headless route as a separate row. It proves the current consumer scenarios in that environment; it cannot prove a visible macOS browser window, macOS focus/keyboard behavior, native file-picker behavior, or the macOS browser runtime. Conversely, the macOS visible route does not replace the established eight-scenario Linux regression. Neither row establishes Firefox support; preserve the v2.2 Firefox stop and do not retry it as part of this milestone.

Serve the static app from a local **HTTP origin**, not `file://`. Emscripten warns that `file://` loading can fail in browser-dependent ways, and serving `.wasm` as `application/wasm` enables streaming compilation. For local dogfood, bind the server to loopback, serve only the generated player directory, and keep the hostname, scheme, and port stable so IndexedDB stays on the same origin. Future public hosting can be static HTTPS, but deployment/publication is a separate decision. [Emscripten FAQ: local web server](https://emscripten.org/docs/getting_started/FAQ.html#how-do-i-run-a-local-webserver-for-testing-why-does-my-program-stall-in-downloading-or-preparing), [Emscripten WebAssembly guide](https://emscripten.org/docs/compiling/WebAssembly.html), [W3C IndexedDB](https://www.w3.org/TR/IndexedDB/)

## Runtime behavior and security constraints

- Start or resume `AudioContext` from the user's explicit Start/Play action. Chrome can create an `AudioContext` in the suspended state before a gesture. Do not disable autoplay policy in the product or in the qualification run; otherwise the test would hide a real first-play failure. The existing route's PCM and Web Audio graph evidence is not proof of physical speaker output. [Chrome autoplay guidance](https://developer.chrome.com/blog/autoplay)
- Read only content chosen by the user through the file input. Do not upload it, store its filename/path, or log its bytes. The File API's security model assumes explicit user selection and calls out local-file access as sensitive. Preserve the current digest-only content identity and save-payload rules. [W3C File API](https://www.w3.org/TR/FileAPI/)
- Use a temporary isolated Chrome profile for CDP. Chrome 136+ ignores remote-debugging switches for the default user-data directory; a custom profile isolates tests from personal cookies and saves. Chrome for Testing is the recommended automation binary. Bind the debugging endpoint to loopback and close only the browser process started by the harness. [Chrome remote-debugging security change](https://developer.chrome.com/blog/remote-debugging-port)
- Do not copy the current Linux headless route's `--no-sandbox` or `--disable-gpu` flags into a product launch. They are test-environment flags, not product security or rendering evidence. The milestone should make no browser-sandbox, GPU-acceleration, arbitrary-ROM, crash-isolation, offline, or broad compatibility claim.
- Keep battery saves optional and accurately described. Current evidence is limited to orderly same-origin reload, same browser profile, and content reselection. Browser storage can be cleared or evicted; it is not a backup or cross-device save service. Do not introduce a storage wrapper dependency or silently migrate rows.

## Dependency decision

**Add no dependency for this milestone.** Plain HTML, CSS, Canvas, browser DOM/File/Web Audio/IndexedDB APIs, and the current Node built-in CDP harness cover the proposed route. A UI framework, bundler, IndexedDB wrapper, browser-driver package, service worker, or application server would add an abstraction or lifecycle without evidence that it solves a current requirement. If implementation exposes a specific gap, first test whether a small project-owned helper is enough; add a dependency only when its reliability or maintenance benefit outweighs its tree and update cost.

## Fast qualification path

Keep the existing route's focused build/package/consumer modes and add a cheap Mac browser preflight before a long full run:

1. Validate the exact-source tree and browser/toolchain identities; run the cheapest syntax/contract checks first.
2. Confirm the local static server returns the page, JavaScript, and `.wasm` with the expected content types on the stable loopback origin.
3. Launch pinned headful macOS arm64 Chrome for Testing in the background with a fresh user-data directory; confirm module initialization and one generated fixture reaches its first expected frame.
4. Verify explicit-gesture audio activation, keyboard input, pause/stop/reopen cleanup, and the selected NTSC save/reload journey. Keep the current Linux headless eight-scenario route as regression.
5. Run the canonical complete browser route once after focused failures are resolved. Bind both browser rows to the same source/package/profile identity and report their distinct OS/browser facts; do not use one row as evidence for the other.

The Mac run is the new qualification target; the Linux headless run remains a regression. A local pass is not hosted CI evidence, a public release, or a deployment claim.

## Adversarial check

The strongest argument against a Mac-visible browser target is that it only adds a new runtime row for a package already proven in Linux Chrome. That understates the actual gap: the current page lives under `tests/`, the route is headless, and no visible macOS browser has exercised the UI, gesture-gated audio, or local-file journey. A Mac row is justified because the selected user value is a player people can open in their browser. The scope stays small by reusing the same API 8 package and eight-scenario Linux regression, while explicitly refusing to turn this into a cross-browser, public-hosting, or Mac-app-parity claim.

The main counter-risk is hidden scope growth: productizing save UX, persistent storage policy, and static distribution can expand beyond a first playable experience. Keep the current qualified NTSC save behavior only if its explicit refusal/deletion/reload interactions remain understandable in the new UI; otherwise defer save controls to a follow-up and state that the first player is non-persistent. Do not invent a new save contract during UI extraction.

## Sources

- [Emscripten: Building to WebAssembly](https://emscripten.org/docs/compiling/WebAssembly.html) — loader/Wasm pairing, asynchronous initialization, and `application/wasm` MIME.
- [Emscripten FAQ: local web server](https://emscripten.org/docs/getting_started/FAQ.html#how-do-i-run-a-local-webserver-for-testing-why-does-my-program-stall-in-downloading-or-preparing) — `file://` caveats and localhost serving.
- [Chrome for Testing downloads](https://developer.chrome.com/docs/automation-and-testing/download-test-binaries) and [availability dashboard](https://googlechromelabs.github.io/chrome-for-testing/) — pinned native `mac-arm64` automation artifacts.
- [Chrome autoplay guidance](https://developer.chrome.com/blog/autoplay) — Web Audio user-gesture activation.
- [Chrome remote-debugging security change](https://developer.chrome.com/blog/remote-debugging-port) — isolated non-default user-data directory; Chrome for Testing recommendation.
- [W3C File API](https://www.w3.org/TR/FileAPI/) — explicit user selection and local file security considerations.
- [W3C IndexedDB 3.0](https://www.w3.org/TR/IndexedDB/) — storage-key-scoped database access.
- [Project browser-host guide](../../../../../docs/browser-host.md) — current exact profile, save, test, and evidence limits.
- [Current browser package workflow](../../../../../scripts/check-browser-package.sh) and [CDP scenarios](../../../../../tests/browser/cdp.mjs) — pinned Linux toolchain/browser and dependency-free automation baseline.

## Open implementation questions

- The project still needs one exact macOS Chrome version, archive checksum, server port/origin, and a dedicated isolated profile path in the new qualification report.
- The existing screen reports software Canvas output; whether a user-facing screenshot or one bounded maintainer interaction is needed for UI judgment belongs in the UI contract, not in the SDK qualification claim.
- This recommendation is based on the current repository route and primary browser/toolchain documentation, not market/adoption data.

## Follow-up: API 7 build feasibility

**Verdict: plausible, not yet demonstrated.** Muhtari v0.10.0/API 7 at `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` looks like a reasonable candidate for the same pinned Emscripten SDK and CMake package mechanism. Its upstream CMake builds a C17 static library from core sources, exports `muhtari::muhtari`, and returns before adding its top-level runner, libretro core, and tests when embedded. Its core target declares no external library dependencies; its Clang options are limited to `-fno-stack-protector`, `-U_FORTIFY_SOURCE`, and `-ffile-prefix-map`. Emscripten documents `emcmake` for CMake projects and `.a` static archives as supported. These facts support feasibility, but do not substitute for a compile with the pinned SDK. [Muhtari API 7 CMakeLists](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/CMakeLists.txt), [Muhtari API 7 public header](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h), [Emscripten CMake and static library guidance](https://emscripten.org/docs/compiling/Building-Projects.html).

There is **not** a currently usable API 7 browser package route in this checkout. The shared source probe already pins API 7 to that exact version/revision, validates its public header metadata and adds its CMake target, and the native API 7 adapter path is present. However, `LIBFUTURO_BUILD_WEB` explicitly rejects every API revision except 8. The web package config fixes its primary profile to `muhtari-ntsc-v2`; its profile inventory and relocated browser consumer also assume both API 8 NTSC and PAL. These are product/package gates rather than evidence that the API 7 core cannot compile for Wasm. [Muhtari source pin/probe](../../../../../cmake/MuhtariProbe.cmake), [web build gate and package metadata](../../../../../CMakeLists.txt), [web package identity](../../../../../cmake/libfuturoWebConfig.cmake.in), [relocated consumer profile assertions](../../../../../tests/web-consumer/CMakeLists.txt).

The smallest coherent API 7 package slice would keep the upstream pin and add a conditional browser package identity: API 7, Muhtari 0.10.0 and the exact commit above; the single NTSC `muhtari-ntsc-v1` profile; and the adapter's API 7 joystick-default configuration. The build gate must permit API 7, and the generated package metadata plus consumer checks must derive their expected API/profile set from the selected revision. Keep the consumer path separate or conditional so it does not compile API 8 PAL fixtures/assumptions. API 7 has no PAL profile; the adapter marks snapshots unsupported for API 7, so omit PAL selection and snapshot flows. The browser host can still use an NTSC player route, but its controls and expectations must be checked against the API 7 descriptor rather than inheriting API 8 behavior. No Muhtari upstream edits or new dependencies are indicated. [API-versioned profile and snapshot handling](../../../../../src/muhtari_adapter.c).

**First experiment:** run a no-browser compile/package probe in the existing pinned `emscripten/emsdk:7.0.0` / `linux/amd64` environment. Build the exact API 7 core and LibFuturo adapter into the Wasm static archive, install it into a fresh prefix, then compile/link a tiny downstream consumer using only that installed package. The current top-level web guard must be bypassed in a temporary probe harness or relaxed as the first minimal implementation slice; invoking today's `scripts/check-browser-package.sh` unchanged will stop at the API 8-only configure guard and cannot answer the portability question. This probe is decisive for the first gate: CMake/compiler flags, Wasm archive creation, package install/export, and downstream symbol/link compatibility. If it passes, proceed to a separate browser smoke and behavior qualification; a compile/package pass does not establish JavaScript/Wasm linking, module initialization, input/audio behavior, battery persistence, or visible Chrome behavior.

Likely compile-stage footguns are manageable but should be observed rather than assumed away: ensure CMake keeps using the Emscripten toolchain after Muhtari's embedded `project()` call; ensure archive tools are Emscripten's `emar`/LLVM archiver rather than host `ar`; and inspect any cross-compile `try_compile` checks that may mis-detect the environment. Emscripten documents its cross-compilation caveats and specifically warns that host archivers may not understand Wasm objects. The API 7 core's C-only/static shape and no-external-library target make a POSIX portability blocker unlikely, but I did not run a build for this assessment. [Emscripten project/build guidance](https://emscripten.org/docs/compiling/Building-Projects.html), [existing pinned browser package route](../../../../../scripts/check-browser-package.sh).

**Scope recommendation:** keep API 8 as the v2.3 baseline unless a requirement specifically favors parity with the existing API 7 Mac core over the API 8 PAL profile and snapshot behavior. API 7 is technically credible as a later or alternate single-profile browser route, but it is not a drop-in core-version substitution and must be identity-bound as its own package. Do not retry Firefox as part of assessing this option.
