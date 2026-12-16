#define _POSIX_C_SOURCE 200809L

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
#include <sys/utsname.h>
#include <time.h>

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

static int run_control_frame(cogmaster *machine,
                             const cogmaster_input *input,
                             int16_t samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES],
                             uint32_t *written) {
  cogmaster_run_result result = {.size = (uint32_t)sizeof(result)};
  cogmaster_audio audio = {.size = (uint32_t)sizeof(audio)};
  if (cogmaster_set_input(machine, input) != COGMASTER_STATUS_OK ||
      cogmaster_run_frame(machine, &result) != COGMASTER_STATUS_OK ||
      result.stop != COGMASTER_STOP_FRAME) {
    return 0;
  }
  audio.samples = samples;
  audio.capacity = LF_COGMASTER_REFERENCE_AUDIO_SAMPLES;
  if (cogmaster_get_audio(machine, &audio) != COGMASTER_STATUS_OK ||
      audio.channels != 1U || audio.dropped != 0U ||
      (audio.written != 801U && audio.written != 802U)) {
    return 0;
  }
  if (written != NULL) {
    *written = audio.written;
  }
  return 1;
}

static int pcm_differs(const int16_t *left, uint32_t left_count,
                       const int16_t *right, uint32_t right_count) {
  return left_count != right_count ||
         memcmp(left, right, (size_t)left_count * sizeof(left[0])) != 0;
}

static int print_audio_observation(const char *name, const int16_t *samples,
                                   uint32_t count) {
  uint8_t digest[32];
  if (name == NULL || samples == NULL || count == 0U ||
      !lf_sha256_bytes((const uint8_t *)samples,
                       (size_t)count * sizeof(samples[0]), digest)) {
    return 0;
  }
  (void)printf("cogmaster_sms_reference: input_%s_sha256=", name);
  print_digest(digest);
  (void)printf(" samples=%u\n", (unsigned int)count);
  return 1;
}

