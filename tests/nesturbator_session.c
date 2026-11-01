#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <libfuturo/libfuturo.h>

#ifndef LIBFUTURO_NESTURBATOR_SOURCE_REVISION
#define LIBFUTURO_NESTURBATOR_SOURCE_REVISION "unverified"
#endif

#define NESTURBATOR_EXPECTED_SOURCE_REVISION \
  "2338608ab184f040620a30d17756f5e06a42d4e3"
#define FIXTURE_PRG_BANKS 1U
#define FIXTURE_CHR_BANKS 1U
#define FIXTURE_PRG_BYTES (16U * 1024U)
#define FIXTURE_CHR_BYTES (8U * 1024U)
#define FIXTURE_HEADER_BYTES 16U
#define FIXTURE_TOTAL_BYTES \
  (FIXTURE_HEADER_BYTES + FIXTURE_PRG_BYTES + FIXTURE_CHR_BYTES)
#define FIXTURE_PRG_OFFSET FIXTURE_HEADER_BYTES
#define FIXTURE_VECTOR_OFFSET (FIXTURE_PRG_BYTES - 6U)
#define VIDEO_WIDTH 256U
#define VIDEO_HEIGHT 240U
#define VIDEO_STRIDE_BYTES (VIDEO_WIDTH * 3U)
#define VIDEO_EXTENT_BYTES (VIDEO_STRIDE_BYTES * VIDEO_HEIGHT)
#define AUDIO_MAX_SAMPLES 799U
#define FIXTURE_MAX_WARMUP_FRAMES 120U

/* The original 6502 program clears the first nametable, disables APU output,
   then samples controller A at each vblank. A pressed A writes palette entry
   $06 to the universal background color; released A writes $2B. CHR tile zero
   is all zeroes, so every visible background pixel uses that universal color.
   NESTURBATOR's public palette accessor returns XRGB8888: entry $06 is
   0x00690A00 (RGB 69 0A 00), and entry $2B is 0x0041E5A1 (RGB 41 E5 A1).
   These literals were fixed from the exact pin's public palette table before
   running the generated cartridge; this test does not derive them from the
   adapter conversion or observed frame bytes. */
static const uint8_t k_pressed_rgb[3] = {0x69U, 0x0AU, 0x00U};
static const uint8_t k_released_rgb[3] = {0x41U, 0xE5U, 0xA1U};

/* Offsets are relative to $8000. The final JMP returns to the vblank wait at
   $803D. Each short branch is hand-calculated from its following instruction. */
