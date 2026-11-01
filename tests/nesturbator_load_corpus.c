#include <libfuturo/libfuturo.h>

#include "nesturbator_load_cases.h"
#include "nesturbator_load_support.h"
#include "nesturbator_save_fixture.h"
#include "nesturbator_save_oracle.h"

#include <inttypes.h>
#include <limits.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef LIBFUTURO_NESTURBATOR_SOURCE_REVISION
#error "The selected Nesturbator source revision must be compiled into the consumer"
#endif

#define LOAD_GUARD_BYTES 32U
#define LOAD_VIDEO_WIDTH 256U
#define LOAD_VIDEO_HEIGHT 240U
#define LOAD_VIDEO_STRIDE 772U
#define LOAD_VIDEO_CAPACITY ((size_t)LOAD_VIDEO_STRIDE * LOAD_VIDEO_HEIGHT)
#define LOAD_VIDEO_EXTENT +  ((size_t)(LOAD_VIDEO_HEIGHT - 1U) * LOAD_VIDEO_STRIDE + +   (size_t)LOAD_VIDEO_WIDTH * 3U)
#define LOAD_AUDIO_CAPACITY 799U
#define LOAD_AUDIO_STORAGE_BYTES +  ((size_t)LOAD_AUDIO_CAPACITY * sizeof(int16_t))
#define LOAD_PROFILE_ID "nesturbator-ntsc-v1"

typedef struct guarded_request {
  uint8_t before[LOAD_GUARD_BYTES];
  lf_load_request value;
  uint8_t after[LOAD_GUARD_BYTES];
} guarded_request;

typedef struct guarded_result {
  uint8_t before[LOAD_GUARD_BYTES];
  lf_load_result value;
  uint8_t after[LOAD_GUARD_BYTES];
} guarded_result;

typedef struct media_observation {
  uint8_t bytes[LF_SAVE_ORACLE_EXTENT_BYTES];
  char identity[LF_SAVE_ORACLE_MEDIA_IDENTITY_CAPACITY];
  size_t extent_bytes;
  uint64_t generation;
} media_observation;

static const char *load_status_name(lf_status status) {
  switch (status) {
    case LF_OK:
      return "LF_OK";
    case LF_INVALID_ARGUMENT:
      return "LF_INVALID_ARGUMENT";
    case LF_UNSUPPORTED:
      return "LF_UNSUPPORTED";
    case LF_LIMIT_EXCEEDED:
      return "LF_LIMIT_EXCEEDED";
    case LF_BUFFER_TOO_SMALL:
      return "LF_BUFFER_TOO_SMALL";
    case LF_RESOURCE_EXHAUSTED:
      return "LF_RESOURCE_EXHAUSTED";
  }
  return "LF_UNKNOWN";
}

static int load_same_profile(const lf_profile *left,
                             const lf_profile *right) {
  return left != NULL && right != NULL &&
         left->api_revision == right->api_revision &&
         left->behavior_revision == right->behavior_revision &&
         left->input_mask == right->input_mask &&
         left->max_work_units == right->max_work_units &&
         left->max_guest_units == right->max_guest_units &&
         left->atomic_quantum_units == right->atomic_quantum_units &&
         left->max_overshoot_units == right->max_overshoot_units &&
         left->time_unit == right->time_unit &&
         left->input_sampling == right->input_sampling &&
         left->video_format == right->video_format &&
         left->audio_encoding == right->audio_encoding &&
         left->audio_layout == right->audio_layout &&
         left->video_width == right->video_width &&
         left->video_height == right->video_height &&
         left->video_bytes_per_pixel == right->video_bytes_per_pixel &&
         left->audio_rate_numerator == right->audio_rate_numerator &&
         left->audio_rate_denominator == right->audio_rate_denominator &&
         left->audio_channels == right->audio_channels &&
         left->min_video_stride_bytes == right->min_video_stride_bytes &&
         left->max_audio_samples_per_call == right->max_audio_samples_per_call &&
         left->media_extent_bytes == right->media_extent_bytes &&
         left->max_content_bytes == right->max_content_bytes &&
         left->profile_id != NULL && right->profile_id != NULL &&
         strcmp(left->profile_id, right->profile_id) == 0 &&
         left->core_id != NULL && right->core_id != NULL &&
         strcmp(left->core_id, right->core_id) == 0 &&
         left->build_id != NULL && right->build_id != NULL &&
         strcmp(left->build_id, right->build_id) == 0 &&
         left->effective_configuration_id != NULL &&
         right->effective_configuration_id != NULL &&
         strcmp(left->effective_configuration_id,
                right->effective_configuration_id) == 0;
}