static int verify_input_guest(void) {
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  int16_t neutral_samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  int16_t port1_samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  int16_t port2_samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  int16_t pause_edge_samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  int16_t pause_one_samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  int16_t pause_two_samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  int16_t reset_one_samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  int16_t reset_two_samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  cogmaster *machine = NULL;
  cogmaster_config config = {0};
  cogmaster_media media = {0};
  cogmaster_input input = {.size = (uint32_t)sizeof(input)};
  uint8_t *system_ram = NULL;
  size_t system_ram_length = 0U;
  uint32_t neutral_count = 0U;
  uint32_t port1_count = 0U;
  uint32_t port2_count = 0U;
  uint32_t pause_one_count = 0U;
  uint32_t pause_two_count = 0U;
  uint32_t reset_one_count = 0U;
  uint32_t reset_two_count = 0U;
  uint8_t neutral_p1 = 0U;
  uint8_t neutral_p2 = 0U;
  const size_t rom_size =
      lf_build_cogmaster_sms_input_fixture(rom, sizeof(rom));

  if (rom_size != sizeof(rom)) {
    (void)fprintf(stderr, "cogmaster_sms_reference: input fixture generation failed\n");
    return 0;
  }
  config.size = (uint32_t)sizeof(config);
  config.allocator.alloc = reference_allocate;
  config.allocator.free = reference_deallocate;
  if (cogmaster_create(&config, &machine) != COGMASTER_STATUS_OK ||
      machine == NULL) {
    (void)fprintf(stderr, "cogmaster_sms_reference: input fixture create failed\n");
    return 0;
  }
  media.size = (uint32_t)sizeof(media);
  media.image = rom;
  media.image_size = rom_size;
  media.machine = COGMASTER_MACHINE_SMS2;
  media.region = COGMASTER_REGION_EXPORT;
  media.tv = COGMASTER_TV_NTSC;
  media.video_mode = COGMASTER_VIDEO_SMS;
  media.fm = COGMASTER_FM_OFF;
  {
    const cogmaster_status load_status = cogmaster_load(machine, &media);
    const cogmaster_status ram_status =
        cogmaster_get_system_ram(machine, &system_ram, &system_ram_length);
    const int frame_ok =
        load_status == COGMASTER_STATUS_OK &&
        ram_status == COGMASTER_STATUS_OK && system_ram != NULL &&
        system_ram_length >= 16U &&
        run_control_frame(machine, &input, neutral_samples, &neutral_count);
    if (!frame_ok || system_ram[3] != 1U) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_sms_reference: neutral boot/pad observation "
                    "failed load=%u ram=%u length=%zu marker=%u p1=%02x "
                    "p2=%02x frame=%d\n",
                    (unsigned int)load_status, (unsigned int)ram_status,
                    system_ram_length,
                    system_ram == NULL ? 0U : (unsigned int)system_ram[3],
                    system_ram == NULL ? 0U : (unsigned int)system_ram[0],
                    system_ram == NULL ? 0U : (unsigned int)system_ram[1],
                    frame_ok);
      return 0;
    }
    neutral_p1 = system_ram[0];
    neutral_p2 = system_ram[1];
  }
  input.p1 = UINT32_C(0x3F);
  if (!run_control_frame(machine, &input, port1_samples, &port1_count) ||
      system_ram[0] == neutral_p1 || system_ram[1] != neutral_p2 ||
      !pcm_differs(port1_samples, port1_count, neutral_samples, neutral_count)) {
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: port 1 guest response failed "
                  "p1=%02x/%02x p2=%02x/%02x pcm=%d counts=%u/%u\n",
                  (unsigned int)system_ram[0], (unsigned int)neutral_p1,
                  (unsigned int)system_ram[1], (unsigned int)neutral_p2,
                  pcm_differs(port1_samples, port1_count, neutral_samples,
                              neutral_count), neutral_count, port1_count);
    (void)cogmaster_destroy(machine);
    return 0;
  }
  input.p1 = 0U;
  input.p2 = UINT32_C(0x3F);
  if (!run_control_frame(machine, &input, port2_samples, &port2_count) ||
      system_ram[1] == neutral_p2 ||
      !pcm_differs(port2_samples, port2_count, neutral_samples, neutral_count) ||
      !pcm_differs(port2_samples, port2_count, port1_samples, port1_count)) {
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: port 2 guest response failed "
                  "p1=%02x/%02x p2=%02x/%02x pcm1=%d pcm2=%d counts=%u/%u/%u\n",
                  (unsigned int)system_ram[0], (unsigned int)neutral_p1,
                  (unsigned int)system_ram[1], (unsigned int)neutral_p2,
                  pcm_differs(port2_samples, port2_count, neutral_samples,
                              neutral_count),
                  pcm_differs(port2_samples, port2_count, port1_samples,
                              port1_count), neutral_count, port1_count,
                  port2_count);
    (void)cogmaster_destroy(machine);
    return 0;
  }
  input.p2 = 0U;
  input.pause = 1U;
  if (!run_control_frame(machine, &input, pause_edge_samples, NULL) ||
      system_ram[2] != 1U ||
      !run_control_frame(machine, &input, pause_one_samples,
                         &pause_one_count) ||
      system_ram[2] != 1U) {
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: Pause NMI/held level failed count=%u\n",
                  (unsigned int)system_ram[2]);
    (void)cogmaster_destroy(machine);
    return 0;
  }
  input.pause = 0U;
  if (!run_control_frame(machine, &input, pause_edge_samples, NULL) ||
      system_ram[2] != 1U) {
    (void)cogmaster_destroy(machine);
    return 0;
  }
  input.pause = 1U;
  if (!run_control_frame(machine, &input, pause_edge_samples, NULL) ||
      system_ram[2] != 2U ||
      !run_control_frame(machine, &input, pause_two_samples,
                         &pause_two_count) ||
      system_ram[2] != 2U) {
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: Pause release/repress failed count=%u\n",
                  (unsigned int)system_ram[2]);
    (void)cogmaster_destroy(machine);
    return 0;
  }
  if (!print_audio_observation("neutral", neutral_samples, neutral_count) ||
      !print_audio_observation("p1", port1_samples, port1_count) ||
      !print_audio_observation("p2", port2_samples, port2_count) ||
      !print_audio_observation("pause1", pause_one_samples, pause_one_count) ||
      !print_audio_observation("pause2", pause_two_samples, pause_two_count)) {
    (void)cogmaster_destroy(machine);
    return 0;
  }
  system_ram[10] = UINT8_C(0x5A);
  if (cogmaster_reset(machine, COGMASTER_RESET_SOFT) != COGMASTER_STATUS_OK) {
    (void)cogmaster_destroy(machine);
    return 0;
  }
  input = (cogmaster_input){.size = (uint32_t)sizeof(input)};
  if (!run_control_frame(machine, &input, reset_one_samples,
                         &reset_one_count) || system_ram[3] != 2U ||
      system_ram[10] != UINT8_C(0x5A) ||
      !run_control_frame(machine, &input, neutral_samples, NULL) ||
      !run_control_frame(machine, &input, neutral_samples, NULL) ||
      cogmaster_reset(machine, COGMASTER_RESET_SOFT) != COGMASTER_STATUS_OK ||
      !run_control_frame(machine, &input, reset_two_samples,
                         &reset_two_count) || system_ram[3] != 3U ||
      system_ram[10] != UINT8_C(0x5A)) {
    (void)cogmaster_destroy(machine);
    (void)fprintf(stderr, "cogmaster_sms_reference: input fixture reset failed\n");
    return 0;
  }
  if (!print_audio_observation("reset1", reset_one_samples,
                               reset_one_count) ||
      !print_audio_observation("reset2", reset_two_samples,
                               reset_two_count)) {
    (void)cogmaster_destroy(machine);
    return 0;
  }
  (void)cogmaster_destroy(machine);
  (void)puts("cogmaster_sms_reference: input guest pad1=3f pad2=3f "
             "pause_nmi=1,2 result=pass");
  return 1;
}

