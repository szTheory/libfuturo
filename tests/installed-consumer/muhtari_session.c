#define _POSIX_C_SOURCE 200809L

#include <libfuturo/libfuturo.h>

#include "muhtari_fixture.h"
#include "muhtari_oracle.h"

#include <inttypes.h>
#include <stdio.h>
#include <string.h>

#ifndef LIBFUTURO_MUHTARI_SOURCE_REVISION
#define LIBFUTURO_MUHTARI_SOURCE_REVISION "unverified"
#endif

#define VIDEO_WIDTH 320U
#define VIDEO_HEIGHT 242U
#define VIDEO_PADDING 3U
#define VIDEO_STRIDE ((size_t)VIDEO_WIDTH + (size_t)VIDEO_PADDING)
#define VIDEO_BUFFER_BYTES (VIDEO_STRIDE * (size_t)VIDEO_HEIGHT + 7U)
#define AUDIO_BUFFER_SAMPLES 805U
#define OUTPUT_SENTINEL UINT8_C(0xA5)
#define AUDIO_SENTINEL INT16_C(0x5A5A)

static int fail(const char *message) {
  (void)fprintf(stderr, "muhtari_session: %s failed\n", message);
  return 1;
}

static int profile_matches(const lf_profile *profile) {
  return profile->profile_id != NULL &&
         strcmp(profile->profile_id, "muhtari-ntsc-v1") == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "muhtari") == 0 &&
         profile->api_revision == 7U && profile->behavior_revision == 6U &&
         profile->input_mask == UINT32_C(0xF1F1) &&
         profile->max_work_units == 1U &&
         profile->max_guest_units == UINT32_MAX &&
         profile->atomic_quantum_units == 1U &&
         profile->max_overshoot_units == 0U &&
         profile->time_unit == LF_TIME_FRAME &&
         profile->input_sampling == LF_INPUT_AT_ADVANCE_START &&
         profile->video_format == LF_VIDEO_INDEX8 &&
         profile->video_width == VIDEO_WIDTH &&
         profile->video_height == VIDEO_HEIGHT &&
         profile->video_bytes_per_pixel == 1U &&
         profile->frame_rate_numerator == 39375000U &&
         profile->frame_rate_denominator == 656711U &&
         profile->audio_encoding == LF_AUDIO_S16_NATIVE &&
         profile->audio_layout == LF_AUDIO_INTERLEAVED &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U &&
         profile->audio_channels == 1U &&
         profile->max_audio_samples_per_call == 801U &&
         profile->max_content_bytes == 1048704U &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id,
                "muhtari-ntsc-joystick-default") == 0;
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
    if (lf_get_capability("muhtari-ntsc-v1", supported[index], &value) !=
            LF_OK ||
        value != 1U) {
      return 0;
    }
  }
  for (size_t index = 0U;
       index < sizeof(unsupported) / sizeof(unsupported[0]); ++index) {
    value = 1U;
    if (lf_get_capability("muhtari-ntsc-v1", unsupported[index], &value) !=
            LF_UNSUPPORTED ||
        value != 0U) {
      return 0;
    }
  }
  return 1;
}

