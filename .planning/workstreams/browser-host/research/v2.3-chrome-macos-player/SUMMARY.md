# v2.3 Browser Player Research Summary and Decision Memo

**Project:** LibFuturo browser host
**Candidate:** First user-facing browser player, qualified in visible Chrome on macOS arm64
**Researched:** 2026-11-20
**Recommendation:** First prove and package the existing API 7 `muhtari-ntsc-v1` default profile for WebAssembly, then make that the initial browser player. Keep v2.1's API 8 Linux Chrome qualification as regression evidence and v2.2's Firefox one-attempt stop unchanged.

## Executive Summary

The browser workstream has a qualified API 8 test consumer, not a user-facing player. Its NTSC configuration is a battery diagnostic with directions and Button 1, and its PAL route also lacks Button 2, Reset, and Select. Re-labeling that page as an ordinary A78 player would overstate the supported controls. The existing native Mac player already uses API 7's standard NTSC default, which exposes two-button ProLine controls on both ports plus console Reset and Select. That profile is the better first browser-player contract, even though it requires a new API 7 Web package identity and qualification path.

Make API 7 feasibility the first hard gate. Muhtari v0.10.0 at `d5fd241e3f4d701d73867cc2e465c56a6fe6793d` appears suitable for Emscripten: its embedded core is C17/static and declares no external core libraries, but no API 7 Web package has been built here. Use the existing digest-pinned Emscripten environment to build, install, relocate, and link a downstream consumer before investing in the player UI. If this gate fails after a focused diagnosis, the explicit fallback is an API 8 diagnostic/demo route with its one-button limitation stated plainly; it is not equivalent to the recommended standard-control player.

Keep v2.3 NTSC-only, local-first, and non-persistent. A user-selected `.a78` stays in session memory and is never uploaded or stored by the page. Start audio from the explicit Start gesture, wait for asynchronous Wasm initialization, and serve the exact artifacts from a stable loopback HTTP origin. The final evidence must include a visible pinned Chrome for Testing run on macOS arm64 and the unchanged Linux/amd64 API 8 eight-scenario regression as a separate row. Neither row establishes Firefox, Safari, public hosting, arbitrary-title compatibility, physical speaker output, or broad platform support.

## Decision: API 7 Player vs API 8 Diagnostic Route

| Decision factor | API 7 `muhtari-ntsc-v1` (recommended) | Existing API 8 route (fallback) |
|---|---|---|
| User promise | Standard NTSC controls: directions, Button 1 and Button 2 on both ProLine ports, plus Reset and Select. It aligns with the existing Mac player's A78 generation. | Existing package offers NTSC/PAL, but its exposed profiles provide directions and Button 1 only. NTSC is specifically the HSC/SaveKey battery diagnostic configuration. |
| Product value | A more useful first player for ordinary A78 input needs, with capabilities advertised by the selected public profile. | The fastest way to make the current harness visible, but a weak general-player experience. It should be called a one-button diagnostic/demo, not ordinary A78 play. |
| Cost | New API 7 Emscripten package identity, API-specific profile metadata/consumer checks, relocated consumer proof, and a distinct browser row. The CMake Web build currently rejects API revisions other than 8. | Reuses the current API 8 package, player-adjacent host behavior, PAL profile, eight Linux Chrome scenarios, and NTSC IndexedDB qualification. Still needs a real product page and macOS browser qualification. |
| Capability limits | NTSC only; no API 7 browser battery saves or snapshots in this scope. | NTSC/PAL remain distinct, restricted profiles; the NTSC diagnostic save is an exact-profile feature, not a general save system. |
| Decision | Select when the exact API 7 package and relocated consumer feasibility gate passes. | Use only as the declared contingency if API 7 proves infeasible or disproportionate. Do not silently substitute it while retaining the API 7 product promise. |

The deciding question is end-user usefulness, not minimum code churn. Existing API 8 work remains valuable qualification evidence and should be preserved, but the test harness's successful Linux behavior does not make its profile a good default player contract. The API 7 feasibility concern is real and unmeasured, so settle it with a cheap exact-toolchain probe before implementing UI around it.

