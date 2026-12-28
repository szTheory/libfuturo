/* SPDX-License-Identifier: Apache-2.0
 * Gives bridge.c the lf_* entry points it needs on top of the Glueyneo
 * provider's namespaced gn_lf_* calls.
 *
 * The provider header and libfuturo.h declare the same record names with
 * different layouts (lf_profile has no pixel aspect fields in the provider), so
 * they must never meet in one translation unit. This file is compiled twice:
 *   -DGLUEYNEO_SHIM_PROVIDER  against <glueyneo/gn_lf.h> only
 *   (no define)               against <libfuturo/libfuturo.h> only
 * The two objects share only the neutral declarations below.
 *
 * Persistence and save states are disabled: the bridge's media buffer is
 * smaller than the provider's extent, and neither has been qualified.
 */
#ifdef GLUEYNEO_SHIM_PROVIDER
#include <glueyneo/gn_lf.h>
#else
#include <libfuturo/libfuturo.h>
#endif

#include <stddef.h>
#include <stdint.h>
#include <string.h>

typedef struct glueyneo_shim_profile {
  const char *profile_id, *core_id, *build_id, *effective_configuration_id;
  uint32_t api_revision, behavior_revision, input_mask, max_work_units,
      max_guest_units, atomic_quantum_units, max_overshoot_units, time_unit,
      input_sampling, video_format, audio_encoding, audio_layout, video_width,
      video_height, video_bytes_per_pixel, audio_rate_numerator,
      audio_rate_denominator, audio_channels, frame_rate_numerator,
      frame_rate_denominator;
  size_t min_video_stride_bytes, max_audio_samples_per_call, media_extent_bytes,
      max_content_bytes;
} glueyneo_shim_profile;

#define SHIM_PROFILE_FIELDS(COPY)                                              \
  COPY(profile_id) COPY(core_id) COPY(build_id)                                \
  COPY(effective_configuration_id) COPY(api_revision) COPY(behavior_revision)  \
  COPY(input_mask) COPY(max_work_units) COPY(max_guest_units)                  \
  COPY(atomic_quantum_units) COPY(max_overshoot_units)                         \
  COPY(video_width) COPY(video_height) COPY(video_bytes_per_pixel)             \
  COPY(audio_rate_numerator) COPY(audio_rate_denominator)                      \
  COPY(audio_channels) COPY(frame_rate_numerator)                              \
  COPY(frame_rate_denominator) COPY(min_video_stride_bytes)                    \
  COPY(max_audio_samples_per_call) COPY(media_extent_bytes)                    \
  COPY(max_content_bytes)

/* Every other record crosses between the two objects by pointer, so its layout
 * must be identical on both sides. */
#define SHIM_AT(type, field) offsetof(type, field)
#define SHIM_LAYOUT                                                            \
  {sizeof(lf_create_options), sizeof(lf_input), SHIM_AT(lf_input, buttons),    \
   sizeof(lf_load_request), SHIM_AT(lf_load_request, content_data),            \
   SHIM_AT(lf_load_request, content_size_bytes),                               \
   SHIM_AT(lf_load_request, configuration_id), sizeof(lf_load_result),         \
   SHIM_AT(lf_load_result, loaded), sizeof(lf_run_request),                    \
   SHIM_AT(lf_run_request, work_units), SHIM_AT(lf_run_request, video_data),   \
   SHIM_AT(lf_run_request, video_stride_bytes),                                \
   SHIM_AT(lf_run_request, audio_data),                                        \
   SHIM_AT(lf_run_request, audio_capacity_samples), sizeof(lf_run_result),     \
   SHIM_AT(lf_run_result, video_valid), SHIM_AT(lf_run_result, audio_valid),   \
   SHIM_AT(lf_run_result, cumulative_core_ticks),                              \
   SHIM_AT(lf_run_result, stop_reason), SHIM_AT(lf_run_result, video_width),   \
   SHIM_AT(lf_run_result, video_stride_bytes),                                 \
   SHIM_AT(lf_run_result, audio_produced_samples)}
#define SHIM_LAYOUT_ENTRIES 23

extern const size_t glueyneo_shim_provider_layout[SHIM_LAYOUT_ENTRIES];
int glueyneo_shim_get_profile(const char *profile_id,
                              const char *configuration_id,
                              glueyneo_shim_profile *out);
int glueyneo_shim_create(const char *profile_id, const void *options,
                         void **out);
int glueyneo_shim_destroy(void **owned);
int glueyneo_shim_set_input(void *instance, const void *input);
int glueyneo_shim_load(void *instance, const void *request, void *out);
int glueyneo_shim_advance(void *instance, const void *request, void *out);

#ifdef GLUEYNEO_SHIM_PROVIDER

const size_t glueyneo_shim_provider_layout[SHIM_LAYOUT_ENTRIES] = SHIM_LAYOUT;

int glueyneo_shim_get_profile(const char *profile_id,
                              const char *configuration_id,
                              glueyneo_shim_profile *out) {
  lf_profile profile;
  lf_status status;
  memset(&profile, 0, sizeof(profile));
  profile.struct_size = sizeof(profile);
  status = gn_lf_get_profile(profile_id, configuration_id, &profile);
  if (status != LF_OK) {
    return (int)status;
  }
#define SHIM_COPY(field) out->field = profile.field;
  SHIM_PROFILE_FIELDS(SHIM_COPY)
#undef SHIM_COPY
  out->time_unit = (uint32_t)profile.time_unit;
  out->input_sampling = (uint32_t)profile.input_sampling;
  out->video_format = (uint32_t)profile.video_format;
  out->audio_encoding = (uint32_t)profile.audio_encoding;
  out->audio_layout = (uint32_t)profile.audio_layout;
  return LF_OK;
}

