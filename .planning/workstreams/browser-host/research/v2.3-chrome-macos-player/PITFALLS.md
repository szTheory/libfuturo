# Browser Player Pitfalls

**Project:** LibFuturo browser-host v2.3 proposal

**Researched:** 2026-11-20
**Target:** A visible Chrome-on-macOS arm64 reference player backed by the public LibFuturo WebAssembly consumer.

## Finding that changes the scope

The existing browser consumer is an excellent qualification harness, but its API 8 Muhtari profiles expose directions and Button 1 only. They do not expose Button 2, console Reset or Select. The native macOS player's API 7 `muhtari-ntsc-v1` route has two-button ProLine controls plus Reset and Select. Treating the existing API 8 page as a general A78 player would create a misleading product claim.

| Route | Reuse | Player value | Cost and limits |
|---|---|---|---|
| Productize the existing API 8 package | Reuses Muhtari v0.12.0, NTSC/PAL profiles, existing browser lifecycle and IndexedDB save qualification. | Fastest visible browser slice. | One-button input only; no Reset/Select. NTSC diagnostics and PAL have different restricted controls; this is not macOS A78 parity. |
| Add an API 7 web package and player | Reuses the exact API 7 core/profile and controls already used by the Mac player. | More useful for A78 content needing both fire buttons; can expose Reset and Select under the existing profile contract. | Requires a separate Emscripten package/identity, relocated consumer proof, and browser qualification. It is NTSC-only and the default API 7 configuration does not provide battery-media persistence. |

**Recommendation:** Since the user approved a *player*, lead with a small feasibility/consumer slice for the exact API 7 route, then productize that route if it passes. Keep the first browser player limited to A78 NTSC and clearly document that game compatibility remains bounded by the selected profile/core. Do not add a JavaScript-side Button 2 mapping that the selected public profile rejects. If the API 7 build proves disproportionate, API 8 is a valid fallback only as an explicitly one-button NTSC/PAL player/demo; it must not be represented as the same capability set.

The code supports this distinction: [Muhtari profile contract](../../../../../docs/muhtari-profile.md) records API 7's `0x3F3F3` default input mask and API 8's restricted profiles; [browser host guide](../../../../../docs/browser-host.md) records the current API 8 package; the current feature tests and test page live under `tests/`, not in a user-facing example. Browser-host v2.2 remains stopped at its Firefox feasibility attempt. A Chrome-on-Mac outcome is a separate target and must not retry Firefox.

## Critical pitfalls

### 1. A compile is not a browser player

Emscripten output has a JavaScript runtime and a separate Wasm artifact, and startup is asynchronous. Calling exports before the runtime-ready callback races module compilation. A locally opened HTML file also does not exercise the same origin, fetch, MIME or storage behavior as a served page.

**Prevention:** Build from the digest-pinned Emscripten SDK, install and relocate the package, link a consumer that has no checkout/build-tree access, and serve the exact generated artifacts over a loopback HTTP origin. Verify the `.wasm` response uses `application/wasm`; await runtime readiness before enabling Start. Emscripten's deployment guidance also calls out CSP, origin/storage, background-tab behavior, and different device-pixel ratios as web-specific test concerns. Do not use `file://` success or a compile-only result as browser acceptance.

### 2. Linux headless Chrome does not qualify visible Chrome on a Mac

The existing eight-scenario route runs Chrome Headless Shell inside a Linux/amd64 SDK container. It proves useful browser-host behavior, but not a visible macOS Chrome session, Mac window/device-pixel behavior, or the new page's interaction with a local user profile.

**Prevention:** Add one exact macOS arm64 row using an isolated Chrome for Testing profile and a visible/headful browser execution for the user journey. Record the Chrome build, macOS architecture/version, source and package identities, served artifact digests, fixture identity and scenario results. Keep the current Linux headless route as regression coverage. Chrome for Testing is specifically distributed for automation, is available per platform from Google's dashboard, and is distinct from a user's normal Chrome installation; pin its version and artifact digest rather than downloading `stable` during every run. Do not infer Safari, Firefox, mobile, GPU or all-Chrome-version support from this row.

### 3. Audio may be valid PCM but remain silent in the browser

Chrome can create an `AudioContext` in the `suspended` state before a user gesture. A correct C PCM oracle or a connected Web Audio graph does not prove that autoplay policy has allowed playback, and neither proves audible output from physical speakers.

**Prevention:** Create or resume audio directly inside the explicit Start gesture, observe `AudioContext.state`/`statechange`, and report an actionable blocked-audio state. Keep exact PCM assertions and Web Audio graph evidence separate from physical-audibility claims. A user-initiated Start/mute control should remain available after a blocked or interrupted context.

### 4. Game keys can trap the user or interfere with browser controls

Global key handlers can consume keys while a file input, profile selector or button is focused; a held direction can stay stuck after focus loss; and character shortcuts can conflict with browser or assistive-technology behavior. This is especially damaging in a player where the canvas itself is keyboard-focused.

**Prevention:** Capture game keys only while the playfield is explicitly focused and a session is running. Keep browser navigation and form controls usable; show the mapping next to the playfield; give all controls names and visible focus; provide a keyboard path to leave the playfield; clear held input on blur, hidden-tab, pause and stop. Use the actual profile input mask to validate controls. Follow WCAG 2.2 keyboard operation, no-keyboard-trap and visible-focus criteria. Test the same flows in the accessibility tree; do not claim full WCAG conformance from a small control check.

### 5. Local content and browser saves have different privacy and durability semantics

Selecting a local file does not imply that it is uploaded, but logging its path/name, copying all bytes to storage or silently persisting content would change that expectation. Browser IndexedDB is origin- and profile-bound, user-clearable, and can be unavailable or evicted. The existing API 8 browser battery flow is an exact diagnostic-save route; it is not a generic save service and does not make API 7 battery saves available.

