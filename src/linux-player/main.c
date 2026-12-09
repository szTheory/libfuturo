/* SPDX-License-Identifier: Apache-2.0 */
#define _POSIX_C_SOURCE 200809L

#include "player_session.h"
#include "player_palette.h"
#include "player_save.h"

#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { max_pixels = 320 * 242, audio_queue_ms = 80 };
static const Uint64 nanoseconds_per_second = 1000000000;

typedef struct {
    PlayerSession session;
    PlayerSave save;
    SDL_Window *window;
    SDL_Renderer *renderer;
    SDL_Texture *texture;
    SDL_AudioStream *audio;
    Uint32 pixels[max_pixels];
    Uint32 buttons, pulses;
    Uint32 held[SDL_SCANCODE_COUNT];
    Uint64 frame_due, frame_remainder;
    bool paused, muted, failed, help, frame_visible, has_run, audio_lag;
    const char *message;
} Player;

/* SDL can complete an open after the window has begun teardown. This mailbox
 * stays valid for the lifetime of the process and never points into Player. */
static struct {
    pthread_mutex_t mutex;
    bool pending, ready, closing, failed;
    char *path;
} picker = { .mutex = PTHREAD_MUTEX_INITIALIZER };

static void clear_inputs(Player *player)
{
    player->buttons = player->pulses = 0;
    memset(player->held, 0, sizeof(player->held));
}

static void SDLCALL file_picked(void *unused, const char *const *files, int filter)
{
    (void)unused;
    (void)filter;
    pthread_mutex_lock(&picker.mutex);
    if (!picker.closing && picker.pending && !picker.ready) {
        if (files && files[0] && strnlen(files[0], 4096) < 4096)
            picker.path = strdup(files[0]);
        picker.failed = !files || (files[0] && !picker.path);
        picker.ready = true;
    }
    pthread_mutex_unlock(&picker.mutex);
}

static void open_picker(Player *player)
{
    pthread_mutex_lock(&picker.mutex);
    const bool available = !picker.pending;
    if (available)
        picker.pending = true;
    pthread_mutex_unlock(&picker.mutex);
    if (available) {
        clear_inputs(player);
        SDL_ShowOpenFileDialog(file_picked, NULL, player->window, NULL, 0, NULL, false);
    }
}

static void update_title(Player *player)
{
    const bool loaded = player->session.instance != NULL;
    const char *profile = loaded ? (player->session.dmg ? "Game Boy" : "Atari 7800") : "Open a game";
    const char *audio = loaded && !player->audio ? " | Audio unavailable" :
                       loaded && player->muted ? " | Muted" :
                       loaded && player->audio_lag ? " | Audio interrupted" : "";
    char title[256];
    (void)snprintf(title, sizeof(title), "LibFuturo Player | %s%s%s%s%s",
                   profile, player->paused ? " | Paused" : "", audio,
                   player->message ? " | " : "", player->message ? player->message : "");
    SDL_SetWindowTitle(player->window, title);
}

static void stop_audio(Player *player)
{
    SDL_DestroyAudioStream(player->audio);
    player->audio = NULL;
    player->audio_lag = false;
}

static void sync_audio(Player *player)
{
    if (!player->audio)
        return;
    const bool ok = player->paused || player->muted || player->failed
        ? SDL_PauseAudioStreamDevice(player->audio)
        : SDL_ResumeAudioStreamDevice(player->audio);
    if (!ok)
        stop_audio(player);
}

static void start_audio(Player *player)
{
    if (SDL_WasInit(SDL_INIT_AUDIO) == 0)
        return;
    const SDL_AudioSpec format = {
        .format = SDL_AUDIO_S16,
        .channels = (int)player->session.profile.audio_channels,
        .freq = (int)player->session.profile.audio_rate_numerator,
    };
    player->audio = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &format,
                                              NULL, NULL);
    sync_audio(player);
}

static void close_game(Player *player)
{
    stop_audio(player);
    SDL_DestroyTexture(player->texture);
    player->texture = NULL;
    player_session_close(&player->session);
    player->save = (PlayerSave){0};
    clear_inputs(player);
    player->paused = player->failed = player->frame_visible = player->has_run = false;
}

