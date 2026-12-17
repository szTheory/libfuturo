#include <libfuturo/libfuturo.h>

#if defined(LF_GENEWHIP_OUTPUT_FAULT_TEST)

#include "libfuturo_internal.h"
#include "genewhip_fixture.h"
#include "genewhip_oracle.h"
#include "sha256.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define LF_GENEWHIP_FAULT_WIDTH 320U
#define LF_GENEWHIP_FAULT_HEIGHT 224U
#define LF_GENEWHIP_FAULT_STRIDE ((size_t)LF_GENEWHIP_FAULT_WIDTH * 3U)
#define LF_GENEWHIP_FAULT_VIDEO_BYTES \
  (LF_GENEWHIP_FAULT_STRIDE * (size_t)LF_GENEWHIP_FAULT_HEIGHT)
#define LF_GENEWHIP_FAULT_AUDIO_SCALARS ((size_t)32768U)
#define LF_GENEWHIP_FAULT_SENTINEL UINT8_C(0xa5)
#define LF_GENEWHIP_FAULT_AUDIO_SENTINEL INT16_C(0x5a5a)

typedef struct lf_genewhip_fault_tap {
  size_t index;
  size_t failures;
} lf_genewhip_fault_tap;

static void check(lf_genewhip_fault_tap *tap, int passed,
                  const char *description) {
  ++tap->index;
  if (passed != 0) {
    (void)printf("ok %zu - %s\n", tap->index, description);
  } else {
    (void)printf("not ok %zu - %s\n", tap->index, description);
    ++tap->failures;
  }
}

static void *fault_allocate(void *context, size_t size) {
  (void)context;
  return malloc(size);
}

static void fault_deallocate(void *context, void *allocation) {
  (void)context;
  free(allocation);
}

static int load_fault_rom(lf_genewhip_state *state, const uint8_t *rom,
                          size_t rom_size) {
  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = rom_size,
      .configuration_id = "genewhip-va3-ntsc-u-linear",
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  return lf_genewhip_load(state, &request, &result) == LF_OK &&
         result.loaded == 1U;
}

static int run_output_fault_test(lf_genewhip_fault_tap *tap,
                                 uint32_t fault,
                                 const char *name) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t video[LF_GENEWHIP_FAULT_VIDEO_BYTES];
  int16_t audio[LF_GENEWHIP_FAULT_AUDIO_SCALARS];
  lf_genewhip_state *state = NULL;
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 2U,
      .video_data = video,
      .video_capacity_bytes = sizeof(video),
      .video_stride_bytes = LF_GENEWHIP_FAULT_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = LF_GENEWHIP_FAULT_AUDIO_SCALARS,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  lf_run_result blocked = {.struct_size = sizeof(blocked)};
  const size_t rom_size = lf_build_genewhip_fixture(rom, sizeof(rom), 0U);
  int created = 0;

  if (rom_size == sizeof(rom) &&
      lf_genewhip_create(fault_allocate, fault_deallocate, NULL, &state) ==
          LF_OK &&
      state != NULL && load_fault_rom(state, rom, rom_size)) {
    created = 1;
  }
  memset(video, LF_GENEWHIP_FAULT_SENTINEL, sizeof(video));
  for (size_t sample = 0U; sample < LF_GENEWHIP_FAULT_AUDIO_SCALARS;
       ++sample) {
    audio[sample] = LF_GENEWHIP_FAULT_AUDIO_SENTINEL;
  }
  if (created != 0) {
    lf_genewhip_set_output_fault_for_testing(state, fault, 1U);
  }
  const lf_status status =
      created != 0 ? lf_genewhip_advance(state, &request, &result)
                   : LF_RESOURCE_EXHAUSTED;
  check(tap, created != 0, "private output-fault adapter session creates");
  check(tap,
        status == LF_UNSUPPORTED && result.stop_reason == LF_STOP_REJECTED &&
            result.actual_units == 2U && result.cumulative_units == 2U &&
            result.video_valid == 0U && result.audio_valid == 0U &&
            result.audio_produced_samples == 0U,
        name);
  int intact = 1;
  for (size_t byte = 0U; byte < sizeof(video); ++byte) {
    if (video[byte] != LF_GENEWHIP_FAULT_SENTINEL) {
      intact = 0;
      break;
    }
  }
  for (size_t sample = 0U; sample < LF_GENEWHIP_FAULT_AUDIO_SCALARS;
       ++sample) {
    if (audio[sample] != LF_GENEWHIP_FAULT_AUDIO_SENTINEL) {
      intact = 0;
      break;
    }
  }
  check(tap, intact, "failed two-field batch publishes no staged media");
  if (created != 0) {
    const lf_status blocked_status =
        lf_genewhip_advance(state, &request, &blocked);
    check(tap, blocked_status == LF_UNSUPPORTED &&
                   blocked.stop_reason == LF_STOP_REJECTED &&
                   blocked.actual_units == 0U &&
                   blocked.cumulative_units == 2U,
          "poisoned session blocks further positive work");
  } else {
    check(tap, 0, "poisoned session blocks further positive work");
  }
  if (created != 0) {
    lf_load_request reload = {
        .struct_size = sizeof(reload),
        .content_data = rom,
        .content_size_bytes = rom_size,
        .configuration_id = "genewhip-va3-ntsc-u-linear",
    };
    lf_load_result loaded = {.struct_size = sizeof(loaded)};
    lf_run_request first = request;
    lf_run_result recovered = {.struct_size = sizeof(recovered)};
    uint8_t digest[32] = {0};
    first.work_units = 1U;
    first.audio_capacity_samples = LF_GENEWHIP_FAULT_AUDIO_SCALARS / 2U;
    memset(video, 0, sizeof(video));
    memset(audio, 0, sizeof(audio));
    const int reload_ok = lf_genewhip_load(state, &reload, &loaded) == LF_OK &&
                          loaded.loaded == 1U;
    const lf_status recovered_status =
        reload_ok != 0
            ? lf_genewhip_advance(state, &first, &recovered)
            : LF_UNSUPPORTED;
    check(tap, recovered_status == LF_OK &&
                   recovered.stop_reason == LF_STOP_BUDGET_REACHED &&
                   recovered.actual_units == 1U &&
                   recovered.cumulative_units == 1U &&
                   recovered.video_valid == 1U &&
                   recovered.audio_valid == 1U &&
                   recovered.audio_produced_samples != 0U,
          "valid replacement clears output failure and resets accounting");
    check(tap, lf_sha256_bytes(video, sizeof(video), digest) &&
                   memcmp(digest,
                          lf_genewhip_oracle_video_sha256[0][0],
                          sizeof(digest)) == 0,
          "recovered output matches the direct first-field oracle");
  } else {
    check(tap, 0, "valid replacement clears output failure and resets accounting");
    check(tap, 0, "recovered output matches the direct first-field oracle");
  }
  lf_genewhip_destroy(&state);
  return 1;
}

int main(void) {
  lf_genewhip_fault_tap tap = {0};
  uint8_t stop_fixture[516];
  (void)puts("TAP version 13");
  check(&tap,
        lf_build_genewhip_halt_fixture(stop_fixture, sizeof(stop_fixture),
                                       0U, 0) == sizeof(stop_fixture),
        "original 68000 STOP fixture generator emits a valid cartridge");
  (void)run_output_fault_test(&tap, LF_GENEWHIP_TEST_FAULT_MISSING_VIDEO,
                              "missing native video is rejected");
  (void)run_output_fault_test(&tap, LF_GENEWHIP_TEST_FAULT_DROPPED_VIDEO,
                              "dropped native video is rejected");
  (void)run_output_fault_test(&tap, LF_GENEWHIP_TEST_FAULT_MISSING_AUDIO,
                              "missing native PCM is rejected");
  (void)run_output_fault_test(&tap, LF_GENEWHIP_TEST_FAULT_LOST_AUDIO,
                              "lost native PCM is rejected");
  (void)printf("1..%zu\n", tap.index);
  return tap.failures == 0U ? EXIT_SUCCESS : EXIT_FAILURE;
}

#elif defined(LF_GENEWHIP_EXPECT_DISABLED)

#include <stdio.h>
#include <stdlib.h>

