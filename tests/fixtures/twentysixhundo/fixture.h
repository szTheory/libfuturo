#ifndef LIBFUTURO_TWENTYSIXHUNDO_FIXTURE_H
#define LIBFUTURO_TWENTYSIXHUNDO_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LF_TWENTYSIXHUNDO_FIXTURE_BYTES 8192U
#define LF_TWENTYSIXHUNDO_FIXTURE_FRAME_LINES 262U
#define LF_TWENTYSIXHUNDO_FIXTURE_COLOR_CLOCKS_PER_LINE 228U
#define LF_TWENTYSIXHUNDO_FIXTURE_FRAME_COLOR_CLOCKS \
  (LF_TWENTYSIXHUNDO_FIXTURE_FRAME_LINES * \
   LF_TWENTYSIXHUNDO_FIXTURE_COLOR_CLOCKS_PER_LINE)

typedef enum lf_twentysixhundo_fixture_label {
  LF_TWENTYSIXHUNDO_FIXTURE_FRAME = 0,
  LF_TWENTYSIXHUNDO_FIXTURE_RIGHT,
  LF_TWENTYSIXHUNDO_FIXTURE_COLOR_STORE,
  LF_TWENTYSIXHUNDO_FIXTURE_FIRE,
  LF_TWENTYSIXHUNDO_FIXTURE_VOLUME_STORE,
  LF_TWENTYSIXHUNDO_FIXTURE_LINE,
  LF_TWENTYSIXHUNDO_FIXTURE_LABEL_COUNT
} lf_twentysixhundo_fixture_label;

typedef struct lf_twentysixhundo_fixture_fixup {
  size_t offset;
  lf_twentysixhundo_fixture_label label;
  uint8_t relative;
} lf_twentysixhundo_fixture_fixup;

typedef struct lf_twentysixhundo_fixture_emitter {
  uint8_t *bank;
  size_t offset;
  size_t fixup_count;
  size_t labels[LF_TWENTYSIXHUNDO_FIXTURE_LABEL_COUNT];
  uint8_t label_defined[LF_TWENTYSIXHUNDO_FIXTURE_LABEL_COUNT];
  lf_twentysixhundo_fixture_fixup fixups[16];
  int failed;
} lf_twentysixhundo_fixture_emitter;

static inline void lf_twentysixhundo_fixture_byte(
    lf_twentysixhundo_fixture_emitter *emitter, uint8_t value) {
  if (emitter == NULL || emitter->failed || emitter->offset >= 4096U) {
    if (emitter != NULL) {
      emitter->failed = 1;
    }
    return;
  }
  emitter->bank[emitter->offset++] = value;
}

static inline void lf_twentysixhundo_fixture_word(
    lf_twentysixhundo_fixture_emitter *emitter, uint16_t value) {
  lf_twentysixhundo_fixture_byte(emitter, (uint8_t)(value & 0xFFU));
  lf_twentysixhundo_fixture_byte(emitter, (uint8_t)(value >> 8U));
}

static inline void lf_twentysixhundo_fixture_mark(
    lf_twentysixhundo_fixture_emitter *emitter,
    lf_twentysixhundo_fixture_label label) {
  if (emitter == NULL || label >= LF_TWENTYSIXHUNDO_FIXTURE_LABEL_COUNT ||
      emitter->label_defined[label]) {
    if (emitter != NULL) {
      emitter->failed = 1;
    }
    return;
  }
  emitter->labels[label] = emitter->offset;
  emitter->label_defined[label] = 1U;
}

static inline void lf_twentysixhundo_fixture_add_fixup(
    lf_twentysixhundo_fixture_emitter *emitter,
    lf_twentysixhundo_fixture_label label, uint8_t relative) {
  if (emitter == NULL ||
      label >= LF_TWENTYSIXHUNDO_FIXTURE_LABEL_COUNT ||
      emitter->fixup_count >=
          sizeof(emitter->fixups) / sizeof(emitter->fixups[0])) {
    if (emitter != NULL) {
      emitter->failed = 1;
    }
    return;
  }
  emitter->fixups[emitter->fixup_count++] = (lf_twentysixhundo_fixture_fixup){
      .offset = emitter->offset,
      .label = label,
      .relative = relative,
  };
  if (relative != 0U) {
    lf_twentysixhundo_fixture_byte(emitter, 0U);
  } else {
    lf_twentysixhundo_fixture_word(emitter, 0U);
  }
}

