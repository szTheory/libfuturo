#include "twentysixhundo_adapter.h"

#include "libfuturo_internal.h"

#include <twentysixhundo/twentysixhundo.h>

#include <limits.h>
#include <string.h>

#ifndef LF_BUILD_ID
#define LF_BUILD_ID "unversioned"
#endif

#ifndef LF_TWENTYSIXHUNDO_SOURCE_REVISION
#error "Twentysixhundo adapter requires the pinned source revision"
#endif

#define LF_TWENTYSIXHUNDO_EXPECTED_SOURCE_REVISION \
  "e7e0a34e666864ff7b904fda1752562ba1dacd98"
#define LF_TWENTYSIXHUNDO_CORE_ID "twentysixhundo"
#define LF_TWENTYSIXHUNDO_BUILD_ID \
  "twentysixhundo-" LF_TWENTYSIXHUNDO_SOURCE_REVISION
#define LF_TWENTYSIXHUNDO_VIDEO_WIDTH 160U
#define LF_TWENTYSIXHUNDO_VIDEO_HEIGHT 192U
#define LF_TWENTYSIXHUNDO_VIDEO_BYTES_PER_PIXEL 3U
#define LF_TWENTYSIXHUNDO_VIDEO_ROW_BYTES \
  ((size_t)LF_TWENTYSIXHUNDO_VIDEO_WIDTH * \
   (size_t)LF_TWENTYSIXHUNDO_VIDEO_BYTES_PER_PIXEL)
#define LF_TWENTYSIXHUNDO_FRAME_LINES 262U
#define LF_TWENTYSIXHUNDO_LINE_COLOR_CLOCKS 228U
#define LF_TWENTYSIXHUNDO_FRAME_COLOR_CLOCKS \
  (LF_TWENTYSIXHUNDO_FRAME_LINES * LF_TWENTYSIXHUNDO_LINE_COLOR_CLOCKS)
#define LF_TWENTYSIXHUNDO_MAX_FRAME_SAMPLES \
  ((size_t)LF_TWENTYSIXHUNDO_FRAME_COLOR_CLOCKS)
#define LF_TWENTYSIXHUNDO_AUDIO_RATE 48000U
#define LF_TWENTYSIXHUNDO_COLOR_CLOCK_RATE 3579545U
#define LF_TWENTYSIXHUNDO_MAX_AUDIO_SAMPLES 802U
#define LF_TWENTYSIXHUNDO_MAX_CONTENT_BYTES 8192U
#define LF_TWENTYSIXHUNDO_FIRST_VISIBLE_LINE 38U
#define LF_TWENTYSIXHUNDO_FIRST_VISIBLE_CLOCK 68U

_Static_assert(TWX_API_VERSION == 1U, "unexpected Twentysixhundo API version");
_Static_assert(TWX_SNAPSHOT_FORMAT_VERSION == 4U,
               "unexpected Twentysixhundo snapshot format");
_Static_assert(LF_TWENTYSIXHUNDO_FRAME_COLOR_CLOCKS <= 65536U,
               "NTSC frame must fit in one native advance");

static const char k_profile_id[] = LF_TWENTYSIXHUNDO_PROFILE_ID;
static const char k_configuration_id[] =
    LF_TWENTYSIXHUNDO_CONFIGURATION_ID;
static const char k_core_id[] = LF_TWENTYSIXHUNDO_CORE_ID;
static const char k_build_id[] = LF_TWENTYSIXHUNDO_BUILD_ID;
static const char k_libfuturo_build_id[] = LF_BUILD_ID;

struct lf_twentysixhundo_state {
  lf_allocate_fn allocate;
  lf_deallocate_fn deallocate;
  void *allocator_context;
  twx_machine *machine;
  twx_av_sample *native_samples;
  uint8_t *staged_video;
  int16_t *staged_audio;
  uint64_t cumulative_frames;
  uint64_t cumulative_color_clocks;
  uint32_t pending_buttons;
  uint32_t audio_phase;
  int32_t audio_filter_previous_input;
  int32_t audio_filter_previous_output;
  uint8_t observed_boundaries_first_interval;
  uint32_t successful_intervals;
  int loaded;
  int halted;
};

static size_t video_extent(size_t stride_bytes) {
  return ((size_t)LF_TWENTYSIXHUNDO_VIDEO_HEIGHT - 1U) * stride_bytes +
         LF_TWENTYSIXHUNDO_VIDEO_ROW_BYTES;
}

