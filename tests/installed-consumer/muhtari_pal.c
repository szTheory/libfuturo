#include <libfuturo/libfuturo.h>

#include "muhtari_fixture.h"
#include "muhtari_oracle.h"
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
#define NTSC_BATTERY_BYTES ((size_t)34816U)
#define SNAPSHOT_CONTROL_BYTES ((size_t)512U)

static const char k_pal_profile[] = "muhtari-pal-v1";
static const char k_pal_configuration[] = "muhtari-pal-joystick-default";
static const char k_ntsc_profile[] = "muhtari-ntsc-v2";
static const char k_ntsc_configuration[] = "muhtari-ntsc-joystick-default";
static const char k_battery_configuration[] =
    "muhtari-ntsc-battery-diagnostic";
static const char k_battery_identity[] = "muhtari-battery-v1";
static const char k_unknown_configuration[] = "unknown-configuration";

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
         (profile->input_mask &
          LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT) == 0U &&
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

static void print_pal_fixture_identity(const lf_load_request *request) {
  lf_muhtari_oracle_sha256 context;
  uint8_t digest[32];
  char hex_digest[65];
  lf_muhtari_oracle_sha256_init(&context);
  lf_muhtari_oracle_sha256_update(
      &context, (const uint8_t *)request->content_data,
      request->content_size_bytes);
  lf_muhtari_oracle_sha256_finish(&context, digest);
  lf_muhtari_oracle_hex_digest(digest, hex_digest);
  (void)printf("muhtari_api8_pal_fixture_identity: bytes=%zu sha256=%s\n",
               request->content_size_bytes, hex_digest);
}

