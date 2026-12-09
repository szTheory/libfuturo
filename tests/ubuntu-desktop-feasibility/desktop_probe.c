#define _POSIX_C_SOURCE 200809L

#include <errno.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#ifndef LF_PORTABLE_ONLY
#include <SDL3/SDL.h>
#include <signal.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>
#endif

#define LF_PATH_LIMIT 4096
#define LF_DIALOG_LIMIT_MS 10000
#define LF_TRANSITION_LIMIT_MS 5000

typedef enum {
    RESULT_PENDING,
    RESULT_ACCEPTED,
    RESULT_CANCELED,
    RESULT_ERROR,
    RESULT_LATE
} result_kind;

typedef struct {
    pthread_mutex_t mutex;
    uint64_t generation;
    bool shutting_down;
    bool completed;
    unsigned completion_count;
    result_kind kind;
    char owned_path[LF_PATH_LIMIT];
} callback_mailbox;

static bool mailbox_init(callback_mailbox *mailbox)
{
    memset(mailbox, 0, sizeof(*mailbox));
    mailbox->generation = 1;
    mailbox->kind = RESULT_PENDING;
    return pthread_mutex_init(&mailbox->mutex, NULL) == 0;
}

static bool mailbox_publish(callback_mailbox *mailbox, uint64_t generation,
                            result_kind kind, const char *borrowed)
{
    bool published = false;
    pthread_mutex_lock(&mailbox->mutex);
    mailbox->completion_count++;
    if (mailbox->shutting_down || generation != mailbox->generation ||
        mailbox->completed) {
        mailbox->kind = RESULT_LATE;
    } else {
        mailbox->kind = kind;
        published = true;
        if (kind == RESULT_ACCEPTED) {
            const char *end = borrowed == NULL ? NULL :
                memchr(borrowed, '\0', sizeof(mailbox->owned_path));
            size_t length = end == NULL ? sizeof(mailbox->owned_path) :
                (size_t)(end - borrowed);
            if (length == 0 || end == NULL) {
                mailbox->kind = RESULT_ERROR;
                published = false;
            } else {
                memcpy(mailbox->owned_path, borrowed, length + 1);
            }
        }
        mailbox->completed = true;
    }
    pthread_mutex_unlock(&mailbox->mutex);
    return published;
}

static bool portable_check(void)
{
    callback_mailbox mailbox;
    char borrowed[64] = "/tmp/libfuturo-owned-fixture";
    bool ok = mailbox_init(&mailbox);
    if (!ok) {
        return false;
    }
    ok = mailbox_publish(&mailbox, 1, RESULT_ACCEPTED, borrowed);
    memset(borrowed, 'x', sizeof(borrowed));
    ok = ok && strcmp(mailbox.owned_path, "/tmp/libfuturo-owned-fixture") == 0;
    ok = ok && mailbox_publish(&mailbox, 1, RESULT_ACCEPTED, "/tmp/duplicate") == false;
    ok = ok && mailbox.completion_count == 2 && mailbox.kind == RESULT_LATE;
    pthread_mutex_destroy(&mailbox.mutex);

    ok = ok && mailbox_init(&mailbox);
    ok = ok && mailbox_publish(&mailbox, 1, RESULT_CANCELED, NULL);
    ok = ok && mailbox.completed && mailbox.kind == RESULT_CANCELED;
    pthread_mutex_destroy(&mailbox.mutex);

    ok = ok && mailbox_init(&mailbox);
    ok = ok && mailbox_publish(&mailbox, 1, RESULT_ERROR, NULL);
    ok = ok && mailbox.completed && mailbox.kind == RESULT_ERROR;
    pthread_mutex_destroy(&mailbox.mutex);

    ok = ok && mailbox_init(&mailbox);
    pthread_mutex_lock(&mailbox.mutex);
    mailbox.shutting_down = true;
    pthread_mutex_unlock(&mailbox.mutex);
    ok = ok && !mailbox_publish(&mailbox, 1, RESULT_CANCELED, NULL);
    ok = ok && mailbox.kind == RESULT_LATE && !mailbox.completed;
    pthread_mutex_destroy(&mailbox.mutex);

    ok = ok && mailbox_init(&mailbox);
    char oversized[LF_PATH_LIMIT + 1];
    memset(oversized, 'a', sizeof(oversized));
    oversized[sizeof(oversized) - 1] = '\0';
    ok = ok && !mailbox_publish(&mailbox, 1, RESULT_ACCEPTED, oversized);
    ok = ok && mailbox.completed && mailbox.kind == RESULT_ERROR;
    pthread_mutex_destroy(&mailbox.mutex);
    if (ok) {
        puts("PORTABLE_RESULT status=pass ownership=pass cancel=pass error=pass duplicate=pass late_quit=pass");
    }
    return ok;
}

#ifndef LF_PORTABLE_ONLY
typedef struct {
    callback_mailbox *mailbox;
    uint64_t generation;
} native_dialog_context;

typedef enum {
    PICKER_NONE,
    PICKER_CANCEL,
    PICKER_ACCEPT,
    PICKER_QUIT
} picker_kind;

/* Async callbacks may run on a portal thread. Static storage keeps both the
   callback context and mailbox alive until process exit, including timeout
   paths where cleanup cannot prove the callback drained. */
static callback_mailbox g_mailbox;
static native_dialog_context g_dialog_contexts[] = {
    { .mailbox = &g_mailbox, .generation = 1 },
    { .mailbox = &g_mailbox, .generation = 2 },
    { .mailbox = &g_mailbox, .generation = 3 },
};

