# Architecture Research: PAL Playback in the Browser Host

**Domain:** Existing LibFuturo Emscripten package and relocated browser consumer
**Researched:** 2026-11-12
**Confidence:** High for current local code and API boundaries; medium for the size of the UI/host refactor until the first profile-aware browser prototype runs.

## Recommendation

Build one browser package that declares an explicit, ordered set of supported Muhtari profile/configuration pairs and selects one at runtime through the existing public LibFuturo API. Use the same released Muhtari v0.12.0/API 8 source for `muhtari-ntsc-v2` and `muhtari-pal-v1`. Export the exact set through the installed CMake config and include it in the toolchain/build fingerprint. Keep the reference page's native profile selector defaulted to NTSC.

Do not build separate profile artifacts. They would keep the current single-profile assumptions but duplicate CMake install, relocation, browser launch and scenario setup, and make NTSC/PAL regression paths easier to drift. A combined package has more host work, but the actual API already selects profiles at runtime; one artifact exercises that contract and shares the pinned browser path.

Do not detect television region from filenames or content bytes. No such detection contract is established. Do not add a LibFuturo C API or production test interface: query `lf_get_profile` and `lf_get_capability` in the relocated C consumer, then expose only the validated values needed by the test host.

## Current component flow

```text
MuhtariProbe.cmake + Emscripten CMake build
  -> libfuturo_web archive and installed CMake package
  -> relocated consumer links only installed libfuturo::web + colocated Muhtari
  -> consumer.c validates selected profile through public lf_* API
  -> consumer-host.js uses validated dimensions, cadence, bounds and capabilities
  -> Canvas 2D + activated Web Audio; IndexedDB only when media-copy is supported
  -> pinned Chrome scenario and strict source/artifact-bound report
```

Current identity is single-profile at three connected points: `CMakeLists.txt` hashes hardcoded NTSC `profile`/`configuration` strings into the web build identity; `libfuturoWebConfig.cmake.in` exports singular `PROFILE_ID` and `CONFIGURATION_ID`; and `tests/web-consumer/CMakeLists.txt` requires those singular values before compiling `consumer.c` with one pair of expected-ID definitions. `tests/browser/qualification-fixtures.mjs`, `cdp.mjs`, and `scripts/check-browser-package.sh` also assert the single NTSC pair. The package and consumer are deliberately relocated and do not fall back to the checkout, build tree or staging prefix; preserve that boundary.

## Recommended responsibility split

| Component | Responsibility after the change | Guardrail |
|---|---|---|
| `cmake/MuhtariProbe.cmake` | Select and verify the released v0.12.0 source for the web build, matching the native API 8 pin. | Exact repository origin, full revision, version, API and clean fetched source checks remain. No sibling working tree override. |
| Web build identity and `libfuturoWebConfig.cmake.in` | Export a stable profile/configuration set and include the exact ordered set in the toolchain/build fingerprint. | Avoid singular identity fields that claim the whole artifact supports only the selected test scenario. Validate exact members and ordering in the relocated consumer. |
| `tests/web-consumer/consumer.c` | Select a profile/configuration pair; query and validate its `lf_profile`; expose exact output bounds and capability results to the browser host. Allocate buffers for the maximum selected set (320x292 video and 962 audio samples) while checking each run against the selected profile's actual extent and limits. | These are consumer test helpers, not new exported LibFuturo API. Reject unknown pairs before file reads, guest creation, or advancement. |
| `consumer-host.js` | Own selected-profile UI state, profile-specific raster and frame schedule, bounded audio queue, and explicit save-capability branch. | Change profile only before content is accepted; invalidate pending selection/state and require a fresh load if the UI allows changing after selection. |
| `consumer.html` | Add a native visibly labeled profile `<select>` with NTSC default and profile-specific save guidance. | Reuse the simple existing controls, focus styling and status region. Avoid custom widgets or filenames as a selector. |
| Qualification and evidence | Keep the existing NTSC scenarios, add a focused PAL browser scenario, and bind each scenario to the package profile set, selected pair, source/build and served artifacts. | One existing script/workflow path; reports must not imply both profiles passed merely because the artifact declares both. |

