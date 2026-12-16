#include "genewhip_sram_fixture.h"
#include "sha256.h"

#include <libfuturo/libfuturo.h>

#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define LF_GENEWHIP_SRAM_BYTES ((size_t)8192U)
#define LF_GENEWHIP_VIDEO_BYTES ((size_t)320U * (size_t)224U * 3U)
#define LF_GENEWHIP_AUDIO_SCALARS ((size_t)65536U)
#define LF_GENEWHIP_SRAM_CONFIG "genewhip-va3-ntsc-u-sram8k"
#define LF_GENEWHIP_LINEAR_CONFIG "genewhip-va3-ntsc-u-linear"
#define LF_GENEWHIP_SRAM_SLOT "genewhip-sram8k-v1"
#define LF_GENEWHIP_PROFILE "genewhip-ntsc-v1"
#define LF_SRAM_RECORD_HEADER_BYTES ((size_t)184U)
#define LF_SRAM_RECORD_BYTES \
  (LF_SRAM_RECORD_HEADER_BYTES + LF_GENEWHIP_SRAM_BYTES)

typedef struct lf_sram_tap {
  size_t index;
  size_t failures;
} lf_sram_tap;

static void check(lf_sram_tap *tap, int passed, const char *name) {
  ++tap->index;
  if (passed != 0) {
    (void)printf("ok %zu - %s\n", tap->index, name);
  } else {
    (void)printf("not ok %zu - %s\n", tap->index, name);
    ++tap->failures;
  }
}

static int digest_hex(const uint8_t bytes[32], char output[65]) {
  static const char digits[] = "0123456789abcdef";
  if (bytes == NULL || output == NULL) {
    return 0;
  }
  for (size_t index = 0U; index < 32U; ++index) {
    output[index * 2U] = digits[bytes[index] >> 4U];
    output[index * 2U + 1U] = digits[bytes[index] & UINT8_C(0x0f)];
  }
  output[64] = '\0';
  return 1;
}

static int bytes_equal(const uint8_t *bytes, size_t extent, uint8_t expected) {
  if (bytes == NULL) {
    return 0;
  }
  for (size_t index = 0U; index < extent; ++index) {
    if (bytes[index] != expected) {
      return 0;
    }
  }
  return 1;
}

static int payload_matches(const uint8_t bytes[LF_GENEWHIP_SRAM_BYTES],
                           uint16_t word) {
  if (bytes == NULL || bytes[0] != (uint8_t)(word >> 8U) ||
      bytes[1] != (uint8_t)(word & UINT16_C(0x00ff))) {
    return 0;
  }
  for (size_t index = 2U; index < LF_GENEWHIP_SRAM_BYTES; ++index) {
    if (bytes[index] != 0U) {
      return 0;
    }
  }
  return 1;
}

static uint16_t payload_word(const uint8_t bytes[LF_GENEWHIP_SRAM_BYTES]) {
  return (uint16_t)(((uint16_t)bytes[0] << 8U) | (uint16_t)bytes[1]);
}

static int make_rom(uint8_t rom[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES],
                    int wrong_identity) {
  if (lf_build_genewhip_sram_fixture(rom,
                                     LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES) !=
      LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES) {
    return 0;
  }
  if (wrong_identity != 0) {
    /* This byte lies in the generated unused tail and does not alter code. */
    rom[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES - 1U] = UINT8_C(0x5a);
  }
  return 1;
}

static lf_status load_instance(const uint8_t *rom, size_t rom_size,
                               const char *configuration,
                               lf_instance **instance) {
  lf_load_request request = {.struct_size = sizeof(request)};
  lf_load_result result = {.struct_size = sizeof(result)};
  lf_status status = lf_create(LF_GENEWHIP_PROFILE, NULL, instance);
  if (status != LF_OK || instance == NULL || *instance == NULL) {
    return status == LF_OK ? LF_RESOURCE_EXHAUSTED : status;
  }
  request.content_data = rom;
  request.content_size_bytes = rom_size;
  request.configuration_id = configuration;
  status = lf_load(*instance, &request, &result);
  if (status != LF_OK || result.loaded != 1U ||
      result.content_size_bytes != rom_size ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id, configuration) != 0) {
    return status == LF_OK ? LF_UNSUPPORTED : status;
  }
  return LF_OK;
}

