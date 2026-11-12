#include "gabbaboy_fixture.h"
#include "gabbaboy_oracle.h"

#include <gabbaboy/gabbaboy.h>

#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int fail(const char *message) {
  fprintf(stderr, "gabbaboy feasibility: %s\n", message);
  return EXIT_FAILURE;
}

static int audio_oracle_matches(const gbb_audio_frame *audio, size_t count) {
  return audio != NULL && count == LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES &&
         audio[7].left == LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7 &&
         audio[7].right == 0;
}

static int verify_public_av(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t rom_size = lf_build_gabbaboy_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom)) {
    return fail("fixture construction failed");
  }

  gbb_instance *instance = NULL;
  if (gbb_create(GBB_PROFILE_DMG_CPU_B, &instance) != GBB_OK ||
      instance == NULL) {
    return fail("could not create DMG-CPU-B instance");
  }
  if (gbb_load_rom(instance, rom, rom_size) != GBB_OK) {
    gbb_destroy(instance);
    return fail("could not load generated 32 KiB ROM-only fixture");
  }

  gbb_audio_frame audio[805];
  size_t audio_count = 0U;
  const gbb_run_result first =
      gbb_run_audio(instance, UINT64_C(140448), audio, 804U, &audio_count);
  uint8_t pixels[160U * 144U];
  gbb_frame_info first_frame = {0};
  const gbb_error first_copy =
      gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &first_frame);
  if (first.reason != GBB_STOP_BUDGET ||
      first.consumed_half_dots != 140448U || first_copy != GBB_OK ||
      first_frame.width != LF_GABBABOY_EXPECTED_FRAME_WIDTH ||
      first_frame.height != LF_GABBABOY_EXPECTED_FRAME_HEIGHT ||
      first_frame.generation != 1U ||
      first_frame.completion_half_dots !=
          LF_GABBABOY_EXPECTED_FIRST_FRAME_HALF_DOTS) {
    gbb_destroy(instance);
    return fail("first bounded run did not produce its expected completed frame");
  }
  if (!lf_gabbaboy_frame_matches_base(pixels,
                                      LF_GABBABOY_EXPECTED_FRAME_WIDTH)) {
    gbb_destroy(instance);
    return fail("frame did not match the independently derived shade oracle");
  }
  uint8_t wrong_frame[sizeof(pixels)];
  memcpy(wrong_frame, pixels, sizeof(wrong_frame));
  wrong_frame[0] = 0U;
  if (lf_gabbaboy_frame_matches_base(wrong_frame,
                                     LF_GABBABOY_EXPECTED_FRAME_WIDTH)) {
    gbb_destroy(instance);
    return fail("wrong-shade negative control passed the frame oracle");
  }
  if (!audio_oracle_matches(audio, audio_count)) {
    gbb_destroy(instance);
    return fail("first stereo output missed the independent count/sample oracle");
  }
  if (audio_oracle_matches(audio, audio_count + 1U)) {
    gbb_destroy(instance);
    return fail("wrong-audio-count negative control passed the audio oracle");
  }
  int right_nonzero = 0;
  for (size_t i = 0U; i < audio_count; ++i) {
    right_nonzero |= audio[i].right != 0;
  }
  if (right_nonzero) {
    gbb_destroy(instance);
    return fail("fixture unexpectedly routed audio to the right channel");
  }
  gbb_audio_frame swapped_audio[sizeof(audio) / sizeof(audio[0])];
  for (size_t i = 0U; i < audio_count; ++i) {
    swapped_audio[i].left = audio[i].right;
    swapped_audio[i].right = audio[i].left;
  }
  if (audio_oracle_matches(swapped_audio, audio_count)) {
    gbb_destroy(instance);
    return fail("swapped-channel negative control passed the audio oracle");
  }

  size_t second_audio_count = 0U;
  const gbb_run_result second =
      gbb_run_audio(instance, UINT64_C(140448), audio, 804U,
                    &second_audio_count);
  gbb_frame_info second_frame = {0};
  const gbb_error second_copy =
      gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &second_frame);
  if (second.reason != GBB_STOP_BUDGET ||
      second.consumed_half_dots != 140448U ||
      second_audio_count != LF_GABBABOY_EXPECTED_SECOND_AUDIO_FRAMES ||
      second_copy != GBB_OK ||
      !lf_gabbaboy_frame_follows(
          first_frame.generation, second_frame.generation,
          first_frame.completion_half_dots, second_frame.completion_half_dots,
          LF_GABBABOY_EXPECTED_FRAME_INTERVAL_HALF_DOTS)) {
    gbb_destroy(instance);
    return fail("steady frame or audio phase did not match the independent oracle");
  }
  if (lf_gabbaboy_frame_follows(
          first_frame.generation, first_frame.generation,
          first_frame.completion_half_dots, second_frame.completion_half_dots,
          LF_GABBABOY_EXPECTED_FRAME_INTERVAL_HALF_DOTS)) {
    gbb_destroy(instance);
    return fail("wrong-progress negative control passed the frame oracle");
  }

  audio[803] = (gbb_audio_frame){INT16_C(1234), INT16_C(-5678)};
  size_t exact_audio_count = 0U;
  const gbb_run_result exact_capacity =
      gbb_run_audio(instance, UINT64_C(140448), audio, 803U,
                    &exact_audio_count);
  if (exact_capacity.reason != GBB_STOP_BUDGET ||
      exact_capacity.consumed_half_dots != 140448U ||
      exact_audio_count != 803U || audio[803].left != INT16_C(1234) ||
      audio[803].right != INT16_C(-5678)) {
    gbb_destroy(instance);
    return fail("exact stereo-frame capacity did not complete without touching its canary");
  }

  size_t short_audio_count = 0U;
  audio[803] = (gbb_audio_frame){INT16_C(1234), INT16_C(-5678)};
  const gbb_run_result short_capacity =
      gbb_run_audio(instance, UINT64_C(140448), audio, 803U,
                    &short_audio_count);
  if (short_capacity.reason != GBB_STOP_OUTPUT_FULL ||
      short_capacity.consumed_half_dots == 0U ||
      short_capacity.consumed_half_dots >= 140448U ||
      short_audio_count != 803U || audio[803].left != INT16_C(1234) ||
      audio[803].right != INT16_C(-5678)) {
    gbb_destroy(instance);
    return fail("insufficient stereo-frame capacity was not bounded at its canary");
  }

  gbb_input_clock clock = {0};
  clock.struct_size = sizeof(clock);
  if (gbb_get_input_clock(instance, &clock) != GBB_OK) {
    gbb_destroy(instance);
    return fail("could not read the public input clock");
  }
  printf("public_av source=a3f3390451f9a893aa47475f15a722ada86daaa6 rom=%zu "
         "first={consumed:%" PRIu64 " samples:%zu completion:%" PRIu64 "} "
         "steady={consumed:%" PRIu64 " samples:%zu completion:%" PRIu64 "} "
         "short={reason:%d consumed:%" PRIu64 " samples:%zu} now=%" PRIu64 "\n",
         rom_size, first.consumed_half_dots, audio_count,
         first_frame.completion_half_dots, second.consumed_half_dots,
         second_audio_count, second_frame.completion_half_dots,
         (int)short_capacity.reason, short_capacity.consumed_half_dots,
         short_audio_count,
         clock.now_half_dots);
  gbb_destroy(instance);
  return EXIT_SUCCESS;
}

