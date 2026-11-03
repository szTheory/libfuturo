/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOST_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOST_H

#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>

NS_ASSUME_NONNULL_BEGIN

@interface LFHostFrame : NSObject
@property(nonatomic, readonly) uint64_t generation;
@property(nonatomic, readonly) uint64_t sequence;
@property(nonatomic, readonly) NSUInteger audioProducedSamples;
@property(nonatomic, copy, readonly) NSData *rawIndices;
@property(nonatomic, copy, readonly) NSData *rgbaBytes;
- (instancetype)initWithGeneration:(uint64_t)generation
                           sequence:(uint64_t)sequence
               audioProducedSamples:(NSUInteger)audioProducedSamples
                         rawIndices:(NSData *)rawIndices
                          rgbaBytes:(NSData *)rgbaBytes;
@end

typedef void (^LFHostFrameHandler)(LFHostFrame *frame);
typedef void (^LFHostCompletion)(BOOL success, NSString *message);
typedef void (^LFHostStopCompletion)(void);
typedef uint64_t (^LFHostClock)(void);

typedef NS_ENUM(NSUInteger, LFHostSessionEvent) {
  LFHostSessionEventAdvanceStarted = 1,
  LFHostSessionEventAdvanceFinished = 2,
  LFHostSessionEventInstanceDestroyed = 3,
};

typedef void (^LFHostSessionObserver)(LFHostSessionEvent event,
                                      LFHostFrame *_Nullable frame,
                                      NSData *_Nullable audioSamples,
                                      NSUInteger audioCapacitySamples);

/* Private installed-host contract. Frames are immutable owned snapshots.
   Observer calls run on the session's serial core-owner queue; frame handlers
   and completions run on the configured callback queue. */
@interface LFHostSession : NSObject
@property(nonatomic, copy) LFHostFrameHandler frameHandler;
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler;
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                               clock:(nullable LFHostClock)clock
                            observer:(nullable LFHostSessionObserver)observer;
- (void)setInputButtons:(uint32_t)buttons;
- (void)openContentAtPath:(NSString *)path completion:(LFHostCompletion)completion;
- (void)startSteadyUpdatesWithCompletion:(LFHostCompletion)completion;
- (void)stopWithCompletion:(nullable LFHostStopCompletion)completion;
@end

NS_ASSUME_NONNULL_END

#endif