typedef struct {
    bool resize;
    bool fullscreen_enter;
    bool fullscreen_exit;
} window_observations;

static uint64_t monotonic_ms(void)
{
    return SDL_GetTicks();
}

static bool check_surface(SDL_Window *window, uint64_t *frame)
{
    SDL_Surface *surface = SDL_GetWindowSurface(window);
    if (surface == NULL) {
        return false;
    }
    if (SDL_LockSurface(surface)) {
        Uint32 color = SDL_MapSurfaceRGB(surface, (Uint8)(*frame & 255U),
                                  (Uint8)((*frame * 3U) & 255U),
                                  (Uint8)((*frame * 7U) & 255U));
        SDL_FillSurfaceRect(surface, NULL, color);
        SDL_UnlockSurface(surface);
    } else {
        Uint32 color = SDL_MapSurfaceRGB(surface, (Uint8)(*frame & 255U),
                                  (Uint8)((*frame * 3U) & 255U),
                                  (Uint8)((*frame * 7U) & 255U));
        SDL_FillSurfaceRect(surface, NULL, color);
    }
    (*frame)++;
    return SDL_UpdateWindowSurface(window);
}

static bool window_transition(SDL_Window *window, Uint32 expected_id,
                              bool want_fullscreen, bool want_resize,
                              window_observations *observed,
                              uint64_t *frames)
{
    uint64_t deadline = monotonic_ms() + LF_TRANSITION_LIMIT_MS;
    int expected_w = 0;
    int expected_h = 0;
    if (want_resize) {
        int initial_w = 0;
        int initial_h = 0;
        if (!SDL_GetWindowSize(window, &initial_w, &initial_h) || initial_w < 100 || initial_h < 100) {
            return false;
        }
        /* Shrink inside the current work area so the WM need not clamp the request. */
        expected_w = initial_w - initial_w / 5;
        expected_h = initial_h - initial_h / 5;
        if (!SDL_SetWindowSize(window, expected_w, expected_h)) return false;
    } else if (!SDL_SetWindowFullscreen(window, want_fullscreen)) {
        return false;
    }
    while (monotonic_ms() < deadline) {
        SDL_Event event;
        while (SDL_PollEvent(&event)) {
            if (want_resize && event.type == SDL_EVENT_WINDOW_RESIZED && event.window.windowID == expected_id &&
                event.window.data1 == expected_w && event.window.data2 == expected_h) {
                observed->resize = true;
            }
            if (!want_resize && want_fullscreen && event.type == SDL_EVENT_WINDOW_ENTER_FULLSCREEN && event.window.windowID == expected_id) {
                observed->fullscreen_enter = true;
            }
            if (!want_resize && !want_fullscreen && event.type == SDL_EVENT_WINDOW_LEAVE_FULLSCREEN && event.window.windowID == expected_id) {
                observed->fullscreen_exit = true;
            }
        }
        if (!check_surface(window, frames)) {
            return false;
        }
        SDL_WindowFlags flags = SDL_GetWindowFlags(window);
        bool flag_state = ((flags & SDL_WINDOW_FULLSCREEN) != 0) == want_fullscreen;
        bool event_state = want_resize ? observed->resize :
            (want_fullscreen ? observed->fullscreen_enter : observed->fullscreen_exit);
        if (event_state && flag_state) {
            if (!want_resize) return true;
            int width = 0;
            int height = 0;
            if (SDL_GetWindowSize(window, &width, &height) && width == expected_w && height == expected_h) {
                return true;
            }
        }
        SDL_Delay(16);
    }
    return false;
}

static bool wait_window_shown(SDL_Window *window, Uint32 expected_id,
                             uint64_t *frames)
{
    uint64_t deadline = monotonic_ms() + LF_TRANSITION_LIMIT_MS;
    bool shown_event = false;
    while (monotonic_ms() < deadline) {
        SDL_Event event;
        while (SDL_PollEvent(&event)) {
            if (event.type == SDL_EVENT_WINDOW_SHOWN &&
                event.window.windowID == expected_id) {
                shown_event = true;
            }
        }
        if (!check_surface(window, frames)) return false;
        bool mapped = (SDL_GetWindowFlags(window) & SDL_WINDOW_HIDDEN) == 0;
        if (shown_event && mapped) return true;
        SDL_Delay(16);
    }
    return false;
}

static void SDLCALL dialog_callback(void *userdata, const char * const *filelist,
                                    int filter)
{
    (void)filter;
    native_dialog_context *context = (native_dialog_context *)userdata;
    if (filelist == NULL) {
        (void)mailbox_publish(context->mailbox, context->generation, RESULT_ERROR, NULL);
    } else if (filelist[0] == NULL) {
        (void)mailbox_publish(context->mailbox, context->generation, RESULT_CANCELED, NULL);
    } else {
        (void)mailbox_publish(context->mailbox, context->generation, RESULT_ACCEPTED, filelist[0]);
    }
}

static bool write_control(const char *phase)
{
    const char *root = getenv("LF_PHASE8_TMP");
    char path[LF_PATH_LIMIT];
    if (root == NULL || snprintf(path, sizeof(path), "%s/controller-command", root) >= (int)sizeof(path)) {
        return false;
    }
    FILE *file = fopen(path, "wb");
    if (file == NULL) {
        return false;
    }
    bool ok = fprintf(file, "%s\n", phase) > 0;
    return fclose(file) == 0 && ok;
}

