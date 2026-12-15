#ifdef LF_COGMASTER_TEST_VERSION_MISMATCH
#include <libfuturo/libfuturo.h>

#include <stdio.h>
#include <stdlib.h>

int main(void) {
  lf_instance *instance = NULL;
  const lf_status status =
      lf_create("cogmaster-sms-ntsc-v1", NULL, &instance);
  if (status != LF_UNSUPPORTED || instance != NULL) {
    (void)lf_destroy(&instance);
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: version mismatch status=%u\n",
                  (unsigned int)status);
    return EXIT_FAILURE;
  }
  (void)puts("cogmaster_sms_reference: version mismatch rejected before core create");
  return EXIT_SUCCESS;
}
#else
#include <cogmaster.h>

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "sha256.h"
#include "installed-consumer/cogmaster_sms_fixture.h"

#define LF_COGMASTER_REFERENCE_FRAMES 14U
#define LF_COGMASTER_REFERENCE_VIDEO_BYTES ((size_t)256U * 192U * 3U)
#define LF_COGMASTER_REFERENCE_AUDIO_SAMPLES 802U
#define LF_COGMASTER_REFERENCE_AUDIO_TOTAL \
  ((size_t)LF_COGMASTER_REFERENCE_FRAMES * \
   (size_t)LF_COGMASTER_REFERENCE_AUDIO_SAMPLES)

static void *reference_allocate(void *user, size_t bytes) {
  (void)user;
  return malloc(bytes);
}

static void reference_deallocate(void *user, void *allocation, size_t bytes) {
  (void)user;
  (void)bytes;
  free(allocation);
}

static void print_digest(const uint8_t digest[32]) {
  for (size_t index = 0U; index < 32U; ++index) {
    (void)printf("%02x", (unsigned int)digest[index]);
  }
}

