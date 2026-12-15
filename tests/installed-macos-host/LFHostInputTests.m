/* SPDX-License-Identifier: MIT */
#import "LFHost.h"
#import "LFHostSessionTesting.h"
#import "LFInputState.h"

#include "muhtari_oracle.h"
#include "muhtari_select_fixture.h"
#include "muhtari_select_oracle.h"
#include "muhtari_two_button_fixture.h"
#if defined(LF_HOST_DUAL_PROFILE)
#include "gabbaboy_fixture.h"
#include "gabbaboy_oracle.h"
#endif

#include <errno.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef struct {
  unsigned short keyCode;
  NSString *characters;
  uint32_t bit;
} LFNativeKey;

typedef struct {
  uint32_t buttons;
  uint8_t color;
} LFInputOracleCase;

enum { LF_HOST_INPUT_SAMPLE_LIMIT = 4096 };

static int fail(const char *message);

static const LFNativeKey kKeys[] = {
    {126U, @"\uF700", UINT32_C(0x0010)},
    {125U, @"\uF701", UINT32_C(0x0020)},
    {123U, @"\uF702", UINT32_C(0x0040)},
    {124U, @"\uF703", UINT32_C(0x0080)},
    {49U, @" ", UINT32_C(0x0001)},
    {7U, @"x", UINT32_C(0x0002)},
    {3U, @"f", UINT32_C(0x0100)},
    {5U, @"g", UINT32_C(0x0200)},
    {13U, @"w", UINT32_C(0x1000)},
    {1U, @"s", UINT32_C(0x2000)},
    {0U, @"a", UINT32_C(0x4000)},
    {2U, @"d", UINT32_C(0x8000)},
    {15U, @"r", LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET},
};

static const LFInputOracleCase kCases[] = {
    {UINT32_C(0x1000), LF_MUHTARI_ORACLE_PORT1_UP_COLOR},
    {UINT32_C(0x0000), LF_MUHTARI_ORACLE_RELEASED_COLOR},
    {UINT32_C(0x2000), LF_MUHTARI_ORACLE_PORT1_DOWN_COLOR},
    {UINT32_C(0x4000), LF_MUHTARI_ORACLE_PORT1_LEFT_COLOR},
    {UINT32_C(0x8000), LF_MUHTARI_ORACLE_PORT1_RIGHT_COLOR},
    {UINT32_C(0x0100), LF_MUHTARI_ORACLE_PORT1_FIRE_COLOR},
    {UINT32_C(0x0010), LF_MUHTARI_ORACLE_PORT0_UP_COLOR},
    {UINT32_C(0x0020), LF_MUHTARI_ORACLE_PORT0_DOWN_COLOR},
    {UINT32_C(0x0040), LF_MUHTARI_ORACLE_PORT0_LEFT_COLOR},
    {UINT32_C(0x0080), LF_MUHTARI_ORACLE_PORT0_RIGHT_COLOR},
    {UINT32_C(0x0001), LF_MUHTARI_ORACLE_PORT0_FIRE_COLOR},
    {UINT32_C(0x0101), LF_MUHTARI_ORACLE_BOTH_FIRE_COLOR},
    {UINT32_C(0x2010), LF_MUHTARI_ORACLE_PORT0_UP_COLOR},
    {UINT32_C(0x2010), LF_MUHTARI_ORACLE_PORT0_UP_COLOR},
    {UINT32_C(0x8000), LF_MUHTARI_ORACLE_PORT1_RIGHT_COLOR},
    {LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET,
     LF_MUHTARI_ORACLE_RELEASED_COLOR},
    {UINT32_C(0x0000), LF_MUHTARI_ORACLE_RELEASED_COLOR},
    {LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET,
     LF_MUHTARI_ORACLE_RELEASED_COLOR},
    {UINT32_C(0x0000), LF_MUHTARI_ORACLE_RELEASED_COLOR},
};

enum {
  kKeyboardResetCaseIndex = 15U,
  kKeyboardResetReleaseCaseIndex = 16U,
  kMenuResetCaseIndex = 17U,
  kMenuResetReleaseCaseIndex = 18U,
};

static BOOL expected_color_for_buttons(uint32_t buttons, uint8_t *color) {
  if (buttons == LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET) {
    *color = LF_MUHTARI_ORACLE_RELEASED_COLOR;
    return YES;
  }
  if (buttons == UINT32_C(0x0001)) {
    *color = LF_MUHTARI_ORACLE_PORT0_FIRE_COLOR;
    return YES;
  }
  for (NSUInteger index = 0U; index < sizeof(kCases) / sizeof(kCases[0]);
       ++index) {
    if (kCases[index].buttons == buttons) {
      *color = kCases[index].color;
      return YES;
    }
  }
  return NO;
}

static NSEvent *keyboard_event(NSEventType type, unsigned short keyCode,
                               NSString *characters, BOOL repeated) {
  return [NSEvent keyEventWithType:type
                           location:NSZeroPoint
                      modifierFlags:0
                          timestamp:0.0
                       windowNumber:0
                            context:nil
                         characters:characters
        charactersIgnoringModifiers:characters
                          isARepeat:repeated
                            keyCode:keyCode];
}

static void send_key(LFInputView *view, const LFNativeKey *key, BOOL pressed,
                     BOOL repeated) {
  NSEvent *event = keyboard_event(pressed ? NSEventTypeKeyDown
                                          : NSEventTypeKeyUp,
                                  key->keyCode, key->characters, repeated);
  if (pressed) {
    [view keyDown:event];
  } else {
    [view keyUp:event];
  }
}

static void transition_to_mask(LFInputView *view, uint32_t previous,
                               uint32_t next) {
  for (NSUInteger index = 0U; index < sizeof(kKeys) / sizeof(kKeys[0]);
       ++index) {
    const BOOL wasPressed = (previous & kKeys[index].bit) != 0U;
    const BOOL isPressed = (next & kKeys[index].bit) != 0U;
    if (wasPressed && !isPressed) {
      send_key(view, &kKeys[index], NO, NO);
    }
  }
  for (NSUInteger index = 0U; index < sizeof(kKeys) / sizeof(kKeys[0]);
       ++index) {
    const BOOL wasPressed = (previous & kKeys[index].bit) != 0U;
    const BOOL isPressed = (next & kKeys[index].bit) != 0U;
    if (!wasPressed && isPressed) {
      send_key(view, &kKeys[index], YES, NO);
    }
  }
}

static const LFNativeKey *player_one_right_fire_key(unsigned short keyCode) {
  static const LFNativeKey spaceKey = {49U, @" ", UINT32_C(0x0001)};
  static const LFNativeKey zKey = {6U, @"z", UINT32_C(0x0001)};
  if (keyCode == 49U) {
    return &spaceKey;
  }
  if (keyCode == 6U) {
    return &zKey;
  }
  return NULL;
}

static void transition_two_button_mask(LFInputView *view, uint32_t previous,
                                       uint32_t next,
                                       unsigned short previousRightFireKeyCode,
                                       unsigned short nextRightFireKeyCode) {
  const BOOL wasRightFirePressed = (previous & UINT32_C(0x0001)) != 0U;
  const BOOL isRightFirePressed = (next & UINT32_C(0x0001)) != 0U;
  const BOOL rightFireKeyChanged =
      previousRightFireKeyCode != nextRightFireKeyCode;
  if (wasRightFirePressed &&
      (!isRightFirePressed || rightFireKeyChanged)) {
    const LFNativeKey *previousKey =
        player_one_right_fire_key(previousRightFireKeyCode);
    if (previousKey != NULL) {
      send_key(view, previousKey, NO, NO);
    }
  }
  if (wasRightFirePressed != isRightFirePressed || rightFireKeyChanged) {
    const LFNativeKey *nextKey =
        player_one_right_fire_key(nextRightFireKeyCode);
    if (isRightFirePressed && nextKey != NULL) {
      send_key(view, nextKey, YES, NO);
    }
  }
  transition_to_mask(view, previous & ~UINT32_C(0x0001),
                     next & ~UINT32_C(0x0001));
}

static BOOL run_loop_until(BOOL (^finished)(void), NSTimeInterval timeout) {
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:timeout];
  while (!finished()) {
    if ([deadline timeIntervalSinceNow] <= 0.0) {
      return NO;
    }
    (void)[[NSRunLoop currentRunLoop]
        runMode:NSDefaultRunLoopMode
     beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.005]];
  }
  return YES;
}

static BOOL write_select_fixture_file(char path_template[],
                                      size_t path_capacity) {
  uint8_t content[LF_MUHTARI_SELECT_FIXTURE_TOTAL_BYTES];
  const size_t content_bytes =
      lf_build_muhtari_select_fixture(content, sizeof(content));
  int descriptor = -1;
  size_t offset = 0U;
  const char expected_template[] = "/tmp/libfuturo-select-XXXXXX";
  if (path_template == NULL || path_capacity < sizeof(expected_template) ||
      content_bytes != sizeof(content)) {
    return NO;
  }
  memcpy(path_template, expected_template, sizeof(expected_template));
  descriptor = mkstemp(path_template);
  if (descriptor < 0) {
    return NO;
  }
  while (offset < content_bytes) {
    const ssize_t written =
        write(descriptor, content + offset, content_bytes - offset);
    if (written < 0 && errno == EINTR) {
      continue;
    }
    if (written <= 0) {
      (void)close(descriptor);
      (void)unlink(path_template);
      return NO;
    }
    offset += (size_t)written;
  }
  if (close(descriptor) != 0) {
    (void)unlink(path_template);
    return NO;
  }
  return YES;
}

static BOOL wait_for_select_open(LFHostSession *session, NSString *path) {
  __block BOOL completed = NO;
  __block BOOL success = NO;
  [session openContentAtPath:path completion:^(BOOL opened, NSError *error) {
    (void)error;
    success = opened;
    completed = YES;
  }];
  return run_loop_until(^{ return completed; }, 5.0) && success;
}

static BOOL wait_for_select_start(LFHostSession *session) {
  __block BOOL completed = NO;
  __block BOOL success = NO;
  [session startSteadyUpdatesWithCompletion:^(BOOL started, NSError *error) {
    (void)error;
    success = started;
    completed = YES;
  }];
  return run_loop_until(^{ return completed; }, 5.0) && success;
}

static BOOL wait_for_select_pause(LFHostSession *session, BOOL paused) {
  __block BOOL completed = NO;
  __block BOOL success = NO;
  [session setSteadyUpdatesPaused:paused
                       completion:^(BOOL changed, NSError *error) {
    (void)error;
    success = changed;
    completed = YES;
  }];
  return run_loop_until(^{ return completed; }, 5.0) && success;
}

