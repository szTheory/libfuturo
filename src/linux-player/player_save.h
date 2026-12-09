/* SPDX-License-Identifier: Apache-2.0 */
#ifndef LIBFUTURO_LINUX_PLAYER_SAVE_H
#define LIBFUTURO_LINUX_PLAYER_SAVE_H

#include "player_session.h"

#include <stdbool.h>
#include <stdint.h>

/* The selected record revision observed when the session opened. Keep this
 * value with a candidate session so a failed replacement cannot disturb the
 * currently active session's save baseline. */
typedef struct PlayerSave {
    bool baseline_bound;
    bool baseline_present;
    uint8_t identity_digest[32];
    uint8_t record_digest[32];
} PlayerSave;

/* Missing saves and sessions without battery media are successful no-ops.
 * Refused records leave `save` unchanged and report static feedback. */
bool player_save_restore(PlayerSave *save, const PlayerSession *session,
                         const char **error);

/* Commits only when the selected record still matches the revision captured
 * by restore. Writers use a nonblocking advisory lock so the UI never waits
 * for another player process. */
bool player_save_commit(PlayerSave *save, const PlayerSession *session,
                        const char **error);

#endif