static const uint8_t k_fixture_program[] = {
    0x78U,                   /* SEI */
    0xD8U,                   /* CLD */
    0xA2U, 0x40U,             /* LDX #$40 */
    0x8EU, 0x17U, 0x40U,      /* STX $4017: inhibit APU frame IRQ */
    0xA9U, 0x00U,             /* LDA #$00 */
    0x8DU, 0x15U, 0x40U,      /* STA $4015: disable every APU channel */
    0x8DU, 0x00U, 0x20U,      /* STA $2000: disable NMI */
    0x8DU, 0x01U, 0x20U,      /* STA $2001: disable rendering while setup runs */
    0xADU, 0x02U, 0x20U,      /* LDA $2002: reset PPU address toggle */
    0xA9U, 0x3FU,             /* LDA #$3F */
    0x8DU, 0x06U, 0x20U,      /* STA $2006: palette address high */
    0xA9U, 0x00U,             /* LDA #$00 */
    0x8DU, 0x06U, 0x20U,      /* STA $2006: universal backdrop address */
    0xA9U, 0x0FU,             /* LDA #$0F */
    0x8DU, 0x07U, 0x20U,      /* STA $2007: initial backdrop */
    0xA9U, 0x20U,             /* LDA #$20 */
    0x8DU, 0x06U, 0x20U,      /* STA $2006: nametable address high */
    0xA9U, 0x00U,             /* LDA #$00 */
    0x8DU, 0x06U, 0x20U,      /* STA $2006: nametable address low */
    0xA9U, 0x00U,             /* LDA #$00, tile zero */
    0xA0U, 0x04U,             /* LDY #$04, clear four pages */
    0xA2U, 0x00U,             /* LDX #$00 */
    0x8DU, 0x07U, 0x20U,      /* clear_page: STA $2007 */
    0xE8U,                   /* INX */
    0xD0U, 0xFAU,             /* BNE clear_page */
    0x88U,                   /* DEY */
    0xD0U, 0xF5U,             /* BNE clear_page_setup */
    0xADU, 0x02U, 0x20U,      /* vblank_wait: LDA $2002 */
    0x10U, 0xFBU,             /* BPL vblank_wait */
    0xA9U, 0x01U,             /* LDA #$01 */
    0x8DU, 0x16U, 0x40U,      /* STA $4016: strobe controller */
    0xA9U, 0x00U,             /* LDA #$00 */
    0x8DU, 0x16U, 0x40U,      /* STA $4016: latch controller */
    0xADU, 0x16U, 0x40U,      /* LDA $4016: serial A bit */
    0x29U, 0x01U,             /* AND #$01 */
    0xF0U, 0x04U,             /* BEQ color_released */
    0xA9U, 0x06U,             /* LDA #$06, pressed backdrop */
    0xD0U, 0x02U,             /* BNE color_selected */
    0xA9U, 0x2BU,             /* color_released: LDA #$2B */
    0x85U, 0x00U,             /* color_selected: STA $00 */
    0xA9U, 0x3FU,             /* LDA #$3F */
    0x8DU, 0x06U, 0x20U,      /* STA $2006: palette high */
    0xA9U, 0x00U,             /* LDA #$00 */
    0x8DU, 0x06U, 0x20U,      /* STA $2006: universal backdrop */
    0xA5U, 0x00U,             /* LDA $00 */
    0x8DU, 0x07U, 0x20U,      /* STA $2007: select the visible color */
    0xA9U, 0x08U,             /* LDA #$08: background rendering only */
    0x8DU, 0x01U, 0x20U,      /* STA $2001 */
    0x4CU, 0x3DU, 0x80U       /* JMP vblank_wait */
};

typedef struct allocation_tracker {
  size_t allocations;
  size_t frees;
  size_t live;
  size_t invalid_frees;
  void *live_allocations[2048];
} allocation_tracker;

static uint8_t k_fixture[FIXTURE_TOTAL_BYTES];
static uint8_t k_video[VIDEO_EXTENT_BYTES];
static uint8_t k_retained_video[VIDEO_EXTENT_BYTES];
static int16_t k_audio[AUDIO_MAX_SAMPLES];
static int16_t k_retained_audio[AUDIO_MAX_SAMPLES];

#define REQUIRE(condition, label)                                            \
  do {                                                                        \
    if (!(condition)) {                                                       \
      (void)fprintf(stderr, "nesturbator_session: %s failed\n", (label));   \
      exit_code = 1;                                                          \
      goto cleanup;                                                           \
    }                                                                         \
  } while (0)

static void *tracked_allocate(void *context, size_t bytes) {
  allocation_tracker *tracker = context;
  size_t slot = 0U;
  void *allocation = malloc(bytes);
  if (allocation == NULL) {
    return NULL;
  }
  for (slot = 0U; slot < sizeof(tracker->live_allocations) /
                              sizeof(tracker->live_allocations[0]);
       ++slot) {
    if (tracker->live_allocations[slot] == NULL) {
      tracker->live_allocations[slot] = allocation;
      tracker->allocations += 1U;
      tracker->live += 1U;
      return allocation;
    }
  }
  free(allocation);
  return NULL;
}

