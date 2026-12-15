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

static BOOL lf_wait(dispatch_semaphore_t semaphore, NSTimeInterval seconds) {
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:seconds];
  while (dispatch_semaphore_wait(semaphore, DISPATCH_TIME_NOW) != 0) {
    if (deadline.timeIntervalSinceNow <= 0.0) {
      return NO;
    }
    (void)[[NSRunLoop currentRunLoop]
        runMode:NSDefaultRunLoopMode
        beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
  }
  return YES;
}

static BOOL lf_test_save_once(LFHostCapture *capture,
                              LFDisplaySurface *surface,
                              NSString *directory,
                              BOOL *outSuccess,
                              NSURL **outURL,
                              NSError **outError) {
  dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
  __block BOOL success = NO;
  __block NSURL *fileURL = nil;
  __block NSError *error = nil;
  [capture saveScreenshotForSurface:surface
                       profileToken:@"muhtari-ntsc-v1"
                       directoryURL:
                           [NSURL fileURLWithPath:directory isDirectory:YES]
                         completion:^(BOOL completed, NSURL *url,
                                      NSError *saveError) {
    success = completed;
    fileURL = url;
    error = saveError;
    dispatch_semaphore_signal(semaphore);
  }];
  if (!lf_wait(semaphore, 5.0)) {
    return NO;
  }
  if (outSuccess != NULL) {
    *outSuccess = success;
  }
  if (outURL != NULL) {
    *outURL = fileURL;
  }
  if (outError != NULL) {
    *outError = error;
  }
  return YES;
}

static BOOL lf_test_off_main(NSString *root) {
  LFDisplaySurface *surface = lf_test_surface();
  LF_CHECK(surface != nil, "off-main: surface");
  LFHostCapture *capture = [[LFHostCapture alloc] init];
  NSString *shots = [root stringByAppendingPathComponent:@"off-main"];

  __block BOOL sawMainThread = YES;
  [LFHostCapture setWorkThreadObserverForTesting:^(BOOL isMainThread) {
    sawMainThread = isMainThread;
  }];
  BOOL success = NO;
  NSError *error = nil;
  LF_CHECK(lf_test_save_once(capture, surface, shots, &success, NULL, &error),
           "off-main: save completion");
  LF_CHECK(success, "off-main: save succeeded");
  LF_CHECK(sawMainThread == NO, "off-main: save work off main");

  sawMainThread = YES;
  dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
  __block BOOL copied = NO;
  [capture copyScreenshotForSurface:surface
                         completion:^(BOOL completed, NSData *pngData,
                                      NSError *copyError) {
    (void)copyError;
    copied = completed && pngData.length > 0U;
    dispatch_semaphore_signal(semaphore);
  }];
  LF_CHECK(lf_wait(semaphore, 5.0), "off-main: copy completion");
  LF_CHECK(copied, "off-main: copy encoded");
  LF_CHECK(sawMainThread == NO, "off-main: copy work off main");
  [LFHostCapture setWorkThreadObserverForTesting:nil];
  return YES;
}