static bool save_game(Player *player)
{
    if (!player->has_run)
        return true;
    const char *error = NULL;
    if (player_save_commit(&player->save, &player->session, &error))
        return true;
    player->message = error;
    return false;
}

static bool publish_frame(const PlayerSession *session, SDL_Texture *texture,
                          Uint32 *pixels);
static void submit_audio(Player *player);

static void open_game(Player *player, const char *path)
{
    PlayerSession next = {0};
    PlayerSave next_save = {0};
    const char *error = NULL;
    if (!player_session_open(&next, path, &error)) {
        player->message = error;
        return;
    }
    SDL_Texture *picture = SDL_CreateTexture(player->renderer, SDL_PIXELFORMAT_ARGB8888,
                                             SDL_TEXTUREACCESS_STREAMING,
                                             (int)next.profile.video_width,
                                             (int)next.profile.video_height);
    if (!picture || !SDL_SetTextureScaleMode(picture, SDL_SCALEMODE_NEAREST)) {
        SDL_DestroyTexture(picture);
        player_session_close(&next);
        player->message = "Could not prepare the new picture";
        return;
    }

    if (!save_game(player)) {
        SDL_DestroyTexture(picture);
        player_session_close(&next);
        return;
    }
    if (!player_save_restore(&next_save, &next, &error)) {
        SDL_DestroyTexture(picture);
        player_session_close(&next);
        player->message = error;
        return;
    }
    if (!player_session_step(&next, 0) ||
        (next.result.actual_units && !publish_frame(&next, picture, player->pixels))) {
        SDL_DestroyTexture(picture);
        player_session_close(&next);
        player->message = "Could not start the selected game";
        return;
    }
    close_game(player);
    player->session = next;
    player->save = next_save;
    player->texture = picture;
    const Uint64 period = nanoseconds_per_second * next.profile.frame_rate_denominator;
    player->frame_due = SDL_GetTicksNS() + period / next.profile.frame_rate_numerator;
    player->frame_remainder = period % next.profile.frame_rate_numerator;
    player->frame_visible = player->has_run = next.result.actual_units != 0;
    player->message = NULL;
    player->help = false;
    start_audio(player);
    if (player->has_run)
        submit_audio(player);
}

static bool receive_picker(Player *player)
{
    pthread_mutex_lock(&picker.mutex);
    if (!picker.ready) {
        pthread_mutex_unlock(&picker.mutex);
        return false;
    }
    char *path = picker.path;
    const bool failed = picker.failed;
    picker.path = NULL;
    picker.pending = picker.ready = picker.failed = false;
    pthread_mutex_unlock(&picker.mutex);

    if (path)
        open_game(player, path);
    else if (failed)
        player->message = "Could not open the file chooser";
    free(path);
    return true;
}

static bool publish_frame(const PlayerSession *session, SDL_Texture *texture, Uint32 *pixels)
{
    const size_t width = session->profile.video_width;
    const size_t height = session->profile.video_height;
    const uint32_t *palette = session->dmg ? kDMGPalette : kWarmNTSCPalette;
    for (size_t y = 0; y < height; ++y) {
        for (size_t x = 0; x < width; ++x) {
            const Uint8 index = session->video[y * width + x];
            if (session->dmg && index >= 4)
                return false;
            pixels[y * width + x] = UINT32_C(0xff000000) | palette[index];
        }
    }
    return SDL_UpdateTexture(texture, NULL, pixels, (int)(width * sizeof(Uint32)));
}

static void submit_audio(Player *player)
{
    if (!player->audio || player->muted)
        return;
    const PlayerSession *session = &player->session;
    const int bytes = (int)(session->result.audio_produced_samples * sizeof(int16_t));
    const int ceiling = (int)(session->profile.audio_rate_numerator *
                              session->profile.audio_channels * sizeof(int16_t) *
                              audio_queue_ms / 1000);
    const int queued = SDL_GetAudioStreamQueued(player->audio);
    if (queued < 0) {
        stop_audio(player);
        update_title(player);
    } else if (bytes && queued > ceiling - bytes) {
        if (!player->audio_lag) {
            player->audio_lag = true;
            update_title(player);
        }
    } else if (bytes && !SDL_PutAudioStreamData(player->audio, session->audio, bytes)) {
        stop_audio(player);
        update_title(player);
    } else if (player->audio_lag && queued < ceiling / 2) {
        player->audio_lag = false;
        update_title(player);
    }
}

