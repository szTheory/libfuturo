#include <libfuturo/libfuturo.h>

#include "gabbaboy_fixture.h"
#include "gabbaboy_oracle.h"

#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef LIBFUTURO_GABBABOY_SOURCE_REVISION
#define LIBFUTURO_GABBABOY_SOURCE_REVISION "unverified"
#endif

#define VIDEO_STRIDE 167U
#define VIDEO_CAPACITY ((size_t)VIDEO_STRIDE * LF_GABBABOY_EXPECTED_FRAME_HEIGHT)
#define VIDEO_REQUIRED_EXTENT \
  ((size_t)VIDEO_STRIDE * (LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U) + \
   LF_GABBABOY_EXPECTED_FRAME_WIDTH)
#define VIDEO_STORAGE_BYTES (VIDEO_CAPACITY + 7U)
#define AUDIO_STORAGE_SAMPLES 1610U
#define AUDIO_CAPACITY_SAMPLES 1608U
#define VIDEO_SENTINEL UINT8_C(0xA5)
#define AUDIO_SENTINEL INT16_C(0x5A5A)

static int fail(const char *message) {
  (void)fprintf(stderr, "gabbaboy_source_session: %s\n", message);
  return EXIT_FAILURE;
}

static int profile_matches(const lf_profile *profile) {
  return profile->profile_id != NULL &&
         strcmp(profile->profile_id, "gabbaboy-dmg-v1") == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "gabbaboy") == 0 &&
         profile->build_id != NULL && strncmp(profile->build_id, "sha256:", 7U) == 0 &&
         strlen(profile->build_id) == 71U &&
         profile->api_revision == 1U && profile->behavior_revision == 2U &&
         profile->input_mask == UINT32_C(0xFF) &&
         profile->max_work_units == 1U &&
         profile->max_guest_units == UINT32_MAX &&
         profile->atomic_quantum_units == 1U &&
         profile->max_overshoot_units == 0U &&
         profile->time_unit == LF_TIME_FRAME &&
         profile->input_sampling == LF_INPUT_AT_ADVANCE_START &&
         profile->video_format == LF_VIDEO_INDEX8 &&
         profile->video_width == LF_GABBABOY_EXPECTED_FRAME_WIDTH &&
         profile->video_height == LF_GABBABOY_EXPECTED_FRAME_HEIGHT &&
         profile->video_bytes_per_pixel == 1U &&
         profile->min_video_stride_bytes == LF_GABBABOY_EXPECTED_FRAME_WIDTH &&
         profile->audio_encoding == LF_AUDIO_S16_NATIVE &&
         profile->audio_layout == LF_AUDIO_INTERLEAVED &&
         profile->audio_rate_numerator == 48000U &&
         profile->audio_rate_denominator == 1U &&
         profile->audio_channels == 2U &&
         profile->max_audio_samples_per_call == AUDIO_CAPACITY_SAMPLES &&
         profile->max_content_bytes == LF_GABBABOY_FIXTURE_ROM_BYTES &&
         profile->media_extent_bytes == 0U &&
         profile->frame_rate_numerator == 262144U &&
         profile->frame_rate_denominator == 4389U &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id,
                "gabbaboy-dmg-default") == 0;
}

static int capabilities_match(void) {
  static const lf_capability supported[] = {
      LF_CAP_LOGICAL_INPUT,
      LF_CAP_BOUNDED_EXECUTION,
      LF_CAP_SOFTWARE_VIDEO,
      LF_CAP_AUDIO,
      LF_CAP_IN_MEMORY_MEDIA_COPY,
  };
  static const lf_capability unsupported[] = {
      LF_CAP_SNAPSHOT,
      LF_CAP_HARDWARE_VIDEO,
      LF_CAP_CONCURRENT_USE,
  };
  uint32_t value = 0U;
  for (size_t index = 0U; index < sizeof(supported) / sizeof(supported[0]);
       ++index) {
    value = 0U;
    if (lf_get_capability("gabbaboy-dmg-v1", NULL, supported[index], &value) !=
            LF_OK ||
        value != 1U) {
      return 0;
    }
  }
  for (size_t index = 0U;
       index < sizeof(unsupported) / sizeof(unsupported[0]); ++index) {
    value = 1U;
    if (lf_get_capability("gabbaboy-dmg-v1", NULL, unsupported[index],
                          &value) != LF_UNSUPPORTED ||
        value != 0U) {
      return 0;
    }
  }
  value = 1U;
  return lf_get_capability("gabbaboy-dmg-v1", "unknown-configuration",
                           LF_CAP_AUDIO, &value) == LF_UNSUPPORTED &&
         value == 0U;
}

