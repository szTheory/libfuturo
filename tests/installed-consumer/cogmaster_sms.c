#include <libfuturo/libfuturo.h>

#include <stdio.h>
#include <stdlib.h>

#ifdef LF_COGMASTER_EXPECT_DISABLED
int main(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  if (lf_get_profile("cogmaster-sms-ntsc-v1", NULL, &profile) !=
          LF_INVALID_ARGUMENT ||
      profile.profile_id != NULL || profile.core_id != NULL ||
      profile.build_id != NULL ||
      lf_create("cogmaster-sms-ntsc-v1", NULL, &instance) !=
          LF_INVALID_ARGUMENT ||
      instance != NULL) {
    (void)lf_destroy(&instance);
    (void)fprintf(stderr,
                  "cogmaster_sms: default build exposed Cogmaster\n");
    return EXIT_FAILURE;
  }
  (void)puts("cogmaster_sms: default-off profile=unavailable result=pass");
  return EXIT_SUCCESS;
}
#else
#include <errno.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#include "cogmaster_sms_fixture.h"
#include "cogmaster_sms_oracle.h"
#include "sha256.h"

#define VIDEO_WIDTH 256U
#define VIDEO_HEIGHT 192U
#define VIDEO_STRIDE ((size_t)(VIDEO_WIDTH * 3U) + 5U)
#define VIDEO_REQUIRED_EXTENT \
  ((size_t)(VIDEO_HEIGHT - 1U) * VIDEO_STRIDE + (size_t)VIDEO_WIDTH * 3U)
#define VIDEO_CAPACITY (VIDEO_STRIDE * (size_t)VIDEO_HEIGHT + 7U)
#define AUDIO_CAPACITY 802U
#define AUDIO_STORAGE (AUDIO_CAPACITY + 7U)
#define AUDIO_SEQUENCE_CAPACITY \
  ((size_t)LF_COGMASTER_SMS_ORACLE_FRAME_COUNT * (size_t)AUDIO_CAPACITY)
#define OUTPUT_SENTINEL UINT8_C(0xA5)
#define AUDIO_SENTINEL INT16_C(0x5A5A)

static int fail(const char *message) {
  (void)fprintf(stderr, "cogmaster_sms: %s\n", message);
  return EXIT_FAILURE;
}

static int input_fail(const char *message) {
  (void)fail(message);
  return 0;
}

static int profile_matches(const lf_profile *profile) {
  return profile != NULL && profile->profile_id != NULL &&
         strcmp(profile->profile_id, "cogmaster-sms-ntsc-v1") == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "cogmaster") == 0 &&
         profile->video_format == LF_VIDEO_RGB24 &&
         profile->video_width == VIDEO_WIDTH &&
         profile->video_height == VIDEO_HEIGHT &&
         profile->video_bytes_per_pixel == 3U &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U &&
         profile->audio_channels == 1U &&
         profile->max_audio_samples_per_call == AUDIO_CAPACITY &&
         profile->time_unit == LF_TIME_FRAME &&
         profile->frame_rate_numerator == UINT32_C(1640625) &&
         profile->frame_rate_denominator == UINT32_C(27379) &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id,
                "sms2-export-ntsc-fm-off") == 0;
}

static int output_canaries_are_intact(const uint8_t *video,
                                      const int16_t *audio,
                                      size_t audio_samples);
static int digest_matches(const uint8_t *actual, const uint8_t *expected);

