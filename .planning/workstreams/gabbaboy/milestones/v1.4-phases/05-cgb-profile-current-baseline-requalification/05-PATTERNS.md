# Phase 5: CGB Profile Current-Baseline Requalification - Pattern Map

**Mapped:** 2026-11-14
**Files analyzed:** 11 named implementation, test, route, and guidance files
**Analogs found:** 11 / 11 (using the existing DMG route in the same files where it is the closest match)

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `src/gabbaboy_adapter.c` | adapter | request-response, transform | Existing DMG path in `src/gabbaboy_adapter.c`; adapter lifecycle in `src/muhtari_adapter.c` | exact in-file / role-match |
| `src/libfuturo_internal.h` | model/interface | request-response | `src/libfuturo_internal.h` Muhtari declarations | exact in-file |
| `tests/installed-consumer/gabbaboy_session.c` | test | request-response | Existing DMG scenarios in the same file; `tests/installed-consumer/muhtari_session.c` | exact in-file / role-match |
| `tests/installed-consumer/gabbaboy_oracle.h` | utility | transform | Existing DMG literal oracle in the same file; `tests/installed-consumer/muhtari_oracle.h` for independent fixture-output assertions | exact in-file / role-match |
| `tests/installed-consumer/relocate-gabbaboy.sh` | test/utility | file-I/O, batch | `tests/installed-consumer/relocate-muhtari-api8.sh` | role-match |
| `tests/installed-consumer/CMakeLists.txt` | config | batch | Existing GabbaBoy installed CTests in the same file | exact in-file |
| `CMakeLists.txt` | config | batch | Existing GabbaBoy source/installed CTests in the same file | exact in-file |
| `cmake/ValidateGabbaBoyResults.cmake` | utility | batch, transform | Existing DMG source/installed validation in the same file | exact in-file |
| `scripts/check.sh` | utility | batch, file-I/O | Existing GabbaBoy source route and report handling in the same file | exact in-file |
| `docs/gabbaboy-profile.md` | documentation | n/a | Existing DMG contract and evidence-limit sections in the same guide | exact in-file |
| `docs/support/gabbaboy-cgb-v1.md` | documentation | n/a | `docs/support/gabbaboy-dmg-mbc5-battery.md` | role-match |

## Pattern Assignments

### `src/gabbaboy_adapter.c` (adapter, request-response and transform)

**Analog:** Existing DMG route in `src/gabbaboy_adapter.c`; `src/muhtari_adapter.c` provides a second adapter example for profile metadata and core-info validation.

The module imports its internal interface and only its selected core dependency (lines 1-6):

```c
#include "libfuturo_internal.h"

#include <gabbaboy/gabbaboy.h>

#include <limits.h>
#include <string.h>
```

Keep profile and configuration selection centralized, then report all output contract fields in one `lf_profile` initializer (lines 185-195, 198-227):

