#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_FIXTURE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LF_MUHTARI_FIXTURE_HEADER_BYTES 128U
#define LF_MUHTARI_FIXTURE_ROM_BYTES (16U * 1024U)
#define LF_MUHTARI_FIXTURE_TOTAL_BYTES \
  (LF_MUHTARI_FIXTURE_HEADER_BYTES + LF_MUHTARI_FIXTURE_ROM_BYTES)

/* Original 6502 code reads both one-button joystick fire inputs on each loop,
   selects a distinct background color for each input combination, and drives
   TIA channel 0 with a fixed tone. */
static const uint8_t lf_muhtari_fixture_program[] = {
    0x78U,                   /* SEI */
    0xD8U,                   /* CLD */
    0xA9U, 0x0FU,             /* LDA #$0F: full TIA channel-0 volume */
    0x85U, 0x19U,             /* STA AUDV0 */
    0xA9U, 0x04U,             /* LDA #$04: periodic TIA waveform */
    0x85U, 0x15U,             /* STA AUDC0 */
    0xA9U, 0x00U,             /* LDA #$00: fastest divider */
    0x85U, 0x17U,             /* STA AUDF0 */
    0xADU, 0x0CU, 0x00U,      /* loop: LDA INPT4 (port-0 fire) */
    0x30U, 0x0FU,             /* BMI port0-released */
    0xADU, 0x0DU, 0x00U,      /* LDA INPT5 (port-1 fire) */
    0x30U, 0x05U,             /* BMI port0-only */
    0xA9U, 0x44U,             /* LDA #$44: both pressed */
    0x4CU, 0x2EU, 0xC0U,      /* JMP store */
    0xA9U, 0x11U,             /* port0-only: LDA #$11 */
    0x4CU, 0x2EU, 0xC0U,      /* JMP store */
    0xADU, 0x0DU, 0x00U,      /* port0-released: LDA INPT5 */
    0x30U, 0x05U,             /* BMI neither-pressed */
    0xA9U, 0x22U,             /* LDA #$22: port 1 only */
    0x4CU, 0x2EU, 0xC0U,      /* JMP store */
    0xA9U, 0x33U,             /* neither-pressed: LDA #$33 */
    0x8DU, 0x20U, 0x00U,      /* store: STA MARIA BACKGRND */
    0x4CU, 0x0EU, 0xC0U      /* JMP loop */
};

/* Original A78-v1 image: one linear 16 KiB ROM, NTSC, two joystick ports,
   reset vector at $C000, and no external BIOS or firmware. */
static inline size_t lf_build_muhtari_fixture(uint8_t *destination,
                                               size_t capacity) {
  static const uint8_t magic[9] = {'A', 'T', 'A', 'R', 'I', '7', '8', '0', '0'};
  static const char title[] = "libfuturo input audio diagnostic";
  const size_t header_bytes = (size_t)LF_MUHTARI_FIXTURE_HEADER_BYTES;
  const size_t rom_bytes = (size_t)LF_MUHTARI_FIXTURE_ROM_BYTES;
  const size_t total_bytes = (size_t)LF_MUHTARI_FIXTURE_TOTAL_BYTES;
  const size_t vector_offset = rom_bytes - 6U;
  const uint16_t reset_vector = UINT16_C(0xC000);
  if (destination == NULL || capacity < total_bytes ||
      sizeof(lf_muhtari_fixture_program) > rom_bytes ||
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
  destination[55] = 5U; /* MUHTARI_PORT_JOYSTICK */
  destination[56] = 5U;
  memset(destination + header_bytes, 0xEA, rom_bytes);
  memcpy(destination + header_bytes, lf_muhtari_fixture_program,
         sizeof(lf_muhtari_fixture_program));
  for (size_t vector = 0U; vector < 6U; vector += 2U) {
    const size_t at = header_bytes + vector_offset + vector;
    destination[at] = (uint8_t)(reset_vector & UINT16_C(0x00FF));
    destination[at + 1U] = (uint8_t)(reset_vector >> 8U);
  }
  return total_bytes;
}

#endif