static int verify_minimal_reset_guest(void) {
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES] = {0};
  int16_t samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  cogmaster *machine = NULL;
  cogmaster_config config = {0};
  cogmaster_media media = {0};
  cogmaster_input input = {.size = (uint32_t)sizeof(input)};
  uint8_t *system_ram = NULL;
  size_t system_ram_length = 0U;
  const size_t rom_size =
      lf_build_cogmaster_sms_fixture_internal(rom, sizeof(rom), 2);
  if (rom_size != sizeof(rom)) {
    return 0;
  }
  config.size = (uint32_t)sizeof(config);
  config.allocator.alloc = reference_allocate;
  config.allocator.free = reference_deallocate;
  if (cogmaster_create(&config, &machine) != COGMASTER_STATUS_OK ||
      machine == NULL) {
    return 0;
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
      cogmaster_get_system_ram(machine, &system_ram, &system_ram_length) !=
          COGMASTER_STATUS_OK ||
      system_ram == NULL || system_ram_length < 16U ||
      !run_control_frame(machine, &input, samples, NULL) ||
      system_ram[3] != 1U) {
    (void)cogmaster_destroy(machine);
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: reset boot observation failed\n");
    return 0;
  }
  system_ram[10] = UINT8_C(0x5A);
  if (cogmaster_reset(machine, COGMASTER_RESET_SOFT) != COGMASTER_STATUS_OK) {
    (void)cogmaster_destroy(machine);
    return 0;
  }
  if (!run_control_frame(machine, &input, samples, NULL) ||
      system_ram[3] != 2U ||
      system_ram[10] != UINT8_C(0x5A)) {
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: SMS II reset failed "
                  "boot=%u sentinel=%02x\n",
                  (unsigned int)system_ram[3],
                  (unsigned int)system_ram[10]);
    (void)cogmaster_destroy(machine);
    return 0;
  }
  (void)cogmaster_destroy(machine);
  (void)puts("cogmaster_sms_reference: SMS II SOFT reset reboots guest and "
             "retains RAM sentinel result=pass");
  return 1;
}