static bool tick(Player *player)
{
    if (!player->session.instance || player->paused || player->failed)
        return false;
    const Uint64 now = SDL_GetTicksNS();
    if (now < player->frame_due)
        return false;
    const lf_profile *profile = &player->session.profile;
    const Uint64 period = nanoseconds_per_second * profile->frame_rate_denominator;
    const Uint64 numerator = profile->frame_rate_numerator;
    if (now - player->frame_due > 4 * (period / numerator)) {
        player->frame_due = now;
        player->frame_remainder = 0;
    }
    const Uint64 duration = period + player->frame_remainder;
    player->frame_due += duration / numerator;
    player->frame_remainder = duration % numerator;

    const Uint32 input = player->buttons | player->pulses;
    player->pulses = 0;
    const bool advanced = player_session_step(&player->session, input);
    if (advanced && player->session.result.actual_units == 0)
        return false;
    if (advanced)
        player->has_run = true;
    if (!advanced || !publish_frame(&player->session, player->texture, player->pixels)) {
        clear_inputs(player);
        player->failed = true;
        player->message = "Game stopped. Open another file to retry";
        sync_audio(player);
        update_title(player);
        return true;
    }
    player->frame_visible = true;
    submit_audio(player);
    return true;
}

static void draw(Player *player)
{
    int width = 0;
    int height = 0;
    if (!SDL_GetRenderOutputSize(player->renderer, &width, &height))
        return;
    SDL_SetRenderDrawColor(player->renderer, 16, 19, 24, 255);
    SDL_RenderClear(player->renderer);
    if (player->frame_visible && !player->help) {
        const float source_w = (float)player->session.profile.video_width;
        const float source_h = (float)player->session.profile.video_height;
        const float scale = SDL_min((float)width / source_w, (float)height / source_h);
        const float w = source_w * scale;
        const float h = source_h * scale;
        const SDL_FRect destination = {((float)width - w) / 2, ((float)height - h) / 2, w, h};
        SDL_RenderTexture(player->renderer, player->texture, NULL, &destination);
    } else {
        SDL_SetRenderDrawColor(player->renderer, 226, 232, 239, 255);
        SDL_RenderDebugText(player->renderer, 24, 32, "LibFuturo Player");
        SDL_RenderDebugText(player->renderer, 24, 56, "Ctrl+O   Open A78 or Game Boy content");
        SDL_RenderDebugText(player->renderer, 24, 80, "Arrows   Move     Z / X   Buttons");
        SDL_RenderDebugText(player->renderer, 24, 104, "Enter   Start (GB)    Shift   Select (GB)");
        SDL_RenderDebugText(player->renderer, 24, 128, "F2   Select (A78)     F5   Reset");
        SDL_RenderDebugText(player->renderer, 24, 152, "P   Pause     M   Mute     F11   Fullscreen");
        SDL_RenderDebugText(player->renderer, 24, 176, "F1   Help     Ctrl+W   Close");
        SDL_RenderDebugText(player->renderer, 24, 200, "A78 P2   W A S D   Move   F / G   Fire");
    }
    SDL_RenderPresent(player->renderer);
}

