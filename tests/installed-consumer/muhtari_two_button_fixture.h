#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_TWO_BUTTON_FIXTURE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_TWO_BUTTON_FIXTURE_H

#include <stddef.h>
#include <stdint.h>
#include <string.h>

#define LF_MUHTARI_TWO_BUTTON_FIXTURE_HEADER_BYTES 128U
#define LF_MUHTARI_TWO_BUTTON_FIXTURE_ROM_BYTES (16U * 1024U)
#define LF_MUHTARI_TWO_BUTTON_FIXTURE_TOTAL_BYTES \
  (LF_MUHTARI_TWO_BUTTON_FIXTURE_HEADER_BYTES + \
   LF_MUHTARI_TWO_BUTTON_FIXTURE_ROM_BYTES)
#define LF_MUHTARI_TWO_BUTTON_VIDEO_WIDTH 320U
#define LF_MUHTARI_TWO_BUTTON_VIDEO_HEIGHT 242U

typedef struct lf_muhtari_two_button_oracle_case {
  uint32_t buttons;
  uint8_t background;
} lf_muhtari_two_button_oracle_case;

/* Independent expected values follow the documented pins: INPT0/1 are port
   0 right/left, INPT2/3 are port 1 right/left, and D7 is 1 while pressed. */
static const lf_muhtari_two_button_oracle_case
    lf_muhtari_two_button_oracle_cases[] = {
        {UINT32_C(0x0000), UINT8_C(0x40)},
        {UINT32_C(0x0001), UINT8_C(0x41)},
        {UINT32_C(0x0002), UINT8_C(0x42)},
        {UINT32_C(0x0003), UINT8_C(0x43)},
        {UINT32_C(0x0100), UINT8_C(0x44)},
        {UINT32_C(0x0101), UINT8_C(0x45)},
        {UINT32_C(0x0102), UINT8_C(0x46)},
        {UINT32_C(0x0103), UINT8_C(0x47)},
        {UINT32_C(0x0200), UINT8_C(0x48)},
        {UINT32_C(0x0201), UINT8_C(0x49)},
        {UINT32_C(0x0202), UINT8_C(0x4A)},
        {UINT32_C(0x0203), UINT8_C(0x4B)},
        {UINT32_C(0x0300), UINT8_C(0x4C)},
        {UINT32_C(0x0301), UINT8_C(0x4D)},
        {UINT32_C(0x0302), UINT8_C(0x4E)},
        {UINT32_C(0x0303), UINT8_C(0x4F)},
    };

static inline int lf_muhtari_two_button_oracle_image_matches(
    const uint8_t *video, size_t stride, uint8_t expected_background) {
  if (video == NULL || stride < (size_t)LF_MUHTARI_TWO_BUTTON_VIDEO_WIDTH) {
    return 0;
  }
  for (size_t y = 0U; y < (size_t)LF_MUHTARI_TWO_BUTTON_VIDEO_HEIGHT; ++y) {
    for (size_t x = 0U; x < (size_t)LF_MUHTARI_TWO_BUTTON_VIDEO_WIDTH; ++x) {
      if (video[y * stride + x] != expected_background) {
        return 0;
      }
    }
  }
  return 1;
}

/* Generated 6502 diagnostic. CTLSWB=$14 and SWCHB=$00 drive PB2/PB4 low,
   selecting two-button mode on both ports. The loop reads INPT0..INPT3 D7;
   each pressed ProLine button raises its corresponding input pin, so ORA
   adds a distinct 1/2/4/8 value to BACKGRND. */
static const uint8_t lf_muhtari_two_button_fixture_program[] = {
    0x78U, 0xD8U,                         /* SEI, CLD */
    0xA9U, 0x06U, 0x8DU, 0x01U, 0x00U,  /* INPTCTRL: MARIA and cart, TIA-EN clear */
    0xA9U, 0x14U, 0x8DU, 0x83U, 0x02U,  /* CTLSWB: PB2/PB4 outputs */
    0xA9U, 0x00U, 0x8DU, 0x81U, 0x02U,  /* SWCHB: PB2/PB4 low */
    0xA9U, 0x40U,                         /* loop: base color */
    0x2CU, 0x08U, 0x00U, 0x10U, 0x02U, 0x09U, 0x01U,
    0x2CU, 0x09U, 0x00U, 0x10U, 0x02U, 0x09U, 0x02U,
    0x2CU, 0x0AU, 0x00U, 0x10U, 0x02U, 0x09U, 0x04U,
    0x2CU, 0x0BU, 0x00U, 0x10U, 0x02U, 0x09U, 0x08U,
    0x8DU, 0x20U, 0x00U,                  /* BACKGRND */
    0x4CU, 0x11U, 0xC0U                   /* repeat button-pin reads */
};

/* Project-owned A78-v1 image with no external BIOS or firmware. The
   adapter's selected API 7 default must override the declared joystick
   devices with ProLine on both ports. */
static inline size_t lf_build_muhtari_two_button_fixture(
    uint8_t *destination, size_t capacity) {
  static const uint8_t magic[9] = {'A', 'T', 'A', 'R', 'I', '7', '8', '0', '0'};
  static const char title[] = "libfuturo two button pins";
  const size_t header_bytes =
      (size_t)LF_MUHTARI_TWO_BUTTON_FIXTURE_HEADER_BYTES;
  const size_t rom_bytes = (size_t)LF_MUHTARI_TWO_BUTTON_FIXTURE_ROM_BYTES;
  const size_t total_bytes = (size_t)LF_MUHTARI_TWO_BUTTON_FIXTURE_TOTAL_BYTES;
  const size_t vector_offset = rom_bytes - 6U;
  const uint16_t reset_vector = UINT16_C(0xC000);
  if (destination == NULL || capacity < total_bytes ||
      sizeof(lf_muhtari_two_button_fixture_program) > rom_bytes ||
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
  destination[55] = 5U; /* MUHTARI_PORT_JOYSTICK; overridden by API 7. */
  destination[56] = 5U;
  memset(destination + header_bytes, 0xEA, rom_bytes);
  memcpy(destination + header_bytes, lf_muhtari_two_button_fixture_program,
         sizeof(lf_muhtari_two_button_fixture_program));
  for (size_t vector = 0U; vector < 6U; vector += 2U) {
    const size_t at = header_bytes + vector_offset + vector;
    destination[at] = (uint8_t)(reset_vector & UINT16_C(0x00FF));
    destination[at + 1U] = (uint8_t)(reset_vector >> 8U);
  }
  return total_bytes;
}

#endif
