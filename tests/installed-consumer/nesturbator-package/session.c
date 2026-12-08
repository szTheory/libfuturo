#include <CommonCrypto/CommonDigest.h>

#include <inttypes.h>
#include <errno.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include <libfuturo/libfuturo.h>

enum {
  k_header_bytes = 16,
  k_prg_bytes = 16 * 1024,
  k_chr_bytes = 8 * 1024,
  k_fixture_bytes = k_header_bytes + k_prg_bytes + k_chr_bytes,
  k_vector_offset = k_prg_bytes - 6,
  k_width = 256,
  k_height = 240,
  k_row_padding = 5,
  k_stride = k_width * 3 + k_row_padding,
  k_video_extent = (k_height - 1) * k_stride + k_width * 3,
  k_audio_capacity = 799,
  k_max_frames = 120,
  k_max_replay_steps = 16,
};

static const char k_profile_id[] = "nesturbator-ntsc-v1";
static const char k_core_build_id[] =
    "nesturbator-939bfbed1c72586fa101959794b60039f31754e8";
static const uint8_t k_neutral_rgb[3] = {0xBAU, 0x31U, 0x00U};
static const uint8_t k_pressed_rgb[3] = {0x69U, 0x0AU, 0x00U};

/* Project-authored 6502 code from the existing generated NROM conformance
   fixture. It selects the PPU color from the sampled controller input. */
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

static uint8_t k_fixture[k_fixture_bytes];
static uint8_t k_video[k_video_extent];
static int16_t k_audio[k_audio_capacity];

typedef struct {
  uint32_t through_advance;
  uint32_t buttons;
  uint8_t rgb[3];
  uint32_t pcm_capacity;
  uint32_t pcm_first;
  uint32_t pcm_second;
} replay_step;

typedef struct {
  char run_id[128];
  char scenario_sha256[65];
  char fixture_sha256[65];
  uint32_t step_count;
  replay_step steps[k_max_replay_steps];
} replay_arguments;

typedef struct {
  uint32_t advance;
  uint32_t buttons;
  uint8_t rgb[3];
  uint32_t pcm_count;
} replay_observation;

static int fail(const char *reason) {
  (void)fprintf(stderr, "nesturbator_package_consumer: stage=%s result=fail\n",
                reason);
  return 1;
}

static int parse_decimal(const char *token, uint64_t maximum,
                         uint64_t *value_out) {
  uint64_t value = 0U;
  const unsigned char *cursor = (const unsigned char *)token;
  if (token == NULL || token[0] == '\0' || value_out == NULL ||
      (token[0] == '0' && token[1] != '\0')) {
    return 0;
  }
  for (; *cursor != 0U; ++cursor) {
    uint64_t digit = 0U;
    if (*cursor < (unsigned char)'0' || *cursor > (unsigned char)'9') {
      return 0;
    }
    digit = (uint64_t)(*cursor - (unsigned char)'0');
    if (digit > maximum || value > (maximum - digit) / UINT64_C(10)) {
      return 0;
    }
    value = value * UINT64_C(10) + digit;
  }
  *value_out = value;
  return 1;
}

static int is_lower_hex(const char *value, size_t length) {
  size_t index = 0U;
  if (value == NULL || strlen(value) != length) {
    return 0;
  }
  for (index = 0U; index < length; ++index) {
    if (!((value[index] >= '0' && value[index] <= '9') ||
          (value[index] >= 'a' && value[index] <= 'f'))) {
      return 0;
    }
  }
  return 1;
}

