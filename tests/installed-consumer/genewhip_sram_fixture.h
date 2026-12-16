#ifndef LIBFUTURO_GENEWHIP_SRAM_FIXTURE_H
#define LIBFUTURO_GENEWHIP_SRAM_FIXTURE_H

#include "genewhip_fixture.h"

#define LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES ((size_t)2048U)
#define LF_GENEWHIP_SRAM_ADDRESS UINT32_C(0x00200000)
#define LF_GENEWHIP_SRAM_OLD_WORD UINT32_C(0x00ff1000)
#define LF_GENEWHIP_SRAM_NEW_WORD UINT32_C(0x00ff1002)

/* Original 68000 program: it enables the documented 8 KiB window, increments
 * its first big-endian word once, records old/new values in work RAM, and
 * renders the new value as backdrop plus the old value in one map tile. */
static size_t lf_build_genewhip_sram_fixture(uint8_t *destination,
                                            size_t capacity) {
  lf_genewhip_fixture_emitter emitter = {0};
  if (destination == NULL || capacity < LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES) {
    return 0U;
  }
  memset(destination, 0, capacity);
  destination[0] = UINT8_C(0x00);
  destination[1] = UINT8_C(0xff);
  destination[2] = UINT8_C(0xff);
  destination[3] = UINT8_C(0x00); /* SSP = 0x00ffff00 */
  destination[4] = UINT8_C(0x00);
  destination[5] = UINT8_C(0x00);
  destination[6] = UINT8_C(0x02);
  destination[7] = UINT8_C(0x00); /* PC = 0x00000200 */
  emitter.bytes = destination;
  emitter.capacity = capacity;
  emitter.used = LF_GENEWHIP_FIXTURE_ENTRY_OFFSET;

  lf_genewhip_fixture_emit_vdp_register(&emitter, 0U, UINT8_C(0x04));
  lf_genewhip_fixture_emit_vdp_register(&emitter, 1U, UINT8_C(0x04));
  lf_genewhip_fixture_emit_vdp_register(&emitter, 2U, UINT8_C(0x30));
  lf_genewhip_fixture_emit_vdp_register(&emitter, 5U, UINT8_C(0x00));
  lf_genewhip_fixture_emit_vdp_register(&emitter, 7U, UINT8_C(0x02));
  lf_genewhip_fixture_emit_vdp_register(&emitter, 12U, UINT8_C(0x81));
  lf_genewhip_fixture_emit_vdp_register(&emitter, 13U, UINT8_C(0x00));
  lf_genewhip_fixture_emit_vdp_register(&emitter, 15U, UINT8_C(0x02));

  lf_genewhip_fixture_moveq(&emitter, 0U, UINT8_C(0x01));
  lf_genewhip_fixture_move_b_dn_abs(&emitter, 0U, UINT32_C(0x00a130f1));
  lf_genewhip_fixture_emit16(&emitter, UINT16_C(0x3039)); /* MOVE.W (abs).L,D0 */
  lf_genewhip_fixture_emit32(&emitter, LF_GENEWHIP_SRAM_ADDRESS);
  lf_genewhip_fixture_move_w_dn_abs(&emitter, 0U,
                                    LF_GENEWHIP_SRAM_OLD_WORD);
  lf_genewhip_fixture_emit16(&emitter, UINT16_C(0x5240)); /* ADDQ.W #1,D0 */
  lf_genewhip_fixture_move_w_dn_abs(&emitter, 0U,
                                    LF_GENEWHIP_SRAM_NEW_WORD);
  lf_genewhip_fixture_move_w_dn_abs(&emitter, 0U,
                                    LF_GENEWHIP_SRAM_ADDRESS);

  lf_genewhip_fixture_emit_cram_address(&emitter, UINT16_C(4));
  lf_genewhip_fixture_emit16(&emitter, UINT16_C(0x3039)); /* MOVE.W (abs).L,D0 */
  lf_genewhip_fixture_emit32(&emitter, LF_GENEWHIP_SRAM_NEW_WORD);
  lf_genewhip_fixture_emit16(&emitter, UINT16_C(0xd040)); /* ADD.W D0,D0 */
  lf_genewhip_fixture_move_w_dn_abs(&emitter, 0U, UINT32_C(0x00c00000));

  lf_genewhip_fixture_emit_cram_address(&emitter, UINT16_C(2));
  lf_genewhip_fixture_emit16(&emitter, UINT16_C(0x3039)); /* MOVE.W (abs).L,D0 */
  lf_genewhip_fixture_emit32(&emitter, LF_GENEWHIP_SRAM_OLD_WORD);
  lf_genewhip_fixture_emit16(&emitter, UINT16_C(0xd040)); /* ADD.W D0,D0 */
  lf_genewhip_fixture_move_w_dn_abs(&emitter, 0U, UINT32_C(0x00c00000));

  lf_genewhip_fixture_emit_vram_address(&emitter, UINT16_C(0x0020));
  for (size_t row = 0U; row < 8U; ++row) {
    lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0xaaaa),
                                        UINT32_C(0x00c00000));
    for (size_t plane = 1U; plane < 4U; ++plane) {
      lf_genewhip_fixture_move_w_imm_abs(&emitter, 0U,
                                          UINT32_C(0x00c00000));
    }
  }
  /* Plane A uses tile 1 at its top-left cell; its indexed pixels use palette
   * color 1 for the old value, while the backdrop uses color 2 for the new. */
  lf_genewhip_fixture_emit_vram_address(&emitter, UINT16_C(0xc000));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x0001),
                                      UINT32_C(0x00c00000));
  lf_genewhip_fixture_emit_vram_address(&emitter, UINT16_C(0x0000));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x00f0),
                                      UINT32_C(0x00c00000));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x0001),
                                      UINT32_C(0x00c00000));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x0001),
                                      UINT32_C(0x00c00000));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x0081),
                                      UINT32_C(0x00c00000));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x00f0),
                                      UINT32_C(0x00c00000));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x0000),
                                      UINT32_C(0x00c00000));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x0001),
                                      UINT32_C(0x00c00000));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x0179),
                                      UINT32_C(0x00c00000));

  lf_genewhip_fixture_emit_vdp_register(&emitter, 1U, UINT8_C(0x44));
  lf_genewhip_fixture_emit16(&emitter, UINT16_C(0x60fe)); /* BRA.S self */

  if (emitter.failed != 0 ||
      emitter.used > LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES) {
    return 0U;
  }
  return LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES;
}

#endif
