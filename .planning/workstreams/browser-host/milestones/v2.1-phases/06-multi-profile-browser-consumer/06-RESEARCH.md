# Phase 6: Multi-Profile Browser Consumer — Research

**Researched:** 2026-11-11  
**Domain:** Installed WebAssembly package, browser host lifecycle, indexed video, rational pacing, and audio bounds  
**Confidence:** High for current code seams and released profile data; browser support remains limited to the accepted pinned Chrome row.

## Summary

The browser package currently resolves one exact Muhtari NTSC profile. Its C consumer and JavaScript host duplicate NTSC geometry, audio bounds, cadence, input, and identity assumptions. PAL therefore needs a profile descriptor that begins with a public `lf_get_profile` query, is validated before content access, and drives all host limits. Use one ordered NTSC/PAL artifact and fixed maximum backing buffers for the two allowlisted profiles; enforce active profile extents at every call boundary.

PAL also needs its own RGB conversion table. The exact released Muhtari v0.12.0 source contains separate warm NTSC and PAL tables, while the LibFuturo video API exposes INDEX8 pixels without palette metadata. Reuse the existing dependency-free table/notice approach, extend its provenance and license notice to the released PAL table, and verify actual canvas pixels against a PAL-specific oracle. Reusing NTSC colors would make a geometrically complete PAL canvas visually incorrect.

PAL media and persistence must be refused before work begins. The host capability branch should precede media-copy, save identity construction, restore lookup, and IndexedDB access; keep the C wrapper's media refusal as defense in depth. This leaves the existing NTSC save lifecycle available for regression testing.

## Codebase findings

| Area | Existing code | Phase 6 consequence |
|---|---|---|
| Package identity | Root `CMakeLists.txt` fingerprints one NTSC profile/configuration. `scripts/check-browser-package.sh` passes one expected pair and writes one-profile package evidence. | Encode the exact ordered pair set in package metadata/fingerprint and route evidence; keep the relocated consumer's exact identity checks. |
| C consumer | `tests/web-consumer/CMakeLists.txt` receives one `EXPECTED_PROFILE_ID` and `EXPECTED_CONFIGURATION_ID`. `consumer.c` fixes 320×242 video, 801 audio samples, input mask `0xF1`, and battery media state. | Query and validate both exact pairs using public APIs; allocate 320×292 and 962-sample maxima, enforce each selected descriptor's extents, and refuse PAL media operations. |
| Browser controls and rendering | `consumer.html` starts with a 320×242 canvas. `consumer-host.js` has a single NTSC profile/palette, creates one `ImageData`, and converts guest INDEX8 bytes before `putImageData`. | Add an associated native selector, transition canvas/image storage together, choose the profile palette, and require fresh content after a profile change. |
| Timing/audio/input | The browser host has an NTSC rational frame gate, 801-sample checks, four-frame 3,204-sample queue, and existing key mapping. | Keep rational phase-carry/no-catch-up behavior; use PAL's 3,546,894/71,051 cadence and 962 maximum, validate the fixture's initial 960 then steady 962/961 counts, clear queued audio on transition, validate the public PAL input mask `0x0000F1F1`, and restrict offered/tested browser keys to its accepted `0x10` subset. |
| Persistence | `battery-saves.js` and `consumer-host.js` implement the existing IndexedDB restore/save/delete choices; `advanceGuestFrame()` currently copies media after advancement. | Gate every PAL storage/media path before copy/open/lookup/identity work. Preserve NTSC behavior and old-build refusal semantics for Phase 7. |
| Tests/reports | `tests/browser/host-lifecycle.tdd.test.mjs`, `battery-save-contract.test.mjs`, and `qualification.test.mjs` cover host lifecycle, persistence contracts, and strict evidence. `cdp.mjs` contains the real-browser scenario and pixel/audio expectations. | Extend deterministic contracts for profile selection/reset, bounds, color conversion, input, and zero PAL storage calls; Phase 7 adds full pinned-browser PAL and compatibility scenarios. |
| Palette notice | `tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md` already carries MIT and BSD-3-Clause texts; `tests/web-consumer/CMakeLists.txt` relocates it with the browser artifacts. | Extend the notice to cover the PAL table and exact v0.12.0 source, and retain the relocated notice check. Do not add a palette package. |

## Release-bound source and licensing