int main(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  uint32_t supported = UINT32_MAX;
  if (lf_get_profile("genewhip-ntsc-v1", NULL, &profile) !=
          LF_INVALID_ARGUMENT ||
      profile.profile_id != NULL ||
      lf_get_capability("genewhip-ntsc-v1", NULL, LF_CAP_AUDIO,
                        &supported) != LF_INVALID_ARGUMENT ||
      supported != 0U ||
      lf_create("genewhip-ntsc-v1", NULL, &instance) != LF_INVALID_ARGUMENT ||
      instance != NULL) {
    (void)lf_destroy(&instance);
    (void)fputs("genewhip_disabled: optional profile was exposed\n", stderr);
    return EXIT_FAILURE;
  }
  (void)puts("genewhip_disabled: optional-profile=absent result=pass");
  return EXIT_SUCCESS;
}

#else

#include "genewhip_fixture.h"
#include "genewhip_oracle.h"
#include "sha256.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define LF_GENEWHIP_WIDTH 320U
#define LF_GENEWHIP_HEIGHT 224U
#define LF_GENEWHIP_ROW_BYTES ((size_t)LF_GENEWHIP_WIDTH * (size_t)3U)
#define LF_GENEWHIP_STRIDE (LF_GENEWHIP_ROW_BYTES + (size_t)5U)
#define LF_GENEWHIP_EXTENT \
  ((size_t)(LF_GENEWHIP_HEIGHT - 1U) * LF_GENEWHIP_STRIDE + \
   LF_GENEWHIP_ROW_BYTES)
#define LF_GENEWHIP_VIDEO_STORAGE \
  (LF_GENEWHIP_STRIDE * (size_t)LF_GENEWHIP_HEIGHT + (size_t)7U)
#define LF_GENEWHIP_AUDIO_CAPACITY ((size_t)65536U)
#define LF_GENEWHIP_AUDIO_STORAGE \
  (LF_GENEWHIP_AUDIO_CAPACITY + (size_t)7U)
#define LF_GENEWHIP_VIDEO_SENTINEL UINT8_C(0xa5)
#define LF_GENEWHIP_AUDIO_SENTINEL INT16_C(0x5a5a)

static const uint32_t k_input_scenarios[LF_GENEWHIP_ORACLE_FIELDS] = {
    UINT32_C(0x0000), UINT32_C(0x0000), UINT32_C(0x1111),
    UINT32_C(0xc224), UINT32_C(0x0004), UINT32_C(0x24c2),
    UINT32_C(0x0000)};

typedef struct lf_genewhip_tap {
  size_t index;
  size_t failures;
} lf_genewhip_tap;

static void check(lf_genewhip_tap *tap, int passed, const char *name) {
  ++tap->index;
  if (passed != 0) {
    (void)printf("ok %zu - %s\n", tap->index, name);
  } else {
    (void)printf("not ok %zu - %s\n", tap->index, name);
    ++tap->failures;
  }
}

static int digest_matches(const uint8_t actual[32],
                          const uint8_t expected[32]) {
  return actual != NULL && expected != NULL &&
         memcmp(actual, expected, 32U) == 0;
}

static int make_video_digest(const uint8_t *video, uint8_t digest[32]) {
  uint8_t packed[LF_GENEWHIP_ROW_BYTES * (size_t)LF_GENEWHIP_HEIGHT];
  if (video == NULL || digest == NULL) {
    return 0;
  }
  for (size_t row = 0U; row < (size_t)LF_GENEWHIP_HEIGHT; ++row) {
    memcpy(packed + row * LF_GENEWHIP_ROW_BYTES,
           video + row * LF_GENEWHIP_STRIDE, LF_GENEWHIP_ROW_BYTES);
  }
  return lf_sha256_bytes(packed, sizeof(packed), digest);
}

static int make_pcm_digest(const int16_t *samples, size_t count,
                           uint8_t digest[32]) {
  uint8_t canonical[LF_GENEWHIP_AUDIO_CAPACITY * sizeof(int16_t)];
  if (samples == NULL || digest == NULL ||
      count > LF_GENEWHIP_AUDIO_CAPACITY || (count & 1U) != 0U) {
    return 0;
  }
  for (size_t index = 0U; index < count; ++index) {
    const uint16_t sample = (uint16_t)samples[index];
    canonical[index * 2U] = (uint8_t)(sample & UINT16_C(0x00ff));
    canonical[index * 2U + 1U] = (uint8_t)(sample >> 8U);
  }
  return lf_sha256_bytes(canonical, count * 2U, digest);
}