static int advance_input_observation(lf_instance *instance,
                                    uint32_t buttons,
                                    uint64_t expected_frame,
                                    const uint8_t *expected_pcm_sha256,
                                    const char *observation_name,
                                    int mutate_input) {
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_CAPACITY];
  uint8_t actual_sha256[32];
  uint8_t expected_sha256[32];
  int16_t audio[AUDIO_STORAGE];
  lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  lf_run_result result = {.struct_size = sizeof(result)};
  const size_t rom_size =
      lf_build_cogmaster_sms_input_fixture(rom, sizeof(rom));
  if (instance == NULL || observation_name == NULL || rom_size != sizeof(rom)) {
    return input_fail("input fixture generation failed");
  }
  if (lf_set_input(instance, &input) != LF_OK) {
    if (strcmp(observation_name, "p1") == 0) {
      return input_fail("input p1 was rejected");
    }
    if (strcmp(observation_name, "p2") == 0) {
      return input_fail("input p2 was rejected");
    }
    if (strcmp(observation_name, "pause") == 0) {
      return input_fail("input Pause was rejected");
    }
    if (strcmp(observation_name, "reset") == 0) {
      return input_fail("input Reset was rejected");
    }
    return input_fail("input state was rejected");
  }
  memset(video, OUTPUT_SENTINEL, sizeof(video));
  for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  {
    const lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = video,
        .video_capacity_bytes = VIDEO_CAPACITY,
        .video_stride_bytes = VIDEO_STRIDE,
        .audio_data = audio,
        .audio_capacity_samples = AUDIO_CAPACITY,
    };
    if (lf_advance(instance, &request, &result) != LF_OK ||
        result.actual_units != 1U || result.cumulative_units != expected_frame ||
        result.sampled_buttons != buttons || result.video_valid != 1U ||
        result.audio_valid != 1U || result.video_width != VIDEO_WIDTH ||
        result.video_height != VIDEO_HEIGHT ||
        (result.audio_produced_samples != 801U &&
         result.audio_produced_samples != 802U) ||
        !output_canaries_are_intact(video, audio,
                                    result.audio_produced_samples)) {
      return input_fail("input guest advance contract failed");
    }
  }
  if (expected_pcm_sha256 != NULL) {
    if (!lf_sha256_bytes((const uint8_t *)audio,
                         result.audio_produced_samples * sizeof(audio[0]),
                         actual_sha256)) {
      return input_fail("input guest PCM digest failed");
    }
    memcpy(expected_sha256, expected_pcm_sha256, sizeof(expected_sha256));
    if (mutate_input != 0 && strcmp(observation_name, "p1") == 0) {
      expected_sha256[0] ^= UINT8_C(0x01);
    }
    if (!digest_matches(actual_sha256, expected_sha256)) {
      (void)fprintf(stderr,
                    "cogmaster_sms: observed %s PCM frames=%u SHA-256=",
                    observation_name,
                    (unsigned int)result.audio_produced_samples);
      for (size_t index = 0U; index < sizeof(actual_sha256); ++index) {
        (void)fprintf(stderr, "%02x", (unsigned int)actual_sha256[index]);
      }
      (void)fprintf(stderr, " expected=");
      for (size_t index = 0U; index < sizeof(expected_sha256); ++index) {
        (void)fprintf(stderr, "%02x", (unsigned int)expected_sha256[index]);
      }
      (void)fprintf(stderr, "\n");
      if (strcmp(observation_name, "p1") == 0) {
        return input_fail("input p1 PCM mismatch");
      }
      if (strcmp(observation_name, "p2") == 0) {
        return input_fail("input p2 PCM mismatch");
      }
      if (strcmp(observation_name, "pause1") == 0) {
        return input_fail("input Pause first-event PCM mismatch");
      }
      if (strcmp(observation_name, "pause2") == 0) {
        return input_fail("input Pause repress PCM mismatch");
      }
      if (strcmp(observation_name, "reset1") == 0) {
        return input_fail("input Reset first-edge PCM mismatch");
      }
      if (strcmp(observation_name, "reset2") == 0) {
        return input_fail("input Reset repress PCM mismatch");
      }
      return input_fail("input guest PCM oracle mismatch");
    }
  }
  return 1;
}

static int run_input_guest_journey(int mutate_input) {
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  lf_instance *instance = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_status status = LF_OK;
  lf_input invalid = {
      .struct_size = sizeof(invalid),
      .buttons = UINT32_C(1) << 18U,
  };
  uint64_t frame = 0U;
  const size_t rom_size =
      lf_build_cogmaster_sms_input_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom) ||
      lf_create("cogmaster-sms-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    (void)lf_destroy(&instance);
    return input_fail("input guest instance creation failed");
  }
  {
    const lf_load_request request = {
        .struct_size = sizeof(request),
        .content_data = rom,
        .content_size_bytes = rom_size,
        .configuration_id = "sms2-export-ntsc-fm-off",
    };
    if (lf_load(instance, &request, &load_result) != LF_OK ||
        load_result.loaded != 1U || load_result.content_size_bytes != rom_size) {
      (void)lf_destroy(&instance);
      return input_fail("input guest load failed");
    }
  }
  if (!advance_input_observation(instance, 0U, ++frame,
                                lf_cogmaster_sms_input_neutral_sha256,
                                "neutral", 0)) {
    (void)lf_destroy(&instance);
    return 0;
  }
  status = lf_set_input(instance, &invalid);
  if (status != LF_INVALID_ARGUMENT) {
    (void)lf_destroy(&instance);
    return input_fail("unknown input mask was accepted");
  }
  if (!advance_input_observation(instance, UINT32_C(0xF3), ++frame,
                                lf_cogmaster_sms_input_port1_sha256, "p1",
                                mutate_input) ||
      !advance_input_observation(instance, UINT32_C(0x0000F300), ++frame,
                                lf_cogmaster_sms_input_port2_sha256, "p2", 0)) {
    (void)lf_destroy(&instance);
    return 0;
  }
  if (!advance_input_observation(instance, UINT32_C(1) << 17U, ++frame, NULL,
                                "pause", 0) ||
      !advance_input_observation(instance, UINT32_C(1) << 17U, ++frame,
                                lf_cogmaster_sms_input_pause1_sha256, "pause1",
                                0) ||
      !advance_input_observation(instance, 0U, ++frame, NULL, "neutral", 0) ||
      !advance_input_observation(instance, UINT32_C(1) << 17U, ++frame, NULL,
                                "pause", 0) ||
      !advance_input_observation(instance, UINT32_C(1) << 17U, ++frame,
                                lf_cogmaster_sms_input_pause2_sha256, "pause2",
                                0)) {
    (void)lf_destroy(&instance);
    return 0;
  }
  if (!advance_input_observation(instance, UINT32_C(1) << 16U, ++frame,
                                lf_cogmaster_sms_input_reset1_sha256, "reset1",
                                0) ||
      !advance_input_observation(instance, UINT32_C(1) << 16U, ++frame, NULL,
                                "reset", 0) ||
      !advance_input_observation(instance, 0U, ++frame, NULL, "neutral", 0) ||
      !advance_input_observation(instance, UINT32_C(1) << 16U, ++frame,
                                lf_cogmaster_sms_input_reset2_sha256, "reset2",
                                0)) {
    (void)lf_destroy(&instance);
    return 0;
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return input_fail("input guest instance destroy failed");
  }
  (void)puts("cogmaster_sms: guest input observations=pad1,pad2,pause1,pause2,"
             "reset1,reset2 unknown_mask=rejected result=pass");
  return 1;
}

