#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_CGB_MBC1_ORACLE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_CGB_MBC1_ORACLE_H

#include <stddef.h>
#include <stdint.h>

#define LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT 8192U
#define LF_GABBABOY_CGB_MBC1_MEDIA_ID "gabbaboy-cgb-mbc1-battery-v1"

/* The generated guest initializes erased battery RAM to zero, then increments
 * byte zero once per VBlank. Every other byte remains erased. */
static inline uint8_t lf_gabbaboy_cgb_mbc1_expected_media_byte(
    size_t offset, uint8_t progress) {
  return offset == 0U ? progress : UINT8_C(0xFF);
}

static inline int lf_gabbaboy_cgb_mbc1_media_matches(
    const uint8_t *bytes, size_t extent_bytes, uint8_t progress) {
  if (bytes == NULL || extent_bytes != LF_GABBABOY_CGB_MBC1_MEDIA_EXTENT) {
    return 0;
  }
  for (size_t offset = 0U; offset < extent_bytes; ++offset) {
    if (bytes[offset] !=
        lf_gabbaboy_cgb_mbc1_expected_media_byte(offset, progress)) {
      return 0;
    }
  }
  return 1;
}

#endif
