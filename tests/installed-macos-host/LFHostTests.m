/* SPDX-License-Identifier: MIT */
#import "LFHost.h"
#import "LFHostSessionTesting.h"
#import "LFHostBatterySave.h"
#import "LFAudioOutput.h"
#import "LFDisplayAdapter.h"
#if defined(LF_HOST_EXPERIMENTAL_NES)
#include <CommonCrypto/CommonDigest.h>
#include <libfuturo/libfuturo.h>
#endif
#if defined(LF_AUDIO_OUTPUT_TESTING)
#import "LFAudioOutputTesting.h"
#endif
#if defined(LF_HOST_BATTERY_SAVE_TESTING)
@interface LFHostBatterySaveStore (Testing)
+ (void)failNextWriteBeforeRenameForTesting;
@end
#endif

#include "LFHostAudioMetadata.h"
#include "muhtari_oracle.h"
#include "muhtari_pal_oracle.h"
#if defined(LF_HOST_DUAL_PROFILE)
#include "gabbaboy_fixture.h"
#include "gabbaboy_oracle.h"
#endif
#if defined(LF_HOST_CORE_WAVE)
#include <CommonCrypto/CommonDigest.h>
#include "cogmaster_sms_fixture.h"
#include "cogmaster_sms_oracle.h"
#include "cogmaster_gg_fixture.h"
#include "cogmaster_gg_oracle.h"
#include "genewhip_fixture.h"
#include "genewhip_sram_fixture.h"
#include "genewhip_oracle.h"
#endif

#include <inttypes.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <signal.h>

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
  if (!lf_host_profile_audio_is_supported(&validProfile, 1U) ||
      !lf_host_result_audio_is_supported(&validResult, 1U)) {
    return fail("audio metadata rejected the supported tuple");
  }
  if (lf_host_profile_audio_is_supported(NULL, 1U) ||
      lf_host_result_audio_is_supported(NULL, 1U)) {
    return fail("audio metadata accepted null input");
  }

  const size_t caseCount = sizeof(unsupported_audio_metadata) /
                           sizeof(unsupported_audio_metadata[0]);
  for (size_t index = 0U; index < caseCount; ++index) {
    const audio_metadata_case testCase = unsupported_audio_metadata[index];
    lf_profile profile = supported_profile_audio();
    set_profile_audio_field(&profile, testCase.field, testCase.value);
    if (lf_host_profile_audio_is_supported(&profile, 1U)) {
      return fail_audio_metadata_case("profile", testCase.name,
                                      testCase.value);
    }

    lf_run_result result = supported_result_audio();
    set_result_audio_field(&result, testCase.field, testCase.value);
    if (lf_host_result_audio_is_supported(&result, 1U)) {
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
  if (lf_host_profile_audio_is_supported(&alternateProfile, 1U) ||
      lf_host_result_audio_is_supported(&alternateResult, 1U)) {
    return fail("audio metadata accepted the equivalent 96000/2 tuple");
  }

  lf_run_result zeroSampleResult = supported_result_audio();
  zeroSampleResult.audio_channels = 2U;
  if (zeroSampleResult.audio_produced_samples != 0U ||
      lf_host_result_audio_is_supported(&zeroSampleResult, 1U)) {
    return fail("audio metadata accepted an invalid zero-sample result");
  }

  if (!lf_host_profile_audio_is_supported(&validProfile, 1U) ||
      lf_host_result_audio_is_supported(&zeroSampleResult, 1U)) {
    return fail("audio metadata did not reject a result under a valid profile");
  }

  lf_profile sharedUnsupportedProfile = supported_profile_audio();
  lf_run_result sharedUnsupportedResult = supported_result_audio();
  sharedUnsupportedProfile.audio_rate_numerator = 96000U;
  sharedUnsupportedProfile.audio_rate_denominator = 2U;
  sharedUnsupportedResult.audio_rate_numerator = 96000U;
  sharedUnsupportedResult.audio_rate_denominator = 2U;
  if (lf_host_profile_audio_is_supported(&sharedUnsupportedProfile, 1U) ||
      lf_host_result_audio_is_supported(&sharedUnsupportedResult, 1U)) {
    return fail("audio metadata accepted a shared unsupported profile/result tuple");
  }
  lf_profile dmgProfile = supported_profile_audio();
  dmgProfile.audio_channels = 2U;
  lf_run_result dmgResult = supported_result_audio();
  dmgResult.audio_channels = 2U;
  if (!lf_host_profile_audio_is_supported(&dmgProfile, 2U) ||
      !lf_host_result_audio_is_supported(&dmgResult, 2U) ||
      lf_host_profile_audio_is_supported(&dmgProfile, 1U) ||
      lf_host_result_audio_is_supported(&dmgResult, 1U)) {
    return fail("audio metadata did not enforce the selected channel count");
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

@interface LFMetadataTrace : NSObject {
@private
  NSMutableArray<NSString *> *_events;
  BOOL _openSucceeded;
  NSString *_openErrorDomain;
  NSInteger _openErrorCode;
}
- (void)record:(NSString *)event;
- (NSUInteger)count:(NSString *)event;
- (NSUInteger)countWithPrefix:(NSString *)prefix;
- (NSUInteger)indexOf:(NSString *)event;
- (NSArray<NSString *> *)events;
- (void)recordOpenCompletionSuccess:(BOOL)success error:(NSError *)error;
- (BOOL)openSucceeded;
- (NSString *)openErrorDomain;
- (NSInteger)openErrorCode;
- (NSString *)diagnostic;
@end

@implementation LFMetadataTrace
- (instancetype)init {
  self = [super init];
  if (self != nil) {
    _events = [NSMutableArray array];
    _openErrorDomain = @"";
  }
  return self;
}

- (void)record:(NSString *)event {
  @synchronized(self) {
    [_events addObject:event];
  }
}

- (NSUInteger)count:(NSString *)event {
  @synchronized(self) {
    NSUInteger result = 0U;
    for (NSString *candidate in _events) {
      if ([candidate isEqualToString:event]) {
        ++result;
      }
    }
    return result;
  }
}

- (NSUInteger)countWithPrefix:(NSString *)prefix {
  @synchronized(self) {
    NSUInteger result = 0U;
    for (NSString *candidate in _events) {
      if ([candidate hasPrefix:prefix]) {
        ++result;
      }
    }
    return result;
  }
}

- (NSUInteger)indexOf:(NSString *)event {
  @synchronized(self) {
    return [_events indexOfObject:event];
  }
}

- (NSArray<NSString *> *)events {
  @synchronized(self) {
    return [_events copy];
  }
}

- (void)recordOpenCompletionSuccess:(BOOL)success error:(NSError *)error {
  @synchronized(self) {
    _openSucceeded = success;
    _openErrorDomain = error.domain != nil ? [error.domain copy] : @"";
    _openErrorCode = error != nil ? error.code : 0;
    [_events addObject:success ? @"completion.open.success"
                               : @"completion.open.failure"];
  }
}

- (BOOL)openSucceeded {
  @synchronized(self) {
    return _openSucceeded;
  }
}

- (NSString *)openErrorDomain {
  @synchronized(self) {
    return _openErrorDomain;
  }
}

- (NSInteger)openErrorCode {
  @synchronized(self) {
    return _openErrorCode;
  }
}

- (NSString *)diagnostic {
  NSArray<NSString *> *snapshot = [self events];
  return [NSString stringWithFormat:
      @"open=%d error=%@/%ld reads=%lu allocations=%lu advances=%lu "
       "schedules=%lu disarms=%lu stops=%lu created=%lu destroyed=%lu "
       "released=%lu profile-mutations=%lu result-mutations=%lu events=[%@]",
      self.openSucceeded,
      self.openErrorDomain, (long)self.openErrorCode,
      (unsigned long)[self count:@"reader.read"],
      (unsigned long)[self count:@"allocator.allocate"],
      (unsigned long)[self count:@"host.advance.started"],
      (unsigned long)[self count:@"audio.schedule"],
      (unsigned long)[self count:@"audio.disarm"],
      (unsigned long)[self count:@"audio.stop"],
      (unsigned long)[self count:@"host.instance.created"],
      (unsigned long)[self count:@"host.instance.destroyed"],
      (unsigned long)[self count:@"host.buffers.released"],
      (unsigned long)[self count:@"mutation.profile.called"],
      (unsigned long)[self count:@"mutation.result.called"],
      [snapshot componentsJoinedByString:@","]];
}
@end

@interface LFCountingContentReader : LFContentReader
@property(nonatomic, strong, nullable) NSError *forcedError;
- (instancetype)initWithTrace:(LFMetadataTrace *)trace;
@end

@implementation LFCountingContentReader {
  LFMetadataTrace *_trace;
}
- (instancetype)initWithTrace:(LFMetadataTrace *)trace {
  self = [super init];
  if (self != nil) {
    _trace = trace;
  }
  return self;
}

- (nullable NSData *)readAtPath:(NSString *)path
                   maximumBytes:(size_t)maximumBytes
                          error:(NSError * _Nullable * _Nullable)error {
  [_trace record:@"reader.read"];
  if (self.forcedError != nil) {
    if (error != NULL) {
      *error = self.forcedError;
    }
    return nil;
  }
  return [super readAtPath:path maximumBytes:maximumBytes error:error];
}
@end

@interface LFCountingAudioOutput : LFAudioOutput
- (instancetype)initWithTrace:(LFMetadataTrace *)trace;
- (instancetype)initWithTrace:(LFMetadataTrace *)trace
                channelCount:(uint32_t)channelCount
          maximumSampleCount:(NSUInteger)maximumSampleCount;
@end

@implementation LFCountingAudioOutput {
  LFMetadataTrace *_trace;
  uint32_t _channelCount;
  NSUInteger _maximumSampleCount;
}
- (NSUInteger)maximumSampleCount {
  return _maximumSampleCount;
}

- (uint32_t)channelCount {
  return _channelCount;
}

- (instancetype)initWithTrace:(LFMetadataTrace *)trace {
#if defined(LF_HOST_PROFILE_PAL)
  const NSUInteger maximumSampleCount = 962U;
#else
  const NSUInteger maximumSampleCount = 801U;
#endif
  return [self initWithTrace:trace
               channelCount:1U
         maximumSampleCount:maximumSampleCount];
}

- (instancetype)initWithTrace:(LFMetadataTrace *)trace
                 channelCount:(uint32_t)channelCount
           maximumSampleCount:(NSUInteger)maximumSampleCount {
  self = [super init];
  if (self != nil) {
    _trace = trace;
    _channelCount = channelCount;
    _maximumSampleCount = maximumSampleCount;
  }
  return self;
}

- (BOOL)scheduleSamples:(const int16_t *)samples count:(size_t)sampleCount {
  [_trace record:@"audio.schedule"];
  if (samples != NULL && sampleCount > 0U) {
    [_trace record:@"audio.schedule.positive"];
    [_trace record:[NSString stringWithFormat:@"audio.schedule.count.%lu",
                                              (unsigned long)sampleCount]];
  }
  return sampleCount == 0U || samples != NULL;
}

- (BOOL)scheduleNESFrameSamples:(const int16_t *)samples count:(size_t)sampleCount {
  return [self scheduleSamples:samples count:sampleCount];
}

- (void)disarm {
  [_trace record:@"audio.disarm"];
}

- (BOOL)stop {
  [_trace record:@"audio.stop"];
  return YES;
}
@end

typedef NS_ENUM(NSUInteger, LFMetadataScenario) {
  LFMetadataScenarioUnsupportedProfile,
  LFMetadataScenarioPositiveSampleResult,
  LFMetadataScenarioZeroSampleResult,
  LFMetadataScenarioUnmutatedControl,
  LFMetadataScenarioRejectedStopReason,
  LFMetadataScenarioHaltedStopReason,
  LFMetadataScenarioUnknownStopReason,
  LFMetadataScenarioMismatchedSampledButtons,
  LFMetadataScenarioSteadyResult,
};

static const char *metadata_scenario_name(LFMetadataScenario scenario) {
  switch (scenario) {
  case LFMetadataScenarioUnsupportedProfile:
    return "unsupported-profile";
  case LFMetadataScenarioPositiveSampleResult:
    return "positive-sample-result";
  case LFMetadataScenarioZeroSampleResult:
    return "zero-sample-result";
  case LFMetadataScenarioUnmutatedControl:
    return "unmutated-control";
  case LFMetadataScenarioRejectedStopReason:
    return "rejected-stop-reason";
  case LFMetadataScenarioHaltedStopReason:
    return "a78-halted-stop-reason";
  case LFMetadataScenarioUnknownStopReason:
    return "unknown-stop-reason";
  case LFMetadataScenarioMismatchedSampledButtons:
    return "mismatched-sampled-buttons";
  case LFMetadataScenarioSteadyResult:
    return "steady-result";
  }
  return "unknown";
}

static BOOL profile_matches_full_supported_baseline(const lf_profile *profile) {
  return profile != NULL && lf_host_profile_audio_is_supported(profile, 1U) &&
         profile->profile_id != NULL &&
         strcmp(profile->profile_id, "muhtari-ntsc-v1") == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "muhtari") == 0 &&
         profile->input_mask == UINT32_C(0x3F3F3) &&
         profile->max_work_units == 1U &&
         profile->video_format == LF_VIDEO_INDEX8 &&
         profile->video_width == 320U && profile->video_height == 242U &&
         profile->max_audio_samples_per_call == 801U &&
         profile->max_content_bytes == 1048704U &&
         profile->frame_rate_numerator == 39375000U &&
         profile->frame_rate_denominator == 656711U;
}

static BOOL result_matches_supported_sample_count(
    const lf_run_result *result, uint32_t expectedSampleCount) {
  const size_t expectedVideoExtent = (size_t)320U * (size_t)242U;
  return result != NULL && lf_host_result_audio_is_supported(result, 1U) &&
         result->requested_units == 1U && result->actual_units == 1U &&
         result->overshoot_units == 0U && result->video_valid == 1U &&
         result->audio_valid == 1U &&
         result->video_format == LF_VIDEO_INDEX8 &&
         result->video_width == 320U && result->video_height == 242U &&
         result->video_stride_bytes == 320U &&
         result->video_extent_bytes == expectedVideoExtent &&
         result->audio_produced_samples <= 801U &&
         result->audio_produced_samples == expectedSampleCount &&
         result->audio_produced_samples > 0U &&
         result->core_ticks_valid == 0U &&
         result->cumulative_core_ticks == 0U;
}

static BOOL result_matches_full_supported_baseline(const lf_run_result *result) {
  return result_matches_supported_sample_count(
      result, LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES);
}

static NSString *host_event_name(LFHostSessionEvent event) {
  switch (event) {
  case LFHostSessionEventAdvanceStarted:
    return @"host.advance.started";
  case LFHostSessionEventAdvanceFinished:
    return @"host.advance.finished";
  case LFHostSessionEventInstanceDestroyed:
    return @"host.instance.destroyed";
  case LFHostSessionEventContentReleased:
    return @"host.content.released";
  case LFHostSessionEventInstanceCreated:
    return @"host.instance.created";
  case LFHostSessionEventLoadStarted:
    return @"host.load.started";
  case LFHostSessionEventLoadFinished:
    return @"host.load.finished";
  case LFHostSessionEventOutputBuffersAllocated:
    return @"host.buffers.allocated";
  case LFHostSessionEventLoadAccepted:
    return @"host.load.accepted";
  case LFHostSessionEventInputSampled:
    return @"host.input.sampled";
  case LFHostSessionEventCoreAdvanceStarted:
    return @"host.core.advance.started";
  case LFHostSessionEventOutputBuffersReleased:
    return @"host.buffers.released";
  case LFHostSessionEventFrameInvalidationScheduled:
    return @"host.frame.invalidation";
  case LFHostSessionEventBatteryImportFinished:
    return @"host.battery.import.finished";
  case LFHostSessionEventBatteryExportFinished:
    return @"host.battery.export.finished";
  }
  return @"host.event.unknown";
}

static int metadata_case_failure(LFMetadataScenario scenario,
                                 LFMetadataTrace *trace,
                                 const char *reason) {
  NSString *diagnostic = [trace diagnostic];
  (void)fprintf(stderr, "host_tracer: metadata case=%s reason=%s %s\n",
                metadata_scenario_name(scenario), reason,
                diagnostic.UTF8String);
  return 1;
}

static BOOL wait_for_metadata_test_semaphore(dispatch_semaphore_t semaphore) {
  const dispatch_time_t deadline =
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC));
  return dispatch_semaphore_wait(semaphore, deadline) == 0;
}

static BOOL stop_metadata_test_session(LFHostSession *session,
                                       dispatch_queue_t callbackQueue) {
  if (session == nil) {
    return YES;
  }
  dispatch_semaphore_t stopped = dispatch_semaphore_create(0);
  [session stopWithCompletion:^{
    dispatch_semaphore_signal(stopped);
  }];
  const BOOL completed = wait_for_metadata_test_semaphore(stopped);
  if (completed) {
    dispatch_sync(callbackQueue, ^{});
  }
  return completed;
}

static int run_metadata_session_case(NSString *fixturePath,
                                     dispatch_queue_t callbackQueue,
                                     dispatch_time_t deadline,
                                     LFMetadataScenario scenario) {
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  LFCountingContentReader *reader =
      [[LFCountingContentReader alloc] initWithTrace:trace];
  LFCountingAudioOutput *audio =
      [[LFCountingAudioOutput alloc] initWithTrace:trace];
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block LFHostSession *session = nil;

  LFHostSessionProfileMutation profileMutation = nil;
  if (scenario == LFMetadataScenarioUnsupportedProfile) {
    profileMutation = ^(lf_profile *profile) {
      [trace record:@"mutation.profile.called"];
      const BOOL originalProfileIsRealAndSupported =
          profile_matches_full_supported_baseline(profile);
      [trace record:originalProfileIsRealAndSupported
                        ? @"mutation.profile.original-supported"
                        : @"mutation.profile.original-unexpected"];
      if (originalProfileIsRealAndSupported) {
        profile->audio_channels = 2U;
        [trace record:@"mutation.profile.applied"];
      }
    };
  }

  LFHostSessionResultMutation resultMutation = nil;
  if (scenario == LFMetadataScenarioPositiveSampleResult ||
      scenario == LFMetadataScenarioZeroSampleResult ||
      scenario == LFMetadataScenarioRejectedStopReason ||
      scenario == LFMetadataScenarioHaltedStopReason ||
      scenario == LFMetadataScenarioUnknownStopReason ||
      scenario == LFMetadataScenarioMismatchedSampledButtons) {
    const BOOL zeroSamples =
        scenario == LFMetadataScenarioZeroSampleResult;
    resultMutation = ^(lf_run_result *result) {
      [trace record:@"mutation.result.called"];
      const BOOL originalResultIsRealAndSupported =
          result_matches_full_supported_baseline(result);
      const BOOL originalStopReasonIsValid =
      result->stop_reason == LF_STOP_BUDGET_REACHED &&
          result->sampled_buttons == 0U;
      [trace record:originalResultIsRealAndSupported &&
                            originalStopReasonIsValid
                        ? @"mutation.result.original-supported-positive"
                        : @"mutation.result.original-unexpected"];
      if (!originalResultIsRealAndSupported || !originalStopReasonIsValid) {
        return;
      }
      if (zeroSamples) {
        result->audio_produced_samples = 0U;
      }
      if (scenario == LFMetadataScenarioRejectedStopReason) {
        result->stop_reason = LF_STOP_REJECTED;
      } else if (scenario == LFMetadataScenarioHaltedStopReason) {
        result->stop_reason = LF_STOP_CORE_HALTED;
      } else if (scenario == LFMetadataScenarioUnknownStopReason) {
        result->stop_reason = (lf_stop_reason)99U;
      } else if (scenario == LFMetadataScenarioMismatchedSampledButtons) {
        result->sampled_buttons = UINT32_C(1);
      } else {
        result->audio_encoding = (lf_audio_encoding)2U;
      }
      NSString *appliedEvent = @"mutation.result.applied-positive";
      switch (scenario) {
      case LFMetadataScenarioZeroSampleResult:
        appliedEvent = @"mutation.result.applied-zero";
        break;
      case LFMetadataScenarioRejectedStopReason:
        appliedEvent = @"mutation.result.applied-rejected-stop";
        break;
      case LFMetadataScenarioHaltedStopReason:
        appliedEvent = @"mutation.result.applied-halted-stop";
        break;
      case LFMetadataScenarioUnknownStopReason:
        appliedEvent = @"mutation.result.applied-unknown-stop";
        break;
      case LFMetadataScenarioMismatchedSampledButtons:
        appliedEvent = @"mutation.result.applied-sampled-buttons";
        break;
      default:
        break;
      }
      [trace record:appliedEvent];
    };
  }

  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacitySamples,
                                     uint32_t inputButtons) {
    (void)inputButtons;
    [trace record:host_event_name(event)];
    if (event == LFHostSessionEventAdvanceFinished) {
      NSString *detail = nil;
      if (frame == nil && audioSamples == nil) {
        detail = @"observer.advance.finished.nil-frame.nil-audio";
      } else if (frame == nil) {
        detail = @"observer.advance.finished.nil-frame.with-audio";
      } else if (audioSamples == nil) {
        detail = @"observer.advance.finished.with-frame.nil-audio";
      } else {
        detail = @"observer.advance.finished.with-frame.with-audio";
      }
      [trace record:detail];
      [trace record:[NSString stringWithFormat:
                               @"observer.advance.capacity.%lu",
                               (unsigned long)audioCapacitySamples]];
    }
  };
  LFHostOutputAllocator allocator = ^void *(size_t count, size_t size) {
    [trace record:@"allocator.allocate"];
    return calloc(count, size);
  };
  session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        (void)frame;
        [trace record:@"frame.callback"];
      }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer
      outputAllocator:allocator
          audioOutput:audio];
  if (session == nil ||
      ![session configureTestingBeforeOpenWithProfileMutation:profileMutation
                                               resultMutation:resultMutation
                                                 contentReader:reader]) {
    return metadata_case_failure(scenario, trace,
                                 "session-configuration-rejected");
  }

  [session openContentAtPath:fixturePath
                  completion:^(BOOL success, NSError *error) {
                    [trace recordOpenCompletionSuccess:success error:error];
                    if (!success) {
                      [trace record:[NSString stringWithFormat:
                                                 @"cleanup.before-explicit-stop.stop.%lu",
                                                 (unsigned long)[trace count:@"audio.stop"]]];
                      [trace record:[NSString stringWithFormat:
                                                 @"cleanup.before-explicit-stop.destroy.%lu",
                                                 (unsigned long)[trace count:@"host.instance.destroyed"]]];
                      [trace record:[NSString stringWithFormat:
                                                 @"cleanup.before-explicit-stop.release.%lu",
                                                 (unsigned long)[trace count:@"host.buffers.released"]]];
                      [trace record:[NSString stringWithFormat:
                                                 @"cleanup.before-explicit-stop.schedule.%lu",
                                                 (unsigned long)[trace count:@"audio.schedule"]]];
                    }
                    const BOOL reconfigurationAccepted =
                        [session configureTestingBeforeOpenWithProfileMutation:profileMutation
                                                                 resultMutation:resultMutation
                                                                   contentReader:reader];
                    [trace record:reconfigurationAccepted
                                      ? @"testing.reconfigure.accepted"
                                      : @"testing.reconfigure.rejected"];
                    [session stopWithCompletion:^{
                      [trace record:@"completion.explicit-stop"];
                      dispatch_semaphore_signal(completed);
                    }];
                  }];
  if (dispatch_semaphore_wait(completed, deadline) != 0) {
    [session stopWithCompletion:nil];
    return metadata_case_failure(scenario, trace,
                                 "shared-bounded-deadline-expired");
  }
  dispatch_sync(callbackQueue, ^{});

  const BOOL isProfileCase =
      scenario == LFMetadataScenarioUnsupportedProfile;
  const BOOL isResultCase =
      scenario == LFMetadataScenarioPositiveSampleResult ||
      scenario == LFMetadataScenarioZeroSampleResult ||
      scenario == LFMetadataScenarioRejectedStopReason ||
      scenario == LFMetadataScenarioHaltedStopReason ||
      scenario == LFMetadataScenarioUnknownStopReason ||
      scenario == LFMetadataScenarioMismatchedSampledButtons;
  const BOOL isControl = scenario == LFMetadataScenarioUnmutatedControl;
  const BOOL expectedSuccess = isControl;
  const NSInteger expectedError =
      isProfileCase ? LFHostSessionErrorProfile : LFHostSessionErrorAdvance;

  if ([trace count:@"completion.open.success"] +
              [trace count:@"completion.open.failure"] !=
          1U ||
      [trace openSucceeded] != expectedSuccess ||
      (expectedSuccess && ([trace openErrorDomain].length != 0U ||
                           [trace openErrorCode] != 0)) ||
      (!expectedSuccess &&
       (![[trace openErrorDomain] isEqualToString:LFHostSessionErrorDomain] ||
        [trace openErrorCode] != expectedError))) {
    return metadata_case_failure(scenario, trace,
                                 "open-result-or-error-mismatch");
  }
  if ([trace count:@"testing.reconfigure.rejected"] != 1U ||
      [trace count:@"testing.reconfigure.accepted"] != 0U) {
    return metadata_case_failure(scenario, trace,
                                 "testing-configuration-was-not-sealed");
  }

  if ([trace count:@"mutation.profile.called"] !=
          (isProfileCase ? 1U : 0U) ||
      [trace count:@"mutation.result.called"] !=
          (isResultCase ? 1U : 0U) ||
      [trace count:@"mutation.profile.original-supported"] !=
          (isProfileCase ? 1U : 0U) ||
      [trace count:@"mutation.result.original-supported-positive"] !=
          (isResultCase ? 1U : 0U) ||
      [trace count:@"mutation.profile.original-unexpected"] != 0U ||
      [trace count:@"mutation.result.original-unexpected"] != 0U ||
      [trace count:@"mutation.profile.applied"] !=
          (isProfileCase ? 1U : 0U) ||
      [trace count:@"mutation.result.applied-positive"] !=
          (scenario == LFMetadataScenarioPositiveSampleResult ? 1U : 0U) ||
      [trace count:@"mutation.result.applied-zero"] !=
          (scenario == LFMetadataScenarioZeroSampleResult ? 1U : 0U) ||
      [trace count:@"mutation.result.applied-rejected-stop"] !=
          (scenario == LFMetadataScenarioRejectedStopReason ? 1U : 0U) ||
      [trace count:@"mutation.result.applied-halted-stop"] !=
          (scenario == LFMetadataScenarioHaltedStopReason ? 1U : 0U) ||
      [trace count:@"mutation.result.applied-unknown-stop"] !=
          (scenario == LFMetadataScenarioUnknownStopReason ? 1U : 0U) ||
      [trace count:@"mutation.result.applied-sampled-buttons"] !=
          (scenario == LFMetadataScenarioMismatchedSampledButtons ? 1U : 0U)) {
    return metadata_case_failure(scenario, trace,
                                 "real-metadata-mutation-count-or-origin");
  }

  const NSUInteger readerCalls = [trace count:@"reader.read"];
  const NSUInteger allocationCalls = [trace count:@"allocator.allocate"];
  if (readerCalls != (isProfileCase ? 0U : 1U) ||
      allocationCalls != (isProfileCase ? 0U : 2U) ||
      [trace count:@"audio.schedule"] != (isControl ? 1U : 0U) ||
      [trace count:@"audio.schedule.positive"] != (isControl ? 1U : 0U)) {
    return metadata_case_failure(scenario, trace,
                                 "reader-allocation-or-pcm-use-mismatch");
  }

  if (isProfileCase) {
    NSString *const forbiddenEvents[] = {
        @"host.instance.created", @"host.load.started", @"host.load.finished",
        @"host.load.accepted", @"host.advance.started",
        @"host.core.advance.started", @"host.input.sampled",
        @"host.advance.finished", @"host.buffers.allocated",
        @"host.frame.invalidation", @"frame.callback",
        @"audio.schedule", @"host.instance.destroyed"};
    for (size_t index = 0U;
         index < sizeof(forbiddenEvents) / sizeof(forbiddenEvents[0]);
         ++index) {
      if ([trace count:forbiddenEvents[index]] != 0U) {
        return metadata_case_failure(scenario, trace,
                                     "profile-refusal-crossed-work-boundary");
      }
    }
  } else {
    const NSUInteger expectedFrameAndAudioCount = isControl ? 1U : 0U;
    if ([trace count:@"host.instance.created"] != 1U ||
        [trace count:@"host.load.accepted"] != 1U ||
        [trace count:@"host.buffers.allocated"] != 1U ||
        [trace count:@"host.advance.started"] != 1U ||
        [trace count:@"host.core.advance.started"] != 1U ||
        [trace count:@"host.advance.finished"] != 1U ||
        [trace count:@"observer.advance.finished.nil-frame.nil-audio"] !=
            (isResultCase ? 1U : 0U) ||
        [trace count:@"observer.advance.finished.with-frame.with-audio"] !=
            expectedFrameAndAudioCount ||
        [trace count:@"host.frame.invalidation"] !=
            expectedFrameAndAudioCount ||
        [trace count:@"frame.callback"] != expectedFrameAndAudioCount ||
        [trace count:@"host.instance.destroyed"] != 1U ||
        [trace count:@"host.buffers.released"] != 1U) {
      return metadata_case_failure(scenario, trace,
                                   "result-publication-or-lifecycle-mismatch");
    }
    if (isResultCase &&
        [trace count:@"observer.advance.finished.nil-frame.nil-audio"] != 1U) {
      return metadata_case_failure(scenario, trace,
                                   "invalid-result-observer-was-not-empty");
    }
  }

  if ([trace count:@"audio.stop"] != 1U ||
      [trace count:@"host.buffers.released"] != 1U ||
      [trace count:@"completion.explicit-stop"] != 1U) {
    return metadata_case_failure(scenario, trace,
                                 "cleanup-count-or-stop-completion-mismatch");
  }
  const NSUInteger disarmIndex = [trace indexOf:@"audio.disarm"];
  const NSUInteger stopIndex = [trace indexOf:@"audio.stop"];
  const NSUInteger destroyIndex = [trace indexOf:@"host.instance.destroyed"];
  const NSUInteger releaseIndex = [trace indexOf:@"host.buffers.released"];
  const NSUInteger openCompletionIndex =
      [trace indexOf:expectedSuccess ? @"completion.open.success"
                                    : @"completion.open.failure"];
  if (disarmIndex == NSNotFound || stopIndex == NSNotFound ||
      releaseIndex == NSNotFound || openCompletionIndex == NSNotFound ||
      disarmIndex >= stopIndex || stopIndex >= releaseIndex ||
      (!expectedSuccess && releaseIndex >= openCompletionIndex) ||
      (expectedSuccess && openCompletionIndex >= disarmIndex) ||
      (isProfileCase && destroyIndex != NSNotFound) ||
      ((isResultCase || isControl) &&
       (destroyIndex == NSNotFound || stopIndex >= destroyIndex ||
        destroyIndex >= releaseIndex))) {
    return metadata_case_failure(scenario, trace,
                                 "ordered-cleanup-or-completion-mismatch");
  }

  if (isResultCase &&
      ([trace count:@"cleanup.before-explicit-stop.stop.1"] != 1U ||
       [trace count:@"cleanup.before-explicit-stop.destroy.1"] != 1U ||
       [trace count:@"cleanup.before-explicit-stop.release.1"] != 1U ||
       [trace count:@"cleanup.before-explicit-stop.schedule.0"] != 1U ||
       [trace count:@"audio.stop"] != 1U ||
       [trace count:@"host.instance.destroyed"] != 1U ||
       [trace count:@"host.buffers.released"] != 1U ||
       [trace count:@"audio.schedule"] != 0U)) {
    return metadata_case_failure(scenario, trace,
                                 "explicit-stop-repeated-terminal-work");
  }

  (void)printf("host_tracer: metadata_session case=%s error=%ld reader=%lu "
               "allocations=%lu schedule=%lu destroy=%lu release=%lu result=pass\n",
               metadata_scenario_name(scenario), (long)[trace openErrorCode],
               (unsigned long)readerCalls, (unsigned long)allocationCalls,
               (unsigned long)[trace count:@"audio.schedule"],
               (unsigned long)[trace count:@"host.instance.destroyed"],
               (unsigned long)[trace count:@"host.buffers.released"]);
  return 0;
}

