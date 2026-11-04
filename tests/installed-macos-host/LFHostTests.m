/* SPDX-License-Identifier: MIT */
#import "LFHost.h"

#include "LFHostAudioMetadata.h"
#include "muhtari_oracle.h"

#include <inttypes.h>
#include <stdio.h>
#include <string.h>
#include <time.h>

static int fail(const char *message) {
  (void)fprintf(stderr, "host_tracer: %s failed\n", message);
  return 1;
}

typedef enum audio_metadata_field {
  AUDIO_METADATA_ENCODING,
  AUDIO_METADATA_LAYOUT,
  AUDIO_METADATA_RATE_NUMERATOR,
  AUDIO_METADATA_RATE_DENOMINATOR,
  AUDIO_METADATA_CHANNELS
} audio_metadata_field;

typedef struct audio_metadata_case {
  audio_metadata_field field;
  const char *name;
  uint32_t value;
} audio_metadata_case;

static const audio_metadata_case unsupported_audio_metadata[] = {
    {AUDIO_METADATA_ENCODING, "encoding-zero", 0U},
    {AUDIO_METADATA_ENCODING, "encoding-unknown", 2U},
    {AUDIO_METADATA_LAYOUT, "layout-zero", 0U},
    {AUDIO_METADATA_LAYOUT, "layout-unknown", 2U},
    {AUDIO_METADATA_RATE_NUMERATOR, "rate-numerator-zero", 0U},
    {AUDIO_METADATA_RATE_NUMERATOR, "rate-numerator-low", 47999U},
    {AUDIO_METADATA_RATE_NUMERATOR, "rate-numerator-high", 48001U},
    {AUDIO_METADATA_RATE_NUMERATOR, "rate-numerator-maximum", UINT32_MAX},
    {AUDIO_METADATA_RATE_DENOMINATOR, "rate-denominator-zero", 0U},
    {AUDIO_METADATA_RATE_DENOMINATOR, "rate-denominator-two", 2U},
    {AUDIO_METADATA_RATE_DENOMINATOR, "rate-denominator-maximum", UINT32_MAX},
    {AUDIO_METADATA_CHANNELS, "channels-zero", 0U},
    {AUDIO_METADATA_CHANNELS, "channels-two", 2U},
    {AUDIO_METADATA_CHANNELS, "channels-maximum", UINT32_MAX},
};

static lf_profile supported_profile_audio(void) {
  lf_profile profile = {0};
  profile.audio_encoding = LF_AUDIO_S16_NATIVE;
  profile.audio_layout = LF_AUDIO_INTERLEAVED;
  profile.audio_rate_numerator = 48000U;
  profile.audio_rate_denominator = 1U;
  profile.audio_channels = 1U;
  return profile;
}

static lf_run_result supported_result_audio(void) {
  lf_run_result result = {0};
  result.audio_encoding = LF_AUDIO_S16_NATIVE;
  result.audio_layout = LF_AUDIO_INTERLEAVED;
  result.audio_rate_numerator = 48000U;
  result.audio_rate_denominator = 1U;
  result.audio_channels = 1U;
  return result;
}

static const char *audio_metadata_field_name(audio_metadata_field field) {
  switch (field) {
  case AUDIO_METADATA_ENCODING:
    return "encoding";
  case AUDIO_METADATA_LAYOUT:
    return "layout";
  case AUDIO_METADATA_RATE_NUMERATOR:
    return "rate-numerator";
  case AUDIO_METADATA_RATE_DENOMINATOR:
    return "rate-denominator";
  case AUDIO_METADATA_CHANNELS:
    return "channels";
  }
  return "unknown";
}

static void set_profile_audio_field(lf_profile *profile,
                                    audio_metadata_field field,
                                    uint32_t value) {
  switch (field) {
  case AUDIO_METADATA_ENCODING:
    profile->audio_encoding = (lf_audio_encoding)value;
    break;
  case AUDIO_METADATA_LAYOUT:
    profile->audio_layout = (lf_audio_layout)value;
    break;
  case AUDIO_METADATA_RATE_NUMERATOR:
    profile->audio_rate_numerator = value;
    break;
  case AUDIO_METADATA_RATE_DENOMINATOR:
    profile->audio_rate_denominator = value;
    break;
  case AUDIO_METADATA_CHANNELS:
    profile->audio_channels = value;
    break;
  }
}

static void set_result_audio_field(lf_run_result *result,
                                   audio_metadata_field field,
                                   uint32_t value) {
  switch (field) {
  case AUDIO_METADATA_ENCODING:
    result->audio_encoding = (lf_audio_encoding)value;
    break;
  case AUDIO_METADATA_LAYOUT:
    result->audio_layout = (lf_audio_layout)value;
    break;
  case AUDIO_METADATA_RATE_NUMERATOR:
    result->audio_rate_numerator = value;
    break;
  case AUDIO_METADATA_RATE_DENOMINATOR:
    result->audio_rate_denominator = value;
    break;
  case AUDIO_METADATA_CHANNELS:
    result->audio_channels = value;
    break;
  }
}

