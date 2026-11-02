#include "libfuturo_internal.h"

#include <muhtari.h>

#include <string.h>

#ifndef LF_MUHTARI_SOURCE_REVISION
#define LF_MUHTARI_SOURCE_REVISION "unverified"
#endif

#define LF_MUHTARI_INPUT_MASK UINT32_C(0x0000F1F1)
#define LF_MUHTARI_VIDEO_WIDTH 320U
#define LF_MUHTARI_VIDEO_HEIGHT 242U
#define LF_MUHTARI_VIDEO_EXTENT \
  ((size_t)LF_MUHTARI_VIDEO_WIDTH * (size_t)LF_MUHTARI_VIDEO_HEIGHT)
#define LF_MUHTARI_MAX_AUDIO_SAMPLES 801U
#define LF_MUHTARI_MAX_CONTENT_BYTES ((size_t)MUHTARI_IMAGE_SIZE_MAX)

static const char k_profile_id[] = "muhtari-ntsc-v1";
static const char k_core_id[] = "muhtari";
static const char k_configuration_id[] = "muhtari-ntsc-joystick-default";
static const char k_build_id[] = "muhtari-" LF_MUHTARI_SOURCE_REVISION;

struct lf_muhtari_state {
  lf_allocate_fn allocate;
  lf_deallocate_fn deallocate;
  void *allocator_context;
  muhtari *core;
  uint8_t *native_video;
  int16_t *native_audio;
  uint64_t cumulative_frames;
  uint32_t pending_buttons;
  size_t content_size_bytes;
  int loaded;
  int halted;
};

static int checked_video_extent(size_t stride, size_t *extent) {
  const size_t rows_before_last = (size_t)LF_MUHTARI_VIDEO_HEIGHT - 1U;
  const size_t width = (size_t)LF_MUHTARI_VIDEO_WIDTH;
  size_t row_offset = 0U;
  if (rows_before_last != 0U && stride > SIZE_MAX / rows_before_last) {
    return 0;
  }
  row_offset = rows_before_last * stride;
  if (width > SIZE_MAX - row_offset) {
    return 0;
  }
  *extent = row_offset + width;
  return 1;
}

static void *core_allocate(void *user, size_t bytes) {
  lf_muhtari_state *state = (lf_muhtari_state *)user;
  return state->allocate(state->allocator_context, bytes);
}

static void core_deallocate(void *user, void *allocation, size_t bytes) {
  lf_muhtari_state *state = (lf_muhtari_state *)user;
  (void)bytes;
  state->deallocate(state->allocator_context, allocation);
}

static lf_status map_core_status(muhtari_status status) {
  switch (status) {
    case MUHTARI_STATUS_OK:
      return LF_OK;
    case MUHTARI_STATUS_ERR_NO_MEMORY:
      return LF_RESOURCE_EXHAUSTED;
    case MUHTARI_STATUS_ERR_BUFFER_TOO_SMALL:
      return LF_BUFFER_TOO_SMALL;
    case MUHTARI_STATUS_ERR_UNSUPPORTED_2600:
    case MUHTARI_STATUS_ERR_UNSUPPORTED_BOARD:
    case MUHTARI_STATUS_ERR_UNSUPPORTED_REGION:
    case MUHTARI_STATUS_ERR_UNSUPPORTED_DEVICE:
      return LF_UNSUPPORTED;
    case MUHTARI_STATUS_ERR_ARGUMENT:
    case MUHTARI_STATUS_ERR_STRUCT_SIZE:
    case MUHTARI_STATUS_ERR_INVALID_IMAGE:
    case MUHTARI_STATUS_ERR_TRUNCATED_IMAGE:
    case MUHTARI_STATUS_ERR_UNSUPPORTED_SIZE:
    case MUHTARI_STATUS_ERR_BIOS_REJECTED_CART:
    case MUHTARI_STATUS_ERR_INVALID_BIOS:
    case MUHTARI_STATUS_ERR_INVALID_HSC:
      return LF_INVALID_ARGUMENT;
  }
  return LF_INVALID_ARGUMENT;
}

static int info_matches_profile(const muhtari_info *info) {
  return info->width == LF_MUHTARI_VIDEO_WIDTH &&
         info->height == LF_MUHTARI_VIDEO_HEIGHT &&
         info->fps_num == 39375000U && info->fps_den == 656711U &&
         info->sample_rate_num == 48000U && info->sample_rate_den == 1U &&
         info->max_audio_samples == LF_MUHTARI_MAX_AUDIO_SAMPLES;
}