static int all_video_is_sentinel(const uint8_t *video) {
  if (video == NULL) {
    return 0;
  }
  for (size_t index = 0U; index < LF_GENEWHIP_VIDEO_STORAGE; ++index) {
    if (video[index] != LF_GENEWHIP_VIDEO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int all_audio_is_sentinel(const int16_t *audio) {
  if (audio == NULL) {
    return 0;
  }
  for (size_t index = 0U; index < LF_GENEWHIP_AUDIO_STORAGE; ++index) {
    if (audio[index] != LF_GENEWHIP_AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int video_padding_is_intact(const uint8_t *video) {
  if (video == NULL) {
    return 0;
  }
  for (size_t row = 0U; row < (size_t)LF_GENEWHIP_HEIGHT; ++row) {
    const size_t padding = row * LF_GENEWHIP_STRIDE + LF_GENEWHIP_ROW_BYTES;
    for (size_t byte = 0U; byte < 5U; ++byte) {
      if (video[padding + byte] != LF_GENEWHIP_VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t byte = LF_GENEWHIP_STRIDE * (size_t)LF_GENEWHIP_HEIGHT;
       byte < LF_GENEWHIP_VIDEO_STORAGE; ++byte) {
    if (video[byte] != LF_GENEWHIP_VIDEO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int audio_after_is_intact(const int16_t *audio, size_t produced) {
  if (audio == NULL || produced > LF_GENEWHIP_AUDIO_CAPACITY) {
    return 0;
  }
  for (size_t index = produced; index < LF_GENEWHIP_AUDIO_STORAGE; ++index) {
    if (audio[index] != LF_GENEWHIP_AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int initial_h32_canvas_is_centered(const uint8_t *video) {
  size_t nonblack_center = 0U;
  if (video == NULL) {
    return 0;
  }
  for (size_t row = 0U; row < (size_t)LF_GENEWHIP_HEIGHT; ++row) {
    const uint8_t *pixels = video + row * LF_GENEWHIP_STRIDE;
    for (size_t x = 0U; x < 32U; ++x) {
      if (pixels[x * 3U] != 0U || pixels[x * 3U + 1U] != 0U ||
          pixels[x * 3U + 2U] != 0U) {
        return 0;
      }
    }
    for (size_t x = 288U; x < (size_t)LF_GENEWHIP_WIDTH; ++x) {
      if (pixels[x * 3U] != 0U || pixels[x * 3U + 1U] != 0U ||
          pixels[x * 3U + 2U] != 0U) {
        return 0;
      }
    }
    for (size_t x = 32U; x < 288U; ++x) {
      const size_t offset = x * 3U;
      if (pixels[offset] != 0U || pixels[offset + 1U] != 0U ||
          pixels[offset + 2U] != 0U) {
        ++nonblack_center;
      }
    }
  }
  return nonblack_center != 0U;
}

static int sustained_h32_side_bands_are_black(const uint8_t *video) {
  if (video == NULL) {
    return 0;
  }
  for (size_t row = 0U; row < (size_t)LF_GENEWHIP_HEIGHT; ++row) {
    const uint8_t *pixels = video + row * LF_GENEWHIP_STRIDE;
    for (size_t x = 0U; x < 32U; ++x) {
      if (pixels[x * 3U] != 0U || pixels[x * 3U + 1U] != 0U ||
          pixels[x * 3U + 2U] != 0U) {
        return 0;
      }
    }
    for (size_t x = 288U; x < (size_t)LF_GENEWHIP_WIDTH; ++x) {
      if (pixels[x * 3U] != 0U || pixels[x * 3U + 1U] != 0U ||
          pixels[x * 3U + 2U] != 0U) {
        return 0;
      }
    }
  }
  return 1;
}

static int sustained_h32_active_digest(const uint8_t *video,
                                       size_t left_inset,
                                       uint8_t digest[32]) {
  uint8_t active[(size_t)256U * (size_t)224U * 3U];
  if (video == NULL || digest == NULL || left_inset > 64U) {
    return 0;
  }
  for (size_t row = 0U; row < (size_t)LF_GENEWHIP_HEIGHT; ++row) {
    memcpy(active + row * (size_t)256U * 3U,
           video + row * LF_GENEWHIP_STRIDE + left_inset * 3U,
           (size_t)256U * 3U);
  }
  return lf_sha256_bytes(active, sizeof(active), digest);
}

static int sustained_h32_active_matches(const uint8_t *video,
                                        uint32_t visible_port,
                                        size_t oracle_field,
                                        size_t left_inset) {
  uint8_t digest[32] = {0};
  return visible_port < LF_GENEWHIP_ORACLE_VISIBLE_PORTS &&
         oracle_field < LF_GENEWHIP_H32_ORACLE_FIELDS &&
         sustained_h32_active_digest(video, left_inset, digest) &&
         digest_matches(
             digest,
             lf_genewhip_h32_oracle_active_sha256[visible_port][oracle_field]);
}

static int sustained_h32_edge_samples_match(const uint8_t *video,
                                            uint32_t visible_port,
                                            size_t left_inset) {
  static const size_t edge_x[4] = {0U, 1U, 254U, 255U};
  uint8_t observed[12];
  if (video == NULL || visible_port >= LF_GENEWHIP_ORACLE_VISIBLE_PORTS ||
      left_inset > 64U) {
    return 0;
  }
  for (size_t edge = 0U; edge < 4U; ++edge) {
    memcpy(observed + edge * 3U,
           video + (size_t)112U * LF_GENEWHIP_STRIDE +
               (left_inset + edge_x[edge]) * 3U,
           3U);
  }
  return memcmp(observed, lf_genewhip_h32_oracle_edge_rgb[visible_port],
                sizeof(observed)) == 0;
}

static void *test_allocate(void *context, size_t bytes) {
  (void)context;
  return malloc(bytes);
}

static void test_deallocate(void *context, void *allocation) {
  (void)context;
  free(allocation);
}

/* Loads the generated fixture with a replaced header region field. */
static lf_status load_with_region(const char region[3], uint32_t *loaded) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  lf_instance *instance = NULL;
  lf_load_request request = {.struct_size = sizeof(request)};
  lf_load_result result = {.struct_size = sizeof(result)};
  *loaded = 0U;
  if (lf_build_genewhip_fixture(rom, sizeof(rom), 0U) != sizeof(rom) ||
      lf_create("genewhip-ntsc-v1", NULL, &instance) != LF_OK) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memcpy(rom + 0x1f0, region, 3U);
  request.content_data = rom;
  request.content_size_bytes = sizeof(rom);
  request.configuration_id = "genewhip-va3-ntsc-u-linear";
  const lf_status status = lf_load(instance, &request, &result);
  *loaded = result.loaded;
  (void)lf_destroy(&instance);
  return status;
}

static int profile_and_refusal_checks(lf_genewhip_tap *tap) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *custom = NULL;
  uint32_t supported = 0U;
  const lf_create_options custom_options = {
      .struct_size = sizeof(custom_options),
      .allocate = test_allocate,
      .deallocate = test_deallocate,
      .allocator_context = NULL,
  };
  check(tap,
        lf_get_profile("genewhip-ntsc-v1",
                       "genewhip-va3-ntsc-u-linear", &profile) == LF_OK &&
            profile.profile_id != NULL &&
            strcmp(profile.profile_id, "genewhip-ntsc-v1") == 0 &&
            profile.core_id != NULL && strcmp(profile.core_id, "genewhip") == 0 &&
            profile.video_format == LF_VIDEO_RGB24 &&
            profile.video_width == LF_GENEWHIP_WIDTH &&
            profile.video_height == LF_GENEWHIP_HEIGHT &&
            profile.video_bytes_per_pixel == 3U &&
            profile.audio_encoding == LF_AUDIO_S16_NATIVE &&
            profile.audio_layout == LF_AUDIO_INTERLEAVED &&
            profile.audio_rate_numerator == 48000U &&
            profile.audio_rate_denominator == 1U &&
            profile.audio_channels == 2U && profile.input_mask == 0xffffU &&
            profile.max_work_units == 4U &&
            profile.time_unit == LF_TIME_FRAME &&
            profile.frame_rate_numerator == UINT32_C(53693175) &&
            profile.frame_rate_denominator == UINT32_C(896040) &&
            profile.min_video_stride_bytes == LF_GENEWHIP_ROW_BYTES &&
            profile.max_audio_samples_per_call ==
                LF_GENEWHIP_ORACLE_MAX_AUDIO_SCALARS * 4U &&
            profile.max_content_bytes == (size_t)4U * 1024U * 1024U &&
            profile.effective_configuration_id != NULL &&
            strcmp(profile.effective_configuration_id,
                   "genewhip-va3-ntsc-u-linear") == 0,
        "public profile reports bounded RGB24 and stereo limits");
  check(tap,
        lf_get_profile("genewhip-ntsc-v1", "not-a-configuration",
                        &profile) == LF_UNSUPPORTED,
        "unknown configuration is refused");
  check(tap,
        lf_get_capability("genewhip-ntsc-v1",
                          "genewhip-va3-ntsc-u-linear",
                          LF_CAP_LOGICAL_INPUT, &supported) == LF_OK &&
            supported == 1U,
        "logical input capability is available");
  supported = 0U;
  check(tap,
        lf_get_capability("genewhip-ntsc-v1",
                          "genewhip-va3-ntsc-u-linear",
                          LF_CAP_BOUNDED_EXECUTION, &supported) == LF_OK &&
            supported == 1U,
        "bounded execution capability is available");
  supported = 0U;
  check(tap,
        lf_get_capability("genewhip-ntsc-v1",
                          "genewhip-va3-ntsc-u-linear",
                          LF_CAP_SOFTWARE_VIDEO, &supported) == LF_OK &&
            supported == 1U,
        "software video capability is available");
  supported = 0U;
  check(tap,
        lf_get_capability("genewhip-ntsc-v1",
                          "genewhip-va3-ntsc-u-linear", LF_CAP_AUDIO,
                          &supported) == LF_OK && supported == 1U,
        "audio capability is available");
  supported = 0U;
  check(tap,
        lf_get_capability("genewhip-ntsc-v1",
                          "genewhip-va3-ntsc-u-linear",
                          LF_CAP_IN_MEMORY_MEDIA_COPY, &supported) ==
                LF_UNSUPPORTED &&
            supported == 0U,
        "media copy capability is refused");
  supported = 0U;
  check(tap,
        lf_get_capability("genewhip-ntsc-v1",
                          "genewhip-va3-ntsc-u-linear", LF_CAP_SNAPSHOT,
                          &supported) == LF_UNSUPPORTED &&
            supported == 0U,
        "snapshot capability is refused");
  check(tap,
        lf_create("genewhip-ntsc-v1", &custom_options, &custom) ==
                LF_UNSUPPORTED &&
            custom == NULL,
        "unsupported custom allocation is refused cleanly");
  uint32_t loaded = 1U;
  check(tap,
        load_with_region("E  ", &loaded) == LF_UNSUPPORTED && loaded == 0U,
        "a Europe-only region declaration is refused");
  check(tap, load_with_region("   ", &loaded) == LF_OK && loaded == 1U,
        "a blank region declaration loads");
  return 1;
}

static int run_public_port(lf_genewhip_tap *tap, uint32_t visible_port) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t video[LF_GENEWHIP_VIDEO_STORAGE];
  uint8_t video_digest[32] = {0};
  uint8_t pcm_digest[32] = {0};
  int16_t audio[LF_GENEWHIP_AUDIO_STORAGE];
  lf_instance *instance = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_load_request load_request = {.struct_size = sizeof(load_request)};
  size_t rom_size = 0U;
  int succeeded = 0;
  char name[128];

  rom_size = lf_build_genewhip_fixture(rom, sizeof(rom), visible_port);
  (void)snprintf(name, sizeof(name), "port %u fixture emits an original ROM",
                 visible_port);
  check(tap, rom_size == sizeof(rom), name);
  if (rom_size != sizeof(rom) ||
      lf_create("genewhip-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    (void)snprintf(name, sizeof(name), "port %u public instance creates",
                   visible_port);
    check(tap, 0, name);
    goto done;
  }
  load_request.content_data = rom;
  load_request.content_size_bytes = rom_size;
  load_request.configuration_id = "unsupported-configuration";
  (void)snprintf(name, sizeof(name), "port %u load rejects wrong configuration",
                 visible_port);
  check(tap,
        lf_load(instance, &load_request, &load_result) == LF_UNSUPPORTED &&
            load_result.loaded == 0U,
        name);

  load_request.configuration_id = "genewhip-va3-ntsc-u-linear";
  (void)snprintf(name, sizeof(name), "port %u public load accepts generated ROM",
                 visible_port);
  check(tap,
        lf_load(instance, &load_request, &load_result) == LF_OK &&
            load_result.loaded == 1U &&
            load_result.content_size_bytes == rom_size &&
            load_result.effective_configuration_id != NULL &&
            strcmp(load_result.effective_configuration_id,
                   "genewhip-va3-ntsc-u-linear") == 0,
        name);

  {
    uint8_t invalid_rom[514] = {0};
    lf_load_request invalid_request = {
        .struct_size = sizeof(invalid_request),
        .content_data = invalid_rom,
        .content_size_bytes = sizeof(invalid_rom),
        .configuration_id = "genewhip-va3-ntsc-u-linear",
    };
    lf_load_result invalid_result = {.struct_size = sizeof(invalid_result)};
    (void)snprintf(name, sizeof(name),
                   "port %u invalid replacement preserves the active session",
                   visible_port);
    check(tap,
          lf_load(instance, &invalid_request, &invalid_result) ==
                  LF_INVALID_ARGUMENT &&
              invalid_result.loaded == 0U,
          name);
  }

  {
    uint8_t media[8] = {0};
    lf_media_info info = {.struct_size = sizeof(info)};
    size_t snapshot_size = 0U;
    (void)snprintf(name, sizeof(name), "port %u media copy is refused",
                   visible_port);
    check(tap, lf_copy_media(instance, media, sizeof(media), &info) ==
                   LF_UNSUPPORTED,
          name);
    (void)snprintf(name, sizeof(name), "port %u snapshots are refused",
                   visible_port);
    check(tap,
          lf_get_snapshot_size(instance, &snapshot_size) == LF_UNSUPPORTED,
          name);
  }

  {
    lf_input invalid_input = {
        .struct_size = sizeof(invalid_input),
        .buttons = UINT32_C(1) << 16U,
    };
    (void)snprintf(name, sizeof(name), "port %u out-of-mask input is refused",
                   visible_port);
    check(tap, lf_set_input(instance, &invalid_input) == LF_INVALID_ARGUMENT,
          name);
  }

  {
    lf_run_result short_result = {.struct_size = sizeof(short_result)};
    lf_run_request short_request = {
        .struct_size = sizeof(short_request),
        .work_units = 1U,
        .video_data = video,
        .video_capacity_bytes = LF_GENEWHIP_EXTENT - 1U,
        .video_stride_bytes = LF_GENEWHIP_STRIDE,
        .audio_data = audio,
        .audio_capacity_samples = LF_GENEWHIP_AUDIO_CAPACITY,
    };
    memset(video, LF_GENEWHIP_VIDEO_SENTINEL, sizeof(video));
    for (size_t sample = 0U; sample < LF_GENEWHIP_AUDIO_STORAGE; ++sample) {
      audio[sample] = LF_GENEWHIP_AUDIO_SENTINEL;
    }
    (void)snprintf(name, sizeof(name),
                   "port %u short video capacity is refused before work",
                   visible_port);
    check(tap,
          lf_advance(instance, &short_request, &short_result) ==
                  LF_BUFFER_TOO_SMALL &&
              short_result.actual_units == 0U &&
              short_result.cumulative_units == 0U,
          name);
    (void)snprintf(name, sizeof(name),
                   "port %u short output refusal preserves every canary",
                   visible_port);
    check(tap,
          all_video_is_sentinel(video) && all_audio_is_sentinel(audio),
          name);
  }

  for (size_t index = 0U; index < (size_t)LF_GENEWHIP_ORACLE_FIELDS; ++index) {
    lf_input input = {
        .struct_size = sizeof(input),
        .buttons = k_input_scenarios[index],
    };
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = video,
        .video_capacity_bytes = LF_GENEWHIP_EXTENT,
        .video_stride_bytes = LF_GENEWHIP_STRIDE,
        .audio_data = audio,
        .audio_capacity_samples = LF_GENEWHIP_AUDIO_CAPACITY,
    };
    lf_run_result result = {.struct_size = sizeof(result)};
    size_t nonzero_audio = 0U;

    memset(video, LF_GENEWHIP_VIDEO_SENTINEL, sizeof(video));
    for (size_t sample = 0U; sample < LF_GENEWHIP_AUDIO_STORAGE; ++sample) {
      audio[sample] = LF_GENEWHIP_AUDIO_SENTINEL;
    }
    (void)snprintf(name, sizeof(name), "port %u field %zu accepts input",
                   visible_port, index);
    check(tap, lf_set_input(instance, &input) == LF_OK, name);
    (void)snprintf(name, sizeof(name), "port %u field %zu completes bounded work",
                   visible_port, index);
    const lf_status advance_status = lf_advance(instance, &request, &result);
    check(tap,
          advance_status == LF_OK &&
              result.requested_units == 1U && result.actual_units == 1U &&
              result.overshoot_units == 0U &&
              result.sampled_buttons == k_input_scenarios[index] &&
              result.cumulative_units == (uint64_t)index + 1U &&
              result.stop_reason == LF_STOP_BUDGET_REACHED &&
              result.video_valid == 1U && result.audio_valid == 1U,
          name);
    (void)snprintf(name, sizeof(name), "port %u field %zu reports fixed output format",
                   visible_port, index);
    check(tap,
          result.video_format == LF_VIDEO_RGB24 &&
              result.video_width == LF_GENEWHIP_WIDTH &&
              result.video_height == LF_GENEWHIP_HEIGHT &&
              result.video_stride_bytes == LF_GENEWHIP_STRIDE &&
              result.video_extent_bytes == LF_GENEWHIP_EXTENT &&
              result.audio_encoding == LF_AUDIO_S16_NATIVE &&
              result.audio_layout == LF_AUDIO_INTERLEAVED &&
              result.audio_rate_numerator == 48000U &&
              result.audio_rate_denominator == 1U &&
              result.audio_channels == 2U &&
              result.audio_produced_samples ==
                  lf_genewhip_oracle_audio_samples[visible_port][index],
          name);

    (void)snprintf(name, sizeof(name), "port %u field %zu honors output bounds",
                   visible_port, index);
    check(tap,
          video_padding_is_intact(video) &&
              audio_after_is_intact(audio, result.audio_produced_samples),
          name);
    if (index == 0U) {
      (void)snprintf(name, sizeof(name),
                     "port %u startup H32 occupies centered columns only",
                     visible_port);
      check(tap, initial_h32_canvas_is_centered(video), name);
    }

    (void)snprintf(name, sizeof(name), "port %u field %zu RGB24 matches direct core",
                   visible_port, index);
    check(tap,
          make_video_digest(video, video_digest) &&
              digest_matches(
                  video_digest,
                  lf_genewhip_oracle_video_sha256[visible_port][index]),
          name);
    (void)snprintf(name, sizeof(name),
                   "port %u field %zu canonical stereo PCM matches direct core",
                   visible_port, index);
    check(tap,
          make_pcm_digest(audio, result.audio_produced_samples, pcm_digest) &&
              digest_matches(
                  pcm_digest,
                  lf_genewhip_oracle_pcm_sha256[visible_port][index]),
          name);
    for (size_t sample = 0U; sample < result.audio_produced_samples; ++sample) {
      if (audio[sample] != 0) {
        ++nonzero_audio;
      }
    }
    (void)snprintf(name, sizeof(name), "port %u field %zu stereo PCM is non-silent",
                   visible_port, index);
    check(tap, result.audio_produced_samples >= 2U &&
                   (result.audio_produced_samples & 1U) == 0U &&
                   nonzero_audio != 0U,
          name);

    if (index == LF_GENEWHIP_ORACLE_FIELDS - 1U) {
      uint8_t mutated_video[32];
      uint8_t mutated_pcm[32];
      memcpy(mutated_video,
             lf_genewhip_oracle_video_sha256[visible_port][index],
             sizeof(mutated_video));
      memcpy(mutated_pcm,
             lf_genewhip_oracle_pcm_sha256[visible_port][index],
             sizeof(mutated_pcm));
      mutated_video[0] ^= UINT8_C(0x01);
      mutated_pcm[0] ^= UINT8_C(0x01);
      (void)snprintf(name, sizeof(name),
                     "port %u frame oracle mutation is rejected",
                     visible_port);
      check(tap, !digest_matches(video_digest, mutated_video), name);
      (void)snprintf(name, sizeof(name),
                     "port %u PCM oracle mutation is rejected",
                     visible_port);
      check(tap, !digest_matches(pcm_digest, mutated_pcm), name);
    }
  }
  succeeded = 1;

done:
  if (instance != NULL) {
    (void)lf_destroy(&instance);
  }
  return succeeded;
}

static int open_public_fixture(uint32_t visible_port, lf_instance **out,
                               uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES]) {
  const size_t rom_size =
      lf_build_genewhip_fixture(rom, LF_GENEWHIP_FIXTURE_ROM_BYTES,
                                visible_port);
  lf_load_request request = {.struct_size = sizeof(request)};
  lf_load_result result = {.struct_size = sizeof(result)};
  if (out == NULL || rom_size != LF_GENEWHIP_FIXTURE_ROM_BYTES ||
      lf_create("genewhip-ntsc-v1", NULL, out) != LF_OK || *out == NULL) {
    return 0;
  }
  request.content_data = rom;
  request.content_size_bytes = rom_size;
  request.configuration_id = "genewhip-va3-ntsc-u-linear";
  return lf_load(*out, &request, &result) == LF_OK && result.loaded == 1U;
}

static int open_public_h32_fixture(lf_instance **out,
                                   uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES]) {
  const size_t rom_size = lf_build_genewhip_h32_fixture(
      rom, LF_GENEWHIP_FIXTURE_ROM_BYTES, 0U);
  lf_load_request request = {.struct_size = sizeof(request)};
  lf_load_result result = {.struct_size = sizeof(result)};
  if (out == NULL || rom_size != LF_GENEWHIP_FIXTURE_ROM_BYTES ||
      lf_create("genewhip-ntsc-v1", NULL, out) != LF_OK || *out == NULL) {
    return 0;
  }
  request.content_data = rom;
  request.content_size_bytes = rom_size;
  request.configuration_id = "genewhip-va3-ntsc-u-linear";
  return lf_load(*out, &request, &result) == LF_OK && result.loaded == 1U;
}

static int run_public_sustained_h32(lf_genewhip_tap *tap) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t video[LF_GENEWHIP_VIDEO_STORAGE];
  uint8_t mutated_video[LF_GENEWHIP_VIDEO_STORAGE];
  int16_t audio[LF_GENEWHIP_AUDIO_STORAGE];
  lf_instance *instance = NULL;
  char name[128];
  const int opened = open_public_h32_fixture(&instance, rom);
  check(tap, opened, "sustained H32 public fixture creates and loads");
  if (opened == 0) {
    if (instance != NULL) {
      (void)lf_destroy(&instance);
    }
    return 0;
  }

  for (size_t field = 0U; field < 3U; ++field) {
    lf_input input = {.struct_size = sizeof(input), .buttons = 0U};
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = video,
        .video_capacity_bytes = LF_GENEWHIP_EXTENT,
        .video_stride_bytes = LF_GENEWHIP_STRIDE,
        .audio_data = audio,
        .audio_capacity_samples = LF_GENEWHIP_AUDIO_CAPACITY,
    };
    lf_run_result result = {.struct_size = sizeof(result)};
    memset(video, LF_GENEWHIP_VIDEO_SENTINEL, sizeof(video));
    for (size_t sample = 0U; sample < LF_GENEWHIP_AUDIO_STORAGE; ++sample) {
      audio[sample] = LF_GENEWHIP_AUDIO_SENTINEL;
    }
    check(tap, lf_set_input(instance, &input) == LF_OK,
          "sustained H32 accepts stable guest input");
    const lf_status advance = lf_advance(instance, &request, &result);
    check(tap, advance == LF_OK && result.actual_units == 1U &&
                   result.cumulative_units == (uint64_t)field + 1U &&
                   result.video_valid == 1U && result.audio_valid == 1U,
          "sustained H32 public field completes");
    check(tap, result.video_format == LF_VIDEO_RGB24 &&
                   result.video_width == LF_GENEWHIP_WIDTH &&
                   result.video_height == LF_GENEWHIP_HEIGHT &&
                   result.video_stride_bytes == LF_GENEWHIP_STRIDE &&
                   result.video_extent_bytes == LF_GENEWHIP_EXTENT,
          "sustained native H32 retains public 320x224 RGB24 format");
    check(tap, video_padding_is_intact(video) &&
                   audio_after_is_intact(audio, result.audio_produced_samples),
          "sustained H32 preserves row and tail canaries");
    check(tap, sustained_h32_side_bands_are_black(video),
          "sustained H32 has 32 black columns on every side row");
    if (field == 0U) {
      check(tap, initial_h32_canvas_is_centered(video),
            "sustained H32 startup field remains centered");
    } else {
      const size_t oracle_field = field - 1U;
      (void)snprintf(name, sizeof(name),
                     "sustained H32 field %zu matches direct active RGB24",
                     field);
      check(tap, sustained_h32_active_matches(video, 0U, oracle_field, 32U),
            name);
      (void)snprintf(name, sizeof(name),
                     "sustained H32 field %zu preserves both edge samples",
                     field);
      check(tap, sustained_h32_edge_samples_match(video, 0U, 32U), name);
      if (field == 2U) {
        check(tap, !sustained_h32_active_matches(video, 0U, oracle_field,
                                                  31U),
              "wrong left inset fails the active-area assertion");
        memcpy(mutated_video, video, sizeof(mutated_video));
        mutated_video[(size_t)112U * LF_GENEWHIP_STRIDE + 31U * 3U] = 1U;
        check(tap, !sustained_h32_side_bands_are_black(mutated_video),
              "discolored side-band pixel fails the black-band assertion");
      }
    }
  }
  (void)lf_destroy(&instance);
  return 1;
}

static int packed_video_equal(const uint8_t *left, const uint8_t *right) {
  if (left == NULL || right == NULL) {
    return 0;
  }
  for (size_t row = 0U; row < (size_t)LF_GENEWHIP_HEIGHT; ++row) {
    if (memcmp(left + row * LF_GENEWHIP_STRIDE,
               right + row * LF_GENEWHIP_STRIDE,
               LF_GENEWHIP_ROW_BYTES) != 0) {
      return 0;
    }
  }
  return 1;
}

static int run_split_combined(lf_genewhip_tap *tap, uint32_t visible_port) {
  uint8_t batch_rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t split_rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t batch_video[LF_GENEWHIP_VIDEO_STORAGE];
  uint8_t split_video[LF_GENEWHIP_VIDEO_STORAGE];
  uint8_t batch_digest[32] = {0};
  uint8_t split_digest[32] = {0};
  uint8_t pcm_digest[32] = {0};
  int16_t batch_audio[LF_GENEWHIP_AUDIO_CAPACITY];
  int16_t split_audio[LF_GENEWHIP_AUDIO_CAPACITY];
  lf_instance *batch = NULL;
  lf_instance *split = NULL;
  const uint32_t spans[2] = {UINT32_C(0x0000), UINT32_C(0x1111)};
  char name[128];
  int opened = open_public_fixture(visible_port, &batch, batch_rom) &&
               open_public_fixture(visible_port, &split, split_rom);
  (void)snprintf(name, sizeof(name), "port %u split/batch twins load", visible_port);
  check(tap, opened, name);
  if (opened == 0) {
    goto done;
  }
  for (size_t span = 0U; span < 2U; ++span) {
    const uint32_t buttons = spans[span];
    const uint32_t split_parts[3] = {1U, 1U, 2U};
    lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
    lf_run_request batch_request = {
        .struct_size = sizeof(batch_request),
        .work_units = 4U,
        .video_data = batch_video,
        .video_capacity_bytes = LF_GENEWHIP_EXTENT,
        .video_stride_bytes = LF_GENEWHIP_STRIDE,
        .audio_data = batch_audio,
        .audio_capacity_samples = LF_GENEWHIP_AUDIO_CAPACITY,
    };
    lf_run_result batch_result = {.struct_size = sizeof(batch_result)};
    size_t split_audio_samples = 0U;
    uint32_t split_completed = 0U;
    lf_run_result split_last = {.struct_size = sizeof(split_last)};
    memset(batch_video, LF_GENEWHIP_VIDEO_SENTINEL, sizeof(batch_video));
    memset(split_video, LF_GENEWHIP_VIDEO_SENTINEL, sizeof(split_video));
    memset(batch_audio, 0, sizeof(batch_audio));
    memset(split_audio, 0, sizeof(split_audio));
    const int inputs_ok = lf_set_input(batch, &input) == LF_OK &&
                          lf_set_input(split, &input) == LF_OK;
    const lf_status batch_status =
        inputs_ok != 0 ? lf_advance(batch, &batch_request, &batch_result)
                       : LF_UNSUPPORTED;
    for (size_t part = 0U; part < 3U && batch_status == LF_OK; ++part) {
      lf_run_request split_request = {
          .struct_size = sizeof(split_request),
          .work_units = split_parts[part],
          .video_data = split_video,
          .video_capacity_bytes = LF_GENEWHIP_EXTENT,
          .video_stride_bytes = LF_GENEWHIP_STRIDE,
          .audio_data = split_audio + split_audio_samples,
          .audio_capacity_samples =
              LF_GENEWHIP_AUDIO_CAPACITY - split_audio_samples,
      };
      split_last = (lf_run_result){.struct_size = sizeof(split_last)};
      if (lf_advance(split, &split_request, &split_last) != LF_OK ||
          split_last.stop_reason != LF_STOP_BUDGET_REACHED) {
        split_completed = 0U;
        break;
      }
      split_audio_samples += split_last.audio_produced_samples;
      split_completed += split_last.actual_units;
    }
    (void)snprintf(name, sizeof(name),
                   "port %u span %zu combines four field units", visible_port,
                   span);
    check(tap, batch_status == LF_OK && batch_result.actual_units == 4U &&
                   batch_result.cumulative_units == (uint64_t)(span + 1U) * 4U,
          name);
    (void)snprintf(name, sizeof(name),
                   "port %u span %zu split requests complete four units",
                   visible_port, span);
    check(tap, split_completed == 4U &&
                   split_last.cumulative_units == (uint64_t)(span + 1U) * 4U,
          name);
    (void)snprintf(name, sizeof(name),
                   "port %u span %zu split/batch RGB24 is byte-identical",
                   visible_port, span);
    check(tap, packed_video_equal(batch_video, split_video) &&
                   make_video_digest(batch_video, batch_digest) &&
                   make_video_digest(split_video, split_digest) &&
                   digest_matches(batch_digest, split_digest),
          name);
    (void)snprintf(name, sizeof(name),
                   "port %u span %zu split/batch PCM is concatenation-identical",
                   visible_port, span);
    check(tap, batch_result.audio_produced_samples == split_audio_samples &&
                   batch_result.audio_produced_samples != 0U &&
                   memcmp(batch_audio, split_audio,
                          split_audio_samples * sizeof(split_audio[0])) == 0 &&
                   make_pcm_digest(batch_audio,
                                   batch_result.audio_produced_samples,
                                   pcm_digest),
          name);
    (void)snprintf(name, sizeof(name),
                   "port %u span %zu matches positive direct color oracle",
                   visible_port, span);
    check(tap, digest_matches(
                   batch_digest,
                   lf_genewhip_oracle_video_sha256[visible_port]
                       [span == 0U ? 1U : 2U]),
          name);
  }
done:
  if (batch != NULL) {
    (void)lf_destroy(&batch);
  }
  if (split != NULL) {
    (void)lf_destroy(&split);
  }
  return 1;
}

static int run_public_halts(lf_genewhip_tap *tap, uint32_t visible_port) {
  uint8_t normal_rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t immediate_rom[516];
  uint8_t unsupported_rom[514];
  uint8_t *delayed_rom = NULL;
  uint8_t immediate_video[LF_GENEWHIP_VIDEO_STORAGE];
  uint8_t delayed_video[LF_GENEWHIP_VIDEO_STORAGE];
  uint8_t control_video[LF_GENEWHIP_VIDEO_STORAGE];
  int16_t immediate_audio[LF_GENEWHIP_AUDIO_CAPACITY];
  int16_t delayed_audio[LF_GENEWHIP_AUDIO_CAPACITY];
  int16_t control_audio[LF_GENEWHIP_AUDIO_CAPACITY];
  lf_instance *immediate = NULL;
  lf_instance *unsupported = NULL;
  lf_instance *delayed = NULL;
  lf_instance *control = NULL;
  char name[128];
  int ok = 0;

  const size_t normal_size =
      lf_build_genewhip_fixture(normal_rom, sizeof(normal_rom), visible_port);
  const size_t immediate_size = lf_build_genewhip_halt_fixture(
      immediate_rom, sizeof(immediate_rom), 0U, 0);
  const size_t unsupported_size = lf_build_genewhip_halt_fixture(
      unsupported_rom, sizeof(unsupported_rom), 0U, 1);
  delayed_rom = (uint8_t *)malloc((size_t)65536U);
  const size_t delayed_size =
      delayed_rom == NULL
          ? 0U
          : lf_build_genewhip_halt_fixture(delayed_rom, (size_t)65536U,
                                           (size_t)32510U, 0);
  check(tap, normal_size == sizeof(normal_rom) &&
                 immediate_size == sizeof(immediate_rom) &&
                 unsupported_size == sizeof(unsupported_rom) &&
                 delayed_size == (size_t)65536U,
        "guest halt fixtures are generated from original instructions");
  if (normal_size != sizeof(normal_rom) ||
      immediate_size != sizeof(immediate_rom) ||
      unsupported_size != sizeof(unsupported_rom) ||
      delayed_size != (size_t)65536U) {
    goto done;
  }

  {
    lf_load_request load = {
        .struct_size = sizeof(load),
        .content_data = immediate_rom,
        .content_size_bytes = immediate_size,
        .configuration_id = "genewhip-va3-ntsc-u-linear",
    };
    lf_load_result loaded = {.struct_size = sizeof(loaded)};
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = immediate_video,
        .video_capacity_bytes = LF_GENEWHIP_EXTENT,
        .video_stride_bytes = LF_GENEWHIP_STRIDE,
        .audio_data = immediate_audio,
        .audio_capacity_samples = LF_GENEWHIP_AUDIO_CAPACITY,
    };
    lf_run_result result = {.struct_size = sizeof(result)};
    lf_input input = {.struct_size = sizeof(input), .buttons = 0x1111U};
    memset(immediate_video, LF_GENEWHIP_VIDEO_SENTINEL,
           sizeof(immediate_video));
    for (size_t sample = 0U; sample < LF_GENEWHIP_AUDIO_CAPACITY; ++sample) {
      immediate_audio[sample] = LF_GENEWHIP_AUDIO_SENTINEL;
    }
    const int loaded_ok = lf_create("genewhip-ntsc-v1", NULL, &immediate) ==
                              LF_OK &&
                          lf_load(immediate, &load, &loaded) == LF_OK &&
                          loaded.loaded == 1U;
    check(tap, loaded_ok, "immediate STOP fixture loads publicly");
    const lf_status input_status =
        loaded_ok != 0 ? lf_set_input(immediate, &input) : LF_UNSUPPORTED;
    const lf_status run_status = loaded_ok != 0 && input_status == LF_OK
                                     ? lf_advance(immediate, &request, &result)
                                     : LF_UNSUPPORTED;
    (void)snprintf(name, sizeof(name),
                   "port %u immediate STOP reports halt without media",
                   visible_port);
    check(tap, run_status == LF_OK && result.stop_reason == LF_STOP_CORE_HALTED &&
                   result.actual_units == 0U && result.cumulative_units == 0U &&
                   result.video_valid == 0U && result.audio_valid == 0U &&
                   result.audio_produced_samples == 0U,
          name);
    int intact = 1;
    for (size_t byte = 0U; byte < sizeof(immediate_video); ++byte) {
      if (immediate_video[byte] != LF_GENEWHIP_VIDEO_SENTINEL) {
        intact = 0;
        break;
      }
    }
    for (size_t sample = 0U; sample < LF_GENEWHIP_AUDIO_CAPACITY; ++sample) {
      if (immediate_audio[sample] != LF_GENEWHIP_AUDIO_SENTINEL) {
        intact = 0;
        break;
      }
    }
    check(tap, intact, "immediate STOP preserves both caller buffers");
    lf_run_result repeated = {.struct_size = sizeof(repeated)};
    check(tap, loaded_ok != 0 &&
                   lf_advance(immediate, &request, &repeated) == LF_OK &&
                   repeated.stop_reason == LF_STOP_CORE_HALTED &&
                   repeated.actual_units == 0U &&
                   repeated.cumulative_units == 0U,
          "immediate STOP remains latched on a positive request");
    {
      lf_load_request normal_load = {
          .struct_size = sizeof(normal_load),
          .content_data = normal_rom,
          .content_size_bytes = normal_size,
          .configuration_id = "genewhip-va3-ntsc-u-linear",
      };
      lf_load_result reset_load = {.struct_size = sizeof(reset_load)};
      lf_run_result reset_result = {.struct_size = sizeof(reset_result)};
      uint8_t reset_digest[32] = {0};
      const int recovered =
          loaded_ok != 0 && lf_load(immediate, &normal_load, &reset_load) == LF_OK &&
          reset_load.loaded == 1U &&
          lf_advance(immediate, &request, &reset_result) == LF_OK &&
          reset_result.stop_reason == LF_STOP_BUDGET_REACHED &&
          reset_result.actual_units == 1U &&
          reset_result.cumulative_units == 1U &&
          reset_result.sampled_buttons == 0U &&
          make_video_digest(immediate_video, reset_digest) &&
          digest_matches(reset_digest,
                         lf_genewhip_oracle_video_sha256[visible_port][0]);
      check(tap, recovered,
            "valid replacement clears STOP and pending input at field zero");
    }
  }

  {
    lf_load_request load = {
        .struct_size = sizeof(load),
        .content_data = unsupported_rom,
        .content_size_bytes = unsupported_size,
        .configuration_id = "genewhip-va3-ntsc-u-linear",
    };
    lf_load_result loaded = {.struct_size = sizeof(loaded)};
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = immediate_video,
        .video_capacity_bytes = LF_GENEWHIP_EXTENT,
        .video_stride_bytes = LF_GENEWHIP_STRIDE,
        .audio_data = immediate_audio,
        .audio_capacity_samples = LF_GENEWHIP_AUDIO_CAPACITY,
    };
    lf_run_result result = {.struct_size = sizeof(result)};
    const int loaded_ok = lf_create("genewhip-ntsc-v1", NULL, &unsupported) ==
                              LF_OK &&
                          lf_load(unsupported, &load, &loaded) == LF_OK &&
                          loaded.loaded == 1U;
    memset(immediate_video, LF_GENEWHIP_VIDEO_SENTINEL,
           sizeof(immediate_video));
    for (size_t sample = 0U; sample < LF_GENEWHIP_AUDIO_CAPACITY; ++sample) {
      immediate_audio[sample] = LF_GENEWHIP_AUDIO_SENTINEL;
    }
    check(tap, loaded_ok != 0 &&
                   lf_advance(unsupported, &request, &result) == LF_OK &&
                   result.stop_reason == LF_STOP_CORE_HALTED &&
                   result.actual_units == 0U && result.video_valid == 0U &&
                   result.audio_valid == 0U,
          "unsupported 68000 instruction reports core halted without media");
  }

  {
    lf_load_request load = {
        .struct_size = sizeof(load),
        .content_data = delayed_rom,
        .content_size_bytes = delayed_size,
        .configuration_id = "genewhip-va3-ntsc-u-linear",
    };
    lf_load_result loaded = {.struct_size = sizeof(loaded)};
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = control_video,
        .video_capacity_bytes = LF_GENEWHIP_EXTENT,
        .video_stride_bytes = LF_GENEWHIP_STRIDE,
        .audio_data = control_audio,
        .audio_capacity_samples = LF_GENEWHIP_AUDIO_CAPACITY,
    };
    lf_run_result control_result = {.struct_size = sizeof(control_result)};
    const int control_loaded = lf_create("genewhip-ntsc-v1", NULL, &control) ==
                                   LF_OK &&
                               lf_load(control, &load, &loaded) == LF_OK &&
                               loaded.loaded == 1U;
    const lf_status control_status = control_loaded != 0
                                         ? lf_advance(control, &request,
                                                      &control_result)
                                         : LF_UNSUPPORTED;

    request.work_units = 2U;
    request.video_data = delayed_video;
    request.audio_data = delayed_audio;
    lf_run_result delayed_result = {.struct_size = sizeof(delayed_result)};
    loaded = (lf_load_result){.struct_size = sizeof(loaded)};
    const int delayed_loaded = lf_create("genewhip-ntsc-v1", NULL, &delayed) ==
                                   LF_OK &&
                               lf_load(delayed, &load, &loaded) == LF_OK &&
                               loaded.loaded == 1U;
    const lf_status delayed_status = delayed_loaded != 0
                                         ? lf_advance(delayed, &request,
                                                      &delayed_result)
                                         : LF_UNSUPPORTED;
    check(tap, control_status == LF_OK && control_result.actual_units == 1U &&
                   delayed_status == LF_OK &&
                   delayed_result.stop_reason == LF_STOP_CORE_HALTED &&
                   delayed_result.actual_units == 1U &&
                   delayed_result.cumulative_units == 1U &&
                   delayed_result.video_valid == 1U &&
                   delayed_result.audio_valid == 1U &&
                   delayed_result.audio_produced_samples ==
                       control_result.audio_produced_samples,
          "delayed STOP publishes only its earlier clean field");
    check(tap, packed_video_equal(control_video, delayed_video) &&
                   memcmp(control_audio, delayed_audio,
                          control_result.audio_produced_samples *
                              sizeof(control_audio[0])) == 0,
          "delayed STOP output equals the one-field clean control");
    lf_load_request normal_load = {
        .struct_size = sizeof(normal_load),
        .content_data = normal_rom,
        .content_size_bytes = normal_size,
        .configuration_id = "genewhip-va3-ntsc-u-linear",
    };
    lf_load_result reset_load = {.struct_size = sizeof(reset_load)};
    lf_run_request reset_run = request;
    lf_run_result reset_result = {.struct_size = sizeof(reset_result)};
    uint8_t reset_digest[32] = {0};
    reset_run.work_units = 1U;
    reset_run.video_data = delayed_video;
    reset_run.audio_data = delayed_audio;
    const int recovery = delayed_loaded != 0 &&
                         lf_load(delayed, &normal_load, &reset_load) == LF_OK &&
                         reset_load.loaded == 1U &&
                         lf_advance(delayed, &reset_run, &reset_result) == LF_OK &&
                         reset_result.stop_reason == LF_STOP_BUDGET_REACHED &&
                         reset_result.actual_units == 1U &&
                         reset_result.cumulative_units == 1U &&
                         reset_result.sampled_buttons == 0U;
    check(tap, recovery && make_video_digest(delayed_video, reset_digest) &&
                   digest_matches(reset_digest,
                                  lf_genewhip_oracle_video_sha256[visible_port][0]),
          "valid replacement clears halt and restarts at the initial oracle field");
  }
  ok = 1;

done:
  if (immediate != NULL) {
    (void)lf_destroy(&immediate);
  }
  if (unsupported != NULL) {
    (void)lf_destroy(&unsupported);
  }
  if (delayed != NULL) {
    (void)lf_destroy(&delayed);
  }
  if (control != NULL) {
    (void)lf_destroy(&control);
  }
  free(delayed_rom);
  return ok;
}

static int run_refusal_twins(lf_genewhip_tap *tap, uint32_t visible_port) {
  uint8_t subject_rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t control_rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t video_subject[LF_GENEWHIP_VIDEO_STORAGE];
  uint8_t video_control[LF_GENEWHIP_VIDEO_STORAGE];
  uint8_t video_digest[32] = {0};
  uint8_t control_digest[32] = {0};
  int16_t audio_subject[LF_GENEWHIP_AUDIO_STORAGE];
  int16_t audio_control[LF_GENEWHIP_AUDIO_STORAGE];
  lf_instance *subject = NULL;
  lf_instance *control = NULL;
  char name[128];
  int ok = 0;
  const int opened = open_public_fixture(visible_port, &subject, subject_rom) &&
                     open_public_fixture(visible_port, &control, control_rom);
  (void)snprintf(name, sizeof(name), "port %u refusal twins load", visible_port);
  check(tap, opened, name);
  if (opened == 0) {
    goto done;
  }
  {
    lf_input input = {.struct_size = sizeof(input), .buttons = 0xc224U};
    check(tap, lf_set_input(subject, &input) == LF_OK &&
                   lf_set_input(control, &input) == LF_OK,
          "twins receive the same pending pad state");
  }
  memset(video_subject, LF_GENEWHIP_VIDEO_SENTINEL, sizeof(video_subject));
  memset(audio_subject, 0x5a, sizeof(audio_subject));
  {
    lf_run_request zero_request = {
        .struct_size = sizeof(zero_request),
        .work_units = 0U,
        .video_data = video_subject,
        .video_capacity_bytes = LF_GENEWHIP_EXTENT,
        .video_stride_bytes = LF_GENEWHIP_STRIDE,
        .audio_data = audio_subject,
        .audio_capacity_samples = LF_GENEWHIP_AUDIO_CAPACITY,
    };
    lf_run_result zero_result = {.struct_size = sizeof(zero_result)};
    check(tap, lf_advance(subject, &zero_request, &zero_result) == LF_OK &&
                   zero_result.actual_units == 0U &&
                   zero_result.stop_reason == LF_STOP_BUDGET_REACHED &&
                   zero_result.video_valid == 0U && zero_result.audio_valid == 0U &&
                   all_video_is_sentinel(video_subject) &&
                   all_audio_is_sentinel(audio_subject),
          "zero-work request preserves pending input and both buffers");
  }
  {
    const struct {
      uint32_t work;
      size_t stride;
      size_t video_capacity;
      size_t audio_capacity;
      lf_status expected;
      const char *label;
    } refusals[] = {
        {1U, LF_GENEWHIP_ROW_BYTES - 1U, LF_GENEWHIP_VIDEO_STORAGE,
         LF_GENEWHIP_AUDIO_CAPACITY, LF_INVALID_ARGUMENT, "wrong stride"},
        {2U, LF_GENEWHIP_STRIDE, LF_GENEWHIP_EXTENT,
         LF_GENEWHIP_ORACLE_MAX_AUDIO_SCALARS * 2U - 1U,
         LF_BUFFER_TOO_SMALL, "short scalar capacity"},
        {2U, LF_GENEWHIP_STRIDE, LF_GENEWHIP_EXTENT - 1U,
         LF_GENEWHIP_AUDIO_CAPACITY, LF_BUFFER_TOO_SMALL,
         "short video capacity"},
        {5U, LF_GENEWHIP_STRIDE, LF_GENEWHIP_VIDEO_STORAGE,
         LF_GENEWHIP_AUDIO_CAPACITY, LF_LIMIT_EXCEEDED, "over-budget request"},
    };
    for (size_t index = 0U; index < sizeof(refusals) / sizeof(refusals[0]);
         ++index) {
      lf_run_request request = {
          .struct_size = sizeof(request),
          .work_units = refusals[index].work,
          .video_data = video_subject,
          .video_capacity_bytes = refusals[index].video_capacity,
          .video_stride_bytes = refusals[index].stride,
          .audio_data = audio_subject,
          .audio_capacity_samples = refusals[index].audio_capacity,
      };
      lf_run_result result = {.struct_size = sizeof(result)};
      const lf_status status = lf_advance(subject, &request, &result);
      (void)snprintf(name, sizeof(name), "port %u refuses %s before work",
                     visible_port, refusals[index].label);
      check(tap, status == refusals[index].expected &&
                     result.actual_units == 0U &&
                     result.cumulative_units == 0U &&
                     result.video_valid == 0U && result.audio_valid == 0U &&
                     all_video_is_sentinel(video_subject) &&
                     all_audio_is_sentinel(audio_subject),
            name);
    }
  }

  {
    uint8_t invalid[514] = {0};
    uint8_t odd[515] = {0};
    uint8_t *oversized = NULL;
    lf_profile profile = {.struct_size = sizeof(profile)};
    if (lf_get_profile("genewhip-ntsc-v1", NULL, &profile) == LF_OK &&
        profile.max_content_bytes < SIZE_MAX) {
      oversized = (uint8_t *)malloc(profile.max_content_bytes + 1U);
    }
    const struct {
      const uint8_t *data;
      size_t size;
      const char *configuration;
      lf_status expected;
      const char *label;
    } loads[] = {
        {invalid, sizeof(invalid), "unsupported-configuration",
         LF_UNSUPPORTED, "unsupported configuration"},
        {invalid, 0U, "genewhip-va3-ntsc-u-linear", LF_INVALID_ARGUMENT,
         "empty replacement"},
        {odd, sizeof(odd), "genewhip-va3-ntsc-u-linear", LF_INVALID_ARGUMENT,
         "odd-length replacement"},
        {invalid, sizeof(invalid), "genewhip-va3-ntsc-u-linear",
         LF_INVALID_ARGUMENT, "invalid-vector replacement"},
        {oversized, profile.max_content_bytes + 1U,
         "genewhip-va3-ntsc-u-linear", LF_LIMIT_EXCEEDED,
         "oversized replacement"},
    };
    for (size_t index = 0U; index < sizeof(loads) / sizeof(loads[0]); ++index) {
      lf_load_request request = {
          .struct_size = sizeof(request),
          .content_data = loads[index].data,
          .content_size_bytes = loads[index].size,
          .configuration_id = loads[index].configuration,
      };
      lf_load_result result = {.struct_size = sizeof(result)};
      const lf_status status = lf_load(subject, &request, &result);
      (void)snprintf(name, sizeof(name), "port %u rejects %s transactionally",
                     visible_port, loads[index].label);
      check(tap, status == loads[index].expected && result.loaded == 0U,
            name);
    }
    check(tap, oversized != NULL, "oversized replacement control allocated");
    free(oversized);
  }

  {
    lf_run_request request_subject = {
        .struct_size = sizeof(request_subject),
        .work_units = 1U,
        .video_data = video_subject,
        .video_capacity_bytes = LF_GENEWHIP_EXTENT,
        .video_stride_bytes = LF_GENEWHIP_STRIDE,
        .audio_data = audio_subject,
        .audio_capacity_samples = LF_GENEWHIP_AUDIO_CAPACITY,
    };
    lf_run_request request_control = request_subject;
    lf_run_result result_subject = {.struct_size = sizeof(result_subject)};
    lf_run_result result_control = {.struct_size = sizeof(result_control)};
    request_control.video_data = video_control;
    request_control.audio_data = audio_control;
    memset(video_subject, LF_GENEWHIP_VIDEO_SENTINEL, sizeof(video_subject));
    memset(video_control, LF_GENEWHIP_VIDEO_SENTINEL, sizeof(video_control));
    memset(audio_subject, 0, sizeof(audio_subject));
    memset(audio_control, 0, sizeof(audio_control));
    const lf_status subject_status =
        lf_advance(subject, &request_subject, &result_subject);
    const lf_status control_status =
        lf_advance(control, &request_control, &result_control);
    (void)snprintf(name, sizeof(name),
                   "port %u rejected work/load leaves pending input and next field",
                   visible_port);
    check(tap, subject_status == LF_OK && control_status == LF_OK &&
                   result_subject.sampled_buttons == 0xc224U &&
                   result_control.sampled_buttons == 0xc224U &&
                   result_subject.cumulative_units == 1U &&
                   result_control.cumulative_units == 1U &&
                   result_subject.audio_produced_samples ==
                       result_control.audio_produced_samples &&
                   packed_video_equal(video_subject, video_control) &&
                   memcmp(audio_subject, audio_control,
                          result_subject.audio_produced_samples *
                              sizeof(audio_subject[0])) == 0,
          name);
    (void)snprintf(name, sizeof(name),
                   "port %u rejected replacement continuation matches direct frame",
                   visible_port);
    check(tap, make_video_digest(video_subject, video_digest) &&
                   make_video_digest(video_control, control_digest) &&
                   digest_matches(video_digest, control_digest),
          name);
  }
  ok = 1;

done:
  if (subject != NULL) {
    (void)lf_destroy(&subject);
  }
  if (control != NULL) {
    (void)lf_destroy(&control);
  }
  return ok;
}

int main(void) {
  lf_genewhip_tap tap = {0};
  (void)puts("TAP version 13");
  if (!profile_and_refusal_checks(&tap)) {
    return EXIT_FAILURE;
  }
  for (uint32_t visible_port = 0U;
       visible_port < LF_GENEWHIP_ORACLE_VISIBLE_PORTS; ++visible_port) {
    if (!run_public_port(&tap, visible_port)) {
      return EXIT_FAILURE;
    }
    if (!run_split_combined(&tap, visible_port) ||
        !run_refusal_twins(&tap, visible_port) ||
        !run_public_halts(&tap, visible_port)) {
      return EXIT_FAILURE;
    }
  }
  if (!run_public_sustained_h32(&tap)) {
    return EXIT_FAILURE;
  }
  (void)printf("1..%zu\n", tap.index);
  (void)puts("# genewhip_source_h32: fields=2 native_width=256 public=320x224 active=pinned sidebands=black mutations=detected result=pass");
  return tap.failures == 0U ? EXIT_SUCCESS : EXIT_FAILURE;
}

#endif
