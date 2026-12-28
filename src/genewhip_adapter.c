#include "libfuturo_internal.h"

#include <genewhip/genewhip.h>

#include <string.h>

#ifndef LF_BUILD_ID
#define LF_BUILD_ID "unversioned"
#endif

#ifndef LF_GENEWHIP_PIN_API_VERSION
#error "Genewhip adapter requires the pinned API version"
#endif

#define LF_GENEWHIP_VIDEO_WIDTH 320U
#define LF_GENEWHIP_VIDEO_HEIGHT 224U
#define LF_GENEWHIP_VIDEO_ROW_BYTES ((size_t)LF_GENEWHIP_VIDEO_WIDTH * 3U)
#define LF_GENEWHIP_VIDEO_BYTES \
  (LF_GENEWHIP_VIDEO_ROW_BYTES * (size_t)LF_GENEWHIP_VIDEO_HEIGHT)
#define LF_GENEWHIP_AUDIO_CHANNELS 2U
#define LF_GENEWHIP_MAX_WORK_UNITS 4U
#define LF_GENEWHIP_MAX_FIELD_AUDIO_SCALARS \
  ((size_t)GW_AUDIO_QUEUE_FRAMES * (size_t)LF_GENEWHIP_AUDIO_CHANNELS)
#define LF_GENEWHIP_MAX_AUDIO_SCALARS \
  (LF_GENEWHIP_MAX_FIELD_AUDIO_SCALARS * (size_t)LF_GENEWHIP_MAX_WORK_UNITS)
#define LF_GENEWHIP_PROFILE_ID "genewhip-ntsc-v1"
#define LF_GENEWHIP_CONFIGURATION_ID "genewhip-va3-ntsc-u-linear"
#define LF_GENEWHIP_SRAM_CONFIGURATION_ID "genewhip-va3-ntsc-u-sram8k"
#define LF_GENEWHIP_SRAM_MEDIA_IDENTITY "genewhip-sram8k-v1"
#define LF_GENEWHIP_SRAM_EXTENT ((size_t)GW_SAVE_SIZE_8K)
#define LF_GENEWHIP_CORE_ID "genewhip"

struct lf_genewhip_state {
  lf_allocate_fn allocate;
  lf_deallocate_fn deallocate;
  void *allocator_context;
  gw_machine *machine;
  gw_save_info save_info;
  uint8_t accepted_sram[LF_GENEWHIP_SRAM_EXTENT];
  uint64_t media_generation;
  uint8_t *staged_video;
  int16_t *staged_audio;
  int16_t *native_audio;
  uint64_t current_tick;
  uint64_t next_field_sequence;
  uint64_t cumulative_fields;
  uint64_t next_audio_first_index;
  uint32_t pending_buttons;
  uint32_t scheduled_buttons;
  int loaded;
  int sram_enabled;
  int media_import_open;
  int halted;
  int poisoned;
#if defined(LF_GENEWHIP_TEST_OUTPUT_FAULTS)
  uint32_t output_fault;
  uint32_t output_fault_after_fields;
#endif
};

#if defined(LF_GENEWHIP_TEST_OUTPUT_FAULTS)
static lf_genewhip_state *lf_genewhip_fault_state;

void lf_genewhip_set_output_fault_for_testing(lf_genewhip_state *state,
                                               uint32_t fault,
                                               uint32_t after_fields) {
  if (state == NULL || fault < LF_GENEWHIP_TEST_FAULT_MISSING_VIDEO ||
      fault > LF_GENEWHIP_TEST_FAULT_LOST_AUDIO) {
    lf_genewhip_fault_state = NULL;
    return;
  }
  state->output_fault = fault;
  state->output_fault_after_fields = after_fields;
  lf_genewhip_fault_state = state;
}

static uint32_t take_output_fault(lf_genewhip_state *state) {
  uint32_t fault = LF_GENEWHIP_TEST_FAULT_NONE;
  if (state == NULL || lf_genewhip_fault_state != state ||
      state->output_fault == LF_GENEWHIP_TEST_FAULT_NONE) {
    return LF_GENEWHIP_TEST_FAULT_NONE;
  }
  if (state->output_fault_after_fields != 0U) {
    --state->output_fault_after_fields;
    return LF_GENEWHIP_TEST_FAULT_NONE;
  }
  fault = state->output_fault;
  state->output_fault = LF_GENEWHIP_TEST_FAULT_NONE;
  lf_genewhip_fault_state = NULL;
  return fault;
}
#endif

static lf_status map_genewhip_status(gw_status status) {
  switch (status) {
    case GW_OK:
      return LF_OK;
    case GW_ERROR_ARGUMENT:
    case GW_ERROR_VERSION:
    case GW_ERROR_ROM:
    case GW_ERROR_NOT_LOADED:
      return LF_INVALID_ARGUMENT;
    case GW_ERROR_MEMORY:
      return LF_RESOURCE_EXHAUSTED;
    case GW_ERROR_TIME:
    case GW_ERROR_CAPACITY:
      return LF_LIMIT_EXCEEDED;
    case GW_ERROR_PROFILE:
    case GW_ERROR_UNSUPPORTED:
    case GW_ERROR_EMPTY:
    case GW_ERROR_SAVE:
      return LF_UNSUPPORTED;
  }
  return LF_UNSUPPORTED;
}