static BOOL read_select_pending(LFHostSession *session, BOOL *pending) {
  __block BOOL completed = NO;
  [session readConsoleSelectPulseForTesting:^(BOOL value) {
    *pending = value;
    completed = YES;
  }];
  return run_loop_until(^{ return completed; }, 5.0);
}

static BOOL read_select_deadline(LFHostSession *session, uint64_t *deadline,
                                 BOOL *active) {
  __block BOOL completed = NO;
  [session readTimingStateForTesting:^(uint64_t nextIndex,
                                      uint64_t nextDeadline,
                                      BOOL isActive) {
    (void)nextIndex;
    *deadline = nextDeadline;
    *active = isActive;
    completed = YES;
  }];
  return run_loop_until(^{ return completed; }, 5.0);
}

static BOOL deliver_select_timer(LFHostSession *session) {
  __block BOOL completed = NO;
  [session deliverTimerForTestingWithCompletion:^{ completed = YES; }];
  return run_loop_until(^{ return completed; }, 5.0);
}

static BOOL attempt_select_advance(
    LFHostSession *session, LFHostSessionRequestMutation mutation,
    BOOL *advanced, lf_status *inputStatus, lf_status *advanceStatus,
    lf_run_result *result, uint32_t *sampledButtons, BOOL *pending) {
  __block BOOL completed = NO;
  [session attemptAdvanceForTestingWithRequestMutation:mutation
      completion:^(BOOL didAdvance, lf_status didSetInput,
                   lf_status didAdvanceStatus, lf_run_result didResult,
                   uint32_t didSample, BOOL isPending) {
        *advanced = didAdvance;
        *inputStatus = didSetInput;
        *advanceStatus = didAdvanceStatus;
        *result = didResult;
        *sampledButtons = didSample;
        *pending = isPending;
        completed = YES;
      }];
  return run_loop_until(^{ return completed; }, 5.0);
}

static BOOL semaphore_completed_now(dispatch_semaphore_t semaphore);

static BOOL write_two_button_fixture_file(char path_template[],
                                          size_t path_capacity) {
  uint8_t content[LF_MUHTARI_TWO_BUTTON_FIXTURE_TOTAL_BYTES];
  const size_t content_bytes =
      lf_build_muhtari_two_button_fixture(content, sizeof(content));
  int descriptor = -1;
  size_t offset = 0U;
  const char expected_template[] = "/tmp/libfuturo-two-button-XXXXXX";
  if (path_template == NULL || path_capacity < sizeof(expected_template) ||
      content_bytes != sizeof(content)) {
    return NO;
  }
  memcpy(path_template, expected_template, sizeof(expected_template));
  descriptor = mkstemp(path_template);
  if (descriptor < 0) {
    return NO;
  }
  while (offset < content_bytes) {
    const ssize_t written =
        write(descriptor, content + offset, content_bytes - offset);
    if (written < 0 && errno == EINTR) {
      continue;
    }
    if (written <= 0) {
      (void)close(descriptor);
      (void)unlink(path_template);
      return NO;
    }
    offset += (size_t)written;
  }
  if (close(descriptor) != 0) {
    (void)unlink(path_template);
    return NO;
  }
  return YES;
}

/* The sessions below choose the next input while handling a frame, so the core
   must not start an advance until the previous frame has been handled. The
   scheduler makes no such promise. A missing frame shows up as a count
   mismatch after this bounded wait. */
static void wait_for_frame_handled(dispatch_semaphore_t frameHandled) {
  (void)dispatch_semaphore_wait(
      frameHandled,
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC)));
}

static BOOL run_two_button_guest_session(void) {
  static const NSUInteger case_count =
      sizeof(lf_muhtari_two_button_oracle_cases) /
      sizeof(lf_muhtari_two_button_oracle_cases[0]);
  char fixture_path[] = "/tmp/libfuturo-two-button-XXXXXX";
  dispatch_semaphore_t stopped = dispatch_semaphore_create(0);
  dispatch_semaphore_t frameHandled = dispatch_semaphore_create(0);
  __block NSUInteger advanceStartedCount = 0U;
  __block LFHostSession *session = nil;
  __block LFInputState *state = nil;
  __block LFInputView *view = nil;
  __block NSUInteger frameCount = 0U;
  __block NSUInteger advanceCount = 0U;
  __block NSUInteger inputSampleCount = 0U;
  __block uint32_t currentMask = 0U;
  __block unsigned short currentRightFireKeyCode = 0U;
  __block BOOL callbackFailed = NO;
  __block BOOL opened = NO;
  __block BOOL steadyStarted = NO;
  __block BOOL stopRequested = NO;
  BOOL fixtureCreated = NO;
  BOOL completed = NO;

  if (!write_two_button_fixture_file(fixture_path, sizeof(fixture_path))) {
    return NO;
  }
  fixtureCreated = YES;
  (void)[NSApplication sharedApplication];

  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacitySamples,
                                     uint32_t inputButtons) {
    if (event == LFHostSessionEventAdvanceStarted) {
      if (++advanceStartedCount > 1U) {
        wait_for_frame_handled(frameHandled);
      }
      return;
    }
    if (event == LFHostSessionEventInputSampled) {
      @synchronized(session) {
        /* The advance already under way when stop is requested is not a case. */
        if (stopRequested && inputSampleCount == case_count * 2U) {
          return;
        }
        const NSUInteger expectedIndex = inputSampleCount / 2U;
        if (expectedIndex >= case_count ||
            inputButtons !=
                lf_muhtari_two_button_oracle_cases[expectedIndex].buttons) {
          callbackFailed = YES;
        }
        ++inputSampleCount;
      }
      return;
    }
    if (event != LFHostSessionEventAdvanceFinished) {
      return;
    }
    @synchronized(session) {
      if (stopRequested && advanceCount == case_count * 2U) {
        return;
      }
      const NSUInteger caseIndex = advanceCount / 2U;
      const BOOL frameValid = frame != nil && audioSamples != nil &&
          frame.sequence == advanceCount + 1U &&
          frame.rawIndices.length == 320U * 242U &&
          audioCapacitySamples == 801U &&
          (audioSamples.length % sizeof(int16_t)) == 0U &&
          audioSamples.length <= audioCapacitySamples * sizeof(int16_t);
      if (!frameValid || caseIndex >= case_count) {
        callbackFailed = YES;
      } else if ((advanceCount % 2U) == 1U &&
                 !lf_muhtari_two_button_oracle_image_matches(
                     frame.rawIndices.bytes, 320U,
                     lf_muhtari_two_button_oracle_cases[caseIndex].background)) {
        callbackFailed = YES;
        (void)fprintf(stderr,
                      "host_input_session: two-button case=%lu buttons=0x%04x expected=0x%02x pixel=0x%02x\n",
                      (unsigned long)caseIndex,
                      lf_muhtari_two_button_oracle_cases[caseIndex].buttons,
                      lf_muhtari_two_button_oracle_cases[caseIndex].background,
                      ((const uint8_t *)frame.rawIndices.bytes)[225U * 320U]);
      }
      ++advanceCount;
    }
  };

  session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        ++frameCount;
        if (frame.sequence != frameCount) {
          callbackFailed = YES;
        }
        if (frameCount == 1U) {
          [session startSteadyUpdatesWithCompletion:^(BOOL success,
                                                      NSError *error) {
            (void)error;
            steadyStarted = success;
            if (!success) {
              callbackFailed = YES;
              if (!stopRequested) {
                stopRequested = YES;
                [session stopWithCompletion:^{
                  dispatch_semaphore_signal(stopped);
                }];
              }
            }
          }];
          dispatch_semaphore_signal(frameHandled);
          return;
        }
        if ((frameCount % 2U) == 0U) {
          const NSUInteger nextCase = frameCount / 2U;
          if (nextCase == case_count) {
            if (!stopRequested) {
              stopRequested = YES;
              [session stopWithCompletion:^{
                dispatch_semaphore_signal(stopped);
              }];
            }
            dispatch_semaphore_signal(frameHandled);
            return;
          }
          const uint32_t nextMask =
              lf_muhtari_two_button_oracle_cases[nextCase].buttons;
          const unsigned short nextRightFireKeyCode =
              (nextMask & UINT32_C(0x0001)) != 0U
                  ? (nextCase == 1U ? 49U : 6U)
                  : 0U;
          transition_two_button_mask(view, currentMask, nextMask,
                                     currentRightFireKeyCode,
                                     nextRightFireKeyCode);
          currentMask = nextMask;
          currentRightFireKeyCode = nextRightFireKeyCode;
        }
        if (callbackFailed && !stopRequested) {
          stopRequested = YES;
          [session stopWithCompletion:^{
            dispatch_semaphore_signal(stopped);
          }];
        }
        dispatch_semaphore_signal(frameHandled);
      }
      callbackQueue:dispatch_get_main_queue()
              clock:nil
           observer:observer];
  if (session == nil) {
    if (fixtureCreated) {
      (void)unlink(fixture_path);
    }
    return NO;
  }
  __weak LFHostSession *weakSession = session;
  state = [[LFInputState alloc] initWithButtonsHandler:^(uint32_t buttons) {
    [weakSession setInputButtons:buttons];
  }];
  view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  [state observeWindow:nil application:NSApp];
  NSString *fixture = [NSString stringWithUTF8String:fixture_path];
  [session openContentAtPath:fixture completion:^(BOOL success, NSError *error) {
    (void)error;
    opened = success;
    if (!success && !stopRequested) {
      callbackFailed = YES;
      stopRequested = YES;
      [session stopWithCompletion:^{
        dispatch_semaphore_signal(stopped);
      }];
    }
  }];

  if (!run_loop_until(^{
        @synchronized(session) {
          if (callbackFailed && !stopRequested) {
            stopRequested = YES;
            [session stopWithCompletion:^{
              dispatch_semaphore_signal(stopped);
            }];
          }
        }
        return semaphore_completed_now(stopped);
      }, 10.0)) {
    stopRequested = YES;
    [session stopWithCompletion:^{
      dispatch_semaphore_signal(stopped);
    }];
    (void)run_loop_until(^{ return semaphore_completed_now(stopped); }, 5.0);
  }
  [state stopObserving];
  @synchronized(session) {
    completed = opened && steadyStarted && !callbackFailed &&
        advanceCount == case_count * 2U && inputSampleCount == case_count * 2U &&
        frameCount == case_count * 2U;
  }
  if (!completed) {
    (void)fprintf(stderr,
                  "host_input_session: two-button session failed frames=%lu advances=%lu samples=%lu open=%d steady=%d\n",
                  (unsigned long)frameCount, (unsigned long)advanceCount,
                  (unsigned long)inputSampleCount, opened, steadyStarted);
  }

  if (session != nil && !stopRequested) {
    stopRequested = YES;
    [session stopWithCompletion:^{
      dispatch_semaphore_signal(stopped);
    }];
    (void)run_loop_until(^{ return semaphore_completed_now(stopped); }, 5.0);
  }
  [state stopObserving];
  if (fixtureCreated && unlink(fixture_path) != 0) {
    (void)fprintf(stderr,
                  "host_input_session: generated fixture cleanup failed\n");
    completed = NO;
  }
  return completed ? YES : NO;
}