static inline int lf_twentysixhundo_fixture_apply_fixups(
    lf_twentysixhundo_fixture_emitter *emitter) {
  if (emitter == NULL || emitter->failed) {
    return 0;
  }
  for (size_t index = 0U; index < emitter->fixup_count; ++index) {
    const lf_twentysixhundo_fixture_fixup *fixup =
        &emitter->fixups[index];
    size_t target = 0U;
    if (!emitter->label_defined[fixup->label]) {
      return 0;
    }
    target = emitter->labels[fixup->label];
    if (fixup->relative != 0U) {
      const ptrdiff_t displacement = (ptrdiff_t)target -
                                     (ptrdiff_t)(fixup->offset + 1U);
      if (displacement < INT8_MIN || displacement > INT8_MAX) {
        return 0;
      }
      emitter->bank[fixup->offset] = (uint8_t)(int8_t)displacement;
    } else {
      const uint16_t address = (uint16_t)(0xF000U + target);
      emitter->bank[fixup->offset] = (uint8_t)(address & 0xFFU);
      emitter->bank[fixup->offset + 1U] = (uint8_t)(address >> 8U);
    }
  }
  return 1;
}

/* Original one-screen color demo. Right changes the TIA background color;
 * Fire enables a TIA tone. Equal-cycle input paths keep the next WSYNC at the
 * same phase for neutral, right, and fire inputs. Each 262-line interval ends
 * with three VSYNC-high line starts and one falling boundary. */
