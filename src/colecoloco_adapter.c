#include "colecoloco_adapter.h"

#include <colecoloco.h>
#include <stdlib.h>
#include <string.h>

#ifndef LF_BUILD_ID
#define LF_BUILD_ID "unversioned"
#endif

_Static_assert(CV_VERSION_MAJOR == 0 && CV_VERSION_MINOR == 6 &&
                   CV_VERSION_PATCH == 0 && CV_BEHAVIOR_REVISION == 3 &&
                   CV_STATE_SCHEMA_VERSION == 1,
               "ColecoLoco provider version mismatch");
_Static_assert(CV_FIRMWARE_SIZE_BYTES == LF_COLECO_FIRMWARE_BYTES &&
                   CV_CARTRIDGE_SIZE_BYTES == LF_COLECO_MAX_CART_BYTES,
               "ColecoLoco media bounds changed");

enum { COLECO_ROW_BYTES = CV_VIDEO_WIDTH * 3 };
#define COLECO_INPUT_MASK UINT32_C(0xF3)

struct lf_colecoloco_state {
  cv_machine *machine;
  uint32_t input;
  uint32_t fields;
  int failed;
  uint8_t indexed[CV_VIDEO_PIXEL_BYTES];
  uint8_t palette[CV_PALETTE_RGB888_BYTES];
  int16_t audio[CV_NTSC_MAX_FIELD_AUDIO_SAMPLES];
};

static int configuration_is_supported(const char *configuration) {
  return configuration == NULL ||
         strcmp(configuration, LF_COLECO_CONFIGURATION_ID) == 0;
}

lf_status lf_colecoloco_query_profile(const char *profile,
                                    const char *configuration, lf_profile *out) {
  (void)profile;
  if (!configuration_is_supported(configuration)) {
    return LF_UNSUPPORTED;
  }
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = LF_COLECO_PROFILE_ID,
      .core_id = "colecoloco",
      .build_id = LF_BUILD_ID,
      .api_revision = 1U,
      .behavior_revision = 1U,
      .input_mask = COLECO_INPUT_MASK,
      .max_work_units = 1U,
      .max_guest_units = UINT32_MAX,
      .atomic_quantum_units = 1U,
      .time_unit = LF_TIME_FRAME,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = LF_VIDEO_RGB24,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = CV_VIDEO_WIDTH,
      .video_height = CV_VIDEO_HEIGHT,
      .video_bytes_per_pixel = 3U,
      .audio_rate_numerator = CV_AUDIO_SAMPLE_RATE_HZ,
      .audio_rate_denominator = 1U,
      .audio_channels = 1U,
      .min_video_stride_bytes = COLECO_ROW_BYTES,
      .max_audio_samples_per_call = CV_NTSC_MAX_FIELD_AUDIO_SAMPLES,
      .max_content_bytes = LF_COLECO_MAX_CONTENT_BYTES,
      .effective_configuration_id = LF_COLECO_CONFIGURATION_ID,
      .frame_rate_numerator = CV_NTSC_CPU_CLOCK_HZ,
      .frame_rate_denominator = CV_NTSC_FIELD_TICKS,
  };
  return LF_OK;
}

lf_status lf_colecoloco_capability(const char *profile,
                                  const char *configuration,
                                  lf_capability capability, uint32_t *supported) {
  (void)profile;
  if (!configuration_is_supported(configuration)) {
    return LF_UNSUPPORTED;
  }
  switch (capability) {
    case LF_CAP_LOGICAL_INPUT:
    case LF_CAP_BOUNDED_EXECUTION:
    case LF_CAP_SOFTWARE_VIDEO:
    case LF_CAP_AUDIO:
      *supported = 1U;
      return LF_OK;
    case LF_CAP_IN_MEMORY_MEDIA_COPY:
    case LF_CAP_SNAPSHOT:
    case LF_CAP_HARDWARE_VIDEO:
    case LF_CAP_CONCURRENT_USE:
      return LF_OK;
  }
  return LF_INVALID_ARGUMENT;
}