static int verify_invalid_path_releases_testing_capture(
    dispatch_queue_t callbackQueue, dispatch_time_t deadline) {
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __weak LFHostSession *weakSession = nil;
  @autoreleasepool {
    LFHostSession *session = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) {
          (void)frame;
        }
          callbackQueue:callbackQueue
                  clock:nil
               observer:nil];
    if (session == nil) {
      return fail("metadata invalid-path session construction");
    }
    weakSession = session;
    LFHostSessionProfileMutation retainedMutation = ^(lf_profile *profile) {
      (void)profile;
      if (session != nil) {
        [trace record:@"invalid-path.retained-mutation-invoked"];
      }
    };
    const BOOL configured =
        [session configureTestingBeforeOpenWithProfileMutation:retainedMutation
                                                 resultMutation:nil
                                                   contentReader:nil];
    retainedMutation = nil;
    if (!configured) {
      return fail("metadata invalid-path testing configuration");
    }

    [session openContentAtPath:@""
                    completion:^(BOOL success, NSError *error) {
                      [trace recordOpenCompletionSuccess:success error:error];
                      dispatch_semaphore_signal(completed);
                    }];
    session = nil;
    if (dispatch_semaphore_wait(completed, deadline) != 0) {
      return fail("metadata invalid-path completion deadline");
    }
    dispatch_sync(callbackQueue, ^{});
  }

  LFHostSession *leakedSession = weakSession;
  if (leakedSession != nil) {
    dispatch_semaphore_t stopped = dispatch_semaphore_create(0);
    [leakedSession stopWithCompletion:^{
      dispatch_semaphore_signal(stopped);
    }];
    leakedSession = nil;
    (void)dispatch_semaphore_wait(stopped, deadline);
    dispatch_sync(callbackQueue, ^{});
    (void)fprintf(stderr,
                  "host_tracer: metadata case=invalid-path-lifetime "
                  "reason=session-retained-after-rejection %s\n",
                  [trace diagnostic].UTF8String);
    return 1;
  }
  if ([trace count:@"completion.open.failure"] != 1U ||
      [trace count:@"completion.open.success"] != 0U ||
      [trace openErrorCode] != LFHostSessionErrorInvalidRequest ||
      ![[trace openErrorDomain] isEqualToString:LFHostSessionErrorDomain] ||
      [trace count:@"invalid-path.retained-mutation-invoked"] != 0U) {
    return metadata_case_failure(LFMetadataScenarioUnsupportedProfile, trace,
                                 "invalid-path-rejection-result-mismatch");
  }
  (void)printf("host_tracer: metadata_session case=invalid-path-lifetime "
               "configured=1 deallocated=1 result=pass\n");
  return 0;
}

static int verify_steady_result_rejection(NSString *fixturePath,
                                         dispatch_queue_t callbackQueue) {
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  NSObject *clockLock = [[NSObject alloc] init];
  __block uint64_t fakeNow = UINT64_C(3000000000);
  __block BOOL profileWasSupported = NO;
  __block LFHostFrame *startupFrame = nil;
  __block NSData *startupFrameBytes = nil;
  LFCountingContentReader *reader =
      [[LFCountingContentReader alloc] initWithTrace:trace];
  LFCountingAudioOutput *audio =
      [[LFCountingAudioOutput alloc] initWithTrace:trace];
  dispatch_semaphore_t opened = dispatch_semaphore_create(0);
  dispatch_semaphore_t started = dispatch_semaphore_create(0);
  dispatch_semaphore_t timerDelivered = dispatch_semaphore_create(0);
  dispatch_semaphore_t timingRead = dispatch_semaphore_create(0);
  dispatch_semaphore_t postStopTimerDelivered = dispatch_semaphore_create(0);
  dispatch_semaphore_t explicitlyStopped = dispatch_semaphore_create(0);
  __block BOOL openSucceeded = NO;
  __block BOOL steadyStarted = NO;
  __block BOOL timerStateActive = YES;
  __block uint64_t nextIndex = 0U;
  __block uint64_t deadline = 0U;
  __block NSUInteger stopCompletions = 0U;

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
    (void)inputButtons;
    [trace record:host_event_name(event)];
    if (event != LFHostSessionEventAdvanceFinished) {
      return;
    }
    NSString *detail = nil;
    if (frame == nil && audioSamples == nil) {
      detail = @"observer.advance.finished.nil-frame.nil-audio";
    } else if (frame == nil) {
      detail = @"observer.advance.finished.nil-frame.with-audio";
    } else if (audioSamples == nil) {
      detail = @"observer.advance.finished.with-frame.nil-audio";
    } else {
      detail = @"observer.advance.finished.with-frame.with-audio";
      [trace record:[NSString stringWithFormat:
                               @"observer.advance.sample-bytes.%lu",
                               (unsigned long)audioSamples.length]];
      [trace record:[NSString stringWithFormat:
                               @"observer.advance.frame-samples.%lu",
                               (unsigned long)frame.audioProducedSamples]];
    }
    [trace record:detail];
    [trace record:[NSString stringWithFormat:
                             @"observer.advance.capacity.%lu",
                             (unsigned long)audioCapacitySamples]];
  };
  LFHostOutputAllocator allocator = ^void *(size_t count, size_t size) {
    [trace record:@"allocator.allocate"];
    return calloc(count, size);
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        [trace record:@"frame.callback"];
        if (frame.sequence == 1U) {
          startupFrame = frame;
          startupFrameBytes = [frame.rawIndices copy];
        }
      }
        callbackQueue:callbackQueue
                clock:clock
             observer:observer
      outputAllocator:allocator
          audioOutput:audio];

#define STEADY_RESULT_FAIL(reason)                                             \
  do {                                                                         \
    if (!stop_metadata_test_session(session, callbackQueue)) {                \
      [trace record:@"failure.cleanup-timeout"];                              \
    }                                                                          \
    return metadata_case_failure(LFMetadataScenarioSteadyResult, trace,         \
                                 (reason));                                    \
  } while (0)

  if (session == nil || ![session enableManualTimerDeliveryForTesting]) {
    STEADY_RESULT_FAIL("session-construction-or-manual-timer-setup");
  }
  LFHostSessionProfileMutation profileMutation = ^(lf_profile *profile) {
    const BOOL supported = profile_matches_full_supported_baseline(profile);
    @synchronized(trace) {
      profileWasSupported = supported;
    }
    [trace record:supported ? @"profile.real-supported"
                            : @"profile.real-unsupported"];
  };
  if (![session configureTestingBeforeOpenWithProfileMutation:profileMutation
                                                resultMutation:nil
                                                  contentReader:reader]) {
    STEADY_RESULT_FAIL("testing-configuration-rejected");
  }

  [session openContentAtPath:fixturePath
                  completion:^(BOOL success, NSError *error) {
                    [trace recordOpenCompletionSuccess:success error:error];
                    openSucceeded = success;
                    dispatch_semaphore_signal(opened);
                  }];
  if (!wait_for_metadata_test_semaphore(opened)) {
    STEADY_RESULT_FAIL("open-completion-timeout");
  }
  dispatch_sync(callbackQueue, ^{});

  const BOOL startupBaselineValid =
      openSucceeded && profileWasSupported &&
      [trace count:@"completion.open.success"] == 1U &&
      [trace count:@"completion.open.failure"] == 0U &&
      [trace count:@"reader.read"] == 1U &&
      [trace count:@"allocator.allocate"] == 2U &&
      [trace count:@"host.advance.started"] == 1U &&
      [trace count:@"host.core.advance.started"] == 1U &&
      [trace count:@"host.advance.finished"] == 1U &&
      [trace count:@"observer.advance.finished.with-frame.with-audio"] ==
          1U &&
      [trace count:@"observer.advance.frame-samples.54"] == 1U &&
      [trace count:@"observer.advance.sample-bytes.108"] == 1U &&
      [trace count:@"observer.advance.capacity.801"] == 1U &&
      [trace count:@"host.frame.invalidation"] == 1U &&
      [trace count:@"frame.callback"] == 1U &&
      [trace count:@"audio.schedule"] == 1U &&
      [trace count:@"audio.schedule.positive"] == 1U &&
      [trace count:@"mutation.result.called"] == 0U &&
      startupFrame != nil && startupFrame.sequence == 1U &&
      startupFrame.audioProducedSamples ==
          LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES &&
      startupFrameBytes != nil &&
      [startupFrame.rawIndices isEqualToData:startupFrameBytes];
  if (!startupBaselineValid) {
    STEADY_RESULT_FAIL("supported-startup-baseline");
  }

  LFHostSessionResultMutation resultMutation = ^(lf_run_result *result) {
    [trace record:@"mutation.result.steady.called"];
    BOOL supportedProfile = NO;
    @synchronized(trace) {
      supportedProfile = profileWasSupported;
    }
    if (!supportedProfile ||
        !result_matches_supported_sample_count(
            result, LF_MUHTARI_ORACLE_STEADY_FRAME_SAMPLES)) {
      [trace record:@"mutation.result.steady.invalid-origin"];
      return;
    }
    [trace record:@"mutation.result.steady.original-supported"];
    result->audio_encoding = (lf_audio_encoding)2U;
    [trace record:@"mutation.result.steady.applied"];
  };
  if (![session armResultMutationForTesting:resultMutation]) {
    STEADY_RESULT_FAIL("post-open-mutation-arming-rejected");
  }
  [session startSteadyUpdatesWithCompletion:^(BOOL success, NSError *error) {
    (void)error;
    steadyStarted = success;
    dispatch_semaphore_signal(started);
  }];
  if (!wait_for_metadata_test_semaphore(started) || !steadyStarted) {
    STEADY_RESULT_FAIL("steady-scheduler-start");
  }

  [session readTimingStateForTesting:^(uint64_t readIndex,
                                       uint64_t readDeadline,
                                       BOOL active) {
    nextIndex = readIndex;
    deadline = readDeadline;
    timerStateActive = active;
    dispatch_semaphore_signal(timingRead);
  }];
  if (!wait_for_metadata_test_semaphore(timingRead) || !timerStateActive ||
      nextIndex != 1U || deadline == 0U) {
    STEADY_RESULT_FAIL("first-steady-deadline");
  }
  BOOL deadlineIsFuture = NO;
  @synchronized(clockLock) {
    deadlineIsFuture = deadline > fakeNow;
    fakeNow = deadline;
  }
  if (!deadlineIsFuture) {
    STEADY_RESULT_FAIL("steady-deadline-not-in-future");
  }
  [session deliverTimerForTestingWithCompletion:^{
    dispatch_semaphore_signal(timerDelivered);
  }];
  if (!wait_for_metadata_test_semaphore(timerDelivered)) {
    STEADY_RESULT_FAIL("steady-timer-delivery-timeout");
  }

  timerStateActive = YES;
  deadline = UINT64_MAX;
  [session readTimingStateForTesting:^(uint64_t readIndex,
                                       uint64_t readDeadline,
                                       BOOL active) {
    nextIndex = readIndex;
    deadline = readDeadline;
    timerStateActive = active;
    dispatch_semaphore_signal(timingRead);
  }];
  if (!wait_for_metadata_test_semaphore(timingRead)) {
    STEADY_RESULT_FAIL("automatic-cleanup-owner-barrier-timeout");
  }

  NSArray<NSString *> *events = [trace events];
  const NSUInteger mutationIndex =
      [events indexOfObject:@"mutation.result.steady.applied"];
  const NSUInteger rejectedIndex =
      [events indexOfObject:@"observer.advance.finished.nil-frame.nil-audio"];
  const NSUInteger disarmIndex = [events indexOfObject:@"audio.disarm"];
  const NSUInteger stopIndex = [events indexOfObject:@"audio.stop"];
  const NSUInteger destroyIndex =
      [events indexOfObject:@"host.instance.destroyed"];
  const NSUInteger releaseIndex =
      [events indexOfObject:@"host.buffers.released"];
  const BOOL automaticCleanupValid =
      !timerStateActive && deadline == 0U &&
      [trace count:@"mutation.result.steady.called"] == 1U &&
      [trace count:@"mutation.result.steady.original-supported"] == 1U &&
      [trace count:@"mutation.result.steady.applied"] == 1U &&
      [trace count:@"mutation.result.steady.invalid-origin"] == 0U &&
      [trace count:@"host.advance.started"] == 2U &&
      [trace count:@"host.core.advance.started"] == 2U &&
      [trace count:@"host.advance.finished"] == 2U &&
      [trace count:@"observer.advance.finished.with-frame.with-audio"] ==
          1U &&
      [trace count:@"observer.advance.finished.nil-frame.nil-audio"] == 1U &&
      [trace count:@"observer.advance.frame-samples.54"] == 1U &&
      [trace count:@"observer.advance.sample-bytes.108"] == 1U &&
      [trace count:@"host.frame.invalidation"] == 1U &&
      [trace count:@"frame.callback"] == 1U &&
      [trace count:@"audio.schedule"] == 1U &&
      [trace count:@"audio.schedule.positive"] == 1U &&
      [trace count:@"audio.schedule.count.54"] == 1U &&
      [trace count:@"audio.disarm"] == 1U &&
      [trace count:@"audio.stop"] == 1U &&
      [trace count:@"host.instance.destroyed"] == 1U &&
      [trace count:@"host.buffers.released"] == 1U &&
      [trace count:@"allocator.allocate"] == 2U &&
      mutationIndex != NSNotFound && rejectedIndex != NSNotFound &&
      disarmIndex != NSNotFound && stopIndex != NSNotFound &&
      destroyIndex != NSNotFound && releaseIndex != NSNotFound &&
      mutationIndex < rejectedIndex && rejectedIndex < disarmIndex &&
      disarmIndex < stopIndex && stopIndex < destroyIndex &&
      destroyIndex < releaseIndex && rejectedIndex > 0U &&
      [events[rejectedIndex - 1U] isEqualToString:@"host.advance.finished"] &&
      startupFrameBytes != nil &&
      [startupFrame.rawIndices isEqualToData:startupFrameBytes];
  if (!automaticCleanupValid) {
    STEADY_RESULT_FAIL("steady-rejection-publication-or-automatic-cleanup");
  }

  [session deliverTimerForTestingWithCompletion:^{
    dispatch_semaphore_signal(postStopTimerDelivered);
  }];
  if (!wait_for_metadata_test_semaphore(postStopTimerDelivered)) {
    STEADY_RESULT_FAIL("post-stop-timer-delivery-timeout");
  }
  [session stopWithCompletion:^{
    ++stopCompletions;
    dispatch_semaphore_signal(explicitlyStopped);
  }];
  if (!wait_for_metadata_test_semaphore(explicitlyStopped)) {
    STEADY_RESULT_FAIL("explicit-stop-completion-timeout");
  }
  dispatch_sync(callbackQueue, ^{});

  const BOOL finalStateValid =
      stopCompletions == 1U &&
      [trace count:@"mutation.result.steady.called"] == 1U &&
      [trace count:@"host.advance.started"] == 2U &&
      [trace count:@"host.core.advance.started"] == 2U &&
      [trace count:@"host.advance.finished"] == 2U &&
      [trace count:@"host.frame.invalidation"] == 1U &&
      [trace count:@"frame.callback"] == 1U &&
      [trace count:@"audio.schedule"] == 1U &&
      [trace count:@"audio.stop"] == 1U &&
      [trace count:@"host.instance.destroyed"] == 1U &&
      [trace count:@"host.buffers.released"] == 1U &&
      [trace count:@"audio.disarm"] >= 2U && startupFrame != nil &&
      startupFrameBytes != nil &&
      [startupFrame.rawIndices isEqualToData:startupFrameBytes];
  if (!finalStateValid) {
    STEADY_RESULT_FAIL("post-stop-work-or-duplicate-cleanup");
  }
  (void)printf("host_tracer: metadata_session case=steady-result-invalid "
               "advances=2 schedules=1 stop=once destroy=once "
               "release=once result=pass\n");
  return 0;
#undef STEADY_RESULT_FAIL
}

static int verify_metadata_sessions(NSString *fixturePath,
                                    dispatch_queue_t callbackQueue,
                                    dispatch_time_t deadline) {
  const LFMetadataScenario scenarios[] = {
      LFMetadataScenarioUnsupportedProfile,
      LFMetadataScenarioPositiveSampleResult,
      LFMetadataScenarioZeroSampleResult,
      LFMetadataScenarioUnmutatedControl,
      LFMetadataScenarioRejectedStopReason,
      LFMetadataScenarioHaltedStopReason,
      LFMetadataScenarioUnknownStopReason,
      LFMetadataScenarioMismatchedSampledButtons};
  for (size_t index = 0U; index <
                         sizeof(scenarios) / sizeof(scenarios[0]);
       ++index) {
    if (run_metadata_session_case(fixturePath, callbackQueue, deadline,
                                  scenarios[index]) != 0) {
      return 1;
    }
  }
  if (verify_invalid_path_releases_testing_capture(callbackQueue, deadline) !=
      0) {
    return 1;
  }
  return verify_steady_result_rejection(fixturePath, callbackQueue);
}

static BOOL pal_session_profile_matches(const lf_profile *profile) {
  return profile != NULL && lf_host_profile_audio_is_supported(profile, 1U) &&
         profile->profile_id != NULL &&
         strcmp(profile->profile_id, "muhtari-pal-v1") == 0 &&
         profile->core_id != NULL && strcmp(profile->core_id, "muhtari") == 0 &&
         profile->api_revision == 8U && profile->input_mask == UINT32_C(0xF1F1) &&
         profile->max_work_units == 1U &&
         profile->video_format == LF_VIDEO_INDEX8 &&
         profile->video_width == 320U && profile->video_height == 292U &&
         profile->video_bytes_per_pixel == 1U &&
         profile->max_audio_samples_per_call == 962U &&
         profile->max_content_bytes == 1048704U &&
         profile->frame_rate_numerator == 3546894U &&
         profile->frame_rate_denominator == 71051U &&
         profile->effective_configuration_id != NULL &&
         strcmp(profile->effective_configuration_id,
                "muhtari-pal-joystick-default") == 0;
}

static BOOL pal_open_attempt(LFHostSession *session, NSString *path,
                             BOOL *opened, NSInteger *errorCode) {
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  [session openContentAtPath:path
                  completion:^(BOOL success, NSError *error) {
                    *opened = success;
                    *errorCode = error != nil ? error.code : 0;
                    dispatch_semaphore_signal(completed);
                  }];
  return dispatch_semaphore_wait(
             completed,
             dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) ==
         0;
}

#if defined(LF_HOST_DUAL_PROFILE)
static BOOL selected_open_attempt_with_error(LFHostSession *session,
                                             NSString *path, BOOL *opened,
                                             NSInteger *errorCode,
                                             NSError **openError) {
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block NSError *resultError = nil;
  [session openSelectedContentAtPath:path
                          completion:^(BOOL success, NSError *error) {
                            *opened = success;
                            *errorCode = error != nil ? error.code : 0;
                    resultError = error;
                            dispatch_semaphore_signal(completed);
                          }];
  const BOOL didComplete =
      dispatch_semaphore_wait(
          completed,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) ==
      0;
  if (didComplete && openError != NULL) {
    *openError = resultError;
  }
  return didComplete;
}

static BOOL selected_open_attempt(LFHostSession *session, NSString *path,
                                  BOOL *opened, NSInteger *errorCode) {
  return selected_open_attempt_with_error(session, path, opened, errorCode,
                                          NULL);
}

#if !defined(LF_HOST_EXPERIMENTAL_NES)
static int check_regular_nes_admission(void) {
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.regular-admission", DISPATCH_QUEUE_SERIAL);
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  LFCountingContentReader *reader =
      [[LFCountingContentReader alloc] initWithTrace:trace];
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
             callbackQueue:callbackQueue clock:nil observer:nil];
  BOOL opened = YES;
  NSInteger errorCode = 0;
  const BOOL refused = [session configureTestingBeforeOpenWithProfileMutation:nil
      resultMutation:nil contentReader:reader] &&
      selected_open_attempt(session, @"unsupported.NeS", &opened, &errorCode) &&
      !opened && errorCode == LFHostSessionErrorLoad &&
      [trace count:@"reader.read"] == 0U;
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  if (!refused || !stopped) {
    return fail("regular build rejects NES before reading");
  }
  (void)puts("host_regular_nes_admission: unsupported-extension=refused reader-calls=0 result=pass");
  return EXIT_SUCCESS;
}
#endif

static BOOL start_metadata_test_session(LFHostSession *session) {
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block BOOL started = NO;
  [session startSteadyUpdatesWithCompletion:^(BOOL success, NSError *error) {
    (void)error;
    started = success;
    dispatch_semaphore_signal(completed);
  }];
  return dispatch_semaphore_wait(
             completed,
             dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) ==
             0 &&
         started;
}

static BOOL advance_metadata_test_session(
    LFHostSession *session, lf_run_result *result) {
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block BOOL advanced = NO;
  __block lf_run_result observed = {.struct_size = sizeof(observed)};
  [session attemptAdvanceForTestingWithRequestMutation:nil
      completion:^(BOOL didAdvance, lf_status inputStatus,
                   lf_status advanceStatus, lf_run_result runResult,
                   uint32_t sampledButtons, BOOL selectPending) {
        (void)inputStatus;
        (void)advanceStatus;
        (void)sampledButtons;
        (void)selectPending;
        advanced = didAdvance;
        observed = runResult;
        dispatch_semaphore_signal(completed);
      }];
  if (dispatch_semaphore_wait(
          completed,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) !=
      0) {
    return NO;
  }
  if (result != NULL) {
    *result = observed;
  }
  return advanced;
}

static BOOL read_metadata_timing_state(LFHostSession *session,
                                      uint64_t *nextIndex,
                                      uint64_t *deadline) {
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block uint64_t observedIndex = 0U;
  __block uint64_t observedDeadline = 0U;
  [session readTimingStateForTesting:^(uint64_t index, uint64_t time,
                                       BOOL active) {
    observedIndex = index;
    observedDeadline = time;
    if (!active) {
      observedIndex = 0U;
    }
    dispatch_semaphore_signal(completed);
  }];
  if (dispatch_semaphore_wait(
          completed,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) !=
      0) {
    return NO;
  }
  if (nextIndex != NULL) {
    *nextIndex = observedIndex;
  }
  if (deadline != NULL) {
    *deadline = observedDeadline;
  }
  return observedIndex != 0U && observedDeadline != 0U;
}

static BOOL deliver_metadata_timer(LFHostSession *session) {
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  [session deliverTimerForTestingWithCompletion:^{
    dispatch_semaphore_signal(completed);
  }];
  return dispatch_semaphore_wait(
             completed,
             dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) ==
         0;
}

