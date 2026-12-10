/* SPDX-License-Identifier: MIT */
#import "LFHostDiagnostics.h"

#if !defined(LF_HOST_DIAGNOSTICS)
#error "LFHostDiagnostics.m requires LF_HOST_DIAGNOSTICS"
#endif

#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <CommonCrypto/CommonDigest.h>

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

NSString *const LFHostDiagnosticsErrorDomain =
    @"org.libfuturo.installed-host.diagnostics";

NSString *const LFHostDiagnosticsFailureStageContentRead = @"content-read";
NSString *const LFHostDiagnosticsFailureStageProfileRejection =
    @"profile-rejection";
NSString *const LFHostDiagnosticsFailureStageSessionCreate = @"session-create";

static const uint64_t kLFDiagMaxDurationNS = UINT64_C(15000000000);
static const NSUInteger kLFDiagMaxEvents = 2048U;
static const NSUInteger kLFDiagMaxFrames = 6U;
static const NSUInteger kLFDiagMaxCheckpoint = 3U;
static const NSUInteger kLFDiagMaxDimension = 1024U;
static const NSUInteger kLFDiagMaxImageBytes = 2U * 1024U * 1024U;
static const NSUInteger kLFDiagMaxEventsDocBytes = 512U * 1024U;
static const NSUInteger kLFDiagMaxBundleBytes = 16U * 1024U * 1024U;
static const NSUInteger kLFDiagMaxContentBytes = 64U * 1024U * 1024U;
static const NSUInteger kLFDiagFailureMaxEvents = 32U;
static const NSUInteger kLFDiagFailureMaxMessageBytes = 512U;

static const char *const kLFDiagFrameSelectionRule =
    "first pair immediately, then the first pair at or after ~5 s and ~10 s "
    "elapsed, capped at three pairs";

/* Wrap one logical summary line at a column boundary, breaking at the last
   space at or before the column and hard-breaking a word longer than it. The
   verifier reproduces this exact algorithm. */
static NSArray<NSString *> *lf_diag_wrap_line(NSString *line,
                                              NSUInteger width) {
  if (line.length <= width) {
    return @[ line ];
  }
  NSMutableArray<NSString *> *wrapped = [NSMutableArray array];
  NSString *rest = line;
  while (rest.length > width) {
    const NSRange space = [rest rangeOfString:@" "
                                      options:NSBackwardsSearch
                                        range:NSMakeRange(0U, width + 1U)];
    if (space.location == NSNotFound || space.location == 0U) {
      [wrapped addObject:[rest substringToIndex:width]];
      rest = [rest substringFromIndex:width];
    } else {
      [wrapped addObject:[rest substringToIndex:space.location]];
      rest = [rest substringFromIndex:space.location + 1U];
    }
  }
  if (rest.length > 0U) {
    [wrapped addObject:rest];
  }
  return wrapped;
}

#if defined(LF_MACOS_HOST_TESTING)
static NSURL *gLFDiagRootOverride = nil;
#endif

static uint64_t gLFDiagTempCounter = 0U;

static NSError *lf_diag_error(LFHostDiagnosticsErrorCode code,
                              NSString *description) {
  return [NSError errorWithDomain:LFHostDiagnosticsErrorDomain
                             code:code
                         userInfo:@{NSLocalizedDescriptionKey : description}];
}

static uint64_t lf_diag_monotonic_nanoseconds(void) {
  struct timespec now = {0, 0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0 || now.tv_sec < 0 ||
      now.tv_nsec < 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000000000) + (uint64_t)now.tv_nsec;
}

static NSString *lf_diag_iso8601(NSDate *date) {
  if (date == nil) {
    return @"unknown";
  }
  NSISO8601DateFormatter *formatter = [[NSISO8601DateFormatter alloc] init];
  formatter.timeZone = [NSTimeZone localTimeZone];
  formatter.formatOptions = NSISO8601DateFormatWithInternetDateTime |
                            NSISO8601DateFormatWithColonSeparatorInTimeZone;
  return [formatter stringFromDate:date];
}

static BOOL lf_diag_is_sha256(NSString *value) {
  if (![value isKindOfClass:[NSString class]] || value.length != 64U) {
    return NO;
  }
  for (NSUInteger index = 0U; index < 64U; ++index) {
    const unichar character = [value characterAtIndex:index];
    const BOOL digit = character >= '0' && character <= '9';
    const BOOL lower = character >= 'a' && character <= 'f';
    if (!digit && !lower) {
      return NO;
    }
  }
  return YES;
}

static BOOL lf_diag_bounded_identity(NSString *value, NSUInteger maximumLength) {
  if (![value isKindOfClass:[NSString class]] || value.length == 0U ||
      value.length > maximumLength) {
    return NO;
  }
  return ![value containsString:@"/"] && ![value containsString:@"\\"] &&
         ![value containsString:@"\n"] && ![value containsString:@"\r"];
}

static BOOL lf_diag_uint_number(id value, BOOL nullable, BOOL allowZero) {
  if (value == [NSNull null]) {
    return nullable;
  }
  if (![value isKindOfClass:[NSNumber class]] ||
      CFNumberIsFloatType((__bridge CFNumberRef)value)) {
    return NO;
  }
  const unsigned long long number = [value unsignedLongLongValue];
  return allowZero || number != 0ULL;
}

static BOOL lf_diag_private_directory(NSString *path) {
  struct stat info = {0};
  if (path.length == 0U ||
      lstat(path.fileSystemRepresentation, &info) != 0) {
    return NO;
  }
  return S_ISDIR(info.st_mode) && info.st_uid == getuid() &&
         (info.st_mode & (mode_t)077) == 0;
}

static NSSet<NSString *> *lf_diag_allowed_event_types(void) {
  static NSSet<NSString *> *types = nil;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    types = [NSSet setWithArray:@[
      @"input-received", @"input-sampled", @"advance-started",
      @"core-advance-started", @"audio-output", @"audio-submitted",
      @"advance-completed", @"frame-output", @"invalidation-scheduled",
      @"render-started", @"render-completed"
    ]];
  });
  return types;
}

static BOOL lf_diag_valid_stage(NSString *stage) {
  return [stage isKindOfClass:[NSString class]] &&
         ([stage isEqualToString:LFHostDiagnosticsFailureStageContentRead] ||
          [stage isEqualToString:
                     LFHostDiagnosticsFailureStageProfileRejection] ||
          [stage isEqualToString:LFHostDiagnosticsFailureStageSessionCreate]);
}

static NSSet<NSString *> *lf_diag_failure_event_types(void) {
  static NSSet<NSString *> *types = nil;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    types = [NSSet setWithArray:@[
      @"open-requested", @"instance-created", @"load-started", @"load-finished",
      @"load-accepted", @"content-released", @"open-failed"
    ]];
  });
  return types;
}

static BOOL lf_diag_valid_failure_event(NSDictionary<NSString *, id> *event) {
  if (![event isKindOfClass:[NSDictionary class]]) {
    return NO;
  }
  static NSSet<NSString *> *keys = nil;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    keys = [NSSet setWithArray:@[
      @"event_seq", @"event_type", @"monotonic_ns"
    ]];
  });
  if (![[NSSet setWithArray:event.allKeys] isEqualToSet:keys]) {
    return NO;
  }
  id sequence = event[@"event_seq"];
  if (![sequence isKindOfClass:[NSNumber class]] ||
      CFNumberIsFloatType((__bridge CFNumberRef)sequence) ||
      [sequence unsignedLongLongValue] == 0ULL) {
    return NO;
  }
  id type = event[@"event_type"];
  if (![type isKindOfClass:[NSString class]] ||
      ![lf_diag_failure_event_types() containsObject:type]) {
    return NO;
  }
  id monotonic = event[@"monotonic_ns"];
  return [monotonic isKindOfClass:[NSNumber class]] &&
         !CFNumberIsFloatType((__bridge CFNumberRef)monotonic) &&
         [monotonic unsignedLongLongValue] != 0ULL;
}

