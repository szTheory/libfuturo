# Project Research Summary

**Project:** LibFuturo browser-host workstream  
**Domain:** Browser-hosted console emulation through a relocated Emscripten consumer  
**Researched:** 2026-11-12  
**Confidence:** HIGH for existing code, released profile metadata, and save identity behavior; MEDIUM for the size and runtime behavior of the new profile-aware host until the pinned browser route runs.

## Executive Summary

LibFuturo already has a qualified NTSC browser consumer with Canvas 2D output, activated Web Audio, rational frame scheduling, and same-origin IndexedDB battery saves. The next useful browser-host outcome is explicit PAL playback through that same installed consumer: the released Muhtari v0.12.0/API 8 profile is supported natively in LibFuturo, while the web package still pins v0.11.1 and hardcodes NTSC geometry, timing, audio bounds, and save behavior.

Use one web artifact that declares an exact NTSC+PAL profile/configuration set, and expose a native labeled profile selector that defaults to NTSC. Validate the selected pair and capabilities through the existing public `lf_*` API, then derive rendering, pacing, audio, and save availability from validated profile data. This matches runtime profile selection in LibFuturo, avoids a duplicate build/browser route, adds no dependency, and preserves the current one-job pinned-Chrome path.

The main risks are stale NTSC assumptions leaking into PAL state and the Muhtari upgrade changing exact core identity. PAL requires 320×292 output, rational PAL cadence, a 962-sample maximum, and no media-copy or IndexedDB access. A same-content v0.11.1 save will be found but refused under v0.12.0 because its exact core build differs; preserve the row until the user explicitly deletes it, and retain the existing start-without-saving path. Do not silently migrate, overwrite, or delete it. Current timing evidence shows no CI bottleneck that warrants another job, dependency, cache, shard, retry, or timeout change.

## Key Findings

### Recommended Stack

Keep the product and test stack fixed. The only source upgrade is Muhtari v0.12.0/API 8 at the exact released revision that provides PAL; requalify the existing NTSC save journey against that new core build.

**Core technologies:**

- **C17 and CMake 3.25+:** Existing LibFuturo package and installed-consumer boundary; no build-system change is needed.
- **Pinned Emscripten 7.0.0 SDK image on Linux/amd64:** Existing digest-pinned C-to-Wasm package path; validate PAL through it before claiming browser support.
- **Node built-ins and direct CDP:** Existing dependency-free browser harness already exercises the relocated package, Canvas, Web Audio, IndexedDB, and strict reports.
- **Chrome for Testing Headless Shell 157.0.8103.50 on Linux/amd64:** Retain the single pinned qualification row and one existing Linux Actions job.
- **Muhtari v0.12.0/API 8:** Required source change; do not move Emscripten, CMake, Node, or Chrome at the same time.

### Expected Features

The visible selector and each profile's behavior must remain explicit and bound to the public profile contract.

**Must have (table stakes):**

- A visibly labeled native NTSC/PAL selector, with NTSC as the default; do not infer region from the file name or bytes.
- Exact profile/configuration validation before content reads or guest advancement.
- PAL's full 320×292 INDEX8 raster, 3,546,894/71,051 fps cadence, 48 kHz mono S16 output, and maximum 962 audio samples per call through the actual pinned browser.
- PAL battery-save and snapshot operations visibly unsupported, with zero media-copy or IndexedDB calls.
- Existing NTSC playback and v2.0 save/restore scenarios passing against Muhtari v0.12.0.
- Strict package, profile-set, selected-profile, source, fixture, browser, and served-artifact identity in the canonical reports.

**Should have (differentiators):**

- One profile-set artifact with selection at runtime, rather than duplicate exact-profile packages and build routes.
- Short profile-specific guidance beside the selector, including the practical PAL save limitation.
- Deterministic profile-transition and stale-callback controls in the existing CDP harness.

**Defer (v2+):**

- Automatic region detection, PAL battery persistence, PAL/browser snapshots, cross-profile save migration, extra browser/OS/device rows, hardware calibration, and broad game compatibility claims.

### Architecture Approach