static int parse_replay_arguments(int argc, char *argv[],
                                  replay_arguments *arguments) {
  uint64_t count = 0U;
  uint64_t number = 0U;
  size_t index = 0U;
  int argument_index = 10;
  if (arguments == NULL || argc < 18 || argv == NULL ||
      strcmp(argv[1], "--replay") != 0 || argv[2] == NULL ||
      strncmp(argv[2], "consumer:", 9U) != 0 ||
      strlen(argv[2]) != 41U || !is_lower_hex(argv[2] + 9U, 32U) ||
      !is_lower_hex(argv[3], 64U) ||
      strcmp(argv[4], k_profile_id) != 0 ||
      strcmp(argv[5], k_core_build_id) != 0 ||
      strcmp(argv[6], "generated-project-nrom") != 0 ||
      !parse_decimal(argv[7], (uint64_t)k_fixture_bytes, &number) ||
      number != (uint64_t)k_fixture_bytes ||
      !is_lower_hex(argv[8], 64U) ||
      !parse_decimal(argv[9], (uint64_t)k_max_replay_steps, &count) ||
      count == 0U || (uint64_t)argc != UINT64_C(10) + count * UINT64_C(8)) {
    return 0;
  }
  (void)memset(arguments, 0, sizeof(*arguments));
  (void)memcpy(arguments->run_id, argv[2], strlen(argv[2]) + 1U);
  (void)memcpy(arguments->scenario_sha256, argv[3], 65U);
  (void)memcpy(arguments->fixture_sha256, argv[8], 65U);
  arguments->step_count = (uint32_t)count;
  for (index = 0U; index < (size_t)count; ++index) {
    replay_step *step = &arguments->steps[index];
    uint64_t previous_advance = index == 0U ? 0U :
        (uint64_t)arguments->steps[index - 1U].through_advance;
    size_t color = 0U;
    if (!parse_decimal(argv[argument_index++], (uint64_t)k_max_frames,
                       &number) || number <= previous_advance || number == 0U) {
      return 0;
    }
    step->through_advance = (uint32_t)number;
    if (!parse_decimal(argv[argument_index++], UINT32_C(1), &number)) {
      return 0;
    }
    step->buttons = (uint32_t)number;
    for (color = 0U; color < 3U; ++color) {
      if (!parse_decimal(argv[argument_index++], UINT8_MAX, &number)) {
        return 0;
      }
      step->rgb[color] = (uint8_t)number;
    }
    if (!parse_decimal(argv[argument_index++], (uint64_t)k_audio_capacity,
                       &number) || number != (uint64_t)k_audio_capacity) {
      return 0;
    }
    step->pcm_capacity = (uint32_t)number;
    if (!parse_decimal(argv[argument_index++], UINT32_C(799), &number) ||
        (number != UINT64_C(798) && number != UINT64_C(799))) {
      return 0;
    }
    step->pcm_first = (uint32_t)number;
    if (!parse_decimal(argv[argument_index++], UINT32_C(799), &number) ||
        (number != UINT64_C(798) && number != UINT64_C(799)) ||
        step->pcm_first == (uint32_t)number) {
      return 0;
    }
    step->pcm_second = (uint32_t)number;
    if (!((step->pcm_first == 798U && step->pcm_second == 799U) ||
          (step->pcm_first == 799U && step->pcm_second == 798U))) {
      return 0;
    }
  }
  return argument_index == argc;
}

static size_t build_fixture(uint8_t *out, size_t capacity) {
  const uint16_t reset_vector = UINT16_C(0x8000);
  size_t offset = 0U;
  if (out == NULL || capacity < (size_t)k_fixture_bytes) {
    return 0U;
  }
  memset(out, 0, (size_t)k_fixture_bytes);
  out[0] = (uint8_t)'N';
  out[1] = (uint8_t)'E';
  out[2] = (uint8_t)'S';
  out[3] = 0x1AU;
  out[4] = 1U;
  out[5] = 1U;
  memcpy(out + (size_t)k_header_bytes, k_program, sizeof(k_program));
  for (offset = 0U; offset < 6U; offset += 2U) {
    const size_t vector = (size_t)k_header_bytes + (size_t)k_vector_offset + offset;
    out[vector] = (uint8_t)(reset_vector & UINT16_C(0x00FF));
    out[vector + 1U] = (uint8_t)(reset_vector >> 8U);
  }
  return (size_t)k_fixture_bytes;
}