static Uint32 game_button(SDL_Scancode key, bool dmg)
{
    switch (key) {
    case SDL_SCANCODE_Z: return UINT32_C(1) << 0;
    case SDL_SCANCODE_SPACE: return dmg ? 0 : UINT32_C(1) << 0;
    case SDL_SCANCODE_X: return UINT32_C(1) << 1;
    case SDL_SCANCODE_LEFT: return UINT32_C(1) << 6;
    case SDL_SCANCODE_RIGHT: return UINT32_C(1) << 7;
    case SDL_SCANCODE_UP: return UINT32_C(1) << 4;
    case SDL_SCANCODE_DOWN: return UINT32_C(1) << 5;
    case SDL_SCANCODE_LSHIFT:
    case SDL_SCANCODE_RSHIFT: return dmg ? UINT32_C(1) << 2 : 0;
    case SDL_SCANCODE_RETURN: return dmg ? UINT32_C(1) << 3 : 0;
    case SDL_SCANCODE_F: return dmg ? 0 : UINT32_C(1) << 8;
    case SDL_SCANCODE_G: return dmg ? 0 : UINT32_C(1) << 9;
    case SDL_SCANCODE_W: return dmg ? 0 : UINT32_C(1) << 12;
    case SDL_SCANCODE_S: return dmg ? 0 : UINT32_C(1) << 13;
    case SDL_SCANCODE_A: return dmg ? 0 : UINT32_C(1) << 14;
    case SDL_SCANCODE_D: return dmg ? 0 : UINT32_C(1) << 15;
    case SDL_SCANCODE_R: return dmg ? 0 : LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET;
    default: return 0;
    }
}

static Uint32 keyboard_button(const SDL_KeyboardEvent *key, bool dmg)
{
    if (key->key >= SDLK_A && key->key <= SDLK_Z) {
        const SDL_Scancode letter = (SDL_Scancode)(SDL_SCANCODE_A + key->key - SDLK_A);
        const Uint32 button = game_button(letter, dmg);
        if (button)
            return button;
    }
    return game_button(key->scancode, dmg);
}

static void reset_game(Player *player)
{
    if (!player->session.dmg) {
        player->pulses |= LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET;
        return;
    }
    const char *error = NULL;
    if (player_session_reset(&player->session, &error)) {
        clear_inputs(player);
        player->frame_visible = false;
        player->failed = false;
        player->frame_due = SDL_GetTicksNS();
        player->frame_remainder = 0;
        if (player->audio && !SDL_ClearAudioStream(player->audio))
            stop_audio(player);
        sync_audio(player);
    }
    player->message = error;
}

static bool handle_key(Player *player, const SDL_KeyboardEvent *key)
{
    const SDL_Scancode code = key->scancode;
    const bool control = (key->mod & SDL_KMOD_CTRL) != 0;
    if (code < SDL_SCANCODE_UNKNOWN || code >= SDL_SCANCODE_COUNT)
        return true;
    if (!key->down) {
        const Uint32 released = player->held[code];
        player->held[code] = 0;
        if (released) {
            player->buttons &= ~released;
            for (size_t index = 0; index < SDL_SCANCODE_COUNT; ++index)
                player->buttons |= player->held[index] & released;
        }
        return true;
    }
    if (key->repeat)
        return true;
    if (control && code == SDL_SCANCODE_Q)
        return false;
    if (control && code == SDL_SCANCODE_O) {
        open_picker(player);
    } else if (control && code == SDL_SCANCODE_W) {
        if (save_game(player)) {
            close_game(player);
            player->message = NULL;
        }
    } else if (code == SDL_SCANCODE_F1) {
        player->help = !player->help;
    } else if (code == SDL_SCANCODE_F11) {
        const bool full = (SDL_GetWindowFlags(player->window) & SDL_WINDOW_FULLSCREEN) != 0;
        if (!SDL_SetWindowFullscreen(player->window, !full))
            player->message = "Could not change fullscreen mode";
    } else if (player->session.instance && !control) {
        switch (code) {
        case SDL_SCANCODE_P:
            player->paused = !player->paused;
            player->frame_due = SDL_GetTicksNS();
            sync_audio(player);
            break;
        case SDL_SCANCODE_M:
            player->muted = !player->muted;
            if (player->muted && player->audio && !SDL_ClearAudioStream(player->audio))
                stop_audio(player);
            sync_audio(player);
            break;
        case SDL_SCANCODE_F5: reset_game(player); break;
        case SDL_SCANCODE_F2:
            if (!player->session.dmg && !player->paused && !player->failed)
                player->pulses |= LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT;
            break;
        default:
            player->held[code] = keyboard_button(key, player->session.dmg);
            player->buttons |= player->held[code];
            break;
        }
    }
    return true;
}