static BOOL write_dmg_stop_fixture(NSString *path) {
  uint8_t bytes[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t extent = lf_build_gabbaboy_stop_fixture(bytes, sizeof(bytes));
  return extent == sizeof(bytes) &&
         [[NSData dataWithBytes:bytes length:extent] writeToFile:path
                                                      atomically:YES];
}

static BOOL write_dmg_audio_fixture(NSString *path) {
  uint8_t bytes[LF_GABBABOY_FIXTURE_ROM_BYTES];
  const size_t extent = lf_build_gabbaboy_fixture(bytes, sizeof(bytes));
  return extent == sizeof(bytes) &&
         [[NSData dataWithBytes:bytes length:extent] writeToFile:path
                                                      atomically:YES];
}

static BOOL dmg_frame_is_valid(LFHostFrame *frame, BOOL afterStop) {
  if (frame == nil || frame.rawIndices.length != 160U * 144U ||
      frame.displaySurface.width != 160U ||
      frame.displaySurface.height != 144U ||
      frame.displaySurface.rgbaBytes.length != 160U * 144U * 4U) {
    return NO;
  }
  const uint8_t *raw = frame.rawIndices.bytes;
  return afterStop
             ? lf_gabbaboy_frame_matches_after_stop(raw, 160U)
             : lf_gabbaboy_frame_matches_base(raw, 160U);
}

static BOOL run_dmg_battery_open(NSString *path, BOOL *extensionIndependent) {
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-battery.callbacks", DISPATCH_QUEUE_SERIAL);
  __block NSUInteger frameCount = 0U;
  __block BOOL frameValid = YES;
  __block BOOL audioValid = YES;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)inputButtons;
    if (event != LFHostSessionEventAdvanceFinished) {
      return;
    }
    if (frame == nil) {
      frameValid = NO;
      return;
    }
    ++frameCount;
    frameValid &= dmg_frame_is_valid(frame, NO) && frame.sequence == frameCount;
    if (frameCount == 1U) {
      if (audioSamples == nil || audioCapacity != 1608U ||
          frame.audioProducedSamples > 1608U ||
          frame.audioProducedSamples % 2U != 0U ||
          audioSamples.length != frame.audioProducedSamples * sizeof(int16_t)) {
        audioValid = NO;
      } else {
        const int16_t *samples = (const int16_t *)audioSamples.bytes;
        for (NSUInteger index = 1U; index < frame.audioProducedSamples;
             index += 2U) {
          audioValid &= samples[index] == 0;
        }
      }
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL openCompleted =
      session != nil && selected_open_attempt(session, path, &opened, &errorCode);
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const BOOL valid = openCompleted && opened && errorCode == 0 &&
                     session.selectedProfileKind == LFHostProfileKindDMG &&
                     frameCount == 1U && frameValid && audioValid && stopped;
  if (!valid) {
    (void)fprintf(stderr,
                  "host_dmg_session: battery-diagnostic open=%d opened=%d error=%ld profile=%ld frames=%lu frame=%d audio=%d stopped=%d\n",
                  openCompleted, opened, (long)errorCode,
                  (long)session.selectedProfileKind, (unsigned long)frameCount,
                  frameValid, audioValid, stopped);
  }
  if (extensionIndependent != NULL) {
    *extensionIndependent = valid;
  }
  return valid;
}

typedef NS_ENUM(NSUInteger, LFDMGResultBoundaryControl) {
  LFDMGResultBoundaryControlCompletedHalt,
  LFDMGResultBoundaryControlRejectedStopReason,
  LFDMGResultBoundaryControlUnknownStopReason,
  LFDMGResultBoundaryControlMismatchedSampledButtons,
};

static const char *dmg_result_boundary_control_name(
    LFDMGResultBoundaryControl control) {
  switch (control) {
  case LFDMGResultBoundaryControlCompletedHalt:
    return "completed-halt";
  case LFDMGResultBoundaryControlRejectedStopReason:
    return "rejected-stop-reason";
  case LFDMGResultBoundaryControlUnknownStopReason:
    return "unknown-stop-reason";
  case LFDMGResultBoundaryControlMismatchedSampledButtons:
    return "sampled-buttons";
  }
  return "unknown";
}

static BOOL run_dmg_result_boundary_control(
    NSString *path, LFDMGResultBoundaryControl control) {
  const BOOL mismatchSampledButtons =
      control == LFDMGResultBoundaryControlMismatchedSampledButtons;
  const BOOL shouldOpen =
      control == LFDMGResultBoundaryControlCompletedHalt;
  const uint32_t submittedButtons = mismatchSampledButtons ? UINT32_C(1) : 0U;
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-result-control.callbacks", DISPATCH_QUEUE_SERIAL);
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  LFCountingAudioOutput *audio = [[LFCountingAudioOutput alloc]
      initWithTrace:trace channelCount:2U maximumSampleCount:1608U];
  __block NSUInteger frameCount = 0U;
  __block BOOL frameValid = NO;
  __block BOOL pcmValid = NO;
  __block BOOL originalResultValid = NO;
  __block BOOL mutationApplied = NO;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)inputButtons;
    [trace record:host_event_name(event)];
    if (event != LFHostSessionEventAdvanceFinished) {
      return;
    }
    if (frame == nil || audioSamples == nil || audioCapacity != 1608U) {
      [trace record:@"observer.advance.finished.empty-output"];
      return;
    }
    ++frameCount;
    frameValid = frame.sequence == 1U && dmg_frame_is_valid(frame, NO);
    pcmValid = frame.audioProducedSamples ==
                   LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U &&
               audioSamples.length == frame.audioProducedSamples *
                                          sizeof(int16_t);
    if (pcmValid) {
      const int16_t *samples = (const int16_t *)audioSamples.bytes;
      pcmValid = samples[14U] == LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7;
      for (NSUInteger index = 1U; index < frame.audioProducedSamples;
           index += 2U) {
        pcmValid &= samples[index] == 0;
      }
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        (void)frame;
        [trace record:@"frame.callback"];
      }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer
      outputAllocator:nil
          audioOutput:audio];
  LFHostSessionResultMutation resultMutation = ^(lf_run_result *result) {
    [trace record:@"mutation.result.called"];
    originalResultValid =
        result != NULL && result->struct_size == sizeof(*result) &&
        result->requested_units == 1U && result->actual_units == 1U &&
        result->overshoot_units == 0U &&
        result->sampled_buttons == submittedButtons &&
        result->stop_reason == LF_STOP_BUDGET_REACHED &&
        result->video_valid == 1U && result->audio_valid == 1U &&
        result->video_format == LF_VIDEO_INDEX8 &&
        result->video_width == 160U && result->video_height == 144U &&
        result->video_stride_bytes == 160U &&
        result->video_extent_bytes == 160U * 144U &&
        lf_host_result_audio_is_supported(result, 2U) &&
        result->audio_produced_samples <= 1608U &&
        result->audio_produced_samples % 2U == 0U &&
        result->cumulative_units == 1U && result->core_ticks_valid == 0U &&
        result->cumulative_core_ticks == 0U;
    [trace record:originalResultValid ? @"mutation.result.original-valid"
                                      : @"mutation.result.invalid-origin"];
    if (originalResultValid) {
      if (control == LFDMGResultBoundaryControlRejectedStopReason) {
        result->stop_reason = LF_STOP_REJECTED;
      } else if (control == LFDMGResultBoundaryControlUnknownStopReason) {
        result->stop_reason = (lf_stop_reason)99U;
      } else if (mismatchSampledButtons) {
        /* 2 is another supported DMG input bit, distinct from submitted 1. */
        result->sampled_buttons = UINT32_C(2);
      } else {
        result->stop_reason = LF_STOP_CORE_HALTED;
      }
      mutationApplied = YES;
      switch (control) {
      case LFDMGResultBoundaryControlCompletedHalt:
        [trace record:@"mutation.result.completed-halt-applied"];
        break;
      case LFDMGResultBoundaryControlRejectedStopReason:
        [trace record:@"mutation.result.rejected-stop-applied"];
        break;
      case LFDMGResultBoundaryControlUnknownStopReason:
        [trace record:@"mutation.result.unknown-stop-applied"];
        break;
      case LFDMGResultBoundaryControlMismatchedSampledButtons:
        [trace record:@"mutation.result.sampled-buttons-applied"];
        break;
      }
    }
  };
  const BOOL configured = session != nil && audio != nil &&
      [session configureTestingBeforeOpenWithProfileMutation:nil
                                              resultMutation:resultMutation
                                                contentReader:nil];
  if (configured && mismatchSampledButtons) {
    [session setInputButtons:UINT32_C(1)];
  }
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL openCompleted = configured &&
      selected_open_attempt(session, path, &opened, &errorCode);
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const BOOL rejectedResult = !shouldOpen;
  const NSInteger expectedError = rejectedResult ? LFHostSessionErrorAdvance : 0;
  const NSUInteger expectedFrameCount = shouldOpen ? 1U : 0U;
  const NSUInteger expectedScheduleCount = shouldOpen ? 1U : 0U;
  const char *controlName = dmg_result_boundary_control_name(control);
  const BOOL valid = openCompleted && opened == shouldOpen &&
      errorCode == expectedError &&
      session.selectedProfileKind == LFHostProfileKindDMG &&
      originalResultValid && mutationApplied &&
      [trace count:@"mutation.result.called"] == 1U &&
      [trace count:@"mutation.result.original-valid"] == 1U &&
      [trace count:@"mutation.result.invalid-origin"] == 0U &&
      frameCount == expectedFrameCount &&
      (!shouldOpen || (frameValid && pcmValid)) &&
      [trace count:@"audio.schedule"] == expectedScheduleCount &&
      [trace count:@"observer.advance.finished.empty-output"] ==
          (rejectedResult ? 1U : 0U) &&
      [trace count:@"frame.callback"] == expectedFrameCount &&
      [trace count:@"host.frame.invalidation"] == expectedFrameCount &&
      [trace count:@"host.core.advance.started"] == 1U &&
      [trace count:@"host.instance.destroyed"] == 1U &&
      [trace count:@"host.buffers.released"] == 1U &&
      stopped;
  if (!valid) {
    (void)fprintf(stderr,
                  "host_dmg_session: result-control kind=%s configured=%d completed=%d opened=%d error=%ld profile=%ld origin=%d mutated=%d hooks=%lu valid-origin=%lu invalid-origin=%lu frames=%lu frame=%d pcm=%d schedules=%lu empty=%lu callbacks=%lu invalidations=%lu advance=%lu destroyed=%lu released=%lu stopped=%d trace=%s\n",
                  controlName,
                  configured, openCompleted, opened, (long)errorCode,
                  (long)session.selectedProfileKind, originalResultValid,
                  mutationApplied,
                  (unsigned long)[trace count:@"mutation.result.called"],
                  (unsigned long)[trace count:@"mutation.result.original-valid"],
                  (unsigned long)[trace count:@"mutation.result.invalid-origin"],
                  (unsigned long)frameCount, frameValid, pcmValid,
                  (unsigned long)[trace count:@"audio.schedule"],
                  (unsigned long)[trace count:@"observer.advance.finished.empty-output"],
                  (unsigned long)[trace count:@"frame.callback"],
                  (unsigned long)[trace count:@"host.frame.invalidation"],
                  (unsigned long)[trace count:@"host.core.advance.started"],
                  (unsigned long)[trace count:@"host.instance.destroyed"],
                  (unsigned long)[trace count:@"host.buffers.released"],
                  stopped, trace.diagnostic.UTF8String);
  }
  return valid;
}

static BOOL run_dmg_stop_wait_boundary_control(NSString *path) {
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-stop-result-control.callbacks",
      DISPATCH_QUEUE_SERIAL);
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  LFCountingAudioOutput *audio = [[LFCountingAudioOutput alloc]
      initWithTrace:trace channelCount:2U maximumSampleCount:1608U];
  __block BOOL originalResultValid = NO;
  __block BOOL mutationApplied = NO;
  __block BOOL heldInputSubmitted = NO;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    [trace record:host_event_name(event)];
    if (event != LFHostSessionEventAdvanceFinished) {
      return;
    }
    if (frame == nil || audioSamples == nil || audioCapacity != 1608U) {
      [trace record:@"observer.advance.finished.empty-output"];
      heldInputSubmitted = inputButtons == UINT32_C(1);
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        (void)frame;
        [trace record:@"frame.callback"];
      }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer
      outputAllocator:nil
          audioOutput:audio];
  LFHostSessionResultMutation resultMutation = ^(lf_run_result *result) {
    [trace record:@"mutation.result.called"];
    originalResultValid =
        result != NULL && result->struct_size == sizeof(*result) &&
        result->requested_units == 1U && result->actual_units == 0U &&
        result->overshoot_units == 0U && result->sampled_buttons == 0U &&
        result->stop_reason == LF_STOP_CORE_HALTED &&
        result->video_valid == 0U && result->audio_valid == 0U &&
        result->video_format == LF_VIDEO_INDEX8 &&
        result->video_width == 160U && result->video_height == 144U &&
        result->video_stride_bytes == 160U &&
        result->video_extent_bytes == 0U &&
        result->audio_encoding == LF_AUDIO_S16_NATIVE &&
        result->audio_layout == LF_AUDIO_INTERLEAVED &&
        result->audio_rate_numerator == 48000U &&
        result->audio_rate_denominator == 1U &&
        result->audio_channels == 2U &&
        result->audio_produced_samples == 0U &&
        result->cumulative_units == 0U && result->time_unit == LF_TIME_FRAME &&
        result->core_ticks_valid == 0U &&
        result->cumulative_core_ticks == 0U;
    [trace record:originalResultValid ? @"mutation.result.original-stop-wait"
                                      : @"mutation.result.invalid-stop-wait"];
    if (originalResultValid) {
      result->sampled_buttons = UINT32_C(1);
      mutationApplied = YES;
      [trace record:@"mutation.result.stop-wait-sampled-buttons-applied"];
    }
  };

  const BOOL configured = session != nil && audio != nil &&
      [session configureTestingBeforeOpenWithProfileMutation:nil
                                              resultMutation:resultMutation
                                                contentReader:nil];
  if (configured) {
    [session setInputButtons:UINT32_C(1)];
  }
  BOOL opened = NO;
  NSInteger errorCode = 0;
  NSError *openError = nil;
  const BOOL openCompleted = configured &&
      selected_open_attempt_with_error(session, path, &opened, &errorCode,
                                       &openError);
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const BOOL valid =
      openCompleted && !opened && errorCode == LFHostSessionErrorAdvance &&
      [openError.domain isEqualToString:LFHostSessionErrorDomain] &&
      session.selectedProfileKind == LFHostProfileKindDMG &&
      heldInputSubmitted && originalResultValid && mutationApplied &&
      [trace count:@"mutation.result.called"] == 1U &&
      [trace count:@"mutation.result.original-stop-wait"] == 1U &&
      [trace count:@"mutation.result.invalid-stop-wait"] == 0U &&
      [trace count:@"mutation.result.stop-wait-sampled-buttons-applied"] ==
          1U &&
      [trace count:@"host.advance.finished"] == 1U &&
      [trace count:@"observer.advance.finished.empty-output"] == 1U &&
      [trace count:@"host.core.advance.started"] == 1U &&
      [trace count:@"audio.schedule"] == 0U &&
      [trace count:@"frame.callback"] == 0U &&
      [trace count:@"host.frame.invalidation"] == 0U &&
      [trace count:@"host.instance.destroyed"] == 1U &&
      [trace count:@"host.buffers.released"] == 1U && stopped;
  if (!valid) {
    (void)fprintf(stderr,
                  "host_dmg_session: result-control kind=stop-wait-sampled-buttons configured=%d completed=%d opened=%d error=%ld domain=%s profile=%ld input-held=%d origin=%d mutated=%d hooks=%lu valid-origin=%lu invalid-origin=%lu applied=%lu finished=%lu advances=%lu empty=%lu schedules=%lu frames=%lu invalidations=%lu destroyed=%lu released=%lu stopped=%d trace=%s\n",
                  configured, openCompleted, opened, (long)errorCode,
                  openError.domain.UTF8String != NULL
                      ? openError.domain.UTF8String
                      : "none",
                  (long)session.selectedProfileKind, heldInputSubmitted,
                  originalResultValid, mutationApplied,
                  (unsigned long)[trace count:@"mutation.result.called"],
                  (unsigned long)[trace count:@"mutation.result.original-stop-wait"],
                  (unsigned long)[trace count:@"mutation.result.invalid-stop-wait"],
                  (unsigned long)[trace count:@"mutation.result.stop-wait-sampled-buttons-applied"],
                  (unsigned long)[trace count:@"host.advance.finished"],
                  (unsigned long)[trace count:@"host.core.advance.started"],
                  (unsigned long)[trace count:@"observer.advance.finished.empty-output"],
                  (unsigned long)[trace count:@"audio.schedule"],
                  (unsigned long)[trace count:@"frame.callback"],
                  (unsigned long)[trace count:@"host.frame.invalidation"],
                  (unsigned long)[trace count:@"host.instance.destroyed"],
                  (unsigned long)[trace count:@"host.buffers.released"],
                  stopped, trace.diagnostic.UTF8String);
  }
  return valid;
}

static BOOL run_dmg_invalid_video_control(NSString *path) {
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-invalid-video-control.callbacks",
      DISPATCH_QUEUE_SERIAL);
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  LFCountingAudioOutput *audio = [[LFCountingAudioOutput alloc]
      initWithTrace:trace channelCount:2U maximumSampleCount:1608U];
  __block uint64_t clockNow = UINT64_C(1000000000);
  LFHostClock clock = ^uint64_t{ return clockNow; };
  __block NSUInteger frameCount = 0U;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)audioSamples;
    (void)audioCapacity;
    (void)inputButtons;
    [trace record:host_event_name(event)];
    if (event == LFHostSessionEventAdvanceFinished && frame != nil) {
      ++frameCount;
    } else if (event == LFHostSessionEventAdvanceFinished) {
      [trace record:@"observer.advance.finished.empty-output"];
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        (void)frame;
        [trace record:@"frame.callback"];
      }
        callbackQueue:callbackQueue
                clock:clock
             observer:observer
      outputAllocator:nil
          audioOutput:audio];
  const BOOL manualTimerEnabled = session != nil && audio != nil &&
      [session enableManualTimerDeliveryForTesting];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL openCompleted = manualTimerEnabled &&
      selected_open_attempt(session, path, &opened, &errorCode);
  dispatch_sync(callbackQueue, ^{});
  const NSUInteger schedulesBefore = [trace count:@"audio.schedule"];
  const NSUInteger framesBefore = [trace count:@"frame.callback"];
  const NSUInteger invalidationsBefore =
      [trace count:@"host.frame.invalidation"];
  const BOOL started = openCompleted && opened && errorCode == 0 &&
      start_metadata_test_session(session);
  if (started) {
    clockNow += UINT64_C(1000000000);
  }
  const BOOL mutationArmed = started &&
      [session armVideoMutationForTesting:^(uint8_t *videoData,
                                            size_t videoLength) {
        [trace record:@"mutation.invalid-shade.called"];
        if (videoData != NULL && videoLength > 0U) {
          videoData[0] = 4U;
        }
      }];
  const BOOL timerDelivered = mutationArmed &&
      deliver_metadata_timer(session);
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const BOOL valid =
      openCompleted && opened && errorCode == 0 &&
      session.selectedProfileKind == LFHostProfileKindDMG && started &&
      mutationArmed && timerDelivered && stopped && frameCount == 1U &&
      [trace count:@"mutation.invalid-shade.called"] == 1U &&
      [trace count:@"host.core.advance.started"] == 2U &&
      [trace count:@"host.advance.finished"] == 2U &&
      [trace count:@"observer.advance.finished.empty-output"] == 1U &&
      [trace count:@"audio.schedule"] == schedulesBefore &&
      [trace count:@"frame.callback"] == framesBefore &&
      [trace count:@"host.frame.invalidation"] == invalidationsBefore &&
      [trace count:@"host.instance.destroyed"] == 1U &&
      [trace count:@"host.buffers.released"] == 1U;
  if (!valid) {
    (void)fprintf(stderr,
                  "host_dmg_session: invalid-video-control open=%d/%d error=%ld started=%d armed=%d timer=%d frames=%lu schedules=%lu/%lu callbacks=%lu/%lu invalidations=%lu/%lu destroyed=%lu released=%lu stopped=%d trace=%s\n",
                  openCompleted, opened, (long)errorCode, started,
                  mutationArmed, timerDelivered, (unsigned long)frameCount,
                  (unsigned long)schedulesBefore,
                  (unsigned long)[trace count:@"audio.schedule"],
                  (unsigned long)framesBefore,
                  (unsigned long)[trace count:@"frame.callback"],
                  (unsigned long)invalidationsBefore,
                  (unsigned long)[trace count:@"host.frame.invalidation"],
                  (unsigned long)[trace count:@"host.instance.destroyed"],
                  (unsigned long)[trace count:@"host.buffers.released"],
                  stopped, trace.diagnostic.UTF8String);
  }
  return valid;
}

static NSUInteger dmg_battery_event_index(NSArray<NSNumber *> *events,
                                           LFHostSessionEvent target) {
  for (NSUInteger index = 0U; index < events.count; ++index) {
    if (events[index].unsignedIntegerValue == (NSUInteger)target) {
      return index;
    }
  }
  return NSNotFound;
}

static BOOL run_dmg_battery_session_persistence(NSString *path) {
  NSError *error = nil;
  NSData *contentBytes = [NSData dataWithContentsOfFile:path options:0U
                                                  error:&error];
  if (contentBytes == nil || contentBytes.length != 32768U) {
    (void)fprintf(stderr, "host_dmg_battery_session: fixture read failed\n");
    return NO;
  }
  char scratchTemplate[] = "/tmp/libfuturo-dmg-session-save.XXXXXX";
  char *scratchBytes = mkdtemp(scratchTemplate);
  if (scratchBytes == NULL) {
    (void)fprintf(stderr, "host_dmg_battery_session: scratch creation failed\n");
    return NO;
  }
  NSURL *rootURL = [NSURL fileURLWithPath:
      [NSString stringWithUTF8String:scratchBytes] isDirectory:YES];
  LFHostBatterySaveIdentity *identity = [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:@"gabbaboy-dmg-v1"
      configurationID:@"gabbaboy-dmg-default"
      contentBytes:contentBytes
      mediaIdentity:LFHostBatterySaveMediaIdentity
      mediaExtent:LFHostBatterySaveDMGExtent
      error:&error];
  LFHostBatterySaveStore *store = [[LFHostBatterySaveStore alloc]
      initWithRootURL:rootURL error:&error];
  NSMutableData *seedPayload =
      [NSMutableData dataWithLength:LFHostBatterySaveDMGExtent];
  uint8_t *seedBytes = seedPayload.mutableBytes;
  for (NSUInteger index = 0U; index < seedPayload.length; ++index) {
    seedBytes[index] = (uint8_t)((index * 29U + 17U) & 0xFFU);
  }
  if (identity == nil || store == nil || error != nil ||
      ![store writePayload:seedPayload forIdentity:identity error:&error]) {
    (void)[[NSFileManager defaultManager] removeItemAtURL:rootURL error:nil];
    (void)fprintf(stderr, "host_dmg_battery_session: seed save failed\n");
    return NO;
  }

  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-battery-session.callbacks", DISPATCH_QUEUE_SERIAL);
  NSMutableArray<NSNumber *> *events = [NSMutableArray array];
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)frame;
    (void)audioSamples;
    (void)audioCapacity;
    (void)inputButtons;
    @synchronized(events) {
      [events addObject:@((NSUInteger)event)];
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer];
  const BOOL rootConfigured = session != nil &&
      [session setBatterySaveRootURLForTesting:rootURL];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL openCompleted = rootConfigured &&
      selected_open_attempt(session, path, &opened, &errorCode);
  const NSUInteger importIndex =
      dmg_battery_event_index(events, LFHostSessionEventBatteryImportFinished);
  const NSUInteger advanceIndex =
      dmg_battery_event_index(events, LFHostSessionEventCoreAdvanceStarted);

  dispatch_semaphore_t copied = dispatch_semaphore_create(0);
  __block NSData *livePayload = nil;
  __block NSString *liveMediaIdentity = nil;
  __block NSUInteger liveExtent = 0U;
  if (openCompleted && opened && errorCode == 0) {
    [session copyBatteryMediaForTestingWithCompletion:
        ^(NSData *payload, NSString *mediaIdentity, NSUInteger mediaExtent) {
          livePayload = [payload copy];
          liveMediaIdentity = [mediaIdentity copy];
          liveExtent = mediaExtent;
          dispatch_semaphore_signal(copied);
        }];
  }
  const BOOL copiedLive = openCompleted && opened && errorCode == 0 &&
      dispatch_semaphore_wait(
          copied,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) == 0;
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const NSUInteger exportIndex =
      dmg_battery_event_index(events, LFHostSessionEventBatteryExportFinished);
  const NSUInteger destroyIndex =
      dmg_battery_event_index(events, LFHostSessionEventInstanceDestroyed);
  NSData *savedPayload = [store readPayloadForIdentity:identity error:&error];
  const BOOL valid = openCompleted && opened && errorCode == 0 &&
      session.selectedProfileKind == LFHostProfileKindDMG &&
      importIndex != NSNotFound && advanceIndex != NSNotFound &&
      importIndex < advanceIndex && copiedLive &&
      [liveMediaIdentity isEqualToString:LFHostBatterySaveMediaIdentity] &&
      liveExtent == LFHostBatterySaveDMGExtent &&
      livePayload.length == LFHostBatterySaveDMGExtent && stopped &&
      exportIndex != NSNotFound && destroyIndex != NSNotFound &&
      exportIndex < destroyIndex && savedPayload != nil && error == nil &&
      [savedPayload isEqualToData:livePayload];
  BOOL refusalValid = NO;
  if (valid) {
    NSURL *recordURL = [rootURL URLByAppendingPathComponent:
        [identity.fileKey stringByAppendingPathExtension:@"lfsave"]
                                                   isDirectory:NO];
    NSData *committedRecord = [NSData dataWithContentsOfURL:recordURL
                                                     options:0U
                                                       error:&error];
    NSMutableData *tamperedRecord = [committedRecord mutableCopy];
    if (tamperedRecord.length > 80U) {
      ((uint8_t *)tamperedRecord.mutableBytes)[80U] ^= UINT8_C(1);
    }
    const BOOL tamperedWrite = committedRecord != nil && error == nil &&
        [tamperedRecord writeToURL:recordURL
                           options:NSDataWritingAtomic
                             error:&error] && error == nil;
    NSMutableArray<NSNumber *> *refusalEvents = [NSMutableArray array];
    __block NSUInteger outcomeCount = 0U;
    __block LFHostBatterySaveOutcome observedOutcome = 0U;
    LFHostSessionObserver refusalObserver = ^(LFHostSessionEvent event,
                                             LFHostFrame *frame,
                                             NSData *audioSamples,
                                             NSUInteger audioCapacity,
                                             uint32_t inputButtons) {
      (void)frame;
      (void)audioSamples;
      (void)audioCapacity;
      (void)inputButtons;
      @synchronized(refusalEvents) {
        [refusalEvents addObject:@((NSUInteger)event)];
      }
    };
    LFHostSession *refusalSession = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
          callbackQueue:callbackQueue
                  clock:nil
               observer:refusalObserver];
    if (tamperedWrite && refusalSession != nil &&
        [refusalSession setBatterySaveRootURLForTesting:rootURL]) {
      [refusalSession setBatterySaveOutcomeHandler:
          ^(LFHostBatterySaveOutcome outcome, NSError *outcomeError) {
            (void)outcomeError;
            ++outcomeCount;
            observedOutcome = outcome;
          }];
    }
    BOOL refusalOpened = NO;
    NSInteger refusalErrorCode = 0;
    const BOOL refusalOpenCompleted = tamperedWrite &&
        selected_open_attempt(refusalSession, path, &refusalOpened,
                              &refusalErrorCode);
    dispatch_semaphore_t defaultMediaCopied = dispatch_semaphore_create(0);
    __block NSData *defaultMedia = nil;
    __block NSString *defaultMediaIdentity = nil;
    __block NSUInteger defaultMediaExtent = 0U;
    if (refusalOpenCompleted && refusalOpened && refusalErrorCode == 0) {
      [refusalSession copyBatteryMediaForTestingWithCompletion:
          ^(NSData *payload, NSString *mediaIdentity, NSUInteger mediaExtent) {
            defaultMedia = [payload copy];
            defaultMediaIdentity = [mediaIdentity copy];
            defaultMediaExtent = mediaExtent;
            dispatch_semaphore_signal(defaultMediaCopied);
          }];
    }
    const BOOL defaultCopyCompleted = refusalOpenCompleted && refusalOpened &&
        refusalErrorCode == 0 &&
        dispatch_semaphore_wait(
            defaultMediaCopied,
            dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) ==
            0;
    const BOOL refusalStopped =
        stop_metadata_test_session(refusalSession, callbackQueue);
    const NSUInteger refusalImportIndex = dmg_battery_event_index(
        refusalEvents, LFHostSessionEventBatteryImportFinished);
    const NSUInteger refusalAdvanceIndex = dmg_battery_event_index(
        refusalEvents, LFHostSessionEventCoreAdvanceStarted);
    const NSUInteger refusalExportIndex = dmg_battery_event_index(
        refusalEvents, LFHostSessionEventBatteryExportFinished);
    NSData *recordAfterRefusal = [NSData dataWithContentsOfURL:recordURL
                                                        options:0U
                                                          error:&error];
    BOOL defaultGuestStarted = defaultMedia.length == LFHostBatterySaveDMGExtent &&
        [defaultMediaIdentity isEqualToString:LFHostBatterySaveMediaIdentity] &&
        defaultMediaExtent == LFHostBatterySaveDMGExtent;
    if (defaultGuestStarted) {
      const uint8_t *defaultBytes = defaultMedia.bytes;
      defaultGuestStarted = defaultBytes[0] == 0U;
      for (NSUInteger index = 1U; index < defaultMedia.length; ++index) {
        if (defaultBytes[index] != UINT8_C(0xFF)) {
          defaultGuestStarted = NO;
          break;
        }
      }
    }
    refusalValid = refusalOpenCompleted && refusalOpened &&
        refusalErrorCode == 0 && defaultCopyCompleted && refusalStopped &&
        defaultGuestStarted && refusalImportIndex == NSNotFound &&
        refusalAdvanceIndex != NSNotFound && refusalExportIndex == NSNotFound &&
        outcomeCount == 1U &&
        observedOutcome == LFHostBatterySaveOutcomeRejected && error == nil &&
        [recordAfterRefusal isEqualToData:tamperedRecord];
  }
  NSError *cleanupError = nil;
  const BOOL cleaned = [[NSFileManager defaultManager]
      removeItemAtURL:rootURL error:&cleanupError];
  if (!valid || !refusalValid || !cleaned) {
    (void)fprintf(stderr,
                  "host_dmg_battery_session: open=%d/%d import=%lu advance=%lu copy=%d extent=%lu export=%lu destroy=%lu stop=%d refusal=%d readback=%d cleanup=%d\n",
                  openCompleted, opened, (unsigned long)importIndex,
                  (unsigned long)advanceIndex, copiedLive,
                  (unsigned long)liveExtent, (unsigned long)exportIndex,
                  (unsigned long)destroyIndex, stopped, refusalValid,
                  savedPayload != nil, cleaned);
    return NO;
  }
  (void)printf("host_dmg_battery_session: import-before-advance=pass "
               "export-before-destroy=pass extent=8192 readback=pass "
               "refusal=default,no-import,one-warning result=pass\n");
  return YES;
}

static NSData *copy_dmg_battery_media(LFHostSession *session,
                                      NSString **mediaIdentity,
                                      NSUInteger *mediaExtent) {
  dispatch_semaphore_t copied = dispatch_semaphore_create(0);
  __block NSData *payload = nil;
  __block NSString *observedIdentity = nil;
  __block NSUInteger observedExtent = 0U;
  [session copyBatteryMediaForTestingWithCompletion:
      ^(NSData *bytes, NSString *identity, NSUInteger extent) {
        payload = [bytes copy];
        observedIdentity = [identity copy];
        observedExtent = extent;
        dispatch_semaphore_signal(copied);
      }];
  if (dispatch_semaphore_wait(
          copied,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) !=
      0) {
    return nil;
  }
  if (mediaIdentity != NULL) {
    *mediaIdentity = observedIdentity;
  }
  if (mediaExtent != NULL) {
    *mediaExtent = observedExtent;
  }
  return payload;
}

static BOOL dmg_battery_payload_matches_checkpoint(NSData *payload,
                                                    uint8_t checkpoint) {
  if (payload.length != LFHostBatterySaveDMGExtent) {
    return NO;
  }
  const uint8_t *bytes = payload.bytes;
  if (bytes[0] != checkpoint) {
    return NO;
  }
  for (NSUInteger index = 1U; index < payload.length; ++index) {
    if (bytes[index] != UINT8_C(0xFF)) {
      return NO;
    }
  }
  return YES;
}

static BOOL write_dmg_battery_restart_result(NSString *resultPath,
                                             NSString *result) {
  NSError *error = nil;
  return [result writeToFile:resultPath
                  atomically:YES
                    encoding:NSUTF8StringEncoding
                       error:&error] &&
         error == nil;
}

