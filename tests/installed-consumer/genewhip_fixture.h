#ifndef LIBFUTURO_GENEWHIP_FIXTURE_H
#define LIBFUTURO_GENEWHIP_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LF_GENEWHIP_FIXTURE_ROM_BYTES ((size_t)2048U)
#define LF_GENEWHIP_FIXTURE_ENTRY_OFFSET ((size_t)0x0200U)
#define LF_GENEWHIP_FIXTURE_PAD0_OBSERVATION ((uint32_t)0x00ff0000U)
#define LF_GENEWHIP_FIXTURE_PAD1_OBSERVATION ((uint32_t)0x00ff0001U)
#define LF_GENEWHIP_FIXTURE_PAD0_TH_LOW ((uint32_t)0x00ff0002U)
#define LF_GENEWHIP_FIXTURE_PAD1_TH_LOW ((uint32_t)0x00ff0003U)
#define LF_GENEWHIP_FIXTURE_HALT_ENTRY_OFFSET ((size_t)0x0200U)

typedef struct lf_genewhip_fixture_emitter {
  uint8_t *bytes;
  size_t capacity;
  size_t used;
  int failed;
} lf_genewhip_fixture_emitter;

static void lf_genewhip_fixture_emit8(lf_genewhip_fixture_emitter *emitter,
                                      uint8_t value) {
  if (emitter == NULL || emitter->failed != 0 ||
      emitter->used >= emitter->capacity) {
    if (emitter != NULL) {
      emitter->failed = 1;
    }
    return;
  }
  emitter->bytes[emitter->used++] = value;
}

static void lf_genewhip_fixture_emit16(lf_genewhip_fixture_emitter *emitter,
                                       uint16_t value) {
  lf_genewhip_fixture_emit8(emitter, (uint8_t)(value >> 8U));
  lf_genewhip_fixture_emit8(emitter, (uint8_t)(value & UINT16_C(0x00ff)));
}

static void lf_genewhip_fixture_emit32(lf_genewhip_fixture_emitter *emitter,
                                       uint32_t value) {
  lf_genewhip_fixture_emit16(emitter, (uint16_t)(value >> 16U));
  lf_genewhip_fixture_emit16(emitter,
                             (uint16_t)(value & UINT32_C(0x0000ffff)));
}

static void lf_genewhip_fixture_patch16(lf_genewhip_fixture_emitter *emitter,
                                        size_t offset, uint16_t value) {
  if (emitter == NULL || offset > emitter->capacity ||
      emitter->capacity - offset < 2U) {
    if (emitter != NULL) {
      emitter->failed = 1;
    }
    return;
  }
  emitter->bytes[offset] = (uint8_t)(value >> 8U);
  emitter->bytes[offset + 1U] = (uint8_t)(value & UINT16_C(0x00ff));
}

static void lf_genewhip_fixture_move_w_imm_abs(
    lf_genewhip_fixture_emitter *emitter, uint16_t value,
    uint32_t address) {
  lf_genewhip_fixture_emit16(emitter, UINT16_C(0x33fc));
  lf_genewhip_fixture_emit16(emitter, value);
  lf_genewhip_fixture_emit32(emitter, address);
}

static void lf_genewhip_fixture_move_l_imm_abs(
    lf_genewhip_fixture_emitter *emitter, uint32_t value,
    uint32_t address) {
  lf_genewhip_fixture_emit16(emitter, UINT16_C(0x23fc));
  lf_genewhip_fixture_emit32(emitter, value);
  lf_genewhip_fixture_emit32(emitter, address);
}

static void lf_genewhip_fixture_moveq(
    lf_genewhip_fixture_emitter *emitter, uint16_t data_register,
    uint8_t value) {
  lf_genewhip_fixture_emit16(
      emitter, (uint16_t)(UINT16_C(0x7000) | (data_register << 9U) | value));
}

static void lf_genewhip_fixture_move_b_dn_abs(
    lf_genewhip_fixture_emitter *emitter, uint16_t data_register,
    uint32_t address) {
  lf_genewhip_fixture_emit16(
      emitter, (uint16_t)(UINT16_C(0x13c0) | data_register));
  lf_genewhip_fixture_emit32(emitter, address);
}

