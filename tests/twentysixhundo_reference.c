#include <libfuturo/libfuturo.h>

#include "fixtures/twentysixhundo/fixture.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define TWENTYSIXHUNDO_VIDEO_WIDTH 160U
#define TWENTYSIXHUNDO_VIDEO_HEIGHT 192U
#define TWENTYSIXHUNDO_VIDEO_ROW_BYTES \
  ((size_t)TWENTYSIXHUNDO_VIDEO_WIDTH * 3U)
#define TWENTYSIXHUNDO_VIDEO_STRIDE \
  (TWENTYSIXHUNDO_VIDEO_ROW_BYTES + 7U)
#define TWENTYSIXHUNDO_VIDEO_EXTENT \
  ((size_t)(TWENTYSIXHUNDO_VIDEO_HEIGHT - 1U) * \
       (size_t)TWENTYSIXHUNDO_VIDEO_STRIDE + \
   TWENTYSIXHUNDO_VIDEO_ROW_BYTES)
#define TWENTYSIXHUNDO_VIDEO_STORAGE \
  ((size_t)TWENTYSIXHUNDO_VIDEO_STRIDE * \
   (size_t)TWENTYSIXHUNDO_VIDEO_HEIGHT + 9U)
#define TWENTYSIXHUNDO_AUDIO_CAPACITY 802U
#define TWENTYSIXHUNDO_AUDIO_STORAGE 810U
#define TWENTYSIXHUNDO_OUTPUT_SENTINEL UINT8_C(0xA5)
#define TWENTYSIXHUNDO_AUDIO_SENTINEL INT16_C(0x5A5A)

static const char k_profile_id[] = "twentysixhundo-ntsc-v1";
static const char k_configuration_id[] = "twentysixhundo-ntsc-f8-v1";
static const char k_build_id[] =
    "twentysixhundo-e7e0a34e666864ff7b904fda1752562ba1dacd98";

static int fail(const char *message) {
  (void)fprintf(stderr, "twentysixhundo_reference: %s\n", message);
  return EXIT_FAILURE;
}

static int profile_matches(const lf_profile *profile) {
  return profile != NULL && profile->profile_id != NULL &&
         strcmp(profile->profile_id, k_profile_id) == 0 &&
         profile->core_id != NULL &&
         strcmp(profile->core_id, "twentysixhundo") == 0 &&
         profile->build_id != NULL && strcmp(profile->build_id, k_build_id) == 0 &&
         profile->api_revision == 1U && profile->behavior_revision == 1U &&
         profile->input_mask == UINT32_C(0x000000F1) &&
         profile->max_work_units == 1U &&
         profile->time_unit == LF_TIME_FRAME &&
         profile->max_overshoot_units == 0U &&
         profile->video_format == LF_VIDEO_RGB24 &&
         profile->video_width == TWENTYSIXHUNDO_VIDEO_WIDTH &&
         profile->video_height == TWENTYSIXHUNDO_VIDEO_HEIGHT &&
         profile->video_bytes_per_pixel == 3U &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U &&
         profile->audio_channels == 1U &&
         profile->max_audio_samples_per_call ==
             TWENTYSIXHUNDO_AUDIO_CAPACITY &&
         profile->max_content_bytes == LF_TWENTYSIXHUNDO_FIXTURE_BYTES &&
         profile->frame_rate_numerator == 3579545U &&
         profile->frame_rate_denominator ==
             LF_TWENTYSIXHUNDO_FIXTURE_FRAME_COLOR_CLOCKS &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id, k_configuration_id) == 0;
}

