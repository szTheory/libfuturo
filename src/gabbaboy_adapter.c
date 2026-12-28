#include "libfuturo_internal.h"

#include <gabbaboy/gabbaboy.h>

#include <limits.h>
#include <string.h>

#include "sha256.h"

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
#ifdef LF_WEB_BUILD
#define LF_GABBABOY_CONTENT_LIMIT ((size_t)8U * 1024U * 1024U)
#else
#define LF_GABBABOY_CONTENT_LIMIT LF_GABBABOY_ROM_BYTES
#endif
#define LF_GABBABOY_BATTERY_BYTES ((size_t)8192U)
#define LF_GABBABOY_MAX_NATIVE_TIME (UINT64_C(1) << 62U)
#define LF_GABBABOY_INPUT_MASK UINT32_C(0xFF)
#define LF_GABBABOY_RGB24_BYTES_PER_PIXEL 3U
#define LF_GABBABOY_SNAPSHOT_HEADER_BYTES 512U
#define LF_GABBABOY_MAX_SNAPSHOT_BYTES (1024U * 1024U)
#define LF_GABBABOY_SNAPSHOT_CHECKSUM_BYTES 32U
#define LF_GABBABOY_SNAPSHOT_NATIVE_STATE_FORMAT 2U
#ifndef LF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR
#define LF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR 2U
#endif
#define LF_GABBABOY_SNAPSHOT_ADAPTER_API 1U
#define LF_GABBABOY_SNAPSHOT_ADAPTER_BEHAVIOR 5U
#define LF_GABBABOY_SNAPSHOT_FLAG_POSITIVE_ADVANCE 1U
#define LF_GABBABOY_SNAPSHOT_FLAG_HAS_FRAME 2U
#define LF_GABBABOY_SNAPSHOT_FLAG_STOPPED 4U
#define LF_GABBABOY_SNAPSHOT_KNOWN_FLAGS 7U

enum {
  LF_GABBABOY_SNAPSHOT_MAGIC_OFFSET = 0U,
  LF_GABBABOY_SNAPSHOT_VERSION_OFFSET = 8U,
  LF_GABBABOY_SNAPSHOT_HEADER_SIZE_OFFSET = 12U,
  LF_GABBABOY_SNAPSHOT_TOTAL_SIZE_OFFSET = 16U,
  LF_GABBABOY_SNAPSHOT_NATIVE_SIZE_OFFSET = 24U,
  LF_GABBABOY_SNAPSHOT_CHECKSUM_OFFSET = 32U,
  LF_GABBABOY_SNAPSHOT_LIBFUTURO_BUILD_OFFSET = 64U,
  LF_GABBABOY_SNAPSHOT_GABBABOY_RELEASE_OFFSET = 144U,
  LF_GABBABOY_SNAPSHOT_GABBABOY_SOURCE_OFFSET = 176U,
  LF_GABBABOY_SNAPSHOT_NATIVE_FORMAT_OFFSET = 240U,
  LF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR_OFFSET = 244U,
  LF_GABBABOY_SNAPSHOT_ADAPTER_API_OFFSET = 248U,
  LF_GABBABOY_SNAPSHOT_ADAPTER_BEHAVIOR_OFFSET = 252U,
  LF_GABBABOY_SNAPSHOT_PROFILE_OFFSET = 256U,
  LF_GABBABOY_SNAPSHOT_CONFIGURATION_OFFSET = 288U,
  LF_GABBABOY_SNAPSHOT_OPTIONS_OFFSET = 320U,
  LF_GABBABOY_SNAPSHOT_CONTENT_SIZE_OFFSET = 352U,
  LF_GABBABOY_SNAPSHOT_CONTENT_DIGEST_OFFSET = 360U,
  LF_GABBABOY_SNAPSHOT_CUMULATIVE_FRAMES_OFFSET = 392U,
  LF_GABBABOY_SNAPSHOT_INSTRUCTION_DEBT_OFFSET = 400U,
  LF_GABBABOY_SNAPSHOT_LAST_FRAME_GENERATION_OFFSET = 408U,
  LF_GABBABOY_SNAPSHOT_LAST_FRAME_COMPLETION_OFFSET = 416U,
  LF_GABBABOY_SNAPSHOT_STOPPED_WAIT_OFFSET = 424U,
  LF_GABBABOY_SNAPSHOT_PENDING_BUTTONS_OFFSET = 432U,
  LF_GABBABOY_SNAPSHOT_DELIVERED_BUTTONS_OFFSET = 436U,
  LF_GABBABOY_SNAPSHOT_FLAGS_OFFSET = 440U,
  LF_GABBABOY_SNAPSHOT_NATIVE_CLOCK_DELTA_OFFSET = 444U,
  LF_GABBABOY_SNAPSHOT_RESERVED_OFFSET = 452U,
  LF_GABBABOY_SNAPSHOT_BUILD_ID_BYTES = 80U,
  LF_GABBABOY_SNAPSHOT_RELEASE_BYTES = 32U,
  LF_GABBABOY_SNAPSHOT_SOURCE_BYTES = 64U,
  LF_GABBABOY_SNAPSHOT_PROFILE_BYTES = 32U,
  LF_GABBABOY_SNAPSHOT_CONFIGURATION_BYTES = 32U,
  LF_GABBABOY_SNAPSHOT_OPTIONS_BYTES = 32U,
};

static const uint8_t k_gabbaboy_snapshot_magic[8] = {
    'L', 'F', 'G', 'B', 'S', 'N', 'P', 0U};

static const char k_dmg_profile_id[] = "gabbaboy-dmg-v1";
static const char k_dmg_configuration_id[] = "gabbaboy-dmg-default";
static const char k_cgb_profile_id[] = "gabbaboy-cgb-v1";
static const char k_cgb_configuration_id[] = "gabbaboy-cgb-default";
static const char k_dmg_battery_identity[] = "gabbaboy-dmg-mbc1-battery-v1";
static const char k_dmg_mbc5_battery_identity[] =
    "gabbaboy-dmg-mbc5-battery-v1";
static const char k_cgb_mbc1_battery_identity[] =
    "gabbaboy-cgb-mbc1-battery-v1";
static const char k_cgb_mbc5_battery_identity[] =
    "gabbaboy-cgb-mbc5-battery-v1";
static const char k_core_id[] = "gabbaboy";
static const char k_dmg_options_id[] = "gabbaboy-dmg-options-none-v1";
static const char k_cgb_options_id[] = "gabbaboy-cgb-options-none-v1";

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
  size_t content_size_bytes;
  uint8_t content_digest[32];
  uint64_t battery_generation_at_load;
  const char *battery_identity;
  uint8_t *snapshot_rom;
  int cgb_profile;
  int loaded;
  int positive_advance_started;
  int has_frame;
  int stopped;
  int snapshot_eligible;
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

static int supported_battery_extent(size_t bytes) {
#ifdef LF_WEB_BUILD
  if (bytes == 512U || bytes == 32768U || bytes == GBB_RTC_BLOCK_SIZE ||
      bytes == 8192U + GBB_RTC_BLOCK_SIZE || bytes == 32768U + GBB_RTC_BLOCK_SIZE) return 1;
#endif
  return bytes == LF_GABBABOY_BATTERY_BYTES;
}

