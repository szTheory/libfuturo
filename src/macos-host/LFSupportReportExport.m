/* SPDX-License-Identifier: MIT */
#import "LFSupportReportExport.h"

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

NSString *const LFSupportReportExportErrorDomain =
    @"LFSupportReportExportErrorDomain";

/* Matches the host's bounded support-report read bound. */
static const off_t kLFSupportReportExportMaxBytes = (off_t)(512 * 1024);

static uint64_t lf_export_counter = 0;

#if defined(LF_MACOS_HOST_TESTING)
static LFSupportReportExportFailureStage gLFSupportReportExportFailureStage =
    LFSupportReportExportFailureStageNone;
#endif

static NSError *lf_export_error(LFSupportReportExportErrorCode code,
                                NSString *description) {
  return [NSError errorWithDomain:LFSupportReportExportErrorDomain
                             code:code
                         userInfo:@{NSLocalizedDescriptionKey : description}];
}

/* Open report.txt/report.json without following a symlink and require a
   current-user regular file with no group/other permission bits within the
   bounded size. Returns the exact bytes, or nil. */
static NSData *lf_export_read_private(NSString *path) {
  if (path.length == 0U) {
    return nil;
  }
  int descriptor = open(path.fileSystemRepresentation,
                        O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
  if (descriptor < 0) {
    return nil;
  }
  NSData *result = nil;
  struct stat info = {0};
  if (fstat(descriptor, &info) == 0 && S_ISREG(info.st_mode) &&
      info.st_uid == getuid() && (info.st_mode & (mode_t)077) == 0 &&
      info.st_size >= 0 && info.st_size <= kLFSupportReportExportMaxBytes) {
    NSMutableData *bytes =
        [NSMutableData dataWithLength:(NSUInteger)info.st_size];
    NSUInteger offset = 0U;
    BOOL ok = YES;
    while (offset < bytes.length) {
      const ssize_t count =
          read(descriptor, (uint8_t *)bytes.mutableBytes + offset,
               bytes.length - offset);
      if (count < 0 && errno == EINTR) {
        continue;
      }
      if (count <= 0) {
        ok = NO;
        break;
      }
      offset += (NSUInteger)count;
    }
    if (ok) {
      result = [bytes copy];
    }
  }
  (void)close(descriptor);
  return result;
}

#if defined(LF_MACOS_HOST_TESTING)
static BOOL lf_export_consume_forced_failure(void) {
  if (gLFSupportReportExportFailureStage ==
      LFSupportReportExportFailureStageAfterFirstStagedFile) {
    gLFSupportReportExportFailureStage = LFSupportReportExportFailureStageNone;
    return YES;
  }
  return NO;
}
#endif

static BOOL lf_export_write_all(int descriptor, NSData *data) {
  const uint8_t *bytes = data.bytes;
  size_t offset = 0U;
  while (offset < data.length) {
    const ssize_t count =
        write(descriptor, bytes + offset, data.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      return NO;
    }
    offset += (size_t)count;
  }
  return YES;
}

/* Write one file exclusively with mode 0600 and fsync it. */
static BOOL lf_export_write_exclusive(NSString *directory, NSString *name,
                                      NSData *data) {
  NSString *path = [directory stringByAppendingPathComponent:name];
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW,
                        0600);
  if (descriptor < 0) {
    return NO;
  }
  BOOL written = lf_export_write_all(descriptor, data);
  if (written && fsync(descriptor) != 0) {
    written = NO;
  }
  if (close(descriptor) != 0) {
    written = NO;
  }
  if (!written) {
    (void)unlink(path.fileSystemRepresentation);
  }
  return written;
}

static void lf_export_fsync_directory(NSString *directory) {
  int descriptor =
      open(directory.fileSystemRepresentation, O_RDONLY | O_CLOEXEC);
  if (descriptor < 0) {
    return;
  }
  (void)fsync(descriptor);
  (void)close(descriptor);
}

static void lf_export_remove_file(NSString *path) {
  if (path.length > 0U) {
    (void)unlink(path.fileSystemRepresentation);
  }
}

/* Remove only the files this helper may have created in a staging directory. */
static void lf_export_remove_staging(NSString *staging) {
  if (staging.length == 0U) {
    return;
  }
  lf_export_remove_file([staging stringByAppendingPathComponent:@"report.txt"]);
  lf_export_remove_file(
      [staging stringByAppendingPathComponent:@"report.json"]);
  (void)rmdir(staging.fileSystemRepresentation);
}

