/* SPDX-License-Identifier: Apache-2.0 */
#if !defined(__APPLE__)
#define _POSIX_C_SOURCE 200809L
#endif

#include "player_session.h"

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

enum {
  kMaximumContentBytes = 1048704,
  kMaximumPathBytes = 4096,
  kMaximumDmgMediaBytes = 32768,
};

typedef struct ProfileRoute {
  const char *profile_id;
  const char *configuration_id;
  const char *core_id;
  uint32_t api_revision;
  uint32_t behavior_revision;
  uint32_t input_mask;
  uint32_t width;
  uint32_t height;
  uint32_t audio_channels;
  uint32_t audio_rate_numerator;
  uint32_t audio_rate_denominator;
  size_t audio_capacity_samples;
  size_t maximum_content_bytes;
  uint32_t frame_rate_numerator;
  uint32_t frame_rate_denominator;
  bool dmg;
} ProfileRoute;

static const ProfileRoute kA78Route = {
    .profile_id = "muhtari-ntsc-v1",
    .configuration_id = "muhtari-ntsc-joystick-default",
    .core_id = "muhtari",
    .api_revision = 7U,
    .behavior_revision = 6U,
    .input_mask = UINT32_C(0x0003F3F3),
    .width = 320U,
    .height = 242U,
    .audio_channels = 1U,
    .audio_rate_numerator = 48000U,
    .audio_rate_denominator = 1U,
    .audio_capacity_samples = 801U,
    .maximum_content_bytes = kMaximumContentBytes,
    .frame_rate_numerator = 39375000U,
    .frame_rate_denominator = 656711U,
    .dmg = false,
};

static const ProfileRoute kDmgRoute = {
    .profile_id = "gabbaboy-dmg-v1",
    .configuration_id = "gabbaboy-dmg-default",
    .core_id = "gabbaboy",
    .api_revision = 1U,
    .behavior_revision = 4U,
    .input_mask = UINT32_C(0x000000FF),
    .width = 160U,
    .height = 144U,
    .audio_channels = 2U,
    .audio_rate_numerator = 48000U,
    .audio_rate_denominator = 1U,
    .audio_capacity_samples = 1608U,
    .maximum_content_bytes = 32768U,
    .frame_rate_numerator = 262144U,
    .frame_rate_denominator = 4389U,
    .dmg = true,
};

static void set_error(const char **error, const char *message) {
  if (error != NULL) {
    *error = message;
  }
}

static bool has_text(const char *value) {
  return value != NULL && value[0] != '\0';
}

static bool checked_video_extent(const lf_profile *profile, size_t *extent) {
  if (profile == NULL || extent == NULL || profile->video_width == 0U ||
      profile->video_height == 0U ||
      (size_t)profile->video_width > SIZE_MAX / (size_t)profile->video_height) {
    return false;
  }
  const size_t pixels = (size_t)profile->video_width * profile->video_height;
  if (pixels > SIZE_MAX / sizeof(uint8_t)) {
    return false;
  }
  *extent = pixels * sizeof(uint8_t);
  return true;
}

static bool checked_audio_bytes(const lf_profile *profile, size_t *bytes) {
  if (profile == NULL || bytes == NULL ||
      profile->max_audio_samples_per_call == 0U ||
      profile->max_audio_samples_per_call > SIZE_MAX / sizeof(int16_t)) {
    return false;
  }
  *bytes = profile->max_audio_samples_per_call * sizeof(int16_t);
  return true;
}