static int profile_matches(const lf_profile *p) {
  return p != NULL && p->struct_size == sizeof(*p) &&
      p->profile_id != NULL && strcmp(p->profile_id, k_profile_id) == 0 &&
      p->core_id != NULL && strcmp(p->core_id, "nesturbator") == 0 &&
      p->build_id != NULL && strcmp(p->build_id, k_core_build_id) == 0 &&
      p->api_revision == 1U && p->behavior_revision == 10U &&
      p->input_mask == UINT32_C(0x0000FFFF) && p->max_work_units == 1U &&
      p->max_guest_units == UINT32_MAX && p->atomic_quantum_units == 1U &&
      p->max_overshoot_units == 0U && p->time_unit == LF_TIME_FRAME &&
      p->input_sampling == LF_INPUT_AT_ADVANCE_START &&
      p->video_format == LF_VIDEO_RGB24 &&
      p->audio_encoding == LF_AUDIO_S16_NATIVE &&
      p->audio_layout == LF_AUDIO_INTERLEAVED && p->video_width == k_width &&
      p->video_height == k_height && p->video_bytes_per_pixel == 3U &&
      p->audio_rate_numerator == 48000U &&
      p->audio_rate_denominator == 1U && p->audio_channels == 1U &&
      p->min_video_stride_bytes == (size_t)k_width * 3U &&
      p->max_audio_samples_per_call == (size_t)k_audio_capacity &&
      p->media_extent_bytes == 0U && p->max_content_bytes == 67108864U &&
      p->effective_configuration_id != NULL &&
      strcmp(p->effective_configuration_id, "nesturbator-default") == 0 &&
      p->frame_rate_numerator == 0U && p->frame_rate_denominator == 0U;
}

static int video_matches(const uint8_t *video, const uint8_t rgb[3]) {
  size_t y = 0U;
  size_t x = 0U;
  for (y = 0U; y < (size_t)k_height; ++y) {
    for (x = 0U; x < (size_t)k_width; ++x) {
      const size_t pixel = y * (size_t)k_stride + x * 3U;
      if (video[pixel] != rgb[0] || video[pixel + 1U] != rgb[1] ||
          video[pixel + 2U] != rgb[2]) {
        return 0;
      }
    }
  }
  return 1;
}

static int video_padding_untouched(void) {
  size_t y = 0U;
  size_t padding = 0U;
  for (y = 0U; y + 1U < (size_t)k_height; ++y) {
    const size_t row = y * (size_t)k_stride;
    for (padding = 0U; padding < (size_t)k_row_padding; ++padding) {
      if (k_video[row + (size_t)k_width * 3U + padding] != 0xA5U) {
        return 0;
      }
    }
  }
  return 1;
}

static int frame_is_valid(const lf_run_result *result, uint32_t buttons,
                          uint64_t previous_units, uint64_t previous_ticks) {
  size_t sample = 0U;
  if (result == NULL || result->struct_size != sizeof(*result) ||
      result->requested_units != 1U || result->actual_units != 1U ||
      result->overshoot_units != 0U || result->sampled_buttons != buttons ||
      result->video_valid != 1U || result->audio_valid != 1U ||
      previous_units == UINT64_MAX ||
      result->cumulative_units != previous_units + 1U ||
      result->core_ticks_valid != 1U ||
      result->cumulative_core_ticks <= previous_ticks ||
      result->time_unit != LF_TIME_FRAME ||
      result->core_tick_time_unit != LF_TIME_NES_HALF_MASTER_TICK ||
      result->stop_reason != LF_STOP_BUDGET_REACHED ||
      result->video_format != LF_VIDEO_RGB24 ||
      result->audio_encoding != LF_AUDIO_S16_NATIVE ||
      result->audio_layout != LF_AUDIO_INTERLEAVED ||
      result->video_width != k_width || result->video_height != k_height ||
      result->audio_rate_numerator != 48000U ||
      result->audio_rate_denominator != 1U || result->audio_channels != 1U ||
      result->video_stride_bytes != (size_t)k_stride ||
      result->video_extent_bytes != (size_t)k_video_extent ||
      (result->audio_produced_samples != 798U &&
       result->audio_produced_samples != 799U) ||
      !video_padding_untouched()) {
    return 0;
  }
  for (sample = 0U; sample < result->audio_produced_samples; ++sample) {
    if (k_audio[sample] != 0) {
      return 0;
    }
  }
  for (sample = result->audio_produced_samples;
       sample < (size_t)k_audio_capacity; ++sample) {
    if (k_audio[sample] != INT16_C(0x1234)) {
      return 0;
    }
  }
  return 1;
}

