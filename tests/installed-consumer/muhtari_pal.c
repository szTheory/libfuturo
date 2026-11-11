#include <libfuturo/libfuturo.h>

#include "muhtari_fixture.h"
#include "muhtari_pal_oracle.h"

#include <stdio.h>
#include <string.h>

#define VIDEO_PADDING 3U
#define VIDEO_STRIDE \
  ((size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH + (size_t)VIDEO_PADDING)
#define VIDEO_BUFFER_BYTES \
  (VIDEO_STRIDE * (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT + 7U)
#define OUTPUT_SENTINEL UINT8_C(0xA5)
#define AUDIO_SENTINEL INT16_C(0x5A5A)

static const char k_pal_profile[] = "muhtari-pal-v1";
static const char k_pal_configuration[] = "muhtari-pal-joystick-default";
static const char k_ntsc_profile[] = "muhtari-ntsc-v2";
static const char k_ntsc_configuration[] = "muhtari-ntsc-joystick-default";

static int fail(const char *message) {
  (void)fprintf(stderr, "muhtari_api8_pal_profile: %s failed\n", message);
  return 1;
}

static int profile_matches(const lf_profile *profile,
                           const char *configuration_id) {
  return profile != NULL && profile->profile_id != NULL &&
         strcmp(profile->profile_id, k_pal_profile) == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "muhtari") == 0 &&
         profile->build_id != NULL &&
         strcmp(profile->build_id,
                "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a") == 0 &&
         profile->api_revision == 8U && profile->input_mask ==
                                            LF_MUHTARI_PAL_ORACLE_INPUT_MASK &&
         profile->video_format == LF_VIDEO_INDEX8 &&
         profile->video_width == LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH &&
         profile->video_height == LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT &&
         profile->video_bytes_per_pixel == 1U &&
         profile->frame_rate_numerator == 3546894U &&
         profile->frame_rate_denominator == 71051U &&
         profile->audio_encoding == LF_AUDIO_S16_NATIVE &&
         profile->audio_layout == LF_AUDIO_INTERLEAVED &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U && profile->audio_channels == 1U &&
         profile->max_audio_samples_per_call ==
             LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id, configuration_id) == 0;
}

static int has_pal_profile(const char *configuration_id) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  const lf_status status =
      lf_get_profile(k_pal_profile, configuration_id, &profile);
  if (status != LF_OK) {
    (void)fprintf(stderr,
                  "muhtari_api8_pal_profile: PAL profile lookup status=%d\n",
                  (int)status);
    return 0;
  }
  return profile_matches(&profile, k_pal_configuration);
}

static int load_pal_fixture(lf_instance **instance, uint8_t *fixture) {
  const size_t fixture_bytes = (size_t)LF_MUHTARI_FIXTURE_TOTAL_BYTES;
  lf_load_request request = {.struct_size = sizeof(request)};
  lf_load_result result = {.struct_size = sizeof(result)};
  if (instance == NULL || fixture == NULL ||
      lf_build_muhtari_fixture(fixture, fixture_bytes) != fixture_bytes ||
      lf_create(k_pal_profile, NULL, instance) != LF_OK || *instance == NULL) {
    return 0;
  }
  request.content_data = fixture;
  request.content_size_bytes = fixture_bytes;
  if (lf_load(*instance, &request, &result) != LF_OK || result.loaded != 1U ||
      result.content_size_bytes != fixture_bytes ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id, k_pal_configuration) != 0) {
    lf_destroy(instance);
    return 0;
  }
  return 1;
}