static BOOL semaphore_completed_now(dispatch_semaphore_t semaphore) {
  return dispatch_semaphore_wait(semaphore, DISPATCH_TIME_NOW) == 0 ? YES : NO;
}

static BOOL run_select_pulse_guest_session(void) {
  char fixturePath[] = "/tmp/libfuturo-select-XXXXXX";
  NSObject *clockLock = [[NSObject alloc] init];
  NSObject *traceLock = [[NSObject alloc] init];
  __block uint64_t fakeNow = UINT64_C(4000000000);
  __block NSUInteger sampleCount = 0U;
  __block NSUInteger successfulFrames = 0U;
  uint32_t sampledButtonValues[16] = {0U};
  uint32_t *sampledButtons = sampledButtonValues;
  __block NSUInteger partialSamples = 0U;
  __block BOOL oraclePassed = YES;
  __block BOOL barrierTimedOut = NO;
  __block BOOL blockBeforeSample = NO;
  __block BOOL blockAfterSample = NO;
  dispatch_semaphore_t beforeSampleEntered = dispatch_semaphore_create(0);
  dispatch_semaphore_t releaseBeforeSample = dispatch_semaphore_create(0);
  dispatch_semaphore_t afterSampleEntered = dispatch_semaphore_create(0);
  dispatch_semaphore_t releaseAfterSample = dispatch_semaphore_create(0);
  dispatch_semaphore_t stopped = dispatch_semaphore_create(0);
  dispatch_semaphore_t freshStopped = dispatch_semaphore_create(0);
  __block LFHostSession *session = nil;
  __block LFHostSession *freshSession = nil;
  __block NSUInteger freshPartialSamples = 0U;
  __block BOOL freshBaselineMatched = NO;
  LFHostSessionObserver freshObserver = nil;
  LFHostSessionRequestMutation zeroWork = ^(lf_run_request *request) {
    request->work_units = 0U;
  };
  LFHostSessionRequestMutation shortVideo = ^(lf_run_request *request) {
    request->video_capacity_bytes = 0U;
  };
  BOOL fixtureCreated = NO;
  BOOL stopRequested = NO;
  BOOL freshStopRequested = NO;
  BOOL passed = NO;
  BOOL advanced = NO;
  lf_status inputStatus = LF_INVALID_ARGUMENT;
  lf_status advanceStatus = LF_INVALID_ARGUMENT;
  lf_run_result result = {.struct_size = sizeof(result)};
  uint32_t sampled = 0U;
  BOOL pending = NO;
  uint64_t deadline = 0U;
  BOOL active = NO;

  if (!write_select_fixture_file(fixturePath, sizeof(fixturePath))) {
    return NO;
  }
  fixtureCreated = YES;
  (void)[NSApplication sharedApplication];

  LFHostClock clock = ^uint64_t{
    @synchronized(clockLock) {
      return fakeNow;
    }
  };
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacitySamples,
                                     uint32_t inputButtons) {
    if (event == LFHostSessionEventAdvanceStarted) {
      BOOL shouldBlock = NO;
      @synchronized(traceLock) {
        shouldBlock = blockBeforeSample;
        blockBeforeSample = NO;
      }
      if (shouldBlock) {
        dispatch_semaphore_signal(beforeSampleEntered);
        const dispatch_time_t limit = dispatch_time(
            DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC));
        if (dispatch_semaphore_wait(releaseBeforeSample, limit) != 0) {
          @synchronized(traceLock) { barrierTimedOut = YES; }
        }
      }
    } else if (event == LFHostSessionEventInputSampled) {
      @synchronized(traceLock) {
        if (sampleCount < 16U) {
          sampledButtons[sampleCount] = inputButtons;
        } else {
          oraclePassed = NO;
        }
        ++sampleCount;
      }
    } else if (event == LFHostSessionEventCoreAdvanceStarted) {
      BOOL shouldBlock = NO;
      @synchronized(traceLock) {
        shouldBlock = blockAfterSample;
        blockAfterSample = NO;
      }
      if (shouldBlock) {
        dispatch_semaphore_signal(afterSampleEntered);
        const dispatch_time_t limit = dispatch_time(
            DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC));
        if (dispatch_semaphore_wait(releaseAfterSample, limit) != 0) {
          @synchronized(traceLock) { barrierTimedOut = YES; }
        }
      }
    } else if (event == LFHostSessionEventAdvanceFinished && frame != nil) {
      @synchronized(traceLock) {
        const NSUInteger frameIndex = successfulFrames;
        if (frameIndex == 0U) {
          partialSamples = frame.audioProducedSamples;
          if (frame.sequence != 1U || audioSamples == nil ||
              audioSamples.length != frame.audioProducedSamples * sizeof(int16_t) ||
              audioCapacitySamples != 801U || inputButtons != 0U) {
            oraclePassed = NO;
          }
        } else if (frameIndex <=
                   (NSUInteger)LF_MUHTARI_SELECT_ORACLE_FRAME_COUNT) {
          const size_t oracleIndex = (size_t)(frameIndex - 1U);
          if (frame.sequence != frameIndex + 1U || audioSamples == nil ||
              audioCapacitySamples != 801U ||
              (audioSamples.length % sizeof(int16_t)) != 0U ||
              audioSamples.length == 0U ||
              audioSamples.length > audioCapacitySamples * sizeof(int16_t) ||
              lf_muhtari_select_oracle_matches(frame.rawIndices.bytes, 320U,
                                               oracleIndex) !=
                  LF_MUHTARI_SELECT_ORACLE_MATCH) {
            oraclePassed = NO;
          }
          if ((oracleIndex == 0U || oracleIndex == 2U) &&
              (inputButtons & LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT) != 0U) {
            oraclePassed = NO;
          }
          if (oracleIndex == 1U &&
              (inputButtons & LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT) == 0U) {
            oraclePassed = NO;
          }
        } else {
          oraclePassed = NO;
        }
        ++successfulFrames;
      }
    } else if (event == LFHostSessionEventOutputBuffersReleased) {
      dispatch_semaphore_signal(stopped);
    }
  };
  freshObserver = ^(LFHostSessionEvent event, LFHostFrame *frame,
                    NSData *audioSamples, NSUInteger capacity,
                    uint32_t inputButtons) {
    if (event != LFHostSessionEventAdvanceFinished || frame == nil) {
      return;
    }
    if (frame.sequence == 1U) {
      freshPartialSamples = frame.audioProducedSamples;
    } else if (frame.sequence == 2U) {
      freshBaselineMatched = inputButtons == 0U && capacity == 801U &&
          audioSamples.length > 0U &&
          lf_muhtari_select_oracle_matches(frame.rawIndices.bytes, 320U, 0U) ==
              LF_MUHTARI_SELECT_ORACLE_MATCH;
    }
  };

  do {
    session = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
          callbackQueue:dispatch_get_main_queue()
                  clock:clock
               observer:observer];
    if (session == nil || ![session enableManualTimerDeliveryForTesting]) {
      break;
    }
    [session setInputButtons:LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT];
    NSString *fixture = [NSString stringWithUTF8String:fixturePath];
    if (!wait_for_select_open(session, fixture) ||
        !wait_for_select_start(session) ||
        ![session canQueueConsoleSelectPulse] || !oraclePassed ||
        partialSamples != 54U) {
      break;
    }
    if (!read_select_pending(session, &pending) || pending ||
        !read_select_deadline(session, &deadline, &active) || !active) {
      break;
    }

    /* The first timer interval is the full-frame baseline; held Select is stripped. */
    @synchronized(clockLock) { fakeNow = deadline; }
    if (!deliver_select_timer(session) || successfulFrames != 2U ||
        !oraclePassed || ![session canQueueConsoleSelectPulse]) {
      break;
    }

    [session queueConsoleSelectPulse];
    [session queueConsoleSelectPulse];
    if (!wait_for_select_pause(session, YES) ||
        [session canQueueConsoleSelectPulse] ||
        !read_select_deadline(session, &deadline, &active) || active ||
        !deliver_select_timer(session) || successfulFrames != 2U ||
        !read_select_pending(session, &pending) || !pending ||
        !wait_for_select_pause(session, NO)) {
      break;
    }

    advanced = YES;
    inputStatus = LF_INVALID_ARGUMENT;
    advanceStatus = LF_INVALID_ARGUMENT;
    result = (lf_run_result){.struct_size = sizeof(result)};
    sampled = 0U;
    if (!attempt_select_advance(session, zeroWork, &advanced, &inputStatus,
                                &advanceStatus, &result, &sampled, &pending) ||
        advanced || inputStatus != LF_OK || advanceStatus != LF_OK ||
        result.actual_units != 0U ||
        (sampled & LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT) == 0U ||
        !pending) {
      break;
    }
    if (!attempt_select_advance(session, shortVideo, &advanced, &inputStatus,
                                &advanceStatus, &result, &sampled, &pending) ||
        advanced || inputStatus != LF_OK ||
        advanceStatus != LF_BUFFER_TOO_SMALL ||
        (sampled & LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT) == 0U ||
        !pending) {
      break;
    }

    @synchronized(traceLock) {
      blockBeforeSample = YES;
      blockAfterSample = YES;
    }
    if (!read_select_deadline(session, &deadline, &active) || !active) {
      break;
    }
    @synchronized(clockLock) { fakeNow = deadline; }
    __block BOOL pulseDeliveryCompleted = NO;
    [session deliverTimerForTestingWithCompletion:^{
      pulseDeliveryCompleted = YES;
    }];
    __block BOOL beforeEntered = NO;
    if (!run_loop_until(^{
          if (!beforeEntered && semaphore_completed_now(beforeSampleEntered)) {
            beforeEntered = YES;
          }
          return beforeEntered;
        }, 5.0)) {
      break;
    }
    [session queueConsoleSelectPulse];
    [session queueConsoleSelectPulse];
    dispatch_semaphore_signal(releaseBeforeSample);
    __block BOOL afterEntered = NO;
    if (!run_loop_until(^{
          if (!afterEntered && semaphore_completed_now(afterSampleEntered)) {
            afterEntered = YES;
          }
          return afterEntered;
        }, 5.0)) {
      break;
    }
    [session queueConsoleSelectPulse];
    [session queueConsoleSelectPulse];
    dispatch_semaphore_signal(releaseAfterSample);
    if (!run_loop_until(^{ return pulseDeliveryCompleted; }, 5.0) ||
        successfulFrames != 3U || !oraclePassed ||
        !read_select_pending(session, &pending) || pending) {
      break;
    }

    if (!read_select_deadline(session, &deadline, &active) || !active) {
      break;
    }
    @synchronized(clockLock) { fakeNow = deadline; }
    if (!deliver_select_timer(session) || successfulFrames != 4U ||
        !oraclePassed || !read_select_pending(session, &pending) || pending) {
      break;
    }

    [session queueConsoleSelectPulse];
    if (![session armRequestMutationForTesting:zeroWork] ||
        !read_select_deadline(session, &deadline, &active) || !active) {
      break;
    }
    @synchronized(clockLock) { fakeNow = deadline; }
    if (!deliver_select_timer(session) ||
        !run_loop_until(^{ return semaphore_completed_now(stopped); }, 5.0) ||
        [session canQueueConsoleSelectPulse] ||
        !read_select_pending(session, &pending) || pending) {
      break;
    }
    stopRequested = YES;
    @synchronized(traceLock) {
      const uint32_t selectBit =
          LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT;
      if (sampleCount != 7U || sampledButtons[0] != 0U ||
          sampledButtons[1] != 0U || (sampledButtons[2] & selectBit) == 0U ||
          (sampledButtons[3] & selectBit) == 0U ||
          (sampledButtons[4] & selectBit) == 0U ||
          (sampledButtons[5] & selectBit) != 0U ||
          (sampledButtons[6] & selectBit) == 0U) {
        oraclePassed = NO;
      }
    }
    if (!oraclePassed) {
      break;
    }

    freshSession = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
          callbackQueue:dispatch_get_main_queue()
                  clock:clock
               observer:freshObserver];
    if (freshSession == nil ||
        ![freshSession enableManualTimerDeliveryForTesting] ||
        !wait_for_select_open(freshSession, fixture) ||
        !wait_for_select_start(freshSession) ||
        ![freshSession canQueueConsoleSelectPulse]) {
      break;
    }
    BOOL freshPending = YES;
    if (!read_select_pending(freshSession, &freshPending) || freshPending ||
        !read_select_deadline(freshSession, &deadline, &active) || !active) {
      break;
    }
    @synchronized(clockLock) { fakeNow = deadline; }
    if (!deliver_select_timer(freshSession) || freshPartialSamples != 54U ||
        !freshBaselineMatched) {
      break;
    }
    [freshSession stopWithCompletion:^{
      dispatch_semaphore_signal(freshStopped);
    }];
    if (!run_loop_until(^{ return semaphore_completed_now(freshStopped); }, 5.0)) {
      break;
    }
    freshStopRequested = YES;
    passed = !barrierTimedOut && oraclePassed;
  } while (NO);

  dispatch_semaphore_signal(releaseBeforeSample);
  dispatch_semaphore_signal(releaseAfterSample);
  if (session != nil && !stopRequested) {
    [session stopWithCompletion:^{ dispatch_semaphore_signal(stopped); }];
    (void)run_loop_until(^{ return semaphore_completed_now(stopped); }, 5.0);
  }
  if (freshSession != nil && !freshStopRequested) {
    [freshSession stopWithCompletion:^{
      dispatch_semaphore_signal(freshStopped);
    }];
    (void)run_loop_until(^{ return semaphore_completed_now(freshStopped); }, 5.0);
  }
  if (fixtureCreated && unlink(fixturePath) != 0) {
    passed = NO;
  }
  if (!passed) {
    (void)fprintf(stderr,
                  "host_input_session: Select pulse session failed frames=%lu samples=%lu oracle=%d barrier-timeout=%d\n",
                  (unsigned long)successfulFrames, (unsigned long)sampleCount,
                  oraclePassed, barrierTimedOut);
  }
  return passed;
}