Keep the public API and one relocated browser artifact. Replace the singular package profile metadata with an exact, deterministic profile/configuration set in the installed CMake package and build fingerprint. The relocated C consumer maps the visible choice to an allowed pair and verifies it with `lf_get_profile` and `lf_get_capability`. The JavaScript host then derives its canvas extent, rational frame gate, audio buffer and queue limits, and save controls from those verified facts. The single profile allowlist may be static, but the runtime source of truth is the returned public metadata. Keep all existing NTSC storage coverage and add a PAL scenario to the same strict route.

**Major components:**

1. **Web package/CMake config:** Pin v0.12.0 and declare the exact NTSC+PAL pairs in package identity and build fingerprint.
2. **Relocated consumer C boundary:** Validate selected pair, public metadata, capabilities, extents, and refusal before file access or advancement; keep helper symbols private to the test consumer.
3. **Browser UI and host:** Add a native visible-label selector with NTSC default; manage profile-specific raster, cadence, PCM, and lifecycle state; bypass every save/media path for PAL.
4. **Qualification route:** Add PAL to the current pinned Chrome scenarios, retain the NTSC save suite, and bind each scenario separately to selected identity and exact package/artifact identity.

### Critical Pitfalls

1. **NTSC constants leak into PAL:** derive dimensions, cadence, buffer capacities, and sample oracles from the selected validated profile; test all 292 PAL rows and rational deadlines.
2. **Canvas resize retains stale backing state:** changing canvas bitmap dimensions resets the rendering context; resize only at a controlled profile transition and recreate `ImageData` and its pixel view.
3. **PAL touches the battery path:** branch on media-copy capability before media calls, save identity construction, restore lookup, or IndexedDB open; prove zero PAL calls across a session.
4. **The v0.12.0 core bump changes saved identity:** IndexedDB is keyed by content digest, then validates exact `coreBuildId` and other identity fields. Old v0.11.1 records are surfaced as refused/incompatible, retained unchanged, and block replacement until explicit deletion. Preserve the existing no-save start option; do not auto-migrate.
5. **A dirty or stale snapshot is reported as current evidence:** the canonical script requires clean committed `HEAD`; run the final route against the exact committed source, and distinguish local Docker execution from hosted evidence.

## Implications for Roadmap

Based on research, suggested phase structure:

### Phase 6: Multi-Profile Browser Consumer

**Rationale:** The package and consumer currently encode a single profile at several connected CMake, C, JavaScript, and report boundaries. Make those boundaries profile-aware before adding PAL qualification so the actual test runs through one coherent artifact.

**Delivers:** Muhtari v0.12.0 pin; exact ordered package profile/configuration set; native labeled NTSC-default selector; public-profile and capability validation; profile-derived video/audio/cadence state; and a PAL no-save path with safe transitions.

**Addresses:** Explicit profile selection, identity, profile-specific bounds, and truthful save availability.

**Avoids:** Stale NTSC dimensions/timing, invalid pair use, callback races, and accidental PAL media/IndexedDB access.

### Phase 7: PAL Browser Qualification and Guidance

**Rationale:** Once the host and installed package can represent both profiles, exercise PAL through the actual relocated consumer and pinned browser, while rerunning NTSC persistence against the new core identity.

**Delivers:** A generated-fixture PAL scenario, literal output and bounded audio oracle, strict per-scenario evidence, old-v0.11.1 row refusal/preservation coverage, existing NTSC save/reload regressions, and updated browser guidance.

**Uses:** The current `./scripts/check-browser-package.sh`, pinned Chrome row, one Linux CI workflow/job, Node/CDP harness, and no new dependencies.

**Implements:** Exact package-set and per-run selected-profile reporting, no-media/no-IndexedDB PAL proof, exact-build NTSC save behavior, and locally measured route timings.

### Phase Ordering Rationale