static int run_dmg_battery_restart_stage(NSString *stage,
                                         NSString *fixturePath,
                                         NSString *saveRootPath,
                                         NSString *resultPath) {
  const BOOL firstProcess = [stage isEqualToString:@"first"];
  const BOOL failureProcess = [stage isEqualToString:@"failure"];
  const BOOL restartProcess = [stage isEqualToString:@"restart"];
  if ((!firstProcess && !failureProcess && !restartProcess) ||
      fixturePath.length == 0U || saveRootPath.length == 0U ||
      resultPath.length == 0U) {
    return fail("DMG battery restart arguments");
  }
  NSError *error = nil;
  NSData *contentBytes = [NSData dataWithContentsOfFile:fixturePath
                                                 options:0U
                                                   error:&error];
  NSURL *rootURL = [NSURL fileURLWithPath:saveRootPath isDirectory:YES];
  LFHostBatterySaveIdentity *identity = contentBytes.length == 32768U
      ? [[LFHostBatterySaveIdentity alloc]
            initWithProfileID:@"gabbaboy-dmg-v1"
            configurationID:@"gabbaboy-dmg-default"
            contentBytes:contentBytes
            mediaIdentity:LFHostBatterySaveMediaIdentity
            mediaExtent:LFHostBatterySaveDMGExtent
            error:&error]
      : nil;
  LFHostBatterySaveStore *store = identity != nil
      ? [[LFHostBatterySaveStore alloc] initWithRootURL:rootURL error:&error]
      : nil;
  if (identity == nil || store == nil || error != nil) {
    return fail("DMG battery restart fixture or save store");
  }
  NSURL *recordURL = [rootURL URLByAppendingPathComponent:
      [identity.fileKey stringByAppendingPathExtension:@"lfsave"]
                                                 isDirectory:NO];
  NSData *recordBytesBeforeOpen = [NSData dataWithContentsOfURL:recordURL
                                                         options:0U
                                                           error:&error];
  NSData *recordBeforeOpen = [store readPayloadForIdentity:identity error:&error];
  const BOOL startingRecordIsValid = firstProcess
      ? recordBeforeOpen == nil && error == nil
      : error == nil && recordBytesBeforeOpen != nil &&
            dmg_battery_payload_matches_checkpoint(recordBeforeOpen, 1U);
  if (!startingRecordIsValid) {
    return fail("DMG battery restart starting save record");
  }

  NSObject *clockLock = [[NSObject alloc] init];
  __block uint64_t fakeNow = UINT64_C(3000000000);
  LFHostClock clock = ^uint64_t{
    @synchronized(clockLock) {
      return fakeNow;
    }
  };
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-battery-restart.callbacks", DISPATCH_QUEUE_SERIAL);
  NSMutableArray<NSNumber *> *events = [NSMutableArray array];
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)frame;
    (void)audioSamples;
    (void)audioCapacity;
    (void)inputButtons;
    @synchronized(events) {
      [events addObject:@((NSUInteger)event)];
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:clock
             observer:observer];
  __block NSUInteger outcomeCount = 0U;
  __block LFHostBatterySaveOutcome observedOutcome = 0U;
  if (failureProcess) {
    [session setBatterySaveOutcomeHandler:
        ^(LFHostBatterySaveOutcome outcome, NSError *outcomeError) {
          (void)outcomeError;
          ++outcomeCount;
          observedOutcome = outcome;
        }];
  }
  const BOOL manualTimer = session != nil &&
      [session enableManualTimerDeliveryForTesting];
  const BOOL saveRootConfigured = manualTimer &&
      [session setBatterySaveRootURLForTesting:rootURL];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL openCompleted = saveRootConfigured &&
      selected_open_attempt(session, fixturePath, &opened, &errorCode);
  const NSUInteger expectedCheckpoint = firstProcess ? 1U : 2U;
  NSString *mediaIdentity = nil;
  NSUInteger mediaExtent = 0U;
  NSData *payload = openCompleted && opened && errorCode == 0
      ? copy_dmg_battery_media(session, &mediaIdentity, &mediaExtent)
      : nil;
  const NSUInteger importIndex = dmg_battery_event_index(
      events, LFHostSessionEventBatteryImportFinished);
  const NSUInteger firstAdvanceIndex = dmg_battery_event_index(
      events, LFHostSessionEventCoreAdvanceStarted);
  BOOL checkpointReached =
      [mediaIdentity isEqualToString:LFHostBatterySaveMediaIdentity] &&
      mediaExtent == LFHostBatterySaveDMGExtent && payload.length == mediaExtent &&
      payload.bytes != NULL && ((const uint8_t *)payload.bytes)[0] <=
          expectedCheckpoint;
  if (checkpointReached &&
      ((const uint8_t *)payload.bytes)[0] != expectedCheckpoint) {
    checkpointReached = NO;
  }

  BOOL schedulerStarted = NO;
  if (openCompleted && opened && errorCode == 0 && !checkpointReached) {
    schedulerStarted = start_metadata_test_session(session);
    for (NSUInteger attempt = 0U; schedulerStarted && attempt < 8U &&
                               !checkpointReached;
         ++attempt) {
      uint64_t nextIndex = 0U;
      uint64_t deadline = 0U;
      if (!read_metadata_timing_state(session, &nextIndex, &deadline)) {
        schedulerStarted = NO;
        break;
      }
      @synchronized(clockLock) {
        fakeNow = deadline;
      }
      if (!deliver_metadata_timer(session)) {
        schedulerStarted = NO;
        break;
      }
      payload = copy_dmg_battery_media(session, &mediaIdentity, &mediaExtent);
      if (payload == nil ||
          ![mediaIdentity isEqualToString:LFHostBatterySaveMediaIdentity] ||
          mediaExtent != LFHostBatterySaveDMGExtent ||
          payload.length != LFHostBatterySaveDMGExtent ||
          ((const uint8_t *)payload.bytes)[0] > expectedCheckpoint) {
        schedulerStarted = NO;
        break;
      }
      checkpointReached = dmg_battery_payload_matches_checkpoint(
          payload, (uint8_t)expectedCheckpoint);
    }
  } else {
    schedulerStarted = openCompleted && opened && errorCode == 0;
  }

  if (failureProcess && checkpointReached) {
    [LFHostBatterySaveStore failNextWriteBeforeRenameForTesting];
  }
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const NSUInteger exportIndex = dmg_battery_event_index(
      events, LFHostSessionEventBatteryExportFinished);
  const NSUInteger destroyIndex = dmg_battery_event_index(
      events, LFHostSessionEventInstanceDestroyed);
  NSData *savedPayload = [store readPayloadForIdentity:identity error:&error];
  NSData *recordBytesAfterStop = [NSData dataWithContentsOfURL:recordURL
                                                        options:0U
                                                          error:&error];
  const BOOL importOrder = firstProcess
      ? importIndex == NSNotFound && firstAdvanceIndex != NSNotFound
      : importIndex != NSNotFound && firstAdvanceIndex != NSNotFound &&
            importIndex < firstAdvanceIndex;
  const BOOL saveOutcomeValid = failureProcess
      ? exportIndex == NSNotFound && outcomeCount == 1U &&
            observedOutcome == LFHostBatterySaveOutcomeWriteFailed &&
            [recordBytesAfterStop isEqualToData:recordBytesBeforeOpen] &&
            dmg_battery_payload_matches_checkpoint(savedPayload, 1U)
      : exportIndex != NSNotFound && exportIndex < destroyIndex &&
            dmg_battery_payload_matches_checkpoint(
                savedPayload, (uint8_t)expectedCheckpoint);
  const BOOL passed = openCompleted && opened && errorCode == 0 &&
      session.selectedProfileKind == LFHostProfileKindDMG &&
      schedulerStarted && checkpointReached && importOrder && stopped &&
      destroyIndex != NSNotFound && saveOutcomeValid && error == nil;
  if (!passed) {
    (void)fprintf(stderr,
                  "host_tracer: dmg_battery_restart stage=%s open=%d/%d import=%lu first-advance=%lu checkpoint=%d scheduler=%d export=%lu destroy=%lu stop=%d readback=%d\n",
                  stage.UTF8String, openCompleted, opened,
                  (unsigned long)importIndex,
                  (unsigned long)firstAdvanceIndex, checkpointReached,
                  schedulerStarted, (unsigned long)exportIndex,
                  (unsigned long)destroyIndex, stopped,
                  savedPayload != nil);
    return EXIT_FAILURE;
  }

  NSString *result = failureProcess
      ? [NSString stringWithFormat:
            @"host_tracer: dmg_battery_restart stage=%@ checkpoint=2 import=restored import-before-advance=pass export-before-destroy=failed-preserved shutdown=pass result=pass\n",
            stage]
      : [NSString
            stringWithFormat:
                @"host_tracer: dmg_battery_restart stage=%@ checkpoint=%lu import=%@ import-before-advance=%@ export-before-destroy=pass result=pass\n",
                stage, (unsigned long)expectedCheckpoint,
                firstProcess ? @"default" : @"restored",
                firstProcess ? @"n/a" : @"pass"];
  if (!write_dmg_battery_restart_result(resultPath, result)) {
    return fail("DMG battery restart result file");
  }
  (void)printf("%s", result.UTF8String);
  return EXIT_SUCCESS;
}

static BOOL run_dmg_audio_open(NSString *path) {
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-audio.callbacks", DISPATCH_QUEUE_SERIAL);
  __block NSUInteger frameCount = 0U;
  __block BOOL frameValid = NO;
  __block BOOL pcmValid = NO;
  __block NSUInteger capturedSampleCount = 0U;
  __block NSData *capturedAudio = nil;
  __block LFAudioOutput *manualOutput = nil;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)inputButtons;
    if (event != LFHostSessionEventAdvanceFinished || frame == nil) {
      return;
    }
    ++frameCount;
    if (frame.sequence == 1U && audioSamples != nil && audioCapacity == 1608U) {
      frameValid = dmg_frame_is_valid(frame, NO);
      pcmValid = frame.audioProducedSamples ==
                     LF_GABBABOY_EXPECTED_FIRST_AUDIO_FRAMES * 2U &&
                 audioSamples.length == frame.audioProducedSamples * sizeof(int16_t);
      if (pcmValid) {
        capturedSampleCount = frame.audioProducedSamples;
        capturedAudio = [audioSamples copy];
        const int16_t *samples = (const int16_t *)audioSamples.bytes;
        pcmValid = samples[14U] == LF_GABBABOY_EXPECTED_LEFT_SAMPLE_7 &&
                   samples[15U] == 0;
        for (NSUInteger index = 1U; index < frame.audioProducedSamples;
             index += 2U) {
          pcmValid &= samples[index] == 0;
        }
      }
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer];
  const BOOL factoryConfigured = session != nil &&
      [session configureAudioOutputFactoryBeforeOpen:
          ^LFAudioOutput *(uint32_t channelCount, size_t maximumScalarCapacity) {
            if (channelCount != 2U || maximumScalarCapacity != 1608U) {
              return nil;
            }
            LFAudioOutput *output = [[LFAudioOutput alloc]
                initWithManualRendering:YES
                requirePlaybackEvidence:NO
                lockFreeCheckOverride:nil
                channelCount:channelCount
                maximumScalarCapacity:maximumScalarCapacity];
            if (output == nil || ![output startManualRendering]) {
              (void)[output stop];
              return nil;
            }
            manualOutput = output;
            return output;
          }];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL openCompleted = factoryConfigured &&
      selected_open_attempt(session, path, &opened, &errorCode);
  BOOL renderedPcmValid = NO;
  if (opened && pcmValid && manualOutput != nil && capturedAudio != nil &&
      capturedSampleCount % 2U == 0U) {
    const NSUInteger frameCountToRender = capturedSampleCount / 2U;
    AVAudioPCMBuffer *rendered = [[AVAudioPCMBuffer alloc]
        initWithPCMFormat:manualOutput.engineFormat
             frameCapacity:(AVAudioFrameCount)frameCountToRender];
    NSError *renderError = nil;
    renderedPcmValid = rendered != nil && rendered.floatChannelData != NULL &&
        rendered.floatChannelData[0] != NULL &&
        rendered.floatChannelData[1] != NULL &&
        [manualOutput renderManualFrames:(AVAudioFrameCount)frameCountToRender
                                toBuffer:rendered
                                   error:&renderError] &&
        renderError == nil &&
        rendered.frameLength == (AVAudioFrameCount)frameCountToRender;
    if (renderedPcmValid) {
      const int16_t *samples = (const int16_t *)capturedAudio.bytes;
      for (NSUInteger frame = 0U; frame < frameCountToRender; ++frame) {
        const float expectedLeft = (float)samples[frame * 2U] / 32768.0F;
        const float expectedRight = (float)samples[frame * 2U + 1U] / 32768.0F;
        renderedPcmValid &=
            fabsf(rendered.floatChannelData[0][frame] - expectedLeft) <= 0.000001F &&
            fabsf(rendered.floatChannelData[1][frame] - expectedRight) <= 0.000001F;
      }
    }
  }
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const BOOL valid = openCompleted && opened && errorCode == 0 &&
                     session.selectedProfileKind == LFHostProfileKindDMG &&
                     frameCount == 1U && frameValid && pcmValid &&
                     renderedPcmValid && manualOutput != nil &&
                     manualOutput.channelCount == 2U &&
                     manualOutput.maximumSampleCount == 1608U &&
                     manualOutput.evidence.callbacksQuiescent && stopped;
  if (!valid) {
    (void)fprintf(stderr,
                  "host_dmg_session: audio-diagnostic open=%d opened=%d error=%ld profile=%ld frames=%lu frame=%d pcm=%d rendered=%d stopped=%d\n",
                  openCompleted, opened, (long)errorCode,
                  (long)session.selectedProfileKind, (unsigned long)frameCount,
                  frameValid, pcmValid, renderedPcmValid, stopped);
  }
  return valid;
}

static BOOL run_dmg_audio_metadata_rejection(NSString *path,
                                             BOOL rejectProfileChannels) {
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-audio-metadata.callbacks", DISPATCH_QUEUE_SERIAL);
  __block LFAudioOutput *manualOutput = nil;
  __block BOOL mutationApplied = NO;
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:nil];
  const BOOL factoryConfigured = session != nil &&
      [session configureAudioOutputFactoryBeforeOpen:
          ^LFAudioOutput *(uint32_t channelCount, size_t maximumScalarCapacity) {
            if (channelCount != 2U || maximumScalarCapacity != 1608U) {
              return nil;
            }
            LFAudioOutput *output = [[LFAudioOutput alloc]
                initWithManualRendering:YES
                requirePlaybackEvidence:NO
                lockFreeCheckOverride:nil
                channelCount:channelCount
                maximumScalarCapacity:maximumScalarCapacity];
            if (output == nil || ![output startManualRendering]) {
              (void)[output stop];
              return nil;
            }
            manualOutput = output;
            return output;
          }];
  LFHostSessionProfileMutation profileMutation = nil;
  LFHostSessionResultMutation resultMutation = nil;
  if (rejectProfileChannels) {
    profileMutation = ^(lf_profile *profile) {
      if (profile->audio_channels == 2U) {
        profile->audio_channels = 1U;
        mutationApplied = YES;
      }
    };
  } else {
    resultMutation = ^(lf_run_result *result) {
      if (result->audio_channels == 2U &&
          result->audio_produced_samples > 1U &&
          result->audio_produced_samples % 2U == 0U) {
        --result->audio_produced_samples;
        mutationApplied = YES;
      }
    };
  }
  const BOOL testingConfigured = factoryConfigured &&
      [session configureTestingBeforeOpenWithProfileMutation:profileMutation
                                              resultMutation:resultMutation
                                                contentReader:nil];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL openCompleted = testingConfigured &&
      selected_open_attempt(session, path, &opened, &errorCode);
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const BOOL rejected = openCompleted && !opened &&
      errorCode == (rejectProfileChannels ? LFHostSessionErrorProfile
                                          : LFHostSessionErrorAdvance) &&
      mutationApplied && stopped &&
      (rejectProfileChannels ? manualOutput == nil
                             : manualOutput != nil &&
                                   manualOutput.evidence.callbacksQuiescent &&
                                   manualOutput.evidence.outstandingBuffers == 0U &&
                                   manualOutput.evidence.pendingCallbacks == 0U);
  if (!rejected) {
    (void)fprintf(stderr,
                  "host_dmg_session: audio-metadata-rejection profile=%d configured=%d completed=%d opened=%d error=%ld mutated=%d output=%d stopped=%d\n",
                  rejectProfileChannels, testingConfigured, openCompleted,
                  opened, (long)errorCode, mutationApplied,
                  manualOutput != nil, stopped);
  }
  return rejected;
}

static BOOL run_selected_a78_open(NSString *path) {
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.selected-a78.callbacks", DISPATCH_QUEUE_SERIAL);
  __block NSUInteger frameCount = 0U;
  __block BOOL frameValid = NO;
  __block BOOL pcmValid = NO;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)inputButtons;
    if (event != LFHostSessionEventAdvanceFinished || frame == nil) {
      return;
    }
    ++frameCount;
    if (frame.sequence == 1U && audioSamples != nil && audioCapacity == 801U) {
      frameValid = frame.rawIndices.length == 320U * 242U &&
                   frame.displaySurface.width == 320U &&
                   frame.displaySurface.height == 242U &&
                   lf_muhtari_oracle_first_image(frame.rawIndices.bytes, 320U,
                                                  UINT8_C(0x11)) != 0;
      pcmValid = frame.audioProducedSamples == LF_MUHTARI_ORACLE_FIRST_FRAME_SAMPLES &&
                 pcm_matches(audioSamples, frame.audioProducedSamples, 0U);
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer];
  [session setInputButtons:UINT32_C(1)];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL openCompleted = session != nil &&
      selected_open_attempt(session, path, &opened, &errorCode);
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const BOOL valid = openCompleted && opened && errorCode == 0 &&
                     session.selectedProfileKind == LFHostProfileKindA78 &&
                     frameCount == 1U && frameValid && pcmValid && stopped;
  if (!valid) {
    (void)fprintf(stderr,
                  "host_dmg_session: a78-diagnostic open=%d opened=%d error=%ld profile=%ld frames=%lu frame=%d pcm=%d stopped=%d\n",
                  openCompleted, opened, (long)errorCode,
                  (long)session.selectedProfileKind, (unsigned long)frameCount,
                  frameValid, pcmValid, stopped);
  }
  return valid;
}

static BOOL run_dmg_stop_wake(NSString *path) {
  NSObject *clockLock = [[NSObject alloc] init];
  __block uint64_t clockOffset = 0U;
  const uint64_t clockOrigin = monotonic_nanoseconds();
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-stop.callbacks", DISPATCH_QUEUE_SERIAL);
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  LFCountingAudioOutput *audio = [[LFCountingAudioOutput alloc]
      initWithTrace:trace channelCount:2U maximumSampleCount:1608U];
  __block NSUInteger frameCount = 0U;
  __block NSUInteger stopWaitCount = 0U;
  __block BOOL baseFrameValid = YES;
  __block BOOL resumedFrameValid = NO;
  __block BOOL waitObserverHadNoOutput = YES;
  __block BOOL sawWaitWithHeldInput = NO;
  __block NSData *lastFrameBytes = nil;
  __block uint64_t lastFrameSequence = 0U;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    if (event != LFHostSessionEventAdvanceFinished) {
      return;
    }
    if (frame == nil) {
      ++stopWaitCount;
      waitObserverHadNoOutput &= audioSamples == nil && audioCapacity == 1608U;
      sawWaitWithHeldInput |= inputButtons == UINT32_C(1);
      return;
    }
    ++frameCount;
    lastFrameBytes = [frame.rawIndices copy];
    lastFrameSequence = frame.sequence;
    if (stopWaitCount == 0U) {
      baseFrameValid &= dmg_frame_is_valid(frame, NO);
    } else {
      resumedFrameValid |= dmg_frame_is_valid(frame, YES);
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:^uint64_t {
                  @synchronized(clockLock) {
                    return clockOrigin + clockOffset;
                  }
                }
             observer:observer
      outputAllocator:nil
          audioOutput:audio];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL manualTimerEnabled =
      session != nil && [session enableManualTimerDeliveryForTesting];
  const BOOL configured = manualTimerEnabled &&
      [session configureTestingBeforeOpenWithProfileMutation:nil
                                              resultMutation:nil
                                                contentReader:nil];
  if (session == nil || audio == nil || !manualTimerEnabled || !configured) {
    (void)fprintf(stderr,
                  "host_dmg_session: stop-diagnostic stage=configure session=%d audio=%d manual-timer=%d configured=%d %s\n",
                  session != nil, audio != nil, manualTimerEnabled,
                  configured, trace.diagnostic.UTF8String);
    (void)stop_metadata_test_session(session, callbackQueue);
    return NO;
  }
  [session setInputButtons:UINT32_C(1)];
  const BOOL openCompleted =
      selected_open_attempt(session, path, &opened, &errorCode);
  const BOOL started = openCompleted && opened && errorCode == 0 &&
      session.selectedProfileKind == LFHostProfileKindDMG &&
      start_metadata_test_session(session);
  if (!started) {
    (void)fprintf(stderr,
                  "host_dmg_session: stop-diagnostic stage=open completed=%d opened=%d error=%ld profile=%ld %s\n",
                  openCompleted, opened, (long)errorCode,
                  (long)session.selectedProfileKind,
                  trace.diagnostic.UTF8String);
    (void)stop_metadata_test_session(session, callbackQueue);
    return NO;
  }

  lf_run_result result = {.struct_size = sizeof(result)};
  BOOL observedStopWait = NO;
  for (NSUInteger attempt = 0U; attempt < 8U; ++attempt) {
    if (!advance_metadata_test_session(session, &result)) {
      (void)fprintf(stderr,
                    "host_dmg_session: stop-diagnostic stage=advance attempt=%lu result=%lu/%lu/%lu reason=%d sampled=0x%08X %s\n",
                    (unsigned long)attempt,
                    (unsigned long)result.requested_units,
                    (unsigned long)result.actual_units,
                    (unsigned long)result.cumulative_units,
                    (int)result.stop_reason, result.sampled_buttons,
                    trace.diagnostic.UTF8String);
      (void)stop_metadata_test_session(session, callbackQueue);
      return NO;
    }
    if (result.actual_units == 0U) {
      observedStopWait = result.requested_units == 1U &&
                         result.overshoot_units == 0U &&
                         result.sampled_buttons == 0U &&
                         result.stop_reason == LF_STOP_CORE_HALTED &&
                         result.video_valid == 0U && result.audio_valid == 0U &&
                         result.video_extent_bytes == 0U &&
                         result.audio_produced_samples == 0U &&
                         result.cumulative_units == frameCount &&
                         result.time_unit == LF_TIME_FRAME &&
                         result.video_format == LF_VIDEO_INDEX8 &&
                         result.video_width == 160U &&
                         result.video_height == 144U &&
                         result.video_stride_bytes == 160U &&
                         result.audio_encoding == LF_AUDIO_S16_NATIVE &&
                         result.audio_layout == LF_AUDIO_INTERLEAVED &&
                         result.audio_rate_numerator == 48000U &&
                         result.audio_rate_denominator == 1U &&
                         result.audio_channels == 2U &&
                         result.core_ticks_valid == 0U &&
                         result.cumulative_core_ticks == 0U;
      break;
    }
    if (result.actual_units != 1U || result.video_valid != 1U ||
        result.audio_valid != 1U || result.sampled_buttons != UINT32_C(1) ||
        (result.stop_reason != LF_STOP_BUDGET_REACHED &&
         result.stop_reason != LF_STOP_CORE_HALTED)) {
      (void)fprintf(stderr,
                    "host_dmg_session: stop-diagnostic stage=completed-result attempt=%lu requested=%lu actual=%lu cumulative=%lu reason=%d sampled=0x%08X video=%d audio=%d %s\n",
                    (unsigned long)attempt,
                    (unsigned long)result.requested_units,
                    (unsigned long)result.actual_units,
                    (unsigned long)result.cumulative_units,
                    (int)result.stop_reason, result.sampled_buttons,
                    result.video_valid, result.audio_valid,
                    trace.diagnostic.UTF8String);
      (void)stop_metadata_test_session(session, callbackQueue);
      return NO;
    }
  }

  const NSUInteger framesAtWait = frameCount;
  const NSUInteger schedulesAtWait = [trace count:@"audio.schedule"];
  NSData *const frameBytesAtWait = [lastFrameBytes copy];
  const uint64_t sequenceAtWait = lastFrameSequence;
  uint64_t nextIndex = 0U;
  uint64_t deadline = 0U;
  const BOOL timerReady = read_metadata_timing_state(session, &nextIndex,
                                                      &deadline);
  if (timerReady) {
    @synchronized(clockLock) {
      clockOffset = deadline - clockOrigin;
    }
  }
  const NSUInteger framesBeforeWaitTimer = frameCount;
  const BOOL timerWaitCompleted = timerReady && deliver_metadata_timer(session);
  uint64_t nextAfterWait = 0U;
  uint64_t releaseDeadline = 0U;
  const BOOL schedulerAdvanced =
      read_metadata_timing_state(session, &nextAfterWait, &releaseDeadline) &&
      nextAfterWait == nextIndex + 1U && frameCount == framesBeforeWaitTimer &&
      stopWaitCount > 0U && [trace count:@"audio.schedule"] == schedulesAtWait;

  if (timerWaitCompleted) {
    [session setInputButtons:0U];
    @synchronized(clockLock) {
      clockOffset = releaseDeadline - clockOrigin;
    }
  }
  const BOOL timerReleaseCompleted = timerWaitCompleted &&
                                     deliver_metadata_timer(session);
  uint64_t nextAfterRelease = 0U;
  uint64_t wakeDeadline = 0U;
  const BOOL frameContentsPreserved =
      frameBytesAtWait == nil
          ? lastFrameBytes == nil
          : [lastFrameBytes isEqualToData:frameBytesAtWait];
  const BOOL releaseWaitPreserved =
      read_metadata_timing_state(session, &nextAfterRelease, &wakeDeadline) &&
      nextAfterRelease == nextAfterWait + 1U && frameCount == framesAtWait &&
      [trace count:@"audio.schedule"] == schedulesAtWait &&
      lastFrameSequence == sequenceAtWait &&
      frameContentsPreserved;
  const NSUInteger framesBeforeWake = frameCount;
  [session setInputButtons:UINT32_C(1)];
  if (timerReleaseCompleted) {
    @synchronized(clockLock) {
      clockOffset = wakeDeadline - clockOrigin;
    }
  }
  const BOOL timerWakeCompleted = timerReleaseCompleted &&
                                  deliver_metadata_timer(session);
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const BOOL passed = observedStopWait && baseFrameValid && schedulerAdvanced &&
                      sawWaitWithHeldInput && waitObserverHadNoOutput &&
                      framesAtWait == result.cumulative_units &&
                      releaseWaitPreserved && timerReleaseCompleted &&
                      timerWakeCompleted && frameCount > framesBeforeWake &&
                      resumedFrameValid &&
                      [trace count:@"audio.schedule"] > schedulesAtWait &&
                      stopped;
  if (!passed) {
    (void)fprintf(stderr,
                  "host_dmg_session: stop-diagnostic initial=%d base=%d held-wait=%d nil-output=%d timer-ready=%d timer-wait=%d scheduler-advanced=%d release-wait=%d wake-timer=%d frames-at-wait=%lu frames-before=%lu frames-after=%lu schedules=%lu/%lu resumed=%d stopped=%d index=%llu next=%llu\n",
                  observedStopWait, baseFrameValid, timerReady,
                  sawWaitWithHeldInput, waitObserverHadNoOutput,
                  timerWaitCompleted, schedulerAdvanced,
                  releaseWaitPreserved, timerWakeCompleted,
                  (unsigned long)framesAtWait,
                  (unsigned long)framesBeforeWake, (unsigned long)frameCount,
                  (unsigned long)[trace count:@"audio.schedule"],
                  (unsigned long)schedulesAtWait, resumedFrameValid, stopped,
                  (unsigned long long)nextIndex,
                  (unsigned long long)nextAfterRelease);
  }
  return passed;
}

static int run_dmg_profile_session(const char *batteryArgument,
                                   const char *stopArgument,
                                   const char *cgbArgument,
                                   const char *a78Argument,
                                   const char *audioArgument) {
  if (batteryArgument == NULL || batteryArgument[0] == '\0' ||
      stopArgument == NULL || stopArgument[0] == '\0' ||
      cgbArgument == NULL || cgbArgument[0] == '\0' ||
      a78Argument == NULL || a78Argument[0] == '\0' ||
      audioArgument == NULL || audioArgument[0] == '\0') {
    return fail("DMG fixture arguments");
  }
  NSString *batteryPath = [NSString stringWithUTF8String:batteryArgument];
  NSString *stopPath = [NSString stringWithUTF8String:stopArgument];
  NSString *cgbPath = [NSString stringWithUTF8String:cgbArgument];
  NSString *a78Path = [NSString stringWithUTF8String:a78Argument];
  NSString *audioPath = [NSString stringWithUTF8String:audioArgument];
  const BOOL a78Opened = run_selected_a78_open(a78Path);
  const BOOL batteryOpened = run_dmg_battery_open(batteryPath, NULL);
  const BOOL audioOpened = run_dmg_audio_open(audioPath);
  NSString *extensionPath = [NSTemporaryDirectory()
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@"libfuturo-dmg-extension-%@.a78",
                                     NSUUID.UUID.UUIDString]];
  NSError *copyError = nil;
  const BOOL copied = [[NSFileManager defaultManager]
      copyItemAtPath:audioPath toPath:extensionPath error:&copyError];
  const BOOL extensionOpened = copied && run_dmg_audio_open(extensionPath);
  if (copied) {
    (void)[[NSFileManager defaultManager] removeItemAtPath:extensionPath
                                                    error:nil];
  }

  const BOOL stopWake = run_dmg_stop_wake(stopPath);
  const BOOL completedHaltFrameControl =
      run_dmg_result_boundary_control(
          audioPath, LFDMGResultBoundaryControlCompletedHalt);
  const BOOL rejectedCompletedStopReason =
      run_dmg_result_boundary_control(
          audioPath, LFDMGResultBoundaryControlRejectedStopReason);
  const BOOL unknownCompletedStopReason =
      run_dmg_result_boundary_control(
          audioPath, LFDMGResultBoundaryControlUnknownStopReason);
  const BOOL mismatchedSampledButtonsRejected =
      run_dmg_result_boundary_control(
          audioPath,
          LFDMGResultBoundaryControlMismatchedSampledButtons);
  const BOOL mismatchedStopWaitSampledButtonsRejected =
      run_dmg_stop_wait_boundary_control(stopPath);
  const BOOL invalidVideoRejected = run_dmg_invalid_video_control(audioPath);
  const BOOL stopResultsPassed =
      stopWake && completedHaltFrameControl && rejectedCompletedStopReason &&
      unknownCompletedStopReason && mismatchedSampledButtonsRejected &&
      mismatchedStopWaitSampledButtonsRejected && invalidVideoRejected;
  if (!stopResultsPassed) {
    (void)fprintf(stderr,
                  "host_dmg_session: stop-controls wake=%d completed-halt=%d rejected-stop=%d unknown-stop=%d sampled-frame=%d sampled-wait=%d invalid-video=%d\n",
                  stopWake, completedHaltFrameControl,
                  rejectedCompletedStopReason, unknownCompletedStopReason,
                  mismatchedSampledButtonsRejected,
                  mismatchedStopWaitSampledButtonsRejected,
                  invalidVideoRejected);
  }
  const BOOL wrongChannelsRejected =
      run_dmg_audio_metadata_rejection(audioPath, YES);
  const BOOL oddSampleCountRejected =
      run_dmg_audio_metadata_rejection(audioPath, NO);

  dispatch_queue_t refusalQueue = dispatch_queue_create(
      "org.libfuturo.host.dmg-refusal.callbacks", DISPATCH_QUEUE_SERIAL);
  LFMetadataTrace *cgbTrace = [[LFMetadataTrace alloc] init];
  LFHostSession *cgbSession = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:refusalQueue
                clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *audioSamples, NSUInteger audioCapacity,
                        uint32_t inputButtons) {
               (void)frame;
               (void)audioSamples;
               (void)audioCapacity;
               (void)inputButtons;
               [cgbTrace record:host_event_name(event)];
             }];
  BOOL cgbOpened = NO;
  NSInteger cgbErrorCode = 0;
  const BOOL cgbRefused = cgbSession != nil &&
      selected_open_attempt(cgbSession, cgbPath, &cgbOpened, &cgbErrorCode) &&
      !cgbOpened && cgbErrorCode == LFHostSessionErrorUnsupportedCGB &&
      [cgbTrace count:@"host.instance.created"] == 0U &&
      stop_metadata_test_session(cgbSession, refusalQueue);

  NSString *badHeaderPath = [NSTemporaryDirectory()
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@"libfuturo-dmg-malformed-%@.gb",
                                     NSUUID.UUID.UUIDString]];
  NSMutableData *badHeader = [NSMutableData dataWithLength:32768U];
  ((uint8_t *)badHeader.mutableBytes)[0x148U] = 0U;
  ((uint8_t *)badHeader.mutableBytes)[0x14DU] = 1U;
  const BOOL badHeaderWritten = [badHeader writeToFile:badHeaderPath
                                               atomically:YES];
  LFMetadataTrace *malformedTrace = [[LFMetadataTrace alloc] init];
  LFHostSession *malformedSession = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:refusalQueue
                clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *audioSamples, NSUInteger audioCapacity,
                        uint32_t inputButtons) {
               (void)frame;
               (void)audioSamples;
               (void)audioCapacity;
               (void)inputButtons;
               [malformedTrace record:host_event_name(event)];
             }];
  BOOL malformedOpened = NO;
  NSInteger malformedErrorCode = 0;
  const BOOL malformedRefused = badHeaderWritten && malformedSession != nil &&
      selected_open_attempt(malformedSession, badHeaderPath, &malformedOpened,
                            &malformedErrorCode) && !malformedOpened &&
      malformedErrorCode == LFHostSessionErrorLoad &&
      [malformedTrace count:@"host.instance.created"] == 0U &&
      stop_metadata_test_session(malformedSession, refusalQueue);
  (void)[[NSFileManager defaultManager] removeItemAtPath:badHeaderPath
                                                  error:nil];

  const BOOL passed = a78Opened && batteryOpened && audioOpened &&
                      extensionOpened && stopResultsPassed &&
                      cgbRefused && malformedRefused &&
                      wrongChannelsRejected && oddSampleCountRejected;
  (void)copyError;
  (void)printf("host_dmg_session: profiles=muhtari-ntsc-v1,gabbaboy-dmg-v1 a78=%s battery=%s dmg=%s extension=%s stop=%s cgb=%s malformed=%s metadata=%s result=%s\n",
               a78Opened ? "pass" : "fail",
               batteryOpened ? "pass" : "fail",
               audioOpened ? "pass" : "fail",
               extensionOpened ? "pass" : "fail",
               stopResultsPassed ? "pass" : "fail",
               cgbRefused ? "pass" : "fail",
               malformedRefused ? "pass" : "fail",
               wrongChannelsRejected && oddSampleCountRejected
                   ? "channels,odd-samples-rejected"
                   : "fail",
               passed ? "pass" : "fail");
  return passed ? EXIT_SUCCESS : EXIT_FAILURE;
}
#endif