static NSString *lf_export_staging_path(NSString *parent, NSString *prefix) {
  const uint64_t counter =
      __atomic_add_fetch(&lf_export_counter, 1U, __ATOMIC_RELAXED);
  return [parent stringByAppendingPathComponent:
              [NSString stringWithFormat:@".%@.%ld.%llu.tmp", prefix,
                                         (long)getpid(),
                                         (unsigned long long)counter]];
}

/* Publish a pair into a folder that does not yet exist: stage both files in a
   hidden sibling directory, then rename it into place with one exclusive
   directory rename. */
static BOOL lf_export_publish_new_folder(NSString *target, NSData *text,
                                         NSData *json, NSError **error) {
  NSString *parent = [target stringByDeletingLastPathComponent];
  struct stat parentInfo = {0};
  if (lstat(parent.fileSystemRepresentation, &parentInfo) != 0 ||
      S_ISLNK(parentInfo.st_mode) || !S_ISDIR(parentInfo.st_mode)) {
    if (error != NULL) {
      *error = lf_export_error(LFSupportReportExportErrorDestinationInvalid,
                               @"The destination folder is unavailable.");
    }
    return NO;
  }
  NSString *staging =
      lf_export_staging_path(parent, [target lastPathComponent]);
  if (mkdir(staging.fileSystemRepresentation, 0700) != 0) {
    if (error != NULL) {
      *error = lf_export_error(LFSupportReportExportErrorWriteFailure,
                               @"The report folder could not be created.");
    }
    return NO;
  }
  BOOL ok = lf_export_write_exclusive(staging, @"report.txt", text);
#if defined(LF_MACOS_HOST_TESTING)
  if (ok && lf_export_consume_forced_failure()) {
    ok = NO;
  }
#endif
  if (ok) {
    ok = lf_export_write_exclusive(staging, @"report.json", json);
  }
  if (ok) {
    ok = renamex_np(staging.fileSystemRepresentation,
                    target.fileSystemRepresentation, RENAME_EXCL) == 0;
  }
  if (!ok) {
    lf_export_remove_staging(staging);
    if (error != NULL) {
      *error = lf_export_error(LFSupportReportExportErrorWriteFailure,
                               @"The support report could not be saved.");
    }
    return NO;
  }
  lf_export_fsync_directory(parent);
  return YES;
}

static BOOL lf_export_final_name_is_acceptable(NSString *path) {
  struct stat info = {0};
  if (lstat(path.fileSystemRepresentation, &info) != 0) {
    return errno == ENOENT;
  }
  return !S_ISLNK(info.st_mode) && S_ISREG(info.st_mode);
}

/* Publish a pair into an existing real directory: stage both files, back up
   the prior pair, rename both into place, and roll back on any failure. */