static int advance_until_color(lf_instance *instance, uint32_t buttons,
                               const uint8_t rgb[3], uint64_t *frames_out,
                               uint64_t *ticks_out, size_t *samples_out) {
  lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  uint64_t previous_units = *frames_out;
  uint64_t previous_ticks = *ticks_out;
  uint32_t attempt = 0U;
  if (lf_set_input(instance, &input) != LF_OK) {
    return 0;
  }
  for (attempt = 0U; attempt < (uint32_t)k_max_frames; ++attempt) {
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = k_video,
        .video_capacity_bytes = sizeof(k_video),
        .video_stride_bytes = (size_t)k_stride,
        .audio_data = k_audio,
        .audio_capacity_samples = (size_t)k_audio_capacity,
    };
    lf_run_result result = {.struct_size = sizeof(result)};
    memset(k_video, 0xA5, sizeof(k_video));
    for (size_t sample = 0U; sample < (size_t)k_audio_capacity; ++sample) {
      k_audio[sample] = INT16_C(0x1234);
    }
    {
      const lf_status status = lf_advance(instance, &request, &result);
      if (status != LF_OK) {
        (void)fprintf(stderr,
            "nesturbator_package_consumer: frame_status=%d buttons=0x%08" PRIx32 "\n",
            (int)status, buttons);
        return 0;
      }
      if (!frame_is_valid(&result, buttons, previous_units, previous_ticks)) {
        (void)fprintf(stderr,
            "nesturbator_package_consumer: frame_contract buttons=0x%08" PRIx32
            " units=%" PRIu64 " ticks=%" PRIu64 " audio_count=%" PRIuMAX
            " first_pixel=%02x%02x%02x first_pcm=%d padding=%d\n",
            buttons, result.cumulative_units, result.cumulative_core_ticks,
            (uintmax_t)result.audio_produced_samples, k_video[0], k_video[1],
            k_video[2], (int)k_audio[0], video_padding_untouched());
        return 0;
      }
    }
    previous_units = result.cumulative_units;
    previous_ticks = result.cumulative_core_ticks;
    *frames_out = result.cumulative_units;
    *ticks_out = result.cumulative_core_ticks;
    *samples_out = result.audio_produced_samples;
    if (video_matches(k_video, rgb)) {
      return 1;
    }
  }
  (void)fprintf(stderr,
      "nesturbator_package_consumer: color_not_found buttons=0x%08" PRIx32
      " expected=%02x%02x%02x observed=%02x%02x%02x frames=%" PRIu64
      " ticks=%" PRIu64 "\n",
      buttons, rgb[0], rgb[1], rgb[2], k_video[0], k_video[1], k_video[2],
      *frames_out, *ticks_out);
  return 0;
}

static void digest_hex(const uint8_t digest[CC_SHA256_DIGEST_LENGTH],
                      char output[(CC_SHA256_DIGEST_LENGTH * 2U) + 1U]) {
  static const char digits[] = "0123456789abcdef";
  size_t i = 0U;
  for (i = 0U; i < (size_t)CC_SHA256_DIGEST_LENGTH; ++i) {
    output[i * 2U] = digits[(size_t)(digest[i] >> 4U)];
    output[i * 2U + 1U] = digits[(size_t)(digest[i] & 0x0FU)];
  }
  output[(size_t)CC_SHA256_DIGEST_LENGTH * 2U] = '\0';
}

