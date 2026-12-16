#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <time.h>
#include <unistd.h>

#include <libfuturo/libfuturo.h>

#include "cogmaster_sms_fixture.h"
#include "sha256.h"

#define COGMASTER_BATTERY_BYTES ((size_t)32768U)
#define COGMASTER_BATTERY_VIDEO_BYTES ((size_t)256U * 192U * 3U)
#define COGMASTER_BATTERY_AUDIO_SAMPLES ((size_t)802U)
#define COGMASTER_BATTERY_ID "cogmaster-sms-sega-sram-v1"
#define COGMASTER_BATTERY_PROFILE "cogmaster-sms-ntsc-v1"
#define COGMASTER_BATTERY_CONFIGURATION "sms2-export-ntsc-fm-off"
#define COGMASTER_GG_PROFILE "cogmaster-gg-ntsc-v1"
#define COGMASTER_GG_CONFIGURATION "gg-export-ntsc-native-fm-off"
#define COGMASTER_BATTERY_FIXTURE_SHA256 \
  "bebe7dd486c9e0f4c903d0f2b83ddba312b5bf8c1ef1d199d372e50f4845c7fb"

static uint64_t monotonic_nanoseconds(void) {
  struct timespec now = {0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000000000) +
         (uint64_t)now.tv_nsec;
}

static int read_exact_file(const char *path, uint8_t *destination,
                           size_t expected_bytes) {
  FILE *file = NULL;
  size_t read_bytes = 0U;
  int extra = EOF;
  int close_status = 0;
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
  close_status = fclose(file);
  return read_bytes == expected_bytes && extra == EOF && close_status == 0;
}

static int verify_fixture(const char *path, uint8_t *rom) {
  uint8_t digest[32];
  static const char hex[] = "0123456789abcdef";
  char actual[65];
  if (!read_exact_file(path, rom, LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES) ||
      !lf_sha256_bytes(rom, LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES, digest)) {
    return 0;
  }
  for (size_t index = 0U; index < sizeof(digest); ++index) {
    actual[index * 2U] = hex[digest[index] >> 4U];
    actual[index * 2U + 1U] = hex[digest[index] & UINT8_C(0x0F)];
  }
  actual[64] = '\0';
  return strcmp(actual, COGMASTER_BATTERY_FIXTURE_SHA256) == 0;
}

static void make_payload(uint8_t *bytes, uint8_t counter) {
  if (bytes == NULL) {
    return;
  }
  memset(bytes, UINT8_C(0xFF), COGMASTER_BATTERY_BYTES);
  bytes[0] = UINT8_C(0xA5);
  bytes[1] = UINT8_C(0x5A);
  bytes[2] = counter;
}

static int payload_matches(const uint8_t *bytes, size_t length,
                           uint8_t counter) {
  if (bytes == NULL || length != COGMASTER_BATTERY_BYTES ||
      bytes[0] != UINT8_C(0xA5) || bytes[1] != UINT8_C(0x5A) ||
      bytes[2] != counter) {
    return 0;
  }
  for (size_t index = 3U; index < length; ++index) {
    if (bytes[index] != UINT8_C(0xFF)) {
      return 0;
    }
  }
  return 1;
}

static int payload_is_erased(const uint8_t *bytes, size_t length) {
  if (bytes == NULL || length != COGMASTER_BATTERY_BYTES) {
    return 0;
  }
  for (size_t index = 0U; index < length; ++index) {
    if (bytes[index] != UINT8_C(0xFF)) {
      return 0;
    }
  }
  return 1;
}

static int buffer_is_value(const uint8_t *bytes, size_t length,
                           uint8_t expected) {
  if (bytes == NULL) {
    return 0;
  }
  for (size_t index = 0U; index < length; ++index) {
    if (bytes[index] != expected) {
      return 0;
    }
  }
  return 1;
}

static int media_info_matches(const lf_media_info *info,
                              uint64_t generation) {
  return info != NULL && info->struct_size == sizeof(*info) &&
         info->identity != NULL &&
         strcmp(info->identity, COGMASTER_BATTERY_ID) == 0 &&
         info->extent_bytes == COGMASTER_BATTERY_BYTES &&
         info->guest_generation == generation;
}

