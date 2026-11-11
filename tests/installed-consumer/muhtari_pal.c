#include <libfuturo/libfuturo.h>

#include <stdio.h>
#include <string.h>

static int fail(const char *message) {
  (void)fprintf(stderr, "muhtari_api8_pal_profile: %s failed\n", message);
  return 1;
}

static int has_pal_profile(const char *configuration_id) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  const lf_status status = lf_get_profile("muhtari-pal-v1", configuration_id,
                                           &profile);
  if (status != LF_OK) {
    (void)fprintf(stderr,
                  "muhtari_api8_pal_profile: PAL profile lookup status=%d\n",
                  (int)status);
    return 0;
  }
  return profile.profile_id != NULL &&
         strcmp(profile.profile_id, "muhtari-pal-v1") == 0 &&
         profile.core_id != NULL && strcmp(profile.core_id, "muhtari") == 0 &&
         profile.build_id != NULL &&
         strcmp(profile.build_id,
                "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a") == 0 &&
         profile.api_revision == 8U && profile.video_format == LF_VIDEO_INDEX8 &&
         profile.video_width == 320U && profile.video_height == 292U &&
         profile.video_bytes_per_pixel == 1U &&
         profile.frame_rate_numerator == 3546894U &&
         profile.frame_rate_denominator == 71051U &&
         profile.audio_encoding == LF_AUDIO_S16_NATIVE &&
         profile.audio_layout == LF_AUDIO_INTERLEAVED &&
         profile.audio_rate_numerator == 48000U &&
         profile.audio_rate_denominator == 1U && profile.audio_channels == 1U &&
         profile.max_audio_samples_per_call == 962U &&
         profile.effective_configuration_id != NULL &&
         strcmp(profile.effective_configuration_id,
                "muhtari-pal-joystick-default") == 0;
}

int main(void) {
  static const char k_pal_profile[] = "muhtari-pal-v1";
  static const char k_pal_configuration[] = "muhtari-pal-joystick-default";
  static const char k_ntsc_profile[] = "muhtari-ntsc-v2";
  static const char k_ntsc_configuration[] = "muhtari-ntsc-joystick-default";
  lf_profile ntsc_default = {.struct_size = sizeof(ntsc_default)};
  lf_profile ntsc_named = {.struct_size = sizeof(ntsc_named)};
  lf_instance *instance = NULL;
  uint32_t supported = 0U;

  if (!has_pal_profile(NULL) || !has_pal_profile(k_pal_configuration)) {
    return fail("PAL metadata and default selectors");
  }
  if (lf_get_profile(k_pal_profile, k_ntsc_configuration,
                     &(lf_profile){.struct_size = sizeof(lf_profile)}) !=
      LF_UNSUPPORTED) {
    return fail("cross-profile configuration refusal");
  }
  if (lf_get_profile(k_ntsc_profile, NULL, &ntsc_default) != LF_OK ||
      lf_get_profile(k_ntsc_profile, k_ntsc_configuration, &ntsc_named) !=
          LF_OK ||
      strcmp(ntsc_default.profile_id, k_ntsc_profile) != 0 ||
      strcmp(ntsc_named.profile_id, k_ntsc_profile) != 0 ||
      strcmp(ntsc_default.effective_configuration_id, k_ntsc_configuration) !=
          0 ||
      ntsc_default.video_height != 242U ||
      ntsc_default.frame_rate_numerator != 39375000U ||
      ntsc_default.frame_rate_denominator != 656711U ||
      ntsc_default.max_audio_samples_per_call != 801U) {
    return fail("API 8 NTSC default identity");
  }
  if (lf_get_capability(k_pal_profile, k_pal_configuration,
                        LF_CAP_LOGICAL_INPUT, &supported) != LF_OK ||
      supported != 1U) {
    return fail("PAL logical input capability");
  }
  supported = 1U;
  if (lf_get_capability(k_pal_profile, k_pal_configuration, LF_CAP_SNAPSHOT,
                        &supported) != LF_UNSUPPORTED ||
      supported != 0U) {
    return fail("PAL snapshot remains unsupported");
  }
  if (lf_create(k_pal_profile, NULL, &instance) != LF_OK || instance == NULL) {
    return fail("PAL instance creation");
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail("PAL instance destruction");
  }

  (void)printf("muhtari_api8_pal_profile: profile=%s configuration=%s "
               "geometry=320x292 fps=3546894/71051 audio=48000/1x1 "
               "capacity=962 ntsc=%s result=pass\n",
               k_pal_profile, k_pal_configuration, k_ntsc_profile);
  return 0;
}
