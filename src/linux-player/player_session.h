/* SPDX-License-Identifier: Apache-2.0 */
#ifndef LIBFUTURO_PLAYER_SESSION_H
#define LIBFUTURO_PLAYER_SESSION_H

#include <libfuturo/libfuturo.h>

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef struct PlayerSession {
  lf_instance *instance;
  lf_profile profile;
  uint8_t *content;
  size_t content_size;
  uint8_t *video;
  int16_t *audio;
  lf_run_result result;
  bool dmg;
} PlayerSession;

/* Serialize every operation on a session from the SDL/player owner thread. */
/* Open one bounded local A78 or DMG image. The candidate must start zeroed;
   it is populated only after profile validation, create, load, and allocation
   all succeed. Error text is static and remains valid after return. */
bool player_session_open(PlayerSession *candidate, const char *path,
                         const char **error);

/* Reset a DMG session transactionally. Battery media is copied from the old
   instance and imported into the freshly loaded instance before replacement. */
bool player_session_reset(PlayerSession *session, const char **error);

/* Submit one logical input state and advance exactly one profile frame.
   DMG's valid zero-work halt wait is reported as success with actual_units 0. */
bool player_session_step(PlayerSession *session, uint32_t buttons);

/* Destroy the instance and release all session-owned memory. */
void player_session_close(PlayerSession *session);

#endif
