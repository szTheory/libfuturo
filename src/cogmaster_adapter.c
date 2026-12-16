#include "libfuturo_internal.h"

#include <cogmaster.h>

#include <limits.h>
#include <string.h>

#ifndef LF_BUILD_ID
#define LF_BUILD_ID "unversioned"
#endif

#ifndef LF_COGMASTER_PIN_LIBRARY_MAJOR
#error "Cogmaster adapter requires the pinned library version tuple"
#endif
#ifndef LF_COGMASTER_PIN_LIBRARY_MINOR
#error "Cogmaster adapter requires the pinned library version tuple"
#endif
#ifndef LF_COGMASTER_PIN_LIBRARY_PATCH
#error "Cogmaster adapter requires the pinned library version tuple"
#endif
#ifndef LF_COGMASTER_PIN_API_VERSION
#error "Cogmaster adapter requires the pinned API version"
#endif
#ifndef LF_COGMASTER_PIN_ABI_VERSION
#error "Cogmaster adapter requires the pinned ABI version"
#endif
#ifndef LF_COGMASTER_PIN_BEHAVIOUR_REVISION
#error "Cogmaster adapter requires the pinned behaviour revision"
#endif
#ifndef LF_COGMASTER_PIN_STATE_VERSION
#error "Cogmaster adapter requires the pinned state version"
#endif

#ifdef LF_COGMASTER_TEST_RUNTIME_VERSION_MISMATCH
#define LF_COGMASTER_EXPECTED_LIBRARY_PATCH \
  (LF_COGMASTER_PIN_LIBRARY_PATCH + 1U)
#else
#define LF_COGMASTER_EXPECTED_LIBRARY_PATCH LF_COGMASTER_PIN_LIBRARY_PATCH
#endif

#define LF_COGMASTER_VIDEO_WIDTH 256U
#define LF_COGMASTER_VIDEO_HEIGHT 192U
#define LF_COGMASTER_MAX_FIELD_HEIGHT 240U
#define LF_COGMASTER_AUDIO_RATE 48000U
#define LF_COGMASTER_MAX_AUDIO_FRAMES 802U
#define LF_COGMASTER_FIRST_AUDIO_FRAMES 801U
#define LF_COGMASTER_MAX_ROM_BODY_BYTES ((size_t)1024U * 1024U)
#define LF_COGMASTER_COPIER_HEADER_BYTES ((size_t)512U)
#define LF_COGMASTER_MAX_CONTENT_BYTES \
  (LF_COGMASTER_MAX_ROM_BODY_BYTES + LF_COGMASTER_COPIER_HEADER_BYTES)
#define LF_COGMASTER_VIDEO_ROW_BYTES \
  ((size_t)LF_COGMASTER_VIDEO_WIDTH * (size_t)3U)
#define LF_COGMASTER_VIDEO_BYTES \
  (LF_COGMASTER_VIDEO_ROW_BYTES * (size_t)LF_COGMASTER_VIDEO_HEIGHT)
#define LF_COGMASTER_NATIVE_FRAME_BYTES \
  ((size_t)LF_COGMASTER_VIDEO_WIDTH * \
   (size_t)LF_COGMASTER_MAX_FIELD_HEIGHT * sizeof(uint16_t))
#define LF_COGMASTER_INPUT_MASK UINT32_C(0x0003F3F3)

static const char k_cogmaster_sms_profile_id[] = "cogmaster-sms-ntsc-v1";
static const char k_cogmaster_sms_configuration_id[] =
    "sms2-export-ntsc-fm-off";
static const char k_cogmaster_core_id[] = "cogmaster";

struct lf_cogmaster_state {
  lf_allocate_fn allocate;
  lf_deallocate_fn deallocate;
  void *allocator_context;
  cogmaster *core;
  uint8_t *content_copy;
  size_t content_size_bytes;
  uint8_t *rollback_state;
  size_t rollback_size_bytes;
  uint16_t *native_pixels;
  uint8_t *staged_video;
  int16_t *staged_audio;
  uint64_t cumulative_frames;
  uint32_t pending_buttons;
  uint32_t delivered_buttons;
  int loaded;
};