static int fail_audio_metadata_case(const char *record, const char *name,
                                    uint32_t value) {
  (void)fprintf(stderr,
                "host_tracer: audio metadata accepted unsupported %s.%s=%"
                PRIu32 "\n",
                record, name, value);
  return 1;
}

static int verify_audio_metadata(void) {
  const lf_profile validProfile = supported_profile_audio();
  const lf_run_result validResult = supported_result_audio();
  if (!lf_host_profile_audio_is_supported(&validProfile) ||
      !lf_host_result_audio_is_supported(&validResult)) {
    return fail("audio metadata rejected the supported tuple");
  }
  if (lf_host_profile_audio_is_supported(NULL) ||
      lf_host_result_audio_is_supported(NULL)) {
    return fail("audio metadata accepted null input");
  }

  const size_t caseCount = sizeof(unsupported_audio_metadata) /
                           sizeof(unsupported_audio_metadata[0]);
  for (size_t index = 0U; index < caseCount; ++index) {
    const audio_metadata_case testCase = unsupported_audio_metadata[index];
    lf_profile profile = supported_profile_audio();
    set_profile_audio_field(&profile, testCase.field, testCase.value);
    if (lf_host_profile_audio_is_supported(&profile)) {
      return fail_audio_metadata_case("profile", testCase.name,
                                      testCase.value);
    }

    lf_run_result result = supported_result_audio();
    set_result_audio_field(&result, testCase.field, testCase.value);
    if (lf_host_result_audio_is_supported(&result)) {
      return fail_audio_metadata_case("result", testCase.name,
                                      testCase.value);
    }
  }

  lf_profile alternateProfile = supported_profile_audio();
  alternateProfile.audio_rate_numerator = 96000U;
  alternateProfile.audio_rate_denominator = 2U;
  lf_run_result alternateResult = supported_result_audio();
  alternateResult.audio_rate_numerator = 96000U;
  alternateResult.audio_rate_denominator = 2U;
  if (lf_host_profile_audio_is_supported(&alternateProfile) ||
      lf_host_result_audio_is_supported(&alternateResult)) {
    return fail("audio metadata accepted the equivalent 96000/2 tuple");
  }

  lf_run_result zeroSampleResult = supported_result_audio();
  zeroSampleResult.audio_channels = 2U;
  if (zeroSampleResult.audio_produced_samples != 0U ||
      lf_host_result_audio_is_supported(&zeroSampleResult)) {
    return fail("audio metadata accepted an invalid zero-sample result");
  }

  if (!lf_host_profile_audio_is_supported(&validProfile) ||
      lf_host_result_audio_is_supported(&zeroSampleResult)) {
    return fail("audio metadata did not reject a result under a valid profile");
  }

  lf_profile sharedUnsupportedProfile = supported_profile_audio();
  lf_run_result sharedUnsupportedResult = supported_result_audio();
  sharedUnsupportedProfile.audio_rate_numerator = 96000U;
  sharedUnsupportedProfile.audio_rate_denominator = 2U;
  sharedUnsupportedResult.audio_rate_numerator = 96000U;
  sharedUnsupportedResult.audio_rate_denominator = 2U;
  if (lf_host_profile_audio_is_supported(&sharedUnsupportedProfile) ||
      lf_host_result_audio_is_supported(&sharedUnsupportedResult)) {
    return fail("audio metadata accepted a shared unsupported profile/result tuple");
  }
  return 0;
}

static uint64_t monotonic_nanoseconds(void) {
  struct timespec now = {0, 0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0 || now.tv_sec < 0 ||
      now.tv_nsec < 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000000000) +
         (uint64_t)now.tv_nsec;
}