static BOOL lf_diag_message_is_path_free(NSString *message) {
  if (![message isKindOfClass:[NSString class]] || message.length == 0U) {
    return NO;
  }
  const NSUInteger bytes =
      [message lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
  if (bytes == 0U || bytes > kLFDiagFailureMaxMessageBytes) {
    return NO;
  }
  if ([message containsString:@"/"] || [message containsString:@"\\"] ||
      [message containsString:@"~"] || [message containsString:@"://"]) {
    return NO;
  }
  NSString *lower = [message lowercaseString];
  if ([lower containsString:@"%2f"] || [lower containsString:@"%5c"]) {
    return NO;
  }
  if ([message containsString:@".."]) {
    return NO;
  }
  static NSRegularExpression *filenamePattern = nil;
  static dispatch_once_t filenameOnce;
  dispatch_once(&filenameOnce, ^{
    filenamePattern = [NSRegularExpression
        regularExpressionWithPattern:
            @"(?i)\\b[A-Za-z0-9_\\-]+\\.[A-Za-z0-9]{1,8}\\b"
                             options:0
                               error:nil];
  });
  static NSRegularExpression *extensionPattern = nil;
  static dispatch_once_t extensionOnce;
  dispatch_once(&extensionOnce, ^{
    extensionPattern = [NSRegularExpression
        regularExpressionWithPattern:
            @"(?i)\\.(nes|a78|gb|gbc|rom|bin|zip|sav)\\b"
                             options:0
                               error:nil];
  });
  const NSRange full = NSMakeRange(0U, message.length);
  if ((filenamePattern != nil &&
       [filenamePattern numberOfMatchesInString:message
                                        options:0
                                          range:full] > 0U) ||
      (extensionPattern != nil &&
       [extensionPattern numberOfMatchesInString:message
                                         options:0
                                           range:full] > 0U)) {
    return NO;
  }
  return YES;
}

static BOOL lf_diag_valid_event(NSDictionary<NSString *, id> *event) {
  if (![event isKindOfClass:[NSDictionary class]]) {
    return NO;
  }
  static NSSet<NSString *> *keys = nil;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    keys = [NSSet setWithArray:@[
      @"event_seq", @"event_type", @"monotonic_ns", @"guest_advance_id",
      @"guest_frame_sequence", @"host_callback_id"
    ]];
  });
  if (![[NSSet setWithArray:event.allKeys] isEqualToSet:keys]) {
    return NO;
  }
  id sequence = event[@"event_seq"];
  if (![sequence isKindOfClass:[NSNumber class]] ||
      CFNumberIsFloatType((__bridge CFNumberRef)sequence) ||
      [sequence unsignedLongLongValue] == 0ULL) {
    return NO;
  }
  id type = event[@"event_type"];
  if (![type isKindOfClass:[NSString class]] ||
      ![lf_diag_allowed_event_types() containsObject:type]) {
    return NO;
  }
  id monotonic = event[@"monotonic_ns"];
  if (![monotonic isKindOfClass:[NSNumber class]] ||
      CFNumberIsFloatType((__bridge CFNumberRef)monotonic) ||
      [monotonic unsignedLongLongValue] == 0ULL) {
    return NO;
  }
  return lf_diag_uint_number(event[@"guest_advance_id"], YES, NO) &&
         lf_diag_uint_number(event[@"guest_frame_sequence"], YES, NO) &&
         lf_diag_uint_number(event[@"host_callback_id"], YES, NO);
}

static NSString *lf_diag_sha256(NSData *bytes) {
  unsigned char digest[CC_SHA256_DIGEST_LENGTH] = {0};
  if (bytes == nil ||
      CC_SHA256(bytes.bytes, (CC_LONG)bytes.length, digest) == NULL) {
    return nil;
  }
  NSMutableString *hex = [NSMutableString stringWithCapacity:64U];
  for (NSUInteger index = 0U; index < sizeof(digest); ++index) {
    [hex appendFormat:@"%02x", digest[index]];
  }
  return [hex copy];
}

static NSData *lf_diag_png_data(NSData *rgba, size_t width, size_t height) {
  if (rgba == nil || width == 0U || height == 0U ||
      width > (size_t)kLFDiagMaxDimension ||
      height > (size_t)kLFDiagMaxDimension || width > SIZE_MAX / 4U ||
      height > SIZE_MAX / (width * 4U) ||
      rgba.length != width * height * 4U) {
    return nil;
  }
  CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
  if (colorSpace == NULL) {
    return nil;
  }
  CGDataProviderRef provider =
      CGDataProviderCreateWithCFData((__bridge CFDataRef)rgba);
  const CGBitmapInfo bitmapInfo =
      (CGBitmapInfo)kCGBitmapByteOrder32Big |
      (CGBitmapInfo)kCGImageAlphaPremultipliedLast;
  CGImageRef image = provider != NULL
      ? CGImageCreate(width, height, 8U, 32U, width * 4U, colorSpace,
                      bitmapInfo, provider, NULL, false,
                      kCGRenderingIntentDefault)
      : NULL;
  if (provider != NULL) {
    CGDataProviderRelease(provider);
  }
  CGColorSpaceRelease(colorSpace);
  if (image == NULL) {
    return nil;
  }

  NSMutableData *encoded = [NSMutableData data];
  CGImageDestinationRef destination = CGImageDestinationCreateWithData(
      (__bridge CFMutableDataRef)encoded,
      (__bridge CFStringRef)UTTypePNG.identifier, 1U, NULL);
  if (destination == NULL) {
    CGImageRelease(image);
    return nil;
  }
  CGImageDestinationAddImage(destination, image,
                             (__bridge CFDictionaryRef)@{});
  const BOOL finalized = CGImageDestinationFinalize(destination);
  CFRelease(destination);
  CGImageRelease(image);
  if (!finalized || encoded.length < 45U ||
      encoded.length > (NSUInteger)kLFDiagMaxImageBytes) {
    return nil;
  }

  const uint8_t *bytes = encoded.bytes;
  static const uint8_t signature[] = {0x89, 'P', 'N', 'G',
                                      0x0d, 0x0a, 0x1a, 0x0a};
  if (memcmp(bytes, signature, sizeof(signature)) != 0) {
    return nil;
  }
  NSMutableData *metadataFree =
      [NSMutableData dataWithBytes:signature length:sizeof(signature)];
  size_t offset = sizeof(signature);
  BOOL sawHeader = NO;
  BOOL sawImageData = NO;
  BOOL sawEnd = NO;
  while (offset + 12U <= encoded.length) {
    const uint32_t networkLength = (uint32_t)bytes[offset] << 24U |
        (uint32_t)bytes[offset + 1U] << 16U |
        (uint32_t)bytes[offset + 2U] << 8U |
        (uint32_t)bytes[offset + 3U];
    const size_t chunkLength = (size_t)networkLength;
    if (chunkLength > encoded.length - offset - 12U) {
      return nil;
    }
    const uint8_t *chunkType = bytes + offset + 4U;
    const BOOL header = memcmp(chunkType, "IHDR", 4U) == 0;
    const BOOL imageData = memcmp(chunkType, "IDAT", 4U) == 0;
    const BOOL end = memcmp(chunkType, "IEND", 4U) == 0;
    const BOOL ancillary = (chunkType[0] & 0x20U) != 0U;
    if (header) {
      if (sawHeader || offset != sizeof(signature) || chunkLength != 13U) {
        return nil;
      }
      sawHeader = YES;
    } else if (imageData) {
      if (!sawHeader || sawEnd) {
        return nil;
      }
      sawImageData = YES;
    } else if (end) {
      if (!sawImageData || sawEnd || chunkLength != 0U ||
          offset + 12U != encoded.length) {
        return nil;
      }
      sawEnd = YES;
    } else if (!ancillary) {
      return nil;
    } else {
      offset += chunkLength + 12U;
      continue;
    }
    [metadataFree appendBytes:bytes + offset length:chunkLength + 12U];
    offset += chunkLength + 12U;
  }
  if (!sawHeader || !sawImageData || !sawEnd ||
      metadataFree.length > (NSUInteger)kLFDiagMaxImageBytes) {
    return nil;
  }
  CGImageSourceRef source = CGImageSourceCreateWithData(
      (__bridge CFDataRef)metadataFree, NULL);
  CGImageRef reopened =
      source != NULL ? CGImageSourceCreateImageAtIndex(source, 0U, NULL)
                     : NULL;
  const BOOL reopenedCorrectly =
      reopened != NULL && CGImageGetWidth(reopened) == width &&
      CGImageGetHeight(reopened) == height;
  if (reopened != NULL) {
    CGImageRelease(reopened);
  }
  if (source != NULL) {
    CFRelease(source);
  }
  return reopenedCorrectly ? [metadataFree copy] : nil;
}