static int media_info_is_sentinel(const lf_media_info *info,
                                 const char *identity) {
  return info != NULL && info->struct_size == sizeof(*info) &&
         info->identity == identity && info->extent_bytes == 19U &&
         info->guest_generation == UINT64_C(23);
}

static void set_media_info_sentinel(lf_media_info *info) {
  info->struct_size = sizeof(*info);
  info->identity = "unchanged-media-info";
  info->extent_bytes = 19U;
  info->guest_generation = UINT64_C(23);
}

static int create_loaded_instance(const char *fixture_path,
                                  uint8_t *rom, lf_instance **instance) {
  lf_load_request load = {0};
  lf_load_result result = {0};
  if (instance == NULL || rom == NULL ||
      !verify_fixture(fixture_path, rom) ||
      lf_create(COGMASTER_BATTERY_PROFILE, NULL, instance) != LF_OK ||
      *instance == NULL) {
    return 0;
  }
  load.struct_size = sizeof(load);
  load.content_data = rom;
  load.content_size_bytes = LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES;
  load.configuration_id = COGMASTER_BATTERY_CONFIGURATION;
  result.struct_size = sizeof(result);
  if (lf_load(*instance, &load, &result) != LF_OK || result.loaded != 1U ||
      result.content_size_bytes != LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES ||
      result.effective_configuration_id == NULL ||
      strcmp(result.effective_configuration_id,
             COGMASTER_BATTERY_CONFIGURATION) != 0) {
    (void)lf_destroy(instance);
    return 0;
  }
  return 1;
}

static int advance_one_frame(lf_instance *instance) {
  uint8_t video[COGMASTER_BATTERY_VIDEO_BYTES];
  int16_t audio[COGMASTER_BATTERY_AUDIO_SAMPLES];
  lf_run_request request = {0};
  lf_run_result result = {0};
  if (instance == NULL) {
    return 0;
  }
  memset(video, UINT8_C(0xA5), sizeof(video));
  memset(audio, 0, sizeof(audio));
  request.struct_size = sizeof(request);
  request.work_units = 1U;
  request.video_data = video;
  request.video_capacity_bytes = sizeof(video);
  request.video_stride_bytes = (size_t)256U * 3U;
  request.audio_data = audio;
  request.audio_capacity_samples = sizeof(audio) / sizeof(audio[0]);
  result.struct_size = sizeof(result);
  return lf_advance(instance, &request, &result) == LF_OK &&
         result.actual_units == 1U && result.video_valid == 1U &&
         result.audio_valid == 1U && result.audio_produced_samples >= 801U &&
         result.audio_produced_samples <= 802U;
}

static int start_fresh(const char *fixture_path, uint8_t *rom,
                       lf_instance **instance, uint8_t *initial,
                       lf_media_info *info) {
  return create_loaded_instance(fixture_path, rom, instance) &&
         lf_copy_media(*instance, initial, COGMASTER_BATTERY_BYTES, info) ==
             LF_OK &&
         media_info_matches(info, 0U) &&
         payload_is_erased(initial, COGMASTER_BATTERY_BYTES);
}