static lf_status read_profile_info(muhtari *core, muhtari_info *info) {
  muhtari_status core_status = MUHTARI_STATUS_OK;
  memset(info, 0, sizeof(*info));
  info->size = (uint32_t)sizeof(*info);
  core_status = muhtari_get_info(core, info);
  if (core_status != MUHTARI_STATUS_OK) {
    return map_core_status(core_status);
  }
  return info_matches_profile(info) ? LF_OK : LF_UNSUPPORTED;
}

static void fill_profile(lf_profile *out,
                         const muhtari_versions *versions) {
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = k_profile_id,
      .core_id = k_core_id,
      .build_id = k_build_id,
      .api_revision = versions->api,
      .behavior_revision = versions->behaviour_revision,
      .input_mask = LF_MUHTARI_INPUT_MASK,
      .max_work_units = 1U,
      .max_guest_units = UINT32_MAX,
      .atomic_quantum_units = 1U,
      .max_overshoot_units = 0U,
      .time_unit = LF_TIME_FRAME,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = LF_VIDEO_INDEX8,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_MUHTARI_VIDEO_WIDTH,
      .video_height = LF_MUHTARI_VIDEO_HEIGHT,
      .video_bytes_per_pixel = 1U,
      .audio_rate_numerator = 48000U,
      .audio_rate_denominator = 1U,
      .audio_channels = 1U,
      .min_video_stride_bytes = LF_MUHTARI_VIDEO_WIDTH,
      .max_audio_samples_per_call = LF_MUHTARI_MAX_AUDIO_SAMPLES,
      .media_extent_bytes = 0U,
      .max_content_bytes = LF_MUHTARI_MAX_CONTENT_BYTES,
      .effective_configuration_id = k_configuration_id,
      .frame_rate_numerator = 39375000U,
      .frame_rate_denominator = 656711U,
  };
}

lf_status lf_muhtari_query_profile(lf_profile *out) {
  muhtari_versions versions;
  muhtari_status core_status = MUHTARI_STATUS_OK;
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  memset(&versions, 0, sizeof(versions));
  versions.size = (uint32_t)sizeof(versions);
  core_status = muhtari_get_versions(&versions);
  if (core_status != MUHTARI_STATUS_OK || versions.api != MUHTARI_API_VERSION ||
      versions.behaviour_revision == 0U) {
    *out = (lf_profile){.struct_size = sizeof(*out)};
    return core_status == MUHTARI_STATUS_OK ? LF_UNSUPPORTED
                                             : map_core_status(core_status);
  }
  fill_profile(out, &versions);
  return LF_OK;
}

void lf_muhtari_destroy(lf_muhtari_state **owned) {
  lf_muhtari_state *state = NULL;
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
    muhtari_destroy(state->core);
    state->core = NULL;
  }
  if (state->native_audio != NULL) {
    deallocate(allocator_context, state->native_audio);
    state->native_audio = NULL;
  }
  if (state->native_video != NULL) {
    deallocate(allocator_context, state->native_video);
    state->native_video = NULL;
  }
  deallocate(allocator_context, state);
}

