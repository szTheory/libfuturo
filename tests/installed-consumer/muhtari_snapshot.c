#include <libfuturo/libfuturo.h>

#include "muhtari_fixture.h"

#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define LF_MUHTARI_API8_PROFILE "muhtari-ntsc-v2"
#define LF_MUHTARI_API8_CONFIGURATION "muhtari-ntsc-battery-diagnostic"
#define LF_MUHTARI_API8_VIDEO_WIDTH 320U
#define LF_MUHTARI_API8_VIDEO_HEIGHT 242U
#define LF_MUHTARI_API8_AUDIO_SAMPLES 801U

static int fail(const char *message, lf_status status) {
  (void)fprintf(stderr, "muhtari_api8_profile: %s status=%d\n", message,
                (int)status);
  return 1;
}

int main(void) {
  uint8_t content[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t video[LF_MUHTARI_API8_VIDEO_WIDTH * LF_MUHTARI_API8_VIDEO_HEIGHT];
  int16_t audio[LF_MUHTARI_API8_AUDIO_SAMPLES];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_run_result run_result = {.struct_size = sizeof(run_result)};
  const lf_load_request load_request = {
      .struct_size = sizeof(load_request),
      .content_data = content,
      .content_size_bytes = sizeof(content),
      .configuration_id = LF_MUHTARI_API8_CONFIGURATION,
  };
  const lf_input input = {.struct_size = sizeof(input), .buttons = 1U};
  const lf_run_request run_request = {
      .struct_size = sizeof(run_request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = sizeof(video),
      .video_stride_bytes = LF_MUHTARI_API8_VIDEO_WIDTH,
      .audio_data = audio,
      .audio_capacity_samples = LF_MUHTARI_API8_AUDIO_SAMPLES,
  };
  lf_status status = lf_get_profile(LF_MUHTARI_API8_PROFILE,
                                    LF_MUHTARI_API8_CONFIGURATION, &profile);
  if (status != LF_OK) {
    return fail("public API 8 profile query failed", status);
  }
  if (profile.profile_id == NULL ||
      strcmp(profile.profile_id, LF_MUHTARI_API8_PROFILE) != 0 ||
      profile.core_id == NULL || strcmp(profile.core_id, "muhtari") != 0 ||
      profile.api_revision != 8U || profile.behavior_revision != 6U ||
      profile.video_format != LF_VIDEO_INDEX8 ||
      profile.video_width != LF_MUHTARI_API8_VIDEO_WIDTH ||
      profile.video_height != LF_MUHTARI_API8_VIDEO_HEIGHT ||
      profile.audio_encoding != LF_AUDIO_S16_NATIVE ||
      profile.audio_layout != LF_AUDIO_INTERLEAVED ||
      profile.audio_rate_numerator != 48000U ||
      profile.audio_rate_denominator != 1U || profile.audio_channels != 1U ||
      profile.max_audio_samples_per_call != LF_MUHTARI_API8_AUDIO_SAMPLES ||
      profile.effective_configuration_id == NULL ||
      strcmp(profile.effective_configuration_id,
             LF_MUHTARI_API8_CONFIGURATION) != 0) {
    return fail("public API 8 profile metadata mismatch", LF_UNSUPPORTED);
  }
  if (lf_build_muhtari_fixture(content, sizeof(content)) != sizeof(content)) {
    return fail("generated A78 fixture construction failed", LF_INVALID_ARGUMENT);
  }
  status = lf_create(LF_MUHTARI_API8_PROFILE, NULL, &instance);
  if (status != LF_OK || instance == NULL) {
    return fail("public API 8 instance creation failed", status);
  }
  status = lf_load(instance, &load_request, &load_result);
  if (status != LF_OK || load_result.loaded != 1U ||
      load_result.content_size_bytes != sizeof(content) ||
      load_result.effective_configuration_id == NULL ||
      strcmp(load_result.effective_configuration_id,
             LF_MUHTARI_API8_CONFIGURATION) != 0) {
    (void)lf_destroy(&instance);
    return fail("generated A78 fixture load failed", status);
  }
  status = lf_set_input(instance, &input);
  if (status != LF_OK) {
    (void)lf_destroy(&instance);
    return fail("public digital input submission failed", status);
  }
  status = lf_advance(instance, &run_request, &run_result);
  if (status != LF_OK || run_result.requested_units != 1U ||
      run_result.actual_units != 1U || run_result.overshoot_units != 0U ||
      run_result.sampled_buttons != input.buttons ||
      run_result.video_valid != 1U || run_result.audio_valid != 1U ||
      run_result.video_format != LF_VIDEO_INDEX8 ||
      run_result.audio_encoding != LF_AUDIO_S16_NATIVE ||
      run_result.audio_layout != LF_AUDIO_INTERLEAVED ||
      run_result.video_width != LF_MUHTARI_API8_VIDEO_WIDTH ||
      run_result.video_height != LF_MUHTARI_API8_VIDEO_HEIGHT ||
      run_result.audio_rate_numerator != 48000U ||
      run_result.audio_rate_denominator != 1U ||
      run_result.audio_channels != 1U || run_result.audio_produced_samples == 0U ||
      run_result.audio_produced_samples > LF_MUHTARI_API8_AUDIO_SAMPLES) {
    (void)lf_destroy(&instance);
    return fail("public frame or output metadata mismatch", status);
  }
  status = lf_destroy(&instance);
  if (status != LF_OK || instance != NULL) {
    return fail("public instance destruction failed", status);
  }
  (void)puts("muhtari_api8_profile: source=d58f125297c4d63a7a8108112a5eafff6f53a76a version=0.11.1 api=8 abi=1 behavior=6 state-format=1 profile=muhtari-ntsc-v2 fixture=owned-a78-linear-16k input=1 frame=1 video=INDEX8 audio=S16_NATIVE result=pass");
  return 0;
}
