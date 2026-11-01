# Phase 02: Real-Core Session and Defined Failures - Pattern Map

**Mapped:** 2026-10-31  
**Files analyzed:** 9  
**Close analogs found:** 8 / 9 (the cartridge builder has only a partial test-data analog)

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `include/libfuturo/libfuturo.h` | model (public C contract) | request-response | `include/libfuturo/libfuturo.h` | exact |
| `src/synthetic.c` | service / profile dispatch | request-response, transform | `src/synthetic.c` | role-match |
| `src/nesturbator_adapter.c` | service / core adapter | request-response, transform | `src/synthetic.c` | role-match |
| `tests/generated_nrom.c` | test utility / fixture builder | transform | `tests/synthetic_oracle.h` | partial |
| `tests/nesturbator_session.c` | test / public consumer | request-response | `tests/synthetic_session.c` | exact harness; partial core integration |
| `tests/synthetic_boundaries.c` | test / failure scenarios | request-response | `tests/synthetic_boundaries.c` | exact |
| `CMakeLists.txt` | config / build and test registration | batch | `CMakeLists.txt` | exact |
| `scripts/check.sh` | utility / canonical verification | batch | `scripts/check.sh` | exact |
| `docs/nesturbator-seams.md` | documentation / profile contract | transform | `docs/synthetic-profile.md` | role-match |

These are the files named or directly implied by the Phase 02 research and roadmap: add a real profile through the current public boundary, generate owned cartridge bytes, extend the deterministic failure suite, and require the new consumer in the existing route. The docs row is an inferred update so the successful profile's limits and postconditions stay documented. No UI, device, browser, or account files apply.

All analog paths above were verified as git-tracked with `git ls-files -- <path>`. The new adapter, consumer, and fixture-builder paths are proposed targets, not existing analogs. `cmake/NesturbatorProbe.cmake` and `tests/nesturbator_probe.c` are tracked and remain useful source-pin/lifecycle references, but the research does not require changing them.

## Pattern Assignments

### `include/libfuturo/libfuturo.h` (public C contract, request-response)

**Analog:** `include/libfuturo/libfuturo.h`

Keep the C boundary opaque-owned, C-compatible, and explicit about status and output metadata. Add only fields and enums needed to describe the accepted frame profile; preserve the `struct_size` convention and caller-owned output buffers.

**Public type and status pattern** (lines 11-20, 53-66):

```c
typedef struct lf_instance lf_instance;

typedef enum lf_status {
  LF_OK = 0,
  LF_INVALID_ARGUMENT = 1,
  LF_UNSUPPORTED = 2,
  LF_LIMIT_EXCEEDED = 3,
  LF_BUFFER_TOO_SMALL = 4,
  LF_RESOURCE_EXHAUSTED = 5
} lf_status;

typedef enum lf_stop_reason {
  LF_STOP_BUDGET_REACHED = 1,
  LF_STOP_REJECTED = 2
} lf_stop_reason;
```

**Extensible request/result records and declarations** (lines 73-105, 142-152):

```c
typedef struct lf_run_request {
  size_t struct_size;
  uint32_t work_units;
  uint8_t *video_data;
  size_t video_capacity_bytes;
  size_t video_stride_bytes;
  int16_t *audio_data;
  size_t audio_capacity_samples;
} lf_run_request;

typedef struct lf_run_result {
  size_t struct_size;
  uint32_t requested_units;
  uint32_t actual_units;
  uint32_t overshoot_units;
  uint32_t sampled_buttons;
  uint32_t video_valid;
  uint32_t audio_valid;
  uint64_t cumulative_units;
  lf_time_unit time_unit;
  lf_stop_reason stop_reason;
  lf_video_format video_format;
  lf_audio_encoding audio_encoding;
  lf_audio_layout audio_layout;
  uint32_t video_width;
  uint32_t video_height;
  uint32_t audio_rate_numerator;
  uint32_t audio_rate_denominator;
  uint32_t audio_channels;
  size_t video_stride_bytes;
  size_t video_extent_bytes;
  size_t audio_produced_samples;
} lf_run_result;

lf_status lf_get_profile(const char *profile_id, lf_profile *out);
lf_status lf_get_capability(const char *profile_id, lf_capability capability,
                            uint32_t *supported);
lf_status lf_create(const char *profile_id, const lf_create_options *options,
                    lf_instance **out);
lf_status lf_destroy(lf_instance **owned);
lf_status lf_set_input(lf_instance *instance, const lf_input *input);
lf_status lf_advance(lf_instance *instance, const lf_run_request *request,
                     lf_run_result *out);
lf_status lf_copy_media(lf_instance *instance, uint8_t *destination,
                        size_t capacity_bytes, lf_media_info *out);
```

