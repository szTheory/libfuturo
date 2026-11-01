#include <libfuturo/libfuturo.h>

#include <nesturbator.h>

#include <stdlib.h>
#include <string.h>

#ifndef LF_BUILD_ID
#define LF_BUILD_ID "unversioned"
#endif

#ifndef LF_NESTURBATOR_SOURCE_REVISION
#define LF_NESTURBATOR_SOURCE_REVISION "unverified"
#endif

#define LF_SYNTHETIC_MAX_WORK_UNITS 4U
#define LF_SYNTHETIC_MAX_GUEST_UNITS 8U
#define LF_SYNTHETIC_INPUT_MASK 3U
#define LF_SYNTHETIC_VIDEO_WIDTH 2U
#define LF_SYNTHETIC_VIDEO_HEIGHT 2U
#define LF_SYNTHETIC_AUDIO_SAMPLES_PER_STEP 2U
#define LF_SYNTHETIC_AUDIO_RATE_NUMERATOR 8000U
#define LF_SYNTHETIC_AUDIO_RATE_DENOMINATOR 1U
#define LF_SYNTHETIC_MEDIA_EXTENT 4U

#define LF_NESTURBATOR_INPUT_MASK UINT32_C(0x0000FFFF)
#define LF_NESTURBATOR_VIDEO_WIDTH 256U
#define LF_NESTURBATOR_VIDEO_HEIGHT 240U
#define LF_NESTURBATOR_VIDEO_BYTES_PER_PIXEL 3U
#define LF_NESTURBATOR_AUDIO_RATE 48000U
#define LF_NESTURBATOR_MAX_AUDIO_SAMPLES 799U
#define LF_NESTURBATOR_MAX_CONTENT_BYTES (64U * 1024U * 1024U)
#define LF_NESTURBATOR_NATIVE_PALETTE_ENTRIES 512U

static const char k_synthetic_profile_id[] = "synthetic-v1";
static const char k_synthetic_core_id[] = "synthetic";
static const char k_synthetic_media_identity[] = "synthetic-media-v1";
static const char k_synthetic_configuration_id[] = "synthetic-default";
static const char k_nesturbator_profile_id[] = "nesturbator-ntsc-v1";
static const char k_nesturbator_core_id[] = "nesturbator";
static const char k_nesturbator_configuration_id[] = "nesturbator-default";
static const char k_nesturbator_build_id[] =
    "nesturbator-" LF_NESTURBATOR_SOURCE_REVISION;

typedef enum lf_owner_kind {
  LF_OWNER_SYNTHETIC = 1,
  LF_OWNER_NESTURBATOR = 2
} lf_owner_kind;

struct lf_instance {
  lf_owner_kind owner_kind;
  uint64_t cumulative_units;
  uint64_t cumulative_core_ticks;
  uint32_t core_ticks_valid;
  uint32_t accumulator;
  uint32_t pending_buttons;
  uint8_t *media;
  uint64_t media_generation;
  lf_allocate_fn allocate;
  lf_deallocate_fn deallocate;
  void *allocator_context;
  nesturbator *real_core;
  uint16_t *native_video;
  int16_t *native_audio;
  uint32_t palette[LF_NESTURBATOR_NATIVE_PALETTE_ENTRIES];
  int loaded;
  int halted;
  size_t content_size_bytes;
};

static void *default_allocate(void *context, size_t bytes) {
  (void)context;
  return malloc(bytes);
}

static void default_deallocate(void *context, void *allocation) {
  (void)context;
  free(allocation);
}

static int is_synthetic_profile(const char *profile_id) {
  return profile_id != NULL &&
         strcmp(profile_id, k_synthetic_profile_id) == 0;
}

static int is_nesturbator_profile(const char *profile_id) {
  return profile_id != NULL && strcmp(profile_id, k_nesturbator_profile_id) == 0;
}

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