static BOOL lf_diag_write_all(int descriptor, NSData *data) {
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

static BOOL lf_diag_write_atomic(NSString *directory, NSString *name,
                                 NSData *data) {
  if (directory.length == 0U || name.length == 0U || data.length == 0U ||
      [name containsString:@"/"] || [name containsString:@"\\"]) {
    return NO;
  }
  char temporary[PATH_MAX] = {0};
  const uint64_t counter =
      __atomic_add_fetch(&gLFDiagTempCounter, 1U, __ATOMIC_RELAXED);
  const int length = snprintf(temporary, sizeof(temporary), "%s/.%s.%ld.%llu",
                              directory.fileSystemRepresentation,
                              name.UTF8String, (long)getpid(),
                              (unsigned long long)counter);
  if (length <= 0 || (size_t)length >= sizeof(temporary)) {
    return NO;
  }
  NSString *temporaryPath =
      [NSString stringWithUTF8String:temporary];
  int descriptor = open(temporary,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW,
                        0600);
  if (descriptor < 0) {
    return NO;
  }
  BOOL written = lf_diag_write_all(descriptor, data);
  if (written && fsync(descriptor) != 0) {
    written = NO;
  }
  if (close(descriptor) != 0) {
    written = NO;
  }
  NSString *finalPath = [directory stringByAppendingPathComponent:name];
  if (written &&
      rename(temporaryPath.fileSystemRepresentation,
             finalPath.fileSystemRepresentation) != 0) {
    written = NO;
  }
  if (!written) {
    (void)unlink(temporary);
  }
  return written;
}

static BOOL lf_diag_write_new_file(NSString *directory, NSString *name,
                                   NSData *data) {
  if (directory.length == 0U || name.length == 0U || data == nil ||
      [name containsString:@"/"] || [name containsString:@"\\"]) {
    return NO;
  }
  NSString *path = [directory stringByAppendingPathComponent:name];
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW,
                        0600);
  if (descriptor < 0) {
    return NO;
  }
  BOOL written = lf_diag_write_all(descriptor, data);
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

@interface LFHostDiagnostics () {
  NSURL *_bundleURL;
  NSString *_bundlePath;
  NSString *_appVersion;
  NSString *_buildRev;
  NSString *_profileIdentity;
  NSString *_contentKind;
  NSString *_contentDigest;
  NSUInteger _contentByteLength;
  NSString *_bundleKind;
  NSString *_failureStage;
  NSString *_failureStageDescription;
  NSInteger _failureSessionErrorCode;
  NSInteger _failureUnderlyingErrorCode;
  NSInteger _failureCoreStatus;
  NSString *_failureCoreMessage;
  BOOL _failurePrepared;
  BOOL _failureFinalized;
  BOOL _active;
  int _eventsDescriptor;
  NSUInteger _eventCount;
  NSUInteger _frameCount;
  NSUInteger _bundleBytes;
  NSMutableArray<NSDictionary<NSString *, id> *> *_events;
  NSMutableArray<NSDictionary<NSString *, id> *> *_frames;
  NSMutableDictionary<NSNumber *, NSNumber *> *_frameElapsed;
  NSDate *_startedDate;
  uint64_t _startedMonotonicNS;
  uint64_t _durationLimitNS;
  BOOL _hasReachedStopReason;
  LFHostDiagnosticsStopReason _reachedStopReason;
  BOOL _failNextWrite;
}
- (BOOL)prepareFailure:(NSError *_Nullable *_Nullable)error
           description:(NSString *)description;
- (BOOL)prepareBundleDirectoryUnderRoot:(NSURL *)rootURL
                                  error:(NSError *_Nullable *_Nullable)error;
- (NSString *)failureSummaryTextWithEnded:(NSString *)ended
                                 duration:(unsigned long long)duration
                          contentIncluded:(BOOL)contentIncluded
                          messageIncluded:(BOOL)messageIncluded;
- (NSDictionary<NSString *, id> *)failureDocumentWithEvents:
    (NSArray<NSDictionary<NSString *, id> *> *)events;
- (void)removePublishedFailureFilesIfPresent;
- (BOOL)takeInjectedWriteFailure;
- (BOOL)recordStopReason:(LFHostDiagnosticsStopReason)reason
                   error:(NSError *_Nullable *_Nullable)error
             description:(NSString *)description;
- (BOOL)elapsedDurationReachedLimit;
- (NSDictionary<NSString *, id> *)manifestWithStatus:(NSString *)status
                                               ended:(NSString *)ended
                                            duration:(double)duration
                                               limit:(nullable NSString *)limit
                                    includeSelection:(BOOL)includeSelection;
- (nullable NSString *)limitNameForReason:
    (LFHostDiagnosticsStopReason)reason;
- (BOOL)ensureFramesDirectory:(NSError *_Nullable *_Nullable)error;
- (NSString *)summaryTextWithStatus:(NSString *)status
                              ended:(NSString *)ended
                           duration:(double)duration
                              limit:(nullable NSString *)limit;
- (void)removePublishedFilesIfPresent;
- (BOOL)finalizeFailure:(NSError *_Nullable *_Nullable)error;
@end

@implementation LFHostDiagnostics

#if defined(LF_MACOS_HOST_TESTING)
+ (void)setDiagnosticsRootURLForTesting:(NSURL *)rootURL {
  @synchronized(self) {
    gLFDiagRootOverride = [rootURL copy];
  }
}
#endif

- (nullable instancetype)initWithRootURL:(NSURL *)rootURL
                              appVersion:(NSString *)appVersion
                                buildRev:(NSString *)buildRev
                         profileIdentity:(NSString *)profileIdentity
                             contentKind:(NSString *)contentKind
                           contentDigest:(NSString *)contentDigest
                     contentByteLength:(NSUInteger)contentByteLength
                                  error:(NSError *_Nullable *_Nullable)error {
  if (!lf_diag_bounded_identity(appVersion, 128U) ||
      !lf_diag_bounded_identity(buildRev, 128U) ||
      !lf_diag_bounded_identity(profileIdentity, 256U) ||
      !lf_diag_bounded_identity(contentKind, 64U) ||
      !lf_diag_is_sha256(contentDigest) ||
      contentByteLength == 0U ||
      contentByteLength > kLFDiagMaxContentBytes) {
    if (error != NULL) {
      *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                             @"The diagnostics identity is invalid.");
    }
    return nil;
  }
  self = [super init];
  if (self == nil) {
    return nil;
  }
  if (![self prepareBundleDirectoryUnderRoot:rootURL error:error]) {
    return nil;
  }
  _bundleKind = @"capture";
  _appVersion = [appVersion copy];
  _buildRev = [buildRev copy];
  _profileIdentity = [profileIdentity copy];
  _contentKind = [contentKind copy];
  _contentDigest = [contentDigest copy];
  _contentByteLength = contentByteLength;
  _events = [NSMutableArray array];
  _frames = [NSMutableArray array];
  _frameElapsed = [NSMutableDictionary dictionary];
  _startedDate = [NSDate date];
  _startedMonotonicNS = lf_diag_monotonic_nanoseconds();
  if (_startedMonotonicNS == 0U) {
    _startedMonotonicNS = 1U;
  }
  _durationLimitNS = kLFDiagMaxDurationNS;
  _eventsDescriptor = -1;
  _active = YES;

  NSString *sidecarPath =
      [_bundlePath stringByAppendingPathComponent:@"events.jsonl"];
  _eventsDescriptor = open(sidecarPath.fileSystemRepresentation,
                           O_WRONLY | O_CREAT | O_APPEND | O_EXCL | O_CLOEXEC |
                               O_NOFOLLOW,
                           0600);
  if (_eventsDescriptor < 0) {
    (void)[self prepareFailure:error description:@"The diagnostics sidecar could not be created."];
    return nil;
  }

  NSDictionary *manifest = [self manifestWithStatus:@"recording"
                                               ended:@"unknown"
                                            duration:0.0
                                              limit:nil
                                   includeSelection:NO];
  NSData *manifestData = [NSJSONSerialization
      dataWithJSONObject:manifest options:NSJSONWritingSortedKeys error:nil];
  NSData *markerData = [@"incomplete\n" dataUsingEncoding:NSUTF8StringEncoding];
  if (manifestData == nil ||
      !lf_diag_write_atomic(_bundlePath, @"manifest.json", manifestData) ||
      !lf_diag_write_new_file(_bundlePath, @"INCOMPLETE", markerData)) {
    (void)[self prepareFailure:error description:@"The diagnostics manifest could not be created."];
    return nil;
  }
  return self;
}

