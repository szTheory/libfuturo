#ifndef LIBFUTURO_COGMASTER_SMS_FIXTURE_H
#define LIBFUTURO_COGMASTER_SMS_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LF_COGMASTER_SMS_FIXTURE_ROM_BYTES ((size_t)16384U)
#define LF_COGMASTER_SMS_FIXTURE_TILE_OFFSET ((size_t)0x0200U)
#define LF_COGMASTER_SMS_FIXTURE_CRAM_OFFSET ((size_t)0x0300U)
#define LF_COGMASTER_SMS_FIXTURE_NAME_TABLE_OFFSET ((size_t)0x0400U)
#define LF_COGMASTER_SMS_UNSUPPORTED_GG_BYTES ((size_t)8192U)
#define LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES ((size_t)65536U)
#define LF_COGMASTER_SMS_MAX_CONTENT_BYTES \
  (((size_t)1024U * (size_t)1024U) + (size_t)512U)

typedef struct lf_cogmaster_sms_emitter {
  uint8_t *bytes;
  size_t capacity;
  size_t used;
  int failed;
} lf_cogmaster_sms_emitter;

static void lf_cogmaster_sms_emit(lf_cogmaster_sms_emitter *emitter,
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

static void lf_cogmaster_sms_emit_vdp_register(
    lf_cogmaster_sms_emitter *emitter, uint8_t value, uint8_t reg) {
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(emitter, value);
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xBF));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(emitter, (uint8_t)(UINT8_C(0x80) | reg));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xBF));
}

static void lf_cogmaster_sms_emit_vram_address(
    lf_cogmaster_sms_emitter *emitter, uint16_t address) {
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(emitter, (uint8_t)(address & UINT16_C(0x00FF)));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xBF));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(
      emitter,
      (uint8_t)(((address >> 8U) & UINT16_C(0x003F)) | UINT16_C(0x0040)));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xBF));
}

static void lf_cogmaster_sms_emit_otir(
    lf_cogmaster_sms_emitter *emitter, size_t source_offset,
    uint8_t count) {
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x21));
  lf_cogmaster_sms_emit(emitter, (uint8_t)(source_offset & 0xFFU));
  lf_cogmaster_sms_emit(emitter, (uint8_t)((source_offset >> 8U) & 0xFFU));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x06));
  lf_cogmaster_sms_emit(emitter, count);
  /* Immediate OUT keeps the decoded port byte fixed. OUTI/OTIR expose the
     changing B register on the high port address during their block transfer. */
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x7E));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xBE));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x23));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x10));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xFA));
}

static void lf_cogmaster_sms_emit_absolute_jump(
    lf_cogmaster_sms_emitter *emitter, uint8_t opcode, size_t target) {
  lf_cogmaster_sms_emit(emitter, opcode);
  lf_cogmaster_sms_emit(emitter, (uint8_t)(target & 0xFFU));
  lf_cogmaster_sms_emit(emitter, (uint8_t)((target >> 8U) & 0xFFU));
}

static void lf_cogmaster_sms_emit_a_to_psg(lf_cogmaster_sms_emitter *emitter,
                                           uint8_t value) {
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(emitter, value);
  lf_cogmaster_sms_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(emitter, UINT8_C(0x7F));
}

static inline size_t lf_build_cogmaster_sms_unsupported_gg_fixture(
    uint8_t *destination, size_t capacity) {
  static const uint8_t signature[8] = {
      'T', 'M', 'R', ' ', 'S', 'E', 'G', 'A'};
  const size_t header_offset = (size_t)0x1FF0U;
  if (destination == NULL || capacity < LF_COGMASTER_SMS_UNSUPPORTED_GG_BYTES) {
    return 0U;
  }
  memset(destination, 0, LF_COGMASTER_SMS_UNSUPPORTED_GG_BYTES);
  memcpy(destination + header_offset, signature, sizeof(signature));
  /* Valid checksum, Game Gear region 6, and 8 KiB size code A. */
  destination[header_offset + 15U] = UINT8_C(0x6A);
  return LF_COGMASTER_SMS_UNSUPPORTED_GG_BYTES;
}

