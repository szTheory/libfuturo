/* SPDX-License-Identifier: Apache-2.0 */
/* The dummy-driver route invokes the same player commands as the event loop.
 * Native window-manager and portal coverage lives in the desktop route. */
#define main player_entry
#include "main.c"
#undef main

#include <signal.h>
#include <sys/resource.h>

static void require(bool condition, const char *message)
{
    if (!condition) {
        fprintf(stderr, "player test: %s\n", message);
        exit(1);
    }
}

static void advance(Player *player)
{
    player->frame_due = 0;
    require(tick(player) && !player->failed, "production frame failed");
}

static void input(Player *player, SDL_Scancode key, bool pressed, SDL_Keymod modifiers)
{
    const SDL_KeyboardEvent event = {.scancode = key, .down = pressed, .mod = modifiers};
    require(handle_key(player, &event), "unexpected quit");
}

static void exercise_profiles(Player *player, const char *a78, const char *dmg)
{
    open_game(player, a78);
    require(player->session.instance && !player->session.dmg, "A78 did not load");
    require(player->audio != NULL, "A78 audio did not start");
    input(player, SDL_SCANCODE_X, true, SDL_KMOD_NONE);
    advance(player);
    require(player->session.result.sampled_buttons == 2 &&
            player->session.result.video_width == 320 &&
            player->session.result.video_height == 242 &&
            player->session.result.audio_channels == 1,
            "A78 input, video or PCM format mismatch");
    const int16_t backlog[4800] = {0};
    require(SDL_PauseAudioStreamDevice(player->audio) &&
            SDL_PutAudioStreamData(player->audio, backlog, sizeof(backlog)),
            "could not arrange a bounded-queue overflow");
    submit_audio(player);
    require(player->audio_lag && strstr(SDL_GetWindowTitle(player->window), "Audio interrupted"),
            "audio interruption was not visible");
    require(SDL_ClearAudioStream(player->audio), "could not clear the test backlog");
    submit_audio(player);
    require(!player->audio_lag, "audio interruption did not clear after recovery");
    sync_audio(player);
    const lf_instance *original = player->session.instance;
    picker.pending = true;
    const char *const canceled[] = {NULL};
    file_picked(NULL, canceled, 0);
    require(receive_picker(player) && player->session.instance == original,
            "cancel replaced the current game");
    const SDL_Event focus_lost = {.type = SDL_EVENT_WINDOW_FOCUS_LOST};
    bool redraw = false;
    require(handle_event(player, &focus_lost, &redraw), "focus loss stopped the loop");
    advance(player);
    require(!player->session.result.sampled_buttons, "focus loss retained a held input");

    input(player, SDL_SCANCODE_Z, true, SDL_KMOD_NONE);
    input(player, SDL_SCANCODE_SPACE, true, SDL_KMOD_NONE);
    input(player, SDL_SCANCODE_Z, false, SDL_KMOD_NONE);
    advance(player);
    require(player->session.result.sampled_buttons == 1, "releasing Z cleared held Space");
    input(player, SDL_SCANCODE_SPACE, false, SDL_KMOD_NONE);
    open_game(player, "/dev/null");
    require(player->session.instance == original && player->message,
            "invalid replacement displaced the active game");
    input(player, SDL_SCANCODE_P, true, SDL_KMOD_NONE);
    player->frame_due = 0;
    require(!tick(player), "paused game advanced");
    input(player, SDL_SCANCODE_M, true, SDL_KMOD_NONE);
    require(player->muted, "mute did not take effect");
    input(player, SDL_SCANCODE_P, true, SDL_KMOD_NONE);
    input(player, SDL_SCANCODE_X, false, SDL_KMOD_NONE);
    input(player, SDL_SCANCODE_F5, true, SDL_KMOD_NONE);
    advance(player);
    require(player->session.result.sampled_buttons == LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET,
            "A78 reset pulse was not sampled");
    advance(player);
    require(player->session.result.sampled_buttons == 0, "A78 reset did not release");
    input(player, SDL_SCANCODE_M, true, SDL_KMOD_NONE);

    char *selection = strdup(dmg);
    require(selection != NULL, "could not allocate picker path");
    const char *const accepted[] = {selection, NULL};
    picker.pending = true;
    file_picked(NULL, accepted, 0);
    memset(selection, 'x', strlen(selection));
    free(selection);
    require(receive_picker(player), "picker callback result was not delivered");
    require(player->session.instance && player->session.dmg && !player->message,
            "DMG replacement did not load");
    require(player->audio != NULL, "DMG audio did not start");
    input(player, SDL_SCANCODE_RETURN, true, SDL_KMOD_NONE);
    input(player, SDL_SCANCODE_LSHIFT, true, SDL_KMOD_LSHIFT);
    advance(player);
    require(player->session.result.sampled_buttons == 12 &&
            player->session.result.video_width == 160 &&
            player->session.result.video_height == 144 &&
            player->session.result.audio_channels == 2,
            "DMG input, video or PCM format mismatch");
    input(player, SDL_SCANCODE_W, true, SDL_KMOD_CTRL);
    require(!player->session.instance && !player->audio && !player->buttons,
            "close did not retire the active game");
}