static BOOL pal_input_mask_reaches_public_api(NSString *fixturePath) {
  dispatch_queue_t callbackQueue =
      dispatch_queue_create("org.libfuturo.host.pal-input.callbacks",
                            DISPATCH_QUEUE_SERIAL);
  __block NSUInteger sampledCount = 0U;
  __block uint32_t sampledButtons = 0U;
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)frame;
    (void)audioSamples;
    (void)audioCapacity;
    if (event == LFHostSessionEventInputSampled) {
      ++sampledCount;
      sampledButtons = inputButtons;
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer];
  [session setInputButtons:UINT32_C(0x0001F3F3)];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  const BOOL completed = session != nil &&
      pal_open_attempt(session, fixturePath, &opened, &errorCode);
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  return completed && opened && errorCode == 0 && sampledCount == 1U &&
         sampledButtons == UINT32_C(0x0000F1F1) && stopped;
}

static int run_pal_profile_lifecycle_test(const char *fixtureArgument) {
  if (fixtureArgument == NULL || fixtureArgument[0] == '\0') {
    return fail("PAL fixture argument");
  }
  NSString *fixturePath = [NSString stringWithUTF8String:fixtureArgument];
  dispatch_queue_t callbackQueue =
      dispatch_queue_create("org.libfuturo.host.pal-test.callbacks",
                            DISPATCH_QUEUE_SERIAL);
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  __block BOOL profileValid = NO;
  __block BOOL frameValid = YES;
  LFHostSessionProfileMutation profileMutation = ^(lf_profile *profile) {
    profileValid = pal_session_profile_matches(profile);
  };
  LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                     LFHostFrame *frame,
                                     NSData *audioSamples,
                                     NSUInteger audioCapacity,
                                     uint32_t inputButtons) {
    (void)inputButtons;
    [trace record:host_event_name(event)];
    if (event == LFHostSessionEventAdvanceFinished) {
      if (frame == nil || audioSamples == nil || audioCapacity != 962U ||
          frame.audioProducedSamples > 962U ||
          frame.rawIndices.length !=
              (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH *
                  (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT ||
          frame.displaySurface.width !=
              (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH ||
          frame.displaySurface.height !=
              (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT ||
          frame.displaySurface.rgbaBytes.length !=
              (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH *
                  (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT * 4U) {
        frameValid = NO;
        return;
      }
      const uint8_t *indices = frame.rawIndices.bytes;
      const NSUInteger width =
          (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_WIDTH;
      const NSUInteger height =
          (NSUInteger)LF_MUHTARI_PAL_ORACLE_VIDEO_HEIGHT;
      const NSUInteger rows[] = {0U, height / 2U, height - 1U};
      const NSUInteger columns[] = {0U, width / 2U, width - 1U};
      for (NSUInteger i = 0U; i < 3U; ++i) {
        if (indices[rows[i] * width + columns[i]] !=
            LF_MUHTARI_PAL_ORACLE_BACKGROUND) {
          frameValid = NO;
        }
      }
    }
  };
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        (void)frame;
      }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  if (session == nil ||
      !pal_open_attempt(session, @"", &opened, &errorCode) || opened ||
      errorCode != LFHostSessionErrorInvalidRequest ||
      ![session configureTestingBeforeOpenWithProfileMutation:profileMutation
                                              resultMutation:nil
                                                contentReader:nil] ||
      !pal_open_attempt(session, fixturePath, &opened, &errorCode) || !opened ||
      !profileValid || !frameValid ||
      [trace count:@"host.instance.created"] != 1U ||
      [trace count:@"host.advance.started"] != 1U ||
      !stop_metadata_test_session(session, callbackQueue) ||
      [trace count:@"host.instance.destroyed"] != 1U ||
      [trace count:@"host.buffers.released"] != 1U) {
    (void)fprintf(stderr, "host_pal_session: positive lifecycle %s\n",
                  trace.diagnostic.UTF8String);
    return EXIT_FAILURE;
  }

  LFMetadataTrace *replacementTrace = [[LFMetadataTrace alloc] init];
  LFHostSession *replacementSession = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *audioSamples, NSUInteger audioCapacity,
                        uint32_t inputButtons) {
               (void)frame; (void)audioSamples; (void)audioCapacity;
               (void)inputButtons;
               [replacementTrace record:host_event_name(event)];
             }];
  if (replacementSession == nil ||
      !pal_open_attempt(replacementSession, fixturePath, &opened, &errorCode) ||
      !opened || !stop_metadata_test_session(replacementSession, callbackQueue) ||
      [replacementTrace count:@"host.instance.created"] != 1U ||
      [replacementTrace count:@"host.instance.destroyed"] != 1U ||
      [replacementTrace count:@"host.buffers.released"] != 1U) {
    (void)fprintf(stderr, "host_pal_session: replacement lifecycle %s\n",
                  replacementTrace.diagnostic.UTF8String);
    return EXIT_FAILURE;
  }

  NSString *invalidPath = [NSTemporaryDirectory()
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@"libfuturo-pal-invalid-%@.a78",
                                     NSUUID.UUID.UUIDString]];
  NSData *invalidContent = [NSData dataWithBytes:"not-a-valid-a78" length:15U];
  if (![invalidContent writeToFile:invalidPath atomically:YES]) {
    return fail("PAL invalid-load fixture creation");
  }
  LFMetadataTrace *loadTrace = [[LFMetadataTrace alloc] init];
  LFHostSession *loadFailure = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *audioSamples, NSUInteger audioCapacity,
                        uint32_t inputButtons) {
               (void)frame; (void)audioSamples; (void)audioCapacity;
               (void)inputButtons;
               [loadTrace record:host_event_name(event)];
             }];
  const BOOL loadFailed =
      loadFailure != nil &&
      pal_open_attempt(loadFailure, invalidPath, &opened, &errorCode) &&
      !opened && errorCode == LFHostSessionErrorLoad &&
      /* Content that cannot match the selected profile is refused before any
         core instance exists. */
      [loadTrace count:@"host.instance.created"] == 0U &&
      [loadTrace count:@"host.instance.destroyed"] == 0U &&
      [loadTrace count:@"host.advance.started"] == 0U &&
      [loadTrace count:@"host.buffers.released"] == 1U;
  NSError *removeError = nil;
  const BOOL invalidFixtureRemoved =
      [[NSFileManager defaultManager] removeItemAtPath:invalidPath
                                                 error:&removeError];
  if (!loadFailed || !invalidFixtureRemoved) {
    (void)fprintf(stderr, "host_pal_session: load failure %s\n",
                  loadTrace.diagnostic.UTF8String);
    return EXIT_FAILURE;
  }

  LFMetadataTrace *refusalTrace = [[LFMetadataTrace alloc] init];
  LFHostSessionProfileMutation refusalMutation = ^(lf_profile *profile) {
    if (pal_session_profile_matches(profile)) {
      profile->frame_rate_denominator += 1U;
    }
  };
  LFHostSession *refusedSession = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *audioSamples, NSUInteger audioCapacity,
                        uint32_t inputButtons) {
               (void)frame; (void)audioSamples; (void)audioCapacity;
               (void)inputButtons;
               [refusalTrace record:host_event_name(event)];
             }];
  if (refusedSession == nil ||
      ![refusedSession configureTestingBeforeOpenWithProfileMutation:refusalMutation
                                                      resultMutation:nil
                                                        contentReader:nil] ||
      !pal_open_attempt(refusedSession, fixturePath, &opened, &errorCode) ||
      opened || errorCode != LFHostSessionErrorProfile ||
      [refusalTrace count:@"host.instance.created"] != 0U ||
      [refusalTrace count:@"host.advance.started"] != 0U ||
      [refusalTrace count:@"host.buffers.released"] != 1U) {
    (void)fprintf(stderr, "host_pal_session: profile refusal %s\n",
                  refusalTrace.diagnostic.UTF8String);
    return EXIT_FAILURE;
  }

  LFMetadataTrace *advanceTrace = [[LFMetadataTrace alloc] init];
  LFHostSessionResultMutation rejectFirstAdvance = ^(lf_run_result *result) {
    result->actual_units = 0U;
  };
  LFHostSession *advanceFailure = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *audioSamples, NSUInteger audioCapacity,
                        uint32_t inputButtons) {
               (void)frame; (void)audioSamples; (void)audioCapacity;
               (void)inputButtons;
               [advanceTrace record:host_event_name(event)];
             }];
  if (advanceFailure == nil ||
      ![advanceFailure configureTestingBeforeOpenWithProfileMutation:nil
                                                      resultMutation:rejectFirstAdvance
                                                        contentReader:nil] ||
      !pal_open_attempt(advanceFailure, fixturePath, &opened, &errorCode) ||
      opened || errorCode != LFHostSessionErrorAdvance ||
      [advanceTrace count:@"host.instance.created"] != 1U ||
      [advanceTrace count:@"host.instance.destroyed"] != 1U ||
      [advanceTrace count:@"host.buffers.released"] != 1U ||
      [advanceTrace count:@"host.frame.invalidation.scheduled"] != 0U) {
    (void)fprintf(stderr, "host_pal_session: advance failure %s\n",
                  advanceTrace.diagnostic.UTF8String);
    return EXIT_FAILURE;
  }

  if (!pal_input_mask_reaches_public_api(fixturePath)) {
    return fail("PAL supported input mask reaches lf_set_input without Button 2 or Reset");
  }

  (void)printf("host_pal_session: profile=muhtari-pal-v1 "
               "configuration=muhtari-pal-joystick-default geometry=320x292 "
               "cadence=3546894/71051 "
               "lifecycle=cleanup-once,reopen=pass "
               "input=0xF1F1 unsupported=filtered result=pass\n");
  return EXIT_SUCCESS;
}

#if defined(LF_HOST_EXPERIMENTAL_NES) && defined(LF_HOST_DUAL_PROFILE)
static BOOL nes_profile_matches_exact_release(const lf_profile *profile) {
  return profile != NULL && profile->struct_size == sizeof(*profile) &&
      profile->profile_id != NULL &&
      strcmp(profile->profile_id, "nesturbator-ntsc-v1") == 0 &&
      profile->core_id != NULL && strcmp(profile->core_id, "nesturbator") == 0 &&
      profile->build_id != NULL && strcmp(profile->build_id,
          "nesturbator-08333b81439d586cb9ca24863fcd955123831d1f") == 0 &&
      profile->effective_configuration_id != NULL &&
      strcmp(profile->effective_configuration_id, "nesturbator-default") == 0 &&
      profile->api_revision == 1U && profile->behavior_revision == 26U &&
      profile->input_mask == UINT32_C(0x0000FFFF) &&
      profile->max_work_units == 1U && profile->max_guest_units == UINT32_MAX &&
      profile->atomic_quantum_units == 1U && profile->max_overshoot_units == 0U &&
      profile->time_unit == LF_TIME_FRAME &&
      profile->input_sampling == LF_INPUT_AT_ADVANCE_START &&
      profile->video_format == LF_VIDEO_RGB24 &&
      profile->video_width == 256U && profile->video_height == 240U &&
      profile->video_bytes_per_pixel == 3U &&
      profile->min_video_stride_bytes == 768U &&
      profile->audio_encoding == LF_AUDIO_S16_NATIVE &&
      profile->audio_layout == LF_AUDIO_INTERLEAVED &&
      profile->audio_rate_numerator == 48000U &&
      profile->audio_rate_denominator == 1U && profile->audio_channels == 1U &&
      profile->max_audio_samples_per_call == 799U &&
      profile->media_extent_bytes == 0U &&
      profile->max_content_bytes == (size_t)67108864U &&
      profile->frame_rate_numerator == 0U && profile->frame_rate_denominator == 0U;
}

static BOOL nes_result_is_valid(const lf_run_result *result,
                                uint64_t previousUnits,
                                uint64_t previousTicks) {
  return result != NULL && result->struct_size == sizeof(*result) &&
      result->requested_units == 1U && result->actual_units == 1U &&
      result->overshoot_units == 0U && result->video_valid == 1U &&
      result->audio_valid == 1U && result->core_ticks_valid == 1U &&
      result->cumulative_core_ticks > previousTicks &&
      result->cumulative_units == previousUnits + 1U &&
      result->time_unit == LF_TIME_FRAME &&
      result->core_tick_time_unit == LF_TIME_NES_HALF_MASTER_TICK &&
      result->stop_reason == LF_STOP_BUDGET_REACHED &&
      result->video_format == LF_VIDEO_RGB24 &&
      result->video_width == 256U && result->video_height == 240U &&
      result->video_stride_bytes == 768U &&
      result->video_extent_bytes == (size_t)256U * 240U * 3U &&
      result->audio_encoding == LF_AUDIO_S16_NATIVE &&
      result->audio_layout == LF_AUDIO_INTERLEAVED &&
      result->audio_rate_numerator == 48000U &&
      result->audio_rate_denominator == 1U && result->audio_channels == 1U &&
      (result->audio_produced_samples == 798U ||
       result->audio_produced_samples == 799U);
}

static BOOL nes_rgb_is_uniform(const uint8_t *rgb, size_t extent) {
  if (rgb == NULL || extent != (size_t)256U * 240U * 3U) return NO;
  for (size_t offset = 0U; offset < extent; offset += 3U) {
    if (rgb[offset] != 0xBAU || rgb[offset + 1U] != 0x31U ||
        rgb[offset + 2U] != 0x00U) return NO;
  }
  return YES;
}

static BOOL nes_public_api_oracle(NSString *fixturePath,
                                 LFDisplaySurface **firstSurface,
                                 NSUInteger *firstSamples,
                                 BOOL *neutralObserved) {
  const size_t videoExtent = (size_t)256U * 240U * 3U;
  NSData *content = [NSData dataWithContentsOfFile:fixturePath];
  NSMutableData *video = [NSMutableData dataWithLength:videoExtent];
  NSMutableData *audio = [NSMutableData dataWithLength:799U * sizeof(int16_t)];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_load_request load = {.struct_size = sizeof(load)};
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  uint64_t previousUnits = 0U, previousTicks = 0U;
  BOOL success = NO;
  *firstSurface = nil;
  *firstSamples = 0U;
  *neutralObserved = NO;
  if (content.length != 24592U || video.length != videoExtent ||
      audio.length != 799U * sizeof(int16_t) ||
      lf_get_profile("nesturbator-ntsc-v1", NULL, &profile) != LF_OK ||
      !nes_profile_matches_exact_release(&profile) ||
      lf_create("nesturbator-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL) goto cleanup;
  load.content_data = content.bytes;
  load.content_size_bytes = content.length;
  if (lf_load(instance, &load, &loaded) != LF_OK || loaded.loaded != 1U ||
      loaded.content_size_bytes != content.length ||
      loaded.effective_configuration_id == NULL ||
      strcmp(loaded.effective_configuration_id, "nesturbator-default") != 0) goto cleanup;
  for (uint32_t frame = 0U; frame < 120U; ++frame) {
    lf_input input = {.struct_size = sizeof(input), .buttons = 0U};
    lf_run_request request = {.struct_size = sizeof(request), .work_units = 1U,
        .video_data = video.mutableBytes, .video_capacity_bytes = video.length,
        .video_stride_bytes = 768U, .audio_data = audio.mutableBytes,
        .audio_capacity_samples = 799U};
    lf_run_result result = {.struct_size = sizeof(result)};
    memset(video.mutableBytes, 0xA5, video.length);
    memset(audio.mutableBytes, 0x34, audio.length);
    if (lf_set_input(instance, &input) != LF_OK ||
        lf_advance(instance, &request, &result) != LF_OK ||
        !nes_result_is_valid(&result, previousUnits, previousTicks)) goto cleanup;
    const int16_t *samples = (const int16_t *)audio.bytes;
    for (size_t sample = 0U; sample < result.audio_produced_samples; ++sample) {
      if (samples[sample] != 0) goto cleanup;
    }
    for (size_t sample = result.audio_produced_samples; sample < 799U; ++sample) {
      if (samples[sample] != INT16_C(0x3434)) goto cleanup;
    }
    if (frame == 0U) {
      NSData *raw = [NSData dataWithBytes:video.bytes length:video.length];
      *firstSurface = [LFDisplayAdapter surfaceForRGB24:raw width:256U height:240U
          rowBytes:768U generation:1U];
      *firstSamples = result.audio_produced_samples;
      if (*firstSurface == nil) goto cleanup;
    }
    if (nes_rgb_is_uniform(video.bytes, video.length)) {
      *neutralObserved = YES;
      break;
    }
    previousUnits = result.cumulative_units;
    previousTicks = result.cumulative_core_ticks;
  }
  success = *neutralObserved;
cleanup:
  if (instance != NULL && lf_destroy(&instance) != LF_OK) success = NO;
  return success;
}

static BOOL nes_emit_fixture(NSString *emitter, NSString *fixturePath) {
  NSTask *task = [[NSTask alloc] init];
  NSPipe *pipe = [NSPipe pipe];
  dispatch_semaphore_t exited = dispatch_semaphore_create(0);
  __block BOOL terminated = NO;
  task.executableURL = [NSURL fileURLWithPath:emitter];
  task.arguments = @[@"--emit-nrom-file", fixturePath];
  task.standardOutput = pipe;
  task.standardError = pipe;
  task.terminationHandler = ^(NSTask *finished) {
    (void)finished; terminated = YES; dispatch_semaphore_signal(exited);
  };
  NSError *launchError = nil;
  if (![task launchAndReturnError:&launchError]) return NO;
  if (dispatch_semaphore_wait(exited,
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10U * NSEC_PER_SEC))) != 0) {
    [task terminate];
    if (dispatch_semaphore_wait(exited,
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1U * NSEC_PER_SEC))) != 0) {
      (void)kill(task.processIdentifier, SIGKILL);
      (void)dispatch_semaphore_wait(exited,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1U * NSEC_PER_SEC)));
    }
    return NO;
  }
  NSData *output = [pipe.fileHandleForReading readDataToEndOfFile];
  NSString *outputText = [[NSString alloc] initWithData:output
                                               encoding:NSUTF8StringEncoding];
  NSData *fixture = [NSData dataWithContentsOfFile:fixturePath];
  uint8_t digest[CC_SHA256_DIGEST_LENGTH] = {0};
  static const char digits[] = "0123456789abcdef";
  char digestText[(CC_SHA256_DIGEST_LENGTH * 2U) + 1U] = {0};
  if (fixture.length != 24592U ||
      CC_SHA256(fixture.bytes, (CC_LONG)fixture.length, digest) == NULL) return NO;
  for (size_t index = 0U; index < (size_t)CC_SHA256_DIGEST_LENGTH; ++index) {
    digestText[index * 2U] = digits[digest[index] >> 4U];
    digestText[index * 2U + 1U] = digits[digest[index] & 0x0FU];
  }
  return terminated && task.terminationStatus == 0 &&
      [outputText containsString:@"nesturbator_fixture_emitter: bytes=24592 storage=temporary output=build-only result=pass"] &&
      strcmp(digestText,
        "e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235") == 0;
}

static BOOL verify_nes_reader_errors(NSString *fixturePath,
                                     dispatch_queue_t callbackQueue) {
  NSString *directory = fixturePath.stringByDeletingLastPathComponent;
  NSString *missingPath =
      [directory stringByAppendingPathComponent:@"missing.nes"];
  NSString *emptyPath = [directory stringByAppendingPathComponent:@"empty.nes"];
  if (![[NSData data] writeToFile:emptyPath
                           options:NSDataWritingWithoutOverwriting error:nil]) {
    return NO;
  }
  const struct {
    __strong NSString *path;
    LFContentReaderErrorCode readerCode;
    LFHostSessionErrorCode sessionCode;
    __strong NSString *message;
    BOOL injectReaderError;
  } cases[] = {
      {fixturePath, LFContentReaderErrorAllocation,
       LFHostSessionErrorContentAllocation,
       @"The player could not allocate the resources needed to open this file. Close other apps and try again.",
       YES},
      {missingPath, LFContentReaderErrorOpen, LFHostSessionErrorReader,
       @"The selected file could not be read by the player. Check file access and try again.",
       NO},
      {emptyPath, LFContentReaderErrorExtent, LFHostSessionErrorContentExtent,
       @"The selected file has an invalid size or file type. Choose a complete .nes cartridge and try again.",
       NO},
      {fixturePath, LFContentReaderErrorChanged, LFHostSessionErrorContentChanged,
       @"The selected file changed while the player was reading it. Wait until it stops changing, then try again.",
       YES},
  };
  for (size_t index = 0U; index < sizeof(cases) / sizeof(cases[0]); ++index) {
    LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
    LFCountingContentReader *reader =
        [[LFCountingContentReader alloc] initWithTrace:trace];
    /* host_content exercises these two errors with the reader's I/O hooks. */
    if (cases[index].injectReaderError) {
      reader.forcedError = [NSError
          errorWithDomain:@"org.libfuturo.installed-host.content-reader"
                     code:cases[index].readerCode
                 userInfo:nil];
    }
    LFHostSession *session = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
               callbackQueue:callbackQueue
                       clock:nil
                    observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                               NSData *samples, NSUInteger capacity,
                               uint32_t buttons) {
                      (void)frame; (void)samples; (void)capacity; (void)buttons;
                      [trace record:host_event_name(event)];
                    }];
    BOOL opened = YES;
    NSInteger code = 0;
    NSError *error = nil;
    const BOOL completed =
        [session configureTestingBeforeOpenWithProfileMutation:nil
            resultMutation:nil contentReader:reader] &&
        selected_open_attempt_with_error(session, cases[index].path, &opened,
                                         &code, &error);
    const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
    NSError *underlying = error.userInfo[NSUnderlyingErrorKey];
    if (!completed || !stopped || opened || code != cases[index].sessionCode ||
        ![error.domain isEqualToString:LFHostSessionErrorDomain] ||
        underlying.code != cases[index].readerCode ||
        ![LFHostContentOpenAlertMessage(error, YES)
            isEqualToString:cases[index].message] ||
        [trace count:@"reader.read"] != 1U ||
        [trace count:@"host.instance.created"] != 0U) {
      return NO;
    }
  }
  return YES;
}

static BOOL write_nes_jam_fixture(NSString *source, NSString *destination,
                                  BOOL haltOnStartup) {
  enum { headerBytes = 16, programBytes = 125, insertAt = 83 };
  static const uint8_t controllerA[] = {0x29U, 0x01U, 0xD0U, 0x0BU};
  static const uint8_t jumpToVblank[] = {0x4CU, 0x3DU, 0x80U};
  const uint8_t haltOnB[] = {
      0xADU, 0x16U, 0x40U, 0x29U, 0x01U, 0xD0U, programBytes - insertAt};
  NSMutableData *fixture = [NSMutableData dataWithContentsOfFile:source];
  if (fixture.length != 24592U) {
    return NO;
  }
  uint8_t *program = (uint8_t *)fixture.mutableBytes + headerBytes;
  if (memcmp(program + insertAt - sizeof(controllerA), controllerA,
             sizeof(controllerA)) != 0 ||
      memcmp(program + programBytes - sizeof(jumpToVblank), jumpToVblank,
             sizeof(jumpToVblank)) != 0) {
    return NO;
  }
  /* Match build_jam_fixture in nesturbator_session.c. Read the second
     controller bit and branch to JAM while preserving the neutral frame path. */
  memmove(program + insertAt + sizeof(haltOnB), program + insertAt,
          programBytes - insertAt);
  program[insertAt - 1U] += sizeof(haltOnB);
  memcpy(program + insertAt, haltOnB, sizeof(haltOnB));
  const size_t jamOffset = programBytes + sizeof(haltOnB);
  program[jamOffset] = 0x02U;
  if (haltOnStartup) {
    uint8_t *resetVector = program + 16384U - 4U;
    resetVector[0] = (uint8_t)jamOffset;
    resetVector[1] = 0x80U;
  }
  return [fixture writeToFile:destination options:NSDataWritingWithoutOverwriting
                       error:nil];
}

static BOOL verify_nes_terminal_halt(NSString *fixturePath,
                                     dispatch_queue_t callbackQueue,
                                     BOOL haltOnStartup, BOOL corruptHalt) {
  LFMetadataTrace *trace = [[LFMetadataTrace alloc] init];
  NSObject *clockLock = [[NSObject alloc] init];
  __block uint64_t now = UINT64_C(3000000000);
  LFCountingAudioOutput *audio = [[LFCountingAudioOutput alloc]
      initWithTrace:trace channelCount:1U maximumSampleCount:799U];
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        (void)frame;
        [trace record:@"frame.callback"];
      }
      callbackQueue:callbackQueue
            clock:^uint64_t {
              @synchronized(clockLock) {
                return now;
              }
            }
         observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                    NSData *samples, NSUInteger capacity, uint32_t buttons) {
           (void)capacity; (void)buttons;
           [trace record:host_event_name(event)];
           if (event == LFHostSessionEventAdvanceFinished) {
             if (frame == nil && samples == nil) {
               [trace record:@"advance.no-output"];
             } else if (frame != nil && samples != nil) {
               [trace record:@"advance.with-output"];
             }
           }
         }
  outputAllocator:nil audioOutput:audio];
  dispatch_semaphore_t ended = dispatch_semaphore_create(0);
  __block NSError *endError = nil;
  LFHostSessionResultMutation mutation = ^(lf_run_result *result) {
    if (result->stop_reason == LF_STOP_CORE_HALTED) {
      [trace record:@"mutated.halt"];
      ++result->cumulative_core_ticks;
    }
  };
  BOOL opened = NO;
  NSInteger openCode = 0;
  NSError *openError = nil;
  BOOL exercised = [session enableManualTimerDeliveryForTesting] &&
      selected_open_attempt_with_error(session, fixturePath, &opened,
                                       &openCode, &openError);
  if (exercised && haltOnStartup) {
    exercised = !opened;
    endError = openError;
  } else if (exercised) {
    uint64_t deadline = 0U;
    exercised = opened && openCode == 0 &&
        (!corruptHalt || [session armResultMutationForTesting:mutation]) &&
        [session setSteadyUpdateFailureHandler:^(NSError *error) {
          endError = error;
          [trace record:@"completion.steady.end"];
          dispatch_semaphore_signal(ended);
        }] && start_metadata_test_session(session) &&
        read_metadata_timing_state(session, NULL, &deadline);
    if (exercised) {
      [session setInputButtons:2U]; /* NES port 0 B, the fixture's JAM branch. */
      @synchronized(clockLock) {
        now = deadline;
      }
      exercised = deliver_metadata_timer(session) &&
          wait_for_metadata_test_semaphore(ended);
    }
  }
  uint64_t remainingDeadline = UINT64_MAX;
  const BOOL schedulerInactive =
      deliver_metadata_timer(session) &&
      !read_metadata_timing_state(session, NULL, &remainingDeadline) &&
      remainingDeadline == 0U;
  const NSUInteger successfulFrames = haltOnStartup ? 0U : 1U;
  const NSInteger expectedCode = corruptHalt
      ? LFHostSessionErrorAdvance : LFHostSessionErrorPlaybackStopped;
  const BOOL verified = exercised && schedulerInactive &&
      [endError.domain isEqualToString:LFHostSessionErrorDomain] &&
      endError.code == expectedCode &&
      [trace count:@"mutated.halt"] == (corruptHalt ? 1U : 0U) &&
      [trace count:@"completion.steady.end"] == successfulFrames &&
      [trace count:@"host.core.advance.started"] == successfulFrames + 1U &&
      [trace count:@"advance.no-output"] == 1U &&
      [trace count:@"advance.with-output"] == successfulFrames &&
      [trace count:@"frame.callback"] == successfulFrames &&
      [trace count:@"audio.schedule.positive"] == successfulFrames &&
      [trace count:@"audio.disarm"] == 1U &&
      [trace count:@"audio.stop"] == 1U &&
      [trace count:@"host.instance.destroyed"] == 1U &&
      [trace count:@"host.buffers.released"] == 1U;
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  if (!verified || !stopped) {
    (void)fprintf(stderr, "host_nes_session: halt startup=%d corrupt=%d code=%ld %s\n",
                  haltOnStartup, corruptHalt, (long)endError.code,
                  trace.diagnostic.UTF8String);
  }
  return verified && stopped;
}

