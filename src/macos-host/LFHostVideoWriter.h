/* SPDX-License-Identifier: MIT */
/*
 * Licensing: AGENTS.md states Apache-2.0 is the planned default for new
 * original code. The maintainer has accepted MIT for this phase's new host
 * sources to match the existing MIT-licensed src/macos-host tree, so this
 * module stays consistent with its directory and links under one license.
 * This is an accepted, directory-scoped maintainer deviation, not a proposal.
 * Revisit only if the host tree is relicensed to Apache-2.0.
 */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTVIDEOWRITER_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTVIDEOWRITER_H

#import <Foundation/Foundation.h>

#import <CoreMedia/CoreMedia.h>

#import "LFDisplayAdapter.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const LFHostVideoWriterErrorDomain;

typedef NS_ENUM(NSInteger, LFHostVideoWriterErrorCode) {
  LFHostVideoWriterErrorInvalidDimensions = 1,
  LFHostVideoWriterErrorWriterCreationFailed = 2,
  LFHostVideoWriterErrorAppendFailed = 3,
  LFHostVideoWriterErrorFinishFailed = 4,
  /* The staging path holds a file this writer did not create. */
  LFHostVideoWriterErrorStagingOccupied = 5,
};

typedef void (^LFHostVideoWriterFinishCompletion)(NSError *_Nullable error);

/* Encodes the player's own presented raster plus interleaved signed-16 PCM into
   one MP4 using AVFoundation's offline AVAssetWriter. The writer never
   publishes: it only writes the caller-supplied staging URL and reports success
   through -finishWithCompletion: once the asset is Completed with no error, so
   publication order stays under the caller's exclusive-rename control.

   Every append and every writer mutation runs on one private serial utility
   queue; -finishWithCompletion: delivers its result on that same queue. */
@interface LFHostVideoWriter : NSObject

/* Never removes an existing staging file. Rejects an occupied staging path, a
   nil or non-file staging URL, an unusable staging parent, odd or
   non-positive dimensions, dimensions above 1024, and a channel count other
   than 0, 1, or 2. A channel count of 0 writes a video-only file. */
- (nullable instancetype)initWithStagingURL:(NSURL *)stagingURL
                                      width:(NSUInteger)width
                                     height:(NSUInteger)height
                               channelCount:(NSUInteger)channelCount
                                 nominalFPS:(NSInteger)nominalFPS
                                      error:(NSError *_Nullable *_Nullable)error;

/* Appends one RGBA8 display surface at the caller-supplied presentation time.
   Returns YES when the pixel buffer was appended. Sets *dropped to YES when the
   input was not ready, the pool was unavailable, or a test seam forced a drop;
   a forced drop never throws. */
- (BOOL)appendSurface:(LFDisplaySurface *)surface
     presentationTime:(CMTime)presentationTime
              dropped:(BOOL *_Nullable)dropped;

/* Appends interleaved signed-16 PCM whose length is
   frameCount * channelCount * sizeof(int16_t). The caller supplies the
   presentation time; the writer never derives timing from a wall clock. */
- (BOOL)appendAudioSamples:(NSData *)samples
                frameCount:(NSUInteger)frameCount
          presentationTime:(CMTime)presentationTime
                   dropped:(BOOL *_Nullable)dropped;

- (void)markInputsFinished;

/* Finalizes the asset and invokes completion on the writer's serial queue with
   nil only when the writer reached Completed with no error. */
- (void)finishWithCompletion:(nullable LFHostVideoWriterFinishCompletion)
                                 completion;

- (void)cancelWriting;

/* Why the writer failed: the framework's error when it has one, otherwise the
   writer's own. Nil while nothing has failed. */
- (nullable NSError *)failureError;

/* Whether the error, or one underlying it, reports a full disk. */
+ (BOOL)isOutOfSpaceError:(nullable NSError *)error;

#if defined(LF_MACOS_HOST_TESTING)
/* Forces the next append to take the not-ready drop path exactly once. */
+ (void)setAppendFailureForTesting:(BOOL)failNextAppend;
/* Forces the next dropCount surface appends to take the not-ready drop path,
   so a caller can prove it retries through sustained encoder backpressure. */
+ (void)setAppendDropCountForTesting:(NSUInteger)dropCount;
/* Forces the next dropCount audio appends to take the not-ready drop path.
   Separate from the surface counter, which the video path consumes first. */
+ (void)setAudioAppendDropCountForTesting:(NSUInteger)dropCount;
/* Delivers a FinishFailed completion without calling finishWriting. */
+ (void)setFinishFailureForTesting:(BOOL)failNextFinish;
/* Fails the next video or audio append the way a failed AVAssetWriter does:
   no drop, with this framework error as the writer's failure. */
+ (void)setAppendErrorForTesting:(nullable NSError *)error audio:(BOOL)audio;
/* Delivers this framework error from the next finish. */
+ (void)setFinishErrorForTesting:(nullable NSError *)error;
/* Delivers a bounded failure completion without calling finishWriting. */
+ (void)setFinishTimeoutForTesting:(BOOL)timeoutNextFinish;
/* Audio sample rate for writers created afterwards; 48000 until overridden. */
+ (void)setSampleRateForTesting:(int32_t)rate;
/* Omits AVVideoColorPropertiesKey so the bytestream carries no BT.709 tags. */
+ (void)setOmitColorPropertiesForTesting:(BOOL)omitColorProperties;
/* Runs at the start of append work with [NSThread isMainThread]. */
+ (void)setWorkThreadObserverForTesting:
    (nullable void (^)(BOOL isMainThread))observer;
#endif

@end

NS_ASSUME_NONNULL_END

#endif