## Key Findings

### Existing package and evidence

- Browser-host v2.1 locally passed all eight attempt-one scenarios for the relocated Muhtari v0.12.0/API 8 package in Chrome for Testing on Linux/amd64. This includes its API 8 NTSC/PAL, lifecycle, audio-graph, and NTSC battery-save journey. It does not qualify visible macOS Chrome or a shipped player page.
- The current page at `tests/web-consumer/consumer.html` is a test harness: it includes result flags, profile selector, test reporting, and API 8 save controls. It demonstrates useful patterns for local file selection, visible status, focus, lifecycle, and canvas presentation, but should not ship unchanged.
- Browser-host v2.2 remains stopped after one Firefox feasibility attempt: a trusted-input assertion failed; inspection found the harness sent pointer and keyboard actions in parallel, and a local ordering fix was regression-tested. The browser attempt was not repeated; HOST-10/VERIFY-05 remain unqualified. v2.3 must not retry Firefox, call the stop resolved, or use Chrome evidence as Firefox support.
- The rolling [product roadmap](../../../../PRODUCT-ROADMAP.md) currently lists a Linux profile-aware native host as the Immediate macOS-player successor and browser expansion in Near. This v2.3 decision memo recommends promoting the browser player only after the project-wide milestone ranking explicitly compares active workstreams; it is a deliberate candidate change, not an already-recorded roadmap decision. The roadmap's Immediate/Near/Mid/Long ordering needs refresh at milestone selection.

### API 7 Web feasibility and package shape

- Exact candidate: Muhtari v0.10.0, API 7, source commit `d5fd241e3f4d701d73867cc2e465c56a6fe6793d`; profile `muhtari-ntsc-v1`; default configuration `muhtari-ntsc-joystick-default`.
- API 7 defaults to NTSC, two-button ProLine devices on both ports, HSC/expansion off; its input contract includes Reset and Select. Content is capped at 1,048,704 bytes. Its default profile has no in-memory media copy/import, so v2.3 should not expose persistent game-save UI or IndexedDB.
- API 7 Emscripten feasibility is plausible, not demonstrated. The embedded upstream CMake produces a C17 static core and skips its runner/libretro/tests; no third-party core library is declared. Emscripten documents CMake cross-builds and static archives. The current LibFuturo Web target is intentionally API-8-only, and its generated package/consumer assume the API 8 NTSC/PAL set.
- The smallest proof should use the pinned `emscripten/emsdk:7.0.0` image on `linux/amd64`: build the exact API 7 core and adapter, install into a clean prefix, relocate it, and link a tiny downstream consumer with checkout/build/staging access denied. Confirm the Emscripten compiler and archiver are used after Muhtari's embedded `project()` call. This proves package portability and public consumer linkage, not browser behavior.
- Keep revision-specific public package identity explicit: API 7, exact source/build identity, and only `muhtari-ntsc-v1`. Do not merge API 7 and API 8 identities or assume the API 8 PAL/save/snapshot paths apply. Build the player against the installed package contract, not the repository's private adapter implementation.

### Player host and UX/security boundaries