- (BOOL)prepareBundleDirectoryUnderRoot:(NSURL *)rootURL
                                  error:(NSError *_Nullable *_Nullable)error {
  NSURL *effectiveRoot = rootURL;
#if defined(LF_MACOS_HOST_TESTING)
  @synchronized([LFHostDiagnostics class]) {
    if (gLFDiagRootOverride != nil) {
      effectiveRoot = gLFDiagRootOverride;
    }
  }
#endif
  if (!lf_diag_private_directory(effectiveRoot.path)) {
    if (error != NULL) {
      *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                             @"The diagnostics root is not private.");
    }
    return NO;
  }

  NSDateFormatter *nameFormatter = [[NSDateFormatter alloc] init];
  nameFormatter.locale =
      [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
  nameFormatter.timeZone = [NSTimeZone localTimeZone];
  nameFormatter.dateFormat = @"yyyy-MM-dd'T'HH-mm-ss";
  NSString *baseName = [nameFormatter stringFromDate:[NSDate date]];

  NSString *bundlePath = nil;
  for (NSUInteger attempt = 1U; attempt <= 100U; ++attempt) {
    NSString *candidate = attempt == 1U
        ? baseName
        : [NSString stringWithFormat:@"%@-%lu", baseName,
                                     (unsigned long)attempt];
    NSString *candidatePath =
        [effectiveRoot.path stringByAppendingPathComponent:candidate];
    if (mkdir(candidatePath.fileSystemRepresentation, 0700) == 0) {
      (void)chmod(candidatePath.fileSystemRepresentation, 0700);
      bundlePath = candidatePath;
      break;
    }
    if (errno != EEXIST) {
      break;
    }
  }
  if (bundlePath == nil || !lf_diag_private_directory(bundlePath)) {
    if (error != NULL) {
      *error = lf_diag_error(LFHostDiagnosticsErrorWriteFailure,
                             @"The diagnostics bundle could not be created.");
    }
    return NO;
  }
  _bundlePath = [bundlePath copy];
  _bundleURL = [NSURL fileURLWithPath:bundlePath isDirectory:YES];
  return YES;
}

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
                                          error:(NSError *_Nullable *_Nullable)error {
  const BOOL digestPresent = contentDigest != nil;
  const BOOL identityValid =
      lf_diag_bounded_identity(appVersion, 128U) &&
      lf_diag_bounded_identity(buildRev, 128U) &&
      lf_diag_bounded_identity(attemptedProfile, 256U) &&
      lf_diag_valid_stage(stage) &&
      lf_diag_bounded_identity(contentKind, 64U) &&
      lf_diag_bounded_identity(stageDescription, 256U);
  const BOOL codesValid =
      sessionErrorCode > 0 && underlyingErrorCode >= 0 && coreStatus >= 0;
  const BOOL contentValid =
      digestPresent
          ? (lf_diag_is_sha256(contentDigest) && contentByteLength > 0U &&
             contentByteLength <= kLFDiagMaxContentBytes)
          : contentByteLength == 0U;
  const BOOL messageValid =
      coreMessage == nil ||
      [coreMessage lengthOfBytesUsingEncoding:NSUTF8StringEncoding] <=
          kLFDiagFailureMaxMessageBytes;
  if (!identityValid || !codesValid || !contentValid || !messageValid) {
    if (error != NULL) {
      *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                             @"The failure diagnostics request is invalid.");
    }
    return nil;
  }

  self = [super init];
  if (self == nil) {
    return nil;
  }
  if (![self prepareBundleDirectoryUnderRoot:rootURL error:error]) {
    return nil;
  }
  _bundleKind = @"failure";
  _appVersion = [appVersion copy];
  _buildRev = [buildRev copy];
  _profileIdentity = [attemptedProfile copy];
  _contentKind = [contentKind copy];
  _contentDigest = [contentDigest copy];
  _contentByteLength = contentByteLength;
  _failureStage = [stage copy];
  _failureStageDescription = [stageDescription copy];
  _failureSessionErrorCode = sessionErrorCode;
  _failureUnderlyingErrorCode = underlyingErrorCode;
  _failureCoreStatus = coreStatus;
  _failureCoreMessage = [coreMessage copy];
  _events = [NSMutableArray array];
  _frames = [NSMutableArray array];
  _frameElapsed = [NSMutableDictionary dictionary];
  _startedDate = [NSDate date];
  _startedMonotonicNS = lf_diag_monotonic_nanoseconds();
  if (_startedMonotonicNS == 0U) {
    _startedMonotonicNS = 1U;
  }
  _durationLimitNS = kLFDiagMaxDurationNS;
  _eventsDescriptor = -1;
  _failurePrepared = YES;
  _active = NO;
  return self;
}

