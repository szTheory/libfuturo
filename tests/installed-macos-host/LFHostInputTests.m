/* SPDX-License-Identifier: MIT */
#import "LFHost.h"
#import "LFHostSessionTesting.h"
#import "LFInputState.h"

#include "muhtari_oracle.h"

#include <stdio.h>
#include <stdlib.h>
#include <signal.h>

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

static const LFNativeKey kKeys[] = {
    {126U, @"\uF700", UINT32_C(0x0010)},
    {125U, @"\uF701", UINT32_C(0x0020)},
    {123U, @"\uF702", UINT32_C(0x0040)},
    {124U, @"\uF703", UINT32_C(0x0080)},
    {49U, @" ", UINT32_C(0x0001)},
    {3U, @"f", UINT32_C(0x0100)},
    {13U, @"w", UINT32_C(0x1000)},
    {1U, @"s", UINT32_C(0x2000)},
    {0U, @"a", UINT32_C(0x4000)},
    {2U, @"d", UINT32_C(0x8000)},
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
};

static BOOL expected_color_for_buttons(uint32_t buttons, uint8_t *color) {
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

static BOOL semaphore_completed_now(dispatch_semaphore_t semaphore) {
  return dispatch_semaphore_wait(semaphore, DISPATCH_TIME_NOW) == 0 ? YES : NO;
}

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
  if (![[NSFileManager defaultManager] removeItemAtPath:directory error:nil])
    passed = NO;
  if (!passed) {
    (void)fprintf(stderr, "host_nes_input: stage=%s control=%lu state=0x%08x sampled=0x%08x samples=%lu profile=%ld\n",
        failedStage, (unsigned long)controlIndex, state.buttons, sampled,
        (unsigned long)sampleCount, (long)(session == nil ? -1 : session.selectedProfileKind));
    return fail("NES fixed keys, independent releases, and installed-session input");
  }
  (void)printf("host_nes_input: controls=z,x,return,arrows,shift repeated=pass simultaneous=pass release=pass focus-loss=app,view installed-session=pass result=pass\n");
  return EXIT_SUCCESS;
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
#if defined(LF_HOST_EXPERIMENTAL_NES)
    if (argc == 3 && strcmp(argv[1], "--nes-input") == 0) {
      (void)[NSApplication sharedApplication];
      return run_nes_input_guest_session(argv[2]);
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
        const BOOL imageMatches = advanceCount == 0U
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
        advanceImageKinds[frame.sequence - 1U] =
            advanceCount == 0U ? 1U : 2U;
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
          const BOOL imageMatches = advanceImageKinds[sequenceIndex] == 1U
              ? lf_muhtari_oracle_first_image(
                    frame.rawIndices.bytes, 320U, expectedColor) != 0
              : lf_muhtari_oracle_steady_image(
                    frame.rawIndices.bytes, 320U, expectedColor) != 0;
          if (!imageMatches) {
            callbackFailed = YES;
            (void)fprintf(stderr,
                          "host_input_session: frame %lu sampled 0x%04x; "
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
            transition_to_mask(view, currentMask, nextMask);
            currentMask = nextMask;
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

    if (!opened || !steadyStarted || callbackFailed || barrierTimedOut ||
        mainSentinelCount != 2U ||
        frameCount != sizeof(kCases) / sizeof(kCases[0]) + 1U ||
        advanceCount < frameCount || inputSampleCount != advanceCount ||
        callOrderStage != 0U || !callOrderPassed || !sampledMasksMatch ||
        !pcmStorageValid ||
        !pcmOraclePassed) {
      return fail("native input and real-core oracle sequence");
    }

    (void)printf(
        "host_input_session: expected-steps=16 samples=%lu delivered-frames=%lu "
        "native=10 release=pass both=pass "
        "mixed=pass held=pass later-change=pass queue-barrier=pass "
        "focus-loss=pass call-order=pass main-sentinel=2 pcm=valid "
        "coalescing=allowed result=pass\n",
        (unsigned long)inputSampleCount, (unsigned long)frameCount);
    return EXIT_SUCCESS;
  }
}