- Put the user-facing reference app under a product/example path (for example `examples/web-player/`), separate from `tests/`. Share stable production host code with the browser test harness through a narrow test adapter where that is genuinely simpler; do not copy the roughly 1,600-line harness or ship its failure injections, result elements, or test globals.
- Use plain HTML, CSS, Canvas 2D, browser File/Web Audio APIs, and a small C bridge. No framework, bundler, IndexedDB wrapper, server framework, service worker, or additional runtime dependency is justified for this one-page route. Keep the existing Node built-in automation/server approach unless a measured requirement defeats it.
- Offer one labeled native file picker for `.a78`; validate nonempty size/profile/load result, keep bytes in memory for the session, and show an accessible refusal/retry state. Do not upload or persist the file, filename, or path; do not use commercial ROMs as fixtures. A generated fixture validates a defined route only and must not be presented as arbitrary-title compatibility.
- Wait for the Emscripten runtime-ready signal before enabling play controls. Serve HTML/JS/Wasm over a stable loopback HTTP origin, with `.wasm` as `application/wasm`; do not qualify via `file://`. Avoid exposing the repository root, directory listing, upload endpoints, or arbitrary filesystem access. If API 8 fallback saves are ever used, their storage is origin/profile-bound and best-effort; that contract is outside the API 7 player.
- Create or resume `AudioContext` from the explicit Start action and show an actionable state when it is suspended/interrupted. Keep video/input usable if audio cannot start, if the API permits. Assert PCM and graph routing separately from physical audibility; browser automation cannot prove sound reached the speakers.
- Map arrows, Z/Space, and X to the profile's actual direction and two fire buttons; expose Reset/Select with documented, profile-accurate keys. Capture game keys only while the playfield is focused and the session runs. Preserve normal form/browser keys, visible focus, a way to leave the playfield, and held-key clearing on blur, hidden page, pause, stop, and teardown.
- Use semantic native controls and a polite live status region. Qualify keyboard operation, no trap, focus visibility, accessible control names, 320 CSS-pixel width/200% zoom reachability, and an accessible description of playfield controls. Do not claim that an ARIA label makes arbitrary game imagery screen-reader accessible or claim full WCAG conformance from this scoped review.
- Keep one lifecycle owner. Stop/reopen, pending file-read/audio/frame callbacks, tab hide/restore, and stale callbacks must not revive a destroyed session, advance silently, strand input, or enqueue old audio. Avoid workers/threads; they add cross-origin-isolation and deployment constraints without a demonstrated need.

## Recommended Smallest Phase Sequence

### Phase 1 — API 7 Web package and relocated consumer feasibility

**Outcome:** the pinned API 7 core and LibFuturo adapter build as WebAssembly, install and relocate with a distinct exact API 7 package identity, and link/run the public consumer without access to checkout/build/staging paths. Add only the profile and package machinery needed for API 7; retain API 8 package behavior and its route.

**Early falsification:** run syntax/contract checks and compile the changed adapter/consumer object first; then perform the exact pinned Emscripten archive/package/install/relocation probe. Verify exported profile/config identity, API 7 input mask and no media/snapshot capabilities at the public boundary. A focused failure is diagnosed at its first failing stage before any broader route.

**Acceptance boundary:** package build under pinned emsdk linux/amd64; exact identity and declared profile; installed relocated public consumer links and executes; no private checkout/build/staging dependency. Do not count a successful archive or CMake configure alone as browser qualification.

### Phase 2 — API 7 local player and browser qualification

**Outcome:** a small static, user-facing NTSC player serves the installed API 7 consumer, provides profile-accurate two-button controls and session lifecycle, then passes the full visible Chrome-on-macOS arm64 route and aligned evidence/guidance. The existing Linux/amd64 API 8 Chrome eight-scenario route remains unchanged and is run as a separate regression row.

**Acceptance boundary:** exact-source/artifact identity; generated fixture plus refusal/boundary cases; visible pinned Chrome for Testing mac-arm64 under an isolated temporary user-data directory; stable loopback origin and correct Wasm MIME; async runtime-ready state; user-selected local file with no upload or persistent content; Start-gesture WebAudio activation/state; rendered frame and accurate controls; keyboard focus and release; pause/stop/reopen and hidden-page cleanup; no-save disclosure; status/accessibility checks at narrow width and zoom. Keep Linux API 8 regression and macOS API 7 player results as separate rows with separate profile claims. Publish no website or release from this milestone unless a separate exact artifact/release gate is established.

## Fallback and Adversarial Pass

