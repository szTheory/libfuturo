/* SPDX-License-Identifier: Apache-2.0 */
/* Emits only project-authored, generated A78 diagnostics for local browser tests. */
#include "muhtari_reset_fixture.h"
#include "muhtari_select_fixture.h"
#include "muhtari_two_button_fixture.h"
#include "muhtari_web_fixture.h"

#include <stdio.h>
#include <string.h>

typedef size_t (*fixture_builder)(uint8_t *, size_t);

typedef struct fixture_spec {
  const char *name;
  fixture_builder build;
  size_t expected_bytes;
} fixture_spec;

static const fixture_spec FIXTURES[] = {
    {"controls.a78", lf_build_muhtari_web_fixture,
     LF_MUHTARI_FIXTURE_TOTAL_BYTES},
    {"buttons.a78", lf_build_muhtari_two_button_fixture,
     LF_MUHTARI_TWO_BUTTON_FIXTURE_TOTAL_BYTES},
    {"reset.a78", lf_build_muhtari_reset_fixture,
     LF_MUHTARI_RESET_FIXTURE_TOTAL_BYTES},
    {"select.a78", lf_build_muhtari_select_fixture,
     LF_MUHTARI_SELECT_FIXTURE_TOTAL_BYTES},
};

static int write_fixture(const char *directory, const fixture_spec *fixture) {
  uint8_t bytes[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  char path[4096];
  const int path_length = snprintf(path, sizeof(path), "%s/%s", directory,
                                   fixture->name);
  if (fixture->expected_bytes > sizeof(bytes) || path_length < 0 ||
      (size_t)path_length >= sizeof(path)) {
    return 0;
  }
  const size_t count = fixture->build(bytes, sizeof(bytes));
  if (count != fixture->expected_bytes) return 0;
  FILE *output = fopen(path, "wb");
  if (output == NULL) return 0;
  int success = fwrite(bytes, 1U, count, output) == count;
  if (fclose(output) != 0) success = 0;
  memset(bytes, 0, sizeof(bytes));
  return success;
}

static int write_small_file(const char *directory, const char *name,
                            const uint8_t *bytes, size_t count) {
  char path[4096];
  const int path_length = snprintf(path, sizeof(path), "%s/%s", directory,
                                   name);
  if (path_length < 0 || (size_t)path_length >= sizeof(path)) {
    return 0;
  }
  FILE *output = fopen(path, "wb");
  if (output == NULL) return 0;
  if (count > 0U && fwrite(bytes, 1U, count, output) != count) {
    (void)fclose(output);
    return 0;
  }
  return fclose(output) == 0;
}

static int write_oversized_file(const char *directory) {
  static const uint8_t zeroes[16384] = {0U};
  char path[4096];
  size_t remaining = 1048705U;
  const int path_length =
      snprintf(path, sizeof(path), "%s/oversized.a78", directory);
  if (path_length < 0 || (size_t)path_length >= sizeof(path)) {
    return 0;
  }
  FILE *output = fopen(path, "wb");
  if (output == NULL) return 0;
  while (remaining > 0U) {
    const size_t count = remaining < sizeof(zeroes) ? remaining : sizeof(zeroes);
    if (fwrite(zeroes, 1U, count, output) != count) {
      (void)fclose(output);
      return 0;
    }
    remaining -= count;
  }
  return fclose(output) == 0;
}

int main(int argc, char **argv) {
  if (argc != 2 || argv[1] == NULL || argv[1][0] == '\0') {
    (void)fprintf(stderr, "usage: mac-player-fixtures OUTPUT_DIRECTORY\n");
    return 2;
  }
  for (size_t index = 0U; index < sizeof(FIXTURES) / sizeof(FIXTURES[0]); ++index) {
    if (!write_fixture(argv[1], &FIXTURES[index])) {
      (void)fprintf(stderr, "fixture generation failed\n");
      return 1;
    }
  }
  static const uint8_t malformed[] = {0x41U, 0x37U, 0x38U};
  static const uint8_t wrong_extension[] = {0x00U, 0x01U, 0x02U};
  if (!write_small_file(argv[1], "malformed.a78", malformed,
                         sizeof(malformed)) ||
      !write_small_file(argv[1], "empty.a78", NULL, 0U) ||
      !write_small_file(argv[1], "wrong.bin", wrong_extension,
                         sizeof(wrong_extension)) ||
      !write_oversized_file(argv[1])) {
    (void)fprintf(stderr, "fixture generation failed\n");
    return 1;
  }
  (void)printf("mac_player_fixtures: generated=4 negative_controls=4 result=pass\n");
  return 0;
}