static void lf_genewhip_fixture_move_b_abs_dn(
    lf_genewhip_fixture_emitter *emitter, uint32_t address,
    uint16_t data_register) {
  lf_genewhip_fixture_emit16(
      emitter, (uint16_t)(UINT16_C(0x1039) | (data_register << 9U)));
  lf_genewhip_fixture_emit32(emitter, address);
}

static void lf_genewhip_fixture_move_w_dn_abs(
    lf_genewhip_fixture_emitter *emitter, uint16_t data_register,
    uint32_t address) {
  lf_genewhip_fixture_emit16(
      emitter, (uint16_t)(UINT16_C(0x33c0) | data_register));
  lf_genewhip_fixture_emit32(emitter, address);
}

static void lf_genewhip_fixture_emit_vdp_register(
    lf_genewhip_fixture_emitter *emitter, uint8_t reg, uint8_t value) {
  const uint16_t command = (uint16_t)(UINT16_C(0x8000) |
                                      ((uint16_t)reg << 8U) | value);
  lf_genewhip_fixture_move_w_imm_abs(emitter, command,
                                      UINT32_C(0x00c00004));
}

static void lf_genewhip_fixture_emit_vram_address(
    lf_genewhip_fixture_emitter *emitter, uint16_t address) {
  const uint16_t first = (uint16_t)(UINT16_C(0x4000) |
                                    (address & UINT16_C(0x3fff)));
  const uint16_t second = (uint16_t)((address >> 14U) & UINT16_C(0x0003));
  lf_genewhip_fixture_move_w_imm_abs(emitter, first,
                                      UINT32_C(0x00c00004));
  lf_genewhip_fixture_move_w_imm_abs(emitter, second,
                                      UINT32_C(0x00c00004));
}

static void lf_genewhip_fixture_emit_cram_address(
    lf_genewhip_fixture_emitter *emitter, uint16_t byte_address) {
  const uint16_t first = (uint16_t)(UINT16_C(0xc000) |
                                    (byte_address & UINT16_C(0x3fff)));
  const uint16_t second =
      (uint16_t)((byte_address >> 14U) & UINT16_C(0x0003));
  lf_genewhip_fixture_move_w_imm_abs(emitter, first,
                                      UINT32_C(0x00c00004));
  lf_genewhip_fixture_move_w_imm_abs(emitter, second,
                                      UINT32_C(0x00c00004));
}

static void lf_genewhip_fixture_fill_map_band(
    lf_genewhip_fixture_emitter *emitter, uint16_t start_address,
    uint16_t name_word) {
  lf_genewhip_fixture_emit_vram_address(emitter, start_address);
  lf_genewhip_fixture_move_w_imm_abs(emitter, name_word,
                                      UINT32_C(0x00c00000));
}

/* Emits a lawful original 68000 cartridge: the selected mode, palette probes
 * driven by both pads' high/low TH reads, and a PSG tone. The selected pad
 * drives the visible backdrop color so either public input port has an
 * independently observable output. The program remains in a polling loop. */
