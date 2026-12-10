/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFSUPPORTREPORTEXPORT_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFSUPPORTREPORTEXPORT_H

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const LFSupportReportExportErrorDomain;

typedef NS_ENUM(NSInteger, LFSupportReportExportErrorCode) {
  LFSupportReportExportErrorSourceUnavailable = 1,
  LFSupportReportExportErrorDestinationInvalid = 2,
  LFSupportReportExportErrorWriteFailure = 3,
};

/* Injected publication failure stages, available only in test builds. The
   stage is consumed once by the next publish call. */
typedef NS_ENUM(NSInteger, LFSupportReportExportFailureStage) {
  LFSupportReportExportFailureStageNone = 0,
  LFSupportReportExportFailureStageAfterFirstStagedFile = 1,
};

/* Foundation-only publication of the finalized report pair (report.txt and
   report.json) from a diagnostics bundle into a user-chosen folder.

   The helper never re-serializes the report: it copies the exact bundle bytes
   after applying the same bounded private-file check the host uses for copy.
   A destination that does not exist is created as a private folder via a
   single exclusive directory rename; an existing real directory is replaced
   atomically with a backup/rollback sequence so the end state is either the
   prior pair or the new pair, never a partial pair. Symlinks and non-directory
   destinations are rejected without writing. */
@interface LFSupportReportExport : NSObject

/* Returns [report.txt URL, report.json URL] when both files pass the bounded
   private read, otherwise nil. */
+ (nullable NSArray<NSURL *> *)reportPairURLsInBundleURL:
    (nullable NSURL *)bundleURL;

/* YES only when both report files pass the bounded private read. */
+ (BOOL)reportPairIsReadableInBundleURL:(nullable NSURL *)bundleURL;

/* Publishes the bundle's report pair into folderURL. Returns YES on success. */
+ (BOOL)publishReportPairFromBundleURL:(NSURL *)bundleURL
                           toFolderURL:(NSURL *)folderURL
                                 error:(NSError *_Nullable *_Nullable)error;

#if defined(LF_MACOS_HOST_TESTING)
/* Forces the next publication to fail at the given stage, then resets to none. */
+ (void)setPublishFailureStageForTesting:
    (LFSupportReportExportFailureStage)stage;
#endif

@end

NS_ASSUME_NONNULL_END

#endif
