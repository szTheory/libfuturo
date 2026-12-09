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
typedef void (^LFHostSteadyUpdateFailureHandler)(NSError *error);
typedef NS_ENUM(NSInteger, LFHostProfileKind) {
  LFHostProfileKindUnknown = 0,
  LFHostProfileKindA78 = 1,
  LFHostProfileKindDMG = 2,
  LFHostProfileKindPAL = 3,
  LFHostProfileKindNES = 4,
};
typedef LFAudioOutput *_Nullable (^LFHostAudioOutputFactory)(
    uint32_t channelCount, size_t maximumScalarCapacity);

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
  LFHostSessionErrorUnsupportedCGB = 9,
  LFHostSessionErrorContentTooLarge = 10,
  LFHostSessionErrorContentAllocation = 11,
  LFHostSessionErrorPlaybackStopped = 12,
  LFHostSessionErrorContentExtent = 13,
  LFHostSessionErrorContentChanged = 14,
};

/* The file-read and resource messages used by the content-open alert. */
FOUNDATION_EXPORT NSString *_Nullable LFHostContentOpenAlertMessage(
    NSError *error, BOOL experimentalNES);

/* Private installed-host contract. Frames are immutable owned snapshots.
   frame handlers and completions run on the configured callback queue. */
@interface LFHostSession : NSObject
@property(nonatomic, copy) LFHostFrameHandler frameHandler;
@property(nonatomic, readonly) LFHostProfileKind selectedProfileKind;
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler;
- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                         audioOutput:(nullable LFAudioOutput *)audioOutput;
/* Thread-safe publication; the serial owner reads the latest mask before
   each lf_set_input/lf_advance pair. */
- (void)setInputButtons:(uint32_t)buttons;
/* Submit the console Reset switch on the next scheduled frame only. */
- (void)queueConsoleResetPulse;
/* Queue one Select pulse when a supported session is actively advancing. */
- (BOOL)canQueueConsoleSelectPulse;
- (void)queueConsoleSelectPulse;
/* Mute output at the engine mixer without stopping guest work or scheduling. */
- (void)setAudioMuted:(BOOL)muted;
/* Configure a host audio adapter after profile metadata is validated, but
   before the instance is created. The factory runs on the serialized owner. */
- (BOOL)configureAudioOutputFactoryBeforeOpen:
    (LFHostAudioOutputFactory)factory;
/* Pause or resume the steady guest scheduler and native audio as one action. */
- (void)setSteadyUpdatesPaused:(BOOL)paused
                    completion:(LFHostCompletion)completion;
- (void)openContentAtPath:(NSString *)path completion:(LFHostCompletion)completion;
/* Select one of the dual-profile routes from a bounded immutable file read. */
- (void)openSelectedContentAtPath:(NSString *)path
                       completion:(LFHostCompletion)completion;
- (void)startSteadyUpdatesWithCompletion:(LFHostCompletion)completion;
/* Delivered after teardown on a steady-update failure or a terminal halt.
   A first-interval halt is reported by the open completion. */
- (BOOL)setSteadyUpdateFailureHandler:
    (LFHostSteadyUpdateFailureHandler)handler;
- (void)stopWithCompletion:(nullable LFHostStopCompletion)completion;
@end

NS_ASSUME_NONNULL_END

#endif
