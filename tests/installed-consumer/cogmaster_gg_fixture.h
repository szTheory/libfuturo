#ifndef LIBFUTURO_COGMASTER_GG_FIXTURE_H
#define LIBFUTURO_COGMASTER_GG_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LF_COGMASTER_GG_FIXTURE_ROM_BYTES ((size_t)16384U)
#define LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET ((size_t)0x3FF0U)
#define LF_COGMASTER_GG_FIXTURE_TILE_OFFSET ((size_t)0x0500U)
#define LF_COGMASTER_GG_FIXTURE_CRAM_OFFSET ((size_t)0x0600U)
#define LF_COGMASTER_GG_FIXTURE_NAME_TABLE_OFFSET ((size_t)0x0700U)

typedef struct lf_cogmaster_gg_emitter {
  uint8_t *bytes;
  size_t capacity;
  size_t used;
  int failed;
} lf_cogmaster_gg_emitter;

static void lf_cogmaster_gg_emit(lf_cogmaster_gg_emitter *emitter,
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

static void lf_cogmaster_gg_emit_vdp_register(
    lf_cogmaster_gg_emitter *emitter, uint8_t value, uint8_t reg) {
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(emitter, value);
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xBF));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(emitter, (uint8_t)(UINT8_C(0x80) | reg));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xBF));
}

static void lf_cogmaster_gg_emit_vram_address(
    lf_cogmaster_gg_emitter *emitter, uint16_t address) {
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(emitter, (uint8_t)(address & UINT16_C(0x00FF)));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xBF));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(
      emitter,
      (uint8_t)(((address >> 8U) & UINT16_C(0x003F)) | UINT16_C(0x0040)));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xBF));
}

static void lf_cogmaster_gg_emit_cram_address(
    lf_cogmaster_gg_emitter *emitter, uint8_t address) {
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(emitter, address);
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xBF));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xC0));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xBF));
}

static void lf_cogmaster_gg_emit_otir(lf_cogmaster_gg_emitter *emitter,
                                      size_t source_offset, uint8_t count) {
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x21));
  lf_cogmaster_gg_emit(emitter, (uint8_t)(source_offset & 0xFFU));
  lf_cogmaster_gg_emit(emitter,
                       (uint8_t)((source_offset >> 8U) & 0xFFU));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x06));
  lf_cogmaster_gg_emit(emitter, count);
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x7E));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xBE));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x23));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x10));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xFA));
}

static void lf_cogmaster_gg_emit_jump(lf_cogmaster_gg_emitter *emitter,
                                      uint8_t opcode, size_t target) {
  lf_cogmaster_gg_emit(emitter, opcode);
  lf_cogmaster_gg_emit(emitter, (uint8_t)(target & 0xFFU));
  lf_cogmaster_gg_emit(emitter, (uint8_t)((target >> 8U) & 0xFFU));
}

static void lf_cogmaster_gg_emit_psg(lf_cogmaster_gg_emitter *emitter,
                                     uint8_t value) {
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(emitter, value);
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x7F));
}

static void lf_cogmaster_gg_emit_color4(lf_cogmaster_gg_emitter *emitter,
                                        uint8_t low, uint8_t high) {
  lf_cogmaster_gg_emit_cram_address(emitter, UINT8_C(8));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(emitter, low);
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xBE));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(emitter, high);
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(emitter, UINT8_C(0xBE));
}

