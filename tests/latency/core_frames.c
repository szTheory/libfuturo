/* SPDX-License-Identifier: Apache-2.0
 * Core frames of input latency for an Atari 7800 cartridge, through the public
 * lf_* interface. Headless: no window, no audio device. The same scenes are run
 * against the browser's wasm build by core-frames.mjs.
 *
 *   core_frames PROFILE CONFIGURATION < cartridge.a78
 *
 * Prints one JSON object. For each scene, two instances replay the same input
 * from power-on; at the chosen frame one of them presses a direction: Left on
 * the title (opens the option screen) and in the game (rotates the ship),
 * Right on the option screen (the lead-in left it at the lowest level, so
 * Left would change nothing there). The result is
 * the index of the first advance whose picture differs (0 = the very advance
 * that sampled the press), for 16 consecutive start phases.
 */
#include <libfuturo/libfuturo.h>

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define LEFT UINT32_C(0x0040)
#define RIGHT UINT32_C(0x0080)
#define RESET UINT32_C(0x00010000)
#define PHASES 8
#define HOLD 8
#define LOOK 30
#define CADENCE_FRAMES 2100

static const char *profile_id;
static const char *configuration_id;
static lf_profile profile;
static uint8_t *content;
static size_t content_bytes;
static int16_t *samples;

typedef struct machine {
  lf_instance *instance;
  uint8_t *video;
} machine;

static void die(const char *what) {
  fprintf(stderr, "core_frames: %s\n", what);
  exit(1);
}

static void power_on(machine *m) {
  lf_load_request request;
  lf_load_result result;
  if (lf_create(profile_id, NULL, &m->instance) != LF_OK) die("lf_create");
  memset(&request, 0, sizeof(request));
  request.struct_size = sizeof(request);
  request.content_data = content;
  request.content_size_bytes = content_bytes;
  request.configuration_id = configuration_id;
  memset(&result, 0, sizeof(result));
  result.struct_size = sizeof(result);
  if (lf_load(m->instance, &request, &result) != LF_OK || result.loaded != 1U) {
    die("lf_load refused the cartridge");
  }
  m->video = calloc(profile.min_video_stride_bytes * profile.video_height, 1U);
  if (m->video == NULL) die("out of memory");
}

static void power_off(machine *m) {
  (void)lf_destroy(&m->instance);
  free(m->video);
  m->video = NULL;
}

static void advance(machine *m, uint32_t buttons) {
  lf_input input;
  lf_run_request request;
  lf_run_result result;
  memset(&input, 0, sizeof(input));
  input.struct_size = sizeof(input);
  input.buttons = buttons;
  if (lf_set_input(m->instance, &input) != LF_OK) die("lf_set_input");
  memset(&request, 0, sizeof(request));
  request.struct_size = sizeof(request);
  request.work_units = 1U;
  request.video_data = m->video;
  request.video_capacity_bytes =
      profile.min_video_stride_bytes * profile.video_height;
  request.video_stride_bytes = profile.min_video_stride_bytes;
  request.audio_data = samples;
  request.audio_capacity_samples = profile.max_audio_samples_per_call;
  memset(&result, 0, sizeof(result));
  result.struct_size = sizeof(result);
  if (lf_advance(m->instance, &request, &result) != LF_OK ||
      result.video_valid != 1U) {
    die("lf_advance");
  }
}

static size_t picture_bytes(void) {
  return profile.min_video_stride_bytes * profile.video_height;
}

/* The lead-in that reaches a scene from power-on. */
static void lead_in(machine *m, const char *scene) {
  for (int f = 0; f < 400; ++f) advance(m, 0U);
  if (strcmp(scene, "menu") == 0) {
    for (int f = 0; f < HOLD; ++f) advance(m, LEFT);
    for (int f = 0; f < 60; ++f) advance(m, 0U);
  } else if (strcmp(scene, "game") == 0) {
    for (int f = 0; f < 6; ++f) advance(m, RESET);
    for (int f = 0; f < 120; ++f) advance(m, 0U);
  }
}

static void scene_latency(const char *scene, int first) {
  const uint32_t key = strcmp(scene, "menu") == 0 ? RIGHT : LEFT;
  printf("%s\"%s\":[", first ? "" : ",", scene);
  for (int phase = 0; phase < PHASES; ++phase) {
    machine pressed = {0};
    machine idle = {0};
    int found = -1;
    power_on(&pressed);
    power_on(&idle);
    lead_in(&pressed, scene);
    lead_in(&idle, scene);
    for (int f = 0; f < phase; ++f) {
      advance(&pressed, 0U);
      advance(&idle, 0U);
    }
    for (int j = 0; j < LOOK && found < 0; ++j) {
      advance(&pressed, j < HOLD ? key : 0U);
      advance(&idle, 0U);
      if (memcmp(pressed.video, idle.video, picture_bytes()) != 0) found = j;
    }
    printf("%s%d", phase ? "," : "", found);
    power_off(&pressed);
    power_off(&idle);
  }
  printf("]");
}

/* Frames whose picture differs from the one before, in the game scene. */
static void game_cadence(void) {
  machine m = {0};
  uint8_t *previous = calloc(picture_bytes(), 1U);
  int last = -1;
  int gaps[8] = {0};
  if (previous == NULL) die("out of memory");
  power_on(&m);
  lead_in(&m, "game");
  memcpy(previous, m.video, picture_bytes());
  for (int f = 0; f < CADENCE_FRAMES; ++f) {
    advance(&m, 0U);
    if (memcmp(previous, m.video, picture_bytes()) != 0) {
      if (last >= 0) {
        const int gap = f - last;
        gaps[gap < 7 ? gap : 7] += 1;
      }
      last = f;
      memcpy(previous, m.video, picture_bytes());
    }
  }
  printf(",\"game_change_gaps\":{");
  for (int gap = 1; gap < 8; ++gap) {
    printf("%s\"%d%s\":%d", gap > 1 ? "," : "", gap, gap == 7 ? "+" : "",
           gaps[gap]);
  }
  printf("}");
  free(previous);
  power_off(&m);
}

int main(int argc, char **argv) {
  size_t capacity = 1U << 20;
  if (argc != 3) die("usage: core_frames PROFILE CONFIGURATION < cartridge");
  profile_id = argv[1];
  configuration_id = argv[2];
  memset(&profile, 0, sizeof(profile));
  profile.struct_size = sizeof(profile);
  if (lf_get_profile(profile_id, configuration_id, &profile) != LF_OK) {
    die("lf_get_profile");
  }
  content = malloc(capacity + 1U);
  if (content == NULL) die("out of memory");
  content_bytes = fread(content, 1U, capacity + 1U, stdin);
  if (content_bytes == 0U || content_bytes > capacity) die("bad cartridge");
  samples = calloc(profile.max_audio_samples_per_call, sizeof(*samples));
  if (samples == NULL) die("out of memory");
  printf("{\"build\":\"%s\",\"fps\":[%u,%u],\"input_sampling\":%d,",
         profile.build_id ? profile.build_id : "", profile.frame_rate_numerator,
         profile.frame_rate_denominator, (int)profile.input_sampling);
  scene_latency("title", 1);
  scene_latency("menu", 0);
  scene_latency("game", 0);
  game_cadence();
  printf("}\n");
  free(samples);
  free(content);
  return 0;
}