static size_t lf_build_cogmaster_sms_fixture_internal(uint8_t *destination,
                                                      size_t capacity,
                                                      int input_driven) {
  static const uint8_t palette[] = {UINT8_C(0x00), UINT8_C(0x03),
                                     UINT8_C(0x0C)};
  lf_cogmaster_sms_emitter emitter = {0};
  if (destination == NULL || capacity < LF_COGMASTER_SMS_FIXTURE_ROM_BYTES) {
    return 0U;
  }
  memset(destination, 0, LF_COGMASTER_SMS_FIXTURE_ROM_BYTES);
  emitter.bytes = destination;
  emitter.capacity = (input_driven == 1 || input_driven == 3 ||
                      input_driven == 4)
                         ? (size_t)0x1800U
                         : LF_COGMASTER_SMS_FIXTURE_TILE_OFFSET;
  if (input_driven == 1 || input_driven == 3 || input_driven == 4) {
    /* Keep the Z80 NMI vector at 0x66 outside the running program. */
    destination[0] = UINT8_C(0xC3);
    destination[1] = UINT8_C(0x00);
    destination[2] = UINT8_C(0x10);
    emitter.used = (size_t)0x1000U;
  }

  /* Set up a deterministic Mode 4 name table, two solid tiles and palette. */
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xF3));
  if (input_driven != 0) {
    /* A work-RAM boot marker survives SOFT reset and increments on reboot. */
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3A));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x03));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3C));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x32));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x03));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
  }
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x31));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xF0));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xDF));
  lf_cogmaster_sms_emit_vdp_register(&emitter, UINT8_C(0xF6), UINT8_C(0));
  lf_cogmaster_sms_emit_vdp_register(&emitter, UINT8_C(0x20), UINT8_C(1));
  lf_cogmaster_sms_emit_vdp_register(&emitter, UINT8_C(0x0E), UINT8_C(2));
  lf_cogmaster_sms_emit_vdp_register(&emitter, UINT8_C(0x00), UINT8_C(7));

  lf_cogmaster_sms_emit_vram_address(&emitter, UINT16_C(0x0000));
  lf_cogmaster_sms_emit_otir(&emitter, LF_COGMASTER_SMS_FIXTURE_TILE_OFFSET,
                             UINT8_C(64));

  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x00));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xBF));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xBF));
  lf_cogmaster_sms_emit_otir(&emitter, LF_COGMASTER_SMS_FIXTURE_CRAM_OFFSET,
                             (uint8_t)sizeof(palette));

  for (size_t block = 0U; block < 6U; ++block) {
    const uint16_t address =
        (uint16_t)(UINT16_C(0x3800) + (uint16_t)(block * 256U));
    lf_cogmaster_sms_emit_vram_address(&emitter, address);
    lf_cogmaster_sms_emit_otir(
        &emitter,
        LF_COGMASTER_SMS_FIXTURE_NAME_TABLE_OFFSET + block * 256U,
        0U);
  }

  lf_cogmaster_sms_emit_vram_address(&emitter, UINT16_C(0x3F00));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xD0));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xBE));
  lf_cogmaster_sms_emit_vdp_register(&emitter, UINT8_C(0x7E), UINT8_C(5));
  lf_cogmaster_sms_emit_vdp_register(&emitter, UINT8_C(0x60), UINT8_C(1));
  /* PSG channel zero plays a steady non-silent tone for every frame. */
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x8E));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x7F));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x0F));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x7F));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3E));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x90));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xD3));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x7F));
  if (input_driven == 0 || input_driven == 2) {
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x18));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xFE));
  } else if (input_driven == 3 || input_driven == 4) {
    const size_t loop_address = emitter.used;
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xDB)); /* IN A,(DC) */
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xDC));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x2F)); /* CPL */
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xE6)); /* AND 3F */
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3F));
    {
      size_t input_zero_jump = 0U;
      size_t release_jump = 0U;
      size_t already_on_jump = 0U;
      size_t enable_jump = 0U;
      size_t already_off_jump = 0U;
      size_t disable_jump = 0U;
      size_t enable_address = 0U;
      size_t disable_address = 0U;
      input_zero_jump = emitter.used;
      lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xCA), 0U);
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3A)); /* LD A,(C002) */
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x02));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0xB7)); /* OR A */
      already_on_jump = emitter.used;
      lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC2),
                                          loop_address);
      enable_jump = emitter.used;
      lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), 0U);

      release_jump = emitter.used;
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3A));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x02));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0xB7));
      already_off_jump = emitter.used;
      lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xCA),
                                          loop_address);
      disable_jump = emitter.used;
      lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), 0U);

      enable_address = emitter.used;
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3E));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x01));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x32));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x02));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
      lf_cogmaster_sms_emit_vdp_register(&emitter, UINT8_C(0x06),
                                         UINT8_C(0));
      lf_cogmaster_sms_emit_vdp_register(
          &emitter, input_driven == 3 ? UINT8_C(0x50) : UINT8_C(0x48),
          UINT8_C(1));
      lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3),
                                          loop_address);

      disable_address = emitter.used;
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0xAF)); /* XOR A */
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x32));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0x02));
      lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
      lf_cogmaster_sms_emit_vdp_register(&emitter, UINT8_C(0xF6),
                                         UINT8_C(0));
      lf_cogmaster_sms_emit_vdp_register(&emitter, UINT8_C(0x20),
                                         UINT8_C(1));
      lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3),
                                          loop_address);
      destination[release_jump + 1U] = (uint8_t)(disable_address & 0xFFU);
      destination[release_jump + 2U] =
          (uint8_t)((disable_address >> 8U) & 0xFFU);
      destination[input_zero_jump + 1U] =
          (uint8_t)(release_jump & 0xFFU);
      destination[input_zero_jump + 2U] =
          (uint8_t)((release_jump >> 8U) & 0xFFU);
      destination[enable_jump + 1U] = (uint8_t)(enable_address & 0xFFU);
      destination[enable_jump + 2U] =
          (uint8_t)((enable_address >> 8U) & 0xFFU);
      destination[disable_jump + 1U] = (uint8_t)(disable_address & 0xFFU);
      destination[disable_jump + 2U] =
          (uint8_t)((disable_address >> 8U) & 0xFFU);
      destination[already_on_jump + 1U] =
          (uint8_t)(loop_address & 0xFFU);
      destination[already_on_jump + 2U] =
          (uint8_t)((loop_address >> 8U) & 0xFFU);
      destination[already_off_jump + 1U] =
          (uint8_t)(loop_address & 0xFFU);
      destination[already_off_jump + 2U] =
          (uint8_t)((loop_address >> 8U) & 0xFFU);
    }
  } else {
    size_t loop_address = emitter.used;
    size_t pause_jump = 0U;
    size_t port1_jump = 0U;
    size_t port2_jump = 0U;
    size_t pause_dispatch_address = 0U;
    size_t pause_one_jump = 0U;
    size_t pause_two_jump = 0U;
    size_t reset_jump = 0U;
    size_t reset_one_jump = 0U;
    size_t reset_two_jump = 0U;
    size_t pause_two_address = 0U;
    size_t pause_one_address = 0U;
    size_t reset_dispatch_address = 0U;
    size_t reset_one_address = 0U;
    size_t reset_two_address = 0U;
    size_t port1_address = 0U;
    size_t port2_address = 0U;

    /* Read both active-low pad ports every guest loop. Their observations
       select distinct channel-zero PSG frequencies for the public oracle. */
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3A));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x03));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xFE));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x01));
    reset_jump = emitter.used;
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC2), 0U);
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3A));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x02));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xB7));
    pause_jump = emitter.used;
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC2), 0U);
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xDB));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xDC));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x32));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x00));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x2F));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xE6));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3F));
    port1_jump = emitter.used;
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC2), 0U);
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xDB));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xDD));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x32));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x01));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x2F));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xE6));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3F));
    port2_jump = emitter.used;
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC2), 0U);

    /* No controls: tone 14, which distinguishes the boot baseline. */
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x8E));
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x00));
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), loop_address);

    port1_address = emitter.used;
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x80));
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x00));
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), loop_address);

    port2_address = emitter.used;
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x8F));
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x3F));
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), loop_address);

    pause_two_address = emitter.used;
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x8E));
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x10));
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), loop_address);

    pause_one_address = emitter.used;
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x8E));
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x08));
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), loop_address);

    /* Pause NMI count selects a separate tone, with a second event distinct. */
    pause_dispatch_address = emitter.used;
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3A));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x02));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xFE));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x01));
    pause_one_jump = emitter.used;
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xCA), 0U);
    pause_two_jump = emitter.used;
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), 0U);

    reset_dispatch_address = emitter.used;
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x3A));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x03));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0xFE));
    lf_cogmaster_sms_emit(&emitter, UINT8_C(0x02));
    reset_one_jump = emitter.used;
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xCA), 0U);
    reset_two_jump = emitter.used;
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), 0U);

    reset_one_address = emitter.used;
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x8E));
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x18));
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), loop_address);

    reset_two_address = emitter.used;
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x8E));
    lf_cogmaster_sms_emit_a_to_psg(&emitter, UINT8_C(0x20));
    lf_cogmaster_sms_emit_absolute_jump(&emitter, UINT8_C(0xC3), loop_address);

    /* Pause NMI count selects a separate tone, with a second event distinct. */
    {
      const size_t nmi_vector = (size_t)0x0066U;
      destination[nmi_vector] = UINT8_C(0x3A); /* LD A,(C002) */
      destination[nmi_vector + 1U] = UINT8_C(0x02);
      destination[nmi_vector + 2U] = UINT8_C(0xC0);
      destination[nmi_vector + 3U] = UINT8_C(0x3C); /* INC A */
      destination[nmi_vector + 4U] = UINT8_C(0x32); /* LD (C002),A */
      destination[nmi_vector + 5U] = UINT8_C(0x02);
      destination[nmi_vector + 6U] = UINT8_C(0xC0);
      destination[nmi_vector + 7U] = UINT8_C(0xED); /* RETN */
      destination[nmi_vector + 8U] = UINT8_C(0x45);
    }
    /* Patch the absolute branches once their destinations are known. */
    destination[pause_jump + 1U] =
        (uint8_t)(pause_dispatch_address & 0xFFU);
    destination[pause_jump + 2U] =
        (uint8_t)((pause_dispatch_address >> 8U) & 0xFFU);
    destination[port1_jump + 1U] = (uint8_t)(port1_address & 0xFFU);
    destination[port1_jump + 2U] = (uint8_t)((port1_address >> 8U) & 0xFFU);
    destination[port2_jump + 1U] = (uint8_t)(port2_address & 0xFFU);
    destination[port2_jump + 2U] = (uint8_t)((port2_address >> 8U) & 0xFFU);
    destination[pause_one_jump + 1U] =
        (uint8_t)(pause_one_address & 0xFFU);
    destination[pause_one_jump + 2U] =
        (uint8_t)((pause_one_address >> 8U) & 0xFFU);
    destination[pause_two_jump + 1U] =
        (uint8_t)(pause_two_address & 0xFFU);
    destination[pause_two_jump + 2U] =
        (uint8_t)((pause_two_address >> 8U) & 0xFFU);
    destination[reset_jump + 1U] =
        (uint8_t)(reset_dispatch_address & 0xFFU);
    destination[reset_jump + 2U] =
        (uint8_t)((reset_dispatch_address >> 8U) & 0xFFU);
    destination[reset_one_jump + 1U] =
        (uint8_t)(reset_one_address & 0xFFU);
    destination[reset_one_jump + 2U] =
        (uint8_t)((reset_one_address >> 8U) & 0xFFU);
    destination[reset_two_jump + 1U] =
        (uint8_t)(reset_two_address & 0xFFU);
    destination[reset_two_jump + 2U] =
        (uint8_t)((reset_two_address >> 8U) & 0xFFU);
  }
  if (emitter.failed != 0) {
    return 0U;
  }
  for (size_t row = 0U; row < 8U; ++row) {
    const size_t tile0 = LF_COGMASTER_SMS_FIXTURE_TILE_OFFSET + row * 4U;
    const size_t tile1 =
        LF_COGMASTER_SMS_FIXTURE_TILE_OFFSET + 32U + row * 4U;
    destination[tile0] = UINT8_C(0xFF);
    destination[tile0 + 1U] = UINT8_C(0x00);
    destination[tile0 + 2U] = UINT8_C(0x00);
    destination[tile0 + 3U] = UINT8_C(0x00);
    destination[tile1] = UINT8_C(0x00);
    destination[tile1 + 1U] = UINT8_C(0xFF);
    destination[tile1 + 2U] = UINT8_C(0x00);
    destination[tile1 + 3U] = UINT8_C(0x00);
  }
  memcpy(destination + LF_COGMASTER_SMS_FIXTURE_CRAM_OFFSET, palette,
         sizeof(palette));
  for (size_t row = 0U; row < 24U; ++row) {
    for (size_t column = 0U; column < 32U; ++column) {
      const size_t offset = LF_COGMASTER_SMS_FIXTURE_NAME_TABLE_OFFSET +
                            (row * 32U + column) * 2U;
      destination[offset] = column < 16U ? UINT8_C(0) : UINT8_C(1);
      destination[offset + 1U] = UINT8_C(0);
    }
  }
  return LF_COGMASTER_SMS_FIXTURE_ROM_BYTES;
}

