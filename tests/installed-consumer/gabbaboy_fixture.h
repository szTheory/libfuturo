#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_FIXTURE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LF_GABBABOY_FIXTURE_ROM_BYTES (32U * 1024U)

/* Bootless DMG diagnostic: switch LCD off for legal VRAM setup, display one
 * striped tile, and route a fixed pulse tone to left output only. Instructions
 * begin at $0150. The entry JP at $0100 skips the header and diagnostic code. */
static const uint8_t lf_gabbaboy_fixture_program[] = {
    0xF3U,                         /* $0150 DI */
    0x3EU, 0x00U,                  /* $0151 LD A,$00 */
    0xE0U, 0x40U,                  /* $0153 LDH (LCDC),A */
    0x3EU, 0xE4U,                  /* $0155 LD A,$E4 (identity DMG palette) */
    0xE0U, 0x47U,                  /* $0157 LDH (BGP),A */
    0x21U, 0x10U, 0x80U,           /* $0159 LD HL,$8010 (tile 1) */
    0x06U, 0x10U,                  /* $015C LD B,16 */
    0x3EU, 0xAAU,                  /* $015E LD A,$AA */
    0x22U,                         /* $0160 tile byte: LD (HL+),A */
    0x05U,                         /* $0161 DEC B */
    0x20U, 0xFCU,                  /* $0162 JR NZ,$0160 */
    0x21U, 0x00U, 0x98U,           /* $0164 LD HL,$9800 (BG map) */
    0x36U, 0x01U,                  /* $0167 LD (HL),$01 */
    0x3EU, 0x80U, 0xE0U, 0x26U,    /* $0169 power sound on */
    0x3EU, 0x70U, 0xE0U, 0x24U,    /* $016D left volume 7, right 0 */
    0x3EU, 0x10U, 0xE0U, 0x25U,    /* $0171 route channel 1 to left */
    0x3EU, 0x80U, 0xE0U, 0x11U,    /* $0175 pulse duty */
    0x3EU, 0xF0U, 0xE0U, 0x12U,    /* $0179 constant high envelope */
    0x3EU, 0x00U, 0xE0U, 0x13U,    /* $017D frequency low */
    0x3EU, 0x87U, 0xE0U, 0x14U,    /* $0181 trigger pulse 1 */
    0x3EU, 0x91U, 0xE0U, 0x40U,    /* $0185 LCD on, BG on, unsigned tiles */
    0x00U, 0x00U,                  /* $0189 two NOPs align the run-loop phase */
    0x18U, 0xFEU                   /* $018B JR $018B */
};

/* Generated CGB fixture: palette 0 uses green for color 0 and red for color 1.
 * A press of A selects tile 1, whose low bitplane alternates color 1 and 0.
 * After setup the guest performs one KEY1/STOP speed switch and then idles. */
static const uint8_t lf_gabbaboy_cgb_fixture_program[] = {
    0xF3U,                         /* DI */
    0x3EU, 0x00U, 0xE0U, 0x40U,    /* LCD off for legal VRAM setup */
    0x3EU, 0x00U, 0xE0U, 0x4FU,    /* VBK 0 */
    0x21U, 0x10U, 0x80U,           /* HL = tile 1 low bitplane */
    0x06U, 0x08U,                  /* B = eight rows */
    0x3EU, 0xAAU,                  /* alternating color 1/0 pixels */
    0x22U, 0x23U, 0x05U, 0x20U, 0xFBU, /* write each tile row */
    0x3EU, 0x80U, 0xE0U, 0x68U,    /* BG palette index 0, auto-increment */
    0x3EU, 0xE0U, 0xE0U, 0x69U,    /* color 0 low byte: green */
    0x3EU, 0x03U, 0xE0U, 0x69U,    /* color 0 high byte */
    0x3EU, 0x1FU, 0xE0U, 0x69U,    /* color 1 low byte: red */
    0x3EU, 0x00U, 0xE0U, 0x69U,    /* color 1 high byte */
    0x3EU, 0x10U, 0xE0U, 0x00U,    /* select action-button row */
    0xF0U, 0x00U,                  /* read active-low joypad input */
    0xE6U, 0x01U,                  /* test A */
    0x20U, 0x06U,                  /* no press: leave tile map blank */
    0x21U, 0x00U, 0x98U,           /* HL = first BG-map cell */
    0x3EU, 0x01U, 0x77U,           /* select tile 1 when A is pressed */
    0x3EU, 0x30U, 0xE0U, 0x00U,    /* release JOYP lines before STOP */
    0x3EU, 0x91U, 0xE0U, 0x40U,    /* LCD on, BG on, unsigned tiles */
    0x3EU, 0x01U, 0xE0U, 0x4DU,    /* arm CGB double-speed switch */
    0x10U, 0x00U,                  /* STOP performs the speed switch */
    0x18U, 0xFEU                   /* stable idle loop */
};

