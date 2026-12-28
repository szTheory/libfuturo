#ifndef LIBFUTURO_INTERNAL_H
#define LIBFUTURO_INTERNAL_H

#include <libfuturo/libfuturo.h>

typedef struct lf_muhtari_state lf_muhtari_state;

#if defined(LF_HAS_GABBABOY)
typedef struct lf_gabbaboy_state lf_gabbaboy_state;
#endif

#if defined(LF_HAS_COGMASTER)
typedef struct lf_cogmaster_state lf_cogmaster_state;
#endif

#if defined(LF_HAS_GENEWHIP)
typedef struct lf_genewhip_state lf_genewhip_state;
#endif

typedef enum lf_muhtari_profile {
  LF_MUHTARI_PROFILE_NTSC = 0,
  LF_MUHTARI_PROFILE_PAL = 1
} lf_muhtari_profile;

#if !defined(LF_WEB_BUILD) || defined(LF_HAS_NESTURBATOR)
typedef struct lf_nesturbator_state lf_nesturbator_state;
#endif

typedef enum lf_muhtari_configuration {
  LF_MUHTARI_CONFIGURATION_JOYSTICK_DEFAULT = 0,
  LF_MUHTARI_CONFIGURATION_BATTERY_DIAGNOSTIC = 1,
  LF_MUHTARI_CONFIGURATION_PAL_JOYSTICK_DEFAULT = 2,
  /* API 8 NTSC only: two-button ProLine pads and the console switches. */
  LF_MUHTARI_CONFIGURATION_PROLINE = 3,
  /* API 8 play configurations: automatic ports and all console switches. */
  LF_MUHTARI_CONFIGURATION_PLAY = 4,
  LF_MUHTARI_CONFIGURATION_PLAY_SAVEKEY = 5
} lf_muhtari_configuration;

#if !defined(LF_WEB_BUILD) || defined(LF_HAS_NESTURBATOR)
lf_status lf_nesturbator_query_profile(const char *profile_id, lf_profile *out);
lf_status lf_nesturbator_create(const char *profile_id,
                                lf_allocate_fn allocate,
                                lf_deallocate_fn deallocate,
                                void *allocator_context,
                                lf_nesturbator_state **out);
void lf_nesturbator_destroy(lf_nesturbator_state **owned);
lf_status lf_nesturbator_load(lf_nesturbator_state *state,
                              const lf_load_request *request,
                              lf_load_result *out);
lf_status lf_nesturbator_set_input(lf_nesturbator_state *state,
                                   const lf_input *input);
lf_status lf_nesturbator_advance(lf_nesturbator_state *state,
                                 const lf_run_request *request,
                                 lf_run_result *out);
lf_status lf_nesturbator_copy_media(lf_nesturbator_state *state,
                                    uint8_t *destination,
                                    size_t capacity_bytes,
                                    lf_media_info *out);
lf_status lf_nesturbator_import_media(lf_nesturbator_state *state,
                                      const char *identity,
                                      const uint8_t *source,
                                      size_t extent_bytes);
lf_status lf_nesturbator_get_snapshot_size(lf_nesturbator_state *state,
                                            size_t *required_bytes);
lf_status lf_nesturbator_capture_snapshot(lf_nesturbator_state *state,
                                           uint8_t *destination,
                                           size_t capacity_bytes);
lf_status lf_nesturbator_restore_snapshot(lf_nesturbator_state *state,
                                           const uint8_t *source,
                                           size_t extent_bytes);
#endif

#if defined(LF_NESTURBATOR_TESTING)
lf_status lf_nesturbator_set_load_epoch_for_testing(
    lf_nesturbator_state *state, uint64_t load_epoch);
lf_status lf_nesturbator_get_restore_attempts_for_testing(
    const lf_nesturbator_state *state, uint64_t *attempts);
lf_status lf_test_set_nesturbator_load_epoch(lf_instance *instance,
                                              uint64_t load_epoch);
lf_status lf_test_get_nesturbator_restore_attempts(
    const lf_instance *instance, uint64_t *attempts);
#endif

lf_status lf_muhtari_resolve_configuration(
    lf_muhtari_profile profile, const char *configuration_id,
    lf_muhtari_configuration *out);