static int pinned_runtime_matches(void) {
  return gw_api_version() == LF_GENEWHIP_PIN_API_VERSION &&
         gw_api_version() == GW_API_VERSION;
}

static lf_status validate_configuration(const char *profile_id,
                                        const char *configuration_id) {
  if (profile_id == NULL || strcmp(profile_id, LF_GENEWHIP_PROFILE_ID) != 0) {
    return LF_INVALID_ARGUMENT;
  }
  return configuration_id == NULL ||
                 strcmp(configuration_id, LF_GENEWHIP_CONFIGURATION_ID) == 0 ||
                 strcmp(configuration_id,
                        LF_GENEWHIP_SRAM_CONFIGURATION_ID) == 0
             ? LF_OK
             : LF_UNSUPPORTED;
}

static int configuration_enables_sram(const char *configuration_id) {
  return configuration_id != NULL &&
         strcmp(configuration_id, LF_GENEWHIP_SRAM_CONFIGURATION_ID) == 0;
}

static const char *effective_configuration(const char *configuration_id) {
  return configuration_enables_sram(configuration_id)
             ? LF_GENEWHIP_SRAM_CONFIGURATION_ID
             : LF_GENEWHIP_CONFIGURATION_ID;
}

static void make_config(gw_config *config, uint32_t save_profile) {
  *config = (gw_config){
      .struct_size = (uint32_t)sizeof(*config),
      .version = GW_API_VERSION,
      .profile = GW_PROFILE_VA3_NTSC_U,
      .reset_policy = GW_RESET_DETERMINISTIC_ZERO,
      .diagnostics = 0U,
      .port_device = {GW_DEVICE_PAD3, GW_DEVICE_PAD3},
      .audio_rate_hz = UINT32_C(48000),
      .save_profile = save_profile,
      .mapper_profile = GW_MAPPER_PROFILE_NONE,
  };
}

static gw_status create_machine(uint32_t save_profile, gw_machine **out) {
  gw_config config = {0};
  make_config(&config, save_profile);
  return gw_create(&config, out);
}

static int checked_video_extent(size_t stride_bytes, size_t *extent_bytes) {
  const size_t preceding_rows = (size_t)LF_GENEWHIP_VIDEO_HEIGHT - 1U;
  size_t row_offset = 0U;
  if (extent_bytes == NULL || stride_bytes < LF_GENEWHIP_VIDEO_ROW_BYTES ||
      stride_bytes > SIZE_MAX / preceding_rows) {
    return 0;
  }
  row_offset = preceding_rows * stride_bytes;
  if (LF_GENEWHIP_VIDEO_ROW_BYTES > SIZE_MAX - row_offset) {
    return 0;
  }
  *extent_bytes = row_offset + LF_GENEWHIP_VIDEO_ROW_BYTES;
  return 1;
}

static lf_status read_diagnostics(gw_machine *machine,
                                  gw_diagnostic_record *record) {
  gw_status status = GW_OK;
  if (machine == NULL || record == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *record = (gw_diagnostic_record){
      .struct_size = (uint32_t)sizeof(*record),
      .version = GW_API_VERSION,
  };
  status = gw_get_diagnostics(machine, record);
  if (status != GW_OK) {
    return map_genewhip_status(status);
  }
  return record->profile == GW_PROFILE_VA3_NTSC_U ? LF_OK : LF_UNSUPPORTED;
}

static lf_status read_current_tick(gw_machine *machine, uint64_t *tick) {
  gw_diagnostic_record record = {
      .struct_size = (uint32_t)sizeof(record),
      .version = GW_API_VERSION,
  };
  lf_status status = LF_OK;
  if (machine == NULL || tick == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  status = read_diagnostics(machine, &record);
  if (status != LF_OK) {
    return status;
  }
  *tick = record.tick;
  return LF_OK;
}

static void fill_run_metadata(const lf_genewhip_state *state,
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
      .video_width = LF_GENEWHIP_VIDEO_WIDTH,
      .video_height = LF_GENEWHIP_VIDEO_HEIGHT,
      .audio_rate_numerator = UINT32_C(48000),
      .audio_rate_denominator = 1U,
      .audio_channels = LF_GENEWHIP_AUDIO_CHANNELS,
      .cumulative_units = state == NULL ? 0U : state->cumulative_fields,
  };
}

static void fill_load_result(lf_load_result *out, uint32_t loaded,
                             size_t content_size_bytes,
                             const char *configuration_id) {
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return;
  }
  *out = (lf_load_result){
      .struct_size = sizeof(*out),
      .loaded = loaded,
      .content_size_bytes = loaded != 0U ? content_size_bytes : 0U,
      .effective_configuration_id =
          loaded != 0U ? effective_configuration(configuration_id) : NULL,
  };
}

static void release_candidate(lf_genewhip_state *state,
                              gw_machine **machine) {
  (void)state;
  if (machine != NULL && *machine != NULL) {
    gw_destroy(*machine);
    *machine = NULL;
  }
}

