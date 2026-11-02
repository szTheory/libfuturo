#include "libfuturo_internal.h"

#include <nesturbator.h>

#include <string.h>

#ifndef LF_NESTURBATOR_SOURCE_REVISION
#define LF_NESTURBATOR_SOURCE_REVISION "unverified"
#endif

#define LF_NESTURBATOR_INPUT_MASK UINT32_C(0x0000FFFF)
#define LF_NESTURBATOR_VIDEO_WIDTH 256U
#define LF_NESTURBATOR_VIDEO_HEIGHT 240U
#define LF_NESTURBATOR_VIDEO_BYTES_PER_PIXEL 3U
#define LF_NESTURBATOR_AUDIO_RATE 48000U
#define LF_NESTURBATOR_MAX_AUDIO_SAMPLES 799U
#define LF_NESTURBATOR_MAX_CONTENT_BYTES (64U * 1024U * 1024U)
#define LF_NESTURBATOR_NATIVE_PALETTE_ENTRIES 512U

static const char k_profile_id[] = "nesturbator-ntsc-v1";
static const char k_media_identity[] = "nesturbator-save-ram-v1";
static const char k_core_id[] = "nesturbator";
static const char k_configuration_id[] = "nesturbator-default";
static const char k_build_id[] = "nesturbator-" LF_NESTURBATOR_SOURCE_REVISION;

struct lf_nesturbator_state {
  lf_allocate_fn allocate;
  lf_deallocate_fn deallocate;
  void *allocator_context;
  nesturbator *core;
  uint16_t *native_video;
  int16_t *native_audio;
  uint32_t palette[LF_NESTURBATOR_NATIVE_PALETTE_ENTRIES];
  uint64_t cumulative_frames;
  uint64_t cumulative_ticks;
  uint64_t media_generation_base;
  uint32_t pending_buttons;
  size_t content_size_bytes;
  int loaded;
  int positive_advance_started;
  int halted;
  int ticks_valid;
};

static int checked_video_extent(size_t stride, size_t width, size_t height,
                                size_t *extent) {
  const size_t rows_before_last = height - 1U;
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

static void fill_profile(lf_profile *out) {
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = k_profile_id,
      .core_id = k_core_id,
      .build_id = k_build_id,
      .api_revision = NESTURBATOR_ABI_VERSION,
      .behavior_revision = NESTURBATOR_BEHAVIOUR_REVISION,
      .input_mask = LF_NESTURBATOR_INPUT_MASK,
      .max_work_units = 1U,
      .max_guest_units = UINT32_MAX,
      .atomic_quantum_units = 1U,
      .max_overshoot_units = 0U,
      .time_unit = LF_TIME_FRAME,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = LF_VIDEO_RGB24,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_NESTURBATOR_VIDEO_WIDTH,
      .video_height = LF_NESTURBATOR_VIDEO_HEIGHT,
      .video_bytes_per_pixel = LF_NESTURBATOR_VIDEO_BYTES_PER_PIXEL,
      .audio_rate_numerator = LF_NESTURBATOR_AUDIO_RATE,
      .audio_rate_denominator = 1U,
      .audio_channels = 1U,
      .min_video_stride_bytes =
          LF_NESTURBATOR_VIDEO_WIDTH * LF_NESTURBATOR_VIDEO_BYTES_PER_PIXEL,
      .max_audio_samples_per_call = LF_NESTURBATOR_MAX_AUDIO_SAMPLES,
      .media_extent_bytes = 0U,
      .max_content_bytes = LF_NESTURBATOR_MAX_CONTENT_BYTES,
      .effective_configuration_id = k_configuration_id,
      .frame_rate_numerator = 0U,
      .frame_rate_denominator = 0U,
  };
}

static void fill_run_metadata(lf_run_result *out) {
  out->time_unit = LF_TIME_FRAME;
  out->core_tick_time_unit = LF_TIME_NES_HALF_MASTER_TICK;
  out->video_format = LF_VIDEO_RGB24;
  out->audio_encoding = LF_AUDIO_S16_NATIVE;
  out->audio_layout = LF_AUDIO_INTERLEAVED;
  out->video_width = LF_NESTURBATOR_VIDEO_WIDTH;
  out->video_height = LF_NESTURBATOR_VIDEO_HEIGHT;
  out->audio_rate_numerator = LF_NESTURBATOR_AUDIO_RATE;
  out->audio_rate_denominator = 1U;
  out->audio_channels = 1U;
}

static void fill_load_result(const lf_nesturbator_state *state,
                             lf_load_result *out) {
  out->loaded = state != NULL && state->loaded ? 1U : 0U;
  out->content_size_bytes = out->loaded != 0U ? state->content_size_bytes : 0U;
  out->effective_configuration_id =
      out->loaded != 0U ? k_configuration_id : NULL;
}