static lf_status run_one_field(lf_instance *instance,
                               uint8_t video[LF_GENEWHIP_VIDEO_BYTES],
                               size_t video_capacity,
                               lf_run_result *result) {
  static int16_t audio[LF_GENEWHIP_AUDIO_SCALARS];
  lf_run_request request = {.struct_size = sizeof(request)};
  request.work_units = 2U;
  request.video_data = video;
  request.video_capacity_bytes = video_capacity;
  request.video_stride_bytes = 320U * 3U;
  request.audio_data = audio;
  request.audio_capacity_samples = LF_GENEWHIP_AUDIO_SCALARS;
  return lf_advance(instance, &request, result);
}

static int sram_colors_match(const uint8_t *video, uint16_t old_word,
                             uint16_t new_word) {
  static const uint8_t red_level[8] = {0U, 27U, 49U, 71U,
                                       87U, 103U, 119U, 130U};
  uint32_t old_red = 0U;
  uint32_t new_red = 0U;
  if (video == NULL || old_word > 3U || new_word > 3U) {
    return 0;
  }
  old_red = (uint32_t)red_level[(size_t)old_word * 2U];
  new_red = (uint32_t)red_level[(size_t)new_word * 2U];
  return video[0] == (uint8_t)old_red && video[1] == 0U && video[2] == 0U &&
         video[8U * 3U] == (uint8_t)new_red &&
         video[8U * 3U + 1U] == 0U && video[8U * 3U + 2U] == 0U;
}

static void put_u32le(uint8_t *bytes, uint32_t value) {
  bytes[0] = (uint8_t)(value & UINT32_C(0xff));
  bytes[1] = (uint8_t)((value >> 8U) & UINT32_C(0xff));
  bytes[2] = (uint8_t)((value >> 16U) & UINT32_C(0xff));
  bytes[3] = (uint8_t)((value >> 24U) & UINT32_C(0xff));
}

static uint32_t get_u32le(const uint8_t *bytes) {
  return (uint32_t)bytes[0] | ((uint32_t)bytes[1] << 8U) |
         ((uint32_t)bytes[2] << 16U) | ((uint32_t)bytes[3] << 24U);
}

static int put_record(const char *path, const uint8_t rom_digest[32],
                      const uint8_t payload[LF_GENEWHIP_SRAM_BYTES]) {
  uint8_t header[LF_SRAM_RECORD_HEADER_BYTES] = {0};
  uint8_t payload_digest[32] = {0};
  FILE *file = NULL;
  int ok = 0;
  memcpy(header, "LFSRAM01", 8U);
  put_u32le(header + 8U, 1U);
  memcpy(header + 12U, LF_GENEWHIP_PROFILE, sizeof(LF_GENEWHIP_PROFILE));
  memcpy(header + 44U, LF_GENEWHIP_SRAM_CONFIG,
         sizeof(LF_GENEWHIP_SRAM_CONFIG));
  memcpy(header + 84U, LF_GENEWHIP_SRAM_SLOT,
         sizeof(LF_GENEWHIP_SRAM_SLOT));
  memcpy(header + 116U, rom_digest, 32U);
  put_u32le(header + 148U, (uint32_t)LF_GENEWHIP_SRAM_BYTES);
  if (!lf_sha256_bytes(payload, LF_GENEWHIP_SRAM_BYTES, payload_digest)) {
    return 0;
  }
  memcpy(header + 152U, payload_digest, sizeof(payload_digest));
  file = fopen(path, "wb");
  if (file == NULL) {
    return 0;
  }
  ok = fwrite(header, 1U, sizeof(header), file) == sizeof(header) &&
       fwrite(payload, 1U, LF_GENEWHIP_SRAM_BYTES, file) ==
           LF_GENEWHIP_SRAM_BYTES &&
       fflush(file) == 0;
  if (fclose(file) != 0) {
    ok = 0;
  }
  return ok;
}