static int buffers_are_sentinel(const uint8_t *video, const int16_t *audio) {
  for (size_t index = 0U; index < VIDEO_CAPACITY; ++index) {
    if (video[index] != OUTPUT_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int output_canaries_are_intact(const uint8_t *video,
                                      const int16_t *audio,
                                      size_t audio_samples) {
  for (size_t row = 0U; row < (size_t)VIDEO_HEIGHT; ++row) {
    for (size_t index = (size_t)VIDEO_WIDTH * 3U; index < VIDEO_STRIDE;
         ++index) {
      if (video[row * VIDEO_STRIDE + index] != OUTPUT_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t index = VIDEO_STRIDE * (size_t)VIDEO_HEIGHT;
       index < VIDEO_CAPACITY; ++index) {
    if (video[index] != OUTPUT_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = audio_samples; index < AUDIO_STORAGE; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int digest_matches(const uint8_t *actual, const uint8_t *expected) {
  return memcmp(actual, expected, 32U) == 0;
}

static int load_public_fixture(lf_instance *instance, const uint8_t *rom,
                               size_t rom_size, lf_load_result *out) {
  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = rom_size,
      .configuration_id = "sms2-export-ntsc-fm-off",
  };
  return instance != NULL && rom != NULL && out != NULL &&
         lf_load(instance, &request, out) == LF_OK && out->loaded == 1U &&
         out->content_size_bytes == rom_size;
}

static int capture_public_frame(lf_instance *instance, uint32_t buttons,
                                uint8_t *video, int16_t *audio,
                                lf_run_result *result) {
  const lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_CAPACITY,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY,
  };
  lf_status status = LF_OK;
  if (instance == NULL || video == NULL || audio == NULL || result == NULL ||
      lf_set_input(instance, &input) != LF_OK) {
    return 0;
  }
  memset(video, OUTPUT_SENTINEL, VIDEO_CAPACITY);
  for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  *result = (lf_run_result){.struct_size = sizeof(*result)};
  status = lf_advance(instance, &request, result);
  if (status != LF_OK || result->actual_units != 1U ||
      result->video_valid != 1U || result->audio_valid != 1U ||
      result->video_width != VIDEO_WIDTH ||
      result->video_height != VIDEO_HEIGHT ||
      (result->audio_produced_samples != 801U &&
       result->audio_produced_samples != 802U) ||
      !output_canaries_are_intact(video, audio,
                                  result->audio_produced_samples)) {
    (void)fprintf(stderr,
                  "cogmaster_sms: captured frame rejected status=%u actual=%u "
                  "cumulative=%llu valid=%u/%u samples=%zu stop=%u\n",
                  (unsigned int)status, result->actual_units,
                  (unsigned long long)result->cumulative_units,
                  result->video_valid, result->audio_valid,
                  result->audio_produced_samples,
                  (unsigned int)result->stop_reason);
    return 0;
  }
  return 1;
}

static int public_results_match(const lf_run_result *left,
                                const lf_run_result *right) {
  return left != NULL && right != NULL &&
         left->actual_units == right->actual_units &&
         left->sampled_buttons == right->sampled_buttons &&
         left->video_valid == right->video_valid &&
         left->audio_valid == right->audio_valid &&
         left->cumulative_units == right->cumulative_units &&
         left->stop_reason == right->stop_reason &&
         left->video_width == right->video_width &&
         left->video_height == right->video_height &&
         left->video_stride_bytes == right->video_stride_bytes &&
         left->video_extent_bytes == right->video_extent_bytes &&
         left->audio_produced_samples == right->audio_produced_samples;
}

static int verify_mode_refusal(uint8_t r1_value, uint32_t expected_height) {
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  uint8_t refused_video[VIDEO_CAPACITY];
  uint8_t twin_video[VIDEO_CAPACITY];
  int16_t refused_audio[AUDIO_STORAGE];
  int16_t twin_audio[AUDIO_STORAGE];
  lf_instance *refused = NULL;
  lf_instance *twin = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_run_result refused_result = {.struct_size = sizeof(refused_result)};
  lf_run_result twin_result = {.struct_size = sizeof(twin_result)};
  uint64_t accepted_units = 2U;
  int observed_refusal = 0;
  const size_t rom_size = lf_build_cogmaster_sms_mode_fixture(
      rom, sizeof(rom), r1_value);
  if (rom_size != sizeof(rom) ||
      lf_create("cogmaster-sms-ntsc-v1", NULL, &refused) != LF_OK ||
      refused == NULL ||
      lf_create("cogmaster-sms-ntsc-v1", NULL, &twin) != LF_OK ||
      twin == NULL || !load_public_fixture(refused, rom, rom_size,
                                           &load_result) ||
      !load_public_fixture(twin, rom, rom_size, &load_result)) {
    (void)lf_destroy(&refused);
    (void)lf_destroy(&twin);
    return 0;
  }
  for (uint64_t frame = 1U; frame <= 2U; ++frame) {
    if (!capture_public_frame(refused, 0U, refused_video, refused_audio,
                              &refused_result) ||
        !capture_public_frame(twin, 0U, twin_video, twin_audio,
                              &twin_result) ||
        !public_results_match(&refused_result, &twin_result) ||
        memcmp(refused_video, twin_video, VIDEO_CAPACITY) != 0 ||
        memcmp(refused_audio, twin_audio, sizeof(refused_audio)) != 0 ||
        refused_result.cumulative_units != frame) {
      (void)fprintf(stderr,
                    "cogmaster_sms: mode baseline mismatch height=%u frame=%llu "
                    "refused=%llu twin=%llu\n",
                    (unsigned int)expected_height,
                    (unsigned long long)frame,
                    (unsigned long long)refused_result.cumulative_units,
                    (unsigned long long)twin_result.cumulative_units);
      (void)lf_destroy(&refused);
      (void)lf_destroy(&twin);
      return 0;
    }
  }
  for (unsigned int attempt = 0U; attempt < 8U; ++attempt) {
    const lf_input trigger = {
        .struct_size = sizeof(trigger), .buttons = UINT32_C(0xF3)};
    const lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = refused_video,
        .video_capacity_bytes = VIDEO_CAPACITY,
        .video_stride_bytes = VIDEO_STRIDE,
        .audio_data = refused_audio,
        .audio_capacity_samples = AUDIO_CAPACITY,
    };
    if (lf_set_input(refused, &trigger) != LF_OK) {
      (void)lf_destroy(&refused);
      (void)lf_destroy(&twin);
      return 0;
    }
    memset(refused_video, OUTPUT_SENTINEL, sizeof(refused_video));
    for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
      refused_audio[index] = AUDIO_SENTINEL;
    }
    refused_result = (lf_run_result){.struct_size = sizeof(refused_result)};
    {
      const lf_status status = lf_advance(refused, &request, &refused_result);
      if (status == LF_OK) {
        if (refused_result.actual_units != 1U ||
            refused_result.cumulative_units != accepted_units + 1U ||
            refused_result.sampled_buttons != UINT32_C(0xF3) ||
            refused_result.video_valid != 1U ||
            refused_result.audio_valid != 1U ||
            !output_canaries_are_intact(
                refused_video, refused_audio,
                refused_result.audio_produced_samples) ||
            !capture_public_frame(twin, UINT32_C(0xF3), twin_video,
                                  twin_audio, &twin_result) ||
            !public_results_match(&refused_result, &twin_result) ||
            memcmp(refused_video, twin_video, VIDEO_CAPACITY) != 0 ||
            memcmp(refused_audio, twin_audio, sizeof(refused_audio)) != 0) {
          (void)fprintf(stderr,
                        "cogmaster_sms: mode trigger accepted frame mismatch "
                        "height=%u attempt=%u\n",
                        (unsigned int)expected_height, attempt);
          (void)lf_destroy(&refused);
          (void)lf_destroy(&twin);
          return 0;
        }
        accepted_units += 1U;
        continue;
      }
      if (status != LF_UNSUPPORTED ||
          refused_result.actual_units != 0U ||
          refused_result.cumulative_units != accepted_units ||
          refused_result.video_valid != 0U ||
          refused_result.audio_valid != 0U ||
          refused_result.stop_reason != LF_STOP_REJECTED ||
          !buffers_are_sentinel(refused_video, refused_audio)) {
        (void)fprintf(stderr,
                      "cogmaster_sms: mode refusal mismatch height=%u "
                      "attempt=%u status=%u actual=%u cumulative=%llu "
                      "valid=%u/%u stop=%u sentinel=%d\n",
                      (unsigned int)expected_height, attempt,
                      (unsigned int)status, refused_result.actual_units,
                      (unsigned long long)refused_result.cumulative_units,
                      refused_result.video_valid, refused_result.audio_valid,
                      (unsigned int)refused_result.stop_reason,
                      buffers_are_sentinel(refused_video, refused_audio));
        (void)lf_destroy(&refused);
        (void)lf_destroy(&twin);
        return 0;
      }
      observed_refusal = 1;
      break;
    }
  }
  if (!observed_refusal) {
    (void)lf_destroy(&refused);
    (void)lf_destroy(&twin);
    return 0;
  }
  {
    const lf_input trigger = {
        .struct_size = sizeof(trigger), .buttons = UINT32_C(0xF3)};
    const lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = refused_video,
        .video_capacity_bytes = VIDEO_CAPACITY,
        .video_stride_bytes = VIDEO_STRIDE,
        .audio_data = refused_audio,
        .audio_capacity_samples = AUDIO_CAPACITY,
    };
    if (lf_set_input(refused, &trigger) != LF_OK) {
      (void)lf_destroy(&refused);
      (void)lf_destroy(&twin);
      return 0;
    }
    memset(refused_video, OUTPUT_SENTINEL, sizeof(refused_video));
    for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
      refused_audio[index] = AUDIO_SENTINEL;
    }
    refused_result = (lf_run_result){.struct_size = sizeof(refused_result)};
    if (lf_advance(refused, &request, &refused_result) != LF_UNSUPPORTED ||
        refused_result.actual_units != 0U ||
        refused_result.cumulative_units != accepted_units ||
        refused_result.video_valid != 0U || refused_result.audio_valid != 0U ||
        refused_result.stop_reason != LF_STOP_REJECTED ||
        !buffers_are_sentinel(refused_video, refused_audio)) {
      (void)lf_destroy(&refused);
      (void)lf_destroy(&twin);
      return 0;
    }
  }
  if (!capture_public_frame(refused, 0U, refused_video, refused_audio,
                            &refused_result) ||
      !capture_public_frame(twin, 0U, twin_video, twin_audio, &twin_result) ||
      !public_results_match(&refused_result, &twin_result) ||
      refused_result.cumulative_units != accepted_units + 1U ||
      refused_result.sampled_buttons != 0U ||
      memcmp(refused_video, twin_video, VIDEO_CAPACITY) != 0 ||
      memcmp(refused_audio, twin_audio, sizeof(refused_audio)) != 0) {
    size_t video_diff = 0U;
    size_t audio_diff = 0U;
    while (video_diff < VIDEO_CAPACITY &&
           refused_video[video_diff] == twin_video[video_diff]) {
      ++video_diff;
    }
    while (audio_diff < sizeof(refused_audio) &&
           ((const uint8_t *)refused_audio)[audio_diff] ==
               ((const uint8_t *)twin_audio)[audio_diff]) {
      ++audio_diff;
    }
    (void)fprintf(stderr,
                  "cogmaster_sms: mode continuation mismatch height=%u "
                  "refused=%llu twin=%llu sampled=%u audio=%zu/%zu "
                  "result=%d video_diff=%zu audio_diff=%zu\n",
                  (unsigned int)expected_height,
                  (unsigned long long)refused_result.cumulative_units,
                  (unsigned long long)twin_result.cumulative_units,
                  refused_result.sampled_buttons,
                  refused_result.audio_produced_samples,
                  twin_result.audio_produced_samples,
                  public_results_match(&refused_result, &twin_result),
                  video_diff, audio_diff);
    (void)lf_destroy(&refused);
    (void)lf_destroy(&twin);
    return 0;
  }
  (void)lf_destroy(&refused);
  (void)lf_destroy(&twin);
  (void)printf("cogmaster_sms: public mode refusal R1=%02x height=%u "
               "repeat=2 continuation=twin result=pass\n",
               (unsigned int)r1_value, (unsigned int)expected_height);
  return 1;
}

static int verify_failed_load_preserves_session(lf_status expected_status,
                                               int load_kind) {
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  uint8_t unsupported_rom[LF_COGMASTER_SMS_UNSUPPORTED_GG_BYTES];
  uint8_t *oversized = NULL;
  uint8_t failed_video[VIDEO_CAPACITY];
  uint8_t twin_video[VIDEO_CAPACITY];
  int16_t failed_audio[AUDIO_STORAGE];
  int16_t twin_audio[AUDIO_STORAGE];
  lf_instance *failed = NULL;
  lf_instance *twin = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_status status = LF_OK;
  const size_t rom_size =
      lf_build_cogmaster_sms_input_fixture(rom, sizeof(rom));
  lf_load_request bad_request = {.struct_size = sizeof(bad_request)};
  lf_input pending = {
      .struct_size = sizeof(pending), .buttons = UINT32_C(0x0000F300)};
  lf_run_result failed_result = {.struct_size = sizeof(failed_result)};
  lf_run_result twin_result = {.struct_size = sizeof(twin_result)};
  if (rom_size != sizeof(rom) ||
      lf_create("cogmaster-sms-ntsc-v1", NULL, &failed) != LF_OK ||
      failed == NULL ||
      lf_create("cogmaster-sms-ntsc-v1", NULL, &twin) != LF_OK ||
      twin == NULL || !load_public_fixture(failed, rom, rom_size,
                                           &load_result) ||
      !load_public_fixture(twin, rom, rom_size, &load_result) ||
      !capture_public_frame(failed, 0U, failed_video, failed_audio,
                            &failed_result) ||
      !capture_public_frame(twin, 0U, twin_video, twin_audio, &twin_result) ||
      !public_results_match(&failed_result, &twin_result) ||
      memcmp(failed_video, twin_video, VIDEO_CAPACITY) != 0 ||
      memcmp(failed_audio, twin_audio, sizeof(failed_audio)) != 0 ||
      lf_set_input(failed, &pending) != LF_OK ||
      lf_set_input(twin, &pending) != LF_OK) {
    (void)lf_destroy(&failed);
    (void)lf_destroy(&twin);
    return 0;
  }
  if (load_kind == 0) {
    bad_request.content_data = rom;
    bad_request.content_size_bytes = 0U;
  } else if (load_kind == 1) {
    oversized = (uint8_t *)malloc(LF_COGMASTER_SMS_MAX_CONTENT_BYTES + 1U);
    if (oversized == NULL) {
      (void)lf_destroy(&failed);
      (void)lf_destroy(&twin);
      return 0;
    }
    bad_request.content_data = oversized;
    bad_request.content_size_bytes = LF_COGMASTER_SMS_MAX_CONTENT_BYTES + 1U;
  } else {
    const size_t unsupported_size = lf_build_cogmaster_sms_unsupported_gg_fixture(
        unsupported_rom, sizeof(unsupported_rom));
    if (unsupported_size != sizeof(unsupported_rom)) {
      (void)lf_destroy(&failed);
      (void)lf_destroy(&twin);
      return 0;
    }
    bad_request.content_data = unsupported_rom;
    bad_request.content_size_bytes = unsupported_size;
  }
  bad_request.configuration_id = "sms2-export-ntsc-fm-off";
  status = lf_load(failed, &bad_request, &load_result);
  free(oversized);
  if (status != expected_status || load_result.loaded != 1U ||
      load_result.content_size_bytes != rom_size ||
      load_result.effective_configuration_id == NULL ||
      strcmp(load_result.effective_configuration_id,
             "sms2-export-ntsc-fm-off") != 0 ||
      !capture_public_frame(failed, UINT32_C(0x0000F300), failed_video,
                            failed_audio, &failed_result) ||
      !capture_public_frame(twin, UINT32_C(0x0000F300), twin_video,
                            twin_audio, &twin_result) ||
      !public_results_match(&failed_result, &twin_result) ||
      failed_result.sampled_buttons != UINT32_C(0x0000F300) ||
      failed_result.cumulative_units != 2U ||
      memcmp(failed_video, twin_video, VIDEO_CAPACITY) != 0 ||
      memcmp(failed_audio, twin_audio, sizeof(failed_audio)) != 0) {
    (void)lf_destroy(&failed);
    (void)lf_destroy(&twin);
    return 0;
  }
  (void)lf_destroy(&failed);
  (void)lf_destroy(&twin);
  (void)printf("cogmaster_sms: failed load kind=%d status=%u "
               "continuation=twin pending_input=preserved result=pass\n",
               load_kind, (unsigned int)expected_status);
  return 1;
}

static int expect_mutation_failure(const char *executable, const char *mode,
                                  const char *expected_message,
                                  const char *forbidden_message) {
  int diagnostic_pipe[2] = {-1, -1};
  char diagnostic[512];
  size_t used = 0U;
  int child_status = 0;
  pid_t child = -1;
  if (executable == NULL || mode == NULL || expected_message == NULL ||
      forbidden_message == NULL || pipe(diagnostic_pipe) != 0) {
    return 0;
  }
  child = fork();
  if (child < 0) {
    (void)close(diagnostic_pipe[0]);
    (void)close(diagnostic_pipe[1]);
    return 0;
  }
  if (child == 0) {
    (void)close(diagnostic_pipe[0]);
    if (dup2(diagnostic_pipe[1], STDERR_FILENO) < 0) {
      _exit(126);
    }
    (void)close(diagnostic_pipe[1]);
    execl(executable, executable, mode, (char *)NULL);
    _exit(127);
  }
  (void)close(diagnostic_pipe[1]);
  while (used + 1U < sizeof(diagnostic)) {
    const ssize_t amount =
        read(diagnostic_pipe[0], diagnostic + used,
             sizeof(diagnostic) - used - 1U);
    if (amount > 0) {
      used += (size_t)amount;
      continue;
    }
    if (amount < 0 && errno == EINTR) {
      continue;
    }
    break;
  }
  (void)close(diagnostic_pipe[0]);
  diagnostic[used] = '\0';
  while (waitpid(child, &child_status, 0) < 0) {
    if (errno != EINTR) {
      return 0;
    }
  }
  return WIFEXITED(child_status) &&
         WEXITSTATUS(child_status) == EXIT_FAILURE &&
         strstr(diagnostic, expected_message) != NULL &&
         strstr(diagnostic, forbidden_message) == NULL;
}

static int run_oracle_controls(const char *executable) {
  if (!expect_mutation_failure(executable, "--mutate-video",
                               "cogmaster_sms: video SHA-256 mismatch",
                               "cogmaster_sms: PCM SHA-256 mismatch")) {
    return fail("video oracle mutation did not fail independently");
  }
  if (!expect_mutation_failure(executable, "--mutate-pcm",
                               "cogmaster_sms: PCM SHA-256 mismatch",
                               "cogmaster_sms: video SHA-256 mismatch")) {
    return fail("PCM oracle mutation did not fail independently");
  }
  if (!expect_mutation_failure(executable, "--mutate-input",
                               "cogmaster_sms: input p1 PCM mismatch",
                               "cogmaster_sms: video SHA-256 mismatch")) {
    return fail("input oracle mutation did not fail independently");
  }
  (void)puts("cogmaster_sms: video,PCM,input oracle mutations isolated result=pass");
  return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
  int mutate_video = 0;
  int mutate_pcm = 0;
  int mutate_input = 0;
  if (argc == 2 && strcmp(argv[1], "--oracle-controls") == 0) {
    return run_oracle_controls(argv[0]);
  }
  if (argc == 2 && strcmp(argv[1], "--mutate-video") == 0) {
    mutate_video = 1;
  } else if (argc == 2 && strcmp(argv[1], "--mutate-pcm") == 0) {
    mutate_pcm = 1;
  } else if (argc == 2 && strcmp(argv[1], "--mutate-input") == 0) {
    mutate_input = 1;
  } else if (argc != 1) {
    return fail("unknown test mode");
  }
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_profile named_profile = {.struct_size = sizeof(named_profile)};
  lf_instance *instance = NULL;
  lf_instance *named_instance = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_run_result run_result = {.struct_size = sizeof(run_result)};
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_CAPACITY];
  uint8_t canonical_video[VIDEO_WIDTH * VIDEO_HEIGHT * 3U];
  uint8_t canonical_pcm[AUDIO_SEQUENCE_CAPACITY * 2U];
  uint8_t rom_digest[32];
  uint8_t video_digest[32];
  uint8_t pcm_digest[32];
  uint8_t expected_video_digest[32];
  uint8_t expected_pcm_digest[32];
  int16_t audio[AUDIO_STORAGE];
  size_t pcm_samples = 0U;
  int audio_min = INT16_MAX;
  int audio_max = INT16_MIN;
  const size_t rom_bytes =
      lf_build_cogmaster_sms_fixture(rom, sizeof(rom));
  const lf_status status =
      lf_get_profile("cogmaster-sms-ntsc-v1", NULL, &profile);
  const lf_status named_status = lf_get_profile(
      "cogmaster-sms-ntsc-v1", "sms2-export-ntsc-fm-off", &named_profile);
  if (status != LF_OK) {
    (void)fprintf(stderr,
                   "cogmaster_sms: profile lookup failed status=%u\n",
                   (unsigned int)status);
    return EXIT_FAILURE;
  }
  if (!profile_matches(&profile)) {
    return fail("profile metadata mismatch");
  }
  if (named_status != LF_OK || !profile_matches(&named_profile)) {
    return fail("named profile metadata mismatch");
  }
  if (rom_bytes != sizeof(rom)) {
    return fail("generated ROM extent mismatch");
  }
  if (!lf_sha256_bytes(rom, rom_bytes, rom_digest) ||
      !digest_matches(rom_digest, lf_cogmaster_sms_oracle_rom_sha256)) {
    return fail("fixture SHA-256 mismatch");
  }
  if (lf_create("cogmaster-sms-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL ||
      lf_create("cogmaster-sms-ntsc-v1", NULL, &named_instance) != LF_OK ||
      named_instance == NULL) {
    (void)lf_destroy(&instance);
    (void)lf_destroy(&named_instance);
    return fail("instance creation failed");
  }
  {
    const lf_load_request load_request = {
        .struct_size = sizeof(load_request),
        .content_data = rom,
        .content_size_bytes = rom_bytes,
        .configuration_id = "sms2-export-ntsc-fm-off",
    };
    if (lf_load(named_instance, &load_request, &load_result) != LF_OK ||
        load_result.loaded != 1U ||
        load_result.content_size_bytes != rom_bytes ||
        load_result.effective_configuration_id == NULL ||
        strcmp(load_result.effective_configuration_id,
               "sms2-export-ntsc-fm-off") != 0) {
      (void)lf_destroy(&instance);
      (void)lf_destroy(&named_instance);
      return fail("named configuration load failed");
    }
  }
  if (lf_destroy(&named_instance) != LF_OK || named_instance != NULL) {
    (void)lf_destroy(&instance);
    return fail("named instance destroy failed");
  }
  load_result = (lf_load_result){.struct_size = sizeof(load_result)};
  {
    const lf_load_request load_request = {
        .struct_size = sizeof(load_request),
        .content_data = rom,
        .content_size_bytes = rom_bytes,
        .configuration_id = NULL,
    };
    if (lf_load(instance, &load_request, &load_result) != LF_OK ||
        load_result.loaded != 1U ||
        load_result.content_size_bytes != rom_bytes ||
        load_result.effective_configuration_id == NULL ||
        strcmp(load_result.effective_configuration_id,
               "sms2-export-ntsc-fm-off") != 0) {
      (void)lf_destroy(&instance);
      return fail("default configuration load failed");
    }
  }
  {
    uint8_t media = OUTPUT_SENTINEL;
    lf_media_info info = {
        .struct_size = sizeof(info),
        .extent_bytes = 1U,
    };
    if (lf_copy_media(instance, &media, sizeof(media), &info) != LF_UNSUPPORTED ||
        media != OUTPUT_SENTINEL || info.extent_bytes != 1U ||
        lf_import_media(instance, "unsupported", &media, sizeof(media)) !=
            LF_UNSUPPORTED) {
      (void)lf_destroy(&instance);
      return fail("unsupported media operation changed the session or output");
    }
  }
  memset(video, OUTPUT_SENTINEL, sizeof(video));
  for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  {
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = video,
        .video_capacity_bytes = VIDEO_REQUIRED_EXTENT - 1U,
        .video_stride_bytes = VIDEO_STRIDE,
        .audio_data = audio,
        .audio_capacity_samples = AUDIO_CAPACITY,
    };
    if (lf_advance(instance, &request, &run_result) != LF_BUFFER_TOO_SMALL ||
        run_result.actual_units != 0U || run_result.cumulative_units != 0U ||
        !buffers_are_sentinel(video, audio)) {
      (void)lf_destroy(&instance);
      return fail("short-buffer preflight was not transactional");
    }
  }
  for (size_t frame = 0U; frame < LF_COGMASTER_SMS_ORACLE_FRAME_COUNT;
       ++frame) {
    memset(video, OUTPUT_SENTINEL, sizeof(video));
    for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
      audio[index] = AUDIO_SENTINEL;
    }
    run_result = (lf_run_result){.struct_size = sizeof(run_result)};
    {
      const lf_run_request request = {
          .struct_size = sizeof(request),
          .work_units = 1U,
          .video_data = video,
          .video_capacity_bytes = VIDEO_CAPACITY,
          .video_stride_bytes = VIDEO_STRIDE,
          .audio_data = audio,
          .audio_capacity_samples = AUDIO_CAPACITY,
      };
      if (lf_advance(instance, &request, &run_result) != LF_OK ||
          run_result.actual_units != 1U || run_result.video_valid != 1U ||
          run_result.audio_valid != 1U ||
          run_result.cumulative_units != (uint64_t)(frame + 1U) ||
          run_result.video_width != VIDEO_WIDTH ||
          run_result.video_height != VIDEO_HEIGHT ||
          run_result.video_stride_bytes != VIDEO_STRIDE ||
          run_result.video_extent_bytes != VIDEO_REQUIRED_EXTENT ||
          run_result.overshoot_units != 0U ||
          run_result.stop_reason != LF_STOP_BUDGET_REACHED ||
          run_result.video_format != LF_VIDEO_RGB24 ||
          run_result.audio_encoding != LF_AUDIO_S16_NATIVE ||
          run_result.audio_layout != LF_AUDIO_INTERLEAVED ||
          run_result.audio_rate_numerator != 48000U ||
          run_result.audio_rate_denominator != 1U ||
          run_result.audio_channels != 1U ||
          (run_result.audio_produced_samples != 801U &&
           run_result.audio_produced_samples != 802U) ||
          !output_canaries_are_intact(video, audio,
                                      run_result.audio_produced_samples) ||
          pcm_samples + run_result.audio_produced_samples >
              AUDIO_SEQUENCE_CAPACITY) {
        (void)lf_destroy(&instance);
        return fail("bounded public frame contract failed");
      }
    }
    for (size_t index = 0U; index < run_result.audio_produced_samples;
         ++index) {
      const uint16_t sample_bits = (uint16_t)audio[index];
      const int sample_value = (int)audio[index];
      canonical_pcm[pcm_samples * 2U] =
          (uint8_t)(sample_bits & UINT16_C(0x00FF));
      canonical_pcm[pcm_samples * 2U + 1U] =
          (uint8_t)(sample_bits >> 8U);
      if (sample_value < audio_min) {
        audio_min = sample_value;
      }
      if (sample_value > audio_max) {
        audio_max = sample_value;
      }
      pcm_samples += 1U;
    }
  }
  if (pcm_samples != LF_COGMASTER_SMS_ORACLE_AUDIO_SAMPLE_COUNT ||
      audio_min >= 0 || audio_max <= 0) {
    (void)lf_destroy(&instance);
    return fail("PCM sample count or audible transition mismatch");
  }
  for (size_t row = 0U; row < VIDEO_HEIGHT; ++row) {
    memcpy(canonical_video + row * VIDEO_WIDTH * 3U,
           video + row * VIDEO_STRIDE, VIDEO_WIDTH * 3U);
  }
  if (video[(size_t)32U * VIDEO_STRIDE + 32U * 3U] != UINT8_C(0xFF) ||
      video[(size_t)32U * VIDEO_STRIDE + 32U * 3U + 1U] != 0U ||
      video[(size_t)32U * VIDEO_STRIDE + 32U * 3U + 2U] != 0U ||
      video[(size_t)32U * VIDEO_STRIDE + 224U * 3U] != 0U ||
      video[(size_t)32U * VIDEO_STRIDE + 224U * 3U + 1U] != UINT8_C(0xFF) ||
      video[(size_t)32U * VIDEO_STRIDE + 224U * 3U + 2U] != 0U) {
    (void)lf_destroy(&instance);
    return fail("color location expectation mismatch");
  }
  if (!lf_sha256_bytes(canonical_video, sizeof(canonical_video),
                       video_digest) ||
      !lf_sha256_bytes(canonical_pcm, pcm_samples * 2U, pcm_digest)) {
    (void)lf_destroy(&instance);
    return fail("output digest calculation failed");
  }
  memcpy(expected_video_digest, lf_cogmaster_sms_oracle_video_sha256,
         sizeof(expected_video_digest));
  memcpy(expected_pcm_digest, lf_cogmaster_sms_oracle_pcm_sha256,
         sizeof(expected_pcm_digest));
  if (mutate_video != 0) {
    expected_video_digest[0] ^= UINT8_C(0x01);
  }
  if (mutate_pcm != 0) {
    expected_pcm_digest[0] ^= UINT8_C(0x01);
  }
  if (!digest_matches(video_digest, expected_video_digest)) {
    (void)lf_destroy(&instance);
    return fail("video SHA-256 mismatch");
  }
  if (!digest_matches(pcm_digest, expected_pcm_digest)) {
    (void)lf_destroy(&instance);
    return fail("PCM SHA-256 mismatch");
  }
  if (mutate_video == 0 && mutate_pcm == 0 && mutate_input == 0) {
    if (!verify_mode_refusal(UINT8_C(0x50), 224U) ||
        !verify_mode_refusal(UINT8_C(0x48), 240U)) {
      (void)lf_destroy(&instance);
      return fail("extended-field refusal or rollback changed session state");
    }
    if (!verify_failed_load_preserves_session(LF_INVALID_ARGUMENT, 0) ||
        !verify_failed_load_preserves_session(LF_LIMIT_EXCEEDED, 1) ||
        !verify_failed_load_preserves_session(LF_UNSUPPORTED, 2)) {
      (void)lf_destroy(&instance);
      return fail("failed load replaced or changed the active session");
    }
  }
  if (!run_input_guest_journey(mutate_input)) {
    (void)lf_destroy(&instance);
    return EXIT_FAILURE;
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail("instance destroy failed");
  }
  (void)printf("cogmaster_sms: frames=%u video=%ux%u audio=%zu samples "
               "pixel_left=ff0000 pixel_right=00ff00 result=pass\n",
               LF_COGMASTER_SMS_ORACLE_FRAME_COUNT,
               run_result.video_width, run_result.video_height, pcm_samples);
  return EXIT_SUCCESS;
}
#endif
