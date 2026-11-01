#include <inttypes.h>
#include <stdio.h>
#include <string.h>

#include <libfuturo/libfuturo.h>

#define NESTURBATOR_REVISION "2338608ab184f040620a30d17756f5e06a42d4e3"
#define FIXTURE_HEADER_BYTES 16U
#define FIXTURE_PRG_BYTES (16U * 1024U)
#define FIXTURE_CHR_BYTES (8U * 1024U)
#define FIXTURE_TOTAL_BYTES \
  (FIXTURE_HEADER_BYTES + FIXTURE_PRG_BYTES + FIXTURE_CHR_BYTES)
#define FIXTURE_VECTOR_OFFSET (FIXTURE_PRG_BYTES - 6U)
#define VIDEO_WIDTH 256U
#define VIDEO_HEIGHT 240U
#define VIDEO_ROW_PADDING_BYTES 5U
#define VIDEO_STRIDE_BYTES (VIDEO_WIDTH * 3U + VIDEO_ROW_PADDING_BYTES)
#define VIDEO_EXTENT_BYTES \
  (VIDEO_STRIDE_BYTES * (VIDEO_HEIGHT - 1U) + VIDEO_WIDTH * 3U)
#define AUDIO_MAX_SAMPLES 799U
#define FIXTURE_MAX_WARMUP_FRAMES 120U

static const uint8_t k_program[] = {
    0x78U, 0xD8U, 0xA2U, 0x40U, 0x8EU, 0x17U, 0x40U, 0xA9U, 0x00U,
    0x8DU, 0x15U, 0x40U, 0x8DU, 0x00U, 0x20U, 0x8DU, 0x01U, 0x20U,
    0xADU, 0x02U, 0x20U, 0xA9U, 0x3FU, 0x8DU, 0x06U, 0x20U, 0xA9U,
    0x00U, 0x8DU, 0x06U, 0x20U, 0xA9U, 0x0FU, 0x8DU, 0x07U, 0x20U,
    0xA9U, 0x20U, 0x8DU, 0x06U, 0x20U, 0xA9U, 0x00U, 0x8DU, 0x06U,
    0x20U, 0xA9U, 0x00U, 0xA0U, 0x04U, 0xA2U, 0x00U, 0x8DU, 0x07U,
    0x20U, 0xE8U, 0xD0U, 0xFAU, 0x88U, 0xD0U, 0xF5U, 0xADU, 0x02U,
    0x20U, 0x10U, 0xFBU, 0xA9U, 0x01U, 0x8DU, 0x16U, 0x40U, 0xA9U,
    0x00U, 0x8DU, 0x16U, 0x40U, 0xADU, 0x16U, 0x40U, 0x29U, 0x01U,
    0xD0U, 0x0BU, 0xADU, 0x17U, 0x40U, 0x29U, 0x01U, 0xF0U, 0x08U,
    0xA9U, 0x2BU, 0xD0U, 0x06U, 0xA9U, 0x06U, 0xD0U, 0x02U, 0xA9U,
    0x16U, 0x85U, 0x00U, 0xA9U, 0x3FU, 0x8DU, 0x06U, 0x20U, 0xA9U,
    0x00U, 0x8DU, 0x06U, 0x20U, 0xA5U, 0x00U, 0x8DU, 0x07U, 0x20U,
    0xA9U, 0x08U, 0x8DU, 0x01U, 0x20U, 0x4CU, 0x3DU, 0x80U};

static int fail(const char *message) {
  (void)fprintf(stderr, "nesturbator_installed_consumer: %s failed\n",
                message);
  return 1;
}

static size_t build_fixture(uint8_t *destination, size_t capacity) {
  const uint16_t reset_vector = UINT16_C(0x8000);
  const size_t fixture_bytes = (size_t)FIXTURE_TOTAL_BYTES;
  size_t offset = 0U;
  if (destination == NULL || capacity < fixture_bytes) {
    return 0U;
  }
  memset(destination, 0, fixture_bytes);
  destination[0] = (uint8_t)'N';
  destination[1] = (uint8_t)'E';
  destination[2] = (uint8_t)'S';
  destination[3] = 0x1AU;
  destination[4] = 1U;
  destination[5] = 1U;
  memcpy(destination + FIXTURE_HEADER_BYTES, k_program, sizeof(k_program));
  for (offset = 0U; offset < 6U; offset += 2U) {
    const size_t vector = FIXTURE_HEADER_BYTES + FIXTURE_VECTOR_OFFSET + offset;
    destination[vector] = (uint8_t)(reset_vector & UINT16_C(0x00FF));
    destination[vector + 1U] =
        (uint8_t)((reset_vector >> 8U) & UINT16_C(0x00FF));
  }
  return fixture_bytes;
}

static int frame_matches_literal(const uint8_t *video) {
  const uint8_t expected[3] = {0x69U, 0x0AU, 0x00U};
  size_t y = 0U;
  size_t x = 0U;
  for (y = 0U; y < VIDEO_HEIGHT; ++y) {
    const size_t row = y * VIDEO_STRIDE_BYTES;
    for (x = 0U; x < VIDEO_WIDTH; ++x) {
      const size_t pixel = row + x * 3U;
      if (video[pixel] != expected[0] || video[pixel + 1U] != expected[1] ||
          video[pixel + 2U] != expected[2]) {
        return 0;
      }
    }
  }
  return 1;
}

