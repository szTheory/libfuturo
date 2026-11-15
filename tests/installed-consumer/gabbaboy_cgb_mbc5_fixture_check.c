#include <stdio.h>
#include <stdlib.h>

#include "gabbaboy_cgb_mbc5_fixture.h"

static int fixture_header_is_exact(const uint8_t *rom, size_t size) {
  uint8_t checksum = 0U;
  if (rom == NULL || size != LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES ||
      rom[0x0143U] != 0x80U || rom[0x0147U] != 0x1BU ||
      rom[0x0148U] != 0x00U || rom[0x0149U] != 0x02U) {
    return 0;
  }
  for (size_t index = 0x0134U; index <= 0x014CU; ++index) {
    checksum = (uint8_t)(checksum - rom[index] - 1U);
  }
  return checksum == rom[0x014DU];
}

int main(int argc, char **argv) {
  uint8_t rom[LF_GABBABOY_CGB_MBC5_FIXTURE_ROM_BYTES];
  if (argc != 2 || argv[1] == NULL || argv[1][0] == '\0' ||
      lf_build_gabbaboy_cgb_mbc5_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !fixture_header_is_exact(rom, sizeof(rom))) {
    (void)fprintf(stderr, "gabbaboy_cgb_mbc5_fixture: invalid fixture/header\n");
    return EXIT_FAILURE;
  }
  FILE *output = fopen(argv[1], "wb");
  if (output == NULL) {
    (void)fprintf(stderr, "gabbaboy_cgb_mbc5_fixture: could not create output\n");
    return EXIT_FAILURE;
  }
  const size_t written = fwrite(rom, 1U, sizeof(rom), output);
  const int close_status = fclose(output);
  if (written != sizeof(rom) || close_status != 0) {
    (void)fprintf(stderr, "gabbaboy_cgb_mbc5_fixture: short write\n");
    return EXIT_FAILURE;
  }
  (void)printf("gabbaboy_cgb_mbc5_fixture: bytes=%zu header=80/1B/00/02 checksum=valid result=pass\n",
               sizeof(rom));
  return EXIT_SUCCESS;
}