```c
lf_status lf_gabbaboy_validate_configuration(const char *profile_id,
                                             const char *configuration_id) {
  if (!is_known_profile_id(profile_id)) {
    return LF_INVALID_ARGUMENT;
  }
  return configuration_id == NULL ||
                 strcmp(configuration_id,
                        is_cgb_profile_id(profile_id)
                            ? k_cgb_configuration_id
                            : k_dmg_configuration_id) == 0
             ? LF_OK : LF_UNSUPPORTED;
}

const int cgb_profile = is_cgb_profile_id(profile_id);
*out = (lf_profile){
    .struct_size = sizeof(*out),
    .profile_id = cgb_profile != 0 ? k_cgb_profile_id : k_dmg_profile_id,
    .core_id = k_core_id,
    .build_id = LF_BUILD_ID,
    .api_revision = 1U,
    .behavior_revision = cgb_profile != 0 ? 1U : 3U,
    .input_mask = LF_GABBABOY_INPUT_MASK,
    .max_work_units = 1U,
    .max_guest_units = UINT32_MAX,
    .atomic_quantum_units = 1U,
    .max_overshoot_units = 0U,
    .time_unit = LF_TIME_FRAME,
    .input_sampling = LF_INPUT_AT_ADVANCE_START,
    .video_format = cgb_profile != 0 ? LF_VIDEO_RGB24 : LF_VIDEO_INDEX8,
    .audio_encoding = LF_AUDIO_S16_NATIVE,
    .audio_layout = LF_AUDIO_INTERLEAVED,
    .video_width = LF_GABBABOY_VIDEO_WIDTH,
    .video_height = LF_GABBABOY_VIDEO_HEIGHT,
    .video_bytes_per_pixel = cgb_profile != 0
                                 ? LF_GABBABOY_RGB24_BYTES_PER_PIXEL
                                 : 1U,
    .audio_rate_numerator = 48000U,
    .audio_rate_denominator = 1U,
    .audio_channels = 2U,
    .min_video_stride_bytes = LF_GABBABOY_VIDEO_WIDTH *
                              (cgb_profile != 0
                                   ? LF_GABBABOY_RGB24_BYTES_PER_PIXEL
                                   : 1U),
    .max_audio_samples_per_call = LF_GABBABOY_MAX_AUDIO_SAMPLES,
    .media_extent_bytes = 0U,
    .max_content_bytes = LF_GABBABOY_ROM_BYTES,
    .effective_configuration_id = cgb_profile != 0
                                     ? k_cgb_configuration_id
                                     : k_dmg_configuration_id,
    .frame_rate_numerator = 262144U,
    .frame_rate_denominator = 4389U,
};
```

The load path validates profile/configuration, probes and vets the candidate before invoking the mutating core load (lines 366-395):

```c
status = lf_gabbaboy_validate_configuration(
    state->cgb_profile != 0 ? k_cgb_profile_id : k_dmg_profile_id,
    request->configuration_id);
if (status != LF_OK) {
  return status;
}
core_error = gbb_probe_rom(state->cgb_profile != 0 ? GBB_PROFILE_CGB_CPU_E
                                                   : GBB_PROFILE_DMG_CPU_B,
                           (const uint8_t *)request->content_data,
                           request->content_size_bytes, &candidate_info);
if (core_error != GBB_OK) {
  return map_core_error(core_error);
}
if (!info_is_selected_rom(&candidate_info, state->cgb_profile)) {
  return LF_UNSUPPORTED;
}
core_error = gbb_load_rom(state->core,
                          (const uint8_t *)request->content_data,
                          request->content_size_bytes);
```

The checked-in branch currently expands validated RGB555 values into RGB24 only after a successful native frame copy (lines 626-635). Keep this transform separate from the test oracle:

```c
const uint16_t pixel = state->native_video->rgb555[
    row * (size_t)LF_GABBABOY_VIDEO_WIDTH + column];
const uint8_t red = (uint8_t)(pixel & UINT16_C(0x001F));
const uint8_t green = (uint8_t)((pixel >> 5U) & UINT16_C(0x001F));
const uint8_t blue = (uint8_t)((pixel >> 10U) & UINT16_C(0x001F));
destination[column * 3U] = (uint8_t)((red << 3U) | (red >> 2U));
destination[column * 3U + 1U] =
    (uint8_t)((green << 3U) | (green >> 2U));
```

**Error handling:** initialize public results to rejected/empty before validation, return mapped core failures directly, and avoid publishing output until request bounds and core results are valid. Preserve the existing MBC1 and MBC5 admission branches at lines 163-175 while extending profile handling.

### `src/libfuturo_internal.h` (model/interface, request-response)

**Analog:** The existing GabbaBoy declarations and neighboring Muhtari declarations in `src/libfuturo_internal.h`.

Keep internal core entry points grouped under `LF_HAS_GABBABOY`; the public ABI stays in the public header and is not changed here (lines 103-130):

```c
#if defined(LF_HAS_GABBABOY)
lf_status lf_gabbaboy_query_profile(const char *profile_id,
                                    const char *configuration_id,
                                    lf_profile *out);
lf_status lf_gabbaboy_validate_configuration(const char *profile_id,
                                             const char *configuration_id);
lf_status lf_gabbaboy_create(const char *profile_id,
                             lf_allocate_fn allocate,
                             lf_deallocate_fn deallocate,
                             void *allocator_context,
                             lf_gabbaboy_state **out);
void lf_gabbaboy_destroy(lf_gabbaboy_state **owned);
lf_status lf_gabbaboy_load(lf_gabbaboy_state *state,
                           const lf_load_request *request,
                           lf_load_result *out);
```

