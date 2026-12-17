/* SPDX-License-Identifier: Apache-2.0
 * Writes the project-generated 7800 test cartridges into a directory. */
#include <stdio.h>

#include "muhtari_fixture.h"
#include "muhtari_reset_fixture.h"
#include "muhtari_select_fixture.h"
#include "muhtari_two_button_fixture.h"

typedef size_t (*build_fn)(uint8_t *destination, size_t capacity);

static int write_fixture(const char *directory, const char *name,
                         build_fn build) {
  static uint8_t image[64U * 1024U];
  char path[4096];
  const size_t bytes = build(image, sizeof(image));
  const int length = snprintf(path, sizeof(path), "%s/%s", directory, name);
  FILE *file = NULL;
  int written = 0;
  if (bytes == 0U || length < 0 || (size_t)length >= sizeof(path)) {
    return 0;
  }
  file = fopen(path, "wb");
  if (file == NULL) {
    return 0;
  }
  written = fwrite(image, 1U, bytes, file) == bytes;
  return fclose(file) == 0 && written;
}

int main(int argc, char **argv) {
  if (argc != 2) {
    fputs("usage: make_fixtures <directory>\n", stderr);
    return 2;
  }
  return write_fixture(argv[1], "input.a78", lf_build_muhtari_fixture) &&
                 write_fixture(argv[1], "two-button.a78",
                               lf_build_muhtari_two_button_fixture) &&
                 write_fixture(argv[1], "reset.a78",
                               lf_build_muhtari_reset_fixture) &&
                 write_fixture(argv[1], "select.a78",
                               lf_build_muhtari_select_fixture)
             ? 0
             : 1;
}