The phase's new load contract should fit the same status vocabulary and say what happens to the active instance on invalid, unsupported, over-limit, and allocation-failure results. The header alone is not the place to imply crash isolation; the linked core remains trusted in-process code.

---

### `src/synthetic.c` (service and profile dispatch, request-response)

**Analog:** `src/synthetic.c`

This file currently combines profile identity/capability reporting, instance ownership, input, bounded execution, and error postconditions. Extend its public API dispatch to the second profile or make a deliberate shared-dispatch extraction; `src/nesturbator_adapter.c` alone cannot serve the common API while the public entry points and opaque instance implementation remain synthetic-only.

**Imports and profile definition** (lines 1-4, 44-77):

```c
#include <libfuturo/libfuturo.h>

#include <stdlib.h>
#include <string.h>

static int is_synthetic_profile(const char *profile_id) {
  return profile_id != NULL && strcmp(profile_id, k_profile_id) == 0;
}

static void fill_profile(lf_profile *out) {
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = k_profile_id,
      .core_id = k_core_id,
      .build_id = LF_BUILD_ID,
      .api_revision = 1U,
      .behavior_revision = 1U,
      .input_mask = LF_SYNTHETIC_INPUT_MASK,
      .max_work_units = LF_SYNTHETIC_MAX_WORK_UNITS,
      .max_guest_units = LF_SYNTHETIC_MAX_GUEST_UNITS,
      .atomic_quantum_units = 1U,
      .max_overshoot_units = 0U,
      .time_unit = LF_TIME_SYNTHETIC_STEP,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = LF_VIDEO_GRAY8,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_SYNTHETIC_VIDEO_WIDTH,
      .video_height = LF_SYNTHETIC_VIDEO_HEIGHT,
      .video_bytes_per_pixel = 1U,
      .audio_rate_numerator = LF_SYNTHETIC_AUDIO_RATE_NUMERATOR,
      .audio_rate_denominator = LF_SYNTHETIC_AUDIO_RATE_DENOMINATOR,
      .audio_channels = 1U,
      .min_video_stride_bytes = LF_SYNTHETIC_VIDEO_WIDTH,
      .max_audio_samples_per_call =
          LF_SYNTHETIC_MAX_WORK_UNITS * LF_SYNTHETIC_AUDIO_SAMPLES_PER_STEP,
      .media_extent_bytes = LF_SYNTHETIC_MEDIA_EXTENT,
  };
}
```

**Record validation and deterministic result initialization** (lines 242-264):

```c
if (out == NULL) {
  return LF_INVALID_ARGUMENT;
}
if (out->struct_size != sizeof(*out)) {
  return LF_INVALID_ARGUMENT;
}
*out = (lf_run_result){
    .struct_size = sizeof(*out),
    .stop_reason = LF_STOP_REJECTED,
};
fill_run_metadata(out);

if (instance == NULL) {
  return LF_INVALID_ARGUMENT;
}
out->cumulative_units = instance->cumulative_units;
if (request == NULL) {
  return LF_INVALID_ARGUMENT;
}
if (request->struct_size != sizeof(*request)) {
  return LF_INVALID_ARGUMENT;
}
```

Continue the direct `lf_status` returns. The function then validates checked extents, work limits, and capacities (lines 265-295) before guest progress. The existing file has no real cartridge-load transaction or native A/V scratch-buffer pattern; use the Phase 02 research for those semantics, keeping adapter metadata unchanged until core load succeeds.

---

### `src/nesturbator_adapter.c` (service / core adapter, request-response and transform)

**Analog:** `src/synthetic.c`; integration-boundary reference: `tests/nesturbator_probe.c`

The synthetic implementation is the closest project-owned service pattern for profile metadata, status returns, checked sizes, and output validity. The probe only demonstrates exact pin identity and create/destroy, so it is not evidence of a working frame adapter.

**Checked output-extent arithmetic** (from `src/synthetic.c`, lines 91-104):

```c
static int checked_video_extent(size_t stride, size_t *extent) {
  const size_t rows_before_last = (size_t)LF_SYNTHETIC_VIDEO_HEIGHT - 1U;
  const size_t width = (size_t)LF_SYNTHETIC_VIDEO_WIDTH;
  size_t row_offset = 0U;

  if (rows_before_last != 0U && stride > SIZE_MAX / rows_before_last) {
    return 0;
  }
  row_offset = rows_before_last * stride;
  if (width > SIZE_MAX - row_offset) {
    return 0;
  }
  *extent = row_offset + width;
  return 1;
}
```

