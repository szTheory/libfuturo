# Browser Qualification Pitfalls

**Scope:** A focused browser-host milestone for one exact released core profile through a public `lf_*` consumer.  
**Researched:** 2026-11-09  
**Overall confidence:** MEDIUM — standards and vendor documentation establish the behavior classes; this checkout has no browser target or browser run yet.

## Recommendation

Reuse the latest project-qualified route as the candidate: Muhtari v0.11.1, source `d58f125297c4d63a7a8108112a5eafff6f53a76a`, API 8 profile `muhtari-ntsc-v2`, and its source-generated HSC/SaveKey A78 fixture. Build the core, LibFuturo, and a small C consumer together with a pinned Emscripten SDK. Run the public consumer in Chromium through a local HTTP server using the same canonical script locally and in CI. Keep the browser result tied to the exact wasm/js outputs, SDK, browser build, profile, and fixture digest.

For the first host, use Canvas 2D and Web Audio, keep `lf_advance` on the main thread, and do not enable pthreads, WebGL, a UI framework, or a service worker unless the accepted journey needs them. Canvas 2D is sufficient for this profile's frame output and avoids making GPU context recovery part of the first proof. If the product intends to claim support across engines, add a WebKit engine row after the Chromium route is stable; Playwright's WebKit binary is not Safari or iOS Safari, so name it accurately. Do not claim general browser, Safari, mobile, or crash-durable support from one Chromium row.

The most important browser-specific boundary is persistence. If this milestone includes a page-reload restore, store the host-owned snapshot/save in IndexedDB and prove a page A → successful transaction completion/close → fresh page B route in one isolated origin profile. Report this as orderly page recreation. It does not establish browser-process restart, crash, device-restart, `fsync`, or power-loss durability. If durable browser storage is not part of the accepted outcome, keep snapshots in memory and omit IndexedDB rather than silently adding a persistence policy.

## Critical Pitfalls

### 1. Autoplay policy makes audio success depend on the real user-activation path