lf_status lf_muhtari_create(lf_allocate_fn allocate,
                            lf_deallocate_fn deallocate,
                            void *allocator_context,
                            lf_muhtari_state **out) {
  lf_muhtari_state *state = NULL;
  muhtari_status core_status = MUHTARI_STATUS_OK;
  muhtari_config config;
  muhtari_versions versions;
  muhtari_info info;
  if (out == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *out = NULL;
  if (allocate == NULL || deallocate == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  memset(&versions, 0, sizeof(versions));
  versions.size = (uint32_t)sizeof(versions);
  core_status = muhtari_get_versions(&versions);
  if (core_status != MUHTARI_STATUS_OK || versions.api != MUHTARI_API_VERSION ||
      versions.behaviour_revision == 0U) {
    return core_status == MUHTARI_STATUS_OK ? LF_UNSUPPORTED
                                             : map_core_status(core_status);
  }

  state = (lf_muhtari_state *)allocate(allocator_context, sizeof(*state));
  if (state == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memset(state, 0, sizeof(*state));
  state->allocate = allocate;
  state->deallocate = deallocate;
  state->allocator_context = allocator_context;
  state->native_video = (uint8_t *)allocate(allocator_context,
                                             LF_MUHTARI_VIDEO_EXTENT);
  if (state->native_video == NULL) {
    lf_muhtari_destroy(&state);
    return LF_RESOURCE_EXHAUSTED;
  }
  state->native_audio = (int16_t *)allocate(
      allocator_context,
      (size_t)LF_MUHTARI_MAX_AUDIO_SAMPLES * sizeof(state->native_audio[0]));
  if (state->native_audio == NULL) {
    lf_muhtari_destroy(&state);
    return LF_RESOURCE_EXHAUSTED;
  }

  memset(&config, 0, sizeof(config));
  config.size = (uint32_t)sizeof(config);
  config.allocator.alloc = core_allocate;
  config.allocator.free = core_deallocate;
  config.allocator.user = state;
  core_status = muhtari_create(&config, &state->core);
  if (core_status != MUHTARI_STATUS_OK) {
    const lf_status mapped = map_core_status(core_status);
    lf_muhtari_destroy(&state);
    return mapped;
  }
  if (read_profile_info(state->core, &info) != LF_OK) {
    lf_muhtari_destroy(&state);
    return LF_UNSUPPORTED;
  }
  *out = state;
  return LF_OK;
}

static void fill_load_result(const lf_muhtari_state *state,
                             lf_load_result *out) {
  out->loaded = state != NULL && state->loaded != 0 ? 1U : 0U;
  out->content_size_bytes = out->loaded != 0U ? state->content_size_bytes : 0U;
  out->effective_configuration_id =
      out->loaded != 0U ? k_configuration_id : NULL;
}

lf_status lf_muhtari_load(lf_muhtari_state *state,
                          const lf_load_request *request,
                          lf_load_result *out) {
  muhtari_media media;
  muhtari_info info;
  muhtari_status core_status = MUHTARI_STATUS_OK;
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_load_result){.struct_size = sizeof(*out)};
  fill_load_result(state, out);
  if (state == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (request == NULL || request->struct_size != sizeof(*request) ||
      request->content_data == NULL || request->content_size_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (request->configuration_id != NULL &&
      strcmp(request->configuration_id, k_configuration_id) != 0) {
    return LF_UNSUPPORTED;
  }
  if (request->content_size_bytes > LF_MUHTARI_MAX_CONTENT_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }
  if (read_profile_info(state->core, &info) != LF_OK) {
    return LF_UNSUPPORTED;
  }

  memset(&media, 0, sizeof(media));
  media.size = (uint32_t)sizeof(media);
  media.region = MUHTARI_REGION_NTSC;
  media.image = request->content_data;
  media.image_size = request->content_size_bytes;
  media.hsc_mode = MUHTARI_HSC_OFF;
  media.port[0] = MUHTARI_PORT_JOYSTICK;
  media.port[1] = MUHTARI_PORT_JOYSTICK;
  media.expansion = MUHTARI_EXPANSION_OFF;
  core_status = muhtari_load(state->core, &media);
  if (core_status != MUHTARI_STATUS_OK) {
    return map_core_status(core_status);
  }

  state->loaded = 1;
  state->halted = 0;
  state->content_size_bytes = request->content_size_bytes;
  state->cumulative_frames = 0U;
  state->pending_buttons = 0U;
  *out = (lf_load_result){
      .struct_size = sizeof(*out),
      .loaded = 1U,
      .content_size_bytes = request->content_size_bytes,
      .effective_configuration_id = k_configuration_id,
  };
  return LF_OK;
}

lf_status lf_muhtari_set_input(lf_muhtari_state *state,
                               const lf_input *input) {
  if (state == NULL || input == NULL ||
      input->struct_size != sizeof(*input) ||
      (input->buttons & ~LF_MUHTARI_INPUT_MASK) != 0U) {
    return LF_INVALID_ARGUMENT;
  }
  state->pending_buttons = input->buttons;
  return LF_OK;
}

static void fill_run_metadata(lf_run_result *out) {
  out->time_unit = LF_TIME_FRAME;
  out->video_format = LF_VIDEO_INDEX8;
  out->audio_encoding = LF_AUDIO_S16_NATIVE;
  out->audio_layout = LF_AUDIO_INTERLEAVED;
  out->video_width = LF_MUHTARI_VIDEO_WIDTH;
  out->video_height = LF_MUHTARI_VIDEO_HEIGHT;
  out->audio_rate_numerator = 48000U;
  out->audio_rate_denominator = 1U;
  out->audio_channels = 1U;
}

static muhtari_input_ex make_core_input(uint32_t buttons) {
  muhtari_input_ex input;
  memset(&input, 0, sizeof(input));
  input.size = (uint32_t)sizeof(input);
  input.port[0].device = MUHTARI_PORT_JOYSTICK;
  input.port[1].device = MUHTARI_PORT_JOYSTICK;
  for (size_t port = 0U; port < 2U; ++port) {
    const uint32_t shift = (uint32_t)(port * 8U);
    const uint32_t port_buttons = (buttons >> shift) & UINT32_C(0xFF);
    if ((port_buttons & 1U) != 0U) {
      input.port[port].buttons |= MUHTARI_BUTTON_1;
    }
    if ((port_buttons & 16U) != 0U) {
      input.port[port].buttons |= MUHTARI_BUTTON_UP;
    }
    if ((port_buttons & 32U) != 0U) {
      input.port[port].buttons |= MUHTARI_BUTTON_DOWN;
    }
    if ((port_buttons & 64U) != 0U) {
      input.port[port].buttons |= MUHTARI_BUTTON_LEFT;
    }
    if ((port_buttons & 128U) != 0U) {
      input.port[port].buttons |= MUHTARI_BUTTON_RIGHT;
    }
  }
  return input;
}

lf_status lf_muhtari_advance(lf_muhtari_state *state,
                             const lf_run_request *request,
                             lf_run_result *out) {
  size_t video_extent = 0U;
  muhtari_input_ex input;
  muhtari_frame frame;
  muhtari_status core_status = MUHTARI_STATUS_OK;
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_run_result){
      .struct_size = sizeof(*out),
      .stop_reason = LF_STOP_REJECTED,
  };
  fill_run_metadata(out);
  if (state != NULL) {
    out->cumulative_units = state->cumulative_frames;
  }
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
    out->stop_reason = state->halted != 0 ? LF_STOP_CORE_HALTED
                                          : LF_STOP_BUDGET_REACHED;
    return LF_OK;
  }
  if (state->halted != 0) {
    out->stop_reason = LF_STOP_CORE_HALTED;
    return LF_OK;
  }
  if (request->work_units > 1U ||
      state->cumulative_frames >= (uint64_t)UINT32_MAX) {
    return LF_LIMIT_EXCEEDED;
  }
  if (request->video_data == NULL || request->audio_data == NULL ||
      request->video_stride_bytes < (size_t)LF_MUHTARI_VIDEO_WIDTH) {
    return LF_INVALID_ARGUMENT;
  }
  if (!checked_video_extent(request->video_stride_bytes, &video_extent)) {
    return LF_LIMIT_EXCEEDED;
  }
  if (request->video_capacity_bytes < video_extent ||
      request->audio_capacity_samples <
          (size_t)LF_MUHTARI_MAX_AUDIO_SAMPLES) {
    return LF_BUFFER_TOO_SMALL;
  }

  input = make_core_input(state->pending_buttons);
  core_status = muhtari_set_input_ex(state->core, &input);
  if (core_status != MUHTARI_STATUS_OK) {
    return map_core_status(core_status);
  }
  memset(state->native_video, 0, LF_MUHTARI_VIDEO_EXTENT);
  memset(state->native_audio, 0,
         (size_t)LF_MUHTARI_MAX_AUDIO_SAMPLES *
             sizeof(state->native_audio[0]));
  memset(&frame, 0, sizeof(frame));
  frame.size = (uint32_t)sizeof(frame);
  frame.video_pitch = LF_MUHTARI_VIDEO_WIDTH;
  frame.video = state->native_video;
  frame.audio = state->native_audio;
  frame.audio_capacity = LF_MUHTARI_MAX_AUDIO_SAMPLES;
  core_status = muhtari_run_frame(state->core, &frame);
  if (core_status == MUHTARI_STATUS_ERR_BIOS_REJECTED_CART) {
    state->halted = 1;
    out->stop_reason = LF_STOP_CORE_HALTED;
    return LF_OK;
  }
  if (core_status != MUHTARI_STATUS_OK) {
    return map_core_status(core_status);
  }
  if (frame.audio_count > LF_MUHTARI_MAX_AUDIO_SAMPLES) {
    return LF_INVALID_ARGUMENT;
  }

  for (size_t row = 0U; row < (size_t)LF_MUHTARI_VIDEO_HEIGHT; ++row) {
    memcpy(request->video_data + row * request->video_stride_bytes,
           state->native_video + row * (size_t)LF_MUHTARI_VIDEO_WIDTH,
           (size_t)LF_MUHTARI_VIDEO_WIDTH);
  }
  memcpy(request->audio_data, state->native_audio,
         (size_t)frame.audio_count * sizeof(request->audio_data[0]));
  state->cumulative_frames += 1U;
  out->actual_units = 1U;
  out->overshoot_units = 0U;
  out->sampled_buttons = state->pending_buttons;
  out->video_valid = 1U;
  out->audio_valid = 1U;
  out->cumulative_units = state->cumulative_frames;
  out->stop_reason = LF_STOP_BUDGET_REACHED;
  out->video_extent_bytes = video_extent;
  out->audio_produced_samples = (size_t)frame.audio_count;
  return LF_OK;
}

#ifdef LF_MUHTARI_TESTING
void lf_muhtari_test_seed_progress(lf_muhtari_state *state, uint64_t frames) {
  if (state != NULL) {
    state->cumulative_frames = frames;
  }
}
#endif