**Prevention:** For an API 7-first player, keep selected game bytes in session memory, do not upload them, and do not add IndexedDB to this milestone. Explain that the current default API 7 profile has no exposed persistent battery save. If the API 8 fallback is chosen, keep its existing exact core/build/profile/content identity checks, selected-only deletion and refusal semantics; label IndexedDB as local, best-effort storage and state that the file must be reselected after reload. Do not claim encryption, sync, backup, crash recovery, migration or machine snapshots.

### 6. Session teardown can race with animation and audio callbacks

Page hide, stop, file replacement and audio callbacks can interleave. A stale callback may advance a destroyed Wasm instance, leave a key pressed, or enqueue audio after the session is gone. A visible tab switching away may also throttle animation frames.

**Prevention:** Keep a serialized host lifecycle with one stop/destroy path; invalidate scheduled callbacks before destroying the core; clear input on focus/visibility transitions; suspend/discard browser audio queues on pause/retirement; and test stop/reopen plus hidden/visible transitions. Preserve the existing exact-once destruction and no-catch-up behavior. Do not treat a successful first frame as lifecycle proof.

### 7. Canvas pixels do not establish general visual fidelity

Indexed-color emulation pixels must be mapped to a palette and scaled without interpolation. The current test oracle is generated content; it does not establish broad title compatibility, calibrated colors or GPU rendering.

**Prevention:** Keep the native-resolution image backing store independent from CSS size, use nearest-neighbor presentation, preserve aspect ratio, and check browser zoom/window resize and `devicePixelRatio`. Test exact generated pixels plus representative user-visible layout, but document the palette as approximate and do not claim arbitrary-game or hardware fidelity.

### 8. Test flags can become accidental production security claims

The existing headless route uses flags such as `--no-sandbox` and `--disable-gpu`; those exist for a controlled test container. Copying them into launch guidance or a shipped browser wrapper would weaken browser protections or imply GPU behavior that was not measured. Serving test artifacts is also not a public website deployment.

**Prevention:** Keep qualification-only launch flags in the test script. The first player outcome should be a local static example served from loopback, with a documented command and no external runtime service. Public hosting, domain/CSP policy, content delivery, user support, and publication are a separate later decision and exact-artifact release gate.

## Build and verification sequence

Use the quickest check that can falsify the route before the long browser suite:

1. Syntax/consistency checks and compile the changed API adapter/consumer object with the exact Emscripten toolchain.
2. Build the exact pinned core/package and inspect its identity and input mask.
3. Install, relocate, and run the public consumer with checkout/build/staging access denied.
4. Run one decisive browser scenario first: profile identity, first generated frame, key release/focus-loss, start-gesture audio, and clean stop/reopen as applicable.
5. Run the full macOS visible Chrome acceptance route and the unchanged canonical Linux headless Chrome eight-scenario regression.

The existing `scripts/check-browser-package.sh` has compile/package/consumer/single-scenario modes, but those focused diagnostic modes do not replace the complete Linux qualification. Extend the route without turning a fast green subset into full acceptance. Keep the first failure stage and a short progress sentinel so a hung browser or supervisor is diagnosable; one corrected retry is appropriate only after a concrete harness/environment cause, never as an automatic retry.

## Evidence and support boundary

Bind every pass to the LibFuturo source commit, exact Muhtari release/source, API/profile/configuration, Emscripten SDK image, installed package and consumer digests, fixture/license/oracle, Chrome for Testing artifact/version, macOS version/architecture, served origin, and scenario outcomes. Local macOS browser evidence and hosted Linux headless evidence are separate rows. A hosted run still requires the tested commit to be on an authorized remote ref that contains the selected workflow. If that exact binding is unavailable, preserve it as pending and continue local work; do not claim the local run is hosted evidence.

Keep browser-host v2.2's stopped Firefox attempt and unqualified requirements preserved. Do not relabel v2.2 complete, retry Firefox, weaken its acceptance, or let a v2.3 Chrome result qualify Firefox. Do not claim a public release, broad browser support, general A78 game compatibility, physical audibility, upload privacy, GPU performance, durable saves, or machine-state portability from this milestone.

## Official and project sources

- [Emscripten: Building to WebAssembly](https://emscripten.org/docs/compiling/WebAssembly.html) — separate Wasm artifact and asynchronous startup.
- [Emscripten: Deploying Emscripten Compiled Pages](https://emscripten.org/docs/compiling/Deploying-Pages.html) — MIME type, origin/CSP/storage, background tabs, device-pixel ratio and resize checks.
- [Chrome: Autoplay policy](https://developer.chrome.com/blog/autoplay) — user gesture/resume behavior for Web Audio.
- [Chrome for Testing downloads](https://developer.chrome.com/docs/automation-and-testing/download-test-binaries) and [Chrome for Testing](https://developer.chrome.com/docs/automation-and-testing/chrome-for-testing) — platform-specific pinned automation browser artifacts.
- [W3C WCAG 2.2](https://www.w3.org/TR/WCAG22/) — keyboard operation, no keyboard trap, character shortcuts and visible focus.
- Project evidence: [Muhtari profile contract](../../../../../docs/muhtari-profile.md), [browser host guide](../../../../../docs/browser-host.md), [browser package route](../../../../../scripts/check-browser-package.sh), and [browser qualification harness](../../../../../tests/browser/cdp.mjs).

**Confidence:** High for the repository-specific profile masks, existing scenario boundary and stopped Firefox status because they are stated in local source/docs; medium for browser/runtime recommendations cross-checked against current official documentation. Whether the API 7 core compiles and passes a relocated Emscripten browser consumer remains unproven and should be the first feasibility gate.