### `tests/installed-consumer/gabbaboy_session.c` (test, request-response)

**Analog:** Existing DMG scenarios in this file; `tests/installed-consumer/muhtari_session.c` shows the same public-consumer metadata and sentinel-buffer style.

Assert the profile contract as a full set of observable values, including revision, timing, format, dimensions, stride, audio, limits, and configuration (lines 217-249). The scenario then creates only through public `lf_*` calls, seeds output spans with sentinels, advances, and verifies the exact public result (lines 251-333).

```c
static int cgb_profile_matches(const lf_profile *profile) {
  return profile->profile_id != NULL &&
         strcmp(profile->profile_id, "gabbaboy-cgb-v1") == 0 &&
         profile->api_revision == 1U &&
         profile->behavior_revision == 1U &&
         profile->video_format == LF_VIDEO_RGB24 &&
         profile->video_width == LF_GABBABOY_EXPECTED_FRAME_WIDTH &&
         profile->video_height == LF_GABBABOY_EXPECTED_FRAME_HEIGHT &&
         profile->video_bytes_per_pixel == 3U &&
         profile->min_video_stride_bytes == 480U &&
         profile->audio_encoding == LF_AUDIO_S16_NATIVE &&
         profile->audio_layout == LF_AUDIO_INTERLEAVED &&
         profile->audio_channels == 2U;
}
```

For invalid loads, assert both the status and that the selected guest remains loaded with its configuration (lines 485-495); for invalid advances, copy caller requests, use sentinel spans, and assert no actual work or span mutation (lines 606-649). Keep native and compatibility fixtures as separate header-selected cases, not a host mode flag (lines 497-603).

### `tests/installed-consumer/gabbaboy_oracle.h` (utility, transform)

**Analog:** Existing DMG literal oracle in this header. `tests/installed-consumer/muhtari_oracle.h` is a role-match for independent, fixture-derived consumer expectations.

The CGB oracle computes expected RGB bytes from fixture behavior and hard-coded channel values; it must not call or share the adapter's RGB555 conversion helper (lines 39-65):

```c
static inline void lf_gabbaboy_cgb_expected_pixel(size_t x, size_t y,
                                                   int a_pressed,
                                                   uint8_t rgb[3]) {
  const int red_pixel = a_pressed != 0 && x < 8U && y < 8U &&
                        (x & 1U) == 0U;
  rgb[0] = red_pixel != 0 ? UINT8_C(255) : UINT8_C(0);
  rgb[1] = red_pixel != 0 ? UINT8_C(0) : UINT8_C(255);
  rgb[2] = 0U;
}
```

The matcher rejects null/undersized stride, iterates visible pixels, and leaves row-padding assertions to the session test. The compatibility-mode oracle is separate because that fixture's header selects a different palette path (lines 68-87).

### `tests/installed-consumer/relocate-gabbaboy.sh` (test/utility, file-I/O and batch)

**Analog:** `tests/installed-consumer/relocate-muhtari-api8.sh` for scratch staging, moved-prefix downstream configure/build/test, and identity-bound report production.

Use a per-process macOS deny profile for checkout/build paths. The script probes that the profile blocks reads, then runs each bounded downstream stage inside it; it does not chmod live paths (lines 105-140):

```sh
printf '(version 1)\n(allow default)\n(deny file-read* (subpath "%s"))\n(deny file-write* (subpath "%s"))\n(deny file-read* (subpath "%s"))\n(deny file-write* (subpath "%s"))\n' \
  "$ROOT_DIR" "$ROOT_DIR" "$BUILD_DIR" "$BUILD_DIR" > "$SANDBOX_PROFILE"
```

The exact stage wrapper preserves the bounded invocation status and records
path isolation in the report (lines 117-140):