static int padding_is_untouched(const uint8_t *video) {
  for (size_t row = 0U; row < (size_t)VIDEO_HEIGHT; ++row) {
    for (size_t padding = 0U; padding < (size_t)VIDEO_PADDING; ++padding) {
      if (video[row * VIDEO_STRIDE + (size_t)VIDEO_WIDTH + padding] !=
          OUTPUT_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t at = VIDEO_STRIDE * (size_t)VIDEO_HEIGHT;
       at < VIDEO_BUFFER_BYTES; ++at) {
    if (video[at] != OUTPUT_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int output_tail_is_untouched(const int16_t *audio, size_t produced) {
  for (size_t index = produced; index < (size_t)AUDIO_BUFFER_SAMPLES;
       ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int advance_and_check(lf_instance *instance, uint32_t buttons,
                             uint8_t expected_color, size_t interval_index,
                             uint8_t *video, int16_t *audio,
                             lf_run_result *result) {
  const size_t expected_samples =
      lf_muhtari_oracle_sample_counts[interval_index];
  lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_BUFFER_BYTES,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = (size_t)AUDIO_BUFFER_SAMPLES,
  };
  if (lf_set_input(instance, &input) != LF_OK) {
    return 0;
  }
  memset(video, OUTPUT_SENTINEL, VIDEO_BUFFER_BYTES);
  for (size_t index = 0U; index < (size_t)AUDIO_BUFFER_SAMPLES; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  *result = (lf_run_result){.struct_size = sizeof(*result)};
  {
    const lf_status status = lf_advance(instance, &request, result);
    if (status != LF_OK) {
      (void)fprintf(stderr, "muhtari_session: advance status=%d\n",
                    (int)status);
      return 0;
    }
  }
  if (
      result->requested_units != 1U || result->actual_units != 1U ||
      result->overshoot_units != 0U || result->sampled_buttons != buttons ||
      result->video_valid != 1U || result->audio_valid != 1U ||
      result->cumulative_units != (uint64_t)interval_index + 1U ||
      result->core_ticks_valid != 0U ||
      result->cumulative_core_ticks != 0U || result->video_format != LF_VIDEO_INDEX8 ||
      result->audio_produced_samples != expected_samples ||
      result->video_extent_bytes !=
          (VIDEO_STRIDE * ((size_t)VIDEO_HEIGHT - 1U) + (size_t)VIDEO_WIDTH)) {
    (void)fprintf(stderr,
                  "muhtari_session: progress=%" PRIu64 " actual=%" PRIu32
                  " samples=%zu extent=%zu\n",
                  result->cumulative_units, result->actual_units,
                  result->audio_produced_samples, result->video_extent_bytes);
    return 0;
  }
  if (interval_index == 0U) {
    if (!lf_muhtari_oracle_first_image(video, VIDEO_STRIDE, expected_color)) {
      (void)fprintf(stderr,
                    "muhtari_session: first pixels row0=%02x row223=%02x "
                    "row224={%02x,%02x,%02x,%02x,%02x,%02x,%02x,%02x} "
                    "row225=%02x row241={%02x,%02x} expected=%02x\n",
                    video[0], video[223U * VIDEO_STRIDE],
                    video[224U * VIDEO_STRIDE],
                    video[224U * VIDEO_STRIDE + 45U],
                    video[224U * VIDEO_STRIDE + 46U],
                    video[224U * VIDEO_STRIDE + 47U],
                    video[224U * VIDEO_STRIDE + 59U],
                    video[224U * VIDEO_STRIDE + 60U],
                    video[224U * VIDEO_STRIDE + 61U],
                    video[224U * VIDEO_STRIDE + 319U],
                    video[225U * VIDEO_STRIDE],
                    video[241U * VIDEO_STRIDE],
                    video[241U * VIDEO_STRIDE + 319U], expected_color);
      return 0;
    }
  } else if (!lf_muhtari_oracle_steady_image(video, VIDEO_STRIDE,
                                               expected_color)) {
    (void)fprintf(stderr,
                  "muhtari_session: steady pixels row0=%02x row223=%02x "
                  "row224=%02x expected=%02x\n",
                  video[0], video[223U * VIDEO_STRIDE],
                  video[224U * VIDEO_STRIDE], expected_color);
    return 0;
  }
  {
    char actual_pcm[65];
    if (!lf_muhtari_oracle_pcm_matches(audio, expected_samples,
                                       interval_index, actual_pcm)) {
      (void)fprintf(stderr,
                    "muhtari_session: PCM interval=%zu samples=%zu "
                    "expected=%s actual=%s\n",
                    interval_index + 1U, expected_samples,
                    interval_index < LF_MUHTARI_ORACLE_FRAME_COUNT
                        ? lf_muhtari_oracle_pcm_sha256[interval_index]
                        : "out-of-range",
                    actual_pcm);
      return 0;
    }
  }
  if (!padding_is_untouched(video) ||
      !output_tail_is_untouched(audio, expected_samples) ||
      !lf_muhtari_oracle_audio_non_silent(audio, expected_samples)) {
    (void)fprintf(stderr,
                  "muhtari_session: output guards/non-silence padding=%d "
                  "tail=%d audio0=%d\n",
                  padding_is_untouched(video),
                  output_tail_is_untouched(audio, expected_samples),
                  (int)audio[0]);
    return 0;
  }
  return 1;
}

static int run_session(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  uint8_t content[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t video[VIDEO_BUFFER_BYTES];
  uint8_t first_video_copy[VIDEO_BUFFER_BYTES];
  int16_t audio[AUDIO_BUFFER_SAMPLES];
  int16_t first_audio_copy[LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES];
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  lf_run_result first_result = {.struct_size = sizeof(first_result)};
  lf_run_result zero_result = {.struct_size = sizeof(zero_result)};
  lf_run_result steady_result = {.struct_size = sizeof(steady_result)};
  lf_run_result control_result = {.struct_size = sizeof(control_result)};
  const size_t content_bytes =
      lf_build_muhtari_fixture(content, sizeof(content));
  int result = 1;

  if (!lf_muhtari_oracle_sha256_self_check()) {
    (void)fail("test-only SHA-256 matches the published abc vector");
    goto cleanup;
  }
  if (lf_get_profile("muhtari-ntsc-v1", &profile) != LF_OK ||
      !profile_matches(&profile)) {
    (void)fail("profile metadata matches the selected NTSC contract");
    goto cleanup;
  }
  if (!capabilities_match()) {
    (void)fail("profile capabilities match the implemented boundary");
    goto cleanup;
  }
  if (content_bytes != sizeof(content) ||
      lf_create("muhtari-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    (void)fail("fixture build and instance creation");
    goto cleanup;
  }
  if (lf_load(instance,
              &(lf_load_request){
                  .struct_size = sizeof(lf_load_request),
                  .content_data = content,
                  .content_size_bytes = content_bytes,
                  .configuration_id = "muhtari-ntsc-joystick-default",
              },
              &loaded) != LF_OK ||
      loaded.loaded != 1U || loaded.content_size_bytes != content_bytes ||
      loaded.effective_configuration_id == NULL ||
      strcmp(loaded.effective_configuration_id,
             "muhtari-ntsc-joystick-default") != 0) {
    (void)fail("owned A78 diagnostic load");
    goto cleanup;
  }

  if (!advance_and_check(instance, UINT32_C(0x0001),
                         LF_MUHTARI_ORACLE_PORT0_FIRE_COLOR, 0U, video, audio,
                         &first_result)) {
    (void)fail("first partial port-0 session and 54-sample audio interval");
    goto cleanup;
  }
  memcpy(first_video_copy, video, sizeof(video));
  memcpy(first_audio_copy, audio, sizeof(first_audio_copy));

  {
    lf_input input = {.struct_size = sizeof(input), .buttons = UINT32_C(0x0100)};
    lf_run_request zero_request = {.struct_size = sizeof(zero_request),
                                   .work_units = 0U};
    if (lf_set_input(instance, &input) != LF_OK ||
        lf_advance(instance, &zero_request, &zero_result) != LF_OK ||
        zero_result.cumulative_units != 1U || zero_result.actual_units != 0U) {
      (void)fail("input change queues without advancing guest work");
      goto cleanup;
    }
  }
  if (!advance_and_check(instance, UINT32_C(0x0100),
                         LF_MUHTARI_ORACLE_PORT1_FIRE_COLOR, 1U, video, audio,
                         &steady_result) ||
      memcmp(first_video_copy +
                 (size_t)(LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW + 1U) *
                     VIDEO_STRIDE,
             video + (size_t)(LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW + 1U) *
                         VIDEO_STRIDE,
             (size_t)VIDEO_WIDTH) == 0 ||
      first_video_copy[(size_t)(LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW + 1U) *
                       VIDEO_STRIDE] != LF_MUHTARI_ORACLE_PORT0_FIRE_COLOR ||
      first_audio_copy[0] == AUDIO_SENTINEL) {
    (void)fail("changed port-1 input advances a complete steady frame");
    goto cleanup;
  }

  if (!advance_and_check(instance, 0U,
                         LF_MUHTARI_ORACLE_RELEASED_COLOR, 2U, video, audio,
                         &control_result) ||
      !advance_and_check(instance, UINT32_C(0x0101),
                         LF_MUHTARI_ORACLE_BOTH_FIRE_COLOR, 3U, video, audio,
                         &control_result)) {
    (void)fail("released and both-fire inputs have distinct guest output");
    goto cleanup;
  }

  {
    static const struct {
      uint32_t input;
      uint8_t color;
    } direction_cases[] = {
        {UINT32_C(0x0010), LF_MUHTARI_ORACLE_PORT0_UP_COLOR},
        {UINT32_C(0x0020), LF_MUHTARI_ORACLE_PORT0_DOWN_COLOR},
        {UINT32_C(0x0040), LF_MUHTARI_ORACLE_PORT0_LEFT_COLOR},
        {UINT32_C(0x0080), LF_MUHTARI_ORACLE_PORT0_RIGHT_COLOR},
        {UINT32_C(0x1000), LF_MUHTARI_ORACLE_PORT1_UP_COLOR},
        {UINT32_C(0x2000), LF_MUHTARI_ORACLE_PORT1_DOWN_COLOR},
        {UINT32_C(0x4000), LF_MUHTARI_ORACLE_PORT1_LEFT_COLOR},
        {UINT32_C(0x8000), LF_MUHTARI_ORACLE_PORT1_RIGHT_COLOR},
    };
    for (size_t index = 0U;
         index < sizeof(direction_cases) / sizeof(direction_cases[0]);
         ++index) {
      const size_t interval_index = index + 4U;
      if (!advance_and_check(instance, direction_cases[index].input,
                             direction_cases[index].color, interval_index,
                             video, audio, &control_result)) {
        (void)fail("each direction on both ports reaches distinct guest output");
        goto cleanup;
      }
    }
  }

  if (!advance_and_check(instance, UINT32_C(0x2010),
                         LF_MUHTARI_ORACLE_PORT0_UP_COLOR, 12U, video, audio,
                         &control_result) ||
      !advance_and_check(instance, UINT32_C(0x2010),
                         LF_MUHTARI_ORACLE_PORT0_UP_COLOR, 13U, video, audio,
                         &control_result) ||
      !advance_and_check(instance, UINT32_C(0x8000),
                         LF_MUHTARI_ORACLE_PORT1_RIGHT_COLOR, 14U, video,
                         audio, &control_result)) {
    (void)fail("mixed inputs, repeated held input, and later change have distinct output");
    goto cleanup;
  }
  if (!lf_muhtari_oracle_first_image(first_video_copy, VIDEO_STRIDE,
                                     LF_MUHTARI_ORACLE_PORT0_FIRE_COLOR) ||
      !lf_muhtari_oracle_pcm_matches(first_audio_copy,
                                     LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES,
                                     0U, (char[65]){0})) {
    (void)fail("retained first-call outputs remain valid through later frames");
    goto cleanup;
  }

  result = 0;
cleanup:
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    (void)fail("instance destruction clears caller ownership");
    result = 1;
  }
  if (result == 0 &&
      (!lf_muhtari_oracle_first_image(first_video_copy, VIDEO_STRIDE,
                                      LF_MUHTARI_ORACLE_PORT0_FIRE_COLOR) ||
       !lf_muhtari_oracle_pcm_matches(first_audio_copy,
                                      LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES,
                                      0U, (char[65]){0}))) {
    (void)fail("retained caller-owned outputs survive instance destruction");
    result = 1;
  }
  if (result == 0) {
    (void)printf("muhtari_session: source=%s profile=muhtari-ntsc-v1 "
                 "fixture=owned-a78-linear-16k ports=two "
                 "first_samples=54 steady_samples=801 raw_video=INDEX8 "
                 "non_silent_audio=pass result=pass\n",
                 LIBFUTURO_MUHTARI_SOURCE_REVISION);
  }
  return result;
}

static int emit_fixture(const char *path) {
  uint8_t content[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  const size_t content_bytes =
      lf_build_muhtari_fixture(content, sizeof(content));
  FILE *output = NULL;
  size_t written = 0U;
  int close_failed = 0;
  if (path == NULL || path[0] == '\0' || content_bytes != sizeof(content)) {
    return fail("fixture output path");
  }
  output = fopen(path, "wb");
  if (output == NULL) {
    return fail("fixture output open");
  }
  written = fwrite(content, 1U, content_bytes, output);
  close_failed = fclose(output) != 0;
  if (written != content_bytes || close_failed != 0) {
    return fail("fixture output write");
  }
  (void)printf("muhtari_fixture: bytes=%zu source=project-authored-C-generator "
               "license=Apache-2.0 output=build-only result=pass\n",
               content_bytes);
  return 0;
}

int main(int argc, char **argv) {
  if (argc == 3 && strcmp(argv[1], "--emit-fixture") == 0) {
    return emit_fixture(argv[2]);
  }
  if (argc != 1) {
    (void)fprintf(stderr, "usage: muhtari_session [--emit-fixture build-path]\n");
    return 2;
  }
  return run_session();
}
