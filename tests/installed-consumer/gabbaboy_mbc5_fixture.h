#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_MBC5_FIXTURE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_MBC5_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#include "gabbaboy_fixture.h"

#define LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES (32U * 1024U)
#define LF_GABBABOY_MBC5_FIXTURE_RAM_BYTES 8192U

/* Project-authored bootless MBC5 battery diagnostic. It uses the same
 * deterministic display setup as the MBC1 fixture, enables mapper RAM through
 * $0000, initializes erased RAM to zero, then increments $A000 once per frame. */
static inline size_t lf_build_gabbaboy_mbc5_fixture(uint8_t *destination,
                                                     size_t capacity) {
  static const uint8_t battery_preamble[] = {
      0xF3U,                         /* DI */
      0x3EU, 0x0AU,                  /* enable MBC5 RAM */
      0xEAU, 0x00U, 0x00U,           /* LD ($0000),A */
      0xFAU, 0x00U, 0xA0U,           /* LD A,($A000) */
      0xFEU, 0xFFU,                  /* CP $FF (erased media) */
      0x20U, 0x06U,                  /* imported byte: increment it */
      0xAFU,                         /* erased media: initialize to zero */
      0xEAU, 0x00U, 0xA0U,           /* LD ($A000),A */
      0x18U, 0x04U,                  /* skip imported-value path */
      0x3CU,                         /* imported value: INC A */
      0xEAU, 0x00U, 0xA0U,           /* LD ($A000),A */
      0xC3U, 0x00U, 0x02U            /* JP $0200 */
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
  const size_t rom_bytes = (size_t)LF_GABBABOY_MBC5_FIXTURE_ROM_BYTES;
  const size_t program_address = 0x0200U;
  const size_t loop_address =
      program_address + sizeof(lf_gabbaboy_fixture_program);
  if (destination == NULL || capacity < rom_bytes ||
      sizeof(battery_preamble) > program_address - 0x0150U ||
      loop_address + sizeof(battery_frame_loop) > rom_bytes) {
    return 0U;
  }

  memset(destination, 0, rom_bytes);
  destination[0x0100U] = 0xC3U; /* JP $0150 */
  destination[0x0101U] = 0x50U;
  destination[0x0102U] = 0x01U;
  memcpy(destination + 0x0134U, "LIBFUTURO-M5", 12U);
  destination[0x0143U] = 0x00U; /* DMG only */
  destination[0x0147U] = 0x1BU; /* MBC5 + RAM + battery */
  destination[0x0148U] = 0x00U; /* 32 KiB ROM */
  destination[0x0149U] = 0x02U; /* 8 KiB external RAM */
  uint8_t checksum = 0U;
  for (size_t index = 0x0134U; index <= 0x014CU; ++index) {
    checksum = (uint8_t)(checksum - destination[index] - 1U);
  }
  destination[0x014DU] = checksum;
  memcpy(destination + 0x0150U, battery_preamble,
         sizeof(battery_preamble));
  memcpy(destination + program_address, lf_gabbaboy_fixture_program,
         sizeof(lf_gabbaboy_fixture_program));
  /* The base diagnostic ends in JR $018B. Replace it so control falls into the
   * frame-paced battery loop appended directly after the diagnostic. */
  destination[program_address + sizeof(lf_gabbaboy_fixture_program) - 2U] =
      0x00U;
  destination[program_address + sizeof(lf_gabbaboy_fixture_program) - 1U] =
      0x00U;
  memcpy(destination + loop_address, battery_frame_loop,
         sizeof(battery_frame_loop));
  return rom_bytes;
}

#endif