```sh
if run_bounded "$stage_name" "$timeout_limit" \
    "$SANDBOX_EXEC" -f "$SANDBOX_PROFILE" "$@"; then
  stage_status=0
else
  stage_status=$?
fi
[ "$stage_status" -eq 0 ] || return "$stage_status"
printf 'isolation_stage=%s checked_paths=checkout,build availability=unavailable,unavailable result=passed\n' \
  "$stage_name" >> "$REPORT_TMP"
```

The paired report must bind current LibFuturo source/fingerprint, pinned core, generated fixtures, package, and consumer. The installed route currently writes `installed_tests=19` and emits `tests=19` (lines 520, 582).

### `tests/installed-consumer/CMakeLists.txt` (config, batch)

**Analog:** Existing installed GabbaBoy registrations in the same file; the same consumer executable receives explicit scenario arguments.

Register CGB session, refusal, and boundary modes with expected output markers and bounded timeouts (lines 447-464):

```cmake
add_test(NAME gabbaboy_installed_cgb_session
  COMMAND "$<TARGET_FILE:gabbaboy_installed_consumer>" --cgb-session)
set_tests_properties(gabbaboy_installed_cgb_session PROPERTIES
  PASS_REGULAR_EXPRESSION
    "gabbaboy_cgb_source_session: source=\${EXPECTED_GABBABOY_SOURCE_REVISION} profile=gabbaboy-cgb-v1 configuration=gabbaboy-cgb-default interval=140448 fixture=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac video=rgb24 input=A audio=stereo-s16 result=pass"
  TIMEOUT 30)
```

### `CMakeLists.txt` (config, batch)

**Analog:** Existing GabbaBoy source CTests and aggregate installed route in this file.

For source tests, use the shared source consumer with a mode argument and make the exact evidence line part of the CTest pass condition (lines 937-957). Keep the aggregate installed route as one required, serial test with its own timeout (lines 1020-1030):

```cmake
add_test(NAME gabbaboy_installed_consumer
  COMMAND /bin/sh
    "${CMAKE_CURRENT_SOURCE_DIR}/tests/installed-consumer/relocate-gabbaboy.sh"
    "${CMAKE_BINARY_DIR}")
file(APPEND "${_required_tests}" "gabbaboy_installed_consumer\n")
set_tests_properties(gabbaboy_installed_consumer PROPERTIES
  LABELS "gabbaboy-installed"
  PASS_REGULAR_EXPRESSION
    "gabbaboy_installed_consumer: route=installed tests=19 result=pass"
  TIMEOUT 1200
  RUN_SERIAL TRUE)
```

### `cmake/ValidateGabbaBoyResults.cmake` (utility, batch and transform)

**Analog:** Existing DMG source/installed route validation in this file.

Mirror each required CTest name and exact marker for the source route and installed route (lines 532-552 and 578-597). Validate each report's fixed profile/configuration/fixture identity, then compare source and installed report identity fields as a pair (lines 623-645 and 1026-1042). Keep artifact hashes route-local because installation can normalize static archives.

~~~cmake
    "cgb_profile|gabbaboy-cgb-v1"
    "cgb_configuration|gabbaboy-cgb-default"
    "cgb_fixture_bytes|32768"
    "cgb_fixture_sha256|sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac"
~~~

### `scripts/check.sh` (utility, batch and file-I/O)

**Analog:** Existing GabbaBoy source test list, source report construction, and installed report extraction in this file.

The canonical script's required-source loop enumerates all CGB source cases alongside DMG/MBC5/API compatibility coverage (lines 606-630). Its marker table must agree with the source test output and result validator (lines 785-801).

~~~text
gabbaboy_installed_consumer|gabbaboy_installed_consumer: route=installed tests=16 result=pass
~~~

**Confirmed consistency defect:** line 798 currently expects `gabbaboy_installed_consumer: route=installed tests=16 result=pass`; root `CMakeLists.txt:1028` and `tests/installed-consumer/relocate-gabbaboy.sh:520,582` use/emit `tests=19`. Reconcile the canonical check marker with the already-required 19-test installed inventory before the full route.

### `docs/gabbaboy-profile.md` (documentation, n/a)

