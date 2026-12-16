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
  uint32_t audio_samples;
  uint32_t nonblack_pixels;
  uint32_t unique_colors;
  uint8_t pad_bytes[4];
  uint8_t video_sha256[32];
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
                                   uint32_t visible_port, int measure) {
  gw_config config = {0};
  gw_machine *machine = NULL;
  uint32_t scheduled_buttons = 0U;
  uint64_t current_tick = 0U;
  int succeeded = 0;
  const size_t rom_size = rom == NULL
                              ? 0U
                              : lf_build_genewhip_fixture(
                                    rom, LF_GENEWHIP_FIXTURE_ROM_BYTES,
                                    visible_port);
  if (rom == NULL || rom_digest == NULL || captures == NULL ||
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
      const uint32_t desired = k_input_scenarios[index] & port_mask;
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
        field.width != (index == 0U ? 256U : 320U) ||
        field.dropped != 0U ||
        !make_frame_digest(&field, pixels, captures[index].video_sha256)) {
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

static int run_measurement(void) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32];
  char hex[65];
  lf_genewhip_capture captures[LF_GENEWHIP_ORACLE_FIELDS];
  for (uint32_t visible_port = 0U; visible_port < LF_GENEWHIP_VISIBLE_PORTS;
       ++visible_port) {
    if (!capture_native_sequence(rom, rom_digest, captures, visible_port, 1)) {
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

static int run_reference_tests(void) {
  uint8_t rom[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32];
  lf_genewhip_capture captures[LF_GENEWHIP_ORACLE_FIELDS];
  lf_genewhip_tap tap = {0};
  const size_t total_tests =
      (size_t)LF_GENEWHIP_VISIBLE_PORTS *
      (1U + (size_t)LF_GENEWHIP_ORACLE_FIELDS * 5U + 5U);
  (void)printf("1..%zu\n", total_tests);
  tap.index = 0U;
  tap.failures = 0U;
  for (uint32_t visible_port = 0U; visible_port < LF_GENEWHIP_VISIBLE_PORTS;
       ++visible_port) {
    char name[112];
    if (!capture_native_sequence(rom, rom_digest, captures, visible_port, 0)) {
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
  return tap.failures == 0U && tap.index == total_tests ? 0 : 1;
}

int main(int argc, char **argv) {
  if (argc == 2 && strcmp(argv[1], "--measure") == 0) {
    return run_measurement();
  }
  return run_reference_tests();
}