#if defined(LF_HOST_DUAL_PROFILE)
typedef struct {
  unsigned short keyCode;
  NSString *characters;
  uint32_t buttons;
  size_t oracleIndex;
  BOOL shiftEvent;
} LFDmgInputCase;

static NSEvent *dmg_flags_event(unsigned short keyCode, BOOL shiftActive) {
  return [NSEvent keyEventWithType:NSEventTypeFlagsChanged
                           location:NSZeroPoint
                      modifierFlags:shiftActive ? NSEventModifierFlagShift : 0U
                          timestamp:0.0
                       windowNumber:0
                            context:nil
                        characters:@""
       charactersIgnoringModifiers:@""
                         isARepeat:NO
                            keyCode:keyCode];
}

static void send_dmg_input_case(LFInputView *view,
                                const LFDmgInputCase *test,
                                BOOL pressed, BOOL repeated) {
  if (test->shiftEvent) {
    const BOOL active = pressed;
    [view flagsChanged:dmg_flags_event(test->keyCode, active)];
    return;
  }
  NSEvent *event = [NSEvent keyEventWithType:pressed ? NSEventTypeKeyDown
                                                    : NSEventTypeKeyUp
                                    location:NSZeroPoint
                               modifierFlags:0
                                   timestamp:0.0
                                windowNumber:0
                                     context:nil
                                 characters:test->characters
                charactersIgnoringModifiers:test->characters
                                  isARepeat:repeated
                                     keyCode:test->keyCode];
  if (pressed) {
    [view keyDown:event];
  } else {
    [view keyUp:event];
  }
}

static BOOL dmg_input_frame_matches_mask(const uint8_t *pixels,
                                         uint32_t buttons) {
  if (pixels == NULL) {
    return NO;
  }
  for (size_t y = 0U; y < 144U; ++y) {
    for (size_t x = 0U; x < 160U; ++x) {
      uint8_t expected = 0U;
      for (size_t buttonIndex = 0U; buttonIndex < 8U; ++buttonIndex) {
        if ((buttons & (UINT32_C(1) << buttonIndex)) != 0U &&
            lf_gabbaboy_expected_input_pixel(buttonIndex, x, y) == 3U) {
          expected = 3U;
          break;
        }
      }
      if (pixels[y * 160U + x] != expected) {
        return NO;
      }
    }
  }
  return YES;
}

