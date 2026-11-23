# Phase 11: Mac Browser Player and Qualification — Pattern Map

**Mapped:** 2026-11-21  
**Files analyzed:** 9 inferred file groups  
**Analogs found:** 7 / 9

The accepted context does not name exact new filenames. The paths below are planning candidates inferred from its boundaries; the planner may choose narrower names while keeping the same ownership split. Existing paths cited as analogs were verified with `git ls-files` and are tracked source. The working tree is intentionally dirty; do not replace or clean it.

## File Classification

| Candidate new/modified file | Role | Data flow | Closest tracked analog | Match |
|---|---|---|---|---|
| `examples/web-player/index.html` | component / product entry | event-driven, file selection | `tests/web-consumer/consumer.html` | partial: semantic controls only; harness markup is test-only |
| `examples/web-player/player.css` | presentation | transform | inline styles in `tests/web-consumer/consumer.html` | partial: focus and responsive layout |
| `examples/web-player/player.js` | controller | event-driven, file I/O, audio/video streaming | `tests/web-consumer/consumer-host.js` | partial: lifecycle ideas; API 8 harness is test-only |
| `examples/web-player/player.c` | C/Wasm bridge | bounded input/output buffers, request-response | `examples/muhtari/main.c` and `tests/web-consumer/consumer.c` | partial: public API and Emscripten boundary |
| `examples/web-player/CMakeLists.txt` and root `CMakeLists.txt` | build/package config | build and artifact transform | `tests/web-consumer/CMakeLists.txt`, root `CMakeLists.txt` | role-match; existing consumer is API 8 test-only |
| `tests/browser/mac-player.mjs` | browser integration harness | request-response, event-driven | `tests/browser/cdp.mjs` | partial: Node/CDP and loopback patterns; existing route is Linux/headless |
| `tests/browser/mac-player-contract.test.mjs` | contract tests | batch/transform | `tests/browser/qualification.test.mjs` | role-match: Node built-in test style |
| `scripts/check-browser-macos-player.sh` | local route orchestrator | batch | `scripts/check-browser-package.sh` | role-match: pinned inputs and strict stage checks; retain API 8 route |
| `docs/browser-host.md` | user/developer documentation | static reference | same file | exact: scoped evidence and limitations |

## Pattern Assignments

### Product HTML and CSS

**Analog:** `tests/web-consumer/consumer.html` (tracked, but test-only). Reuse only its native accessible-control patterns: explicitly associated picker label at lines 92–95, grouped controls at 98–103, polite atomic status at 114, focusable Canvas with description at 115–117, and visible focus / fluid canvas styles at 14–27 and 69–79. Use product-owned markup and styling outside `tests/`.

Do not copy its API 8 profile selector, battery-save controls, result element, test globals, inline instrumentation or page-state result flags (lines 85–118 and 120–180). Its 640px layout is a useful starting point, not proof of the Phase 11 320 CSS px / 200% zoom requirement.

### Browser controller and lifecycle

**Analog:** `tests/web-consumer/consumer-host.js` (tracked, but an API 8 qualification harness). Useful narrow references:

- Clear held keys and aggregate the selected logical input mask: lines 958–978 and key handlers at 1540–1555.
- Use a generation token to make callbacks inert before cancelling/releasing session resources: lines 624–657 and the animation loop at 1271–1310.
- Retire audio, destroy the guest, reset the canvas and return focus to the picker on stop: lines 1329–1368.
- Create/resume Web Audio only inside the explicit start action and check async completion against the current generation: lines 1391–1457.
- Pause and clear input/audio on hidden-page and page lifecycle events: lines 1481–1532.

These sections include useful lifecycle mechanics, but the file as a whole also owns PAL selection, IndexedDB saves, generated fixture oracles, counters, reports and failure injection. Do not copy the file or expose its `window.LibFuturoHost` test surface in the shipped page. Keep one production controller responsible for runtime readiness, file selection, start/pause/stop, key state and cleanup; use the API 7 NTSC controls and no persistent content/save flow.

### Public C API bridge

**Closest product-consumer analog:** `examples/muhtari/main.c` (tracked). Its profile checks at lines 215–253 demonstrate validating the selected public profile's identity, timing, input, video/audio bounds and unsupported capabilities before using it. Its orderly cleanup at lines 323–339 keeps `lf_destroy` checked and centralized. The API 7 installed consumer in `tests/installed-consumer/muhtari_api7_web_consumer.c` is present in this dirty tree but is not tracked, so it is not used here as a copyable analog; treat its fixture/oracle logic strictly as test evidence.