static int run_contract(const char *fixture_path) {
  uint8_t rom[LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES];
  uint8_t unknown_rom[LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES];
  uint8_t source[COGMASTER_BATTERY_BYTES];
  uint8_t before[COGMASTER_BATTERY_BYTES];
  uint8_t after[COGMASTER_BATTERY_BYTES];
  uint8_t guarded[COGMASTER_BATTERY_BYTES + 2U];
  uint8_t unknown_guard[COGMASTER_BATTERY_BYTES + 2U];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_instance *unloaded = NULL;
  lf_instance *unknown = NULL;
  lf_load_request load = {0};
  lf_load_result loaded = {0};
  lf_media_info info = {.struct_size = sizeof(info)};
  lf_media_info before_info = {.struct_size = sizeof(before_info)};
  lf_media_info sentinel = {.struct_size = sizeof(sentinel)};
  lf_media_info after_info = {.struct_size = sizeof(after_info)};
  const char *sentinel_identity = "unchanged-media-info";
  uint32_t supported = 0U;
  uint32_t gg_supported = 0U;
  uint32_t unknown_size = 0U;
  int okay = 0;

  if (!verify_fixture(fixture_path, rom) ||
      lf_get_profile(COGMASTER_BATTERY_PROFILE,
                     COGMASTER_BATTERY_CONFIGURATION, &profile) != LF_OK ||
      profile.media_extent_bytes != 0U ||
      lf_get_capability(COGMASTER_BATTERY_PROFILE,
                        COGMASTER_BATTERY_CONFIGURATION,
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &supported) != LF_OK ||
      supported != 1U ||
      lf_get_capability(COGMASTER_GG_PROFILE, COGMASTER_GG_CONFIGURATION,
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &gg_supported) != LF_OK ||
      gg_supported != 1U) {
    return 0;
  }
  if (lf_create(COGMASTER_BATTERY_PROFILE, NULL, &unloaded) != LF_OK ||
      unloaded == NULL) {
    return 0;
  }
  make_payload(source, UINT8_C(1));
  memset(guarded, UINT8_C(0xC7), sizeof(guarded));
  set_media_info_sentinel(&sentinel);
  if (lf_copy_media(unloaded, guarded + 1U, COGMASTER_BATTERY_BYTES,
                    &sentinel) != LF_INVALID_ARGUMENT ||
      !media_info_is_sentinel(&sentinel, sentinel_identity) ||
      !buffer_is_value(guarded, sizeof(guarded), UINT8_C(0xC7)) ||
      lf_import_media(unloaded, COGMASTER_BATTERY_ID, source,
                      COGMASTER_BATTERY_BYTES) != LF_INVALID_ARGUMENT) {
    goto cleanup;
  }
  if (!create_loaded_instance(fixture_path, rom, &instance)) {
    goto cleanup;
  }
  memset(guarded, UINT8_C(0xC7), sizeof(guarded));
  info.struct_size = sizeof(info);
  if (lf_copy_media(instance, guarded + 1U, COGMASTER_BATTERY_BYTES, &info) !=
          LF_OK ||
      !payload_is_erased(guarded + 1U, COGMASTER_BATTERY_BYTES) ||
      guarded[0] != UINT8_C(0xC7) ||
      guarded[COGMASTER_BATTERY_BYTES + 1U] != UINT8_C(0xC7) ||
      !media_info_matches(&info, 0U)) {
    goto cleanup;
  }
  memcpy(before, guarded + 1U, sizeof(before));
  before_info = info;

  memset(guarded, UINT8_C(0xC7), sizeof(guarded));
  set_media_info_sentinel(&sentinel);
  if (lf_copy_media(instance, guarded + 1U, COGMASTER_BATTERY_BYTES - 1U,
                    &sentinel) != LF_BUFFER_TOO_SMALL ||
      !media_info_is_sentinel(&sentinel, sentinel_identity) ||
      !buffer_is_value(guarded, sizeof(guarded), UINT8_C(0xC7))) {
    goto cleanup;
  }

  make_payload(source, UINT8_C(1));
  if (lf_import_media(instance, "wrong-media-identity", source,
                      COGMASTER_BATTERY_BYTES) != LF_UNSUPPORTED ||
      lf_import_media(instance, COGMASTER_BATTERY_ID, source,
                      COGMASTER_BATTERY_BYTES - 1U) != LF_INVALID_ARGUMENT ||
      lf_copy_media(instance, after, sizeof(after), &after_info) != LF_OK ||
      memcmp(after, before, sizeof(after)) != 0 ||
      after_info.identity != before_info.identity ||
      after_info.extent_bytes != before_info.extent_bytes ||
      after_info.guest_generation != before_info.guest_generation ||
      lf_import_media(instance, COGMASTER_BATTERY_ID, source,
                      COGMASTER_BATTERY_BYTES) != LF_OK ||
      lf_copy_media(instance, after, sizeof(after), &after_info) != LF_OK ||
      memcmp(after, source, sizeof(after)) != 0 ||
      after_info.guest_generation != before_info.guest_generation) {
    goto cleanup;
  }
  if (!advance_one_frame(instance) ||
      lf_copy_media(instance, after, sizeof(after), &after_info) != LF_OK ||
      !payload_matches(after, sizeof(after), UINT8_C(2)) ||
      after_info.guest_generation == before_info.guest_generation) {
    goto cleanup;
  }
  memcpy(before, after, sizeof(before));
  before_info = after_info;
  if (lf_import_media(instance, COGMASTER_BATTERY_ID, source,
                      COGMASTER_BATTERY_BYTES) != LF_INVALID_ARGUMENT ||
      lf_copy_media(instance, after, sizeof(after), &after_info) != LF_OK ||
      memcmp(after, before, sizeof(after)) != 0 ||
      after_info.guest_generation != before_info.guest_generation) {
    goto cleanup;
  }

  unknown_size = (uint32_t)lf_build_cogmaster_sms_unknown_mapper_fixture(
      unknown_rom, sizeof(unknown_rom));
  load.struct_size = sizeof(load);
  load.content_data = unknown_rom;
  load.content_size_bytes = unknown_size;
  load.configuration_id = COGMASTER_BATTERY_CONFIGURATION;
  loaded.struct_size = sizeof(loaded);
  if (unknown_size != sizeof(unknown_rom) ||
      lf_create(COGMASTER_BATTERY_PROFILE, NULL, &unknown) != LF_OK ||
      unknown == NULL || lf_load(unknown, &load, &loaded) != LF_OK ||
      loaded.loaded != 1U) {
    goto cleanup;
  }
  memset(unknown_guard, UINT8_C(0xC7), sizeof(unknown_guard));
  set_media_info_sentinel(&sentinel);
  if (lf_copy_media(unknown, unknown_guard + 1U, COGMASTER_BATTERY_BYTES,
                    &sentinel) != LF_UNSUPPORTED ||
      !media_info_is_sentinel(&sentinel, sentinel_identity) ||
      !buffer_is_value(unknown_guard, sizeof(unknown_guard),
                       UINT8_C(0xC7)) ||
      lf_import_media(unknown, COGMASTER_BATTERY_ID, source,
                      COGMASTER_BATTERY_BYTES) != LF_UNSUPPORTED ||
      !advance_one_frame(unknown)) {
    goto cleanup;
  }
  (void)puts("cogmaster_battery_contract: classified-copy-import=pass "
             "unknown-media-refusal=pass guard-and-continuation=pass");
  okay = 1;

cleanup:
  (void)lf_destroy(&unknown);
  (void)lf_destroy(&instance);
  (void)lf_destroy(&unloaded);
  return okay;
}

