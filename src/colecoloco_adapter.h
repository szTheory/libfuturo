#ifndef LIBFUTURO_COLECOLOCO_ADAPTER_H
#define LIBFUTURO_COLECOLOCO_ADAPTER_H

#include <libfuturo/libfuturo.h>

#define LF_COLECO_PROFILE_ID "colecoloco-ntsc-v1"
#define LF_COLECO_CONFIGURATION_ID "colecoloco-ntsc-flat-firmware-v1"
#define LF_COLECO_FIRMWARE_BYTES 8192U
#define LF_COLECO_MAX_CART_BYTES 32768U
#define LF_COLECO_BUNDLE_HEADER_BYTES 12U
#define LF_COLECO_MAX_CONTENT_BYTES \
  (LF_COLECO_BUNDLE_HEADER_BYTES + LF_COLECO_FIRMWARE_BYTES + LF_COLECO_MAX_CART_BYTES)

static inline int lf_coleco_cart_size_supported(size_t size) {
  return size == 8192U || size == 16384U || size == 24576U || size == 32768U;
}

typedef struct lf_colecoloco_state lf_colecoloco_state;
lf_status lf_colecoloco_query_profile(const char *, const char *, lf_profile *);
lf_status lf_colecoloco_capability(const char *, const char *, lf_capability,
                                  uint32_t *);
lf_status lf_colecoloco_create(lf_colecoloco_state **);
void lf_colecoloco_destroy(lf_colecoloco_state **);
lf_status lf_colecoloco_load(lf_colecoloco_state *, const lf_load_request *,
                            lf_load_result *);
lf_status lf_colecoloco_set_input(lf_colecoloco_state *, const lf_input *);
lf_status lf_colecoloco_advance(lf_colecoloco_state *, const lf_run_request *,
                               lf_run_result *);

#endif