static int video_padding_is_untouched(const uint8_t *video) {
  size_t y = 0U;
  size_t padding = 0U;
  for (y = 0U; y + 1U < VIDEO_HEIGHT; ++y) {
    const size_t row = y * VIDEO_STRIDE_BYTES;
    for (padding = 0U; padding < VIDEO_ROW_PADDING_BYTES; ++padding) {
      if (video[row + VIDEO_WIDTH * 3U + padding] != 0xA5U) {
        return 0;
      }
    }
  }
  return 1;
}

int main(void) {
  uint8_t fixture[FIXTURE_TOTAL_BYTES];
  uint8_t video[VIDEO_EXTENT_BYTES];
  int16_t audio[AUDIO_MAX_SAMPLES];
  lf_instance *instance = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_input input = {.struct_size = sizeof(input), .buttons = 1U};
  uint64_t previous_ticks = 0U;
  uint32_t frame = 0U;
  size_t fixture_bytes = 0U;
  int matched = 0;
  int result = 1;

  if (strcmp(LIBFUTURO_NESTURBATOR_SOURCE_REVISION,
             NESTURBATOR_REVISION) != 0) {
    return fail("exact pinned Nesturbator revision");
  }
  fixture_bytes = build_fixture(fixture, sizeof(fixture));
  if (fixture_bytes != sizeof(fixture) ||
      lf_create("nesturbator-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    return fail("generated fixture and real-core creation");
  }
  if (lf_load(instance,
              &(lf_load_request){.struct_size = sizeof(lf_load_request),
                                 .content_data = fixture,
                                 .content_size_bytes = fixture_bytes},
              &load_result) != LF_OK ||
      load_result.loaded != 1U ||
      load_result.content_size_bytes != fixture_bytes ||
      lf_set_input(instance, &input) != LF_OK) {
    (void)fprintf(stderr, "nesturbator_installed_consumer: load/input failed\n");
    goto cleanup;
  }

  for (frame = 0U; frame < FIXTURE_MAX_WARMUP_FRAMES; ++frame) {
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = video,
        .video_capacity_bytes = sizeof(video),
        .video_stride_bytes = VIDEO_STRIDE_BYTES,
        .audio_data = audio,
        .audio_capacity_samples = AUDIO_MAX_SAMPLES,
    };
    lf_run_result run = {.struct_size = sizeof(run)};
    size_t sample = 0U;
    memset(video, 0xA5, sizeof(video));
    for (sample = 0U; sample < AUDIO_MAX_SAMPLES; ++sample) {
      audio[sample] = INT16_C(1234);
    }
    if (lf_advance(instance, &request, &run) != LF_OK ||
        run.requested_units != 1U || run.actual_units != 1U ||
        run.cumulative_units != (uint64_t)frame + 1U ||
        run.sampled_buttons != input.buttons || run.video_valid != 1U ||
        run.audio_valid != 1U || run.video_format != LF_VIDEO_RGB24 ||
        run.video_width != VIDEO_WIDTH || run.video_height != VIDEO_HEIGHT ||
        run.video_stride_bytes != VIDEO_STRIDE_BYTES ||
        run.video_extent_bytes != VIDEO_EXTENT_BYTES ||
        run.audio_encoding != LF_AUDIO_S16_NATIVE ||
        run.audio_layout != LF_AUDIO_INTERLEAVED ||
        run.audio_channels != 1U ||
        (run.audio_produced_samples != 798U &&
         run.audio_produced_samples != 799U) ||
        run.core_ticks_valid != 1U ||
        run.core_tick_time_unit != LF_TIME_NES_HALF_MASTER_TICK ||
        run.cumulative_core_ticks <= previous_ticks ||
        !video_padding_is_untouched(video)) {
      (void)fprintf(stderr,
                    "nesturbator_installed_consumer: frame %" PRIu32
                    " metadata/audio/video failed\n",
                    frame);
      goto cleanup;
    }
    for (sample = 0U; sample < run.audio_produced_samples; ++sample) {
      if (audio[sample] != 0) {
        (void)fprintf(stderr,
                      "nesturbator_installed_consumer: audio sample %zu was nonzero\n",
                      sample);
        goto cleanup;
      }
    }
    for (sample = run.audio_produced_samples; sample < AUDIO_MAX_SAMPLES;
         ++sample) {
      if (audio[sample] != INT16_C(1234)) {
        (void)fprintf(stderr,
                      "nesturbator_installed_consumer: audio tail changed\n");
        goto cleanup;
      }
    }
    previous_ticks = run.cumulative_core_ticks;
    if (frame_matches_literal(video)) {
      matched = 1;
      break;
    }
  }
  if (!matched) {
    (void)fprintf(stderr,
                  "nesturbator_installed_consumer: literal pressed frame absent\n");
    goto cleanup;
  }
  result = 0;

cleanup:
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail("instance destruction");
  }
  if (result == 0) {
    (void)printf("nesturbator_installed_consumer: source=%s "
                 "profile=nesturbator-ntsc-v1 fixture=generated-nrom "
                 "load,input,frame,av,close result=pass frames=%" PRIu32 "\n",
                 NESTURBATOR_REVISION, frame + 1U);
  }
  return result;
}
