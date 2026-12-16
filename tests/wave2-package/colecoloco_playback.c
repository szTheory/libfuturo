#include <colecoloco.h>
#include <libfuturo/libfuturo.h>

#include <assert.h>
#include <stdio.h>
#include <string.h>

enum { WIDTH = CV_VIDEO_WIDTH, HEIGHT = CV_VIDEO_HEIGHT, ROW = WIDTH * 3 };

static void read_fixture(const char *path, uint8_t *bytes, size_t size) {
  FILE *file = fopen(path, "rb");
  assert(file != NULL);
  assert(fread(bytes, 1, size, file) == size);
  assert(fgetc(file) == EOF && !ferror(file));
  assert(fclose(file) == 0);
}

static unsigned compare_guest(const uint8_t *bundle, size_t size, int use_input) {
  const char *profile = "colecoloco-ntsc-v1";
  lf_profile metadata = {.struct_size = sizeof(metadata)};
  assert(lf_get_profile(profile, "wrong-configuration", &metadata) == LF_UNSUPPORTED);
  const cv_machine_config native_config = {
      .profile = CV_PROFILE_BASE_NTSC,
      .boot_route = CV_BOOT_NORMAL_FIRMWARE,
      .firmware = {bundle + 12, CV_FIRMWARE_SIZE_BYTES},
  };
  const cv_byte_span cart = {
      bundle + 12 + CV_FIRMWARE_SIZE_BYTES, CV_CARTRIDGE_SIZE_BYTES,
  };
  cv_machine *native = NULL;
  lf_instance *consumer = NULL;
  assert(cv_machine_create(&native_config, &native) == CV_STATUS_OK);
  assert(cv_machine_load_flat_cartridge(native, cart) == CV_STATUS_OK);
  assert(lf_create(profile, NULL, &consumer) == LF_OK);
  lf_load_request load = {
      .struct_size = sizeof(load), .content_data = bundle, .content_size_bytes = size,
  };
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  assert(lf_load(consumer, &load, &loaded) == LF_OK && loaded.loaded);
  load.configuration_id = "wrong-configuration";
  assert(lf_load(consumer, &load, &loaded) == LF_UNSUPPORTED && !loaded.loaded);
  load.configuration_id = NULL;
  --load.content_size_bytes;
  assert(lf_load(consumer, &load, &loaded) == LF_INVALID_ARGUMENT && !loaded.loaded);

  uint8_t video[ROW * HEIGHT], indexed[WIDTH * HEIGHT], palette[48];
  int16_t audio[802], expected_audio[802];
  assert(cv_get_palette_rgb888(CV_PROFILE_BASE_NTSC, palette, sizeof(palette)) ==
         CV_STATUS_OK);
  lf_run_request run = {
      .struct_size = sizeof(run), .work_units = 1,
      .video_data = video, .video_capacity_bytes = sizeof(video),
      .video_stride_bytes = ROW, .audio_data = audio, .audio_capacity_samples = 802,
  };
  unsigned active_samples = 0;
  unsigned picture = 0;
  for (uint64_t field = 0; field < 20; ++field) {
    const int fire = use_input && field >= 4 && field < 7;
    const int east = use_input && field >= 10 && field < 13;
    lf_input input = {.struct_size = sizeof(input),
                      .buttons = (fire ? 1u : 0u) | (east ? 0x80u : 0u)};
    cv_controller_inputs controller = {.ports = {{
        .directions = east ? CV_DIRECTION_EAST : 0,
        .fire_buttons = fire ? CV_FIRE_LEFT : 0,
    }}};
    assert(lf_set_input(consumer, &input) == LF_OK);
    assert(cv_machine_set_controller_inputs(native, &controller) == CV_STATUS_OK);
    cv_advance_result advance;
    assert(cv_machine_advance(native, CV_NTSC_FIELD_TICKS, &advance) == CV_STATUS_OK);
    lf_run_result result = {.struct_size = sizeof(result)};
    lf_status status = lf_advance(consumer, &run, &result);
    if (status != LF_OK) {
      fprintf(stderr, "ColecoVision public advance failed at field %llu with status %d\n",
              (unsigned long long)field + 1, status);
      assert(status == LF_OK);
    }
    assert(result.cumulative_units == field + 1 && result.actual_units == 1 &&
           result.sampled_buttons == input.buttons && result.video_valid && result.audio_valid);
    cv_video_frame_info frame;
    cv_audio_block_info block;
    assert(cv_machine_copy_video_frame(native, indexed, sizeof(indexed), &frame) == CV_STATUS_OK);
    assert(cv_machine_copy_audio_block(native, expected_audio, 802, &block) == CV_STATUS_OK);
    assert(result.audio_produced_samples == block.sample_count);
    assert(memcmp(audio, expected_audio, block.sample_count * sizeof(int16_t)) == 0);
    for (size_t sample = 0; sample < block.sample_count; ++sample) {
      active_samples += audio[sample] != 0;
    }
    for (size_t pixel = 0; pixel < sizeof(indexed); ++pixel) {
      assert(memcmp(video + pixel * 3, palette + indexed[pixel] * 3, 3) == 0);
      picture = picture * 16777619u ^ indexed[pixel];
    }
  }
  if (use_input) {
    assert(active_samples != 0);
  }
  assert(lf_destroy(&consumer) == LF_OK);
  cv_machine_destroy(native);
  return picture;
}

int main(int argc, char **argv) {
  if (argc != 3) {
    fprintf(stderr, "usage: colecoloco_playback <generated firmware.bin> <generated gem-grid.bin>\n");
    return 2;
  }
  uint8_t bundle[12 + CV_FIRMWARE_SIZE_BYTES + CV_CARTRIDGE_SIZE_BYTES] = {
      'C', 'V', 'B', '1', 0, 32, 0, 0, 0, 128, 0, 0,
  };
  read_fixture(argv[1], bundle + 12, CV_FIRMWARE_SIZE_BYTES);
  read_fixture(argv[2], bundle + 12 + CV_FIRMWARE_SIZE_BYTES, CV_CARTRIDGE_SIZE_BYTES);
  const unsigned neutral = compare_guest(bundle, sizeof(bundle), 0);
  assert(neutral != compare_guest(bundle, sizeof(bundle), 1));
  puts("colecoloco_playback: native RGB and PCM match, input changes guest output");
  return 0;
}