static lf_status map_cogmaster_status(cogmaster_status status) {
  switch (status) {
    case COGMASTER_STATUS_OK:
      return LF_OK;
    case COGMASTER_STATUS_ERR_NO_MEMORY:
      return LF_RESOURCE_EXHAUSTED;
    case COGMASTER_STATUS_ERR_UNSUPPORTED_SIZE:
    case COGMASTER_STATUS_ERR_SAVE_SIZE:
      return LF_LIMIT_EXCEEDED;
    case COGMASTER_STATUS_ERR_PROFILE_REJECTED:
    case COGMASTER_STATUS_ERR_UNSUPPORTED_BOARD:
    case COGMASTER_STATUS_ERR_STATE_VERSION:
      return LF_UNSUPPORTED;
    case COGMASTER_STATUS_ERR_BUFFER_TOO_SMALL:
      return LF_BUFFER_TOO_SMALL;
    case COGMASTER_STATUS_ERR_ARGUMENT:
    case COGMASTER_STATUS_ERR_STRUCT_SIZE:
    case COGMASTER_STATUS_ERR_NO_CONTENT:
    case COGMASTER_STATUS_ERR_STATE_SIZE:
    case COGMASTER_STATUS_ERR_STATE_CORRUPT:
      return LF_INVALID_ARGUMENT;
  }
  return LF_UNSUPPORTED;
}

static int pinned_runtime_matches(void) {
  cogmaster_versions versions = {.size = (uint32_t)sizeof(versions)};
  if (cogmaster_get_versions(&versions) != COGMASTER_STATUS_OK ||
      versions.size != (uint32_t)sizeof(versions)) {
    return 0;
  }
  return versions.library_major == LF_COGMASTER_PIN_LIBRARY_MAJOR &&
         versions.library_minor == LF_COGMASTER_PIN_LIBRARY_MINOR &&
         versions.library_patch == LF_COGMASTER_EXPECTED_LIBRARY_PATCH &&
         versions.api == LF_COGMASTER_PIN_API_VERSION &&
         versions.abi == LF_COGMASTER_PIN_ABI_VERSION &&
         versions.behaviour == LF_COGMASTER_PIN_BEHAVIOUR_REVISION &&
         versions.state == LF_COGMASTER_PIN_STATE_VERSION;
}

static void *cogmaster_allocate(void *user, size_t bytes) {
  lf_cogmaster_state *state = (lf_cogmaster_state *)user;
  if (state == NULL || state->allocate == NULL || bytes == 0U) {
    return NULL;
  }
  return state->allocate(state->allocator_context, bytes);
}

static void cogmaster_deallocate(void *user, void *allocation, size_t bytes) {
  lf_cogmaster_state *state = (lf_cogmaster_state *)user;
  (void)bytes;
  if (state != NULL && state->deallocate != NULL && allocation != NULL) {
    state->deallocate(state->allocator_context, allocation);
  }
}

static cogmaster_status create_core(lf_cogmaster_state *state,
                                    cogmaster **out) {
  cogmaster_config config = {0};
  if (state == NULL || out == NULL) {
    return COGMASTER_STATUS_ERR_ARGUMENT;
  }
  *out = NULL;
  config.size = (uint32_t)sizeof(config);
  config.allocator.alloc = cogmaster_allocate;
  config.allocator.free = cogmaster_deallocate;
  config.allocator.user = state;
  return cogmaster_create(&config, out);
}

static int info_matches_configuration(const cogmaster_info *info) {
  return info != NULL && info->size == (uint32_t)sizeof(*info) &&
         info->machine == COGMASTER_MACHINE_SMS2 &&
         info->region == COGMASTER_REGION_EXPORT &&
         info->tv == COGMASTER_TV_NTSC &&
         info->fps_num == UINT32_C(1640625) &&
         info->fps_den == UINT32_C(27379) &&
         info->video_mode == COGMASTER_VIDEO_SMS &&
         info->fm == COGMASTER_FM_OFF && info->audio_channels == 1U;
}