static int info_is_selected_rom(const gbb_info *info, int cgb_profile) {
  if (info == NULL ||
      info->profile != (uint32_t)(cgb_profile != 0 ? GBB_PROFILE_CGB_CPU_E
                                                   : GBB_PROFILE_DMG_CPU_B) ||
      (info->flags & GBB_INFO_HAS_ROM) == 0U ||
      (info->flags & GBB_INFO_HAS_RUMBLE) != 0U) {
    return 0;
  }
#ifdef LF_WEB_BUILD
  // The core validates bank counts, ROM size and RAM layout in gbb_probe_rom.
  if (cgb_profile == 0 ? info->mode != GBB_MODE_DMG :
      (info->mode != GBB_MODE_CGB && info->mode != GBB_MODE_CGB_DMG_COMPAT)) {
    return 0;
  }
  switch (info->cartridge_type) {
    case 0x00U: case 0x01U: case 0x02U: case 0x05U: case 0x11U: case 0x12U:
    case 0x19U: case 0x1AU:
      return (info->flags & GBB_INFO_HAS_BATTERY) == 0U;
    case 0x03U: case 0x06U: case 0x0FU: case 0x10U: case 0x13U: case 0x1BU:
      return (info->flags & GBB_INFO_HAS_BATTERY) != 0U &&
             supported_battery_extent((size_t)info->ram_size_bytes +
                 ((info->flags & GBB_INFO_HAS_RTC) ? GBB_RTC_BLOCK_SIZE : 0U));
    default: return 0;
  }
#else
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
  const int cgb_mbc1_battery =
      info->mode == (uint32_t)GBB_MODE_CGB &&
      info->cgb_flag == 0x80U &&
      info->cgb_support == (uint8_t)GBB_CGB_SUPPORT_ENHANCED &&
      info->cartridge_type == 0x03U && info->rom_size_bytes == 32768U &&
      info->ram_size_bytes == LF_GABBABOY_BATTERY_BYTES &&
      (info->flags & GBB_INFO_HAS_BATTERY) != 0U;
  return cgb_rom_only || cgb_mbc5_battery || cgb_mbc1_battery;
#endif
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
      .behavior_revision = cgb_profile != 0 ? 3U : 4U,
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
      .max_content_bytes = LF_GABBABOY_CONTENT_LIMIT,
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
  if (state->snapshot_rom != NULL) {
    deallocate(allocator_context, state->snapshot_rom);
    state->snapshot_rom = NULL;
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
  out->content_size_bytes = out->loaded != 0U ? state->content_size_bytes : 0U;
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
  uint8_t candidate_content_digest[32];
  gbb_error core_error = GBB_OK;
  lf_status status = LF_OK;
  size_t battery_extent_bytes = 0U;
  uint64_t battery_generation_at_load = 0U;
  uint8_t *candidate_snapshot_rom = NULL;
  uint8_t *previous_snapshot_rom = NULL;
  int candidate_snapshot_eligible = 0;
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
  if (request->content_size_bytes > LF_GABBABOY_CONTENT_LIMIT) {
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
  if (!lf_sha256_bytes((const uint8_t *)request->content_data,
                       request->content_size_bytes,
                       candidate_content_digest)) {
    return LF_INVALID_ARGUMENT;
  }
#ifdef LF_WEB_BUILD
  if ((candidate_info.flags & GBB_INFO_HAS_BATTERY) != 0U) {
    battery_extent_bytes = (size_t)candidate_info.ram_size_bytes +
        ((candidate_info.flags & GBB_INFO_HAS_RTC) ? GBB_RTC_BLOCK_SIZE : 0U);
  }
#else
  if (candidate_info.cartridge_type == 0x03U ||
      candidate_info.cartridge_type == 0x1BU) {
    battery_extent_bytes = (size_t)candidate_info.ram_size_bytes;
    if (!supported_battery_extent(battery_extent_bytes)) {
      return LF_UNSUPPORTED;
    }
  }
#endif
  candidate_snapshot_eligible =
      state->cgb_profile == 0 &&
      request->content_size_bytes == LF_GABBABOY_ROM_BYTES &&
      candidate_info.cartridge_type == 0x03U &&
      candidate_info.rom_size_bytes == LF_GABBABOY_ROM_BYTES &&
      candidate_info.ram_size_bytes == LF_GABBABOY_BATTERY_BYTES &&
      (candidate_info.flags & GBB_INFO_HAS_BATTERY) != 0U &&
      (candidate_info.flags & (GBB_INFO_HAS_RTC | GBB_INFO_HAS_RUMBLE)) == 0U;
  // Battery-free web cartridges may run with the LCD disabled or with
  // variable frame timing. Keep the strict diagnostic route separate.
  if (candidate_snapshot_eligible != 0
#ifdef LF_WEB_BUILD
      || battery_extent_bytes == 0U
#endif
      ) {
    candidate_snapshot_rom =
        (uint8_t *)state->allocate(state->allocator_context,
                                   request->content_size_bytes);
    if (candidate_snapshot_rom == NULL) {
      return LF_RESOURCE_EXHAUSTED;
    }
    memcpy(candidate_snapshot_rom, request->content_data,
           request->content_size_bytes);
  }

  /* gbb_probe_rom runs the same content validation as gbb_load_rom without
   * mutating the current instance. Once the replacement succeeds, the pinned
   * core guarantees the battery generation starts at zero. Derive all adapter
   * metadata before that commit so no fallible query can return an error after
   * the core has replaced its guest while this wrapper still describes the
   * previous one. */
  core_error = gbb_load_rom(state->core,
                            (const uint8_t *)request->content_data,
                            request->content_size_bytes);
  if (core_error != GBB_OK) {
    if (candidate_snapshot_rom != NULL) {
      state->deallocate(state->allocator_context, candidate_snapshot_rom);
    }
    return map_core_error(core_error);
  }
  previous_snapshot_rom = state->snapshot_rom;
  state->snapshot_rom = candidate_snapshot_rom;
  candidate_snapshot_rom = NULL;
  if (previous_snapshot_rom != NULL) {
    state->deallocate(state->allocator_context, previous_snapshot_rom);
  }
  state->loaded = 1;
  state->battery_extent_bytes = battery_extent_bytes;
  state->battery_generation_at_load = battery_generation_at_load;
  state->battery_identity =
      candidate_info.cartridge_type == 0x03U
          ? (state->cgb_profile != 0 ? k_cgb_mbc1_battery_identity
                                     : k_dmg_battery_identity)
          : (candidate_info.cartridge_type == 0x1BU
                 ? (state->cgb_profile != 0
                        ? k_cgb_mbc5_battery_identity
                        : k_dmg_mbc5_battery_identity)
                 : NULL);
#ifdef LF_WEB_BUILD
  if (candidate_info.cartridge_type == 0x06U) {
    state->battery_identity = state->cgb_profile ? "gabbaboy-cgb-mbc2-battery-v1"
                                                 : "gabbaboy-dmg-mbc2-battery-v1";
  } else if (candidate_info.cartridge_type == 0x13U) {
    state->battery_identity = state->cgb_profile ? "gabbaboy-cgb-mbc3-battery-v1"
                                                 : "gabbaboy-dmg-mbc3-battery-v1";
  } else if ((candidate_info.flags & GBB_INFO_HAS_RTC) != 0U) {
    state->battery_identity = state->cgb_profile ? "gabbaboy-cgb-mbc3-rtc-v1"
                                                 : "gabbaboy-dmg-mbc3-rtc-v1";
  }
#endif
  state->content_size_bytes = request->content_size_bytes;
  memcpy(state->content_digest, candidate_content_digest,
         sizeof(state->content_digest));
  state->snapshot_eligible = candidate_snapshot_eligible;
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
  if (!supported_battery_extent(state->battery_extent_bytes) ||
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
  if (!supported_battery_extent(state->battery_extent_bytes) ||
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

#ifdef LF_WEB_BUILD
lf_status lf_gabbaboy_catch_up(lf_gabbaboy_state *state, uint32_t seconds) {
  if (!state || !state->loaded || state->positive_advance_started) return LF_INVALID_ARGUMENT;
  return map_core_error(gbb_rtc_catch_up(state->core, seconds));
}
#endif

static void snapshot_put_u32(uint8_t output[4], uint32_t value) {
  for (size_t index = 0U; index < 4U; ++index) {
    output[index] = (uint8_t)(value >> (unsigned int)(index * 8U));
  }
}

static uint32_t snapshot_get_u32(const uint8_t input[4]) {
  uint32_t value = 0U;
  for (size_t index = 0U; index < 4U; ++index) {
    value |= (uint32_t)input[index] << (unsigned int)(index * 8U);
  }
  return value;
}

/* The pinned core exposes its state versions only in the GBBS header: two
 * little-endian u16 fields, format at byte 4 and behaviour at byte 14. */
static int snapshot_native_versions_match(const uint8_t *native,
                                          size_t native_bytes) {
  return native_bytes >= 16U &&
         (uint32_t)(native[4] | ((uint32_t)native[5] << 8U)) ==
             LF_GABBABOY_SNAPSHOT_NATIVE_STATE_FORMAT &&
         (uint32_t)(native[14] | ((uint32_t)native[15] << 8U)) ==
             LF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR;
}

static void snapshot_put_u64(uint8_t output[8], uint64_t value) {
  for (size_t index = 0U; index < 8U; ++index) {
    output[index] = (uint8_t)(value >> (unsigned int)(index * 8U));
  }
}

static uint64_t snapshot_get_u64(const uint8_t input[8]) {
  uint64_t value = 0U;
  for (size_t index = 0U; index < 8U; ++index) {
    value |= (uint64_t)input[index] << (unsigned int)(index * 8U);
  }
  return value;
}

/* Keep the native clock's phase relative to wrapper frame/debt accounting in
 * the envelope. The signed delta covers native time consumed by STOP, HALT,
 * and other early-return paths, where frame count and debt alone cannot
 * reconstruct the clock. */
static int snapshot_compute_native_clock_delta(uint64_t native_clock,
                                               uint64_t cumulative_frames,
                                               uint64_t instruction_debt,
                                               int64_t *out_delta) {
  uint64_t frame_clock = 0U;
  uint64_t magnitude = 0U;
  if (out_delta == NULL ||
      cumulative_frames > UINT64_MAX / LF_GABBABOY_FRAME_HALF_DOTS) {
    return 0;
  }
  frame_clock = cumulative_frames * LF_GABBABOY_FRAME_HALF_DOTS;
  if (native_clock >= frame_clock) {
    magnitude = native_clock - frame_clock;
    if (magnitude > (uint64_t)INT64_MAX - instruction_debt) {
      return 0;
    }
    *out_delta = (int64_t)(magnitude + instruction_debt);
    return 1;
  }
  magnitude = frame_clock - native_clock;
  if (instruction_debt >= magnitude) {
    *out_delta = (int64_t)(instruction_debt - magnitude);
    return 1;
  }
  magnitude -= instruction_debt;
  if (magnitude > (uint64_t)INT64_MAX) {
    return 0;
  }
  *out_delta = -(int64_t)magnitude;
  return 1;
}

static int snapshot_size_to_u64(size_t value, uint64_t *out) {
  if (out == NULL) {
    return 0;
  }
#if SIZE_MAX > UINT64_MAX
  if (value > (size_t)UINT64_MAX) {
    return 0;
  }
#endif
  *out = (uint64_t)value;
  return 1;
}

static int snapshot_u64_to_size(uint64_t value, size_t *out) {
  if (out == NULL) {
    return 0;
  }
#if SIZE_MAX < UINT64_MAX
  if (value > (uint64_t)SIZE_MAX) {
    return 0;
  }
#endif
  *out = (size_t)value;
  return 1;
}

static int snapshot_write_identity(uint8_t *destination, size_t capacity,
                                   const char *identity) {
  const size_t length = identity != NULL ? strlen(identity) : capacity;
  if (destination == NULL || identity == NULL || length >= capacity) {
    return 0;
  }
  memset(destination, 0, capacity);
  memcpy(destination, identity, length);
  return 1;
}

static int snapshot_identity_matches(const uint8_t *encoded, size_t capacity,
                                     const char *identity) {
  const size_t length = identity != NULL ? strlen(identity) : capacity;
  if (encoded == NULL || identity == NULL || length >= capacity ||
      memcmp(encoded, identity, length) != 0) {
    return 0;
  }
  for (size_t index = length; index < capacity; ++index) {
    if (encoded[index] != 0U) {
      return 0;
    }
  }
  return 1;
}

static lf_status get_snapshot_native_size(lf_gabbaboy_state *state,
                                          size_t *native_bytes,
                                          size_t *total_bytes) {
  size_t queried_native_bytes = 0U;
  gbb_error core_error = GBB_OK;
  if (state == NULL || native_bytes == NULL || total_bytes == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->loaded == 0) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->snapshot_rom == NULL) {
    return LF_UNSUPPORTED;
  }
  core_error = gbb_state_size(state->core, &queried_native_bytes);
  if (core_error != GBB_OK) {
    return map_core_error(core_error);
  }
  if (queried_native_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (queried_native_bytes >
      (size_t)LF_GABBABOY_MAX_SNAPSHOT_BYTES -
          (size_t)LF_GABBABOY_SNAPSHOT_HEADER_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }
  *native_bytes = queried_native_bytes;
  *total_bytes = (size_t)LF_GABBABOY_SNAPSHOT_HEADER_BYTES +
                 queried_native_bytes;
  return LF_OK;
}

static uint32_t snapshot_continuation_flags(
    const lf_gabbaboy_state *state) {
  uint32_t flags = 0U;
  if (state->positive_advance_started != 0) {
    flags |= LF_GABBABOY_SNAPSHOT_FLAG_POSITIVE_ADVANCE;
  }
  if (state->has_frame != 0) {
    flags |= LF_GABBABOY_SNAPSHOT_FLAG_HAS_FRAME;
  }
  if (state->stopped != 0) {
    flags |= LF_GABBABOY_SNAPSHOT_FLAG_STOPPED;
  }
  return flags;
}

static int snapshot_build_header(const lf_gabbaboy_state *state,
                                 size_t native_bytes, size_t total_bytes,
                                 uint8_t header[
                                     LF_GABBABOY_SNAPSHOT_HEADER_BYTES]) {
  uint64_t native_bytes_u64 = 0U;
  uint64_t total_bytes_u64 = 0U;
  uint64_t content_size_u64 = 0U;
  int64_t native_clock_delta = 0;
  gbb_input_clock clock = {.struct_size = GBB_INPUT_CLOCK_SIZE_V1};
  if (state == NULL || header == NULL ||
      !snapshot_size_to_u64(native_bytes, &native_bytes_u64) ||
      !snapshot_size_to_u64(total_bytes, &total_bytes_u64) ||
      !snapshot_size_to_u64(state->content_size_bytes, &content_size_u64) ||
      gbb_get_input_clock(state->core, &clock) != GBB_OK ||
      !snapshot_compute_native_clock_delta(
          clock.now_half_dots, state->cumulative_frames,
          state->instruction_debt, &native_clock_delta)) {
    return 0;
  }
  memset(header, 0, LF_GABBABOY_SNAPSHOT_HEADER_BYTES);
  memcpy(header + LF_GABBABOY_SNAPSHOT_MAGIC_OFFSET,
         k_gabbaboy_snapshot_magic, sizeof(k_gabbaboy_snapshot_magic));
  snapshot_put_u32(header + LF_GABBABOY_SNAPSHOT_VERSION_OFFSET, 1U);
  snapshot_put_u32(header + LF_GABBABOY_SNAPSHOT_HEADER_SIZE_OFFSET,
                   LF_GABBABOY_SNAPSHOT_HEADER_BYTES);
  snapshot_put_u64(header + LF_GABBABOY_SNAPSHOT_TOTAL_SIZE_OFFSET,
                   total_bytes_u64);
  snapshot_put_u64(header + LF_GABBABOY_SNAPSHOT_NATIVE_SIZE_OFFSET,
                   native_bytes_u64);
  snapshot_put_u32(header + LF_GABBABOY_SNAPSHOT_NATIVE_FORMAT_OFFSET,
                   LF_GABBABOY_SNAPSHOT_NATIVE_STATE_FORMAT);
  snapshot_put_u32(header + LF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR_OFFSET,
                   LF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR);
  snapshot_put_u32(header + LF_GABBABOY_SNAPSHOT_ADAPTER_API_OFFSET,
                   LF_GABBABOY_SNAPSHOT_ADAPTER_API);
  snapshot_put_u32(header + LF_GABBABOY_SNAPSHOT_ADAPTER_BEHAVIOR_OFFSET,
                   LF_GABBABOY_SNAPSHOT_ADAPTER_BEHAVIOR);
  if (!snapshot_write_identity(
          header + LF_GABBABOY_SNAPSHOT_LIBFUTURO_BUILD_OFFSET,
          LF_GABBABOY_SNAPSHOT_BUILD_ID_BYTES, LF_BUILD_ID) ||
      !snapshot_write_identity(
          header + LF_GABBABOY_SNAPSHOT_GABBABOY_RELEASE_OFFSET,
          LF_GABBABOY_SNAPSHOT_RELEASE_BYTES, LF_GABBABOY_VERSION) ||
      !snapshot_write_identity(
          header + LF_GABBABOY_SNAPSHOT_GABBABOY_SOURCE_OFFSET,
          LF_GABBABOY_SNAPSHOT_SOURCE_BYTES, LF_GABBABOY_SOURCE_REVISION) ||
      !snapshot_write_identity(header + LF_GABBABOY_SNAPSHOT_PROFILE_OFFSET,
                               LF_GABBABOY_SNAPSHOT_PROFILE_BYTES,
                               state->cgb_profile ? k_cgb_profile_id : k_dmg_profile_id) ||
      !snapshot_write_identity(
          header + LF_GABBABOY_SNAPSHOT_CONFIGURATION_OFFSET,
          LF_GABBABOY_SNAPSHOT_CONFIGURATION_BYTES,
          state->cgb_profile ? k_cgb_configuration_id : k_dmg_configuration_id) ||
      !snapshot_write_identity(header + LF_GABBABOY_SNAPSHOT_OPTIONS_OFFSET,
                               LF_GABBABOY_SNAPSHOT_OPTIONS_BYTES,
                               state->cgb_profile ? k_cgb_options_id : k_dmg_options_id)) {
    return 0;
  }
  snapshot_put_u64(header + LF_GABBABOY_SNAPSHOT_CONTENT_SIZE_OFFSET,
                   content_size_u64);
  memcpy(header + LF_GABBABOY_SNAPSHOT_CONTENT_DIGEST_OFFSET,
         state->content_digest, sizeof(state->content_digest));
  snapshot_put_u64(header + LF_GABBABOY_SNAPSHOT_CUMULATIVE_FRAMES_OFFSET,
                   state->cumulative_frames);
  snapshot_put_u64(header + LF_GABBABOY_SNAPSHOT_INSTRUCTION_DEBT_OFFSET,
                   state->instruction_debt);
  snapshot_put_u64(
      header + LF_GABBABOY_SNAPSHOT_LAST_FRAME_GENERATION_OFFSET,
      state->last_frame_generation);
  snapshot_put_u64(
      header + LF_GABBABOY_SNAPSHOT_LAST_FRAME_COMPLETION_OFFSET,
      state->last_frame_completion_half_dots);
  snapshot_put_u64(header + LF_GABBABOY_SNAPSHOT_STOPPED_WAIT_OFFSET,
                   state->stopped_wait_half_dots);
  snapshot_put_u32(header + LF_GABBABOY_SNAPSHOT_PENDING_BUTTONS_OFFSET,
                   state->pending_buttons);
  snapshot_put_u32(header + LF_GABBABOY_SNAPSHOT_DELIVERED_BUTTONS_OFFSET,
                   state->delivered_buttons);
  snapshot_put_u32(header + LF_GABBABOY_SNAPSHOT_FLAGS_OFFSET,
                   snapshot_continuation_flags(state));
  snapshot_put_u64(header + LF_GABBABOY_SNAPSHOT_NATIVE_CLOCK_DELTA_OFFSET,
                   (uint64_t)native_clock_delta);
  return 1;
}

static int snapshot_continuation_is_valid(int strict, uint64_t cumulative_frames,
                                          uint64_t instruction_debt,
                                          uint64_t last_frame_generation,
                                          uint64_t last_frame_completion,
                                          uint64_t stopped_wait,
                                          uint32_t pending_buttons,
                                          uint32_t delivered_buttons,
                                          uint32_t flags) {
  const int positive_advance =
      (flags & LF_GABBABOY_SNAPSHOT_FLAG_POSITIVE_ADVANCE) != 0U;
  const int has_frame = (flags & LF_GABBABOY_SNAPSHOT_FLAG_HAS_FRAME) != 0U;
  const int stopped = (flags & LF_GABBABOY_SNAPSHOT_FLAG_STOPPED) != 0U;
  if ((flags & ~(uint32_t)LF_GABBABOY_SNAPSHOT_KNOWN_FLAGS) != 0U ||
      (pending_buttons & ~LF_GABBABOY_INPUT_MASK) != 0U ||
      (delivered_buttons & ~LF_GABBABOY_INPUT_MASK) != 0U ||
      cumulative_frames > (uint64_t)UINT32_MAX ||
      instruction_debt >= LF_GABBABOY_MAX_INSTRUCTION_HALF_DOTS ||
      last_frame_completion > LF_GABBABOY_MAX_NATIVE_TIME ||
      stopped_wait > LF_GABBABOY_MAX_NATIVE_TIME ||
      (has_frame &&
       (cumulative_frames == 0U ||
        (strict && last_frame_generation != cumulative_frames) ||
        last_frame_completion == 0U)) ||
      (!has_frame &&
       ((strict && cumulative_frames != 0U) || last_frame_generation != 0U ||
        last_frame_completion != 0U)) ||
      (!positive_advance &&
       (cumulative_frames != 0U || instruction_debt != 0U ||
        delivered_buttons != 0U || has_frame || stopped)) ||
      (stopped && !positive_advance) || (stopped_wait != 0U && !stopped)) {
    return 0;
  }
  return 1;
}

static lf_status snapshot_compute_checksum(
    lf_gabbaboy_state *state,
    const uint8_t header[LF_GABBABOY_SNAPSHOT_HEADER_BYTES],
    const uint8_t *native_payload, size_t native_bytes, size_t total_bytes,
    uint8_t checksum[LF_GABBABOY_SNAPSHOT_CHECKSUM_BYTES]) {
  uint8_t *input = NULL;
  size_t input_bytes = 0U;
  size_t cursor = 0U;
  int hash_ok = 0;
  if (state == NULL || header == NULL || native_payload == NULL ||
      checksum == NULL || total_bytes < LF_GABBABOY_SNAPSHOT_HEADER_BYTES ||
      native_bytes != total_bytes - LF_GABBABOY_SNAPSHOT_HEADER_BYTES) {
    return LF_INVALID_ARGUMENT;
  }
  input_bytes = total_bytes -
                (size_t)LF_GABBABOY_SNAPSHOT_CHECKSUM_BYTES;
  input = (uint8_t *)state->allocate(state->allocator_context, input_bytes);
  if (input == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memcpy(input + cursor, header, LF_GABBABOY_SNAPSHOT_CHECKSUM_OFFSET);
  cursor += LF_GABBABOY_SNAPSHOT_CHECKSUM_OFFSET;
  memcpy(input + cursor,
         header + LF_GABBABOY_SNAPSHOT_CHECKSUM_OFFSET +
             LF_GABBABOY_SNAPSHOT_CHECKSUM_BYTES,
         LF_GABBABOY_SNAPSHOT_HEADER_BYTES -
             (LF_GABBABOY_SNAPSHOT_CHECKSUM_OFFSET +
              LF_GABBABOY_SNAPSHOT_CHECKSUM_BYTES));
  cursor += LF_GABBABOY_SNAPSHOT_HEADER_BYTES -
            (LF_GABBABOY_SNAPSHOT_CHECKSUM_OFFSET +
             LF_GABBABOY_SNAPSHOT_CHECKSUM_BYTES);
  memcpy(input + cursor, native_payload, native_bytes);
  cursor += native_bytes;
  if (cursor != input_bytes) {
    state->deallocate(state->allocator_context, input);
    return LF_INVALID_ARGUMENT;
  }
  hash_ok = lf_sha256_bytes(input, input_bytes, checksum);
  state->deallocate(state->allocator_context, input);
  return hash_ok != 0 ? LF_OK : LF_INVALID_ARGUMENT;
}

static lf_status map_snapshot_load_error(gbb_error error);

static lf_status snapshot_validate_native_timing(
    lf_gabbaboy_state *state, const uint8_t *native_payload,
    size_t native_bytes, int has_frame, int stopped,
    uint64_t cumulative_frames, uint64_t instruction_debt,
    uint64_t last_frame_generation, uint64_t last_frame_completion,
    uint64_t stopped_wait, uint32_t pending_buttons,
    uint32_t delivered_buttons, uint64_t encoded_native_clock_delta,
    uint32_t flags) {
  gbb_instance *candidate = NULL;
  lf_gabbaboy_frame *candidate_video = NULL;
  gbb_audio_frame *candidate_audio = NULL;
  uint8_t *probe_video = NULL;
  uint8_t *pristine_native_payload = NULL;
  uint8_t *snapshot_battery = NULL;
  int16_t *probe_audio = NULL;
  gbb_error core_error = GBB_OK;
  gbb_input_clock clock = {.struct_size = GBB_INPUT_CLOCK_SIZE_V1};
  gbb_frame_info frame_info = {0};
  uint64_t elapsed_after_frame = 0U;
  int64_t expected_native_clock_delta = 0;
  lf_status status = LF_INVALID_ARGUMENT;
  if (state == NULL || state->snapshot_rom == NULL ||
      native_payload == NULL || native_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  core_error = gbb_create(state->cgb_profile ? GBB_PROFILE_CGB_CPU_E : GBB_PROFILE_DMG_CPU_B,
                          &candidate);
  if (core_error != GBB_OK) {
    return map_core_error(core_error);
  }
  candidate_video = (lf_gabbaboy_frame *)state->allocate(
      state->allocator_context, sizeof(*candidate_video));
  if (candidate_video == NULL) {
    status = LF_RESOURCE_EXHAUSTED;
    goto cleanup;
  }
  core_error = gbb_load_rom(candidate, state->snapshot_rom,
                            state->content_size_bytes);
  if (core_error != GBB_OK) {
    status = map_core_error(core_error);
    goto cleanup;
  }
  if ((flags & LF_GABBABOY_SNAPSHOT_FLAG_POSITIVE_ADVANCE) == 0U) {
    pristine_native_payload = (uint8_t *)state->allocate(
        state->allocator_context, native_bytes);
    if (pristine_native_payload == NULL) {
      status = LF_RESOURCE_EXHAUSTED;
      goto cleanup;
    }
    core_error =
        gbb_save_state(candidate, pristine_native_payload, native_bytes);
    if (core_error != GBB_OK) {
      status = map_core_error(core_error);
      goto cleanup;
    }
  }
  core_error = gbb_load_state(candidate, native_payload, native_bytes);
  if (core_error != GBB_OK) {
    status = map_snapshot_load_error(core_error);
    goto cleanup;
  }
  if ((flags & LF_GABBABOY_SNAPSHOT_FLAG_POSITIVE_ADVANCE) == 0U &&
      state->battery_extent_bytes != 0U) {
    snapshot_battery = (uint8_t *)state->allocate(
        state->allocator_context, state->battery_extent_bytes);
    if (snapshot_battery == NULL) {
      status = LF_RESOURCE_EXHAUSTED;
      goto cleanup;
    }
    core_error = gbb_copy_battery(candidate, snapshot_battery,
                                  state->battery_extent_bytes);
    if (core_error != GBB_OK) {
      status = map_core_error(core_error);
      goto cleanup;
    }
    core_error =
        gbb_load_state(candidate, pristine_native_payload, native_bytes);
    if (core_error != GBB_OK) {
      status = map_snapshot_load_error(core_error);
      goto cleanup;
    }
    core_error = gbb_import_battery(candidate, snapshot_battery,
                                    state->battery_extent_bytes);
    if (core_error != GBB_OK) {
      status = map_core_error(core_error);
      goto cleanup;
    }
    core_error =
        gbb_save_state(candidate, pristine_native_payload, native_bytes);
    if (core_error != GBB_OK) {
      status = map_core_error(core_error);
      goto cleanup;
    }
    if (memcmp(pristine_native_payload, native_payload, native_bytes) != 0) {
      goto cleanup;
    }
    state->deallocate(state->allocator_context, snapshot_battery);
    snapshot_battery = NULL;
    state->deallocate(state->allocator_context, pristine_native_payload);
    pristine_native_payload = NULL;
  }
  {
    /* A one-half-dot probe distinguishes native STOP without inspecting the
     * opaque native payload. Reload the original bytes before later checks. */
    const gbb_run_result stop_probe = gbb_run(candidate, 1U, NULL, 0U);
    int native_stopped =
        stop_probe.reason == GBB_STOP_STOPPED &&
        stop_probe.consumed_half_dots == 1U;
    /* At the exact native-time ceiling the pinned core cannot advance even
     * while stopped, so STOPPED and a running no-progress state are
     * indistinguishable through its public query surface. Preserve the
     * snapshot's wrapper STOP bit for this terminal state; positive work is
     * independently rejected by the native-time bound. */
    if (native_stopped == 0 && stopped != 0 &&
        stop_probe.reason == GBB_STOP_NO_PROGRESS &&
        stop_probe.consumed_half_dots == 0U) {
      core_error = gbb_get_input_clock(candidate, &clock);
      if (core_error != GBB_OK) {
        status = map_core_error(core_error);
        goto cleanup;
      }
      native_stopped = clock.now_half_dots == LF_GABBABOY_MAX_NATIVE_TIME;
    }
    if (native_stopped != (stopped != 0)) {
      goto cleanup;
    }
    core_error = gbb_load_state(candidate, native_payload, native_bytes);
    if (core_error != GBB_OK) {
      status = map_snapshot_load_error(core_error);
      goto cleanup;
    }
  }
  core_error = gbb_get_input_clock(candidate, &clock);
  if (core_error != GBB_OK) {
    status = map_core_error(core_error);
    goto cleanup;
  }
  /* The positive-advance bit is wrapper continuation state. Its clear value
   * is valid only when the native state matches a fresh load after restoring
   * the snapshot's battery RAM to that same fresh state. */
  if ((flags & LF_GABBABOY_SNAPSHOT_FLAG_POSITIVE_ADVANCE) == 0U &&
      clock.now_half_dots != 0U) {
    goto cleanup;
  }
  if (!snapshot_compute_native_clock_delta(
          clock.now_half_dots, cumulative_frames, instruction_debt,
          &expected_native_clock_delta) ||
      (uint64_t)expected_native_clock_delta != encoded_native_clock_delta) {
    goto cleanup;
  }
  core_error = state->cgb_profile
      ? gbb_copy_frame_rgb555(candidate, candidate_video->rgb555,
                              sizeof(candidate_video->rgb555),
                              LF_GABBABOY_VIDEO_WIDTH * sizeof(uint16_t), &frame_info)
      : gbb_copy_frame(candidate, candidate_video->index8,
                       sizeof(candidate_video->index8),
                       LF_GABBABOY_VIDEO_WIDTH, &frame_info);
  if (has_frame != 0) {
    if (core_error != GBB_OK ||
        frame_info.width != LF_GABBABOY_VIDEO_WIDTH ||
        frame_info.height != LF_GABBABOY_VIDEO_HEIGHT ||
        frame_info.generation != last_frame_generation ||
        frame_info.completion_half_dots != last_frame_completion) {
      goto cleanup;
    }
  } else if (core_error != GBB_FRAME_NOT_READY) {
    goto cleanup;
  }
  if (has_frame != 0) {
    if (clock.now_half_dots < last_frame_completion) {
      goto cleanup;
    }
    elapsed_after_frame = clock.now_half_dots - last_frame_completion;
  } else {
    elapsed_after_frame = clock.now_half_dots;
  }
  if (stopped_wait > elapsed_after_frame) {
    goto cleanup;
  }
  if (stopped != 0 && has_frame != 0) {
    lf_gabbaboy_state candidate_state = *state;
    lf_run_request probe_request = {0};
    lf_run_result probe_result = {.struct_size = sizeof(probe_result)};
    uint32_t wake_button = 1U;
    candidate_audio = (gbb_audio_frame *)state->allocate(
        state->allocator_context,
        (size_t)LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES *
            sizeof(*candidate_audio));
    probe_video = (uint8_t *)state->allocate(
        state->allocator_context, LF_GABBABOY_VIDEO_EXTENT);
    probe_audio = (int16_t *)state->allocate(
        state->allocator_context,
        LF_GABBABOY_MAX_AUDIO_SAMPLES * sizeof(*probe_audio));
    if (candidate_audio == NULL || probe_video == NULL ||
        probe_audio == NULL) {
      status = LF_RESOURCE_EXHAUSTED;
      goto cleanup;
    }
    candidate_state.core = candidate;
    candidate_state.native_video = candidate_video;
    candidate_state.native_audio = candidate_audio;
    candidate_state.cumulative_frames = cumulative_frames;
    candidate_state.instruction_debt = instruction_debt;
    candidate_state.last_frame_generation = last_frame_generation;
    candidate_state.last_frame_completion_half_dots =
        last_frame_completion;
    candidate_state.stopped_wait_half_dots = stopped_wait;
    candidate_state.pending_buttons = pending_buttons;
    candidate_state.delivered_buttons = delivered_buttons;
    candidate_state.positive_advance_started =
        (flags & LF_GABBABOY_SNAPSHOT_FLAG_POSITIVE_ADVANCE) != 0U;
    candidate_state.has_frame = has_frame;
    candidate_state.stopped = stopped;
    while (wake_button <= LF_GABBABOY_INPUT_MASK &&
           (delivered_buttons & wake_button) != 0U) {
      wake_button <<= 1U;
    }
    probe_request = (lf_run_request){
        .struct_size = sizeof(probe_request),
        .work_units = 1U,
        .video_data = probe_video,
        .video_capacity_bytes = LF_GABBABOY_VIDEO_EXTENT,
        .video_stride_bytes = LF_GABBABOY_VIDEO_WIDTH,
        .audio_data = probe_audio,
        .audio_capacity_samples = LF_GABBABOY_MAX_AUDIO_SAMPLES,
    };
    if (wake_button > LF_GABBABOY_INPUT_MASK) {
      candidate_state.pending_buttons = 0U;
      status = lf_gabbaboy_advance(&candidate_state, &probe_request,
                                   &probe_result);
      if (status != LF_OK || candidate_state.stopped == 0 ||
          probe_result.actual_units != 0U) {
        goto cleanup;
      }
      candidate_state.pending_buttons = 1U;
      probe_result.struct_size = sizeof(probe_result);
    } else {
      candidate_state.pending_buttons = delivered_buttons | wake_button;
    }
    status = lf_gabbaboy_advance(&candidate_state, &probe_request,
                                 &probe_result);
    if (status != LF_OK || probe_result.actual_units != 1U) {
      if (status != LF_RESOURCE_EXHAUSTED &&
          status != LF_LIMIT_EXCEEDED) {
        status = LF_INVALID_ARGUMENT;
      }
      goto cleanup;
    }
  }
  status = LF_OK;

cleanup:
  gbb_destroy(candidate);
  if (pristine_native_payload != NULL) {
    state->deallocate(state->allocator_context, pristine_native_payload);
  }
  if (snapshot_battery != NULL) {
    state->deallocate(state->allocator_context, snapshot_battery);
  }
  if (candidate_video != NULL) {
    state->deallocate(state->allocator_context, candidate_video);
  }
  if (candidate_audio != NULL) {
    state->deallocate(state->allocator_context, candidate_audio);
  }
  if (probe_video != NULL) {
    state->deallocate(state->allocator_context, probe_video);
  }
  if (probe_audio != NULL) {
    state->deallocate(state->allocator_context, probe_audio);
  }
  return status;
}

lf_status lf_gabbaboy_get_snapshot_size(lf_gabbaboy_state *state,
                                        size_t *required_bytes) {
  size_t native_bytes = 0U;
  size_t total_bytes = 0U;
  const lf_status status =
      get_snapshot_native_size(state, &native_bytes, &total_bytes);
  (void)native_bytes;
  if (status != LF_OK) {
    return status;
  }
  if (required_bytes == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *required_bytes = total_bytes;
  return LF_OK;
}

lf_status lf_gabbaboy_capture_snapshot(lf_gabbaboy_state *state,
                                       uint8_t *destination,
                                       size_t capacity_bytes) {
  uint8_t header[LF_GABBABOY_SNAPSHOT_HEADER_BYTES];
  uint8_t checksum[LF_GABBABOY_SNAPSHOT_CHECKSUM_BYTES];
  size_t native_bytes = 0U;
  size_t total_bytes = 0U;
  gbb_error core_error = GBB_OK;
  lf_status status = LF_OK;
  if (state == NULL || destination == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  status = get_snapshot_native_size(state, &native_bytes, &total_bytes);
  if (status != LF_OK) {
    return status;
  }
  if (capacity_bytes < total_bytes) {
    return LF_BUFFER_TOO_SMALL;
  }
  if (!snapshot_build_header(state, native_bytes, total_bytes, header)) {
    return LF_LIMIT_EXCEEDED;
  }
  core_error = gbb_save_state(
      state->core,
      destination + LF_GABBABOY_SNAPSHOT_HEADER_BYTES, native_bytes);
  if (core_error != GBB_OK) {
    return map_core_error(core_error);
  }
  if (!snapshot_native_versions_match(
          destination + LF_GABBABOY_SNAPSHOT_HEADER_BYTES, native_bytes)) {
    return LF_UNSUPPORTED;
  }
  status = snapshot_compute_checksum(
      state, header, destination + LF_GABBABOY_SNAPSHOT_HEADER_BYTES,
      native_bytes, total_bytes, checksum);
  if (status != LF_OK) {
    return status;
  }
  memcpy(header + LF_GABBABOY_SNAPSHOT_CHECKSUM_OFFSET, checksum,
         sizeof(checksum));
  memcpy(destination, header, sizeof(header));
  return LF_OK;
}

static int snapshot_reserved_bytes_are_zero(const uint8_t *header) {
  for (size_t index = LF_GABBABOY_SNAPSHOT_RESERVED_OFFSET;
       index < LF_GABBABOY_SNAPSHOT_HEADER_BYTES; ++index) {
    if (header[index] != 0U) {
      return 0;
    }
  }
  return 1;
}

static lf_status map_snapshot_load_error(gbb_error error) {
  switch (error) {
    case GBB_STATE_UNSUPPORTED_VERSION:
    case GBB_STATE_IDENTITY_MISMATCH:
    case GBB_STATE_NO_ROM:
    case GBB_STATE_BAD_FORMAT:
    case GBB_STATE_SIZE_MISMATCH:
    case GBB_STATE_CORRUPT:
    case GBB_STATE_INVALID_CONTENT:
      return LF_INVALID_ARGUMENT;
    default:
      return map_core_error(error);
  }
}

lf_status lf_gabbaboy_restore_snapshot(lf_gabbaboy_state *state,
                                       const uint8_t *source,
                                       size_t extent_bytes) {
  uint64_t total_bytes_u64 = 0U;
  uint64_t native_bytes_u64 = 0U;
  uint64_t content_size_u64 = 0U;
  uint64_t cumulative_frames = 0U;
  uint64_t instruction_debt = 0U;
  uint64_t last_frame_generation = 0U;
  uint64_t last_frame_completion = 0U;
  uint64_t stopped_wait = 0U;
  uint64_t encoded_native_clock_delta = 0U;
  uint32_t pending_buttons = 0U;
  uint32_t delivered_buttons = 0U;
  uint32_t flags = 0U;
  size_t encoded_total_bytes = 0U;
  size_t encoded_native_bytes = 0U;
  size_t expected_native_bytes = 0U;
  size_t expected_total_bytes = 0U;
  uint8_t checksum[LF_GABBABOY_SNAPSHOT_CHECKSUM_BYTES];
  gbb_error core_error = GBB_OK;
  lf_status status = LF_OK;
  if (state == NULL || source == NULL || extent_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->loaded == 0) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->snapshot_rom == NULL) {
    return LF_UNSUPPORTED;
  }
  if (extent_bytes > (size_t)LF_GABBABOY_MAX_SNAPSHOT_BYTES) {
    return LF_LIMIT_EXCEEDED;
  }
  if (extent_bytes < (size_t)LF_GABBABOY_SNAPSHOT_HEADER_BYTES) {
    return LF_INVALID_ARGUMENT;
  }
  status = get_snapshot_native_size(state, &expected_native_bytes,
                                    &expected_total_bytes);
  if (status != LF_OK) {
    return status;
  }
  if (memcmp(source + LF_GABBABOY_SNAPSHOT_MAGIC_OFFSET,
             k_gabbaboy_snapshot_magic,
             sizeof(k_gabbaboy_snapshot_magic)) != 0 ||
      snapshot_get_u32(source + LF_GABBABOY_SNAPSHOT_VERSION_OFFSET) != 1U ||
      snapshot_get_u32(source +
                       LF_GABBABOY_SNAPSHOT_HEADER_SIZE_OFFSET) !=
          LF_GABBABOY_SNAPSHOT_HEADER_BYTES) {
    return LF_INVALID_ARGUMENT;
  }
  total_bytes_u64 =
      snapshot_get_u64(source + LF_GABBABOY_SNAPSHOT_TOTAL_SIZE_OFFSET);
  native_bytes_u64 =
      snapshot_get_u64(source + LF_GABBABOY_SNAPSHOT_NATIVE_SIZE_OFFSET);
  content_size_u64 =
      snapshot_get_u64(source + LF_GABBABOY_SNAPSHOT_CONTENT_SIZE_OFFSET);
  encoded_native_clock_delta = snapshot_get_u64(
      source + LF_GABBABOY_SNAPSHOT_NATIVE_CLOCK_DELTA_OFFSET);
  cumulative_frames =
      snapshot_get_u64(source + LF_GABBABOY_SNAPSHOT_CUMULATIVE_FRAMES_OFFSET);
  instruction_debt = snapshot_get_u64(
      source + LF_GABBABOY_SNAPSHOT_INSTRUCTION_DEBT_OFFSET);
  last_frame_generation = snapshot_get_u64(
      source + LF_GABBABOY_SNAPSHOT_LAST_FRAME_GENERATION_OFFSET);
  last_frame_completion = snapshot_get_u64(
      source + LF_GABBABOY_SNAPSHOT_LAST_FRAME_COMPLETION_OFFSET);
  stopped_wait =
      snapshot_get_u64(source + LF_GABBABOY_SNAPSHOT_STOPPED_WAIT_OFFSET);
  pending_buttons = snapshot_get_u32(
      source + LF_GABBABOY_SNAPSHOT_PENDING_BUTTONS_OFFSET);
  delivered_buttons = snapshot_get_u32(
      source + LF_GABBABOY_SNAPSHOT_DELIVERED_BUTTONS_OFFSET);
  flags = snapshot_get_u32(source + LF_GABBABOY_SNAPSHOT_FLAGS_OFFSET);
  if (total_bytes_u64 > (uint64_t)LF_GABBABOY_MAX_SNAPSHOT_BYTES ||
      native_bytes_u64 > (uint64_t)LF_GABBABOY_MAX_SNAPSHOT_BYTES ||
      !snapshot_u64_to_size(total_bytes_u64, &encoded_total_bytes) ||
      !snapshot_u64_to_size(native_bytes_u64, &encoded_native_bytes)) {
    return LF_LIMIT_EXCEEDED;
  }
  if (encoded_total_bytes != extent_bytes ||
      encoded_total_bytes != expected_total_bytes ||
      encoded_native_bytes != expected_native_bytes ||
      encoded_total_bytes - (size_t)LF_GABBABOY_SNAPSHOT_HEADER_BYTES !=
          encoded_native_bytes ||
      content_size_u64 != (uint64_t)state->content_size_bytes ||
      snapshot_get_u32(source + LF_GABBABOY_SNAPSHOT_NATIVE_FORMAT_OFFSET) !=
          LF_GABBABOY_SNAPSHOT_NATIVE_STATE_FORMAT ||
      snapshot_get_u32(source +
                       LF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR_OFFSET) !=
          LF_GABBABOY_SNAPSHOT_NATIVE_BEHAVIOR ||
      snapshot_get_u32(source + LF_GABBABOY_SNAPSHOT_ADAPTER_API_OFFSET) !=
          LF_GABBABOY_SNAPSHOT_ADAPTER_API ||
      snapshot_get_u32(source +
                       LF_GABBABOY_SNAPSHOT_ADAPTER_BEHAVIOR_OFFSET) !=
          LF_GABBABOY_SNAPSHOT_ADAPTER_BEHAVIOR ||
      !snapshot_identity_matches(
          source + LF_GABBABOY_SNAPSHOT_LIBFUTURO_BUILD_OFFSET,
          LF_GABBABOY_SNAPSHOT_BUILD_ID_BYTES, LF_BUILD_ID) ||
      !snapshot_identity_matches(
          source + LF_GABBABOY_SNAPSHOT_GABBABOY_RELEASE_OFFSET,
          LF_GABBABOY_SNAPSHOT_RELEASE_BYTES, LF_GABBABOY_VERSION) ||
      !snapshot_identity_matches(
          source + LF_GABBABOY_SNAPSHOT_GABBABOY_SOURCE_OFFSET,
          LF_GABBABOY_SNAPSHOT_SOURCE_BYTES,
          LF_GABBABOY_SOURCE_REVISION) ||
      !snapshot_identity_matches(source + LF_GABBABOY_SNAPSHOT_PROFILE_OFFSET,
                                 LF_GABBABOY_SNAPSHOT_PROFILE_BYTES,
                                 state->cgb_profile ? k_cgb_profile_id : k_dmg_profile_id) ||
      !snapshot_identity_matches(
          source + LF_GABBABOY_SNAPSHOT_CONFIGURATION_OFFSET,
          LF_GABBABOY_SNAPSHOT_CONFIGURATION_BYTES,
          state->cgb_profile ? k_cgb_configuration_id : k_dmg_configuration_id) ||
      !snapshot_identity_matches(source + LF_GABBABOY_SNAPSHOT_OPTIONS_OFFSET,
                                 LF_GABBABOY_SNAPSHOT_OPTIONS_BYTES,
                                 state->cgb_profile ? k_cgb_options_id : k_dmg_options_id) ||
      memcmp(source + LF_GABBABOY_SNAPSHOT_CONTENT_DIGEST_OFFSET,
             state->content_digest, sizeof(state->content_digest)) != 0 ||
      !snapshot_reserved_bytes_are_zero(source) ||
      !snapshot_continuation_is_valid(
          state->snapshot_eligible, cumulative_frames, instruction_debt, last_frame_generation,
          last_frame_completion, stopped_wait, pending_buttons,
          delivered_buttons, flags)) {
    return LF_INVALID_ARGUMENT;
  }
  status = snapshot_compute_checksum(
      state, source,
      source + LF_GABBABOY_SNAPSHOT_HEADER_BYTES, encoded_native_bytes,
      encoded_total_bytes, checksum);
  if (status != LF_OK) {
    return status;
  }
  if (memcmp(source + LF_GABBABOY_SNAPSHOT_CHECKSUM_OFFSET, checksum,
             sizeof(checksum)) != 0) {
    return LF_INVALID_ARGUMENT;
  }
  status = snapshot_validate_native_timing(
      state, source + LF_GABBABOY_SNAPSHOT_HEADER_BYTES,
      encoded_native_bytes,
      (flags & LF_GABBABOY_SNAPSHOT_FLAG_HAS_FRAME) != 0U,
      (flags & LF_GABBABOY_SNAPSHOT_FLAG_STOPPED) != 0U,
      cumulative_frames, instruction_debt, last_frame_generation,
      last_frame_completion, stopped_wait, pending_buttons,
      delivered_buttons, encoded_native_clock_delta, flags);
  if (status != LF_OK) {
    return status;
  }
  core_error = gbb_load_state(
      state->core, source + LF_GABBABOY_SNAPSHOT_HEADER_BYTES,
      encoded_native_bytes);
  if (core_error != GBB_OK) {
    return map_snapshot_load_error(core_error);
  }
  state->cumulative_frames = cumulative_frames;
  state->instruction_debt = instruction_debt;
  state->last_frame_generation = last_frame_generation;
  state->last_frame_completion_half_dots = last_frame_completion;
  state->stopped_wait_half_dots = stopped_wait;
  state->pending_buttons = pending_buttons;
  state->delivered_buttons = delivered_buttons;
  state->positive_advance_started =
      (flags & LF_GABBABOY_SNAPSHOT_FLAG_POSITIVE_ADVANCE) != 0U;
  state->has_frame = (flags & LF_GABBABOY_SNAPSHOT_FLAG_HAS_FRAME) != 0U;
  state->stopped = (flags & LF_GABBABOY_SNAPSHOT_FLAG_STOPPED) != 0U;
  return LF_OK;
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
#ifdef LF_WEB_BUILD
  // HALT waits for a guest interrupt. GabbaBoy can return immediately
  // after executing HALT, before consuming the rest of the interval.
  while (core_result.reason == GBB_STOP_HALTED_IDLE &&
         core_result.consumed_half_dots < native_request &&
         audio_frame_count < LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES) {
    size_t produced = 0;
    gbb_run_result rest = gbb_run_audio(
        state->core, native_request - core_result.consumed_half_dots,
        state->native_audio + audio_frame_count,
        LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES - audio_frame_count, &produced);
    if (rest.consumed_half_dots > native_request - core_result.consumed_half_dots ||
        produced > LF_GABBABOY_MAX_NATIVE_AUDIO_FRAMES - audio_frame_count) {
      return LF_UNSUPPORTED;
    }
    audio_frame_count += produced;
    core_result.consumed_half_dots += rest.consumed_half_dots;
    core_result.reason = rest.reason;
    if (rest.consumed_half_dots == 0) break;
  }
  if (core_result.reason == GBB_STOP_HALTED_IDLE &&
      native_request - core_result.consumed_half_dots < LF_GABBABOY_MAX_INSTRUCTION_HALF_DOTS) {
    core_result.reason = GBB_STOP_BUDGET;
  }
#endif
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
    if (state->snapshot_eligible == 0) {
      out->stop_reason = LF_STOP_CORE_HALTED;
      return LF_OK;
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
                                  (size_t)LF_GABBABOY_VIDEO_WIDTH,
                                  &frame_info);
    }
    if (core_error == GBB_OK) {
      int frame_completed = 0;
      if (frame_info.width != LF_GABBABOY_VIDEO_WIDTH ||
          frame_info.height != LF_GABBABOY_VIDEO_HEIGHT ||
          frame_info.generation == 0U) {
        return LF_UNSUPPORTED;
      }
      if (state->has_frame == 0) {
        if (frame_info.generation != 1U) {
          return LF_UNSUPPORTED;
        }
        frame_completed = 1;
      } else if (frame_info.generation == state->last_frame_generation) {
        if (frame_info.completion_half_dots !=
            state->last_frame_completion_half_dots) {
          return LF_UNSUPPORTED;
        }
      } else {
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
        frame_completed = 1;
      }
      if (frame_completed != 0) {
        if (state->cumulative_frames == UINT64_MAX ||
            (state->cgb_profile != 0 && !rgb555_frame_is_valid(state))) {
          return state->cumulative_frames == UINT64_MAX ? LF_LIMIT_EXCEEDED
                                                         : LF_UNSUPPORTED;
        }
        copy_completed_outputs(state, request, audio_frame_count);
        state->last_frame_generation = frame_info.generation;
        state->last_frame_completion_half_dots =
            frame_info.completion_half_dots;
        state->stopped_wait_half_dots = 0U;
        state->has_frame = 1;
        state->cumulative_frames += 1U;
        out->actual_units = 1U;
        out->overshoot_units = 0U;
        out->sampled_buttons = state->pending_buttons;
        out->video_valid = 1U;
        out->audio_valid = 1U;
        out->cumulative_units = state->cumulative_frames;
        out->video_extent_bytes = video_extent_bytes;
        out->audio_produced_samples = audio_frame_count * 2U;
      }
    } else if (core_error != GBB_FRAME_NOT_READY || state->has_frame != 0) {
      return core_error == GBB_FRAME_NOT_READY ? LF_UNSUPPORTED
                                                : map_core_error(core_error);
    }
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
#ifdef LF_WEB_BUILD
  // A host interval is a fixed audio/time budget. Games can disable the
  // LCD during setup, shifting VBlank or skipping it altogether. Keep the
  // latest complete image (black until the first one) across those intervals.
  const int variable_lcd = !state->snapshot_eligible;
  if (variable_lcd && core_error == GBB_FRAME_NOT_READY && !state->has_frame) {
    frame_info.width = LF_GABBABOY_VIDEO_WIDTH;
    frame_info.height = LF_GABBABOY_VIDEO_HEIGHT;
    core_error = GBB_OK;
  }
#else
  const int variable_lcd = 0;
#endif
  if (core_error != GBB_OK) {
    return core_error == GBB_FRAME_NOT_READY ? LF_UNSUPPORTED
                                              : map_core_error(core_error);
  }
  if (frame_info.width != LF_GABBABOY_VIDEO_WIDTH ||
      frame_info.height != LF_GABBABOY_VIDEO_HEIGHT ||
      (!variable_lcd && frame_info.generation == 0U) ||
      (state->cgb_profile != 0 && !rgb555_frame_is_valid(state))) {
    return LF_UNSUPPORTED;
  }
  if (variable_lcd) {
    if (frame_info.generation < state->last_frame_generation ||
        frame_info.completion_half_dots < state->last_frame_completion_half_dots) {
      return LF_UNSUPPORTED;
    }
  } else if (state->has_frame != 0) {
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
  state->has_frame = frame_info.generation != 0U;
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
