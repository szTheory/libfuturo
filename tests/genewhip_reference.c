#include <genewhip/genewhip.h>

#include "genewhip_fixture.h"
#include "genewhip_oracle.h"
#include "sha256.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define LF_GENEWHIP_FRAME_BYTES ((size_t)320U * (size_t)224U * 3U)
#define LF_GENEWHIP_PCM_BYTES \
  ((size_t)LF_GENEWHIP_ORACLE_MAX_AUDIO_SCALARS * sizeof(int16_t))
#define LF_GENEWHIP_VISIBLE_PORTS 2U

static const uint32_t k_input_scenarios[LF_GENEWHIP_ORACLE_FIELDS] = {
    UINT32_C(0x0000), UINT32_C(0x0000), UINT32_C(0x1111),
    UINT32_C(0xc224), UINT32_C(0x0004), UINT32_C(0x24c2),
    UINT32_C(0x0000)};

typedef struct lf_genewhip_capture {
  uint32_t width;
  uint32_t height;
  uint64_t sequence;
  uint32_t audio_samples;
  uint32_t nonblack_pixels;
  uint32_t unique_colors;
  uint8_t pad_bytes[4];
  uint8_t video_sha256[32];
  uint8_t active_sha256[32];
  uint8_t horizontal_edge_rgb[12];
  uint8_t pcm_sha256[32];
} lf_genewhip_capture;

typedef struct lf_genewhip_tap {
  size_t index;
  size_t failures;
} lf_genewhip_tap;

static void check(lf_genewhip_tap *tap, int passed, const char *name) {
  if (tap == NULL) {
    return;
  }
  ++tap->index;
  if (passed != 0) {
    (void)printf("ok %zu - %s\n", tap->index, name);
  } else {
    (void)printf("not ok %zu - %s\n", tap->index, name);
    ++tap->failures;
  }
}

static void digest_to_hex(const uint8_t digest[32], char output[65]) {
  static const char digits[] = "0123456789abcdef";
  if (digest == NULL || output == NULL) {
    return;
  }
  for (size_t index = 0U; index < 32U; ++index) {
    output[index * 2U] = digits[digest[index] >> 4U];
    output[index * 2U + 1U] = digits[digest[index] & UINT8_C(0x0f)];
  }
  output[64] = '\0';
}

static int digest_matches(const uint8_t actual[32],
                          const uint8_t expected[32]) {
  return actual != NULL && expected != NULL &&
         memcmp(actual, expected, 32U) == 0;
}

static int make_frame_digest(const gw_video_field *field,
                             const uint32_t *pixels,
                             uint8_t destination[32]) {
  uint8_t frame[LF_GENEWHIP_FRAME_BYTES];
  const size_t pitch_pixels = (size_t)field->pitch_bytes / sizeof(uint32_t);
  const size_t x_offset = field->width == 256U ? 32U : 0U;
  if (field == NULL || pixels == NULL || destination == NULL ||
      (field->width != 256U && field->width != 320U) ||
      field->height != 224U ||
      field->pitch_bytes < field->width * (uint32_t)sizeof(uint32_t) ||
      field->pitch_bytes % (uint32_t)sizeof(uint32_t) != 0U) {
    return 0;
  }
  memset(frame, 0, sizeof(frame));
  for (size_t y = 0U; y < (size_t)field->height; ++y) {
    for (size_t x = 0U; x < (size_t)field->width; ++x) {
      const uint32_t pixel = pixels[y * pitch_pixels + x];
      const size_t offset = (y * (size_t)320U + x + x_offset) * 3U;
      frame[offset] = (uint8_t)((pixel >> 16U) & UINT32_C(0xff));
      frame[offset + 1U] = (uint8_t)((pixel >> 8U) & UINT32_C(0xff));
      frame[offset + 2U] = (uint8_t)(pixel & UINT32_C(0xff));
    }
  }
  return lf_sha256_bytes(frame, sizeof(frame), destination);
}

static int make_active_digest(const gw_video_field *field,
                              const uint32_t *pixels,
                              uint8_t destination[32],
                              uint8_t horizontal_edge_rgb[12]) {
  uint8_t frame[(size_t)256U * (size_t)224U * 3U];
  const size_t pitch_pixels =
      field == NULL ? 0U : (size_t)field->pitch_bytes / sizeof(uint32_t);
  if (field == NULL || pixels == NULL || destination == NULL ||
      field->width != 256U || field->height != 224U ||
      field->pitch_bytes < field->width * (uint32_t)sizeof(uint32_t) ||
      field->pitch_bytes % (uint32_t)sizeof(uint32_t) != 0U) {
    return 0;
  }
  for (size_t y = 0U; y < (size_t)field->height; ++y) {
    for (size_t x = 0U; x < (size_t)field->width; ++x) {
      const uint32_t pixel = pixels[y * pitch_pixels + x];
      const size_t offset = (y * (size_t)256U + x) * 3U;
      frame[offset] = (uint8_t)((pixel >> 16U) & UINT32_C(0xff));
      frame[offset + 1U] = (uint8_t)((pixel >> 8U) & UINT32_C(0xff));
      frame[offset + 2U] = (uint8_t)(pixel & UINT32_C(0xff));
    }
  }
  if (horizontal_edge_rgb != NULL) {
    static const size_t edge_x[4] = {0U, 1U, 254U, 255U};
    for (size_t edge = 0U; edge < 4U; ++edge) {
      const uint32_t pixel = pixels[(size_t)112U * pitch_pixels + edge_x[edge]];
      horizontal_edge_rgb[edge * 3U] =
          (uint8_t)((pixel >> 16U) & UINT32_C(0xff));
      horizontal_edge_rgb[edge * 3U + 1U] =
          (uint8_t)((pixel >> 8U) & UINT32_C(0xff));
      horizontal_edge_rgb[edge * 3U + 2U] =
          (uint8_t)(pixel & UINT32_C(0xff));
    }
  }
  return lf_sha256_bytes(frame, sizeof(frame), destination);
}