static int twentysixhundo_runtime_matches(void) {
  twx_profile_info profile = {0};
  twx_cartridge_info cartridge = {0};
  if (strcmp(LF_TWENTYSIXHUNDO_SOURCE_REVISION,
             LF_TWENTYSIXHUNDO_EXPECTED_SOURCE_REVISION) != 0 ||
      twx_profile_get(TWX_PROFILE_NTSC_COLOR, &profile) != TWX_OK ||
      twx_cartridge_get_info(TWX_CART_BANKED_F8_8K, &cartridge) != TWX_OK) {
    return 0;
  }
  return profile.id == TWX_PROFILE_NTSC_COLOR && profile.name != NULL &&
         strcmp(profile.name, "2600-ntsc-color-joystick-p0") == 0 &&
         profile.color_clocks_per_cpu_cycle_num == 3U &&
         profile.color_clocks_per_cpu_cycle_den == 1U &&
         profile.max_advance_color_clocks >=
             (uint64_t)LF_TWENTYSIXHUNDO_FRAME_COLOR_CLOCKS &&
         cartridge.id == TWX_CART_BANKED_F8_8K &&
         cartridge.name != NULL && strcmp(cartridge.name, "f8-8k") == 0 &&
         cartridge.image_size == (size_t)LF_TWENTYSIXHUNDO_MAX_CONTENT_BYTES &&
         cartridge.bank_count == 2U && cartridge.ram_bytes == 0U;
}

static void fill_profile(lf_profile *out) {
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = k_profile_id,
      .core_id = k_core_id,
      .build_id = k_build_id,
      .api_revision = TWX_API_VERSION,
      .behavior_revision = 1U,
      .input_mask = LF_TWENTYSIXHUNDO_INPUT_MASK,
      .max_work_units = 1U,
      .max_guest_units = UINT32_MAX,
      .atomic_quantum_units = 1U,
      .max_overshoot_units = 0U,
      .time_unit = LF_TIME_FRAME,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = LF_VIDEO_RGB24,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_TWENTYSIXHUNDO_VIDEO_WIDTH,
      .video_height = LF_TWENTYSIXHUNDO_VIDEO_HEIGHT,
      .video_bytes_per_pixel = LF_TWENTYSIXHUNDO_VIDEO_BYTES_PER_PIXEL,
      .audio_rate_numerator = LF_TWENTYSIXHUNDO_AUDIO_RATE,
      .audio_rate_denominator = 1U,
      .audio_channels = 1U,
      .min_video_stride_bytes = LF_TWENTYSIXHUNDO_VIDEO_ROW_BYTES,
      .max_audio_samples_per_call = LF_TWENTYSIXHUNDO_MAX_AUDIO_SAMPLES,
      .media_extent_bytes = 0U,
      .max_content_bytes = LF_TWENTYSIXHUNDO_MAX_CONTENT_BYTES,
      .effective_configuration_id = k_configuration_id,
      .frame_rate_numerator = LF_TWENTYSIXHUNDO_COLOR_CLOCK_RATE,
      .frame_rate_denominator = LF_TWENTYSIXHUNDO_FRAME_COLOR_CLOCKS,
  };
}

static void fill_run_metadata(lf_twentysixhundo_state *state,
                              lf_run_result *out) {
  *out = (lf_run_result){
      .struct_size = sizeof(*out),
      .stop_reason = LF_STOP_REJECTED,
      .time_unit = LF_TIME_FRAME,
      .video_format = LF_VIDEO_RGB24,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_TWENTYSIXHUNDO_VIDEO_WIDTH,
      .video_height = LF_TWENTYSIXHUNDO_VIDEO_HEIGHT,
      .audio_rate_numerator = LF_TWENTYSIXHUNDO_AUDIO_RATE,
      .audio_rate_denominator = 1U,
      .audio_channels = 1U,
      .cumulative_units = state == NULL ? 0U : state->cumulative_frames,
  };
}