- (BOOL)prepareFailure:(NSError *_Nullable *_Nullable)error
           description:(NSString *)description {
  _active = NO;
  if (_eventsDescriptor >= 0) {
    (void)close(_eventsDescriptor);
    _eventsDescriptor = -1;
  }
  if (_bundlePath != nil) {
    (void)unlink([[_bundlePath stringByAppendingPathComponent:@"events.jsonl"]
        fileSystemRepresentation]);
    (void)unlink([[_bundlePath stringByAppendingPathComponent:@"manifest.json"]
        fileSystemRepresentation]);
    (void)unlink([[_bundlePath stringByAppendingPathComponent:@"INCOMPLETE"]
        fileSystemRepresentation]);
    (void)rmdir(_bundlePath.fileSystemRepresentation);
  }
  if (error != NULL) {
    *error = lf_diag_error(LFHostDiagnosticsErrorWriteFailure, description);
  }
  return NO;
}

- (void)dealloc {
  if (_eventsDescriptor >= 0) {
    (void)close(_eventsDescriptor);
    _eventsDescriptor = -1;
  }
}

- (NSURL *)bundleURL {
  return _bundleURL;
}

- (BOOL)isActive {
  return _active;
}

- (BOOL)hasReachedStopReason {
  return _hasReachedStopReason;
}

- (LFHostDiagnosticsStopReason)reachedStopReason {
  return _reachedStopReason;
}

#if defined(LF_MACOS_HOST_TESTING)
- (void)setWriteFailureForTesting:(BOOL)failNextWrite {
  @synchronized(self) {
    _failNextWrite = failNextWrite;
  }
}

- (void)failNextWriteForTesting {
  [self setWriteFailureForTesting:YES];
}

- (void)setDurationLimitNanosecondsForTesting:(uint64_t)limitNS {
  @synchronized(self) {
    _durationLimitNS = limitNS;
  }
}
#endif

- (BOOL)takeInjectedWriteFailure {
  if (!_failNextWrite) {
    return NO;
  }
  _failNextWrite = NO;
  return YES;
}

- (BOOL)recordStopReason:(LFHostDiagnosticsStopReason)reason
                   error:(NSError *_Nullable *_Nullable)error
             description:(NSString *)description {
  _hasReachedStopReason = YES;
  _reachedStopReason = reason;
  if (error != NULL) {
    *error = lf_diag_error(reason == LFHostDiagnosticsStopWriteFailure
                               ? LFHostDiagnosticsErrorWriteFailure
                               : LFHostDiagnosticsErrorStoppedAtLimit,
                           description);
  }
  return NO;
}

- (BOOL)elapsedDurationReachedLimit {
  const uint64_t now = lf_diag_monotonic_nanoseconds();
  if (now == 0U || now < _startedMonotonicNS) {
    return NO;
  }
  return now - _startedMonotonicNS >= _durationLimitNS;
}

- (NSDictionary<NSString *, id> *)manifestWithStatus:(NSString *)status
                                               ended:(NSString *)ended
                                            duration:(double)duration
                                               limit:(nullable NSString *)limit
                                    includeSelection:(BOOL)includeSelection {
  NSMutableDictionary<NSString *, id> *manifest =
      [NSMutableDictionary dictionary];
  manifest[@"schema_version"] = @1;
  manifest[@"kind"] = _bundleKind != nil ? _bundleKind : @"capture";
  manifest[@"status"] = status;
  manifest[@"started"] = lf_diag_iso8601(_startedDate);
  manifest[@"ended"] = ended;
  manifest[@"duration"] = @(duration);
  manifest[@"app"] = @{
    @"version" : _appVersion,
    @"build_revision" : _buildRev,
  };
  manifest[@"profile"] = _profileIdentity;
  if (![_bundleKind isEqualToString:@"failure"] || _contentDigest != nil) {
    manifest[@"content"] = @{
      @"kind" : _contentKind,
      @"sha256" : _contentDigest,
      @"byte_length" : @(_contentByteLength),
    };
  }
  manifest[@"events"] = @(_eventCount);
  manifest[@"frames"] = @(_frameCount);
  if (limit != nil) {
    manifest[@"limit"] = limit;
  }
  if (includeSelection && _frameCount > 0U) {
    NSArray<NSNumber *> *checkpoints =
        [_frameElapsed.allKeys sortedArrayUsingSelector:@selector(compare:)];
    NSMutableArray<NSNumber *> *elapsed = [NSMutableArray array];
    for (NSNumber *checkpoint in checkpoints) {
      [elapsed addObject:_frameElapsed[checkpoint]];
    }
    manifest[@"frame_selection"] = @{
      @"rule" : [NSString stringWithUTF8String:kLFDiagFrameSelectionRule],
      @"elapsed_seconds" : elapsed,
    };
  }
  return manifest;
}

- (nullable NSString *)limitNameForReason:(LFHostDiagnosticsStopReason)reason {
  switch (reason) {
    case LFHostDiagnosticsStopDuration:
      return @"duration";
    case LFHostDiagnosticsStopEvents:
      return @"events";
    case LFHostDiagnosticsStopFrames:
      return @"frames";
    case LFHostDiagnosticsStopSize:
      return @"size";
    case LFHostDiagnosticsStopUser:
    case LFHostDiagnosticsStopQuit:
    case LFHostDiagnosticsStopWriteFailure:
      return nil;
  }
  return nil;
}

- (BOOL)appendEvent:(NSDictionary<NSString *, id> *)event
              error:(NSError *_Nullable *_Nullable)error {
  @synchronized(self) {
    if (!_active) {
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorNotActive,
                               @"The diagnostics capture is not active.");
      }
      return NO;
    }
    if ([self takeInjectedWriteFailure]) {
      [self recordStopReason:LFHostDiagnosticsStopWriteFailure
                       error:error
                 description:@"The diagnostics sidecar write failed."];
      _active = NO;
      if (_eventsDescriptor >= 0) {
        (void)close(_eventsDescriptor);
        _eventsDescriptor = -1;
      }
      return NO;
    }
    if ([self elapsedDurationReachedLimit]) {
      return [self recordStopReason:LFHostDiagnosticsStopDuration
                              error:error
                        description:@"The diagnostics capture reached its duration limit."];
    }
    if (_eventCount >= kLFDiagMaxEvents) {
      return [self recordStopReason:LFHostDiagnosticsStopEvents
                              error:error
                        description:@"The diagnostics capture reached its event limit."];
    }
    if (!lf_diag_valid_event(event)) {
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                               @"The diagnostics event is invalid.");
      }
      return NO;
    }
    NSError *jsonError = nil;
    NSData *json = [NSJSONSerialization dataWithJSONObject:event
                                                  options:NSJSONWritingSortedKeys
                                                    error:&jsonError];
    if (json == nil || json.length == 0U) {
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                               @"The diagnostics event could not be encoded.");
      }
      return NO;
    }
    NSMutableData *line = [json mutableCopy];
    const uint8_t newline = '\n';
    [line appendBytes:&newline length:1U];
    if ((NSUInteger)line.length > kLFDiagMaxEventsDocBytes ||
        _bundleBytes + line.length > kLFDiagMaxBundleBytes) {
      return [self recordStopReason:LFHostDiagnosticsStopSize
                              error:error
                        description:@"The diagnostics capture reached its size limit."];
    }
    const ssize_t written =
        write(_eventsDescriptor, line.bytes, (size_t)line.length);
    if (written != (ssize_t)line.length) {
      [self recordStopReason:LFHostDiagnosticsStopWriteFailure
                       error:error
                 description:@"The diagnostics sidecar write failed."];
      _active = NO;
      if (_eventsDescriptor >= 0) {
        (void)close(_eventsDescriptor);
        _eventsDescriptor = -1;
      }
      return NO;
    }
    [_events addObject:event];
    ++_eventCount;
    _bundleBytes += line.length;
    return YES;
  }
}

