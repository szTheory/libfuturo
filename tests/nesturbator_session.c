#include <stdio.h>

#include <libfuturo/libfuturo.h>

int main(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  const lf_status status = lf_get_profile("nesturbator-ntsc-v1", &profile);

  if (status != LF_OK) {
    (void)fprintf(stderr,
                  "nesturbator_session: real profile query expected status=%d actual=%d\n",
                  (int)LF_OK, (int)status);
    return 1;
  }

  (void)printf("nesturbator_session: real profile is available\n");
  return 0;
}