static size_t lf_build_genewhip_fixture_mode(uint8_t *destination,
                                             size_t capacity,
                                             uint32_t visible_port,
                                             int h32) {
  static const uint16_t map_starts[4] = {
      UINT16_C(0xc000), UINT16_C(0xc380), UINT16_C(0xc700), UINT16_C(0xca80)};
  static const uint16_t map_words[4] = {
      UINT16_C(0x0001), UINT16_C(0x2001), UINT16_C(0x4001), UINT16_C(0x6001)};
  static const uint32_t pad_data_ports[2] = {
      UINT32_C(0x00a10003), UINT32_C(0x00a10005)};
  static const uint32_t pad_control_ports[2] = {
      UINT32_C(0x00a10009), UINT32_C(0x00a1000b)};
  static const uint32_t observation_addresses[4] = {
      LF_GENEWHIP_FIXTURE_PAD0_OBSERVATION,
      LF_GENEWHIP_FIXTURE_PAD1_OBSERVATION,
      LF_GENEWHIP_FIXTURE_PAD0_TH_LOW,
      LF_GENEWHIP_FIXTURE_PAD1_TH_LOW};
  lf_genewhip_fixture_emitter emitter = {0};
  size_t loop_address = 0U;
  size_t branch_address = 0U;
  int32_t branch_displacement = 0;

  if (destination == NULL || capacity < LF_GENEWHIP_FIXTURE_ROM_BYTES ||
      visible_port > 1U || (h32 != 0 && h32 != 1)) {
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
  lf_genewhip_fixture_emit_vdp_register(
      &emitter, 7U, (uint8_t)(UINT8_C(0x01) | (uint8_t)(visible_port << 4U)));
  lf_genewhip_fixture_emit_vdp_register(
      &emitter, 12U, h32 != 0 ? UINT8_C(0x00) : UINT8_C(0x81));
  lf_genewhip_fixture_emit_vdp_register(&emitter, 13U, UINT8_C(0x00));
  lf_genewhip_fixture_emit_vdp_register(&emitter, 16U, UINT8_C(0x01));

  lf_genewhip_fixture_move_l_imm_abs(&emitter, UINT32_C(0xc0020000),
                                      UINT32_C(0x00c00004));
  lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0x0e2a),
                                      UINT32_C(0x00c00000));

  lf_genewhip_fixture_emit_vram_address(&emitter, UINT16_C(0x0020));
  for (size_t row = 0U; row < 8U; ++row) {
    lf_genewhip_fixture_move_w_imm_abs(&emitter, UINT16_C(0xaaaa),
                                        UINT32_C(0x00c00000));
    for (size_t plane = 1U; plane < 4U; ++plane) {
      lf_genewhip_fixture_move_w_imm_abs(&emitter, 0U,
                                          UINT32_C(0x00c00000));
    }
  }
  if (h32 != 0) {
    /* Keep a small checker visible after the startup field, including both
     * horizontal edges used by the independent pixel oracle. */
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
  }
  for (size_t band = 0U; band < 4U; ++band) {
    lf_genewhip_fixture_fill_map_band(&emitter, map_starts[band],
                                       map_words[band]);
  }

  loop_address = emitter.used;
  for (size_t port = 0U; port < 2U; ++port) {
    lf_genewhip_fixture_moveq(&emitter, 4U, UINT8_C(0x40));
    lf_genewhip_fixture_move_b_dn_abs(&emitter, 4U,
                                       pad_control_ports[port]);
  }
  lf_genewhip_fixture_emit_vdp_register(&emitter, 1U, UINT8_C(0x44));
  lf_genewhip_fixture_moveq(&emitter, 4U, UINT8_C(0x85));
  lf_genewhip_fixture_move_b_dn_abs(&emitter, 4U, UINT32_C(0x00c00011));
  lf_genewhip_fixture_moveq(&emitter, 4U, UINT8_C(0x2a));
  lf_genewhip_fixture_move_b_dn_abs(&emitter, 4U, UINT32_C(0x00c00011));
  lf_genewhip_fixture_moveq(&emitter, 4U, UINT8_C(0x90));
  lf_genewhip_fixture_move_b_dn_abs(&emitter, 4U, UINT32_C(0x00c00011));

  for (size_t port = 0U; port < 2U; ++port) {
    lf_genewhip_fixture_moveq(&emitter, 4U, UINT8_C(0x40));
    lf_genewhip_fixture_move_b_dn_abs(&emitter, 4U, pad_data_ports[port]);
  }
  lf_genewhip_fixture_move_b_abs_dn(&emitter, pad_data_ports[0], 0U);
  lf_genewhip_fixture_move_b_abs_dn(&emitter, pad_data_ports[1], 1U);
  for (size_t port = 0U; port < 2U; ++port) {
    lf_genewhip_fixture_moveq(&emitter, 4U, UINT8_C(0x00));
    lf_genewhip_fixture_move_b_dn_abs(&emitter, 4U, pad_data_ports[port]);
  }
  lf_genewhip_fixture_move_b_abs_dn(&emitter, pad_data_ports[0], 2U);
  lf_genewhip_fixture_move_b_abs_dn(&emitter, pad_data_ports[1], 3U);
  for (size_t index = 0U; index < 4U; ++index) {
    lf_genewhip_fixture_move_b_dn_abs(&emitter, (uint16_t)index,
                                       observation_addresses[index]);
  }
  for (size_t index = 0U; index < 4U; ++index) {
    const uint16_t cram_byte_address =
        (uint16_t)(UINT16_C(2) + (uint16_t)(index * UINT16_C(32)));
    lf_genewhip_fixture_emit_cram_address(&emitter, cram_byte_address);
    lf_genewhip_fixture_move_w_dn_abs(&emitter, (uint16_t)index,
                                      UINT32_C(0x00c00000));
  }
  branch_address = emitter.used;
  lf_genewhip_fixture_emit16(&emitter, UINT16_C(0x6000)); /* BRA.W loop */
  lf_genewhip_fixture_emit16(&emitter, 0U);
  branch_displacement =
      (int32_t)loop_address - (int32_t)(branch_address + 4U);
  lf_genewhip_fixture_patch16(&emitter, branch_address + 2U,
                               (uint16_t)branch_displacement);

  if (emitter.failed != 0 || emitter.used > LF_GENEWHIP_FIXTURE_ROM_BYTES) {
    return 0U;
  }
  return LF_GENEWHIP_FIXTURE_ROM_BYTES;
}