static bool handle_event(Player *player, const SDL_Event *event, bool *redraw)
{
    switch (event->type) {
    case SDL_EVENT_QUIT:
    case SDL_EVENT_WINDOW_CLOSE_REQUESTED: return false;
    case SDL_EVENT_KEY_DOWN:
    case SDL_EVENT_KEY_UP:
        if (!handle_key(player, &event->key))
            return false;
        update_title(player);
        *redraw = true;
        break;
    case SDL_EVENT_WINDOW_FOCUS_LOST:
        clear_inputs(player);
        break;
    case SDL_EVENT_AUDIO_DEVICE_REMOVED:
        if (!event->adevice.recording && player->audio &&
            event->adevice.which == SDL_GetAudioStreamDevice(player->audio)) {
            stop_audio(player);
            update_title(player);
        }
        break;
    case SDL_EVENT_AUDIO_DEVICE_ADDED:
        if (!event->adevice.recording && player->session.instance && !player->audio) {
            start_audio(player);
            update_title(player);
        }
        break;
    case SDL_EVENT_WINDOW_EXPOSED:
    case SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED: *redraw = true; break;
    default: break;
    }
    return true;
}

static int event_wait_ms(const Player *player)
{
    const int idle_wait = 25;
    if (!player->session.instance || player->paused || player->failed)
        return idle_wait;
    const Uint64 now = SDL_GetTicksNS();
    if (player->frame_due <= now)
        return 0;
    const Uint64 milliseconds = (player->frame_due - now + 999999) / 1000000;
    return milliseconds < (Uint64)idle_wait ? (int)milliseconds : idle_wait;
}

int main(int argc, char **argv)
{
    if (argc == 2 && strcmp(argv[1], "--help") == 0) {
        puts("Usage: libfuturo-player [content-path]");
        return 0;
    }
    if (argc > 2) {
        fputs("Usage: libfuturo-player [content-path]\n", stderr);
        return 2;
    }
    (void)SDL_SetAppMetadata("LibFuturo Player", NULL, "org.libfuturo.Player");
    if (!SDL_Init(SDL_INIT_VIDEO)) {
        fprintf(stderr, "Could not start video: %s\n", SDL_GetError());
        return 1;
    }
    (void)SDL_InitSubSystem(SDL_INIT_AUDIO);

    static Player player;
    player.window = SDL_CreateWindow("LibFuturo Player", 640, 484, SDL_WINDOW_RESIZABLE);
    player.renderer = player.window ? SDL_CreateRenderer(player.window, "software") : NULL;
    if (!player.renderer) {
        fprintf(stderr, "Could not create the player window: %s\n", SDL_GetError());
        SDL_DestroyWindow(player.window);
        SDL_Quit();
        return 1;
    }
    SDL_SetWindowMinimumSize(player.window, 392, 218);
    if (argc == 2)
        open_game(&player, argv[1]);
    update_title(&player);
    draw(&player);

    bool running = true;
    while (running) {
        SDL_Event event;
        bool redraw = false;
        if (SDL_WaitEventTimeout(&event, event_wait_ms(&player))) {
            unsigned remaining = 64;
            do {
                running = handle_event(&player, &event, &redraw);
            } while (running && --remaining && SDL_PollEvent(&event));
        }
        if (!running)
            break;
        if (receive_picker(&player)) {
            update_title(&player);
            redraw = true;
        }
        if (tick(&player) || redraw)
            draw(&player);
    }

    pthread_mutex_lock(&picker.mutex);
    picker.closing = true;
    free(picker.path);
    picker.path = NULL;
    pthread_mutex_unlock(&picker.mutex);
    const bool saved = save_game(&player);
    if (!saved)
        fprintf(stderr, "%s\n", player.message);
    close_game(&player);
    SDL_DestroyRenderer(player.renderer);
    SDL_DestroyWindow(player.window);
    SDL_Quit();
    return saved ? 0 : 1;
}