static int make_pcm_digest(const int16_t *samples, size_t sample_count,
                           uint8_t destination[32]) {
  uint8_t canonical[LF_GENEWHIP_PCM_BYTES];
  if (samples == NULL || destination == NULL ||
      sample_count > LF_GENEWHIP_ORACLE_MAX_AUDIO_SCALARS ||
      (sample_count & 1U) != 0U) {
    return 0;
  }
  for (size_t index = 0U; index < sample_count; ++index) {
    const uint16_t sample = (uint16_t)samples[index];
    canonical[index * 2U] = (uint8_t)(sample & UINT16_C(0x00ff));
    canonical[index * 2U + 1U] = (uint8_t)(sample >> 8U);
  }
  return lf_sha256_bytes(canonical, sample_count * 2U, destination);
}

static int capture_native_sequence(uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES],
                                   uint8_t rom_digest[32],
                                   lf_genewhip_capture captures
                                       [LF_GENEWHIP_ORACLE_FIELDS],
                                   uint32_t visible_port, int h32,
                                   int measure) {
  gw_config config = {0};
  gw_machine *machine = NULL;
  uint32_t scheduled_buttons = 0U;
  uint64_t current_tick = 0U;
  int succeeded = 0;
  const size_t rom_size = rom == NULL
                              ? 0U
                              : (h32 != 0
                                     ? lf_build_genewhip_h32_fixture(
                                           rom, LF_GENEWHIP_FIXTURE_ROM_BYTES,
                                           visible_port)
                                     : lf_build_genewhip_fixture(
                                           rom, LF_GENEWHIP_FIXTURE_ROM_BYTES,
                                           visible_port));
  if (rom == NULL || rom_digest == NULL || captures == NULL ||
      (h32 != 0 && h32 != 1) ||
      rom_size != LF_GENEWHIP_FIXTURE_ROM_BYTES ||
      !lf_sha256_bytes(rom, LF_GENEWHIP_FIXTURE_ROM_BYTES, rom_digest)) {
    if (measure != 0) {
      (void)fprintf(stderr, "fixture emission failed (size=%zu)\n", rom_size);
    }
    return 0;
  }
  memset(captures, 0,
         sizeof(*captures) * (size_t)LF_GENEWHIP_ORACLE_FIELDS);
  if (gw_api_version() != GW_API_VERSION) {
    if (measure != 0) {
      (void)fprintf(stderr, "unexpected runtime API: %u\n", gw_api_version());
    }
    return 0;
  }
  config.struct_size = (uint32_t)sizeof(config);
  config.version = GW_API_VERSION;
  config.profile = GW_PROFILE_VA3_NTSC_U;
  config.reset_policy = GW_RESET_DETERMINISTIC_ZERO;
  config.port_device[0] = GW_DEVICE_PAD3;
  config.port_device[1] = GW_DEVICE_PAD3;
  config.audio_rate_hz = UINT32_C(48000);
  config.save_profile = GW_SAVE_PROFILE_NONE;
  config.mapper_profile = GW_MAPPER_PROFILE_NONE;
  if (gw_create(&config, &machine) != GW_OK || machine == NULL ||
      gw_load_rom(machine, rom, LF_GENEWHIP_FIXTURE_ROM_BYTES) != GW_OK) {
    if (measure != 0) {
      (void)fputs("native create or ROM load failed\n", stderr);
    }
    goto done;
  }
  {
    gw_diagnostic_record diagnostic = {
        .struct_size = (uint32_t)sizeof(diagnostic),
        .version = GW_API_VERSION,
    };
    const gw_status diagnostic_status =
        gw_get_diagnostics(machine, &diagnostic);
    if (diagnostic_status != GW_OK ||
        diagnostic.profile != GW_PROFILE_VA3_NTSC_U) {
      if (measure != 0) {
        (void)fprintf(stderr,
                      "initial diagnostics failed: status=%u profile=%u tick=%llu\n",
                      diagnostic_status, diagnostic.profile,
                      (unsigned long long)diagnostic.tick);
      }
      goto done;
    }
    current_tick = diagnostic.tick;
  }

  for (size_t index = 0U; index < (size_t)LF_GENEWHIP_ORACLE_FIELDS; ++index) {
    const uint64_t target_tick =
        (uint64_t)index * (uint64_t)GW_FIELD_TICKS +
        (uint64_t)GW_ACTIVE_LINES * (uint64_t)GW_LINE_TICKS;
    gw_run_result run = {0};
    gw_video_field field = {
        .struct_size = (uint32_t)sizeof(field),
        .version = GW_API_VERSION,
    };
    gw_audio_read_result audio = {0};
    gw_diagnostic_record diagnostic = {
        .struct_size = (uint32_t)sizeof(diagnostic),
        .version = GW_API_VERSION,
    };
    const uint32_t *pixels = NULL;
    int16_t pcm[LF_GENEWHIP_ORACLE_MAX_AUDIO_SCALARS];
    uint8_t observed[4] = {0};
    size_t first_scalar = 0U;
    gw_status status = GW_OK;

    for (uint32_t port = 0U; port < 2U; ++port) {
      const uint32_t port_mask = UINT32_C(0xff) << (port * 8U);
      const uint32_t desired =
          (h32 != 0 ? 0U : k_input_scenarios[index]) & port_mask;
      const uint32_t previously_scheduled = scheduled_buttons & port_mask;
      if (desired != previously_scheduled) {
        gw_event event = {0};
        event.struct_size = (uint32_t)sizeof(event);
        event.version = GW_API_VERSION;
        event.tick = current_tick;
        event.type = GW_EVENT_PAD_STATE;
        event.port = port;
        event.mask = (desired >> (port * 8U)) & GW_BUTTON_MASK_PAD3;
        status = gw_schedule_event(machine, &event);
        if (status != GW_OK) {
          if (measure != 0) {
            (void)fprintf(stderr, "pad event rejected at field %zu: %u\n",
                          index, status);
          }
          goto done;
        }
        scheduled_buttons = (scheduled_buttons & ~port_mask) | desired;
      }
    }

    run.struct_size = (uint32_t)sizeof(run);
    run.version = GW_API_VERSION;
    run.flags = 0U;
    status = gw_run_until(machine, target_tick, &run);
    if (status != GW_OK || run.stop_reason != GW_STOP_FIELD_COMPLETE ||
        run.actual_tick < target_tick ||
        run.overshoot_ticks != run.actual_tick - target_tick) {
      if (measure != 0) {
        (void)fprintf(stderr,
                      "field %zu run failed: status=%u stop=%u pc=%06x opcode=%04x fault=%06x target=%llu actual=%llu overshoot=%llu\n",
                      index, status, run.stop_reason,
                      run.instruction_address, run.opcode,
                      run.fault_address,
                      (unsigned long long)target_tick,
                      (unsigned long long)run.actual_tick,
                      (unsigned long long)run.overshoot_ticks);
      }
      goto done;
    }
    status = gw_get_video_field(machine, &field, &pixels);
    if (status != GW_OK || field.sequence != (uint64_t)index ||
        field.width != (h32 != 0 ? 256U : (index == 0U ? 256U : 320U)) ||
        field.dropped != 0U ||
        !make_frame_digest(&field, pixels, captures[index].video_sha256) ||
        (h32 != 0 &&
         !make_active_digest(&field, pixels, captures[index].active_sha256,
                             captures[index].horizontal_edge_rgb))) {
      if (measure != 0) {
        (void)fprintf(stderr,
                      "field %zu video failed: status=%u width=%u height=%u seq=%llu dropped=%llu pixels=%p\n",
                      index, status, field.width, field.height,
                      (unsigned long long)field.sequence,
                      (unsigned long long)field.dropped, (const void *)pixels);
      }
      goto done;
    }
    captures[index].width = field.width;
    captures[index].height = field.height;
    captures[index].sequence = field.sequence;
    {
      uint32_t colors[64] = {0U};
      for (size_t y = 0U; y < (size_t)field.height; ++y) {
        for (size_t x = 0U; x < (size_t)field.width; ++x) {
          const uint32_t pixel =
              pixels[y * ((size_t)field.pitch_bytes / sizeof(uint32_t)) + x];
          if ((pixel & UINT32_C(0x00ffffff)) != 0U) {
            ++captures[index].nonblack_pixels;
          }
          {
            int known_color = 0;
            for (uint32_t color = 0U;
                 color < captures[index].unique_colors; ++color) {
              if (colors[color] == pixel) {
                known_color = 1;
                break;
              }
            }
            if (known_color == 0 && captures[index].unique_colors < 64U) {
              colors[captures[index].unique_colors++] = pixel;
            }
          }
        }
      }
    }
    audio.struct_size = (uint32_t)sizeof(audio);
    audio.version = GW_API_VERSION;
    status = gw_audio_read(machine, pcm, GW_AUDIO_QUEUE_FRAMES, &audio);
    if (status != GW_OK || audio.lost != 0U || audio.flags != 0U ||
        audio.mix_id != GW_AUDIO_MIX_V1 ||
        audio.filter_id != GW_AUDIO_FILTER_BLEP_V1 ||
        audio.produced > GW_AUDIO_QUEUE_FRAMES) {
      if (measure != 0) {
        (void)fprintf(stderr,
                      "field %zu audio failed: status=%u lost=%llu flags=%u mix=%u filter=%u produced=%u\n",
                      index, status, (unsigned long long)audio.lost,
                      audio.flags, audio.mix_id, audio.filter_id,
                      audio.produced);
      }
      goto done;
    }
    captures[index].audio_samples =
        audio.produced * UINT32_C(2);
    if (!make_pcm_digest(pcm, (size_t)captures[index].audio_samples,
                         captures[index].pcm_sha256)) {
      if (measure != 0) {
        (void)fprintf(stderr, "field %zu PCM digest failed\n", index);
      }
      goto done;
    }
    for (size_t sample = 0U; sample < (size_t)captures[index].audio_samples;
         ++sample) {
      if (pcm[sample] != 0) {
        ++first_scalar;
      }
    }
    if (first_scalar == 0U ||
        gw_peek_memory(machine, LF_GENEWHIP_FIXTURE_PAD0_OBSERVATION,
                       observed, sizeof(observed)) != GW_OK) {
      if (measure != 0) {
        (void)fprintf(stderr,
                      "field %zu guest observation failed (nonzero_audio=%zu)\n",
                      index, first_scalar);
      }
      goto done;
    }
    memcpy(captures[index].pad_bytes, observed, sizeof(observed));
    if (gw_get_diagnostics(machine, &diagnostic) != GW_OK ||
        diagnostic.tick != run.actual_tick) {
      if (measure != 0) {
        (void)fprintf(stderr,
                      "field %zu post-run diagnostics failed: tick=%llu run=%llu\n",
                      index, (unsigned long long)diagnostic.tick,
                      (unsigned long long)run.actual_tick);
      }
      goto done;
    }
    current_tick = run.actual_tick;
  }
  succeeded = 1;

done:
  if (machine != NULL) {
    gw_destroy(machine);
  }
  return succeeded;
}

