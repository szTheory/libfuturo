#include <libfuturo/libfuturo.h>

#include "muhtari_fixture.h"
#include "muhtari_oracle.h"
#include "muhtari_pal_oracle.h"

#include <emscripten/emscripten.h>

#include <stdint.h>
#include <stdio.h>
#include <string.h>

#ifndef EXPECTED_PROFILE_ID
#error "The installed package must provide the expected profile identity"
#endif
#ifndef EXPECTED_CONFIGURATION_ID
#error "The installed package must provide the expected configuration identity"
#endif
#ifndef EXPECTED_CORE_BUILD_ID
#error "The installed package must provide the expected core build identity"
#endif
#ifndef EXPECTED_LIBFUTURO_BUILD_ID
#error "The installed package must provide the expected LibFuturo build identity"
#endif
#ifndef EXPECTED_FIXTURE_SHA256
#error "The installed package must carry fixture digest metadata"
#endif

#define LFWEB_WIDTH 320U
#define LFWEB_NTSC_HEIGHT 242U
#define LFWEB_MAX_VIDEO_HEIGHT 292U
#define LFWEB_MAX_VIDEO_BYTES (LFWEB_WIDTH * LFWEB_MAX_VIDEO_HEIGHT)
#define LFWEB_MAX_AUDIO_SAMPLES 962U
#define LFWEB_MAX_CONTENT_BYTES 1048704U
#define LFWEB_BATTERY_MEDIA_BYTES 34816U
#define LFWEB_MEDIA_IDENTITY_CAPACITY 64U
#define LFWEB_BATTERY_MEDIA_IDENTITY "muhtari-battery-v1"
#define LFWEB_PROFILE_COUNT 2U
#define LFWEB_NTSC_PROFILE_INDEX 0U
#define LFWEB_PAL_PROFILE_INDEX 1U
#define LFWEB_INVALID_PROFILE_INDEX UINT32_MAX
#define LFWEB_INPUT_MASK_NTSC UINT32_C(0x000000F1)
#define LFWEB_INPUT_MASK_PAL UINT32_C(0x0000F1F1)
#define LFWEB_CORE_BUILD_ID "muhtari-363b2e338f69ad7a71c4c7df93f76eea6e6fed0a"

static const char *const g_profile_ids[LFWEB_PROFILE_COUNT] = {
    "muhtari-ntsc-v2", "muhtari-pal-v1"};
static const char *const g_configuration_ids[LFWEB_PROFILE_COUNT] = {
    "muhtari-ntsc-battery-diagnostic", "muhtari-pal-joystick-default"};

static uint8_t g_content[LFWEB_MAX_CONTENT_BYTES];
static uint8_t g_video[LFWEB_MAX_VIDEO_BYTES];
static uint8_t g_media[LFWEB_BATTERY_MEDIA_BYTES];
static char g_media_identity[LFWEB_MEDIA_IDENTITY_CAPACITY];
static int16_t g_audio[LFWEB_MAX_AUDIO_SAMPLES];
static uint8_t g_fixture[LF_MUHTARI_FIXTURE_TOTAL_BYTES];
static size_t g_audio_samples;
static size_t g_last_audio_samples;
static size_t g_fixture_bytes;
static size_t g_profile_queries;
static size_t g_content_copies;
static size_t g_load_calls;
static size_t g_advance_calls;
static size_t g_instance_creates;
static size_t g_destroy_calls;
static size_t g_input_transition_calls;
static size_t g_media_copy_api_calls;
static size_t g_media_import_api_calls;
static size_t g_progress;
static size_t g_max_content_bytes;
static size_t g_media_extent;
static uint64_t g_media_generation;
static lf_instance *g_instance;
static lf_profile g_selected_profile;
static uint32_t g_profile_index = LFWEB_NTSC_PROFILE_INDEX;
static lf_status g_last_load_status = LF_INVALID_ARGUMENT;
static lf_status g_last_advance_status = LF_INVALID_ARGUMENT;
static lf_status g_last_media_status = LF_INVALID_ARGUMENT;
static lf_status g_last_profile_status = LF_UNSUPPORTED;
static int g_profile_validated;
static int g_selected_media_supported;
static int g_selected_snapshot_supported;
static int g_content_loaded;
static int g_output_valid;
static int g_audio_oracle_valid;
static int g_loaded_generated_fixture;
static uint32_t g_last_sampled_buttons;

