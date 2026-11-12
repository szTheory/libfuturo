#include <libfuturo/libfuturo.h>

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int fail(const char *message) {
  (void)fprintf(stderr, "gabbaboy_disabled: %s\n", message);
  return EXIT_FAILURE;
}

int main(void) {
  lf_profile optional_profile = {.struct_size = sizeof(optional_profile)};
  lf_profile base_profile = {.struct_size = sizeof(base_profile)};
  lf_instance *optional_instance = NULL;
  lf_instance *base_instance = NULL;
  uint32_t supported = UINT32_MAX;

  if (lf_get_profile("gabbaboy-dmg-v1", NULL, &optional_profile) !=
          LF_INVALID_ARGUMENT ||
      optional_profile.profile_id != NULL ||
      lf_get_capability("gabbaboy-dmg-v1", NULL, LF_CAP_AUDIO, &supported) !=
          LF_INVALID_ARGUMENT ||
      supported != 0U ||
      lf_create("gabbaboy-dmg-v1", NULL, &optional_instance) !=
          LF_INVALID_ARGUMENT ||
      optional_instance != NULL) {
    (void)lf_destroy(&optional_instance);
    return fail("default installed package exposed the optional profile");
  }

  if (lf_get_profile("nesturbator-ntsc-v1", NULL, &base_profile) != LF_OK ||
      base_profile.profile_id == NULL ||
      strcmp(base_profile.profile_id, "nesturbator-ntsc-v1") != 0 ||
      lf_create("nesturbator-ntsc-v1", NULL, &base_instance) != LF_OK ||
      base_instance == NULL) {
    (void)lf_destroy(&base_instance);
    return fail("base installed profile is not usable");
  }
  if (lf_destroy(&base_instance) != LF_OK || base_instance != NULL) {
    return fail("base installed instance was not released");
  }

  (void)puts("gabbaboy_disabled: unknown-profile=explicit base-profile=usable result=pass");
  return EXIT_SUCCESS;
}