static int advance_and_check(lf_instance *instance, uint64_t expected_frame,
                             size_t expected_audio_frames) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  memset(video, VIDEO_SENTINEL, sizeof(video));
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_CAPACITY,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  if (lf_advance(instance, &request, &result) != LF_OK ||
      result.requested_units != 1U || result.actual_units != 1U ||
      result.overshoot_units != 0U ||
      result.stop_reason != LF_STOP_BUDGET_REACHED ||
      result.cumulative_units != expected_frame ||
      result.time_unit != LF_TIME_FRAME || result.core_ticks_valid != 0U ||
      result.cumulative_core_ticks != 0U || result.video_valid != 1U ||
      result.audio_valid != 1U || result.video_format != LF_VIDEO_INDEX8 ||
      result.sampled_buttons != 0U ||
      result.audio_encoding != LF_AUDIO_S16_NATIVE ||
      result.audio_layout != LF_AUDIO_INTERLEAVED ||
      result.video_width != LF_GABBABOY_EXPECTED_FRAME_WIDTH ||
      result.video_height != LF_GABBABOY_EXPECTED_FRAME_HEIGHT ||
      result.audio_rate_numerator != 48000U ||
      result.audio_rate_denominator != 1U || result.audio_channels != 2U ||
      result.video_stride_bytes != VIDEO_STRIDE ||
      result.video_extent_bytes != VIDEO_REQUIRED_EXTENT ||
      result.audio_produced_samples != expected_audio_frames * 2U) {
    return 0;
  }
  if (!lf_gabbaboy_frame_matches_base(video, VIDEO_STRIDE)) {
    return 0;
  }
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = LF_GABBABOY_EXPECTED_FRAME_WIDTH;
         column < VIDEO_STRIDE; ++column) {
      if (video[row * (size_t)VIDEO_STRIDE + column] != VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t frame = 0U; frame < expected_audio_frames; ++frame) {
    if (audio[frame * 2U + 1U] != 0) {
      return 0;
    }
  }
  if (expected_frame == 1U &&
      (expected_audio_frames != LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES ||
       audio[14] != LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7)) {
    return 0;
  }
  if (expected_frame == 2U &&
      expected_audio_frames != LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES) {
    return 0;
  }
  for (size_t index = result.audio_produced_samples;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = result.video_extent_bytes;
       index < VIDEO_STORAGE_BYTES; ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int open_session(const uint8_t *rom, size_t rom_size,
                        lf_instance **out_instance) {
  lf_instance *instance = NULL;
  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = rom_size,
  };
  lf_load_result result = {.struct_size = sizeof(result)};
  if (out_instance == NULL || rom == NULL || rom_size == 0U) {
    return 0;
  }
  *out_instance = NULL;
  if (lf_create("gabbaboy-dmg-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    return 0;
  }
  if (lf_load(instance, &request, &result) != LF_OK || result.loaded != 1U) {
    (void)lf_destroy(&instance);
    return 0;
  }
  *out_instance = instance;
  return 1;
}

static void reset_io(uint8_t *video, int16_t *audio) {
  memset(video, VIDEO_SENTINEL, VIDEO_STORAGE_BYTES);
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    audio[index] = AUDIO_SENTINEL;
  }
}

static lf_status advance_with_limits(lf_instance *instance, uint32_t work_units,
                                     uint8_t *video, size_t video_capacity,
                                     size_t video_stride, int16_t *audio,
                                     size_t audio_capacity,
                                     lf_run_result *out) {
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = work_units,
      .video_data = video,
      .video_capacity_bytes = video_capacity,
      .video_stride_bytes = video_stride,
      .audio_data = audio,
      .audio_capacity_samples = audio_capacity,
  };
  *out = (lf_run_result){.struct_size = sizeof(*out)};
  return lf_advance(instance, &request, out);
}

static int advance_input_frame(lf_instance *instance, uint32_t buttons,
                               uint64_t expected_frame, uint8_t *video,
                               int16_t *audio) {
  reset_io(video, audio);
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = advance_with_limits(
      instance, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
      AUDIO_CAPACITY_SAMPLES, &result);
  if (status != LF_OK || result.actual_units != 1U ||
      result.cumulative_units != expected_frame ||
      result.stop_reason != LF_STOP_BUDGET_REACHED ||
      result.sampled_buttons != buttons || result.video_valid != 1U ||
      result.audio_valid != 1U || result.video_extent_bytes !=
          VIDEO_REQUIRED_EXTENT ||
      result.audio_produced_samples > AUDIO_CAPACITY_SAMPLES ||
      result.audio_produced_samples % 2U != 0U) {
    return 0;
  }
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = LF_GABBABOY_EXPECTED_FRAME_WIDTH;
         column < VIDEO_STRIDE; ++column) {
      if (video[row * (size_t)VIDEO_STRIDE + column] != VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t index = result.audio_produced_samples;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = result.video_extent_bytes;
       index < VIDEO_STORAGE_BYTES; ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int frame_is_blank(const uint8_t *video, size_t stride) {
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = 0U; column < LF_GABBABOY_EXPECTED_FRAME_WIDTH;
         ++column) {
      if (video[row * stride + column] != 0U) {
        return 0;
      }
    }
  }
  return 1;
}

