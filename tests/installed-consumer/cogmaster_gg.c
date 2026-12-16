#include <libfuturo/libfuturo.h>

#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#include "cogmaster_gg_fixture.h"
#include "cogmaster_gg_oracle.h"
#include "sha256.h"

#define GG_WIDTH 160U
#define GG_HEIGHT 144U
#define GG_VIDEO_STRIDE ((size_t)GG_WIDTH * 3U + (size_t)5U)
#define GG_VIDEO_EXTENT \
  ((size_t)(GG_HEIGHT - 1U) * GG_VIDEO_STRIDE + (size_t)GG_WIDTH * 3U)
#define GG_VIDEO_CAPACITY (GG_VIDEO_STRIDE * (size_t)GG_HEIGHT + (size_t)7U)
#define GG_AUDIO_CAPACITY ((size_t)802U * (size_t)2U)
#define GG_AUDIO_STORAGE (GG_AUDIO_CAPACITY + (size_t)7U)
#define GG_OUTPUT_SENTINEL UINT8_C(0xA5)
#define GG_AUDIO_SENTINEL INT16_C(0x5A5A)
#define GG_START_BUTTON (UINT32_C(1) << 17U)
#define GG_P1_BUTTONS_AND_DIRECTIONS UINT32_C(0x000000F3)
#define GG_INPUT_MASK (GG_START_BUTTON | GG_P1_BUTTONS_AND_DIRECTIONS)
#define GG_ACTIVE_VIDEO_BYTES ((size_t)GG_WIDTH * (size_t)GG_HEIGHT * 3U)
#define GG_EEPROM_ROM_BYTES ((size_t)65536U)
#define GG_EEPROM_MEDIA_BYTES ((size_t)128U)
#define GG_EEPROM_IDENTITY "cogmaster-gg-sega-eeprom-v1"

typedef enum gg_oracle_mutation {
  GG_MUTATION_NONE = 0,
  GG_MUTATION_VIDEO = 1,
  GG_MUTATION_PCM = 2,
  GG_MUTATION_INPUT = 3,
} gg_oracle_mutation;

typedef struct gg_observation {
  const char *name;
  uint32_t buttons;
  uint32_t repeat_frames;
  uint8_t center_red;
  uint8_t center_green;
} gg_observation;

typedef struct gg_input_observation {
  const char *name;
  uint32_t buttons;
  uint8_t red;
  uint8_t green;
  uint8_t blue;
} gg_input_observation;

static const gg_input_observation k_input_observations[] = {
    {"up", UINT32_C(0x10), 0U, UINT8_C(0xFF), 0U},
    {"down", UINT32_C(0x20), 0U, 0U, UINT8_C(0xFF)},
    {"left", UINT32_C(0x40), UINT8_C(0xFF), 0U, 0U},
    {"right", UINT32_C(0x80), UINT8_C(0xFF), UINT8_C(0xFF), 0U},
    {"button1", UINT32_C(0x01), 0U, UINT8_C(0xFF), UINT8_C(0xFF)},
    {"button2", UINT32_C(0x02), UINT8_C(0xFF), 0U, UINT8_C(0xFF)},
};

static const char k_eeprom_fixture_sha256[] =
    "1f7ed7d1dd4fada1ebf461d3b21a73088036d0a35305f7d20f701c8c7ca85b9a";

static const gg_observation k_observations[] = {
    {"released", 0U, 1U, UINT8_C(0xFF), 0U},
    {"pressed", GG_START_BUTTON, 2U, 0U, UINT8_C(0xFF)},
    {"held", GG_START_BUTTON, 1U, 0U, UINT8_C(0xFF)},
    {"released-again", 0U, 2U, UINT8_C(0xFF), 0U},
    {"repressed", GG_START_BUTTON, 2U, 0U, UINT8_C(0xFF)},
};

static int fail(const char *message) {
  (void)fprintf(stderr, "cogmaster_gg: %s\n", message);
  return 0;
}

static int fail_exit(const char *message) {
  (void)fail(message);
  return EXIT_FAILURE;
}

static int profile_matches(const lf_profile *profile, const char *profile_id,
                           const char *configuration_id) {
  return profile != NULL && profile->profile_id != NULL &&
         strcmp(profile->profile_id, profile_id) == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "cogmaster") == 0 &&
         profile->video_format == LF_VIDEO_RGB24 &&
         profile->video_width == GG_WIDTH &&
         profile->video_height == GG_HEIGHT &&
         profile->video_bytes_per_pixel == 3U &&
         profile->audio_encoding == LF_AUDIO_S16_NATIVE &&
         profile->audio_layout == LF_AUDIO_INTERLEAVED &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U &&
         profile->audio_channels == 2U &&
         profile->max_audio_samples_per_call == GG_AUDIO_CAPACITY &&
         profile->input_mask == GG_INPUT_MASK &&
         profile->time_unit == LF_TIME_FRAME &&
         profile->frame_rate_numerator == UINT32_C(1640625) &&
         profile->frame_rate_denominator == UINT32_C(27379) &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id, configuration_id) == 0;
}

