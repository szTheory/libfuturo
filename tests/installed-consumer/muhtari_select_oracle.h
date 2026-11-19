#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_SELECT_ORACLE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_SELECT_ORACLE_H

#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

#define LF_MUHTARI_SELECT_ORACLE_FRAME_COUNT 3U

typedef struct lf_muhtari_select_oracle_case {
  const char *interval;
  const char *pin;
  uint8_t marker;
  uint32_t samples;
} lf_muhtari_select_oracle_case;

enum {
  LF_MUHTARI_SELECT_ORACLE_INVALID = -1,
  LF_MUHTARI_SELECT_ORACLE_MISMATCH = 0,
  LF_MUHTARI_SELECT_ORACLE_MATCH = 1
};

/* These expected values are independent literals; the guest generator has a
   separately authored 6502 instruction stream and marker operands. */
static const lf_muhtari_select_oracle_case lf_muhtari_select_oracle_cases[] = {
    {"baseline", "high", UINT8_C(0x35), UINT32_C(801)},
    {"assertion", "low", UINT8_C(0x62), UINT32_C(801)},
    {"release", "high", UINT8_C(0x35), UINT32_C(801)},
};

static inline const lf_muhtari_select_oracle_case *
lf_muhtari_select_oracle_case_at(size_t interval_index) {
  if (interval_index >= (size_t)LF_MUHTARI_SELECT_ORACLE_FRAME_COUNT) {
    return NULL;
  }
  return &lf_muhtari_select_oracle_cases[interval_index];
}

/* Compare every indexed pixel and report the first exact mismatch. */
static inline int lf_muhtari_select_oracle_matches(const uint8_t *video,
                                                    size_t stride,
                                                    size_t interval_index) {
  const lf_muhtari_select_oracle_case *expected =
      lf_muhtari_select_oracle_case_at(interval_index);
  if (video == NULL || stride < (size_t)320U || expected == NULL) {
    (void)fprintf(stderr,
                  "muhtari_select_oracle: invalid interval=%zu stride=%zu\n",
                  interval_index, stride);
    return LF_MUHTARI_SELECT_ORACLE_INVALID;
  }

  for (size_t row = 0U; row < (size_t)242U; ++row) {
    for (size_t pixel = 0U; pixel < (size_t)320U; ++pixel) {
      const uint8_t observed = video[row * stride + pixel];
      if (observed != expected->marker) {
        (void)fprintf(stderr,
                      "muhtari_select_oracle: interval=%s row=%zu pixel=%zu "
                      "expected=0x%02x observed=0x%02x\n",
                      expected->interval, row, pixel,
                      (unsigned int)expected->marker,
                      (unsigned int)observed);
        return LF_MUHTARI_SELECT_ORACLE_MISMATCH;
      }
    }
  }
  return LF_MUHTARI_SELECT_ORACLE_MATCH;
}

#endif