static void clear_selected_descriptor(void) {
  memset(&g_selected_profile, 0, sizeof(g_selected_profile));
  g_profile_validated = 0;
  g_selected_media_supported = 0;
  g_selected_snapshot_supported = 0;
  g_max_content_bytes = 0U;
}

static void clear_profile_session_data(void) {
  g_content_loaded = 0;
  g_progress = 0U;
  g_output_valid = 0;
  g_audio_samples = 0U;
  g_last_audio_samples = 0U;
  g_audio_oracle_valid = 0;
  g_loaded_generated_fixture = 0;
  g_last_sampled_buttons = 0U;
  g_media_extent = 0U;
  g_media_generation = 0U;
  g_last_load_status = LF_INVALID_ARGUMENT;
  g_last_advance_status = LF_INVALID_ARGUMENT;
  g_last_media_status = LF_INVALID_ARGUMENT;
  memset(g_content, 0, sizeof(g_content));
  memset(g_video, 0, sizeof(g_video));
  memset(g_audio, 0, sizeof(g_audio));
  memset(g_media, 0, sizeof(g_media));
  memset(g_media_identity, 0, sizeof(g_media_identity));
  memset(g_fixture, 0, sizeof(g_fixture));
  g_fixture_bytes = 0U;
  clear_selected_descriptor();
}

static int query_capability(const char *profile_id,
                            const char *configuration_id,
                            lf_capability capability, int *supported) {
  uint32_t value = 0U;
  const lf_status status =
      lf_get_capability(profile_id, configuration_id, capability, &value);
  if (status == LF_OK && value <= 1U) {
    *supported = value == 1U;
    return 1;
  }
  if (status == LF_UNSUPPORTED && value == 0U) {
    *supported = 0;
    return 1;
  }
  return 0;
}

static int selected_descriptor_matches(uint32_t profile_index,
                                       const lf_profile *profile,
                                       int *media_supported,
                                       int *snapshot_supported) {
  const uint32_t expected_height =
      profile_index == LFWEB_PAL_PROFILE_INDEX ? 292U : LFWEB_NTSC_HEIGHT;
  const uint32_t expected_audio_samples =
      profile_index == LFWEB_PAL_PROFILE_INDEX ? 962U : 801U;
  const uint32_t expected_input_mask =
      profile_index == LFWEB_PAL_PROFILE_INDEX ? LFWEB_INPUT_MASK_PAL
                                               : LFWEB_INPUT_MASK_NTSC;
  const uint32_t expected_frame_numerator =
      profile_index == LFWEB_PAL_PROFILE_INDEX ? 3546894U : 39375000U;
  const uint32_t expected_frame_denominator =
      profile_index == LFWEB_PAL_PROFILE_INDEX ? 71051U : 656711U;
  if (profile_index >= LFWEB_PROFILE_COUNT || profile == NULL ||
      profile->struct_size != sizeof(*profile) || profile->profile_id == NULL ||
      profile->core_id == NULL || profile->build_id == NULL ||
      profile->effective_configuration_id == NULL ||
      strcmp(profile->profile_id, g_profile_ids[profile_index]) != 0 ||
      strcmp(profile->core_id, "muhtari") != 0 ||
      strcmp(profile->build_id, LFWEB_CORE_BUILD_ID) != 0 ||
      profile->api_revision != 8U || profile->behavior_revision != 6U ||
      profile->input_mask != expected_input_mask ||
      profile->max_work_units != 1U || profile->max_guest_units != UINT32_MAX ||
      profile->atomic_quantum_units != 1U || profile->max_overshoot_units != 0U ||
      profile->time_unit != LF_TIME_FRAME ||
      profile->input_sampling != LF_INPUT_AT_ADVANCE_START ||
      profile->video_format != LF_VIDEO_INDEX8 ||
      profile->audio_encoding != LF_AUDIO_S16_NATIVE ||
      profile->audio_layout != LF_AUDIO_INTERLEAVED ||
      profile->video_width != LFWEB_WIDTH || profile->video_height != expected_height ||
      profile->video_bytes_per_pixel != 1U ||
      profile->audio_rate_numerator != 48000U ||
      profile->audio_rate_denominator != 1U || profile->audio_channels != 1U ||
      profile->min_video_stride_bytes != LFWEB_WIDTH ||
      profile->max_audio_samples_per_call != expected_audio_samples ||
      profile->media_extent_bytes != 0U ||
      profile->max_content_bytes != LFWEB_MAX_CONTENT_BYTES ||
      strcmp(profile->effective_configuration_id,
             g_configuration_ids[profile_index]) != 0 ||
      profile->frame_rate_numerator != expected_frame_numerator ||
      profile->frame_rate_denominator != expected_frame_denominator) {
    return 0;
  }

  int logical_input = 0;
  int bounded_execution = 0;
  int software_video = 0;
  int audio = 0;
  if (!query_capability(profile->profile_id,
                        profile->effective_configuration_id,
                        LF_CAP_LOGICAL_INPUT, &logical_input) ||
      !query_capability(profile->profile_id,
                        profile->effective_configuration_id,
                        LF_CAP_BOUNDED_EXECUTION, &bounded_execution) ||
      !query_capability(profile->profile_id,
                        profile->effective_configuration_id,
                        LF_CAP_SOFTWARE_VIDEO, &software_video) ||
      !query_capability(profile->profile_id,
                        profile->effective_configuration_id, LF_CAP_AUDIO,
                        &audio) ||
      !query_capability(profile->profile_id,
                        profile->effective_configuration_id,
                        LF_CAP_IN_MEMORY_MEDIA_COPY, media_supported) ||
      !query_capability(profile->profile_id,
                        profile->effective_configuration_id, LF_CAP_SNAPSHOT,
                        snapshot_supported) ||
      !logical_input || !bounded_execution || !software_video || !audio) {
    return 0;
  }
  if (profile_index == LFWEB_NTSC_PROFILE_INDEX) {
    return *media_supported != 0 && *snapshot_supported != 0;
  }
  return *media_supported == 0 && *snapshot_supported == 0;
}