static int output_canaries_are_intact(const uint8_t *video,
                                      const int16_t *audio,
                                      size_t audio_samples) {
  if (video == NULL || audio == NULL ||
      audio_samples > TWENTYSIXHUNDO_AUDIO_CAPACITY) {
    return 0;
  }
  for (size_t row = 0U; row < TWENTYSIXHUNDO_VIDEO_HEIGHT; ++row) {
    const size_t padding_start =
        row * (size_t)TWENTYSIXHUNDO_VIDEO_STRIDE +
        TWENTYSIXHUNDO_VIDEO_ROW_BYTES;
    const size_t padding_end =
        (row + 1U) * (size_t)TWENTYSIXHUNDO_VIDEO_STRIDE;
    for (size_t index = padding_start; index < padding_end; ++index) {
      if (video[index] != TWENTYSIXHUNDO_OUTPUT_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t index = audio_samples;
       index < TWENTYSIXHUNDO_AUDIO_STORAGE; ++index) {
    if (audio[index] != TWENTYSIXHUNDO_AUDIO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = TWENTYSIXHUNDO_VIDEO_EXTENT;
       index < TWENTYSIXHUNDO_VIDEO_STORAGE; ++index) {
    if (video[index] != TWENTYSIXHUNDO_OUTPUT_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int advance_frame(lf_instance *instance, uint32_t buttons,
                         uint64_t expected_cumulative,
                         uint8_t video[TWENTYSIXHUNDO_VIDEO_STORAGE],
                         int16_t audio[TWENTYSIXHUNDO_AUDIO_STORAGE],
                         lf_run_result *result) {
  const lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = TWENTYSIXHUNDO_VIDEO_STORAGE,
      .video_stride_bytes = TWENTYSIXHUNDO_VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = TWENTYSIXHUNDO_AUDIO_CAPACITY,
  };
  if (lf_set_input(instance, &input) != LF_OK) {
    return 0;
  }
  memset(video, TWENTYSIXHUNDO_OUTPUT_SENTINEL,
         TWENTYSIXHUNDO_VIDEO_STORAGE);
  for (size_t index = 0U; index < TWENTYSIXHUNDO_AUDIO_STORAGE; ++index) {
    audio[index] = TWENTYSIXHUNDO_AUDIO_SENTINEL;
  }
  *result = (lf_run_result){.struct_size = sizeof(*result)};
  if (lf_advance(instance, &request, result) != LF_OK ||
      result->requested_units != 1U || result->actual_units != 1U ||
      result->cumulative_units != expected_cumulative ||
      result->sampled_buttons != buttons || result->video_valid != 1U ||
      result->audio_valid != 1U || result->video_stride_bytes !=
                                        TWENTYSIXHUNDO_VIDEO_STRIDE ||
      result->video_extent_bytes != TWENTYSIXHUNDO_VIDEO_EXTENT ||
      result->video_width != TWENTYSIXHUNDO_VIDEO_WIDTH ||
      result->video_height != TWENTYSIXHUNDO_VIDEO_HEIGHT ||
      result->audio_channels != 1U ||
      (result->audio_produced_samples != 801U &&
       result->audio_produced_samples != 802U) ||
      result->stop_reason != LF_STOP_BUDGET_REACHED ||
      !output_canaries_are_intact(video, audio,
                                  result->audio_produced_samples)) {
    return 0;
  }
  return 1;
}

static int rgb_is_solid(const uint8_t *video, const uint8_t rgb[3]) {
  for (size_t row = 0U; row < TWENTYSIXHUNDO_VIDEO_HEIGHT; ++row) {
    const uint8_t *line =
        video + row * (size_t)TWENTYSIXHUNDO_VIDEO_STRIDE;
    for (size_t column = 0U; column < TWENTYSIXHUNDO_VIDEO_WIDTH; ++column) {
      if (memcmp(line + column * 3U, rgb, 3U) != 0) {
        return 0;
      }
    }
  }
  return 1;
}

static int audio_has_signal(const int16_t *audio, size_t count) {
  for (size_t index = 0U; index < count; ++index) {
    if (audio[index] != 0) {
      return 1;
    }
  }
  return 0;
}

static int profile_and_refusal_checks(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_profile rejected_profile = {.struct_size = sizeof(rejected_profile)};
  lf_instance *instance = NULL;
  uint32_t supported = 0U;
  uint8_t image[LF_TWENTYSIXHUNDO_FIXTURE_BYTES];
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  const size_t image_size =
      lf_build_twentysixhundo_fixture(image, sizeof(image));
  if (image_size != sizeof(image)) {
    return 0;
  }
  if (lf_get_profile(k_profile_id, NULL, &profile) != LF_OK ||
      !profile_matches(&profile)) {
    return 0;
  }
  if (lf_get_profile(k_profile_id, "twentysixhundo-ntsc-f4-v1",
                     &rejected_profile) != LF_UNSUPPORTED ||
      rejected_profile.profile_id != NULL || rejected_profile.core_id != NULL ||
      rejected_profile.build_id != NULL) {
    return 0;
  }
  for (int capability = LF_CAP_LOGICAL_INPUT;
       capability <= LF_CAP_AUDIO; ++capability) {
    if (lf_get_capability(k_profile_id, k_configuration_id,
                          (lf_capability)capability, &supported) != LF_OK ||
        supported != 1U) {
      return 0;
    }
  }
  if (lf_get_capability(k_profile_id, k_configuration_id, LF_CAP_SNAPSHOT,
                        &supported) != LF_OK ||
      supported != 0U ||
      lf_create(k_profile_id, NULL, &instance) != LF_OK || instance == NULL) {
    (void)lf_destroy(&instance);
    return 0;
  }
  {
    const lf_load_request wrong_configuration = {
        .struct_size = sizeof(wrong_configuration),
        .content_data = image,
        .content_size_bytes = sizeof(image),
        .configuration_id = "twentysixhundo-ntsc-f4-v1",
    };
    if (lf_load(instance, &wrong_configuration, &load_result) != LF_UNSUPPORTED) {
      (void)lf_destroy(&instance);
      return 0;
    }
  }
  {
    const lf_load_request wrong_size = {
        .struct_size = sizeof(wrong_size),
        .content_data = image,
        .content_size_bytes = 4096U,
        .configuration_id = k_configuration_id,
    };
    if (lf_load(instance, &wrong_size, &load_result) != LF_INVALID_ARGUMENT) {
      (void)lf_destroy(&instance);
      return 0;
    }
  }
  {
    const lf_load_request load = {
        .struct_size = sizeof(load),
        .content_data = image,
        .content_size_bytes = sizeof(image),
        .configuration_id = k_configuration_id,
    };
    if (lf_load(instance, &load, &load_result) != LF_OK ||
        load_result.loaded != 1U ||
        load_result.content_size_bytes != sizeof(image) ||
        load_result.effective_configuration_id == NULL ||
        strcmp(load_result.effective_configuration_id,
               k_configuration_id) != 0) {
      (void)lf_destroy(&instance);
      return 0;
    }
  }
  {
    const lf_run_request zero_work = {
        .struct_size = sizeof(zero_work),
        .work_units = 0U,
    };
    lf_run_result result = {.struct_size = sizeof(result)};
    if (lf_advance(instance, &zero_work, &result) != LF_OK ||
        result.actual_units != 0U || result.video_valid != 0U ||
        result.audio_valid != 0U || result.cumulative_units != 0U) {
      (void)lf_destroy(&instance);
      return 0;
    }
  }
  {
    const lf_run_request over_budget = {
        .struct_size = sizeof(over_budget),
        .work_units = 2U,
    };
    lf_run_result result = {.struct_size = sizeof(result)};
    if (lf_advance(instance, &over_budget, &result) != LF_LIMIT_EXCEEDED ||
        result.actual_units != 0U || result.cumulative_units != 0U) {
      (void)lf_destroy(&instance);
      return 0;
    }
  }
  return lf_destroy(&instance) == LF_OK && instance == NULL;
}

static int input_av_journey(void) {
  uint8_t image[LF_TWENTYSIXHUNDO_FIXTURE_BYTES];
  uint8_t neutral_video[TWENTYSIXHUNDO_VIDEO_STORAGE];
  uint8_t input_video[TWENTYSIXHUNDO_VIDEO_STORAGE];
  int16_t neutral_audio[TWENTYSIXHUNDO_AUDIO_STORAGE];
  int16_t input_audio[TWENTYSIXHUNDO_AUDIO_STORAGE];
  lf_run_result neutral_result = {.struct_size = sizeof(neutral_result)};
  lf_run_result input_result = {.struct_size = sizeof(input_result)};
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_instance *instance = NULL;
  const size_t image_size =
      lf_build_twentysixhundo_fixture(image, sizeof(image));
  const uint8_t neutral_rgb[3] = {231U, 151U, 255U};
  const uint8_t right_rgb[3] = {131U, 209U, 255U};
  const uint32_t right = UINT32_C(0x00000080);
  const uint32_t fire = UINT32_C(0x00000001);
  if (image_size != sizeof(image) ||
      lf_create(k_profile_id, NULL, &instance) != LF_OK || instance == NULL) {
    (void)lf_destroy(&instance);
    return 0;
  }
  {
    const lf_load_request load = {
        .struct_size = sizeof(load),
        .content_data = image,
        .content_size_bytes = image_size,
        .configuration_id = k_configuration_id,
    };
    if (lf_load(instance, &load, &load_result) != LF_OK) {
      (void)lf_destroy(&instance);
      return 0;
    }
  }
  if (!advance_frame(instance, 0U, 1U, neutral_video, neutral_audio,
                     &neutral_result) ||
      !rgb_is_solid(neutral_video, neutral_rgb)) {
    (void)lf_destroy(&instance);
    return 0;
  }
  {
    const lf_input invalid_input = {
        .struct_size = sizeof(invalid_input),
        .buttons = UINT32_C(0x00000100),
    };
    if (lf_set_input(instance, &invalid_input) != LF_INVALID_ARGUMENT) {
      (void)lf_destroy(&instance);
      return 0;
    }
  }
  if (!advance_frame(instance, right, 2U, input_video, input_audio,
                     &input_result) ||
      !rgb_is_solid(input_video, right_rgb) ||
      memcmp(neutral_video, input_video, TWENTYSIXHUNDO_VIDEO_EXTENT) == 0 ||
      audio_has_signal(input_audio, input_result.audio_produced_samples)) {
    (void)lf_destroy(&instance);
    return 0;
  }
  if (!advance_frame(instance, fire, 3U, input_video, input_audio,
                     &input_result) ||
      !rgb_is_solid(input_video, neutral_rgb) ||
      !audio_has_signal(input_audio, input_result.audio_produced_samples)) {
    (void)lf_destroy(&instance);
    return 0;
  }
  (void)printf(
      "twentysixhundo_reference: profile=%s config=%s board=f8-8k "
      "frame_color_clocks=%u cadence=%u/%u video=160x192 "
      "neutral_rgb=%u,%u,%u right_rgb=%u,%u,%u fire_audio_samples=%zu "
      "input_mask=0x%08x result=pass\n",
      k_profile_id, k_configuration_id,
      LF_TWENTYSIXHUNDO_FIXTURE_FRAME_COLOR_CLOCKS,
      3579545U, LF_TWENTYSIXHUNDO_FIXTURE_FRAME_COLOR_CLOCKS,
      neutral_rgb[0], neutral_rgb[1], neutral_rgb[2], right_rgb[0],
      right_rgb[1], right_rgb[2], input_result.audio_produced_samples,
      UINT32_C(0x000000F1));
  return lf_destroy(&instance) == LF_OK && instance == NULL;
}

static int emit_fixture(const char *path) {
  uint8_t image[LF_TWENTYSIXHUNDO_FIXTURE_BYTES];
  FILE *file = NULL;
  const size_t image_size =
      lf_build_twentysixhundo_fixture(image, sizeof(image));
  int okay = 0;
  if (path == NULL || path[0] == '\0' || image_size != sizeof(image)) {
    return fail("fixture output path or generated image is invalid");
  }
  file = fopen(path, "wb");
  if (file == NULL) {
    return fail("cannot create fixture output");
  }
  okay = fwrite(image, 1U, sizeof(image), file) == sizeof(image);
  if (fclose(file) != 0) {
    okay = 0;
  }
  if (!okay) {
    (void)remove(path);
    return fail("fixture output was not written completely");
  }
  (void)printf("twentysixhundo_reference: fixture_bytes=%zu output=%s result=pass\n",
                sizeof(image), path);
  return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
  if (argc == 3 && strcmp(argv[1], "--emit-fixture") == 0) {
    return emit_fixture(argv[2]);
  }
  if (argc != 1) {
    return fail("usage: twentysixhundo_reference [--emit-fixture PATH]");
  }
  if (!profile_and_refusal_checks()) {
    return fail("profile, configuration, or limit control failed");
  }
  if (!input_av_journey()) {
    return fail("guest input, fixed frame, video, or audio proof failed");
  }
  return EXIT_SUCCESS;
}