static bool profile_matches_route(const lf_profile *profile,
                                  const ProfileRoute *route) {
  if (profile == NULL || route == NULL ||
      profile->struct_size != sizeof(*profile) ||
      !has_text(profile->build_id) || profile->profile_id == NULL ||
      strcmp(profile->profile_id, route->profile_id) != 0 ||
      profile->core_id == NULL || strcmp(profile->core_id, route->core_id) != 0 ||
      profile->effective_configuration_id == NULL ||
      strcmp(profile->effective_configuration_id, route->configuration_id) != 0 ||
      profile->api_revision != route->api_revision ||
      profile->behavior_revision != route->behavior_revision ||
      profile->input_mask != route->input_mask ||
      profile->max_work_units != 1U ||
      profile->max_guest_units != UINT32_MAX ||
      profile->atomic_quantum_units != 1U ||
      profile->max_overshoot_units != 0U ||
      profile->time_unit != LF_TIME_FRAME ||
      profile->input_sampling != LF_INPUT_AT_ADVANCE_START ||
      profile->video_format != LF_VIDEO_INDEX8 ||
      profile->video_width != route->width ||
      profile->video_height != route->height ||
      profile->video_bytes_per_pixel != 1U ||
      profile->min_video_stride_bytes != (size_t)route->width ||
      profile->audio_encoding != LF_AUDIO_S16_NATIVE ||
      profile->audio_layout != LF_AUDIO_INTERLEAVED ||
      profile->audio_rate_numerator != route->audio_rate_numerator ||
      profile->audio_rate_denominator != route->audio_rate_denominator ||
      profile->audio_channels != route->audio_channels ||
      profile->max_audio_samples_per_call != route->audio_capacity_samples ||
      profile->max_content_bytes != route->maximum_content_bytes ||
      profile->frame_rate_numerator != route->frame_rate_numerator ||
      profile->frame_rate_denominator != route->frame_rate_denominator) {
    return false;
  }
  return true;
}

static bool required_capabilities_are_available(const ProfileRoute *route) {
  static const lf_capability required[] = {
      LF_CAP_LOGICAL_INPUT,
      LF_CAP_BOUNDED_EXECUTION,
      LF_CAP_SOFTWARE_VIDEO,
      LF_CAP_AUDIO,
  };
  for (size_t index = 0U; index < sizeof(required) / sizeof(required[0]);
       ++index) {
    uint32_t supported = 0U;
    if (lf_get_capability(route->profile_id, route->configuration_id,
                          required[index], &supported) != LF_OK ||
        supported != 1U) {
      return false;
    }
  }
  return true;
}

static bool stat_matches(const struct stat *before, const struct stat *after) {
#if defined(__APPLE__)
  const struct timespec before_mtime = before->st_mtimespec;
  const struct timespec after_mtime = after->st_mtimespec;
  const struct timespec before_ctime = before->st_ctimespec;
  const struct timespec after_ctime = after->st_ctimespec;
#else
  const struct timespec before_mtime = before->st_mtim;
  const struct timespec after_mtime = after->st_mtim;
  const struct timespec before_ctime = before->st_ctim;
  const struct timespec after_ctime = after->st_ctim;
#endif
  return S_ISREG(after->st_mode) && before->st_dev == after->st_dev &&
         before->st_ino == after->st_ino && before->st_size == after->st_size &&
         before_mtime.tv_sec == after_mtime.tv_sec &&
         before_mtime.tv_nsec == after_mtime.tv_nsec &&
         before_ctime.tv_sec == after_ctime.tv_sec &&
         before_ctime.tv_nsec == after_ctime.tv_nsec;
}

static bool read_content(const char *path, uint8_t **bytes_out,
                         size_t *size_out, const char **error) {
  if (path == NULL || path[0] == '\0' ||
      strnlen(path, kMaximumPathBytes) >= kMaximumPathBytes) {
    set_error(error, "Choose a valid content file.");
    return false;
  }

  const int descriptor = open(path, O_RDONLY | O_CLOEXEC | O_NONBLOCK);
  if (descriptor < 0) {
    set_error(error, "The selected content could not be opened.");
    return false;
  }

  struct stat before = {0};
  struct stat after = {0};
  uint8_t *buffer = NULL;
  size_t offset = 0U;
  bool success = false;
  const char *failure = "The selected content could not be read.";

  if (fstat(descriptor, &before) != 0) {
    goto cleanup;
  }
  if (!S_ISREG(before.st_mode) || before.st_size <= 0 ||
      (uintmax_t)before.st_size > (uintmax_t)kMaximumContentBytes ||
      (uintmax_t)before.st_size > (uintmax_t)SIZE_MAX) {
    failure = "The selected content has an invalid size or file type.";
    goto cleanup;
  }

  const size_t size = (size_t)before.st_size;
  buffer = (uint8_t *)malloc(size);
  if (buffer == NULL) {
    failure = "The selected content could not be loaded into memory.";
    goto cleanup;
  }

  while (offset < size) {
    const ssize_t count = read(descriptor, buffer + offset, size - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      failure = "The selected content is incomplete or unreadable.";
      goto cleanup;
    }
    offset += (size_t)count;
  }

  for (;;) {
    uint8_t extra = 0U;
    const ssize_t count = read(descriptor, &extra, sizeof(extra));
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count < 0) {
      failure = "The selected content could not be read completely.";
      goto cleanup;
    }
    if (count != 0) {
      failure = "The selected content changed while it was being read.";
      goto cleanup;
    }
    break;
  }

  if (fstat(descriptor, &after) != 0 || !stat_matches(&before, &after)) {
    failure = "The selected content changed while it was being read.";
    goto cleanup;
  }
  success = true;