static inline size_t lf_build_gabbaboy_fixture(uint8_t *destination,
                                                size_t capacity) {
  const size_t rom_bytes = (size_t)LF_GABBABOY_FIXTURE_ROM_BYTES;
  const size_t program_address = 0x0150U;
  if (destination == NULL || capacity < rom_bytes ||
      program_address + sizeof(lf_gabbaboy_fixture_program) > rom_bytes) {
    return 0U;
  }
  memset(destination, 0, rom_bytes);
  destination[0x0100U] = 0xC3U; /* JP $0150 */
  destination[0x0101U] = 0x50U;
  destination[0x0102U] = 0x01U;
  memcpy(destination + 0x0134U, "LIBFUTURO-GB", 12U);
  destination[0x0143U] = 0x00U; /* DMG only */
  destination[0x0147U] = 0x00U; /* ROM only */
  destination[0x0148U] = 0x00U; /* 32 KiB */
  destination[0x0149U] = 0x00U; /* no external RAM */
  uint8_t checksum = 0U;
  for (size_t i = 0x0134U; i <= 0x014CU; ++i) {
    checksum = (uint8_t)(checksum - destination[i] - 1U);
  }
  destination[0x014DU] = checksum;
  memcpy(destination + program_address, lf_gabbaboy_fixture_program,
         sizeof(lf_gabbaboy_fixture_program));
  return rom_bytes;
}

static inline size_t lf_build_gabbaboy_cgb_fixture(uint8_t *destination,
                                                    size_t capacity) {
  const size_t rom_bytes = (size_t)LF_GABBABOY_FIXTURE_ROM_BYTES;
  const size_t program_address = 0x0150U;
  if (destination == NULL || capacity < rom_bytes ||
      program_address + sizeof(lf_gabbaboy_cgb_fixture_program) > rom_bytes) {
    return 0U;
  }
  memset(destination, 0, rom_bytes);
  destination[0x0100U] = 0xC3U; /* JP $0150 */
  destination[0x0101U] = 0x50U;
  destination[0x0102U] = 0x01U;
  memcpy(destination + 0x0134U, "LIBFUTURO-CGB", 12U);
  destination[0x0143U] = 0x80U; /* CGB capable; run native CGB mode. */
  destination[0x0147U] = 0x00U; /* ROM only */
  destination[0x0148U] = 0x00U; /* 32 KiB */
  destination[0x0149U] = 0x00U; /* no external RAM */
  uint8_t checksum = 0U;
  for (size_t i = 0x0134U; i <= 0x014CU; ++i) {
    checksum = (uint8_t)(checksum - destination[i] - 1U);
  }
  destination[0x014DU] = checksum;
  memcpy(destination + program_address, lf_gabbaboy_cgb_fixture_program,
         sizeof(lf_gabbaboy_cgb_fixture_program));
  return rom_bytes;
}

static inline size_t lf_build_gabbaboy_cgb_compat_fixture(
    uint8_t *destination, size_t capacity) {
  /* The existing generated DMG diagnostic is admitted through the CGB
   * profile's header-selected DMG compatibility path. */
  return lf_build_gabbaboy_fixture(destination, capacity);
}

static inline size_t lf_build_gabbaboy_stop_fixture(uint8_t *destination,
                                                     size_t capacity) {
  static const uint8_t stop_tail[] = {
      0x10U, 0x00U,                  /* STOP, then wait for a separate STOP_WAKE */
      0x3EU, 0x91U, 0xE0U, 0x40U,    /* LCD on after wake */
      0x00U, 0x00U, 0x00U, 0x00U,    /* align the resumable steady loop */
      0x18U, 0xFEU                   /* JR to itself */
  };
  const size_t rom_bytes = lf_build_gabbaboy_fixture(destination, capacity);
  if (rom_bytes == 0U) {
    return 0U;
  }
  destination[0x0156U] = 0xE1U; /* Post-boot display marker after STOP resumes. */
  memcpy(destination + 0x0185U, stop_tail, sizeof(stop_tail));
  return rom_bytes;
}

