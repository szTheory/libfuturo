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

typedef enum lf_load_size_variant {
  LF_LOAD_SIZE_EXACT = 0,
  LF_LOAD_SIZE_ZERO,
  LF_LOAD_SIZE_SHORT,
  LF_LOAD_SIZE_LONG
} lf_load_size_variant;

typedef struct lf_load_case {
  const char *id;
  lf_status expected_status;
  uint8_t header[16];
  size_t actual_extent;
  const char *configuration_id;
  lf_load_request_variant request_variant;
  lf_load_size_variant request_size_variant;
  lf_load_result_variant result_variant;
  lf_load_size_variant result_size_variant;
  uint32_t content_pointer_null;
  uint32_t instance_null;
  uint32_t executable;
} lf_load_case;

#define LF_LOAD_ADMISSION_CASE_COUNT 66U
#define LF_LOAD_HEADER(...) {__VA_ARGS__}
#define LF_LOAD_CASE(id_value, status_value, header_value, extent_value,       \
                     config_value, request_fields, result_fields,             \
                     content_null_value, instance_null_value, ignored_value)  \
  {                                                                            \
    .id = id_value, .expected_status = status_value, .header = header_value,  \
    .actual_extent = extent_value, .configuration_id = config_value,          \
    request_fields, result_fields,                                            \
    .content_pointer_null = content_null_value,                               \
    .instance_null = instance_null_value, .executable = 0U                     \
  }

#define LF_B_HEADER                                                          \
  LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U, 0x00U, 0x00U,     \
                 0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U)
#define LF_Q_HEADER                                                          \
  LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U, 0x00U, 0x08U,     \
                 0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U)
#define LF_B_BYTES ((size_t)16U + (size_t)16U * 1024U + (size_t)8U * 1024U)
#define LF_T_BYTES ((size_t)16U + (size_t)512U + (size_t)16U * 1024U +       \
                    (size_t)8U * 1024U)
#define LF_REQUEST_OK .request_variant = LF_LOAD_REQUEST_VALID,                \
                      .request_size_variant = LF_LOAD_SIZE_EXACT
#define LF_REQUEST_NULL .request_variant = LF_LOAD_REQUEST_NULL,               \
                        .request_size_variant = LF_LOAD_SIZE_EXACT
#define LF_REQUEST_BAD_ZERO .request_variant = LF_LOAD_REQUEST_BAD_SIZE,       \
                            .request_size_variant = LF_LOAD_SIZE_ZERO
#define LF_REQUEST_BAD_SHORT .request_variant = LF_LOAD_REQUEST_BAD_SIZE,      \
                             .request_size_variant = LF_LOAD_SIZE_SHORT
#define LF_REQUEST_BAD_LONG .request_variant = LF_LOAD_REQUEST_BAD_SIZE,       \
                            .request_size_variant = LF_LOAD_SIZE_LONG
#define LF_RESULT_OK .result_variant = LF_LOAD_RESULT_VALID,                   \
                     .result_size_variant = LF_LOAD_SIZE_EXACT
#define LF_RESULT_NULL .result_variant = LF_LOAD_RESULT_NULL,                  \
                       .result_size_variant = LF_LOAD_SIZE_EXACT
#define LF_RESULT_BAD_ZERO .result_variant = LF_LOAD_RESULT_BAD_SIZE,          \
                           .result_size_variant = LF_LOAD_SIZE_ZERO
#define LF_RESULT_BAD_SHORT .result_variant = LF_LOAD_RESULT_BAD_SIZE,         \
                            .result_size_variant = LF_LOAD_SIZE_SHORT
#define LF_RESULT_BAD_LONG .result_variant = LF_LOAD_RESULT_BAD_SIZE,          \
                           .result_size_variant = LF_LOAD_SIZE_LONG

static const lf_load_case lf_load_tracer_h01_01 = {
    .id = "H01-01",
    .expected_status = LF_INVALID_ARGUMENT,
    .header = {0x4fU, 0x45U, 0x53U, 0x1aU, 0x02U, 0x01U, 0x12U},
    .actual_extent = (size_t)LF_NESTURBATOR_SAVE_FIXTURE_TOTAL_BYTES,
    .configuration_id = "nesturbator-default",
    .request_variant = LF_LOAD_REQUEST_VALID,
    .request_size_variant = LF_LOAD_SIZE_EXACT,
    .result_variant = LF_LOAD_RESULT_VALID,
    .result_size_variant = LF_LOAD_SIZE_EXACT,
    .content_pointer_null = 0U,
    .instance_null = 0U,
    .executable = 1U,
};