static int hash_payload(const uint8_t *payload, char hex[65]) {
  static const char digits[] = "0123456789abcdef";
  uint8_t digest[32];
  if (payload == NULL || hex == NULL ||
      !lf_sha256_bytes(payload, COGMASTER_BATTERY_BYTES, digest)) {
    return 0;
  }
  for (size_t index = 0U; index < sizeof(digest); ++index) {
    hex[index * 2U] = digits[digest[index] >> 4U];
    hex[index * 2U + 1U] = digits[digest[index] & UINT8_C(0x0F)];
  }
  hex[64] = '\0';
  return 1;
}

static int write_all(int descriptor, const uint8_t *bytes, size_t length,
                     size_t *written_bytes) {
  size_t done = 0U;
  if (descriptor < 0 || bytes == NULL || written_bytes == NULL) {
    return 0;
  }
  while (done < length) {
    const ssize_t written = write(descriptor, bytes + done, length - done);
    if (written < 0 && errno == EINTR) {
      continue;
    }
    if (written <= 0) {
      *written_bytes = done;
      return 0;
    }
    done += (size_t)written;
  }
  *written_bytes = done;
  return 1;
}

static int parent_directory(const char *path, char directory[PATH_MAX]) {
  const char *slash = NULL;
  size_t length = 0U;
  if (path == NULL || directory == NULL) {
    return 0;
  }
  slash = strrchr(path, '/');
  if (slash == NULL) {
    memcpy(directory, ".", 2U);
    return 1;
  }
  length = (size_t)(slash - path);
  if (length == 0U) {
    length = 1U;
  }
  if (length >= PATH_MAX) {
    return 0;
  }
  memcpy(directory, path, length);
  directory[length] = '\0';
  return 1;
}

