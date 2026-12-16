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
#include "installed-consumer/cogmaster_gg_fixture.h"
#include "installed-consumer/cogmaster_gg_oracle.h"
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

enum {
  gg_reference_width = 160,
  gg_reference_height = 144,
  gg_reference_audio_frames = 802,
  gg_reference_observations = 5,
};

typedef struct gg_reference_observation {
  const char *name;
  uint32_t start;
  uint32_t frames;
} gg_reference_observation;

static int run_gg_direct_frame(cogmaster *machine, uint32_t start,
                               uint16_t pixels[gg_reference_width *
                                               gg_reference_height],
                               int16_t samples[gg_reference_audio_frames * 2],
                               cogmaster_frame *frame_out,
                               cogmaster_audio *audio_out) {
  cogmaster_input input = {.size = (uint32_t)sizeof(input), .start = start};
  cogmaster_run_result run = {.size = (uint32_t)sizeof(run)};
  cogmaster_frame frame = {.size = (uint32_t)sizeof(frame),
                           .pixels = pixels,
                           .pitch_bytes =
                               gg_reference_width * (uint32_t)sizeof(pixels[0]),
                           .flags = 0U};
  cogmaster_audio audio = {.size = (uint32_t)sizeof(audio),
                           .samples = samples,
                           .capacity = gg_reference_audio_frames};
  if (cogmaster_set_input(machine, &input) != COGMASTER_STATUS_OK ||
      cogmaster_run_frame(machine, &run) != COGMASTER_STATUS_OK ||
      run.stop != COGMASTER_STOP_FRAME ||
      cogmaster_get_frame(machine, &frame) != COGMASTER_STATUS_OK ||
      cogmaster_get_audio(machine, &audio) != COGMASTER_STATUS_OK ||
      audio.channels != 2U || audio.dropped != 0U ||
      (audio.written != 801U && audio.written != 802U)) {
    return 0;
  }
  *frame_out = frame;
  *audio_out = audio;
  return 1;
}