- (BOOL)ensureFramesDirectory:(NSError *_Nullable *_Nullable)error {
  NSString *framesPath =
      [_bundlePath stringByAppendingPathComponent:@"frames"];
  struct stat info = {0};
  if (lstat(framesPath.fileSystemRepresentation, &info) == 0) {
    if (S_ISDIR(info.st_mode) && info.st_uid == getuid() &&
        (info.st_mode & (mode_t)077) == 0) {
      return YES;
    }
    if (error != NULL) {
      *error = lf_diag_error(LFHostDiagnosticsErrorWriteFailure,
                             @"The diagnostics frames directory is not private.");
    }
    return NO;
  }
  if (mkdir(framesPath.fileSystemRepresentation, 0700) != 0) {
    if (error != NULL) {
      *error = lf_diag_error(LFHostDiagnosticsErrorWriteFailure,
                             @"The diagnostics frames directory could not be created.");
    }
    return NO;
  }
  (void)chmod(framesPath.fileSystemRepresentation, 0700);
  return lf_diag_private_directory(framesPath);
}

- (BOOL)writeFrameForBoundary:(NSString *)boundary
                   checkpoint:(NSUInteger)checkpoint
                         rgba:(NSData *)rgba
                        width:(NSUInteger)width
                       height:(NSUInteger)height
                  monotonicNS:(uint64_t)monotonicNS
               guestAdvanceID:(NSUInteger)guestAdvanceID
               hostCallbackID:(nullable NSNumber *)hostCallbackID
                        error:(NSError *_Nullable *_Nullable)error {
  @synchronized(self) {
    if (!_active) {
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorNotActive,
                               @"The diagnostics capture is not active.");
      }
      return NO;
    }
    if ([self takeInjectedWriteFailure]) {
      [self recordStopReason:LFHostDiagnosticsStopWriteFailure
                       error:error
                 description:@"The diagnostics frame write failed."];
      _active = NO;
      if (_eventsDescriptor >= 0) {
        (void)close(_eventsDescriptor);
        _eventsDescriptor = -1;
      }
      return NO;
    }
    if ([self elapsedDurationReachedLimit]) {
      return [self recordStopReason:LFHostDiagnosticsStopDuration
                              error:error
                        description:@"The diagnostics capture reached its duration limit."];
    }
    if (![boundary isKindOfClass:[NSString class]] ||
        !([boundary isEqualToString:@"core"] ||
          [boundary isEqualToString:@"app"]) ||
        checkpoint == 0U || checkpoint > kLFDiagMaxCheckpoint ||
        monotonicNS == 0U || guestAdvanceID == 0U ||
        width == 0U || height == 0U ||
        width > kLFDiagMaxDimension || height > kLFDiagMaxDimension) {
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                               @"The diagnostics frame request is invalid.");
      }
      return NO;
    }
    if (_frameCount >= kLFDiagMaxFrames) {
      return [self recordStopReason:LFHostDiagnosticsStopFrames
                              error:error
                        description:@"The diagnostics capture reached its frame limit."];
    }
    NSString *fileName = [NSString stringWithFormat:@"%@-frame-%02lu.png",
                                                    boundary,
                                                    (unsigned long)checkpoint];
    NSString *relativePath = [@"frames" stringByAppendingPathComponent:fileName];
    for (NSDictionary<NSString *, id> *existing in _frames) {
      if ([existing[@"file"] isEqual:relativePath]) {
        if (error != NULL) {
          *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                                 @"The diagnostics frame already exists.");
        }
        return NO;
      }
    }
    NSData *png = lf_diag_png_data(rgba, (size_t)width, (size_t)height);
    if (png == nil) {
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                               @"The diagnostics frame could not be encoded.");
      }
      return NO;
    }
    if (_bundleBytes + png.length > kLFDiagMaxBundleBytes) {
      return [self recordStopReason:LFHostDiagnosticsStopSize
                              error:error
                        description:@"The diagnostics capture reached its size limit."];
    }
    if (![self ensureFramesDirectory:error]) {
      return NO;
    }
    NSString *absolutePath =
        [_bundlePath stringByAppendingPathComponent:relativePath];
    int descriptor = open(absolutePath.fileSystemRepresentation,
                          O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW,
                          0600);
    if (descriptor < 0) {
      [self recordStopReason:LFHostDiagnosticsStopWriteFailure
                       error:error
                 description:@"The diagnostics frame could not be created."];
      _active = NO;
      if (_eventsDescriptor >= 0) {
        (void)close(_eventsDescriptor);
        _eventsDescriptor = -1;
      }
      return NO;
    }
    BOOL written = lf_diag_write_all(descriptor, png);
    if (written && fsync(descriptor) != 0) {
      written = NO;
    }
    if (close(descriptor) != 0) {
      written = NO;
    }
    if (!written) {
      (void)unlink(absolutePath.fileSystemRepresentation);
      [self recordStopReason:LFHostDiagnosticsStopWriteFailure
                       error:error
                 description:@"The diagnostics frame write failed."];
      _active = NO;
      if (_eventsDescriptor >= 0) {
        (void)close(_eventsDescriptor);
        _eventsDescriptor = -1;
      }
      return NO;
    }
    NSString *digest = lf_diag_sha256(png);
    if (digest == nil) {
      (void)unlink(absolutePath.fileSystemRepresentation);
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorWriteFailure,
                               @"The diagnostics frame digest failed.");
      }
      return NO;
    }
    NSDictionary<NSString *, id> *record = @{
      @"artifact_id" : [NSString stringWithFormat:@"%@-%02lu", boundary,
                                                 (unsigned long)checkpoint],
      @"file" : relativePath,
      @"boundary" : boundary,
      @"monotonic_ns" : @(monotonicNS),
      @"guest_advance_id" : @(guestAdvanceID),
      @"guest_frame_sequence" : @(guestAdvanceID),
      @"host_callback_id" : hostCallbackID != nil ? hostCallbackID
                                                  : (id)[NSNull null],
      @"width" : @(width),
      @"height" : @(height),
      @"pixel_format" : @"rgba8",
      @"byte_length" : @(png.length),
      @"sha256" : digest,
    };
    [_frames addObject:record];
    ++_frameCount;
    _bundleBytes += png.length;
    if (monotonicNS >= _startedMonotonicNS) {
      const double elapsed = (double)(monotonicNS - _startedMonotonicNS) /
                             (double)UINT64_C(1000000000);
      _frameElapsed[@(checkpoint)] = @(elapsed);
    } else {
      _frameElapsed[@(checkpoint)] = @(0.0);
    }
    return YES;
  }
}

- (NSString *)summaryTextWithStatus:(NSString *)status
                              ended:(NSString *)ended
                           duration:(double)duration
                              limit:(nullable NSString *)limit {
  const BOOL stoppedAtLimit = [status isEqualToString:@"stopped-at-limit"];
  NSMutableArray<NSString *> *lines = [NSMutableArray array];
  [lines addObject:@"LibFuturo Diagnostics"];
  [lines addObject:stoppedAtLimit ? @"Status: Stopped at limit"
                                  : @"Status: Complete"];
  if (stoppedAtLimit && limit != nil) {
    [lines addObject:[NSString stringWithFormat:@"Limit: %@ reached", limit]];
  }
  [lines addObject:[NSString stringWithFormat:@"Started: %@",
                                              lf_diag_iso8601(_startedDate)]];
  [lines addObject:[NSString stringWithFormat:@"Ended: %@", ended]];
  [lines addObject:[NSString stringWithFormat:@"Duration: %llus",
                                              (unsigned long long)duration]];
  [lines addObject:[NSString stringWithFormat:@"App: LibFuturo %@ (%@)",
                                              _appVersion, _buildRev]];
  [lines addObject:[NSString stringWithFormat:@"Profile: %@",
                                              _profileIdentity]];
  [lines addObject:[NSString stringWithFormat:
                        @"Content: user-selected file · SHA-256 %@",
                        _contentDigest]];
  [lines addObject:[NSString stringWithFormat:@"Events: %lu",
                                              (unsigned long)_eventCount]];
  [lines addObject:[NSString stringWithFormat:
                        @"Frames: %lu (core-output, app-rendered)",
                        (unsigned long)_frameCount]];
  if (_eventCount == 0U) {
    [lines addObject:
        @"No diagnostics events were recorded before the session ended."];
  }
  if (_frameCount == 0U) {
    [lines addObject:@"No frames were captured in this session."];
  }
  [lines addObject:
      @"This bundle contains no ROM or save bytes, content filenames or "
      @"paths, credentials, or unrelated machine identifiers. It stays on "
      @"this Mac until you choose to share it."];
  [lines addObject:@"To share, attach this folder to your report."];
  NSMutableArray<NSString *> *physical = [NSMutableArray array];
  for (NSString *line in lines) {
    [physical addObjectsFromArray:lf_diag_wrap_line(line, 80U)];
  }
  return [[physical componentsJoinedByString:@"\n"]
      stringByAppendingString:@"\n"];
}

