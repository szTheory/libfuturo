# Phase 6: Multi-Profile Browser Consumer - Pattern Map

**Mapped:** 2026-11-11  
**Files analyzed:** 12 anticipated create/modify files  
**Analogs found:** 12 / 12

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `CMakeLists.txt` | config | transform | `CMakeLists.txt` web package identity | exact |
| `cmake/libfuturoWebConfig.cmake.in` | config | transform | existing installed web package metadata template | exact |
| `scripts/check-browser-package.sh` | utility | batch | same canonical package route | exact |
| `tests/web-consumer/CMakeLists.txt` | config | transform | relocated consumer package checks | exact |
| `tests/web-consumer/consumer.c` | controller | request-response | installed public C consumer | exact |
| `tests/web-consumer/consumer-host.js` | controller | event-driven / streaming | existing browser host | exact |
| `tests/web-consumer/consumer.html` | component | event-driven | current labeled controls and canvas | exact |
| `tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md` | config | transform | existing NTSC palette notice | role-match |
| `tests/browser/battery-save-contract.test.mjs` | test | request-response / event-driven | existing Node VM host and IndexedDB harness | exact |
| `tests/browser/qualification.mjs` | utility | transform | current report projection and identity validator | exact |
| `tests/browser/qualification-fixtures.mjs` | test | transform | `consumerReport()` package fixture | exact |
| `tests/browser/qualification.test.mjs` | test | transform | strict identity mutation tests | exact |

All named analogs were verified with `git ls-files`; no ignored runtime mirrors are used. The Phase 7 full browser journey and workflow job inventory are not Phase 6 additions.

## Pattern Assignments

### `CMakeLists.txt` (config, transform)

**Analog:** `CMakeLists.txt` (tracked)

**Package identity/fingerprint** (lines 72-91): Put the ordered profile/configuration set in the identity string before hashing it into both toolchain and build IDs. Keep this same canonical ordering wherever the identity is emitted.

```cmake
set(_libfuturo_web_identity
  "package=libfuturo-web\ncore=muhtari\napi=${_muhtari_verified_api_revision}\nversion=${_muhtari_verified_version}\nsource=${_muhtari_verified_revision}\nprofile=muhtari-ntsc-v2\nconfiguration=muhtari-ntsc-battery-diagnostic\n...")
string(SHA256 LIBFUTURO_WEB_TOOLCHAIN_ID "${_libfuturo_web_identity}")
string(SHA256 _libfuturo_web_build_fingerprint
  "${_libfuturo_web_identity}source-tree=${LIBFUTURO_GIT_REVISION}")
```

### `cmake/libfuturoWebConfig.cmake.in` (config, transform)

**Analog:** `cmake/libfuturoConfig.cmake.in` and the current web package template.

The configured package metadata exports one exact `PROFILE_ID` and `CONFIGURATION_ID`. Evolve this template to expose the canonical ordered profile/configuration set without adding a second artifact or relying on a consumer-side hardcoded fallback.

### `scripts/check-browser-package.sh` (utility, batch)

**Analog:** `scripts/check-browser-package.sh` (tracked)

**Relocated consumer identity** (lines 410-424) passes the route's expected core and exact profile/configuration into the installed consumer configure. **Evidence identity** (lines 495-524) records archive digests, build ID, and package identity in the consumer report. Extend both seams with the same ordered pair set; retain the existing one route and pin.

```bash
-DEXPECTED_PROFILE_ID=muhtari-ntsc-v2 \
-DEXPECTED_CONFIGURATION_ID=muhtari-ntsc-battery-diagnostic
```

```js
package: { target: "libfuturo::web", core: "muhtari", core_version: "0.11.1",
  profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-battery-diagnostic",
  libfuturo_build_id: process.env.LIBFUTURO_WEB_BUILD_ID, ... },
```

### `tests/web-consumer/CMakeLists.txt` (config, transform)

**Analog:** `tests/web-consumer/CMakeLists.txt` (tracked)

**Installed-only resolution and assertions** (lines 24-37) use one explicit relocated config directory with `NO_DEFAULT_PATH`, then fail closed if package metadata differs. **Compile definitions/artifacts** (lines 101-124) bind consumer expectations and copy the host, page, save module, and palette notice into the package.