static bool pump_native_events(SDL_Window *window, uint64_t *frames, bool *quit_seen)
{
    SDL_Event event;
    while (SDL_PollEvent(&event)) {
        if (event.type == SDL_EVENT_QUIT) {
            *quit_seen = true;
        }
    }
    return check_surface(window, frames);
}

static bool wait_control(const char *phase, SDL_Window *window,
                         uint64_t *frames, bool *quit_seen,
                         uint64_t timeout_ms)
{
    const char *root = getenv("LF_PHASE8_TMP");
    char path[LF_PATH_LIMIT];
    if (root == NULL || snprintf(path, sizeof(path), "%s/controller-result", root) >= (int)sizeof(path)) {
        return false;
    }
    uint64_t deadline = monotonic_ms() + timeout_ms;
    uint64_t starting_frames = *frames;
    while (monotonic_ms() < deadline) {
        FILE *file = fopen(path, "rb");
        if (file != NULL) {
            char line[128] = {0};
            bool read_line = fgets(line, sizeof(line), file) != NULL;
            fclose(file);
            line[strcspn(line, "\r\n")] = '\0';
            char expected[128];
            (void)snprintf(expected, sizeof(expected), "%s:pass", phase);
            if (read_line && strcmp(line, expected) == 0) {
                return pump_native_events(window, frames, quit_seen) &&
                       *frames > starting_frames;
            }
            if (read_line && strncmp(line, "blocker:", 8) == 0) {
                return false;
            }
            (void)snprintf(expected, sizeof(expected), "%s:blocker:", phase);
            if (read_line && strncmp(line, expected, strlen(expected)) == 0) {
                return false;
            }
        }
        if (!pump_native_events(window, frames, quit_seen)) {
            return false;
        }
        SDL_Delay(20);
    }
    return false;
}

static bool show_picker(SDL_Window *window, const char *phase,
                        native_dialog_context *context, uint64_t *frames,
                        bool *quit_seen, picker_kind *active_picker,
                        bool *callback_pending)
{
    *callback_pending = false;
    const char *root = getenv("LF_PHASE8_TMP");
    const char *marker = getenv("LF_PHASE8_RUN_MARKER");
    char title[256];
    if (root == NULL || marker == NULL || marker[0] == '\0' ||
        snprintf(title, sizeof(title), "LF-PHASE8-%s-%s", marker, phase) >= (int)sizeof(title)) {
        return false;
    }
    const char *command = NULL;
    picker_kind kind = PICKER_NONE;
    if (strcmp(phase, "cancel") == 0) { command = "picker-cancel"; kind = PICKER_CANCEL; }
    else if (strcmp(phase, "accept") == 0) { command = "picker-accept"; kind = PICKER_ACCEPT; }
    else if (strcmp(phase, "quit") == 0) { command = "picker-quit"; kind = PICKER_QUIT; }
    if (command == NULL) return false;
    SDL_PropertiesID properties = SDL_CreateProperties();
    if (properties == 0) {
        return false;
    }
    bool set = SDL_SetPointerProperty(properties, SDL_PROP_FILE_DIALOG_WINDOW_POINTER, window) &&
        SDL_SetStringProperty(properties, SDL_PROP_FILE_DIALOG_TITLE_STRING, title) &&
        SDL_SetStringProperty(properties, SDL_PROP_FILE_DIALOG_LOCATION_STRING, root) &&
        SDL_SetStringProperty(properties, SDL_PROP_FILE_DIALOG_CANCEL_STRING, "Cancel") &&
        SDL_SetStringProperty(properties, SDL_PROP_FILE_DIALOG_ACCEPT_STRING, "Open");
    if (!set) {
        SDL_DestroyProperties(properties);
        return false;
    }
    pthread_mutex_lock(&context->mailbox->mutex);
    context->mailbox->generation = context->generation;
    context->mailbox->completed = false;
    context->mailbox->kind = RESULT_PENDING;
    context->mailbox->owned_path[0] = '\0';
    pthread_mutex_unlock(&context->mailbox->mutex);
    *active_picker = kind;
    // SDL's portal driver registers its Response handler inside this call.
    // The controller may interact only once that handler is installed.
    SDL_ShowFileDialogWithProperties(SDL_FILEDIALOG_OPENFILE, dialog_callback, context, properties);
    *callback_pending = true;
    SDL_DestroyProperties(properties);
    if (!write_control(command)) {
        return false;
    }
    bool controlled = wait_control(command, window, frames, quit_seen, LF_DIALOG_LIMIT_MS);
    if (controlled && kind != PICKER_QUIT) {
        *active_picker = PICKER_NONE;
    }
    return controlled;
}

static bool wait_mailbox(native_dialog_context *context, SDL_Window *window,
                         uint64_t *frames, bool *quit_seen,
                         result_kind expected, uint64_t timeout_ms)
{
    uint64_t deadline = monotonic_ms() + timeout_ms;
    while (monotonic_ms() < deadline) {
        pthread_mutex_lock(&context->mailbox->mutex);
        bool completed = context->mailbox->completed;
        bool matched = context->mailbox->kind == expected;
        pthread_mutex_unlock(&context->mailbox->mutex);
        if (completed) return matched;
        if (!pump_native_events(window, frames, quit_seen)) return false;
        SDL_Delay(20);
    }
    return false;
}