static int query_profile_descriptor(uint32_t profile_index,
                                    lf_profile *profile,
                                    int *media_supported,
                                    int *snapshot_supported) {
  if (profile_index >= LFWEB_PROFILE_COUNT || profile == NULL ||
      media_supported == NULL || snapshot_supported == NULL) {
    return 0;
  }
  *profile = (lf_profile){.struct_size = sizeof(*profile)};
  *media_supported = 0;
  *snapshot_supported = 0;
  if (lf_get_profile(g_profile_ids[profile_index],
                     g_configuration_ids[profile_index], profile) != LF_OK) {
    return 0;
  }
  return selected_descriptor_matches(profile_index, profile,
                                     media_supported, snapshot_supported);
}

static int positive_identity(void) {
  lf_profile profile = {.struct_size = sizeof(lf_profile)};
  lf_profile pal_profile = {.struct_size = sizeof(lf_profile)};
  int media_supported = 0;
  int snapshot_supported = 0;
  int pal_media_supported = 0;
  int pal_snapshot_supported = 0;
  lf_instance *instance = NULL;
  if (strcmp(g_profile_ids[LFWEB_NTSC_PROFILE_INDEX], EXPECTED_PROFILE_ID) != 0 ||
      strcmp(g_configuration_ids[LFWEB_NTSC_PROFILE_INDEX],
             EXPECTED_CONFIGURATION_ID) != 0 ||
      strcmp(EXPECTED_CORE_BUILD_ID, LFWEB_CORE_BUILD_ID) != 0 ||
      !query_profile_descriptor(LFWEB_NTSC_PROFILE_INDEX, &profile,
                                &media_supported, &snapshot_supported) ||
      !query_profile_descriptor(LFWEB_PAL_PROFILE_INDEX, &pal_profile,
                                &pal_media_supported,
                                &pal_snapshot_supported)) {
    return 0;
  }

  if (lf_create(profile.profile_id, NULL, &instance) != LF_OK ||
      instance == NULL) {
    return 0;
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return 0;
  }

  printf("LFWEB_RESULT {\"scenario\":\"positive\",\"result\":\"pass\",\"profile\":\"%s\",\"core\":\"%s\",\"core_build\":\"%s\",\"api\":%u,\"abi\":1,\"behavior\":%u,\"configuration\":\"%s\",\"libfuturo_build\":\"%s\",\"instance_created\":true,\"instance_destroyed\":true,\"load_called\":false,\"profile_configurations\":[{\"profile\":\"%s\",\"configuration\":\"%s\"},{\"profile\":\"%s\",\"configuration\":\"%s\"}]}\n",
         profile.profile_id, profile.core_id, profile.build_id,
         profile.api_revision, profile.behavior_revision,
         profile.effective_configuration_id, EXPECTED_LIBFUTURO_BUILD_ID,
         profile.profile_id, profile.effective_configuration_id,
         pal_profile.profile_id, pal_profile.effective_configuration_id);
  return fflush(stdout) == 0;
}

