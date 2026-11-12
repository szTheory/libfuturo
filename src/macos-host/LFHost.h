/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOST_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOST_H

#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import "LFDisplayAdapter.h"

#include <stddef.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN

@class LFAudioOutput;

@interface LFHostFrame : NSObject
@property(nonatomic, readonly) uint64_t generation;
@property(nonatomic, readonly) uint64_t sequence;
@property(nonatomic, readonly) NSUInteger audioProducedSamples;
@property(nonatomic, copy, readonly) NSData *rawIndices;
@property(nonatomic, strong, readonly) LFDisplaySurface *displaySurface;
- (instancetype)initWithGeneration:(uint64_t)generation
                           sequence:(uint64_t)sequence
               audioProducedSamples:(NSUInteger)audioProducedSamples
                         rawIndices:(NSData *)rawIndices
                  displaySurface:(LFDisplaySurface *)displaySurface;
@end

typedef void (^LFHostFrameHandler)(LFHostFrame *frame);
typedef void (^LFHostCompletion)(BOOL success, NSError *_Nullable error);
typedef void (^LFHostStopCompletion)(void);

FOUNDATION_EXPORT NSString *const LFHostSessionErrorDomain;
FOUNDATION_EXPORT NSString *const LFHostSessionCoreStatusKey;
typedef NS_ENUM(NSInteger, LFHostSessionErrorCode) {
  LFHostSessionErrorInvalidRequest = 1,
  LFHostSessionErrorProfile = 2,
  LFHostSessionErrorReader = 3,
  LFHostSessionErrorCreate = 4,
  LFHostSessionErrorLoad = 5,
  LFHostSessionErrorOutputAllocation = 6,
  LFHostSessionErrorAdvance = 7,
  LFHostSessionErrorScheduler = 8,
};

/* Private installed-host contract. Frames are immutable owned snapshots.
   frame handlers and completions run on the configured callback queue. */
@interface LFHostSession : NSObject
@property(nonatomic, copy) LFHostFrameHandler frameHandler;
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler;
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                         audioOutput:(nullable LFAudioOutput *)audioOutput;
/* Thread-safe publication; the serial owner reads the latest mask before
   each lf_set_input/lf_advance pair. */
- (void)setInputButtons:(uint32_t)buttons;
/* Mute output at the engine mixer without stopping guest work or scheduling. */
- (void)setAudioMuted:(BOOL)muted;
- (void)openContentAtPath:(NSString *)path completion:(LFHostCompletion)completion;
- (void)startSteadyUpdatesWithCompletion:(LFHostCompletion)completion;
- (void)stopWithCompletion:(nullable LFHostStopCompletion)completion;
@end

NS_ASSUME_NONNULL_END

#endif