static bool wait_callback_drain(native_dialog_context *context, SDL_Window *window,
                               uint64_t *frames, bool *quit_seen,
                               uint64_t timeout_ms)
{
    uint64_t deadline = monotonic_ms() + timeout_ms;
    while (monotonic_ms() < deadline) {
        pthread_mutex_lock(&context->mailbox->mutex);
        bool completed = context->mailbox->completed;
        pthread_mutex_unlock(&context->mailbox->mutex);
        if (completed) return true;
        if (!pump_native_events(window, frames, quit_seen)) return false;
        SDL_Delay(20);
    }
    return false;
}

static const char *picker_teardown_command(picker_kind kind)
{
    switch (kind) {
    case PICKER_CANCEL: return "picker-teardown-cancel";
    case PICKER_ACCEPT: return "picker-teardown-accept";
    case PICKER_QUIT: return "picker-teardown-quit";
    case PICKER_NONE: return NULL;
    }
    return NULL;
}

static bool accepted_fixture(native_dialog_context *context, const char *expected)
{
    char actual_path[LF_PATH_LIMIT];
    char expected_path[LF_PATH_LIMIT];
    bool ok = false;
    pthread_mutex_lock(&context->mailbox->mutex);
    if (context->mailbox->completed && context->mailbox->kind == RESULT_ACCEPTED &&
        realpath(context->mailbox->owned_path, actual_path) != NULL &&
        realpath(expected, expected_path) != NULL) {
        ok = strcmp(actual_path, expected_path) == 0;
    }
    pthread_mutex_unlock(&context->mailbox->mutex);
    return ok;
}

typedef struct {
    bool query_succeeded;
    SDL_AudioFormat queried_format;
    int queried_rate_hz;
    int queried_channels;
    bool interleaved_api;
    bool initially_paused;
    bool progress_drained;
} audio_observation;

static bool audio_tuple(int channels, audio_observation *observed)
{
    memset(observed, 0, sizeof(*observed));
    SDL_AudioSpec wanted = { .format = SDL_AUDIO_S16, .channels = channels, .freq = 48000 };
    SDL_AudioSpec input = {0}, output = {0};
    SDL_AudioStream *stream = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK,
                                                        &wanted, NULL, NULL);
    if (stream == NULL) {
        return false;
    }
    SDL_AudioDeviceID device = SDL_GetAudioStreamDevice(stream);
    bool opened = device != 0;
    observed->initially_paused = opened && SDL_AudioDevicePaused(device);
    int initial_queued = SDL_GetAudioStreamQueued(stream);
    observed->query_succeeded = SDL_GetAudioStreamFormat(stream, &input, &output);
    if (observed->query_succeeded) {
        observed->queried_format = input.format;
        observed->queried_rate_hz = input.freq;
        observed->queried_channels = input.channels;
        observed->interleaved_api = true; /* SDL_AudioStream accepts interleaved PCM. */
    }
    bool ok = opened && observed->initially_paused && initial_queued == 0 &&
              observed->query_succeeded;
    ok = ok && input.format == SDL_AUDIO_S16 && input.freq == 48000 && input.channels == channels;
    const size_t bytes = 1024U * (size_t)channels * sizeof(Sint16);
    Sint16 silence[4096] = {0};
    ok = ok && bytes <= sizeof(silence) && SDL_PutAudioStreamData(stream, silence, (int)bytes);
    ok = ok && SDL_GetAudioStreamQueued(stream) == (int)bytes;
    ok = ok && SDL_ResumeAudioStreamDevice(stream);
    uint64_t deadline = monotonic_ms() + 2000;
    int queued = ok ? SDL_GetAudioStreamQueued(stream) : -1;
    while (ok && queued > 0 && monotonic_ms() < deadline) {
        SDL_Delay(10);
        queued = SDL_GetAudioStreamQueued(stream);
    }
    observed->progress_drained = ok && queued == 0;
    ok = ok && observed->progress_drained;
    ok = SDL_PauseAudioStreamDevice(stream) && ok;
    SDL_DestroyAudioStream(stream);
    return ok;
}

static bool signal_path(const char *leaf, char path[LF_PATH_LIMIT])
{
    const char *root = getenv("LF_PHASE8_TMP");
    if (root == NULL || leaf == NULL || strchr(leaf, '/') != NULL ||
        snprintf(path, LF_PATH_LIMIT, "%s/%s", root, leaf) >= LF_PATH_LIMIT) {
        return false;
    }
    return true;
}

static bool write_signal(const char *leaf, const char *value)
{
    char path[LF_PATH_LIMIT];
    char temporary[LF_PATH_LIMIT];
    if (!signal_path(leaf, path) ||
        snprintf(temporary, sizeof(temporary), "%s.tmp.%ld", path, (long)getpid()) >= (int)sizeof(temporary)) {
        return false;
    }
    FILE *file = fopen(temporary, "wb");
    if (file == NULL) return false;
    int written = fprintf(file, "%s\n", value);
    int closed = fclose(file);
    bool ok = written > 0 && closed == 0;
    if (!ok || rename(temporary, path) != 0) {
        (void)unlink(temporary);
        return false;
    }
    return true;
}

static bool read_signal(const char *leaf, char value[128])
{
    char path[LF_PATH_LIMIT];
    if (!signal_path(leaf, path)) return false;
    FILE *file = fopen(path, "rb");
    if (file == NULL) return false;
    bool ok = fgets(value, 128, file) != NULL;
    fclose(file);
    if (ok) value[strcspn(value, "\r\n")] = '\0';
    return ok;
}

