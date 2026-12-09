/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFAUDIOOUTPUTTESTING_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFAUDIOOUTPUTTESTING_H

#if !defined(LF_AUDIO_OUTPUT_TESTING)
#error "LFAudioOutputTesting.h is available only to audio test targets"
#endif

#import "LFAudioOutput.h"

#include <stdbool.h>

NS_ASSUME_NONNULL_BEGIN

typedef BOOL (^LFAudioLockFreeCheckOverride)(NSUInteger index,
                                            BOOL actualLockFree);
typedef void (^LFAudioCompletionCallbackHook)(void);

typedef struct LFAudioOutputEvidence {
  double outputSampleRate;
  uint32_t outputChannels;
  uint64_t dataPlayedBackCount;
  uint64_t outstandingBuffers;
  uint64_t pendingCallbacks;
  uint64_t droppedPackets;
  uint64_t primeDelayMilliseconds;
  bool lockFree;
  bool outputFormatValid;
  bool playerStopped;
  bool engineStopped;
  bool callbacksQuiescent;
} LFAudioOutputEvidence;

@interface LFAudioOutput (Testing)
- (instancetype)initWithManualRendering:(BOOL)manualRendering
                requirePlaybackEvidence:(BOOL)requirePlaybackEvidence
                 lockFreeCheckOverride:(nullable LFAudioLockFreeCheckOverride)override;
- (instancetype)initWithManualRendering:(BOOL)manualRendering
                requirePlaybackEvidence:(BOOL)requirePlaybackEvidence
                 lockFreeCheckOverride:(nullable LFAudioLockFreeCheckOverride)override
                           channelCount:(uint32_t)channelCount
                  maximumScalarCapacity:(size_t)maximumScalarCapacity;
- (BOOL)startManualRendering;
- (BOOL)renderManualFrames:(AVAudioFrameCount)frameCount
                  toBuffer:(AVAudioPCMBuffer *)buffer
                     error:(NSError * _Nullable * _Nullable)error;
- (BOOL)hasDataPlayedBack;
- (void)failNextResumeForTesting;
- (void)setCompletionCallbackHookForTesting:
    (nullable LFAudioCompletionCallbackHook)hook;
- (LFAudioOutputEvidence)evidence;
- (nullable NSString *)liveEvidenceMarker;
- (AVAudioFormat *)sourceFormat;
- (AVAudioFormat *)engineFormat;
- (BOOL)playerStoppedPostconditionForIsPlaying:(BOOL)isPlaying;
- (BOOL)engineStoppedPostconditionForIsRunning:(BOOL)isRunning;
@end

NS_ASSUME_NONNULL_END

#endif