- (void)removePublishedFilesIfPresent {
  (void)unlink([[_bundlePath stringByAppendingPathComponent:@"events.json"]
      fileSystemRepresentation]);
  (void)unlink([[_bundlePath stringByAppendingPathComponent:@"summary.txt"]
      fileSystemRepresentation]);
}

- (void)removePublishedFailureFilesIfPresent {
  (void)unlink([[_bundlePath stringByAppendingPathComponent:@"failure.json"]
      fileSystemRepresentation]);
  (void)unlink([[_bundlePath stringByAppendingPathComponent:@"summary.txt"]
      fileSystemRepresentation]);
  (void)unlink([[_bundlePath stringByAppendingPathComponent:@"manifest.json"]
      fileSystemRepresentation]);
}

- (NSDictionary<NSString *, id> *)failureDocumentWithEvents:
    (NSArray<NSDictionary<NSString *, id> *> *)events {
  NSMutableDictionary<NSString *, id> *error =
      [NSMutableDictionary dictionary];
  error[@"code"] = @(_failureSessionErrorCode);
  if (_failureUnderlyingErrorCode > 0) {
    error[@"underlying_code"] = @(_failureUnderlyingErrorCode);
  }
  if (_failureCoreStatus > 0) {
    error[@"core_status"] = @(_failureCoreStatus);
  }
  NSMutableDictionary<NSString *, id> *document =
      [NSMutableDictionary dictionary];
  document[@"schema_version"] = @1;
  document[@"kind"] = @"failure";
  document[@"stage"] = _failureStage;
  document[@"stage_description"] = _failureStageDescription;
  document[@"error"] = error;
  document[@"profile"] = _profileIdentity;
  document[@"app"] = @{
    @"version" : _appVersion,
    @"build_revision" : _buildRev,
  };
  if (_contentDigest != nil) {
    document[@"content"] = @{
      @"kind" : _contentKind,
      @"sha256" : _contentDigest,
      @"byte_length" : @(_contentByteLength),
    };
  }
  if (_failureCoreMessage != nil &&
      lf_diag_message_is_path_free(_failureCoreMessage)) {
    document[@"core_message"] = _failureCoreMessage;
  }
  document[@"events"] = events;
  return document;
}

- (NSString *)failureSummaryTextWithEnded:(NSString *)ended
                                 duration:(unsigned long long)duration
                          contentIncluded:(BOOL)contentIncluded
                          messageIncluded:(BOOL)messageIncluded {
  NSMutableArray<NSString *> *lines = [NSMutableArray array];
  [lines addObject:@"LibFuturo Diagnostics — Failure"];
  [lines addObject:@"Status: Complete"];
  [lines addObject:[NSString stringWithFormat:@"Started: %@",
                                              lf_diag_iso8601(_startedDate)]];
  [lines addObject:[NSString stringWithFormat:@"Ended: %@", ended]];
  [lines addObject:[NSString stringWithFormat:@"Duration: %llus", duration]];
  [lines addObject:[NSString stringWithFormat:@"App: LibFuturo %@ (%@)",
                                              _appVersion, _buildRev]];
  [lines addObject:[NSString stringWithFormat:@"Profile: %@",
                                              _profileIdentity]];
  if (contentIncluded) {
    [lines addObject:[NSString stringWithFormat:
                          @"Content: user-selected file · SHA-256 %@",
                          _contentDigest]];
  }
  [lines addObject:[NSString stringWithFormat:@"Stage: %@", _failureStage]];
  NSMutableString *errorLine = [NSMutableString
      stringWithFormat:@"Error: session code %ld",
                       (long)_failureSessionErrorCode];
  if (_failureUnderlyingErrorCode > 0) {
    [errorLine appendFormat:@" (underlying %ld)",
                            (long)_failureUnderlyingErrorCode];
  }
  if (_failureCoreStatus > 0) {
    [errorLine appendFormat:@" (core status %ld)", (long)_failureCoreStatus];
  }
  [lines addObject:errorLine];
  const unsigned long count = (unsigned long)_eventCount;
  [lines addObject:[NSString stringWithFormat:
                        @"Events: %lu (last %lu before the failure)", count,
                        count]];
  if (messageIncluded) {
    [lines addObject:[NSString stringWithFormat:@"Message: %@",
                                                _failureCoreMessage]];
  }
  [lines addObject:
      @"This bundle contains no ROM or save bytes, content filenames or "
      @"paths, credentials, or unrelated machine identifiers. It stays on "
      @"this Mac until you choose to share it."];
  [lines addObject:
      @"This is in-app failure evidence; it is not a crash report."];
  NSMutableArray<NSString *> *physical = [NSMutableArray array];
  for (NSString *line in lines) {
    [physical addObjectsFromArray:lf_diag_wrap_line(line, 80U)];
  }
  return [[physical componentsJoinedByString:@"\n"]
      stringByAppendingString:@"\n"];
}

