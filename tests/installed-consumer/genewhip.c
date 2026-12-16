#include <libfuturo/libfuturo.h>

#if defined(LF_GENEWHIP_EXPECT_DISABLED)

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
#define LF_GENEWHIP_AUDIO_CAPACITY ((size_t)16384U)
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

static void *test_allocate(void *context, size_t bytes) {
  (void)context;
  return malloc(bytes);
}

static void test_deallocate(void *context, void *allocation) {
  (void)context;
  free(allocation);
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
            profile.min_video_stride_bytes == LF_GENEWHIP_ROW_BYTES &&
            profile.max_audio_samples_per_call ==
                LF_GENEWHIP_ORACLE_MAX_AUDIO_SCALARS &&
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
          video_padding_is_intact(video) &&
              audio_after_is_intact(audio, 0U) &&
              video[0] == LF_GENEWHIP_VIDEO_SENTINEL &&
              audio[0] == LF_GENEWHIP_AUDIO_SENTINEL,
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
    check(tap,
          lf_advance(instance, &request, &result) == LF_OK &&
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
  }
  (void)printf("1..%zu\n", tap.index);
  return tap.failures == 0U ? EXIT_SUCCESS : EXIT_FAILURE;
}

#endif
