#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <inttypes.h>
#include <limits.h>
#include <sys/stat.h>
#include <unistd.h>

#include <libfuturo/libfuturo.h>

#include "gabbaboy_fixture.h"
#include "gabbaboy_oracle.h"
#include "gabbaboy_mbc5_fixture.h"
#include "gabbaboy_mbc5_oracle.h"
#include "gabbaboy_cgb_mbc1_fixture.h"
#include "gabbaboy_cgb_mbc1_oracle.h"
#include "gabbaboy_cgb_mbc5_fixture.h"
#include "gabbaboy_cgb_mbc5_oracle.h"
#include "nesturbator_save_fixture.h"

#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef LIBFUTURO_GABBABOY_SOURCE_REVISION
#define LIBFUTURO_GABBABOY_SOURCE_REVISION "unverified"
#endif

#define VIDEO_STRIDE 167U
#define VIDEO_CAPACITY ((size_t)VIDEO_STRIDE * LF_GABBABOY_EXPECTED_FRAME_HEIGHT)
#define VIDEO_REQUIRED_EXTENT \
  ((size_t)VIDEO_STRIDE * (LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U) + \
   LF_GABBABOY_EXPECTED_FRAME_WIDTH)
#define VIDEO_STORAGE_BYTES (VIDEO_CAPACITY + 7U)
#define AUDIO_STORAGE_SAMPLES 1610U
#define AUDIO_CAPACITY_SAMPLES 1608U
#define VIDEO_SENTINEL UINT8_C(0xA5)
#define AUDIO_SENTINEL INT16_C(0x5A5A)
#define SAVE_PROFILE_CAPACITY 32U
#define SAVE_CONFIGURATION_CAPACITY 32U
#define SAVE_MEDIA_CAPACITY 48U
#define GABBABOY_BATTERY_EXTENT LF_GABBABOY_EXPECTED_BATTERY_EXTENT
#define GABBABOY_BATTERY_ID LF_GABBABOY_EXPECTED_BATTERY_ID
#define SAVE_DIGEST_BYTES 32U
#define SAVE_ENVELOPE_HEADER_BYTES \
  (8U + 4U + 4U + 8U + 8U + SAVE_DIGEST_BYTES + SAVE_DIGEST_BYTES + \
   SAVE_PROFILE_CAPACITY + SAVE_CONFIGURATION_CAPACITY + SAVE_MEDIA_CAPACITY)
#define SAVE_ENVELOPE_MAX_BYTES \
  ((size_t)SAVE_ENVELOPE_HEADER_BYTES + GABBABOY_BATTERY_EXTENT)
#define SNAPSHOT_SAVE_EXPECTED_BYTES ((size_t)197880U)
#define SNAPSHOT_SAVE_MAX_BYTES ((size_t)(1024U * 1024U))
#define SAVE_HOST_PROFILE "gabbaboy-dmg-v1"
#define SAVE_HOST_CONFIGURATION "gabbaboy-dmg-default"
#define SAVE_HOST_MEDIA_ID "gabbaboy-dmg-mbc1-battery-v1"

static const uint8_t k_save_envelope_magic[8] = {
    (uint8_t)'L', (uint8_t)'F', (uint8_t)'G', (uint8_t)'B',
    (uint8_t)'S', (uint8_t)'A', (uint8_t)'V', 0U};

typedef struct save_envelope_header {
  uint8_t magic[8];
  uint32_t version;
  uint32_t header_bytes;
  uint64_t extent_bytes;
  uint64_t guest_generation;
  uint8_t content_digest[SAVE_DIGEST_BYTES];
  uint8_t payload_digest[SAVE_DIGEST_BYTES];
  char profile_id[SAVE_PROFILE_CAPACITY];
  char configuration_id[SAVE_CONFIGURATION_CAPACITY];
  char media_id[SAVE_MEDIA_CAPACITY];
} save_envelope_header;

typedef struct save_acknowledgment {
  uint8_t envelope_digest[SAVE_DIGEST_BYTES];
  uint64_t host_revision;
  uint64_t guest_generation;
  int committed;
} save_acknowledgment;

typedef enum save_stage_result {
  SAVE_STAGE_FAILED = 0,
  SAVE_STAGE_COMMITTED = 1,
  SAVE_STAGE_INJECTED_PREFIX_FAILURE = 2
} save_stage_result;

typedef size_t (*save_fixture_builder)(uint8_t *destination, size_t capacity);
typedef int (*save_media_matcher)(const uint8_t *bytes, size_t extent_bytes,
                                  uint8_t progress);

typedef struct save_route {
  const char *profile_id;
  const char *configuration_id;
  const char *media_id;
  size_t media_extent;
  size_t rom_extent;
  save_fixture_builder build_fixture;
  save_media_matcher media_matches;
  int is_mbc5;
  int is_cgb;
} save_route;

static size_t save_build_mbc1_fixture(uint8_t *destination, size_t capacity) {
  return lf_build_gabbaboy_battery_fixture(destination, capacity);
}

static size_t save_build_mbc5_fixture(uint8_t *destination, size_t capacity) {
  return lf_build_gabbaboy_mbc5_fixture(destination, capacity);
}

static size_t save_build_cgb_mbc5_fixture(uint8_t *destination,
                                          size_t capacity) {
  return lf_build_gabbaboy_cgb_mbc5_fixture(destination, capacity);
}

static size_t save_build_cgb_mbc1_fixture(uint8_t *destination,
                                          size_t capacity) {
  return lf_build_gabbaboy_cgb_mbc1_fixture(destination, capacity);
}

static const save_route k_save_route_mbc1 = {
    SAVE_HOST_PROFILE,
    SAVE_HOST_CONFIGURATION,
    SAVE_HOST_MEDIA_ID,
    LF_GABBABOY_EXPECTED_BATTERY_EXTENT,
    LF_GABBABOY_FIXTURE_ROM_BYTES,
    save_build_mbc1_fixture,
    lf_gabbaboy_battery_matches,
    0,
    0};

static const save_route k_save_route_mbc5 = {
    SAVE_HOST_PROFILE,
    SAVE_HOST_CONFIGURATION,
    LF_GABBABOY_MBC5_MEDIA_ID,
    LF_GABBABOY_MBC5_MEDIA_EXTENT,
    LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES,
    save_build_mbc5_fixture,
    lf_gabbaboy_mbc5_media_matches,
    1,
    0};

static const save_route k_save_route_cgb_mbc5 = {
    "gabbaboy-cgb-v1",
    "gabbaboy-cgb-default",
    LF_GABBABOY_CGB_MBC5_MEDIA_ID,
    LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT,
    LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES,
    save_build_cgb_mbc5_fixture,
    lf_gabbaboy_cgb_mbc5_media_matches,
    1,
    1};

static const save_route k_save_route_cgb_mbc1 = {
    "gabbaboy-cgb-v1",
    "gabbaboy-cgb-default",
    LF_GABBABOY_CGB_MBC1_MEDIA_ID,
    LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT,
    LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES,
    save_build_cgb_mbc1_fixture,
    lf_gabbaboy_cgb_mbc1_media_matches,
    0,
    1};

static int fail(const char *message) {
  (void)fprintf(stderr, "gabbaboy_source_session: %s\n", message);
  return EXIT_FAILURE;
}

static int profile_matches(const lf_profile *profile) {
  return profile->profile_id != NULL &&
         strcmp(profile->profile_id, "gabbaboy-dmg-v1") == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "gabbaboy") == 0 &&
         profile->build_id != NULL && strncmp(profile->build_id, "sha256:", 7U) == 0 &&
         strlen(profile->build_id) == 71U &&
         profile->api_revision == 1U && profile->behavior_revision == 4U &&
         profile->input_mask == UINT32_C(0xFF) &&
         profile->max_work_units == 1U &&
         profile->max_guest_units == UINT32_MAX &&
         profile->atomic_quantum_units == 1U &&
         profile->max_overshoot_units == 0U &&
         profile->time_unit == LF_TIME_FRAME &&
         profile->input_sampling == LF_INPUT_AT_ADVANCE_START &&
         profile->video_format == LF_VIDEO_INDEX8 &&
         profile->video_width == LF_GABBABOY_EXPECTED_FRAME_WIDTH &&
         profile->video_height == LF_GABBABOY_EXPECTED_FRAME_HEIGHT &&
         profile->video_bytes_per_pixel == 1U &&
         profile->min_video_stride_bytes == LF_GABBABOY_EXPECTED_FRAME_WIDTH &&
         profile->audio_encoding == LF_AUDIO_S16_NATIVE &&
         profile->audio_layout == LF_AUDIO_INTERLEAVED &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U &&
         profile->audio_channels == 2U &&
         profile->max_audio_samples_per_call == AUDIO_CAPACITY_SAMPLES &&
         profile->max_content_bytes == LF_GABBABOY_FIXTURE_ROM_BYTES &&
         profile->media_extent_bytes == 0U &&
         profile->frame_rate_numerator == 262144U &&
         profile->frame_rate_denominator == 4389U &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id,
                "gabbaboy-dmg-default") == 0;
}

static int capabilities_match(const char *profile_id,
                              const char *configuration_id,
                              int media_copy_supported) {
  static const lf_capability supported[] = {
      LF_CAP_LOGICAL_INPUT,
      LF_CAP_BOUNDED_EXECUTION,
      LF_CAP_SOFTWARE_VIDEO,
      LF_CAP_AUDIO,
  };
  static const lf_capability unsupported[] = {
      LF_CAP_HARDWARE_VIDEO,
      LF_CAP_CONCURRENT_USE,
  };
  uint32_t value = 0U;
  for (size_t index = 0U; index < sizeof(supported) / sizeof(supported[0]);
       ++index) {
    value = 0U;
    if (lf_get_capability(profile_id, configuration_id, supported[index], &value) !=
            LF_OK ||
        value != 1U) {
      return 0;
    }
  }
  for (size_t index = 0U;
       index < sizeof(unsupported) / sizeof(unsupported[0]); ++index) {
    value = 1U;
    if (lf_get_capability(profile_id, configuration_id, unsupported[index],
                          &value) != LF_UNSUPPORTED ||
        value != 0U) {
      return 0;
    }
  }
  value = 1U;
  const int snapshot_supported =
      strcmp(profile_id, "gabbaboy-dmg-v1") == 0;
  const lf_status snapshot_status = lf_get_capability(
      profile_id, configuration_id, LF_CAP_SNAPSHOT, &value);
  if (snapshot_status !=
          (snapshot_supported != 0 ? LF_OK : LF_UNSUPPORTED) ||
      value != (snapshot_supported != 0 ? 1U : 0U)) {
    return 0;
  }
  value = media_copy_supported != 0 ? 0U : 1U;
  const lf_status media_status = lf_get_capability(
      profile_id, configuration_id, LF_CAP_IN_MEMORY_MEDIA_COPY, &value);
  if (media_status != (media_copy_supported != 0 ? LF_OK : LF_UNSUPPORTED) ||
      value != (media_copy_supported != 0 ? 1U : 0U)) {
    return 0;
  }
  value = 1U;
  return lf_get_capability(profile_id, "unknown-configuration",
                           LF_CAP_AUDIO, &value) == LF_UNSUPPORTED &&
         value == 0U;
}

#define CGB_VIDEO_STRIDE 487U
#define CGB_VIDEO_CAPACITY ((size_t)CGB_VIDEO_STRIDE * 144U)
#define CGB_VIDEO_STORAGE_BYTES (CGB_VIDEO_CAPACITY + 9U)
#define CGB_VIDEO_REQUIRED_EXTENT ((size_t)CGB_VIDEO_STRIDE * 143U + 480U)
#define CGB_AUDIO_STORAGE_SAMPLES 1610U
#define CGB_MBC5_VIDEO_STRIDE 480U
#define CGB_MBC5_VIDEO_CAPACITY \
  ((size_t)CGB_MBC5_VIDEO_STRIDE * LF_GABBABOY_EXPECTED_FRAME_HEIGHT)
#define CGB_MBC5_VIDEO_REQUIRED_EXTENT \
  ((size_t)CGB_MBC5_VIDEO_STRIDE * \
       (LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U) + \
   LF_GABBABOY_EXPECTED_FRAME_WIDTH * 3U)
#define CGB_MBC5_VIDEO_STORAGE_BYTES (CGB_MBC5_VIDEO_CAPACITY + 9U)
#define CGB_MBC5_AUDIO_STORAGE_SAMPLES 1610U

static void repair_header_checksum(uint8_t *rom);

static int cgb_profile_matches(const lf_profile *profile) {
  return profile->profile_id != NULL &&
         strcmp(profile->profile_id, "gabbaboy-cgb-v1") == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "gabbaboy") == 0 &&
         profile->build_id != NULL && strncmp(profile->build_id, "sha256:", 7U) == 0 &&
         strlen(profile->build_id) == 71U &&
         profile->api_revision == 1U && profile->behavior_revision == 3U &&
         profile->input_mask == UINT32_C(0xFF) &&
         profile->max_work_units == 1U &&
         profile->max_guest_units == UINT32_MAX &&
         profile->atomic_quantum_units == 1U &&
         profile->max_overshoot_units == 0U &&
         profile->time_unit == LF_TIME_FRAME &&
         profile->input_sampling == LF_INPUT_AT_ADVANCE_START &&
         profile->video_format == LF_VIDEO_RGB24 &&
         profile->video_width == LF_GABBABOY_EXPECTED_FRAME_WIDTH &&
         profile->video_height == LF_GABBABOY_EXPECTED_FRAME_HEIGHT &&
         profile->video_bytes_per_pixel == 3U &&
         profile->min_video_stride_bytes == 480U &&
         profile->audio_encoding == LF_AUDIO_S16_NATIVE &&
         profile->audio_layout == LF_AUDIO_INTERLEAVED &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U &&
         profile->audio_channels == 2U &&
         profile->max_audio_samples_per_call == AUDIO_CAPACITY_SAMPLES &&
         profile->max_content_bytes == LF_GABBABOY_FIXTURE_ROM_BYTES &&
         profile->media_extent_bytes == 0U &&
         profile->frame_rate_numerator == 262144U &&
         profile->frame_rate_denominator == 4389U &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id,
                "gabbaboy-cgb-default") == 0;
}

static int verify_cgb_session(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[CGB_VIDEO_STORAGE_BYTES];
  int16_t audio[CGB_AUDIO_STORAGE_SAMPLES];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  const size_t rom_size = lf_build_gabbaboy_cgb_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom) ||
      lf_get_profile("gabbaboy-cgb-v1", NULL, &profile) != LF_OK ||
      !cgb_profile_matches(&profile) ||
      !capabilities_match("gabbaboy-cgb-v1", NULL, 1)) {
    return fail("CGB profile metadata or capabilities differed from the selected contract");
  }
  const char *const build_id = profile.build_id;
  if (lf_create("gabbaboy-cgb-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    return fail("could not create the selected public CGB profile");
  }
  const lf_load_request load_request = {
      .struct_size = sizeof(load_request),
      .content_data = rom,
      .content_size_bytes = rom_size,
  };
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  if (lf_load(instance, &load_request, &load_result) != LF_OK ||
      load_result.loaded != 1U || load_result.content_size_bytes != rom_size ||
      load_result.effective_configuration_id == NULL ||
      strcmp(load_result.effective_configuration_id,
             "gabbaboy-cgb-default") != 0) {
    (void)lf_destroy(&instance);
    return fail("generated CGB ROM did not load with its declared configuration");
  }
  const lf_input input = {.struct_size = sizeof(input), .buttons = 1U};
  if (lf_set_input(instance, &input) != LF_OK) {
    (void)lf_destroy(&instance);
    return fail("public CGB logical input was rejected");
  }
  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t index = 0U; index < CGB_AUDIO_STORAGE_SAMPLES; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = CGB_VIDEO_CAPACITY,
      .video_stride_bytes = CGB_VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status advance_status = lf_advance(instance, &request, &result);
  if (advance_status != LF_OK ||
      result.requested_units != 1U || result.actual_units != 1U ||
      result.overshoot_units != 0U ||
      result.stop_reason != LF_STOP_BUDGET_REACHED ||
      result.cumulative_units != 1U || result.time_unit != LF_TIME_FRAME ||
      result.video_valid != 1U || result.audio_valid != 1U ||
      result.video_format != LF_VIDEO_RGB24 ||
      result.sampled_buttons != 1U ||
      result.audio_encoding != LF_AUDIO_S16_NATIVE ||
      result.audio_layout != LF_AUDIO_INTERLEAVED ||
      result.video_width != LF_GABBABOY_EXPECTED_FRAME_WIDTH ||
      result.video_height != LF_GABBABOY_EXPECTED_FRAME_HEIGHT ||
      result.audio_rate_numerator != 48000U ||
      result.audio_rate_denominator != 1U || result.audio_channels != 2U ||
      result.video_stride_bytes != CGB_VIDEO_STRIDE ||
      result.video_extent_bytes !=
          ((size_t)CGB_VIDEO_STRIDE * 143U + 480U) ||
      result.audio_produced_samples !=
          LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U ||
      !lf_gabbaboy_cgb_frame_matches_rgb24(video, CGB_VIDEO_STRIDE, 1)) {
    (void)fprintf(stderr,
                  "cgb-session-detail: status=%d actual=%u cumulative=%llu stop=%d format=%d sampled=%u extent=%zu samples=%zu pixels=%d first=%u,%u,%u\n",
                  (int)advance_status, (unsigned)result.actual_units,
                  (unsigned long long)result.cumulative_units,
                  (int)result.stop_reason, (int)result.video_format,
                  (unsigned)result.sampled_buttons, result.video_extent_bytes,
                  result.audio_produced_samples,
                  lf_gabbaboy_cgb_frame_matches_rgb24(video, CGB_VIDEO_STRIDE, 1),
                  (unsigned)video[0], (unsigned)video[1], (unsigned)video[2]);
    (void)lf_destroy(&instance);
    return fail("CGB public frame, RGB24 oracle, input, audio or bounds differed");
  }
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = 480U; column < CGB_VIDEO_STRIDE; ++column) {
      if (video[row * (size_t)CGB_VIDEO_STRIDE + column] != VIDEO_SENTINEL) {
        (void)lf_destroy(&instance);
        return fail("RGB24 row padding was overwritten");
      }
    }
  }
  for (size_t sample = 0U; sample < result.audio_produced_samples; ++sample) {
    if (audio[sample] != 0) {
      (void)lf_destroy(&instance);
      return fail("silent CGB fixture produced unexpected stereo PCM");
    }
  }
  for (size_t sample = result.audio_produced_samples;
       sample < CGB_AUDIO_STORAGE_SAMPLES; ++sample) {
    if (audio[sample] != AUDIO_SENTINEL) {
      (void)lf_destroy(&instance);
      return fail("CGB advance wrote beyond its reported audio extent");
    }
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail("public CGB instance was not destroyed");
  }
  (void)printf(
      "gabbaboy_cgb_source_session: source=%s profile=gabbaboy-cgb-v1 "
      "configuration=gabbaboy-cgb-default interval=140448 "
      "fixture=sha256:ed9bb56b9b761a48de26f7bd52d53401de28f35d3bcb894d6168ce919857c4ac "
      "video=rgb24 input=A audio=stereo-s16 result=pass\n",
      LIBFUTURO_GABBABOY_SOURCE_REVISION);
  (void)printf("gabbaboy_cgb_build_id: %s\n", build_id);
  return EXIT_SUCCESS;
}

static int open_cgb_session(const uint8_t *rom, size_t rom_size,
                            lf_instance **out_instance) {
  lf_instance *instance = NULL;
  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = rom_size,
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  if (out_instance == NULL || rom == NULL || rom_size == 0U) {
    return 0;
  }
  *out_instance = NULL;
  if (lf_create("gabbaboy-cgb-v1", NULL, &instance) != LF_OK ||
      instance == NULL || lf_load(instance, &request, &result) != LF_OK ||
      result.loaded != 1U || result.content_size_bytes != rom_size ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id,
             "gabbaboy-cgb-default") != 0) {
    (void)lf_destroy(&instance);
    return 0;
  }
  *out_instance = instance;
  return 1;
}

static int verify_cgb_stop_compat(void) {
  static const uint8_t stop_after_vblank_program[] = {
      0x3EU, 0x91U,             /* LCD on */
      0xE0U, 0x40U,
      0xF0U, 0x44U,             /* wait for the first VBlank */
      0xFEU, 0x90U,
      0x20U, 0xFAU,
      0xF0U, 0x44U,             /* leave that VBlank */
      0xFEU, 0x90U,
      0x28U, 0xFAU,
      0xF0U, 0x44U,             /* wait for the next VBlank */
      0xFEU, 0x90U,
      0x20U, 0xFAU,
      0x10U, 0x00U,             /* STOP just after the new VBlank */
      0x18U, 0xFEU,
  };
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[CGB_VIDEO_STORAGE_BYTES];
  int16_t audio[CGB_AUDIO_STORAGE_SAMPLES];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_capacity_bytes = CGB_VIDEO_CAPACITY,
      .video_stride_bytes = CGB_VIDEO_STRIDE,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  const size_t rom_size = lf_build_gabbaboy_cgb_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom) ||
      sizeof(stop_after_vblank_program) > rom_size - 0x0150U ||
      lf_get_profile("gabbaboy-cgb-v1", NULL, &profile) != LF_OK ||
      !cgb_profile_matches(&profile)) {
    return fail("CGB STOP compatibility fixture or profile revision differed");
  }
  memcpy(rom + 0x0150U, stop_after_vblank_program,
         sizeof(stop_after_vblank_program));
  if (!open_cgb_session(rom, rom_size, &instance)) {
    return fail("CGB STOP compatibility fixture did not load");
  }
  request.video_data = video;
  request.audio_data = audio;
  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t sample = 0U; sample < CGB_AUDIO_STORAGE_SAMPLES; ++sample) {
    audio[sample] = AUDIO_SENTINEL;
  }
  if (lf_advance(instance, &request, &result) != LF_OK ||
      result.actual_units != 1U || result.cumulative_units != 1U ||
      result.video_valid != 1U || result.audio_valid != 1U) {
    (void)lf_destroy(&instance);
    return fail("CGB STOP compatibility fixture did not publish its first frame");
  }
  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t sample = 0U; sample < CGB_AUDIO_STORAGE_SAMPLES; ++sample) {
    audio[sample] = AUDIO_SENTINEL;
  }
  result = (lf_run_result){.struct_size = sizeof(result)};
  if (lf_advance(instance, &request, &result) != LF_OK ||
      result.requested_units != 1U || result.actual_units != 0U ||
      result.cumulative_units != 1U ||
      result.stop_reason != LF_STOP_CORE_HALTED || result.video_valid != 0U ||
      result.audio_valid != 0U || result.video_extent_bytes != 0U ||
      result.audio_produced_samples != 0U) {
    (void)lf_destroy(&instance);
    return fail("CGB STOP after a new VBlank changed its previous zero-work result");
  }
  for (size_t index = 0U; index < sizeof(video); ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      (void)lf_destroy(&instance);
      return fail("CGB STOP after a new VBlank changed the video sentinel");
    }
  }
  for (size_t sample = 0U; sample < CGB_AUDIO_STORAGE_SAMPLES; ++sample) {
    if (audio[sample] != AUDIO_SENTINEL) {
      (void)lf_destroy(&instance);
      return fail("CGB STOP after a new VBlank changed the audio sentinel");
    }
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail("CGB STOP compatibility instance was not destroyed");
  }
  (void)puts("gabbaboy_cgb_source_stop_compat: behavior=3 vblank-before-stop=zero-work buffers=unchanged result=pass");
  return EXIT_SUCCESS;
}

static int cgb_advance_pair(lf_instance *left, lf_instance *right,
                            uint64_t expected_cumulative, int compat_mode,
                            int a_pressed) {
  uint8_t video[2][CGB_VIDEO_STORAGE_BYTES];
  int16_t audio[2][CGB_AUDIO_STORAGE_SAMPLES];
  lf_run_result result[2] = {{.struct_size = sizeof(result[0])},
                             {.struct_size = sizeof(result[1])}};
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_capacity_bytes = CGB_VIDEO_CAPACITY,
      .video_stride_bytes = CGB_VIDEO_STRIDE,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  const lf_input input = {.struct_size = sizeof(input), .buttons = 0U};
  if (left == NULL || right == NULL || lf_set_input(left, &input) != LF_OK ||
      lf_set_input(right, &input) != LF_OK) {
    return 0;
  }
  for (size_t session = 0U; session < 2U; ++session) {
    memset(video[session], VIDEO_SENTINEL, sizeof(video[session]));
    for (size_t sample = 0U; sample < CGB_AUDIO_STORAGE_SAMPLES; ++sample) {
      audio[session][sample] = AUDIO_SENTINEL;
    }
  }
  lf_run_request requests[2] = {request, request};
  requests[0].video_data = video[0];
  requests[0].audio_data = audio[0];
  requests[1].video_data = video[1];
  requests[1].audio_data = audio[1];
  const lf_status left_status = lf_advance(left, &requests[0], &result[0]);
  const lf_status right_status = lf_advance(right, &requests[1], &result[1]);
  if (left_status != LF_OK || right_status != LF_OK ||
      result[0].actual_units != 1U || result[1].actual_units != 1U ||
      result[0].cumulative_units != expected_cumulative ||
      result[1].cumulative_units != expected_cumulative ||
      result[0].video_valid != 1U || result[1].video_valid != 1U ||
      result[0].audio_valid != 1U || result[1].audio_valid != 1U ||
      result[0].video_format != LF_VIDEO_RGB24 ||
      result[1].video_format != LF_VIDEO_RGB24 ||
      result[0].video_extent_bytes != CGB_VIDEO_REQUIRED_EXTENT ||
      result[1].video_extent_bytes != CGB_VIDEO_REQUIRED_EXTENT ||
      result[0].audio_produced_samples != result[1].audio_produced_samples ||
      result[0].audio_produced_samples > AUDIO_CAPACITY_SAMPLES ||
      result[0].audio_produced_samples % 2U != 0U ||
      memcmp(video[0], video[1], sizeof(video[0])) != 0 ||
      memcmp(audio[0], audio[1], sizeof(audio[0])) != 0) {
    return 0;
  }
  const int image_matches =
      compat_mode != 0
          ? lf_gabbaboy_cgb_compat_frame_matches_rgb24(video[0],
                                                       CGB_VIDEO_STRIDE)
          : lf_gabbaboy_cgb_frame_matches_rgb24(video[0], CGB_VIDEO_STRIDE,
                                                a_pressed);
  if (!image_matches) {
    return 0;
  }
  if (compat_mode != 0) {
    if (audio[0][14] != LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7 ||
        audio[0][15] != 0) {
      return 0;
    }
  } else {
    for (size_t sample = 0U; sample < result[0].audio_produced_samples;
         ++sample) {
      if (audio[0][sample] != 0) {
        return 0;
      }
    }
  }
  for (size_t session = 0U; session < 2U; ++session) {
    for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
      for (size_t column = 480U; column < CGB_VIDEO_STRIDE; ++column) {
        if (video[session][row * (size_t)CGB_VIDEO_STRIDE + column] !=
            VIDEO_SENTINEL) {
          return 0;
        }
      }
    }
    for (size_t sample = result[session].audio_produced_samples;
         sample < CGB_AUDIO_STORAGE_SAMPLES; ++sample) {
      if (audio[session][sample] != AUDIO_SENTINEL) {
        return 0;
      }
    }
  }
  return 1;
}

static int cgb_failed_load_preserves_state(lf_instance *instance,
                                           const lf_load_request *request,
                                           lf_status expected_status) {
  lf_load_result result = {.struct_size = sizeof(result)};
  const lf_status status = lf_load(instance, request, &result);
  return status == expected_status && result.loaded == 1U &&
         result.content_size_bytes == LF_GABBABOY_FIXTURE_ROM_BYTES &&
         result.effective_configuration_id != NULL &&
         strcmp(result.effective_configuration_id,
                "gabbaboy-cgb-default") == 0;
}

static int verify_cgb_refusals(void) {
  uint8_t native_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t compat_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t variant[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t oversized[LF_GABBABOY_FIXTURE_ROM_BYTES + 1U];
  uint8_t media[16];
  uint8_t snapshot[16];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_instance *compat_target = NULL;
  lf_instance *compat_control = NULL;
  int okay = lf_build_gabbaboy_cgb_fixture(native_rom, sizeof(native_rom)) ==
                 sizeof(native_rom) &&
             lf_build_gabbaboy_cgb_compat_fixture(compat_rom,
                                                   sizeof(compat_rom)) ==
                 sizeof(compat_rom) &&
             open_cgb_session(native_rom, sizeof(native_rom), &target) &&
             open_cgb_session(native_rom, sizeof(native_rom), &control);
  if (!okay || !cgb_advance_pair(target, control, 1U, 0, 0)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return fail("could not establish native CGB and control continuations");
  }

  memset(media, 0xA5, sizeof(media));
  const uint8_t media_before[sizeof(media)] = {
      0xA5U, 0xA5U, 0xA5U, 0xA5U, 0xA5U, 0xA5U, 0xA5U, 0xA5U,
      0xA5U, 0xA5U, 0xA5U, 0xA5U, 0xA5U, 0xA5U, 0xA5U, 0xA5U};
  memset(snapshot, 0x5A, sizeof(snapshot));
  const uint8_t snapshot_before[sizeof(snapshot)] = {
      0x5AU, 0x5AU, 0x5AU, 0x5AU, 0x5AU, 0x5AU, 0x5AU, 0x5AU,
      0x5AU, 0x5AU, 0x5AU, 0x5AU, 0x5AU, 0x5AU, 0x5AU, 0x5AU};
  lf_media_info media_info = {.struct_size = sizeof(media_info)};
  size_t snapshot_size = 91U;
  const uint8_t media_payload[4] = {1U, 2U, 3U, 4U};
  okay &= lf_copy_media(target, media, sizeof(media), &media_info) ==
              LF_UNSUPPORTED &&
          memcmp(media, media_before, sizeof(media)) == 0;
  okay &= lf_import_media(target, "gabbaboy-media-v1", media_payload,
                          sizeof(media_payload)) == LF_UNSUPPORTED;
  okay &= lf_get_snapshot_size(target, &snapshot_size) == LF_UNSUPPORTED;
  okay &= lf_capture_snapshot(target, snapshot, sizeof(snapshot)) ==
              LF_UNSUPPORTED &&
          memcmp(snapshot, snapshot_before, sizeof(snapshot)) == 0;
  okay &= lf_restore_snapshot(target, media_payload,
                              sizeof(media_payload)) == LF_UNSUPPORTED;

  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = native_rom,
      .content_size_bytes = sizeof(native_rom),
  };
  request.configuration_id = "wrong-cgb-configuration";
  okay &= cgb_failed_load_preserves_state(target, &request, LF_UNSUPPORTED);
  request.configuration_id = NULL;
  memcpy(variant, native_rom, sizeof(variant));
  variant[0x0143U] = 0x84U; /* PGB mode remains unsupported. */
  repair_header_checksum(variant);
  request.content_data = variant;
  request.content_size_bytes = sizeof(variant);
  okay &= cgb_failed_load_preserves_state(target, &request, LF_UNSUPPORTED);
  memcpy(variant, native_rom, sizeof(variant));
  variant[0x0147U] = 0x09U; /* Battery-backed ROM+RAM is outside this profile. */
  variant[0x0149U] = 0x02U;
  repair_header_checksum(variant);
  request.content_data = variant;
  okay &= cgb_failed_load_preserves_state(target, &request, LF_UNSUPPORTED);
  memcpy(variant, native_rom, sizeof(variant));
  variant[0x0147U] = 0x08U; /* External RAM without battery is also excluded. */
  variant[0x0149U] = 0x02U;
  repair_header_checksum(variant);
  request.content_data = variant;
  okay &= cgb_failed_load_preserves_state(target, &request, LF_UNSUPPORTED);
  memcpy(oversized, native_rom, sizeof(native_rom));
  oversized[sizeof(native_rom)] = 0U;
  request.content_data = oversized;
  request.content_size_bytes = sizeof(oversized);
  okay &= cgb_failed_load_preserves_state(target, &request, LF_LIMIT_EXCEEDED);

  okay &= cgb_advance_pair(target, control, 2U, 0, 0);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);

  okay &= open_cgb_session(native_rom, sizeof(native_rom), &compat_target) &&
          open_cgb_session(native_rom, sizeof(native_rom), &compat_control);
  if (okay) {
    const lf_load_request compat_request = {
        .struct_size = sizeof(compat_request),
        .content_data = compat_rom,
        .content_size_bytes = sizeof(compat_rom),
    };
    lf_load_result first = {.struct_size = sizeof(first)};
    lf_load_result second = {.struct_size = sizeof(second)};
    okay &= lf_load(compat_target, &compat_request, &first) == LF_OK &&
            first.loaded == 1U &&
            lf_load(compat_control, &compat_request, &second) == LF_OK &&
            second.loaded == 1U;
    okay &= cgb_advance_pair(compat_target, compat_control, 1U, 1, 0);
  }
  (void)lf_destroy(&compat_target);
  (void)lf_destroy(&compat_control);
  if (!okay) {
    return fail("CGB header modes, refusal preservation, media/snapshot opt-outs or oracle differed");
  }
  (void)puts(
      "gabbaboy_cgb_source_refusals: modes=native,compat pgb,content,replacement,media,snapshot=pass result=pass");
  return EXIT_SUCCESS;
}

static int cgb_failed_advance_preserves_spans(
    lf_instance *instance, const lf_run_request *request,
    lf_status expected_status) {
  uint8_t video[CGB_VIDEO_STORAGE_BYTES];
  int16_t audio[CGB_AUDIO_STORAGE_SAMPLES];
  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t sample = 0U; sample < CGB_AUDIO_STORAGE_SAMPLES; ++sample) {
    audio[sample] = AUDIO_SENTINEL;
  }
  lf_run_request local = *request;
  if (local.video_data != NULL) {
    local.video_data = video;
  }
  if (local.audio_data != NULL) {
    local.audio_data = audio;
  }
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = lf_advance(instance, &local, &result);
  if (status != expected_status || result.actual_units != 0U ||
      result.cumulative_units != 0U || result.video_valid != 0U ||
      result.audio_valid != 0U || result.stop_reason != LF_STOP_REJECTED) {
    (void)fprintf(stderr,
                  "cgb-boundary-detail: status=%d expected=%d work=%u stride=%zu video-capacity=%zu audio-capacity=%zu actual=%u stop=%d\n",
                  (int)status, (int)expected_status,
                  (unsigned)local.work_units, local.video_stride_bytes,
                  local.video_capacity_bytes, local.audio_capacity_samples,
                  (unsigned)result.actual_units, (int)result.stop_reason);
    return 0;
  }
  if (local.video_data != NULL) {
    for (size_t index = 0U; index < sizeof(video); ++index) {
      if (video[index] != VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  if (local.audio_data != NULL) {
    for (size_t index = 0U; index < CGB_AUDIO_STORAGE_SAMPLES; ++index) {
      if (audio[index] != AUDIO_SENTINEL) {
        return 0;
      }
    }
  }
  return 1;
}

static int verify_cgb_boundaries(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  lf_instance *instance = NULL;
  if (lf_build_gabbaboy_cgb_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_cgb_session(rom, sizeof(rom), &instance)) {
    return fail("could not construct the CGB boundary fixture");
  }
  uint8_t video[CGB_VIDEO_STORAGE_BYTES];
  int16_t audio[CGB_AUDIO_STORAGE_SAMPLES];
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = CGB_VIDEO_CAPACITY,
      .video_stride_bytes = CGB_VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  int okay = 1;
  const lf_run_request zero_work = {
      .struct_size = sizeof(zero_work),
      .work_units = 0U,
  };
  lf_run_result zero_result = {.struct_size = sizeof(zero_result)};
  okay &= lf_advance(instance, &zero_work, &zero_result) == LF_OK &&
          zero_result.actual_units == 0U &&
          zero_result.cumulative_units == 0U &&
          zero_result.video_valid == 0U && zero_result.audio_valid == 0U;
  request.work_units = 2U;
  okay &= cgb_failed_advance_preserves_spans(instance, &request,
                                             LF_LIMIT_EXCEEDED);
  request.work_units = 1U;
  request.struct_size = 0U;
  okay &= cgb_failed_advance_preserves_spans(instance, &request,
                                             LF_INVALID_ARGUMENT);
  request.struct_size = sizeof(request);
  request.video_data = NULL;
  okay &= cgb_failed_advance_preserves_spans(instance, &request,
                                             LF_INVALID_ARGUMENT);
  request.video_data = video;
  request.audio_data = NULL;
  okay &= cgb_failed_advance_preserves_spans(instance, &request,
                                             LF_INVALID_ARGUMENT);
  request.audio_data = audio;
  request.video_stride_bytes = 479U;
  okay &= cgb_failed_advance_preserves_spans(instance, &request,
                                             LF_INVALID_ARGUMENT);
  request.video_stride_bytes = CGB_VIDEO_STRIDE;
  request.video_capacity_bytes = CGB_VIDEO_REQUIRED_EXTENT - 1U;
  okay &= cgb_failed_advance_preserves_spans(instance, &request,
                                             LF_BUFFER_TOO_SMALL);
  request.video_stride_bytes = 480U;
  request.video_capacity_bytes = (size_t)144U * 480U;
  request.audio_capacity_samples = AUDIO_CAPACITY_SAMPLES - 1U;
  okay &= cgb_failed_advance_preserves_spans(instance, &request,
                                             LF_BUFFER_TOO_SMALL);
  request.audio_capacity_samples = AUDIO_CAPACITY_SAMPLES;
  request.video_capacity_bytes = SIZE_MAX;
  request.video_stride_bytes = SIZE_MAX / 143U + 1U;
  okay &= cgb_failed_advance_preserves_spans(instance, &request,
                                             LF_LIMIT_EXCEEDED);
  request.video_stride_bytes = (SIZE_MAX - 480U) / 143U + 1U;
  okay &= cgb_failed_advance_preserves_spans(instance, &request,
                                             LF_LIMIT_EXCEEDED);

  request.video_data = video;
  request.video_capacity_bytes = (size_t)144U * 480U;
  request.video_stride_bytes = 480U;
  request.audio_data = audio;
  request.audio_capacity_samples = AUDIO_CAPACITY_SAMPLES;
  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t sample = 0U; sample < CGB_AUDIO_STORAGE_SAMPLES; ++sample) {
    audio[sample] = AUDIO_SENTINEL;
  }
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status valid_status = lf_advance(instance, &request, &result);
  const size_t audio_produced_samples = result.audio_produced_samples;
  okay &= valid_status == LF_OK && result.actual_units == 1U &&
          result.cumulative_units == 1U &&
          result.stop_reason == LF_STOP_BUDGET_REACHED &&
          result.video_valid == 1U && result.audio_valid == 1U &&
          result.video_format == LF_VIDEO_RGB24 &&
          result.video_stride_bytes == 480U &&
          result.video_extent_bytes == (size_t)144U * 480U &&
          result.audio_produced_samples ==
              LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U &&
          result.audio_produced_samples <= AUDIO_CAPACITY_SAMPLES &&
          audio_produced_samples <= CGB_AUDIO_STORAGE_SAMPLES &&
          result.audio_produced_samples % 2U == 0U &&
          lf_gabbaboy_cgb_frame_matches_rgb24(video, 480U, 0);
  if (!okay) {
    (void)fprintf(stderr,
                  "cgb-valid-boundary-detail: status=%d actual=%u cumulative=%llu stop=%d extent=%zu samples=%zu format=%d pixels=%d\n",
                  (int)valid_status, (unsigned)result.actual_units,
                  (unsigned long long)result.cumulative_units,
                  (int)result.stop_reason, result.video_extent_bytes,
                  result.audio_produced_samples, (int)result.video_format,
                  lf_gabbaboy_cgb_frame_matches_rgb24(video, 480U, 0));
  }
  if (audio_produced_samples <= CGB_AUDIO_STORAGE_SAMPLES) {
    for (size_t sample = 0U; sample < audio_produced_samples; ++sample) {
      okay &= audio[sample] == 0;
    }
    for (size_t sample = audio_produced_samples;
         sample < CGB_AUDIO_STORAGE_SAMPLES; ++sample) {
      okay &= audio[sample] == AUDIO_SENTINEL;
    }
  }
  for (size_t index = result.video_extent_bytes;
       index < CGB_VIDEO_STORAGE_BYTES; ++index) {
    okay &= video[index] == VIDEO_SENTINEL;
  }
  (void)lf_destroy(&instance);
  if (!okay) {
    return fail("CGB video/audio preflight, exact capacities, speed-switch frame or bounds differed");
  }
  (void)puts(
      "gabbaboy_cgb_source_boundaries: video-stride=479,480 audio=1607,1608 extent=minus-one,exact overflow=multiply,add speed-switch=pass result=pass");
  return EXIT_SUCCESS;
}

static int advance_and_check(lf_instance *instance, uint64_t expected_frame,
                             size_t expected_audio_frames) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_CAPACITY,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  if (lf_advance(instance, &request, &result) != LF_OK ||
      result.requested_units != 1U || result.actual_units != 1U ||
      result.overshoot_units != 0U ||
      result.stop_reason != LF_STOP_BUDGET_REACHED ||
      result.cumulative_units != expected_frame ||
      result.time_unit != LF_TIME_FRAME || result.core_ticks_valid != 0U ||
      result.cumulative_core_ticks != 0U || result.video_valid != 1U ||
      result.audio_valid != 1U || result.video_format != LF_VIDEO_INDEX8 ||
      result.sampled_buttons != 0U ||
      result.audio_encoding != LF_AUDIO_S16_NATIVE ||
      result.audio_layout != LF_AUDIO_INTERLEAVED ||
      result.video_width != LF_GABBABOY_EXPECTED_FRAME_WIDTH ||
      result.video_height != LF_GABBABOY_EXPECTED_FRAME_HEIGHT ||
      result.audio_rate_numerator != 48000U ||
      result.audio_rate_denominator != 1U || result.audio_channels != 2U ||
      result.video_stride_bytes != VIDEO_STRIDE ||
      result.video_extent_bytes != VIDEO_REQUIRED_EXTENT ||
      result.audio_produced_samples != expected_audio_frames * 2U) {
    return 0;
  }
  if (!lf_gabbaboy_frame_matches_base(video, VIDEO_STRIDE)) {
    return 0;
  }
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = LF_GABBABOY_EXPECTED_FRAME_WIDTH;
         column < VIDEO_STRIDE; ++column) {
      if (video[row * (size_t)VIDEO_STRIDE + column] != VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t frame = 0U; frame < expected_audio_frames; ++frame) {
    if (audio[frame * 2U + 1U] != 0) {
      return 0;
    }
  }
  if (expected_frame == 1U &&
      (expected_audio_frames != LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES ||
       audio[14] != LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7)) {
    return 0;
  }
  if (expected_frame == 2U &&
      expected_audio_frames != LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES) {
    return 0;
  }
  for (size_t index = result.audio_produced_samples;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = result.video_extent_bytes;
       index < VIDEO_STORAGE_BYTES; ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int open_session(const uint8_t *rom, size_t rom_size,
                        lf_instance **out_instance) {
  lf_instance *instance = NULL;
  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = rom_size,
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  if (out_instance == NULL || rom == NULL || rom_size == 0U) {
    return 0;
  }
  *out_instance = NULL;
  if (lf_create("gabbaboy-dmg-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    return 0;
  }
  if (lf_load(instance, &request, &result) != LF_OK || result.loaded != 1U) {
    (void)lf_destroy(&instance);
    return 0;
  }
  *out_instance = instance;
  return 1;
}

static int open_session_for_route(const save_route *route, const uint8_t *rom,
                                  size_t rom_size,
                                  lf_instance **out_instance) {
  if (route == NULL || out_instance == NULL || rom == NULL || rom_size == 0U) {
    return 0;
  }
  *out_instance = NULL;
  if (route->is_cgb == 0) {
    return open_session(rom, rom_size, out_instance);
  }
  lf_instance *instance = NULL;
  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = rom_size,
      .configuration_id = "gabbaboy-cgb-default",
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  if (lf_create("gabbaboy-cgb-v1", NULL, &instance) != LF_OK ||
      instance == NULL || lf_load(instance, &request, &result) != LF_OK ||
      result.loaded != 1U || result.content_size_bytes != rom_size ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id, "gabbaboy-cgb-default") != 0) {
    (void)lf_destroy(&instance);
    return 0;
  }
  *out_instance = instance;
  return 1;
}

static void reset_io(uint8_t *video, int16_t *audio) {
  memset(video, VIDEO_SENTINEL, VIDEO_STORAGE_BYTES);
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
}

static lf_status advance_with_limits(lf_instance *instance, uint32_t work_units,
                                     uint8_t *video, size_t video_capacity,
                                     size_t video_stride, int16_t *audio,
                                     size_t audio_capacity,
                                     lf_run_result *out) {
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = work_units,
      .video_data = video,
      .video_capacity_bytes = video_capacity,
      .video_stride_bytes = video_stride,
      .audio_data = audio,
      .audio_capacity_samples = audio_capacity,
  };
  *out = (lf_run_result){.struct_size = sizeof(*out)};
  return lf_advance(instance, &request, out);
}

static int advance_input_frame(lf_instance *instance, uint32_t buttons,
                               uint64_t expected_frame, uint8_t *video,
                               int16_t *audio) {
  reset_io(video, audio);
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = advance_with_limits(
      instance, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
      AUDIO_CAPACITY_SAMPLES, &result);
  if (status != LF_OK || result.actual_units != 1U ||
      result.cumulative_units != expected_frame ||
      result.stop_reason != LF_STOP_BUDGET_REACHED ||
      result.sampled_buttons != buttons || result.video_valid != 1U ||
      result.audio_valid != 1U || result.video_extent_bytes !=
          VIDEO_REQUIRED_EXTENT ||
      result.audio_produced_samples > AUDIO_CAPACITY_SAMPLES ||
      result.audio_produced_samples % 2U != 0U) {
    return 0;
  }
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = LF_GABBABOY_EXPECTED_FRAME_WIDTH;
         column < VIDEO_STRIDE; ++column) {
      if (video[row * (size_t)VIDEO_STRIDE + column] != VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t index = result.audio_produced_samples;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = result.video_extent_bytes;
       index < VIDEO_STORAGE_BYTES; ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int frame_is_blank(const uint8_t *video, size_t stride) {
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = 0U; column < LF_GABBABOY_EXPECTED_FRAME_WIDTH;
         ++column) {
      if (video[row * stride + column] != 0U) {
        return 0;
      }
    }
  }
  return 1;
}

static int verify_input_and_stop(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  if (lf_build_gabbaboy_input_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct the logical-input fixture");
  }
  for (size_t button = 0U; button < 8U; ++button) {
    lf_instance *instance = NULL;
    if (!open_session(rom, sizeof(rom), &instance)) {
      return fail("could not load an isolated logical-input session");
    }
    const uint32_t mask = UINT32_C(1) << (uint32_t)button;
    const lf_input pressed = {.struct_size = sizeof(pressed), .buttons = mask};
    if (lf_set_input(instance, &pressed) != LF_OK) {
      (void)lf_destroy(&instance);
      return fail("a logical button press was rejected");
    }
    int okay = 1;
    for (uint64_t frame = 1U; frame <= 3U; ++frame) {
      okay &= advance_input_frame(instance, mask, frame, video, audio);
    }
    okay &= lf_gabbaboy_input_frame_matches(
        video, VIDEO_STRIDE, button);
    /* Re-applying a held mask does not create another edge. */
    okay &= lf_set_input(instance, &pressed) == LF_OK;
    okay &= advance_input_frame(instance, mask, 4U, video, audio);
    okay &= lf_gabbaboy_input_frame_matches(
        video, VIDEO_STRIDE, button);
    const lf_input released = {.struct_size = sizeof(released), .buttons = 0U};
    okay &= lf_set_input(instance, &released) == LF_OK;
    for (uint64_t frame = 5U; frame <= 7U; ++frame) {
      okay &= advance_input_frame(instance, 0U, frame, video, audio);
    }
    okay &= frame_is_blank(video, VIDEO_STRIDE);
    okay &= lf_set_input(instance, &pressed) == LF_OK;
    for (uint64_t frame = 8U; frame <= 10U; ++frame) {
      okay &= advance_input_frame(instance, mask, frame, video, audio);
    }
    okay &= lf_gabbaboy_input_frame_matches(
        video, VIDEO_STRIDE, button);
    (void)lf_destroy(&instance);
    if (!okay) {
      return fail("a button press, held state, release, or re-press missed its literal visible oracle");
    }
  }

  if (lf_build_gabbaboy_input_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not rebuild simultaneous-input fixture");
  }
  lf_instance *combined = NULL;
  if (!open_session(rom, sizeof(rom), &combined)) {
    return fail("could not load simultaneous-input fixture");
  }
  const lf_input all_buttons = {.struct_size = sizeof(all_buttons),
                                .buttons = UINT32_C(0xFF)};
  int combined_ok = lf_set_input(combined, &all_buttons) == LF_OK;
  for (uint64_t frame = 1U; frame <= 3U; ++frame) {
    combined_ok &= advance_input_frame(combined, UINT32_C(0xFF), frame,
                                       video, audio);
  }
  combined_ok &= lf_gabbaboy_all_inputs_frame_matches(video, VIDEO_STRIDE);
  (void)lf_destroy(&combined);
  if (!combined_ok) {
    return fail("simultaneous eight-button input missed its literal pixel oracle");
  }

  lf_instance *first = NULL;
  lf_instance *second = NULL;
  if (!open_session(rom, sizeof(rom), &first) ||
      !open_session(rom, sizeof(rom), &second)) {
    (void)lf_destroy(&first);
    (void)lf_destroy(&second);
    return fail("could not create independent input sessions");
  }
  const lf_input a = {.struct_size = sizeof(a), .buttons = UINT32_C(1)};
  const lf_input b = {.struct_size = sizeof(b), .buttons = UINT32_C(2)};
  int independent_ok = lf_set_input(first, &a) == LF_OK &&
                       lf_set_input(second, &b) == LF_OK;
  for (uint64_t frame = 1U; frame <= 3U; ++frame) {
    independent_ok &= advance_input_frame(first, 1U, frame, video, audio);
    if (frame == 3U) {
      independent_ok &= lf_gabbaboy_input_frame_matches(
          video, VIDEO_STRIDE, 0U);
    }
    independent_ok &= advance_input_frame(second, 2U, frame, video, audio);
    if (frame == 3U) {
      independent_ok &= lf_gabbaboy_input_frame_matches(
          video, VIDEO_STRIDE, 1U);
    }
  }
  (void)lf_destroy(&first);
  (void)lf_destroy(&second);
  if (!independent_ok) {
    return fail("input state leaked between independent instances");
  }

  if (lf_build_gabbaboy_stop_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct the STOP fixture");
  }
  lf_instance *stopped = NULL;
  if (!open_session(rom, sizeof(rom), &stopped)) {
    return fail("could not load the STOP fixture");
  }
  const lf_input stop_press = {.struct_size = sizeof(stop_press),
                               .buttons = UINT32_C(1)};
  int stopped_ok = lf_set_input(stopped, &stop_press) == LF_OK;
  for (size_t step = 0U; step < 3U; ++step) {
    reset_io(video, audio);
    lf_run_result result = {.struct_size = sizeof(result)};
    lf_status status = LF_OK;
    if (step == 1U) {
      /* Zero-work requests do not admit pending edges or STOP_WAKE. */
      const lf_input zero_work_press = {
          .struct_size = sizeof(zero_work_press),
          .buttons = UINT32_C(3),
      };
      stopped_ok &= lf_set_input(stopped, &zero_work_press) == LF_OK;
      const lf_run_request zero_work = {
          .struct_size = sizeof(zero_work),
          .work_units = 0U,
          .video_data = NULL,
          .audio_data = NULL,
      };
      result.struct_size = sizeof(result);
      status = lf_advance(stopped, &zero_work, &result);
    } else {
      status = advance_with_limits(stopped, 1U, video, VIDEO_CAPACITY,
                                   VIDEO_STRIDE, audio,
                                   AUDIO_CAPACITY_SAMPLES, &result);
    }
    stopped_ok &= status == LF_OK && result.actual_units == 0U &&
                  result.cumulative_units == 0U && result.video_valid == 0U &&
                  result.audio_valid == 0U &&
                  result.stop_reason == LF_STOP_CORE_HALTED;
    if (step != 1U) {
      for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
        stopped_ok &= video[index] == VIDEO_SENTINEL;
      }
      for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
        stopped_ok &= audio[index] == AUDIO_SENTINEL;
      }
    }
    if (step == 1U) {
      const lf_input release = {.struct_size = sizeof(release), .buttons = 0U};
      stopped_ok &= lf_set_input(stopped, &release) == LF_OK;
    }
  }

  /* A short preflight must not admit a pending press or wake event. */
  const lf_input retry_press = {.struct_size = sizeof(retry_press),
                                .buttons = UINT32_C(1)};
  stopped_ok &= lf_set_input(stopped, &retry_press) == LF_OK;
  reset_io(video, audio);
  lf_run_result short_result = {.struct_size = sizeof(short_result)};
  const lf_status short_status = advance_with_limits(
      stopped, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio, 1607U,
      &short_result);
  stopped_ok &= short_status == LF_BUFFER_TOO_SMALL &&
                short_result.actual_units == 0U &&
                short_result.cumulative_units == 0U &&
                short_result.video_valid == 0U &&
                short_result.audio_valid == 0U;
  for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
    stopped_ok &= video[index] == VIDEO_SENTINEL;
  }
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    stopped_ok &= audio[index] == AUDIO_SENTINEL;
  }
  const lf_input release_again = {
      .struct_size = sizeof(release_again), .buttons = 0U};
  stopped_ok &= lf_set_input(stopped, &release_again) == LF_OK;
  reset_io(video, audio);
  lf_run_result release_result = {.struct_size = sizeof(release_result)};
  const lf_status release_status = advance_with_limits(
      stopped, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
      AUDIO_CAPACITY_SAMPLES, &release_result);
  stopped_ok &= release_status == LF_OK && release_result.actual_units == 0U &&
                release_result.cumulative_units == 0U &&
                release_result.stop_reason == LF_STOP_CORE_HALTED &&
                release_result.video_valid == 0U &&
                release_result.audio_valid == 0U;
  for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
    stopped_ok &= video[index] == VIDEO_SENTINEL;
  }
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    stopped_ok &= audio[index] == AUDIO_SENTINEL;
  }

  stopped_ok &= lf_set_input(stopped, &retry_press) == LF_OK;
  reset_io(video, audio);
  lf_run_result resumed = {.struct_size = sizeof(resumed)};
  const lf_status resumed_status = advance_with_limits(
      stopped, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
      AUDIO_CAPACITY_SAMPLES, &resumed);
  stopped_ok &= resumed_status == LF_OK && resumed.actual_units == 1U &&
                resumed.cumulative_units == 1U &&
                resumed.stop_reason == LF_STOP_BUDGET_REACHED &&
                resumed.video_valid == 1U && resumed.audio_valid == 1U &&
                lf_gabbaboy_frame_matches_after_stop(video, VIDEO_STRIDE) &&
                resumed.audio_produced_samples % 2U == 0U &&
                resumed.audio_produced_samples <= AUDIO_CAPACITY_SAMPLES;
  for (size_t index = resumed.audio_produced_samples;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    stopped_ok &= audio[index] == AUDIO_SENTINEL;
  }
  (void)lf_destroy(&stopped);
  if (!stopped_ok) {
    return fail("STOP, zero-work, preflight, release-only, wake ordering, or resumed output contract failed");
  }

  if (lf_build_gabbaboy_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct the lockup fixture");
  }
  rom[0x0150U] = 0xD3U; /* DMG illegal opcode: lockup, not resumable STOP. */
  lf_instance *locked = NULL;
  if (!open_session(rom, sizeof(rom), &locked)) {
    return fail("could not load the lockup fixture");
  }
  int lockup_ok = 1;
  for (size_t attempt = 0U; attempt < 2U; ++attempt) {
    if (attempt == 1U) {
      const lf_input press = {
          .struct_size = sizeof(press), .buttons = UINT32_C(1)};
      lockup_ok &= lf_set_input(locked, &press) == LF_OK;
    }
    reset_io(video, audio);
    lf_run_result result = {.struct_size = sizeof(result)};
    const lf_status status = advance_with_limits(
        locked, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
        AUDIO_CAPACITY_SAMPLES, &result);
    lockup_ok &= status == LF_OK && result.actual_units == 0U &&
                 result.cumulative_units == 0U &&
                 result.stop_reason == LF_STOP_CORE_HALTED &&
                 result.video_valid == 0U && result.audio_valid == 0U;
    for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
      lockup_ok &= video[index] == VIDEO_SENTINEL;
    }
    for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
      lockup_ok &= audio[index] == AUDIO_SENTINEL;
    }
  }
  (void)lf_destroy(&locked);
  if (!lockup_ok) {
    return fail("illegal-opcode lockup was not reported as a non-resumable halted result");
  }

  /* A running session that locks up later stays usable: every further advance
   * succeeds as zero work, however often the host changes input. */
  if (lf_build_gabbaboy_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct the delayed lockup fixture");
  }
  static const uint8_t delayed_lockup[] = {
      0x01U, 0x00U, 0x40U, /* LD BC,$4000: about six frames of delay */
      0x0BU, 0x78U, 0xB1U, /* DEC BC; LD A,B; OR C */
      0x20U, 0xFBU,        /* JR NZ,delay */
      0xD3U,               /* illegal opcode */
  };
  memcpy(rom + 0x0150U, delayed_lockup, sizeof(delayed_lockup));
  lf_instance *late = NULL;
  if (!open_session(rom, sizeof(rom), &late)) {
    return fail("could not load the delayed lockup fixture");
  }
  int late_ok = 1;
  uint64_t frames = 0U;
  for (uint32_t attempt = 0U; attempt < 256U; ++attempt) {
    const lf_input toggled = {
        .struct_size = sizeof(toggled), .buttons = attempt & 1U};
    late_ok &= lf_set_input(late, &toggled) == LF_OK;
    reset_io(video, audio);
    lf_run_result result = {.struct_size = sizeof(result)};
    late_ok &= advance_with_limits(late, 1U, video, VIDEO_CAPACITY,
                                   VIDEO_STRIDE, audio, AUDIO_CAPACITY_SAMPLES,
                                   &result) == LF_OK;
    if (result.actual_units == 1U) {
      late_ok &= result.cumulative_units == ++frames;
    } else {
      late_ok &= result.actual_units == 0U && frames != 0U &&
                 result.cumulative_units == frames &&
                 result.stop_reason == LF_STOP_CORE_HALTED &&
                 result.sampled_buttons == 0U && result.video_valid == 0U &&
                 result.audio_valid == 0U && result.video_extent_bytes == 0U &&
                 result.audio_produced_samples == 0U;
    }
  }
  (void)lf_destroy(&late);
  if (!late_ok || frames == 0U || frames > 32U) {
    return fail("a later CPU lockup did not leave the session halted and usable");
  }

  (void)puts(
      "gabbaboy_source_input_stop: buttons=8 held=release=resume=stop,lockup=pass result=pass");
  return EXIT_SUCCESS;
}

static void repair_header_checksum(uint8_t *rom) {
  uint8_t checksum = 0U;
  for (size_t index = 0x0134U; index <= 0x014CU; ++index) {
    checksum = (uint8_t)(checksum - rom[index] - 1U);
  }
  rom[0x014DU] = checksum;
}

static int failed_load_preserves_state(lf_instance *instance,
                                       const lf_load_request *request,
                                       lf_status expected_status,
                                       uint32_t expected_loaded,
                                       const char *case_name) {
  lf_load_result result = {.struct_size = sizeof(result)};
  const lf_status status = lf_load(instance, request, &result);
  if (status != expected_status || result.loaded != expected_loaded ||
      (expected_loaded != 0U &&
       (result.content_size_bytes != LF_GABBABOY_FIXTURE_ROM_BYTES ||
        result.effective_configuration_id == NULL ||
        strcmp(result.effective_configuration_id,
               "gabbaboy-dmg-default") != 0)) ||
      (expected_loaded == 0U &&
       (result.content_size_bytes != 0U ||
        result.effective_configuration_id != NULL))) {
    (void)fprintf(stderr,
                  "gabbaboy_refusals: case=%s status=%d expected=%d loaded=%u expected_loaded=%u\n",
                  case_name, (int)status, (int)expected_status,
                  (unsigned)result.loaded, (unsigned)expected_loaded);
    return 0;
  }
  return 1;
}

static int verify_refusals(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t variant[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t media[16];
  uint8_t snapshot[16];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  const size_t rom_size = lf_build_gabbaboy_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom) || !open_session(rom, rom_size, &target) ||
      !open_session(rom, rom_size, &control)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return fail("could not prepare loaded and control sessions");
  }
  if (!advance_and_check(target, 1U,
                         LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES) ||
      !advance_and_check(control, 1U,
                         LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return fail("could not establish matching live continuations");
  }

  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = rom_size,
  };
  int okay = 1;
  request.configuration_id = "not-a-profile-configuration";
  okay &= failed_load_preserves_state(target, &request, LF_UNSUPPORTED, 1U,
                                      "configuration");
  request.configuration_id = NULL;

  lf_load_request malformed = request;
  malformed.struct_size = 0U;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U,
                                      "request-size");
  malformed = request;
  malformed.content_data = NULL;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U,
                                      "null-content");
  malformed = request;
  malformed.content_size_bytes = 0U;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U, "empty");
  malformed = request;
  malformed.content_size_bytes = 1U;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U, "truncated");
  malformed = request;
  malformed.content_size_bytes = LF_GABBABOY_FIXTURE_ROM_BYTES + 1U;
  okay &= failed_load_preserves_state(target, &malformed, LF_LIMIT_EXCEEDED,
                                      1U, "oversized");

  memcpy(variant, rom, sizeof(variant));
  variant[0x014DU] ^= UINT8_C(1);
  malformed = request;
  malformed.content_data = variant;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U,
                                      "bad-checksum");

  memcpy(variant, rom, sizeof(variant));
  variant[0x0147U] = 0x01U; /* MBC1 mapper, outside the selected ROM-only route. */
  repair_header_checksum(variant);
  malformed = request;
  malformed.content_data = variant;
  okay &= failed_load_preserves_state(target, &malformed, LF_UNSUPPORTED,
                                      1U, "mapper");

  memcpy(variant, rom, sizeof(variant));
  variant[0x0147U] = 0x08U; /* ROM+RAM cartridge type. */
  variant[0x0149U] = 0x02U;
  repair_header_checksum(variant);
  malformed = request;
  malformed.content_data = variant;
  okay &= failed_load_preserves_state(target, &malformed, LF_UNSUPPORTED,
                                      1U, "external-ram");

  memcpy(variant, rom, sizeof(variant));
  variant[0x0143U] = 0x80U; /* CGB-capable header. */
  repair_header_checksum(variant);
  malformed = request;
  malformed.content_data = variant;
  okay &= failed_load_preserves_state(target, &malformed, LF_UNSUPPORTED,
                                      1U, "cgb-header");

  memset(media, UINT8_C(0xA5), sizeof(media));
  lf_media_info media_info = {.struct_size = sizeof(media_info)};
  okay &= lf_copy_media(target, media, sizeof(media), &media_info) ==
          LF_UNSUPPORTED;
  const uint8_t save_bytes[4] = {0U, 1U, 2U, 3U};
  okay &= lf_import_media(target, "gabbaboy-save", save_bytes,
                          sizeof(save_bytes)) == LF_UNSUPPORTED;
  size_t snapshot_size = 0U;
  okay &= lf_get_snapshot_size(target, &snapshot_size) == LF_UNSUPPORTED;
  memset(snapshot, UINT8_C(0x5A), sizeof(snapshot));
  okay &= lf_capture_snapshot(target, snapshot, sizeof(snapshot)) ==
          LF_UNSUPPORTED;
  okay &= lf_restore_snapshot(target, snapshot, sizeof(snapshot)) ==
          LF_UNSUPPORTED;
  for (size_t index = 0U; index < sizeof(media); ++index) {
    okay &= media[index] == UINT8_C(0xA5);
  }
  for (size_t index = 0U; index < sizeof(snapshot); ++index) {
    okay &= snapshot[index] == UINT8_C(0x5A);
  }

  /* Each rejected replacement must leave the exact next frame intact. */
  okay &= advance_and_check(target, 2U,
                            LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES);
  okay &= advance_and_check(control, 2U,
                            LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  if (!okay) {
    return fail("a malformed/unsupported replacement, media operation, or snapshot refusal changed the session");
  }

  lf_instance *unloaded = NULL;
  if (lf_create("gabbaboy-dmg-v1", NULL, &unloaded) != LF_OK ||
      unloaded == NULL) {
    return fail("could not create unloaded profile instance");
  }
  memcpy(variant, rom, sizeof(variant));
  variant[0x0147U] = 0x01U;
  repair_header_checksum(variant);
  malformed = (lf_load_request){
      .struct_size = sizeof(malformed),
      .content_data = variant,
      .content_size_bytes = sizeof(variant),
  };
  okay = failed_load_preserves_state(unloaded, &malformed, LF_UNSUPPORTED,
                                     0U, "unloaded-unsupported");
  malformed = (lf_load_request){
      .struct_size = sizeof(malformed),
      .content_data = rom,
      .content_size_bytes = sizeof(rom),
  };
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  okay &= lf_load(unloaded, &malformed, &load_result) == LF_OK &&
          load_result.loaded == 1U;
  okay &= advance_and_check(unloaded, 1U,
                            LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES);
  (void)lf_destroy(&unloaded);
  if (!okay) {
    return fail("an unloaded refusal changed load state or blocked valid recovery");
  }
  (void)puts("gabbaboy_source_refusals: loaded,unloaded,content,media,snapshot=pass result=pass");
  return EXIT_SUCCESS;
}

static int failed_advance_preserves_spans(lf_instance *instance,
                                          const lf_run_request *request,
                                          lf_status expected_status,
                                          uint64_t expected_cumulative) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  reset_io(video, audio);
  lf_run_request local_request = *request;
  if (local_request.video_data != NULL) {
    local_request.video_data = video;
  }
  if (local_request.audio_data != NULL) {
    local_request.audio_data = audio;
  }
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = lf_advance(instance, &local_request, &result);
  if (status != expected_status || result.actual_units != 0U ||
      result.cumulative_units != expected_cumulative ||
      result.video_valid != 0U || result.audio_valid != 0U) {
    (void)fprintf(stderr,
                  "gabbaboy_boundary_detail: status=%d expected=%d work=%u stride=%zu video_capacity=%zu audio_capacity=%zu actual=%u cumulative=%llu flags=%u/%u\n",
                  (int)status, (int)expected_status,
                  (unsigned)local_request.work_units,
                  local_request.video_stride_bytes,
                  local_request.video_capacity_bytes,
                  local_request.audio_capacity_samples,
                  (unsigned)result.actual_units,
                  (unsigned long long)result.cumulative_units,
                  (unsigned)result.video_valid, (unsigned)result.audio_valid);
    return 0;
  }
  if (result.stop_reason !=
      (expected_status == LF_OK ? LF_STOP_BUDGET_REACHED : LF_STOP_REJECTED)) {
    (void)fprintf(stderr,
                  "gabbaboy_boundary_detail: stop=%d expected_status=%d work=%u\n",
                  (int)result.stop_reason, (int)expected_status,
                  (unsigned)local_request.work_units);
    return 0;
  }
  if (local_request.video_data != NULL) {
    for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
      if (video[index] != VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  if (local_request.audio_data != NULL) {
    for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
      if (audio[index] != AUDIO_SENTINEL) {
        return 0;
      }
    }
  }
  return 1;
}

static int advance_base_with_limits(lf_instance *instance,
                                    size_t video_capacity,
                                    size_t video_stride,
                                    size_t audio_capacity) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  reset_io(video, audio);
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = advance_with_limits(
      instance, 1U, video, video_capacity, video_stride, audio,
      audio_capacity, &result);
  const size_t expected_extent =
      ((size_t)LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U) * video_stride +
      LF_GABBABOY_EXPECTED_FRAME_WIDTH;
  if (status != LF_OK || result.actual_units != 1U ||
      result.cumulative_units != 1U || result.stop_reason != LF_STOP_BUDGET_REACHED ||
      result.sampled_buttons != 0U || result.video_valid != 1U ||
      result.audio_valid != 1U || result.video_extent_bytes != expected_extent ||
      result.audio_produced_samples !=
          LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U ||
      !lf_gabbaboy_frame_matches_base(video, video_stride) ||
      audio[14] != LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7 || audio[15] != 0) {
    (void)fprintf(stderr,
                  "gabbaboy_boundary_detail: valid status=%d actual=%u cumulative=%llu extent=%zu expected_extent=%zu samples=%zu\n",
                  (int)status, (unsigned)result.actual_units,
                  (unsigned long long)result.cumulative_units,
                  result.video_extent_bytes, expected_extent,
                  result.audio_produced_samples);
    return 0;
  }
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = LF_GABBABOY_EXPECTED_FRAME_WIDTH;
         column < video_stride; ++column) {
      if (video[row * video_stride + column] != VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t index = result.audio_produced_samples;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = expected_extent; index < VIDEO_STORAGE_BYTES; ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int verify_boundaries(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  if (lf_build_gabbaboy_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct boundary fixture");
  }
  lf_instance *instance = NULL;
  if (!open_session(rom, sizeof(rom), &instance)) {
    return fail("could not load boundary fixture");
  }
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 0U,
      .video_data = NULL,
      .video_capacity_bytes = 0U,
      .video_stride_bytes = 0U,
      .audio_data = NULL,
      .audio_capacity_samples = 0U,
  };
  int okay = failed_advance_preserves_spans(instance, &request, LF_OK, 0U);
  request.work_units = 2U;
  request.struct_size = 0U;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_INVALID_ARGUMENT, 0U);
  request.struct_size = sizeof(request);
  request.video_data = video;
  request.video_capacity_bytes = VIDEO_CAPACITY;
  request.video_stride_bytes = VIDEO_STRIDE;
  request.audio_data = audio;
  request.audio_capacity_samples = AUDIO_CAPACITY_SAMPLES;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_LIMIT_EXCEEDED, 0U);
  request.work_units = UINT32_MAX;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_LIMIT_EXCEEDED, 0U);
  request.work_units = 1U;
  request.video_data = NULL;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_INVALID_ARGUMENT, 0U);
  request.video_data = video;
  request.audio_data = NULL;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_INVALID_ARGUMENT, 0U);
  request.audio_data = audio;
  request.video_stride_bytes = 159U;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_INVALID_ARGUMENT, 0U);
  request.video_stride_bytes = VIDEO_STRIDE;
  request.video_capacity_bytes = VIDEO_REQUIRED_EXTENT - 1U;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_BUFFER_TOO_SMALL, 0U);
  const size_t preceding_rows =
      (size_t)LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U;
  const size_t multiply_overflow_stride = SIZE_MAX / preceding_rows + 1U;
  request.video_capacity_bytes = SIZE_MAX;
  request.video_stride_bytes = multiply_overflow_stride;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_LIMIT_EXCEEDED, 0U);
  const size_t add_overflow_stride =
      (SIZE_MAX - LF_GABBABOY_EXPECTED_FRAME_WIDTH) / preceding_rows + 1U;
  request.video_stride_bytes = add_overflow_stride;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_LIMIT_EXCEEDED, 0U);
  request.video_stride_bytes = VIDEO_STRIDE;
  request.video_capacity_bytes = VIDEO_CAPACITY;
  static const size_t audio_capacities[] = {0U, 1606U, 1607U,
                                             1608U, 1609U, 1610U};
  for (size_t index = 0U;
       index < sizeof(audio_capacities) / sizeof(audio_capacities[0]); ++index) {
    const size_t capacity = audio_capacities[index];
    if (capacity < AUDIO_CAPACITY_SAMPLES) {
      request.audio_capacity_samples = capacity;
      okay &= failed_advance_preserves_spans(instance, &request,
                                             LF_BUFFER_TOO_SMALL, 0U);
    }
  }
  okay &= advance_base_with_limits(instance, VIDEO_CAPACITY, VIDEO_STRIDE,
                                   AUDIO_CAPACITY_SAMPLES);
  (void)lf_destroy(&instance);
  if (!okay) {
    return fail("preflight boundary or arithmetic overflow returned the wrong status or touched output");
  }

  /* Each audio capacity has an independent fresh session. */
  for (size_t index = 0U;
       index < sizeof(audio_capacities) / sizeof(audio_capacities[0]); ++index) {
    const size_t capacity = audio_capacities[index];
    lf_instance *audio_instance = NULL;
    if (!open_session(rom, sizeof(rom), &audio_instance)) {
      return fail("could not create audio-capacity session");
    }
    if (capacity < AUDIO_CAPACITY_SAMPLES) {
      /* The first refusal must leave the machine at frame zero. */
      uint8_t local_video[VIDEO_STORAGE_BYTES];
      int16_t local_audio[AUDIO_STORAGE_SAMPLES];
      reset_io(local_video, local_audio);
      lf_run_request short_request = {
          .struct_size = sizeof(short_request),
          .work_units = 1U,
          .video_data = local_video,
          .video_capacity_bytes = VIDEO_CAPACITY,
          .video_stride_bytes = VIDEO_STRIDE,
          .audio_data = local_audio,
          .audio_capacity_samples = capacity,
      };
      const int retry_ok = failed_advance_preserves_spans(
                               audio_instance, &short_request,
                               LF_BUFFER_TOO_SMALL, 0U) &&
                           advance_base_with_limits(audio_instance,
                                                    VIDEO_CAPACITY,
                                                    VIDEO_STRIDE,
                                                    AUDIO_CAPACITY_SAMPLES);
      (void)lf_destroy(&audio_instance);
      if (!retry_ok) {
        return fail("short audio capacity advanced guest work or blocked a valid retry");
      }
    } else {
      const int frame_ok = advance_base_with_limits(
          audio_instance, VIDEO_CAPACITY, VIDEO_STRIDE, capacity);
      (void)lf_destroy(&audio_instance);
      if (!frame_ok) {
        return fail("an odd or exact scalar audio capacity corrupted output");
      }
    }
  }

  const size_t exact_extent =
      ((size_t)LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U) *
          (size_t)LF_GABBABOY_EXPECTED_FRAME_WIDTH +
      LF_GABBABOY_EXPECTED_FRAME_WIDTH;
  lf_instance *extent_instance = NULL;
  if (!open_session(rom, sizeof(rom), &extent_instance)) {
    return fail("could not create exact-extent session");
  }
  request = (lf_run_request){
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = exact_extent - 1U,
      .video_stride_bytes = LF_GABBABOY_EXPECTED_FRAME_WIDTH,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  okay = failed_advance_preserves_spans(extent_instance, &request,
                                        LF_BUFFER_TOO_SMALL, 0U);
  request.video_capacity_bytes = exact_extent;
  (void)lf_destroy(&extent_instance);
  if (!okay) {
    return fail("video extent minus one did not fail before guest work");
  }
  for (size_t extra = 0U; extra <= 1U; ++extra) {
    lf_instance *exact_instance = NULL;
    if (!open_session(rom, sizeof(rom), &exact_instance)) {
      return fail("could not create exact video-extent session");
    }
    const int frame_ok = advance_base_with_limits(
        exact_instance, exact_extent + extra,
        LF_GABBABOY_EXPECTED_FRAME_WIDTH, AUDIO_CAPACITY_SAMPLES);
    (void)lf_destroy(&exact_instance);
    if (!frame_ok) {
      return fail("exact or plus-one video extent failed");
    }
  }
  lf_instance *stride161_instance = NULL;
  const size_t stride161_extent =
      ((size_t)LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U) * 161U +
      LF_GABBABOY_EXPECTED_FRAME_WIDTH;
  if (!open_session(rom, sizeof(rom), &stride161_instance)) {
    return fail("could not create 161-byte-stride session");
  }
  const int stride161_ok = advance_base_with_limits(
      stride161_instance, stride161_extent + 1U, 161U,
      AUDIO_CAPACITY_SAMPLES);
  (void)lf_destroy(&stride161_instance);
  if (!stride161_ok) {
    return fail("161-byte video stride did not preserve row/tail padding");
  }

  if (lf_build_gabbaboy_input_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct invalid-input-mask fixture");
  }
  lf_instance *input_instance = NULL;
  if (!open_session(rom, sizeof(rom), &input_instance)) {
    return fail("could not load invalid-input-mask fixture");
  }
  const lf_input valid_button = {.struct_size = sizeof(valid_button),
                                 .buttons = UINT32_C(1)};
  const lf_input invalid_buttons = {.struct_size = sizeof(invalid_buttons),
                                    .buttons = UINT32_C(0x100)};
  lf_input invalid_size = {.struct_size = 0U, .buttons = UINT32_C(1)};
  okay = lf_set_input(input_instance, &valid_button) == LF_OK &&
         lf_set_input(input_instance, &invalid_size) == LF_INVALID_ARGUMENT &&
         lf_set_input(input_instance, &invalid_buttons) == LF_INVALID_ARGUMENT;
  for (uint64_t frame = 1U; frame <= 3U; ++frame) {
    okay &= advance_input_frame(input_instance, 1U, frame, video, audio);
  }
  okay &= lf_gabbaboy_input_frame_matches(video, VIDEO_STRIDE, 0U);
  (void)lf_destroy(&input_instance);
  if (!okay) {
    return fail("unsupported input bits were accepted or changed pending input");
  }
  (void)puts("gabbaboy_source_boundaries: work=0,1,2 audio=0,1606..1610 video=159,160,161 overflow=multiply,add result=pass");
  return EXIT_SUCCESS;
}

static int run_wrong_cgb_oracle(const char *kind) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[CGB_VIDEO_STORAGE_BYTES];
  int16_t audio[CGB_AUDIO_STORAGE_SAMPLES];
  lf_instance *instance = NULL;
  if (lf_build_gabbaboy_cgb_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_cgb_session(rom, sizeof(rom), &instance)) {
    return fail("could not create CGB wrong-oracle control session");
  }
  const lf_input input = {.struct_size = sizeof(input), .buttons = 1U};
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = CGB_VIDEO_CAPACITY,
      .video_stride_bytes = CGB_VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  if (lf_set_input(instance, &input) != LF_OK ||
      lf_advance(instance, &request, &result) != LF_OK ||
      result.actual_units != 1U || result.cumulative_units != 1U ||
      result.video_valid != 1U || result.video_format != LF_VIDEO_RGB24 ||
      result.audio_produced_samples !=
          LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U ||
      !lf_gabbaboy_cgb_frame_matches_rgb24(video, CGB_VIDEO_STRIDE, 1)) {
    (void)lf_destroy(&instance);
    return fail("CGB positive route failed before the deliberate wrong oracle");
  }

  int mismatch = 0;
  if (strcmp(kind, "channel") == 0) {
    for (size_t y = 0U; y < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++y) {
      for (size_t x = 0U; x < LF_GABBABOY_EXPECTED_FRAME_WIDTH; ++x) {
        const size_t offset = y * CGB_VIDEO_STRIDE + x * 3U;
        const uint8_t red = video[offset];
        video[offset] = video[offset + 1U];
        video[offset + 1U] = red;
      }
    }
    mismatch = !lf_gabbaboy_cgb_frame_matches_rgb24(video, CGB_VIDEO_STRIDE,
                                                      1);
  } else if (strcmp(kind, "mode") == 0) {
    mismatch = !lf_gabbaboy_cgb_compat_frame_matches_rgb24(
        video, CGB_VIDEO_STRIDE);
  } else if (strcmp(kind, "count") == 0) {
    mismatch = result.audio_produced_samples !=
               LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES;
  } else if (strcmp(kind, "progress") == 0) {
    mismatch = result.cumulative_units != 2U;
  } else {
    (void)lf_destroy(&instance);
    return fail("unknown CGB deliberate oracle mutation");
  }
  (void)lf_destroy(&instance);
  if (!mismatch) {
    return fail("deliberately false CGB oracle unexpectedly matched");
  }
  (void)fprintf(stderr, "gabbaboy_oracle_mismatch: profile=cgb kind=%s\n",
                kind);
  return EXIT_FAILURE;
}

static int run_wrong_oracle(const char *kind) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  lf_instance *instance = NULL;
  if (lf_build_gabbaboy_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session(rom, sizeof(rom), &instance)) {
    return fail("could not create wrong-oracle control session");
  }
  reset_io(video, audio);
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = advance_with_limits(
      instance, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
      AUDIO_CAPACITY_SAMPLES, &result);
  if (status != LF_OK || result.actual_units != 1U ||
      result.cumulative_units != 1U || result.audio_produced_samples != 1606U) {
    (void)lf_destroy(&instance);
    return fail("positive route failed before the deliberate wrong oracle");
  }
  int mismatch = 0;
  if (strcmp(kind, "shade") == 0) {
    video[0] ^= UINT8_C(1);
    mismatch = !lf_gabbaboy_frame_matches_base(video, VIDEO_STRIDE);
  } else if (strcmp(kind, "channel") == 0) {
    for (size_t index = 0U; index < result.audio_produced_samples; index += 2U) {
      const int16_t left = audio[index];
      audio[index] = audio[index + 1U];
      audio[index + 1U] = left;
    }
    mismatch = audio[14] != LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7 ||
               audio[15] != 0;
  } else if (strcmp(kind, "count") == 0) {
    /* Deliberately confuse 803 sample frames with 803 scalar channel values. */
    mismatch = result.audio_produced_samples !=
               LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES;
  } else if (strcmp(kind, "progress") == 0) {
    /* Deliberately expect a second completed frame from the first call. */
    mismatch = result.cumulative_units != 2U;
  } else {
    (void)lf_destroy(&instance);
    return fail("unknown deliberate oracle mutation");
  }
  (void)lf_destroy(&instance);
  if (!mismatch) {
    return fail("deliberately false oracle unexpectedly matched");
  }
  (void)fprintf(stderr, "gabbaboy_oracle_mismatch: kind=%s\n", kind);
  return EXIT_FAILURE;
}

static int battery_advance_frame(lf_instance *instance,
                                 uint64_t expected_frame) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  reset_io(video, audio);
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_CAPACITY,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  return lf_advance(instance, &request, &result) == LF_OK &&
         result.requested_units == 1U && result.actual_units == 1U &&
         result.overshoot_units == 0U &&
         result.stop_reason == LF_STOP_BUDGET_REACHED &&
         result.cumulative_units == expected_frame &&
         result.time_unit == LF_TIME_FRAME && result.video_valid == 1U &&
         result.audio_valid == 1U;
}

static int save_advance_frame_for(const save_route *route,
                                  lf_instance *instance,
                                  uint64_t expected_frame) {
  if (route == NULL || instance == NULL) {
    return 0;
  }
  if (route->is_cgb == 0) {
    return battery_advance_frame(instance, expected_frame);
  }

  uint8_t video[CGB_MBC5_VIDEO_STORAGE_BYTES];
  int16_t audio[CGB_MBC5_AUDIO_STORAGE_SAMPLES];
  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t index = 0U; index < CGB_MBC5_AUDIO_STORAGE_SAMPLES; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = CGB_MBC5_VIDEO_CAPACITY,
      .video_stride_bytes = CGB_MBC5_VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  if (lf_advance(instance, &request, &result) != LF_OK ||
      result.requested_units != 1U || result.actual_units != 1U ||
      result.overshoot_units != 0U ||
      result.stop_reason != LF_STOP_BUDGET_REACHED ||
      result.cumulative_units != expected_frame ||
      result.time_unit != LF_TIME_FRAME || result.video_valid != 1U ||
      result.video_format != LF_VIDEO_RGB24 ||
      result.video_stride_bytes != CGB_MBC5_VIDEO_STRIDE ||
      result.video_extent_bytes != CGB_MBC5_VIDEO_REQUIRED_EXTENT ||
      result.audio_valid != 1U ||
      result.audio_produced_samples > AUDIO_CAPACITY_SAMPLES) {
    return 0;
  }
  for (size_t index = CGB_MBC5_VIDEO_REQUIRED_EXTENT;
       index < sizeof(video); ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int snapshot_save_media_matches_literal(const uint8_t *media,
                                                uint8_t progress,
                                                int wrong_tail) {
  if (media == NULL) {
    return 0;
  }
  for (size_t offset = 0U; offset < GABBABOY_BATTERY_EXTENT; ++offset) {
    uint8_t expected = lf_gabbaboy_expected_battery_byte(offset, progress);
    if (wrong_tail != 0 && offset == GABBABOY_BATTERY_EXTENT - 1U) {
      expected ^= UINT8_C(0x01);
    }
    if (media[offset] != expected) {
      return 0;
    }
  }
  return 1;
}

static int battery_media_matches(lf_instance *instance,
                                 uint8_t expected_first_byte,
                                 uint8_t *captured) {
  uint8_t local[GABBABOY_BATTERY_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  uint8_t *destination = captured != NULL ? captured : local;
  if (lf_copy_media(instance, destination, GABBABOY_BATTERY_EXTENT, &info) !=
          LF_OK ||
      info.identity == NULL || strcmp(info.identity, GABBABOY_BATTERY_ID) != 0 ||
      info.extent_bytes != GABBABOY_BATTERY_EXTENT) {
    return 0;
  }
  return lf_gabbaboy_battery_matches(destination, GABBABOY_BATTERY_EXTENT,
                                      expected_first_byte);
}

static int snapshot_media_matches(lf_instance *instance,
                                  uint8_t expected_first_byte,
                                  uint64_t *generation) {
  uint8_t media[GABBABOY_BATTERY_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  if (lf_copy_media(instance, media, sizeof(media), &info) != LF_OK ||
      info.identity == NULL || strcmp(info.identity, GABBABOY_BATTERY_ID) != 0 ||
      info.extent_bytes != sizeof(media) ||
      !lf_gabbaboy_battery_matches(media, sizeof(media), expected_first_byte)) {
    return 0;
  }
  if (generation != NULL) {
    *generation = info.guest_generation;
  }
  return 1;
}

enum {
  SNAPSHOT_IMAGE_BASE = 0,
  SNAPSHOT_IMAGE_INPUT_A = 1,
  SNAPSHOT_IMAGE_BLANK = 2,
  SNAPSHOT_IMAGE_AFTER_STOP = 3,
  SNAPSHOT_IMAGE_NONE = 4,
};

static int snapshot_advance_for_test(lf_instance *instance,
                                     uint64_t expected_frame,
                                     uint32_t expected_buttons,
                                     size_t expected_audio_frames,
                                     int check_sample_literal,
                                     uint8_t *video, int16_t *audio,
                                     lf_run_result *result) {
  if (instance == NULL || video == NULL || audio == NULL || result == NULL) {
    return 0;
  }
  reset_io(video, audio);
  const lf_status status = advance_with_limits(
      instance, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
      AUDIO_CAPACITY_SAMPLES, result);
  if (status != LF_OK || result->requested_units != 1U ||
      result->actual_units != 1U || result->overshoot_units != 0U ||
      result->cumulative_units != expected_frame ||
      result->stop_reason != LF_STOP_BUDGET_REACHED ||
      result->time_unit != LF_TIME_FRAME || result->core_ticks_valid != 0U ||
      result->cumulative_core_ticks != 0U || result->sampled_buttons !=
          expected_buttons || result->video_valid != 1U ||
      result->audio_valid != 1U || result->video_format != LF_VIDEO_INDEX8 ||
      result->video_extent_bytes != VIDEO_REQUIRED_EXTENT ||
      result->audio_produced_samples > AUDIO_CAPACITY_SAMPLES ||
      result->audio_produced_samples % 2U != 0U ||
      (expected_audio_frames != SIZE_MAX &&
       result->audio_produced_samples != expected_audio_frames * 2U) ||
      (check_sample_literal != 0 &&
       (audio[14] != LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7 || audio[15] != 0))) {
    (void)fprintf(stderr,
                  "snapshot_frame_detail: status=%d requested=%u expected_frame=%llu actual=%llu actual_units=%u overshoot=%u stop=%d time=%d ticks=%llu ticks_valid=%u video=%u audio=%u format=%d extent=%zu buttons=%u expected_buttons=%u samples=%zu first=%d,%d\n",
                  (int)status, (unsigned)result->requested_units,
                  (unsigned long long)expected_frame,
                  (unsigned long long)result->cumulative_units,
                  (unsigned)result->actual_units,
                  (unsigned)result->overshoot_units, (int)result->stop_reason,
                  (int)result->time_unit,
                  (unsigned long long)result->cumulative_core_ticks,
                  (unsigned)result->core_ticks_valid,
                  (unsigned)result->video_valid, (unsigned)result->audio_valid,
                  (int)result->video_format, result->video_extent_bytes,
                  (unsigned)result->sampled_buttons,
                  (unsigned)expected_buttons, result->audio_produced_samples,
                  (int)audio[14], (int)audio[15]);
    return 0;
  }
  for (size_t index = result->video_extent_bytes;
       index < VIDEO_STORAGE_BYTES; ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = result->audio_produced_samples;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int snapshot_frame_image_matches(const uint8_t *video,
                                        int image_kind) {
  switch (image_kind) {
    case SNAPSHOT_IMAGE_BASE:
      return lf_gabbaboy_frame_matches_base(video, VIDEO_STRIDE);
    case SNAPSHOT_IMAGE_INPUT_A:
      return lf_gabbaboy_input_frame_matches(video, VIDEO_STRIDE, 0U);
    case SNAPSHOT_IMAGE_BLANK:
      return frame_is_blank(video, VIDEO_STRIDE);
    case SNAPSHOT_IMAGE_AFTER_STOP:
      return lf_gabbaboy_frame_matches_after_stop(video, VIDEO_STRIDE);
    case SNAPSHOT_IMAGE_NONE:
      return 1;
    default:
      return 0;
  }
}

static int snapshot_advance_pair(lf_instance *left, lf_instance *right,
                                 uint64_t expected_frame,
                                 uint32_t expected_buttons,
                                 size_t expected_audio_frames,
                                 int image_kind) {
  uint8_t left_video[VIDEO_STORAGE_BYTES];
  uint8_t right_video[VIDEO_STORAGE_BYTES];
  int16_t left_audio[AUDIO_STORAGE_SAMPLES];
  int16_t right_audio[AUDIO_STORAGE_SAMPLES];
  lf_run_result left_result = {.struct_size = sizeof(left_result)};
  lf_run_result right_result = {.struct_size = sizeof(right_result)};
  if (!snapshot_advance_for_test(left, expected_frame, expected_buttons,
                                 expected_audio_frames, 0, left_video,
                                 left_audio, &left_result) ||
      !snapshot_advance_for_test(right, expected_frame, expected_buttons,
                                 expected_audio_frames, 0, right_video,
                                 right_audio, &right_result) ||
      left_result.audio_produced_samples !=
          right_result.audio_produced_samples ||
      memcmp(left_video, right_video, sizeof(left_video)) != 0 ||
      memcmp(left_audio, right_audio, sizeof(left_audio)) != 0 ||
      !snapshot_frame_image_matches(left_video, image_kind)) {
    return 0;
  }
  return 1;
}

static int snapshot_stopped_step(lf_instance *instance) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  reset_io(video, audio);
  lf_run_result result = {.struct_size = sizeof(result)};
  if (advance_with_limits(instance, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE,
                          audio, AUDIO_CAPACITY_SAMPLES, &result) != LF_OK ||
      result.actual_units != 0U || result.cumulative_units != 0U ||
      result.video_valid != 0U || result.audio_valid != 0U ||
      result.stop_reason != LF_STOP_CORE_HALTED) {
    return 0;
  }
  for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int snapshot_stopped_step_after_frame(lf_instance *instance,
                                             uint64_t frame) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  reset_io(video, audio);
  lf_run_result result = {.struct_size = sizeof(result)};
  if (advance_with_limits(instance, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE,
                          audio, AUDIO_CAPACITY_SAMPLES, &result) != LF_OK ||
      result.actual_units != 0U || result.cumulative_units != frame ||
      result.video_valid != 0U || result.audio_valid != 0U ||
      result.stop_reason != LF_STOP_CORE_HALTED) {
    return 0;
  }
  for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int snapshot_stopped_wake(lf_instance *instance, uint8_t *video,
                                 int16_t *audio, lf_run_result *result) {
  const lf_input release = {.struct_size = sizeof(release), .buttons = 0U};
  const lf_input press = {.struct_size = sizeof(press), .buttons = 1U};
  if (lf_set_input(instance, &release) != LF_OK ||
      !snapshot_stopped_step(instance) ||
      lf_set_input(instance, &press) != LF_OK ||
      !snapshot_advance_for_test(instance, 1U, 1U, SIZE_MAX, 0, video, audio,
                                 result)) {
    return 0;
  }
  return lf_gabbaboy_frame_matches_after_stop(video, VIDEO_STRIDE);
}

static int snapshot_stopped_wake_after_frame(
    lf_instance *instance, uint64_t frame, uint8_t *video, int16_t *audio,
    lf_run_result *result) {
  const lf_input release = {.struct_size = sizeof(release), .buttons = 0U};
  const lf_input press = {.struct_size = sizeof(press), .buttons = 1U};
  if (lf_set_input(instance, &release) != LF_OK ||
      !snapshot_stopped_step_after_frame(instance, frame) ||
      lf_set_input(instance, &press) != LF_OK) {
    return 0;
  }
  reset_io(video, audio);
  *result = (lf_run_result){.struct_size = sizeof(*result)};
  if (advance_with_limits(instance, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE,
                          audio, AUDIO_CAPACITY_SAMPLES, result) != LF_OK ||
      result->actual_units != 1U || result->cumulative_units != frame + 1U ||
      result->sampled_buttons != 1U || result->video_valid != 1U ||
      result->audio_valid != 1U ||
      result->stop_reason != LF_STOP_BUDGET_REACHED ||
      result->audio_produced_samples > AUDIO_CAPACITY_SAMPLES ||
      result->audio_produced_samples % 2U != 0U ||
      !lf_gabbaboy_frame_matches_after_stop(video, VIDEO_STRIDE)) {
    return 0;
  }
  return 1;
}

static int snapshot_set_buttons(lf_instance *instance, uint32_t buttons) {
  const lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  return lf_set_input(instance, &input) == LF_OK;
}

static int snapshot_reload(lf_instance *instance, const uint8_t *rom) {
  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = LF_GABBABOY_FIXTURE_ROM_BYTES,
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  return lf_load(instance, &request, &result) == LF_OK &&
         result.loaded == 1U;
}

static int snapshot_input_frames_match(lf_instance *left, lf_instance *right,
                                       uint64_t first_frame,
                                       uint64_t last_frame,
                                       uint32_t expected_buttons,
                                       int expected_pixels) {
  for (uint64_t frame = first_frame; frame <= last_frame; ++frame) {
    const int image_kind =
        frame == last_frame
            ? (expected_pixels != 0 ? SNAPSHOT_IMAGE_INPUT_A
                                    : SNAPSHOT_IMAGE_BLANK)
            : SNAPSHOT_IMAGE_NONE;
    if (!snapshot_advance_pair(left, right, frame, expected_buttons, SIZE_MAX,
                               image_kind)) {
      return 0;
    }
  }
  return 1;
}

static int snapshot_advance_input_history(lf_instance *instance,
                                          uint64_t first_frame,
                                          uint64_t last_frame) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  lf_run_result result = {.struct_size = sizeof(result)};
  for (uint64_t frame = first_frame; frame <= last_frame; ++frame) {
    if (!snapshot_advance_for_test(instance, frame, 1U, SIZE_MAX, 0, video,
                                   audio, &result)) {
      return 0;
    }
  }
  return lf_gabbaboy_input_frame_matches(video, VIDEO_STRIDE, 0U);
}

static int snapshot_replay_pending_and_delivered_input(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t *snapshot = NULL;
  size_t snapshot_bytes = 0U;
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  int okay =
      lf_build_gabbaboy_snapshot_input_fixture(rom, sizeof(rom)) ==
          sizeof(rom) &&
      open_session(rom, sizeof(rom), &target) &&
      open_session(rom, sizeof(rom), &control);
  if (!okay ||
      lf_get_snapshot_size(target, &snapshot_bytes) != LF_OK ||
      snapshot_bytes != LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return 0;
  }
  snapshot = (uint8_t *)malloc(snapshot_bytes);
  if (snapshot == NULL || !snapshot_set_buttons(target, 1U) ||
      !snapshot_set_buttons(control, 1U) ||
      lf_capture_snapshot(target, snapshot, snapshot_bytes) != LF_OK ||
      !snapshot_input_frames_match(target, control, 1U, 3U, 1U, 1)) {
    free(snapshot);
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return 0;
  }

  /* The first checkpoint has pending input but no delivered edge or frame. */
  okay = lf_restore_snapshot(target, snapshot, snapshot_bytes) == LF_OK;
  memset(snapshot, UINT8_C(0xCD), snapshot_bytes);
  okay &= snapshot_reload(control, rom) &&
          snapshot_set_buttons(control, 1U) &&
          snapshot_input_frames_match(target, control, 1U, 3U, 1U, 1);

  /* Capture a pending release after A has been delivered; the next VBlank
   * must agree through the public frame and sampled-button results. */
  okay &= snapshot_set_buttons(target, 0U) &&
          snapshot_set_buttons(control, 0U) &&
          lf_capture_snapshot(target, snapshot, snapshot_bytes) == LF_OK &&
          snapshot_input_frames_match(target, control, 4U, 7U, 0U, 0);
  okay &= lf_restore_snapshot(target, snapshot, snapshot_bytes) == LF_OK;
  memset(snapshot, UINT8_C(0xCD), snapshot_bytes);
  okay &= snapshot_reload(control, rom) && snapshot_set_buttons(control, 1U) &&
          snapshot_advance_input_history(control, 1U, 3U) &&
          snapshot_set_buttons(control, 0U) &&
          snapshot_input_frames_match(target, control, 4U, 7U, 0U, 0);

  free(snapshot);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  return okay;
}

static int snapshot_enter_stopped_wait(lf_instance *instance) {
  return snapshot_set_buttons(instance, 1U) &&
         snapshot_stopped_step(instance) &&
         snapshot_set_buttons(instance, 0U) &&
         snapshot_stopped_step(instance);
}

static int snapshot_enter_stopped_wait_after_frame(lf_instance *instance,
                                                   uint64_t frame) {
  const lf_input press = {.struct_size = sizeof(press), .buttons = 1U};
  const lf_input release = {.struct_size = sizeof(release), .buttons = 0U};
  if (lf_set_input(instance, &press) != LF_OK ||
      !snapshot_stopped_step_after_frame(instance, frame) ||
      lf_set_input(instance, &release) != LF_OK) {
    return 0;
  }
  return snapshot_stopped_step_after_frame(instance, frame);
}

static int snapshot_stop_outputs_match(lf_instance *left,
                                       lf_instance *right) {
  uint8_t left_video[VIDEO_STORAGE_BYTES];
  uint8_t right_video[VIDEO_STORAGE_BYTES];
  int16_t left_audio[AUDIO_STORAGE_SAMPLES];
  int16_t right_audio[AUDIO_STORAGE_SAMPLES];
  lf_run_result left_result = {.struct_size = sizeof(left_result)};
  lf_run_result right_result = {.struct_size = sizeof(right_result)};
  return snapshot_stopped_wake(left, left_video, left_audio, &left_result) &&
         snapshot_stopped_wake(right, right_video, right_audio,
                               &right_result) &&
         left_result.cumulative_units == right_result.cumulative_units &&
         left_result.sampled_buttons == right_result.sampled_buttons &&
         left_result.audio_produced_samples ==
             right_result.audio_produced_samples &&
         memcmp(left_video, right_video, sizeof(left_video)) == 0 &&
         memcmp(left_audio, right_audio, sizeof(left_audio)) == 0;
}

static int snapshot_test_set_stopped_clock_ceiling(uint8_t *snapshot,
                                                   size_t snapshot_bytes);

static int snapshot_replay_stopped_wait_and_wake(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t *snapshot = NULL;
  uint8_t *ceiling_snapshot = NULL;
  size_t snapshot_bytes = 0U;
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  int okay = lf_build_gabbaboy_snapshot_stop_fixture(rom, sizeof(rom)) ==
                 sizeof(rom) &&
             open_session(rom, sizeof(rom), &target) &&
             open_session(rom, sizeof(rom), &control);
  if (!okay || lf_get_snapshot_size(target, &snapshot_bytes) != LF_OK ||
      snapshot_bytes != LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return 0;
  }
  snapshot = (uint8_t *)malloc(snapshot_bytes);
  ceiling_snapshot = (uint8_t *)malloc(snapshot_bytes);
  if (snapshot == NULL || ceiling_snapshot == NULL ||
      !snapshot_enter_stopped_wait(target) ||
      !snapshot_enter_stopped_wait(control) ||
      lf_capture_snapshot(target, snapshot, snapshot_bytes) != LF_OK ||
      !snapshot_stop_outputs_match(target, control)) {
    free(snapshot);
    free(ceiling_snapshot);
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return 0;
  }
  memcpy(ceiling_snapshot, snapshot, snapshot_bytes);

  okay = lf_restore_snapshot(target, snapshot, snapshot_bytes) == LF_OK;
  memset(snapshot, UINT8_C(0xCD), snapshot_bytes);
  okay &= snapshot_reload(control, rom) &&
          snapshot_enter_stopped_wait(control) &&
          snapshot_stop_outputs_match(target, control);
  if (okay != 0) {
    uint8_t video_placeholder = 0U;
    int16_t audio_placeholder = 0;
    const lf_run_request zero_work = {
        .struct_size = sizeof(zero_work),
        .work_units = 0U,
    };
    const lf_run_request positive_work = {
        .struct_size = sizeof(positive_work),
        .work_units = 1U,
        .video_data = &video_placeholder,
        .video_capacity_bytes = VIDEO_CAPACITY,
        .video_stride_bytes = VIDEO_STRIDE,
        .audio_data = &audio_placeholder,
        .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
    };
    lf_run_result zero_result = {.struct_size = sizeof(zero_result)};
    okay = snapshot_test_set_stopped_clock_ceiling(ceiling_snapshot,
                                                   snapshot_bytes) &&
           lf_restore_snapshot(target, ceiling_snapshot, snapshot_bytes) ==
               LF_OK &&
           lf_advance(target, &zero_work, &zero_result) == LF_OK &&
           zero_result.actual_units == 0U &&
           zero_result.stop_reason == LF_STOP_CORE_HALTED &&
           failed_advance_preserves_spans(target, &positive_work,
                                          LF_LIMIT_EXCEEDED, 0U) &&
           lf_advance(target, &zero_work, &zero_result) == LF_OK &&
           zero_result.stop_reason == LF_STOP_CORE_HALTED;
  }
  free(snapshot);
  free(ceiling_snapshot);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  return okay;
}

static int verify_snapshot_replay(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t unloaded_snapshot[32];
  lf_instance *unloaded = NULL;
  lf_instance *instance = NULL;
  uint32_t snapshot_capability = 0U;
  size_t snapshot_bytes = 0U;
  size_t snapshot_size_after_frame = 0U;
  size_t snapshot_capacity = 0U;
  uint8_t *snapshot = NULL;
  uint64_t generation_after_two = 0U;
  uint64_t generation_after_size = 0U;
  uint64_t generation_after_capture = 0U;
  uint64_t generation_after_three = 0U;
  uint64_t generation_after_restore = 0U;
  uint64_t generation_after_identical_restore = 0U;
  int okay = 1;

  if (lf_get_capability("gabbaboy-dmg-v1", NULL, LF_CAP_SNAPSHOT,
                        &snapshot_capability) != LF_OK ||
      snapshot_capability != 1U) {
    return fail("snapshot-replay assertion: DMG snapshot route was not advertised");
  }
  snapshot_capability = 0U;
  if (lf_get_capability("gabbaboy-dmg-v1", "gabbaboy-dmg-default",
                        LF_CAP_SNAPSHOT, &snapshot_capability) != LF_OK ||
      snapshot_capability != 1U ||
      lf_build_gabbaboy_battery_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      lf_create("gabbaboy-dmg-v1", NULL, &unloaded) != LF_OK ||
      unloaded == NULL) {
    (void)lf_destroy(&unloaded);
    return fail("snapshot-replay assertion: explicit route or fixture setup failed");
  }
  memset(unloaded_snapshot, UINT8_C(0x5A), sizeof(unloaded_snapshot));
  snapshot_bytes = SIZE_MAX;
  okay &= lf_get_snapshot_size(unloaded, &snapshot_bytes) ==
              LF_INVALID_ARGUMENT &&
          snapshot_bytes == SIZE_MAX;
  okay &= lf_capture_snapshot(unloaded, unloaded_snapshot,
                              sizeof(unloaded_snapshot)) == LF_INVALID_ARGUMENT;
  okay &= lf_restore_snapshot(unloaded, unloaded_snapshot,
                              sizeof(unloaded_snapshot)) == LF_INVALID_ARGUMENT;
  for (size_t index = 0U; index < sizeof(unloaded_snapshot); ++index) {
    okay &= unloaded_snapshot[index] == UINT8_C(0x5A);
  }
  (void)lf_destroy(&unloaded);
  if (!okay || !open_session(rom, sizeof(rom), &instance)) {
    (void)lf_destroy(&instance);
    return fail("snapshot-replay assertion: unloaded calls or selected load differed");
  }

  snapshot_bytes = 0U;
  if (lf_get_snapshot_size(instance, &snapshot_bytes) != LF_OK ||
      snapshot_bytes == 0U || snapshot_bytes > (size_t)(1024U * 1024U)) {
    (void)lf_destroy(&instance);
    return fail("snapshot-replay assertion: exact loaded snapshot size was unavailable");
  }
  snapshot_capacity = snapshot_bytes;
  snapshot = (uint8_t *)malloc(snapshot_bytes);
  if (snapshot == NULL || !battery_advance_frame(instance, 1U) ||
      !battery_advance_frame(instance, 2U) ||
      !snapshot_media_matches(instance, 0x01U, &generation_after_two) ||
      lf_get_snapshot_size(instance, &snapshot_size_after_frame) != LF_OK ||
      snapshot_size_after_frame != snapshot_capacity ||
      !snapshot_media_matches(instance, 0x01U, &generation_after_size) ||
      generation_after_size != generation_after_two ||
      lf_capture_snapshot(instance, snapshot, snapshot_capacity) != LF_OK ||
      !snapshot_media_matches(instance, 0x01U, &generation_after_capture) ||
      generation_after_capture != generation_after_two ||
      !battery_advance_frame(instance, 3U) ||
      !snapshot_media_matches(instance, 0x02U, &generation_after_three) ||
      lf_restore_snapshot(instance, snapshot, snapshot_capacity) != LF_OK ||
      !snapshot_media_matches(instance, 0x01U, &generation_after_restore) ||
      generation_after_three == UINT64_MAX ||
      generation_after_restore != generation_after_three + 1U ||
      lf_restore_snapshot(instance, snapshot, snapshot_capacity) != LF_OK ||
      !snapshot_media_matches(instance, 0x01U,
                              &generation_after_identical_restore) ||
      generation_after_identical_restore != generation_after_restore ||
      !battery_advance_frame(instance, 3U) ||
      !snapshot_media_matches(instance, 0x02U, NULL)) {
    free(snapshot);
    (void)lf_destroy(&instance);
    return fail("snapshot-replay assertion: native restore, media generation, or frame-3 oracle differed");
  }

  free(snapshot);
  (void)lf_destroy(&instance);
  (void)puts("gabbaboy_source_snapshot_replay: capability=default,null unloaded=invalid frame=2,3 restore=continuation stop-ceiling=restorable media-generation=changed-once,identical-stable result=pass");
  return EXIT_SUCCESS;
}

static int snapshot_route_refuses(lf_instance *instance,
                                  const uint8_t *snapshot,
                                  size_t snapshot_bytes) {
  uint8_t destination[48];
  size_t required_bytes = SIZE_MAX;
  memset(destination, UINT8_C(0xA5), sizeof(destination));
  if (lf_get_snapshot_size(instance, &required_bytes) != LF_UNSUPPORTED ||
      required_bytes != SIZE_MAX ||
      lf_capture_snapshot(instance, destination, sizeof(destination)) !=
          LF_UNSUPPORTED ||
      lf_restore_snapshot(instance, snapshot, snapshot_bytes) !=
          LF_UNSUPPORTED) {
    return 0;
  }
  for (size_t index = 0U; index < sizeof(destination); ++index) {
    if (destination[index] != UINT8_C(0xA5)) {
      return 0;
    }
  }
  return 1;
}

static int snapshot_unsupported_routes(const uint8_t *snapshot,
                                       size_t snapshot_bytes) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  lf_instance *rom_only = NULL;
  lf_instance *mbc5 = NULL;
  lf_instance *cgb = NULL;
  int okay =
      lf_build_gabbaboy_fixture(rom, sizeof(rom)) == sizeof(rom) &&
      open_session(rom, sizeof(rom), &rom_only) &&
      lf_build_gabbaboy_mbc5_fixture(rom, sizeof(rom)) == sizeof(rom) &&
      open_session(rom, sizeof(rom), &mbc5) &&
      lf_build_gabbaboy_cgb_fixture(rom, sizeof(rom)) == sizeof(rom) &&
      open_cgb_session(rom, sizeof(rom), &cgb);
  if (okay != 0) {
    okay = snapshot_route_refuses(rom_only, snapshot, snapshot_bytes) &&
           snapshot_route_refuses(mbc5, snapshot, snapshot_bytes) &&
           snapshot_route_refuses(cgb, snapshot, snapshot_bytes);
  }
  (void)lf_destroy(&rom_only);
  (void)lf_destroy(&mbc5);
  (void)lf_destroy(&cgb);
  return okay;
}

static int verify_snapshot_capture(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t variant[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t preadvance_media[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_instance *preadvance_instance = NULL;
  uint8_t *snapshot = NULL;
  uint8_t *short_span = NULL;
  uint8_t *exact_span = NULL;
  uint8_t *plus_span = NULL;
  size_t required_bytes = SIZE_MAX;
  uint64_t generation_after_two = 0U;
  uint64_t generation_after_queries = 0U;
  uint64_t target_generation_after_three = 0U;
  uint64_t control_generation_after_three = 0U;
  int okay = 1;

  if (lf_build_gabbaboy_battery_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session(rom, sizeof(rom), &target) ||
      !open_session(rom, sizeof(rom), &control)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return fail("snapshot-capture assertion: selected MBC1 setup failed");
  }
  if (lf_get_snapshot_size(target, &required_bytes) != LF_OK ||
      required_bytes != LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return fail("snapshot-capture assertion: queried extent differed from independent GBBS plus wrapper derivation");
  }
  snapshot = (uint8_t *)malloc(required_bytes);
  short_span = (uint8_t *)malloc(required_bytes + 2U);
  exact_span = (uint8_t *)malloc(required_bytes + 2U);
  plus_span = (uint8_t *)malloc(required_bytes + 3U);
  if (snapshot == NULL || short_span == NULL || exact_span == NULL ||
      plus_span == NULL) {
    free(snapshot);
    free(short_span);
    free(exact_span);
    free(plus_span);
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return fail("snapshot-capture assertion: bounded test storage allocation failed");
  }

  /* A selected replacement preserves the exact query contract; a rejected
   * replacement keeps the previously selected content identity usable. */
  const lf_load_request selected_request = {
      .struct_size = sizeof(selected_request),
      .content_data = rom,
      .content_size_bytes = sizeof(rom),
  };
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  okay &= lf_load(target, &selected_request, &load_result) == LF_OK &&
          load_result.loaded == 1U;
  required_bytes = SIZE_MAX;
  okay &= lf_get_snapshot_size(target, &required_bytes) == LF_OK &&
          required_bytes == LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES;
  memcpy(variant, rom, sizeof(variant));
  variant[0x0147U] = 0x19U; /* Unsupported MBC5 RAM topology. */
  repair_header_checksum(variant);
  const lf_load_request refused_request = {
      .struct_size = sizeof(refused_request),
      .content_data = variant,
      .content_size_bytes = sizeof(variant),
  };
  load_result = (lf_load_result){.struct_size = sizeof(load_result)};
  okay &= lf_load(target, &refused_request, &load_result) == LF_UNSUPPORTED &&
          load_result.loaded == 1U &&
          lf_get_snapshot_size(target, &required_bytes) == LF_OK &&
          required_bytes == LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES &&
          lf_capture_snapshot(target, snapshot,
                              LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES) ==
              LF_OK;
  const lf_status preadvance_empty_restore = lf_restore_snapshot(
      target, snapshot, LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES);
  const lf_status preadvance_empty_recapture = lf_capture_snapshot(
      target, short_span + 1U, LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES);
  const int preadvance_empty_match =
      memcmp(snapshot, short_span + 1U,
             LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES) == 0;
  if (preadvance_empty_restore != LF_OK ||
      preadvance_empty_recapture != LF_OK || !preadvance_empty_match) {
    (void)fprintf(stderr,
                  "snapshot_preadvance_empty_detail: restore=%d recapture=%d equal=%d\n",
                  (int)preadvance_empty_restore,
                  (int)preadvance_empty_recapture,
                  preadvance_empty_match);
    okay = 0;
  }
  memset(preadvance_media, UINT8_C(0x3C), sizeof(preadvance_media));
  const int preadvance_instance_open =
      open_session(rom, sizeof(rom), &preadvance_instance);
  const lf_status preadvance_import =
      preadvance_instance_open
          ? lf_import_media(preadvance_instance,
                            LF_GABBABOY_EXPECTED_BATTERY_ID,
                            preadvance_media, sizeof(preadvance_media))
          : LF_INVALID_ARGUMENT;
  const lf_status preadvance_media_capture =
      preadvance_import == LF_OK
          ? lf_capture_snapshot(preadvance_instance, snapshot,
                                LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES)
          : LF_INVALID_ARGUMENT;
  const lf_status preadvance_media_restore =
      preadvance_media_capture == LF_OK
          ? lf_restore_snapshot(preadvance_instance, snapshot,
                                LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES)
          : LF_INVALID_ARGUMENT;
  const lf_status preadvance_media_recapture =
      preadvance_media_restore == LF_OK
          ? lf_capture_snapshot(preadvance_instance, exact_span + 1U,
                                LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES)
          : LF_INVALID_ARGUMENT;
  const int preadvance_media_match =
      preadvance_media_recapture == LF_OK &&
      memcmp(snapshot, exact_span + 1U,
             LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES) == 0;
  if (preadvance_import != LF_OK || preadvance_media_capture != LF_OK ||
      preadvance_media_restore != LF_OK ||
      preadvance_media_recapture != LF_OK || !preadvance_media_match) {
    (void)fprintf(stderr,
                  "snapshot_preadvance_media_detail: open=%d import=%d capture=%d restore=%d recapture=%d equal=%d\n",
                  preadvance_instance_open, (int)preadvance_import,
                  (int)preadvance_media_capture,
                  (int)preadvance_media_restore,
                  (int)preadvance_media_recapture,
                  preadvance_media_match);
    okay = 0;
  }
  (void)lf_destroy(&preadvance_instance);

  okay &= battery_advance_frame(target, 1U) &&
          battery_advance_frame(control, 1U) &&
          battery_advance_frame(target, 2U) &&
          battery_advance_frame(control, 2U) &&
          snapshot_media_matches(target,
                                 LF_GABBABOY_EXPECTED_SNAPSHOT_FRAME2_MEDIA_BYTE,
                                 &generation_after_two) &&
          snapshot_media_matches(control,
                                 LF_GABBABOY_EXPECTED_SNAPSHOT_FRAME2_MEDIA_BYTE,
                                 NULL);

  required_bytes = SIZE_MAX;
  okay &= lf_get_snapshot_size(target, &required_bytes) == LF_OK &&
          required_bytes == LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES &&
          snapshot_media_matches(target,
                                 LF_GABBABOY_EXPECTED_SNAPSHOT_FRAME2_MEDIA_BYTE,
                                 &generation_after_queries) &&
          generation_after_queries == generation_after_two;
  for (size_t repeat = 0U; repeat < 3U; ++repeat) {
    required_bytes = SIZE_MAX;
    okay &= lf_get_snapshot_size(target, &required_bytes) == LF_OK &&
            required_bytes == LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES &&
            snapshot_media_matches(
                target, LF_GABBABOY_EXPECTED_SNAPSHOT_FRAME2_MEDIA_BYTE,
                &generation_after_queries) &&
            generation_after_queries == generation_after_two;
  }

  uint8_t zero_capacity[3] = {UINT8_C(0xA5), UINT8_C(0xA5), UINT8_C(0xA5)};
  okay &= lf_capture_snapshot(target, zero_capacity + 1U, 0U) ==
              LF_BUFFER_TOO_SMALL &&
          zero_capacity[0] == UINT8_C(0xA5) &&
          zero_capacity[1] == UINT8_C(0xA5) &&
          zero_capacity[2] == UINT8_C(0xA5);
  memset(short_span, UINT8_C(0xA5),
         LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES + 2U);
  okay &= lf_capture_snapshot(
              target, short_span + 1U,
              LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES - 1U) ==
              LF_BUFFER_TOO_SMALL;
  for (size_t index = 0U;
       index < LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES + 2U; ++index) {
    okay &= short_span[index] == UINT8_C(0xA5);
  }

  memset(exact_span, UINT8_C(0xA5),
         LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES + 2U);
  okay &= lf_capture_snapshot(target, exact_span + 1U,
                              LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES) ==
          LF_OK;
  okay &= exact_span[0] == UINT8_C(0xA5) &&
          exact_span[LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES + 1U] ==
              UINT8_C(0xA5);
  memcpy(snapshot, exact_span + 1U,
         LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES);

  memset(plus_span, UINT8_C(0xA5),
         LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES + 3U);
  okay &= lf_capture_snapshot(
              target, plus_span + 1U,
              LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES + 1U) == LF_OK &&
          memcmp(plus_span + 1U, snapshot,
                 LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES) == 0 &&
          plus_span[0] == UINT8_C(0xA5) &&
          plus_span[LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES + 1U] ==
              UINT8_C(0xA5) &&
          plus_span[LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES + 2U] ==
              UINT8_C(0xA5) &&
          snapshot_media_matches(
              target, LF_GABBABOY_EXPECTED_SNAPSHOT_FRAME2_MEDIA_BYTE,
              &generation_after_queries) &&
          generation_after_queries == generation_after_two;

  const lf_run_request zero_work = {
      .struct_size = sizeof(zero_work),
      .work_units = 0U,
      .video_data = NULL,
      .audio_data = NULL,
  };
  lf_run_result target_zero = {.struct_size = sizeof(target_zero)};
  lf_run_result control_zero = {.struct_size = sizeof(control_zero)};
  okay &= lf_advance(target, &zero_work, &target_zero) == LF_OK &&
          lf_advance(control, &zero_work, &control_zero) == LF_OK &&
          target_zero.cumulative_units == 2U &&
          control_zero.cumulative_units == 2U &&
          target_zero.actual_units == 0U && control_zero.actual_units == 0U &&
          target_zero.stop_reason == LF_STOP_BUDGET_REACHED &&
          control_zero.stop_reason == LF_STOP_BUDGET_REACHED;

  /* The independent control never captures or queries. Its next frame must
   * match the target after all zero-work snapshot operations. */
  okay &= snapshot_advance_pair(
      target, control, 3U, 0U,
      LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_AUDIO_FRAMES,
      SNAPSHOT_IMAGE_BASE) &&
      snapshot_media_matches(
          target, LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_FRAME3_MEDIA_BYTE,
          &target_generation_after_three) &&
      snapshot_media_matches(
          control, LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_FRAME3_MEDIA_BYTE,
          &control_generation_after_three) &&
      target_generation_after_three == control_generation_after_three;

  /* Rebuild an independent frame-2 control so both receivers compare the
   * same post-restore operation. */
  load_result = (lf_load_result){.struct_size = sizeof(load_result)};
  okay &= lf_load(control, &selected_request, &load_result) == LF_OK &&
          load_result.loaded == 1U && battery_advance_frame(control, 1U) &&
          battery_advance_frame(control, 2U) &&
          snapshot_media_matches(
              control, LF_GABBABOY_EXPECTED_SNAPSHOT_FRAME2_MEDIA_BYTE,
              NULL);

  /* Restore a matching checkpoint, overwrite its complete caller storage,
   * then continue. No adapter state may retain the caller's snapshot span. */
  okay &= lf_restore_snapshot(target, snapshot,
                              LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES) ==
              LF_OK &&
          snapshot_media_matches(
              target, LF_GABBABOY_EXPECTED_SNAPSHOT_FRAME2_MEDIA_BYTE,
              &generation_after_queries);
  memset(snapshot, UINT8_C(0xCD),
         LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES);
  okay &= snapshot_advance_pair(
      target, control, 3U, 0U,
      LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_AUDIO_FRAMES,
      SNAPSHOT_IMAGE_BASE) &&
      snapshot_media_matches(
          target, LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_FRAME3_MEDIA_BYTE,
          &target_generation_after_three) &&
      snapshot_media_matches(
          control, LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_FRAME3_MEDIA_BYTE,
          &control_generation_after_three) &&
      target_generation_after_three == generation_after_two + 3U &&
      control_generation_after_three == generation_after_two + 1U;

  if (okay != 0) {
    okay = snapshot_replay_pending_and_delivered_input() &&
           snapshot_replay_stopped_wait_and_wake();
  }

  /* The selected MBC1 behavior must not leak to same-sized ROM-only, MBC5,
   * or CGB instances. The generated MBC1 control remains the sole snapshot
   * route. */
  if (okay != 0) {
    okay = snapshot_unsupported_routes(snapshot,
                                       LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES);
  }

  free(snapshot);
  free(short_span);
  free(exact_span);
  free(plus_span);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  if (!okay) {
    return fail("snapshot-capture assertion: exact bounds, zero-work, independent continuation, or unsupported route differed");
  }
  (void)puts("gabbaboy_source_snapshot_capture: size=197880 native=197368 preadvance=empty-and-imported-media-self-restore bounds=0,minus1,exact,plus1 zero-work=control-media-preserved caller-storage=overwritten result=pass");
  return EXIT_SUCCESS;
}

enum {
  SNAPSHOT_TEST_HEADER_BYTES = 512U,
  SNAPSHOT_TEST_CHECKSUM_OFFSET = 32U,
  SNAPSHOT_TEST_CHECKSUM_BYTES = 32U,
  SNAPSHOT_TEST_NATIVE_HEADER_BYTES = 64U,
  SNAPSHOT_TEST_CONTENT_SIZE_OFFSET = 352U,
  SNAPSHOT_TEST_CONTENT_DIGEST_OFFSET = 360U,
  SNAPSHOT_TEST_CUMULATIVE_OFFSET = 392U,
  SNAPSHOT_TEST_INSTRUCTION_DEBT_OFFSET = 400U,
  SNAPSHOT_TEST_NATIVE_CLOCK_DELTA_OFFSET = 444U,
  SNAPSHOT_TEST_RESERVED_OFFSET = 452U,
  SNAPSHOT_TEST_LAST_FRAME_GENERATION_OFFSET = 408U,
  SNAPSHOT_TEST_LAST_FRAME_COMPLETION_OFFSET = 416U,
  SNAPSHOT_TEST_STOPPED_WAIT_OFFSET = 424U,
  SNAPSHOT_TEST_PENDING_BUTTONS_OFFSET = 432U,
  SNAPSHOT_TEST_DELIVERED_BUTTONS_OFFSET = 436U,
  SNAPSHOT_TEST_FLAGS_OFFSET = 440U,
  SNAPSHOT_TEST_MAX_BYTES = 1024U * 1024U,
};

typedef enum snapshot_refusal_mutation {
  SNAPSHOT_MUTATE_NONE = 0,
  SNAPSHOT_MUTATE_MAGIC,
  SNAPSHOT_MUTATE_VERSION,
  SNAPSHOT_MUTATE_HEADER_SIZE,
  SNAPSHOT_MUTATE_RESERVED,
  SNAPSHOT_MUTATE_CHECKSUM,
  SNAPSHOT_MUTATE_HEADER_BOUNDARY,
  SNAPSHOT_MUTATE_NATIVE_BOUNDARY,
  SNAPSHOT_MUTATE_EXACT_MINUS_ONE,
  SNAPSHOT_MUTATE_TRAILING,
  SNAPSHOT_MUTATE_SUPPLIED_LIMIT,
  SNAPSHOT_MUTATE_DECLARED_TOTAL_LIMIT,
  SNAPSHOT_MUTATE_DECLARED_NATIVE_LIMIT,
  SNAPSHOT_MUTATE_TOTAL_OVERFLOW,
  SNAPSHOT_MUTATE_NATIVE_OVERFLOW,
  SNAPSHOT_MUTATE_IMPOSSIBLE_NATIVE,
  SNAPSHOT_MUTATE_LIBFUTURO_BUILD,
  SNAPSHOT_MUTATE_GABBABOY_RELEASE,
  SNAPSHOT_MUTATE_GABBABOY_SOURCE,
  SNAPSHOT_MUTATE_NATIVE_FORMAT,
  SNAPSHOT_MUTATE_NATIVE_BEHAVIOR,
  SNAPSHOT_MUTATE_ADAPTER_API,
  SNAPSHOT_MUTATE_ADAPTER_BEHAVIOR,
  SNAPSHOT_MUTATE_PROFILE,
  SNAPSHOT_MUTATE_CONFIGURATION,
  SNAPSHOT_MUTATE_OPTIONS,
  SNAPSHOT_MUTATE_CONTENT_SIZE,
  SNAPSHOT_MUTATE_CONTENT_DIGEST,
  SNAPSHOT_MUTATE_PENDING_BUTTONS,
  SNAPSHOT_MUTATE_DELIVERED_BUTTONS,
  SNAPSHOT_MUTATE_FLAGS,
  SNAPSHOT_MUTATE_STOPPED_FLAG_SET,
  SNAPSHOT_MUTATE_STOPPED_FLAG_CLEAR,
  SNAPSHOT_MUTATE_INSTRUCTION_DEBT,
  SNAPSHOT_MUTATE_IN_RANGE_INSTRUCTION_DEBT,
  SNAPSHOT_MUTATE_CUMULATIVE_FRAMES,
  SNAPSHOT_MUTATE_FRAME_HISTORY,
  SNAPSHOT_MUTATE_FRAME_TIME,
  SNAPSHOT_MUTATE_FRAME_TIME_INCONSISTENT,
  SNAPSHOT_MUTATE_STOPPED_TIME,
  SNAPSHOT_MUTATE_STOPPED_WAIT_INCONSISTENT,
  SNAPSHOT_MUTATE_STOPPED_WAIT_DECREMENT,
  SNAPSHOT_MUTATE_STOPPED_WAIT_WITHOUT_STOP,
  SNAPSHOT_MUTATE_NATIVE_CRC,
  SNAPSHOT_MUTATE_NATIVE_DOMAIN,
  SNAPSHOT_MUTATE_VALID_ALTERNATE_CONTENT,
} snapshot_refusal_mutation;

typedef struct snapshot_refusal_vector {
  const char *name;
  snapshot_refusal_mutation mutation;
  lf_status expected_status;
  unsigned int baseline;
} snapshot_refusal_vector;

static const char *snapshot_oracle_negative_kind;
static const char *snapshot_refusals_fail_kind;
static const char *snapshot_refusal_current_vector;
static int snapshot_oracle_continuation_reached;

static void snapshot_test_put_u32(uint8_t *bytes, uint32_t value) {
  for (size_t index = 0U; index < 4U; ++index) {
    bytes[index] = (uint8_t)(value >> (unsigned int)(index * 8U));
  }
}

static uint32_t snapshot_test_get_u32(const uint8_t *bytes) {
  return (uint32_t)bytes[0] | ((uint32_t)bytes[1] << 8U) |
         ((uint32_t)bytes[2] << 16U) | ((uint32_t)bytes[3] << 24U);
}

static void snapshot_test_put_u64(uint8_t *bytes, uint64_t value) {
  for (size_t index = 0U; index < 8U; ++index) {
    bytes[index] = (uint8_t)(value >> (unsigned int)(index * 8U));
  }
}

static uint64_t snapshot_test_get_u64(const uint8_t *bytes) {
  uint64_t value = 0U;
  for (size_t index = 0U; index < 8U; ++index) {
    value |= (uint64_t)bytes[index] << (unsigned int)(index * 8U);
  }
  return value;
}

static int snapshot_test_repair_outer_checksum(uint8_t *snapshot,
                                               size_t snapshot_bytes);
static int snapshot_test_repair_native_crc(uint8_t *snapshot,
                                           size_t snapshot_bytes);

static int snapshot_test_set_stopped_clock_ceiling(uint8_t *snapshot,
                                                   size_t snapshot_bytes) {
  enum {
    /* Pinned GabbaBoy 0.5.0 GBBS v1 time_half_dots body offset 319155 for
     * 128 KiB cartridge RAM, reduced by 122880 for the selected 8 KiB RAM. */
    SNAPSHOT_TEST_NATIVE_TIME_OFFSET = 196339U,
    SNAPSHOT_TEST_POSITIVE_ADVANCE_FLAG = 1U,
    SNAPSHOT_TEST_HAS_FRAME_FLAG = 2U,
    SNAPSHOT_TEST_STOPPED_FLAG = 4U,
  };
  const uint64_t time_limit = UINT64_C(1) << 62U;
  uint8_t *native = NULL;
  uint64_t old_clock = 0U;
  uint64_t old_wait = 0U;
  uint32_t flags = 0U;
  if (snapshot == NULL || snapshot_bytes !=
                              LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES ||
      snapshot_bytes < SNAPSHOT_TEST_HEADER_BYTES +
                           SNAPSHOT_TEST_NATIVE_TIME_OFFSET + 8U) {
    return 0;
  }
  native = snapshot + SNAPSHOT_TEST_HEADER_BYTES;
  flags = snapshot_test_get_u32(snapshot + SNAPSHOT_TEST_FLAGS_OFFSET);
  old_clock = snapshot_test_get_u64(
      snapshot + SNAPSHOT_TEST_NATIVE_CLOCK_DELTA_OFFSET);
  old_wait = snapshot_test_get_u64(snapshot + SNAPSHOT_TEST_STOPPED_WAIT_OFFSET);
  if ((flags & SNAPSHOT_TEST_POSITIVE_ADVANCE_FLAG) == 0U ||
      (flags & SNAPSHOT_TEST_HAS_FRAME_FLAG) != 0U ||
      (flags & SNAPSHOT_TEST_STOPPED_FLAG) == 0U ||
      snapshot_test_get_u64(snapshot + SNAPSHOT_TEST_CUMULATIVE_OFFSET) != 0U ||
      snapshot_test_get_u64(snapshot + SNAPSHOT_TEST_INSTRUCTION_DEBT_OFFSET) !=
          0U ||
      old_clock < old_wait || old_clock >= time_limit) {
    return 0;
  }
  /* For this no-frame snapshot the prior delta equals native clock. Preserve
   * the measured STOP-entry time while extending its wait to the core limit. */
  snapshot_test_put_u64(
      native + SNAPSHOT_TEST_NATIVE_TIME_OFFSET, time_limit);
  snapshot_test_put_u64(snapshot + SNAPSHOT_TEST_STOPPED_WAIT_OFFSET,
                        time_limit - (old_clock - old_wait));
  snapshot_test_put_u64(snapshot + SNAPSHOT_TEST_NATIVE_CLOCK_DELTA_OFFSET,
                        time_limit);
  return snapshot_test_repair_native_crc(snapshot, snapshot_bytes) &&
         snapshot_test_repair_outer_checksum(snapshot, snapshot_bytes);
}

static int snapshot_test_hash(const uint8_t *bytes, size_t byte_count,
                              uint8_t digest[32]) {
  return lf_nesturbator_save_fixture_sha256(bytes, byte_count, digest);
}

/* The consumer independently hashes every envelope byte except the checksum
 * field, matching the public wire contract without using the adapter codec. */
static int snapshot_test_repair_outer_checksum(uint8_t *snapshot,
                                               size_t snapshot_bytes) {
  uint8_t *digest_input = NULL;
  uint8_t digest[32];
  const size_t input_bytes = snapshot_bytes - SNAPSHOT_TEST_CHECKSUM_BYTES;
  if (snapshot == NULL || snapshot_bytes < SNAPSHOT_TEST_HEADER_BYTES) {
    return 0;
  }
  digest_input = (uint8_t *)malloc(input_bytes);
  if (digest_input == NULL) {
    return 0;
  }
  memcpy(digest_input, snapshot, SNAPSHOT_TEST_CHECKSUM_OFFSET);
  memcpy(digest_input + SNAPSHOT_TEST_CHECKSUM_OFFSET,
         snapshot + SNAPSHOT_TEST_CHECKSUM_OFFSET +
             SNAPSHOT_TEST_CHECKSUM_BYTES,
         SNAPSHOT_TEST_HEADER_BYTES - SNAPSHOT_TEST_CHECKSUM_OFFSET -
             SNAPSHOT_TEST_CHECKSUM_BYTES);
  memcpy(digest_input + SNAPSHOT_TEST_HEADER_BYTES -
             SNAPSHOT_TEST_CHECKSUM_BYTES,
         snapshot + SNAPSHOT_TEST_HEADER_BYTES,
         snapshot_bytes - SNAPSHOT_TEST_HEADER_BYTES);
  const int okay = snapshot_test_hash(digest_input, input_bytes, digest);
  free(digest_input);
  if (!okay) {
    return 0;
  }
  memcpy(snapshot + SNAPSHOT_TEST_CHECKSUM_OFFSET, digest, sizeof(digest));
  return 1;
}

static uint32_t snapshot_test_crc32_update(uint32_t crc, const uint8_t *bytes,
                                           size_t byte_count) {
  for (size_t index = 0U; index < byte_count; ++index) {
    crc ^= bytes[index];
    for (unsigned int bit = 0U; bit < 8U; ++bit) {
      crc = (crc >> 1U) ^ ((crc & 1U) != 0U
                              ? UINT32_C(0xEDB88320)
                              : UINT32_C(0));
    }
  }
  return crc;
}

static uint32_t snapshot_test_crc32(const uint8_t *native,
                                    size_t native_bytes) {
  uint32_t crc = snapshot_test_crc32_update(UINT32_MAX, native, 60U);
  crc = snapshot_test_crc32_update(
      crc, native + SNAPSHOT_TEST_NATIVE_HEADER_BYTES,
      native_bytes - SNAPSHOT_TEST_NATIVE_HEADER_BYTES);
  return crc ^ UINT32_MAX;
}

static int snapshot_test_repair_native_crc(uint8_t *snapshot,
                                           size_t snapshot_bytes) {
  uint8_t *native = NULL;
  const size_t native_bytes = snapshot_bytes - SNAPSHOT_TEST_HEADER_BYTES;
  if (snapshot == NULL || snapshot_bytes <
                              SNAPSHOT_TEST_HEADER_BYTES +
                                  SNAPSHOT_TEST_NATIVE_HEADER_BYTES) {
    return 0;
  }
  native = snapshot + SNAPSHOT_TEST_HEADER_BYTES;
  snapshot_test_put_u32(native + 60U, 0U);
  snapshot_test_put_u32(native + 60U,
                        snapshot_test_crc32(native, native_bytes));
  return 1;
}

static int snapshot_test_media_is_erased(lf_instance *instance,
                                         uint64_t expected_generation) {
  uint8_t media[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  if (lf_copy_media(instance, media, sizeof(media), &info) != LF_OK ||
      info.identity == NULL ||
      strcmp(info.identity, LF_GABBABOY_EXPECTED_BATTERY_ID) != 0 ||
      info.extent_bytes != sizeof(media)) {
    return 0;
  }
  if (snapshot_oracle_continuation_reached != 0 &&
      snapshot_oracle_negative_kind != NULL &&
      snapshot_refusal_current_vector != NULL &&
      strcmp(snapshot_refusal_current_vector, "wrong-magic") == 0 &&
      strcmp(snapshot_oracle_negative_kind, "generation") == 0 &&
      info.guest_generation != 1U) {
    (void)fprintf(stderr,
                  "snapshot_oracle_mismatch: kind=generation vector=%s measured=%llu expected=1\n",
                  snapshot_refusal_current_vector,
                  (unsigned long long)info.guest_generation);
    return 0;
  }
  if (info.guest_generation != expected_generation) {
    return 0;
  }
  for (size_t index = 0U; index < sizeof(media); ++index) {
    const uint8_t expected =
        snapshot_oracle_continuation_reached != 0 &&
                snapshot_oracle_negative_kind != NULL &&
                snapshot_refusal_current_vector != NULL &&
                strcmp(snapshot_refusal_current_vector, "wrong-magic") == 0 &&
                strcmp(snapshot_oracle_negative_kind, "media-tail") == 0 &&
                index + 1U == sizeof(media)
            ? UINT8_C(0xFE)
            : UINT8_C(0xFF);
    if (media[index] != expected) {
      if (expected != UINT8_C(0xFF)) {
        (void)fprintf(stderr,
                      "snapshot_oracle_mismatch: kind=media-tail vector=%s measured=%u expected=%u\n",
                      snapshot_refusal_current_vector,
                      (unsigned)media[index], (unsigned)expected);
      }
      return 0;
    }
  }
  return 1;
}

static int snapshot_test_zero_work(lf_instance *instance,
                                   lf_run_result *result_out) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 0U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_CAPACITY,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  if (instance == NULL ||
      lf_advance(instance, &request, &result) != LF_OK ||
      result.actual_units != 0U || result.video_valid != 0U ||
      result.audio_valid != 0U ||
      (result.stop_reason != LF_STOP_BUDGET_REACHED &&
       result.stop_reason != LF_STOP_CORE_HALTED)) {
    return 0;
  }
  for (size_t index = 0U; index < sizeof(video); ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  if (result_out != NULL) {
    *result_out = result;
  }
  return 1;
}

static int snapshot_test_run_results_equal(const lf_run_result *left,
                                           const lf_run_result *right) {
  return left != NULL && right != NULL &&
         left->struct_size == right->struct_size &&
         left->requested_units == right->requested_units &&
         left->actual_units == right->actual_units &&
         left->overshoot_units == right->overshoot_units &&
         left->sampled_buttons == right->sampled_buttons &&
         left->video_valid == right->video_valid &&
         left->audio_valid == right->audio_valid &&
         left->cumulative_units == right->cumulative_units &&
         left->core_ticks_valid == right->core_ticks_valid &&
         left->cumulative_core_ticks == right->cumulative_core_ticks &&
         left->time_unit == right->time_unit &&
         left->core_tick_time_unit == right->core_tick_time_unit &&
         left->stop_reason == right->stop_reason &&
         left->video_format == right->video_format &&
         left->audio_encoding == right->audio_encoding &&
         left->audio_layout == right->audio_layout &&
         left->video_width == right->video_width &&
         left->video_height == right->video_height &&
         left->audio_rate_numerator == right->audio_rate_numerator &&
         left->audio_rate_denominator == right->audio_rate_denominator &&
         left->audio_channels == right->audio_channels &&
         left->video_stride_bytes == right->video_stride_bytes &&
         left->video_extent_bytes == right->video_extent_bytes &&
         left->audio_produced_samples == right->audio_produced_samples;
}

static int snapshot_test_capture(lf_instance *instance, uint8_t *snapshot,
                                 size_t snapshot_bytes) {
  size_t actual_bytes = SIZE_MAX;
  return lf_get_snapshot_size(instance, &actual_bytes) == LF_OK &&
         actual_bytes == snapshot_bytes &&
         lf_capture_snapshot(instance, snapshot, snapshot_bytes) == LF_OK;
}

static int snapshot_test_advance_literal_pair(lf_instance *target,
                                              lf_instance *control,
                                              uint64_t frame,
                                              uint32_t buttons,
                                              size_t audio_frames,
                                              int image_kind) {
  uint8_t target_video[VIDEO_STORAGE_BYTES];
  uint8_t control_video[VIDEO_STORAGE_BYTES];
  int16_t target_audio[AUDIO_STORAGE_SAMPLES];
  int16_t control_audio[AUDIO_STORAGE_SAMPLES];
  lf_run_result target_result = {.struct_size = sizeof(target_result)};
  lf_run_result control_result = {.struct_size = sizeof(control_result)};
  reset_io(target_video, target_audio);
  reset_io(control_video, control_audio);
  const lf_status target_status = advance_with_limits(
      target, 1U, target_video, VIDEO_CAPACITY, VIDEO_STRIDE, target_audio,
      AUDIO_CAPACITY_SAMPLES, &target_result);
  const lf_status control_status = advance_with_limits(
      control, 1U, control_video, VIDEO_CAPACITY, VIDEO_STRIDE, control_audio,
      AUDIO_CAPACITY_SAMPLES, &control_result);
  const int image_matches =
      snapshot_frame_image_matches(target_video, image_kind);
  const int measurements_valid =
      target_status == LF_OK && control_status == LF_OK &&
      target_result.actual_units == 1U && control_result.actual_units == 1U &&
      target_result.cumulative_units == frame &&
      control_result.cumulative_units == frame &&
      target_result.stop_reason == LF_STOP_BUDGET_REACHED &&
      control_result.stop_reason == LF_STOP_BUDGET_REACHED &&
      target_result.sampled_buttons == buttons &&
      control_result.sampled_buttons == buttons &&
      target_result.video_valid == 1U && control_result.video_valid == 1U &&
      target_result.audio_valid == 1U && control_result.audio_valid == 1U &&
      target_result.video_format == LF_VIDEO_INDEX8 &&
      control_result.video_format == LF_VIDEO_INDEX8 &&
      target_result.video_extent_bytes == VIDEO_REQUIRED_EXTENT &&
      control_result.video_extent_bytes == VIDEO_REQUIRED_EXTENT &&
      target_result.audio_produced_samples == audio_frames * 2U &&
      control_result.audio_produced_samples == audio_frames * 2U &&
      memcmp(target_video, control_video, sizeof(target_video)) == 0 &&
      memcmp(target_audio, control_audio, sizeof(target_audio)) == 0 &&
      image_matches;
  if (measurements_valid == 0) {
    (void)fprintf(stderr,
                  "snapshot_continuation_detail: status=%d,%d frame=%llu,%llu expected=%llu stop=%d,%d buttons=%u,%u expected-buttons=%u video=%u,%u format=%d,%d extent=%zu,%zu samples=%zu,%zu expected-samples=%zu literal-audio=%d,%d equal-video=%d equal-audio=%d literal-image=%d\n",
                  (int)target_status, (int)control_status,
                  (unsigned long long)target_result.cumulative_units,
                  (unsigned long long)control_result.cumulative_units,
                  (unsigned long long)frame,
                  (int)target_result.stop_reason,
                  (int)control_result.stop_reason,
                  (unsigned)target_result.sampled_buttons,
                  (unsigned)control_result.sampled_buttons, (unsigned)buttons,
                  (unsigned)target_result.video_valid,
                  (unsigned)control_result.video_valid,
                  (int)target_result.video_format,
                  (int)control_result.video_format,
                  target_result.video_extent_bytes,
                  control_result.video_extent_bytes,
                  target_result.audio_produced_samples,
                  control_result.audio_produced_samples, audio_frames * 2U,
                  (int)target_audio[14], (int)control_audio[14],
                  memcmp(target_video, control_video,
                         sizeof(target_video)) == 0,
                  memcmp(target_audio, control_audio,
                         sizeof(target_audio)) == 0,
                  image_matches);
    return 0;
  }
  if (snapshot_oracle_negative_kind != NULL &&
      snapshot_refusal_current_vector != NULL &&
      strcmp(snapshot_refusal_current_vector, "wrong-magic") == 0) {
    if (strcmp(snapshot_oracle_negative_kind, "progress") == 0 &&
        frame == 1U && target_result.cumulative_units != frame + 1U) {
      (void)fprintf(stderr,
                    "snapshot_oracle_mismatch: kind=progress vector=%s measured=%llu expected=%llu\n",
                    snapshot_refusal_current_vector,
                    (unsigned long long)target_result.cumulative_units,
                    (unsigned long long)(frame + 1U));
      return 0;
    }
    if (strcmp(snapshot_oracle_negative_kind, "input") == 0 && frame == 1U &&
        target_result.sampled_buttons != (buttons ^ UINT32_C(1))) {
      (void)fprintf(stderr,
                    "snapshot_oracle_mismatch: kind=input vector=%s measured=%u expected=%u\n",
                    snapshot_refusal_current_vector,
                    (unsigned)target_result.sampled_buttons,
                    (unsigned)(buttons ^ UINT32_C(1)));
      return 0;
    }
    if (strcmp(snapshot_oracle_negative_kind, "audio") == 0 && frame == 1U &&
        target_result.audio_produced_samples != audio_frames * 2U + 2U) {
      (void)fprintf(stderr,
                    "snapshot_oracle_mismatch: kind=audio vector=%s measured=%zu expected=%zu\n",
                    snapshot_refusal_current_vector,
                    target_result.audio_produced_samples, audio_frames * 2U +
                                                               2U);
      return 0;
    }
    if (strcmp(snapshot_oracle_negative_kind, "video") == 0 &&
        image_kind == SNAPSHOT_IMAGE_INPUT_A &&
        !snapshot_frame_image_matches(target_video, SNAPSHOT_IMAGE_BLANK)) {
      (void)fprintf(stderr,
                    "snapshot_oracle_mismatch: kind=video vector=%s measured=literal-input expected=literal-blank\n",
                    snapshot_refusal_current_vector);
      return 0;
    }
  }
  return 1;
}

static int snapshot_test_advance_vblank_pair(lf_instance *target,
                                             lf_instance *control,
                                             uint64_t frame,
                                             lf_stop_reason stop_reason) {
  uint8_t target_video[VIDEO_STORAGE_BYTES];
  uint8_t control_video[VIDEO_STORAGE_BYTES];
  int16_t target_audio[AUDIO_STORAGE_SAMPLES];
  int16_t control_audio[AUDIO_STORAGE_SAMPLES];
  lf_run_result target_result = {.struct_size = sizeof(target_result)};
  lf_run_result control_result = {.struct_size = sizeof(control_result)};
  reset_io(target_video, target_audio);
  reset_io(control_video, control_audio);
  const lf_status target_status = advance_with_limits(
      target, 1U, target_video, VIDEO_CAPACITY, VIDEO_STRIDE, target_audio,
      AUDIO_CAPACITY_SAMPLES, &target_result);
  const lf_status control_status = advance_with_limits(
      control, 1U, control_video, VIDEO_CAPACITY, VIDEO_STRIDE, control_audio,
      AUDIO_CAPACITY_SAMPLES, &control_result);
  if (target_status != LF_OK || control_status != LF_OK ||
      target_result.requested_units != 1U ||
      control_result.requested_units != 1U ||
      target_result.actual_units != 1U || control_result.actual_units != 1U ||
      target_result.overshoot_units != 0U ||
      control_result.overshoot_units != 0U ||
      target_result.cumulative_units != frame ||
      control_result.cumulative_units != frame ||
      target_result.sampled_buttons != 0U ||
      control_result.sampled_buttons != 0U ||
      target_result.video_valid != 1U || control_result.video_valid != 1U ||
      target_result.audio_valid != 1U || control_result.audio_valid != 1U ||
      target_result.stop_reason != stop_reason ||
      control_result.stop_reason != stop_reason ||
      target_result.video_format != LF_VIDEO_INDEX8 ||
      control_result.video_format != LF_VIDEO_INDEX8 ||
      target_result.video_extent_bytes != VIDEO_REQUIRED_EXTENT ||
      control_result.video_extent_bytes != VIDEO_REQUIRED_EXTENT ||
      target_result.audio_produced_samples == 0U ||
      target_result.audio_produced_samples > AUDIO_CAPACITY_SAMPLES ||
      target_result.audio_produced_samples % 2U != 0U ||
      target_result.audio_produced_samples !=
          control_result.audio_produced_samples ||
      !snapshot_test_run_results_equal(&target_result, &control_result) ||
      memcmp(target_video, control_video, sizeof(target_video)) != 0 ||
      memcmp(target_audio, control_audio, sizeof(target_audio)) != 0) {
    (void)fprintf(stderr,
                  "snapshot_vblank_stop_detail: status=%d,%d frame=%llu,%llu expected=%llu stop=%d,%d expected-stop=%d samples=%zu,%zu\n",
                  (int)target_status, (int)control_status,
                  (unsigned long long)target_result.cumulative_units,
                  (unsigned long long)control_result.cumulative_units,
                  (unsigned long long)frame,
                  (int)target_result.stop_reason,
                  (int)control_result.stop_reason, (int)stop_reason,
                  target_result.audio_produced_samples,
                  control_result.audio_produced_samples);
    return 0;
  }
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = LF_GABBABOY_EXPECTED_FRAME_WIDTH;
         column < VIDEO_STRIDE; ++column) {
      if (target_video[row * (size_t)VIDEO_STRIDE + column] !=
          VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t index = VIDEO_REQUIRED_EXTENT;
       index < sizeof(target_video); ++index) {
    if (target_video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = target_result.audio_produced_samples;
       index < AUDIO_CAPACITY_SAMPLES; ++index) {
    if (target_audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = AUDIO_CAPACITY_SAMPLES;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (target_audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int snapshot_test_apply_mutation(uint8_t *snapshot,
                                        size_t snapshot_bytes,
                                        snapshot_refusal_mutation mutation,
                                        size_t *extent_out,
                                        int *repair_outer_out,
                                        int *repair_native_out) {
  *extent_out = snapshot_bytes;
  *repair_outer_out = 1;
  *repair_native_out = 0;
  switch (mutation) {
    case SNAPSHOT_MUTATE_NONE:
      break;
    case SNAPSHOT_MUTATE_MAGIC:
      snapshot[0] ^= UINT8_C(1);
      *repair_outer_out = 0;
      break;
    case SNAPSHOT_MUTATE_VERSION:
      snapshot_test_put_u32(snapshot + 8U, 2U);
      break;
    case SNAPSHOT_MUTATE_HEADER_SIZE:
      snapshot_test_put_u32(snapshot + 12U, 511U);
      break;
    case SNAPSHOT_MUTATE_RESERVED:
      snapshot[SNAPSHOT_TEST_RESERVED_OFFSET] = 1U;
      break;
    case SNAPSHOT_MUTATE_CHECKSUM:
      snapshot[SNAPSHOT_TEST_CHECKSUM_OFFSET] ^= UINT8_C(1);
      *repair_outer_out = 0;
      break;
    case SNAPSHOT_MUTATE_HEADER_BOUNDARY:
      *extent_out = SNAPSHOT_TEST_HEADER_BYTES;
      *repair_outer_out = 0;
      break;
    case SNAPSHOT_MUTATE_NATIVE_BOUNDARY:
      *extent_out = SNAPSHOT_TEST_HEADER_BYTES + 1U;
      *repair_outer_out = 0;
      break;
    case SNAPSHOT_MUTATE_EXACT_MINUS_ONE:
      *extent_out = snapshot_bytes - 1U;
      *repair_outer_out = 0;
      break;
    case SNAPSHOT_MUTATE_TRAILING:
      snapshot[snapshot_bytes] = UINT8_C(0xD7);
      *extent_out = snapshot_bytes + 1U;
      *repair_outer_out = 0;
      break;
    case SNAPSHOT_MUTATE_SUPPLIED_LIMIT:
      *extent_out = SNAPSHOT_TEST_MAX_BYTES + 1U;
      *repair_outer_out = 0;
      break;
    case SNAPSHOT_MUTATE_DECLARED_TOTAL_LIMIT:
      snapshot_test_put_u64(snapshot + 16U, SNAPSHOT_TEST_MAX_BYTES + 1U);
      break;
    case SNAPSHOT_MUTATE_DECLARED_NATIVE_LIMIT:
      snapshot_test_put_u64(snapshot + 24U, SNAPSHOT_TEST_MAX_BYTES + 1U);
      break;
    case SNAPSHOT_MUTATE_TOTAL_OVERFLOW:
      snapshot_test_put_u64(snapshot + 16U, UINT64_MAX);
      break;
    case SNAPSHOT_MUTATE_NATIVE_OVERFLOW:
      snapshot_test_put_u64(snapshot + 24U, UINT64_MAX);
      break;
    case SNAPSHOT_MUTATE_IMPOSSIBLE_NATIVE:
      snapshot_test_put_u64(snapshot + 24U,
                            LF_GABBABOY_EXPECTED_SNAPSHOT_NATIVE_BYTES - 1U);
      break;
    case SNAPSHOT_MUTATE_LIBFUTURO_BUILD:
      snapshot[64U] ^= UINT8_C(1);
      break;
    case SNAPSHOT_MUTATE_GABBABOY_RELEASE:
      snapshot[144U] ^= UINT8_C(1);
      break;
    case SNAPSHOT_MUTATE_GABBABOY_SOURCE:
      snapshot[176U] ^= UINT8_C(1);
      break;
    case SNAPSHOT_MUTATE_NATIVE_FORMAT:
      snapshot_test_put_u32(snapshot + 240U, 1U); /* v0.3.0 label */
      break;
    case SNAPSHOT_MUTATE_NATIVE_BEHAVIOR:
      snapshot_test_put_u32(snapshot + 244U, 1U); /* v0.3.0 label */
      break;
    case SNAPSHOT_MUTATE_ADAPTER_API:
      snapshot_test_put_u32(snapshot + 248U, 2U);
      break;
    case SNAPSHOT_MUTATE_ADAPTER_BEHAVIOR:
      snapshot_test_put_u32(snapshot + 252U, 3U);
      break;
    case SNAPSHOT_MUTATE_PROFILE:
      snapshot[256U] ^= UINT8_C(1);
      break;
    case SNAPSHOT_MUTATE_CONFIGURATION:
      snapshot[288U] ^= UINT8_C(1);
      break;
    case SNAPSHOT_MUTATE_OPTIONS:
      snapshot[320U] ^= UINT8_C(1);
      break;
    case SNAPSHOT_MUTATE_CONTENT_SIZE:
      snapshot_test_put_u64(snapshot + SNAPSHOT_TEST_CONTENT_SIZE_OFFSET,
                            LF_GABBABOY_FIXTURE_ROM_BYTES - 1U);
      break;
    case SNAPSHOT_MUTATE_CONTENT_DIGEST:
      snapshot[SNAPSHOT_TEST_CONTENT_DIGEST_OFFSET] ^= UINT8_C(1);
      break;
    case SNAPSHOT_MUTATE_PENDING_BUTTONS:
      snapshot_test_put_u32(snapshot + SNAPSHOT_TEST_PENDING_BUTTONS_OFFSET,
                            UINT32_C(0x100));
      break;
    case SNAPSHOT_MUTATE_DELIVERED_BUTTONS:
      snapshot_test_put_u32(
          snapshot + SNAPSHOT_TEST_DELIVERED_BUTTONS_OFFSET,
          UINT32_C(0x100));
      break;
    case SNAPSHOT_MUTATE_FLAGS:
      snapshot_test_put_u32(snapshot + SNAPSHOT_TEST_FLAGS_OFFSET,
                            UINT32_C(8));
      break;
    case SNAPSHOT_MUTATE_STOPPED_FLAG_SET: {
      const size_t offset = SNAPSHOT_TEST_FLAGS_OFFSET;
      const uint32_t flags = snapshot_test_get_u32(snapshot + offset);
      snapshot_test_put_u32(snapshot + offset, flags | UINT32_C(4));
      break;
    }
    case SNAPSHOT_MUTATE_STOPPED_FLAG_CLEAR: {
      const size_t offset = SNAPSHOT_TEST_FLAGS_OFFSET;
      const uint32_t flags = snapshot_test_get_u32(snapshot + offset);
      snapshot_test_put_u32(snapshot + offset, flags & ~UINT32_C(4));
      break;
    }
    case SNAPSHOT_MUTATE_INSTRUCTION_DEBT:
      snapshot_test_put_u64(snapshot + SNAPSHOT_TEST_INSTRUCTION_DEBT_OFFSET,
                            UINT64_C(48));
      break;
    case SNAPSHOT_MUTATE_IN_RANGE_INSTRUCTION_DEBT: {
      const size_t offset = SNAPSHOT_TEST_INSTRUCTION_DEBT_OFFSET;
      const uint64_t value = snapshot_test_get_u64(snapshot + offset);
      snapshot_test_put_u64(snapshot + offset,
                            value == UINT64_C(47) ? UINT64_C(0)
                                                  : UINT64_C(47));
      break;
    }
    case SNAPSHOT_MUTATE_CUMULATIVE_FRAMES:
      snapshot_test_put_u64(snapshot + SNAPSHOT_TEST_CUMULATIVE_OFFSET,
                            (uint64_t)UINT32_MAX + UINT64_C(1));
      break;
    case SNAPSHOT_MUTATE_FRAME_HISTORY:
      snapshot_test_put_u64(
          snapshot + SNAPSHOT_TEST_LAST_FRAME_GENERATION_OFFSET, UINT64_C(1));
      break;
    case SNAPSHOT_MUTATE_FRAME_TIME:
      snapshot_test_put_u64(
          snapshot + SNAPSHOT_TEST_LAST_FRAME_COMPLETION_OFFSET,
          (UINT64_C(1) << 62U) + UINT64_C(1));
      break;
    case SNAPSHOT_MUTATE_FRAME_TIME_INCONSISTENT: {
      const size_t offset = SNAPSHOT_TEST_LAST_FRAME_COMPLETION_OFFSET;
      const uint64_t value = snapshot_test_get_u64(snapshot + offset);
      if (value > UINT64_MAX - UINT64_C(140448)) {
        return 0;
      }
      snapshot_test_put_u64(snapshot + offset, value + UINT64_C(140448));
      break;
    }
    case SNAPSHOT_MUTATE_STOPPED_TIME:
      snapshot_test_put_u64(snapshot + SNAPSHOT_TEST_STOPPED_WAIT_OFFSET,
                            (UINT64_C(1) << 62U) + UINT64_C(1));
      break;
    case SNAPSHOT_MUTATE_STOPPED_WAIT_INCONSISTENT: {
      const size_t offset = SNAPSHOT_TEST_STOPPED_WAIT_OFFSET;
      const uint64_t value = snapshot_test_get_u64(snapshot + offset);
      if (value > UINT64_MAX - UINT64_C(140448)) {
        return 0;
      }
      snapshot_test_put_u64(snapshot + offset, value + UINT64_C(140448));
      break;
    }
    case SNAPSHOT_MUTATE_STOPPED_WAIT_DECREMENT: {
      const size_t offset = SNAPSHOT_TEST_STOPPED_WAIT_OFFSET;
      const uint64_t value = snapshot_test_get_u64(snapshot + offset);
      if (value <= 1U) {
        return 0;
      }
      snapshot_test_put_u64(snapshot + offset, value - 1U);
      break;
    }
    case SNAPSHOT_MUTATE_STOPPED_WAIT_WITHOUT_STOP:
      snapshot_test_put_u64(snapshot + SNAPSHOT_TEST_STOPPED_WAIT_OFFSET,
                            UINT64_C(1));
      break;
    case SNAPSHOT_MUTATE_NATIVE_CRC:
      snapshot[SNAPSHOT_TEST_HEADER_BYTES + 64U] ^= UINT8_C(1);
      break;
    case SNAPSHOT_MUTATE_NATIVE_DOMAIN: {
      /* The pinned 198-descriptor ledger places cart.ram_enabled at body
       * offset 131075 with maximum cartridge RAM. For this 8192-byte RAM
       * route, subtract 131072-8192, then add the 64-byte GBBS header. */
      const size_t body_offset = 131075U - (131072U - 8192U);
      snapshot[SNAPSHOT_TEST_HEADER_BYTES +
               SNAPSHOT_TEST_NATIVE_HEADER_BYTES + body_offset] = 2U;
      *repair_native_out = 1;
      break;
    }
    case SNAPSHOT_MUTATE_VALID_ALTERNATE_CONTENT:
      return 1;
  }
  if (*repair_native_out != 0 &&
      !snapshot_test_repair_native_crc(snapshot, snapshot_bytes)) {
    return 0;
  }
  return *repair_outer_out == 0 ||
         snapshot_test_repair_outer_checksum(snapshot, snapshot_bytes);
}

static size_t snapshot_test_build_frame_stop_fixture(
    uint8_t *rom, size_t capacity) {
  static const uint8_t frame_stop_program[] = {
      0x3EU, 0x91U,             /* LCD on */
      0xE0U, 0x40U,
      0xF0U, 0x44U,             /* wait through first VBlank */
      0xFEU, 0x90U,
      0x20U, 0xFAU,
      0xF0U, 0x44U,             /* then stop on line 70 of the next frame */
      0xFEU, 0x46U,
      0x20U, 0xFAU,
      0x10U, 0x00U,             /* STOP */
      0x3EU, 0x91U, 0xE0U, 0x40U, /* resume with the established stop marker */
      0x00U, 0x00U, 0x00U, 0x00U,
      0x18U, 0xFEU,
  };
  const size_t rom_bytes =
      lf_build_gabbaboy_snapshot_stop_fixture(rom, capacity);
  if (rom_bytes != (size_t)LF_GABBABOY_FIXTURE_ROM_BYTES ||
      sizeof(frame_stop_program) > rom_bytes - 0x0185U) {
    return 0U;
  }
  memcpy(rom + 0x0185U, frame_stop_program, sizeof(frame_stop_program));
  return rom_bytes;
}

static size_t snapshot_test_build_vblank_stop_fixture(uint8_t *rom,
                                                      size_t capacity) {
  static const uint8_t vblank_stop_program[] = {
      0x3EU, 0x91U,             /* LCD on */
      0xE0U, 0x40U,
      0xF0U, 0x44U,             /* wait for the first VBlank */
      0xFEU, 0x90U,
      0x20U, 0xFAU,
      0xF0U, 0x44U,             /* leave that VBlank */
      0xFEU, 0x90U,
      0x28U, 0xFAU,
      0xF0U, 0x44U,             /* wait for the next VBlank */
      0xFEU, 0x90U,
      0x20U, 0xFAU,
      0x10U, 0x00U,             /* STOP just after publishing the frame */
      0x3EU, 0x91U, 0xE0U, 0x40U, /* resume with the established stop marker */
      0x00U, 0x00U, 0x00U, 0x00U,
      0x18U, 0xFEU,
  };
  const size_t rom_bytes =
      lf_build_gabbaboy_snapshot_stop_fixture(rom, capacity);
  if (rom_bytes != (size_t)LF_GABBABOY_FIXTURE_ROM_BYTES ||
      sizeof(vblank_stop_program) > rom_bytes - 0x0185U) {
    return 0U;
  }
  memcpy(rom + 0x0185U, vblank_stop_program, sizeof(vblank_stop_program));
  return rom_bytes;
}

static int snapshot_test_prepare_pair(unsigned int baseline,
                                     uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES],
                                     lf_instance **target_out,
                                     lf_instance **control_out) {
  size_t rom_bytes = 0U;
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  if (baseline == 2U) {
    rom_bytes = lf_build_gabbaboy_snapshot_stop_fixture(
        rom, LF_GABBABOY_FIXTURE_ROM_BYTES);
  } else if (baseline == 3U) {
    rom_bytes = snapshot_test_build_frame_stop_fixture(
        rom, LF_GABBABOY_FIXTURE_ROM_BYTES);
  } else {
    rom_bytes = lf_build_gabbaboy_snapshot_input_fixture(
        rom, LF_GABBABOY_FIXTURE_ROM_BYTES);
  }
  if (rom_bytes != LF_GABBABOY_FIXTURE_ROM_BYTES ||
      !open_session(rom, rom_bytes, &target) ||
      !open_session(rom, rom_bytes, &control)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return 0;
  }
  if (baseline == 1U) {
    if (!snapshot_set_buttons(target, 0U) ||
        !snapshot_set_buttons(control, 0U) ||
        !snapshot_test_advance_literal_pair(
            target, control, 1U, 0U, LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES,
            SNAPSHOT_IMAGE_NONE)) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      return 0;
    }
  } else if (baseline == 2U) {
    if (!snapshot_enter_stopped_wait(target) ||
        !snapshot_enter_stopped_wait(control)) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      return 0;
    }
  } else if (baseline == 3U) {
    if (!snapshot_set_buttons(target, 0U) ||
        !snapshot_set_buttons(control, 0U)) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      return 0;
    }
    if (!snapshot_test_advance_literal_pair(
            target, control, 1U, 0U,
            LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES, SNAPSHOT_IMAGE_NONE)) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      return 0;
    }
    if (!snapshot_enter_stopped_wait_after_frame(target, 1U)) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      return 0;
    }
    if (!snapshot_enter_stopped_wait_after_frame(control, 1U)) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      return 0;
    }
  }
  if (!snapshot_set_buttons(target, 1U) ||
      !snapshot_set_buttons(control, 1U) ||
      !snapshot_test_media_is_erased(target, 0U) ||
      !snapshot_test_media_is_erased(control, 0U)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return 0;
  }
  *target_out = target;
  *control_out = control;
  return 1;
}

static int snapshot_test_continue_pair(unsigned int baseline,
                                      lf_instance *target,
                                      lf_instance *control) {
  if (baseline == 3U || baseline == 4U) {
    uint8_t target_video[VIDEO_STORAGE_BYTES];
    uint8_t control_video[VIDEO_STORAGE_BYTES];
    int16_t target_audio[AUDIO_STORAGE_SAMPLES];
    int16_t control_audio[AUDIO_STORAGE_SAMPLES];
    lf_run_result target_result = {.struct_size = sizeof(target_result)};
    lf_run_result control_result = {.struct_size = sizeof(control_result)};
    const uint64_t stopped_frame = baseline == 3U ? 1U : 2U;
    return snapshot_stopped_wake_after_frame(
               target, stopped_frame, target_video, target_audio,
               &target_result) &&
           snapshot_stopped_wake_after_frame(
               control, stopped_frame, control_video, control_audio,
               &control_result) &&
           snapshot_test_run_results_equal(&target_result, &control_result) &&
           target_result.cumulative_units == stopped_frame + 1U &&
           control_result.cumulative_units == stopped_frame + 1U &&
           target_result.audio_produced_samples ==
               control_result.audio_produced_samples &&
           memcmp(target_video, control_video, sizeof(target_video)) == 0 &&
           memcmp(target_audio, control_audio, sizeof(target_audio)) == 0;
  }
  if (baseline == 2U) {
    uint8_t target_video[VIDEO_STORAGE_BYTES];
    uint8_t control_video[VIDEO_STORAGE_BYTES];
    int16_t target_audio[AUDIO_STORAGE_SAMPLES];
    int16_t control_audio[AUDIO_STORAGE_SAMPLES];
    lf_run_result target_result = {.struct_size = sizeof(target_result)};
    lf_run_result control_result = {.struct_size = sizeof(control_result)};
    if (!snapshot_stopped_wake(target, target_video, target_audio,
                               &target_result) ||
        !snapshot_stopped_wake(control, control_video, control_audio,
                               &control_result) ||
        target_result.actual_units != 1U ||
        control_result.actual_units != 1U ||
        target_result.sampled_buttons != 1U ||
        control_result.sampled_buttons != 1U ||
        target_result.audio_produced_samples !=
            LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U ||
        control_result.audio_produced_samples !=
            LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U ||
        memcmp(target_video, control_video, sizeof(target_video)) != 0 ||
        memcmp(target_audio, control_audio, sizeof(target_audio)) != 0 ||
        !lf_gabbaboy_frame_matches_after_stop(target_video, VIDEO_STRIDE)) {
      return 0;
    }
    return 1;
  }
  const uint64_t first_continuation_frame = baseline == 0U ? 1U : 2U;
  const size_t first_audio_frames =
      baseline == 0U ? LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES
                     : LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES;
  return snapshot_test_advance_literal_pair(
             target, control, first_continuation_frame, 1U,
             first_audio_frames, SNAPSHOT_IMAGE_NONE) &&
         snapshot_test_advance_literal_pair(
             target, control, first_continuation_frame + 1U, 1U,
             baseline == 0U ? LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES
                            : LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_AUDIO_FRAMES,
             SNAPSHOT_IMAGE_NONE) &&
         snapshot_test_advance_literal_pair(
             target, control, first_continuation_frame + 2U, 1U,
             baseline == 0U
                 ? LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_AUDIO_FRAMES
                 : LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES,
             SNAPSHOT_IMAGE_INPUT_A);
}

static int snapshot_test_vblank_stop_snapshot(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t *target_snapshot = NULL;
  uint8_t *control_snapshot = NULL;
  uint8_t *restored_snapshot = NULL;
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  const size_t snapshot_bytes =
      LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES;
  const size_t rom_bytes =
      snapshot_test_build_vblank_stop_fixture(rom, sizeof(rom));
  const char *failure_stage = "fixture";
  int okay = 0;
  if (rom_bytes != sizeof(rom) || !open_session(rom, rom_bytes, &target) ||
      !open_session(rom, rom_bytes, &control)) {
    goto cleanup;
  }
  failure_stage = "initial-vblank";
  if (!snapshot_set_buttons(target, 0U) ||
      !snapshot_set_buttons(control, 0U) ||
      !snapshot_test_advance_vblank_pair(target, control, 1U,
                                         LF_STOP_BUDGET_REACHED)) {
    goto cleanup;
  }
  failure_stage = "vblank-stop";
  if (!snapshot_test_advance_vblank_pair(target, control, 2U,
                                         LF_STOP_CORE_HALTED) ||
      !snapshot_test_media_is_erased(target, 0U) ||
      !snapshot_test_media_is_erased(control, 0U)) {
    goto cleanup;
  }
  failure_stage = "capture-baseline";
  target_snapshot = (uint8_t *)malloc(snapshot_bytes);
  control_snapshot = (uint8_t *)malloc(snapshot_bytes);
  restored_snapshot = (uint8_t *)malloc(snapshot_bytes);
  if (target_snapshot == NULL || control_snapshot == NULL ||
      restored_snapshot == NULL ||
      !snapshot_set_buttons(target, 1U) ||
      !snapshot_set_buttons(control, 1U) ||
      !snapshot_test_capture(target, target_snapshot, snapshot_bytes) ||
      !snapshot_test_capture(control, control_snapshot, snapshot_bytes) ||
      memcmp(target_snapshot, control_snapshot, snapshot_bytes) != 0) {
    goto cleanup;
  }
  failure_stage = "self-restore";
  const lf_status self_restore_status =
      lf_restore_snapshot(target, target_snapshot, snapshot_bytes);
  if (self_restore_status != LF_OK) {
    (void)fprintf(stderr,
                  "snapshot_vblank_stop_restore_status: status=%d\n",
                  (int)self_restore_status);
    goto cleanup;
  }
  if (!snapshot_test_capture(target, restored_snapshot, snapshot_bytes) ||
      memcmp(target_snapshot, restored_snapshot, snapshot_bytes) != 0 ||
      !snapshot_test_media_is_erased(target, 0U)) {
    goto cleanup;
  }
  failure_stage = "continuation";
  if (!snapshot_test_continue_pair(4U, target, control) ||
      !snapshot_test_media_is_erased(target, 0U) ||
      !snapshot_test_media_is_erased(control, 0U)) {
    goto cleanup;
  }
  failure_stage = "post-wake-capture";
  if (!snapshot_test_capture(target, target_snapshot, snapshot_bytes) ||
      !snapshot_test_capture(control, control_snapshot, snapshot_bytes) ||
      memcmp(target_snapshot, control_snapshot, snapshot_bytes) != 0) {
    goto cleanup;
  }
  failure_stage = "post-wake-self-restore";
  if (lf_restore_snapshot(target, target_snapshot, snapshot_bytes) != LF_OK ||
      !snapshot_test_capture(target, restored_snapshot, snapshot_bytes) ||
      memcmp(target_snapshot, restored_snapshot, snapshot_bytes) != 0) {
    goto cleanup;
  }
  failure_stage = "post-wake-debt-refusal";
  memcpy(restored_snapshot, target_snapshot, snapshot_bytes);
  const uint64_t original_debt = snapshot_test_get_u64(
      target_snapshot + SNAPSHOT_TEST_INSTRUCTION_DEBT_OFFSET);
  snapshot_test_put_u64(
      restored_snapshot + SNAPSHOT_TEST_INSTRUCTION_DEBT_OFFSET,
      original_debt == UINT64_C(47) ? UINT64_C(0) : UINT64_C(47));
  if (!snapshot_test_repair_outer_checksum(restored_snapshot, snapshot_bytes) ||
      lf_restore_snapshot(target, restored_snapshot, snapshot_bytes) !=
          LF_INVALID_ARGUMENT ||
      !snapshot_test_capture(target, control_snapshot, snapshot_bytes) ||
      memcmp(target_snapshot, control_snapshot, snapshot_bytes) != 0) {
    goto cleanup;
  }
  okay = 1;

cleanup:
  free(target_snapshot);
  free(control_snapshot);
  free(restored_snapshot);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  if (okay == 0) {
    (void)fprintf(stderr,
                  "snapshot_vblank_stop_failure: stage=%s\n",
                  failure_stage);
    return 0;
  }
  (void)printf("gabbaboy_source_snapshot_vblank_stop: frame=2 self-restore=exact post-wake=running-self-restore,repair-debt-refused continuation=control media=preserved result=pass\n");
  return 1;
}

static int snapshot_test_cleared_advance_flag_after_lockup(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  uint8_t media[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
  uint8_t *before = NULL;
  uint8_t *mutated = NULL;
  uint8_t *after = NULL;
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  const size_t snapshot_bytes =
      LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES;
  lf_run_result target_result = {.struct_size = sizeof(target_result)};
  lf_run_result control_result = {.struct_size = sizeof(control_result)};
  int okay = 0;

  if (lf_build_gabbaboy_snapshot_input_fixture(rom, sizeof(rom)) !=
      sizeof(rom)) {
    return fail("snapshot-lockup assertion: generated fixture was unavailable");
  }
  /* An illegal opcode at the reset entry locks immediately without advancing
   * native time, before the first VBlank. */
  rom[0x0100U] = UINT8_C(0xD3);
  if (!open_session(rom, sizeof(rom), &target) ||
      !open_session(rom, sizeof(rom), &control)) {
    goto cleanup;
  }
  reset_io(video, audio);
  if (advance_with_limits(target, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE,
                          audio, AUDIO_CAPACITY_SAMPLES,
                          &target_result) != LF_OK ||
      target_result.actual_units != 0U ||
      target_result.cumulative_units != 0U ||
      target_result.stop_reason != LF_STOP_CORE_HALTED) {
    goto cleanup;
  }
  reset_io(video, audio);
  if (advance_with_limits(control, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE,
                          audio, AUDIO_CAPACITY_SAMPLES,
                          &control_result) != LF_OK ||
      !snapshot_test_run_results_equal(&target_result, &control_result)) {
    goto cleanup;
  }

  before = (uint8_t *)malloc(snapshot_bytes);
  mutated = (uint8_t *)malloc(snapshot_bytes);
  after = (uint8_t *)malloc(snapshot_bytes);
  if (before == NULL || mutated == NULL || after == NULL ||
      !snapshot_test_capture(target, before, snapshot_bytes) ||
      !snapshot_test_capture(control, after, snapshot_bytes) ||
      memcmp(before, after, snapshot_bytes) != 0) {
    goto cleanup;
  }
  if (lf_restore_snapshot(target, before, snapshot_bytes) != LF_OK ||
      !snapshot_test_capture(target, after, snapshot_bytes) ||
      memcmp(before, after, snapshot_bytes) != 0) {
    goto cleanup;
  }
  memcpy(mutated, before, snapshot_bytes);
  const uint32_t flags = snapshot_test_get_u32(
      mutated + SNAPSHOT_TEST_FLAGS_OFFSET);
  if ((flags & UINT32_C(1)) == 0U) {
    goto cleanup;
  }
  snapshot_test_put_u32(mutated + SNAPSHOT_TEST_FLAGS_OFFSET,
                        flags & ~UINT32_C(1));
  if (!snapshot_test_repair_outer_checksum(mutated, snapshot_bytes) ||
      lf_restore_snapshot(target, mutated, snapshot_bytes) !=
          LF_INVALID_ARGUMENT ||
      !snapshot_test_capture(target, after, snapshot_bytes) ||
      memcmp(before, after, snapshot_bytes) != 0) {
    goto cleanup;
  }

  memset(media, 0x00, sizeof(media));
  if (lf_import_media(target, LF_GABBABOY_EXPECTED_BATTERY_ID, media,
                      sizeof(media)) != LF_INVALID_ARGUMENT ||
      !snapshot_test_media_is_erased(target, 0U) ||
      !snapshot_test_media_is_erased(control, 0U)) {
    goto cleanup;
  }
  okay = 1;

cleanup:
  free(before);
  free(mutated);
  free(after);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  if (okay == 0) {
    return fail("snapshot-lockup assertion: repaired advance-flag refusal changed the machine or reopened media import");
  }
  (void)puts("gabbaboy_source_snapshot_lockup_refusal: pre-vblank=zero-time-lockup repaired-advance-flag=refused media-import=refused self-restore=exact result=pass");
  return 1;
}

static int snapshot_test_halt_debt_canonicalization(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  uint8_t *before = NULL;
  uint8_t *mutated = NULL;
  uint8_t *after = NULL;
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  const size_t snapshot_bytes =
      LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES;
  lf_run_result target_result = {.struct_size = sizeof(target_result)};
  lf_run_result control_result = {.struct_size = sizeof(control_result)};
  int okay = 0;

  if (lf_build_gabbaboy_snapshot_input_fixture(rom, sizeof(rom)) !=
      sizeof(rom)) {
    return fail("snapshot-halt debt assertion: generated fixture was unavailable");
  }
  /* The reset entry jumps here; HALT advances native idle time without
   * publishing a frame, exercising the early-return timing path. */
  rom[0x0150U] = UINT8_C(0x76);
  if (!open_session(rom, sizeof(rom), &target) ||
      !open_session(rom, sizeof(rom), &control)) {
    goto cleanup;
  }
  reset_io(video, audio);
  if (advance_with_limits(target, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE,
                          audio, AUDIO_CAPACITY_SAMPLES,
                          &target_result) != LF_OK ||
      target_result.actual_units != 0U ||
      target_result.cumulative_units != 0U ||
      target_result.stop_reason != LF_STOP_CORE_HALTED) {
    goto cleanup;
  }
  reset_io(video, audio);
  if (advance_with_limits(control, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE,
                          audio, AUDIO_CAPACITY_SAMPLES,
                          &control_result) != LF_OK ||
      !snapshot_test_run_results_equal(&target_result, &control_result)) {
    goto cleanup;
  }

  before = (uint8_t *)malloc(snapshot_bytes);
  mutated = (uint8_t *)malloc(snapshot_bytes);
  after = (uint8_t *)malloc(snapshot_bytes);
  if (before == NULL || mutated == NULL || after == NULL ||
      !snapshot_test_capture(target, before, snapshot_bytes) ||
      !snapshot_test_capture(control, after, snapshot_bytes) ||
      memcmp(before, after, snapshot_bytes) != 0 ||
      snapshot_test_get_u64(
          before + SNAPSHOT_TEST_INSTRUCTION_DEBT_OFFSET) != 0U ||
      lf_restore_snapshot(target, before, snapshot_bytes) != LF_OK ||
      !snapshot_test_capture(target, after, snapshot_bytes) ||
      memcmp(before, after, snapshot_bytes) != 0) {
    goto cleanup;
  }

  memcpy(mutated, before, snapshot_bytes);
  snapshot_test_put_u64(
      mutated + SNAPSHOT_TEST_INSTRUCTION_DEBT_OFFSET, UINT64_C(47));
  if (!snapshot_test_repair_outer_checksum(mutated, snapshot_bytes) ||
      lf_restore_snapshot(target, mutated, snapshot_bytes) !=
          LF_INVALID_ARGUMENT ||
      !snapshot_test_capture(target, after, snapshot_bytes) ||
      memcmp(before, after, snapshot_bytes) != 0) {
    goto cleanup;
  }
  okay = 1;

cleanup:
  free(before);
  free(mutated);
  free(after);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  if (okay == 0) {
    return fail("snapshot-halt debt assertion: restore did not preserve the halted-idle continuation");
  }
  (void)puts("gabbaboy_source_snapshot_halt_debt: pre-vblank=halted-idle debt=zero repaired-debt=refused self-restore=exact result=pass");
  return 1;
}

static int snapshot_test_public_arguments(void);
static int snapshot_test_unsupported_routes(const uint8_t *selected_snapshot,
                                            size_t snapshot_bytes);
static int snapshot_test_wrong_content_changed_ram(void);

static int snapshot_test_refusal_vector(const snapshot_refusal_vector *vector,
                                        const uint8_t *alternate_snapshot,
                                        size_t alternate_bytes,
                                        const uint8_t *alternate_rom,
                                        const uint8_t *selected_rom) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t *snapshot = NULL;
  uint8_t *source_before = NULL;
  uint8_t *source = NULL;
  uint8_t guard_video[VIDEO_STORAGE_BYTES];
  int16_t guard_audio[AUDIO_STORAGE_SAMPLES];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_run_result zero_before = {.struct_size = sizeof(zero_before)};
  lf_run_result zero_after = {.struct_size = sizeof(zero_after)};
  size_t snapshot_bytes = LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES;
  size_t source_bytes = 0U;
  size_t source_extent = 0U;
  int repair_outer = 1;
  int repair_native = 0;
  lf_status expected_status = vector->expected_status;
  int injected_status_mismatch = 0;
  const char *failure_stage = "prepare-pair";
  int okay = 0;
  snapshot_refusal_current_vector = vector->name;
  snapshot_oracle_continuation_reached = 0;

  if (!snapshot_test_prepare_pair(vector->baseline, rom, &target, &control)) {
    goto cleanup;
  }
  failure_stage = "capture-baseline";
  snapshot = (uint8_t *)malloc(snapshot_bytes);
  if (snapshot == NULL || !snapshot_test_capture(target, snapshot,
                                                 snapshot_bytes)) {
    goto cleanup;
  }
  source_bytes = vector->mutation == SNAPSHOT_MUTATE_VALID_ALTERNATE_CONTENT
                     ? alternate_bytes
                     : snapshot_bytes;
  if (vector->mutation == SNAPSHOT_MUTATE_TRAILING) {
    source_bytes += 1U;
  } else if (vector->mutation == SNAPSHOT_MUTATE_SUPPLIED_LIMIT) {
    source_bytes = SNAPSHOT_TEST_MAX_BYTES + 1U;
  }
  source = (uint8_t *)malloc(source_bytes);
  source_before = (uint8_t *)malloc(source_bytes);
  if (source == NULL || source_before == NULL) {
    goto cleanup;
  }
  failure_stage = "mutate-source";
  memset(source, UINT8_C(0xD6), source_bytes);
  if (vector->mutation == SNAPSHOT_MUTATE_VALID_ALTERNATE_CONTENT) {
    memcpy(source, alternate_snapshot, alternate_bytes);
  } else {
    memcpy(source, snapshot, snapshot_bytes);
  }
  source_extent = source_bytes;
  if (!snapshot_test_apply_mutation(source, snapshot_bytes,
                                    vector->mutation, &source_extent,
                                    &repair_outer, &repair_native)) {
    goto cleanup;
  }
  memcpy(source_before, source, source_bytes);
  if (vector->mutation == SNAPSHOT_MUTATE_VALID_ALTERNATE_CONTENT) {
    uint8_t selected_digest[32];
    uint8_t alternate_digest[32];
    if (selected_rom == NULL || alternate_rom == NULL ||
        !snapshot_test_hash(selected_rom, LF_GABBABOY_FIXTURE_ROM_BYTES,
                            selected_digest) ||
        !snapshot_test_hash(alternate_rom, LF_GABBABOY_FIXTURE_ROM_BYTES,
                            alternate_digest) ||
        memcmp(selected_digest, alternate_digest,
               sizeof(selected_digest)) == 0 ||
        memcmp(snapshot + SNAPSHOT_TEST_CONTENT_DIGEST_OFFSET,
               selected_digest, sizeof(selected_digest)) != 0 ||
        memcmp(source + SNAPSHOT_TEST_CONTENT_DIGEST_OFFSET,
               alternate_digest, sizeof(alternate_digest)) != 0) {
      goto cleanup;
    }
  }
  failure_stage = "zero-work-before";
  if (!snapshot_test_zero_work(target, &zero_before) ||
      !snapshot_test_media_is_erased(target, 0U) ||
      !snapshot_test_media_is_erased(control, 0U)) {
    goto cleanup;
  }
  memset(guard_video, VIDEO_SENTINEL, sizeof(guard_video));
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    guard_audio[index] = AUDIO_SENTINEL;
  }
  failure_stage = "restore-status";
  const lf_status actual_status =
      lf_restore_snapshot(target, source, source_extent);
  if (snapshot_oracle_negative_kind != NULL &&
      strcmp(snapshot_oracle_negative_kind, "status") == 0 &&
      strcmp(vector->name, "wrong-magic") == 0) {
    expected_status = LF_LIMIT_EXCEEDED;
    injected_status_mismatch = actual_status != expected_status;
  }
  if ((actual_status != expected_status && injected_status_mismatch == 0) ||
      memcmp(source, source_before, source_bytes) != 0) {
    (void)fprintf(stderr,
                  "snapshot_refusal_detail: vector=%s expected=%d actual=%d extent=%zu\n",
                  vector->name, (int)expected_status, (int)actual_status,
                  source_extent);
    goto cleanup;
  }
  for (size_t index = 0U; index < sizeof(guard_video); ++index) {
    if (guard_video[index] != VIDEO_SENTINEL) {
      goto cleanup;
    }
  }
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (guard_audio[index] != AUDIO_SENTINEL) {
      goto cleanup;
    }
  }
  failure_stage = "zero-work-after";
  if (!snapshot_test_zero_work(target, &zero_after) ||
      !snapshot_test_run_results_equal(&zero_before, &zero_after) ||
      !snapshot_test_media_is_erased(target, 0U) ||
      !snapshot_test_media_is_erased(control, 0U)) {
    goto cleanup;
  }
  uint8_t *after_snapshot = (uint8_t *)malloc(snapshot_bytes);
  uint8_t *control_snapshot = (uint8_t *)malloc(snapshot_bytes);
  failure_stage = "public-capture-after-refusal";
  const int captured_target =
      after_snapshot != NULL &&
      snapshot_test_capture(target, after_snapshot, snapshot_bytes);
  const int captured_control =
      control_snapshot != NULL &&
      snapshot_test_capture(control, control_snapshot, snapshot_bytes);
  size_t target_diff = snapshot_bytes;
  size_t control_diff = snapshot_bytes;
  if (captured_target) {
    for (size_t offset = 0U; offset < snapshot_bytes; ++offset) {
      if (after_snapshot[offset] != snapshot[offset]) {
        target_diff = offset;
        break;
      }
    }
  }
  if (captured_control) {
    for (size_t offset = 0U; offset < snapshot_bytes; ++offset) {
      if (control_snapshot[offset] != snapshot[offset]) {
        control_diff = offset;
        break;
      }
    }
  }
  if (!captured_target || !captured_control || target_diff != snapshot_bytes ||
      control_diff != snapshot_bytes) {
    (void)fprintf(stderr,
                  "snapshot_public_capture_detail: target=%d control=%d target-diff=%zu control-diff=%zu\n",
                  captured_target, captured_control, target_diff,
                  control_diff);
    free(after_snapshot);
    free(control_snapshot);
    goto cleanup;
  }
  free(after_snapshot);
  free(control_snapshot);
  failure_stage = "continuation";
  const int continuation_okay =
      snapshot_test_continue_pair(vector->baseline, target, control);
  if (continuation_okay != 0) {
    snapshot_oracle_continuation_reached = 1;
  }
  if (continuation_okay == 0 ||
      !snapshot_test_media_is_erased(target, 0U) ||
      !snapshot_test_media_is_erased(control, 0U) ||
      memcmp(source, source_before, source_bytes) != 0) {
    goto cleanup;
  }
  if (injected_status_mismatch != 0) {
    (void)fprintf(stderr,
                  "snapshot_oracle_mismatch: kind=status vector=%s measured=refusal-status expected=%d actual=%d\n",
                  vector->name, (int)expected_status, (int)actual_status);
    goto cleanup;
  }
  if (snapshot_refusals_fail_kind != NULL &&
      ((strcmp(snapshot_refusals_fail_kind, "wrapper-refusal") == 0 &&
        strcmp(vector->name, "wrong-magic") == 0) ||
       (strcmp(snapshot_refusals_fail_kind, "native-refusal") == 0 &&
        strcmp(vector->name, "native-domain") == 0))) {
    (void)fprintf(stderr,
                  "snapshot_refusal_injection: kind=%s vector=%s stage=%s result=forced-failure\n",
                  snapshot_refusals_fail_kind, vector->name,
                  strcmp(vector->name, "native-domain") == 0 ? "native"
                                                              : "wrapper");
    goto cleanup;
  }
  okay = 1;

cleanup:
  free(snapshot);
  free(source_before);
  free(source);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  if (!okay) {
    (void)fprintf(stderr,
                  "snapshot_refusal_failure: vector=%s stage=%s\n",
                  vector->name, failure_stage);
  }
  return okay;
}

static int verify_snapshot_refusals(void) {
  static const snapshot_refusal_vector vectors[] = {
      {"wrong-magic", SNAPSHOT_MUTATE_MAGIC, LF_INVALID_ARGUMENT, 0U},
      {"envelope-version", SNAPSHOT_MUTATE_VERSION, LF_INVALID_ARGUMENT, 1U},
      {"header-size", SNAPSHOT_MUTATE_HEADER_SIZE, LF_INVALID_ARGUMENT, 2U},
      {"reserved", SNAPSHOT_MUTATE_RESERVED, LF_INVALID_ARGUMENT, 0U},
      {"checksum", SNAPSHOT_MUTATE_CHECKSUM, LF_INVALID_ARGUMENT, 1U},
      {"short-header", SNAPSHOT_MUTATE_HEADER_BOUNDARY, LF_INVALID_ARGUMENT,
       2U},
      {"empty-native", SNAPSHOT_MUTATE_NATIVE_BOUNDARY, LF_INVALID_ARGUMENT,
       0U},
      {"exact-minus-one", SNAPSHOT_MUTATE_EXACT_MINUS_ONE,
       LF_INVALID_ARGUMENT, 1U},
      {"trailing-byte", SNAPSHOT_MUTATE_TRAILING, LF_INVALID_ARGUMENT, 2U},
      {"supplied-over-limit", SNAPSHOT_MUTATE_SUPPLIED_LIMIT,
       LF_LIMIT_EXCEEDED, 0U},
      {"declared-total-over-limit", SNAPSHOT_MUTATE_DECLARED_TOTAL_LIMIT,
       LF_LIMIT_EXCEEDED, 1U},
      {"declared-native-over-limit", SNAPSHOT_MUTATE_DECLARED_NATIVE_LIMIT,
       LF_LIMIT_EXCEEDED, 2U},
      {"declared-total-overflow", SNAPSHOT_MUTATE_TOTAL_OVERFLOW,
       LF_LIMIT_EXCEEDED, 0U},
      {"declared-native-overflow", SNAPSHOT_MUTATE_NATIVE_OVERFLOW,
       LF_LIMIT_EXCEEDED, 1U},
      {"impossible-native-extent", SNAPSHOT_MUTATE_IMPOSSIBLE_NATIVE,
       LF_INVALID_ARGUMENT, 2U},
      {"libfuturo-build", SNAPSHOT_MUTATE_LIBFUTURO_BUILD,
       LF_INVALID_ARGUMENT, 0U},
      {"gabbaboy-release", SNAPSHOT_MUTATE_GABBABOY_RELEASE,
       LF_INVALID_ARGUMENT, 1U},
      {"gabbaboy-source", SNAPSHOT_MUTATE_GABBABOY_SOURCE,
       LF_INVALID_ARGUMENT, 2U},
      {"native-format", SNAPSHOT_MUTATE_NATIVE_FORMAT, LF_INVALID_ARGUMENT,
       0U},
      {"native-behavior", SNAPSHOT_MUTATE_NATIVE_BEHAVIOR,
       LF_INVALID_ARGUMENT, 1U},
      {"adapter-api", SNAPSHOT_MUTATE_ADAPTER_API, LF_INVALID_ARGUMENT, 2U},
      {"adapter-behavior", SNAPSHOT_MUTATE_ADAPTER_BEHAVIOR,
       LF_INVALID_ARGUMENT, 0U},
      {"profile", SNAPSHOT_MUTATE_PROFILE, LF_INVALID_ARGUMENT, 1U},
      {"configuration", SNAPSHOT_MUTATE_CONFIGURATION, LF_INVALID_ARGUMENT,
       2U},
      {"options", SNAPSHOT_MUTATE_OPTIONS, LF_INVALID_ARGUMENT, 0U},
      {"content-size", SNAPSHOT_MUTATE_CONTENT_SIZE, LF_INVALID_ARGUMENT,
       1U},
      {"content-digest", SNAPSHOT_MUTATE_CONTENT_DIGEST,
       LF_INVALID_ARGUMENT, 2U},
      {"pending-buttons", SNAPSHOT_MUTATE_PENDING_BUTTONS,
       LF_INVALID_ARGUMENT, 0U},
      {"delivered-buttons", SNAPSHOT_MUTATE_DELIVERED_BUTTONS,
       LF_INVALID_ARGUMENT, 1U},
      {"continuation-flags", SNAPSHOT_MUTATE_FLAGS, LF_INVALID_ARGUMENT, 2U},
      {"stopped-flag-on-running-native",
       SNAPSHOT_MUTATE_STOPPED_FLAG_SET, LF_INVALID_ARGUMENT, 1U},
      {"stopped-flag-off-stopped-native",
       SNAPSHOT_MUTATE_STOPPED_FLAG_CLEAR, LF_INVALID_ARGUMENT, 2U},
      {"instruction-debt", SNAPSHOT_MUTATE_INSTRUCTION_DEBT,
       LF_INVALID_ARGUMENT, 0U},
      {"in-range-instruction-debt-running",
       SNAPSHOT_MUTATE_IN_RANGE_INSTRUCTION_DEBT, LF_INVALID_ARGUMENT, 1U},
      {"in-range-instruction-debt-stopped",
       SNAPSHOT_MUTATE_IN_RANGE_INSTRUCTION_DEBT, LF_INVALID_ARGUMENT, 2U},
      {"cumulative-limit", SNAPSHOT_MUTATE_CUMULATIVE_FRAMES,
       LF_INVALID_ARGUMENT, 1U},
      {"frame-history", SNAPSHOT_MUTATE_FRAME_HISTORY,
       LF_INVALID_ARGUMENT, 2U},
      {"frame-time-limit", SNAPSHOT_MUTATE_FRAME_TIME,
       LF_INVALID_ARGUMENT, 0U},
      {"frame-time-native-mismatch",
       SNAPSHOT_MUTATE_FRAME_TIME_INCONSISTENT, LF_INVALID_ARGUMENT, 1U},
      {"stopped-time-limit", SNAPSHOT_MUTATE_STOPPED_TIME,
       LF_INVALID_ARGUMENT, 1U},
      {"stopped-wait-native-mismatch",
       SNAPSHOT_MUTATE_STOPPED_WAIT_INCONSISTENT, LF_INVALID_ARGUMENT, 2U},
      {"stopped-wait-decrement",
       SNAPSHOT_MUTATE_STOPPED_WAIT_DECREMENT, LF_INVALID_ARGUMENT, 3U},
      {"stopped-wait-domain", SNAPSHOT_MUTATE_STOPPED_WAIT_WITHOUT_STOP,
       LF_INVALID_ARGUMENT, 0U},
      {"native-crc", SNAPSHOT_MUTATE_NATIVE_CRC, LF_INVALID_ARGUMENT, 0U},
      {"native-domain", SNAPSHOT_MUTATE_NATIVE_DOMAIN, LF_INVALID_ARGUMENT,
       1U},
      {"wrong-content", SNAPSHOT_MUTATE_VALID_ALTERNATE_CONTENT,
       LF_INVALID_ARGUMENT, 0U},
  };
  uint8_t selected_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t alternate_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t *alternate_snapshot = NULL;
  size_t alternate_bytes = LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES;
  lf_instance *alternate = NULL;
  int okay =
      lf_build_gabbaboy_snapshot_input_fixture(selected_rom,
                                                sizeof(selected_rom)) ==
          sizeof(selected_rom) &&
      lf_build_gabbaboy_snapshot_input_fixture(alternate_rom,
                                                sizeof(alternate_rom)) ==
          sizeof(alternate_rom);
  if (!okay) {
    return fail("snapshot-refusals assertion: generated selected fixtures were unavailable");
  }
  if (!snapshot_test_cleared_advance_flag_after_lockup() ||
      !snapshot_test_halt_debt_canonicalization() ||
      !snapshot_test_vblank_stop_snapshot()) {
    return EXIT_FAILURE;
  }
  /* The mutation is outside the executed diagnostic program and header. The
   * public loader still validates and hashes the complete 32 KiB ROM. */
  alternate_rom[0x7FFFU] ^= UINT8_C(0x01);
  if (!open_session(alternate_rom, sizeof(alternate_rom), &alternate)) {
    return fail("snapshot-refusals assertion: same-topology alternate ROM was rejected");
  }
  alternate_snapshot = (uint8_t *)malloc(alternate_bytes);
  if (alternate_snapshot == NULL ||
      !snapshot_test_capture(alternate, alternate_snapshot, alternate_bytes)) {
    free(alternate_snapshot);
    (void)lf_destroy(&alternate);
    return fail("snapshot-refusals assertion: alternate public snapshot capture failed");
  }
  (void)lf_destroy(&alternate);
  for (size_t index = 0U;
       index < sizeof(vectors) / sizeof(vectors[0]); ++index) {
    if (!snapshot_test_refusal_vector(&vectors[index], alternate_snapshot,
                                      alternate_bytes, alternate_rom,
                                      selected_rom)) {
      free(alternate_snapshot);
      return EXIT_FAILURE;
    }
  }
  if (!snapshot_test_public_arguments()) {
    free(alternate_snapshot);
    (void)fprintf(stderr,
                  "snapshot_public_arguments_failure: precedence-or-sentinel\n");
    return EXIT_FAILURE;
  }
  if (!snapshot_test_wrong_content_changed_ram()) {
    free(alternate_snapshot);
    (void)fprintf(stderr,
                  "snapshot_wrong_content_changed_ram_failure: preservation-or-continuation\n");
    return EXIT_FAILURE;
  }
  if (!snapshot_test_unsupported_routes(alternate_snapshot, alternate_bytes)) {
    free(alternate_snapshot);
    return EXIT_FAILURE;
  }
  free(alternate_snapshot);
  (void)printf("gabbaboy_source_snapshot_refusals: vectors=%zu status=exact checksum-repair=independent native-domain=GBBS-ram-enabled continuation=pre-frame,running,stopped media=full-span generation=receiver-local result=pass\n",
               sizeof(vectors) / sizeof(vectors[0]));
  return EXIT_SUCCESS;
}

typedef size_t (*snapshot_test_fixture_builder)(uint8_t *destination,
                                                size_t capacity);

typedef struct snapshot_test_unsupported_route {
  const char *name;
  const char *profile_id;
  snapshot_test_fixture_builder build_fixture;
  const char *media_identity;
  size_t media_extent;
  int cgb;
  int compat;
} snapshot_test_unsupported_route;

static int snapshot_test_route_media(lf_instance *instance,
                                     const char *expected_identity,
                                     size_t expected_extent,
                                     uint8_t media[LF_GABBABOY_EXPECTED_BATTERY_EXTENT],
                                     uint64_t *generation_out) {
  lf_media_info info = {.struct_size = sizeof(info)};
  memset(media, UINT8_C(0xA5), LF_GABBABOY_EXPECTED_BATTERY_EXTENT);
  const lf_status status =
      lf_copy_media(instance, media, LF_GABBABOY_EXPECTED_BATTERY_EXTENT,
                    &info);
  if (expected_identity == NULL) {
    return status == LF_UNSUPPORTED;
  }
  if (status != LF_OK || info.identity == NULL ||
      strcmp(info.identity, expected_identity) != 0 ||
      info.extent_bytes != expected_extent || expected_extent >
                                                    LF_GABBABOY_EXPECTED_BATTERY_EXTENT) {
    return 0;
  }
  if (generation_out != NULL) {
    *generation_out = info.guest_generation;
  }
  return 1;
}

static int snapshot_test_unsupported_advance(
    const snapshot_test_unsupported_route *route, lf_instance *target,
    lf_instance *control) {
  if (route->cgb != 0) {
    uint8_t target_video[CGB_VIDEO_STORAGE_BYTES];
    uint8_t control_video[CGB_VIDEO_STORAGE_BYTES];
    int16_t target_audio[CGB_AUDIO_STORAGE_SAMPLES];
    int16_t control_audio[CGB_AUDIO_STORAGE_SAMPLES];
    lf_run_result target_result = {.struct_size = sizeof(target_result)};
    lf_run_result control_result = {.struct_size = sizeof(control_result)};
    const lf_input input = {.struct_size = sizeof(input), .buttons = 0U};
    const lf_run_request template = {
        .struct_size = sizeof(template),
        .work_units = 1U,
        .video_capacity_bytes = CGB_VIDEO_CAPACITY,
        .video_stride_bytes = CGB_VIDEO_STRIDE,
        .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
    };
    lf_run_request target_request = template;
    lf_run_request control_request = template;
    for (size_t index = 0U; index < CGB_VIDEO_STORAGE_BYTES; ++index) {
      target_video[index] = VIDEO_SENTINEL;
      control_video[index] = VIDEO_SENTINEL;
    }
    for (size_t index = 0U; index < CGB_AUDIO_STORAGE_SAMPLES; ++index) {
      target_audio[index] = AUDIO_SENTINEL;
      control_audio[index] = AUDIO_SENTINEL;
    }
    target_request.video_data = target_video;
    control_request.video_data = control_video;
    target_request.audio_data = target_audio;
    control_request.audio_data = control_audio;
    const lf_status target_input = lf_set_input(target, &input);
    const lf_status control_input = lf_set_input(control, &input);
    const lf_status target_status =
        target_input == LF_OK
            ? lf_advance(target, &target_request, &target_result)
            : target_input;
    const lf_status control_status =
        control_input == LF_OK
            ? lf_advance(control, &control_request, &control_result)
            : control_input;
    if (target_status != LF_OK || control_status != LF_OK ||
        target_result.actual_units != 1U ||
        control_result.actual_units != 1U ||
        target_result.cumulative_units != 1U ||
        control_result.cumulative_units != 1U ||
        target_result.stop_reason != LF_STOP_BUDGET_REACHED ||
        control_result.stop_reason != LF_STOP_BUDGET_REACHED ||
        target_result.sampled_buttons != 0U ||
        control_result.sampled_buttons != 0U ||
        target_result.video_valid != 1U || control_result.video_valid != 1U ||
        target_result.video_format != LF_VIDEO_RGB24 ||
        control_result.video_format != LF_VIDEO_RGB24 ||
        target_result.video_extent_bytes != CGB_VIDEO_REQUIRED_EXTENT ||
        control_result.video_extent_bytes != CGB_VIDEO_REQUIRED_EXTENT ||
        target_result.audio_valid != 1U || control_result.audio_valid != 1U ||
        target_result.audio_produced_samples !=
            control_result.audio_produced_samples ||
        target_result.audio_produced_samples > AUDIO_CAPACITY_SAMPLES ||
        target_result.audio_produced_samples % 2U != 0U ||
        memcmp(target_video, control_video, sizeof(target_video)) != 0 ||
        memcmp(target_audio, control_audio, sizeof(target_audio)) != 0) {
      return 0;
    }
    for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
      for (size_t column = 480U; column < CGB_VIDEO_STRIDE; ++column) {
        const size_t offset = row * (size_t)CGB_VIDEO_STRIDE + column;
        if (target_video[offset] != VIDEO_SENTINEL ||
            control_video[offset] != VIDEO_SENTINEL) {
          return 0;
        }
      }
    }
    for (size_t index = target_result.audio_produced_samples;
         index < CGB_AUDIO_STORAGE_SAMPLES; ++index) {
      if (target_audio[index] != AUDIO_SENTINEL ||
          control_audio[index] != AUDIO_SENTINEL) {
        return 0;
      }
    }
    return 1;
  }
  uint8_t target_video[VIDEO_STORAGE_BYTES];
  uint8_t control_video[VIDEO_STORAGE_BYTES];
  int16_t target_audio[AUDIO_STORAGE_SAMPLES];
  int16_t control_audio[AUDIO_STORAGE_SAMPLES];
  lf_run_result target_result = {.struct_size = sizeof(target_result)};
  lf_run_result control_result = {.struct_size = sizeof(control_result)};
  const lf_input input = {.struct_size = sizeof(input), .buttons = 0U};
  const lf_run_request template = {
      .struct_size = sizeof(template),
      .work_units = 1U,
      .video_capacity_bytes = VIDEO_CAPACITY,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_request target_request = template;
  lf_run_request control_request = template;
  reset_io(target_video, target_audio);
  reset_io(control_video, control_audio);
  target_request.video_data = target_video;
  target_request.audio_data = target_audio;
  control_request.video_data = control_video;
  control_request.audio_data = control_audio;
  const lf_status target_input_status = lf_set_input(target, &input);
  const lf_status control_input_status = lf_set_input(control, &input);
  const lf_status target_status =
      target_input_status == LF_OK
          ? lf_advance(target, &target_request, &target_result)
          : target_input_status;
  const lf_status control_status =
      control_input_status == LF_OK
          ? lf_advance(control, &control_request, &control_result)
          : control_input_status;
  return target_status == LF_OK && control_status == LF_OK &&
         target_result.actual_units == 1U && control_result.actual_units == 1U &&
         target_result.cumulative_units == 1U &&
         control_result.cumulative_units == 1U &&
         target_result.stop_reason == LF_STOP_BUDGET_REACHED &&
         control_result.stop_reason == LF_STOP_BUDGET_REACHED &&
         target_result.sampled_buttons == 0U &&
         control_result.sampled_buttons == 0U &&
         target_result.video_valid == 1U && control_result.video_valid == 1U &&
         target_result.video_format == LF_VIDEO_INDEX8 &&
         control_result.video_format == LF_VIDEO_INDEX8 &&
         target_result.video_extent_bytes == VIDEO_REQUIRED_EXTENT &&
         control_result.video_extent_bytes == VIDEO_REQUIRED_EXTENT &&
         target_result.audio_valid == 1U && control_result.audio_valid == 1U &&
         target_result.audio_produced_samples ==
             LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U &&
         control_result.audio_produced_samples ==
             LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U &&
         memcmp(target_video, control_video, sizeof(target_video)) == 0 &&
         memcmp(target_audio, control_audio, sizeof(target_audio)) == 0 &&
         snapshot_frame_image_matches(target_video, SNAPSHOT_IMAGE_BASE);
}

static int snapshot_test_unsupported_routes(
    const uint8_t *selected_snapshot, size_t snapshot_bytes) {
  static const snapshot_test_unsupported_route routes[] = {
      {"dmg-rom-only", "gabbaboy-dmg-v1", lf_build_gabbaboy_fixture,
       NULL, 0U, 0, 0},
      {"dmg-mbc5", "gabbaboy-dmg-v1", lf_build_gabbaboy_mbc5_fixture,
       LF_GABBABOY_MBC5_MEDIA_ID, LF_GABBABOY_MBC5_MEDIA_EXTENT, 0, 0},
      {"cgb-native-rom-only", "gabbaboy-cgb-v1",
       lf_build_gabbaboy_cgb_fixture, NULL, 0U, 1, 0},
      {"cgb-compat-rom-only", "gabbaboy-cgb-v1",
       lf_build_gabbaboy_cgb_compat_fixture, NULL, 0U, 1, 1},
      {"cgb-mbc5", "gabbaboy-cgb-v1",
       lf_build_gabbaboy_cgb_mbc5_fixture,
       LF_GABBABOY_CGB_MBC5_MEDIA_ID,
       LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT, 1, 0},
  };
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t source_before[LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES];
  uint8_t destination[48];
  int okay = selected_snapshot != NULL &&
             snapshot_bytes == sizeof(source_before);
  if (okay == 0) {
    return 0;
  }
  memcpy(source_before, selected_snapshot, sizeof(source_before));
  for (size_t route_index = 0U;
       route_index < sizeof(routes) / sizeof(routes[0]); ++route_index) {
    const snapshot_test_unsupported_route *route = &routes[route_index];
    lf_instance *target = NULL;
    lf_instance *control = NULL;
    uint8_t target_media_before[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
    uint8_t control_media_before[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
    uint8_t target_media_after[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
    uint8_t control_media_after[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
    uint64_t target_generation_before = 0U;
    uint64_t control_generation_before = 0U;
    uint64_t target_generation_after = 0U;
    uint64_t control_generation_after = 0U;
    size_t rom_bytes = route->build_fixture(rom, sizeof(rom));
    if (rom_bytes != sizeof(rom) ||
        (route->cgb != 0
             ? (!open_cgb_session(rom, rom_bytes, &target) ||
                !open_cgb_session(rom, rom_bytes, &control))
             : (!open_session(rom, rom_bytes, &target) ||
                !open_session(rom, rom_bytes, &control))) ||
        !snapshot_test_route_media(target, route->media_identity,
                                   route->media_extent, target_media_before,
                                   &target_generation_before) ||
        !snapshot_test_route_media(control, route->media_identity,
                                   route->media_extent, control_media_before,
                                   &control_generation_before) ||
        (route->media_identity != NULL &&
         (target_generation_before != 0U || control_generation_before != 0U ||
          memcmp(target_media_before, control_media_before,
                 LF_GABBABOY_EXPECTED_BATTERY_EXTENT) != 0))) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      (void)fprintf(stderr,
                    "snapshot_unsupported_route_failure: route=%s stage=setup\n",
                    route->name);
      return 0;
    }
    size_t required_bytes = SIZE_MAX;
    memset(destination, UINT8_C(0xA5), sizeof(destination));
    const lf_status size_status =
        lf_get_snapshot_size(target, &required_bytes);
    const lf_status capture_status =
        lf_capture_snapshot(target, destination, sizeof(destination));
    const lf_status restore_status =
        lf_restore_snapshot(target, selected_snapshot, snapshot_bytes);
    int destination_unchanged = 1;
    for (size_t index = 0U; index < sizeof(destination); ++index) {
      destination_unchanged &= destination[index] == UINT8_C(0xA5);
    }
    if (size_status != LF_UNSUPPORTED || required_bytes != SIZE_MAX ||
        capture_status != LF_UNSUPPORTED || restore_status != LF_UNSUPPORTED ||
        destination_unchanged == 0 ||
        memcmp(source_before, selected_snapshot, sizeof(source_before)) != 0 ||
        !snapshot_test_route_media(target, route->media_identity,
                                   route->media_extent, target_media_after,
                                   &target_generation_after) ||
        !snapshot_test_route_media(control, route->media_identity,
                                   route->media_extent, control_media_after,
                                   &control_generation_after) ||
        target_generation_after != target_generation_before ||
        control_generation_after != control_generation_before ||
        memcmp(target_media_after, target_media_before,
               sizeof(target_media_before)) != 0 ||
        memcmp(control_media_after, control_media_before,
               sizeof(control_media_before)) != 0) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      (void)fprintf(stderr,
                    "snapshot_unsupported_route_failure: route=%s stage=refusal\n",
                    route->name);
      return 0;
    }
    const int advanced =
        snapshot_test_unsupported_advance(route, target, control);
    const int media_still_matches =
        snapshot_test_route_media(target, route->media_identity,
                                  route->media_extent, target_media_after,
                                  &target_generation_after) &&
        snapshot_test_route_media(control, route->media_identity,
                                  route->media_extent, control_media_after,
                                  &control_generation_after) &&
        target_generation_after == control_generation_after &&
        memcmp(target_media_after, control_media_after,
               sizeof(target_media_after)) == 0;
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    if (!advanced || !media_still_matches) {
      (void)fprintf(stderr,
                    "snapshot_unsupported_route_failure: route=%s stage=continuation\n",
                    route->name);
      return 0;
    }
  }
  return 1;
}

static int snapshot_test_public_arguments(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t destination[48];
  uint8_t source[LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES];
  uint8_t source_before[LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES];
  lf_instance *selected = NULL;
  lf_instance *unloaded = NULL;
  size_t required_bytes = 91U;
  int okay = lf_build_gabbaboy_snapshot_input_fixture(rom, sizeof(rom)) ==
                 sizeof(rom) &&
             open_session(rom, sizeof(rom), &selected) &&
             lf_create("gabbaboy-dmg-v1", NULL, &unloaded) == LF_OK &&
             unloaded != NULL &&
             snapshot_test_capture(selected, source, sizeof(source));
  if (okay == 0) {
    (void)lf_destroy(&selected);
    (void)lf_destroy(&unloaded);
    return 0;
  }
  memcpy(source_before, source, sizeof(source));
  memset(destination, UINT8_C(0xA5), sizeof(destination));
  okay &= lf_get_snapshot_size(NULL, &required_bytes) == LF_INVALID_ARGUMENT &&
          required_bytes == 91U;
  okay &= lf_get_snapshot_size(selected, NULL) == LF_INVALID_ARGUMENT;
  okay &= lf_capture_snapshot(NULL, destination, 0U) == LF_INVALID_ARGUMENT;
  okay &= lf_capture_snapshot(selected, NULL, 0U) == LF_INVALID_ARGUMENT;
  okay &= lf_capture_snapshot(selected, destination, 0U) ==
          LF_BUFFER_TOO_SMALL;
  okay &= lf_restore_snapshot(NULL, source, 0U) == LF_INVALID_ARGUMENT;
  okay &= lf_restore_snapshot(selected, NULL, 0U) == LF_INVALID_ARGUMENT;
  okay &= lf_restore_snapshot(selected, source, 0U) == LF_INVALID_ARGUMENT;
  for (size_t index = 0U; index < sizeof(destination); ++index) {
    okay &= destination[index] == UINT8_C(0xA5);
  }
  required_bytes = 91U;
  okay &= lf_get_snapshot_size(unloaded, &required_bytes) ==
              LF_INVALID_ARGUMENT &&
          required_bytes == 91U;
  okay &= lf_capture_snapshot(unloaded, destination, sizeof(destination)) ==
          LF_INVALID_ARGUMENT;
  okay &= lf_restore_snapshot(unloaded, source, sizeof(source)) ==
          LF_INVALID_ARGUMENT;
  okay &= memcmp(source, source_before, sizeof(source)) == 0;
  for (size_t index = 0U; index < sizeof(destination); ++index) {
    okay &= destination[index] == UINT8_C(0xA5);
  }
  (void)lf_destroy(&selected);
  (void)lf_destroy(&unloaded);
  return okay;
}

static int snapshot_test_read_media(lf_instance *instance, uint8_t *bytes,
                                    uint64_t *generation_out) {
  lf_media_info info = {.struct_size = sizeof(info)};
  if (instance == NULL || bytes == NULL || generation_out == NULL ||
      lf_copy_media(instance, bytes, LF_GABBABOY_EXPECTED_BATTERY_EXTENT,
                    &info) != LF_OK ||
      info.identity == NULL ||
      strcmp(info.identity, LF_GABBABOY_EXPECTED_BATTERY_ID) != 0 ||
      info.extent_bytes != LF_GABBABOY_EXPECTED_BATTERY_EXTENT) {
    return 0;
  }
  *generation_out = info.guest_generation;
  return 1;
}

static int snapshot_test_wrong_content_changed_ram(void) {
  uint8_t selected_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t alternate_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t changed_media[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
  uint8_t media_before[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
  uint8_t media_after[LF_GABBABOY_EXPECTED_BATTERY_EXTENT];
  uint8_t *alternate_snapshot = NULL;
  uint8_t *source_before = NULL;
  uint8_t *receiver_before = NULL;
  uint8_t *receiver_after = NULL;
  uint8_t *control_before = NULL;
  uint8_t *source = NULL;
  lf_instance *alternate = NULL;
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_run_result zero_before = {.struct_size = sizeof(zero_before)};
  lf_run_result zero_after = {.struct_size = sizeof(zero_after)};
  uint64_t target_generation_before = 0U;
  uint64_t control_generation_before = 0U;
  uint64_t target_generation_after = 0U;
  uint64_t control_generation_after = 0U;
  const size_t snapshot_bytes = LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES;
  int okay = 0;

  if (lf_build_gabbaboy_snapshot_input_fixture(selected_rom,
                                               sizeof(selected_rom)) !=
          sizeof(selected_rom) ||
      lf_build_gabbaboy_snapshot_input_fixture(alternate_rom,
                                               sizeof(alternate_rom)) !=
          sizeof(alternate_rom)) {
    goto cleanup;
  }
  alternate_rom[0x7FFFU] ^= UINT8_C(0x01);
  if (!open_session(alternate_rom, sizeof(alternate_rom), &alternate) ||
      !snapshot_test_prepare_pair(0U, selected_rom, &target, &control)) {
    goto cleanup;
  }
  alternate_snapshot = (uint8_t *)malloc(snapshot_bytes);
  source_before = (uint8_t *)malloc(snapshot_bytes);
  receiver_before = (uint8_t *)malloc(snapshot_bytes);
  receiver_after = (uint8_t *)malloc(snapshot_bytes);
  control_before = (uint8_t *)malloc(snapshot_bytes);
  source = (uint8_t *)malloc(snapshot_bytes);
  if (alternate_snapshot == NULL || source_before == NULL ||
      receiver_before == NULL || receiver_after == NULL ||
      control_before == NULL || source == NULL ||
      !snapshot_test_capture(alternate, alternate_snapshot, snapshot_bytes)) {
    goto cleanup;
  }
  (void)lf_destroy(&alternate);
  memcpy(source, alternate_snapshot, snapshot_bytes);
  memcpy(source_before, source, snapshot_bytes);
  for (size_t index = 0U; index < sizeof(changed_media); ++index) {
    changed_media[index] = (uint8_t)((index * 17U + 3U) & 0xFFU);
  }
  if (lf_import_media(target, LF_GABBABOY_EXPECTED_BATTERY_ID,
                      changed_media, sizeof(changed_media)) != LF_OK ||
      lf_import_media(control, LF_GABBABOY_EXPECTED_BATTERY_ID,
                      changed_media, sizeof(changed_media)) != LF_OK ||
      !snapshot_test_read_media(target, media_before,
                                &target_generation_before) ||
      !snapshot_test_read_media(control, media_after,
                                &control_generation_before) ||
      target_generation_before == 0U ||
      target_generation_before != control_generation_before ||
      memcmp(media_before, changed_media, sizeof(changed_media)) != 0 ||
      memcmp(media_after, changed_media, sizeof(changed_media)) != 0 ||
      !snapshot_test_capture(target, receiver_before, snapshot_bytes) ||
      !snapshot_test_capture(control, control_before, snapshot_bytes) ||
      memcmp(receiver_before, control_before, snapshot_bytes) != 0 ||
      !snapshot_test_zero_work(target, &zero_before)) {
    goto cleanup;
  }
  const lf_status restore_status =
      lf_restore_snapshot(target, source, snapshot_bytes);
  if (restore_status != LF_INVALID_ARGUMENT ||
      memcmp(source, source_before, snapshot_bytes) != 0 ||
      !snapshot_test_zero_work(target, &zero_after) ||
      !snapshot_test_run_results_equal(&zero_before, &zero_after) ||
      !snapshot_test_capture(target, receiver_after, snapshot_bytes) ||
      memcmp(receiver_before, receiver_after, snapshot_bytes) != 0 ||
      !snapshot_test_read_media(target, media_after,
                                &target_generation_after) ||
      target_generation_after != target_generation_before ||
      memcmp(media_before, media_after, sizeof(media_before)) != 0 ||
      !snapshot_test_continue_pair(0U, target, control) ||
      !snapshot_test_read_media(target, media_after,
                                &target_generation_after) ||
      !snapshot_test_read_media(control, media_before,
                                &control_generation_after) ||
      target_generation_after != target_generation_before ||
      control_generation_after != control_generation_before ||
      memcmp(media_after, changed_media, sizeof(media_after)) != 0 ||
      memcmp(media_before, changed_media, sizeof(media_before)) != 0 ||
      memcmp(source, source_before, snapshot_bytes) != 0) {
    goto cleanup;
  }
  okay = 1;

cleanup:
  free(alternate_snapshot);
  free(source_before);
  free(receiver_before);
  free(receiver_after);
  free(control_before);
  free(source);
  (void)lf_destroy(&alternate);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  return okay;
}

static int verify_battery_media(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t saved[GABBABOY_BATTERY_EXTENT];
  uint32_t capability = 0U;
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *writer = NULL;
  lf_instance *restorer = NULL;
  if (lf_get_capability("gabbaboy-dmg-v1", NULL,
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &capability) != LF_OK ||
      capability != 1U) {
    return fail("battery-media assertion: DMG profile must advertise caller-owned media copy");
  }
  if (lf_get_profile("gabbaboy-dmg-v1", NULL, &profile) != LF_OK ||
      profile.behavior_revision != 4U || profile.media_extent_bytes != 0U) {
    return fail("battery-media assertion: content-dependent profile extent and revision differ");
  }
  if (lf_build_gabbaboy_battery_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session(rom, sizeof(rom), &writer) ||
      !open_session(rom, sizeof(rom), &restorer)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: exact generated MBC1 cartridge was not admitted");
  }
  if (!battery_media_matches(writer, 0xFFU, NULL)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: initial full span was not erased");
  }
  if (!battery_advance_frame(writer, 1U) ||
      !battery_media_matches(writer, 0x00U, NULL)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: first completed guest checkpoint was not zero");
  }
  if (!battery_advance_frame(writer, 2U) ||
      !battery_media_matches(writer, 0x01U, saved)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: next guest checkpoint was not one");
  }
  if (!lf_gabbaboy_battery_matches(saved, sizeof(saved), 0x01U) ||
      !battery_advance_frame(writer, 3U) ||
      !battery_media_matches(writer, 0x02U, NULL)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: retained caller copy changed with its producer");
  }
  (void)lf_destroy(&writer);
  if (lf_import_media(restorer, GABBABOY_BATTERY_ID, saved, sizeof(saved)) !=
          LF_OK ||
      !battery_media_matches(restorer, 0x01U, NULL)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: fresh instance did not restore one and continue to two");
  }
  saved[1] = 0x00U;
  if (!battery_media_matches(restorer, 0x01U, NULL) ||
      !battery_advance_frame(restorer, 1U) ||
      !battery_media_matches(restorer, 0x02U, NULL)) {
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: fresh instance did not restore one and continue to two");
  }
  (void)lf_destroy(&restorer);
  (void)puts("gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass");
  return EXIT_SUCCESS;
}

static int mbc5_copy_matches(lf_instance *instance, uint8_t expected_progress,
                             uint64_t expected_generation,
                             uint8_t *captured) {
  uint8_t local[LF_GABBABOY_MBC5_MEDIA_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  uint8_t *destination = captured != NULL ? captured : local;
  if (lf_copy_media(instance, destination, LF_GABBABOY_MBC5_MEDIA_EXTENT,
                    &info) != LF_OK ||
      info.identity == NULL ||
      strcmp(info.identity, LF_GABBABOY_MBC5_MEDIA_ID) != 0 ||
      info.extent_bytes != LF_GABBABOY_MBC5_MEDIA_EXTENT ||
      info.guest_generation != expected_generation) {
    return 0;
  }
  return lf_gabbaboy_mbc5_media_matches(
      destination, LF_GABBABOY_MBC5_MEDIA_EXTENT, expected_progress);
}

static int cgb_mbc5_copy_matches(lf_instance *instance,
                                 uint8_t expected_progress,
                                 uint64_t expected_generation,
                                 uint8_t *captured) {
  uint8_t local[LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  uint8_t *destination = captured != NULL ? captured : local;
  if (lf_copy_media(instance, destination,
                    LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT, &info) != LF_OK ||
      info.identity == NULL ||
      strcmp(info.identity, LF_GABBABOY_CGB_MBC5_MEDIA_ID) != 0 ||
      info.extent_bytes != LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT ||
      info.guest_generation != expected_generation) {
    return 0;
  }
  return lf_gabbaboy_cgb_mbc5_media_matches(
      destination, LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT, expected_progress);
}

static int cgb_mbc1_copy_matches(lf_instance *instance,
                                 uint8_t expected_progress,
                                 uint64_t expected_generation,
                                 uint8_t *captured) {
  uint8_t local[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  uint8_t *destination = captured != NULL ? captured : local;
  if (lf_copy_media(instance, destination,
                    LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT, &info) != LF_OK ||
      info.identity == NULL ||
      strcmp(info.identity, LF_GABBABOY_CGB_MBC1_MEDIA_ID) != 0 ||
      info.extent_bytes != LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT ||
      info.guest_generation != expected_generation) {
    return 0;
  }
  return lf_gabbaboy_cgb_mbc1_media_matches(
      destination, LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT, expected_progress);
}

static int verify_cgb_mbc1_preflight(void) {
  uint8_t rom[LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  uint32_t capability = 0U;
  if (lf_build_gabbaboy_cgb_mbc1_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      rom[0x0143U] != 0x80U || rom[0x0147U] != 0x03U ||
      rom[0x0148U] != 0x00U || rom[0x0149U] != 0x02U) {
    return fail("CGB MBC1 preflight assertion: generated header was not exact");
  }
  if (!open_session_for_route(&k_save_route_cgb_mbc1, rom, sizeof(rom),
                              &instance)) {
    return fail("CGB MBC1 preflight assertion: exact native fixture admission was refused");
  }
  const int profile_ok =
      lf_get_profile("gabbaboy-cgb-v1", "gabbaboy-cgb-default", &profile) ==
          LF_OK &&
      cgb_profile_matches(&profile) && profile.behavior_revision == 3U &&
      profile.media_extent_bytes == 0U &&
      lf_get_capability("gabbaboy-cgb-v1", "gabbaboy-cgb-default",
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &capability) == LF_OK &&
      capability == 1U;
  const int media_ok = cgb_mbc1_copy_matches(instance, UINT8_C(0xFF), 0U,
                                             NULL);
  (void)lf_destroy(&instance);
  if (!profile_ok || !media_ok) {
    return fail("CGB MBC1 preflight assertion: profile revision or initial media differed");
  }
  (void)puts("gabbaboy_source_cgb_mbc1_preflight: profile=api1/behavior3 native=80/03/00/02 media=8192 result=pass");
  return EXIT_SUCCESS;
}

static int verify_cgb_mbc1_media(void) {
  uint8_t rom[LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES];
  uint8_t saved[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT];
  uint8_t restorer_before[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT];
  uint8_t restorer_after[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT];
  lf_instance *writer = NULL;
  lf_instance *restorer = NULL;
  if (lf_build_gabbaboy_cgb_mbc1_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session_for_route(&k_save_route_cgb_mbc1, rom, sizeof(rom),
                              &writer) ||
      !open_session_for_route(&k_save_route_cgb_mbc1, rom, sizeof(rom),
                              &restorer)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("CGB MBC1 media assertion: exact native cartridge was not admitted");
  }
  if (!cgb_mbc1_copy_matches(writer, UINT8_C(0xFF), 0U, NULL) ||
      !cgb_mbc1_copy_matches(restorer, UINT8_C(0xFF), 0U,
                             restorer_before) ||
      !save_advance_frame_for(&k_save_route_cgb_mbc1, writer, 1U) ||
      !cgb_mbc1_copy_matches(writer, UINT8_C(0), 1U, NULL) ||
      !cgb_mbc1_copy_matches(restorer, UINT8_C(0xFF), 0U,
                             restorer_after) ||
      memcmp(restorer_before, restorer_after, sizeof(restorer_before)) != 0 ||
      !save_advance_frame_for(&k_save_route_cgb_mbc1, writer, 2U) ||
      !cgb_mbc1_copy_matches(writer, UINT8_C(1), 2U, saved) ||
      !save_advance_frame_for(&k_save_route_cgb_mbc1, writer, 3U) ||
      !cgb_mbc1_copy_matches(writer, UINT8_C(2), 3U, NULL) ||
      !lf_gabbaboy_cgb_mbc1_media_matches(saved, sizeof(saved), UINT8_C(1)) ||
      !cgb_mbc1_copy_matches(restorer, UINT8_C(0xFF), 0U, NULL)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("CGB MBC1 media assertion: independent instances or literal checkpoints differed");
  }
  (void)lf_destroy(&writer);
  if (lf_import_media(restorer, LF_GABBABOY_CGB_MBC1_MEDIA_ID, saved,
                      sizeof(saved)) != LF_OK ||
      !cgb_mbc1_copy_matches(restorer, UINT8_C(1), 1U, NULL) ||
      lf_import_media(restorer, LF_GABBABOY_CGB_MBC1_MEDIA_ID, saved,
                      sizeof(saved)) != LF_OK ||
      !cgb_mbc1_copy_matches(restorer, UINT8_C(1), 1U, NULL) ||
      !save_advance_frame_for(&k_save_route_cgb_mbc1, restorer, 1U) ||
      !cgb_mbc1_copy_matches(restorer, UINT8_C(2), 2U, NULL)) {
    (void)lf_destroy(&restorer);
    return fail("CGB MBC1 media assertion: import generation or continuation differed");
  }
  (void)lf_destroy(&restorer);
  (void)puts("gabbaboy_source_cgb_mbc1_media: identity=gabbaboy-cgb-mbc1-battery-v1 extent=8192 generation=0,1,2,3 import=changed+1 identical=stable ownership=isolated result=pass");
  return EXIT_SUCCESS;
}

static int verify_cgb_mbc5_preflight(void) {
  uint8_t rom[LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  uint32_t capability = 0U;
  if (lf_build_gabbaboy_cgb_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      rom[0x0143U] != 0x80U || rom[0x0147U] != 0x1BU ||
      rom[0x0148U] != 0x00U || rom[0x0149U] != 0x02U) {
    return fail("CGB MBC5 preflight assertion: generated header was not exact");
  }
  if (!open_session_for_route(&k_save_route_cgb_mbc5, rom, sizeof(rom),
                              &instance)) {
    return fail("CGB MBC5 preflight assertion: exact native fixture admission was refused");
  }
  const int profile_ok =
      lf_get_profile("gabbaboy-cgb-v1", "gabbaboy-cgb-default", &profile) ==
          LF_OK &&
      profile.api_revision == 1U && profile.behavior_revision == 3U &&
      profile.media_extent_bytes == 0U &&
      lf_get_capability("gabbaboy-cgb-v1", "gabbaboy-cgb-default",
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &capability) == LF_OK &&
      capability == 1U;
  const int media_ok = cgb_mbc5_copy_matches(instance, UINT8_C(0xFF), 0U,
                                             NULL);
  (void)lf_destroy(&instance);
  if (!profile_ok || !media_ok) {
    return fail("CGB MBC5 preflight assertion: profile revision or initial media differed");
  }
  (void)puts("gabbaboy_source_cgb_mbc5_preflight: profile=api1/behavior3 native=80/1B/00/02 media=8192 result=pass");
  return EXIT_SUCCESS;
}

static int verify_cgb_mbc5_media(void) {
  uint8_t rom[LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES];
  uint8_t saved[LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT];
  lf_instance *writer = NULL;
  lf_instance *restorer = NULL;
  if (lf_build_gabbaboy_cgb_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session_for_route(&k_save_route_cgb_mbc5, rom, sizeof(rom),
                              &writer) ||
      !open_session_for_route(&k_save_route_cgb_mbc5, rom, sizeof(rom),
                              &restorer)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("CGB MBC5 media assertion: exact native cartridge was not admitted");
  }
  if (!cgb_mbc5_copy_matches(writer, UINT8_C(0xFF), 0U, NULL) ||
      !save_advance_frame_for(&k_save_route_cgb_mbc5, writer, 1U) ||
      !cgb_mbc5_copy_matches(writer, UINT8_C(0), 1U, NULL) ||
      !save_advance_frame_for(&k_save_route_cgb_mbc5, writer, 2U) ||
      !cgb_mbc5_copy_matches(writer, UINT8_C(1), 2U, saved) ||
      !lf_gabbaboy_cgb_mbc5_media_matches(saved, sizeof(saved), UINT8_C(1)) ||
      !save_advance_frame_for(&k_save_route_cgb_mbc5, writer, 3U) ||
      !cgb_mbc5_copy_matches(writer, UINT8_C(2), 3U, NULL) ||
      !lf_gabbaboy_cgb_mbc5_media_matches(saved, sizeof(saved), UINT8_C(1)) ||
      !cgb_mbc5_copy_matches(restorer, UINT8_C(0xFF), 0U, NULL)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("CGB MBC5 media assertion: full-span fixture checkpoints differed");
  }
  (void)lf_destroy(&writer);
  if (lf_import_media(restorer, LF_GABBABOY_CGB_MBC5_MEDIA_ID, saved,
                      sizeof(saved)) != LF_OK ||
      !cgb_mbc5_copy_matches(restorer, UINT8_C(1), 1U, NULL) ||
      lf_import_media(restorer, LF_GABBABOY_CGB_MBC5_MEDIA_ID, saved,
                      sizeof(saved)) != LF_OK ||
      !cgb_mbc5_copy_matches(restorer, UINT8_C(1), 1U, NULL) ||
      !save_advance_frame_for(&k_save_route_cgb_mbc5, restorer, 1U) ||
      !cgb_mbc5_copy_matches(restorer, UINT8_C(2), 2U, NULL)) {
    (void)lf_destroy(&restorer);
    return fail("CGB MBC5 media assertion: import generation or continuation differed");
  }
  (void)lf_destroy(&restorer);
  (void)puts("gabbaboy_source_cgb_mbc5_media: identity=gabbaboy-cgb-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass");
  return EXIT_SUCCESS;
}

static int verify_mbc5_profile(void) {
  uint32_t capability = 0U;
  lf_profile profile = {.struct_size = sizeof(profile)};
  if (lf_get_profile("gabbaboy-dmg-v1", "gabbaboy-dmg-default", &profile) !=
          LF_OK ||
      !profile_matches(&profile) ||
      lf_get_capability("gabbaboy-dmg-v1", "gabbaboy-dmg-default",
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &capability) != LF_OK ||
      capability != 1U) {
    return fail("MBC5 profile assertion: DMG profile, API/behavior revision, content-selected extent, or caller media-copy capability differed");
  }
  (void)puts("gabbaboy_source_mbc5_profile: api=1 behavior=3 capability=caller-media-copy extent=content-selected result=pass");
  return EXIT_SUCCESS;
}

static int verify_mbc5_media(void) {
  uint8_t rom[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  uint8_t saved[LF_GABBABOY_MBC5_MEDIA_EXTENT];
  lf_instance *writer = NULL;
  lf_instance *restorer = NULL;
  if (lf_build_gabbaboy_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      rom[0x0147U] != 0x1BU || rom[0x0148U] != 0x00U ||
      rom[0x0149U] != 0x02U ||
      !open_session(rom, sizeof(rom), &writer) ||
      !open_session(rom, sizeof(rom), &restorer)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("MBC5 media assertion: exact generated $1B/00/02 cartridge was not admitted");
  }
  if (!mbc5_copy_matches(writer, UINT8_C(0xFF), 0U, NULL) ||
      !battery_advance_frame(writer, 1U) ||
      !mbc5_copy_matches(writer, 0U, 1U, NULL) ||
      !battery_advance_frame(writer, 2U) ||
      !mbc5_copy_matches(writer, 1U, 2U, saved) ||
      !lf_gabbaboy_mbc5_media_matches(saved, sizeof(saved), 1U) ||
      !battery_advance_frame(writer, 3U) ||
      !mbc5_copy_matches(writer, 2U, 3U, NULL) ||
      !lf_gabbaboy_mbc5_media_matches(saved, sizeof(saved), 1U)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("MBC5 media assertion: full-span source checkpoints or caller-owned copy changed");
  }
  (void)lf_destroy(&writer);
  if (lf_import_media(restorer, LF_GABBABOY_MBC5_MEDIA_ID, saved,
                      sizeof(saved)) != LF_OK ||
      !mbc5_copy_matches(restorer, 1U, 1U, NULL) ||
      !battery_advance_frame(restorer, 1U) ||
      !mbc5_copy_matches(restorer, 2U, 2U, NULL)) {
    (void)lf_destroy(&restorer);
    return fail("MBC5 media assertion: changed import was not visible before advance and continued to the next checkpoint");
  }
  (void)lf_destroy(&restorer);
  (void)puts("gabbaboy_source_mbc5_media: identity=gabbaboy-dmg-mbc5-battery-v1 extent=8192 generation=0,1,2 import=changed+1 result=pass");
  return EXIT_SUCCESS;
}

typedef struct mbc5_replacement_case {
  uint8_t cartridge_type;
  uint8_t rom_size_code;
  uint8_t ram_size_code;
  size_t content_size;
  int corrupt_checksum;
  lf_status expected_status;
} mbc5_replacement_case;

static int mbc5_replacement_refuses_and_preserves(
    lf_instance *target, lf_instance *control, uint64_t frame,
    const mbc5_replacement_case *test_case) {
  uint8_t candidate[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = candidate,
      .content_size_bytes = test_case->content_size,
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  const uint8_t before_progress = frame == 2U ? 0U : (uint8_t)(frame - 2U);
  const uint64_t before_generation = frame - 1U;
  const uint8_t after_progress = (uint8_t)(frame - 1U);
  if (lf_build_gabbaboy_mbc5_fixture(candidate, sizeof(candidate)) !=
      sizeof(candidate)) {
    return 0;
  }
  candidate[0x0147U] = test_case->cartridge_type;
  candidate[0x0148U] = test_case->rom_size_code;
  candidate[0x0149U] = test_case->ram_size_code;
  repair_header_checksum(candidate);
  if (test_case->corrupt_checksum != 0) {
    candidate[0x014DU] ^= UINT8_C(1);
  }
  if (!mbc5_copy_matches(target, before_progress, before_generation, NULL) ||
      !mbc5_copy_matches(control, before_progress, before_generation, NULL)) {
    return 0;
  }
  const lf_status status = lf_load(target, &request, &result);
  if (status != test_case->expected_status || result.loaded != 1U ||
      result.content_size_bytes != LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES ||
      !mbc5_copy_matches(target, before_progress, before_generation, NULL)) {
    return 0;
  }
  return battery_advance_frame(target, frame) &&
         battery_advance_frame(control, frame) &&
         mbc5_copy_matches(target, after_progress, frame, NULL) &&
         mbc5_copy_matches(control, after_progress, frame, NULL);
}

static int verify_mbc5_admission(void) {
  static const mbc5_replacement_case cases[] = {
      {0x19U, 0x00U, 0x00U, 32768U, 0, LF_UNSUPPORTED},
      {0x1AU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x1BU, 0x00U, 0x00U, 32768U, 0, LF_UNSUPPORTED},
      {0x1BU, 0x00U, 0x03U, 32768U, 0, LF_UNSUPPORTED},
      {0x1CU, 0x00U, 0x00U, 32768U, 0, LF_UNSUPPORTED},
      {0x1DU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x1EU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x1BU, 0x01U, 0x02U, 32768U, 0, LF_INVALID_ARGUMENT},
      {0x1BU, 0x00U, 0x02U, 32767U, 0, LF_INVALID_ARGUMENT},
      {0x1BU, 0x00U, 0x02U, 32768U, 1, LF_INVALID_ARGUMENT},
  };
  uint8_t rom[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  if (lf_build_gabbaboy_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session(rom, sizeof(rom), &target) ||
      !open_session(rom, sizeof(rom), &control) ||
      !battery_advance_frame(target, 1U) ||
      !battery_advance_frame(control, 1U) ||
      !mbc5_copy_matches(target, 0U, 1U, NULL) ||
      !mbc5_copy_matches(control, 0U, 1U, NULL)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return fail("MBC5 admission assertion: could not prepare matching active guests");
  }
  uint64_t frame = 2U;
  for (size_t index = 0U; index < sizeof(cases) / sizeof(cases[0]); ++index) {
    if (!mbc5_replacement_refuses_and_preserves(
            target, control, frame, &cases[index])) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      return fail("MBC5 admission assertion: unsupported type/geometry/content replaced or changed the active guest");
    }
    ++frame;
  }
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  (void)puts("gabbaboy_source_mbc5_admission: accepted=$1B/00/02 rejected=other-topology active=preserved result=pass");
  return EXIT_SUCCESS;
}

static int mbc5_copy_capacity(lf_instance *instance, size_t capacity) {
  uint8_t storage[LF_GABBABOY_MBC5_MEDIA_EXTENT + 2U];
  const char *const sentinel_identity = "caller-sentinel";
  lf_media_info info = {.struct_size = sizeof(info),
                        .identity = sentinel_identity,
                        .extent_bytes = 0x1234U,
                        .guest_generation = UINT64_C(0x5678)};
  memset(storage, 0xA5, sizeof(storage));
  const lf_status status = lf_copy_media(instance, storage + 1U, capacity,
                                         &info);
  if (capacity < LF_GABBABOY_MBC5_MEDIA_EXTENT) {
    if (status != LF_BUFFER_TOO_SMALL || info.identity != sentinel_identity ||
        info.extent_bytes != 0x1234U ||
        info.guest_generation != UINT64_C(0x5678)) {
      return 0;
    }
    for (size_t index = 0U; index < sizeof(storage); ++index) {
      if (storage[index] != 0xA5U) {
        return 0;
      }
    }
    return 1;
  }
  return status == LF_OK && info.identity != NULL &&
         strcmp(info.identity, LF_GABBABOY_MBC5_MEDIA_ID) == 0 &&
         info.extent_bytes == LF_GABBABOY_MBC5_MEDIA_EXTENT &&
         info.guest_generation == 0U && storage[0] == 0xA5U &&
         storage[LF_GABBABOY_MBC5_MEDIA_EXTENT + 1U] == 0xA5U &&
         lf_gabbaboy_mbc5_media_matches(storage + 1U,
                                        LF_GABBABOY_MBC5_MEDIA_EXTENT,
                                        UINT8_C(0xFF));
}

static int verify_mbc5_refusals(void) {
  uint8_t rom[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  uint8_t other_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t payload[LF_GABBABOY_MBC5_MEDIA_EXTENT];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_instance *unloaded = NULL;
  lf_instance *rom_only = NULL;
  if (lf_build_gabbaboy_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      lf_build_gabbaboy_fixture(other_rom, sizeof(other_rom)) !=
          sizeof(other_rom) ||
      !open_session(rom, sizeof(rom), &target) ||
      !open_session(rom, sizeof(rom), &control) ||
      !open_session(other_rom, sizeof(other_rom), &rom_only) ||
      lf_create("gabbaboy-dmg-v1", NULL, &unloaded) != LF_OK ||
      !mbc5_copy_capacity(target, 0U) ||
      !mbc5_copy_capacity(target, LF_GABBABOY_MBC5_MEDIA_EXTENT - 1U) ||
      !mbc5_copy_capacity(target, LF_GABBABOY_MBC5_MEDIA_EXTENT) ||
      !mbc5_copy_capacity(target, LF_GABBABOY_MBC5_MEDIA_EXTENT + 1U)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    (void)lf_destroy(&unloaded);
    (void)lf_destroy(&rom_only);
    return fail("MBC5 refusal assertion: setup or copy-capacity/sentinel checks failed");
  }
  memset(payload, 0x5A, sizeof(payload));
  int okay = lf_import_media(target, "gabbaboy-dmg-mbc1-battery-v1",
                             payload, sizeof(payload)) == LF_UNSUPPORTED &&
             mbc5_copy_matches(target, UINT8_C(0xFF), 0U, NULL) &&
             lf_import_media(target, LF_GABBABOY_MBC5_MEDIA_ID, payload,
                             sizeof(payload) - 1U) == LF_INVALID_ARGUMENT &&
             mbc5_copy_matches(target, UINT8_C(0xFF), 0U, NULL) &&
             lf_import_media(target, LF_GABBABOY_MBC5_MEDIA_ID, payload,
                             sizeof(payload) + 1U) == LF_INVALID_ARGUMENT &&
             mbc5_copy_matches(target, UINT8_C(0xFF), 0U, NULL) &&
             lf_import_media(unloaded, LF_GABBABOY_MBC5_MEDIA_ID, payload,
                             sizeof(payload)) == LF_INVALID_ARGUMENT &&
             lf_import_media(rom_only, LF_GABBABOY_MBC5_MEDIA_ID, payload,
                             sizeof(payload)) == LF_UNSUPPORTED;
  uint8_t copy_sentinel[LF_GABBABOY_MBC5_MEDIA_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info),
                        .identity = "caller-sentinel",
                        .extent_bytes = 17U,
                        .guest_generation = 29U};
  memset(copy_sentinel, 0xA5, sizeof(copy_sentinel));
  okay &= lf_copy_media(rom_only, copy_sentinel, sizeof(copy_sentinel),
                        &info) == LF_UNSUPPORTED;
  okay &= info.identity != NULL &&
          strcmp(info.identity, "caller-sentinel") == 0 &&
          info.extent_bytes == 17U && info.guest_generation == 29U;
  okay &= copy_sentinel[0] == 0xA5U &&
          copy_sentinel[sizeof(copy_sentinel) - 1U] == 0xA5U;
  okay &= battery_advance_frame(target, 1U) &&
          battery_advance_frame(control, 1U) &&
          mbc5_copy_matches(target, 0U, 1U, NULL) &&
          mbc5_copy_matches(control, 0U, 1U, NULL);
  okay &= lf_import_media(target, LF_GABBABOY_MBC5_MEDIA_ID, payload,
                          sizeof(payload)) == LF_INVALID_ARGUMENT &&
          mbc5_copy_matches(target, 0U, 1U, NULL) &&
          mbc5_copy_matches(control, 0U, 1U, NULL);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  (void)lf_destroy(&unloaded);
  (void)lf_destroy(&rom_only);
  if (!okay) {
    return fail("MBC5 refusal assertion: rejected media operations changed the guest, media, generation, or caller outputs");
  }
  (void)puts("gabbaboy_source_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,advance preservation=pass");
  return EXIT_SUCCESS;
}

typedef struct cgb_mbc5_replacement_case {
  uint8_t cgb_flag;
  uint8_t cartridge_type;
  uint8_t rom_size_code;
  uint8_t ram_size_code;
  size_t content_size;
  int corrupt_checksum;
  lf_status expected_status;
} cgb_mbc5_replacement_case;

static int cgb_mbc5_replacement_refuses_and_preserves(
    lf_instance *target, lf_instance *control, lf_instance *unloaded,
    uint64_t next_frame, const cgb_mbc5_replacement_case *test_case) {
  uint8_t candidate[LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES + 1U];
  const size_t rom_size = LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES;
  const uint8_t before_progress =
      next_frame == 1U ? UINT8_C(0xFF) : (uint8_t)(next_frame - 2U);
  const uint64_t before_generation = next_frame - 1U;
  const uint8_t after_progress = (uint8_t)(next_frame - 1U);
  if (test_case == NULL ||
      lf_build_gabbaboy_cgb_mbc5_fixture(candidate, sizeof(candidate)) !=
          rom_size) {
    return 0;
  }
  candidate[0x0143U] = test_case->cgb_flag;
  candidate[0x0147U] = test_case->cartridge_type;
  candidate[0x0148U] = test_case->rom_size_code;
  candidate[0x0149U] = test_case->ram_size_code;
  repair_header_checksum(candidate);
  if (test_case->corrupt_checksum != 0) {
    candidate[0x014DU] ^= UINT8_C(1);
  }
  if (!cgb_mbc5_copy_matches(target, before_progress, before_generation,
                             NULL) ||
      !cgb_mbc5_copy_matches(control, before_progress, before_generation,
                             NULL)) {
    return 0;
  }
  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = candidate,
      .content_size_bytes = test_case->content_size,
      .configuration_id = "gabbaboy-cgb-default",
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  const lf_status loaded_status = lf_load(target, &request, &result);
  if (loaded_status != test_case->expected_status || result.loaded != 1U ||
      result.content_size_bytes != rom_size ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id, "gabbaboy-cgb-default") != 0 ||
      !cgb_mbc5_copy_matches(target, before_progress, before_generation,
                             NULL)) {
    (void)fprintf(stderr,
                  "gabbaboy_cgb_mbc5_admission_detail: phase=loaded flag=%02X type=%02X rom=%02X ram=%02X size=%zu status=%d expected=%d loaded=%u content=%zu\n",
                  (unsigned)test_case->cgb_flag,
                  (unsigned)test_case->cartridge_type,
                  (unsigned)test_case->rom_size_code,
                  (unsigned)test_case->ram_size_code,
                  test_case->content_size, (int)loaded_status,
                  (int)test_case->expected_status, (unsigned)result.loaded,
                  result.content_size_bytes);
    return 0;
  }

  lf_load_result unloaded_result = {.struct_size = sizeof(unloaded_result)};
  const lf_status unloaded_status =
      lf_load(unloaded, &request, &unloaded_result);
  if (unloaded_status != test_case->expected_status ||
      unloaded_result.loaded != 0U ||
      unloaded_result.content_size_bytes != 0U ||
      unloaded_result.effective_configuration_id != NULL) {
    (void)fprintf(stderr,
                  "gabbaboy_cgb_mbc5_admission_detail: phase=unloaded flag=%02X type=%02X rom=%02X ram=%02X size=%zu status=%d expected=%d loaded=%u content=%zu\n",
                  (unsigned)test_case->cgb_flag,
                  (unsigned)test_case->cartridge_type,
                  (unsigned)test_case->rom_size_code,
                  (unsigned)test_case->ram_size_code,
                  test_case->content_size, (int)unloaded_status,
                  (int)test_case->expected_status,
                  (unsigned)unloaded_result.loaded,
                  unloaded_result.content_size_bytes);
    return 0;
  }
  const int target_advanced = save_advance_frame_for(
      &k_save_route_cgb_mbc5, target, next_frame);
  const int control_advanced = save_advance_frame_for(
      &k_save_route_cgb_mbc5, control, next_frame);
  const int target_matches =
      cgb_mbc5_copy_matches(target, after_progress, next_frame, NULL);
  const int control_matches =
      cgb_mbc5_copy_matches(control, after_progress, next_frame, NULL);
  if (!target_advanced || !control_advanced || !target_matches ||
      !control_matches) {
    (void)fprintf(stderr,
                  "gabbaboy_cgb_mbc5_admission_detail: phase=continuation next=%" PRIu64 " target-advance=%d control-advance=%d target-media=%d control-media=%d\n",
                  next_frame, target_advanced, control_advanced,
                  target_matches, control_matches);
    return 0;
  }
  return 1;
}

static int verify_cgb_mbc5_admission(const char *failure_injection) {
  static const cgb_mbc5_replacement_case cases[] = {
      {0x80U, 0x19U, 0x00U, 0x00U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x1AU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x13U, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x1EU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x1BU, 0x01U, 0x02U, 32768U, 0, LF_INVALID_ARGUMENT},
      {0x80U, 0x1BU, 0x00U, 0x01U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x1BU, 0x00U, 0x03U, 32768U, 0, LF_UNSUPPORTED},
      {0x00U, 0x1BU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0xC0U, 0x1BU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x84U, 0x1BU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x1BU, 0x00U, 0x02U, 32768U, 1, LF_INVALID_ARGUMENT},
      {0x80U, 0x1BU, 0x00U, 0x02U, 32767U, 0, LF_INVALID_ARGUMENT},
      {0x80U, 0x1BU, 0x00U, 0x02U, 32769U, 0, LF_LIMIT_EXCEEDED},
  };
  uint8_t rom[LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_instance *unloaded = NULL;
  if (lf_build_gabbaboy_cgb_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session_for_route(&k_save_route_cgb_mbc5, rom, sizeof(rom),
                              &target) ||
      !open_session_for_route(&k_save_route_cgb_mbc5, rom, sizeof(rom),
                              &control) ||
      lf_create("gabbaboy-cgb-v1", NULL, &unloaded) != LF_OK ||
      !cgb_mbc5_copy_matches(target, UINT8_C(0xFF), 0U, NULL) ||
      !cgb_mbc5_copy_matches(control, UINT8_C(0xFF), 0U, NULL)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    (void)lf_destroy(&unloaded);
    return fail("CGB MBC5 admission assertion: exact active guests could not be prepared");
  }
  uint64_t next_frame = 1U;
  if (failure_injection != NULL &&
      strcmp(failure_injection, "replacement-matrix") == 0) {
    cgb_mbc5_replacement_case wrong_expectation = cases[0];
    wrong_expectation.expected_status = LF_OK;
    (void)fprintf(stderr,
                  "gabbaboy_cgb_mbc5_admission_injection: kind=replacement-matrix result=forced-failure\n");
    const int helper_ok = cgb_mbc5_replacement_refuses_and_preserves(
        target, control, unloaded, next_frame, &wrong_expectation);
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    (void)lf_destroy(&unloaded);
    if (helper_ok) {
      return fail("CGB MBC5 admission assertion: replacement helper failure was not propagated");
    }
    return fail("CGB MBC5 admission assertion: injected replacement-helper failure was propagated");
  }
  for (size_t index = 0U; index < sizeof(cases) / sizeof(cases[0]); ++index) {
    if (!cgb_mbc5_replacement_refuses_and_preserves(
            target, control, unloaded, next_frame, &cases[index])) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      (void)lf_destroy(&unloaded);
      return fail("CGB MBC5 admission assertion: malformed or neighboring cartridge replaced an active guest or changed its continuation");
    }
    ++next_frame;
  }
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  (void)lf_destroy(&unloaded);
  (void)puts("gabbaboy_source_cgb_mbc5_admission: accepted=80/1B/00/02 rejected=neighboring-topology,compatibility active=preserved result=pass");
  return EXIT_SUCCESS;
}

static int cgb_mbc5_copy_capacity(lf_instance *instance, size_t capacity,
                                  int force_failure) {
  uint8_t storage[LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT + 2U];
  const char *const sentinel_identity = "caller-sentinel";
  lf_media_info info = {.struct_size = sizeof(info),
                        .identity = sentinel_identity,
                        .extent_bytes = 0x1234U,
                        .guest_generation = UINT64_C(0x5678)};
  if (force_failure != 0) {
    (void)fprintf(stderr,
                  "gabbaboy_cgb_mbc5_refusal_injection: kind=copy-import result=forced-failure\n");
    return 0;
  }
  memset(storage, 0xA5, sizeof(storage));
  const lf_status status = lf_copy_media(instance, storage + 1U, capacity,
                                         &info);
  if (capacity < LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT) {
    if (status != LF_BUFFER_TOO_SMALL || info.identity != sentinel_identity ||
        info.extent_bytes != 0x1234U ||
        info.guest_generation != UINT64_C(0x5678)) {
      return 0;
    }
    for (size_t index = 0U; index < sizeof(storage); ++index) {
      if (storage[index] != 0xA5U) {
        return 0;
      }
    }
    return 1;
  }
  return status == LF_OK && info.identity != NULL &&
         strcmp(info.identity, LF_GABBABOY_CGB_MBC5_MEDIA_ID) == 0 &&
         info.extent_bytes == LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT &&
         info.guest_generation == 0U && storage[0] == 0xA5U &&
         storage[LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT + 1U] == 0xA5U &&
         lf_gabbaboy_cgb_mbc5_media_matches(
             storage + 1U, LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT, UINT8_C(0xFF));
}

static int cgb_mbc5_import_refusal_preserves(
    lf_instance *instance, const char *identity, const uint8_t *source,
    size_t extent_bytes, lf_status expected_status, uint8_t expected_progress,
    uint64_t expected_generation) {
  return lf_import_media(instance, identity, source, extent_bytes) ==
             expected_status &&
         cgb_mbc5_copy_matches(instance, expected_progress,
                               expected_generation, NULL);
}

static int verify_cgb_mbc5_refusals(const char *failure_injection) {
  uint8_t rom[LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES];
  uint8_t storage[LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT + 2U];
  uint8_t payload[LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT];
  uint8_t before[LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_instance *restorer = NULL;
  lf_instance *unloaded = NULL;
  lf_instance *rom_only = NULL;
  if (lf_build_gabbaboy_cgb_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session_for_route(&k_save_route_cgb_mbc5, rom, sizeof(rom),
                              &target) ||
      !open_session_for_route(&k_save_route_cgb_mbc5, rom, sizeof(rom),
                              &control) ||
      !open_session_for_route(&k_save_route_cgb_mbc5, rom, sizeof(rom),
                              &restorer) ||
      lf_create("gabbaboy-cgb-v1", NULL, &unloaded) != LF_OK ||
      !cgb_mbc5_copy_capacity(
          target, 0U,
          failure_injection != NULL &&
              strcmp(failure_injection, "copy-import") == 0) ||
      !cgb_mbc5_copy_capacity(target,
                              LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT - 1U, 0) ||
      !cgb_mbc5_copy_capacity(target,
                              LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT, 0) ||
      !cgb_mbc5_copy_capacity(target,
                              LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT + 1U, 0)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    (void)lf_destroy(&restorer);
    (void)lf_destroy(&unloaded);
    return fail("CGB MBC5 refusal assertion: setup or copy-capacity sentinels failed");
  }

  int okay = 1;
  memset(storage, 0xA5, sizeof(storage));
  lf_media_info info = {.struct_size = sizeof(info),
                        .identity = "caller-sentinel",
                        .extent_bytes = 17U,
                        .guest_generation = 29U};
  okay &= lf_copy_media(NULL, storage, LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT,
                        &info) == LF_INVALID_ARGUMENT &&
          info.identity != NULL && strcmp(info.identity, "caller-sentinel") == 0 &&
          info.extent_bytes == 17U && info.guest_generation == 29U &&
          storage[0] == 0xA5U;
  okay &= lf_copy_media(target, NULL, LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT,
                        &info) == LF_INVALID_ARGUMENT &&
          info.identity != NULL && strcmp(info.identity, "caller-sentinel") == 0 &&
          info.extent_bytes == 17U && info.guest_generation == 29U;
  okay &= lf_copy_media(target, storage, LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT,
                        NULL) == LF_INVALID_ARGUMENT && storage[0] == 0xA5U;
  lf_media_info bad_info = {.struct_size = sizeof(info) - 1U,
                            .identity = "caller-sentinel",
                            .extent_bytes = 17U,
                            .guest_generation = 29U};
  okay &= lf_copy_media(target, storage, LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT,
                        &bad_info) == LF_INVALID_ARGUMENT &&
          bad_info.identity != NULL &&
          strcmp(bad_info.identity, "caller-sentinel") == 0 &&
          bad_info.extent_bytes == 17U && bad_info.guest_generation == 29U &&
          storage[0] == 0xA5U;
  okay &= lf_copy_media(unloaded, storage,
                        LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT, &info) ==
              LF_INVALID_ARGUMENT &&
          info.identity != NULL && strcmp(info.identity, "caller-sentinel") == 0 &&
          info.extent_bytes == 17U && info.guest_generation == 29U;

  uint8_t invalid_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  okay &= lf_build_gabbaboy_cgb_fixture(invalid_rom, sizeof(invalid_rom)) ==
          sizeof(invalid_rom) &&
          open_session_for_route(&k_save_route_cgb_mbc5, invalid_rom,
                                 sizeof(invalid_rom), &rom_only);
  memset(storage, 0xA5, sizeof(storage));
  info = (lf_media_info){.struct_size = sizeof(info),
                         .identity = "caller-sentinel",
                         .extent_bytes = 17U,
                         .guest_generation = 29U};
  okay &= lf_copy_media(rom_only, storage,
                        LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT, &info) ==
              LF_UNSUPPORTED &&
          info.identity != NULL && strcmp(info.identity, "caller-sentinel") == 0 &&
          info.extent_bytes == 17U && info.guest_generation == 29U &&
          storage[0] == 0xA5U && storage[sizeof(storage) - 1U] == 0xA5U;

  memset(payload, 0x5A, sizeof(payload));
  okay &= cgb_mbc5_import_refusal_preserves(
      target, NULL, payload, sizeof(payload), LF_INVALID_ARGUMENT,
      UINT8_C(0xFF), 0U) &&
      cgb_mbc5_import_refusal_preserves(
          target, "", payload, sizeof(payload), LF_INVALID_ARGUMENT,
          UINT8_C(0xFF), 0U) &&
      cgb_mbc5_import_refusal_preserves(
          target, "unknown-battery", payload, sizeof(payload), LF_UNSUPPORTED,
          UINT8_C(0xFF), 0U) &&
      cgb_mbc5_import_refusal_preserves(
          target, LF_GABBABOY_MBC5_MEDIA_ID, payload, sizeof(payload),
          LF_UNSUPPORTED, UINT8_C(0xFF), 0U) &&
      cgb_mbc5_import_refusal_preserves(
          target, LF_GABBABOY_CGB_MBC5_MEDIA_ID, payload, 0U,
          LF_INVALID_ARGUMENT, UINT8_C(0xFF), 0U) &&
      cgb_mbc5_import_refusal_preserves(
          target, LF_GABBABOY_CGB_MBC5_MEDIA_ID, payload,
          sizeof(payload) - 1U, LF_INVALID_ARGUMENT, UINT8_C(0xFF), 0U) &&
      cgb_mbc5_import_refusal_preserves(
          target, LF_GABBABOY_CGB_MBC5_MEDIA_ID, payload,
          sizeof(payload) + 1U, LF_INVALID_ARGUMENT, UINT8_C(0xFF), 0U) &&
      lf_import_media(unloaded, LF_GABBABOY_CGB_MBC5_MEDIA_ID, payload,
                      sizeof(payload)) == LF_INVALID_ARGUMENT &&
      lf_import_media(rom_only, LF_GABBABOY_CGB_MBC5_MEDIA_ID, payload,
                      sizeof(payload)) == LF_UNSUPPORTED;

  if (!save_advance_frame_for(&k_save_route_cgb_mbc5, target, 1U) ||
      !save_advance_frame_for(&k_save_route_cgb_mbc5, control, 1U) ||
      !cgb_mbc5_copy_matches(target, 0U, 1U, NULL) ||
      !cgb_mbc5_copy_matches(control, 0U, 1U, NULL)) {
    okay = 0;
  }
  okay &= cgb_mbc5_import_refusal_preserves(
      target, LF_GABBABOY_CGB_MBC5_MEDIA_ID, payload, sizeof(payload),
      LF_INVALID_ARGUMENT, 0U, 1U) &&
      cgb_mbc5_copy_matches(control, 0U, 1U, NULL);

  const lf_run_request zero_work = {
      .struct_size = sizeof(zero_work),
      .work_units = 0U,
  };
  lf_run_result zero_result = {.struct_size = sizeof(zero_result)};
  okay &= lf_advance(restorer, &zero_work, &zero_result) == LF_OK &&
          zero_result.actual_units == 0U && zero_result.cumulative_units == 0U &&
          zero_result.video_valid == 0U && zero_result.audio_valid == 0U &&
          zero_result.video_extent_bytes == 0U &&
          zero_result.audio_produced_samples == 0U &&
          cgb_mbc5_copy_matches(restorer, UINT8_C(0xFF), 0U, NULL);

  lf_media_info captured_info = {.struct_size = sizeof(captured_info)};
  okay &= lf_copy_media(target, before, sizeof(before), &captured_info) == LF_OK &&
          captured_info.identity != NULL &&
          strcmp(captured_info.identity, LF_GABBABOY_CGB_MBC5_MEDIA_ID) == 0 &&
          captured_info.guest_generation == 1U &&
          lf_gabbaboy_cgb_mbc5_media_matches(before, sizeof(before), 0U) &&
          lf_import_media(restorer, LF_GABBABOY_CGB_MBC5_MEDIA_ID, before,
                          sizeof(before)) == LF_OK &&
          cgb_mbc5_copy_matches(restorer, 0U, 1U, NULL) &&
          lf_import_media(restorer, LF_GABBABOY_CGB_MBC5_MEDIA_ID, before,
                          sizeof(before)) == LF_OK &&
          cgb_mbc5_copy_matches(restorer, 0U, 1U, NULL);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  (void)lf_destroy(&restorer);
  (void)lf_destroy(&unloaded);
  (void)lf_destroy(&rom_only);
  if (!okay) {
    return fail("CGB MBC5 refusal assertion: invalid media calls changed caller outputs, live media, generation, or continuation");
  }
  (void)puts("gabbaboy_source_cgb_mbc5_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation result=pass");
  return EXIT_SUCCESS;
}

typedef struct cgb_mbc1_replacement_case {
  uint8_t cgb_flag;
  uint8_t cartridge_type;
  uint8_t rom_size_code;
  uint8_t ram_size_code;
  size_t content_size;
  int corrupt_checksum;
  lf_status expected_status;
} cgb_mbc1_replacement_case;

static int cgb_mbc1_replacement_refuses_and_preserves(
    lf_instance *target, lf_instance *control, lf_instance *unloaded,
    uint64_t next_frame, const cgb_mbc1_replacement_case *test_case) {
  uint8_t candidate[LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES * 2U];
  const size_t rom_size = LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES;
  const uint8_t before_progress =
      next_frame == 1U ? UINT8_C(0xFF) : (uint8_t)(next_frame - 2U);
  const uint64_t before_generation = next_frame - 1U;
  const uint8_t after_progress = (uint8_t)(next_frame - 1U);
  memset(candidate, 0xFF, sizeof(candidate));
  if (test_case == NULL ||
      lf_build_gabbaboy_cgb_mbc1_fixture(candidate, sizeof(candidate)) !=
          rom_size) {
    return 0;
  }
  if (test_case->content_size > rom_size) {
    memcpy(candidate + rom_size, candidate, rom_size);
  }
  candidate[0x0143U] = test_case->cgb_flag;
  candidate[0x0147U] = test_case->cartridge_type;
  candidate[0x0148U] = test_case->rom_size_code;
  candidate[0x0149U] = test_case->ram_size_code;
  repair_header_checksum(candidate);
  if (test_case->corrupt_checksum != 0) {
    candidate[0x014DU] ^= UINT8_C(1);
  }
  if (!cgb_mbc1_copy_matches(target, before_progress, before_generation,
                             NULL) ||
      !cgb_mbc1_copy_matches(control, before_progress, before_generation,
                             NULL)) {
    return 0;
  }

  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = candidate,
      .content_size_bytes = test_case->content_size,
      .configuration_id = "gabbaboy-cgb-default",
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  const lf_status loaded_status = lf_load(target, &request, &result);
  if (loaded_status != test_case->expected_status || result.loaded != 1U ||
      result.content_size_bytes != rom_size ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id, "gabbaboy-cgb-default") != 0 ||
      !cgb_mbc1_copy_matches(target, before_progress, before_generation,
                             NULL)) {
    (void)fprintf(stderr,
                  "gabbaboy_cgb_mbc1_admission_detail: phase=loaded flag=%02X type=%02X rom=%02X ram=%02X size=%zu status=%d expected=%d loaded=%u content=%zu\n",
                  (unsigned)test_case->cgb_flag,
                  (unsigned)test_case->cartridge_type,
                  (unsigned)test_case->rom_size_code,
                  (unsigned)test_case->ram_size_code,
                  test_case->content_size, (int)loaded_status,
                  (int)test_case->expected_status, (unsigned)result.loaded,
                  result.content_size_bytes);
    return 0;
  }

  lf_load_result unloaded_result = {.struct_size = sizeof(unloaded_result)};
  const lf_status unloaded_status =
      lf_load(unloaded, &request, &unloaded_result);
  if (unloaded_status != test_case->expected_status ||
      unloaded_result.loaded != 0U ||
      unloaded_result.content_size_bytes != 0U ||
      unloaded_result.effective_configuration_id != NULL) {
    (void)fprintf(stderr,
                  "gabbaboy_cgb_mbc1_admission_detail: phase=unloaded flag=%02X type=%02X rom=%02X ram=%02X size=%zu status=%d expected=%d loaded=%u content=%zu\n",
                  (unsigned)test_case->cgb_flag,
                  (unsigned)test_case->cartridge_type,
                  (unsigned)test_case->rom_size_code,
                  (unsigned)test_case->ram_size_code,
                  test_case->content_size, (int)unloaded_status,
                  (int)test_case->expected_status,
                  (unsigned)unloaded_result.loaded,
                  unloaded_result.content_size_bytes);
    return 0;
  }

  const int target_advanced = save_advance_frame_for(
      &k_save_route_cgb_mbc1, target, next_frame);
  const int control_advanced = save_advance_frame_for(
      &k_save_route_cgb_mbc1, control, next_frame);
  const int target_matches =
      cgb_mbc1_copy_matches(target, after_progress, next_frame, NULL);
  const int control_matches =
      cgb_mbc1_copy_matches(control, after_progress, next_frame, NULL);
  if (!target_advanced || !control_advanced || !target_matches ||
      !control_matches) {
    (void)fprintf(stderr,
                  "gabbaboy_cgb_mbc1_admission_detail: phase=continuation next=%" PRIu64 " target-advance=%d control-advance=%d target-media=%d control-media=%d\n",
                  next_frame, target_advanced, control_advanced,
                  target_matches, control_matches);
    return 0;
  }
  return 1;
}

static int verify_cgb_mbc1_admission(void) {
  static const cgb_mbc1_replacement_case cases[] = {
      {0x00U, 0x03U, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0xC0U, 0x03U, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x02U, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x03U, 0x01U, 0x02U, 65536U, 0, LF_LIMIT_EXCEEDED},
      {0x80U, 0x03U, 0x00U, 0x03U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x0FU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x1EU, 0x00U, 0x02U, 32768U, 0, LF_UNSUPPORTED},
      {0x80U, 0x03U, 0x00U, 0x02U, 32768U, 1, LF_INVALID_ARGUMENT},
      {0x80U, 0x03U, 0x00U, 0x02U, 32767U, 0, LF_INVALID_ARGUMENT},
      {0x80U, 0x03U, 0x00U, 0x02U, 32769U, 0, LF_LIMIT_EXCEEDED},
  };
  uint8_t rom[LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_instance *unloaded = NULL;
  if (lf_build_gabbaboy_cgb_mbc1_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session_for_route(&k_save_route_cgb_mbc1, rom, sizeof(rom),
                              &target) ||
      !open_session_for_route(&k_save_route_cgb_mbc1, rom, sizeof(rom),
                              &control) ||
      lf_create("gabbaboy-cgb-v1", NULL, &unloaded) != LF_OK ||
      !cgb_mbc1_copy_matches(target, UINT8_C(0xFF), 0U, NULL) ||
      !cgb_mbc1_copy_matches(control, UINT8_C(0xFF), 0U, NULL)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    (void)lf_destroy(&unloaded);
    return fail("CGB MBC1 admission assertion: exact active guests could not be prepared");
  }
  uint64_t next_frame = 1U;
  for (size_t index = 0U; index < sizeof(cases) / sizeof(cases[0]); ++index) {
    if (!cgb_mbc1_replacement_refuses_and_preserves(
            target, control, unloaded, next_frame, &cases[index])) {
      (void)lf_destroy(&target);
      (void)lf_destroy(&control);
      (void)lf_destroy(&unloaded);
      return fail("CGB MBC1 admission assertion: unsupported tuple or malformed content replaced the active guest or changed continuation");
    }
    ++next_frame;
  }
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  (void)lf_destroy(&unloaded);
  (void)puts("gabbaboy_source_cgb_mbc1_admission: accepted=80/03/00/02 rejected=compatibility,cgb-only,nonbattery,rom-64k,ram-32k,rtc,rumble,checksum,truncated,oversize active=preserved result=pass");
  return EXIT_SUCCESS;
}

static int cgb_mbc1_copy_capacity(lf_instance *instance, size_t capacity) {
  uint8_t storage[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT + 2U];
  const char *const sentinel_identity = "caller-sentinel";
  lf_media_info info = {.struct_size = sizeof(info),
                        .identity = sentinel_identity,
                        .extent_bytes = 0x1234U,
                        .guest_generation = UINT64_C(0x5678)};
  memset(storage, 0xA5, sizeof(storage));
  const lf_status status = lf_copy_media(instance, storage + 1U, capacity,
                                         &info);
  if (capacity < LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT) {
    if (status != LF_BUFFER_TOO_SMALL || info.identity != sentinel_identity ||
        info.extent_bytes != 0x1234U ||
        info.guest_generation != UINT64_C(0x5678)) {
      return 0;
    }
    for (size_t index = 0U; index < sizeof(storage); ++index) {
      if (storage[index] != 0xA5U) {
        return 0;
      }
    }
    return 1;
  }
  return status == LF_OK && info.identity != NULL &&
         strcmp(info.identity, LF_GABBABOY_CGB_MBC1_MEDIA_ID) == 0 &&
         info.extent_bytes == LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT &&
         info.guest_generation == 0U && storage[0] == 0xA5U &&
         storage[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT + 1U] == 0xA5U &&
         lf_gabbaboy_cgb_mbc1_media_matches(
             storage + 1U, LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT, UINT8_C(0xFF));
}

static int cgb_mbc1_import_refusal_preserves(
    lf_instance *instance, const char *identity, const uint8_t *source,
    size_t extent_bytes, lf_status expected_status, uint8_t expected_progress,
    uint64_t expected_generation) {
  return lf_import_media(instance, identity, source, extent_bytes) ==
             expected_status &&
         cgb_mbc1_copy_matches(instance, expected_progress,
                               expected_generation, NULL);
}

static int verify_cgb_mbc1_refusals(void) {
  uint8_t rom[LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES];
  uint8_t storage[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT + 2U];
  uint8_t payload[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT];
  uint8_t control_media[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_instance *restorer = NULL;
  lf_instance *unloaded = NULL;
  lf_instance *rom_only = NULL;
  if (lf_build_gabbaboy_cgb_mbc1_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session_for_route(&k_save_route_cgb_mbc1, rom, sizeof(rom),
                              &target) ||
      !open_session_for_route(&k_save_route_cgb_mbc1, rom, sizeof(rom),
                              &control) ||
      !open_session_for_route(&k_save_route_cgb_mbc1, rom, sizeof(rom),
                              &restorer) ||
      lf_create("gabbaboy-cgb-v1", NULL, &unloaded) != LF_OK ||
      !cgb_mbc1_copy_capacity(target, 0U) ||
      !cgb_mbc1_copy_capacity(target,
                              LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT - 1U) ||
      !cgb_mbc1_copy_capacity(target, LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT) ||
      !cgb_mbc1_copy_capacity(target,
                              LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT + 1U)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    (void)lf_destroy(&restorer);
    (void)lf_destroy(&unloaded);
    return fail("CGB MBC1 refusal assertion: setup or copy-capacity sentinels failed");
  }

  int okay = 1;
  memset(storage, 0xA5, sizeof(storage));
  lf_media_info info = {.struct_size = sizeof(info),
                        .identity = "caller-sentinel",
                        .extent_bytes = 17U,
                        .guest_generation = 29U};
  okay &= lf_copy_media(NULL, storage, LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT,
                        &info) == LF_INVALID_ARGUMENT &&
          info.identity != NULL && strcmp(info.identity, "caller-sentinel") == 0 &&
          info.extent_bytes == 17U && info.guest_generation == 29U &&
          storage[0] == 0xA5U;
  okay &= lf_copy_media(target, NULL, LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT,
                        &info) == LF_INVALID_ARGUMENT &&
          info.identity != NULL && strcmp(info.identity, "caller-sentinel") == 0 &&
          info.extent_bytes == 17U && info.guest_generation == 29U;
  okay &= lf_copy_media(target, storage, LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT,
                        NULL) == LF_INVALID_ARGUMENT && storage[0] == 0xA5U;
  lf_media_info bad_info = {.struct_size = sizeof(info) - 1U,
                            .identity = "caller-sentinel",
                            .extent_bytes = 17U,
                            .guest_generation = 29U};
  okay &= lf_copy_media(target, storage, LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT,
                        &bad_info) == LF_INVALID_ARGUMENT &&
          bad_info.identity != NULL &&
          strcmp(bad_info.identity, "caller-sentinel") == 0 &&
          bad_info.extent_bytes == 17U &&
          bad_info.guest_generation == 29U && storage[0] == 0xA5U;
  okay &= lf_copy_media(unloaded, storage,
                        LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT, &info) ==
              LF_INVALID_ARGUMENT &&
          info.identity != NULL && strcmp(info.identity, "caller-sentinel") == 0 &&
          info.extent_bytes == 17U && info.guest_generation == 29U;

  uint8_t rom_only_bytes[LF_GABBABOY_FIXTURE_ROM_BYTES];
  okay &= lf_build_gabbaboy_cgb_fixture(rom_only_bytes,
                                         sizeof(rom_only_bytes)) ==
              sizeof(rom_only_bytes) &&
          open_session_for_route(&k_save_route_cgb_mbc1, rom_only_bytes,
                                 sizeof(rom_only_bytes), &rom_only);
  memset(storage, 0xA5, sizeof(storage));
  info = (lf_media_info){.struct_size = sizeof(info),
                         .identity = "caller-sentinel",
                         .extent_bytes = 17U,
                         .guest_generation = 29U};
  okay &= lf_copy_media(rom_only, storage,
                        LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT, &info) ==
              LF_UNSUPPORTED &&
          info.identity != NULL && strcmp(info.identity, "caller-sentinel") == 0 &&
          info.extent_bytes == 17U && info.guest_generation == 29U &&
          storage[0] == 0xA5U && storage[sizeof(storage) - 1U] == 0xA5U;

  memset(payload, 0x5A, sizeof(payload));
  okay &= cgb_mbc1_import_refusal_preserves(
              target, NULL, payload, sizeof(payload), LF_INVALID_ARGUMENT,
              UINT8_C(0xFF), 0U) &&
          cgb_mbc1_import_refusal_preserves(
              target, "", payload, sizeof(payload), LF_INVALID_ARGUMENT,
              UINT8_C(0xFF), 0U) &&
          cgb_mbc1_import_refusal_preserves(
              target, "unknown-battery", payload, sizeof(payload),
              LF_UNSUPPORTED, UINT8_C(0xFF), 0U) &&
          cgb_mbc1_import_refusal_preserves(
              target, LF_GABBABOY_EXPECTED_BATTERY_ID, payload,
              sizeof(payload), LF_UNSUPPORTED, UINT8_C(0xFF), 0U) &&
          cgb_mbc1_import_refusal_preserves(
              target, LF_GABBABOY_CGB_MBC5_MEDIA_ID, payload,
              sizeof(payload), LF_UNSUPPORTED, UINT8_C(0xFF), 0U) &&
          cgb_mbc1_import_refusal_preserves(
              target, LF_GABBABOY_CGB_MBC1_MEDIA_ID, payload, 0U,
              LF_INVALID_ARGUMENT, UINT8_C(0xFF), 0U) &&
          cgb_mbc1_import_refusal_preserves(
              target, LF_GABBABOY_CGB_MBC1_MEDIA_ID, payload,
              sizeof(payload) - 1U, LF_INVALID_ARGUMENT, UINT8_C(0xFF), 0U) &&
          cgb_mbc1_import_refusal_preserves(
              target, LF_GABBABOY_CGB_MBC1_MEDIA_ID, payload,
              sizeof(payload) + 1U, LF_INVALID_ARGUMENT, UINT8_C(0xFF), 0U) &&
          lf_import_media(unloaded, LF_GABBABOY_CGB_MBC1_MEDIA_ID, payload,
                          sizeof(payload)) == LF_INVALID_ARGUMENT &&
          lf_import_media(rom_only, LF_GABBABOY_CGB_MBC1_MEDIA_ID, payload,
                          sizeof(payload)) == LF_UNSUPPORTED;

  const lf_run_request zero_work = {
      .struct_size = sizeof(zero_work),
      .work_units = 0U,
  };
  lf_run_result zero_result = {.struct_size = sizeof(zero_result)};
  okay &= lf_advance(restorer, &zero_work, &zero_result) == LF_OK &&
          zero_result.actual_units == 0U && zero_result.cumulative_units == 0U &&
          zero_result.video_valid == 0U && zero_result.audio_valid == 0U &&
          zero_result.video_extent_bytes == 0U &&
          zero_result.audio_produced_samples == 0U &&
          cgb_mbc1_copy_matches(restorer, UINT8_C(0xFF), 0U, NULL);

  lf_media_info captured_info = {.struct_size = sizeof(captured_info)};
  okay &= save_advance_frame_for(&k_save_route_cgb_mbc1, target, 1U) &&
          save_advance_frame_for(&k_save_route_cgb_mbc1, control, 1U) &&
          cgb_mbc1_copy_matches(target, 0U, 1U, payload) &&
          cgb_mbc1_copy_matches(control, 0U, 1U, NULL) &&
          lf_copy_media(target, control_media, sizeof(control_media),
                        &captured_info) == LF_OK &&
          captured_info.guest_generation == 1U &&
          memcmp(payload, control_media, sizeof(payload)) == 0 &&
          cgb_mbc1_import_refusal_preserves(
              target, LF_GABBABOY_CGB_MBC1_MEDIA_ID, payload,
              sizeof(payload), LF_INVALID_ARGUMENT, 0U, 1U) &&
          cgb_mbc1_copy_matches(control, 0U, 1U, NULL) &&
          lf_import_media(restorer, LF_GABBABOY_CGB_MBC1_MEDIA_ID, payload,
                          sizeof(payload)) == LF_OK &&
          cgb_mbc1_copy_matches(restorer, 0U, 1U, NULL);
  okay &= lf_import_media(restorer, LF_GABBABOY_CGB_MBC1_MEDIA_ID, payload,
                          sizeof(payload)) == LF_OK &&
          cgb_mbc1_copy_matches(restorer, 0U, 1U, NULL) &&
          save_advance_frame_for(&k_save_route_cgb_mbc1, restorer, 1U) &&
          cgb_mbc1_copy_matches(restorer, 1U, 2U, NULL) &&
          save_advance_frame_for(&k_save_route_cgb_mbc1, target, 2U) &&
          save_advance_frame_for(&k_save_route_cgb_mbc1, control, 2U) &&
          cgb_mbc1_copy_matches(target, 1U, 2U, NULL) &&
          cgb_mbc1_copy_matches(control, 1U, 2U, NULL);

  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  (void)lf_destroy(&restorer);
  (void)lf_destroy(&unloaded);
  (void)lf_destroy(&rom_only);
  if (!okay) {
    return fail("CGB MBC1 refusal assertion: rejected calls changed guest state, generation, or caller outputs");
  }
  (void)puts("gabbaboy_source_cgb_mbc1_refusals: copy=0,8191,8192,8193 import=identity,extent,timing preservation=media,generation,outputs,continuation zero-work=import-window-open result=pass");
  return EXIT_SUCCESS;
}

static int battery_copy_matches(lf_instance *instance,
                                const uint8_t *expected_bytes,
                                uint8_t expected_progress,
                                uint64_t expected_generation,
                                lf_media_info *out_info) {
  uint8_t copied[GABBABOY_BATTERY_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  if (lf_copy_media(instance, copied, sizeof(copied), &info) != LF_OK ||
      info.identity == NULL || strcmp(info.identity, GABBABOY_BATTERY_ID) != 0 ||
      info.extent_bytes != GABBABOY_BATTERY_EXTENT ||
      info.guest_generation != expected_generation ||
      (expected_bytes == NULL
           ? !lf_gabbaboy_battery_matches(copied, sizeof(copied),
                                           expected_progress)
           : memcmp(copied, expected_bytes, sizeof(copied)) != 0)) {
    return 0;
  }
  if (out_info != NULL) {
    *out_info = info;
  }
  return 1;
}

static int media_info_matches_sentinel(const lf_media_info *info) {
  return info->struct_size == sizeof(*info) &&
         info->identity != NULL && strcmp(info->identity, "unchanged") == 0 &&
         info->extent_bytes == 17U && info->guest_generation == 23U;
}

static int battery_copy_refusal(lf_instance *instance, size_t capacity,
                                lf_status expected_status) {
  uint8_t storage[GABBABOY_BATTERY_EXTENT + 2U];
  const char *const sentinel_identity = "unchanged";
  lf_media_info info = {
      .struct_size = sizeof(info),
      .identity = sentinel_identity,
      .extent_bytes = 17U,
      .guest_generation = 23U,
  };
  memset(storage, UINT8_C(0xA5), sizeof(storage));
  const lf_status status =
      lf_copy_media(instance, storage + 1U, capacity, &info);
  if (status != expected_status || !media_info_matches_sentinel(&info)) {
    return 0;
  }
  for (size_t index = 0U; index < sizeof(storage); ++index) {
    if (storage[index] != UINT8_C(0xA5)) {
      return 0;
    }
  }
  return 1;
}

static int battery_copy_capacity(lf_instance *instance, size_t capacity) {
  uint8_t storage[GABBABOY_BATTERY_EXTENT + 2U];
  lf_media_info info = {.struct_size = sizeof(info)};
  memset(storage, UINT8_C(0xA5), sizeof(storage));
  if (lf_copy_media(instance, storage + 1U, capacity, &info) != LF_OK ||
      info.identity == NULL || strcmp(info.identity, GABBABOY_BATTERY_ID) != 0 ||
      info.extent_bytes != GABBABOY_BATTERY_EXTENT ||
      info.guest_generation != 0U ||
      !lf_gabbaboy_battery_matches(storage + 1U,
                                    GABBABOY_BATTERY_EXTENT, 0xFFU) ||
      storage[0] != UINT8_C(0xA5) ||
      storage[GABBABOY_BATTERY_EXTENT + 1U] != UINT8_C(0xA5)) {
    return 0;
  }
  return 1;
}

static int battery_import_refusal_preserves(
    lf_instance *instance, const char *identity, const uint8_t *source,
    size_t extent_bytes, lf_status expected_status,
    const uint8_t *expected_media, uint8_t expected_progress,
    uint64_t expected_generation) {
  const lf_status status =
      lf_import_media(instance, identity, source, extent_bytes);
  return status == expected_status &&
         battery_copy_matches(instance, expected_media, expected_progress,
                              expected_generation, NULL);
}

static int battery_advance_pair(lf_instance *target, lf_instance *control,
                                uint64_t expected_frame,
                                uint8_t expected_progress,
                                uint64_t expected_generation,
                                uint32_t expected_buttons) {
  uint8_t video[2][VIDEO_STORAGE_BYTES];
  int16_t audio[2][AUDIO_STORAGE_SAMPLES];
  lf_run_request request[2] = {{0}, {0}};
  lf_run_result result[2] = {
      {.struct_size = sizeof(result[0])},
      {.struct_size = sizeof(result[1])},
  };
  lf_instance *instances[2] = {target, control};
  for (size_t side = 0U; side < 2U; ++side) {
    reset_io(video[side], audio[side]);
    request[side] = (lf_run_request){
        .struct_size = sizeof(request[side]),
        .work_units = 1U,
        .video_data = video[side],
        .video_capacity_bytes = VIDEO_CAPACITY,
        .video_stride_bytes = VIDEO_STRIDE,
        .audio_data = audio[side],
        .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
    };
    if (lf_advance(instances[side], &request[side], &result[side]) != LF_OK ||
        result[side].actual_units != 1U ||
        result[side].cumulative_units != expected_frame ||
        result[side].sampled_buttons != expected_buttons ||
        result[side].video_valid != 1U || result[side].audio_valid != 1U) {
      return 0;
    }
  }
  if (result[0].audio_produced_samples != result[1].audio_produced_samples ||
      memcmp(video[0], video[1], sizeof(video[0])) != 0 ||
      memcmp(audio[0], audio[1], sizeof(audio[0])) != 0 ||
      !battery_copy_matches(target, NULL, expected_progress,
                            expected_generation, NULL) ||
      !battery_copy_matches(control, NULL, expected_progress,
                            expected_generation, NULL)) {
    return 0;
  }
  return 1;
}

static int battery_failed_replacement_preserves(
    lf_instance *instance, const lf_load_request *request,
    lf_status expected_status, uint8_t expected_progress,
    uint64_t expected_generation, const char *case_name) {
  lf_load_result result = {.struct_size = sizeof(result)};
  const lf_status status = lf_load(instance, request, &result);
  if (status != expected_status || result.loaded != 1U ||
      result.content_size_bytes != LF_GABBABOY_FIXTURE_ROM_BYTES ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id,
             "gabbaboy-dmg-default") != 0 ||
      !battery_copy_matches(instance, NULL, expected_progress,
                            expected_generation, NULL)) {
    (void)fprintf(stderr,
                  "gabbaboy_battery_refusals: replacement=%s status=%d expected=%d loaded=%u\n",
                  case_name, (int)status, (int)expected_status,
                  (unsigned)result.loaded);
    return 0;
  }
  return 1;
}

static int battery_unloaded_replacement_refuses(
    lf_instance *instance, const lf_load_request *request,
    lf_status expected_status, const char *case_name) {
  lf_load_result result = {.struct_size = sizeof(result)};
  const lf_status status = lf_load(instance, request, &result);
  if (status != expected_status || result.loaded != 0U ||
      result.content_size_bytes != 0U ||
      result.effective_configuration_id != NULL) {
    (void)fprintf(stderr,
                  "gabbaboy_battery_refusals: unloaded-replacement=%s status=%d expected=%d loaded=%u\n",
                  case_name, (int)status, (int)expected_status,
                  (unsigned)result.loaded);
    return 0;
  }
  return 1;
}

typedef struct battery_replacement_case {
  const char *name;
  uint8_t cartridge_type;
  uint8_t cgb_flag;
  uint8_t rom_size_code;
  uint8_t ram_size_code;
  size_t content_size;
  int bad_checksum;
  lf_status expected_status;
} battery_replacement_case;

static int verify_battery_copy_import_boundaries(int force_failure) {
  uint8_t battery_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t rom_only[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t saved[GABBABOY_BATTERY_EXTENT];
  uint8_t changed[GABBABOY_BATTERY_EXTENT];
  uint8_t saved_before[GABBABOY_BATTERY_EXTENT];
  uint8_t import_storage[GABBABOY_BATTERY_EXTENT + 1U];
  uint32_t capability = 0U;
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_instance *unloaded = NULL;
  lf_instance *rom_only_instance = NULL;
  if (lf_get_capability("gabbaboy-dmg-v1", NULL,
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &capability) != LF_OK ||
      capability != 1U ||
      lf_build_gabbaboy_battery_fixture(battery_rom, sizeof(battery_rom)) !=
          sizeof(battery_rom) ||
      lf_build_gabbaboy_fixture(rom_only, sizeof(rom_only)) != sizeof(rom_only) ||
      !open_session(battery_rom, sizeof(battery_rom), &target) ||
      !open_session(battery_rom, sizeof(battery_rom), &control) ||
      lf_create("gabbaboy-dmg-v1", NULL, &unloaded) != LF_OK ||
      unloaded == NULL ||
      !open_session(rom_only, sizeof(rom_only), &rom_only_instance)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    (void)lf_destroy(&unloaded);
    (void)lf_destroy(&rom_only_instance);
    (void)fail("battery-refusals assertion: setup failed");
    return 0;
  }

  int okay = battery_copy_refusal(target, 0U, LF_BUFFER_TOO_SMALL) &&
             battery_copy_refusal(target, GABBABOY_BATTERY_EXTENT - 1U,
                                  LF_BUFFER_TOO_SMALL) &&
             battery_copy_capacity(target, GABBABOY_BATTERY_EXTENT) &&
             battery_copy_capacity(target, GABBABOY_BATTERY_EXTENT + 1U);
  uint8_t guard[GABBABOY_BATTERY_EXTENT];
  memset(guard, UINT8_C(0xA5), sizeof(guard));
  lf_media_info sentinel_info = {
      .struct_size = sizeof(sentinel_info),
      .identity = "unchanged",
      .extent_bytes = 17U,
      .guest_generation = 23U,
  };
  okay &= lf_copy_media(NULL, guard, sizeof(guard), &sentinel_info) ==
              LF_INVALID_ARGUMENT &&
          media_info_matches_sentinel(&sentinel_info);
  okay &= lf_copy_media(target, NULL, sizeof(guard), &sentinel_info) ==
              LF_INVALID_ARGUMENT &&
          media_info_matches_sentinel(&sentinel_info);
  okay &= lf_copy_media(target, guard, sizeof(guard), NULL) ==
          LF_INVALID_ARGUMENT;
  sentinel_info.struct_size = 0U;
  okay &= lf_copy_media(target, guard, sizeof(guard), &sentinel_info) ==
              LF_INVALID_ARGUMENT &&
          sentinel_info.struct_size == 0U;
  for (size_t index = 0U; index < sizeof(guard); ++index) {
    okay &= guard[index] == UINT8_C(0xA5);
  }

  okay &= lf_copy_media(unloaded, guard, sizeof(guard), &sentinel_info) ==
              LF_INVALID_ARGUMENT &&
          lf_import_media(unloaded, GABBABOY_BATTERY_ID, guard,
                          GABBABOY_BATTERY_EXTENT) == LF_INVALID_ARGUMENT;
  sentinel_info.struct_size = sizeof(sentinel_info);
  okay &= lf_copy_media(rom_only_instance, guard, sizeof(guard),
                        &sentinel_info) == LF_UNSUPPORTED &&
          lf_import_media(rom_only_instance, GABBABOY_BATTERY_ID, guard,
                          GABBABOY_BATTERY_EXTENT) == LF_UNSUPPORTED;

  lf_media_info initial_info = {.struct_size = sizeof(initial_info)};
  okay &= battery_copy_matches(target, NULL, 0xFFU, 0U, &initial_info) &&
          battery_copy_matches(control, NULL, 0xFFU, 0U, NULL);
  memset(saved, UINT8_C(0xFF), sizeof(saved));
  if (lf_copy_media(target, saved, sizeof(saved), &initial_info) != LF_OK) {
    okay = 0;
  }
  memcpy(saved_before, saved, sizeof(saved_before));
  const lf_input input = {.struct_size = sizeof(input), .buttons = 1U};
  okay &= lf_set_input(target, &input) == LF_OK &&
          lf_set_input(control, &input) == LF_OK;
  memcpy(import_storage, saved, sizeof(saved));
  import_storage[sizeof(saved)] = UINT8_C(0xA5);
  uint8_t erased_media[GABBABOY_BATTERY_EXTENT];
  memset(erased_media, UINT8_C(0xFF), sizeof(erased_media));
  okay &= battery_import_refusal_preserves(target, NULL, saved, sizeof(saved),
                                           LF_INVALID_ARGUMENT, erased_media,
                                           0xFFU, 0U);
  okay &= battery_import_refusal_preserves(target, "", saved, sizeof(saved),
                                           LF_INVALID_ARGUMENT, erased_media,
                                           0xFFU, 0U);
  okay &= battery_import_refusal_preserves(target, "wrong-battery", saved,
                                           sizeof(saved), LF_UNSUPPORTED,
                                           erased_media, 0xFFU, 0U);
  okay &= battery_import_refusal_preserves(target, GABBABOY_BATTERY_ID, NULL,
                                           sizeof(saved), LF_INVALID_ARGUMENT,
                                           erased_media, 0xFFU, 0U);
  okay &= battery_import_refusal_preserves(target, GABBABOY_BATTERY_ID,
                                           import_storage, 0U,
                                           LF_INVALID_ARGUMENT, erased_media,
                                           0xFFU, 0U);
  okay &= battery_import_refusal_preserves(target, GABBABOY_BATTERY_ID,
                                           import_storage, sizeof(saved) - 1U,
                                           LF_INVALID_ARGUMENT, erased_media,
                                           0xFFU, 0U);
  okay &= battery_import_refusal_preserves(target, GABBABOY_BATTERY_ID,
                                           import_storage, sizeof(import_storage),
                                           LF_INVALID_ARGUMENT, erased_media,
                                           0xFFU, 0U);
  okay &= memcmp(saved, saved_before, sizeof(saved)) == 0 &&
          memcmp(import_storage, erased_media, sizeof(saved)) == 0 &&
          import_storage[sizeof(saved)] == UINT8_C(0xA5);

  okay &= lf_import_media(target, GABBABOY_BATTERY_ID, saved, sizeof(saved)) ==
              LF_OK &&
          battery_copy_matches(target, saved, 0xFFU, 0U, NULL);
  okay &= lf_import_media(control, GABBABOY_BATTERY_ID, saved, sizeof(saved)) ==
              LF_OK &&
          battery_copy_matches(control, saved, 0xFFU, 0U, NULL);
  okay &= lf_import_media(target, GABBABOY_BATTERY_ID, saved, sizeof(saved)) ==
              LF_OK &&
          battery_copy_matches(target, saved, 0xFFU, 0U, NULL);
  okay &= lf_import_media(control, GABBABOY_BATTERY_ID, saved, sizeof(saved)) ==
              LF_OK &&
          battery_copy_matches(control, saved, 0xFFU, 0U, NULL);
  memcpy(changed, saved, sizeof(changed));
  changed[1] = UINT8_C(0xFE);
  okay &= lf_import_media(target, GABBABOY_BATTERY_ID, changed,
                          sizeof(changed)) == LF_OK &&
          battery_copy_matches(target, changed, 0xFFU, 1U, NULL);
  okay &= lf_import_media(control, GABBABOY_BATTERY_ID, changed,
                          sizeof(changed)) == LF_OK &&
          battery_copy_matches(control, changed, 0xFFU, 1U, NULL);
  okay &= lf_import_media(target, GABBABOY_BATTERY_ID, changed,
                          sizeof(changed)) == LF_OK &&
          battery_copy_matches(target, changed, 0xFFU, 1U, NULL);
  okay &= lf_import_media(control, GABBABOY_BATTERY_ID, changed,
                          sizeof(changed)) == LF_OK &&
          battery_copy_matches(control, changed, 0xFFU, 1U, NULL);
  okay &= lf_import_media(target, GABBABOY_BATTERY_ID, saved, sizeof(saved)) ==
              LF_OK &&
          battery_copy_matches(target, saved, 0xFFU, 2U, NULL);
  okay &= lf_import_media(control, GABBABOY_BATTERY_ID, saved, sizeof(saved)) ==
              LF_OK &&
          battery_copy_matches(control, saved, 0xFFU, 2U, NULL);

  const lf_run_request zero_work = {
      .struct_size = sizeof(zero_work),
      .work_units = 0U,
  };
  lf_run_result zero_result = {.struct_size = sizeof(zero_result)};
  okay &= lf_advance(target, &zero_work, &zero_result) == LF_OK &&
          zero_result.actual_units == 0U &&
          lf_advance(control, &zero_work, &zero_result) == LF_OK &&
          zero_result.actual_units == 0U;
  lf_run_request rejected_work = {
      .struct_size = sizeof(rejected_work),
      .work_units = 1U,
  };
  lf_run_result rejected_result = {.struct_size = sizeof(rejected_result)};
  okay &= lf_advance(target, &rejected_work, &rejected_result) ==
              LF_INVALID_ARGUMENT &&
          lf_advance(control, &rejected_work, &rejected_result) ==
              LF_INVALID_ARGUMENT;
  okay &= lf_import_media(target, GABBABOY_BATTERY_ID, saved, sizeof(saved)) ==
              LF_OK &&
          battery_copy_matches(target, saved, 0xFFU, 2U, NULL);
  okay &= lf_import_media(control, GABBABOY_BATTERY_ID, saved, sizeof(saved)) ==
              LF_OK &&
          battery_copy_matches(control, saved, 0xFFU, 2U, NULL);
  okay &= battery_advance_pair(target, control, 1U, 0x00U, 3U, 1U);
  okay &= battery_import_refusal_preserves(target, GABBABOY_BATTERY_ID, changed,
                                           sizeof(changed),
                                           LF_INVALID_ARGUMENT, NULL, 0x00U, 3U);
  okay &= battery_advance_pair(target, control, 2U, 0x01U, 4U, 1U);

  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  (void)lf_destroy(&unloaded);
  (void)lf_destroy(&rom_only_instance);
  if (force_failure != 0) {
    okay = 0;
    (void)fprintf(stderr,
                  "gabbaboy_battery_refusal_injection: kind=copy-import checks=copy-import,replacement-matrix result=forced-failure\n");
  }
  if (!okay) {
    (void)fail("battery-refusals assertion: copy/import capacities, ownership, generation or advance gates differed");
    return 0;
  }
  return 1;
}

static int verify_battery_replacement_matrix(void) {
  static const battery_replacement_case cases[] = {
      {"mbc1-type-01", 0x01U, 0U, 0U, 0U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 0, LF_UNSUPPORTED},
      {"mbc1-type-02", 0x02U, 0U, 0U, 0x02U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 0, LF_UNSUPPORTED},
      {"other-mapper", 0x19U, 0U, 0U, 0U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 0, LF_UNSUPPORTED},
      {"rtc", 0x10U, 0U, 0U, 0x02U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 0, LF_UNSUPPORTED},
      {"wrong-rom-code", 0x03U, 0U, 0x01U, 0x02U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 0, LF_INVALID_ARGUMENT},
      {"wrong-ram-code-none", 0x03U, 0U, 0U, 0U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 0, LF_UNSUPPORTED},
      {"wrong-ram-code-32k", 0x03U, 0U, 0U, 0x03U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 0, LF_UNSUPPORTED},
      {"cgb-native", 0x03U, 0x80U, 0U, 0x02U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 0, LF_UNSUPPORTED},
      {"cgb-only", 0x03U, 0xC0U, 0U, 0x02U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 0, LF_UNSUPPORTED},
      {"bad-checksum", 0x03U, 0U, 0U, 0x02U,
       LF_GABBABOY_FIXTURE_ROM_BYTES, 1, LF_INVALID_ARGUMENT},
      {"truncated", 0x03U, 0U, 0U, 0x02U,
       LF_GABBABOY_FIXTURE_ROM_BYTES - 1U, 0, LF_INVALID_ARGUMENT},
  };
  uint8_t battery_rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t candidate[LF_GABBABOY_FIXTURE_ROM_BYTES];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_instance *unloaded = NULL;
  if (lf_build_gabbaboy_battery_fixture(battery_rom, sizeof(battery_rom)) !=
          sizeof(battery_rom) ||
      !open_session(battery_rom, sizeof(battery_rom), &target) ||
      !open_session(battery_rom, sizeof(battery_rom), &control) ||
      lf_create("gabbaboy-dmg-v1", NULL, &unloaded) != LF_OK ||
      unloaded == NULL) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    (void)lf_destroy(&unloaded);
    return 0;
  }
  const lf_input input = {.struct_size = sizeof(input), .buttons = 1U};
  int okay = lf_set_input(target, &input) == LF_OK &&
             lf_set_input(control, &input) == LF_OK;
  uint8_t progress = 0xFFU;
  uint64_t generation = 0U;
  uint64_t frame = 0U;
  for (size_t index = 0U; index < sizeof(cases) / sizeof(cases[0]); ++index) {
    const battery_replacement_case *test_case = &cases[index];
    memcpy(candidate, battery_rom, sizeof(candidate));
    candidate[0x0143U] = test_case->cgb_flag;
    candidate[0x0147U] = test_case->cartridge_type;
    candidate[0x0148U] = test_case->rom_size_code;
    candidate[0x0149U] = test_case->ram_size_code;
    repair_header_checksum(candidate);
    if (test_case->bad_checksum != 0) {
      candidate[0x014DU] ^= UINT8_C(1);
    }
    const lf_load_request request = {
        .struct_size = sizeof(request),
        .content_data = candidate,
        .content_size_bytes = test_case->content_size,
    };
    okay &= battery_failed_replacement_preserves(
        target, &request, test_case->expected_status, progress, generation,
        test_case->name);
    okay &= battery_unloaded_replacement_refuses(
        unloaded, &request, test_case->expected_status, test_case->name);
    if (frame == 0U) {
      okay &= battery_advance_pair(target, control, 1U, 0x00U, 1U, 1U);
      frame = 1U;
      progress = 0x00U;
      generation = 1U;
    } else {
      ++frame;
      ++progress;
      ++generation;
      okay &= battery_advance_pair(target, control, frame, progress,
                                   generation, 1U);
    }
  }

  lf_load_request reload = {
      .struct_size = sizeof(reload),
      .content_data = battery_rom,
      .content_size_bytes = sizeof(battery_rom),
  };
  lf_load_result reload_result = {.struct_size = sizeof(reload_result)};
  okay &= lf_load(target, &reload, &reload_result) == LF_OK &&
          reload_result.loaded == 1U &&
          battery_copy_matches(target, NULL, 0xFFU, 0U, NULL);
  okay &= battery_advance_frame(target, 1U) &&
          battery_copy_matches(target, NULL, 0x00U, 1U, NULL);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  (void)lf_destroy(&unloaded);
  return okay;
}

static int verify_battery_media_refusals(const char *failure_injection) {
  if (failure_injection != NULL &&
      strcmp(failure_injection, "copy-import") != 0 &&
      strcmp(failure_injection, "replacement-matrix") != 0) {
    return fail("unknown battery refusal failure-injection mode");
  }
  const int force_copy_import_failure =
      failure_injection != NULL &&
      strcmp(failure_injection, "copy-import") == 0;
  int copy_import_ok =
      verify_battery_copy_import_boundaries(force_copy_import_failure);
  int replacement_matrix_ok = verify_battery_replacement_matrix();
  if (failure_injection != NULL) {
    if (strcmp(failure_injection, "replacement-matrix") == 0) {
      replacement_matrix_ok = 0;
      (void)fprintf(stderr,
                    "gabbaboy_battery_refusal_injection: kind=%s checks=copy-import,replacement-matrix result=forced-failure\n",
                    failure_injection);
    }
  }
  if (copy_import_ok == 0 || replacement_matrix_ok == 0) {
    return fail("battery-refusals assertion: selected state or caller storage changed on refusal");
  }
  (void)puts("gabbaboy_source_battery_refusals: copy=0,8191,8192,8193 import=identity,extent,generation,advance replacement=loaded,unloaded,topology,content result=pass");
  return EXIT_SUCCESS;
}

static int run_wrong_battery_oracle(const char *kind) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t media[GABBABOY_BATTERY_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  lf_instance *instance = NULL;
  if (lf_build_gabbaboy_battery_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session(rom, sizeof(rom), &instance) ||
      lf_copy_media(instance, media, sizeof(media), &info) != LF_OK) {
    (void)lf_destroy(&instance);
    return fail("could not prepare battery oracle control");
  }
  int mismatch = 0;
  if (strcmp(kind, "tail") == 0) {
    media[GABBABOY_BATTERY_EXTENT - 1U] ^= UINT8_C(1);
    mismatch = !lf_gabbaboy_battery_matches(media, sizeof(media), 0xFFU);
  } else if (strcmp(kind, "progress") == 0) {
    mismatch = !lf_gabbaboy_battery_matches(media, sizeof(media), 0x00U);
  } else if (strcmp(kind, "identity") == 0) {
    mismatch = strcmp(info.identity, "gabbaboy-dmg-mbc1-battery-v2") != 0;
  } else {
    (void)lf_destroy(&instance);
    return fail("unknown deliberate battery oracle mutation");
  }
  (void)lf_destroy(&instance);
  if (!mismatch) {
    return fail("deliberately false battery oracle unexpectedly matched");
  }
  (void)fprintf(stderr, "gabbaboy_battery_oracle_mismatch: kind=%s\n", kind);
  return EXIT_FAILURE;
}

static int run_wrong_mbc5_save_oracle(const char *kind) {
  uint8_t rom[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  uint8_t media[LF_GABBABOY_MBC5_MEDIA_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  lf_instance *instance = NULL;
  if (lf_build_gabbaboy_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session(rom, sizeof(rom), &instance) ||
      lf_copy_media(instance, media, sizeof(media), &info) != LF_OK ||
      info.extent_bytes != LF_GABBABOY_MBC5_MEDIA_EXTENT ||
      info.identity == NULL ||
      strcmp(info.identity, LF_GABBABOY_MBC5_MEDIA_ID) != 0) {
    (void)lf_destroy(&instance);
    return fail("could not prepare MBC5 save oracle control");
  }
  int mismatch = 0;
  if (strcmp(kind, "tail") == 0) {
    media[LF_GABBABOY_MBC5_MEDIA_EXTENT - 1U] ^= UINT8_C(1);
    mismatch = !lf_gabbaboy_mbc5_media_matches(
        media, sizeof(media), UINT8_C(0xFF));
  } else if (strcmp(kind, "progress") == 0) {
    mismatch = !lf_gabbaboy_mbc5_media_matches(
        media, sizeof(media), UINT8_C(0));
  } else if (strcmp(kind, "identity") == 0) {
    mismatch = strcmp(info.identity,
                      "gabbaboy-dmg-mbc5-battery-v2") != 0;
  } else {
    (void)lf_destroy(&instance);
    return fail("unknown deliberate MBC5 save oracle mutation");
  }
  (void)lf_destroy(&instance);
  if (!mismatch) {
    return fail("deliberately false MBC5 save oracle unexpectedly matched");
  }
  (void)fprintf(stderr, "gabbaboy_mbc5_save_oracle_mismatch: kind=%s\n", kind);
  return EXIT_FAILURE;
}

static int run_wrong_cgb_mbc5_save_oracle(const char *kind) {
  uint8_t rom[LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES];
  uint8_t media[LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  lf_instance *instance = NULL;
  if (lf_build_gabbaboy_cgb_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session_for_route(&k_save_route_cgb_mbc5, rom, sizeof(rom),
                              &instance) ||
      lf_copy_media(instance, media, sizeof(media), &info) != LF_OK ||
      info.extent_bytes != LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT ||
      info.identity == NULL ||
      strcmp(info.identity, LF_GABBABOY_CGB_MBC5_MEDIA_ID) != 0 ||
      !lf_gabbaboy_cgb_mbc5_media_matches(media, sizeof(media),
                                           UINT8_C(0xFF))) {
    (void)lf_destroy(&instance);
    return fail("could not prepare CGB MBC5 save oracle control");
  }
  int mismatch = 0;
  if (strcmp(kind, "tail") == 0) {
    media[LF_GABBABOY_CGB_MBC5_MEDIA_EXTENT - 1U] ^= UINT8_C(1);
    mismatch = !lf_gabbaboy_cgb_mbc5_media_matches(
        media, sizeof(media), UINT8_C(0xFF));
  } else if (strcmp(kind, "progress") == 0) {
    mismatch = !lf_gabbaboy_cgb_mbc5_media_matches(
        media, sizeof(media), UINT8_C(0));
  } else if (strcmp(kind, "identity") == 0) {
    mismatch = strcmp(info.identity, LF_GABBABOY_MBC5_MEDIA_ID) != 0;
  } else {
    (void)lf_destroy(&instance);
    return fail("unknown deliberate CGB MBC5 save oracle mutation");
  }
  (void)lf_destroy(&instance);
  if (!mismatch) {
    return fail("deliberately false CGB MBC5 save oracle unexpectedly matched");
  }
  (void)fprintf(stderr,
                "gabbaboy_cgb_mbc5_save_oracle_mismatch: kind=%s\n", kind);
  return EXIT_FAILURE;
}

static int run_wrong_cgb_mbc1_save_oracle(const char *kind) {
  uint8_t rom[LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES];
  uint8_t media[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  lf_instance *instance = NULL;
  if (kind == NULL ||
      lf_build_gabbaboy_cgb_mbc1_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session_for_route(&k_save_route_cgb_mbc1, rom, sizeof(rom),
                              &instance) ||
      lf_copy_media(instance, media, sizeof(media), &info) != LF_OK ||
      info.extent_bytes != LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT ||
      info.identity == NULL ||
      strcmp(info.identity, LF_GABBABOY_CGB_MBC1_MEDIA_ID) != 0 ||
      !lf_gabbaboy_cgb_mbc1_media_matches(media, sizeof(media),
                                          UINT8_C(0xFF))) {
    (void)lf_destroy(&instance);
    return fail("could not prepare CGB MBC1 save oracle control");
  }
  int mismatch = 0;
  if (strcmp(kind, "tail") == 0) {
    media[LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT - 1U] ^= UINT8_C(1);
    mismatch = !lf_gabbaboy_cgb_mbc1_media_matches(
        media, sizeof(media), UINT8_C(0xFF));
  } else if (strcmp(kind, "progress") == 0) {
    mismatch = !lf_gabbaboy_cgb_mbc1_media_matches(
        media, sizeof(media), UINT8_C(0));
  } else if (strcmp(kind, "identity") == 0) {
    mismatch = strcmp(info.identity, LF_GABBABOY_CGB_MBC5_MEDIA_ID) != 0;
  } else {
    (void)lf_destroy(&instance);
    return fail("unknown deliberate CGB MBC1 save oracle mutation");
  }
  (void)lf_destroy(&instance);
  if (!mismatch) {
    return fail("deliberately false CGB MBC1 save oracle unexpectedly matched");
  }
  (void)fprintf(stderr,
                "gabbaboy_cgb_mbc1_save_oracle_mismatch: kind=%s pid=%ld\n",
                kind, (long)getpid());
  return EXIT_FAILURE;
}

static int emit_battery_fixture(const char *path) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  FILE *output = NULL;
  if (path == NULL || path[0] == '\0' ||
      lf_build_gabbaboy_battery_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("battery fixture emission arguments were invalid");
  }
  output = fopen(path, "wb");
  if (output == NULL) {
    return fail("battery fixture could not be emitted");
  }
  const size_t written = fwrite(rom, 1U, sizeof(rom), output);
  const int close_status = fclose(output);
  if (written != sizeof(rom) || close_status != 0) {
    return fail("battery fixture could not be emitted");
  }
  (void)printf("gabbaboy_source_battery_fixture: bytes=%zu result=pass\n",
               sizeof(rom));
  return EXIT_SUCCESS;
}

static int emit_mbc5_fixture(const char *path) {
  uint8_t rom[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  FILE *output = NULL;
  if (path == NULL || path[0] == '\0' ||
      lf_build_gabbaboy_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("MBC5 fixture emission arguments were invalid");
  }
  output = fopen(path, "wb");
  if (output == NULL) {
    return fail("MBC5 fixture could not be emitted");
  }
  const size_t written = fwrite(rom, 1U, sizeof(rom), output);
  const int close_status = fclose(output);
  if (written != sizeof(rom) || close_status != 0) {
    return fail("MBC5 fixture could not be emitted");
  }
  (void)printf("gabbaboy_source_mbc5_fixture: bytes=%zu header=1B/00/02 result=pass\n",
               sizeof(rom));
  return EXIT_SUCCESS;
}

static int emit_mbc5_battery_fixture(const char *path) {
  uint8_t rom[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  FILE *output = NULL;
  if (path == NULL || path[0] == '\0' ||
      lf_build_gabbaboy_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("MBC5 battery fixture emission arguments were invalid");
  }
  output = fopen(path, "wb");
  if (output == NULL) {
    return fail("MBC5 battery fixture could not be emitted");
  }
  const size_t written = fwrite(rom, 1U, sizeof(rom), output);
  const int close_status = fclose(output);
  if (written != sizeof(rom) || close_status != 0) {
    return fail("MBC5 battery fixture could not be emitted");
  }
  (void)printf("gabbaboy_source_mbc5_battery_fixture: bytes=%zu result=pass\n",
               sizeof(rom));
  return EXIT_SUCCESS;
}

static int emit_cgb_mbc5_battery_fixture(const char *path) {
  uint8_t rom[LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES];
  FILE *output = NULL;
  if (path == NULL || path[0] == '\0' ||
      lf_build_gabbaboy_cgb_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("CGB MBC5 fixture emission arguments were invalid");
  }
  output = fopen(path, "wb");
  if (output == NULL) {
    return fail("CGB MBC5 fixture could not be emitted");
  }
  const size_t written = fwrite(rom, 1U, sizeof(rom), output);
  const int close_status = fclose(output);
  if (written != sizeof(rom) || close_status != 0) {
    return fail("CGB MBC5 fixture could not be emitted");
  }
  (void)printf("gabbaboy_source_cgb_mbc5_fixture: bytes=%zu header=80/1B/00/02 result=pass\n",
               sizeof(rom));
  return EXIT_SUCCESS;
}

static int emit_cgb_mbc1_battery_fixture(const char *path) {
  uint8_t rom[LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES];
  FILE *output = NULL;
  if (path == NULL || path[0] == '\0' ||
      lf_build_gabbaboy_cgb_mbc1_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("CGB MBC1 fixture emission arguments were invalid");
  }
  output = fopen(path, "wb");
  if (output == NULL) {
    return fail("CGB MBC1 fixture could not be emitted");
  }
  const size_t written = fwrite(rom, 1U, sizeof(rom), output);
  const int close_status = fclose(output);
  if (written != sizeof(rom) || close_status != 0) {
    return fail("CGB MBC1 fixture could not be emitted");
  }
  (void)printf("gabbaboy_source_cgb_mbc1_fixture: bytes=%zu header=80/03/00/02 result=pass\n",
               sizeof(rom));
  return EXIT_SUCCESS;
}

static void save_encode_u32(uint8_t output[4], uint32_t value) {
  for (size_t index = 0U; index < 4U; ++index) {
    output[index] = (uint8_t)(value >> (unsigned int)(index * 8U));
  }
}

static uint32_t save_decode_u32(const uint8_t input[4]) {
  uint32_t value = 0U;
  for (size_t index = 0U; index < 4U; ++index) {
    value |= (uint32_t)input[index] << (unsigned int)(index * 8U);
  }
  return value;
}

static void save_encode_u64(uint8_t output[8], uint64_t value) {
  for (size_t index = 0U; index < 8U; ++index) {
    output[index] = (uint8_t)(value >> (unsigned int)(index * 8U));
  }
}

static uint64_t save_decode_u64(const uint8_t input[8]) {
  uint64_t value = 0U;
  for (size_t index = 0U; index < 8U; ++index) {
    value |= (uint64_t)input[index] << (unsigned int)(index * 8U);
  }
  return value;
}

static int save_sha256(const uint8_t *bytes, size_t extent_bytes,
                       uint8_t digest[SAVE_DIGEST_BYTES]) {
  return bytes != NULL && digest != NULL &&
         lf_nesturbator_save_fixture_sha256(bytes, extent_bytes, digest);
}

static void save_digest_hex(const uint8_t digest[SAVE_DIGEST_BYTES],
                            char output[2U * SAVE_DIGEST_BYTES + 1U]) {
  static const char digits[] = "0123456789abcdef";
  if (digest == NULL || output == NULL) {
    return;
  }
  for (size_t index = 0U; index < SAVE_DIGEST_BYTES; ++index) {
    output[index * 2U] = digits[(unsigned int)(digest[index] >> 4U)];
    output[index * 2U + 1U] = digits[(unsigned int)(digest[index] & 0x0FU)];
  }
  output[2U * SAVE_DIGEST_BYTES] = '\0';
}

static int save_build_identity_for(const save_route *route,
                                   char output[80U]) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  if (output == NULL || route == NULL || route->profile_id == NULL ||
      route->configuration_id == NULL) {
    return 0;
  }
  output[0] = '\0';
  if (lf_get_profile(route->profile_id, route->configuration_id, &profile) !=
          LF_OK ||
      profile.profile_id == NULL ||
      strcmp(profile.profile_id, route->profile_id) != 0 ||
      profile.effective_configuration_id == NULL ||
      strcmp(profile.effective_configuration_id, route->configuration_id) !=
          0 ||
      profile.build_id == NULL ||
      strncmp(profile.build_id, "sha256:", 7U) != 0 ||
      strlen(profile.build_id) != 71U) {
    return 0;
  }
  const int length = snprintf(output, 80U, "%s", profile.build_id);
  return length == 71;
}

static int save_open_explicit_for(
    const save_route *route, lf_instance **instance,
    uint8_t content_digest[SAVE_DIGEST_BYTES]) {
  static uint8_t fixture[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  lf_instance *opened = NULL;
  if (instance == NULL) {
    return 0;
  }
  *instance = NULL;
  if (route == NULL || content_digest == NULL ||
      route->build_fixture == NULL || route->profile_id == NULL ||
      route->configuration_id == NULL ||
      route->build_fixture(fixture, sizeof(fixture)) != route->rom_extent ||
      !save_sha256(fixture, route->rom_extent, content_digest) ||
      lf_create(route->profile_id, NULL, &opened) != LF_OK ||
      opened == NULL) {
    (void)lf_destroy(&opened);
    return 0;
  }
  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = fixture,
      .content_size_bytes = route->rom_extent,
      .configuration_id = route->configuration_id,
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  if (lf_load(opened, &request, &result) != LF_OK || result.loaded != 1U ||
      result.content_size_bytes != route->rom_extent ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id, route->configuration_id) !=
          0) {
    (void)lf_destroy(&opened);
    return 0;
  }
  *instance = opened;
  return 1;
}

static int save_write_all(int fd, const uint8_t *bytes, size_t extent_bytes) {
  size_t written = 0U;
  if (fd < 0 || (extent_bytes != 0U && bytes == NULL)) {
    return 0;
  }
  while (written < extent_bytes) {
    const ssize_t amount = write(fd, bytes + written, extent_bytes - written);
    if (amount < 0 && errno == EINTR) {
      continue;
    }
    if (amount <= 0) {
      return 0;
    }
    written += (size_t)amount;
  }
  return 1;
}

static int save_read_all(int fd, uint8_t *bytes, size_t extent_bytes) {
  size_t received = 0U;
  if (fd < 0 || (extent_bytes != 0U && bytes == NULL)) {
    return 0;
  }
  while (received < extent_bytes) {
    const ssize_t amount = read(fd, bytes + received, extent_bytes - received);
    if (amount < 0 && errno == EINTR) {
      continue;
    }
    if (amount <= 0) {
      return 0;
    }
    received += (size_t)amount;
  }
  return 1;
}

static int save_encode_header(const save_envelope_header *header,
                              uint8_t encoded[SAVE_ENVELOPE_HEADER_BYTES]) {
  size_t offset = 0U;
  if (header == NULL || encoded == NULL) {
    return 0;
  }
  memcpy(encoded + offset, header->magic, sizeof(header->magic));
  offset += sizeof(header->magic);
  save_encode_u32(encoded + offset, header->version);
  offset += 4U;
  save_encode_u32(encoded + offset, header->header_bytes);
  offset += 4U;
  save_encode_u64(encoded + offset, header->extent_bytes);
  offset += 8U;
  save_encode_u64(encoded + offset, header->guest_generation);
  offset += 8U;
  memcpy(encoded + offset, header->content_digest,
         sizeof(header->content_digest));
  offset += sizeof(header->content_digest);
  memcpy(encoded + offset, header->payload_digest,
         sizeof(header->payload_digest));
  offset += sizeof(header->payload_digest);
  memcpy(encoded + offset, header->profile_id, sizeof(header->profile_id));
  offset += sizeof(header->profile_id);
  memcpy(encoded + offset, header->configuration_id,
         sizeof(header->configuration_id));
  offset += sizeof(header->configuration_id);
  memcpy(encoded + offset, header->media_id, sizeof(header->media_id));
  offset += sizeof(header->media_id);
  return offset == (size_t)SAVE_ENVELOPE_HEADER_BYTES;
}

static int save_decode_header(const uint8_t encoded[SAVE_ENVELOPE_HEADER_BYTES],
                              save_envelope_header *header) {
  size_t offset = 0U;
  if (encoded == NULL || header == NULL) {
    return 0;
  }
  memset(header, 0, sizeof(*header));
  memcpy(header->magic, encoded + offset, sizeof(header->magic));
  offset += sizeof(header->magic);
  header->version = save_decode_u32(encoded + offset);
  offset += 4U;
  header->header_bytes = save_decode_u32(encoded + offset);
  offset += 4U;
  header->extent_bytes = save_decode_u64(encoded + offset);
  offset += 8U;
  header->guest_generation = save_decode_u64(encoded + offset);
  offset += 8U;
  memcpy(header->content_digest, encoded + offset,
         sizeof(header->content_digest));
  offset += sizeof(header->content_digest);
  memcpy(header->payload_digest, encoded + offset,
         sizeof(header->payload_digest));
  offset += sizeof(header->payload_digest);
  memcpy(header->profile_id, encoded + offset, sizeof(header->profile_id));
  offset += sizeof(header->profile_id);
  memcpy(header->configuration_id, encoded + offset,
         sizeof(header->configuration_id));
  offset += sizeof(header->configuration_id);
  memcpy(header->media_id, encoded + offset, sizeof(header->media_id));
  offset += sizeof(header->media_id);
  return offset == (size_t)SAVE_ENVELOPE_HEADER_BYTES;
}

static int save_fixed_identity_matches(const char *actual, size_t capacity,
                                       const char *expected) {
  char encoded[SAVE_MEDIA_CAPACITY] = {0};
  const int length = expected == NULL
                         ? -1
                         : snprintf(encoded, capacity, "%s", expected);
  return actual != NULL && capacity <= sizeof(encoded) && length >= 0 &&
         (size_t)length < capacity && memcmp(actual, encoded, capacity) == 0;
}

static int save_make_header_for(
    const save_route *route, save_envelope_header *header,
    const uint8_t content_digest[SAVE_DIGEST_BYTES], const uint8_t *payload,
    uint64_t guest_generation) {
  if (route == NULL || header == NULL || content_digest == NULL ||
      payload == NULL || route->media_extent != GABBABOY_BATTERY_EXTENT ||
      guest_generation == 0U) {
    return 0;
  }
  memset(header, 0, sizeof(*header));
  memcpy(header->magic, k_save_envelope_magic, sizeof(header->magic));
  header->version = 1U;
  header->header_bytes = (uint32_t)SAVE_ENVELOPE_HEADER_BYTES;
  header->extent_bytes = (uint64_t)route->media_extent;
  header->guest_generation = guest_generation;
  memcpy(header->content_digest, content_digest,
         sizeof(header->content_digest));
  if (snprintf(header->profile_id, sizeof(header->profile_id), "%s",
               route->profile_id) < 0 ||
      snprintf(header->configuration_id, sizeof(header->configuration_id),
               "%s", route->configuration_id) < 0 ||
      snprintf(header->media_id, sizeof(header->media_id), "%s",
               route->media_id) < 0 ||
      !save_sha256(payload, GABBABOY_BATTERY_EXTENT,
                   header->payload_digest)) {
    return 0;
  }
  return 1;
}

static int save_encode_envelope(const save_envelope_header *header,
                                const uint8_t *payload,
                                uint8_t output[SAVE_ENVELOPE_MAX_BYTES]) {
  if (header == NULL || payload == NULL || output == NULL ||
      header->extent_bytes != (uint64_t)GABBABOY_BATTERY_EXTENT ||
      !save_encode_header(header, output)) {
    return 0;
  }
  memcpy(output + (size_t)SAVE_ENVELOPE_HEADER_BYTES, payload,
         GABBABOY_BATTERY_EXTENT);
  return 1;
}

static int save_decode_envelope_for(
    const save_route *route, const uint8_t *bytes, size_t length,
    const uint8_t expected_content_digest[SAVE_DIGEST_BYTES],
    save_envelope_header *header, const uint8_t **payload_out) {
  uint8_t digest[SAVE_DIGEST_BYTES];
  if (route == NULL || route->media_extent != GABBABOY_BATTERY_EXTENT ||
      bytes == NULL || expected_content_digest == NULL || header == NULL ||
      payload_out == NULL || length < (size_t)SAVE_ENVELOPE_HEADER_BYTES ||
      !save_decode_header(bytes, header) ||
      memcmp(header->magic, k_save_envelope_magic,
             sizeof(k_save_envelope_magic)) != 0 ||
      header->version != 1U ||
      header->header_bytes != (uint32_t)SAVE_ENVELOPE_HEADER_BYTES ||
      header->extent_bytes != (uint64_t)route->media_extent ||
      header->extent_bytes > (uint64_t)(SIZE_MAX -
                                        (size_t)SAVE_ENVELOPE_HEADER_BYTES) ||
      length != (size_t)SAVE_ENVELOPE_HEADER_BYTES +
                    (size_t)header->extent_bytes ||
      header->guest_generation == 0U ||
      memcmp(header->content_digest, expected_content_digest,
             SAVE_DIGEST_BYTES) != 0 ||
      !save_fixed_identity_matches(header->profile_id,
                                   sizeof(header->profile_id),
                                   route->profile_id) ||
      !save_fixed_identity_matches(header->configuration_id,
                                   sizeof(header->configuration_id),
                                   route->configuration_id) ||
      !save_fixed_identity_matches(header->media_id,
                                   sizeof(header->media_id),
                                   route->media_id)) {
    return 0;
  }
  *payload_out = bytes + (size_t)SAVE_ENVELOPE_HEADER_BYTES;
  if (!save_sha256(*payload_out, GABBABOY_BATTERY_EXTENT, digest) ||
      memcmp(digest, header->payload_digest, sizeof(digest)) != 0) {
    *payload_out = NULL;
    return 0;
  }
  return 1;
}

static int save_read_file(const char *path, uint8_t *bytes, size_t capacity,
                          size_t *actual_bytes) {
  struct stat status;
  uint8_t trailing = 0U;
  ssize_t trailing_count = 0;
  size_t length = 0U;
  int fd = -1;
  int okay = 0;
  if (path == NULL || path[0] == '\0' || bytes == NULL ||
      actual_bytes == NULL) {
    return 0;
  }
  fd = open(path, O_RDONLY);
  if (fd < 0 || fstat(fd, &status) != 0 || !S_ISREG(status.st_mode) ||
      status.st_size < 0 || (uintmax_t)status.st_size > (uintmax_t)capacity) {
    goto cleanup;
  }
  length = (size_t)status.st_size;
  if (!save_read_all(fd, bytes, length)) {
    goto cleanup;
  }
  trailing_count = read(fd, &trailing, sizeof(trailing));
  if (trailing_count != 0) {
    goto cleanup;
  }
  if (close(fd) != 0) {
    fd = -1;
    goto cleanup;
  }
  fd = -1;
  *actual_bytes = length;
  okay = 1;

cleanup:
  if (fd >= 0) {
    (void)close(fd);
  }
  return okay;
}

static int save_acknowledgment_matches(const save_acknowledgment *left,
                                       const save_acknowledgment *right) {
  return left != NULL && right != NULL &&
         left->committed == right->committed &&
         left->host_revision == right->host_revision &&
         left->guest_generation == right->guest_generation &&
         memcmp(left->envelope_digest, right->envelope_digest,
                SAVE_DIGEST_BYTES) == 0;
}

static int save_publish_acknowledgment(
    const uint8_t *envelope, size_t envelope_bytes,
    const save_envelope_header *header,
    save_acknowledgment *acknowledgment) {
  save_acknowledgment published = {0};
  if (envelope == NULL || header == NULL || acknowledgment == NULL ||
      !save_sha256(envelope, envelope_bytes, published.envelope_digest)) {
    return 0;
  }
  published.committed = 1;
  published.guest_generation = header->guest_generation;
  if (acknowledgment->committed != 0 &&
      memcmp(acknowledgment->envelope_digest, published.envelope_digest,
             SAVE_DIGEST_BYTES) == 0) {
    published.host_revision = acknowledgment->host_revision;
  } else {
    if (acknowledgment->host_revision == UINT64_MAX) {
      return 0;
    }
    published.host_revision = acknowledgment->host_revision + 1U;
  }
  *acknowledgment = published;
  return 1;
}

static save_stage_result save_commit_for(
    const save_route *route, const char *path,
    const save_envelope_header *header, const uint8_t *payload,
    int inject_prefix_failure, save_acknowledgment *acknowledgment) {
  char stage_path[PATH_MAX];
  uint8_t expected[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t actual[SAVE_ENVELOPE_MAX_BYTES];
  const uint8_t *decoded_payload = NULL;
  save_envelope_header decoded_header;
  size_t actual_bytes = 0U;
  int fd = -1;
  int close_status = 0;
  int stage_exists = 0;
  int path_length = 0;
  if (route == NULL || path == NULL || header == NULL || payload == NULL ||
      acknowledgment == NULL || inject_prefix_failure < 0 ||
      inject_prefix_failure > 1 ||
      !save_encode_envelope(header, payload, expected)) {
    return SAVE_STAGE_FAILED;
  }
  path_length = snprintf(stage_path, sizeof(stage_path), "%s.stage.XXXXXX",
                         path);
  if (path_length < 0 || (size_t)path_length >= sizeof(stage_path)) {
    return SAVE_STAGE_FAILED;
  }
  fd = mkstemp(stage_path);
  if (fd < 0) {
    return SAVE_STAGE_FAILED;
  }
  stage_exists = 1;
  if (inject_prefix_failure != 0) {
    const size_t prefix_bytes = (size_t)SAVE_ENVELOPE_HEADER_BYTES +
                                (size_t)header->extent_bytes / 2U;
    if (prefix_bytes <= (size_t)SAVE_ENVELOPE_HEADER_BYTES ||
        !save_write_all(fd, expected, prefix_bytes)) {
      goto cleanup;
    }
    close_status = close(fd);
    fd = -1;
    if (close_status != 0 || unlink(stage_path) != 0) {
      stage_exists = 0;
      return SAVE_STAGE_FAILED;
    }
    stage_exists = 0;
    return SAVE_STAGE_INJECTED_PREFIX_FAILURE;
  }
  if (!save_write_all(fd, expected, sizeof(expected))) {
    goto cleanup;
  }
  close_status = close(fd);
  fd = -1;
  if (close_status != 0 || rename(stage_path, path) != 0) {
    goto cleanup;
  }
  stage_exists = 0;
  if (!save_read_file(path, actual, sizeof(actual), &actual_bytes) ||
      actual_bytes != sizeof(expected) ||
      memcmp(actual, expected, sizeof(expected)) != 0 ||
      !save_decode_envelope_for(route, actual, actual_bytes,
                                header->content_digest, &decoded_header,
                                &decoded_payload) ||
      memcmp(&decoded_header, header, sizeof(*header)) != 0 ||
      memcmp(decoded_payload, payload, route->media_extent) != 0 ||
      !save_publish_acknowledgment(actual, actual_bytes, &decoded_header,
                                   acknowledgment)) {
    return SAVE_STAGE_FAILED;
  }
  return SAVE_STAGE_COMMITTED;

cleanup:
  if (fd >= 0) {
    (void)close(fd);
  }
  if (stage_exists != 0 && unlink(stage_path) != 0 && errno != ENOENT) {
    return SAVE_STAGE_FAILED;
  }
  return SAVE_STAGE_FAILED;
}

static int save_expected_content_digest_for(
    const save_route *route, uint8_t digest[SAVE_DIGEST_BYTES]) {
  static uint8_t fixture[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  if (route == NULL || digest == NULL || route->build_fixture == NULL ||
      route->build_fixture(fixture, sizeof(fixture)) != sizeof(fixture) ||
      !save_sha256(fixture, sizeof(fixture), digest)) {
    return 0;
  }
  return 1;
}

static int save_open_for(const save_route *route, lf_instance **instance,
                         uint8_t content_digest[SAVE_DIGEST_BYTES]) {
  static uint8_t fixture[LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES];
  if (route == NULL || instance == NULL || content_digest == NULL ||
      route->build_fixture == NULL ||
      route->build_fixture(fixture, sizeof(fixture)) != sizeof(fixture) ||
      !save_sha256(fixture, sizeof(fixture), content_digest) ||
      !open_session_for_route(route, fixture, sizeof(fixture), instance)) {
    return 0;
  }
  return 1;
}

static int save_capture_media_for(const save_route *route,
                                 lf_instance *instance, uint8_t *payload,
                                 uint8_t progress, lf_media_info *info) {
  if (route == NULL || instance == NULL || payload == NULL || info == NULL ||
      route->media_matches == NULL) {
    return 0;
  }
  info->struct_size = sizeof(*info);
  if (lf_copy_media(instance, payload, route->media_extent, info) != LF_OK ||
      info->extent_bytes != route->media_extent || info->identity == NULL ||
      strcmp(info->identity, route->media_id) != 0 ||
      !route->media_matches(payload, route->media_extent, progress)) {
    return 0;
  }
  return 1;
}

static int save_import_validated_for(
    const save_route *route, lf_instance *instance, const uint8_t *bytes,
    size_t length, const uint8_t content_digest[SAVE_DIGEST_BYTES],
    uint32_t *import_calls, save_acknowledgment *host_ack,
    save_envelope_header *header_out) {
  save_envelope_header header;
  const uint8_t *payload = NULL;
  if (route == NULL || instance == NULL || import_calls == NULL ||
      !save_decode_envelope_for(route, bytes, length, content_digest, &header,
                                &payload)) {
    return 0;
  }
  *import_calls += 1U;
  if (lf_import_media(instance, header.media_id, payload,
                      (size_t)header.extent_bytes) != LF_OK) {
    return 0;
  }
  if (host_ack != NULL) {
    save_acknowledgment updated_ack = *host_ack;
    if (!save_publish_acknowledgment(bytes, length, &header, &updated_ack)) {
      return 0;
    }
    *host_ack = updated_ack;
  }
  if (header_out != NULL) {
    *header_out = header;
  }
  return 1;
}

static int save_read_validated_for(
    const save_route *route, const char *path,
    const uint8_t content_digest[SAVE_DIGEST_BYTES],
    uint8_t bytes[SAVE_ENVELOPE_MAX_BYTES], size_t *length,
    save_envelope_header *header, const uint8_t **payload) {
  if (!save_read_file(path, bytes, SAVE_ENVELOPE_MAX_BYTES, length) ||
      !save_decode_envelope_for(route, bytes, *length, content_digest, header,
                                payload)) {
    return 0;
  }
  return 1;
}

static int save_only_selected_file_remains(const char *path) {
  char directory_path[PATH_MAX];
  const char *separator = NULL;
  const char *basename = NULL;
  DIR *directory = NULL;
  struct dirent *entry = NULL;
  size_t directory_bytes = 0U;
  size_t matches = 0U;
  int okay = 0;
  if (path == NULL || path[0] == '\0') {
    return 0;
  }
  separator = strrchr(path, '/');
  basename = separator == NULL ? path : separator + 1;
  if (separator == NULL) {
    memcpy(directory_path, ".", 2U);
  } else if (separator == path) {
    memcpy(directory_path, "/", 2U);
  } else {
    directory_bytes = (size_t)(separator - path);
    if (directory_bytes >= sizeof(directory_path)) {
      return 0;
    }
    memcpy(directory_path, path, directory_bytes);
    directory_path[directory_bytes] = '\0';
  }
  directory = opendir(directory_path);
  if (directory == NULL) {
    return 0;
  }
  errno = 0;
  while ((entry = readdir(directory)) != NULL) {
    if (strcmp(entry->d_name, ".") == 0 ||
        strcmp(entry->d_name, "..") == 0) {
      continue;
    }
    if (strcmp(entry->d_name, basename) != 0) {
      goto cleanup;
    }
    matches += 1U;
  }
  okay = errno == 0 && matches == 1U;

cleanup:
  if (closedir(directory) != 0) {
    okay = 0;
  }
  return okay;
}

static int run_save_writer_for(const save_route *route,
                              const char *directory) {
  char save_path[PATH_MAX];
  uint8_t content_digest[SAVE_DIGEST_BYTES];
  uint8_t payload[GABBABOY_BATTERY_EXTENT];
  uint8_t later[GABBABOY_BATTERY_EXTENT];
  uint8_t first_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t repeated_envelope[SAVE_ENVELOPE_MAX_BYTES];
  size_t first_envelope_bytes = 0U;
  size_t repeated_envelope_bytes = 0U;
  lf_instance *instance = NULL;
  lf_media_info initial_info = {.struct_size = sizeof(initial_info)};
  lf_media_info info = {.struct_size = sizeof(info)};
  lf_media_info later_info = {.struct_size = sizeof(later_info)};
  save_envelope_header header;
  save_acknowledgment first_ack = {0};
  save_acknowledgment repeated_ack = {0};
  int okay = 0;
  const int path_length = snprintf(save_path, sizeof(save_path), "%s/selected.save",
                                   directory == NULL ? "" : directory);
  if (path_length < 0 || (size_t)path_length >= sizeof(save_path) ||
      !save_open_for(route, &instance, content_digest) ||
      !save_capture_media_for(route, instance, payload, UINT8_C(0xFF),
                              &initial_info) ||
      initial_info.guest_generation != 0U ||
      !save_advance_frame_for(route, instance, 1U) ||
      !save_capture_media_for(route, instance, payload, UINT8_C(0), &info) ||
      !save_advance_frame_for(route, instance, 2U) ||
      !save_capture_media_for(route, instance, payload, UINT8_C(1), &info) ||
      info.guest_generation != 2U ||
      !save_make_header_for(route, &header, content_digest, payload,
                            info.guest_generation) ||
      !save_advance_frame_for(route, instance, 3U) ||
      !save_capture_media_for(route, instance, later, UINT8_C(2), &later_info) ||
      later_info.guest_generation <= info.guest_generation ||
      !route->media_matches(payload, route->media_extent, UINT8_C(1)) ||
      save_commit_for(route, save_path, &header, payload, 0, &first_ack) !=
          SAVE_STAGE_COMMITTED ||
      first_ack.committed != 1 || first_ack.host_revision != 1U ||
      first_ack.guest_generation != info.guest_generation ||
      !save_read_file(save_path, first_envelope, sizeof(first_envelope),
                      &first_envelope_bytes) ||
      save_commit_for(route, save_path, &header, payload, 0, &repeated_ack) !=
          SAVE_STAGE_COMMITTED ||
      !save_acknowledgment_matches(&first_ack, &repeated_ack) ||
      !save_read_file(save_path, repeated_envelope, sizeof(repeated_envelope),
                      &repeated_envelope_bytes) ||
      first_envelope_bytes != repeated_envelope_bytes ||
      memcmp(first_envelope, repeated_envelope, first_envelope_bytes) != 0) {
    goto cleanup;
  }
  okay = 1;

cleanup:
  (void)lf_destroy(&instance);
  if (!okay) {
    return fail("save writer did not commit an exact and idempotent checkpoint");
  }
  if (route->is_cgb != 0 && route->is_mbc5 != 0) {
    (void)printf("gabbaboy_source_cgb_mbc5_save_writer: media=%s generation=%" PRIu64
                 " payload=exact idempotent=byte-identical result=pass pid=%ld\n",
                 route->media_id, info.guest_generation, (long)getpid());
  } else if (route->is_cgb != 0) {
    (void)printf("gabbaboy_source_cgb_mbc1_save_writer: media=%s generation=%" PRIu64
                 " payload=exact idempotent=byte-identical pid=%ld result=pass\n",
                 route->media_id, info.guest_generation, (long)getpid());
  } else if (route->is_mbc5 != 0) {
    (void)printf("gabbaboy_source_mbc5_save_writer: media=%s generation=%" PRIu64
                 " payload=exact idempotent=byte-identical result=pass pid=%ld\n",
                 route->media_id, info.guest_generation, (long)getpid());
  } else {
    (void)printf("gabbaboy_source_save_writer: guest-byte=1 generation=%" PRIu64
                 " committed-payload=exact idempotent-commit=byte-identical "
                 "result=pass\n",
                 info.guest_generation);
  }
  return EXIT_SUCCESS;
}

static int run_save_writer(const char *directory) {
  return run_save_writer_for(&k_save_route_mbc1, directory);
}

static int run_save_restorer_for(const save_route *route, const char *path) {
  uint8_t content_digest[SAVE_DIGEST_BYTES];
  uint8_t envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t retained_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t initial[GABBABOY_BATTERY_EXTENT];
  uint8_t restored[GABBABOY_BATTERY_EXTENT];
  uint8_t continued[GABBABOY_BATTERY_EXTENT];
  const uint8_t *payload = NULL;
  size_t envelope_bytes = 0U;
  size_t retained_envelope_bytes = 0U;
  save_envelope_header header;
  lf_instance *instance = NULL;
  lf_media_info initial_info = {.struct_size = sizeof(initial_info)};
  lf_media_info restored_info = {.struct_size = sizeof(restored_info)};
  lf_media_info continued_info = {.struct_size = sizeof(continued_info)};
  uint32_t import_calls = 0U;
  uint32_t positive_advances = 0U;
  int okay = 0;
  if (!save_expected_content_digest_for(route, content_digest) ||
      !save_read_validated_for(route, path, content_digest, envelope,
                               &envelope_bytes, &header, &payload) ||
      !save_open_for(route, &instance, content_digest) ||
      !save_capture_media_for(route, instance, initial, UINT8_C(0xFF),
                              &initial_info) ||
      initial_info.guest_generation != 0U || positive_advances != 0U ||
      !save_import_validated_for(route, instance, envelope, envelope_bytes,
                                 content_digest, &import_calls, NULL, NULL) ||
      import_calls != 1U ||
      !save_capture_media_for(route, instance, restored, UINT8_C(1),
                              &restored_info) ||
      restored_info.guest_generation != initial_info.guest_generation + 1U ||
      positive_advances != 0U ||
      !save_advance_frame_for(route, instance, 1U)) {
    goto cleanup;
  }
  positive_advances += 1U;
  if (!save_capture_media_for(route, instance, continued, UINT8_C(2),
                              &continued_info) ||
      continued_info.guest_generation <= restored_info.guest_generation ||
      memcmp(restored, payload, route->media_extent) != 0 ||
      !save_read_file(path, retained_envelope, sizeof(retained_envelope),
                      &retained_envelope_bytes) ||
      retained_envelope_bytes != envelope_bytes ||
      memcmp(retained_envelope, envelope, envelope_bytes) != 0) {
    goto cleanup;
  }
  okay = 1;

cleanup:
  (void)lf_destroy(&instance);
  if (!okay) {
    return fail("fresh save restorer rejected its envelope or continued from the wrong checkpoint");
  }
  if (route->is_cgb != 0 && route->is_mbc5 != 0) {
    (void)printf("gabbaboy_source_cgb_mbc5_save_restorer: imported=1 continuation=2 "
                 "import-before-advance=pass result=pass pid=%ld\n",
                 (long)getpid());
  } else if (route->is_cgb != 0) {
    (void)printf("gabbaboy_source_cgb_mbc1_save_restorer: imported=1 continuation=2 "
                 "import-before-advance=pass retained-record=byte-identical pid=%ld result=pass\n",
                 (long)getpid());
  } else if (route->is_mbc5 != 0) {
    (void)printf("gabbaboy_source_mbc5_save_restorer: imported=1 continuation=2 "
                 "import-before-advance=pass result=pass pid=%ld\n",
                 (long)getpid());
  } else {
    (void)printf("gabbaboy_source_save_restorer: imported-byte=1 continuation=2 "
                 "import-before-advance=pass generation=%" PRIu64
                 " result=pass\n",
                 continued_info.guest_generation);
  }
  return EXIT_SUCCESS;
}

static int run_save_restorer(const char *path) {
  return run_save_restorer_for(&k_save_route_mbc1, path);
}

static int run_snapshot_save_producer(const char *checkpoint_path,
                                      const char *save_directory) {
  char save_path[PATH_MAX];
  char build_id[80U];
  char fixture_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char snapshot_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char r2_payload_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char r3_payload_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char r2_envelope_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char r3_envelope_hex[2U * SAVE_DIGEST_BYTES + 1U];
  uint8_t fixture_digest[SAVE_DIGEST_BYTES];
  uint8_t snapshot_digest[SAVE_DIGEST_BYTES];
  uint8_t r2_payload_digest[SAVE_DIGEST_BYTES];
  uint8_t r3_payload_digest[SAVE_DIGEST_BYTES];
  uint8_t r2_payload[GABBABOY_BATTERY_EXTENT];
  uint8_t r3_payload[GABBABOY_BATTERY_EXTENT];
  uint8_t r2_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t r3_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t r2_envelope_digest[SAVE_DIGEST_BYTES];
  uint8_t r3_envelope_digest[SAVE_DIGEST_BYTES];
  const uint8_t *verified_r2_payload = NULL;
  const uint8_t *verified_r3_payload = NULL;
  uint8_t *snapshot = NULL;
  size_t snapshot_bytes = 0U;
  size_t r2_envelope_bytes = 0U;
  size_t r3_envelope_bytes = 0U;
  save_envelope_header r2_header;
  save_envelope_header r3_header;
  save_envelope_header verified_r2_header;
  save_envelope_header verified_r3_header;
  lf_media_info r2_info = {.struct_size = sizeof(r2_info)};
  lf_media_info r3_info = {.struct_size = sizeof(r3_info)};
  lf_instance *instance = NULL;
  save_acknowledgment acknowledgment = {0};
  save_acknowledgment r2_acknowledgment = {0};
  int snapshot_fd = -1;
  int okay = 0;

  const int save_path_length =
      snprintf(save_path, sizeof(save_path), "%s/selected.save",
               save_directory == NULL ? "" : save_directory);
  if (checkpoint_path == NULL || checkpoint_path[0] == '\0' ||
      save_directory == NULL || save_directory[0] == '\0' ||
      save_path_length < 0 || (size_t)save_path_length >= sizeof(save_path) ||
      !save_build_identity_for(&k_save_route_mbc1, build_id) ||
      !save_open_explicit_for(&k_save_route_mbc1, &instance, fixture_digest) ||
      !battery_advance_frame(instance, 1U) ||
      !battery_advance_frame(instance, 2U) ||
      !save_capture_media_for(&k_save_route_mbc1, instance, r2_payload,
                              UINT8_C(0x01), &r2_info) ||
      r2_info.guest_generation != 2U) {
    goto cleanup;
  }

  if (lf_get_snapshot_size(instance, &snapshot_bytes) != LF_OK ||
      snapshot_bytes != SNAPSHOT_SAVE_EXPECTED_BYTES ||
      snapshot_bytes > SNAPSHOT_SAVE_MAX_BYTES) {
    goto cleanup;
  }
  snapshot = (uint8_t *)malloc(snapshot_bytes);
  if (snapshot == NULL ||
      lf_capture_snapshot(instance, snapshot, snapshot_bytes) != LF_OK ||
      !snapshot_media_matches(instance, UINT8_C(0x01), NULL) ||
      !save_sha256(snapshot, snapshot_bytes, snapshot_digest)) {
    goto cleanup;
  }
  snapshot_fd = open(checkpoint_path,
                     O_WRONLY | O_CREAT | O_EXCL,
                     S_IRUSR | S_IWUSR);
  if (snapshot_fd < 0 || !save_write_all(snapshot_fd, snapshot,
                                          snapshot_bytes)) {
    goto cleanup;
  }
  const int snapshot_close_status = close(snapshot_fd);
  snapshot_fd = -1;
  if (snapshot_close_status != 0 ||
      !save_make_header_for(&k_save_route_mbc1, &r2_header, fixture_digest,
                            r2_payload, r2_info.guest_generation) ||
      save_commit_for(&k_save_route_mbc1, save_path, &r2_header, r2_payload,
                      0, &acknowledgment) != SAVE_STAGE_COMMITTED ||
      acknowledgment.committed != 1 || acknowledgment.host_revision != 1U ||
      acknowledgment.guest_generation != r2_info.guest_generation ||
      !save_read_validated_for(&k_save_route_mbc1, save_path, fixture_digest,
                               r2_envelope, &r2_envelope_bytes,
                               &verified_r2_header, &verified_r2_payload) ||
      r2_envelope_bytes != (size_t)SAVE_ENVELOPE_HEADER_BYTES +
                               GABBABOY_BATTERY_EXTENT ||
      memcmp(&r2_header, &verified_r2_header, sizeof(r2_header)) != 0 ||
      memcmp(r2_payload, verified_r2_payload, sizeof(r2_payload)) != 0 ||
      !save_sha256(r2_envelope, r2_envelope_bytes, r2_envelope_digest)) {
    goto cleanup;
  }
  r2_acknowledgment = acknowledgment;

  if (!battery_advance_frame(instance, 3U) ||
      !save_capture_media_for(&k_save_route_mbc1, instance, r3_payload,
                              UINT8_C(0x02), &r3_info) ||
      r3_info.guest_generation <= r2_info.guest_generation ||
      memcmp(r2_payload, r3_payload, sizeof(r2_payload)) == 0 ||
      !save_make_header_for(&k_save_route_mbc1, &r3_header, fixture_digest,
                            r3_payload, r3_info.guest_generation) ||
      save_commit_for(&k_save_route_mbc1, save_path, &r3_header, r3_payload,
                      0, &acknowledgment) != SAVE_STAGE_COMMITTED ||
      acknowledgment.host_revision != r2_acknowledgment.host_revision + 1U ||
      acknowledgment.guest_generation != r3_info.guest_generation ||
      !save_read_validated_for(&k_save_route_mbc1, save_path, fixture_digest,
                               r3_envelope, &r3_envelope_bytes,
                               &verified_r3_header, &verified_r3_payload) ||
      r3_envelope_bytes != r2_envelope_bytes ||
      memcmp(r3_envelope, r2_envelope, r3_envelope_bytes) == 0 ||
      memcmp(&r3_header, &verified_r3_header, sizeof(r3_header)) != 0 ||
      memcmp(r3_payload, verified_r3_payload, sizeof(r3_payload)) != 0 ||
      !save_sha256(r3_envelope, r3_envelope_bytes, r3_envelope_digest) ||
      !save_only_selected_file_remains(save_path)) {
    goto cleanup;
  }

  if (!save_sha256(r2_payload, sizeof(r2_payload), r2_payload_digest) ||
      !save_sha256(r3_payload, sizeof(r3_payload), r3_payload_digest)) {
    goto cleanup;
  }
  save_digest_hex(fixture_digest, fixture_hex);
  save_digest_hex(snapshot_digest, snapshot_hex);
  save_digest_hex(r2_payload_digest, r2_payload_hex);
  save_digest_hex(r3_payload_digest, r3_payload_hex);
  save_digest_hex(r2_envelope_digest, r2_envelope_hex);
  save_digest_hex(r3_envelope_digest, r3_envelope_hex);
  okay = 1;

cleanup:
  if (snapshot_fd >= 0 && close(snapshot_fd) != 0) {
    okay = 0;
  }
  free(snapshot);
  if (instance != NULL && lf_destroy(&instance) != LF_OK) {
    okay = 0;
  }
  if (!okay) {
    return fail("fresh-process snapshot save producer failed its R2/R3 or snapshot assertions");
  }
  (void)printf(
      "gabbaboy_source_snapshot_save_producer: profile=%s configuration=%s build=%s fixture=%s snapshot=%s r2-payload=%s r3-payload=%s r2-envelope=%s r3-envelope-digest=%s producer-pid=%ld result=pass\n",
      k_save_route_mbc1.profile_id, k_save_route_mbc1.configuration_id,
      build_id, fixture_hex, snapshot_hex, r2_payload_hex, r3_payload_hex,
      r2_envelope_hex, r3_envelope_hex, (long)getpid());
  return EXIT_SUCCESS;
}

static int run_snapshot_save_restorer(const char *checkpoint_path,
                                      const char *selected_save_path,
                                      const char *negative_kind) {
  char build_id[80U];
  char fixture_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char snapshot_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char r2_payload_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char r3_payload_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char r3_envelope_hex[2U * SAVE_DIGEST_BYTES + 1U];
  char r2_commit_envelope_hex[2U * SAVE_DIGEST_BYTES + 1U];
  uint8_t fixture_digest[SAVE_DIGEST_BYTES];
  uint8_t snapshot_digest[SAVE_DIGEST_BYTES];
  uint8_t expected_r3_envelope_digest[SAVE_DIGEST_BYTES];
  uint8_t actual_r3_envelope_digest[SAVE_DIGEST_BYTES];
  uint8_t r2_payload_digest[SAVE_DIGEST_BYTES];
  uint8_t r3_payload_digest[SAVE_DIGEST_BYTES];
  uint8_t r3_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t selected_after_restore[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t failed_selected_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t r2_commit_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t idempotent_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t r3_payload[GABBABOY_BATTERY_EXTENT];
  uint8_t restored_r2[GABBABOY_BATTERY_EXTENT];
  uint8_t live_r2_after_failure[GABBABOY_BATTERY_EXTENT];
  uint8_t continued_r3[GABBABOY_BATTERY_EXTENT];
  uint8_t *snapshot = NULL;
  uint8_t *snapshot_after_failure = NULL;
  const uint8_t *selected_r3_payload = NULL;
  const uint8_t *selected_after_restore_payload = NULL;
  const uint8_t *failed_selected_payload = NULL;
  const uint8_t *committed_r2_payload = NULL;
  const uint8_t *idempotent_payload = NULL;
  size_t r3_envelope_bytes = 0U;
  size_t selected_after_restore_bytes = 0U;
  size_t failed_selected_bytes = 0U;
  size_t r2_commit_envelope_bytes = 0U;
  size_t idempotent_envelope_bytes = 0U;
  size_t snapshot_bytes = 0U;
  size_t checkpoint_bytes = 0U;
  save_envelope_header selected_r3_header;
  save_envelope_header imported_r3_header;
  save_envelope_header selected_after_restore_header;
  save_envelope_header failed_selected_header;
  save_envelope_header committed_r2_header;
  save_envelope_header idempotent_header;
  save_envelope_header r2_header;
  lf_media_info empty_info = {.struct_size = sizeof(empty_info)};
  lf_media_info imported_r3_info = {.struct_size = sizeof(imported_r3_info)};
  lf_media_info restored_r2_info = {.struct_size = sizeof(restored_r2_info)};
  lf_media_info live_r2_after_failure_info = {
      .struct_size = sizeof(live_r2_after_failure_info)};
  lf_media_info continued_r3_info = {.struct_size = sizeof(continued_r3_info)};
  lf_run_result zero_before = {.struct_size = sizeof(zero_before)};
  lf_run_result zero_after = {.struct_size = sizeof(zero_after)};
  lf_instance *instance = NULL;
  save_acknowledgment selected_r3_acknowledgment = {0};
  save_acknowledgment retained_r3_acknowledgment = {0};
  save_acknowledgment expected_r3_acknowledgment = {0};
  save_acknowledgment expected_r2_acknowledgment = {0};
  save_acknowledgment before_idempotent_acknowledgment = {0};
  uint32_t import_calls = 0U;
  uint32_t positive_advances = 0U;
  int okay = 0;
  int negative_detected = 0;
  int cleanup_ok = 1;

  if (negative_kind != NULL &&
      strcmp(negative_kind, "restored-media") != 0 &&
      strcmp(negative_kind, "selected-envelope") != 0 &&
      strcmp(negative_kind, "acknowledgment") != 0 &&
      strcmp(negative_kind, "continuation") != 0) {
    return fail("unknown fresh-process snapshot-save oracle class");
  }

  if (checkpoint_path == NULL || checkpoint_path[0] == '\0' ||
      selected_save_path == NULL || selected_save_path[0] == '\0' ||
      !save_build_identity_for(&k_save_route_mbc1, build_id) ||
      !save_expected_content_digest_for(&k_save_route_mbc1, fixture_digest) ||
      !save_read_validated_for(&k_save_route_mbc1, selected_save_path,
                               fixture_digest, r3_envelope,
                               &r3_envelope_bytes, &selected_r3_header,
                               &selected_r3_payload) ||
      !k_save_route_mbc1.media_matches(
          selected_r3_payload, k_save_route_mbc1.media_extent, UINT8_C(0x02)) ||
      !save_open_explicit_for(&k_save_route_mbc1, &instance, fixture_digest) ||
      !save_capture_media_for(&k_save_route_mbc1, instance, restored_r2,
                              UINT8_C(0xFF), &empty_info) ||
      empty_info.guest_generation != 0U || positive_advances != 0U) {
    goto cleanup;
  }
  memcpy(r3_payload, selected_r3_payload, sizeof(r3_payload));
  if (!save_import_validated_for(
          &k_save_route_mbc1, instance, r3_envelope, r3_envelope_bytes,
          fixture_digest, &import_calls, &selected_r3_acknowledgment,
          &imported_r3_header) ||
      import_calls != 1U ||
      memcmp(&selected_r3_header, &imported_r3_header,
             sizeof(selected_r3_header)) != 0 ||
      selected_r3_acknowledgment.committed != 1 ||
      selected_r3_acknowledgment.host_revision != 1U ||
      selected_r3_acknowledgment.guest_generation !=
          selected_r3_header.guest_generation ||
      !save_capture_media_for(&k_save_route_mbc1, instance, continued_r3,
                              UINT8_C(0x02), &imported_r3_info) ||
      memcmp(continued_r3, r3_payload, sizeof(r3_payload)) != 0 ||
      positive_advances != 0U ||
      !save_sha256(r3_envelope, r3_envelope_bytes,
                   expected_r3_envelope_digest)) {
    goto cleanup;
  }
  retained_r3_acknowledgment = selected_r3_acknowledgment;

  if (lf_get_snapshot_size(instance, &snapshot_bytes) != LF_OK ||
      snapshot_bytes != SNAPSHOT_SAVE_EXPECTED_BYTES ||
      snapshot_bytes > SNAPSHOT_SAVE_MAX_BYTES) {
    goto cleanup;
  }
  snapshot = (uint8_t *)malloc(snapshot_bytes);
  if (snapshot == NULL ||
      !save_read_file(checkpoint_path, snapshot, snapshot_bytes,
                      &checkpoint_bytes) ||
      checkpoint_bytes != snapshot_bytes ||
      !save_sha256(snapshot, snapshot_bytes, snapshot_digest) ||
      positive_advances != 0U ||
      lf_restore_snapshot(instance, snapshot, snapshot_bytes) != LF_OK ||
      positive_advances != 0U ||
      !save_capture_media_for(&k_save_route_mbc1, instance, restored_r2,
                              UINT8_C(0x01), &restored_r2_info) ||
      restored_r2_info.guest_generation <= imported_r3_info.guest_generation ||
      !save_read_validated_for(
          &k_save_route_mbc1, selected_save_path, fixture_digest,
          selected_after_restore, &selected_after_restore_bytes,
          &selected_after_restore_header, &selected_after_restore_payload) ||
      selected_after_restore_bytes != r3_envelope_bytes ||
      memcmp(selected_after_restore, r3_envelope, r3_envelope_bytes) != 0 ||
      memcmp(selected_after_restore_payload, r3_payload,
             sizeof(r3_payload)) != 0 ||
      memcmp(&selected_after_restore_header, &selected_r3_header,
             sizeof(selected_r3_header)) != 0 ||
      !save_acknowledgment_matches(&selected_r3_acknowledgment,
                                   &retained_r3_acknowledgment) ||
      !save_only_selected_file_remains(selected_save_path)) {
    goto cleanup;
  }

  if (!snapshot_save_media_matches_literal(
          restored_r2, UINT8_C(0x01),
          negative_kind != NULL &&
              strcmp(negative_kind, "restored-media") == 0)) {
    if (negative_kind != NULL &&
        strcmp(negative_kind, "restored-media") == 0) {
      negative_detected = 1;
    }
    goto cleanup;
  }
  if (!save_sha256(selected_after_restore, selected_after_restore_bytes,
                   actual_r3_envelope_digest)) {
    goto cleanup;
  }
  if (negative_kind != NULL &&
      strcmp(negative_kind, "selected-envelope") == 0) {
    expected_r3_envelope_digest[0] ^= UINT8_C(0x01);
  }
  if (memcmp(actual_r3_envelope_digest, expected_r3_envelope_digest,
             sizeof(actual_r3_envelope_digest)) != 0) {
    if (negative_kind != NULL &&
        strcmp(negative_kind, "selected-envelope") == 0) {
      negative_detected = 1;
    }
    goto cleanup;
  }
  expected_r3_acknowledgment = retained_r3_acknowledgment;
  if (negative_kind != NULL &&
      strcmp(negative_kind, "acknowledgment") == 0) {
    expected_r3_acknowledgment.host_revision += 1U;
  }
  if (!save_acknowledgment_matches(&selected_r3_acknowledgment,
                                   &expected_r3_acknowledgment)) {
    if (negative_kind != NULL &&
        strcmp(negative_kind, "acknowledgment") == 0) {
      negative_detected = 1;
    }
    goto cleanup;
  }

  if (!snapshot_test_zero_work(instance, &zero_before) ||
      !snapshot_test_capture(instance, snapshot, snapshot_bytes) ||
      !save_make_header_for(&k_save_route_mbc1, &r2_header, fixture_digest,
                            restored_r2, restored_r2_info.guest_generation)) {
    goto cleanup;
  }
  snapshot_after_failure = (uint8_t *)malloc(snapshot_bytes);
  if (snapshot_after_failure == NULL ||
      save_commit_for(&k_save_route_mbc1, selected_save_path, &r2_header,
                      restored_r2, 1, &selected_r3_acknowledgment) !=
          SAVE_STAGE_INJECTED_PREFIX_FAILURE ||
      !save_acknowledgment_matches(&selected_r3_acknowledgment,
                                   &retained_r3_acknowledgment) ||
      !save_read_validated_for(&k_save_route_mbc1, selected_save_path,
                               fixture_digest, failed_selected_envelope,
                               &failed_selected_bytes, &failed_selected_header,
                               &failed_selected_payload) ||
      failed_selected_bytes != r3_envelope_bytes ||
      memcmp(failed_selected_envelope, r3_envelope, r3_envelope_bytes) != 0 ||
      memcmp(failed_selected_payload, r3_payload, sizeof(r3_payload)) != 0 ||
      memcmp(&failed_selected_header, &selected_r3_header,
             sizeof(selected_r3_header)) != 0 ||
      !save_only_selected_file_remains(selected_save_path) ||
      !snapshot_test_zero_work(instance, &zero_after) ||
      !snapshot_test_run_results_equal(&zero_before, &zero_after) ||
      !snapshot_test_capture(instance, snapshot_after_failure, snapshot_bytes) ||
      memcmp(snapshot, snapshot_after_failure, snapshot_bytes) != 0 ||
      !save_capture_media_for(&k_save_route_mbc1, instance,
                              live_r2_after_failure, UINT8_C(0x01),
                              &live_r2_after_failure_info) ||
      live_r2_after_failure_info.guest_generation !=
          restored_r2_info.guest_generation ||
      memcmp(live_r2_after_failure, restored_r2, sizeof(restored_r2)) != 0 ||
      !save_acknowledgment_matches(&selected_r3_acknowledgment,
                                   &retained_r3_acknowledgment) ||
      !save_only_selected_file_remains(selected_save_path)) {
    goto cleanup;
  }

  if (save_commit_for(&k_save_route_mbc1, selected_save_path, &r2_header,
                      restored_r2, 0, &selected_r3_acknowledgment) !=
          SAVE_STAGE_COMMITTED ||
      !save_read_validated_for(&k_save_route_mbc1, selected_save_path,
                               fixture_digest, r2_commit_envelope,
                               &r2_commit_envelope_bytes,
                               &committed_r2_header, &committed_r2_payload) ||
      r2_commit_envelope_bytes != r3_envelope_bytes ||
      memcmp(r2_commit_envelope, r3_envelope,
             r2_commit_envelope_bytes) == 0 ||
      memcmp(&committed_r2_header, &r2_header, sizeof(r2_header)) != 0 ||
      memcmp(committed_r2_payload, restored_r2, sizeof(restored_r2)) != 0 ||
      !save_only_selected_file_remains(selected_save_path)) {
    goto cleanup;
  }
  expected_r2_acknowledgment = retained_r3_acknowledgment;
  if (!save_publish_acknowledgment(
          r2_commit_envelope, r2_commit_envelope_bytes, &committed_r2_header,
          &expected_r2_acknowledgment) ||
      !save_acknowledgment_matches(&selected_r3_acknowledgment,
                                   &expected_r2_acknowledgment) ||
      selected_r3_acknowledgment.host_revision !=
          retained_r3_acknowledgment.host_revision + 1U ||
      selected_r3_acknowledgment.guest_generation !=
          restored_r2_info.guest_generation) {
    goto cleanup;
  }

  before_idempotent_acknowledgment = selected_r3_acknowledgment;
  if (save_commit_for(&k_save_route_mbc1, selected_save_path, &r2_header,
                      restored_r2, 0, &selected_r3_acknowledgment) !=
          SAVE_STAGE_COMMITTED ||
      !save_acknowledgment_matches(&selected_r3_acknowledgment,
                                   &before_idempotent_acknowledgment) ||
      !save_read_validated_for(&k_save_route_mbc1, selected_save_path,
                               fixture_digest, idempotent_envelope,
                               &idempotent_envelope_bytes, &idempotent_header,
                               &idempotent_payload) ||
      idempotent_envelope_bytes != r2_commit_envelope_bytes ||
      memcmp(idempotent_envelope, r2_commit_envelope,
             r2_commit_envelope_bytes) != 0 ||
      memcmp(&idempotent_header, &r2_header, sizeof(r2_header)) != 0 ||
      memcmp(idempotent_payload, restored_r2, sizeof(restored_r2)) != 0 ||
      !save_only_selected_file_remains(selected_save_path) ||
      !save_advance_frame_for(&k_save_route_mbc1, instance, 3U)) {
    goto cleanup;
  }
  positive_advances += 1U;
  if (!save_capture_media_for(&k_save_route_mbc1, instance, continued_r3,
                              UINT8_C(0x02), &continued_r3_info)) {
    goto cleanup;
  }
  const uint8_t expected_continuation_progress =
      negative_kind != NULL && strcmp(negative_kind, "continuation") == 0
          ? UINT8_C(0x03)
          : UINT8_C(0x02);
  if (!snapshot_save_media_matches_literal(
          continued_r3, expected_continuation_progress, 0)) {
    if (negative_kind != NULL &&
        strcmp(negative_kind, "continuation") == 0) {
      negative_detected = 1;
    }
    goto cleanup;
  }
  if (continued_r3_info.guest_generation <= restored_r2_info.guest_generation ||
      memcmp(restored_r2, continued_r3, sizeof(restored_r2)) == 0 ||
      memcmp(continued_r3, r3_payload, sizeof(continued_r3)) != 0 ||
      !save_sha256(restored_r2, sizeof(restored_r2), r2_payload_digest) ||
      !save_sha256(r3_payload, sizeof(r3_payload), r3_payload_digest)) {
    goto cleanup;
  }
  save_digest_hex(fixture_digest, fixture_hex);
  save_digest_hex(snapshot_digest, snapshot_hex);
  save_digest_hex(r2_payload_digest, r2_payload_hex);
  save_digest_hex(r3_payload_digest, r3_payload_hex);
  save_digest_hex(expected_r2_acknowledgment.envelope_digest,
                  r2_commit_envelope_hex);
  save_digest_hex(retained_r3_acknowledgment.envelope_digest,
                  r3_envelope_hex);
  okay = 1;

cleanup:
  free(snapshot_after_failure);
  free(snapshot);
  if (instance != NULL && lf_destroy(&instance) != LF_OK) {
    cleanup_ok = 0;
  }
  if (negative_detected && cleanup_ok) {
    (void)fprintf(stderr,
                  "gabbaboy_snapshot_save_oracle_mismatch: kind=%s restorer-pid=%ld\n",
                  negative_kind, (long)getpid());
    return EXIT_FAILURE;
  }
  if (!cleanup_ok) {
    okay = 0;
  }
  if (!okay) {
    return fail("fresh-process snapshot save restorer failed its R2/R3 preservation or continuation assertions");
  }
  (void)printf(
      "gabbaboy_source_snapshot_save_restorer: profile=%s configuration=%s build=%s fixture=%s snapshot=%s r2-payload=%s r3-payload=%s r3-envelope-digest=%s r2-commit-envelope=%s import-before-advance=pass restore-before-advance=pass selected-r3=exact pre-rename=failed r3-envelope=exact r3-ack=exact live-r2=exact stage-cleanup=pass r2-restaged=pass r2-reopen-before-ack=pass continuation=literal restorer-pid=%ld result=pass\n",
      k_save_route_mbc1.profile_id, k_save_route_mbc1.configuration_id,
      build_id, fixture_hex, snapshot_hex, r2_payload_hex, r3_payload_hex,
      r3_envelope_hex, r2_commit_envelope_hex, (long)getpid());
  return EXIT_SUCCESS;
}

static int run_save_failed_writer_for(const save_route *route,
                                      const char *path) {
  uint8_t content_digest[SAVE_DIGEST_BYTES];
  uint8_t previous_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t actual_envelope[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t previous_payload[GABBABOY_BATTERY_EXTENT];
  uint8_t imported[GABBABOY_BATTERY_EXTENT];
  uint8_t attempted[GABBABOY_BATTERY_EXTENT];
  uint8_t attempted_after[GABBABOY_BATTERY_EXTENT];
  const uint8_t *payload = NULL;
  size_t previous_bytes = 0U;
  size_t actual_bytes = 0U;
  save_envelope_header header;
  lf_instance *instance = NULL;
  lf_media_info initial_info = {.struct_size = sizeof(initial_info)};
  lf_media_info imported_info = {.struct_size = sizeof(imported_info)};
  lf_media_info attempted_info = {.struct_size = sizeof(attempted_info)};
  lf_media_info attempted_after_info = {
      .struct_size = sizeof(attempted_after_info)};
  save_acknowledgment previous_ack = {0};
  save_acknowledgment host_ack = {0};
  uint32_t import_calls = 0U;
  int okay = 0;
  if (!save_expected_content_digest_for(route, content_digest) ||
      !save_read_validated_for(route, path, content_digest, previous_envelope,
                               &previous_bytes, &header, &payload) ||
      !route->media_matches(payload, route->media_extent, UINT8_C(1)) ||
      !save_sha256(payload, GABBABOY_BATTERY_EXTENT, header.payload_digest)) {
    goto cleanup;
  }
  memcpy(previous_payload, payload, sizeof(previous_payload));
  if (!save_sha256(previous_envelope, previous_bytes,
                   previous_ack.envelope_digest)) {
    goto cleanup;
  }
  previous_ack.committed = 1;
  previous_ack.host_revision = 1U;
  previous_ack.guest_generation = header.guest_generation;
  host_ack = previous_ack;
  if (!save_open_for(route, &instance, content_digest) ||
      !save_capture_media_for(route, instance, imported, UINT8_C(0xFF),
                              &initial_info) ||
      initial_info.guest_generation != 0U ||
      !save_import_validated_for(route, instance, previous_envelope,
                                 previous_bytes, content_digest, &import_calls,
                                 NULL, NULL) ||
      import_calls != 1U ||
      !save_capture_media_for(route, instance, imported, UINT8_C(1),
                              &imported_info) ||
      !save_advance_frame_for(route, instance, 1U) ||
      !save_capture_media_for(route, instance, attempted, UINT8_C(2),
                              &attempted_info) ||
      attempted_info.guest_generation == 0U) {
    goto cleanup;
  }
  for (size_t attempt = 0U; attempt < 2U; ++attempt) {
    save_envelope_header attempted_header;
    if (!save_make_header_for(route, &attempted_header, content_digest,
                              attempted, attempted_info.guest_generation) ||
        save_commit_for(route, path, &attempted_header, attempted, 1,
                        &host_ack) !=
            SAVE_STAGE_INJECTED_PREFIX_FAILURE ||
        !save_acknowledgment_matches(&host_ack, &previous_ack) ||
        !save_only_selected_file_remains(path) ||
        !save_read_file(path, actual_envelope, sizeof(actual_envelope),
                        &actual_bytes) ||
        actual_bytes != previous_bytes ||
        memcmp(actual_envelope, previous_envelope, previous_bytes) != 0 ||
        !save_capture_media_for(route, instance, attempted_after,
                                UINT8_C(2), &attempted_after_info) ||
        attempted_after_info.guest_generation !=
            attempted_info.guest_generation ||
        memcmp(attempted_after, attempted, route->media_extent) != 0 ||
        memcmp(previous_payload, previous_envelope +
                   (size_t)SAVE_ENVELOPE_HEADER_BYTES,
               sizeof(previous_payload)) != 0) {
      goto cleanup;
    }
  }
  okay = 1;

cleanup:
  (void)lf_destroy(&instance);
  if (!okay) {
    return fail("partial staged save failure changed the selected envelope or prior acknowledgment");
  }
  if (route->is_cgb != 0 && route->is_mbc5 != 0) {
    (void)printf("gabbaboy_source_cgb_mbc5_save_failure: pre-rename=failed "
                 "previous-envelope=exact previous-ack=exact "
                 "stage-cleanup=pass fresh-restore=pending result=pass pid=%ld\n",
                 (long)getpid());
  } else if (route->is_cgb != 0) {
    (void)printf("gabbaboy_source_cgb_mbc1_save_failure: pre-rename=failed "
                 "previous-envelope=exact previous-ack=exact "
                 "stage-cleanup=pass fresh-restore=pending pid=%ld result=pass\n",
                 (long)getpid());
  } else if (route->is_mbc5 != 0) {
    (void)printf("gabbaboy_source_mbc5_save_failure: pre-rename=failed "
                 "previous-envelope=exact previous-ack=exact "
                 "stage-cleanup=pass fresh-restore=pending result=pass pid=%ld\n",
                 (long)getpid());
  } else {
    (void)puts("gabbaboy_source_save_failure_writer: prefix-write=failed-before-rename "
               "previous-envelope=exact previous-ack=exact stage-cleanup=pass result=pass");
  }
  return EXIT_SUCCESS;
}

static int run_save_failed_writer(const char *path) {
  return run_save_failed_writer_for(&k_save_route_mbc1, path);
}

typedef struct save_envelope_mutation {
  const char *name;
  size_t offset;
  uint64_t value;
  int kind;
} save_envelope_mutation;

static int save_check_selected_unchanged_for(
    const save_route *route, const char *path, const uint8_t *expected,
    size_t expected_bytes, const save_acknowledgment *expected_ack,
    const save_acknowledgment *actual_ack) {
  uint8_t actual[SAVE_ENVELOPE_MAX_BYTES];
  size_t actual_bytes = 0U;
  save_envelope_header header;
  const uint8_t *payload = NULL;
  uint8_t content_digest[SAVE_DIGEST_BYTES];
  save_acknowledgment recomputed = {0};
  if (expected_ack == NULL || actual_ack == NULL ||
      !save_acknowledgment_matches(expected_ack, actual_ack) ||
      !save_expected_content_digest_for(route, content_digest) ||
      !save_read_file(path, actual, sizeof(actual), &actual_bytes) ||
      actual_bytes != expected_bytes ||
      memcmp(actual, expected, expected_bytes) != 0 ||
      !save_decode_envelope_for(route, actual, actual_bytes, content_digest,
                                &header, &payload) ||
      !save_sha256(actual, actual_bytes, recomputed.envelope_digest)) {
    return 0;
  }
  recomputed.committed = 1;
  recomputed.host_revision = actual_ack->host_revision;
  recomputed.guest_generation = header.guest_generation;
  return save_acknowledgment_matches(actual_ack, &recomputed);
}

static int run_save_envelope_refusals_for(const save_route *route,
                                          const char *path,
                                          const char *failure_injection) {
  static const save_envelope_mutation mutations[] = {
      {"magic", 0U, 0U, 0},
      {"version", 8U, 0U, 1},
      {"header-truncation", 0U, 0U, 2},
      {"payload-truncation", 0U, 0U, 3},
      {"trailing", 0U, 0U, 4},
      {"encoded-size-overflow", 12U, UINT32_MAX, 5},
      {"extent-overflow", 16U, UINT64_MAX, 6},
      {"payload-digest", 64U, 0U, 7},
      {"content-digest", 32U, 0U, 8},
      {"profile", 96U, 0U, 9},
      {"configuration", 128U, 0U, 10},
      {"media", 160U, 0U, 11},
      {"extent-zero", 16U, 0U, 12},
      {"extent-8191", 16U, UINT64_C(8191), 12},
      {"extent-8193", 16U, UINT64_C(8193), 12},
      {"foreign-cgb-mbc5-identity", 160U, 0U, 13},
      {"foreign-dmg-mbc1-identity", 160U, 0U, 14},
  };
  uint8_t content_digest[SAVE_DIGEST_BYTES];
  uint8_t selected[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t candidate[SAVE_ENVELOPE_MAX_BYTES + 1U];
  uint8_t bounded_record[SAVE_ENVELOPE_MAX_BYTES];
  uint8_t live_before[GABBABOY_BATTERY_EXTENT];
  uint8_t live_after[GABBABOY_BATTERY_EXTENT];
  uint8_t control_media[GABBABOY_BATTERY_EXTENT];
  uint8_t continued[GABBABOY_BATTERY_EXTENT];
  size_t selected_bytes = 0U;
  size_t candidate_bytes = 0U;
  size_t bounded_bytes = 0U;
  char oversized_path[PATH_MAX];
  int oversized_fd = -1;
  int oversized_exists = 0;
  save_envelope_header header;
  const uint8_t *payload = NULL;
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  lf_media_info before_info = {.struct_size = sizeof(before_info)};
  lf_media_info after_info = {.struct_size = sizeof(after_info)};
  lf_media_info control_info = {.struct_size = sizeof(control_info)};
  lf_media_info target_after = {.struct_size = sizeof(target_after)};
  lf_media_info control_after = {.struct_size = sizeof(control_after)};
  save_acknowledgment selected_ack = {0};
  save_acknowledgment host_ack = {0};
  uint32_t import_calls = 0U;
  int okay = 0;
  if (!save_expected_content_digest_for(route, content_digest) ||
      !save_read_validated_for(route, path, content_digest, selected,
                               &selected_bytes, &header, &payload) ||
      !route->media_matches(payload, route->media_extent, UINT8_C(1)) ||
      !save_sha256(selected, selected_bytes, selected_ack.envelope_digest)) {
    goto cleanup;
  }
  selected_ack.committed = 1;
  selected_ack.host_revision = 1U;
  selected_ack.guest_generation = header.guest_generation;
  host_ack = selected_ack;
  if (!save_open_for(route, &target, content_digest) ||
      !save_open_for(route, &control, content_digest) ||
      !save_capture_media_for(route, target, live_before, UINT8_C(0xFF),
                              &before_info) ||
      before_info.guest_generation != 0U ||
      !save_capture_media_for(route, control, control_media, UINT8_C(0xFF),
                              &control_info)) {
    goto cleanup;
  }

  for (size_t index = 0U;
       index < sizeof(mutations) / sizeof(mutations[0]); ++index) {
    if ((mutations[index].kind == 13 &&
         strcmp(route->media_id, LF_GABBABOY_CGB_MBC5_MEDIA_ID) == 0) ||
        (mutations[index].kind == 14 &&
         strcmp(route->media_id, LF_GABBABOY_EXPECTED_BATTERY_ID) == 0)) {
      continue;
    }
    candidate_bytes = selected_bytes;
    memcpy(candidate, selected, selected_bytes);
    switch (mutations[index].kind) {
      case 0:
        candidate[mutations[index].offset] ^= UINT8_C(0x01);
        break;
      case 1:
        save_encode_u32(candidate + mutations[index].offset,
                        (uint32_t)mutations[index].value);
        break;
      case 2:
        candidate_bytes = (size_t)SAVE_ENVELOPE_HEADER_BYTES - 1U;
        break;
      case 3:
        candidate_bytes = selected_bytes - 1U;
        break;
      case 4:
        candidate[selected_bytes] = 0U;
        candidate_bytes = selected_bytes + 1U;
        break;
      case 5:
        save_encode_u32(candidate + mutations[index].offset,
                        (uint32_t)mutations[index].value);
        break;
      case 6:
      case 12:
        save_encode_u64(candidate + mutations[index].offset,
                        mutations[index].value);
        break;
      case 7:
      case 8:
      case 9:
      case 10:
      case 11:
        candidate[mutations[index].offset] ^= UINT8_C(0x01);
        break;
      case 13:
      case 14: {
        const char *const foreign_identity =
            mutations[index].kind == 13
                ? LF_GABBABOY_CGB_MBC5_MEDIA_ID
                : LF_GABBABOY_EXPECTED_BATTERY_ID;
        memset(candidate + mutations[index].offset, 0, SAVE_MEDIA_CAPACITY);
        const int identity_length =
            snprintf((char *)(candidate + mutations[index].offset),
                     SAVE_MEDIA_CAPACITY, "%s", foreign_identity);
        if (identity_length < 0 ||
            (size_t)identity_length >= SAVE_MEDIA_CAPACITY) {
          goto cleanup;
        }
        break;
      }
      default:
        goto cleanup;
    }
    if (save_import_validated_for(route, target, candidate, candidate_bytes,
                                  content_digest, &import_calls, &host_ack,
                                  NULL) ||
        import_calls != 0U ||
        !save_capture_media_for(route, target, live_after, UINT8_C(0xFF),
                                &after_info) ||
        after_info.guest_generation != before_info.guest_generation ||
        memcmp(live_before, live_after, sizeof(live_before)) != 0 ||
        !save_check_selected_unchanged_for(
            route, path, selected, selected_bytes, &selected_ack, &host_ack)) {
      (void)fprintf(stderr,
                    "gabbaboy_source_save_refusals: mutation=%s was not refused before import\n",
                    mutations[index].name);
      goto cleanup;
    }
  }

  if (route->is_cgb != 0 && route->is_mbc5 == 0) {
    candidate_bytes = selected_bytes;
    memcpy(candidate, selected, selected_bytes);
    memset(candidate + 160U, 0, SAVE_MEDIA_CAPACITY);
    const int identity_length =
        snprintf((char *)(candidate + 160U), SAVE_MEDIA_CAPACITY, "%s",
                 LF_GABBABOY_CGB_MBC5_MEDIA_ID);
    if (identity_length < 0 ||
        (size_t)identity_length >= SAVE_MEDIA_CAPACITY ||
        save_import_validated_for(route, target, candidate, candidate_bytes,
                                  content_digest, &import_calls, &host_ack,
                                  NULL) ||
        import_calls != 0U ||
        !save_capture_media_for(route, target, live_after, UINT8_C(0xFF),
                                &after_info) ||
        after_info.guest_generation != before_info.guest_generation ||
        memcmp(live_before, live_after, sizeof(live_before)) != 0 ||
        !save_check_selected_unchanged_for(
            route, path, selected, selected_bytes, &selected_ack, &host_ack)) {
      (void)fprintf(stderr,
                    "gabbaboy_source_cgb_mbc1_save_refusals: repeated foreign identity refusal changed guest, record, or acknowledgment\n");
      goto cleanup;
    }
  }

  const int oversized_path_length =
      snprintf(oversized_path, sizeof(oversized_path), "%s.oversize", path);
  if (oversized_path_length < 0 ||
      (size_t)oversized_path_length >= sizeof(oversized_path)) {
    goto cleanup;
  }
  memset(candidate, 0, sizeof(candidate));
  oversized_fd = open(oversized_path, O_WRONLY | O_CREAT | O_EXCL, 0600);
  if (oversized_fd < 0) {
    goto cleanup;
  }
  oversized_exists = 1;
  if (!save_write_all(oversized_fd, candidate, sizeof(candidate))) {
    goto cleanup;
  }
  const int oversized_close_status = close(oversized_fd);
  oversized_fd = -1;
  if (oversized_close_status != 0 ||
      save_read_validated_for(route, oversized_path, content_digest,
                              bounded_record, &bounded_bytes, &header,
                              &payload) ||
      import_calls != 0U ||
      !save_capture_media_for(route, target, live_after, UINT8_C(0xFF),
                              &after_info) ||
      after_info.guest_generation != before_info.guest_generation ||
      memcmp(live_before, live_after, sizeof(live_before)) != 0 ||
      !save_check_selected_unchanged_for(
          route, path, selected, selected_bytes, &selected_ack, &host_ack)) {
    goto cleanup;
  }
  if (unlink(oversized_path) != 0) {
    goto cleanup;
  }
  oversized_exists = 0;

  if (lf_import_media(target, "wrong-media-identity", payload,
                      route->media_extent) != LF_UNSUPPORTED ||
      lf_import_media(target, route->media_id, payload,
                      route->media_extent - 1U) != LF_INVALID_ARGUMENT ||
      !save_capture_media_for(route, target, live_after, UINT8_C(0xFF),
                              &after_info) ||
      after_info.guest_generation != before_info.guest_generation ||
      memcmp(live_before, live_after, sizeof(live_before)) != 0 ||
      !save_check_selected_unchanged_for(
          route, path, selected, selected_bytes, &selected_ack, &host_ack) ||
      !save_advance_frame_for(route, target, 1U) ||
      !save_advance_frame_for(route, control, 1U) ||
      !save_capture_media_for(route, target, continued, UINT8_C(0),
                              &target_after) ||
      !save_capture_media_for(route, control, control_media, UINT8_C(0),
                              &control_after) ||
      target_after.guest_generation != control_after.guest_generation ||
      memcmp(continued, control_media, sizeof(continued)) != 0 ||
      !save_check_selected_unchanged_for(
          route, path, selected, selected_bytes, &selected_ack, &host_ack)) {
    goto cleanup;
  }
  okay = 1;

cleanup:
  if (oversized_fd >= 0) {
    (void)close(oversized_fd);
  }
  if (oversized_exists != 0) {
    (void)unlink(oversized_path);
  }
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  if (!okay) {
    return fail("malformed save envelope reached import or changed selected/live state");
  }
  if (failure_injection != NULL) {
    if (strcmp(failure_injection, "selected-record") != 0 ||
        (route->is_cgb == 0 || route->is_mbc5 != 0)) {
      return fail("unknown CGB MBC1 save refusal failure injection");
    }
    (void)fprintf(stderr,
                  "gabbaboy_cgb_mbc1_save_refusal_injection: kind=selected-record result=forced-failure\n");
    return EXIT_FAILURE;
  }
  if (route->is_cgb != 0 && route->is_mbc5 != 0) {
    (void)puts("gabbaboy_source_cgb_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass");
  } else if (route->is_cgb != 0) {
    (void)puts("gabbaboy_source_cgb_mbc1_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,foreign-dmg-mbc1,foreign-cgb-mbc5,extent=0,8191,8193 imports=zero previous=exact ack=exact repeated=preserved continuation=literal result=pass");
  } else if (route->is_mbc5 != 0) {
    (void)puts("gabbaboy_source_mbc5_save_envelope_refusals: mutations=magic,version,truncated,trailing,oversize,payload-digest,content,profile,configuration,media,extent imports=zero previous=exact result=pass");
  } else {
    (void)puts("gabbaboy_source_save_envelope_refusals: mutations=magic,version,truncated,trailing,size-overflow,payload-digest,content,profile,configuration,media,extent=0,8191,8193 imports=zero selected=exact native=identity,extent continuation=pass result=pass");
  }
  return EXIT_SUCCESS;
}

static int run_save_envelope_refusals(const char *path) {
  return run_save_envelope_refusals_for(&k_save_route_mbc1, path, NULL);
}

int main(int argc, char **argv) {
  if (argc == 2 && strcmp(argv[1], "--snapshot-capture") == 0) {
    return verify_snapshot_capture();
  }
  if (argc == 2 && strcmp(argv[1], "--snapshot-refusals") == 0) {
    return verify_snapshot_refusals();
  }
  if (argc == 3 && strcmp(argv[1], "--snapshot-oracle-negative") == 0) {
    static const char *const kinds[] = {"status", "progress", "input",
                                        "video", "audio", "media-tail",
                                        "generation"};
    for (size_t index = 0U; index < sizeof(kinds) / sizeof(kinds[0]); ++index) {
      if (strcmp(argv[2], kinds[index]) == 0) {
        snapshot_oracle_negative_kind = argv[2];
        return verify_snapshot_refusals();
      }
    }
  }
  if (argc == 3 && strcmp(argv[1], "--snapshot-refusals-fail") == 0 &&
      (strcmp(argv[2], "wrapper-refusal") == 0 ||
       strcmp(argv[2], "native-refusal") == 0)) {
    snapshot_refusals_fail_kind = argv[2];
    return verify_snapshot_refusals();
  }
  if (argc == 2 && strcmp(argv[1], "--snapshot-replay") == 0) {
    return verify_snapshot_replay();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-mbc5-preflight") == 0) {
    return verify_cgb_mbc5_preflight();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-mbc1-preflight") == 0) {
    return verify_cgb_mbc1_preflight();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-mbc1-media") == 0) {
    return verify_cgb_mbc1_media();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-mbc1-admission") == 0) {
    return verify_cgb_mbc1_admission();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-mbc1-refusals") == 0) {
    return verify_cgb_mbc1_refusals();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-mbc5-media") == 0) {
    return verify_cgb_mbc5_media();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-mbc5-admission") == 0) {
    return verify_cgb_mbc5_admission(NULL);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-mbc5-admission-fail") == 0) {
    return verify_cgb_mbc5_admission(argv[2]);
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-mbc5-refusals") == 0) {
    return verify_cgb_mbc5_refusals(NULL);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-mbc5-refusals-fail") == 0) {
    return verify_cgb_mbc5_refusals(argv[2]);
  }
  if (argc == 3 &&
      strcmp(argv[1], "--emit-cgb-mbc5-battery-fixture") == 0) {
    return emit_cgb_mbc5_battery_fixture(argv[2]);
  }
  if (argc == 3 &&
      strcmp(argv[1], "--emit-cgb-mbc1-battery-fixture") == 0) {
    return emit_cgb_mbc1_battery_fixture(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-mbc1-save-writer") == 0) {
    return run_save_writer_for(&k_save_route_cgb_mbc1, argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-mbc1-save-restorer") == 0) {
    return run_save_restorer_for(&k_save_route_cgb_mbc1, argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-mbc1-save-failed-writer") == 0) {
    return run_save_failed_writer_for(&k_save_route_cgb_mbc1, argv[2]);
  }
  if (argc == 3 &&
      strcmp(argv[1], "--cgb-mbc1-save-envelope-refusals") == 0) {
    return run_save_envelope_refusals_for(&k_save_route_cgb_mbc1, argv[2],
                                          NULL);
  }
  if (argc == 3 &&
      strcmp(argv[1], "--cgb-mbc1-save-envelope-refusals-fail") == 0) {
    return run_save_envelope_refusals_for(&k_save_route_cgb_mbc1, argv[2],
                                          "selected-record");
  }
  if (argc == 3 &&
      strcmp(argv[1], "--cgb-mbc1-save-oracle-negative") == 0) {
    return run_wrong_cgb_mbc1_save_oracle(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-mbc5-save-writer") == 0) {
    return run_save_writer_for(&k_save_route_cgb_mbc5, argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-mbc5-save-restorer") == 0) {
    return run_save_restorer_for(&k_save_route_cgb_mbc5, argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-mbc5-save-failed-writer") == 0) {
    return run_save_failed_writer_for(&k_save_route_cgb_mbc5, argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-mbc5-save-envelope-refusals") == 0) {
    return run_save_envelope_refusals_for(&k_save_route_cgb_mbc5, argv[2],
                                          NULL);
  }
  if (argc == 3 &&
      strcmp(argv[1], "--cgb-mbc5-save-oracle-negative") == 0) {
    return run_wrong_cgb_mbc5_save_oracle(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--mbc5-save-failed-writer") == 0) {
    return run_save_failed_writer_for(&k_save_route_mbc5, argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--mbc5-save-envelope-refusals") == 0) {
    return run_save_envelope_refusals_for(&k_save_route_mbc5, argv[2], NULL);
  }
  if (argc == 3 && strcmp(argv[1], "--mbc5-save-writer") == 0) {
    return run_save_writer_for(&k_save_route_mbc5, argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--mbc5-save-restorer") == 0) {
    return run_save_restorer_for(&k_save_route_mbc5, argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--mbc5-save-oracle-negative") == 0) {
    return run_wrong_mbc5_save_oracle(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--emit-mbc5-battery-fixture") == 0) {
    return emit_mbc5_battery_fixture(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--save-writer") == 0) {
    return run_save_writer(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--save-restorer") == 0) {
    return run_save_restorer(argv[2]);
  }
  if (argc == 4 && strcmp(argv[1], "--snapshot-save-producer") == 0) {
    return run_snapshot_save_producer(argv[2], argv[3]);
  }
  if (argc == 4 && strcmp(argv[1], "--snapshot-save-restorer") == 0) {
    return run_snapshot_save_restorer(argv[2], argv[3], NULL);
  }
  if (argc == 5 &&
      strcmp(argv[1], "--snapshot-save-oracle-negative") == 0) {
    return run_snapshot_save_restorer(argv[3], argv[4], argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--save-failed-writer") == 0) {
    return run_save_failed_writer(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--save-envelope-refusals") == 0) {
    return run_save_envelope_refusals(argv[2]);
  }
  if (argc == 2 && strcmp(argv[1], "--battery-media") == 0) {
    return verify_battery_media();
  }
  if (argc == 2 && strcmp(argv[1], "--mbc5-profile") == 0) {
    return verify_mbc5_profile();
  }
  if (argc == 2 && strcmp(argv[1], "--mbc5-media") == 0) {
    return verify_mbc5_media();
  }
  if (argc == 2 && strcmp(argv[1], "--mbc5-admission") == 0) {
    return verify_mbc5_admission();
  }
  if (argc == 2 && strcmp(argv[1], "--mbc5-refusals") == 0) {
    return verify_mbc5_refusals();
  }
  if (argc == 2 && strcmp(argv[1], "--battery-media-refusals") == 0) {
    return verify_battery_media_refusals(NULL);
  }
  if (argc == 3 &&
      strcmp(argv[1], "--battery-media-refusals-fail") == 0) {
    return verify_battery_media_refusals(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--battery-oracle-negative") == 0) {
    return run_wrong_battery_oracle(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--emit-battery-fixture") == 0) {
    return emit_battery_fixture(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--emit-mbc5-fixture") == 0) {
    return emit_mbc5_fixture(argv[2]);
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-session") == 0) {
    return verify_cgb_session();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-stop-compat") == 0) {
    return verify_cgb_stop_compat();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-refusals") == 0) {
    return verify_cgb_refusals();
  }
  if (argc == 2 && strcmp(argv[1], "--cgb-boundaries") == 0) {
    return verify_cgb_boundaries();
  }
  if (argc == 2 && strcmp(argv[1], "--input-stop") == 0) {
    return verify_input_and_stop();
  }
  if (argc == 2 && strcmp(argv[1], "--refusals") == 0) {
    return verify_refusals();
  }
  if (argc == 2 && strcmp(argv[1], "--boundaries") == 0) {
    return verify_boundaries();
  }
  if (argc == 3 && strcmp(argv[1], "--oracle-negative") == 0) {
    return run_wrong_oracle(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--cgb-oracle-negative") == 0) {
    return run_wrong_cgb_oracle(argv[2]);
  }
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t rom_size = lf_build_gabbaboy_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom)) {
    return fail("fixture construction failed");
  }
  if (lf_get_profile("gabbaboy-dmg-v1", NULL, &profile) != LF_OK ||
      !profile_matches(&profile) ||
      !capabilities_match("gabbaboy-dmg-v1", NULL, 1)) {
    return fail("public profile or capability declaration differed from the measured route");
  }
  const char *const build_id = profile.build_id;
  profile.struct_size = sizeof(profile);
  if (lf_get_profile("gabbaboy-dmg-v1", "unknown-configuration", &profile) !=
          LF_UNSUPPORTED ||
      profile.profile_id != NULL) {
    return fail("unsupported profile configuration was not refused");
  }
  profile.struct_size = sizeof(profile);
  if (lf_get_profile("gabbaboy-cgb-v1", NULL, &profile) != LF_OK ||
      !cgb_profile_matches(&profile) ||
      !capabilities_match("gabbaboy-cgb-v1", NULL, 1)) {
    return fail("CGB profile selection or capability declaration differed");
  }
  if (lf_create("gabbaboy-dmg-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    return fail("could not create the selected public DMG profile");
  }
  lf_load_request load_request = {
      .struct_size = sizeof(load_request),
      .content_data = rom,
      .content_size_bytes = rom_size,
      .configuration_id = NULL,
  };
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  if (lf_load(instance, &load_request, &load_result) != LF_OK ||
      load_result.loaded != 1U || load_result.content_size_bytes != rom_size ||
      load_result.effective_configuration_id == NULL ||
      strcmp(load_result.effective_configuration_id,
             "gabbaboy-dmg-default") != 0) {
    (void)lf_destroy(&instance);
    return fail("generated ROM did not load with the declared configuration");
  }
  const lf_input input = {
      .struct_size = sizeof(input),
      .buttons = 0U,
  };
  if (lf_set_input(instance, &input) != LF_OK) {
    (void)lf_destroy(&instance);
    return fail("public logical input was rejected");
  }
  if (!advance_and_check(instance, 1U,
                         LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES)) {
    (void)lf_destroy(&instance);
    return fail("first public frame, pixels, stereo PCM or bounded spans differed");
  }
  if (!advance_and_check(instance, 2U,
                         LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES)) {
    (void)lf_destroy(&instance);
    return fail("steady public frame, pixels, stereo PCM or progress differed");
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail("public instance was not destroyed");
  }
  (void)printf(
      "gabbaboy_source_session: source=%s profile=gabbaboy-dmg-v1 "
      "configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass\n",
      LIBFUTURO_GABBABOY_SOURCE_REVISION);
  (void)printf("gabbaboy_build_id: %s\n", build_id);
  return EXIT_SUCCESS;
}