cleanup:
  if (close(descriptor) != 0) {
    success = false;
    failure = "The selected content could not be closed after reading.";
  }
  if (!success) {
    free(buffer);
    set_error(error, failure);
    return false;
  }
  *bytes_out = buffer;
  *size_out = offset;
  return true;
}

static bool dmg_declared_extent_matches(const uint8_t *bytes, size_t size) {
  if (bytes == NULL || size < 0x150U) {
    return false;
  }
  uint8_t checksum = 0U;
  for (size_t index = 0x134U; index <= 0x14CU; ++index) {
    checksum = (uint8_t)(checksum - bytes[index] - 1U);
  }
  if (checksum != bytes[0x14DU]) {
    return false;
  }

  size_t declared_bytes = 0U;
  const uint8_t rom_size_code = bytes[0x148U];
  if (rom_size_code <= 8U) {
    declared_bytes = (size_t)32768U << rom_size_code;
  } else if (rom_size_code == 0x52U) {
    declared_bytes = (size_t)72U * 16384U;
  } else if (rom_size_code == 0x53U) {
    declared_bytes = (size_t)80U * 16384U;
  } else if (rom_size_code == 0x54U) {
    declared_bytes = (size_t)96U * 16384U;
  }
  return declared_bytes == size;
}

static const ProfileRoute *route_for_content(const uint8_t *bytes, size_t size,
                                             const char **error) {
  if (bytes == NULL || size == 0U) {
    set_error(error, "The selected content is empty.");
    return NULL;
  }
  if (size >= 128U && memcmp(bytes + 1U, "ATARI7800", 9U) == 0) {
    return &kA78Route;
  }
  if (!dmg_declared_extent_matches(bytes, size)) {
    set_error(error, "The selected content is not a supported A78 or Game Boy image.");
    return NULL;
  }
  const uint8_t color_flag = bytes[0x143U];
  if (color_flag == 0xC0U) {
    set_error(error, "Color-only Game Boy content is not supported.");
    return NULL;
  }
  if (color_flag == 0x00U || color_flag == 0x80U) {
    return &kDmgRoute;
  }
  set_error(error, "The selected content is not a supported A78 or Game Boy image.");
  return NULL;
}

static bool create_loaded_instance(const ProfileRoute *route,
                                   const uint8_t *content,
                                   size_t content_size,
                                   lf_instance **instance_out,
                                   const char **error) {
  lf_instance *instance = NULL;
  lf_status status = lf_create(route->profile_id, NULL, &instance);
  if (status != LF_OK || instance == NULL) {
    if (instance != NULL) {
      (void)lf_destroy(&instance);
    }
    set_error(error, "The emulator session could not be created.");
    return false;
  }

  const lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = content,
      .content_size_bytes = content_size,
      .configuration_id = route->configuration_id,
  };
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  status = lf_load(instance, &request, &loaded);
  const bool accepted =
      status == LF_OK && loaded.struct_size == sizeof(loaded) &&
      loaded.loaded == 1U && loaded.content_size_bytes == content_size &&
      loaded.effective_configuration_id != NULL &&
      strcmp(loaded.effective_configuration_id, route->configuration_id) == 0;
  if (!accepted) {
    (void)lf_destroy(&instance);
    set_error(error, "The selected content could not be loaded.");
    return false;
  }
  *instance_out = instance;
  return true;
}

static bool session_is_empty(const PlayerSession *session) {
  return session != NULL && session->instance == NULL &&
         session->content == NULL && session->content_size == 0U &&
         session->video == NULL && session->audio == NULL;
}