static size_t lf_build_cogmaster_sms_fixture(uint8_t *destination,
                                             size_t capacity) {
  return lf_build_cogmaster_sms_fixture_internal(destination, capacity, 0);
}

/* A distinct, header-valid original Sega mapper image with no cart-database
   identity. It reuses the normal SMS code and adds one guest mapper write in
   unused bank-0 space so the probe sees a real Sega board while persistence
   remains unclassified. */
static inline size_t lf_build_cogmaster_sms_unknown_mapper_fixture(
    uint8_t *destination, size_t capacity) {
  static const uint8_t signature[8] = {
      'T', 'M', 'R', ' ', 'S', 'E', 'G', 'A'};
  const size_t header_offset = (size_t)0x7FF0U;
  uint32_t checksum = 0U;
  if (destination == NULL || capacity < LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES) {
    return 0U;
  }
  memset(destination, UINT8_C(0xFF), LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES);
  if (lf_build_cogmaster_sms_fixture(destination,
                                     LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES) !=
      LF_COGMASTER_SMS_FIXTURE_ROM_BYTES) {
    return 0U;
  }

  /* Jump around the reset instruction that this separate test ROM installs
     at $1800, write the Sega mapper control register, then resume the base
     fixture at its original stack setup. */
  destination[0] = UINT8_C(0xC3); /* JP $1800 */
  destination[1] = UINT8_C(0x00);
  destination[2] = UINT8_C(0x18);
  destination[0x1800U] = UINT8_C(0x31); /* LD SP,$DFF0 */
  destination[0x1801U] = UINT8_C(0xF0);
  destination[0x1802U] = UINT8_C(0xDF);
  destination[0x1803U] = UINT8_C(0x3E); /* LD A,$08 */
  destination[0x1804U] = UINT8_C(0x08);
  destination[0x1805U] = UINT8_C(0x32); /* LD ($FFFC),A */
  destination[0x1806U] = UINT8_C(0xFC);
  destination[0x1807U] = UINT8_C(0xFF);
  destination[0x1808U] = UINT8_C(0xC3); /* JP $0001 */
  destination[0x1809U] = UINT8_C(0x01);
  destination[0x180AU] = UINT8_C(0x00);

  memcpy(destination + header_offset, signature, sizeof(signature));
  destination[header_offset + 10U] = 0U;
  destination[header_offset + 11U] = 0U;
  destination[header_offset + 12U] = 0U;
  destination[header_offset + 13U] = 0U;
  destination[header_offset + 14U] = 0U;
  destination[header_offset + 15U] = UINT8_C(0x4C); /* SMS export, 32 KiB */
  for (size_t index = 0U; index < header_offset; ++index) {
    checksum += (uint32_t)destination[index];
  }
  destination[header_offset + 10U] = (uint8_t)(checksum & UINT32_C(0xFF));
  destination[header_offset + 11U] = (uint8_t)(checksum >> 8U);
  return LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES;
}

static inline size_t lf_build_cogmaster_sms_input_fixture(uint8_t *destination,
                                                           size_t capacity) {
  return lf_build_cogmaster_sms_fixture_internal(destination, capacity, 1);
}

static inline size_t lf_build_cogmaster_sms_mode_fixture(
    uint8_t *destination, size_t capacity, uint8_t register_one) {
  if (register_one == UINT8_C(0x50)) {
    return lf_build_cogmaster_sms_fixture_internal(destination, capacity, 3);
  }
  if (register_one == UINT8_C(0x48)) {
    return lf_build_cogmaster_sms_fixture_internal(destination, capacity, 4);
  }
  return 0U;
}

#endif
