#include <libfuturo/libfuturo.h>

#include <stdio.h>

int main(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  const lf_status status = lf_get_profile("muhtari-ntsc-v1", &profile);

  puts("TAP version 13");
  puts("1..1");
  if (status != LF_OK) {
    printf("not ok 1 - Muhtari profile query succeeds (status %d)\n",
           (int)status);
    return 1;
  }

  puts("ok 1 - Muhtari profile query succeeds");
  return 0;
}