static int verify_input_and_stop(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  if (lf_build_gabbaboy_input_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct the logical-input fixture");
  }
  for (size_t button = 0U; button < 8U; ++button) {
    lf_instance *instance = NULL;
    if (!open_session(rom, sizeof(rom), &instance)) {
      return fail("could not load an isolated logical-input session");
    }
    const uint32_t mask = UINT32_C(1) << (uint32_t)button;
    const lf_input pressed = {.struct_size = sizeof(pressed), .buttons = mask};
    if (lf_set_input(instance, &pressed) != LF_OK) {
      (void)lf_destroy(&instance);
      return fail("a logical button press was rejected");
    }
    int okay = 1;
    for (uint64_t frame = 1U; frame <= 3U; ++frame) {
      okay &= advance_input_frame(instance, mask, frame, video, audio);
    }
    okay &= lf_gabbaboy_input_frame_matches(
        video, VIDEO_STRIDE, button);
    /* Re-applying a held mask does not create another edge. */
    okay &= lf_set_input(instance, &pressed) == LF_OK;
    okay &= advance_input_frame(instance, mask, 4U, video, audio);
    okay &= lf_gabbaboy_input_frame_matches(
        video, VIDEO_STRIDE, button);
    const lf_input released = {.struct_size = sizeof(released), .buttons = 0U};
    okay &= lf_set_input(instance, &released) == LF_OK;
    for (uint64_t frame = 5U; frame <= 7U; ++frame) {
      okay &= advance_input_frame(instance, 0U, frame, video, audio);
    }
    okay &= frame_is_blank(video, VIDEO_STRIDE);
    okay &= lf_set_input(instance, &pressed) == LF_OK;
    for (uint64_t frame = 8U; frame <= 10U; ++frame) {
      okay &= advance_input_frame(instance, mask, frame, video, audio);
    }
    okay &= lf_gabbaboy_input_frame_matches(
        video, VIDEO_STRIDE, button);
    (void)lf_destroy(&instance);
    if (!okay) {
      return fail("a button press, held state, release, or re-press missed its literal visible oracle");
    }
  }

  if (lf_build_gabbaboy_input_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not rebuild simultaneous-input fixture");
  }
  lf_instance *combined = NULL;
  if (!open_session(rom, sizeof(rom), &combined)) {
    return fail("could not load simultaneous-input fixture");
  }
  const lf_input all_buttons = {.struct_size = sizeof(all_buttons),
                                .buttons = UINT32_C(0xFF)};
  int combined_ok = lf_set_input(combined, &all_buttons) == LF_OK;
  for (uint64_t frame = 1U; frame <= 3U; ++frame) {
    combined_ok &= advance_input_frame(combined, UINT32_C(0xFF), frame,
                                       video, audio);
  }
  combined_ok &= lf_gabbaboy_all_inputs_frame_matches(video, VIDEO_STRIDE);
  (void)lf_destroy(&combined);
  if (!combined_ok) {
    return fail("simultaneous eight-button input missed its literal pixel oracle");
  }

  lf_instance *first = NULL;
  lf_instance *second = NULL;
  if (!open_session(rom, sizeof(rom), &first) ||
      !open_session(rom, sizeof(rom), &second)) {
    (void)lf_destroy(&first);
    (void)lf_destroy(&second);
    return fail("could not create independent input sessions");
  }
  const lf_input a = {.struct_size = sizeof(a), .buttons = UINT32_C(1)};
  const lf_input b = {.struct_size = sizeof(b), .buttons = UINT32_C(2)};
  int independent_ok = lf_set_input(first, &a) == LF_OK &&
                       lf_set_input(second, &b) == LF_OK;
  for (uint64_t frame = 1U; frame <= 3U; ++frame) {
    independent_ok &= advance_input_frame(first, 1U, frame, video, audio);
    if (frame == 3U) {
      independent_ok &= lf_gabbaboy_input_frame_matches(
          video, VIDEO_STRIDE, 0U);
    }
    independent_ok &= advance_input_frame(second, 2U, frame, video, audio);
    if (frame == 3U) {
      independent_ok &= lf_gabbaboy_input_frame_matches(
          video, VIDEO_STRIDE, 1U);
    }
  }
  (void)lf_destroy(&first);
  (void)lf_destroy(&second);
  if (!independent_ok) {
    return fail("input state leaked between independent instances");
  }

  if (lf_build_gabbaboy_stop_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct the STOP fixture");
  }
  lf_instance *stopped = NULL;
  if (!open_session(rom, sizeof(rom), &stopped)) {
    return fail("could not load the STOP fixture");
  }
  const lf_input stop_press = {.struct_size = sizeof(stop_press),
                               .buttons = UINT32_C(1)};
  int stopped_ok = lf_set_input(stopped, &stop_press) == LF_OK;
  for (size_t step = 0U; step < 3U; ++step) {
    reset_io(video, audio);
    lf_run_result result = {.struct_size = sizeof(result)};
    lf_status status = LF_OK;
    if (step == 1U) {
      /* Zero-work requests do not admit pending edges or STOP_WAKE. */
      const lf_input zero_work_press = {
          .struct_size = sizeof(zero_work_press),
          .buttons = UINT32_C(3),
      };
      stopped_ok &= lf_set_input(stopped, &zero_work_press) == LF_OK;
      const lf_run_request zero_work = {
          .struct_size = sizeof(zero_work),
          .work_units = 0U,
          .video_data = NULL,
          .audio_data = NULL,
      };
      result.struct_size = sizeof(result);
      status = lf_advance(stopped, &zero_work, &result);
    } else {
      status = advance_with_limits(stopped, 1U, video, VIDEO_CAPACITY,
                                   VIDEO_STRIDE, audio,
                                   AUDIO_CAPACITY_SAMPLES, &result);
    }
    stopped_ok &= status == LF_OK && result.actual_units == 0U &&
                  result.cumulative_units == 0U && result.video_valid == 0U &&
                  result.audio_valid == 0U &&
                  result.stop_reason == LF_STOP_CORE_HALTED;
    if (step != 1U) {
      for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
        stopped_ok &= video[index] == VIDEO_SENTINEL;
      }
      for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
        stopped_ok &= audio[index] == AUDIO_SENTINEL;
      }
    }
    if (step == 1U) {
      const lf_input release = {.struct_size = sizeof(release), .buttons = 0U};
      stopped_ok &= lf_set_input(stopped, &release) == LF_OK;
    }
  }

  /* A short preflight must not admit a pending press or wake event. */
  const lf_input retry_press = {.struct_size = sizeof(retry_press),
                                .buttons = UINT32_C(1)};
  stopped_ok &= lf_set_input(stopped, &retry_press) == LF_OK;
  reset_io(video, audio);
  lf_run_result short_result = {.struct_size = sizeof(short_result)};
  const lf_status short_status = advance_with_limits(
      stopped, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio, 1607U,
      &short_result);
  stopped_ok &= short_status == LF_BUFFER_TOO_SMALL &&
                short_result.actual_units == 0U &&
                short_result.cumulative_units == 0U &&
                short_result.video_valid == 0U &&
                short_result.audio_valid == 0U;
  for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
    stopped_ok &= video[index] == VIDEO_SENTINEL;
  }
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    stopped_ok &= audio[index] == AUDIO_SENTINEL;
  }
  const lf_input release_again = {
      .struct_size = sizeof(release_again), .buttons = 0U};
  stopped_ok &= lf_set_input(stopped, &release_again) == LF_OK;
  reset_io(video, audio);
  lf_run_result release_result = {.struct_size = sizeof(release_result)};
  const lf_status release_status = advance_with_limits(
      stopped, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
      AUDIO_CAPACITY_SAMPLES, &release_result);
  stopped_ok &= release_status == LF_OK && release_result.actual_units == 0U &&
                release_result.cumulative_units == 0U &&
                release_result.stop_reason == LF_STOP_CORE_HALTED &&
                release_result.video_valid == 0U &&
                release_result.audio_valid == 0U;
  for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
    stopped_ok &= video[index] == VIDEO_SENTINEL;
  }
  for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
    stopped_ok &= audio[index] == AUDIO_SENTINEL;
  }

  stopped_ok &= lf_set_input(stopped, &retry_press) == LF_OK;
  reset_io(video, audio);
  lf_run_result resumed = {.struct_size = sizeof(resumed)};
  const lf_status resumed_status = advance_with_limits(
      stopped, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
      AUDIO_CAPACITY_SAMPLES, &resumed);
  stopped_ok &= resumed_status == LF_OK && resumed.actual_units == 1U &&
                resumed.cumulative_units == 1U &&
                resumed.stop_reason == LF_STOP_BUDGET_REACHED &&
                resumed.video_valid == 1U && resumed.audio_valid == 1U &&
                lf_gabbaboy_frame_matches_after_stop(video, VIDEO_STRIDE) &&
                resumed.audio_produced_samples % 2U == 0U &&
                resumed.audio_produced_samples <= AUDIO_CAPACITY_SAMPLES;
  for (size_t index = resumed.audio_produced_samples;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    stopped_ok &= audio[index] == AUDIO_SENTINEL;
  }
  (void)lf_destroy(&stopped);
  if (!stopped_ok) {
    return fail("STOP, zero-work, preflight, release-only, wake ordering, or resumed output contract failed");
  }

  if (lf_build_gabbaboy_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct the lockup fixture");
  }
  rom[0x0150U] = 0xD3U; /* DMG illegal opcode: lockup, not resumable STOP. */
  lf_instance *locked = NULL;
  if (!open_session(rom, sizeof(rom), &locked)) {
    return fail("could not load the lockup fixture");
  }
  int lockup_ok = 1;
  for (size_t attempt = 0U; attempt < 2U; ++attempt) {
    if (attempt == 1U) {
      const lf_input press = {
          .struct_size = sizeof(press), .buttons = UINT32_C(1)};
      lockup_ok &= lf_set_input(locked, &press) == LF_OK;
    }
    reset_io(video, audio);
    lf_run_result result = {.struct_size = sizeof(result)};
    const lf_status status = advance_with_limits(
        locked, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
        AUDIO_CAPACITY_SAMPLES, &result);
    lockup_ok &= status == LF_OK && result.actual_units == 0U &&
                 result.cumulative_units == 0U &&
                 result.stop_reason == LF_STOP_CORE_HALTED &&
                 result.video_valid == 0U && result.audio_valid == 0U;
    for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
      lockup_ok &= video[index] == VIDEO_SENTINEL;
    }
    for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
      lockup_ok &= audio[index] == AUDIO_SENTINEL;
    }
  }
  (void)lf_destroy(&locked);
  if (!lockup_ok) {
    return fail("illegal-opcode lockup was not reported as a non-resumable halted result");
  }

  (void)puts(
      "gabbaboy_source_input_stop: buttons=8 held=release=resume=stop,lockup=pass result=pass");
  return EXIT_SUCCESS;
}

