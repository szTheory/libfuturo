/* SPDX-License-Identifier: Apache-2.0
 * WebAssembly bridge between libfuturo-player.mjs and the lf_* interface.
 * Nothing here is specific to one console: the profile and configuration are
 * compile definitions and every size and rate comes from lf_get_profile.
 */
#include <libfuturo/libfuturo.h>

#include <emscripten/emscripten.h>

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "palette.h"

#if !defined(LFWEB_PROFILE_ID) || !defined(LFWEB_CONFIGURATION_ID) || \
    !defined(LFWEB_CORE_VERSION)
#error "LFWEB_PROFILE_ID, LFWEB_CONFIGURATION_ID and LFWEB_CORE_VERSION must be defined"
#endif
#if !defined(LF_BUILD_ID)
#define LF_BUILD_ID "unversioned"
#endif

/* lfweb_advance failures; a non-negative result is the audio sample count. */
#define LFWEB_ADVANCE_HALTED (-2)
#define LFWEB_ADVANCE_FAILED (-1)

/* Covers the 8192-byte NES save span and the 34816-byte 7800 SaveKey span,
   the largest media extent either adapter exposes. A module whose core keeps a
   larger save, such as a whole flash cartridge, sets its own at build time. */
#ifndef LFWEB_MEDIA_CAPACITY
#define LFWEB_MEDIA_CAPACITY (48U * 1024U)
#endif
#define LFWEB_MEDIA_IDENTITY_BYTES 40U
/* Every profile and configuration id is far shorter than this. */
#define LFWEB_ID_BYTES 48U
/* A save-state snapshot is bounded here before any allocation. The protocol
   carries the same bound; this one is the bridge's own last line of defence. */
#define LFWEB_SNAPSHOT_CAPACITY (8U * 1024U * 1024U)

static lf_instance *lfweb_instance;
static lf_profile lfweb_profile;
static char lfweb_profile_id_cache[LFWEB_ID_BYTES];
static char lfweb_configuration_id_cache[LFWEB_ID_BYTES];
static uint8_t *lfweb_indexed;
static size_t lfweb_indexed_bytes;
static uint8_t *lfweb_rgba;
static int16_t *lfweb_samples;
static uint8_t lfweb_media_bytes[LFWEB_MEDIA_CAPACITY];
static char lfweb_media_identity_cache[LFWEB_MEDIA_IDENTITY_BYTES];
static size_t lfweb_media_extent_cache;
static double lfweb_media_generation_cache;
static int lfweb_media_identity_cached;
/* The captured snapshot lives in bridge-owned memory, disjoint from the
   instance, so the core may read or write it without aliasing its own state.
   `capacity` is the allocation; `extent` is the last successful capture. */
static uint8_t *lfweb_snapshot_buffer;
static size_t lfweb_snapshot_capacity;
static size_t lfweb_snapshot_extent_cache;

static void lfweb_clear_media(void) {
  lfweb_media_extent_cache = 0U;
  lfweb_media_generation_cache = 0.0;
  lfweb_media_identity_cached = 0;
  lfweb_media_identity_cache[0] = '\0';
}

static int lfweb_unload(void) {
  if (lfweb_instance != NULL && lf_destroy(&lfweb_instance) != LF_OK) {
    return -1;
  }
  lfweb_instance = NULL;
  return 0;
}

EMSCRIPTEN_KEEPALIVE int lfweb_destroy(void) {
  const int result = lfweb_unload();
  free(lfweb_indexed);
  free(lfweb_rgba);
  free(lfweb_samples);
  free(lfweb_snapshot_buffer);
  lfweb_indexed = NULL;
  lfweb_rgba = NULL;
  lfweb_samples = NULL;
  lfweb_snapshot_buffer = NULL;
  lfweb_snapshot_capacity = 0U;
  lfweb_snapshot_extent_cache = 0U;
  memset(&lfweb_profile, 0, sizeof(lfweb_profile));
  memset(lfweb_profile_id_cache, 0, sizeof(lfweb_profile_id_cache));
  memset(lfweb_configuration_id_cache, 0,
         sizeof(lfweb_configuration_id_cache));
  lfweb_clear_media();
  return result;
}

