#include <libfuturo/libfuturo.h>

#include <stdio.h>
#include <stdlib.h>

#ifdef LF_COGMASTER_EXPECT_DISABLED
int main(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  if (lf_get_profile("cogmaster-sms-ntsc-v1", NULL, &profile) !=
          LF_INVALID_ARGUMENT ||
      profile.profile_id != NULL || profile.core_id != NULL ||
      profile.build_id != NULL ||
      lf_create("cogmaster-sms-ntsc-v1", NULL, &instance) !=
          LF_INVALID_ARGUMENT ||
      instance != NULL) {
    (void)lf_destroy(&instance);
    (void)fprintf(stderr,
                  "cogmaster_sms: default build exposed Cogmaster\n");
    return EXIT_FAILURE;
  }
  (void)puts("cogmaster_sms: default-off profile=unavailable result=pass");
  return EXIT_SUCCESS;
}
#else
#include <errno.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#include "cogmaster_sms_fixture.h"
#include "cogmaster_sms_oracle.h"
#include "sha256.h"

#define VIDEO_WIDTH 256U
#define VIDEO_HEIGHT 192U
#define VIDEO_STRIDE ((size_t)(VIDEO_WIDTH * 3U) + 5U)
#define VIDEO_REQUIRED_EXTENT \
  ((size_t)(VIDEO_HEIGHT - 1U) * VIDEO_STRIDE + (size_t)VIDEO_WIDTH * 3U)
#define VIDEO_CAPACITY (VIDEO_STRIDE * (size_t)VIDEO_HEIGHT + 7U)
#define AUDIO_CAPACITY 802U
#define AUDIO_STORAGE (AUDIO_CAPACITY + 7U)
#define AUDIO_SEQUENCE_CAPACITY \
  ((size_t)LF_COGMASTER_SMS_ORACLE_FRAME_COUNT * (size_t)AUDIO_CAPACITY)
#define OUTPUT_SENTINEL UINT8_C(0xA5)
#define AUDIO_SENTINEL INT16_C(0x5A5A)

static int fail(const char *message) {
  (void)fprintf(stderr, "cogmaster_sms: %s\n", message);
  return EXIT_FAILURE;
}

static int profile_matches(const lf_profile *profile) {
  return profile != NULL && profile->profile_id != NULL &&
         strcmp(profile->profile_id, "cogmaster-sms-ntsc-v1") == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "cogmaster") == 0 &&
         profile->video_format == LF_VIDEO_RGB24 &&
         profile->video_width == VIDEO_WIDTH &&
         profile->video_height == VIDEO_HEIGHT &&
         profile->video_bytes_per_pixel == 3U &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U &&
         profile->audio_channels == 1U &&
         profile->max_audio_samples_per_call == AUDIO_CAPACITY &&
         profile->time_unit == LF_TIME_FRAME &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id,
                "sms2-export-ntsc-fm-off") == 0;
}