Use this checked-arithmetic style for host-side frame extents and capacities. The native core's video call has no capacity parameter, so allocate bounded adapter-owned native scratch before entering the core, then convert/copy to host buffers and mark A/V valid only after a complete frame. Keep per-frame input sampling, cumulative guest counters, stop reason, and output validity as separate result facts.

**Existing exact-pin consumer setup** (from `tests/nesturbator_probe.c`, lines 12-32, 41-44):

```c
#define EXPECTED_NESTURBATOR_SOURCE_REVISION "2338608ab184f040620a30d17756f5e06a42d4e3"

int main(void) {
  if (strcmp(LIBFUTURO_NESTURBATOR_SOURCE_REVISION,
             EXPECTED_NESTURBATOR_SOURCE_REVISION) != 0) {
    fprintf(stderr,
            "nesturbator_probe: source_revision_mismatch expected=%s actual=%s\n",
            EXPECTED_NESTURBATOR_SOURCE_REVISION,
            LIBFUTURO_NESTURBATOR_SOURCE_REVISION);
    return EXIT_FAILURE;
  }
  nesturbator_config config;
  memset(&config, 0, sizeof(config));
  config.size = (uint32_t)sizeof(config);
  config.abi = NESTURBATOR_ABI_VERSION;
  nesturbator *instance = NULL;
  nesturbator_status status = nesturbator_create(&config, &instance);
  if (status != NESTURBATOR_OK) {
    fprintf(stderr, "nesturbator_probe: create failed with status %u\n",
            (unsigned)status);
    return EXIT_FAILURE;
  }
  if (instance == NULL) {
    fputs("nesturbator_probe: create succeeded without an instance\n", stderr);
    return EXIT_FAILURE;
  }

  nesturbator_destroy(instance);
  printf("nesturbator_probe: source=%s lifecycle=create,destroy result=pass\n",
         LIBFUTURO_NESTURBATOR_SOURCE_REVISION);
  return EXIT_SUCCESS;
}
```

Preserve the project pin and use only the upstream public C API. Do not copy a second NES machine or include upstream test helpers in the project fixture.

---

### `tests/nesturbator_session.c` (public consumer test, request-response)

**Analog:** `tests/synthetic_session.c`

Use the consumer-side test structure, but keep expected pixels, audio samples, dimensions, progress, and stop behavior independent and literal. A real-core source pin or a successful call is not an output oracle.

**Request record initialization** (from `tests/synthetic_session.c`, lines 112-120):

```c
lf_run_request request = {
    .struct_size = sizeof(request),
    .work_units = expected->requested_units,
    .video_data = video[row_index],
    .video_capacity_bytes = sizeof(video[row_index]),
    .video_stride_bytes = 2U,
    .audio_data = audio[row_index],
    .audio_capacity_samples = sizeof(audio[row_index]) / sizeof(audio[row_index][0]),
};
```

The existing test calls `lf_set_input` and `lf_advance` at lines 130-132, compares reported progress and format metadata with literal expectations at lines 133-153, checks pixels and audio samples against a separate oracle at lines 155-175, and verifies cleanup and host-buffer lifetime at lines 209-224. Keep the new core call behind `lf_*`; use `tests/nesturbator_probe.c` only for source identity/lifecycle coverage.

---

### `tests/generated_nrom.c` (test utility / fixture builder, transform)

**Closest partial reference:** `tests/synthetic_oracle.h`

`tests/synthetic_oracle.h` (lines 7-25) shows project-owned test values stored separately from implementation logic. It is only a partial match: it has literal expected rows, not a cartridge-byte generator. Keep the NROM generator and expected observations project-owned and deterministic, record its construction inputs/hash as required by research, and do not copy third-party fixture code or track ROM binaries.

```c
typedef struct synthetic_oracle_row {
  uint32_t input_buttons;
  uint32_t requested_units;
  uint64_t cumulative_units;
  uint8_t video_bytes[4];
  int16_t audio_samples[4];
  size_t audio_sample_count;
  uint8_t media_bytes[4];
  uint64_t media_generation;
} synthetic_oracle_row;

static const synthetic_oracle_row synthetic_oracle_rows[3] = {
    {0U, 1U, 1U, {1U, 1U, 0U, 2U}, {16, -16, 0, 0}, 2U,
     {76U, 70U, 1U, 1U}, 1U},
    {1U, 2U, 3U, {3U, 5U, 1U, 8U}, {48, -48, 80, -80}, 4U,
     {76U, 70U, 3U, 5U}, 3U},
    {2U, 1U, 4U, {4U, 8U, 2U, 12U}, {128, -128, 0, 0}, 2U,
     {76U, 70U, 4U, 8U}, 4U},
};
```