static int checked_video_extent(size_t stride_bytes, size_t *extent_bytes) {
  const size_t preceding_rows = (size_t)LF_COGMASTER_VIDEO_HEIGHT - 1U;
  size_t row_offset = 0U;
  if (extent_bytes == NULL || stride_bytes < LF_COGMASTER_VIDEO_ROW_BYTES ||
      (preceding_rows != 0U && stride_bytes > SIZE_MAX / preceding_rows)) {
    return 0;
  }
  row_offset = preceding_rows * stride_bytes;
  if (LF_COGMASTER_VIDEO_ROW_BYTES > SIZE_MAX - row_offset) {
    return 0;
  }
  *extent_bytes = row_offset + LF_COGMASTER_VIDEO_ROW_BYTES;
  return 1;
}

static void fill_load_result(const lf_cogmaster_state *state,
                             lf_load_result *out) {
  if (state == NULL || out == NULL ||
      out->struct_size != sizeof(*out)) {
    return;
  }
  *out = (lf_load_result){
      .struct_size = sizeof(*out),
      .loaded = state->loaded != 0 ? 1U : 0U,
      .content_size_bytes = state->loaded != 0 ? state->content_size_bytes : 0U,
      .effective_configuration_id = state->loaded != 0
                                        ? k_cogmaster_sms_configuration_id
                                        : NULL,
  };
}

static void fill_run_metadata(const lf_cogmaster_state *state,
                              lf_run_result *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return;
  }
  *out = (lf_run_result){
      .struct_size = sizeof(*out),
      .stop_reason = LF_STOP_REJECTED,
      .time_unit = LF_TIME_FRAME,
      .video_format = LF_VIDEO_RGB24,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_COGMASTER_VIDEO_WIDTH,
      .video_height = LF_COGMASTER_VIDEO_HEIGHT,
      .audio_rate_numerator = LF_COGMASTER_AUDIO_RATE,
      .audio_rate_denominator = 1U,
      .audio_channels = 1U,
      .cumulative_units = state != NULL ? state->cumulative_frames : 0U,
  };
}

static void release_candidate(lf_cogmaster_state *state, cogmaster **core,
                              uint8_t **content_copy,
                              uint8_t **rollback_state) {
  if (core != NULL && *core != NULL) {
    cogmaster_destroy(*core);
    *core = NULL;
  }
  if (content_copy != NULL && *content_copy != NULL) {
    state->deallocate(state->allocator_context, *content_copy);
    *content_copy = NULL;
  }
  if (rollback_state != NULL && *rollback_state != NULL) {
    state->deallocate(state->allocator_context, *rollback_state);
    *rollback_state = NULL;
  }
}

static lf_status restore_after_refusal(lf_cogmaster_state *state,
                                       lf_status refusal) {
  if (cogmaster_state_load(state->core, state->rollback_state,
                           state->rollback_size_bytes) !=
      COGMASTER_STATUS_OK) {
    return LF_UNSUPPORTED;
  }
  return refusal;
}

static uint8_t expand_rgb444(uint16_t value, unsigned int shift) {
  const uint8_t nibble = (uint8_t)((value >> shift) & UINT16_C(0x0F));
  return (uint8_t)(nibble * UINT8_C(17));
}

static uint32_t map_input_port(uint32_t buttons, unsigned int source_shift) {
  uint32_t mapped = 0U;
  if ((buttons & (UINT32_C(1) << source_shift)) != 0U) {
    mapped |= UINT32_C(1) << 4U;
  }
  if ((buttons & (UINT32_C(1) << (source_shift + 1U))) != 0U) {
    mapped |= UINT32_C(1) << 5U;
  }
  if ((buttons & (UINT32_C(1) << (source_shift + 4U))) != 0U) {
    mapped |= UINT32_C(1) << 0U;
  }
  if ((buttons & (UINT32_C(1) << (source_shift + 5U))) != 0U) {
    mapped |= UINT32_C(1) << 1U;
  }
  if ((buttons & (UINT32_C(1) << (source_shift + 6U))) != 0U) {
    mapped |= UINT32_C(1) << 2U;
  }
  if ((buttons & (UINT32_C(1) << (source_shift + 7U))) != 0U) {
    mapped |= UINT32_C(1) << 3U;
  }
  return mapped;
}