static BOOL write_dmg_input_fixture(char pathTemplate[],
                                    size_t pathCapacity) {
  const char expectedTemplate[] = "/tmp/libfuturo-dmg-input-XXXXXX";
  uint8_t bytes[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t extent = lf_build_gabbaboy_input_fixture(bytes, sizeof(bytes));
  if (pathTemplate == NULL || pathCapacity < sizeof(expectedTemplate) ||
      extent != sizeof(bytes)) {
    return NO;
  }
  memcpy(pathTemplate, expectedTemplate, sizeof(expectedTemplate));
  const int descriptor = mkstemp(pathTemplate);
  if (descriptor < 0) {
    return NO;
  }
  size_t offset = 0U;
  BOOL written = YES;
  while (offset < extent) {
    const ssize_t count = write(descriptor, bytes + offset, extent - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      written = NO;
      break;
    }
    offset += (size_t)count;
  }
  const BOOL closed = close(descriptor) == 0;
  if (!written || !closed) {
    (void)unlink(pathTemplate);
    return NO;
  }
  return YES;
}

static BOOL deliver_dmg_input_tick(LFHostSession *session,
                                   NSObject *clockLock,
                                   uint64_t *fakeNow) {
  uint64_t deadline = 0U;
  BOOL active = NO;
  if (!read_select_deadline(session, &deadline, &active) || !active) {
    return NO;
  }
  @synchronized(clockLock) {
    *fakeNow = deadline;
  }
  return deliver_select_timer(session);
}

static BOOL deliver_dmg_input_frames(LFHostSession *session,
                                     NSObject *clockLock,
                                     uint64_t *fakeNow,
                                     uint32_t expectedButtons,
                                     uint64_t firstSequence,
                                     NSUInteger frameCount,
                                     uint32_t *sampledButtons,
                                     uint64_t *lastSequence) {
  for (NSUInteger frame = 0U; frame < frameCount; ++frame) {
    if (!deliver_dmg_input_tick(session, clockLock, fakeNow) ||
        *sampledButtons != expectedButtons ||
        *lastSequence != firstSequence + frame) {
      return NO;
    }
  }
  return YES;
}

static BOOL stop_dmg_input_session(LFHostSession *session) {
  if (session == nil) {
    return NO;
  }
  __block BOOL stopped = NO;
  [session stopWithCompletion:^{ stopped = YES; }];
  return run_loop_until(^{ return stopped; }, 5.0);
}

static BOOL run_dmg_input_guest_session(void) {
  static const LFDmgInputCase controls[] = {
      {6U, @"z", UINT32_C(0x01), 0U, NO},
      {7U, @"x", UINT32_C(0x02), 1U, NO},
      {56U, @"", UINT32_C(0x04), 2U, YES},
      {36U, @"\r", UINT32_C(0x08), 3U, NO},
      {126U, @"\uF700", UINT32_C(0x10), 4U, NO},
      {125U, @"\uF701", UINT32_C(0x20), 5U, NO},
      {123U, @"\uF702", UINT32_C(0x40), 6U, NO},
      {124U, @"\uF703", UINT32_C(0x80), 7U, NO},
  };
  char fixturePath[sizeof("/tmp/libfuturo-dmg-input-XXXXXX")] = {0};
  NSObject *clockLock = [[NSObject alloc] init];
  __block uint64_t fakeNow = UINT64_C(1000000000);
  __block uint32_t sampledButtons = UINT32_MAX;
  __block NSData *lastRawFrame = nil;
  __block uint64_t lastSequence = 0U;
  __block BOOL openFinished = NO;
  __block BOOL openSucceeded = NO;
  __block LFHostSession *session = nil;
  __block LFInputState *state = nil;
  __block LFInputView *view = nil;
  const BOOL fixtureCreated = write_dmg_input_fixture(
      fixturePath, sizeof(fixturePath));
  if (!fixtureCreated) {
    return fail("generated GabbaBoy input diagnostic");
  }
  LFHostClock clock = ^uint64_t{
    @synchronized(clockLock) {
      return fakeNow;
    }
  };
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger capacity,
                                     uint32_t inputButtons) {
    (void)audioSamples;
    (void)capacity;
    if (event == LFHostSessionEventAdvanceFinished && frame != nil) {
      sampledButtons = inputButtons;
      lastRawFrame = [frame.rawIndices copy];
      lastSequence = frame.sequence;
    }
  };
  session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:dispatch_get_main_queue()
                clock:clock
             observer:observer];
  if (session == nil || ![session enableManualTimerDeliveryForTesting]) {
    (void)unlink(fixturePath);
    return fail("DMG input session construction");
  }
  __weak LFHostSession *weakSession = session;
  state = [[LFInputState alloc] initWithButtonsHandler:^(uint32_t buttons) {
    [weakSession setInputButtons:buttons];
  }];
  [state selectProfileKind:LFInputProfileKindDMG];
  view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  [state observeWindow:nil application:NSApp];
  [session openSelectedContentAtPath:
               [NSString stringWithUTF8String:fixturePath]
                           completion:^(BOOL success, NSError *error) {
    (void)error;
    openSucceeded = success;
    openFinished = YES;
  }];
  const BOOL openWaited = run_loop_until(^{ return openFinished; }, 5.0);
  const BOOL steadyStarted = openWaited && openSucceeded &&
      session.selectedProfileKind == LFHostProfileKindDMG &&
      wait_for_select_start(session);
  BOOL passed = steadyStarted;
  if (!passed) {
    (void)fprintf(stderr,
                  "host_dmg_input: setup waited=%d opened=%d profile=%ld sequence=%llu\n",
                  openWaited, openSucceeded,
                  (long)session.selectedProfileKind,
                  (unsigned long long)lastSequence);
  }
  uint64_t initialSequence = lastSequence;
  if (passed) {
    passed = deliver_dmg_input_tick(session, clockLock, &fakeNow) &&
             lastSequence == initialSequence + 1U &&
             sampledButtons == 0U && lastRawFrame.length == 160U * 144U &&
             dmg_input_frame_matches_mask(lastRawFrame.bytes, 0U);
    if (!passed) {
      (void)fprintf(stderr,
                    "host_dmg_input: baseline sample=0x%08x sequence=%llu bytes=%lu\n",
                    sampledButtons, (unsigned long long)lastSequence,
                    (unsigned long)lastRawFrame.length);
    }
  }

  for (size_t index = 0U;
       passed && index < sizeof(controls) / sizeof(controls[0]); ++index) {
    const LFDmgInputCase *test = &controls[index];
    send_dmg_input_case(view, test, YES, NO);
    const uint64_t pressSequence = initialSequence + 2U + index * 6U;
    passed = deliver_dmg_input_frames(session, clockLock, &fakeNow,
                                      test->buttons, pressSequence, 3U,
                                      &sampledButtons, &lastSequence) &&
             lastRawFrame.length == 160U * 144U &&
             lf_gabbaboy_input_frame_matches(lastRawFrame.bytes, 160U,
                                              test->oracleIndex);
    if (!passed) {
      (void)fprintf(stderr,
                    "host_dmg_input: press index=%lu expected=0x%02x sampled=0x%08x sequence=%llu bytes=%lu oracle=%d state=0x%08x\n",
                    (unsigned long)index, test->buttons, sampledButtons,
                    (unsigned long long)lastSequence,
                    (unsigned long)lastRawFrame.length,
                    lastRawFrame.length == 160U * 144U
                        ? lf_gabbaboy_input_frame_matches(
                              lastRawFrame.bytes, 160U, test->oracleIndex)
                        : 0,
                    state.buttons);
      break;
    }
    send_dmg_input_case(view, test, NO, NO);
    const uint64_t releaseSequence = pressSequence + 3U;
    passed = deliver_dmg_input_frames(session, clockLock, &fakeNow,
                                      0U, releaseSequence, 3U,
                                      &sampledButtons, &lastSequence) &&
             dmg_input_frame_matches_mask(lastRawFrame.bytes, 0U);
    if (!passed) {
      (void)fprintf(stderr,
                    "host_dmg_input: release index=%lu sampled=0x%08x sequence=%llu\n",
                    (unsigned long)index, sampledButtons,
                    (unsigned long long)lastSequence);
    }
  }

  if (passed) {
    const LFDmgInputCase *up = &controls[4];
    const LFDmgInputCase *a = &controls[0];
    send_dmg_input_case(view, up, YES, NO);
    send_dmg_input_case(view, up, YES, YES);
    send_dmg_input_case(view, a, YES, NO);
    passed = deliver_dmg_input_frames(session, clockLock, &fakeNow,
                                       up->buttons | a->buttons,
                                       lastSequence + 1U, 3U,
                                       &sampledButtons, &lastSequence) &&
             dmg_input_frame_matches_mask(lastRawFrame.bytes,
                                           up->buttons | a->buttons);
    send_dmg_input_case(view, up, NO, NO);
    passed = passed && state.buttons == a->buttons &&
             deliver_dmg_input_frames(session, clockLock, &fakeNow,
                                      a->buttons, lastSequence + 1U, 3U,
                                      &sampledButtons, &lastSequence) &&
             dmg_input_frame_matches_mask(lastRawFrame.bytes, a->buttons);
    send_dmg_input_case(view, a, NO, NO);
    passed = passed && deliver_dmg_input_frames(
                           session, clockLock, &fakeNow, 0U,
                           lastSequence + 1U, 3U, &sampledButtons,
                           &lastSequence) &&
             dmg_input_frame_matches_mask(lastRawFrame.bytes, 0U);
  }

  if (passed) {
    send_dmg_input_case(view, &controls[4], YES, NO);
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSApplicationDidResignActiveNotification
                      object:NSApp];
    passed = state.buttons == 0U &&
             deliver_dmg_input_frames(session, clockLock, &fakeNow, 0U,
                                      lastSequence + 1U, 3U,
                                      &sampledButtons, &lastSequence) &&
             dmg_input_frame_matches_mask(lastRawFrame.bytes, 0U);
  }
  if (passed) {
    send_dmg_input_case(view, &controls[0], YES, NO);
    [state stopObserving];
    passed = state.buttons == 0U &&
             deliver_dmg_input_frames(session, clockLock, &fakeNow, 0U,
                                      lastSequence + 1U, 3U,
                                      &sampledButtons, &lastSequence) &&
             dmg_input_frame_matches_mask(lastRawFrame.bytes, 0U);
  }
  [state stopObserving];
  const BOOL stopped = stop_dmg_input_session(session);
  if (unlink(fixturePath) != 0) {
    passed = NO;
  }
  passed = passed && stopped;
  if (passed) {
    (void)printf("host_dmg_input: buttons=8 guest=pass release=pass shift=both-independent focus-loss=pass fixture=generated result=pass\n");
    return EXIT_SUCCESS;
  }
  return fail("fixed AppKit keys reach the installed guest and release independently");
}
#endif

static int fail(const char *message) {
  (void)fprintf(stderr, "host_input_session: %s failed\n", message);
  return EXIT_FAILURE;
}


#if defined(LF_HOST_EXPERIMENTAL_NES)
static NSEvent *nes_shift_event(unsigned short keyCode, BOOL shiftActive) {
  return [NSEvent keyEventWithType:NSEventTypeFlagsChanged
                           location:NSZeroPoint
                      modifierFlags:shiftActive ? NSEventModifierFlagShift : 0U
                          timestamp:0.0
                       windowNumber:0
                            context:nil
                        characters:@""
       charactersIgnoringModifiers:@""
                         isARepeat:NO
                            keyCode:keyCode];
}

static BOOL emit_nes_input_fixture(NSString *emitter, NSString *fixturePath) {
  NSTask *task = [[NSTask alloc] init];
  NSPipe *output = [NSPipe pipe];
  dispatch_semaphore_t exited = dispatch_semaphore_create(0);
  task.executableURL = [NSURL fileURLWithPath:emitter];
  task.arguments = @[@"--emit-nrom-file", fixturePath];
  task.standardOutput = output;
  task.standardError = output;
  task.terminationHandler = ^(NSTask *finished) {
    (void)finished;
    dispatch_semaphore_signal(exited);
  };
  NSError *launchError = nil;
  if (![task launchAndReturnError:&launchError]) return NO;
  if (dispatch_semaphore_wait(exited,
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) != 0) {
    [task terminate];
    if (dispatch_semaphore_wait(exited,
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1U * NSEC_PER_SEC))) != 0) {
      (void)kill(task.processIdentifier, SIGKILL);
      (void)dispatch_semaphore_wait(exited,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1U * NSEC_PER_SEC)));
    }
    return NO;
  }
  NSData *diagnostic = [output.fileHandleForReading readDataToEndOfFile];
  NSString *text = [[NSString alloc] initWithData:diagnostic
                                         encoding:NSUTF8StringEncoding];
  NSDictionary *attributes = [[NSFileManager defaultManager]
      attributesOfItemAtPath:fixturePath error:nil];
  return task.terminationStatus == 0 &&
      [attributes[NSFileSize] unsignedLongLongValue] == 24592U &&
      [text containsString:
          @"nesturbator_fixture_emitter: bytes=24592 storage=temporary output=build-only result=pass"];
}

static uint32_t nes_replay_input_mask(NSUInteger attempt) {
  return attempt >= 9U && attempt <= 16U ? UINT32_C(0x0001) : 0U;
}

