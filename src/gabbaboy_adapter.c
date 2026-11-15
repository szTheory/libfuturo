#include "libfuturo_internal.h"

#include <gabbaboy/gabbaboy.h>

#include <limits.h>
#include <string.h>

#ifndef LF_BUILD_ID
#define LF_BUILD_ID "unversioned"
#endif
#ifndef LF_GABBABOY_SOURCE_REVISION
#define LF_GABBABOY_SOURCE_REVISION "unverified"
#endif
#ifndef LF_GABBABOY_VERSION
#define LF_GABBABOY_VERSION "unverified"
#endif

#define LF_GABBABOY_FRAME_HALF_DOTS UINT64_C(140448)
#define LF_GABBABOY_FIRST_VBLANK_HALF_DOTS UINT64_C(131328)
#define LF_GABBABOY_MAX_INSTRUCTION_HALF_DOTS UINT64_C(48)
#define LF_GABBABOY_MAX_NATIVE_REQUEST \
  (LF_GABBABOY_FRAME_HALF_DOTS + LF_GABBABOY_MAX_INSTRUCTION_HALF_DOTS - 1U)
#define LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES 804U
#define LF_GABBABOY_MAX_AUDIO_SAMPLES \
  ((size_t)LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES * 2U)
#define LF_GABBABOY_VIDEO_WIDTH 160U
#define LF_GABBABOY_VIDEO_HEIGHT 144U
#define LF_GABBABOY_VIDEO_EXTENT \
  ((size_t)LF_GABBABOY_VIDEO_WIDTH * (size_t)LF_GABBABOY_VIDEO_HEIGHT)
#define LF_GABBABOY_ROM_BYTES ((size_t)32768U)
#define LF_GABBABOY_BATTERY_BYTES ((size_t)8192U)
#define LF_GABBABOY_MAX_NATIVE_TIME (UINT64_C(1) << 62U)
#define LF_GABBABOY_INPUT_MASK UINT32_C(0xFF)
#define LF_GABBABOY_RGB24_BYTES_PER_PIXEL 3U

static const char k_dmg_profile_id[] = "gabbaboy-dmg-v1";
static const char k_dmg_configuration_id[] = "gabbaboy-dmg-default";
static const char k_cgb_profile_id[] = "gabbaboy-cgb-v1";
static const char k_cgb_configuration_id[] = "gabbaboy-cgb-default";
static const char k_dmg_battery_identity[] = "gabbaboy-dmg-mbc1-battery-v1";
static const char k_dmg_mbc5_battery_identity[] =
    "gabbaboy-dmg-mbc5-battery-v1";
static const char k_cgb_mbc5_battery_identity[] =
    "gabbaboy-cgb-mbc5-battery-v1";
static const char k_core_id[] = "gabbaboy";

typedef union lf_gabbaboy_frame {
  uint8_t index8[LF_GABBABOY_VIDEO_EXTENT];
  uint16_t rgb555[LF_GABBABOY_VIDEO_EXTENT];
} lf_gabbaboy_frame;

struct lf_gabbaboy_state {
  lf_allocate_fn allocate;
  lf_deallocate_fn deallocate;
  void *allocator_context;
  gbb_instance *core;
  lf_gabbaboy_frame *native_video;
  gbb_audio_frame *native_audio;
  uint64_t cumulative_frames;
  uint64_t instruction_debt;
  uint64_t last_frame_generation;
  uint64_t last_frame_completion_half_dots;
  uint64_t stopped_wait_half_dots;
  uint32_t pending_buttons;
  uint32_t delivered_buttons;
  size_t battery_extent_bytes;
  uint64_t battery_generation_at_load;
  const char *battery_identity;
  int cgb_profile;
  int loaded;
  int positive_advance_started;
  int has_frame;
  int stopped;
};