static void fill_synthetic_profile(lf_profile *out) {
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = k_synthetic_profile_id,
      .core_id = k_synthetic_core_id,
      .build_id = LF_BUILD_ID,
      .api_revision = 1U,
      .behavior_revision = 1U,
      .input_mask = LF_SYNTHETIC_INPUT_MASK,
      .max_work_units = LF_SYNTHETIC_MAX_WORK_UNITS,
      .max_guest_units = LF_SYNTHETIC_MAX_GUEST_UNITS,
      .atomic_quantum_units = 1U,
      .max_overshoot_units = 0U,
      .time_unit = LF_TIME_SYNTHETIC_STEP,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = LF_VIDEO_GRAY8,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_SYNTHETIC_VIDEO_WIDTH,
      .video_height = LF_SYNTHETIC_VIDEO_HEIGHT,
      .video_bytes_per_pixel = 1U,
      .audio_rate_numerator = LF_SYNTHETIC_AUDIO_RATE_NUMERATOR,
      .audio_rate_denominator = LF_SYNTHETIC_AUDIO_RATE_DENOMINATOR,
      .audio_channels = 1U,
      .min_video_stride_bytes = LF_SYNTHETIC_VIDEO_WIDTH,
      .max_audio_samples_per_call =
          LF_SYNTHETIC_MAX_WORK_UNITS * LF_SYNTHETIC_AUDIO_SAMPLES_PER_STEP,
      .media_extent_bytes = LF_SYNTHETIC_MEDIA_EXTENT,
      .max_content_bytes = 0U,
      .effective_configuration_id = k_synthetic_configuration_id,
  };
}

static void fill_nesturbator_profile(lf_profile *out) {
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = k_nesturbator_profile_id,
      .core_id = k_nesturbator_core_id,
      .build_id = k_nesturbator_build_id,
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
      .effective_configuration_id = k_nesturbator_configuration_id,
  };
}

static void fill_synthetic_run_metadata(lf_run_result *out) {
  out->time_unit = LF_TIME_SYNTHETIC_STEP;
  out->core_tick_time_unit = LF_TIME_SYNTHETIC_STEP;
  out->video_format = LF_VIDEO_GRAY8;
  out->audio_encoding = LF_AUDIO_S16_NATIVE;
  out->audio_layout = LF_AUDIO_INTERLEAVED;
  out->video_width = LF_SYNTHETIC_VIDEO_WIDTH;
  out->video_height = LF_SYNTHETIC_VIDEO_HEIGHT;
  out->audio_rate_numerator = LF_SYNTHETIC_AUDIO_RATE_NUMERATOR;
  out->audio_rate_denominator = LF_SYNTHETIC_AUDIO_RATE_DENOMINATOR;
  out->audio_channels = 1U;
}

