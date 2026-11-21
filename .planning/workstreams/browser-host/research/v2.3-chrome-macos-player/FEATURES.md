# Browser Player Feature Landscape

**Project:** LibFuturo browser host
**Researched:** 2026-11-20
**Target:** A user-facing, visible Chrome player on macOS arm64
**Confidence:** High for current repository/profile facts; medium for browser policy details verified against current primary references.

## Product framing

The user-facing outcome is: a Mac user opens a browser page, selects an A78 file they already own, starts an NTSC session, sees a frame, hears Web Audio after the Start gesture, and plays with the supported keyboard controls. The first slice should be useful without claiming general compatibility, broad browser support, hosted release, or a universal player framework.

There is an important profile choice behind that promise. The current Emscripten package is API 8 only. Its NTSC row is `muhtari-ntsc-v2` with the `muhtari-ntsc-battery-diagnostic` configuration: the documented input mask is Button 1 plus directions, and the configuration adds HSC/SaveKey devices. The API 8 PAL row also lacks Button 2, Reset, and Select. The existing page is a qualification consumer under `tests/`, not a shipped player. Reusing it as a generic “play A78 games” product would overstate what this configuration offers.

**Recommendation:** make the first real browser-player slice use the already accepted API 7 `muhtari-ntsc-v1` default configuration through a new Emscripten package/consumer route. That profile provides a two-button ProLine on both ports, directions, and SDK-level Reset/Select; it is the better fit for ordinary A78 play and matches the Mac player’s A78 generation. It has no PAL route and no qualified browser battery-save path, so v2.3 should be NTSC-only and explicitly non-persistent. Keep the existing API 8 NTSC/PAL qualification and IndexedDB save route unchanged as a separate browser qualification product.

This recommendation has more build/package work than productizing the current API 8 harness. The current `LIBFUTURO_BUILD_WEB` option rejects any Muhtari API other than 8, and its exported package validates the API 8 pin/profile set. Start with a cheap, exact-source Emscripten API 7 package + relocated consumer compile and one visible Chrome session before building the UI around it. If that route is technically blocked or materially disproportionate, fall back to the current API 8 route but label it as a one-button diagnostic player, keep the HSC/SaveKey configuration clear, and do not imply two-button game support.

This is a product judgment inferred from the accepted reference-player goal and the documented input/configuration tables—not adopter telemetry. If fastest possible browser delivery outweighs common A78 controls, the API 8 fallback is viable as a bounded demo. If the milestone promises a browser player for normal A78 games, API 7 is the coherent default.

## Existing behavior and constraints

- Browser-host v2.1 already builds and relocates a Muhtari API 8 WebAssembly package with NTSC and PAL profiles; the pinned Linux/amd64 headless Chrome route checks eight scenarios, including rendering, input, lifecycle, audio graph behavior, and the NTSC battery-save/reload journey.
- `tests/web-consumer/consumer.html` already has a local `.a78` picker, NTSC/PAL selector, Start/Resume, Pause, Stop, save deletion, a keyboard instruction, focusable canvas, visible status, forced-colors styling, and test-only result reporting. It is not a product artifact: its page harness reports positive/mismatch scenarios and it lives under `tests/`.
- `docs/browser-host.md` limits current evidence to the exact generated fixture, package, profiles, and pinned headless Linux Chrome route. It makes no macOS Chrome, cross-browser, mobile, GPU, arbitrary-media, or physical-audio claim.
- Browser-host v2.2 is stopped at its single Firefox feasibility attempt. Keep the stop intact and do not retry Firefox as part of v2.3. Chrome on macOS is a distinct route.
- The standard API 7 default profile supports two-button controls on both ports, Reset, and Select, but current docs mark API 7 media copy/save and snapshots unsupported. The first API 7 browser player therefore must not show API 8 battery-save controls or promise save persistence.

## Table stakes for v2.3