static int run_nes_installed_session(const char *emitterArgument) {
  if (emitterArgument == NULL || emitterArgument[0] == '\0')
    return fail("NES fixture emitter argument");
  NSString *emitter = [NSString stringWithUTF8String:emitterArgument];
  NSString *directory = [NSTemporaryDirectory()
      stringByAppendingPathComponent:[NSString stringWithFormat:
          @"libfuturo-nes-tracer-%@", NSUUID.UUID.UUIDString]];
  NSString *fixturePath = [directory stringByAppendingPathComponent:@"generated.nes"];
  NSFileManager *fileManager = [NSFileManager defaultManager];
  if (![fileManager createDirectoryAtPath:directory
      withIntermediateDirectories:NO attributes:@{NSFilePosixPermissions : @0700}
      error:nil]) {
    return fail("create NES fixture directory");
  }
  if (!nes_emit_fixture(emitter, fixturePath)) {
    if (![fileManager removeItemAtPath:directory error:nil]) {
      return fail("remove NES fixture directory");
    }
    return fail("bounded project-authored NROM emission");
  }
  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.nes-tracer.callbacks", DISPATCH_QUEUE_SERIAL);
  dispatch_semaphore_t frameReady = dispatch_semaphore_create(0);
  __block LFHostFrame *firstFrame = nil;
  __block NSUInteger sampleCount = 0U, capacity = 0U;
  __block BOOL pcmSilence = NO;
  __block NSUInteger created = 0U, advances = 0U;
  LFMetadataTrace *mutationTrace = [[LFMetadataTrace alloc] init];
  LFHostSession *rejected = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *samples, NSUInteger sampleCapacity,
                        uint32_t buttons) {
               (void)frame; (void)samples; (void)sampleCapacity; (void)buttons;
               if (event == LFHostSessionEventInstanceCreated ||
                   event == LFHostSessionEventAdvanceStarted)
                 [mutationTrace record:host_event_name(event)];
             }];
  const BOOL mutationConfigured = rejected != nil &&
      [rejected configureTestingBeforeOpenWithProfileMutation:^(lf_profile *profile) {
        profile->video_width += 1U;
      } resultMutation:nil contentReader:nil];
  BOOL rejectedOpened = YES;
  NSInteger rejectedCode = 0;
  NSError *rejectedError = nil;
  const BOOL mutationAttempt = mutationConfigured &&
      selected_open_attempt_with_error(rejected, fixturePath, &rejectedOpened,
          &rejectedCode, &rejectedError);
  const BOOL mutationRefused = mutationAttempt && !rejectedOpened &&
      rejectedCode == LFHostSessionErrorProfile &&
      [mutationTrace count:@"host.instance.created"] == 0U &&
      [mutationTrace count:@"host.advance.started"] == 0U &&
      stop_metadata_test_session(rejected, callbackQueue);

  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        if (frame.sequence == 1U) { firstFrame = frame; dispatch_semaphore_signal(frameReady); }
      }
        callbackQueue:callbackQueue clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *samples, NSUInteger sampleCapacity,
                        uint32_t buttons) {
        (void)buttons;
        if (event == LFHostSessionEventInstanceCreated) ++created;
        if (event == LFHostSessionEventAdvanceStarted) ++advances;
        if (event == LFHostSessionEventAdvanceFinished && frame != nil && frame.sequence == 1U) {
          sampleCount = frame.audioProducedSamples;
          capacity = sampleCapacity;
          pcmSilence = samples != nil && samples.length == sampleCount * sizeof(int16_t) &&
              (sampleCount == 798U || sampleCount == 799U);
          const int16_t *pcm = (const int16_t *)samples.bytes;
          for (NSUInteger index = 0U; pcmSilence && index < sampleCount; ++index)
            pcmSilence = pcm[index] == 0;
        }
      }];
  const BOOL audioConfigured = session != nil;
  BOOL opened = NO;
  NSInteger openCode = 0;
  NSError *openError = nil;
  const BOOL openCompleted = audioConfigured &&
      selected_open_attempt_with_error(session, fixturePath, &opened,
                                        &openCode, &openError);
  const BOOL frameDelivered = openCompleted && opened &&
      dispatch_semaphore_wait(frameReady,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC))) == 0;
  LFDisplaySurface *oracleSurface = nil;
  NSUInteger oracleSamples = 0U;
  BOOL neutralObserved = NO;
  const BOOL oraclePassed = nes_public_api_oracle(fixturePath, &oracleSurface,
      &oracleSamples, &neutralObserved);
  const BOOL imageMatched = frameDelivered && firstFrame != nil &&
      firstFrame.sequence == 1U && firstFrame.rawIndices.length == 256U * 240U * 3U &&
      oracleSurface != nil &&
      [firstFrame.displaySurface.rgbaBytes isEqualToData:oracleSurface.rgbaBytes];
  const BOOL sessionPassed = mutationRefused && oraclePassed && imageMatched &&
      session.selectedProfileKind == LFHostProfileKindNES && created == 1U &&
      advances == 1U && capacity == 799U && sampleCount == oracleSamples &&
      pcmSilence;
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  NSString *jamPath = [directory stringByAppendingPathComponent:@"generated-jam.nes"];
  NSString *startupJamPath =
      [directory stringByAppendingPathComponent:@"generated-startup-jam.nes"];
  const BOOL haltVerified =
      write_nes_jam_fixture(fixturePath, jamPath, NO) &&
      write_nes_jam_fixture(fixturePath, startupJamPath, YES) &&
      verify_nes_terminal_halt(jamPath, callbackQueue, NO, NO) &&
      verify_nes_terminal_halt(jamPath, callbackQueue, NO, YES) &&
      verify_nes_terminal_halt(startupJamPath, callbackQueue, YES, NO);
  const BOOL readerErrorsVerified =
      verify_nes_reader_errors(fixturePath, callbackQueue);
  if (![fileManager removeItemAtPath:directory error:nil]) {
    return fail("remove NES fixture directory");
  }
  if (!haltVerified || !readerErrorsVerified) {
    return fail(!haltVerified ? "NES terminal halt" : "NES reader alert messages");
  }
  if (!stopped || !sessionPassed) {
    (void)fprintf(stderr,
        "host_nes_session: mutation=%d frame=%d image=%d oracle=%d neutral=%d create=%lu advances=%lu pcm=%lu/%lu capacity=%lu silence=%d stopped=%d open=%ld reason=%s\n",
        mutationRefused, frameDelivered, imageMatched, oraclePassed, neutralObserved,
        (unsigned long)created, (unsigned long)advances, (unsigned long)sampleCount,
        (unsigned long)oracleSamples, (unsigned long)capacity, pcmSilence, stopped,
        (long)openCode, openError.localizedDescription.UTF8String ?: "(none)");
    return EXIT_FAILURE;
  }
  (void)puts("host_nes_session: terminal-jam=startup,steady malformed-halt=rejected cleanup=once fixtures=removed reader-alerts=allocation,access,extent,changed result=pass");
  (void)printf("host_nes_session: profile=nesturbator-ntsc-v1 core-build=nesturbator-08333b81439d586cb9ca24863fcd955123831d1f first-frame=public-api-oracle rgb24=matched pcm=mono-s16-48000 samples=%lu/799 neutral=ba3100 steady=observed mutation=rejected-before-create result=pass\n",
               (unsigned long)sampleCount);
  return EXIT_SUCCESS;
}
#endif

#if defined(LF_HOST_CORE_WAVE)
static BOOL sms_digest_matches(NSData *data, const uint8_t expected[32]) {
  if (data == nil || data.length > (NSUInteger)UINT32_MAX) {
    return NO;
  }
  uint8_t actual[CC_SHA256_DIGEST_LENGTH] = {0};
  return CC_SHA256(data.bytes, (CC_LONG)data.length, actual) != NULL &&
         memcmp(actual, expected, sizeof(actual)) == 0;
}

static int run_sms_admission(const char *dmgFixtureArgument) {
  if (dmgFixtureArgument == NULL || dmgFixtureArgument[0] == '\0') {
    return fail("SMS wrong-family control path");
  }
  @autoreleasepool {
    NSError *fileError = nil;
    NSString *scratchPath = [NSTemporaryDirectory()
        stringByAppendingPathComponent:[NSUUID UUID].UUIDString];
    if (![[NSFileManager defaultManager]
            createDirectoryAtPath:scratchPath
       withIntermediateDirectories:NO
                        attributes:nil
                             error:&fileError]) {
      return fail("SMS scratch directory");
    }
    NSString *smsPath = [scratchPath stringByAppendingPathComponent:@"guest.SmS"];
    NSString *wrongFamilyPath =
        [scratchPath stringByAppendingPathComponent:@"wrong-family.SMS"];
    uint8_t fixtureBytes[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
    const size_t fixtureLength = lf_build_cogmaster_sms_fixture(
        fixtureBytes, sizeof(fixtureBytes));
    NSData *fixture = fixtureLength == sizeof(fixtureBytes)
                          ? [NSData dataWithBytes:fixtureBytes
                                           length:fixtureLength]
                          : nil;
    BOOL fixtureWritten = fixture != nil &&
        [fixture writeToFile:smsPath options:NSDataWritingAtomic error:&fileError];
    NSString *dmgFixturePath =
        [NSString stringWithUTF8String:dmgFixtureArgument];
    fixtureWritten = fixtureWritten && dmgFixturePath != nil &&
        [[NSFileManager defaultManager] copyItemAtPath:dmgFixturePath
                                                toPath:wrongFamilyPath
                                                 error:&fileError];
    if (!fixtureWritten) {
      (void)[[NSFileManager defaultManager] removeItemAtPath:scratchPath
                                                      error:nil];
      return fail("SMS generated fixture setup");
    }

    dispatch_queue_t callbackQueue =
        dispatch_queue_create("org.libfuturo.host.sms-admission", DISPATCH_QUEUE_SERIAL);
    dispatch_semaphore_t stopped = dispatch_semaphore_create(0);
    NSObject *lock = [[NSObject alloc] init];
    NSMutableData *videoSequence = [NSMutableData data];
    NSMutableData *audioSequence = [NSMutableData data];
    __block LFHostSession *session = nil;
    __block __weak LFHostSession *weakSession = nil;
    __block NSUInteger frameCount = 0U;
    __block uint64_t lastPresentedSequence = 0U;
    __block uint64_t observedSequence = 0U;
    __block NSUInteger audioCapacity = 0U;
    __block BOOL outputGeometryValid = YES;
    __block BOOL opened = NO;
    __block BOOL steadyStarted = NO;
    __block BOOL stopRequested = NO;
    __block BOOL failed = NO;
    LFHostSessionObserver observer = ^(LFHostSessionEvent event,
                                       LFHostFrame *frame,
                                       NSData *audioSamples,
                                       NSUInteger capacity,
                                       uint32_t inputButtons) {
      (void)inputButtons;
      if (event != LFHostSessionEventAdvanceFinished) {
        return;
      }
      @synchronized(lock) {
        if (frame == nil || audioSamples == nil || capacity != 802U ||
            frame.displaySurface.width != 256U ||
            frame.displaySurface.height != 192U ||
            frame.rawIndices.length != (NSUInteger)(256U * 192U * 3U) ||
            frame.displaySurface.rgbaBytes.length !=
                (NSUInteger)(256U * 192U * 4U) ||
            frame.audioProducedSamples == 0U ||
            audioSamples.length !=
                frame.audioProducedSamples * sizeof(int16_t)) {
          (void)fprintf(stderr,
                        "host_sms_admission: output-shape frame=%d audio=%d capacity=%lu width=%lu height=%lu raw=%lu rgba=%lu samples=%lu audio-bytes=%lu\n",
                        frame != nil, audioSamples != nil,
                        (unsigned long)capacity,
                        (unsigned long)frame.displaySurface.width,
                        (unsigned long)frame.displaySurface.height,
                        (unsigned long)frame.rawIndices.length,
                        (unsigned long)frame.displaySurface.rgbaBytes.length,
                        (unsigned long)frame.audioProducedSamples,
                        (unsigned long)audioSamples.length);
          outputGeometryValid = NO;
          failed = YES;
          return;
        }
        [videoSequence appendData:frame.rawIndices];
        [audioSequence appendData:audioSamples];
        audioCapacity = capacity;
        observedSequence = frame.sequence;
      }
    };
    session = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) {
          @synchronized(lock) {
            ++frameCount;
            if (frame.sequence <= lastPresentedSequence) {
              failed = YES;
            }
            lastPresentedSequence = frame.sequence;
          }
          BOOL requestStop = NO;
          @synchronized(lock) {
            if (!stopRequested && frame.sequence >=
                                      LF_COGMASTER_SMS_ORACLE_FRAME_COUNT) {
              stopRequested = YES;
              requestStop = YES;
            }
          }
          if (requestStop) {
            [weakSession stopWithCompletion:^{
              dispatch_semaphore_signal(stopped);
            }];
          }
        }
        callbackQueue:callbackQueue
                clock:nil
             observer:observer];
    weakSession = session;
    [session openSelectedContentAtPath:smsPath
                            completion:^(BOOL success, NSError *error) {
      opened = success;
      if (!success) {
        (void)fprintf(stderr,
                      "host_sms_admission: SMS open refused code=%ld\n",
                      (long)error.code);
        [weakSession stopWithCompletion:^{
          dispatch_semaphore_signal(stopped);
        }];
        return;
      }
      if (weakSession.selectedProfileKind != LFHostProfileKindSMS) {
        failed = YES;
      }
      [weakSession startSteadyUpdatesWithCompletion:^(BOOL success,
                                                       NSError *startError) {
        (void)startError;
        steadyStarted = success;
        if (!success) {
          failed = YES;
          [weakSession stopWithCompletion:^{
            dispatch_semaphore_signal(stopped);
          }];
        }
      }];
    }];
    const dispatch_time_t deadline =
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10U * NSEC_PER_SEC));
    BOOL completed = dispatch_semaphore_wait(stopped, deadline) == 0;
    if (!completed && session != nil) {
      [session stopWithCompletion:^{ dispatch_semaphore_signal(stopped); }];
      completed = dispatch_semaphore_wait(stopped, deadline) == 0;
    }
    dispatch_sync(callbackQueue, ^{});

    BOOL videoOracle = NO;
    BOOL pcmOracle = NO;
    BOOL dimensionsAndPCM = NO;
    BOOL videoColorMarkers = NO;
    @synchronized(lock) {
      const NSUInteger videoFrameBytes = (NSUInteger)(256U * 192U * 3U);
      if (videoSequence.length >= videoFrameBytes) {
        NSData *lastFrame = [videoSequence subdataWithRange:NSMakeRange(
            videoSequence.length - videoFrameBytes, videoFrameBytes)];
        videoOracle = sms_digest_matches(
            lastFrame, lf_cogmaster_sms_oracle_video_sha256);
      }
      pcmOracle = sms_digest_matches(
          audioSequence, lf_cogmaster_sms_oracle_pcm_sha256);
      dimensionsAndPCM = outputGeometryValid && frameCount > 0U &&
          observedSequence == LF_COGMASTER_SMS_ORACLE_FRAME_COUNT &&
          lastPresentedSequence >= LF_COGMASTER_SMS_ORACLE_FRAME_COUNT &&
          videoSequence.length ==
              (NSUInteger)(LF_COGMASTER_SMS_ORACLE_FRAME_COUNT * 256U *
                           192U * 3U) &&
          audioSequence.length ==
              (NSUInteger)(LF_COGMASTER_SMS_ORACLE_AUDIO_SAMPLE_COUNT *
                           sizeof(int16_t)) &&
          audioCapacity == 802U;
      if (videoSequence.length >=
          (NSUInteger)(LF_COGMASTER_SMS_ORACLE_FRAME_COUNT * 256U * 192U * 3U)) {
        const NSUInteger lastFrameOffset =
            (NSUInteger)(LF_COGMASTER_SMS_ORACLE_FRAME_COUNT - 1U) *
            (NSUInteger)(256U * 192U * 3U);
        const uint8_t *lastFrame =
            (const uint8_t *)videoSequence.bytes + lastFrameOffset;
        const NSUInteger leftMarker =
            (NSUInteger)32U * 256U * 3U + (NSUInteger)32U * 3U;
        const NSUInteger rightMarker =
            (NSUInteger)32U * 256U * 3U + (NSUInteger)224U * 3U;
        videoColorMarkers =
            lastFrame[leftMarker] == UINT8_C(0xFF) &&
            lastFrame[leftMarker + 1U] == 0U &&
            lastFrame[leftMarker + 2U] == 0U &&
            lastFrame[rightMarker] == 0U &&
            lastFrame[rightMarker + 1U] == UINT8_C(0xFF) &&
            lastFrame[rightMarker + 2U] == 0U;
      }
    }

    dispatch_semaphore_t refusal = dispatch_semaphore_create(0);
    __block BOOL wrongFamilyRefused = NO;
    LFHostSession *wrongFamilySession = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:nil];
    __weak LFHostSession *weakWrongFamilySession = wrongFamilySession;
    [wrongFamilySession openSelectedContentAtPath:wrongFamilyPath
                                       completion:^(BOOL success,
                                                    NSError *error) {
      wrongFamilyRefused = !success && error != nil;
      if (success) {
        [weakWrongFamilySession stopWithCompletion:^{
          dispatch_semaphore_signal(refusal);
        }];
      } else {
        dispatch_semaphore_signal(refusal);
      }
    }];
    const BOOL refusalCompleted = dispatch_semaphore_wait(refusal, deadline) == 0;
    dispatch_sync(callbackQueue, ^{});
    (void)[[NSFileManager defaultManager] removeItemAtPath:scratchPath
                                                    error:nil];
    const BOOL passed = completed && opened && steadyStarted && !failed &&
        dimensionsAndPCM && videoOracle && videoColorMarkers && pcmOracle &&
        refusalCompleted && wrongFamilyRefused;
    if (!passed) {
      (void)fprintf(stderr,
                    "host_sms_admission: opened=%d steady=%d frames=%lu "
                    "geometry=%d video-oracle=%d video-markers=%d pcm-oracle=%d "
                    "wrong-family-refused=%d\n",
                    opened, steadyStarted, (unsigned long)frameCount,
                    dimensionsAndPCM, videoOracle, videoColorMarkers, pcmOracle,
                    wrongFamilyRefused);
      return EXIT_FAILURE;
    }
    (void)puts("host_sms_admission: profile=cogmaster-sms-ntsc-v1 "
               "suffix=case-insensitive rgb24=oracle pcm=mono-48000-oracle "
               "bounded=pass wrong-family=refused result=pass");
    return EXIT_SUCCESS;
  }
}

@interface LFCoreWaveRecord : NSObject
@property(nonatomic, strong) LFHostFrame *frame;
@property(nonatomic, strong) NSData *audio;
@property(nonatomic) NSUInteger capacity;
@property(nonatomic) uint32_t sampledButtons;
@end

@implementation LFCoreWaveRecord
@end

@interface LFCoreWaveTrace : NSObject
@property(nonatomic, strong) NSMutableArray<LFCoreWaveRecord *> *records;
@property(nonatomic) NSUInteger presentedFrameCount;
@property(nonatomic) uint64_t lastPresentedSequence;
- (void)recordFrame:(LFHostFrame *)frame
              audio:(NSData *)audio
           capacity:(NSUInteger)capacity
            buttons:(uint32_t)buttons;
- (void)recordPresentedFrame:(LFHostFrame *)frame;
- (LFCoreWaveRecord *)recordAtIndex:(NSUInteger)index;
@end

@implementation LFCoreWaveTrace
- (instancetype)init {
  self = [super init];
  if (self != nil) {
    _records = [NSMutableArray array];
  }
  return self;
}
- (void)recordFrame:(LFHostFrame *)frame
              audio:(NSData *)audio
           capacity:(NSUInteger)capacity
            buttons:(uint32_t)buttons {
  LFCoreWaveRecord *record = [[LFCoreWaveRecord alloc] init];
  record.frame = frame;
  record.audio = audio;
  record.capacity = capacity;
  record.sampledButtons = buttons;
  @synchronized(self) {
    [_records addObject:record];
  }
}
- (void)recordPresentedFrame:(LFHostFrame *)frame {
  @synchronized(self) {
    ++_presentedFrameCount;
    _lastPresentedSequence = frame.sequence;
  }
}
- (LFCoreWaveRecord *)recordAtIndex:(NSUInteger)index {
  @synchronized(self) {
    return index < _records.count ? _records[index] : nil;
  }
}
@end

static BOOL core_wave_wait(dispatch_semaphore_t semaphore) {
  return dispatch_semaphore_wait(
             semaphore,
             dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8U * NSEC_PER_SEC))) ==
         0;
}

static LFHostSession *core_wave_open_session(
    NSString *path, BOOL genesisSRAM, LFHostProfileKind expectedKind,
    NSString *expectedConfiguration, dispatch_queue_t callbackQueue,
    LFCoreWaveTrace *trace) {
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) {
        [trace recordPresentedFrame:frame];
      }
      callbackQueue:callbackQueue
              clock:nil
           observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                      NSData *audio, NSUInteger capacity,
                      uint32_t inputButtons) {
        if (event == LFHostSessionEventAdvanceFinished) {
          [trace recordFrame:frame audio:audio capacity:capacity
                     buttons:inputButtons];
        }
      }];
  if (session == nil || ![session enableManualTimerDeliveryForTesting]) {
    return nil;
  }
  __block __weak LFHostSession *weakSession = session;
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block BOOL opened = NO;
  __block BOOL started = NO;
  __block NSString *openDescription = nil;
  __block NSString *observedConfiguration = nil;
  __block LFHostProfileKind observedKind = LFHostProfileKindUnknown;
  [session openSelectedContentAtPath:path
                        genesisSRAM:genesisSRAM
                          completion:^(BOOL success, NSError *error) {
    LFHostSession *activeSession = weakSession;
    openDescription = error.localizedDescription;
    opened = success && activeSession != nil &&
             activeSession.selectedProfileKind == expectedKind &&
             [activeSession.activeConfigurationID
                 isEqualToString:expectedConfiguration];
    if (activeSession != nil) {
      observedKind = activeSession.selectedProfileKind;
      observedConfiguration = activeSession.activeConfigurationID;
    }
    if (!opened || activeSession == nil) {
      dispatch_semaphore_signal(completed);
      return;
    }
    [activeSession startSteadyUpdatesWithCompletion:^(BOOL didStart,
                                                      NSError *startError) {
      openDescription = startError.localizedDescription;
      started = didStart;
      dispatch_semaphore_signal(completed);
    }];
  }];
  const BOOL completedInTime = core_wave_wait(completed);
  if (!completedInTime || !opened || !started) {
    (void)fprintf(stderr,
                  "core-wave-open: suffix=%s completed=%d opened=%d "
                  "started=%d kind=%lu config=%s expected-config=%s error=%s\n",
                  path.pathExtension.UTF8String != NULL
                      ? path.pathExtension.UTF8String
                      : "(none)",
                  completedInTime,
                  opened, started, (unsigned long)observedKind,
                  observedConfiguration.UTF8String != NULL
                      ? observedConfiguration.UTF8String
                      : "(none)",
                  expectedConfiguration.UTF8String != NULL
                      ? expectedConfiguration.UTF8String
                      : "(none)",
                  openDescription.UTF8String != NULL
                      ? openDescription.UTF8String
                      : "(none)");
    (void)stop_metadata_test_session(session, callbackQueue);
    return nil;
  }
  return session;
}

static BOOL core_wave_attempt(LFHostSession *session, uint32_t buttons,
                              BOOL *advanced, lf_run_result *result,
                              uint32_t *sampledButtons) {
  [session setInputButtons:buttons];
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block BOOL didAdvance = NO;
  __block lf_run_result observed = {.struct_size = sizeof(observed)};
  __block uint32_t sampled = 0U;
  [session attemptAdvanceForTestingWithRequestMutation:nil
      completion:^(BOOL didComplete, lf_status inputStatus,
                   lf_status advanceStatus, lf_run_result runResult,
                   uint32_t inputButtons, BOOL selectPending) {
        (void)inputStatus;
        (void)advanceStatus;
        (void)selectPending;
        didAdvance = didComplete;
        observed = runResult;
        sampled = inputButtons;
        dispatch_semaphore_signal(completed);
      }];
  if (!core_wave_wait(completed)) {
    return NO;
  }
  if (advanced != NULL) {
    *advanced = didAdvance;
  }
  if (result != NULL) {
    *result = observed;
  }
  if (sampledButtons != NULL) {
    *sampledButtons = sampled;
  }
  return YES;
}

static BOOL core_wave_pause(LFHostSession *session, BOOL paused) {
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block BOOL success = NO;
  [session setSteadyUpdatesPaused:paused
                       completion:^(BOOL didSucceed, NSError *error) {
    (void)error;
    success = didSucceed;
    dispatch_semaphore_signal(completed);
  }];
  return core_wave_wait(completed) && success;
}

static BOOL core_wave_digest_matches(NSData *data,
                                    const uint8_t expected[32]) {
  if (data == nil || data.length > (NSUInteger)UINT32_MAX) {
    return NO;
  }
  uint8_t actual[CC_SHA256_DIGEST_LENGTH] = {0};
  return CC_SHA256(data.bytes, (CC_LONG)data.length, actual) != NULL &&
         memcmp(actual, expected, sizeof(actual)) == 0;
}

static BOOL core_wave_pcm_digest_matches(NSData *audio, NSUInteger samples,
                                         const uint8_t expected[32]) {
  if (audio == nil || audio.length != samples * sizeof(int16_t) ||
      samples > (NSUInteger)UINT32_MAX / 2U) {
    return NO;
  }
  const int16_t *nativeSamples = (const int16_t *)audio.bytes;
  NSMutableData *canonical = [NSMutableData dataWithLength:samples * 2U];
  uint8_t *bytes = canonical.mutableBytes;
  for (NSUInteger index = 0U; index < samples; ++index) {
    const uint16_t bits = (uint16_t)nativeSamples[index];
    bytes[index * 2U] = (uint8_t)(bits & UINT16_C(0x00FF));
    bytes[index * 2U + 1U] = (uint8_t)(bits >> 8U);
  }
  return core_wave_digest_matches(canonical, expected);
}

static BOOL core_wave_rgba_matches_rgb(LFCoreWaveRecord *record,
                                      NSUInteger width,
                                      NSUInteger height) {
  if (record.frame == nil || record.frame.rawIndices.length != width * height * 3U ||
      record.frame.displaySurface.width != width ||
      record.frame.displaySurface.height != height ||
      record.frame.displaySurface.rgbaBytes.length != width * height * 4U) {
    return NO;
  }
  const uint8_t *rgb = record.frame.rawIndices.bytes;
  const uint8_t *rgba = record.frame.displaySurface.rgbaBytes.bytes;
  for (NSUInteger pixel = 0U; pixel < width * height; ++pixel) {
    if (rgba[pixel * 4U] != rgb[pixel * 3U] ||
        rgba[pixel * 4U + 1U] != rgb[pixel * 3U + 1U] ||
        rgba[pixel * 4U + 2U] != rgb[pixel * 3U + 2U] ||
        rgba[pixel * 4U + 3U] != UINT8_MAX) {
      return NO;
    }
  }
  return YES;
}

static BOOL core_wave_audio_shape(LFCoreWaveRecord *record,
                                  NSUInteger channels,
                                  NSUInteger expectedSamples,
                                  NSUInteger expectedCapacity,
                                  const uint8_t *expectedDigest) {
  if (record.frame == nil || record.audio == nil ||
      record.capacity != expectedCapacity ||
      record.frame.audioProducedSamples == 0U ||
      record.frame.audioProducedSamples % channels != 0U ||
      (expectedSamples != 0U &&
       record.frame.audioProducedSamples != expectedSamples) ||
      record.audio.length != record.frame.audioProducedSamples * sizeof(int16_t)) {
    return NO;
  }
  return expectedDigest == NULL ||
         core_wave_pcm_digest_matches(record.audio,
                                      record.frame.audioProducedSamples,
                                      expectedDigest);
}

static BOOL core_wave_write_fixture(NSString *directory, NSString *name,
                                    const uint8_t *bytes, size_t length,
                                    NSString **pathOut) {
  if (bytes == NULL || length == 0U || directory == nil || name == nil) {
    return NO;
  }
  NSString *path = [directory stringByAppendingPathComponent:name];
  NSData *data = [NSData dataWithBytes:bytes length:length];
  if (![data writeToFile:path options:NSDataWritingAtomic error:nil]) {
    return NO;
  }
  if (pathOut != NULL) {
    *pathOut = path;
  }
  return YES;
}