- (BOOL)finalizeFailureWithEvents:
            (nullable NSArray<NSDictionary<NSString *, id> *> *)events
                            error:(NSError *_Nullable *_Nullable)error {
  @synchronized(self) {
    if (!_failurePrepared || _failureFinalized ||
        ![_bundleKind isEqualToString:@"failure"]) {
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorNotActive,
                               @"The failure diagnostics bundle is not active.");
      }
      return NO;
    }
    NSArray<NSDictionary<NSString *, id> *> *ordered =
        events != nil ? events : @[];
    for (id event in ordered) {
      if (!lf_diag_valid_failure_event(event)) {
        if (error != NULL) {
          *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                                 @"The failure diagnostics event is invalid.");
        }
        return NO;
      }
    }
    unsigned long long previousSequence = 0ULL;
    unsigned long long previousMonotonic = 0ULL;
    for (NSDictionary<NSString *, id> *event in ordered) {
      const unsigned long long sequence =
          [event[@"event_seq"] unsignedLongLongValue];
      const unsigned long long monotonic =
          [event[@"monotonic_ns"] unsignedLongLongValue];
      if (sequence <= previousSequence || monotonic < previousMonotonic) {
        if (error != NULL) {
          *error = lf_diag_error(
              LFHostDiagnosticsErrorInvalidRequest,
              @"The failure diagnostics event order is invalid.");
        }
        return NO;
      }
      previousSequence = sequence;
      previousMonotonic = monotonic;
    }

    _frameCount = 0U;
    // The failure record keeps the last N events nearest the fault; the v1.5
    // capture writer keeps its first-N behavior unchanged.
    NSArray<NSDictionary<NSString *, id> *> *retained = ordered;
    if (ordered.count > kLFDiagFailureMaxEvents) {
      retained = [ordered
          subarrayWithRange:NSMakeRange(ordered.count -
                                            kLFDiagFailureMaxEvents,
                                        kLFDiagFailureMaxEvents)];
    }
    _eventCount = retained.count;
    const uint64_t now = lf_diag_monotonic_nanoseconds();
    double elapsedSeconds = 0.0;
    if (now != 0U && now >= _startedMonotonicNS) {
      elapsedSeconds =
          (double)(now - _startedMonotonicNS) / (double)UINT64_C(1000000000);
    }
    if (elapsedSeconds > 15.0) {
      elapsedSeconds = 15.0;
    }
    const unsigned long long durationSeconds =
        (unsigned long long)elapsedSeconds;
    NSString *ended = lf_diag_iso8601([NSDate date]);
    const BOOL contentIncluded = _contentDigest != nil;
    const BOOL messageIncluded =
        _failureCoreMessage != nil &&
        lf_diag_message_is_path_free(_failureCoreMessage);

    NSDictionary<NSString *, id> *failure =
        [self failureDocumentWithEvents:retained];
    NSData *failureData = [NSJSONSerialization
        dataWithJSONObject:failure
                   options:NSJSONWritingSortedKeys
                     error:nil];
    if (failureData == nil || failureData.length > kLFDiagMaxEventsDocBytes ||
        !lf_diag_write_atomic(_bundlePath, @"failure.json", failureData)) {
      [self removePublishedFailureFilesIfPresent];
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorWriteFailure,
                               @"The failure evidence could not be written.");
      }
      return NO;
    }

    NSString *summary = [self failureSummaryTextWithEnded:ended
                                                 duration:durationSeconds
                                          contentIncluded:contentIncluded
                                          messageIncluded:messageIncluded];
    NSData *summaryData = [summary dataUsingEncoding:NSUTF8StringEncoding];
    if (summaryData == nil ||
        !lf_diag_write_atomic(_bundlePath, @"summary.txt", summaryData)) {
      [self removePublishedFailureFilesIfPresent];
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorWriteFailure,
                               @"The failure summary could not be written.");
      }
      return NO;
    }

    NSDictionary<NSString *, id> *manifest = [self manifestWithStatus:@"complete"
                                                                ended:ended
                                                             duration:
                                                                 (double)durationSeconds
                                                                limit:nil
                                                     includeSelection:NO];
    NSData *manifestData = [NSJSONSerialization
        dataWithJSONObject:manifest options:NSJSONWritingSortedKeys error:nil];
    if (manifestData == nil ||
        !lf_diag_write_atomic(_bundlePath, @"manifest.json", manifestData)) {
      [self removePublishedFailureFilesIfPresent];
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorWriteFailure,
                               @"The failure manifest could not be written.");
      }
      return NO;
    }

    int directoryDescriptor =
        open(_bundlePath.fileSystemRepresentation,
             O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW);
    if (directoryDescriptor >= 0) {
      (void)fsync(directoryDescriptor);
      (void)close(directoryDescriptor);
    }
    _failureFinalized = YES;
    _active = NO;
    return YES;
  }
}

- (BOOL)finalizeWithReason:(LFHostDiagnosticsStopReason)reason
                    status:(NSString *)status
                     error:(NSError *_Nullable *_Nullable)error {
  @synchronized(self) {
    if (!_active) {
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorNotActive,
                               @"The diagnostics capture is not active.");
      }
      return NO;
    }
    if (![status isKindOfClass:[NSString class]] ||
        !([status isEqualToString:@"complete"] ||
          [status isEqualToString:@"stopped-at-limit"])) {
      if (error != NULL) {
        *error = lf_diag_error(LFHostDiagnosticsErrorInvalidRequest,
                               @"The diagnostics finalize status is invalid.");
      }
      return NO;
    }
    if ([self takeInjectedWriteFailure]) {
      return [self finalizeFailure:error];
    }
    if (_eventsDescriptor >= 0) {
      (void)close(_eventsDescriptor);
      _eventsDescriptor = -1;
    }
    const uint64_t now = lf_diag_monotonic_nanoseconds();
    double elapsedSeconds = 0.0;
    if (now != 0U && now >= _startedMonotonicNS) {
      elapsedSeconds =
          (double)(now - _startedMonotonicNS) / (double)UINT64_C(1000000000);
    }
    if (elapsedSeconds > 15.0) {
      elapsedSeconds = 15.0;
    }
    const unsigned long long durationSeconds =
        (unsigned long long)elapsedSeconds;
    NSString *ended = lf_diag_iso8601([NSDate date]);
    NSString *limit = [self limitNameForReason:reason];

    NSDictionary<NSString *, id> *eventsDocument = @{
      @"schema_version" : @1,
      @"events" : _events,
      @"frames" : _frames,
      @"capture_status" : status,
    };
    NSData *eventsData = [NSJSONSerialization
        dataWithJSONObject:eventsDocument
                   options:NSJSONWritingSortedKeys
                     error:nil];
    if (eventsData == nil || eventsData.length > kLFDiagMaxEventsDocBytes ||
        !lf_diag_write_atomic(_bundlePath, @"events.json", eventsData)) {
      return [self finalizeFailure:error];
    }

    NSString *summary = [self summaryTextWithStatus:status
                                              ended:ended
                                           duration:(double)durationSeconds
                                              limit:limit];
    NSData *summaryData = [summary dataUsingEncoding:NSUTF8StringEncoding];
    if (summaryData == nil ||
        !lf_diag_write_atomic(_bundlePath, @"summary.txt", summaryData)) {
      return [self finalizeFailure:error];
    }

    NSDictionary *manifest = [self manifestWithStatus:status
                                               ended:ended
                                            duration:(double)durationSeconds
                                               limit:limit
                                   includeSelection:YES];
    NSData *manifestData = [NSJSONSerialization
        dataWithJSONObject:manifest options:NSJSONWritingSortedKeys error:nil];
    if (manifestData == nil ||
        !lf_diag_write_atomic(_bundlePath, @"manifest.json", manifestData)) {
      return [self finalizeFailure:error];
    }

    (void)unlink([[_bundlePath stringByAppendingPathComponent:@"events.jsonl"]
        fileSystemRepresentation]);
    (void)unlink([[_bundlePath stringByAppendingPathComponent:@"INCOMPLETE"]
        fileSystemRepresentation]);
    int directoryDescriptor =
        open(_bundlePath.fileSystemRepresentation,
             O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW);
    if (directoryDescriptor >= 0) {
      (void)fsync(directoryDescriptor);
      (void)close(directoryDescriptor);
    }
    _active = NO;
    return YES;
  }
}

- (BOOL)finalizeFailure:(NSError *_Nullable *_Nullable)error {
  if (_eventsDescriptor >= 0) {
    (void)close(_eventsDescriptor);
    _eventsDescriptor = -1;
  }
  [self removePublishedFilesIfPresent];
  _active = NO;
  _hasReachedStopReason = YES;
  _reachedStopReason = LFHostDiagnosticsStopWriteFailure;
  if (error != NULL) {
    *error = lf_diag_error(LFHostDiagnosticsErrorWriteFailure,
                           @"The diagnostics bundle could not be finalized.");
  }
  return NO;
}

- (void)abandon {
  @synchronized(self) {
    if (_eventsDescriptor >= 0) {
      (void)close(_eventsDescriptor);
      _eventsDescriptor = -1;
    }
    _active = NO;
  }
}

@end