void player_session_close(PlayerSession *session) {
  if (session == NULL) {
    return;
  }
  (void)lf_destroy(&session->instance);
  free(session->content);
  free(session->video);
  free(session->audio);
  *session = (PlayerSession){0};
}

bool player_session_open(PlayerSession *candidate, const char *path,
                         const char **error) {
  if (error != NULL) {
    *error = NULL;
  }
  if (!session_is_empty(candidate)) {
    set_error(error, "The session candidate must be empty.");
    return false;
  }

  PlayerSession staged = {0};
  const ProfileRoute *route = NULL;
  size_t video_bytes = 0U;
  size_t audio_bytes = 0U;
  const char *failure = NULL;

  if (!read_content(path, &staged.content, &staged.content_size, &failure)) {
    set_error(error, failure);
    goto fail;
  }
  route = route_for_content(staged.content, staged.content_size, &failure);
  if (route == NULL) {
    set_error(error, failure);
    goto fail;
  }
  if (staged.content_size > route->maximum_content_bytes) {
    set_error(error, "The selected content exceeds the supported profile limit.");
    goto fail;
  }

  staged.profile = (lf_profile){.struct_size = sizeof(staged.profile)};
  if (lf_get_profile(route->profile_id, route->configuration_id,
                     &staged.profile) != LF_OK ||
      !profile_matches_route(&staged.profile, route) ||
      !required_capabilities_are_available(route)) {
    set_error(error, "The installed profile is unavailable or has an unsupported format.");
    goto fail;
  }
  if (!checked_video_extent(&staged.profile, &video_bytes) ||
      !checked_audio_bytes(&staged.profile, &audio_bytes)) {
    set_error(error, "The installed profile has invalid output capacities.");
    goto fail;
  }
  if (!create_loaded_instance(route, staged.content, staged.content_size,
                              &staged.instance, &failure)) {
    set_error(error, failure);
    goto fail;
  }

  staged.video = (uint8_t *)calloc(1U, video_bytes);
  staged.audio = (int16_t *)calloc(1U, audio_bytes);
  if (staged.video == NULL || staged.audio == NULL) {
    set_error(error, "The session output buffers could not be allocated.");
    goto fail;
  }
  staged.dmg = route->dmg;
  staged.result = (lf_run_result){.struct_size = sizeof(staged.result)};
  *candidate = staged;
  return true;

fail:
  player_session_close(&staged);
  return false;
}

static bool result_audio_matches_profile(const lf_run_result *result,
                                         const lf_profile *profile) {
  return result->audio_encoding == profile->audio_encoding &&
         result->audio_layout == profile->audio_layout &&
         result->audio_rate_numerator == profile->audio_rate_numerator &&
         result->audio_rate_denominator == profile->audio_rate_denominator &&
         result->audio_channels == profile->audio_channels;
}

static bool result_has_valid_dmg_wait(const PlayerSession *session,
                                      const lf_run_result *result) {
  return session->dmg &&
         result->struct_size == sizeof(*result) &&
         result->requested_units == 1U && result->actual_units == 0U &&
         result->overshoot_units == 0U && result->sampled_buttons == 0U &&
         result->stop_reason == LF_STOP_CORE_HALTED &&
         result->video_valid == 0U && result->audio_valid == 0U &&
         result->video_format == session->profile.video_format &&
         result_audio_matches_profile(result, &session->profile) &&
         result->video_width == session->profile.video_width &&
         result->video_height == session->profile.video_height &&
         result->video_stride_bytes == session->profile.min_video_stride_bytes &&
         result->video_extent_bytes == 0U &&
         result->audio_produced_samples == 0U &&
         result->cumulative_units == session->result.cumulative_units &&
         result->time_unit == session->profile.time_unit &&
         result->core_ticks_valid == 0U && result->cumulative_core_ticks == 0U;
}