static SDL_AudioDeviceID find_run_owned_sink(const char *description, SDL_Window *window,
                                             uint64_t *frames)
{
    uint64_t deadline = monotonic_ms() + 5000;
    while (monotonic_ms() < deadline) {
        int count = 0;
        SDL_AudioDeviceID *devices = SDL_GetAudioPlaybackDevices(&count);
        SDL_AudioDeviceID match = 0;
        int matches = 0;
        if (devices != NULL) {
            for (int i = 0; i < count; i++) {
                const char *name = SDL_GetAudioDeviceName(devices[i]);
                if (name != NULL && strcmp(name, description) == 0) {
                    match = devices[i];
                    matches++;
                }
            }
            SDL_free(devices);
        }
        if (matches == 1) return match;
        if (matches > 1) return 0;
        SDL_PumpEvents();
        if (!check_surface(window, frames)) return 0;
        SDL_Delay(20);
    }
    return 0;
}

static bool wait_for_audio_fixture(SDL_Window *window, uint64_t *frames)
{
    uint64_t deadline = monotonic_ms() + LF_DIALOG_LIMIT_MS;
    while (monotonic_ms() < deadline) {
        char result[128] = {0};
        if (read_signal("audio-loss-result", result)) {
            if (strcmp(result, "ready") == 0) return true;
            if (strncmp(result, "blocked:", 8) == 0) return false;
        }
        SDL_PumpEvents();
        if (!check_surface(window, frames)) return false;
        SDL_Delay(20);
    }
    return false;
}

static bool wait_for_audio_loss(SDL_Window *window, uint64_t *frames,
                                SDL_AudioDeviceID expected_device,
                                uint64_t timeout_ms)
{
    uint64_t deadline = monotonic_ms() + timeout_ms;
    bool removed = false;
    bool helper_confirmed = false;
    while (monotonic_ms() < deadline) {
        SDL_Event event;
        while (SDL_PollEvent(&event)) {
            if (event.type == SDL_EVENT_AUDIO_DEVICE_REMOVED &&
                event.adevice.which == expected_device && !event.adevice.recording) {
                removed = true;
            }
        }
        char result[128] = {0};
        if (read_signal("audio-loss-result", result)) {
            if (strcmp(result, "removed") == 0) helper_confirmed = true;
            else if (strncmp(result, "blocked:", 8) == 0) return false;
        }
        if (!check_surface(window, frames)) return false;
        if (removed && helper_confirmed) return true;
        SDL_Delay(20);
    }
    return false;
}

static bool audio_loss_and_unavailable(SDL_Window *window, uint64_t *frames,
                                       bool *loss_observed,
                                       bool *unavailable_attempted,
                                       bool *unavailable_observed,
                                       const char **diagnostic)
{
    *loss_observed = false;
    *unavailable_attempted = false;
    *unavailable_observed = false;
    *diagnostic = "fixture_setup";
    const char *description = getenv("LF_PHASE8_PULSE_SINK_DESCRIPTION");
    if (description == NULL || description[0] == '\0' || strlen(description) >= 128) {
        return false;
    }
    for (const char *c = description; *c != '\0'; c++) {
        if (!( (*c >= 'a' && *c <= 'z') || (*c >= 'A' && *c <= 'Z') ||
               (*c >= '0' && *c <= '9') || *c == '-' || *c == '_')) {
            return false;
        }
    }
    char result_path[LF_PATH_LIMIT];
    if (!signal_path("audio-loss-result", result_path) ||
        (unlink(result_path) != 0 && errno != ENOENT)) {
        return false;
    }
    if (!write_signal("audio-loss-request", "prepare") || !wait_for_audio_fixture(window, frames)) {
        return false;
    }
    *diagnostic = "sink_enumeration";
    SDL_AudioDeviceID physical_device = find_run_owned_sink(description, window, frames);
    if (physical_device == 0) return false;
    SDL_AudioSpec wanted = { .format = SDL_AUDIO_S16, .channels = 1, .freq = 48000 };
    SDL_AudioSpec input = {0}, output = {0};
    *diagnostic = "stream_open";
    SDL_AudioStream *stream = SDL_OpenAudioDeviceStream(physical_device, &wanted, NULL, NULL);
    if (stream == NULL) return false;
    SDL_AudioDeviceID stream_device = SDL_GetAudioStreamDevice(stream);
    *diagnostic = "stream_state";
    // SDL opens a logical device for the stream, even for an explicit physical sink.
    bool ok = stream_device != 0 && stream_device != physical_device &&
              SDL_AudioStreamDevicePaused(stream) &&
              SDL_GetAudioStreamFormat(stream, &input, &output) &&
              input.format == SDL_AUDIO_S16 && input.channels == 1 && input.freq == 48000;
    Sint16 silence[1024] = {0};
    ok = ok && SDL_PutAudioStreamData(stream, silence, (int)sizeof(silence)) &&
         SDL_GetAudioStreamQueued(stream) == (int)sizeof(silence) &&
         SDL_ResumeAudioStreamDevice(stream);
    uint64_t active_deadline = monotonic_ms() + 2000;
    while (ok && SDL_AudioStreamDevicePaused(stream) && monotonic_ms() < active_deadline) {
        if (!check_surface(window, frames)) ok = false;
        SDL_Delay(10);
    }
    ok = ok && !SDL_AudioStreamDevicePaused(stream);
    if (ok) {
        *diagnostic = "removal_request";
        ok = write_signal("audio-loss-request", "remove");
    }
    if (ok) {
        *diagnostic = "logical_removal";
        ok = wait_for_audio_loss(window, frames, stream_device, LF_DIALOG_LIMIT_MS);
    }
    SDL_DestroyAudioStream(stream);
    if (!ok) return false;
    *loss_observed = true;

    /* A removed explicit ID must fail; opening a default device here would
       silently turn the unavailable-device control into a fallback pass. */
    *unavailable_attempted = true;
    *diagnostic = "explicit_reopen";
    SDL_AudioStream *unavailable = SDL_OpenAudioDeviceStream(physical_device, &wanted, NULL, NULL);
    if (unavailable != NULL) {
        SDL_DestroyAudioStream(unavailable);
        return false;
    }
    *unavailable_observed = true;
    return true;
}

