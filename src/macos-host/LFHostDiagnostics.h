/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTDIAGNOSTICS_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTDIAGNOSTICS_H

#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>

#include <stddef.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const LFHostDiagnosticsErrorDomain;

/* Stable lowercase failure-stage tokens. These become part of the versioned
   failure-bundle contract; the verifier accepts exactly this set. */
FOUNDATION_EXPORT NSString *const LFHostDiagnosticsFailureStageContentRead;
FOUNDATION_EXPORT NSString *const LFHostDiagnosticsFailureStageProfileRejection;
FOUNDATION_EXPORT NSString *const LFHostDiagnosticsFailureStageSessionCreate;

/* Versioned support-report contract. Every newly finalized capture and failure
   bundle carries two report files beside the existing files: report.json is the
   authoritative machine document with report_schema 1, and report.txt is a
   one-page human report that states the same facts. The writer generates both
   reports at finalize time; the app never writes them. The manifest records the
   same report_schema so a verifier can distinguish new bundles from older ones
   that predate the report pair. */
FOUNDATION_EXPORT NSInteger const LFHostDiagnosticsReportSchemaVersion;
FOUNDATION_EXPORT NSUInteger const LFHostDiagnosticsReportMaxEvents;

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

/* Creates a session-independent failure bundle beneath rootURL. The record
   always carries player/build identity, the attempted profile, a stable stage
   token, and the raw session error code; underlying and core-status codes are
   optional positive values. contentKind is required and is written only when
   contentDigest/contentByteLength are supplied as a matched pair. No path or
   filename is ever accepted or recorded. The bundle starts unprepared for
   capture: no sidecar, no INCOMPLETE marker, and no frames. */
- (nullable instancetype)initWithFailureRootURL:(NSURL *)rootURL
                                     appVersion:(NSString *)appVersion
                                       buildRev:(NSString *)buildRev
                              attemptedProfile:(NSString *)attemptedProfile
                                          stage:(NSString *)stage
                               sessionErrorCode:(NSInteger)sessionErrorCode
                           underlyingErrorCode:(NSInteger)underlyingErrorCode
                                      coreStatus:(NSInteger)coreStatus
                                    contentKind:(NSString *)contentKind
                                  contentDigest:(nullable NSString *)contentDigest
                             contentByteLength:(NSUInteger)contentByteLength
                               stageDescription:(NSString *)stageDescription
                                     coreMessage:(nullable NSString *)coreMessage
                                          error:(NSError *_Nullable *_Nullable)error;

/* Publishes failure.json, summary.txt, and manifest.json atomically with status
   complete, kind failure, frames 0, and the last N supplied events (a
   failure-only ring; the v1.5 capture writer keeps its first-N behavior). A
   path-like or otherwise ambiguous core message is omitted fail-closed; the
   codes and stage remain. Returns NO on any validation or write failure. */
- (BOOL)finalizeFailureWithEvents:
            (nullable NSArray<NSDictionary<NSString *, id> *> *)events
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
typedef NS_ENUM(NSInteger, LFHostDiagnosticsReportWriteFailureStage) {
  LFHostDiagnosticsReportWriteFailureNone = 0,
  LFHostDiagnosticsReportWriteFailureBeforeReport = 1,
  LFHostDiagnosticsReportWriteFailureBetweenReportWrites = 2,
};

- (void)setWriteFailureForTesting:(BOOL)failNextWrite;
- (void)failNextWriteForTesting;
/* Report-write-failure injection. The stage is consumed once by the next
   report write. YES selects the before-report stage (no report file is
   written); NO selects none. The explicit stage setter selects the mid-pair
   stage where report.json is written before report.txt fails. */
- (void)setReportWriteFailureForTesting:(BOOL)failNextReportWrite;
- (void)setReportWriteFailureStageForTesting:
    (LFHostDiagnosticsReportWriteFailureStage)stage;
- (void)setDurationLimitNanosecondsForTesting:(uint64_t)limitNS;
+ (void)setDiagnosticsRootURLForTesting:(nullable NSURL *)rootURL;
#endif

@end

NS_ASSUME_NONNULL_END

#endif
