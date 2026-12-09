#ifndef LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_WEB_FIXTURE_H
#define LIBFUTURO_TESTS_INSTALLED_CONSUMER_MUHTARI_WEB_FIXTURE_H

#include "muhtari_fixture.h"
#include "muhtari_two_button_fixture.h"

#define LF_MUHTARI_WEB_FIXTURE_ID "generated-muhtari-a78-api7-v1"
#define LF_MUHTARI_WEB_FIXTURE_SHA256 \
  "783bcf1c6dd15433451c4d05f03bf8b7cd4d1923fb24cc50ee80548a5a904256"

static inline size_t lf_build_muhtari_web_fixture(uint8_t *destination,
                                                   size_t capacity) {
  return lf_build_muhtari_fixture(destination, capacity);
}

#endif