static size_t lf_build_genewhip_fixture(uint8_t *destination,
                                        size_t capacity,
                                        uint32_t visible_port) {
  return lf_build_genewhip_fixture_mode(destination, capacity, visible_port,
                                         0);
}

static size_t lf_build_genewhip_h32_fixture(uint8_t *destination,
                                            size_t capacity,
                                            uint32_t visible_port) {
  return lf_build_genewhip_fixture_mode(destination, capacity, visible_port,
                                         1);
}

/* Small original 68000 stop fixtures. A linear MOVEQ delay stays within the
 * exact pinned instruction subset, crosses a real field, and then executes
 * STOP without timing helpers or commercial ROM bytes. */
static size_t lf_build_genewhip_halt_fixture(uint8_t *destination,
                                             size_t capacity,
                                             size_t delay_moveq_count,
                                             int unsupported) {
  const size_t terminal_bytes = unsupported != 0 ? (size_t)2U : (size_t)4U;
  size_t rom_size = 0U;
  lf_genewhip_fixture_emitter emitter = {0};
  if (destination == NULL ||
      delay_moveq_count >
          (SIZE_MAX - LF_GENEWHIP_FIXTURE_HALT_ENTRY_OFFSET - terminal_bytes) /
              (size_t)2U) {
    return 0U;
  }
  rom_size = LF_GENEWHIP_FIXTURE_HALT_ENTRY_OFFSET +
             delay_moveq_count * (size_t)2U + terminal_bytes;
  if (rom_size < (size_t)514U || rom_size > capacity ||
      (rom_size & (size_t)1U) != 0U) {
    return 0U;
  }
  memset(destination, 0, rom_size);
  destination[0] = UINT8_C(0x00);
  destination[1] = UINT8_C(0xff);
  destination[2] = UINT8_C(0xff);
  destination[3] = UINT8_C(0x00); /* SSP = 0x00ffff00 */
  destination[4] = UINT8_C(0x00);
  destination[5] = UINT8_C(0x00);
  destination[6] = UINT8_C(0x02);
  destination[7] = UINT8_C(0x00); /* PC = 0x00000200 */
  emitter.bytes = destination;
  emitter.capacity = rom_size;
  emitter.used = LF_GENEWHIP_FIXTURE_HALT_ENTRY_OFFSET;
  for (size_t index = 0U; index < delay_moveq_count; ++index) {
    lf_genewhip_fixture_moveq(&emitter, 0U, UINT8_C(0x00));
  }
  if (unsupported != 0) {
    lf_genewhip_fixture_emit16(&emitter, UINT16_C(0xffff));
  } else {
    lf_genewhip_fixture_emit16(&emitter, UINT16_C(0x4e72));
    lf_genewhip_fixture_emit16(&emitter, UINT16_C(0x2700));
  }
  return emitter.failed == 0 && emitter.used == rom_size ? rom_size : 0U;
}

#endif