static size_t lf_build_cogmaster_gg_fixture_mode(uint8_t *destination,
                                                  size_t capacity,
                                                  int observe_input) {
  static const uint8_t signature[8] = {
      'T', 'M', 'R', ' ', 'S', 'E', 'G', 'A'};
  static const uint8_t colors[10] = {
      UINT8_C(0x00), UINT8_C(0x00), /* transparent black */
      UINT8_C(0x0F), UINT8_C(0x00), /* red */
      UINT8_C(0xF0), UINT8_C(0x00), /* green */
      UINT8_C(0x00), UINT8_C(0x0F), /* blue */
      UINT8_C(0x0F), UINT8_C(0x00), /* Start marker: released */
  };
  lf_cogmaster_gg_emitter emitter = {0};
  size_t loop_address = 0U;
  size_t released_address = 0U;
  size_t released_jump = 0U;
  size_t pressed_jump = 0U;
  size_t already_released_jump = 0U;
  size_t already_pressed_jump = 0U;
  size_t input_jumps[6] = {0U};
  size_t input_targets[6] = {0U};
  if (destination == NULL || capacity < LF_COGMASTER_GG_FIXTURE_ROM_BYTES) {
    return 0U;
  }
  memset(destination, 0, LF_COGMASTER_GG_FIXTURE_ROM_BYTES);
  destination[0] = UINT8_C(0xC3);
  destination[1] = UINT8_C(0x00);
  destination[2] = UINT8_C(0x10);

  emitter.bytes = destination;
  emitter.capacity = LF_COGMASTER_GG_FIXTURE_ROM_BYTES;
  emitter.used = (size_t)0x1000U;
  lf_cogmaster_gg_emit(&emitter, UINT8_C(0xF3)); /* DI */
  lf_cogmaster_gg_emit(&emitter, UINT8_C(0x31)); /* LD SP,DFF0 */
  lf_cogmaster_gg_emit(&emitter, UINT8_C(0xF0));
  lf_cogmaster_gg_emit(&emitter, UINT8_C(0xDF));
  lf_cogmaster_gg_emit_vdp_register(&emitter, UINT8_C(0xF6), UINT8_C(0));
  lf_cogmaster_gg_emit_vdp_register(&emitter, UINT8_C(0x20), UINT8_C(1));
  lf_cogmaster_gg_emit_vdp_register(&emitter, UINT8_C(0x0E), UINT8_C(2));
  lf_cogmaster_gg_emit_vdp_register(&emitter, UINT8_C(0x00), UINT8_C(7));
  lf_cogmaster_gg_emit_vram_address(&emitter, UINT16_C(0x0000));
  lf_cogmaster_gg_emit_otir(&emitter, LF_COGMASTER_GG_FIXTURE_TILE_OFFSET,
                            UINT8_C(160));
  lf_cogmaster_gg_emit_cram_address(&emitter, UINT8_C(0));
  lf_cogmaster_gg_emit_otir(&emitter, LF_COGMASTER_GG_FIXTURE_CRAM_OFFSET,
                            (uint8_t)sizeof(colors));
  lf_cogmaster_gg_emit_vram_address(&emitter, UINT16_C(0x3800));
  for (size_t block = 0U; block < 6U; ++block) {
    lf_cogmaster_gg_emit_otir(
        &emitter, LF_COGMASTER_GG_FIXTURE_NAME_TABLE_OFFSET + block * 256U,
        0U);
  }
  lf_cogmaster_gg_emit_vdp_register(&emitter, UINT8_C(0x60), UINT8_C(1));
  /* GG port 06 routes one distinct PSG tone to each stereo side. */
  lf_cogmaster_gg_emit(&emitter, UINT8_C(0x3E));
  lf_cogmaster_gg_emit(&emitter, UINT8_C(0x12));
  lf_cogmaster_gg_emit(&emitter, UINT8_C(0xD3));
  lf_cogmaster_gg_emit(&emitter, UINT8_C(0x06));
  lf_cogmaster_gg_emit_psg(&emitter, UINT8_C(0x84));
  lf_cogmaster_gg_emit_psg(&emitter, UINT8_C(0x00));
  lf_cogmaster_gg_emit_psg(&emitter, UINT8_C(0xAE));
  lf_cogmaster_gg_emit_psg(&emitter, UINT8_C(0x02));
  lf_cogmaster_gg_emit_psg(&emitter, UINT8_C(0xB0));
  lf_cogmaster_gg_emit_psg(&emitter, UINT8_C(0x90));
  lf_cogmaster_gg_emit_psg(&emitter, UINT8_C(0xFF));

  loop_address = emitter.used;
  if (observe_input != 0) {
    static const uint8_t native_masks[6] = {
        UINT8_C(0x01), UINT8_C(0x02), UINT8_C(0x04),
        UINT8_C(0x08), UINT8_C(0x10), UINT8_C(0x20)};
    static const uint8_t marker_colors[6][2] = {
        {UINT8_C(0xF0), UINT8_C(0x00)}, /* Up: green */
        {UINT8_C(0x00), UINT8_C(0x0F)}, /* Down: blue */
        {UINT8_C(0x0F), UINT8_C(0x00)}, /* Left: red */
        {UINT8_C(0xFF), UINT8_C(0x00)}, /* Right: yellow */
        {UINT8_C(0xF0), UINT8_C(0x0F)}, /* Button 1: cyan */
        {UINT8_C(0x0F), UINT8_C(0x0F)}, /* Button 2: magenta */
    };
    for (size_t index = 0U; index < 6U; ++index) {
      lf_cogmaster_gg_emit(&emitter, UINT8_C(0xDB)); /* IN A,(DC) */
      lf_cogmaster_gg_emit(&emitter, UINT8_C(0xDC));
      lf_cogmaster_gg_emit(&emitter, UINT8_C(0x2F)); /* pressed is 1 */
      lf_cogmaster_gg_emit(&emitter, UINT8_C(0xE6)); /* AND bit */
      lf_cogmaster_gg_emit(&emitter, native_masks[index]);
      input_jumps[index] = emitter.used;
      lf_cogmaster_gg_emit_jump(&emitter, UINT8_C(0xC2), 0U);
    }
    lf_cogmaster_gg_emit_color4(&emitter, UINT8_C(0x0F), UINT8_C(0x00));
    lf_cogmaster_gg_emit_jump(&emitter, UINT8_C(0xC3), loop_address);
    for (size_t index = 0U; index < 6U; ++index) {
      input_targets[index] = emitter.used;
      lf_cogmaster_gg_emit_color4(&emitter, marker_colors[index][0],
                                  marker_colors[index][1]);
      lf_cogmaster_gg_emit_jump(&emitter, UINT8_C(0xC3), loop_address);
    }
    for (size_t index = 0U; index < 6U; ++index) {
      destination[input_jumps[index] + 1U] =
          (uint8_t)(input_targets[index] & 0xFFU);
      destination[input_jumps[index] + 2U] =
          (uint8_t)((input_targets[index] >> 8U) & 0xFFU);
    }
  } else {
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0xDB)); /* IN A,(00) */
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x00));
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0xE6)); /* AND 80 */
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x80));
    released_jump = emitter.used;
    lf_cogmaster_gg_emit_jump(&emitter, UINT8_C(0xC2), 0U); /* JP NZ,release */
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x3A)); /* LD A,(C000) */
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x00));
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0xB7)); /* OR A */
    already_pressed_jump = emitter.used;
    lf_cogmaster_gg_emit_jump(&emitter, UINT8_C(0xC2), loop_address);
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x3E)); /* LD A,1 */
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x01));
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x32)); /* LD (C000),A */
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x00));
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_gg_emit_color4(&emitter, UINT8_C(0xF0), UINT8_C(0x00));
    pressed_jump = emitter.used;
    lf_cogmaster_gg_emit_jump(&emitter, UINT8_C(0xC3), loop_address);

    released_address = emitter.used;
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x3A)); /* LD A,(C000) */
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x00));
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0xB7)); /* OR A */
    already_released_jump = emitter.used;
    lf_cogmaster_gg_emit_jump(&emitter, UINT8_C(0xCA), loop_address);
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0xAF)); /* XOR A */
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x32)); /* LD (C000),A */
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0x00));
    lf_cogmaster_gg_emit(&emitter, UINT8_C(0xC0));
    lf_cogmaster_gg_emit_color4(&emitter, UINT8_C(0x0F), UINT8_C(0x00));
    lf_cogmaster_gg_emit_jump(&emitter, UINT8_C(0xC3), loop_address);
  }

  if (emitter.failed != 0) {
    return 0U;
  }
  if (observe_input == 0) {
    destination[released_jump + 1U] = (uint8_t)(released_address & 0xFFU);
    destination[released_jump + 2U] =
        (uint8_t)((released_address >> 8U) & 0xFFU);
    destination[pressed_jump + 1U] = (uint8_t)(loop_address & 0xFFU);
    destination[pressed_jump + 2U] =
        (uint8_t)((loop_address >> 8U) & 0xFFU);
    destination[already_pressed_jump + 1U] =
        (uint8_t)(loop_address & 0xFFU);
    destination[already_pressed_jump + 2U] =
        (uint8_t)((loop_address >> 8U) & 0xFFU);
    destination[already_released_jump + 1U] =
        (uint8_t)(loop_address & 0xFFU);
    destination[already_released_jump + 2U] =
        (uint8_t)((loop_address >> 8U) & 0xFFU);
  }

  for (size_t row = 0U; row < 8U; ++row) {
    const size_t tile1 = LF_COGMASTER_GG_FIXTURE_TILE_OFFSET + 32U + row * 4U;
    const size_t tile2 = LF_COGMASTER_GG_FIXTURE_TILE_OFFSET + 64U + row * 4U;
    const size_t tile3 = LF_COGMASTER_GG_FIXTURE_TILE_OFFSET + 96U + row * 4U;
    const size_t tile4 = LF_COGMASTER_GG_FIXTURE_TILE_OFFSET + 128U + row * 4U;
    destination[tile1] = UINT8_C(0xFF);
    destination[tile2 + 1U] = UINT8_C(0xFF);
    destination[tile3] = UINT8_C(0xFF);
    destination[tile3 + 1U] = UINT8_C(0xFF);
    destination[tile4 + 2U] = UINT8_C(0xFF);
  }
  memcpy(destination + LF_COGMASTER_GG_FIXTURE_CRAM_OFFSET, colors,
         sizeof(colors));
  for (size_t row = 0U; row < 24U; ++row) {
    for (size_t column = 0U; column < 32U; ++column) {
      const size_t offset = LF_COGMASTER_GG_FIXTURE_NAME_TABLE_OFFSET +
                            (row * 32U + column) * 2U;
      destination[offset] = UINT8_C(1);
      destination[offset + 1U] = UINT8_C(0);
    }
  }
  destination[LF_COGMASTER_GG_FIXTURE_NAME_TABLE_OFFSET +
              ((3U * 32U + 6U) * 2U)] = UINT8_C(2);
  destination[LF_COGMASTER_GG_FIXTURE_NAME_TABLE_OFFSET +
              ((3U * 32U + 25U) * 2U)] = UINT8_C(3);
  destination[LF_COGMASTER_GG_FIXTURE_NAME_TABLE_OFFSET +
              ((11U * 32U + 16U) * 2U)] = UINT8_C(4);

  memcpy(destination + LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET, signature,
         sizeof(signature));
  destination[LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET + 15U] = UINT8_C(0x6B);
  {
    uint16_t checksum = 0U;
    for (size_t index = 0U; index < LF_COGMASTER_GG_FIXTURE_ROM_BYTES;
         ++index) {
      if (index < LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET ||
          index >= LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET + 16U) {
        checksum = (uint16_t)(checksum + destination[index]);
      }
    }
    destination[LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET + 10U] =
        (uint8_t)(checksum & UINT16_C(0x00FF));
    destination[LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET + 11U] =
        (uint8_t)(checksum >> 8U);
  }
  return LF_COGMASTER_GG_FIXTURE_ROM_BYTES;
}

static size_t lf_build_cogmaster_gg_fixture(uint8_t *destination,
                                             size_t capacity) {
  return lf_build_cogmaster_gg_fixture_mode(destination, capacity, 0);
}

static size_t lf_build_cogmaster_gg_input_fixture(uint8_t *destination,
                                                   size_t capacity) {
  return lf_build_cogmaster_gg_fixture_mode(destination, capacity, 1);
}

#endif