**Bridge analog:** `tests/web-consumer/consumer.c` (tracked, API 8 test harness). Its `EMSCRIPTEN_KEEPALIVE` exports and bounded C-owned buffers (around lines 293–421, 583–623, 702–755) show how JS can call a small C surface and copy bounded video/audio. For production, export only the necessary API 7 operations; accept caller-selected bytes through a checked pointer/length, enforce the profile content limit, and copy public video/PCM into bounded outputs. Do not port fixture generation, oracle reporting, scenario state, API 8 PAL/save/media operations, or test counters.

### Build and package configuration

**Analogs:** root `CMakeLists.txt` lines 79–152 and `tests/web-consumer/CMakeLists.txt` lines 24–44, 108–131. The root Web target pairs profile and configuration IDs by API revision and publishes the `libfuturo::web` target. The consumer CMake file resolves one installed package with `NO_DEFAULT_PATH`, checks its identity, links the imported target, and stages only explicit artifacts. Use the public installed target and explicit generated asset list. The test consumer's accepted API 8 pair set, oracle compile definitions and `-sENVIRONMENT=web` test assumptions do not define product settings; bind the player to API 7 `muhtari-ntsc-v1` / `muhtari-ntsc-joystick-default` and Phase 10's exact package instead.

### Browser route and tests

**Browser harness analog:** `tests/browser/cdp.mjs` (tracked). Its small static file allowlist, `application/wasm` response MIME, CSP/`nosniff`, loopback-only origin and fresh-profile cleanup are concrete references at lines 4415–4501, 4570–4580 and 4930–4940. Adapt those properties to the Mac route and visible pinned Chrome; the current harness is Headless Shell and launches with test-only flags (including `--no-sandbox`), which are not production guidance. Do not add an upload route. The API 8 route and eight-scenario qualification in `tests/browser/qualification.mjs` remain a separate regression row.

**Test analog:** `tests/browser/qualification.test.mjs` (tracked) uses `node:test`, `node:assert/strict`, temporary directories and explicit per-case assertions (lines 1–27, 61–95). Keep route-contract tests deterministic and cheap; put the actual visible Chrome run behind the dedicated local route rather than making each unit test launch a browser.

**Shell analog:** `scripts/check-browser-package.sh` (tracked). Follow its strict argument/input checks, pinned artifact digests, explicit stage failures and bounded cleanup. Add the Mac player route without changing the established Linux/amd64 API 8 eight-scenario inventory or turning a single Mac run into a hosted/platform claim.

### Documentation

**Analog:** `docs/browser-host.md` (tracked). Its opening at lines 3–8 names the exact evidence scope and rejects general compatibility claims; its canonical route section ties commands and scenario evidence to the guide. Keep API 7 Mac Chrome player instructions and no-save/local-file limits distinct from the API 8 Linux diagnostic guide and its storage behavior. Do not describe physical audibility, arbitrary-title compatibility, Firefox, Safari or public hosting as qualified.

## Shared Patterns

- **One lifecycle owner:** invalidate async work before releasing Wasm, animation, audio or file-read resources; clear held input on blur, hide, pause, stop and teardown.
- **Public package boundary:** product code links the installed `libfuturo::web` API 7 artifact, not private adapters or test harness files.
- **Explicit serving boundary:** fixed asset map, loopback HTTP, correct Wasm MIME, no directory exposure or upload endpoint, fresh temporary browser profile.
- **Truthful evidence:** generated fixtures and test instrumentation remain outside shipped assets; API 7 macOS visible Chrome and API 8 Linux regression are independently identified.

## No Analog Found

| Candidate file | Reason |
|---|---|
| `examples/web-player/*` as a product page/controller | No tracked product browser UI exists. The closest page and controller are test harnesses; only narrow semantic and lifecycle patterns should be adapted. |
| `tests/browser/mac-player.mjs` as visible native-macOS Chrome qualification | Existing CDP route is pinned Linux/amd64 Headless Shell; no tracked visible macOS player qualification exists. Reuse its protocol/server boundary, but implement and qualify the distinct visible Mac route. |

## Metadata

**Analog search scope:** `examples/`, `tests/web-consumer/`, `tests/browser/`, `tests/installed-consumer/`, `scripts/`, root `CMakeLists.txt`, and `docs/browser-host.md`.  
**Tracked-source check:** all named analog paths passed `git ls-files`; the dirty untracked API 7 consumer was deliberately excluded as a copyable analog.  
**Planning note:** candidate paths are inferred from Phase 11 context and should be aligned to the final plan's concrete filenames.