static int replace_save(const char *path, const uint8_t *payload,
                        size_t length, int inject_partial_failure,
                        size_t *partial_bytes) {
  char stage[PATH_MAX];
  char directory[PATH_MAX];
  size_t written = 0U;
  int descriptor = -1;
  int directory_descriptor = -1;
  int close_status = 0;
  int okay = 0;
  if (path == NULL || payload == NULL || length != COGMASTER_BATTERY_BYTES ||
      partial_bytes == NULL || !parent_directory(path, directory)) {
    return 0;
  }
  if (snprintf(stage, sizeof(stage), "%s.tmp.%ld", path,
               (long)getpid()) >= (int)sizeof(stage)) {
    return 0;
  }
  descriptor = open(stage, O_WRONLY | O_CREAT | O_EXCL, S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return 0;
  }
  if (inject_partial_failure != 0) {
    const size_t fault_after = 97U;
    if (!write_all(descriptor, payload, fault_after, &written) ||
        written != fault_after) {
      goto cleanup;
    }
    *partial_bytes = written;
    errno = EIO;
    goto cleanup;
  }
  if (!write_all(descriptor, payload, length, &written) || written != length ||
      fsync(descriptor) != 0) {
    goto cleanup;
  }
  close_status = close(descriptor);
  descriptor = -1;
  if (close_status != 0 || rename(stage, path) != 0) {
    goto cleanup;
  }
  directory_descriptor = open(directory, O_RDONLY);
  if (directory_descriptor >= 0) {
    if (fsync(directory_descriptor) != 0 && errno != EINVAL &&
        errno != ENOTSUP && errno != EROFS) {
      goto cleanup;
    }
    close_status = close(directory_descriptor);
    directory_descriptor = -1;
    if (close_status != 0) {
      goto cleanup;
    }
  } else {
    goto cleanup;
  }
  *partial_bytes = length;
  okay = 1;

cleanup:
  if (descriptor >= 0) {
    const int saved_errno = errno;
    (void)close(descriptor);
    errno = saved_errno;
  }
  if (directory_descriptor >= 0) {
    (void)close(directory_descriptor);
  }
  if (okay == 0) {
    (void)unlink(stage);
  }
  return okay;
}

static int file_absent(const char *path) {
  struct stat info = {0};
  return path != NULL && lstat(path, &info) != 0 && errno == ENOENT;
}

