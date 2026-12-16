#include <libfuturo/libfuturo.h>

#if defined(VERIFY_TWENTYSIXHUNDO)
#include <twentysixhundo/twentysixhundo.h>
_Static_assert(TWX_API_VERSION == 1u, "Atari API mismatch");
_Static_assert(TWX_SNAPSHOT_FORMAT_VERSION == 4u, "Atari snapshot mismatch");
#endif

#if defined(VERIFY_COLECOLOCO)
#include <colecoloco.h>
_Static_assert(CV_VERSION_MAJOR == 0 && CV_VERSION_MINOR == 6 &&
                   CV_VERSION_PATCH == 0,
               "ColecoLoco version mismatch");
_Static_assert(CV_STATE_SCHEMA_VERSION == 1, "ColecoLoco state mismatch");
#endif

int main(void) {
  lf_instance *instance = 0;
  if (lf_create("synthetic-v1", 0, &instance) != LF_OK ||
      lf_destroy(&instance) != LF_OK) {
    return 1;
  }

#if defined(VERIFY_TWENTYSIXHUNDO)
  twx_machine *atari = 0;
  if (twx_machine_create(TWX_PROFILE_NTSC_COLOR, &atari) != TWX_OK) {
    return 2;
  }
  twx_machine_destroy(atari);
#endif

#if defined(VERIFY_COLECOLOCO)
  const cv_machine_config config = {
      .profile = CV_PROFILE_BASE_NTSC,
      .boot_route = CV_BOOT_ORIGINAL_DIAGNOSTIC_SHIM,
  };
  cv_machine *coleco = 0;
  if (cv_machine_create(&config, &coleco) != CV_STATUS_OK) {
    return 3;
  }
  cv_machine_destroy(coleco);
#endif
  return 0;
}
