#include <libfuturo/libfuturo.h>

#include "muhtari_oracle.h"
#include "muhtari_reset_fixture.h"
#include "muhtari_select_fixture.h"
#include "muhtari_select_oracle.h"
#include "muhtari_web_fixture.h"

#include <stdio.h>
#include <string.h>

#define VIDEO_STRIDE 323U
#define VIDEO_BYTES (VIDEO_STRIDE * 242U + 7U)
#define AUDIO_SAMPLES 805U
#define OUTPUT_SENTINEL UINT8_C(0xA5)
#define AUDIO_SENTINEL INT16_C(0x5A5A)

static uint8_t switch_video[VIDEO_BYTES];
static int16_t switch_audio[AUDIO_SAMPLES];

static int fail(const char *reason) {
  (void)fprintf(stderr, "api7_web_consumer: %s\n", reason);
  return 1;
}

static void sha256_bytes(const uint8_t *bytes, size_t count, char output[65]) {
  lf_muhtari_oracle_sha256 context;
  uint8_t digest[32];
  lf_muhtari_oracle_sha256_init(&context);
  lf_muhtari_oracle_sha256_update(&context, bytes, count);
  lf_muhtari_oracle_sha256_finish(&context, digest);
  lf_muhtari_oracle_hex_digest(digest, output);
}

static int profile_matches(const lf_profile *profile) {
  return profile->profile_id != NULL &&
         strcmp(profile->profile_id, "muhtari-ntsc-v1") == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "muhtari") == 0 &&
         profile->build_id != NULL &&
         strcmp(profile->build_id,
                "muhtari-d5fd241e3f4d701d73867cc2e465c56a6fe6793d") == 0 &&
         profile->api_revision == 7U && profile->behavior_revision == 6U &&
         profile->input_mask == UINT32_C(0x0003F3F3) &&
         profile->max_work_units == 1U && profile->atomic_quantum_units == 1U &&
         profile->max_guest_units == UINT32_MAX &&
         profile->max_overshoot_units == 0U &&
         profile->time_unit == LF_TIME_FRAME &&
         profile->input_sampling == LF_INPUT_AT_ADVANCE_START &&
         profile->video_format == LF_VIDEO_INDEX8 &&
         profile->video_width == 320U && profile->video_height == 242U &&
         profile->video_bytes_per_pixel == 1U &&
         profile->min_video_stride_bytes == 320U &&
         profile->audio_encoding == LF_AUDIO_S16_NATIVE &&
         profile->audio_layout == LF_AUDIO_INTERLEAVED &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U &&
         profile->audio_channels == 1U &&
         profile->max_audio_samples_per_call == 801U &&
         profile->media_extent_bytes == 0U &&
         profile->max_content_bytes == 1048704U &&
         profile->frame_rate_numerator == 39375000U &&
         profile->frame_rate_denominator == 656711U &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id,
                "muhtari-ntsc-joystick-default") == 0;
}

static int capability_is_unsupported(lf_capability capability) {
  uint32_t supported = 1U;
  return lf_get_capability("muhtari-ntsc-v1", NULL, capability,
                           &supported) == LF_UNSUPPORTED &&
         supported == 0U;
}