lf_status lf_colecoloco_create(lf_colecoloco_state **out) {
  lf_colecoloco_state *state = calloc(1U, sizeof(*state));
  if (state == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  if (cv_get_palette_rgb888(CV_PROFILE_BASE_NTSC, state->palette,
                            sizeof(state->palette)) != CV_STATUS_OK) {
    free(state);
    return LF_UNSUPPORTED;
  }
  *out = state;
  return LF_OK;
}

void lf_colecoloco_destroy(lf_colecoloco_state **owned) {
  lf_colecoloco_state *state = *owned;
  if (state != NULL) {
    cv_machine_destroy(state->machine);
    free(state);
    *owned = NULL;
  }
}

static uint32_t read_le32(const uint8_t *bytes) {
  return (uint32_t)bytes[0] | ((uint32_t)bytes[1] << 8U) |
         ((uint32_t)bytes[2] << 16U) | ((uint32_t)bytes[3] << 24U);
}

lf_status lf_colecoloco_load(lf_colecoloco_state *state,
                            const lf_load_request *request, lf_load_result *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_load_result){.struct_size = sizeof(*out)};
  if (request == NULL || request->struct_size != sizeof(*request) ||
      request->content_data == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (!configuration_is_supported(request->configuration_id)) {
    return LF_UNSUPPORTED;
  }
  if (request->content_size_bytes > LF_COLECO_MAX_CONTENT_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }
  const uint8_t *bytes = request->content_data;
  if (request->content_size_bytes < LF_COLECO_BUNDLE_HEADER_BYTES ||
      memcmp(bytes, "CVB1", 4U) != 0 ||
      read_le32(bytes + 4U) != LF_COLECO_FIRMWARE_BYTES) {
    return LF_INVALID_ARGUMENT;
  }
  const size_t cart_size = read_le32(bytes + 8U);
  if (!lf_coleco_cart_size_supported(cart_size) ||
      request->content_size_bytes !=
          LF_COLECO_BUNDLE_HEADER_BYTES + LF_COLECO_FIRMWARE_BYTES + cart_size) {
    return LF_INVALID_ARGUMENT;
  }

  const cv_machine_config config = {
      .profile = CV_PROFILE_BASE_NTSC,
      .boot_route = CV_BOOT_NORMAL_FIRMWARE,
      .firmware = {bytes + LF_COLECO_BUNDLE_HEADER_BYTES, LF_COLECO_FIRMWARE_BYTES},
  };
  const cv_byte_span cart = {
      bytes + LF_COLECO_BUNDLE_HEADER_BYTES + LF_COLECO_FIRMWARE_BYTES, cart_size,
  };
  cv_machine *candidate = NULL;
  cv_status status = cv_machine_create(&config, &candidate);
  if (status == CV_STATUS_OK) {
    status = cv_machine_load_flat_cartridge(candidate, cart);
  }
  if (status != CV_STATUS_OK) {
    cv_machine_destroy(candidate);
    return status == CV_STATUS_NO_MEMORY ? LF_RESOURCE_EXHAUSTED : LF_UNSUPPORTED;
  }
  cv_machine_destroy(state->machine);
  state->machine = candidate;
  state->fields = 0U;
  state->input = 0U;
  state->failed = 0;
  out->loaded = 1U;
  out->content_size_bytes = request->content_size_bytes;
  out->effective_configuration_id = LF_COLECO_CONFIGURATION_ID;
  return LF_OK;
}

lf_status lf_colecoloco_set_input(lf_colecoloco_state *state,
                                 const lf_input *input) {
  if (input == NULL || input->struct_size != sizeof(*input) ||
      (input->buttons & ~COLECO_INPUT_MASK) != 0U) {
    return LF_INVALID_ARGUMENT;
  }
  state->input = input->buttons;
  return LF_OK;
}

lf_status lf_colecoloco_advance(lf_colecoloco_state *state,
                               const lf_run_request *request, lf_run_result *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_run_result){
      .struct_size = sizeof(*out),
      .stop_reason = LF_STOP_REJECTED,
      .cumulative_units = state->fields,
      .time_unit = LF_TIME_FRAME,
      .video_format = LF_VIDEO_RGB24,
      .video_width = CV_VIDEO_WIDTH,
      .video_height = CV_VIDEO_HEIGHT,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .audio_rate_numerator = CV_AUDIO_SAMPLE_RATE_HZ,
      .audio_rate_denominator = 1U,
      .audio_channels = 1U,
  };
  if (state->machine == NULL || request == NULL ||
      request->struct_size != sizeof(*request)) {
    return LF_INVALID_ARGUMENT;
  }
  out->requested_units = request->work_units;
  if (state->failed) {
    return LF_UNSUPPORTED;
  }
  if (request->work_units == 0U) {
    out->stop_reason = LF_STOP_BUDGET_REACHED;
    return LF_OK;
  }
  if (request->work_units != 1U || state->fields == UINT32_MAX) {
    return LF_LIMIT_EXCEEDED;
  }
  const size_t stride = request->video_stride_bytes;
  if (request->video_data == NULL || request->audio_data == NULL ||
      stride < COLECO_ROW_BYTES || stride > (SIZE_MAX - COLECO_ROW_BYTES) / (CV_VIDEO_HEIGHT - 1U)) {
    return LF_INVALID_ARGUMENT;
  }
  const size_t extent = stride * (CV_VIDEO_HEIGHT - 1U) + COLECO_ROW_BYTES;
  if (request->video_capacity_bytes < extent ||
      request->audio_capacity_samples < CV_NTSC_MAX_FIELD_AUDIO_SAMPLES) {
    return LF_BUFFER_TOO_SMALL;
  }

  const uint32_t buttons = state->input;
  const cv_controller_inputs controller = {.ports = {{
      .directions = ((buttons & 0x10U) ? CV_DIRECTION_NORTH : 0U) |
                    ((buttons & 0x20U) ? CV_DIRECTION_SOUTH : 0U) |
                    ((buttons & 0x40U) ? CV_DIRECTION_WEST : 0U) |
                    ((buttons & 0x80U) ? CV_DIRECTION_EAST : 0U),
      .fire_buttons = buttons & 3U,
  }}};
  const uint64_t tick_begin = (uint64_t)state->fields * CV_NTSC_FIELD_TICKS;
  const uint64_t tick_end = tick_begin + CV_NTSC_FIELD_TICKS;
  cv_advance_result advance;
  cv_video_frame_info frame;
  cv_audio_block_info audio;
  if (cv_machine_set_controller_inputs(state->machine, &controller) != CV_STATUS_OK ||
      cv_machine_advance(state->machine, CV_NTSC_FIELD_TICKS, &advance) != CV_STATUS_OK ||
      advance.ticks_advanced != CV_NTSC_FIELD_TICKS ||
      cv_machine_copy_video_frame(state->machine, state->indexed,
                                  sizeof(state->indexed), &frame) != CV_STATUS_OK ||
      frame.width != CV_VIDEO_WIDTH || frame.height != CV_VIDEO_HEIGHT ||
      frame.row_bytes != CV_VIDEO_WIDTH || frame.pixel_bytes != CV_VIDEO_PIXEL_BYTES ||
      frame.format != CV_VIDEO_FORMAT_PALETTE_INDEX8 ||
      frame.frame_number != (uint64_t)state->fields + 1U ||
      frame.completed_at_tick != tick_end ||
      cv_machine_copy_audio_block(state->machine, state->audio,
                                  CV_NTSC_MAX_FIELD_AUDIO_SAMPLES, &audio) != CV_STATUS_OK ||
      audio.format != CV_AUDIO_FORMAT_S16_MONO ||
      audio.sample_rate_hz != CV_AUDIO_SAMPLE_RATE_HZ ||
      audio.guest_tick_begin != tick_begin || audio.guest_tick_end != tick_end ||
      audio.sample_count > CV_NTSC_MAX_FIELD_AUDIO_SAMPLES) {
    state->failed = 1;
    return LF_UNSUPPORTED;
  }
  for (size_t y = 0; y < CV_VIDEO_HEIGHT; ++y) {
    uint8_t *row = request->video_data + y * stride;
    for (size_t x = 0; x < CV_VIDEO_WIDTH; ++x) {
      size_t index = state->indexed[y * CV_VIDEO_WIDTH + x] & 15U;
      memcpy(row + x * 3U, state->palette + index * 3U, 3U);
    }
  }
  memcpy(request->audio_data, state->audio, audio.sample_count * sizeof(int16_t));
  out->actual_units = 1U;
  out->sampled_buttons = buttons;
  out->cumulative_units = ++state->fields;
  out->stop_reason = LF_STOP_BUDGET_REACHED;
  out->video_stride_bytes = stride;
  out->video_extent_bytes = extent;
  out->video_valid = 1U;
  out->audio_valid = 1U;
  out->audio_produced_samples = audio.sample_count;
  return LF_OK;
}