static BOOL lf_test_injected_failures(NSString *root) {
  LFDisplaySurface *surface = lf_test_surface();
  LF_CHECK(surface != nil, "failure: surface");
  LFHostCapture *capture = [[LFHostCapture alloc] init];

  NSString *encodeDir = [root stringByAppendingPathComponent:@"fail-encode"];
  [LFHostCapture setEncodeFailureForTesting:YES];
  BOOL success = YES;
  NSError *error = nil;
  LF_CHECK(lf_test_save_once(capture, surface, encodeDir, &success, NULL,
                             &error),
           "failure: encode completion");
  LF_CHECK(!success && error.code == LFHostCaptureErrorEncodeFailure,
           "failure: encode code");
  LF_CHECK(!lf_test_exists(encodeDir) || lf_test_no_partial_in(encodeDir),
           "failure: encode no partial");

  NSString *writeDir = [root stringByAppendingPathComponent:@"fail-write"];
  [[NSFileManager defaultManager] createDirectoryAtPath:writeDir
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
  (void)chmod(writeDir.fileSystemRepresentation, 0700);
  [LFHostCapture setWriteFailureForTesting:YES];
  success = YES;
  error = nil;
  LF_CHECK(lf_test_save_once(capture, surface, writeDir, &success, NULL,
                             &error),
           "failure: write completion");
  LF_CHECK(!success && error.code == LFHostCaptureErrorWriteFailure,
           "failure: write code");
  LF_CHECK(lf_test_no_partial_in(writeDir), "failure: write no partial");

  NSString *spaceDir = [root stringByAppendingPathComponent:@"fail-space"];
  [[NSFileManager defaultManager] createDirectoryAtPath:spaceDir
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
  (void)chmod(spaceDir.fileSystemRepresentation, 0700);
  [LFHostCapture setNotEnoughSpaceForTesting:YES];
  success = YES;
  error = nil;
  LF_CHECK(lf_test_save_once(capture, surface, spaceDir, &success, NULL,
                             &error),
           "failure: space completion");
  LF_CHECK(!success && error.code == LFHostCaptureErrorNotEnoughSpace,
           "failure: space code");
  LF_CHECK(lf_test_no_partial_in(spaceDir), "failure: space no partial");
  return YES;
}

static BOOL lf_test_stale_sweep(NSString *root) {
  LFDisplaySurface *surface = lf_test_surface();
  LF_CHECK(surface != nil, "sweep: surface");
  NSString *directory = [root stringByAppendingPathComponent:@"sweep"];
  [[NSFileManager defaultManager] createDirectoryAtPath:directory
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
  (void)chmod(directory.fileSystemRepresentation, 0700);
  NSString *stale = [directory stringByAppendingPathComponent:
                                    @".LibFuturo-test-20260101-000000.mp4.partial"];
  NSString *keep = [directory stringByAppendingPathComponent:@"keep.txt"];
  NSString *foreign = [directory stringByAppendingPathComponent:
                                      @".user-note.partial"];
  NSString *link = [directory stringByAppendingPathComponent:
                                   @".LibFuturo-link-20260101-000000.mp4.partial"];
  const char *keepBytes = "keep";
  LF_CHECK([[NSData dataWithBytes:keepBytes length:4U]
               writeToFile:keep
                atomically:NO],
           "sweep: seed keep.txt");
  LF_CHECK([[NSData data] writeToFile:stale atomically:NO],
           "sweep: seed stale partial");
  (void)chmod(stale.fileSystemRepresentation, 0600);
  LF_CHECK([[NSData data] writeToFile:foreign atomically:NO],
           "sweep: seed unrelated hidden partial");
  (void)chmod(foreign.fileSystemRepresentation, 0600);
  LF_CHECK(symlink("keep.txt", link.fileSystemRepresentation) == 0,
           "sweep: seed symlink");

  LFHostCapture *capture = [[LFHostCapture alloc] init];
  [LFHostCapture setWriteFailureForTesting:YES];
  BOOL success = YES;
  NSError *error = nil;
  LF_CHECK(lf_test_save_once(capture, surface, directory, &success, NULL,
                             &error),
           "sweep: save completion");
  LF_CHECK(!success, "sweep: injected failure");
  LF_CHECK(!lf_test_exists(stale), "sweep: stale partial removed");
  LF_CHECK(lf_test_exists(keep), "sweep: unrelated keep.txt preserved");
  LF_CHECK(lf_test_exists(foreign),
           "sweep: unrelated hidden partial preserved");
  struct stat linkInfo = {0};
  LF_CHECK(lstat(link.fileSystemRepresentation, &linkInfo) == 0 &&
               S_ISLNK(linkInfo.st_mode),
           "sweep: symlink preserved");
  return YES;
}

static BOOL lf_test_destination_invalid(NSString *root) {
  LFDisplaySurface *surface = lf_test_surface();
  LF_CHECK(surface != nil, "destination: surface");
  LFHostCapture *capture = [[LFHostCapture alloc] init];

  NSString *regularFile = [root stringByAppendingPathComponent:@"regular"];
  LF_CHECK([[NSData data] writeToFile:regularFile atomically:NO],
           "destination: seed regular file");
  BOOL success = YES;
  NSError *error = nil;
  LF_CHECK(lf_test_save_once(capture, surface, regularFile, &success, NULL,
                             &error),
           "destination: regular completion");
  LF_CHECK(!success && error.code == LFHostCaptureErrorDestinationInvalid,
           "destination: regular file rejected");

  NSString *readOnly = [root stringByAppendingPathComponent:@"readonly"];
  [[NSFileManager defaultManager] createDirectoryAtPath:readOnly
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];
  (void)chmod(readOnly.fileSystemRepresentation, 0500);
  success = YES;
  error = nil;
  LF_CHECK(lf_test_save_once(capture, surface, readOnly, &success, NULL,
                             &error),
           "destination: readonly completion");
  (void)chmod(readOnly.fileSystemRepresentation, 0700);
  LF_CHECK(!success && error.code == LFHostCaptureErrorDestinationInvalid,
           "destination: 0500 directory rejected");

  /* A folder that group or others can reach is refused, not written into. */
  NSString *shared = [root stringByAppendingPathComponent:@"shared"];
  LF_CHECK(mkdir(shared.fileSystemRepresentation, 0700) == 0,
           "destination: seed shared directory");
  const mode_t sharedModes[] = {0755, 0750, 0707};
  for (size_t index = 0U; index < 3U; ++index) {
    (void)chmod(shared.fileSystemRepresentation, sharedModes[index]);
    success = YES;
    error = nil;
    LF_CHECK(lf_test_save_once(capture, surface, shared, &success, NULL,
                               &error),
             "destination: shared completion");
    LF_CHECK(!success && error.code == LFHostCaptureErrorDestinationInvalid,
             "destination: group or other accessible directory rejected");
    LF_CHECK([[NSFileManager defaultManager]
                 contentsOfDirectoryAtPath:shared
                                     error:nil]
                     .count == 0U,
             "destination: shared directory left empty");
  }
  (void)chmod(shared.fileSystemRepresentation, 0700);
  success = NO;
  NSError *controlError = nil;
  LF_CHECK(lf_test_save_once(capture, surface, shared, &success, NULL,
                             &controlError),
           "destination: private control completion");
  LF_CHECK(success, "destination: same directory at 0700 accepted");

  LF_CHECK(error.localizedDescription.length > 0U &&
               [error.localizedDescription rangeOfString:root].location ==
                   NSNotFound &&
               [error.localizedDescription rangeOfString:@"/"].location ==
                   NSNotFound &&
               [error.localizedDescription rangeOfString:@"~"].location ==
                   NSNotFound,
           "destination: stage-only error text");
  return YES;
}

static const NSUInteger kLFCornerBlock = 16U;

/* Gray 320x242 field with four distinct saturated corner blocks, so a flip on
   either axis moves a color to a different corner. */
static NSData *lf_test_orientation_rgb(BOOL mirrored) {
  const NSUInteger width = 320U;
  const NSUInteger height = 242U;
  NSMutableData *rgb = [NSMutableData dataWithLength:width * height * 3U];
  uint8_t *bytes = rgb.mutableBytes;
  static const uint8_t corners[4][3] = {
      {255U, 0U, 0U}, {0U, 255U, 0U}, {0U, 0U, 255U}, {255U, 255U, 0U}};
  for (NSUInteger y = 0U; y < height; ++y) {
    for (NSUInteger x = 0U; x < width; ++x) {
      const NSUInteger sourceX = mirrored ? width - 1U - x : x;
      const BOOL left = sourceX < kLFCornerBlock;
      const BOOL right = sourceX >= width - kLFCornerBlock;
      const BOOL top = y < kLFCornerBlock;
      const BOOL bottom = y >= height - kLFCornerBlock;
      uint8_t *pixel = bytes + (y * width + x) * 3U;
      if ((left || right) && (top || bottom)) {
        memcpy(pixel, corners[(bottom ? 2U : 0U) + (right ? 1U : 0U)], 3U);
      } else {
        memset(pixel, 128, 3U);
      }
    }
  }
  return rgb;
}

/* The four corner pixels, top-left, top-right, bottom-left, bottom-right. */
static void lf_test_corner_oracle(NSData *rgb, uint8_t oracle[4][3]) {
  const uint8_t *bytes = rgb.bytes;
  const NSUInteger offsets[4] = {0U, 319U, 241U * 320U, 241U * 320U + 319U};
  for (NSUInteger index = 0U; index < 4U; ++index) {
    memcpy(oracle[index], bytes + offsets[index] * 3U, 3U);
  }
}

static BOOL lf_test_is_srgb(CGImageRef image) {
  CGColorSpaceRef space = CGImageGetColorSpace(image);
  CFStringRef name = space != NULL ? CGColorSpaceCopyName(space) : NULL;
  const BOOL matches = name != NULL && CFEqual(name, kCGColorSpaceSRGB);
  if (name != NULL) {
    CFRelease(name);
  }
  return matches;
}

/* Publishes the surface, reopens the file with ImageIO, and returns the drawn
   corner pixels, color space, alpha, and published bytes. */
static BOOL lf_test_publish_and_reopen(NSData *rgb, NSString *directory,
                                       uint8_t corners[4][3],
                                       NSData **outBytes) {
  LFDisplaySurface *surface = [LFDisplayAdapter surfaceForRGB24:rgb
                                                          width:320U
                                                         height:242U
                                                       rowBytes:960U
                                                     generation:1U];
  LF_CHECK(surface != nil, "orientation: surface");
  NSError *error = nil;
  NSData *png = [LFHostCapture pngDataForSurface:surface error:&error];
  LF_CHECK(png != nil, "orientation: encode");
  NSURL *fileURL = nil;
  LF_CHECK([LFHostCapture publishPNGData:png
                          toDirectoryURL:[NSURL fileURLWithPath:directory
                                                    isDirectory:YES]
                            profileToken:@"muhtari-ntsc-v1"
                                 fileURL:&fileURL
                                   error:&error],
           "orientation: publish");
  NSData *published = [NSData dataWithContentsOfURL:fileURL];
  LF_CHECK(published != nil &&
               [LFHostCapture pngData:published
                       matchesSurface:surface
                                error:&error],
           "orientation: exact pixels");

  CGImageSourceRef source =
      CGImageSourceCreateWithURL((__bridge CFURLRef)fileURL, NULL);
  CGImageRef image = source != NULL
      ? CGImageSourceCreateImageAtIndex(source, 0U, NULL)
      : NULL;
  if (source != NULL) {
    CFRelease(source);
  }
  LF_CHECK(image != NULL, "orientation: reopen PNG");
  const BOOL srgb = lf_test_is_srgb(image);
  NSMutableData *drawn = [NSMutableData dataWithLength:320U * 242U * 4U];
  CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGContextRef context = CGBitmapContextCreate(
      drawn.mutableBytes, 320U, 242U, 8U, 320U * 4U, space,
      (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
  if (context != NULL) {
    CGContextSetInterpolationQuality(context, kCGInterpolationNone);
    CGContextDrawImage(context, CGRectMake(0.0, 0.0, 320.0, 242.0), image);
    CGContextRelease(context);
  }
  CGColorSpaceRelease(space);
  CGImageRelease(image);
  LF_CHECK(context != NULL, "orientation: bitmap context");
  LF_CHECK(srgb, "orientation: sRGB color space");

  const uint8_t *rgba = drawn.bytes;
  for (NSUInteger pixel = 0U; pixel < 320U * 242U; ++pixel) {
    LF_CHECK(rgba[pixel * 4U + 3U] == UINT8_MAX, "orientation: alpha 255");
  }
  const NSUInteger offsets[4] = {0U, 319U, 241U * 320U, 241U * 320U + 319U};
  for (NSUInteger index = 0U; index < 4U; ++index) {
    memcpy(corners[index], rgba + offsets[index] * 4U, 3U);
  }
  *outBytes = published;
  return YES;
}

/* No textual chunk and no path marker in published PNG bytes. */
static BOOL lf_test_png_bytes_clean(NSData *png, NSString *scratch) {
  NSString *home = NSHomeDirectory();
  if (home.length == 0U || scratch.length == 0U) {
    return NO;
  }
  for (NSString *marker in
       @[ @"tEXt", @"iTXt", @"zTXt", @"/Users/", home, scratch ]) {
    NSData *needle = [marker dataUsingEncoding:NSUTF8StringEncoding];
    if ([png rangeOfData:needle options:0 range:NSMakeRange(0U, png.length)]
            .location != NSNotFound) {
      return NO;
    }
  }
  return YES;
}

static BOOL lf_test_orientation(NSString *root) {
  NSData *fixture = lf_test_orientation_rgb(NO);
  uint8_t oracle[4][3];
  lf_test_corner_oracle(fixture, oracle);

  uint8_t corners[4][3];
  NSData *published = nil;
  if (!lf_test_publish_and_reopen(
          fixture, [root stringByAppendingPathComponent:@"orientation"],
          corners, &published)) {
    return NO;
  }
  LF_CHECK(memcmp(corners, oracle, sizeof(oracle)) == 0,
           "orientation: corner blocks");

  uint8_t mirroredCorners[4][3];
  NSData *mirroredBytes = nil;
  if (!lf_test_publish_and_reopen(
          lf_test_orientation_rgb(YES),
          [root stringByAppendingPathComponent:@"mirrored"], mirroredCorners,
          &mirroredBytes)) {
    return NO;
  }
  LF_CHECK(memcmp(mirroredCorners, oracle, sizeof(oracle)) != 0,
           "orientation: mirrored image passed the oracle");

  LF_CHECK(lf_test_png_bytes_clean(published, root),
           "png-scan: published PNG holds a chunk or path marker");
  NSMutableData *tagged = [published mutableCopy];
  [tagged appendBytes:"tEXt" length:4U];
  LF_CHECK(!lf_test_png_bytes_clean(tagged, root),
           "png-scan: injected textual chunk was accepted");
  return YES;
}

static BOOL lf_run_all(void) {
  NSString *root = lf_test_create_root();
  LF_CHECK(root != nil, "root: create");
  const BOOL ok = lf_test_naming() && lf_test_round_trip(root) &&
                  lf_test_collision(root) && lf_test_off_main(root) &&
                  lf_test_injected_failures(root) &&
                  lf_test_stale_sweep(root) &&
                  lf_test_destination_invalid(root) &&
                  lf_test_orientation(root);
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
                  "atomic=publish orientation=corners,flip-rejected "
                  "png-text=absent result=pass\n");
  }
  return 0;
}
