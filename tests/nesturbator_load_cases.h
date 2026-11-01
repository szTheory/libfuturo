#ifndef LIBFUTURO_TESTS_NESTURBATOR_LOAD_CASES_H
#define LIBFUTURO_TESTS_NESTURBATOR_LOAD_CASES_H

#include <stddef.h>
#include <stdint.h>

#include <libfuturo/libfuturo.h>

#include "nesturbator_save_fixture.h"

typedef enum lf_load_request_variant {
  LF_LOAD_REQUEST_VALID = 0,
  LF_LOAD_REQUEST_NULL,
  LF_LOAD_REQUEST_BAD_SIZE
} lf_load_request_variant;

typedef enum lf_load_result_variant {
  LF_LOAD_RESULT_VALID = 0,
  LF_LOAD_RESULT_NULL,
  LF_LOAD_RESULT_BAD_SIZE
} lf_load_result_variant;

typedef struct lf_load_case {
  const char *id;
  lf_status expected_status;
  uint8_t header[16];
  size_t actual_extent;
  const char *configuration_id;
  lf_load_request_variant request_variant;
  lf_load_result_variant result_variant;
  uint32_t executable;
} lf_load_case;

static const lf_load_case lf_load_tracer_h01_01 = {
    .id = "H01-01",
    .expected_status = LF_INVALID_ARGUMENT,
    .header = {0x4fU, 0x45U, 0x53U, 0x1aU, 0x02U, 0x01U, 0x12U},
    .actual_extent = (size_t)LF_NESTURBATOR_SAVE_FIXTURE_TOTAL_BYTES,
    .configuration_id = "nesturbator-default",
    .request_variant = LF_LOAD_REQUEST_VALID,
    .result_variant = LF_LOAD_RESULT_VALID,
    .executable = 1U,
};

#endif