static int load_native_rom(gw_machine **machine, const uint8_t *rom,
                           size_t rom_size) {
  gw_config config = {0};
  if (machine == NULL || rom == NULL || rom_size == 0U) {
    return 0;
  }
  *machine = NULL;
  config.struct_size = (uint32_t)sizeof(config);
  config.version = GW_API_VERSION;
  config.profile = GW_PROFILE_VA3_NTSC_U;
  config.reset_policy = GW_RESET_DETERMINISTIC_ZERO;
  config.port_device[0] = GW_DEVICE_PAD3;
  config.port_device[1] = GW_DEVICE_PAD3;
  config.audio_rate_hz = UINT32_C(48000);
  config.save_profile = GW_SAVE_PROFILE_NONE;
  config.mapper_profile = GW_MAPPER_PROFILE_NONE;
  return gw_create(&config, machine) == GW_OK && *machine != NULL &&
         gw_load_rom(*machine, rom, rom_size) == GW_OK;
}

static int run_native_halt_probes(lf_genewhip_tap *tap, int measure) {
  const uint64_t first_field_target =
      (uint64_t)GW_ACTIVE_LINES * (uint64_t)GW_LINE_TICKS;
  const uint64_t second_field_target =
      (uint64_t)GW_FIELD_TICKS + first_field_target;
  uint8_t immediate_rom[516] = {0};
  uint8_t unsupported_rom[514] = {0};
  uint8_t *delayed_rom = NULL;
  gw_machine *machine = NULL;
  gw_video_field field = {0};
  const uint32_t *pixels = NULL;
  gw_run_result immediate = {0};
  gw_run_result repeated = {0};
  gw_run_result unsupported = {0};
  gw_run_result unsupported_repeated = {0};
  gw_run_result delayed_field = {0};
  gw_run_result delayed_stop = {0};
  gw_diagnostic_record immediate_diagnostic = {0};
  gw_diagnostic_record unsupported_diagnostic = {0};
  gw_diagnostic_record delayed_diagnostic = {0};
  size_t delayed_rom_size = 0U;
  size_t stop_tests = 0U;
  char name[128];
  lf_genewhip_tap local_tap = {0};
  if (tap == NULL) {
    tap = &local_tap;
  }

  if (lf_build_genewhip_halt_fixture(immediate_rom, sizeof(immediate_rom),
                                     0U, 0) != sizeof(immediate_rom) ||
      lf_build_genewhip_halt_fixture(unsupported_rom, sizeof(unsupported_rom),
                                     0U, 1) != sizeof(unsupported_rom)) {
    return 0;
  }
  delayed_rom = (uint8_t *)malloc((size_t)65536U);
  if (delayed_rom == NULL) {
    return 0;
  }
  delayed_rom_size = lf_build_genewhip_halt_fixture(
      delayed_rom, (size_t)65536U, (size_t)32510U, 0);
  if (delayed_rom_size != (size_t)65536U) {
    free(delayed_rom);
    return 0;
  }

  if (!load_native_rom(&machine, immediate_rom, sizeof(immediate_rom))) {
    free(delayed_rom);
    if (machine != NULL) {
      gw_destroy(machine);
    }
    return 0;
  }
  field.struct_size = (uint32_t)sizeof(field);
  field.version = GW_API_VERSION;
  pixels = NULL;
  const gw_status empty_before_immediate =
      gw_get_video_field(machine, &field, &pixels);
  snprintf(name, sizeof(name), "immediate STOP has no completed video field");
  check(tap, empty_before_immediate == GW_ERROR_EMPTY && pixels == NULL, name);
  ++stop_tests;
  immediate.struct_size = (uint32_t)sizeof(immediate);
  immediate.version = GW_API_VERSION;
  immediate.flags = 0U;
  const gw_status immediate_status =
      gw_run_until(machine, first_field_target, &immediate);
  repeated.struct_size = (uint32_t)sizeof(repeated);
  repeated.version = GW_API_VERSION;
  repeated.flags = 0U;
  const gw_status repeated_status =
      gw_run_until(machine, second_field_target, &repeated);
  immediate_diagnostic.struct_size =
      (uint32_t)sizeof(immediate_diagnostic);
  immediate_diagnostic.version = GW_API_VERSION;
  const gw_status immediate_diagnostic_status =
      gw_get_diagnostics(machine, &immediate_diagnostic);
  snprintf(name, sizeof(name), "immediate STOP latches native CPU stop");
  check(tap, immediate_status == GW_OK &&
                 immediate_diagnostic_status == GW_OK &&
                 immediate_diagnostic.stop_reason == GW_STOP_CPU_STOPPED &&
                 immediate_diagnostic.pc >=
                     (uint32_t)LF_GENEWHIP_FIXTURE_HALT_ENTRY_OFFSET &&
                 immediate.opcode == UINT32_C(0x4e72),
        name);
  ++stop_tests;
  snprintf(name, sizeof(name), "immediate STOP remains latched without progress");
  check(tap, repeated_status == GW_OK &&
                 repeated.stop_reason == GW_STOP_FIELD_COMPLETE &&
                 immediate_diagnostic_status == GW_OK &&
                 immediate_diagnostic.stop_reason == GW_STOP_CPU_STOPPED &&
                 repeated.actual_tick > immediate.actual_tick,
        name);
  ++stop_tests;
  if (measure != 0) {
    (void)printf("STOP immediate status=%u run_reason=%u diag_reason=%u diag_pc=%06x opcode=%04x run_tick=%llu repeated_tick=%llu empty_field=%u\n",
                 immediate_status, immediate.stop_reason,
                 immediate_diagnostic.stop_reason, immediate_diagnostic.pc,
                 immediate.opcode,
                 (unsigned long long)immediate.actual_tick,
                 (unsigned long long)repeated.actual_tick,
                 empty_before_immediate);
  }
  gw_destroy(machine);
  machine = NULL;

  if (!load_native_rom(&machine, unsupported_rom, sizeof(unsupported_rom))) {
    free(delayed_rom);
    if (machine != NULL) {
      gw_destroy(machine);
    }
    return 0;
  }
  unsupported.struct_size = (uint32_t)sizeof(unsupported);
  unsupported.version = GW_API_VERSION;
  unsupported.flags = 0U;
  const gw_status unsupported_status =
      gw_run_until(machine, first_field_target, &unsupported);
  unsupported_repeated.struct_size = (uint32_t)sizeof(unsupported_repeated);
  unsupported_repeated.version = GW_API_VERSION;
  unsupported_repeated.flags = 0U;
  const gw_status unsupported_repeated_status =
      gw_run_until(machine, second_field_target, &unsupported_repeated);
  unsupported_diagnostic.struct_size =
      (uint32_t)sizeof(unsupported_diagnostic);
  unsupported_diagnostic.version = GW_API_VERSION;
  const gw_status unsupported_diagnostic_status =
      gw_get_diagnostics(machine, &unsupported_diagnostic);
  snprintf(name, sizeof(name), "unsupported opcode reports native stop and PC");
  check(tap, unsupported_status == GW_OK &&
                 unsupported_diagnostic_status == GW_OK &&
                 unsupported_diagnostic.stop_reason ==
                     GW_STOP_UNSUPPORTED_INSTRUCTION &&
                 unsupported.stop_reason == GW_STOP_UNSUPPORTED_INSTRUCTION &&
                 unsupported.instruction_address ==
                     (uint32_t)LF_GENEWHIP_FIXTURE_HALT_ENTRY_OFFSET &&
                 unsupported.opcode == UINT32_C(0xffff),
        name);
  ++stop_tests;
  snprintf(name, sizeof(name), "unsupported opcode remains sticky");
  check(tap, unsupported_repeated_status == GW_OK &&
                 unsupported_repeated.stop_reason == GW_STOP_UNSUPPORTED_INSTRUCTION &&
                 unsupported_diagnostic_status == GW_OK &&
                 unsupported_diagnostic.stop_reason ==
                     GW_STOP_UNSUPPORTED_INSTRUCTION &&
                 unsupported_repeated.actual_tick == unsupported.actual_tick,
        name);
  ++stop_tests;
  if (measure != 0) {
    (void)printf("STOP unsupported status=%u run_reason=%u diag_reason=%u pc=%06x opcode=%04x run_tick=%llu repeated_tick=%llu\n",
                 unsupported_status, unsupported.stop_reason,
                 unsupported_diagnostic.stop_reason,
                 unsupported.instruction_address, unsupported.opcode,
                 (unsigned long long)unsupported.actual_tick,
                 (unsigned long long)unsupported_repeated.actual_tick);
  }
  gw_destroy(machine);
  machine = NULL;

  if (!load_native_rom(&machine, delayed_rom, delayed_rom_size)) {
    free(delayed_rom);
    if (machine != NULL) {
      gw_destroy(machine);
    }
    return 0;
  }
  free(delayed_rom);
  field = (gw_video_field){
      .struct_size = (uint32_t)sizeof(field),
      .version = GW_API_VERSION,
  };
  pixels = NULL;
  const gw_status empty_before_delayed =
      gw_get_video_field(machine, &field, &pixels);
  snprintf(name, sizeof(name), "delayed fixture starts without a field");
  check(tap, empty_before_delayed == GW_ERROR_EMPTY && pixels == NULL, name);
  ++stop_tests;
  delayed_field.struct_size = (uint32_t)sizeof(delayed_field);
  delayed_field.version = GW_API_VERSION;
  delayed_field.flags = 0U;
  const gw_status delayed_field_status =
      gw_run_until(machine, first_field_target, &delayed_field);
  field = (gw_video_field){
      .struct_size = (uint32_t)sizeof(field),
      .version = GW_API_VERSION,
  };
  pixels = NULL;
  const gw_status completed_field_status =
      gw_get_video_field(machine, &field, &pixels);
  snprintf(name, sizeof(name), "delayed fixture first reaches a full field");
  check(tap, delayed_field_status == GW_OK &&
                 delayed_field.stop_reason == GW_STOP_FIELD_COMPLETE &&
                 delayed_field.actual_tick >= first_field_target &&
                 completed_field_status == GW_OK && pixels != NULL &&
                 field.sequence == 0U,
        name);
  ++stop_tests;
  delayed_stop.struct_size = (uint32_t)sizeof(delayed_stop);
  delayed_stop.version = GW_API_VERSION;
  delayed_stop.flags = 0U;
  const gw_status delayed_stop_status =
      gw_run_until(machine, second_field_target, &delayed_stop);
  delayed_diagnostic.struct_size = (uint32_t)sizeof(delayed_diagnostic);
  delayed_diagnostic.version = GW_API_VERSION;
  const gw_status delayed_diagnostic_status =
      gw_get_diagnostics(machine, &delayed_diagnostic);
  snprintf(name, sizeof(name), "delayed STOP follows one clean field");
  check(tap, delayed_stop_status == GW_OK &&
                 delayed_diagnostic_status == GW_OK &&
                 delayed_diagnostic.stop_reason == GW_STOP_CPU_STOPPED &&
                 delayed_stop.instruction_address >=
                     (uint32_t)LF_GENEWHIP_FIXTURE_HALT_ENTRY_OFFSET &&
                 delayed_stop.opcode == UINT32_C(0x4e72) &&
                 delayed_stop.actual_tick == second_field_target &&
                 delayed_diagnostic.tick == second_field_target,
        name);
  ++stop_tests;
  field = (gw_video_field){
      .struct_size = (uint32_t)sizeof(field),
      .version = GW_API_VERSION,
  };
  pixels = NULL;
  const gw_status retained_field_status =
      gw_get_video_field(machine, &field, &pixels);
  snprintf(name, sizeof(name),
           "stopped VDP field is observable only to native reference");
  check(tap, retained_field_status == GW_OK && pixels != NULL &&
                 field.sequence == 1U && field.end_tick == second_field_target,
        name);
  ++stop_tests;
  if (measure != 0) {
    (void)printf("STOP delayed first_status=%u first_reason=%u first_tick=%llu second_status=%u second_run_reason=%u diag_reason=%u pc=%06x opcode=%04x stop_tick=%llu retained_sequence=%llu\n",
                 delayed_field_status, delayed_field.stop_reason,
                 (unsigned long long)delayed_field.actual_tick,
                 delayed_stop_status, delayed_stop.stop_reason,
                 delayed_diagnostic.stop_reason,
                 delayed_stop.instruction_address, delayed_stop.opcode,
                 (unsigned long long)delayed_stop.actual_tick,
                 (unsigned long long)field.sequence);
  }
  gw_destroy(machine);

  return tap->failures == 0U && stop_tests == 9U;
}

