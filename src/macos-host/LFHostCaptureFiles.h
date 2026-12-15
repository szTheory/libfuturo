/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTCAPTUREFILES_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTCAPTUREFILES_H

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(int, LFHostCaptureFilesWriteResult) {
  LFHostCaptureFilesWriteSuccess = 0,
  LFHostCaptureFilesWriteFailure = 1,
  LFHostCaptureFilesWriteNotEnoughSpace = 2,
};

typedef NS_ENUM(int, LFHostCaptureFilesPublishResult) {
  LFHostCaptureFilesPublishSuccess = 0,
  LFHostCaptureFilesPublishWriteFailure = 1,
  LFHostCaptureFilesPublishNotEnoughSpace = 2,
  LFHostCaptureFilesPublishDestinationExists = 3,
};

/* Creates the destination directory once, then requires a real, current-user,
   private and writable directory. An existing directory is never chmod'ed. */
FOUNDATION_EXPORT BOOL LFHostCaptureFilesEnsurePrivateDirectory(NSString *path);

/* Takes the shared advisory lock that marks a staging file in directory as
   live. Returns a descriptor for LFHostCaptureFilesUnlockStaging, or -1 when
   the folder cannot be locked (the sweep cannot lock it then either). */
FOUNDATION_EXPORT int LFHostCaptureFilesLockStaging(NSString *directory);
FOUNDATION_EXPORT void LFHostCaptureFilesUnlockStaging(int descriptor);

/* Removes stale hidden staging files owned by this user. Does nothing while any
   process holds the staging lock. Symlinks, foreign files, directories, and
   unrelated names are never touched. */
FOUNDATION_EXPORT void LFHostCaptureFilesSweepStalePartials(
    NSString *directory);

/* Writes one staging file with O_EXCL | O_NOFOLLOW, mode 0600, fsynced and
   closed. Returns a LFHostCaptureFilesWriteResult; on any non-success it
   unlinks the staging path. */
FOUNDATION_EXPORT int LFHostCaptureFilesWriteStaging(NSString *stagingPath,
                                                     NSData *data);

/* Writes every byte to an open descriptor. Returns a
   LFHostCaptureFilesWriteResult. */
FOUNDATION_EXPORT int LFHostCaptureFilesWriteAll(int descriptor, NSData *data);

FOUNDATION_EXPORT void LFHostCaptureFilesFsyncDirectory(NSString *directory);

/* Fsyncs the staging file, publishes it with renamex_np(RENAME_EXCL), and
   fsyncs the parent directory on success. Unlinks the staging path on every
   non-success result. Returns a LFHostCaptureFilesPublishResult. */
FOUNDATION_EXPORT int LFHostCaptureFilesPublishStaging(NSString *stagingPath,
                                                       NSString *finalPath);

/* Builds LibFuturo-<token>-YYYYMMDD-HHMMSS.<extension>, or the -<suffix>
   collision form when suffix > 1. Uses en_US_POSIX and the local time zone. */
FOUNDATION_EXPORT NSString *LFHostCaptureFilesBasename(
    NSString *profileToken, NSDate *date, NSUInteger suffix,
    NSString *extension);

NS_ASSUME_NONNULL_END

#endif