static void tracked_deallocate(void *context, void *allocation) {
  allocation_tracker *tracker = context;
  size_t slot = 0U;
  if (allocation == NULL) {
    return;
  }
  for (slot = 0U; slot < sizeof(tracker->live_allocations) /
                              sizeof(tracker->live_allocations[0]);
       ++slot) {
    if (tracker->live_allocations[slot] == allocation) {
      tracker->live_allocations[slot] = NULL;
      tracker->frees += 1U;
      tracker->live -= 1U;
      free(allocation);
      return;
    }
  }
  tracker->invalid_frees += 1U;
}

static size_t build_fixture(uint8_t *destination, size_t capacity) {
  static const uint16_t reset_vector = UINT16_C(0x8000);
  const size_t total_bytes = (size_t)FIXTURE_TOTAL_BYTES;
  size_t vector_offset = 0U;

  if (destination == NULL || capacity < total_bytes) {
    return 0U;
  }
  memset(destination, 0, total_bytes);
  destination[0] = (uint8_t)'N';
  destination[1] = (uint8_t)'E';
  destination[2] = (uint8_t)'S';
  destination[3] = 0x1AU;
  destination[4] = (uint8_t)FIXTURE_PRG_BANKS;
  destination[5] = (uint8_t)FIXTURE_CHR_BANKS;
  memcpy(destination + FIXTURE_PRG_OFFSET, k_fixture_program,
         sizeof(k_fixture_program));
  for (vector_offset = 0U; vector_offset < 6U; vector_offset += 2U) {
    const size_t offset = (size_t)FIXTURE_PRG_OFFSET +
                          (size_t)FIXTURE_VECTOR_OFFSET + vector_offset;
    destination[offset] = (uint8_t)(reset_vector & UINT16_C(0x00FF));
    destination[offset + 1U] =
        (uint8_t)((reset_vector >> 8U) & UINT16_C(0x00FF));
  }
  return total_bytes;
}

static int frame_is_literal_rgb(const uint8_t *video,
                                const uint8_t expected_rgb[3]) {
  size_t y = 0U;
  size_t x = 0U;
  for (y = 0U; y < VIDEO_HEIGHT; ++y) {
    const size_t row_offset = y * VIDEO_STRIDE_BYTES;
    for (x = 0U; x < VIDEO_WIDTH; ++x) {
      const size_t pixel_offset = row_offset + x * 3U;
      if (video[pixel_offset] != expected_rgb[0] ||
          video[pixel_offset + 1U] != expected_rgb[1] ||
          video[pixel_offset + 2U] != expected_rgb[2]) {
        return 0;
      }
    }
  }
  return 1;
}