static BOOL pcm_matches(NSData *samples, NSUInteger expectedCount,
                        size_t oracleIndex) {
  if (samples.length != expectedCount * sizeof(int16_t)) {
    return NO;
  }
  char actual[65];
  return lf_muhtari_oracle_pcm_matches((const int16_t *)samples.bytes,
                                        expectedCount, oracleIndex, actual) != 0;
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    if (argc != 2 || argv[1] == NULL || argv[1][0] == '\0') {
      return fail("fixture argument");
    }
    if (verify_audio_metadata() != 0) {
      return EXIT_FAILURE;
    }

    dispatch_queue_t callbackQueue =
        dispatch_queue_create("org.libfuturo.host.tracer.callbacks",
                              DISPATCH_QUEUE_SERIAL);
    dispatch_semaphore_t stopped = dispatch_semaphore_create(0);
    NSObject *clockLock = [[NSObject alloc] init];
    __block uint64_t clockOffset = 0U;
    __block LFHostSession *session = nil;
    __block LFHostFrame *firstFrame = nil;
    __block NSData *retainedFirstRaw = nil;
    __block NSUInteger frameCount = 0U;
    __block NSUInteger openCompletions = 0U;
    __block NSUInteger startCompletions = 0U;
    __block NSUInteger startedCalls = 0U;
    __block NSUInteger finishedCalls = 0U;
    __block NSUInteger activeCalls = 0U;
    __block NSUInteger maximumActiveCalls = 0U;
    __block NSUInteger destroyEvents = 0U;
    __block NSUInteger firstSamples = 0U;
    __block NSUInteger steadySamples = 0U;
    __block NSUInteger firstCapacity = 0U;
    __block NSUInteger steadyCapacity = 0U;
    __block BOOL firstImageValid = NO;
    __block BOOL steadyImageValid = NO;
    __block BOOL firstPcmValid = NO;
    __block BOOL steadyPcmValid = NO;
    __block BOOL snapshotStayedImmutable = NO;
    __block BOOL opened = NO;
    __block BOOL steadyStarted = NO;
    __block BOOL observerFailed = NO;
    __block BOOL callbackFailed = NO;
    __block BOOL contentReleasedBeforeAdvance = NO;
    __block BOOL contentReleased = NO;
    __block BOOL overlapRejected = NO;

    LFHostClock clock = ^uint64_t{
      @synchronized(clockLock) {
        return monotonic_nanoseconds() + clockOffset;
      }
    };
    LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                       LFHostFrame *frame,
                                       NSData *audioSamples,
                                       NSUInteger audioCapacitySamples,
                                       uint32_t inputButtons) {
      (void)inputButtons;
      if (event == LFHostSessionEventAdvanceStarted) {
        if (activeCalls != 0U || !contentReleased) {
          observerFailed = YES;
        }
        ++activeCalls;
        ++startedCalls;
        if (activeCalls > maximumActiveCalls) {
          maximumActiveCalls = activeCalls;
        }
        return;
      }
      if (event == LFHostSessionEventAdvanceFinished) {
        if (activeCalls != 1U || frame == nil || audioSamples == nil ||
            audioCapacitySamples != 801U) {
          observerFailed = YES;
        }
        if (activeCalls > 0U) {
          --activeCalls;
        }
        ++finishedCalls;
        if (frame == nil || audioSamples == nil) {
          return;
        }
        if (frame.sequence == 1U) {
          firstSamples = frame.audioProducedSamples;
          firstCapacity = audioCapacitySamples;
          firstImageValid =
              lf_muhtari_oracle_first_image(frame.rawIndices.bytes, 320U,
                                             UINT8_C(0x11)) != 0;
          firstPcmValid = pcm_matches(audioSamples, firstSamples, 0U);
          @synchronized(clockLock) {
            clockOffset = UINT64_C(20000000);
          }
        } else if (frame.sequence == 2U) {
          steadySamples = frame.audioProducedSamples;
          steadyCapacity = audioCapacitySamples;
          steadyImageValid =
              lf_muhtari_oracle_steady_image(frame.rawIndices.bytes, 320U,
                                             UINT8_C(0x33)) != 0;
          steadyPcmValid = pcm_matches(audioSamples, steadySamples, 1U);
        } else {
          observerFailed = YES;
        }
        return;
      }
      if (event == LFHostSessionEventContentReleased) {
        contentReleased = YES;
        contentReleasedBeforeAdvance = startedCalls == 0U;
        return;
      }
      if (event == LFHostSessionEventInstanceDestroyed) {
        ++destroyEvents;
      }
    };

    session = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) {
          ++frameCount;
          if (frame.sequence == 1U) {
            firstFrame = frame;
            retainedFirstRaw = [frame.rawIndices copy];
            [session setInputButtons:0U];
            [session
                startSteadyUpdatesWithCompletion:^(BOOL success,
                                                    NSError *error) {
                  (void)error;
                  ++startCompletions;
                  steadyStarted = success;
                  if (!success) {
                    callbackFailed = YES;
                    [session stopWithCompletion:^{
                      dispatch_semaphore_signal(stopped);
                    }];
                  }
                }];
          } else if (frame.sequence == 2U) {
            snapshotStayedImmutable =
                retainedFirstRaw != nil &&
                [retainedFirstRaw isEqualToData:firstFrame.rawIndices];
            [session stopWithCompletion:^{
              dispatch_semaphore_signal(stopped);
            }];
          } else {
            callbackFailed = YES;
            [session stopWithCompletion:^{
              dispatch_semaphore_signal(stopped);
            }];
          }
        }
        callbackQueue:callbackQueue
                clock:clock
             observer:observer];
    if (session == nil) {
      return fail("session construction");
    }

    [session setInputButtons:UINT32_C(0x0001)];
    NSString *fixturePath = [NSString stringWithUTF8String:argv[1]];
    [session openContentAtPath:fixturePath
                    completion:^(BOOL success, NSError *error) {
                      ++openCompletions;
                      opened = success;
                      if (!success) {
                        (void)fprintf(stderr, "host_tracer: open error: %s\n",
                                      error.localizedDescription.UTF8String);
                        callbackFailed = YES;
                        [session stopWithCompletion:^{
                          dispatch_semaphore_signal(stopped);
                        }];
                      }
                    }];
    [session openContentAtPath:fixturePath
                    completion:^(BOOL success, NSError *error) {
                      ++openCompletions;
                      overlapRejected = !success &&
                          [error.domain isEqualToString:LFHostSessionErrorDomain] &&
                          error.code == LFHostSessionErrorInvalidRequest;
                      if (!overlapRejected) {
                        callbackFailed = YES;
                      }
                    }];

    const dispatch_time_t timeout =
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10U * NSEC_PER_SEC));
    if (dispatch_semaphore_wait(stopped, timeout) != 0) {
      [session stopWithCompletion:^{ dispatch_semaphore_signal(stopped); }];
      return fail("bounded stop");
    }
    dispatch_sync(callbackQueue, ^{});

    if (observerFailed || callbackFailed || !opened || !steadyStarted ||
        frameCount != 2U ||
        openCompletions != 2U || startCompletions != 1U || !overlapRejected ||
        startedCalls != 2U || finishedCalls != 2U || activeCalls != 0U ||
        maximumActiveCalls != 1U || destroyEvents != 1U ||
        firstSamples != LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES ||
        steadySamples != LF_MUHTARI_ORACLE_STEADY_FRAME_SAMPLES ||
        firstCapacity != 801U || steadyCapacity != 801U ||
        !firstImageValid || !steadyImageValid || !firstPcmValid ||
        !steadyPcmValid || !snapshotStayedImmutable ||
        !contentReleasedBeforeAdvance) {
      if (firstFrame != nil && !firstImageValid) {
        const uint8_t *pixels = firstFrame.rawIndices.bytes;
        size_t mismatch = 0U;
        for (; mismatch < firstFrame.rawIndices.length; ++mismatch) {
          const size_t y = mismatch / 320U;
          const size_t x = mismatch % 320U;
          uint8_t expected = 0U;
          if (y == LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW &&
              x >= LF_MUHTARI_ORACLE_FIRST_CHANGED_PIXEL) {
            expected = UINT8_C(0x11);
          } else if (y > LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW) {
            expected = UINT8_C(0x11);
          }
          if (pixels[mismatch] != expected) {
            break;
          }
        }
        const size_t y = mismatch / 320U;
        const size_t x = mismatch % 320U;
        const uint8_t expected =
            (y == LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW &&
             x >= LF_MUHTARI_ORACLE_FIRST_CHANGED_PIXEL) ||
                    y > LF_MUHTARI_ORACLE_FIRST_BACKGROUND_ROW
                ? UINT8_C(0x11)
                : UINT8_C(0x00);
        (void)fprintf(stderr,
                      "host_tracer: first image mismatch offset=%lu actual=%02x "
                      "expected=%02x\n",
                      (unsigned long)mismatch,
                      mismatch < firstFrame.rawIndices.length
                          ? pixels[mismatch]
                          : UINT8_C(0x00),
                      expected);
      }
      (void)fprintf(stderr,
                    "host_tracer: frames=%lu calls=%lu/%lu active=%lu "
                    "destroy=%lu samples=%lu,%lu capacity=%lu,%lu "
                    "startup=%d steady=%d pcm=%d,%d immutable=%d\n",
                    (unsigned long)frameCount, (unsigned long)startedCalls,
                    (unsigned long)finishedCalls, (unsigned long)activeCalls,
                    (unsigned long)destroyEvents, (unsigned long)firstSamples,
                    (unsigned long)steadySamples, (unsigned long)firstCapacity,
                    (unsigned long)steadyCapacity, firstImageValid,
                    steadyImageValid, firstPcmValid, steadyPcmValid,
                    snapshotStayedImmutable);
      return EXIT_FAILURE;
    }

    (void)printf("host_tracer: profile=muhtari-ntsc-v1 startup=partial "
                 "steady=pass pcm=pass immutable=pass capacity=801 "
                 "serialized=pass overlap=pass ownership=pass destroy=once result=pass\n");
    return EXIT_SUCCESS;
  }
}