| Feature | Why it is required | Scope / evidence |
|---|---|---|
| **One accurate profile and supported-content contract** | The UI must describe what it actually runs. | API 7 `muhtari-ntsc-v1`, default `muhtari-ntsc-joystick-default`, NTSC only. Use generated A78 fixtures for verification; allow users to choose their own `.a78` files; do not claim retail-title compatibility from fixture results. Show that saves, PAL, and unsupported boards/devices are not qualified. |
| **User-controlled local file selection and recovery** | A player needs a safe way to load content and recover from a refused file. | Use a labeled native `<input type="file" accept=".a78">`, explicit status text, and retry/replace flow. No automatic upload, directory scanning, path-based access, or bundled commercial ROM. Browser File API access begins with user selection; `File.name` does not expose the full path. |
| **Explicit Start action with real user-gesture audio startup** | Chrome can create/resume Web Audio in a suspended state before user activation. | Start/Resume creates or resumes the `AudioContext` directly in the button gesture. If audio remains unavailable, say so and keep video/input usable or offer retry/mute; do not silently report sound. Test the gesture path in real Chrome on macOS. |
| **Visible frame and profile-matched controls** | A user needs proof that the content started and a discoverable way to play. | Canvas with pixel-preserving scale; map arrows to directions, Z/Space to Button 1, X to Button 2, and document only implemented Reset/Select keys. Intercept game keys only while the playfield has focus; clear held keys on blur, hidden page, pause, and stop. Keep controls and focus indicator visible. |
| **Pause/resume, stop, and clean session lifecycle** | Tab changes and stop/reopen must not leave guest work or audio running unexpectedly. | Reuse existing serialized host lifecycle patterns; pause when the page becomes hidden, require an explicit Resume gesture, stop once, and allow a fresh file selection after stop/error. Avoid requiring fullscreen for the core play journey. |
| **Accessible control plane and status** | The form, controls, and failures must work for keyboard and assistive-technology users. | Native labeled controls; logical Tab order; visible focus; no keyboard trap; status messages announced through a polite live region; canvas gets an accessible name and a concise description of controls. At 320 CSS px and 200% zoom, controls remain reachable without horizontal page scrolling. Test the accessibility tree and keyboard path. Do not claim the game imagery itself is accessible to screen readers. |
| **Audio control and honest playback state** | User control of sound is expected, especially in a browser. | Add a labeled Mute/Unmute control if the existing graph permits a gain toggle without changing core output semantics. Keep PCM/oracle evidence distinct from speaker-output claims. Include an audio-disabled or resume-failed status. |
| **Responsive, browser-native presentation** | A desktop page should remain usable at narrow windows and zoom. | Keep system colors, strong focus outline, forced-colors support, readable labels, pixelated canvas scaling, no hover-only actions. Use semantic HTML and small CSS/JS rather than a new UI framework. |
| **Clear local-data and compatibility notice** | Local files and saves create privacy and durability expectations. | For API 7 v2.3, say: the selected file is read locally for the session; it is not uploaded; browser storage is not used for game saves in this milestone. A generated development fixture is test data, not a bundled game. |
| **Exact browser qualification record** | A visible Mac run is distinct from existing Linux headless evidence. | Bind the API 7 core/source, LibFuturo source, profile/configuration, Emscripten image/platform, fixture digest, served artifacts, Chrome version, macOS version/architecture, scenario results, and validator outcome. Keep Linux Chrome v2.1 regression evidence as a separate row. |

The WHATWG HTML Standard describes fallback content and focusable mappings for interactive canvas regions. WCAG 2.2 requires keyboard operation, no keyboard trap, visible focus, and text alternatives/names for controls. Apply those requirements to the player controls and status; the running game's arbitrary graphics are not meaningfully transcribed by adding an `aria-label` to the canvas.

## Differentiators to schedule after the first player works

| Follow-up | Value | Defer because |
|---|---|---|
| **API 8 NTSC/PAL profile selection in the product UI** | Adds the already qualified PAL browser route. | The current API 8 bundle is a different profile contract and has one-button/HSC/SaveKey limits. Keep its existing qualification separate until the product has clear user value for that route. |
| **IndexedDB battery-save UI** | Adds orderly-reload continuation for the API 8 diagnostic route. | Do not carry diagnostic-only persistence semantics into API 7; no API 7 battery-media support is documented. |
| **Fullscreen** | Uses more of a Mac display. | Useful, but the page is playable at normal size; add after keyboard focus, hidden-tab pause, and content lifecycle are reliable. If added, keep browser Escape exit and return focus behavior clear. |
| **Gamepad, remapping, second player, or custom key configuration** | Better play comfort and broader hardware. | Current API 7 profile already supplies keyboard-playable controls. New mappings/controllers need their own focus, connection, and profile-bound verification. |
| **Hosted public site / offline PWA** | Removes developer setup for users. | Adds origin, hosting, caching, release, and content-licensing concerns. v2.3 should prove a local static page on a stable localhost origin; do not treat a dev server as a public release. |
| **More browsers/OS, including Firefox and Safari** | Wider reach. | Each is a separate qualification tuple. Firefox v2.2 remains stopped; no retry or support claim follows from a Chrome-on-Mac result. |
| **Save import/export, cloud sync, accounts, library/catalogue, screenshots, shader catalogs** | Richer frontend. | Outside the small reference-player role; Playstead owns library and continuity work. Any save portability requires explicit identity and state-format rules. |

## Anti-features and common traps