static inline void lf_gabbaboy_emit8(uint8_t *destination, size_t *cursor,
                                      uint8_t value) {
  destination[0x0150U + *cursor] = value;
  ++*cursor;
}

static inline void lf_gabbaboy_emit_button_map_test(uint8_t *destination,
                                                     size_t *cursor,
                                                     uint16_t map_address,
                                                     uint8_t bit_opcode) {
  lf_gabbaboy_emit8(destination, cursor, 0x21U); /* LD HL,nn */
  lf_gabbaboy_emit8(destination, cursor, (uint8_t)(map_address & 0xFFU));
  lf_gabbaboy_emit8(destination, cursor, (uint8_t)(map_address >> 8U));
  lf_gabbaboy_emit8(destination, cursor, 0xCBU); /* BIT n,A */
  lf_gabbaboy_emit8(destination, cursor, bit_opcode);
  lf_gabbaboy_emit8(destination, cursor, 0x20U); /* JR NZ,unpressed */
  lf_gabbaboy_emit8(destination, cursor, 0x06U);
  lf_gabbaboy_emit8(destination, cursor, 0x36U); /* LD (HL),1 pressed */
  lf_gabbaboy_emit8(destination, cursor, 0x01U);
  lf_gabbaboy_emit8(destination, cursor, 0x18U); /* JR next */
  lf_gabbaboy_emit8(destination, cursor, 0x04U);
  lf_gabbaboy_emit8(destination, cursor, 0x00U); /* two NOPs balance both paths */
  lf_gabbaboy_emit8(destination, cursor, 0x00U);
  lf_gabbaboy_emit8(destination, cursor, 0x36U); /* LD (HL),0 unpressed */
  lf_gabbaboy_emit8(destination, cursor, 0x00U);
}

