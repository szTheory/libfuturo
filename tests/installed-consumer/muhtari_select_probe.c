#include <muhtari.h>

#include "muhtari_select_fixture.h"
#include "muhtari_select_oracle.h"

#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef LIBFUTURO_MUHTARI_SOURCE_REVISION
#error "the direct Select probe requires a verified Muhtari source revision"
#endif

#ifndef LIBFUTURO_MUHTARI_EXPECTED_VERSION
#error "the direct Select probe requires a verified Muhtari version"
#endif

#define LF_MUHTARI_SELECT_PIN \
  "d5fd241e3f4d701d73867cc2e465c56a6fe6793d"
#define LF_MUHTARI_SELECT_PARTIAL_SAMPLES UINT32_C(54)
#define LF_MUHTARI_SELECT_MIN_STEADY_SAMPLES UINT32_C(800)
#define LF_MUHTARI_SELECT_MAX_STEADY_SAMPLES UINT32_C(801)

static void *lf_muhtari_select_alloc(void *user, size_t size) {
  (void)user;
  return malloc(size);
}

static void lf_muhtari_select_free(void *user, void *pointer, size_t size) {
  (void)user;
  (void)size;
  free(pointer);
}

static int lf_muhtari_select_harness_error(const char *stage,
                                           muhtari_status status) {
  (void)fprintf(stderr,
                "muhtari_select_probe: %s status=%" PRIu32
                " result=harness-error\n",
                stage, status);
  return 2;
}

static muhtari_status lf_muhtari_select_submit(muhtari *core,
                                               int asserted) {
  muhtari_input_ex input = {0};
  input.size = (uint32_t)sizeof(input);
  input.switches = asserted != 0 ? MUHTARI_SWITCH_SELECT : 0U;
  return muhtari_set_input_ex(core, &input);
}

static muhtari_status lf_muhtari_select_advance(muhtari *core,
                                                uint8_t *video,
                                                int16_t *audio,
                                                uint32_t *audio_count) {
  muhtari_frame frame = {0};
  frame.size = (uint32_t)sizeof(frame);
  frame.video_pitch = LF_MUHTARI_SELECT_VIDEO_WIDTH;
  frame.video = video;
  frame.audio = audio;
  frame.audio_capacity = LF_MUHTARI_SELECT_MAX_STEADY_SAMPLES;
  frame.audio_count = 0U;
  const muhtari_status status = muhtari_run_frame(core, &frame);
  *audio_count = frame.audio_count;
  return status;
}

static int lf_muhtari_select_mode(int argc, char **argv,
                                  int *wrong_assertion,
                                  int *missing_release) {
  *wrong_assertion = 0;
  *missing_release = 0;
  if (argc == 1) {
    return 1;
  }
  if (argc != 2) {
    return 0;
  }
  if (strcmp(argv[1], "--wrong-assertion") == 0) {
    *wrong_assertion = 1;
    return 1;
  }
  if (strcmp(argv[1], "--missing-release") == 0) {
    *missing_release = 1;
    return 1;
  }
  return 0;
}