static int emit_fixture_file(const char *path) {
  int descriptor = -1;
  size_t offset = 0U;
  if (path == NULL || path[0] == '\0' ||
      build_fixture(k_fixture, sizeof(k_fixture)) != sizeof(k_fixture)) {
    return 0;
  }
  descriptor = open(path, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC,
                    S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return 0;
  }
  while (offset < sizeof(k_fixture)) {
    const ssize_t written = write(descriptor, k_fixture + offset,
                                  sizeof(k_fixture) - offset);
    if (written < 0 && errno == EINTR) {
      continue;
    }
    if (written <= 0) {
      (void)close(descriptor);
      (void)unlink(path);
      return 0;
    }
    offset += (size_t)written;
  }
  if (close(descriptor) != 0) {
    (void)unlink(path);
    return 0;
  }
  (void)puts("nesturbator_fixture_emitter: bytes=24592 storage=temporary output=build-only result=pass");
  return 1;
}

static int run_replay(int argc, char *argv[]) {
  replay_arguments arguments;
  replay_observation observations[k_max_replay_steps];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_load_request load_request = {.struct_size = sizeof(load_request)};
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  uint8_t fixture_digest[CC_SHA256_DIGEST_LENGTH];
  char fixture_digest_text[(CC_SHA256_DIGEST_LENGTH * 2U) + 1U];
  uint64_t frames = 0U;
  uint64_t ticks = 0U;
  size_t step_index = 0U;
  int status = 1;
  int destroyed = 0;

  (void)memset(observations, 0, sizeof(observations));
  if (!parse_replay_arguments(argc, argv, &arguments)) {
    return fail("replay-arguments");
  }
  if (lf_get_profile(k_profile_id, NULL, &profile) != LF_OK ||
      !profile_matches(&profile)) {
    return fail("profile-observation");
  }
  if (build_fixture(k_fixture, sizeof(k_fixture)) != sizeof(k_fixture) ||
      CC_SHA256(k_fixture, (CC_LONG)sizeof(k_fixture), fixture_digest) == NULL) {
    return fail("generated-fixture");
  }
  digest_hex(fixture_digest, fixture_digest_text);
  if (strcmp(fixture_digest_text, arguments.fixture_sha256) != 0) {
    return fail("replay-fixture-digest");
  }
  if (lf_create(k_profile_id, NULL, &instance) != LF_OK || instance == NULL) {
    return fail("create");
  }
  load_request.content_data = k_fixture;
  load_request.content_size_bytes = sizeof(k_fixture);
  if (lf_load(instance, &load_request, &load_result) != LF_OK ||
      load_result.loaded != 1U ||
      load_result.content_size_bytes != sizeof(k_fixture) ||
      load_result.effective_configuration_id == NULL ||
      strcmp(load_result.effective_configuration_id, "nesturbator-default") != 0) {
    (void)fail("load-generated-nrom");
    goto cleanup;
  }

  for (step_index = 0U; step_index < (size_t)arguments.step_count; ++step_index) {
    const replay_step *step = &arguments.steps[step_index];
    while (frames < (uint64_t)step->through_advance) {
      lf_input input = {.struct_size = sizeof(input), .buttons = step->buttons};
      lf_run_request request = {
          .struct_size = sizeof(request), .work_units = 1U,
          .video_data = k_video, .video_capacity_bytes = sizeof(k_video),
          .video_stride_bytes = (size_t)k_stride,
          .audio_data = k_audio,
          .audio_capacity_samples = (size_t)k_audio_capacity,
      };
      lf_run_result result = {.struct_size = sizeof(result)};
      const uint64_t previous_units = frames;
      const uint64_t previous_ticks = ticks;
      lf_status frame_status = LF_OK;
      memset(k_video, 0xA5, sizeof(k_video));
      for (size_t sample = 0U; sample < (size_t)k_audio_capacity; ++sample) {
        k_audio[sample] = INT16_C(0x1234);
      }
      if (lf_set_input(instance, &input) != LF_OK) {
        (void)fail("replay-input");
        goto cleanup;
      }
      frame_status = lf_advance(instance, &request, &result);
      if (frame_status != LF_OK ||
          !frame_is_valid(&result, step->buttons, previous_units,
                          previous_ticks)) {
        (void)fprintf(stderr,
            "nesturbator_package_consumer: replay_frame_contract=fail"
            " advance=%" PRIu64 " buttons=%" PRIu32 " status=%d\n",
            previous_units + UINT64_C(1), step->buttons, (int)frame_status);
        (void)fail("replay-frame-contract");
        goto cleanup;
      }
      frames = result.cumulative_units;
      ticks = result.cumulative_core_ticks;
      if (frames == (uint64_t)step->through_advance) {
        const uint32_t produced = (uint32_t)result.audio_produced_samples;
        const int count_matches = produced == step->pcm_first ||
                                  produced == step->pcm_second;
        const uint8_t observed[3] = {k_video[0], k_video[1], k_video[2]};
        if (!video_matches(k_video, step->rgb) || !count_matches) {
          (void)fprintf(stderr,
              "nesturbator_package_consumer: replay_checkpoint=%zu"
              " advance=%" PRIu32 " expected_rgb=%02x%02x%02x"
              " observed_rgb=%02x%02x%02x expected_pcm=%" PRIu32 "/%" PRIu32
              " observed_pcm=%" PRIu32 " result=fail\n",
              step_index, step->through_advance, step->rgb[0], step->rgb[1],
              step->rgb[2], observed[0], observed[1], observed[2],
              step->pcm_first, step->pcm_second, produced);
          (void)fail("replay-checkpoint");
          goto cleanup;
        }
        observations[step_index].advance = step->through_advance;
        observations[step_index].buttons = step->buttons;
        observations[step_index].rgb[0] = observed[0];
        observations[step_index].rgb[1] = observed[1];
        observations[step_index].rgb[2] = observed[2];
        observations[step_index].pcm_count = produced;
      }
    }
  }
  status = 0;

cleanup:
  if (instance != NULL) {
    if (lf_destroy(&instance) != LF_OK || instance != NULL) {
      (void)fail("cleanup-destroy");
      status = 1;
    } else {
      destroyed = 1;
    }
  }
  if (status != 0) {
    return status;
  }
  if (!destroyed) {
    return fail("success-before-destroy");
  }
  (void)printf(
      "nesturbator_replay_result: {\"run_id\":\"%s\","
      "\"scenario_sha256\":\"%s\",\"fixture\":{"
      "\"id\":\"generated-project-nrom\",\"bytes\":%d,"
      "\"sha256\":\"%s\"},\"profile_id\":\"%s\","
      "\"core_build_id\":\"%s\",\"video_format\":\"rgb24\","
      "\"audio_format\":\"pcm_s16le\",\"checkpoints\":[",
      arguments.run_id, arguments.scenario_sha256, k_fixture_bytes,
      fixture_digest_text, profile.profile_id, profile.build_id);
  for (step_index = 0U; step_index < (size_t)arguments.step_count; ++step_index) {
    const replay_observation *record = &observations[step_index];
    (void)printf(
        "%s{\"advance\":%" PRIu32 ",\"buttons\":%" PRIu32
        ",\"rgb\":[%u,%u,%u],\"pcm_count\":%" PRIu32
        ",\"pcm_signal\":\"silence\"}",
        step_index == 0U ? "" : ",", record->advance, record->buttons,
        (unsigned int)record->rgb[0], (unsigned int)record->rgb[1],
        (unsigned int)record->rgb[2], record->pcm_count);
  }
  (void)puts("]}");
  (void)puts("nesturbator_public_consumer: route=installed-prefix result=pass");
  return 0;
}

