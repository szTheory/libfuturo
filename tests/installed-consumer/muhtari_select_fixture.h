#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_SELECT_FIXTURE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_SELECT_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LF_MUHTARI_SELECT_FIXTURE_HEADER_BYTES 128U
#define LF_MUHTARI_SELECT_FIXTURE_ROM_BYTES (16U * 1024U)
#define LF_MUHTARI_SELECT_FIXTURE_TOTAL_BYTES \
  (LF_MUHTARI_SELECT_FIXTURE_HEADER_BYTES + LF_MUHTARI_SELECT_FIXTURE_ROM_BYTES)
#define LF_MUHTARI_SELECT_VIDEO_WIDTH 320U
#define LF_MUHTARI_SELECT_VIDEO_HEIGHT 242U

/* The guest repeatedly reads SWCHB D1 ($0282 bit 1). It writes $62 to
   BACKGRND while Select is held low and $35 while the pin is released. */
static const uint8_t lf_muhtari_select_fixture_program[] = {
    0x78U,                         /* SEI */
    0xD8U,                         /* CLD */
    0xADU, 0x82U, 0x02U,           /* loop: LDA $0282 (SWCHB) */
    0x29U, 0x02U,                  /* AND #$02 (Select D1) */
    0xD0U, 0x04U,                  /* BNE released */
    0xA9U, 0x62U,                  /* LDA #$62 (asserted marker) */
    0xD0U, 0x02U,                  /* BNE store */
    0xA9U, 0x35U,                  /* released: LDA #$35 */
    0x8DU, 0x20U, 0x00U,           /* store: STA BACKGRND */
    0x4CU, 0x02U, 0xC0U            /* JMP loop */
};

/* Project-authored A78-v1 linear cartridge. The caller supplies its own
   memory; the core's no-BIOS fast-boot path starts at $C000. */
static inline size_t lf_build_muhtari_select_fixture(uint8_t *destination,
                                                      size_t capacity) {
  static const uint8_t magic[9] = {'A', 'T', 'A', 'R', 'I', '7', '8', '0', '0'};
  static const char title[] = "libfuturo Select D1";
  const size_t header_bytes =
      (size_t)LF_MUHTARI_SELECT_FIXTURE_HEADER_BYTES;
  const size_t rom_bytes = (size_t)LF_MUHTARI_SELECT_FIXTURE_ROM_BYTES;
  const size_t total_bytes = (size_t)LF_MUHTARI_SELECT_FIXTURE_TOTAL_BYTES;
  const size_t vector_offset = rom_bytes - 6U;
  const uint16_t reset_vector = UINT16_C(0xC000);

  if (destination == NULL || capacity < total_bytes ||
      sizeof(lf_muhtari_select_fixture_program) > rom_bytes ||
      sizeof(title) > 33U) {
    return 0U;
  }

  memset(destination, 0, total_bytes);
  destination[0] = 1U;
  memcpy(destination + 1U, magic, sizeof(magic));
  memcpy(destination + 17U, title, sizeof(title) - 1U);
  destination[49] = (uint8_t)((rom_bytes >> 24U) & 0xFFU);
  destination[50] = (uint8_t)((rom_bytes >> 16U) & 0xFFU);
  destination[51] = (uint8_t)((rom_bytes >> 8U) & 0xFFU);
  destination[52] = (uint8_t)(rom_bytes & 0xFFU);
  destination[55] = 5U;
  destination[56] = 5U;
  memset(destination + header_bytes, 0xEA, rom_bytes);
  memcpy(destination + header_bytes, lf_muhtari_select_fixture_program,
         sizeof(lf_muhtari_select_fixture_program));
  for (size_t vector = 0U; vector < 6U; vector += 2U) {
    const size_t at = header_bytes + vector_offset + vector;
    destination[at] = (uint8_t)(reset_vector & UINT16_C(0x00FF));
    destination[at + 1U] = (uint8_t)(reset_vector >> 8U);
  }
  return total_bytes;
}

#endif