static void repair_header_checksum(uint8_t *rom) {
  uint8_t checksum = 0U;
  for (size_t index = 0x0134U; index <= 0x014CU; ++index) {
    checksum = (uint8_t)(checksum - rom[index] - 1U);
  }
  rom[0x014DU] = checksum;
}

static int failed_load_preserves_state(lf_instance *instance,
                                       const lf_load_request *request,
                                       lf_status expected_status,
                                       uint32_t expected_loaded,
                                       const char *case_name) {
  lf_load_result result = {.struct_size = sizeof(result)};
  const lf_status status = lf_load(instance, request, &result);
  if (status != expected_status || result.loaded != expected_loaded ||
      (expected_loaded != 0U &&
       (result.content_size_bytes != LF_GABBABOY_FIXTURE_ROM_BYTES ||
        result.effective_configuration_id == NULL ||
        strcmp(result.effective_configuration_id,
               "gabbaboy-dmg-default") != 0)) ||
      (expected_loaded == 0U &&
       (result.content_size_bytes != 0U ||
        result.effective_configuration_id != NULL))) {
    (void)fprintf(stderr,
                  "gabbaboy_refusals: case=%s status=%d expected=%d loaded=%u expected_loaded=%u\n",
                  case_name, (int)status, (int)expected_status,
                  (unsigned)result.loaded, (unsigned)expected_loaded);
    return 0;
  }
  return 1;
}

static int verify_refusals(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t variant[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t media[16];
  uint8_t snapshot[16];
  lf_instance *target = NULL;
  lf_instance *control = NULL;
  const size_t rom_size = lf_build_gabbaboy_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom) || !open_session(rom, rom_size, &target) ||
      !open_session(rom, rom_size, &control)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return fail("could not prepare loaded and control sessions");
  }
  if (!advance_and_check(target, 1U,
                         LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES) ||
      !advance_and_check(control, 1U,
                         LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES)) {
    (void)lf_destroy(&target);
    (void)lf_destroy(&control);
    return fail("could not establish matching live continuations");
  }

  lf_load_request request = {
      .struct_size = sizeof(request),
      .content_data = rom,
      .content_size_bytes = rom_size,
  };
  int okay = 1;
  request.configuration_id = "not-a-profile-configuration";
  okay &= failed_load_preserves_state(target, &request, LF_UNSUPPORTED, 1U,
                                      "configuration");
  request.configuration_id = NULL;

  lf_load_request malformed = request;
  malformed.struct_size = 0U;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U,
                                      "request-size");
  malformed = request;
  malformed.content_data = NULL;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U,
                                      "null-content");
  malformed = request;
  malformed.content_size_bytes = 0U;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U, "empty");
  malformed = request;
  malformed.content_size_bytes = 1U;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U, "truncated");
  malformed = request;
  malformed.content_size_bytes = LF_GABBABOY_FIXTURE_ROM_BYTES + 1U;
  okay &= failed_load_preserves_state(target, &malformed, LF_LIMIT_EXCEEDED,
                                      1U, "oversized");

  memcpy(variant, rom, sizeof(variant));
  variant[0x014DU] ^= UINT8_C(1);
  malformed = request;
  malformed.content_data = variant;
  okay &= failed_load_preserves_state(target, &malformed,
                                      LF_INVALID_ARGUMENT, 1U,
                                      "bad-checksum");

  memcpy(variant, rom, sizeof(variant));
  variant[0x0147U] = 0x01U; /* MBC1 mapper, outside the selected ROM-only route. */
  repair_header_checksum(variant);
  malformed = request;
  malformed.content_data = variant;
  okay &= failed_load_preserves_state(target, &malformed, LF_UNSUPPORTED,
                                      1U, "mapper");

  memcpy(variant, rom, sizeof(variant));
  variant[0x0147U] = 0x08U; /* ROM+RAM cartridge type. */
  variant[0x0149U] = 0x02U;
  repair_header_checksum(variant);
  malformed = request;
  malformed.content_data = variant;
  okay &= failed_load_preserves_state(target, &malformed, LF_UNSUPPORTED,
                                      1U, "external-ram");

  memcpy(variant, rom, sizeof(variant));
  variant[0x0143U] = 0x80U; /* CGB-capable header. */
  repair_header_checksum(variant);
  malformed = request;
  malformed.content_data = variant;
  okay &= failed_load_preserves_state(target, &malformed, LF_UNSUPPORTED,
                                      1U, "cgb-header");

  memset(media, UINT8_C(0xA5), sizeof(media));
  lf_media_info media_info = {.struct_size = sizeof(media_info)};
  okay &= lf_copy_media(target, media, sizeof(media), &media_info) ==
          LF_UNSUPPORTED;
  const uint8_t save_bytes[4] = {0U, 1U, 2U, 3U};
  okay &= lf_import_media(target, "gabbaboy-save", save_bytes,
                          sizeof(save_bytes)) == LF_UNSUPPORTED;
  size_t snapshot_size = 0U;
  okay &= lf_get_snapshot_size(target, &snapshot_size) == LF_UNSUPPORTED;
  memset(snapshot, UINT8_C(0x5A), sizeof(snapshot));
  okay &= lf_capture_snapshot(target, snapshot, sizeof(snapshot)) ==
          LF_UNSUPPORTED;
  okay &= lf_restore_snapshot(target, snapshot, sizeof(snapshot)) ==
          LF_UNSUPPORTED;
  for (size_t index = 0U; index < sizeof(media); ++index) {
    okay &= media[index] == UINT8_C(0xA5);
  }
  for (size_t index = 0U; index < sizeof(snapshot); ++index) {
    okay &= snapshot[index] == UINT8_C(0x5A);
  }

  /* Each rejected replacement must leave the exact next frame intact. */
  okay &= advance_and_check(target, 2U,
                            LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES);
  okay &= advance_and_check(control, 2U,
                            LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES);
  (void)lf_destroy(&target);
  (void)lf_destroy(&control);
  if (!okay) {
    return fail("a malformed/unsupported replacement, media operation, or snapshot refusal changed the session");
  }

  lf_instance *unloaded = NULL;
  if (lf_create("gabbaboy-dmg-v1", NULL, &unloaded) != LF_OK ||
      unloaded == NULL) {
    return fail("could not create unloaded profile instance");
  }
  memcpy(variant, rom, sizeof(variant));
  variant[0x0147U] = 0x01U;
  repair_header_checksum(variant);
  malformed = (lf_load_request){
      .struct_size = sizeof(malformed),
      .content_data = variant,
      .content_size_bytes = sizeof(variant),
  };
  okay = failed_load_preserves_state(unloaded, &malformed, LF_UNSUPPORTED,
                                     0U, "unloaded-unsupported");
  malformed = (lf_load_request){
      .struct_size = sizeof(malformed),
      .content_data = rom,
      .content_size_bytes = sizeof(rom),
  };
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  okay &= lf_load(unloaded, &malformed, &load_result) == LF_OK &&
          load_result.loaded == 1U;
  okay &= advance_and_check(unloaded, 1U,
                            LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES);
  (void)lf_destroy(&unloaded);
  if (!okay) {
    return fail("an unloaded refusal changed load state or blocked valid recovery");
  }
  (void)puts("gabbaboy_source_refusals: loaded,unloaded,content,media,snapshot=pass result=pass");
  return EXIT_SUCCESS;
}

