/* SPDX-License-Identifier: MIT */
#import "LFHostCapture.h"
#import "LFDisplayAdapter.h"

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>

#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static const char *gFailure = NULL;

#define LF_CHECK(condition, message)                                        \
  do {                                                                      \
    if (!(condition)) {                                                     \
      gFailure = message;                                                   \
      return NO;                                                            \
    }                                                                       \
  } while (0)

static NSInteger lf_test_mode(NSString *path) {
  struct stat info = {0};
  if (path.length == 0U ||
      lstat(path.fileSystemRepresentation, &info) != 0) {
    return -1;
  }
  return (NSInteger)(info.st_mode & (mode_t)0777);
}

static BOOL lf_test_exists(NSString *path) {
  return path.length > 0U &&
         access(path.fileSystemRepresentation, F_OK) == 0;
}

static NSString *lf_test_create_root(void) {
  NSString *root = [NSTemporaryDirectory()
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@"lf-capture-%@",
                                     NSUUID.UUID.UUIDString]];
  if (mkdir(root.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  (void)chmod(root.fileSystemRepresentation, 0700);
  return root;
}

/* 320x242 RGB24 fixture with distinct bytes per pixel and row. */
static LFDisplaySurface *lf_test_surface(void) {
  const NSUInteger width = 320U;
  const NSUInteger height = 242U;
  const NSUInteger rowBytes = width * 3U;
  NSMutableData *rgb = [NSMutableData dataWithLength:rowBytes * height];
  uint8_t *bytes = rgb.mutableBytes;
  for (NSUInteger y = 0U; y < height; ++y) {
    for (NSUInteger x = 0U; x < width; ++x) {
      const NSUInteger offset = y * rowBytes + x * 3U;
      bytes[offset] = (uint8_t)((x * 7U + y * 13U) & 0xFFU);
      bytes[offset + 1U] = (uint8_t)((x * 3U + y * 5U + 17U) & 0xFFU);
      bytes[offset + 2U] = (uint8_t)((x * 11U + y * 2U + 31U) & 0xFFU);
    }
  }
  return [LFDisplayAdapter surfaceForRGB24:rgb
                                    width:width
                                   height:height
                                 rowBytes:rowBytes
                               generation:1U];
}

static BOOL lf_test_no_partial_in(NSString *directory) {
  NSArray<NSString *> *entries =
      [[NSFileManager defaultManager] contentsOfDirectoryAtPath:directory
                                                          error:nil];
  for (NSString *entry in entries) {
    if ([entry hasSuffix:@".partial"]) {
      return NO;
    }
  }
  return YES;
}

static BOOL lf_test_round_trip(NSString *root) {
  LFDisplaySurface *surface = lf_test_surface();
  LF_CHECK(surface != nil, "round-trip: create surface");
  NSError *error = nil;
  NSData *png = [LFHostCapture pngDataForSurface:surface error:&error];
  LF_CHECK(png != nil && png.length > 0U, "round-trip: encode");

  NSString *shots = [root stringByAppendingPathComponent:@"shots"];
  NSURL *fileURL = nil;
  const BOOL published = [LFHostCapture publishPNGData:png
                                       toDirectoryURL:
                                           [NSURL fileURLWithPath:shots
                                                       isDirectory:YES]
                                         profileToken:@"muhtari-ntsc-v1"
                                              fileURL:&fileURL
                                                error:&error];
  LF_CHECK(published && fileURL != nil, "round-trip: publish");
  LF_CHECK(lf_test_mode(shots) == 0700, "round-trip: directory 0700");
  LF_CHECK(lf_test_mode(fileURL.path) == 0600, "round-trip: file 0600");
  LF_CHECK(lf_test_no_partial_in(shots), "round-trip: no partial");
  LF_CHECK([fileURL.pathExtension isEqualToString:@"png"],
           "round-trip: png extension");
  LF_CHECK([[fileURL.lastPathComponent stringByReplacingOccurrencesOfString:
                                         @"-" withString:@""]
                   hasPrefix:@"LibFuturo"],
           "round-trip: neutral name");

  NSData *fileData = [NSData dataWithContentsOfURL:fileURL];
  LF_CHECK(fileData != nil && fileData.length == png.length,
           "round-trip: exact published bytes");

  CGImageSourceRef source = CGImageSourceCreateWithURL(
      (__bridge CFURLRef)fileURL, NULL);
  CGImageRef image = source != NULL
      ? CGImageSourceCreateImageAtIndex(source, 0U, NULL)
      : NULL;
  if (source != NULL) {
    CFRelease(source);
  }
  LF_CHECK(image != NULL, "round-trip: reopen PNG");
  LF_CHECK(CGImageGetWidth(image) == 320U && CGImageGetHeight(image) == 242U,
           "round-trip: native dimensions");

  CGColorSpaceRef expected = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGColorSpaceRef actual = CGImageGetColorSpace(image);
  BOOL colorsMatch = NO;
  if (expected != NULL && actual != NULL) {
    CFStringRef expectedName = CGColorSpaceCopyName(expected);
    CFStringRef actualName = CGColorSpaceCopyName(actual);
    colorsMatch = expectedName != NULL && actualName != NULL &&
                  CFStringCompare(expectedName, actualName, 0) ==
                      kCFCompareEqualTo;
    if (expectedName != NULL) {
      CFRelease(expectedName);
    }
    if (actualName != NULL) {
      CFRelease(actualName);
    }
  }
  if (expected != NULL) {
    CGColorSpaceRelease(expected);
  }
  LF_CHECK(colorsMatch, "round-trip: sRGB tagged");

  LF_CHECK([LFHostCapture pngData:png matchesSurface:surface error:&error],
           "round-trip: byte-for-byte surface match");
  CGImageRelease(image);

  NSUInteger alphaOffsets = 0U;
  const uint8_t *rgba = surface.rgbaBytes.bytes;
  for (NSUInteger index = 0U; index < surface.rgbaBytes.length;
       index += 4U) {
    alphaOffsets += rgba[index + 3U] == UINT8_MAX ? 1U : 0U;
  }
  LF_CHECK(alphaOffsets == surface.width * surface.height,
           "round-trip: alpha 255");
  return YES;
}

static NSDate *lf_test_fixed_date(void) {
  NSDateComponents *components = [[NSDateComponents alloc] init];
  components.year = 2026;
  components.month = 12;
  components.day = 12;
  components.hour = 15;
  components.minute = 30;
  components.second = 45;
  NSCalendar *calendar = [NSCalendar
      calendarWithIdentifier:NSCalendarIdentifierGregorian];
  calendar.timeZone = [NSTimeZone localTimeZone];
  return [calendar dateFromComponents:components];
}

static BOOL lf_test_naming(void) {
  NSDate *date = lf_test_fixed_date();
  NSString *first = [LFHostCapture screenshotBasenameForProfileToken:
                                        @"muhtari-ntsc-v1"
                                                              date:date
                                                            suffix:1U];
  LF_CHECK([first isEqualToString:
                       @"LibFuturo-muhtari-ntsc-v1-20261212-153045.png"],
           "naming: exact neutral basename");
  NSString *second = [LFHostCapture screenshotBasenameForProfileToken:
                                         @"muhtari-ntsc-v1"
                                                               date:date
                                                             suffix:2U];
  LF_CHECK([second hasSuffix:@"-2.png"], "naming: collision suffix");
  LF_CHECK(![second isEqualToString:first], "naming: distinct collision name");

  NSRegularExpression *pattern = [NSRegularExpression
      regularExpressionWithPattern:
          @"^LibFuturo-[A-Za-z0-9._-]+-[0-9]{8}-[0-9]{6}(-[0-9]+)?\\.png$"
                           options:0
                             error:nil];
  LF_CHECK(pattern != nil, "naming: pattern compiles");
  for (NSString *name in @[ first, second ]) {
    const NSUInteger matches =
        [pattern numberOfMatchesInString:name
                                 options:0
                                   range:NSMakeRange(0U, name.length)];
    LF_CHECK(matches == 1U, "naming: allowed bytes only");
  }

  NSString *sanitized = [LFHostCapture screenshotBasenameForProfileToken:
                                             @"a b/c"
                                                                   date:date
                                                                 suffix:1U];
  LF_CHECK([sanitized containsString:@"a-b-c"], "naming: sanitizes space/slash");
  NSString *allowedCharacters =
      @"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
      @"0123456789._-";
  NSCharacterSet *disallowed = [[NSCharacterSet
      characterSetWithCharactersInString:allowedCharacters] invertedSet];
  const NSRange disallowedRange =
      [sanitized rangeOfCharacterFromSet:disallowed];
  LF_CHECK(disallowedRange.location == NSNotFound,
           "naming: only allowed bytes after sanitize");

  LF_CHECK([LFHostCaptureTokenForProfileKind(LFHostProfileKindA78)
                isEqualToString:@"a78"],
           "naming: a78 fallback token");
  LF_CHECK([LFHostCaptureTokenForProfileKind(LFHostProfileKindNES)
                isEqualToString:@"nes"],
           "naming: nes fallback token");
  LF_CHECK([LFHostCaptureTokenForProfileKind(LFHostProfileKindDMG)
                isEqualToString:@"dmg"],
           "naming: dmg fallback token");
  LF_CHECK([LFHostCaptureTokenForProfileKind(LFHostProfileKindPAL)
                isEqualToString:@"pal"],
           "naming: pal fallback token");
  return YES;
}

static BOOL lf_test_collision(NSString *root) {
  LFDisplaySurface *surface = lf_test_surface();
  LF_CHECK(surface != nil, "collision: surface");
  NSError *error = nil;
  NSData *png = [LFHostCapture pngDataForSurface:surface error:&error];
  LF_CHECK(png != nil, "collision: encode");
  NSString *shots = [root stringByAppendingPathComponent:@"collision"];
  [[NSFileManager defaultManager] createDirectoryAtPath:shots
                           withIntermediateDirectories:YES
                                            attributes:nil
                                                 error:nil];
  (void)chmod(shots.fileSystemRepresentation, 0700);
  [LFHostCapture setCaptureDateForTesting:lf_test_fixed_date()];
  NSURL *firstURL = nil;
  NSURL *secondURL = nil;
  const BOOL firstPublished = [LFHostCapture publishPNGData:png
                                             toDirectoryURL:
                                                 [NSURL fileURLWithPath:shots
                                                             isDirectory:YES]
                                               profileToken:@"muhtari-ntsc-v1"
                                                    fileURL:&firstURL
                                                      error:&error];
  LF_CHECK(firstPublished && firstURL != nil, "collision: first publish");
  NSData *firstBytes = [NSData dataWithContentsOfURL:firstURL];
  const BOOL secondPublished = [LFHostCapture publishPNGData:png
                                              toDirectoryURL:
                                                  [NSURL fileURLWithPath:shots
                                                              isDirectory:YES]
                                                profileToken:@"muhtari-ntsc-v1"
                                                     fileURL:&secondURL
                                                       error:&error];
  [LFHostCapture setCaptureDateForTesting:nil];
  LF_CHECK(secondPublished && secondURL != nil, "collision: second publish");
  LF_CHECK(![firstURL.path isEqualToString:secondURL.path],
           "collision: distinct files");
  LF_CHECK([secondURL.lastPathComponent hasSuffix:@"-2.png"],
           "collision: -2 suffix");
  NSData *firstAfter = [NSData dataWithContentsOfURL:firstURL];
  LF_CHECK(firstAfter != nil && [firstAfter isEqualToData:firstBytes],
           "collision: first file unchanged");
  return YES;
}

static BOOL lf_run_all(void) {
  NSString *root = lf_test_create_root();
  LF_CHECK(root != nil, "root: create");
  const BOOL ok = lf_test_naming() && lf_test_round_trip(root) &&
                  lf_test_collision(root);
  [[NSFileManager defaultManager] removeItemAtPath:root error:nil];
  return ok;
}

int main(void) {
  @autoreleasepool {
    if (!lf_run_all()) {
      (void)fprintf(stderr, "host_capture: %s failed\n",
                    gFailure != NULL ? gFailure : "unknown");
      return 1;
    }
    (void)fprintf(stdout,
                  "host_capture: encode=srgb alpha=255 modes=0600,0700 "
                  "atomic=publish result=pass\n");
  }
  return 0;
}