static int run_native_loss_probe(lf_genewhip_tap *tap, int measure) {
  const uint64_t target_tick =
      UINT64_C(11) * (uint64_t)GW_FIELD_TICKS +
      (uint64_t)GW_ACTIVE_LINES * (uint64_t)GW_LINE_TICKS;
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  int16_t pcm[(size_t)GW_AUDIO_QUEUE_FRAMES * (size_t)2U];
  gw_machine *machine = NULL;
  gw_video_field field = {
      .struct_size = (uint32_t)sizeof(field),
      .version = GW_API_VERSION,
  };
  gw_run_result run = {
      .struct_size = (uint32_t)sizeof(run),
      .version = GW_API_VERSION,
      .flags = GW_RUN_CONTINUE_PAST_FIELD,
  };
  gw_audio_read_result audio = {
      .struct_size = (uint32_t)sizeof(audio),
      .version = GW_API_VERSION,
  };
  const uint32_t *pixels = NULL;
  const size_t rom_size = lf_build_genewhip_fixture(
      rom, sizeof(rom), 0U);
  const gw_status load_status =
      rom_size == sizeof(rom) && load_native_rom(&machine, rom, rom_size)
          ? GW_OK
          : GW_ERROR_ROM;
  lf_genewhip_tap local_tap = {0};
  if (tap == NULL) {
    tap = &local_tap;
  }
  char name[128];
  if (load_status != GW_OK) {
    if (machine != NULL) {
      gw_destroy(machine);
    }
    return 0;
  }
  const gw_status empty_status = gw_get_video_field(machine, &field, &pixels);
  snprintf(name, sizeof(name), "native loss probe starts without a field");
  check(tap, empty_status == GW_ERROR_EMPTY && pixels == NULL, name);
  run.requested_tick = target_tick;
  const gw_status run_status = gw_run_until(machine, target_tick, &run);
  snprintf(name, sizeof(name), "native continue-past-field run reaches target");
  check(tap, run_status == GW_OK && run.stop_reason == GW_STOP_TARGET &&
                 run.actual_tick >= target_tick,
        name);
  field = (gw_video_field){
      .struct_size = (uint32_t)sizeof(field),
      .version = GW_API_VERSION,
  };
  pixels = NULL;
  const gw_status field_status =
      gw_get_video_field(machine, &field, &pixels);
  snprintf(name, sizeof(name), "direct native run reports overwritten fields");
  check(tap, field_status == GW_OK && pixels != NULL && field.sequence >= 10U &&
                 field.dropped > 0U && field.flags == 0U,
        name);
  const gw_status audio_status =
      gw_audio_read(machine, pcm, GW_AUDIO_QUEUE_FRAMES, &audio);
  snprintf(name, sizeof(name), "undrained native run reports PCM loss");
  check(tap, audio_status == GW_OK && audio.produced > 0U &&
                 audio.produced <= GW_AUDIO_QUEUE_FRAMES && audio.lost > 0U,
        name);
  if (measure != 0) {
    (void)printf("LOSS direct status=%u reason=%u target=%llu actual=%llu field_status=%u sequence=%llu dropped=%llu audio_status=%u produced=%u lost=%llu first_index=%llu\n",
                 run_status, run.stop_reason,
                 (unsigned long long)target_tick,
                 (unsigned long long)run.actual_tick, field_status,
                 (unsigned long long)field.sequence,
                 (unsigned long long)field.dropped, audio_status,
                 audio.produced, (unsigned long long)audio.lost,
                 (unsigned long long)audio.first_index);
  }
  gw_destroy(machine);
  return tap->failures == 0U;
}