static int get_record(const char *path, const uint8_t expected_rom_digest[32],
                      uint8_t payload[LF_GENEWHIP_SRAM_BYTES]) {
  uint8_t header[LF_SRAM_RECORD_HEADER_BYTES] = {0};
  uint8_t payload_digest[32] = {0};
  FILE *file = NULL;
  int ok = 0;
  file = fopen(path, "rb");
  if (file == NULL) {
    return 0;
  }
  ok = fread(header, 1U, sizeof(header), file) == sizeof(header) &&
       fread(payload, 1U, LF_GENEWHIP_SRAM_BYTES, file) ==
           LF_GENEWHIP_SRAM_BYTES &&
       fgetc(file) == EOF && ferror(file) == 0;
  if (fclose(file) != 0) {
    ok = 0;
  }
  if (!ok || memcmp(header, "LFSRAM01", 8U) != 0 ||
      get_u32le(header + 8U) != 1U ||
      memcmp(header + 12U, LF_GENEWHIP_PROFILE,
             sizeof(LF_GENEWHIP_PROFILE)) != 0 ||
      memcmp(header + 44U, LF_GENEWHIP_SRAM_CONFIG,
             sizeof(LF_GENEWHIP_SRAM_CONFIG)) != 0 ||
      memcmp(header + 84U, LF_GENEWHIP_SRAM_SLOT,
             sizeof(LF_GENEWHIP_SRAM_SLOT)) != 0 ||
      get_u32le(header + 148U) != (uint32_t)LF_GENEWHIP_SRAM_BYTES ||
      memcmp(header + 116U, expected_rom_digest, 32U) != 0 ||
      !lf_sha256_bytes(payload, LF_GENEWHIP_SRAM_BYTES, payload_digest) ||
      memcmp(header + 152U, payload_digest, sizeof(payload_digest)) != 0) {
    return 0;
  }
  return 1;
}

static int run_child(const char *role, const char *input_path,
                     const char *output_path, int wrong_rom) {
  uint8_t rom[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32] = {0};
  uint8_t imported[LF_GENEWHIP_SRAM_BYTES] = {0};
  uint8_t actual[LF_GENEWHIP_SRAM_BYTES + 8U];
  uint8_t video[LF_GENEWHIP_VIDEO_BYTES];
  uint8_t payload_digest[32] = {0};
  char rom_hex[65];
  char payload_hex[65];
  lf_instance *instance = NULL;
  lf_media_info media = {.struct_size = sizeof(media)};
  lf_run_result run = {.struct_size = sizeof(run)};
  uint16_t prior_word = 0U;
  uint16_t old_word = 0U;
  uint16_t new_word = 1U;
  uint32_t prior_generation = 0U;
  int result = EXIT_FAILURE;
  if (!make_rom(rom, wrong_rom) ||
      !lf_sha256_bytes(rom, sizeof(rom), rom_digest) ||
      !digest_hex(rom_digest, rom_hex) ||
      load_instance(rom, sizeof(rom), LF_GENEWHIP_SRAM_CONFIG, &instance) !=
          LF_OK) {
    goto done;
  }
  memset(actual, UINT8_C(0xa5), sizeof(actual));
  if (input_path != NULL) {
    if (!get_record(input_path, rom_digest, imported)) {
      goto done;
    }
    prior_word = payload_word(imported);
    if (prior_word > 2U ||
        !payload_matches(imported, prior_word) ||
        lf_copy_media(instance, actual, LF_GENEWHIP_SRAM_BYTES, &media) !=
            LF_OK ||
        !payload_matches(actual, 0U) || media.guest_generation != 0U) {
      goto done;
    }
    prior_generation = (uint32_t)media.guest_generation;
    if (lf_import_media(instance, LF_GENEWHIP_SRAM_SLOT, imported,
                        LF_GENEWHIP_SRAM_BYTES) != LF_OK) {
      goto done;
    }
    media = (lf_media_info){.struct_size = sizeof(media)};
    if (lf_copy_media(instance, actual, LF_GENEWHIP_SRAM_BYTES, &media) !=
            LF_OK ||
        memcmp(actual, imported, LF_GENEWHIP_SRAM_BYTES) != 0 ||
        media.guest_generation != prior_generation) {
      goto done;
    }
  }
  old_word = input_path == NULL ? 0U : prior_word;
  new_word = (uint16_t)(old_word + 1U);
  memset(video, UINT8_C(0xa5), sizeof(video));
  run = (lf_run_result){.struct_size = sizeof(run)};
  {
    const lf_status run_status =
        run_one_field(instance, video, sizeof(video), &run);
    if (run_status != LF_OK ||
      run.actual_units != 2U || run.video_valid != 1U ||
      run.audio_valid != 1U || run.cumulative_units != 2U ||
        !sram_colors_match(video, old_word, new_word)) {
      (void)fprintf(stderr,
                    "SRAM child run status=%u units=%u video=%u audio=%u cumulative=%llu colors=%06x,%06x expected=%04x,%04x\n",
                    run_status, run.actual_units, run.video_valid,
                    run.audio_valid, (unsigned long long)run.cumulative_units,
                    (unsigned)(((uint32_t)video[0] << 16U) |
                               ((uint32_t)video[1] << 8U) | video[2]),
                    (unsigned)(((uint32_t)video[8U * 3U] << 16U) |
                               ((uint32_t)video[8U * 3U + 1U] << 8U) |
                               video[8U * 3U + 2U]),
                    old_word, new_word);
      goto done;
    }
  }
  media = (lf_media_info){.struct_size = sizeof(media)};
  if (lf_copy_media(instance, actual, LF_GENEWHIP_SRAM_BYTES, &media) !=
          LF_OK ||
      !payload_matches(actual, new_word) ||
      media.guest_generation != 1U ||
      !lf_sha256_bytes(actual, LF_GENEWHIP_SRAM_BYTES, payload_digest) ||
      !digest_hex(payload_digest, payload_hex)) {
    goto done;
  }
  if (wrong_rom == 0) {
    if (output_path == NULL || !put_record(output_path, rom_digest, actual)) {
      goto done;
    }
  }
  (void)printf("genewhip_sram_child: role=%s pid=%ld prior=%04x old=%04x new=%04x old_rgb=%02x0000 new_rgb=%02x0000 generation=%llu bytes=%zu rom_sha256=%s payload_sha256=%s result=pass\n",
               role, (long)getpid(), prior_word, old_word, new_word,
               video[0], video[8U * 3U],
               (unsigned long long)media.guest_generation,
               LF_GENEWHIP_SRAM_BYTES, rom_hex, payload_hex);
  result = EXIT_SUCCESS;
done:
  if (instance != NULL) {
    (void)lf_destroy(&instance);
  }
  return result;
}