If the API 7 compile/install/relocated-consumer gate exposes a concrete compiler, archiver, CMake export, or public-link incompatibility, first isolate the failure and fix only in-scope causes. If the exact API 7 route remains infeasible or disproportionate, fall back to a productized API 8 diagnostic/demo using its existing API 8 identities and accurately limited controls. Explicitly disclose one-button input and the NTSC HSC/SaveKey diagnostic configuration; do not map a nonexistent Button 2, Reset, or Select in JavaScript, and do not call it equivalent to the standard A78 player. Preserve API 8 PAL only if it can be presented as its distinct restricted profile. Keep API 7 as unqualified rather than describing the fallback as API 7 parity.

The strongest argument for API 8 is lower delivery risk: its package, profile selector, Linux route, and save lifecycle already exist, and it would minimize package changes. That is appropriate if the product goal is “make the existing diagnostic browser route visible quickly.” It is weaker for the stated goal of a player: the main API 8 NTSC profile intentionally represents HSC/SaveKey diagnostics and only accepts one fire button, while the standard API 7 profile already matches the native Mac player's expected input. The extra package work buys a materially better user contract and remains bounded to one profile.

Challenge the API 7 choice as well: the CMake API-8 guard and API-8-centric test assumptions may make the conditional package path larger than current source reading suggests. Therefore keep the gate before UI investment; do not assume API 7 compile success or treat a browser compile as runtime proof. If the API 7 consumer passes but the visible browser route fails, diagnose the browser-specific cause rather than immediately downgrading the product; only use API 8 fallback if the remaining blocker makes API 7 disproportionate and the weaker product promise is still useful.

Preserve v2.2's Firefox stop exactly on every branch. No Firefox rerun, retry, scenario skip, support claim, or reinterpretation is part of this work.

## Risks and Mitigations

| Risk | Mitigation |
|---|---|
| API 7 appears portable but fails under the exact Emscripten/CMake toolchain. | Put exact compile, install/export, relocation, and public consumer linkage first; inspect compiler/archiver selection and cross-compile checks. Keep API 8 fallback explicitly diagnostic. |
| API 7 and API 8 package/profile contracts get mixed. | Fingerprint API/profile/config/source identity in generated package metadata and evidence; keep API-version-specific consumers/tests and no API 8 PAL/save expectations in the API 7 player. |
| Test harness is shipped or duplicated. | Create a separate example/player boundary; keep probes and result reporting behind a test adapter that consumes the same production host module. |
| Local file handling changes into content custody. | Native picker only; session-memory bytes only; no upload, content persistence, filename/path logging, or bundled commercial content. |
| Audio appears successful but is blocked by autoplay/device state. | Start/resume in the explicit gesture; inspect state and provide retry/mute/error UI. Keep PCM/graph and physical output claims separate. |
| Async startup or stale callbacks create a ghost session. | Disable controls until runtime ready; one lifecycle owner; invalidate callbacks before destruction; test stop/reopen, hide/restore, pending start and key-release paths. |
| Player is unusable by keyboard or at zoom. | Semantic controls, visible focus/status, focused playfield key capture, no trap, responsive controls and focused accessibility checks; make no blanket conformance claim. |
| Browser origin/CSP/MIME differences invalidate local behavior. | Stable loopback HTTP origin, explicit static file map, correct `.wasm` MIME, local assets, restrictive CSP compatible with Wasm, and no `file://` acceptance. API 7 uses no browser save storage. |
| Research recommendation becomes an unjustified global priority due to `--ws`. | Re-rank active project workstreams at milestone selection. Treat `.planning/PRODUCT-ROADMAP.md`'s Linux native-host Immediate candidate as the current comparison, refresh the rolling horizons, and record why browser work is promoted or deferred. `--ws browser-host` routes artifacts only. |

## Confidence, Gaps, and Research Flags