static void *core_allocate(void *user, size_t bytes) {
  lf_nesturbator_state *state = user;
  return state->allocate(state->allocator_context, bytes);
}

static void core_deallocate(void *user, void *allocation, size_t bytes) {
  lf_nesturbator_state *state = user;
  (void)bytes;
  state->deallocate(state->allocator_context, allocation);
}

static lf_status map_core_status(nesturbator_status status) {
  switch (status) {
    case NESTURBATOR_OK:
      return LF_OK;
    case NESTURBATOR_ERR_NO_MEMORY:
      return LF_RESOURCE_EXHAUSTED;
    case NESTURBATOR_ERR_BUFFER_TOO_SMALL:
      return LF_BUFFER_TOO_SMALL;
    case NESTURBATOR_ERR_ARGUMENT:
    case NESTURBATOR_ERR_STRUCT_SIZE:
    case NESTURBATOR_ERR_ABI:
    case NESTURBATOR_STOP_JAM:
    case NESTURBATOR_ERR_CARTRIDGE:
    case NESTURBATOR_ERR_STATE_FORMAT:
    case NESTURBATOR_ERR_STATE_CARTRIDGE:
    case NESTURBATOR_ERR_STATE_SIZE:
    case NESTURBATOR_ERR_STATE_CHECKSUM:
    case NESTURBATOR_ERR_STATE_INVALID:
      return LF_INVALID_ARGUMENT;
  }
  return LF_INVALID_ARGUMENT;
}

lf_status lf_nesturbator_query_profile(lf_profile *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  fill_profile(out);
  return LF_OK;
}