static int failed_advance_preserves_spans(lf_instance *instance,
                                          const lf_run_request *request,
                                          lf_status expected_status,
                                          uint64_t expected_cumulative) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  reset_io(video, audio);
  lf_run_request local_request = *request;
  if (local_request.video_data != NULL) {
    local_request.video_data = video;
  }
  if (local_request.audio_data != NULL) {
    local_request.audio_data = audio;
  }
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = lf_advance(instance, &local_request, &result);
  if (status != expected_status || result.actual_units != 0U ||
      result.cumulative_units != expected_cumulative ||
      result.video_valid != 0U || result.audio_valid != 0U) {
    (void)fprintf(stderr,
                  "gabbaboy_boundary_detail: status=%d expected=%d work=%u stride=%zu video_capacity=%zu audio_capacity=%zu actual=%u cumulative=%llu flags=%u/%u\n",
                  (int)status, (int)expected_status,
                  (unsigned)local_request.work_units,
                  local_request.video_stride_bytes,
                  local_request.video_capacity_bytes,
                  local_request.audio_capacity_samples,
                  (unsigned)result.actual_units,
                  (unsigned long long)result.cumulative_units,
                  (unsigned)result.video_valid, (unsigned)result.audio_valid);
    return 0;
  }
  if (result.stop_reason !=
      (expected_status == LF_OK ? LF_STOP_BUDGET_REACHED : LF_STOP_REJECTED)) {
    (void)fprintf(stderr,
                  "gabbaboy_boundary_detail: stop=%d expected_status=%d work=%u\n",
                  (int)result.stop_reason, (int)expected_status,
                  (unsigned)local_request.work_units);
    return 0;
  }
  if (local_request.video_data != NULL) {
    for (size_t index = 0U; index < VIDEO_STORAGE_BYTES; ++index) {
      if (video[index] != VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  if (local_request.audio_data != NULL) {
    for (size_t index = 0U; index < AUDIO_STORAGE_SAMPLES; ++index) {
      if (audio[index] != AUDIO_SENTINEL) {
        return 0;
      }
    }
  }
  return 1;
}

static int advance_base_with_limits(lf_instance *instance,
                                    size_t video_capacity,
                                    size_t video_stride,
                                    size_t audio_capacity) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  reset_io(video, audio);
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = advance_with_limits(
      instance, 1U, video, video_capacity, video_stride, audio,
      audio_capacity, &result);
  const size_t expected_extent =
      ((size_t)LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U) * video_stride +
      LF_GABBABOY_EXPECTED_FRAME_WIDTH;
  if (status != LF_OK || result.actual_units != 1U ||
      result.cumulative_units != 1U || result.stop_reason != LF_STOP_BUDGET_REACHED ||
      result.sampled_buttons != 0U || result.video_valid != 1U ||
      result.audio_valid != 1U || result.video_extent_bytes != expected_extent ||
      result.audio_produced_samples !=
          LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U ||
      !lf_gabbaboy_frame_matches_base(video, video_stride) ||
      audio[14] != LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7 || audio[15] != 0) {
    (void)fprintf(stderr,
                  "gabbaboy_boundary_detail: valid status=%d actual=%u cumulative=%llu extent=%zu expected_extent=%zu samples=%zu\n",
                  (int)status, (unsigned)result.actual_units,
                  (unsigned long long)result.cumulative_units,
                  result.video_extent_bytes, expected_extent,
                  result.audio_produced_samples);
    return 0;
  }
  for (size_t row = 0U; row < LF_GABBABOY_EXPECTED_FRAME_HEIGHT; ++row) {
    for (size_t column = LF_GABBABOY_EXPECTED_FRAME_WIDTH;
         column < video_stride; ++column) {
      if (video[row * video_stride + column] != VIDEO_SENTINEL) {
        return 0;
      }
    }
  }
  for (size_t index = result.audio_produced_samples;
       index < AUDIO_STORAGE_SAMPLES; ++index) {
    if (audio[index] != AUDIO_SENTINEL) {
      return 0;
    }
  }
  for (size_t index = expected_extent; index < VIDEO_STORAGE_BYTES; ++index) {
    if (video[index] != VIDEO_SENTINEL) {
      return 0;
    }
  }
  return 1;
}

static int verify_boundaries(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  if (lf_build_gabbaboy_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct boundary fixture");
  }
  lf_instance *instance = NULL;
  if (!open_session(rom, sizeof(rom), &instance)) {
    return fail("could not load boundary fixture");
  }
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 0U,
      .video_data = NULL,
      .video_capacity_bytes = 0U,
      .video_stride_bytes = 0U,
      .audio_data = NULL,
      .audio_capacity_samples = 0U,
  };
  int okay = failed_advance_preserves_spans(instance, &request, LF_OK, 0U);
  request.work_units = 2U;
  request.struct_size = 0U;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_INVALID_ARGUMENT, 0U);
  request.struct_size = sizeof(request);
  request.video_data = video;
  request.video_capacity_bytes = VIDEO_CAPACITY;
  request.video_stride_bytes = VIDEO_STRIDE;
  request.audio_data = audio;
  request.audio_capacity_samples = AUDIO_CAPACITY_SAMPLES;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_LIMIT_EXCEEDED, 0U);
  request.work_units = UINT32_MAX;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_LIMIT_EXCEEDED, 0U);
  request.work_units = 1U;
  request.video_data = NULL;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_INVALID_ARGUMENT, 0U);
  request.video_data = video;
  request.audio_data = NULL;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_INVALID_ARGUMENT, 0U);
  request.audio_data = audio;
  request.video_stride_bytes = 159U;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_INVALID_ARGUMENT, 0U);
  request.video_stride_bytes = VIDEO_STRIDE;
  request.video_capacity_bytes = VIDEO_REQUIRED_EXTENT - 1U;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_BUFFER_TOO_SMALL, 0U);
  const size_t preceding_rows =
      (size_t)LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U;
  const size_t multiply_overflow_stride = SIZE_MAX / preceding_rows + 1U;
  request.video_capacity_bytes = SIZE_MAX;
  request.video_stride_bytes = multiply_overflow_stride;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_LIMIT_EXCEEDED, 0U);
  const size_t add_overflow_stride =
      (SIZE_MAX - LF_GABBABOY_EXPECTED_FRAME_WIDTH) / preceding_rows + 1U;
  request.video_stride_bytes = add_overflow_stride;
  okay &= failed_advance_preserves_spans(instance, &request,
                                         LF_LIMIT_EXCEEDED, 0U);
  request.video_stride_bytes = VIDEO_STRIDE;
  request.video_capacity_bytes = VIDEO_CAPACITY;
  static const size_t audio_capacities[] = {0U, 1606U, 1607U,
                                             1608U, 1609U, 1610U};
  for (size_t index = 0U;
       index < sizeof(audio_capacities) / sizeof(audio_capacities[0]); ++index) {
    const size_t capacity = audio_capacities[index];
    if (capacity < AUDIO_CAPACITY_SAMPLES) {
      request.audio_capacity_samples = capacity;
      okay &= failed_advance_preserves_spans(instance, &request,
                                             LF_BUFFER_TOO_SMALL, 0U);
    }
  }
  okay &= advance_base_with_limits(instance, VIDEO_CAPACITY, VIDEO_STRIDE,
                                   AUDIO_CAPACITY_SAMPLES);
  (void)lf_destroy(&instance);
  if (!okay) {
    return fail("preflight boundary or arithmetic overflow returned the wrong status or touched output");
  }

  /* Each audio capacity has an independent fresh session. */
  for (size_t index = 0U;
       index < sizeof(audio_capacities) / sizeof(audio_capacities[0]); ++index) {
    const size_t capacity = audio_capacities[index];
    lf_instance *audio_instance = NULL;
    if (!open_session(rom, sizeof(rom), &audio_instance)) {
      return fail("could not create audio-capacity session");
    }
    if (capacity < AUDIO_CAPACITY_SAMPLES) {
      /* The first refusal must leave the machine at frame zero. */
      uint8_t local_video[VIDEO_STORAGE_BYTES];
      int16_t local_audio[AUDIO_STORAGE_SAMPLES];
      reset_io(local_video, local_audio);
      lf_run_request short_request = {
          .struct_size = sizeof(short_request),
          .work_units = 1U,
          .video_data = local_video,
          .video_capacity_bytes = VIDEO_CAPACITY,
          .video_stride_bytes = VIDEO_STRIDE,
          .audio_data = local_audio,
          .audio_capacity_samples = capacity,
      };
      const int retry_ok = failed_advance_preserves_spans(
                               audio_instance, &short_request,
                               LF_BUFFER_TOO_SMALL, 0U) &&
                           advance_base_with_limits(audio_instance,
                                                    VIDEO_CAPACITY,
                                                    VIDEO_STRIDE,
                                                    AUDIO_CAPACITY_SAMPLES);
      (void)lf_destroy(&audio_instance);
      if (!retry_ok) {
        return fail("short audio capacity advanced guest work or blocked a valid retry");
      }
    } else {
      const int frame_ok = advance_base_with_limits(
          audio_instance, VIDEO_CAPACITY, VIDEO_STRIDE, capacity);
      (void)lf_destroy(&audio_instance);
      if (!frame_ok) {
        return fail("an odd or exact scalar audio capacity corrupted output");
      }
    }
  }

  const size_t exact_extent =
      ((size_t)LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U) *
          (size_t)LF_GABBABOY_EXPECTED_FRAME_WIDTH +
      LF_GABBABOY_EXPECTED_FRAME_WIDTH;
  lf_instance *extent_instance = NULL;
  if (!open_session(rom, sizeof(rom), &extent_instance)) {
    return fail("could not create exact-extent session");
  }
  request = (lf_run_request){
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = exact_extent - 1U,
      .video_stride_bytes = LF_GABBABOY_EXPECTED_FRAME_WIDTH,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  okay = failed_advance_preserves_spans(extent_instance, &request,
                                        LF_BUFFER_TOO_SMALL, 0U);
  request.video_capacity_bytes = exact_extent;
  (void)lf_destroy(&extent_instance);
  if (!okay) {
    return fail("video extent minus one did not fail before guest work");
  }
  for (size_t extra = 0U; extra <= 1U; ++extra) {
    lf_instance *exact_instance = NULL;
    if (!open_session(rom, sizeof(rom), &exact_instance)) {
      return fail("could not create exact video-extent session");
    }
    const int frame_ok = advance_base_with_limits(
        exact_instance, exact_extent + extra,
        LF_GABBABOY_EXPECTED_FRAME_WIDTH, AUDIO_CAPACITY_SAMPLES);
    (void)lf_destroy(&exact_instance);
    if (!frame_ok) {
      return fail("exact or plus-one video extent failed");
    }
  }
  lf_instance *stride161_instance = NULL;
  const size_t stride161_extent =
      ((size_t)LF_GABBABOY_EXPECTED_FRAME_HEIGHT - 1U) * 161U +
      LF_GABBABOY_EXPECTED_FRAME_WIDTH;
  if (!open_session(rom, sizeof(rom), &stride161_instance)) {
    return fail("could not create 161-byte-stride session");
  }
  const int stride161_ok = advance_base_with_limits(
      stride161_instance, stride161_extent + 1U, 161U,
      AUDIO_CAPACITY_SAMPLES);
  (void)lf_destroy(&stride161_instance);
  if (!stride161_ok) {
    return fail("161-byte video stride did not preserve row/tail padding");
  }

  if (lf_build_gabbaboy_input_fixture(rom, sizeof(rom)) != sizeof(rom)) {
    return fail("could not construct invalid-input-mask fixture");
  }
  lf_instance *input_instance = NULL;
  if (!open_session(rom, sizeof(rom), &input_instance)) {
    return fail("could not load invalid-input-mask fixture");
  }
  const lf_input valid_button = {.struct_size = sizeof(valid_button),
                                 .buttons = UINT32_C(1)};
  const lf_input invalid_buttons = {.struct_size = sizeof(invalid_buttons),
                                    .buttons = UINT32_C(0x100)};
  lf_input invalid_size = {.struct_size = 0U, .buttons = UINT32_C(1)};
  okay = lf_set_input(input_instance, &valid_button) == LF_OK &&
         lf_set_input(input_instance, &invalid_size) == LF_INVALID_ARGUMENT &&
         lf_set_input(input_instance, &invalid_buttons) == LF_INVALID_ARGUMENT;
  for (uint64_t frame = 1U; frame <= 3U; ++frame) {
    okay &= advance_input_frame(input_instance, 1U, frame, video, audio);
  }
  okay &= lf_gabbaboy_input_frame_matches(video, VIDEO_STRIDE, 0U);
  (void)lf_destroy(&input_instance);
  if (!okay) {
    return fail("unsupported input bits were accepted or changed pending input");
  }
  (void)puts("gabbaboy_source_boundaries: work=0,1,2 audio=0,1606..1610 video=159,160,161 overflow=multiply,add result=pass");
  return EXIT_SUCCESS;
}