static int run_game_gear_reference(void) {
  static const gg_reference_observation schedule[gg_reference_observations] = {
      {"released", 0U, 1U}, {"pressed", 1U, 2U}, {"held", 1U, 1U},
      {"released-again", 0U, 2U}, {"repressed", 1U, 2U}};
  uint8_t rom[LF_COGMASTER_GG_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32];
  uint8_t video[gg_reference_width * gg_reference_height * 3U];
  uint8_t video_digest[32];
  uint8_t pcm_digest[32];
  uint16_t pixels[gg_reference_width * gg_reference_height];
  int16_t samples[gg_reference_audio_frames * 2];
  cogmaster *machine = NULL;
  cogmaster_config config = {.size = (uint32_t)sizeof(config)};
  cogmaster_media media = {.size = (uint32_t)sizeof(media)};
  cogmaster_info info = {.size = (uint32_t)sizeof(info)};
  cogmaster_cart_info cart = {.size = (uint32_t)sizeof(cart)};
  cogmaster_frame frame = {0};
  cogmaster_audio audio = {0};
  uint64_t started_ns = 0U;
  uint64_t finished_ns = 0U;
  const size_t rom_size =
      lf_build_cogmaster_gg_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom) ||
      !lf_sha256_bytes(rom, rom_size, rom_digest) ||
      memcmp(rom_digest, lf_cogmaster_gg_oracle_rom_sha256,
             sizeof(rom_digest)) != 0 ||
      cogmaster_probe(rom, rom_size, &cart) != COGMASTER_STATUS_OK ||
      cart.image_size != sizeof(rom) ||
      cart.header_at != LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET ||
      cart.checksum_ok != 1U || cart.region_code != 6U ||
      cart.rom_size_code != 11U) {
    (void)fprintf(stderr,
                  "cogmaster_gg_reference: generated cartridge check failed "
                  "header=%x checksum=%u expected=%04x stored=%02x%02x "
                  "region=%u size=%u\n",
                  cart.header_at, (unsigned int)cart.checksum_ok,
                  (unsigned int)cart.checksum,
                  (unsigned int)rom[LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET + 11U],
                  (unsigned int)rom[LF_COGMASTER_GG_FIXTURE_HEADER_OFFSET + 10U],
                  (unsigned int)cart.region_code,
                  (unsigned int)cart.rom_size_code);
    return 0;
  }
  config.allocator.alloc = reference_allocate;
  config.allocator.free = reference_deallocate;
  if (cogmaster_create(&config, &machine) != COGMASTER_STATUS_OK ||
      machine == NULL) {
    (void)fprintf(stderr, "cogmaster_gg_reference: create failed\n");
    return 0;
  }
  media.image = rom;
  media.image_size = rom_size;
  media.machine = COGMASTER_MACHINE_GG;
  media.region = COGMASTER_REGION_EXPORT;
  media.tv = COGMASTER_TV_NTSC;
  media.video_mode = COGMASTER_VIDEO_GG;
  media.fm = COGMASTER_FM_OFF;
  if (cogmaster_load(machine, &media) != COGMASTER_STATUS_OK ||
      cogmaster_get_info(machine, &info) != COGMASTER_STATUS_OK ||
      info.machine != COGMASTER_MACHINE_GG ||
      info.region != COGMASTER_REGION_EXPORT ||
      info.tv != COGMASTER_TV_NTSC ||
      info.video_mode != COGMASTER_VIDEO_GG || info.fm != COGMASTER_FM_OFF ||
      info.crop_w != gg_reference_width ||
      info.crop_h != gg_reference_height || info.field_w != 256U ||
      info.field_h != 192U || info.audio_channels != 2U ||
      info.fps_num != UINT32_C(1640625) ||
      info.fps_den != UINT32_C(27379)) {
    (void)cogmaster_destroy(machine);
    (void)fprintf(stderr, "cogmaster_gg_reference: load/info failed\n");
    return 0;
  }
  (void)printf("cogmaster_gg_reference: fixture bytes=%zu cart=%u/%u/%u "
               "info crop=%ux%u field=%ux%u audio=%u rom_sha256=",
               rom_size, (unsigned int)cart.region_code,
               (unsigned int)cart.rom_size_code,
               (unsigned int)cart.checksum_ok, info.crop_w, info.crop_h,
               info.field_w, info.field_h, info.audio_channels);
  print_digest(rom_digest);
  (void)putchar('\n');

  started_ns = monotonic_nanoseconds();
  if (started_ns == 0U) {
    (void)cogmaster_destroy(machine);
    return 0;
  }
  for (uint32_t warmup = 0U; warmup < 6U; ++warmup) {
    if (!run_gg_direct_frame(machine, 0U, pixels, samples, &frame, &audio)) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_gg_reference: warmup frame %u failed\n",
                    warmup);
      return 0;
    }
  }
  for (size_t observation = 0U; observation < gg_reference_observations;
       ++observation) {
    uint8_t canonical_pcm[gg_reference_audio_frames * 2U * sizeof(int16_t)];
    size_t pcm_bytes = 0U;
    for (uint32_t repeat = 0U; repeat < schedule[observation].frames; ++repeat) {
      if (!run_gg_direct_frame(machine, schedule[observation].start, pixels,
                               samples, &frame, &audio)) {
        (void)cogmaster_destroy(machine);
        (void)fprintf(stderr,
                      "cogmaster_gg_reference: observation %s frame failed\n",
                      schedule[observation].name);
        return 0;
      }
    }
    if (frame.x != 48U || frame.y != 24U || frame.w != 160U ||
        frame.h != 144U || frame.field_h != 192U) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_gg_reference: crop mismatch observation=%s "
                    "rect=%u,%u %ux%u field=%u\n",
                    schedule[observation].name, frame.x, frame.y, frame.w,
                    frame.h, frame.field_h);
      return 0;
    }
    if (pixels[0] != UINT16_C(0x00F0) ||
        pixels[gg_reference_width - 1U] != UINT16_C(0x0F00) ||
        pixels[64U * gg_reference_width + 80U] !=
            (schedule[observation].start != 0U ? UINT16_C(0x00F0)
                                                : UINT16_C(0x000F))) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_gg_reference: Start guest marker mismatch "
                    "observation=%s\n",
                    schedule[observation].name);
      return 0;
    }
    for (size_t pixel = 0U; pixel < (size_t)gg_reference_width *
                                    (size_t)gg_reference_height;
         ++pixel) {
      const uint16_t value = pixels[pixel];
      video[pixel * 3U] = (uint8_t)((value & UINT16_C(0x000F)) * 17U);
      video[pixel * 3U + 1U] =
          (uint8_t)(((value >> 4U) & UINT16_C(0x000F)) * 17U);
      video[pixel * 3U + 2U] =
          (uint8_t)(((value >> 8U) & UINT16_C(0x000F)) * 17U);
    }
    if (!lf_sha256_bytes(video, sizeof(video), video_digest)) {
      (void)cogmaster_destroy(machine);
      return 0;
    }
    for (size_t scalar = 0U; scalar < (size_t)audio.written * 2U;
         ++scalar) {
      const uint16_t bits = (uint16_t)samples[scalar];
      canonical_pcm[pcm_bytes++] = (uint8_t)(bits & UINT16_C(0x00FF));
      canonical_pcm[pcm_bytes++] = (uint8_t)(bits >> 8U);
    }
    if (!lf_sha256_bytes(canonical_pcm, pcm_bytes, pcm_digest)) {
      (void)cogmaster_destroy(machine);
      return 0;
    }
    if ((size_t)audio.written * 2U !=
            lf_cogmaster_gg_oracle_audio_sample_counts[observation]) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_gg_reference: sample-count mismatch "
                    "observation=%s actual=%zu expected=%u\n",
                    schedule[observation].name,
                    (size_t)audio.written * 2U,
                    (unsigned int)lf_cogmaster_gg_oracle_audio_sample_counts[
                        observation]);
      return 0;
    }
    if (memcmp(video_digest,
               lf_cogmaster_gg_oracle_video_sha256[observation],
               sizeof(video_digest)) != 0) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_gg_reference: video SHA-256 mismatch "
                    "observation=%s\n",
                    schedule[observation].name);
      return 0;
    }
    if (memcmp(pcm_digest, lf_cogmaster_gg_oracle_pcm_sha256[observation],
               sizeof(pcm_digest)) != 0) {
      (void)cogmaster_destroy(machine);
      (void)fprintf(stderr,
                    "cogmaster_gg_reference: PCM SHA-256 mismatch "
                    "observation=%s\n",
                    schedule[observation].name);
      return 0;
    }
    {
      int channels_differ = 0;
      for (size_t scalar = 0U; scalar < (size_t)audio.written * 2U;
           scalar += 2U) {
        if (samples[scalar] != samples[scalar + 1U]) {
          channels_differ = 1;
          break;
        }
      }
      if (channels_differ == 0) {
        (void)cogmaster_destroy(machine);
        (void)fprintf(stderr,
                      "cogmaster_gg_reference: stereo channels are identical "
                      "observation=%s\n",
                      schedule[observation].name);
        return 0;
      }
    }
    (void)printf("cogmaster_gg_reference: observation=%s start=%u "
                 "samples=%zu left=%d right=%d markers=%04x,%04x,%04x "
                 "video_sha256=",
                 schedule[observation].name,
                 (unsigned int)schedule[observation].start,
                 (size_t)audio.written * 2U, samples[0], samples[1],
                 (unsigned int)pixels[0],
                 (unsigned int)pixels[gg_reference_width - 1U],
                 (unsigned int)pixels[64U * gg_reference_width + 80U]);
    print_digest(video_digest);
    (void)printf(" pcm_sha256=");
    print_digest(pcm_digest);
    (void)putchar('\n');
  }
  finished_ns = monotonic_nanoseconds();
  if (finished_ns <= started_ns) {
    (void)cogmaster_destroy(machine);
    return 0;
  }
  (void)printf("cogmaster_gg_reference: direct_observations=%u "
               "elapsed_ns=%llu result=pass\n",
               (unsigned int)gg_reference_observations,
               (unsigned long long)(finished_ns - started_ns));
  (void)cogmaster_destroy(machine);
  return 1;
}

