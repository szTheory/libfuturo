/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTDIAGNOSTICS_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTDIAGNOSTICS_H

#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>

#include <stddef.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const LFHostDiagnosticsErrorDomain;

/* Why a bounded capture stopped. LFHostDiagnosticsStopUser means the user or
   the app stopped a capture that had not reached a limit. Every other value is
   a local bound that ended the capture. */
typedef NS_ENUM(NSInteger, LFHostDiagnosticsStopReason) {
  LFHostDiagnosticsStopUser = 0,
  LFHostDiagnosticsStopDuration = 1,
  LFHostDiagnosticsStopEvents = 2,
  LFHostDiagnosticsStopFrames = 3,
  LFHostDiagnosticsStopSize = 4,
  LFHostDiagnosticsStopQuit = 5,
  LFHostDiagnosticsStopWriteFailure = 6,
};

typedef NS_ENUM(NSInteger, LFHostDiagnosticsErrorCode) {
  LFHostDiagnosticsErrorInvalidRequest = 1,
  LFHostDiagnosticsErrorWriteFailure = 2,
  LFHostDiagnosticsErrorStoppedAtLimit = 3,
  LFHostDiagnosticsErrorNotActive = 4,
};

/* Private installed-host contract. One writer owns every byte and permission
   in a diagnostics bundle. The app never writes bundle files directly; it
   appends bounded, fixed-schema records through this interface. A capture that
   is never finalized leaves the manifest marked recording plus an INCOMPLETE
   marker and the append-only events.jsonl sidecar. */
@interface LFHostDiagnostics : NSObject

@property(nonatomic, readonly, nullable) NSURL *bundleURL;
@property(nonatomic, readonly, getter=isActive) BOOL active;
@property(nonatomic, readonly) BOOL hasReachedStopReason;
@property(nonatomic, readonly) LFHostDiagnosticsStopReason reachedStopReason;

/* Creates a timestamped private bundle beneath rootURL. Identity values are
   bounded fixed fields; contentDigest must be a lowercase 64-hex SHA-256 and
   contentByteLength the bounded byte count the session read. No path or
   filename is ever accepted or recorded. */
- (nullable instancetype)initWithRootURL:(NSURL *)rootURL
                              appVersion:(NSString *)appVersion
                                buildRev:(NSString *)buildRev
                         profileIdentity:(NSString *)profileIdentity
                             contentKind:(NSString *)contentKind
                           contentDigest:(NSString *)contentDigest
                     contentByteLength:(NSUInteger)contentByteLength
                                  error:(NSError *_Nullable *_Nullable)error;

- (BOOL)appendEvent:(NSDictionary<NSString *, id> *)event
              error:(NSError *_Nullable *_Nullable)error;

- (BOOL)writeFrameForBoundary:(NSString *)boundary
                   checkpoint:(NSUInteger)checkpoint
                         rgba:(NSData *)rgba
                        width:(NSUInteger)width
                       height:(NSUInteger)height
                  monotonicNS:(uint64_t)monotonicNS
               guestAdvanceID:(NSUInteger)guestAdvanceID
               hostCallbackID:(nullable NSNumber *)hostCallbackID
                        error:(NSError *_Nullable *_Nullable)error;

/* Publishes events.json and summary.txt atomically, rewrites the manifest with
   the supplied status ("complete" or "stopped-at-limit"), then removes the
   sidecar and INCOMPLETE marker. A write failure keeps the manifest recording
   and INCOMPLETE in place. */
- (BOOL)finalizeWithReason:(LFHostDiagnosticsStopReason)reason
                    status:(NSString *)status
                     error:(NSError *_Nullable *_Nullable)error;

/* Stops capture without publishing a final bundle. The manifest stays
   recording, the sidecar stays readable, and INCOMPLETE stays in place. */
- (void)abandon;

#if defined(LF_MACOS_HOST_TESTING)
- (void)setWriteFailureForTesting:(BOOL)failNextWrite;
- (void)failNextWriteForTesting;
- (void)setDurationLimitNanosecondsForTesting:(uint64_t)limitNS;
+ (void)setDiagnosticsRootURLForTesting:(nullable NSURL *)rootURL;
#endif

@end

NS_ASSUME_NONNULL_END

#endif
