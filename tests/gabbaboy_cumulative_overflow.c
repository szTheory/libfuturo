#include "libfuturo_internal.h"

#include "installed-consumer/gabbaboy_fixture.h"

#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define VIDEO_STRIDE 167U
#define VIDEO_CAPACITY ((size_t)VIDEO_STRIDE * 144U)
#define AUDIO_CAPACITY 1610U
#define VIDEO_SENTINEL UINT8_C(0xA5)
#define AUDIO_SENTINEL INT16_C(0x5A5A)

int main(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_CAPACITY];
  int16_t audio[AUDIO_CAPACITY];
  lf_instance *instance = NULL;
  const size_t rom_size = lf_build_gabbaboy_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom) ||
      lf_create("gabbaboy-dmg-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    (void)fprintf(stderr, "gabbaboy_cumulative_overflow: setup failed\n");
    return EXIT_FAILURE;
  }
  lf_load_request load_request = {
      .struct_size = sizeof(load_request),
      .content_data = rom,
      .content_size_bytes = rom_size,
  };
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  if (lf_load(instance, &load_request, &load_result) != LF_OK ||
      load_result.loaded != 1U ||
      lf_test_set_gabbaboy_cumulative_frames(instance, UINT32_MAX) != LF_OK) {
    (void)lf_destroy(&instance);
    (void)fprintf(stderr, "gabbaboy_cumulative_overflow: load or setup failed\n");
    return EXIT_FAILURE;
  }

  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t index = 0U; index < AUDIO_CAPACITY; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_CAPACITY,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = lf_advance(instance, &request, &result);
  int unchanged = 1;
  for (size_t index = 0U; index < sizeof(video); ++index) {
    unchanged &= video[index] == VIDEO_SENTINEL;
  }
  for (size_t index = 0U; index < AUDIO_CAPACITY; ++index) {
    unchanged &= audio[index] == AUDIO_SENTINEL;
  }
  const int accepted = status == LF_LIMIT_EXCEEDED &&
                       result.actual_units == 0U &&
                       result.cumulative_units == UINT32_MAX &&
                       result.video_valid == 0U && result.audio_valid == 0U &&
                       unchanged;
  (void)lf_destroy(&instance);
  if (!accepted) {
    (void)fprintf(stderr,
                  "gabbaboy_cumulative_overflow: status=%d actual=%u cumulative=%llu unchanged=%d\n",
                  (int)status, (unsigned)result.actual_units,
                  (unsigned long long)result.cumulative_units, unchanged);
    return EXIT_FAILURE;
  }
  (void)puts(
      "gabbaboy_cumulative_overflow: rejected-before-core result=pass");
  return EXIT_SUCCESS;
}