static int run_color_case(lf_instance *instance, uint32_t buttons,
                          const uint8_t expected_rgb[3], uint64_t *frames,
                          uint64_t *last_ticks, size_t *last_audio_count) {
  lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  size_t attempt = 0U;

  if (lf_set_input(instance, &input) != LF_OK) {
    (void)fprintf(stderr, "nesturbator_session: set input failed\n");
    return 0;
  }
  for (attempt = 0U; attempt < FIXTURE_MAX_WARMUP_FRAMES; ++attempt) {
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = k_video,
        .video_capacity_bytes = sizeof(k_video),
        .video_stride_bytes = VIDEO_STRIDE_BYTES,
        .audio_data = k_audio,
        .audio_capacity_samples = AUDIO_MAX_SAMPLES,
    };
    lf_run_result result = {.struct_size = sizeof(result)};
    lf_status status = LF_INVALID_ARGUMENT;
    size_t sample = 0U;
    memset(k_video, 0xA5, sizeof(k_video));
    for (sample = 0U; sample < AUDIO_MAX_SAMPLES; ++sample) {
      k_audio[sample] = INT16_C(1234);
    }

    status = lf_advance(instance, &request, &result);
    if (status != LF_OK || result.requested_units != 1U ||
        result.actual_units != 1U || result.overshoot_units != 0U ||
        result.sampled_buttons != buttons ||
        result.cumulative_units != *frames + 1U ||
        result.stop_reason != LF_STOP_BUDGET_REACHED ||
        result.video_valid != 1U || result.audio_valid != 1U ||
        result.time_unit != LF_TIME_FRAME || result.core_ticks_valid != 1U ||
        result.core_tick_time_unit != LF_TIME_NES_HALF_MASTER_TICK ||
        result.cumulative_core_ticks <= *last_ticks ||
        result.video_format != LF_VIDEO_RGB24 ||
        result.video_width != VIDEO_WIDTH || result.video_height != VIDEO_HEIGHT ||
        result.video_stride_bytes != VIDEO_STRIDE_BYTES ||
        result.video_extent_bytes != VIDEO_EXTENT_BYTES ||
        result.audio_encoding != LF_AUDIO_S16_NATIVE ||
        result.audio_layout != LF_AUDIO_INTERLEAVED ||
        result.audio_rate_numerator != 48000U ||
        result.audio_rate_denominator != 1U || result.audio_channels != 1U ||
        (result.audio_produced_samples != 798U &&
         result.audio_produced_samples != 799U)) {
      (void)fprintf(stderr,
                    "nesturbator_session: frame metadata failed at attempt %zu "
                    "status=%d actual=%u cumulative=%" PRIu64 " ticks=%" PRIu64 "\n",
                    attempt, (int)status, result.actual_units,
                    result.cumulative_units, result.cumulative_core_ticks);
      return 0;
    }
    for (sample = 0U; sample < result.audio_produced_samples; ++sample) {
      if (k_audio[sample] != 0) {
        (void)fprintf(stderr,
                      "nesturbator_session: disabled APU PCM sample %zu was %d\n",
                      sample, (int)k_audio[sample]);
        return 0;
      }
    }
    for (sample = result.audio_produced_samples;
         sample < AUDIO_MAX_SAMPLES; ++sample) {
      if (k_audio[sample] != INT16_C(1234)) {
        (void)fprintf(stderr,
                      "nesturbator_session: audio tail changed at sample %zu\n",
                      sample);
        return 0;
      }
    }
    *frames = result.cumulative_units;
    *last_ticks = result.cumulative_core_ticks;
    *last_audio_count = result.audio_produced_samples;
    if (frame_is_literal_rgb(k_video, expected_rgb)) {
      return 1;
    }
  }

  (void)fprintf(stderr,
                "nesturbator_session: literal RGB %02X %02X %02X did not appear "
                "within %u completed frames\n",
                (unsigned int)expected_rgb[0], (unsigned int)expected_rgb[1],
                (unsigned int)expected_rgb[2], FIXTURE_MAX_WARMUP_FRAMES);
  return 0;
}

static int check_capability(lf_capability capability, lf_status expected_status,
                            uint32_t expected_supported) {
  uint32_t supported = UINT32_MAX;
  const lf_status status =
      lf_get_capability("nesturbator-ntsc-v1", capability, &supported);
  if (status != expected_status || supported != expected_supported) {
    (void)fprintf(stderr,
                  "nesturbator_session: capability %d expected status=%d "
                  "supported=%u, got status=%d supported=%u\n",
                  (int)capability, (int)expected_status, expected_supported,
                  (int)status, supported);
    return 0;
  }
  return 1;
}