static void fill_video_canvas(lf_genewhip_state *state,
                              const gw_video_field *field,
                              const uint32_t *pixels) {
  const size_t source_pitch = (size_t)field->pitch_bytes / sizeof(uint32_t);
  const size_t x_offset = field->width == 256U ? 32U : 0U;
  memset(state->staged_video, 0, LF_GENEWHIP_VIDEO_BYTES);
  for (size_t y = 0U; y < (size_t)LF_GENEWHIP_VIDEO_HEIGHT; ++y) {
    for (size_t x = 0U; x < (size_t)field->width; ++x) {
      const uint32_t pixel = pixels[y * source_pitch + x];
      const size_t offset =
          y * LF_GENEWHIP_VIDEO_ROW_BYTES + (x + x_offset) * 3U;
      state->staged_video[offset] = (uint8_t)((pixel >> 16U) & 0xffU);
      state->staged_video[offset + 1U] = (uint8_t)((pixel >> 8U) & 0xffU);
      state->staged_video[offset + 2U] = (uint8_t)(pixel & 0xffU);
    }
  }
}

lf_status lf_genewhip_query_profile(const char *profile_id,
                                    const char *configuration_id,
                                    lf_profile *out) {
  lf_status status = LF_OK;
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  *out = (lf_profile){.struct_size = sizeof(*out)};
  status = validate_configuration(profile_id, configuration_id);
  if (status != LF_OK) {
    return status;
  }
  if (!pinned_runtime_matches()) {
    return LF_UNSUPPORTED;
  }
  *out = (lf_profile){
      .struct_size = sizeof(*out),
      .profile_id = LF_GENEWHIP_PROFILE_ID,
      .core_id = LF_GENEWHIP_CORE_ID,
      .build_id = LF_BUILD_ID,
      .api_revision = 1U,
      .behavior_revision = 1U,
      .input_mask = UINT32_C(0x0000ffff),
      .max_work_units = LF_GENEWHIP_MAX_WORK_UNITS,
      .max_guest_units = UINT32_MAX,
      .atomic_quantum_units = 1U,
      .max_overshoot_units = 0U,
      .time_unit = LF_TIME_FRAME,
      .input_sampling = LF_INPUT_AT_ADVANCE_START,
      .video_format = LF_VIDEO_RGB24,
      .audio_encoding = LF_AUDIO_S16_NATIVE,
      .audio_layout = LF_AUDIO_INTERLEAVED,
      .video_width = LF_GENEWHIP_VIDEO_WIDTH,
      .video_height = LF_GENEWHIP_VIDEO_HEIGHT,
      .video_bytes_per_pixel = 3U,
      .audio_rate_numerator = UINT32_C(48000),
      .audio_rate_denominator = 1U,
      .audio_channels = LF_GENEWHIP_AUDIO_CHANNELS,
      .min_video_stride_bytes = LF_GENEWHIP_VIDEO_ROW_BYTES,
      .max_audio_samples_per_call = LF_GENEWHIP_MAX_AUDIO_SCALARS,
      .media_extent_bytes = 0U,
      .max_content_bytes = (size_t)GW_MAX_ROM_SIZE,
      .effective_configuration_id = LF_GENEWHIP_CONFIGURATION_ID,
      .frame_rate_numerator = (uint32_t)GW_MASTER_HZ,
      .frame_rate_denominator = GW_FIELD_TICKS,
#ifdef LF_WEB_BUILD
      .pixel_aspect_numerator = 14U,
      .pixel_aspect_denominator = 15U,
#endif
  };
  if (configuration_enables_sram(configuration_id)) {
    out->media_extent_bytes = LF_GENEWHIP_SRAM_EXTENT;
    out->effective_configuration_id = LF_GENEWHIP_SRAM_CONFIGURATION_ID;
  }
  return LF_OK;
}