static lf_status map_status(twx_status status) {
  switch (status) {
    case TWX_OK:
      return LF_OK;
    case TWX_OUT_OF_MEMORY:
      return LF_RESOURCE_EXHAUSTED;
    case TWX_ADVANCE_LIMIT:
      return LF_LIMIT_EXCEEDED;
    case TWX_UNSUPPORTED_PROFILE:
    case TWX_UNSUPPORTED_CARTRIDGE:
    case TWX_UNSUPPORTED_OUTPUT:
    case TWX_UNSUPPORTED_SNAPSHOT_VERSION:
      return LF_UNSUPPORTED;
    case TWX_INVALID_ARGUMENT:
    case TWX_INVALID_IMAGE_SIZE:
    case TWX_NO_CARTRIDGE:
    case TWX_OUTPUT_TOO_SMALL:
    case TWX_INVALID_SNAPSHOT:
    case TWX_SNAPSHOT_MISMATCH:
      return LF_INVALID_ARGUMENT;
  }
  return LF_UNSUPPORTED;
}

static int configuration_matches(const char *profile_id,
                                 const char *configuration_id) {
  if (profile_id == NULL || strcmp(profile_id, k_profile_id) != 0) {
    return 0;
  }
  return configuration_id == NULL ||
         strcmp(configuration_id, k_configuration_id) == 0;
}

static uint8_t clamp_rgb(int32_t component) {
  if (component < 0) {
    return 0U;
  }
  if (component > 255) {
    return UINT8_MAX;
  }
  return (uint8_t)component;
}

/* This is a small authored display approximation over the documented 7-bit
 * hue/luminance code. It does not reproduce composite encoding, a calibrated
 * television, or a particular Atari palette table. */
static void color_code_to_rgb(uint8_t code, uint8_t rgb[3]) {
  static const int8_t hue_i[16] = {
      64, 59, 45, 24, 0, -24, -45, -59,
      -64, -59, -45, -24, 0, 24, 45, 59};
  static const int8_t hue_q[16] = {
      0, 24, 45, 59, 64, 59, 45, 24,
      0, -24, -45, -59, -64, -59, -45, -24};
  const uint8_t hue = (uint8_t)((code >> 3U) & 15U);
  const int32_t y = (int32_t)(code & 7U) * 32;
  const int32_t i = hue_i[hue];
  const int32_t q = hue_q[hue];
  if (hue == 0U) {
    rgb[0] = (uint8_t)y;
    rgb[1] = (uint8_t)y;
    rgb[2] = (uint8_t)y;
    return;
  }
  rgb[0] = clamp_rgb(y + (956 * i + 621 * q) / 1000);
  rgb[1] = clamp_rgb(y + (-272 * i - 647 * q) / 1000);
  rgb[2] = clamp_rgb(y + (-1106 * i + 1703 * q) / 1000);
}

static void convert_video(const twx_av_sample *samples, uint8_t *destination) {
  static const uint8_t black[3] = {0U, 0U, 0U};
  for (uint32_t row = 0U; row < LF_TWENTYSIXHUNDO_VIDEO_HEIGHT; ++row) {
    const uint32_t native_line =
        row + LF_TWENTYSIXHUNDO_FIRST_VISIBLE_LINE;
    for (uint32_t column = 0U; column < LF_TWENTYSIXHUNDO_VIDEO_WIDTH;
         ++column) {
      const uint32_t native_clock =
          column + LF_TWENTYSIXHUNDO_FIRST_VISIBLE_CLOCK;
      const size_t sample_index =
          (size_t)native_line * LF_TWENTYSIXHUNDO_LINE_COLOR_CLOCKS +
          (size_t)native_clock;
      const twx_av_sample *sample = &samples[sample_index];
      uint8_t rgb[3] = {0U, 0U, 0U};
      uint8_t *pixel = destination +
                       ((size_t)row * LF_TWENTYSIXHUNDO_VIDEO_WIDTH +
                        (size_t)column) *
                           LF_TWENTYSIXHUNDO_VIDEO_BYTES_PER_PIXEL;
      if (sample->color_code >= 128U) {
        return;
      }
      if ((sample->video_flags &
           (TWX_VIDEO_HBLANK | TWX_VIDEO_VBLANK | TWX_VIDEO_VSYNC)) != 0U) {
        memcpy(rgb, black, sizeof(rgb));
      } else {
        color_code_to_rgb(sample->color_code, rgb);
      }
      memcpy(pixel, rgb, sizeof(rgb));
    }
  }
}