static int run_wrong_oracle(const char *kind) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  lf_instance *instance = NULL;
  if (lf_build_gabbaboy_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session(rom, sizeof(rom), &instance)) {
    return fail("could not create wrong-oracle control session");
  }
  reset_io(video, audio);
  lf_run_result result = {.struct_size = sizeof(result)};
  const lf_status status = advance_with_limits(
      instance, 1U, video, VIDEO_CAPACITY, VIDEO_STRIDE, audio,
      AUDIO_CAPACITY_SAMPLES, &result);
  if (status != LF_OK || result.actual_units != 1U ||
      result.cumulative_units != 1U || result.audio_produced_samples != 1606U) {
    (void)lf_destroy(&instance);
    return fail("positive route failed before the deliberate wrong oracle");
  }
  int mismatch = 0;
  if (strcmp(kind, "shade") == 0) {
    video[0] ^= UINT8_C(1);
    mismatch = !lf_gabbaboy_frame_matches_base(video, VIDEO_STRIDE);
  } else if (strcmp(kind, "channel") == 0) {
    for (size_t index = 0U; index < result.audio_produced_samples; index += 2U) {
      const int16_t left = audio[index];
      audio[index] = audio[index + 1U];
      audio[index + 1U] = left;
    }
    mismatch = audio[14] != LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7 ||
               audio[15] != 0;
  } else if (strcmp(kind, "count") == 0) {
    /* Deliberately confuse 803 sample frames with 803 scalar channel values. */
    mismatch = result.audio_produced_samples !=
               LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES;
  } else if (strcmp(kind, "progress") == 0) {
    /* Deliberately expect a second completed frame from the first call. */
    mismatch = result.cumulative_units != 2U;
  } else {
    (void)lf_destroy(&instance);
    return fail("unknown deliberate oracle mutation");
  }
  (void)lf_destroy(&instance);
  if (!mismatch) {
    return fail("deliberately false oracle unexpectedly matched");
  }
  (void)fprintf(stderr, "gabbaboy_oracle_mismatch: kind=%s\n", kind);
  return EXIT_FAILURE;
}