static int run_wrong_rom_control(const char *record_path) {
  uint8_t rom[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32] = {0};
  uint8_t imported[LF_GENEWHIP_SRAM_BYTES] = {0};
  uint8_t before[LF_GENEWHIP_SRAM_BYTES];
  uint8_t after[LF_GENEWHIP_SRAM_BYTES];
  uint8_t video[LF_GENEWHIP_VIDEO_BYTES];
  char rom_hex[65];
  lf_instance *instance = NULL;
  lf_media_info media = {.struct_size = sizeof(media)};
  lf_run_result run = {.struct_size = sizeof(run)};
  int result = EXIT_FAILURE;
  if (!make_rom(rom, 1) || !lf_sha256_bytes(rom, sizeof(rom), rom_digest) ||
      !digest_hex(rom_digest, rom_hex) ||
      load_instance(rom, sizeof(rom), LF_GENEWHIP_SRAM_CONFIG, &instance) !=
          LF_OK ||
      lf_copy_media(instance, before, sizeof(before), &media) != LF_OK ||
      media.guest_generation != 0U || !payload_matches(before, 0U)) {
    goto done;
  }
  /* Read only the record payload after its fixed identity fails on this ROM. */
  if (!get_record(record_path, rom_digest, imported)) {
    uint8_t source_rom[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES];
    uint8_t source_digest[32] = {0};
    if (!make_rom(source_rom, 0) ||
        !lf_sha256_bytes(source_rom, sizeof(source_rom), source_digest)) {
      goto done;
    }
    /* Confirm the file itself is valid under its original content identity. */
    if (!get_record(record_path, source_digest, imported)) {
      goto done;
    }
  } else {
    goto done;
  }
  if (lf_copy_media(instance, after, sizeof(after), &media) != LF_OK ||
      memcmp(before, after, sizeof(before)) != 0 ||
      media.guest_generation != 0U) {
    goto done;
  }
  memset(video, UINT8_C(0xa5), sizeof(video));
  if (run_one_field(instance, video, sizeof(video), &run) != LF_OK ||
      run.actual_units != 2U || !sram_colors_match(video, 0U, 1U) ||
      lf_copy_media(instance, after, sizeof(after), &media) != LF_OK ||
      !payload_matches(after, 1U) || media.guest_generation != 1U) {
    goto done;
  }
  (void)printf("genewhip_sram_wrong_rom: pid=%ld record=refused-before-import rom_sha256=%s pre_import=zero generation_before=0 post_guest=0001 generation_after=1 result=pass\n",
               (long)getpid(), rom_hex);
  result = EXIT_SUCCESS;
done:
  if (instance != NULL) {
    (void)lf_destroy(&instance);
  }
  return result;
}