static int mismatch_refused_before_content(void) {
  lf_profile profile = {.struct_size = sizeof(lf_profile)};
  const lf_status ntsc_crossed_status = lf_get_profile(
      g_profile_ids[LFWEB_NTSC_PROFILE_INDEX],
      g_configuration_ids[LFWEB_PAL_PROFILE_INDEX], &profile);
  const lf_status pal_crossed_status = lf_get_profile(
      g_profile_ids[LFWEB_PAL_PROFILE_INDEX],
      g_configuration_ids[LFWEB_NTSC_PROFILE_INDEX], &profile);
  const lf_status unknown_status = lf_get_profile(
      g_profile_ids[LFWEB_NTSC_PROFILE_INDEX],
      "muhtari-ntsc-battery-diagnostic-mismatch", &profile);
  if (ntsc_crossed_status != LF_UNSUPPORTED ||
      pal_crossed_status != LF_UNSUPPORTED ||
      unknown_status != LF_UNSUPPORTED) {
    return 0;
  }

  printf("LFWEB_RESULT {\"scenario\":\"mismatch\",\"result\":\"pass\",\"status\":%u,\"load_called\":false,\"content_accessed\":false}\n",
         (unsigned int)unknown_status);
  return fflush(stdout) == 0;
}

EMSCRIPTEN_KEEPALIVE int lfweb_profile_matches(void) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  int media_supported = 0;
  int snapshot_supported = 0;
  g_profile_queries += 1U;
  g_profile_validated = 0;
  if (!query_profile_descriptor(g_profile_index, &profile, &media_supported,
                                 &snapshot_supported)) {
    clear_profile_session_data();
    g_last_profile_status = LF_UNSUPPORTED;
    return 0;
  }
  g_selected_profile = profile;
  g_selected_media_supported = media_supported;
  g_selected_snapshot_supported = snapshot_supported;
  g_max_content_bytes = profile.max_content_bytes;
  g_profile_validated = 1;
  g_last_profile_status = LF_OK;
  return 1;
}

EMSCRIPTEN_KEEPALIVE int lfweb_select_profile(uint32_t profile_index) {
  if (profile_index >= LFWEB_PROFILE_COUNT) {
    clear_profile_session_data();
    g_profile_index = LFWEB_INVALID_PROFILE_INDEX;
    g_last_profile_status = LF_UNSUPPORTED;
    return (int)g_last_profile_status;
  }
  if (g_instance != NULL && profile_index != g_profile_index) {
    return (int)LF_INVALID_ARGUMENT;
  }
  if (g_instance == NULL) {
    clear_profile_session_data();
  }
  g_profile_index = profile_index;
  return lfweb_profile_matches() != 0 ? (int)LF_OK
                                      : (int)g_last_profile_status;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_selected_profile_index(void) {
  return g_profile_validated != 0 ? g_profile_index
                                  : LFWEB_INVALID_PROFILE_INDEX;
}

EMSCRIPTEN_KEEPALIVE const char *lfweb_profile_id(void) {
  return g_profile_validated != 0 ? g_selected_profile.profile_id : NULL;
}

EMSCRIPTEN_KEEPALIVE const char *lfweb_configuration_id(void) {
  return g_profile_validated != 0
             ? g_selected_profile.effective_configuration_id
             : NULL;
}

EMSCRIPTEN_KEEPALIVE const char *lfweb_core_id(void) {
  return g_profile_validated != 0 ? g_selected_profile.core_id : NULL;
}

EMSCRIPTEN_KEEPALIVE const char *lfweb_core_build_id(void) {
  return g_profile_validated != 0 ? g_selected_profile.build_id : NULL;
}

#define LFWEB_PROFILE_VALUE_ACCESSOR(name, field)                              \
  EMSCRIPTEN_KEEPALIVE uint32_t name(void) {                                   \
    return g_profile_validated != 0 ? g_selected_profile.field : 0U;          \
  }

LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_api_revision, api_revision)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_behavior_revision, behavior_revision)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_video_format, video_format)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_video_width, video_width)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_video_height, video_height)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_video_bytes_per_pixel,
                             video_bytes_per_pixel)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_min_video_stride_bytes,
                             min_video_stride_bytes)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_frame_rate_numerator,
                             frame_rate_numerator)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_frame_rate_denominator,
                             frame_rate_denominator)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_audio_encoding, audio_encoding)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_audio_layout, audio_layout)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_audio_rate_numerator,
                             audio_rate_numerator)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_audio_rate_denominator,
                             audio_rate_denominator)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_audio_channels, audio_channels)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_input_mask, input_mask)