lf_status lf_muhtari_query_profile(lf_muhtari_profile profile,
                                   const char *configuration_id,
                                   lf_profile *out);
lf_status lf_muhtari_create(lf_allocate_fn allocate,
                            lf_deallocate_fn deallocate,
                            void *allocator_context,
                            lf_muhtari_state **out);
lf_status lf_muhtari_create_for_profile(lf_muhtari_profile profile,
                                        lf_allocate_fn allocate,
                                        lf_deallocate_fn deallocate,
                                        void *allocator_context,
                                        lf_muhtari_state **out);
void lf_muhtari_destroy(lf_muhtari_state **owned);
lf_status lf_muhtari_load(lf_muhtari_state *state,
                          const lf_load_request *request,
                          lf_load_result *out);
lf_status lf_muhtari_set_input(lf_muhtari_state *state,
                               const lf_input *input);
lf_status lf_muhtari_advance(lf_muhtari_state *state,
                             const lf_run_request *request,
                             lf_run_result *out);
lf_status lf_muhtari_copy_media(lf_muhtari_state *state,
                                uint8_t *destination,
                                size_t capacity_bytes, lf_media_info *out);
lf_status lf_muhtari_import_media(lf_muhtari_state *state,
                                  const char *identity,
                                  const uint8_t *source,
                                  size_t extent_bytes);

#if defined(LF_HAS_GABBABOY)
lf_status lf_gabbaboy_query_profile(const char *profile_id,
                                    const char *configuration_id,
                                    lf_profile *out);
lf_status lf_gabbaboy_validate_configuration(const char *profile_id,
                                             const char *configuration_id);
lf_status lf_gabbaboy_create(const char *profile_id,
                             lf_allocate_fn allocate,
                             lf_deallocate_fn deallocate,
                             void *allocator_context,
                             lf_gabbaboy_state **out);
void lf_gabbaboy_destroy(lf_gabbaboy_state **owned);
lf_status lf_gabbaboy_load(lf_gabbaboy_state *state,
                           const lf_load_request *request,
                           lf_load_result *out);
lf_status lf_gabbaboy_set_input(lf_gabbaboy_state *state,
                                const lf_input *input);
lf_status lf_gabbaboy_advance(lf_gabbaboy_state *state,
                              const lf_run_request *request,
                              lf_run_result *out);
lf_status lf_gabbaboy_copy_media(lf_gabbaboy_state *state,
                                 uint8_t *destination,
                                 size_t capacity_bytes,
                                 lf_media_info *out);
#ifdef LF_WEB_BUILD
lf_status lf_gabbaboy_catch_up(lf_gabbaboy_state *state, uint32_t seconds);
#endif
lf_status lf_gabbaboy_import_media(lf_gabbaboy_state *state,
                                   const char *identity,
                                   const uint8_t *source,
                                   size_t extent_bytes);
lf_status lf_gabbaboy_get_snapshot_size(lf_gabbaboy_state *state,
                                        size_t *required_bytes);
lf_status lf_gabbaboy_capture_snapshot(lf_gabbaboy_state *state,
                                       uint8_t *destination,
                                       size_t capacity_bytes);
lf_status lf_gabbaboy_restore_snapshot(lf_gabbaboy_state *state,
                                       const uint8_t *source,
                                       size_t extent_bytes);
#if defined(LF_GABBABOY_TESTING)
void lf_gabbaboy_set_cumulative_frames_for_testing(
    lf_gabbaboy_state *state, uint64_t cumulative_frames);
lf_status lf_test_set_gabbaboy_cumulative_frames(
    lf_instance *instance, uint64_t cumulative_frames);
#endif
#endif

#if defined(LF_HAS_COGMASTER)
lf_status lf_cogmaster_validate_configuration(const char *profile_id,
                                               const char *configuration_id);
lf_status lf_cogmaster_query_profile(const char *profile_id,
                                     const char *configuration_id,
                                     lf_profile *out);
lf_status lf_cogmaster_create(const char *profile_id,
                              lf_allocate_fn allocate,
                              lf_deallocate_fn deallocate,
                              void *allocator_context,
                              lf_cogmaster_state **out);