- Build identity, installed metadata, public profile validation, and UI transitions are dependencies of meaningful PAL browser evidence; establish them before the full route.
- One profile-set package matches LibFuturo's existing runtime selector and avoids duplicated build/install/browser setup, while scenario evidence still reports which profile actually passed.
- Keep the core-build save mismatch explicit in the final qualification phase: preserve old rows, allow no-save start or explicit deletion, and prove a new v0.12.0 NTSC save works after the old row is removed.
- The canonical source route is a clean-HEAD operation. Commit the exact code before the final unfiltered run and bind all evidence to that source; hosted CI stays pending without an authorized exact source/ref/workflow mapping.

### Research Flags

Phases likely needing deeper research during planning:

- **Phase 6:** A small prototype or focused code trace should validate the profile-selection and UI transition seam before broad changes; the estimated host refactor size is not yet measured.
- **Phase 7:** Confirm the PAL fixture's literal browser oracles and old-save row controls against the final implementation. Existing IndexedDB contract patterns should be reused.

Phases with standard patterns:

- **Phase 6:** Native labeled HTML form controls, existing public `lf_profile`/capability queries, and the current rational scheduler are established project patterns.
- **Phase 7:** Existing strict Chrome result aggregation, source/relocation identity checks, and NTSC IndexedDB failure controls are established; add PAL as a distinct scenario, not a new job.

## Confidence Assessment

| Area | Confidence | Notes |
|-------|------------|-------|
| Stack | HIGH | Exact pins, existing canonical command, workflow shape, and v2.0 local timings are recorded. PAL still needs execution in the pinned image/browser. |
| Features | HIGH | The browser's NTSC-only assumptions and Muhtari v0.12.0 PAL metadata are code-backed. User-facing presentation is intentionally scoped to this reference/qualification consumer. |
| Architecture | HIGH | CMake package identity, public query APIs, relocated consumer, and storage key/identity behavior were inspected. The size of profile-aware host changes remains MEDIUM until a prototype/run. |
| Pitfalls | HIGH | Main hazards were verified against the current C/JS host, IndexedDB implementation, and official HTML/accessibility guidance. New PAL runtime behavior remains unrun. |

**Overall confidence:** HIGH for selection, boundaries, and architecture direction; MEDIUM for integration effort and browser runtime outcomes.

### Gaps to Address

- The final profile-aware consumer has not yet run in the pinned Emscripten/Chrome route; use focused feedback during Phase 6 and one final unfiltered Phase 7 route.
- Verify the PAL palette and generated fixture oracle against the selected released source; do not infer hardware calibration or pixel aspect ratio.
- No current-source hosted browser result is bound to an authorized source/ref/workflow. Do not dispatch until that mapping exists; local Docker on Darwin/arm64 is not hosted qualification.
- Old same-content NTSC saves are a deliberate compatibility edge because the existing schema permits one row per content digest. Test and document the current refusal behavior; a composite-key migration is a separate, materially larger future outcome.

## Sources

### Primary (HIGH confidence)

- LibFuturo source: `CMakeLists.txt`, `cmake/MuhtariProbe.cmake`, `cmake/libfuturoWebConfig.cmake.in`, public profile/capability declarations, and `tests/web-consumer` / `tests/browser` implementation.
- LibFuturo v2.0 browser-host audit, roadmap, final plan summary, and exact local route timings.
- [Muhtari v0.12.0 release](https://github.com/szTheory/muhtari/releases/tag/v0.12.0) and the selected profile facts already verified in the core-profiles workstream.
- [WHATWG HTML Standard — canvas element](https://html.spec.whatwg.org/multipage/canvas.html#the-canvas-element), for bitmap resize and rendering-context reset behavior.
- [W3C WAI — Labeling Controls](https://www.w3.org/WAI/tutorials/forms/labels/), for explicit labels on form controls.
- [Official Emscripten CMake build documentation](https://emscripten.org/docs/compiling/Building-Projects.html) and [C/JavaScript interaction documentation](https://emscripten.org/docs/porting/connecting_cpp_and_javascript/Interacting-with-code.html), for the existing integration boundary.

### Secondary (MEDIUM confidence)

- None used. Browser support, performance, and adoption claims are limited to the project's recorded route and exact scope.

### Tertiary (LOW confidence)

- None used.

---
*Research completed: 2026-11-12*  
*Ready for roadmap: yes*