static int read_battery_fixture(const char *path, uint8_t *destination,
                                size_t expected_bytes) {
  FILE *file = NULL;
  size_t read_bytes = 0U;
  int extra = EOF;
  if (path == NULL || destination == NULL || expected_bytes == 0U) {
    return 0;
  }
  file = fopen(path, "rb");
  if (file == NULL) {
    return 0;
  }
  read_bytes = fread(destination, 1U, expected_bytes, file);
  if (read_bytes == expected_bytes) {
    extra = fgetc(file);
  }
  const int close_status = fclose(file);
  return read_bytes == expected_bytes && extra == EOF && close_status == 0;
}

static int battery_bytes_match(const cogmaster_battery *battery,
                               uint8_t counter) {
  if (battery == NULL || battery->data == NULL ||
      battery->length != (size_t)32768U || battery->data[0] != UINT8_C(0xA5) ||
      battery->data[1] != UINT8_C(0x5A) || battery->data[2] != counter) {
    return 0;
  }
  for (size_t index = 3U; index < battery->length; ++index) {
    if (battery->data[index] != UINT8_C(0xFF)) {
      return 0;
    }
  }
  return 1;
}

static int run_battery_counter(cogmaster *machine, uint8_t prior,
                               uint8_t next, uint32_t *frames_ran) {
  uint8_t *system_ram = NULL;
  size_t system_ram_length = 0U;
  uint32_t frame_count = 0U;
  if (machine == NULL || frames_ran == NULL ||
      cogmaster_get_system_ram(machine, &system_ram, &system_ram_length) !=
          COGMASTER_STATUS_OK ||
      system_ram == NULL || system_ram_length < (size_t)0x200U) {
    return 0;
  }
  while (frame_count < 3U) {
    cogmaster_run_result result = {.size = (uint32_t)sizeof(result)};
    cogmaster_input input = {.size = (uint32_t)sizeof(input)};
    if (cogmaster_set_input(machine, &input) != COGMASTER_STATUS_OK ||
        cogmaster_run_frame(machine, &result) != COGMASTER_STATUS_OK ||
        result.stop != COGMASTER_STOP_FRAME) {
      return 0;
    }
    frame_count += 1U;
    if (system_ram[0x100U] == (uint8_t)'C' &&
        system_ram[0x101U] == (uint8_t)'M' &&
        system_ram[0x102U] == (uint8_t)'D' &&
        system_ram[0x103U] == (uint8_t)'G' &&
        system_ram[0x104U] == 1U && system_ram[0x105U] == 0U) {
      break;
    }
  }
  *frames_ran = frame_count;
  const int mailbox_ok = system_ram[0x100U] == (uint8_t)'C' &&
         system_ram[0x101U] == (uint8_t)'M' &&
         system_ram[0x102U] == (uint8_t)'D' &&
         system_ram[0x103U] == (uint8_t)'G' &&
         system_ram[0x104U] == 1U && system_ram[0x105U] == 0U &&
         system_ram[0x106U] == 1U && system_ram[0x107U] == 7U &&
         system_ram[0x110U] == 1U && system_ram[0x111U] == 1U &&
         system_ram[0x112U] == prior && system_ram[0x113U] == next;
  if (mailbox_ok == 0) {
    (void)fprintf(stderr,
                  "cogmaster_battery_reference: mailbox frames=%u "
                  "magic=%02x%02x%02x%02x version=%u status=%u count=%u "
                  "rom=%u record=%u/%u/%u/%u expected=%u->%u\n",
                  (unsigned int)frame_count, (unsigned int)system_ram[0x100U],
                  (unsigned int)system_ram[0x101U],
                  (unsigned int)system_ram[0x102U],
                  (unsigned int)system_ram[0x103U],
                  (unsigned int)system_ram[0x104U],
                  (unsigned int)system_ram[0x105U],
                  (unsigned int)system_ram[0x106U],
                  (unsigned int)system_ram[0x107U],
                  (unsigned int)system_ram[0x110U],
                  (unsigned int)system_ram[0x111U],
                  (unsigned int)system_ram[0x112U],
                  (unsigned int)system_ram[0x113U], (unsigned int)prior,
                  (unsigned int)next);
  }
  return mailbox_ok;
}