LFWEB_PROFILE_VALUE_ACCESSOR(lfweb_profile_max_audio_samples,
                             max_audio_samples_per_call)

#undef LFWEB_PROFILE_VALUE_ACCESSOR

EMSCRIPTEN_KEEPALIVE size_t lfweb_max_content_bytes(void) {
  return g_profile_validated != 0 ? g_selected_profile.max_content_bytes : 0U;
}

EMSCRIPTEN_KEEPALIVE int lfweb_profile_media_supported(void) {
  return g_profile_validated != 0 && g_selected_media_supported != 0;
}

EMSCRIPTEN_KEEPALIVE int lfweb_profile_snapshot_supported(void) {
  return g_profile_validated != 0 && g_selected_snapshot_supported != 0;
}

EMSCRIPTEN_KEEPALIVE int lfweb_last_profile_status(void) {
  return (int)g_last_profile_status;
}

EMSCRIPTEN_KEEPALIVE uintptr_t lfweb_content_buffer(void) {
  return (uintptr_t)g_content;
}

EMSCRIPTEN_KEEPALIVE uintptr_t lfweb_fixture_buffer(void) {
  if (g_fixture_bytes == 0U) {
    g_fixture_bytes =
        lf_build_muhtari_fixture(g_fixture, sizeof(g_fixture));
  }
  return (uintptr_t)g_fixture;
}

EMSCRIPTEN_KEEPALIVE size_t lfweb_fixture_size(void) {
  if (g_fixture_bytes == 0U) {
    (void)lfweb_fixture_buffer();
  }
  return g_fixture_bytes;
}

EMSCRIPTEN_KEEPALIVE int lfweb_load_buffer(size_t content_bytes) {
  lf_load_result result = {.struct_size = sizeof(result)};
  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = g_content,
      .content_size_bytes = content_bytes,
      .configuration_id = NULL,
  };
  g_loaded_generated_fixture = 0;
  if (g_profile_validated == 0 || g_profile_index >= LFWEB_PROFILE_COUNT) {
    g_last_load_status = LF_UNSUPPORTED;
    return (int)g_last_load_status;
  }
  request.configuration_id = g_selected_profile.effective_configuration_id;
  g_content_loaded = 0;
  g_progress = 0U;
  g_output_valid = 0;
  g_audio_samples = 0U;
  g_last_audio_samples = 0U;
  g_audio_oracle_valid = 0;
  g_media_extent = 0U;
  g_media_generation = 0U;
  g_last_media_status = LF_INVALID_ARGUMENT;
  memset(g_media, 0, sizeof(g_media));
  memset(g_media_identity, 0, sizeof(g_media_identity));
  if (content_bytes == 0U) {
    g_last_load_status = LF_INVALID_ARGUMENT;
    return (int)g_last_load_status;
  }
  if (content_bytes > g_selected_profile.max_content_bytes ||
      content_bytes > sizeof(g_content)) {
    g_last_load_status = LF_LIMIT_EXCEEDED;
    return (int)g_last_load_status;
  }
  const size_t fixture_bytes = lfweb_fixture_size();
  const int matches_generated_fixture =
      content_bytes == fixture_bytes &&
      memcmp(g_content, g_fixture, fixture_bytes) == 0;
  g_content_copies += 1U;
  if (g_instance == NULL) {
    if (lf_create(g_selected_profile.profile_id, NULL, &g_instance) != LF_OK ||
        g_instance == NULL) {
      g_last_load_status = LF_RESOURCE_EXHAUSTED;
      return (int)g_last_load_status;
    }
    g_instance_creates += 1U;
  }
  g_load_calls += 1U;
  g_last_load_status = lf_load(g_instance, &request, &result);
  if (g_last_load_status == LF_OK && result.loaded == 1U &&
      result.content_size_bytes == content_bytes &&
      result.effective_configuration_id != NULL &&
      strcmp(result.effective_configuration_id,
             g_selected_profile.effective_configuration_id) == 0) {
    g_content_loaded = 1;
    g_progress = 0U;
    g_output_valid = 0;
    g_loaded_generated_fixture = matches_generated_fixture;
  } else {
    g_content_loaded = 0;
    g_loaded_generated_fixture = 0;
  }
  return (int)g_last_load_status;
}

