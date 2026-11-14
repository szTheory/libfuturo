#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_MBC5_ORACLE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_MBC5_ORACLE_H

#include <stddef.h>
#include <stdint.h>

#define LF_GABBABOY_MBC5_MEDIA_EXTENT 8192U
#define LF_GABBABOY_MBC5_MEDIA_ID "gabbaboy-dmg-mbc5-battery-v1"

/* Independent literal expectation: only byte zero changes in the generated
 * diagnostic; the rest of the caller-owned battery span remains $FF. */
static inline uint8_t lf_gabbaboy_mbc5_expected_media_byte(
    size_t offset, uint8_t progress) {
  return offset == 0U ? progress : UINT8_C(0xFF);
}

static inline int lf_gabbaboy_mbc5_media_matches(const uint8_t *bytes,
                                                  size_t extent_bytes,
                                                  uint8_t progress) {
  if (bytes == NULL || extent_bytes != LF_GABBABOY_MBC5_MEDIA_EXTENT) {
    return 0;
  }
  for (size_t offset = 0U; offset < extent_bytes; ++offset) {
    if (bytes[offset] !=
        lf_gabbaboy_mbc5_expected_media_byte(offset, progress)) {
      return 0;
    }
  }
  return 1;
}

#endif