static const lf_load_case lf_load_admission_cases[] = {
    LF_LOAD_CASE("A01-01", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_NULL, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("A01-02", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_BAD_ZERO, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("A01-03", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_BAD_SHORT, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("A01-04", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_BAD_LONG, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("A02-01", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_OK, LF_RESULT_NULL, 0U, 0U, 0U),
    LF_LOAD_CASE("A02-02", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_OK, LF_RESULT_BAD_ZERO, 0U, 0U, 0U),
    LF_LOAD_CASE("A02-03", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_OK, LF_RESULT_BAD_SHORT, 0U, 0U, 0U),
    LF_LOAD_CASE("A02-04", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_OK, LF_RESULT_BAD_LONG, 0U, 0U, 0U),
    LF_LOAD_CASE("A03-01", LF_INVALID_ARGUMENT, LF_B_HEADER, 1U, NULL,
                 LF_REQUEST_OK, LF_RESULT_OK, 1U, 0U, 0U),
    LF_LOAD_CASE("A03-02", LF_INVALID_ARGUMENT, LF_B_HEADER, 0U, NULL,
                 LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("A03-03", LF_INVALID_ARGUMENT, LF_B_HEADER, 0U, NULL,
                 LF_REQUEST_OK, LF_RESULT_OK, 1U, 0U, 0U),
    LF_LOAD_CASE("A04-01", LF_UNSUPPORTED, LF_B_HEADER, LF_B_BYTES, "",
                 LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("A04-02", LF_UNSUPPORTED, LF_B_HEADER, LF_B_BYTES, "unknown",
                 LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("A04-03", LF_OK, LF_B_HEADER, LF_B_BYTES, NULL, LF_REQUEST_OK,
                 LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("A04-04", LF_OK, LF_B_HEADER, LF_B_BYTES,
                 "nesturbator-default", LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U,
                 0U),
    LF_LOAD_CASE("A05-01", LF_INVALID_ARGUMENT, LF_B_HEADER,
                 (size_t)67108863U, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U,
                 0U),
    LF_LOAD_CASE("A05-02", LF_INVALID_ARGUMENT, LF_B_HEADER,
                 (size_t)67108864U, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U,
                 0U),
    LF_LOAD_CASE("A05-03", LF_LIMIT_EXCEEDED, LF_B_HEADER,
                 (size_t)67108865U, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U,
                 0U),
    LF_LOAD_CASE("A06-01", LF_UNSUPPORTED, LF_B_HEADER,
                 (size_t)67108865U, "unknown", LF_REQUEST_OK, LF_RESULT_OK,
                 0U, 0U, 0U),
    LF_LOAD_CASE("A06-02", LF_INVALID_ARGUMENT, LF_B_HEADER,
                 (size_t)67108865U, NULL, LF_REQUEST_OK, LF_RESULT_OK, 1U,
                 0U, 0U),
    LF_LOAD_CASE("A06-03", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES,
                 "unknown", LF_REQUEST_BAD_ZERO, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("A06-04", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_BAD_ZERO, LF_RESULT_BAD_SHORT, 0U, 0U, 0U),
    LF_LOAD_CASE("A06-05", LF_INVALID_ARGUMENT, LF_B_HEADER, LF_B_BYTES, NULL,
                 LF_REQUEST_OK, LF_RESULT_OK, 0U, 1U, 0U),
    LF_LOAD_CASE("H01-01", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4fU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H01-02", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x44U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H01-03", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x52U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H01-04", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1bU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H02-01", LF_INVALID_ARGUMENT, LF_B_HEADER, 1U, NULL,
                 LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H02-02", LF_INVALID_ARGUMENT, LF_B_HEADER, 15U, NULL,
                 LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H02-03", LF_INVALID_ARGUMENT, LF_B_HEADER, 16U, NULL,
                 LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H03-01", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x04U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H03-02", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x0cU, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H03-03", LF_OK, LF_Q_HEADER, LF_B_BYTES, NULL, LF_REQUEST_OK,
                 LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H04-01", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x08U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H04-02", LF_OK,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x01U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H04-03", LF_OK,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x04U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_T_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H05-01", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x01U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H05-02", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x02U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H05-03", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x03U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H05-04", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x09U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H05-05", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x0aU, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H05-06", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x0bU, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H06-01", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x10U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H06-02", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x80U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H06-03", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x18U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H06-04", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x88U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H07-01", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x01U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H07-02", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x01U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H07-03", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x01U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H07-04", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H07-05", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x01U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H07-06", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x01U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H07-07", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x01U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H07-08", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x00U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x01U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-01", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x01U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-02", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x02U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-03", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x03U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-04", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0xffU, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-05", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x01U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-06", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0xffU, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-07", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x01U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-08", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0xffU, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-09", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x01U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H08-10", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x00U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0xffU),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H09-01", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x01U, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
    LF_LOAD_CASE("H09-02", LF_INVALID_ARGUMENT,
                 LF_LOAD_HEADER(0x4eU, 0x45U, 0x53U, 0x1aU, 0x01U, 0x01U,
                               0x00U, 0x08U, 0x0fU, 0x00U, 0x00U, 0x00U,
                               0x00U, 0x00U, 0x00U, 0x00U),
                 LF_B_BYTES, NULL, LF_REQUEST_OK, LF_RESULT_OK, 0U, 0U, 0U),
};

_Static_assert(sizeof(lf_load_admission_cases) /
                       sizeof(lf_load_admission_cases[0]) ==
                   LF_LOAD_ADMISSION_CASE_COUNT,
               "A/H matrix must contain exactly 66 fixed cases");

#undef LF_RESULT_OK
#undef LF_RESULT_BAD_LONG
#undef LF_RESULT_BAD_SHORT
#undef LF_RESULT_BAD_ZERO
#undef LF_RESULT_NULL
#undef LF_REQUEST_OK
#undef LF_REQUEST_BAD_LONG
#undef LF_REQUEST_BAD_SHORT
#undef LF_REQUEST_BAD_ZERO
#undef LF_REQUEST_NULL
#undef LF_T_BYTES
#undef LF_B_BYTES
#undef LF_Q_HEADER
#undef LF_B_HEADER
#undef LF_LOAD_CASE
#undef LF_LOAD_HEADER

#endif