EMSCRIPTEN_KEEPALIVE int lfweb_copy_media(void) {
  lf_media_info media = {.struct_size = sizeof(media)};
  if (g_profile_validated == 0 || g_selected_media_supported == 0) {
    g_last_media_status = LF_UNSUPPORTED;
    g_media_extent = 0U;
    g_media_generation = 0U;
    memset(g_media, 0, sizeof(g_media));
    memset(g_media_identity, 0, sizeof(g_media_identity));
    return (int)g_last_media_status;
  }
  if (g_instance == NULL || g_content_loaded == 0) {
    g_last_media_status = LF_INVALID_ARGUMENT;
    g_media_extent = 0U;
    return (int)g_last_media_status;
  }
  g_media_copy_api_calls += 1U;
  g_last_media_status = lf_copy_media(g_instance, g_media, sizeof(g_media),
                                      &media);
  if (g_last_media_status != LF_OK) {
    g_media_extent = 0U;
    return (int)g_last_media_status;
  }
  if (media.identity == NULL || media.identity[0] == '\0' ||
      media.extent_bytes != sizeof(g_media) ||
      media.extent_bytes > sizeof(g_media)) {
    g_last_media_status = LF_UNSUPPORTED;
    g_media_extent = 0U;
    return (int)g_last_media_status;
  }
  const size_t identity_bytes = strlen(media.identity);
  if (identity_bytes >= sizeof(g_media_identity) ||
      strcmp(media.identity, LFWEB_BATTERY_MEDIA_IDENTITY) != 0) {
    g_last_media_status = LF_UNSUPPORTED;
    g_media_extent = 0U;
    return (int)g_last_media_status;
  }
  memcpy(g_media_identity, media.identity, identity_bytes + 1U);
  g_media_extent = media.extent_bytes;
  g_media_generation = media.guest_generation;
  return (int)g_last_media_status;
}

EMSCRIPTEN_KEEPALIVE int lfweb_import_media(const uint8_t *source,
                                            size_t extent_bytes) {
  if (g_profile_validated == 0 || g_selected_media_supported == 0) {
    g_last_media_status = LF_UNSUPPORTED;
    return (int)g_last_media_status;
  }
  if (g_instance == NULL || g_content_loaded == 0 || source == NULL ||
      g_media_extent != sizeof(g_media) || g_media_identity[0] == '\0' ||
      extent_bytes != g_media_extent) {
    return (int)LF_INVALID_ARGUMENT;
  }
  g_media_import_api_calls += 1U;
  const lf_status status = lf_import_media(g_instance, g_media_identity,
                                           source, extent_bytes);
  if (status != LF_OK) {
    return (int)status;
  }
  return lfweb_copy_media();
}

EMSCRIPTEN_KEEPALIVE uintptr_t lfweb_media_buffer(void) {
  return g_profile_validated != 0 && g_selected_media_supported != 0
             ? (uintptr_t)g_media
             : 0U;
}

EMSCRIPTEN_KEEPALIVE uintptr_t lfweb_media_identity_buffer(void) {
  return g_profile_validated != 0 && g_selected_media_supported != 0 &&
                 g_media_extent > 0U
             ? (uintptr_t)g_media_identity
             : 0U;
}