static BOOL core_wave_native_rect(NSUInteger width, NSUInteger height) {
  const CGRect rect = [LFDisplayAdapter
      destinationRectForBounds:CGRectMake(0.0, 0.0, (CGFloat)width,
                                          (CGFloat)height)
                  backingScale:1.0
                         width:width
                        height:height];
  return CGRectEqualToRect(rect,
                           CGRectMake(0.0, 0.0, (CGFloat)width,
                                      (CGFloat)height));
}

static BOOL core_wave_record_expected(
    LFCoreWaveTrace *trace, NSUInteger index, uint32_t buttons,
    NSUInteger width, NSUInteger height, const uint8_t expectedVideo[32],
    NSUInteger expectedSamples, NSUInteger audioCapacity,
    const uint8_t expectedPCM[32]) {
  LFCoreWaveRecord *record = [trace recordAtIndex:index];
  const BOOL present = record != nil && record.frame != nil;
  const BOOL sequence = present && record.frame.sequence == index + 1U;
  const BOOL buttonsMatch = record != nil && record.sampledButtons == buttons;
  const BOOL rgba = core_wave_rgba_matches_rgb(record, width, height);
  const BOOL rect = core_wave_native_rect(width, height);
  const BOOL video = expectedVideo == NULL ||
      (present && core_wave_digest_matches(record.frame.rawIndices,
                                           expectedVideo));
  const BOOL audio = core_wave_audio_shape(
      record, width == 256U ? 1U : 2U, expectedSamples, audioCapacity,
      expectedPCM);
  if (!(present && sequence && buttonsMatch && rgba && rect && video && audio)) {
    (void)fprintf(stderr,
                  "core-wave-record: index=%lu present=%d seq=%d buttons=%d "
                  "rgba=%d rect=%d video=%d audio=%d got-seq=%llu "
                  "got-buttons=0x%08x samples=%lu capacity=%lu\n",
                  (unsigned long)index, present, sequence, buttonsMatch, rgba,
                  rect, video, audio,
                  (unsigned long long)(present ? record.frame.sequence : 0U),
                  (unsigned int)(record != nil ? record.sampledButtons : 0U),
                  (unsigned long)(present ? record.frame.audioProducedSamples
                                           : 0U),
                  (unsigned long)(record != nil ? record.capacity : 0U));
  }
  return present && sequence && buttonsMatch && rgba && rect && video && audio;
}

static BOOL core_wave_advance_expected_with_sampled(
    LFHostSession *session, LFCoreWaveTrace *trace, NSUInteger index,
    uint32_t buttons, uint32_t expectedSampledButtons, NSUInteger width,
    NSUInteger height,
    const uint8_t expectedVideo[32], NSUInteger expectedSamples,
    NSUInteger audioCapacity, const uint8_t expectedPCM[32]) {
  BOOL advanced = NO;
  lf_run_result result = {.struct_size = sizeof(result)};
  uint32_t sampled = 0U;
  if (!core_wave_attempt(session, buttons, &advanced, &result, &sampled) ||
      !advanced || sampled != expectedSampledButtons ||
      result.sampled_buttons != expectedSampledButtons ||
      result.actual_units != 1U || result.cumulative_units != index + 1U) {
    (void)fprintf(stderr,
                  "core-wave-advance: index=%lu advanced=%d "
                  "sampled=0x%08x expected=0x%08x result-sampled=0x%08x "
                  "actual=%u cumulative=%llu\n",
                  (unsigned long)index, advanced, (unsigned int)sampled,
                  (unsigned int)expectedSampledButtons,
                  (unsigned int)result.sampled_buttons,
                  (unsigned int)result.actual_units,
                  (unsigned long long)result.cumulative_units);
    return NO;
  }
  return core_wave_record_expected(trace, index, expectedSampledButtons,
                                   width, height,
                                   expectedVideo, expectedSamples,
                                   audioCapacity, expectedPCM);
}

static BOOL core_wave_advance_expected(
    LFHostSession *session, LFCoreWaveTrace *trace, NSUInteger index,
    uint32_t buttons, NSUInteger width, NSUInteger height,
    const uint8_t expectedVideo[32], NSUInteger expectedSamples,
    NSUInteger audioCapacity, const uint8_t expectedPCM[32]) {
  return core_wave_advance_expected_with_sampled(
      session, trace, index, buttons, buttons, width, height, expectedVideo,
      expectedSamples, audioCapacity, expectedPCM);
}

#if defined(LF_HOST_TWENTYSIXHUNDO)
static BOOL run_atari2600_session(NSString *path, uint32_t buttons,
                                  NSData **video, NSData **audio) {
  dispatch_queue_t queue = dispatch_queue_create(
      "org.libfuturo.host.atari2600", DISPATCH_QUEUE_SERIAL);
  LFCoreWaveTrace *trace = [[LFCoreWaveTrace alloc] init];
  LFHostSession *session = core_wave_open_session(
      path, NO, LFHostProfileKindAtari2600, @"twentysixhundo-ntsc-f8-v1",
      queue, trace);
  if (session == nil) {
    return NO;
  }
  BOOL passed = YES;
  for (NSUInteger index = 1U; index < 6U && passed; ++index) {
    BOOL advanced = NO;
    lf_run_result result = {.struct_size = sizeof(result)};
    uint32_t sampled = 0U;
    passed = core_wave_attempt(session, buttons, &advanced, &result, &sampled) &&
             advanced && sampled == buttons && result.sampled_buttons == buttons &&
             result.actual_units == 1U && result.cumulative_units == index + 1U;
  }
  LFCoreWaveRecord *record = [trace recordAtIndex:5U];
  passed = passed && core_wave_rgba_matches_rgb(record, 160U, 192U) &&
           core_wave_audio_shape(record, 1U, 0U, 802U, NULL);
  *video = record.frame.rawIndices;
  *audio = record.audio;
  return stop_metadata_test_session(session, queue) && passed;
}

static int run_atari2600_admission(NSString *path) {
  NSData *neutralVideo = nil;
  NSData *neutralAudio = nil;
  NSData *inputVideo = nil;
  NSData *inputAudio = nil;
  if (!run_atari2600_session(path, 0U, &neutralVideo, &neutralAudio) ||
      !run_atari2600_session(path, UINT32_C(0x81), &inputVideo, &inputAudio) ||
      [neutralVideo isEqualToData:inputVideo] || [neutralAudio isEqualToData:inputAudio]) {
    return fail("Atari 2600 content-open and guest input proof");
  }
  puts("atari2600_player_admission: content-open=pass dimensions=160x192 "
       "pcm=48000-mono input=guest-video-and-audio result=pass");
  return EXIT_SUCCESS;
}
#endif

static BOOL run_core_wave_game_gear(NSString *directory) {
  uint8_t bytes[LF_COGMASTER_GG_FIXTURE_ROM_BYTES];
  NSString *path = nil;
  if (lf_build_cogmaster_gg_fixture(bytes, sizeof(bytes)) != sizeof(bytes) ||
      !core_wave_write_fixture(directory, @"core-wave.gg", bytes,
                               sizeof(bytes), &path)) {
    return NO;
  }
  dispatch_queue_t queue = dispatch_queue_create(
      "org.libfuturo.host.core-wave.gg", DISPATCH_QUEUE_SERIAL);
  LFCoreWaveTrace *trace = [[LFCoreWaveTrace alloc] init];
  LFHostSession *session = core_wave_open_session(
      path, NO, LFHostProfileKindGameGear,
      @"gg-export-ntsc-native-fm-off", queue, trace);
  if (session == nil) {
    return NO;
  }
  BOOL passed = core_wave_record_expected(
      trace, 0U, 0U, 160U, 144U, NULL,
      LF_COGMASTER_GG_ORACLE_AUDIO_SAMPLES, 1604U, NULL);
  static const uint32_t inputs[14] = {
      0U, 0U, 0U, 0U, 0U, 0U, 0U, 0x00020000U, 0x00020000U,
      0x00020000U, 0U, 0U, 0x00020000U, 0x00020000U};
  static const NSUInteger observationSequence[5] = {7U, 9U, 10U, 12U, 14U};
  for (NSUInteger sequence = 2U; sequence <= 14U && passed; ++sequence) {
    const NSUInteger frame = sequence - 1U;
    BOOL advanced = NO;
    lf_run_result result = {.struct_size = sizeof(result)};
    uint32_t sampled = 0U;
    passed = core_wave_attempt(session, inputs[frame], &advanced, &result,
                               &sampled) && advanced &&
             sampled == inputs[frame] && result.sampled_buttons == inputs[frame] &&
             result.actual_units == 1U && result.cumulative_units == sequence;
    if (!passed) {
      break;
    }
    LFCoreWaveRecord *record = [trace recordAtIndex:frame];
    NSUInteger observation = 0U;
    while (observation < 5U &&
           observationSequence[observation] != sequence) {
      ++observation;
    }
    if (observation < 5U) {
      passed = record != nil && record.frame.sequence == sequence &&
          record.sampledButtons == inputs[frame] &&
          core_wave_rgba_matches_rgb(record, 160U, 144U) &&
          core_wave_native_rect(160U, 144U) &&
          core_wave_digest_matches(
              record.frame.rawIndices,
              lf_cogmaster_gg_oracle_video_sha256[observation]) &&
          core_wave_audio_shape(
              record, 2U,
              lf_cogmaster_gg_oracle_audio_sample_counts[observation],
              1604U,
              lf_cogmaster_gg_oracle_pcm_sha256[observation]);
    }
  }
  const BOOL stopped = stop_metadata_test_session(session, queue);
  return passed && stopped && trace.records.count == 14U &&
         trace.presentedFrameCount == 14U &&
         trace.lastPresentedSequence == 14U;
}

static BOOL run_core_wave_genesis_h40(NSString *directory,
                                      uint32_t visiblePort) {
  uint8_t bytes[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  NSString *path = nil;
  if (lf_build_genewhip_fixture(bytes, sizeof(bytes), visiblePort) !=
          sizeof(bytes) ||
      !core_wave_write_fixture(directory,
                               visiblePort == 0U ? @"core-wave-p0.md"
                                                 : @"core-wave-p1.gen",
                               bytes, sizeof(bytes), &path)) {
    return NO;
  }
  dispatch_queue_t queue = dispatch_queue_create(
      visiblePort == 0U ? "org.libfuturo.host.core-wave.genesis.p0"
                        : "org.libfuturo.host.core-wave.genesis.p1",
      DISPATCH_QUEUE_SERIAL);
  LFCoreWaveTrace *trace = [[LFCoreWaveTrace alloc] init];
  LFHostSession *session = core_wave_open_session(
      path, NO, LFHostProfileKindGenesis, @"genewhip-va3-ntsc-u-linear",
      queue, trace);
  if (session == nil) {
    return NO;
  }
  static const uint32_t inputs[LF_GENEWHIP_ORACLE_FIELDS] = {
      0x0000U, 0x0000U, 0x1111U, 0xC224U, 0x0004U, 0x24C2U, 0x0000U};
  BOOL passed = core_wave_record_expected(
      trace, 0U, inputs[0], 320U, 224U,
      lf_genewhip_oracle_video_sha256[visiblePort][0],
      lf_genewhip_oracle_audio_samples[visiblePort][0], 65536U,
      lf_genewhip_oracle_pcm_sha256[visiblePort][0]);
  for (NSUInteger field = 1U;
       field < LF_GENEWHIP_ORACLE_FIELDS && passed; ++field) {
    passed = core_wave_advance_expected(
        session, trace, field, inputs[field], 320U, 224U,
        lf_genewhip_oracle_video_sha256[visiblePort][field],
        lf_genewhip_oracle_audio_samples[visiblePort][field], 65536U,
        lf_genewhip_oracle_pcm_sha256[visiblePort][field]);
  }
  const BOOL stopped = stop_metadata_test_session(session, queue);
  return passed && stopped && trace.records.count == LF_GENEWHIP_ORACLE_FIELDS &&
         trace.presentedFrameCount == LF_GENEWHIP_ORACLE_FIELDS &&
         trace.lastPresentedSequence == LF_GENEWHIP_ORACLE_FIELDS;
}

static BOOL core_wave_h32_sidebands_are_black(LFCoreWaveRecord *record) {
  if (record.frame == nil || record.frame.rawIndices.length != 320U * 224U * 3U) {
    return NO;
  }
  const uint8_t *bytes = record.frame.rawIndices.bytes;
  for (NSUInteger row = 0U; row < 224U; ++row) {
    for (NSUInteger column = 0U; column < 32U; ++column) {
      const NSUInteger left = (row * 320U + column) * 3U;
      const NSUInteger right = (row * 320U + 288U + column) * 3U;
      if (bytes[left] != 0U || bytes[left + 1U] != 0U ||
          bytes[left + 2U] != 0U || bytes[right] != 0U ||
          bytes[right + 1U] != 0U || bytes[right + 2U] != 0U) {
        return NO;
      }
    }
  }
  return YES;
}

static BOOL core_wave_h32_active_digest_matches(
    LFCoreWaveRecord *record, NSUInteger field, uint32_t visiblePort) {
  if (record.frame == nil || field >= LF_GENEWHIP_H32_ORACLE_FIELDS) {
    return NO;
  }
  const uint8_t *source = record.frame.rawIndices.bytes;
  NSMutableData *active = [NSMutableData dataWithLength:256U * 224U * 3U];
  uint8_t *destination = active.mutableBytes;
  for (NSUInteger row = 0U; row < 224U; ++row) {
    memcpy(destination + row * 256U * 3U,
           source + (row * 320U + 32U) * 3U, 256U * 3U);
  }
  return core_wave_digest_matches(
      active, lf_genewhip_h32_oracle_active_sha256[visiblePort][field]);
}

static BOOL run_core_wave_genesis_h32(NSString *directory) {
  uint8_t bytes[LF_GENEWHIP_FIXTURE_ROM_BYTES];
  NSString *path = nil;
  if (lf_build_genewhip_h32_fixture(bytes, sizeof(bytes), 0U) !=
          sizeof(bytes) ||
      !core_wave_write_fixture(directory, @"core-wave-h32.bin", bytes,
                               sizeof(bytes), &path)) {
    return NO;
  }
  dispatch_queue_t queue = dispatch_queue_create(
      "org.libfuturo.host.core-wave.genesis.h32", DISPATCH_QUEUE_SERIAL);
  LFCoreWaveTrace *trace = [[LFCoreWaveTrace alloc] init];
  LFHostSession *session = core_wave_open_session(
      path, YES, LFHostProfileKindGenesis,
      @"genewhip-va3-ntsc-u-sram8k", queue, trace);
  if (session == nil) {
    return NO;
  }
  BOOL passed = core_wave_record_expected(trace, 0U, 0U, 320U, 224U,
                                          NULL, 0U, 65536U, NULL);
  LFCoreWaveRecord *initial = [trace recordAtIndex:0U];
  if (passed) {
    passed = core_wave_h32_sidebands_are_black(initial);
    if (!passed) {
      (void)fprintf(stderr, "core-wave-h32: initial-sidebands-black=0\n");
    }
  }
  for (NSUInteger field = 1U; field < 3U && passed; ++field) {
    passed = core_wave_advance_expected(session, trace, field, 0U, 320U,
                                        224U, NULL, 0U, 65536U, NULL);
    LFCoreWaveRecord *record = [trace recordAtIndex:field];
    const BOOL blackBands = core_wave_h32_sidebands_are_black(record);
    if (!passed || record == nil || !blackBands) {
      (void)fprintf(stderr,
                    "core-wave-h32: field=%lu passed=%d black-bands=%d\n",
                    (unsigned long)field, passed, blackBands);
      passed = NO;
      break;
    }
    if (field > 0U) {
      passed = core_wave_h32_active_digest_matches(record, field - 1U, 0U);
      if (!passed) {
        (void)fprintf(stderr,
                      "core-wave-h32: field=%lu active-area-oracle=0\n",
                      (unsigned long)field);
      }
    }
  }
  const BOOL stopped = stop_metadata_test_session(session, queue);
  return passed && stopped && trace.records.count == 3U &&
         trace.presentedFrameCount == 3U && trace.lastPresentedSequence == 3U;
}

static BOOL run_core_wave_sms_controls(NSString *directory) {
  uint8_t bytes[LF_COGMASTER_SMS_FIXTURE_ROM_BYTES];
  NSString *path = nil;
  if (lf_build_cogmaster_sms_input_fixture(bytes, sizeof(bytes)) !=
          sizeof(bytes) ||
      !core_wave_write_fixture(directory, @"core-wave-controls.sms", bytes,
                               sizeof(bytes), &path)) {
    return NO;
  }
  dispatch_queue_t queue = dispatch_queue_create(
      "org.libfuturo.host.core-wave.sms-controls", DISPATCH_QUEUE_SERIAL);
  LFCoreWaveTrace *trace = [[LFCoreWaveTrace alloc] init];
  LFHostSession *session = core_wave_open_session(
      path, NO, LFHostProfileKindSMS, @"sms2-export-ntsc-fm-off", queue,
      trace);
  if (session == nil) {
    return NO;
  }
  static const uint32_t inputs[12] = {
      0U, 0x000000F3U, 0x0000F300U, 0x00020000U, 0x00020000U,
      0U, 0x00020000U, 0x00020000U, 0x00010000U, 0U, 0U,
      0x00010000U};
  static const uint8_t *const pcmDigests[12] = {
      lf_cogmaster_sms_input_neutral_sha256,
      lf_cogmaster_sms_input_port1_sha256,
      lf_cogmaster_sms_input_port2_sha256,
      NULL,
      lf_cogmaster_sms_input_pause1_sha256,
      NULL,
      NULL,
      lf_cogmaster_sms_input_pause2_sha256,
      lf_cogmaster_sms_input_reset1_sha256,
      NULL,
      NULL,
      lf_cogmaster_sms_input_reset2_sha256};
  BOOL passed = core_wave_record_expected(
      trace, 0U, 0U, 256U, 192U, NULL, 0U, 802U,
      lf_cogmaster_sms_input_neutral_sha256);
  for (NSUInteger index = 1U; index < 5U && passed; ++index) {
    passed = core_wave_advance_expected(
        session, trace, index, inputs[index], 256U, 192U, NULL, 0U, 802U,
        pcmDigests[index]);
  }
  if (passed) {
    const NSUInteger beforePause = trace.records.count;
    passed = core_wave_pause(session, YES);
    [session setInputButtons:0U];
    BOOL advancedDuringHostPause = YES;
    lf_run_result pausedResult = {.struct_size = sizeof(pausedResult)};
    uint32_t pausedSample = UINT32_MAX;
    passed = passed &&
        core_wave_attempt(session, 0U, &advancedDuringHostPause,
                          &pausedResult, &pausedSample) &&
        !advancedDuringHostPause && pausedSample == 0U &&
        trace.records.count == beforePause;
    if (passed) {
      passed = core_wave_pause(session, NO) &&
          core_wave_advance_expected(session, trace, 5U, 0U, 256U, 192U,
                                     NULL, 0U, 802U, pcmDigests[5]);
    }
  }
  for (NSUInteger index = 6U; index < 8U && passed; ++index) {
    passed = core_wave_advance_expected(
        session, trace, index, inputs[index], 256U, 192U, NULL, 0U, 802U,
        pcmDigests[index]);
  }
  if (passed) {
    [session queueConsoleResetPulse];
    passed = core_wave_advance_expected_with_sampled(
        session, trace, 8U, 0U, LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET,
        256U, 192U, NULL, 0U, 802U, pcmDigests[8]);
  }
  if (passed) {
      passed = core_wave_advance_expected(session, trace, 9U, 0U, 256U, 192U,
                                          NULL, 0U, 802U, pcmDigests[9]);
  }
  if (passed) {
    passed = core_wave_advance_expected(
        session, trace, 10U, 0U,
        256U, 192U, NULL, 0U, 802U, pcmDigests[10]);
  }
  if (passed) {
    [session queueConsoleResetPulse];
    passed = core_wave_advance_expected_with_sampled(
        session, trace, 11U, 0U, LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET,
        256U, 192U, NULL, 0U, 802U, pcmDigests[11]);
  }
  const BOOL stopped = stop_metadata_test_session(session, queue);
  return passed && stopped && trace.records.count == 12U &&
         trace.presentedFrameCount == 12U && trace.lastPresentedSequence == 12U;
}

static int run_core_wave_session_suite(NSString *mode) {
  NSFileManager *fileManager = [NSFileManager defaultManager];
  NSString *directory = [NSTemporaryDirectory()
      stringByAppendingPathComponent:[NSUUID UUID].UUIDString];
  if (![fileManager createDirectoryAtPath:directory
              withIntermediateDirectories:NO
                               attributes:nil
                                    error:nil]) {
    return fail("core-wave scratch directory");
  }
  const BOOL inputMode = [mode isEqualToString:@"input"];
  const BOOL sms = inputMode ? run_core_wave_sms_controls(directory) : YES;
  const BOOL gg = run_core_wave_game_gear(directory);
  const BOOL genesisPort0 = run_core_wave_genesis_h40(directory, 0U);
  const BOOL genesisPort1 = run_core_wave_genesis_h40(directory, 1U);
  const BOOL genesisH32 = inputMode ? YES : run_core_wave_genesis_h32(directory);
  const BOOL passed = sms && gg && genesisPort0 && genesisPort1 && genesisH32;
  const BOOL removed = [fileManager removeItemAtPath:directory error:nil];
  if (!passed || !removed) {
    (void)fprintf(stderr,
                  "host_core_wave_%s: sms=%d gg=%d genesis-port0=%d "
                  "genesis-port1=%d genesis-h32=%d scratch-removed=%d\n",
                  mode.UTF8String, sms, gg, genesisPort0, genesisPort1,
                  genesisH32, removed);
    return EXIT_FAILURE;
  }
  (void)printf(
      "host_core_wave_%s: session=SMS,GameGear,Genesis guest-output=oracle "
      "rgb24=verified pcm=stereo-mono-48k scaler=native,H32-centered "
      "host-pause=independent reset=SMS-one-frame result=pass\n",
      mode.UTF8String);
  return EXIT_SUCCESS;
}

typedef NS_ENUM(NSUInteger, LFCoreWaveSavePayloadFormat) {
  LFCoreWaveSavePayloadSMS = 1,
  LFCoreWaveSavePayloadGameGear = 2,
  LFCoreWaveSavePayloadGenesis = 3,
};

static NSString *core_wave_sha256_hex(NSData *data) {
  if (data == nil || data.length > (NSUInteger)UINT32_MAX) {
    return nil;
  }
  uint8_t digest[CC_SHA256_DIGEST_LENGTH] = {0};
  if (CC_SHA256(data.bytes, (CC_LONG)data.length, digest) == NULL) {
    return nil;
  }
  static const char digits[] = "0123456789abcdef";
  char hex[CC_SHA256_DIGEST_LENGTH * 2U + 1U];
  for (NSUInteger index = 0U; index < sizeof(digest); ++index) {
    hex[index * 2U] = digits[digest[index] >> 4U];
    hex[index * 2U + 1U] = digits[digest[index] & UINT8_C(0x0F)];
  }
  hex[sizeof(hex) - 1U] = '\0';
  return [NSString stringWithUTF8String:hex];
}

static BOOL core_wave_save_payload_matches(
    NSData *payload, LFCoreWaveSavePayloadFormat format, uint16_t counter) {
  const NSUInteger extent = format == LFCoreWaveSavePayloadSMS ? 32768U
      : format == LFCoreWaveSavePayloadGameGear ? 128U : 8192U;
  if (payload.length != extent) {
    return NO;
  }
  const uint8_t *bytes = payload.bytes;
  switch (format) {
    case LFCoreWaveSavePayloadSMS:
      if (bytes[0] != UINT8_C(0xA5) || bytes[1] != UINT8_C(0x5A) ||
          bytes[2] != (uint8_t)counter) {
        return NO;
      }
      for (NSUInteger index = 3U; index < extent; ++index) {
        if (bytes[index] != UINT8_C(0xFF)) {
          return NO;
        }
      }
      return YES;
    case LFCoreWaveSavePayloadGameGear:
      if (bytes[0] != UINT8_C(0x34) || bytes[1] != UINT8_C(0x12) ||
          bytes[2] != (uint8_t)counter || bytes[3] != 0U) {
        return NO;
      }
      for (NSUInteger index = 4U; index < extent; ++index) {
        if (bytes[index] != UINT8_C(0xFF)) {
          return NO;
        }
      }
      return YES;
    case LFCoreWaveSavePayloadGenesis:
      if (bytes[0] != (uint8_t)(counter >> 8U) ||
          bytes[1] != (uint8_t)counter) {
        return NO;
      }
      for (NSUInteger index = 2U; index < extent; ++index) {
        if (bytes[index] != 0U) {
          return NO;
        }
      }
      return YES;
  }
  return NO;
}

static NSData *core_wave_copy_battery_media(
    LFHostSession *session, NSString **identityOut, NSUInteger *extentOut) {
  dispatch_semaphore_t copied = dispatch_semaphore_create(0);
  __block NSData *payload = nil;
  __block NSString *identity = nil;
  __block NSUInteger extent = 0U;
  [session copyBatteryMediaForTestingWithCompletion:
      ^(NSData *bytes, NSString *mediaIdentity, NSUInteger mediaExtent) {
        payload = [bytes copy];
        identity = [mediaIdentity copy];
        extent = mediaExtent;
        dispatch_semaphore_signal(copied);
      }];
  if (dispatch_semaphore_wait(
          copied,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8U * NSEC_PER_SEC))) !=
      0) {
    return nil;
  }
  if (identityOut != NULL) {
    *identityOut = identity;
  }
  if (extentOut != NULL) {
    *extentOut = extent;
  }
  return payload;
}

static LFHostSession *core_wave_open_save_session(
    NSString *path, BOOL genesisSRAM, NSString *expectedDigest,
    NSString *expectedConfiguration, NSURL *saveRoot,
    NSMutableArray<NSNumber *> *events, dispatch_queue_t callbackQueue,
    NSString *queueName, LFHostBatterySaveOutcomeHandler outcomeHandler,
    BOOL *openedOut, NSInteger *errorCodeOut) {
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:callbackQueue
                clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *audio, NSUInteger capacity,
                        uint32_t inputButtons) {
    (void)frame;
    (void)audio;
    (void)capacity;
    (void)inputButtons;
    @synchronized(events) {
      [events addObject:@((NSUInteger)event)];
    }
  }];
  if (session == nil || ![session enableManualTimerDeliveryForTesting] ||
      ![session setBatterySaveRootURLForTesting:saveRoot]) {
    return nil;
  }
  if (outcomeHandler != nil) {
    [session setBatterySaveOutcomeHandler:outcomeHandler];
  }
  (void)queueName;
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block BOOL opened = NO;
  __block NSInteger errorCode = 0;
  [session openSelectedContentAtPath:path
                         genesisSRAM:genesisSRAM
               expectedContentDigest:expectedDigest
            expectedConfigurationID:expectedConfiguration
                          completion:^(BOOL success, NSError *error) {
    opened = success;
    errorCode = error != nil ? error.code : 0;
    dispatch_semaphore_signal(completed);
  }];
  const BOOL didComplete = dispatch_semaphore_wait(
      completed,
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8U * NSEC_PER_SEC))) == 0;
  if (openedOut != NULL) {
    *openedOut = didComplete && opened;
  }
  if (errorCodeOut != NULL) {
    *errorCodeOut = didComplete ? errorCode : -1;
  }
  if (!didComplete || !opened || errorCode != 0 ||
      ![session.activeConfigurationID isEqualToString:expectedConfiguration] ||
      ![session.contentDigest isEqualToString:expectedDigest] ||
      !start_metadata_test_session(session)) {
    return session;
  }
  return session;
}

static BOOL core_wave_advance_save_until(
    LFHostSession *session, LFCoreWaveSavePayloadFormat format,
    uint16_t expectedCounter, NSString *expectedIdentity,
    NSUInteger expectedExtent, NSData **payloadOut) {
  NSData *payload = nil;
  NSString *mediaIdentity = nil;
  NSUInteger mediaExtent = 0U;
  for (NSUInteger attempt = 0U; attempt < 12U; ++attempt) {
    payload = core_wave_copy_battery_media(session, &mediaIdentity,
                                            &mediaExtent);
    if ([mediaIdentity isEqualToString:expectedIdentity] &&
        mediaExtent == expectedExtent &&
        core_wave_save_payload_matches(payload, format, expectedCounter)) {
      if (payloadOut != NULL) {
        *payloadOut = payload;
      }
      return YES;
    }
    if (attempt + 1U < 12U && !advance_metadata_test_session(session, NULL)) {
      return NO;
    }
  }
  const uint8_t *bytes = payload.bytes;
  (void)fprintf(stderr,
                "host_core_wave_save_restart: payload target=%u identity=%s extent=%lu length=%lu prefix=%02x%02x%02x%02x\n",
                expectedCounter,
                mediaIdentity.UTF8String != NULL ? mediaIdentity.UTF8String
                                                 : "(nil)",
                (unsigned long)mediaExtent, (unsigned long)payload.length,
                bytes != NULL && payload.length > 0U ? bytes[0] : 0U,
                bytes != NULL && payload.length > 1U ? bytes[1] : 0U,
                bytes != NULL && payload.length > 2U ? bytes[2] : 0U,
                bytes != NULL && payload.length > 3U ? bytes[3] : 0U);
  return NO;
}