static int check_frame(lf_instance *instance, uint32_t buttons,
                       size_t interval_index, uint8_t expected_color,
                       uint8_t video[VIDEO_BYTES],
                       int16_t audio[AUDIO_SAMPLES],
                       lf_run_result *saved_result, char pcm_digest[65]) {
  const size_t samples = interval_index == 0U
                             ? LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES
                             : LF_MUHTARI_ORACLE_STEADY_FRAME_SAMPLES;
  const lf_input input = {.struct_size = sizeof(lf_input), .buttons = buttons};
  const lf_run_request request = {
      .struct_size = sizeof(lf_run_request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_BYTES,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  memset(video, OUTPUT_SENTINEL, VIDEO_BYTES);
  for (size_t index = 0U; index < AUDIO_SAMPLES; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  if (lf_set_input(instance, &input) != LF_OK ||
      lf_advance(instance, &request, &result) != LF_OK ||
      result.actual_units != 1U || result.sampled_buttons != buttons ||
      result.video_valid != 1U || result.audio_valid != 1U ||
      result.video_format != LF_VIDEO_INDEX8 ||
      result.video_width != 320U || result.video_height != 242U ||
      result.audio_produced_samples != samples ||
      result.video_extent_bytes != VIDEO_STRIDE * 241U + 320U ||
      !lf_muhtari_oracle_pcm_matches(audio, samples, interval_index,
                                     pcm_digest) ||
      !lf_muhtari_oracle_audio_non_silent(audio, samples)) {
    return 0;
  }
  if (interval_index == 0U
          ? !lf_muhtari_oracle_first_image(video, VIDEO_STRIDE, expected_color)
          : !lf_muhtari_oracle_steady_image(video, VIDEO_STRIDE,
                                            expected_color)) {
    return 0;
  }
  for (size_t row = 0U; row < 242U; ++row) {
    for (size_t column = 320U; column < VIDEO_STRIDE; ++column) {
      if (video[row * VIDEO_STRIDE + column] != OUTPUT_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t index = samples; index < AUDIO_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  if (saved_result != NULL) {
    *saved_result = result;
  }
  return 1;
}

static int solid_image_matches(const uint8_t video[VIDEO_BYTES],
                               uint8_t marker) {
  for (size_t row = 0U; row < 242U; ++row) {
    for (size_t column = 0U; column < 320U; ++column) {
      if (video[row * VIDEO_STRIDE + column] != marker) {
        return 0;
      }
    }
  }
  return 1;
}

static int run_switch_guest_diagnostic(const char *name,
                                       const uint8_t *content,
                                       size_t content_bytes,
                                       uint32_t input_bit,
                                       const uint8_t expected_markers[3]) {
  uint8_t *video = switch_video;
  int16_t *audio = switch_audio;
  lf_instance *instance = NULL;
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  const lf_run_request request = {
      .struct_size = sizeof(lf_run_request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_BYTES,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_SAMPLES,
  };
  int ok = 0;

  if (content == NULL || content_bytes == 0U || expected_markers == NULL ||
      lf_create("muhtari-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL ||
      lf_load(instance,
              &(lf_load_request){
                  .struct_size = sizeof(lf_load_request),
                  .content_data = content,
                  .content_size_bytes = content_bytes,
                  .configuration_id = NULL,
              },
              &loaded) != LF_OK ||
      loaded.loaded != 1U || loaded.effective_configuration_id == NULL ||
      strcmp(loaded.effective_configuration_id,
             "muhtari-ntsc-joystick-default") != 0) {
    goto cleanup;
  }

  {
    const lf_input released = {.struct_size = sizeof(lf_input), .buttons = 0U};
    lf_run_result partial = {.struct_size = sizeof(partial)};
    if (lf_set_input(instance, &released) != LF_OK ||
        lf_advance(instance, &request, &partial) != LF_OK ||
        partial.actual_units != 1U || partial.sampled_buttons != 0U ||
        partial.audio_produced_samples !=
            LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES ||
        partial.video_valid != 1U || partial.audio_valid != 1U) {
      goto cleanup;
    }
  }

  for (size_t interval = 0U; interval < 3U; ++interval) {
    const uint32_t buttons = interval == 1U ? input_bit : 0U;
    const lf_input input = {
        .struct_size = sizeof(lf_input), .buttons = buttons};
    lf_run_result result = {.struct_size = sizeof(result)};
    if (lf_set_input(instance, &input) != LF_OK ||
        lf_advance(instance, &request, &result) != LF_OK ||
        result.actual_units != 1U || result.sampled_buttons != buttons ||
        result.video_valid != 1U || result.audio_valid != 1U ||
        result.audio_produced_samples < 800U ||
        result.audio_produced_samples > 801U ||
        !solid_image_matches(video, expected_markers[interval])) {
      goto cleanup;
    }
  }
  ok = 1;

cleanup:
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    ok = 0;
  }
  if (!ok) {
    (void)fprintf(stderr, "api7_web_consumer: %s guest switch oracle failed\n",
                  name);
  }
  return ok;
}

static int run_reset_guest_diagnostic(void) {
  uint8_t content[LF_MUHTARI_RESET_FIXTURE_TOTAL_BYTES];
  static const uint8_t expected_markers[3] = {
      UINT8_C(0x36), UINT8_C(0x72), UINT8_C(0x36)};
  const size_t content_bytes =
      lf_build_muhtari_reset_fixture(content, sizeof(content));
  return content_bytes == sizeof(content) &&
         run_switch_guest_diagnostic(
             "Reset", content, content_bytes,
             LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET, expected_markers);
}

static int run_select_guest_diagnostic(void) {
  uint8_t content[LF_MUHTARI_SELECT_FIXTURE_TOTAL_BYTES];
  static const uint8_t expected_markers[3] = {
      UINT8_C(0x35), UINT8_C(0x62), UINT8_C(0x35)};
  const size_t content_bytes =
      lf_build_muhtari_select_fixture(content, sizeof(content));
  for (size_t interval = 0U;
       interval < (size_t)LF_MUHTARI_SELECT_ORACLE_FRAME_COUNT; ++interval) {
    const lf_muhtari_select_oracle_case *expected =
        lf_muhtari_select_oracle_case_at(interval);
    if (expected == NULL || expected->marker != expected_markers[interval]) {
      return 0;
    }
  }
  return content_bytes == sizeof(content) &&
         run_switch_guest_diagnostic(
             "Select", content, content_bytes,
             LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT, expected_markers);
}

static int run_two_button_cases(void) {
  uint8_t content[LF_MUHTARI_TWO_BUTTON_FIXTURE_TOTAL_BYTES];
  uint8_t video[VIDEO_BYTES];
  int16_t audio[AUDIO_SAMPLES];
  lf_instance *instance = NULL;
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  const size_t content_bytes = lf_build_muhtari_two_button_fixture(
      content, sizeof(content));
  const lf_run_request request = {
      .struct_size = sizeof(lf_run_request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_BYTES,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_SAMPLES,
  };
  int ok = 0;

  if (content_bytes != sizeof(content) ||
      lf_create("muhtari-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL ||
      lf_load(instance,
              &(lf_load_request){
                  .struct_size = sizeof(lf_load_request),
                  .content_data = content,
                  .content_size_bytes = content_bytes,
                  .configuration_id = NULL,
              },
              &loaded) != LF_OK ||
      loaded.loaded != 1U || loaded.effective_configuration_id == NULL ||
      strcmp(loaded.effective_configuration_id,
             "muhtari-ntsc-joystick-default") != 0) {
    goto cleanup;
  }
  for (size_t index = 0U;
       index < sizeof(lf_muhtari_two_button_oracle_cases) /
                   sizeof(lf_muhtari_two_button_oracle_cases[0]);
       ++index) {
    const lf_muhtari_two_button_oracle_case expected =
        lf_muhtari_two_button_oracle_cases[index];
    const lf_input input = {
        .struct_size = sizeof(lf_input),
        .buttons = expected.buttons,
    };
    if (lf_set_input(instance, &input) != LF_OK) {
      goto cleanup;
    }
    for (size_t frame = 0U; frame < 2U; ++frame) {
      lf_run_result result = {.struct_size = sizeof(result)};
      if (lf_advance(instance, &request, &result) != LF_OK ||
          result.actual_units != 1U ||
          result.sampled_buttons != expected.buttons ||
          result.video_valid != 1U || result.audio_valid != 1U) {
        goto cleanup;
      }
    }
    if (!lf_muhtari_two_button_oracle_image_matches(
            video, VIDEO_STRIDE, expected.background)) {
      goto cleanup;
    }
  }
  ok = 1;

cleanup:
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    ok = 0;
  }
  return ok;
}

int main(void) {
  uint8_t content[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t video[VIDEO_BYTES];
  int16_t audio[AUDIO_SAMPLES];
  char fixture_digest[65];
  char first_pcm[65];
  char steady_pcm[65];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_profile rejected_profile = {.struct_size = sizeof(rejected_profile)};
  lf_instance *instance = NULL;
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  lf_load_result refused_load = {.struct_size = sizeof(refused_load)};
  lf_run_result first_result = {.struct_size = sizeof(first_result)};
  const size_t content_bytes =
      lf_build_muhtari_web_fixture(content, sizeof(content));

  if (content_bytes != sizeof(content) ||
      !lf_muhtari_oracle_sha256_self_check()) {
    return fail("generated A78 fixture or SHA-256 helper failed");
  }
  sha256_bytes(content, content_bytes, fixture_digest);
  if (strcmp(fixture_digest, LF_MUHTARI_WEB_FIXTURE_SHA256) != 0) {
    return fail("generated A78 fixture digest mismatch");
  }
  if (lf_get_profile("muhtari-ntsc-v1", NULL, &profile) != LF_OK ||
      !profile_matches(&profile) ||
      lf_get_profile("muhtari-ntsc-v2", NULL, &rejected_profile) == LF_OK ||
      lf_get_profile("muhtari-pal-v1", NULL, &rejected_profile) == LF_OK ||
      lf_get_profile("muhtari-ntsc-v1", "muhtari-pal-joystick-default",
                     &rejected_profile) == LF_OK) {
    return fail("API7 profile identity or API8/PAL mismatch refusal failed");
  }
  if (!capability_is_unsupported(LF_CAP_IN_MEMORY_MEDIA_COPY) ||
      !capability_is_unsupported(LF_CAP_SNAPSHOT)) {
    return fail("default API7 battery-media and snapshot capabilities are unavailable");
  }
  {
    uint32_t pal_capability = 1U;
    if (lf_get_capability("muhtari-pal-v1", NULL, LF_CAP_LOGICAL_INPUT,
                          &pal_capability) == LF_OK ||
        pal_capability != 0U) {
      return fail("PAL capability refusal failed");
    }
  }

  if (lf_create("muhtari-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL ||
      lf_load(instance,
              &(lf_load_request){
                  .struct_size = sizeof(lf_load_request),
                  .content_data = content,
                  .content_size_bytes = content_bytes,
                  .configuration_id = NULL,
              },
              &loaded) != LF_OK ||
      loaded.loaded != 1U || loaded.content_size_bytes != content_bytes ||
      loaded.effective_configuration_id == NULL ||
      strcmp(loaded.effective_configuration_id,
             "muhtari-ntsc-joystick-default") != 0) {
    (void)lf_destroy(&instance);
    return fail("generated fixture load through the installed public API failed");
  }
  if (!check_frame(instance, UINT32_C(0x0001), 0U,
                   LF_MUHTARI_ORACLE_PORT0_FIRE_COLOR, video, audio,
                   &first_result, first_pcm)) {
    (void)lf_destroy(&instance);
    return fail("first frame did not match the API7 video/audio oracle");
  }

  refused_load = (lf_load_result){.struct_size = sizeof(refused_load)};
  if (lf_load(instance,
              &(lf_load_request){
                  .struct_size = sizeof(lf_load_request),
                  .content_data = content,
                  .content_size_bytes = content_bytes,
                  .configuration_id = "muhtari-pal-joystick-default",
              },
              &refused_load) != LF_UNSUPPORTED ||
      refused_load.loaded != 1U ||
      refused_load.effective_configuration_id == NULL ||
      strcmp(refused_load.effective_configuration_id,
             "muhtari-ntsc-joystick-default") != 0 ||
      !check_frame(instance, UINT32_C(0x0100), 1U,
                   LF_MUHTARI_ORACLE_PORT1_FIRE_COLOR, video, audio, NULL,
                   steady_pcm)) {
    (void)lf_destroy(&instance);
    return fail("mismatched configuration refusal did not preserve session continuation");
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail("public API instance cleanup failed");
  }
  if (!run_two_button_cases()) {
    return fail("generated two-port Button 1/Button 2 pin oracle failed");
  }
  if (!run_reset_guest_diagnostic()) {
    return fail("generated guest-visible Reset D0 output oracle failed");
  }
  if (!run_select_guest_diagnostic()) {
    return fail("generated guest-visible Select D1 output oracle failed");
  }

  (void)printf(
      "api7_web_consumer: core=muhtari version=0.10.0 "
      "source=d5fd241e3f4d701d73867cc2e465c56a6fe6793d api=7 behavior=6 "
      "profile=muhtari-ntsc-v1 configuration=muhtari-ntsc-joystick-default "
      "input_mask=0x3f3f3 fixture=%s bytes=%zu sha256=%s "
      "first_samples=54 first_pcm=%s steady_samples=801 steady_pcm=%s "
      "input_cases=16 reset_guest=pass select_guest=pass media_copy=unsupported "
      "snapshot=unsupported pal=refused api8_profile=refused "
      "api8_pal_configuration=refused live_session_continued=pass result=pass\n",
      LF_MUHTARI_WEB_FIXTURE_ID, content_bytes, fixture_digest, first_pcm,
      steady_pcm);
  return 0;
}