EMSCRIPTEN_KEEPALIVE size_t lfweb_media_extent(void) {
  return g_profile_validated != 0 && g_selected_media_supported != 0
             ? g_media_extent
             : 0U;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_media_generation_low(void) {
  return g_profile_validated != 0 && g_selected_media_supported != 0
             ? (uint32_t)(g_media_generation & UINT64_C(0xFFFFFFFF))
             : 0U;
}

EMSCRIPTEN_KEEPALIVE uint32_t lfweb_media_generation_high(void) {
  return g_profile_validated != 0 && g_selected_media_supported != 0
             ? (uint32_t)(g_media_generation >> 32U)
             : 0U;
}

EMSCRIPTEN_KEEPALIVE int lfweb_last_media_status(void) {
  return (int)g_last_media_status;
}

EMSCRIPTEN_KEEPALIVE int lfweb_advance_once(uint32_t buttons) {
  if (g_profile_validated == 0 || g_profile_index >= LFWEB_PROFILE_COUNT) {
    g_last_advance_status = LF_UNSUPPORTED;
    g_output_valid = 0;
    g_audio_oracle_valid = 0;
    g_audio_samples = 0U;
    g_last_audio_samples = 0U;
    return (int)g_last_advance_status;
  }
  if ((buttons & ~g_selected_profile.input_mask) != 0U) {
    g_last_advance_status = LF_INVALID_ARGUMENT;
    g_output_valid = 0;
    g_audio_oracle_valid = 0;
    g_audio_samples = 0U;
    g_last_audio_samples = 0U;
    return (int)g_last_advance_status;
  }
  lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = g_video,
      .video_capacity_bytes = sizeof(g_video),
      .video_stride_bytes = g_selected_profile.min_video_stride_bytes,
      .audio_data = g_audio,
      .audio_capacity_samples = LFWEB_MAX_AUDIO_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  g_last_audio_samples = 0U;
  g_advance_calls += 1U;
  g_output_valid = 0;
  g_audio_oracle_valid = 0;
  g_audio_samples = 0U;
  g_last_sampled_buttons = 0U;
  if (g_instance == NULL || g_content_loaded == 0) {
    g_last_advance_status = LF_INVALID_ARGUMENT;
    return (int)g_last_advance_status;
  }
  g_last_advance_status = lf_set_input(g_instance, &input);
  if (g_last_advance_status == LF_OK) {
    g_last_advance_status = lf_advance(g_instance, &request, &result);
  }
  if (g_last_advance_status == LF_OK && result.struct_size == sizeof(result)) {
    g_last_audio_samples = result.audio_produced_samples;
  }
  if (g_last_advance_status != LF_OK ||
      result.struct_size != sizeof(result) || result.requested_units != 1U ||
      result.actual_units != 1U || result.overshoot_units != 0U ||
      result.sampled_buttons != buttons || result.video_valid != 1U ||
      result.audio_valid != 1U || result.cumulative_units != g_progress + 1U ||
      result.video_format != g_selected_profile.video_format ||
      result.video_width != g_selected_profile.video_width ||
      result.video_height != g_selected_profile.video_height ||
      result.video_stride_bytes !=
          g_selected_profile.min_video_stride_bytes ||
      result.video_extent_bytes !=
          g_selected_profile.min_video_stride_bytes *
              (size_t)g_selected_profile.video_height ||
      result.video_extent_bytes > sizeof(g_video) ||
      result.audio_encoding != g_selected_profile.audio_encoding ||
      result.audio_layout != g_selected_profile.audio_layout ||
      result.audio_rate_numerator !=
          g_selected_profile.audio_rate_numerator ||
      result.audio_rate_denominator !=
          g_selected_profile.audio_rate_denominator ||
      result.audio_channels != g_selected_profile.audio_channels ||
      result.audio_produced_samples == 0U ||
      result.audio_produced_samples >
          g_selected_profile.max_audio_samples_per_call ||
      result.audio_produced_samples > LFWEB_MAX_AUDIO_SAMPLES) {
    if (g_last_advance_status == LF_OK) {
      g_last_advance_status = LF_INVALID_ARGUMENT;
    }
    return (int)g_last_advance_status;
  }
  // The frozen PCM digest belongs to the generated fixture. Other valid media
  // produce content-dependent sound, so validate their generic profile bounds.
  if (g_profile_index == LFWEB_PAL_PROFILE_INDEX &&
      g_progress < LF_MUHTARI_PAL_ORACLE_FRAME_COUNT &&
      result.audio_produced_samples !=
          lf_muhtari_pal_oracle_sample_counts[g_progress]) {
    g_last_advance_status = LF_INVALID_ARGUMENT;
    return (int)g_last_advance_status;
  }
  if (g_loaded_generated_fixture != 0) {
    if (g_profile_index == LFWEB_NTSC_PROFILE_INDEX) {
      if (g_progress < LF_MUHTARI_ORACLE_FRAME_COUNT) {
        char digest[65];
        if (!lf_muhtari_oracle_pcm_matches(
                g_audio, result.audio_produced_samples, g_progress, digest)) {
          g_last_advance_status = LF_INVALID_ARGUMENT;
          return (int)g_last_advance_status;
        }
      } else if (result.audio_produced_samples != 800U &&
                 result.audio_produced_samples != 801U) {
        g_last_advance_status = LF_INVALID_ARGUMENT;
        return (int)g_last_advance_status;
      }
    } else if (g_profile_index == LFWEB_PAL_PROFILE_INDEX &&
               g_progress < LF_MUHTARI_PAL_ORACLE_FRAME_COUNT &&
               !lf_muhtari_pal_oracle_pcm_matches(
                   g_progress, g_audio, result.audio_produced_samples)) {
      g_last_advance_status = LF_INVALID_ARGUMENT;
      return (int)g_last_advance_status;
    }
    if ((g_profile_index == LFWEB_NTSC_PROFILE_INDEX &&
         g_progress < LF_MUHTARI_ORACLE_FRAME_COUNT) ||
        (g_profile_index == LFWEB_PAL_PROFILE_INDEX &&
         g_progress < LF_MUHTARI_PAL_ORACLE_FRAME_COUNT)) {
      g_audio_oracle_valid = 1;
    }
  }
  g_last_sampled_buttons = result.sampled_buttons;
  g_audio_samples = result.audio_produced_samples;
  g_progress = (size_t)result.cumulative_units;
  g_output_valid = 1;
  return (int)g_last_advance_status;
}

EMSCRIPTEN_KEEPALIVE int lfweb_set_input(uint32_t buttons) {
  lf_input input = {.struct_size = sizeof(input), .buttons = buttons};
  if (g_profile_validated == 0 || g_instance == NULL ||
      g_content_loaded == 0 ||
      (buttons & ~g_selected_profile.input_mask) != 0U) {
    return (int)LF_INVALID_ARGUMENT;
  }
  const lf_status status = lf_set_input(g_instance, &input);
  if (status == LF_OK) {
    g_input_transition_calls += 1U;
  }
  return (int)status;
}

EMSCRIPTEN_KEEPALIVE int lfweb_output_valid(void) { return g_output_valid; }
EMSCRIPTEN_KEEPALIVE int lfweb_audio_oracle_valid(void) {
  return g_audio_oracle_valid;
}
EMSCRIPTEN_KEEPALIVE int lfweb_content_loaded(void) { return g_content_loaded; }
EMSCRIPTEN_KEEPALIVE int lfweb_last_load_status(void) { return (int)g_last_load_status; }
EMSCRIPTEN_KEEPALIVE int lfweb_last_advance_status(void) { return (int)g_last_advance_status; }
EMSCRIPTEN_KEEPALIVE size_t lfweb_audio_sample_count(void) { return g_audio_samples; }
EMSCRIPTEN_KEEPALIVE size_t lfweb_last_audio_sample_count(void) {
  return g_last_audio_samples;
}
EMSCRIPTEN_KEEPALIVE int lfweb_loaded_generated_fixture(void) {
  return g_loaded_generated_fixture;
}
EMSCRIPTEN_KEEPALIVE size_t lfweb_progress(void) { return g_progress; }
EMSCRIPTEN_KEEPALIVE size_t lfweb_profile_query_count(void) { return g_profile_queries; }
EMSCRIPTEN_KEEPALIVE size_t lfweb_content_copy_count(void) { return g_content_copies; }
EMSCRIPTEN_KEEPALIVE size_t lfweb_load_call_count(void) { return g_load_calls; }
EMSCRIPTEN_KEEPALIVE size_t lfweb_advance_call_count(void) { return g_advance_calls; }
EMSCRIPTEN_KEEPALIVE size_t lfweb_instance_create_count(void) { return g_instance_creates; }
EMSCRIPTEN_KEEPALIVE size_t lfweb_destroy_call_count(void) { return g_destroy_calls; }
EMSCRIPTEN_KEEPALIVE size_t lfweb_media_copy_api_call_count(void) {
  return g_media_copy_api_calls;
}
EMSCRIPTEN_KEEPALIVE size_t lfweb_media_import_api_call_count(void) {
  return g_media_import_api_calls;
}
EMSCRIPTEN_KEEPALIVE size_t lfweb_input_transition_count(void) {
  return g_input_transition_calls;
}
EMSCRIPTEN_KEEPALIVE uint32_t lfweb_last_sampled_buttons(void) {
  return g_last_sampled_buttons;
}
EMSCRIPTEN_KEEPALIVE uintptr_t lfweb_video_buffer(void) { return (uintptr_t)g_video; }
EMSCRIPTEN_KEEPALIVE uintptr_t lfweb_audio_buffer(void) { return (uintptr_t)g_audio; }

EMSCRIPTEN_KEEPALIVE int lfweb_destroy(void) {
  if (g_instance != NULL) {
    g_destroy_calls += 1U;
    if (lf_destroy(&g_instance) != LF_OK || g_instance != NULL) {
      return 0;
    }
  }
  clear_profile_session_data();
  g_last_profile_status = LF_UNSUPPORTED;
  return 1;
}

int main(void) {
  return positive_identity() && mismatch_refused_before_content() ? 0 : 1;
}
