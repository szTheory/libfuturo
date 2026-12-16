#ifndef LIBFUTURO_TWENTYSIXHUNDO_ADAPTER_H
#define LIBFUTURO_TWENTYSIXHUNDO_ADAPTER_H

#include <libfuturo/libfuturo.h>

#ifdef __cplusplus
extern "C" {
#endif

#define LF_TWENTYSIXHUNDO_PROFILE_ID "twentysixhundo-ntsc-v1"
#define LF_TWENTYSIXHUNDO_CONFIGURATION_ID "twentysixhundo-ntsc-f8-v1"
#define LF_TWENTYSIXHUNDO_INPUT_FIRE UINT32_C(0x00000001)
#define LF_TWENTYSIXHUNDO_INPUT_UP UINT32_C(0x00000010)
#define LF_TWENTYSIXHUNDO_INPUT_DOWN UINT32_C(0x00000020)
#define LF_TWENTYSIXHUNDO_INPUT_LEFT UINT32_C(0x00000040)
#define LF_TWENTYSIXHUNDO_INPUT_RIGHT UINT32_C(0x00000080)
#define LF_TWENTYSIXHUNDO_INPUT_MASK UINT32_C(0x000000F1)

typedef struct lf_twentysixhundo_state lf_twentysixhundo_state;

lf_status lf_twentysixhundo_query_profile(const char *profile_id,
                                          const char *configuration_id,
                                          lf_profile *out);
lf_status lf_twentysixhundo_capability(const char *profile_id,
                                       const char *configuration_id,
                                       lf_capability capability,
                                       uint32_t *supported);
lf_status lf_twentysixhundo_create(const char *profile_id,
                                   lf_allocate_fn allocate,
                                   lf_deallocate_fn deallocate,
                                   void *allocator_context,
                                   lf_twentysixhundo_state **out);
void lf_twentysixhundo_destroy(lf_twentysixhundo_state **owned);
lf_status lf_twentysixhundo_load(lf_twentysixhundo_state *state,
                                 const lf_load_request *request,
                                 lf_load_result *out);
lf_status lf_twentysixhundo_set_input(lf_twentysixhundo_state *state,
                                      const lf_input *input);
lf_status lf_twentysixhundo_advance(lf_twentysixhundo_state *state,
                                    const lf_run_request *request,
                                    lf_run_result *out);

#ifdef __cplusplus
}
#endif

#endif