static int is_sentinel_output(const uint8_t video[GG_VIDEO_CAPACITY],
                              const int16_t audio[GG_AUDIO_STORAGE]) {
  for (size_t index = 0U; index < GG_VIDEO_CAPACITY; ++index) {
    if (video[index] != GG_OUTPUT_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = 0U; index < GG_AUDIO_STORAGE; ++index) {
    if (audio[index] != GG_AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static void reset_outputs(uint8_t video[GG_VIDEO_CAPACITY],
                          int16_t audio[GG_AUDIO_STORAGE]) {
  memset(video, GG_OUTPUT_SENTINEL, GG_VIDEO_CAPACITY);
  for (size_t index = 0U; index < GG_AUDIO_STORAGE; ++index) {
    audio[index] = GG_AUDIO_SENTINEL;
  }
}

static int advance_frame(lf_instance *instance, uint32_t expected_buttons,
                         uint64_t expected_cumulative,
                         uint8_t video[GG_VIDEO_CAPACITY],
                         int16_t audio[GG_AUDIO_STORAGE],
                         lf_run_result *result) {
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = GG_VIDEO_CAPACITY,
      .video_stride_bytes = GG_VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = GG_AUDIO_CAPACITY,
  };
  *result = (lf_run_result){.struct_size = sizeof(*result)};
  if (lf_advance(instance, &request, result) != LF_OK ||
      result->actual_units != 1U || result->cumulative_units != expected_cumulative ||
      result->sampled_buttons != expected_buttons ||
      result->video_valid != 1U || result->audio_valid != 1U ||
      result->video_width != GG_WIDTH || result->video_height != GG_HEIGHT ||
      result->video_format != LF_VIDEO_RGB24 ||
      result->video_stride_bytes != GG_VIDEO_STRIDE ||
      result->video_extent_bytes != GG_VIDEO_EXTENT ||
      result->audio_encoding != LF_AUDIO_S16_NATIVE ||
      result->audio_layout != LF_AUDIO_INTERLEAVED ||
      result->audio_rate_numerator != 48000U ||
      result->audio_rate_denominator != 1U || result->audio_channels != 2U ||
      result->audio_produced_samples != (size_t)1602U ||
      result->stop_reason != LF_STOP_BUDGET_REACHED) {
    return fail("public frame contract mismatch");
  }
  return 1;
}

static int run_frame(lf_instance *instance, uint32_t buttons,
                     uint64_t expected_cumulative,
                     uint8_t video[GG_VIDEO_CAPACITY],
                     int16_t audio[GG_AUDIO_STORAGE],
                     lf_run_result *result) {
  const lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  if (lf_set_input(instance, &input) != LF_OK) {
    return fail("public input mask refused an expected control");
  }
  return advance_frame(instance, buttons, expected_cumulative, video, audio,
                       result);
}

static int center_color_matches(const uint8_t video[GG_VIDEO_CAPACITY],
                                uint8_t red, uint8_t green, uint8_t blue) {
  const size_t center = (size_t)64U * GG_VIDEO_STRIDE + (size_t)80U * 3U;
  return video[center] == red && video[center + 1U] == green &&
         video[center + 2U] == blue;
}

static int digest_matches_hex(const uint8_t digest[32], const char *expected) {
  static const char alphabet[] = "0123456789abcdef";
  char actual[65];
  if (expected == NULL || strlen(expected) != 64U) {
    return 0;
  }
  for (size_t index = 0U; index < 32U; ++index) {
    actual[index * 2U] = alphabet[digest[index] >> 4U];
    actual[index * 2U + 1U] = alphabet[digest[index] & UINT8_C(0x0F)];
  }
  actual[64] = '\0';
  return strcmp(actual, expected) == 0;
}

static int read_eeprom_fixture(const char *path,
                               uint8_t rom[GG_EEPROM_ROM_BYTES]) {
  FILE *fixture = NULL;
  uint8_t digest[32];
  int result = 0;
  if (path == NULL || path[0] == '\0' || rom == NULL) {
    return 0;
  }
  fixture = fopen(path, "rb");
  if (fixture == NULL) {
    return 0;
  }
  if (fread(rom, 1U, GG_EEPROM_ROM_BYTES, fixture) ==
          GG_EEPROM_ROM_BYTES &&
      fgetc(fixture) == EOF && !ferror(fixture) &&
      lf_sha256_bytes(rom, GG_EEPROM_ROM_BYTES, digest) &&
      digest_matches_hex(digest, k_eeprom_fixture_sha256)) {
    result = 1;
  }
  if (fclose(fixture) != 0) {
    result = 0;
  }
  return result;
}

static int eeprom_payload_matches(const uint8_t payload[GG_EEPROM_MEDIA_BYTES],
                                  uint8_t counter) {
  if (payload[0] != UINT8_C(0x34) || payload[1] != UINT8_C(0x12) ||
      payload[2] != counter || payload[3] != 0U) {
    return 0;
  }
  for (size_t index = 4U; index < GG_EEPROM_MEDIA_BYTES; ++index) {
    if (payload[index] != UINT8_C(0xFF)) {
      return 0;
    }
  }
  return 1;
}

static int copy_eeprom(lf_instance *instance,
                       uint8_t payload[GG_EEPROM_MEDIA_BYTES],
                       uint64_t *generation) {
  lf_media_info info = {.struct_size = sizeof(info)};
  const lf_status status =
      lf_copy_media(instance, payload, GG_EEPROM_MEDIA_BYTES, &info);
  if (status != LF_OK) {
    (void)fprintf(stderr, "cogmaster_gg: EEPROM copy status=%d\n",
                  (int)status);
    return 0;
  }
  if (info.struct_size != sizeof(info) || info.identity == NULL ||
      strcmp(info.identity, GG_EEPROM_IDENTITY) != 0 ||
      info.extent_bytes != GG_EEPROM_MEDIA_BYTES) {
    (void)fprintf(stderr,
                  "cogmaster_gg: EEPROM media identity=%s extent=%zu\n",
                  info.identity != NULL ? info.identity : "(null)",
                  info.extent_bytes);
    return 0;
  }
  if (generation != NULL) {
    *generation = info.guest_generation;
  }
  return 1;
}

static int check_output(const gg_observation *observation, size_t index,
                        const uint8_t video[GG_VIDEO_CAPACITY],
                        const int16_t audio[GG_AUDIO_STORAGE],
                        size_t samples, gg_oracle_mutation mutation) {
  const size_t left_edge = 0U;
  const size_t right_edge = (size_t)(GG_WIDTH - 1U) * 3U;
  const size_t center = (size_t)64U * GG_VIDEO_STRIDE + (size_t)80U * 3U;
  int audio_min[2] = {INT_MAX, INT_MAX};
  int audio_max[2] = {INT_MIN, INT_MIN};
  int channels_differ = 0;
  uint8_t canonical_video[GG_ACTIVE_VIDEO_BYTES];
  uint8_t canonical_pcm[LF_COGMASTER_GG_ORACLE_AUDIO_SAMPLES * 2U];
  uint8_t actual_video_digest[32];
  uint8_t actual_pcm_digest[32];
  uint8_t expected_video_digest[32];
  uint8_t expected_pcm_digest[32];
  uint8_t expected_center_red = observation != NULL
                                    ? observation->center_red
                                    : 0U;
  uint8_t expected_center_green = observation != NULL
                                      ? observation->center_green
                                      : 0U;
  if (mutation == GG_MUTATION_INPUT && index == 0U) {
    expected_center_red = 0U;
    expected_center_green = UINT8_C(0xFF);
  }
  if (observation == NULL || index >= LF_COGMASTER_GG_ORACLE_OBSERVATIONS ||
      samples != lf_cogmaster_gg_oracle_audio_sample_counts[index] ||
      video[left_edge] != 0U || video[left_edge + 1U] != UINT8_C(0xFF) ||
      video[left_edge + 2U] != 0U || video[right_edge] != 0U ||
      video[right_edge + 1U] != 0U ||
      video[right_edge + 2U] != UINT8_C(0xFF) ||
      video[center] != expected_center_red ||
      video[center + 1U] != expected_center_green ||
      video[center + 2U] != 0U) {
    return fail("guest marker or native crop edge mismatch");
  }
  for (size_t row = 0U; row < GG_HEIGHT; ++row) {
    const size_t padding = row * GG_VIDEO_STRIDE + (size_t)GG_WIDTH * 3U;
    for (size_t byte = 0U; byte < (size_t)5U; ++byte) {
      if (video[padding + byte] != GG_OUTPUT_SENTINEL) {
        return fail("video row padding was overwritten");
      }
    }
  }
  for (size_t sample = 0U; sample < samples; sample += 2U) {
    for (size_t channel = 0U; channel < 2U; ++channel) {
      const int value = (int)audio[sample + channel];
      if (value < audio_min[channel]) {
        audio_min[channel] = value;
      }
      if (value > audio_max[channel]) {
        audio_max[channel] = value;
      }
    }
    if (audio[sample] != audio[sample + 1U]) {
      channels_differ = 1;
    }
  }
  if (audio_min[0] >= 0 || audio_max[0] <= 0 || audio_min[1] >= 0 ||
      audio_max[1] <= 0 || channels_differ == 0) {
    return fail("stereo channels are silent or identical");
  }
  for (size_t sample = samples; sample < GG_AUDIO_STORAGE; ++sample) {
    if (audio[sample] != GG_AUDIO_SENTINEL) {
      return fail("audio tail canary was overwritten");
    }
  }
  for (size_t row = 0U; row < GG_HEIGHT; ++row) {
    memcpy(canonical_video + row * (size_t)GG_WIDTH * 3U,
           video + row * GG_VIDEO_STRIDE, (size_t)GG_WIDTH * 3U);
  }
  for (size_t sample = 0U; sample < samples; ++sample) {
    const uint16_t bits = (uint16_t)audio[sample];
    canonical_pcm[sample * 2U] = (uint8_t)(bits & UINT16_C(0x00FF));
    canonical_pcm[sample * 2U + 1U] = (uint8_t)(bits >> 8U);
  }
  if (!lf_sha256_bytes(canonical_video, sizeof(canonical_video),
                       actual_video_digest) ||
      !lf_sha256_bytes(canonical_pcm, samples * 2U, actual_pcm_digest)) {
    return fail("output digest calculation failed");
  }
  memcpy(expected_video_digest, lf_cogmaster_gg_oracle_video_sha256[index],
         sizeof(expected_video_digest));
  memcpy(expected_pcm_digest, lf_cogmaster_gg_oracle_pcm_sha256[index],
         sizeof(expected_pcm_digest));
  if (mutation == GG_MUTATION_VIDEO) {
    expected_video_digest[0] ^= UINT8_C(0x01);
  }
  if (mutation == GG_MUTATION_PCM) {
    expected_pcm_digest[0] ^= UINT8_C(0x01);
  }
  if (memcmp(actual_video_digest, expected_video_digest,
             sizeof(actual_video_digest)) != 0) {
    return fail("video SHA-256 mismatch");
  }
  if (memcmp(actual_pcm_digest, expected_pcm_digest,
             sizeof(actual_pcm_digest)) != 0) {
    return fail("PCM SHA-256 mismatch");
  }
  return 1;
}

static int load_fixture(lf_instance *instance, const uint8_t *rom,
                        size_t rom_size, const char *configuration_id) {
  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = rom_size,
      .configuration_id = configuration_id,
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  return lf_load(instance, &request, &result) == LF_OK && result.loaded == 1U &&
         result.content_size_bytes == rom_size &&
         result.effective_configuration_id != NULL &&
         strcmp(result.effective_configuration_id,
                "gg-export-ntsc-native-fm-off") == 0;
}

static int run_consumer(gg_oracle_mutation mutation) {
  uint8_t rom[LF_COGMASTER_GG_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32];
  uint8_t video[GG_VIDEO_CAPACITY];
  uint8_t twin_video[GG_VIDEO_CAPACITY];
  int16_t audio[GG_AUDIO_STORAGE];
  int16_t twin_audio[GG_AUDIO_STORAGE];
  lf_profile default_profile = {.struct_size = sizeof(default_profile)};
  lf_profile explicit_profile = {.struct_size = sizeof(explicit_profile)};
  lf_profile mismatched_profile = {.struct_size = sizeof(mismatched_profile)};
  lf_instance *instance = NULL;
  lf_instance *twin = NULL;
  uint64_t cumulative = 0U;
  lf_run_result result = {.struct_size = sizeof(result)};
  const size_t rom_size = lf_build_cogmaster_gg_fixture(rom, sizeof(rom));

  if (rom_size != sizeof(rom)) {
    return fail_exit("fixture generation failed");
  }
  if (!lf_sha256_bytes(rom, rom_size, rom_digest) ||
      memcmp(rom_digest, lf_cogmaster_gg_oracle_rom_sha256,
             sizeof(rom_digest)) != 0) {
    return fail_exit("fixture SHA-256 mismatch");
  }
  if (lf_get_profile("cogmaster-gg-ntsc-v1", NULL, &default_profile) !=
          LF_OK ||
      lf_get_profile("cogmaster-gg-ntsc-v1",
                      "gg-export-ntsc-native-fm-off", &explicit_profile) !=
          LF_OK ||
      !profile_matches(&default_profile, "cogmaster-gg-ntsc-v1",
                       "gg-export-ntsc-native-fm-off") ||
      !profile_matches(&explicit_profile, "cogmaster-gg-ntsc-v1",
                       "gg-export-ntsc-native-fm-off")) {
    return fail_exit("default or explicit profile metadata mismatch");
  }
  if (lf_get_profile("cogmaster-gg-ntsc-v1", "sms2-export-ntsc-fm-off",
                     &mismatched_profile) != LF_UNSUPPORTED ||
      mismatched_profile.profile_id != NULL) {
    return fail_exit("mismatched configuration was not refused");
  }
  if (lf_create("cogmaster-gg-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL ||
      lf_create("cogmaster-gg-ntsc-v1", NULL, &twin) != LF_OK ||
      twin == NULL) {
    (void)lf_destroy(&instance);
    (void)lf_destroy(&twin);
    return fail_exit("instance creation failed");
  }
  {
    const lf_load_request bad_request = {
        .struct_size = sizeof(bad_request),
        .content_data = rom,
        .content_size_bytes = rom_size,
        .configuration_id = "sms2-export-ntsc-fm-off",
    };
    lf_load_result bad_result = {.struct_size = sizeof(bad_result)};
    if (lf_load(instance, &bad_request, &bad_result) != LF_UNSUPPORTED ||
        bad_result.loaded != 0U ||
        !load_fixture(instance, rom, rom_size, NULL) ||
        !load_fixture(twin, rom, rom_size,
                      "gg-export-ntsc-native-fm-off")) {
      (void)lf_destroy(&instance);
      (void)lf_destroy(&twin);
      return fail_exit("profile configuration load semantics failed");
    }
  }
  reset_outputs(video, audio);
  {
    const lf_input input = {.struct_size = sizeof(input), .buttons = 0U};
    const lf_run_request short_video = {
        .struct_size = sizeof(short_video),
        .work_units = 1U,
        .video_data = video,
        .video_capacity_bytes = GG_VIDEO_EXTENT - 1U,
        .video_stride_bytes = GG_VIDEO_STRIDE,
        .audio_data = audio,
        .audio_capacity_samples = GG_AUDIO_CAPACITY,
    };
    const lf_run_request short_audio = {
        .struct_size = sizeof(short_audio),
        .work_units = 1U,
        .video_data = video,
        .video_capacity_bytes = GG_VIDEO_CAPACITY,
        .video_stride_bytes = GG_VIDEO_STRIDE,
        .audio_data = audio,
        .audio_capacity_samples = GG_AUDIO_CAPACITY - 1U,
    };
    if (lf_set_input(instance, &input) != LF_OK ||
        lf_advance(instance, &short_video, &result) != LF_BUFFER_TOO_SMALL ||
        result.actual_units != 0U || result.cumulative_units != 0U ||
        !is_sentinel_output(video, audio)) {
      (void)lf_destroy(&instance);
      (void)lf_destroy(&twin);
      return fail_exit("short-video preflight changed output or guest state");
    }
    if (lf_advance(instance, &short_audio, &result) != LF_BUFFER_TOO_SMALL ||
        result.actual_units != 0U || result.cumulative_units != 0U ||
        !is_sentinel_output(video, audio)) {
      (void)lf_destroy(&instance);
      (void)lf_destroy(&twin);
      return fail_exit("short-audio preflight changed output or guest state");
    }
  }
  for (uint32_t warmup = 0U; warmup < 6U; ++warmup) {
    reset_outputs(video, audio);
    reset_outputs(twin_video, twin_audio);
    ++cumulative;
    if (!run_frame(instance, 0U, cumulative, video, audio, &result) ||
        !run_frame(twin, 0U, cumulative, twin_video, twin_audio, &result) ||
        memcmp(video, twin_video, sizeof(video)) != 0 ||
        memcmp(audio, twin_audio, sizeof(audio)) != 0) {
      (void)lf_destroy(&instance);
      (void)lf_destroy(&twin);
      return fail_exit("warm-up control sessions diverged");
    }
  }
  for (size_t observation = 0U;
       observation < sizeof(k_observations) / sizeof(k_observations[0]);
       ++observation) {
    for (uint32_t repeat = 0U;
         repeat < k_observations[observation].repeat_frames; ++repeat) {
      reset_outputs(video, audio);
      reset_outputs(twin_video, twin_audio);
      ++cumulative;
      if (!run_frame(instance, k_observations[observation].buttons, cumulative,
                     video, audio, &result) ||
          !run_frame(twin, k_observations[observation].buttons, cumulative,
                     twin_video, twin_audio, &result) ||
          memcmp(video, twin_video, sizeof(video)) != 0 ||
          memcmp(audio, twin_audio, sizeof(audio)) != 0) {
        (void)lf_destroy(&instance);
        (void)lf_destroy(&twin);
        return fail_exit("default and explicit configuration outputs diverged");
      }
    }
    if (!check_output(&k_observations[observation], observation, video, audio,
                      result.audio_produced_samples, mutation)) {
      (void)lf_destroy(&instance);
      (void)lf_destroy(&twin);
      return EXIT_FAILURE;
    }
    (void)printf("cogmaster_gg: observation=%s start=%u samples=%zu "
                 "result=pass\n",
                 k_observations[observation].name,
                 (unsigned int)(k_observations[observation].buttons != 0U),
                 result.audio_produced_samples);
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL ||
      lf_destroy(&twin) != LF_OK || twin != NULL) {
    return fail_exit("instance destroy failed");
  }
  (void)puts("cogmaster_gg: profile=cogmaster-gg-ntsc-v1 crop=160x144 "
             "stereo=start-guest result=pass");
  return EXIT_SUCCESS;
}

static int run_input_controls(void) {
  uint8_t rom[LF_COGMASTER_GG_FIXTURE_ROM_BYTES];
  uint8_t video[GG_VIDEO_CAPACITY];
  uint8_t no_media[128U];
  int16_t audio[GG_AUDIO_STORAGE];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_media_info mediaInfo = {.struct_size = sizeof(mediaInfo)};
  lf_instance *instance = NULL;
  lf_run_result result = {.struct_size = sizeof(result)};
  uint32_t mediaCapability = 0U;
  uint64_t cumulative = 0U;
  const size_t rom_size =
      lf_build_cogmaster_gg_input_fixture(rom, sizeof(rom));

  if (rom_size != sizeof(rom) ||
      lf_create("cogmaster-gg-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL ||
      !load_fixture(instance, rom, rom_size,
                    "gg-export-ntsc-native-fm-off") ||
      lf_get_profile("cogmaster-gg-ntsc-v1",
                     "gg-export-ntsc-native-fm-off", &profile) != LF_OK ||
      profile.media_extent_bytes != 0U ||
      lf_get_capability("cogmaster-gg-ntsc-v1",
                        "gg-export-ntsc-native-fm-off",
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &mediaCapability) !=
          LF_OK ||
      mediaCapability != 1U) {
    (void)lf_destroy(&instance);
    return fail_exit("input fixture load failed");
  }
  memset(no_media, UINT8_C(0x7B), sizeof(no_media));
  mediaInfo = (lf_media_info){
      .struct_size = sizeof(mediaInfo),
      .identity = "unchanged-unclassified-media",
      .extent_bytes = 123U,
      .guest_generation = 99U,
  };
  {
    uint8_t mediaSource[128U];
    memset(mediaSource, UINT8_C(0x55), sizeof(mediaSource));
    if (lf_copy_media(instance, no_media, sizeof(no_media), &mediaInfo) !=
            LF_UNSUPPORTED ||
        lf_import_media(instance, "cogmaster-gg-sega-eeprom-v1", mediaSource,
                        sizeof(mediaSource)) != LF_UNSUPPORTED ||
        mediaInfo.struct_size != sizeof(mediaInfo) ||
        strcmp(mediaInfo.identity, "unchanged-unclassified-media") != 0 ||
        mediaInfo.extent_bytes != 123U || mediaInfo.guest_generation != 99U) {
      (void)lf_destroy(&instance);
      return fail_exit("unclassified Game Gear media did not fail closed");
    }
    for (size_t index = 0U; index < sizeof(no_media); ++index) {
      if (no_media[index] != UINT8_C(0x7B)) {
        (void)lf_destroy(&instance);
        return fail_exit("unclassified media copy modified caller bytes");
      }
    }
  }
  for (uint32_t warmup = 0U; warmup < 6U; ++warmup) {
    reset_outputs(video, audio);
    ++cumulative;
    if (!run_frame(instance, 0U, cumulative, video, audio, &result)) {
      (void)lf_destroy(&instance);
      return EXIT_FAILURE;
    }
  }
  if (!center_color_matches(video, UINT8_C(0xFF), 0U, 0U)) {
    (void)lf_destroy(&instance);
    return fail_exit("neutral Game Gear input did not reach the guest port");
  }
  for (size_t index = 0U;
       index < sizeof(k_input_observations) / sizeof(k_input_observations[0]);
       ++index) {
    const gg_input_observation *observation = &k_input_observations[index];
    reset_outputs(video, audio);
    ++cumulative;
    if (!run_frame(instance, observation->buttons, cumulative, video, audio,
                   &result) ||
        !center_color_matches(video, observation->red, observation->green,
                              observation->blue)) {
      const size_t center =
          (size_t)64U * GG_VIDEO_STRIDE + (size_t)80U * 3U;
      (void)fprintf(stderr,
                    "cogmaster_gg: input=%s buttons=0x%08x expected=%02x%02x%02x actual=%02x%02x%02x marker mismatch\n",
                    observation->name, (unsigned int)observation->buttons,
                    observation->red, observation->green, observation->blue,
                    video[center], video[center + 1U], video[center + 2U]);
      (void)lf_destroy(&instance);
      return EXIT_FAILURE;
    }
    reset_outputs(video, audio);
    ++cumulative;
    if (!run_frame(instance, 0U, cumulative, video, audio, &result) ||
        !center_color_matches(video, UINT8_C(0xFF), 0U, 0U)) {
      (void)fprintf(stderr,
                    "cogmaster_gg: input=%s did not release at next advance\n",
                    observation->name);
      (void)lf_destroy(&instance);
      return EXIT_FAILURE;
    }
  }
  {
    const lf_input up = {.struct_size = sizeof(up), .buttons = UINT32_C(0x10)};
    const lf_input unsupported_p2 = {
        .struct_size = sizeof(unsupported_p2), .buttons = UINT32_C(0x0100)};
    const lf_input unsupported_reserved = {
        .struct_size = sizeof(unsupported_reserved), .buttons = UINT32_C(0x0004)};
    if (lf_set_input(instance, &up) != LF_OK ||
        lf_set_input(instance, &unsupported_p2) != LF_INVALID_ARGUMENT ||
        lf_set_input(instance, &unsupported_reserved) != LF_INVALID_ARGUMENT) {
      (void)lf_destroy(&instance);
      return fail_exit("unsupported P2 or reserved input bit was accepted");
    }
    reset_outputs(video, audio);
    ++cumulative;
    if (!advance_frame(instance, up.buttons, cumulative, video, audio,
                       &result) ||
        !center_color_matches(video, 0U, UINT8_C(0xFF), 0U)) {
      (void)lf_destroy(&instance);
      return fail_exit("rejected input changed the pending guest controls");
    }
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail_exit("input fixture destroy failed");
  }
  (void)puts("cogmaster_gg: neutral, six P1 controls, release, P2/reserved-refusal result=pass");
  return EXIT_SUCCESS;
}

static int run_eeprom_contract(const char *fixture_path) {
  uint8_t rom[GG_EEPROM_ROM_BYTES];
  uint8_t fresh[GG_EEPROM_MEDIA_BYTES];
  uint8_t restored[GG_EEPROM_MEDIA_BYTES];
  uint8_t before_refusals[GG_EEPROM_MEDIA_BYTES];
  uint8_t after_refusals[GG_EEPROM_MEDIA_BYTES];
  uint8_t wrong_extent[GG_EEPROM_MEDIA_BYTES + 1U];
  uint8_t output_guard[GG_EEPROM_MEDIA_BYTES + 2U];
  uint8_t video[GG_VIDEO_CAPACITY];
  int16_t audio[GG_AUDIO_STORAGE];
  lf_instance *fresh_instance = NULL;
  lf_instance *restored_instance = NULL;
  lf_run_result result = {.struct_size = sizeof(result)};
  lf_media_info info = {.struct_size = sizeof(info)};
  uint64_t fresh_generation = 0U;
  uint64_t restored_generation = 0U;
  uint64_t generation_after_refusals = 0U;
  uint64_t cumulative = 0U;
  const char *const info_sentinel = "unchanged-eeprom-info";
  int okay = 0;

  if (!read_eeprom_fixture(fixture_path, rom)) {
    (void)fail("verified EEPROM fixture file or digest failed");
    goto cleanup;
  }
  if (lf_create("cogmaster-gg-ntsc-v1", NULL, &fresh_instance) != LF_OK ||
      fresh_instance == NULL ||
      lf_create("cogmaster-gg-ntsc-v1", NULL, &restored_instance) != LF_OK ||
      restored_instance == NULL) {
    (void)fail("EEPROM instance creation failed");
    goto cleanup;
  }
  if (!load_fixture(fresh_instance, rom, sizeof(rom),
                    "gg-export-ntsc-native-fm-off") ||
      !load_fixture(restored_instance, rom, sizeof(rom),
                    "gg-export-ntsc-native-fm-off")) {
    (void)fail("verified EEPROM fixture load failed");
    goto cleanup;
  }
  if (!copy_eeprom(fresh_instance, before_refusals, &fresh_generation)) {
    (void)fail("classified EEPROM media was not available after load");
    goto cleanup;
  }
  for (uint32_t frame = 0U; frame < 3U; ++frame) {
    reset_outputs(video, audio);
    ++cumulative;
    if (!run_frame(fresh_instance, 0U, cumulative, video, audio, &result)) {
      goto cleanup;
    }
  }
  if (!copy_eeprom(fresh_instance, fresh, &fresh_generation) ||
      !eeprom_payload_matches(fresh, UINT8_C(1)) ||
      lf_import_media(fresh_instance, GG_EEPROM_IDENTITY, fresh,
                      sizeof(fresh)) != LF_INVALID_ARGUMENT) {
    (void)fail("fresh EEPROM write or post-advance refusal mismatch");
    goto cleanup;
  }
  {
    uint8_t after_late_import[GG_EEPROM_MEDIA_BYTES];
    if (!copy_eeprom(fresh_instance, after_late_import, NULL) ||
        memcmp(fresh, after_late_import, sizeof(fresh)) != 0) {
      (void)fail("rejected late import altered exact EEPROM bytes");
      goto cleanup;
    }
  }

  if (!copy_eeprom(restored_instance, before_refusals,
                   &restored_generation)) {
    (void)fail("initial restore media copy failed");
    goto cleanup;
  }
  memcpy(after_refusals, before_refusals, sizeof(after_refusals));
  if (lf_import_media(restored_instance, "wrong-eeprom-identity", fresh,
                      sizeof(fresh)) != LF_UNSUPPORTED ||
      lf_import_media(restored_instance, GG_EEPROM_IDENTITY, fresh,
                      sizeof(fresh) - 1U) != LF_INVALID_ARGUMENT) {
    (void)fail("wrong identity or short EEPROM input was accepted");
    goto cleanup;
  }
  memcpy(wrong_extent, fresh, sizeof(fresh));
  wrong_extent[GG_EEPROM_MEDIA_BYTES] = UINT8_C(0xFF);
  if (lf_import_media(restored_instance, GG_EEPROM_IDENTITY, wrong_extent,
                      sizeof(wrong_extent)) != LF_INVALID_ARGUMENT) {
    (void)fail("long EEPROM input was accepted");
    goto cleanup;
  }
  memset(output_guard, UINT8_C(0x6C), sizeof(output_guard));
  info = (lf_media_info){
      .struct_size = sizeof(info),
      .identity = info_sentinel,
      .extent_bytes = 77U,
      .guest_generation = 88U,
  };
  if (lf_copy_media(restored_instance, output_guard + 1U,
                    GG_EEPROM_MEDIA_BYTES - 1U, &info) !=
          LF_BUFFER_TOO_SMALL ||
      info.struct_size != sizeof(info) || info.identity != info_sentinel ||
      info.extent_bytes != 77U || info.guest_generation != 88U) {
    (void)fail("short EEPROM output changed result metadata");
    goto cleanup;
  }
  for (size_t index = 0U; index < sizeof(output_guard); ++index) {
    if (output_guard[index] != UINT8_C(0x6C)) {
      (void)fail("short EEPROM output modified caller bytes");
      goto cleanup;
    }
  }
  if (!copy_eeprom(restored_instance, after_refusals,
                   &generation_after_refusals) ||
      memcmp(before_refusals, after_refusals, sizeof(before_refusals)) != 0) {
    (void)fail("rejected EEPROM import changed bytes");
    goto cleanup;
  }
  if (generation_after_refusals != restored_generation) {
    (void)fail("rejected EEPROM import changed guest generation");
    goto cleanup;
  }
  if (lf_import_media(restored_instance, GG_EEPROM_IDENTITY, fresh,
                      sizeof(fresh)) != LF_OK ||
      !copy_eeprom(restored_instance, restored, &generation_after_refusals) ||
      memcmp(restored, fresh, sizeof(fresh)) != 0) {
    (void)fail("exact pre-advance EEPROM import failed");
    goto cleanup;
  }
  if (generation_after_refusals != restored_generation) {
    (void)fail("pre-advance import changed guest media generation");
    goto cleanup;
  }
  cumulative = 0U;
  for (uint32_t frame = 0U; frame < 3U; ++frame) {
    reset_outputs(video, audio);
    ++cumulative;
    if (!run_frame(restored_instance, 0U, cumulative, video,
                   audio, &result)) {
      goto cleanup;
    }
  }
  if (!copy_eeprom(restored_instance, restored, NULL) ||
      !eeprom_payload_matches(restored, UINT8_C(2))) {
    (void)fail("restored EEPROM did not continue at exact word geometry");
    goto cleanup;
  }
  okay = 1;
  (void)puts("cogmaster_gg: verified 128-byte EEPROM fresh=1 restored=2 disabled-write=preserved result=pass");

cleanup:
  if (lf_destroy(&fresh_instance) != LF_OK ||
      lf_destroy(&restored_instance) != LF_OK) {
    okay = 0;
    (void)fail("EEPROM instance cleanup failed");
  }
  return okay ? EXIT_SUCCESS : EXIT_FAILURE;
}

static int expect_mutation_failure(const char *executable,
                                   const char *mutation_argument,
                                   const char *expected_message) {
  int descriptors[2] = {-1, -1};
  pid_t child = 0;
  char output[4096];
  size_t output_used = 0U;
  int child_status = 0;
  if (executable == NULL || mutation_argument == NULL ||
      expected_message == NULL || pipe(descriptors) != 0) {
    return 0;
  }
  child = fork();
  if (child < 0) {
    (void)close(descriptors[0]);
    (void)close(descriptors[1]);
    return 0;
  }
  if (child == 0) {
    (void)close(descriptors[0]);
    if (dup2(descriptors[1], STDOUT_FILENO) < 0 ||
        dup2(descriptors[1], STDERR_FILENO) < 0) {
      _exit(127);
    }
    (void)close(descriptors[1]);
    execl(executable, executable, mutation_argument, (char *)NULL);
    _exit(127);
  }
  (void)close(descriptors[1]);
  while (output_used + 1U < sizeof(output)) {
    const ssize_t read_count =
        read(descriptors[0], output + output_used,
             sizeof(output) - output_used - 1U);
    if (read_count > 0) {
      output_used += (size_t)read_count;
    } else if (read_count < 0 && errno == EINTR) {
      continue;
    } else {
      break;
    }
  }
  (void)close(descriptors[0]);
  output[output_used] = '\0';
  while (waitpid(child, &child_status, 0) < 0) {
    if (errno != EINTR) {
      return 0;
    }
  }
  return WIFEXITED(child_status) && WEXITSTATUS(child_status) == EXIT_FAILURE &&
         strstr(output, expected_message) != NULL;
}

static int run_oracle_controls(const char *executable) {
  if (!expect_mutation_failure(executable, "--mutate-video",
                               "video SHA-256 mismatch") ||
      !expect_mutation_failure(executable, "--mutate-pcm",
                               "PCM SHA-256 mismatch") ||
      !expect_mutation_failure(executable, "--mutate-input",
                               "guest marker or native crop edge mismatch")) {
    return fail_exit("an oracle mutation was not rejected at its comparison");
  }
  (void)puts("cogmaster_gg: video,PCM,Start oracle mutations rejected result=pass");
  return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
  if (argc == 3 && strcmp(argv[1], "--source") == 0) {
    const int source_status = run_consumer(GG_MUTATION_NONE);
    if (source_status != EXIT_SUCCESS) {
      return source_status;
    }
    const int input_status = run_input_controls();
    return input_status == EXIT_SUCCESS ? run_eeprom_contract(argv[2])
                                       : input_status;
  }
  if (argc == 1) {
    const int source_status = run_consumer(GG_MUTATION_NONE);
    return source_status == EXIT_SUCCESS ? run_input_controls()
                                         : source_status;
  }
  if (argc == 2 && strcmp(argv[1], "--oracle-controls") == 0) {
    return run_oracle_controls(argv[0]);
  }
  if (argc == 2 && strcmp(argv[1], "--mutate-video") == 0) {
    return run_consumer(GG_MUTATION_VIDEO);
  }
  if (argc == 2 && strcmp(argv[1], "--mutate-pcm") == 0) {
    return run_consumer(GG_MUTATION_PCM);
  }
  if (argc == 2 && strcmp(argv[1], "--mutate-input") == 0) {
    return run_consumer(GG_MUTATION_INPUT);
  }
  (void)fprintf(stderr, "cogmaster_gg: unexpected arguments\n");
  return EXIT_FAILURE;
}