static int convert_audio(lf_twentysixhundo_state *state,
                         const twx_av_sample *samples, size_t *written) {
  size_t output_count = 0U;
  size_t index = 0U;
  for (index = 0U; index < LF_TWENTYSIXHUNDO_MAX_FRAME_SAMPLES; ++index) {
    const uint32_t left = (uint32_t)samples[index].audio_channel_0;
    const uint32_t right = (uint32_t)samples[index].audio_channel_1;
    const int32_t input = (int32_t)((left + right) * 1092U);
    if (left > 15U || right > 15U) {
      return 0;
    }
    state->audio_phase += LF_TWENTYSIXHUNDO_AUDIO_RATE;
    if (state->audio_phase >= LF_TWENTYSIXHUNDO_COLOR_CLOCK_RATE) {
      int32_t filtered = 0;
      state->audio_phase -= LF_TWENTYSIXHUNDO_COLOR_CLOCK_RATE;
      filtered = input - state->audio_filter_previous_input +
                 (state->audio_filter_previous_output * 32700) / 32768;
      if (filtered > INT16_MAX) {
        filtered = INT16_MAX;
      } else if (filtered < INT16_MIN) {
        filtered = INT16_MIN;
      }
      state->audio_filter_previous_input = input;
      state->audio_filter_previous_output = filtered;
      if (output_count >= LF_TWENTYSIXHUNDO_MAX_AUDIO_SAMPLES) {
        return 0;
      }
      state->staged_audio[output_count++] = (int16_t)filtered;
    }
  }
  *written = output_count;
  return 1;
}

lf_status lf_twentysixhundo_query_profile(const char *profile_id,
                                          const char *configuration_id,
                                          lf_profile *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_profile){.struct_size = sizeof(*out)};
  if (!configuration_matches(profile_id, configuration_id)) {
    return LF_UNSUPPORTED;
  }
  if (!twentysixhundo_runtime_matches()) {
    return LF_UNSUPPORTED;
  }
  fill_profile(out);
  return LF_OK;
}

