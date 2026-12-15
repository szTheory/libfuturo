/* SPDX-License-Identifier: MIT */
#import "LFHostCaptureFiles.h"

#import "LFHostCapture.h"

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <unistd.h>

BOOL LFHostCaptureFilesEnsurePrivateDirectory(NSString *path) {
  if (path.length == 0U) {
    return NO;
  }
  struct stat info = {0};
  if (lstat(path.fileSystemRepresentation, &info) != 0) {
    if (errno != ENOENT) {
      return NO;
    }
    if (mkdir(path.fileSystemRepresentation, (mode_t)0700) != 0) {
      return NO;
    }
    info = (struct stat){0};
    if (lstat(path.fileSystemRepresentation, &info) != 0) {
      return NO;
    }
  }
  if (!S_ISDIR(info.st_mode) || S_ISLNK(info.st_mode)) {
    return NO;
  }
  if (info.st_uid != getuid() || (info.st_mode & (mode_t)077) != 0) {
    return NO;
  }
  return access(path.fileSystemRepresentation, W_OK | X_OK) == 0;
}

int LFHostCaptureFilesLockStaging(NSString *directory) {
  const int descriptor =
      open(directory.fileSystemRepresentation, O_RDONLY | O_CLOEXEC);
  if (descriptor < 0) {
    return -1;
  }
  while (flock(descriptor, LOCK_SH) != 0) {
    if (errno != EINTR) {
      (void)close(descriptor);
      return -1;
    }
  }
  return descriptor;
}

void LFHostCaptureFilesUnlockStaging(int descriptor) {
  if (descriptor >= 0) {
    (void)close(descriptor);
  }
}

void LFHostCaptureFilesSweepStalePartials(NSString *directory) {
  DIR *handle = opendir(directory.fileSystemRepresentation);
  if (handle == NULL) {
    return;
  }
  /* Every writer, in this process or another, holds the shared lock while its
     partial exists, and the kernel drops it if that owner dies. Without the
     exclusive lock some partial may still be live, so sweep nothing. */
  if (flock(dirfd(handle), LOCK_EX | LOCK_NB) != 0) {
    (void)closedir(handle);
    return;
  }
  struct dirent *entry = NULL;
  while ((entry = readdir(handle)) != NULL) {
    const char *name = entry->d_name;
    if (name == NULL || name[0] != '.') {
      continue;
    }
    const size_t length = strlen(name);
    /* Only this product's own staging files: ".<LibFuturo-basename>.partial".
       A user's unrelated hidden "*.partial" file must never be unlinked. */
    if (length <= 18U || strncmp(name, ".LibFuturo-", 11U) != 0 ||
        strcmp(name + length - 8U, ".partial") != 0) {
      continue;
    }
    NSString *candidateName = [NSString stringWithUTF8String:name];
    if (candidateName == nil) {
      continue;
    }
    NSString *candidatePath =
        [directory stringByAppendingPathComponent:candidateName];
    struct stat info = {0};
    if (lstat(candidatePath.fileSystemRepresentation, &info) != 0) {
      continue;
    }
    if (!S_ISREG(info.st_mode) || info.st_uid != getuid()) {
      continue;
    }
    (void)unlink(candidatePath.fileSystemRepresentation);
  }
  (void)closedir(handle);
}

int LFHostCaptureFilesWriteAll(int descriptor, NSData *data) {
  const uint8_t *bytes = data.bytes;
  size_t offset = 0U;
  while (offset < data.length) {
    const ssize_t count =
        write(descriptor, bytes + offset, data.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      return errno == ENOSPC ? LFHostCaptureFilesWriteNotEnoughSpace
                             : LFHostCaptureFilesWriteFailure;
    }
    offset += (size_t)count;
  }
  return LFHostCaptureFilesWriteSuccess;
}

int LFHostCaptureFilesWriteStaging(NSString *stagingPath, NSData *data) {
  int descriptor =
      open(stagingPath.fileSystemRepresentation,
           O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW,
           (mode_t)0600);
  if (descriptor < 0) {
    return errno == ENOSPC ? LFHostCaptureFilesWriteNotEnoughSpace
                           : LFHostCaptureFilesWriteFailure;
  }
  int code = LFHostCaptureFilesWriteAll(descriptor, data);
  if (code == LFHostCaptureFilesWriteSuccess && fsync(descriptor) != 0) {
    code = errno == ENOSPC ? LFHostCaptureFilesWriteNotEnoughSpace
                           : LFHostCaptureFilesWriteFailure;
  }
  if (close(descriptor) != 0 && code == LFHostCaptureFilesWriteSuccess) {
    code = errno == ENOSPC ? LFHostCaptureFilesWriteNotEnoughSpace
                           : LFHostCaptureFilesWriteFailure;
  }
  if (code != LFHostCaptureFilesWriteSuccess) {
    (void)unlink(stagingPath.fileSystemRepresentation);
  }
  return code;
}

void LFHostCaptureFilesFsyncDirectory(NSString *directory) {
  int descriptor =
      open(directory.fileSystemRepresentation, O_RDONLY | O_CLOEXEC);
  if (descriptor < 0) {
    return;
  }
  (void)fsync(descriptor);
  (void)close(descriptor);
}

int LFHostCaptureFilesPublishStaging(NSString *stagingPath,
                                     NSString *finalPath) {
  int descriptor =
      open(stagingPath.fileSystemRepresentation, O_RDONLY | O_CLOEXEC);
  if (descriptor >= 0) {
    (void)fsync(descriptor);
    (void)close(descriptor);
  }
  if (renamex_np(stagingPath.fileSystemRepresentation,
                 finalPath.fileSystemRepresentation, RENAME_EXCL) == 0) {
    LFHostCaptureFilesFsyncDirectory(
        finalPath.stringByDeletingLastPathComponent);
    return LFHostCaptureFilesPublishSuccess;
  }
  const int renameError = errno;
  (void)unlink(stagingPath.fileSystemRepresentation);
  if (renameError == EEXIST) {
    return LFHostCaptureFilesPublishDestinationExists;
  }
  return renameError == ENOSPC ? LFHostCaptureFilesPublishNotEnoughSpace
                               : LFHostCaptureFilesPublishWriteFailure;
}

NSString *LFHostCaptureFilesBasename(NSString *profileToken, NSDate *date,
                                     NSUInteger suffix, NSString *extension) {
  NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
  formatter.locale =
      [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
  formatter.timeZone = [NSTimeZone localTimeZone];
  formatter.dateFormat = @"yyyyMMdd-HHmmss";
  NSString *timestamp = [formatter stringFromDate:date];
  NSString *token = LFHostCaptureSanitizedProfileToken(profileToken);
  if (suffix <= 1U) {
    return [NSString stringWithFormat:@"LibFuturo-%@-%@.%@", token, timestamp,
                                      extension];
  }
  return [NSString stringWithFormat:@"LibFuturo-%@-%@-%lu.%@", token, timestamp,
                                    (unsigned long)suffix, extension];
}
