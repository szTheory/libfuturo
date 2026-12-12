/* SPDX-License-Identifier: MIT */
#import "LFHostCapture.h"

#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

NSString *const LFHostCaptureErrorDomain = @"LFHostCaptureErrorDomain";

static const NSUInteger kLFHostCaptureMaximumDimension = 1024U;
static const NSUInteger kLFHostCaptureMaximumSuffix = 1000U;

#if defined(LF_MACOS_HOST_TESTING)
static volatile int gLFHostCaptureEncodeFailure = 0;
static volatile int gLFHostCaptureWriteFailure = 0;
static volatile int gLFHostCaptureNotEnoughSpace = 0;
static void (^gLFHostCaptureWorkObserver)(BOOL isMainThread) = nil;
static NSDate *gLFHostCaptureFixedDate = nil;
#endif

static NSError *lf_capture_error(LFHostCaptureErrorCode code,
                                 NSString *description) {
  return [NSError errorWithDomain:LFHostCaptureErrorDomain
                             code:code
                         userInfo:@{NSLocalizedDescriptionKey : description}];
}

static NSString *lf_capture_stage_description_for_code(
    LFHostCaptureErrorCode code) {
  switch (code) {
    case LFHostCaptureErrorSurfaceInvalid:
      return @"The display surface is invalid.";
    case LFHostCaptureErrorDestinationInvalid:
      return @"The destination folder is unavailable.";
    case LFHostCaptureErrorEncodeFailure:
      return @"The screenshot could not be encoded.";
    case LFHostCaptureErrorNotEnoughSpace:
      return @"There is not enough space to save the screenshot.";
    case LFHostCaptureErrorWriteFailure:
    default:
      return @"The screenshot could not be written.";
  }
}

#if defined(LF_MACOS_HOST_TESTING)
static BOOL lf_capture_consume_flag(volatile int *flag) {
  return __atomic_exchange_n(flag, 0, __ATOMIC_RELAXED) != 0;
}
#endif

static dispatch_queue_t lf_capture_queue(void) {
  static dispatch_queue_t queue = NULL;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    dispatch_queue_attr_t attributes = dispatch_queue_attr_make_with_qos_class(
        DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0);
    queue = dispatch_queue_create("org.libfuturo.host.capture", attributes);
  });
  return queue;
}

static BOOL lf_capture_surface_is_valid(LFDisplaySurface *surface) {
  if (surface == nil || surface.width == 0U || surface.height == 0U ||
      surface.width > kLFHostCaptureMaximumDimension ||
      surface.height > kLFHostCaptureMaximumDimension ||
      surface.width > NSUIntegerMax / LFDisplayBytesPerPixel) {
    return NO;
  }
  const NSUInteger rowBytes = surface.width * LFDisplayBytesPerPixel;
  if (surface.bytesPerRow != rowBytes ||
      surface.height > NSUIntegerMax / rowBytes ||
      surface.rgbaBytes.length != surface.bytesPerRow * surface.height) {
    return NO;
  }
  return YES;
}