lf_status lf_cogmaster_validate_configuration(const char *profile_id,
                                               const char *configuration_id) {
  if (profile_id == NULL ||
      strcmp(profile_id, k_cogmaster_sms_profile_id) != 0) {
    return LF_INVALID_ARGUMENT;
  }
  return configuration_id == NULL ||
                 strcmp(configuration_id,
                        k_cogmaster_sms_configuration_id) == 0
             ? LF_OK
             : LF_UNSUPPORTED;
}

lf_status lf_cogmaster_query_profile(const char *profile_id,
                                     const char *configuration_id,
                                     lf_profile *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_profile){.struct_size = sizeof(*out)};
  {
    const lf_status status =
        lf_cogmaster_validate_configuration(profile_id, configuration_id);
    if (status != LF_OK) {
      return status;
    }
  }
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = k_cogmaster_sms_profile_id,
      .core_id = k_cogmaster_core_id,
      .build_id = LF_BUILD_ID,
      .api_revision = 1U,
      .behavior_revision = 1U,
      .input_mask = LF_COGMASTER_INPUT_MASK,
      .max_work_units = 1U,
      .max_guest_units = UINT32_MAX,
      .atomic_quantum_units = 1U,
      .max_overshoot_units = 0U,
      .time_unit = LF_TIME_FRAME,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = LF_VIDEO_RGB24,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_COGMASTER_VIDEO_WIDTH,
      .video_height = LF_COGMASTER_VIDEO_HEIGHT,
      .video_bytes_per_pixel = 3U,
      .audio_rate_numerator = LF_COGMASTER_AUDIO_RATE,
      .audio_rate_denominator = 1U,
      .audio_channels = 1U,
      .min_video_stride_bytes = LF_COGMASTER_VIDEO_ROW_BYTES,
      .max_audio_samples_per_call = LF_COGMASTER_MAX_AUDIO_FRAMES,
      .media_extent_bytes = 0U,
      .max_content_bytes = LF_COGMASTER_MAX_CONTENT_BYTES,
      .effective_configuration_id = k_cogmaster_sms_configuration_id,
      .frame_rate_numerator = UINT32_C(1640625),
      .frame_rate_denominator = UINT32_C(27379),
  };
  return LF_OK;
}