static inline size_t lf_build_gabbaboy_input_fixture(uint8_t *destination,
                                                      size_t capacity) {
  const size_t rom_bytes = lf_build_gabbaboy_fixture(destination, capacity);
  if (rom_bytes == 0U) {
    return 0U;
  }
  memset(destination + 0x0150U, 0, rom_bytes - 0x0150U);
  size_t cursor = 0U;
  lf_gabbaboy_emit8(destination, &cursor, 0xF3U); /* DI */
  lf_gabbaboy_emit8(destination, &cursor, 0x3EU); /* LCD off for legal VRAM setup */
  lf_gabbaboy_emit8(destination, &cursor, 0x00U);
  lf_gabbaboy_emit8(destination, &cursor, 0xE0U);
  lf_gabbaboy_emit8(destination, &cursor, 0x40U);
  lf_gabbaboy_emit8(destination, &cursor, 0x3EU); /* identity DMG palette */
  lf_gabbaboy_emit8(destination, &cursor, 0xE4U);
  lf_gabbaboy_emit8(destination, &cursor, 0xE0U);
  lf_gabbaboy_emit8(destination, &cursor, 0x47U);
  lf_gabbaboy_emit8(destination, &cursor, 0x21U); /* write striped tile 1 */
  lf_gabbaboy_emit8(destination, &cursor, 0x10U);
  lf_gabbaboy_emit8(destination, &cursor, 0x80U);
  lf_gabbaboy_emit8(destination, &cursor, 0x06U);
  lf_gabbaboy_emit8(destination, &cursor, 0x10U);
  lf_gabbaboy_emit8(destination, &cursor, 0x3EU);
  lf_gabbaboy_emit8(destination, &cursor, 0xAAU);
  const size_t tile_loop = cursor;
  lf_gabbaboy_emit8(destination, &cursor, 0x22U); /* LD (HL+),A */
  lf_gabbaboy_emit8(destination, &cursor, 0x05U); /* DEC B */
  lf_gabbaboy_emit8(destination, &cursor, 0x20U); /* JR NZ,tile_loop */
  const size_t tile_branch_after = cursor + 1U;
  lf_gabbaboy_emit8(destination, &cursor,
                    (uint8_t)(int8_t)((int)tile_loop - (int)tile_branch_after));
  lf_gabbaboy_emit8(destination, &cursor, 0x3EU); /* LCD on; BG enabled */
  lf_gabbaboy_emit8(destination, &cursor, 0x91U);
  lf_gabbaboy_emit8(destination, &cursor, 0xE0U);
  lf_gabbaboy_emit8(destination, &cursor, 0x40U);
  lf_gabbaboy_emit8(destination, &cursor, 0x00U); /* loop phase alignment */
  lf_gabbaboy_emit8(destination, &cursor, 0x00U);
  lf_gabbaboy_emit8(destination, &cursor, 0x00U);
  lf_gabbaboy_emit8(destination, &cursor, 0x00U);
  const size_t wait_loop = cursor;
  lf_gabbaboy_emit8(destination, &cursor, 0xF0U); /* LDH A,(LY) */
  lf_gabbaboy_emit8(destination, &cursor, 0x44U);
  lf_gabbaboy_emit8(destination, &cursor, 0xFEU); /* CP 144 */
  lf_gabbaboy_emit8(destination, &cursor, 0x90U);
  lf_gabbaboy_emit8(destination, &cursor, 0x20U); /* JR NZ,wait_loop */
  const size_t wait_branch_after = cursor + 1U;
  lf_gabbaboy_emit8(destination, &cursor,
                    (uint8_t)(int8_t)((int)wait_loop - (int)wait_branch_after));
  lf_gabbaboy_emit8(destination, &cursor, 0x3EU); /* Select button row */
  lf_gabbaboy_emit8(destination, &cursor, 0x10U);
  lf_gabbaboy_emit8(destination, &cursor, 0xE0U);
  lf_gabbaboy_emit8(destination, &cursor, 0x00U);
  lf_gabbaboy_emit8(destination, &cursor, 0xF0U);
  lf_gabbaboy_emit8(destination, &cursor, 0x00U);
  lf_gabbaboy_emit8(destination, &cursor, 0xEAU); /* preserve selected button row */
  lf_gabbaboy_emit8(destination, &cursor, 0x00U);
  lf_gabbaboy_emit8(destination, &cursor, 0xC0U);
  for (uint8_t bit = 0U; bit < 4U; ++bit) {
    lf_gabbaboy_emit_button_map_test(destination, &cursor,
        (uint16_t)(0x9800U + bit), (uint8_t)(0x47U + bit * 8U));
  }
  lf_gabbaboy_emit8(destination, &cursor, 0x3EU); /* Select direction row */
  lf_gabbaboy_emit8(destination, &cursor, 0x20U);
  lf_gabbaboy_emit8(destination, &cursor, 0xE0U);
  lf_gabbaboy_emit8(destination, &cursor, 0x00U);
  lf_gabbaboy_emit8(destination, &cursor, 0xF0U);
  lf_gabbaboy_emit8(destination, &cursor, 0x00U);
  lf_gabbaboy_emit8(destination, &cursor, 0xEAU); /* preserve direction row */
  lf_gabbaboy_emit8(destination, &cursor, 0x01U);
  lf_gabbaboy_emit8(destination, &cursor, 0xC0U);
  static const uint8_t direction_bits[4] = {2U, 3U, 1U, 0U};
  static const uint16_t direction_cells[4] = {
      0x9804U, 0x9805U, 0x9806U, 0x9807U};
  for (size_t i = 0U; i < 4U; ++i) {
    lf_gabbaboy_emit_button_map_test(destination, &cursor,
        direction_cells[i], (uint8_t)(0x47U + direction_bits[i] * 8U));
  }
  lf_gabbaboy_emit8(destination, &cursor, 0x3EU); /* poll reached VBlank */
  lf_gabbaboy_emit8(destination, &cursor, 0x5AU);
  lf_gabbaboy_emit8(destination, &cursor, 0xEAU); /* LD ($C002),A */
  lf_gabbaboy_emit8(destination, &cursor, 0x02U);
  lf_gabbaboy_emit8(destination, &cursor, 0xC0U);
  lf_gabbaboy_emit8(destination, &cursor, 0xC3U); /* JP wait_loop */
  lf_gabbaboy_emit8(destination, &cursor,
                    (uint8_t)((uint16_t)(0x0150U + wait_loop) & 0xFFU));
  lf_gabbaboy_emit8(destination, &cursor,
                    (uint8_t)((uint16_t)(0x0150U + wait_loop) >> 8U));
  return cursor < rom_bytes - 0x0150U ? rom_bytes : 0U;
}

static inline size_t lf_gabbaboy_promote_fixture_to_mbc1_battery(
    uint8_t *rom, size_t rom_bytes) {
  uint8_t checksum = 0U;
  if (rom == NULL || rom_bytes != (size_t)LF_GABBABOY_FIXTURE_ROM_BYTES) {
    return 0U;
  }
  rom[0x0147U] = 0x03U; /* MBC1 + RAM + battery */
  rom[0x0148U] = 0x00U; /* 32 KiB ROM */
  rom[0x0149U] = 0x02U; /* 8 KiB external RAM */
  for (size_t index = 0x0134U; index <= 0x014CU; ++index) {
    checksum = (uint8_t)(checksum - rom[index] - 1U);
  }
  rom[0x014DU] = checksum;
  return rom_bytes;
}

