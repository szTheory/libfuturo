#include <assert.h>
#include <inttypes.h>
#include <stdio.h>
#include <string.h>

#include <libfuturo/libfuturo.h>

static const char *status_name(lf_status status) {
  switch (status) {
    case LF_OK: return "LF_OK";
    case LF_INVALID_ARGUMENT: return "LF_INVALID_ARGUMENT";
    case LF_UNSUPPORTED: return "LF_UNSUPPORTED";
    case LF_LIMIT_EXCEEDED: return "LF_LIMIT_EXCEEDED";
    case LF_BUFFER_TOO_SMALL: return "LF_BUFFER_TOO_SMALL";
    case LF_RESOURCE_EXHAUSTED: return "LF_RESOURCE_EXHAUSTED";
  }
  return "unknown status";
}

static void report_status(const char *operation, lf_status actual) {
  (void)fprintf(stderr, "synthetic_tracer: %s failed: %s\n", operation,
                status_name(actual));
}

int main(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_input input = {.struct_size = sizeof(input), .buttons = 0U};
  uint8_t video[4] = {0xAAU, 0xAAU, 0xAAU, 0xAAU};
  int16_t audio[2] = {INT16_C(1234), INT16_C(1234)};
  uint8_t media[4] = {0U, 0U, 0U, 0U};
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = sizeof(video),
      .video_stride_bytes = 2U,
      .audio_data = audio,
      .audio_capacity_samples = sizeof(audio) / sizeof(audio[0]),
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  lf_media_info media_info = {.struct_size = sizeof(media_info)};
  uint32_t input_supported = 0U;
  uint32_t snapshot_supported = 1U;
  lf_status profile_status = lf_get_profile("synthetic-v1", &profile);
  lf_status destroy_status = LF_OK;

  if (profile_status != LF_OK) {
    report_status("profile query expected LF_OK", profile_status);
  }
  assert(profile_status == LF_OK);
  if (profile_status != LF_OK) {
    return 1;
  }

  lf_status status = lf_get_capability("synthetic-v1", LF_CAP_LOGICAL_INPUT,
                                       &input_supported);
  if (status != LF_OK || input_supported != 1U) {
    report_status("logical-input capability", status);
    return 1;
  }
  status = lf_get_capability("synthetic-v1", LF_CAP_SNAPSHOT,
                             &snapshot_supported);
  if (status != LF_UNSUPPORTED || snapshot_supported != 0U) {
    report_status("unsupported snapshot capability", status);
    return 1;
  }
  status = lf_create("synthetic-v1", NULL, &instance);
  if (status != LF_OK || instance == NULL) {
    report_status("instance creation", status);
    goto cleanup;
  }
  status = lf_set_input(instance, &input);
  if (status != LF_OK) {
    report_status("input update", status);
    goto cleanup;
  }
  status = lf_advance(instance, &request, &result);
  if (status != LF_OK) {
    report_status("one-step advance", status);
    goto cleanup;
  }
  status = lf_copy_media(instance, media, sizeof(media), &media_info);
  if (status != LF_OK) {
    report_status("media copy", status);
    goto cleanup;
  }

cleanup:
  destroy_status = lf_destroy(&instance);
  if (destroy_status != LF_OK) {
    report_status("instance destruction", destroy_status);
    return 1;
  }
  if (status != LF_OK) {
    return 1;
  }

  assert(strcmp(profile.profile_id, "synthetic-v1") == 0);
  assert(strcmp(profile.core_id, "synthetic") == 0);
  assert(profile.api_revision == 1U && profile.behavior_revision == 1U);
  assert(profile.input_mask == 3U && profile.max_work_units == 4U);
  assert(profile.max_guest_units == 8U && profile.atomic_quantum_units == 1U);
  assert(profile.max_overshoot_units == 0U);
  assert(result.requested_units == 1U && result.actual_units == 1U);
  assert(result.overshoot_units == 0U && result.sampled_buttons == 0U);
  assert(result.video_valid == 1U && result.audio_valid == 1U);
  assert(result.cumulative_units == 1U);
  assert(result.time_unit == LF_TIME_SYNTHETIC_STEP);
  assert(result.stop_reason == LF_STOP_BUDGET_REACHED);
  assert(result.video_format == LF_VIDEO_GRAY8);
  assert(result.video_width == 2U && result.video_height == 2U);
  assert(result.video_stride_bytes == 2U && result.video_extent_bytes == 4U);
  assert(result.audio_encoding == LF_AUDIO_S16_NATIVE);
  assert(result.audio_layout == LF_AUDIO_INTERLEAVED);
  assert(result.audio_rate_numerator == 8000U);
  assert(result.audio_rate_denominator == 1U && result.audio_channels == 1U);
  assert(result.audio_produced_samples == 2U);
  assert(video[0] == 1U && video[1] == 1U && video[2] == 0U && video[3] == 2U);
  assert(audio[0] == 16 && audio[1] == -16);
  assert(media[0] == 76U && media[1] == 70U && media[2] == 1U && media[3] == 1U);
  assert(strcmp(media_info.identity, "synthetic-media-v1") == 0);
  assert(media_info.extent_bytes == 4U && media_info.guest_generation == 1U);

  (void)printf("%s build=%s steps=%" PRIu64 " video=%u,%u,%u,%u audio=%d,%d media=%u,%u,%u,%u\n",
               profile.profile_id, profile.build_id, result.cumulative_units,
               (unsigned int)video[0], (unsigned int)video[1],
               (unsigned int)video[2], (unsigned int)video[3],
               (int)audio[0], (int)audio[1], (unsigned int)media[0],
               (unsigned int)media[1], (unsigned int)media[2],
               (unsigned int)media[3]);
  return 0;
}