static int buffers_are_sentinel(const uint8_t *video, const int16_t *audio) {
  for (size_t index = 0U; index < VIDEO_CAPACITY; ++index) {
    if (video[index] != OUTPUT_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int output_canaries_are_intact(const uint8_t *video,
                                      const int16_t *audio,
                                      size_t audio_samples) {
  for (size_t row = 0U; row < (size_t)VIDEO_HEIGHT; ++row) {
    for (size_t index = (size_t)VIDEO_WIDTH * 3U; index < VIDEO_STRIDE;
         ++index) {
      if (video[row * VIDEO_STRIDE + index] != OUTPUT_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t index = VIDEO_STRIDE * (size_t)VIDEO_HEIGHT;
       index < VIDEO_CAPACITY; ++index) {
    if (video[index] != OUTPUT_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = audio_samples; index < AUDIO_STORAGE; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int digest_matches(const uint8_t *actual, const uint8_t *expected) {
  return memcmp(actual, expected, 32U) == 0;
}

static int expect_mutation_failure(const char *executable, const char *mode,
                                  const char *expected_message,
                                  const char *forbidden_message) {
  int diagnostic_pipe[2] = {-1, -1};
  char diagnostic[512];
  size_t used = 0U;
  int child_status = 0;
  pid_t child = -1;
  if (executable == NULL || mode == NULL || expected_message == NULL ||
      forbidden_message == NULL || pipe(diagnostic_pipe) != 0) {
    return 0;
  }
  child = fork();
  if (child < 0) {
    (void)close(diagnostic_pipe[0]);
    (void)close(diagnostic_pipe[1]);
    return 0;
  }
  if (child == 0) {
    (void)close(diagnostic_pipe[0]);
    if (dup2(diagnostic_pipe[1], STDERR_FILENO) < 0) {
      _exit(126);
    }
    (void)close(diagnostic_pipe[1]);
    execl(executable, executable, mode, (char *)NULL);
    _exit(127);
  }
  (void)close(diagnostic_pipe[1]);
  while (used + 1U < sizeof(diagnostic)) {
    const ssize_t amount =
        read(diagnostic_pipe[0], diagnostic + used,
             sizeof(diagnostic) - used - 1U);
    if (amount > 0) {
      used += (size_t)amount;
      continue;
    }
    if (amount < 0 && errno == EINTR) {
      continue;
    }
    break;
  }
  (void)close(diagnostic_pipe[0]);
  diagnostic[used] = '\0';
  while (waitpid(child, &child_status, 0) < 0) {
    if (errno != EINTR) {
      return 0;
    }
  }
  return WIFEXITED(child_status) &&
         WEXITSTATUS(child_status) == EXIT_FAILURE &&
         strstr(diagnostic, expected_message) != NULL &&
         strstr(diagnostic, forbidden_message) == NULL;
}

static int run_oracle_controls(const char *executable) {
  if (!expect_mutation_failure(executable, "--mutate-video",
                               "cogmaster_sms: video SHA-256 mismatch",
                               "cogmaster_sms: PCM SHA-256 mismatch")) {
    return fail("video oracle mutation did not fail independently");
  }
  if (!expect_mutation_failure(executable, "--mutate-pcm",
                               "cogmaster_sms: PCM SHA-256 mismatch",
                               "cogmaster_sms: video SHA-256 mismatch")) {
    return fail("PCM oracle mutation did not fail independently");
  }
  (void)puts("cogmaster_sms: oracle mutations isolated result=pass");
  return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
  int mutate_video = 0;
  int mutate_pcm = 0;
  if (argc == 2 && strcmp(argv[1], "--oracle-controls") == 0) {
    return run_oracle_controls(argv[0]);
  }
  if (argc == 2 && strcmp(argv[1], "--mutate-video") == 0) {
    mutate_video = 1;
  } else if (argc == 2 && strcmp(argv[1], "--mutate-pcm") == 0) {
    mutate_pcm = 1;
  } else if (argc != 1) {
    return fail("unknown test mode");
  }
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_profile named_profile = {.struct_size = sizeof(named_profile)};
  lf_instance *instance = NULL;
  lf_instance *named_instance = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_run_result run_result = {.struct_size = sizeof(run_result)};
  uint8_t rom[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_CAPACITY];
  uint8_t canonical_video[VIDEO_WIDTH * VIDEO_HEIGHT * 3U];
  uint8_t canonical_pcm[AUDIO_SEQUENCE_CAPACITY * 2U];
  uint8_t rom_digest[32];
  uint8_t video_digest[32];
  uint8_t pcm_digest[32];
  uint8_t expected_video_digest[32];
  uint8_t expected_pcm_digest[32];
  int16_t audio[AUDIO_STORAGE];
  size_t pcm_samples = 0U;
  int audio_min = INT16_MAX;
  int audio_max = INT16_MIN;
  const size_t rom_bytes =
      lf_build_cogmaster_sms_fixture(rom, sizeof(rom));
  const lf_status status =
      lf_get_profile("cogmaster-sms-ntsc-v1", NULL, &profile);
  const lf_status named_status = lf_get_profile(
      "cogmaster-sms-ntsc-v1", "sms2-export-ntsc-fm-off", &named_profile);
  if (status != LF_OK) {
    (void)fprintf(stderr,
                   "cogmaster_sms: profile lookup failed status=%u\n",
                   (unsigned int)status);
    return EXIT_FAILURE;
  }
  if (!profile_matches(&profile)) {
    return fail("profile metadata mismatch");
  }
  if (named_status != LF_OK || !profile_matches(&named_profile)) {
    return fail("named profile metadata mismatch");
  }
  if (rom_bytes != sizeof(rom)) {
    return fail("generated ROM extent mismatch");
  }
  if (!lf_sha256_bytes(rom, rom_bytes, rom_digest) ||
      !digest_matches(rom_digest, lf_cogmaster_sms_oracle_rom_sha256)) {
    return fail("fixture SHA-256 mismatch");
  }
  if (lf_create("cogmaster-sms-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL ||
      lf_create("cogmaster-sms-ntsc-v1", NULL, &named_instance) != LF_OK ||
      named_instance == NULL) {
    (void)lf_destroy(&instance);
    (void)lf_destroy(&named_instance);
    return fail("instance creation failed");
  }
  {
    const lf_load_request load_request = {
        .struct_size = sizeof(load_request),
        .content_data = rom,
        .content_size_bytes = rom_bytes,
        .configuration_id = "sms2-export-ntsc-fm-off",
    };
    if (lf_load(named_instance, &load_request, &load_result) != LF_OK ||
        load_result.loaded != 1U ||
        load_result.content_size_bytes != rom_bytes ||
        load_result.effective_configuration_id == NULL ||
        strcmp(load_result.effective_configuration_id,
               "sms2-export-ntsc-fm-off") != 0) {
      (void)lf_destroy(&instance);
      (void)lf_destroy(&named_instance);
      return fail("named configuration load failed");
    }
  }
  if (lf_destroy(&named_instance) != LF_OK || named_instance != NULL) {
    (void)lf_destroy(&instance);
    return fail("named instance destroy failed");
  }
  load_result = (lf_load_result){.struct_size = sizeof(load_result)};
  {
    const lf_load_request load_request = {
        .struct_size = sizeof(load_request),
        .content_data = rom,
        .content_size_bytes = rom_bytes,
        .configuration_id = NULL,
    };
    if (lf_load(instance, &load_request, &load_result) != LF_OK ||
        load_result.loaded != 1U ||
        load_result.content_size_bytes != rom_bytes ||
        load_result.effective_configuration_id == NULL ||
        strcmp(load_result.effective_configuration_id,
               "sms2-export-ntsc-fm-off") != 0) {
      (void)lf_destroy(&instance);
      return fail("default configuration load failed");
    }
  }
  memset(video, OUTPUT_SENTINEL, sizeof(video));
  for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  {
    lf_run_request request = {
        .struct_size = sizeof(request),
        .work_units = 1U,
        .video_data = video,
        .video_capacity_bytes = VIDEO_REQUIRED_EXTENT - 1U,
        .video_stride_bytes = VIDEO_STRIDE,
        .audio_data = audio,
        .audio_capacity_samples = AUDIO_CAPACITY,
    };
    if (lf_advance(instance, &request, &run_result) != LF_BUFFER_TOO_SMALL ||
        run_result.actual_units != 0U || run_result.cumulative_units != 0U ||
        !buffers_are_sentinel(video, audio)) {
      (void)lf_destroy(&instance);
      return fail("short-buffer preflight was not transactional");
    }
  }
  for (size_t frame = 0U; frame < LF_COGMASTER_SMS_ORACLE_FRAME_COUNT;
       ++frame) {
    memset(video, OUTPUT_SENTINEL, sizeof(video));
    for (size_t index = 0U; index < AUDIO_STORAGE; ++index) {
      audio[index] = AUDIO_SENTINEL;
    }
    run_result = (lf_run_result){.struct_size = sizeof(run_result)};
    {
      const lf_run_request request = {
          .struct_size = sizeof(request),
          .work_units = 1U,
          .video_data = video,
          .video_capacity_bytes = VIDEO_CAPACITY,
          .video_stride_bytes = VIDEO_STRIDE,
          .audio_data = audio,
          .audio_capacity_samples = AUDIO_CAPACITY,
      };
      if (lf_advance(instance, &request, &run_result) != LF_OK ||
          run_result.actual_units != 1U || run_result.video_valid != 1U ||
          run_result.audio_valid != 1U ||
          run_result.cumulative_units != (uint64_t)(frame + 1U) ||
          run_result.video_width != VIDEO_WIDTH ||
          run_result.video_height != VIDEO_HEIGHT ||
          run_result.video_stride_bytes != VIDEO_STRIDE ||
          run_result.video_extent_bytes != VIDEO_REQUIRED_EXTENT ||
          run_result.overshoot_units != 0U ||
          run_result.stop_reason != LF_STOP_BUDGET_REACHED ||
          run_result.video_format != LF_VIDEO_RGB24 ||
          run_result.audio_encoding != LF_AUDIO_S16_NATIVE ||
          run_result.audio_layout != LF_AUDIO_INTERLEAVED ||
          run_result.audio_rate_numerator != 48000U ||
          run_result.audio_rate_denominator != 1U ||
          run_result.audio_channels != 1U ||
          (run_result.audio_produced_samples != 801U &&
           run_result.audio_produced_samples != 802U) ||
          !output_canaries_are_intact(video, audio,
                                      run_result.audio_produced_samples) ||
          pcm_samples + run_result.audio_produced_samples >
              AUDIO_SEQUENCE_CAPACITY) {
        (void)lf_destroy(&instance);
        return fail("bounded public frame contract failed");
      }
    }
    for (size_t index = 0U; index < run_result.audio_produced_samples;
         ++index) {
      const uint16_t sample_bits = (uint16_t)audio[index];
      const int sample_value = (int)audio[index];
      canonical_pcm[pcm_samples * 2U] =
          (uint8_t)(sample_bits & UINT16_C(0x00FF));
      canonical_pcm[pcm_samples * 2U + 1U] =
          (uint8_t)(sample_bits >> 8U);
      if (sample_value < audio_min) {
        audio_min = sample_value;
      }
      if (sample_value > audio_max) {
        audio_max = sample_value;
      }
      pcm_samples += 1U;
    }
  }
  if (pcm_samples != LF_COGMASTER_SMS_ORACLE_AUDIO_SAMPLE_COUNT ||
      audio_min >= 0 || audio_max <= 0) {
    (void)lf_destroy(&instance);
    return fail("PCM sample count or audible transition mismatch");
  }
  for (size_t row = 0U; row < VIDEO_HEIGHT; ++row) {
    memcpy(canonical_video + row * VIDEO_WIDTH * 3U,
           video + row * VIDEO_STRIDE, VIDEO_WIDTH * 3U);
  }
  if (video[(size_t)32U * VIDEO_STRIDE + 32U * 3U] != UINT8_C(0xFF) ||
      video[(size_t)32U * VIDEO_STRIDE + 32U * 3U + 1U] != 0U ||
      video[(size_t)32U * VIDEO_STRIDE + 32U * 3U + 2U] != 0U ||
      video[(size_t)32U * VIDEO_STRIDE + 224U * 3U] != 0U ||
      video[(size_t)32U * VIDEO_STRIDE + 224U * 3U + 1U] != UINT8_C(0xFF) ||
      video[(size_t)32U * VIDEO_STRIDE + 224U * 3U + 2U] != 0U) {
    (void)lf_destroy(&instance);
    return fail("color location expectation mismatch");
  }
  if (!lf_sha256_bytes(canonical_video, sizeof(canonical_video),
                       video_digest) ||
      !lf_sha256_bytes(canonical_pcm, pcm_samples * 2U, pcm_digest)) {
    (void)lf_destroy(&instance);
    return fail("output digest calculation failed");
  }
  memcpy(expected_video_digest, lf_cogmaster_sms_oracle_video_sha256,
         sizeof(expected_video_digest));
  memcpy(expected_pcm_digest, lf_cogmaster_sms_oracle_pcm_sha256,
         sizeof(expected_pcm_digest));
  if (mutate_video != 0) {
    expected_video_digest[0] ^= UINT8_C(0x01);
  }
  if (mutate_pcm != 0) {
    expected_pcm_digest[0] ^= UINT8_C(0x01);
  }
  if (!digest_matches(video_digest, expected_video_digest)) {
    (void)lf_destroy(&instance);
    return fail("video SHA-256 mismatch");
  }
  if (!digest_matches(pcm_digest, expected_pcm_digest)) {
    (void)lf_destroy(&instance);
    return fail("PCM SHA-256 mismatch");
  }
  (void)printf("cogmaster_sms: frames=%u video=%ux%u audio=%zu samples "
               "pixel_left=ff0000 pixel_right=00ff00 result=pass\n",
               LF_COGMASTER_SMS_ORACLE_FRAME_COUNT,
               run_result.video_width, run_result.video_height, pcm_samples);
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail("instance destroy failed");
  }
  return EXIT_SUCCESS;
}
#endif
