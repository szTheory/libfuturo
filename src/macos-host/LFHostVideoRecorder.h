/* SPDX-License-Identifier: MIT */
/*
 * Licensing: AGENTS.md states Apache-2.0 is the planned default for new
 * original code. The maintainer has accepted MIT for this phase's new host
 * sources to match the existing MIT-licensed src/macos-host tree, so this
 * module stays consistent with its directory and links under one license.
 * This is an accepted, directory-scoped maintainer deviation, not a proposal.
 */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTVIDEORECORDER_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTVIDEORECORDER_H

#import <Foundation/Foundation.h>

#import <CoreMedia/CoreMedia.h>

#import "LFHost.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const LFHostVideoRecorderErrorDomain;

typedef NS_ENUM(NSInteger, LFHostVideoRecorderErrorCode) {
  LFHostVideoRecorderErrorInvalidConfiguration = 1,
  LFHostVideoRecorderErrorWriterStartFailed = 2,
  LFHostVideoRecorderErrorDestinationInvalid = 3,
  LFHostVideoRecorderErrorWriteFailed = 4,
  LFHostVideoRecorderErrorNotEnoughSpace = 5,
  LFHostVideoRecorderErrorFinalizeTimeout = 6,
};

typedef NS_ENUM(NSInteger, LFHostVideoRecordingState) {
  LFHostVideoRecordingStateIdle = 0,
  LFHostVideoRecordingStateRecording = 1,
  LFHostVideoRecordingStatePaused = 2,
  LFHostVideoRecordingStateFinalizing = 3,
  LFHostVideoRecordingStateFinished = 4,
};

/* Why a bounded recording stopped. None is the pre-terminal value; the first
   claimed value wins exactly once. Failure means a write/disk/encoder error
   ended an accepted recording that had no requested stop reason. */
typedef NS_ENUM(NSInteger, LFHostVideoRecordingStopReason) {
  LFHostVideoRecordingStopReasonNone = 0,
  LFHostVideoRecordingStopReasonUser = 1,
  LFHostVideoRecordingStopReasonDurationLimit = 2,
  LFHostVideoRecordingStopReasonSizeLimit = 3,
  LFHostVideoRecordingStopReasonFailure = 4,
  LFHostVideoRecordingStopReasonQuit = 5,
  LFHostVideoRecordingStopReasonReplacement = 6,
};

typedef void (^LFHostVideoRecorderStopCompletion)(void);
typedef void (^LFHostVideoRecorderTerminalHandler)(
    LFHostVideoRecordingStopReason reason, NSURL *_Nullable fileURL,
    NSError *_Nullable error);

@interface LFHostVideoRecorderConfiguration : NSObject
@property(nonatomic) NSUInteger width;
@property(nonatomic) NSUInteger height;
/* 0 records video only; 1 or 2 records interleaved S16 PCM at 48 kHz. */
@property(nonatomic) NSUInteger channelCount;
@property(nonatomic) LFHostProfileKind profileKind;
/* Rational presentation cadence used only for the no-audio fallback clock. */
@property(nonatomic) uint32_t presentationRateNumerator;
@property(nonatomic) uint32_t presentationRateDenominator;
@property(nonatomic) NSInteger nominalFPS;
@property(nonatomic, copy) NSURL *destinationDirectoryURL;
@property(nonatomic, copy) NSString *profileToken;
@property(nonatomic) NSTimeInterval durationLimitSeconds;
@property(nonatomic) uint64_t sizeLimitBytes;
@property(nonatomic) NSTimeInterval finalizeTimeoutSeconds;
- (instancetype)init;
@end

@interface LFHostVideoRecorderSnapshot : NSObject
@property(nonatomic, readonly) LFHostVideoRecordingState state;
@property(nonatomic, readonly) LFHostVideoRecordingStopReason terminalReason;
@property(nonatomic, readonly) uint64_t elapsedFrames;
@property(nonatomic, readonly) uint64_t elapsedSeconds;
@property(nonatomic, readonly) BOOL firstSampleAccepted;
@property(nonatomic, readonly) uint64_t droppedFrames;
@property(nonatomic, readonly) uint64_t droppedAudioPackets;
@property(nonatomic, readonly, copy, nullable) NSURL *fileURL;
/* The terminal error for the current cycle, set when the recorder resolves.
   Lets a finalize poller read the same value the terminal handler receives
   without racing the handler's main-queue delivery. */