int glueyneo_shim_create(const char *profile_id, const void *options,
                         void **out) {
  lf_instance *instance = NULL;
  const lf_status status = gn_lf_create(profile_id, options, &instance);
  if (out != NULL) {
    *out = instance;
  }
  return (int)status;
}

/* The stock destroy refuses while the game has unsaved SRAM. With persistence
 * disabled there is nowhere to put it, so discard it or the next load fails. */
int glueyneo_shim_destroy(void **owned) {
  lf_instance *instance;
  gn_lf_lifecycle_result result;
  lf_status status;
  if (owned == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  instance = *owned;
  memset(&result, 0, sizeof(result));
  result.struct_size = sizeof(result);
  status = gn_lf_destroy_checked_v1(&instance, GN_LF_LIFECYCLE_ALLOW_DISCARD,
                                    1U, &result, sizeof(result), NULL, 0U);
  *owned = instance;
  return (int)status;
}

int glueyneo_shim_set_input(void *instance, const void *input) {
  return (int)gn_lf_set_input(instance, input);
}

int glueyneo_shim_load(void *instance, const void *request, void *out) {
  return (int)gn_lf_load(instance, request, out);
}

/* core_tick_time_unit stays at the provider's 4 (MVS 12 MHz master ticks),
 * which libfuturo.h does not name yet. bridge.c does not read it. */
int glueyneo_shim_advance(void *instance, const void *request, void *out) {
  return (int)gn_lf_advance(instance, request, out);
}

#else /* host side */

static int shim_layout_matches(void) {
  static const size_t host[SHIM_LAYOUT_ENTRIES] = SHIM_LAYOUT;
  return memcmp(host, glueyneo_shim_provider_layout, sizeof(host)) == 0;
}

lf_status lf_get_profile(const char *profile_id, const char *configuration_id,
                         lf_profile *out) {
  glueyneo_shim_profile profile;
  int status;
  if (out == NULL || out->struct_size != sizeof(*out)) {
    return LF_INVALID_ARGUMENT;
  }
  if (!shim_layout_matches()) {
    return LF_UNSUPPORTED;
  }
  status =
      glueyneo_shim_get_profile(profile_id, configuration_id, &profile);
  if (status != LF_OK) {
    return (lf_status)status;
  }
  /* Pixel aspect is not declared by the provider, so both fields stay zero. */
  memset(out, 0, sizeof(*out));
  out->struct_size = sizeof(*out);
#define SHIM_COPY(field) out->field = profile.field;
  SHIM_PROFILE_FIELDS(SHIM_COPY)
#undef SHIM_COPY
  out->time_unit = (lf_time_unit)profile.time_unit;
  out->input_sampling = (lf_input_sampling)profile.input_sampling;
  out->video_format = (lf_video_format)profile.video_format;
  out->audio_encoding = (lf_audio_encoding)profile.audio_encoding;
  out->audio_layout = (lf_audio_layout)profile.audio_layout;
  return LF_OK;
}

lf_status lf_create(const char *profile_id, const lf_create_options *options,
                    lf_instance **out) {
  void *instance = NULL;
  int status;
  if (out == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  status = glueyneo_shim_create(profile_id, options, &instance);
  *out = instance;
  return (lf_status)status;
}

lf_status lf_destroy(lf_instance **owned) {
  void *instance;
  int status;
  if (owned == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  instance = *owned;
  status = glueyneo_shim_destroy(&instance);
  *owned = instance;
  return (lf_status)status;
}

lf_status lf_set_input(lf_instance *instance, const lf_input *input) {
  return (lf_status)glueyneo_shim_set_input(instance, input);
}

lf_status lf_load(lf_instance *instance, const lf_load_request *request,
                  lf_load_result *out) {
  return (lf_status)glueyneo_shim_load(instance, request, out);
}

lf_status lf_advance(lf_instance *instance, const lf_run_request *request,
                     lf_run_result *out) {
  return (lf_status)glueyneo_shim_advance(instance, request, out);
}

lf_status lf_copy_media(lf_instance *instance, uint8_t *destination,
                        size_t capacity_bytes, lf_media_info *out) {
  (void)instance;
  (void)destination;
  (void)capacity_bytes;
  (void)out;
  return LF_UNSUPPORTED;
}

lf_status lf_import_media(lf_instance *instance, const char *identity,
                          const uint8_t *source, size_t extent_bytes) {
  (void)instance;
  (void)identity;
  (void)source;
  (void)extent_bytes;
  return LF_UNSUPPORTED;
}

lf_status lf_get_snapshot_size(lf_instance *instance, size_t *required_bytes) {
  (void)instance;
  (void)required_bytes;
  return LF_UNSUPPORTED;
}

lf_status lf_capture_snapshot(lf_instance *instance, uint8_t *destination,
                              size_t capacity_bytes) {
  (void)instance;
  (void)destination;
  (void)capacity_bytes;
  return LF_UNSUPPORTED;
}

lf_status lf_restore_snapshot(lf_instance *instance, const uint8_t *source,
                              size_t extent_bytes) {
  (void)instance;
  (void)source;
  (void)extent_bytes;
  return LF_UNSUPPORTED;
}

#endif