lf_status lf_genewhip_capability(const char *profile_id,
                                 const char *configuration_id,
                                 lf_capability capability,
                                 uint32_t *supported) {
  const lf_status status =
      validate_configuration(profile_id, configuration_id);
  if (supported == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *supported = 0U;
  if (status != LF_OK) {
    return status;
  }
  if (!pinned_runtime_matches()) {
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
      if (configuration_enables_sram(configuration_id)) {
        *supported = 1U;
        return LF_OK;
      }
      return LF_UNSUPPORTED;
    case LF_CAP_SNAPSHOT:
#ifdef LF_WEB_BUILD
      if (!configuration_enables_sram(configuration_id)) {
        *supported = 1U;
        return LF_OK;
      }
#endif
      return LF_UNSUPPORTED;
    case LF_CAP_HARDWARE_VIDEO:
    case LF_CAP_CONCURRENT_USE:
      return LF_UNSUPPORTED;
    default:
      return LF_INVALID_ARGUMENT;
  }
}

lf_status lf_genewhip_create(lf_allocate_fn allocate,
                             lf_deallocate_fn deallocate,
                             void *allocator_context,
                             lf_genewhip_state **out) {
  lf_genewhip_state *state = NULL;
  gw_status core_status = GW_OK;
  if (out == NULL || allocate == NULL || deallocate == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  *out = NULL;
  if (!pinned_runtime_matches()) {
    return LF_UNSUPPORTED;
  }
  state = (lf_genewhip_state *)allocate(allocator_context, sizeof(*state));
  if (state == NULL) {
    return LF_RESOURCE_EXHAUSTED;
  }
  memset(state, 0, sizeof(*state));
  state->allocate = allocate;
  state->deallocate = deallocate;
  state->allocator_context = allocator_context;
  state->staged_video = (uint8_t *)allocate(allocator_context,
                                            LF_GENEWHIP_VIDEO_BYTES);
  state->staged_audio = (int16_t *)allocate(
      allocator_context, LF_GENEWHIP_MAX_AUDIO_SCALARS * sizeof(int16_t));
  state->native_audio = (int16_t *)allocate(
      allocator_context,
      LF_GENEWHIP_MAX_FIELD_AUDIO_SCALARS * sizeof(int16_t));
  if (state->staged_video == NULL || state->staged_audio == NULL ||
      state->native_audio == NULL) {
    lf_genewhip_destroy(&state);
    return LF_RESOURCE_EXHAUSTED;
  }
  core_status = create_machine(GW_SAVE_PROFILE_NONE, &state->machine);
  if (core_status != GW_OK) {
    const lf_status mapped = map_genewhip_status(core_status);
    lf_genewhip_destroy(&state);
    return mapped;
  }
  *out = state;
  return LF_OK;
}

void lf_genewhip_destroy(lf_genewhip_state **owned) {
  lf_genewhip_state *state = NULL;
  if (owned == NULL || *owned == NULL) {
    return;
  }
  state = *owned;
  *owned = NULL;
#if defined(LF_GENEWHIP_TEST_OUTPUT_FAULTS)
  if (lf_genewhip_fault_state == state) {
    lf_genewhip_fault_state = NULL;
  }
#endif
  if (state->machine != NULL) {
    gw_destroy(state->machine);
    state->machine = NULL;
  }
  if (state->native_audio != NULL) {
    state->deallocate(state->allocator_context, state->native_audio);
  }
  if (state->staged_audio != NULL) {
    state->deallocate(state->allocator_context, state->staged_audio);
  }
  if (state->staged_video != NULL) {
    state->deallocate(state->allocator_context, state->staged_video);
  }
  state->deallocate(state->allocator_context, state);
}

lf_status lf_genewhip_load(lf_genewhip_state *state,
                           const lf_load_request *request,
                           lf_load_result *out) {
  gw_machine *candidate = NULL;
  gw_save_info candidate_save_info = {0};
  uint8_t candidate_sram[LF_GENEWHIP_SRAM_EXTENT] = {0};
  gw_status core_status = GW_OK;
  uint64_t candidate_tick = 0U;
  lf_status status = LF_OK;
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  fill_load_result(out, 0U, 0U, NULL);
  if (state == NULL || request == NULL ||
      request->struct_size != sizeof(*request) ||
      request->content_data == NULL || request->content_size_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  status = validate_configuration(LF_GENEWHIP_PROFILE_ID,
                                  request->configuration_id);
  if (status != LF_OK) {
    return status;
  }
  if (!pinned_runtime_matches()) {
    return LF_UNSUPPORTED;
  }
  if (request->content_size_bytes > (size_t)GW_MAX_ROM_SIZE) {
    return LF_LIMIT_EXCEEDED;
  }
  const int candidate_sram_enabled =
      configuration_enables_sram(request->configuration_id);
  core_status = create_machine(candidate_sram_enabled != 0
                                    ? GW_SAVE_PROFILE_SRAM_8K_16BIT
                                    : GW_SAVE_PROFILE_NONE,
                                &candidate);
  if (core_status != GW_OK) {
    return map_genewhip_status(core_status);
  }
  gw_load_result load_result = {
      .struct_size = (uint32_t)sizeof(load_result),
      .version = GW_API_VERSION,
  };
  core_status = gw_load_rom_ex(candidate, request->content_data,
                               request->content_size_bytes, &load_result);
  if (core_status != GW_OK) {
    release_candidate(state, &candidate);
    /* A well-formed cartridge for another region is unsupported, not invalid. */
    return load_result.reason == GW_LOAD_REASON_REGION_PROFILE_UNSUPPORTED
               ? LF_UNSUPPORTED
               : map_genewhip_status(core_status);
  }
  if (candidate_sram_enabled != 0) {
    candidate_save_info.struct_size = (uint32_t)sizeof(candidate_save_info);
    candidate_save_info.version = GW_API_VERSION;
    core_status = gw_get_save_info(candidate, &candidate_save_info);
    if (core_status != GW_OK ||
        candidate_save_info.struct_size != (uint32_t)sizeof(candidate_save_info) ||
        candidate_save_info.version != GW_API_VERSION ||
        candidate_save_info.profile != GW_SAVE_PROFILE_SRAM_8K_16BIT ||
        candidate_save_info.size != GW_SAVE_SIZE_8K ||
        candidate_save_info.rom_size != request->content_size_bytes ||
        candidate_save_info.reserved != 0U ||
        gw_get_save_data(candidate, candidate_sram,
                         sizeof(candidate_sram)) != GW_OK) {
      release_candidate(state, &candidate);
      return LF_UNSUPPORTED;
    }
  }
  status = read_current_tick(candidate, &candidate_tick);
  if (status != LF_OK) {
    release_candidate(state, &candidate);
    return status;
  }
  release_candidate(state, &state->machine);
  state->machine = candidate;
  state->current_tick = candidate_tick;
  state->next_field_sequence = 0U;
  state->cumulative_fields = 0U;
  state->next_audio_first_index = 0U;
  state->pending_buttons = 0U;
  state->scheduled_buttons = 0U;
  state->halted = 0;
  state->poisoned = 0;
  state->sram_enabled = candidate_sram_enabled;
  state->save_info = candidate_save_info;
  memcpy(state->accepted_sram, candidate_sram, sizeof(candidate_sram));
  state->media_generation = 0U;
  state->media_import_open = candidate_sram_enabled;
  state->loaded = 1;
  fill_load_result(out, 1U, request->content_size_bytes,
                   request->configuration_id);
  return LF_OK;
}

lf_status lf_genewhip_set_input(lf_genewhip_state *state,
                                const lf_input *input) {
  if (state == NULL || input == NULL ||
      input->struct_size != sizeof(*input) ||
      (input->buttons & ~UINT32_C(0x0000ffff)) != 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->poisoned != 0) {
    return LF_UNSUPPORTED;
  }
  state->pending_buttons = input->buttons;
  return LF_OK;
}

static lf_status schedule_pending_inputs(lf_genewhip_state *state) {
  for (uint32_t port = 0U; port < 2U; ++port) {
    const uint32_t shift = port * 8U;
    const uint32_t port_mask = UINT32_C(0xff) << shift;
    const uint32_t desired = state->pending_buttons & port_mask;
    const uint32_t scheduled = state->scheduled_buttons & port_mask;
    gw_event event = {0};
    gw_status core_status = GW_OK;
    if (desired == scheduled) {
      continue;
    }
    event.struct_size = (uint32_t)sizeof(event);
    event.version = GW_API_VERSION;
    event.tick = state->current_tick;
    event.type = GW_EVENT_PAD_STATE;
    event.port = port;
    event.mask = (desired >> shift) & GW_BUTTON_MASK_PAD3;
    core_status = gw_schedule_event(state->machine, &event);
    if (core_status != GW_OK) {
      return map_genewhip_status(core_status);
    }
    state->scheduled_buttons =
        (state->scheduled_buttons & ~port_mask) | desired;
  }
  return LF_OK;
}

static int field_matches_expected(const gw_video_field *field,
                                  const uint32_t *pixels,
                                  uint64_t expected_sequence) {
  uint64_t expected_end = 0U;
  if (field != NULL) {
    for (size_t index = 0U;
         index < sizeof(field->reserved) / sizeof(field->reserved[0]);
         ++index) {
      if (field->reserved[index] != 0U) {
        return 0;
      }
    }
  }
  if (field == NULL || pixels == NULL ||
      field->struct_size != (uint32_t)sizeof(*field) ||
      field->version != GW_API_VERSION || field->pixel_format != GW_PIXEL_XRGB8888 ||
      (field->width != 256U && field->width != LF_GENEWHIP_VIDEO_WIDTH) ||
      field->height != LF_GENEWHIP_VIDEO_HEIGHT ||
      field->pitch_bytes < field->width * (uint32_t)sizeof(uint32_t) ||
      (size_t)field->pitch_bytes >
          SIZE_MAX / (size_t)LF_GENEWHIP_VIDEO_HEIGHT ||
      (field->pitch_bytes & (uint32_t)(sizeof(uint32_t) - 1U)) != 0U ||
      field->dropped != 0U ||
#ifdef GW_VIDEO_FIELD_FLAG_ODD
      field->flags != ((expected_sequence & 1U) ? GW_VIDEO_FIELD_FLAG_ODD : 0U) ||
#else
      field->flags != 0U ||
#endif
      field->sequence != expected_sequence ||
      expected_sequence >
          (UINT64_MAX - (uint64_t)GW_ACTIVE_LINES * (uint64_t)GW_LINE_TICKS) /
              (uint64_t)GW_FIELD_TICKS) {
    return 0;
  }
  expected_end = expected_sequence * (uint64_t)GW_FIELD_TICKS +
                 (uint64_t)GW_ACTIVE_LINES * (uint64_t)GW_LINE_TICKS;
  return field->start_tick ==
             expected_sequence * (uint64_t)GW_FIELD_TICKS &&
         field->end_tick == expected_end;
}

static int checked_field_tick(const lf_genewhip_state *state,
                              uint64_t offset,
                              uint64_t *target_tick) {
  const uint64_t active_ticks =
      (uint64_t)GW_ACTIVE_LINES * (uint64_t)GW_LINE_TICKS;
  uint64_t sequence = 0U;
  if (state == NULL || target_tick == NULL ||
      offset > UINT64_MAX - state->next_field_sequence) {
    return 0;
  }
  sequence = state->next_field_sequence + offset;
  if (sequence > (UINT64_MAX - active_ticks) / (uint64_t)GW_FIELD_TICKS) {
    return 0;
  }
  *target_tick = sequence * (uint64_t)GW_FIELD_TICKS + active_ticks;
  return *target_tick >= state->current_tick &&
         *target_tick <= GW_MAX_TARGET_TICK;
}

static lf_status accept_sram_after_field(lf_genewhip_state *state) {
  uint8_t current[LF_GENEWHIP_SRAM_EXTENT];
  const gw_status core_status =
      gw_get_save_data(state->machine, current, sizeof(current));
  if (core_status != GW_OK) {
    state->poisoned = 1;
    return LF_UNSUPPORTED;
  }
  if (memcmp(current, state->accepted_sram, sizeof(current)) != 0) {
    if (state->media_generation == UINT64_MAX) {
      state->poisoned = 1;
      return LF_LIMIT_EXCEEDED;
    }
    memcpy(state->accepted_sram, current, sizeof(current));
    ++state->media_generation;
  }
  return LF_OK;
}

lf_status lf_genewhip_advance(lf_genewhip_state *state,
                              const lf_run_request *request,
                              lf_run_result *out) {
  size_t video_extent_bytes = 0U;
  size_t audio_samples = 0U;
  size_t required_audio_samples = 0U;
  uint32_t completed = 0U;
  uint32_t stop_reason = LF_STOP_BUDGET_REACHED;
  lf_status status = LF_OK;
  gw_diagnostic_record before = {0};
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
    out->stop_reason = state->halted != 0 ? LF_STOP_CORE_HALTED
                                          : LF_STOP_BUDGET_REACHED;
    return LF_OK;
  }
  if (state->halted != 0) {
    out->stop_reason = LF_STOP_CORE_HALTED;
    return LF_OK;
  }
  if (state->poisoned != 0 || !pinned_runtime_matches()) {
    return LF_UNSUPPORTED;
  }
  if (request->work_units > LF_GENEWHIP_MAX_WORK_UNITS ||
      state->cumulative_fields >
          (uint64_t)UINT32_MAX - (uint64_t)request->work_units ||
      (size_t)request->work_units >
          SIZE_MAX / LF_GENEWHIP_MAX_FIELD_AUDIO_SCALARS) {
    return LF_LIMIT_EXCEEDED;
  }
  required_audio_samples =
      (size_t)request->work_units * LF_GENEWHIP_MAX_FIELD_AUDIO_SCALARS;
  if (required_audio_samples > LF_GENEWHIP_MAX_AUDIO_SCALARS) {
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
      request->audio_capacity_samples < required_audio_samples) {
    return LF_BUFFER_TOO_SMALL;
  }
  {
    uint64_t first_target_tick = 0U;
    uint64_t last_target_tick = 0U;
    if (!checked_field_tick(state, (uint64_t)request->work_units - 1U,
                            &last_target_tick) ||
        !checked_field_tick(state, 0U, &first_target_tick) ||
        first_target_tick > last_target_tick) {
      return LF_LIMIT_EXCEEDED;
    }
  }
  status = read_diagnostics(state->machine, &before);
  if (status != LF_OK || before.tick != state->current_tick) {
    state->poisoned = 1;
    return LF_UNSUPPORTED;
  }
  if (before.stop_reason == GW_STOP_CPU_STOPPED ||
      before.stop_reason == GW_STOP_UNSUPPORTED_INSTRUCTION ||
      before.stop_reason == GW_STOP_UNSUPPORTED_ADDRESS ||
      before.stop_reason == GW_STOP_UNSUPPORTED_STATE) {
    state->halted = 1;
    out->stop_reason = LF_STOP_CORE_HALTED;
    return LF_OK;
  }
  status = schedule_pending_inputs(state);
  if (status != LF_OK) {
    state->poisoned = 1;
    return status;
  }

  for (uint32_t step = 0U; step < request->work_units; ++step) {
    uint64_t target_tick = 0U;
    gw_run_result native_result = {0};
    gw_video_field field = {0};
    gw_audio_read_result audio_result = {0};
    gw_diagnostic_record after = {0};
    const uint32_t *pixels = NULL;
    size_t field_audio_samples = 0U;
    gw_status core_status = GW_OK;
    uint64_t previous_tick = state->current_tick;
    const uint64_t expected_sequence = state->next_field_sequence;
#if defined(LF_GENEWHIP_TEST_OUTPUT_FAULTS)
    uint32_t test_fault = LF_GENEWHIP_TEST_FAULT_NONE;
#endif
    if (!checked_field_tick(state, 0U, &target_tick)) {
      state->poisoned = 1;
      status = LF_LIMIT_EXCEEDED;
      break;
    }
    native_result.struct_size = (uint32_t)sizeof(native_result);
    native_result.version = GW_API_VERSION;
    native_result.flags = 0U;
    state->media_import_open = 0;
    core_status = gw_run_until(state->machine, target_tick, &native_result);
    if (core_status != GW_OK) {
      status = map_genewhip_status(core_status);
      state->poisoned = 1;
      break;
    }
    status = read_diagnostics(state->machine, &after);
    if (status != LF_OK || after.tick != native_result.actual_tick ||
        native_result.requested_tick != target_tick ||
        native_result.actual_tick < previous_tick) {
      state->poisoned = 1;
      status = LF_UNSUPPORTED;
      break;
    }
    state->current_tick = native_result.actual_tick;
    if (native_result.stop_reason == GW_STOP_CPU_STOPPED ||
        native_result.stop_reason == GW_STOP_UNSUPPORTED_INSTRUCTION ||
        native_result.stop_reason == GW_STOP_UNSUPPORTED_ADDRESS ||
        native_result.stop_reason == GW_STOP_UNSUPPORTED_STATE ||
        after.stop_reason == GW_STOP_CPU_STOPPED ||
        after.stop_reason == GW_STOP_UNSUPPORTED_INSTRUCTION ||
        after.stop_reason == GW_STOP_UNSUPPORTED_ADDRESS ||
        after.stop_reason == GW_STOP_UNSUPPORTED_STATE) {
      state->halted = 1;
      stop_reason = LF_STOP_CORE_HALTED;
      break;
    }
    if (native_result.stop_reason != GW_STOP_FIELD_COMPLETE ||
        native_result.actual_tick < target_tick ||
        native_result.overshoot_ticks !=
            native_result.actual_tick - target_tick) {
      state->poisoned = 1;
      status = LF_UNSUPPORTED;
      break;
    }
    field.struct_size = (uint32_t)sizeof(field);
    field.version = GW_API_VERSION;
    core_status = gw_get_video_field(state->machine, &field, &pixels);
#if defined(LF_GENEWHIP_TEST_OUTPUT_FAULTS)
    test_fault = take_output_fault(state);
    if (test_fault == LF_GENEWHIP_TEST_FAULT_MISSING_VIDEO) {
      core_status = GW_ERROR_EMPTY;
      pixels = NULL;
    } else if (test_fault == LF_GENEWHIP_TEST_FAULT_DROPPED_VIDEO) {
      field.dropped = UINT64_C(1);
    }
#endif
    if (core_status != GW_OK ||
        !field_matches_expected(&field, pixels, expected_sequence)) {
      ++state->next_field_sequence;
      ++state->cumulative_fields;
      ++completed;
      state->poisoned = 1;
      status = LF_UNSUPPORTED;
      break;
    }
    fill_video_canvas(state, &field, pixels);

    audio_result.struct_size = (uint32_t)sizeof(audio_result);
    audio_result.version = GW_API_VERSION;
    core_status = gw_audio_read(state->machine, state->native_audio,
                                GW_AUDIO_QUEUE_FRAMES, &audio_result);
#if defined(LF_GENEWHIP_TEST_OUTPUT_FAULTS)
    if (test_fault == LF_GENEWHIP_TEST_FAULT_MISSING_AUDIO) {
      core_status = GW_ERROR_EMPTY;
    } else if (test_fault == LF_GENEWHIP_TEST_FAULT_LOST_AUDIO) {
      audio_result.lost = UINT64_C(1);
    }
#endif
    if (core_status != GW_OK ||
        audio_result.struct_size != (uint32_t)sizeof(audio_result) ||
        audio_result.version != GW_API_VERSION ||
        audio_result.lost != 0U || audio_result.produced == 0U ||
        audio_result.produced > GW_AUDIO_QUEUE_FRAMES ||
        audio_result.first_index != state->next_audio_first_index ||
        audio_result.flags != 0U ||
        audio_result.mix_id != GW_AUDIO_MIX_V1 ||
        audio_result.filter_id != GW_AUDIO_FILTER_BLEP_V1) {
      ++state->next_field_sequence;
      ++state->cumulative_fields;
      ++completed;
      state->poisoned = 1;
      status = LF_UNSUPPORTED;
      break;
    }
    for (size_t index = 0U;
         index < sizeof(audio_result.reserved) / sizeof(audio_result.reserved[0]);
         ++index) {
      if (audio_result.reserved[index] != 0U) {
        ++state->next_field_sequence;
        ++state->cumulative_fields;
        ++completed;
        state->poisoned = 1;
        status = LF_UNSUPPORTED;
        break;
      }
    }
    if (status != LF_OK) {
      break;
    }
    field_audio_samples =
        (size_t)audio_result.produced * (size_t)LF_GENEWHIP_AUDIO_CHANNELS;
    if (field_audio_samples >
            LF_GENEWHIP_MAX_FIELD_AUDIO_SCALARS ||
        field_audio_samples > required_audio_samples - audio_samples ||
        audio_result.produced > UINT64_MAX - state->next_audio_first_index) {
      ++state->next_field_sequence;
      ++state->cumulative_fields;
      ++completed;
      state->poisoned = 1;
      status = LF_UNSUPPORTED;
      break;
    }
    memcpy(state->staged_audio + audio_samples, state->native_audio,
           field_audio_samples * sizeof(state->staged_audio[0]));
    audio_samples += field_audio_samples;
    state->next_audio_first_index += (uint64_t)audio_result.produced;
    if (state->sram_enabled != 0) {
      status = accept_sram_after_field(state);
    }
    ++state->next_field_sequence;
    ++state->cumulative_fields;
    ++completed;
    if (status != LF_OK) {
      break;
    }
  }

  if (status != LF_OK) {
    out->stop_reason = LF_STOP_REJECTED;
    out->actual_units = completed;
    out->cumulative_units = state->cumulative_fields;
    return status;
  }
  if (completed != 0U) {
    for (size_t y = 0U; y < (size_t)LF_GENEWHIP_VIDEO_HEIGHT; ++y) {
      memcpy(request->video_data + y * request->video_stride_bytes,
             state->staged_video + y * LF_GENEWHIP_VIDEO_ROW_BYTES,
             LF_GENEWHIP_VIDEO_ROW_BYTES);
    }
    if (audio_samples != 0U) {
      memcpy(request->audio_data, state->staged_audio,
             audio_samples * sizeof(state->staged_audio[0]));
    }
    out->video_valid = 1U;
    out->audio_valid = 1U;
    out->video_extent_bytes = video_extent_bytes;
    out->audio_produced_samples = audio_samples;
  }
  out->actual_units = completed;
  out->overshoot_units = 0U;
  out->sampled_buttons = state->pending_buttons;
  out->cumulative_units = state->cumulative_fields;
  out->stop_reason = stop_reason;
  return LF_OK;
}

lf_status lf_genewhip_copy_media(lf_genewhip_state *state,
                                 uint8_t *destination,
                                 size_t capacity_bytes, lf_media_info *out) {
  if (state == NULL || destination == NULL || out == NULL ||
      out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->loaded == 0 || state->sram_enabled == 0 ||
      state->poisoned != 0) {
    return LF_UNSUPPORTED;
  }
  if (capacity_bytes < LF_GENEWHIP_SRAM_EXTENT) {
    return LF_BUFFER_TOO_SMALL;
  }
  memcpy(destination, state->accepted_sram, LF_GENEWHIP_SRAM_EXTENT);
  *out = (lf_media_info){
      .struct_size = sizeof(*out),
      .identity = LF_GENEWHIP_SRAM_MEDIA_IDENTITY,
      .extent_bytes = LF_GENEWHIP_SRAM_EXTENT,
      .guest_generation = state->media_generation,
  };
  return LF_OK;
}

lf_status lf_genewhip_import_media(lf_genewhip_state *state,
                                   const char *identity,
                                   const uint8_t *source,
                                   size_t extent_bytes) {
  gw_status core_status = GW_OK;
  if (state == NULL || identity == NULL || identity[0] == '\0' ||
      source == NULL || extent_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->loaded == 0 || state->sram_enabled == 0 ||
      state->poisoned != 0) {
    return LF_UNSUPPORTED;
  }
  if (strcmp(identity, LF_GENEWHIP_SRAM_MEDIA_IDENTITY) != 0) {
    return LF_UNSUPPORTED;
  }
  if (extent_bytes != LF_GENEWHIP_SRAM_EXTENT) {
    return LF_INVALID_ARGUMENT;
  }
  if (state->media_import_open == 0) {
    return LF_INVALID_ARGUMENT;
  }
  core_status = gw_set_save_data(state->machine, &state->save_info, source,
                                 LF_GENEWHIP_SRAM_EXTENT);
  if (core_status != GW_OK) {
    return map_genewhip_status(core_status);
  }
  memcpy(state->accepted_sram, source, LF_GENEWHIP_SRAM_EXTENT);
  return LF_OK;
}


#ifdef LF_WEB_BUILD
/* The provider checks ROM, configuration, version and checksum before mutation.
   Keep battery-backed cartridges on their independent save path. */
lf_status lf_genewhip_snapshot_size(lf_genewhip_state *state, size_t *size) {
  uint32_t bytes = 0;
  if (!state || !size || !state->loaded) return LF_INVALID_ARGUMENT;
  if (state->sram_enabled || state->poisoned) return LF_UNSUPPORTED;
  if (gw_get_state_size(state->machine, &bytes) != GW_OK) return LF_UNSUPPORTED;
  *size = bytes;
  return LF_OK;
}

lf_status lf_genewhip_capture_snapshot(lf_genewhip_state *state,
                                       uint8_t *data, size_t capacity) {
  size_t size = 0;
  lf_status status = lf_genewhip_snapshot_size(state, &size);
  if (status != LF_OK) return status;
  if (!data) return LF_INVALID_ARGUMENT;
  if (capacity < size) return LF_BUFFER_TOO_SMALL;
  gw_state_result result = {.struct_size = sizeof(result), .version = GW_API_VERSION};
  return map_genewhip_status(gw_get_state_data(state->machine, data, size, &result));
}

lf_status lf_genewhip_restore_snapshot(lf_genewhip_state *state,
                                       const uint8_t *data, size_t length) {
  size_t size = 0;
  lf_status status = lf_genewhip_snapshot_size(state, &size);
  if (status != LF_OK) return status;
  if (!data || size != length) return LF_INVALID_ARGUMENT;
  gw_state_load_result result = {.struct_size = sizeof(result), .version = GW_API_VERSION};
  if (gw_set_state_data(state->machine, data, length, &result) != GW_OK) {
    return LF_INVALID_ARGUMENT;
  }
  state->current_tick = result.emulated_tick;
  state->next_field_sequence = result.emulated_tick < GW_ACTIVE_LINES * GW_LINE_TICKS
      ? 0U : result.emulated_field_sequence + 1U;
  state->cumulative_fields = state->next_field_sequence;
  state->next_audio_first_index = result.audio_first_index;
  // Re-submit both ports, including releases, after restoring guest input.
  state->scheduled_buttons = ~state->pending_buttons;
  state->halted = 0;
  return LF_OK;
}
#endif