typedef struct {
    bool shown_attempted, shown;
    bool resize_attempted, resize;
    bool fullscreen_enter_attempted, fullscreen_enter;
    bool fullscreen_exit_attempted, fullscreen_exit;
    bool cancel_attempted, cancel;
    bool accept_attempted, accept;
    bool quit_attempted, quit;
    bool callback_copy_attempted, callback_copy;
    bool a78_attempted, a78;
    bool dmg_attempted, dmg;
    bool loss_attempted, loss;
    bool unavailable_attempted, unavailable;
    bool event_loop_attempted, event_loop;
} native_scenarios;

static const char *scenario_result(bool attempted, bool passed)
{
    if (passed) return "pass";
    return attempted ? "fail" : "not_run";
}

static const char *video_driver_category(const char *driver)
{
    if (driver == NULL) return "unknown";
    if (strcmp(driver, "wayland") == 0) return "wayland";
    if (strcmp(driver, "x11") == 0) return "x11";
    return "other";
}

static const char *audio_driver_category(const char *driver)
{
    if (driver == NULL) return "unknown";
    if (strcmp(driver, "pulseaudio") == 0) return "pulseaudio";
    return "other";
}

static const char *audio_format_category(bool queried, SDL_AudioFormat format)
{
    if (!queried) return "unknown";
    return format == SDL_AUDIO_S16 ? "s16" : "other";
}

static bool wait_for_quit(SDL_Window *window, uint64_t *frames,
                          bool *quit_seen, uint64_t timeout_ms)
{
    uint64_t deadline = monotonic_ms() + timeout_ms;
    while (monotonic_ms() < deadline) {
        if (!pump_native_events(window, frames, quit_seen)) return false;
        if (*quit_seen) return true;
        SDL_Delay(20);
    }
    return false;
}

