#include <libfuturo/libfuturo.h>

#include "gabbaboy_fixture.h"
#include "gabbaboy_oracle.h"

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
         profile->api_revision == 1U && profile->behavior_revision == 1U &&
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

static int capabilities_match(void) {
  static const lf_capability supported[] = {
      LF_CAP_LOGICAL_INPUT,
      LF_CAP_BOUNDED_EXECUTION,
      LF_CAP_SOFTWARE_VIDEO,
      LF_CAP_AUDIO,
  };
  static const lf_capability unsupported[] = {
      LF_CAP_IN_MEMORY_MEDIA_COPY,
      LF_CAP_SNAPSHOT,
      LF_CAP_HARDWARE_VIDEO,
      LF_CAP_CONCURRENT_USE,
  };
  uint32_t value = 0U;
  for (size_t index = 0U; index < sizeof(supported) / sizeof(supported[0]);
       ++index) {
    value = 0U;
    if (lf_get_capability("gabbaboy-dmg-v1", NULL, supported[index], &value) !=
            LF_OK ||
        value != 1U) {
      return 0;
    }
  }
  for (size_t index = 0U;
       index < sizeof(unsupported) / sizeof(unsupported[0]); ++index) {
    value = 1U;
    if (lf_get_capability("gabbaboy-dmg-v1", NULL, unsupported[index],
                          &value) != LF_UNSUPPORTED ||
        value != 0U) {
      return 0;
    }
  }
  value = 1U;
  return lf_get_capability("gabbaboy-dmg-v1", "unknown-configuration",
                           LF_CAP_AUDIO, &value) == LF_UNSUPPORTED &&
         value == 0U;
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
  return 1;
}

int main(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t rom_size = lf_build_gabbaboy_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom)) {
    return fail("fixture construction failed");
  }
  if (lf_get_profile("gabbaboy-dmg-v1", NULL, &profile) != LF_OK ||
      !profile_matches(&profile) || !capabilities_match()) {
    return fail("public profile or capability declaration differed from the measured route");
  }
  profile.struct_size = sizeof(profile);
  if (lf_get_profile("gabbaboy-dmg-v1", "unknown-configuration", &profile) !=
          LF_UNSUPPORTED ||
      profile.profile_id != NULL ||
      lf_get_profile("gabbaboy-cgb-v1", NULL, &profile) != LF_INVALID_ARGUMENT) {
    return fail("unsupported profile configuration was not refused");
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
  return EXIT_SUCCESS;
}
