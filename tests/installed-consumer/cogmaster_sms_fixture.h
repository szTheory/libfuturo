#ifndef LIBFUTURO_COGMASTER_SMS_FIXTURE_H
#define LIBFUTURO_COGMASTER_SMS_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LF_COGMASTER_SMS_FIXTURE_ROM_BYTES ((size_t)16384U)
#define LF_COGMASTER_SMS_FIXTURE_TILE_OFFSET ((size_t)0x0200U)
#define LF_COGMASTER_SMS_FIXTURE_CRAM_OFFSET ((size_t)0x0300U)
#define LF_COGMASTER_SMS_FIXTURE_NAME_TABLE_OFFSET ((size_t)0x0400U)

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

static size_t lf_build_cogmaster_sms_fixture(uint8_t *destination,
                                             size_t capacity) {
  static const uint8_t palette[] = {UINT8_C(0x00), UINT8_C(0x03),
                                     UINT8_C(0x0C)};
  lf_cogmaster_sms_emitter emitter = {0};
  if (destination == NULL || capacity < LF_COGMASTER_SMS_FIXTURE_ROM_BYTES) {
    return 0U;
  }
  memset(destination, 0, LF_COGMASTER_SMS_FIXTURE_ROM_BYTES);
  emitter.bytes = destination;
  emitter.capacity = LF_COGMASTER_SMS_FIXTURE_TILE_OFFSET;

  /* Set up a deterministic Mode 4 name table, two solid tiles and palette. */
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xF3));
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
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0x18));
  lf_cogmaster_sms_emit(&emitter, UINT8_C(0xFE));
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

#endif
