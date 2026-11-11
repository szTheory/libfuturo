#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_PAL_ORACLE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_PAL_ORACLE_H

#include <stddef.h>
#include <stdint.h>

#define LF_MUHTARI_PAL_ORACLE_FRAME_COUNT 6U
#define LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH 320U
#define LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT 292U
#define LF_MUHTARI_PAL_ORACLE_AUDIO_CAPACITY 962U
#define LF_MUHTARI_PAL_ORACLE_BACKGROUND UINT8_C(0x33)
#define LF_MUHTARI_PAL_ORACLE_INPUT_MASK UINT32_C(0x0000F1F1)
#define LF_MUHTARI_PAL_ORACLE_TEST_BUTTON UINT32_C(0x00000010)

/* Derived from the released PAL sample lattice: the 141,960-tick handoff
   interval is followed by 142,102-tick frames, with 4,000/591,149 samples
   per tick and the integer remainder carried between intervals. */
static const size_t lf_muhtari_pal_oracle_sample_counts
    [LF_MUHTARI_PAL_ORACLE_FRAME_COUNT] = {960U, 962U, 961U,
                                           962U, 961U, 962U};

/* Literal PCM points from a direct Muhtari v0.12.0 public API run at commit
   363b2e338f69ad7a71c4c7df93f76eea6e6fed0a with the project-owned generated
   fixture and explicit PAL media region. These are fixture-specific values,
   not the upstream diagnostic's output. Missing tail indexes are ignored. */
static const size_t lf_muhtari_pal_oracle_sample_indexes[] = {
    0U, 1U, 2U, 7U, 31U, 127U, 255U, 511U, 959U, 960U, 961U};

static const int16_t lf_muhtari_pal_oracle_pcm
    [LF_MUHTARI_PAL_ORACLE_FRAME_COUNT]
    [sizeof(lf_muhtari_pal_oracle_sample_indexes) /
     sizeof(lf_muhtari_pal_oracle_sample_indexes[0])] = {
        {0, 6, -21, 9060, 11869, 5940, 1006, -2000, 5744, 0, 0},
        {3322, -7257, 4659, -7055, 1047, -4271, 4247, 2715, 7839, -3380,
         -4685},
        {7705, -2114, -5689, 572, 7789, 5349, -5840, -6753, 1341, 6268, 0},
        {-6959, -10, 6978, -2671, -7681, -6694, 7062, 7577, 852, -7309,
         5711},
        {2183, -7670, 4704, -7691, -88, -5154, 4546, 3202, 7777, -4008, 0},
        {-4178, 7759, -2788, 7028, -2083, 3323, -2604, -1097, -7632, 1990,
         5844}};

static inline int lf_muhtari_pal_oracle_pcm_matches(size_t frame_index,
                                                     const int16_t *samples,
                                                     size_t sample_count) {
  if (frame_index >= LF_MUHTARI_PAL_ORACLE_FRAME_COUNT || samples == NULL ||
      sample_count != lf_muhtari_pal_oracle_sample_counts[frame_index]) {
    return 0;
  }
  for (size_t point = 0U;
       point < sizeof(lf_muhtari_pal_oracle_sample_indexes) /
                   sizeof(lf_muhtari_pal_oracle_sample_indexes[0]);
       ++point) {
    const size_t sample_index = lf_muhtari_pal_oracle_sample_indexes[point];
    if (sample_index < sample_count &&
        samples[sample_index] !=
            lf_muhtari_pal_oracle_pcm[frame_index][point]) {
      return 0;
    }
  }
  return 1;
}

#endif