static lf_status map_core_error(gbb_error error) {
  switch (error) {
    case GBB_OK:
      return LF_OK;
    case GBB_OUT_OF_MEMORY:
      return LF_RESOURCE_EXHAUSTED;
    case GBB_BUFFER_TOO_SMALL:
      return LF_BUFFER_TOO_SMALL;
    case GBB_ROM_TOO_LARGE:
      return LF_LIMIT_EXCEEDED;
    case GBB_UNSUPPORTED_PROFILE:
    case GBB_UNSUPPORTED_CARTRIDGE:
    case GBB_UNSUPPORTED_CARTRIDGE_VARIANT:
    case GBB_UNSUPPORTED_ROM_SIZE:
    case GBB_UNSUPPORTED_RAM_SIZE:
    case GBB_UNSUPPORTED_EXECUTION_MODE:
    case GBB_NO_BATTERY:
    case GBB_NO_RUMBLE:
    case GBB_NO_RTC:
    case GBB_STATE_UNSUPPORTED_VERSION:
    case GBB_STATE_IDENTITY_MISMATCH:
      return LF_UNSUPPORTED;
    case GBB_EVENT_QUEUE_FULL:
      return LF_RESOURCE_EXHAUSTED;
    case GBB_INVALID_EVENT:
    case GBB_INVALID_ARGUMENT:
    case GBB_INVALID_ROM:
    case GBB_ROM_TRUNCATED:
    case GBB_ROM_SIZE_MISMATCH:
    case GBB_BATTERY_SIZE_MISMATCH:
    case GBB_STATE_NO_ROM:
    case GBB_STATE_BAD_FORMAT:
    case GBB_STATE_SIZE_MISMATCH:
    case GBB_STATE_CORRUPT:
    case GBB_STATE_INVALID_CONTENT:
    case GBB_FRAME_NOT_READY:
      return LF_INVALID_ARGUMENT;
  }
  return LF_UNSUPPORTED;
}

static int is_cgb_profile_id(const char *profile_id) {
  return profile_id != NULL && strcmp(profile_id, k_cgb_profile_id) == 0;
}

static int is_known_profile_id(const char *profile_id) {
  return profile_id != NULL &&
         (strcmp(profile_id, k_dmg_profile_id) == 0 ||
          strcmp(profile_id, k_cgb_profile_id) == 0);
}

static int checked_video_extent(size_t stride_bytes, size_t bytes_per_pixel,
                                size_t *extent_bytes) {
  const size_t preceding_rows = (size_t)LF_GABBABOY_VIDEO_HEIGHT - 1U;
  const size_t row_bytes = (size_t)LF_GABBABOY_VIDEO_WIDTH * bytes_per_pixel;
  size_t row_offset = 0U;
  if (extent_bytes == NULL || bytes_per_pixel == 0U ||
      stride_bytes < row_bytes ||
      (preceding_rows != 0U && stride_bytes > SIZE_MAX / preceding_rows)) {
    return 0;
  }
  row_offset = preceding_rows * stride_bytes;
  if (row_bytes > SIZE_MAX - row_offset) {
    return 0;
  }
  *extent_bytes = row_offset + row_bytes;
  return 1;
}

static int info_is_unloaded(const gbb_info *info, int cgb_profile) {
  const gbb_profile expected_profile =
      cgb_profile != 0 ? GBB_PROFILE_CGB_CPU_E : GBB_PROFILE_DMG_CPU_B;
  return info != NULL && info->profile == (uint32_t)expected_profile &&
         info->mode == (uint32_t)GBB_MODE_NONE && info->flags == 0U &&
         info->rom_size_bytes == 0U && info->ram_size_bytes == 0U;
}

static int info_is_selected_rom(const gbb_info *info, int cgb_profile) {
  if (info == NULL ||
      info->profile != (uint32_t)(cgb_profile != 0 ? GBB_PROFILE_CGB_CPU_E
                                                   : GBB_PROFILE_DMG_CPU_B) ||
      (info->flags & GBB_INFO_HAS_ROM) == 0U ||
      (info->flags & (GBB_INFO_HAS_RTC | GBB_INFO_HAS_RUMBLE)) != 0U) {
    return 0;
  }
  if (cgb_profile == 0) {
    const int dmg_mode = info->mode == (uint32_t)GBB_MODE_DMG &&
                         info->cgb_flag == 0U &&
                         info->cgb_support == (uint8_t)GBB_CGB_SUPPORT_NONE;
    const int rom_only = info->cartridge_type == 0U &&
                         info->rom_size_bytes == 32768U &&
                         info->ram_size_bytes == 0U &&
                         (info->flags & GBB_INFO_HAS_BATTERY) == 0U;
    const int mbc1_battery = info->cartridge_type == 0x03U &&
                             info->rom_size_bytes == 32768U &&
                             info->ram_size_bytes == LF_GABBABOY_BATTERY_BYTES &&
                             (info->flags & GBB_INFO_HAS_BATTERY) != 0U;
    const int mbc5_battery = info->cartridge_type == 0x1BU &&
                             info->rom_size_bytes == 32768U &&
                             info->ram_size_bytes == LF_GABBABOY_BATTERY_BYTES &&
                             (info->flags & GBB_INFO_HAS_BATTERY) != 0U;
    return dmg_mode && (rom_only || mbc1_battery || mbc5_battery);
  }
  const int cgb_rom_only =
      info->cartridge_type == 0U && info->rom_size_bytes == 32768U &&
      info->ram_size_bytes == 0U &&
      (info->flags & GBB_INFO_HAS_BATTERY) == 0U &&
      (info->mode == (uint32_t)GBB_MODE_CGB ||
       info->mode == (uint32_t)GBB_MODE_CGB_DMG_COMPAT) &&
      info->cgb_support != (uint8_t)GBB_CGB_SUPPORT_PGB;
  const int cgb_mbc5_battery =
      info->mode == (uint32_t)GBB_MODE_CGB &&
      info->cgb_flag == 0x80U &&
      info->cgb_support == (uint8_t)GBB_CGB_SUPPORT_ENHANCED &&
      info->cartridge_type == 0x1BU && info->rom_size_bytes == 32768U &&
      info->ram_size_bytes == LF_GABBABOY_BATTERY_BYTES &&
      (info->flags & GBB_INFO_HAS_BATTERY) != 0U;
  return cgb_rom_only || cgb_mbc5_battery;
}

