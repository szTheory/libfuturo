#include <libfuturo/libfuturo.h>

#include <stdio.h>
#include <string.h>

#ifndef EXPECTED_PROFILE_ID
#error "The installed package must provide the expected profile identity"
#endif
#ifndef EXPECTED_CONFIGURATION_ID
#error "The installed package must provide the expected configuration identity"
#endif
#ifndef EXPECTED_CORE_BUILD_ID
#error "The installed package must provide the expected core build identity"
#endif
#ifndef EXPECTED_LIBFUTURO_BUILD_ID
#error "The installed package must provide the expected LibFuturo build identity"
#endif
#ifndef EXPECTED_FIXTURE_SHA256
#error "The installed package must carry fixture digest metadata"
#endif

static int positive_identity(void) {
  lf_profile profile = {.struct_size = sizeof(lf_profile)};
  lf_instance *instance = NULL;
  const lf_status status =
      lf_get_profile(EXPECTED_PROFILE_ID, EXPECTED_CONFIGURATION_ID, &profile);
  if (status != LF_OK || profile.profile_id == NULL || profile.core_id == NULL ||
      profile.build_id == NULL || profile.effective_configuration_id == NULL ||
      strcmp(profile.profile_id, EXPECTED_PROFILE_ID) != 0 ||
      strcmp(profile.core_id, "muhtari") != 0 ||
      strcmp(profile.build_id, EXPECTED_CORE_BUILD_ID) != 0 ||
      profile.api_revision != 8U || profile.behavior_revision != 6U ||
      strcmp(profile.effective_configuration_id,
             EXPECTED_CONFIGURATION_ID) != 0) {
    return 0;
  }

  if (lf_create(EXPECTED_PROFILE_ID, NULL, &instance) != LF_OK ||
      instance == NULL) {
    return 0;
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return 0;
  }

  printf("LFWEB_RESULT {\"scenario\":\"positive\",\"result\":\"pass\",\"profile\":\"%s\",\"core\":\"%s\",\"core_build\":\"%s\",\"api\":%u,\"abi\":1,\"behavior\":%u,\"configuration\":\"%s\",\"libfuturo_build\":\"%s\",\"instance_created\":true,\"instance_destroyed\":true,\"load_called\":false}\n",
         profile.profile_id, profile.core_id, profile.build_id,
         profile.api_revision, profile.behavior_revision,
         profile.effective_configuration_id, EXPECTED_LIBFUTURO_BUILD_ID);
  return fflush(stdout) == 0;
}

static int mismatch_refused_before_content(void) {
  lf_profile profile = {.struct_size = sizeof(lf_profile)};
  const lf_status status = lf_get_profile(
      EXPECTED_PROFILE_ID, "muhtari-ntsc-battery-diagnostic-mismatch", &profile);
  if (status != LF_UNSUPPORTED) {
    return 0;
  }

  /* This consumer intentionally has no lf_load call or content-byte access. */
  printf("LFWEB_RESULT {\"scenario\":\"mismatch\",\"result\":\"pass\",\"status\":%u,\"load_called\":false,\"content_accessed\":false}\n",
         (unsigned int)status);
  return fflush(stdout) == 0;
}

int main(void) {
  if (!positive_identity() || !mismatch_refused_before_content()) {
    (void)fprintf(stderr, "libfuturo web consumer: identity scenario failed\n");
    return 1;
  }
  return 0;
}