static int load_battery_machine(cogmaster **machine, const uint8_t *rom,
                                size_t rom_bytes) {
  cogmaster_config config = {0};
  cogmaster_media media = {0};
  if (machine == NULL || rom == NULL || rom_bytes == 0U) {
    return 0;
  }
  *machine = NULL;
  config.size = (uint32_t)sizeof(config);
  config.allocator.alloc = reference_allocate;
  config.allocator.free = reference_deallocate;
  if (cogmaster_create(&config, machine) != COGMASTER_STATUS_OK ||
      *machine == NULL) {
    return 0;
  }
  media.size = (uint32_t)sizeof(media);
  media.image = rom;
  media.image_size = rom_bytes;
  media.machine = COGMASTER_MACHINE_SMS2;
  media.region = COGMASTER_REGION_EXPORT;
  media.tv = COGMASTER_TV_NTSC;
  media.video_mode = COGMASTER_VIDEO_SMS;
  media.fm = COGMASTER_FM_OFF;
  if (cogmaster_load(*machine, &media) != COGMASTER_STATUS_OK) {
    cogmaster_destroy(*machine);
    *machine = NULL;
    return 0;
  }
  return 1;
}

static int run_battery_reference(const char *fixture_path) {
  static const char expected_sha256[] =
      "bebe7dd486c9e0f4c903d0f2b83ddba312b5bf8c1ef1d199d372e50f4845c7fb";
  static const char expected_sha1[] =
      "d9f9fbc463a136cdd5349da772abd0b4347787cb";
  uint8_t rom[65536U];
  uint8_t unknown_rom[LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES];
  uint8_t fixture_digest[32];
  uint8_t first_save[32768U];
  char fixture_digest_hex[65];
  cogmaster_cart_info cart = {.size = (uint32_t)sizeof(cart)};
  cogmaster *machine = NULL;
  cogmaster_battery battery = {.size = (uint32_t)sizeof(battery)};
  uint32_t fresh_frames = 0U;
  uint32_t imported_frames = 0U;
  size_t unknown_size = 0U;
  int okay = 0;

  if (!read_battery_fixture(fixture_path, rom, sizeof(rom)) ||
      !lf_sha256_bytes(rom, sizeof(rom), fixture_digest)) {
    (void)fprintf(stderr,
                  "cogmaster_battery_reference: fixture read or SHA-256 failed\n");
    return 0;
  }
  for (size_t index = 0U; index < sizeof(fixture_digest); ++index) {
    (void)snprintf(fixture_digest_hex + index * 2U,
                   sizeof(fixture_digest_hex) - index * 2U, "%02x",
                   (unsigned int)fixture_digest[index]);
  }
  if (strcmp(fixture_digest_hex, expected_sha256) != 0 ||
      cogmaster_probe(rom, sizeof(rom), &cart) != COGMASTER_STATUS_OK ||
      cart.image_size != sizeof(rom) || cart.header_at != UINT32_C(0x7FF0) ||
      cart.checksum_ok != 1U || cart.board != COGMASTER_BOARD_SEGA ||
      cart.identified != 1U || cart.public_identity != 0U ||
      cart.persistence != COGMASTER_PERSISTENCE_BATTERY ||
      cart.persistence_geometry != COGMASTER_GEOMETRY_SUPPORTED ||
      cart.persistent_size != UINT32_C(32768) ||
      strcmp(cart.sha1, expected_sha1) != 0) {
    (void)fprintf(stderr,
                  "cogmaster_battery_reference: fixture classification or digest mismatch\n");
    return 0;
  }
  (void)printf("cogmaster_battery_reference: fixture_bytes=%zu sha256=%s "
               "sha1=%s board=%u persistence=%u geometry=%u extent=%u\n",
               sizeof(rom), fixture_digest_hex, cart.sha1,
               (unsigned int)cart.board, (unsigned int)cart.persistence,
               (unsigned int)cart.persistence_geometry,
               (unsigned int)cart.persistent_size);

  if (!load_battery_machine(&machine, rom, sizeof(rom)) ||
      cogmaster_get_battery(machine, &battery) != COGMASTER_STATUS_OK ||
      battery.knowledge != COGMASTER_BATTERY_KNOWN ||
      battery.length != sizeof(first_save) || battery.data == NULL) {
    (void)fprintf(stderr,
                  "cogmaster_battery_reference: loaded known battery view mismatch\n");
    goto cleanup;
  }
  for (size_t index = 0U; index < battery.length; ++index) {
    if (battery.data[index] != UINT8_C(0xFF)) {
      (void)fprintf(stderr,
                    "cogmaster_battery_reference: fresh byte %zu was not FF\n",
                    index);
      goto cleanup;
    }
  }
  if (!run_battery_counter(machine, 0U, 1U, &fresh_frames) ||
      cogmaster_get_battery(machine, &battery) != COGMASTER_STATUS_OK ||
      !battery_bytes_match(&battery, UINT8_C(1))) {
    (void)fprintf(stderr,
                  "cogmaster_battery_reference: fresh guest counter failed\n");
    goto cleanup;
  }
  memcpy(first_save, battery.data, sizeof(first_save));
  cogmaster_destroy(machine);
  machine = NULL;

  if (!load_battery_machine(&machine, rom, sizeof(rom)) ||
      cogmaster_get_battery(machine, &battery) != COGMASTER_STATUS_OK ||
      battery.knowledge != COGMASTER_BATTERY_KNOWN ||
      battery.length != sizeof(first_save) || battery.data == NULL) {
    (void)fprintf(stderr,
                  "cogmaster_battery_reference: imported instance load failed\n");
    goto cleanup;
  }
  const uint64_t generation_before_import = battery.generation;
  if (cogmaster_import_battery(machine, first_save, sizeof(first_save)) !=
          COGMASTER_STATUS_OK ||
      cogmaster_get_battery(machine, &battery) != COGMASTER_STATUS_OK ||
      battery.generation != generation_before_import ||
      !battery_bytes_match(&battery, UINT8_C(1)) ||
      !run_battery_counter(machine, 1U, 2U, &imported_frames) ||
      cogmaster_get_battery(machine, &battery) != COGMASTER_STATUS_OK ||
      !battery_bytes_match(&battery, UINT8_C(2))) {
    (void)fprintf(stderr,
                  "cogmaster_battery_reference: imported guest counter failed\n");
    goto cleanup;
  }
  cogmaster_destroy(machine);
  machine = NULL;

  unknown_size = lf_build_cogmaster_sms_unknown_mapper_fixture(
      unknown_rom, sizeof(unknown_rom));
  memset(&cart, 0, sizeof(cart));
  cart.size = (uint32_t)sizeof(cart);
  if (unknown_size != sizeof(unknown_rom) ||
      cogmaster_probe(unknown_rom, unknown_size, &cart) != COGMASTER_STATUS_OK ||
      cart.header_at != UINT32_C(0x7FF0) || cart.checksum_ok != 1U ||
      cart.board != COGMASTER_BOARD_SEGA ||
      cart.persistence != COGMASTER_PERSISTENCE_UNKNOWN ||
      cart.persistent_size != 0U ||
      cart.persistence_geometry != COGMASTER_GEOMETRY_NONE ||
      cart.identified != 0U) {
    (void)fprintf(stderr,
                  "cogmaster_battery_reference: unclassified Sega mapper control failed\n");
    goto cleanup;
  }
  if (!load_battery_machine(&machine, unknown_rom, unknown_size) ||
      cogmaster_get_battery(machine, &battery) != COGMASTER_STATUS_OK ||
      battery.knowledge != COGMASTER_BATTERY_UNKNOWN ||
      battery.length != 0U || battery.data != NULL) {
    (void)fprintf(stderr,
                  "cogmaster_battery_reference: unknown persistence view mismatch\n");
    goto cleanup;
  }
  (void)printf("cogmaster_battery_reference: unknown_board=%u persistence=%u "
               "geometry=%u extent=%u fresh_frames=%u imported_frames=%u\n",
               (unsigned int)cart.board, (unsigned int)cart.persistence,
               (unsigned int)cart.persistence_geometry,
               (unsigned int)cart.persistent_size, (unsigned int)fresh_frames,
               (unsigned int)imported_frames);
  okay = 1;

cleanup:
  cogmaster_destroy(machine);
  return okay;
}

int main(int argc, char **argv) {
  if (argc == 3 && strcmp(argv[1], "--battery") == 0) {
    return run_battery_reference(argv[2]) ? EXIT_SUCCESS : EXIT_FAILURE;
  }
  if (argc == 2 && strcmp(argv[1], "--gg") == 0) {
    return run_game_gear_reference() ? EXIT_SUCCESS : EXIT_FAILURE;
  }
  if (argc != 1) {
    (void)fprintf(stderr, "cogmaster_sms_reference: unexpected arguments\n");
    return EXIT_FAILURE;
  }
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