lf_status lf_gabbaboy_validate_configuration(const char *profile_id,
                                             const char *configuration_id) {
  if (!is_known_profile_id(profile_id)) {
    return LF_INVALID_ARGUMENT;
  }
  return configuration_id == NULL ||
                 strcmp(configuration_id,
                        is_cgb_profile_id(profile_id)
                            ? k_cgb_configuration_id
                            : k_dmg_configuration_id) == 0
             ? LF_OK : LF_UNSUPPORTED;
}

lf_status lf_gabbaboy_query_profile(const char *profile_id,
                                    const char *configuration_id,
                                    lf_profile *out) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_profile){.struct_size = sizeof(*out)};
  {
    const lf_status status = lf_gabbaboy_validate_configuration(
        profile_id, configuration_id);
    if (status != LF_OK) {
      return status;
    }
  }
  const int cgb_profile = is_cgb_profile_id(profile_id);
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = cgb_profile != 0 ? k_cgb_profile_id : k_dmg_profile_id,
      .core_id = k_core_id,
      .build_id = LF_BUILD_ID,
      .api_revision = 1U,
      .behavior_revision = cgb_profile != 0 ? 2U : 3U,
      .input_mask = LF_GABBABOY_INPUT_MASK,
      .max_work_units = 1U,
      .max_guest_units = UINT32_MAX,
      .atomic_quantum_units = 1U,
      .max_overshoot_units = 0U,
      .time_unit = LF_TIME_FRAME,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = cgb_profile != 0 ? LF_VIDEO_RGB24 : LF_VIDEO_INDEX8,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_GABBABOY_VIDEO_WIDTH,
      .video_height = LF_GABBABOY_VIDEO_HEIGHT,
      .video_bytes_per_pixel = cgb_profile != 0
                                   ? LF_GABBABOY_RGB24_BYTES_PER_PIXEL
                                   : 1U,
      .audio_rate_numerator = 48000U,
      .audio_rate_denominator = 1U,
      .audio_channels = 2U,
      .min_video_stride_bytes = LF_GABBABOY_VIDEO_WIDTH *
                                (cgb_profile != 0
                                     ? LF_GABBABOY_RGB24_BYTES_PER_PIXEL
                                     : 1U),
      .max_audio_samples_per_call = LF_GABBABOY_MAX_AUDIO_SAMPLES,
      .media_extent_bytes = 0U,
      .max_content_bytes = LF_GABBABOY_ROM_BYTES,
      .effective_configuration_id = cgb_profile != 0
                                        ? k_cgb_configuration_id
                                        : k_dmg_configuration_id,
      .frame_rate_numerator = 262144U,
      .frame_rate_denominator = 4389U,
  };
  return LF_OK;
}