lf_status lf_cogmaster_create(const char *profile_id,
                              lf_allocate_fn allocate,
                              lf_deallocate_fn deallocate,
                              void *allocator_context,
                              lf_cogmaster_state **out) {
  lf_cogmaster_state *state = NULL;
  if (out == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *out = NULL;
  if (profile_id == NULL ||
      strcmp(profile_id, k_cogmaster_sms_profile_id) != 0 ||
      allocate == NULL || deallocate == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (!pinned_runtime_matches()) {
    return LF_UNSUPPORTED;
  }
  state = (lf_cogmaster_state *)allocate(allocator_context, sizeof(*state));
  if (state == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memset(state, 0, sizeof(*state));
  state->allocate = allocate;
  state->deallocate = deallocate;
  state->allocator_context = allocator_context;
  state->native_pixels = (uint16_t *)allocate(
      allocator_context, LF_COGMASTER_NATIVE_FRAME_BYTES);
  state->staged_video = (uint8_t *)allocate(
      allocator_context, LF_COGMASTER_VIDEO_BYTES);
  state->staged_audio = (int16_t *)allocate(
      allocator_context,
      (size_t)LF_COGMASTER_MAX_AUDIO_FRAMES * sizeof(int16_t));
  if (state->native_pixels == NULL || state->staged_video == NULL ||
      state->staged_audio == NULL) {
    lf_cogmaster_destroy(&state);
    return LF_RESOURCE_EXHAUSTED;
  }
  *out = state;
  return LF_OK;
}

void lf_cogmaster_destroy(lf_cogmaster_state **owned) {
  lf_cogmaster_state *state = NULL;
  lf_deallocate_fn deallocate = NULL;
  void *allocator_context = NULL;
  if (owned == NULL || *owned == NULL) {
    return;
  }
  state = *owned;
  *owned = NULL;
  deallocate = state->deallocate;
  allocator_context = state->allocator_context;
  if (state->core != NULL) {
    cogmaster_destroy(state->core);
    state->core = NULL;
  }
  if (state->rollback_state != NULL) {
    deallocate(allocator_context, state->rollback_state);
  }
  if (state->content_copy != NULL) {
    deallocate(allocator_context, state->content_copy);
  }
  if (state->staged_audio != NULL) {
    deallocate(allocator_context, state->staged_audio);
  }
  if (state->staged_video != NULL) {
    deallocate(allocator_context, state->staged_video);
  }
  if (state->native_pixels != NULL) {
    deallocate(allocator_context, state->native_pixels);
  }
  deallocate(allocator_context, state);
}

lf_status lf_cogmaster_load(lf_cogmaster_state *state,
                            const lf_load_request *request,
                            lf_load_result *out) {
  cogmaster *candidate_core = NULL;
  cogmaster_media media = {0};
  cogmaster_info info = {.size = (uint32_t)sizeof(info)};
  size_t candidate_state_bytes = 0U;
  uint8_t *candidate_content = NULL;
  uint8_t *candidate_rollback = NULL;
  cogmaster_status core_status = COGMASTER_STATUS_OK;
  lf_status status = LF_OK;
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_load_result){.struct_size = sizeof(*out)};
  fill_load_result(state, out);
  if (state == NULL || request == NULL ||
      request->struct_size != sizeof(*request) || request->content_data == NULL ||
      request->content_size_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  status = lf_cogmaster_validate_configuration(
      k_cogmaster_sms_profile_id, request->configuration_id);
  if (status != LF_OK) {
    return status;
  }
  if (request->content_size_bytes > LF_COGMASTER_MAX_CONTENT_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }
  candidate_content = (uint8_t *)state->allocate(
      state->allocator_context, request->content_size_bytes);
  if (candidate_content == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memcpy(candidate_content, request->content_data,
         request->content_size_bytes);
  core_status = create_core(state, &candidate_core);
  if (core_status != COGMASTER_STATUS_OK) {
    state->deallocate(state->allocator_context, candidate_content);
    return map_cogmaster_status(core_status);
  }
  media.size = (uint32_t)sizeof(media);
  media.image = candidate_content;
  media.image_size = request->content_size_bytes;
  media.machine = COGMASTER_MACHINE_SMS2;
  media.region = COGMASTER_REGION_EXPORT;
  media.tv = COGMASTER_TV_NTSC;
  media.video_mode = COGMASTER_VIDEO_SMS;
  media.fm = COGMASTER_FM_OFF;
  core_status = cogmaster_load(candidate_core, &media);
  if (core_status != COGMASTER_STATUS_OK) {
    status = map_cogmaster_status(core_status);
    release_candidate(state, &candidate_core, &candidate_content, NULL);
    return status;
  }
  core_status = cogmaster_get_info(candidate_core, &info);
  if (core_status != COGMASTER_STATUS_OK ||
      !info_matches_configuration(&info)) {
    release_candidate(state, &candidate_core, &candidate_content, NULL);
    return core_status == COGMASTER_STATUS_OK
               ? LF_UNSUPPORTED
               : map_cogmaster_status(core_status);
  }
  candidate_state_bytes = cogmaster_state_size(candidate_core);
  if (candidate_state_bytes == 0U) {
    release_candidate(state, &candidate_core, &candidate_content, NULL);
    return LF_UNSUPPORTED;
  }
  candidate_rollback = (uint8_t *)state->allocate(
      state->allocator_context, candidate_state_bytes);
  if (candidate_rollback == NULL) {
    release_candidate(state, &candidate_core, &candidate_content, NULL);
    return LF_RESOURCE_EXHAUSTED;
  }

  if (state->core != NULL) {
    cogmaster_destroy(state->core);
  }
  if (state->content_copy != NULL) {
    state->deallocate(state->allocator_context, state->content_copy);
  }
  if (state->rollback_state != NULL) {
    state->deallocate(state->allocator_context, state->rollback_state);
  }
  state->core = candidate_core;
  state->content_copy = candidate_content;
  state->content_size_bytes = request->content_size_bytes;
  state->rollback_state = candidate_rollback;
  state->rollback_size_bytes = candidate_state_bytes;
  state->cumulative_frames = 0U;
  state->pending_buttons = 0U;
  state->delivered_buttons = 0U;
  state->loaded = 1;
  *out = (lf_load_result){
      .struct_size = sizeof(*out),
      .loaded = 1U,
      .content_size_bytes = state->content_size_bytes,
      .effective_configuration_id = k_cogmaster_sms_configuration_id,
  };
  return LF_OK;
}

lf_status lf_cogmaster_set_input(lf_cogmaster_state *state,
                                 const lf_input *input) {
  if (state == NULL || input == NULL ||
      input->struct_size != sizeof(*input) ||
      (input->buttons & ~LF_COGMASTER_INPUT_MASK) != 0U) {
    return LF_INVALID_ARGUMENT;
  }
  state->pending_buttons = input->buttons;
  return LF_OK;
}

lf_status lf_cogmaster_advance(lf_cogmaster_state *state,
                               const lf_run_request *request,
                               lf_run_result *out) {
  cogmaster_info info = {.size = (uint32_t)sizeof(info)};
  cogmaster_input input = {0};
  cogmaster_run_result core_result = {0};
  cogmaster_frame frame = {0};
  cogmaster_audio audio = {0};
  size_t video_extent_bytes = 0U;
  size_t audio_samples = 0U;
  cogmaster_status core_status = COGMASTER_STATUS_OK;
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  fill_run_metadata(state, out);
  if (state == NULL || request == NULL ||
      request->struct_size != sizeof(*request)) {
    return LF_INVALID_ARGUMENT;
  }
  out->requested_units = request->work_units;
  out->video_stride_bytes = request->video_stride_bytes;
  if (state->loaded == 0) {
    return LF_INVALID_ARGUMENT;
  }
  if (request->work_units == 0U) {
    out->stop_reason = LF_STOP_BUDGET_REACHED;
    return LF_OK;
  }
  if (request->work_units > 1U || state->cumulative_frames >= UINT32_MAX) {
    return LF_LIMIT_EXCEEDED;
  }
  if (request->video_data == NULL || request->audio_data == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (!checked_video_extent(request->video_stride_bytes,
                            &video_extent_bytes)) {
    return LF_INVALID_ARGUMENT;
  }
  if (request->video_capacity_bytes < video_extent_bytes ||
      request->audio_capacity_samples < LF_COGMASTER_MAX_AUDIO_FRAMES) {
    return LF_BUFFER_TOO_SMALL;
  }
  core_status = cogmaster_state_save(state->core, state->rollback_state,
                                     state->rollback_size_bytes);
  if (core_status != COGMASTER_STATUS_OK) {
    return map_cogmaster_status(core_status);
  }
  if ((state->pending_buttons & (UINT32_C(1) << 16U)) != 0U &&
      (state->delivered_buttons & (UINT32_C(1) << 16U)) == 0U) {
    core_status = cogmaster_reset(state->core, COGMASTER_RESET_SOFT);
    if (core_status != COGMASTER_STATUS_OK) {
      return restore_after_refusal(state, map_cogmaster_status(core_status));
    }
  }
  input.size = (uint32_t)sizeof(input);
  input.p1 = map_input_port(state->pending_buttons, 0U);
  input.p2 = map_input_port(state->pending_buttons, 8U);
  input.pause = (state->pending_buttons & (UINT32_C(1) << 17U)) != 0U
                    ? 1U
                    : 0U;
  core_status = cogmaster_set_input(state->core, &input);
  if (core_status != COGMASTER_STATUS_OK) {
    return restore_after_refusal(state, map_cogmaster_status(core_status));
  }
  core_result.size = (uint32_t)sizeof(core_result);
  core_status = cogmaster_run_frame(state->core, &core_result);
  if (core_status != COGMASTER_STATUS_OK) {
    return restore_after_refusal(state, map_cogmaster_status(core_status));
  }
  if (core_result.stop != COGMASTER_STOP_FRAME) {
    return restore_after_refusal(state, LF_UNSUPPORTED);
  }

  core_status = cogmaster_get_info(state->core, &info);
  if (core_status != COGMASTER_STATUS_OK ||
      !info_matches_configuration(&info)) {
    return restore_after_refusal(
        state, core_status == COGMASTER_STATUS_OK
                   ? LF_UNSUPPORTED
                   : map_cogmaster_status(core_status));
  }
  frame.size = (uint32_t)sizeof(frame);
  frame.pixels = state->native_pixels;
  frame.pitch_bytes = LF_COGMASTER_VIDEO_WIDTH * (uint32_t)sizeof(uint16_t);
  frame.flags = COGMASTER_FRAME_FULL_FIELD;
  core_status = cogmaster_get_frame(state->core, &frame);
  if (core_status != COGMASTER_STATUS_OK) {
    return restore_after_refusal(state, map_cogmaster_status(core_status));
  }
  if (frame.x != 0U || frame.y != 0U ||
      frame.w != LF_COGMASTER_VIDEO_WIDTH ||
      frame.h != LF_COGMASTER_VIDEO_HEIGHT ||
      frame.field_h != LF_COGMASTER_VIDEO_HEIGHT ||
      info.field_w != LF_COGMASTER_VIDEO_WIDTH ||
      info.field_h != LF_COGMASTER_VIDEO_HEIGHT) {
    return restore_after_refusal(state, LF_UNSUPPORTED);
  }

  audio.size = (uint32_t)sizeof(audio);
  audio.samples = state->staged_audio;
  audio.capacity = LF_COGMASTER_MAX_AUDIO_FRAMES;
  core_status = cogmaster_get_audio(state->core, &audio);
  if (core_status != COGMASTER_STATUS_OK) {
    return restore_after_refusal(state, map_cogmaster_status(core_status));
  }
  if (audio.channels != 1U || audio.dropped != 0U ||
      (audio.written != LF_COGMASTER_FIRST_AUDIO_FRAMES &&
       audio.written != LF_COGMASTER_MAX_AUDIO_FRAMES)) {
    return restore_after_refusal(state, LF_UNSUPPORTED);
  }
  audio_samples = (size_t)audio.written * (size_t)audio.channels;
  if (audio_samples > (size_t)LF_COGMASTER_MAX_AUDIO_FRAMES) {
    return restore_after_refusal(state, LF_UNSUPPORTED);
  }

  for (size_t y = 0U; y < (size_t)LF_COGMASTER_VIDEO_HEIGHT; ++y) {
    for (size_t x = 0U; x < (size_t)LF_COGMASTER_VIDEO_WIDTH; ++x) {
      const uint16_t pixel =
          state->native_pixels[y * (size_t)LF_COGMASTER_VIDEO_WIDTH + x];
      const size_t offset =
          y * LF_COGMASTER_VIDEO_ROW_BYTES + x * (size_t)3U;
      state->staged_video[offset] = expand_rgb444(pixel, 0U);
      state->staged_video[offset + 1U] = expand_rgb444(pixel, 4U);
      state->staged_video[offset + 2U] = expand_rgb444(pixel, 8U);
    }
  }
  for (size_t y = 0U; y < (size_t)LF_COGMASTER_VIDEO_HEIGHT; ++y) {
    memcpy(request->video_data + y * request->video_stride_bytes,
           state->staged_video + y * LF_COGMASTER_VIDEO_ROW_BYTES,
           LF_COGMASTER_VIDEO_ROW_BYTES);
  }
  memcpy(request->audio_data, state->staged_audio,
         audio_samples * sizeof(state->staged_audio[0]));
  state->cumulative_frames += 1U;
  state->delivered_buttons = state->pending_buttons;
  out->actual_units = 1U;
  out->overshoot_units = 0U;
  out->sampled_buttons = state->delivered_buttons;
  out->video_valid = 1U;
  out->audio_valid = 1U;
  out->cumulative_units = state->cumulative_frames;
  out->stop_reason = LF_STOP_BUDGET_REACHED;
  out->video_extent_bytes = video_extent_bytes;
  out->audio_produced_samples = audio_samples;
  return LF_OK;
}
