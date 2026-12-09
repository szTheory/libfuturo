/* SPDX-License-Identifier: MIT */
#ifndef LF_HOST_AUDIO_METADATA_H
#define LF_HOST_AUDIO_METADATA_H

#include <libfuturo/libfuturo.h>

static inline int lf_host_audio_tuple_is_supported(
    lf_audio_encoding encoding, lf_audio_layout layout,
    uint32_t rateNumerator, uint32_t rateDenominator, uint32_t channels,
    uint32_t expectedChannels) {
  return encoding == LF_AUDIO_S16_NATIVE &&
         layout == LF_AUDIO_INTERLEAVED && rateNumerator == 48000U &&
         rateDenominator == 1U &&
         (expectedChannels == 1U || expectedChannels == 2U) &&
         channels == expectedChannels;
}

static inline int lf_host_profile_audio_is_supported(
    const lf_profile *profile, uint32_t expectedChannels) {
  return profile != NULL &&
         lf_host_audio_tuple_is_supported(
             profile->audio_encoding, profile->audio_layout,
             profile->audio_rate_numerator, profile->audio_rate_denominator,
             profile->audio_channels, expectedChannels);
}

static inline int lf_host_result_audio_is_supported(
    const lf_run_result *result, uint32_t expectedChannels) {
  return result != NULL &&
         lf_host_audio_tuple_is_supported(
             result->audio_encoding, result->audio_layout,
             result->audio_rate_numerator, result->audio_rate_denominator,
             result->audio_channels, expectedChannels);
}

#endif