- Do not call the API 8 diagnostic configuration a general A78 player without prominently disclosing its one-button/HSC/SaveKey contract.
- Do not combine API 7 and API 8 evidence into one “Muhtari works in browser” claim. The profiles, API revision, input capabilities, save behavior, package identity, and support evidence differ.
- Do not add a UI framework, router, cloud service, analytics, remote ROM repository, or File System Access API for a one-page reference player. A user-selected file input and small local host are enough.
- Do not make keyboard controls global. Arrow keys, Space, Z, and X can otherwise scroll the page or activate controls while focus is outside the game.
- Do not persist the original file bytes, name, or path as a convenience. The selected file should remain an in-memory session input. Do not imply IndexedDB is encrypted, confidential, durable, or synchronized.
- Do not report a rendered frame, graph-connected audio, fixture acceptance, or a successful local compile as broad game, speaker, platform, or browser support.
- Do not hide errors in console-only output, move focus without an understandable reason, auto-start audio, or make hover the only way to discover controls.

## Feature dependencies / first journey

```text
Open local static page
  -> choose .a78 file (user gesture; bytes stay in session memory)
  -> validate against API 7 profile and report refusal accessibly
  -> activate Start (user gesture resumes Web Audio)
  -> render frame + route focused keyboard input
  -> Pause/Resume or Stop; hidden-page transition pauses cleanly
```

No persistence node belongs in this API 7 first journey. A later API 8 page may retain the independently qualified IndexedDB flow, with its same-origin, same-browser-profile, reselect-after-reload, and user-clearable storage limits.

## API 7 vs API 8 product tradeoff

| Criterion | API 7 default (recommended player route) | API 8 diagnostic route (fast fallback) |
|---|---|---|
| User-facing controls | Two-button ProLine on both ports; Reset and Select advertised | Button 1 + directions only on current NTSC config; API 8 routes do not advertise Button 2, Reset, or Select |
| Configuration meaning | Standard NTSC default, no HSC/SaveKey expansion | Battery diagnostic NTSC adds HSC + SaveKey; PAL is a separate joystick default |
| Reuse | Existing accepted native API 7 profile and public consumer proof | Existing Emscripten package, PAL page, eight headless Chrome scenarios, and IndexedDB battery test |
| Missing browser work | New Web package identity/selector and API 7 Emscripten source/consumer/browser qualification | Visible macOS Chrome route and product UI only; still limited to diagnostic input/configuration |
| Main cost | More package and qualification work; no PAL or battery-save feature in the initial player | Less code, but weak fit for a normal two-button A78 player and risks misleading product language |

**Decision:** API 7 is the product-quality choice if the goal is an A78 browser player. API 8 is the quickest fallback if an exact-source Emscripten API 7 build is blocked; in that case, the outcome should be explicitly described as a one-button diagnostic browser player, not a general Atari 7800 player.

## Research sources

### Project evidence

- [Muhtari profiles](../../../../../docs/muhtari-profile.md) — API 7 standard two-button profile versus API 8 NTSC/PAL masks and media capabilities.
- [Current browser-host guide](../../../../../docs/browser-host.md) — API 8 package identities, exact test route, save limits, and existing qualification boundaries.
- [Browser consumer page](../../../../../tests/web-consumer/consumer.html) and [`consumer-host.js`](../../../../../tests/web-consumer/consumer-host.js) — current test UI and API 8 key mapping.
- [Browser-host v2.2 stopped state](../../STATE.md) — Firefox stop and unqualified HOST-10/VERIFY-05.
- Root [`CMakeLists.txt`](../../../../../CMakeLists.txt) — `LIBFUTURO_BUILD_WEB` currently requires Muhtari API 8; this makes API 7 a package-route change rather than a config toggle.

### Primary web standards and browser documentation

- [WHATWG HTML Standard: canvas](https://html.spec.whatwg.org/multipage/canvas.html#the-canvas-element) — fallback content and focusable descendants for interactive canvas.
- [W3C WCAG 2.2](https://www.w3.org/TR/WCAG22/) — keyboard access, focus visibility, status/control requirements, and non-text content guidance.
- [MDN: using files from web applications](https://developer.mozilla.org/en-US/docs/Web/API/File_API/Using_files_from_web_applications) — user-selected local `File` objects and file input behavior.
- [Chrome for Developers: autoplay policy](https://developer.chrome.com/blog/autoplay) and [MDN Web Audio best practices](https://developer.mozilla.org/en-US/docs/Web/API/Web_Audio_API/Best_practices) — Web Audio startup from user interaction.
- [MDN: IndexedDB](https://developer.mozilla.org/en-US/docs/Web/API/IndexedDB_API) and [storage quotas and eviction](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria) — same-origin storage and best-effort persistence limits.

External-source confidence is medium overall: findings were checked against current standards and primary browser references; actual behavior still must be verified in the exact Chrome-on-macOS qualification route. The API7 Emscripten package build remains an unverified feasibility question.
