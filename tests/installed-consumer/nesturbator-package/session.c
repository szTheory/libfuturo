#include <CommonCrypto/CommonDigest.h>

#include <inttypes.h>
#include <errno.h>
#include <fcntl.h>
#include <sys/stat.h>
#include <stdint.h>
#include <stdio.h>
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

static int fail(const char *reason) {
  (void)fprintf(stderr, "nesturbator_package_consumer: stage=%s result=fail\n",
                reason);
  return 1;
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

int main(int argc, char *argv[]) {
  if (argc == 3 && argv[1] != NULL &&
      strcmp(argv[1], "--emit-nrom-file") == 0) {
    return emit_fixture_file(argv[2]) ? 0 : fail("fixture-emission");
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
