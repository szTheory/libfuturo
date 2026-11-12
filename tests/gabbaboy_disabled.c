#include <libfuturo/libfuturo.h>

#include <stdio.h>
#include <stdlib.h>

static int fail(const char *message) {
  (void)fprintf(stderr, "gabbaboy_disabled: %s\n", message);
  return EXIT_FAILURE;
}

int main(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  uint32_t supported = 1U;

  if (lf_get_profile("gabbaboy-dmg-v1", NULL, &profile) !=
          LF_INVALID_ARGUMENT ||
      profile.profile_id != NULL || profile.core_id != NULL ||
      profile.build_id != NULL) {
    return fail("default build exposed the optional Gabbaboy profile");
  }
  if (lf_get_capability("gabbaboy-dmg-v1", NULL, LF_CAP_AUDIO,
                        &supported) != LF_INVALID_ARGUMENT ||
      supported != 0U) {
    return fail("default build exposed an optional Gabbaboy capability");
  }
  if (lf_create("gabbaboy-dmg-v1", NULL, &instance) != LF_INVALID_ARGUMENT ||
      instance != NULL) {
    (void)lf_destroy(&instance);
    return fail("default build created an optional Gabbaboy instance");
  }

  (void)puts("gabbaboy_disabled: profile=unavailable result=pass");
  return EXIT_SUCCESS;
}