static int native_run(void)
{
    bool ok = false;
    bool cleanup = false;
    SDL_Window *window = NULL;
    uint64_t frames = 0;
    window_observations observed = {0};
    native_scenarios scenarios = {0};
    audio_observation a78_audio = {0};
    audio_observation dmg_audio = {0};
    const char *audio_driver;
    const char *failed_stage = "preflight";
    const char *video_category = "unknown";
    const char *audio_category = "unknown";
    char version_text[32] = "unknown";
    bool quit_seen = false;
    bool pending_dialog = false;
    picker_kind active_picker = PICKER_NONE;
    native_dialog_context *dialog = &g_dialog_contexts[0];
    if (!mailbox_init(&g_mailbox)) {
        puts("{\"schema\":1,\"stage\":\"native\",\"process_exit\":20,\"failure_stage\":\"preflight\",\"sdl_version\":\"unknown\",\"video_driver\":\"unknown\",\"audio_driver\":\"unknown\",\"frames\":0,\"audio_profiles\":{\"a78\":{\"requested_format\":\"s16\",\"requested_rate_hz\":48000,\"requested_channels\":1,\"requested_interleaved\":true,\"queried_format\":\"unknown\",\"queried_rate_hz\":0,\"queried_channels\":0,\"queried_interleaved\":false,\"query_succeeded\":false,\"initially_paused\":false,\"progress_drained\":false},\"dmg\":{\"requested_format\":\"s16\",\"requested_rate_hz\":48000,\"requested_channels\":2,\"requested_interleaved\":true,\"queried_format\":\"unknown\",\"queried_rate_hz\":0,\"queried_channels\":0,\"queried_interleaved\":false,\"query_succeeded\":false,\"initially_paused\":false,\"progress_drained\":false}},\"scenarios\":{\"window_shown\":\"not_run\",\"window_resize\":\"not_run\",\"fullscreen_enter\":\"not_run\",\"fullscreen_exit\":\"not_run\",\"portal_cancel\":\"not_run\",\"portal_accept\":\"not_run\",\"portal_quit\":\"not_run\",\"callback_copy\":\"not_run\",\"event_loop_progress\":\"not_run\",\"a78_audio\":\"not_run\",\"dmg_audio\":\"not_run\",\"device_loss\":\"not_run\",\"device_unavailable\":\"not_run\"},\"cleanup\":\"pass\"}");
        return 20;
    }
    if (!SDL_SetHint(SDL_HINT_FILE_DIALOG_DRIVER, "portal") ||
        !SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_EVENTS)) {
        goto done;
    }
    int version = SDL_GetVersion();
    video_category = video_driver_category(SDL_GetCurrentVideoDriver());
    audio_driver = SDL_GetCurrentAudioDriver();
    audio_category = audio_driver_category(audio_driver);
    (void)snprintf(version_text, sizeof(version_text), "%d.%d.%d",
                   SDL_VERSIONNUM_MAJOR(version), SDL_VERSIONNUM_MINOR(version),
                   SDL_VERSIONNUM_MICRO(version));
    if (version != SDL_VERSIONNUM(3, 4, 20) ||
        (strcmp(video_category, "wayland") != 0 && strcmp(video_category, "x11") != 0) ||
        audio_driver == NULL || strcmp(audio_driver, "pulseaudio") != 0) {
        goto done;
    }
    window = SDL_CreateWindow("LibFuturo desktop feasibility", 640, 480,
                              SDL_WINDOW_RESIZABLE | SDL_WINDOW_HIDDEN);
    if (window == NULL || !SDL_ShowWindow(window)) {
        goto done;
    }
    Uint32 window_id = SDL_GetWindowID(window);
    failed_stage = "window_shown";
    scenarios.shown_attempted = true;
    scenarios.shown = window_id != 0 && wait_window_shown(window, window_id, &frames);
    if (!scenarios.shown) {
        goto done;
    }

    failed_stage = "window_resize";
    scenarios.resize_attempted = true;
    scenarios.resize = window_transition(window, window_id, false, true, &observed, &frames);
    if (!scenarios.resize) goto done;
    failed_stage = "fullscreen_enter";
    scenarios.fullscreen_enter_attempted = true;
    scenarios.fullscreen_enter = window_transition(window, window_id, true, false, &observed, &frames);
    if (!scenarios.fullscreen_enter) goto done;
    failed_stage = "fullscreen_exit";
    scenarios.fullscreen_exit_attempted = true;
    scenarios.fullscreen_exit = window_transition(window, window_id, false, false, &observed, &frames);
    if (!scenarios.fullscreen_exit) goto done;

    failed_stage = "portal_cancel";
    scenarios.event_loop_attempted = true;
    scenarios.cancel_attempted = true;
    uint64_t cancel_frames = frames;
    if (!show_picker(window, "cancel", dialog, &frames, &quit_seen,
                     &active_picker, &pending_dialog) ||
        !wait_mailbox(dialog, window, &frames, &quit_seen, RESULT_CANCELED, LF_DIALOG_LIMIT_MS)) {
        goto done;
    }
    scenarios.cancel = true;
    scenarios.event_loop = frames > cancel_frames;
    pending_dialog = false;
    SDL_Delay(100);

    failed_stage = "portal_accept";
    dialog = &g_dialog_contexts[1];
    scenarios.accept_attempted = true;
    uint64_t accept_frames = frames;
    if (!show_picker(window, "accept", dialog, &frames, &quit_seen,
                     &active_picker, &pending_dialog) ||
        !wait_mailbox(dialog, window, &frames, &quit_seen, RESULT_ACCEPTED, LF_DIALOG_LIMIT_MS)) {
        goto done;
    }
    scenarios.accept = true;
    scenarios.event_loop = scenarios.event_loop && frames > accept_frames;
    pending_dialog = false;
    scenarios.callback_copy_attempted = true;
    const char *root = getenv("LF_PHASE8_TMP");
    char fixture[LF_PATH_LIMIT];
    if (root == NULL || snprintf(fixture, sizeof(fixture), "%s/fixture.bin", root) >= (int)sizeof(fixture) ||
        !accepted_fixture(dialog, fixture)) {
        failed_stage = "callback_copy";
        goto done;
    }
    scenarios.callback_copy = true;

    failed_stage = "portal_quit";
    dialog = &g_dialog_contexts[2];
    scenarios.quit_attempted = true;
    uint64_t quit_frames = frames;
    if (!show_picker(window, "quit", dialog, &frames, &quit_seen,
                     &active_picker, &pending_dialog)) {
        (void)write_signal("picker-quit-diagnostic", "open");
        goto done;
    }
    SDL_Event quit_event;
    SDL_zero(quit_event);
    quit_event.type = SDL_EVENT_QUIT;
    if (SDL_PushEvent(&quit_event) != 1 ||
        !wait_for_quit(window, &frames, &quit_seen, LF_DIALOG_LIMIT_MS)) {
        (void)write_signal("picker-quit-diagnostic", "quit_event");
        goto done;
    }
    if (!write_control("picker-teardown-quit") ||
        !wait_control("picker-teardown-quit", window, &frames, &quit_seen, LF_DIALOG_LIMIT_MS)) {
        (void)write_signal("picker-quit-diagnostic", "teardown");
        goto done;
    }
    active_picker = PICKER_NONE;
    if (!wait_mailbox(dialog, window, &frames, &quit_seen, RESULT_CANCELED, LF_DIALOG_LIMIT_MS)) {
        (void)write_signal("picker-quit-diagnostic", "callback");
        goto done;
    }
    scenarios.quit = true;
    scenarios.event_loop = scenarios.event_loop && frames > quit_frames;
    pending_dialog = false;

    failed_stage = "audio_a78";
    scenarios.a78_attempted = true;
    scenarios.a78 = audio_tuple(1, &a78_audio);
    if (!scenarios.a78) goto done;
    failed_stage = "audio_dmg";
    scenarios.dmg_attempted = true;
    scenarios.dmg = audio_tuple(2, &dmg_audio);
    if (!scenarios.dmg) goto done;

    failed_stage = "audio_loss_unavailable";
    scenarios.loss_attempted = true;
    const char *audio_loss_diagnostic = "fixture_setup";
    bool audio_degraded_route_complete = audio_loss_and_unavailable(window, &frames,
                                                &scenarios.loss,
                                                &scenarios.unavailable_attempted,
                                                &scenarios.unavailable,
                                                &audio_loss_diagnostic);
    if (!audio_degraded_route_complete) {
        (void)write_signal("audio-loss-diagnostic", audio_loss_diagnostic);
        goto done;
    }
    failed_stage = "none";
    ok = true;