static int verify_extended_field(uint8_t r1_value, uint32_t expected_height) {
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  int16_t samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  uint16_t pixels[256U * 240U];
  cogmaster *machine = NULL;
  cogmaster_config config = {0};
  cogmaster_media media = {0};
  cogmaster_input input = {.size = (uint32_t)sizeof(input)};
  cogmaster_info info = {.size = (uint32_t)sizeof(info)};
  cogmaster_frame frame = {.size = (uint32_t)sizeof(frame)};
  uint8_t *before = NULL;
  uint8_t *after = NULL;
  size_t state_bytes = 0U;
  uint32_t trigger_frame = 0U;
  const size_t rom_size =
      lf_build_cogmaster_sms_mode_fixture(rom, sizeof(rom), r1_value);

  if (rom_size != sizeof(rom)) {
    return 0;
  }
  config.size = (uint32_t)sizeof(config);
  config.allocator.alloc = reference_allocate;
  config.allocator.free = reference_deallocate;
  if (cogmaster_create(&config, &machine) != COGMASTER_STATUS_OK ||
      machine == NULL) {
    return 0;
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
      info.field_h != 192U ||
      !run_control_frame(machine, &input, samples, NULL) ||
      !run_control_frame(machine, &input, samples, NULL) ||
      cogmaster_get_info(machine, &info) != COGMASTER_STATUS_OK ||
      info.field_h != 192U) {
    (void)cogmaster_destroy(machine);
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: mode R1=%02x did not start at 192\n",
                  (unsigned int)r1_value);
    return 0;
  }
  state_bytes = cogmaster_state_size(machine);
  before = (uint8_t *)malloc(state_bytes);
  after = (uint8_t *)malloc(state_bytes);
  if (state_bytes == 0U || before == NULL || after == NULL) {
    free(before);
    free(after);
    (void)cogmaster_destroy(machine);
    return 0;
  }
  input.p1 = UINT32_C(0x3F);
  for (trigger_frame = 1U; trigger_frame <= 8U; ++trigger_frame) {
    const cogmaster_status save_status =
        cogmaster_state_save(machine, before, state_bytes);
    if (save_status != COGMASTER_STATUS_OK ||
        !run_control_frame(machine, &input, samples, NULL) ||
        cogmaster_get_info(machine, &info) != COGMASTER_STATUS_OK) {
      free(before);
      free(after);
      (void)cogmaster_destroy(machine);
      return 0;
    }
    if (info.field_h == expected_height) {
      frame.pixels = pixels;
      frame.pitch_bytes = 256U * (uint32_t)sizeof(pixels[0]);
      frame.flags = COGMASTER_FRAME_FULL_FIELD;
      if (cogmaster_get_frame(machine, &frame) != COGMASTER_STATUS_OK ||
          frame.field_h != expected_height || frame.h != expected_height ||
          cogmaster_state_load(machine, before, state_bytes) !=
              COGMASTER_STATUS_OK ||
          cogmaster_state_save(machine, after, state_bytes) !=
              COGMASTER_STATUS_OK ||
          memcmp(before, after, state_bytes) != 0) {
        free(before);
        free(after);
        (void)cogmaster_destroy(machine);
        (void)fprintf(stderr,
                      "cogmaster_sms_reference: mode R1=%02x rollback mismatch\n",
                      (unsigned int)r1_value);
        return 0;
      }
      (void)printf("cogmaster_sms_reference: delayed-field R1=%02x height=%u "
                   "trigger_frame=%u rollback_bytes=%zu result=pass\n",
                   (unsigned int)r1_value, (unsigned int)expected_height,
                   (unsigned int)trigger_frame, state_bytes);
      free(before);
      free(after);
      (void)cogmaster_destroy(machine);
      return 1;
    }
    if (info.field_h != 192U) {
      free(before);
      free(after);
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_sms_reference: mode R1=%02x unexpected height=%u\n",
                    (unsigned int)r1_value, (unsigned int)info.field_h);
      return 0;
    }
  }
  free(before);
  free(after);
  (void)cogmaster_destroy(machine);
  (void)fprintf(stderr,
                "cogmaster_sms_reference: mode R1=%02x never completed height=%u\n",
                (unsigned int)r1_value, (unsigned int)expected_height);
  return 0;
}

static uint64_t monotonic_nanoseconds(void) {
  struct timespec time = {0};
  if (clock_gettime(CLOCK_MONOTONIC, &time) != 0 || time.tv_sec < 0) {
    return 0U;
  }
  return (uint64_t)time.tv_sec * UINT64_C(1000000000) +
         (uint64_t)time.tv_nsec;
}