static int run_process_mode(const char *mode, const char *fixture_path,
                            const char *save_path) {
  const uint64_t started_ns = monotonic_nanoseconds();
  uint8_t rom[LF_COGMASTER_SMS_UNKNOWN_MAPPER_BYTES];
  uint8_t initial[COGMASTER_BATTERY_BYTES];
  uint8_t committed[COGMASTER_BATTERY_BYTES];
  uint8_t candidate[COGMASTER_BATTERY_BYTES];
  uint8_t observed[COGMASTER_BATTERY_BYTES];
  char digest[65];
  char stage[PATH_MAX];
  lf_instance *instance = NULL;
  lf_media_info info = {.struct_size = sizeof(info)};
  lf_media_info before_info = {.struct_size = sizeof(before_info)};
  size_t partial_bytes = 0U;
  int status = 0;

  if (!verify_fixture(fixture_path, rom)) {
    return 0;
  }
  if (save_path == NULL) {
    if (strcmp(mode, "no-import") != 0 ||
        !start_fresh(fixture_path, rom, &instance, initial, &info) ||
        !advance_one_frame(instance) ||
        lf_copy_media(instance, observed, sizeof(observed), &info) != LF_OK ||
        !payload_matches(observed, sizeof(observed), UINT8_C(1)) ||
        !hash_payload(observed, digest)) {
      goto cleanup;
    }
    status = 1;
    goto report;
  }

  if (strcmp(mode, "producer") == 0) {
    if (!start_fresh(fixture_path, rom, &instance, initial, &info) ||
        !advance_one_frame(instance) ||
        lf_copy_media(instance, candidate, sizeof(candidate), &info) != LF_OK ||
        !payload_matches(candidate, sizeof(candidate), UINT8_C(1)) ||
        !hash_payload(candidate, digest) ||
        !replace_save(save_path, candidate, sizeof(candidate), 0,
                      &partial_bytes) ||
        !read_exact_file(save_path, observed, sizeof(observed)) ||
        memcmp(observed, candidate, sizeof(observed)) != 0) {
      goto cleanup;
    }
    status = 1;
    goto report;
  }

  if (!read_exact_file(save_path, committed, sizeof(committed)) ||
      !payload_matches(committed, sizeof(committed), UINT8_C(1)) ||
      !hash_payload(committed, digest) ||
      !create_loaded_instance(fixture_path, rom, &instance)) {
    goto cleanup;
  }
  info.struct_size = sizeof(info);
  if (lf_import_media(instance, COGMASTER_BATTERY_ID, committed,
                      sizeof(committed)) != LF_OK ||
      lf_copy_media(instance, initial, sizeof(initial), &before_info) !=
          LF_OK ||
      memcmp(initial, committed, sizeof(initial)) != 0 ||
      before_info.guest_generation != 0U) {
    goto cleanup;
  }
  if (strcmp(mode, "failed-writer") == 0) {
    if (snprintf(stage, sizeof(stage), "%s.tmp.%ld", save_path,
                 (long)getpid()) >= (int)sizeof(stage)) {
      goto cleanup;
    }
    if (!advance_one_frame(instance) ||
        lf_copy_media(instance, candidate, sizeof(candidate), &info) != LF_OK ||
        !payload_matches(candidate, sizeof(candidate), UINT8_C(2)) ||
        !hash_payload(candidate, digest) ||
        replace_save(save_path, candidate, sizeof(candidate), 1,
                     &partial_bytes) != 0 ||
        partial_bytes != 97U || !file_absent(stage) ||
        !read_exact_file(save_path, observed, sizeof(observed)) ||
        memcmp(observed, committed, sizeof(observed)) != 0) {
      goto cleanup;
    }
    status = 1;
    goto report;
  }
  if ((strcmp(mode, "importer") != 0 && strcmp(mode, "recovery") != 0) ||
      !advance_one_frame(instance) ||
      lf_copy_media(instance, candidate, sizeof(candidate), &info) != LF_OK ||
      !payload_matches(candidate, sizeof(candidate), UINT8_C(2)) ||
      !hash_payload(candidate, digest)) {
    goto cleanup;
  }
  status = 1;

report:
  if (status != 0) {
    const uint64_t finished_ns = monotonic_nanoseconds();
    (void)printf("cogmaster_battery_child: role=%s pid=%ld bytes=%zu "
                 "sha256=%s partial_write=%zu elapsed_ns=%llu result=pass\n",
                 mode, (long)getpid(), COGMASTER_BATTERY_BYTES, digest,
                 partial_bytes,
                 (unsigned long long)(finished_ns >= started_ns
                                          ? finished_ns - started_ns
                                          : 0U));
  }

cleanup:
  (void)lf_destroy(&instance);
  return status;
}

int main(int argc, char **argv) {
  if (argc == 3 && strcmp(argv[1], "--contract") == 0) {
    if (!run_contract(argv[2])) {
      (void)fprintf(stderr, "cogmaster_battery_contract: failed\n");
      return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
  }
  if ((argc == 4 || (argc == 3 && strcmp(argv[1], "--no-import") == 0)) &&
      argv[1][0] == '-' && argv[1][1] == '-') {
    const char *mode = NULL;
    const char *save_path = NULL;
    if (strcmp(argv[1], "--producer") == 0) {
      mode = "producer";
      save_path = argv[3];
    } else if (strcmp(argv[1], "--importer") == 0) {
      mode = "importer";
      save_path = argv[3];
    } else if (strcmp(argv[1], "--failed-writer") == 0) {
      mode = "failed-writer";
      save_path = argv[3];
    } else if (strcmp(argv[1], "--recovery") == 0) {
      mode = "recovery";
      save_path = argv[3];
    } else if (strcmp(argv[1], "--no-import") == 0 && argc == 3) {
      mode = "no-import";
    }
    if (mode != NULL && run_process_mode(mode, argv[2], save_path)) {
      return EXIT_SUCCESS;
    }
  }
  (void)fprintf(stderr, "cogmaster_battery: unexpected arguments\n");
  return EXIT_FAILURE;
}