**Analog:** Existing DMG package guide and its CGB/support-record cross-references in this file.

Keep the guide's package install instructions, profile distinction, and evidence limits aligned. It already identifies the CGB profile as separate (lines 3-13), says unsupported DMG cartridge topologies remain refused (153-158), and cross-links the CGB record and fixture provenance (190-198). Do not imply that the DMG battery routes establish CGB persistence.

~~~markdown
`gabbaboy-cgb-v1` CGB-CPU-E profile and its evidence limits are recorded in the
[CGB support record](support/gabbaboy-cgb-v1.md).
~~~

### `docs/support/gabbaboy-cgb-v1.md` (documentation, n/a)

**Analog:** `docs/support/gabbaboy-dmg-mbc5-battery.md` for fixture provenance, host/core responsibility, exact evidence boundary, and explicit exclusions.

Use a short record structure: selected pinned model and configuration, generated fixture behavior, contract table, local consumer evidence, then explicit unsupported claims. The existing draft does this at lines 1-7, 9-28, and 35-53. Keep only local macOS arm64 fixture-level evidence and name the source/installed consumer boundary.

~~~markdown
## Evidence and limits

The selected source consumer and relocated installed consumer passed on local
macOS arm64.
~~~

## Shared Patterns

### Public consumer boundary and optional profile

**Source:** `src/gabbaboy_adapter.c:198-250, 280-333`; `tests/installed-consumer/gabbaboy_session.c:251-333`.

Profile metadata and lifecycle run through the established `lf_*` API. Preserve the profile/configuration IDs, default-off packaging, and public ABI/enums. Let the ROM header select native CGB or DMG-compatibility behavior.

### Refusal and caller-state preservation

**Source:** `src/gabbaboy_adapter.c:347-395, 646-707`; `tests/installed-consumer/gabbaboy_session.c:485-495, 606-649`.

Probe and reject content before replacing the active guest. Validate output spans before guest work; tests seed outputs and prove failed calls leave the caller spans and selected guest unchanged.

### Independent output oracle and boundary cases

**Source:** `tests/installed-consumer/gabbaboy_oracle.h:39-87`; `tests/installed-consumer/gabbaboy_session.c:652-769`.

Keep RGB24 expectations as fixture-derived literals independent of adapter conversion. Cover stride 479/480, exact and undersized extents, audio 1607/1608 scalar values, padding/tail preservation, and arithmetic overflow.

### Installed evidence and isolation

**Source:** `tests/installed-consumer/relocate-gabbaboy.sh:105-140, 520-582`; `cmake/ValidateGabbaBoyResults.cmake:623-645, 1026-1042`.

Stage and move the package outside the checkout, run the consumer with per-process checkout/build denial, and bind paired reports to the exact source, dependency, fixtures, package, consumer, and CTest results. Keep the canonical route and CI topology intact.

### Test inventory agreement

**Source:** `CMakeLists.txt:937-957, 1020-1030`; `scripts/check.sh:606-630, 785-801`; `cmake/ValidateGabbaBoyResults.cmake:532-552, 578-597`.

Keep scenario arguments, expected marker strings, CTest inventory, validator marker sets, and canonical manifest in agreement. The current installed count mismatch is the known exception to correct.

## No Analog Found

| File or behavior | Gap | Planning guidance |
|------------------|-----|-------------------|
| RGB555-to-RGB24 conversion oracle | No separate existing project oracle for this exact CGB color expansion. The CGB literal functions are already in the scoped oracle header, but no other core implements the same transform. | Retain the independent fixture-derived literal oracle and boundary checks; do not derive expected RGB from adapter code or add another shared conversion helper. |

## Metadata

**Tracked analogs verified:** `git ls-files` confirmed the named analog sources are tracked; no ignored runtime/capability mirrors are referenced.
**Analog search scope:** GabbaBoy and Muhtari adapters, installed consumers/oracles, relocation scripts, CMake/CTest route declarations, result validation, canonical check script, and GabbaBoy support guides.
**Pattern extraction date:** 2026-11-14
**Execution:** Read-only inspection only; no tests or implementation commands were run.
