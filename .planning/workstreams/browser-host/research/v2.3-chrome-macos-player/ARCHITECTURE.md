# Browser Player Architecture and Security

**Milestone candidate:** browser-host v2.3, visible Chrome-on-macOS player
**Researched:** 2026-11-20
**Initial architecture recommendation:** productize a small, local-first browser player around the existing API 8 installed `libfuturo::web` consumer. Keep the public C package, browser host, static UI, and qualification harness as distinct layers. Use plain HTML/CSS/JavaScript and a small C bridge; add no runtime framework or service.

**Synthesis update (2026-11-20):** The first architecture pass assumed reuse of the API 8 consumer. Cross-role product review selected API 7 `muhtari-ntsc-v1` as the player contract because it exposes the standard two-button A78 controls plus Reset/Select. Keep the separation and security recommendations below; interpret API 8 profile, save, and package details as preserved regression/fallback context. The selected v2.3 player is NTSC-only and does not add browser save persistence.

## Evidence baseline

- Browser-host v2.1 already builds Muhtari v0.12.0/API 8 through the installed, relocated `libfuturo::web` package, with ordered `muhtari-ntsc-v2` and `muhtari-pal-v1` profiles. The pinned Linux/amd64 Chrome route proves eight test scenarios, including rendering, input, audio graph, lifecycle, and NTSC battery save/reload.
- The visible page and host are under `tests/web-consumer/`. The page contains automated result flags and a test-only bridge; the large host script contains metrics, injected failures, probes, and scheduling control hooks. The C consumer carries fixture and oracle logic. This is qualification evidence, not a shippable player boundary.
- The installed package is already consumable through `libfuturo::web`; the browser build graph links the selected Muhtari core and rejects Nesturbator. Reuse that package and contract instead of inventing a second web core API.
- The current consumer uses a user-selected `.a78` file, checks the profile and file bound before reading, requires a trusted start gesture before AudioContext playback, and has explicit pause, stop, background, and reload behavior. Its NTSC battery path stores identity-bound media bytes in IndexedDB; PAL correctly has no save UI.
- Browser-host v2.2 remains stopped at its one Firefox feasibility attempt. HOST-10/VERIFY-05 are unqualified. This proposal is a new Chrome-on-macOS target and must not retry or reinterpret that Firefox result.

Relevant local evidence: [`docs/browser-host.md`](../../../../../docs/browser-host.md), [`consumer.html`](../../../../../tests/web-consumer/consumer.html), [`consumer-host.js`](../../../../../tests/web-consumer/consumer-host.js), [`battery-saves.js`](../../../../../tests/web-consumer/battery-saves.js), [`consumer.c`](../../../../../tests/web-consumer/consumer.c), [`tests/web-consumer/CMakeLists.txt`](../../../../../tests/web-consumer/CMakeLists.txt), and [`scripts/check-browser-package.sh`](../../../../../scripts/check-browser-package.sh).

## Recommended boundary

```text
Browser UI (semantic HTML/CSS)
       | selected File bytes; explicit controls
       v
Small JavaScript host (Canvas, keyboard, Web Audio, lifecycle)
       | narrow Emscripten C exports
       v
Example C bridge -> installed libfuturo::web -> pinned Muhtari core

JavaScript host <-> identity-checked NTSC battery media <-> same-origin IndexedDB
Static local server -> only the built HTML/JS/Wasm assets; no game upload endpoint
```

Create a dedicated example consumer/player target, such as `examples/web-player/`, and build it against the relocated installed package. Keep the current test-only consumer and Linux eight-scenario route available as regression coverage. Share the actual player host module with the tests through an injected test adapter rather than shipping `window.LibFuturoHost`, synthetic failure controls, test result elements, fixture oracles, or test-only runtime flags. The production JS should expose no test hooks and should not inspect C internals beyond the narrow exports its example C bridge intentionally provides.

