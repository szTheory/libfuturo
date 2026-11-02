#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_ORACLE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_ORACLE_H

#include <stddef.h>
#include <stdint.h>

#define LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES 54U
#define LF_MUHTARI_ORACLE_STEADY_FRAME_SAMPLES 801U
#define LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW 224U
#define LF_MUHTARI_ORACLE_FIRST_CHANGED_PIXEL 64U
#define LF_MUHTARI_ORACLE_PORT0_FIRE_COLOR UINT8_C(0x11)
#define LF_MUHTARI_ORACLE_PORT1_FIRE_COLOR UINT8_C(0x22)
#define LF_MUHTARI_ORACLE_RELEASED_COLOR UINT8_C(0x33)

/* Independent startup oracle: the 6502 instruction recipe writes $11 to
   BACKGRND at raster 240, tick 198. Pixels 0..63 were already emitted; the
   remaining pixels of row 224 and rows 225..241 use $11. The 8,190-tick
   handoff starts at line 240,t24 and ends at line 258,t42. Rows 0..223 have
   not been scanned since load and are cleared by Muhtari. */
static inline int lf_muhtari_oracle_first_image(const uint8_t *video,
                                                 size_t stride,
                                                 uint8_t color) {
  if (video == NULL || stride < 320U) {
    return 0;
  }
  for (size_t y = 0U; y < LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW; ++y) {
    for (size_t x = 0U; x < 320U; ++x) {
      if (video[y * stride + x] != UINT8_C(0x00)) {
        return 0;
      }
    }
  }
  for (size_t x = 0U; x < 320U; ++x) {
    const uint8_t expected =
        x < LF_MUHTARI_ORACLE_FIRST_CHANGED_PIXEL ? UINT8_C(0x00) : color;
    if (video[LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW * stride + x] !=
        expected) {
      return 0;
    }
  }
  for (size_t y = LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW + 1U; y < 242U;
       ++y) {
    for (size_t x = 0U; x < 320U; ++x) {
      if (video[y * stride + x] != color) {
        return 0;
      }
    }
  }
  return 1;
}

static inline int lf_muhtari_oracle_steady_image(const uint8_t *video,
                                                  size_t stride,
                                                  uint8_t color) {
  if (video == NULL || stride < 320U) {
    return 0;
  }
  for (size_t y = 0U; y < 242U; ++y) {
    for (size_t x = 0U; x < 320U; ++x) {
      if (video[y * stride + x] != color) {
        return 0;
      }
    }
  }
  return 1;
}

static inline int lf_muhtari_oracle_audio_non_silent(const int16_t *audio,
                                                      size_t samples) {
  if (audio == NULL || samples == 0U) {
    return 0;
  }
  for (size_t index = 0U; index < samples; ++index) {
    if (audio[index] != 0) {
      return 1;
    }
  }
  return 0;
}

#endif