#define GABBABOY_BATTERY_EXTENT 8192U
#define GABBABOY_BATTERY_ID "gabbaboy-dmg-mbc1-battery-v1"

static int battery_advance_frame(lf_instance *instance,
                                 uint64_t expected_frame) {
  uint8_t video[VIDEO_STORAGE_BYTES];
  int16_t audio[AUDIO_STORAGE_SAMPLES];
  reset_io(video, audio);
  const lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = video,
      .video_capacity_bytes = VIDEO_CAPACITY,
      .video_stride_bytes = VIDEO_STRIDE,
      .audio_data = audio,
      .audio_capacity_samples = AUDIO_CAPACITY_SAMPLES,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  return lf_advance(instance, &request, &result) == LF_OK &&
         result.requested_units == 1U && result.actual_units == 1U &&
         result.overshoot_units == 0U &&
         result.stop_reason == LF_STOP_BUDGET_REACHED &&
         result.cumulative_units == expected_frame &&
         result.time_unit == LF_TIME_FRAME && result.video_valid == 1U &&
         result.audio_valid == 1U;
}

static int battery_media_matches(lf_instance *instance,
                                 uint8_t expected_first_byte,
                                 uint8_t *captured) {
  uint8_t local[GABBABOY_BATTERY_EXTENT];
  lf_media_info info = {.struct_size = sizeof(info)};
  uint8_t *destination = captured != NULL ? captured : local;
  if (lf_copy_media(instance, destination, GABBABOY_BATTERY_EXTENT, &info) !=
          LF_OK ||
      info.identity == NULL || strcmp(info.identity, GABBABOY_BATTERY_ID) != 0 ||
      info.extent_bytes != GABBABOY_BATTERY_EXTENT) {
    return 0;
  }
  for (size_t index = 0U; index < GABBABOY_BATTERY_EXTENT; ++index) {
    const uint8_t expected = index == 0U ? expected_first_byte : 0xFFU;
    if (destination[index] != expected) {
      return 0;
    }
  }
  return 1;
}