Do not copy the whole 1,600-line test host into a second product file: that creates two subtly different runtime hosts. Move stable behavior behind a small production module and make the browser test harness attach its probes through a separate adapter. If extraction costs more than the player slice can justify, start with one narrowly scoped player module and have the qualification harness consume that same module from the first change; do not ship a test page and relabel it as a product.

The player remains a thin example/reference host, not an account system, ROM library, game catalogue, cloud service, or universal frontend. The public SDK remains the core/host boundary. Do not add profile or core support in this milestone: bind the current Muhtari v0.12.0/API 8 NTSC/PAL package and its exact configuration identities.

## Startup, data flow, and lifecycle

1. Serve HTML, JavaScript, and the generated `.wasm` from one stable HTTP origin. Do not open the app with `file://`: browser Wasm is fetched asynchronously, and browsers do not give Emscripten code arbitrary local filesystem access. Emscripten calls for compiled exports must wait until runtime initialization; return a visible loading/ready/error state instead of enabling controls early. Serve `.wasm` as `application/wasm` so streaming compilation works. [Emscripten WebAssembly and web-server guidance](https://emscripten.org/docs/compiling/WebAssembly.html), [Emscripten API limitations](https://emscripten.org/docs/porting/guidelines/api_limitations.html)
2. Let the user choose one local `.a78` via the native file input. Treat `accept=".a78"` as a picker hint, not validation. Check one file, nonzero size, the existing 1,048,704-byte profile limit, selected-profile identity, and core load result before copying bytes into Wasm memory. Keep the chosen content in memory only; do not upload it, store its bytes/name/path, or put the filename into HTML with `innerHTML`. The HTML standard exposes user-selected `File` objects and a deliberately synthetic `fakepath`, not an arbitrary path API. [WHATWG file-upload input state](https://html.spec.whatwg.org/multipage/input.html#file-upload-state-(type=file))
3. Start audio only from the user's explicit Start action. Create or resume `AudioContext` in that trusted gesture, check the exact 48 kHz context result, and do not advance the guest until it is running. Surface a retryable error if browser policy or device interruption suspends it. Chrome documents that an AudioContext created before interaction is suspended and must be resumed after interaction. [Chrome autoplay policy](https://developer.chrome.com/blog/autoplay)
4. Keep the existing rational frame cadence, queued PCM path, key-release-on-blur behavior, and single lifecycle owner. On hide/pagehide, pause guest advancement, clear held input, and retire queued audio. Resume only after an explicit user action. On Stop, invalidate pending animation-frame generations before cancellation, release input/audio resources, call the C bridge's destroy once, clear the canvas and selected file, and allow a clean reopen. No worker/thread pool is needed for the current profiles; adding pthreads would also introduce cross-origin isolation headers and deployment requirements without evidence of a need.
5. Keep the current battery-save behavior only for the exact NTSC identity. It stores the public battery-media payload and identity metadata, not the selected ROM. Bind a row to content digest, core/build, LibFuturo build, API/behavior revision, profile/configuration, media identity/extent, envelope version and host revision. Refuse mismatched, corrupt, stale, concurrent, or oversized rows without silent replacement; make delete explicit and limited to the selected game's row. Preserve the current no-save path after a refusal. PAL save controls remain unavailable. Do not add machine snapshots or migration.

## Origin, server, and security posture

Use a small Node built-in static server for the local example (Node is already part of the project’s test environment); avoid adding Express/Vite or a web framework just to serve a few files. Bind only to loopback, use a documented fixed port so same-origin saves survive relaunch, validate the expected Host, allow only `GET`/`HEAD`, map an explicit set of generated files, prevent path traversal/symlink escape, disable directory listing, return the correct Wasm MIME type, and set `X-Content-Type-Options: nosniff`. Serve only the generated player output, never the repository root. Do not expose an upload, RPC, or arbitrary filesystem endpoint. `localhost` and `127.0.0.1`, or differing ports, are different origins and therefore have different browser storage; document the chosen URL. Browser storage is origin-scoped. [IndexedDB API](https://developer.mozilla.org/en-US/docs/Web/API/IndexedDB_API), [same-origin storage](https://developer.mozilla.org/en-US/docs/Web/Security/Defenses/Same-origin_policy)

Keep all scripts, styles, and fonts local; avoid analytics, remote CDNs, telemetry, and unnecessary fetches. Externalize the current inline `Module` bootstrap so the page can use a restrictive response-header CSP. Start by testing a policy along these lines against the exact built output:

```text
default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; connect-src 'self';
style-src 'self'; img-src 'self'; font-src 'self'; object-src 'none';
base-uri 'none'; form-action 'none'; frame-ancestors 'none'
```

Keep `'unsafe-eval'` and `'unsafe-inline'` out unless an observed build requirement proves one necessary and the scope is reviewed. CSP distinguishes `'wasm-unsafe-eval'` (WebAssembly compilation) from `'unsafe-eval'` (general string-to-JavaScript evaluation). If Emscripten startup requires a broader policy, first remove inline bootstrap/test scripts and identify the exact generated code path; do not cargo-cult a permissive test-server policy. [CSP `script-src` and Wasm](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy/script-src), [Chrome CSP guidance](https://developer.chrome.com/docs/privacy-security/csp)

IndexedDB data is best-effort by default, scoped to the origin, and removable by users or browser storage pressure. Do not request persistent storage in this first player. Describe saves as local to this browser profile and origin; they are not encrypted, backed up, synced, crash/power-loss durable, or portable to another browser/origin. Same-origin JavaScript can read the save payload, so a compromised player origin compromises it. This is a trust boundary, not a sandbox. [WHATWG Storage Standard](https://storage.spec.whatwg.org/), [MDN storage quotas and eviction](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria)

The browser sandbox contains ordinary web code from the operating system; it does not isolate the emulator core from its JavaScript host or make an in-process core crash-safe. The existing `--no-sandbox`, `--disable-gpu`, and `--disable-dev-shm-usage` flags in the Linux headless test route are test-container accommodations, not product launch settings, sandbox evidence, or GPU qualification. Keep the Wasm core and host in one browser page and make no crash-isolation claim.

## Dependencies and build identity

- Keep the production runtime dependency set at zero beyond the pinned Emscripten/Muhtari package and browser platform APIs. Use semantic HTML, CSS, Canvas 2D, Web Audio, the File API, and IndexedDB.
- Reuse the existing CMake-installed `libfuturo::web` target and exact source/profile identity checks. Build the example from an installed/relocated prefix rather than reaching into the checkout or internal adapter sources.
- Keep the current Linux/amd64 headless route as a fast package/browser regression. Add a separate pinned Chrome for Testing macOS arm64 route for this outcome; record exact Chrome artifact/version, LibFuturo/Core/package, profile/configuration, Wasm and served asset digests, OS/architecture, local origin, and scenario results. Chrome for Testing publishes platform-specific test binaries and is intended for automation rather than regular user browsing. [Chrome for Testing](https://developer.chrome.com/docs/automation-and-testing/chrome-for-testing), [Chrome for Testing downloads](https://developer.chrome.com/docs/automation-and-testing/download-test-binaries)
- Make the local visible Chrome-on-macOS user journey a required qualification outcome. Existing headless Linux evidence cannot substitute for this OS/browser row, and a successful Wasm compile cannot substitute for running the visible app.
- Keep no-argument canonical checks and exact-source/relocated-consumer denial of checkout/build/staging paths. The current browser script rejects dirty source and builds a committed snapshot; preserve exact tested-source evidence and do not claim hosted qualification until an authorized remote ref actually contains that exact commit and workflow.

## Alternatives rejected

| Alternative | Reason to reject for this milestone |
| --- | --- |
| Ship `tests/web-consumer/consumer.html` unchanged | It embeds harness outcome flags, test-only diagnostics, failure injection, and test fixture behavior. That would make test machinery the product contract. |
| Open `index.html` from disk | Emscripten Wasm fetch/compile and browser storage need a real origin; `file://` does not provide the selected browser-host contract. |
| Add React/Vite or a hosted backend | The page has one profile selector, a file picker, a playfield, and lifecycle controls; a framework or server adds supply-chain and maintenance surface without an evidenced capability gap. |
| Upload game files or persist original ROM bytes | The current host does not need a server, library, or replay feature. Keeping user-selected files local avoids content custody and licensing scope. |
| Use browser autoplay flags or `--no-sandbox` in the app | Those bypass user-gesture or browser safety behavior instead of qualifying the actual product path. |
| Resume Firefox v2.2 while doing this work | Firefox has an explicit one-attempt stop and unqualified requirements. Chrome on macOS is a distinct support row and can proceed independently. |

## Adversarial review: required failure cases

1. A zero-byte, oversized, wrong-format, malformed, profile-mismatched, or adversarially named file is refused before start. It is never sent to a server; filenames are inserted only as text.
2. A corrupt, identity-mismatched, old-build, stale-revision, concurrent, or quota-failing IndexedDB row never silently overwrites newer state. Starting without persistence is explicit, and delete affects only the selected identity.
3. Stop while file read, `AudioContext.resume()`, or an animation-frame callback is pending cannot revive a destroyed session or write old media. Test generation invalidation and exactly-once destroy.
4. Backgrounding, pagehide/back-forward-cache restoration, audio interruption, pause, and reopen cannot advance unnoticed, stick a key, leak queued PCM, or restore a session without a user action.
5. CSP, MIME, Wasm initialization, offline/missing assets, and local-server refusal fail with an actionable page state and no partial guest advancement.
6. A malicious same-origin script can read the battery-save row. Do not claim encryption or confidentiality; avoid third-party executable code and don't store original game bytes or paths.
7. Clearing site data, using private mode, changing the local port, or changing future deployment origin can make saves unavailable. Tell the user saves are browser-local and best-effort; do not auto-delete old-origin data or claim migration.

## Confidence and open implementation questions

**High confidence:** existing package boundary, profiles, file-size bound, Web Audio activation, lifecycle checks, save identity, and Linux Chrome evidence are directly present in the repository. Emscripten asynchronous startup/MIME, Chrome's audio-gesture policy, file-input mediation, CSP Wasm permission, and best-effort storage behavior are documented by official sources.

**Open for the phase plan (not reasons to broaden milestone scope):** determine whether the smallest extraction point is shared JavaScript host module plus test adapter or a compact example host that tests consume; verify the chosen CSP against generated output; choose an exact Chrome for Testing macOS arm64 artifact; verify the fixed local server origin and headers; and decide whether the first product surface retains the current NTSC save controls as-is or exposes a smaller explicit save explanation. No evidence currently justifies a frontend framework, worker threads, public hosting, Firefox/Safari, or another profile/core.

## Sources

- [Emscripten: Building to WebAssembly](https://emscripten.org/docs/compiling/WebAssembly.html)
- [Emscripten: API limitations](https://emscripten.org/docs/porting/guidelines/api_limitations.html)
- [Chrome: Autoplay policy](https://developer.chrome.com/blog/autoplay)
- [WHATWG: HTML file-upload state](https://html.spec.whatwg.org/multipage/input.html#file-upload-state-(type=file))
- [WHATWG: Storage Standard](https://storage.spec.whatwg.org/)
- [W3C: Indexed Database API 3.0 draft](https://w3c.github.io/IndexedDB/)
- [MDN: IndexedDB](https://developer.mozilla.org/en-US/docs/Web/API/IndexedDB_API)
- [MDN: Storage quotas and eviction](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria)
- [MDN: CSP `script-src` and WebAssembly](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy/script-src)
- [Chrome: Content Security Policy](https://developer.chrome.com/docs/privacy-security/csp)
- [Chrome for Testing](https://developer.chrome.com/docs/automation-and-testing/chrome-for-testing)
