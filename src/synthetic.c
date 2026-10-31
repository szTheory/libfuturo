#include <libfuturo/libfuturo.h>

struct lf_instance {
  unsigned char unused;
};

lf_status lf_get_profile(const char *profile_id, lf_profile *out) {
  (void)profile_id;
  (void)out;
  return LF_INVALID_ARGUMENT;
}

lf_status lf_get_capability(const char *profile_id, lf_capability capability,
                            uint32_t *supported) {
  (void)profile_id;
  (void)capability;
  (void)supported;
  return LF_INVALID_ARGUMENT;
}

lf_status lf_create(const char *profile_id, const lf_create_options *options,
                    lf_instance **out) {
  (void)profile_id;
  (void)options;
  if (out != NULL) {
    *out = NULL;
  }
  return LF_INVALID_ARGUMENT;
}

lf_status lf_destroy(lf_instance **owned) {
  if (owned == NULL) {
    return LF_INVALID_ARGUMENT;
  }
  if (*owned != NULL) {
    *owned = NULL;
  }
  return LF_OK;
}

lf_status lf_set_input(lf_instance *instance, const lf_input *input) {
  (void)instance;
  (void)input;
  return LF_INVALID_ARGUMENT;
}

lf_status lf_advance(lf_instance *instance, const lf_run_request *request,
                     lf_run_result *out) {
  (void)instance;
  (void)request;
  (void)out;
  return LF_INVALID_ARGUMENT;
}

lf_status lf_copy_media(lf_instance *instance, uint8_t *destination,
                        size_t capacity_bytes, lf_media_info *out) {
  (void)instance;
  (void)destination;
  (void)capacity_bytes;
  (void)out;
  return LF_INVALID_ARGUMENT;
}