- Muhtari v0.12.0/API 8 source: commit `363b2e338f69ad7a71c4c7df93f76eea6e6fed0a`.
- PAL table: [`host/palette.c` at the exact release](https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/host/palette.c). The file declares `SPDX-License-Identifier: MIT AND BSD-3-Clause` and identifies the derived palette source.
- Required palette provenance and BSD terms: [`THIRD-PARTY-NOTICES.md` at the exact release](https://github.com/szTheory/muhtari/blob/363b2e338f69ad7a71c4c7df93f76eea6e6fed0a/THIRD-PARTY-NOTICES.md). It attributes the warm NTSC/PAL rows to `7800-devtools/a7800`, `src/mame/drivers/a7800.cpp`, commit `7a2afdc1ea08fc331b16b750d8c1f02d4ef62fc8`, BSD-3-Clause.
- A read-only inspection of the exact local Muhtari release confirmed that the PAL table exists separately from the NTSC table and that the release notice includes the required source attribution and license text. The sibling repository remains untouched.
- Preserve both the Muhtari MIT attribution and original BSD-3-Clause notice in LibFuturo source and relocated web artifacts. Do not claim calibrated hardware colors.

## Recommended implementation shape

1. Add the profile-set package identity once and propagate it to the CMake route, generated package fingerprint, relocated consumer assertions, and sanitized evidence. Query metadata for each exact pair before accepting content.
2. Use one selected descriptor as the source of profile ID/configuration, geometry, frame-rate rational, audio format/capacity, input mask, and media capability. Keep maximum backing buffers fixed at the allowlist maxima, while public calls reject extents over the active descriptor.
3. Make profile change a stopped-state transition: cancel and invalidate scheduler callbacks, destroy the old instance once, stop/disconnect audio and clear its queue, clear content/save selection, reset cadence phase, resize the canvas, recreate `ImageData`, and require a new content selection. Disable the selector during Running/Paused states.
4. Guard PAL media before any `lf_copy_media` call, IndexedDB open/read/write/delete, or save identity creation; retain a matching C-side capability check. Keep save controls visible and disabled with a clear PAL explanation.
5. Add the release-bound PAL table beside the existing NTSC table, expand the existing notice, and test RGBA readback for pixels whose PAL and NTSC mappings differ. Use generated project-owned content only.

## Browser and host pitfalls

- Assigning `canvas.width` or `canvas.height` resets the bitmap and rendering context state. Resize only during an explicit stopped profile transition, then recreate `ImageData` and its typed-array view. See the primary [WHATWG Canvas specification](https://html.spec.whatwg.org/multipage/canvas.html#the-canvas-element).
- `requestAnimationFrame` offers browser render callbacks; it does not establish a physical panel refresh rate. Keep acceptance on the rational frame gate and deterministic fixture cadence, not hardware timing.
- PAL begins with a partial first interval (960 audio samples), then alternates 962/961 at 48 kHz. Buffer capacity must be at least 962, and queue limits must be profile-aware.
- PAL's public profile `input_mask` is `0x0000F1F1` (`src/muhtari_adapter.c`, `tests/installed-consumer/muhtari_pal_oracle.h`). The browser's accepted/tested `0x10` joystick bit is a subset, not the complete public capability mask; validate the public value first and only send offered bits within it.
- A PAL no-media gate must cover restore lookup and per-frame media-copy paths, not only disabled buttons. A C wrapper refusal cannot compensate for earlier JavaScript IndexedDB access.
- Keep old v0.11.1 IndexedDB rows preserved and visible as incompatible under the v0.12.0 exact build identity. Automatic migration/deletion would violate the accepted Phase 7 compatibility behavior.

## Validation Architecture

Use three layers. Fast Node contracts verify profile descriptors, selector lifecycle, palette lookup and pixels, reset order, input mask, audio count bounds, PAL storage bypass, and strict report mutations. Public-boundary integration uses the existing relocated Emscripten package and confirms both profile/configuration pairs against the installed artifacts. Phase 7's pinned Chrome route validates actual browser rendering/audio and the full save-compatibility journeys; it remains one serial, no-retry route.

For iterative Phase 6 checks, prefer the smallest relevant Node test file(s), for example:
`node --test tests/browser/host-lifecycle.tdd.test.mjs tests/browser/battery-save-contract.test.mjs`
Run a C/Wasm build or the canonical package command when a change reaches the installed boundary. Do not treat Node stubs as proof of installed artifact behavior. No hosted run is valid until exact tested source/ref/workflow binding exists.

## Validation strategy

Use focused, deterministic checks during Phase 6 for:

- both exact profile/configuration pairs queried through the relocated public package, with malformed or unsupported identity refused before content read or advance;
- PAL active geometry/cadence/audio/input metadata and maximum bounds, including first and steady sample sequence;
- switching profiles while stopped clears the prior session and invalidates stale callbacks; selector is unavailable while running/paused;
- canvas dimension transition recreates image storage and a PAL pixel oracle verifies RGB output against the pinned table, with NTSC output unchanged;
- PAL disables save controls and produces zero media-copy or IndexedDB calls; NTSC save contract tests still pass;
- license notice is present in the relocated browser artifacts.

Reuse the existing Node/CDP harness and `./scripts/check-browser-package.sh`. The final unfiltered browser route belongs in Phase 7 after the implementation and save-compatibility scenario are complete. Keep the existing single Linux browser job and pinned Chrome for Testing 157 Linux/amd64 row. Historical v2.0 timings do not isolate a current bottleneck; do not add cache, sharding, dependencies, retry, or jobs without new measured evidence. Hosted qualification stays pending until exact tested-source/ref/workflow binding exists.

## Research confidence and limits

Profile values and source identity are bound to one released Muhtari commit and the existing LibFuturo v1.0 local PAL evidence. Current browser tests establish only the existing pinned Chrome target. This research does not establish physical color calibration, other browsers/platforms, retail-game compatibility, PAL persistence, or a general Wasm support claim.