static BOOL verify_nes_replay_input_order(NSString *fixturePath) {
  NSObject *traceLock = [[NSObject alloc] init];
  __block LFHostSession * __weak weakSession = nil;
  __block NSUInteger currentAttempt = 0U;
  __block NSUInteger finishedAdvances = 0U;
  __block NSUInteger eventPhase = 0U;
  __block NSUInteger startEvents = 0U;
  __block NSUInteger sampleEvents = 0U;
  __block NSUInteger coreEvents = 0U;
  __block NSUInteger finishEvents = 0U;
  __block uint64_t activeSequence = 0U;
  __block uint64_t sessionGeneration = 0U;
  __block uint64_t latestSequence = 0U;
  __block uint32_t activeMask = UINT32_MAX;
  __block uint32_t sampledMask = UINT32_MAX;
  __block BOOL traceGood = YES;
  BOOL passed = NO;
  __block BOOL stopped = NO;

  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame, NSData *audioSamples,
                                     NSUInteger capacity, uint32_t buttons) {
    (void)audioSamples;
    (void)capacity;
    if (event == LFHostSessionEventAdvanceStarted) {
      uint32_t mask = 0U;
      @synchronized(traceLock) {
        if (eventPhase != 0U || currentAttempt > 24U ||
            finishedAdvances != currentAttempt) {
          traceGood = NO;
        }
        activeSequence = (uint64_t)currentAttempt + 1U;
        activeMask = nes_replay_input_mask(currentAttempt);
        sampledMask = UINT32_MAX;
        mask = activeMask;
        eventPhase = 1U;
        ++startEvents;
      }
      [weakSession setInputButtons:mask];
    } else if (event == LFHostSessionEventInputSampled) {
      @synchronized(traceLock) {
        if (eventPhase != 1U || buttons != activeMask ||
            activeSequence != (uint64_t)currentAttempt + 1U) {
          traceGood = NO;
        }
        sampledMask = buttons;
        eventPhase = 2U;
        ++sampleEvents;
      }
    } else if (event == LFHostSessionEventCoreAdvanceStarted) {
      @synchronized(traceLock) {
        if (eventPhase != 2U || buttons != activeMask ||
            sampledMask != activeMask) {
          traceGood = NO;
        }
        eventPhase = 3U;
        ++coreEvents;
      }
    } else if (event == LFHostSessionEventAdvanceFinished) {
      @synchronized(traceLock) {
        if (eventPhase != 3U || frame == nil ||
            frame.sequence != activeSequence ||
            activeSequence != (uint64_t)currentAttempt + 1U) {
          traceGood = NO;
        }
        if (frame != nil) {
          if (sessionGeneration == 0U) {
            sessionGeneration = frame.generation;
          } else if (frame.generation != sessionGeneration) {
            traceGood = NO;
          }
          latestSequence = frame.sequence;
        }
        eventPhase = 0U;
        ++finishedAdvances;
        ++finishEvents;
      }
    }
  };

  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:dispatch_get_main_queue() clock:nil observer:observer];
  weakSession = session;
  if (session != nil && [session enableManualTimerDeliveryForTesting]) {
    __block BOOL openCompleted = NO;
    __block BOOL openSucceeded = NO;
    [session openSelectedContentAtPath:fixturePath
        completion:^(BOOL success, NSError *error) {
          (void)error;
          openSucceeded = success;
          openCompleted = YES;
        }];
    passed = run_loop_until(^{ return openCompleted; }, 5.0) && openSucceeded &&
        session.selectedProfileKind == LFHostProfileKindNES;
    @synchronized(traceLock) {
      passed = passed && traceGood && eventPhase == 0U &&
          finishedAdvances == 1U && startEvents == 1U && sampleEvents == 1U &&
          coreEvents == 1U && finishEvents == 1U && latestSequence == 1U &&
          sessionGeneration != 0U;
    }
    if (passed) {
      passed = wait_for_select_start(session);
    }

    for (NSUInteger attempt = 1U; passed && attempt <= 24U; ++attempt) {
      const uint32_t expectedMask = nes_replay_input_mask(attempt);
      @synchronized(traceLock) {
        if (!traceGood || eventPhase != 0U || finishedAdvances != attempt) {
          passed = NO;
        }
        currentAttempt = attempt;
      }
      if (!passed) break;

      __block BOOL attemptCompleted = NO;
      __block BOOL advanced = NO;
      __block lf_status inputStatus = LF_INVALID_ARGUMENT;
      __block lf_status advanceStatus = LF_INVALID_ARGUMENT;
      __block lf_run_result result = {.struct_size = sizeof(lf_run_result)};
      __block uint32_t completionSampledMask = UINT32_MAX;
      [session attemptAdvanceForTestingWithRequestMutation:nil
          completion:^(BOOL didAdvance, lf_status didSetInput,
                       lf_status didAdvanceStatus, lf_run_result didResult,
                       uint32_t didSample, BOOL selectPending) {
            (void)selectPending;
            advanced = didAdvance;
            inputStatus = didSetInput;
            advanceStatus = didAdvanceStatus;
            result = didResult;
            completionSampledMask = didSample;
            attemptCompleted = YES;
          }];
      passed = run_loop_until(^{ return attemptCompleted; }, 5.0) && advanced &&
          inputStatus == LF_OK && advanceStatus == LF_OK &&
          result.cumulative_units == (uint64_t)attempt + 1U &&
          result.sampled_buttons == expectedMask &&
          completionSampledMask == expectedMask;
      @synchronized(traceLock) {
        passed = passed && traceGood && eventPhase == 0U &&
            finishedAdvances == attempt + 1U &&
            startEvents == attempt + 1U && sampleEvents == attempt + 1U &&
            coreEvents == attempt + 1U && finishEvents == attempt + 1U &&
            latestSequence == (uint64_t)attempt + 1U;
        currentAttempt = 0U;
      }
    }
    @synchronized(traceLock) {
      passed = passed && traceGood && eventPhase == 0U &&
          finishedAdvances == 25U && startEvents == 25U &&
          sampleEvents == 25U && coreEvents == 25U && finishEvents == 25U &&
          latestSequence == 25U;
    }
  }

  if (session != nil) {
    [session stopWithCompletion:^{ stopped = YES; }];
    passed = run_loop_until(^{ return stopped; }, 5.0) && passed;
  }
  return passed;
}

static int run_nes_input_guest_session(const char *emitterArgument) {
  static const LFNativeKey controls[] = {
      {6U, @"z", UINT32_C(0x01)}, {7U, @"x", UINT32_C(0x02)},
      {36U, @"\r", UINT32_C(0x08)}, {126U, @"\uF700", UINT32_C(0x10)},
      {125U, @"\uF701", UINT32_C(0x20)}, {123U, @"\uF702", UINT32_C(0x40)},
      {124U, @"\uF703", UINT32_C(0x80)},
  };
  const char *failedStage = "fixture-emission";
  NSUInteger controlIndex = 0U;
  if (emitterArgument == NULL || emitterArgument[0] == '\0')
    return fail("NES fixture emitter argument");
  NSString *emitter = [NSString stringWithUTF8String:emitterArgument];
  NSString *directory = [NSTemporaryDirectory()
      stringByAppendingPathComponent:[NSString stringWithFormat:
          @"libfuturo-nes-input-%@", NSUUID.UUID.UUIDString]];
  NSString *fixturePath = [directory stringByAppendingPathComponent:@"generated.nes"];
  NSError *directoryError = nil;
  if (![[NSFileManager defaultManager] createDirectoryAtPath:directory
      withIntermediateDirectories:NO attributes:@{NSFilePosixPermissions : @0700}
      error:&directoryError] || !emit_nes_input_fixture(emitter, fixturePath)) {
    (void)[[NSFileManager defaultManager] removeItemAtPath:directory error:nil];
    return fail("bounded project-authored NROM emission");
  }

  __block uint32_t sampled = UINT32_MAX;
  __block NSUInteger sampleCount = 0U;
  __block LFHostSession *session = nil;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame, NSData *audioSamples,
                                     NSUInteger capacity, uint32_t buttons) {
    (void)frame; (void)audioSamples; (void)capacity;
    if (event == LFHostSessionEventInputSampled) {
      sampled = buttons;
      ++sampleCount;
    }
  };
  session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:dispatch_get_main_queue() clock:nil observer:observer];
  LFInputState *state = [[LFInputState alloc]
      initWithButtonsHandler:^(uint32_t buttons) {
        [session setInputButtons:buttons];
      }];
  [state selectProfileKind:LFInputProfileKindNES];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  [state observeWindow:nil application:NSApp];
  __block BOOL openFinished = NO;
  __block BOOL opened = NO;
  if (session != nil) {
    [session openSelectedContentAtPath:fixturePath
                            completion:^(BOOL success, NSError *error) {
      (void)error; opened = success; openFinished = YES;
    }];
  }
  BOOL passed = session != nil && view.acceptsFirstResponder &&
      state.profileKind == LFInputProfileKindNES &&
      state.supportedButtonsMask == UINT32_C(0x0000FFFF) &&
      run_loop_until(^{ return openFinished; }, 5.0) && opened &&
      session.selectedProfileKind == LFHostProfileKindNES &&
      wait_for_select_start(session);
  if (passed) {
    NSUInteger previous = sampleCount;
    passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0U); }, 2.0);
  }

  if (passed) failedStage = "fixed-key-map";
  for (NSUInteger index = 0U; passed &&
       index < sizeof(controls) / sizeof(controls[0]); ++index) {
    controlIndex = index;
    const LFNativeKey *key = &controls[index];
    NSUInteger previous = sampleCount;
    send_key(view, key, YES, NO);
    passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == key->bit); }, 2.0);
    if (!passed) break;
    previous = sampleCount;
    send_key(view, key, YES, YES);
    passed = state.buttons == key->bit &&
        run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == key->bit); }, 2.0);
    if (!passed) break;
    previous = sampleCount;
    send_key(view, key, NO, NO);
    passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0U); }, 2.0);
  }

  if (passed) {
    failedStage = "simultaneous-release";
    const LFNativeKey up = {126U, @"\uF700", UINT32_C(0x10)};
    const LFNativeKey a = {6U, @"z", UINT32_C(0x01)};
    NSUInteger previous = sampleCount;
    send_key(view, &up, YES, NO); send_key(view, &a, YES, NO);
    passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0x11U); }, 2.0);
    if (passed) {
      previous = sampleCount; send_key(view, &up, NO, NO);
      passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0x01U); }, 2.0);
    }
    if (passed) {
      previous = sampleCount; send_key(view, &a, NO, NO);
      passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0U); }, 2.0);
    }
  }
  if (passed) {
    failedStage = "shift-release";
    NSUInteger previous = sampleCount;
    [view flagsChanged:nes_shift_event(56U, YES)];
    passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0x04U); }, 2.0);
    if (passed) {
      [view flagsChanged:nes_shift_event(60U, YES)];
      [view flagsChanged:nes_shift_event(56U, YES)];
      passed = state.buttons == 0x04U;
    }
    if (passed) {
      previous = sampleCount; [view flagsChanged:nes_shift_event(60U, NO)];
      passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0U); }, 2.0);
    }
  }
  if (passed) {
    failedStage = "focus-loss-release";
    const LFNativeKey z = {6U, @"z", UINT32_C(0x01)};
    NSUInteger previous = sampleCount; send_key(view, &z, YES, NO);
    passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0x01U); }, 2.0);
    if (passed) {
      previous = sampleCount;
      [[NSNotificationCenter defaultCenter]
          postNotificationName:NSApplicationDidResignActiveNotification object:NSApp];
      passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0U); }, 2.0);
    }
    if (passed) {
      previous = sampleCount; send_key(view, &z, YES, NO);
      passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0x01U); }, 2.0);
      if (passed) {
        previous = sampleCount; (void)[view resignFirstResponder];
        passed = run_loop_until(^{ return (BOOL)(sampleCount > previous && sampled == 0U); }, 2.0);
      }
    }
  }

  if (passed) failedStage = "session-stop";
  [state stopObserving];
  __block BOOL stopped = NO;
  if (session != nil) {
    [session stopWithCompletion:^{ stopped = YES; }];
    passed = run_loop_until(^{ return stopped; }, 5.0) && passed;
  }
  if (passed) {
    failedStage = "deterministic-replay-input-order";
    passed = verify_nes_replay_input_order(fixturePath);
  }
  if (![[NSFileManager defaultManager] removeItemAtPath:directory error:nil])
    passed = NO;
  if (!passed) {
    (void)fprintf(stderr, "host_nes_input: stage=%s control=%lu state=0x%08x sampled=0x%08x samples=%lu profile=%ld\n",
        failedStage, (unsigned long)controlIndex, state.buttons, sampled,
        (unsigned long)sampleCount, (long)(session == nil ? -1 : session.selectedProfileKind));
    return fail("NES fixed keys, independent releases, and installed-session input");
  }
  (void)printf("host_nes_input: controls=z,x,return,arrows,shift repeated=pass simultaneous=pass release=pass focus-loss=app,view installed-session=pass deterministic-input-order=24 result=pass\n");
  return EXIT_SUCCESS;
}
#endif