The public `lf_profile` already supplies `video_width`, `video_height`, audio rate/layout/channels/capacity, `max_content_bytes`, and steady `frame_rate_numerator`/`frame_rate_denominator`. `lf_get_capability` already answers `LF_CAP_IN_MEMORY_MEDIA_COPY` and `LF_CAP_SNAPSHOT`. Use these existing fields rather than a second JavaScript table as the runtime truth. A small allowlist may map the visible selector values to the exact supported ID/configuration pairs, but the C consumer must verify all returned metadata and capability results before the host enables the option.

## Profile-specific runtime data flow

### Selection and content

The selector starts on `muhtari-ntsc-v2` / `muhtari-ntsc-battery-diagnostic`. PAL uses `muhtari-pal-v1` / `muhtari-pal-joystick-default`. Validate the pair via the relocated public package before reading the file. Do not infer PAL from the chosen A78 file. On selection change, clear or invalidate pending file selection, output and metrics; do not leave a loaded instance associated with another profile. Keep all content bytes and local filenames out of reports and logs.

### Video

Size the C destination for the largest supported raster and validate each returned `lf_run_result` against the active profile: NTSC is 320x242; PAL is 320x292; both are INDEX8. On the JS side recreate the `ImageData` buffer for the active dimensions and set the canvas bitmap only at the controlled selection boundary. The HTML Standard requires a width/height change to reset the rendering context and resize/clear its bitmap; reusing the old pixel view would render stale or truncated output. Validate all 292 PAL rows in the actual pinned browser, not only the first raster row or C-side metadata. See [WHATWG HTML canvas](https://html.spec.whatwg.org/multipage/canvas.html#the-canvas-element).

### Timing and audio

Build the rational frame gate from the selected `lf_profile.frame_rate_numerator` and `frame_rate_denominator`, preserving the existing integer phase carry and no-catch-up policy. For PAL, the public profile reports 3,546,894/71,051 frames per second; the period is its reciprocal. Do not substitute `requestAnimationFrame` frequency or a rounded PAL interval. Keep the deterministic scheduler probe and test both fixed deadlines and delayed callbacks after parameterization.

The profile query provides audio format, rate, channels and maximum sample capacity. Allocate for the maximum selected profile (962 samples), then check each active call against the profile and its independent fixture oracle. Preserve user-activation gating and the existing four-frame bounded queue; calculate queue sample limits from the active maximum instead of NTSC's 801-sample constant. PAL's known route produces a 960-sample initial interval with fractional 961/962 steady intervals. Preserve the NTSC sample oracle and rerun its complete path after the Muhtari source bump.

### Persistence and machine snapshots

Branch on the verified `LF_CAP_IN_MEMORY_MEDIA_COPY` capability before calling `lf_copy_media`, creating a save identity, opening IndexedDB, or enabling save controls. The PAL profile does not support media copy: show that battery saves are unsupported and keep save/delete controls disabled. Do not treat an expected `LF_UNSUPPORTED` result as a storage failure or offer the existing generic “start without saving” escape. Do not add browser machine-snapshot calls or claim PAL snapshot support.

The IndexedDB helper keys rows by `contentDigest`, while row validation compares the complete identity including `coreBuildId`, profile and configuration. The browser source bump changes Muhtari's exact core build. Therefore a v0.11.1 row for the same content is found at the same key and surfaced as an incompatible/refused save; it is not silently ignored. Current behavior blocks persistence, offers a no-save start or explicit deletion, and leaves the row intact. A v0.12.0 save for that content cannot replace the old row until it is explicitly deleted. Do not auto-delete or migrate media across core builds: that would weaken the accepted exact-build identity boundary. Record and test this transition. If seamless coexistence is later required, it needs a versioned composite-identity IndexedDB key schema and its own migration/failure design; it is not a package-only edit.

## Package identity and evidence

Recommended CMake package metadata names the exact sorted profile set and its corresponding configuration set, e.g. `muhtari-ntsc-v2;muhtari-pal-v1` and `muhtari-ntsc-battery-diagnostic;muhtari-pal-joystick-default`. Use a deterministic mapping or explicit pair rows so the profile and configuration lists cannot be reordered independently. Include the canonical mapping in the build fingerprint; expose it through `libfuturo_web_*` variables. Existing singular `profile`/`configuration` fields in the browser reports should become package profile-set identity plus per-scenario selected identity. Keep archive hashes, dependency source, SDK/platform and served JS/Wasm hashes bound as today.

For the PAL scenario, prove through the relocated consumer that: the selected pair is in the installed set; public metadata matches PAL geometry/cadence/audio bounds; profile validation precedes file access; a generated project-owned A78 fixture loads and advances; Canvas matches an independent 320x292 literal oracle; rational deadlines advance correctly; audio is 48 kHz mono and satisfies the profile-specific oracle; no media-copy call or IndexedDB database activity occurs; selection refusal and lifecycle cleanup do not advance or retain a stale instance. The existing NTSC `host-saves` route must still prove save, reload, restore-before-advance, abort, stale-writer, refusal, privacy and scoped deletion for the new v0.12.0 build. Include a negative control for an old-build row so the documented incompatibility path remains safe and explicit.

Use the existing `./scripts/check-browser-package.sh`, pinned Chrome for Testing Headless Shell 157.0.8103.50 Linux/amd64, and one existing Linux job. Run focused contract checks while iterating and one final unfiltered route. Do not add a second package build, dependency, browser version, CI job or scenario retry. Existing final v2.0 timings are local/emulated observations, not evidence of a hosted critical-path bottleneck; measure the final route before proposing CI changes.

## Architectural alternatives and when to revisit

| Design | Assessment |
|---|---|
| One artifact, declared profile set, runtime selector | Recommended. Aligns with public API runtime selection and keeps one install/relocation and one pinned browser. Requires explicit profile-scoped host state and no-save behavior. |
| Separate exact-profile packages and browser consumers | Choose only if profile-dependent host logic cannot remain small or the product requires independently versioned profile artifacts. Otherwise duplicates setup/scenarios and raises route cost. |
| Single NTSC package plus PAL test-only build | Useful only as a short feasibility spike. It does not satisfy a user-facing profile choice in the existing browser consumer and risks claiming PAL without a reusable path. |
| Content sniffing/automatic region inference | Reject: no authoritative detection contract exists; a false selection would affect timing and persistence semantics. |

No additional browser engine, worker, Wasm runtime abstraction or dependency is needed. If the initial dynamic-profile prototype shows unavoidable cross-profile state leakage or a material increase in failed-path complexity, stop before broadening the acceptance surface and compare the separate-artifact option using actual build/run timings.

## Sources

- `include/libfuturo/libfuturo.h`: current profile, frame-rate and capability query contract.
- `CMakeLists.txt`, `cmake/MuhtariProbe.cmake`, `cmake/libfuturoWebConfig.cmake.in`: web graph, exact core pin, build fingerprint and installed identity.
- `tests/web-consumer/CMakeLists.txt`, `consumer.c`, `consumer-host.js`, `consumer.html`, `battery-saves.js`: relocated consumer, hardcoded NTSC assumptions and exact IndexedDB key/identity behavior.
- `tests/browser/qualification-fixtures.mjs`, `tests/browser/cdp.mjs`, `scripts/check-browser-package.sh`, `.github/workflows/browser.yml`: scenario, evidence, canonical route and existing CI shape.
- Browser-host v2.0 archived [roadmap](../../milestones/v2.0-ROADMAP.md) and current [milestone context](../../MILESTONE-CONTEXT.md).
- [WHATWG HTML Standard: canvas element](https://html.spec.whatwg.org/multipage/canvas.html#the-canvas-element).
- [W3C WAI: labeling controls](https://www.w3.org/WAI/tutorials/forms/labels/).