static NSString *lf_capture_basename(NSString *profileToken, NSDate *date,
                                     NSUInteger suffix) {
  NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
  formatter.locale =
      [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
  formatter.timeZone = [NSTimeZone localTimeZone];
  formatter.dateFormat = @"yyyyMMdd-HHmmss";
  NSString *timestamp = [formatter stringFromDate:date];
  NSString *token = LFHostCaptureSanitizedProfileToken(profileToken);
  if (suffix <= 1U) {
    return [NSString stringWithFormat:@"LibFuturo-%@-%@.png", token, timestamp];
  }
  return [NSString stringWithFormat:@"LibFuturo-%@-%@-%lu.png", token,
                                    timestamp, (unsigned long)suffix];
}

/* Creates the destination directory once, then requires a real, current-user,
   private and writable directory. An existing directory is never chmod'ed. */
static BOOL lf_capture_ensure_private_directory(NSString *path) {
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

/* Removes stale hidden staging files owned by this user. Symlinks, foreign
   files, directories, and unrelated names are never touched. */
static void lf_capture_sweep_stale_partials(NSString *directory) {
  DIR *handle = opendir(directory.fileSystemRepresentation);
  if (handle == NULL) {
    return;
  }
  struct dirent *entry = NULL;
  while ((entry = readdir(handle)) != NULL) {
    const char *name = entry->d_name;
    if (name == NULL || name[0] != '.') {
      continue;
    }
    const size_t length = strlen(name);
    if (length <= 8U || strcmp(name + length - 8U, ".partial") != 0) {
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

/* Returns 0 on success, 1 on an I/O failure and 2 when the disk is full. */
static int lf_capture_write_all(int descriptor, NSData *data) {
  const uint8_t *bytes = data.bytes;
  size_t offset = 0U;
  while (offset < data.length) {
    const ssize_t count =
        write(descriptor, bytes + offset, data.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      return errno == ENOSPC ? 2 : 1;
    }
    offset += (size_t)count;
  }
  return 0;
}

static int lf_capture_write_staging(NSString *stagingPath, NSData *data) {
  int descriptor =
      open(stagingPath.fileSystemRepresentation,
           O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW,
           (mode_t)0600);
  if (descriptor < 0) {
    return errno == ENOSPC ? 2 : 1;
  }
  int code = lf_capture_write_all(descriptor, data);
  if (code == 0 && fsync(descriptor) != 0) {
    code = errno == ENOSPC ? 2 : 1;
  }
  if (close(descriptor) != 0 && code == 0) {
    code = errno == ENOSPC ? 2 : 1;
  }
  if (code != 0) {
    (void)unlink(stagingPath.fileSystemRepresentation);
  }
  return code;
}

static void lf_capture_fsync_directory(NSString *directory) {
  int descriptor =
      open(directory.fileSystemRepresentation, O_RDONLY | O_CLOEXEC);
  if (descriptor < 0) {
    return;
  }
  (void)fsync(descriptor);
  (void)close(descriptor);
}

/* Stages, fsyncs, and publishes one PNG under the first free neutral name.
   Never overwrites an existing file and never leaves staging behind. */
static BOOL lf_capture_publish(NSData *pngData, NSString *directoryPath,
                               NSString *profileToken, BOOL failWithNoSpace,
                               BOOL failWithWrite,
                               NSURL *_Nullable *_Nullable fileURL,
                               NSError *_Nullable *_Nullable error) {
  if (directoryPath.length == 0U) {
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorDestinationInvalid,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorDestinationInvalid));
    }
    return NO;
  }
  if (!lf_capture_ensure_private_directory(directoryPath)) {
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorDestinationInvalid,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorDestinationInvalid));
    }
    return NO;
  }
  lf_capture_sweep_stale_partials(directoryPath);

  if (failWithWrite) {
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorWriteFailure,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorWriteFailure));
    }
    return NO;
  }

  NSDate *captureDate = [NSDate date];
#if defined(LF_MACOS_HOST_TESTING)
  if (gLFHostCaptureFixedDate != nil) {
    captureDate = gLFHostCaptureFixedDate;
  }
#endif

  for (NSUInteger suffix = 1U; suffix <= kLFHostCaptureMaximumSuffix;
       ++suffix) {
    NSString *basename =
        lf_capture_basename(profileToken, captureDate, suffix);
    NSString *stagingName =
        [NSString stringWithFormat:@".%@.partial", basename];
    NSString *stagingPath =
        [directoryPath stringByAppendingPathComponent:stagingName];
    NSString *finalPath =
        [directoryPath stringByAppendingPathComponent:basename];

    int writeCode = failWithNoSpace ? 2
                                    : lf_capture_write_staging(stagingPath,
                                                               pngData);
    if (writeCode == 2) {
      if (error != NULL) {
        *error = lf_capture_error(LFHostCaptureErrorNotEnoughSpace,
                                  lf_capture_stage_description_for_code(
                                      LFHostCaptureErrorNotEnoughSpace));
      }
      return NO;
    }
    if (writeCode != 0) {
      if (error != NULL) {
        *error = lf_capture_error(LFHostCaptureErrorWriteFailure,
                                  lf_capture_stage_description_for_code(
                                      LFHostCaptureErrorWriteFailure));
      }
      return NO;
    }

    if (renamex_np(stagingPath.fileSystemRepresentation,
                   finalPath.fileSystemRepresentation, RENAME_EXCL) == 0) {
      lf_capture_fsync_directory(directoryPath);
      if (fileURL != NULL) {
        *fileURL = [NSURL fileURLWithPath:finalPath isDirectory:NO];
      }
      return YES;
    }
    const int renameError = errno;
    (void)unlink(stagingPath.fileSystemRepresentation);
    if (renameError == EEXIST) {
      continue;
    }
    if (error != NULL) {
      const LFHostCaptureErrorCode code =
          renameError == ENOSPC ? LFHostCaptureErrorNotEnoughSpace
                                : LFHostCaptureErrorWriteFailure;
      *error = lf_capture_error(code,
                                lf_capture_stage_description_for_code(code));
    }
    return NO;
  }

  if (error != NULL) {
    *error = lf_capture_error(LFHostCaptureErrorWriteFailure,
                              lf_capture_stage_description_for_code(
                                  LFHostCaptureErrorWriteFailure));
  }
  return NO;
}

