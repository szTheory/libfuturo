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
  LFHostProfileKindSMS = 5,
  LFHostProfileKindGameGear = 6,
  LFHostProfileKindGenesis = 7,
  LFHostProfileKindColecoVision = 8,
  LFHostProfileKindAtari2600 = 9,
};
typedef LFAudioOutput *_Nullable (^LFHostAudioOutputFactory)(
    uint32_t channelCount, size_t maximumScalarCapacity);

#if defined(LF_HOST_DIAGNOSTICS) && !defined(LF_HOST_SESSION_TESTING)
/* Production copy of the installed-host observation vocabulary. The installed
   test host gets these names from LFHostSessionTesting.h instead; the product
   build must never import the test-only header. */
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

typedef void (^LFHostDiagnosticsObserver)(LFHostSessionEvent event,
                                          LFHostFrame *_Nullable frame,
                                          NSData *_Nullable audioSamples,
                                          NSUInteger audioCapacitySamples,
                                          uint32_t inputButtons);
#endif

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
  LFHostSessionErrorColecoFirmwareMissing = 15,
  LFHostSessionErrorColecoFirmwareExtent = 16,
  LFHostSessionErrorColecoCartridgeExtent = 17,
};

#if defined(LF_HOST_COLECOLOCO)
/* Reads an original 8 KiB firmware image through the bounded content reader. */
FOUNDATION_EXPORT NSData *_Nullable LFHostReadColecoVisionFirmwareAtPath(
    NSString *path, NSError *_Nullable *_Nullable error);
/* Builds the provider's in-memory CVB1 transport envelope from already-read
   immutable bytes. The public libfuturo load request remains single-span. */
FOUNDATION_EXPORT NSData *_Nullable LFHostBuildColecoVisionBundle(
    NSData *firmwareBytes, NSData *cartridgeBytes,
    NSError *_Nullable *_Nullable error);
/* Opens a selected .col path with a prepared CVB1 envelope; does not re-read
   the source cartridge. */
FOUNDATION_EXPORT BOOL LFHostColecoVisionBundleIsValid(NSData *bundleBytes);
typedef void (^LFHostColecoVisionReplacementHandler)(NSData *bundleBytes);
/* App-level seam: the cart is read and CVB1 prepared before the replacement
   handler can finalize recording or retire the active session. */
FOUNDATION_EXPORT BOOL LFHostApplicationPreflightColecoVisionOpen(
    NSData *_Nullable firmwareBytes, NSString *cartPath,
    LFHostColecoVisionReplacementHandler _Nullable replacementHandler,
    NSData *_Nullable *_Nullable preparedBundle,
    NSError *_Nullable *_Nullable error);
#if defined(LF_MACOS_HOST_TESTING)
FOUNDATION_EXPORT int LFHostRunColecoVisionAdmissionTest(
    NSString *firmwarePath, NSString *cartridgePath);
#endif
#endif

/* The file-read and resource messages used by the content-open alert. */
FOUNDATION_EXPORT NSString *_Nullable LFHostContentOpenAlertMessage(
    NSError *error, BOOL experimentalNES);

#if defined(LF_HOST_DIAGNOSTICS)
/* Maps a session open error to the stable failure-stage token the failure
   record carries: content-read, profile-rejection, or session-create. Returns
   nil for playback failures (Advance, Scheduler, PlaybackStopped), invalid
   requests, non-session domains, and unknown codes so a session-independent
   record is never written for them. */
FOUNDATION_EXPORT NSString *_Nullable LFHostFailureStageForOpenError(
    NSError *error);
#endif

/* Private installed-host contract. Frames are immutable owned snapshots.
   frame handlers and completions run on the configured callback queue. */
@interface LFHostSession : NSObject
@property(nonatomic, copy) LFHostFrameHandler frameHandler;
@property(nonatomic, readonly) LFHostProfileKind selectedProfileKind;
/* Effective configuration reported by the opened core profile, if any. */
@property(nonatomic, readonly, copy, nullable) NSString *activeConfigurationID;
/* SHA-256 of the bounded bytes successfully read for this session. This is a
   content identity only; it never exposes the selected path. */
@property(nonatomic, readonly, copy, nullable) NSString *contentDigest;
/* Neutral filename token for screenshot capture. Uses the sanitized real
   profile id when the opened profile exposes one, otherwise the selected-kind
   fallback (a78, dmg, pal, nes). Never a path, content name, or the combined
   profile/core/build identity. */
@property(nonatomic, readonly, copy, nullable) NSString *captureProfileToken;
/* Host-private rational presentation cadence for the active profile. Used only
   as the no-audio fallback clock; the audio-sample clock remains authoritative
   when the profile produces audio. No public lf_* declaration is added. */
@property(nonatomic, readonly) uint32_t presentationRateNumerator;
@property(nonatomic, readonly) uint32_t presentationRateDenominator;
/* YES only after a content open has fully succeeded and produced an opened
   playback session. A failed open leaves this NO in every stage. */
@property(nonatomic, readonly) BOOL isOpened;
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
#if defined(LF_HOST_COLECOLOCO)
- (void)openColecoVisionBundleAtPath:(NSString *)path
                         bundleBytes:(NSData *)bundleBytes
                          completion:(LFHostCompletion)completion;
#endif
- (void)openSelectedContentAtPath:(NSString *)path
                     genesisSRAM:(BOOL)genesisSRAM
                       completion:(LFHostCompletion)completion;
- (void)openSelectedContentAtPath:(NSString *)path
                     genesisSRAM:(BOOL)genesisSRAM
           expectedContentDigest:(nullable NSString *)expectedContentDigest
        expectedConfigurationID:(nullable NSString *)expectedConfigurationID
                       completion:(LFHostCompletion)completion;
- (void)startSteadyUpdatesWithCompletion:(LFHostCompletion)completion;
/* Delivered after teardown on a steady-update failure or a terminal halt.
   A first-interval halt is reported by the open completion. */
- (BOOL)setSteadyUpdateFailureHandler:
    (LFHostSteadyUpdateFailureHandler)handler;
- (void)stopWithCompletion:(nullable LFHostStopCompletion)completion;
#if defined(LF_HOST_DIAGNOSTICS) && !defined(LF_HOST_SESSION_TESTING)
/* Install the off-by-default production diagnostics observer. Safe to call at
   any time; the slot change is serialized against the owner queue.
   Delivery: advance, audio, and frame-invalidation callbacks are invoked on
   the session owner queue. InputReceived may be delivered synchronously on the
   caller's thread of setInputButtons:, so an observer must synchronize any
   shared state it reads or writes. */
- (void)setDiagnosticsObserver:
    (nullable LFHostDiagnosticsObserver)observer;
#endif
#if defined(LF_HOST_DIAGNOSTICS)
/* Retained bounded byte count. The digest is available on every host build. */
@property(nonatomic, readonly) NSUInteger contentByteLength;
/* The active profile's real identity (profile_id · core_id · build_id),
   formatted from the lf_profile this session opened. Nil until an open
   succeeds or when the profile exposes no identity fields. */
@property(nonatomic, readonly, copy, nullable) NSString *diagnosticsProfileIdentity;
/* The profile identity the open attempt aimed at, for a failure record. Uses
   the real lf_profile identity when its fields exist, else the selected-kind
   token, else "auto". Never contains a path and never exceeds 256 bytes. */
@property(nonatomic, readonly, copy, nullable) NSString *attemptedProfileIdentity;
#endif
@end

NS_ASSUME_NONNULL_END

#endif