static int verify_battery_media(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  uint8_t saved[GABBABOY_BATTERY_EXTENT];
  uint32_t capability = 0U;
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *writer = NULL;
  lf_instance *restorer = NULL;
  if (lf_get_capability("gabbaboy-dmg-v1", NULL,
                        LF_CAP_IN_MEMORY_MEDIA_COPY, &capability) != LF_OK ||
      capability != 1U) {
    return fail("battery-media assertion: DMG profile must advertise caller-owned media copy");
  }
  if (lf_get_profile("gabbaboy-dmg-v1", NULL, &profile) != LF_OK ||
      profile.behavior_revision != 2U || profile.media_extent_bytes != 0U) {
    return fail("battery-media assertion: content-dependent profile extent and revision differ");
  }
  if (lf_build_gabbaboy_battery_fixture(rom, sizeof(rom)) != sizeof(rom) ||
      !open_session(rom, sizeof(rom), &writer) ||
      !open_session(rom, sizeof(rom), &restorer)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: exact generated MBC1 cartridge was not admitted");
  }
  if (!battery_media_matches(writer, 0xFFU, NULL)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: initial full span was not erased");
  }
  if (!battery_advance_frame(writer, 1U) ||
      !battery_media_matches(writer, 0x00U, NULL)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: first completed guest checkpoint was not zero");
  }
  if (!battery_advance_frame(writer, 2U) ||
      !battery_media_matches(writer, 0x01U, saved)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: next guest checkpoint was not one");
  }
  if (lf_import_media(restorer, GABBABOY_BATTERY_ID, saved, sizeof(saved)) !=
          LF_OK ||
      !battery_media_matches(restorer, 0x01U, NULL) ||
      !battery_advance_frame(restorer, 1U) ||
      !battery_media_matches(restorer, 0x02U, NULL)) {
    (void)lf_destroy(&writer);
    (void)lf_destroy(&restorer);
    return fail("battery-media assertion: fresh instance did not restore one and continue to two");
  }
  (void)lf_destroy(&writer);
  (void)lf_destroy(&restorer);
  (void)puts("gabbaboy_source_battery_media: extent=8192 checkpoints=erased,0,1,restore-1,2 result=pass");
  return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
  if (argc == 2 && strcmp(argv[1], "--battery-media") == 0) {
    return verify_battery_media();
  }
  if (argc == 2 && strcmp(argv[1], "--input-stop") == 0) {
    return verify_input_and_stop();
  }
  if (argc == 2 && strcmp(argv[1], "--refusals") == 0) {
    return verify_refusals();
  }
  if (argc == 2 && strcmp(argv[1], "--boundaries") == 0) {
    return verify_boundaries();
  }
  if (argc == 3 && strcmp(argv[1], "--oracle-negative") == 0) {
    return run_wrong_oracle(argv[2]);
  }
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t rom_size = lf_build_gabbaboy_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom)) {
    return fail("fixture construction failed");
  }
  if (lf_get_profile("gabbaboy-dmg-v1", NULL, &profile) != LF_OK ||
      !profile_matches(&profile) || !capabilities_match()) {
    return fail("public profile or capability declaration differed from the measured route");
  }
  const char *const build_id = profile.build_id;
  profile.struct_size = sizeof(profile);
  if (lf_get_profile("gabbaboy-dmg-v1", "unknown-configuration", &profile) !=
          LF_UNSUPPORTED ||
      profile.profile_id != NULL ||
      lf_get_profile("gabbaboy-cgb-v1", NULL, &profile) != LF_INVALID_ARGUMENT) {
    return fail("unsupported profile configuration was not refused");
  }
  if (lf_create("gabbaboy-dmg-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    return fail("could not create the selected public DMG profile");
  }
  lf_load_request load_request = {
      .struct_size = sizeof(load_request),
      .content_data = rom,
      .content_size_bytes = rom_size,
      .configuration_id = NULL,
  };
  lf_load_result load_result = {.struct_size = sizeof(load_result)};
  if (lf_load(instance, &load_request, &load_result) != LF_OK ||
      load_result.loaded != 1U || load_result.content_size_bytes != rom_size ||
      load_result.effective_configuration_id == NULL ||
      strcmp(load_result.effective_configuration_id,
             "gabbaboy-dmg-default") != 0) {
    (void)lf_destroy(&instance);
    return fail("generated ROM did not load with the declared configuration");
  }
  const lf_input input = {
      .struct_size = sizeof(input),
      .buttons = 0U,
  };
  if (lf_set_input(instance, &input) != LF_OK) {
    (void)lf_destroy(&instance);
    return fail("public logical input was rejected");
  }
  if (!advance_and_check(instance, 1U,
                         LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES)) {
    (void)lf_destroy(&instance);
    return fail("first public frame, pixels, stereo PCM or bounded spans differed");
  }
  if (!advance_and_check(instance, 2U,
                         LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES)) {
    (void)lf_destroy(&instance);
    return fail("steady public frame, pixels, stereo PCM or progress differed");
  }
  if (lf_destroy(&instance) != LF_OK || instance != NULL) {
    return fail("public instance was not destroyed");
  }
  (void)printf(
      "gabbaboy_source_session: source=%s profile=gabbaboy-dmg-v1 "
      "configuration=gabbaboy-dmg-default interval=140448 audio=stereo-s16 result=pass\n",
      LIBFUTURO_GABBABOY_SOURCE_REVISION);
  (void)printf("gabbaboy_build_id: %s\n", build_id);
  return EXIT_SUCCESS;
}