void lf_gabbaboy_destroy(lf_gabbaboy_state **owned) {
  lf_gabbaboy_state *state = NULL;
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
    gbb_destroy(state->core);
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

lf_status lf_gabbaboy_create(const char *profile_id,
                             lf_allocate_fn allocate,
                             lf_deallocate_fn deallocate,
                             void *allocator_context,
                             lf_gabbaboy_state **out) {
  lf_gabbaboy_state *state = NULL;
  gbb_info info = {.struct_size = sizeof(info)};
  gbb_error core_error = GBB_OK;
  if (out == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *out = NULL;
  if (!is_known_profile_id(profile_id) || allocate == NULL ||
      deallocate == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  state = (lf_gabbaboy_state *)allocate(allocator_context, sizeof(*state));
  if (state == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memset(state, 0, sizeof(*state));
  state->allocate = allocate;
  state->deallocate = deallocate;
  state->allocator_context = allocator_context;
  state->cgb_profile = is_cgb_profile_id(profile_id);
  state->native_video = (lf_gabbaboy_frame *)allocate(
      allocator_context, sizeof(*state->native_video));
  if (state->native_video == NULL) {
    lf_gabbaboy_destroy(&state);
    return LF_RESOURCE_EXHAUSTED;
  }
  state->native_audio = (gbb_audio_frame *)allocate(
      allocator_context,
      (size_t)LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES *
          sizeof(state->native_audio[0]));
  if (state->native_audio == NULL) {
    lf_gabbaboy_destroy(&state);
    return LF_RESOURCE_EXHAUSTED;
  }
  core_error = gbb_create(state->cgb_profile != 0 ? GBB_PROFILE_CGB_CPU_E
                                                  : GBB_PROFILE_DMG_CPU_B,
                          &state->core);
  if (core_error != GBB_OK) {
    const lf_status status = map_core_error(core_error);
    lf_gabbaboy_destroy(&state);
    return status;
  }
  core_error = gbb_get_info(state->core, &info);
  if (core_error != GBB_OK || !info_is_unloaded(&info, state->cgb_profile)) {
    lf_gabbaboy_destroy(&state);
    return core_error == GBB_OK ? LF_UNSUPPORTED : map_core_error(core_error);
  }
  *out = state;
  return LF_OK;
}

static void fill_load_result(const lf_gabbaboy_state *state,
                             lf_load_result *out) {
  out->loaded = state != NULL && state->loaded != 0 ? 1U : 0U;
  out->content_size_bytes = out->loaded != 0U ? LF_GABBABOY_ROM_BYTES : 0U;
  out->effective_configuration_id =
      out->loaded != 0U
          ? (state->cgb_profile != 0 ? k_cgb_configuration_id
                                     : k_dmg_configuration_id)
          : NULL;
}

lf_status lf_gabbaboy_load(lf_gabbaboy_state *state,
                           const lf_load_request *request,
                           lf_load_result *out) {
  gbb_info candidate_info = {.struct_size = sizeof(candidate_info)};
  gbb_info loaded_info = {.struct_size = sizeof(loaded_info)};
  gbb_error core_error = GBB_OK;
  lf_status status = LF_OK;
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
  status = lf_gabbaboy_validate_configuration(
      state->cgb_profile != 0 ? k_cgb_profile_id : k_dmg_profile_id,
      request->configuration_id);
  if (status != LF_OK) {
    return status;
  }
  if (request->content_size_bytes > LF_GABBABOY_ROM_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }
  core_error = gbb_probe_rom(state->cgb_profile != 0 ? GBB_PROFILE_CGB_CPU_E
                                                     : GBB_PROFILE_DMG_CPU_B,
                             (const uint8_t *)request->content_data,
                             request->content_size_bytes, &candidate_info);
  if (core_error != GBB_OK) {
    return map_core_error(core_error);
  }
  if (!info_is_selected_rom(&candidate_info, state->cgb_profile)) {
    return LF_UNSUPPORTED;
  }
  core_error = gbb_load_rom(state->core,
                            (const uint8_t *)request->content_data,
                            request->content_size_bytes);
  if (core_error != GBB_OK) {
    return map_core_error(core_error);
  }
  core_error = gbb_get_info(state->core, &loaded_info);
  if (core_error != GBB_OK ||
      !info_is_selected_rom(&loaded_info, state->cgb_profile)) {
    return core_error == GBB_OK ? LF_UNSUPPORTED : map_core_error(core_error);
  }
  size_t battery_extent_bytes = 0U;
  uint64_t battery_generation_at_load = 0U;
  if (loaded_info.cartridge_type == 0x03U ||
      loaded_info.cartridge_type == 0x1BU) {
    core_error = gbb_battery_size(state->core, &battery_extent_bytes);
    if (core_error != GBB_OK ||
        battery_extent_bytes != LF_GABBABOY_BATTERY_BYTES) {
      return core_error == GBB_OK ? LF_UNSUPPORTED : map_core_error(core_error);
    }
    core_error = gbb_battery_generation(state->core,
                                        &battery_generation_at_load);
    if (core_error != GBB_OK) {
      return map_core_error(core_error);
    }
  }
  state->loaded = 1;
  state->battery_extent_bytes = battery_extent_bytes;
  state->battery_generation_at_load = battery_generation_at_load;
  state->battery_identity =
      loaded_info.cartridge_type == 0x03U
          ? k_dmg_battery_identity
          : (loaded_info.cartridge_type == 0x1BU
                 ? (state->cgb_profile != 0
                        ? k_cgb_mbc5_battery_identity
                        : k_dmg_mbc5_battery_identity)
                 : NULL);
  state->positive_advance_started = 0;
  state->cumulative_frames = 0U;
  state->instruction_debt = 0U;
  state->last_frame_generation = 0U;
  state->last_frame_completion_half_dots = 0U;
  state->stopped_wait_half_dots = 0U;
  state->pending_buttons = 0U;
  state->delivered_buttons = 0U;
  state->has_frame = 0;
  state->stopped = 0;
  *out = (lf_load_result){
      .struct_size = sizeof(*out),
      .loaded = 1U,
      .content_size_bytes = request->content_size_bytes,
      .effective_configuration_id = state->cgb_profile != 0
                                        ? k_cgb_configuration_id
                                        : k_dmg_configuration_id,
  };
  return LF_OK;
}

lf_status lf_gabbaboy_set_input(lf_gabbaboy_state *state,
                                const lf_input *input) {
  if (state == NULL || input == NULL ||
      input->struct_size != sizeof(*input) ||
      (input->buttons & ~LF_GABBABOY_INPUT_MASK) != 0U) {
    return LF_INVALID_ARGUMENT;
  }
  state->pending_buttons = input->buttons;
  return LF_OK;
}

lf_status lf_gabbaboy_copy_media(lf_gabbaboy_state *state,
                                 uint8_t *destination,
                                 size_t capacity_bytes,
                                 lf_media_info *out) {
  uint8_t *temporary = NULL;
  size_t native_extent_bytes = 0U;
  uint64_t native_generation = 0U;
  gbb_error core_error = GBB_OK;
  if (state == NULL || destination == NULL || out == NULL ||
      out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->loaded == 0) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->battery_extent_bytes != LF_GABBABOY_BATTERY_BYTES ||
      state->battery_identity == NULL) {
    return LF_UNSUPPORTED;
  }
  if (capacity_bytes < state->battery_extent_bytes) {
    return LF_BUFFER_TOO_SMALL;
  }
  core_error = gbb_battery_size(state->core, &native_extent_bytes);
  if (core_error != GBB_OK) {
    return map_core_error(core_error);
  }
  if (native_extent_bytes != state->battery_extent_bytes) {
    return LF_UNSUPPORTED;
  }
  temporary = (uint8_t *)state->allocate(state->allocator_context,
                                         native_extent_bytes);
  if (temporary == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  core_error = gbb_copy_battery(state->core, temporary, native_extent_bytes);
  if (core_error == GBB_OK) {
    core_error = gbb_battery_generation(state->core, &native_generation);
  }
  if (core_error != GBB_OK ||
      native_generation < state->battery_generation_at_load) {
    state->deallocate(state->allocator_context, temporary);
    return core_error == GBB_OK ? LF_UNSUPPORTED : map_core_error(core_error);
  }
  memcpy(destination, temporary, native_extent_bytes);
  *out = (lf_media_info){
      .struct_size = sizeof(*out),
      .identity = state->battery_identity,
      .extent_bytes = native_extent_bytes,
      .guest_generation = native_generation - state->battery_generation_at_load,
  };
  state->deallocate(state->allocator_context, temporary);
  return LF_OK;
}

lf_status lf_gabbaboy_import_media(lf_gabbaboy_state *state,
                                   const char *identity,
                                   const uint8_t *source,
                                   size_t extent_bytes) {
  if (state == NULL || identity == NULL || identity[0] == '\0' ||
      source == NULL || extent_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->loaded == 0) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->battery_extent_bytes != LF_GABBABOY_BATTERY_BYTES ||
      state->battery_identity == NULL) {
    return LF_UNSUPPORTED;
  }
  if (strcmp(identity, state->battery_identity) != 0) {
    return LF_UNSUPPORTED;
  }
  if (extent_bytes != state->battery_extent_bytes) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->positive_advance_started != 0) {
    return LF_INVALID_ARGUMENT;
  }
  return map_core_error(gbb_import_battery(state->core, source, extent_bytes));
}

static lf_status queue_pending_input(lf_gabbaboy_state *state,
                                     uint64_t now_half_dots,
                                     int *out_wake_queued) {
  static const gbb_button buttons[8] = {
      GBB_BUTTON_A, GBB_BUTTON_B, GBB_BUTTON_SELECT, GBB_BUTTON_START,
      GBB_BUTTON_UP, GBB_BUTTON_DOWN, GBB_BUTTON_LEFT, GBB_BUTTON_RIGHT,
  };
  gbb_input_event events[9];
  size_t event_count = 0U;
  const uint32_t changed = state->pending_buttons ^ state->delivered_buttons;
  const uint32_t newly_pressed = changed & state->pending_buttons;
  const int wake_queued = state->stopped != 0 && newly_pressed != 0U;
  gbb_error core_error = GBB_OK;
  if (out_wake_queued == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *out_wake_queued = wake_queued;
  for (size_t bit = 0U; bit < 8U; ++bit) {
    const uint32_t mask = UINT32_C(1) << (uint32_t)bit;
    if ((changed & mask) != 0U && (newly_pressed & mask) != 0U) {
      events[event_count++] = (gbb_input_event){
          .at_half_dots = now_half_dots,
          .kind = GBB_INPUT_BUTTON_PRESS,
          .value = (uint8_t)buttons[bit],
      };
    }
  }
  if (wake_queued != 0) {
    events[event_count++] = (gbb_input_event){
        .at_half_dots = now_half_dots,
        .kind = GBB_INPUT_STOP_WAKE,
        .value = 1U,
    };
  }
  for (size_t bit = 0U; bit < 8U; ++bit) {
    const uint32_t mask = UINT32_C(1) << (uint32_t)bit;
    if ((changed & mask) != 0U && (newly_pressed & mask) == 0U) {
      events[event_count++] = (gbb_input_event){
          .at_half_dots = now_half_dots,
          .kind = GBB_INPUT_BUTTON_RELEASE,
          .value = (uint8_t)buttons[bit],
      };
    }
  }
  if (event_count == 0U) {
    return LF_OK;
  }
  core_error = gbb_queue_events(state->core, events, event_count);
  if (core_error != GBB_OK) {
    return map_core_error(core_error);
  }
  state->delivered_buttons = state->pending_buttons;
  return LF_OK;
}

static void fill_run_metadata(const lf_gabbaboy_state *state,
                              lf_run_result *out) {
  out->time_unit = LF_TIME_FRAME;
  out->core_tick_time_unit = LF_TIME_FRAME;
  out->video_format = state != NULL && state->cgb_profile != 0
                          ? LF_VIDEO_RGB24
                          : LF_VIDEO_INDEX8;
  out->audio_encoding = LF_AUDIO_S16_NATIVE;
  out->audio_layout = LF_AUDIO_INTERLEAVED;
  out->video_width = LF_GABBABOY_VIDEO_WIDTH;
  out->video_height = LF_GABBABOY_VIDEO_HEIGHT;
  out->audio_rate_numerator = 48000U;
  out->audio_rate_denominator = 1U;
  out->audio_channels = 2U;
}

static int rgb555_frame_is_valid(const lf_gabbaboy_state *state) {
  for (size_t pixel = 0U; pixel < LF_GABBABOY_VIDEO_EXTENT; ++pixel) {
    if ((state->native_video->rgb555[pixel] & UINT16_C(0x8000)) != 0U) {
      return 0;
    }
  }
  return 1;
}

static void copy_completed_outputs(lf_gabbaboy_state *state,
                                   const lf_run_request *request,
                                   size_t audio_frames) {
  for (size_t row = 0U; row < (size_t)LF_GABBABOY_VIDEO_HEIGHT; ++row) {
    uint8_t *destination =
        request->video_data + row * request->video_stride_bytes;
    if (state->cgb_profile == 0) {
      memcpy(destination,
             state->native_video->index8 +
                 row * (size_t)LF_GABBABOY_VIDEO_WIDTH,
             (size_t)LF_GABBABOY_VIDEO_WIDTH);
      continue;
    }
    for (size_t column = 0U; column < (size_t)LF_GABBABOY_VIDEO_WIDTH;
         ++column) {
      const uint16_t pixel = state->native_video->rgb555[
          row * (size_t)LF_GABBABOY_VIDEO_WIDTH + column];
      const uint8_t red = (uint8_t)(pixel & UINT16_C(0x001F));
      const uint8_t green = (uint8_t)((pixel >> 5U) & UINT16_C(0x001F));
      const uint8_t blue = (uint8_t)((pixel >> 10U) & UINT16_C(0x001F));
      destination[column * 3U] = (uint8_t)((red << 3U) | (red >> 2U));
      destination[column * 3U + 1U] =
          (uint8_t)((green << 3U) | (green >> 2U));
      destination[column * 3U + 2U] =
          (uint8_t)((blue << 3U) | (blue >> 2U));
    }
  }
  for (size_t frame = 0U; frame < audio_frames; ++frame) {
    request->audio_data[frame * 2U] = state->native_audio[frame].left;
    request->audio_data[frame * 2U + 1U] = state->native_audio[frame].right;
  }
}

lf_status lf_gabbaboy_advance(lf_gabbaboy_state *state,
                              const lf_run_request *request,
                              lf_run_result *out) {
  size_t video_extent_bytes = 0U;
  size_t minimum_video_stride_bytes = 0U;
  size_t audio_frame_count = 0U;
  uint64_t native_request = 0U;
  uint64_t next_debt = 0U;
  uint64_t expected_frame_delta = 0U;
  gbb_input_clock clock = {.struct_size = sizeof(clock)};
  gbb_run_result core_result = {0};
  gbb_frame_info frame_info = {0};
  gbb_error core_error = GBB_OK;
  lf_status status = LF_OK;
  int wake_queued = 0;
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_run_result){
      .struct_size = sizeof(*out),
      .stop_reason = LF_STOP_REJECTED,
  };
  fill_run_metadata(state, out);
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
    out->stop_reason = state->stopped != 0 ? LF_STOP_CORE_HALTED
                                           : LF_STOP_BUDGET_REACHED;
    return LF_OK;
  }
  if (request->work_units > 1U ||
      state->cumulative_frames >= (uint64_t)UINT32_MAX) {
    return LF_LIMIT_EXCEEDED;
  }
  if (request->video_data == NULL || request->audio_data == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  minimum_video_stride_bytes =
      (size_t)LF_GABBABOY_VIDEO_WIDTH *
      (state->cgb_profile != 0 ? LF_GABBABOY_RGB24_BYTES_PER_PIXEL : 1U);
  if (request->video_stride_bytes < minimum_video_stride_bytes) {
    return LF_INVALID_ARGUMENT;
  }
  if (!checked_video_extent(
          request->video_stride_bytes,
          state->cgb_profile != 0 ? LF_GABBABOY_RGB24_BYTES_PER_PIXEL : 1U,
                            &video_extent_bytes)) {
    return LF_LIMIT_EXCEEDED;
  }
  if (request->video_capacity_bytes < video_extent_bytes ||
      request->audio_capacity_samples < LF_GABBABOY_MAX_AUDIO_SAMPLES) {
    return LF_BUFFER_TOO_SMALL;
  }
  native_request = LF_GABBABOY_FRAME_HALF_DOTS + state->instruction_debt;
  if (state->instruction_debt >= LF_GABBABOY_MAX_INSTRUCTION_HALF_DOTS ||
      native_request > LF_GABBABOY_MAX_NATIVE_REQUEST) {
    return LF_UNSUPPORTED;
  }
  core_error = gbb_get_input_clock(state->core, &clock);
  if (core_error != GBB_OK) {
    return map_core_error(core_error);
  }
  if (clock.now_half_dots > LF_GABBABOY_MAX_NATIVE_TIME - native_request) {
    return LF_LIMIT_EXCEEDED;
  }
  status = queue_pending_input(state, clock.now_half_dots, &wake_queued);
  if (status != LF_OK) {
    return status;
  }
  state->positive_advance_started = 1;
  memset(state->native_audio, 0,
         (size_t)LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES *
             sizeof(state->native_audio[0]));
  core_result = gbb_run_audio(state->core, native_request,
                              state->native_audio,
                              (size_t)LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES,
                              &audio_frame_count);
  if (core_result.consumed_half_dots > native_request ||
      audio_frame_count > (size_t)LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES) {
    return LF_UNSUPPORTED;
  }
  if (core_result.reason == GBB_STOP_STOPPED) {
    if (state->stopped != 0 && wake_queued == 0) {
      if (core_result.consumed_half_dots > UINT64_MAX -
              state->stopped_wait_half_dots) {
        return LF_LIMIT_EXCEEDED;
      }
      state->stopped_wait_half_dots += core_result.consumed_half_dots;
    }
    state->stopped = 1;
    out->stop_reason = LF_STOP_CORE_HALTED;
    return LF_OK;
  }
  if (core_result.reason == GBB_STOP_HALTED_IDLE ||
      core_result.reason == GBB_STOP_LOCKUP) {
    out->stop_reason = LF_STOP_CORE_HALTED;
    return LF_OK;
  }
  if (core_result.reason == GBB_STOP_OUTPUT_FULL) {
    return LF_BUFFER_TOO_SMALL;
  }
  if (core_result.reason != GBB_STOP_BUDGET) {
    return LF_UNSUPPORTED;
  }
  next_debt = native_request - core_result.consumed_half_dots;
  if (next_debt >= LF_GABBABOY_MAX_INSTRUCTION_HALF_DOTS) {
    return LF_UNSUPPORTED;
  }
  memset(state->native_video, 0, sizeof(*state->native_video));
  frame_info = (gbb_frame_info){0};
  if (state->cgb_profile != 0) {
    core_error = gbb_copy_frame_rgb555(
        state->core, state->native_video->rgb555,
        sizeof(state->native_video->rgb555),
        (size_t)LF_GABBABOY_VIDEO_WIDTH * sizeof(uint16_t), &frame_info);
  } else {
    core_error = gbb_copy_frame(state->core, state->native_video->index8,
                                sizeof(state->native_video->index8),
                                (size_t)LF_GABBABOY_VIDEO_WIDTH, &frame_info);
  }
  if (core_error != GBB_OK) {
    return core_error == GBB_FRAME_NOT_READY ? LF_UNSUPPORTED
                                              : map_core_error(core_error);
  }
  if (frame_info.width != LF_GABBABOY_VIDEO_WIDTH ||
      frame_info.height != LF_GABBABOY_VIDEO_HEIGHT ||
      frame_info.generation == 0U ||
      (state->cgb_profile != 0 && !rgb555_frame_is_valid(state))) {
    return LF_UNSUPPORTED;
  }
  if (state->has_frame != 0) {
    if (frame_info.generation != state->last_frame_generation + 1U ||
        state->stopped_wait_half_dots >
            UINT64_MAX - LF_GABBABOY_FRAME_HALF_DOTS) {
      return LF_UNSUPPORTED;
    }
    expected_frame_delta = LF_GABBABOY_FRAME_HALF_DOTS +
                           state->stopped_wait_half_dots;
    if (frame_info.completion_half_dots <=
            state->last_frame_completion_half_dots ||
        frame_info.completion_half_dots -
                state->last_frame_completion_half_dots !=
            expected_frame_delta) {
      return LF_UNSUPPORTED;
    }
  } else if (frame_info.generation != 1U) {
    return LF_UNSUPPORTED;
  }
  if (state->cumulative_frames == UINT64_MAX) {
    return LF_LIMIT_EXCEEDED;
  }

  copy_completed_outputs(state, request, audio_frame_count);
  state->instruction_debt = next_debt;
  state->last_frame_generation = frame_info.generation;
  state->last_frame_completion_half_dots = frame_info.completion_half_dots;
  state->stopped_wait_half_dots = 0U;
  state->has_frame = 1;
  state->stopped = 0;
  state->cumulative_frames += 1U;
  out->actual_units = 1U;
  out->overshoot_units = 0U;
  out->sampled_buttons = state->pending_buttons;
  out->video_valid = 1U;
  out->audio_valid = 1U;
  out->cumulative_units = state->cumulative_frames;
  out->stop_reason = LF_STOP_BUDGET_REACHED;
  out->video_extent_bytes = video_extent_bytes;
  out->audio_produced_samples = audio_frame_count * 2U;
  return LF_OK;
}

#if defined(LF_GABBABOY_TESTING)
void lf_gabbaboy_set_cumulative_frames_for_testing(
    lf_gabbaboy_state *state, uint64_t cumulative_frames) {
  if (state != NULL) {
    state->cumulative_frames = cumulative_frames;
  }
}
#endif