static int run_measurement(void) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32];
  char hex[65];
  lf_genewhip_capture captures[LF_GENEWHIP_ORACLE_FIELDS];
  for (uint32_t visible_port = 0U; visible_port < LF_GENEWHIP_VISIBLE_PORTS;
       ++visible_port) {
    if (!capture_native_sequence(rom, rom_digest, captures, visible_port, 0,
                                 1)) {
      (void)fputs("native measurement failed\n", stderr);
      return 1;
    }
    digest_to_hex(rom_digest, hex);
    (void)printf("PORT %u ROM %s\n", visible_port, hex);
    for (size_t index = 0U; index < (size_t)LF_GENEWHIP_ORACLE_FIELDS;
         ++index) {
      char video_hex[65];
      char pcm_hex[65];
      digest_to_hex(captures[index].video_sha256, video_hex);
      digest_to_hex(captures[index].pcm_sha256, pcm_hex);
      (void)printf("FIELD %zu width=%u audio_samples=%u nonblack=%u colors=%u pads=%02x,%02x,%02x,%02x video=%s pcm=%s\n",
                   index, captures[index].width,
                   captures[index].audio_samples,
                   captures[index].nonblack_pixels,
                   captures[index].unique_colors,
                   captures[index].pad_bytes[0], captures[index].pad_bytes[1],
                   captures[index].pad_bytes[2], captures[index].pad_bytes[3],
                   video_hex, pcm_hex);
    }
  }
  return 0;
}

