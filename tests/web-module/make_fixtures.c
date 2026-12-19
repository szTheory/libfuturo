/* SPDX-License-Identifier: Apache-2.0
 * Writes the project-generated 7800 and NES test cartridges into a directory. */
#include <stdio.h>
#include <string.h>

#include "muhtari_difficulty_fixture.h"
#include "muhtari_fixture.h"
#include "muhtari_pause_fixture.h"
#include "muhtari_reset_fixture.h"
#include "muhtari_select_fixture.h"
#include "muhtari_two_button_fixture.h"
#include "nesturbator_input_fixture.h"
#include "nesturbator_save_fixture.h"

typedef size_t (*build_fn)(uint8_t *destination, size_t capacity);

static int write_image(const char *directory, const char *name,
                       const uint8_t *image, size_t bytes) {
  char path[4096];
  const int length = snprintf(path, sizeof(path), "%s/%s", directory, name);
  FILE *file = NULL;
  int written = 0;
  if (bytes == 0U || length < 0 || (size_t)length >= sizeof(path)) {
    return 0;
  }
  file = fopen(path, "wb");
  if (file == NULL) {
    return 0;
  }
  written = fwrite(image, 1U, bytes, file) == bytes;
  return fclose(file) == 0 && written;
}

static int write_fixture(const char *directory, const char *name,
                         build_fn build) {
  static uint8_t image[64U * 1024U];
  const size_t bytes = build(image, sizeof(image));
  return write_image(directory, name, image, bytes);
}

/* Rewrites the iNES 1 header as NES 2.0: mapper 1 and 8 KiB of battery-backed
   PRG-NVRAM in byte 10's high nibble. Byte 15 is the default expansion device. */
static void nes2_header(uint8_t *image) {
  image[7] = 0x08U;  /* NES 2.0 identifier in bits 2-3. */
  image[8] = 0x00U;  /* Mapper high nibble and submapper. */
  image[9] = 0x00U;  /* PRG/CHR size high nibbles. */
  image[10] = 0x70U; /* PRG-NVRAM 64 << 7 = 8 KiB; no work RAM. */
  image[11] = 0x00U; /* No CHR-RAM or CHR-NVRAM: the image has 8 KiB of CHR ROM. */
  image[12] = 0x00U; /* NTSC. */
  image[13] = 0x00U; /* No Vs. System. */
  image[14] = 0x00U; /* No miscellaneous ROMs. */
  image[15] = 0x01U; /* Non-zero default expansion device. */
}

int main(int argc, char **argv) {
  static uint8_t base[64U * 1024U];
  static uint8_t image[64U * 1024U];
  static uint8_t a78_input[64U * 1024U];
  size_t base_bytes = 0U;
  size_t bytes = 0U;
  size_t input_bytes = 0U;
  int ok = 1;
  if (argc != 2) {
    fputs("usage: make_fixtures <directory>\n", stderr);
    return 2;
  }
  input_bytes = lf_build_muhtari_fixture(a78_input, sizeof(a78_input));
  ok = input_bytes != 0U &&
       write_image(argv[1], "input.a78", a78_input, input_bytes) &&
       write_fixture(argv[1], "two-button.a78",
                     lf_build_muhtari_two_button_fixture) &&
       write_fixture(argv[1], "reset.a78", lf_build_muhtari_reset_fixture) &&
       write_fixture(argv[1], "select.a78", lf_build_muhtari_select_fixture) &&
       write_fixture(argv[1], "pause.a78", lf_build_muhtari_pause_fixture) &&
       write_fixture(argv[1], "difficultya.a78",
                     lf_build_muhtari_difficulty_fixture);

  if (input_bytes != 0U) {
    /* The input image with the A78 TV byte's PAL bit set. */
    memcpy(image, a78_input, input_bytes);
    image[57] = (uint8_t)(image[57] | 0x01U);
    ok = ok && write_image(argv[1], "pal.a78", image, input_bytes);

    /* A headerless 7800 image: the 16 KiB ROM body with a valid $FFF8-$FFFF
       footer and no ATARI7800 magic. The core's footer test classifies it as
       a 16 KiB linear 7800 cartridge. */
    const size_t body_bytes = input_bytes - 128U;
    memcpy(image, a78_input + 128U, body_bytes);
    image[body_bytes - 8U] = 0xF0U; /* $FFF8: high nibble F */
    image[body_bytes - 7U] = 0xC3U; /* $FFF9: start page $C0, low nibble 3 */
    image[body_bytes - 6U] = 0x00U; /* NMI vector low */
    image[body_bytes - 5U] = 0xC0U; /* NMI vector high */
    image[body_bytes - 4U] = 0x00U; /* reset vector low ($C000) */
    image[body_bytes - 3U] = 0xC0U; /* reset vector high */
    image[body_bytes - 2U] = 0x00U; /* IRQ vector low */
    image[body_bytes - 1U] = 0xC0U; /* IRQ vector high */
    ok = ok && write_image(argv[1], "headerless.bin", image, body_bytes);
  }

  base_bytes = lf_build_nesturbator_save_fixture(base, sizeof(base));
  if (base_bytes == 0U) {
    return 1;
  }
  ok = ok && write_image(argv[1], "battery.nes", base, base_bytes);

  memcpy(image, base, base_bytes);
  nes2_header(image);
  ok = ok && write_image(argv[1], "nes2-byte15.nes", image, base_bytes);

  memcpy(image, base, base_bytes);
  image[9] = 0x01U; /* iNES 1 byte 9 bit 0: PAL. */
  ok = ok && write_image(argv[1], "pal.nes", image, base_bytes);

  memcpy(image, base, base_bytes);
  nes2_header(image);
  image[12] = 0x02U; /* NES 2.0 byte 12 bits 0-1: PAL. */
  ok = ok && write_image(argv[1], "pal-nes2.nes", image, base_bytes);

  memcpy(image, base, base_bytes);
  image[6] = (uint8_t)((image[6] & 0xF0U) | 0x05U); /* Mapper 5. */
  ok = ok && write_image(argv[1], "unsupported.nes", image, base_bytes);

  bytes = lf_build_nesturbator_input_fixture(image, sizeof(image));
  ok = ok && bytes != 0U && write_image(argv[1], "input.nes", image, bytes);
  return ok ? 0 : 1;
}