int main(void) {
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  uint8_t video[LF_COGMASTER_REFERENCE_VIDEO_BYTES];
  uint8_t pcm[LF_COGMASTER_REFERENCE_AUDIO_TOTAL * 2U];
  uint8_t video_digest[32];
  uint8_t audio_digest[32];
  uint8_t rom_digest[32];
  uint16_t pixels[256U * 192U];
  int16_t samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  cogmaster *machine = NULL;
  cogmaster_config config = {0};
  cogmaster_media media = {0};
  cogmaster_info info = {.size = (uint32_t)sizeof(info)};
  cogmaster_frame frame = {0};
  cogmaster_audio audio = {0};
  cogmaster_fault fault = {.size = (uint32_t)sizeof(fault)};
  size_t audio_sample_count = 0U;
  uint32_t display_enabled = 0U;
  int audio_min = INT16_MAX;
  int audio_max = INT16_MIN;
  const size_t rom_size =
      lf_build_cogmaster_sms_fixture(rom, sizeof(rom));

  if (rom_size != sizeof(rom)) {
    (void)fprintf(stderr, "cogmaster_sms_reference: fixture generation failed\n");
    return EXIT_FAILURE;
  }
  config.size = (uint32_t)sizeof(config);
  config.allocator.alloc = reference_allocate;
  config.allocator.free = reference_deallocate;
  if (cogmaster_create(&config, &machine) != COGMASTER_STATUS_OK ||
      machine == NULL) {
    (void)fprintf(stderr, "cogmaster_sms_reference: create failed\n");
    return EXIT_FAILURE;
  }
  media.size = (uint32_t)sizeof(media);
  media.image = rom;
  media.image_size = rom_size;
  media.machine = COGMASTER_MACHINE_SMS2;
  media.region = COGMASTER_REGION_EXPORT;
  media.tv = COGMASTER_TV_NTSC;
  media.video_mode = COGMASTER_VIDEO_SMS;
  media.fm = COGMASTER_FM_OFF;
  if (cogmaster_load(machine, &media) != COGMASTER_STATUS_OK ||
      cogmaster_get_info(machine, &info) != COGMASTER_STATUS_OK ||
      info.field_w != 256U || info.field_h != 192U ||
      info.audio_channels != 1U || info.fm != COGMASTER_FM_OFF) {
    (void)cogmaster_destroy(machine);
    (void)fprintf(stderr, "cogmaster_sms_reference: profile mismatch\n");
    return EXIT_FAILURE;
  }
  for (uint32_t index = 0U; index < LF_COGMASTER_REFERENCE_FRAMES; ++index) {
    cogmaster_input input = {.size = (uint32_t)sizeof(input)};
    cogmaster_run_result result = {.size = (uint32_t)sizeof(result)};
    if (cogmaster_set_input(machine, &input) != COGMASTER_STATUS_OK ||
        cogmaster_run_frame(machine, &result) != COGMASTER_STATUS_OK ||
        result.stop != COGMASTER_STOP_FRAME) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_sms_reference: frame %u failed\n",
                    (unsigned int)index);
      return EXIT_FAILURE;
    }
    audio.size = (uint32_t)sizeof(audio);
    audio.samples = samples;
    audio.capacity = LF_COGMASTER_REFERENCE_AUDIO_SAMPLES;
    if (cogmaster_get_audio(machine, &audio) != COGMASTER_STATUS_OK ||
        audio.channels != 1U || audio.dropped != 0U ||
        (audio.written != 801U && audio.written != 802U) ||
        audio.written > LF_COGMASTER_REFERENCE_AUDIO_SAMPLES ||
        audio_sample_count + (size_t)audio.written >
            LF_COGMASTER_REFERENCE_AUDIO_TOTAL) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_sms_reference: audio frame %u failed\n",
                    (unsigned int)index);
      return EXIT_FAILURE;
    }
    for (size_t sample = 0U; sample < (size_t)audio.written; ++sample) {
      const uint16_t value = (uint16_t)samples[sample];
      const int sample_value = (int)samples[sample];
      pcm[audio_sample_count * 2U] =
          (uint8_t)(value & UINT16_C(0x00FF));
      pcm[audio_sample_count * 2U + 1U] = (uint8_t)(value >> 8U);
      if (sample_value < audio_min) {
        audio_min = sample_value;
      }
      if (sample_value > audio_max) {
        audio_max = sample_value;
      }
      audio_sample_count += 1U;
    }
    display_enabled = result.display_enabled;
  }
  frame.size = (uint32_t)sizeof(frame);
  frame.pixels = pixels;
  frame.pitch_bytes = 256U * (uint32_t)sizeof(pixels[0]);
  frame.flags = COGMASTER_FRAME_FULL_FIELD;
  audio.size = (uint32_t)sizeof(audio);
  audio.samples = samples;
  audio.capacity = LF_COGMASTER_REFERENCE_AUDIO_SAMPLES;
  {
    const cogmaster_status frame_status = cogmaster_get_frame(machine, &frame);
    if (frame_status != COGMASTER_STATUS_OK ||
        frame.x != 0U || frame.y != 0U || frame.w != 256U ||
        frame.h != 192U || frame.field_h != 192U) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_sms_reference: output query failed "
                    "frame_status=%u rect=%u,%u %ux%u field=%u "
                    "audio_status=drained-per-frame channels=%u dropped=%u "
                    "written=%u\n",
                    (unsigned int)frame_status, frame.x, frame.y, frame.w,
                    frame.h, frame.field_h, audio.channels, audio.dropped,
                    audio.written);
      return EXIT_FAILURE;
    }
  }
  for (size_t y = 0U; y < 192U; ++y) {
    for (size_t x = 0U; x < 256U; ++x) {
      const uint16_t pixel = pixels[y * 256U + x];
      const size_t offset = (y * 256U + x) * 3U;
      const uint8_t red = (uint8_t)((pixel & UINT16_C(0x000F)) * 17U);
      const uint8_t green =
          (uint8_t)(((pixel >> 4U) & UINT16_C(0x000F)) * 17U);
      const uint8_t blue =
          (uint8_t)(((pixel >> 8U) & UINT16_C(0x000F)) * 17U);
      video[offset] = red;
      video[offset + 1U] = green;
      video[offset + 2U] = blue;
    }
  }
  if (!lf_sha256_bytes(rom, rom_size, rom_digest) ||
      !lf_sha256_bytes(video, sizeof(video), video_digest) ||
      !lf_sha256_bytes(pcm, audio_sample_count * 2U, audio_digest)) {
    (void)cogmaster_destroy(machine);
    (void)fprintf(stderr, "cogmaster_sms_reference: digest failed\n");
    return EXIT_FAILURE;
  }
  (void)cogmaster_get_fault(machine, &fault);
  if (display_enabled != 1U || audio_sample_count != 11214U ||
      audio_min >= 0 || audio_max <= 0 ||
      pixels[32U * 256U + 32U] != UINT16_C(0x000F) ||
      pixels[32U * 256U + 224U] != UINT16_C(0x00F0) ||
      fault.present != 0U) {
    (void)cogmaster_destroy(machine);
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: fixture behavior mismatch\n");
    return EXIT_FAILURE;
  }
  (void)printf("cogmaster_sms_reference: frames=%u display=%u audio=%u ",
               (unsigned int)LF_COGMASTER_REFERENCE_FRAMES,
               (unsigned int)display_enabled,
               (unsigned int)audio_sample_count);
  (void)printf("pixels=(%04x,%04x) backdrop=%04x fault=%u/%u/%u "
               "audio_range=(%d,%d) "
               "video_sha256=",
               (unsigned int)pixels[32U * 256U + 32U],
               (unsigned int)pixels[32U * 256U + 224U],
               (unsigned int)frame.backdrop_rgb444,
               (unsigned int)fault.present, (unsigned int)fault.device,
               (unsigned int)fault.kind, audio_min, audio_max);
  print_digest(video_digest);
  (void)printf(" pcm_sha256=");
  print_digest(audio_digest);
  (void)printf(" rom_sha256=");
  print_digest(rom_digest);
  (void)putchar('\n');
  (void)cogmaster_destroy(machine);
  return EXIT_SUCCESS;
}
#endif