static int run_linear_record_control(const char *record_path) {
  uint8_t rom[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES];
  uint8_t rom_digest[32] = {0};
  uint8_t imported[LF_GENEWHIP_SRAM_BYTES] = {0};
  uint8_t bytes[LF_GENEWHIP_SRAM_BYTES + 8U];
  uint8_t before[LF_GENEWHIP_SRAM_BYTES + 8U];
  lf_instance *instance = NULL;
  lf_media_info info = {.struct_size = sizeof(info),
                        .extent_bytes = 123U,
                        .guest_generation = UINT64_C(456)};
  int result = EXIT_FAILURE;
  if (!make_rom(rom, 0) || !lf_sha256_bytes(rom, sizeof(rom), rom_digest) ||
      !get_record(record_path, rom_digest, imported) ||
      load_instance(rom, sizeof(rom), LF_GENEWHIP_LINEAR_CONFIG,
                    &instance) != LF_OK) {
    goto done;
  }
  memset(bytes, UINT8_C(0xa5), sizeof(bytes));
  memcpy(before, bytes, sizeof(bytes));
  if (lf_import_media(instance, LF_GENEWHIP_SRAM_SLOT, imported,
                      LF_GENEWHIP_SRAM_BYTES) != LF_UNSUPPORTED ||
      lf_copy_media(instance, bytes, LF_GENEWHIP_SRAM_BYTES, &info) !=
          LF_UNSUPPORTED ||
      memcmp(bytes, before, sizeof(bytes)) != 0 || info.extent_bytes != 123U ||
      info.guest_generation != UINT64_C(456)) {
    goto done;
  }
  (void)printf("genewhip_sram_linear_record: pid=%ld record=explicit-sram8k selected=linear import=unsupported copy=unsupported outputs=preserved result=pass\n",
               (long)getpid());
  result = EXIT_SUCCESS;
done:
  if (instance != NULL) {
    (void)lf_destroy(&instance);
  }
  return result;
}