static void expect_battery(const Player *player, uint8_t progress)
{
    uint8_t data[8192];
    lf_media_info info = {.struct_size = sizeof(info)};
    require(lf_copy_media(player->session.instance, data, sizeof(data), &info) == LF_OK &&
            info.extent_bytes == sizeof(data) && info.identity &&
            strcmp(info.identity, "gabbaboy-dmg-mbc1-battery-v1") == 0,
            "could not copy the generated fixture's battery RAM");
    require(data[0] == progress, "unexpected battery progress byte");
    for (size_t offset = 1; offset < sizeof(data); ++offset)
        require(data[offset] == UINT8_MAX, "unexpected byte in untouched battery RAM");
}

static void exercise_battery(Player *player, const char *mode, const char *path)
{
    if (strcmp(mode, "inspect") == 0) {
        const char *error = NULL;
        require(player_session_open(&player->session, path, &error) &&
                player_save_restore(&player->save, &player->session, &error),
                "fresh process could not restore");
        require(player->session.result.cumulative_units == 0, "restore advanced guest time");
        expect_battery(player, 1);
        return;
    }
    open_game(player, path);
    if (strcmp(mode, "refuse") == 0) {
        require(!player->session.instance && player->message, "damaged or wrong save loaded");
        return;
    }
    require(player->session.instance && player->session.dmg && !player->message,
            "battery fixture did not load");
    if (strcmp(mode, "seed") == 0) {
        advance(player);
        expect_battery(player, 1);
    } else {
        expect_battery(player, 2);
        if (strcmp(mode, "stale") == 0) {
            PlayerSession stale_session = {0};
            PlayerSave stale_save = {0};
            const char *error = NULL;
            require(player_session_open(&stale_session, path, &error) &&
                    player_save_restore(&stale_save, &stale_session, &error),
                    "could not bind a concurrent save baseline");
            require(save_game(player), "newer session could not save");
            require(player_session_step(&stale_session, 0) &&
                    player_session_step(&stale_session, 0) &&
                    !player_save_commit(&stale_save, &stale_session, &error) && error,
                    "older session overwrote the newer save");
            player_session_close(&stale_session);
            return;
        }
        reset_game(player);
        require(!player->message && player->session.result.cumulative_units == 0,
                "DMG reset did not restart guest time");
        expect_battery(player, 2);
    }
    if (strcmp(mode, "write-failure") == 0) {
        const struct rlimit limit = {.rlim_cur = 1, .rlim_max = 1};
        require(signal(SIGXFSZ, SIG_IGN) != SIG_ERR &&
                setrlimit(RLIMIT_FSIZE, &limit) == 0, "could not inject a short staging write");
        require(!save_game(player) && player->message, "blocked save update unexpectedly succeeded");
    } else {
        require(save_game(player), "could not commit generated battery fixture");
    }
}

int main(int argc, char **argv)
{
    require(argc == 3 || (argc == 4 && strcmp(argv[1], "profiles") == 0),
            "usage: player_test profiles A78 DMG | seed/continue/inspect/refuse/stale/write-failure DMG");
    require(SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO), "could not initialize dummy SDL drivers");
    static Player player;
    player.window = SDL_CreateWindow("Player tests", 640, 484, SDL_WINDOW_HIDDEN);
    require(player.window != NULL, "could not create dummy window");
    player.renderer = SDL_CreateRenderer(player.window, "software");
    require(player.renderer != NULL, "could not create software renderer");
    if (argc == 4)
        exercise_profiles(&player, argv[2], argv[3]);
    else
        exercise_battery(&player, argv[1], argv[2]);
    close_game(&player);
    SDL_DestroyRenderer(player.renderer);
    SDL_DestroyWindow(player.window);
    SDL_Quit();
    printf("player %s: passed\n", argv[1]);
    return 0;
}