static BOOL lf_export_publish_existing_folder(NSString *folder, NSData *text,
                                              NSData *json, NSError **error) {
  NSString *textFinal = [folder stringByAppendingPathComponent:@"report.txt"];
  NSString *jsonFinal = [folder stringByAppendingPathComponent:@"report.json"];
  if (!lf_export_final_name_is_acceptable(textFinal) ||
      !lf_export_final_name_is_acceptable(jsonFinal)) {
    if (error != NULL) {
      *error = lf_export_error(LFSupportReportExportErrorDestinationInvalid,
                               @"The destination contains a non-regular file.");
    }
    return NO;
  }
  NSString *textTemp = lf_export_staging_path(folder, @"report.txt");
  NSString *jsonTemp = lf_export_staging_path(folder, @"report.json");
  BOOL ok = lf_export_write_exclusive(folder, [textTemp lastPathComponent],
                                      text);
#if defined(LF_MACOS_HOST_TESTING)
  if (ok && lf_export_consume_forced_failure()) {
    ok = NO;
  }
#endif
  if (ok) {
    ok = lf_export_write_exclusive(folder, [jsonTemp lastPathComponent], json);
  }
  if (!ok) {
    lf_export_remove_file(textTemp);
    lf_export_remove_file(jsonTemp);
    if (error != NULL) {
      *error = lf_export_error(LFSupportReportExportErrorWriteFailure,
                               @"The support report could not be saved.");
    }
    return NO;
  }
  NSString *textBackup = nil;
  NSString *jsonBackup = nil;
  BOOL textBackedUp = NO;
  BOOL jsonBackedUp = NO;
  struct stat info = {0};
  if (lstat(textFinal.fileSystemRepresentation, &info) == 0) {
    textBackup = lf_export_staging_path(folder, @"report.txt.bak");
    if (rename(textFinal.fileSystemRepresentation,
               textBackup.fileSystemRepresentation) != 0) {
      ok = NO;
    } else {
      textBackedUp = YES;
    }
  }
  if (ok && lstat(jsonFinal.fileSystemRepresentation, &info) == 0) {
    jsonBackup = lf_export_staging_path(folder, @"report.json.bak");
    if (rename(jsonFinal.fileSystemRepresentation,
               jsonBackup.fileSystemRepresentation) != 0) {
      ok = NO;
    } else {
      jsonBackedUp = YES;
    }
  }
  if (ok &&
      rename(textTemp.fileSystemRepresentation,
             textFinal.fileSystemRepresentation) != 0) {
    ok = NO;
  }
  if (ok &&
      rename(jsonTemp.fileSystemRepresentation,
             jsonFinal.fileSystemRepresentation) != 0) {
    ok = NO;
  }
  if (!ok) {
    /* Remove anything new, restore the prior pair, and remove staged files. */
    lf_export_remove_file(textFinal);
    lf_export_remove_file(jsonFinal);
    if (textBackedUp) {
      (void)rename(textBackup.fileSystemRepresentation,
                   textFinal.fileSystemRepresentation);
    }
    if (jsonBackedUp) {
      (void)rename(jsonBackup.fileSystemRepresentation,
                   jsonFinal.fileSystemRepresentation);
    }
    lf_export_remove_file(textTemp);
    lf_export_remove_file(jsonTemp);
    if (error != NULL) {
      *error = lf_export_error(LFSupportReportExportErrorWriteFailure,
                               @"The support report could not be saved.");
    }
    return NO;
  }
  if (textBackedUp) {
    lf_export_remove_file(textBackup);
  }
  if (jsonBackedUp) {
    lf_export_remove_file(jsonBackup);
  }
  lf_export_fsync_directory(folder);
  return YES;
}

@implementation LFSupportReportExport

+ (NSArray<NSURL *> *)reportPairURLsInBundleURL:(NSURL *)bundleURL {
  if (bundleURL == nil) {
    return nil;
  }
  NSURL *textURL = [bundleURL URLByAppendingPathComponent:@"report.txt"];
  NSURL *jsonURL = [bundleURL URLByAppendingPathComponent:@"report.json"];
  if (lf_export_read_private(textURL.path) == nil ||
      lf_export_read_private(jsonURL.path) == nil) {
    return nil;
  }
  return @[ textURL, jsonURL ];
}

+ (BOOL)reportPairIsReadableInBundleURL:(NSURL *)bundleURL {
  return [self reportPairURLsInBundleURL:bundleURL] != nil;
}

+ (BOOL)publishReportPairFromBundleURL:(NSURL *)bundleURL
                           toFolderURL:(NSURL *)folderURL
                                 error:(NSError **)error {
  if (bundleURL == nil || folderURL == nil || folderURL.path.length == 0U) {
    if (error != NULL) {
      *error = lf_export_error(LFSupportReportExportErrorDestinationInvalid,
                               @"The destination folder is unavailable.");
    }
    return NO;
  }
  NSData *text = lf_export_read_private(
      [bundleURL URLByAppendingPathComponent:@"report.txt"].path);
  NSData *json = lf_export_read_private(
      [bundleURL URLByAppendingPathComponent:@"report.json"].path);
  if (text == nil || json == nil) {
    if (error != NULL) {
      *error = lf_export_error(LFSupportReportExportErrorSourceUnavailable,
                               @"The support report is unavailable.");
    }
    return NO;
  }
  struct stat target = {0};
  if (lstat(folderURL.path.fileSystemRepresentation, &target) == 0) {
    if (S_ISLNK(target.st_mode) || !S_ISDIR(target.st_mode)) {
      if (error != NULL) {
        *error = lf_export_error(LFSupportReportExportErrorDestinationInvalid,
                                 @"The destination is not a folder.");
      }
      return NO;
    }
    return lf_export_publish_existing_folder(folderURL.path, text, json, error);
  }
  if (errno != ENOENT) {
    if (error != NULL) {
      *error = lf_export_error(LFSupportReportExportErrorDestinationInvalid,
                               @"The destination folder is unavailable.");
    }
    return NO;
  }
  return lf_export_publish_new_folder(folderURL.path, text, json, error);
}

#if defined(LF_MACOS_HOST_TESTING)
+ (void)setPublishFailureStageForTesting:
    (LFSupportReportExportFailureStage)stage {
  gLFSupportReportExportFailureStage = stage;
}
#endif

@end