/* Copies a requested id into a bridge-owned buffer. NULL selects the
   compile-time default. Returns 0 on success or LF_INVALID_ARGUMENT. */
static int lfweb_copy_id(char destination[LFWEB_ID_BYTES],
                         const char *requested, const char *fallback) {
  const char *source = requested != NULL ? requested : fallback;
  const size_t length = strlen(source);
  if (length >= (size_t)LFWEB_ID_BYTES) {
    return LF_INVALID_ARGUMENT;
  }
  memcpy(destination, source, length + 1U);
  return 0;
}

/* Reads the profile and allocates the output buffers. A NULL id selects the
   compile-time default (LFWEB_PROFILE_ID / LFWEB_CONFIGURATION_ID). Returns an
   lf_status. */
EMSCRIPTEN_KEEPALIVE int lfweb_create(const char *profile_id,
                                      const char *configuration_id) {
  lf_status status;
  if (lfweb_destroy() != 0) {
    return LF_INVALID_ARGUMENT;
  }
  if (lfweb_copy_id(lfweb_profile_id_cache, profile_id, LFWEB_PROFILE_ID) != 0 ||
      lfweb_copy_id(lfweb_configuration_id_cache, configuration_id,
                    LFWEB_CONFIGURATION_ID) != 0) {
    (void)lfweb_destroy();
    return LF_INVALID_ARGUMENT;
  }
  lfweb_profile.struct_size = sizeof(lfweb_profile);
  status = lf_get_profile(lfweb_profile_id_cache, lfweb_configuration_id_cache,
                          &lfweb_profile);
  if (status != LF_OK) {
    return (int)status;
  }
  if ((lfweb_profile.video_format != LF_VIDEO_INDEX8 &&
       lfweb_profile.video_format != LF_VIDEO_RGB24) ||
      lfweb_profile.video_bytes_per_pixel !=
          (lfweb_profile.video_format == LF_VIDEO_INDEX8 ? 1U : 3U) ||
      lfweb_profile.audio_encoding != LF_AUDIO_S16_NATIVE ||
      (lfweb_profile.audio_channels != 1U && lfweb_profile.audio_channels != 2U) ||
      lfweb_profile.audio_rate_denominator != 1U ||
      lfweb_profile.frame_rate_numerator == 0U ||
      lfweb_profile.frame_rate_denominator == 0U) {
    return LF_UNSUPPORTED;
  }
  lfweb_indexed_bytes = lfweb_profile.min_video_stride_bytes *
                        (size_t)lfweb_profile.video_height;
  lfweb_indexed = calloc(lfweb_indexed_bytes, 1U);
  lfweb_rgba = calloc((size_t)lfweb_profile.video_width *
                          (size_t)lfweb_profile.video_height,
                      4U);
  lfweb_samples = calloc(lfweb_profile.max_audio_samples_per_call,
                         sizeof(*lfweb_samples));
  if (lfweb_indexed == NULL || lfweb_rgba == NULL || lfweb_samples == NULL) {
    (void)lfweb_destroy();
    return LF_RESOURCE_EXHAUSTED;
  }
  return LF_OK;
}