static BOOL run_core_wave_save_phase(
    NSString *path, NSData *contentBytes, BOOL genesisSRAM,
    LFCoreWaveSavePayloadFormat format, NSString *profileID,
    NSString *configurationID, NSString *mediaIdentity, NSUInteger mediaExtent,
    NSURL *saveRoot, uint16_t priorCounter, uint16_t nextCounter,
    BOOL injectWriteFailure) {
  NSError *error = nil;
  LFHostBatterySaveIdentity *identity = [[LFHostBatterySaveIdentity alloc]
      initWithProfileID:profileID
      configurationID:configurationID
      contentBytes:contentBytes
      mediaIdentity:mediaIdentity
      mediaExtent:mediaExtent
      error:&error];
  LFHostBatterySaveStore *store = identity != nil
      ? [[LFHostBatterySaveStore alloc] initWithRootURL:saveRoot error:&error]
      : nil;
  NSData *recordBefore = store != nil
      ? [store readPayloadForIdentity:identity error:&error]
      : nil;
  const BOOL recordBeforeValid = error == nil &&
      (priorCounter == 0U
           ? recordBefore == nil
           : core_wave_save_payload_matches(recordBefore, format,
                                             priorCounter));
  if (identity == nil || store == nil || !recordBeforeValid) {
    (void)fprintf(stderr,
                  "host_core_wave_save_restart: setup profile=%s identity=%d store=%d error=%s prior=%u record=%lu\n",
                  profileID.UTF8String, identity != nil, store != nil,
                  error.localizedDescription.UTF8String != NULL
                      ? error.localizedDescription.UTF8String
                      : "(none)",
                  priorCounter, (unsigned long)recordBefore.length);
    return NO;
  }
  NSURL *recordURL = [saveRoot URLByAppendingPathComponent:
      [identity.fileKey stringByAppendingPathExtension:@"lfsave"]
                                                 isDirectory:NO];
  NSData *recordFileBefore = recordBefore == nil
      ? nil
      : [NSData dataWithContentsOfURL:recordURL options:0U error:&error];
  if ((recordBefore != nil && (recordFileBefore == nil || error != nil)) ||
      error != nil) {
    return NO;
  }

  dispatch_queue_t callbackQueue = dispatch_queue_create(
      "org.libfuturo.host.core-wave.save.callbacks", DISPATCH_QUEUE_SERIAL);
  NSMutableArray<NSNumber *> *events = [NSMutableArray array];
  __block NSUInteger outcomeCount = 0U;
  __block LFHostBatterySaveOutcome observedOutcome = 0U;
  LFHostBatterySaveOutcomeHandler outcomeHandler = injectWriteFailure
      ? ^(LFHostBatterySaveOutcome outcome, NSError *outcomeError) {
          (void)outcomeError;
          ++outcomeCount;
          observedOutcome = outcome;
        }
      : nil;
  BOOL opened = NO;
  NSInteger errorCode = 0;
  LFHostSession *session = core_wave_open_save_session(
      path, genesisSRAM, core_wave_sha256_hex(contentBytes),
      configurationID, saveRoot, events, callbackQueue,
      @"org.libfuturo.host.core-wave.save", outcomeHandler,
      &opened, &errorCode);
  if (session == nil || !opened || errorCode != 0) {
    (void)stop_metadata_test_session(session, callbackQueue);
    return NO;
  }
  NSData *livePayload = nil;
  const BOOL reached = core_wave_advance_save_until(
      session, format, nextCounter, mediaIdentity, mediaExtent, &livePayload);
  if (injectWriteFailure && reached) {
    [LFHostBatterySaveStore failNextWriteBeforeRenameForTesting];
  }
  const BOOL stopped = stop_metadata_test_session(session, callbackQueue);
  const NSUInteger importIndex = dmg_battery_event_index(
      events, LFHostSessionEventBatteryImportFinished);
  const NSUInteger advanceIndex = dmg_battery_event_index(
      events, LFHostSessionEventCoreAdvanceStarted);
  const NSUInteger exportIndex = dmg_battery_event_index(
      events, LFHostSessionEventBatteryExportFinished);
  const NSUInteger destroyIndex = dmg_battery_event_index(
      events, LFHostSessionEventInstanceDestroyed);
  NSData *savedPayload = [store readPayloadForIdentity:identity error:&error];
  NSData *recordFileAfter = [NSData dataWithContentsOfURL:recordURL
                                                   options:0U
                                                     error:&error];
  const BOOL importOrder = priorCounter == 0U
      ? importIndex == NSNotFound && advanceIndex != NSNotFound
      : importIndex != NSNotFound && advanceIndex != NSNotFound &&
            importIndex < advanceIndex;
  const BOOL exportOrder = injectWriteFailure
      ? exportIndex == NSNotFound && outcomeCount == 1U &&
            observedOutcome == LFHostBatterySaveOutcomeWriteFailed &&
            [recordFileAfter isEqualToData:recordFileBefore] &&
            core_wave_save_payload_matches(savedPayload, format, priorCounter)
      : exportIndex != NSNotFound && exportIndex < destroyIndex &&
            core_wave_save_payload_matches(savedPayload, format, nextCounter) &&
            [savedPayload isEqualToData:livePayload];
  const BOOL passed = reached && stopped && importOrder &&
      destroyIndex != NSNotFound && exportOrder && error == nil;
  if (!passed) {
    (void)fprintf(stderr,
                  "host_core_wave_save_restart: profile=%s prior=%u next=%u open=%d error=%ld reached=%d import=%lu advance=%lu export=%lu destroy=%lu stop=%d save=%d failure-injected=%d outcome=%lu\n",
                  profileID.UTF8String, priorCounter, nextCounter, opened,
                  (long)errorCode, reached, (unsigned long)importIndex,
                  (unsigned long)advanceIndex, (unsigned long)exportIndex,
                  (unsigned long)destroyIndex, stopped,
                  savedPayload != nil, injectWriteFailure,
                  (unsigned long)observedOutcome);
  }
  return passed;
}

static BOOL run_core_wave_unclassified_media_control(
    NSString *directory, NSURL *rootURL) {
  uint8_t bytes[LF_COGMASTER_GG_FIXTURE_ROM_BYTES];
  NSString *path = nil;
  if (lf_build_cogmaster_gg_input_fixture(bytes, sizeof(bytes)) !=
          sizeof(bytes) ||
      !core_wave_write_fixture(directory, @"core-wave-unclassified.gg", bytes,
                               sizeof(bytes), &path)) {
    return NO;
  }
  dispatch_queue_t queue = dispatch_queue_create(
      "org.libfuturo.host.core-wave.unclassified", DISPATCH_QUEUE_SERIAL);
  NSMutableArray<NSNumber *> *events = [NSMutableArray array];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  LFHostSession *session = core_wave_open_save_session(
      path, NO, core_wave_sha256_hex([NSData dataWithBytes:bytes
                                                   length:sizeof(bytes)]),
      @"gg-export-ntsc-native-fm-off", rootURL, events, queue,
      @"org.libfuturo.host.core-wave.unclassified", nil, &opened,
      &errorCode);
  const BOOL stopped = stop_metadata_test_session(session, queue);
  NSArray<NSURL *> *items = [[NSFileManager defaultManager]
      contentsOfDirectoryAtURL:rootURL
      includingPropertiesForKeys:nil
                         options:NSDirectoryEnumerationSkipsHiddenFiles
                           error:nil];
  const BOOL passed = session != nil && opened && errorCode == 0 && stopped &&
      dmg_battery_event_index(events,
          LFHostSessionEventBatteryImportFinished) == NSNotFound &&
      dmg_battery_event_index(events,
          LFHostSessionEventBatteryExportFinished) == NSNotFound &&
      items.count == 0U;
  if (!passed) {
    (void)fprintf(stderr,
                  "host_core_wave_save_restart: unclassified-control session=%d open=%d error=%ld stopped=%d import=%lu export=%lu files=%lu\n",
                  session != nil, opened, (long)errorCode, stopped,
                  (unsigned long)dmg_battery_event_index(
                      events, LFHostSessionEventBatteryImportFinished),
                  (unsigned long)dmg_battery_event_index(
                      events, LFHostSessionEventBatteryExportFinished),
                  (unsigned long)items.count);
  }
  return passed;
}

static BOOL run_core_wave_linear_genesis_control(
    NSString *directory, NSURL *rootURL) {
  uint8_t bytes[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES];
  NSString *path = nil;
  if (lf_build_genewhip_sram_fixture(bytes, sizeof(bytes)) != sizeof(bytes) ||
      !core_wave_write_fixture(directory, @"core-wave-linear.bin", bytes,
                               sizeof(bytes), &path)) {
    return NO;
  }
  dispatch_queue_t queue = dispatch_queue_create(
      "org.libfuturo.host.core-wave.linear-save-control",
      DISPATCH_QUEUE_SERIAL);
  NSMutableArray<NSNumber *> *events = [NSMutableArray array];
  BOOL opened = NO;
  NSInteger errorCode = 0;
  NSData *content = [NSData dataWithBytes:bytes length:sizeof(bytes)];
  LFHostSession *session = core_wave_open_save_session(
      path, NO, core_wave_sha256_hex(content),
      @"genewhip-va3-ntsc-u-linear", rootURL, events, queue,
      @"org.libfuturo.host.core-wave.linear-save-control", nil,
      &opened, &errorCode);
  const BOOL stopped = stop_metadata_test_session(session, queue);
  NSArray<NSURL *> *items = [[NSFileManager defaultManager]
      contentsOfDirectoryAtURL:rootURL
      includingPropertiesForKeys:nil
                         options:NSDirectoryEnumerationSkipsHiddenFiles
                           error:nil];
  /* The same SRAM-writing program is deliberately opened with the linear
     route. Its first SRAM access is unsupported, so the session refuses
     before it can create or import a save record. */
  const BOOL passed = session != nil && !opened &&
      errorCode == LFHostSessionErrorAdvance && stopped &&
      dmg_battery_event_index(events,
          LFHostSessionEventBatteryImportFinished) == NSNotFound &&
      dmg_battery_event_index(events,
          LFHostSessionEventBatteryExportFinished) == NSNotFound &&
      items.count == 0U;
  if (!passed) {
    (void)fprintf(stderr,
                  "host_core_wave_save_restart: linear-control session=%d open=%d error=%ld stopped=%d import=%lu export=%lu files=%lu\n",
                  session != nil, opened, (long)errorCode, stopped,
                  (unsigned long)dmg_battery_event_index(
                      events, LFHostSessionEventBatteryImportFinished),
                  (unsigned long)dmg_battery_event_index(
                      events, LFHostSessionEventBatteryExportFinished),
                  (unsigned long)items.count);
  }
  return passed;
}

static BOOL run_core_wave_restart_digest_guard(
    NSString *path, NSString *expectedConfiguration, BOOL genesisSRAM,
    NSURL *saveRoot, NSInteger expectedError) {
  dispatch_queue_t queue = dispatch_queue_create(
      "org.libfuturo.host.core-wave.restart-guard", DISPATCH_QUEUE_SERIAL);
  NSMutableArray<NSNumber *> *events = [NSMutableArray array];
  LFHostSession *session = [[LFHostSession alloc]
      initWithFrameHandler:^(LFHostFrame *frame) { (void)frame; }
        callbackQueue:queue
                clock:nil
             observer:^(LFHostSessionEvent event, LFHostFrame *frame,
                        NSData *audio, NSUInteger capacity,
                        uint32_t inputButtons) {
    (void)frame;
    (void)audio;
    (void)capacity;
    (void)inputButtons;
    @synchronized(events) {
      [events addObject:@((NSUInteger)event)];
    }
  }];
  if (session == nil || ![session enableManualTimerDeliveryForTesting] ||
      ![session setBatterySaveRootURLForTesting:saveRoot]) {
    return NO;
  }
  dispatch_semaphore_t completed = dispatch_semaphore_create(0);
  __block NSInteger errorCode = 0;
  [session openSelectedContentAtPath:path
                         genesisSRAM:genesisSRAM
               expectedContentDigest:
                   @"0000000000000000000000000000000000000000000000000000000000000000"
            expectedConfigurationID:expectedConfiguration
                          completion:^(BOOL success, NSError *error) {
    errorCode = success ? 0 : (error != nil ? error.code : -1);
    dispatch_semaphore_signal(completed);
  }];
  const BOOL didComplete = dispatch_semaphore_wait(
      completed,
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8U * NSEC_PER_SEC))) == 0;
  const BOOL stopped = stop_metadata_test_session(session, queue);
  NSArray<NSURL *> *items = [[NSFileManager defaultManager]
      contentsOfDirectoryAtURL:saveRoot
      includingPropertiesForKeys:nil
                         options:NSDirectoryEnumerationSkipsHiddenFiles
                           error:nil];
  return didComplete && errorCode == expectedError && stopped &&
      dmg_battery_event_index(events, LFHostSessionEventInstanceCreated) ==
          NSNotFound &&
      dmg_battery_event_index(events,
          LFHostSessionEventBatteryImportFinished) == NSNotFound &&
      items.count == 0U;
}

static int run_core_wave_save_restart(NSString *ggFixturePath,
                                      NSString *smsFixturePath) {
  NSError *error = nil;
  NSData *ggBytes = [NSData dataWithContentsOfFile:ggFixturePath
                                             options:0U
                                               error:&error];
  NSData *smsBytes = [NSData dataWithContentsOfFile:smsFixturePath
                                              options:0U
                                                error:&error];
  uint8_t genesisROM[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES];
  if (ggBytes.length != 65536U || smsBytes.length != 65536U ||
      error != nil ||
      lf_build_genewhip_sram_fixture(genesisROM, sizeof(genesisROM)) !=
          sizeof(genesisROM)) {
    return fail("core-wave battery fixture setup");
  }
  NSData *genesisBytes = [NSData dataWithBytes:genesisROM
                                        length:sizeof(genesisROM)];
  NSString *directory = [NSTemporaryDirectory()
      stringByAppendingPathComponent:[NSUUID UUID].UUIDString];
  NSFileManager *fileManager = [NSFileManager defaultManager];
  if (![fileManager createDirectoryAtPath:directory
              withIntermediateDirectories:NO
                               attributes:nil
                                    error:&error]) {
    return fail("core-wave battery scratch creation");
  }
  NSString *genesisPath = nil;
  const BOOL genesisWritten = core_wave_write_fixture(
      directory, @"core-wave-sram.bin", genesisROM, sizeof(genesisROM),
      &genesisPath);
  NSURL *ggRoot = [NSURL fileURLWithPath:
      [directory stringByAppendingPathComponent:@"gg-save"] isDirectory:YES];
  NSURL *smsRoot = [NSURL fileURLWithPath:
      [directory stringByAppendingPathComponent:@"sms-save"] isDirectory:YES];
  NSURL *genesisRoot = [NSURL fileURLWithPath:
      [directory stringByAppendingPathComponent:@"genesis-save"]
                                    isDirectory:YES];
  NSURL *unknownRoot = [NSURL fileURLWithPath:
      [directory stringByAppendingPathComponent:@"unknown-save"]
                                    isDirectory:YES];
  NSURL *linearRoot = [NSURL fileURLWithPath:
      [directory stringByAppendingPathComponent:@"linear-save"]
                                    isDirectory:YES];
  for (NSURL *root in @[ggRoot, smsRoot, genesisRoot, unknownRoot, linearRoot]) {
    if (![fileManager createDirectoryAtURL:root
               withIntermediateDirectories:NO
                                attributes:nil
                                     error:&error]) {
      (void)[fileManager removeItemAtPath:directory error:nil];
      return fail("core-wave battery store root creation");
    }
  }

  const BOOL digestGuard = run_core_wave_restart_digest_guard(
      ggFixturePath, @"gg-export-ntsc-native-fm-off", NO, unknownRoot,
      LFHostSessionErrorContentChanged);
  const BOOL ggFresh = run_core_wave_save_phase(
      ggFixturePath, ggBytes, NO, LFCoreWaveSavePayloadGameGear,
      @"cogmaster-gg-ntsc-v1", @"gg-export-ntsc-native-fm-off",
      @"cogmaster-gg-sega-eeprom-v1", 128U, ggRoot, 0U, 1U, NO);
  const BOOL ggFailedUpdate = ggFresh && run_core_wave_save_phase(
      ggFixturePath, ggBytes, NO, LFCoreWaveSavePayloadGameGear,
      @"cogmaster-gg-ntsc-v1", @"gg-export-ntsc-native-fm-off",
      @"cogmaster-gg-sega-eeprom-v1", 128U, ggRoot, 1U, 2U, YES);
  const BOOL ggRecovered = ggFailedUpdate && run_core_wave_save_phase(
      ggFixturePath, ggBytes, NO, LFCoreWaveSavePayloadGameGear,
      @"cogmaster-gg-ntsc-v1", @"gg-export-ntsc-native-fm-off",
      @"cogmaster-gg-sega-eeprom-v1", 128U, ggRoot, 1U, 2U, NO);
  const BOOL smsFirst = run_core_wave_save_phase(
      smsFixturePath, smsBytes, NO, LFCoreWaveSavePayloadSMS,
      @"cogmaster-sms-ntsc-v1", @"sms2-export-ntsc-fm-off",
      @"cogmaster-sms-sega-sram-v1", 32768U, smsRoot, 0U, 1U, NO);
  const BOOL smsRestored = smsFirst && run_core_wave_save_phase(
      smsFixturePath, smsBytes, NO, LFCoreWaveSavePayloadSMS,
      @"cogmaster-sms-ntsc-v1", @"sms2-export-ntsc-fm-off",
      @"cogmaster-sms-sega-sram-v1", 32768U, smsRoot, 1U, 2U, NO);
  const BOOL genesisFirst = genesisWritten && run_core_wave_save_phase(
      genesisPath, genesisBytes, YES, LFCoreWaveSavePayloadGenesis,
      @"genewhip-ntsc-v1", @"genewhip-va3-ntsc-u-sram8k",
      @"genewhip-sram8k-v1", 8192U, genesisRoot, 0U, 1U, NO);
  const BOOL genesisRestored = genesisFirst && run_core_wave_save_phase(
      genesisPath, genesisBytes, YES, LFCoreWaveSavePayloadGenesis,
      @"genewhip-ntsc-v1", @"genewhip-va3-ntsc-u-sram8k",
      @"genewhip-sram8k-v1", 8192U, genesisRoot, 1U, 2U, NO);
  const BOOL unknownRefused = run_core_wave_unclassified_media_control(
      directory, unknownRoot);
  const BOOL linearRefused = run_core_wave_linear_genesis_control(
      directory, linearRoot);
  const BOOL cleaned = [fileManager removeItemAtPath:directory error:&error] &&
      error == nil;
  const BOOL passed = digestGuard && ggFresh && ggFailedUpdate && ggRecovered &&
      smsFirst && smsRestored && genesisFirst && genesisRestored &&
      unknownRefused && linearRefused && cleaned;
  if (!passed) {
    (void)fprintf(stderr,
                  "host_core_wave_save_restart: digest-guard=%d gg=%d,%d,%d sms=%d,%d genesis=%d,%d unknown-refused=%d linear-refused=%d cleanup=%d\n",
                  digestGuard, ggFresh, ggFailedUpdate, ggRecovered,
                  smsFirst, smsRestored, genesisFirst, genesisRestored,
                  unknownRefused, linearRefused, cleaned);
    return EXIT_FAILURE;
  }
  (void)puts("host_core_wave_save_restart: guest-continuation=SMS,GG,Genesis import-before-first-advance=pass reset-digest-guard=pass failed-update=prior-record-preserved unknown-media=refused linear-Genesis=no-save result=pass");
  return EXIT_SUCCESS;
}
/* Old-pin golden saves. `write` keeps the GG, SMS and Genesis store roots
   under a new directory; `read` runs the next guest step on a copy of each, so
   a later build proves it imports the old bytes without touching them. */
static int run_core_wave_save_golden(BOOL writing, NSString *golden,
                                     NSString *ggFixturePath,
                                     NSString *smsFixturePath) {
  NSFileManager *fileManager = [NSFileManager defaultManager];
  NSData *ggBytes = [NSData dataWithContentsOfFile:ggFixturePath];
  NSData *smsBytes = [NSData dataWithContentsOfFile:smsFixturePath];
  uint8_t genesisROM[LF_GENEWHIP_SRAM_FIXTURE_ROM_BYTES];
  if (!golden.isAbsolutePath || ggBytes.length != 65536U ||
      smsBytes.length != 65536U ||
      lf_build_genewhip_sram_fixture(genesisROM, sizeof(genesisROM)) !=
          sizeof(genesisROM)) {
    return fail("core-wave golden setup");
  }
  NSData *genesisBytes = [NSData dataWithBytes:genesisROM
                                        length:sizeof(genesisROM)];
  NSString *scratch = [NSTemporaryDirectory()
      stringByAppendingPathComponent:[NSUUID UUID].UUIDString];
  NSString *genesisPath = nil;
  if (![fileManager createDirectoryAtPath:scratch
              withIntermediateDirectories:NO
                               attributes:nil
                                    error:nil] ||
      !core_wave_write_fixture(scratch, @"core-wave-sram.bin", genesisROM,
                               sizeof(genesisROM), &genesisPath) ||
      (writing && ![fileManager createDirectoryAtPath:golden
                          withIntermediateDirectories:NO
                                           attributes:nil
                                                error:nil])) {
    (void)[fileManager removeItemAtPath:scratch error:nil];
    return fail("core-wave golden directory");
  }
  BOOL allPassed = YES;
  for (NSString *name in @[ @"gg", @"sms", @"genesis" ]) {
    NSString *kept = [golden stringByAppendingPathComponent:
        [name stringByAppendingString:@"-save"]];
    NSString *root = writing ? kept
                             : [scratch stringByAppendingPathComponent:
                                   [name stringByAppendingString:@"-copy"]];
    BOOL ready = writing
        ? [fileManager createDirectoryAtPath:root
                 withIntermediateDirectories:NO
                                  attributes:nil
                                       error:nil]
        : [fileManager copyItemAtPath:kept toPath:root error:nil];
    NSURL *rootURL = [NSURL fileURLWithPath:root isDirectory:YES];
    const uint16_t prior = writing ? 0U : 1U;
    const uint16_t next = writing ? 1U : 2U;
    BOOL passed = NO;
    if (ready && [name isEqualToString:@"gg"]) {
      passed = run_core_wave_save_phase(
          ggFixturePath, ggBytes, NO, LFCoreWaveSavePayloadGameGear,
          @"cogmaster-gg-ntsc-v1", @"gg-export-ntsc-native-fm-off",
          @"cogmaster-gg-sega-eeprom-v1", 128U, rootURL, prior, next, NO);
    } else if (ready && [name isEqualToString:@"sms"]) {
      passed = run_core_wave_save_phase(
          smsFixturePath, smsBytes, NO, LFCoreWaveSavePayloadSMS,
          @"cogmaster-sms-ntsc-v1", @"sms2-export-ntsc-fm-off",
          @"cogmaster-sms-sega-sram-v1", 32768U, rootURL, prior, next, NO);
    } else if (ready) {
      passed = run_core_wave_save_phase(
          genesisPath, genesisBytes, YES, LFCoreWaveSavePayloadGenesis,
          @"genewhip-ntsc-v1", @"genewhip-va3-ntsc-u-sram8k",
          @"genewhip-sram8k-v1", 8192U, rootURL, prior, next, NO);
    }
    (void)printf("golden: player-%s %s\n", name.UTF8String,
                 !passed ? "refused" : writing ? "written" : "loaded");
    allPassed = allPassed && passed;
  }
  (void)[fileManager removeItemAtPath:scratch error:nil];
  return allPassed ? EXIT_SUCCESS : EXIT_FAILURE;
}
#endif

#if defined(LF_HOST_CORE_WAVE)
static int emit_core_wave_fixture(const char *profile, const char *outputPath) {
  NSString *path = [NSString stringWithUTF8String:outputPath];
  if (!path.isAbsolutePath) {
    return fail("core-wave fixture output requires an absolute path");
  }
  NSUInteger size = 0U;
  if (strcmp(profile, "sms") == 0) {
    size = LF_COGMASTER_SMS_FIXTURE_ROM_BYTES;
  } else if (strcmp(profile, "gg") == 0) {
    size = LF_COGMASTER_GG_FIXTURE_ROM_BYTES;
  } else if (strcmp(profile, "genesis") == 0) {
    size = LF_GENEWHIP_FIXTURE_ROM_BYTES;
  } else {
    return fail("unknown core-wave fixture profile");
  }
  NSMutableData *fixture = [NSMutableData dataWithLength:size];
  size_t emitted = 0U;
  if (strcmp(profile, "sms") == 0) {
    emitted = lf_build_cogmaster_sms_fixture(fixture.mutableBytes, size);
  } else if (strcmp(profile, "gg") == 0) {
    emitted = lf_build_cogmaster_gg_fixture(fixture.mutableBytes, size);
  } else {
    emitted = lf_build_genewhip_fixture(fixture.mutableBytes, size, 0U);
  }
  if (emitted != size ||
      ![fixture writeToFile:path options:NSDataWritingWithoutOverwriting error:nil]) {
    return fail("core-wave fixture could not be emitted");
  }
  (void)printf("host_core_wave_fixture: profile=%s bytes=%zu result=pass\n",
               profile, emitted);
  return EXIT_SUCCESS;
}
#endif

int main(int argc, const char *argv[]) {
  @autoreleasepool {
#if defined(LF_HOST_DUAL_PROFILE)
#if defined(LF_HOST_CORE_WAVE)
#if defined(LF_HOST_TWENTYSIXHUNDO)
    if (argc == 3 && strcmp(argv[1], "--atari2600-admission") == 0) {
      return run_atari2600_admission([NSString stringWithUTF8String:argv[2]]);
    }
#endif
    if (argc == 4 && strcmp(argv[1], "--emit-core-wave-fixture") == 0) {
      return emit_core_wave_fixture(argv[2], argv[3]);
    }
    if (argc == 3 && strcmp(argv[1], "--emit-core-wave-smoke-fixture") == 0) {
      return emit_core_wave_fixture("sms", argv[2]);
    }
    if (argc == 3 && argv[1] != NULL &&
        strcmp(argv[1], "--sms-admission") == 0) {
      return run_sms_admission(argv[2]);
    }
    if (argc == 2 && strcmp(argv[1], "--core-wave-input") == 0) {
      return run_core_wave_session_suite(@"input");
    }
    if (argc == 2 && strcmp(argv[1], "--core-wave-presentation") == 0) {
      return run_core_wave_session_suite(@"presentation");
    }
    if (argc == 6 && strcmp(argv[1], "--core-wave-save-golden") == 0 &&
        (strcmp(argv[2], "write") == 0 || strcmp(argv[2], "read") == 0)) {
      return run_core_wave_save_golden(
          strcmp(argv[2], "write") == 0,
          [NSString stringWithUTF8String:argv[3]],
          [NSString stringWithUTF8String:argv[4]],
          [NSString stringWithUTF8String:argv[5]]);
    }
    if (argc == 4 && argv[1] != NULL && argv[2] != NULL &&
        argv[3] != NULL &&
        strcmp(argv[1], "--core-wave-save-restart") == 0) {
      return run_core_wave_save_restart(
          [NSString stringWithUTF8String:argv[2]],
          [NSString stringWithUTF8String:argv[3]]);
    }
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
    if (argc == 3 && argv[1] != NULL &&
        strcmp(argv[1], "--nes-session") == 0) {
      return run_nes_installed_session(argv[2]);
    }
#else
    if (argc == 2 && strcmp(argv[1], "--regular-nes-admission") == 0) {
      return check_regular_nes_admission();
    }
#endif
    if (argc == 3 && argv[1] != NULL &&
        strcmp(argv[1], "--emit-dmg-stop-fixture") == 0 &&
        argv[2] != NULL && argv[2][0] != '\0') {
      NSString *path = [NSString stringWithUTF8String:argv[2]];
      if (!write_dmg_stop_fixture(path)) {
        return fail("STOP fixture emission");
      }
      (void)printf("host_dmg_fixture: kind=stop-wake bytes=32768 output=build-only result=pass\n");
      return EXIT_SUCCESS;
    }
    if (argc == 3 && argv[1] != NULL &&
        strcmp(argv[1], "--emit-dmg-audio-fixture") == 0 &&
        argv[2] != NULL && argv[2][0] != '\0') {
      NSString *path = [NSString stringWithUTF8String:argv[2]];
      if (!write_dmg_audio_fixture(path)) {
        return fail("audio fixture emission");
      }
      (void)printf("host_dmg_fixture: kind=audio bytes=32768 output=build-only result=pass\n");
      return EXIT_SUCCESS;
    }
    if (argc == 3 && argv[1] != NULL &&
        strcmp(argv[1], "--dmg-battery-session") == 0 &&
        argv[2] != NULL && argv[2][0] != '\0') {
      return run_dmg_battery_session_persistence(
          [NSString stringWithUTF8String:argv[2]])
          ? EXIT_SUCCESS
          : EXIT_FAILURE;
    }
    if (argc == 6 && argv[1] != NULL &&
        strcmp(argv[1], "--dmg-battery-restart-stage") == 0) {
      return run_dmg_battery_restart_stage(
          [NSString stringWithUTF8String:argv[2]],
          [NSString stringWithUTF8String:argv[3]],
          [NSString stringWithUTF8String:argv[4]],
          [NSString stringWithUTF8String:argv[5]]);
    }
    if (argc == 7 && argv[1] != NULL &&
        strcmp(argv[1], "--dmg-session") == 0) {
      return run_dmg_profile_session(argv[2], argv[3], argv[4], argv[5],
                                     argv[6]);
    }
#endif
#if defined(LF_HOST_PROFILE_PAL)
    if (argc != 2 || argv[1] == NULL || argv[1][0] == '\0') {
      return fail("PAL fixture argument");
    }
    return run_pal_profile_lifecycle_test(argv[1]);
#else
    if (argc != 2 || argv[1] == NULL || argv[1][0] == '\0') {
      return fail("fixture argument");
    }
    if (verify_audio_metadata() != 0) {
      return EXIT_FAILURE;
    }

    const dispatch_time_t tracerDeadline =
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10U * NSEC_PER_SEC));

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

    if (dispatch_semaphore_wait(stopped, tracerDeadline) != 0) {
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

    if (verify_metadata_sessions(fixturePath, callbackQueue,
                                 tracerDeadline) != 0) {
      return EXIT_FAILURE;
    }

    (void)printf("host_tracer: profile=muhtari-ntsc-v1 startup=partial "
                 "steady=pass pcm=pass immutable=pass capacity=801 "
                 "serialized=pass overlap=pass ownership=pass destroy=once result=pass\n");
    return EXIT_SUCCESS;
#endif
  }
}