static int verify_stop_wake(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t rom_size = lf_build_gabbaboy_stop_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom)) {
    return fail("STOP fixture construction failed");
  }

  gbb_instance *instance = NULL;
  if (gbb_create(GBB_PROFILE_DMG_CPU_B, &instance) != GBB_OK ||
      instance == NULL || gbb_load_rom(instance, rom, rom_size) != GBB_OK) {
    if (instance != NULL) {
      gbb_destroy(instance);
    }
    return fail("could not create and load STOP fixture");
  }

  gbb_audio_frame audio[805];
  size_t audio_count = 0U;
  const gbb_run_result entry =
      gbb_run_audio(instance, UINT64_C(140448), audio, 804U, &audio_count);
  uint8_t pixels[160U * 144U];
  memset(pixels, 0xA5, sizeof(pixels));
  gbb_frame_info frame = {0};
  if (entry.reason != GBB_STOP_STOPPED ||
      entry.consumed_half_dots == 0U ||
      entry.consumed_half_dots >= 140448U ||
      gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &frame) !=
          GBB_FRAME_NOT_READY || pixels[0] != 0xA5U) {
    gbb_destroy(instance);
    return fail("STOP did not return before LCD enable without mutating unavailable output");
  }

  const gbb_run_result no_wake =
      gbb_run_audio(instance, UINT64_C(140448), audio, 804U, &audio_count);
  if (no_wake.reason != GBB_STOP_STOPPED ||
      no_wake.consumed_half_dots != 140448U || audio_count != 0U ||
      gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &frame) !=
          GBB_FRAME_NOT_READY || pixels[0] != 0xA5U) {
    gbb_destroy(instance);
    return fail("STOP wait advanced output without a wake");
  }

  gbb_input_clock clock = {0};
  clock.struct_size = sizeof(clock);
  if (gbb_get_input_clock(instance, &clock) != GBB_OK) {
    gbb_destroy(instance);
    return fail("could not read stopped input clock");
  }
  const gbb_input_event release = {
      clock.now_half_dots, GBB_INPUT_BUTTON_RELEASE, GBB_BUTTON_A};
  if (gbb_queue_events(instance, &release, 1U) != GBB_OK) {
    gbb_destroy(instance);
    return fail("release-only event admission failed");
  }
  const gbb_run_result release_wait =
      gbb_run_audio(instance, UINT64_C(140448), audio, 804U, &audio_count);
  if (release_wait.reason != GBB_STOP_STOPPED ||
      release_wait.consumed_half_dots != 140448U || audio_count != 0U ||
      gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &frame) !=
          GBB_FRAME_NOT_READY || pixels[0] != 0xA5U) {
    gbb_destroy(instance);
    return fail("release-only input incorrectly woke STOP");
  }

  clock.struct_size = sizeof(clock);
  if (gbb_get_input_clock(instance, &clock) != GBB_OK) {
    gbb_destroy(instance);
    return fail("could not read input clock before explicit STOP wake");
  }
  const gbb_input_event wake_events[] = {
      {clock.now_half_dots, GBB_INPUT_BUTTON_PRESS, GBB_BUTTON_A},
      {clock.now_half_dots, GBB_INPUT_STOP_WAKE, 1U}};
  if (gbb_queue_events(instance, wake_events,
                       sizeof(wake_events) / sizeof(wake_events[0])) != GBB_OK) {
    gbb_destroy(instance);
    return fail("ordered button-press then STOP_WAKE admission failed");
  }
  const gbb_run_result resumed =
      gbb_run_audio(instance, UINT64_C(140448), audio, 804U, &audio_count);
  if (resumed.reason != GBB_STOP_BUDGET ||
      resumed.consumed_half_dots != 140448U ||
      gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &frame) != GBB_OK ||
      !lf_gabbaboy_frame_matches_after_stop(
          pixels, LF_GABBABOY_EXPECTED_FRAME_WIDTH)) {
    gbb_destroy(instance);
    return fail("press plus explicit STOP_WAKE did not resume into the expected frame");
  }
  printf("stop entry=%" PRIu64 " no_wake=%" PRIu64 " release=%" PRIu64
         " resumed=%" PRIu64 " frame=%" PRIu64 " generation=%" PRIu64 "\n",
         entry.consumed_half_dots, no_wake.consumed_half_dots,
         release_wait.consumed_half_dots, resumed.consumed_half_dots,
         frame.completion_half_dots, frame.generation);
  gbb_destroy(instance);
  return EXIT_SUCCESS;
}