static int video_matches_literal(const uint8_t *video) {
  if (video == NULL) {
    return 0;
  }
  for (size_t row = 0U; row < (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT;
       ++row) {
    for (size_t column = 0U;
         column < (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH; ++column) {
      if (video[row * VIDEO_STRIDE + column] !=
          LF_MUHTARI_PAL_ORACLE_BACKGROUND) {
        (void)fprintf(stderr,
                      "muhtari_api8_pal_profile: pixel row=%zu column=%zu "
                      "expected=0x%02x actual=0x%02x\n",
                      row, column,
                      (unsigned int)LF_MUHTARI_PAL_ORACLE_BACKGROUND,
                      (unsigned int)video[row * VIDEO_STRIDE + column]);
        return 0;
      }
    }
  }
  return 1;
}

static int video_guards_are_untouched(const uint8_t *video) {
  const size_t required_extent =
      VIDEO_STRIDE * ((size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT - 1U) +
      (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH;
  for (size_t row = 0U; row < (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT;
       ++row) {
    for (size_t padding = 0U; padding < (size_t)VIDEO_PADDING; ++padding) {
      if (video[row * VIDEO_STRIDE +
                (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH + padding] !=
          OUTPUT_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t at = VIDEO_STRIDE *
                      (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT;
       at < VIDEO_BUFFER_BYTES; ++at) {
    if (video[at] != OUTPUT_SENTINEL) {
      return 0;
    }
  }
  return required_extent <= VIDEO_BUFFER_BYTES;
}

static int audio_tail_is_untouched(const int16_t *audio, size_t produced) {
  for (size_t at = produced;
       at < (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY; ++at) {
    if (audio[at] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int advance_and_check(lf_instance *instance, size_t frame_index,
                             uint32_t buttons) {
  uint8_t video[VIDEO_BUFFER_BYTES];
  int16_t audio[LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY];
  lf_run_request request = {.struct_size = sizeof(request)};
  lf_run_result result = {.struct_size = sizeof(result)};
  const size_t expected_video_extent =
      VIDEO_STRIDE * ((size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT - 1U) +
      (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH;
  const size_t expected_audio_samples =
      lf_muhtari_pal_oracle_sample_counts[frame_index];

  memset(video, OUTPUT_SENTINEL, sizeof(video));
  for (size_t at = 0U; at < (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY;
       ++at) {
    audio[at] = AUDIO_SENTINEL;
  }
  request.work_units = 1U;
  request.video_data = video;
  request.video_capacity_bytes = sizeof(video);
  request.video_stride_bytes = VIDEO_STRIDE;
  request.audio_data = audio;
  request.audio_capacity_samples =
      (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY;
  if (lf_advance(instance, &request, &result) != LF_OK ||
      result.actual_units != 1U || result.overshoot_units != 0U ||
      result.cumulative_units != (uint64_t)frame_index + 1U ||
      result.sampled_buttons != buttons || result.stop_reason !=
                                                LF_STOP_BUDGET_REACHED ||
      result.video_valid != 1U || result.audio_valid != 1U ||
      result.video_format != LF_VIDEO_INDEX8 ||
      result.video_width != LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH ||
      result.video_height != LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT ||
      result.video_stride_bytes != VIDEO_STRIDE ||
      result.video_extent_bytes != expected_video_extent ||
      result.audio_encoding != LF_AUDIO_S16_NATIVE ||
      result.audio_rate_numerator != 48000U ||
      result.audio_rate_denominator != 1U || result.audio_channels != 1U ||
      result.audio_produced_samples != expected_audio_samples) {
    (void)fprintf(stderr,
                  "muhtari_api8_pal_profile: frame=%zu result metadata or "
                  "extent mismatch samples=%zu expected=%zu\n",
                  frame_index, result.audio_produced_samples,
                  expected_audio_samples);
    return 0;
  }
  if (!video_matches_literal(video) || !video_guards_are_untouched(video) ||
      !lf_muhtari_pal_oracle_pcm_matches(frame_index, audio,
                                         expected_audio_samples) ||
      !audio_tail_is_untouched(audio, expected_audio_samples)) {
    (void)fprintf(stderr,
                  "muhtari_api8_pal_profile: frame=%zu video/PCM oracle or "
                  "output guard mismatch\n",
                  frame_index);
    return 0;
  }
  return 1;
}

static int run_fresh_fixture_session(void) {
  uint8_t fixture[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  lf_instance *instance = NULL;
  if (!load_pal_fixture(&instance, fixture)) {
    return 0;
  }
  for (size_t frame = 0U; frame < LF_MUHTARI_PAL_ORACLE_FRAME_COUNT; ++frame) {
    if (!advance_and_check(instance, frame, 0U)) {
      lf_destroy(&instance);
      return 0;
    }
  }
  return lf_destroy(&instance) == LF_OK && instance == NULL;
}

static int input_is_sampled_through_public_api(void) {
  uint8_t fixture[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t video[VIDEO_BUFFER_BYTES];
  int16_t audio[LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY];
  lf_instance *instance = NULL;
  lf_input input = {.struct_size = sizeof(input)};
  lf_run_request request = {.struct_size = sizeof(request)};
  lf_run_result result = {.struct_size = sizeof(result)};
  if (!load_pal_fixture(&instance, fixture)) {
    return 0;
  }
  input.buttons = LF_MUHTARI_PAL_ORACLE_TEST_BUTTON;
  if (lf_set_input(instance, &input) != LF_OK) {
    lf_destroy(&instance);
    return 0;
  }
  request.work_units = 1U;
  request.video_data = video;
  request.video_capacity_bytes = sizeof(video);
  request.video_stride_bytes = VIDEO_STRIDE;
  request.audio_data = audio;
  request.audio_capacity_samples =
      (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY;
  if (lf_advance(instance, &request, &result) != LF_OK ||
      result.sampled_buttons != LF_MUHTARI_PAL_ORACLE_TEST_BUTTON ||
      result.audio_produced_samples !=
          lf_muhtari_pal_oracle_sample_counts[0]) {
    lf_destroy(&instance);
    return 0;
  }
  return lf_destroy(&instance) == LF_OK && instance == NULL;
}

int main(void) {
  lf_profile ntsc_default = {.struct_size = sizeof(ntsc_default)};
  lf_profile ntsc_named = {.struct_size = sizeof(ntsc_named)};
  lf_profile pal_profile = {.struct_size = sizeof(pal_profile)};
  uint32_t supported = 0U;

  if (!has_pal_profile(NULL) || !has_pal_profile(k_pal_configuration) ||
      lf_get_profile(k_pal_profile, k_pal_configuration, &pal_profile) !=
          LF_OK) {
    return fail("PAL metadata and default selectors");
  }
  if (lf_get_profile(k_pal_profile, k_ntsc_configuration,
                     &(lf_profile){.struct_size = sizeof(lf_profile)}) !=
      LF_UNSUPPORTED) {
    return fail("cross-profile configuration refusal");
  }
  if (lf_get_profile(k_ntsc_profile, NULL, &ntsc_default) != LF_OK ||
      lf_get_profile(k_ntsc_profile, k_ntsc_configuration, &ntsc_named) !=
          LF_OK ||
      strcmp(ntsc_default.profile_id, k_ntsc_profile) != 0 ||
      strcmp(ntsc_named.profile_id, k_ntsc_profile) != 0 ||
      strcmp(ntsc_default.effective_configuration_id, k_ntsc_configuration) !=
          0 ||
      ntsc_default.video_height != 242U ||
      ntsc_default.frame_rate_numerator != 39375000U ||
      ntsc_default.frame_rate_denominator != 656711U ||
      ntsc_default.max_audio_samples_per_call != 801U) {
    return fail("API 8 NTSC default identity");
  }
  if (lf_get_capability(k_pal_profile, k_pal_configuration,
                        LF_CAP_LOGICAL_INPUT, &supported) != LF_OK ||
      supported != 1U) {
    return fail("PAL logical input capability");
  }
  supported = 1U;
  if (lf_get_capability(k_pal_profile, k_pal_configuration, LF_CAP_SNAPSHOT,
                        &supported) != LF_UNSUPPORTED ||
      supported != 0U) {
    return fail("PAL snapshot remains unsupported");
  }
  if (!run_fresh_fixture_session() || !run_fresh_fixture_session()) {
    return fail("PAL fixture video/PCM cadence oracle across fresh sessions");
  }
  if (!input_is_sampled_through_public_api()) {
    return fail("PAL joystick input mask and sampled buttons");
  }

  (void)printf("muhtari_api8_pal_profile: profile=%s configuration=%s "
               "geometry=320x292 fps=3546894/71051 audio=48000/1x1 "
               "capacity=962 first=960 steady=961/962 input=0x10 "
               "fresh_sessions=2 ntsc=%s result=pass\n",
               k_pal_profile, k_pal_configuration, k_ntsc_profile);
  return 0;
}
