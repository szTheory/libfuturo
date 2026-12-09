#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_CGB_MBC1_FIXTURE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_GABBABOY_CGB_MBC1_FIXTURE_H

#include <stddef.h>
#include <stdint.h>

#include "gabbaboy_fixture.h"

#define LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES (32U * 1024U)
#define LF_GABBABOY_CGB_MBC1_FIXTURE_RAM_BYTES 8192U

/* Keep the deterministic MBC1 battery guest, but give its native-CGB image a
 * separately named builder and independently checked cartridge declaration. */
static inline size_t lf_build_gabbaboy_cgb_mbc1_fixture(uint8_t *destination,
                                                        size_t capacity) {
  const size_t rom_bytes = (size_t)LF_GABBABOY_CGB_MBC1_FIXTURE_ROM_BYTES;
  if (destination == NULL || capacity < rom_bytes ||
      lf_build_gabbaboy_battery_fixture(destination, capacity) != rom_bytes) {
    return 0U;
  }

  destination[0x0143U] = 0x80U;
  uint8_t checksum = 0U;
  for (size_t index = 0x0134U; index <= 0x014CU; ++index) {
    checksum = (uint8_t)(checksum - destination[index] - 1U);
  }
  destination[0x014DU] = checksum;
  return rom_bytes;
}

#endif