static int verify_input_buttons(void) {
  static const gbb_button logical_order[8] = {
      GBB_BUTTON_A, GBB_BUTTON_B, GBB_BUTTON_SELECT, GBB_BUTTON_START,
      GBB_BUTTON_UP, GBB_BUTTON_DOWN, GBB_BUTTON_LEFT, GBB_BUTTON_RIGHT};
  static const uint8_t expected_button_rows[8] = {
      0xDEU, 0xDDU, 0xDBU, 0xD7U, 0xDFU, 0xDFU, 0xDFU, 0xDFU};
  static const uint8_t expected_direction_rows[8] = {
      0xEFU, 0xEFU, 0xEFU, 0xEFU, 0xEBU, 0xE7U, 0xEDU, 0xEEU};
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t rom_size =
      lf_build_gabbaboy_input_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom)) {
    return fail("input fixture construction failed");
  }

  for (size_t button_index = 0U; button_index < 8U; ++button_index) {
    gbb_instance *instance = NULL;
    if (gbb_create(GBB_PROFILE_DMG_CPU_B, &instance) != GBB_OK ||
        instance == NULL || gbb_load_rom(instance, rom, rom_size) != GBB_OK) {
      if (instance != NULL) {
        gbb_destroy(instance);
      }
      return fail("could not create and load input fixture");
    }
    const gbb_input_event press = {
        0U, GBB_INPUT_BUTTON_PRESS, (uint8_t)logical_order[button_index]};
    if (gbb_queue_events(instance, &press, 1U) != GBB_OK) {
      gbb_destroy(instance);
      return fail("logical-button press admission failed");
    }
    const gbb_run_result first =
        gbb_run(instance, UINT64_C(140448), NULL, 0U);
    uint8_t pixels[160U * 144U];
    gbb_frame_info frame1 = {0};
    const gbb_error copied1 =
        gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &frame1);
    const gbb_run_result second =
        gbb_run(instance, UINT64_C(140448), NULL, 0U);
    gbb_frame_info frame2 = {0};
    const gbb_error copied2 =
        gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &frame2);
    const gbb_run_result third =
        gbb_run(instance, UINT64_C(140448), NULL, 0U);
    gbb_frame_info frame3 = {0};
    const gbb_error copied =
        gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &frame3);
    if (first.reason != GBB_STOP_BUDGET ||
        first.consumed_half_dots > 140448U || copied1 != GBB_OK ||
        second.reason != GBB_STOP_BUDGET ||
        second.consumed_half_dots > 140448U || copied2 != GBB_OK ||
        third.reason != GBB_STOP_BUDGET ||
        third.consumed_half_dots > 140448U ||
        copied != GBB_OK ||
        gbb_peek_ram(instance, 0xC000U) != expected_button_rows[button_index] ||
        gbb_peek_ram(instance, 0xC001U) != expected_direction_rows[button_index] ||
        gbb_peek_ram(instance, 0xC002U) != 0x5AU ||
        frame1.generation != 1U || frame2.generation != 2U ||
        frame3.generation != 3U ||
        frame2.completion_half_dots - frame1.completion_half_dots != 140448U ||
        frame3.completion_half_dots - frame2.completion_half_dots != 140448U ||
        !lf_gabbaboy_input_frame_matches(
            pixels, LF_GABBABOY_EXPECTED_FRAME_WIDTH, button_index)) {
      fprintf(stderr, "button_index=%zu first={%d,%" PRIu64 "} second={%d,%" PRIu64
              "} copy=%d joyp=%02X dir=%02X marker=%02X generation=%" PRIu64 " cells=",
              button_index, (int)first.reason, first.consumed_half_dots,
              (int)second.reason, second.consumed_half_dots,
              (int)copied, (unsigned)gbb_peek_ram(instance, 0xC000U),
              (unsigned)gbb_peek_ram(instance, 0xC001U),
              (unsigned)gbb_peek_ram(instance, 0xC002U),
              frame3.generation);
      if (copied == GBB_OK) {
        for (size_t cell = 0U; cell < 8U; ++cell) {
          fprintf(stderr, "%s%u", cell == 0U ? "" : ",",
                  (unsigned)pixels[cell * 8U]);
        }
      }
      fputc('\n', stderr);
      gbb_destroy(instance);
      return fail("a logical button did not select its unique visible indicator");
    }
    if (button_index == 0U) {
      printf("input_frame consumption=%" PRIu64 ",%" PRIu64 ",%" PRIu64
             " completions=%" PRIu64 ",%" PRIu64 ",%" PRIu64 "\n",
             first.consumed_half_dots, second.consumed_half_dots,
             third.consumed_half_dots, frame1.completion_half_dots,
             frame2.completion_half_dots, frame3.completion_half_dots);
    }
    gbb_destroy(instance);
  }

  gbb_instance *all_instance = NULL;
  if (gbb_create(GBB_PROFILE_DMG_CPU_B, &all_instance) != GBB_OK ||
      all_instance == NULL ||
      gbb_load_rom(all_instance, rom, rom_size) != GBB_OK) {
    if (all_instance != NULL) {
      gbb_destroy(all_instance);
    }
    return fail("could not create and load simultaneous-input fixture");
  }
  gbb_input_event all_presses[8];
  for (size_t i = 0U; i < 8U; ++i) {
    all_presses[i] =
        (gbb_input_event){0U, GBB_INPUT_BUTTON_PRESS, (uint8_t)logical_order[i]};
  }
  if (gbb_queue_events(all_instance, all_presses, 8U) != GBB_OK) {
    gbb_destroy(all_instance);
    return fail("simultaneous eight-button batch was rejected");
  }
  const gbb_run_result all_first =
      gbb_run(all_instance, UINT64_C(140448), NULL, 0U);
  const gbb_run_result all_second =
      gbb_run(all_instance, UINT64_C(140448), NULL, 0U);
  if (all_first.reason != GBB_STOP_BUDGET ||
      all_first.consumed_half_dots != 140448U ||
      all_second.reason != GBB_STOP_BUDGET ||
      all_second.consumed_half_dots != 140448U) {
    fprintf(stderr, "all-button budgets first={%d,%" PRIu64 "} second={%d,%" PRIu64 "}\n",
            (int)all_first.reason, all_first.consumed_half_dots,
            (int)all_second.reason, all_second.consumed_half_dots);
    gbb_destroy(all_instance);
    return fail("simultaneous eight-button input run did not complete two budgets");
  }
  uint8_t all_pixels[160U * 144U];
  gbb_frame_info all_frame = {0};
  if (gbb_copy_frame(all_instance, all_pixels, sizeof(all_pixels), 160U,
                     &all_frame) != GBB_OK || all_frame.generation != 2U ||
      !lf_gabbaboy_all_inputs_frame_matches(
          all_pixels, LF_GABBABOY_EXPECTED_FRAME_WIDTH)) {
    gbb_destroy(all_instance);
    return fail("simultaneous eight-button batch did not render all indicators");
  }
  gbb_destroy(all_instance);
  printf("input_buttons tested=8 individually and together; order=A,B,Select,Start,Up,Down,Left,Right\n");
  return EXIT_SUCCESS;
}