int main(int argc, const char *argv[]) {
  @autoreleasepool {
#if defined(LF_HOST_EXPERIMENTAL_NES)
    if (argc == 3 && strcmp(argv[1], "--nes-input") == 0) {
      (void)[NSApplication sharedApplication];
      return run_nes_input_guest_session(argv[2]);
    }
#endif
#if defined(LF_HOST_DUAL_PROFILE)
    if (argc == 2 && strcmp(argv[1], "--dmg-input") == 0) {
      (void)[NSApplication sharedApplication];
      return run_dmg_input_guest_session();
    }
#endif
    if (argc != 2 || argv[1] == NULL || argv[1][0] == '\0') {
      return fail("fixture argument");
    }
    (void)[NSApplication sharedApplication];

    dispatch_semaphore_t firstAdvanceEntered = dispatch_semaphore_create(0);
    dispatch_semaphore_t releaseFirstAdvance = dispatch_semaphore_create(0);
    dispatch_semaphore_t secondAdvanceEntered = dispatch_semaphore_create(0);
    dispatch_semaphore_t releaseSecondAdvance = dispatch_semaphore_create(0);
    dispatch_semaphore_t stopped = dispatch_semaphore_create(0);
    dispatch_semaphore_t frameHandled = dispatch_semaphore_create(0);
    __block LFHostSession *session = nil;
    __block LFInputState *state = nil;
    __block LFInputView *view = nil;
    __block uint32_t currentMask = 0U;
    __block NSUInteger frameCount = 0U;
    __block NSUInteger advanceCount = 0U;
    __block NSUInteger advanceStartedCount = 0U;
    __block NSUInteger inputSampleCount = 0U;
    __block NSUInteger expectedTransitionCount = 0U;
    __block NSUInteger expectedTransitionIndex = 0U;
    __block NSUInteger lastDeliveredSequence = 0U;
    __block NSUInteger mainSentinelCount = 0U;
    uint32_t *sampledMasks = calloc(LF_HOST_INPUT_SAMPLE_LIMIT,
                                    sizeof(*sampledMasks));
    uint8_t *advanceColors = calloc(LF_HOST_INPUT_SAMPLE_LIMIT,
                                    sizeof(*advanceColors));
    uint8_t *advanceImageKinds = calloc(LF_HOST_INPUT_SAMPLE_LIMIT,
                                        sizeof(*advanceImageKinds));
    uint32_t *expectedTransitions = calloc(
        sizeof(kCases) / sizeof(kCases[0]) + 1U,
        sizeof(*expectedTransitions));
    __block uint32_t mostRecentSample = 0U;
    __block NSUInteger callOrderStage = 0U;
    __block BOOL callOrderPassed = YES;
    __block BOOL barrierTimedOut = NO;
    __block BOOL callbackFailed = NO;
    __block BOOL opened = NO;
    __block BOOL steadyStarted = NO;
    __block BOOL pcmOraclePassed = YES;
    __block BOOL pcmStorageValid = YES;

    if (sampledMasks == NULL || advanceColors == NULL ||
        advanceImageKinds == NULL || expectedTransitions == NULL) {
      free(sampledMasks);
      free(advanceColors);
      free(advanceImageKinds);
      free(expectedTransitions);
      return fail("oracle storage allocation");
    }

    LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                       LFHostFrame *frame,
                                       NSData *audioSamples,
                                       NSUInteger audioCapacitySamples,
                                       uint32_t inputButtons) {
      if (event == LFHostSessionEventAdvanceStarted) {
        ++advanceStartedCount;
        if (callOrderStage != 0U) {
          callOrderPassed = NO;
        }
        callOrderStage = 1U;
        if (advanceStartedCount > 1U) {
          wait_for_frame_handled(frameHandled);
        }
        if (advanceStartedCount == 2U) {
          dispatch_semaphore_signal(firstAdvanceEntered);
          const dispatch_time_t limit =
              dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC));
          if (dispatch_semaphore_wait(releaseFirstAdvance, limit) != 0) {
            barrierTimedOut = YES;
          }
        } else if (advanceStartedCount == 3U) {
          dispatch_semaphore_signal(secondAdvanceEntered);
          const dispatch_time_t limit =
              dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC));
          if (dispatch_semaphore_wait(releaseSecondAdvance, limit) != 0) {
            barrierTimedOut = YES;
          }
        }
        return;
      }
      if (event == LFHostSessionEventInputSampled) {
        if (inputSampleCount >= LF_HOST_INPUT_SAMPLE_LIMIT) {
          callbackFailed = YES;
          callOrderPassed = NO;
          return;
        }
        const BOOL firstSample = inputSampleCount == 0U;
        BOOL isNextTransition = NO;
        @synchronized(session) {
          const BOOL transitionPending = expectedTransitionIndex <
                                         expectedTransitionCount;
          isNextTransition = transitionPending &&
              inputButtons == expectedTransitions[expectedTransitionIndex];
          if (isNextTransition) {
            ++expectedTransitionIndex;
          }
        }
        const uint32_t currentExpected = firstSample
            ? UINT32_C(0x0001)
            : sampledMasks[inputSampleCount - 1U];
        if (callOrderStage != 1U ||
            (inputButtons != currentExpected && !isNextTransition)) {
          callOrderPassed = NO;
        }
        sampledMasks[inputSampleCount] = inputButtons;
        ++inputSampleCount;
        mostRecentSample = inputButtons;
        callOrderStage = 2U;
        return;
      }
      if (event == LFHostSessionEventCoreAdvanceStarted) {
        if (callOrderStage != 2U || inputButtons != mostRecentSample) {
          callOrderPassed = NO;
        }
        callOrderStage = 3U;
        return;
      }
      if (event == LFHostSessionEventAdvanceFinished) {
        if (callOrderStage != 3U || inputButtons != mostRecentSample) {
          callOrderPassed = NO;
        }
        callOrderStage = 0U;
        const BOOL valid = frame != nil && audioSamples != nil &&
                           frame.sequence > 0U &&
                           frame.sequence <= LF_HOST_INPUT_SAMPLE_LIMIT &&
                           frame.rawIndices.length == 320U * 242U &&
                           audioCapacitySamples == 801U &&
                           (audioSamples.length % sizeof(int16_t)) == 0U &&
                           audioSamples.length <=
                               audioCapacitySamples * sizeof(int16_t);
        if (!valid) {
          pcmStorageValid = NO;
          callOrderPassed = NO;
          return;
        }
        uint8_t expectedColor = 0U;
        const BOOL knownInput = expected_color_for_buttons(
            inputButtons, &expectedColor);
        if (!knownInput || frame.sequence != advanceCount + 1U) {
          callbackFailed = YES;
          return;
        }
        const BOOL resetSample =
            inputButtons == LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET;
        const BOOL imageMatches = resetSample ? YES : advanceCount == 0U
            ? lf_muhtari_oracle_first_image(
                  frame.rawIndices.bytes, 320U, expectedColor) != 0
            : lf_muhtari_oracle_steady_image(
                  frame.rawIndices.bytes, 320U, expectedColor) != 0;
        if (!imageMatches) {
          callbackFailed = YES;
          callOrderPassed = NO;
          return;
        }
        advanceColors[frame.sequence - 1U] = expectedColor;
        advanceImageKinds[frame.sequence - 1U] = resetSample
            ? 0U
            : advanceCount == 0U ? 1U : 2U;
        pcmOraclePassed = pcmOraclePassed &&
            (advanceCount >= LF_MUHTARI_ORACLE_FRAME_COUNT ||
             lf_muhtari_oracle_pcm_matches(
                 (const int16_t *)audioSamples.bytes,
                 audioSamples.length / sizeof(int16_t), advanceCount,
                 (char[65]){0}) != 0);
        ++advanceCount;
      }
    };

    session = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) {
          const NSUInteger frameIndex = frameCount;
          ++frameCount;
          if (frameIndex >= sizeof(kCases) / sizeof(kCases[0]) + 1U ||
              frame.sequence == 0U ||
              frame.sequence <= lastDeliveredSequence ||
              frame.sequence > advanceCount) {
            callbackFailed = YES;
            [session stopWithCompletion:^{
              dispatch_semaphore_signal(stopped);
            }];
            return;
          }
          const NSUInteger sequenceIndex = frame.sequence - 1U;
          const uint8_t expectedColor = advanceColors[sequenceIndex];
          const uint8_t imageKind = advanceImageKinds[sequenceIndex];
          const BOOL imageMatches = imageKind == 0U ? YES : imageKind == 1U
              ? lf_muhtari_oracle_first_image(
                    frame.rawIndices.bytes, 320U, expectedColor) != 0
              : lf_muhtari_oracle_steady_image(
                    frame.rawIndices.bytes, 320U, expectedColor) != 0;
          if (!imageMatches) {
            callbackFailed = YES;
            (void)fprintf(stderr,
                          "host_input_session: frame %lu sampled 0x%05x; "
                          "expected color 0x%02x, first-row="
                          "%02x/%02x and next-row=%02x\n",
                          (unsigned long)frame.sequence,
                          sampledMasks[sequenceIndex], expectedColor,
                          ((const uint8_t *)frame.rawIndices.bytes)
                              [224U * 320U + 64U],
                          ((const uint8_t *)frame.rawIndices.bytes)
                              [224U * 320U + 319U],
                          ((const uint8_t *)frame.rawIndices.bytes)
                              [225U * 320U]);
            [session stopWithCompletion:^{
              dispatch_semaphore_signal(stopped);
            }];
            return;
          }
          lastDeliveredSequence = frame.sequence;
          if (frameIndex == sizeof(kCases) / sizeof(kCases[0])) {
            [session stopWithCompletion:^{
              dispatch_semaphore_signal(stopped);
            }];
            return;
          }
          if (frameIndex >= 2U) {
            const NSUInteger nextTestIndex = frameIndex;
            const uint32_t nextMask = kCases[nextTestIndex].buttons;
            BOOL queued = NO;
            @synchronized(session) {
              if (expectedTransitionCount <
                  sizeof(kCases) / sizeof(kCases[0]) + 1U) {
                expectedTransitions[expectedTransitionCount++] = nextMask;
                queued = YES;
              }
            }
            if (!queued) {
              callbackFailed = YES;
              [session stopWithCompletion:^{
                dispatch_semaphore_signal(stopped);
              }];
              return;
            }
            if (nextTestIndex == kMenuResetCaseIndex) {
              transition_to_mask(view, currentMask, 0U);
              currentMask = 0U;
              [session queueConsoleResetPulse];
            } else {
              transition_to_mask(view, currentMask, nextMask);
              currentMask = nextMask;
            }
          }
          if (frameIndex == 0U) {
            [session startSteadyUpdatesWithCompletion:^(BOOL success,
                                                        NSError *error) {
              (void)error;
              steadyStarted = success;
              if (!success) {
                callbackFailed = YES;
                [session stopWithCompletion:^{
                  dispatch_semaphore_signal(stopped);
                }];
              }
            }];
          }
          dispatch_semaphore_signal(frameHandled);
        }
        callbackQueue:dispatch_get_main_queue()
                clock:nil
             observer:observer];
    if (session == nil) {
      return fail("session construction");
    }

    __weak LFHostSession *weakSession = session;
    state = [[LFInputState alloc] initWithButtonsHandler:^(uint32_t buttons) {
      [weakSession setInputButtons:buttons];
    }];
    view = [[LFInputView alloc] initWithFrame:NSZeroRect];
    view.inputState = state;
    [state observeWindow:nil application:NSApp];
    transition_to_mask(view, 0U, UINT32_C(0x0001));
    currentMask = UINT32_C(0x0001);

    NSString *fixturePath = [NSString stringWithUTF8String:argv[1]];
    [session openContentAtPath:fixturePath
                    completion:^(BOOL success, NSError *error) {
                      (void)error;
                      opened = success;
                    }];

    __block BOOL firstBarrierEntered = NO;
    if (!run_loop_until(^{
          if (!firstBarrierEntered &&
              semaphore_completed_now(firstAdvanceEntered)) {
            firstBarrierEntered = YES;
          }
          return (BOOL)(firstBarrierEntered || callbackFailed);
        }, 5.0) || callbackFailed) {
      [session stopWithCompletion:^{ dispatch_semaphore_signal(stopped); }];
      (void)run_loop_until(^{ return semaphore_completed_now(stopped); }, 5.0);
      return fail("first steady-frame barrier was not reached");
    }

    __block BOOL mainInputProcessed = NO;
    (void)[NSTimer
        scheduledTimerWithTimeInterval:0.001
                               repeats:NO
                                 block:^(NSTimer *timer) {
                                   (void)timer;
                                   if (![NSThread isMainThread]) {
                                     callbackFailed = YES;
                                   }
                                   transition_to_mask(view, currentMask,
                                                      kCases[0].buttons);
                                   currentMask = kCases[0].buttons;
                                   @synchronized(session) {
                                     expectedTransitions[expectedTransitionCount++] =
                                         kCases[0].buttons;
                                   }
                                   ++mainSentinelCount;
                                   mainInputProcessed = YES;
                                   dispatch_semaphore_signal(releaseFirstAdvance);
                                 }];
    if (!run_loop_until(^{ return mainInputProcessed; }, 2.0)) {
      dispatch_semaphore_signal(releaseFirstAdvance);
      [session stopWithCompletion:^{ dispatch_semaphore_signal(stopped); }];
      (void)run_loop_until(^{
        return semaphore_completed_now(stopped);
      }, 5.0);
      return fail("main-thread input sentinel did not run during the barrier");
    }

    __block BOOL secondBarrierEntered = NO;
    const BOOL secondBarrierWaited = run_loop_until(^{
          if (!secondBarrierEntered &&
              semaphore_completed_now(secondAdvanceEntered)) {
            secondBarrierEntered = YES;
          }
          return (BOOL)(secondBarrierEntered || callbackFailed);
        }, 5.0);
    if (callbackFailed) {
      (void)run_loop_until(^{ return semaphore_completed_now(stopped); }, 5.0);
      [state stopObserving];
      return fail("native input and real-core oracle sequence");
    }
    if (!secondBarrierWaited || !secondBarrierEntered) {
      dispatch_semaphore_signal(releaseSecondAdvance);
      [session stopWithCompletion:^{ dispatch_semaphore_signal(stopped); }];
      (void)run_loop_until(^{ return semaphore_completed_now(stopped); }, 5.0);
      return fail("focus-loss barrier was not reached");
    }

    __block BOOL focusSentinelProcessed = NO;
    (void)[NSTimer
        scheduledTimerWithTimeInterval:0.001
                               repeats:NO
                                 block:^(NSTimer *timer) {
                                   (void)timer;
                                   [[NSNotificationCenter defaultCenter]
                                       postNotificationName:
                                           NSApplicationDidResignActiveNotification
                                                     object:NSApp];
                                   currentMask = 0U;
                                   @synchronized(session) {
                                     expectedTransitions[expectedTransitionCount++] =
                                         0U;
                                   }
                                   ++mainSentinelCount;
                                   focusSentinelProcessed = YES;
                                   dispatch_semaphore_signal(releaseSecondAdvance);
                                 }];
    if (!run_loop_until(^{ return focusSentinelProcessed; }, 2.0)) {
      dispatch_semaphore_signal(releaseSecondAdvance);
      [session stopWithCompletion:^{ dispatch_semaphore_signal(stopped); }];
      (void)run_loop_until(^{ return semaphore_completed_now(stopped); }, 5.0);
      return fail("main-thread focus-loss sentinel did not run during the barrier");
    }

    if (!run_loop_until(^{
          return semaphore_completed_now(stopped);
        }, 10.0)) {
      [session stopWithCompletion:^{ dispatch_semaphore_signal(stopped); }];
      (void)run_loop_until(^{
        return semaphore_completed_now(stopped);
      }, 5.0);
      return fail("bounded session stop");
    }
    [state stopObserving];

    __block BOOL sampledMasksMatch = NO;
    @synchronized(session) {
      sampledMasksMatch = expectedTransitionIndex == expectedTransitionCount &&
                          expectedTransitionCount ==
                              sizeof(kCases) / sizeof(kCases[0]);
    }

    const NSUInteger keyboardResetSampleIndex =
        kKeyboardResetCaseIndex + 1U;
    const NSUInteger keyboardResetReleaseSampleIndex =
        kKeyboardResetReleaseCaseIndex + 1U;
    const NSUInteger menuResetSampleIndex = kMenuResetCaseIndex + 1U;
    const NSUInteger menuResetReleaseSampleIndex =
        kMenuResetReleaseCaseIndex + 1U;
    const BOOL resetSamplesPassed =
        inputSampleCount > menuResetReleaseSampleIndex &&
        sampledMasks[keyboardResetSampleIndex] ==
            LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET &&
        sampledMasks[keyboardResetReleaseSampleIndex] == 0U &&
        sampledMasks[menuResetSampleIndex] ==
            LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET &&
        sampledMasks[menuResetReleaseSampleIndex] == 0U;

    if (!opened || !steadyStarted || callbackFailed || barrierTimedOut ||
        mainSentinelCount != 2U ||
        frameCount != sizeof(kCases) / sizeof(kCases[0]) + 1U ||
        advanceCount < frameCount || inputSampleCount != advanceCount ||
        callOrderStage != 0U || !callOrderPassed || !sampledMasksMatch ||
        !pcmStorageValid ||
        !pcmOraclePassed || !resetSamplesPassed) {
      return fail("native input and real-core oracle sequence");
    }

    if (!run_two_button_guest_session()) {
      return fail("fresh native session exposes four guest-visible ProLine buttons");
    }
    if (!run_select_pulse_guest_session()) {
      return fail("session-owned Select pulse matches generated guest output");
    }

    (void)printf(
        "host_input_session: expected-steps=%lu samples=%lu delivered-frames=%lu "
        "native=11 reset=keyboard,menu-pulse,one-frame-release=pass release=pass both=pass "
        "mixed=pass held=pass later-change=pass queue-barrier=pass "
        "focus-loss=pass call-order=pass main-sentinel=2 pcm=valid "
        "coalescing=allowed two-button-pin-session=16 "
        "keys=x,space,g,f releases=pass select-pulse=pass result=pass\n",
        (unsigned long)(sizeof(kCases) / sizeof(kCases[0]) + 1U),
        (unsigned long)inputSampleCount, (unsigned long)frameCount);
    (void)printf(
        "host_input_session: two-button-z-key=6 right-fire=pass "
        "space-alias=pass z-and-x=pass result=pass\n");
    (void)printf(
        "host_input_session: select-oracle=high,low,high pulse=one-advance "
        "coalescing=queued,in-flight preservation=pause,zero,buffer "
        "terminal-clear=pass fresh-session=pass result=pass\n");
    return EXIT_SUCCESS;
  }
}