static int run_h32_measurement(void) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32];
  char rom_hex[65];
  lf_genewhip_capture captures[LF_GENEWHIP_ORACLE_FIELDS];
  for (uint32_t visible_port = 0U; visible_port < LF_GENEWHIP_VISIBLE_PORTS;
       ++visible_port) {
    if (!capture_native_sequence(rom, rom_digest, captures, visible_port, 1,
                                 1)) {
      (void)fputs("native H32 measurement failed\n", stderr);
      return 1;
    }
    digest_to_hex(rom_digest, rom_hex);
    (void)printf("H32 PORT %u ROM %s\n", visible_port, rom_hex);
    for (size_t index = 0U; index < (size_t)LF_GENEWHIP_ORACLE_FIELDS;
         ++index) {
      char active_hex[65];
      digest_to_hex(captures[index].active_sha256, active_hex);
      (void)printf("H32 FIELD %zu width=%u nonblack=%u colors=%u active=%s edges=%02x%02x%02x,%02x%02x%02x,%02x%02x%02x,%02x%02x%02x\n",
                   index, captures[index].width,
                   captures[index].nonblack_pixels,
                   captures[index].unique_colors, active_hex,
                   captures[index].horizontal_edge_rgb[0],
                   captures[index].horizontal_edge_rgb[1],
                   captures[index].horizontal_edge_rgb[2],
                   captures[index].horizontal_edge_rgb[3],
                   captures[index].horizontal_edge_rgb[4],
                   captures[index].horizontal_edge_rgb[5],
                   captures[index].horizontal_edge_rgb[6],
                   captures[index].horizontal_edge_rgb[7],
                   captures[index].horizontal_edge_rgb[8],
                   captures[index].horizontal_edge_rgb[9],
                   captures[index].horizontal_edge_rgb[10],
                   captures[index].horizontal_edge_rgb[11]);
    }
  }
  return 0;
}