static int verify_audio_phase_cycle(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t rom_size = lf_build_gabbaboy_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom)) {
    return fail("phase-cycle fixture construction failed");
  }
  gbb_instance *instance = NULL;
  if (gbb_create(GBB_PROFILE_DMG_CPU_B, &instance) != GBB_OK ||
      instance == NULL || gbb_load_rom(instance, rom, rom_size) != GBB_OK) {
    if (instance != NULL) {
      gbb_destroy(instance);
    }
    return fail("could not create and load phase-cycle fixture");
  }

  gbb_audio_frame audio[804];
  uint64_t total_samples = 0U;
  size_t saw_803 = 0U;
  size_t saw_804 = 0U;
  for (size_t interval = 0U; interval < 2048U; ++interval) {
    size_t produced = 0U;
    const gbb_run_result result =
        gbb_run_audio(instance, UINT64_C(140448), audio, 804U, &produced);
    if (result.reason != GBB_STOP_BUDGET ||
        result.consumed_half_dots != 140448U || produced > 804U ||
        (produced != 803U && produced != 804U)) {
      gbb_destroy(instance);
      return fail("2048-interval phase cycle returned an unexpected run or sample count");
    }
    total_samples += (uint64_t)produced;
    saw_803 += produced == 803U ? 1U : 0U;
    saw_804 += produced == 804U ? 1U : 0U;
  }
  gbb_input_clock clock = {0};
  clock.struct_size = sizeof(clock);
  if (gbb_get_input_clock(instance, &clock) != GBB_OK ||
      total_samples != UINT64_C(1645875) || saw_803 == 0U || saw_804 == 0U ||
      clock.now_half_dots != UINT64_C(287637504)) {
    gbb_destroy(instance);
    return fail("2048-interval phase cycle did not conserve the rational sample count");
  }
  printf("audio_phase_cycle intervals=2048 samples=%" PRIu64
         " counts_803=%zu counts_804=%zu now=%" PRIu64 "\n",
         total_samples, saw_803, saw_804, clock.now_half_dots);
  gbb_destroy(instance);
  return EXIT_SUCCESS;
}