int main(int argc, char **argv) {
  uint8_t image[LF_MUHTARI_SELECT_FIXTURE_TOTAL_BYTES];
  uint8_t video[LF_MUHTARI_SELECT_VIDEO_WIDTH *
                LF_MUHTARI_SELECT_VIDEO_HEIGHT];
  int16_t audio[LF_MUHTARI_SELECT_MAX_STEADY_SAMPLES];
  muhtari *core = NULL;
  int wrong_assertion = 0;
  int missing_release = 0;
  int result = 2;

  if (!lf_muhtari_select_mode(argc, argv, &wrong_assertion,
                              &missing_release)) {
    (void)fprintf(stderr,
                  "muhtari_select_probe: usage: [--wrong-assertion|--missing-release]\n");
    return 2;
  }
  if (strcmp(LIBFUTURO_MUHTARI_SOURCE_REVISION,
             LF_MUHTARI_SELECT_PIN) != 0 ||
      strcmp(LIBFUTURO_MUHTARI_EXPECTED_VERSION, "0.10.0") != 0 ||
      MUHTARI_API_VERSION != 7) {
    (void)fprintf(stderr,
                  "muhtari_select_probe: compiled identity source=%s "
                  "version=%s api=%d result=harness-error\n",
                  LIBFUTURO_MUHTARI_SOURCE_REVISION,
                  LIBFUTURO_MUHTARI_EXPECTED_VERSION, MUHTARI_API_VERSION);
    return 2;
  }

  {
    muhtari_versions versions = {0};
    versions.size = (uint32_t)sizeof(versions);
    const muhtari_status status = muhtari_get_versions(&versions);
    if (status != MUHTARI_STATUS_OK) {
      return lf_muhtari_select_harness_error("get-versions", status);
    }
    if (versions.api != UINT32_C(7) || versions.library_major != UINT32_C(0) ||
        versions.library_minor != UINT32_C(10) ||
        versions.library_patch != UINT32_C(0)) {
      (void)fprintf(stderr,
                    "muhtari_select_probe: runtime identity api=%" PRIu32
                    " version=%" PRIu32 ".%" PRIu32 ".%" PRIu32
                    " result=harness-error\n",
                    versions.api, versions.library_major,
                    versions.library_minor, versions.library_patch);
      return 2;
    }
  }

  (void)printf("muhtari_select_probe: source=%s api=7 version=%s\n",
               LIBFUTURO_MUHTARI_SOURCE_REVISION,
               LIBFUTURO_MUHTARI_EXPECTED_VERSION);

  if (lf_build_muhtari_select_fixture(image, sizeof(image)) !=
      (size_t)LF_MUHTARI_SELECT_FIXTURE_TOTAL_BYTES) {
    (void)fprintf(stderr,
                  "muhtari_select_probe: fixture-generation result=harness-error\n");
    return 2;
  }

  {
    muhtari_cart_info cart = {0};
    cart.size = (uint32_t)sizeof(cart);
    const muhtari_status status =
        muhtari_probe(image, sizeof(image), &cart);
    if (status != MUHTARI_STATUS_OK) {
      return lf_muhtari_select_harness_error("probe-fixture", status);
    }
    if (cart.kind != MUHTARI_KIND_7800 ||
        cart.board != MUHTARI_BOARD_LINEAR ||
        cart.rom_size != LF_MUHTARI_SELECT_FIXTURE_ROM_BYTES) {
      (void)fprintf(stderr,
                    "muhtari_select_probe: fixture identity kind=%" PRIu32
                    " board=%" PRIu32 " rom=%" PRIu32
                    " result=harness-error\n",
                    cart.kind, cart.board, cart.rom_size);
      return 2;
    }
  }

  {
    const muhtari_config config = {
        .size = (uint32_t)sizeof(config),
        .allocator = {.alloc = lf_muhtari_select_alloc,
                      .free = lf_muhtari_select_free,
                      .user = NULL},
    };
    const muhtari_status status = muhtari_create(&config, &core);
    if (status != MUHTARI_STATUS_OK || core == NULL) {
      return lf_muhtari_select_harness_error("create", status);
    }
  }

  {
    const muhtari_media media = {
        .size = (uint32_t)sizeof(media),
        .image = image,
        .image_size = sizeof(image),
        .bios = NULL,
        .bios_size = 0U,
    };
    const muhtari_status status = muhtari_load(core, &media);
    if (status != MUHTARI_STATUS_OK) {
      result = lf_muhtari_select_harness_error("load", status);
      goto cleanup;
    }
  }

  /* The fast-boot handoff leaves only 8,190 ticks before VBLANK. Verify its
     measured 54 samples, but never use its partial image as pulse evidence. */
  if (lf_muhtari_select_submit(core, 0) != MUHTARI_STATUS_OK) {
    (void)fprintf(stderr,
                  "muhtari_select_probe: partial-input status-error\n");
    goto cleanup;
  }
  {
    uint32_t audio_count = 0U;
    const muhtari_status status =
        lf_muhtari_select_advance(core, video, audio, &audio_count);
    if (status != MUHTARI_STATUS_OK) {
      result = lf_muhtari_select_harness_error("partial-advance", status);
      goto cleanup;
    }
    if (audio_count != LF_MUHTARI_SELECT_PARTIAL_SAMPLES) {
      (void)fprintf(stderr,
                    "muhtari_select_probe: partial samples expected=%" PRIu32
                    " observed=%" PRIu32 " result=harness-error\n",
                    LF_MUHTARI_SELECT_PARTIAL_SAMPLES, audio_count);
      goto cleanup;
    }
    (void)printf("muhtari_select_probe: partial samples=%" PRIu32
                 " evidence=discarded\n",
                 audio_count);
  }

  for (size_t interval = 0U;
       interval < (size_t)LF_MUHTARI_SELECT_ORACLE_FRAME_COUNT; ++interval) {
    const lf_muhtari_select_oracle_case *expected =
        lf_muhtari_select_oracle_case_at(interval);
    int asserted = interval == 1U ? 1 : 0;
    if (interval == 1U && wrong_assertion != 0) {
      asserted = 0;
    }
    if (interval == 2U && missing_release != 0) {
      asserted = 1;
    }
    if (expected == NULL) {
      (void)fprintf(stderr,
                    "muhtari_select_probe: missing oracle interval=%zu "
                    "result=harness-error\n",
                    interval);
      goto cleanup;
    }
    {
      const muhtari_status status =
          lf_muhtari_select_submit(core, asserted);
      if (status != MUHTARI_STATUS_OK) {
        result = lf_muhtari_select_harness_error("steady-input", status);
        goto cleanup;
      }
    }
    {
      uint32_t audio_count = 0U;
      const muhtari_status status =
          lf_muhtari_select_advance(core, video, audio, &audio_count);
      if (status != MUHTARI_STATUS_OK) {
        result = lf_muhtari_select_harness_error("steady-advance", status);
        goto cleanup;
      }
      const int oracle = lf_muhtari_select_oracle_matches(
          video, (size_t)LF_MUHTARI_SELECT_VIDEO_WIDTH, interval);
      if (oracle == LF_MUHTARI_SELECT_ORACLE_INVALID) {
        goto cleanup;
      }
      if (oracle == LF_MUHTARI_SELECT_ORACLE_MISMATCH) {
        (void)printf("muhtari_select_probe: observation interval=%s pin=%s "
                     "samples=%" PRIu32 " marker=0x%02x\n",
                     expected->interval, expected->pin, audio_count,
                     (unsigned int)video[0]);
        result = 1;
        goto cleanup;
      }
      (void)printf("muhtari_select_probe: observation interval=%s pin=%s "
                   "samples=%" PRIu32 " marker=0x%02x\n",
                   expected->interval, expected->pin, audio_count,
                   (unsigned int)video[0]);
      if (audio_count < LF_MUHTARI_SELECT_MIN_STEADY_SAMPLES ||
          audio_count > LF_MUHTARI_SELECT_MAX_STEADY_SAMPLES) {
        (void)fprintf(stderr,
                      "muhtari_select_probe: interval=%s samples valid=800..801"
                      " observed=%" PRIu32
                      " result=harness-error\n",
                      expected->interval, audio_count);
        goto cleanup;
      }
    }
  }

  (void)printf("muhtari_select_probe: signal=high,low,high "
               "partial=discarded partial_samples=54 steady_samples=800-or-801 "
               "markers=0x35,0x62,0x35 result=pass\n");
  result = 0;

cleanup:
  muhtari_destroy(core);
  return result;
}
