#include <libfuturo/libfuturo.h>

#include "muhtari_fixture.h"
#include "muhtari_oracle.h"
#include "muhtari_snapshot_fixture.h"
#include "muhtari_snapshot_oracle.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define LF_MUHTARI_API8_PROFILE "muhtari-ntsc-v2"
#define LF_MUHTARI_API8_CONFIGURATION "muhtari-ntsc-battery-diagnostic"
#define LF_MUHTARI_API8_VIDEO_WIDTH 320U
#define LF_MUHTARI_API8_VIDEO_HEIGHT 242U
#define LF_MUHTARI_API8_AUDIO_SAMPLES 801U

static int fail(const char *message, lf_status status) {
  (void)fprintf(stderr, "muhtari_api8_profile: %s status=%d\n", message,
                (int)status);
  return 1;
}

static void snapshot_digest(const uint8_t *bytes, size_t extent,
                            char hex[65]) {
  lf_muhtari_oracle_sha256 context;
  uint8_t digest[32];
  lf_muhtari_oracle_sha256_init(&context);
  lf_muhtari_oracle_sha256_update(&context, bytes, extent);
  lf_muhtari_oracle_sha256_finish(&context, digest);
  lf_muhtari_oracle_hex_digest(digest, hex);
}

static int fixture_boundary(int oracle_controls) {
  uint8_t content[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t video[LF_MUHTARI_API8_VIDEO_WIDTH * LF_MUHTARI_API8_VIDEO_HEIGHT];
  int16_t audio[LF_MUHTARI_API8_AUDIO_SAMPLES];
  uint8_t media[LF_MUHTARI_SNAPSHOT_FIXTURE_MEDIA_BYTES];
  uint8_t expected_media[LF_MUHTARI_SNAPSHOT_FIXTURE_MEDIA_BYTES];
  uint8_t wrong_media[LF_MUHTARI_SNAPSHOT_FIXTURE_MEDIA_BYTES];
  char fixture_digest[65];
  lf_instance *instance = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_run_result run_result = {.struct_size = sizeof(run_result)};
  lf_media_info media_info = {.struct_size = sizeof(media_info)};
  const lf_load_request load_request = {
      .struct_size = sizeof(load_request),
      .content_data = content,
      .content_size_bytes = sizeof(content),
      .configuration_id = LF_MUHTARI_API8_CONFIGURATION,
  };
  const lf_run_request run_request = {
      .struct_size = sizeof(run_request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = sizeof(video),
      .video_stride_bytes = LF_MUHTARI_API8_VIDEO_WIDTH,
      .audio_data = audio,
      .audio_capacity_samples = LF_MUHTARI_API8_AUDIO_SAMPLES,
  };
  lf_status status = LF_OK;

  if (lf_build_muhtari_snapshot_fixture(content, sizeof(content)) !=
      sizeof(content)) {
    return fail("generated HSC/SaveKey A78 construction failed",
                LF_INVALID_ARGUMENT);
  }
  if (!lf_muhtari_oracle_sha256_self_check()) {
    return fail("independent SHA-256 known-vector check failed",
                LF_UNSUPPORTED);
  }
  snapshot_digest(content, sizeof(content), fixture_digest);
  (void)printf("muhtari_api8_fixture_identity: bytes=%zu sha256=%s program=generated-linear-a78 topology=HSC-2048+SaveKey-32768 delay-outer=%u delay-inner=%u\n",
               sizeof(content), fixture_digest,
               LF_MUHTARI_SNAPSHOT_FIXTURE_DELAY_OUTER,
               LF_MUHTARI_SNAPSHOT_FIXTURE_DELAY_INNER);
  status = lf_create(LF_MUHTARI_API8_PROFILE, NULL, &instance);
  if (status != LF_OK || instance == NULL) {
    return fail("public API 8 instance creation failed", status);
  }
  status = lf_load(instance, &load_request, &load_result);
  if (status != LF_OK || load_result.loaded != 1U) {
    (void)lf_destroy(&instance);
    return fail("generated HSC/SaveKey fixture load failed", status);
  }
  memset(media, 0xA5, sizeof(media));
  status = lf_copy_media(instance, media, sizeof(media), &media_info);
  if (status != LF_OK || media_info.extent_bytes != sizeof(media) ||
      media_info.identity == NULL ||
      strcmp(media_info.identity, "muhtari-battery-v1") != 0) {
    (void)lf_destroy(&instance);
    return fail("initial 34816-byte battery span metadata mismatch", status);
  }
  for (size_t index = 0U; index < sizeof(media); ++index) {
    if (media[index] != UINT8_C(0xFF)) {
      (void)lf_destroy(&instance);
      return fail("initial HSC/SaveKey byte is not the independent 0xFF literal",
                  LF_UNSUPPORTED);
    }
  }
  for (uint32_t frame = 1U; frame <= 3U; ++frame) {
    char video_digest[65];
    char audio_digest[65];
    char battery_digest[65];
    lf_muhtari_snapshot_expected_frame expected;
    status = lf_advance(instance, &run_request, &run_result);
    if (status != LF_OK || run_result.actual_units != 1U ||
        run_result.video_valid != 1U || run_result.audio_valid != 1U ||
        run_result.cumulative_units != frame) {
      (void)lf_destroy(&instance);
      return fail("public frame did not produce diagnostic outputs", status);
    }
    status = lf_copy_media(instance, media, sizeof(media), &media_info);
    if (status != LF_OK || media_info.extent_bytes != sizeof(media)) {
      (void)lf_destroy(&instance);
      return fail("public frame battery copy failed", status);
    }
    if (!lf_muhtari_snapshot_expected(frame, &expected) ||
        !lf_muhtari_snapshot_fill_expected_battery(frame, expected_media)) {
      (void)lf_destroy(&instance);
      return fail("fixed public-frame oracle is unavailable", LF_UNSUPPORTED);
    }
    {
      const char *mismatch = lf_muhtari_snapshot_first_mismatch(
          video, audio, run_result.audio_produced_samples, media, frame,
          expected.audio_samples, expected.video_sha256, expected.pcm_sha256,
          expected_media);
      if (mismatch != NULL ||
          media_info.guest_generation != expected.generation) {
        (void)fprintf(stderr,
                      "muhtari_api8_fixture_boundary: independent %s literal failed at frame %u generation=%llu expected-generation=%llu\n",
                      mismatch != NULL ? mismatch : "generation", frame,
                      (unsigned long long)media_info.guest_generation,
                      (unsigned long long)expected.generation);
        (void)lf_destroy(&instance);
        return 1;
      }
    }
    snapshot_digest(video, sizeof(video), video_digest);
    lf_muhtari_oracle_pcm_digest(audio, run_result.audio_produced_samples,
                                 audio_digest);
    snapshot_digest(media, sizeof(media), battery_digest);
    if (strcmp(battery_digest, expected.battery_sha256) != 0) {
      (void)lf_destroy(&instance);
      return fail("independent full-span battery digest mismatch",
                  LF_UNSUPPORTED);
    }
    (void)printf("muhtari_api8_fixture_vector: frame=%u samples=%zu video=%s pcm=%s battery=%s hsc=%02X savekey=%02X generation=%llu\n",
                 frame, run_result.audio_produced_samples, video_digest,
                 audio_digest, battery_digest,
                 media[LF_MUHTARI_SNAPSHOT_FIXTURE_HSC_OFFSET],
                 media[LF_MUHTARI_SNAPSHOT_FIXTURE_SAVEKEY_OFFSET],
                 (unsigned long long)media_info.guest_generation);
    if (frame == LF_MUHTARI_SNAPSHOT_R2_FRAME &&
        media[LF_MUHTARI_SNAPSHOT_FIXTURE_SAVEKEY_OFFSET] !=
            LF_MUHTARI_SNAPSHOT_R2_SAVEKEY_VALUE) {
      (void)fprintf(stderr,
                    "muhtari_api8_fixture_boundary: pending R2 SaveKey literal at aggregate offset %u expected 0x%02X, observed 0x%02X after frame %u\n",
                    LF_MUHTARI_SNAPSHOT_FIXTURE_SAVEKEY_OFFSET,
                    LF_MUHTARI_SNAPSHOT_R2_SAVEKEY_VALUE,
                    media[LF_MUHTARI_SNAPSHOT_FIXTURE_SAVEKEY_OFFSET], frame);
      (void)lf_destroy(&instance);
      return 1;
    }
    if (frame == LF_MUHTARI_SNAPSHOT_R3_FRAME &&
        media[LF_MUHTARI_SNAPSHOT_FIXTURE_SAVEKEY_OFFSET] !=
            LF_MUHTARI_SNAPSHOT_R3_SAVEKEY_VALUE) {
      (void)fprintf(stderr,
                    "muhtari_api8_fixture_boundary: published R3 SaveKey literal at aggregate offset %u expected 0x%02X, observed 0x%02X after frame %u\n",
                    LF_MUHTARI_SNAPSHOT_FIXTURE_SAVEKEY_OFFSET,
                    LF_MUHTARI_SNAPSHOT_R3_SAVEKEY_VALUE,
                    media[LF_MUHTARI_SNAPSHOT_FIXTURE_SAVEKEY_OFFSET], frame);
      (void)lf_destroy(&instance);
      return 1;
    }
  }
  if (oracle_controls != 0) {
    lf_muhtari_snapshot_expected_frame expected;
    char wrong_video[65];
    char wrong_pcm[65];
    const char *mismatch = NULL;
    if (!lf_muhtari_snapshot_expected(LF_MUHTARI_SNAPSHOT_R3_FRAME,
                                      &expected) ||
        !lf_muhtari_snapshot_fill_expected_battery(
            LF_MUHTARI_SNAPSHOT_R3_FRAME, expected_media)) {
      (void)lf_destroy(&instance);
      return fail("oracle-control expectations are unavailable",
                  LF_UNSUPPORTED);
    }
    memcpy(wrong_media, expected_media, sizeof(wrong_media));
    wrong_media[LF_MUHTARI_SNAPSHOT_FIXTURE_SAVEKEY_OFFSET] ^= UINT8_C(0x01);
    memcpy(wrong_video, expected.video_sha256, sizeof(wrong_video));
    wrong_video[0] = wrong_video[0] == '0' ? '1' : '0';
    memcpy(wrong_pcm, expected.pcm_sha256, sizeof(wrong_pcm));
    wrong_pcm[0] = wrong_pcm[0] == '0' ? '1' : '0';
    mismatch = lf_muhtari_snapshot_first_mismatch(
        video, audio, run_result.audio_produced_samples, media,
        LF_MUHTARI_SNAPSHOT_R3_FRAME, expected.audio_samples + 1U,
        expected.video_sha256, expected.pcm_sha256, expected_media);
    if (mismatch == NULL || strcmp(mismatch, "frame") != 0) {
      (void)lf_destroy(&instance);
      return fail("wrong frame-count oracle did not fail at frame assertion",
                  LF_UNSUPPORTED);
    }
    mismatch = lf_muhtari_snapshot_first_mismatch(
        video, audio, run_result.audio_produced_samples, media,
        LF_MUHTARI_SNAPSHOT_R3_FRAME, expected.audio_samples, wrong_video,
        expected.pcm_sha256, expected_media);
    if (mismatch == NULL || strcmp(mismatch, "video") != 0) {
      (void)lf_destroy(&instance);
      return fail("wrong video oracle did not fail at video assertion",
                  LF_UNSUPPORTED);
    }
    mismatch = lf_muhtari_snapshot_first_mismatch(
        video, audio, run_result.audio_produced_samples, media,
        LF_MUHTARI_SNAPSHOT_R3_FRAME, expected.audio_samples,
        expected.video_sha256, wrong_pcm, expected_media);
    if (mismatch == NULL || strcmp(mismatch, "audio") != 0) {
      (void)lf_destroy(&instance);
      return fail("wrong audio oracle did not fail at audio assertion",
                  LF_UNSUPPORTED);
    }
    mismatch = lf_muhtari_snapshot_first_mismatch(
        video, audio, run_result.audio_produced_samples, media,
        LF_MUHTARI_SNAPSHOT_R3_FRAME, expected.audio_samples,
        expected.video_sha256, expected.pcm_sha256, wrong_media);
    if (mismatch == NULL || strcmp(mismatch, "battery") != 0) {
      (void)lf_destroy(&instance);
      return fail("wrong battery oracle did not fail at full-span assertion",
                  LF_UNSUPPORTED);
    }
    (void)puts("muhtari_api8_fixture_oracle_controls: frame,video,audio,battery literals rejected");
  }
  status = lf_destroy(&instance);
  if (status != LF_OK || instance != NULL) {
    return fail("public instance destruction failed", status);
  }
  (void)puts("muhtari_api8_fixture_boundary: R2 frame 2 pending page and R3 frame 3 published; full-span literals verified");
  return 0;
}

static int snapshot_check_frame(lf_instance *instance, uint32_t frame,
                                uint32_t expected_buttons,
                                uint8_t *media, lf_media_info *media_info) {
  uint8_t video[LF_MUHTARI_API8_VIDEO_WIDTH * LF_MUHTARI_API8_VIDEO_HEIGHT];
  int16_t audio[LF_MUHTARI_API8_AUDIO_SAMPLES];
  lf_run_result run_result = {.struct_size = sizeof(run_result)};
  const lf_run_request run_request = {
      .struct_size = sizeof(run_request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = sizeof(video),
      .video_stride_bytes = LF_MUHTARI_API8_VIDEO_WIDTH,
      .audio_data = audio,
      .audio_capacity_samples = LF_MUHTARI_API8_AUDIO_SAMPLES,
  };
  lf_muhtari_snapshot_expected_frame expected;
  uint8_t expected_media[LF_MUHTARI_SNAPSHOT_FIXTURE_MEDIA_BYTES];
  lf_status status = lf_advance(instance, &run_request, &run_result);
  if (status != LF_OK || run_result.actual_units != 1U ||
      run_result.cumulative_units != frame || run_result.video_valid != 1U ||
      run_result.audio_valid != 1U ||
      run_result.sampled_buttons != expected_buttons ||
      !lf_muhtari_snapshot_expected(frame, &expected) ||
      !lf_muhtari_snapshot_fill_expected_battery(frame, expected_media)) {
    (void)fprintf(stderr,
                  "muhtari_api8_snapshot_contract: frame %u advance metadata mismatch status=%d cumulative=%llu\n",
                  frame, (int)status,
                  (unsigned long long)run_result.cumulative_units);
    return 0;
  }
  status = lf_copy_media(instance, media,
                         LF_MUHTARI_SNAPSHOT_FIXTURE_MEDIA_BYTES, media_info);
  if (status != LF_OK ||
      lf_muhtari_snapshot_first_mismatch(
          video, audio, run_result.audio_produced_samples, media, frame,
          expected.audio_samples, expected.video_sha256, expected.pcm_sha256,
          expected_media) != NULL) {
    (void)fprintf(stderr,
                  "muhtari_api8_snapshot_contract: frame %u independent video/audio oracle mismatch status=%d\n",
                  frame, (int)status);
    return 0;
  }
  if (memcmp(media, expected_media, sizeof(expected_media)) != 0) {
    (void)fprintf(stderr,
                  "muhtari_api8_snapshot_contract: frame %u full-span battery oracle mismatch\n",
                  frame);
    return 0;
  }
  return media_info->extent_bytes ==
             LF_MUHTARI_SNAPSHOT_FIXTURE_MEDIA_BYTES &&
         media_info->identity != NULL &&
         strcmp(media_info->identity, "muhtari-battery-v1") == 0;
}

static int snapshot_buffer_matches(lf_instance *instance, const uint8_t *prior,
                                   size_t extent_bytes) {
  uint8_t *current = (uint8_t *)malloc(extent_bytes);
  int matches = 0;
  if (current == NULL) {
    return 0;
  }
  if (lf_capture_snapshot(instance, current, extent_bytes) == LF_OK) {
    matches = memcmp(current, prior, extent_bytes) == 0;
  }
  free(current);
  return matches;
}

static int snapshot_contract(void) {
  uint8_t content[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t altered_content[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t media[LF_MUHTARI_SNAPSHOT_FIXTURE_MEDIA_BYTES];
  uint8_t expected_media[LF_MUHTARI_SNAPSHOT_FIXTURE_MEDIA_BYTES];
  uint8_t *snapshot = NULL;
  uint8_t *snapshot_with_canary = NULL;
  uint8_t *baseline = NULL;
  uint32_t supported = 0U;
  size_t required_bytes = 0U;
  lf_instance *producer = NULL;
  lf_instance *receiver = NULL;
  lf_instance *default_route = NULL;
  lf_instance *wrong_content = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_media_info media_info = {.struct_size = sizeof(media_info)};
  lf_status status = LF_OK;
  const lf_load_request load_request = {
      .struct_size = sizeof(load_request),
      .content_data = content,
      .content_size_bytes = sizeof(content),
      .configuration_id = LF_MUHTARI_API8_CONFIGURATION,
  };

  status = lf_get_capability(LF_MUHTARI_API8_PROFILE,
                             LF_MUHTARI_API8_CONFIGURATION,
                             LF_CAP_SNAPSHOT, &supported);
  if (status != LF_OK || supported != 1U) {
    (void)fprintf(stderr,
                  "muhtari_api8_snapshot_contract: selected API 8 battery configuration expected supported=1, status=%d supported=%u\n",
                  (int)status, supported);
    return 1;
  }
  supported = 99U;
  status = lf_get_capability(LF_MUHTARI_API8_PROFILE, NULL,
                             LF_CAP_SNAPSHOT, &supported);
  if (status != LF_UNSUPPORTED || supported != 0U) {
    return fail("default API 8 configuration unexpectedly advertises snapshots",
                status);
  }
  if (lf_build_muhtari_snapshot_fixture(content, sizeof(content)) !=
      sizeof(content)) {
    return fail("generated A78 fixture construction failed", LF_INVALID_ARGUMENT);
  }
  memcpy(altered_content, content, sizeof(content));
  altered_content[17U] ^= UINT8_C(0x01);

  status = lf_create(LF_MUHTARI_API8_PROFILE, NULL, &producer);
  if (status != LF_OK || producer == NULL) {
    return fail("snapshot producer creation failed", status);
  }
  if (lf_get_snapshot_size(producer, &required_bytes) != LF_INVALID_ARGUMENT ||
      lf_capture_snapshot(producer, content, sizeof(content)) !=
          LF_INVALID_ARGUMENT ||
      lf_restore_snapshot(producer, content, sizeof(content)) !=
          LF_INVALID_ARGUMENT ||
      lf_get_snapshot_size(producer, NULL) != LF_INVALID_ARGUMENT ||
      lf_capture_snapshot(producer, NULL, 0U) != LF_INVALID_ARGUMENT ||
      lf_restore_snapshot(producer, NULL, 0U) != LF_INVALID_ARGUMENT) {
    (void)lf_destroy(&producer);
    return fail("pre-load snapshot operation did not reject", LF_UNSUPPORTED);
  }
  status = lf_load(producer, &load_request, &load_result);
  if (status != LF_OK || load_result.loaded != 1U) {
    (void)lf_destroy(&producer);
    return fail("snapshot producer fixture load failed", status);
  }
  if (!snapshot_check_frame(producer, 1U, 0U, media, &media_info) ||
      !snapshot_check_frame(producer, LF_MUHTARI_SNAPSHOT_R2_FRAME, 0U, media,
                            &media_info)) {
    (void)lf_destroy(&producer);
    return 1;
  }
  if (!lf_muhtari_snapshot_fill_expected_battery(
          LF_MUHTARI_SNAPSHOT_R2_FRAME, expected_media) ||
      lf_copy_media(producer, media, sizeof(media), &media_info) != LF_OK ||
      memcmp(media, expected_media, sizeof(media)) != 0 ||
      media_info.guest_generation != LF_MUHTARI_SNAPSHOT_R2_GENERATION) {
    (void)lf_destroy(&producer);
    return fail("producer did not reach literal R2 battery state",
                LF_UNSUPPORTED);
  }
  {
    const lf_input pending_input = {.struct_size = sizeof(pending_input),
                                    .buttons = 1U};
    status = lf_set_input(producer, &pending_input);
    if (status != LF_OK) {
      (void)lf_destroy(&producer);
      return fail("pending snapshot input setup failed", status);
    }
  }
  status = lf_get_snapshot_size(producer, &required_bytes);
  if (status != LF_OK || required_bytes <= 388U ||
      required_bytes > 128U * 1024U * 1024U) {
    (void)lf_destroy(&producer);
    return fail("qualified snapshot size query failed", status);
  }
  {
    uint8_t short_buffer[64];
    int short_buffer_unchanged = 1;
    memset(short_buffer, 0xA5, sizeof(short_buffer));
    if (lf_capture_snapshot(producer, short_buffer, sizeof(short_buffer)) !=
        LF_BUFFER_TOO_SMALL) {
      short_buffer_unchanged = 0;
    }
    for (size_t index = 0U; index < sizeof(short_buffer); ++index) {
      if (short_buffer[index] != 0xA5U) {
        short_buffer_unchanged = 0;
      }
    }
    if (!short_buffer_unchanged) {
      (void)lf_destroy(&producer);
      return fail("short snapshot capture changed caller bytes",
                  LF_UNSUPPORTED);
    }
  }
  if (lf_capture_snapshot(producer, NULL, 0U) != LF_INVALID_ARGUMENT ||
      lf_restore_snapshot(producer, NULL, required_bytes) !=
          LF_INVALID_ARGUMENT) {
    (void)lf_destroy(&producer);
    return fail("null snapshot input was not rejected", LF_UNSUPPORTED);
  }
  snapshot_with_canary = (uint8_t *)malloc(required_bytes + 32U);
  if (snapshot_with_canary == NULL) {
    (void)lf_destroy(&producer);
    return fail("snapshot caller buffer allocation failed", LF_RESOURCE_EXHAUSTED);
  }
  memset(snapshot_with_canary, 0xA5, required_bytes + 32U);
  if (lf_capture_snapshot(producer, snapshot_with_canary,
                          required_bytes + 32U) != LF_OK) {
    free(snapshot_with_canary);
    (void)lf_destroy(&producer);
    return fail("qualified snapshot capture failed", LF_UNSUPPORTED);
  }
  for (size_t index = required_bytes; index < required_bytes + 32U; ++index) {
    if (snapshot_with_canary[index] != 0xA5U) {
      free(snapshot_with_canary);
      (void)lf_destroy(&producer);
      return fail("snapshot capture overwrote caller suffix", LF_UNSUPPORTED);
    }
  }
  snapshot = (uint8_t *)malloc(required_bytes);
  if (snapshot == NULL) {
    free(snapshot_with_canary);
    (void)lf_destroy(&producer);
    return fail("snapshot caller buffer allocation failed", LF_RESOURCE_EXHAUSTED);
  }
  memcpy(snapshot, snapshot_with_canary, required_bytes);
  if (lf_get_snapshot_size(producer, &required_bytes) != LF_OK ||
      lf_capture_snapshot(producer, snapshot_with_canary,
                          required_bytes + 32U) != LF_OK ||
      memcmp(snapshot_with_canary, snapshot, required_bytes) != 0 ||
      lf_copy_media(producer, media, sizeof(media), &media_info) != LF_OK ||
      media_info.guest_generation != LF_MUHTARI_SNAPSHOT_R2_GENERATION ||
      memcmp(media, expected_media, sizeof(media)) != 0) {
    free(snapshot);
    free(snapshot_with_canary);
    (void)lf_destroy(&producer);
    return fail("size/capture advanced or changed the R2 machine state",
                LF_UNSUPPORTED);
  }
  free(snapshot_with_canary);
  snapshot_with_canary = NULL;

  if (!snapshot_check_frame(producer, LF_MUHTARI_SNAPSHOT_R3_FRAME, 1U, media,
                            &media_info)) {
    free(snapshot);
    (void)lf_destroy(&producer);
    return 1;
  }
  {
    const uint64_t generation_after_r3 = media_info.guest_generation;
    status = lf_restore_snapshot(producer, snapshot, required_bytes);
    if (status != LF_OK ||
        lf_copy_media(producer, media, sizeof(media), &media_info) != LF_OK ||
        memcmp(media, expected_media, sizeof(media)) != 0 ||
        media_info.guest_generation != generation_after_r3 + 1U) {
      free(snapshot);
      (void)lf_destroy(&producer);
      return fail("changed restore did not apply one receiver-local generation",
                  status);
    }
    status = lf_restore_snapshot(producer, snapshot, required_bytes);
    if (status != LF_OK ||
        lf_copy_media(producer, media, sizeof(media), &media_info) != LF_OK ||
        media_info.guest_generation != generation_after_r3 + 1U) {
      free(snapshot);
      (void)lf_destroy(&producer);
      return fail("identical battery restore changed receiver-local generation",
                  status);
    }
  }
  if (!snapshot_check_frame(producer, LF_MUHTARI_SNAPSHOT_R3_FRAME, 1U, media,
                            &media_info)) {
    free(snapshot);
    (void)lf_destroy(&producer);
    return 1;
  }
  status = lf_load(producer, &load_request, &load_result);
  if (status != LF_OK ||
      lf_restore_snapshot(producer, snapshot, required_bytes) !=
          LF_INVALID_ARGUMENT ||
      lf_copy_media(producer, media, sizeof(media), &media_info) != LF_OK) {
    free(snapshot);
    (void)lf_destroy(&producer);
    return fail("same-instance stale-load snapshot was not rejected", status);
  }
  for (size_t index = 0U; index < sizeof(media); ++index) {
    if (media[index] != UINT8_C(0xFF)) {
      free(snapshot);
      (void)lf_destroy(&producer);
      return fail("stale snapshot rejection changed reloaded media",
                  LF_UNSUPPORTED);
    }
  }
  status = lf_destroy(&producer);
  if (status != LF_OK || producer != NULL) {
    free(snapshot);
    return fail("snapshot producer destruction failed", status);
  }

  status = lf_create(LF_MUHTARI_API8_PROFILE, NULL, &receiver);
  if (status != LF_OK || receiver == NULL) {
    free(snapshot);
    return fail("snapshot receiver creation failed", status);
  }
  status = lf_load(receiver, &load_request, &load_result);
  if (status != LF_OK || load_result.loaded != 1U) {
    free(snapshot);
    (void)lf_destroy(&receiver);
    return fail("snapshot receiver fixture load failed", status);
  }
  status = lf_get_snapshot_size(receiver, &required_bytes);
  if (status != LF_OK) {
    free(snapshot);
    (void)lf_destroy(&receiver);
    return fail("receiver snapshot size query failed", status);
  }
  baseline = (uint8_t *)malloc(required_bytes);
  if (baseline == NULL ||
      lf_capture_snapshot(receiver, baseline, required_bytes) != LF_OK) {
    free(baseline);
    free(snapshot);
    (void)lf_destroy(&receiver);
    return fail("receiver baseline snapshot failed", LF_RESOURCE_EXHAUSTED);
  }
  {
    uint8_t *mutated = (uint8_t *)malloc(required_bytes);
    if (mutated == NULL) {
      free(baseline);
      free(snapshot);
      (void)lf_destroy(&receiver);
      return fail("snapshot mutation buffer allocation failed",
                  LF_RESOURCE_EXHAUSTED);
    }
    memcpy(mutated, snapshot, required_bytes);
    mutated[220U] ^= UINT8_C(0x01);
    if (lf_restore_snapshot(receiver, mutated, required_bytes) !=
            LF_INVALID_ARGUMENT ||
        !snapshot_buffer_matches(receiver, baseline, required_bytes)) {
      free(mutated);
      free(baseline);
      free(snapshot);
      (void)lf_destroy(&receiver);
      return fail("configuration identity preflight mutated receiver",
                  LF_UNSUPPORTED);
    }
    memcpy(mutated, snapshot, required_bytes);
    mutated[44U] ^= UINT8_C(0x01);
    if (lf_restore_snapshot(receiver, mutated, required_bytes) !=
            LF_INVALID_ARGUMENT ||
        !snapshot_buffer_matches(receiver, baseline, required_bytes)) {
      free(mutated);
      free(baseline);
      free(snapshot);
      (void)lf_destroy(&receiver);
      return fail("build identity preflight mutated receiver", LF_UNSUPPORTED);
    }
    memcpy(mutated, snapshot, required_bytes);
    mutated[16U] ^= UINT8_C(0x01);
    if (lf_restore_snapshot(receiver, mutated, required_bytes) !=
            LF_INVALID_ARGUMENT ||
        !snapshot_buffer_matches(receiver, baseline, required_bytes)) {
      free(mutated);
      free(baseline);
      free(snapshot);
      (void)lf_destroy(&receiver);
      return fail("envelope extent preflight mutated receiver",
                  LF_UNSUPPORTED);
    }
    memcpy(mutated, snapshot, required_bytes);
    mutated[376U] = 0x80U;
    if (lf_restore_snapshot(receiver, mutated, required_bytes) !=
            LF_INVALID_ARGUMENT ||
        !snapshot_buffer_matches(receiver, baseline, required_bytes)) {
      free(mutated);
      free(baseline);
      free(snapshot);
      (void)lf_destroy(&receiver);
      return fail("continuation preflight mutated receiver", LF_UNSUPPORTED);
    }
    memcpy(mutated, snapshot, required_bytes);
    mutated[372U] = 0x02U;
    if (lf_restore_snapshot(receiver, mutated, required_bytes) !=
            LF_INVALID_ARGUMENT ||
        !snapshot_buffer_matches(receiver, baseline, required_bytes)) {
      free(mutated);
      free(baseline);
      free(snapshot);
      (void)lf_destroy(&receiver);
      return fail("pending-input preflight mutated receiver", LF_UNSUPPORTED);
    }
    memcpy(mutated, snapshot, required_bytes);
    mutated[required_bytes - 1U] ^= UINT8_C(0x01);
    if (lf_restore_snapshot(receiver, mutated, required_bytes) !=
            LF_INVALID_ARGUMENT ||
        !snapshot_buffer_matches(receiver, baseline, required_bytes)) {
      free(mutated);
      free(baseline);
      free(snapshot);
      (void)lf_destroy(&receiver);
      return fail("native state rejection mutated receiver", LF_UNSUPPORTED);
    }
    free(mutated);
  }
  if (lf_restore_snapshot(receiver, snapshot, required_bytes - 1U) !=
          LF_INVALID_ARGUMENT ||
      lf_restore_snapshot(receiver, snapshot, SIZE_MAX) != LF_LIMIT_EXCEEDED ||
      !snapshot_buffer_matches(receiver, baseline, required_bytes)) {
    free(baseline);
    free(snapshot);
    (void)lf_destroy(&receiver);
    return fail("invalid snapshot extents changed receiver", LF_UNSUPPORTED);
  }
  status = lf_restore_snapshot(receiver, snapshot, required_bytes);
  if (status != LF_OK ||
      !lf_muhtari_snapshot_fill_expected_battery(
          LF_MUHTARI_SNAPSHOT_R2_FRAME, expected_media) ||
      lf_copy_media(receiver, media, sizeof(media), &media_info) != LF_OK ||
      memcmp(media, expected_media, sizeof(media)) != 0 ||
      media_info.guest_generation != 1U) {
    free(baseline);
    free(snapshot);
    (void)lf_destroy(&receiver);
    return fail("new instance failed exact-content snapshot restore", status);
  }
  status = lf_restore_snapshot(receiver, snapshot, required_bytes);
  if (status != LF_OK ||
      lf_copy_media(receiver, media, sizeof(media), &media_info) != LF_OK ||
      media_info.guest_generation != 1U ||
      lf_import_media(receiver, media_info.identity, media, sizeof(media)) !=
          LF_INVALID_ARGUMENT) {
    free(baseline);
    free(snapshot);
    (void)lf_destroy(&receiver);
    return fail("identical restore or restored import lifecycle mismatch",
                status);
  }
  free(baseline);
  baseline = NULL;
  if (!snapshot_check_frame(receiver, LF_MUHTARI_SNAPSHOT_R3_FRAME, 1U, media,
                            &media_info)) {
    free(snapshot);
    (void)lf_destroy(&receiver);
    return 1;
  }
  status = lf_destroy(&receiver);
  if (status != LF_OK || receiver != NULL) {
    return fail("snapshot receiver destruction failed", status);
  }

  status = lf_create(LF_MUHTARI_API8_PROFILE, NULL, &default_route);
  if (status != LF_OK || default_route == NULL) {
    return fail("default route instance creation failed", status);
  }
  {
    const lf_load_request default_request = {
        .struct_size = sizeof(default_request),
        .content_data = content,
        .content_size_bytes = sizeof(content),
        .configuration_id = NULL,
    };
    status = lf_load(default_route, &default_request, &load_result);
  }
  if (status != LF_OK ||
      lf_get_snapshot_size(default_route, &required_bytes) != LF_UNSUPPORTED ||
      lf_restore_snapshot(default_route, snapshot, required_bytes) !=
          LF_UNSUPPORTED) {
    (void)lf_destroy(&default_route);
    return fail("default configuration unexpectedly qualified for snapshots",
                status);
  }
  (void)lf_destroy(&default_route);

  status = lf_create(LF_MUHTARI_API8_PROFILE, NULL, &wrong_content);
  if (status != LF_OK || wrong_content == NULL) {
    return fail("wrong-content instance creation failed", status);
  }
  {
    const lf_load_request wrong_request = {
        .struct_size = sizeof(wrong_request),
        .content_data = altered_content,
        .content_size_bytes = sizeof(altered_content),
        .configuration_id = LF_MUHTARI_API8_CONFIGURATION,
    };
    status = lf_load(wrong_content, &wrong_request, &load_result);
  }
  if (status != LF_OK ||
      lf_get_snapshot_size(wrong_content, &required_bytes) != LF_UNSUPPORTED ||
      lf_restore_snapshot(wrong_content, snapshot, required_bytes) !=
          LF_UNSUPPORTED) {
    (void)lf_destroy(&wrong_content);
    return fail("non-qualified content unexpectedly qualified for snapshots",
                status);
  }
  (void)lf_destroy(&wrong_content);
  free(snapshot);

  (void)puts("muhtari_api8_snapshot_contract: capability, bounded capture, identity preflight, cross-instance replay, stale-load rejection, and receiver-local battery generation verified");
  return 0;
}

int main(int argc, char **argv) {
  if (argc == 2 && strcmp(argv[1], "--fixture-boundary") == 0) {
    return fixture_boundary(0);
  }
  if (argc == 2 && strcmp(argv[1], "--fixture-oracle-controls") == 0) {
    return fixture_boundary(1);
  }
  if (argc == 2 && strcmp(argv[1], "--snapshot-contract") == 0) {
    return snapshot_contract();
  }
  if (argc != 1) {
    return fail("unknown command-line mode", LF_INVALID_ARGUMENT);
  }
  uint8_t content[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
  uint8_t video[LF_MUHTARI_API8_VIDEO_WIDTH * LF_MUHTARI_API8_VIDEO_HEIGHT];
  int16_t audio[LF_MUHTARI_API8_AUDIO_SAMPLES];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  lf_run_result run_result = {.struct_size = sizeof(run_result)};
  const lf_load_request load_request = {
      .struct_size = sizeof(load_request),
      .content_data = content,
      .content_size_bytes = sizeof(content),
      .configuration_id = LF_MUHTARI_API8_CONFIGURATION,
  };
  const lf_input input = {.struct_size = sizeof(input), .buttons = 1U};
  const lf_run_request run_request = {
      .struct_size = sizeof(run_request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = sizeof(video),
      .video_stride_bytes = LF_MUHTARI_API8_VIDEO_WIDTH,
      .audio_data = audio,
      .audio_capacity_samples = LF_MUHTARI_API8_AUDIO_SAMPLES,
  };
  lf_status status = lf_get_profile(LF_MUHTARI_API8_PROFILE,
                                    LF_MUHTARI_API8_CONFIGURATION, &profile);
  if (status != LF_OK) {
    return fail("public API 8 profile query failed", status);
  }
  if (profile.profile_id == NULL ||
      strcmp(profile.profile_id, LF_MUHTARI_API8_PROFILE) != 0 ||
      profile.core_id == NULL || strcmp(profile.core_id, "muhtari") != 0 ||
      profile.api_revision != 8U || profile.behavior_revision != 6U ||
      profile.video_format != LF_VIDEO_INDEX8 ||
      profile.video_width != LF_MUHTARI_API8_VIDEO_WIDTH ||
      profile.video_height != LF_MUHTARI_API8_VIDEO_HEIGHT ||
      profile.audio_encoding != LF_AUDIO_S16_NATIVE ||
      profile.audio_layout != LF_AUDIO_INTERLEAVED ||
      profile.audio_rate_numerator != 48000U ||
      profile.audio_rate_denominator != 1U || profile.audio_channels != 1U ||
      profile.max_audio_samples_per_call != LF_MUHTARI_API8_AUDIO_SAMPLES ||
      profile.effective_configuration_id == NULL ||
      strcmp(profile.effective_configuration_id,
             LF_MUHTARI_API8_CONFIGURATION) != 0) {
    return fail("public API 8 profile metadata mismatch", LF_UNSUPPORTED);
  }
  if (lf_build_muhtari_fixture(content, sizeof(content)) != sizeof(content)) {
    return fail("generated A78 fixture construction failed", LF_INVALID_ARGUMENT);
  }
  status = lf_create(LF_MUHTARI_API8_PROFILE, NULL, &instance);
  if (status != LF_OK || instance == NULL) {
    return fail("public API 8 instance creation failed", status);
  }
  status = lf_load(instance, &load_request, &load_result);
  if (status != LF_OK || load_result.loaded != 1U ||
      load_result.content_size_bytes != sizeof(content) ||
      load_result.effective_configuration_id == NULL ||
      strcmp(load_result.effective_configuration_id,
             LF_MUHTARI_API8_CONFIGURATION) != 0) {
    (void)lf_destroy(&instance);
    return fail("generated A78 fixture load failed", status);
  }
  status = lf_set_input(instance, &input);
  if (status != LF_OK) {
    (void)lf_destroy(&instance);
    return fail("public digital input submission failed", status);
  }
  status = lf_advance(instance, &run_request, &run_result);
  if (status != LF_OK || run_result.requested_units != 1U ||
      run_result.actual_units != 1U || run_result.overshoot_units != 0U ||
      run_result.sampled_buttons != input.buttons ||
      run_result.video_valid != 1U || run_result.audio_valid != 1U ||
      run_result.video_format != LF_VIDEO_INDEX8 ||
      run_result.audio_encoding != LF_AUDIO_S16_NATIVE ||
      run_result.audio_layout != LF_AUDIO_INTERLEAVED ||
      run_result.video_width != LF_MUHTARI_API8_VIDEO_WIDTH ||
      run_result.video_height != LF_MUHTARI_API8_VIDEO_HEIGHT ||
      run_result.audio_rate_numerator != 48000U ||
      run_result.audio_rate_denominator != 1U ||
      run_result.audio_channels != 1U || run_result.audio_produced_samples == 0U ||
      run_result.audio_produced_samples > LF_MUHTARI_API8_AUDIO_SAMPLES) {
    (void)lf_destroy(&instance);
    return fail("public frame or output metadata mismatch", status);
  }
  status = lf_destroy(&instance);
  if (status != LF_OK || instance != NULL) {
    return fail("public instance destruction failed", status);
  }
  (void)puts("muhtari_api8_profile: source=d58f125297c4d63a7a8108112a5eafff6f53a76a version=0.11.1 api=8 abi=1 behavior=6 state-format=1 profile=muhtari-ntsc-v2 fixture=owned-a78-linear-16k input=1 frame=1 video=INDEX8 audio=S16_NATIVE result=pass");
  return 0;
}