/* Replaces the current game. Returns an lf_status. */
EMSCRIPTEN_KEEPALIVE int lfweb_load(const uint8_t *content,
                                    size_t content_bytes) {
  lf_load_request request;
  lf_load_result result;
  lf_status status;
  lfweb_clear_media();
  /* A snapshot belongs to the instance that captured it; a new game starts with
     no readable snapshot even though the allocation is reused. */
  lfweb_snapshot_extent_cache = 0U;
  if (lfweb_rgba == NULL || lfweb_unload() != 0 || content == NULL ||
      content_bytes == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (content_bytes > lfweb_profile.max_content_bytes) {
    return LF_LIMIT_EXCEEDED;
  }
  status = lf_create(lfweb_profile_id_cache, NULL, &lfweb_instance);
  if (status != LF_OK) {
    return (int)status;
  }
  memset(&request, 0, sizeof(request));
  request.struct_size = sizeof(request);
  request.content_data = content;
  request.content_size_bytes = content_bytes;
  request.configuration_id = lfweb_configuration_id_cache;
  memset(&result, 0, sizeof(result));
  result.struct_size = sizeof(result);
  status = lf_load(lfweb_instance, &request, &result);
  if (status == LF_OK && result.loaded != 1U) {
    status = LF_INVALID_ARGUMENT;
  }
  if (status != LF_OK) {
    (void)lfweb_unload();
  }
  return (int)status;
}

/* Runs one frame and converts the picture to RGBA. */
EMSCRIPTEN_KEEPALIVE int lfweb_advance(uint32_t buttons) {
  lf_input input;
  lf_run_request request;
  lf_run_result result;
  if (lfweb_instance == NULL) {
    return LFWEB_ADVANCE_FAILED;
  }
  memset(&input, 0, sizeof(input));
  input.struct_size = sizeof(input);
  input.buttons = buttons;
  if (lf_set_input(lfweb_instance, &input) != LF_OK) {
    return LFWEB_ADVANCE_FAILED;
  }
  memset(&request, 0, sizeof(request));
  request.struct_size = sizeof(request);
  request.work_units = 1U;
  request.video_data = lfweb_indexed;
  request.video_capacity_bytes = lfweb_indexed_bytes;
  request.video_stride_bytes = lfweb_profile.min_video_stride_bytes;
  request.audio_data = lfweb_samples;
  request.audio_capacity_samples = lfweb_profile.max_audio_samples_per_call;
  memset(&result, 0, sizeof(result));
  result.struct_size = sizeof(result);
  if (lf_advance(lfweb_instance, &request, &result) != LF_OK) {
    return LFWEB_ADVANCE_FAILED;
  }
  if (result.stop_reason == LF_STOP_CORE_HALTED) {
    return LFWEB_ADVANCE_HALTED;
  }
  if (result.video_valid != 1U || result.audio_valid != 1U ||
      result.video_width != lfweb_profile.video_width ||
      result.video_height != lfweb_profile.video_height ||
      result.audio_produced_samples >
          lfweb_profile.max_audio_samples_per_call) {
    return LFWEB_ADVANCE_FAILED;
  }
  for (size_t y = 0U; y < (size_t)lfweb_profile.video_height; ++y) {
    const uint8_t *row = lfweb_indexed + y * result.video_stride_bytes;
    uint8_t *out = lfweb_rgba + y * (size_t)lfweb_profile.video_width * 4U;
    for (size_t x = 0U; x < (size_t)lfweb_profile.video_width; ++x) {
      if (lfweb_profile.video_format == LF_VIDEO_INDEX8) {
        /* Accepted limitation: the bridge ships only the warm NTSC table, so a
           PAL profile is drawn with NTSC hues. The core does not expose a PAL
           table, and one is not invented here; PAL colours are an
           approximation, not accurate output. */
        static const uint32_t dmg[] = {0xe0f8d0, 0x88c070, 0x346856, 0x081820};
        const uint32_t color = strcmp(lfweb_profile_id_cache, "gabbaboy-dmg-v1") == 0
            ? dmg[row[x] & 3U] : lfweb_warm_ntsc_palette[row[x]];
        out[x * 4U] = (uint8_t)(color >> 16U);
        out[x * 4U + 1U] = (uint8_t)(color >> 8U);
        out[x * 4U + 2U] = (uint8_t)color;
      } else {
        out[x * 4U] = row[x * 3U];
        out[x * 4U + 1U] = row[x * 3U + 1U];
        out[x * 4U + 2U] = row[x * 3U + 2U];
      }
      out[x * 4U + 3U] = UINT8_C(0xFF);
    }
  }
  // The existing worklet consumes mono frames. Average each stereo pair
  // without overflowing int16_t or doubling the playback rate.
  if (lfweb_profile.audio_channels == 2U) {
    for (size_t i = 0; i < result.audio_produced_samples / 2U; ++i) {
      lfweb_samples[i] = (int16_t)((lfweb_samples[2U * i] + lfweb_samples[2U * i + 1U]) / 2);
    }
    return (int)(result.audio_produced_samples / 2U);
  }
  return (int)result.audio_produced_samples;
}

EMSCRIPTEN_KEEPALIVE const uint8_t *lfweb_video(void) { return lfweb_rgba; }

EMSCRIPTEN_KEEPALIVE const int16_t *lfweb_audio(void) { return lfweb_samples; }

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_width(void) {
  return lfweb_profile.video_width;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_height(void) {
  return lfweb_profile.video_height;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_fps_num(void) {
  return lfweb_profile.frame_rate_numerator;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_fps_den(void) {
  return lfweb_profile.frame_rate_denominator;
}

/* LFWEB_SQUARE_PIXELS is for a core built against an earlier public header,
   whose profile does not declare a pixel aspect. */
EMSCRIPTEN_KEEPALIVE uint32_t lfweb_par_num(void) {
#ifdef LFWEB_SQUARE_PIXELS
  return 1U;
#else
  return lfweb_profile.pixel_aspect_numerator;
#endif
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_par_den(void) {
#ifdef LFWEB_SQUARE_PIXELS
  return 1U;
#else
  return lfweb_profile.pixel_aspect_denominator;
#endif
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_audio_rate(void) {
  return lfweb_profile.audio_rate_numerator;
}

/* Copies the live media span into the bridge buffer and caches the identity,
   extent and generation from that same successful call. Returns an lf_status. */
EMSCRIPTEN_KEEPALIVE int lfweb_media_copy(void) {
  lf_media_info info;
  lf_status status;
  const char *identity = NULL;
  size_t identity_bytes = 0U;
  if (lfweb_instance == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  memset(&info, 0, sizeof(info));
  info.struct_size = sizeof(info);
  status = lf_copy_media(lfweb_instance, lfweb_media_bytes,
                         LFWEB_MEDIA_CAPACITY, &info);
  if (status != LF_OK) {
    /* LF_BUFFER_TOO_SMALL stays a status the caller must report, not "no
       battery", and the previous cache is left untouched. */
    return (int)status;
  }
  identity = info.identity != NULL ? info.identity : "";
  identity_bytes = strlen(identity);
  if (identity_bytes >= sizeof(lfweb_media_identity_cache)) {
    identity_bytes = sizeof(lfweb_media_identity_cache) - 1U;
  }
  memcpy(lfweb_media_identity_cache, identity, identity_bytes);
  lfweb_media_identity_cache[identity_bytes] = '\0';
  lfweb_media_identity_cached = 1;
  lfweb_media_extent_cache = info.extent_bytes;
  lfweb_media_generation_cache = (double)info.guest_generation;
  return (int)status;
}

EMSCRIPTEN_KEEPALIVE const uint8_t *lfweb_media(void) {
  return lfweb_media_bytes;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_media_extent(void) {
  return (uint32_t)lfweb_media_extent_cache;
}

EMSCRIPTEN_KEEPALIVE double lfweb_media_generation(void) {
  return lfweb_media_generation_cache;
}

EMSCRIPTEN_KEEPALIVE const char *lfweb_media_identity(void) {
  return lfweb_media_identity_cache;
}

/* Uses the identity cached by the last successful copy. Returns an lf_status. */
EMSCRIPTEN_KEEPALIVE int lfweb_media_import(const uint8_t *source, size_t size) {
  if (lfweb_instance == NULL || !lfweb_media_identity_cached) {
    return LF_INVALID_ARGUMENT;
  }
  return (int)lf_import_media(lfweb_instance, lfweb_media_identity_cache, source,
                              size);
}

#if defined(LF_WEB_BUILD) && defined(LF_HAS_GABBABOY)
extern lf_status lf_web_rtc_catch_up(lf_instance *, uint32_t);
EMSCRIPTEN_KEEPALIVE int lfweb_rtc_catch_up(uint32_t seconds) {
  return (int)lf_web_rtc_catch_up(lfweb_instance, seconds);
}
#endif

/* The snapshot API. `lfweb_snapshot_size` returns the required byte count, or a
   negative lf_status on failure (sizes are always positive, so the sign is the
   error marker). The caller then captures into the bridge-owned buffer and reads
   `lfweb_snapshot`/`lfweb_snapshot_extent`. Nothing here changes the machine. */
EMSCRIPTEN_KEEPALIVE int lfweb_snapshot_size(void) {
  size_t required = 0U;
  lf_status status;
  if (lfweb_instance == NULL) {
    return -(int)LF_INVALID_ARGUMENT;
  }
  status = lf_get_snapshot_size(lfweb_instance, &required);
  if (status != LF_OK) {
    return -(int)status;
  }
  if (required == 0U || required > (size_t)LFWEB_SNAPSHOT_CAPACITY) {
    return -(int)LF_LIMIT_EXCEEDED;
  }
  return (int)required;
}

/* Captures into the bridge buffer. A capture that fails leaves the previous
   extent readable rather than exposing a partial snapshot. */
EMSCRIPTEN_KEEPALIVE int lfweb_snapshot_capture(void) {
  size_t required = 0U;
  lf_status status;
  if (lfweb_instance == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  status = lf_get_snapshot_size(lfweb_instance, &required);
  if (status != LF_OK) {
    return (int)status;
  }
  if (required == 0U || required > (size_t)LFWEB_SNAPSHOT_CAPACITY) {
    return LF_LIMIT_EXCEEDED;
  }
  if (lfweb_snapshot_capacity < required) {
    uint8_t *grown = realloc(lfweb_snapshot_buffer, required);
    if (grown == NULL) {
      return LF_RESOURCE_EXHAUSTED;
    }
    lfweb_snapshot_buffer = grown;
    lfweb_snapshot_capacity = required;
  }
  status = lf_capture_snapshot(lfweb_instance, lfweb_snapshot_buffer, required);
  if (status != LF_OK) {
    return (int)status;
  }
  lfweb_snapshot_extent_cache = required;
  return LF_OK;
}

EMSCRIPTEN_KEEPALIVE const uint8_t *lfweb_snapshot(void) {
  return lfweb_snapshot_buffer;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_snapshot_extent(void) {
  return (uint32_t)lfweb_snapshot_extent_cache;
}

/* Restores from caller-owned memory. A refused restore leaves the machine and
   the media state untouched, per the SDK contract. */
EMSCRIPTEN_KEEPALIVE int lfweb_snapshot_restore(const uint8_t *source,
                                                size_t size) {
  if (lfweb_instance == NULL || source == NULL || size == 0U) {
    return LF_INVALID_ARGUMENT;
  }
  if (size > (size_t)LFWEB_SNAPSHOT_CAPACITY) {
    return LF_LIMIT_EXCEEDED;
  }
  return (int)lf_restore_snapshot(lfweb_instance, source, size);
}

/* Provenance recorded with every save; never part of a compatibility check. */
EMSCRIPTEN_KEEPALIVE const char *lfweb_core_id(void) {
  return lfweb_profile.core_id;
}

EMSCRIPTEN_KEEPALIVE const char *lfweb_core_version(void) {
  return LFWEB_CORE_VERSION;
}

EMSCRIPTEN_KEEPALIVE const char *lfweb_build_id(void) {
  return LF_BUILD_ID;
}

EMSCRIPTEN_KEEPALIVE const char *lfweb_profile_id(void) {
  return lfweb_profile.profile_id;
}

EMSCRIPTEN_KEEPALIVE const char *lfweb_configuration_id(void) {
  return lfweb_profile.effective_configuration_id;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_api_revision(void) {
  return lfweb_profile.api_revision;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_behavior_revision(void) {
  return lfweb_profile.behavior_revision;
}

int main(void) { return 0; }
