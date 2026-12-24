// SPDX-License-Identifier: Apache-2.0
// Development-only Node-API adapter for the macOS Game Controller reader.
#include <node_api.h>
#include <stdlib.h>
#include <string.h>

extern void lf_controller_start(void (*emit)(const char *));
extern void lf_controller_command(const char *);
extern void lf_controller_stop(void);

static napi_threadsafe_function receiver;

static void deliver(napi_env env, napi_value callback, void *context, void *data) {
    napi_value message, global;
    if (env && callback &&
        napi_create_string_utf8(env, data, NAPI_AUTO_LENGTH, &message) == napi_ok &&
        napi_get_global(env, &global) == napi_ok) {
        napi_call_function(env, global, callback, 1, &message, NULL);
    }
    free(data);
}

static void emit(const char *message) {
    if (!receiver) return;
    char *copy = strdup(message);
    if (copy && napi_call_threadsafe_function(receiver, copy, napi_tsfn_nonblocking) != napi_ok) {
        free(copy);
    }
}

static void cleanup(void *data) {
    if (!receiver) return;
    lf_controller_stop();
    napi_release_threadsafe_function(receiver, napi_tsfn_abort);
    receiver = NULL;
}

static napi_value start(napi_env env, napi_callback_info info) {
    size_t argc = 1;
    napi_value callback, name;
    if (receiver || napi_get_cb_info(env, info, &argc, &callback, NULL, NULL) != napi_ok ||
        argc != 1 || napi_create_string_utf8(env, "FuturoPlayer controller", NAPI_AUTO_LENGTH, &name) != napi_ok ||
        napi_create_threadsafe_function(env, callback, NULL, name, 0, 1, NULL, NULL, NULL,
                                       deliver, &receiver) != napi_ok) {
        napi_throw_error(env, NULL, "Unable to start the controller reader");
        return NULL;
    }
    napi_unref_threadsafe_function(env, receiver);
    lf_controller_start(emit);
    return NULL;
}

static napi_value command(napi_env env, napi_callback_info info) {
    size_t argc = 1;
    napi_value arg;
    char text[32];
    if (receiver && napi_get_cb_info(env, info, &argc, &arg, NULL, NULL) == napi_ok &&
        argc == 1 && napi_get_value_string_utf8(env, arg, text, sizeof text, NULL) == napi_ok) {
        lf_controller_command(text);
    }
    return NULL;
}

static napi_value stop(napi_env env, napi_callback_info info) {
    cleanup(NULL);
    return NULL;
}

NAPI_MODULE_INIT() {
    napi_property_descriptor functions[] = {
        {"start", NULL, start, NULL, NULL, NULL, napi_default, NULL},
        {"command", NULL, command, NULL, NULL, NULL, napi_default, NULL},
        {"stop", NULL, stop, NULL, NULL, NULL, napi_default, NULL},
    };
    napi_add_env_cleanup_hook(env, cleanup, NULL);
    napi_define_properties(env, exports, 3, functions);
    return exports;
}