static int run_h32_reference_tests(lf_genewhip_tap *tap) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32];
  lf_genewhip_capture captures[LF_GENEWHIP_ORACLE_FIELDS];
  char name[128];
  for (uint32_t visible_port = 0U;
       visible_port < LF_GENEWHIP_VISIBLE_PORTS; ++visible_port) {
    if (!capture_native_sequence(rom, rom_digest, captures, visible_port, 1,
                                 0)) {
      check(tap, 0, "direct H32 native sequence reaches complete fields");
      return 0;
    }
    (void)snprintf(name, sizeof(name),
                   "H32 port %u emitted fixture digest matches pin",
                   visible_port);
    check(tap, digest_matches(
                   rom_digest,
                   lf_genewhip_h32_oracle_rom_sha256[visible_port]),
          name);
    for (size_t offset = 0U; offset < (size_t)LF_GENEWHIP_H32_ORACLE_FIELDS;
         ++offset) {
      const size_t field = offset + 1U;
      (void)snprintf(name, sizeof(name),
                     "H32 port %u field %zu is native 256x224 sequence",
                     visible_port, field);
      check(tap, captures[field].width == 256U &&
                     captures[field].height == 224U &&
                     captures[field].sequence == (uint64_t)field,
            name);
      (void)snprintf(name, sizeof(name),
                     "H32 port %u field %zu contains nonuniform guest art",
                     visible_port, field);
      check(tap, captures[field].unique_colors >= 2U, name);
      (void)snprintf(name, sizeof(name),
                     "H32 port %u field %zu active RGB24 digest matches",
                     visible_port, field);
      check(tap, digest_matches(
                     captures[field].active_sha256,
                     lf_genewhip_h32_oracle_active_sha256[visible_port][offset]),
            name);
      (void)snprintf(name, sizeof(name),
                     "H32 port %u field %zu horizontal-edge samples match",
                     visible_port, field);
      check(tap, memcmp(captures[field].horizontal_edge_rgb,
                        lf_genewhip_h32_oracle_edge_rgb[visible_port],
                        sizeof(captures[field].horizontal_edge_rgb)) == 0,
            name);
    }
    (void)snprintf(name, sizeof(name),
                   "H32 port %u successive post-startup artwork is stable",
                   visible_port);
    check(tap, digest_matches(captures[1].active_sha256,
                              captures[2].active_sha256),
          name);
  }
  return tap->failures == 0U;
}

