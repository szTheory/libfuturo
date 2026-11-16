#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_ORACLE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_ORACLE_H

#include <stddef.h>
#include <stdint.h>

#define LF_GABBABOY_EXPECTED_FRAME_WIDTH 160U
#define LF_GABBABOY_EXPECTED_FRAME_HEIGHT 144U
#define LF_GABBABOY_EXPECTED_FIRST_FRAME_HALF_DOTS UINT64_C(132624)
#define LF_GABBABOY_EXPECTED_FRAME_INTERVAL_HALF_DOTS UINT64_C(140448)
#define LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES 803U
#define LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES 804U
#define LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7 INT16_C(3136)
#define LF_GABBABOY_EXPECTED_BATTERY_EXTENT 8192U
#define LF_GABBABOY_EXPECTED_BATTERY_ID "gabbaboy-dmg-mbc1-battery-v1"
#define LF_GABBABOY_EXPECTED_SNAPSHOT_HEADER_BYTES 512U
#define LF_GABBABOY_EXPECTED_SNAPSHOT_NATIVE_BYTES 197368U
#define LF_GABBABOY_EXPECTED_SNAPSHOT_TOTAL_BYTES \
  (LF_GABBABOY_EXPECTED_SNAPSHOT_HEADER_BYTES + \
   LF_GABBABOY_EXPECTED_SNAPSHOT_NATIVE_BYTES)
#define LF_GABBABOY_EXPECTED_SNAPSHOT_FRAME2_MEDIA_BYTE UINT8_C(1)
#define LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_FRAME3_MEDIA_BYTE UINT8_C(2)
#define LF_GABBABOY_EXPECTED_SNAPSHOT_REPLAY_AUDIO_FRAMES 803U

/* Independent extent and replay derivation: the pinned GBBS format 1 core
 * reports 189176 fixed state bytes plus the cartridge's 8192-byte RAM. The
 * LibFuturo contract adds a fixed 512-byte wrapper. The generated battery
 * program initializes erased RAM to zero at its first VBlank, then increments
 * it once per VBlank; after frame 2 it is 1 and replaying frame 3 yields 2.
 * At the selected 48 kHz route, one 140448-half-dot interval is
 * 48000 * 140448 / 8388608 = 803.625 sample frames; the qualified fixture's
 * third-frame interval therefore emits 803 complete stereo frames. The
 * baseline sample literal above belongs to the shorter DMG diagnostic setup;
 * snapshot continuation compares the entire PCM span against a separately
 * advanced instance of this exact fixture. */

/* The qualified cartridge changes byte zero only. Every other battery byte
 * remains erased, so this literal oracle checks the complete consumer span. */
static inline uint8_t lf_gabbaboy_expected_battery_byte(size_t offset,
                                                         uint8_t progress) {
  return offset == 0U ? progress : UINT8_C(0xFF);
}

static inline int lf_gabbaboy_battery_matches(const uint8_t *bytes,
                                               size_t extent_bytes,
                                               uint8_t progress) {
  if (bytes == NULL || extent_bytes != LF_GABBABOY_EXPECTED_BATTERY_EXTENT) {
    return 0;
  }
  for (size_t offset = 0U; offset < extent_bytes; ++offset) {
    if (bytes[offset] !=
        lf_gabbaboy_expected_battery_byte(offset, progress)) {
      return 0;
    }
  }
  return 1;
}

static inline void lf_gabbaboy_cgb_expected_pixel(size_t x, size_t y,
                                                   int a_pressed,
                                                   uint8_t rgb[3]) {
  const int red_pixel = a_pressed != 0 && x < 8U && y < 8U &&
                        (x & 1U) == 0U;
  rgb[0] = red_pixel != 0 ? UINT8_C(255) : UINT8_C(0);
  rgb[1] = red_pixel != 0 ? UINT8_C(0) : UINT8_C(255);
  rgb[2] = 0U;
}

static inline int lf_gabbaboy_cgb_frame_matches_rgb24(
    const uint8_t *pixels, size_t stride_bytes, int a_pressed) {
  if (pixels == NULL || stride_bytes < LF_GABBABOY_EXPECTED_FRAME_WIDTH * 3U) {
    return 0;
  }
  for (size_t y = 0U; y < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++y) {
    for (size_t x = 0U; x < LF_GABBABOY_EXPECTED_FRAME_WIDTH; ++x) {
      uint8_t expected[3];
      const size_t offset = y * stride_bytes + x * 3U;
      lf_gabbaboy_cgb_expected_pixel(x, y, a_pressed, expected);
      if (pixels[offset] != expected[0] || pixels[offset + 1U] != expected[1] ||
          pixels[offset + 2U] != expected[2]) {
        return 0;
      }
    }
  }
  return 1;
}