static int verify_input_budget_debt_cycle(void) {
  uint8_t rom[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t rom_size =
      lf_build_gabbaboy_input_fixture(rom, sizeof(rom));
  if (rom_size != sizeof(rom)) {
    return fail("budget-debt fixture construction failed");
  }
  gbb_instance *instance = NULL;
  if (gbb_create(GBB_PROFILE_DMG_CPU_B, &instance) != GBB_OK ||
      instance == NULL || gbb_load_rom(instance, rom, rom_size) != GBB_OK) {
    if (instance != NULL) {
      gbb_destroy(instance);
    }
    return fail("could not create and load budget-debt fixture");
  }

  uint8_t pixels[160U * 144U];
  gbb_audio_frame audio[804];
  uint64_t debt = 0U;
  uint64_t maximum_debt = 0U;
  uint64_t total_consumed = 0U;
  uint64_t total_audio_frames = 0U;
  uint64_t previous_completion = 0U;
  for (uint64_t interval = 0U; interval < 2048U; ++interval) {
    const uint64_t request = UINT64_C(140448) + debt;
    size_t audio_frames = 0U;
    const gbb_run_result result =
        gbb_run_audio(instance, request, audio, 804U, &audio_frames);
    if (result.reason != GBB_STOP_BUDGET || result.consumed_half_dots == 0U ||
        request > UINT64_C(140495) || result.consumed_half_dots > request ||
        audio_frames > 804U) {
      gbb_destroy(instance);
      return fail("budget-debt cycle returned an invalid run result");
    }
    debt = request - result.consumed_half_dots;
    if (debt >= 48U) {
      gbb_destroy(instance);
      return fail("instruction-tail debt reached the pinned 48-half-dot bound");
    }
    total_consumed += result.consumed_half_dots;
    total_audio_frames += (uint64_t)audio_frames;
    if (debt > maximum_debt) {
      maximum_debt = debt;
    }
    gbb_frame_info frame = {0};
    if (gbb_copy_frame(instance, pixels, sizeof(pixels), 160U, &frame) != GBB_OK ||
        frame.generation != interval + 1U ||
        (interval != 0U &&
         frame.completion_half_dots - previous_completion != 140448U)) {
      gbb_destroy(instance);
      return fail("carried instruction tail lost the exact generated-frame cadence");
    }
    previous_completion = frame.completion_half_dots;
  }
  gbb_input_clock clock = {0};
  clock.struct_size = sizeof(clock);
  const uint64_t expected_audio_frames =
      (total_consumed * UINT64_C(48000)) / UINT64_C(8388608);
  if (gbb_get_input_clock(instance, &clock) != GBB_OK ||
      clock.now_half_dots != total_consumed ||
      total_consumed + debt != UINT64_C(287637504) ||
      total_audio_frames != expected_audio_frames) {
    gbb_destroy(instance);
    return fail("budget-debt cycle failed to conserve guest time and audio phase");
  }
  printf("input_budget_debt intervals=2048 max_debt=%" PRIu64
         " final_debt=%" PRIu64 " consumed=%" PRIu64
         " audio_frames=%" PRIu64 " last_frame=%" PRIu64 "\n",
         maximum_debt, debt, total_consumed, total_audio_frames,
         previous_completion);
  gbb_destroy(instance);
  return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
  if (argc == 2 && strcmp(argv[1], "--audio-phase-cycle") == 0) {
    return verify_audio_phase_cycle();
  }
  if (argc == 2 && strcmp(argv[1], "--input-budget-debt-cycle") == 0) {
    return verify_input_budget_debt_cycle();
  }
  if (argc != 1) {
    return fail("usage: gabbaboy_probe [--audio-phase-cycle|--input-budget-debt-cycle]");
  }
  if (verify_public_av() != EXIT_SUCCESS) {
    return EXIT_FAILURE;
  }
  if (verify_stop_wake() != EXIT_SUCCESS) {
    return EXIT_FAILURE;
  }
  return verify_input_buttons();
}