The builder should expose a bounded byte span to the consumer and make ownership/lifetime explicit. No project analog assembles iNES headers, PRG, or CHR content.

---

### `tests/synthetic_boundaries.c` (failure tests, request-response)

**Analog:** `tests/synthetic_boundaries.c`

Extend the existing public-boundary suite instead of adding a test framework or relying on host OOM. It has a controlled allocator, canary buffers, a subject/reference pair, and a next-call oracle for failure atomicity.

**Controlled allocation failure** (lines 24-32, 47-72, 93-100):

```c
typedef struct allocation_tracker {
  size_t calls;
  size_t fail_on_call;
  size_t allocations;
  size_t frees;
  size_t live;
  size_t duplicate_frees;
  void *live_allocations[8];
} allocation_tracker;
```

```c
tracker->calls += 1U;
if (tracker->fail_on_call == tracker->calls) {
  return NULL;
}
```

**Failure postcondition and control comparison** (lines 444-452):

```c
if (!copy_media(subject, after_media, &after_info) ||
    memcmp(before_media, after_media, sizeof(before_media)) != 0 ||
    before_info.guest_generation != after_info.guest_generation ||
    before_info.extent_bytes != after_info.extent_bytes ||
    !compare_followup(subject, reference)) {
  (void)fprintf(stderr,
                "synthetic_boundaries: %s changed hidden state or follow-up\n",
                label);
  goto cleanup;
}
```

For load refusal or a known adapter allocation failure, seed subject and control with identical history, attempt the failing load on subject, then compare the next real frame and caller-visible metadata. Add unsupported and exact/one-under output-pressure cases to the existing test list in `test_advance_rejections` / the appropriate boundary group. Keep each scenario to one cause.

---

### `CMakeLists.txt` (config / required target and test registration, batch)

**Analog:** `CMakeLists.txt`

Build every public consumer as a separate C executable, link through the same library target the consumer uses, and register required tests via the shared helper so the timeout/manifest checks apply.

**Required-test helper and current target pattern** (lines 16-20, 50-85):

```cmake
function(add_required_consumer_test test_name target_name)
  add_test(NAME "${test_name}" COMMAND "$<TARGET_FILE:${target_name}>")
  set_tests_properties("${test_name}" PROPERTIES TIMEOUT 30)
  file(APPEND "${_required_tests}" "${test_name}\n")
  file(APPEND "${_required_targets}" "${target_name}\n")
endfunction()

add_library(libfuturo STATIC src/synthetic.c)
target_include_directories(libfuturo PUBLIC
  "$<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>"
)

add_executable(synthetic_boundaries tests/synthetic_boundaries.c)
target_link_libraries(synthetic_boundaries PRIVATE libfuturo)
add_required_consumer_test(synthetic_boundaries synthetic_boundaries)

add_executable(nesturbator_probe tests/nesturbator_probe.c)
target_link_libraries(nesturbator_probe PRIVATE nesturbator::nesturbator)
add_required_consumer_test(nesturbator_probe nesturbator_probe)
```

The real consumer must link to the public libfuturo library and the adapter implementation must link the already pinned `nesturbator::nesturbator`. Keep sanitizers and explicit timeouts for owned targets (lines 87-113). Do not add another build or dependency manager.

---

### `scripts/check.sh` (canonical verification utility, batch)

**Analog:** `scripts/check.sh`

Keep the existing command as the sole local/CI entry point. Register the real session and its fixture dependencies in CMake, then add its name and a meaningful consumer-result marker to the script's required evidence checks.

**Required test manifest and pass checks** (lines 171-218):

```bash
EXPECTED_REQUIRED_TESTS=(synthetic_tracer synthetic_session synthetic_boundaries oracle_negative_control nesturbator_probe)
for test_name in "${EXPECTED_REQUIRED_TESTS[@]}"; do
  if ! printf '%s\n' "${REQUIRED_TESTS[@]}" | grep -Fqx "$test_name"; then
    printf 'error: canonical required test is not registered: %s\n' "$test_name" >&2
    exit 3
  fi
done

if run_bounded "required CMake build" "$BUILD_TIMEOUT_SECONDS" \
    cmake --build "$BUILD_DIR" --target "${REQUIRED_TARGETS[@]}"; then
  :
else
  exit "$?"
fi
```