@property(nonatomic, readonly, copy, nullable) NSError *terminalError;
@end

/* Records the player's own presented raster and generated PCM into one bounded
   private MP4. The observer tap only retains and enqueues; every writer append,
   stat, file operation, and finalization runs on one private serial utility
   queue. Publication happens only after the offline writer reports Completed
   with no error, through the shared exclusive-rename helpers. */
@interface LFHostVideoRecorder : NSObject

/* Validates the configuration eagerly; does not create the destination or the
   writer. */
- (nullable instancetype)initWithConfiguration:
                              (LFHostVideoRecorderConfiguration *)configuration
                                             error:(NSError *_Nullable *_Nullable)error;

/* Performs all destination and writer setup on the recorder's serial queue and
   delivers (success, error) exactly once on the main queue. */
- (void)startRecordingWithCompletion:
    (void (^_Nullable)(BOOL success, NSError *_Nullable error))completion;

/* Observer tap entry point. Cheap scalar validation only; the frame is
   retained and the PCM copied, then one coalesced drain is scheduled. */
- (void)appendFrame:(LFHostFrame *)frame
       audioSamples:(nullable NSData *)audioSamples
audioCapacitySamples:(NSUInteger)audioCapacitySamples;

/* While paused, frames are dropped without advancing the recorded timeline. */
- (void)setSubmissionPaused:(BOOL)paused;

/* Claims the terminal reason once. For an accepted recording the stored
   terminal handler is invoked exactly once on the main queue before the
   completion. For a pending asynchronous start the setup cancels, delivers the
   start completion with NO, invokes no terminal handler, and then invokes this
   completion. A later call after a claim is a no-op. */
- (void)stopWithReason:(LFHostVideoRecordingStopReason)reason
            completion:(nullable LFHostVideoRecorderStopCompletion)completion;

/* Installs the stored terminal handler called for every terminal path of an
   accepted recording. Cleared after its single invocation. */
- (void)setTerminalHandler:
    (nullable LFHostVideoRecorderTerminalHandler)handler;

- (LFHostVideoRecorderSnapshot *)snapshot;

#if defined(LF_MACOS_HOST_TESTING)
- (void)setWorkThreadObserverForTesting:
    (nullable void (^)(BOOL isMainThread))observer;
- (void)setWriterStartFailureForTesting:(BOOL)failNextStart;
- (void)setFinishFailureForTesting:(BOOL)failNextFinish;
- (void)setWriteFailureForTesting:(BOOL)failNextWrite;
- (void)setFinalizeTimeoutForTesting:(BOOL)forceTimeout;
/* Holds the finalize open for this many seconds after the terminal reason is
   claimed, so the interim Saving recording… tick is observable. */
- (void)setFinalizeDelayForTesting:(NSTimeInterval)seconds;
- (void)setDiskFullForTesting:(BOOL)failNextWriteWithNoSpace;
/* Negative clears the override; otherwise the size bound reads this value. */
- (void)setStagingBytesOverrideForTesting:(int64_t)bytes;
- (void)setCaptureDateForTesting:(nullable NSDate *)date;
/* Holds the asynchronous start setup open for this many seconds. */
- (void)setStartSetupDelayForTesting:(NSTimeInterval)seconds;
/* Delivers a synthetic writer completion after the timeout has resolved. */
- (void)setLateFinishDeliveryForTesting:(BOOL)deliverLate;
/* Leaves appended records queued so a test can drive the finalize drain. */
- (void)setDeferLiveDrainForTesting:(BOOL)defer;
/* One-shot: the next record after an accepted one reuses the last accepted
   presentation time, which no public input can produce. */
- (void)setStalePresentationTimeForTesting:(BOOL)stale;
#endif

@end

#if defined(LF_MACOS_HOST_TESTING)
/* Linear interpolation identical to LFAudioOutput's NES path: carries the
   previous input sample across packets. Writes exactly 800 mono frames. */
FOUNDATION_EXPORT void LFHostVideoRecorderResampleNESForTesting(
    const int16_t *samples, size_t sampleCount, int16_t previousSample,
    BOOL hasPrevious, int16_t *output);
#endif

NS_ASSUME_NONNULL_END

#endif