static inline size_t lf_build_gabbaboy_snapshot_input_fixture(
    uint8_t *destination, size_t capacity) {
  const size_t rom_bytes =
      lf_build_gabbaboy_input_fixture(destination, capacity);
  return lf_gabbaboy_promote_fixture_to_mbc1_battery(destination, rom_bytes);
}

static inline size_t lf_build_gabbaboy_snapshot_stop_fixture(
    uint8_t *destination, size_t capacity) {
  const size_t rom_bytes =
      lf_build_gabbaboy_stop_fixture(destination, capacity);
  return lf_gabbaboy_promote_fixture_to_mbc1_battery(destination, rom_bytes);
}

static inline size_t lf_build_gabbaboy_battery_fixture(
    uint8_t *destination, size_t capacity) {
  static const uint8_t battery_preamble[] = {
      0xF3U,                         /* DI */
      0x3EU, 0x0AU,                  /* enable MBC1 RAM */
      0xEAU, 0x00U, 0x00U,           /* LD ($0000),A */
      0xFAU, 0x00U, 0xA0U,           /* LD A,($A000) */
      0xFEU, 0xFFU,                  /* CP $FF (erased media) */
      0x20U, 0x06U,                  /* imported byte: increment it */
      0xAFU,                         /* erased media: initialize to zero */
      0xEAU, 0x00U, 0xA0U,           /* LD ($A000),A */
      0x18U, 0x04U,                  /* skip imported-value path */
      0x3CU,                         /* imported value: INC A */
      0xEAU, 0x00U, 0xA0U,           /* LD ($A000),A */
      0xC3U, 0x00U, 0x02U            /* JP $0200 (DMG diagnostic) */
  };
  static const uint8_t battery_frame_loop[] = {
      0xF0U, 0x44U,                  /* LDH A,(LY) */
      0xFEU, 0x90U,                  /* CP first VBlank line */
      0x38U, 0xFAU,                  /* JR C,wait_vblank */
      0xF0U, 0x44U,                  /* LDH A,(LY) */
      0xFEU, 0x90U,                  /* CP first VBlank line */
      0x30U, 0xFAU,                  /* JR NC,wait_visible */
      0xFAU, 0x00U, 0xA0U,           /* LD A,($A000) */
      0x3CU,                         /* INC A */
      0xEAU, 0x00U, 0xA0U,           /* LD ($A000),A */
      0x18U, 0xEBU                   /* JR wait_vblank */
  };
  const size_t rom_bytes =
      lf_build_gabbaboy_fixture(destination, capacity);
  const size_t program_address = 0x0200U;
  const size_t loop_address =
      program_address + sizeof(lf_gabbaboy_fixture_program);
  if (rom_bytes != (size_t)LF_GABBABOY_FIXTURE_ROM_BYTES ||
      sizeof(battery_preamble) > 0x0200U - 0x0150U ||
      loop_address + sizeof(battery_frame_loop) > rom_bytes) {
    return 0U;
  }

  destination[0x0147U] = 0x03U; /* MBC1 + RAM + battery */
  destination[0x0148U] = 0x00U; /* 32 KiB */
  destination[0x0149U] = 0x02U; /* 8 KiB external RAM */
  uint8_t checksum = 0U;
  for (size_t i = 0x0134U; i <= 0x014CU; ++i) {
    checksum = (uint8_t)(checksum - destination[i] - 1U);
  }
  destination[0x014DU] = checksum;

  memcpy(destination + program_address, lf_gabbaboy_fixture_program,
         sizeof(lf_gabbaboy_fixture_program));
  /* Let setup fall through into the VBlank-paced battery write loop. */
  destination[program_address + sizeof(lf_gabbaboy_fixture_program) - 2U] =
      0x00U;
  destination[program_address + sizeof(lf_gabbaboy_fixture_program) - 1U] =
      0x00U;
  memcpy(destination + 0x0150U, battery_preamble,
         sizeof(battery_preamble));
  memcpy(destination + loop_address, battery_frame_loop,
         sizeof(battery_frame_loop));
  return rom_bytes;
}

#endif