The remaining loop verifies each discovered required test passed and currently checks the probe marker (lines 186-225). Preserve the exact pin marker and require a real session marker that demonstrates load/frame/output assertions ran. Do not dispatch hosted CI from this pattern task; research states the one prior allowance is spent.

---

### `docs/nesturbator-seams.md` (profile/contract documentation, transform)

**Analog:** `docs/synthetic-profile.md`

The synthetic profile document is the closest project model for a self-contained contract: identity/limits, input/state transitions, A/V layouts, ownership, error postconditions, fixture provenance, and verification scope. Update the nesturbator seam documentation to replace the “probe only” state with measured Phase 02 behavior while preserving explicit untested limits and the Phase 03 save boundary.

**Error/postcondition documentation pattern** (from `docs/synthetic-profile.md`, lines 54-77):

`docs/synthetic-profile.md` lines 54-75 use the headings `Ownership, errors, and postconditions`, an owner/lifetime table, and a result/postcondition table with explicit rows for invalid arguments, unsupported operations, limits, short buffers, resource exhaustion, and success. Copy that structure and fill it with verified real-profile behavior; do not copy synthetic values.

Carry forward the existing seam table's distinction between source observation and runtime result (`docs/nesturbator-seams.md`, lines 33-48). Record the actual public profile semantics and fixture provenance only after the consumer proves them; do not turn assumptions such as RGB24 selection into claims before the phase resolves them.

## Shared Patterns

### Public status and record validation

**Sources:** `include/libfuturo/libfuturo.h:13-20, 61-105`; `src/synthetic.c:107-145, 242-295`  
**Apply to:** profile queries, load/advance operations, adapter result mapping, and synthetic failure requests.

Initialize valid result records deterministically, validate `struct_size` before reading extension fields, return a specific `lf_status`, and report progress/stop reason/output validity separately. Unknown valid capability requests remain explicitly unsupported.

### Failure atomicity and negative controls

**Source:** `tests/synthetic_boundaries.c:334-463`  
**Apply to:** refused real loads, controlled load allocation failure, unsupported operations, and buffer/extent rejection.

Use a same-history subject/control pair, canaries on caller memory, unchanged metadata checks, and a valid follow-up operation. A status assertion by itself does not prove the old session remains usable.

### Exact core pin and public dependency boundary

**Sources:** `cmake/NesturbatorProbe.cmake:3-20, 42-90`; `tests/nesturbator_probe.c:12-44`  
**Apply to:** library link and real session consumer.

Retain the full accepted commit, public origin check, clean-source check, and public C API boundary. The probe marker proves only source identity and create/destroy; the new consumer must prove load, input, a complete frame, and described A/V.

### One required CMake/CTest route

**Sources:** `CMakeLists.txt:16-21, 87-113`; `scripts/check.sh:171-225`  
**Apply to:** all new required consumer tests.

Register tests through `add_required_consumer_test`, preserve explicit timeouts/sanitizers, include each required target and test in the manifests, and keep `./scripts/check.sh` as the canonical command.

### Contract docs follow runtime evidence

**Sources:** `docs/synthetic-profile.md:54-91`; `docs/nesturbator-seams.md:31-57`  
**Apply to:** Phase 02 public limits, A/V, time, error postconditions, and fixture provenance.

Label source facts, implementation choices, and measured consumer behavior distinctly. Keep persistent save behavior and restart guarantees in Phase 03.

## No Analog Found

| File or subpattern | Role | Data Flow | Reason |
|-------------------|------|-----------|--------|
| `tests/generated_nrom.c` cartridge construction | test utility | transform | No tracked project code assembles an iNES/NROM image; `tests/synthetic_oracle.h` contains literal expected rows only. Keep a project-owned generator and oracle. |
| `src/nesturbator_adapter.c` transactional cartridge replacement and staged native A/V | service | request-response, transform | Existing project code has bounded synthetic calls but no real media-load transaction or core-owned frame scratch. Follow the source-backed Phase 02 research contracts and verify through the public consumer. |

## Metadata

**Analog search scope:** `include/`, `src/`, `tests/`, `cmake/`, root `CMakeLists.txt`, `scripts/`, and the profile/seam docs.  
**Tracked-source gate:** every existing analog path named above was confirmed by `git ls-files -- <path>`; no install/runtime mirror path is used.  
**Files scanned:** 11 tracked source/config/test/doc files plus the Phase 02 research and roadmap scope.  
**Pattern extraction date:** 2026-10-31