| Area | Confidence | Notes |
|---|---|---|
| API 7/API 8 profile distinction | High | Repository profile contract, public consumer, and current browser page support the controls/save comparison. |
| Emscripten API 7 package feasibility | Medium-low until probed | CMake/source structure and official Emscripten docs make it plausible, but the exact package has never been built or linked here. This is the first decisive gate. |
| Browser policy and delivery constraints | Medium-high | Async Wasm, HTTP/MIME, Chrome autoplay, explicit file selection, and storage scope are documented in primary sources; exact macOS route remains unrun. |
| UI and security design | Medium-high | Native browser APIs and WCAG guidance are established; actual usability and generated output require the planned route. |
| Milestone priority against other workstreams | Medium | This memo supports API 7 over API 8 for a browser player, but root milestone selection must compare all currently executable project outcomes, not infer priority from this workspace. |

Open facts to resolve during planning: exact Chrome for Testing mac-arm64 artifact/version/digest; exact local port/origin; CSP against generated loader; whether a small production host extraction can serve the existing test adapter; final error/status copy and key choices; whether CI can run the macOS visible route without destabilizing existing Linux qualification. These are implementation choices unless evidence reveals a real scope/authority/cost gate. The Mac Chrome row is necessary for the visible user-facing claim; Linux API 8 remains a regression and is not substituted for it.

## Primary Sources

### Repository evidence

- [Project rolling roadmap](../../../../PRODUCT-ROADMAP.md) — current Immediate Linux-player proposal and browser qualification horizons.
- [Maintainer workflow](../../../../WORKFLOW.md) — cross-workstream ranking, bounded research, cheap preflights, dependency preference, and preserved stops.
- [Browser-host state](../../STATE.md), [current roadmap](../../ROADMAP.md), and [v2.1 archived roadmap](../../milestones/v2.1-ROADMAP.md) — existing API 8 evidence and stopped v2.2 boundary.
- [Browser host qualification guide](../../../../../docs/browser-host.md) — exact API 8 package and eight-scenario Linux Chrome boundary.
- [Muhtari profile contract](../../../../../docs/muhtari-profile.md) — API 7/API 8 identity, controls, media, and limits.
- [Current browser consumer page](../../../../../tests/web-consumer/consumer.html) — test-only UI and host patterns.
- API 7 [Muhtari CMake project](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/CMakeLists.txt) and [public header](https://github.com/szTheory/muhtari/blob/d5fd241e3f4d701d73867cc2e465c56a6fe6793d/include/muhtari.h) — exact candidate source shape and public API.

### Official browser, toolchain, and standards references

- [Emscripten: Building to WebAssembly](https://emscripten.org/docs/compiling/WebAssembly.html) and [Building Projects](https://emscripten.org/docs/compiling/Building-Projects.html) — async runtime, WebAssembly output, CMake, and static libraries.
- [Emscripten: Deploying Pages](https://emscripten.org/docs/compiling/Deploying-Pages.html) and [local web server FAQ](https://emscripten.org/docs/getting_started/FAQ.html#how-do-i-run-a-local-webserver-for-testing-why-does-my-program-stall-in-downloading-or-preparing) — HTTP origin and Wasm MIME.
- [Chrome for Testing downloads](https://developer.chrome.com/docs/automation-and-testing/download-test-binaries) — platform-specific automation browser artifacts; pin exact version and digest at implementation time.
- [Chrome autoplay policy](https://developer.chrome.com/blog/autoplay) — Web Audio activation after user gesture.
- [WHATWG HTML file-upload state](https://html.spec.whatwg.org/multipage/input.html#file-upload-state-(type=file)) and [W3C File API](https://www.w3.org/TR/FileAPI/) — user-mediated local file access.
- [W3C WCAG 2.2](https://www.w3.org/TR/WCAG22/) — keyboard operation, focus visibility, and accessible control expectations.
- [WHATWG Storage Standard](https://storage.spec.whatwg.org/) and [IndexedDB 3.0](https://www.w3.org/TR/IndexedDB/) — origin-scoped storage behavior relevant only to the API 8 fallback's existing save path.

**Overall confidence:** Medium-high for the recommended product contract and evidence boundaries; medium-low for the central API 7 Emscripten feasibility until Phase 1 runs. No package build, browser run, or tests were performed for this synthesis.