@implementation LFHostCapture

+ (NSURL *)defaultDestinationDirectoryURL {
  NSURL *home = [NSURL fileURLWithPath:NSHomeDirectory() isDirectory:YES];
  return [[home URLByAppendingPathComponent:@"Pictures" isDirectory:YES]
      URLByAppendingPathComponent:@"LibFuturo" isDirectory:YES];
}

+ (NSData *)pngDataForSurface:(LFDisplaySurface *)surface
                        error:(NSError **)error {
  if (!lf_capture_surface_is_valid(surface)) {
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorSurfaceInvalid,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorSurfaceInvalid));
    }
    return nil;
  }
  CGImageRef image = [LFDisplayAdapter copyCGImageForSurface:surface];
  if (image == NULL) {
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorEncodeFailure,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorEncodeFailure));
    }
    return nil;
  }
  NSMutableData *encoded = [NSMutableData data];
  CGImageDestinationRef destination = CGImageDestinationCreateWithData(
      (__bridge CFMutableDataRef)encoded,
      (__bridge CFStringRef)UTTypePNG.identifier, 1U, NULL);
  if (destination == NULL) {
    CGImageRelease(image);
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorEncodeFailure,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorEncodeFailure));
    }
    return nil;
  }
  CGImageDestinationAddImage(destination, image,
                             (__bridge CFDictionaryRef)@{});
  const BOOL finalized = CGImageDestinationFinalize(destination);
  CFRelease(destination);
  CGImageRelease(image);
  if (!finalized || encoded.length == 0U) {
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorEncodeFailure,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorEncodeFailure));
    }
    return nil;
  }
  return [encoded copy];
}

+ (BOOL)publishPNGData:(NSData *)pngData
        toDirectoryURL:(NSURL *)directoryURL
          profileToken:(NSString *)profileToken
               fileURL:(NSURL **)fileURL
                 error:(NSError **)error {
  if (pngData.length == 0U) {
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorWriteFailure,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorWriteFailure));
    }
    return NO;
  }
  return lf_capture_publish(pngData, directoryURL.path, profileToken, NO, NO,
                            fileURL, error);
}

- (void)saveScreenshotForSurface:(LFDisplaySurface *)surface
                    profileToken:(NSString *)profileToken
                    directoryURL:(NSURL *)directoryURL
                      completion:(LFHostCaptureSaveCompletion)completion {
  dispatch_async(lf_capture_queue(), ^{
#if defined(LF_MACOS_HOST_TESTING)
    void (^observer)(BOOL) = gLFHostCaptureWorkObserver;
    if (observer != nil) {
      observer([NSThread isMainThread]);
    }
    const BOOL failEncode =
        lf_capture_consume_flag(&gLFHostCaptureEncodeFailure);
    const BOOL failWrite =
        lf_capture_consume_flag(&gLFHostCaptureWriteFailure);
    const BOOL failNoSpace =
        lf_capture_consume_flag(&gLFHostCaptureNotEnoughSpace);
#else
    const BOOL failEncode = NO;
    const BOOL failWrite = NO;
    const BOOL failNoSpace = NO;
#endif
    NSError *error = nil;
    NSData *pngData = nil;
    if (failEncode) {
      error = lf_capture_error(LFHostCaptureErrorEncodeFailure,
                               lf_capture_stage_description_for_code(
                                   LFHostCaptureErrorEncodeFailure));
    } else {
      pngData = [LFHostCapture pngDataForSurface:surface error:&error];
    }
    if (pngData != nil) {
      NSURL *fileURL = nil;
      (void)lf_capture_publish(pngData, directoryURL.path, profileToken,
                               failNoSpace, failWrite, &fileURL, &error);
      dispatch_async(dispatch_get_main_queue(), ^{
        if (completion != nil) {
          completion(fileURL != nil, fileURL, error);
        }
      });
      return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
      if (completion != nil) {
        completion(NO, nil, error);
      }
    });
  });
}