done:
    if (pending_dialog && window != NULL) {
        const char *teardown = picker_teardown_command(active_picker);
        bool closed = active_picker == PICKER_NONE;
        if (teardown != NULL) {
            closed = write_control(teardown) &&
                wait_control(teardown, window, &frames, &quit_seen, LF_DIALOG_LIMIT_MS);
            if (closed) active_picker = PICKER_NONE;
        }
        bool drained = closed && wait_callback_drain(dialog, window, &frames,
                                                      &quit_seen, LF_DIALOG_LIMIT_MS);
        pending_dialog = !drained;
    }
    bool drained = !pending_dialog && active_picker == PICKER_NONE;
    if (window != NULL && drained) {
        SDL_DestroyWindow(window);
    }
    pthread_mutex_lock(&g_mailbox.mutex);
    g_mailbox.shutting_down = drained;
    pthread_mutex_unlock(&g_mailbox.mutex);
    if (drained && SDL_WasInit(0) != 0) {
        SDL_Quit();
    }
    cleanup = drained;
    if (drained) pthread_mutex_destroy(&g_mailbox.mutex);
    ok = scenarios.resize && scenarios.fullscreen_enter && scenarios.fullscreen_exit &&
         scenarios.cancel && scenarios.accept && scenarios.quit && scenarios.callback_copy &&
         scenarios.a78 && scenarios.dmg && scenarios.loss && scenarios.unavailable && cleanup;
    int process_exit = ok ? 0 : 21;
    if (ok) failed_stage = "none";
    if (failed_stage == NULL) failed_stage = "preflight";
    printf("{\"schema\":1,\"stage\":\"native\",\"process_exit\":%d,\"failure_stage\":\"%s\",\"sdl_version\":\"%s\",\"video_driver\":\"%s\",\"audio_driver\":\"%s\",\"frames\":%llu,\"audio_profiles\":{\"a78\":{\"requested_format\":\"s16\",\"requested_rate_hz\":48000,\"requested_channels\":1,\"requested_interleaved\":true,\"queried_format\":\"%s\",\"queried_rate_hz\":%d,\"queried_channels\":%d,\"queried_interleaved\":%s,\"query_succeeded\":%s,\"initially_paused\":%s,\"progress_drained\":%s},\"dmg\":{\"requested_format\":\"s16\",\"requested_rate_hz\":48000,\"requested_channels\":2,\"requested_interleaved\":true,\"queried_format\":\"%s\",\"queried_rate_hz\":%d,\"queried_channels\":%d,\"queried_interleaved\":%s,\"query_succeeded\":%s,\"initially_paused\":%s,\"progress_drained\":%s}},\"scenarios\":{\"window_shown\":\"%s\",\"window_resize\":\"%s\",\"fullscreen_enter\":\"%s\",\"fullscreen_exit\":\"%s\",\"portal_cancel\":\"%s\",\"portal_accept\":\"%s\",\"portal_quit\":\"%s\",\"callback_copy\":\"%s\",\"event_loop_progress\":\"%s\",\"a78_audio\":\"%s\",\"dmg_audio\":\"%s\",\"device_loss\":\"%s\",\"device_unavailable\":\"%s\"},\"cleanup\":\"%s\"}\n",
           process_exit, failed_stage, version_text, video_category, audio_category,
           (unsigned long long)frames,
           audio_format_category(a78_audio.query_succeeded, a78_audio.queried_format),
           a78_audio.queried_rate_hz, a78_audio.queried_channels,
           a78_audio.interleaved_api ? "true" : "false",
           a78_audio.query_succeeded ? "true" : "false",
           a78_audio.initially_paused ? "true" : "false",
           a78_audio.progress_drained ? "true" : "false",
           audio_format_category(dmg_audio.query_succeeded, dmg_audio.queried_format),
           dmg_audio.queried_rate_hz, dmg_audio.queried_channels,
           dmg_audio.interleaved_api ? "true" : "false",
           dmg_audio.query_succeeded ? "true" : "false",
           dmg_audio.initially_paused ? "true" : "false",
           dmg_audio.progress_drained ? "true" : "false",
           scenario_result(scenarios.shown_attempted, scenarios.shown),
           scenario_result(scenarios.resize_attempted, scenarios.resize),
           scenario_result(scenarios.fullscreen_enter_attempted, scenarios.fullscreen_enter),
           scenario_result(scenarios.fullscreen_exit_attempted, scenarios.fullscreen_exit),
           scenario_result(scenarios.cancel_attempted, scenarios.cancel),
           scenario_result(scenarios.accept_attempted, scenarios.accept),
           scenario_result(scenarios.quit_attempted, scenarios.quit),
           scenario_result(scenarios.callback_copy_attempted, scenarios.callback_copy),
           scenario_result(scenarios.event_loop_attempted, scenarios.event_loop),
           scenario_result(scenarios.a78_attempted, scenarios.a78),
           scenario_result(scenarios.dmg_attempted, scenarios.dmg),
           scenario_result(scenarios.loss_attempted, scenarios.loss),
           scenario_result(scenarios.unavailable_attempted, scenarios.unavailable),
           cleanup ? "pass" : "blocked");
    return process_exit;
}
#endif

int main(int argc, char **argv)
{
    if (argc == 2 && strcmp(argv[1], "--portable") == 0) {
        return portable_check() ? 0 : 1;
    }
#ifndef LF_PORTABLE_ONLY
    if (argc == 2 && strcmp(argv[1], "--native") == 0) {
        return native_run();
    }
#endif
    fputs("usage: ubuntu_desktop_probe --portable|--native\n", stderr);
    return 64;
}
