/* SPDX-License-Identifier: Apache-2.0 */
#ifndef LIBFUTURO_TESTS_NESTURBATOR_INPUT_FIXTURE_H
#define LIBFUTURO_TESTS_NESTURBATOR_INPUT_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

/* Project-authored iNES 1 MMC1 image for the control test. The 6502 program
   disables rendering, starts pulse channel 1 at constant volume, reads the
   controller port as a strobed shift register, folds the pressed buttons into
   the backdrop palette index and loops. No commercial bytes are involved. */
#define LF_NESTURBATOR_INPUT_FIXTURE_PRG_BANKS 2U
#define LF_NESTURBATOR_INPUT_FIXTURE_CHR_BANKS 1U
#define LF_NESTURBATOR_INPUT_FIXTURE_HEADER_BYTES 16U
#define LF_NESTURBATOR_INPUT_FIXTURE_PRG_BYTES (32U * 1024U)
#define LF_NESTURBATOR_INPUT_FIXTURE_CHR_BYTES (8U * 1024U)
#define LF_NESTURBATOR_INPUT_FIXTURE_TOTAL_BYTES \
  (LF_NESTURBATOR_INPUT_FIXTURE_HEADER_BYTES + \
   LF_NESTURBATOR_INPUT_FIXTURE_PRG_BYTES + \
   LF_NESTURBATOR_INPUT_FIXTURE_CHR_BYTES)

static const uint8_t lf_nesturbator_input_fixture_program[] = {
    0x78U,                   /* SEI */
    0xD8U,                   /* CLD */
    0xA9U, 0x00U,             /* LDA #$00 */
    0x8DU, 0x00U, 0x20U,      /* STA $2000: disable NMI */
    0x8DU, 0x01U, 0x20U,      /* STA $2001: disable rendering */
    0xA9U, 0x40U,             /* LDA #$40 */
    0x8DU, 0x17U, 0x40U,      /* STA $4017: APU frame IRQ off */
    0xA9U, 0x01U,             /* LDA #$01 */
    0x8DU, 0x15U, 0x40U,      /* STA $4015: pulse channel 1 on */
    0xA9U, 0xBFU,             /* LDA #$BF */
    0x8DU, 0x00U, 0x40U,      /* STA $4000: duty 2, halt, constant vol 15 */
    0xA9U, 0x08U,             /* LDA #$08 */
    0x8DU, 0x01U, 0x40U,      /* STA $4001: sweep disabled */
    0xA9U, 0xFFU,             /* LDA #$FF */
    0x8DU, 0x02U, 0x40U,      /* STA $4002: timer low */
    0xA9U, 0x08U,             /* LDA #$08 */
    0x8DU, 0x03U, 0x40U,      /* STA $4003: timer high and length */
    0xA9U, 0x3FU,             /* LDA #$3F */
    0x8DU, 0x06U, 0x20U,      /* STA $2006: palette high */
    0xA9U, 0x01U,             /* LDA #$01 */
    0x8DU, 0x06U, 0x20U,      /* STA $2006: palette low */
    0xA2U, 0x01U,             /* LDX #$01 */
    0xA0U, 0x09U,             /* LDY #$09 */
    0x8EU, 0x07U, 0x20U,      /* palette: STX $2007 */
    0xE8U,                   /* INX */
    0x88U,                   /* DEY */
    0xD0U, 0xF9U,             /* BNE palette */
    0xA9U, 0x01U,             /* loop: LDA #$01 */
    0x8DU, 0x16U, 0x40U,      /* STA $4016: strobe high */
    0xA9U, 0x00U,             /* LDA #$00 */
    0x8DU, 0x16U, 0x40U,      /* STA $4016: strobe low */
    0xA2U, 0x00U,             /* LDX #$00: pressed count */
    0xA0U, 0x08U,             /* LDY #$08: bits to read */
    0xADU, 0x16U, 0x40U,      /* read: LDA $4016 */
    0x29U, 0x01U,             /* AND #$01 */
    0xF0U, 0x01U,             /* BEQ skip */
    0xE8U,                   /* INX */
    0x88U,                   /* skip: DEY */
    0xD0U, 0xF5U,             /* BNE read */
    0xE8U,                   /* INX: palette index 1..9 */
    0x8AU,                   /* TXA */
    0x48U,                   /* PHA */
    0xA9U, 0x3FU,             /* LDA #$3F */
    0x8DU, 0x06U, 0x20U,      /* STA $2006 */
    0xA9U, 0x00U,             /* LDA #$00 */
    0x8DU, 0x06U, 0x20U,      /* STA $2006 */
    0x68U,                   /* PLA */
    0x8DU, 0x07U, 0x20U,      /* STA $2007: backdrop = folded buttons */
    0x4CU, 0x3DU, 0x80U       /* JMP loop */
};

static inline size_t lf_build_nesturbator_input_fixture(uint8_t *destination,
                                                        size_t capacity) {
  static const uint16_t reset_vector = UINT16_C(0x8000);
  const size_t header_bytes =
      (size_t)LF_NESTURBATOR_INPUT_FIXTURE_HEADER_BYTES;
  const size_t prg_bytes = (size_t)LF_NESTURBATOR_INPUT_FIXTURE_PRG_BYTES;
  const size_t total_bytes =
      (size_t)LF_NESTURBATOR_INPUT_FIXTURE_TOTAL_BYTES;
  const size_t vector_offset = prg_bytes - 6U;
  size_t vector_index = 0U;
  if (destination == NULL || capacity < total_bytes ||
      sizeof(lf_nesturbator_input_fixture_program) > prg_bytes) {
    return 0U;
  }
  memset(destination, 0, total_bytes);
  destination[0] = (uint8_t)'N';
  destination[1] = (uint8_t)'E';
  destination[2] = (uint8_t)'S';
  destination[3] = 0x1AU;
  destination[4] = (uint8_t)LF_NESTURBATOR_INPUT_FIXTURE_PRG_BANKS;
  destination[5] = (uint8_t)LF_NESTURBATOR_INPUT_FIXTURE_CHR_BANKS;
  destination[6] = 0x10U; /* MMC1 mapper 1, no battery. */
  destination[7] = 0U;    /* Mapper high bits, format flags, reserved bits. */
  memset(destination + header_bytes, 0xEA, prg_bytes);
  memcpy(destination + header_bytes, lf_nesturbator_input_fixture_program,
         sizeof(lf_nesturbator_input_fixture_program));
  for (vector_index = 0U; vector_index < 6U; vector_index += 2U) {
    const size_t offset = header_bytes + vector_offset + vector_index;
    destination[offset] = (uint8_t)(reset_vector & UINT16_C(0x00FF));
    destination[offset + 1U] =
        (uint8_t)((reset_vector >> 8U) & UINT16_C(0x00FF));
  }
  return total_bytes;
}

#endif
