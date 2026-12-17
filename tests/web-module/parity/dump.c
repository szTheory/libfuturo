/* SPDX-License-Identifier: Apache-2.0
 * Native side of the parity check, through lf_* only.
 *   dump <cartridge> <script> <output>
 * The script holds one little-endian uint32 of buttons per frame. For each
 * frame the output holds the RGBA picture, a uint32 sample count and the PCM
 * (all little-endian, as every supported host is). */
#include <libfuturo/libfuturo.h>

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "palette.h"

#define PROFILE_ID "muhtari-ntsc-v2"
#define CONFIGURATION_ID "muhtari-ntsc-proline"

static int fail(const char *what) {
  fprintf(stderr, "dump: %s failed\n", what);
  return 1;
}

/* What the profiles declare natively: the player's inputs and each pixel
 * aspect, and none where a profile has none. */
static int profiles_declare(void) {
  static const struct {
    const char *profile;
    const char *configuration;
    uint32_t input_mask, numerator, denominator;
  } expected[] = {
      {PROFILE_ID, CONFIGURATION_ID, 0x0003F3F3U, 6U, 7U},
      {"muhtari-pal-v1", "muhtari-pal-joystick-default", 0x0000F1F1U,
       1843750U, 1773447U},
      {"synthetic-v1", NULL, 0x00000003U, 0U, 0U},
  };
  for (size_t at = 0U; at < sizeof(expected) / sizeof(expected[0]); ++at) {
    lf_profile profile = {.struct_size = sizeof(profile)};
    if (lf_get_profile(expected[at].profile, expected[at].configuration,
                       &profile) != LF_OK ||
        profile.input_mask != expected[at].input_mask ||
        profile.pixel_aspect_numerator != expected[at].numerator ||
        profile.pixel_aspect_denominator != expected[at].denominator) {
      fprintf(stderr, "dump: %s declares something else\n",
              expected[at].profile);
      return 0;
    }
  }
  return 1;
}

int main(int argc, char **argv) {
  static uint8_t content[1U << 21U];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_load_request load = {.struct_size = sizeof(load)};
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  FILE *cartridge = NULL;
  FILE *script = NULL;
  FILE *output = NULL;
  uint8_t word[4];

  if (argc != 4) {
    return fail("usage");
  }
  if (!profiles_declare()) {
    return fail("profile");
  }
  cartridge = fopen(argv[1], "rb");
  script = fopen(argv[2], "rb");
  output = fopen(argv[3], "wb");
  if (cartridge == NULL || script == NULL || output == NULL) {
    return fail("open");
  }
  load.content_data = content;
  load.content_size_bytes = fread(content, 1U, sizeof(content), cartridge);
  load.configuration_id = CONFIGURATION_ID;
  fclose(cartridge);

  if (lf_get_profile(PROFILE_ID, CONFIGURATION_ID, &profile) != LF_OK ||
      lf_create(PROFILE_ID, NULL, &instance) != LF_OK ||
      lf_load(instance, &load, &loaded) != LF_OK || loaded.loaded != 1U) {
    return fail("load");
  }
  const size_t width = profile.video_width;
  const size_t height = profile.video_height;
  const size_t indexed_bytes = profile.min_video_stride_bytes * height;
  uint8_t *indexed = calloc(indexed_bytes, 1U);
  uint8_t *rgba = calloc(width * height, 4U);
  int16_t *audio =
      calloc(profile.max_audio_samples_per_call, sizeof(*audio));
  if (indexed == NULL || rgba == NULL || audio == NULL) {
    return fail("allocate");
  }

  while (fread(word, 1U, sizeof(word), script) == sizeof(word)) {
    lf_input input = {.struct_size = sizeof(input)};
    lf_run_request request = {.struct_size = sizeof(request),
                              .work_units = 1U,
                              .video_data = indexed,
                              .video_capacity_bytes = indexed_bytes,
                              .video_stride_bytes =
                                  profile.min_video_stride_bytes,
                              .audio_data = audio,
                              .audio_capacity_samples =
                                  profile.max_audio_samples_per_call};
    lf_run_result result = {.struct_size = sizeof(result)};
    input.buttons = (uint32_t)word[0] | ((uint32_t)word[1] << 8U) |
                    ((uint32_t)word[2] << 16U) | ((uint32_t)word[3] << 24U);
    if (lf_set_input(instance, &input) != LF_OK ||
        lf_advance(instance, &request, &result) != LF_OK ||
        result.stop_reason != LF_STOP_BUDGET_REACHED ||
        result.video_valid != 1U || result.audio_valid != 1U) {
      return fail("advance");
    }
    for (size_t y = 0U; y < height; ++y) {
      for (size_t x = 0U; x < width; ++x) {
        const uint32_t color = lfweb_warm_ntsc_palette
            [indexed[y * result.video_stride_bytes + x]];
        uint8_t *pixel = rgba + (y * width + x) * 4U;
        pixel[0] = (uint8_t)(color >> 16U);
        pixel[1] = (uint8_t)(color >> 8U);
        pixel[2] = (uint8_t)color;
        pixel[3] = UINT8_C(0xFF);
      }
    }
    const uint32_t samples = (uint32_t)result.audio_produced_samples;
    if (fwrite(rgba, 4U, width * height, output) != width * height ||
        fwrite(&samples, sizeof(samples), 1U, output) != 1U ||
        fwrite(audio, sizeof(*audio), samples, output) != samples) {
      return fail("write");
    }
  }

  free(indexed);
  free(rgba);
  free(audio);
  fclose(script);
  if (lf_destroy(&instance) != LF_OK || fclose(output) != 0) {
    return fail("close");
  }
  return 0;
}