static int load_snapshot_profile(lf_profile *profile) {
  if (profile == NULL) {
    return 0;
  }
  memset(profile, 0, sizeof(*profile));
  profile->struct_size = sizeof(*profile);
  return lf_get_profile(LOAD_PROFILE_ID, profile) == LF_OK &&
         profile->profile_id != NULL && profile->core_id != NULL &&
         profile->build_id != NULL &&
         profile->effective_configuration_id != NULL;
}

static int load_copy_media(lf_instance *instance,
                           media_observation *observation) {
  lf_media_info information = {.struct_size = sizeof(information)};
  lf_status status = LF_INVALID_ARGUMENT;

  if (instance == NULL || observation == NULL) {
    return 0;
  }
  memset(observation, 0, sizeof(*observation));
  status = lf_copy_media(instance, observation->bytes,
                         sizeof(observation->bytes), &information);
  if (status != LF_OK || information.identity == NULL ||
      information.extent_bytes != sizeof(observation->bytes) ||
      information.guest_generation == 0U ||
      strlen(information.identity) >= sizeof(observation->identity)) {
    return 0;
  }
  memcpy(observation->identity, information.identity,
         strlen(information.identity) + 1U);
  observation->extent_bytes = information.extent_bytes;
  observation->generation = information.guest_generation;
  return 1;
}

static int load_media_equal(const media_observation *left,
                            const media_observation *right) {
  return left != NULL && right != NULL &&
         left->extent_bytes == right->extent_bytes &&
         left->generation == right->generation &&
         strcmp(left->identity, right->identity) == 0 &&
         memcmp(left->bytes, right->bytes, sizeof(left->bytes)) == 0;
}

static int load_result_is_active(const lf_load_result *result,
                                 size_t fixture_extent) {
  return result != NULL && result->struct_size == sizeof(*result) &&
         result->loaded == 1U &&
         result->content_size_bytes == fixture_extent &&
         result->effective_configuration_id != NULL &&
         strcmp(result->effective_configuration_id,
                LF_SAVE_ORACLE_CONFIGURATION_IDENTITY) == 0;
}

static int load_result_is_unloaded(const lf_load_result *result) {
  return result != NULL && result->struct_size == sizeof(*result) &&
         result->loaded == 0U && result->content_size_bytes == 0U &&
         result->effective_configuration_id == NULL;
}

static uint64_t load_hash_bytes(const uint8_t *bytes, size_t extent) {
  uint64_t hash = UINT64_C(14695981039346656037);
  size_t index = 0U;
  for (index = 0U; index < extent; ++index) {
    hash ^= bytes[index];
    hash *= UINT64_C(1099511628211);
  }
  return hash;
}

static int load_tracker_create(load_allocation_tracker *tracker,
                               lf_instance **instance) {
  const lf_create_options options = {
      .struct_size = sizeof(options),
      .allocate = load_tracked_allocate,
      .deallocate = load_tracked_deallocate,
      .allocator_context = tracker,
  };
  if (tracker == NULL || instance == NULL) {
    return 0;
  }
  *instance = NULL;
  return lf_create(LOAD_PROFILE_ID, &options, instance) == LF_OK &&
         *instance != NULL;
}