```cmake
set(libfuturo_web_DIR "${_expected_prefix}/lib/cmake/libfuturo-web")
find_package(libfuturo_web CONFIG REQUIRED NO_DEFAULT_PATH)
if(NOT "${libfuturo_web_PROFILE_ID}" STREQUAL "${EXPECTED_PROFILE_ID}" OR
   NOT "${libfuturo_web_CONFIGURATION_ID}" STREQUAL "${EXPECTED_CONFIGURATION_ID}")
  message(FATAL_ERROR "Installed browser package identity differs from the selected route")
endif()
```

Keep the consumer self-contained against installed public headers/archives; continue relocating the updated notice with the browser artifacts.

### `tests/web-consumer/consumer.c` (controller, request-response)

**Analog:** `tests/web-consumer/consumer.c` (tracked)

**Public profile query** (lines 112-137) validates public metadata before marking the consumer usable. The selected descriptor should provide active geometry, audio capacity, input mask, and media capability; static arrays remain sized to the allowlist maxima. Keep calls behind `g_profile_validated` and reject unsupported media at this C boundary as well as in JavaScript.

```c
const lf_status status =
    lf_get_profile(EXPECTED_PROFILE_ID, EXPECTED_CONFIGURATION_ID, &profile);
g_profile_validated = status == LF_OK && profile.profile_id != NULL &&
    strcmp(profile.profile_id, EXPECTED_PROFILE_ID) == 0 &&
    profile.video_format == LF_VIDEO_INDEX8 &&
    profile.audio_encoding == LF_AUDIO_S16_NATIVE &&
    profile.max_audio_samples_per_call == LFWEB_MAX_AUDIO_SAMPLES &&
    strcmp(profile.effective_configuration_id, EXPECTED_CONFIGURATION_ID) == 0;
```

**Bounded advance and errors** (lines 296-379) construct one public `lf_run_request`, validate returned format/extents/sample count before setting output valid, then reject buttons outside the accepted mask. Adapt checks to active profile extents while preserving the maximum buffers.

### `tests/web-consumer/consumer-host.js` (controller, event-driven / streaming)

**Analog:** `tests/web-consumer/consumer-host.js` (tracked)

**Validation before content reads** (lines 424-488) calls `profileMatches()` before even reading `File.size`, then refuses empty/oversized content before `arrayBuffer()`. Keep that ordering for the selected exact profile/configuration.

```js
if (!profileMatches()) {
  state.lastSelection = "profile-refused";
  resetRejectedSelection(FILE_ERROR);
  finishRead();
  return;
}
const bytes = new Uint8Array(await selected.arrayBuffer());
```

**Render and pacing** (lines 205-217, 658-675) copy raw INDEX8 pixels through a `Uint32Array` table into one opaque RGBA `ImageData`, and carry a rational frame deadline without catch-up work. Preserve this conversion shape for PAL with its own pinned table; recreate the `ImageData` whenever the stopped profile transition changes canvas dimensions.

```js
const rgb = palette[raw[index]];
pixels[at] = (rgb >>> 16) & 255;
pixels[at + 1] = (rgb >>> 8) & 255;
pixels[at + 2] = rgb & 255;
pixels[at + 3] = 255;
context.putImageData(image, 0, 0);
```

**Session cleanup and storage gate** (lines 269-304, 874-918, 981-1019): the current host calls media copy before building save identity/opening IndexedDB; each frame copies media after advance; stop invalidates callbacks before cancellation, clears input/audio, destroys the C instance once, clears content and canvas. A PAL capability branch must precede all of those media/save operations. Reuse the generation invalidation and cleanup ordering for profile changes, then reset cadence and require fresh file selection.

### `tests/web-consumer/consumer.html` (component, event-driven)

**Analog:** `tests/web-consumer/consumer.html` (tracked)

Use the existing visible associated-label and control-group conventions (lines 85-109). Put the NTSC/PAL selector before file selection, keep a visible save-disabled explanation for PAL, and keep the existing save controls present.