static int measure_rollback_cost(const uint8_t *rom, size_t rom_size) {
  enum { measured_frames = 64, warmup_frames = 4 };
  int16_t samples[LF_COGMASTER_REFERENCE_AUDIO_SAMPLES];
  const size_t output_capacity =
      (size_t)measured_frames *
      (size_t)LF_COGMASTER_REFERENCE_AUDIO_SAMPLES;
  int16_t *baseline_pcm = NULL;
  int16_t *captured_pcm = NULL;
  size_t baseline_used = 0U;
  size_t captured_used = 0U;
  uint64_t baseline_total = 0U;
  uint64_t captured_total = 0U;
  uint64_t baseline_ns = 0U;
  uint64_t captured_ns = 0U;
  uint64_t start_ns = 0U;
  uint64_t end_ns = 0U;
  size_t rollback_bytes = 0U;
  uint8_t *rollback = NULL;
  cogmaster *baseline = NULL;
  cogmaster *captured = NULL;
  cogmaster_config config = {0};
  cogmaster_media media = {0};
  cogmaster_input input = {.size = (uint32_t)sizeof(input)};
  struct utsname host = {0};
  const char *host_name = uname(&host) == 0 ? host.machine : "unknown";
  int success = 0;

  if (rom == NULL || rom_size == 0U) {
    return 0;
  }
  baseline_pcm = (int16_t *)malloc(output_capacity * sizeof(*baseline_pcm));
  captured_pcm = (int16_t *)malloc(output_capacity * sizeof(*captured_pcm));
  if (baseline_pcm == NULL || captured_pcm == NULL) {
    goto done;
  }
  config.size = (uint32_t)sizeof(config);
  config.allocator.alloc = reference_allocate;
  config.allocator.free = reference_deallocate;
  if (cogmaster_create(&config, &baseline) != COGMASTER_STATUS_OK ||
      cogmaster_create(&config, &captured) != COGMASTER_STATUS_OK ||
      baseline == NULL || captured == NULL) {
    goto done;
  }
  media.size = (uint32_t)sizeof(media);
  media.image = rom;
  media.image_size = rom_size;
  media.machine = COGMASTER_MACHINE_SMS2;
  media.region = COGMASTER_REGION_EXPORT;
  media.tv = COGMASTER_TV_NTSC;
  media.video_mode = COGMASTER_VIDEO_SMS;
  media.fm = COGMASTER_FM_OFF;
  if (cogmaster_load(baseline, &media) != COGMASTER_STATUS_OK ||
      cogmaster_load(captured, &media) != COGMASTER_STATUS_OK) {
    goto done;
  }
  rollback_bytes = cogmaster_state_size(captured);
  rollback = (uint8_t *)malloc(rollback_bytes);
  if (rollback_bytes == 0U || rollback == NULL) {
    goto done;
  }
  for (uint32_t frame = 0U; frame < warmup_frames; ++frame) {
    if (!run_control_frame(baseline, &input, samples, NULL) ||
        !run_control_frame(captured, &input, samples, NULL)) {
      goto done;
    }
  }

  start_ns = monotonic_nanoseconds();
  if (start_ns == 0U) {
    goto done;
  }
  for (uint32_t frame = 0U; frame < measured_frames; ++frame) {
    uint32_t written = 0U;
    if (!run_control_frame(baseline, &input, samples, &written) ||
        baseline_used + (size_t)written > output_capacity) {
      goto done;
    }
    memcpy(baseline_pcm + baseline_used, samples,
           (size_t)written * sizeof(samples[0]));
    baseline_used += (size_t)written;
    baseline_total += written;
  }
  end_ns = monotonic_nanoseconds();
  if (end_ns <= start_ns) {
    goto done;
  }
  baseline_ns = end_ns - start_ns;

  start_ns = monotonic_nanoseconds();
  if (start_ns == 0U) {
    goto done;
  }
  for (uint32_t frame = 0U; frame < measured_frames; ++frame) {
    uint32_t written = 0U;
    if (cogmaster_state_save(captured, rollback, rollback_bytes) !=
            COGMASTER_STATUS_OK ||
        !run_control_frame(captured, &input, samples, &written) ||
        captured_used + (size_t)written > output_capacity) {
      goto done;
    }
    memcpy(captured_pcm + captured_used, samples,
           (size_t)written * sizeof(samples[0]));
    captured_used += (size_t)written;
    captured_total += written;
  }
  end_ns = monotonic_nanoseconds();
  if (end_ns <= start_ns) {
    goto done;
  }
  captured_ns = end_ns - start_ns;
  if (baseline_total != captured_total || baseline_used != captured_used ||
      memcmp(baseline_pcm, captured_pcm,
             baseline_used * sizeof(baseline_pcm[0])) != 0) {
    goto done;
  }
  {
    const uint64_t frame_interval_ns =
        (UINT64_C(27379) * UINT64_C(1000000000) +
         UINT64_C(1640625) / UINT64_C(2)) /
        UINT64_C(1640625);
    const uint64_t overhead_ns =
        captured_ns > baseline_ns
            ? (captured_ns - baseline_ns) / (uint64_t)measured_frames
            : 0U;
    const double overhead_percent =
        frame_interval_ns == 0U
            ? 0.0
            : ((double)overhead_ns * 100.0) / (double)frame_interval_ns;
    (void)printf("cogmaster_sms_reference: rollback_measurement host=%s "
                 "frames=%u samples=%llu scratch_bytes=%zu baseline_ns=%llu "
                 "capture_ns=%llu overhead_ns_per_frame=%llu "
                 "frame_interval_ns=%llu overhead_pct=%.3f pcm_match=1\n",
                 host_name, (unsigned int)measured_frames,
                 (unsigned long long)captured_total, rollback_bytes,
                 (unsigned long long)baseline_ns,
                 (unsigned long long)captured_ns,
                 (unsigned long long)overhead_ns,
                 (unsigned long long)frame_interval_ns, overhead_percent);
  }
  success = 1;

done:
  free(rollback);
  if (baseline != NULL) {
    (void)cogmaster_destroy(baseline);
  }
  if (captured != NULL) {
    (void)cogmaster_destroy(captured);
  }
  free(baseline_pcm);
  free(captured_pcm);
  return success;
}

