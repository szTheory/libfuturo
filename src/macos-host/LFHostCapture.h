/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTCAPTURE_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFHOSTCAPTURE_H

#import <Foundation/Foundation.h>

#import "LFHost.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const LFHostCaptureErrorDomain;

typedef NS_ENUM(NSInteger, LFHostCaptureErrorCode) {
  LFHostCaptureErrorSurfaceInvalid = 1,
  LFHostCaptureErrorDestinationInvalid = 2,
  LFHostCaptureErrorEncodeFailure = 3,
  LFHostCaptureErrorWriteFailure = 4,
  LFHostCaptureErrorNotEnoughSpace = 5,
};

typedef void (^LFHostCaptureSaveCompletion)(BOOL success,
                                            NSURL *_Nullable fileURL,
                                            NSError *_Nullable error);
typedef void (^LFHostCaptureCopyCompletion)(BOOL success,
                                            NSData *_Nullable pngData,
                                            NSError *_Nullable error);

/* Neutral, filename-safe token for a profile kind. Used when a session has no
   real profile identity to expose. Kept inline so the session and the capture
   component share one mapping without a link dependency on each other. */
static inline NSString *LFHostCaptureTokenForProfileKind(LFHostProfileKind kind) {
  switch (kind) {
    case LFHostProfileKindA78:
      return @"a78";
    case LFHostProfileKindDMG:
      return @"dmg";
    case LFHostProfileKindPAL:
      return @"pal";
    case LFHostProfileKindNES:
      return @"nes";
    default:
      return @"capture";
  }
}

/* Sanitizes an arbitrary identity string for a filename: keeps only
   [A-Za-z0-9._-], replaces every other run with a single hyphen, trims
   surrounding hyphens, and returns "unknown" when nothing remains. */
static inline NSString *LFHostCaptureSanitizedProfileToken(
    NSString *_Nullable token) {
  if (token.length == 0U) {
    return @"unknown";
  }
  NSMutableString *result =
      [NSMutableString stringWithCapacity:token.length];
  BOOL lastWasHyphen = NO;
  for (NSUInteger index = 0U; index < token.length; ++index) {
    const unichar character = [token characterAtIndex:index];
    const BOOL allowed = (character >= 'A' && character <= 'Z') ||
                         (character >= 'a' && character <= 'z') ||
                         (character >= '0' && character <= '9') ||
                         character == '.' || character == '_' ||
                         character == '-';
    if (allowed) {
      [result appendFormat:@"%C", character];
      lastWasHyphen = character == '-';
    } else if (!lastWasHyphen) {
      [result appendString:@"-"];
      lastWasHyphen = YES;
    }
  }
  while ([result hasPrefix:@"-"]) {
    [result deleteCharactersInRange:NSMakeRange(0U, 1U)];
  }
  while ([result hasSuffix:@"-"]) {
    [result deleteCharactersInRange:
                  NSMakeRange(result.length - 1U, 1U)];
  }
  return result.length > 0U ? result : @"unknown";
}

/* Encodes and publishes screenshots of the presented profile raster.
   Encoding uses exactly LFDisplayAdapter's sRGB conversion; publication is a
   staged write with an exclusive rename into a private destination folder.
   Frame snapshots are taken by the caller on the main queue; every encode and
   file operation runs on one private serial utility queue. */
@interface LFHostCapture : NSObject

/* ~/Pictures/LibFuturo. Never created until a publish needs it. */
+ (NSURL *)defaultDestinationDirectoryURL;

+ (nullable NSData *)pngDataForSurface:(LFDisplaySurface *)surface
                                 error:(NSError *_Nullable *_Nullable)error;

+ (BOOL)publishPNGData:(NSData *)pngData
         toDirectoryURL:(NSURL *)directoryURL
           profileToken:(NSString *)profileToken
                fileURL:(NSURL *_Nullable *_Nullable)fileURL
                  error:(NSError *_Nullable *_Nullable)error;

- (void)saveScreenshotForSurface:(LFDisplaySurface *)surface
                    profileToken:(NSString *)profileToken
                    directoryURL:(NSURL *)directoryURL
                      completion:(LFHostCaptureSaveCompletion)completion;

- (void)copyScreenshotForSurface:(LFDisplaySurface *)surface
                      completion:(LFHostCaptureCopyCompletion)completion;

#if defined(LF_MACOS_HOST_TESTING)
/* Failure injectors. Each is consumed once by the next asynchronous save. */
+ (void)setEncodeFailureForTesting:(BOOL)failNextEncode;
+ (void)setWriteFailureForTesting:(BOOL)failNextWrite;
+ (void)setNotEnoughSpaceForTesting:(BOOL)failNextWriteWithNoSpace;
/* Runs at the start of the capture-queue work with [NSThread isMainThread]. */
+ (void)setWorkThreadObserverForTesting:
    (nullable void (^)(BOOL isMainThread))observer;
/* Freezes the timestamp used for new basenames, for deterministic tests. */
+ (void)setCaptureDateForTesting:(nullable NSDate *)date;
/* Decodes pngData and compares it byte-for-byte with the surface raster. */
+ (BOOL)pngData:(NSData *)pngData
    matchesSurface:(LFDisplaySurface *)surface
             error:(NSError *_Nullable *_Nullable)error;
+ (NSString *)screenshotBasenameForProfileToken:(NSString *)profileToken
                                           date:(NSDate *)date
                                         suffix:(NSUInteger)suffix;
#endif

@end

NS_ASSUME_NONNULL_END

#endif