lf_status lf_twentysixhundo_capability(const char *profile_id,
                                       const char *configuration_id,
                                       lf_capability capability,
                                       uint32_t *supported) {
  if (supported == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *supported = 0U;
  if (!configuration_matches(profile_id, configuration_id)) {
    return LF_UNSUPPORTED;
  }
  if (!twentysixhundo_runtime_matches()) {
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

lf_status lf_twentysixhundo_create(const char *profile_id,
                                   lf_allocate_fn allocate,
                                   lf_deallocate_fn deallocate,
                                   void *allocator_context,
                                   lf_twentysixhundo_state **out) {
  lf_twentysixhundo_state *state = NULL;
  twx_status twx_result = TWX_OK;
  if (out == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (*out != NULL || profile_id == NULL ||
      strcmp(profile_id, k_profile_id) != 0 || allocate == NULL ||
      deallocate == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (!twentysixhundo_runtime_matches()) {
    return LF_UNSUPPORTED;
  }
  state = allocate(allocator_context, sizeof(*state));
  if (state == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memset(state, 0, sizeof(*state));
  state->allocate = allocate;
  state->deallocate = deallocate;
  state->allocator_context = allocator_context;
  state->native_samples = allocate(
      allocator_context,
      LF_TWENTYSIXHUNDO_MAX_FRAME_SAMPLES * sizeof(state->native_samples[0]));
  state->staged_video = allocate(
      allocator_context,
      (size_t)LF_TWENTYSIXHUNDO_VIDEO_WIDTH *
          (size_t)LF_TWENTYSIXHUNDO_VIDEO_HEIGHT *
          (size_t)LF_TWENTYSIXHUNDO_VIDEO_BYTES_PER_PIXEL);
  state->staged_audio = allocate(
      allocator_context,
      (size_t)LF_TWENTYSIXHUNDO_MAX_AUDIO_SAMPLES *
          sizeof(state->staged_audio[0]));
  if (state->native_samples == NULL || state->staged_video == NULL ||
      state->staged_audio == NULL) {
    lf_twentysixhundo_destroy(&state);
    return LF_RESOURCE_EXHAUSTED;
  }
  twx_result = twx_machine_create(TWX_PROFILE_NTSC_COLOR, &state->machine);
  if (twx_result != TWX_OK || state->machine == NULL) {
    lf_twentysixhundo_destroy(&state);
    return map_status(twx_result);
  }
  *out = state;
  return LF_OK;
}

void lf_twentysixhundo_destroy(lf_twentysixhundo_state **owned) {
  lf_twentysixhundo_state *state = NULL;
  if (owned == NULL || *owned == NULL) {
    return;
  }
  state = *owned;
  *owned = NULL;
  twx_machine_destroy(state->machine);
  if (state->staged_audio != NULL) {
    state->deallocate(state->allocator_context, state->staged_audio);
  }
  if (state->staged_video != NULL) {
    state->deallocate(state->allocator_context, state->staged_video);
  }
  if (state->native_samples != NULL) {
    state->deallocate(state->allocator_context, state->native_samples);
  }
  state->deallocate(state->allocator_context, state);
}

lf_status lf_twentysixhundo_load(lf_twentysixhundo_state *state,
                                 const lf_load_request *request,
                                 lf_load_result *out) {
  twx_status status = TWX_OK;
  if (out != NULL && out->struct_size == sizeof(*out)) {
    *out = (lf_load_result){.struct_size = sizeof(*out)};
  }
  if (state == NULL || request == NULL || out == NULL ||
      request->struct_size != sizeof(*request) ||
      out->struct_size != sizeof(*out) || request->content_data == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (request->configuration_id != NULL &&
      strcmp(request->configuration_id, k_configuration_id) != 0) {
    return LF_UNSUPPORTED;
  }
  if (request->content_size_bytes !=
      (size_t)LF_TWENTYSIXHUNDO_MAX_CONTENT_BYTES) {
    return LF_INVALID_ARGUMENT;
  }
  status = twx_machine_load_cartridge(
      state->machine, TWX_CART_BANKED_F8_8K,
      (const uint8_t *)request->content_data, request->content_size_bytes);
  if (status != TWX_OK) {
    return map_status(status);
  }
  state->loaded = 1;
  state->halted = 0;
  state->pending_buttons = 0U;
  state->cumulative_frames = 0U;
  state->cumulative_color_clocks = 0U;
  state->audio_phase = 0U;
  state->audio_filter_previous_input = 0;
  state->audio_filter_previous_output = 0;
  state->successful_intervals = 0U;
  state->observed_boundaries_first_interval = UINT8_MAX;
  out->loaded = 1U;
  out->content_size_bytes = request->content_size_bytes;
  out->effective_configuration_id = k_configuration_id;
  return LF_OK;
}

lf_status lf_twentysixhundo_set_input(lf_twentysixhundo_state *state,
                                      const lf_input *input) {
  if (state == NULL || input == NULL || input->struct_size != sizeof(*input) ||
      (input->buttons & ~LF_TWENTYSIXHUNDO_INPUT_MASK) != 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->halted) {
    return LF_UNSUPPORTED;
  }
  state->pending_buttons = input->buttons;
  return LF_OK;
}

lf_status lf_twentysixhundo_advance(lf_twentysixhundo_state *state,
                                    const lf_run_request *request,
                                    lf_run_result *out) {
  twx_input input = {0};
  twx_output_buffers output = {0};
  twx_advance_result result = {0};
  lf_status status = LF_OK;
  size_t audio_written = 0U;
  size_t required_video_bytes = 0U;
  size_t row = 0U;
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
  if (!state->loaded) {
    return LF_INVALID_ARGUMENT;
  }
  if (request->work_units == 0U) {
    out->stop_reason = state->halted ? LF_STOP_CORE_HALTED
                                     : LF_STOP_BUDGET_REACHED;
    return LF_OK;
  }
  if (state->halted) {
    out->stop_reason = LF_STOP_CORE_HALTED;
    return LF_OK;
  }
  if (request->work_units > 1U ||
      state->cumulative_frames >= (uint64_t)UINT32_MAX) {
    return LF_LIMIT_EXCEEDED;
  }
  if (request->video_data == NULL ||
      request->audio_data == NULL || request->video_stride_bytes <
                                          LF_TWENTYSIXHUNDO_VIDEO_ROW_BYTES ||
      request->video_stride_bytes >
          (SIZE_MAX - LF_TWENTYSIXHUNDO_VIDEO_ROW_BYTES) /
              (LF_TWENTYSIXHUNDO_VIDEO_HEIGHT - 1U)) {
    return LF_INVALID_ARGUMENT;
  }
  required_video_bytes = video_extent(request->video_stride_bytes);
  if (request->video_capacity_bytes < required_video_bytes ||
      request->audio_capacity_samples < LF_TWENTYSIXHUNDO_MAX_AUDIO_SAMPLES) {
    return LF_BUFFER_TOO_SMALL;
  }
  if (state->cumulative_color_clocks >
          UINT64_MAX - LF_TWENTYSIXHUNDO_FRAME_COLOR_CLOCKS) {
    return LF_LIMIT_EXCEEDED;
  }

  input.joystick_fire =
      (state->pending_buttons & LF_TWENTYSIXHUNDO_INPUT_FIRE) != 0U;
  input.joystick_up =
      (state->pending_buttons & LF_TWENTYSIXHUNDO_INPUT_UP) != 0U;
  input.joystick_down =
      (state->pending_buttons & LF_TWENTYSIXHUNDO_INPUT_DOWN) != 0U;
  input.joystick_left =
      (state->pending_buttons & LF_TWENTYSIXHUNDO_INPUT_LEFT) != 0U;
  input.joystick_right =
      (state->pending_buttons & LF_TWENTYSIXHUNDO_INPUT_RIGHT) != 0U;
  output.samples = state->native_samples;
  output.capacity_color_clocks = LF_TWENTYSIXHUNDO_MAX_FRAME_SAMPLES;
  output.requested_channels = TWX_CAPTURE_VIDEO | TWX_CAPTURE_AUDIO;
  status = map_status(twx_machine_advance(
      state->machine, &input, LF_TWENTYSIXHUNDO_FRAME_COLOR_CLOCKS, &output,
      &result));
  if (status != LF_OK) {
    state->halted = 1;
    return status;
  }
  if (result.stop_reason != TWX_STOP_BUDGET_EXHAUSTED ||
      result.consumed_color_clocks !=
          (uint64_t)LF_TWENTYSIXHUNDO_FRAME_COLOR_CLOCKS ||
      result.samples_written != LF_TWENTYSIXHUNDO_MAX_FRAME_SAMPLES ||
      result.valid_channels != (TWX_CAPTURE_VIDEO | TWX_CAPTURE_AUDIO) ||
      (state->successful_intervals != 0U &&
       result.observed_frame_boundaries != 1U) ||
      (state->successful_intervals == 0U &&
       result.observed_frame_boundaries > 1U)) {
    state->halted = 1;
    return LF_UNSUPPORTED;
  }
  for (size_t index = 0U; index < LF_TWENTYSIXHUNDO_MAX_FRAME_SAMPLES;
       ++index) {
    if (state->native_samples[index].color_code >= 128U ||
        (state->native_samples[index].video_flags &
         ~(TWX_VIDEO_HBLANK | TWX_VIDEO_VBLANK | TWX_VIDEO_VSYNC)) != 0U ||
        state->native_samples[index].audio_channel_0 > 15U ||
        state->native_samples[index].audio_channel_1 > 15U) {
      state->halted = 1;
      return LF_UNSUPPORTED;
    }
  }
  convert_video(state->native_samples, state->staged_video);
  if (!convert_audio(state, state->native_samples, &audio_written) ||
      audio_written == 0U ||
      audio_written > LF_TWENTYSIXHUNDO_MAX_AUDIO_SAMPLES) {
    state->halted = 1;
    return LF_UNSUPPORTED;
  }
  for (row = 0U; row < LF_TWENTYSIXHUNDO_VIDEO_HEIGHT; ++row) {
    memcpy(request->video_data + row * request->video_stride_bytes,
           state->staged_video + row * LF_TWENTYSIXHUNDO_VIDEO_ROW_BYTES,
           LF_TWENTYSIXHUNDO_VIDEO_ROW_BYTES);
  }
  memcpy(request->audio_data, state->staged_audio,
         audio_written * sizeof(state->staged_audio[0]));
  ++state->cumulative_frames;
  state->cumulative_color_clocks +=
      LF_TWENTYSIXHUNDO_FRAME_COLOR_CLOCKS;
  if (state->successful_intervals == 0U) {
    state->observed_boundaries_first_interval =
        (uint8_t)result.observed_frame_boundaries;
  }
  ++state->successful_intervals;
  fill_run_metadata(state, out);
  out->requested_units = 1U;
  out->actual_units = 1U;
  out->sampled_buttons = state->pending_buttons;
  out->video_valid = 1U;
  out->audio_valid = 1U;
  out->video_stride_bytes = request->video_stride_bytes;
  out->video_extent_bytes = required_video_bytes;
  out->audio_produced_samples = audio_written;
  out->stop_reason = LF_STOP_BUDGET_REACHED;
  return LF_OK;
}