int main(void) {
  allocation_tracker tracker = {0};
  lf_create_options options = {
      .struct_size = sizeof(options),
      .allocate = tracked_allocate,
      .deallocate = tracked_deallocate,
      .allocator_context = &tracker,
  };
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_instance *synthetic_instance = NULL;
  lf_load_request load_request = {0};
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_run_request pre_load_request = {
      .struct_size = sizeof(pre_load_request),
      .work_units = 0U,
  };
  lf_run_result pre_load_result = {.struct_size = sizeof(pre_load_result)};
  uint64_t completed_frames = 0U;
  uint64_t last_ticks = 0U;
  size_t last_audio_count = 0U;
  size_t retained_audio_count = 0U;
  size_t fixture_bytes = 0U;
  uint32_t supported = UINT32_MAX;
  int exit_code = 0;

  REQUIRE(strcmp(LIBFUTURO_NESTURBATOR_SOURCE_REVISION,
                 NESTURBATOR_EXPECTED_SOURCE_REVISION) == 0,
          "exact pinned source revision");
  REQUIRE(lf_get_profile("nesturbator-ntsc-v1", &profile) == LF_OK,
          "real profile query");
  REQUIRE(profile.struct_size == sizeof(profile) &&
              strcmp(profile.profile_id, "nesturbator-ntsc-v1") == 0 &&
              strcmp(profile.core_id, "nesturbator") == 0 &&
              strcmp(profile.build_id, "nesturbator-" NESTURBATOR_EXPECTED_SOURCE_REVISION) == 0 &&
              profile.api_revision == 1U && profile.behavior_revision == 9U,
          "real profile identity and exact core revisions");
  REQUIRE(profile.input_mask == UINT32_C(0x0000FFFF) &&
              profile.max_work_units == 1U &&
              profile.max_guest_units == UINT32_MAX &&
              profile.time_unit == LF_TIME_FRAME &&
              profile.input_sampling == LF_INPUT_AT_ADVANCE_START,
          "real input and frame limits");
  REQUIRE(profile.video_format == LF_VIDEO_RGB24 &&
              profile.video_width == VIDEO_WIDTH &&
              profile.video_height == VIDEO_HEIGHT &&
              profile.video_bytes_per_pixel == 3U &&
              profile.min_video_stride_bytes == VIDEO_STRIDE_BYTES,
          "real RGB24 video profile");
  REQUIRE(profile.audio_encoding == LF_AUDIO_S16_NATIVE &&
              profile.audio_layout == LF_AUDIO_INTERLEAVED &&
              profile.audio_rate_numerator == 48000U &&
              profile.audio_rate_denominator == 1U &&
              profile.audio_channels == 1U &&
              profile.max_audio_samples_per_call == AUDIO_MAX_SAMPLES,
          "real audio profile");
  REQUIRE(profile.max_content_bytes == 64U * 1024U * 1024U &&
              profile.effective_configuration_id != NULL &&
              strcmp(profile.effective_configuration_id,
                     "nesturbator-default") == 0 &&
              profile.media_extent_bytes == 0U,
          "real content configuration and unsupported media boundary");
  REQUIRE(lf_get_capability("nesturbator-ntsc-v1", LF_CAP_LOGICAL_INPUT,
                            &supported) == LF_OK && supported == 1U,
          "logical input capability");
  REQUIRE(lf_get_capability("nesturbator-ntsc-v1", LF_CAP_IN_MEMORY_MEDIA_COPY,
                            &supported) == LF_UNSUPPORTED && supported == 0U,
          "real media copy remains unsupported");
  REQUIRE(check_capability(LF_CAP_SNAPSHOT, LF_UNSUPPORTED, 0U) &&
              check_capability(LF_CAP_HARDWARE_VIDEO, LF_UNSUPPORTED, 0U) &&
              check_capability(LF_CAP_CONCURRENT_USE, LF_UNSUPPORTED, 0U),
          "snapshot, hardware video, and concurrency remain unsupported");
  REQUIRE(lf_create("synthetic-v1", &options, &synthetic_instance) == LF_OK &&
              synthetic_instance != NULL,
          "synthetic instance remains available");
  REQUIRE(lf_load(synthetic_instance, NULL, &load_result) == LF_UNSUPPORTED &&
              load_result.loaded == 0U,
          "synthetic profile rejects cartridge loading as unsupported");
  REQUIRE(lf_destroy(&synthetic_instance) == LF_OK &&
              synthetic_instance == NULL,
          "synthetic instance destruction after unsupported load");

  REQUIRE(lf_create("nesturbator-ntsc-v1", &options, &instance) == LF_OK &&
              instance != NULL,
          "real instance creation with caller allocator");
  REQUIRE(lf_advance(instance, &pre_load_request, &pre_load_result) ==
              LF_INVALID_ARGUMENT &&
              pre_load_result.actual_units == 0U &&
              pre_load_result.video_valid == 0U &&
              pre_load_result.audio_valid == 0U,
          "advance before successful load is rejected");

  fixture_bytes = build_fixture(k_fixture, sizeof(k_fixture));
  REQUIRE(fixture_bytes == FIXTURE_TOTAL_BYTES,
          "owned generated NROM fixture");
  load_request = (lf_load_request){
      .struct_size = sizeof(load_request),
      .content_data = k_fixture,
      .content_size_bytes = fixture_bytes,
      .configuration_id = NULL,
  };
  REQUIRE(lf_load(instance, &load_request, &load_result) == LF_OK &&
              load_result.struct_size == sizeof(load_result) &&
              load_result.loaded == 1U &&
              load_result.content_size_bytes == fixture_bytes &&
              load_result.effective_configuration_id != NULL &&
              strcmp(load_result.effective_configuration_id,
                     "nesturbator-default") == 0,
          "generated NROM load and effective configuration");
  memset(k_fixture, 0xA5, sizeof(k_fixture));

  {
    uint8_t media_byte = 0xA5U;
    lf_media_info media_info = {.struct_size = sizeof(media_info)};
    REQUIRE(lf_copy_media(instance, &media_byte, sizeof(media_byte),
                          &media_info) == LF_UNSUPPORTED &&
                media_byte == 0xA5U && media_info.identity == NULL,
            "real media copy remains unsupported without output mutation");
  }

  {
    lf_load_request refused_request = {
        .struct_size = sizeof(refused_request),
        .content_data = NULL,
        .content_size_bytes = fixture_bytes,
        .configuration_id = NULL,
    };
    lf_load_result refused_result = {.struct_size = sizeof(refused_result)};
    REQUIRE(lf_load(instance, &refused_request, &refused_result) ==
                LF_INVALID_ARGUMENT &&
                refused_result.loaded == 1U &&
                refused_result.content_size_bytes == fixture_bytes &&
                refused_result.effective_configuration_id != NULL &&
                strcmp(refused_result.effective_configuration_id,
                       "nesturbator-default") == 0,
            "valid refusal result preserves active load metadata");
  }

  REQUIRE(run_color_case(instance, 1U, k_pressed_rgb, &completed_frames,
                        &last_ticks, &last_audio_count),
          "controller A selects literal pressed color");
  memcpy(k_retained_video, k_video, sizeof(k_retained_video));
  memcpy(k_retained_audio, k_audio, sizeof(k_retained_audio));
  retained_audio_count = last_audio_count;
  REQUIRE(run_color_case(instance, 0U, k_released_rgb, &completed_frames,
                        &last_ticks, &last_audio_count),
          "released controller selects literal released color");
  REQUIRE(last_audio_count == 798U || last_audio_count == 799U,
          "final frame reports exact bounded sample count");

  REQUIRE(lf_destroy(&instance) == LF_OK && instance == NULL,
          "real instance destruction clears owner");
  REQUIRE(tracker.invalid_frees == 0U && tracker.live == 0U &&
              tracker.allocations == tracker.frees,
          "caller allocator reclaims core, scratch, and owner allocations");
  REQUIRE(frame_is_literal_rgb(k_retained_video, k_pressed_rgb),
          "host-owned video copy survives destruction");
  REQUIRE(retained_audio_count > 0U && k_retained_audio[0] == 0 &&
              k_retained_audio[retained_audio_count - 1U] == 0,
          "host-owned audio copy survives destruction");
  (void)printf(
      "nesturbator_session: source=%s profile=nesturbator-ntsc-v1 "
      "fixture=generated-nrom load,input,frame,av,close result=pass "
      "frames=%" PRIu64 " ticks=%" PRIu64 " audio_samples=%zu\n",
      LIBFUTURO_NESTURBATOR_SOURCE_REVISION, completed_frames, last_ticks,
      last_audio_count);
  return 0;

cleanup:
  (void)lf_destroy(&instance);
  return exit_code;
}