- (void)copyScreenshotForSurface:(LFDisplaySurface *)surface
                      completion:(LFHostCaptureCopyCompletion)completion {
  dispatch_async(lf_capture_queue(), ^{
#if defined(LF_MACOS_HOST_TESTING)
    void (^observer)(BOOL) = gLFHostCaptureWorkObserver;
    if (observer != nil) {
      observer([NSThread isMainThread]);
    }
    const BOOL failEncode =
        lf_capture_consume_flag(&gLFHostCaptureEncodeFailure);
#else
    const BOOL failEncode = NO;
#endif
    NSError *error = nil;
    NSData *pngData = nil;
    if (failEncode) {
      error = lf_capture_error(LFHostCaptureErrorEncodeFailure,
                               lf_capture_stage_description_for_code(
                                   LFHostCaptureErrorEncodeFailure));
    } else {
      pngData = [LFHostCapture pngDataForSurface:surface error:&error];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
      if (completion != nil) {
        completion(pngData != nil, pngData, error);
      }
    });
  });
}

#if defined(LF_MACOS_HOST_TESTING)
+ (void)setEncodeFailureForTesting:(BOOL)failNextEncode {
  __atomic_store_n(&gLFHostCaptureEncodeFailure, failNextEncode ? 1 : 0,
                   __ATOMIC_RELAXED);
}

+ (void)setWriteFailureForTesting:(BOOL)failNextWrite {
  __atomic_store_n(&gLFHostCaptureWriteFailure, failNextWrite ? 1 : 0,
                   __ATOMIC_RELAXED);
}

+ (void)setNotEnoughSpaceForTesting:(BOOL)failNextWriteWithNoSpace {
  __atomic_store_n(&gLFHostCaptureNotEnoughSpace,
                   failNextWriteWithNoSpace ? 1 : 0, __ATOMIC_RELAXED);
}

+ (void)setWorkThreadObserverForTesting:
    (void (^)(BOOL isMainThread))observer {
  gLFHostCaptureWorkObserver = [observer copy];
}

+ (void)setCaptureDateForTesting:(NSDate *)date {
  gLFHostCaptureFixedDate = [date copy];
}

+ (NSString *)screenshotBasenameForProfileToken:(NSString *)profileToken
                                           date:(NSDate *)date
                                         suffix:(NSUInteger)suffix {
  return lf_capture_basename(profileToken, date, suffix);
}

+ (BOOL)pngData:(NSData *)pngData
    matchesSurface:(LFDisplaySurface *)surface
             error:(NSError **)error {
  if (pngData == nil || !lf_capture_surface_is_valid(surface)) {
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorSurfaceInvalid,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorSurfaceInvalid));
    }
    return NO;
  }
  CGImageSourceRef source =
      CGImageSourceCreateWithData((__bridge CFDataRef)pngData, NULL);
  CGImageRef image = source != NULL
      ? CGImageSourceCreateImageAtIndex(source, 0U, NULL)
      : NULL;
  if (source != NULL) {
    CFRelease(source);
  }
  if (image == NULL || CGImageGetWidth(image) != surface.width ||
      CGImageGetHeight(image) != surface.height) {
    if (image != NULL) {
      CGImageRelease(image);
    }
    if (error != NULL) {
      *error = lf_capture_error(LFHostCaptureErrorEncodeFailure,
                                lf_capture_stage_description_for_code(
                                    LFHostCaptureErrorEncodeFailure));
    }
    return NO;
  }
  NSMutableData *decoded =
      [NSMutableData dataWithLength:surface.rgbaBytes.length];
  CGColorSpaceRef colorSpace =
      CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGContextRef context = colorSpace != NULL
      ? CGBitmapContextCreate(decoded.mutableBytes, surface.width,
                              surface.height, 8U, surface.bytesPerRow,
                              colorSpace,
                              (CGBitmapInfo)kCGBitmapByteOrder32Big |
                                  (CGBitmapInfo)kCGImageAlphaPremultipliedLast)
      : NULL;
  if (colorSpace != NULL) {
    CGColorSpaceRelease(colorSpace);
  }
  BOOL matches = NO;
  if (context != NULL) {
    CGContextSetInterpolationQuality(context, kCGInterpolationNone);
    CGContextSetBlendMode(context, kCGBlendModeCopy);
    CGContextDrawImage(context, CGRectMake(0.0, 0.0, (CGFloat)surface.width,
                                           (CGFloat)surface.height),
                       image);
    matches = decoded.length == surface.rgbaBytes.length &&
              memcmp(decoded.bytes, surface.rgbaBytes.bytes,
                     surface.rgbaBytes.length) == 0;
    CGContextRelease(context);
  }
  CGImageRelease(image);
  if (!matches && error != NULL) {
    *error = lf_capture_error(LFHostCaptureErrorEncodeFailure,
                              lf_capture_stage_description_for_code(
                                  LFHostCaptureErrorEncodeFailure));
  }
  return matches;
}
#endif

@end