static inline size_t lf_build_twentysixhundo_fixture(uint8_t *image,
                                                      size_t capacity) {
  lf_twentysixhundo_fixture_emitter emitter = {0};
  uint8_t *bank = NULL;
  if (image == NULL || capacity < LF_TWENTYSIXHUNDO_FIXTURE_BYTES) {
    return 0U;
  }
  memset(image, 0xEA, LF_TWENTYSIXHUNDO_FIXTURE_BYTES);
  bank = image + 4096U;
  emitter.bank = bank;

  lf_twentysixhundo_fixture_byte(&emitter, 0x78U); /* SEI */
  lf_twentysixhundo_fixture_byte(&emitter, 0xD8U); /* CLD */
  lf_twentysixhundo_fixture_byte(&emitter, 0xA2U); /* LDX #$FF */
  lf_twentysixhundo_fixture_byte(&emitter, 0xFFU);
  lf_twentysixhundo_fixture_byte(&emitter, 0x9AU); /* TXS */
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$00 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x00U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* STA VBLANK */
  lf_twentysixhundo_fixture_byte(&emitter, 0x01U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$04 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x04U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* STA AUDC0 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x15U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$0F */
  lf_twentysixhundo_fixture_byte(&emitter, 0x0FU);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* STA AUDF0 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x16U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$00 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x00U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* STA AUDV0 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x19U);

  lf_twentysixhundo_fixture_mark(&emitter,
                                 LF_TWENTYSIXHUNDO_FIXTURE_FRAME);
  lf_twentysixhundo_fixture_byte(&emitter, 0xADU); /* LDA $0280 / SWCHA */
  lf_twentysixhundo_fixture_word(&emitter, 0x0280U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x29U); /* AND #$80 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x80U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xF0U); /* BEQ right */
  lf_twentysixhundo_fixture_add_fixup(
      &emitter, LF_TWENTYSIXHUNDO_FIXTURE_RIGHT, 1U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$4C */
  lf_twentysixhundo_fixture_byte(&emitter, 0x4CU);
  lf_twentysixhundo_fixture_byte(&emitter, 0x24U); /* BIT $80: 3 cycles */
  lf_twentysixhundo_fixture_byte(&emitter, 0x80U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xEAU); /* NOP */
  lf_twentysixhundo_fixture_byte(&emitter, 0x4CU); /* JMP color store */
  lf_twentysixhundo_fixture_add_fixup(
      &emitter, LF_TWENTYSIXHUNDO_FIXTURE_COLOR_STORE, 0U);
  lf_twentysixhundo_fixture_mark(&emitter,
                                 LF_TWENTYSIXHUNDO_FIXTURE_RIGHT);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$8C */
  lf_twentysixhundo_fixture_byte(&emitter, 0x8CU);
  lf_twentysixhundo_fixture_byte(&emitter, 0xEAU); /* NOP */
  lf_twentysixhundo_fixture_byte(&emitter, 0xEAU); /* NOP */
  lf_twentysixhundo_fixture_byte(&emitter, 0x4CU); /* JMP color store */
  lf_twentysixhundo_fixture_add_fixup(
      &emitter, LF_TWENTYSIXHUNDO_FIXTURE_COLOR_STORE, 0U);
  lf_twentysixhundo_fixture_mark(&emitter,
                                 LF_TWENTYSIXHUNDO_FIXTURE_COLOR_STORE);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* STA COLUBK */
  lf_twentysixhundo_fixture_byte(&emitter, 0x09U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xADU); /* LDA $000C / INPT4 */
  lf_twentysixhundo_fixture_word(&emitter, 0x000CU);
  lf_twentysixhundo_fixture_byte(&emitter, 0x29U); /* AND #$80 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x80U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xF0U); /* BEQ fire */
  lf_twentysixhundo_fixture_add_fixup(
      &emitter, LF_TWENTYSIXHUNDO_FIXTURE_FIRE, 1U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$00 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x00U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x24U); /* BIT $80 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x80U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x4CU); /* JMP volume store */
  lf_twentysixhundo_fixture_add_fixup(
      &emitter, LF_TWENTYSIXHUNDO_FIXTURE_VOLUME_STORE, 0U);
  lf_twentysixhundo_fixture_mark(&emitter,
                                 LF_TWENTYSIXHUNDO_FIXTURE_FIRE);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$0F */
  lf_twentysixhundo_fixture_byte(&emitter, 0x0FU);
  lf_twentysixhundo_fixture_byte(&emitter, 0xEAU); /* NOP */
  lf_twentysixhundo_fixture_byte(&emitter, 0xEAU); /* NOP */
  lf_twentysixhundo_fixture_byte(&emitter, 0x4CU); /* JMP volume store */
  lf_twentysixhundo_fixture_add_fixup(
      &emitter, LF_TWENTYSIXHUNDO_FIXTURE_VOLUME_STORE, 0U);
  lf_twentysixhundo_fixture_mark(&emitter,
                                 LF_TWENTYSIXHUNDO_FIXTURE_VOLUME_STORE);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* STA AUDV0 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x19U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA2U); /* LDX #$00 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x00U);
  lf_twentysixhundo_fixture_mark(&emitter,
                                 LF_TWENTYSIXHUNDO_FIXTURE_LINE);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* STA WSYNC */
  lf_twentysixhundo_fixture_byte(&emitter, 0x02U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xCAU); /* DEX */
  lf_twentysixhundo_fixture_byte(&emitter, 0xD0U); /* BNE line */
  lf_twentysixhundo_fixture_add_fixup(
      &emitter, LF_TWENTYSIXHUNDO_FIXTURE_LINE, 1U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* WSYNC x3 before pulse */
  lf_twentysixhundo_fixture_byte(&emitter, 0x02U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x02U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x02U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$02 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x02U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* STA VSYNC */
  lf_twentysixhundo_fixture_byte(&emitter, 0x00U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* WSYNC x3 high */
  lf_twentysixhundo_fixture_byte(&emitter, 0x02U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x02U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x02U);
  lf_twentysixhundo_fixture_byte(&emitter, 0xA9U); /* LDA #$00 */
  lf_twentysixhundo_fixture_byte(&emitter, 0x00U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x85U); /* STA VSYNC */
  lf_twentysixhundo_fixture_byte(&emitter, 0x00U);
  lf_twentysixhundo_fixture_byte(&emitter, 0x4CU); /* JMP frame */
  lf_twentysixhundo_fixture_add_fixup(
      &emitter, LF_TWENTYSIXHUNDO_FIXTURE_FRAME, 0U);

  if (!lf_twentysixhundo_fixture_apply_fixups(&emitter)) {
    return 0U;
  }
  bank[0xFFCU] = 0x00U;
  bank[0xFFDU] = 0xF0U;
  bank[0xFFEU] = 0x00U;
  bank[0xFFFU] = 0xF0U;
  return LF_TWENTYSIXHUNDO_FIXTURE_BYTES;
}

#endif