static int run_reference_tests(void) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32];
  lf_genewhip_capture captures[LF_GENEWHIP_ORACLE_FIELDS];
  lf_genewhip_tap tap = {0};
  const size_t total_tests =
      (size_t)LF_GENEWHIP_VISIBLE_PORTS *
      (1U + (size_t)LF_GENEWHIP_ORACLE_FIELDS * 5U + 5U) + 9U + 4U +
      (size_t)LF_GENEWHIP_VISIBLE_PORTS *
          (1U + (size_t)LF_GENEWHIP_H32_ORACLE_FIELDS * 4U + 1U);
  (void)printf("1..%zu\n", total_tests);
  tap.index = 0U;
  tap.failures = 0U;
  for (uint32_t visible_port = 0U; visible_port < LF_GENEWHIP_VISIBLE_PORTS;
       ++visible_port) {
    char name[112];
    if (!capture_native_sequence(rom, rom_digest, captures, visible_port, 0,
                                 0)) {
      (void)printf("not ok %zu - direct native port %u reaches all fields\n",
                   tap.index + 1U, visible_port);
      return 1;
    }
    (void)snprintf(name, sizeof(name),
                   "port %u generated ROM digest matches fixed pin",
                   visible_port);
    check(&tap,
          digest_matches(
              rom_digest,
              lf_genewhip_oracle_rom_sha256[visible_port]),
          name);
    for (size_t index = 0U; index < (size_t)LF_GENEWHIP_ORACLE_FIELDS;
         ++index) {
      (void)snprintf(name, sizeof(name), "port %u field %zu width matches",
                     visible_port, index);
      check(&tap,
            captures[index].width ==
                lf_genewhip_oracle_field_widths[visible_port][index],
            name);
      (void)snprintf(name, sizeof(name), "port %u field %zu PCM count matches",
                     visible_port, index);
      check(&tap,
            captures[index].audio_samples ==
                lf_genewhip_oracle_audio_samples[visible_port][index],
            name);
      (void)snprintf(name, sizeof(name), "port %u field %zu RGB24 digest matches",
                     visible_port, index);
      check(&tap,
            digest_matches(
                captures[index].video_sha256,
                lf_genewhip_oracle_video_sha256[visible_port][index]),
            name);
      (void)snprintf(name, sizeof(name),
                     "port %u field %zu canonical stereo PCM matches",
                     visible_port, index);
      check(&tap,
            digest_matches(
                captures[index].pcm_sha256,
                lf_genewhip_oracle_pcm_sha256[visible_port][index]),
            name);
      (void)snprintf(name, sizeof(name),
                     "port %u field %zu guest pad observations match",
                     visible_port, index);
      check(&tap,
            memcmp(captures[index].pad_bytes,
                   lf_genewhip_oracle_pad_bytes[visible_port][index], 4U) ==
                0,
            name);
    }
    (void)snprintf(name, sizeof(name),
                   "port %u startup has nonuniform centered H32 pixels",
                   visible_port);
    check(&tap, captures[0].unique_colors >= 2U, name);
    (void)snprintf(name, sizeof(name),
                   "port %u guest changes visible H40 color output",
                   visible_port);
    check(&tap,
          !digest_matches(captures[1].video_sha256,
                          captures[3].video_sha256) &&
              !digest_matches(captures[3].video_sha256,
                              captures[4].video_sha256),
          name);
    {
      uint8_t mutated_video[32];
      uint8_t mutated_pcm[32];
      uint8_t mutated_pads[4];
      const size_t mutation_field = 3U;
      memcpy(mutated_video,
             lf_genewhip_oracle_video_sha256[visible_port][mutation_field],
             sizeof(mutated_video));
      memcpy(mutated_pcm,
             lf_genewhip_oracle_pcm_sha256[visible_port][mutation_field],
             sizeof(mutated_pcm));
      memcpy(mutated_pads,
             lf_genewhip_oracle_pad_bytes[visible_port][mutation_field],
             sizeof(mutated_pads));
      mutated_video[0] ^= UINT8_C(0x01);
      mutated_pcm[0] ^= UINT8_C(0x01);
      mutated_pads[1] ^= UINT8_C(0x01);
      (void)snprintf(name, sizeof(name),
                     "port %u mutated frame expectation is rejected",
                     visible_port);
      check(&tap,
            !digest_matches(captures[mutation_field].video_sha256,
                            mutated_video),
            name);
      (void)snprintf(name, sizeof(name),
                     "port %u mutated PCM expectation is rejected",
                     visible_port);
      check(&tap,
            !digest_matches(captures[mutation_field].pcm_sha256,
                            mutated_pcm),
            name);
      (void)snprintf(name, sizeof(name),
                     "port %u mutated pad expectation is rejected",
                     visible_port);
      check(&tap,
            memcmp(captures[mutation_field].pad_bytes, mutated_pads,
                   sizeof(mutated_pads)) != 0,
            name);
    }
  }
  if (!run_h32_reference_tests(&tap)) {
    return 1;
  }
  if (!run_native_halt_probes(&tap, 0)) {
    return 1;
  }
  if (!run_native_loss_probe(&tap, 0)) {
    return 1;
  }
  (void)puts("# genewhip_reference_h32: ports=2 fields=2 width=256 active=pinned edges=pinned nonuniform=yes result=pass");
  return tap.failures == 0U && tap.index == total_tests ? 0 : 1;
}

int main(int argc, char **argv) {
  if (argc == 2 && strcmp(argv[1], "--h32-measure") == 0) {
    return run_h32_measurement();
  }
  if (argc == 2 && strcmp(argv[1], "--stop-measure") == 0) {
    return run_native_halt_probes(NULL, 1) ? 0 : 1;
  }
  if (argc == 2 && strcmp(argv[1], "--loss-measure") == 0) {
    return run_native_loss_probe(NULL, 1) ? 0 : 1;
  }
  if (argc == 2 && strcmp(argv[1], "--measure") == 0) {
    return run_measurement();
  }
  return run_reference_tests();
}