int main(void) {
  uint8_t unsupported_gg_rom[LF_COGMASTER_SMS_UNSUPPORTED_GG_BYTES];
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
  const size_t unsupported_gg_size =
      lf_build_cogmaster_sms_unsupported_gg_fixture(
          unsupported_gg_rom, sizeof(unsupported_gg_rom));

  if (rom_size != sizeof(rom) ||
      unsupported_gg_size != sizeof(unsupported_gg_rom)) {
    (void)fprintf(stderr, "cogmaster_sms_reference: fixture generation failed\n");
    return EXIT_FAILURE;
  }
  {
    cogmaster_cart_info cart = {.size = (uint32_t)sizeof(cart)};
    const cogmaster_status status = cogmaster_probe(
        unsupported_gg_rom, unsupported_gg_size, &cart);
    if (status != COGMASTER_STATUS_ERR_UNSUPPORTED_BOARD ||
        cart.image_size != unsupported_gg_size ||
        cart.header_at != UINT32_C(0x1FF0) || cart.checksum_ok != 1U ||
        cart.region_code != 6U || cart.rom_size_code != 10U) {
      (void)fprintf(stderr,
                    "cogmaster_sms_reference: generated board refusal was not\n"
                    "  an 8 KiB Game Gear header: status=%u header=%x\n"
                    "  checksum=%u region=%u size=%u board=%u\n",
                    (unsigned int)status, cart.header_at,
                    (unsigned int)cart.checksum_ok,
                    (unsigned int)cart.region_code,
                    (unsigned int)cart.rom_size_code,
                    (unsigned int)cart.board);
      return EXIT_FAILURE;
    }
    (void)printf("cogmaster_sms_reference: generated-unsupported-gg "
                 "status=%u header=%x checksum=%u region=%u size=%u\n",
                 (unsigned int)status, cart.header_at,
                 (unsigned int)cart.checksum_ok,
                 (unsigned int)cart.region_code,
                 (unsigned int)cart.rom_size_code);
  }
  if (!verify_input_guest() || !verify_minimal_reset_guest() ||
      !verify_extended_field(UINT8_C(0x50), 224U) ||
      !verify_extended_field(UINT8_C(0x48), 240U) ||
      !measure_rollback_cost(rom, rom_size)) {
    (void)fprintf(stderr,
                  "cogmaster_sms_reference: direct guest or rollback "
                  "measurement failed\n");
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