static void fill_nesturbator_run_metadata(lf_run_result *out) {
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

static void *nesturbator_allocate(void *user, size_t bytes) {
  lf_instance *instance = user;
  return instance->allocate(instance->allocator_context, bytes);
}

static void nesturbator_deallocate(void *user, void *allocation, size_t bytes) {
  lf_instance *instance = user;
  (void)bytes;
  instance->deallocate(instance->allocator_context, allocation);
}

static void release_instance_payload(lf_instance *instance) {
  if (instance->owner_kind == LF_OWNER_SYNTHETIC) {
    if (instance->media != NULL) {
      instance->deallocate(instance->allocator_context, instance->media);
      instance->media = NULL;
    }
    return;
  }

  if (instance->real_core != NULL) {
    nesturbator_destroy(instance->real_core);
    instance->real_core = NULL;
  }
  if (instance->native_audio != NULL) {
    instance->deallocate(instance->allocator_context, instance->native_audio);
    instance->native_audio = NULL;
  }
  if (instance->native_video != NULL) {
    instance->deallocate(instance->allocator_context, instance->native_video);
    instance->native_video = NULL;
  }
}

static lf_status map_nesturbator_status(nesturbator_status status) {
  switch (status) {
    case NESTURBATOR_OK:
      return LF_OK;
    case NESTURBATOR_ERR_NO_MEMORY:
      return LF_RESOURCE_EXHAUSTED;
    case NESTURBATOR_ERR_BUFFER_TOO_SMALL:
      return LF_BUFFER_TOO_SMALL;
    case NESTURBATOR_ERR_CARTRIDGE:
      return LF_INVALID_ARGUMENT;
    case NESTURBATOR_ERR_ARGUMENT:
    case NESTURBATOR_ERR_STRUCT_SIZE:
    case NESTURBATOR_ERR_ABI:
    case NESTURBATOR_STOP_JAM:
    case NESTURBATOR_ERR_STATE_FORMAT:
    case NESTURBATOR_ERR_STATE_CARTRIDGE:
    case NESTURBATOR_ERR_STATE_SIZE:
    case NESTURBATOR_ERR_STATE_CHECKSUM:
    case NESTURBATOR_ERR_STATE_INVALID:
      return LF_INVALID_ARGUMENT;
  }
  return LF_INVALID_ARGUMENT;
}

static lf_status advance_synthetic(lf_instance *instance,
                                   const lf_run_request *request,
                                   lf_run_result *out) {
  size_t video_extent = 0U;
  size_t audio_samples = 0U;
  uint32_t work_units = request->work_units;
  uint32_t step_index = 0U;

  out->cumulative_units = instance->cumulative_units;
  out->requested_units = work_units;
  out->video_stride_bytes = request->video_stride_bytes;
  if (work_units == 0U) {
    out->stop_reason = LF_STOP_BUDGET_REACHED;
    return LF_OK;
  }

  if (request->video_data == NULL || request->audio_data == NULL ||
      request->video_stride_bytes < LF_SYNTHETIC_VIDEO_WIDTH) {
    return LF_INVALID_ARGUMENT;
  }
  if (!checked_video_extent(request->video_stride_bytes,
                            LF_SYNTHETIC_VIDEO_WIDTH,
                            LF_SYNTHETIC_VIDEO_HEIGHT, &video_extent)) {
    return LF_LIMIT_EXCEEDED;
  }
  if ((size_t)work_units >
      SIZE_MAX / LF_SYNTHETIC_AUDIO_SAMPLES_PER_STEP) {
    return LF_LIMIT_EXCEEDED;
  }
  audio_samples = (size_t)work_units * LF_SYNTHETIC_AUDIO_SAMPLES_PER_STEP;

  if (work_units > LF_SYNTHETIC_MAX_WORK_UNITS ||
      instance->cumulative_units > LF_SYNTHETIC_MAX_GUEST_UNITS ||
      (uint64_t)work_units >
          (uint64_t)LF_SYNTHETIC_MAX_GUEST_UNITS - instance->cumulative_units) {
    return LF_LIMIT_EXCEEDED;
  }
  if (request->video_capacity_bytes < video_extent ||
      request->audio_capacity_samples < audio_samples) {
    return LF_BUFFER_TOO_SMALL;
  }

  for (step_index = 0U; step_index < work_units; ++step_index) {
    const size_t audio_index = (size_t)step_index * 2U;
    instance->cumulative_units += 1U;
    instance->accumulator += instance->pending_buttons + 1U;
    request->audio_data[audio_index] = (int16_t)(instance->accumulator * 16U);
    request->audio_data[audio_index + 1U] =
        (int16_t)-(int32_t)(instance->accumulator * 16U);
  }

  {
    const size_t second_row = request->video_stride_bytes;
    const uint8_t final_step = (uint8_t)instance->cumulative_units;
    const uint8_t final_accumulator = (uint8_t)instance->accumulator;
    request->video_data[0] = final_step;
    request->video_data[1] = final_accumulator;
    request->video_data[second_row] = (uint8_t)instance->pending_buttons;
    request->video_data[second_row + 1U] =
        (uint8_t)(instance->cumulative_units + instance->accumulator);
  }

  instance->media[0] = 76U;
  instance->media[1] = 70U;
  instance->media[2] = (uint8_t)instance->cumulative_units;
  instance->media[3] = (uint8_t)instance->accumulator;
  instance->media_generation = instance->cumulative_units;

  out->actual_units = work_units;
  out->overshoot_units = 0U;
  out->sampled_buttons = instance->pending_buttons;
  out->video_valid = 1U;
  out->audio_valid = 1U;
  out->cumulative_units = instance->cumulative_units;
  out->stop_reason = LF_STOP_BUDGET_REACHED;
  out->video_stride_bytes = request->video_stride_bytes;
  out->video_extent_bytes = video_extent;
  out->audio_produced_samples = audio_samples;
  return LF_OK;
}

static lf_status advance_nesturbator(lf_instance *instance,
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

  fill_nesturbator_run_metadata(out);
  out->requested_units = request->work_units;
  out->video_stride_bytes = request->video_stride_bytes;
  out->cumulative_units = instance->cumulative_units;
  out->cumulative_core_ticks = instance->cumulative_core_ticks;
  out->core_ticks_valid = (uint32_t)instance->core_ticks_valid;

  if (!instance->loaded) {
    return LF_INVALID_ARGUMENT;
  }
  if (request->work_units == 0U) {
    out->stop_reason = instance->halted ? LF_STOP_CORE_HALTED
                                        : LF_STOP_BUDGET_REACHED;
    return LF_OK;
  }
  if (instance->halted) {
    out->stop_reason = LF_STOP_CORE_HALTED;
    out->core_ticks_valid = 0U;
    return LF_OK;
  }
  if (request->work_units > 1U ||
      instance->cumulative_units >= (uint64_t)UINT32_MAX) {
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
  core_input.buttons[0] = (uint8_t)(instance->pending_buttons & UINT32_C(0xFF));
  core_input.buttons[1] = (uint8_t)((instance->pending_buttons >> 8U) &
                                    UINT32_C(0xFF));
  core_status = nesturbator_set_input(instance->real_core, &core_input);
  if (core_status != NESTURBATOR_OK) {
    return map_nesturbator_status(core_status);
  }

  memset(&frame, 0, sizeof(frame));
  frame.size = (uint32_t)sizeof(frame);
  frame.video = instance->native_video;
  frame.video_pitch = LF_NESTURBATOR_VIDEO_WIDTH;
  frame.audio = instance->native_audio;
  frame.audio_capacity = LF_NESTURBATOR_MAX_AUDIO_SAMPLES;
  core_status = nesturbator_run_frame(instance->real_core, &frame);
  if (core_status == NESTURBATOR_STOP_JAM) {
    instance->halted = 1;
    out->stop_reason = LF_STOP_CORE_HALTED;
    out->core_ticks_valid = 0U;
    return LF_OK;
  }
  if (core_status != NESTURBATOR_OK) {
    return map_nesturbator_status(core_status);
  }
  if (frame.audio_count < 798U ||
      frame.audio_count > LF_NESTURBATOR_MAX_AUDIO_SAMPLES ||
      frame.ticks <= instance->cumulative_core_ticks ||
      instance->cumulative_units == UINT64_MAX) {
    return LF_INVALID_ARGUMENT;
  }

  for (y = 0U; y < LF_NESTURBATOR_VIDEO_HEIGHT; ++y) {
    for (x = 0U; x < LF_NESTURBATOR_VIDEO_WIDTH; ++x) {
      const uint16_t native_pixel =
          instance->native_video[y * LF_NESTURBATOR_VIDEO_WIDTH + x];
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
      const uint32_t rgb = instance->palette[
          instance->native_video[y * LF_NESTURBATOR_VIDEO_WIDTH + x]];
      request->video_data[pixel_offset] = (uint8_t)((rgb >> 16U) & 0xFFU);
      request->video_data[pixel_offset + 1U] = (uint8_t)((rgb >> 8U) & 0xFFU);
      request->video_data[pixel_offset + 2U] = (uint8_t)(rgb & 0xFFU);
    }
  }
  memcpy(request->audio_data, instance->native_audio,
         (size_t)frame.audio_count * sizeof(request->audio_data[0]));

  instance->cumulative_units += 1U;
  instance->cumulative_core_ticks = frame.ticks;
  instance->core_ticks_valid = 1;
  out->actual_units = 1U;
  out->overshoot_units = 0U;
  out->sampled_buttons = instance->pending_buttons;
  out->video_valid = 1U;
  out->audio_valid = 1U;
  out->cumulative_units = instance->cumulative_units;
  out->core_ticks_valid = 1U;
  out->cumulative_core_ticks = frame.ticks;
  out->stop_reason = LF_STOP_BUDGET_REACHED;
  out->video_stride_bytes = request->video_stride_bytes;
  out->video_extent_bytes = video_extent;
  out->audio_produced_samples = frame.audio_count;
  return LF_OK;
}

lf_status lf_get_profile(const char *profile_id, lf_profile *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_profile){.struct_size = sizeof(*out)};
  if (is_synthetic_profile(profile_id)) {
    fill_synthetic_profile(out);
    return LF_OK;
  }
  if (is_nesturbator_profile(profile_id)) {
    fill_nesturbator_profile(out);
    return LF_OK;
  }
  return LF_INVALID_ARGUMENT;
}

lf_status lf_get_capability(const char *profile_id, lf_capability capability,
                            uint32_t *supported) {
  if (supported == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *supported = 0U;
  if (!is_synthetic_profile(profile_id) && !is_nesturbator_profile(profile_id)) {
    return LF_INVALID_ARGUMENT;
  }

  switch (capability) {
    case LF_CAP_LOGICAL_INPUT:
    case LF_CAP_BOUNDED_EXECUTION:
    case LF_CAP_SOFTWARE_VIDEO:
    case LF_CAP_AUDIO:
      *supported = 1U;
      return LF_OK;
    case LF_CAP_IN_MEMORY_MEDIA_COPY:
      if (is_synthetic_profile(profile_id)) {
        *supported = 1U;
        return LF_OK;
      }
      return LF_UNSUPPORTED;
    case LF_CAP_SNAPSHOT:
    case LF_CAP_HARDWARE_VIDEO:
    case LF_CAP_CONCURRENT_USE:
      return LF_UNSUPPORTED;
  }
  return LF_INVALID_ARGUMENT;
}

lf_status lf_create(const char *profile_id, const lf_create_options *options,
                    lf_instance **out) {
  lf_allocate_fn allocate = default_allocate;
  lf_deallocate_fn deallocate = default_deallocate;
  void *allocator_context = NULL;
  lf_instance *instance = NULL;

  if (out == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *out = NULL;
  if (!is_synthetic_profile(profile_id) && !is_nesturbator_profile(profile_id)) {
    return LF_INVALID_ARGUMENT;
  }
  if (options != NULL) {
    if (options->struct_size != sizeof(*options) ||
        ((options->allocate == NULL) != (options->deallocate == NULL))) {
      return LF_INVALID_ARGUMENT;
    }
    if (options->allocate != NULL) {
      allocate = options->allocate;
      deallocate = options->deallocate;
      allocator_context = options->allocator_context;
    }
  }

  instance = allocate(allocator_context, sizeof(*instance));
  if (instance == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memset(instance, 0, sizeof(*instance));
  instance->allocate = allocate;
  instance->deallocate = deallocate;
  instance->allocator_context = allocator_context;

  if (is_synthetic_profile(profile_id)) {
    instance->owner_kind = LF_OWNER_SYNTHETIC;
    instance->media = allocate(allocator_context, LF_SYNTHETIC_MEDIA_EXTENT);
    if (instance->media == NULL) {
      deallocate(allocator_context, instance);
      return LF_RESOURCE_EXHAUSTED;
    }
    instance->media[0] = 76U;
    instance->media[1] = 70U;
    instance->media[2] = 0U;
    instance->media[3] = 0U;
    *out = instance;
    return LF_OK;
  }

  instance->owner_kind = LF_OWNER_NESTURBATOR;
  instance->native_video = allocate(
      allocator_context,
      (size_t)LF_NESTURBATOR_VIDEO_WIDTH * LF_NESTURBATOR_VIDEO_HEIGHT *
          sizeof(instance->native_video[0]));
  if (instance->native_video == NULL) {
    deallocate(allocator_context, instance);
    return LF_RESOURCE_EXHAUSTED;
  }
  instance->native_audio = allocate(
      allocator_context,
      (size_t)LF_NESTURBATOR_MAX_AUDIO_SAMPLES *
          sizeof(instance->native_audio[0]));
  if (instance->native_audio == NULL) {
    release_instance_payload(instance);
    deallocate(allocator_context, instance);
    return LF_RESOURCE_EXHAUSTED;
  }

  {
    nesturbator_config config;
    nesturbator_allocator core_allocator = {
        .alloc = nesturbator_allocate,
        .free = nesturbator_deallocate,
        .user = instance,
    };
    nesturbator_status status = NESTURBATOR_OK;
    memset(&config, 0, sizeof(config));
    config.size = (uint32_t)sizeof(config);
    config.abi = NESTURBATOR_ABI_VERSION;
    config.allocator = core_allocator;
    status = nesturbator_create(&config, &instance->real_core);
    if (status != NESTURBATOR_OK) {
      const lf_status mapped = map_nesturbator_status(status);
      release_instance_payload(instance);
      deallocate(allocator_context, instance);
      return mapped;
    }
  }

  nesturbator_get_palette(instance->real_core, instance->palette,
                          LF_NESTURBATOR_NATIVE_PALETTE_ENTRIES);
  *out = instance;
  return LF_OK;
}

lf_status lf_destroy(lf_instance **owned) {
  lf_instance *instance = NULL;
  lf_deallocate_fn deallocate = NULL;
  void *allocator_context = NULL;

  if (owned == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  instance = *owned;
  if (instance == NULL) {
    return LF_OK;
  }

  *owned = NULL;
  deallocate = instance->deallocate;
  allocator_context = instance->allocator_context;
  release_instance_payload(instance);
  deallocate(allocator_context, instance);
  return LF_OK;
}

lf_status lf_set_input(lf_instance *instance, const lf_input *input) {
  uint32_t input_mask = 0U;
  if (instance == NULL || input == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (input->struct_size != sizeof(*input)) {
    return LF_INVALID_ARGUMENT;
  }
  input_mask = instance->owner_kind == LF_OWNER_SYNTHETIC
                   ? LF_SYNTHETIC_INPUT_MASK
                   : LF_NESTURBATOR_INPUT_MASK;
  if ((input->buttons & ~input_mask) != 0U) {
    return LF_INVALID_ARGUMENT;
  }
  instance->pending_buttons = input->buttons;
  return LF_OK;
}

static void fill_load_result(lf_instance *instance, lf_load_result *out) {
  out->loaded = (instance != NULL &&
                 instance->owner_kind == LF_OWNER_NESTURBATOR &&
                 instance->loaded)
                    ? 1U
                    : 0U;
  out->content_size_bytes = out->loaded != 0U
                                ? instance->content_size_bytes
                                : 0U;
  out->effective_configuration_id =
      out->loaded != 0U ? k_nesturbator_configuration_id : NULL;
}

lf_status lf_load(lf_instance *instance, const lf_load_request *request,
                  lf_load_result *out) {
  nesturbator_status core_status = NESTURBATOR_OK;

  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_load_result){.struct_size = sizeof(*out)};
  fill_load_result(instance, out);
  if (instance == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (instance->owner_kind != LF_OWNER_NESTURBATOR) {
    return LF_UNSUPPORTED;
  }
  if (request == NULL || request->struct_size != sizeof(*request) ||
      request->content_data == NULL || request->content_size_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (request->configuration_id != NULL &&
      strcmp(request->configuration_id, k_nesturbator_configuration_id) != 0) {
    return LF_UNSUPPORTED;
  }
  if (request->content_size_bytes > LF_NESTURBATOR_MAX_CONTENT_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }

  core_status = nesturbator_load_cartridge(instance->real_core,
                                            request->content_data,
                                            request->content_size_bytes);
  if (core_status != NESTURBATOR_OK) {
    return map_nesturbator_status(core_status);
  }

  instance->loaded = 1;
  instance->halted = 0;
  instance->content_size_bytes = request->content_size_bytes;
  instance->cumulative_units = 0U;
  instance->cumulative_core_ticks = 0U;
  instance->core_ticks_valid = 0;
  instance->pending_buttons = 0U;
  fill_load_result(instance, out);
  return LF_OK;
}

lf_status lf_advance(lf_instance *instance, const lf_run_request *request,
                     lf_run_result *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_run_result){
      .struct_size = sizeof(*out),
      .stop_reason = LF_STOP_REJECTED,
  };
  if (instance != NULL && instance->owner_kind == LF_OWNER_NESTURBATOR) {
    fill_nesturbator_run_metadata(out);
    out->cumulative_units = instance->cumulative_units;
    out->cumulative_core_ticks = instance->cumulative_core_ticks;
    out->core_ticks_valid = (uint32_t)instance->core_ticks_valid;
  } else {
    fill_synthetic_run_metadata(out);
    if (instance != NULL) {
      out->cumulative_units = instance->cumulative_units;
    }
  }
  if (instance == NULL || request == NULL ||
      request->struct_size != sizeof(*request)) {
    return LF_INVALID_ARGUMENT;
  }
  if (instance->owner_kind == LF_OWNER_NESTURBATOR) {
    return advance_nesturbator(instance, request, out);
  }
  return advance_synthetic(instance, request, out);
}

lf_status lf_copy_media(lf_instance *instance, uint8_t *destination,
                        size_t capacity_bytes, lf_media_info *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  if (instance == NULL || destination == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (instance->owner_kind != LF_OWNER_SYNTHETIC) {
    return LF_UNSUPPORTED;
  }
  if (capacity_bytes < LF_SYNTHETIC_MEDIA_EXTENT) {
    return LF_BUFFER_TOO_SMALL;
  }

  memcpy(destination, instance->media, LF_SYNTHETIC_MEDIA_EXTENT);
  *out = (lf_media_info){
      .struct_size = sizeof(*out),
      .identity = k_synthetic_media_identity,
      .extent_bytes = LF_SYNTHETIC_MEDIA_EXTENT,
      .guest_generation = instance->media_generation,
  };
  return LF_OK;
}