**What goes wrong:** The wasm module loads, frames advance, and PCM is present, but browser audio remains suspended or playback is rejected. A source test or a synthetic DOM event can miss this because it does not reproduce a browser input gesture. Chrome documents that an `AudioContext` created before interaction can start suspended and must be resumed after interaction; WebKit advises assuming media playback needs a gesture. [Chrome autoplay policy](https://developer.chrome.com/blog/autoplay/), [WebKit autoplay guidance](https://webkit.org/blog/7734/auto-play-policy-changes-for-macos/)

**Prevention:** Make audio activation an explicit Play/Enable Audio button. Create or resume `AudioContext` synchronously from its click/tap handler, check the promise and `state`, and expose a recoverable muted/error state. Do not autoplay on page load or rely on a browser profile's prior engagement. Keep core PCM generation independent of audio permission.

**Acceptance:** In the actual browser test, the initial state is muted/suspended; a real automation click activates the context; one public `lf_*` frame yields the expected sample count/data; the page schedules and completes playback without an unhandled rejection. Record this as Web Audio pipeline acceptance, not proof that CI speakers produced audible sound. If audible output is a product claim, qualify it separately on a named physical browser/device.

### 2. `requestAnimationFrame` and background tabs are presentation clocks, not guest time

**What goes wrong:** A host assumes callbacks arrive at a fixed rate, accumulates wall-clock lag, or runs a catch-up loop when a background tab is shown again. Browsers throttle or stop animation callbacks in hidden pages; the Page Visibility API provides `visibilitychange` precisely so applications can react. Chrome documents that its background pages do not receive `requestAnimationFrame` callbacks. [Page Visibility Level 2](https://www.w3.org/TR/page-visibility-2/), [Chrome background-tab behavior](https://developer.chrome.com/blog/background_tabs?hl=en)

**Prevention:** Treat one `lf_advance` work unit as the guest-time unit. Use `requestAnimationFrame` only to schedule presentation. On `visibilitychange` to hidden, stop requesting new guest work and cancel presentation callbacks. On return, resume from the current guest state without replaying wall time. Keep any per-callback work bounded; do not let a delayed callback request unbounded emulator work.

**Acceptance:** Assert exact public frame/output continuation for a deterministic input sequence. In a second tab or equivalent browser-hidden condition, wait for the visibility transition, then assert guest frame count is stable; after returning, one scheduled step advances exactly the expected guest unit and matches independent literals. Do not assert a fixed callback interval or FPS on shared CI.

### 3. Browser storage is quota-managed best effort unless persistence is granted

**What goes wrong:** A save or checkpoint write appears successful because bytes reached an in-memory queue, but the IndexedDB transaction later aborts; a quota limit, private mode, user clearing, or eviction then removes data. Browser quota estimates are approximate, and persistence is permission/heuristic based, not a portable entitlement. The Storage Standard begins buckets in best-effort mode and defines quota as an implementation-dependent estimate; WebKit documents eviction and quota failures for its storage policy. [WHATWG Storage Standard](https://storage.spec.whatwg.org/), [WebKit storage policy](https://webkit.org/blog/14403/updates-to-storage-policy/), [IndexedDB 3.0](https://www.w3.org/TR/IndexedDB/)

**Prevention:** Acknowledge a host-managed save/checkpoint only after the IndexedDB transaction's `complete` event, then reopen and verify its exact identity, extent, and payload before restore or acknowledgment. Surface `QuotaExceededError`, abort, and reopen/read failures; preserve the previous selected save and acknowledgment on failure. Use an explicit user-visible persistent-storage request only if product requirements justify it, and report whether `persist()` was granted. Never imply it prevents user deletion. Do not use `localStorage` for large cartridge/snapshot blobs.

**Acceptance:** With the generated fixture, write exact R2/checkpoint bytes, await commit completion, close page A, create page B at the same origin and browser profile, reopen and verify exact bytes, then restore through the public C consumer and compare literal continuation. Inject a deterministic storage write/commit failure at the host adapter seam and prove no false success, no acknowledgment advance, and preservation of the prior selected bytes. Do not try to fill the CI runner's disk to simulate quota. Keep failure injection separate from the real IndexedDB success journey.

**Limit:** A fresh page or module proves page lifecycle/reload recovery only. A browser process restart should be a distinct acceptance row using an isolated persistent browser profile; it still does not prove crash or power-loss durability. Browser storage can always be cleared by the user.

### 4. GPU context recovery becomes product scope if WebGL is chosen

**What goes wrong:** After GPU reset or resource reclamation, the canvas stops rendering even though the core still runs. On WebGL restore, prior textures and buffers are invalid and the renderer must recreate them. [Khronos WebGL context-loss rules](https://registry.khronos.org/webgl/specs/1.0.2/)

**Prevention:** Prefer Canvas 2D for the initial small framebuffer. If WebGL is selected, handle `webglcontextlost` and `webglcontextrestored`, stop rendering while lost, recreate every GPU resource, and redraw from the current core output without recreating/resetting the emulator instance. Treat renderer loss as host presentation failure, not core state loss. A controlled loss can be exercised with `WEBGL_lose_context` where that extension exists; absence of the extension is an explicit skip, not a pass.

**Acceptance:** Only if WebGL is in scope: prove a frame before loss, stop presentation while lost, recreate resources after restoration, render a later expected frame, and show guest continuation remained unchanged except for explicitly advanced work. Do not add this test to the Canvas 2D baseline.

### 5. “WebAssembly builds” and browser-safe delivery are not browser qualification

**What goes wrong:** A wasm file compiles but cannot load from `file://`, the generated loader cannot fetch its sibling `.wasm`, the server uses the wrong MIME type, or JS reads stale heap views after memory growth. Emscripten's CMake guidance uses its toolchain file; its run guidance calls out local-server use for pages that cannot fetch Wasm from `file://`. Emscripten memory growth replaces JavaScript typed-array views, and the host must recreate views after growth. [Emscripten CMake build guidance](https://emscripten.org/docs/compiling/Building-Projects.html), [Emscripten `emrun`](https://emscripten.org/docs/compiling/Running-html-files-with-emrun.html), [Emscripten memory settings](https://emscripten.org/docs/tools_reference/settings_reference.html)

**Prevention:** Build all C participants with the same pinned Emscripten toolchain and wasm32 ABI; call the public C API from a small C consumer rather than duplicating it in JS or testing a private adapter symbol. Serve through a localhost HTTP server in tests and HTTPS in deployment, with `application/wasm` for `.wasm`. Bound memory intentionally against the selected profile/content/snapshot limits. If memory growth is enabled, reconstruct all JS heap views after allocations that may grow memory. Do not persist raw wasm pointers or assume a native `size_t` layout at the JS boundary.

**Acceptance:** The browser test must load the generated JS and wasm from the served package; report their digests; create/load/advance/snapshot (if scoped)/destroy through public `lf_*` calls; and assert expected profile identity and literal video/audio/state outcomes. Also exercise one unsupported or malformed operation and verify exact failure/preservation behavior. A successful native build, Wasm compile, or WASI execution alone is not this evidence.

## Moderate Pitfalls

### Origin and cross-origin isolation drift

**What goes wrong:** Testing only `file://` or an insecure remote HTTP origin behaves differently from real deployment. Secure APIs may require trustworthy contexts; localhost is treated specially by user agents, while deployment needs HTTPS. Enabling pthreads would also add SharedArrayBuffer/cross-origin-isolation headers and deployment constraints without helping this one-frame profile proof. [W3C Secure Contexts](https://www.w3.org/TR/secure-contexts/), [Emscripten pthread documentation](https://emscripten.org/docs/porting/pthreads.html)

**Prevention:** Use a loopback HTTP server for the local/CI browser route and deploy the same files on HTTPS. Keep same-origin assets and avoid cross-origin CDN dependencies. Do not opt into threads or COOP/COEP headers for the initial consumer. If later needed, make isolation headers and cross-origin asset behavior explicit acceptance items.

### ROM/content rights and fixture drift

**What goes wrong:** A browser harness gains an opaque commercial ROM or copyrighted test asset, or fixture bytes silently differ between native and wasm runs. Copyright protection includes expressive computer-program content; the project already uses generated fixture sources rather than downloaded game images. [U.S. Copyright Office: Computer Programs](https://www.copyright.gov/circs/circ61.pdf), [v1.8 generated fixture record](../../../machine-state/milestones/v1.8-phases/15-muhtari-api-8-battery-backed-fresh-process-snapshot-proof/15-02-SUMMARY.md)

**Prevention:** Generate the exact candidate A78 bytes from tracked source; record generator revision, expected length, SHA-256, authorship/license, and fixture purpose. Share the same generated bytes with native and browser consumers. Do not fetch fixtures at test time or include copyrighted ROM/BIOS bytes.

### Harness identity and flaky “green” outcomes

**What goes wrong:** A test loads an old `.wasm`, the wrong core build or fixture, or an allowed retry hides a first-run failure. A headless browser may report a runnable Web Audio graph without producing audible device output. Playwright ties browser binaries to its version and reports a retried failure as flaky; its docs recommend explicit timeouts and do not recommend browser-binary caching by default. [Playwright browser versions](https://playwright.dev/docs/browsers), [Playwright retries](https://playwright.dev/docs/test-retries), [Playwright CI](https://playwright.dev/docs/ci)

**Prevention:** Use a fresh build/output directory and browser context/profile per run, verify source/package/core/fixture/wasm/js identity at test start, set a bounded total timeout, and fail on unexpected missing/skip/cancelled evidence. Keep retries at zero for the required qualification row; if a runner failure is retried operationally, retain and report the first failure. Avoid caches, sharding, screenshots-as-oracles, and wall-clock performance thresholds until repeated timing evidence demonstrates a real need.

## Smallest Useful Verification Matrix

| Boundary | Local command/check | CI requirement | What it proves |
|---|---|---|---|
| Existing native contract | Keep `./scripts/check.sh` unchanged | Existing manual macOS arm64 workflow | Current native contracts and profiles still pass; it says nothing about browser behavior. |
| Emscripten build | One new canonical `./scripts/check-browser.sh` using the pinned SDK | Same script in one isolated Linux x64 job | The selected C consumer and exact core/profile produce browser artifacts for that toolchain. |
| Actual browser consumer | Same script serves the package on localhost and launches pinned Chromium through a small automation runner | Required one-browser row | The actual browser loader and public `lf_*` journey, including gesture, visibility, storage if scoped, errors, and artifact identity. |
| Wider engine claim | Optional separate Playwright WebKit engine run | Add only when cross-engine support is accepted | WebKit-engine behavior only; does not qualify Safari/iOS Safari. |

Use one required desktop Chromium row for this exact profile proof. Do not add mobile emulation, all three engines, a visual-snapshot suite, or a separate broad browser framework to the initial check. If the roadmap claims multi-engine support, make Chromium + WebKit the smallest next matrix and state the vendor/OS/version for any actual Safari row. Keep the native and browser scripts separate because the current [`native.yml`](../../../../../.github/workflows/native.yml) job and [`scripts/check.sh`](../../../../../scripts/check.sh) intentionally qualify Darwin/arm64.

## Measurable Acceptance and Limits

- One named Emscripten SDK and browser binary are recorded with version, runner OS/architecture, source revision, actual core/package build identity, profile/configuration, fixture SHA-256, and JS/Wasm digests.
- The served browser package loads from localhost without `file://`, MIME, console, fetch, or unhandled-promise failures.
- A trusted browser click activates the Web Audio context; public C consumer calls complete one bounded unit and match the selected profile's independent frame/audio/video literals.
- Hidden-page transition stops scheduled guest work; return to visible does not catch up wall-clock time and the next bounded step matches its literal continuation.
- If reload persistence is in scope: IndexedDB transaction completion, exact readback from a fresh page, public restore, and injected failure preserving the prior save/acknowledgment all pass.
- Any required browser job that is missing, unexpectedly skipped, cancelled, or mismatched is not green. Test the result aggregator with one required failure and one required skip/cancel.
- Report only the exact engine/OS/profile/fixture route. A WebAssembly compile is not browser behavior; headless Web Audio completion is not audible output; page reload is not crash/power-loss durability; one browser engine is not cross-browser compatibility.

## Evidence and Confidence

Project evidence: `.planning/workstreams/machine-state/STATE.md`, archived v1.8 requirements/roadmap and research, `docs/muhtari-profile.md`, `docs/muhtari-snapshot-fixture.md`, `docs/bootstrap/verification.md`, `CMakeLists.txt`, and `.github/workflows/native.yml`. The current native test harness already binds route results to generated fixture and package identities and has deliberate wrong-result controls; the browser route should extend that pattern rather than reuse native pass counts as proof.

**High confidence:** project profile/fixture identity from local project records; normative Web Audio, Page Visibility, Storage, IndexedDB, WebGL and Secure Contexts behavior from the linked standards.  
**Medium confidence:** vendor autoplay/background/storage behavior, because policies vary by browser and update over time; test named browser versions at execution.  
**Unverified:** no Emscripten build, browser run, storage eviction, audible device, WebKit, Safari, Firefox, mobile or cross-origin deployment check was performed for this report.

## Sources

- [HTML Standard: animation frames](https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html#animation-frames) — scheduling API and callback mechanism.
- [Page Visibility Level 2](https://www.w3.org/TR/page-visibility-2/) — `hidden`/`visibilitychange` lifecycle signal.
- [Chrome autoplay policy](https://developer.chrome.com/blog/autoplay/) and [WebKit autoplay policy](https://webkit.org/blog/7734/auto-play-policy-changes-for-macos/) — user-gesture constraints and browser-specific behavior.
- [WHATWG Storage Standard](https://storage.spec.whatwg.org/), [IndexedDB 3.0](https://www.w3.org/TR/IndexedDB/), and [WebKit storage policy](https://webkit.org/blog/14403/updates-to-storage-policy/) — quota, best-effort/persistent modes, transactions, and eviction.
- [Khronos WebGL specification](https://registry.khronos.org/webgl/specs/1.0.2/) — lost/restored context and invalidated resources.
- [Emscripten CMake project build](https://emscripten.org/docs/compiling/Building-Projects.html), [Emscripten browser runner](https://emscripten.org/docs/compiling/Running-html-files-with-emrun.html), and [compiler memory settings](https://emscripten.org/docs/tools_reference/settings_reference.html) — toolchain, serving, and memory-growth guidance.
- [W3C Secure Contexts](https://www.w3.org/TR/secure-contexts/) — HTTPS and localhost origin boundary.
- [Playwright browsers](https://playwright.dev/docs/browsers), [CI](https://playwright.dev/docs/ci), and [retries](https://playwright.dev/docs/test-retries) — browser binary versioning and flaky-result reporting.
- [U.S. Copyright Office: Computer Programs](https://www.copyright.gov/circs/circ61.pdf) — source for the conservative generated-fixture recommendation; no legal opinion is made here.