int main(int argc, char *argv[]) {
  if (argc == 3 && argv[1] != NULL &&
      strcmp(argv[1], "--emit-nrom-file") == 0) {
    return emit_fixture_file(argv[2]) ? 0 : fail("fixture-emission");
  }
  if (argc > 1 && argv[1] != NULL && strcmp(argv[1], "--replay") == 0) {
    return run_replay(argc, argv);
  }
  if (argc != 1) {
    return fail("arguments");
  }
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_load_request load_request = {.struct_size = sizeof(load_request)};
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  uint8_t fixture_digest[CC_SHA256_DIGEST_LENGTH];
  char fixture_digest_text[(CC_SHA256_DIGEST_LENGTH * 2U) + 1U];
  uint64_t frames = 0U;
  uint64_t ticks = 0U;
  size_t final_samples = 0U;
  int result = 1;
  int destroyed = 0;

  if (lf_get_profile(k_profile_id, NULL, &profile) != LF_OK ||
      !profile_matches(&profile)) {
    return fail("profile-observation");
  }
  if (build_fixture(k_fixture, sizeof(k_fixture)) != sizeof(k_fixture) ||
      CC_SHA256(k_fixture, (CC_LONG)sizeof(k_fixture), fixture_digest) == NULL) {
    return fail("generated-fixture");
  }
  digest_hex(fixture_digest, fixture_digest_text);
  if (lf_create(k_profile_id, NULL, &instance) != LF_OK || instance == NULL) {
    return fail("create");
  }
  load_request.content_data = k_fixture;
  load_request.content_size_bytes = sizeof(k_fixture);
  if (lf_load(instance, &load_request, &load_result) != LF_OK ||
      load_result.loaded != 1U ||
      load_result.content_size_bytes != sizeof(k_fixture) ||
      load_result.effective_configuration_id == NULL ||
      strcmp(load_result.effective_configuration_id, "nesturbator-default") != 0) {
    (void)fail("load-generated-nrom");
    goto cleanup;
  }
  if (!advance_until_color(instance, 0U, k_neutral_rgb, &frames, &ticks,
                           &final_samples)) {
    (void)fail("neutral-video-audio-input");
    goto cleanup;
  }
  if (!advance_until_color(instance, 1U, k_pressed_rgb, &frames, &ticks,
                           &final_samples)) {
    (void)fail("sampled-input-video-audio");
    goto cleanup;
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    (void)fail("destroy");
    goto cleanup;
  }
  destroyed = 1;
  (void)printf(
      "nesturbator_profile: id=%s core=%s core_build_id=%s api=%" PRIu32
      " behavior=%" PRIu32 " config=%s input_mask=0x%08" PRIx32
      " work=%" PRIu32 "/%" PRIu32 " overshoot=%" PRIu32
      " time=frame ticks=half-master-clock frame_rate=0/0\n",
      profile.profile_id, profile.core_id, profile.build_id,
      profile.api_revision, profile.behavior_revision,
      profile.effective_configuration_id, profile.input_mask,
      profile.max_work_units, profile.max_guest_units,
      profile.max_overshoot_units);
  (void)printf(
      "nesturbator_media: bytes=%" PRIuMAX " input_sample=start-of-frame"
      " video=RGB24/%" PRIu32 "x%" PRIu32 " bpp=%" PRIu32
      " stride_min=%" PRIuMAX " extent=%d padding=untouched"
      " audio=s16-native-mono/%" PRIu32 "/%" PRIu32
      " capacity=%" PRIuMAX " produced=%" PRIuMAX " tail=untouched\n",
      (uintmax_t)profile.max_content_bytes, profile.video_width,
      profile.video_height, profile.video_bytes_per_pixel,
      (uintmax_t)profile.min_video_stride_bytes, k_video_extent,
      profile.audio_rate_numerator, profile.audio_rate_denominator,
      (uintmax_t)profile.max_audio_samples_per_call,
      (uintmax_t)final_samples);
  (void)printf(
      "nesturbator_fixture: id=generated-project-nrom bytes=%d sha256=%s"
      " license=Apache-2.0 storage=memory-only\n",
      k_fixture_bytes, fixture_digest_text);
  (void)printf(
      "nesturbator_frame_result: input=0x00000001 frames=%" PRIu64
      " core_ticks=%" PRIu64 " pcm_samples=%" PRIuMAX
      " neutral_rgb=ba3100 pressed_rgb=690a00 audio_oracle=silence"
      " result=pass\n",
      frames, ticks, (uintmax_t)final_samples);
  result = 0;

cleanup:
  if (instance != NULL) {
    if (lf_destroy(&instance) != LF_OK || instance != NULL) {
      (void)fail("cleanup-destroy");
      result = 1;
    }
  }
  if (result == 0 && !destroyed) {
    result = fail("success-before-destroy");
  }
  if (result == 0) {
    (void)puts("nesturbator_public_consumer: route=installed-prefix result=pass");
  }
  return result;
}