void lf_cogmaster_destroy(lf_cogmaster_state **owned);
lf_status lf_cogmaster_load(lf_cogmaster_state *state,
                            const lf_load_request *request,
                            lf_load_result *out);
lf_status lf_cogmaster_set_input(lf_cogmaster_state *state,
                                 const lf_input *input);
lf_status lf_cogmaster_advance(lf_cogmaster_state *state,
                               const lf_run_request *request,
                               lf_run_result *out);
lf_status lf_cogmaster_copy_media(lf_cogmaster_state *state,
                                  uint8_t *destination,
                                  size_t capacity_bytes,
                                  lf_media_info *out);
lf_status lf_cogmaster_import_media(lf_cogmaster_state *state,
                                    const char *identity,
                                    const uint8_t *source,
                                    size_t extent_bytes);
#ifdef LF_WEB_BUILD
lf_status lf_cogmaster_snapshot_size(lf_cogmaster_state *state, size_t *size);
lf_status lf_cogmaster_capture_snapshot(lf_cogmaster_state *state, uint8_t *data, size_t capacity);
lf_status lf_cogmaster_restore_snapshot(lf_cogmaster_state *state, const uint8_t *data, size_t length);
#endif
#endif

#if defined(LF_HAS_GENEWHIP)
lf_status lf_genewhip_query_profile(const char *profile_id,
                                    const char *configuration_id,
                                    lf_profile *out);
lf_status lf_genewhip_capability(const char *profile_id,
                                 const char *configuration_id,
                                 lf_capability capability,
                                 uint32_t *supported);
lf_status lf_genewhip_create(lf_allocate_fn allocate,
                             lf_deallocate_fn deallocate,
                             void *allocator_context,
                             lf_genewhip_state **out);
void lf_genewhip_destroy(lf_genewhip_state **owned);
lf_status lf_genewhip_load(lf_genewhip_state *state,
                           const lf_load_request *request,
                           lf_load_result *out);
lf_status lf_genewhip_set_input(lf_genewhip_state *state,
                                const lf_input *input);
lf_status lf_genewhip_advance(lf_genewhip_state *state,
                              const lf_run_request *request,
                              lf_run_result *out);
lf_status lf_genewhip_copy_media(lf_genewhip_state *state,
                                 uint8_t *destination,
                                 size_t capacity_bytes, lf_media_info *out);
lf_status lf_genewhip_import_media(lf_genewhip_state *state,
                                   const char *identity,
                                   const uint8_t *source,
                                   size_t extent_bytes);
#ifdef LF_WEB_BUILD
lf_status lf_genewhip_snapshot_size(lf_genewhip_state *state, size_t *size);
lf_status lf_genewhip_capture_snapshot(lf_genewhip_state *state, uint8_t *data, size_t capacity);
lf_status lf_genewhip_restore_snapshot(lf_genewhip_state *state, const uint8_t *data, size_t length);
#endif
#if defined(LF_GENEWHIP_TEST_OUTPUT_FAULTS)
enum {
  LF_GENEWHIP_TEST_FAULT_NONE = 0U,
  LF_GENEWHIP_TEST_FAULT_MISSING_VIDEO = 1U,
  LF_GENEWHIP_TEST_FAULT_DROPPED_VIDEO = 2U,
  LF_GENEWHIP_TEST_FAULT_MISSING_AUDIO = 3U,
  LF_GENEWHIP_TEST_FAULT_LOST_AUDIO = 4U
};
void lf_genewhip_set_output_fault_for_testing(lf_genewhip_state *state,
                                               uint32_t fault,
                                               uint32_t after_fields);
#endif
#endif
#if defined(LF_MUHTARI_API_REVISION) && LF_MUHTARI_API_REVISION == 8
lf_status lf_muhtari_get_snapshot_size(lf_muhtari_state *state,
                                       size_t *required_bytes);
lf_status lf_muhtari_capture_snapshot(lf_muhtari_state *state,
                                       uint8_t *destination,
                                       size_t capacity_bytes);
lf_status lf_muhtari_restore_snapshot(lf_muhtari_state *state,
                                       const uint8_t *source,
                                       size_t extent_bytes);
#endif

#endif