```html
<label for="content-file">Choose a local .a78 file</label>
<input id="content-file" type="file" accept=".a78">
<div id="save-controls" role="group" aria-label="Battery save controls">
  <button id="delete-save" type="button" disabled>Delete saved battery data for this game</button>
</div>
<canvas id="playfield" width="320" height="242" tabindex="0"
  aria-label="Atari 7800 playfield" aria-describedby="instructions"></canvas>
```

### `tests/installed-macos-host/MUHTARI-PALETTE-NOTICES.md` (config, transform)

**Analog:** same tracked notice file.

**Provenance and redistribution** (lines 1-23) records the copied table, exact upstream source/revisions, dual MIT/BSD-3-Clause terms, approximation limit, and requirement to ship the notice with relocated artifacts. Extend this notice for the released v0.12.0 PAL table and retain both license texts; do not claim hardware calibration.

### `tests/browser/battery-save-contract.test.mjs` (test, request-response / event-driven)

**Analog:** same tracked Node contract test.

The `node:test` file reads the real HTML/host/CMake/C sources, runs the host in a VM with fake DOM elements, a fake IndexedDB that records operations, and a fake public bridge (lines 1-67 and `makeHarness`). Existing save lifecycle assertions (lines 471-500) check that selection performs restore lookup without advancing the guest and that save acknowledgement follows completed readback. Extend this focused harness for selector transitions, canvas recreation, input/audio bounds, PAL pixels, and zero media/IndexedDB operations; don't route these checks through the full pinned-Chrome scenario.

### `tests/browser/qualification.mjs`, `qualification-fixtures.mjs`, `qualification.test.mjs` (utility/tests, transform)

**Analogs:** the named tracked files.

`qualification.mjs` projects only reviewed input fields (737-755), validates package identity field types (457-473), then compares browser evidence against the consumer identity (875-886). `qualification-fixtures.mjs` builds the matching `consumerReport().package` object (93-106); `qualification.test.mjs` checks the exact route and rejects single-field identity mutations (23-72, 460-485). Carry the ordered profile/configuration pairs consistently through fixture, report projection/validation, and mutation controls so evidence cannot silently fall back to one profile. Preserve current scenario inventory and sanitized evidence policy.

## Shared Patterns

### Public metadata and failure ordering

**Sources:** `tests/web-consumer/consumer.c:112-137`, `tests/web-consumer/consumer-host.js:424-488`  
**Apply to:** C consumer and browser host.

Validate the exact public profile/configuration before reading content or advancing. Use profile metadata for active extents and capabilities; retain maximum allocation capacity only as storage bounds.

### Session lifecycle and no-media capability

**Sources:** `tests/web-consumer/consumer-host.js:874-918`, `981-1019`; `tests/web-consumer/consumer.c:224-269`  
**Apply to:** host profile transition and C media wrapper.

Invalidate callbacks before resource cleanup; clear input and queued audio, destroy once, discard the old content/save selection, reset cadence, resize/recreate canvas storage, and require fresh content. For PAL, return before media-copy, identity, restore, and IndexedDB work in the host and refuse media calls again in C.

### Package/evidence identity and notices

**Sources:** `CMakeLists.txt:72-91`, `scripts/check-browser-package.sh:410-424,495-524`, `tests/browser/qualification.mjs:737-755,875-886`, `tests/web-consumer/CMakeLists.txt:121-124`  
**Apply to:** package, consumer route, evidence, and relocated artifacts.

Bind one canonical ordered pair set in the fingerprint and every consumer/evidence identity surface. Continue shipping the palette notice with the relocated page/host artifacts; keep reports sanitized and tied to exact source/build/artifact identities.

## No Analog Found

None among the scoped files. The released PAL palette itself must be copied from the exact upstream v0.12.0 commit specified in `06-CONTEXT.md`; it is not sourced from a second local implementation.

## Metadata

**Analog search scope:** `CMakeLists.txt`, `scripts/`, `tests/web-consumer/`, `tests/browser/`, `tests/installed-macos-host/`  
**Files scanned:** 12 tracked analog files plus the phase context/research
**Pattern extraction date:** 2026-11-11