static int run_contract(void) {
  lf_sram_tap tap = {0};
  lf_profile linear = {.struct_size = sizeof(linear)};
  lf_profile sram = {.struct_size = sizeof(sram)};
  uint32_t supported = UINT32_MAX;
  uint8_t rom[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES];
  uint8_t malformed_rom[514] = {0};
  uint8_t media_bytes[LF_GENEWHIP_SRAM_BYTES + 8U];
  uint8_t media_before[LF_GENEWHIP_SRAM_BYTES + 8U];
  uint8_t imported[LF_GENEWHIP_SRAM_BYTES] = {0};
  uint8_t video[LF_GENEWHIP_VIDEO_BYTES];
  lf_instance *instance = NULL;
  lf_load_request load = {.struct_size = sizeof(load)};
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  lf_media_info info = {.struct_size = sizeof(info)};
  lf_run_request zero = {.struct_size = sizeof(zero)};
  lf_run_result zero_result = {.struct_size = sizeof(zero_result)};
  lf_run_result run = {.struct_size = sizeof(run)};
  int ok = 0;
  (void)puts("TAP version 13");

  check(&tap, make_rom(rom, 0), "generated SRAM fixture builds");
  check(&tap, lf_get_profile(LF_GENEWHIP_PROFILE, NULL, &linear) == LF_OK &&
                  linear.media_extent_bytes == 0U &&
                  strcmp(linear.effective_configuration_id,
                         LF_GENEWHIP_LINEAR_CONFIG) == 0,
        "default configuration retains linear profile metadata");
  check(&tap, lf_get_profile(LF_GENEWHIP_PROFILE, LF_GENEWHIP_SRAM_CONFIG,
                             &sram) == LF_OK &&
                  sram.media_extent_bytes == LF_GENEWHIP_SRAM_BYTES &&
                  strcmp(sram.effective_configuration_id,
                         LF_GENEWHIP_SRAM_CONFIG) == 0,
        "explicit configuration reports exact SRAM metadata");
  supported = UINT32_MAX;
  check(&tap, lf_get_capability(LF_GENEWHIP_PROFILE, NULL,
                                LF_CAP_IN_MEMORY_MEDIA_COPY, &supported) ==
                      LF_UNSUPPORTED &&
                  supported == 0U,
        "linear configuration keeps media capability disabled");
  supported = 0U;
  check(&tap, lf_get_capability(LF_GENEWHIP_PROFILE, LF_GENEWHIP_SRAM_CONFIG,
                                LF_CAP_IN_MEMORY_MEDIA_COPY, &supported) ==
                      LF_OK &&
                  supported == 1U,
        "explicit SRAM configuration advertises media copy");
  check(&tap, lf_get_profile(LF_GENEWHIP_PROFILE, "unknown", &sram) ==
                      LF_UNSUPPORTED,
        "unknown configuration is rejected");

  check(&tap, lf_create(LF_GENEWHIP_PROFILE, NULL, &instance) == LF_OK &&
                  instance != NULL,
        "public Genewhip instance creates");
  memset(media_bytes, UINT8_C(0xa5), sizeof(media_bytes));
  memset(&info, 0x5a, sizeof(info));
  info.struct_size = sizeof(info);
  memcpy(media_before, media_bytes, sizeof(media_bytes));
  info.extent_bytes = 123U;
  check(&tap, lf_copy_media(instance, media_bytes, LF_GENEWHIP_SRAM_BYTES,
                            &info) == LF_UNSUPPORTED &&
                  memcmp(media_bytes, media_before, sizeof(media_bytes)) == 0 &&
                  info.extent_bytes == 123U,
        "unloaded media copy refuses without changing outputs");
  check(&tap, lf_import_media(instance, LF_GENEWHIP_SRAM_SLOT, imported,
                              sizeof(imported)) == LF_UNSUPPORTED,
        "unloaded well-formed import follows unsupported behavior");

  load.content_data = rom;
  load.content_size_bytes = sizeof(rom);
  load.configuration_id = LF_GENEWHIP_SRAM_CONFIG;
  check(&tap, lf_load(instance, &load, &loaded) == LF_OK && loaded.loaded == 1U &&
                  loaded.content_size_bytes == sizeof(rom) &&
                  strcmp(loaded.effective_configuration_id,
                         LF_GENEWHIP_SRAM_CONFIG) == 0,
        "explicit SRAM load selects the save profile");
  memset(media_bytes, UINT8_C(0xa5), sizeof(media_bytes));
  info = (lf_media_info){.struct_size = sizeof(info)};
  check(&tap, lf_copy_media(instance, media_bytes, LF_GENEWHIP_SRAM_BYTES,
                            &info) == LF_OK &&
                  info.identity != NULL &&
                  strcmp(info.identity, LF_GENEWHIP_SRAM_SLOT) == 0 &&
                  info.extent_bytes == LF_GENEWHIP_SRAM_BYTES &&
                  info.guest_generation == 0U && payload_matches(media_bytes, 0U) &&
                  media_bytes[LF_GENEWHIP_SRAM_BYTES] == UINT8_C(0xa5),
        "copy returns exactly the zeroed 8 KiB slot and preserves tail canary");

  memset(media_bytes, UINT8_C(0xa5), sizeof(media_bytes));
  memcpy(media_before, media_bytes, sizeof(media_bytes));
  info = (lf_media_info){.struct_size = sizeof(info),
                         .extent_bytes = 123U,
                         .guest_generation = UINT64_C(456)};
  check(&tap, lf_copy_media(instance, media_bytes,
                            LF_GENEWHIP_SRAM_BYTES - 1U, &info) ==
                      LF_BUFFER_TOO_SMALL &&
                  memcmp(media_bytes, media_before, sizeof(media_bytes)) == 0 &&
                  info.extent_bytes == 123U &&
                  info.guest_generation == UINT64_C(456),
        "short copy refuses without touching bytes or metadata");

  memset(imported, 0, sizeof(imported));
  imported[1] = UINT8_C(0x01);
  for (size_t index = 2U; index < sizeof(imported); ++index) {
    imported[index] = (uint8_t)(index & (size_t)0xffU);
  }
  memset(media_bytes, UINT8_C(0xa5), sizeof(media_bytes));
  memcpy(media_before, media_bytes, sizeof(media_bytes));
  check(&tap, lf_import_media(instance, "wrong-slot", imported,
                              sizeof(imported)) == LF_UNSUPPORTED &&
                  memcmp(media_bytes, media_before, sizeof(media_bytes)) == 0,
        "wrong media slot is refused");
  check(&tap, lf_import_media(instance, LF_GENEWHIP_SRAM_SLOT, imported,
                              sizeof(imported) - 1U) == LF_INVALID_ARGUMENT,
        "short import extent is refused");
  check(&tap, lf_import_media(instance, LF_GENEWHIP_SRAM_SLOT, imported,
                              sizeof(imported) + 1U) == LF_INVALID_ARGUMENT,
        "long import extent is refused");

  zero.work_units = 0U;
  check(&tap, lf_advance(instance, &zero, &zero_result) == LF_OK &&
                  zero_result.actual_units == 0U &&
                  zero_result.cumulative_units == 0U &&
                  zero_result.video_valid == 0U &&
                  zero_result.audio_valid == 0U,
        "zero-work preflight does not start guest execution");
  check(&tap, lf_import_media(instance, LF_GENEWHIP_SRAM_SLOT, imported,
                              sizeof(imported)) == LF_OK,
        "exact import remains open through zero-work preflight");
  info = (lf_media_info){.struct_size = sizeof(info)};
  check(&tap, lf_copy_media(instance, media_bytes, LF_GENEWHIP_SRAM_BYTES,
                            &info) == LF_OK &&
                  memcmp(media_bytes, imported, sizeof(imported)) == 0 &&
                  info.guest_generation == 0U,
        "accepted import copies full bytes without generation advance");

  {
    lf_load_request rejected = {.struct_size = sizeof(rejected),
                                .content_data = malformed_rom,
                                .content_size_bytes = sizeof(malformed_rom),
                                .configuration_id = LF_GENEWHIP_SRAM_CONFIG};
    lf_load_result rejected_result = {.struct_size = sizeof(rejected_result)};
    const int invalid_rom_rejected =
        lf_load(instance, &rejected, &rejected_result) == LF_INVALID_ARGUMENT &&
        rejected_result.loaded == 0U;
    rejected.struct_size = offsetof(lf_load_request, configuration_id);
    /* The excluded field must never be read for this request size. */
    rejected.configuration_id = (const char *)(uintptr_t)1U;
    check(&tap, invalid_rom_rejected &&
                    lf_load(instance, &rejected, &rejected_result) ==
                        LF_INVALID_ARGUMENT &&
                    rejected_result.loaded == 0U,
          "invalid ROM and truncated request both report no load");
  }
  load.configuration_id = "unknown-configuration";
  loaded = (lf_load_result){.struct_size = sizeof(loaded)};
  check(&tap, lf_load(instance, &load, &loaded) == LF_UNSUPPORTED &&
                  loaded.loaded == 0U,
        "unknown load configuration is rejected");
  info = (lf_media_info){.struct_size = sizeof(info)};
  check(&tap, lf_copy_media(instance, media_bytes, LF_GENEWHIP_SRAM_BYTES,
                            &info) == LF_OK &&
                  memcmp(media_bytes, imported, sizeof(imported)) == 0 &&
                  info.guest_generation == 0U,
        "failed replacement attempts preserve active media and generation");

  memset(video, UINT8_C(0xa5), sizeof(video));
  run = (lf_run_result){.struct_size = sizeof(run)};
  check(&tap, run_one_field(instance, video, LF_GENEWHIP_VIDEO_BYTES - 1U,
                            &run) == LF_BUFFER_TOO_SMALL,
        "output preflight refusal happens before guest execution");
  check(&tap, bytes_equal(video, sizeof(video), UINT8_C(0xa5)),
        "output preflight refusal preserves caller video bytes");
  check(&tap, lf_import_media(instance, LF_GENEWHIP_SRAM_SLOT, imported,
                              sizeof(imported)) == LF_OK,
        "output preflight refusal retains import eligibility");

  memset(video, UINT8_C(0xa5), sizeof(video));
  run = (lf_run_result){.struct_size = sizeof(run)};
  check(&tap, run_one_field(instance, video, sizeof(video), &run) == LF_OK &&
                  run.actual_units == 2U && run.video_valid == 1U &&
                  run.audio_valid == 1U &&
                  sram_colors_match(video, 1U, 2U),
        "guest advances imported word and renders distinct old/new colors");
  info = (lf_media_info){.struct_size = sizeof(info)};
  check(&tap, lf_copy_media(instance, media_bytes, LF_GENEWHIP_SRAM_BYTES,
                            &info) == LF_OK &&
                  payload_word(media_bytes) == 2U &&
                  memcmp(media_bytes + 2U, imported + 2U,
                         LF_GENEWHIP_SRAM_BYTES - 2U) == 0 &&
                  info.guest_generation == 1U,
        "changed guest field advances generation once and preserves tail");
  memcpy(media_before, media_bytes, LF_GENEWHIP_SRAM_BYTES);
  check(&tap, lf_import_media(instance, LF_GENEWHIP_SRAM_SLOT, imported,
                              sizeof(imported)) == LF_INVALID_ARGUMENT,
        "late import is refused after positive execution");
  info = (lf_media_info){.struct_size = sizeof(info)};
  check(&tap, lf_copy_media(instance, media_bytes, LF_GENEWHIP_SRAM_BYTES,
                            &info) == LF_OK &&
                  memcmp(media_bytes, media_before,
                         LF_GENEWHIP_SRAM_BYTES) == 0 &&
                  info.guest_generation == 1U,
        "late import refusal preserves accepted media and generation");
  run = (lf_run_result){.struct_size = sizeof(run)};
  memset(video, UINT8_C(0xa5), sizeof(video));
  check(&tap, run_one_field(instance, video, sizeof(video), &run) == LF_OK &&
                  run.actual_units == 2U,
        "unchanged follow-up field completes");
  info = (lf_media_info){.struct_size = sizeof(info)};
  check(&tap, lf_copy_media(instance, media_bytes, LF_GENEWHIP_SRAM_BYTES,
                            &info) == LF_OK &&
                  payload_word(media_bytes) == 2U &&
                  info.guest_generation == 1U,
        "unchanged field leaves generation stable");

  load.configuration_id = LF_GENEWHIP_LINEAR_CONFIG;
  loaded = (lf_load_result){.struct_size = sizeof(loaded)};
  check(&tap, lf_load(instance, &load, &loaded) == LF_OK &&
                  strcmp(loaded.effective_configuration_id,
                         LF_GENEWHIP_LINEAR_CONFIG) == 0,
        "explicit linear reload remains available");
  load.configuration_id = NULL;
  loaded = (lf_load_result){.struct_size = sizeof(loaded)};
  check(&tap, lf_load(instance, &load, &loaded) == LF_OK &&
                  strcmp(loaded.effective_configuration_id,
                         LF_GENEWHIP_LINEAR_CONFIG) == 0,
        "NULL load selection retains the linear default");
  info = (lf_media_info){.struct_size = sizeof(info),
                         .extent_bytes = 123U};
  memset(media_bytes, UINT8_C(0xa5), sizeof(media_bytes));
  memcpy(media_before, media_bytes, sizeof(media_bytes));
  check(&tap, lf_copy_media(instance, media_bytes, sizeof(media_bytes),
                            &info) == LF_UNSUPPORTED &&
                  memcmp(media_bytes, media_before, sizeof(media_bytes)) == 0 &&
                  info.extent_bytes == 123U,
        "linear session refuses media copy without changing outputs");
  check(&tap, lf_import_media(instance, LF_GENEWHIP_SRAM_SLOT, imported,
                              sizeof(imported)) == LF_UNSUPPORTED,
        "linear session refuses SRAM import");
  ok = tap.failures == 0U;
  (void)printf("1..%zu\n", tap.index);
  if (instance != NULL) {
    (void)lf_destroy(&instance);
  }
  if (ok != 0) {
    (void)puts("# genewhip_sram_contract: config=explicit extent=8192 slot=genewhip-sram8k-v1 import=pre-advance generation=0,1,stable refusals=preserved result=pass");
  }
  return ok != 0 ? EXIT_SUCCESS : EXIT_FAILURE;
}

int main(int argc, char **argv) {
  if (argc == 2 && strcmp(argv[1], "--contract") == 0) {
    return run_contract();
  }
  if (argc == 5 && strcmp(argv[1], "--child") == 0) {
    const char *input = strcmp(argv[3], "-") == 0 ? NULL : argv[3];
    return run_child(argv[2], input, argv[4], 0);
  }
  if (argc == 3 && strcmp(argv[1], "--wrong-rom") == 0) {
    return run_wrong_rom_control(argv[2]);
  }
  if (argc == 3 && strcmp(argv[1], "--linear-record") == 0) {
    return run_linear_record_control(argv[2]);
  }
  (void)fprintf(stderr, "usage: %s --contract | --child ROLE INPUT|- OUTPUT | --wrong-rom RECORD\n",
                argv[0]);
  return EXIT_FAILURE;
}