bool player_session_step(PlayerSession *session, uint32_t buttons) {
  if (session == NULL || session->instance == NULL || session->video == NULL ||
      session->audio == NULL || session->profile.struct_size != sizeof(lf_profile) ||
      session->result.struct_size != sizeof(lf_run_result) ||
      (buttons & ~session->profile.input_mask) != 0U) {
    return false;
  }
  if (session->result.cumulative_units >= session->profile.max_guest_units) {
    return false;
  }

  const lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  if (lf_set_input(session->instance, &input) != LF_OK) {
    return false;
  }

  size_t video_bytes = 0U;
  if (!checked_video_extent(&session->profile, &video_bytes)) {
    return false;
  }
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = session->video,
      .video_capacity_bytes = video_bytes,
      .video_stride_bytes = session->profile.min_video_stride_bytes,
      .audio_data = session->audio,
      .audio_capacity_samples = session->profile.max_audio_samples_per_call,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  if (lf_advance(session->instance, &request, &result) != LF_OK) {
    return false;
  }

  const uint64_t expected_units = session->result.cumulative_units + 1U;
  if (result.struct_size == sizeof(result) &&
      result.requested_units == 1U && result.actual_units == 1U &&
      result.overshoot_units == 0U && result.sampled_buttons == buttons &&
      result.video_valid == 1U && result.audio_valid == 1U &&
      (result.stop_reason == LF_STOP_BUDGET_REACHED ||
       (session->dmg && result.stop_reason == LF_STOP_CORE_HALTED)) &&
      result.video_format == session->profile.video_format &&
      result_audio_matches_profile(&result, &session->profile) &&
      result.video_width == session->profile.video_width &&
      result.video_height == session->profile.video_height &&
      result.video_stride_bytes == session->profile.min_video_stride_bytes &&
      result.video_extent_bytes == video_bytes &&
      result.audio_produced_samples <=
          session->profile.max_audio_samples_per_call &&
      result.audio_produced_samples % session->profile.audio_channels == 0U &&
      result.cumulative_units == expected_units &&
      result.time_unit == session->profile.time_unit &&
      result.core_ticks_valid == 0U && result.cumulative_core_ticks == 0U) {
    session->result = result;
    return true;
  }
  if (result_has_valid_dmg_wait(session, &result)) {
    session->result = result;
    return true;
  }
  return false;
}

bool player_session_reset(PlayerSession *session, const char **error) {
  if (error != NULL) {
    *error = NULL;
  }
  if (session == NULL || session->instance == NULL || session->content == NULL ||
      session->content_size == 0U || !session->dmg ||
      !profile_matches_route(&session->profile, &kDmgRoute)) {
    set_error(error, "A valid Game Boy session is required for reset.");
    return false;
  }

  uint8_t *media = (uint8_t *)malloc(kMaximumDmgMediaBytes);
  if (media == NULL) {
    set_error(error, "Game Boy memory could not be preserved for reset.");
    return false;
  }
  lf_media_info media_info = {.struct_size = sizeof(media_info)};
  const lf_status copy_status =
      lf_copy_media(session->instance, media, kMaximumDmgMediaBytes, &media_info);
  const bool has_media = copy_status == LF_OK;
  if (copy_status != LF_OK && copy_status != LF_UNSUPPORTED) {
    free(media);
    set_error(error, "Game Boy memory could not be preserved for reset.");
    return false;
  }
  if (has_media &&
      (media_info.struct_size != sizeof(media_info) ||
       !has_text(media_info.identity) || media_info.extent_bytes == 0U ||
       media_info.extent_bytes > kMaximumDmgMediaBytes)) {
    free(media);
    set_error(error, "The Game Boy memory format is unsupported.");
    return false;
  }

  lf_instance *replacement = NULL;
  const char *failure = NULL;
  if (!create_loaded_instance(&kDmgRoute, session->content,
                              session->content_size, &replacement, &failure)) {
    free(media);
    set_error(error, failure);
    return false;
  }
  if (has_media &&
      lf_import_media(replacement, media_info.identity, media,
                      media_info.extent_bytes) != LF_OK) {
    (void)lf_destroy(&replacement);
    free(media);
    set_error(error, "Game Boy memory could not be restored after reset.");
    return false;
  }
  free(media);

  lf_instance *old_instance = session->instance;
  if (lf_destroy(&old_instance) != LF_OK || old_instance != NULL) {
    (void)lf_destroy(&replacement);
    set_error(error, "The current Game Boy session could not be replaced.");
    return false;
  }
  session->instance = replacement;
  session->result = (lf_run_result){.struct_size = sizeof(session->result)};
  return true;
}