static int emit_fixture(const char *path) {
  uint8_t fixture[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  const size_t fixture_bytes =
      lf_build_muhtari_fixture(fixture, sizeof(fixture));
  if (path == NULL || path[0] == '\0' ||
      fixture_bytes != sizeof(fixture)) {
    return fail("PAL fixture generation");
  }
  FILE *output = fopen(path, "wb");
  if (output == NULL) {
    return fail("PAL fixture output open");
  }
  const size_t written = fwrite(fixture, 1U, fixture_bytes, output);
  const int close_status = fclose(output);
  if (written != fixture_bytes || close_status != 0) {
    return fail("PAL fixture output write");
  }
  lf_load_request request = {.struct_size = sizeof(request)};
  request.content_data = fixture;
  request.content_size_bytes = fixture_bytes;
  print_pal_fixture_identity(&request);
  return 0;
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
  print_pal_fixture_identity(&request);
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

static int progress_matches(lf_instance *instance, uint64_t cumulative_units) {
  lf_run_request request = {.struct_size = sizeof(request)};
  lf_run_result result = {.struct_size = sizeof(result)};
  return lf_advance(instance, &request, &result) == LF_OK &&
         result.actual_units == 0U &&
         result.cumulative_units == cumulative_units &&
         result.stop_reason == LF_STOP_BUDGET_REACHED;
}

static int advance_pair_sampled_buttons(lf_instance *subject,
                                        lf_instance *control,
                                        size_t frame_index,
                                        uint32_t expected_buttons) {
  uint8_t subject_video[VIDEO_BUFFER_BYTES];
  uint8_t control_video[VIDEO_BUFFER_BYTES];
  int16_t subject_audio[LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY];
  int16_t control_audio[LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY];
  lf_run_request request = {.struct_size = sizeof(request)};
  lf_run_result subject_result = {.struct_size = sizeof(subject_result)};
  lf_run_result control_result = {.struct_size = sizeof(control_result)};
  const size_t expected_video_extent =
      VIDEO_STRIDE * ((size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT - 1U) +
      (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH;
  if (!progress_matches(subject, (uint64_t)frame_index) ||
      !progress_matches(control, (uint64_t)frame_index)) {
    return 0;
  }
  memset(subject_video, OUTPUT_SENTINEL, sizeof(subject_video));
  memset(control_video, OUTPUT_SENTINEL, sizeof(control_video));
  for (size_t at = 0U; at < (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY;
       ++at) {
    subject_audio[at] = AUDIO_SENTINEL;
    control_audio[at] = AUDIO_SENTINEL;
  }
  request.work_units = 1U;
  request.video_capacity_bytes = sizeof(subject_video);
  request.video_stride_bytes = VIDEO_STRIDE;
  request.audio_capacity_samples =
      (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY;
  request.video_data = subject_video;
  request.audio_data = subject_audio;
  if (lf_advance(subject, &request, &subject_result) != LF_OK) {
    return 0;
  }
  request.video_data = control_video;
  request.audio_data = control_audio;
  if (lf_advance(control, &request, &control_result) != LF_OK) {
    return 0;
  }
  return subject_result.actual_units == 1U &&
         control_result.actual_units == 1U &&
         subject_result.cumulative_units == (uint64_t)frame_index + 1U &&
         control_result.cumulative_units == (uint64_t)frame_index + 1U &&
         subject_result.sampled_buttons == expected_buttons &&
         control_result.sampled_buttons == expected_buttons &&
         subject_result.video_valid == 1U &&
         control_result.video_valid == 1U &&
         subject_result.audio_valid == 1U &&
         control_result.audio_valid == 1U &&
         subject_result.video_height == LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT &&
         control_result.video_height == LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT &&
         subject_result.video_extent_bytes == expected_video_extent &&
         control_result.video_extent_bytes == expected_video_extent &&
         subject_result.audio_produced_samples ==
             control_result.audio_produced_samples &&
         subject_result.audio_produced_samples <=
             (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY &&
         memcmp(subject_video, control_video, sizeof(subject_video)) == 0 &&
         memcmp(subject_audio, control_audio, sizeof(subject_audio)) == 0;
}

static int advance_pair_matches(lf_instance *subject, lf_instance *control,
                                size_t frame_index) {
  return advance_pair_sampled_buttons(subject, control, frame_index, 0U);
}

static int buffer_has_sentinel(const uint8_t *buffer, size_t bytes) {
  for (size_t at = 0U; at < bytes; ++at) {
    if (buffer[at] != OUTPUT_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int audio_has_sentinel(const int16_t *buffer, size_t samples) {
  for (size_t at = 0U; at < samples; ++at) {
    if (buffer[at] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int reject_pal_configurations(lf_instance *subject,
                                     lf_instance *control,
                                     const uint8_t *fixture,
                                     size_t frame_index) {
  static const char *const configurations[] = {
      k_unknown_configuration,
      k_ntsc_configuration,
      k_battery_configuration,
  };
  for (size_t index = 0U;
       index < sizeof(configurations) / sizeof(configurations[0]); ++index) {
    lf_load_result result = {.struct_size = sizeof(result)};
    lf_profile profile = {.struct_size = sizeof(profile)};
    const lf_load_request request = {
        .struct_size = sizeof(request),
        .content_data = fixture,
        .content_size_bytes = (size_t)LF_MUHTARI_FIXTURE_TOTAL_BYTES,
        .configuration_id = configurations[index],
    };
    if (lf_get_profile(k_pal_profile, configurations[index], &profile) !=
            LF_UNSUPPORTED ||
        profile.profile_id != NULL ||
        lf_load(subject, &request, &result) != LF_UNSUPPORTED ||
        result.loaded != 1U ||
        result.effective_configuration_id == NULL ||
        strcmp(result.effective_configuration_id, k_pal_configuration) != 0 ||
        !advance_pair_matches(subject, control, frame_index)) {
      return 0;
    }
    frame_index += 1U;
  }
  return 1;
}

static int reject_undersized_video(lf_instance *subject,
                                   lf_instance *control,
                                   size_t frame_index) {
  uint8_t video[VIDEO_BUFFER_BYTES];
  int16_t audio[LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY];
  lf_run_request request = {.struct_size = sizeof(request)};
  lf_run_result result = {.struct_size = sizeof(result)};
  const size_t required_extent =
      VIDEO_STRIDE * ((size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT - 1U) +
      (size_t)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH;
  memset(video, OUTPUT_SENTINEL, sizeof(video));
  for (size_t at = 0U; at < (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY;
       ++at) {
    audio[at] = AUDIO_SENTINEL;
  }
  request.work_units = 1U;
  request.video_data = video;
  request.video_capacity_bytes = required_extent - 1U;
  request.video_stride_bytes = VIDEO_STRIDE;
  request.audio_data = audio;
  request.audio_capacity_samples =
      (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY;
  return lf_advance(subject, &request, &result) == LF_BUFFER_TOO_SMALL &&
         result.actual_units == 0U &&
         result.cumulative_units == (uint64_t)frame_index &&
         buffer_has_sentinel(video, sizeof(video)) &&
         audio_has_sentinel(audio,
                            (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY) &&
         advance_pair_matches(subject, control, frame_index);
}

static int reject_undersized_audio(lf_instance *subject,
                                   lf_instance *control,
                                   size_t frame_index) {
  uint8_t video[VIDEO_BUFFER_BYTES];
  int16_t audio[LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY];
  lf_run_request request = {.struct_size = sizeof(request)};
  lf_run_result result = {.struct_size = sizeof(result)};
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
      (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY - 1U;
  return lf_advance(subject, &request, &result) == LF_BUFFER_TOO_SMALL &&
         result.actual_units == 0U &&
         result.cumulative_units == (uint64_t)frame_index &&
         buffer_has_sentinel(video, sizeof(video)) &&
         audio_has_sentinel(audio,
                            (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY) &&
         advance_pair_matches(subject, control, frame_index);
}

static int reject_pal_snapshots(lf_instance *subject,
                                lf_instance *control,
                                size_t frame_index) {
  uint8_t snapshot[SNAPSHOT_CONTROL_BYTES];
  uint8_t original[SNAPSHOT_CONTROL_BYTES];
  size_t required_bytes = 12345U;
  uint32_t supported = 1U;
  memset(snapshot, OUTPUT_SENTINEL, sizeof(snapshot));
  memcpy(original, snapshot, sizeof(snapshot));
  if (lf_get_capability(k_pal_profile, k_pal_configuration,
                        LF_CAP_SNAPSHOT, &supported) != LF_UNSUPPORTED ||
      supported != 0U ||
      lf_get_snapshot_size(subject, &required_bytes) != LF_UNSUPPORTED ||
      required_bytes != 12345U ||
      lf_capture_snapshot(subject, snapshot, sizeof(snapshot)) !=
          LF_UNSUPPORTED ||
      memcmp(snapshot, original, sizeof(snapshot)) != 0 ||
      !advance_pair_matches(subject, control, frame_index)) {
    return 0;
  }
  frame_index += 1U;
  memset(snapshot, OUTPUT_SENTINEL, sizeof(snapshot));
  memcpy(original, snapshot, sizeof(snapshot));
  if (lf_restore_snapshot(subject, snapshot, sizeof(snapshot)) !=
          LF_UNSUPPORTED ||
      memcmp(snapshot, original, sizeof(snapshot)) != 0 ||
      !advance_pair_matches(subject, control, frame_index)) {
    return 0;
  }
  return 1;
}

static int reject_pal_media_copy(lf_instance *subject, lf_instance *control,
                                 size_t frame_index) {
  uint8_t destination[NTSC_BATTERY_BYTES];
  uint8_t source[NTSC_BATTERY_BYTES];
  uint8_t source_original[NTSC_BATTERY_BYTES];
  lf_media_info info = {
      .struct_size = sizeof(info),
      .identity = k_battery_identity,
      .extent_bytes = 17U,
      .guest_generation = 29U,
  };
  uint32_t supported = 1U;
  lf_status import_status = LF_OK;
  memset(destination, OUTPUT_SENTINEL, sizeof(destination));
  memset(source, OUTPUT_SENTINEL, sizeof(source));
  memcpy(source_original, source, sizeof(source));
  if (lf_get_capability(k_pal_profile, k_pal_configuration,
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &supported) !=
          LF_UNSUPPORTED ||
      supported != 0U) {
    (void)fprintf(stderr, "muhtari_api8_pal_profile: media capability mismatch\n");
    return 0;
  }
  if (lf_copy_media(subject, destination, sizeof(destination), &info) !=
          LF_UNSUPPORTED ||
      !buffer_has_sentinel(destination, sizeof(destination)) ||
      info.identity != k_battery_identity || info.extent_bytes != 17U ||
      info.guest_generation != 29U) {
    (void)fprintf(stderr, "muhtari_api8_pal_profile: media copy refusal mismatch\n");
    return 0;
  }
  if (!advance_pair_matches(subject, control, frame_index)) {
    (void)fprintf(stderr, "muhtari_api8_pal_profile: media copy changed continuation\n");
    return 0;
  }
  frame_index += 1U;
  import_status =
      lf_import_media(subject, k_battery_identity, source, sizeof(source));
  if (import_status != LF_UNSUPPORTED ||
      memcmp(source, source_original, sizeof(source)) != 0) {
    (void)fprintf(stderr,
                  "muhtari_api8_pal_profile: media import refusal mismatch "
                  "status=%d expected=%d source_unchanged=%d\n",
                  (int)import_status, (int)LF_UNSUPPORTED,
                  memcmp(source, source_original, sizeof(source)) == 0);
    return 0;
  }
  if (!advance_pair_matches(subject, control, frame_index)) {
    (void)fprintf(stderr, "muhtari_api8_pal_profile: media import changed continuation\n");
    return 0;
  }
  return 1;
}

static int pal_refusals_preserve_continuation(void) {
  uint8_t subject_fixture[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t control_fixture[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  lf_instance *subject = NULL;
  lf_instance *control = NULL;
  size_t frame_index = 0U;
  const lf_input valid_input = {.struct_size = sizeof(valid_input),
                                .buttons = UINT32_C(0x0001)};
  const lf_input select_input = {
      .struct_size = sizeof(select_input),
      .buttons = LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT,
  };
  const lf_input released_input = {.struct_size = sizeof(released_input),
                                  .buttons = 0U};
  int ok = 0;
  if (!load_pal_fixture(&subject, subject_fixture) ||
      !load_pal_fixture(&control, control_fixture)) {
    goto cleanup;
  }
  if (lf_set_input(subject, &valid_input) != LF_OK ||
      lf_set_input(control, &valid_input) != LF_OK ||
      lf_set_input(subject, &select_input) != LF_INVALID_ARGUMENT ||
      !advance_pair_sampled_buttons(subject, control, frame_index,
                                    valid_input.buttons) ||
      lf_set_input(subject, &released_input) != LF_OK ||
      lf_set_input(control, &released_input) != LF_OK) {
    (void)fprintf(stderr,
                  "muhtari_api8_pal_profile: Select refusal or pending input preservation failed\n");
    goto cleanup;
  }
  frame_index += 1U;
  if (!reject_pal_configurations(subject, control, subject_fixture,
                                 frame_index)) {
    (void)fprintf(stderr, "muhtari_api8_pal_profile: config refusal failed\n");
    goto cleanup;
  }
  frame_index += 3U;
  if (!reject_undersized_video(subject, control, frame_index)) {
    (void)fprintf(stderr, "muhtari_api8_pal_profile: video refusal failed\n");
    goto cleanup;
  }
  frame_index += 1U;
  if (!reject_undersized_audio(subject, control, frame_index)) {
    (void)fprintf(stderr, "muhtari_api8_pal_profile: audio refusal failed\n");
    goto cleanup;
  }
  frame_index += 1U;
  if (!reject_pal_snapshots(subject, control, frame_index)) {
    (void)fprintf(stderr, "muhtari_api8_pal_profile: snapshot refusal failed\n");
    goto cleanup;
  }
  frame_index += 2U;
  if (!reject_pal_media_copy(subject, control, frame_index)) {
    (void)fprintf(stderr, "muhtari_api8_pal_profile: media refusal failed\n");
    goto cleanup;
  }
  ok = 1;
cleanup:
  if (lf_destroy(&subject) != LF_OK || lf_destroy(&control) != LF_OK) {
    ok = 0;
  }
  return ok;
}

static int load_ntsc_fixture(lf_instance **instance, uint8_t *fixture) {
  const size_t fixture_bytes = (size_t)LF_MUHTARI_FIXTURE_TOTAL_BYTES;
  lf_load_request request = {.struct_size = sizeof(request)};
  lf_load_result result = {.struct_size = sizeof(result)};
  if (instance == NULL || fixture == NULL ||
      lf_build_muhtari_fixture(fixture, fixture_bytes) != fixture_bytes ||
      lf_create(k_ntsc_profile, NULL, instance) != LF_OK || *instance == NULL) {
    return 0;
  }
  request.content_data = fixture;
  request.content_size_bytes = fixture_bytes;
  request.configuration_id = k_ntsc_configuration;
  if (lf_load(*instance, &request, &result) != LF_OK || result.loaded != 1U ||
      result.content_size_bytes != fixture_bytes ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id, k_ntsc_configuration) != 0) {
    lf_destroy(instance);
    return 0;
  }
  return 1;
}

static int advance_ntsc_pair(lf_instance *subject, lf_instance *control,
                             size_t frame_index, uint32_t buttons) {
  uint8_t subject_video[VIDEO_BUFFER_BYTES];
  uint8_t control_video[VIDEO_BUFFER_BYTES];
  int16_t subject_audio[LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY];
  int16_t control_audio[LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY];
  lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  lf_run_request request = {.struct_size = sizeof(request)};
  lf_run_result subject_result = {.struct_size = sizeof(subject_result)};
  lf_run_result control_result = {.struct_size = sizeof(control_result)};
  const size_t expected_video_extent =
      VIDEO_STRIDE * (size_t)(242U - 1U) + (size_t)320U;
  if (!progress_matches(subject, (uint64_t)frame_index) ||
      !progress_matches(control, (uint64_t)frame_index) ||
      lf_set_input(subject, &input) != LF_OK ||
      lf_set_input(control, &input) != LF_OK) {
    return 0;
  }
  memset(subject_video, OUTPUT_SENTINEL, sizeof(subject_video));
  memset(control_video, OUTPUT_SENTINEL, sizeof(control_video));
  for (size_t at = 0U; at < (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY;
       ++at) {
    subject_audio[at] = AUDIO_SENTINEL;
    control_audio[at] = AUDIO_SENTINEL;
  }
  request.work_units = 1U;
  request.video_capacity_bytes = sizeof(subject_video);
  request.video_stride_bytes = VIDEO_STRIDE;
  request.audio_capacity_samples =
      (size_t)LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY;
  request.video_data = subject_video;
  request.audio_data = subject_audio;
  if (lf_advance(subject, &request, &subject_result) != LF_OK) {
    return 0;
  }
  request.video_data = control_video;
  request.audio_data = control_audio;
  if (lf_advance(control, &request, &control_result) != LF_OK) {
    return 0;
  }
  return subject_result.actual_units == 1U &&
         control_result.actual_units == 1U &&
         subject_result.cumulative_units == (uint64_t)frame_index + 1U &&
         control_result.cumulative_units == (uint64_t)frame_index + 1U &&
         subject_result.sampled_buttons == buttons &&
         control_result.sampled_buttons == buttons &&
         subject_result.video_valid == 1U &&
         control_result.video_valid == 1U &&
         subject_result.audio_valid == 1U &&
         control_result.audio_valid == 1U &&
         subject_result.video_height == 242U &&
         control_result.video_height == 242U &&
         subject_result.video_extent_bytes == expected_video_extent &&
         control_result.video_extent_bytes == expected_video_extent &&
         subject_result.audio_produced_samples ==
             control_result.audio_produced_samples &&
         subject_result.audio_produced_samples <= 801U &&
         memcmp(subject_video, control_video, sizeof(subject_video)) == 0 &&
         memcmp(subject_audio, control_audio, sizeof(subject_audio)) == 0;
}

static int failed_pal_load_preserves_ntsc_session(void) {
  uint8_t subject_fixture[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t control_fixture[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  lf_instance *subject = NULL;
  lf_instance *control = NULL;
  lf_load_result refused = {.struct_size = sizeof(refused)};
  const lf_load_request pal_request = {
      .struct_size = sizeof(pal_request),
      .content_data = subject_fixture,
      .content_size_bytes = (size_t)LF_MUHTARI_FIXTURE_TOTAL_BYTES,
      .configuration_id = k_pal_configuration,
  };
  int ok = 0;
  if (!load_ntsc_fixture(&subject, subject_fixture) ||
      !load_ntsc_fixture(&control, control_fixture) ||
      !advance_ntsc_pair(subject, control, 0U, UINT32_C(0x0001))) {
    goto cleanup;
  }
  if (lf_load(subject, &pal_request, &refused) != LF_UNSUPPORTED ||
      refused.loaded != 1U ||
      refused.content_size_bytes != (size_t)LF_MUHTARI_FIXTURE_TOTAL_BYTES ||
      refused.effective_configuration_id == NULL ||
      strcmp(refused.effective_configuration_id, k_ntsc_configuration) != 0 ||
      !progress_matches(subject, 1U)) {
    goto cleanup;
  }
  if (!advance_ntsc_pair(subject, control, 1U, UINT32_C(0x0010)) ||
      !advance_ntsc_pair(subject, control, 2U, UINT32_C(0x0000)) ||
      !advance_ntsc_pair(subject, control, 3U, UINT32_C(0x0001))) {
    goto cleanup;
  }
  ok = 1;
cleanup:
  if (lf_destroy(&subject) != LF_OK || lf_destroy(&control) != LF_OK) {
    ok = 0;
  }
  return ok;
}

int main(int argc, char *argv[]) {
  if (argc == 3 && strcmp(argv[1], "--emit-fixture") == 0) {
    return emit_fixture(argv[2]);
  }
  if (argc != 1) {
    return fail("usage: muhtari_api8_pal_consumer [--emit-fixture path]");
  }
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
  if (!pal_refusals_preserve_continuation()) {
    return fail("PAL refusal paths preserve buffers and guest continuation");
  }
  if (!failed_pal_load_preserves_ntsc_session()) {
    return fail("failed PAL load preserves NTSC session continuation");
  }

  (void)printf("muhtari_api8_pal_profile: profile=%s configuration=%s "
               "geometry=320x292 fps=3546894/71051 audio=48000/1x1 "
               "capacity=962 first=960 steady=961/962 input=0x10 "
               "fresh_sessions=2 refusals=config,video,audio,snapshot,media "
               "failed_load=PAL-config ntsc_control_frames=4 "
               "ntsc=%s result=pass\n",
               k_pal_profile, k_pal_configuration, k_ntsc_profile);
  return 0;
}