static int load_instance_fixture(lf_instance *instance,
                                 const uint8_t *fixture,
                                 size_t fixture_extent,
                                 lf_load_result *result) {
  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = fixture,
      .content_size_bytes = fixture_extent,
      .configuration_id = NULL,
  };
  if (result == NULL) {
    return 0;
  }
  memset(result, 0, sizeof(*result));
  result->struct_size = sizeof(*result);
  return lf_load(instance, &request, result) == LF_OK &&
         load_result_is_active(result, fixture_extent);
}

static int load_run_result_equal(const lf_run_result *left,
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

static int load_has_byte_guard(const uint8_t *storage, size_t payload_bytes,
                               uint8_t expected) {
  size_t index = 0U;
  if (storage == NULL) {
    return 0;
  }
  for (index = 0U; index < LOAD_GUARD_BYTES; ++index) {
    if (storage[index] != expected ||
        storage[LOAD_GUARD_BYTES + payload_bytes + index] != expected) {
      return 0;
    }
  }
  return 1;
}

static int load_advance_pair_frame(lf_instance *subject,
                                   lf_instance *control,
                                   uint32_t buttons,
                                   int set_pending_input,
                                   uint32_t expected_buttons,
                                   unsigned int continuation_index,
                                   const char *case_id) {
  _Alignas(max_align_t)
      uint8_t subject_video[LOAD_GUARD_BYTES + LOAD_VIDEO_CAPACITY +
                            LOAD_GUARD_BYTES];
  _Alignas(max_align_t)
      uint8_t control_video[LOAD_GUARD_BYTES + LOAD_VIDEO_CAPACITY +
                            LOAD_GUARD_BYTES];
  _Alignas(max_align_t)
      uint8_t subject_audio[LOAD_GUARD_BYTES + LOAD_AUDIO_STORAGE_BYTES +
                            LOAD_GUARD_BYTES];
  _Alignas(max_align_t)
      uint8_t control_audio[LOAD_GUARD_BYTES + LOAD_AUDIO_STORAGE_BYTES +
                            LOAD_GUARD_BYTES];
  lf_run_request subject_request = {
      .struct_size = sizeof(subject_request),
      .work_units = 1U,
      .video_data = subject_video + LOAD_GUARD_BYTES,
      .video_capacity_bytes = LOAD_VIDEO_CAPACITY,
      .video_stride_bytes = LOAD_VIDEO_STRIDE,
      .audio_data = (int16_t *)(void *)(subject_audio + LOAD_GUARD_BYTES),
      .audio_capacity_samples = LOAD_AUDIO_CAPACITY,
  };
  lf_run_request control_request = subject_request;
  lf_run_result subject_result = {.struct_size = sizeof(subject_result)};
  lf_run_result control_result = {.struct_size = sizeof(control_result)};
  media_observation subject_media;
  media_observation control_media;
  const lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  lf_status subject_status = LF_INVALID_ARGUMENT;
  lf_status control_status = LF_INVALID_ARGUMENT;
  int ok = 0;

  control_request.video_data = control_video + LOAD_GUARD_BYTES;
  control_request.audio_data =
      (int16_t *)(void *)(control_audio + LOAD_GUARD_BYTES);
  memset(subject_video, 0xa5, sizeof(subject_video));
  memset(control_video, 0xa5, sizeof(control_video));
  memset(subject_audio, 0xa5, sizeof(subject_audio));
  memset(control_audio, 0xa5, sizeof(control_audio));

  if (set_pending_input != 0 &&
      (lf_set_input(subject, &input) != LF_OK ||
       lf_set_input(control, &input) != LF_OK)) {
    (void)fprintf(stderr,
                  "load_corpus: input_setup case=%s frame=%u\n",
                  case_id, continuation_index);
    return 0;
  }
  subject_status = lf_advance(subject, &subject_request, &subject_result);
  control_status = lf_advance(control, &control_request, &control_result);
  if (subject_status != LF_OK || control_status != LF_OK ||
      subject_result.actual_units != 1U ||
      subject_result.overshoot_units != 0U ||
      subject_result.core_ticks_valid != 1U ||
      subject_result.video_valid != 1U ||
      subject_result.audio_valid != 1U ||
      subject_result.video_extent_bytes != LOAD_VIDEO_EXTENT ||
      subject_result.audio_produced_samples < 798U ||
      subject_result.audio_produced_samples > LOAD_AUDIO_CAPACITY ||
      subject_result.sampled_buttons != expected_buttons ||
      !load_run_result_equal(&subject_result, &control_result) ||
      memcmp(subject_video, control_video, sizeof(subject_video)) != 0 ||
      memcmp(subject_audio, control_audio, sizeof(subject_audio)) != 0 ||
      !load_has_byte_guard(subject_video, LOAD_VIDEO_CAPACITY, 0xa5U) ||
      !load_has_byte_guard(control_video, LOAD_VIDEO_CAPACITY, 0xa5U) ||
      !load_has_byte_guard(subject_audio, LOAD_AUDIO_STORAGE_BYTES, 0xa5U) ||
      !load_has_byte_guard(control_audio, LOAD_AUDIO_STORAGE_BYTES, 0xa5U) ||
      !load_copy_media(subject, &subject_media) ||
      !load_copy_media(control, &control_media) ||
      !load_media_equal(&subject_media, &control_media)) {
    (void)fprintf(stderr,
                  "load_corpus: continuation_mismatch case=%s frame=%u\n",
                  case_id, continuation_index);
    return 0;
  }
  if (continuation_index >= 1U &&
      !lf_save_oracle_matches(subject_media.bytes,
                              subject_media.extent_bytes,
                              (uint8_t)(LF_SAVE_ORACLE_COMMITTED_BYTE +
                                        continuation_index))) {
    (void)fprintf(stderr,
                  "load_corpus: save_oracle_mismatch case=%s frame=%u\n",
                  case_id, continuation_index);
    return 0;
  }
  ok = 1;
  return ok;
}

static int load_check_unloaded_refusal(
    const uint8_t *fixture, size_t fixture_extent,
    const lf_load_case *load_case) {
  load_allocation_tracker tracker = {0};
  lf_instance *instance = NULL;
  _Alignas(max_align_t)
      uint8_t content[LOAD_GUARD_BYTES +
                      LF_NESTURBATOR_SAVE_FIXTURE_TOTAL_BYTES +
                      LOAD_GUARD_BYTES];
  guarded_result result;
  uint8_t video[LOAD_VIDEO_EXTENT];
  int16_t audio[LOAD_AUDIO_CAPACITY];
  lf_run_request run_request = {
      .struct_size = sizeof(run_request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = sizeof(video),
      .video_stride_bytes = LOAD_VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = LOAD_AUDIO_CAPACITY,
  };
  lf_run_result run_result = {.struct_size = sizeof(run_result)};
  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = content + LOAD_GUARD_BYTES,
      .content_size_bytes = fixture_extent,
      .configuration_id = load_case->configuration_id,
  };
  lf_status status = LF_INVALID_ARGUMENT;
  int ok = 0;

  if (fixture == NULL || load_case == NULL ||
      fixture_extent > LF_NESTURBATOR_SAVE_FIXTURE_TOTAL_BYTES ||
      !load_tracker_create(&tracker, &instance)) {
    (void)fprintf(stderr, "load_corpus: unloaded_setup_failed case=%s\n",
                  load_case == NULL ? "<null>" : load_case->id);
    goto cleanup;
  }
  memset(content, 0xa5, sizeof(content));
  memcpy(content + LOAD_GUARD_BYTES, fixture, fixture_extent);
  memcpy(content + LOAD_GUARD_BYTES, load_case->header,
         sizeof(load_case->header));
  memset(&result, 0xa5, sizeof(result));
  result.value.struct_size = sizeof(result.value);
  memset(video, 0x5a, sizeof(video));
  memset(audio, 0x5a, sizeof(audio));
  status = lf_load(instance, &request, &result.value);
  if (status != load_case->expected_status ||
      !load_result_is_unloaded(&result.value) ||
      !load_has_byte_guard(content, fixture_extent, 0xa5U)) {
    (void)fprintf(stderr,
                  "load_corpus: unloaded_refusal case=%s expected=%s actual=%s\n",
                  load_case->id, load_status_name(load_case->expected_status),
                  load_status_name(status));
    goto cleanup;
  }
  {
    uint8_t video_before[sizeof(video)];
    int16_t audio_before[LOAD_AUDIO_CAPACITY];
    memcpy(video_before, video, sizeof(video));
    memcpy(audio_before, audio, sizeof(audio));
    if (lf_advance(instance, &run_request, &run_result) !=
            LF_INVALID_ARGUMENT ||
        memcmp(video, video_before, sizeof(video)) != 0 ||
        memcmp(audio, audio_before, sizeof(audio)) != 0) {
      (void)fprintf(stderr,
                    "load_corpus: unloaded_advance_changed_output case=%s\n",
                    load_case->id);
      goto cleanup;
    }
  }
  ok = 1;

cleanup:
  if (instance != NULL && lf_destroy(&instance) != LF_OK) {
    ok = 0;
  }
  if (!load_tracker_balanced(&tracker)) {
    (void)fprintf(stderr,
                  "load_corpus: unloaded_cleanup case=%s live=%zu bytes=%zu\n",
                  load_case == NULL ? "<null>" : load_case->id,
                  tracker.live, tracker.live_bytes);
    ok = 0;
  }
  return ok;
}

static int load_check_loaded_refusal(const uint8_t *fixture,
                                     size_t fixture_extent,
                                     const lf_load_case *load_case) {
  load_allocation_tracker subject_tracker = {0};
  load_allocation_tracker control_tracker = {0};
  load_allocation_tracker subject_before;
  lf_instance *subject = NULL;
  lf_instance *control = NULL;
  _Alignas(max_align_t)
      uint8_t candidate[LOAD_GUARD_BYTES +
                        LF_NESTURBATOR_SAVE_FIXTURE_TOTAL_BYTES +
                        LOAD_GUARD_BYTES];
  uint8_t configuration[LOAD_GUARD_BYTES +
                        LF_SAVE_ORACLE_CONFIGURATION_IDENTITY_CAPACITY +
                        LOAD_GUARD_BYTES];
  guarded_request request;
  guarded_request request_before;
  guarded_result result;
  guarded_result result_before;
  lf_load_result initial_subject = {.struct_size = sizeof(initial_subject)};
  lf_load_result initial_control = {.struct_size = sizeof(initial_control)};
  lf_profile profile_before;
  lf_profile profile_after;
  media_observation media_before;
  media_observation subject_media;
  media_observation control_media;
  lf_status status = LF_INVALID_ARGUMENT;
  size_t index = 0U;
  uint64_t candidate_hash_before = 0U;
  char configuration_before[sizeof(configuration)];
  int ok = 0;

  if (fixture == NULL || load_case == NULL ||
      fixture_extent != LF_NESTURBATOR_SAVE_FIXTURE_TOTAL_BYTES ||
      !lf_nesturbator_save_fixture_sha256(fixture, fixture_extent,
                                          (uint8_t[32]){0}) ||
      !load_tracker_create(&subject_tracker, &subject) ||
      !load_tracker_create(&control_tracker, &control) ||
      !load_instance_fixture(subject, fixture, fixture_extent,
                             &initial_subject) ||
      !load_instance_fixture(control, fixture, fixture_extent,
                             &initial_control)) {
    (void)fprintf(stderr, "load_corpus: loaded_setup_failed case=%s\n",
                  load_case == NULL ? "<null>" : load_case->id);
    goto cleanup;
  }
  for (index = 0U; index < 3U; ++index) {
    const uint32_t buttons = index == 1U ? 1U : 0U;
    if (!load_advance_pair_frame(subject, control, buttons, 1,
                                 buttons, 0U,
                                 load_case->id)) {
      goto cleanup;
    }
  }
  if (!load_copy_media(subject, &media_before) ||
      !load_copy_media(control, &control_media) ||
      !load_media_equal(&media_before, &control_media) ||
      !lf_save_oracle_matches(media_before.bytes, media_before.extent_bytes,
                              LF_SAVE_ORACLE_COMMITTED_BYTE) ||
      !load_snapshot_profile(&profile_before) ||
      media_before.generation == 0U) {
    (void)fprintf(stderr, "load_corpus: loaded_baseline_failed case=%s\n",
                  load_case->id);
    goto cleanup;
  }
  if (lf_set_input(subject, &(lf_input){
                       .struct_size = sizeof(lf_input),
                       .buttons = UINT32_C(0x0001),
                   }) != LF_OK ||
      lf_set_input(control, &(lf_input){
                       .struct_size = sizeof(lf_input),
                       .buttons = UINT32_C(0x0001),
                   }) != LF_OK) {
    goto cleanup;
  }
  memset(candidate, 0xa5, sizeof(candidate));
  memcpy(candidate + LOAD_GUARD_BYTES, fixture, fixture_extent);
  memcpy(candidate + LOAD_GUARD_BYTES, load_case->header,
         sizeof(load_case->header));
  memset(configuration, 0xa5, sizeof(configuration));
  memcpy(configuration + LOAD_GUARD_BYTES,
         LF_SAVE_ORACLE_CONFIGURATION_IDENTITY,
         sizeof(LF_SAVE_ORACLE_CONFIGURATION_IDENTITY));
  memset(&request, 0xa5, sizeof(request));
  request.value.struct_size = sizeof(request.value);
  request.value.content_data = candidate + LOAD_GUARD_BYTES;
  request.value.content_size_bytes = load_case->actual_extent;
  request.value.configuration_id =
      (const char *)(const void *)(configuration + LOAD_GUARD_BYTES);
  memcpy(&request_before, &request, sizeof(request));
  memcpy(configuration_before, configuration, sizeof(configuration));
  candidate_hash_before =
      load_hash_bytes(candidate + LOAD_GUARD_BYTES, fixture_extent);
  memset(&result, 0xa5, sizeof(result));
  result.value.struct_size = sizeof(result.value);
  result.value.loaded = UINT32_MAX;
  result.value.content_size_bytes = SIZE_MAX;
  result.value.effective_configuration_id = "sentinel";
  memcpy(&result_before, &result, sizeof(result));
  subject_before = subject_tracker;
  status = lf_load(subject, &request.value, &result.value);
  if (status != load_case->expected_status ||
      !load_result_is_active(&result.value, fixture_extent)) {
    (void)fprintf(stderr,
                  "load_corpus: loaded_refusal case=%s expected=%s actual=%s\n",
                  load_case->id, load_status_name(load_case->expected_status),
                  load_status_name(status));
    goto cleanup;
  }
  for (index = 0U; index < LOAD_GUARD_BYTES; ++index) {
    if (request.before[index] != 0xa5U || request.after[index] != 0xa5U ||
        result.before[index] != 0xa5U || result.after[index] != 0xa5U ||
        configuration[index] != 0xa5U ||
        configuration[sizeof(configuration) - LOAD_GUARD_BYTES + index] !=
            0xa5U) {
      (void)fprintf(stderr, "load_corpus: record_canary case=%s\n",
                    load_case->id);
      goto cleanup;
    }
  }
  if (memcmp(configuration, configuration_before,
             sizeof(configuration)) != 0 ||
      memcmp(&request, &request_before, sizeof(request)) != 0 ||
      load_hash_bytes(candidate + LOAD_GUARD_BYTES, fixture_extent) !=
          candidate_hash_before ||
      !load_has_byte_guard(candidate, fixture_extent, 0xa5U) ||
      !load_snapshot_profile(&profile_after) ||
      !load_same_profile(&profile_before, &profile_after) ||
      !load_copy_media(subject, &subject_media) ||
      !load_copy_media(control, &control_media) ||
      !load_media_equal(&media_before, &subject_media) ||
      !load_media_equal(&media_before, &control_media) ||
      !load_tracker_same_live_set(&subject_before, &subject_tracker) ||
      subject_tracker.invalid_frees != subject_before.invalid_frees ||
      subject_tracker.bound_exceeded != subject_before.bound_exceeded) {
    (void)fprintf(stderr,
                  "load_corpus: immediate_preservation_mismatch case=%s field=media_metadata_records_or_ownership\n",
                  load_case->id);
    goto cleanup;
  }
  if (memcmp(result.before, result_before.before, LOAD_GUARD_BYTES) != 0 ||
      memcmp(result.after, result_before.after, LOAD_GUARD_BYTES) != 0) {
    (void)fprintf(stderr, "load_corpus: result_canary case=%s\n",
                  load_case->id);
    goto cleanup;
  }
  if (!load_advance_pair_frame(subject, control, 0U, 0,
                               UINT32_C(0x0001), 1U, load_case->id) ||
      !load_advance_pair_frame(subject, control, UINT32_C(0x0100), 1,
                               UINT32_C(0x0100), 2U, load_case->id) ||
      !load_advance_pair_frame(subject, control, 0U, 1, 0U, 3U,
                               load_case->id)) {
    goto cleanup;
  }
  ok = 1;

cleanup:
  if (subject != NULL && lf_destroy(&subject) != LF_OK) {
    ok = 0;
  }
  if (control != NULL && lf_destroy(&control) != LF_OK) {
    ok = 0;
  }
  if (!load_tracker_balanced(&subject_tracker) ||
      !load_tracker_balanced(&control_tracker)) {
    (void)fprintf(stderr,
                  "load_corpus: loaded_cleanup case=%s subject_live=%zu control_live=%zu\n",
                  load_case == NULL ? "<null>" : load_case->id,
                  subject_tracker.live, control_tracker.live);
    ok = 0;
  }
  return ok;
}

static int run_tracer(void) {
  uint8_t fixture[LF_NESTURBATOR_SAVE_FIXTURE_TOTAL_BYTES];
  uint8_t digest[32];
  size_t fixture_extent = 0U;
  int ok = 0;

  fixture_extent =
      lf_build_nesturbator_save_fixture(fixture, sizeof(fixture));
  if (fixture_extent != sizeof(fixture) ||
      !lf_nesturbator_save_fixture_sha256(fixture, fixture_extent, digest) ||
      !lf_save_oracle_sha256_matches(digest, sizeof(digest))) {
    (void)fprintf(stderr, "load_corpus: fixture_identity_mismatch\n");
    return 0;
  }
  if (lf_load_tracer_h01_01.expected_status != LF_INVALID_ARGUMENT ||
      lf_load_tracer_h01_01.executable != 1U ||
      lf_load_tracer_h01_01.actual_extent != fixture_extent ||
      !load_check_unloaded_refusal(fixture, fixture_extent,
                                   &lf_load_tracer_h01_01) ||
      !load_check_loaded_refusal(fixture, fixture_extent,
                                 &lf_load_tracer_h01_01)) {
    return 0;
  }
  ok = 1;
  return ok;
}

static int run_admission_red_skeleton(void) {
  (void)printf("load_corpus: admission executed=0/expected=%u\n",
               LF_LOAD_ADMISSION_CASE_COUNT);
  return 0;
}

int main(int argc, char **argv) {
  int ok = 0;
  if (argc != 2 || argv == NULL) {
    (void)fprintf(stderr,
                  "usage: nesturbator_load_corpus --tracer|--admission\n");
    return 2;
  }
  if (strcmp(argv[1], "--tracer") == 0) {
    ok = run_tracer();
    if (ok == 0) {
      return 1;
    }
    (void)printf(
        "nesturbator_load_corpus: source=%s profile=nesturbator-ntsc-v1 "
        "recipe=lf-load-matrix-1 mode=tracer assertions=complete "
        "cleanup=complete result=pass\n",
        LIBFUTURO_NESTURBATOR_SOURCE_REVISION);
    return 0;
  }
  if (strcmp(argv[1], "--admission") == 0) {
    return run_admission_red_skeleton();
  }
  (void)fprintf(stderr, "usage: nesturbator_load_corpus --tracer|--admission\n");
  return 2;
}