void lf_nesturbator_destroy(lf_nesturbator_state **owned) {
  lf_nesturbator_state *state = NULL;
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
    nesturbator_destroy(state->core);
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

lf_status lf_nesturbator_create(lf_allocate_fn allocate,
                                lf_deallocate_fn deallocate,
                                void *allocator_context,
                                lf_nesturbator_state **out) {
  lf_nesturbator_state *state = NULL;
  nesturbator_status core_status = NESTURBATOR_OK;
  if (out == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *out = NULL;
  if (allocate == NULL || deallocate == NULL) {
    return LF_INVALID_ARGUMENT;
  }

  state = allocate(allocator_context, sizeof(*state));
  if (state == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memset(state, 0, sizeof(*state));
  state->allocate = allocate;
  state->deallocate = deallocate;
  state->allocator_context = allocator_context;
  state->native_video = allocate(
      allocator_context,
      (size_t)LF_NESTURBATOR_VIDEO_WIDTH * LF_NESTURBATOR_VIDEO_HEIGHT *
          sizeof(state->native_video[0]));
  if (state->native_video == NULL) {
    lf_nesturbator_destroy(&state);
    return LF_RESOURCE_EXHAUSTED;
  }
  state->native_audio = allocate(
      allocator_context,
      (size_t)LF_NESTURBATOR_MAX_AUDIO_SAMPLES *
          sizeof(state->native_audio[0]));
  if (state->native_audio == NULL) {
    lf_nesturbator_destroy(&state);
    return LF_RESOURCE_EXHAUSTED;
  }

  {
    nesturbator_config config;
    const nesturbator_allocator allocator = {
        .alloc = core_allocate,
        .free = core_deallocate,
        .user = state,
    };
    memset(&config, 0, sizeof(config));
    config.size = (uint32_t)sizeof(config);
    config.abi = NESTURBATOR_ABI_VERSION;
    config.allocator = allocator;
    core_status = nesturbator_create(&config, &state->core);
  }
  if (core_status != NESTURBATOR_OK) {
    const lf_status mapped = map_core_status(core_status);
    lf_nesturbator_destroy(&state);
    return mapped;
  }

  nesturbator_get_palette(state->core, state->palette,
                          LF_NESTURBATOR_NATIVE_PALETTE_ENTRIES);
  *out = state;
  return LF_OK;
}

lf_status lf_nesturbator_load(lf_nesturbator_state *state,
                              const lf_load_request *request,
                              lf_load_result *out) {
  nesturbator_status core_status = NESTURBATOR_OK;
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
  if (request->content_size_bytes > LF_NESTURBATOR_MAX_CONTENT_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }

  core_status = nesturbator_load_cartridge(state->core, request->content_data,
                                            request->content_size_bytes);
  if (core_status != NESTURBATOR_OK) {
    return map_core_status(core_status);
  }
  state->loaded = 1;
  state->positive_advance_started = 0;
  state->halted = 0;
  state->content_size_bytes = request->content_size_bytes;
  state->cumulative_frames = 0U;
  state->cumulative_ticks = 0U;
  state->media_generation_base = nesturbator_save_generation(state->core);
  state->ticks_valid = 0;
  state->pending_buttons = 0U;
  fill_load_result(state, out);
  return LF_OK;
}

lf_status lf_nesturbator_set_input(lf_nesturbator_state *state,
                                   const lf_input *input) {
  if (state == NULL || input == NULL ||
      input->struct_size != sizeof(*input) ||
      (input->buttons & ~LF_NESTURBATOR_INPUT_MASK) != 0U) {
    return LF_INVALID_ARGUMENT;
  }
  state->pending_buttons = input->buttons;
  return LF_OK;
}

lf_status lf_nesturbator_advance(lf_nesturbator_state *state,
                                 const lf_run_request *request,
                                 lf_run_result *out) {
  const size_t video_width_bytes =
      (size_t)LF_NESTURBATOR_VIDEO_WIDTH *
      (size_t)LF_NESTURBATOR_VIDEO_BYTES_PER_PIXEL;
  size_t video_extent = 0U;
  nesturbator_input core_input;
  nesturbator_frame frame;
  nesturbator_status core_status = NESTURBATOR_OK;
  size_t y = 0U;
  size_t x = 0U;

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
    out->cumulative_core_ticks = state->cumulative_ticks;
    out->core_ticks_valid = (uint32_t)state->ticks_valid;
  }
  if (state == NULL || request == NULL ||
      request->struct_size != sizeof(*request)) {
    return LF_INVALID_ARGUMENT;
  }
  out->requested_units = request->work_units;
  out->video_stride_bytes = request->video_stride_bytes;
  if (!state->loaded) {
    return LF_INVALID_ARGUMENT;
  }
  if (request->work_units == 0U) {
    out->stop_reason = state->halted ? LF_STOP_CORE_HALTED
                                     : LF_STOP_BUDGET_REACHED;
    if (state->halted) {
      out->core_ticks_valid = 0U;
    }
    return LF_OK;
  }
  if (state->halted) {
    out->stop_reason = LF_STOP_CORE_HALTED;
    out->core_ticks_valid = 0U;
    return LF_OK;
  }
  if (request->work_units > 1U ||
      state->cumulative_frames >= (uint64_t)UINT32_MAX) {
    return LF_LIMIT_EXCEEDED;
  }
  if (request->video_data == NULL || request->audio_data == NULL ||
      request->video_stride_bytes < video_width_bytes) {
    return LF_INVALID_ARGUMENT;
  }
  if (!checked_video_extent(request->video_stride_bytes, video_width_bytes,
                            LF_NESTURBATOR_VIDEO_HEIGHT, &video_extent)) {
    return LF_LIMIT_EXCEEDED;
  }
  if (request->video_capacity_bytes < video_extent ||
      request->audio_capacity_samples < LF_NESTURBATOR_MAX_AUDIO_SAMPLES) {
    return LF_BUFFER_TOO_SMALL;
  }

  memset(&core_input, 0, sizeof(core_input));
  core_input.size = (uint32_t)sizeof(core_input);
  core_input.buttons[0] = (uint8_t)(state->pending_buttons & UINT32_C(0xFF));
  core_input.buttons[1] = (uint8_t)((state->pending_buttons >> 8U) &
                                    UINT32_C(0xFF));
  core_status = nesturbator_set_input(state->core, &core_input);
  if (core_status != NESTURBATOR_OK) {
    return map_core_status(core_status);
  }

  memset(&frame, 0, sizeof(frame));
  frame.size = (uint32_t)sizeof(frame);
  frame.video = state->native_video;
  frame.video_pitch = LF_NESTURBATOR_VIDEO_WIDTH;
  frame.audio = state->native_audio;
  frame.audio_capacity = LF_NESTURBATOR_MAX_AUDIO_SAMPLES;
  state->positive_advance_started = 1;
  core_status = nesturbator_run_frame(state->core, &frame);
  if (core_status == NESTURBATOR_STOP_JAM) {
    state->halted = 1;
    out->stop_reason = LF_STOP_CORE_HALTED;
    out->core_ticks_valid = 0U;
    return LF_OK;
  }
  if (core_status != NESTURBATOR_OK) {
    return map_core_status(core_status);
  }
  if (frame.audio_count < 798U ||
      frame.audio_count > LF_NESTURBATOR_MAX_AUDIO_SAMPLES ||
      frame.ticks <= state->cumulative_ticks ||
      state->cumulative_frames == UINT64_MAX) {
    return LF_INVALID_ARGUMENT;
  }

  for (y = 0U; y < LF_NESTURBATOR_VIDEO_HEIGHT; ++y) {
    for (x = 0U; x < LF_NESTURBATOR_VIDEO_WIDTH; ++x) {
      const uint16_t native_pixel =
          state->native_video[y * LF_NESTURBATOR_VIDEO_WIDTH + x];
      if (native_pixel >= LF_NESTURBATOR_NATIVE_PALETTE_ENTRIES) {
        return LF_INVALID_ARGUMENT;
      }
    }
  }

  for (y = 0U; y < LF_NESTURBATOR_VIDEO_HEIGHT; ++y) {
    const size_t row_offset = y * request->video_stride_bytes;
    for (x = 0U; x < LF_NESTURBATOR_VIDEO_WIDTH; ++x) {
      const size_t pixel_offset = row_offset +
                                  x * LF_NESTURBATOR_VIDEO_BYTES_PER_PIXEL;
      const uint32_t rgb = state->palette[
          state->native_video[y * LF_NESTURBATOR_VIDEO_WIDTH + x]];
      request->video_data[pixel_offset] = (uint8_t)((rgb >> 16U) & 0xFFU);
      request->video_data[pixel_offset + 1U] = (uint8_t)((rgb >> 8U) & 0xFFU);
      request->video_data[pixel_offset + 2U] = (uint8_t)(rgb & 0xFFU);
    }
  }
  memcpy(request->audio_data, state->native_audio,
         (size_t)frame.audio_count * sizeof(request->audio_data[0]));

  state->cumulative_frames += 1U;
  state->cumulative_ticks = frame.ticks;
  state->ticks_valid = 1;
  out->actual_units = 1U;
  out->overshoot_units = 0U;
  out->sampled_buttons = state->pending_buttons;
  out->video_valid = 1U;
  out->audio_valid = 1U;
  out->cumulative_units = state->cumulative_frames;
  out->core_ticks_valid = 1U;
  out->cumulative_core_ticks = frame.ticks;
  out->stop_reason = LF_STOP_BUDGET_REACHED;
  out->video_extent_bytes = video_extent;
  out->audio_produced_samples = frame.audio_count;
  return LF_OK;
}

static lf_status get_save_span(lf_nesturbator_state *state, uint8_t **data,
                               size_t *size) {
  nesturbator_status core_status = NESTURBATOR_OK;
  *data = NULL;
  *size = 0U;
  core_status = nesturbator_get_memory(state->core,
                                       NESTURBATOR_MEMORY_SAVE_RAM, data,
                                       size);
  if (core_status != NESTURBATOR_OK) {
    return map_core_status(core_status);
  }
  if (*data == NULL && *size == 0U) {
    return LF_UNSUPPORTED;
  }
  if (*data == NULL || *size == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (*size > LF_NESTURBATOR_MAX_CONTENT_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }
  return LF_OK;
}

lf_status lf_nesturbator_copy_media(lf_nesturbator_state *state,
                                    uint8_t *destination,
                                    size_t capacity_bytes,
                                    lf_media_info *out) {
  uint8_t *source = NULL;
  size_t extent_bytes = 0U;
  uint64_t guest_generation = 0U;
  lf_status status = LF_OK;
  if (state == NULL || destination == NULL || out == NULL ||
      out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  if (!state->loaded) {
    return LF_INVALID_ARGUMENT;
  }
  status = get_save_span(state, &source, &extent_bytes);
  if (status != LF_OK) {
    return status;
  }
  if (capacity_bytes < extent_bytes) {
    return LF_BUFFER_TOO_SMALL;
  }

  guest_generation = nesturbator_save_generation(state->core);
  if (guest_generation < state->media_generation_base) {
    return LF_INVALID_ARGUMENT;
  }
  guest_generation -= state->media_generation_base;
  memcpy(destination, source, extent_bytes);
  *out = (lf_media_info){
      .struct_size = sizeof(*out),
      .identity = k_media_identity,
      .extent_bytes = extent_bytes,
      .guest_generation = guest_generation,
  };
  return LF_OK;
}

lf_status lf_nesturbator_import_media(lf_nesturbator_state *state,
                                      const char *identity,
                                      const uint8_t *source,
                                      size_t extent_bytes) {
  uint8_t *destination = NULL;
  size_t loaded_extent_bytes = 0U;
  lf_status status = LF_OK;
  if (state == NULL || identity == NULL || identity[0] == '\0' ||
      source == NULL || extent_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (!state->loaded || state->positive_advance_started) {
    return LF_INVALID_ARGUMENT;
  }
  if (strcmp(identity, k_media_identity) != 0) {
    return LF_UNSUPPORTED;
  }
  status = get_save_span(state, &destination, &loaded_extent_bytes);
  if (status != LF_OK) {
    return status;
  }
  if (extent_bytes > LF_NESTURBATOR_MAX_CONTENT_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }
  if (extent_bytes != loaded_extent_bytes) {
    return LF_INVALID_ARGUMENT;
  }

  memcpy(destination, source, extent_bytes);
  return LF_OK;
}