static inline int lf_gabbaboy_cgb_compat_frame_matches_rgb24(
    const uint8_t *pixels, size_t stride_bytes) {
  if (pixels == NULL || stride_bytes < LF_GABBABOY_EXPECTED_FRAME_WIDTH * 3U) {
    return 0;
  }
  for (size_t y = 0U; y < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++y) {
    for (size_t x = 0U; x < LF_GABBABOY_EXPECTED_FRAME_WIDTH; ++x) {
      const int set_pixel = x < 8U && y < 8U && (x & 1U) == 0U;
      const uint8_t red = set_pixel != 0 ? 8U : 255U;
      const uint8_t green = set_pixel != 0 ? 8U : 231U;
      const uint8_t blue = set_pixel != 0 ? 8U : 198U;
      const size_t offset = y * stride_bytes + x * 3U;
      if (pixels[offset] != red || pixels[offset + 1U] != green ||
          pixels[offset + 2U] != blue) {
        return 0;
      }
    }
  }
  return 1;
}

/* Independent image derivation: tile 1 is 16 bytes of $AA, so both bitplanes
 * alternate set/clear horizontally. The base BGP=$E4 maps colors identically.
 * In the STOP fixture BGP=$E1 maps color 3 to shade 3 and color 0 to shade 1. */
static inline uint8_t lf_gabbaboy_expected_pixel_base(size_t x, size_t y) {
  return x < 8U && y < 8U && (x & 1U) == 0U ? 3U : 0U;
}

static inline uint8_t lf_gabbaboy_expected_pixel_after_stop(size_t x, size_t y) {
  if (x < 8U && y < 8U && (x & 1U) == 0U) {
    return 3U;
  }
  return 1U;
}

static inline int lf_gabbaboy_frame_matches_expected(
    const uint8_t *pixels, size_t pitch_bytes,
    uint8_t (*expected_pixel)(size_t x, size_t y)) {
  if (pixels == NULL || pitch_bytes < LF_GABBABOY_EXPECTED_FRAME_WIDTH) {
    return 0;
  }
  for (size_t y = 0U; y < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++y) {
    for (size_t x = 0U; x < LF_GABBABOY_EXPECTED_FRAME_WIDTH; ++x) {
      if (pixels[y * pitch_bytes + x] != expected_pixel(x, y)) {
        return 0;
      }
    }
  }
  return 1;
}

static inline int lf_gabbaboy_frame_matches_base(const uint8_t *pixels,
                                                 size_t pitch_bytes) {
  return lf_gabbaboy_frame_matches_expected(
      pixels, pitch_bytes, lf_gabbaboy_expected_pixel_base);
}

static inline int lf_gabbaboy_frame_matches_after_stop(
    const uint8_t *pixels, size_t pitch_bytes) {
  return lf_gabbaboy_frame_matches_expected(
      pixels, pitch_bytes, lf_gabbaboy_expected_pixel_after_stop);
}

static inline int lf_gabbaboy_frame_follows(
    uint64_t previous_generation, uint64_t current_generation,
    uint64_t previous_completion_half_dots,
    uint64_t current_completion_half_dots,
    uint64_t expected_interval_half_dots) {
  return current_generation == previous_generation + 1U &&
         current_completion_half_dots > previous_completion_half_dots &&
         current_completion_half_dots - previous_completion_half_dots ==
             expected_interval_half_dots;
}

static inline uint8_t lf_gabbaboy_expected_input_pixel(size_t button_index,
                                                        size_t x,
                                                        size_t y) {
  if (x >= button_index * 8U && x < (button_index + 1U) * 8U &&
      y < 8U && ((x - button_index * 8U) & 1U) == 0U) {
    return 3U;
  }
  return 0U;
}

static inline int lf_gabbaboy_input_frame_matches(const uint8_t *pixels,
                                                   size_t pitch_bytes,
                                                   size_t button_index) {
  if (pixels == NULL || pitch_bytes < LF_GABBABOY_EXPECTED_FRAME_WIDTH ||
      button_index >= 8U) {
    return 0;
  }
  for (size_t y = 0U; y < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++y) {
    for (size_t x = 0U; x < LF_GABBABOY_EXPECTED_FRAME_WIDTH; ++x) {
      if (pixels[y * pitch_bytes + x] !=
          lf_gabbaboy_expected_input_pixel(button_index, x, y)) {
        return 0;
      }
    }
  }
  return 1;
}

static inline int lf_gabbaboy_all_inputs_frame_matches(const uint8_t *pixels,
                                                        size_t pitch_bytes) {
  if (pixels == NULL || pitch_bytes < LF_GABBABOY_EXPECTED_FRAME_WIDTH) {
    return 0;
  }
  for (size_t y = 0U; y < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++y) {
    for (size_t x = 0U; x < LF_GABBABOY_EXPECTED_FRAME_WIDTH; ++x) {
      const uint8_t expected = x < 64U && y < 8U && (x & 1U) == 0U ? 3U : 0U;
      if (pixels[y * pitch_bytes + x] != expected) {
        return 0;
      }
    }
  }
  return 1;
}

#endif
