/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTSESSIONTESTING_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTSESSIONTESTING_H

#if !defined(LF_HOST_SESSION_TESTING)
#error "LFHostSessionTesting.h is available only to host test targets"
#endif

#import "LFHost.h"
#import "LFContentReader.h"

#include <libfuturo/libfuturo.h>

NS_ASSUME_NONNULL_BEGIN

typedef uint64_t (^LFHostClock)(void);
typedef void * _Nullable (^LFHostOutputAllocator)(size_t count, size_t size);
typedef void (^LFHostSessionRequestMutation)(lf_run_request *request);
typedef void (^LFHostSessionVideoMutation)(uint8_t *videoData,
                                           size_t videoLength);
typedef void (^LFHostSessionAdvanceAttemptCompletion)(
    BOOL advanced, lf_status inputStatus, lf_status advanceStatus,
    lf_run_result result, uint32_t sampledButtons, BOOL selectPending);
typedef void (^LFHostSessionBatteryMediaCompletion)(
    NSData *_Nullable payload, NSString *_Nullable mediaIdentity,
    NSUInteger mediaExtent);

typedef NS_ENUM(NSUInteger, LFHostSessionEvent) {
  LFHostSessionEventAdvanceStarted = 1,
  LFHostSessionEventAdvanceFinished = 2,
  LFHostSessionEventInstanceDestroyed = 3,
  LFHostSessionEventContentReleased = 4,
  LFHostSessionEventInstanceCreated = 5,
  LFHostSessionEventLoadStarted = 6,
  LFHostSessionEventLoadFinished = 7,
  LFHostSessionEventOutputBuffersAllocated = 8,
  LFHostSessionEventLoadAccepted = 9,
  LFHostSessionEventInputSampled = 10,
  LFHostSessionEventCoreAdvanceStarted = 11,
  LFHostSessionEventOutputBuffersReleased = 12,
  LFHostSessionEventFrameInvalidationScheduled = 13,
  LFHostSessionEventBatteryImportFinished = 14,
  LFHostSessionEventBatteryExportFinished = 15,
  LFHostSessionEventInputReceived = 16,
  LFHostSessionEventAudioOutputReady = 17,
  LFHostSessionEventAudioSubmitted = 18,
};

typedef void (^LFHostSessionObserver)(LFHostSessionEvent event,
                                      LFHostFrame *_Nullable frame,
                                      NSData *_Nullable audioSamples,
                                      NSUInteger audioCapacitySamples,
                                      uint32_t inputButtons);

typedef void (^LFHostSessionProfileMutation)(lf_profile *profile);
typedef void (^LFHostSessionResultMutation)(lf_run_result *result);

@interface LFHostSession (TestConstruction)
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                               clock:(nullable LFHostClock)clock
                            observer:(nullable LFHostSessionObserver)observer;
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                               clock:(nullable LFHostClock)clock
                            observer:(nullable LFHostSessionObserver)observer
                     outputAllocator:(nullable LFHostOutputAllocator)outputAllocator;
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                               clock:(nullable LFHostClock)clock
                            observer:(nullable LFHostSessionObserver)observer
                     outputAllocator:(nullable LFHostOutputAllocator)outputAllocator
                         audioOutput:(nullable LFAudioOutput *)audioOutput;
@end

@interface LFHostSession (Testing)
- (BOOL)enableManualTimerDeliveryForTesting;
- (BOOL)enableCatchUpFaultForTesting;
- (void)deliverTimerForTestingWithCompletion:(nullable dispatch_block_t)completion;
- (void)readTimingStateForTesting:
    (void (^)(uint64_t nextIndex, uint64_t deadline, BOOL active))completion;
- (BOOL)enableReplayEvidenceForTesting;
- (void)readPauseStateForTesting:(void (^)(BOOL paused))completion;
- (void)barrierOwnerForTesting:(dispatch_block_t)completion;
- (BOOL)armResultMutationForTesting:(LFHostSessionResultMutation)resultMutation;
- (BOOL)armRequestMutationForTesting:
    (LFHostSessionRequestMutation)requestMutation;
- (BOOL)armVideoMutationForTesting:
    (LFHostSessionVideoMutation)videoMutation;
- (void)readConsoleSelectPulseForTesting:(void (^)(BOOL pending))completion;
- (void)attemptAdvanceForTestingWithRequestMutation:
            (nullable LFHostSessionRequestMutation)requestMutation
    completion:(LFHostSessionAdvanceAttemptCompletion)completion;
- (BOOL)configureTestingBeforeOpenWithProfileMutation:
            (nullable LFHostSessionProfileMutation)profileMutation
    resultMutation:(nullable LFHostSessionResultMutation)resultMutation
      contentReader:(nullable LFContentReader *)contentReader;
- (BOOL)setBatterySaveRootURLForTesting:(NSURL *)rootURL;
- (void)copyBatteryMediaForTestingWithCompletion:
    (LFHostSessionBatteryMediaCompletion)completion;
#if defined(LF_HOST_DIAGNOSTICS)
/* Exercises the exact formatter the production diagnostics start path uses,
   against a caller-supplied profile record, so a non-launchable profile route
   can still prove identity derivation from real profile fields. */
- (nullable NSString *)diagnosticsProfileIdentityForProfileForTesting:
    (const lf_profile *)profile;
#endif
@end

NS_ASSUME_NONNULL_END

#endif
