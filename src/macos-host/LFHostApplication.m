/* SPDX-License-Identifier: MIT */

#import "LFHost.h"
#import "LFHostBatterySave.h"
#import "LFHostCapture.h"
#import "LFHostCaptureFiles.h"
#import "LFContentReader.h"
#import "LFHostVideoRecorder.h"
#import "LFInputState.h"
#import "LFAudioOutput.h"
#import "LFAudioBufferPool.h"
#if defined(LF_HOST_DIAGNOSTICS)
#import "LFHostDiagnostics.h"
#import "LFHostDiagnosticsStore.h"
#import "LFSupportReportExport.h"
#endif
#include <libfuturo/libfuturo.h>
#if defined(LF_HOST_COLECOLOCO)
#include "colecoloco_adapter.h"
#endif
#if defined(LF_MACOS_HOST_TESTING)
#import "LFAudioOutputTesting.h"
#import "LFHostSessionTesting.h"
#if defined(LF_HOST_DUAL_PROFILE) && !defined(LF_HOST_PROFILE_PAL)
#include "gabbaboy_oracle.h"
#endif
#endif

#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <CommonCrypto/CommonDigest.h>

#include <errno.h>
#include <dirent.h>
#include <fcntl.h>
#include <limits.h>
#include <math.h>
#include <sys/stat.h>
#include <stdint.h>
#include <time.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#if defined(LF_HOST_DIAGNOSTICS)
#if defined(LF_MACOS_HOST_TESTING)
typedef LFHostSessionObserver LFHostAppDiagnosticsObserver;
@interface LFHostSession (LFHostApplicationDiagnostics)
- (void)setDiagnosticsObserver:(nullable LFHostSessionObserver)observer;
@end
#else
typedef LFHostDiagnosticsObserver LFHostAppDiagnosticsObserver;
#endif
#endif

#if defined(LF_MACOS_HOST_TESTING)
static NSString *lf_test_result_path = nil;
static NSString *lf_test_progress_path = nil;
static BOOL lf_test_panel_flow = NO;
static BOOL lf_test_cli_retry = NO;
static BOOL lf_test_scheduler_retry = NO;
static BOOL lf_test_steady_failure = NO;
static BOOL lf_test_production_view = NO;
static BOOL lf_test_profile_player = NO;
static BOOL lf_test_player_full_screen = NO;
static BOOL lf_test_core_wave_admission = NO;
static NSUInteger lf_test_dmg_battery_stage = 0U;
static BOOL lf_test_production_view_passed = NO;
static BOOL lf_test_nes_playback = NO;
static BOOL lf_test_nes_interaction = NO;
#if defined(LF_MACOS_HOST_TESTING)
typedef NS_ENUM(NSUInteger, LFCoreWaveAdmissionStep) {
  LFCoreWaveAdmissionStepIdle = 0,
  LFCoreWaveAdmissionStepInitialCancel,
  LFCoreWaveAdmissionStepInvalidAlert,
  LFCoreWaveAdmissionStepSMSReady,
  LFCoreWaveAdmissionStepReplacementCancel,
  LFCoreWaveAdmissionStepGGReady,
  LFCoreWaveAdmissionStepGenesisLinearReady,
  LFCoreWaveAdmissionStepGenesisSRAMReady,
};

static const NSUInteger LFCoreWaveActionWaitingForSelection = 13U;

static uint64_t lf_core_wave_test_now_ns(void) {
  struct timespec now = {0, 0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0 || now.tv_sec < 0 ||
      now.tv_nsec < 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000000000) +
         (uint64_t)now.tv_nsec;
}
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
static BOOL lf_test_nes_replay = NO;
static NSString *lf_test_nes_replay_result = nil;
#endif
#if defined(LF_HOST_PROFILE_PAL)
static const char *lf_production_view_marker =
    "installed_macos_host: production-view=LFHostView profile=muhtari-pal-v1 "
    "geometry=320:292 input-mask=0xF1F1 sampled=0x0000 rows=0,146,291 "
    "palette=approximate controls=directions,button1 reset=absent help=present "
    "checks=rgb,geometry result=pass\n";
#else
static const char *lf_production_view_marker =
    "installed_macos_host: production-view=LFHostView input=port0-fire "
    "startup-rgb=pass geometry=320:242,fit,letterbox "
    "capture=backing-rgba controls=rgb,geometry result=pass\n";
#endif
static const char *lf_nes_production_view_marker =
    "installed_macos_host: production-view=LFHostView profile=nesturbator-ntsc-v1 "
    "geometry=256:240 rgb24=public-api-oracle pcm=mono-s16-48000 "
    "audio=scheduled neutral=ba3100 controls=help,focus result=pass\n";
#if defined(LF_HOST_EXPERIMENTAL_NES)
static const char *lf_nes_replay_production_view_marker =
    "installed_macos_host: production-view=LFHostView profile=nesturbator-ntsc-v1 "
    "geometry=256:240 rgb24=public-api-oracle pcm=mono-s16-48000 "
    "audio=scheduled replay=pass controls=help,focus result=pass\n";
#endif
#endif
static LFAudioOutput *lf_live_audio_output = nil;

#if defined(LF_HOST_COLECOLOCO)
BOOL LFHostApplicationPreflightColecoVisionOpen(
    NSData *firmwareBytes, NSString *cartPath,
    LFHostColecoVisionReplacementHandler replacementHandler,
    NSData **preparedBundle, NSError **error) {
  if (preparedBundle != NULL) {
    *preparedBundle = nil;
  }
  if (error != NULL) {
    *error = nil;
  }
  if (firmwareBytes == nil ||
      firmwareBytes.length != LF_COLECO_FIRMWARE_BYTES) {
    /* Reject before touching the cartridge path. Firmware is already retained
       in memory, so a selected game never needs to re-open that source file. */
    (void)LFHostBuildColecoVisionBundle(firmwareBytes, nil, error);
    return NO;
  }
  LFContentReader *reader = [[LFContentReader alloc] init];
  NSError *readerError = nil;
  NSData *cartridgeBytes = [reader readAtPath:cartPath
                                 maximumBytes:LF_COLECO_MAX_CART_BYTES
                                        error:&readerError];
  if (cartridgeBytes == nil) {
    if (error != NULL) {
      const BOOL extentFailure =
          readerError.code == LFContentReaderErrorTooLarge ||
          readerError.code == LFContentReaderErrorExtent;
      NSMutableDictionary *userInfo = [NSMutableDictionary dictionaryWithObject:
          readerError.localizedDescription ?: @"The selected ColecoVision cartridge could not be read."
                                                                         forKey:NSLocalizedDescriptionKey];
      if (readerError != nil) {
        userInfo[NSUnderlyingErrorKey] = readerError;
      }
      *error = [NSError errorWithDomain:LFHostSessionErrorDomain
                                    code:extentFailure
                                        ? LFHostSessionErrorColecoCartridgeExtent
                                        : LFHostSessionErrorReader
                                userInfo:userInfo];
    }
    return NO;
  }
  NSError *bundleError = nil;
  NSData *bundle = LFHostBuildColecoVisionBundle(firmwareBytes,
                                                  cartridgeBytes,
                                                  &bundleError);
  if (bundle == nil) {
    if (error != NULL) {
      *error = bundleError;
    }
    return NO;
  }
  if (preparedBundle != NULL) {
    *preparedBundle = bundle;
  }
  /* This is the first point at which production may finalize recording or
     retire the current session. All source bytes are now bounded and owned. */
  if (replacementHandler != nil) {
    replacementHandler(bundle);
  }
  return YES;
}
#endif

#if defined(LF_MACOS_HOST_TESTING) || defined(LF_HOST_DIAGNOSTICS)
typedef enum {
  LFProductionViewMatch = 0,
  LFProductionViewRGBMismatch = 1,
  LFProductionViewGeometryMismatch = 2,
} LFProductionViewResult;

typedef NS_ENUM(NSUInteger, LFHostTestDMGBatteryStage) {
  LFHostTestDMGBatteryStageNone = 0,
  LFHostTestDMGBatteryStageFirstProcess = 1,
  LFHostTestDMGBatteryStageRestartProcess = 2,
};

typedef struct {
  CGRect bounds;
  CGRect videoFrame;
  CGFloat backingScale;
  CGFloat layoutBackingScale;
  NSUInteger sourceWidth;
  NSUInteger sourceHeight;
  size_t pixelWidth;
  size_t pixelHeight;
  size_t bytesPerRow;
  NSData *rgbaBytes;
  BOOL geometryFlipped;
  BOOL nearestFilters;
} LFProductionViewCapture;

#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_CORE_WAVE)
static BOOL lf_write_core_wave_production_capture(
    NSString *directoryPath, NSString *label,
    const LFProductionViewCapture *capture, uint64_t generation) {
  static NSSet<NSString *> *allowedLabels = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    allowedLabels = [NSSet setWithArray:
        @[@"sms", @"gg", @"genesis-linear", @"genesis-sram"]];
  });
  if (directoryPath.length == 0U || !directoryPath.isAbsolutePath ||
      label == nil || ![allowedLabels containsObject:label] ||
      capture == NULL ||
      capture->rgbaBytes == nil || generation == 0U ||
      capture->pixelWidth == 0U || capture->pixelHeight == 0U ||
      capture->pixelWidth > 1024U || capture->pixelHeight > 1024U ||
      capture->pixelWidth > NSUIntegerMax / 4U ||
      capture->pixelHeight > NSUIntegerMax /
          (capture->pixelWidth * 4U) ||
      capture->bytesPerRow != capture->pixelWidth * 4U ||
      capture->rgbaBytes.length !=
          capture->bytesPerRow * capture->pixelHeight) {
    return NO;
  }
  struct stat directoryInfo;
  if (lstat(directoryPath.fileSystemRepresentation, &directoryInfo) != 0 ||
      !S_ISDIR(directoryInfo.st_mode) || directoryInfo.st_uid != getuid() ||
      (directoryInfo.st_mode & 0077) != 0) {
    return NO;
  }

  const NSUInteger width = capture->pixelWidth;
  const NSUInteger height = capture->pixelHeight;
  if (width > NSUIntegerMax / 3U || height > NSUIntegerMax / (width * 3U)) {
    return NO;
  }
  NSMutableData *rgb = [NSMutableData dataWithLength:width * height * 3U];
  if (rgb == nil) {
    return NO;
  }
  const uint8_t *rgbaBytes = capture->rgbaBytes.bytes;
  uint8_t *rgbBytes = rgb.mutableBytes;
  for (NSUInteger pixel = 0U; pixel < width * height; ++pixel) {
    const NSUInteger rgbaOffset = pixel * 4U;
    const NSUInteger rgbOffset = pixel * 3U;
    rgbBytes[rgbOffset] = rgbaBytes[rgbaOffset];
    rgbBytes[rgbOffset + 1U] = rgbaBytes[rgbaOffset + 1U];
    rgbBytes[rgbOffset + 2U] = rgbaBytes[rgbaOffset + 2U];
  }
  LFDisplaySurface *surface = [LFDisplayAdapter
      surfaceForRGB24:rgb
                width:width
               height:height
             rowBytes:width * 3U
           generation:generation];
  NSError *encodingError = nil;
  NSData *png = surface != nil
      ? [LFHostCapture pngDataForSurface:surface error:&encodingError]
      : nil;
  if (png == nil ||
      ![LFHostCapture pngData:png matchesSurface:surface error:&encodingError]) {
    return NO;
  }

  NSString *filePath = [directoryPath
      stringByAppendingPathComponent:[label stringByAppendingString:@".png"]];
  int descriptor = open(filePath.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW,
                        S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return NO;
  }
  const uint8_t *pngBytes = png.bytes;
  size_t offset = 0U;
  BOOL written = YES;
  while (offset < png.length) {
    const ssize_t count = write(descriptor, pngBytes + offset,
                                png.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      written = NO;
      break;
    }
    offset += (size_t)count;
  }
  if (written && fsync(descriptor) != 0) {
    written = NO;
  }
  if (close(descriptor) != 0) {
    written = NO;
  }
  if (!written) {
    (void)unlink(filePath.fileSystemRepresentation);
  }
  return written;
}
#endif

typedef NS_ENUM(NSUInteger, LFHostTestDrainMode) {
  LFHostTestDrainModeNone = 0,
  LFHostTestDrainModeWindowClose = 1,
  LFHostTestDrainModeTerminate = 2,
  LFHostTestDrainModeLoadErrorClose = 3,
  LFHostTestDrainModeReplacementWindowClose = 4,
  LFHostTestDrainModeReplacementTerminate = 5,
};
#endif

typedef NS_ENUM(NSUInteger, LFHostContentFeedbackState) {
  LFHostContentFeedbackUninitialized = 0,
  LFHostContentFeedbackNoContent = 1,
  LFHostContentFeedbackOpening = 2,
  LFHostContentFeedbackReady = 3,
  LFHostContentFeedbackStopped = 4,
};

#if defined(LF_HOST_DIAGNOSTICS)
typedef NS_ENUM(NSUInteger, LFDiagnosticsAlertKind) {
  LFDiagnosticsAlertStartFailure = 0,
  LFDiagnosticsAlertWriteFailure = 1,
  LFDiagnosticsAlertRevealFailure = 2,
};
#endif

#if defined(LF_MACOS_HOST_TESTING)
typedef NS_ENUM(NSUInteger, LFHostTestDiagnosticsMode) {
  LFHostTestDiagnosticsModeNone = 0,
  LFHostTestDiagnosticsModeSuccess = 1,
  LFHostTestDiagnosticsModeLimit = 2,
  LFHostTestDiagnosticsModeWriteFailure = 3,
  LFHostTestDiagnosticsModeInterrupt = 4,
  LFHostTestDiagnosticsModeStartFailure = 5,
  LFHostTestDiagnosticsModeQuitFinalize = 6,
  LFHostTestDiagnosticsModeOpenWhileRecording = 7,
  LFHostTestDiagnosticsModeCloseFinalize = 8,
  LFHostTestDiagnosticsModeRevealFailure = 9,
  LFHostTestDiagnosticsModeFailureContentRead = 10,
  LFHostTestDiagnosticsModeFailureProfileRejection = 11,
  LFHostTestDiagnosticsModeFailureSessionCreate = 12,
  LFHostTestDiagnosticsModeRecovery = 13,
  LFHostTestDiagnosticsModeRecoveryRepeat = 14,
  LFHostTestDiagnosticsModeRecoveryAbsentRoot = 15,
  LFHostTestDiagnosticsModeCopyReport = 16,
  LFHostTestDiagnosticsModeCopyReportFailure = 17,
  LFHostTestDiagnosticsModeReportWriteFailure = 18,
  LFHostTestDiagnosticsModeSaveReportNew = 19,
  LFHostTestDiagnosticsModeSaveReportExisting = 20,
  LFHostTestDiagnosticsModeSaveCancel = 21,
  LFHostTestDiagnosticsModeSaveFailure = 22,
  LFHostTestDiagnosticsModeRetentionPrune = 23,
  LFHostTestDiagnosticsModeRetentionPruneFailure = 24,
  LFHostTestDiagnosticsModeDeleteAll = 25,
  LFHostTestDiagnosticsModeDeleteAllPartial = 26,
  LFHostTestDiagnosticsModeSaveFailureRecord = 27,
};

/* Native screenshot journeys. Every value except None runs inside the
   installed test host and drives the same product actions a player uses. */
typedef NS_ENUM(NSUInteger, LFHostTestScreenshotMode) {
  LFHostTestScreenshotModeNone = 0,
  LFHostTestScreenshotModeDisabled = 1,
  LFHostTestScreenshotModeSave = 2,
  LFHostTestScreenshotModePaused = 3,
  LFHostTestScreenshotModeCopy = 4,
  LFHostTestScreenshotModeUnwritable = 5,
};

/* Native video-recording journeys. Every value except None runs inside the
   installed test host and drives the same product actions a player uses. */
typedef NS_ENUM(NSUInteger, LFHostTestVideoMode) {
  LFHostTestVideoModeNone = 0,
  LFHostTestVideoModeStartStop = 1,
  LFHostTestVideoModePaused = 2,
  LFHostTestVideoModeDurationLimit = 3,
  LFHostTestVideoModeSizeLimit = 4,
  LFHostTestVideoModeReplacement = 5,
  LFHostTestVideoModeQuit = 6,
  LFHostTestVideoModeUnwritable = 7,
  LFHostTestVideoModeExclusivity = 8,
  LFHostTestVideoModeQuitStarting = 9,
  LFHostTestVideoModeReplacementStarting = 10,
  LFHostTestVideoModeA78Cadence = 11,
  LFHostTestVideoModeDiskFull = 12,
  LFHostTestVideoModeWriteFailure = 13,
  LFHostTestVideoModeReplacementFailure = 14,
  LFHostTestVideoModeReplacementSuperseded = 15,
  LFHostTestVideoModeClose = 16,
  LFHostTestVideoModeFinalizeTimeout = 17,
  LFHostTestVideoModeStopReplace = 18,
  LFHostTestVideoModePlaybackEnd = 19,
  LFHostTestVideoModePauseFailure = 20,
};
#endif

/* One transient footer slot shared by screenshots and video feedback. A newer
   status supersedes an older one through the generation guard. */
typedef NS_ENUM(NSUInteger, LFHostTransientStatusKind) {
  LFHostTransientStatusKindNone = 0,
  LFHostTransientStatusKindScreenshot = 1,
  LFHostTransientStatusKindVideo = 2,
};

#if defined(LF_MACOS_HOST_TESTING)
static LFHostTestDrainMode lf_test_drain_mode = LFHostTestDrainModeNone;
#endif

#if defined(LF_MACOS_HOST_TESTING)
static BOOL lf_write_test_result(NSString *path);
static void lf_append_test_progress(NSString *line);
static const char *lf_test_result_marker(void);
static NSString *lf_diagnostics_test_mode_name(LFHostTestDiagnosticsMode mode);
static BOOL lf_write_diagnostics_test_result(NSString *path, NSString *mode);
static BOOL lf_write_diagnostics_test_result_extra(NSString *path,
                                                   NSString *mode,
                                                   NSString *extraLine);
static NSString *lf_screenshot_test_mode_name(LFHostTestScreenshotMode mode);
static BOOL lf_write_screenshot_test_result(NSString *path, NSString *mode);
static NSString *lf_video_test_mode_name(LFHostTestVideoMode mode);
static BOOL lf_write_video_test_result(NSString *path, NSString *mode);
#else
#define lf_append_test_progress(...) ((void)0)
#endif

#if defined(LF_HOST_DIAGNOSTICS) && \
    !(defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES))
static uint64_t lf_nes_replay_monotonic_nanoseconds(void) {
  struct timespec now = {0, 0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0 || now.tv_sec < 0 ||
      now.tv_nsec < 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000000000) +
         (uint64_t)now.tv_nsec;
}
#endif

#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
static BOOL lf_nes_replay_number_is_integer(id value) {
  if (![value isKindOfClass:[NSNumber class]]) {
    return NO;
  }
  CFTypeID typeID = CFGetTypeID((__bridge CFTypeRef)value);
  return typeID == CFNumberGetTypeID() &&
      !CFNumberIsFloatType((__bridge CFNumberRef)value);
}

static NSString *lf_nes_replay_sha256(NSData *bytes) {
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

static uint64_t lf_nes_replay_monotonic_nanoseconds(void) {
  struct timespec now = {0, 0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0 || now.tv_sec < 0 ||
      now.tv_nsec < 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000000000) +
         (uint64_t)now.tv_nsec;
}

static NSDictionary *lf_nes_replay_event_record(
    NSUInteger sequence, NSString *type, uint64_t monotonicNS,
    NSNumber *guestAdvanceID, NSNumber *guestFrameSequence,
    NSNumber *hostCallbackID) {
  return @{
    @"event_seq" : @(sequence),
    @"event_type" : type,
    @"monotonic_ns" : @(monotonicNS),
    @"guest_advance_id" : guestAdvanceID != nil ? guestAdvanceID : [NSNull null],
    @"guest_frame_sequence" :
        guestFrameSequence != nil ? guestFrameSequence : [NSNull null],
    @"host_callback_id" : hostCallbackID != nil ? hostCallbackID : [NSNull null],
  };
}

static NSData *lf_nes_replay_png_data(NSData *rgba, size_t width,
                                     size_t height) {
  if (rgba == nil || width == 0U || height == 0U ||
      width > 1024U || height > 1024U || width > SIZE_MAX / 4U ||
      height > SIZE_MAX / (width * 4U) ||
      rgba.length != width * height * 4U) {
    return nil;
  }
  CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
  if (colorSpace == NULL) {
    return nil;
  }
  CGDataProviderRef provider = CGDataProviderCreateWithCFData(
      (__bridge CFDataRef)rgba);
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
  CGImageDestinationAddImage(destination, image, (__bridge CFDictionaryRef)@{});
  const BOOL finalized = CGImageDestinationFinalize(destination);
  CFRelease(destination);
  CGImageRelease(image);
  if (!finalized || encoded.length < 45U || encoded.length > 2U * 1024U * 1024U) {
    return nil;
  }

  const uint8_t *bytes = encoded.bytes;
  static const uint8_t signature[] = {0x89, 'P', 'N', 'G', 0x0d, 0x0a, 0x1a, 0x0a};
  if (memcmp(bytes, signature, sizeof(signature)) != 0) {
    return nil;
  }
  NSMutableData *metadataFree = [NSMutableData dataWithBytes:signature
                                                       length:sizeof(signature)];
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
      metadataFree.length > 2U * 1024U * 1024U) {
    return nil;
  }
  CGImageSourceRef source = CGImageSourceCreateWithData(
      (__bridge CFDataRef)metadataFree, NULL);
  CGImageRef reopened = source != NULL
      ? CGImageSourceCreateImageAtIndex(source, 0U, NULL) : NULL;
  const BOOL reopenedCorrectly = reopened != NULL &&
      CGImageGetWidth(reopened) == width && CGImageGetHeight(reopened) == height;
  if (reopened != NULL) {
    CGImageRelease(reopened);
  }
  if (source != NULL) {
    CFRelease(source);
  }
  return reopenedCorrectly ? [metadataFree copy] : nil;
}

static NSDictionary *lf_nes_replay_write_frame(
    NSString *directory, NSString *boundary, NSUInteger checkpointIndex,
    NSData *rgba, size_t width, size_t height, uint64_t monotonicNS,
    NSUInteger guestAdvanceID, NSNumber *hostCallbackID) {
  NSData *png = lf_nes_replay_png_data(rgba, width, height);
  if (png == nil || monotonicNS == 0U || checkpointIndex == 0U ||
      checkpointIndex > 3U) {
    return nil;
  }
  NSString *fileName = [NSString stringWithFormat:
      @"%@-frame-%02lu.png", boundary,
      (unsigned long)checkpointIndex];
  NSString *path = [directory stringByAppendingPathComponent:fileName];
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW,
                        0600);
  if (descriptor < 0) {
    return nil;
  }
  const uint8_t *bytes = png.bytes;
  size_t offset = 0U;
  BOOL written = YES;
  while (offset < png.length) {
    const ssize_t count = write(descriptor, bytes + offset, png.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      written = NO;
      break;
    }
    offset += (size_t)count;
  }
  if (written && fsync(descriptor) != 0) {
    written = NO;
  }
  if (close(descriptor) != 0) {
    written = NO;
  }
  if (!written) {
    (void)unlink(path.fileSystemRepresentation);
    return nil;
  }
  return @{
    @"artifact_id" : [NSString stringWithFormat:
        @"%@-%02lu", boundary, (unsigned long)checkpointIndex],
    @"file" : fileName,
    @"boundary" : boundary,
    @"monotonic_ns" : @(monotonicNS),
    @"guest_advance_id" : @(guestAdvanceID),
    @"guest_frame_sequence" : @(guestAdvanceID),
    @"host_callback_id" : hostCallbackID != nil ? hostCallbackID : [NSNull null],
    @"width" : @(width),
    @"height" : @(height),
    @"pixel_format" : @"rgba8",
    @"byte_length" : @(png.length),
    @"sha256" : lf_nes_replay_sha256(png),
  };
}

static BOOL lf_nes_replay_write_private_file(NSString *directory,
                                             NSString *name,
                                             NSData *data) {
  if (directory.length == 0U || name.length == 0U || data == nil ||
      data.length == 0U || data.length > 512U * 1024U ||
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
  const uint8_t *bytes = data.bytes;
  size_t offset = 0U;
  BOOL written = YES;
  while (offset < data.length) {
    const ssize_t count = write(descriptor, bytes + offset, data.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      written = NO;
      break;
    }
    offset += (size_t)count;
  }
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

static BOOL lf_nes_replay_context_is_valid(NSDictionary *context) {
  if (![context isKindOfClass:[NSDictionary class]] ||
      ![[NSSet setWithArray:context.allKeys] isEqualToSet:
          [NSSet setWithArray:@[@"schema_version", @"scenario_sha256",
                                @"run_id", @"scenario",
                                @"capture_directory"]]]) {
    return NO;
  }
  NSNumber *version = context[@"schema_version"];
  NSString *claimedDigest = context[@"scenario_sha256"];
  NSString *runID = context[@"run_id"];
  NSDictionary *scenario = context[@"scenario"];
  NSString *captureDirectory = context[@"capture_directory"];
  if (!lf_nes_replay_number_is_integer(version) || version.integerValue != 1 ||
      ![claimedDigest isKindOfClass:[NSString class]] ||
      claimedDigest.length != 64U ||
      ![runID isKindOfClass:[NSString class]] ||
      ![runID hasPrefix:@"app:"] || runID.length < 12U || runID.length > 128U ||
      ![scenario isKindOfClass:[NSDictionary class]] ||
      ![captureDirectory isKindOfClass:[NSString class]] ||
      !captureDirectory.isAbsolutePath) {
    return NO;
  }
  struct stat captureInfo;
  if (lstat(captureDirectory.fileSystemRepresentation, &captureInfo) != 0 ||
      !S_ISDIR(captureInfo.st_mode) || captureInfo.st_uid != getuid() ||
      (captureInfo.st_mode & 0077) != 0) {
    return NO;
  }
  NSCharacterSet *invalidRunID =
      [[NSCharacterSet characterSetWithCharactersInString:
          @"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._:-"]
          invertedSet];
  if ([runID rangeOfCharacterFromSet:invalidRunID].location != NSNotFound) {
    return NO;
  }
  NSArray<NSString *> *scenarioKeys = @[
    @"schema_version", @"scenario_id", @"profile_id", @"fixture", @"steps"
  ];
  if (![[NSSet setWithArray:scenario.allKeys]
          isEqualToSet:[NSSet setWithArray:scenarioKeys]] ||
      !lf_nes_replay_number_is_integer(scenario[@"schema_version"]) ||
      [scenario[@"schema_version"] integerValue] != 1 ||
      ![scenario[@"scenario_id"] isKindOfClass:[NSString class]] ||
      ![scenario[@"profile_id"] isKindOfClass:[NSString class]] ||
      ![scenario[@"profile_id"] isEqualToString:@"nesturbator-ntsc-v1"]) {
    return NO;
  }
  NSString *scenarioID = scenario[@"scenario_id"];
  if (scenarioID.length == 0U || scenarioID.length > 64U) {
    return NO;
  }
  NSCharacterSet *invalidScenarioID =
      [[NSCharacterSet characterSetWithCharactersInString:
          @"abcdefghijklmnopqrstuvwxyz0123456789-"] invertedSet];
  if ([scenarioID rangeOfCharacterFromSet:invalidScenarioID].location != NSNotFound) {
    return NO;
  }
  NSDictionary *fixture = scenario[@"fixture"];
  if (![fixture isKindOfClass:[NSDictionary class]] ||
      ![fixture[@"id"] isKindOfClass:[NSString class]] ||
      ![fixture[@"sha256"] isKindOfClass:[NSString class]] ||
      ![fixture[@"id"] isEqualToString:@"generated-project-nrom"] ||
      !lf_nes_replay_number_is_integer(fixture[@"bytes"]) ||
      [fixture[@"bytes"] unsignedIntegerValue] != 24592U ||
      ![fixture[@"sha256"] isEqualToString:
          @"e74fae7b6d5d8438e7f0c36f3b86f52eab426166b521bb923a8d93bf6d628235"] ||
      ![[NSSet setWithArray:fixture.allKeys] isEqualToSet:
          [NSSet setWithArray:@[@"id", @"bytes", @"sha256"]]]) {
    return NO;
  }
  NSArray *steps = scenario[@"steps"];
  if (![steps isKindOfClass:[NSArray class]] || steps.count == 0U ||
      steps.count > 16U) {
    return NO;
  }
  uint64_t previousAdvance = 0U;
  for (NSDictionary *step in steps) {
    if (![step isKindOfClass:[NSDictionary class]] ||
        ![[NSSet setWithArray:step.allKeys] isEqualToSet:
            [NSSet setWithArray:@[@"through_advance", @"buttons", @"expected"]]]) {
      return NO;
    }
    NSNumber *advance = step[@"through_advance"];
    NSNumber *buttons = step[@"buttons"];
    NSDictionary *expected = step[@"expected"];
    if (!lf_nes_replay_number_is_integer(advance) ||
        !lf_nes_replay_number_is_integer(buttons) ||
        advance.unsignedLongLongValue <= previousAdvance ||
        advance.unsignedLongLongValue > 120U ||
        buttons.unsignedLongLongValue > 1U ||
        ![expected isKindOfClass:[NSDictionary class]] ||
        ![[NSSet setWithArray:expected.allKeys] isEqualToSet:
            [NSSet setWithArray:@[@"rgb", @"pcm_capacity", @"pcm_produced",
                                  @"pcm_signal"]]]) {
      return NO;
    }
    NSArray *rgb = expected[@"rgb"];
    NSArray *pcm = expected[@"pcm_produced"];
    if (![rgb isKindOfClass:[NSArray class]] || rgb.count != 3U ||
        ![pcm isKindOfClass:[NSArray class]] || pcm.count != 2U ||
        !lf_nes_replay_number_is_integer(expected[@"pcm_capacity"]) ||
        [expected[@"pcm_capacity"] unsignedLongLongValue] != 799U ||
        ![expected[@"pcm_signal"] isKindOfClass:[NSString class]] ||
        ![expected[@"pcm_signal"] isEqualToString:@"silence"]) {
      return NO;
    }
    NSNumber *firstPCMCount = pcm[0];
    NSNumber *secondPCMCount = pcm[1];
    if (!lf_nes_replay_number_is_integer(firstPCMCount) ||
        !lf_nes_replay_number_is_integer(secondPCMCount) ||
        firstPCMCount.unsignedLongLongValue != 798U ||
        secondPCMCount.unsignedLongLongValue != 799U) {
      return NO;
    }
    for (NSNumber *component in rgb) {
      if (![component isKindOfClass:[NSNumber class]] ||
          !lf_nes_replay_number_is_integer(component) ||
          component.unsignedLongLongValue > 255U) {
        return NO;
      }
    }
    previousAdvance = advance.unsignedLongLongValue;
  }
  NSData *canonical = [NSJSONSerialization dataWithJSONObject:scenario
                                                       options:NSJSONWritingSortedKeys
                                                         error:nil];
  return canonical != nil &&
      [lf_nes_replay_sha256(canonical) isEqualToString:claimedDigest];
}

static NSDictionary *lf_read_nes_replay_context(NSString *path) {
  if (![path isKindOfClass:[NSString class]] || path.length == 0U) {
    return nil;
  }
  int descriptor = open(path.fileSystemRepresentation,
                        O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
  if (descriptor < 0) {
    return nil;
  }
  struct stat info;
  if (fstat(descriptor, &info) != 0 || !S_ISREG(info.st_mode) ||
      info.st_uid != getuid() || (info.st_mode & 0077) != 0 ||
      info.st_size <= 0 || info.st_size > 16384) {
    (void)close(descriptor);
    return nil;
  }
  NSMutableData *bytes = [NSMutableData dataWithLength:(NSUInteger)info.st_size];
  size_t offset = 0U;
  while (offset < bytes.length) {
    const ssize_t count = read(descriptor, (uint8_t *)bytes.mutableBytes + offset,
                               bytes.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      (void)close(descriptor);
      return nil;
    }
    offset += (size_t)count;
  }
  (void)close(descriptor);
  id parsed = [NSJSONSerialization JSONObjectWithData:bytes options:0 error:nil];
  if (![parsed isKindOfClass:[NSDictionary class]] ||
      !lf_nes_replay_context_is_valid(parsed)) {
    return nil;
  }
  return [parsed copy];
}

static BOOL lf_nes_replay_live_profile_matches(NSString **profileID,
                                               NSString **coreBuildID) {
  lf_profile profile = {.struct_size = sizeof(profile)};
  if (lf_get_profile("nesturbator-ntsc-v1", NULL, &profile) != LF_OK ||
      profile.struct_size != sizeof(profile) || profile.profile_id == NULL ||
      profile.core_id == NULL || profile.build_id == NULL ||
      strcmp(profile.profile_id, "nesturbator-ntsc-v1") != 0 ||
      strcmp(profile.core_id, "nesturbator") != 0 ||
      strcmp(profile.build_id,
             "nesturbator-4053e59bc654997383844dc7b9de39436123d7bb") != 0 ||
      profile.video_format != LF_VIDEO_RGB24 || profile.video_width != 256U ||
      profile.video_height != 240U || profile.audio_channels != 1U ||
      profile.max_audio_samples_per_call != 799U) {
    return NO;
  }
  if (profileID != NULL) {
    *profileID = [NSString stringWithUTF8String:profile.profile_id];
  }
  if (coreBuildID != NULL) {
    *coreBuildID = [NSString stringWithUTF8String:profile.build_id];
  }
  return YES;
}

static NSDictionary *lf_nes_replay_checkpoint_record(
    LFHostFrame *frame, NSData *audioSamples, NSUInteger capacity,
    NSUInteger advance, uint32_t buttons, NSDictionary *expected) {
  NSArray *rgbExpected = expected[@"rgb"];
  NSArray *pcmExpected = expected[@"pcm_produced"];
  const NSUInteger pixelCount = 256U * 240U;
  NSData *rgb = frame.rawIndices;
  if (frame == nil || ![rgbExpected isKindOfClass:[NSArray class]] ||
      rgbExpected.count != 3U || rgb.length != pixelCount * 3U ||
      capacity != 799U ||
      [expected[@"pcm_capacity"] unsignedIntegerValue] != capacity ||
      ![pcmExpected containsObject:@(frame.audioProducedSamples)] ||
      audioSamples == nil ||
      (frame.audioProducedSamples != 798U &&
       frame.audioProducedSamples != 799U) ||
      audioSamples.length != frame.audioProducedSamples * sizeof(int16_t)) {
    return nil;
  }
  const uint8_t *pixels = rgb.bytes;
  const uint8_t red = [rgbExpected[0] unsignedCharValue];
  const uint8_t green = [rgbExpected[1] unsignedCharValue];
  const uint8_t blue = [rgbExpected[2] unsignedCharValue];
  for (NSUInteger pixel = 0U; pixel < pixelCount; ++pixel) {
    const NSUInteger offset = pixel * 3U;
    if (pixels[offset] != red || pixels[offset + 1U] != green ||
        pixels[offset + 2U] != blue) {
      return nil;
    }
  }
  const int16_t *samples = audioSamples.bytes;
  for (NSUInteger sample = 0U; sample < frame.audioProducedSamples; ++sample) {
    if (samples[sample] != 0) {
      return nil;
    }
  }
  NSArray *observedRGB = @[@(pixels[0]), @(pixels[1]), @(pixels[2])];
  return @{@"advance" : @(advance), @"buttons" : @(buttons),
           @"rgb" : observedRGB, @"pcm_count" : @(frame.audioProducedSamples),
           @"pcm_signal" : @"silence"};
}
#endif

@interface LFHostView : LFInputView
@property(nonatomic, copy) void (^presentationHandler)(LFHostFrame *frame);
#if defined(LF_MACOS_HOST_TESTING)
@property(nonatomic, readonly) uint64_t completedPresentations;
@property(nonatomic, readonly) BOOL hasFrame;
#endif
- (void)showFrame:(LFHostFrame *)frame;
- (void)clearFrame;
- (CGRect)videoFrame;
#if defined(LF_MACOS_HOST_TESTING) || defined(LF_HOST_DIAGNOSTICS)
- (BOOL)captureProductionViewForFrame:(LFHostFrame *)frame
                 boundedLogicalRaster:(BOOL)boundedLogicalRaster
                              result:(LFProductionViewCapture *)capture;
#endif
@end

@implementation LFHostView {
  LFHostFrame *_frame;
  CALayer *_videoLayer;
#if defined(LF_MACOS_HOST_TESTING)
  uint64_t _completedPresentations;
#endif
  uint64_t _lastPresentedGeneration;
  uint64_t _lastPresentedSequence;
}
- (BOOL)wantsUpdateLayer {
  return YES;
}
#if defined(LF_MACOS_HOST_TESTING)
- (BOOL)hasFrame {
  return _frame != nil;
}
#endif
- (BOOL)isOpaque {
  return YES;
}
- (CALayer *)makeBackingLayer {
  CALayer *backingLayer = [CALayer layer];
  backingLayer.backgroundColor = NSColor.blackColor.CGColor;
  backingLayer.masksToBounds = YES;
  _videoLayer = [CALayer layer];
  _videoLayer.contentsGravity = kCAGravityResize;
  _videoLayer.magnificationFilter = kCAFilterNearest;
  _videoLayer.minificationFilter = kCAFilterNearest;
  _videoLayer.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
  [backingLayer addSublayer:_videoLayer];
  return backingLayer;
}
- (void)layout {
  [super layout];
  [self updateVideoGeometry];
}
- (void)viewDidChangeBackingProperties {
  [super viewDidChangeBackingProperties];
  [self updateVideoGeometry];
}
- (void)updateVideoGeometry {
  if (self.layer == nil) {
    return;
  }
  const CGFloat backingScale = self.window != nil
                                   ? self.window.backingScaleFactor
                                   : self.layer.contentsScale;
  self.layer.contentsScale = backingScale > 0.0 ? backingScale : 1.0;
  _videoLayer.contentsScale = self.layer.contentsScale;
  _videoLayer.frame = [LFDisplayAdapter
      destinationRectForBounds:self.layer.bounds
                  backingScale:self.layer.contentsScale
                         width:_frame.displaySurface.width != 0U
                                   ? _frame.displaySurface.width
                                   : (NSUInteger)LFDisplayProfileWidth
                        height:_frame.displaySurface.height != 0U
                                   ? _frame.displaySurface.height
                                   : (NSUInteger)LFDisplayProfileHeight];
  if (_frame != nil) {
    [self updateLayer];
  }
}
- (void)showFrame:(LFHostFrame *)frame {
  if (![NSThread isMainThread] || frame == nil) {
    return;
  }
  _frame = frame;
#if defined(LF_MACOS_HOST_TESTING)
  if ((lf_test_panel_flow || lf_test_cli_retry) && frame.sequence <= 3U) {
    lf_append_test_progress([NSString
        stringWithFormat:@"view-frame: generation=%llu sequence=%llu\n",
                             (unsigned long long)frame.generation,
                             (unsigned long long)frame.sequence]);
  }
#endif
  [self updateVideoGeometry];
  [self setNeedsDisplay:YES];
  [self updateLayer];
}
- (void)clearFrame {
  _frame = nil;
  _videoLayer.contents = nil;
  [self setNeedsDisplay:YES];
}
- (CGRect)videoFrame {
  return _videoLayer.frame;
}
- (void)updateLayer {
  if (_frame == nil || _frame.displaySurface.width == 0U ||
      _frame.displaySurface.height == 0U ||
      _frame.displaySurface.width > NSUIntegerMax / LFDisplayBytesPerPixel ||
      _frame.displaySurface.height >
          NSUIntegerMax / (_frame.displaySurface.width *
                           LFDisplayBytesPerPixel) ||
      _frame.displaySurface.rgbaBytes.length !=
          _frame.displaySurface.width * _frame.displaySurface.height *
              LFDisplayBytesPerPixel) {
    return;
  }
  CGImageRef image =
      [LFDisplayAdapter copyCGImageForSurface:_frame.displaySurface];
  if (image == NULL) {
    return;
  }
  __weak LFHostView *weakSelf = self;
  LFHostFrame *frame = _frame;
  [CATransaction begin];
  [CATransaction setCompletionBlock:^{
    dispatch_async(dispatch_get_main_queue(), ^{
      LFHostView *strongSelf = weakSelf;
      if (strongSelf == nil ||
          strongSelf->_frame.generation != frame.generation ||
          strongSelf.window == nil || !strongSelf.window.isVisible ||
          strongSelf->_videoLayer.contents == nil) {
        return;
      }
      if (frame.generation < strongSelf->_lastPresentedGeneration ||
          (strongSelf->_lastPresentedGeneration == frame.generation &&
           frame.sequence <= strongSelf->_lastPresentedSequence)) {
        return;
      }
      strongSelf->_lastPresentedGeneration = frame.generation;
      strongSelf->_lastPresentedSequence = frame.sequence;
#if defined(LF_MACOS_HOST_TESTING)
      ++strongSelf->_completedPresentations;
      if ((lf_test_panel_flow || lf_test_cli_retry) &&
          strongSelf->_completedPresentations <= 3U) {
        lf_append_test_progress([NSString
            stringWithFormat:@"presentation: count=%llu generation=%llu sequence=%llu\n",
                                 (unsigned long long)strongSelf->_completedPresentations,
                                 (unsigned long long)frame.generation,
                                 (unsigned long long)frame.sequence]);
      }
      if (lf_test_steady_failure &&
          strongSelf->_completedPresentations == 1U) {
        lf_append_test_progress([NSString
            stringWithFormat:@"initial-frame: presented generation=%llu sequence=%llu\n",
                                 (unsigned long long)frame.generation,
                                 (unsigned long long)frame.sequence]);
      }
#endif
      if (strongSelf.presentationHandler != nil) {
        strongSelf.presentationHandler(frame);
      }
    });
  }];
  _videoLayer.contents = (__bridge id)image;
  [CATransaction commit];
  CGImageRelease(image);
#if defined(LF_MACOS_HOST_TESTING)
  if ((lf_test_panel_flow || lf_test_cli_retry) && frame.sequence <= 3U) {
    lf_append_test_progress([NSString
        stringWithFormat:@"layer-set: generation=%llu sequence=%llu\n",
                             (unsigned long long)frame.generation,
                             (unsigned long long)frame.sequence]);
  }
#endif
}
#if defined(LF_MACOS_HOST_TESTING) || defined(LF_HOST_DIAGNOSTICS)
#if defined(LF_MACOS_HOST_TESTING)
- (uint64_t)completedPresentations {
  return _completedPresentations;
}
#endif
- (BOOL)captureProductionViewForFrame:(LFHostFrame *)frame
                 boundedLogicalRaster:(BOOL)boundedLogicalRaster
                              result:(LFProductionViewCapture *)capture {
  if (![NSThread isMainThread] || frame == nil || capture == NULL ||
      self.window == nil || !self.window.isVisible || self.hidden ||
      self.layer == nil || _videoLayer == nil ||
      _videoLayer.superlayer != self.layer || _videoLayer.contents == nil ||
      _frame != frame || frame.generation == 0U || frame.sequence == 0U ||
      _lastPresentedGeneration != frame.generation ||
      _lastPresentedSequence != frame.sequence) {
    return NO;
  }

  const CGRect bounds = self.layer.bounds;
  const CGFloat backingScale = self.window.backingScaleFactor;
  CGFloat rasterScale = boundedLogicalRaster ? 1.0 : backingScale;
  if (boundedLogicalRaster && isfinite(bounds.size.width) &&
      isfinite(bounds.size.height) && bounds.size.width > 0.0 &&
      bounds.size.height > 0.0) {
    /* The diagnostics recording segment reserves footer width, which can make
       the player window wider than the 1024 px bounded-raster cap. Scale the
       logical raster down to stay within the cap rather than refusing the app
       frame; the core/app pair is only useful when both frames exist. */
    const double largestDimension =
        MAX((double)bounds.size.width, (double)bounds.size.height);
    if (largestDimension > 1023.0) {
      rasterScale = (CGFloat)(1023.0 / largestDimension);
    }
  }
  if (!isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) ||
      !isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
      !isfinite(backingScale) || backingScale <= 0.0 ||
      !isfinite(rasterScale) || rasterScale <= 0.0 ||
      bounds.size.width <= 0.0 || bounds.size.height <= 0.0 ||
      CGRectIsEmpty(_videoLayer.frame) ||
      !isfinite(_videoLayer.frame.origin.x) ||
      !isfinite(_videoLayer.frame.origin.y) ||
      !isfinite(_videoLayer.frame.size.width) ||
      !isfinite(_videoLayer.frame.size.height)) {
    return NO;
  }

  const double pixelWidthValue =
      ceil((double)bounds.size.width * rasterScale);
  const double pixelHeightValue =
      ceil((double)bounds.size.height * rasterScale);
  const double maximumPixelDimension = boundedLogicalRaster ? 1024.0 : 4096.0;
  if (!isfinite(pixelWidthValue) || !isfinite(pixelHeightValue) ||
      pixelWidthValue < 1.0 || pixelHeightValue < 1.0 ||
      pixelWidthValue > maximumPixelDimension ||
      pixelHeightValue > maximumPixelDimension) {
    if (boundedLogicalRaster) {
      lf_append_test_progress([NSString
          stringWithFormat:
              @"production-view: raster=logical-1x pixels=%.0fx%.0f backing=%.2f refused=dimension-cap\n",
              pixelWidthValue, pixelHeightValue, backingScale]);
    }
    return NO;
  }
  const size_t pixelWidth = (size_t)pixelWidthValue;
  const size_t pixelHeight = (size_t)pixelHeightValue;
  if (pixelWidth > SIZE_MAX / 4U ||
      pixelHeight > SIZE_MAX / (pixelWidth * 4U)) {
    return NO;
  }
  const size_t bytesPerRow = pixelWidth * 4U;
  const size_t byteCount = bytesPerRow * pixelHeight;
  if (byteCount > 64U * 1024U * 1024U) {
    return NO;
  }

  NSMutableData *pixels = [NSMutableData dataWithLength:byteCount];
  if (pixels == nil) {
    return NO;
  }
  CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  if (colorSpace == NULL) {
    return NO;
  }
  const CGBitmapInfo bitmapInfo =
      (CGBitmapInfo)kCGBitmapByteOrder32Big |
      (CGBitmapInfo)kCGImageAlphaPremultipliedLast;
  CGContextRef context = CGBitmapContextCreate(
      pixels.mutableBytes, pixelWidth, pixelHeight, 8U, bytesPerRow,
      colorSpace, bitmapInfo);
  CGColorSpaceRelease(colorSpace);
  if (context == NULL) {
    return NO;
  }

  CGContextSetInterpolationQuality(context, kCGInterpolationNone);
  CGContextTranslateCTM(context, 0.0, (CGFloat)pixelHeight);
  CGContextScaleCTM(context, rasterScale, -rasterScale);
  CGContextTranslateCTM(context, -bounds.origin.x, -bounds.origin.y);
  [self.layer renderInContext:context];
  CGContextFlush(context);
  CGContextRelease(context);

  capture->bounds = bounds;
  capture->videoFrame = _videoLayer.frame;
  capture->backingScale = rasterScale;
  capture->layoutBackingScale = backingScale;
  capture->sourceWidth = frame.displaySurface.width;
  capture->sourceHeight = frame.displaySurface.height;
  capture->pixelWidth = pixelWidth;
  capture->pixelHeight = pixelHeight;
  capture->bytesPerRow = bytesPerRow;
  capture->rgbaBytes = [pixels copy];
  capture->geometryFlipped = self.layer.geometryFlipped;
  capture->nearestFilters =
      [_videoLayer.magnificationFilter isEqualToString:kCAFilterNearest] &&
      [_videoLayer.minificationFilter isEqualToString:kCAFilterNearest];
  if (boundedLogicalRaster) {
    lf_append_test_progress([NSString
        stringWithFormat:
            @"production-view: raster=logical-1x pixels=%lux%lu backing=%.2f result=pass\n",
            (unsigned long)pixelWidth, (unsigned long)pixelHeight,
            backingScale]);
  }
  return capture->rgbaBytes.length == byteCount;
}
#endif
@end

#if defined(LF_MACOS_HOST_TESTING)
static BOOL lf_production_pixel_offset_at_source_position(
    const LFProductionViewCapture *capture, CGFloat sourceX, CGFloat sourceY,
    size_t *offset) {
  if (capture == NULL || capture->rgbaBytes == nil || offset == NULL ||
      !isfinite(sourceX) || !isfinite(sourceY) || sourceX < 0.0 ||
      sourceY < 0.0 || sourceX >= (CGFloat)capture->sourceWidth ||
      sourceY >= (CGFloat)capture->sourceHeight ||
      capture->backingScale <= 0.0 || CGRectIsEmpty(capture->videoFrame)) {
    return NO;
  }
  const CGFloat pointX = capture->videoFrame.origin.x +
      (sourceX * capture->videoFrame.size.width /
       (CGFloat)capture->sourceWidth);
  const CGFloat sourceProgress = sourceY / (CGFloat)capture->sourceHeight;
  const CGFloat pointY = capture->geometryFlipped
      ? capture->videoFrame.origin.y + sourceProgress * capture->videoFrame.size.height
      : capture->videoFrame.origin.y +
            (1.0 - sourceProgress) * capture->videoFrame.size.height;
  const CGFloat pixelXValue = floor((pointX - capture->bounds.origin.x) *
                                    capture->backingScale);
  /* The backing bitmap's first memory row is the bottom row in Quartz. */
  const CGFloat pixelYValue = floor(
      (capture->geometryFlipped
           ? capture->bounds.origin.y + capture->bounds.size.height - pointY
           : pointY - capture->bounds.origin.y) *
      capture->backingScale);
  if (!isfinite(pixelXValue) || !isfinite(pixelYValue) ||
      pixelXValue < 0.0 || pixelYValue < 0.0 ||
      pixelXValue >= (CGFloat)capture->pixelWidth ||
      pixelYValue >= (CGFloat)capture->pixelHeight) {
    return NO;
  }
  const size_t pixelX = (size_t)pixelXValue;
  const size_t pixelY = (size_t)pixelYValue;
  if (pixelY > SIZE_MAX / capture->bytesPerRow) {
    return NO;
  }
  *offset = pixelY * capture->bytesPerRow + pixelX * 4U;
  return *offset <= capture->rgbaBytes.length - 4U;
}

static BOOL lf_production_pixel_offset(const LFProductionViewCapture *capture,
                                      uint32_t sourceX, uint32_t sourceY,
                                      size_t *offset) {
  return lf_production_pixel_offset_at_source_position(
      capture, (CGFloat)sourceX + 0.5, (CGFloat)sourceY + 0.5, offset);
}

static BOOL lf_production_pixel_is(const LFProductionViewCapture *capture,
                                   const uint8_t *pixels, size_t x, size_t y,
                                   uint8_t red, uint8_t green, uint8_t blue,
                                   uint8_t alpha) {
  if (capture == NULL || pixels == NULL || x >= capture->pixelWidth ||
      y >= capture->pixelHeight || y > SIZE_MAX / capture->bytesPerRow) {
    return NO;
  }
  const size_t offset = y * capture->bytesPerRow + x * 4U;
  return offset <= capture->rgbaBytes.length - 4U &&
         pixels[offset] == red && pixels[offset + 1U] == green &&
         pixels[offset + 2U] == blue && pixels[offset + 3U] == alpha;
}

#if defined(LF_HOST_PROFILE_PAL)
static BOOL lf_pal_frame_matches_independent_literals(LFHostFrame *frame) {
  static const struct {
    NSUInteger x;
    NSUInteger y;
    uint8_t index;
  } points[] = {{0U, 0U, UINT8_C(0x33)},
                {160U, 146U, UINT8_C(0x33)},
                {319U, 291U, UINT8_C(0x33)}};
  if (frame == nil || frame.displaySurface.width != 320U ||
      frame.displaySurface.height != 292U ||
      frame.rawIndices.length != 320U * 292U ||
      frame.displaySurface.bytesPerRow != 320U * 4U ||
      frame.displaySurface.rgbaBytes.length != 320U * 292U * 4U) {
    return NO;
  }
  const uint8_t *indices = frame.rawIndices.bytes;
  const uint8_t *rgba = frame.displaySurface.rgbaBytes.bytes;
  for (size_t index = 0U; index < sizeof(points) / sizeof(points[0]);
       ++index) {
    const NSUInteger sourceOffset = points[index].y * 320U + points[index].x;
    const NSUInteger outputOffset = points[index].y * 320U * 4U +
                                    points[index].x * 4U;
    if (indices[sourceOffset] != points[index].index ||
        rgba[outputOffset] != 132U || rgba[outputOffset + 1U] != 39U ||
        rgba[outputOffset + 2U] != 0U || rgba[outputOffset + 3U] != 255U) {
      return NO;
    }
  }
  return YES;
}
#endif

static LFProductionViewResult lf_compare_production_rgb(
    const LFProductionViewCapture *capture, const uint8_t *pixels,
    LFHostFrame *frame, LFHostProfileKind profileKind) {
  NSUInteger expectedWidth = (NSUInteger)LFDisplayProfileWidth;
  NSUInteger expectedHeight = (NSUInteger)LFDisplayProfileHeight;
  if (profileKind == LFHostProfileKindDMG) {
    expectedWidth = 160U;
    expectedHeight = 144U;
  }
#if defined(LF_HOST_CORE_WAVE)
  else if (profileKind == LFHostProfileKindSMS) {
    expectedWidth = 256U;
    expectedHeight = 192U;
  } else if (profileKind == LFHostProfileKindGameGear) {
    expectedWidth = 160U;
    expectedHeight = 144U;
  } else if (profileKind == LFHostProfileKindGenesis) {
    expectedWidth = 320U;
    expectedHeight = 224U;
  }
#endif
#if defined(LF_HOST_COLECOLOCO)
  else if (profileKind == LFHostProfileKindColecoVision) {
    expectedWidth = 256U;
    expectedHeight = 192U;
  }
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
  else if (profileKind == LFHostProfileKindAtari2600) {
    expectedWidth = 160U;
    expectedHeight = 192U;
  }
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
  else if (profileKind == LFHostProfileKindNES) {
    expectedWidth = 256U;
    expectedHeight = 240U;
  }
#endif
  if (capture == NULL || pixels == NULL || frame == nil ||
      capture->sourceWidth != expectedWidth ||
      capture->sourceHeight != expectedHeight) {
    return LFProductionViewRGBMismatch;
  }
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (profileKind == LFHostProfileKindNES) {
    const size_t pixelCount = expectedWidth * expectedHeight;
    if (frame.rawIndices.length != pixelCount * 3U ||
        frame.displaySurface.width != expectedWidth ||
        frame.displaySurface.height != expectedHeight ||
        frame.displaySurface.bytesPerRow != expectedWidth * 4U ||
        frame.displaySurface.rgbaBytes.length != pixelCount * 4U) {
      return LFProductionViewRGBMismatch;
    }
    const uint8_t *rgb = frame.rawIndices.bytes;
    for (uint32_t sourceY = 0U; sourceY < (uint32_t)expectedHeight;
         ++sourceY) {
      for (uint32_t sourceX = 0U; sourceX < (uint32_t)expectedWidth;
           ++sourceX) {
        size_t offset = 0U;
        const size_t rgbOffset =
            ((size_t)sourceY * expectedWidth + sourceX) * 3U;
        if (!lf_production_pixel_offset(capture, sourceX, sourceY, &offset) ||
            pixels[offset] != rgb[rgbOffset] ||
            pixels[offset + 1U] != rgb[rgbOffset + 1U] ||
            pixels[offset + 2U] != rgb[rgbOffset + 2U] ||
            pixels[offset + 3U] != UINT8_C(255)) {
          return LFProductionViewRGBMismatch;
        }
      }
    }
    return LFProductionViewMatch;
  }
#endif
#if defined(LF_HOST_CORE_WAVE)
  if (profileKind == LFHostProfileKindSMS ||
      profileKind == LFHostProfileKindGameGear ||
      profileKind == LFHostProfileKindGenesis
#if defined(LF_HOST_COLECOLOCO)
      || profileKind == LFHostProfileKindColecoVision
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
      || profileKind == LFHostProfileKindAtari2600
#endif
      ) {
    const size_t pixelCount = expectedWidth * expectedHeight;
    if (frame.rawIndices.length != pixelCount * 3U ||
        frame.displaySurface.width != expectedWidth ||
        frame.displaySurface.height != expectedHeight ||
        frame.displaySurface.bytesPerRow != expectedWidth * 4U ||
        frame.displaySurface.rgbaBytes.length != pixelCount * 4U) {
      return LFProductionViewRGBMismatch;
    }
    const uint8_t *rgba = frame.displaySurface.rgbaBytes.bytes;
    for (uint32_t sourceY = 0U; sourceY < (uint32_t)expectedHeight;
         ++sourceY) {
      for (uint32_t sourceX = 0U; sourceX < (uint32_t)expectedWidth;
           ++sourceX) {
        size_t offset = 0U;
        const size_t rgbaOffset =
            ((size_t)sourceY * expectedWidth + sourceX) * 4U;
        if (!lf_production_pixel_offset(capture, sourceX, sourceY, &offset) ||
            pixels[offset] != rgba[rgbaOffset] ||
            pixels[offset + 1U] != rgba[rgbaOffset + 1U] ||
            pixels[offset + 2U] != rgba[rgbaOffset + 2U] ||
            pixels[offset + 3U] != rgba[rgbaOffset + 3U]) {
          return LFProductionViewRGBMismatch;
        }
      }
    }
    return LFProductionViewMatch;
  }
#endif
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_DUAL_PROFILE) && \
    !defined(LF_HOST_PROFILE_PAL)
  static const uint8_t dmgPalette[4][3] = {
      {UINT8_C(0xE0), UINT8_C(0xF8), UINT8_C(0xD0)},
      {UINT8_C(0x88), UINT8_C(0xC0), UINT8_C(0x70)},
      {UINT8_C(0x34), UINT8_C(0x68), UINT8_C(0x56)},
      {UINT8_C(0x08), UINT8_C(0x18), UINT8_C(0x20)},
  };
  if (profileKind == LFHostProfileKindDMG) {
    if (frame.rawIndices.length != expectedWidth * expectedHeight ||
        frame.displaySurface.width != expectedWidth ||
        frame.displaySurface.height != expectedHeight ||
        frame.displaySurface.bytesPerRow != expectedWidth * 4U ||
        frame.displaySurface.rgbaBytes.length !=
            expectedWidth * expectedHeight * 4U ||
        !lf_gabbaboy_frame_matches_base(frame.rawIndices.bytes,
                                        expectedWidth)) {
      return LFProductionViewRGBMismatch;
    }
    const uint8_t *indices = frame.rawIndices.bytes;
    const uint8_t *surface = frame.displaySurface.rgbaBytes.bytes;
    for (size_t sourceY = 0U; sourceY < expectedHeight; ++sourceY) {
      for (size_t sourceX = 0U; sourceX < expectedWidth; ++sourceX) {
        const uint8_t shade = indices[sourceY * expectedWidth + sourceX];
        const size_t rgbaOffset =
            sourceY * expectedWidth * 4U + sourceX * 4U;
        if (shade > 3U || surface[rgbaOffset] != dmgPalette[shade][0] ||
            surface[rgbaOffset + 1U] != dmgPalette[shade][1] ||
            surface[rgbaOffset + 2U] != dmgPalette[shade][2] ||
            surface[rgbaOffset + 3U] != UINT8_C(255)) {
          return LFProductionViewRGBMismatch;
        }
      }
    }
  }
#endif
  for (uint32_t sourceY = 0U;
       sourceY < (uint32_t)capture->sourceHeight; ++sourceY) {
    for (uint32_t sourceX = 0U;
         sourceX < (uint32_t)capture->sourceWidth; ++sourceX) {
      size_t offset = 0U;
      if (!lf_production_pixel_offset(capture, sourceX, sourceY, &offset)) {
        return LFProductionViewRGBMismatch;
      }
#if defined(LF_HOST_PROFILE_PAL)
      const uint8_t expectedRed = 132U;
      const uint8_t expectedGreen = 39U;
      const uint8_t expectedBlue = 0U;
#elif defined(LF_MACOS_HOST_TESTING) && \
    defined(LF_HOST_DUAL_PROFILE) && !defined(LF_HOST_PROFILE_PAL)
      uint8_t expectedRed = 0U;
      uint8_t expectedGreen = 0U;
      uint8_t expectedBlue = 0U;
      if (profileKind == LFHostProfileKindDMG) {
        const uint8_t shade =
            ((const uint8_t *)frame.rawIndices.bytes)[
                (size_t)sourceY * capture->sourceWidth + sourceX];
        if (shade > 3U) {
          return LFProductionViewRGBMismatch;
        }
        expectedRed = dmgPalette[shade][0];
        expectedGreen = dmgPalette[shade][1];
        expectedBlue = dmgPalette[shade][2];
      } else {
        const BOOL warm = sourceY > 224U ||
                          (sourceY == 224U && sourceX >= 64U);
        expectedRed = warm ? 58U : 0U;
        expectedGreen = warm ? 43U : 0U;
      }
#else
      const BOOL warm = sourceY > 224U ||
                        (sourceY == 224U && sourceX >= 64U);
      const uint8_t expectedRed = warm ? 58U : 0U;
      const uint8_t expectedGreen = warm ? 43U : 0U;
      const uint8_t expectedBlue = 0U;
#endif
      if (pixels[offset] != expectedRed ||
          pixels[offset + 1U] != expectedGreen ||
          pixels[offset + 2U] != expectedBlue ||
          pixels[offset + 3U] != 255U) {
        lf_append_test_progress([NSString
            stringWithFormat:
                @"production-view: rgb-mismatch source=%u,%u actual=%u,%u,%u,%u expected=%u,%u,0,255\n",
                sourceX, sourceY, pixels[offset], pixels[offset + 1U],
                pixels[offset + 2U], pixels[offset + 3U], expectedRed,
                expectedGreen]);
        return LFProductionViewRGBMismatch;
      }
    }
  }

#if !defined(LF_HOST_PROFILE_PAL)
  if (profileKind != LFHostProfileKindDMG) {
  const CGFloat pixelScaleX =
      capture->videoFrame.size.width * capture->backingScale /
      (CGFloat)capture->sourceWidth;
  const CGFloat pixelScaleY =
      capture->videoFrame.size.height * capture->backingScale /
      (CGFloat)capture->sourceHeight;
  const long roundedScaleX = lround(pixelScaleX);
  const long roundedScaleY = lround(pixelScaleY);
  if (roundedScaleX > 1L && roundedScaleX <= 16L &&
      roundedScaleX == roundedScaleY &&
      fabs(pixelScaleX - (CGFloat)roundedScaleX) < 0.01 &&
      fabs(pixelScaleY - (CGFloat)roundedScaleY) < 0.01) {
    const struct {
      uint32_t sourceX;
      uint32_t sourceY;
      BOOL warm;
    } transitions[] = {{63U, 224U, NO}, {64U, 223U, NO}, {64U, 224U, YES}};
    for (size_t transitionIndex = 0U;
         transitionIndex < sizeof(transitions) / sizeof(transitions[0]);
         ++transitionIndex) {
      for (long subY = 0L; subY < roundedScaleY; ++subY) {
        for (long subX = 0L; subX < roundedScaleX; ++subX) {
          size_t offset = 0U;
          const CGFloat sourceX = (CGFloat)transitions[transitionIndex].sourceX +
              ((CGFloat)subX + 0.5) / (CGFloat)roundedScaleX;
          const CGFloat sourceY = (CGFloat)transitions[transitionIndex].sourceY +
              ((CGFloat)subY + 0.5) / (CGFloat)roundedScaleY;
          const BOOL warm = transitions[transitionIndex].warm;
          const uint8_t expectedRed = warm ? 58U : 0U;
          const uint8_t expectedGreen = warm ? 43U : 0U;
          if (!lf_production_pixel_offset_at_source_position(
                  capture, sourceX, sourceY, &offset) ||
              pixels[offset] != expectedRed ||
              pixels[offset + 1U] != expectedGreen || pixels[offset + 2U] != 0U ||
              pixels[offset + 3U] != 255U) {
            return LFProductionViewRGBMismatch;
          }
        }
      }
    }
  }
  }
#endif
  return LFProductionViewMatch;
}

static LFProductionViewResult lf_compare_production_geometry(
    const LFProductionViewCapture *capture, CGRect actualFrame,
    BOOL nearestFilters, LFHostProfileKind profileKind) {
  NSUInteger expectedWidth = (NSUInteger)LFDisplayProfileWidth;
  NSUInteger expectedHeight = (NSUInteger)LFDisplayProfileHeight;
  if (profileKind == LFHostProfileKindDMG) {
    expectedWidth = 160U;
    expectedHeight = 144U;
  }
#if defined(LF_HOST_CORE_WAVE)
  else if (profileKind == LFHostProfileKindSMS) {
    expectedWidth = 256U;
    expectedHeight = 192U;
  } else if (profileKind == LFHostProfileKindGameGear) {
    expectedWidth = 160U;
    expectedHeight = 144U;
  } else if (profileKind == LFHostProfileKindGenesis) {
    expectedWidth = 320U;
    expectedHeight = 224U;
  }
#endif
#if defined(LF_HOST_COLECOLOCO)
  else if (profileKind == LFHostProfileKindColecoVision) {
    expectedWidth = 256U;
    expectedHeight = 192U;
  }
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
  else if (profileKind == LFHostProfileKindAtari2600) {
    expectedWidth = 160U;
    expectedHeight = 192U;
  }
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
  else if (profileKind == LFHostProfileKindNES) {
    expectedWidth = 256U;
    expectedHeight = 240U;
  }
#endif
  if (capture == NULL || capture->rgbaBytes == nil || !nearestFilters ||
      capture->sourceWidth != expectedWidth ||
      capture->sourceHeight != expectedHeight ||
      capture->pixelWidth == 0U || capture->pixelHeight == 0U ||
      !isfinite(capture->backingScale) || capture->backingScale <= 0.0 ||
      !isfinite(capture->layoutBackingScale) ||
      capture->layoutBackingScale <= 0.0 ||
      !isfinite(capture->bounds.size.width) ||
      !isfinite(capture->bounds.size.height)) {
    return LFProductionViewGeometryMismatch;
  }
  // The player fits the picture in physical backing pixels, even when
  // evidence capture rasterizes the same layer at a smaller scale.
  const CGFloat scale = capture->layoutBackingScale;
  const CGFloat availableWidth =
      floor(capture->bounds.size.width * scale + 0.5);
  const CGFloat availableHeight =
      floor(capture->bounds.size.height * scale + 0.5);
  const CGFloat rasterWidth = capture->bounds.size.width * capture->backingScale;
  const CGFloat rasterHeight = capture->bounds.size.height * capture->backingScale;
  if (availableWidth < 1.0 || availableHeight < 1.0 ||
      rasterWidth < 1.0 || rasterHeight < 1.0 ||
      fabs(floor(rasterWidth + 0.5) - (CGFloat)capture->pixelWidth) > 1.0 ||
      fabs(floor(rasterHeight + 0.5) - (CGFloat)capture->pixelHeight) > 1.0) {
    return LFProductionViewGeometryMismatch;
  }

  const CGFloat sourceWidth = (CGFloat)capture->sourceWidth;
  const CGFloat sourceHeight = (CGFloat)capture->sourceHeight;
  const CGFloat widthScale = availableWidth / sourceWidth;
  const CGFloat heightScale = availableHeight / sourceHeight;
  const CGFloat fitScale = fmin(widthScale, heightScale);
  CGFloat expectedVideoWidth = 0.0;
  CGFloat expectedVideoHeight = 0.0;
  if (fitScale >= 1.0) {
    const CGFloat integerScale = floor(fitScale);
    expectedVideoWidth = sourceWidth * integerScale;
    expectedVideoHeight = sourceHeight * integerScale;
  } else if (widthScale <= heightScale) {
    expectedVideoWidth = availableWidth;
    expectedVideoHeight = floor(expectedVideoWidth * sourceHeight / sourceWidth + 0.5);
    if (expectedVideoHeight > availableHeight) {
      expectedVideoHeight = availableHeight;
      expectedVideoWidth = floor(expectedVideoHeight * sourceWidth / sourceHeight + 0.5);
    }
  } else {
    expectedVideoHeight = availableHeight;
    expectedVideoWidth = floor(expectedVideoHeight * sourceWidth / sourceHeight + 0.5);
    if (expectedVideoWidth > availableWidth) {
      expectedVideoWidth = availableWidth;
      expectedVideoHeight = floor(expectedVideoWidth * sourceHeight / sourceWidth + 0.5);
    }
  }
  const CGFloat expectedX = floor((availableWidth - expectedVideoWidth) / 2.0);
  const CGFloat expectedY = floor((availableHeight - expectedVideoHeight) / 2.0);
  const CGFloat actualX =
      (actualFrame.origin.x - capture->bounds.origin.x) * scale;
  const CGFloat actualY =
      (actualFrame.origin.y - capture->bounds.origin.y) * scale;
  const CGFloat actualWidth = actualFrame.size.width * scale;
  const CGFloat actualHeight = actualFrame.size.height * scale;
  if (expectedX < 0.0 || expectedY < 0.0 ||
      (expectedX == 0.0 && expectedY == 0.0) ||
      fabs(actualX - expectedX) > 1.0 ||
      fabs(actualY - expectedY) > 1.0 ||
      fabs(actualWidth - expectedVideoWidth) > 1.0 ||
      fabs(actualHeight - expectedVideoHeight) > 1.0) {
    return LFProductionViewGeometryMismatch;
  }

  const uint8_t *pixels = capture->rgbaBytes.bytes;
  const size_t horizontalMid = capture->pixelHeight / 2U;
  const size_t verticalMid = capture->pixelWidth / 2U;
  const size_t lastFullColumn =
      MIN(capture->pixelWidth, (size_t)floor(rasterWidth)) - 1U;
  const size_t lastFullRow =
      MIN(capture->pixelHeight, (size_t)floor(rasterHeight)) - 1U;
  if ((expectedX > 0.0 &&
       (!lf_production_pixel_is(capture, pixels, 0U, horizontalMid,
                                0U, 0U, 0U, 255U) ||
        !lf_production_pixel_is(capture, pixels, lastFullColumn,
                                horizontalMid, 0U, 0U, 0U, 255U))) ||
      (expectedY > 0.0 &&
       (!lf_production_pixel_is(capture, pixels, verticalMid, 0U,
                                0U, 0U, 0U, 255U) ||
        !lf_production_pixel_is(capture, pixels, verticalMid, lastFullRow,
                                0U, 0U, 0U, 255U)))) {
    return LFProductionViewGeometryMismatch;
  }
  return LFProductionViewMatch;
}

#if defined(LF_HOST_EXPERIMENTAL_NES) && defined(LF_HOST_DUAL_PROFILE) && \
    !defined(LF_HOST_PROFILE_PAL)
static BOOL lf_nes_public_api_oracle(NSString *fixturePath,
                                    NSData **firstRGB,
                                    LFDisplaySurface **firstSurface,
                                    NSUInteger *firstSamples,
                                    BOOL *neutralObserved) {
  const size_t videoExtent = (size_t)256U * 240U * 3U;
  NSData *content = [NSData dataWithContentsOfFile:fixturePath];
  NSMutableData *video = [NSMutableData dataWithLength:videoExtent];
  NSMutableData *audio = [NSMutableData dataWithLength:799U * sizeof(int16_t)];
  lf_profile profile = {.struct_size = sizeof(profile)};
  lf_instance *instance = NULL;
  lf_load_request load = {.struct_size = sizeof(load)};
  lf_load_result loaded = {.struct_size = sizeof(loaded)};
  BOOL success = NO;
  *firstRGB = nil;
  *firstSurface = nil;
  *firstSamples = 0U;
  *neutralObserved = NO;
  if (content.length != 24592U || video.length != videoExtent ||
      audio.length != 799U * sizeof(int16_t) ||
      lf_get_profile("nesturbator-ntsc-v1", NULL, &profile) != LF_OK ||
      profile.struct_size != sizeof(profile) || profile.profile_id == NULL ||
      strcmp(profile.profile_id, "nesturbator-ntsc-v1") != 0 ||
      profile.video_format != LF_VIDEO_RGB24 || profile.video_width != 256U ||
      profile.video_height != 240U || profile.min_video_stride_bytes != 768U ||
      profile.audio_encoding != LF_AUDIO_S16_NATIVE ||
      profile.audio_rate_numerator != 48000U ||
      profile.audio_rate_denominator != 1U || profile.audio_channels != 1U ||
      profile.max_audio_samples_per_call != 799U ||
      lf_create("nesturbator-ntsc-v1", NULL, &instance) != LF_OK ||
      instance == NULL) {
    goto cleanup;
  }
  load.content_data = content.bytes;
  load.content_size_bytes = content.length;
  if (lf_load(instance, &load, &loaded) != LF_OK || loaded.loaded != 1U ||
      loaded.content_size_bytes != content.length ||
      loaded.effective_configuration_id == NULL ||
      strcmp(loaded.effective_configuration_id, "nesturbator-default") != 0) {
    goto cleanup;
  }
  for (uint32_t ordinal = 0U; ordinal < 120U; ++ordinal) {
    lf_input input = {.struct_size = sizeof(input), .buttons = 0U};
    lf_run_request request = {
        .struct_size = sizeof(request), .work_units = 1U,
        .video_data = video.mutableBytes, .video_capacity_bytes = video.length,
        .video_stride_bytes = 768U, .audio_data = audio.mutableBytes,
        .audio_capacity_samples = 799U};
    lf_run_result result = {.struct_size = sizeof(result)};
    memset(video.mutableBytes, 0xA5, video.length);
    memset(audio.mutableBytes, 0x34, audio.length);
    if (lf_set_input(instance, &input) != LF_OK ||
        lf_advance(instance, &request, &result) != LF_OK ||
        result.struct_size != sizeof(result) || result.actual_units != 1U ||
        result.video_valid != 1U || result.audio_valid != 1U ||
        result.video_format != LF_VIDEO_RGB24 ||
        result.video_width != 256U || result.video_height != 240U ||
        result.video_stride_bytes != 768U ||
        result.video_extent_bytes != videoExtent ||
        result.audio_encoding != LF_AUDIO_S16_NATIVE ||
        result.audio_rate_numerator != 48000U ||
        result.audio_rate_denominator != 1U || result.audio_channels != 1U ||
        (result.audio_produced_samples != 798U &&
         result.audio_produced_samples != 799U)) {
      goto cleanup;
    }
    const int16_t *samples = (const int16_t *)audio.bytes;
    for (size_t sample = 0U; sample < result.audio_produced_samples; ++sample) {
      if (samples[sample] != 0) goto cleanup;
    }
    for (size_t sample = result.audio_produced_samples; sample < 799U;
         ++sample) {
      if (samples[sample] != INT16_C(0x3434)) goto cleanup;
    }
    if (ordinal == 0U) {
      *firstRGB = [NSData dataWithBytes:video.bytes length:video.length];
      *firstSurface = [LFDisplayAdapter surfaceForRGB24:*firstRGB
          width:256U height:240U rowBytes:768U generation:1U];
      *firstSamples = result.audio_produced_samples;
      if (*firstRGB == nil || *firstSurface == nil) goto cleanup;
    }
    const uint8_t *rgb = video.bytes;
    BOOL neutral = YES;
    for (size_t offset = 0U; offset < video.length; offset += 3U) {
      if (rgb[offset] != UINT8_C(0xBA) ||
          rgb[offset + 1U] != UINT8_C(0x31) ||
          rgb[offset + 2U] != 0U) {
        neutral = NO;
        break;
      }
    }
    if (neutral) {
      *neutralObserved = YES;
      break;
    }
  }
  success = *neutralObserved;
cleanup:
  if (instance != NULL && lf_destroy(&instance) != LF_OK) success = NO;
  return success;
}
#endif

#endif

#if defined(LF_HOST_CORE_WAVE)
static BOOL lf_is_genesis_filename(NSString *path);

static BOOL lf_reset_reopens_content(LFHostProfileKind kind) {
  return kind == LFHostProfileKindGameGear || kind == LFHostProfileKindGenesis;
}
#endif

@interface LFHostApplicationDelegate : NSObject <NSApplicationDelegate, NSWindowDelegate, NSMenuItemValidation>
@property(nonatomic, copy, nullable) NSString *launchContentPath;
@property(nonatomic) BOOL launchGenesisSRAM;
#if defined(LF_HOST_COLECOLOCO)
@property(nonatomic, copy, nullable) NSString *launchColecoFirmwarePath;
#endif
#if defined(LF_MACOS_HOST_TESTING)
@property(nonatomic, copy) NSString *contentPath;
#if defined(LF_HOST_COLECOLOCO)
#endif
@property(nonatomic, copy) NSString *testNESFixturePath;
#if defined(LF_HOST_EXPERIMENTAL_NES)
@property(nonatomic, copy) NSString *testNESReplayPath;
#endif
@property(nonatomic, copy) NSString *testNESProfileMismatchPath;
@property(nonatomic, copy) NSArray<NSString *> *testFailurePaths;
@property(nonatomic, copy) NSString *testRetryPath;
@property(nonatomic, copy) NSString *testCGBOnlyPath;
@property(nonatomic, copy) NSString *testDMGPath;
@property(nonatomic, copy) NSString *testReplacementContentPath;
@property(nonatomic) BOOL testPanelFlow;
@property(nonatomic) BOOL testCliRetry;
@property(nonatomic) BOOL testSchedulerRetry;
@property(nonatomic) BOOL testSteadyFailure;
@property(nonatomic) BOOL testProductionView;
@property(nonatomic) BOOL testNESPlayback;
@property(nonatomic) BOOL testNESInteraction;
@property(nonatomic) BOOL testProfilePlayer;
@property(nonatomic) BOOL testCoreWaveAdmission;
@property(nonatomic, copy) NSString *testCoreWaveInvalidPath;
@property(nonatomic, copy) NSString *testCoreWaveSMSPath;
@property(nonatomic, copy) NSString *testCoreWaveGGPath;
@property(nonatomic, copy) NSString *testCoreWaveGenesisPath;
@property(nonatomic, copy) NSString *testCoreWaveScreenshotRootPath;
@property(nonatomic) BOOL testPlayerFullScreen;
@property(nonatomic) LFHostTestDMGBatteryStage testDMGBatteryStage;
@property(nonatomic, copy) NSString *testBatterySaveRootPath;
@property(nonatomic) LFHostTestDrainMode testDrainMode;
@property(nonatomic) LFHostTestDiagnosticsMode testDiagnosticsMode;
@property(nonatomic) LFHostTestScreenshotMode testScreenshotMode;
@property(nonatomic) LFHostTestVideoMode testVideoMode;
@property(nonatomic, copy) NSString *testVideoRootPath;
@property(nonatomic) NSTimeInterval testVideoDurationSeconds;
@property(nonatomic) unsigned long long testVideoSizeBytes;
@property(nonatomic, copy) NSString *testScreenshotRootPath;
@property(nonatomic, copy) NSString *testDiagnosticsRootPath;
@property(nonatomic, copy) NSString *testDefaultsSuiteName;
@property(nonatomic, copy) NSString *testPasteboardName;
@property(nonatomic, copy) NSString *testCopyOutputPath;
@property(nonatomic, copy) NSString *testSaveResponse;
@property(nonatomic, copy) NSString *testSavePath;
@property(nonatomic) BOOL testSaveFailure;
@property(nonatomic, copy) NSString *testInspectedBundlePath;
@property(nonatomic, copy) NSString *testDeleteFailureBundleName;
@property(nonatomic) NSUInteger closeAfterPresentations;
@property(nonatomic) int exitCode;
@property(nonatomic, readonly) BOOL testCloseCompleted;
#endif
- (void)startHost;
- (void)beginOpenContentAtPath:(NSString *)path;
- (void)beginOpenContentAtPath:(NSString *)path
                   genesisSRAM:(BOOL)genesisSRAM
                consumePending:(BOOL)consumePending;
- (void)beginOpenContentAtPath:(NSString *)path
                   genesisSRAM:(BOOL)genesisSRAM
                consumePending:(BOOL)consumePending
          selectionGeneration:(NSUInteger)selectionGeneration
         expectedContentDigest:(nullable NSString *)expectedContentDigest
        expectedConfigurationID:(nullable NSString *)expectedConfigurationID;
- (void)beginOpenContentAtPath:(NSString *)path
                   genesisSRAM:(BOOL)genesisSRAM
                consumePending:(BOOL)consumePending
           selectionGeneration:(NSUInteger)selectionGeneration
         expectedContentDigest:(nullable NSString *)expectedContentDigest
        expectedConfigurationID:(nullable NSString *)expectedConfigurationID
          preparedColecoBundle:(nullable NSData *)colecoBundle;
#if defined(LF_HOST_COLECOLOCO)
- (void)chooseColecoVisionFirmware:(nullable id)sender;
- (void)clearColecoVisionFirmware:(nullable id)sender;
- (void)showColecoPreflightError:(NSError *)error;
#endif
- (void)openContent:(nullable id)sender;
- (void)resetGame:(nullable id)sender;
- (void)selectGame:(nullable id)sender;
- (void)toggleGamePause:(nullable id)sender;
#if defined(LF_HOST_CORE_WAVE)
- (void)toggleGenesisSRAMForNextOpen:(nullable id)sender;
- (void)updateGenesisRouteMenu;
#endif
- (void)takeScreenshot:(nullable id)sender;
- (void)copyScreenshot:(nullable id)sender;
- (void)revealLastScreenshot:(nullable id)sender;
- (void)toggleVideoRecording:(nullable id)sender;
- (void)startVideoRecording;
- (void)stopVideoRecordingByUser:(nullable id)sender;
- (BOOL)canStartVideoRecording;
- (BOOL)canStopVideoRecording;
- (void)refreshVideoRecordingMenuState;
- (nullable NSURL *)videoDestinationDirectoryURL;
- (nullable NSString *)videoRecordingIndicatorText;
- (NSString *)videoElapsedClockString;
- (void)videoElapsedTick:(NSTimer *)timer;
- (void)handleVideoRecordingTerminalWithReason:
            (LFHostVideoRecordingStopReason)reason
                                      fileURL:(nullable NSURL *)fileURL
                                        error:(nullable NSError *)error;
- (void)publishVideoSavedStatusForFileURL:(NSURL *)fileURL
                                   reason:(LFHostVideoRecordingStopReason)reason;
- (void)presentVideoRecordingFailure:(nullable NSError *)error;
- (void)revealLastVideoRecording:(nullable id)sender;
- (void)finalizeVideoRecordingWithReason:
            (LFHostVideoRecordingStopReason)reason
                                deadline:(NSTimeInterval)deadline
                              completion:(nullable dispatch_block_t)completion;
- (nullable NSURL *)screenshotDestinationDirectoryURL;
- (void)presentScreenshotFailure:(nullable NSError *)error;
- (void)publishScreenshotSavedStatusForFileURL:(NSURL *)fileURL;
#if defined(LF_HOST_DIAGNOSTICS)
- (void)toggleDiagnostics:(nullable id)sender;
#endif
#if defined(LF_HOST_PROFILE_PAL)
- (void)showPALCapabilities:(nullable id)sender;
#endif
#if defined(LF_MACOS_HOST_TESTING)
- (BOOL)finishDrainTest;
- (void)startCoreWaveAdmissionJourney;
- (void)coreWaveAdmissionTick:(NSTimer *)timer;
- (void)finishCoreWaveAdmission:(BOOL)success;
- (void)failCoreWaveAdmission:(NSString *)reason;
- (void)restoreCoreWaveTestForegroundIfOwned;
- (BOOL)verifyCoreWavePresentationForSession:(LFHostSession *)session
                                      frame:(LFHostFrame *)frame;
- (void)blockGuestCallForDrainTest;
- (void)requestTestDrain:(NSTimer *)timer;
- (void)releaseTestGuestBarrier:(NSTimer *)timer;
#endif
- (void)requestDrainWithCompletion:(dispatch_block_t)completion;
#if defined(LF_MACOS_HOST_TESTING)
- (void)pressMappedKeyForReplacementDrainTest;
- (void)beginReplacementForDrainTest;
- (BOOL)verifyProductionViewFrame:(LFHostFrame *)frame;
- (BOOL)verifyNESPresentationForTest;
- (void)failProductionViewCheck;
- (void)waitForAudioPlaybackThenClose;
- (void)pollAudioPlaybackBeforeClose;
- (void)configureTestPanelResponseQueue;
- (void)provideTestPanelResponseForPanel:(NSOpenPanel *)panel;
- (BOOL)verifyApplicationQuitMenuForTest;
- (BOOL)verifyGameResetMenuForTest;
- (BOOL)verifyGamePauseMenuForTest;
- (BOOL)verifyGameSelectMenuForTest;
- (void)startScreenshotTestDriver;
- (void)screenshotTestTick:(NSTimer *)timer;
- (void)finishScreenshotTestWithSuccess:(BOOL)success;
- (void)setScreenshotRevealRecorderForTesting:
    (nullable void (^)(NSString *path))recorder;
- (void)startVideoTestDriver;
- (void)videoTestTick:(NSTimer *)timer;
- (void)finishVideoTestWithSuccess:(BOOL)success;
- (void)finishVideoQuitTest;
- (void)setVideoRevealRecorderForTesting:
    (nullable void (^)(NSString *path))recorder;
#if defined(LF_HOST_DIAGNOSTICS)
- (void)startDiagnosticsTestDriver;
- (void)diagnosticsTestTick:(NSTimer *)timer;
- (void)finishDiagnosticsTestWithSuccess:(BOOL)success;
- (NSString *)diagnosticsMenuTitleForTest;
- (BOOL)diagnosticsMenuValidatedForTest;
- (NSString *)diagnosticsFooterAccessibilityLabelForTest;
- (void)setDiagnosticsRevealRecorderForTesting:
    (nullable void (^)(NSString *path))recorder;
- (NSString *)lastAccessibilityAnnouncementForTest;
- (NSUInteger)accessibilityAnnouncementCountForTest;
- (NSAccessibilityPriorityLevel)lastAccessibilityAnnouncementPriorityForTest;
- (NSDictionary *)diagnosticsManifestAtURL:(nullable NSURL *)url;
- (BOOL)diagnosticsBundleIsCompleteAtURL:(nullable NSURL *)url
                          expectedStatus:(NSString *)status;
- (BOOL)diagnosticsBundleIsInterruptedAtURL:(nullable NSURL *)url;
#endif
- (BOOL)verifyProfilePresentationForTest;
- (void)continueSelectMenuTestWhilePaused:(LFHostSession *)session;
- (void)continueFullScreenTestAfterFrame:(LFHostFrame *)frame;
- (void)pollFullScreenProgress:(NSTimer *)timer;
- (BOOL)verifyFullScreenSessionIdentity;
#if defined(LF_HOST_PROFILE_PAL)
- (BOOL)verifyPALCapabilitiesMenuForTest;
- (NSString *)palCapabilitiesHelpText;
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
- (void)completeNESReplayIfReadyForSession:(LFHostSession *)session;
- (BOOL)publishNESReplayCaptureStatus:(NSString *)captureStatus
                           forSession:(LFHostSession *)session;
#endif
#endif
- (BOOL)canOpenContent;
- (BOOL)canOperateGame;
- (BOOL)canTakeScreenshot;
- (BOOL)canResetGame;
- (BOOL)canSelectGame;
- (BOOL)canPauseGame;
#if defined(LF_HOST_DIAGNOSTICS)
- (BOOL)canStartDiagnostics;
- (BOOL)canStopDiagnostics;
- (void)startDiagnosticsCapture;
- (void)stopDiagnosticsByUser;
- (void)finalizeDiagnosticsWithReason:(LFHostDiagnosticsStopReason)reason
                               status:(NSString *)status
                             announce:(BOOL)announce
                               reveal:(BOOL)reveal
                        clearObserver:(BOOL)clearObserver;
- (void)diagnosticsDidReachStopReason:(LFHostDiagnosticsStopReason)reason;
- (void)diagnosticsObserverEvent:(LFHostSessionEvent)event
                           frame:(nullable LFHostFrame *)frame
                    audioSamples:(nullable NSData *)audioSamples
           audioCapacitySamples:(NSUInteger)audioCapacitySamples
                    inputButtons:(uint32_t)inputButtons;
- (void)diagnosticsCaptureAppFrameIfNeeded:(LFHostFrame *)frame;
- (void)diagnosticsAppendEventType:(NSString *)type
                      guestAdvance:(nullable NSNumber *)guestAdvanceID
                        guestFrame:(nullable NSNumber *)guestFrameSequence
                      hostCallback:(nullable NSNumber *)hostCallbackID;
- (void)diagnosticsAppendEventType:(NSString *)type
                      guestAdvance:(nullable NSNumber *)guestAdvanceID
                        guestFrame:(nullable NSNumber *)guestFrameSequence
                      hostCallback:(nullable NSNumber *)hostCallbackID
                       monotonicNS:(uint64_t)monotonicNS;
- (nullable NSURL *)diagnosticsRootURLCreatingIfNeeded:
    (NSError *_Nullable *_Nullable)error;
- (void)refreshDiagnosticsFooter;
- (BOOL)revealDiagnosticsBundleURL:(nullable NSURL *)bundleURL;
- (void)presentDiagnosticsAlert:(LFDiagnosticsAlertKind)kind;
- (nullable NSURL *)diagnosticsRootURLForScanning;
- (NSArray<NSURL *> *)incompleteDiagnosticsBundlesAtRoot:(nullable NSURL *)rootURL;
- (void)detectIncompleteDiagnosticsEvidence;
- (void)presentNextIncompleteDiagnosticsOffer;
- (void)presentIncompleteDiagnosticsAlertForBundleURL:(NSURL *)bundleURL;
- (void)inspectIncompleteDiagnostics:(nullable id)sender;
- (void)refreshIncompleteDiagnosticsMenu;
- (nonnull NSUserDefaults *)diagnosticsOfferDefaults;
- (BOOL)incompleteBundleWasOffered:(NSString *)bundleName;
- (void)markIncompleteBundleOffered:(NSString *)bundleName;
#if defined(LF_MACOS_HOST_TESTING)
- (nullable NSString *)incompleteDiagnosticsMenuTitleForTest;
- (BOOL)incompleteDiagnosticsMenuValidatedForTest;
#endif
- (BOOL)lf_isFailureDiagnosticsMode;
- (void)lf_resetFailureWitness;
- (void)lf_appendFailureEventType:(NSString *)type;
- (void)lf_installFailureWitnessForSession:(LFHostSession *)session;
- (void)lf_clearFailureWitnessObserver;
- (void)recordOpenFailure:(NSError *)error;
- (nullable NSURL *)supportReportTextURL;
- (BOOL)performSupportReportCopy;
- (void)copySupportReport:(nullable id)sender;
- (BOOL)supportReportPairIsReadable;
- (void)saveSupportReport:(nullable id)sender;
- (void)deleteAllLocalDiagnostics:(nullable id)sender;
- (void)disarmDeleteAll;
- (BOOL)hasAnyDiagnosticsBundle;
- (NSString *)deleteResultAnnouncementForResult:
    (NSDictionary<NSString *, id> *)result;
- (void)presentSavePanel;
- (void)completeSavePanel:(NSSavePanel *)panel
                 response:(NSModalResponse)response
                folderURL:(nullable NSURL *)folderURL;
- (NSURL *)defaultSaveParentDirectory;
- (NSString *)saveFolderDisplayName:(NSURL *)folderURL;
#if defined(LF_MACOS_HOST_TESTING)
- (void)provideTestSavePanelResponseForPanel:(NSSavePanel *)panel;
- (NSUInteger)savePanelPresentationCountForTest;
#endif
#endif
- (BOOL)validateMenuItem:(NSMenuItem *)menuItem;
- (void)postAccessibilityAnnouncement:(NSString *)announcement
                              priority:(NSAccessibilityPriorityLevel)priority;
- (BOOL)publishContentFeedback:(LFHostContentFeedbackState)state
                     generation:(uint64_t)generation
                       basename:(nullable NSString *)basename
                    announcement:(BOOL)announcement;
- (BOOL)handlePresentedFrame:(LFHostFrame *)frame
                     session:(LFHostSession *)session
                     attempt:(uint64_t)attempt;
- (void)applyPresentationForSession:(LFHostSession *)session;
#if defined(LF_MACOS_HOST_TESTING)
- (BOOL)verifyOpenActionForTest:(NSString *)stage
                     enabled:(BOOL)enabled
             pressKeyEquivalent:(BOOL)pressKeyEquivalent
                  activePanel:(nullable NSOpenPanel *)activePanel;
#endif
- (NSString *)audioFooterTextForMutedState:(BOOL)muted;
- (NSString *)audioFooterTextByInsertingSegment:(NSString *)segment
                                          muted:(BOOL)muted;
- (CGFloat)maximumAudioFooterWidth;
- (CGFloat)minimumMuteButtonWidth;
- (CGFloat)minimumScreenshotRevealButtonWidth;
- (void)updateMinimumWindowWidthForCurrentPresentation;
- (void)updateAudioMuteControl;
- (void)toggleAudioMute:(nullable id)sender;
#if defined(LF_MACOS_HOST_TESTING)
- (BOOL)verifyAudioMuteControlStateForTest:(BOOL)muted
                                      stage:(NSString *)stage;
- (void)verifyAudioMuteAfterReadyForTest;
- (BOOL)verifyMinimumWindowGeometryForTest;
#endif
- (void)handleSchedulerStart:(BOOL)success
                       error:(nullable NSError *)error
                     session:(LFHostSession *)session
                  generation:(uint64_t)generation
                     attempt:(uint64_t)attempt;
- (void)handlePlaybackEnd:(NSError *)error
                  session:(LFHostSession *)session
               generation:(uint64_t)generation
                  attempt:(uint64_t)attempt;
- (void)updateFullScreenMenuTitle;
- (void)presentBatterySaveOutcome:(LFHostBatterySaveOutcome)outcome;
#if defined(LF_MACOS_HOST_TESTING)
- (void)beginDMGBatteryCheckpointReadForSession:(LFHostSession *)session;
- (void)failDMGBatteryRestartTest:(NSString *)reason;
#endif
@end

#if defined(LF_HOST_DIAGNOSTICS)
/* Read-only incomplete-bundle scan helpers. Every check is fail-closed: a
   directory entry that is a symlink, a foreign file, or not private is simply
   skipped, and the scan never creates or mutates anything under the root. */
static const NSUInteger kLFIncompleteScanMaxEntries = 100U;
static const off_t kLFIncompleteScanManifestMaxBytes = 512 * 1024;
static const NSUInteger kLFIncompleteOfferMaxPerLaunch = 10U;

static BOOL lf_incomplete_private_entry(NSString *path, BOOL requireDirectory) {
  struct stat info = {0};
  if (lstat(path.fileSystemRepresentation, &info) != 0) {
    return NO;
  }
  if (S_ISLNK(info.st_mode) || info.st_uid != getuid() ||
      (info.st_mode & (mode_t)077) != 0) {
    return NO;
  }
  return requireDirectory ? S_ISDIR(info.st_mode) : S_ISREG(info.st_mode);
}

static NSData *lf_incomplete_read_bounded_manifest(NSString *path) {
  int descriptor = open(path.fileSystemRepresentation,
                        O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
  if (descriptor < 0) {
    return nil;
  }
  NSMutableData *data = nil;
  struct stat info = {0};
  if (fstat(descriptor, &info) == 0 && S_ISREG(info.st_mode) &&
      info.st_uid == getuid() && (info.st_mode & (mode_t)077) == 0 &&
      info.st_size > 0 && info.st_size <= kLFIncompleteScanManifestMaxBytes) {
    data = [NSMutableData dataWithLength:(NSUInteger)info.st_size];
    NSUInteger offset = 0U;
    while (offset < data.length) {
      const ssize_t count =
          read(descriptor, (uint8_t *)data.mutableBytes + offset,
               data.length - offset);
      if (count <= 0) {
        data = nil;
        break;
      }
      offset += (NSUInteger)count;
    }
  }
  (void)close(descriptor);
  return data;
}
#endif

#if defined(LF_HOST_DIAGNOSTICS)
/* Support-report copy source checks (T-17-05): open report.txt without
   following a symlink, then require a regular current-user file with no group
   or other permission bits within the 512 KiB report bound. Returns an open
   read-only descriptor, or -1. The caller closes it. */
static const off_t kLFSupportReportMaxBytes = (off_t)(512 * 1024);

static int lf_support_report_open_private(const char *path,
                                          struct stat *info) {
  int descriptor = open(path, O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
  if (descriptor < 0) {
    return -1;
  }
  struct stat local = {0};
  if (fstat(descriptor, &local) != 0 || !S_ISREG(local.st_mode) ||
      local.st_uid != getuid() || (local.st_mode & (mode_t)077) != 0 ||
      local.st_size < 0 || local.st_size > kLFSupportReportMaxBytes) {
    (void)close(descriptor);
    return -1;
  }
  if (info != NULL) {
    *info = local;
  }
  return descriptor;
}
#endif

#if defined(LF_HOST_DIAGNOSTICS) && defined(LF_MACOS_HOST_TESTING)
static NSString *lf_support_report_sha256(NSData *bytes) {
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
#endif

@implementation LFHostApplicationDelegate {
  NSWindow *_window;
  LFHostView *_gameView;
  NSTextField *_statusLabel;
  NSButton *_muteButton;
  NSButton *_openButton;
  NSOpenPanel *_openPanel;
#if defined(LF_HOST_COLECOLOCO)
  NSOpenPanel *_colecoFirmwarePanel;
  NSMenuItem *_chooseColecoFirmwareMenuItem;
  NSMenuItem *_clearColecoFirmwareMenuItem;
  NSData *_colecoFirmwareBytes;
#endif
  NSAlert *_errorAlert;
  NSMenu *_fileMenu;
  NSMenu *_gameMenu;
  NSMenu *_viewMenu;
  NSMenuItem *_openMenuItem;
  NSMenuItem *_resetMenuItem;
  NSMenuItem *_selectMenuItem;
  NSMenuItem *_pauseMenuItem;
  NSMenuItem *_fullScreenMenuItem;
#if defined(LF_HOST_CORE_WAVE)
  NSMenuItem *_genesisSRAMMenuItem;
  NSMenuItem *_activeGenesisRouteMenuItem;
  BOOL _genesisSRAMPending;
  NSUInteger _genesisSRAMSelectionGeneration;
  NSString *_restartContentPath;
#endif
#if defined(LF_HOST_DIAGNOSTICS)
  NSMenuItem *_diagnosticsMenuItem;
  LFHostDiagnostics *_diagnostics;
  LFHostAppDiagnosticsObserver _diagnosticsObserverBlock;
  BOOL _diagnosticsActive;
  BOOL _diagnosticsRecording;
  uint64_t _diagnosticsStartMonotonicNS;
  NSUInteger _diagnosticsNextCheckpoint;
  NSUInteger _diagnosticsAdvanceOrdinal;
  NSUInteger _diagnosticsHostCallbackSequence;
  NSUInteger _diagnosticsEventSequence;
  uint64_t _diagnosticsLastEventMonotonicNS;
  NSURL *_diagnosticsLastBundleURL;
  BOOL _diagnosticsLastFinalizeSucceeded;
  void (^_diagnosticsRevealRecorder)(NSString *path);
  BOOL _hasPendingDiagnosticsAlert;
  LFDiagnosticsAlertKind _pendingDiagnosticsAlertKind;
#if defined(LF_MACOS_HOST_TESTING)
  /* Suppress alert presentation during a deliberately failed start so the
     journey can keep driving the app without a modal sheet. */
  BOOL _testSuppressDiagnosticsAlerts;
#endif
  /* Session-independent open-failure witness: a bounded last-N event ring per
     open attempt and the bundle the last failed open produced. */
  NSMutableArray<NSDictionary<NSString *, id> *> *_failureEventRing;
  NSUInteger _failureEventSequence;
  NSURL *_lastOpenFailureBundleURL;
  /* The support report copy source: the bundle of the last successful
     finalize in this process (capture or failure). Nil until then, which is
     what disables the Copy Support Report menu item. */
  NSURL *_lastSupportReportBundleURL;
  /* Retention protection: the bundle the user most recently revealed or is
     inspecting. Pruning never removes it. */
  NSURL *_inspectedDiagnosticsBundleURL;
  NSArray<NSString *> *_failureRecordedEventTypes;
  /* Abnormal-exit recovery: a read-only scan of the diagnostics root, a
     preference-backed one-offer-per-bundle queue, and a menu item that stays
     enabled while incomplete evidence exists. */
  NSArray<NSURL *> *_incompleteDiagnosticsBundleURLs;
  NSMutableArray<NSURL *> *_incompleteDiagnosticsOfferQueue;
  NSMenuItem *_incompleteDiagnosticsMenuItem;
  NSMenuItem *_copyMenuItem;
  NSMenuItem *_saveMenuItem;
  NSMenuItem *_deleteAllMenuItem;
  BOOL _deleteAllArmed;
  NSSavePanel *_savePanel;
  NSURL *_saveSourceBundleURL;
  NSAlert *_incompleteEvidenceAlert;
  NSUserDefaults *_diagnosticsOfferDefaults;
  BOOL _incompleteDiagnosticsDetectFinished;
  BOOL _incompleteDiagnosticsAlertPresented;
  BOOL _incompleteDiagnosticsRevealRecorded;
#if defined(LF_MACOS_HOST_TESTING)
  NSString *_testSaveResponse;
  NSString *_testSavePath;
  BOOL _testSaveFailure;
  NSUInteger _testSavePanelPresentations;
  NSURL *_testSaveURLForPanelCompletion;
  BOOL _testPruneRecorded;
  NSUInteger _testPruneAnnouncementDelta;
  BOOL _testPruneFooterChanged;
  NSUInteger _testRevealRecorderCount;
  NSUInteger _testDeleteRevealDelta;
#endif
#endif
#if defined(LF_HOST_PROFILE_PAL)
  NSMenuItem *_palCapabilitiesMenuItem;
#endif
  LFHostSession *_session;
  LFHostSession *_retiringSession;
  NSString *_batterySaveWarningText;
  NSUInteger _batterySaveWarningGeneration;
  LFInputState *_inputState;
  BOOL _closeRequested;
  BOOL _closeReady;
  BOOL _printedSuccess;
  BOOL _didStart;
  BOOL _opening;
  BOOL _audioMuted;
  BOOL _steadyUpdatesStarted;
  BOOL _steadyUpdatesRunning;
  BOOL _sessionPaused;
  LFHostProfileKind _presentationProfileKind;
  BOOL _pauseRequestPending;
  LFHostCapture *_capture;
  LFHostFrame *_latestPresentedFrame;
  NSString *_transientStatusText;
  NSUInteger _transientStatusGeneration;
  NSURL *_lastScreenshotFileURL;
  NSButton *_screenshotRevealButton;
  LFHostContentFeedbackState _contentFeedbackState;
  uint64_t _contentAttempt;
  uint64_t _readyAttempt;
  uint64_t _readyGeneration;
  NSString *_contentBasename;
  /* Bounded video recording: one recorder per start/stop cycle, a live
     media-time footer segment, and a single terminal delivery path. */
  NSMenuItem *_videoMenuItem;
  LFHostVideoRecorder *_videoRecorder;
#if defined(LF_HOST_DIAGNOSTICS)
  LFHostAppDiagnosticsObserver _videoObserverBlock;
#endif
  BOOL _videoRecordingStarting;
  BOOL _videoRecordingActive;
  BOOL _videoRecordingPaused;
  BOOL _videoRecordingFinalizing;
  BOOL _videoRecordingTerminalClaimed;
  BOOL _videoFinalizeSilent;
  BOOL _recordingOpenPending;
  NSURL *_lastVideoFileURL;
  NSTimer *_videoElapsedTimer;
  void (^_videoRevealRecorder)(NSString *path);
  uint64_t _videoInputSampledCount;
  uint64_t _videoAudioSubmittedCount;
  NSTimeInterval _videoDurationLimitSeconds;
  uint64_t _videoSizeLimitBytes;
  NSError *_videoLastTerminalError;
  NSURL *_videoLastTerminalFileURL;
  NSError *_videoReplacementFinalizeError;
  /* An accepted selection is waiting for the recording to finalize. */
  BOOL _videoReplacementFinalizePending;
#if defined(LF_MACOS_HOST_TESTING)
  BOOL _videoTestSavingRevealHidden;
  BOOL _videoTestSavingSurvived;
#endif
  LFHostTransientStatusKind _transientStatusKind;
#if defined(LF_MACOS_HOST_TESTING)
  BOOL _testCloseCompleted;
  NSString *_diagnosticsTestModeName;
  NSTimer *_diagnosticsTestTimer;
  NSUInteger _diagnosticsTestPhase;
  uint64_t _diagnosticsTestPhaseStartNS;
  BOOL _diagnosticsTestFinished;
  BOOL _diagnosticsTestSawAlert;
  BOOL _diagnosticsTestRevealRecorded;
  NSString *_diagnosticsTestRevealedPath;
  NSURL *_diagnosticsTestFirstBundleURL;
  NSUInteger _diagnosticsTestAnnouncementBaseline;
  BOOL _diagnosticsTestSaveDisabledChecked;
  CGFloat _diagnosticsTestFooterWidthBefore;
  CGFloat _diagnosticsTestMinimumWidthBefore;
  BOOL _diagnosticsRevealFailureForTesting;
  NSString *_screenshotTestModeName;
  NSTimer *_screenshotTestTimer;
  NSUInteger _screenshotTestPhase;
  uint64_t _screenshotTestPhaseStartNS;
  BOOL _screenshotTestFinished;
  BOOL _screenshotTestFlowFailed;
  BOOL _screenshotTestRevealRecorded;
  NSString *_screenshotTestRevealedPath;
  BOOL _screenshotTestDisabledPassed;
  NSUInteger _screenshotTestAnnouncementBaseline;
  NSUInteger _screenshotTestFileCountBefore;
  NSUInteger _screenshotTestCopyBytes;
  uint64_t _screenshotTestSequenceBefore;
  LFDisplaySurface *_screenshotTestExpectedSurface;
  NSArray<NSString *> *_screenshotTestNamesBefore;
  void (^_screenshotRevealRecorder)(NSString *path);
  NSTimeInterval _screenshotStatusClearDuration;
  NSString *_videoTestModeName;
  NSTimer *_videoTestTimer;
  NSUInteger _videoTestPhase;
  uint64_t _videoTestPhaseStartNS;
  BOOL _videoTestFinished;
  BOOL _videoTestFlowFailed;
  BOOL _videoTestStartRecordedPending;
  BOOL _videoTestRevealRecorded;
  NSUInteger _videoTestRevealCount;
  NSUInteger _videoTestAnnouncementBaseline;
  NSUInteger _videoTestFileCountBefore;
  uint64_t _videoTestSequenceBefore;
  uint64_t _videoTestElapsedBefore;
  NSUInteger _videoTestTickCount;
  uint64_t _videoTestInputSampledBefore;
  uint64_t _videoTestAudioSubmittedBefore;
  NSUInteger _videoTestRepeatedStopCount;
  NSString *_videoTestFirstBasename;
  BOOL _videoTestSupersededPublished;
  NSTimeInterval _videoStatusClearDuration;
  BOOL _testCancelWasIdle;
  BOOL _testFlowFailed;
  BOOL _productionViewCheckFinished;
  BOOL _productionViewFailureStarted;
  BOOL _productionInputSampled;
  BOOL _productionInputSeedSeen;
  BOOL _testNESAudioFrameValid;
#if defined(LF_HOST_EXPERIMENTAL_NES)
  NSDictionary *_testNESReplayContext;
  NSDictionary *_testNESReplayScenario;
  NSMutableArray<NSDictionary *> *_testNESReplayCheckpoints;
  NSMutableArray<NSDictionary *> *_testNESReplayEvents;
  NSMutableArray<NSDictionary *> *_testNESReplayFrames;
  NSDictionary *_testNESReplayObservations;
  NSString *_testNESReplayCaptureDirectory;
  NSString *_testNESReplayProfileID;
  NSString *_testNESReplayCoreBuildID;
  LFHostSession *_testNESReplaySession;
  NSUInteger _testNESReplayAdvanceOrdinal;
  NSUInteger _testNESReplayEventStage;
  NSUInteger _testNESReplayEventSequence;
  NSUInteger _testNESReplayHostCallbackSequence;
  uint32_t _testNESReplayExpectedButtons;
  uint64_t _testNESReplayGeneration;
  BOOL _testNESReplayFailed;
  BOOL _testNESReplayCompleted;
  BOOL _testNESReplayGuestCompleted;
  BOOL _testNESReplayCapturePublished;
#endif
  BOOL _testNESNeutralFrameObserved;
  BOOL _testNESOraclePassed;
  BOOL _testNESInitialCancelCompleted;
  BOOL _testNESReplacementCancelStarted;
  BOOL _testNESReplacementCancelCompleted;
  BOOL _testNESReplacementCancelPassed;
  BOOL _testNESReplacementNativeCancelObserved;
  BOOL _testNESReplacementHeldInputSet;
  BOOL _testNESReplacementInputReleased;
  BOOL _testNESFixtureSelectionReleasedSheet;
  BOOL _testNESFixtureSelectionLifecycleChecked;
  NSUInteger _testNESNativeCancelAttempt;
  NSUInteger _testNESNativeCancelCompletedAttempt;
  NSURL *_testSelectedURLForPanelCompletion;
  BOOL _testNESRetrySelected;
  NSUInteger _testNESFailureIndex;
  NSUInteger _testNESActiveFailureIndex;
  NSUInteger _testNESErrorsVerified;
  LFAudioOutput *_testNESPreviousAudioOutput;
  NSUInteger _testNESOpenedSessions;
  uint64_t _testNESCountedGeneration;
  uint64_t _testNESReplacementGeneration;
  uint64_t _testNESReplacementSequence;
  LFHostSession *_testNESReplacementSession;
  BOOL _audioPlaybackWaitScheduled;
  dispatch_time_t _audioPlaybackWaitDeadline;
  BOOL _testFailOutputAllocationOnNextOpen;
  BOOL _testCliRetryPanelShown;
  BOOL _testSchedulerRetryPanelShown;
  BOOL _testSchedulerFaultApplied;
  NSUInteger _testSchedulerErrorsShown;
  NSUInteger _testSchedulerRetryReadyCount;
  BOOL _testSteadyFailureAlertVerified;
  BOOL _testSteadyFailureRetryVerified;
  NSUInteger _testFeedbackTransitions;
  NSUInteger _testAccessibilityAnnouncements;
  NSString *_testLastAccessibilityAnnouncement;
  NSAccessibilityPriorityLevel _testLastAccessibilityAnnouncementPriority;
  NSUInteger _testReadyTransitions;
  NSUInteger _testOpenActionInvocations;
  NSUInteger _testOpenPanelRequests;
  LFHostSession *_testStaleSession;
  LFHostFrame *_testStaleFrame;
  uint64_t _testStaleAttempt;
  uint64_t _testStaleGeneration;
  LFHostSession *_testSchedulerFailedSession;
  NSError *_testSchedulerError;
  uint64_t _testSchedulerAttempt;
  uint64_t _testSchedulerGeneration;
  BOOL _testDrainBarrierScheduled;
  BOOL _testDrainRequestReturned;
  BOOL _testDrainMainSentinel;
  BOOL _testDrainKeyConsumed;
  BOOL _testDrainResizeHandled;
  BOOL _testDrainBarrierTimedOut;
  BOOL _testDrainCompletionSeen;
  BOOL _testDrainErrorSuppressed;
  BOOL _testDrainOpenUnavailable;
  BOOL _testDrainWindowClosed;
  BOOL _testDrainApplicationWillTerminate;
  BOOL _testReplacementGapObserved;
  BOOL _testReplacementCloseDeferred;
  BOOL _testReplacementInputSampled;
  BOOL _testReplacementAudioConfigured;
  BOOL _testReplacementAudioQuiescent;
  BOOL _testDrainTerminationDeferred;
  uint32_t _testReplacementExpectedMask;
  uint32_t _testReplacementSampledMask;
  NSUInteger _testReplacementSampleOrder;
  NSUInteger _testDrainTerminationReplyCount;
  NSUInteger _testDrainTerminationReplyOrder;
  NSUInteger _testDMGBatteryEventOrder;
  NSUInteger _testDMGBatteryImportOrder;
  NSUInteger _testDMGBatteryFirstAdvanceOrder;
  NSUInteger _testDMGBatteryExportOrder;
  NSUInteger _testDMGBatteryDestroyOrder;
  NSUInteger _testDMGBatteryOutcomeCount;
  NSUInteger _testDMGBatteryCheckpoint;
  BOOL _testDMGBatteryReadPending;
  BOOL _testDMGBatteryClosing;
#endif
  BOOL _drainInitiated;
  BOOL _terminationReplyPending;
  NSMutableArray<dispatch_block_t> *_drainCompletions;
  uint64_t _activeGeneration;
#if defined(LF_MACOS_HOST_TESTING)
  BOOL _testAudioMutePreferenceArmed;
  dispatch_semaphore_t _testDrainRelease;
  NSUInteger _testDrainEventOrder;
  NSUInteger _testDrainAdvanceStartedOrder;
  NSUInteger _testDrainInputSampledOrder;
  NSUInteger _testDrainCoreAdvanceStartedOrder;
  NSUInteger _testDrainAdvanceFinishedOrder;
  NSUInteger _testDrainLoadStartedOrder;
  NSUInteger _testDrainLoadFinishedOrder;
  NSUInteger _testDrainContentReleasedOrder;
  NSUInteger _testDrainDestroyOrder;
  NSUInteger _testDrainBuffersReleasedOrder;
  NSUInteger _testDrainCompletionOrder;
  NSUInteger _testDrainAdvanceFinishedCount;
  NSUInteger _testDrainLoadStartedCount;
  NSUInteger _testDrainLoadFinishedCount;
  NSUInteger _testDrainContentReleasedCount;
  NSUInteger _testDrainDestroyCount;
  NSUInteger _testDrainBuffersReleasedCount;
  NSUInteger _testPanelStep;
  NSUInteger _testPanelCancels;
  LFHostSession *_testProfileReplacementSession;
  uint64_t _testProfileReplacementGeneration;
  uint64_t _testProfileReplacementSequence;
  NSUInteger _testProfileOpenPanels;
  NSUInteger _testProfileErrors;
  NSUInteger _testProfileReadyCount;
  BOOL _testProfileReplacementStarted;
  BOOL _testProfileReplacementCancelPassed;
  BOOL _testProfileA78ToDMGStarted;
  BOOL _testProfileFinalDMGReady;
  LFHostSession *_testFullScreenSession;
  LFHostProfileKind _testFullScreenProfileKind;
  uint64_t _testFullScreenGeneration;
  uint64_t _testFullScreenSequence;
  NSUInteger _testFullScreenCreated;
  NSUInteger _testFullScreenLoads;
  NSUInteger _testFullScreenDestroyed;
  NSUInteger _testFullScreenResetSamples;
  NSUInteger _testFullScreenPhase;
  NSUInteger _testFullScreenPolls;
  BOOL _testFullScreenActivationScheduled;
  uint64_t _testLastGuestSequence;
  BOOL _testFullScreenMuted;
  BOOL _testFullScreenFailed;
  NSMutableArray<NSDictionary<NSString *, id> *> *_testPanelResponses;
  BOOL _testReplacementCancelStarted;
  BOOL _testReplacementCancelCompleted;
  BOOL _testReplacementCancelPassed;
  LFHostSession *_testReplacementSession;
  uint64_t _testReplacementGeneration;
  NSUInteger _testReplacementAdvanceCount;
  BOOL _testSelectJourneyStarted;
  BOOL _testSelectAssertedAdvance;
  BOOL _testSelectReleasedAdvance;
  BOOL _testSelectPauseRequested;
  BOOL _testSelectPauseValidated;
  BOOL _testSelectResumeRequested;
  BOOL _testSelectAwaitingPostResumeRelease;
  BOOL _testSelectPostResumeRelease;
  BOOL _testSelectJourneyComplete;
  NSUInteger _testSelections;
  NSUInteger _testErrorsShown;
  NSUInteger _testErrorsDismissed;
  NSUInteger _testReaderFailures;
  NSUInteger _testLoadFailures;
  NSUInteger _testOutputAllocationFailures;
  NSUInteger _testInstancesCreated;
  NSUInteger _testLoadsStarted;
  NSUInteger _testLoadsFinished;
  NSUInteger _testLoadsAccepted;
  NSUInteger _testBuffersAllocated;
  NSUInteger _testContentReleased;
  NSUInteger _testInstancesDestroyed;
  NSUInteger _testAdvancesStarted;
  NSTimer *_testCoreWaveTimer;
  NSUInteger _testCoreWaveStep;
  NSUInteger _testCoreWaveActionStep;
  NSUInteger _testCoreWaveSystemIndex;
  NSUInteger _testCoreWaveOpenPanelRequests;
  NSUInteger _testCoreWaveSelections;
  NSUInteger _testCoreWaveCancels;
  NSUInteger _testCoreWaveCaptureCount;
  NSUInteger _testCoreWaveResetCount;
  NSUInteger _testCoreWaveResetPulseSamples;
  NSUInteger _testCoreWaveInputSampleCount;
  NSUInteger _testCoreWaveInputReleaseCount;
  NSUInteger _testCoreWavePauseAdvanceBaseline;
  uint64_t _testCoreWaveDeadlineNS;
  uint64_t _testCoreWaveFocusDeadlineNS;
  uint64_t _testCoreWavePreviousSelectionGeneration;
  uint64_t _testCoreWaveResetGeneration;
  NSUInteger _testCoreWaveResetAdvanceBaseline;
  uint64_t _testCoreWavePauseStableSinceNS;
  uint32_t _testCoreWaveExpectedInput;
  uint32_t _testCoreWaveObservedInput;
  BOOL _testCoreWaveInputObserved;
  BOOL _testCoreWaveReleaseObserved;
  BOOL _testCoreWaveFocusPassed;
  BOOL _testCoreWavePausePassed;
  BOOL _testCoreWaveInvalidAlertPassed;
  BOOL _testCoreWaveReplacementCancelPassed;
  BOOL _testCoreWaveAwaitingReplacementCancel;
  BOOL _testCoreWaveAwaitingResetPulse;
  BOOL _testCoreWaveCaptureRequested;
  BOOL _testCoreWaveActivationAttempted;
  BOOL _testCoreWavePreviousAppRestored;
  BOOL _testCoreWaveKeyWindowRequested;
  BOOL _testCoreWaveForegroundLaunch;
  BOOL _testCoreWaveAudioFrameValid;
  BOOL _testCoreWaveGenesisLinearVerified;
  BOOL _testCoreWaveGenesisSRAMVerified;
  BOOL _testCoreWaveGenesisSRAMFinalStatePassed;
  NSPanel *_testCoreWaveFocusPanel;
  LFHostSession *_testCoreWaveResetSession;
  NSString *_testCoreWaveResetContentDigest;
  NSString *_testCoreWaveResetConfigurationID;
  NSRunningApplication *_testCoreWavePreviousFrontmostApplication;
  NSUInteger _testOpenCreateCountBefore;
  NSUInteger _testOpenLoadCountBefore;
  NSUInteger _testOpenLoadFinishCountBefore;
  NSUInteger _testOpenLoadAcceptedCountBefore;
  NSUInteger _testOpenBufferCountBefore;
  NSUInteger _testOpenDestroyCountBefore;
#endif
}
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
- (BOOL)publishNESReplayCaptureStatus:(NSString *)captureStatus
                           forSession:(LFHostSession *)session {
  @synchronized(self) {
    if (self->_testNESReplayCapturePublished) {
      return YES;
    }
    if ((![captureStatus isEqualToString:@"complete"] &&
         ![captureStatus isEqualToString:@"incomplete"]) ||
        session == nil || session != self->_session ||
        session != self->_testNESReplaySession ||
        self->_testNESReplayCaptureDirectory.length == 0U ||
        self->_testNESReplayEvents.count == 0U ||
        self->_testNESReplayEvents.count > 2048U ||
        self->_testNESReplayFrames.count > 6U ||
        ([captureStatus isEqualToString:@"complete"] &&
         (self->_testNESReplayFrames.count != 6U ||
          self->_testNESReplayFailed || !self->_testNESReplayGuestCompleted))) {
      return NO;
    }
    NSArray<NSDictionary *> *events = [self->_testNESReplayEvents copy];
    NSArray<NSDictionary *> *frames = [self->_testNESReplayFrames copy];
    const uint64_t firstNS = [events.firstObject[@"monotonic_ns"]
        unsignedLongLongValue];
    const uint64_t lastNS = [events.lastObject[@"monotonic_ns"]
        unsignedLongLongValue];
    const uint64_t durationLimitNS = UINT64_C(15000000000);
    if (firstNS == 0U || lastNS < firstNS) {
      return NO;
    }
    if (lastNS - firstNS > durationLimitNS) {
      if ([captureStatus isEqualToString:@"complete"]) {
        return NO;
      }
      NSMutableArray<NSDictionary *> *boundedEvents =
          [NSMutableArray arrayWithCapacity:events.count];
      for (NSDictionary *event in events) {
        const uint64_t eventNS = [event[@"monotonic_ns"] unsignedLongLongValue];
        if (eventNS < firstNS) {
          return NO;
        }
        if (eventNS - firstNS > durationLimitNS) {
          break;
        }
        [boundedEvents addObject:event];
      }
      if (boundedEvents.count == 0U) {
        return NO;
      }
      NSMutableSet<NSString *> *linkedFrames = [NSMutableSet set];
      for (NSDictionary *event in boundedEvents) {
        NSString *type = event[@"event_type"];
        NSString *boundary = nil;
        if ([type isEqualToString:@"frame-output"]) {
          boundary = @"core";
        } else if ([type isEqualToString:@"render-completed"]) {
          boundary = @"app";
        }
        if (boundary == nil) {
          continue;
        }
        id callback = event[@"host_callback_id"];
        NSString *callbackText = [callback isEqual:[NSNull null]]
            ? @"-" : [callback description];
        [linkedFrames addObject:[NSString stringWithFormat:@"%@|%@|%@|%@|%@",
            boundary, event[@"guest_advance_id"],
            event[@"guest_frame_sequence"], callbackText,
            event[@"monotonic_ns"]]];
      }
      NSMutableArray<NSDictionary *> *boundedFrames =
          [NSMutableArray arrayWithCapacity:frames.count];
      for (NSDictionary *frame in frames) {
        const uint64_t frameNS = [frame[@"monotonic_ns"] unsignedLongLongValue];
        if (frameNS < firstNS || frameNS - firstNS > durationLimitNS) {
          continue;
        }
        id callback = frame[@"host_callback_id"];
        NSString *callbackText = [callback isEqual:[NSNull null]]
            ? @"-" : [callback description];
        NSString *key = [NSString stringWithFormat:@"%@|%@|%@|%@|%@",
            frame[@"boundary"], frame[@"guest_advance_id"],
            frame[@"guest_frame_sequence"], callbackText,
            frame[@"monotonic_ns"]];
        if ([linkedFrames containsObject:key]) {
          [boundedFrames addObject:frame];
        }
      }
      events = [boundedEvents copy];
      frames = [boundedFrames copy];
    }
    NSDictionary *eventPayload = @{
      @"schema_version" : @1,
      @"events" : events,
      @"frames" : frames,
      @"capture_status" : captureStatus,
    };
    NSData *eventJSON = [NSJSONSerialization
        dataWithJSONObject:eventPayload options:NSJSONWritingSortedKeys error:nil];
    if (eventJSON == nil || eventJSON.length > 512U * 1024U ||
        !lf_nes_replay_write_private_file(
            self->_testNESReplayCaptureDirectory, @"replay-events.json",
            eventJSON)) {
      return NO;
    }
    self->_testNESReplayCapturePublished = YES;
    return YES;
  }
}

- (void)completeNESReplayIfReadyForSession:(LFHostSession *)session {
  NSArray<NSDictionary *> *events = nil;
  NSArray<NSDictionary *> *frames = nil;
  NSDictionary *observations = nil;
  NSDictionary *context = nil;
  @synchronized(self) {
    if (self->_testNESReplayCompleted || self->_testNESReplayFailed ||
        !self->_testNESReplayGuestCompleted ||
        session == nil || session != self->_session ||
        session != self->_testNESReplaySession ||
        self->_testNESReplayFrames.count != 6U ||
        self->_testNESReplayEvents.count == 0U ||
        self->_testNESReplayEvents.count > 2048U) {
      return;
    }
    events = [self->_testNESReplayEvents copy];
    frames = [self->_testNESReplayFrames copy];
    observations = self->_testNESReplayObservations;
    context = self->_testNESReplayContext;
  }
  if (events == nil || frames == nil || observations == nil || context == nil ||
      events.count == 0U || frames.count != 6U) {
    return;
  }
  const uint64_t firstNS = [events.firstObject[@"monotonic_ns"]
      unsignedLongLongValue];
  const uint64_t lastNS = [events.lastObject[@"monotonic_ns"]
      unsignedLongLongValue];
  if (firstNS == 0U || lastNS < firstNS ||
      lastNS - firstNS > UINT64_C(15000000000)) {
    @synchronized(self) {
      self->_testNESReplayFailed = YES;
      self->_testFlowFailed = YES;
      self.exitCode = EXIT_FAILURE;
    }
    (void)[self publishNESReplayCaptureStatus:@"incomplete" forSession:session];
    lf_append_test_progress(@"nes-replay: evidence-duration=invalid result=fail\n");
    [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
    return;
  }
  if (![self publishNESReplayCaptureStatus:@"complete" forSession:session]) {
    @synchronized(self) {
      self->_testNESReplayFailed = YES;
      self->_testFlowFailed = YES;
      self.exitCode = EXIT_FAILURE;
    }
    (void)[self publishNESReplayCaptureStatus:@"incomplete" forSession:session];
    lf_append_test_progress(@"nes-replay: event-report-publication=failed result=fail\n");
    [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
    return;
  }
  NSDictionary *payload = @{
    @"schema_version" : @1,
    @"scenario_sha256" : context[@"scenario_sha256"],
    @"run_id" : context[@"run_id"],
    @"observations" : observations,
  };
  NSData *json = [NSJSONSerialization dataWithJSONObject:payload
                                                 options:NSJSONWritingSortedKeys
                                                   error:nil];
  if (json == nil || json.length > 64U * 1024U) {
    @synchronized(self) {
      self->_testNESReplayFailed = YES;
      self->_testFlowFailed = YES;
      self.exitCode = EXIT_FAILURE;
    }
    lf_append_test_progress(@"nes-replay: observation-report=invalid result=fail\n");
    [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
    return;
  }
  NSString *serialized = [[NSString alloc] initWithData:json
                                               encoding:NSUTF8StringEncoding];
  if (serialized == nil) {
    @synchronized(self) {
      self->_testNESReplayFailed = YES;
      self->_testFlowFailed = YES;
      self.exitCode = EXIT_FAILURE;
    }
    [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
    return;
  }
  @synchronized(self) {
    self->_testNESReplayCompleted = YES;
  }
  NSArray<NSDictionary *> *checkpointRecords = observations[@"checkpoints"];
  lf_test_nes_replay_result = [NSString
      stringWithFormat:@"nes-replay-result: %@\n", serialized];
  lf_append_test_progress([NSString
      stringWithFormat:@"nes-replay: checkpoints=%lu ordered-events=pass frames=6 capture=complete\n",
          (unsigned long)checkpointRecords.count]);
  lf_append_test_progress([NSString
      stringWithFormat:@"nes-replay: profile=%@ core=%@\n",
          self->_testNESReplayProfileID, self->_testNESReplayCoreBuildID]);
  for (NSDictionary *record in checkpointRecords) {
    NSArray *rgb = record[@"rgb"];
    lf_append_test_progress([NSString
        stringWithFormat:
            @"nes-replay: advance=%lu buttons=%u rgb=%02lx%02lx%02lx pcm=%lu silence=pass\n",
            (unsigned long)[record[@"advance"] unsignedIntegerValue],
            [record[@"buttons"] unsignedIntValue],
            (unsigned long)[rgb[0] unsignedLongValue],
            (unsigned long)[rgb[1] unsignedLongValue],
            (unsigned long)[rgb[2] unsignedLongValue],
            (unsigned long)[record[@"pcm_count"] unsignedIntegerValue]]);
  }
}
#endif

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
  (void)notification;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testProductionView) {
    lf_append_test_progress(@"app-start: did-finish-launching\n");
  }
#endif
  [self startHost];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testCoreWaveAdmission) {
    [self startCoreWaveAdmissionJourney];
  }
#endif
}
#if defined(LF_MACOS_HOST_TESTING)
- (void)blockGuestCallForDrainTest {
  lf_append_test_progress(@"drain-barrier: guest-call-blocked\n");
  __weak LFHostApplicationDelegate *weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf != nil) {
      [NSTimer scheduledTimerWithTimeInterval:0.05
                                       target:strongSelf
                                     selector:@selector(requestTestDrain:)
                                     userInfo:nil
                                      repeats:NO];
    }
  });
  const dispatch_time_t limit =
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8U * NSEC_PER_SEC));
  if (dispatch_semaphore_wait(_testDrainRelease, limit) != 0) {
    @synchronized(self) {
      _testDrainBarrierTimedOut = YES;
    }
  }
}
- (void)requestTestDrain:(NSTimer *)timer {
  (void)timer;
  NSAssert([NSThread isMainThread], @"drain test actions must run on AppKit");
  lf_append_test_progress([NSString
      stringWithFormat:@"drain-request: mode=%lu close-before=%d\n",
                           (unsigned long)self.testDrainMode,
                           _closeRequested]);
  if (self.testDrainMode == LFHostTestDrainModeTerminate ||
      self.testDrainMode == LFHostTestDrainModeReplacementTerminate) {
#if defined(LF_MACOS_HOST_TESTING)
    if (self.testDrainMode == LFHostTestDrainModeReplacementTerminate) {
      [self beginReplacementForDrainTest];
    }
#endif
    _testDrainRequestReturned = YES;
    NSTimer *sentinelTimer = [NSTimer
        timerWithTimeInterval:0.05
                       target:self
                     selector:@selector(releaseTestGuestBarrier:)
                     userInfo:nil
                      repeats:NO];
    [[NSRunLoop mainRunLoop] addTimer:sentinelTimer
                              forMode:NSRunLoopCommonModes];
    if (self.testDrainMode == LFHostTestDrainModeReplacementTerminate) {
#if defined(LF_MACOS_HOST_TESTING)
      NSMenu *mainMenu = NSApp.mainMenu;
      NSMenu *applicationMenu = mainMenu.itemArray.firstObject.submenu;
      NSMenuItem *quitItem =
          [applicationMenu itemWithTitle:@"Quit LibFuturo"];
      const BOOL verified = [self verifyApplicationQuitMenuForTest];
      const BOOL sent = verified && quitItem != nil &&
          [NSApp sendAction:quitItem.action to:quitItem.target from:quitItem];
      if (!sent) {
        _testFlowFailed = YES;
        self.exitCode = EXIT_FAILURE;
        lf_append_test_progress(
            @"test-assertion-failed: replacement-quit-menu-action\n");
      }
#else
      [NSApp terminate:nil];
#endif
    } else {
      [NSApp terminate:nil];
    }
  } else {
#if defined(LF_MACOS_HOST_TESTING)
    if (self.testDrainMode ==
        LFHostTestDrainModeReplacementWindowClose) {
      [self beginReplacementForDrainTest];
    }
#endif
    [_window performClose:nil];
    [_window performClose:nil];
    _testDrainRequestReturned = YES;
    lf_append_test_progress([NSString
        stringWithFormat:@"drain-request: close-after=%d returned=%d\n",
                             _closeRequested, _testDrainRequestReturned]);
    NSTimer *sentinelTimer = [NSTimer
        timerWithTimeInterval:0.05
                       target:self
                     selector:@selector(releaseTestGuestBarrier:)
                     userInfo:nil
                      repeats:NO];
    [[NSRunLoop mainRunLoop] addTimer:sentinelTimer
                              forMode:NSRunLoopCommonModes];
  }
}
- (void)releaseTestGuestBarrier:(NSTimer *)timer {
  (void)timer;
  NSAssert([NSThread isMainThread], @"drain test sentinel must run on AppKit");
  const BOOL replacementDrain =
      self.testDrainMode == LFHostTestDrainModeReplacementWindowClose ||
      self.testDrainMode == LFHostTestDrainModeReplacementTerminate;
  const BOOL dmgKey = replacementDrain &&
      _presentationProfileKind == LFHostProfileKindDMG;
  NSString *characters = dmgKey ? @"z" : @"w";
  const unsigned short keyCode = dmgKey ? 6U : 13U;
  NSEvent *keyDown = [NSEvent
      keyEventWithType:NSEventTypeKeyDown
             location:NSZeroPoint
        modifierFlags:0
            timestamp:NSProcessInfo.processInfo.systemUptime
         windowNumber:_window.windowNumber
              context:nil
           characters:characters
  charactersIgnoringModifiers:characters
            isARepeat:NO
              keyCode:keyCode];
  NSEvent *keyUp = [NSEvent
      keyEventWithType:NSEventTypeKeyUp
             location:NSZeroPoint
        modifierFlags:0
            timestamp:NSProcessInfo.processInfo.systemUptime
         windowNumber:_window.windowNumber
              context:nil
           characters:characters
  charactersIgnoringModifiers:characters
            isARepeat:NO
              keyCode:keyCode];
  [_gameView keyDown:keyDown];
  _testDrainKeyConsumed = replacementDrain
      ? (_testReplacementExpectedMask != 0U &&
         _inputState.buttons == _testReplacementExpectedMask)
      : ((_inputState.buttons & UINT32_C(0x1000)) != 0U);
  [_gameView keyUp:keyUp];
  NSRect resizedFrame = _window.frame;
  resizedFrame.size.width += 1.0;
  [_window setFrame:resizedFrame display:YES];
  _testDrainResizeHandled = _window.frame.size.width == resizedFrame.size.width;
  _statusLabel.stringValue = @"Shutdown drain is responsive";
  if (replacementDrain) {
    _testReplacementCloseDeferred =
        self.testDrainMode == LFHostTestDrainModeReplacementTerminate
            ? (_terminationReplyPending && _testDrainTerminationDeferred &&
               _testDrainTerminationReplyCount == 0U &&
               !_testDrainCompletionSeen &&
               !_testDrainApplicationWillTerminate &&
               _testDrainDestroyCount == 0U)
            : (_closeRequested && !_closeReady &&
               !_testDrainCompletionSeen && !_testDrainWindowClosed &&
               _testDrainDestroyCount == 0U);
    lf_append_test_progress([NSString
        stringWithFormat:
            @"replacement-sentinel: close-requested=%d close-ready=%d completion=%d window-closed=%d destroyed=%lu deferred=%d\n",
            _closeRequested, _closeReady, _testDrainCompletionSeen,
            _testDrainWindowClosed, (unsigned long)_testDrainDestroyCount,
            _testReplacementCloseDeferred]);
  }
  _testDrainMainSentinel =
      _testDrainKeyConsumed && _inputState.buttons == 0U &&
      _testDrainResizeHandled &&
      _testDrainOpenUnavailable &&
      [_statusLabel.stringValue isEqualToString:@"Shutdown drain is responsive"];
  dispatch_semaphore_signal(_testDrainRelease);
}
#endif
#if defined(LF_MACOS_HOST_TESTING)
- (void)pressMappedKeyForReplacementDrainTest {
  NSAssert([NSThread isMainThread],
           @"replacement input setup must run on AppKit");
  LFHostSession *session = _session != nil ? _session : _retiringSession;
  if (session == nil) {
    _testFlowFailed = YES;
    return;
  }
  BOOL dmgKey = NO;
#if defined(LF_HOST_DUAL_PROFILE) && !defined(LF_HOST_PROFILE_PAL)
  dmgKey = session.selectedProfileKind == LFHostProfileKindDMG;
  [_inputState selectProfileKind:dmgKey ? LFInputProfileKindDMG
                                    : LFInputProfileKindA78];
#endif
  [self applyPresentationForSession:session];
  NSString *characters = dmgKey ? @"z" : @"w";
  const unsigned short keyCode = dmgKey ? 6U : 13U;
  NSEvent *keyDown = [NSEvent
      keyEventWithType:NSEventTypeKeyDown
             location:NSZeroPoint
        modifierFlags:0
            timestamp:NSProcessInfo.processInfo.systemUptime
         windowNumber:_window.windowNumber
              context:nil
           characters:characters
  charactersIgnoringModifiers:characters
            isARepeat:NO
              keyCode:keyCode];
  [_gameView keyDown:keyDown];
  _testReplacementExpectedMask = _inputState.buttons;
  lf_append_test_progress([NSString
      stringWithFormat:
          @"replacement-input: profile=%@ held-mask=0x%08x\n",
          dmgKey ? @"dmg" : @"a78", _testReplacementExpectedMask]);
  if (_testReplacementExpectedMask == 0U) {
    _testFlowFailed = YES;
  }
  const uint32_t expectedChannels = dmgKey ? 2U : 1U;
  const size_t expectedCapacity =
      dmgKey ? 1608U : (size_t)LF_AUDIO_PROFILE_MAX_FRAMES;
  _testReplacementAudioConfigured =
      lf_live_audio_output != nil &&
      lf_live_audio_output.channelCount == expectedChannels &&
      lf_live_audio_output.maximumSampleCount == expectedCapacity;
  lf_append_test_progress([NSString
      stringWithFormat:
          @"replacement-audio: configured=%d channels=%u capacity=%lu\n",
          _testReplacementAudioConfigured, expectedChannels,
          (unsigned long)(lf_live_audio_output != nil
                              ? lf_live_audio_output.maximumSampleCount
                              : 0U)]);
}
- (void)beginReplacementForDrainTest {
  LFHostSession *retiringSession = _session;
  [self beginOpenContentAtPath:self.testReplacementContentPath];
  _testReplacementGapObserved =
      retiringSession != nil && _session == nil && _opening &&
      _inputState.buttons == 0U && _testInstancesCreated == 1U &&
      _testInstancesDestroyed == 0U && _testBuffersAllocated == 1U;
  lf_append_test_progress([NSString
      stringWithFormat:
          @"replacement-gap: active-nil=%d opening=%d input-zero=%d owner-live=%d\n",
          _session == nil, _opening, _inputState.buttons == 0U,
          _testInstancesDestroyed == 0U]);
}
#endif
- (void)requestDrainWithCompletion:(dispatch_block_t)completion {
  NSAssert([NSThread isMainThread], @"session drain requests must run on AppKit");
  _closeRequested = YES;
  [self lf_clearRecordingOpenPending];
  [self updateOpenAction];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDrainMode != LFHostTestDrainModeNone) {
    _testDrainOpenUnavailable =
        [self verifyOpenActionForTest:@"closing-drain"
                              enabled:NO
                   pressKeyEquivalent:YES
                           activePanel:_openPanel];
    lf_append_test_progress([NSString
        stringWithFormat:@"drain-open-action: disabled=%d\n",
                             _testDrainOpenUnavailable]);
  }
#endif
  if (_openPanel != nil) {
    [_openPanel cancel:nil];
  }
#if defined(LF_HOST_COLECOLOCO)
  if (_colecoFirmwarePanel != nil) {
    [_colecoFirmwarePanel cancel:nil];
  }
  _colecoFirmwareBytes = nil;
#endif
  if (completion != nil) {
    if (_drainCompletions == nil) {
      _drainCompletions = [NSMutableArray array];
    }
    [_drainCompletions addObject:[completion copy]];
  }
  if (_drainInitiated) {
    return;
  }
  _drainInitiated = YES;
  __weak LFHostApplicationDelegate *weakSelf = self;
  void (^finishDrain)(void) = ^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    strongSelf->_closeReady = YES;
#if defined(LF_MACOS_HOST_TESTING)
    strongSelf->_testDrainCompletionSeen =
        strongSelf.testDrainMode != LFHostTestDrainModeNone;
    if (strongSelf->_testDrainCompletionSeen) {
      @synchronized(strongSelf) {
        strongSelf->_testDrainCompletionOrder =
            ++strongSelf->_testDrainEventOrder;
      }
    }
#endif
    NSArray<dispatch_block_t> *completions =
        strongSelf->_drainCompletions != nil
            ? [strongSelf->_drainCompletions copy]
            : @[];
    [strongSelf->_drainCompletions removeAllObjects];
    for (dispatch_block_t drainCompletion in completions) {
      drainCompletion();
    }
  };
  LFHostSession *session = _session != nil ? _session : _retiringSession;
  void (^finishDrainAfterVideo)(void) = ^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    if (strongSelf->_videoRecordingStarting ||
        strongSelf->_videoRecordingActive ||
        strongSelf->_videoRecordingFinalizing) {
      [strongSelf finalizeVideoRecordingWithReason:
                      LFHostVideoRecordingStopReasonQuit
                                        deadline:10.0
                                      completion:^{
        finishDrain();
      }];
      return;
    }
    finishDrain();
  };
  if (session == nil) {
    dispatch_async(dispatch_get_main_queue(), finishDrainAfterVideo);
  } else {
    [session stopWithCompletion:^{
      dispatch_async(dispatch_get_main_queue(), finishDrainAfterVideo);
    }];
  }
}
#if defined(LF_MACOS_HOST_TESTING)
- (void)waitForAudioPlaybackThenClose {
  NSAssert([NSThread isMainThread],
           @"audio-smoke completion polling must run on AppKit");
  if (_audioPlaybackWaitScheduled || _closeRequested) {
    return;
  }
  _audioPlaybackWaitScheduled = YES;
  _audioPlaybackWaitDeadline =
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5U * NSEC_PER_SEC));
  [self pollAudioPlaybackBeforeClose];
}
- (void)pollAudioPlaybackBeforeClose {
  NSAssert([NSThread isMainThread],
           @"audio-smoke completion polling must run on AppKit");
  if (_closeRequested || !_audioPlaybackWaitScheduled) {
    return;
  }
  BOOL audioEvidenceReady = [lf_live_audio_output hasDataPlayedBack];
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (self.testNESPlayback || self.testNESInteraction) {
    const LFAudioOutputEvidence evidence =
        lf_live_audio_output != nil ? lf_live_audio_output.evidence
                                    : (LFAudioOutputEvidence){0};
    audioEvidenceReady = audioEvidenceReady && evidence.lockFree &&
                         evidence.outputFormatValid;
  }
#endif
  if (audioEvidenceReady) {
#if defined(LF_HOST_EXPERIMENTAL_NES)
    if (self.testNESInteraction) {
      lf_append_test_progress(
          @"nes-interaction: retry=ready errors=typed,retryable audio=scheduled result=pass\n");
    }
#endif
    _audioPlaybackWaitScheduled = NO;
    [_window performClose:nil];
    return;
  }
  if (dispatch_time(DISPATCH_TIME_NOW, 0) >= _audioPlaybackWaitDeadline) {
    self.exitCode = 1;
    _audioPlaybackWaitScheduled = NO;
    [_window performClose:nil];
    return;
  }
  __weak LFHostApplicationDelegate *weakSelf = self;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                               (int64_t)(10U * NSEC_PER_MSEC)),
                 dispatch_get_main_queue(), ^{
    [weakSelf pollAudioPlaybackBeforeClose];
  });
}
#endif
#if defined(LF_MACOS_HOST_TESTING)
- (BOOL)verifyProductionViewFrame:(LFHostFrame *)frame {
  NSAssert([NSThread isMainThread],
           @"production-view capture must run on AppKit");
  lf_append_test_progress(@"production-view: verification-started\n");
  if (!(self.testProductionView || self.testProfilePlayer ||
        self.testNESPlayback || self.testNESInteraction) || frame == nil ||
      frame.generation == 0U || frame.generation != _activeGeneration ||
      frame.sequence != 1U) {
    lf_append_test_progress(@"production-view: first-frame-invalid\n");
    return NO;
  }
  @synchronized(self) {
    if ((self.testProductionView || self.testProfilePlayer ||
         self.testNESPlayback || self.testNESInteraction) &&
        (!_productionInputSampled || !_productionInputSeedSeen)) {
      lf_append_test_progress(@"production-view: input-seed-invalid\n");
      return NO;
    }
  }

  LFProductionViewCapture capture = {0};
  lf_append_test_progress(@"production-view: capture-started\n");
  const BOOL captured =
      [_gameView captureProductionViewForFrame:frame
                         boundedLogicalRaster:NO
                                       result:&capture];
  lf_append_test_progress(captured
                              ? @"production-view: capture-finished\n"
                              : @"production-view: capture-failed\n");
  if (!captured ||
      capture.rgbaBytes == nil || capture.rgbaBytes.length < 4U ||
      capture.pixelWidth == 0U || capture.pixelHeight == 0U) {
    lf_append_test_progress(@"production-view: capture-invalid\n");
    return NO;
  }
#if defined(LF_HOST_PROFILE_PAL)
  if (!lf_pal_frame_matches_independent_literals(frame)) {
    lf_append_test_progress(@"production-view: pal-raw-surface-literal-mismatch\n");
    return NO;
  }
#endif
  const LFHostProfileKind profileKind = _session.selectedProfileKind;
  if (lf_compare_production_rgb(&capture, capture.rgbaBytes.bytes, frame,
                                profileKind) !=
      LFProductionViewMatch) {
    lf_append_test_progress(@"production-view: rgb-mismatch\n");
    return NO;
  }
  if (lf_compare_production_geometry(&capture, capture.videoFrame,
                                     capture.nearestFilters, profileKind) !=
      LFProductionViewMatch) {
    lf_append_test_progress(@"production-view: geometry-mismatch\n");
    return NO;
  }
#if defined(LF_HOST_EXPERIMENTAL_NES) && defined(LF_HOST_DUAL_PROFILE) && \
    !defined(LF_HOST_PROFILE_PAL)
  if (profileKind == LFHostProfileKindNES &&
      self.testNESReplayPath.length == 0U) {
    NSData *oracleRGB = nil;
    LFDisplaySurface *oracleSurface = nil;
    NSUInteger oracleSamples = 0U;
    BOOL oracleNeutral = NO;
    if (!lf_nes_public_api_oracle(self.testNESFixturePath, &oracleRGB,
                                  &oracleSurface, &oracleSamples,
                                  &oracleNeutral) ||
        !oracleNeutral || oracleSamples < 798U || oracleSamples > 799U ||
        frame.audioProducedSamples != oracleSamples ||
        !_testNESAudioFrameValid ||
        ![frame.rawIndices isEqualToData:oracleRGB] ||
        ![frame.displaySurface.rgbaBytes
            isEqualToData:oracleSurface.rgbaBytes]) {
      lf_append_test_progress(
          @"production-view: nes-public-api-oracle-mismatch\n");
      return NO;
    }
    _testNESOraclePassed = YES;
    lf_append_test_progress(
        @"production-view: nes-public-api-oracle=matched first-pcm=mono-s16-48000 neutral=ba3100\n");
  }
#endif

  NSMutableData *corruptedPixels = [capture.rgbaBytes mutableCopy];
  size_t transitionOffset = 0U;
  const uint32_t controlX = profileKind == LFHostProfileKindDMG ||
                                    profileKind == LFHostProfileKindNES
#if defined(LF_HOST_CORE_WAVE)
                                    || profileKind == LFHostProfileKindSMS ||
                                    profileKind == LFHostProfileKindGameGear ||
                                    profileKind == LFHostProfileKindGenesis
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
                                    || profileKind == LFHostProfileKindAtari2600
#endif
                                ? 0U
                                : 64U;
  const uint32_t controlY = profileKind == LFHostProfileKindDMG ||
                                    profileKind == LFHostProfileKindNES
#if defined(LF_HOST_CORE_WAVE)
                                    || profileKind == LFHostProfileKindSMS ||
                                    profileKind == LFHostProfileKindGameGear ||
                                    profileKind == LFHostProfileKindGenesis
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
                                    || profileKind == LFHostProfileKindAtari2600
#endif
                                ? 0U
                                : 224U;
  if (corruptedPixels == nil ||
      !lf_production_pixel_offset(&capture, controlX, controlY,
                                  &transitionOffset)) {
    return NO;
  }
  ((uint8_t *)corruptedPixels.mutableBytes)[transitionOffset] ^= 1U;
  const LFProductionViewResult corruptedRGB = lf_compare_production_rgb(
      &capture, corruptedPixels.bytes, frame, profileKind);
  const LFProductionViewResult restoredRGB = lf_compare_production_rgb(
      &capture, capture.rgbaBytes.bytes, frame, profileKind);
  if (corruptedRGB != LFProductionViewRGBMismatch ||
      restoredRGB != LFProductionViewMatch) {
    lf_append_test_progress(@"production-view: rgb-control-failed\n");
    return NO;
  }

#if defined(LF_HOST_PROFILE_PAL)
  LFProductionViewCapture truncatedCapture = capture;
  truncatedCapture.sourceHeight = (NSUInteger)LFDisplayHeight;
  if (lf_compare_production_geometry(&truncatedCapture,
                                     capture.videoFrame,
                                     capture.nearestFilters, profileKind) !=
      LFProductionViewGeometryMismatch) {
    lf_append_test_progress(@"production-view: pal-242-row-control-failed\n");
    return NO;
  }
  NSMutableData *omittedLastRow = [capture.rgbaBytes mutableCopy];
  size_t finalRowOffset = 0U;
  if (omittedLastRow == nil ||
      !lf_production_pixel_offset(&capture, 0U, 291U, &finalRowOffset)) {
    return NO;
  }
  ((uint8_t *)omittedLastRow.mutableBytes)[finalRowOffset] ^= 1U;
  if (lf_compare_production_rgb(&capture, omittedLastRow.bytes, frame,
                                profileKind) !=
          LFProductionViewRGBMismatch ||
      lf_compare_production_rgb(&capture, capture.rgbaBytes.bytes, frame,
                                profileKind) !=
          LFProductionViewMatch) {
    lf_append_test_progress(@"production-view: pal-y291-control-failed\n");
    return NO;
  }
#endif

  CGRect corruptedFrame = capture.videoFrame;
  corruptedFrame.size.width += 2.0 / capture.backingScale;
  const LFProductionViewResult corruptedGeometry =
      lf_compare_production_geometry(&capture, corruptedFrame,
                                     capture.nearestFilters, profileKind);
  const LFProductionViewResult restoredGeometry =
      lf_compare_production_geometry(&capture, capture.videoFrame,
                                     capture.nearestFilters, profileKind);
  if (corruptedGeometry != LFProductionViewGeometryMismatch ||
      restoredGeometry != LFProductionViewMatch) {
    lf_append_test_progress(@"production-view: geometry-control-failed\n");
    return NO;
  }

  lf_append_test_progress([NSString
      stringWithFormat:
          @"production-view-observation backing-scale=%.2f bounds=%.0fx%.0f backing=%zux%zu video=%.0f,%.0f,%.0fx%.0f rgba=8,32,srgb,opaque flipped=%d\n",
          (double)capture.backingScale,
          (double)capture.bounds.size.width,
          (double)capture.bounds.size.height, capture.pixelWidth,
          capture.pixelHeight,
          (double)((capture.videoFrame.origin.x - capture.bounds.origin.x) *
                   capture.backingScale),
          (double)((capture.videoFrame.origin.y - capture.bounds.origin.y) *
                   capture.backingScale),
          (double)(capture.videoFrame.size.width * capture.backingScale),
          (double)(capture.videoFrame.size.height * capture.backingScale),
          capture.geometryFlipped]);
  lf_append_test_progress(@"production-view: verification-passed\n");
  return YES;
}
- (void)failProductionViewCheck {
  NSAssert([NSThread isMainThread],
           @"production-view failure cleanup must run on AppKit");
  if (_productionViewFailureStarted) {
    return;
  }
  _productionViewFailureStarted = YES;
  self.exitCode = EXIT_FAILURE;
  __weak LFHostApplicationDelegate *weakSelf = self;
  [self requestDrainWithCompletion:^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf != nil) {
      [strongSelf->_window performClose:nil];
    }
  }];
}
#endif
- (NSString *)audioFooterTextForMutedState:(BOOL)muted {
  return [self audioFooterTextForMutedState:muted recording:NO];
}
- (NSString *)audioFooterTextForMutedState:(BOOL)muted recording:(BOOL)recording {
  NSString *base = nil;
#if defined(LF_HOST_PROFILE_PAL)
  base = [NSString stringWithFormat:
      @"Player 1: Arrows; Z / Space Button 1     Player 2: W/A/S/D; F Button 1     Audio: %@",
      muted ? @"Muted" : @"On"];
#else
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (_presentationProfileKind == LFHostProfileKindNES) {
    base = [NSString stringWithFormat:
        @"Experimental NES · nesturbator-ntsc-v1 · Nesturbator v0.1.35   Arrows Move · Z A · X B · Return Start · Shift Select   Audio: %@",
        muted ? @"Muted" : @"On"];
  } else
#endif
#if defined(LF_HOST_CORE_WAVE)
  if (_presentationProfileKind == LFHostProfileKindSMS ||
      _presentationProfileKind == LFHostProfileKindGameGear ||
      _presentationProfileKind == LFHostProfileKindGenesis) {
    base = [NSString stringWithFormat:@"Audio: %@",
                                      muted ? @"Muted" : @"On"];
  } else
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
  if (_presentationProfileKind == LFHostProfileKindAtari2600) {
    base = [NSString stringWithFormat:
        @"Atari 2600 · Arrows Move · Z or Space Fire   Audio: %@",
        muted ? @"Muted" : @"On"];
  } else
#endif
#if defined(LF_HOST_COLECOLOCO)
  if (_presentationProfileKind == LFHostProfileKindColecoVision) {
    base = [NSString stringWithFormat:
        @"ColecoVision · colecoloco-ntsc-v1   Arrows Move · Z Fire 1 · X Fire 2   Audio: %@",
        muted ? @"Muted" : @"On"];
  } else
#endif
  if (_presentationProfileKind == LFHostProfileKindDMG) {
    base = [NSString
        stringWithFormat:
            @"Arrows Move · Z A · X B · Return Start · Shift Select     Audio: %@",
            muted ? @"Muted" : @"On"];
  } else {
    base = [NSString
        stringWithFormat:
            @"Player 1: Arrows; Z right (Space alias), X left     Player 2: W/A/S/D; F right, G left     Audio: %@",
            muted ? @"Muted" : @"On"];
  }
#endif
  if (!recording) {
    return base;
  }
  /* Keep the existing Audio: On|Muted suffix after the diagnostics segment. */
  const NSRange audio = [base rangeOfString:@"Audio: "
                                    options:NSBackwardsSearch];
  if (audio.location == NSNotFound) {
    return [base stringByAppendingString:@"   ● Diagnostics: Recording"];
  }
  return [NSString stringWithFormat:@"%@● Diagnostics: Recording   %@",
                                    [base substringToIndex:audio.location],
                                    [base substringFromIndex:audio.location]];
}
- (NSString *)footerTextWithLiveSegment:(NSString *)segment
                                 status:(NSString *)status {
  return [NSString stringWithFormat:@"%@   %@", segment, status];
}
- (NSString *)audioFooterTextByInsertingSegment:(NSString *)segment
                                          muted:(BOOL)muted {
  NSString *base = [self audioFooterTextForMutedState:muted recording:NO];
  const NSRange audio = [base rangeOfString:@"Audio: "
                                    options:NSBackwardsSearch];
  if (audio.location == NSNotFound) {
    return [base stringByAppendingFormat:@"   %@", segment];
  }
  return [NSString stringWithFormat:@"%@%@   %@",
                                    [base substringToIndex:audio.location],
                                    segment,
                                    [base substringFromIndex:audio.location]];
}
- (void)applyPresentationForSession:(LFHostSession *)session {
#if !defined(LF_HOST_PROFILE_PAL)
  if (session == nil || session != _session) {
    return;
  }
  const LFHostProfileKind profileKind = session.selectedProfileKind;
  if (profileKind != LFHostProfileKindA78 &&
      profileKind != LFHostProfileKindDMG
#if defined(LF_HOST_EXPERIMENTAL_NES)
      && profileKind != LFHostProfileKindNES
#endif
#if defined(LF_HOST_CORE_WAVE)
      && profileKind != LFHostProfileKindSMS &&
      profileKind != LFHostProfileKindGameGear &&
      profileKind != LFHostProfileKindGenesis
#endif
#if defined(LF_HOST_COLECOLOCO)
      && profileKind != LFHostProfileKindColecoVision
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
      && profileKind != LFHostProfileKindAtari2600
#endif
  ) {
    return;
  }
  if (_presentationProfileKind == profileKind) {
    return;
  }
  _presentationProfileKind = profileKind;
  [_inputState selectProfileKind:
      profileKind == LFHostProfileKindDMG
          ? LFInputProfileKindDMG
#if defined(LF_HOST_CORE_WAVE)
      : profileKind == LFHostProfileKindSMS ? LFInputProfileKindSMS
      : profileKind == LFHostProfileKindGameGear ? LFInputProfileKindGameGear
      : profileKind == LFHostProfileKindGenesis ? LFInputProfileKindGenesis
#endif
#if defined(LF_HOST_COLECOLOCO)
      : profileKind == LFHostProfileKindColecoVision
            ? LFInputProfileKindColecoVision
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
      : profileKind == LFHostProfileKindAtari2600 ? LFInputProfileKindAtari2600
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
      : profileKind == LFHostProfileKindNES ? LFInputProfileKindNES
#endif
                                            : LFInputProfileKindA78];
#if defined(LF_HOST_CORE_WAVE)
  if (profileKind == LFHostProfileKindSMS) {
    _gameView.accessibilityLabel = @"Sega Master System display";
    _gameView.accessibilityHelp =
        @"The Sega Master System display is 256 by 192 pixels. Player 1 uses Arrow keys, Z or Space for Button 1, and X for Button 2; Return sends the guest SMS Pause input. Player 2 uses W, A, S, D for directions and F/G for Buttons 1/2. Game > Pause pauses the host scheduler and audio. Game > Reset sends one guest console reset pulse. Held input is sampled at each guest advance; key release and app or window focus loss clear held input.";
    _statusLabel.accessibilityHelp = _gameView.accessibilityHelp;
  } else if (profileKind == LFHostProfileKindGameGear) {
    _gameView.accessibilityLabel = @"Sega Game Gear display";
    _gameView.accessibilityHelp =
        @"The Sega Game Gear display is 160 by 144 pixels. Arrow keys move; Z or Space is Button 1, X is Button 2, and Return is guest Start. Game > Pause pauses the host scheduler and audio. Game > Reset restarts the current cartridge. Held input is sampled at each guest advance; key release and app or window focus loss clear held input.";
    _statusLabel.accessibilityHelp = _gameView.accessibilityHelp;
  } else if (profileKind == LFHostProfileKindGenesis) {
    _gameView.accessibilityLabel = @"Sega Genesis display";
    _gameView.accessibilityHelp =
        @"The Sega Genesis display is 320 by 224 pixels. Arrow keys move; Z or Space is B, X is C, C is A, and Return is port 1 Start. W, A, S, D move player 2; F, G, H are B, C, A; T is port 2 Start. Game > Pause pauses the host scheduler and audio. Game > Reset restarts the current cartridge with its active configuration. Held input is sampled at each guest advance; key release and app or window focus loss clear held input.";
    _statusLabel.accessibilityHelp = _gameView.accessibilityHelp;
#if defined(LF_HOST_TWENTYSIXHUNDO)
  } else if (profileKind == LFHostProfileKindAtari2600) {
    _gameView.accessibilityLabel = @"Atari 2600 display";
    _gameView.accessibilityHelp =
        @"The display is 160 by 192 pixels. Arrow keys move and Z or Space fires. Game > Pause pauses playback.";
    _statusLabel.accessibilityHelp = _gameView.accessibilityHelp;
#endif
#if defined(LF_HOST_COLECOLOCO)
  } else if (profileKind == LFHostProfileKindColecoVision) {
    _gameView.accessibilityLabel = @"ColecoVision display";
    _gameView.accessibilityHelp =
        @"ColecoVision uses colecoloco-ntsc-v1. The RGB24 display is 256 by 192 pixels. Arrow keys move; Z is Fire 1 and X is Fire 2. Game > Pause pauses the host scheduler and audio. Held input is sampled at each guest field; key release and app or window focus loss clear held input.";
    _statusLabel.accessibilityHelp = _gameView.accessibilityHelp;
#endif
  } else
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (profileKind == LFHostProfileKindNES) {
    _gameView.accessibilityLabel = @"Experimental NES display";
    _gameView.accessibilityHelp =
        @"Experimental NES uses nesturbator-ntsc-v1 from Nesturbator v0.1.35. The RGB24 display is 256 by 240 pixels. Arrow keys move, Z is A, X is B, Return is Start, and Shift is Select. The player uses its host-owned nominal 60/1-Hz presentation timing; this is not a cadence reported by the core. NES battery RAM and machine snapshots are not persisted, so game-written progress may be lost when the session closes.";
    _statusLabel.accessibilityHelp = _gameView.accessibilityHelp;
  } else
#endif
  if (profileKind == LFHostProfileKindDMG) {
    _gameView.accessibilityLabel = @"DMG display";
    _gameView.accessibilityHelp =
        @"The DMG display is 160 by 144 pixels. Arrow keys move, Z is A, X is B, Return is Start, and Shift is Select. The four shades use the player's fixed host palette; the SDK supplies shade indices rather than RGB values.";
    _statusLabel.accessibilityHelp =
        @"Controls: Arrow keys move, Z is A, X is B, Return is Start, and Shift is Select. The displayed four-shade palette is fixed by this player. Audio can be muted without stopping gameplay or audio generation.";
  } else {
    _gameView.accessibilityLabel = @"Atari 7800 display";
#if defined(LF_HOST_PROFILE_PAL)
    _gameView.accessibilityHelp =
        @"The PAL display palette is approximate and uncalibrated; it is not a measurement of Atari hardware output.";
#else
    _gameView.accessibilityHelp =
        @"The Atari 7800 display is 320 by 242 pixels. The warm NTSC colors are an emulator palette approximation, not calibrated Atari hardware or CRT output.";
    _statusLabel.accessibilityHelp =
        @"Player 1 uses Arrow keys, Z for right fire (Space is an equivalent alias), and X for left fire. Player 2 uses W, A, S, D for directions, F for right fire, and G for left fire. Z, X, G, W, A, S, D, F, and R are recognized by typed letter and matching US keyboard physical position; if one key event maps differently by those interpretations, typed letter wins. Hold R for console Reset or use Game > Reset. Other keys in the game view are ignored. Held-key input is sampled at the start of each guest advance; a tap shorter than one frame can be missed. Display colors use a warm NTSC emulator palette approximation, not calibrated Atari hardware or CRT output. A78 keyboard controls are available only while an A78 session is active.";
#endif
  }
#if defined(LF_HOST_CORE_WAVE)
  [self updateGenesisRouteMenu];
#endif
  [self updateAudioMuteControl];
  [self updateMinimumWindowWidthForCurrentPresentation];
  [self updateOpenAction];
#else
  (void)session;
#endif
}
- (CGFloat)maximumAudioFooterWidth {
  if (_statusLabel == nil) {
    return 0.0;
  }
  NSString *savedText = _statusLabel.stringValue;
  _statusLabel.stringValue = [self audioFooterTextForMutedState:NO recording:NO];
  const CGFloat onWidth = ceil(_statusLabel.fittingSize.width);
  _statusLabel.stringValue = [self audioFooterTextForMutedState:YES recording:NO];
  const CGFloat mutedWidth = ceil(_statusLabel.fittingSize.width);
  _statusLabel.stringValue = [self audioFooterTextForMutedState:NO recording:YES];
  const CGFloat recordingWidth = ceil(_statusLabel.fittingSize.width);
  _statusLabel.stringValue = [self audioFooterTextForMutedState:YES recording:YES];
  const CGFloat mutedRecordingWidth = ceil(_statusLabel.fittingSize.width);
  NSString *savedScreenshot = _transientStatusText;
  NSString *savedKindText = savedScreenshot;
  _transientStatusText =
      @"Screenshot saved as LibFuturo-muhtari-ntsc-v1-20261212-153045.png";
  _statusLabel.stringValue = _transientStatusText;
  const CGFloat screenshotWidth = ceil(_statusLabel.fittingSize.width);
  _statusLabel.stringValue =
      [self footerTextWithLiveSegment:@"● Recording Paused 10:00"
                               status:_transientStatusText];
  const CGFloat videoScreenshotWidth = ceil(_statusLabel.fittingSize.width);
  /* Measure both mute states: the window's minimum width must not change when
     the player mutes. */
  CGFloat videoLiveWidth = 0.0;
  for (NSString *segment in @[ @"● Recording 10:00", @"● Recording Paused 10:00" ]) {
    for (NSNumber *muted in @[ @NO, @YES ]) {
      _statusLabel.stringValue =
          [self audioFooterTextByInsertingSegment:segment muted:muted.boolValue];
      videoLiveWidth = MAX(videoLiveWidth, ceil(_statusLabel.fittingSize.width));
    }
  }
  _statusLabel.stringValue =
      @"Recording saved as LibFuturo-muhtari-ntsc-v1-20261212-153045.mp4 "
      @"(10-minute limit reached)";
  const CGFloat videoSavedWidth = ceil(_statusLabel.fittingSize.width);
  _transientStatusText = savedKindText;
  _statusLabel.stringValue = savedText;
  return MAX(MAX(MAX(onWidth, mutedWidth),
                 MAX(recordingWidth, videoScreenshotWidth)),
             MAX(MAX(mutedRecordingWidth, screenshotWidth),
                 MAX(videoLiveWidth, videoSavedWidth)));
}
- (CGFloat)minimumMuteButtonWidth {
  if (_muteButton == nil) {
    return 88.0;
  }
  NSString *savedTitle = _muteButton.title;
  _muteButton.title = @"Mute";
  const CGFloat muteTitleWidth = ceil(_muteButton.fittingSize.width);
  _muteButton.title = @"Unmute";
  const CGFloat unmuteTitleWidth = ceil(_muteButton.fittingSize.width);
  _muteButton.title = savedTitle;
  return MAX(88.0, MAX(muteTitleWidth, unmuteTitleWidth) + 16.0);
}
- (CGFloat)minimumScreenshotRevealButtonWidth {
  if (_screenshotRevealButton == nil) {
    return 88.0;
  }
  NSString *savedTitle = _screenshotRevealButton.title;
  _screenshotRevealButton.title = @"Reveal";
  const CGFloat titleWidth = ceil(_screenshotRevealButton.fittingSize.width);
  _screenshotRevealButton.title = savedTitle;
  return MAX(88.0, titleWidth + 16.0);
}
- (void)updateMinimumWindowWidthForCurrentPresentation {
  if (_window == nil || _window.contentView == nil || _statusLabel == nil ||
      _muteButton == nil) {
    return;
  }
  const CGFloat minimumWidth =
      MAX(320.0 + 24.0,
          [self maximumAudioFooterWidth] + 148.0 +
              [self minimumMuteButtonWidth] +
              [self minimumScreenshotRevealButtonWidth]);
  const CGFloat minimumHeight =
      MAX(_window.contentMinSize.height,
          (CGFloat)LFDisplayProfileHeight + 60.0);
  _window.contentMinSize = NSMakeSize(minimumWidth, minimumHeight);
  const NSSize currentContentSize = _window.contentView.bounds.size;
  if (currentContentSize.width + 1.0 < minimumWidth ||
      currentContentSize.height + 1.0 < minimumHeight) {
    [_window setContentSize:NSMakeSize(MAX(currentContentSize.width,
                                           minimumWidth),
                                       MAX(currentContentSize.height,
                                           minimumHeight))];
  }
}
- (void)updateAudioMuteControl {
  NSString *audioStatus = _audioMuted ? @"Muted" : @"On";
  NSString *actionTitle = _audioMuted ? @"Unmute" : @"Mute";
  NSString *actionLabel = _audioMuted ? @"Unmute audio" : @"Mute audio";
  NSString *actionHelp =
      _audioMuted
          ? @"Audio is muted. Click to restore output; gameplay and audio generation continue."
          : @"Audio is on. Click to mute output; gameplay and audio generation continue.";
  if (_statusLabel != nil) {
    /* The live recording segment stays up, beside any transient status
       (D-09/D-11). Otherwise: transient status, then the battery warning, then
       diagnostics, then the base footer. */
    NSString *liveSegment = [self videoRecordingIndicatorText];
    NSString *plain = nil;
    NSString *spokenLabel = nil;
    BOOL hasRedDot = NO;
    if (liveSegment != nil) {
      plain = _transientStatusText != nil
                  ? [self footerTextWithLiveSegment:liveSegment
                                             status:_transientStatusText]
                  : [self audioFooterTextByInsertingSegment:liveSegment
                                                    muted:_audioMuted];
      hasRedDot = YES;
      spokenLabel = _videoRecordingPaused ? @"Video recording paused"
                                          : @"Video recording";
    } else if (_transientStatusText != nil) {
      plain = _transientStatusText;
    } else if (_batterySaveWarningText != nil) {
      plain = _batterySaveWarningText;
      if (_diagnosticsRecording) {
        plain = [plain stringByAppendingString:@"   ● Diagnostics: Recording"];
      }
    } else if (_diagnosticsRecording) {
      plain = [self audioFooterTextForMutedState:_audioMuted recording:YES];
      hasRedDot = YES;
    } else {
      plain = [self audioFooterTextForMutedState:_audioMuted recording:NO];
    }
    _statusLabel.stringValue = plain;
    NSMutableAttributedString *attributed = [[NSMutableAttributedString alloc]
        initWithString:plain
            attributes:@{NSForegroundColorAttributeName :
                             [NSColor labelColor]}];
    if (hasRedDot) {
      const NSRange dot = [plain rangeOfString:@"●"];
      if (dot.location != NSNotFound) {
        [attributed addAttribute:NSForegroundColorAttributeName
                           value:[NSColor systemRedColor]
                           range:dot];
      }
    }
    _statusLabel.attributedStringValue = attributed;
    _statusLabel.accessibilityLabel =
        spokenLabel != nil
            ? spokenLabel
            : [plain stringByReplacingOccurrencesOfString:@"● " withString:@""];
    /* NSTextField ignores an accessibility value set on the control, so set it
       on the cell. That override cannot be removed (nil reads back as nil), so
       whenever the footer is not showing the live segment the value is the
       footer text, as by default. */
    _statusLabel.cell.accessibilityValue =
        spokenLabel != nil
            ? [NSString stringWithFormat:@"%@ elapsed",
                                         [self videoElapsedClockString]]
            : plain;
  }
  if (_muteButton != nil) {
    _muteButton.title = actionTitle;
    _muteButton.accessibilityLabel = actionLabel;
    _muteButton.accessibilityValue = audioStatus;
    _muteButton.accessibilityHelp = actionHelp;
  }
}
- (void)presentBatterySaveOutcome:(LFHostBatterySaveOutcome)outcome {
  if (_window == nil || _statusLabel == nil) {
    return;
  }
  switch (outcome) {
    case LFHostBatterySaveOutcomeRejected:
      _batterySaveWarningText =
          @"DMG save could not be restored. Starting fresh.";
      break;
    case LFHostBatterySaveOutcomeWriteFailed:
      _batterySaveWarningText =
          @"DMG save update could not be confirmed.";
      break;
    case LFHostBatterySaveOutcomeConflict:
      _batterySaveWarningText =
          @"A newer DMG save exists. This session's progress was not saved.";
      break;
  }
  const NSUInteger warningGeneration = ++_batterySaveWarningGeneration;
  [self updateAudioMuteControl];
  __weak LFHostApplicationDelegate *weakSelf = self;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                               (int64_t)(8U * NSEC_PER_SEC)),
                 dispatch_get_main_queue(), ^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil ||
        strongSelf->_batterySaveWarningGeneration != warningGeneration ||
        strongSelf->_batterySaveWarningText == nil) {
      return;
    }
    strongSelf->_batterySaveWarningText = nil;
    [strongSelf updateAudioMuteControl];
  });
}
- (void)toggleAudioMute:(id)sender {
  (void)sender;
  if (_closeRequested || _closeReady) {
    return;
  }
  _audioMuted = !_audioMuted;
  [self updateAudioMuteControl];
  [_session setAudioMuted:_audioMuted];
  if (_muteButton != nil) {
    NSAccessibilityPostNotification(_muteButton,
                                    NSAccessibilityValueChangedNotification);
  }
  if (_statusLabel != nil) {
    NSAccessibilityPostNotification(_statusLabel,
                                    NSAccessibilityValueChangedNotification);
  }
}
#if defined(LF_MACOS_HOST_TESTING)
- (BOOL)verifyAudioMuteControlStateForTest:(BOOL)muted
                                      stage:(NSString *)stage {
  NSString *expectedStatus = muted ? @"Muted" : @"On";
  NSString *expectedTitle = muted ? @"Unmute" : @"Mute";
  NSString *expectedAction = muted ? @"Unmute audio" : @"Mute audio";
  NSString *expectedFooter = [self audioFooterTextForMutedState:muted];
  const BOOL buttonPassed =
      _audioMuted == muted && _muteButton != nil && _muteButton.enabled &&
      [_muteButton.title isEqualToString:expectedTitle] &&
      [_muteButton.accessibilityLabel isEqualToString:expectedAction] &&
      [_muteButton.accessibilityValue isEqualToString:expectedStatus] &&
      [_muteButton.accessibilityHelp
          containsString:@"gameplay and audio generation continue"];
  const BOOL footerPassed =
      _statusLabel != nil &&
      [_statusLabel.stringValue isEqualToString:expectedFooter] &&
      [_statusLabel.accessibilityLabel isEqualToString:expectedFooter];
  const BOOL passed = buttonPassed && footerPassed;
  if (!passed) {
    _testFlowFailed = YES;
    lf_append_test_progress([NSString
        stringWithFormat:
            @"test-assertion-failed: audio-toggle stage=%@ expected-muted=%d actual-muted=%d enabled=%d button=%d title=%@ label=%@ value=%@ help=%@ footer=%d footer-label=%@ footer-value=%@ footer-text=%@\n",
            stage, muted, _audioMuted, _muteButton.enabled, buttonPassed,
            _muteButton.title, _muteButton.accessibilityLabel,
            _muteButton.accessibilityValue, _muteButton.accessibilityHelp,
            footerPassed, _statusLabel.accessibilityLabel,
            _statusLabel.accessibilityValue, _statusLabel.stringValue]);
  }
  return passed;
}
- (void)verifyAudioMuteAfterReadyForTest {
  if (!_testAudioMutePreferenceArmed) {
    return;
  }
  if (![self verifyAudioMuteControlStateForTest:YES stage:@"ready"]) {
    return;
  }
  const BOOL waitingForSchedulerRetry =
      self.testSchedulerRetry && _testSchedulerRetryReadyCount == 0U;
  if (waitingForSchedulerRetry) {
    lf_append_test_progress(
        @"audio-toggle: before-load=muted first-session=ready result=pass\n");
    return;
  }
  [_muteButton performClick:nil];
  if (![self verifyAudioMuteControlStateForTest:NO stage:@"replacement-ready"]) {
    return;
  }
  _testAudioMutePreferenceArmed = NO;
  lf_append_test_progress(
      @"audio-toggle: retained=before-load,session,replacement reset=unmuted result=pass\n");
}
#endif
- (void)startHost {
  if (_didStart) {
    return;
  }
  _didStart = YES;
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_DIAGNOSTICS)
  /* Deterministic retention protection: the journey names the bundle that must
     survive before any launch-time open failure can prune. */
  if (self.testInspectedBundlePath.length > 0U) {
    _inspectedDiagnosticsBundleURL =
        [NSURL fileURLWithPath:self.testInspectedBundlePath isDirectory:YES];
  }
#endif
  _presentationProfileKind = LFHostProfileKindA78;
  _capture = [[LFHostCapture alloc] init];
#if defined(LF_MACOS_HOST_TESTING)
  _screenshotStatusClearDuration = 5.0;
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testProductionView) {
    lf_append_test_progress(@"app-start: host-initialization=begin\n");
  }
  if (self.testDrainMode != LFHostTestDrainModeNone) {
    _testDrainRelease = dispatch_semaphore_create(0);
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  [NSApp setActivationPolicy:
      self.testDMGBatteryStage != LFHostTestDMGBatteryStageNone
          ? NSApplicationActivationPolicyAccessory
          : NSApplicationActivationPolicyRegular];
#else
  [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
#endif
  const NSRect windowFrame = NSMakeRect(0.0, 0.0, 680.0, 540.0);
  _window = [[NSWindow alloc]
      initWithContentRect:windowFrame
                styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                           NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable)
                  backing:NSBackingStoreBuffered
                    defer:NO];
  _window.title = @"libfuturo";
  _window.delegate = self;
  _window.collectionBehavior |= NSWindowCollectionBehaviorFullScreenPrimary;
  _contentAttempt = 0U;
  _contentFeedbackState = LFHostContentFeedbackUninitialized;
  [self publishContentFeedback:LFHostContentFeedbackNoContent
                    generation:_contentAttempt
                      basename:nil
                   announcement:YES];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
      self.testCliRetry || self.testSchedulerRetry) {
    const BOOL hasInitialFeedback =
        [_window.title containsString:@"No content"] &&
        [_window.accessibilityTitle isEqualToString:_window.title];
    if (!hasInitialFeedback) {
      lf_append_test_progress([NSString
          stringWithFormat:@"test-assertion-failed: initial-feedback expected=No-content actual=%@\n",
                               _window.title]);
      exit(EXIT_FAILURE);
    }
  }
#endif
  NSView *container = [[NSView alloc] initWithFrame:windowFrame];
  container.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  __weak LFHostApplicationDelegate *weakSelf = self;
#if defined(LF_HOST_PROFILE_PAL)
  _inputState = [[LFInputState alloc]
      initWithButtonsHandler:^(uint32_t buttons) {
        LFHostApplicationDelegate *strongSelf = weakSelf;
        if (strongSelf != nil && strongSelf->_session != nil
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
            && strongSelf.testNESReplayPath.length == 0U
#endif
            ) {
          [strongSelf->_session setInputButtons:buttons];
        }
      }
       supportedButtonsMask:UINT32_C(0x0000F1F1)];
#else
  _inputState = [[LFInputState alloc]
      initWithButtonsHandler:^(uint32_t buttons) {
        LFHostApplicationDelegate *strongSelf = weakSelf;
        if (strongSelf != nil && strongSelf->_session != nil
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
            && strongSelf.testNESReplayPath.length == 0U
#endif
            ) {
          [strongSelf->_session setInputButtons:buttons];
        }
      }];
#endif
  [_inputState observeWindow:_window application:NSApp];
  _statusLabel = [NSTextField labelWithString:
      [self audioFooterTextForMutedState:NO]];
  _statusLabel.autoresizingMask = NSViewWidthSizable | NSViewMaxYMargin;
#if defined(LF_HOST_PROFILE_PAL)
  _statusLabel.accessibilityHelp =
      @"Player 1 uses Arrow keys and Z or Space for Button 1. Player 2 uses W, A, S, D for directions and F for Button 1. Held input is sampled at the start of each guest advance; a tap shorter than one frame can be missed. Display colors use an approximate, uncalibrated emulator palette.";
#else
  _statusLabel.accessibilityHelp =
      @"Player 1 uses Arrow keys, Z for right fire (Space is an equivalent alias), and X for left fire. Player 2 uses W, A, S, D for directions, F for right fire, and G for left fire. Z, X, G, W, A, S, D, F, and R are recognized by typed letter and matching US keyboard physical position; if one key event maps differently by those interpretations, typed letter wins. Hold R for console Reset or use Game > Reset. Other keys in the game view are ignored. Held-key input is sampled at the start of each guest advance; a tap shorter than one frame can be missed. Display colors use a warm NTSC emulator palette approximation, not calibrated Atari hardware or CRT output. A78 keyboard controls are available only while an A78 session is active.";
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
      self.testCliRetry || self.testSchedulerRetry) {
    const BOOL initialA78Help = [_statusLabel.accessibilityHelp
        containsString:@"A78 keyboard controls are available only while an A78 session is active"];
    if (!initialA78Help) {
      lf_append_test_progress(
          @"test-assertion-failed: initial-a78-keyboard-help unavailable-state\n");
      exit(EXIT_FAILURE);
    }
  }
#endif
  _muteButton = [NSButton buttonWithTitle:@"Mute"
                                  target:self
                                  action:@selector(toggleAudioMute:)];
  _muteButton.autoresizingMask = NSViewMinXMargin | NSViewMaxYMargin;
  _screenshotRevealButton = [NSButton buttonWithTitle:@"Reveal"
                                               target:self
                                               action:@selector(revealLastScreenshot:)];
  _screenshotRevealButton.autoresizingMask =
      NSViewMinXMargin | NSViewMaxYMargin;
  _screenshotRevealButton.accessibilityLabel =
      @"Reveal screenshot in Finder";
  _screenshotRevealButton.hidden = YES;
  _openButton = [NSButton buttonWithTitle:@"Open…"
                                   target:self
                                   action:@selector(openContent:)];
  _openButton.autoresizingMask = NSViewMinXMargin | NSViewMaxYMargin;
  _openButton.accessibilityLabel = @"Open content";
  [self updateAudioMuteControl];
  const CGFloat footerWidth = [self maximumAudioFooterWidth];
  const CGFloat muteButtonWidth = [self minimumMuteButtonWidth];
  const CGFloat revealButtonWidth = [self minimumScreenshotRevealButtonWidth];
  const CGFloat minimumContentWidth =
      MAX(320.0 + 24.0, footerWidth + 148.0 + muteButtonWidth +
                            revealButtonWidth);
  const CGFloat initialContentWidth =
      MAX(container.bounds.size.width, minimumContentWidth);
  if (initialContentWidth > container.bounds.size.width) {
    container.frame = NSMakeRect(0.0, 0.0, initialContentWidth,
                                 container.bounds.size.height);
    [_window setContentSize:NSMakeSize(initialContentWidth,
                                       container.bounds.size.height)];
  }
  _statusLabel.frame = NSMakeRect(
      16.0, 12.0,
      MAX(container.bounds.size.width - 148.0 - muteButtonWidth -
              revealButtonWidth,
          1.0),
      20.0);
  _openButton.frame = NSMakeRect(container.bounds.size.width - 104.0,
                                 8.0, 88.0, 28.0);
  _muteButton.frame = NSMakeRect(NSMinX(_openButton.frame) - 8.0 -
                                      muteButtonWidth,
                                  8.0, muteButtonWidth, 28.0);
  _screenshotRevealButton.frame =
      NSMakeRect(NSMinX(_muteButton.frame) - 8.0 - revealButtonWidth, 8.0,
                 revealButtonWidth, 28.0);
  _gameView = [[LFHostView alloc]
      initWithFrame:NSMakeRect(12.0, 40.0,
                              MAX(container.bounds.size.width - 24.0, 1.0),
                              MAX(container.bounds.size.height - 60.0, 1.0))];
  _gameView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _gameView.wantsLayer = YES;
  _gameView.inputState = _inputState;
  _gameView.accessibilityLabel = @"Atari 7800 display";
#if defined(LF_HOST_PROFILE_PAL)
  _gameView.accessibilityHelp =
      @"The PAL display palette is approximate and uncalibrated; it is not a measurement of Atari hardware output.";
#else
  _gameView.accessibilityHelp =
      @"The Atari 7800 display is 320 by 242 pixels. The warm NTSC colors are an emulator palette approximation, not calibrated Atari hardware or CRT output.";
#endif
  [container addSubview:_gameView];
  [container addSubview:_statusLabel];
  [container addSubview:_muteButton];
  [container addSubview:_screenshotRevealButton];
  [container addSubview:_openButton];
  _window.contentView = container;
  _window.contentMinSize = NSMakeSize(minimumContentWidth,
                                      (CGFloat)LFDisplayProfileHeight + 60.0);
  [_window center];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDMGBatteryStage != LFHostTestDMGBatteryStageNone) {
    [_window orderOut:nil];
  } else
#endif
  if (NSApp.isActive) {
    [_window makeKeyAndOrderFront:nil];
  } else {
    [_window orderFront:nil];
  }
  [_window makeFirstResponder:_gameView];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testCoreWaveAdmission) {
    _testCoreWaveStep = LFCoreWaveAdmissionStepInitialCancel;
    _testCoreWavePreviousFrontmostApplication =
        NSWorkspace.sharedWorkspace.frontmostApplication;
    NSDictionary<NSString *, NSString *> *environment =
        NSProcessInfo.processInfo.environment;
    _testCoreWaveForegroundLaunch =
        [environment[@"LF_PHASE28_FOREGROUND"] isEqualToString:@"1"];
    if (_testCoreWaveForegroundLaunch) {
      const pid_t previousPID =
          environment[@"LF_PHASE28_PREVIOUS_FOREGROUND_PID"].intValue;
      _testCoreWavePreviousFrontmostApplication = previousPID > 0
          ? [NSRunningApplication runningApplicationWithProcessIdentifier:
                previousPID]
          : nil;
    }
    const uint64_t now = lf_core_wave_test_now_ns();
    _testCoreWaveDeadlineNS = now > 0U
        ? now + UINT64_C(90000000000)
        : 0U;
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
      self.testCliRetry || self.testSchedulerRetry) {
    lf_append_test_progress([NSString
        stringWithFormat:@"window: visible=%d key=%d screens=%lu content=%.0fx%.0f\n",
                             _window.isVisible, _window.isKeyWindow,
                             (unsigned long)NSScreen.screens.count,
                             container.bounds.size.width,
                             container.bounds.size.height]);
  }
  if (self.testProductionView) {
    lf_append_test_progress(@"production-view: window-visible\n");
  }
#endif

  NSMenu *mainMenu = [[NSMenu alloc] initWithTitle:@"LibFuturo"];
  NSMenuItem *applicationItem = [[NSMenuItem alloc]
      initWithTitle:@"LibFuturo"
             action:nil
      keyEquivalent:@""];
  NSMenu *applicationMenu = [[NSMenu alloc] initWithTitle:@"LibFuturo"];
  NSMenuItem *quitItem = [[NSMenuItem alloc]
      initWithTitle:@"Quit LibFuturo"
             action:@selector(terminate:)
      keyEquivalent:@"q"];
  quitItem.target = NSApp;
  quitItem.keyEquivalentModifierMask = NSEventModifierFlagCommand;
  [applicationMenu addItem:quitItem];
  applicationItem.submenu = applicationMenu;
  [mainMenu addItem:applicationItem];
  NSMenuItem *fileItem = [[NSMenuItem alloc] initWithTitle:@"File"
                                                    action:nil
                                             keyEquivalent:@""];
  _fileMenu = [[NSMenu alloc] initWithTitle:@"File"];
  NSMenuItem *openItem = [[NSMenuItem alloc] initWithTitle:@"Open…"
                                                   action:@selector(openContent:)
                                            keyEquivalent:@"o"];
  openItem.target = self;
  _openMenuItem = openItem;
  [_fileMenu addItem:openItem];
#if defined(LF_HOST_COLECOLOCO)
  [_fileMenu addItem:[NSMenuItem separatorItem]];
  _chooseColecoFirmwareMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Choose ColecoVision Firmware…"
             action:@selector(chooseColecoVisionFirmware:)
      keyEquivalent:@""];
  _chooseColecoFirmwareMenuItem.target = self;
  _chooseColecoFirmwareMenuItem.accessibilityLabel =
      @"Choose ColecoVision Firmware";
  [_fileMenu addItem:_chooseColecoFirmwareMenuItem];
  _clearColecoFirmwareMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Clear ColecoVision Firmware"
             action:@selector(clearColecoVisionFirmware:)
      keyEquivalent:@""];
  _clearColecoFirmwareMenuItem.target = self;
  _clearColecoFirmwareMenuItem.accessibilityLabel =
      _clearColecoFirmwareMenuItem.title;
  [_fileMenu addItem:_clearColecoFirmwareMenuItem];
#endif
  fileItem.submenu = _fileMenu;
  [mainMenu addItem:fileItem];
  NSMenuItem *viewItem = [[NSMenuItem alloc] initWithTitle:@"View"
                                                    action:nil
                                             keyEquivalent:@""];
  _viewMenu = [[NSMenu alloc] initWithTitle:@"View"];
  _fullScreenMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Enter Full Screen"
             action:@selector(toggleFullScreen:)
      keyEquivalent:@""];
  _fullScreenMenuItem.target = _window;
  [_viewMenu addItem:_fullScreenMenuItem];
  viewItem.submenu = _viewMenu;
  [mainMenu addItem:viewItem];
  NSMenuItem *gameItem = [[NSMenuItem alloc] initWithTitle:@"Game"
                                                   action:nil
                                            keyEquivalent:@""];
  _gameMenu = [[NSMenu alloc] initWithTitle:@"Game"];
#if !defined(LF_HOST_PROFILE_PAL)
  NSMenuItem *resetItem = [[NSMenuItem alloc] initWithTitle:@"Reset"
                                                    action:@selector(resetGame:)
                                             keyEquivalent:@"r"];
  resetItem.target = self;
  resetItem.keyEquivalentModifierMask = NSEventModifierFlagCommand;
  _resetMenuItem = resetItem;
  [_gameMenu addItem:resetItem];
  NSMenuItem *selectItem = [[NSMenuItem alloc] initWithTitle:@"Select"
                                                     action:@selector(selectGame:)
                                              keyEquivalent:@""];
  selectItem.target = self;
  selectItem.accessibilityLabel = @"Select";
  selectItem.keyEquivalentModifierMask = 0U;
  _selectMenuItem = selectItem;
  [_gameMenu addItem:selectItem];
#endif
  NSMenuItem *pauseItem = [[NSMenuItem alloc]
      initWithTitle:@"Pause"
             action:@selector(toggleGamePause:)
      keyEquivalent:@""];
  pauseItem.target = self;
  _pauseMenuItem = pauseItem;
  [_gameMenu addItem:pauseItem];
#if defined(LF_HOST_CORE_WAVE)
  _genesisSRAMMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Use Genesis 8 KiB SRAM for Next Open"
             action:@selector(toggleGenesisSRAMForNextOpen:)
      keyEquivalent:@""];
  _genesisSRAMMenuItem.target = self;
  _genesisSRAMMenuItem.state = NSControlStateValueOff;
  _genesisSRAMMenuItem.accessibilityLabel = _genesisSRAMMenuItem.title;
  [_gameMenu addItem:_genesisSRAMMenuItem];
  _activeGenesisRouteMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Active Genesis route: Linear"
             action:nil
      keyEquivalent:@""];
  _activeGenesisRouteMenuItem.enabled = NO;
  _activeGenesisRouteMenuItem.hidden = YES;
  [_gameMenu addItem:_activeGenesisRouteMenuItem];
#endif
  NSMenuItem *screenshotItem = [[NSMenuItem alloc]
      initWithTitle:@"Take Screenshot…"
             action:@selector(takeScreenshot:)
      keyEquivalent:@"s"];
  screenshotItem.target = self;
  screenshotItem.keyEquivalentModifierMask =
      NSEventModifierFlagCommand | NSEventModifierFlagShift;
  screenshotItem.accessibilityLabel = @"Take Screenshot";
  [_gameMenu addItem:screenshotItem];
  NSMenuItem *copyScreenshotItem = [[NSMenuItem alloc]
      initWithTitle:@"Copy Screenshot"
             action:@selector(copyScreenshot:)
      keyEquivalent:@""];
  copyScreenshotItem.target = self;
  copyScreenshotItem.accessibilityLabel = @"Copy Screenshot";
  [_gameMenu addItem:copyScreenshotItem];
  _videoMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Start Video Recording"
             action:@selector(toggleVideoRecording:)
      keyEquivalent:@""];
  _videoMenuItem.target = self;
  _videoMenuItem.accessibilityLabel = @"Start Video Recording";
  [_gameMenu addItem:_videoMenuItem];
#if defined(LF_HOST_DIAGNOSTICS)
  [_gameMenu addItem:[NSMenuItem separatorItem]];
  _diagnosticsMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Start Diagnostics"
             action:@selector(toggleDiagnostics:)
      keyEquivalent:@""];
  _diagnosticsMenuItem.target = self;
  [_gameMenu addItem:_diagnosticsMenuItem];
  _incompleteDiagnosticsMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Inspect Incomplete Diagnostics"
             action:@selector(inspectIncompleteDiagnostics:)
      keyEquivalent:@""];
  _incompleteDiagnosticsMenuItem.target = self;
  [_gameMenu addItem:_incompleteDiagnosticsMenuItem];
  _copyMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Copy Support Report"
             action:@selector(copySupportReport:)
      keyEquivalent:@""];
  _copyMenuItem.target = self;
  _copyMenuItem.accessibilityLabel = @"Copy Support Report";
  [_gameMenu addItem:_copyMenuItem];
  _saveMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Save Support Report…"
             action:@selector(saveSupportReport:)
      keyEquivalent:@""];
  _saveMenuItem.target = self;
  _saveMenuItem.accessibilityLabel = @"Save Support Report";
  [_gameMenu addItem:_saveMenuItem];
  [_gameMenu addItem:[NSMenuItem separatorItem]];
  _deleteAllMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"Delete All Local Diagnostics…"
             action:@selector(deleteAllLocalDiagnostics:)
      keyEquivalent:@""];
  _deleteAllMenuItem.target = self;
  _deleteAllMenuItem.accessibilityLabel = @"Delete All Local Diagnostics";
  [_gameMenu addItem:_deleteAllMenuItem];
#endif
  gameItem.submenu = _gameMenu;
  [mainMenu addItem:gameItem];
#if defined(LF_HOST_CORE_WAVE)
  [self updateGenesisRouteMenu];
#endif
#if defined(LF_HOST_PROFILE_PAL)
  NSMenuItem *helpMenuItem = [[NSMenuItem alloc] initWithTitle:@"Help"
                                                        action:nil
                                                 keyEquivalent:@""];
  NSMenu *helpMenu = [[NSMenu alloc] initWithTitle:@"Help"];
  _palCapabilitiesMenuItem = [[NSMenuItem alloc]
      initWithTitle:@"PAL Capabilities…"
             action:@selector(showPALCapabilities:)
      keyEquivalent:@""];
  _palCapabilitiesMenuItem.target = self;
  _palCapabilitiesMenuItem.toolTip = [self palCapabilitiesHelpText];
  [helpMenu addItem:_palCapabilitiesMenuItem];
  helpMenuItem.submenu = helpMenu;
  [mainMenu addItem:helpMenuItem];
#endif
  NSApp.mainMenu = mainMenu;
#if defined(LF_MACOS_HOST_TESTING)
  if (![self verifyApplicationQuitMenuForTest] ||
      ![self verifyGameResetMenuForTest]
#if defined(LF_HOST_PROFILE_PAL)
      || ![self verifyPALCapabilitiesMenuForTest]
#endif
      ) {
    _testFlowFailed = YES;
  }
#endif
  [self updateOpenAction];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDMGBatteryStage != LFHostTestDMGBatteryStageNone) {
    __weak LFHostApplicationDelegate *weakBatteryTimerSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(12U * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
      LFHostApplicationDelegate *strongSelf = weakBatteryTimerSelf;
      if (strongSelf != nil && !strongSelf->_testDMGBatteryClosing) {
        [strongSelf failDMGBatteryRestartTest:
            @"guest did not reach the expected battery checkpoint within 12 seconds"];
      }
    });
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if (![self verifyMinimumWindowGeometryForTest]) {
    _testFlowFailed = YES;
  }
  if (self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
      self.testCliRetry || self.testSchedulerRetry) {
    if (![self verifyAudioMuteControlStateForTest:NO stage:@"before-load"]) {
      _testFlowFailed = YES;
    } else {
      [_muteButton performClick:nil];
      if ([self verifyAudioMuteControlStateForTest:YES
                                             stage:@"before-load-muted"]) {
        _testAudioMutePreferenceArmed = YES;
        lf_append_test_progress(
            @"audio-toggle: before-load=muted accessible=pass result=pass\n");
      }
    }
  }
#endif

  _gameView.presentationHandler = ^(LFHostFrame *frame) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || strongSelf->_closeRequested ||
        strongSelf->_session == nil ||
        frame.generation != strongSelf->_activeGeneration) {
      return;
    }
    [strongSelf applyPresentationForSession:strongSelf->_session];
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
    if (strongSelf.testNESReplayPath.length > 0U) {
      NSArray *steps = strongSelf->_testNESReplayScenario[@"steps"];
      NSUInteger checkpointIndex = NSNotFound;
      for (NSUInteger index = 0U; index < steps.count; ++index) {
        if ([steps[index][@"through_advance"] unsignedLongLongValue] ==
            frame.sequence) {
          checkpointIndex = index;
          break;
        }
      }
      if (checkpointIndex != NSNotFound) {
        BOOL replayFailedBeforeCapture = NO;
        NSUInteger callbackID = 0U;
        uint64_t renderStartNS = 0U;
        @synchronized(strongSelf) {
          if (strongSelf->_testNESReplayFailed ||
              strongSelf->_testNESReplayFrames.count !=
                  2U * checkpointIndex + 1U ||
              strongSelf->_testNESReplayEvents.count >= 2048U) {
            strongSelf->_testNESReplayFailed = YES;
          } else {
            callbackID = ++strongSelf->_testNESReplayHostCallbackSequence;
            renderStartNS = lf_nes_replay_monotonic_nanoseconds();
            if (renderStartNS != 0U) {
              [strongSelf->_testNESReplayEvents addObject:
                  lf_nes_replay_event_record(
                      ++strongSelf->_testNESReplayEventSequence,
                      @"render-started", renderStartNS, @(frame.sequence),
                      @(frame.sequence), @(callbackID))];
            } else {
              strongSelf->_testNESReplayFailed = YES;
            }
          }
          replayFailedBeforeCapture = strongSelf->_testNESReplayFailed;
        }
        LFProductionViewCapture capture = {0};
        const BOOL captured = !replayFailedBeforeCapture &&
            [strongSelf->_gameView captureProductionViewForFrame:frame
                                           boundedLogicalRaster:YES
                                                         result:&capture];
        BOOL replayFailedAfterCapture = NO;
        @synchronized(strongSelf) {
          const uint64_t renderCompleteNS =
              lf_nes_replay_monotonic_nanoseconds();
          NSDictionary *appFrame =
              captured && !strongSelf->_testNESReplayFailed
              ? lf_nes_replay_write_frame(
                    strongSelf->_testNESReplayCaptureDirectory, @"app",
                    checkpointIndex + 1U, capture.rgbaBytes,
                    capture.pixelWidth, capture.pixelHeight, renderCompleteNS,
                    frame.sequence, @(callbackID))
              : nil;
          if (renderCompleteNS == 0U ||
              strongSelf->_testNESReplayEvents.count >= 2048U ||
              appFrame == nil) {
            strongSelf->_testNESReplayFailed = YES;
          } else {
            [strongSelf->_testNESReplayEvents addObject:
                lf_nes_replay_event_record(
                    ++strongSelf->_testNESReplayEventSequence,
                    @"render-completed", renderCompleteNS,
                    @(frame.sequence), @(frame.sequence), @(callbackID))];
            [strongSelf->_testNESReplayFrames addObject:appFrame];
          }
          replayFailedAfterCapture = strongSelf->_testNESReplayFailed;
        }
        if (replayFailedAfterCapture) {
          @synchronized(strongSelf) {
            strongSelf->_testFlowFailed = YES;
            strongSelf.exitCode = EXIT_FAILURE;
          }
          (void)[strongSelf publishNESReplayCaptureStatus:@"incomplete"
                                               forSession:strongSelf->_session];
          lf_append_test_progress(
              @"nes-replay: app-frame-capture=failed result=fail\n");
          [strongSelf requestDrainWithCompletion:^{
            [strongSelf->_window performClose:nil];
          }];
          return;
        }
        [strongSelf completeNESReplayIfReadyForSession:strongSelf->_session];
      }
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if ((strongSelf.testProductionView || strongSelf.testProfilePlayer ||
         strongSelf.testNESPlayback || strongSelf.testNESInteraction) &&
        !strongSelf->_productionViewCheckFinished) {
      strongSelf->_productionViewCheckFinished = YES;
      if (![strongSelf verifyProductionViewFrame:frame]) {
        [strongSelf failProductionViewCheck];
        return;
      }
      lf_test_production_view_passed = YES;
    }
#endif
    const uint64_t presentedAttempt = strongSelf->_contentAttempt;
    LFHostSession *presentedSession = strongSelf->_session;
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testSteadyFailure && frame.sequence == 1U) {
      lf_append_test_progress(@"initial-frame: received sequence=1\n");
    }
#endif
    if (![strongSelf handlePresentedFrame:frame
                                  session:presentedSession
                                  attempt:presentedAttempt]) {
      return;
    }
    strongSelf->_latestPresentedFrame = frame;
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testCoreWaveAdmission &&
        strongSelf->_steadyUpdatesRunning &&
        strongSelf->_testCoreWaveAudioFrameValid) {
      if (strongSelf->_testCoreWaveActionStep == 10U &&
          strongSelf->_testCoreWaveResetSession != nil &&
          strongSelf->_session != strongSelf->_testCoreWaveResetSession &&
          frame.generation != strongSelf->_testCoreWaveResetGeneration) {
        const BOOL sameContent =
            [strongSelf->_testCoreWaveResetContentDigest
                isEqualToString:strongSelf->_session.contentDigest];
        const BOOL sameConfiguration =
            [strongSelf->_testCoreWaveResetConfigurationID
                isEqualToString:strongSelf->_session.activeConfigurationID];
        const BOOL verified = sameContent && sameConfiguration &&
            [strongSelf verifyCoreWavePresentationForSession:strongSelf->_session
                                                       frame:frame];
        if (!verified) {
          lf_append_test_progress([NSString stringWithFormat:
              @"core-wave-admission: hard-reset identity content=%d configuration=%d\n",
              sameContent, sameConfiguration]);
          [strongSelf failCoreWaveAdmission:@"hard-reset-route-or-presentation"];
          return;
        }
        strongSelf->_testCoreWaveActionStep = 11U;
        lf_append_test_progress(
            @"core-wave-admission: hard-reset=profile,configuration,content,presentation-preserved result=pass\n");
      } else if (strongSelf->_testCoreWaveActionStep == 0U &&
                 !strongSelf->_testCoreWaveCaptureRequested &&
                 frame.generation !=
                     strongSelf->_testCoreWavePreviousSelectionGeneration) {
        if (![strongSelf verifyCoreWavePresentationForSession:presentedSession
                                                        frame:frame]) {
          [strongSelf failCoreWaveAdmission:@"profile-presentation-contract"];
          return;
        }
        NSString *label = nil;
        switch (strongSelf->_testCoreWaveSystemIndex) {
          case 0U: label = @"sms"; break;
          case 1U: label = @"gg"; break;
          case 2U: label = @"genesis-linear"; break;
          case 3U: label = @"genesis-sram"; break;
          default: break;
        }
        if (label == nil) {
          [strongSelf failCoreWaveAdmission:@"capture-window-unavailable"];
          return;
        }
        strongSelf->_testCoreWaveCaptureRequested = YES;
        lf_append_test_progress([NSString
            stringWithFormat:
                @"core-wave-capture-request: label=%@ source=app-rgba\n",
                label]);
      }
    }
#endif
#if defined(LF_HOST_DIAGNOSTICS)
    [strongSelf diagnosticsCaptureAppFrameIfNeeded:frame];
#endif
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
    if ((strongSelf.testNESPlayback || strongSelf.testNESInteraction) &&
        frame.sequence == 1U &&
        strongSelf->_testNESCountedGeneration != frame.generation) {
      strongSelf->_testNESCountedGeneration = frame.generation;
      ++strongSelf->_testNESOpenedSessions;
      if (![strongSelf verifyNESPresentationForTest]) {
        strongSelf->_testFlowFailed = YES;
        strongSelf.exitCode = EXIT_FAILURE;
        [strongSelf requestDrainWithCompletion:^{
          [strongSelf->_window performClose:nil];
        }];
        return;
      }
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testProfilePlayer &&
        ![strongSelf verifyProfilePresentationForTest]) {
      strongSelf->_testFlowFailed = YES;
    }
#endif
    if ((strongSelf.testPanelFlow || strongSelf.testCliRetry ||
         strongSelf.testSchedulerRetry || strongSelf.testSteadyFailure) &&
        (![strongSelf->_window.title containsString:@"Ready:"] ||
         ![strongSelf->_window.accessibilityTitle
             isEqualToString:strongSelf->_window.title])) {
      strongSelf->_testFlowFailed = YES;
      lf_append_test_progress(@"test-assertion-failed: ready-state not presented\n");
    }
    if (strongSelf.testSchedulerRetry &&
        strongSelf->_testSchedulerFailedSession != nil &&
        strongSelf->_testSchedulerFailedSession != strongSelf->_session &&
        strongSelf->_testSchedulerRetryReadyCount == 0U) {
      ++strongSelf->_testSchedulerRetryReadyCount;
      NSString *readyTitle = strongSelf->_window.title;
      const LFHostContentFeedbackState readyState =
          strongSelf->_contentFeedbackState;
      const NSUInteger announcementsBefore =
          strongSelf->_testAccessibilityAnnouncements;
      const NSUInteger errorsBefore = strongSelf->_testSchedulerErrorsShown;
      [strongSelf handleSchedulerStart:NO
                                 error:strongSelf->_testSchedulerError
                               session:strongSelf->_testSchedulerFailedSession
                            generation:strongSelf->_testSchedulerGeneration
                               attempt:strongSelf->_testSchedulerAttempt];
      if (strongSelf->_errorAlert != nil ||
          ![strongSelf->_window.title isEqualToString:readyTitle] ||
          strongSelf->_contentFeedbackState != readyState ||
          strongSelf->_testAccessibilityAnnouncements != announcementsBefore ||
          strongSelf->_testSchedulerErrorsShown != errorsBefore) {
        strongSelf->_testFlowFailed = YES;
        lf_append_test_progress(@"test-assertion-failed: stale-scheduler-completion-changed-retry-state\n");
      } else {
        lf_append_test_progress(@"scheduler-stale-completion: ignored\n");
      }
    }
    [strongSelf verifyAudioMuteAfterReadyForTest];
#endif
    if (!strongSelf->_steadyUpdatesStarted) {
      strongSelf->_steadyUpdatesStarted = YES;
#if defined(LF_MACOS_HOST_TESTING)
      if (strongSelf.testPanelFlow || strongSelf.testCliRetry ||
          strongSelf.testSchedulerRetry || strongSelf.testSteadyFailure) {
        lf_append_test_progress(@"steady-start: requested\n");
      }
#endif
      LFHostSession *startedSession = strongSelf->_session;
      __weak LFHostSession *weakStartedSession = startedSession;
      __weak LFHostApplicationDelegate *weakApplication = strongSelf;
      const uint64_t startedAttempt = strongSelf->_contentAttempt;
      const uint64_t startedGeneration = frame.generation;
      if (![startedSession setSteadyUpdateFailureHandler:
              ^(NSError *failure) {
                LFHostApplicationDelegate *failedSelf = weakApplication;
                LFHostSession *failedSession = weakStartedSession;
                if (failedSelf != nil && failedSession != nil) {
                  [failedSelf handlePlaybackEnd:failure
                                        session:failedSession
                                     generation:startedGeneration
                                        attempt:startedAttempt];
                }
              }]) {
        NSError *error = [NSError
            errorWithDomain:LFHostSessionErrorDomain
                       code:LFHostSessionErrorScheduler
                   userInfo:@{NSLocalizedDescriptionKey:
                                  @"The profile scheduler could not start."}];
        [strongSelf handleSchedulerStart:NO
                                    error:error
                                  session:startedSession
                               generation:startedGeneration
                                  attempt:startedAttempt];
        return;
      }
      [startedSession
          startSteadyUpdatesWithCompletion:^(BOOL success, NSError *error) {
            LFHostApplicationDelegate *completedSelf = weakSelf;
#if defined(LF_MACOS_HOST_TESTING)
            if (completedSelf != nil &&
                (completedSelf.testPanelFlow || completedSelf.testCliRetry ||
                 completedSelf.testSchedulerRetry ||
                 completedSelf.testSteadyFailure)) {
              lf_append_test_progress(success
                                          ? @"steady-start: success\n"
                                          : @"steady-start: failed\n");
            }
#endif
            if (completedSelf == nil) {
              return;
            }
            [completedSelf handleSchedulerStart:success
                                           error:error
                                         session:startedSession
                                      generation:startedGeneration
                                         attempt:startedAttempt];
          }];
      return;
    }
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
    if (strongSelf.testNESInteraction) {
      if (strongSelf->_testNESOpenedSessions == 1U &&
          !strongSelf->_testNESReplacementCancelStarted && frame.sequence >= 2U) {
        if (!strongSelf->_testNESFixtureSelectionLifecycleChecked) {
          return;
        }
        const BOOL sheetReleased =
            strongSelf->_window.attachedSheet == nil &&
            strongSelf->_testNESFixtureSelectionReleasedSheet;
        lf_append_test_progress(sheetReleased
            ? @"nes-interaction: fixture-selection-sheet=detached-before-replacement\n"
            : @"nes-interaction: fixture-selection-sheet=stale-before-replacement result=fail\n");
        if (!sheetReleased) {
          strongSelf->_testFlowFailed = YES;
          strongSelf.exitCode = EXIT_FAILURE;
          [strongSelf requestDrainWithCompletion:^{
            [strongSelf->_window performClose:nil];
          }];
          return;
        }
        strongSelf->_testNESReplacementSession = strongSelf->_session;
        strongSelf->_testNESReplacementGeneration = strongSelf->_activeGeneration;
        strongSelf->_testNESReplacementSequence = frame.sequence;
        strongSelf->_testNESReplacementCancelStarted = YES;
        const BOOL opened = [strongSelf verifyOpenActionForTest:
            @"nes-command-o-replacement" enabled:YES
            pressKeyEquivalent:YES activePanel:nil];
        if (!opened) {
          strongSelf->_testFlowFailed = YES;
          strongSelf.exitCode = EXIT_FAILURE;
          [strongSelf requestDrainWithCompletion:^{
            [strongSelf->_window performClose:nil];
          }];
        } else {
          lf_append_test_progress(
              @"nes-interaction: command-o-opened-replacement-picker\n");
        }
        return;
      }
      if (strongSelf->_testNESReplacementCancelStarted &&
          !strongSelf->_testNESReplacementCancelCompleted) {
        return;
      }
      if (strongSelf->_testNESOpenedSessions >= 2U &&
          strongSelf->_testNESRetrySelected &&
          strongSelf->_testNESNeutralFrameObserved) {
        if (!strongSelf->_testNESOraclePassed ||
            !strongSelf->_testNESAudioFrameValid ||
            strongSelf->_testNESErrorsVerified !=
                strongSelf.testFailurePaths.count ||
            !strongSelf->_testNESReplacementCancelPassed ||
            strongSelf->_testFlowFailed) {
          strongSelf->_testFlowFailed = YES;
          strongSelf.exitCode = EXIT_FAILURE;
          lf_append_test_progress(
              @"nes-interaction: recovery-oracle=failed\n");
          [strongSelf requestDrainWithCompletion:^{
            [strongSelf->_window performClose:nil];
          }];
          return;
        }
        if (!strongSelf->_audioPlaybackWaitScheduled) {
          lf_append_test_progress(
              @"nes-interaction: retry=frame-ready errors=typed,retryable audio=awaiting result=pending\n");
          [strongSelf waitForAudioPlaybackThenClose];
        }
        return;
      }
      return;
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testPlayerFullScreen &&
        strongSelf->_testFullScreenPhase == 0U) {
      [strongSelf continueFullScreenTestAfterFrame:frame];
      return;
    }
    if (strongSelf.testProfilePlayer) {
      if (strongSelf->_testProfileReadyCount == 1U &&
          strongSelf->_session.selectedProfileKind == LFHostProfileKindDMG &&
          !strongSelf->_testProfileReplacementStarted) {
        strongSelf->_testProfileReplacementStarted = YES;
        strongSelf->_testProfileReplacementSession = strongSelf->_session;
        strongSelf->_testProfileReplacementGeneration =
            strongSelf->_activeGeneration;
        strongSelf->_testProfileReplacementSequence = frame.sequence;
        lf_append_test_progress(
            @"profile-replacement-cancel: session-ready open=started\n");
        [strongSelf openContent:nil];
        return;
      }
      if (strongSelf->_testProfileReplacementStarted &&
          !strongSelf->_testProfileReplacementCancelPassed &&
          strongSelf->_session == strongSelf->_testProfileReplacementSession) {
        return;
      }
      if (strongSelf->_testProfileReadyCount == 2U &&
          strongSelf->_session.selectedProfileKind == LFHostProfileKindA78 &&
          !strongSelf->_testProfileA78ToDMGStarted) {
        strongSelf->_testProfileA78ToDMGStarted = YES;
        lf_append_test_progress(
            @"profile-replacement: a78-ready next=dmg\n");
        [strongSelf openContent:nil];
        return;
      }
      if (strongSelf->_testProfileReadyCount == 3U &&
          strongSelf->_session.selectedProfileKind == LFHostProfileKindDMG &&
          !strongSelf->_testProfileFinalDMGReady) {
        strongSelf->_testProfileFinalDMGReady = YES;
        lf_append_test_progress(
            @"profile-player: final-dmg-ready controls=pass view=pass\n");
      }
    }
    if (strongSelf.testPanelFlow &&
        !strongSelf->_testReplacementCancelStarted &&
        strongSelf->_testSelections ==
            strongSelf.testFailurePaths.count + 1U) {
      strongSelf->_testReplacementCancelStarted = YES;
      strongSelf->_testReplacementSession = strongSelf->_session;
      strongSelf->_testReplacementGeneration =
          strongSelf->_activeGeneration;
      strongSelf->_testReplacementAdvanceCount =
          strongSelf->_testAdvancesStarted;
      lf_append_test_progress(
          @"replacement-picker: session-ready open=started\n");
      [strongSelf openContent:nil];
      return;
    }
    if (strongSelf.testPanelFlow &&
        strongSelf->_testReplacementCancelStarted &&
        !strongSelf->_testReplacementCancelCompleted) {
      return;
    }
    if (strongSelf.testPanelFlow &&
        strongSelf->_testReplacementCancelCompleted &&
        !strongSelf->_testSelectJourneyStarted) {
      const BOOL readySelectAction =
          strongSelf->_testReplacementCancelPassed &&
          [strongSelf verifyGameSelectMenuForTest] &&
          strongSelf->_selectMenuItem.isEnabled &&
          [strongSelf canSelectGame];
      if (!readySelectAction) {
        strongSelf->_testFlowFailed = YES;
        strongSelf->_testSelectJourneyComplete = YES;
        lf_append_test_progress(
            @"test-assertion-failed: Select was not enabled after ready retry\n");
      } else {
        @synchronized(strongSelf) {
          strongSelf->_testSelectJourneyStarted = YES;
        }
        const BOOL sent = [NSApp sendAction:strongSelf->_selectMenuItem.action
                                         to:strongSelf->_selectMenuItem.target
                                       from:strongSelf->_selectMenuItem];
        if (!sent) {
          strongSelf->_testFlowFailed = YES;
          strongSelf->_testSelectJourneyComplete = YES;
          lf_append_test_progress(
              @"test-assertion-failed: AppKit did not dispatch Game Select\n");
        } else {
          lf_append_test_progress(
              @"select-menu-test: AppKit action=dispatched result=pass\n");
        }
      }
      return;
    }
    if (strongSelf.testPanelFlow &&
        strongSelf->_testSelectJourneyStarted) {
      BOOL asserted = NO;
      BOOL released = NO;
      BOOL pauseRequested = NO;
      BOOL journeyComplete = NO;
      @synchronized(strongSelf) {
        asserted = strongSelf->_testSelectAssertedAdvance;
        released = strongSelf->_testSelectReleasedAdvance;
        pauseRequested = strongSelf->_testSelectPauseRequested;
        journeyComplete = strongSelf->_testSelectJourneyComplete;
      }
      if (!journeyComplete && asserted && released && !pauseRequested) {
        const BOOL pauseReady = [strongSelf canPauseGame] &&
            strongSelf->_pauseMenuItem.isEnabled &&
            strongSelf->_selectMenuItem.isEnabled &&
            [strongSelf verifyGameSelectMenuForTest];
        if (!pauseReady) {
          strongSelf->_testFlowFailed = YES;
          strongSelf->_testSelectJourneyComplete = YES;
          lf_append_test_progress(
              @"test-assertion-failed: Pause action unavailable after Select release\n");
        } else {
          @synchronized(strongSelf) {
            strongSelf->_testSelectPauseRequested = YES;
          }
          const BOOL sent = [NSApp sendAction:strongSelf->_pauseMenuItem.action
                                           to:strongSelf->_pauseMenuItem.target
                                         from:strongSelf->_pauseMenuItem];
          if (!sent) {
            strongSelf->_testFlowFailed = YES;
            strongSelf->_testSelectJourneyComplete = YES;
            lf_append_test_progress(
                @"test-assertion-failed: AppKit did not dispatch Pause\n");
          } else {
            lf_append_test_progress(
                @"select-menu-test: AppKit Pause action=dispatched\n");
          }
        }
        return;
      }
      if (!journeyComplete) {
        return;
      }
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf->_closeRequested || strongSelf.closeAfterPresentations == 0U ||
        strongSelf->_gameView.completedPresentations <
            strongSelf.closeAfterPresentations) {
      return;
    }
    if ((strongSelf.testProfilePlayer &&
         !strongSelf->_testProfileFinalDMGReady) ||
        (strongSelf.testPlayerFullScreen &&
         strongSelf->_testFullScreenPhase != 5U)) {
      return;
    }
#if defined(LF_HOST_EXPERIMENTAL_NES)
    BOOL replayCompletedSnapshot = NO;
    BOOL replayFailedSnapshot = NO;
    if (strongSelf.testNESReplayPath.length > 0U) {
      @synchronized(strongSelf) {
        replayCompletedSnapshot = strongSelf->_testNESReplayCompleted;
        replayFailedSnapshot = strongSelf->_testNESReplayFailed;
      }
      if (!replayCompletedSnapshot && !replayFailedSnapshot) {
        return;
      }
    }
#endif
    if ((strongSelf.testProductionView || strongSelf.testNESPlayback) &&
        ![lf_live_audio_output hasDataPlayedBack]) {
      BOOL replay = NO;
#if defined(LF_HOST_EXPERIMENTAL_NES)
      replay = strongSelf.testNESReplayPath.length > 0U;
#endif
      BOOL replayFailed = NO;
#if defined(LF_HOST_EXPERIMENTAL_NES)
      replayFailed = replay &&
          (!replayCompletedSnapshot || replayFailedSnapshot);
#endif
      const BOOL legacyPlaybackFailed = !replay &&
          (!strongSelf->_testNESOraclePassed ||
           !strongSelf->_testNESNeutralFrameObserved ||
           !strongSelf->_testNESAudioFrameValid);
      if (strongSelf.testNESPlayback &&
          (replayFailed || legacyPlaybackFailed ||
           strongSelf->_testFlowFailed)) {
        strongSelf.exitCode = EXIT_FAILURE;
      }
      [strongSelf waitForAudioPlaybackThenClose];
      return;
    }
    if (strongSelf.testSteadyFailure) {
      if (frame.sequence == 1U) {
        lf_append_test_progress(
            @"steady-failure-test: initial-close=deferred-until-alert\n");
      }
      return;
    }
    [strongSelf->_window performClose:nil];
#endif
  };
#if defined(LF_HOST_DIAGNOSTICS)
  /* Detect incomplete evidence on the shipped launch path, before the initial
     content-open branch, so the one-offer recovery alert is presented first and
     no second sheet competes with the picker. */
  [self detectIncompleteDiagnosticsEvidence];
#endif
#if defined(LF_HOST_COLECOLOCO)
  NSString *launchFirmwarePath = self.launchColecoFirmwarePath;
  if (launchFirmwarePath.length > 0U) {
    NSError *firmwareError = nil;
    NSData *firmware =
        LFHostReadColecoVisionFirmwareAtPath(launchFirmwarePath,
                                              &firmwareError);
    if (firmware == nil) {
      [self showColecoPreflightError:firmwareError];
      return;
    }
    _colecoFirmwareBytes = firmware;
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if (self.contentPath.length > 0U) {
    [self beginOpenContentAtPath:self.contentPath];
  } else
#if defined(LF_HOST_DIAGNOSTICS)
  if (_incompleteDiagnosticsOfferQueue.count > 0U) {
    [self presentNextIncompleteDiagnosticsOffer];
  } else
#endif
  {
    [self showOpenPanel];
  }
#if defined(LF_HOST_DIAGNOSTICS)
  if (self.testDiagnosticsMode != LFHostTestDiagnosticsModeNone) {
    [self startDiagnosticsTestDriver];
  }
#endif
  if (self.testScreenshotMode != LFHostTestScreenshotModeNone) {
    [self startScreenshotTestDriver];
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testVideoMode != LFHostTestVideoModeNone) {
    [self startVideoTestDriver];
  }
#endif
#else
  if (self.launchContentPath.length > 0U) {
#if defined(LF_HOST_COLECOLOCO)
    if ([self.launchContentPath.pathExtension caseInsensitiveCompare:@"col"] == NSOrderedSame) {
      [self beginOpenContentAtPath:self.launchContentPath];
      return;
    }
#endif
    [self beginOpenContentAtPath:self.launchContentPath
                     genesisSRAM:self.launchGenesisSRAM
                  consumePending:NO];
  } else {
#if defined(LF_HOST_DIAGNOSTICS)
    if (_incompleteDiagnosticsOfferQueue.count > 0U) {
      [self presentNextIncompleteDiagnosticsOffer];
    } else
#endif
    {
    [self showOpenPanel];
    }
  }
#endif
}
- (void)postAccessibilityAnnouncement:(NSString *)announcement
                              priority:(NSAccessibilityPriorityLevel)priority {
  if (announcement.length == 0U) {
    return;
  }
  NSAccessibilityPostNotificationWithUserInfo(
      NSApp, NSAccessibilityAnnouncementRequestedNotification,
      @{NSAccessibilityAnnouncementKey : announcement,
        NSAccessibilityPriorityKey : @(priority)});
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testCoreWaveAdmission || self.testPanelFlow ||
      self.testProfilePlayer || self.testPlayerFullScreen ||
      self.testNESPlayback || self.testNESInteraction || self.testCliRetry ||
      self.testSchedulerRetry || self.testSteadyFailure ||
      self.testDiagnosticsMode != LFHostTestDiagnosticsModeNone ||
      self.testScreenshotMode != LFHostTestScreenshotModeNone ||
      self.testVideoMode != LFHostTestVideoModeNone) {
    ++_testAccessibilityAnnouncements;
    _testLastAccessibilityAnnouncement = [announcement copy];
    _testLastAccessibilityAnnouncementPriority = priority;
    /* The content-ready announcement is the only one carrying a content name,
       so capture journeys log it as fixed text. */
    if ((self.testScreenshotMode != LFHostTestScreenshotModeNone ||
         self.testVideoMode != LFHostTestVideoModeNone) &&
        [announcement hasPrefix:@"Ready: "]) {
      lf_append_test_progress([NSString
          stringWithFormat:@"announcement: count=%lu text=Ready: [redacted]\n",
                           (unsigned long)_testAccessibilityAnnouncements]);
    } else {
      lf_append_test_progress([NSString
          stringWithFormat:@"announcement: count=%lu text=%@\n",
                               (unsigned long)_testAccessibilityAnnouncements,
                               announcement]);
    }
  }
#endif
}
- (BOOL)publishContentFeedback:(LFHostContentFeedbackState)state
                    generation:(uint64_t)generation
                      basename:(NSString *)basename
                   announcement:(BOOL)announcement {
  NSAssert([NSThread isMainThread], @"content feedback must be published on AppKit");
  if (_window == nil || _closeRequested || generation != _contentAttempt) {
    return NO;
  }
  NSString *title = nil;
  NSString *announcementText = nil;
  switch (state) {
    case LFHostContentFeedbackNoContent:
      title = @"libfuturo — No content";
      announcementText = @"No content is open.";
      basename = nil;
      break;
    case LFHostContentFeedbackOpening:
      title = @"libfuturo — Opening";
      announcementText = @"Opening content.";
      break;
    case LFHostContentFeedbackReady:
      if (basename.length == 0U) {
        return NO;
      }
      title = [NSString stringWithFormat:@"libfuturo — Ready: %@", basename];
      announcementText = [NSString stringWithFormat:@"Ready: %@", basename];
      break;
    case LFHostContentFeedbackStopped:
      title = @"libfuturo — Playback stopped";
      announcementText =
          @"Playback stopped. The console stopped running this game. Choose Open to play another game.";
      basename = nil;
      break;
    case LFHostContentFeedbackUninitialized:
      return NO;
  }
  const BOOL basenameMatches =
      _contentBasename == nil
          ? basename == nil
          : basename != nil && [_contentBasename isEqualToString:basename];
  const BOOL changed = _contentFeedbackState != state || !basenameMatches;
  if (!changed) {
    return YES;
  }
  _contentFeedbackState = state;
  _contentBasename = [basename copy];
  _window.title = title;
  _window.accessibilityTitle = title;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
      self.testCliRetry || self.testSchedulerRetry) {
    ++_testFeedbackTransitions;
    if (state == LFHostContentFeedbackReady) {
      ++_testReadyTransitions;
    }
    lf_append_test_progress([NSString
        stringWithFormat:@"feedback: state=%lu title=%@ generation=%llu\n",
                             (unsigned long)state, title,
                             (unsigned long long)generation]);
  }
#endif
  if (announcement) {
    [self postAccessibilityAnnouncement:announcementText
                                priority:state == LFHostContentFeedbackReady
                                             ? NSAccessibilityPriorityMedium
                                             : NSAccessibilityPriorityHigh];
  }
  [self updateOpenAction];
  return YES;
}
- (BOOL)canOpenContent {
  return !_opening && _contentFeedbackState != LFHostContentFeedbackOpening &&
         !_videoReplacementFinalizePending && !_closeRequested &&
         _openPanel == nil && _errorAlert == nil
#if defined(LF_HOST_COLECOLOCO)
         && _colecoFirmwarePanel == nil
#endif
      ;
}
- (BOOL)canOperateGame {
  return _session != nil && !_opening && !_closeRequested &&
         _openPanel == nil && _errorAlert == nil &&
         _contentFeedbackState == LFHostContentFeedbackReady &&
         _readyAttempt == _contentAttempt && _activeGeneration != 0U &&
         _readyGeneration == _activeGeneration;
}
- (BOOL)canTakeScreenshot {
  return [self canOperateGame] && _latestPresentedFrame != nil;
}
- (NSURL *)screenshotDestinationDirectoryURL {
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testScreenshotRootPath.length > 0U) {
    return [NSURL fileURLWithPath:self.testScreenshotRootPath
                      isDirectory:YES];
  }
#endif
  return [LFHostCapture defaultDestinationDirectoryURL];
}
/* Publishes the finalize status. It has no clear timer of its own, so it voids
   an earlier status's pending clear and takes that status's Reveal down. */
- (void)presentVideoSavingStatus {
  ++_transientStatusGeneration;
  _transientStatusText = @"Saving recording…";
  _transientStatusKind = LFHostTransientStatusKindVideo;
  _screenshotRevealButton.hidden = YES;
  [self updateAudioMuteControl];
}
/* Schedules the footer status to clear back to the base text unless a newer
   save or failure has already superseded this generation. */
- (void)scheduleTransientStatusClear {
  const NSUInteger generation = ++_transientStatusGeneration;
#if defined(LF_MACOS_HOST_TESTING)
  const NSTimeInterval delay = _screenshotStatusClearDuration;
#else
  const NSTimeInterval delay = 5.0;
#endif
  __weak LFHostApplicationDelegate *weakSelf = self;
  dispatch_after(
      dispatch_time(DISPATCH_TIME_NOW,
                    (int64_t)(delay * (double)NSEC_PER_SEC)),
      dispatch_get_main_queue(), ^{
        LFHostApplicationDelegate *strongSelf = weakSelf;
        if (strongSelf == nil ||
            strongSelf->_transientStatusGeneration != generation) {
          return;
        }
        if (strongSelf->_videoRecordingFinalizing &&
            !strongSelf->_videoFinalizeSilent) {
          /* This status replaced the saving one and the finalize goes on. */
          [strongSelf presentVideoSavingStatus];
          return;
        }
        strongSelf->_transientStatusText = nil;
        strongSelf->_transientStatusKind = LFHostTransientStatusKindNone;
        strongSelf->_screenshotRevealButton.hidden = YES;
        [strongSelf updateAudioMuteControl];
#if defined(LF_MACOS_HOST_TESTING)
        lf_append_test_progress(
            @"screenshot-test: status=cleared-to-base\n");
#endif
      });
}
- (void)publishScreenshotSavedStatusForFileURL:(NSURL *)fileURL {
  if (fileURL.lastPathComponent.length == 0U) {
    return;
  }
  _lastScreenshotFileURL = fileURL;
  _transientStatusText =
      [NSString stringWithFormat:@"Screenshot saved as %@",
                                 fileURL.lastPathComponent];
  _transientStatusKind = LFHostTransientStatusKindScreenshot;
  _screenshotRevealButton.action = @selector(revealLastScreenshot:);
  _screenshotRevealButton.target = self;
  _screenshotRevealButton.accessibilityLabel =
      @"Reveal screenshot in Finder";
  _screenshotRevealButton.hidden = NO;
  [self updateAudioMuteControl];
  [self postAccessibilityAnnouncement:_transientStatusText
                              priority:NSAccessibilityPriorityMedium];
  [self scheduleTransientStatusClear];
}
- (void)presentScreenshotFailure:(NSError *)error {
  NSString *text = @"Screenshot could not be saved";
  if ([error.domain isEqualToString:LFHostCaptureErrorDomain]) {
    switch ((LFHostCaptureErrorCode)error.code) {
      case LFHostCaptureErrorDestinationInvalid:
        text = @"Screenshot unavailable: folder could not be written";
        break;
      case LFHostCaptureErrorEncodeFailure:
        text = @"Screenshot could not be encoded";
        break;
      case LFHostCaptureErrorWriteFailure:
        text = @"Screenshot could not be saved";
        break;
      case LFHostCaptureErrorNotEnoughSpace:
        text = @"Screenshot could not be saved: not enough space";
        break;
      case LFHostCaptureErrorSurfaceInvalid:
        text = @"Screenshot could not be saved";
        break;
    }
  }
  _transientStatusText = text;
  _transientStatusKind = LFHostTransientStatusKindScreenshot;
  _screenshotRevealButton.hidden = YES;
  [self updateAudioMuteControl];
  [self postAccessibilityAnnouncement:text
                              priority:NSAccessibilityPriorityHigh];
  [self scheduleTransientStatusClear];
}
- (void)takeScreenshot:(id)sender {
  (void)sender;
  if (![self canTakeScreenshot] || _capture == nil) {
    return;
  }
  LFHostFrame *frame = _latestPresentedFrame;
  LFHostCapture *capture = _capture;
  LFHostSession *session = _session;
  NSString *profileToken = session.captureProfileToken;
  if (profileToken.length == 0U) {
    profileToken =
        LFHostCaptureTokenForProfileKind(_presentationProfileKind);
  }
  NSURL *directoryURL = [self screenshotDestinationDirectoryURL];
  __weak LFHostApplicationDelegate *weakSelf = self;
  [capture saveScreenshotForSurface:frame.displaySurface
                       profileToken:profileToken
                       directoryURL:directoryURL
                         completion:^(BOOL success, NSURL *fileURL,
                                      NSError *error) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    if (success && fileURL.lastPathComponent.length > 0U) {
      [strongSelf publishScreenshotSavedStatusForFileURL:fileURL];
    } else {
      [strongSelf presentScreenshotFailure:error];
    }
  }];
}
- (void)copyScreenshot:(id)sender {
  (void)sender;
  if (![self canTakeScreenshot] || _capture == nil) {
    return;
  }
  LFHostFrame *frame = _latestPresentedFrame;
  LFHostCapture *capture = _capture;
  __weak LFHostApplicationDelegate *weakSelf = self;
  [capture copyScreenshotForSurface:frame.displaySurface
                         completion:^(BOOL success, NSData *pngData,
                                      NSError *error) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    if (!success || pngData.length == 0U) {
      [strongSelf presentScreenshotFailure:error];
      return;
    }
    NSPasteboard *pasteboard = nil;
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testPasteboardName.length > 0U) {
      pasteboard =
          [NSPasteboard pasteboardWithName:strongSelf.testPasteboardName];
    }
#endif
    if (pasteboard == nil) {
      pasteboard = [NSPasteboard generalPasteboard];
    }
    [pasteboard clearContents];
    if (![pasteboard setData:pngData forType:NSPasteboardTypePNG]) {
      NSError *pasteboardError = [NSError
          errorWithDomain:LFHostCaptureErrorDomain
                     code:LFHostCaptureErrorWriteFailure
                 userInfo:nil];
      [strongSelf presentScreenshotFailure:pasteboardError];
      return;
    }
    NSData *readBack = [pasteboard dataForType:NSPasteboardTypePNG];
    if (readBack.length != pngData.length ||
        ![readBack isEqualToData:pngData]) {
      NSError *pasteboardError = [NSError
          errorWithDomain:LFHostCaptureErrorDomain
                     code:LFHostCaptureErrorWriteFailure
                 userInfo:nil];
      [strongSelf presentScreenshotFailure:pasteboardError];
      return;
    }
    [strongSelf postAccessibilityAnnouncement:@"Screenshot copied."
                                      priority:NSAccessibilityPriorityMedium];
  }];
}
- (void)revealLastScreenshot:(id)sender {
  (void)sender;
  if (_lastScreenshotFileURL == nil) {
    return;
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (_screenshotRevealRecorder != nil) {
    _screenshotRevealRecorder(_lastScreenshotFileURL.path);
    return;
  }
#endif
  [[NSWorkspace sharedWorkspace]
      activateFileViewerSelectingURLs:@[ _lastScreenshotFileURL ]];
}
- (NSURL *)videoDestinationDirectoryURL {
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testVideoRootPath.length > 0U) {
    return [NSURL fileURLWithPath:self.testVideoRootPath isDirectory:YES];
  }
#endif
  NSArray<NSString *> *movies = NSSearchPathForDirectoriesInDomains(
      NSMoviesDirectory, NSUserDomainMask, YES);
  if (movies.count > 0U) {
    return [[NSURL fileURLWithPath:movies.firstObject isDirectory:YES]
        URLByAppendingPathComponent:@"LibFuturo" isDirectory:YES];
  }
  return [[self screenshotDestinationDirectoryURL]
      URLByAppendingPathComponent:@"../Movies/LibFuturo" isDirectory:YES];
}
- (NSString *)videoElapsedClockString {
  uint64_t seconds = 0U;
  LFHostVideoRecorder *recorder = _videoRecorder;
  if (recorder != nil) {
    LFHostVideoRecorderSnapshot *snapshot = [recorder snapshot];
    if (snapshot != nil) {
      seconds = snapshot.elapsedSeconds;
    }
  }
  if (seconds > 600U) {
    seconds = 600U;
  }
  return [NSString stringWithFormat:@"%02llu:%02llu",
                                    (unsigned long long)(seconds / 60U),
                                    (unsigned long long)(seconds % 60U)];
}
- (NSString *)videoRecordingIndicatorText {
  LFHostVideoRecorder *recorder = _videoRecorder;
  /* A stopping or finished recorder is still set while its status is
     published; the status replaces the segment (D-09). */
  if (recorder == nil || !_videoRecordingActive || _videoRecordingFinalizing) {
    return nil;
  }
  LFHostVideoRecorderSnapshot *snapshot = [recorder snapshot];
  if (snapshot == nil || !snapshot.firstSampleAccepted) {
    return nil;
  }
  NSString *clock = [self videoElapsedClockString];
  return _videoRecordingPaused
             ? [NSString stringWithFormat:@"● Recording Paused %@", clock]
             : [NSString stringWithFormat:@"● Recording %@", clock];
}
- (void)refreshVideoRecordingMenuState {
  if (_videoMenuItem == nil) {
    return;
  }
  NSString *title = (_videoRecordingActive && !_videoRecordingFinalizing)
                        ? @"Stop Video Recording"
                        : @"Start Video Recording";
  _videoMenuItem.title = title;
  _videoMenuItem.accessibilityLabel = title;
  [_gameMenu update];
  [self updateOpenAction];
}
- (void)lf_clearRecordingOpenPending {
  /* The flag marks a replacement finalize whose new open has not reached
     Ready. Any open attempt that terminates without Ready, and final teardown,
     must reset it so the Start action reflects an idle recorder again. */
  if (_recordingOpenPending) {
    _recordingOpenPending = NO;
    [self refreshVideoRecordingMenuState];
  }
}
- (void)videoElapsedTick:(NSTimer *)timer {
  (void)timer;
  LFHostVideoRecorder *recorder = _videoRecorder;
  if (recorder == nil) {
    return;
  }
  LFHostVideoRecorderSnapshot *snapshot = [recorder snapshot];
  if (snapshot == nil) {
    return;
  }
  if (snapshot.state == LFHostVideoRecordingStateFinalizing) {
    if (_videoFinalizeSilent) {
      return;
    }
    const LFHostVideoRecordingStopReason reason = snapshot.terminalReason;
    if (reason == LFHostVideoRecordingStopReasonUser ||
        reason == LFHostVideoRecordingStopReasonDurationLimit ||
        reason == LFHostVideoRecordingStopReasonSizeLimit ||
        reason == LFHostVideoRecordingStopReasonFailure) {
      if (!_videoRecordingFinalizing) {
        _videoRecordingFinalizing = YES;
        [self refreshVideoRecordingMenuState];
      }
      if (_transientStatusText == nil ||
          _transientStatusKind != LFHostTransientStatusKindVideo) {
        [self presentVideoSavingStatus];
      }
    }
    return;
  }
  if (snapshot.state == LFHostVideoRecordingStateFinished) {
    return;
  }
  [self updateAudioMuteControl];
}
#if defined(LF_HOST_DIAGNOSTICS)
- (void)videoObserverEvent:(LFHostSessionEvent)event
                     frame:(nullable LFHostFrame *)frame
              audioSamples:(nullable NSData *)audioSamples
     audioCapacitySamples:(NSUInteger)audioCapacitySamples {
  LFHostVideoRecorder *recorder = _videoRecorder;
  if (recorder == nil) {
    return;
  }
  switch (event) {
    case LFHostSessionEventAdvanceFinished:
      [recorder appendFrame:frame
               audioSamples:audioSamples
      audioCapacitySamples:audioCapacitySamples];
      break;
    case LFHostSessionEventInputSampled:
      __atomic_add_fetch(&_videoInputSampledCount, 1U, __ATOMIC_RELAXED);
      break;
    case LFHostSessionEventAudioSubmitted:
      __atomic_add_fetch(&_videoAudioSubmittedCount, 1U, __ATOMIC_RELAXED);
      break;
    default:
      break;
  }
}
#endif
- (void)startVideoRecording {
  if (![self canStartVideoRecording] || _latestPresentedFrame == nil) {
    return;
  }
  LFDisplaySurface *surface = _latestPresentedFrame.displaySurface;
  if (surface == nil) {
    return;
  }
  _videoRecordingTerminalClaimed = NO;
  _videoFinalizeSilent = NO;
  _videoLastTerminalError = nil;
  _videoLastTerminalFileURL = nil;
  LFHostVideoRecorderConfiguration *configuration =
      [[LFHostVideoRecorderConfiguration alloc] init];
  configuration.width = surface.width;
  configuration.height = surface.height;
  configuration.channelCount =
      lf_live_audio_output != nil ? lf_live_audio_output.channelCount : 0U;
  configuration.profileKind = _presentationProfileKind;
  uint32_t numerator = _session.presentationRateNumerator;
  uint32_t denominator = _session.presentationRateDenominator;
  if (numerator == 0U || denominator == 0U) {
    numerator = 60U;
    denominator = 1U;
  }
  configuration.presentationRateNumerator = numerator;
  configuration.presentationRateDenominator = denominator;
  const double nominalFPS =
      (double)numerator / (double)denominator;
  configuration.nominalFPS = nominalFPS > 0.0 ? (NSInteger)llround(nominalFPS)
                                              : 60;
  configuration.destinationDirectoryURL = [self videoDestinationDirectoryURL];
  NSString *profileToken = _session.captureProfileToken;
  if (profileToken.length == 0U) {
    profileToken =
        LFHostCaptureTokenForProfileKind(_presentationProfileKind);
  }
  configuration.profileToken = profileToken;
  configuration.durationLimitSeconds = 600.0;
  configuration.sizeLimitBytes = UINT64_C(2147483648);
  configuration.finalizeTimeoutSeconds = 10.0;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testVideoDurationSeconds > 0.0) {
    configuration.durationLimitSeconds = self.testVideoDurationSeconds;
  }
  if (self.testVideoSizeBytes > 0U) {
    configuration.sizeLimitBytes = self.testVideoSizeBytes;
  }
#endif
  _videoDurationLimitSeconds = configuration.durationLimitSeconds;
  _videoSizeLimitBytes = configuration.sizeLimitBytes;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  if (recorder == nil) {
    [self presentVideoRecordingFailure:error];
    return;
  }
  if (_transientStatusKind == LFHostTransientStatusKindVideo) {
    /* The previous recording's status is too long to sit beside the new
       indicator. */
    _transientStatusText = nil;
    _transientStatusKind = LFHostTransientStatusKindNone;
    _screenshotRevealButton.hidden = YES;
  }
  _videoRecorder = recorder;
  _videoRecordingStarting = YES;
  _videoRecordingActive = NO;
  _videoRecordingPaused = NO;
  _videoRecordingFinalizing = NO;
#if defined(LF_MACOS_HOST_TESTING)
  switch (self.testVideoMode) {
    case LFHostTestVideoModeDiskFull:
      [recorder setDiskFullForTesting:YES];
      break;
    case LFHostTestVideoModeWriteFailure:
      [recorder setWriteFailureForTesting:YES];
      break;
    case LFHostTestVideoModeFinalizeTimeout:
      [recorder setFinalizeTimeoutForTesting:YES];
      break;
    case LFHostTestVideoModeReplacementFailure:
    case LFHostTestVideoModeReplacementSuperseded:
      [recorder setFinishFailureForTesting:YES];
      break;
    case LFHostTestVideoModeExclusivity:
    case LFHostTestVideoModeQuitStarting:
    case LFHostTestVideoModeReplacementStarting:
      [recorder setStartSetupDelayForTesting:1.5];
      break;
    case LFHostTestVideoModeDurationLimit:
    case LFHostTestVideoModeSizeLimit:
      [recorder setFinalizeDelayForTesting:1.0];
      break;
    case LFHostTestVideoModePaused:
      /* Long enough to outlast two 0.2 s status clears after Stop. */
      [recorder setFinalizeDelayForTesting:2.0];
      break;
    default:
      break;
  }
#endif
  __weak LFHostApplicationDelegate *weakSelf = self;
  [recorder setTerminalHandler:^(
                LFHostVideoRecordingStopReason reason,
                NSURL *_Nullable fileURL, NSError *_Nullable terminalError) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    [strongSelf handleVideoRecordingTerminalWithReason:reason
                                               fileURL:fileURL
                                                 error:terminalError];
  }];
  [self refreshVideoRecordingMenuState];
  [recorder startRecordingWithCompletion:^(BOOL success,
                                           NSError *_Nullable startError) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    strongSelf->_videoRecordingStarting = NO;
    if (strongSelf->_videoRecordingTerminalClaimed) {
      [strongSelf refreshVideoRecordingMenuState];
      return;
    }
    if (!success) {
      [strongSelf refreshVideoRecordingMenuState];
      [strongSelf presentVideoRecordingFailure:startError];
      return;
    }
    strongSelf->_videoRecordingActive = YES;
    /* A pause requested while the async start setup was in flight already
       reached the recorder, but the pause flag was only set for an already
       active recording. Mirror the session pause state so the footer shows
       Paused and the recorder drops submissions from the first frame. */
    strongSelf->_videoRecordingPaused = strongSelf->_sessionPaused;
    [recorder setSubmissionPaused:strongSelf->_sessionPaused];
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testVideoMode != LFHostTestVideoModeNone) {
      LFHostVideoRecorderSnapshot *snapshot = [recorder snapshot];
      const BOOL noSegment =
          [strongSelf->_statusLabel.stringValue rangeOfString:@"● Recording"]
              .location == NSNotFound;
      lf_append_test_progress([NSString
          stringWithFormat:@"video-test: indicator=pending accepted=%d "
                           @"no-segment=%d\n",
                           snapshot.firstSampleAccepted, noSegment]);
      if (!noSegment) {
        strongSelf->_videoTestFlowFailed = YES;
      }
    }
#endif
#if defined(LF_HOST_DIAGNOSTICS)
    LFHostVideoRecorder *activeRecorder = strongSelf->_videoRecorder;
    LFHostAppDiagnosticsObserver observer = ^(
        LFHostSessionEvent event, LFHostFrame *_Nullable frame,
        NSData *_Nullable audioSamples, NSUInteger audioCapacitySamples,
        uint32_t inputButtons) {
      (void)inputButtons;
      LFHostApplicationDelegate *observerSelf = weakSelf;
      if (observerSelf == nil || activeRecorder == nil) {
        return;
      }
      [observerSelf videoObserverEvent:event
                                 frame:frame
                          audioSamples:audioSamples
                 audioCapacitySamples:audioCapacitySamples];
    };
    strongSelf->_videoObserverBlock = [observer copy];
    [strongSelf->_session setDiagnosticsObserver:strongSelf->_videoObserverBlock];
#endif
    NSTimeInterval tickInterval = 1.0;
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testVideoMode != LFHostTestVideoModeNone) {
      tickInterval = 0.1;
    }
#endif
    NSTimer *timer = [NSTimer timerWithTimeInterval:tickInterval
                                             target:strongSelf
                                           selector:@selector(videoElapsedTick:)
                                           userInfo:nil
                                            repeats:YES];
    timer.tolerance = 0.1;
    [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
    strongSelf->_videoElapsedTimer = timer;
    [strongSelf refreshVideoRecordingMenuState];
    [strongSelf postAccessibilityAnnouncement:@"Video recording started."
                                     priority:NSAccessibilityPriorityMedium];
  }];
}
- (void)stopVideoRecordingByUser:(id)sender {
  (void)sender;
  if (![self canStopVideoRecording]) {
    return;
  }
  _videoRecordingFinalizing = YES;
  [_videoElapsedTimer invalidate];
  _videoElapsedTimer = nil;
  [self refreshVideoRecordingMenuState];
  [self presentVideoSavingStatus];
  [_videoRecorder stopWithReason:LFHostVideoRecordingStopReasonUser
                      completion:nil];
}
- (void)toggleVideoRecording:(id)sender {
  if (_videoRecordingActive && !_videoRecordingFinalizing) {
    [self stopVideoRecordingByUser:sender];
    return;
  }
  if (![self canStartVideoRecording]) {
    return;
  }
  [self startVideoRecording];
}
- (void)handleVideoRecordingTerminalWithReason:
            (LFHostVideoRecordingStopReason)reason
                                      fileURL:(NSURL *)fileURL
                                        error:(NSError *)error {
  if (![NSThread isMainThread]) {
    __weak LFHostApplicationDelegate *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      [weakSelf handleVideoRecordingTerminalWithReason:reason
                                               fileURL:fileURL
                                                 error:error];
    });
    return;
  }
  _videoRecordingActive = NO;
  _videoRecordingStarting = NO;
  _videoRecordingFinalizing = NO;
  _videoRecordingPaused = NO;
  _videoLastTerminalError = error;
  _videoLastTerminalFileURL = fileURL;
  [_videoElapsedTimer invalidate];
  _videoElapsedTimer = nil;
#if defined(LF_HOST_DIAGNOSTICS)
  if (_videoObserverBlock != nil && _session != nil) {
    [_session setDiagnosticsObserver:nil];
  }
#endif
  _videoObserverBlock = nil;
  /* The recorder reports the first-claimed stop reason, which can be a user
     stop or limit even when this finalize was requested by a silent
     replacement/quit. Consult the finalize-silent marker so a recording that
     was already finalizing never publishes a saved status or Reveal. */
  const BOOL silent =
      _videoFinalizeSilent ||
      reason == LFHostVideoRecordingStopReasonQuit ||
      reason == LFHostVideoRecordingStopReasonReplacement;
  _videoFinalizeSilent = NO;
  [self refreshVideoRecordingMenuState];
  if (silent) {
    /* Quit and replacement are always silent: no footer status, announcement,
       or Reveal (D-15). The lifecycle path owns the single replacement
       failure conditional. */
    _videoRecorder = nil;
    [self updateAudioMuteControl];
    return;
  }
  if (error != nil) {
    [self presentVideoRecordingFailure:error];
  } else if (reason == LFHostVideoRecordingStopReasonUser ||
             reason == LFHostVideoRecordingStopReasonDurationLimit ||
             reason == LFHostVideoRecordingStopReasonSizeLimit) {
    if (fileURL != nil) {
      [self publishVideoSavedStatusForFileURL:fileURL reason:reason];
    }
  }
  _videoRecorder = nil;
}
- (void)publishVideoSavedStatusForFileURL:(NSURL *)fileURL
                                   reason:(LFHostVideoRecordingStopReason)reason {
  if (fileURL.lastPathComponent.length == 0U) {
    return;
  }
  _lastVideoFileURL = fileURL;
  NSString *text =
      [NSString stringWithFormat:@"Recording saved as %@",
                                 fileURL.lastPathComponent];
  if (reason == LFHostVideoRecordingStopReasonDurationLimit) {
    text = [text stringByAppendingString:
                     (_videoDurationLimitSeconds >= 600.0
                          ? @" (10-minute limit reached)"
                          : @" (test duration limit reached)")];
  } else if (reason == LFHostVideoRecordingStopReasonSizeLimit) {
    text = [text stringByAppendingString:
                     (_videoSizeLimitBytes >= UINT64_C(2147483648)
                          ? @" (2 GB limit reached)"
                          : @" (test size limit reached)")];
  }
  _transientStatusText = text;
  _transientStatusKind = LFHostTransientStatusKindVideo;
  _screenshotRevealButton.action = @selector(revealLastVideoRecording:);
  _screenshotRevealButton.target = self;
  _screenshotRevealButton.accessibilityLabel = @"Reveal recording in Finder";
  _screenshotRevealButton.hidden = NO;
  [self updateAudioMuteControl];
  [self postAccessibilityAnnouncement:text
                              priority:NSAccessibilityPriorityMedium];
  [self scheduleTransientStatusClear];
}
- (void)presentVideoRecordingFailure:(NSError *)error {
  NSString *text = @"Recording could not be saved";
  if ([error.domain isEqualToString:LFHostVideoRecorderErrorDomain]) {
    switch ((LFHostVideoRecorderErrorCode)error.code) {
      case LFHostVideoRecorderErrorDestinationInvalid:
        text = @"Recording unavailable: folder could not be written";
        break;
      case LFHostVideoRecorderErrorNotEnoughSpace:
        text = @"Recording could not be saved: not enough space";
        break;
      case LFHostVideoRecorderErrorWriterStartFailed:
      case LFHostVideoRecorderErrorWriteFailed:
      case LFHostVideoRecorderErrorFinalizeTimeout:
      case LFHostVideoRecorderErrorInvalidConfiguration:
        text = @"Recording could not be saved";
        break;
    }
  }
  _transientStatusText = text;
  _transientStatusKind = LFHostTransientStatusKindVideo;
  _screenshotRevealButton.hidden = YES;
  [self updateAudioMuteControl];
  [self postAccessibilityAnnouncement:text
                              priority:NSAccessibilityPriorityHigh];
  [self scheduleTransientStatusClear];
}
- (void)revealLastVideoRecording:(id)sender {
  (void)sender;
  if (_lastVideoFileURL == nil) {
    return;
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (_videoRevealRecorder != nil) {
    _videoRevealRecorder(_lastVideoFileURL.path);
    return;
  }
#endif
  [[NSWorkspace sharedWorkspace]
      activateFileViewerSelectingURLs:@[ _lastVideoFileURL ]];
}
- (void)finalizeVideoRecordingWithReason:
            (LFHostVideoRecordingStopReason)reason
                                deadline:(NSTimeInterval)deadline
                              completion:(dispatch_block_t)completion {
  NSAssert([NSThread isMainThread],
           @"video finalize requests must run on AppKit");
  LFHostVideoRecorder *recorder = _videoRecorder;
  const BOOL pending = _videoRecordingStarting && !_videoRecordingActive;
  const BOOL active = _videoRecordingActive || _videoRecordingFinalizing;
  if (recorder == nil || (!pending && !active)) {
    if (completion != nil) {
      completion();
    }
    return;
  }
  const BOOL silent = (reason == LFHostVideoRecordingStopReasonQuit ||
                       reason == LFHostVideoRecordingStopReasonReplacement);
  if (silent) {
    _videoFinalizeSilent = YES;
    [_videoElapsedTimer invalidate];
    _videoElapsedTimer = nil;
    /* An earlier Stop may still be saving. That status has no clear timer and
       the silent terminal path publishes nothing over it (D-15). */
    if (_transientStatusKind == LFHostTransientStatusKindVideo) {
      _transientStatusText = nil;
      _transientStatusKind = LFHostTransientStatusKindNone;
      [self updateAudioMuteControl];
    }
  }
  if (active && !pending) {
    const BOOL announceSaving = !silent && !_videoRecordingFinalizing;
    /* Flip the menu to a disabled Start immediately for the whole finalize
       (D-02, D-20); the terminal handler clears the flag. */
    _videoRecordingFinalizing = YES;
    if (announceSaving) {
      [_videoElapsedTimer invalidate];
      _videoElapsedTimer = nil;
      [self refreshVideoRecordingMenuState];
      [self presentVideoSavingStatus];
    }
  }
  if (reason == LFHostVideoRecordingStopReasonReplacement) {
    _recordingOpenPending = YES;
    [self refreshVideoRecordingMenuState];
  }
  if (pending) {
    _videoRecordingTerminalClaimed = YES;
  }
#if defined(LF_HOST_DIAGNOSTICS)
  if (_videoObserverBlock != nil && _session != nil) {
    [_session setDiagnosticsObserver:nil];
  }
#endif
  _videoObserverBlock = nil;

  __block BOOL finished = NO;
  __weak LFHostApplicationDelegate *weakSelf = self;
  const uint64_t startNS = lf_nes_replay_monotonic_nanoseconds();
  void (^finishOnce)(void) = ^{
    if (finished) {
      return;
    }
    finished = YES;
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf != nil && strongSelf->_videoRecorder == recorder) {
      strongSelf->_videoRecorder = nil;
    }
    if (completion != nil) {
      completion();
    }
  };
  __block void (^poll)(void) = nil;
  poll = ^{
    if (finished) {
      return;
    }
    LFHostVideoRecorderSnapshot *snapshot = [recorder snapshot];
    if (snapshot.state == LFHostVideoRecordingStateFinished) {
      /* The recorder flips to Finished just before the terminal handler is
         delivered on the main queue. Read the same terminal error from the
         snapshot now, so a replacement finalize that completes first cannot
         observe a stale (nil) error and drop the failure. */
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf != nil) {
        strongSelf->_videoLastTerminalError = snapshot.terminalError;
      }
      finishOnce();
      return;
    }
    const uint64_t nowNS = lf_nes_replay_monotonic_nanoseconds();
    const double elapsed =
        nowNS > startNS ? (double)(nowNS - startNS) / (double)UINT64_C(1000000000)
                        : 0.0;
    if (elapsed >= deadline + 0.5) {
      lf_append_test_progress(@"video-test: lifecycle-deadline-expired\n");
      finishOnce();
      return;
    }
    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(50U * NSEC_PER_MSEC)),
        dispatch_get_main_queue(), poll);
  };
  [recorder stopWithReason:reason completion:nil];
  dispatch_async(dispatch_get_main_queue(), poll);
}
- (BOOL)canResetGame {
#if defined(LF_HOST_PROFILE_PAL)
  return NO;
#elif defined(LF_HOST_CORE_WAVE)
  if (![self canOperateGame] || _videoReplacementFinalizePending) {
    return NO;
  }
  const LFHostProfileKind kind = _session.selectedProfileKind;
  return kind == LFHostProfileKindA78 || kind == LFHostProfileKindSMS ||
      (lf_reset_reopens_content(kind) && _restartContentPath.length != 0U);
#elif defined(LF_HOST_DUAL_PROFILE)
  return [self canOperateGame] &&
         _session.selectedProfileKind == LFHostProfileKindA78;
#else
  return [self canOperateGame];
#endif
}
- (BOOL)canSelectGame {
#if defined(LF_HOST_PROFILE_PAL)
  return NO;
#elif defined(LF_HOST_DUAL_PROFILE)
  return [self canOperateGame] &&
         _session.selectedProfileKind == LFHostProfileKindA78 &&
         _steadyUpdatesRunning && !_sessionPaused && !_pauseRequestPending &&
         [_session canQueueConsoleSelectPulse];
#else
  return [self canOperateGame] && _steadyUpdatesRunning && !_sessionPaused &&
         !_pauseRequestPending && [_session canQueueConsoleSelectPulse];
#endif
}
- (BOOL)canPauseGame {
  return [self canOperateGame] && _steadyUpdatesRunning &&
         !_pauseRequestPending;
}
- (BOOL)canStartVideoRecording {
  return [self canOperateGame] && _latestPresentedFrame != nil &&
         _steadyUpdatesRunning && !_sessionPaused && !_pauseRequestPending &&
         !_diagnosticsActive && !_videoRecordingStarting &&
         !_videoRecordingActive && !_videoRecordingFinalizing &&
         !_recordingOpenPending;
}
- (BOOL)canStopVideoRecording {
  return _videoRecordingActive && !_videoRecordingFinalizing;
}
#if defined(LF_HOST_DIAGNOSTICS)
- (BOOL)canStartDiagnostics {
  return [self canOperateGame] && _steadyUpdatesRunning && !_sessionPaused &&
         !_diagnosticsActive && !_videoRecordingStarting &&
         !_videoRecordingActive && !_videoRecordingFinalizing;
}
- (BOOL)canStopDiagnostics {
  return _diagnosticsActive;
}
#endif
- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
  if (menuItem.action == @selector(openContent:)) {
    return [self canOpenContent];
  }
#if defined(LF_HOST_COLECOLOCO)
  if (menuItem.action == @selector(chooseColecoVisionFirmware:)) {
    return !_closeRequested && _openPanel == nil &&
        _colecoFirmwarePanel == nil && _errorAlert == nil;
  }
  if (menuItem.action == @selector(clearColecoVisionFirmware:)) {
    return !_closeRequested && _colecoFirmwarePanel == nil &&
        _colecoFirmwareBytes != nil;
  }
#endif
  if (menuItem.action == @selector(resetGame:)) {
    return [self canResetGame];
  }
  if (menuItem.action == @selector(selectGame:)) {
    return [self canSelectGame];
  }
  if (menuItem.action == @selector(toggleGamePause:)) {
    return [self canPauseGame];
  }
  if (menuItem.action == @selector(takeScreenshot:)) {
    return [self canTakeScreenshot];
  }
  if (menuItem.action == @selector(copyScreenshot:)) {
    return [self canTakeScreenshot];
  }
  if (menuItem.action == @selector(toggleVideoRecording:)) {
    if (_videoRecordingActive && !_videoRecordingFinalizing) {
      menuItem.title = @"Stop Video Recording";
      menuItem.accessibilityLabel = menuItem.title;
      menuItem.toolTip = nil;
      menuItem.accessibilityHelp = nil;
      return [self canStopVideoRecording];
    }
    menuItem.title = @"Start Video Recording";
    menuItem.accessibilityLabel = menuItem.title;
    const BOOL enabled = [self canStartVideoRecording];
    if (!enabled && _diagnosticsActive) {
      menuItem.toolTip = @"Stop diagnostics before recording video";
      menuItem.accessibilityHelp = @"Stop diagnostics before recording video";
    } else {
      menuItem.toolTip = nil;
      menuItem.accessibilityHelp = nil;
    }
    return enabled;
  }
#if defined(LF_HOST_DIAGNOSTICS)
  if (menuItem.action == @selector(toggleDiagnostics:)) {
    if (_diagnosticsActive) {
      menuItem.title = @"Stop Diagnostics";
      menuItem.toolTip = nil;
      menuItem.accessibilityHelp = nil;
      return [self canStopDiagnostics];
    }
    menuItem.title = @"Start Diagnostics";
    const BOOL enabled = [self canStartDiagnostics];
    if (!enabled &&
        (_videoRecordingStarting || _videoRecordingActive ||
         _videoRecordingFinalizing)) {
      menuItem.toolTip = @"Stop video recording before starting diagnostics";
      menuItem.accessibilityHelp =
          @"Stop video recording before starting diagnostics";
    } else {
      menuItem.toolTip = nil;
      menuItem.accessibilityHelp = nil;
    }
    return enabled;
  }
  if (menuItem.action == @selector(inspectIncompleteDiagnostics:)) {
    return _incompleteDiagnosticsBundleURLs.count > 0U;
  }
  if (menuItem.action == @selector(copySupportReport:)) {
    return [self supportReportTextURL] != nil;
  }
  if (menuItem.action == @selector(saveSupportReport:)) {
    return [self supportReportPairIsReadable];
  }
  if (menuItem.action == @selector(deleteAllLocalDiagnostics:)) {
    const BOOL available = [self hasAnyDiagnosticsBundle] && !_diagnosticsActive;
    if (!available) {
      /* A disarmed title must never go stale: drop the arm when the root is
         empty or a capture is active. Reset the title and accessibility label
         together so they can never desynchronize. */
      [self disarmDeleteAll];
    }
    menuItem.title = _deleteAllArmed
                         ? @"Delete All Local Diagnostics (Confirm)"
                         : @"Delete All Local Diagnostics…";
    return available;
  }
#endif
  return YES;
}
#if defined(LF_MACOS_HOST_TESTING)
- (BOOL)verifyOpenActionForTest:(NSString *)stage
                        enabled:(BOOL)enabled
             pressKeyEquivalent:(BOOL)pressKeyEquivalent
                     activePanel:(NSOpenPanel *)activePanel {
  if (!(self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
        self.testCliRetry || self.testSchedulerRetry || self.testNESPlayback ||
        self.testNESInteraction ||
        self.testDrainMode != LFHostTestDrainModeNone)) {
    return YES;
  }
  [_fileMenu update];
  BOOL passed = _openButton.enabled == enabled && _openMenuItem.isEnabled == enabled;
  const NSUInteger actionCallsBefore = _testOpenActionInvocations;
  const NSUInteger panelRequestsBefore = _testOpenPanelRequests;
  BOOL handled = NO;
  if (pressKeyEquivalent) {
    NSEvent *event = [NSEvent
        keyEventWithType:NSEventTypeKeyDown
               location:NSZeroPoint
          modifierFlags:NSEventModifierFlagCommand
              timestamp:NSProcessInfo.processInfo.systemUptime
           windowNumber:_window.windowNumber
                context:nil
             characters:@"o"
    charactersIgnoringModifiers:@"o"
               isARepeat:NO
                 keyCode:31];
    handled = [_fileMenu performKeyEquivalent:event];
    if (enabled) {
      passed = passed && handled && _openPanel != nil &&
               _testOpenActionInvocations == actionCallsBefore + 1U &&
               _testOpenPanelRequests == panelRequestsBefore + 1U;
    } else {
      passed = passed && _openPanel == activePanel &&
               _testOpenActionInvocations == actionCallsBefore &&
               _testOpenPanelRequests == panelRequestsBefore;
    }
  }
  if (!passed) {
    _testFlowFailed = YES;
    lf_append_test_progress([NSString
        stringWithFormat:@"test-assertion-failed: open-action stage=%@ expected-enabled=%d button=%d menu=%d key-handled=%d panel-stable=%d action-stable=%d panel-request-stable=%d\n",
                             stage, enabled, _openButton.enabled,
                             _openMenuItem.isEnabled, handled,
                             _openPanel == activePanel,
                             _testOpenActionInvocations == actionCallsBefore,
                             _testOpenPanelRequests == panelRequestsBefore]);
  }
  return pressKeyEquivalent && enabled ? handled && _openPanel != nil : passed;
}
- (BOOL)verifyMinimumWindowGeometryForTest {
  if (!(self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
        self.testCliRetry || self.testSchedulerRetry || self.testNESPlayback ||
        self.testNESInteraction)) {
    return YES;
  }
  const NSSize minimum = _window.contentMinSize;
  const NSSize requested = NSMakeSize(MAX(minimum.width - 80.0, 1.0),
                                      MAX(minimum.height - 80.0, 1.0));
  const NSRect beforeFrame = _window.frame;
  const NSSize beforeContent = _window.contentView.bounds.size;
  const NSSize beforeContentMinimum = _window.contentMinSize;
  const NSSize beforeFrameMinimum = _window.minSize;
  const NSRect minimumFrameRect = [_window
      frameRectForContentRect:NSMakeRect(0.0, 0.0, minimum.width,
                                         minimum.height)];
  lf_append_test_progress([NSString
      stringWithFormat:@"minimum-size-before: window=%p number=%ld visible=%d attached=%d frame=%.0fx%.0f content=%.0fx%.0f content-min=%.0fx%.0f frame-min-property=%.0fx%.0f required-frame=%.0fx%.0f request=%.0fx%.0f\n",
                           (void *)_window, (long)_window.windowNumber,
                           _window.isVisible,
                           _window.contentView.window == _window,
                           beforeFrame.size.width, beforeFrame.size.height,
                           beforeContent.width, beforeContent.height,
                           beforeContentMinimum.width,
                           beforeContentMinimum.height, beforeFrameMinimum.width,
                           beforeFrameMinimum.height, minimumFrameRect.size.width,
                           minimumFrameRect.size.height, requested.width,
                           requested.height]);
  [_window setContentSize:requested];
  const NSRect afterFrame = _window.frame;
  const NSSize afterContent = _window.contentView.bounds.size;
  const NSRect afterBounds = _window.contentView.bounds;
  lf_append_test_progress([NSString
      stringWithFormat:@"minimum-size-after: window=%p number=%ld frame=%.0fx%.0f content=%.0fx%.0f bounds=%.0fx%.0f\n",
                           (void *)_window, (long)_window.windowNumber,
                           afterFrame.size.width, afterFrame.size.height,
                           afterContent.width, afterContent.height,
                           afterBounds.size.width, afterBounds.size.height]);
  const NSRect requestedFrameRect = [_window
      frameRectForContentRect:NSMakeRect(0.0, 0.0, requested.width,
                                         requested.height)];
  const NSSize clampedFrameSize =
      [self windowWillResize:_window toSize:requestedFrameRect.size];
  const BOOL resizeClamped =
      clampedFrameSize.width + 1.0 >= minimumFrameRect.size.width &&
      clampedFrameSize.height + 1.0 >= minimumFrameRect.size.height;
  NSRect clampedFrame = _window.frame;
  clampedFrame.size = clampedFrameSize;
  [_window setFrame:clampedFrame display:YES];
  [_window.contentView layoutSubtreeIfNeeded];
  const NSRect bounds = _window.contentView.bounds;
  const NSRect legend = _statusLabel.frame;
  const NSRect muteButton = _muteButton.frame;
  const NSRect openButton = _openButton.frame;
  const NSRect video = NSOffsetRect(_gameView.videoFrame,
                                    _gameView.frame.origin.x,
                                    _gameView.frame.origin.y);
  const CGFloat legendWidth = [self maximumAudioFooterWidth];
  const CGFloat muteButtonWidth = [self minimumMuteButtonWidth];
  BOOL passed =
      resizeClamped &&
      bounds.size.width + 1.0 >= minimum.width &&
      bounds.size.height + 1.0 >= minimum.height &&
      video.size.width + 1.0 >=
          (_presentationProfileKind == LFHostProfileKindNES ? 256.0
                                                            : (CGFloat)LFDisplayProfileWidth) &&
      video.size.height + 1.0 >=
          (_presentationProfileKind == LFHostProfileKindNES ? 240.0
                                                            : (CGFloat)LFDisplayProfileHeight) &&
      legend.size.width + 1.0 >= legendWidth &&
      NSMinX(legend) >= NSMinX(bounds) && NSMaxX(legend) <= NSMaxX(bounds) &&
      muteButton.size.width + 1.0 >= muteButtonWidth &&
      NSMinX(muteButton) >= NSMinX(bounds) &&
      NSMaxX(muteButton) <= NSMaxX(bounds) &&
      NSMinX(openButton) >= NSMinX(bounds) &&
      NSMaxX(openButton) <= NSMaxX(bounds) &&
      NSMaxX(legend) + 1.0 < NSMinX(muteButton) &&
      NSMaxX(muteButton) + 1.0 < NSMinX(openButton) &&
      NSMinY(video) >= NSMaxY(legend) &&
      !NSIntersectsRect(video, muteButton) &&
      !NSIntersectsRect(video, openButton);
  if (!passed) {
    _testFlowFailed = YES;
    lf_append_test_progress([NSString
        stringWithFormat:@"test-assertion-failed: minimum-geometry min=%.0fx%.0f actual=%.0fx%.0f video=%.0fx%.0f legend=%.0fx%.0f mute-x=%.0f open-x=%.0f\n",
                             minimum.width, minimum.height, bounds.size.width,
                             bounds.size.height, video.size.width,
                             video.size.height, legend.size.width,
                             legend.size.height, NSMinX(muteButton),
                             NSMinX(openButton)]);
    return NO;
  }
  lf_append_test_progress([NSString
      stringWithFormat:@"native_host_ui: resize-hook=clamped minimum=%.0fx%.0f content=%.0fx%.0f display=%.0fx%.0f legend=%.0f mute-x=%.0f open-x=%.0f result=pass\n",
                           minimum.width, minimum.height, bounds.size.width,
                           bounds.size.height, video.size.width,
                           video.size.height, legend.size.width,
                           NSMinX(muteButton),
                           NSMinX(openButton)]);
  return YES;
}
#endif
- (void)handleSchedulerStart:(BOOL)success
                       error:(NSError *)error
                     session:(LFHostSession *)session
                  generation:(uint64_t)generation
                     attempt:(uint64_t)attempt {
  if (_closeRequested || _session != session || _contentAttempt != attempt ||
      _activeGeneration != generation) {
    return;
  }
  if (success) {
    _steadyUpdatesRunning = YES;
    _sessionPaused = NO;
    [self updateOpenAction];
    return;
  }
  _steadyUpdatesRunning = NO;
  _sessionPaused = NO;
  _pauseRequestPending = NO;
  [self updateOpenAction];
  /* A failed Pause or Resume stops the session, possibly mid-recording.
     Finalize as handlePlaybackEnd: does; this does nothing when idle. */
  [self finalizeVideoRecordingWithReason:LFHostVideoRecordingStopReasonUser
                                deadline:10.0
                              completion:nil];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testSchedulerRetry) {
    _testSchedulerFailedSession = session;
    _testSchedulerError = error;
    _testSchedulerGeneration = generation;
    _testSchedulerAttempt = attempt;
  }
#endif
  [self showOpenError:error];
}
- (void)handlePlaybackEnd:(NSError *)error
                  session:(LFHostSession *)session
               generation:(uint64_t)generation
                  attempt:(uint64_t)attempt {
  if (_closeRequested || _session != session || _contentAttempt != attempt ||
      _activeGeneration != generation) {
    return;
  }
  _steadyUpdatesStarted = NO;
  _steadyUpdatesRunning = NO;
  _sessionPaused = NO;
  _pauseRequestPending = NO;
  _activeGeneration = 0U;
  _readyAttempt = 0U;
  _readyGeneration = 0U;
  _latestPresentedFrame = nil;
  [_gameView clearFrame];
  /* No more frames are coming. Finalize as a Stop, before the session goes, so
     the user gets the saved or failed status; this does nothing when idle. */
  [self finalizeVideoRecordingWithReason:LFHostVideoRecordingStopReasonUser
                                deadline:10.0
                              completion:nil];
  if ([error.domain isEqualToString:LFHostSessionErrorDomain] &&
      error.code == LFHostSessionErrorPlaybackStopped) {
#if defined(LF_HOST_DIAGNOSTICS)
    if (_diagnosticsActive) {
      /* The session is going away; finalize (and clear the observer) before
         releasing it so a session reset never leaves an orphaned capture.
         This mirrors the open-new-content reset path. */
      [self finalizeDiagnosticsWithReason:LFHostDiagnosticsStopUser
                                   status:@"complete"
                                 announce:NO
                                   reveal:NO
                            clearObserver:YES];
    }
#endif
    _session = nil;
    (void)[self publishContentFeedback:LFHostContentFeedbackStopped
                            generation:attempt
                              basename:nil
                           announcement:YES];
    return;
  }
  (void)[self publishContentFeedback:LFHostContentFeedbackNoContent
                          generation:attempt
                            basename:nil
                         announcement:NO];
  [self updateOpenAction];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testSteadyFailure) {
    lf_append_test_progress(@"steady-failure-test: cleanup-handler=entered\n");
    const BOOL cleanedUp = _testInstancesCreated == 1U &&
                           _testInstancesDestroyed == 1U &&
                           _testBuffersAllocated == 1U;
    const BOOL actionsDisabled = ![self canOperateGame] &&
                                 ![self canResetGame] &&
                                 ![self canSelectGame] &&
                                 ![self canPauseGame];
    NSString *errorDomain = error.domain.length > 0U ? error.domain : @"none";
    lf_append_test_progress([NSString
        stringWithFormat:
            @"steady-failure-test: cleanup-state created=%lu destroyed=%lu buffers=%lu operate=%d reset=%d select=%d pause=%d feedback=%lu ready-attempt=%llu ready-generation=%llu active-generation=%llu steady=%d domain=%@ code=%ld flow-failed=%d\n",
            (unsigned long)_testInstancesCreated,
            (unsigned long)_testInstancesDestroyed,
            (unsigned long)_testBuffersAllocated, [self canOperateGame],
            [self canResetGame], [self canSelectGame], [self canPauseGame],
            (unsigned long)_contentFeedbackState,
            (unsigned long long)_readyAttempt,
            (unsigned long long)_readyGeneration,
            (unsigned long long)_activeGeneration, _steadyUpdatesRunning,
            errorDomain, (long)error.code, _testFlowFailed]);
    _testSteadyFailureAlertVerified =
        cleanedUp && actionsDisabled && !_steadyUpdatesRunning &&
        _contentFeedbackState == LFHostContentFeedbackNoContent &&
        _readyAttempt == 0U && _readyGeneration == 0U &&
        _activeGeneration == 0U &&
        [error.domain isEqualToString:LFHostSessionErrorDomain] &&
        error.code == LFHostSessionErrorAdvance;
    if (!_testSteadyFailureAlertVerified) {
      _testFlowFailed = YES;
      lf_append_test_progress(
          @"test-assertion-failed: steady-failure left controls ready\n");
    } else {
      lf_append_test_progress(
          @"steady-failure-test: cleanup=complete ready=cleared actions=disabled\n");
    }
  }
#endif
  [self showOpenError:error];
}
- (BOOL)handlePresentedFrame:(LFHostFrame *)frame
                     session:(LFHostSession *)session
                     attempt:(uint64_t)attempt {
  if (frame == nil || _closeRequested || _session != session ||
      _contentAttempt != attempt || frame.generation != _activeGeneration) {
    return NO;
  }
  if (_readyAttempt == attempt && _readyGeneration == frame.generation) {
    return YES;
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testProfilePlayer) {
    ++_testProfileReadyCount;
  }
#endif
  [self applyPresentationForSession:session];
  _readyAttempt = attempt;
  _readyGeneration = frame.generation;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
      self.testCliRetry || self.testSchedulerRetry) {
    _testStaleSession = session;
    _testStaleFrame = frame;
    _testStaleAttempt = attempt;
    _testStaleGeneration = frame.generation;
  }
#endif
  const BOOL ready = [self publishContentFeedback:LFHostContentFeedbackReady
                                        generation:attempt
                                          basename:_contentBasename
                                       announcement:YES];
  if (ready && _recordingOpenPending) {
    _recordingOpenPending = NO;
    [self refreshVideoRecordingMenuState];
  }
  return ready;
}
- (void)updateOpenAction {
  const BOOL enabled = [self canOpenContent];
  if (_openButton != nil) {
    _openButton.enabled = enabled;
  }
  if (_fileMenu != nil) {
    [_fileMenu update];
  }
  if (_gameMenu != nil) {
    if (_pauseMenuItem != nil) {
      _pauseMenuItem.title = _sessionPaused ? @"Resume" : @"Pause";
    }
    [_gameMenu update];
  }
#if defined(LF_HOST_CORE_WAVE)
  [self updateGenesisRouteMenu];
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if (_pauseMenuItem != nil &&
      (self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
       self.testCliRetry || self.testSchedulerRetry || self.testProductionView ||
       self.testDrainMode != LFHostTestDrainModeNone) &&
      (![self verifyGamePauseMenuForTest] ||
       ![self verifyGameSelectMenuForTest])) {
    _testFlowFailed = YES;
  }
#endif
  if (_openButton != nil && _openMenuItem != nil) {
#if defined(LF_MACOS_HOST_TESTING)
    (void)[self verifyOpenActionForTest:@"state-change"
                               enabled:enabled
                    pressKeyEquivalent:NO
                            activePanel:_openPanel];
#endif
  }
}
#if defined(LF_HOST_CORE_WAVE)
- (void)toggleGenesisSRAMForNextOpen:(id)sender {
  (void)sender;
  _genesisSRAMPending = !_genesisSRAMPending;
  ++_genesisSRAMSelectionGeneration;
  [self updateGenesisRouteMenu];
}
- (void)updateGenesisRouteMenu {
  if (_genesisSRAMMenuItem != nil) {
    _genesisSRAMMenuItem.state = _genesisSRAMPending
        ? NSControlStateValueOn
        : NSControlStateValueOff;
  }
  if (_activeGenesisRouteMenuItem == nil) {
    return;
  }
  if (_session == nil ||
      _session.selectedProfileKind != LFHostProfileKindGenesis) {
    _activeGenesisRouteMenuItem.hidden = YES;
    return;
  }
  NSString *configurationID = _session.activeConfigurationID;
  if ([configurationID isEqualToString:@"genewhip-va3-ntsc-u-linear"]) {
    _activeGenesisRouteMenuItem.title = @"Active Genesis route: Linear";
    _activeGenesisRouteMenuItem.hidden = NO;
  } else if ([configurationID
                 isEqualToString:@"genewhip-va3-ntsc-u-sram8k"]) {
    _activeGenesisRouteMenuItem.title =
        @"Active Genesis route: 8 KiB SRAM";
    _activeGenesisRouteMenuItem.hidden = NO;
  } else {
    _activeGenesisRouteMenuItem.hidden = YES;
  }
  _activeGenesisRouteMenuItem.accessibilityLabel =
      _activeGenesisRouteMenuItem.title;
}
#endif
#if defined(LF_MACOS_HOST_TESTING)
- (void)startCoreWaveAdmissionJourney {
  if (!self.testCoreWaveAdmission || _testCoreWaveTimer != nil ||
      _window == nil || _closeRequested) {
    return;
  }
  lf_append_test_progress(
      @"core-wave-admission: journey=started activation=deferred-until-focus-check\n");
  _testCoreWaveTimer = [NSTimer scheduledTimerWithTimeInterval:0.025
                                                        target:self
                                                      selector:@selector(coreWaveAdmissionTick:)
                                                      userInfo:nil
                                                       repeats:YES];
}

- (void)coreWaveAdmissionTick:(NSTimer *)timer {
  if (timer != _testCoreWaveTimer || !self.testCoreWaveAdmission ||
      _closeRequested) {
    return;
  }
  const uint64_t now = lf_core_wave_test_now_ns();
  if (_testCoreWaveDeadlineNS == 0U || now == 0U ||
      now >= _testCoreWaveDeadlineNS) {
    [self failCoreWaveAdmission:@"journey-deadline"];
    return;
  }
  if (_testCoreWaveActivationAttempted &&
      _testCoreWaveActionStep >= 1U && _testCoreWaveActionStep <= 5U &&
      now >= _testCoreWaveFocusDeadlineNS) {
    lf_append_test_progress([NSString stringWithFormat:
        @"core-wave-admission: focus-deadline step=%lu app-active=%d key-requested=%d key-window=%d game-responder=%d sheet-attached=%d\n",
        (unsigned long)_testCoreWaveActionStep, NSApp.isActive,
        _testCoreWaveKeyWindowRequested, _window.isKeyWindow,
        _window.firstResponder == _gameView, _window.attachedSheet != nil]);
    [self failCoreWaveAdmission:@"focus-window-deadline"];
    return;
  }

  if (_testCoreWaveActionStep == 0U) {
    if (!_testCoreWaveCaptureRequested ||
        _testCoreWaveSystemIndex > 3U) {
      return;
    }
    NSString *label = nil;
    switch (_testCoreWaveSystemIndex) {
      case 0U: label = @"sms"; break;
      case 1U: label = @"gg"; break;
      case 2U: label = @"genesis-linear"; break;
      case 3U: label = @"genesis-sram"; break;
      default: break;
    }
    NSString *acknowledgement = [self.testCoreWaveScreenshotRootPath
        stringByAppendingPathComponent:
            [label stringByAppendingString:@".captured"]];
    if (![[NSFileManager defaultManager]
            fileExistsAtPath:acknowledgement]) {
      return;
    }
    const LFAudioOutputEvidence evidence =
        lf_live_audio_output != nil ? lf_live_audio_output.evidence
                                    : (LFAudioOutputEvidence){0};
    if (!evidence.outputFormatValid || evidence.dataPlayedBackCount == 0U ||
        !_testCoreWaveAudioFrameValid) {
      return;
    }
    ++_testCoreWaveCaptureCount;
    _testCoreWaveExpectedInput = _testCoreWaveSystemIndex < 2U
        ? UINT32_C(0x00020000)
        : UINT32_C(0x00000040);
    lf_append_test_progress([NSString
        stringWithFormat:
            @"core-wave-admission: capture=%@ dimensions=verified audio=played controls=next\n",
            label]);
    _testCoreWaveActionStep = 1U;
  }

  if (_testCoreWaveActionStep == 1U) {
    if (!_testCoreWaveActivationAttempted) {
      _testCoreWaveActivationAttempted = YES;
      _testCoreWaveFocusDeadlineNS = now + UINT64_C(5000000000);
      if (!NSApp.isActive && !_testCoreWaveForegroundLaunch) {
        _testCoreWavePreviousFrontmostApplication =
            NSWorkspace.sharedWorkspace.frontmostApplication;
        [NSApp activate];
      }
      lf_append_test_progress(
          @"core-wave-admission: focus-interval=started bound-ms=5000\n");
    }
    if (!NSApp.isActive || _window.attachedSheet != nil) {
      return;
    }
    // Activation and picker dismissal can finish in later AppKit turns.
    // Request the keyboard window once both are ready.
    if (!_testCoreWaveKeyWindowRequested) {
      _testCoreWaveKeyWindowRequested = YES;
      [_window makeKeyAndOrderFront:nil];
      [self restoreGameViewFocus];
    }
    if (!_window.isKeyWindow || _window.firstResponder != _gameView) {
      return;
    }
    if (_session == nil || _inputState.buttons != 0U) {
      [self failCoreWaveAdmission:@"input-focus-precondition"];
      return;
    }
    _testCoreWaveInputObserved = NO;
    _testCoreWaveReleaseObserved = NO;
    const BOOL genesis = _testCoreWaveSystemIndex >= 2U;
    const unsigned short keyCode = genesis ? 8U : 36U;
    NSString *characters = genesis ? @"c" : @"\r";
    NSEvent *keyDown = [NSEvent
        keyEventWithType:NSEventTypeKeyDown
               location:NSZeroPoint
          modifierFlags:0U
              timestamp:NSProcessInfo.processInfo.systemUptime
           windowNumber:_window.windowNumber
                context:nil
             characters:characters
    charactersIgnoringModifiers:characters
              isARepeat:NO
                keyCode:keyCode];
    [NSApp sendEvent:keyDown];
    if (_inputState.buttons != _testCoreWaveExpectedInput) {
      [self failCoreWaveAdmission:@"core-input-mapping"];
      return;
    }
    lf_append_test_progress([NSString
        stringWithFormat:
            @"core-wave-admission: input=pressed profile-index=%lu mask=0x%08x\n",
            (unsigned long)_testCoreWaveSystemIndex,
            _testCoreWaveExpectedInput]);
    _testCoreWaveActionStep = 2U;
  } else if (_testCoreWaveActionStep == 2U) {
    BOOL sampled = NO;
    @synchronized(self) {
      sampled = _testCoreWaveInputObserved;
    }
    if (sampled) {
      const BOOL genesis = _testCoreWaveSystemIndex >= 2U;
      const unsigned short keyCode = genesis ? 8U : 36U;
      NSString *characters = genesis ? @"c" : @"\r";
      NSEvent *keyUp = [NSEvent
          keyEventWithType:NSEventTypeKeyUp
                 location:NSZeroPoint
            modifierFlags:0U
                timestamp:NSProcessInfo.processInfo.systemUptime
             windowNumber:_window.windowNumber
                  context:nil
               characters:characters
      charactersIgnoringModifiers:characters
                isARepeat:NO
                  keyCode:keyCode];
      [NSApp sendEvent:keyUp];
      _testCoreWaveActionStep = 3U;
    }
  } else if (_testCoreWaveActionStep == 3U) {
    BOOL released = NO;
    @synchronized(self) {
      released = _testCoreWaveReleaseObserved;
    }
    if (released) {
      lf_append_test_progress(
          @"core-wave-admission: input=sampled,key-up=sampled result=pass\n");
      _testCoreWaveActionStep = 4U;
    }
  } else if (_testCoreWaveActionStep == 4U) {
    if (_window.firstResponder != _gameView || !_window.isKeyWindow) {
      [self failCoreWaveAdmission:@"focus-test-precondition"];
      return;
    }
    NSEvent *heldKey = [NSEvent
        keyEventWithType:NSEventTypeKeyDown
               location:NSZeroPoint
          modifierFlags:0U
              timestamp:NSProcessInfo.processInfo.systemUptime
           windowNumber:_window.windowNumber
                context:nil
             characters:@"z"
    charactersIgnoringModifiers:@"z"
              isARepeat:NO
                keyCode:6U];
    [NSApp sendEvent:heldKey];
    const uint32_t expectedHeldButton = _testCoreWaveSystemIndex < 2U
        ? UINT32_C(0x00000001)
        : UINT32_C(0x00000010);
    if (_inputState.buttons != expectedHeldButton) {
      [self failCoreWaveAdmission:@"focus-held-input-seam"];
      return;
    }
    _testCoreWaveFocusPanel = [[NSPanel alloc]
        initWithContentRect:NSMakeRect(40.0, 40.0, 120.0, 60.0)
                  styleMask:NSWindowStyleMaskTitled
                    backing:NSBackingStoreBuffered
                      defer:NO];
    _testCoreWaveFocusPanel.title = @"Focus check";
    _testCoreWaveFocusPanel.releasedWhenClosed = NO;
    [_testCoreWaveFocusPanel makeKeyAndOrderFront:nil];
    _testCoreWavePauseStableSinceNS = now + UINT64_C(2000000000);
    _testCoreWaveActionStep = 5U;
  } else if (_testCoreWaveActionStep == 5U) {
    if (!_testCoreWaveFocusPanel.isKeyWindow || _window.isKeyWindow) {
      if (now < _testCoreWavePauseStableSinceNS) {
        return;
      }
      [self failCoreWaveAdmission:@"focus-window-did-not-change"];
      return;
    }
    if (_inputState.buttons != 0U) {
      if (now < _testCoreWavePauseStableSinceNS) {
        return;
      }
      [self failCoreWaveAdmission:@"focus-loss-did-not-release-input"];
      return;
    }
    [_testCoreWaveFocusPanel close];
    _testCoreWaveFocusPanel = nil;
    [_window makeKeyAndOrderFront:nil];
    [self restoreGameViewFocus];
    _testCoreWaveFocusPassed = _window.isKeyWindow &&
        _window.firstResponder == _gameView && _inputState.buttons == 0U;
    if (!_testCoreWaveFocusPassed) {
      [self failCoreWaveAdmission:@"focus-recovery-failed"];
      return;
    }
    lf_append_test_progress(
        @"core-wave-admission: focus=real-key-window-loss,input-cleared,responder-restored result=pass\n");
    if (!_testCoreWaveForegroundLaunch) {
      [self restoreCoreWaveTestForegroundIfOwned];
    }
    _testCoreWaveActivationAttempted = NO;
    _testCoreWaveKeyWindowRequested = NO;
    lf_append_test_progress(
        @"core-wave-admission: focus-interval=ended\n");
    _testCoreWaveActionStep = 6U;
  } else if (_testCoreWaveActionStep == 6U) {
    if (![self canPauseGame] || !_pauseMenuItem.isEnabled) {
      [self failCoreWaveAdmission:@"pause-action-unavailable"];
      return;
    }
    _testCoreWavePauseAdvanceBaseline = _testAdvancesStarted;
    const BOOL sent = [NSApp sendAction:_pauseMenuItem.action
                                    to:_pauseMenuItem.target
                                  from:_pauseMenuItem];
    if (!sent) {
      [self failCoreWaveAdmission:@"pause-action-not-dispatched"];
      return;
    }
    _testCoreWaveActionStep = 7U;
  } else if (_testCoreWaveActionStep == 7U) {
    if (_sessionPaused) {
      if (![_pauseMenuItem.title isEqualToString:@"Resume"] ||
          _pauseMenuItem.isEnabled == NO) {
        [self failCoreWaveAdmission:@"pause-menu-state"];
        return;
      }
      _testCoreWavePauseAdvanceBaseline = _testAdvancesStarted;
      _testCoreWavePauseStableSinceNS = now + UINT64_C(150000000);
      _testCoreWaveActionStep = 8U;
    }
  } else if (_testCoreWaveActionStep == 8U) {
    if (_testAdvancesStarted != _testCoreWavePauseAdvanceBaseline) {
      [self failCoreWaveAdmission:@"pause-advanced-guest"];
      return;
    }
    if (now >= _testCoreWavePauseStableSinceNS) {
      _testCoreWavePausePassed = YES;
      const BOOL sent = [NSApp sendAction:_pauseMenuItem.action
                                      to:_pauseMenuItem.target
                                    from:_pauseMenuItem];
      if (!sent) {
        [self failCoreWaveAdmission:@"resume-action-not-dispatched"];
        return;
      }
      _testCoreWaveResetAdvanceBaseline = _testAdvancesStarted;
      _testCoreWaveActionStep = 9U;
    }
  } else if (_testCoreWaveActionStep == 9U) {
    if (!_sessionPaused &&
        _testAdvancesStarted > _testCoreWaveResetAdvanceBaseline) {
      if (![_pauseMenuItem.title isEqualToString:@"Pause"]) {
        [self failCoreWaveAdmission:@"resume-menu-state"];
        return;
      }
      lf_append_test_progress(
          @"core-wave-admission: app-pause=stopped-advances,resume=continued result=pass\n");
      if (!_resetMenuItem.isEnabled) {
        [self failCoreWaveAdmission:@"reset-action-unavailable"];
        return;
      }
      _testCoreWaveResetSession = _session;
      _testCoreWaveResetContentDigest = [_session.contentDigest copy];
      _testCoreWaveResetConfigurationID = [_session.activeConfigurationID copy];
      _testCoreWaveResetGeneration = _activeGeneration;
      _testCoreWaveResetAdvanceBaseline = _testAdvancesStarted;
      _testCoreWaveAudioFrameValid = NO;
      _testCoreWaveAwaitingResetPulse =
          _testCoreWaveSystemIndex == 0U;
      const BOOL sent = [NSApp sendAction:_resetMenuItem.action
                                      to:_resetMenuItem.target
                                    from:_resetMenuItem];
      if (!sent) {
        [self failCoreWaveAdmission:@"reset-action-not-dispatched"];
        return;
      }
      ++_testCoreWaveResetCount;
      _testCoreWaveActionStep = 10U;
    }
  } else if (_testCoreWaveActionStep == 10U) {
    if (_testCoreWaveSystemIndex == 0U) {
      if (_testCoreWaveResetPulseSamples == 1U &&
          _testAdvancesStarted >= _testCoreWaveResetAdvanceBaseline + 2U) {
        _testCoreWaveAwaitingResetPulse = NO;
        lf_append_test_progress(
            @"core-wave-admission: sms-reset=one-sampled-guest-pulse result=pass\n");
        _testCoreWaveActionStep = 11U;
      } else if (_testCoreWaveResetPulseSamples > 1U) {
        [self failCoreWaveAdmission:@"sms-reset-pulse-repeated"];
      }
    } else if (_testCoreWaveResetSession != nil &&
               _session != _testCoreWaveResetSession &&
               _activeGeneration != _testCoreWaveResetGeneration &&
               _gameView.hasFrame) {
      /* The presented-frame callback performs the content/configuration and
         rendered-view checks before it advances this state. */
      if (_testCoreWaveActionStep != 11U) {
        return;
      }
    }
  } else if (_testCoreWaveActionStep == 11U) {
    _testCoreWaveResetSession = nil;
    _testCoreWaveResetContentDigest = nil;
    _testCoreWaveResetConfigurationID = nil;
    switch (_testCoreWaveSystemIndex) {
      case 0U:
        _testCoreWaveAwaitingReplacementCancel = YES;
        _testCoreWaveStep = LFCoreWaveAdmissionStepReplacementCancel;
        _testCoreWaveResetSession = _session;
        _testCoreWaveResetGeneration = _activeGeneration;
        _testCoreWaveSystemIndex = 1U;
        _testCoreWaveActionStep = LFCoreWaveActionWaitingForSelection;
        lf_append_test_progress(
            @"core-wave-admission: replacement-open=started\n");
        [self openContent:nil];
        break;
      case 1U:
        _testCoreWaveSystemIndex = 2U;
        _testCoreWaveStep = LFCoreWaveAdmissionStepGenesisLinearReady;
        _testCoreWaveActionStep = LFCoreWaveActionWaitingForSelection;
        [self openContent:nil];
        break;
#if defined(LF_HOST_CORE_WAVE)
      case 2U: {
        [NSApp sendAction:_genesisSRAMMenuItem.action
                       to:_genesisSRAMMenuItem.target
                     from:_genesisSRAMMenuItem];
        if (_genesisSRAMMenuItem.state != NSControlStateValueOn) {
          [self failCoreWaveAdmission:@"genesis-sram-choice-not-selected"];
          return;
        }
        _testCoreWaveSystemIndex = 3U;
        _testCoreWaveStep = LFCoreWaveAdmissionStepGenesisSRAMReady;
        _testCoreWaveActionStep = LFCoreWaveActionWaitingForSelection;
        [self openContent:nil];
        break;
      }
      case 3U:
        if (_genesisSRAMMenuItem.state != NSControlStateValueOff) {
          [self failCoreWaveAdmission:@"genesis-sram-choice-not-consumed"];
          return;
        }
        if (_activeGenesisRouteMenuItem.hidden ||
            ![_activeGenesisRouteMenuItem.title
                isEqualToString:@"Active Genesis route: 8 KiB SRAM"] ||
            ![_activeGenesisRouteMenuItem.accessibilityLabel
                isEqualToString:@"Active Genesis route: 8 KiB SRAM"]) {
          [self failCoreWaveAdmission:@"genesis-sram-active-route-missing"];
          return;
        }
        _testCoreWaveGenesisSRAMFinalStatePassed = YES;
        [self finishCoreWaveAdmission:YES];
        break;
#else
      case 2U:
      case 3U:
        [self failCoreWaveAdmission:@"core-wave-route-unavailable"];
        break;
#endif
      default:
        [self failCoreWaveAdmission:@"unexpected-system-index"];
        break;
    }
  }
}

- (BOOL)verifyCoreWavePresentationForSession:(LFHostSession *)session
                                       frame:(LFHostFrame *)frame {
#if defined(LF_HOST_CORE_WAVE)
  if (!self.testCoreWaveAdmission || session == nil || session != _session ||
      frame == nil || frame.generation != _activeGeneration ||
      !_steadyUpdatesRunning || _sessionPaused || !_gameView.hasFrame) {
    return NO;
  }
  LFHostProfileKind expectedProfile = LFHostProfileKindSMS;
  LFInputProfileKind expectedInputProfile = LFInputProfileKindSMS;
  NSUInteger expectedWidth = 256U;
  NSUInteger expectedHeight = 192U;
  uint32_t expectedChannels = 1U;
  uint32_t expectedMask = UINT32_C(0x0003F3F3);
  NSString *expectedLabel = @"Sega Master System display";
  NSString *expectedRoute = nil;
  switch (_testCoreWaveSystemIndex) {
    case 0U:
      expectedProfile = LFHostProfileKindSMS;
      expectedInputProfile = LFInputProfileKindSMS;
      expectedLabel = @"Sega Master System display";
      break;
    case 1U:
      expectedProfile = LFHostProfileKindGameGear;
      expectedInputProfile = LFInputProfileKindGameGear;
      expectedWidth = 160U;
      expectedHeight = 144U;
      expectedChannels = 2U;
      expectedMask = UINT32_C(0x000200F3);
      expectedLabel = @"Sega Game Gear display";
      break;
    case 2U:
      expectedProfile = LFHostProfileKindGenesis;
      expectedInputProfile = LFInputProfileKindGenesis;
      expectedWidth = 320U;
      expectedHeight = 224U;
      expectedChannels = 2U;
      expectedMask = UINT32_C(0x0000FFFF);
      expectedLabel = @"Sega Genesis display";
      expectedRoute = @"Active Genesis route: Linear";
      break;
    case 3U:
      expectedProfile = LFHostProfileKindGenesis;
      expectedInputProfile = LFInputProfileKindGenesis;
      expectedWidth = 320U;
      expectedHeight = 224U;
      expectedChannels = 2U;
      expectedMask = UINT32_C(0x0000FFFF);
      expectedLabel = @"Sega Genesis display";
      expectedRoute = @"Active Genesis route: 8 KiB SRAM";
      break;
    default:
      return NO;
  }
  const BOOL profileMatches = session.selectedProfileKind == expectedProfile &&
      _presentationProfileKind == expectedProfile &&
      _inputState.profileKind == expectedInputProfile &&
      _inputState.supportedButtonsMask == expectedMask;
  const BOOL frameMatches = frame.displaySurface.width == expectedWidth &&
      frame.displaySurface.height == expectedHeight &&
      frame.displaySurface.bytesPerRow == expectedWidth * 4U &&
      frame.rawIndices.length == expectedWidth * expectedHeight * 3U &&
      frame.displaySurface.rgbaBytes.length ==
          expectedWidth * expectedHeight * 4U &&
      frame.audioProducedSamples > 0U &&
      CGRectGetWidth(_gameView.videoFrame) > 0.0 &&
      CGRectGetHeight(_gameView.videoFrame) > 0.0;
  const BOOL routeMatches = expectedRoute != nil
      ? (!_activeGenesisRouteMenuItem.hidden &&
         !_activeGenesisRouteMenuItem.isEnabled &&
         [_activeGenesisRouteMenuItem.title isEqualToString:expectedRoute] &&
         [_activeGenesisRouteMenuItem.accessibilityLabel
             isEqualToString:expectedRoute])
      : _activeGenesisRouteMenuItem.hidden;
  NSString *help = _gameView.accessibilityHelp;
  const BOOL helpMatches =
      [_gameView.accessibilityLabel isEqualToString:expectedLabel] &&
      [_statusLabel.accessibilityHelp isEqualToString:help] &&
      (_testCoreWaveSystemIndex == 0U
           ? [help containsString:@"Return sends the guest SMS Pause input"]
           : _testCoreWaveSystemIndex == 1U
                 ? [help containsString:@"Return is guest Start"]
                 : [help containsString:@"C is A"]);
  const BOOL footerMatches =
      [_statusLabel.stringValue hasPrefix:@"Audio: "] &&
      ![_statusLabel.stringValue containsString:@"Player 1:"] &&
      ![_statusLabel.stringValue containsString:@"Atari"] &&
      ![_statusLabel.stringValue containsString:@"A78"];
  const BOOL actionsMatch = _resetMenuItem.isEnabled &&
      _pauseMenuItem.isEnabled && _openMenuItem.isEnabled &&
      _openButton.isEnabled;
  LFAudioOutput *audio = lf_live_audio_output;
  const BOOL audioSourceMatches = audio != nil &&
      audio.channelCount == expectedChannels &&
      audio.sourceFormat.sampleRate == 48000.0 &&
      audio.sourceFormat.channelCount == expectedChannels;
  const BOOL audioFrameMatches = _testCoreWaveAudioFrameValid;
  LFProductionViewCapture capture = {0};
  // Check exact pixels at the display scale. Reducing the raster to fit the
  // evidence image can blend a source row with the adjacent letterbox.
  const BOOL viewCaptured = [_gameView
      captureProductionViewForFrame:frame
               boundedLogicalRaster:NO
                            result:&capture];
  const BOOL renderedRGBMatches = viewCaptured &&
      lf_compare_production_rgb(&capture, capture.rgbaBytes.bytes, frame,
                                expectedProfile) == LFProductionViewMatch;
  const BOOL renderedGeometryMatches = viewCaptured &&
      lf_compare_production_geometry(&capture, capture.videoFrame,
                                     capture.nearestFilters,
                                     expectedProfile) ==
          LFProductionViewMatch;
  const BOOL presentationPassed = profileMatches && frameMatches &&
      routeMatches && helpMatches && footerMatches && actionsMatch &&
      audioSourceMatches && audioFrameMatches && renderedRGBMatches &&
      renderedGeometryMatches;
  BOOL captureWritten = YES;
  if (presentationPassed && _testCoreWaveActionStep == 0U &&
      !_testCoreWaveCaptureRequested) {
    NSString *captureLabel = nil;
    switch (_testCoreWaveSystemIndex) {
      case 0U: captureLabel = @"sms"; break;
      case 1U: captureLabel = @"gg"; break;
      case 2U: captureLabel = @"genesis-linear"; break;
      case 3U: captureLabel = @"genesis-sram"; break;
      default: break;
    }
    LFProductionViewCapture evidenceCapture = {0};
    captureWritten = captureLabel != nil &&
        [_gameView captureProductionViewForFrame:frame
                             boundedLogicalRaster:YES
                                          result:&evidenceCapture] &&
        lf_write_core_wave_production_capture(
            self.testCoreWaveScreenshotRootPath, captureLabel, &evidenceCapture,
            frame.generation);
  }
  const BOOL passed = presentationPassed && captureWritten;
  if (passed && _testCoreWaveSystemIndex == 2U) {
    _testCoreWaveGenesisLinearVerified = YES;
  } else if (passed && _testCoreWaveSystemIndex == 3U) {
    _testCoreWaveGenesisSRAMVerified = YES;
  }
  lf_append_test_progress([NSString
      stringWithFormat:
          @"core-wave-admission: presentation index=%lu geometry=%lux%lu profile=%d input=%d route=%d help=%d footer=%d actions=%d audio=%d rendered-rgb=%d rendered-geometry=%d result=%@\n",
          (unsigned long)_testCoreWaveSystemIndex,
          (unsigned long)frame.displaySurface.width,
          (unsigned long)frame.displaySurface.height, profileMatches,
          frameMatches, routeMatches, helpMatches, footerMatches, actionsMatch,
          audioSourceMatches && audioFrameMatches, renderedRGBMatches,
          renderedGeometryMatches,
          passed ? @"pass" : @"fail"]);
  return passed;
#else
  (void)session;
  (void)frame;
  return NO;
#endif
}

- (void)finishCoreWaveAdmission:(BOOL)success {
  if (!self.testCoreWaveAdmission || _testCloseCompleted) {
    return;
  }
  if (_testCoreWaveTimer != nil) {
    [_testCoreWaveTimer invalidate];
    _testCoreWaveTimer = nil;
  }
  if (_testCoreWaveFocusPanel != nil) {
    [_testCoreWaveFocusPanel close];
    _testCoreWaveFocusPanel = nil;
  }
  if (!success) {
    self.exitCode = EXIT_FAILURE;
    _testFlowFailed = YES;
  } else {
    _testCloseCompleted = YES;
    _printedSuccess = YES;
  }
  [self restoreCoreWaveTestForegroundIfOwned];
  lf_append_test_progress(success
      ? @"core-wave-admission: journey=complete result=pass\n"
      : @"core-wave-admission: journey=complete result=fail\n");
  __weak LFHostApplicationDelegate *weakSelf = self;
  [self requestDrainWithCompletion:^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf != nil) {
      [strongSelf->_window performClose:nil];
    }
  }];
}

- (void)failCoreWaveAdmission:(NSString *)reason {
  if (_closeRequested || _testCloseCompleted) {
    return;
  }
  _testFlowFailed = YES;
  self.exitCode = EXIT_FAILURE;
  lf_append_test_progress([NSString
      stringWithFormat:@"core-wave-admission: failure=%@\n",
                           reason.length > 0U ? reason : @"unknown"]);
  [self finishCoreWaveAdmission:NO];
}

- (void)restoreCoreWaveTestForegroundIfOwned {
  if (!self.testCoreWaveAdmission ||
      _testCoreWavePreviousFrontmostApplication == nil ||
      _testCoreWavePreviousFrontmostApplication.isTerminated ||
      _testCoreWavePreviousFrontmostApplication.processIdentifier ==
          NSProcessInfo.processInfo.processIdentifier) {
    return;
  }
  NSRunningApplication *frontmost =
      NSWorkspace.sharedWorkspace.frontmostApplication;
  if (frontmost.processIdentifier !=
      NSProcessInfo.processInfo.processIdentifier) {
    lf_append_test_progress(
        @"core-wave-admission: foreground=not-restored-user-switched\n");
    return;
  }
  if (_testCoreWaveForegroundLaunch) {
    [NSApp yieldActivationToApplication:
        _testCoreWavePreviousFrontmostApplication];
  }
  const BOOL restored =
      [_testCoreWavePreviousFrontmostApplication
          activateWithOptions:NSApplicationActivateAllWindows];
  _testCoreWavePreviousAppRestored = restored;
  lf_append_test_progress(restored
      ? @"core-wave-admission: foreground=previous-app-restored\n"
      : @"core-wave-admission: foreground=restore-unavailable\n");
}
#endif
- (void)openContent:(id)sender {
  (void)sender;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
      self.testNESPlayback || self.testNESInteraction || self.testCliRetry ||
      self.testSchedulerRetry ||
      self.testDrainMode != LFHostTestDrainModeNone) {
    ++_testOpenActionInvocations;
  }
#endif
  if (![self canOpenContent]) {
    return;
  }
  [self showOpenPanel];
}
#if defined(LF_HOST_COLECOLOCO)
- (void)chooseColecoVisionFirmware:(id)sender {
  (void)sender;
  if (_closeRequested || _openPanel != nil || _colecoFirmwarePanel != nil ||
      _errorAlert != nil) {
    return;
  }
  NSOpenPanel *panel = [NSOpenPanel openPanel];
  panel.canChooseFiles = YES;
  panel.canChooseDirectories = NO;
  panel.allowsMultipleSelection = NO;
  panel.allowedContentTypes = @[];
  panel.prompt = @"Choose Firmware";
  _colecoFirmwarePanel = panel;
  [self updateOpenAction];
  __weak LFHostApplicationDelegate *weakSelf = self;
  [panel beginSheetModalForWindow:_window
                completionHandler:^(NSModalResponse response) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || strongSelf->_colecoFirmwarePanel != panel) {
      return;
    }
    strongSelf->_colecoFirmwarePanel = nil;
    [strongSelf updateOpenAction];
    if (response != NSModalResponseOK || panel.URL == nil) {
      [strongSelf restoreGameViewFocus];
      return;
    }
    NSError *error = nil;
    NSData *firmware = LFHostReadColecoVisionFirmwareAtPath(panel.URL.path,
                                                             &error);
    if (firmware == nil) {
      [strongSelf showColecoPreflightError:error];
      return;
    }
    /* Assign only after the candidate passed the bounded read and exact size
       check, preserving a prior selection after cancel or invalid input. */
    strongSelf->_colecoFirmwareBytes = [firmware copy];
    [strongSelf updateOpenAction];
    [strongSelf restoreGameViewFocus];
  }];
}

- (void)clearColecoVisionFirmware:(id)sender {
  (void)sender;
  if (_closeRequested || _colecoFirmwarePanel != nil) {
    return;
  }
  _colecoFirmwareBytes = nil;
  [self updateOpenAction];
}

- (void)showColecoPreflightError:(NSError *)error {
  if (_closeRequested || _errorAlert != nil || error == nil) {
    return;
  }
  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = @"Could not open ColecoVision content";
  alert.informativeText = LFHostContentOpenAlertMessage(error, NO) ?:
      @"The selected ColecoVision file could not be read. Check file access and try again.";
  [alert addButtonWithTitle:@"OK"];
  _errorAlert = alert;
  [self updateOpenAction];
  __weak LFHostApplicationDelegate *weakSelf = self;
  [alert beginSheetModalForWindow:_window completionHandler:^(NSModalResponse response) {
    (void)response;
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || strongSelf->_errorAlert != alert) {
      return;
    }
    strongSelf->_errorAlert = nil;
    [strongSelf updateOpenAction];
    [strongSelf restoreGameViewFocus];
  }];
}
#endif
- (void)resetGame:(id)sender {
  (void)sender;
  if (![self canResetGame]) {
    return;
  }
#if defined(LF_HOST_CORE_WAVE)
  if (lf_reset_reopens_content(_session.selectedProfileKind)) {
    NSString *digest = _session.contentDigest;
    NSString *configurationID = _session.activeConfigurationID;
    if (digest.length == 0U || configurationID.length == 0U) {
      return;
    }
    const BOOL useSRAM = [configurationID
        isEqualToString:@"genewhip-va3-ntsc-u-sram8k"];
    [self beginOpenContentAtPath:_restartContentPath
                    genesisSRAM:useSRAM
                 consumePending:NO
           selectionGeneration:_genesisSRAMSelectionGeneration
          expectedContentDigest:digest
         expectedConfigurationID:configurationID];
    return;
  }
#endif
  [_session queueConsoleResetPulse];
}
- (void)selectGame:(id)sender {
  (void)sender;
#if !defined(LF_HOST_PROFILE_PAL)
  LFHostSession *session = _session;
  if (![self canSelectGame] || session == nil || session != _session ||
      ![session canQueueConsoleSelectPulse]) {
    return;
  }
  [session queueConsoleSelectPulse];
#endif
}
#if defined(LF_HOST_PROFILE_PAL)
- (NSString *)palCapabilitiesHelpText {
  return @"Supported controls: directional input and Button 1 (Z or Space for Player 1; W, A, S, D and F for Player 2).\n\nUnsupported: Button 2, console Reset, media import, persistent game saves, and machine snapshots.\n\nThe palette is approximate and uncalibrated. The generated diagnostic is not evidence of retail-game compatibility.";
}
- (void)showPALCapabilities:(id)sender {
  (void)sender;
  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = @"PAL companion capabilities";
  alert.informativeText = [self palCapabilitiesHelpText];
  [alert addButtonWithTitle:@"OK"];
  [alert runModal];
}
#endif
#if defined(LF_MACOS_HOST_TESTING)
- (void)continueSelectMenuTestWhilePaused:(LFHostSession *)session {
  if (!self.testPanelFlow || session == nil || session != _session ||
      !_sessionPaused || _selectMenuItem.isEnabled ||
      [self canSelectGame] || ![self verifyGameSelectMenuForTest]) {
    _testFlowFailed = YES;
    _testSelectJourneyComplete = YES;
    lf_append_test_progress(
        @"test-assertion-failed: Select menu stayed enabled while paused\n");
    return;
  }
  __weak LFHostSession *weakSession = session;
  [session readConsoleSelectPulseForTesting:^(BOOL pending) {
    LFHostSession *currentSession = weakSession;
    if (currentSession == nil || self->_session != currentSession ||
        !self->_sessionPaused || pending) {
      self->_testFlowFailed = YES;
      self->_testSelectJourneyComplete = YES;
      lf_append_test_progress(
          @"test-assertion-failed: unexpected Select pulse remained while paused\n");
      return;
    }

    /* Exercise the action boundary directly while AppKit has it disabled. */
    [self selectGame:nil];
    [currentSession readConsoleSelectPulseForTesting:^(BOOL stillPending) {
      if (self->_session != currentSession || stillPending ||
          !self->_sessionPaused || self->_selectMenuItem.isEnabled ||
          ![self verifyGameSelectMenuForTest] ||
          ![self verifyGamePauseMenuForTest]) {
        self->_testFlowFailed = YES;
        self->_testSelectJourneyComplete = YES;
        lf_append_test_progress(
            @"test-assertion-failed: paused Select dispatch queued a pulse\n");
        return;
      }
      @synchronized(self) {
        self->_testSelectPauseValidated = YES;
        self->_testSelectResumeRequested = YES;
      }
      lf_append_test_progress(
          @"select-menu-test: paused-disabled=pass direct-dispatch=not-queued\n");
      const BOOL sent = [NSApp sendAction:self->_pauseMenuItem.action
                                       to:self->_pauseMenuItem.target
                                     from:self->_pauseMenuItem];
      if (!sent) {
        self->_testFlowFailed = YES;
        self->_testSelectJourneyComplete = YES;
        lf_append_test_progress(
            @"test-assertion-failed: AppKit did not dispatch Resume\n");
      } else {
        lf_append_test_progress(
            @"select-menu-test: AppKit Resume action=dispatched\n");
      }
    }];
  }];
}
#endif
#if defined(LF_MACOS_HOST_TESTING)
- (void)continueFullScreenTestAfterFrame:(LFHostFrame *)frame {
  if (!self.testPlayerFullScreen || frame == nil || _session == nil ||
      _testFullScreenPhase != 0U || !_steadyUpdatesRunning ||
      _activeGeneration != frame.generation ||
      (_session.selectedProfileKind != LFHostProfileKindA78 &&
       _session.selectedProfileKind != LFHostProfileKindDMG
#if defined(LF_HOST_EXPERIMENTAL_NES)
       && _session.selectedProfileKind != LFHostProfileKindNES
#endif
       )) {
    lf_append_test_progress([NSString
        stringWithFormat:
            @"full-screen: preflight-failed enabled=%d frame=%d session=%d phase=%lu running=%d active=%llu frame-generation=%llu profile=%ld\n",
            self.testPlayerFullScreen, frame != nil, _session != nil,
            (unsigned long)_testFullScreenPhase, _steadyUpdatesRunning,
            (unsigned long long)_activeGeneration,
            (unsigned long long)frame.generation,
            (long)_session.selectedProfileKind]);
    _testFullScreenFailed = YES;
    _testFlowFailed = YES;
    self.exitCode = EXIT_FAILURE;
    [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
    return;
  }
  [NSApp activate];
  [_window makeKeyAndOrderFront:nil];
  [self restoreGameViewFocus];
  if (!_window.isKeyWindow) {
    ++_testFullScreenPolls;
    if (_testFullScreenPolls >= 250U) {
      _testFullScreenFailed = YES;
      _testFlowFailed = YES;
      self.exitCode = EXIT_FAILURE;
      lf_append_test_progress(
          @"full-screen: activation-failed window-never-became-key result=fail\n");
      [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
      return;
    }
    if (!_testFullScreenActivationScheduled) {
      _testFullScreenActivationScheduled = YES;
      __weak LFHostApplicationDelegate *weakSelf = self;
      dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                   (int64_t)(20U * NSEC_PER_MSEC)),
                     dispatch_get_main_queue(), ^{
        LFHostApplicationDelegate *strongSelf = weakSelf;
        if (strongSelf == nil || strongSelf->_closeRequested ||
            strongSelf->_testFullScreenPhase != 0U) {
          return;
        }
        strongSelf->_testFullScreenActivationScheduled = NO;
        [strongSelf continueFullScreenTestAfterFrame:frame];
      });
    }
    return;
  }
  NSMenuItem *viewItem = [NSApp.mainMenu itemWithTitle:@"View"];
  const BOOL viewMenuReady = viewItem != nil && viewItem.submenu == _viewMenu;
  const BOOL itemReady =
      [_viewMenu itemWithTitle:@"Enter Full Screen"] == _fullScreenMenuItem;
  const BOOL targetReady = _fullScreenMenuItem.target == _window;
  const BOOL actionReady =
      _fullScreenMenuItem.action == @selector(toggleFullScreen:);
  const BOOL keyReady = _fullScreenMenuItem.keyEquivalent.length == 0U;
  const BOOL collectionReady =
      (_window.collectionBehavior & NSWindowCollectionBehaviorFullScreenPrimary) !=
      0U;
  const BOOL menuReady = viewMenuReady && itemReady && targetReady &&
                         actionReady && keyReady && collectionReady;
  BOOL profileHelp = NO;
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (_session.selectedProfileKind == LFHostProfileKindNES) {
    NSString *expectedTitle = [NSString
        stringWithFormat:@"libfuturo — Ready: %@", _contentBasename];
    profileHelp = [_gameView.accessibilityLabel
                       isEqualToString:@"Experimental NES display"] &&
        [_gameView.accessibilityHelp containsString:
            @"Arrow keys move, Z is A, X is B"] &&
        [_statusLabel.stringValue hasPrefix:
            @"Experimental NES · nesturbator-ntsc-v1 · Nesturbator v0.1.35"] &&
        [_statusLabel.stringValue containsString:
            @"Arrows Move · Z A · X B · Return Start · Shift Select"] &&
        !_statusLabel.isHidden && _contentBasename.length >= 60U &&
        [_window.title isEqualToString:expectedTitle] &&
        [_window.accessibilityTitle isEqualToString:expectedTitle];
  } else
#endif
  if (_session.selectedProfileKind == LFHostProfileKindDMG) {
    profileHelp = [_gameView.accessibilityLabel isEqualToString:@"DMG display"] &&
        [_statusLabel.stringValue hasPrefix:
            @"Arrows Move · Z A · X B · Return Start · Shift Select"];
  } else {
    profileHelp = [_gameView.accessibilityLabel
                       isEqualToString:@"Atari 7800 display"] &&
        [_statusLabel.stringValue containsString:@"Player 1: Arrows"];
  }
  if (!menuReady || !profileHelp || !_window.isVisible ||
      !_window.isKeyWindow ||
      _window.firstResponder != _gameView || !_muteButton.isEnabled) {
    lf_append_test_progress([NSString
        stringWithFormat:
            @"full-screen: menu-preflight-failed menu=%d help=%d visible=%d key-window=%d focus=%d mute=%d view=%d item=%d target=%d action=%d key=%d collection=%d\n",
            menuReady, profileHelp, _window.isVisible, _window.isKeyWindow,
            _window.firstResponder == _gameView, _muteButton.isEnabled,
            viewMenuReady, itemReady, targetReady, actionReady, keyReady,
            collectionReady]);
    _testFullScreenFailed = YES;
    _testFlowFailed = YES;
    self.exitCode = EXIT_FAILURE;
    [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
    return;
  }

  _testFullScreenSession = _session;
  _testFullScreenProfileKind = _session.selectedProfileKind;
  _testFullScreenGeneration = _activeGeneration;
  _testFullScreenMuted = _audioMuted;
  _testFullScreenSequence = frame.sequence;
  _testFullScreenCreated = 0U;
  _testFullScreenLoads = 0U;
  _testFullScreenDestroyed = 0U;
  _testFullScreenResetSamples = 0U;
  _testFullScreenPolls = 0U;
  _testFullScreenPhase = 1U;
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (_testFullScreenProfileKind == LFHostProfileKindNES) {
    lf_append_test_progress(
        @"full-screen: nes-help=visible,accessible long-basename=complete\n");
  }
#endif
  lf_append_test_progress([NSString
      stringWithFormat:
          @"full-screen: starting profile=%@ generation=%llu sequence=%llu muted=%d\n",
          _testFullScreenProfileKind == LFHostProfileKindDMG ? @"dmg" :
#if defined(LF_HOST_EXPERIMENTAL_NES)
              _testFullScreenProfileKind == LFHostProfileKindNES ? @"nes" :
#endif
                                                                 @"a78",
          (unsigned long long)_testFullScreenGeneration,
          (unsigned long long)_testFullScreenSequence, _testFullScreenMuted]);
  const BOOL sent = [NSApp sendAction:_fullScreenMenuItem.action
                                   to:_fullScreenMenuItem.target
                                 from:_fullScreenMenuItem];
  if (!sent) {
    _testFullScreenFailed = YES;
    _testFlowFailed = YES;
    self.exitCode = EXIT_FAILURE;
    [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
  }
}
- (BOOL)verifyFullScreenSessionIdentity {
  if (!self.testPlayerFullScreen || _session == nil ||
      _session != _testFullScreenSession ||
      _session.selectedProfileKind != _testFullScreenProfileKind ||
      _activeGeneration != _testFullScreenGeneration ||
      _testFullScreenCreated != 0U || _testFullScreenLoads != 0U ||
      _testFullScreenDestroyed != 0U || _testFullScreenResetSamples != 0U ||
      _audioMuted != _testFullScreenMuted || !_window.isVisible ||
      !_steadyUpdatesRunning || _sessionPaused || _pauseRequestPending ||
      _gameView.window != _window || !_muteButton.isEnabled ||
      !_openButton.enabled || !_pauseMenuItem.isEnabled ||
      _resetMenuItem.isEnabled != [self canResetGame] ||
      _selectMenuItem.isEnabled != [self canSelectGame] ||
      ![self canOpenContent] || lf_live_audio_output == nil ||
      lf_live_audio_output.isMuted != _testFullScreenMuted) {
    return NO;
  }
  const CGRect bounds = _gameView.bounds;
  const CGRect video = _gameView.videoFrame;
  CGFloat expectedRatio = _testFullScreenProfileKind == LFHostProfileKindDMG
                              ? 160.0 / 144.0
                              : 320.0 / 242.0;
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (_testFullScreenProfileKind == LFHostProfileKindNES) {
    expectedRatio = 256.0 / 240.0;
  }
#endif
  const CGFloat ratio = video.size.height > 0.0
                            ? video.size.width / video.size.height
                            : 0.0;
  if (CGRectIsEmpty(bounds) || CGRectIsEmpty(video) || ratio <= 0.0 ||
      fabs(ratio - expectedRatio) > 0.01 ||
      CGRectGetMinX(video) < CGRectGetMinX(bounds) - 1.0 ||
      CGRectGetMinY(video) < CGRectGetMinY(bounds) - 1.0 ||
      CGRectGetMaxX(video) > CGRectGetMaxX(bounds) + 1.0 ||
      CGRectGetMaxY(video) > CGRectGetMaxY(bounds) + 1.0) {
    return NO;
  }
  lf_append_test_progress([NSString
      stringWithFormat:
          @"full-screen-geometry: bounds=%.0fx%.0f video=%.0f,%.0f,%.0fx%.0f ratio=%.4f\n",
          (double)bounds.size.width, (double)bounds.size.height,
          (double)video.origin.x, (double)video.origin.y,
          (double)video.size.width, (double)video.size.height, (double)ratio]);
  return YES;
}
- (void)pollFullScreenProgress:(NSTimer *)timer {
  NSAssert([NSThread isMainThread], @"full-screen checks run on AppKit");
  if (!self.testPlayerFullScreen || _closeRequested) {
    [timer invalidate];
    return;
  }
  if (_testFullScreenPhase == 2U &&
      _testLastGuestSequence > _testFullScreenSequence) {
    [timer invalidate];
    if (![self verifyFullScreenSessionIdentity]) {
      _testFullScreenFailed = YES;
      _testFlowFailed = YES;
      self.exitCode = EXIT_FAILURE;
      [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
      return;
    }
    _testFullScreenPhase = 3U;
    _testFullScreenSequence = _testLastGuestSequence;
    _testFullScreenPolls = 0U;
    lf_append_test_progress(
        @"full-screen: entry-preserved-session guest-advanced=pass\n");
    const BOOL sent = [NSApp sendAction:_fullScreenMenuItem.action
                                     to:_fullScreenMenuItem.target
                                   from:_fullScreenMenuItem];
    if (!sent) {
      _testFullScreenFailed = YES;
      _testFlowFailed = YES;
      self.exitCode = EXIT_FAILURE;
      [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
    }
    return;
  }
  if (_testFullScreenPhase == 4U &&
      _testLastGuestSequence > _testFullScreenSequence) {
    [timer invalidate];
    if (![self verifyFullScreenSessionIdentity]) {
      _testFullScreenFailed = YES;
      _testFlowFailed = YES;
      self.exitCode = EXIT_FAILURE;
      [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
      return;
    }
    _testFullScreenPhase = 5U;
    lf_append_test_progress(
        @"full-screen: exit-preserved-session guest-advanced=pass result=pass\n");
    return;
  }
  ++_testFullScreenPolls;
  if (_testFullScreenPolls >= 250U) {
    [timer invalidate];
    _testFullScreenFailed = YES;
    _testFlowFailed = YES;
    self.exitCode = EXIT_FAILURE;
    lf_append_test_progress(
        @"test-assertion-failed: full-screen guest-frame deadline\n");
    [self requestDrainWithCompletion:^{ [self->_window performClose:nil]; }];
  }
}
#endif
- (void)toggleGamePause:(id)sender {
  (void)sender;
  if (![self canPauseGame]) {
    return;
  }
  const BOOL pause = !_sessionPaused;
  LFHostSession *session = _session;
  __weak LFHostSession *weakSession = session;
  const uint64_t attempt = _contentAttempt;
  const uint64_t generation = _activeGeneration;
  _pauseRequestPending = YES;
  [self updateOpenAction];
  [session setSteadyUpdatesPaused:pause
                       completion:^(BOOL success, NSError *error) {
    LFHostSession *completedSession = weakSession;
    if (completedSession == nil || self->_closeRequested ||
        self->_session != completedSession ||
        self->_contentAttempt != attempt ||
        self->_activeGeneration != generation) {
      return;
    }
    self->_pauseRequestPending = NO;
    if (success) {
      self->_sessionPaused = pause;
      if (self->_videoRecorder != nil &&
          (self->_videoRecordingActive || self->_videoRecordingStarting)) {
        [self->_videoRecorder setSubmissionPaused:pause];
        if (self->_videoRecordingActive) {
          self->_videoRecordingPaused = pause;
          [self updateAudioMuteControl];
          [self postAccessibilityAnnouncement:
                    (pause ? @"Video recording paused."
                           : @"Video recording resumed.")
                                     priority:NSAccessibilityPriorityMedium];
        }
      }
      [self updateOpenAction];
#if defined(LF_MACOS_HOST_TESTING)
      if (self.testPanelFlow && pause &&
          self->_testSelectPauseRequested) {
        [self continueSelectMenuTestWhilePaused:completedSession];
      } else if (self.testPanelFlow && !pause &&
                 self->_testSelectResumeRequested) {
        @synchronized(self) {
          self->_testSelectAwaitingPostResumeRelease = YES;
        }
        lf_append_test_progress(
            @"select-menu-test: resume=complete waiting-for-released-input\n");
      }
#endif
      return;
    }
    [self handleSchedulerStart:NO
                         error:error
                       session:completedSession
                    generation:generation
                       attempt:attempt];
  }];
}
#if defined(LF_HOST_DIAGNOSTICS)
- (void)toggleDiagnostics:(id)sender {
  (void)sender;
  [self disarmDeleteAll];
  if (_diagnosticsActive) {
    [self stopDiagnosticsByUser];
    return;
  }
  if (![self canStartDiagnostics]) {
    return;
  }
  [self startDiagnosticsCapture];
}

- (void)stopDiagnosticsByUser {
  [self finalizeDiagnosticsWithReason:LFHostDiagnosticsStopUser
                               status:@"complete"
                             announce:YES
                               reveal:YES
                        clearObserver:YES];
}

- (void)diagnosticsAppendEventType:(NSString *)type
                      guestAdvance:(NSNumber *)guestAdvanceID
                        guestFrame:(NSNumber *)guestFrameSequence
                      hostCallback:(NSNumber *)hostCallbackID {
  [self diagnosticsAppendEventType:type
                      guestAdvance:guestAdvanceID
                        guestFrame:guestFrameSequence
                      hostCallback:hostCallbackID
                       monotonicNS:0U];
}

- (void)diagnosticsAppendEventType:(NSString *)type
                      guestAdvance:(NSNumber *)guestAdvanceID
                        guestFrame:(NSNumber *)guestFrameSequence
                      hostCallback:(NSNumber *)hostCallbackID
                       monotonicNS:(uint64_t)monotonicNS {
  if (type.length == 0U) {
    return;
  }
  BOOL reachedStop = NO;
  LFHostDiagnosticsStopReason stopReason = LFHostDiagnosticsStopUser;
  /* The session may deliver input-received on the caller's thread, so the
     writer state, the timestamp, the sequence and the append all share one
     critical section: that keeps event_seq order, file order and monotonic_ns
     order non-decreasing even when a caller-thread event races a scheduled
     frame. */
  @synchronized(self) {
    LFHostDiagnostics *writer = _diagnostics;
    if (!_diagnosticsActive || writer == nil) {
      return;
    }
    if (monotonicNS == 0U) {
      monotonicNS = lf_nes_replay_monotonic_nanoseconds();
    }
    if (monotonicNS < _diagnosticsLastEventMonotonicNS) {
      monotonicNS = _diagnosticsLastEventMonotonicNS;
    }
    if (monotonicNS == 0U) {
      return;
    }
    _diagnosticsLastEventMonotonicNS = monotonicNS;
    const NSUInteger sequence = ++_diagnosticsEventSequence;
    NSDictionary<NSString *, id> *event = @{
      @"event_seq" : @(sequence),
      @"event_type" : type,
      @"monotonic_ns" : @(monotonicNS),
      @"guest_advance_id" : guestAdvanceID != nil ? guestAdvanceID
                                                  : (id)[NSNull null],
      @"guest_frame_sequence" : guestFrameSequence != nil
          ? guestFrameSequence
          : (id)[NSNull null],
      @"host_callback_id" : hostCallbackID != nil ? hostCallbackID
                                                  : (id)[NSNull null],
    };
    NSError *error = nil;
    if (![writer appendEvent:event error:&error] &&
        writer.hasReachedStopReason) {
      reachedStop = YES;
      stopReason = writer.reachedStopReason;
    }
  }
  if (reachedStop) {
    [self diagnosticsDidReachStopReason:stopReason];
  }
}

- (void)diagnosticsCaptureAppFrameIfNeeded:(LFHostFrame *)frame {
  LFHostDiagnostics *writer = nil;
  BOOL active = NO;
  @synchronized(self) {
    writer = _diagnostics;
    active = _diagnosticsActive;
  }
  if (!active || writer == nil || frame == nil || _gameView == nil) {
    return;
  }
  const uint64_t now = lf_nes_replay_monotonic_nanoseconds();
  uint64_t started = 0U;
  NSUInteger nextCheckpoint = 0U;
  @synchronized(self) {
    started = _diagnosticsStartMonotonicNS;
    nextCheckpoint = _diagnosticsNextCheckpoint;
  }
  if (now == 0U || started == 0U || now < started) {
    return;
  }
  const double elapsedSeconds =
      (double)(now - started) / (double)UINT64_C(1000000000);
  NSUInteger checkpoint = 0U;
  if (nextCheckpoint == 1U) {
    checkpoint = 1U;
  } else if (nextCheckpoint == 2U && elapsedSeconds >= 5.0) {
    checkpoint = 2U;
  } else if (nextCheckpoint == 3U && elapsedSeconds >= 10.0) {
    checkpoint = 3U;
  }
  if (checkpoint == 0U) {
    return;
  }
  /* Both frames in a pair come from the same presented frame: the core-output
     surface the session advanced and the app-rendered view for that same
     frame. Capturing the pair here, on the presented frame, preserves frame
     identity even when the main-queue invalidation coalesces intermediate
     frames. */
  LFDisplaySurface *surface = frame.displaySurface;
  if (surface == nil || surface.width == 0U || surface.height == 0U) {
    return;
  }
  const NSUInteger width = surface.width;
  const NSUInteger height = surface.height;
  NSData *rgba = surface.rgbaBytes;
  const NSUInteger stride = surface.bytesPerRow;
  if (rgba.length < stride * height || stride < width * 4U) {
    return;
  }
  NSData *packed = rgba;
  if (stride != width * 4U) {
    NSMutableData *tight = [NSMutableData dataWithLength:width * height * 4U];
    uint8_t *destination = tight.mutableBytes;
    const uint8_t *source = rgba.bytes;
    for (NSUInteger row = 0U; row < height; ++row) {
      memcpy(destination + row * width * 4U, source + row * stride,
             width * 4U);
    }
    packed = tight;
  }
  /* Take the app-rendered frame first. The view only renders the frame it is
     currently presenting, so a newer presented frame refuses this capture. If
     that happened after the core frame was written, the checkpoint would be
     spent with no app frame and the bundle would have no render evidence.
     Refuse here instead and leave the checkpoint for the next presented frame. */
  LFProductionViewCapture capture = {0};
  const BOOL captured = [_gameView captureProductionViewForFrame:frame
                                            boundedLogicalRaster:YES
                                                          result:&capture];
  if (!captured) {
    return;
  }
  /* The Phase 14 replay derivation emits exactly one frame-output per completed
     advance, from advance-finished; this presentation checkpoint must not add a
     second one. The render-started/render-completed pair carries one host
     callback id that also lands on the app frame, so the frame and its
     render-completed event share (guest_advance_id, guest_frame_sequence,
     host_callback_id, monotonic_ns). */
  NSUInteger callbackValue = 0U;
  @synchronized(self) {
    callbackValue = ++_diagnosticsHostCallbackSequence;
  }
  NSNumber *callbackID = @(callbackValue);
  NSError *error = nil;
  if (![writer writeFrameForBoundary:@"core"
                          checkpoint:checkpoint
                                rgba:packed
                               width:width
                              height:height
                         monotonicNS:now
                      guestAdvanceID:frame.sequence
                      hostCallbackID:nil
                               error:&error]) {
    if (writer.hasReachedStopReason) {
      [self diagnosticsDidReachStopReason:writer.reachedStopReason];
    }
    return;
  }
  [self diagnosticsAppendEventType:@"render-started"
                      guestAdvance:@(frame.sequence)
                        guestFrame:@(frame.sequence)
                      hostCallback:callbackID];
  const uint64_t sampledAppNow = lf_nes_replay_monotonic_nanoseconds();
  /* Append the render-completed event and write the app frame inside one
     critical section, with one clamped timestamp for both. A concurrent
     finalize takes this same lock to snapshot the writer, so it can never keep
     an app frame whose matching render-completed event is missing. The event
     is appended first: if the frame write then fails, the bundle has an event
     without a frame (accepted) rather than a frame without its event
     (rejected by the verifier). */
  @synchronized(self) {
    if (!_diagnosticsActive || _diagnostics == nil) {
      return;
    }
    uint64_t appNow = sampledAppNow;
    if (appNow == 0U) {
      appNow = lf_nes_replay_monotonic_nanoseconds();
    }
    if (appNow < _diagnosticsLastEventMonotonicNS) {
      appNow = _diagnosticsLastEventMonotonicNS;
    }
    if (appNow == 0U) {
      return;
    }
    [self diagnosticsAppendEventType:@"render-completed"
                        guestAdvance:@(frame.sequence)
                          guestFrame:@(frame.sequence)
                        hostCallback:callbackID
                         monotonicNS:appNow];
    if (_diagnosticsActive && captured) {
      NSError *appError = nil;
      if (![_diagnostics writeFrameForBoundary:@"app"
                                    checkpoint:checkpoint
                                          rgba:capture.rgbaBytes
                                         width:capture.pixelWidth
                                        height:capture.pixelHeight
                                   monotonicNS:appNow
                                guestAdvanceID:frame.sequence
                                hostCallbackID:callbackID
                                         error:&appError]) {
        if (_diagnostics.hasReachedStopReason) {
          [self diagnosticsDidReachStopReason:_diagnostics.reachedStopReason];
        }
      }
    }
  }
  @synchronized(self) {
    _diagnosticsNextCheckpoint = checkpoint + 1U;
  }
}

- (void)diagnosticsObserverEvent:(LFHostSessionEvent)event
                           frame:(LFHostFrame *)frame
                    audioSamples:(NSData *)audioSamples
           audioCapacitySamples:(NSUInteger)audioCapacitySamples
                    inputButtons:(uint32_t)inputButtons {
  (void)audioSamples;
  (void)audioCapacitySamples;
  (void)inputButtons;
  LFHostDiagnostics *writer = nil;
  BOOL active = NO;
  @synchronized(self) {
    writer = _diagnostics;
    active = _diagnosticsActive;
  }
  if (!active || writer == nil) {
    return;
  }
  NSUInteger advanceOrdinal = 0U;
  if (event == LFHostSessionEventAdvanceStarted) {
    @synchronized(self) {
      advanceOrdinal = ++_diagnosticsAdvanceOrdinal;
    }
  } else {
    @synchronized(self) {
      advanceOrdinal = _diagnosticsAdvanceOrdinal;
    }
  }
  /* Mirror the Phase 14 replay mapping pinned by Plan 15-01: guest_advance_id
     is the advance ordinal; audio events set guest_frame_sequence to the same
     value; audio-submitted and invalidation-scheduled carry a host callback
     id; invalidation-scheduled uses the frame sequence for both ids; and an
     advance-completed with a frame emits a second per-frame frame-output. */
  NSNumber *advanceID = advanceOrdinal > 0U ? @(advanceOrdinal) : nil;
  NSString *type = nil;
  NSNumber *guestAdvance = advanceID;
  NSNumber *guestFrame = nil;
  NSNumber *callbackID = nil;
  switch (event) {
    case LFHostSessionEventInputReceived:
      type = @"input-received";
      break;
    case LFHostSessionEventInputSampled:
      type = @"input-sampled";
      break;
    case LFHostSessionEventAdvanceStarted:
      type = @"advance-started";
      break;
    case LFHostSessionEventCoreAdvanceStarted:
      type = @"core-advance-started";
      break;
    case LFHostSessionEventAudioOutputReady:
      type = @"audio-output";
      guestFrame = advanceID;
      break;
    case LFHostSessionEventAudioSubmitted:
      type = @"audio-submitted";
      guestFrame = advanceID;
      @synchronized(self) {
        callbackID = @(++_diagnosticsHostCallbackSequence);
      }
      break;
    case LFHostSessionEventFrameInvalidationScheduled:
      type = @"invalidation-scheduled";
      if (frame != nil) {
        guestAdvance = @(frame.sequence);
        guestFrame = @(frame.sequence);
      }
      @synchronized(self) {
        callbackID = @(++_diagnosticsHostCallbackSequence);
      }
      break;
    case LFHostSessionEventAdvanceFinished:
      if (frame != nil) {
        [self diagnosticsAppendEventType:@"advance-completed"
                            guestAdvance:advanceID
                              guestFrame:@(frame.sequence)
                            hostCallback:nil];
        [self diagnosticsAppendEventType:@"frame-output"
                            guestAdvance:advanceID
                              guestFrame:@(frame.sequence)
                            hostCallback:nil];
      } else {
        [self diagnosticsAppendEventType:@"advance-completed"
                            guestAdvance:advanceID
                              guestFrame:nil
                            hostCallback:nil];
      }
      return;
    default:
      /* Lifecycle events are not part of the diagnostics stream. */
      return;
  }
  [self diagnosticsAppendEventType:type
                      guestAdvance:guestAdvance
                        guestFrame:guestFrame
                      hostCallback:callbackID];
}

- (void)diagnosticsDidReachStopReason:(LFHostDiagnosticsStopReason)reason {
  LFHostDiagnostics *stopped = nil;
  @synchronized(self) {
    if (!_diagnosticsActive) {
      return;
    }
    _diagnosticsActive = NO;
    stopped = _diagnostics;
  }
  dispatch_async(dispatch_get_main_queue(), ^{
    LFHostDiagnostics *current = nil;
    @synchronized(self) {
      current = self->_diagnostics;
    }
    /* Only finalize the exact writer that reached the bound. A new capture can
       start after the active flag clears, and a user Stop can replace the
       writer; neither must be finalized with this older stop reason. */
    if (stopped == nil || current != stopped) {
      return;
    }
    if (reason == LFHostDiagnosticsStopWriteFailure) {
      /* The status is unused here: finalizeDiagnosticsWithReason: abandons an
         interrupted write-failure capture instead of publishing a bundle. */
      [self finalizeDiagnosticsWithReason:reason
                                   status:@"complete"
                                 announce:NO
                                   reveal:YES
                            clearObserver:YES];
    } else if (reason == LFHostDiagnosticsStopDuration ||
               reason == LFHostDiagnosticsStopEvents ||
               reason == LFHostDiagnosticsStopFrames ||
               reason == LFHostDiagnosticsStopSize) {
      [self finalizeDiagnosticsWithReason:reason
                                   status:@"stopped-at-limit"
                                 announce:YES
                                   reveal:YES
                            clearObserver:YES];
    } else {
      [self finalizeDiagnosticsWithReason:reason
                                   status:@"complete"
                                 announce:NO
                                   reveal:YES
                            clearObserver:YES];
    }
  });
}

- (void)finalizeDiagnosticsWithReason:(LFHostDiagnosticsStopReason)reason
                               status:(NSString *)status
                             announce:(BOOL)announce
                               reveal:(BOOL)reveal
                        clearObserver:(BOOL)clearObserver {
  LFHostDiagnostics *writer = nil;
  @synchronized(self) {
    writer = _diagnostics;
  }
  if (writer == nil) {
    return;
  }
  NSError *error = nil;
  BOOL finalized = NO;
  if (writer.isActive) {
    if (reason == LFHostDiagnosticsStopWriteFailure) {
      /* A frame/event write failure is an interrupted capture. Abandon it so
         the manifest stays recording with INCOMPLETE and the sidecar remains
         readable; never ask finalizeWithReason: for an invalid status. */
      [writer abandon];
    } else {
      finalized = [writer finalizeWithReason:reason
                                      status:status
                                       error:&error];
    }
  }
  NSURL *bundleURL = writer.bundleURL;
  _diagnosticsLastBundleURL = bundleURL;
  _diagnosticsLastFinalizeSucceeded = finalized;
  @synchronized(self) {
    _diagnosticsActive = NO;
    _diagnosticsRecording = NO;
  }
  if (clearObserver && _session != nil) {
    [_session setDiagnosticsObserver:nil];
  }
  @synchronized(self) {
    _diagnostics = nil;
    _diagnosticsObserverBlock = nil;
  }
  [self refreshDiagnosticsFooter];
  if (finalized) {
    /* Only a successful finalize publishes a report pair; that bundle becomes
       the copy source. A failed finalize leaves any earlier source intact. */
    @synchronized(self) {
      _lastSupportReportBundleURL = bundleURL;
    }
    /* Reveal first, then announce only if the reveal succeeded; a failed reveal
       presents the reveal-failure alert, which is the feedback. */
    const BOOL revealed =
        reveal ? [self revealDiagnosticsBundleURL:bundleURL] : NO;
    if (announce && revealed) {
      NSString *text = (reason == LFHostDiagnosticsStopUser ||
                        reason == LFHostDiagnosticsStopQuit)
                           ? @"Diagnostics saved. Showing the bundle in Finder."
                           : @"Diagnostics stopped at the capture limit. Saved and shown in Finder.";
      [self postAccessibilityAnnouncement:text
                                 priority:NSAccessibilityPriorityMedium];
    }
  } else {
    [self presentDiagnosticsAlert:LFDiagnosticsAlertWriteFailure];
    if (reveal) {
      [self revealDiagnosticsBundleURL:bundleURL];
    }
  }
}

- (void)refreshDiagnosticsFooter {
  [self updateAudioMuteControl];
  if (_statusLabel != nil) {
    NSAccessibilityPostNotification(
        _statusLabel, NSAccessibilityValueChangedNotification);
  }
  if (_diagnosticsMenuItem != nil) {
    _diagnosticsMenuItem.title =
        _diagnosticsActive ? @"Stop Diagnostics" : @"Start Diagnostics";
  }
  [self updateOpenAction];
}

- (NSURL *)diagnosticsRootURLCreatingIfNeeded:(NSError **)error {
  NSString *path = nil;
  NSString *appOwnedRoot = nil;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDiagnosticsRootPath.length > 0U) {
    path = self.testDiagnosticsRootPath;
  }
#endif
  if (path.length == 0U) {
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(
        NSApplicationSupportDirectory, NSUserDomainMask, YES);
    if (paths.count == 0U) {
      if (error != NULL) {
        *error = [NSError
            errorWithDomain:LFHostDiagnosticsErrorDomain
                       code:LFHostDiagnosticsErrorWriteFailure
                   userInfo:@{
                     NSLocalizedDescriptionKey : @"The Application Support "
                                                 @"folder is unavailable."
                   }];
      }
      return nil;
    }
    appOwnedRoot =
        [paths.firstObject stringByAppendingPathComponent:@"libfuturo"];
    path = [appOwnedRoot stringByAppendingPathComponent:@"diagnostics"];
  }
  NSMutableString *current = [NSMutableString string];
  for (NSString *component in path.pathComponents) {
    if ([component isEqualToString:@"/"]) {
      [current appendString:@"/"];
      continue;
    }
    if (current.length > 0U && ![current hasSuffix:@"/"]) {
      [current appendString:@"/"];
    }
    [current appendString:component];
    struct stat info = {0};
    BOOL reject = NO;
    if (lstat(current.fileSystemRepresentation, &info) != 0) {
      if (errno != ENOENT ||
          (mkdir(current.fileSystemRepresentation, 0700) != 0 &&
           errno != EEXIST)) {
        reject = YES;
      }
    } else if (appOwnedRoot != nil) {
      /* The app-owned root must be a real directory tree. A symlinked or
         non-directory intermediate (for example a planted
         ~/Library/Application Support/libfuturo) would make mkdir follow the
         link and write the bundle outside the app-owned root. */
      const BOOL appOwned =
          [current isEqualToString:appOwnedRoot] ||
          [current hasPrefix:[appOwnedRoot stringByAppendingString:@"/"]];
      if (appOwned && (S_ISLNK(info.st_mode) || !S_ISDIR(info.st_mode))) {
        reject = YES;
      }
    }
    if (reject) {
      if (error != NULL) {
        *error = [NSError
            errorWithDomain:LFHostDiagnosticsErrorDomain
                       code:LFHostDiagnosticsErrorWriteFailure
                   userInfo:@{
                     NSLocalizedDescriptionKey :
                         @"The diagnostics folder could not be created."
                   }];
      }
      return nil;
    }
  }
  if (chmod(path.fileSystemRepresentation, 0700) != 0) {
    if (error != NULL) {
      *error = [NSError
          errorWithDomain:LFHostDiagnosticsErrorDomain
                     code:LFHostDiagnosticsErrorWriteFailure
                 userInfo:@{
                   NSLocalizedDescriptionKey :
                       @"The diagnostics folder is not private."
                 }];
    }
    return nil;
  }
  struct stat info = {0};
  if (lstat(path.fileSystemRepresentation, &info) != 0 ||
      !S_ISDIR(info.st_mode) || info.st_uid != getuid() ||
      (info.st_mode & (mode_t)077) != 0) {
    if (error != NULL) {
      *error = [NSError
          errorWithDomain:LFHostDiagnosticsErrorDomain
                     code:LFHostDiagnosticsErrorWriteFailure
                 userInfo:@{
                   NSLocalizedDescriptionKey :
                       @"The diagnostics folder is not private."
                 }];
    }
    return nil;
  }
  return [NSURL fileURLWithPath:path isDirectory:YES];
}

- (NSURL *)diagnosticsRootURLForScanning {
  NSString *path = nil;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDiagnosticsRootPath.length == 0U) {
    /* A test build with no explicit diagnostics root must not read or react to
       the user's real Application Support tree, mirroring the failure-write
       guard. */
    return nil;
  }
  path = self.testDiagnosticsRootPath;
#else
  NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(
      NSApplicationSupportDirectory, NSUserDomainMask, YES);
  if (paths.count == 0U) {
    return nil;
  }
  path = [[paths.firstObject stringByAppendingPathComponent:@"libfuturo"]
      stringByAppendingPathComponent:@"diagnostics"];
#endif
  if (path.length == 0U) {
    return nil;
  }
  return [NSURL fileURLWithPath:path isDirectory:YES];
}

- (NSArray<NSURL *> *)incompleteDiagnosticsBundlesAtRoot:(NSURL *)rootURL {
  if (rootURL == nil ||
      !lf_incomplete_private_entry(rootURL.path, YES)) {
    return @[];
  }
  DIR *directory = opendir(rootURL.path.fileSystemRepresentation);
  if (directory == NULL) {
    return @[];
  }
  NSMutableArray<NSURL *> *matches = [NSMutableArray array];
  NSUInteger seen = 0U;
  struct dirent *entry = NULL;
  while ((entry = readdir(directory)) != NULL &&
         seen < kLFIncompleteScanMaxEntries) {
    ++seen;
    const char *name = entry->d_name;
    if (strcmp(name, ".") == 0 || strcmp(name, "..") == 0 ||
        name[0] == '.' || name[0] == '\0') {
      continue;
    }
    NSString *bundleName = [NSString stringWithUTF8String:name];
    if (bundleName.length == 0U) {
      continue;
    }
    NSString *bundlePath =
        [rootURL.path stringByAppendingPathComponent:bundleName];
    if (!lf_incomplete_private_entry(bundlePath, YES)) {
      continue;
    }
    if (!lf_incomplete_private_entry(
            [bundlePath stringByAppendingPathComponent:@"INCOMPLETE"], NO)) {
      continue;
    }
    NSString *manifestPath =
        [bundlePath stringByAppendingPathComponent:@"manifest.json"];
    if (!lf_incomplete_private_entry(manifestPath, NO)) {
      continue;
    }
    NSData *manifestData = lf_incomplete_read_bounded_manifest(manifestPath);
    if (manifestData == nil) {
      continue;
    }
    id object = [NSJSONSerialization JSONObjectWithData:manifestData
                                                options:0
                                                  error:NULL];
    if (![object isKindOfClass:[NSDictionary class]] ||
        ![((NSDictionary *)object)[@"status"] isEqualToString:@"recording"]) {
      continue;
    }
    [matches addObject:[NSURL fileURLWithPath:bundlePath isDirectory:YES]];
  }
  (void)closedir(directory);
  [matches sortUsingComparator:^NSComparisonResult(NSURL *first,
                                                   NSURL *second) {
    /* Timestamp names sort lexically, so descending names put the newest
       bundle first. */
    return [second.lastPathComponent compare:first.lastPathComponent
                                     options:NSLiteralSearch];
  }];
  return [matches copy];
}

- (NSUserDefaults *)diagnosticsOfferDefaults {
  if (_diagnosticsOfferDefaults != nil) {
    return _diagnosticsOfferDefaults;
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDefaultsSuiteName.length > 0U) {
    NSUserDefaults *suite =
        [[NSUserDefaults alloc] initWithSuiteName:self.testDefaultsSuiteName];
    if (suite != nil) {
      _diagnosticsOfferDefaults = suite;
      return suite;
    }
  }
#endif
  _diagnosticsOfferDefaults = [NSUserDefaults standardUserDefaults];
  return _diagnosticsOfferDefaults;
}

- (NSString *)incompleteOfferKeyForBundleName:(NSString *)bundleName {
  return [NSString
      stringWithFormat:@"libfuturo.diagnostics.incomplete-offered.%@",
                       bundleName];
}

- (BOOL)incompleteBundleWasOffered:(NSString *)bundleName {
  if (bundleName.length == 0U) {
    return NO;
  }
  return [[self diagnosticsOfferDefaults]
      boolForKey:[self incompleteOfferKeyForBundleName:bundleName]];
}

- (void)markIncompleteBundleOffered:(NSString *)bundleName {
  if (bundleName.length == 0U) {
    return;
  }
  NSUserDefaults *defaults = [self diagnosticsOfferDefaults];
  [defaults setBool:YES
             forKey:[self incompleteOfferKeyForBundleName:bundleName]];
  /* The offer marker is the only durable state; flush it so a later launch in
     another process observes it even after a fast exit. */
  [defaults synchronize];
}

- (void)refreshIncompleteDiagnosticsMenu {
  if (_incompleteDiagnosticsMenuItem != nil) {
    _incompleteDiagnosticsMenuItem.enabled =
        _incompleteDiagnosticsBundleURLs.count > 0U;
  }
  if (_gameMenu != nil) {
    [_gameMenu update];
  }
}

- (void)detectIncompleteDiagnosticsEvidence {
  _incompleteDiagnosticsDetectFinished = YES;
  NSURL *rootURL = [self diagnosticsRootURLForScanning];
  if (rootURL == nil) {
    _incompleteDiagnosticsBundleURLs = @[];
    [self refreshIncompleteDiagnosticsMenu];
    return;
  }
  NSArray<NSURL *> *bundles =
      [self incompleteDiagnosticsBundlesAtRoot:rootURL];
  _incompleteDiagnosticsBundleURLs = bundles;
  [self refreshIncompleteDiagnosticsMenu];
  NSMutableArray<NSURL *> *offers = [NSMutableArray array];
  for (NSURL *bundleURL in bundles) {
    if (offers.count >= kLFIncompleteOfferMaxPerLaunch) {
      break;
    }
    if (![self incompleteBundleWasOffered:bundleURL.lastPathComponent]) {
      [offers addObject:bundleURL];
    }
  }
  _incompleteDiagnosticsOfferQueue = offers;
}

- (void)presentNextIncompleteDiagnosticsOffer {
  if (_incompleteDiagnosticsOfferQueue.count == 0U) {
    /* Every queued offer resolved; only now may the initial picker start. */
#if defined(LF_MACOS_HOST_TESTING)
    const BOOL hasContentPath = self.contentPath.length > 0U;
#else
    const BOOL hasContentPath = NO;
#endif
    if (!hasContentPath && !_closeRequested) {
      [self showOpenPanel];
    }
    return;
  }
  NSURL *bundleURL = _incompleteDiagnosticsOfferQueue.firstObject;
  [_incompleteDiagnosticsOfferQueue removeObjectAtIndex:0];
  [self presentIncompleteDiagnosticsAlertForBundleURL:bundleURL];
}

- (void)presentIncompleteDiagnosticsAlertForBundleURL:(NSURL *)bundleURL {
  if (_window == nil || bundleURL == nil ||
      _incompleteEvidenceAlert != nil || _errorAlert != nil) {
    return;
  }
  /* One offer per bundle over time: mark the preference when the alert is
     presented, never by writing inside the bundle. */
  [self markIncompleteBundleOffered:bundleURL.lastPathComponent];
  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = @"Incomplete diagnostics evidence";
  alert.informativeText =
      @"The player exited before finishing a diagnostics capture. This folder "
      @"contains incomplete in-app evidence that may help diagnose the exit. "
      @"It is not a crash report and does not capture the crash itself.";
  [alert addButtonWithTitle:@"Show in Finder"];
  [alert addButtonWithTitle:@"Not Now"];
  _incompleteEvidenceAlert = alert;
  _incompleteDiagnosticsAlertPresented = YES;
  [self postAccessibilityAnnouncement:alert.messageText
                             priority:NSAccessibilityPriorityHigh];
  __weak LFHostApplicationDelegate *weakSelf = self;
  [alert beginSheetModalForWindow:_window
               completionHandler:^(NSModalResponse response) {
                 LFHostApplicationDelegate *strongSelf = weakSelf;
                 if (strongSelf == nil) {
                   return;
                 }
                 if (strongSelf->_incompleteEvidenceAlert == alert) {
                   strongSelf->_incompleteEvidenceAlert = nil;
                 }
                 if (response == NSAlertFirstButtonReturn) {
                   [strongSelf revealDiagnosticsBundleURL:bundleURL];
                 }
                 [strongSelf restoreGameViewFocus];
                 if (strongSelf->_closeRequested) {
                   return;
                 }
                 [strongSelf presentNextIncompleteDiagnosticsOffer];
               }];
}

- (void)inspectIncompleteDiagnostics:(id)sender {
  (void)sender;
  [self disarmDeleteAll];
  if (_incompleteDiagnosticsBundleURLs.count == 0U) {
    return;
  }
  /* Record the inspected bundle before revealing it; the reveal path also sets
     this, but recording here keeps the wiring explicit for retention. */
  _inspectedDiagnosticsBundleURL = _incompleteDiagnosticsBundleURLs.firstObject;
  [self revealDiagnosticsBundleURL:_incompleteDiagnosticsBundleURLs.firstObject];
}

- (void)startDiagnosticsCapture {
  [self disarmDeleteAll];
  if (_session == nil) {
    [self presentDiagnosticsAlert:LFDiagnosticsAlertStartFailure];
    return;
  }
  NSString *digest = _session.contentDigest;
  const NSUInteger contentByteLength = _session.contentByteLength;
  if (digest.length != 64U || contentByteLength == 0U) {
    [self presentDiagnosticsAlert:LFDiagnosticsAlertStartFailure];
    return;
  }
  NSError *error = nil;
  NSURL *rootURL = [self diagnosticsRootURLCreatingIfNeeded:&error];
  if (rootURL == nil) {
    [self presentDiagnosticsAlert:LFDiagnosticsAlertStartFailure];
    return;
  }
  NSString *appVersion =
      NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"];
  if (appVersion.length == 0U) {
    appVersion = @"0.1";
  }
  /* Report the profile this session actually opened, not a fixed product
     label: LF_HOST_DIAGNOSTICS is compiled into the default A78/DMG and PAL
     products too, where the NES identity would be wrong. */
  NSString *profileIdentity = _session.diagnosticsProfileIdentity;
  if (profileIdentity.length == 0U) {
    [self presentDiagnosticsAlert:LFDiagnosticsAlertStartFailure];
    return;
  }
  LFHostDiagnostics *writer = [[LFHostDiagnostics alloc]
      initWithRootURL:rootURL
           appVersion:appVersion
             buildRev:@LF_HOST_BUILD_REVISION
      profileIdentity:profileIdentity
          contentKind:@"user-selected"
        contentDigest:digest
  contentByteLength:contentByteLength
               error:&error];
  if (writer == nil) {
    [self presentDiagnosticsAlert:LFDiagnosticsAlertStartFailure];
    return;
  }
  /* Prune only after the replacement bundle exists, so a failed start never
     deletes older evidence without a replacement. The new bundle and the
     inspected bundle are protected, so pruning can never select them and the
     absolute cap still holds after creation. */
  NSMutableArray<NSURL *> *protecting = [NSMutableArray array];
  if (_inspectedDiagnosticsBundleURL != nil) {
    [protecting addObject:_inspectedDiagnosticsBundleURL];
  }
  [protecting addObject:writer.bundleURL];
#if defined(LF_MACOS_HOST_TESTING)
  const NSUInteger pruneAnnouncementsBefore =
      [self accessibilityAnnouncementCountForTest];
  NSString *pruneFooterBefore =
      [self diagnosticsFooterAccessibilityLabelForTest];
#endif
  (void)[LFHostDiagnosticsStore pruneRootURL:rootURL
                                leavingAtMost:10U
                                  protecting:protecting];
#if defined(LF_MACOS_HOST_TESTING)
  _testPruneAnnouncementDelta =
      [self accessibilityAnnouncementCountForTest] - pruneAnnouncementsBefore;
  NSString *pruneFooterAfter =
      [self diagnosticsFooterAccessibilityLabelForTest];
  _testPruneFooterChanged = !(pruneFooterBefore == pruneFooterAfter ||
                              [pruneFooterBefore
                                  isEqualToString:pruneFooterAfter]);
  _testPruneRecorded = YES;
#endif
  @synchronized(self) {
    _diagnostics = writer;
    _diagnosticsActive = YES;
    _diagnosticsStartMonotonicNS = lf_nes_replay_monotonic_nanoseconds();
    _diagnosticsNextCheckpoint = 1U;
    _diagnosticsAdvanceOrdinal = 0U;
    _diagnosticsHostCallbackSequence = 0U;
    _diagnosticsEventSequence = 0U;
    _diagnosticsLastEventMonotonicNS = 0U;
  }
  _diagnosticsRecording = YES;
  __weak LFHostApplicationDelegate *weakSelf = self;
  LFHostAppDiagnosticsObserver observer = ^(
      LFHostSessionEvent event, LFHostFrame *_Nullable frame,
      NSData *_Nullable audioSamples, NSUInteger audioCapacitySamples,
      uint32_t inputButtons) {
    [weakSelf diagnosticsObserverEvent:event
                                 frame:frame
                          audioSamples:audioSamples
                 audioCapacitySamples:audioCapacitySamples
                          inputButtons:inputButtons];
  };
  _diagnosticsObserverBlock = [observer copy];
  [_session setDiagnosticsObserver:_diagnosticsObserverBlock];
  [self refreshDiagnosticsFooter];
  [self postAccessibilityAnnouncement:@"Diagnostics recording started."
                             priority:NSAccessibilityPriorityMedium];
}

- (BOOL)revealDiagnosticsBundleURL:(NSURL *)bundleURL {
  if (bundleURL == nil) {
    return NO;
  }
  /* Remember the bundle the user is looking at so retention never removes it. */
  _inspectedDiagnosticsBundleURL = bundleURL;
  if (_diagnosticsRevealRecorder != nil) {
    _diagnosticsRevealRecorder(bundleURL.path);
  }
#if defined(LF_MACOS_HOST_TESTING)
  /* A supervised test journey must never open a real Finder window on its
     temp bundle. The injected recorder stands in for the reveal and the
     journey asserts it fired; treat the reveal as successful unless the
     journey explicitly forces the reveal-failure branch. */
  if (_diagnosticsRevealFailureForTesting) {
    [self presentDiagnosticsAlert:LFDiagnosticsAlertRevealFailure];
    return NO;
  }
  return YES;
#else
  NSFileManager *manager = [NSFileManager defaultManager];
  BOOL isDirectory = NO;
  const BOOL exists =
      [manager fileExistsAtPath:bundleURL.path isDirectory:&isDirectory];
  const BOOL finderRunning = [NSRunningApplication
      runningApplicationsWithBundleIdentifier:@"com.apple.finder"]
      .count > 0U;
  if (exists && isDirectory && finderRunning) {
    [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[ bundleURL ]];
    return YES;
  }
  [self presentDiagnosticsAlert:LFDiagnosticsAlertRevealFailure];
  return NO;
#endif
}

- (void)presentDiagnosticsAlert:(LFDiagnosticsAlertKind)kind {
#if defined(LF_MACOS_HOST_TESTING)
  if (_testSuppressDiagnosticsAlerts) {
    return;
  }
#endif
  if (_window == nil) {
    return;
  }
  if (_errorAlert != nil) {
    /* Queue the newest failure kind instead of silently dropping it; it is
       presented after the current sheet dismisses. */
    _pendingDiagnosticsAlertKind = kind;
    _hasPendingDiagnosticsAlert = YES;
    return;
  }
  NSAlert *alert = [[NSAlert alloc] init];
  switch (kind) {
    case LFDiagnosticsAlertStartFailure:
      alert.messageText = @"Could not start diagnostics";
      alert.informativeText =
          @"The player could not create the diagnostics folder in "
          @"Application Support. Check that your home folder is writable and "
          @"try again.";
      break;
    case LFDiagnosticsAlertWriteFailure:
      alert.messageText = @"Diagnostics stopped";
      alert.informativeText =
          @"The player could not finish writing the diagnostics bundle. Any "
          @"evidence that was recorded has been kept and shown in Finder.";
      break;
    case LFDiagnosticsAlertRevealFailure:
      alert.messageText = @"Diagnostics saved";
      alert.informativeText =
          @"The bundle was saved, but Finder could not open it. In Finder, "
          @"choose Go > Go to Folder… and enter ~/Library/Application "
          @"Support/libfuturo/diagnostics.";
      break;
  }
  [alert addButtonWithTitle:@"Dismiss Error"];
  _errorAlert = alert;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDiagnosticsMode == LFHostTestDiagnosticsModeWriteFailure ||
      self.testDiagnosticsMode ==
          LFHostTestDiagnosticsModeReportWriteFailure ||
      self.testDiagnosticsMode == LFHostTestDiagnosticsModeStartFailure ||
      self.testDiagnosticsMode == LFHostTestDiagnosticsModeRevealFailure) {
    _diagnosticsTestSawAlert = YES;
  }
#endif
  [self postAccessibilityAnnouncement:alert.messageText
                             priority:NSAccessibilityPriorityHigh];
  [self updateOpenAction];
  __weak LFHostApplicationDelegate *weakSelf = self;
  [alert beginSheetModalForWindow:_window
               completionHandler:^(NSModalResponse response) {
                 (void)response;
                 LFHostApplicationDelegate *strongSelf = weakSelf;
                 if (strongSelf == nil) {
                   return;
                 }
                 if (strongSelf->_errorAlert == alert) {
                   strongSelf->_errorAlert = nil;
                 }
                 [strongSelf updateOpenAction];
                 [strongSelf restoreGameViewFocus];
                 if (strongSelf->_hasPendingDiagnosticsAlert) {
                   const LFDiagnosticsAlertKind pending =
                       strongSelf->_pendingDiagnosticsAlertKind;
                   strongSelf->_hasPendingDiagnosticsAlert = NO;
                   [strongSelf presentDiagnosticsAlert:pending];
                 }
               }];
}

- (BOOL)lf_isFailureDiagnosticsMode {
#if defined(LF_MACOS_HOST_TESTING)
  return self.testDiagnosticsMode ==
             LFHostTestDiagnosticsModeFailureContentRead ||
         self.testDiagnosticsMode ==
             LFHostTestDiagnosticsModeFailureProfileRejection ||
         self.testDiagnosticsMode ==
             LFHostTestDiagnosticsModeFailureSessionCreate ||
         self.testDiagnosticsMode ==
             LFHostTestDiagnosticsModeSaveFailureRecord;
#else
  return YES;
#endif
}

- (void)lf_resetFailureWitness {
  @synchronized(self) {
    _failureEventRing = [NSMutableArray array];
    _failureEventSequence = 0U;
    _failureRecordedEventTypes = nil;
  }
}

- (void)lf_appendFailureEventType:(NSString *)type {
  if (type.length == 0U) {
    return;
  }
  uint64_t stamp = lf_nes_replay_monotonic_nanoseconds();
  if (stamp == 0U) {
    stamp = 1U;
  }
  @synchronized(self) {
    if (_failureEventRing == nil) {
      _failureEventRing = [NSMutableArray array];
    }
    if (_failureEventRing.count >= 32U) {
      [_failureEventRing removeObjectAtIndex:0];
    }
    [_failureEventRing addObject:@{
      @"event_seq" : @(++_failureEventSequence),
      @"event_type" : [type copy],
      @"monotonic_ns" : @(stamp),
    }];
  }
}

- (void)lf_installFailureWitnessForSession:(LFHostSession *)session {
  if (session == nil || ![self lf_isFailureDiagnosticsMode]) {
    return;
  }
  __weak LFHostApplicationDelegate *weakSelf = self;
  LFHostAppDiagnosticsObserver witness = ^(
      LFHostSessionEvent event, LFHostFrame *frame, NSData *audioSamples,
      NSUInteger capacity, uint32_t inputButtons) {
    (void)frame;
    (void)audioSamples;
    (void)capacity;
    (void)inputButtons;
    NSString *name = nil;
    switch (event) {
      case LFHostSessionEventInstanceCreated:
        name = @"instance-created";
        break;
      case LFHostSessionEventLoadStarted:
        name = @"load-started";
        break;
      case LFHostSessionEventLoadFinished:
        name = @"load-finished";
        break;
      case LFHostSessionEventLoadAccepted:
        name = @"load-accepted";
        break;
      case LFHostSessionEventContentReleased:
        name = @"content-released";
        break;
      default:
        break;
    }
    if (name != nil) {
      [weakSelf lf_appendFailureEventType:name];
    }
  };
  [session setDiagnosticsObserver:witness];
}

- (void)lf_clearFailureWitnessObserver {
  LFHostSession *session = nil;
  BOOL captureActive = NO;
  @synchronized(self) {
    session = _session;
    captureActive = _diagnosticsActive;
  }
  if (session != nil && !captureActive) {
    [session setDiagnosticsObserver:nil];
  }
}

- (void)recordOpenFailure:(NSError *)error {
  @synchronized(self) {
    _lastOpenFailureBundleURL = nil;
  }
  NSString *stage = LFHostFailureStageForOpenError(error);
  if (stage.length == 0U) {
    /* D-08: playback failures (Advance/Scheduler), PlaybackStopped, invalid
       requests, and unknown codes never produce a session-independent record. */
    [self lf_resetFailureWitness];
    [self lf_clearFailureWitnessObserver];
    return;
  }
  [self lf_appendFailureEventType:@"open-failed"];
  LFHostSession *session = _session;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDiagnosticsRootPath.length == 0U) {
    /* Unrelated native journeys must never write into the user's Application
       Support tree; only an explicit test root records. */
    [self lf_resetFailureWitness];
    [self lf_clearFailureWitnessObserver];
    return;
  }
#endif
  NSArray<NSDictionary<NSString *, id> *> *events = nil;
  NSArray<NSString *> *eventTypes = nil;
  @synchronized(self) {
    events = [_failureEventRing copy];
    NSMutableArray<NSString *> *types =
        [NSMutableArray arrayWithCapacity:events.count];
    for (NSDictionary *event in events) {
      [types addObject:event[@"event_type"]];
    }
    eventTypes = types;
  }
  NSError *rootError = nil;
  NSURL *rootURL = [self diagnosticsRootURLCreatingIfNeeded:&rootError];
  NSString *appVersion =
      NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"];
  if (appVersion.length == 0U) {
    appVersion = @"0.1";
  }
  NSString *attemptedProfile = session.attemptedProfileIdentity;
  if (attemptedProfile.length == 0U) {
    attemptedProfile = @"auto";
  }
  NSString *digest = session.contentDigest;
  const NSUInteger byteLength = session.contentByteLength;
  const BOOL hasContent = digest.length == 64U && byteLength > 0U;
  NSNumber *coreStatusNumber = error.userInfo[LFHostSessionCoreStatusKey];
  const NSInteger coreStatus =
      [coreStatusNumber isKindOfClass:NSNumber.class]
          ? coreStatusNumber.integerValue
          : 0;
  NSError *underlying = error.userInfo[NSUnderlyingErrorKey];
  const NSInteger underlyingCode =
      [underlying isKindOfClass:NSError.class] ? underlying.code : 0;
  NSString *stageDescription = nil;
  if ([stage isEqualToString:LFHostDiagnosticsFailureStageContentRead]) {
    stageDescription = @"The player could not read the selected content.";
  } else if ([stage isEqualToString:
                           LFHostDiagnosticsFailureStageProfileRejection]) {
    stageDescription =
        @"The selected content did not match an installed profile.";
  } else {
    stageDescription =
        @"The player could not create a session for the selected content.";
  }
  if (rootURL != nil) {
    NSError *initError = nil;
    LFHostDiagnostics *writer = [[LFHostDiagnostics alloc]
        initWithFailureRootURL:rootURL
                    appVersion:appVersion
                      buildRev:@LF_HOST_BUILD_REVISION
             attemptedProfile:attemptedProfile
                         stage:stage
              sessionErrorCode:error.code
          underlyingErrorCode:underlyingCode
                     coreStatus:coreStatus
                   contentKind:@"user-selected"
                 contentDigest:hasContent ? digest : nil
            contentByteLength:hasContent ? byteLength : 0U
              stageDescription:stageDescription
                    coreMessage:error.localizedDescription
                         error:&initError];
    if (writer != nil) {
      NSError *finalizeError = nil;
      if ([writer finalizeFailureWithEvents:events error:&finalizeError]) {
        @synchronized(self) {
          _lastOpenFailureBundleURL = writer.bundleURL;
          _lastSupportReportBundleURL = writer.bundleURL;
        }
        /* Prune only after the replacement failure bundle is finalized and
           enumerable, so a failed init or finalize never deletes older
           evidence without a replacement. The new and inspected bundles are
           protected, and the cap includes the new bundle. */
        NSMutableArray<NSURL *> *protecting = [NSMutableArray array];
        if (_inspectedDiagnosticsBundleURL != nil) {
          [protecting addObject:_inspectedDiagnosticsBundleURL];
        }
        [protecting addObject:writer.bundleURL];
#if defined(LF_MACOS_HOST_TESTING)
        const NSUInteger pruneAnnouncementsBefore =
            [self accessibilityAnnouncementCountForTest];
        NSString *pruneFooterBefore =
            [self diagnosticsFooterAccessibilityLabelForTest];
#endif
        (void)[LFHostDiagnosticsStore pruneRootURL:rootURL
                                      leavingAtMost:10U
                                        protecting:protecting];
#if defined(LF_MACOS_HOST_TESTING)
        _testPruneAnnouncementDelta =
            [self accessibilityAnnouncementCountForTest] -
            pruneAnnouncementsBefore;
        NSString *pruneFooterAfter =
            [self diagnosticsFooterAccessibilityLabelForTest];
        _testPruneFooterChanged = !(pruneFooterBefore == pruneFooterAfter ||
                                    [pruneFooterBefore
                                        isEqualToString:pruneFooterAfter]);
        _testPruneRecorded = YES;
#endif
      }
    }
  }
  [self lf_resetFailureWitness];
  @synchronized(self) {
    _failureRecordedEventTypes = eventTypes;
  }
  [self lf_clearFailureWitnessObserver];
}

- (NSURL *)supportReportTextURL {
  NSURL *bundleURL = nil;
  @synchronized(self) {
    bundleURL = _lastSupportReportBundleURL;
  }
  if (bundleURL == nil) {
    return nil;
  }
  NSURL *reportURL = [bundleURL URLByAppendingPathComponent:@"report.txt"];
  struct stat info = {0};
  const int descriptor = lf_support_report_open_private(
      reportURL.path.fileSystemRepresentation, &info);
  if (descriptor < 0) {
    return nil;
  }
  (void)close(descriptor);
  return reportURL;
}

- (BOOL)performSupportReportCopy {
  NSURL *reportURL = [self supportReportTextURL];
  if (reportURL == nil) {
    return NO;
  }
  struct stat info = {0};
  const int descriptor = lf_support_report_open_private(
      reportURL.path.fileSystemRepresentation, &info);
  if (descriptor < 0) {
    return NO;
  }
  NSMutableData *bytes =
      [NSMutableData dataWithLength:(NSUInteger)info.st_size];
  NSUInteger offset = 0U;
  BOOL readSucceeded = YES;
  while (offset < bytes.length) {
    const ssize_t count =
        read(descriptor, (uint8_t *)bytes.mutableBytes + offset,
             bytes.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      readSucceeded = NO;
      break;
    }
    offset += (NSUInteger)count;
  }
  (void)close(descriptor);
  if (!readSucceeded) {
    return NO;
  }
  NSString *text = [[NSString alloc] initWithData:bytes
                                         encoding:NSUTF8StringEncoding];
  if (text == nil) {
    return NO;
  }
  NSPasteboard *pasteboard = nil;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPasteboardName.length > 0U) {
    pasteboard = [NSPasteboard pasteboardWithName:self.testPasteboardName];
  }
#endif
  if (pasteboard == nil) {
    pasteboard = [NSPasteboard generalPasteboard];
  }
  [pasteboard clearContents];
  if (![pasteboard setString:text forType:NSPasteboardTypeString]) {
#if defined(LF_MACOS_HOST_TESTING)
    lf_append_test_progress(@"support-copy: failed step=pasteboard-set\n");
#endif
    return NO;
  }
  NSString *readBack = [pasteboard stringForType:NSPasteboardTypeString];
  if (![readBack isEqualToString:text]) {
#if defined(LF_MACOS_HOST_TESTING)
    lf_append_test_progress([NSString
        stringWithFormat:@"support-copy: failed step=pasteboard-read-back "
                          "read-back-nil=%d\n",
                         readBack == nil]);
#endif
    return NO;
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testCopyOutputPath.length > 0U) {
    NSData *outputBytes = [readBack dataUsingEncoding:NSUTF8StringEncoding];
    if (outputBytes == nil) {
      return NO;
    }
    const int outputDescriptor =
        open(self.testCopyOutputPath.fileSystemRepresentation,
             O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, S_IRUSR | S_IWUSR);
    if (outputDescriptor < 0) {
      lf_append_test_progress([NSString
          stringWithFormat:@"support-copy: failed step=output-open errno=%d\n",
                           errno]);
      return NO;
    }
    BOOL wrote = YES;
    size_t written = 0U;
    while (written < outputBytes.length) {
      const ssize_t count =
          write(outputDescriptor,
                (const uint8_t *)outputBytes.bytes + written,
                outputBytes.length - written);
      if (count < 0 && errno == EINTR) {
        continue;
      }
      if (count <= 0) {
        wrote = NO;
        break;
      }
      written += (size_t)count;
    }
    if (close(outputDescriptor) != 0) {
      wrote = NO;
    }
    if (!wrote) {
      return NO;
    }
  }
  /* Prove the copy did not mutate the evidence: re-read the report file after
     the pasteboard round-trip and compare its SHA-256 to the bytes copied. */
  struct stat afterInfo = {0};
  const int afterDescriptor = lf_support_report_open_private(
      reportURL.path.fileSystemRepresentation, &afterInfo);
  if (afterDescriptor < 0) {
    lf_append_test_progress([NSString
        stringWithFormat:@"support-copy: failed step=re-open errno=%d\n", errno]);
    return NO;
  }
  NSMutableData *afterBytes =
      [NSMutableData dataWithLength:(NSUInteger)afterInfo.st_size];
  NSUInteger afterOffset = 0U;
  BOOL afterReadSucceeded = YES;
  while (afterOffset < afterBytes.length) {
    const ssize_t count =
        read(afterDescriptor, (uint8_t *)afterBytes.mutableBytes + afterOffset,
             afterBytes.length - afterOffset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      afterReadSucceeded = NO;
      break;
    }
    afterOffset += (NSUInteger)count;
  }
  (void)close(afterDescriptor);
  if (!afterReadSucceeded) {
    lf_append_test_progress(@"support-copy: failed step=re-read\n");
    return NO;
  }
  if (![lf_support_report_sha256(bytes)
          isEqualToString:lf_support_report_sha256(afterBytes)]) {
    lf_append_test_progress(@"support-copy: failed step=digest-changed\n");
    return NO;
  }
#endif
  return YES;
}

- (void)copySupportReport:(id)sender {
  (void)sender;
  [self disarmDeleteAll];
  if ([self supportReportTextURL] == nil) {
    /* The disabled state is explicit and non-modal: say so, and never touch
       the pasteboard when there is nothing to copy. */
    [self postAccessibilityAnnouncement:
              @"No support report is available to copy."
                             priority:NSAccessibilityPriorityMedium];
    return;
  }
  if (![self performSupportReportCopy]) {
    [self postAccessibilityAnnouncement:
              @"The support report could not be copied."
                             priority:NSAccessibilityPriorityMedium];
    return;
  }
  [self postAccessibilityAnnouncement:
            @"Support report copied to the clipboard."
                             priority:NSAccessibilityPriorityMedium];
}

- (BOOL)supportReportPairIsReadable {
  NSURL *bundleURL = nil;
  @synchronized(self) {
    bundleURL = _lastSupportReportBundleURL;
  }
  return [LFSupportReportExport reportPairIsReadableInBundleURL:bundleURL];
}

- (void)saveSupportReport:(id)sender {
  (void)sender;
  [self disarmDeleteAll];
  NSURL *bundleURL = nil;
  @synchronized(self) {
    bundleURL = _lastSupportReportBundleURL;
  }
  if (bundleURL == nil ||
      ![LFSupportReportExport reportPairIsReadableInBundleURL:bundleURL]) {
    [self postAccessibilityAnnouncement:
              @"No support report is available to save."
                             priority:NSAccessibilityPriorityMedium];
    return;
  }
  /* The standard save panel is the only in-flight state: a second invocation
     while one is already open is ignored. */
  if (_savePanel != nil) {
    return;
  }
  _saveSourceBundleURL = bundleURL;
  [self presentSavePanel];
}

- (NSString *)defaultSaveFolderName {
  NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
  formatter.locale =
      [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
  formatter.timeZone = [NSTimeZone localTimeZone];
  formatter.dateFormat = @"yyyyMMdd-HHmmss";
  return [@"support-report-"
      stringByAppendingString:[formatter stringFromDate:[NSDate date]]];
}

- (NSURL *)defaultSaveParentDirectory {
  NSString *lastDirectory = [[self diagnosticsOfferDefaults]
      stringForKey:@"libfuturo.diagnostics.last-save-directory"];
  if (lastDirectory.length > 0U) {
    return [NSURL fileURLWithPath:lastDirectory isDirectory:YES];
  }
  NSURL *rootURL = [self diagnosticsRootURLForScanning];
  if (rootURL != nil) {
    return [rootURL URLByDeletingLastPathComponent];
  }
  return [NSURL fileURLWithPath:NSHomeDirectory() isDirectory:YES];
}

- (NSString *)saveFolderDisplayName:(NSURL *)folderURL {
  NSString *name = folderURL.lastPathComponent;
  if (name.length == 0U) {
    name = [[NSFileManager defaultManager] displayNameAtPath:folderURL.path];
  }
  if (name == nil) {
    return @"";
  }
  NSMutableString *clean = [NSMutableString stringWithCapacity:name.length];
  for (NSUInteger index = 0U; index < name.length; ++index) {
    const unichar character = [name characterAtIndex:index];
    if (character >= 32 && character != 127) {
      [clean appendFormat:@"%C", character];
    }
  }
  return clean;
}

- (void)presentSavePanel {
  if (_window == nil) {
    return;
  }
  NSSavePanel *panel = [NSSavePanel savePanel];
  panel.title = @"Save Support Report";
  panel.message =
      @"The report is saved as report.txt and report.json in the folder you "
      @"choose.";
  panel.prompt = @"Save";
  panel.canCreateDirectories = YES;
  panel.allowedContentTypes = @[];
  panel.allowsOtherFileTypes = YES;
  panel.directoryURL = [self defaultSaveParentDirectory];
  panel.nameFieldStringValue = [self defaultSaveFolderName];
  _savePanel = panel;
#if defined(LF_MACOS_HOST_TESTING)
  ++_testSavePanelPresentations;
#endif
  __weak LFHostApplicationDelegate *weakSelf = self;
  [panel beginSheetModalForWindow:_window
                completionHandler:^(NSModalResponse response) {
                  LFHostApplicationDelegate *strongSelf = weakSelf;
                  if (strongSelf == nil) {
                    return;
                  }
                  NSURL *selectedURL =
                      response == NSModalResponseOK ? panel.URL : nil;
#if defined(LF_MACOS_HOST_TESTING)
                  if (strongSelf->_testSaveURLForPanelCompletion != nil) {
                    selectedURL =
                        strongSelf->_testSaveURLForPanelCompletion;
                    strongSelf->_testSaveURLForPanelCompletion = nil;
                  }
#endif
                  [strongSelf completeSavePanel:panel
                                       response:response
                                      folderURL:selectedURL];
                }];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDiagnosticsMode != LFHostTestDiagnosticsModeNone) {
    [self provideTestSavePanelResponseForPanel:panel];
    return;
  }
#endif
}

- (void)completeSavePanel:(NSSavePanel *)panel
                 response:(NSModalResponse)response
                folderURL:(NSURL *)folderURL {
  if (_savePanel != panel) {
    return;
  }
  _savePanel = nil;
  NSURL *sourceBundleURL = _saveSourceBundleURL;
  _saveSourceBundleURL = nil;
  if (response != NSModalResponseOK || folderURL == nil) {
    /* Cancelling writes nothing, creates no destination, and posts no
       announcement. */
    return;
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDiagnosticsMode == LFHostTestDiagnosticsModeSaveReportNew ||
      self.testDiagnosticsMode ==
          LFHostTestDiagnosticsModeSaveReportExisting ||
      self.testDiagnosticsMode == LFHostTestDiagnosticsModeSaveFailure) {
    lf_append_test_progress([NSString
        stringWithFormat:@"save-source: path=%@\n", sourceBundleURL.path]);
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if (_testSaveFailure) {
    _testSaveFailure = NO;
    [LFSupportReportExport
        setPublishFailureStageForTesting:
            LFSupportReportExportFailureStageAfterFirstStagedFile];
  }
#endif
  NSError *error = nil;
  const BOOL published = sourceBundleURL != nil &&
      [LFSupportReportExport publishReportPairFromBundleURL:sourceBundleURL
                                                toFolderURL:folderURL
                                                      error:&error];
  if (!published) {
    [self postAccessibilityAnnouncement:
              @"The support report could not be saved. Choose another folder "
              @"and try again."
                             priority:NSAccessibilityPriorityMedium];
    return;
  }
  NSString *parentDirectory = [folderURL.path stringByDeletingLastPathComponent];
  if (parentDirectory.length > 0U) {
    [[self diagnosticsOfferDefaults]
        setObject:parentDirectory
           forKey:@"libfuturo.diagnostics.last-save-directory"];
  }
  [self postAccessibilityAnnouncement:
            [NSString stringWithFormat:
                          @"Saved report.txt and report.json in %@.",
                          [self saveFolderDisplayName:folderURL]]
                             priority:NSAccessibilityPriorityMedium];
}

- (BOOL)hasAnyDiagnosticsBundle {
  NSURL *rootURL = [self diagnosticsRootURLForScanning];
  if (rootURL == nil) {
    return NO;
  }
  return [LFHostDiagnosticsStore hasDeletableDiagnosticsUnderRootURL:rootURL];
}

- (void)disarmDeleteAll {
  _deleteAllArmed = NO;
  if (_deleteAllMenuItem != nil) {
    _deleteAllMenuItem.title = @"Delete All Local Diagnostics…";
    _deleteAllMenuItem.accessibilityLabel = @"Delete All Local Diagnostics";
  }
}

- (NSString *)deleteResultAnnouncementForResult:
    (NSDictionary<NSString *, id> *)result {
  const NSUInteger removed = [result[@"removed"] unsignedIntegerValue];
  const NSUInteger failed = [result[@"failed"] unsignedIntegerValue];
  const NSUInteger incompleteRemoved =
      [result[@"incomplete_removed"] unsignedIntegerValue];
  const unsigned long long bytes =
      [result[@"bytes"] unsignedLongLongValue];
  if (removed == 0U && failed > 0U) {
    /* An all-failed delete must not claim "Deleted 0 diagnostics bundles":
       that reads as a successful no-op. Lead with the failure and the retry. */
    NSString *failedNoun = failed == 1U ? @"bundle" : @"bundles";
    return [NSString
        stringWithFormat:@"No diagnostics bundles could be deleted. %lu %@ "
                         @"could not be deleted; choose Delete All Local "
                         @"Diagnostics again to retry.",
                         (unsigned long)failed, failedNoun];
  }
  NSString *bundleNoun = removed == 1U ? @"bundle" : @"bundles";
  NSMutableString *text = [NSMutableString
      stringWithFormat:@"Deleted %lu diagnostics %@ (%llu bytes)",
                       (unsigned long)removed, bundleNoun, bytes];
  if (removed > 0U && incompleteRemoved > 0U) {
    [text appendFormat:@", including %lu incomplete",
                      (unsigned long)incompleteRemoved];
  }
  [text appendString:@"."];
  if (failed > 0U) {
    NSString *failedNoun = failed == 1U ? @"bundle" : @"bundles";
    [text appendFormat:@" %lu %@ could not be deleted; choose Delete All "
                      @"Local Diagnostics again to retry.",
                      (unsigned long)failed, failedNoun];
  }
  return text;
}

- (void)deleteAllLocalDiagnostics:(id)sender {
  (void)sender;
  if (_diagnosticsActive) {
    [self postAccessibilityAnnouncement:
              @"Stop diagnostics before deleting local diagnostics."
                             priority:NSAccessibilityPriorityMedium];
    return;
  }
  NSURL *rootURL = [self diagnosticsRootURLForScanning];
  /* A retry must be able to reach the store when only a partial delete's hidden
     quarantine remnant remains, so gate on deletable entries, not just bundles. */
  const BOOL hasDeletableEntries =
      rootURL != nil &&
      [LFHostDiagnosticsStore hasDeletableDiagnosticsUnderRootURL:rootURL];
  if (!_deleteAllArmed) {
    if (!hasDeletableEntries) {
      [self postAccessibilityAnnouncement:
                @"No local diagnostics are available to delete."
                             priority:NSAccessibilityPriorityMedium];
      return;
    }
    /* First invocation only arms; it never touches the filesystem. */
    _deleteAllArmed = YES;
    if (_deleteAllMenuItem != nil) {
      _deleteAllMenuItem.title = @"Delete All Local Diagnostics (Confirm)";
      _deleteAllMenuItem.accessibilityLabel =
          @"Delete All Local Diagnostics (Confirm)";
    }
    [self postAccessibilityAnnouncement:
              @"Delete All Local Diagnostics: choose it again to confirm."
                             priority:NSAccessibilityPriorityMedium];
    return;
  }
  if (!hasDeletableEntries) {
    /* The root was emptied between the arm step and this confirmation. */
    _deleteAllArmed = NO;
    if (_deleteAllMenuItem != nil) {
      _deleteAllMenuItem.title = @"Delete All Local Diagnostics…";
      _deleteAllMenuItem.accessibilityLabel = @"Delete All Local Diagnostics";
    }
    [self postAccessibilityAnnouncement:
              @"No local diagnostics were found to delete."
                             priority:NSAccessibilityPriorityMedium];
    return;
  }
  NSDictionary<NSString *, id> *result =
      [LFHostDiagnosticsStore deleteAllBundlesUnderRootURL:rootURL];
  [self disarmDeleteAll];
  /* A partial or all-failed delete leaves bundles behind. Refresh the cached
     sources from the surviving state instead of clearing them, so Copy, Save,
     and Inspect remain usable while evidence remains and the inspected bundle
     keeps its prune protection. */
  NSArray<NSURL *> *remainingIncomplete =
      rootURL != nil ? [self incompleteDiagnosticsBundlesAtRoot:rootURL] : @[];
  _incompleteDiagnosticsBundleURLs = remainingIncomplete;
  NSMutableArray<NSURL *> *remainingOffers = [NSMutableArray array];
  for (NSURL *queuedURL in _incompleteDiagnosticsOfferQueue) {
    NSString *queuedPath = [queuedURL.path stringByStandardizingPath];
    for (NSURL *survivingURL in remainingIncomplete) {
      if ([queuedPath
              isEqualToString:[survivingURL.path stringByStandardizingPath]]) {
        [remainingOffers addObject:queuedURL];
        break;
      }
    }
  }
  _incompleteDiagnosticsOfferQueue = remainingOffers;
  NSFileManager *fileManager = NSFileManager.defaultManager;
  @synchronized(self) {
    if (_lastSupportReportBundleURL != nil &&
        ![fileManager fileExistsAtPath:_lastSupportReportBundleURL.path]) {
      _lastSupportReportBundleURL = nil;
    }
    if (_lastOpenFailureBundleURL != nil &&
        ![fileManager fileExistsAtPath:_lastOpenFailureBundleURL.path]) {
      _lastOpenFailureBundleURL = nil;
    }
    if (_diagnosticsLastBundleURL != nil &&
        ![fileManager fileExistsAtPath:_diagnosticsLastBundleURL.path]) {
      _diagnosticsLastBundleURL = nil;
    }
    if (_inspectedDiagnosticsBundleURL != nil &&
        ![fileManager fileExistsAtPath:_inspectedDiagnosticsBundleURL.path]) {
      _inspectedDiagnosticsBundleURL = nil;
    }
  }
  [self refreshIncompleteDiagnosticsMenu];
  [self postAccessibilityAnnouncement:
            [self deleteResultAnnouncementForResult:result]
                             priority:NSAccessibilityPriorityMedium];
}

#if defined(LF_MACOS_HOST_TESTING)
- (void)provideTestSavePanelResponseForPanel:(NSSavePanel *)panel {
  NSAssert([NSThread isMainThread], @"test save responses run on AppKit");
  __weak LFHostApplicationDelegate *weakSelf = self;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                               (int64_t)(250U * NSEC_PER_MSEC)),
                 dispatch_get_main_queue(), ^{
                   LFHostApplicationDelegate *strongSelf = weakSelf;
                   if (strongSelf == nil || strongSelf->_savePanel != panel) {
                     return;
                   }
                   if ([strongSelf->_testSaveResponse
                           isEqualToString:@"cancel"]) {
                     [panel cancel:nil];
                     return;
                   }
                   if (strongSelf.testSavePath.length == 0U) {
                     [panel cancel:nil];
                     return;
                   }
                   strongSelf->_testSaveURLForPanelCompletion =
                       [NSURL fileURLWithPath:strongSelf.testSavePath
                                  isDirectory:YES];
                   [strongSelf->_window endSheet:panel
                                      returnCode:NSModalResponseOK];
                 });
}

- (NSUInteger)savePanelPresentationCountForTest {
  return _testSavePanelPresentations;
}
#endif
#endif
#if defined(LF_MACOS_HOST_TESTING)
#if defined(LF_HOST_DIAGNOSTICS)
- (NSString *)diagnosticsMenuTitleForTest {
  return _diagnosticsMenuItem != nil ? _diagnosticsMenuItem.title : nil;
}

- (BOOL)diagnosticsMenuValidatedForTest {
  return _diagnosticsMenuItem != nil && [self validateMenuItem:_diagnosticsMenuItem];
}

- (NSString *)incompleteDiagnosticsMenuTitleForTest {
  return _incompleteDiagnosticsMenuItem != nil
             ? _incompleteDiagnosticsMenuItem.title
             : nil;
}

- (BOOL)incompleteDiagnosticsMenuValidatedForTest {
  return _incompleteDiagnosticsMenuItem != nil &&
         [self validateMenuItem:_incompleteDiagnosticsMenuItem];
}

- (NSString *)diagnosticsFooterAccessibilityLabelForTest {
  return _statusLabel.accessibilityLabel;
}

/* Geometry-level no-clip assertion: the footer's rendered content must fit the
   label frame without wrapping or truncation. Pixel rendering is intentionally
   not sampled here; the frame width is derived from maximumAudioFooterWidth so
   the geometry assertion covers the minimum-window-width case. */
- (BOOL)diagnosticsFooterLabelFitsForTest {
  if (_statusLabel == nil || _statusLabel.frame.size.width <= 0.0) {
    return NO;
  }
  const CGFloat frameWidth = _statusLabel.frame.size.width;
  const CGFloat frameHeight = _statusLabel.frame.size.height;
  const CGSize fitting = _statusLabel.fittingSize;
  const NSAttributedString *attributed = _statusLabel.attributedStringValue;
  NSRect attributedBounds = NSZeroRect;
  if (attributed.length > 0U) {
    attributedBounds = [attributed
        boundingRectWithSize:NSMakeSize(1.0e7, 1.0e7)
                     options:(NSStringDrawingUsesLineFragmentOrigin |
                              NSStringDrawingUsesFontLeading)];
  }
  const CGFloat attributedWidth =
      attributed.length > 0U ? NSWidth(attributedBounds) : fitting.width;
  const CGFloat attributedHeight =
      attributed.length > 0U ? NSHeight(attributedBounds) : fitting.height;
  const CGFloat epsilon = 1.0;
  return fitting.width <= frameWidth + epsilon &&
         attributedWidth <= frameWidth + epsilon &&
         fitting.height <= frameHeight + epsilon &&
         attributedHeight <= frameHeight + epsilon;
}

- (void)setDiagnosticsRevealRecorderForTesting:
    (void (^)(NSString *))recorder {
  _diagnosticsRevealRecorder = [recorder copy];
}

- (void)setDiagnosticsRevealFailureForTesting:(BOOL)fail {
  _diagnosticsRevealFailureForTesting = fail;
}

- (BOOL)diagnosticsErrorAlertIsPresentedForTest {
  return _errorAlert != nil;
}

- (NSString *)diagnosticsErrorAlertTitleForTest {
  return _errorAlert.messageText;
}

- (NSUInteger)diagnosticsErrorAlertButtonCountForTest {
  return _errorAlert.buttons.count;
}

- (NSString *)diagnosticsErrorAlertButtonTitleForTest {
  return _errorAlert.buttons.count > 0U
             ? _errorAlert.buttons.firstObject.title
             : nil;
}

- (BOOL)hasPendingDiagnosticsAlertForTest {
  return _hasPendingDiagnosticsAlert;
}

/* Mirror the Dismiss Error button so a journey can drive the queued-alert
   presentation order without synthesizing a click event. */
- (void)dismissDiagnosticsErrorAlertForTesting {
  if (_errorAlert != nil && _errorAlert.buttons.count > 0U) {
    [_errorAlert.buttons.firstObject performClick:nil];
  }
}

- (NSString *)lastAccessibilityAnnouncementForTest {
  return _testLastAccessibilityAnnouncement;
}

- (NSUInteger)accessibilityAnnouncementCountForTest {
  return _testAccessibilityAnnouncements;
}

- (NSAccessibilityPriorityLevel)lastAccessibilityAnnouncementPriorityForTest {
  return _testLastAccessibilityAnnouncementPriority;
}

- (NSDictionary *)diagnosticsManifestAtURL:(NSURL *)url {
  if (url == nil) {
    return nil;
  }
  NSData *data = [NSData
      dataWithContentsOfFile:[url.path stringByAppendingPathComponent:@"manifest.json"]];
  if (data == nil) {
    return nil;
  }
  id object = [NSJSONSerialization JSONObjectWithData:data
                                              options:0
                                                error:nil];
  return [object isKindOfClass:[NSDictionary class]] ? object : nil;
}

/* Native assertion that the Phase 14 render identity survived into the
   diagnostics bundle: every render event carries a positive host callback id,
   and every app frame matches a render-completed event by
   (guest_advance_id, guest_frame_sequence, host_callback_id, monotonic_ns). */
- (BOOL)diagnosticsRenderEvidenceIsValidAtURL:(NSURL *)url {
  if (url == nil) {
    return NO;
  }
  NSData *data = [NSData
      dataWithContentsOfFile:
          [url.path stringByAppendingPathComponent:@"events.json"]];
  if (data == nil) {
    return NO;
  }
  id object = [NSJSONSerialization JSONObjectWithData:data
                                              options:0
                                                error:nil];
  if (![object isKindOfClass:[NSDictionary class]]) {
    return NO;
  }
  NSArray *events = object[@"events"];
  NSArray *frames = object[@"frames"];
  if (![events isKindOfClass:[NSArray class]] ||
      ![frames isKindOfClass:[NSArray class]]) {
    return NO;
  }
  NSMutableSet<NSString *> *renderCompleted = [NSMutableSet set];
  BOOL sawRenderStarted = NO;
  for (id item in events) {
    if (![item isKindOfClass:[NSDictionary class]]) {
      return NO;
    }
    NSString *type = item[@"event_type"];
    if (![type isEqualToString:@"render-started"] &&
        ![type isEqualToString:@"render-completed"]) {
      continue;
    }
    NSNumber *callback = item[@"host_callback_id"];
    if (![callback isKindOfClass:[NSNumber class]] ||
        callback.integerValue <= 0) {
      return NO;
    }
    if ([type isEqualToString:@"render-started"]) {
      sawRenderStarted = YES;
    } else {
      [renderCompleted addObject:[NSString stringWithFormat:@"%@|%@|%@|%@",
          item[@"guest_advance_id"], item[@"guest_frame_sequence"],
          item[@"host_callback_id"], item[@"monotonic_ns"]]];
    }
  }
  if (!sawRenderStarted || renderCompleted.count == 0U) {
    return NO;
  }
  NSUInteger appFrames = 0U;
  for (id item in frames) {
    if (![item isKindOfClass:[NSDictionary class]]) {
      return NO;
    }
    if (![item[@"boundary"] isEqualToString:@"app"]) {
      continue;
    }
    ++appFrames;
    NSNumber *callback = item[@"host_callback_id"];
    if (![callback isKindOfClass:[NSNumber class]] ||
        callback.integerValue <= 0) {
      return NO;
    }
    NSString *key = [NSString stringWithFormat:@"%@|%@|%@|%@",
        item[@"guest_advance_id"], item[@"guest_frame_sequence"],
        item[@"host_callback_id"], item[@"monotonic_ns"]];
    if (![renderCompleted containsObject:key]) {
      return NO;
    }
  }
  return appFrames > 0U;
}

- (BOOL)diagnosticsBundleIsCompleteAtURL:(NSURL *)url
                          expectedStatus:(NSString *)status {
  if (url == nil || status.length == 0U) {
    return NO;
  }
  NSFileManager *manager = [NSFileManager defaultManager];
  NSString *path = url.path;
  if ([manager fileExistsAtPath:
                   [path stringByAppendingPathComponent:@"INCOMPLETE"]] ||
      ![manager fileExistsAtPath:
                      [path stringByAppendingPathComponent:@"summary.txt"]] ||
      ![manager fileExistsAtPath:
                      [path stringByAppendingPathComponent:@"events.json"]]) {
    return NO;
  }
  NSDictionary *manifest = [self diagnosticsManifestAtURL:url];
  return [manifest[@"status"] isEqualToString:status];
}

- (BOOL)diagnosticsBundleIsInterruptedAtURL:(NSURL *)url {
  if (url == nil) {
    return NO;
  }
  NSFileManager *manager = [NSFileManager defaultManager];
  NSString *path = url.path;
  if (![manager fileExistsAtPath:
                     [path stringByAppendingPathComponent:@"INCOMPLETE"]] ||
      ![manager fileExistsAtPath:
                      [path stringByAppendingPathComponent:@"events.jsonl"]] ||
      [manager fileExistsAtPath:
                   [path stringByAppendingPathComponent:@"summary.txt"]] ||
      [manager fileExistsAtPath:
                   [path stringByAppendingPathComponent:@"events.json"]]) {
    return NO;
  }
  NSDictionary *manifest = [self diagnosticsManifestAtURL:url];
  return [manifest[@"status"] isEqualToString:@"recording"];
}

- (void)startDiagnosticsTestDriver {
  if (_diagnosticsTestTimer != nil) {
    return;
  }
  _diagnosticsTestModeName =
      lf_diagnostics_test_mode_name(self.testDiagnosticsMode);
  _diagnosticsTestPhase = 0U;
  _diagnosticsTestPhaseStartNS = lf_nes_replay_monotonic_nanoseconds();
  __weak LFHostApplicationDelegate *weakSelf = self;
  [self setDiagnosticsRevealRecorderForTesting:^(NSString *path) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    strongSelf->_diagnosticsTestRevealRecorded = YES;
    strongSelf->_diagnosticsTestRevealedPath = [path copy];
    ++strongSelf->_testRevealRecorderCount;
  }];
  NSTimer *timer = [NSTimer timerWithTimeInterval:0.1
                                           target:self
                                         selector:@selector(diagnosticsTestTick:)
                                         userInfo:nil
                                          repeats:YES];
  [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
  _diagnosticsTestTimer = timer;
  lf_append_test_progress([NSString
      stringWithFormat:@"diagnostics-test: mode=%@ phase=start\n",
                       _diagnosticsTestModeName]);
}

- (void)finishDiagnosticsTestWithSuccess:(BOOL)success {
  if (_diagnosticsTestFinished) {
    return;
  }
  _diagnosticsTestFinished = YES;
  [_diagnosticsTestTimer invalidate];
  _diagnosticsTestTimer = nil;
  if (success) {
    if (_errorAlert != nil && _errorAlert.buttons.count > 0U) {
      [_errorAlert.buttons.firstObject performClick:nil];
    }
    NSString *extraLine = nil;
#if defined(LF_MACOS_HOST_TESTING)
    if (self.testDiagnosticsMode == LFHostTestDiagnosticsModeDeleteAll) {
      extraLine = [NSString
          stringWithFormat:
              @"installed_macos_host: native-diagnostics mode=delete-all "
              @"reveal-delta=%lu\n",
              (unsigned long)_testDeleteRevealDelta];
    }
#endif
    (void)lf_write_diagnostics_test_result_extra(lf_test_result_path,
                                                 _diagnosticsTestModeName,
                                                 extraLine);
    lf_append_test_progress([NSString
        stringWithFormat:@"diagnostics-test: mode=%@ result=pass\n",
                         _diagnosticsTestModeName]);
  } else {
    lf_append_test_progress([NSString
        stringWithFormat:
            @"test-assertion-failed: diagnostics mode=%@ phase=%lu\n",
            _diagnosticsTestModeName,
            (unsigned long)_diagnosticsTestPhase]);
    self.exitCode = EXIT_FAILURE;
  }
  [self requestDrainWithCompletion:^{
    [self->_window performClose:nil];
  }];
}

/* --- Native screenshot journeys ----------------------------------------- */

- (NSMenuItem *)screenshotMenuItemForAction:(SEL)action {
  for (NSMenuItem *item in _gameMenu.itemArray) {
    if (item.action == action) {
      return item;
    }
  }
  return nil;
}

- (NSArray<NSString *> *)screenshotPNGNamesInRoot {
  NSURL *root = [self screenshotDestinationDirectoryURL];
  NSArray<NSString *> *entries = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root.path
                          error:nil];
  NSMutableArray<NSString *> *pngs = [NSMutableArray array];
  for (NSString *name in entries) {
    if ([name.pathExtension.lowercaseString isEqualToString:@"png"]) {
      [pngs addObject:name];
    }
  }
  [pngs sortUsingSelector:@selector(compare:)];
  return [pngs copy];
}

- (NSUInteger)screenshotRootEntryCount {
  NSURL *root = [self screenshotDestinationDirectoryURL];
  NSArray<NSString *> *entries = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root.path
                          error:nil];
  return entries.count;
}

- (void)setScreenshotRevealRecorderForTesting:
    (void (^)(NSString *))recorder {
  _screenshotRevealRecorder = [recorder copy];
}
- (void)setVideoRevealRecorderForTesting:(void (^)(NSString *))recorder {
  _videoRevealRecorder = [recorder copy];
}
- (NSArray<NSString *> *)videoMP4NamesInRoot {
  NSURL *root = [self videoDestinationDirectoryURL];
  NSArray<NSString *> *entries = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root.path
                          error:nil];
  NSMutableArray<NSString *> *names = [NSMutableArray array];
  for (NSString *name in entries) {
    if ([name hasSuffix:@".mp4"]) {
      [names addObject:name];
    }
  }
  return [names sortedArrayUsingSelector:@selector(compare:)];
}
- (BOOL)videoRootHasPartialFile {
  NSURL *root = [self videoDestinationDirectoryURL];
  NSArray<NSString *> *entries = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root.path
                          error:nil];
  for (NSString *name in entries) {
    if ([name hasSuffix:@".partial"]) {
      return YES;
    }
  }
  return NO;
}
- (void)failVideoTestAtPhase:(NSUInteger)phase detail:(NSString *)detail {
  lf_append_test_progress([NSString
      stringWithFormat:@"test-assertion-failed: video mode=%@ phase=%lu "
                       @"detail=%@\n",
                       _videoTestModeName, (unsigned long)phase, detail]);
  [self finishVideoTestWithSuccess:NO];
}
- (void)startVideoTestDriver {
  if (_videoTestTimer != nil || _videoTestFinished) {
    return;
  }
  _videoTestModeName = lf_video_test_mode_name(self.testVideoMode);
  _videoTestPhase = 0U;
  _videoTestPhaseStartNS = lf_nes_replay_monotonic_nanoseconds();
  _videoStatusClearDuration = 0.2;
  _screenshotStatusClearDuration = 0.2;
  __weak LFHostApplicationDelegate *weakSelf = self;
  [self setVideoRevealRecorderForTesting:^(NSString *path) {
    (void)path;
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    strongSelf->_videoTestRevealRecorded = YES;
    ++strongSelf->_videoTestRevealCount;
    lf_append_test_progress(
        [NSString stringWithFormat:@"video-test: reveal=recorded count=%lu\n",
                                   (unsigned long)strongSelf->_videoTestRevealCount]);
  }];
  NSTimer *timer = [NSTimer timerWithTimeInterval:0.1
                                           target:self
                                         selector:@selector(videoTestTick:)
                                         userInfo:nil
                                          repeats:YES];
  [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
  _videoTestTimer = timer;
  lf_append_test_progress([NSString
      stringWithFormat:@"video-test: mode=%@ phase=start\n", _videoTestModeName]);
}
- (void)finishVideoTestWithSuccess:(BOOL)success {
  if (_videoTestFinished) {
    return;
  }
  _videoTestFinished = YES;
  [_videoTestTimer invalidate];
  _videoTestTimer = nil;
  if (success) {
    (void)lf_write_video_test_result(lf_test_result_path, _videoTestModeName);
    lf_append_test_progress([NSString
        stringWithFormat:@"video-test: mode=%@ result=pass\n",
                         _videoTestModeName]);
  } else {
    self.exitCode = EXIT_FAILURE;
  }
  [_errorAlert.buttons.firstObject performClick:nil];
  [self requestDrainWithCompletion:^{
    [self->_window performClose:nil];
  }];
}
- (void)finishVideoQuitTest {
  if (_videoTestFinished) {
    return;
  }
  _videoTestFinished = YES;
  [_videoTestTimer invalidate];
  _videoTestTimer = nil;
  const BOOL quitStarting =
      self.testVideoMode == LFHostTestVideoModeQuitStarting;
  NSArray<NSString *> *names = [self videoMP4NamesInRoot];
  BOOL ok = !_videoRecordingActive && !_videoRecordingFinalizing &&
            ![self videoRootHasPartialFile];
  if (quitStarting) {
    ok = ok && names.count == 0U;
    lf_append_test_progress(
        @"video-test: quit-starting finalized files=0 partial=none\n");
  } else if (self.testVideoMode == LFHostTestVideoModeClose) {
    /* A window close is silent: nothing announced since the close request and
       no Reveal. Phase 2 is reached only after that request. */
    const BOOL silent =
        _testAccessibilityAnnouncements == _videoTestAnnouncementBaseline;
    const BOOL revealHidden = _screenshotRevealButton.hidden;
    ok = ok && _videoTestPhase == 2U && names.count == 1U && silent &&
         revealHidden;
    lf_append_test_progress([NSString
        stringWithFormat:@"video-test: close-finalized files=%lu "
                         @"announcement=%@ reveal=%@\n",
                         (unsigned long)names.count,
                         silent ? @"none" : @"posted",
                         revealHidden ? @"none" : @"shown"]);
  } else {
    ok = ok && names.count == 1U;
    lf_append_test_progress([NSString
        stringWithFormat:@"video-test: quit-finalized files=%lu "
                         @"announcement=none reveal=none\n",
                         (unsigned long)names.count]);
  }
  if (ok) {
    (void)lf_write_video_test_result(lf_test_result_path, _videoTestModeName);
  } else {
    self.exitCode = EXIT_FAILURE;
  }
}
- (BOOL)videoRecordingSnapshotAtLeastFrames:(uint64_t)frames
                                seconds:(uint64_t)seconds {
  LFHostVideoRecorderSnapshot *snapshot = [_videoRecorder snapshot];
  if (snapshot == nil || !snapshot.firstSampleAccepted) {
    return NO;
  }
  return snapshot.elapsedSeconds >= seconds &&
         snapshot.elapsedFrames >= frames;
}
/* Checks what assistive technology reads while a recording is live, and logs
   it. Only fixed labels and the media clock are written. */
- (BOOL)checkVideoTestLiveAccessibilityPaused:(BOOL)paused {
  NSString *expectedLabel =
      paused ? @"Video recording paused" : @"Video recording";
  NSString *expectedAnnouncement =
      paused ? @"Video recording paused." : @"Video recording started.";
  /* Read what production last published; refreshing the footer here would
     hide one that had stopped updating. */
  NSString *label = _statusLabel.accessibilityLabel;
  NSString *value = _statusLabel.accessibilityValue;
  NSString *menu = _videoMenuItem.accessibilityLabel;
  /* The value may trail the media clock by one second. Callers wait for two
     recorded seconds, so a value left at 00:00 is rejected. */
  const uint64_t seconds = [_videoRecorder snapshot].elapsedSeconds;
  const uint64_t trailing = seconds > 0U ? seconds - 1U : 0U;
  NSString *current = [[self videoElapsedClockString]
      stringByAppendingString:@" elapsed"];
  NSString *previous = [NSString
      stringWithFormat:@"%02llu:%02llu elapsed",
                       (unsigned long long)(trailing / 60U),
                       (unsigned long long)(trailing % 60U)];
  if (![label isEqualToString:expectedLabel] ||
      !([value isEqualToString:current] ||
        [value isEqualToString:previous]) ||
      ![menu isEqualToString:@"Stop Video Recording"] ||
      ![_testLastAccessibilityAnnouncement
          isEqualToString:expectedAnnouncement] ||
      _testLastAccessibilityAnnouncementPriority !=
          NSAccessibilityPriorityMedium) {
    lf_append_test_progress([NSString
        stringWithFormat:@"video-test: a11y-mismatch label=%@ value=%@ "
                         @"clock=%@ menu=%@ priority=%ld\n",
                         label, value, current, menu,
                         (long)_testLastAccessibilityAnnouncementPriority]);
    return NO;
  }
  lf_append_test_progress([NSString
      stringWithFormat:@"video-test: a11y state=%@ label=%@ value=%@ menu=%@ "
                       @"announcement=%@ priority=medium\n",
                       paused ? @"paused" : @"recording", label, value, menu,
                       paused ? @"paused" : @"started"]);
  return YES;
}
/* A screenshot result arriving while a recording is live must share the
   footer with the indicator, inside the width the window reserves. */
- (BOOL)checkVideoTestTransientKeepsIndicatorPaused:(BOOL)paused {
  NSString *segment = paused ? @"● Recording Paused " : @"● Recording ";
  NSString *label = paused ? @"Video recording paused" : @"Video recording";
  for (NSUInteger failure = 0U; failure < 2U; ++failure) {
    if (failure == 0U) {
      [self publishScreenshotSavedStatusForFileURL:
          [NSURL fileURLWithPath:
                     @"/LibFuturo-muhtari-ntsc-v1-20261212-153045-2.png"]];
    } else {
      [self presentScreenshotFailure:
          [NSError errorWithDomain:LFHostCaptureErrorDomain
                              code:LFHostCaptureErrorDestinationInvalid
                          userInfo:nil]];
    }
    NSString *footer = _statusLabel.stringValue;
    const BOOL indicator = [footer containsString:segment];
    const BOOL message = _transientStatusText != nil &&
                         [footer containsString:_transientStatusText];
    const BOOL spoken =
        [_statusLabel.accessibilityLabel isEqualToString:label] &&
        [_statusLabel.accessibilityValue hasSuffix:@" elapsed"];
    const BOOL fits = ceil(_statusLabel.fittingSize.width) <=
                      _statusLabel.frame.size.width + 1.0;
    if (!indicator || !message || !spoken || !fits) {
      lf_append_test_progress([NSString
          stringWithFormat:@"video-test: transient-mismatch indicator=%d "
                           @"message=%d spoken=%d fits=%d text=%@\n",
                           indicator, message, spoken, fits, footer]);
      return NO;
    }
  }
  lf_append_test_progress([NSString
      stringWithFormat:@"video-test: transient-with-indicator state=%@\n",
                       paused ? @"paused" : @"recording"]);
  return YES;
}
- (void)videoTestTick:(NSTimer *)timer {
  (void)timer;
  if (_videoTestFinished) {
    [_videoTestTimer invalidate];
    _videoTestTimer = nil;
    return;
  }
  if (_closeRequested) {
    return;
  }
  const uint64_t now = lf_nes_replay_monotonic_nanoseconds();
  const double phaseElapsed =
      now > _videoTestPhaseStartNS
          ? (double)(now - _videoTestPhaseStartNS) /
                (double)UINT64_C(1000000000)
          : 0.0;
  if (phaseElapsed >= 30.0) {
    [self failVideoTestAtPhase:_videoTestPhase detail:@"phase-timeout"];
    return;
  }
  const BOOL isCadence = self.testVideoMode == LFHostTestVideoModeA78Cadence;
  switch (self.testVideoMode) {
    case LFHostTestVideoModeStartStop:
    case LFHostTestVideoModeA78Cadence: {
      const NSUInteger cycle = isCadence ? 0U : 1U;
      const NSUInteger finishPhase = isCadence ? 2U : 5U;
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        _videoTestSequenceBefore =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        _videoTestInputSampledBefore = _videoInputSampledCount;
        _videoTestAudioSubmittedBefore = _videoAudioSubmittedCount;
        _videoTestFileCountBefore = [self videoMP4NamesInRoot].count;
        _videoTestRevealRecorded = NO;
        [self toggleVideoRecording:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        if (!_videoRecordingActive ||
            ![self videoRecordingSnapshotAtLeastFrames:3U seconds:2U]) {
          return;
        }
        LFHostVideoRecorderSnapshot *snapshot = [_videoRecorder snapshot];
        const BOOL footerShows =
            [_statusLabel.stringValue rangeOfString:@"● Recording"].location !=
            NSNotFound;
        const BOOL stopTitleValid = [self validateMenuItem:_videoMenuItem] &&
            [_videoMenuItem.title isEqualToString:@"Stop Video Recording"];
        if (!footerShows || !stopTitleValid) {
          [self failVideoTestAtPhase:1U
                              detail:[NSString
                                         stringWithFormat:
                                             @"live-indicator-or-menu footer=%d "
                                             @"menu=%@ footer-text=%@",
                                             footerShows, _videoMenuItem.title,
                                             _statusLabel.stringValue]];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: indicator=recording menu=stop "
                             @"elapsed-seconds=%llu\n",
                             (unsigned long long)snapshot.elapsedSeconds]);
        if (![self checkVideoTestLiveAccessibilityPaused:NO]) {
          [self failVideoTestAtPhase:1U detail:@"a11y-recording"];
          return;
        }
        const uint64_t framesAdvanced =
            (_latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U) -
            _videoTestSequenceBefore;
        const uint64_t inputDelta =
            _videoInputSampledCount - _videoTestInputSampledBefore;
        const uint64_t audioDelta =
            _videoAudioSubmittedCount - _videoTestAudioSubmittedBefore;
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: frames-advanced=%llu "
                             @"input-sampled=%llu audio-submitted=%llu\n",
                             (unsigned long long)framesAdvanced,
                             (unsigned long long)inputDelta,
                             (unsigned long long)audioDelta]);
        if (framesAdvanced < 3U || inputDelta == 0U || audioDelta == 0U) {
          [self failVideoTestAtPhase:1U detail:@"capture-continues"];
          return;
        }
        [self toggleVideoRecording:nil];
        const BOOL wasFinalizing = _videoRecordingFinalizing;
        [self toggleVideoRecording:nil];
        const BOOL menuIsStart = [self validateMenuItem:_videoMenuItem] == NO &&
            [_videoMenuItem.title isEqualToString:@"Start Video Recording"];
        if (!wasFinalizing || !menuIsStart) {
          [self failVideoTestAtPhase:1U detail:@"repeated-stop"];
          return;
        }
        _videoTestRepeatedStopCount = 1U;
        lf_append_test_progress(@"video-test: repeated-stop=ignored\n");
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        (void)cycle;
        return;
      }
      if (_videoTestPhase == 2U) {
        if (_transientStatusText == nil ||
            [_transientStatusText rangeOfString:@"Recording saved as"].location ==
                NSNotFound) {
          return;
        }
        NSArray<NSString *> *names = [self videoMP4NamesInRoot];
        if (names.count < _videoTestFileCountBefore + 1U ||
            _screenshotRevealButton.hidden) {
          [self failVideoTestAtPhase:2U detail:@"saved-or-reveal"];
          return;
        }
        if (![_screenshotRevealButton.accessibilityLabel
                isEqualToString:@"Reveal recording in Finder"]) {
          [self failVideoTestAtPhase:2U detail:@"reveal-label"];
          return;
        }
        /* After the recording the value must read as the footer text again. */
        if (![_statusLabel.accessibilityValue
                isEqualToString:_statusLabel.stringValue]) {
          lf_append_test_progress([NSString
              stringWithFormat:@"video-test: a11y-saved-mismatch value=%@\n",
                               _statusLabel.accessibilityValue]);
          [self failVideoTestAtPhase:2U detail:@"a11y-saved-value"];
          return;
        }
        if (![_testLastAccessibilityAnnouncement
                hasPrefix:@"Recording saved as"] ||
            _testLastAccessibilityAnnouncementPriority !=
                NSAccessibilityPriorityMedium) {
          [self failVideoTestAtPhase:2U detail:@"a11y-saved"];
          return;
        }
        lf_append_test_progress(
            @"video-test: a11y state=saved priority=medium\n");
        NSString *name = names.lastObject;
        if (_videoTestFirstBasename == nil) {
          _videoTestFirstBasename = [name copy];
        } else if ([_videoTestFirstBasename isEqualToString:name]) {
          [self failVideoTestAtPhase:2U detail:@"distinct-basename"];
          return;
        }
        if ([self videoRootHasPartialFile]) {
          [self failVideoTestAtPhase:2U detail:@"stale-partial"];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: %@ saved name=%@\n",
                             isCadence ? @"cadence" : @"cycle=1", name]);
        [_screenshotRevealButton performClick:nil];
        if (!_videoTestRevealRecorded) {
          [self failVideoTestAtPhase:2U detail:@"reveal-recorder"];
          return;
        }
        if (isCadence) {
          [self finishVideoTestWithSuccess:YES];
          return;
        }
        _videoTestPhase = 3U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 3U) {
        if (_transientStatusText != nil) {
          return;
        }
        lf_append_test_progress(@"video-test: status-cleared\n");
        if (![self canStartVideoRecording]) {
          [self failVideoTestAtPhase:3U detail:@"start-not-reenabled"];
          return;
        }
        _videoTestSequenceBefore =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        _videoTestInputSampledBefore = _videoInputSampledCount;
        _videoTestAudioSubmittedBefore = _videoAudioSubmittedCount;
        _videoTestFileCountBefore = [self videoMP4NamesInRoot].count;
        _videoTestRevealRecorded = NO;
        [self toggleVideoRecording:nil];
        _videoTestPhase = 4U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 4U) {
        if (!_videoRecordingActive ||
            ![self videoRecordingSnapshotAtLeastFrames:3U seconds:1U]) {
          return;
        }
        [self toggleVideoRecording:nil];
        _videoTestPhase = 5U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == finishPhase) {
        if (_transientStatusText == nil ||
            [_transientStatusText rangeOfString:@"Recording saved as"].location ==
                NSNotFound) {
          return;
        }
        NSArray<NSString *> *names = [self videoMP4NamesInRoot];
        if (names.count < _videoTestFileCountBefore + 1U) {
          [self failVideoTestAtPhase:finishPhase detail:@"second-file"];
          return;
        }
        NSString *name = names.lastObject;
        if (_videoTestFirstBasename == nil ||
            [_videoTestFirstBasename isEqualToString:name]) {
          [self failVideoTestAtPhase:finishPhase
                              detail:[NSString
                                         stringWithFormat:
                                             @"distinct-second first=%@ "
                                             @"name=%@ count=%lu",
                                             _videoTestFirstBasename, name,
                                             (unsigned long)names.count]];
          return;
        }
        if ([self videoRootHasPartialFile]) {
          [self failVideoTestAtPhase:finishPhase detail:@"stale-partial-2"];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: cycle=2 saved name=%@\n", name]);
        if (_screenshotRevealButton.hidden ||
            ![_screenshotRevealButton.accessibilityLabel
                isEqualToString:@"Reveal recording in Finder"]) {
          [self failVideoTestAtPhase:finishPhase detail:@"reveal-label-2"];
          return;
        }
        [_screenshotRevealButton performClick:nil];
        if (!_videoTestRevealRecorded) {
          [self failVideoTestAtPhase:finishPhase detail:@"reveal-recorder-2"];
          return;
        }
        [self finishVideoTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestVideoModePaused: {
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        _videoTestSequenceBefore =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        /* A previous recording's saved status gives way to the next one. */
        [self publishVideoSavedStatusForFileURL:
                  [NSURL fileURLWithPath:@"/LibFuturo-earlier.mp4"]
                                         reason:
                  LFHostVideoRecordingStopReasonUser];
        [self toggleVideoRecording:nil];
        if (_transientStatusText != nil || !_screenshotRevealButton.hidden) {
          [self failVideoTestAtPhase:0U detail:@"stale-saved-status"];
          return;
        }
        lf_append_test_progress(@"video-test: stale-saved-status=cleared\n");
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        if (!_videoRecordingActive ||
            ![self videoRecordingSnapshotAtLeastFrames:3U seconds:2U]) {
          return;
        }
        if (![self checkVideoTestTransientKeepsIndicatorPaused:NO]) {
          [self failVideoTestAtPhase:1U detail:@"transient-recording"];
          return;
        }
        _videoTestElapsedBefore = [_videoRecorder snapshot].elapsedSeconds;
        [self toggleGamePause:nil];
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 2U) {
        if (!_sessionPaused) {
          return;
        }
        const BOOL pausedFooter =
            [_statusLabel.stringValue rangeOfString:@"Recording Paused"].location !=
            NSNotFound;
        if (!pausedFooter || !_videoRecordingPaused) {
          [self failVideoTestAtPhase:2U
                              detail:[NSString
                                         stringWithFormat:
                                             @"paused-footer=%d live=%d text=%@",
                                             pausedFooter,
                                             _videoRecordingPaused,
                                             _statusLabel.stringValue]];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: paused elapsed-before=%llu "
                             @"clock=%@\n",
                             (unsigned long long)_videoTestElapsedBefore,
                             [self videoElapsedClockString]]);
        if (![self checkVideoTestLiveAccessibilityPaused:YES]) {
          [self failVideoTestAtPhase:2U detail:@"a11y-paused"];
          return;
        }
        if (![self checkVideoTestTransientKeepsIndicatorPaused:YES]) {
          [self failVideoTestAtPhase:2U detail:@"transient-paused"];
          return;
        }
        _videoTestTickCount = 0U;
        _videoTestPhase = 3U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 3U) {
        ++_videoTestTickCount;
        if (_videoTestTickCount < 4U) {
          return;
        }
        const uint64_t pausedElapsed = [_videoRecorder snapshot].elapsedSeconds;
        if (pausedElapsed != _videoTestElapsedBefore ||
            [_statusLabel.stringValue rangeOfString:@"Recording Paused"].location ==
                NSNotFound) {
          [self failVideoTestAtPhase:3U detail:@"elapsed-advanced-while-paused"];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: paused elapsed-after=%llu frozen=1\n",
                             (unsigned long long)pausedElapsed]);
        [self toggleGamePause:nil];
        _videoTestPhase = 4U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 4U) {
        if (_sessionPaused) {
          return;
        }
        _videoTestSequenceBefore =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        /* Stop while a screenshot status and its pending clear are up. */
        [self publishScreenshotSavedStatusForFileURL:
                  [NSURL fileURLWithPath:@"/LibFuturo-before-stop.png"]];
        [self toggleVideoRecording:nil];
        _videoTestSavingRevealHidden = _screenshotRevealButton.hidden;
        _videoTestPhase = 5U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 5U) {
        if (phaseElapsed < 0.5) {
          return;
        }
        _videoTestSavingSurvived =
            [_transientStatusText isEqualToString:@"Saving recording…"];
        /* And one that completes during the finalize. */
        [self publishScreenshotSavedStatusForFileURL:
                  [NSURL fileURLWithPath:@"/LibFuturo-during-save.png"]];
        _videoTestPhase = 6U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 6U) {
        if (phaseElapsed < 0.5) {
          return;
        }
        const BOOL restored =
            [_transientStatusText isEqualToString:@"Saving recording…"] &&
            _screenshotRevealButton.hidden;
        if (!_videoTestSavingRevealHidden || !_videoTestSavingSurvived ||
            !restored) {
          [self failVideoTestAtPhase:6U
                              detail:[NSString
                                         stringWithFormat:
                                             @"saving-status reveal-hidden=%d "
                                             @"survived=%d restored=%d",
                                             _videoTestSavingRevealHidden,
                                             _videoTestSavingSurvived,
                                             restored]];
          return;
        }
        lf_append_test_progress(
            @"video-test: saving-status reveal-hidden=1 survived=1 "
            @"restored=1\n");
        _videoTestPhase = 7U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 7U) {
        if (_transientStatusText == nil ||
            [_transientStatusText rangeOfString:@"Recording saved as"].location ==
                NSNotFound) {
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: paused saved name=%@ resumed=1\n",
                             _lastVideoFileURL.lastPathComponent]);
        [self finishVideoTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestVideoModeDurationLimit:
    case LFHostTestVideoModeSizeLimit: {
      const BOOL durationMode =
          self.testVideoMode == LFHostTestVideoModeDurationLimit;
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        _videoTestFileCountBefore = [self videoMP4NamesInRoot].count;
        [self toggleVideoRecording:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        LFHostVideoRecorderSnapshot *snapshot = [_videoRecorder snapshot];
        if (snapshot.state != LFHostVideoRecordingStateFinalizing ||
            _transientStatusText == nil ||
            ![_transientStatusText isEqualToString:@"Saving recording…"]) {
          return;
        }
        const BOOL startDisabled = ![self validateMenuItem:_videoMenuItem] &&
            [_videoMenuItem.title isEqualToString:@"Start Video Recording"];
        if (!startDisabled) {
          [self failVideoTestAtPhase:1U detail:@"interim-menu"];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: interim=saving reason=%ld\n",
                             (long)snapshot.terminalReason]);
        lf_append_test_progress(
            @"video-test: interim-menu=start-disabled\n");
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 2U) {
        NSString *expectedSuffix =
            durationMode ? @"(test duration limit reached)"
                         : @"(test size limit reached)";
        if (_transientStatusText == nil ||
            [_transientStatusText rangeOfString:@"Recording saved as"].location ==
                NSNotFound ||
            [_transientStatusText rangeOfString:expectedSuffix].location ==
                NSNotFound) {
          return;
        }
        NSArray<NSString *> *names = [self videoMP4NamesInRoot];
        if (names.count < _videoTestFileCountBefore + 1U ||
            [self videoRootHasPartialFile]) {
          [self failVideoTestAtPhase:2U detail:@"limit-file"];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: %@ saved name=%@ message=%@\n",
                             durationMode ? @"duration-limit" : @"size-limit",
                             names.lastObject, _transientStatusText]);
        _videoTestElapsedBefore = [_videoRecorder snapshot].elapsedSeconds;
        _videoTestTickCount = 0U;
        _videoTestPhase = 3U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 3U) {
        ++_videoTestTickCount;
        if (_videoTestTickCount < 3U) {
          return;
        }
        const BOOL startEnabled = [self canStartVideoRecording] &&
            [self validateMenuItem:_videoMenuItem] &&
            [_videoMenuItem.title isEqualToString:@"Start Video Recording"];
        const uint64_t frozenElapsed = [_videoRecorder snapshot].elapsedSeconds;
        if (!startEnabled || frozenElapsed != _videoTestElapsedBefore ||
            _videoElapsedTimer != nil) {
          [self failVideoTestAtPhase:3U detail:@"final-menu-or-frozen"];
          return;
        }
        lf_append_test_progress(
            @"video-test: final-menu=start-enabled elapsed-frozen=1\n");
        [self finishVideoTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestVideoModeUnwritable:
    case LFHostTestVideoModeDiskFull:
    case LFHostTestVideoModeWriteFailure: {
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        _videoTestSequenceBefore =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        _videoTestFileCountBefore = [self videoMP4NamesInRoot].count;
        [self toggleVideoRecording:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        /* Wait for the finalize to reach a terminal state before judging the
           status. While finalizing, videoElapsedTick briefly publishes
           "Saving recording…" and the staging .partial still exists; committing
           on that interim state races the terminal failure message. The
           phase-timeout backstop still fails a genuinely stuck finalize. */
        if (_videoRecordingStarting || _videoRecordingActive ||
            _videoRecordingFinalizing) {
          return;
        }
        NSString *expected = @"Recording could not be saved";
        if (self.testVideoMode == LFHostTestVideoModeUnwritable) {
          expected = @"Recording unavailable: folder could not be written";
        } else if (self.testVideoMode == LFHostTestVideoModeDiskFull) {
          expected = @"Recording could not be saved: not enough space";
        }
        if (_transientStatusText == nil) {
          return;
        }
        const uint64_t framesAdvanced =
            (_latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U) -
            _videoTestSequenceBefore;
        const BOOL announcedHigh =
            [_testLastAccessibilityAnnouncement isEqualToString:expected] &&
            _testLastAccessibilityAnnouncementPriority ==
                NSAccessibilityPriorityHigh;
        if (![_transientStatusText isEqualToString:expected] ||
            !announcedHigh || !_screenshotRevealButton.hidden ||
            [self videoMP4NamesInRoot].count != _videoTestFileCountBefore ||
            [self videoRootHasPartialFile] || framesAdvanced == 0U) {
          [self failVideoTestAtPhase:1U
                              detail:[NSString
                                         stringWithFormat:
                                             @"failure text=%@ expected=%@ "
                                             @"announced-high=%d "
                                             @"reveal-hidden=%d partial=%d "
                                             @"frames=%llu",
                                             _transientStatusText, expected,
                                             announcedHigh,
                                             _screenshotRevealButton.hidden,
                                             [self videoRootHasPartialFile],
                                             (unsigned long long)framesAdvanced]];
          return;
        }
        lf_append_test_progress(
            @"video-test: a11y state=failure priority=high\n");
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: %@ announcement=high "
                             @"reveal=hidden partial=none frames-advanced=%llu "
                             @"message=%@\n",
                             self.testVideoMode == LFHostTestVideoModeUnwritable
                                 ? @"unwritable"
                                 : (self.testVideoMode ==
                                            LFHostTestVideoModeDiskFull
                                        ? @"disk-full"
                                        : @"write-failure"),
                             (unsigned long long)framesAdvanced,
                             _transientStatusText]);
        [self finishVideoTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestVideoModeExclusivity: {
      if (_videoTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        _videoTestSequenceBefore =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        [self toggleDiagnostics:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        if (!_diagnosticsActive) {
          return;
        }
        const BOOL videoDisabled = ![self validateMenuItem:_videoMenuItem];
        const BOOL helpMatches =
            [_videoMenuItem.toolTip
                isEqualToString:@"Stop diagnostics before recording video"];
        const uint64_t diagnosticsFrames =
            (_latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U) -
            _videoTestSequenceBefore;
        if (!videoDisabled || !helpMatches || diagnosticsFrames == 0U) {
          [self failVideoTestAtPhase:1U
                              detail:[NSString
                                         stringWithFormat:
                                             @"diagnostics-active video-disabled=%d "
                                             @"help=%@ frames=%llu",
                                             videoDisabled,
                                             _videoMenuItem.toolTip,
                                             (unsigned long long)
                                                 diagnosticsFrames]];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: exclusivity diagnostics-active "
                             @"video-disabled=1 video-hidden=%d help=%@ "
                             @"frames-advanced=%llu\n",
                             _videoMenuItem.hidden,
                             _videoMenuItem.toolTip,
                             (unsigned long long)diagnosticsFrames]);
        [self toggleDiagnostics:nil];
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 2U) {
        if (_diagnosticsActive) {
          return;
        }
        lf_append_test_progress(
            @"video-test: exclusivity diagnostics-auto-stopped=0\n");
        _videoTestSequenceBefore =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        _videoTestFileCountBefore = [self videoMP4NamesInRoot].count;
        [self toggleVideoRecording:nil];
        _videoTestPhase = 3U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 3U) {
        if (!_videoRecordingStarting) {
          return;
        }
        const BOOL diagnosticsDisabled =
            ![self validateMenuItem:_diagnosticsMenuItem];
        const BOOL helpMatches = [_diagnosticsMenuItem.toolTip
            isEqualToString:@"Stop video recording before starting diagnostics"];
        if (!diagnosticsDisabled || !helpMatches) {
          [self failVideoTestAtPhase:3U
                              detail:[NSString
                                         stringWithFormat:
                                             @"pending diagnostics-disabled=%d "
                                             @"help=%@",
                                             diagnosticsDisabled,
                                             _diagnosticsMenuItem.toolTip]];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: exclusivity pending-start "
                             @"diagnostics-disabled=1 help=%@\n",
                             _diagnosticsMenuItem.toolTip]);
        _videoTestPhase = 4U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 4U) {
        if (!_videoRecordingActive ||
            ![self videoRecordingSnapshotAtLeastFrames:3U seconds:1U]) {
          return;
        }
        [self toggleVideoRecording:nil];
        _videoTestPhase = 5U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 5U) {
        if (_transientStatusText == nil ||
            [_transientStatusText rangeOfString:@"Recording saved as"].location ==
                NSNotFound) {
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: exclusivity saved name=%@\n",
                             _lastVideoFileURL.lastPathComponent]);
        [self finishVideoTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestVideoModeQuit:
    case LFHostTestVideoModeQuitStarting: {
      const BOOL quitStarting =
          self.testVideoMode == LFHostTestVideoModeQuitStarting;
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        _videoTestSequenceBefore =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        [self toggleVideoRecording:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        if (quitStarting) {
          if (!_videoRecordingStarting) {
            return;
          }
          lf_append_test_progress(@"video-test: quit-starting pending=1\n");
        } else {
          if (!_videoRecordingActive ||
              ![self videoRecordingSnapshotAtLeastFrames:3U seconds:1U]) {
            return;
          }
          const BOOL noSaving = _transientStatusText == nil;
          const BOOL noSaved =
              [self videoMP4NamesInRoot].count == 0U;
          if (!noSaving || !noSaved) {
            [self failVideoTestAtPhase:1U detail:@"quit-footer"];
            return;
          }
          lf_append_test_progress(
              @"video-test: quit-footer=none announcement=none reveal=none\n");
        }
        [NSApp terminate:nil];
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        return;
      }
      return;
    }
    case LFHostTestVideoModeClose: {
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        [self toggleVideoRecording:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        if (!_videoRecordingActive ||
            ![self videoRecordingSnapshotAtLeastFrames:3U seconds:1U]) {
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: close-request files=%lu\n",
                             (unsigned long)[self videoMP4NamesInRoot].count]);
        _videoTestAnnouncementBaseline = _testAccessibilityAnnouncements;
        /* The phase advances first because the close drains from inside this
           call. The termination path writes the result; this driver never
           reports success for a close. */
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        [self->_window performClose:nil];
        return;
      }
      return;
    }
    case LFHostTestVideoModeFinalizeTimeout: {
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        _videoTestFileCountBefore = [self videoMP4NamesInRoot].count;
        [self toggleVideoRecording:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        if (!_videoRecordingActive ||
            ![self videoRecordingSnapshotAtLeastFrames:3U seconds:1U]) {
          return;
        }
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 2U) {
        [self toggleVideoRecording:nil];
        _videoTestPhase = 3U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 3U) {
        if (_videoRecordingStarting || _videoRecordingActive ||
            _videoRecordingFinalizing) {
          return;
        }
        NSString *expected = @"Recording could not be saved";
        const BOOL announcedHigh =
            [_testLastAccessibilityAnnouncement isEqualToString:expected] &&
            _testLastAccessibilityAnnouncementPriority ==
                NSAccessibilityPriorityHigh;
        const BOOL revealHidden = _screenshotRevealButton.hidden;
        const BOOL partial = [self videoRootHasPartialFile];
        if (![_transientStatusText isEqualToString:expected] ||
            !revealHidden || partial || !announcedHigh ||
            [self videoMP4NamesInRoot].count != _videoTestFileCountBefore) {
          [self failVideoTestAtPhase:3U
                              detail:[NSString
                                         stringWithFormat:
                                             @"finalize-timeout text=%@ "
                                             @"reveal-hidden=%d partial=%d "
                                             @"announced-high=%d",
                                             _transientStatusText, revealHidden,
                                             partial, announcedHigh]];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: finalize-timeout announcement=%@ "
                             @"reveal=%@ partial=none message=%@\n",
                             announcedHigh ? @"high" : @"other",
                             revealHidden ? @"hidden" : @"shown",
                             _transientStatusText]);
        [self finishVideoTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestVideoModePlaybackEnd:
    case LFHostTestVideoModePauseFailure: {
      const BOOL pauseFailure =
          self.testVideoMode == LFHostTestVideoModePauseFailure;
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        [self toggleVideoRecording:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        if (!_videoRecordingActive ||
            ![self videoRecordingSnapshotAtLeastFrames:3U seconds:1U]) {
          return;
        }
        if (pauseFailure) {
          /* A stopped scheduler refuses the pause, so the failure arrives
             through the real Pause completion. */
          [_session stopWithCompletion:^{}];
          [self toggleGamePause:nil];
          _videoTestPhase = 2U;
          _videoTestPhaseStartNS = now;
          return;
        }
        [self handlePlaybackEnd:[NSError
                                    errorWithDomain:LFHostSessionErrorDomain
                                               code:LFHostSessionErrorAdvance
                                           userInfo:nil]
                        session:_session
                     generation:_activeGeneration
                        attempt:_contentAttempt];
        const BOOL indicator =
            [_statusLabel.stringValue containsString:@"● Recording"];
        if (!_videoRecordingFinalizing || indicator || _errorAlert == nil) {
          [self failVideoTestAtPhase:1U
                              detail:[NSString
                                         stringWithFormat:
                                             @"recorder-left-running "
                                             @"finalizing=%d indicator=%d "
                                             @"alert=%d",
                                             _videoRecordingFinalizing,
                                             indicator, _errorAlert != nil]];
          return;
        }
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 2U) {
        /* The alert means the failure was handled, finalize included. */
        if (_errorAlert != nil && _videoRecordingActive &&
            !_videoRecordingFinalizing) {
          [self failVideoTestAtPhase:2U detail:@"recorder-left-running"];
          return;
        }
        if (![_transientStatusText hasPrefix:@"Recording saved as"]) {
          return;
        }
        if (_videoRecorder != nil || [self videoMP4NamesInRoot].count != 1U ||
            [self videoRootHasPartialFile] || _screenshotRevealButton.hidden ||
            [_statusLabel.stringValue containsString:@"● Recording"] ||
            ![_videoMenuItem.title isEqualToString:@"Start Video Recording"]) {
          [self failVideoTestAtPhase:2U detail:@"playback-end-outcome"];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: %@ saved=1 indicator=cleared "
                             @"reveal=shown partial=none\n",
                             _videoTestModeName]);
        if (pauseFailure) {
          [self finishVideoTestWithSuccess:YES];
          return;
        }
        _videoTestPhase = 3U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 3U) {
        if (_errorAlert != nil) {
          [_window endSheet:_errorAlert.window
                 returnCode:NSAlertFirstButtonReturn];
          return;
        }
        if (![self canOpenContent]) {
          return;
        }
        /* The window in which the recorder is released before its terminal
           handler runs. An open here must proceed, not call itself forever. */
        _videoRecordingFinalizing = YES;
        const uint64_t attemptBefore = _contentAttempt;
        [self beginOpenContentAtPath:self.contentPath];
        _videoRecordingFinalizing = NO;
        if (_contentAttempt != attemptBefore + 1U) {
          [self failVideoTestAtPhase:3U detail:@"released-recorder-open"];
          return;
        }
        _videoTestPhase = 4U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 4U) {
        if (_contentFeedbackState != LFHostContentFeedbackReady) {
          return;
        }
        lf_append_test_progress(
            @"video-test: playback-end reopen=ready\n");
        [self finishVideoTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestVideoModeStopReplace: {
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        [self toggleVideoRecording:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        if (!_videoRecordingActive ||
            ![self videoRecordingSnapshotAtLeastFrames:3U seconds:1U]) {
          return;
        }
        [self publishScreenshotSavedStatusForFileURL:
                  [NSURL fileURLWithPath:@"/LibFuturo-before-stop.png"]];
        [self toggleVideoRecording:nil];
        if (![_transientStatusText isEqualToString:@"Saving recording…"]) {
          [self failVideoTestAtPhase:1U detail:@"stop-status"];
          return;
        }
        /* Same main-queue turn, so the stop's finalize cannot have ended. */
        [self beginOpenContentAtPath:self.testReplacementContentPath];
        if (!_screenshotRevealButton.hidden) {
          [self failVideoTestAtPhase:1U detail:@"silent-reveal"];
          return;
        }
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 2U) {
        if (_recordingOpenPending || _videoRecorder != nil ||
            _contentFeedbackState != LFHostContentFeedbackReady) {
          return;
        }
        if ([_statusLabel.stringValue containsString:@"Saving recording"] ||
            [self videoMP4NamesInRoot].count != 1U ||
            [self videoRootHasPartialFile]) {
          [self failVideoTestAtPhase:2U
                              detail:[NSString
                                         stringWithFormat:
                                             @"stale-saving text=%@ files=%lu",
                                             _statusLabel.stringValue,
                                             (unsigned long)[self
                                                 videoMP4NamesInRoot].count]];
          return;
        }
        lf_append_test_progress(
            @"video-test: stop-replace ready=1 saving=cleared files=1\n");
        [self finishVideoTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestVideoModeReplacement:
    case LFHostTestVideoModeReplacementStarting:
    case LFHostTestVideoModeReplacementFailure:
    case LFHostTestVideoModeReplacementSuperseded: {
      const BOOL startingMode =
          self.testVideoMode == LFHostTestVideoModeReplacementStarting;
      const BOOL failureMode =
          self.testVideoMode == LFHostTestVideoModeReplacementFailure;
      const BOOL supersededMode =
          self.testVideoMode == LFHostTestVideoModeReplacementSuperseded;
      if (_videoTestPhase == 0U) {
        if (![self canStartVideoRecording]) {
          return;
        }
        _videoTestSequenceBefore =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        _videoTestFileCountBefore = [self videoMP4NamesInRoot].count;
        [self toggleVideoRecording:nil];
        _videoTestPhase = 1U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 1U) {
        if (startingMode) {
          if (!_videoRecordingStarting) {
            return;
          }
          lf_append_test_progress(
              @"video-test: replacement-starting pending=1\n");
        } else {
          if (!_videoRecordingActive ||
              ![self videoRecordingSnapshotAtLeastFrames:3U seconds:1U]) {
            return;
          }
          if (_transientStatusText != nil) {
            [self failVideoTestAtPhase:1U detail:@"replacement-footer"];
            return;
          }
          lf_append_test_progress(
              @"video-test: replacement-footer=none announcement=none "
              @"reveal=none\n");
        }
        if (self.testReplacementContentPath.length == 0U) {
          [self failVideoTestAtPhase:1U detail:@"missing-replacement-path"];
          return;
        }
        [self beginOpenContentAtPath:self.testReplacementContentPath];
        const BOOL menuDisabled =
            !_recordingOpenPending ? NO
                                   : ![self validateMenuItem:_videoMenuItem];
        const BOOL menuIsStart =
            [_videoMenuItem.title isEqualToString:@"Start Video Recording"];
        if (_recordingOpenPending && (!menuDisabled || !menuIsStart)) {
          [self failVideoTestAtPhase:1U
                              detail:[NSString
                                         stringWithFormat:
                                             @"replacement-menu disabled=%d "
                                             @"title=%@ canStart=%d active=%d "
                                             @"finalizing=%d pending=%d",
                                             menuDisabled, _videoMenuItem.title,
                                             [self canStartVideoRecording],
                                             _videoRecordingActive,
                                             _videoRecordingFinalizing,
                                             _recordingOpenPending]];
          return;
        }
        /* A second open while the finalize is pending must be refused, or the
           two race and the earlier selection can load over the later one. */
        const uint64_t attemptBefore = _contentAttempt;
        const BOOL openRefused = ![self canOpenContent];
        [self beginOpenContentAtPath:self.contentPath];
        if (!openRefused || _contentAttempt != attemptBefore) {
          [self failVideoTestAtPhase:1U
                              detail:[NSString
                                         stringWithFormat:
                                             @"second-open refused=%d "
                                             @"attempts=%llu",
                                             openRefused,
                                             (unsigned long long)(
                                                 _contentAttempt -
                                                 attemptBefore)]];
          return;
        }
        lf_append_test_progress(
            @"video-test: replacement-second-open=refused\n");
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: replacement-menu pending=%d "
                             @"disabled=%d title=%@\n",
                             _recordingOpenPending, menuDisabled,
                             _videoMenuItem.title]);
        _videoTestPhase = 2U;
        _videoTestPhaseStartNS = now;
        return;
      }
      if (_videoTestPhase == 2U) {
        if (supersededMode) {
          if (!_videoTestSupersededPublished) {
            return;
          }
          if (_transientStatusText == nil ||
              [_transientStatusText
                  isEqualToString:@"Recording could not be saved"]) {
            return;
          }
          lf_append_test_progress([NSString
              stringWithFormat:@"video-test: replacement-superseded "
                               @"suppressed=1 newer=%@\n",
                               _transientStatusText]);
          if ([self videoMP4NamesInRoot].count != _videoTestFileCountBefore ||
              [self videoRootHasPartialFile]) {
            [self failVideoTestAtPhase:2U detail:@"superseded-file"];
            return;
          }
          [self finishVideoTestWithSuccess:YES];
          return;
        }
        if (_recordingOpenPending ||
            _contentFeedbackState != LFHostContentFeedbackReady) {
          return;
        }
        NSArray<NSString *> *names = [self videoMP4NamesInRoot];
        const NSUInteger published = names.count - _videoTestFileCountBefore;
        NSURL *savedURL = _lastVideoFileURL != nil ? _lastVideoFileURL
                                                   : _videoLastTerminalFileURL;
        if (failureMode) {
          if (_transientStatusText == nil ||
              ![_transientStatusText
                  isEqualToString:@"Recording could not be saved"]) {
            return;
          }
          if (published != 0U || [self videoRootHasPartialFile] ||
              !_screenshotRevealButton.hidden) {
            [self failVideoTestAtPhase:2U detail:@"replacement-failure-file"];
            return;
          }
          lf_append_test_progress(
              @"video-test: replacement-failure presented=high "
              @"after-opening=1 reveal=hidden partial=none\n");
          [self finishVideoTestWithSuccess:YES];
          return;
        }
        if (startingMode) {
          if (published != 0U || [self videoRootHasPartialFile]) {
            [self failVideoTestAtPhase:2U detail:@"starting-published"];
            return;
          }
          lf_append_test_progress(
              @"video-test: replacement-starting complete=1 files=0 "
              @"partial=none\n");
          [self finishVideoTestWithSuccess:YES];
          return;
        }
        if (![_contentBasename
                isEqualToString:self.testReplacementContentPath
                                    .lastPathComponent]) {
          [self failVideoTestAtPhase:2U detail:@"replacement-content"];
          return;
        }
        if (published != 1U || [self videoRootHasPartialFile] ||
            savedURL == nil) {
          [self failVideoTestAtPhase:2U
                              detail:[NSString
                                         stringWithFormat:
                                             @"replacement-file published=%lu "
                                             @"partial=%d saved=%@",
                                             (unsigned long)published,
                                             [self videoRootHasPartialFile],
                                             savedURL.lastPathComponent]];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"video-test: replacement ready=1 menu=start "
                             @"saved name=%@\n",
                             savedURL.lastPathComponent]);
        [self finishVideoTestWithSuccess:YES];
        return;
      }
      return;
    }
    default:
  }
}

- (void)failScreenshotTestAtPhase:(NSUInteger)phase
                           detail:(NSString *)detail {
  lf_append_test_progress([NSString
      stringWithFormat:
          @"test-assertion-failed: screenshot mode=%@ phase=%lu detail=%@\n",
          _screenshotTestModeName, (unsigned long)phase, detail]);
  [self finishScreenshotTestWithSuccess:NO];
}

- (void)startScreenshotTestDriver {
  if (_screenshotTestTimer != nil || _screenshotTestFinished) {
    return;
  }
  _screenshotTestModeName =
      lf_screenshot_test_mode_name(self.testScreenshotMode);
  _screenshotTestPhase = 0U;
  _screenshotTestPhaseStartNS = lf_nes_replay_monotonic_nanoseconds();
  _screenshotStatusClearDuration = 0.2;
  __weak LFHostApplicationDelegate *weakSelf = self;
  [self setScreenshotRevealRecorderForTesting:^(NSString *path) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    strongSelf->_screenshotTestRevealRecorded = YES;
    strongSelf->_screenshotTestRevealedPath = [path copy];
    lf_append_test_progress([NSString
        stringWithFormat:@"screenshot-test: reveal=recorded\n"]);
  }];
  if (self.testScreenshotMode == LFHostTestScreenshotModeDisabled) {
    /* Capture the pre-frame state synchronously, before the asynchronous
       content open can deliver a first frame. */
    NSMenuItem *take = [self screenshotMenuItemForAction:
        @selector(takeScreenshot:)];
    NSMenuItem *copy = [self screenshotMenuItemForAction:
        @selector(copyScreenshot:)];
    const BOOL takeDisabled =
        take != nil && ![self validateMenuItem:take];
    const BOOL copyDisabled =
        copy != nil && ![self validateMenuItem:copy];
    const NSUInteger entriesBefore = [self screenshotRootEntryCount];
    [self takeScreenshot:nil];
    [self copyScreenshot:nil];
    const BOOL noFiles = [self screenshotRootEntryCount] == entriesBefore;
    _screenshotTestDisabledPassed =
        takeDisabled && copyDisabled && noFiles;
  }
  NSTimer *timer = [NSTimer timerWithTimeInterval:0.1
                                           target:self
                                         selector:@selector(screenshotTestTick:)
                                         userInfo:nil
                                          repeats:YES];
  [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
  _screenshotTestTimer = timer;
  lf_append_test_progress([NSString
      stringWithFormat:@"screenshot-test: mode=%@ phase=start\n",
                       _screenshotTestModeName]);
}

- (void)finishScreenshotTestWithSuccess:(BOOL)success {
  if (_screenshotTestFinished) {
    return;
  }
  _screenshotTestFinished = YES;
  [_screenshotTestTimer invalidate];
  _screenshotTestTimer = nil;
  if (success) {
    (void)lf_write_screenshot_test_result(lf_test_result_path,
                                          _screenshotTestModeName);
    lf_append_test_progress([NSString
        stringWithFormat:@"screenshot-test: mode=%@ result=pass\n",
                         _screenshotTestModeName]);
  } else {
    self.exitCode = EXIT_FAILURE;
  }
  [self requestDrainWithCompletion:^{
    [self->_window performClose:nil];
  }];
}

- (BOOL)screenshotFileNameIsNeutral:(NSString *)name {
  static NSRegularExpression *pattern = nil;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    pattern = [NSRegularExpression
        regularExpressionWithPattern:
            @"^LibFuturo-[A-Za-z0-9._-]+-[0-9]{8}-[0-9]{6}(-[0-9]+)?\\.png$"
                             options:0
                               error:nil];
  });
  if (name.length == 0U || pattern == nil) {
    return NO;
  }
  return [pattern numberOfMatchesInString:name
                                  options:0
                                    range:NSMakeRange(0U, name.length)] == 1U;
}

- (BOOL)screenshotFileHasPrivateModes:(NSString *)name directory:(BOOL)directory {
  NSURL *root = [self screenshotDestinationDirectoryURL];
  NSString *path = directory ? root.path
                             : [root.path stringByAppendingPathComponent:name];
  NSDictionary *attributes = [[NSFileManager defaultManager]
      attributesOfItemAtPath:path
                       error:nil];
  if (attributes == nil) {
    return NO;
  }
  const NSUInteger expected = directory ? 0700U : 0600U;
  return [attributes[NSFilePosixPermissions] unsignedIntegerValue] == expected;
}

- (BOOL)screenshotFileHasSurfaceDimensions:(NSString *)name {
  if (_screenshotTestExpectedSurface == nil) {
    return NO;
  }
  NSURL *root = [self screenshotDestinationDirectoryURL];
  NSData *data = [NSData
      dataWithContentsOfFile:[root.path stringByAppendingPathComponent:name]];
  if (data == nil) {
    return NO;
  }
  CGImageSourceRef source =
      CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
  if (source == NULL) {
    return NO;
  }
  NSDictionary *properties = CFBridgingRelease(
      CGImageSourceCopyPropertiesAtIndex(source, 0U, NULL));
  CFRelease(source);
  return [properties[(__bridge NSString *)kCGImagePropertyPixelWidth]
             unsignedIntegerValue] == _screenshotTestExpectedSurface.width &&
         [properties[(__bridge NSString *)kCGImagePropertyPixelHeight]
             unsignedIntegerValue] == _screenshotTestExpectedSurface.height;
}

- (BOOL)screenshotFileMatchesRetainedSurface:(NSString *)name {
  if (_screenshotTestExpectedSurface == nil) {
    return NO;
  }
  NSURL *root = [self screenshotDestinationDirectoryURL];
  NSData *data = [NSData
      dataWithContentsOfFile:[root.path stringByAppendingPathComponent:name]];
  if (data == nil) {
    return NO;
  }
  NSError *error = nil;
  return [LFHostCapture pngData:data
                 matchesSurface:_screenshotTestExpectedSurface
                          error:&error];
}

- (void)screenshotTestTick:(NSTimer *)timer {
  (void)timer;
  if (_screenshotTestFinished) {
    [_screenshotTestTimer invalidate];
    _screenshotTestTimer = nil;
    return;
  }
  if (_closeRequested) {
    return;
  }
  const uint64_t now = lf_nes_replay_monotonic_nanoseconds();
  const double phaseElapsed =
      now > _screenshotTestPhaseStartNS
          ? (double)(now - _screenshotTestPhaseStartNS) /
                (double)UINT64_C(1000000000)
          : 0.0;
  if (phaseElapsed >= 15.0) {
    NSString *detail =
        (self.testScreenshotMode == LFHostTestScreenshotModeUnwritable ||
         self.testScreenshotMode == LFHostTestScreenshotModeCopy) &&
            _screenshotTestPhase == 2U
        ? @"frame-progress-timeout" : @"phase-timeout";
    [self failScreenshotTestAtPhase:_screenshotTestPhase detail:detail];
    return;
  }
  switch (self.testScreenshotMode) {
    case LFHostTestScreenshotModeDisabled: {
      if (!_screenshotTestDisabledPassed) {
        [self failScreenshotTestAtPhase:0U detail:@"items-not-disabled"];
        return;
      }
      lf_append_test_progress(
          @"screenshot-test: disabled take=disabled copy=noop files=0\n");
      [self finishScreenshotTestWithSuccess:YES];
      return;
    }
    case LFHostTestScreenshotModeSave: {
      if (_screenshotTestPhase == 0U) {
        if (![self canTakeScreenshot] || _latestPresentedFrame == nil) {
          return;
        }
        NSMenuItem *take = [self screenshotMenuItemForAction:
            @selector(takeScreenshot:)];
        NSMenuItem *copy = [self screenshotMenuItemForAction:
            @selector(copyScreenshot:)];
        if (take == nil || copy == nil || ![self validateMenuItem:take] ||
            ![self validateMenuItem:copy]) {
          [self failScreenshotTestAtPhase:0U detail:@"items-disabled"];
          return;
        }
#if defined(LF_HOST_DIAGNOSTICS)
        const BOOL priorDiagnosticsActive = _diagnosticsActive;
        _diagnosticsActive = YES;
        const BOOL enabledWhileDiagnostics = [self validateMenuItem:take] &&
                                             [self validateMenuItem:copy];
        _diagnosticsActive = priorDiagnosticsActive;
        if (!enabledWhileDiagnostics) {
          [self failScreenshotTestAtPhase:0U
                                   detail:@"disabled-during-diagnostics"];
          return;
        }
#endif
        _screenshotTestSequenceBefore = _latestPresentedFrame.sequence;
        _screenshotTestAnnouncementBaseline =
            [self accessibilityAnnouncementCountForTest];
        _screenshotTestFileCountBefore = [self screenshotPNGNamesInRoot].count;
        _screenshotTestExpectedSurface = _latestPresentedFrame.displaySurface;
        [_gameMenu update];
        NSEvent *event = [NSEvent
            keyEventWithType:NSEventTypeKeyDown
                   location:NSZeroPoint
              modifierFlags:NSEventModifierFlagCommand |
                            NSEventModifierFlagShift
                  timestamp:NSProcessInfo.processInfo.systemUptime
               windowNumber:_window.windowNumber
                    context:nil
                 characters:@"S"
    charactersIgnoringModifiers:@"s"
                   isARepeat:NO
                     keyCode:1];
        /* The Reveal button is shared with recordings. Leave the label a saved
           recording would, so the screenshot save has to replace it. */
        _screenshotRevealButton.accessibilityLabel =
            @"Reveal recording in Finder";
        const BOOL handled = [_gameMenu performKeyEquivalent:event];
        if (!handled) {
          [self failScreenshotTestAtPhase:0U detail:@"key-equivalent"];
          return;
        }
        lf_append_test_progress(
            @"screenshot-test: save key-equivalent=handled\n");
        _screenshotTestPhase = 1U;
        _screenshotTestPhaseStartNS = now;
        return;
      }
      if (_screenshotTestPhase == 1U) {
        NSArray<NSString *> *pngs = [self screenshotPNGNamesInRoot];
        if (pngs.count < _screenshotTestFileCountBefore + 1U ||
            _transientStatusText == nil) {
          return;
        }
        NSString *name = pngs.lastObject;
        if (![self screenshotFileNameIsNeutral:name] ||
            ![self screenshotFileHasPrivateModes:name directory:NO] ||
            ![self screenshotFileHasPrivateModes:nil directory:YES] ||
            ![self screenshotFileMatchesRetainedSurface:name]) {
          [self failScreenshotTestAtPhase:1U detail:@"first-file"];
          return;
        }
        if (_screenshotRevealButton.hidden) {
          [self failScreenshotTestAtPhase:1U detail:@"reveal-hidden"];
          return;
        }
        if (![_screenshotRevealButton.accessibilityLabel
                isEqualToString:@"Reveal screenshot in Finder"]) {
          [self failScreenshotTestAtPhase:1U detail:@"reveal-label"];
          return;
        }
        [_screenshotRevealButton performClick:nil];
        if (!_screenshotTestRevealRecorded ||
            ![_screenshotTestRevealedPath.lastPathComponent
                isEqualToString:name]) {
          [self failScreenshotTestAtPhase:1U detail:@"reveal-recorder"];
          return;
        }
        if (![[self lastAccessibilityAnnouncementForTest]
                hasSuffix:name] ||
            [self lastAccessibilityAnnouncementPriorityForTest] !=
                NSAccessibilityPriorityMedium ||
            [self accessibilityAnnouncementCountForTest] <=
                _screenshotTestAnnouncementBaseline) {
          [self failScreenshotTestAtPhase:1U detail:@"announcement"];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"screenshot-test: save name=%@ bytes=match "
                             @"mode=0600 dir=0700 reveal=recorded\n",
                             name]);
        _screenshotTestPhase = 2U;
        _screenshotTestPhaseStartNS = now;
        return;
      }
      if (_screenshotTestPhase == 2U) {
        NSMenuItem *take = [self screenshotMenuItemForAction:
            @selector(takeScreenshot:)];
        if (take == nil) {
          [self failScreenshotTestAtPhase:2U detail:@"menu-action-missing"];
          return;
        }
        _screenshotTestNamesBefore = [self screenshotPNGNamesInRoot];
        [NSApp sendAction:take.action to:take.target from:take];
        _screenshotTestPhase = 3U;
        _screenshotTestPhaseStartNS = now;
        return;
      }
      if (_screenshotTestPhase == 3U) {
        NSArray<NSString *> *pngs = [self screenshotPNGNamesInRoot];
        if (pngs.count < _screenshotTestFileCountBefore + 2U ||
            _transientStatusText == nil) {
          return;
        }
        /* The running game keeps presenting new frames, so the second file's
           pixels legitimately differ from the first shot's surface. Check the
           new file by name, mode and dimensions instead. */
        NSString *name = nil;
        for (NSString *candidate in pngs) {
          if (![_screenshotTestNamesBefore containsObject:candidate]) {
            name = candidate;
          }
        }
        if (name == nil || ![self screenshotFileNameIsNeutral:name] ||
            ![self screenshotFileHasPrivateModes:name directory:NO] ||
            ![self screenshotFileHasSurfaceDimensions:name]) {
          [self failScreenshotTestAtPhase:3U detail:@"second-file"];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"screenshot-test: save menu-action=ok files=%lu\n",
                             (unsigned long)pngs.count]);
        _screenshotTestPhase = 4U;
        _screenshotTestPhaseStartNS = now;
        return;
      }
      if (_screenshotTestPhase == 4U) {
        if (_transientStatusText != nil) {
          return;
        }
        const BOOL baseFooter = [_statusLabel.stringValue
            isEqualToString:[self audioFooterTextForMutedState:_audioMuted]];
        const uint64_t finalSequence =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        if (!baseFooter || _screenshotRevealButton.hidden == NO ||
            finalSequence < _screenshotTestSequenceBefore + 2U) {
          [self failScreenshotTestAtPhase:4U detail:@"status-or-frames"];
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"screenshot-test: save status-cleared "
                             @"frames-advanced=%llu\n",
                             (unsigned long long)(finalSequence -
                                                  _screenshotTestSequenceBefore)]);
        [self finishScreenshotTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestScreenshotModePaused: {
      if (_screenshotTestPhase == 0U) {
        if (![self canPauseGame] || _latestPresentedFrame == nil) {
          return;
        }
        [self toggleGamePause:nil];
        _screenshotTestPhase = 1U;
        _screenshotTestPhaseStartNS = now;
        return;
      }
      if (_screenshotTestPhase == 1U) {
        if (!_sessionPaused) {
          return;
        }
        NSMenuItem *take = [self screenshotMenuItemForAction:
            @selector(takeScreenshot:)];
        if (take == nil || ![self validateMenuItem:take] ||
            _latestPresentedFrame == nil) {
          [self failScreenshotTestAtPhase:1U detail:@"paused-disabled"];
          return;
        }
        _screenshotTestAnnouncementBaseline =
            [self accessibilityAnnouncementCountForTest];
        _screenshotTestFileCountBefore = [self screenshotPNGNamesInRoot].count;
        _screenshotTestExpectedSurface = _latestPresentedFrame.displaySurface;
        [NSApp sendAction:take.action to:take.target from:take];
        _screenshotTestPhase = 2U;
        _screenshotTestPhaseStartNS = now;
        return;
      }
      if (_screenshotTestPhase == 2U) {
        NSArray<NSString *> *pngs = [self screenshotPNGNamesInRoot];
        if (pngs.count < _screenshotTestFileCountBefore + 1U ||
            _transientStatusText == nil) {
          return;
        }
        NSString *name = pngs.lastObject;
        if (![self screenshotFileNameIsNeutral:name] ||
            ![self screenshotFileMatchesRetainedSurface:name] ||
            [self accessibilityAnnouncementCountForTest] <=
                _screenshotTestAnnouncementBaseline) {
          [self failScreenshotTestAtPhase:2U detail:@"paused-file"];
          return;
        }
        lf_append_test_progress(
            @"screenshot-test: paused save=file bytes=match enabled=yes\n");
        [self finishScreenshotTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestScreenshotModeCopy: {
      if (_screenshotTestPhase == 0U) {
        if (![self canTakeScreenshot] || _latestPresentedFrame == nil ||
            self.testPasteboardName.length == 0U) {
          return;
        }
        NSMenuItem *copy = [self screenshotMenuItemForAction:
            @selector(copyScreenshot:)];
        if (copy == nil || ![self validateMenuItem:copy]) {
          [self failScreenshotTestAtPhase:0U detail:@"copy-disabled"];
          return;
        }
        _screenshotTestSequenceBefore = _latestPresentedFrame.sequence;
        _screenshotTestAnnouncementBaseline =
            [self accessibilityAnnouncementCountForTest];
        _screenshotTestFileCountBefore = [self screenshotRootEntryCount];
        _screenshotTestExpectedSurface = _latestPresentedFrame.displaySurface;
        [NSApp sendAction:copy.action to:copy.target from:copy];
        _screenshotTestPhase = 1U;
        _screenshotTestPhaseStartNS = now;
        return;
      }
      if (_screenshotTestPhase == 1U) {
        if ([self accessibilityAnnouncementCountForTest] <=
                _screenshotTestAnnouncementBaseline) {
          return;
        }
        NSPasteboard *pasteboard =
            [NSPasteboard pasteboardWithName:self.testPasteboardName];
        NSData *data = [pasteboard dataForType:NSPasteboardTypePNG];
        static const uint8_t signature[8] = {0x89, 'P', 'N', 'G',
                                             0x0D, 0x0A, 0x1A, 0x0A};
        const BOOL signatureMatches =
            data.length >= sizeof(signature) &&
            memcmp(data.bytes, signature, sizeof(signature)) == 0;
        const BOOL surfaceMatches =
            data.length > 0U &&
            [LFHostCapture pngData:data
                    matchesSurface:_screenshotTestExpectedSurface
                             error:nil];
        NSMutableArray<NSString *> *failed = [NSMutableArray array];
        if (!signatureMatches) [failed addObject:@"png-signature"];
        if (!surfaceMatches) [failed addObject:@"surface-match"];
        if ([self screenshotRootEntryCount] != _screenshotTestFileCountBefore)
          [failed addObject:@"root-file-count"];
        if (_transientStatusText != nil) [failed addObject:@"transient-status"];
        if (failed.count != 0U) {
          lf_append_test_progress([NSString
              stringWithFormat:@"screenshot-test: copy failed-conditions=%@\n",
                               [failed componentsJoinedByString:@","]]);
          [self failScreenshotTestAtPhase:1U detail:@"copy-evidence"];
          return;
        }
        // Copy completion and presentation run independently. Keep the original
        // deadline and verify the pasteboard only once, at the announcement.
        _screenshotTestCopyBytes = data.length;
        _screenshotTestPhase = 2U;
      }
      if (_screenshotTestPhase == 2U) {
        const uint64_t finalSequence =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        if (finalSequence < _screenshotTestSequenceBefore + 2U) {
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"screenshot-test: copy pasteboard=private "
                             @"bytes=%lu root-files=0 announcement=medium "
                             @"frames-advanced=%llu\n",
                             (unsigned long)_screenshotTestCopyBytes,
                             (unsigned long long)(finalSequence -
                                                  _screenshotTestSequenceBefore)]);
        [self finishScreenshotTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestScreenshotModeUnwritable: {
      NSString *expectedStatus =
          @"Screenshot unavailable: folder could not be written";
      if (_screenshotTestPhase == 0U) {
        if (![self canTakeScreenshot] || _latestPresentedFrame == nil) {
          return;
        }
        _screenshotTestSequenceBefore = _latestPresentedFrame.sequence;
        _screenshotTestAnnouncementBaseline =
            [self accessibilityAnnouncementCountForTest];
        [self takeScreenshot:nil];
        _screenshotTestPhase = 1U;
        _screenshotTestPhaseStartNS = now;
        return;
      }
      if (_screenshotTestPhase == 1U) {
        if ([self accessibilityAnnouncementCountForTest] <=
                _screenshotTestAnnouncementBaseline ||
            _transientStatusText == nil) {
          return;
        }
        if (![_transientStatusText isEqualToString:expectedStatus] ||
            ![[self lastAccessibilityAnnouncementForTest]
                isEqualToString:expectedStatus] ||
            [self lastAccessibilityAnnouncementPriorityForTest] !=
                NSAccessibilityPriorityHigh) {
          [self failScreenshotTestAtPhase:1U detail:@"failure-announcement"];
          return;
        }
        // The transient footer can clear while we wait for more frames.
        // Keep the original deadline for the failure and recovery together.
        _screenshotTestPhase = 2U;
      }
      if (_screenshotTestPhase == 2U) {
        if (!_screenshotRevealButton.hidden) {
          [self failScreenshotTestAtPhase:2U detail:@"failure-reveal-visible"];
          return;
        }
        if ([self screenshotRootEntryCount] != 0U) {
          [self failScreenshotTestAtPhase:2U detail:@"failure-output-present"];
          return;
        }
        if (![self canOperateGame]) {
          [self failScreenshotTestAtPhase:2U detail:@"failure-game-inoperable"];
          return;
        }
        const uint64_t finalSequence =
            _latestPresentedFrame != nil ? _latestPresentedFrame.sequence : 0U;
        if (finalSequence < _screenshotTestSequenceBefore + 2U) {
          return;
        }
        lf_append_test_progress([NSString
            stringWithFormat:@"screenshot-test: unwritable announcement=high "
                             @"reveal=hidden partial=none frames-advanced=%llu "
                             @"operable=yes message=%@\n",
                             (unsigned long long)(finalSequence -
                                                  _screenshotTestSequenceBefore),
                             expectedStatus]);
        [self finishScreenshotTestWithSuccess:YES];
        return;
      }
      return;
    }
    case LFHostTestScreenshotModeNone:
      [self finishScreenshotTestWithSuccess:NO];
      return;
  }
}

- (void)diagnosticsTestTick:(NSTimer *)timer {
  (void)timer;
  if (_diagnosticsTestFinished) {
    [_diagnosticsTestTimer invalidate];
    _diagnosticsTestTimer = nil;
    return;
  }
  if (_closeRequested) {
    return;
  }
  const uint64_t now = lf_nes_replay_monotonic_nanoseconds();
  const double phaseElapsed =
      now > _diagnosticsTestPhaseStartNS
          ? (double)(now - _diagnosticsTestPhaseStartNS) /
                (double)UINT64_C(1000000000)
          : 0.0;
  switch (self.testDiagnosticsMode) {
    case LFHostTestDiagnosticsModeSuccess: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        _diagnosticsTestFooterWidthBefore = [self maximumAudioFooterWidth];
        _diagnosticsTestMinimumWidthBefore = _window.contentMinSize.width;
        [self toggleDiagnostics:nil];
        /* Shrink to the minimum content size so the no-clip assertion covers
           the worst-case window width, then force layout for the label frame. */
        [_window setContentSize:NSMakeSize(_window.contentMinSize.width,
                                           _window.contentMinSize.height)];
        [_window.contentView layoutSubtreeIfNeeded];
        NSString *footer = [self diagnosticsFooterAccessibilityLabelForTest];
        const NSRange footerDiagnostics =
            [footer rangeOfString:@"Diagnostics: Recording"];
        const NSRange footerAudio = [footer rangeOfString:@"Audio:"];
        const BOOL recordingFooterFits = [self diagnosticsFooterLabelFitsForTest];
        /* Mute through the same action the player uses; while recording the
           footer must keep the recording segment before the Audio: suffix and
           stay inside its frame without clipping or wrapping. */
        [self toggleAudioMute:nil];
        NSString *mutedFooter = [self diagnosticsFooterAccessibilityLabelForTest];
        const NSRange mutedDiagnostics =
            [mutedFooter rangeOfString:@"Diagnostics: Recording"];
        const NSRange mutedAudio = [mutedFooter rangeOfString:@"Audio: Muted"];
        const BOOL mutedFooterFits = [self diagnosticsFooterLabelFitsForTest];
        const BOOL mutedWidthUnchanged =
            fabs([self maximumAudioFooterWidth] -
                 _diagnosticsTestFooterWidthBefore) <= 0.5;
        const BOOL minimumWidthUnchanged =
            fabs(_window.contentMinSize.width -
                 _diagnosticsTestMinimumWidthBefore) <= 0.5;
        [self toggleAudioMute:nil];
        const BOOL unmutedFooterFits = [self diagnosticsFooterLabelFitsForTest];
        if (!_diagnosticsActive ||
            ![[self diagnosticsMenuTitleForTest]
                isEqualToString:@"Stop Diagnostics"] ||
            ![self diagnosticsMenuValidatedForTest] ||
            footerDiagnostics.location == NSNotFound ||
            footerAudio.location == NSNotFound ||
            /* Audio: On|Muted must stay after the diagnostics segment. */
            footerDiagnostics.location > footerAudio.location ||
            !recordingFooterFits ||
            mutedDiagnostics.location == NSNotFound ||
            mutedAudio.location == NSNotFound ||
            /* The muted footer keeps the diagnostics segment before Audio: Muted. */
            mutedDiagnostics.location > mutedAudio.location ||
            !mutedFooterFits ||
            !unmutedFooterFits ||
            !mutedWidthUnchanged ||
            !minimumWidthUnchanged) {
          lf_append_test_progress([NSString
              stringWithFormat:
                  @"diagnostics-test: recording-start active=%d title=%d "
                   "validated=%d footer=%d fits=%d,%d,%d "
                   "width-unchanged=%d,%d screen=%.0f window=%.0f label=%.0f\n",
                  _diagnosticsActive,
                  [[self diagnosticsMenuTitleForTest]
                      isEqualToString:@"Stop Diagnostics"],
                  [self diagnosticsMenuValidatedForTest],
                  footerDiagnostics.location != NSNotFound &&
                      footerAudio.location != NSNotFound &&
                      mutedDiagnostics.location != NSNotFound &&
                      mutedAudio.location != NSNotFound,
                  recordingFooterFits, mutedFooterFits, unmutedFooterFits,
                  mutedWidthUnchanged, minimumWidthUnchanged,
                  NSWidth(_window.screen.visibleFrame),
                  NSWidth(_window.contentView.bounds),
                  NSWidth(_statusLabel.frame)]);
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        NSUInteger next = 0U;
        @synchronized(self) {
          next = _diagnosticsNextCheckpoint;
        }
        /* The first checkpoint is written when the first frame is presented,
           which a slow or busy machine can delay. Wait for that real event;
           the bound only keeps a broken capture from hanging the test, and
           the frame-count assertion below then fails it. */
        if (next > 1U || phaseElapsed >= 30.0) {
          if (next <= 1U) {
            lf_append_test_progress(
                @"diagnostics-test: first-checkpoint-not-seen-before-bound\n");
          }
          [self toggleDiagnostics:nil];
          _diagnosticsTestPhase = 2U;
          _diagnosticsTestPhaseStartNS = now;
        }
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        NSDictionary *manifest =
            [self diagnosticsManifestAtURL:_diagnosticsLastBundleURL];
        /* The manifest must name the session's actual profile, derived from the
           opened lf_profile, rather than a fixed product label. */
        NSString *sessionProfileIdentity =
            _session != nil ? _session.diagnosticsProfileIdentity : nil;
        const BOOL profileMatchesSession =
            sessionProfileIdentity.length > 0U &&
            [manifest[@"profile"] isEqual:sessionProfileIdentity];
        const BOOL renderEvidenceValid =
            [self diagnosticsRenderEvidenceIsValidAtURL:
                      _diagnosticsLastBundleURL];
        const BOOL inactive = !_diagnosticsActive;
        const BOOL finalized = _diagnosticsLastFinalizeSucceeded;
        const BOOL menuStart = [[self diagnosticsMenuTitleForTest]
            isEqualToString:@"Start Diagnostics"];
        const BOOL footerClear = ![[self diagnosticsFooterAccessibilityLabelForTest]
            containsString:@"Diagnostics: Recording"];
        const BOOL announced = [[self lastAccessibilityAnnouncementForTest]
            isEqualToString:
                @"Diagnostics saved. Showing the bundle in Finder."];
        const BOOL bundleComplete =
            [self diagnosticsBundleIsCompleteAtURL:_diagnosticsLastBundleURL
                                    expectedStatus:@"complete"];
        const NSUInteger manifestFrames =
            [manifest[@"frames"] unsignedIntegerValue];
        const BOOL revealRecorded = _diagnosticsTestRevealRecorded;
        const BOOL revealPath = _diagnosticsTestRevealedPath.length > 0U;
        const BOOL passed =
            inactive && finalized && menuStart && footerClear && announced &&
            bundleComplete && manifestFrames > 0U && profileMatchesSession &&
            renderEvidenceValid && revealRecorded && revealPath;
        if (!passed) {
          lf_append_test_progress([NSString
              stringWithFormat:
                  @"diagnostics-test: stop-check inactive=%d finalized=%d "
                   "menu-start=%d footer-clear=%d announced=%d complete=%d "
                   "frames=%lu profile=%d render=%d reveal=%d,%d "
                   "checkpoint-next=%lu\n",
                  inactive, finalized, menuStart, footerClear, announced,
                  bundleComplete, (unsigned long)manifestFrames,
                  profileMatchesSession, renderEvidenceValid, revealRecorded,
                  revealPath, (unsigned long)_diagnosticsNextCheckpoint]);
        }
        [self finishDiagnosticsTestWithSuccess:passed];
        _diagnosticsTestPhase = 3U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeLimit: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        [self toggleDiagnostics:nil];
        if (!_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        [_diagnostics setDurationLimitNanosecondsForTesting:
                          UINT64_C(300000000)];
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (!_diagnosticsActive) {
          /* DiagnosticsDidReachStopReason clears the active flag before the
             dispatched finalize runs on the main queue. Wait for the writer to
             be released so the manifest and announcement reflect the stop. */
          if (_diagnostics != nil) {
            if (phaseElapsed >= 5.0) {
              [self finishDiagnosticsTestWithSuccess:NO];
            }
            return;
          }
          NSDictionary *manifest =
              [self diagnosticsManifestAtURL:_diagnosticsLastBundleURL];
          const BOOL passed =
              _diagnosticsLastFinalizeSucceeded &&
              [[self lastAccessibilityAnnouncementForTest]
                  isEqualToString:
                      @"Diagnostics stopped at the capture limit. Saved and "
                      @"shown in Finder."] &&
              [self diagnosticsBundleIsCompleteAtURL:_diagnosticsLastBundleURL
                                      expectedStatus:@"stopped-at-limit"] &&
              [manifest[@"limit"] isEqualToString:@"duration"];
          [self finishDiagnosticsTestWithSuccess:passed];
          _diagnosticsTestPhase = 2U;
        } else if (phaseElapsed >= 5.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeWriteFailure: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        [self toggleDiagnostics:nil];
        if (!_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (_diagnosticsActive && phaseElapsed >= 0.25) {
          [_diagnostics failNextWriteForTesting];
          _diagnosticsTestPhase = 2U;
          _diagnosticsTestPhaseStartNS = now;
        }
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        if (!_diagnosticsActive) {
          /* Wait for the dispatched write-failure finalize to present its
             alert before asserting the alert and interrupted bundle. */
          if (_diagnostics != nil) {
            if (phaseElapsed >= 5.0) {
              [self finishDiagnosticsTestWithSuccess:NO];
            }
            return;
          }
          const BOOL passed =
              _diagnosticsTestSawAlert && _errorAlert != nil &&
              [_errorAlert.messageText isEqualToString:@"Diagnostics stopped"] &&
              [self diagnosticsBundleIsInterruptedAtURL:
                        _diagnosticsLastBundleURL];
          [self finishDiagnosticsTestWithSuccess:passed];
          _diagnosticsTestPhase = 3U;
        } else if (phaseElapsed >= 5.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeReportWriteFailure: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        [self toggleDiagnostics:nil];
        if (!_diagnosticsActive || _diagnostics == nil) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        /* Wait for at least one recorded event (or a short first-checkpoint
           grace) so the interrupted bundle has a readable sidecar. */
        NSUInteger recordedEvents = 0U;
        @synchronized(self) {
          recordedEvents = _diagnosticsEventSequence;
        }
        if (recordedEvents == 0U && phaseElapsed < 0.5) {
          return;
        }
        if (!_diagnosticsActive || _diagnostics == nil) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* Inject a report-write failure immediately before stopping: the
           finalize must abandon the capture as interrupted evidence. */
        [_diagnostics setReportWriteFailureForTesting:YES];
        [self toggleDiagnostics:nil];
        _diagnosticsTestPhase = 2U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        if (_diagnosticsActive || _diagnostics != nil) {
          if (phaseElapsed >= 5.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        NSURL *bundleURL = _diagnosticsLastBundleURL;
        NSFileManager *manager = [NSFileManager defaultManager];
        const BOOL reportPairAbsent =
            bundleURL != nil &&
            ![manager
                fileExistsAtPath:[bundleURL.path
                                     stringByAppendingPathComponent:
                                         @"report.json"]] &&
            ![manager
                fileExistsAtPath:[bundleURL.path
                                     stringByAppendingPathComponent:
                                         @"report.txt"]];
        const BOOL passed =
            !_diagnosticsLastFinalizeSucceeded && _diagnosticsTestSawAlert &&
            _errorAlert != nil &&
            [_errorAlert.messageText isEqualToString:@"Diagnostics stopped"] &&
            [self diagnosticsBundleIsInterruptedAtURL:bundleURL] &&
            reportPairAbsent;
        [self finishDiagnosticsTestWithSuccess:passed];
        _diagnosticsTestPhase = 3U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeStartFailure: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        [LFHostDiagnostics
            setDiagnosticsRootURLForTesting:
                [NSURL fileURLWithPath:
                           @"/dev/null/libfuturo-diagnostics-invalid"]];
        [self toggleDiagnostics:nil];
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (_errorAlert != nil) {
          const BOOL passed =
              [_errorAlert.messageText
                  isEqualToString:@"Could not start diagnostics"] &&
              [_errorAlert.informativeText
                  isEqualToString:
                      @"The player could not create the diagnostics folder in "
                      @"Application Support. Check that your home folder is "
                      @"writable and try again."] &&
              _errorAlert.buttons.count == 1U &&
              [_errorAlert.buttons.firstObject.title
                  isEqualToString:@"Dismiss Error"] &&
              !_diagnosticsActive && _diagnostics == nil &&
              _diagnosticsLastBundleURL == nil &&
              [[self diagnosticsMenuTitleForTest]
                  isEqualToString:@"Start Diagnostics"] &&
              ![[self diagnosticsFooterAccessibilityLabelForTest]
                  containsString:@"Diagnostics: Recording"];
          [self finishDiagnosticsTestWithSuccess:passed];
          _diagnosticsTestPhase = 2U;
        } else if (phaseElapsed >= 3.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeInterrupt: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        [self toggleDiagnostics:nil];
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        NSUInteger events = 0U;
        @synchronized(self) {
          events = _diagnosticsEventSequence;
        }
        if (events >= 5U || phaseElapsed >= 30.0) {
          NSString *bundlePath =
              _diagnostics.bundleURL.path != nil ? _diagnostics.bundleURL.path
                                                 : @"";
          lf_append_test_progress([NSString
              stringWithFormat:
                  @"diagnostics-test: mode=interrupt events=%lu bundle=%@\n",
                  (unsigned long)events, bundlePath]);
          _exit(events > 0U ? EXIT_SUCCESS : EXIT_FAILURE);
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeQuitFinalize: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        [self toggleDiagnostics:nil];
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        NSUInteger events = 0U;
        @synchronized(self) {
          events = _diagnosticsEventSequence;
        }
        if (events >= 5U || phaseElapsed >= 30.0) {
          _diagnosticsTestPhase = 2U;
          [_diagnosticsTestTimer invalidate];
          _diagnosticsTestTimer = nil;
          lf_append_test_progress(
              @"diagnostics-test: mode=quit-finalize terminate=requested\n");
          [NSApp terminate:nil];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeOpenWhileRecording: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        [self toggleDiagnostics:nil];
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        NSUInteger events = 0U;
        @synchronized(self) {
          events = _diagnosticsEventSequence;
        }
        if (events >= 5U || phaseElapsed >= 30.0) {
          _diagnosticsTestFirstBundleURL = _diagnostics.bundleURL;
          [self beginOpenContentAtPath:self.contentPath];
          _diagnosticsTestPhase = 2U;
          _diagnosticsTestPhaseStartNS = now;
        }
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        if (![self diagnosticsBundleIsCompleteAtURL:
                           _diagnosticsTestFirstBundleURL
                                    expectedStatus:@"complete"]) {
          if (phaseElapsed >= 15.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        if ([self canStartDiagnostics]) {
          [self toggleDiagnostics:nil];
          _diagnosticsTestPhase = 3U;
          _diagnosticsTestPhaseStartNS = now;
        } else if (phaseElapsed >= 8.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      if (_diagnosticsTestPhase == 3U) {
        NSUInteger events = 0U;
        @synchronized(self) {
          events = _diagnosticsEventSequence;
        }
        if (events >= 5U || phaseElapsed >= 30.0) {
          [self toggleDiagnostics:nil];
          _diagnosticsTestPhase = 4U;
          _diagnosticsTestPhaseStartNS = now;
        }
        return;
      }
      if (_diagnosticsTestPhase == 4U) {
        const BOOL firstComplete =
            [self diagnosticsBundleIsCompleteAtURL:
                      _diagnosticsTestFirstBundleURL
                                  expectedStatus:@"complete"];
        const BOOL secondComplete =
            _diagnosticsLastBundleURL != nil &&
            ![_diagnosticsLastBundleURL isEqual:_diagnosticsTestFirstBundleURL] &&
            [self diagnosticsBundleIsCompleteAtURL:_diagnosticsLastBundleURL
                                    expectedStatus:@"complete"];
        if (firstComplete && secondComplete) {
          [self finishDiagnosticsTestWithSuccess:YES];
          _diagnosticsTestPhase = 5U;
        } else if (phaseElapsed >= 3.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeCloseFinalize: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        [self toggleDiagnostics:nil];
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        NSUInteger events = 0U;
        @synchronized(self) {
          events = _diagnosticsEventSequence;
        }
        if (events >= 5U || phaseElapsed >= 30.0) {
          _diagnosticsTestPhase = 2U;
          _diagnosticsTestPhaseStartNS = now;
          lf_append_test_progress(
              @"diagnostics-test: mode=close-finalize close=requested\n");
          /* Close the window through the ordinary AppKit path (not
             NSApp terminate:) so applicationShouldTerminate: runs with
             _closeReady already set and must still finalize the capture. */
          [_window performClose:nil];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeRevealFailure: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          return;
        }
        [self setDiagnosticsRevealFailureForTesting:YES];
        [self toggleDiagnostics:nil];
        if (!_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        NSUInteger events = 0U;
        @synchronized(self) {
          events = _diagnosticsEventSequence;
        }
        if (events >= 5U || phaseElapsed >= 30.0) {
          /* User stop finalizes a complete bundle and then forces the reveal
             failure: the saved-but-not-revealed alert must be presented. */
          [self toggleDiagnostics:nil];
          _diagnosticsTestPhase = 2U;
          _diagnosticsTestPhaseStartNS = now;
        }
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        if ([self diagnosticsErrorAlertIsPresentedForTest]) {
          const BOOL passed =
              !_diagnosticsActive && _diagnosticsLastFinalizeSucceeded &&
              [[self diagnosticsMenuTitleForTest]
                  isEqualToString:@"Start Diagnostics"] &&
              ![[self diagnosticsFooterAccessibilityLabelForTest]
                  containsString:@"Diagnostics: Recording"] &&
              [self diagnosticsBundleIsCompleteAtURL:_diagnosticsLastBundleURL
                                      expectedStatus:@"complete"] &&
              _diagnosticsTestRevealRecorded &&
              /* The reveal-failure alert is presented, not silently dropped. */
              [[self diagnosticsErrorAlertTitleForTest]
                  isEqualToString:@"Diagnostics saved"] &&
              [self diagnosticsErrorAlertButtonCountForTest] == 1U &&
              [[self diagnosticsErrorAlertButtonTitleForTest]
                  isEqualToString:@"Dismiss Error"];
          if (!passed) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          _diagnosticsTestFirstBundleURL = _diagnosticsLastBundleURL;
          [self dismissDiagnosticsErrorAlertForTesting];
          _diagnosticsTestPhase = 3U;
          _diagnosticsTestPhaseStartNS = now;
          return;
        }
        if (phaseElapsed >= 5.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      if (_diagnosticsTestPhase == 3U) {
        if ([self diagnosticsErrorAlertIsPresentedForTest] ||
            [self hasPendingDiagnosticsAlertForTest]) {
          if (phaseElapsed >= 15.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        if (![self canStartDiagnostics]) {
          if (phaseElapsed >= 15.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        /* Second capture: force a write failure while the reveal also fails so
           the write-failure alert is presented first and the reveal-failure
           alert is queued rather than dropped. */
        [self setDiagnosticsRevealFailureForTesting:YES];
        [self toggleDiagnostics:nil];
        if (!_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 4U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 4U) {
        if (_diagnosticsActive && phaseElapsed >= 0.25) {
          [_diagnostics failNextWriteForTesting];
          _diagnosticsTestPhase = 5U;
          _diagnosticsTestPhaseStartNS = now;
        }
        return;
      }
      if (_diagnosticsTestPhase == 5U) {
        if ([self diagnosticsErrorAlertIsPresentedForTest]) {
          const BOOL firstAlertPassed =
              [[self diagnosticsErrorAlertTitleForTest]
                  isEqualToString:@"Diagnostics stopped"] &&
              [self diagnosticsErrorAlertButtonCountForTest] == 1U &&
              [[self diagnosticsErrorAlertButtonTitleForTest]
                  isEqualToString:@"Dismiss Error"] &&
              /* The reveal-failure alert is queued behind the current sheet. */
              [self hasPendingDiagnosticsAlertForTest];
          if (!firstAlertPassed) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          [self dismissDiagnosticsErrorAlertForTesting];
          _diagnosticsTestPhase = 6U;
          _diagnosticsTestPhaseStartNS = now;
          return;
        }
        if (!_diagnosticsActive && phaseElapsed >= 5.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      if (_diagnosticsTestPhase == 6U) {
        if ([self diagnosticsErrorAlertIsPresentedForTest]) {
          /* The queued reveal-failure alert is presented after the first sheet
             dismisses, with the same single Dismiss Error button. */
          const BOOL passed =
              [[self diagnosticsErrorAlertTitleForTest]
                  isEqualToString:@"Diagnostics saved"] &&
              [self diagnosticsErrorAlertButtonCountForTest] == 1U &&
              [[self diagnosticsErrorAlertButtonTitleForTest]
                  isEqualToString:@"Dismiss Error"] &&
              ![self hasPendingDiagnosticsAlertForTest] &&
              [self diagnosticsBundleIsInterruptedAtURL:
                        _diagnosticsLastBundleURL];
          [self finishDiagnosticsTestWithSuccess:passed];
          _diagnosticsTestPhase = 7U;
          return;
        }
        if (phaseElapsed >= 5.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeFailureContentRead:
    case LFHostTestDiagnosticsModeFailureProfileRejection:
    case LFHostTestDiagnosticsModeFailureSessionCreate: {
      if (_diagnosticsTestPhase == 0U) {
        NSURL *bundleURL = nil;
        @synchronized(self) {
          bundleURL = _lastOpenFailureBundleURL;
        }
        if (bundleURL == nil) {
          if (_errorAlert != nil || phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        NSString *expectedStage = nil;
        NSInteger expectedCode = 0;
        BOOL expectContent = NO;
        BOOL expectCoreStatus = NO;
        if (self.testDiagnosticsMode ==
            LFHostTestDiagnosticsModeFailureContentRead) {
          expectedStage = @"content-read";
          expectedCode = LFHostSessionErrorReader;
        } else if (self.testDiagnosticsMode ==
                   LFHostTestDiagnosticsModeFailureProfileRejection) {
          expectedStage = @"profile-rejection";
          expectedCode = LFHostSessionErrorLoad;
          expectContent = YES;
        } else {
          expectedStage = @"session-create";
          expectedCode = LFHostSessionErrorLoad;
          expectContent = YES;
          expectCoreStatus = YES;
        }
        NSDictionary *manifest = [self diagnosticsManifestAtURL:bundleURL];
        NSData *failureData = [NSData
            dataWithContentsOfURL:
                [bundleURL URLByAppendingPathComponent:@"failure.json"]];
        NSDictionary *failureDoc =
            failureData != nil
                ? [NSJSONSerialization JSONObjectWithData:failureData
                                                  options:0
                                                    error:NULL]
                : nil;
        NSDictionary *failureError =
            [failureDoc[@"error"] isKindOfClass:NSDictionary.class]
                ? failureDoc[@"error"]
                : nil;
        NSString *stage = failureDoc[@"stage"];
        const NSInteger code = [failureError[@"code"] integerValue];
        const BOOL hasContent = failureDoc[@"content"] != nil;
        const BOOL hasCoreStatus = failureError[@"core_status"] != nil;
        LFHostSession *session = nil;
        NSArray<NSString *> *eventTypes = nil;
        NSUInteger created = 0U;
        NSUInteger destroyed = 0U;
        @synchronized(self) {
          session = _session;
          eventTypes = _failureRecordedEventTypes;
          created = _testInstancesCreated - _testOpenCreateCountBefore;
          destroyed = _testInstancesDestroyed - _testOpenDestroyCountBefore;
        }
        const BOOL noInstanceEvent =
            ![eventTypes containsObject:@"instance-created"];
        BOOL passed = [manifest[@"kind"] isEqualToString:@"failure"] &&
                      [stage isEqualToString:expectedStage] &&
                      code == expectedCode && hasContent == expectContent &&
                      hasCoreStatus == expectCoreStatus && session != nil &&
                      !session.isOpened;
        if (self.testDiagnosticsMode ==
            LFHostTestDiagnosticsModeFailureSessionCreate) {
          /* Session-create creates a core and then destroys it; the counters
             record the observable cleanup (no instance-destroyed ring event). */
          passed = passed && created == 1U && destroyed == 1U;
        } else {
          passed = passed && noInstanceEvent;
        }
        if (passed) {
          passed = _errorAlert != nil && _errorAlert.buttons.count == 2U &&
                   [_errorAlert.buttons[0].title
                       isEqualToString:@"Dismiss Error"] &&
                   [_errorAlert.buttons[1].title
                       isEqualToString:@"Show Diagnostics"];
        }
        if (!passed) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* Exercise the real Show Diagnostics action; its sheet completion
           records the reveal through the injected recorder. */
        [_errorAlert.buttons[1] performClick:nil];
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (_diagnosticsTestRevealRecorded) {
          [self finishDiagnosticsTestWithSuccess:YES];
          _diagnosticsTestPhase = 2U;
        } else if (phaseElapsed >= 5.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeRecovery: {
      if (_diagnosticsTestPhase == 0U) {
        if (_incompleteEvidenceAlert == nil) {
          if (phaseElapsed >= 10.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        NSArray<NSButton *> *buttons = _incompleteEvidenceAlert.buttons;
        NSString *expectedBody =
            @"The player exited before finishing a diagnostics capture. This "
            @"folder contains incomplete in-app evidence that may help "
            @"diagnose the exit. It is not a crash report and does not capture "
            @"the crash itself.";
        const BOOL alertMatches =
            [_incompleteEvidenceAlert.messageText
                isEqualToString:@"Incomplete diagnostics evidence"] &&
            [_incompleteEvidenceAlert.informativeText
                isEqualToString:expectedBody] &&
            buttons.count == 2U &&
            [buttons[0].title isEqualToString:@"Show in Finder"] &&
            [buttons[1].title isEqualToString:@"Not Now"] &&
            /* The deferred initial picker has not started, so it cannot be
               suppressing the offer. */
            _openPanel == nil;
        if (!alertMatches) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestFirstBundleURL =
            _incompleteDiagnosticsBundleURLs.firstObject;
        [buttons[0] performClick:nil];
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (_diagnosticsTestRevealRecorded &&
            _diagnosticsTestRevealedPath.length > 0U) {
          NSString *expectedName =
              _diagnosticsTestFirstBundleURL.lastPathComponent;
          const BOOL matched =
              expectedName.length > 0U &&
              [_diagnosticsTestRevealedPath.lastPathComponent
                  isEqualToString:expectedName];
          [self finishDiagnosticsTestWithSuccess:matched];
          _diagnosticsTestPhase = 2U;
        } else if (phaseElapsed >= 5.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeRecoveryRepeat: {
      if (_diagnosticsTestPhase == 0U) {
        if (!_incompleteDiagnosticsDetectFinished) {
          if (phaseElapsed >= 8.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        const BOOL noAlert =
            _incompleteEvidenceAlert == nil &&
            !_incompleteDiagnosticsAlertPresented;
        const BOOL menuOk =
            [[self incompleteDiagnosticsMenuTitleForTest]
                isEqualToString:@"Inspect Incomplete Diagnostics"] &&
            [self incompleteDiagnosticsMenuValidatedForTest];
        const BOOL hasBundles =
            _incompleteDiagnosticsBundleURLs.count > 0U;
        const BOOL noReveal = !_diagnosticsTestRevealRecorded;
        [self finishDiagnosticsTestWithSuccess:
                  noAlert && menuOk && hasBundles && noReveal];
        _diagnosticsTestPhase = 1U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeRecoveryAbsentRoot: {
      if (_diagnosticsTestPhase == 0U) {
        if (!_incompleteDiagnosticsDetectFinished) {
          if (phaseElapsed >= 8.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        const BOOL noBundles =
            _incompleteDiagnosticsBundleURLs.count == 0U;
        const BOOL noAlert =
            _incompleteEvidenceAlert == nil &&
            !_incompleteDiagnosticsAlertPresented;
        [self finishDiagnosticsTestWithSuccess:noBundles && noAlert];
        _diagnosticsTestPhase = 1U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeCopyReport: {
      if (_diagnosticsTestPhase == 0U) {
        /* The copy action is disabled until a completed report exists. */
        if (_copyMenuItem == nil ||
            ![_copyMenuItem.title isEqualToString:@"Copy Support Report"] ||
            [self validateMenuItem:_copyMenuItem]) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* Invoking the disabled action is explicit and non-modal: it says there
           is nothing to copy and leaves the named pasteboard untouched. */
        NSPasteboard *probePasteboard =
            [NSPasteboard pasteboardWithName:self.testPasteboardName];
        NSString *pasteboardBefore =
            [probePasteboard stringForType:NSPasteboardTypeString];
        [self copySupportReport:nil];
        const BOOL noReportAnnounced =
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:
                    @"No support report is available to copy."];
        NSString *pasteboardAfter =
            [probePasteboard stringForType:NSPasteboardTypeString];
        const BOOL pasteboardUntouched =
            (pasteboardBefore == nil && pasteboardAfter == nil) ||
            [pasteboardBefore isEqualToString:pasteboardAfter];
        const BOOL noCopyOutput =
            self.testCopyOutputPath.length == 0U ||
            ![NSFileManager.defaultManager
                fileExistsAtPath:self.testCopyOutputPath];
        if (!noReportAnnounced || !pasteboardUntouched || !noCopyOutput) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        if (![self canStartDiagnostics]) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        [self toggleDiagnostics:nil];
        if (!_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* Stop in the same tick, before any playback observer callback, so the
           completed capture records zero events. */
        [self toggleDiagnostics:nil];
        if (_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        NSURL *bundleURL = nil;
        @synchronized(self) {
          bundleURL = _lastSupportReportBundleURL;
        }
        NSURL *reportJSONURL =
            [bundleURL URLByAppendingPathComponent:@"report.json"];
        NSURL *reportTextURL =
            [bundleURL URLByAppendingPathComponent:@"report.txt"];
        NSFileManager *manager = [NSFileManager defaultManager];
        BOOL passed =
            bundleURL != nil && _diagnosticsLastFinalizeSucceeded &&
            [manager fileExistsAtPath:reportJSONURL.path] &&
            [manager fileExistsAtPath:reportTextURL.path];
        NSData *reportData =
            passed ? [NSData dataWithContentsOfURL:reportJSONURL] : nil;
        NSDictionary *report =
            reportData != nil
                ? [NSJSONSerialization JSONObjectWithData:reportData
                                                  options:0
                                                    error:NULL]
                : nil;
        NSArray *events =
            [report[@"events"] isKindOfClass:NSArray.class]
                ? report[@"events"]
                : nil;
        NSDictionary *timing =
            [report[@"timing"] isKindOfClass:NSDictionary.class]
                ? report[@"timing"]
                : nil;
        passed = passed && events != nil && events.count == 0U;
        for (NSString *metricKey in
             @[ @"frame_interval", @"advance_duration",
                @"render_latency", @"input_to_sample_delay" ]) {
          NSDictionary *metric =
              [timing[metricKey] isKindOfClass:NSDictionary.class]
                  ? timing[metricKey]
                  : nil;
          passed = passed && metric != nil &&
                   [metric[@"sample_count"] integerValue] == 0;
        }
        passed = passed && [self validateMenuItem:_copyMenuItem];
        /* The copy confirmation has not been posted before the action runs. */
        passed = passed &&
                 ![[self lastAccessibilityAnnouncementForTest]
                     isEqualToString:
                         @"Support report copied to the clipboard."];
        if (!passed) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        [self copySupportReport:nil];
        const BOOL announcementMatches =
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:
                    @"Support report copied to the clipboard."];
        const BOOL outputWritten =
            self.testCopyOutputPath.length > 0U &&
            [manager fileExistsAtPath:self.testCopyOutputPath];
        if (!(announcementMatches && outputWritten)) {
          lf_append_test_progress([NSString
              stringWithFormat:
                  @"diagnostics-test: copy-result announced=%d output=%d\n",
                  announcementMatches, outputWritten]);
        }
        [self finishDiagnosticsTestWithSuccess:announcementMatches &&
                                               outputWritten];
        _diagnosticsTestPhase = 2U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeCopyReportFailure: {
      if (_diagnosticsTestPhase == 0U) {
        NSURL *failureBundleURL = nil;
        @synchronized(self) {
          failureBundleURL = _lastOpenFailureBundleURL;
        }
        if (failureBundleURL == nil || _errorAlert == nil) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        /* The failure alert is unchanged and gains no copy control. */
        const BOOL alertShapeUnchanged =
            _errorAlert.buttons.count == 2U &&
            ![_errorAlert.buttons[0].title
                isEqualToString:@"Copy Support Report"] &&
            ![_errorAlert.buttons[1].title
                isEqualToString:@"Copy Support Report"];
        NSURL *copySourceURL = nil;
        @synchronized(self) {
          copySourceURL = _lastSupportReportBundleURL;
        }
        NSURL *reportJSONURL =
            [failureBundleURL URLByAppendingPathComponent:@"report.json"];
        NSURL *reportTextURL =
            [failureBundleURL URLByAppendingPathComponent:@"report.txt"];
        NSFileManager *manager = [NSFileManager defaultManager];
        const BOOL passed =
            alertShapeUnchanged && copySourceURL != nil &&
            [copySourceURL.path isEqualToString:failureBundleURL.path] &&
            [manager fileExistsAtPath:reportJSONURL.path] &&
            [manager fileExistsAtPath:reportTextURL.path] &&
            [self validateMenuItem:_copyMenuItem];
        if (!passed) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        [self copySupportReport:nil];
        const BOOL announcementMatches =
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:
                    @"Support report copied to the clipboard."];
        const BOOL outputWritten =
            self.testCopyOutputPath.length > 0U &&
            [manager fileExistsAtPath:self.testCopyOutputPath];
        [self finishDiagnosticsTestWithSuccess:announcementMatches &&
                                               outputWritten];
        _diagnosticsTestPhase = 1U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeSaveReportNew: {
      if (_diagnosticsTestPhase == 0U) {
        if (!_diagnosticsTestSaveDisabledChecked) {
          _diagnosticsTestSaveDisabledChecked = YES;
          /* Before any report exists, Save is disabled and an invocation says
             so at medium priority without touching the filesystem. */
          if ([self validateMenuItem:_saveMenuItem]) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          [self saveSupportReport:nil];
          if (_savePanel != nil || _errorAlert != nil ||
              ![[self lastAccessibilityAnnouncementForTest]
                  isEqualToString:
                      @"No support report is available to save."] ||
              [self lastAccessibilityAnnouncementPriorityForTest] !=
                  NSAccessibilityPriorityMedium) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          if (self.testSavePath.length > 0U &&
              [NSFileManager.defaultManager
                  fileExistsAtPath:self.testSavePath]) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
        }
        NSURL *bundleURL = nil;
        @synchronized(self) {
          bundleURL = _lastSupportReportBundleURL;
        }
        if (bundleURL == nil) {
          if (![self canStartDiagnostics]) {
            if (phaseElapsed >= 12.0) {
              [self finishDiagnosticsTestWithSuccess:NO];
            }
            return;
          }
          [self toggleDiagnostics:nil];
          if (!_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          /* Stop in the same tick so the completed capture records zero
             events. */
          [self toggleDiagnostics:nil];
          if (_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          _diagnosticsTestPhase = 1U;
          _diagnosticsTestPhaseStartNS = now;
          return;
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        /* Save stays available for the earlier completed report while a new
           capture records; it does not depend on the recording state. */
        if (!_diagnosticsActive) {
          if (![self canStartDiagnostics]) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          [self toggleDiagnostics:nil];
          if (!_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
        }
        const BOOL enabledWhileRecording =
            [self supportReportPairIsReadable] &&
            [self validateMenuItem:_saveMenuItem];
        [self toggleDiagnostics:nil];
        const BOOL stopped = !_diagnosticsActive;
        if (!enabledWhileRecording || !stopped) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 2U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        if (![self supportReportPairIsReadable] ||
            ![self validateMenuItem:_saveMenuItem]) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestAnnouncementBaseline =
            [self accessibilityAnnouncementCountForTest];
        [self saveSupportReport:nil];
        if (_savePanel == nil) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* A second invocation while the panel is pending is ignored. */
        [self saveSupportReport:nil];
        _diagnosticsTestPhase = 3U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 3U) {
        if (_savePanel != nil) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        NSString *expectedName =
            [[NSURL fileURLWithPath:self.testSavePath isDirectory:YES]
                lastPathComponent];
        NSString *expectedAnnouncement = [NSString
            stringWithFormat:@"Saved report.txt and report.json in %@.",
                             expectedName];
        NSFileManager *manager = [NSFileManager defaultManager];
        NSArray<NSString *> *entries =
            [manager contentsOfDirectoryAtPath:self.testSavePath error:NULL];
        NSSet<NSString *> *entrySet =
            entries != nil ? [NSSet setWithArray:entries] : nil;
        const BOOL passed =
            [self savePanelPresentationCountForTest] == 1U &&
            [self accessibilityAnnouncementCountForTest] ==
                _diagnosticsTestAnnouncementBaseline + 1U &&
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:expectedAnnouncement] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium &&
            _errorAlert == nil &&
            [[self defaultSaveParentDirectory].path
                isEqualToString:
                    [self.testSavePath stringByDeletingLastPathComponent]] &&
            [entrySet isEqualToSet:
                          [NSSet setWithArray:@[
                            @"report.txt", @"report.json"
                          ]]];
        [self finishDiagnosticsTestWithSuccess:passed];
        _diagnosticsTestPhase = 4U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeSaveReportExisting: {
      if (_diagnosticsTestPhase == 0U) {
        NSURL *bundleURL = nil;
        @synchronized(self) {
          bundleURL = _lastSupportReportBundleURL;
        }
        if (bundleURL == nil) {
          if (![self canStartDiagnostics]) {
            if (phaseElapsed >= 12.0) {
              [self finishDiagnosticsTestWithSuccess:NO];
            }
            return;
          }
          [self toggleDiagnostics:nil];
          if (!_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          [self toggleDiagnostics:nil];
          if (_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (![self supportReportPairIsReadable] ||
            ![self validateMenuItem:_saveMenuItem]) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestAnnouncementBaseline =
            [self accessibilityAnnouncementCountForTest];
        [self saveSupportReport:nil];
        if (_savePanel == nil) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 2U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        if (_savePanel != nil) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        NSString *expectedName =
            [[NSURL fileURLWithPath:self.testSavePath isDirectory:YES]
                lastPathComponent];
        NSString *expectedAnnouncement = [NSString
            stringWithFormat:@"Saved report.txt and report.json in %@.",
                             expectedName];
        const BOOL passed =
            [self accessibilityAnnouncementCountForTest] ==
                _diagnosticsTestAnnouncementBaseline + 1U &&
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:expectedAnnouncement] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium &&
            _errorAlert == nil;
        [self finishDiagnosticsTestWithSuccess:passed];
        _diagnosticsTestPhase = 3U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeSaveCancel: {
      if (_diagnosticsTestPhase == 0U) {
        NSURL *bundleURL = nil;
        @synchronized(self) {
          bundleURL = _lastSupportReportBundleURL;
        }
        if (bundleURL == nil) {
          if (![self canStartDiagnostics]) {
            if (phaseElapsed >= 12.0) {
              [self finishDiagnosticsTestWithSuccess:NO];
            }
            return;
          }
          [self toggleDiagnostics:nil];
          if (!_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          [self toggleDiagnostics:nil];
          if (_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (![self supportReportPairIsReadable]) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestAnnouncementBaseline =
            [self accessibilityAnnouncementCountForTest];
        [self saveSupportReport:nil];
        if (_savePanel == nil) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 2U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        if (_savePanel != nil) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        /* Cancel writes nothing, creates no destination, and posts no
           announcement. */
        const BOOL passed =
            [self accessibilityAnnouncementCountForTest] ==
                _diagnosticsTestAnnouncementBaseline &&
            _errorAlert == nil &&
            (self.testSavePath.length == 0U ||
             ![[NSFileManager defaultManager]
                 fileExistsAtPath:self.testSavePath]);
        [self finishDiagnosticsTestWithSuccess:passed];
        _diagnosticsTestPhase = 3U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeSaveFailure: {
      if (_diagnosticsTestPhase == 0U) {
        NSURL *bundleURL = nil;
        @synchronized(self) {
          bundleURL = _lastSupportReportBundleURL;
        }
        if (bundleURL == nil) {
          if (![self canStartDiagnostics]) {
            if (phaseElapsed >= 12.0) {
              [self finishDiagnosticsTestWithSuccess:NO];
            }
            return;
          }
          [self toggleDiagnostics:nil];
          if (!_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          [self toggleDiagnostics:nil];
          if (_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (![self supportReportPairIsReadable]) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestAnnouncementBaseline =
            [self accessibilityAnnouncementCountForTest];
        [self saveSupportReport:nil];
        if (_savePanel == nil) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 2U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        if (_savePanel != nil) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        const BOOL passed =
            [self accessibilityAnnouncementCountForTest] ==
                _diagnosticsTestAnnouncementBaseline + 1U &&
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:@"The support report could not be saved. "
                                @"Choose another folder and try again."] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium &&
            _errorAlert == nil;
        [self finishDiagnosticsTestWithSuccess:passed];
        _diagnosticsTestPhase = 3U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeRetentionPrune: {
      if (_diagnosticsTestPhase == 0U) {
        if (!_incompleteDiagnosticsDetectFinished) {
          if (phaseElapsed >= 8.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        if (_incompleteDiagnosticsBundleURLs.count == 0U ||
            ![self canStartDiagnostics]) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        /* The real Inspect action must populate the protected URL and fire the
           reveal recorder, so a wiring regression fails instead of passing. */
        NSURL *expectedInspected = _incompleteDiagnosticsBundleURLs.firstObject;
        _diagnosticsTestRevealRecorded = NO;
        _diagnosticsTestRevealedPath = nil;
        [self inspectIncompleteDiagnostics:nil];
        const BOOL wiring =
            _inspectedDiagnosticsBundleURL != nil &&
            [[_inspectedDiagnosticsBundleURL.path stringByStandardizingPath]
                isEqualToString:
                    [expectedInspected.path stringByStandardizingPath]] &&
            _diagnosticsTestRevealRecorded &&
            [_diagnosticsTestRevealedPath
                isEqualToString:expectedInspected.path];
        if (!wiring || self.testInspectedBundlePath.length == 0U) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        NSURL *protectedURL =
            [NSURL fileURLWithPath:self.testInspectedBundlePath
                       isDirectory:YES];
        _inspectedDiagnosticsBundleURL = protectedURL;
        NSURL *rootURL = [self diagnosticsRootURLForScanning];
        /* Negative path: when the replacement writer cannot initialize, older
           evidence must not be pruned. Force the init failure through the
           diagnostics root override; the app-visible root is untouched. */
        const NSUInteger countBeforeFailedStart =
            [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL].count;
        [LFHostDiagnostics
            setDiagnosticsRootURLForTesting:
                [NSURL fileURLWithPath:
                           @"/dev/null/libfuturo-diagnostics-invalid"]];
        _testSuppressDiagnosticsAlerts = YES;
        [self toggleDiagnostics:nil];
        const BOOL failedStart = !_diagnosticsActive && _diagnostics == nil;
        _testSuppressDiagnosticsAlerts = NO;
        [LFHostDiagnostics
            setDiagnosticsRootURLForTesting:
                [NSURL fileURLWithPath:self.testDiagnosticsRootPath
                           isDirectory:YES]];
        const NSUInteger countAfterFailedStart =
            [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL].count;
        if (!failedStart || countAfterFailedStart != countBeforeFailedStart) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* Start and immediately stop in one tick so the capture records no
           events; the prune happens at capture start. */
        [self toggleDiagnostics:nil];
        if (!_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        [self toggleDiagnostics:nil];
        if (_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        const NSUInteger bundleCount =
            [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL].count;
        const BOOL protectedExists = [[NSFileManager defaultManager]
            fileExistsAtPath:protectedURL.path];
        const BOOL passed =
            _testPruneRecorded && _testPruneAnnouncementDelta == 0U &&
            !_testPruneFooterChanged && protectedExists &&
            bundleCount == 10U;
        [self finishDiagnosticsTestWithSuccess:passed];
        _diagnosticsTestPhase = 1U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeRetentionPruneFailure: {
      if (_diagnosticsTestPhase == 0U) {
        NSURL *failureBundleURL = nil;
        @synchronized(self) {
          failureBundleURL = _lastOpenFailureBundleURL;
        }
        if (failureBundleURL == nil || _errorAlert == nil) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        if (self.testInspectedBundlePath.length == 0U) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        NSURL *protectedURL =
            [NSURL fileURLWithPath:self.testInspectedBundlePath
                       isDirectory:YES];
        NSURL *rootURL = [self diagnosticsRootURLForScanning];
        const NSUInteger bundleCount =
            [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL].count;
        const BOOL protectedExists = [[NSFileManager defaultManager]
            fileExistsAtPath:protectedURL.path];
        const BOOL passed =
            _testPruneRecorded && _testPruneAnnouncementDelta == 0U &&
            !_testPruneFooterChanged && protectedExists &&
            bundleCount == 10U;
        [self finishDiagnosticsTestWithSuccess:passed];
        _diagnosticsTestPhase = 1U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeDeleteAll: {
      if (_diagnosticsTestPhase == 0U) {
        if (![self canStartDiagnostics]) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        NSURL *rootURL = [self diagnosticsRootURLForScanning];
        NSArray<NSURL *> *bundles =
            rootURL != nil
                ? [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL]
                : @[];
        if (bundles.count == 0U) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        if (![_deleteAllMenuItem.title
                isEqualToString:@"Delete All Local Diagnostics…"] ||
            ![self validateMenuItem:_deleteAllMenuItem]) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        NSUInteger incomplete = 0U;
        unsigned long long bytes = 0U;
        for (NSURL *bundleURL in bundles) {
          bytes += [LFHostDiagnosticsStore
              regularFileByteTotalUnderBundleURLForTesting:bundleURL];
          if (![LFHostDiagnosticsStore bundleURLIsFinalized:bundleURL]) {
            ++incomplete;
          }
        }
        NSDictionary<NSString *, id> *expectedResult = @{
          @"removed" : @(bundles.count),
          @"failed" : @0,
          @"bytes" : @(bytes),
          @"incomplete_removed" : @(incomplete),
        };
        NSString *expectedAnnouncement =
            [self deleteResultAnnouncementForResult:expectedResult];
        const NSUInteger revealBefore = _testRevealRecorderCount;
        [self deleteAllLocalDiagnostics:nil];
        const BOOL armed =
            _deleteAllArmed &&
            [_deleteAllMenuItem.title
                isEqualToString:@"Delete All Local Diagnostics (Confirm)"] &&
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:
                    @"Delete All Local Diagnostics: choose it again to "
                    @"confirm."] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium &&
            [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL].count ==
                bundles.count;
        if (!armed) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        [self deleteAllLocalDiagnostics:nil];
        const BOOL rootGone = ![[NSFileManager defaultManager]
            fileExistsAtPath:rootURL.path];
        const BOOL announced =
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:expectedAnnouncement] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium;
        const BOOL disabled = ![self validateMenuItem:_deleteAllMenuItem];
        const BOOL cleared =
            _lastSupportReportBundleURL == nil &&
            _lastOpenFailureBundleURL == nil &&
            _diagnosticsLastBundleURL == nil &&
            _incompleteDiagnosticsBundleURLs.count == 0U &&
            _incompleteDiagnosticsOfferQueue.count == 0U &&
            _inspectedDiagnosticsBundleURL == nil;
        _testDeleteRevealDelta = _testRevealRecorderCount - revealBefore;
        if (!rootGone || !announced || !disabled || !cleared ||
            _testDeleteRevealDelta != 0U) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* The next capture must recreate the root normally. */
        [self toggleDiagnostics:nil];
        if (!_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (_diagnosticsActive) {
          [self toggleDiagnostics:nil];
          if (_diagnosticsActive) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          _diagnosticsTestPhase = 2U;
          _diagnosticsTestPhaseStartNS = now;
          return;
        }
        if (phaseElapsed >= 5.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        NSURL *rootURL = [self diagnosticsRootURLForScanning];
        const NSUInteger bundleCount =
            rootURL != nil
                ? [[LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL]
                      count]
                : 0U;
        if (!_diagnosticsActive && _diagnosticsLastFinalizeSucceeded &&
            bundleCount == 1U) {
          [self finishDiagnosticsTestWithSuccess:YES];
          _diagnosticsTestPhase = 3U;
          return;
        }
        if (phaseElapsed >= 8.0) {
          [self finishDiagnosticsTestWithSuccess:NO];
        }
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeDeleteAllPartial: {
      if (_diagnosticsTestPhase == 0U) {
        [LFHostDiagnosticsStore
            setDeleteFailureBundleNamesForTesting:
                self.testDeleteFailureBundleName.length > 0U
                    ? [NSSet setWithObject:self.testDeleteFailureBundleName]
                    : nil];
        if (![self canStartDiagnostics]) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        NSURL *rootURL = [self diagnosticsRootURLForScanning];
        NSArray<NSURL *> *bundles =
            rootURL != nil
                ? [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL]
                : @[];
        if (bundles.count < 2U || self.testDeleteFailureBundleName.length == 0U) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* The arm survives a menu reopen but drops on Copy, Save, and Inspect
           invocation; re-arm before each check. */
        [self deleteAllLocalDiagnostics:nil];
        const BOOL armedForCopy = _deleteAllArmed;
        [self copySupportReport:nil];
        const BOOL droppedByCopy = !_deleteAllArmed;
        [self deleteAllLocalDiagnostics:nil];
        const BOOL armedForSave = _deleteAllArmed;
        [self saveSupportReport:nil];
        const BOOL droppedBySave = !_deleteAllArmed;
        [self deleteAllLocalDiagnostics:nil];
        const BOOL armedForInspect = _deleteAllArmed;
        [self inspectIncompleteDiagnostics:nil];
        const BOOL droppedByInspect = !_deleteAllArmed;
        if (!armedForCopy || !droppedByCopy || !armedForSave ||
            !droppedBySave || !armedForInspect || !droppedByInspect) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        unsigned long long removedBytes = 0U;
        for (NSURL *bundleURL in bundles) {
          if (![bundleURL.lastPathComponent
                  isEqualToString:self.testDeleteFailureBundleName]) {
            removedBytes += [LFHostDiagnosticsStore
                regularFileByteTotalUnderBundleURLForTesting:bundleURL];
          }
        }
        NSDictionary<NSString *, id> *expectedPartial = @{
          @"removed" : @1,
          @"failed" : @1,
          @"bytes" : @(removedBytes),
          @"incomplete_removed" : @0,
        };
        NSString *expectedAnnouncement =
            [self deleteResultAnnouncementForResult:expectedPartial];
        [self deleteAllLocalDiagnostics:nil];
        [self deleteAllLocalDiagnostics:nil];
        const BOOL partialAnnounced =
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:expectedAnnouncement] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium;
        NSString *failedPath = [rootURL.path
            stringByAppendingPathComponent:self.testDeleteFailureBundleName];
        NSFileManager *manager = [NSFileManager defaultManager];
        const BOOL failedExists = [manager fileExistsAtPath:failedPath];
        const BOOL rootExists = [manager fileExistsAtPath:rootURL.path];
        /* A partial delete must not clear the inspected bundle protection while
           the surviving bundle remains on disk. */
        const BOOL inspectedPreserved =
            _inspectedDiagnosticsBundleURL != nil &&
            [[_inspectedDiagnosticsBundleURL.path stringByStandardizingPath]
                isEqualToString:[failedPath stringByStandardizingPath]];
        const BOOL idleAndEnabled =
            !_deleteAllArmed &&
            [_deleteAllMenuItem.title
                isEqualToString:@"Delete All Local Diagnostics…"] &&
            [self validateMenuItem:_deleteAllMenuItem];
        if (!partialAnnounced || !failedExists || !rootExists ||
            !inspectedPreserved || !idleAndEnabled) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* Active capture: the copy is exact and nothing is deleted. */
        [self toggleDiagnostics:nil];
        if (!_diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        const NSUInteger countDuringCapture =
            [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL].count;
        [self deleteAllLocalDiagnostics:nil];
        const BOOL activeCopy =
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:
                    @"Stop diagnostics before deleting local diagnostics."] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium;
        const BOOL countUnchanged =
            [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL].count ==
            countDuringCapture;
        [self toggleDiagnostics:nil];
        if (!activeCopy || !countUnchanged || _diagnosticsActive) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        NSURL *rootURL = [self diagnosticsRootURLForScanning];
        NSArray<NSURL *> *remaining =
            rootURL != nil
                ? [LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL]
                : @[];
        if (remaining.count == 0U) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* Arm, then empty the root between the arm and confirm so the race copy
           is exercised. The bundles are stashed outside the root and restored
           afterward so the journey still observes the failed bundle. */
        [self deleteAllLocalDiagnostics:nil];
        if (!_deleteAllArmed) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        NSFileManager *manager = [NSFileManager defaultManager];
        NSString *stash = [NSTemporaryDirectory()
            stringByAppendingPathComponent:
                [NSString stringWithFormat:@"lf-delete-stash-%@",
                                           NSUUID.UUID.UUIDString]];
        if (![manager createDirectoryAtPath:stash
                withIntermediateDirectories:YES
                                 attributes:@{
                                   NSFilePosixPermissions : @0700
                                 }
                                      error:NULL]) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        NSMutableArray<NSString *> *movedNames = [NSMutableArray array];
        for (NSURL *bundleURL in remaining) {
          NSString *destination = [stash
              stringByAppendingPathComponent:bundleURL.lastPathComponent];
          if (![manager moveItemAtPath:bundleURL.path
                                toPath:destination
                                 error:NULL]) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
          [movedNames addObject:bundleURL.lastPathComponent];
        }
        if ([LFHostDiagnosticsStore bundleURLsUnderRootURL:rootURL].count !=
            0U) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        [self deleteAllLocalDiagnostics:nil];
        const BOOL raceCopy =
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:
                    @"No local diagnostics were found to delete."] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium &&
            !_deleteAllArmed;
        if (!raceCopy) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* The root still exists but is empty: the idle invocation copy. */
        [self deleteAllLocalDiagnostics:nil];
        const BOOL idleCopy =
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:
                    @"No local diagnostics are available to delete."] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium;
        if (!idleCopy) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        for (NSString *name in movedNames) {
          NSString *source = [stash stringByAppendingPathComponent:name];
          NSString *destination =
              [rootURL.path stringByAppendingPathComponent:name];
          if (![manager moveItemAtPath:source
                                toPath:destination
                                 error:NULL]) {
            [self finishDiagnosticsTestWithSuccess:NO];
            return;
          }
        }
        (void)[manager removeItemAtPath:stash error:NULL];
        NSString *failedPath = [rootURL.path
            stringByAppendingPathComponent:self.testDeleteFailureBundleName];
        if (![manager fileExistsAtPath:failedPath]) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        [LFHostDiagnosticsStore setDeleteFailureBundleNamesForTesting:nil];
        [self finishDiagnosticsTestWithSuccess:YES];
        _diagnosticsTestPhase = 2U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeSaveFailureRecord: {
      if (_diagnosticsTestPhase == 0U) {
        NSURL *failureBundleURL = nil;
        @synchronized(self) {
          failureBundleURL = _lastOpenFailureBundleURL;
        }
        if (failureBundleURL == nil || _errorAlert == nil) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        if (![LFSupportReportExport
                reportPairIsReadableInBundleURL:failureBundleURL]) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        /* Dismiss the failure sheet before presenting the save panel; AppKit
           will not attach a second sheet while the error sheet is up. */
        [self dismissDiagnosticsErrorAlertForTesting];
        _diagnosticsTestPhase = 1U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 1U) {
        if (_errorAlert != nil) {
          if (phaseElapsed >= 5.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        NSURL *failureBundleURL = nil;
        @synchronized(self) {
          failureBundleURL = _lastOpenFailureBundleURL;
        }
        if (failureBundleURL == nil) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestAnnouncementBaseline =
            [self accessibilityAnnouncementCountForTest];
        [self saveSupportReport:nil];
        if (_savePanel == nil) {
          [self finishDiagnosticsTestWithSuccess:NO];
          return;
        }
        _diagnosticsTestPhase = 2U;
        _diagnosticsTestPhaseStartNS = now;
        return;
      }
      if (_diagnosticsTestPhase == 2U) {
        if (_savePanel != nil) {
          if (phaseElapsed >= 12.0) {
            [self finishDiagnosticsTestWithSuccess:NO];
          }
          return;
        }
        NSURL *failureBundleURL = nil;
        NSURL *sourceURL = nil;
        @synchronized(self) {
          failureBundleURL = _lastOpenFailureBundleURL;
          sourceURL = _lastSupportReportBundleURL;
        }
        NSString *folderName =
            [[NSURL fileURLWithPath:self.testSavePath isDirectory:YES]
                lastPathComponent];
        NSString *expectedAnnouncement = [NSString
            stringWithFormat:@"Saved report.txt and report.json in %@.",
                             folderName];
        const BOOL passed =
            [self accessibilityAnnouncementCountForTest] ==
                _diagnosticsTestAnnouncementBaseline + 1U &&
            [[self lastAccessibilityAnnouncementForTest]
                isEqualToString:expectedAnnouncement] &&
            [self lastAccessibilityAnnouncementPriorityForTest] ==
                NSAccessibilityPriorityMedium &&
            sourceURL != nil && failureBundleURL != nil &&
            [sourceURL.path isEqualToString:failureBundleURL.path];
        [self finishDiagnosticsTestWithSuccess:passed];
        _diagnosticsTestPhase = 3U;
        return;
      }
      return;
    }
    case LFHostTestDiagnosticsModeNone:
      return;
  }
}
#endif
- (void)configureTestPanelResponseQueue {
  _testPanelResponses = [NSMutableArray array];
  if (self.testCoreWaveAdmission) {
    [_testPanelResponses addObjectsFromArray:@[
      @{ @"response" : @(NSModalResponseCancel), @"url" : [NSNull null] },
      @{ @"response" : @(NSModalResponseOK),
         @"url" : [NSURL fileURLWithPath:self.testCoreWaveInvalidPath] },
      @{ @"response" : @(NSModalResponseOK),
         @"url" : [NSURL fileURLWithPath:self.testCoreWaveSMSPath] },
      @{ @"response" : @(NSModalResponseCancel), @"url" : [NSNull null] },
      @{ @"response" : @(NSModalResponseOK),
         @"url" : [NSURL fileURLWithPath:self.testCoreWaveGGPath] },
      @{ @"response" : @(NSModalResponseOK),
         @"url" : [NSURL fileURLWithPath:self.testCoreWaveGenesisPath] },
      @{ @"response" : @(NSModalResponseOK),
         @"url" : [NSURL fileURLWithPath:self.testCoreWaveGenesisPath] },
    ]];
    return;
  }
  if (self.testNESPlayback) {
    [_testPanelResponses addObject:@{
      @"response" : @(NSModalResponseOK),
      @"url" : [NSURL fileURLWithPath:self.testNESFixturePath],
    }];
    return;
  }
  if (self.testNESInteraction) {
    [_testPanelResponses addObject:@{
      @"response" : @(NSModalResponseCancel),
      @"url" : [NSNull null],
    }];
    [_testPanelResponses addObject:@{
      @"response" : @(NSModalResponseOK),
      @"url" : [NSURL fileURLWithPath:self.testNESFixturePath],
    }];
    [_testPanelResponses addObject:@{
      @"response" : @(NSModalResponseCancel),
      @"url" : [NSNull null],
    }];
    for (NSString *path in self.testFailurePaths) {
      [_testPanelResponses addObject:@{
        @"response" : @(NSModalResponseOK),
        @"url" : [NSURL fileURLWithPath:path],
      }];
    }
    [_testPanelResponses addObject:@{
      @"response" : @(NSModalResponseOK),
      @"url" : [NSURL fileURLWithPath:self.testNESFixturePath],
    }];
    return;
  }
  if (self.testProfilePlayer) {
    [_testPanelResponses addObjectsFromArray:@[
      @{
        @"response" : @(NSModalResponseOK),
        @"url" : [NSURL fileURLWithPath:self.testCGBOnlyPath],
      },
      @{
        @"response" : @(NSModalResponseOK),
        @"url" : [NSURL fileURLWithPath:self.testDMGPath],
      },
      @{
        @"response" : @(NSModalResponseCancel),
        @"url" : [NSNull null],
      },
      @{
        @"response" : @(NSModalResponseOK),
        @"url" : [NSURL fileURLWithPath:self.testRetryPath],
      },
      @{
        @"response" : @(NSModalResponseOK),
        @"url" : [NSURL fileURLWithPath:self.testDMGPath],
      },
    ]];
    return;
  }
  if (!self.testPanelFlow) {
    return;
  }
  [_testPanelResponses addObject:@{
    @"response" : @(NSModalResponseCancel),
    @"url" : [NSNull null],
  }];
  for (NSString *path in self.testFailurePaths) {
    [_testPanelResponses addObject:@{
      @"response" : @(NSModalResponseOK),
      @"url" : [NSURL fileURLWithPath:path],
    }];
  }
  [_testPanelResponses addObject:@{
    @"response" : @(NSModalResponseOK),
    @"url" : [NSURL fileURLWithPath:self.testRetryPath],
  }];
  [_testPanelResponses addObject:@{
    @"response" : @(NSModalResponseCancel),
    @"url" : [NSNull null],
  }];
}
- (void)provideTestPanelResponseForPanel:(NSOpenPanel *)panel {
  NSAssert([NSThread isMainThread], @"test picker responses run on AppKit");
  if (self.testCoreWaveAdmission) {
    NSMutableSet<NSString *> *extensions = [NSMutableSet set];
    for (UTType *type in panel.allowedContentTypes) {
      if (type.preferredFilenameExtension != nil) {
        [extensions addObject:type.preferredFilenameExtension.lowercaseString];
      }
    }
    const BOOL pickerReady = panel.canChooseFiles &&
        !panel.canChooseDirectories && !panel.allowsMultipleSelection &&
        [extensions containsObject:@"sms"] &&
        [extensions containsObject:@"gg"] &&
        [extensions containsObject:@"md"] &&
        [extensions containsObject:@"gen"] &&
        [extensions containsObject:@"bin"];
    if (!pickerReady) {
      _testFlowFailed = YES;
      [self failCoreWaveAdmission:@"picker-contract"];
      return;
    }
  }
  if (self.testProfilePlayer) {
    NSMutableSet<NSString *> *extensions = [NSMutableSet set];
    for (UTType *type in panel.allowedContentTypes) {
      if (type.preferredFilenameExtension != nil) {
        [extensions addObject:type.preferredFilenameExtension.lowercaseString];
      }
    }
    const BOOL pickerReady = panel.canChooseFiles &&
        !panel.canChooseDirectories && !panel.allowsMultipleSelection &&
        [extensions containsObject:@"a78"] &&
        [extensions containsObject:@"gb"] &&
        [extensions containsObject:@"gbc"];
    if (!pickerReady) {
      _testFlowFailed = YES;
      lf_append_test_progress(
          @"test-assertion-failed: picker-profile-types\n");
    }
  }
  if ((self.testNESPlayback || self.testNESInteraction) &&
      (!panel.canChooseFiles || panel.canChooseDirectories ||
       panel.allowsMultipleSelection ||
       ![panel.allowedContentTypes containsObject:
           [UTType typeWithFilenameExtension:@"nes"]])) {
    _testFlowFailed = YES;
    lf_append_test_progress(@"test-assertion-failed: picker-nes-type\n");
  }
  if (_testPanelResponses.count == 0U) {
    _testFlowFailed = YES;
    lf_append_test_progress(@"test-assertion-failed: panel-response-queue-empty\n");
    [self completeOpenPanel:panel
                   response:NSModalResponseCancel
                 selectedURL:nil];
    return;
  }
  NSDictionary<NSString *, id> *next = _testPanelResponses.firstObject;
  [_testPanelResponses removeObjectAtIndex:0U];
  const NSModalResponse response = [next[@"response"] integerValue];
  id urlValue = next[@"url"];
  NSURL *selectedURL = [urlValue isKindOfClass:[NSURL class]] ? urlValue : nil;
  __weak LFHostApplicationDelegate *weakSelf = self;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                               (int64_t)(250U * NSEC_PER_MSEC)),
                 dispatch_get_main_queue(), ^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || strongSelf->_openPanel != panel) {
      return;
    }
    if (strongSelf.testNESInteraction &&
        response == NSModalResponseCancel) {
      lf_append_test_progress(
          @"nes-interaction: native-panel-cancel=appkit-action-invoked\n");
      const NSUInteger cancelAttempt = ++strongSelf->_testNESNativeCancelAttempt;
      [panel cancel:nil];
      dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                   (int64_t)(2U * NSEC_PER_SEC)),
                     dispatch_get_main_queue(), ^{
        LFHostApplicationDelegate *cancelSelf = weakSelf;
        if (cancelSelf == nil || cancelSelf->_openPanel != panel ||
            cancelSelf->_testNESNativeCancelCompletedAttempt >= cancelAttempt ||
            cancelSelf->_testNESNativeCancelAttempt != cancelAttempt) {
          return;
        }
        lf_append_test_progress(
            @"nes-interaction: native-panel-cancel=callback-missing result=fail\n");
        cancelSelf->_testFlowFailed = YES;
        cancelSelf.exitCode = EXIT_FAILURE;
        [panel orderOut:nil];
        [cancelSelf->_window endSheet:panel
                            returnCode:NSModalResponseCancel];
        cancelSelf->_openPanel = nil;
        [cancelSelf requestDrainWithCompletion:^{
          [cancelSelf->_window performClose:nil];
        }];
      });
      return;
    }
    if (strongSelf.testNESInteraction && response == NSModalResponseOK &&
        strongSelf->_testNESReplacementCancelCompleted &&
        !strongSelf->_testNESReplacementHeldInputSet) {
      NSEvent *heldKey = [NSEvent
          keyEventWithType:NSEventTypeKeyDown
                 location:NSZeroPoint
            modifierFlags:0
                timestamp:NSProcessInfo.processInfo.systemUptime
             windowNumber:strongSelf->_window.windowNumber
                  context:nil
               characters:@"z"
      charactersIgnoringModifiers:@"z"
                isARepeat:NO
                  keyCode:6U];
      [strongSelf->_gameView keyDown:heldKey];
      strongSelf->_testNESReplacementHeldInputSet =
          strongSelf->_inputState.buttons == UINT32_C(0x00000001);
      strongSelf->_testFlowFailed |=
          !strongSelf->_testNESReplacementHeldInputSet;
      lf_append_test_progress(strongSelf->_testNESReplacementHeldInputSet
          ? @"nes-interaction: replacement-input=nes-a-held\n"
          : @"nes-interaction: replacement-input=hold-failed\n");
    }
    if (strongSelf.testNESInteraction && response == NSModalResponseOK) {
      strongSelf->_testSelectedURLForPanelCompletion = selectedURL;
      [strongSelf->_window endSheet:panel returnCode:NSModalResponseOK];
      return;
    }
    if ((strongSelf.testPanelFlow || strongSelf.testCoreWaveAdmission) &&
        response == NSModalResponseCancel) {
      [panel cancel:nil];
      return;
    }
    if ((strongSelf.testPanelFlow || strongSelf.testCoreWaveAdmission) &&
        response == NSModalResponseOK) {
      strongSelf->_testSelectedURLForPanelCompletion = selectedURL;
      [strongSelf->_window endSheet:panel returnCode:NSModalResponseOK];
      return;
    }
    [panel orderOut:nil];
    [strongSelf completeOpenPanel:panel
                         response:response
                       selectedURL:selectedURL];
  });
}
- (BOOL)verifyApplicationQuitMenuForTest {
  if (!(self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
        self.testCliRetry || self.testSchedulerRetry || self.testProductionView ||
        self.testDrainMode != LFHostTestDrainModeNone)) {
    return YES;
  }
  NSMenuItem *applicationItem = NSApp.mainMenu.itemArray.firstObject;
  NSMenu *applicationMenu = applicationItem.submenu;
  NSMenuItem *quitItem = [applicationMenu itemWithTitle:@"Quit LibFuturo"];
  const BOOL passed =
      [applicationItem.title isEqualToString:@"LibFuturo"] &&
      quitItem != nil && quitItem.action == @selector(terminate:) &&
      quitItem.target == NSApp &&
      [quitItem.keyEquivalent.lowercaseString isEqualToString:@"q"] &&
      (quitItem.keyEquivalentModifierMask & NSEventModifierFlagCommand) != 0;
  if (!passed) {
    lf_append_test_progress(
        @"test-assertion-failed: application-menu-quit-command\n");
    (void)fprintf(stderr,
                  "native host application menu: Quit/Command-Q is missing\n");
    return NO;
  }
  lf_append_test_progress(
      @"application-menu: quit=present key-equivalent=command-q result=pass\n");
  return YES;
}
- (BOOL)verifyGameResetMenuForTest {
  if (!(self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
        self.testCliRetry || self.testSchedulerRetry || self.testProductionView ||
        self.testDrainMode != LFHostTestDrainModeNone)) {
    return YES;
  }
  NSMenuItem *gameItem = [NSApp.mainMenu itemWithTitle:@"Game"];
#if defined(LF_HOST_PROFILE_PAL)
  const BOOL passed = [gameItem.title isEqualToString:@"Game"] &&
      gameItem.submenu == _gameMenu &&
      [_gameMenu itemWithTitle:@"Reset"] == nil && _resetMenuItem == nil &&
      [self palGameMenuHasExpectedItemsForTest];
  if (!passed) {
    lf_append_test_progress(
        @"test-assertion-failed: PAL game-menu-reset-absent\n");
    return NO;
  }
  lf_append_test_progress(
      @"game-menu: reset=absent shortcut=absent result=pass\n");
  return YES;
#else
  const BOOL passed = [gameItem.title isEqualToString:@"Game"] &&
      gameItem.submenu == _gameMenu &&
      [_gameMenu itemWithTitle:@"Reset"] == _resetMenuItem &&
      _resetMenuItem.target == self &&
      _resetMenuItem.action == @selector(resetGame:) &&
      [_resetMenuItem.keyEquivalent.lowercaseString isEqualToString:@"r"] &&
      (_resetMenuItem.keyEquivalentModifierMask &
       NSEventModifierFlagCommand) != 0;
  if (!passed) {
    lf_append_test_progress(
        @"test-assertion-failed: game-menu-reset-command\n");
    (void)fprintf(stderr,
                  "native host Game menu: Reset/Command-R is missing\n");
    return NO;
  }
  lf_append_test_progress(
      @"game-menu: reset=present key-equivalent=command-r result=pass\n");
  return YES;
#endif
}
#if defined(LF_HOST_PROFILE_PAL)
/* The PAL Game menu is Pause, the capture commands and the diagnostics group,
   in that order. It has no Reset or Select. Items are compared by identity so
   a toggled title (Stop Diagnostics, Stop Video Recording) does not matter. */
- (BOOL)palGameMenuHasExpectedItemsForTest {
  NSMenuItem *screenshot = [_gameMenu itemWithTitle:@"Take Screenshot…"];
  NSMenuItem *copy = [_gameMenu itemWithTitle:@"Copy Screenshot"];
  if (_pauseMenuItem == nil || screenshot == nil || copy == nil ||
      _videoMenuItem == nil) {
    return NO;
  }
  NSArray<NSMenuItem *> *expected = @[
    _pauseMenuItem, screenshot, copy, _videoMenuItem
#if defined(LF_HOST_DIAGNOSTICS)
    , (NSMenuItem *)[NSNull null], _diagnosticsMenuItem,
    _incompleteDiagnosticsMenuItem, _copyMenuItem, _saveMenuItem,
    (NSMenuItem *)[NSNull null], _deleteAllMenuItem
#endif
  ];
  NSArray<NSMenuItem *> *actual = _gameMenu.itemArray;
  if (actual.count != expected.count) {
    return NO;
  }
  for (NSUInteger index = 0U; index < expected.count; ++index) {
    const BOOL separator = (id)expected[index] == [NSNull null];
    if (separator ? !actual[index].isSeparatorItem
                  : actual[index] != expected[index]) {
      return NO;
    }
  }
  return YES;
}
- (BOOL)verifyPALCapabilitiesMenuForTest {
  if (!(self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
        self.testCliRetry || self.testSchedulerRetry || self.testProductionView ||
        self.testDrainMode != LFHostTestDrainModeNone)) {
    return YES;
  }
  NSMenuItem *helpMenuItem = [NSApp.mainMenu itemWithTitle:@"Help"];
  NSString *copy = _palCapabilitiesMenuItem.toolTip;
  const BOOL passed =
      helpMenuItem != nil && _palCapabilitiesMenuItem != nil &&
      helpMenuItem.submenu != nil &&
      [helpMenuItem.submenu itemWithTitle:@"PAL Capabilities…"] ==
          _palCapabilitiesMenuItem &&
      _palCapabilitiesMenuItem.target == self &&
      _palCapabilitiesMenuItem.action == @selector(showPALCapabilities:) &&
      _inputState.supportedButtonsMask == UINT32_C(0x0000F1F1) &&
      [_statusLabel.accessibilityHelp containsString:@"Button 1"] &&
      ![_statusLabel.accessibilityHelp containsString:@"Button 2"] &&
      ![_statusLabel.accessibilityHelp containsString:@"Reset"] &&
      [copy containsString:@"directional input and Button 1"] &&
      [copy containsString:@"Button 2"] && [copy containsString:@"console Reset"] &&
      [copy containsString:@"media import"] &&
      [copy containsString:@"persistent game saves"] &&
      [copy containsString:@"machine snapshots"] &&
      [copy containsString:@"approximate and uncalibrated"] &&
      [copy containsString:@"generated diagnostic"];
  if (!passed) {
    lf_append_test_progress(
        @"test-assertion-failed: PAL controls/help capability copy\n");
    return NO;
  }
  lf_append_test_progress(
      @"pal-controls: mask=0xF1F1 directions=pass button1=pass "
      @"button2=absent reset=absent help=complete result=pass\n");
  return YES;
}
#endif
- (BOOL)verifyGamePauseMenuForTest {
  if (!(self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
        self.testCliRetry || self.testSchedulerRetry || self.testProductionView ||
        self.testDrainMode != LFHostTestDrainModeNone)) {
    return YES;
  }
  NSMenuItem *gameItem = [NSApp.mainMenu itemWithTitle:@"Game"];
  NSString *expectedTitle = _sessionPaused ? @"Resume" : @"Pause";
  const BOOL passed = [gameItem.title isEqualToString:@"Game"] &&
      gameItem.submenu == _gameMenu &&
      [_gameMenu itemWithTitle:expectedTitle] == _pauseMenuItem &&
      [_pauseMenuItem.title isEqualToString:expectedTitle] &&
      _pauseMenuItem.target == self &&
      _pauseMenuItem.action == @selector(toggleGamePause:) &&
      _pauseMenuItem.keyEquivalent.length == 0U &&
      _pauseMenuItem.isEnabled == [self canPauseGame];
  if (!passed) {
    lf_append_test_progress(
        @"test-assertion-failed: game-menu-pause-resume-command\n");
    (void)fprintf(stderr,
                  "native host Game menu: Pause/Resume command is invalid\n");
    return NO;
  }
  lf_append_test_progress([NSString
      stringWithFormat:@"game-menu: pause-resume=%@ enabled=%d result=pass\n",
                           expectedTitle, _pauseMenuItem.isEnabled]);
  return YES;
}
- (BOOL)verifyGameSelectMenuForTest {
  if (!(self.testPanelFlow || self.testProfilePlayer || self.testPlayerFullScreen ||
        self.testCliRetry || self.testSchedulerRetry || self.testProductionView ||
        self.testDrainMode != LFHostTestDrainModeNone)) {
    return YES;
  }
  NSMenuItem *gameItem = [NSApp.mainMenu itemWithTitle:@"Game"];
#if defined(LF_HOST_PROFILE_PAL)
  const BOOL passed = gameItem != nil && gameItem.submenu == _gameMenu &&
      _selectMenuItem == nil && [_gameMenu itemWithTitle:@"Select"] == nil &&
      [self palGameMenuHasExpectedItemsForTest];
  if (!passed) {
    lf_append_test_progress(@"test-assertion-failed: PAL game-menu-select-present\n");
    return NO;
  }
  return YES;
#else
  const BOOL passed = gameItem != nil && gameItem.submenu == _gameMenu &&
      [_gameMenu itemWithTitle:@"Reset"] == _resetMenuItem &&
      [_gameMenu itemWithTitle:@"Select"] == _selectMenuItem &&
      [_gameMenu itemWithTitle:_sessionPaused ? @"Resume" : @"Pause"] ==
          _pauseMenuItem &&
      [_gameMenu indexOfItem:_resetMenuItem] == 0 &&
      [_gameMenu indexOfItem:_selectMenuItem] == 1 &&
      [_gameMenu indexOfItem:_pauseMenuItem] == 2 &&
      [_selectMenuItem.title isEqualToString:@"Select"] &&
      [[_selectMenuItem accessibilityLabel] isEqualToString:@"Select"] &&
      [[_selectMenuItem accessibilityRole]
          isEqualToString:NSAccessibilityMenuItemRole] &&
      _selectMenuItem.target == self &&
      _selectMenuItem.action == @selector(selectGame:) &&
      _selectMenuItem.keyEquivalent.length == 0U &&
      _selectMenuItem.keyEquivalentModifierMask == 0U &&
      _selectMenuItem.state == NSControlStateValueOff &&
      _selectMenuItem.isEnabled == [self canSelectGame];
  if (!passed) {
    lf_append_test_progress(@"test-assertion-failed: game-menu-select-command\n");
    (void)fprintf(stderr,
                  "native host Game menu: Select action, role, order or enabled state is invalid\n");
    return NO;
  }
  lf_append_test_progress([NSString
      stringWithFormat:@"game-menu: select=present enabled=%d result=pass\n",
                           _selectMenuItem.isEnabled]);
  return YES;
#endif
}
- (BOOL)verifyProfilePresentationForTest {
  if (!self.testProfilePlayer) {
    return YES;
  }
  const LFHostProfileKind profileKind = _session.selectedProfileKind;
  BOOL passed = _inputState != nil && _gameView != nil && _statusLabel != nil;
  if (profileKind == LFHostProfileKindDMG) {
    passed = passed &&
        _presentationProfileKind == LFHostProfileKindDMG &&
        _inputState.profileKind == LFInputProfileKindDMG &&
        _inputState.supportedButtonsMask == UINT32_C(0x000000FF) &&
        [_gameView.accessibilityLabel isEqualToString:@"DMG display"] &&
        [_gameView.accessibilityHelp containsString:@"160 by 144 pixels"] &&
        [_gameView.accessibilityHelp containsString:@"Z is A"] &&
        [_gameView.accessibilityHelp containsString:@"Shift is Select"] &&
        [_statusLabel.stringValue hasPrefix:
            @"Arrows Move · Z A · X B · Return Start · Shift Select"] &&
        [_statusLabel.accessibilityHelp containsString:@"Return is Start"] &&
        ![self canResetGame] && ![self canSelectGame] &&
        !_resetMenuItem.isEnabled && !_selectMenuItem.isEnabled;
  } else if (profileKind == LFHostProfileKindA78) {
    passed = passed &&
        _presentationProfileKind == LFHostProfileKindA78 &&
        _inputState.profileKind == LFInputProfileKindA78 &&
        _inputState.supportedButtonsMask == UINT32_C(0x0001F3F3) &&
        [_gameView.accessibilityLabel isEqualToString:@"Atari 7800 display"] &&
        [_gameView.accessibilityHelp containsString:@"320"] &&
        [_statusLabel.stringValue containsString:@"Player 1: Arrows"] &&
        [_statusLabel.accessibilityHelp containsString:
            @"A78 keyboard controls are available only while an A78 session is active"] &&
        [self canResetGame] == [self canOperateGame];
  } else {
    passed = NO;
  }
  if (!passed) {
    lf_append_test_progress([NSString
        stringWithFormat:
            @"test-assertion-failed: profile-presentation kind=%ld mask=0x%08X reset=%d select=%d\n",
            (long)profileKind, _inputState.supportedButtonsMask,
            [self canResetGame], [self canSelectGame]]);
    return NO;
  }
  return [self verifyGamePauseMenuForTest] &&
         [self verifyGameSelectMenuForTest];
}
#endif
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
- (BOOL)verifyNESPresentationForTest {
  if (!(self.testNESPlayback || self.testNESInteraction) || _session == nil ||
      _session.selectedProfileKind != LFHostProfileKindNES) {
    return NO;
  }
  NSString *expectedTitle = [NSString
      stringWithFormat:@"libfuturo — Ready: %@", _contentBasename];
  const BOOL openRoutesShareHandler =
      _openButton.target == self && _openButton.action == @selector(openContent:) &&
      _openMenuItem.target == self && _openMenuItem.action == @selector(openContent:) &&
      [_openMenuItem.keyEquivalent.lowercaseString isEqualToString:@"o"] &&
      (_openMenuItem.keyEquivalentModifierMask & NSEventModifierFlagCommand) != 0;
  NSDictionary<NSString *, NSNumber *> *checks = @{
      @"presentation-profile" : @((BOOL)(_presentationProfileKind == LFHostProfileKindNES)),
      @"input-profile" : @((BOOL)(_inputState.profileKind == LFInputProfileKindNES)),
      @"buttons-mask" : @((BOOL)(_inputState.supportedButtonsMask == UINT32_C(0x0000FFFF))),
      @"display-label" : @((BOOL)([_gameView.accessibilityLabel isEqualToString:@"Experimental NES display"])),
      @"help-resolution" : @((BOOL)([_gameView.accessibilityHelp containsString:@"256 by 240 pixels"])),
      @"help-controls" : @((BOOL)([_gameView.accessibilityHelp containsString:@"Arrow keys move, Z is A"])),
      @"help-cadence" : @((BOOL)([_gameView.accessibilityHelp containsString:@"nominal 60/1-Hz"])),
      @"help-persistence" : @((BOOL)([_gameView.accessibilityHelp containsString:@"NES battery RAM and machine snapshots are not persisted"])),
      @"status-help" : @((BOOL)([_statusLabel.accessibilityHelp isEqualToString:_gameView.accessibilityHelp])),
      @"status-title" : @((BOOL)([_statusLabel.stringValue hasPrefix: @"Experimental NES · nesturbator-ntsc-v1 · Nesturbator v0.1.35"])),
      @"window-title" : @((BOOL)([_window.title isEqualToString:expectedTitle])),
      @"window-accessibility-title" : @((BOOL)([_window.accessibilityTitle isEqualToString:expectedTitle])),
      @"ready-announcement" : @((BOOL)([_testLastAccessibilityAnnouncement isEqualToString: [NSString stringWithFormat:@"Ready: %@", _contentBasename]])),
      @"status-controls" : @((BOOL)([_statusLabel.stringValue containsString: @"Arrows Move · Z A · X B · Return Start · Shift Select"])),
      @"open-routes" : @((BOOL)(openRoutesShareHandler)),
      @"cannot-reset" : @((BOOL)(![self canResetGame])),
      @"cannot-select" : @((BOOL)(![self canSelectGame])),
      @"reset-item-disabled" : @((BOOL)(!_resetMenuItem.isEnabled)),
      @"select-item-disabled" : @((BOOL)(!_selectMenuItem.isEnabled)),
      @"mute-enabled" : @((BOOL)(_muteButton.isEnabled)),
      @"open-button-enabled" : @((BOOL)(_openButton.isEnabled)),
      @"open-item-enabled" : @((BOOL)(_openMenuItem.isEnabled)),
  };
  NSArray<NSString *> *failed =
      [[checks allKeysForObject:@NO] sortedArrayUsingSelector:@selector(compare:)];
  const BOOL passed = failed.count == 0U;
  if (!passed) {
    lf_append_test_progress(@"nes-presentation: accessibility-or-controls-failed\n");
    lf_append_test_progress([NSString
        stringWithFormat:@"nes-presentation: failed-conditions=%@\n",
                         [failed componentsJoinedByString:@","]]);
    return NO;
  }
  if (![self verifyMinimumWindowGeometryForTest]) {
    lf_append_test_progress(@"nes-presentation: minimum-size-failed\n");
    return NO;
  }
  lf_append_test_progress(@"nes-presentation: profile,controls,help,ready-title,minimum-size=pass\n");
  return YES;
}
#endif
- (void)showOpenPanel {
  if (![self canOpenContent]) {
    return;
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testCoreWaveAdmission) {
    ++_testCoreWaveOpenPanelRequests;
    lf_append_test_progress([NSString
        stringWithFormat:@"core-wave-admission: picker=requested count=%lu\n",
                             (unsigned long)_testCoreWaveOpenPanelRequests]);
  }
  if (self.testPanelFlow || self.testProfilePlayer || self.testNESPlayback ||
      self.testNESInteraction || self.testCliRetry || self.testSchedulerRetry ||
      self.testDrainMode != LFHostTestDrainModeNone) {
    ++_testOpenPanelRequests;
  }
#endif
  NSOpenPanel *panel = [NSOpenPanel openPanel];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testProfilePlayer || self.testNESPlayback ||
      self.testNESInteraction || self.testCliRetry || self.testSchedulerRetry) {
    lf_append_test_progress([NSString
        stringWithFormat:@"panel: step=%lu\n", (unsigned long)_testPanelStep]);
  }
#endif
  panel.canChooseFiles = YES;
  panel.canChooseDirectories = NO;
  panel.allowsMultipleSelection = NO;
#if defined(LF_HOST_DUAL_PROFILE) && !defined(LF_HOST_PROFILE_PAL)
  NSMutableArray<UTType *> *contentTypes = [NSMutableArray array];
  NSMutableArray<NSString *> *extensions = [NSMutableArray
      arrayWithArray:@[@"a78", @"gb", @"gbc"]];
#if defined(LF_HOST_CORE_WAVE)
  [extensions addObjectsFromArray:@[@"sms", @"gg", @"md", @"gen", @"bin"]];
#endif
#if defined(LF_HOST_COLECOLOCO)
  [extensions addObject:@"col"];
#endif
#if defined(LF_HOST_TWENTYSIXHUNDO)
  [extensions addObject:@"a26"];
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
  [extensions addObject:@"nes"];
#endif
  for (NSString *extension in extensions) {
    UTType *type = [UTType typeWithFilenameExtension:extension];
    if (type != nil) {
      [contentTypes addObject:type];
    }
  }
  panel.allowedContentTypes = [contentTypes copy];
#else
  UTType *contentType = [UTType typeWithFilenameExtension:@"a78"];
  panel.allowedContentTypes = contentType == nil ? @[] : @[contentType];
#endif
  _openPanel = panel;
  [self updateOpenAction];
#if defined(LF_MACOS_HOST_TESTING)
  (void)[self verifyOpenActionForTest:@"open-sheet"
                             enabled:NO
                  pressKeyEquivalent:YES
                          activePanel:panel];
  (void)[self verifyOpenActionForTest:@"open-sheet"
                             enabled:NO
                  pressKeyEquivalent:YES
                          activePanel:panel];
#endif
  __weak LFHostApplicationDelegate *weakSelf = self;
  [panel beginSheetModalForWindow:_window
                completionHandler:^(NSModalResponse response) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf != nil) {
#if defined(LF_MACOS_HOST_TESTING)
      if (strongSelf.testPanelFlow &&
          response == NSModalResponseCancel) {
        lf_append_test_progress(
            @"test-panel-lifecycle: cancel=registered-appkit-callback\n");
      }
#endif
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
      if (strongSelf.testNESInteraction &&
          response == NSModalResponseCancel &&
          strongSelf->_testNESNativeCancelAttempt >
              strongSelf->_testNESNativeCancelCompletedAttempt) {
        strongSelf->_testNESNativeCancelCompletedAttempt =
            strongSelf->_testNESNativeCancelAttempt;
        lf_append_test_progress(
            @"nes-interaction: native-panel-cancel=appkit-callback\n");
        if (strongSelf->_testNESReplacementCancelStarted &&
            !strongSelf->_testNESReplacementCancelCompleted) {
          strongSelf->_testNESReplacementNativeCancelObserved = YES;
        }
      }
#endif
      NSURL *selectedURL = response == NSModalResponseOK ? panel.URL : nil;
#if defined(LF_MACOS_HOST_TESTING)
      if (strongSelf.testCoreWaveAdmission &&
          response == NSModalResponseOK &&
          strongSelf->_testSelectedURLForPanelCompletion != nil) {
        selectedURL = strongSelf->_testSelectedURLForPanelCompletion;
        strongSelf->_testSelectedURLForPanelCompletion = nil;
        lf_append_test_progress(
            @"core-wave-admission: selection=registered-appkit-callback\n");
      }
      if (strongSelf.testPanelFlow && response == NSModalResponseOK &&
          strongSelf->_testSelectedURLForPanelCompletion != nil) {
        selectedURL = strongSelf->_testSelectedURLForPanelCompletion;
        strongSelf->_testSelectedURLForPanelCompletion = nil;
        lf_append_test_progress(
            @"test-panel-lifecycle: selection=registered-appkit-callback\n");
      }
#endif
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
      if (strongSelf.testNESInteraction &&
          response == NSModalResponseOK &&
          strongSelf->_testSelectedURLForPanelCompletion != nil) {
        selectedURL = strongSelf->_testSelectedURLForPanelCompletion;
        strongSelf->_testSelectedURLForPanelCompletion = nil;
#if defined(LF_HOST_EXPERIMENTAL_NES)
        if (strongSelf.testNESInteraction &&
            strongSelf->_testNESOpenedSessions == 0U) {
          lf_append_test_progress([NSString stringWithFormat:
              @"nes-interaction: fixture-selection-sheet-callback attached=%d visible=%d\n",
              strongSelf->_window.attachedSheet == panel, panel.isVisible]);
        }
#endif
      }
#endif
      [strongSelf completeOpenPanel:panel
                           response:response
                         selectedURL:selectedURL];
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
      if (strongSelf.testNESInteraction &&
          response == NSModalResponseOK &&
          strongSelf->_testNESOpenedSessions == 0U &&
          strongSelf->_testSelectedURLForPanelCompletion == nil) {
        dispatch_async(dispatch_get_main_queue(), ^{
          const BOOL attached = strongSelf->_window.attachedSheet == panel;
          const BOOL visible = panel.isVisible;
          strongSelf->_testNESFixtureSelectionReleasedSheet =
              !attached && !visible;
          strongSelf->_testNESFixtureSelectionLifecycleChecked = YES;
          lf_append_test_progress([NSString stringWithFormat:
              @"nes-interaction: fixture-selection-sheet-after-turn attached=%d visible=%d result=%@\n",
              attached, visible,
              strongSelf->_testNESFixtureSelectionReleasedSheet ? @"detached" : @"stale"]);
          strongSelf->_testFlowFailed |=
              !strongSelf->_testNESFixtureSelectionReleasedSheet;
        });
      }
#endif
    }
  }];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testCoreWaveAdmission || self.testPanelFlow ||
      self.testProfilePlayer || self.testNESPlayback ||
      self.testNESInteraction) {
    [self provideTestPanelResponseForPanel:panel];
    return;
  }
  if (self.testPanelFlow || self.testProfilePlayer || self.testCliRetry ||
      self.testSchedulerRetry || self.testPlayerFullScreen) {
    const NSUInteger panelStep = _testPanelStep;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(250U * NSEC_PER_MSEC)),
                   dispatch_get_main_queue(), ^{
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf == nil || strongSelf->_openPanel != panel ||
          strongSelf->_testPanelStep != panelStep) {
        return;
      }
      if (strongSelf.testCliRetry && panelStep == 0U) {
        NSURL *selectedURL = [NSURL fileURLWithPath:strongSelf.testRetryPath];
        [panel orderOut:nil];
        [strongSelf completeOpenPanel:panel
                             response:NSModalResponseOK
                           selectedURL:selectedURL];
      } else if (strongSelf.testSchedulerRetry && panelStep == 0U) {
        NSURL *selectedURL = [NSURL fileURLWithPath:strongSelf.testRetryPath];
        [panel orderOut:nil];
        [strongSelf completeOpenPanel:panel
                             response:NSModalResponseOK
                           selectedURL:selectedURL];
      } else if (panelStep == 0U && strongSelf.testPanelFlow) {
        [panel cancel:nil];
      } else if (panelStep >= 1U &&
                 panelStep <= strongSelf.testFailurePaths.count) {
        NSString *path = strongSelf.testFailurePaths[panelStep - 1U];
        NSURL *selectedURL = [NSURL fileURLWithPath:path];
        [panel orderOut:nil];
        [strongSelf completeOpenPanel:panel
                             response:NSModalResponseOK
                           selectedURL:selectedURL];
      } else if (panelStep == strongSelf.testFailurePaths.count + 1U) {
        NSURL *selectedURL = [NSURL fileURLWithPath:strongSelf.testRetryPath];
        [panel orderOut:nil];
        [strongSelf completeOpenPanel:panel
                             response:NSModalResponseOK
                           selectedURL:selectedURL];
      }
    });
  }
#endif
}
- (void)completeOpenPanel:(NSOpenPanel *)panel
                  response:(NSModalResponse)response
                selectedURL:(NSURL *)selectedURL {
  if (_openPanel != panel) {
    return;
  }
  _openPanel = nil;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testCoreWaveAdmission) {
    lf_append_test_progress([NSString
        stringWithFormat:
            @"core-wave-admission: picker=completed selected=%d response=%ld\n",
            response == NSModalResponseOK && selectedURL != nil,
            (long)response]);
  }
  if (self.testPanelFlow || self.testProfilePlayer || self.testCliRetry ||
      self.testSchedulerRetry || self.testPlayerFullScreen) {
    lf_append_test_progress([NSString
        stringWithFormat:@"panel-result: step=%lu selected=%d\n",
                             (unsigned long)_testPanelStep,
                             response == NSModalResponseOK && selectedURL != nil]);
  } else if (self.testNESInteraction) {
    lf_append_test_progress([NSString
        stringWithFormat:
            @"nes-interaction: panel-result selected=%d canceled=%d queue-remaining=%lu\n",
            response == NSModalResponseOK && selectedURL != nil,
            response == NSModalResponseCancel,
            (unsigned long)_testPanelResponses.count]);
  }
#endif
  if (_closeRequested) {
    [self updateOpenAction];
    return;
  }
  if (response != NSModalResponseOK || selectedURL == nil) {
#if defined(LF_MACOS_HOST_TESTING)
    if (self.testCoreWaveAdmission) {
      ++_testCoreWaveCancels;
      [self updateOpenAction];
      [self restoreGameViewFocus];
      if (_testCoreWaveStep == LFCoreWaveAdmissionStepInitialCancel) {
        const BOOL idle = _session == nil && !_gameView.hasFrame &&
            _contentFeedbackState == LFHostContentFeedbackNoContent &&
            [_window.title isEqualToString:@"libfuturo — No content"] &&
            _window.firstResponder == _gameView &&
            _openButton.enabled && _openMenuItem.isEnabled;
        _testFlowFailed |= !idle;
        lf_append_test_progress(idle
            ? @"core-wave-admission: initial-cancel=idle,focus,open-enabled\n"
            : @"core-wave-admission: initial-cancel=failed\n");
        _testCoreWaveStep = LFCoreWaveAdmissionStepInvalidAlert;
        [self showOpenPanel];
      } else if (_testCoreWaveAwaitingReplacementCancel) {
        const BOOL preserved = _session == _testCoreWaveResetSession &&
            _activeGeneration == _testCoreWaveResetGeneration &&
            _steadyUpdatesRunning && _gameView.hasFrame &&
            _window.firstResponder == _gameView &&
            _contentFeedbackState == LFHostContentFeedbackReady &&
            _openButton.enabled && _openMenuItem.isEnabled;
        _testCoreWaveReplacementCancelPassed = preserved;
        _testFlowFailed |= !preserved;
        _testCoreWaveAwaitingReplacementCancel = NO;
        _testCoreWaveStep = LFCoreWaveAdmissionStepGGReady;
        _testCoreWaveSystemIndex = 1U;
        lf_append_test_progress(preserved
            ? @"core-wave-admission: replacement-cancel=session,frame,focus=preserved\n"
            : @"core-wave-admission: replacement-cancel=failed\n");
        [self showOpenPanel];
      } else {
        [self failCoreWaveAdmission:@"unexpected-picker-cancel"];
      }
      return;
    }
    const BOOL replacementCancel =
        self.testPanelFlow && _testReplacementCancelStarted &&
        !_testReplacementCancelCompleted;
    const BOOL profileReplacementCancel =
        self.testProfilePlayer && _testProfileReplacementStarted &&
        !_testProfileReplacementCancelPassed;
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (self.testNESInteraction && !_testNESInitialCancelCompleted &&
        _session == nil) {
      [self updateOpenAction];
      [self restoreGameViewFocus];
      const BOOL feedbackIdle =
          _contentFeedbackState == LFHostContentFeedbackNoContent &&
          [_window.title isEqualToString:@"libfuturo — No content"] &&
          [_window.accessibilityTitle isEqualToString:_window.title];
      const BOOL openEnabled = _openButton.enabled && _openMenuItem.isEnabled;
      const BOOL focusRestored = _window.firstResponder == _gameView;
      lf_append_test_progress([NSString
          stringWithFormat:
              @"nes-interaction: initial-cancel-state key-window=%d app-active=%d feedback-idle=%d open-enabled=%d focus-restored=%d responder=%@\n",
              _window.isKeyWindow, NSApp.isActive, feedbackIdle, openEnabled,
              focusRestored,
              _window.firstResponder != nil
                  ? NSStringFromClass(_window.firstResponder.class)
                  : @"none"]);
      const BOOL idle = feedbackIdle && openEnabled && focusRestored;
      _testNESInitialCancelCompleted = YES;
      _testFlowFailed |= !idle;
      lf_append_test_progress(idle
          ? @"nes-interaction: initial-idle-cancel=pass\n"
          : @"nes-interaction: initial-idle-cancel=failed\n");
      [self updateOpenAction];
      [self showOpenPanel];
    } else if (self.testNESInteraction &&
               _testNESReplacementCancelStarted &&
               !_testNESReplacementCancelCompleted) {
      const BOOL preserved = _session == _testNESReplacementSession &&
          _activeGeneration == _testNESReplacementGeneration &&
          _testLastGuestSequence > _testNESReplacementSequence &&
          _gameView.hasFrame &&
          _contentFeedbackState == LFHostContentFeedbackReady &&
          [_window.title isEqualToString:
              [NSString stringWithFormat:@"libfuturo — Ready: %@", _contentBasename]] &&
          [_window.accessibilityTitle isEqualToString:_window.title] &&
          _window.firstResponder == _gameView && [self canOpenContent] &&
          _steadyUpdatesRunning && lf_live_audio_output != nil;
      const LFAudioOutputEvidence audioEvidence =
          lf_live_audio_output != nil ? lf_live_audio_output.evidence
                                      : (LFAudioOutputEvidence){0};
      const BOOL audioStillActive = lf_live_audio_output != nil &&
          !lf_live_audio_output.isMuted && audioEvidence.outputFormatValid &&
          audioEvidence.dataPlayedBackCount > 0U &&
          !audioEvidence.playerStopped && !audioEvidence.engineStopped;
      _testNESReplacementCancelCompleted = YES;
      _testNESReplacementCancelPassed = preserved && audioStillActive &&
          _testNESReplacementNativeCancelObserved;
      _testFlowFailed |= !_testNESReplacementCancelPassed;
      lf_append_test_progress(_testNESReplacementCancelPassed
          ? @"nes-interaction: replacement-cancel=native-callback,session,picture,audio,focus=preserved\n"
          : @"nes-interaction: replacement-cancel=failed\n");
      [self showOpenPanel];
    } else if (self.testPanelFlow && _testPanelStep == 0U) {
      ++_testPanelCancels;
      @synchronized(self) {
        _testCancelWasIdle = _testInstancesCreated == 0U &&
                             _testLoadsStarted == 0U &&
                             _testInstancesDestroyed == 0U;
      }
      _testPanelStep = 1U;
      [self updateOpenAction];
      if (![self verifyOpenActionForTest:@"after-picker-cancel"
                                 enabled:YES
                      pressKeyEquivalent:YES
                              activePanel:nil] &&
          _openPanel == nil) {
        [self showOpenPanel];
      }
    } else {
      [self updateOpenAction];
    }
#else
    [self updateOpenAction];
#endif
    [self restoreGameViewFocus];
#if defined(LF_MACOS_HOST_TESTING)
    if (replacementCancel) {
      const BOOL sameSession = _session == _testReplacementSession;
      const BOOL sameGeneration =
          _activeGeneration == _testReplacementGeneration;
      const BOOL advanced =
          _testAdvancesStarted > _testReplacementAdvanceCount;
      const BOOL ready =
          _contentFeedbackState == LFHostContentFeedbackReady;
      const BOOL titleReady = [_window.title containsString:@"Ready:"];
      const BOOL accessibleTitle =
          [_window.accessibilityTitle isEqualToString:_window.title];
      const BOOL openEnabled = _openButton.enabled && _openMenuItem.isEnabled;
      const BOOL focusRestored = _window.firstResponder == _gameView;
      const BOOL canOpen = [self canOpenContent];
      const BOOL preserved = sameSession && sameGeneration && advanced && ready &&
                             titleReady && accessibleTitle && openEnabled &&
                             focusRestored && canOpen;
      _testReplacementCancelCompleted = YES;
      _testReplacementCancelPassed = preserved;
      if (!preserved) {
        _testFlowFailed = YES;
      }
      lf_append_test_progress([NSString
          stringWithFormat:
              @"replacement-picker: result=%@ session=%d generation=%d advanced=%d ready=%d title=%d accessible=%d open-enabled=%d focus=%d can-open=%d\n",
              preserved ? @"pass" : @"fail", sameSession, sameGeneration,
              advanced, ready, titleReady, accessibleTitle, openEnabled,
              focusRestored, canOpen]);
    }
    if (profileReplacementCancel) {
      const BOOL sameSession = _session == _testProfileReplacementSession;
      const BOOL sameGeneration =
          _activeGeneration == _testProfileReplacementGeneration;
      const BOOL advanced =
          _testLastGuestSequence > _testProfileReplacementSequence;
      const BOOL sameProfile =
          _session.selectedProfileKind == LFHostProfileKindDMG &&
          _presentationProfileKind == LFHostProfileKindDMG;
      const BOOL sameReadyTitle =
          _contentFeedbackState == LFHostContentFeedbackReady &&
          _contentBasename.length > 0U &&
          [_window.title isEqualToString:
              [NSString stringWithFormat:@"libfuturo — Ready: %@",
                                         _contentBasename]];
      const BOOL focusRestored = _window.firstResponder == _gameView;
      const BOOL preserved = sameSession && sameGeneration && advanced &&
                             sameProfile && sameReadyTitle && focusRestored &&
                             [self canOpenContent];
      _testProfileReplacementCancelPassed = preserved;
      _testFlowFailed |= !preserved;
      lf_append_test_progress([NSString
          stringWithFormat:
              @"profile-replacement-cancel: result=%@ session=%d generation=%d guest-advanced=%d profile=dmg title=%d focus=%d\n",
              preserved ? @"pass" : @"fail", sameSession, sameGeneration,
              advanced, sameReadyTitle, focusRestored]);
      if (preserved) {
        [self showOpenPanel];
      }
    }
#endif
    return;
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testCoreWaveAdmission) {
    ++_testCoreWaveSelections;
    if ([selectedURL.path isEqualToString:self.testCoreWaveInvalidPath]) {
      _testCoreWaveStep = LFCoreWaveAdmissionStepInvalidAlert;
    } else {
      // The old game can still present while replacement is being prepared.
      _testCoreWavePreviousSelectionGeneration = _activeGeneration;
      _testCoreWaveCaptureRequested = NO;
      _testCoreWaveActionStep = 0U;
      _testCoreWaveAudioFrameValid = NO;
      _testCoreWaveInputObserved = NO;
      _testCoreWaveReleaseObserved = NO;
      switch (_testCoreWaveSystemIndex) {
        case 0U:
          _testCoreWaveStep = LFCoreWaveAdmissionStepSMSReady;
          break;
        case 1U:
          _testCoreWaveStep = LFCoreWaveAdmissionStepGGReady;
          break;
        case 2U:
          _testCoreWaveStep = LFCoreWaveAdmissionStepGenesisLinearReady;
          break;
        case 3U:
          _testCoreWaveStep = LFCoreWaveAdmissionStepGenesisSRAMReady;
          break;
        default:
          [self failCoreWaveAdmission:@"selection-out-of-order"];
          return;
      }
    }
    lf_append_test_progress([NSString
        stringWithFormat:@"core-wave-admission: picker=selected count=%lu\n",
                             (unsigned long)_testCoreWaveSelections]);
  }
  if (self.testNESInteraction && _testNESInitialCancelCompleted) {
    if (_testNESReplacementCancelCompleted &&
        _testNESFailureIndex < self.testFailurePaths.count) {
      _testNESActiveFailureIndex = _testNESFailureIndex++;
    } else if (_testNESReplacementCancelCompleted &&
               _testNESFailureIndex == self.testFailurePaths.count) {
      _testNESRetrySelected = YES;
    }
  }
  if (self.testPanelFlow) {
    ++_testSelections;
    if (_testPanelStep == self.testFailurePaths.count) {
      _testFailOutputAllocationOnNextOpen = YES;
    }
    ++_testPanelStep;
  } else if (self.testCliRetry) {
    ++_testSelections;
  } else if (self.testSchedulerRetry) {
    ++_testSelections;
  }
  if (self.testProfilePlayer) {
    ++_testProfileOpenPanels;
  }
#endif
  [self restoreGameViewFocus];
  [self beginOpenContentAtPath:selectedURL.path];
}
- (void)restoreGameViewFocus {
  if (!_closeRequested && _window.isKeyWindow && _openPanel == nil &&
      _errorAlert == nil && _gameView != nil) {
    [_window makeFirstResponder:_gameView];
  }
}
- (void)windowDidBecomeKey:(NSNotification *)notification {
  (void)notification;
  [self updateFullScreenMenuTitle];
  [self restoreGameViewFocus];
}
- (void)windowDidEnterFullScreen:(NSNotification *)notification {
  (void)notification;
  [self updateFullScreenMenuTitle];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPlayerFullScreen && _testFullScreenPhase == 1U) {
    if ((_window.styleMask & NSWindowStyleMaskFullScreen) == 0U ||
        ![self verifyFullScreenSessionIdentity]) {
      _testFullScreenFailed = YES;
      self.exitCode = EXIT_FAILURE;
      [self requestDrainWithCompletion:^{ [_window performClose:nil]; }];
      return;
    }
    _testFullScreenSequence = _testLastGuestSequence;
    _testFullScreenPhase = 2U;
    lf_append_test_progress(
        [NSString stringWithFormat:
            @"full-screen: entered generation=%llu sequence=%llu\n",
            (unsigned long long)_activeGeneration,
            (unsigned long long)_testFullScreenSequence]);
    [NSTimer scheduledTimerWithTimeInterval:0.02
                                     target:self
                                   selector:@selector(pollFullScreenProgress:)
                                   userInfo:nil
                                    repeats:YES];
  }
#endif
}
- (void)windowDidExitFullScreen:(NSNotification *)notification {
  (void)notification;
  [self updateFullScreenMenuTitle];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPlayerFullScreen && _testFullScreenPhase == 3U) {
    if ((_window.styleMask & NSWindowStyleMaskFullScreen) != 0U ||
        ![self verifyFullScreenSessionIdentity]) {
      _testFullScreenFailed = YES;
      self.exitCode = EXIT_FAILURE;
      [self requestDrainWithCompletion:^{ [_window performClose:nil]; }];
      return;
    }
    _testFullScreenSequence = _testLastGuestSequence;
    _testFullScreenPhase = 4U;
    lf_append_test_progress(
        [NSString stringWithFormat:
            @"full-screen: exited generation=%llu sequence=%llu\n",
            (unsigned long long)_activeGeneration,
            (unsigned long long)_testFullScreenSequence]);
    [NSTimer scheduledTimerWithTimeInterval:0.02
                                     target:self
                                   selector:@selector(pollFullScreenProgress:)
                                   userInfo:nil
                                    repeats:YES];
  }
#endif
}
- (void)updateFullScreenMenuTitle {
  if (_fullScreenMenuItem == nil || _window == nil) {
    return;
  }
  _fullScreenMenuItem.title =
      (_window.styleMask & NSWindowStyleMaskFullScreen) != 0U
          ? @"Exit Full Screen"
          : @"Enter Full Screen";
}
- (NSSize)windowWillResize:(NSWindow *)sender toSize:(NSSize)frameSize {
  if (sender != _window) {
    return frameSize;
  }
  const NSSize minimumContent = sender.contentMinSize;
  const NSRect minimumFrameRect = [sender
      frameRectForContentRect:NSMakeRect(0.0, 0.0, minimumContent.width,
                                         minimumContent.height)];
  return NSMakeSize(MAX(frameSize.width, minimumFrameRect.size.width),
                    MAX(frameSize.height, minimumFrameRect.size.height));
}
- (void)beginOpenContentAtPath:(NSString *)path {
#if defined(LF_HOST_COLECOLOCO)
  if ([path.pathExtension caseInsensitiveCompare:@"col"] == NSOrderedSame) {
    NSError *error = nil;
    const BOOL prepared = LFHostApplicationPreflightColecoVisionOpen(
        _colecoFirmwareBytes, path,
        ^(NSData *bundleBytes) {
          [self beginOpenContentAtPath:path
                           genesisSRAM:NO
                        consumePending:NO
                   selectionGeneration:0U
                  expectedContentDigest:nil
                 expectedConfigurationID:nil
                   preparedColecoBundle:bundleBytes];
        }, NULL, &error);
    if (!prepared) {
      [self showColecoPreflightError:error];
    }
    return;
  }
#endif
#if defined(LF_HOST_CORE_WAVE)
  const BOOL usePendingSRAM = _genesisSRAMPending &&
      lf_is_genesis_filename(path);
  [self beginOpenContentAtPath:path
                  genesisSRAM:usePendingSRAM
               consumePending:usePendingSRAM];
#else
  [self beginOpenContentAtPath:path
                  genesisSRAM:NO
               consumePending:NO];
#endif
}
- (void)beginOpenContentAtPath:(NSString *)path
                   genesisSRAM:(BOOL)genesisSRAM
                consumePending:(BOOL)consumePending {
#if defined(LF_HOST_CORE_WAVE)
  [self beginOpenContentAtPath:path
                  genesisSRAM:genesisSRAM
               consumePending:consumePending
         selectionGeneration:_genesisSRAMSelectionGeneration
        expectedContentDigest:nil
       expectedConfigurationID:nil];
#else
  [self beginOpenContentAtPath:path
                  genesisSRAM:NO
               consumePending:NO
         selectionGeneration:0U
        expectedContentDigest:nil
       expectedConfigurationID:nil];
#endif
}
- (void)beginOpenContentAtPath:(NSString *)path
                   genesisSRAM:(BOOL)genesisSRAM
                consumePending:(BOOL)consumePending
          selectionGeneration:(NSUInteger)selectionGeneration
         expectedContentDigest:(NSString *)expectedContentDigest
        expectedConfigurationID:(NSString *)expectedConfigurationID {
  [self beginOpenContentAtPath:path
                   genesisSRAM:genesisSRAM
                consumePending:consumePending
           selectionGeneration:selectionGeneration
          expectedContentDigest:expectedContentDigest
         expectedConfigurationID:expectedConfigurationID
           preparedColecoBundle:nil];
}

- (void)beginOpenContentAtPath:(NSString *)path
                   genesisSRAM:(BOOL)genesisSRAM
                consumePending:(BOOL)consumePending
          selectionGeneration:(NSUInteger)selectionGeneration
         expectedContentDigest:(NSString *)expectedContentDigest
        expectedConfigurationID:(NSString *)expectedConfigurationID
          preparedColecoBundle:(NSData *)colecoBundle {
  if (_opening || _videoReplacementFinalizePending || _closeRequested ||
      path.length == 0U) {
    return;
  }
#if defined(LF_HOST_CORE_WAVE)
  genesisSRAM = genesisSRAM && lf_is_genesis_filename(path);
#else
  genesisSRAM = NO;
  consumePending = NO;
  (void)selectionGeneration;
#endif
  /* A released recorder has nothing to finalize, and finalize would call the
     completion, and so this method, again at once. */
  if (!_recordingOpenPending && _videoRecorder != nil &&
      (_videoRecordingStarting || _videoRecordingActive ||
       _videoRecordingFinalizing)) {
    __weak LFHostApplicationDelegate *weakSelf = self;
    _videoReplacementFinalizePending = YES;
    [self finalizeVideoRecordingWithReason:
              LFHostVideoRecordingStopReasonReplacement
                                  deadline:10.0
                                completion:^{
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf == nil) {
        return;
      }
      strongSelf->_videoReplacementFinalizePending = NO;
      strongSelf->_videoReplacementFinalizeError =
          strongSelf->_videoLastTerminalError;
      [strongSelf beginOpenContentAtPath:path
                            genesisSRAM:genesisSRAM
                         consumePending:consumePending
                   selectionGeneration:selectionGeneration
                  expectedContentDigest:expectedContentDigest
                 expectedConfigurationID:expectedConfigurationID
                   preparedColecoBundle:colecoBundle];
    }];
    return;
  }
#if defined(LF_HOST_DIAGNOSTICS)
  if (_diagnosticsActive) {
    [self finalizeDiagnosticsWithReason:LFHostDiagnosticsStopUser
                                 status:@"complete"
                               announce:NO
                                 reveal:YES
                          clearObserver:YES];
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testProductionView) {
    lf_append_test_progress(@"production-view: open-started\n");
  }
#endif
  _opening = YES;
#if defined(LF_HOST_CORE_WAVE)
  _restartContentPath = nil;
#endif
  ++_contentAttempt;
#if defined(LF_HOST_DIAGNOSTICS)
  /* Each open attempt carries only its own failure events. Reset immediately
     before recording the request so a stale ring can never leak into a record. */
  [self lf_resetFailureWitness];
  [self lf_appendFailureEventType:@"open-requested"];
#endif
  const uint64_t openAttempt = _contentAttempt;
  _contentBasename = path.lastPathComponent;
  _readyAttempt = 0U;
  _readyGeneration = 0U;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testProfilePlayer || self.testCliRetry ||
      self.testSchedulerRetry || self.testPlayerFullScreen) {
    lf_append_test_progress([NSString
        stringWithFormat:@"open-begin: panel-step=%lu\n",
                             (unsigned long)_testPanelStep]);
  }
#endif
  _activeGeneration = 0U;
  _steadyUpdatesStarted = NO;
  _steadyUpdatesRunning = NO;
  _sessionPaused = NO;
  _pauseRequestPending = NO;
  [_inputState clearAll];
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
  if (self.testNESInteraction && _testNESReplacementHeldInputSet &&
      !_testNESReplacementInputReleased) {
    _testNESReplacementInputReleased = _inputState.buttons == 0U;
    _testFlowFailed |= !_testNESReplacementInputReleased;
    lf_append_test_progress(_testNESReplacementInputReleased
        ? @"nes-interaction: replacement-input=released-at-boundary\n"
        : @"nes-interaction: replacement-input=release-failed\n");
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  _productionViewCheckFinished = NO;
  _productionInputSampled = NO;
  _productionInputSeedSeen = NO;
  _testLastGuestSequence = 0U;
#endif
  _latestPresentedFrame = nil;
  [_gameView clearFrame];
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
  if (self.testNESInteraction) {
    const BOOL frameCleared = !_gameView.hasFrame;
    _testFlowFailed |= !frameCleared;
    lf_append_test_progress(frameCleared
        ? @"nes-interaction: replacement-clear=frame,input\n"
        : @"nes-interaction: replacement-clear=failed\n");
  }
#endif
  [self publishContentFeedback:LFHostContentFeedbackOpening
                    generation:openAttempt
                      basename:_contentBasename
                   announcement:YES];
  const NSUInteger openingGeneration = _transientStatusGeneration;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testVideoMode == LFHostTestVideoModeReplacementSuperseded &&
      _videoReplacementFinalizeError != nil) {
    _transientStatusText = @"Recording superseded by newer feedback";
    _transientStatusKind = LFHostTransientStatusKindScreenshot;
    ++_transientStatusGeneration;
    [self updateAudioMuteControl];
    _videoTestSupersededPublished = YES;
    lf_append_test_progress(
        @"video-test: replacement-superseded newer-status=1\n");
  }
#endif
  if (_videoReplacementFinalizeError != nil) {
    NSError *capturedFinalizeError = _videoReplacementFinalizeError;
    _videoReplacementFinalizeError = nil;
    __weak LFHostApplicationDelegate *weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf == nil || strongSelf->_window == nil) {
        return;
      }
      if (strongSelf->_transientStatusGeneration != openingGeneration) {
        return;
      }
      [strongSelf presentVideoRecordingFailure:capturedFinalizeError];
    });
  }
#if defined(LF_MACOS_HOST_TESTING)
  if ((self.testPanelFlow || self.testProfilePlayer || self.testCliRetry ||
       self.testSchedulerRetry || self.testPlayerFullScreen) &&
      _testStaleFrame != nil && _testStaleSession != nil) {
    NSString *openingTitle = _window.title;
    const NSUInteger transitionsBefore = _testFeedbackTransitions;
    const NSUInteger announcementsBefore = _testAccessibilityAnnouncements;
    const BOOL staleAccepted =
        [self handlePresentedFrame:_testStaleFrame
                           session:_testStaleSession
                           attempt:_testStaleAttempt];
    if (staleAccepted || ![_window.title isEqualToString:openingTitle] ||
        _testFeedbackTransitions != transitionsBefore ||
        _testAccessibilityAnnouncements != announcementsBefore) {
      _testFlowFailed = YES;
      lf_append_test_progress(@"test-assertion-failed: stale-presentation-changed-opening-state\n");
    }
  }
#endif
  [self updateOpenAction];
#if defined(LF_MACOS_HOST_TESTING)
  (void)[self verifyOpenActionForTest:@"opening"
                             enabled:NO
                  pressKeyEquivalent:YES
                          activePanel:nil];
#endif
  __weak LFHostApplicationDelegate *weakSelf = self;
  void (^startOpen)(void) = ^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || strongSelf->_closeRequested ||
        strongSelf->_contentAttempt != openAttempt) {
      return;
    }
    __block __weak LFHostSession *weakSession = nil;
#if defined(LF_MACOS_HOST_TESTING)
#if defined(LF_HOST_EXPERIMENTAL_NES)
    if (strongSelf.testNESReplayPath.length > 0U) {
      NSDictionary *context =
          lf_read_nes_replay_context(strongSelf.testNESReplayPath);
      NSString *profileID = nil;
      NSString *coreBuildID = nil;
      if (context == nil ||
          !lf_nes_replay_live_profile_matches(&profileID, &coreBuildID)) {
        strongSelf->_testFlowFailed = YES;
        strongSelf.exitCode = EXIT_FAILURE;
        lf_append_test_progress(
            @"nes-replay: context-or-profile=invalid result=fail\n");
        [strongSelf requestDrainWithCompletion:^{
          [strongSelf->_window performClose:nil];
        }];
        return;
      }
      strongSelf->_testNESReplayContext = context;
      strongSelf->_testNESReplayScenario = context[@"scenario"];
      strongSelf->_testNESReplayCheckpoints = [NSMutableArray array];
      strongSelf->_testNESReplayEvents = [NSMutableArray array];
      strongSelf->_testNESReplayFrames = [NSMutableArray array];
      strongSelf->_testNESReplayObservations = nil;
      strongSelf->_testNESReplayCaptureDirectory = context[@"capture_directory"];
      strongSelf->_testNESReplayProfileID = profileID;
      strongSelf->_testNESReplayCoreBuildID = coreBuildID;
      strongSelf->_testNESReplayAdvanceOrdinal = 0U;
      strongSelf->_testNESReplayEventStage = 0U;
      strongSelf->_testNESReplayEventSequence = 0U;
      strongSelf->_testNESReplayHostCallbackSequence = 0U;
      strongSelf->_testNESReplayExpectedButtons = 0U;
      strongSelf->_testNESReplayGeneration = 0U;
      @synchronized(strongSelf) {
        strongSelf->_testNESReplayFailed = NO;
        strongSelf->_testNESReplayCompleted = NO;
        strongSelf->_testNESReplayGuestCompleted = NO;
        strongSelf->_testNESReplayCapturePublished = NO;
      }
    }
#endif
    BOOL failOutputAllocation = strongSelf->_testFailOutputAllocationOnNextOpen;
    strongSelf->_testFailOutputAllocationOnNextOpen = NO;
    LFHostSessionObserver observer = nil;
    if (strongSelf.testCoreWaveAdmission || strongSelf.testPanelFlow ||
        strongSelf.testProfilePlayer ||
        strongSelf.testPlayerFullScreen || strongSelf.testCliRetry ||
        strongSelf.testSchedulerRetry || strongSelf.testSteadyFailure ||
        strongSelf.testDMGBatteryStage != LFHostTestDMGBatteryStageNone ||
        strongSelf.testDrainMode != LFHostTestDrainModeNone ||
        [strongSelf lf_isFailureDiagnosticsMode]) {
      @synchronized(strongSelf) {
        strongSelf->_testOpenCreateCountBefore = strongSelf->_testInstancesCreated;
        strongSelf->_testOpenLoadCountBefore = strongSelf->_testLoadsStarted;
        strongSelf->_testOpenLoadFinishCountBefore = strongSelf->_testLoadsFinished;
        strongSelf->_testOpenLoadAcceptedCountBefore = strongSelf->_testLoadsAccepted;
        strongSelf->_testOpenBufferCountBefore = strongSelf->_testBuffersAllocated;
        strongSelf->_testOpenDestroyCountBefore = strongSelf->_testInstancesDestroyed;
      }
      __block BOOL destroyed = NO;
      observer = ^(LFHostSessionEvent event, LFHostFrame *frame,
                   NSData *audioSamples, NSUInteger capacity,
                   uint32_t inputButtons) {
        (void)frame;
        (void)audioSamples;
        (void)capacity;
        (void)inputButtons;
        LFHostApplicationDelegate *observerSelf = weakSelf;
        if (observerSelf == nil) {
          return;
        }
        BOOL shouldBlockGuest = NO;
        @synchronized(observerSelf) {
          const BOOL isDrainTest =
              observerSelf.testDrainMode != LFHostTestDrainModeNone;
          const BOOL isBatterySaveTest =
              observerSelf.testDMGBatteryStage !=
              LFHostTestDMGBatteryStageNone;
          const NSUInteger eventOrder =
              isDrainTest ? ++observerSelf->_testDrainEventOrder : 0U;
          const NSUInteger batteryEventOrder = isBatterySaveTest
              ? ++observerSelf->_testDMGBatteryEventOrder
              : 0U;
          if (destroyed &&
              event != LFHostSessionEventInstanceDestroyed &&
              event != LFHostSessionEventOutputBuffersReleased) {
            observerSelf->_testFlowFailed = YES;
            if (observerSelf.testDrainMode ==
                    LFHostTestDrainModeReplacementWindowClose ||
                observerSelf.testDrainMode ==
                    LFHostTestDrainModeReplacementTerminate) {
              lf_append_test_progress([NSString
                  stringWithFormat:
                      @"replacement-observer: event-after-destroy=%lu\n",
                      (unsigned long)event]);
            }
          }
          switch (event) {
            case LFHostSessionEventAdvanceStarted:
              ++observerSelf->_testAdvancesStarted;
              if ((observerSelf.testDrainMode ==
                       LFHostTestDrainModeReplacementWindowClose ||
                   observerSelf.testDrainMode ==
                       LFHostTestDrainModeReplacementTerminate) &&
                  observerSelf->_testAdvancesStarted == 1U) {
                observerSelf->_testDrainAdvanceStartedOrder = eventOrder;
              }
              if ((observerSelf.testPanelFlow || observerSelf.testProfilePlayer ||
                  observerSelf.testPlayerFullScreen ||
                   observerSelf.testCliRetry || observerSelf.testSchedulerRetry ||
                   observerSelf.testSteadyFailure) &&
                  observerSelf->_testAdvancesStarted <= 3U) {
                lf_append_test_progress([NSString
                    stringWithFormat:@"advance-started: count=%lu\n",
                                         (unsigned long)observerSelf->_testAdvancesStarted]);
              }
              if (isDrainTest && observerSelf->_testAdvancesStarted == 2U) {
                observerSelf->_testDrainAdvanceStartedOrder = eventOrder;
                if (observerSelf.testDrainMode ==
                    LFHostTestDrainModeWindowClose ||
                    observerSelf.testDrainMode ==
                        LFHostTestDrainModeTerminate) {
                  shouldBlockGuest =
                      !observerSelf->_testDrainBarrierScheduled;
                }
              }
              break;
            case LFHostSessionEventInstanceCreated:
              ++observerSelf->_testInstancesCreated;
              if (observerSelf.testPlayerFullScreen &&
                  observerSelf->_testFullScreenPhase >= 1U) {
                ++observerSelf->_testFullScreenCreated;
              }
              break;
            case LFHostSessionEventLoadStarted:
              ++observerSelf->_testLoadsStarted;
              if (observerSelf.testPlayerFullScreen &&
                  observerSelf->_testFullScreenPhase >= 1U) {
                ++observerSelf->_testFullScreenLoads;
              }
              if (isDrainTest) {
                ++observerSelf->_testDrainLoadStartedCount;
                observerSelf->_testDrainLoadStartedOrder = eventOrder;
                if (observerSelf.testDrainMode ==
                    LFHostTestDrainModeLoadErrorClose) {
                  shouldBlockGuest =
                      !observerSelf->_testDrainBarrierScheduled;
                }
              }
              break;
            case LFHostSessionEventLoadFinished:
              ++observerSelf->_testLoadsFinished;
              if (isDrainTest) {
                ++observerSelf->_testDrainLoadFinishedCount;
                observerSelf->_testDrainLoadFinishedOrder = eventOrder;
              }
              break;
            case LFHostSessionEventLoadAccepted:
              ++observerSelf->_testLoadsAccepted;
              break;
            case LFHostSessionEventOutputBuffersAllocated:
              ++observerSelf->_testBuffersAllocated;
              break;
            case LFHostSessionEventContentReleased:
              ++observerSelf->_testContentReleased;
              if (isDrainTest) {
                ++observerSelf->_testDrainContentReleasedCount;
                observerSelf->_testDrainContentReleasedOrder = eventOrder;
              }
              break;
            case LFHostSessionEventInstanceDestroyed:
              if (destroyed) {
                observerSelf->_testFlowFailed = YES;
              }
              destroyed = YES;
              ++observerSelf->_testInstancesDestroyed;
              if (isBatterySaveTest) {
                observerSelf->_testDMGBatteryDestroyOrder = batteryEventOrder;
              }
              if (observerSelf.testPlayerFullScreen &&
                  observerSelf->_testFullScreenPhase >= 1U) {
                ++observerSelf->_testFullScreenDestroyed;
              }
              if (isDrainTest) {
                ++observerSelf->_testDrainDestroyCount;
                observerSelf->_testDrainDestroyOrder = eventOrder;
              }
              if (observerSelf.testDrainMode ==
                      LFHostTestDrainModeReplacementWindowClose ||
                  observerSelf.testDrainMode ==
                      LFHostTestDrainModeReplacementTerminate) {
                const LFAudioOutputEvidence audioEvidence =
                    lf_live_audio_output != nil
                        ? [lf_live_audio_output evidence]
                        : (LFAudioOutputEvidence){0};
                observerSelf->_testReplacementAudioQuiescent =
                    audioEvidence.playerStopped &&
                    audioEvidence.engineStopped &&
                    audioEvidence.callbacksQuiescent &&
                    audioEvidence.outstandingBuffers == 0U &&
                    audioEvidence.pendingCallbacks == 0U;
                lf_append_test_progress([NSString
                    stringWithFormat:
                        @"replacement-audio-destroy: player-stopped=%d engine-stopped=%d callbacks-quiescent=%d outstanding=%llu pending=%llu\n",
                        audioEvidence.playerStopped, audioEvidence.engineStopped,
                        audioEvidence.callbacksQuiescent,
                        (unsigned long long)audioEvidence.outstandingBuffers,
                        (unsigned long long)audioEvidence.pendingCallbacks]);
              }
              break;
            case LFHostSessionEventAdvanceFinished:
              if (observerSelf.testCoreWaveAdmission && frame != nil &&
                  audioSamples != nil && observerSelf->_session != nil) {
                const uint32_t sourceChannels =
                    observerSelf->_session.selectedProfileKind ==
                            LFHostProfileKindSMS
                        ? 1U
                        : 2U;
                BOOL audioHasSignal = NO;
                const int16_t *audioScalars = audioSamples.bytes;
                const NSUInteger scalarCount =
                    audioSamples.length / sizeof(int16_t);
                for (NSUInteger sampleIndex = 0U;
                     sampleIndex < scalarCount; ++sampleIndex) {
                  if (audioScalars[sampleIndex] != 0) {
                    audioHasSignal = YES;
                    break;
                  }
                }
                observerSelf->_testCoreWaveAudioFrameValid =
                    frame.audioProducedSamples > 0U &&
                    audioSamples.length >= sizeof(int16_t) * sourceChannels &&
                    audioSamples.length %
                            (sizeof(int16_t) * sourceChannels) == 0U &&
                    frame.audioProducedSamples <=
                        lf_live_audio_output.maximumSampleCount &&
                    audioHasSignal;
              }
              if (observerSelf.testPanelFlow && frame != nil &&
                  frame.generation ==
                      observerSelf->_testReplacementGeneration &&
                  observerSelf->_testSelectJourneyStarted) {
                const BOOL selectAsserted =
                    (inputButtons &
                     LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_SELECT) != 0U;
                if (!observerSelf->_testSelectAssertedAdvance &&
                    selectAsserted) {
                  observerSelf->_testSelectAssertedAdvance = YES;
                  lf_append_test_progress(
                      @"select-menu-test: asserted-advance=observed\n");
                } else if (observerSelf->_testSelectAssertedAdvance &&
                           !observerSelf->_testSelectReleasedAdvance) {
                  if (selectAsserted) {
                    observerSelf->_testFlowFailed = YES;
                    lf_append_test_progress(
                        @"test-assertion-failed: select-not-released-after-one-advance\n");
                  } else {
                    observerSelf->_testSelectReleasedAdvance = YES;
                    lf_append_test_progress(
                        @"select-menu-test: release-advance=observed\n");
                  }
                } else if (observerSelf->_testSelectAwaitingPostResumeRelease) {
                  if (selectAsserted ||
                      !observerSelf->_testSelectPauseValidated ||
                      !observerSelf->_testSelectResumeRequested) {
                    observerSelf->_testFlowFailed = YES;
                  } else {
                    observerSelf->_testSelectAwaitingPostResumeRelease = NO;
                    observerSelf->_testSelectPostResumeRelease = YES;
                    observerSelf->_testSelectJourneyComplete = YES;
                    lf_append_test_progress(
                        @"select-menu-test: action=AppKit asserted=one-advance release=next-advance pause=disabled direct-dispatch=not-queued resume=released result=pass\n");
                  }
                }
              }
              if (isDrainTest) {
                ++observerSelf->_testDrainAdvanceFinishedCount;
                observerSelf->_testDrainAdvanceFinishedOrder = eventOrder;
              }
              break;
            case LFHostSessionEventInputSampled:
              if (observerSelf.testCoreWaveAdmission) {
                if (inputButtons == observerSelf->_testCoreWaveExpectedInput &&
                    observerSelf->_testCoreWaveExpectedInput != 0U &&
                    !observerSelf->_testCoreWaveInputObserved) {
                  observerSelf->_testCoreWaveInputObserved = YES;
                  observerSelf->_testCoreWaveObservedInput = inputButtons;
                  ++observerSelf->_testCoreWaveInputSampleCount;
                } else if (observerSelf->_testCoreWaveInputObserved &&
                           !observerSelf->_testCoreWaveReleaseObserved &&
                           inputButtons == 0U) {
                  observerSelf->_testCoreWaveReleaseObserved = YES;
                  ++observerSelf->_testCoreWaveInputReleaseCount;
                }
                if (observerSelf->_testCoreWaveAwaitingResetPulse &&
                    (inputButtons &
                     LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET) != 0U) {
                  ++observerSelf->_testCoreWaveResetPulseSamples;
                }
              }
              if (observerSelf.testProfilePlayer &&
                  !observerSelf->_productionInputSampled) {
                observerSelf->_productionInputSampled = YES;
                const uint32_t expectedButtons =
                    observerSelf->_session.selectedProfileKind ==
                            LFHostProfileKindDMG
                        ? 0U
                        : UINT32_C(0x0001);
                observerSelf->_productionInputSeedSeen =
                    inputButtons == expectedButtons;
              }
              if (observerSelf.testPlayerFullScreen &&
                  (inputButtons &
                   LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET) != 0U) {
                ++observerSelf->_testFullScreenResetSamples;
              }
              if (isDrainTest &&
                  observerSelf->_testAdvancesStarted == 2U) {
                observerSelf->_testDrainInputSampledOrder = eventOrder;
              }
              if (observerSelf.testDrainMode ==
                      LFHostTestDrainModeReplacementWindowClose ||
                  observerSelf.testDrainMode ==
                      LFHostTestDrainModeReplacementTerminate) {
                observerSelf->_testReplacementSampledMask = inputButtons;
                observerSelf->_testReplacementSampleOrder = eventOrder;
                observerSelf->_testDrainInputSampledOrder = eventOrder;
                observerSelf->_testReplacementInputSampled =
                    observerSelf->_testReplacementExpectedMask != 0U &&
                    inputButtons ==
                        observerSelf->_testReplacementExpectedMask;
              }
              break;
            case LFHostSessionEventCoreAdvanceStarted:
              if (isBatterySaveTest &&
                  observerSelf->_testDMGBatteryFirstAdvanceOrder == 0U) {
                observerSelf->_testDMGBatteryFirstAdvanceOrder =
                    batteryEventOrder;
              }
              if (isDrainTest &&
                  observerSelf->_testAdvancesStarted == 2U) {
                observerSelf->_testDrainCoreAdvanceStartedOrder = eventOrder;
              }
              if (observerSelf.testDrainMode ==
                      LFHostTestDrainModeReplacementWindowClose ||
                  observerSelf.testDrainMode ==
                      LFHostTestDrainModeReplacementTerminate) {
                observerSelf->_testDrainCoreAdvanceStartedOrder = eventOrder;
                shouldBlockGuest =
                    observerSelf->_testReplacementInputSampled &&
                    inputButtons ==
                        observerSelf->_testReplacementExpectedMask &&
                    !observerSelf->_testDrainBarrierScheduled;
              }
              break;
            case LFHostSessionEventOutputBuffersReleased:
              if (isDrainTest) {
                ++observerSelf->_testDrainBuffersReleasedCount;
                observerSelf->_testDrainBuffersReleasedOrder = eventOrder;
              }
              break;
            case LFHostSessionEventFrameInvalidationScheduled:
              break;
            case LFHostSessionEventInputReceived:
            case LFHostSessionEventAudioOutputReady:
            case LFHostSessionEventAudioSubmitted:
              break;
            case LFHostSessionEventBatteryImportFinished:
              observerSelf->_testDMGBatteryImportOrder = batteryEventOrder;
              break;
            case LFHostSessionEventBatteryExportFinished:
              observerSelf->_testDMGBatteryExportOrder = batteryEventOrder;
              break;
          }
          if (shouldBlockGuest) {
            observerSelf->_testDrainBarrierScheduled = YES;
          }
        }
        if (shouldBlockGuest) {
          [observerSelf blockGuestCallForDrainTest];
        }
      };
    }
    if (strongSelf.testProductionView || strongSelf.testNESPlayback ||
        strongSelf.testNESInteraction) {
      __weak LFHostApplicationDelegate *observerSelf = strongSelf;
      observer = ^(LFHostSessionEvent event, LFHostFrame *frame,
                   NSData *audioSamples, NSUInteger capacity,
                   uint32_t inputButtons) {
        (void)frame;
        const char *eventName = NULL;
        switch (event) {
          case LFHostSessionEventAdvanceStarted:
            eventName = "advance-started";
            break;
          case LFHostSessionEventAdvanceFinished:
            eventName = "advance-finished";
            break;
          case LFHostSessionEventInstanceDestroyed:
            eventName = "instance-destroyed";
            break;
          case LFHostSessionEventContentReleased:
            eventName = "content-released";
            break;
          case LFHostSessionEventInstanceCreated:
            eventName = "instance-created";
            break;
          case LFHostSessionEventLoadStarted:
            eventName = "load-started";
            break;
          case LFHostSessionEventLoadFinished:
            eventName = "load-finished";
            break;
          case LFHostSessionEventOutputBuffersAllocated:
            eventName = "output-buffers-allocated";
            break;
          case LFHostSessionEventLoadAccepted:
            eventName = "load-accepted";
            break;
          case LFHostSessionEventInputSampled:
            eventName = "input-sampled";
            break;
          case LFHostSessionEventInputReceived:
            eventName = "input-received";
            break;
          case LFHostSessionEventAudioOutputReady:
            eventName = "audio-output-ready";
            break;
          case LFHostSessionEventAudioSubmitted:
            eventName = "audio-submitted";
            break;
          case LFHostSessionEventCoreAdvanceStarted:
            eventName = "core-advance-started";
            break;
          case LFHostSessionEventOutputBuffersReleased:
            eventName = "output-buffers-released";
            break;
          case LFHostSessionEventFrameInvalidationScheduled:
            eventName = "frame-invalidation-scheduled";
            break;
          case LFHostSessionEventBatteryImportFinished:
            eventName = "battery-import-finished";
            break;
          case LFHostSessionEventBatteryExportFinished:
            eventName = "battery-export-finished";
            break;
        }
        if (eventName != NULL && observerSelf.testProductionView) {
          lf_append_test_progress([NSString
              stringWithFormat:@"session-event=%s\n", eventName]);
        }
        LFHostApplicationDelegate *observedSelf = observerSelf;
        if (observedSelf == nil) {
          return;
        }
#if defined(LF_HOST_EXPERIMENTAL_NES)
        if (observedSelf.testNESReplayPath.length > 0U) {
          LFHostSession *replaySession = weakSession;
          BOOL failed = NO;
          BOOL finished = NO;
          NSUInteger ordinal = 0U;
          uint32_t expectedButtons = 0U;
          uint64_t generation = 0U;
          NSArray<NSDictionary *> *checkpointSnapshot = nil;
          NSDictionary *observations = nil;
          uint64_t replayEventNS = 0U;
          @synchronized(observedSelf) {
            replayEventNS = lf_nes_replay_monotonic_nanoseconds();
            const BOOL replaySessionMatches = replaySession != nil &&
                replaySession == observedSelf->_testNESReplaySession &&
                replaySession == observedSelf->_session;
            if (!replaySessionMatches) {
              observedSelf->_testNESReplayFailed = YES;
            } else if (observedSelf->_testNESReplayGuestCompleted) {
              // The session can continue while AppKit captures the final
              // checkpoint. Keep its invalidation, then ignore later frames.
              if (event != LFHostSessionEventFrameInvalidationScheduled ||
                  frame.sequence > observedSelf->_testNESReplayAdvanceOrdinal) {
                return;
              }
            }
            switch (event) {
              case LFHostSessionEventAdvanceStarted: {
                if (observedSelf->_testNESReplayEventStage != 0U) {
                  observedSelf->_testNESReplayFailed = YES;
                }
                ordinal = ++observedSelf->_testNESReplayAdvanceOrdinal;
                NSArray *steps = observedSelf->_testNESReplayScenario[@"steps"];
                NSDictionary *scheduledStep = nil;
                for (NSDictionary *candidate in steps) {
                  NSNumber *through = candidate[@"through_advance"];
                  if (ordinal <= through.unsignedLongLongValue) {
                    scheduledStep = candidate;
                    break;
                  }
                }
                if (scheduledStep == nil) {
                  observedSelf->_testNESReplayFailed = YES;
                  expectedButtons = 0U;
                } else {
                  expectedButtons =
                      [scheduledStep[@"buttons"] unsignedIntValue];
                }
                observedSelf->_testNESReplayExpectedButtons = expectedButtons;
                observedSelf->_testNESReplayEventStage = 1U;
                if (replayEventNS == 0U ||
                    observedSelf->_testNESReplayEvents.count >= 2048U) {
                  observedSelf->_testNESReplayFailed = YES;
                } else {
                  [observedSelf->_testNESReplayEvents addObject:
                      lf_nes_replay_event_record(
                          ++observedSelf->_testNESReplayEventSequence,
                          @"advance-started", replayEventNS, @(ordinal), nil,
                          nil)];
                }
                if (replaySession != nil) {
                  [replaySession setInputButtons:expectedButtons];
                }
                break;
              }
              case LFHostSessionEventInputSampled:
                if (observedSelf->_testNESReplayEventStage != 1U ||
                    inputButtons !=
                        observedSelf->_testNESReplayExpectedButtons) {
                  observedSelf->_testNESReplayFailed = YES;
                }
                if (observedSelf->_testNESReplayAdvanceOrdinal == 1U) {
                  observedSelf->_productionInputSampled = YES;
                  observedSelf->_productionInputSeedSeen = inputButtons == 0U;
                }
                observedSelf->_testNESReplayEventStage = 2U;
                break;
              case LFHostSessionEventCoreAdvanceStarted:
                if (observedSelf->_testNESReplayEventStage != 2U ||
                    inputButtons !=
                        observedSelf->_testNESReplayExpectedButtons) {
                  observedSelf->_testNESReplayFailed = YES;
                }
                observedSelf->_testNESReplayEventStage = 3U;
                break;
              case LFHostSessionEventAdvanceFinished: {
                ordinal = observedSelf->_testNESReplayAdvanceOrdinal;
                expectedButtons =
                    observedSelf->_testNESReplayExpectedButtons;
                if (observedSelf->_testNESReplayEventStage != 3U ||
                    frame == nil || inputButtons != expectedButtons ||
                    frame.sequence != ordinal || frame.generation == 0U ||
                    replaySession.selectedProfileKind != LFHostProfileKindNES) {
                  observedSelf->_testNESReplayFailed = YES;
                }
                if (frame != nil) {
                  if (observedSelf->_testNESReplayGeneration == 0U) {
                    observedSelf->_testNESReplayGeneration = frame.generation;
                  } else if (observedSelf->_testNESReplayGeneration !=
                             frame.generation) {
                    observedSelf->_testNESReplayFailed = YES;
                  }
                }
                NSArray *steps = observedSelf->_testNESReplayScenario[@"steps"];
                NSUInteger checkpointIndex = NSNotFound;
                for (NSUInteger index = 0U; index < steps.count; ++index) {
                  if ([steps[index][@"through_advance"] unsignedLongLongValue] ==
                      ordinal) {
                    checkpointIndex = index;
                    break;
                  }
                }
                if (checkpointIndex != NSNotFound) {
                  NSDictionary *step = steps[checkpointIndex];
                  NSDictionary *record = lf_nes_replay_checkpoint_record(
                      frame, audioSamples, capacity, ordinal, expectedButtons,
                      step[@"expected"]);
                  if (record == nil ||
                      observedSelf->_testNESReplayCheckpoints.count !=
                          checkpointIndex ||
                      observedSelf->_testNESReplayFrames.count !=
                          2U * checkpointIndex) {
                    observedSelf->_testNESReplayFailed = YES;
                  } else {
                    [observedSelf->_testNESReplayCheckpoints addObject:record];
                    NSDictionary *coreFrame = lf_nes_replay_write_frame(
                        observedSelf->_testNESReplayCaptureDirectory, @"core",
                        checkpointIndex + 1U,
                        frame.displaySurface.rgbaBytes,
                        frame.displaySurface.width,
                        frame.displaySurface.height, replayEventNS, ordinal, nil);
                    if (coreFrame == nil) {
                      observedSelf->_testNESReplayFailed = YES;
                    } else {
                      [observedSelf->_testNESReplayFrames addObject:coreFrame];
                    }
                  }
                }
                observedSelf->_testNESReplayEventStage = 0U;
                const NSUInteger finalAdvance =
                    [steps.lastObject[@"through_advance"] unsignedIntegerValue];
                if (ordinal > finalAdvance ||
                    (ordinal == finalAdvance &&
                     observedSelf->_testNESReplayCheckpoints.count != steps.count)) {
                  observedSelf->_testNESReplayFailed = YES;
                }
                checkpointSnapshot =
                    [observedSelf->_testNESReplayCheckpoints copy];
                generation = observedSelf->_testNESReplayGeneration;
                if (ordinal == finalAdvance &&
                    checkpointSnapshot.count == steps.count &&
                    !observedSelf->_testNESReplayFailed) {
                  observedSelf->_testNESReplayGuestCompleted = YES;
                  observations = @{
                    @"profile_id" : observedSelf->_testNESReplayProfileID,
                    @"core_build_id" : observedSelf->_testNESReplayCoreBuildID,
                    @"generation" : @(generation),
                    @"video_format" : @"rgb24",
                    @"audio_format" : @"pcm_s16le",
                    @"checkpoints" : checkpointSnapshot,
                  };
                  observedSelf->_testNESReplayObservations = observations;
                }
                finished = YES;
                break;
              }
              default:
                break;
            }

            NSString *eventType = nil;
            NSNumber *guestID =
                @(MAX(observedSelf->_testNESReplayAdvanceOrdinal, 1U));
            NSNumber *frameID = nil;
            NSNumber *callbackID = nil;
            if (event == LFHostSessionEventInputReceived) {
              eventType = @"input-received";
            } else if (event == LFHostSessionEventInputSampled) {
              eventType = @"input-sampled";
            } else if (event == LFHostSessionEventCoreAdvanceStarted) {
              eventType = @"core-advance-started";
            } else if (event == LFHostSessionEventAudioOutputReady) {
              eventType = @"audio-output";
              frameID = guestID;
            } else if (event == LFHostSessionEventAudioSubmitted) {
              eventType = @"audio-submitted";
              frameID = guestID;
              callbackID = @(++observedSelf->_testNESReplayHostCallbackSequence);
            } else if (event == LFHostSessionEventAdvanceFinished) {
              eventType = @"advance-completed";
              if (frame != nil) {
                frameID = @(frame.sequence);
              }
            } else if (event == LFHostSessionEventFrameInvalidationScheduled) {
              eventType = @"invalidation-scheduled";
              if (frame != nil) {
                guestID = @(frame.sequence);
                frameID = @(frame.sequence);
              }
              callbackID = @(++observedSelf->_testNESReplayHostCallbackSequence);
            }
            if (eventType != nil) {
              if (replayEventNS == 0U ||
                  observedSelf->_testNESReplayEvents.count >= 2048U) {
                observedSelf->_testNESReplayFailed = YES;
              } else {
                [observedSelf->_testNESReplayEvents addObject:
                    lf_nes_replay_event_record(
                        ++observedSelf->_testNESReplayEventSequence,
                        eventType, replayEventNS, guestID, frameID, callbackID)];
                if (event == LFHostSessionEventAdvanceFinished && frame != nil) {
                  if (observedSelf->_testNESReplayEvents.count >= 2048U) {
                    observedSelf->_testNESReplayFailed = YES;
                  } else {
                    [observedSelf->_testNESReplayEvents addObject:
                        lf_nes_replay_event_record(
                            ++observedSelf->_testNESReplayEventSequence,
                            @"frame-output", replayEventNS, guestID,
                            @(frame.sequence), nil)];
                  }
                }
              }
            }
            if (observedSelf->_testNESReplayFailed) {
              failed = YES;
            }
          }
          if (event == LFHostSessionEventAdvanceStarted && !failed) {
            return;
          }
          if (!finished && !failed) {
            return;
          }
          dispatch_async(dispatch_get_main_queue(), ^{
            LFHostApplicationDelegate *mainSelf = observerSelf;
            if (mainSelf == nil || mainSelf->_session != replaySession ||
                mainSelf->_testNESReplaySession != replaySession) {
              return;
            }
            if (failed) {
              @synchronized(mainSelf) {
                mainSelf->_testNESReplayFailed = YES;
                mainSelf->_testFlowFailed = YES;
                mainSelf.exitCode = EXIT_FAILURE;
              }
              (void)[mainSelf publishNESReplayCaptureStatus:@"incomplete"
                                                forSession:replaySession];
              lf_append_test_progress(
                  @"nes-replay: ordered-events-or-checkpoint=failed\n");
              [mainSelf requestDrainWithCompletion:^{
                [mainSelf->_window performClose:nil];
              }];
              return;
            }
            if (observations != nil) {
              mainSelf->_testNESReplayObservations = observations;
              [mainSelf completeNESReplayIfReadyForSession:replaySession];
            }
          });
          return;
        }
#endif
        if (observedSelf.testNESPlayback || observedSelf.testNESInteraction) {
          if (event == LFHostSessionEventInputSampled &&
              !observedSelf->_productionInputSampled) {
            observedSelf->_productionInputSampled = YES;
            observedSelf->_productionInputSeedSeen = inputButtons == 0U;
          } else if (event == LFHostSessionEventAdvanceFinished && frame != nil &&
                     frame.sequence == 1U) {
            BOOL valid = capacity == 799U && audioSamples != nil &&
                frame.audioProducedSamples >= 798U &&
                frame.audioProducedSamples <= 799U &&
                audioSamples.length ==
                    frame.audioProducedSamples * sizeof(int16_t);
            const int16_t *samples = audioSamples.bytes;
            for (NSUInteger index = 0U; valid &&
                 index < frame.audioProducedSamples; ++index) {
              valid = samples[index] == 0;
            }
            @synchronized(observedSelf) {
              observedSelf->_testNESAudioFrameValid = valid;
            }
            lf_append_test_progress(valid
                ? @"nes-audio: first-frame=mono-s16-48000 samples=798-or-799 capacity=799 silence=pass\n"
                : @"nes-audio: first-frame=invalid\n");
          }
          return;
        }
        if (event != LFHostSessionEventInputSampled) {
          return;
        }
        @synchronized(observedSelf) {
          if (!observedSelf->_productionInputSampled) {
            observedSelf->_productionInputSampled = YES;
#if defined(LF_HOST_PROFILE_PAL)
            observedSelf->_productionInputSeedSeen = inputButtons == 0U;
#else
            observedSelf->_productionInputSeedSeen =
                inputButtons == UINT32_C(0x0001);
#endif
          }
        }
      };
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    LFHostOutputAllocator allocator = nil;
    if (failOutputAllocation) {
      allocator = ^void *(size_t count, size_t size) {
        (void)count;
        (void)size;
        return NULL;
      };
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    const BOOL replacementDrainAudio =
        strongSelf.testDrainMode == LFHostTestDrainModeReplacementWindowClose ||
        strongSelf.testDrainMode == LFHostTestDrainModeReplacementTerminate;
    const BOOL enableAudioOutput =
        !strongSelf.testPanelFlow && !strongSelf.testCliRetry &&
        !strongSelf.testSchedulerRetry &&
        strongSelf.testDMGBatteryStage == LFHostTestDMGBatteryStageNone &&
        (strongSelf.testDrainMode == LFHostTestDrainModeNone ||
         replacementDrainAudio);
#else
    const BOOL enableAudioOutput = YES;
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testProductionView || strongSelf.testProfilePlayer) {
      lf_append_test_progress(@"production-view: audio-init=begin\n");
    }
#endif
    LFAudioOutput *audioOutput = nil;
#if defined(LF_MACOS_HOST_TESTING)
    if (replacementDrainAudio) {
      const BOOL dmgSession =
          [path.pathExtension.lowercaseString isEqualToString:@"gb"];
      audioOutput = [[LFAudioOutput alloc]
          initWithManualRendering:YES
          requirePlaybackEvidence:NO
          lockFreeCheckOverride:nil
          channelCount:dmgSession ? 2U : 1U
          maximumScalarCapacity:dmgSession ? 1608U
                                                       : LF_AUDIO_PROFILE_MAX_FRAMES];
    }
#endif
#if !defined(LF_HOST_DUAL_PROFILE) || defined(LF_HOST_PROFILE_PAL)
    if (enableAudioOutput && audioOutput == nil) {
#if defined(LF_MACOS_HOST_TESTING)
      audioOutput = [[LFAudioOutput alloc]
          initWithManualRendering:NO
          requirePlaybackEvidence:(strongSelf.testProductionView ||
                                  strongSelf.testNESPlayback ||
                                  strongSelf.testNESInteraction)
          lockFreeCheckOverride:nil];
#else
      audioOutput = [[LFAudioOutput alloc] initWithNativeOutput];
#endif
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testProductionView || strongSelf.testProfilePlayer) {
      lf_append_test_progress([NSString
          stringWithFormat:@"production-view: audio-init=returned object=%d\n",
                               audioOutput != nil]);
    }
#endif
    lf_live_audio_output = audioOutput;
#if defined(LF_MACOS_HOST_TESTING)
    LFHostClock clock = nil;
    if (strongSelf.testSchedulerRetry &&
        !strongSelf->_testSchedulerFaultApplied) {
      clock = ^uint64_t{ return UINT64_MAX; };
      strongSelf->_testSchedulerFaultApplied = YES;
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testProductionView || strongSelf.testProfilePlayer) {
      lf_append_test_progress(@"production-view: session-init=begin\n");
    }
#endif
    LFHostFrameHandler frameHandler = ^(LFHostFrame *frame) {
      LFHostApplicationDelegate *frameSelf = weakSelf;
#if defined(LF_MACOS_HOST_TESTING)
      if (frameSelf != nil &&
          (frameSelf.testPanelFlow || frameSelf.testProfilePlayer ||
           frameSelf.testPlayerFullScreen || frameSelf.testCliRetry ||
           frameSelf.testSchedulerRetry) &&
          frame.sequence <= 3U) {
        lf_append_test_progress([NSString
            stringWithFormat:@"session-frame: generation=%llu sequence=%llu\n",
                                 (unsigned long long)frame.generation,
                                 (unsigned long long)frame.sequence]);
      }
#endif
      if (frameSelf == nil || frameSelf->_closeRequested ||
          frameSelf->_session != weakSession) {
        return;
      }
      frameSelf->_activeGeneration = frame.generation;
#if defined(LF_MACOS_HOST_TESTING)
      frameSelf->_testLastGuestSequence = frame.sequence;
#if defined(LF_HOST_EXPERIMENTAL_NES)
      if ((frameSelf.testNESPlayback || frameSelf.testNESInteraction) &&
          frame.sequence > 1U && frame.rawIndices.length == 256U * 240U * 3U) {
        const uint8_t *rgb = frame.rawIndices.bytes;
        BOOL neutral = YES;
        for (size_t offset = 0U; offset < frame.rawIndices.length; offset += 3U) {
          if (rgb[offset] != UINT8_C(0xBA) ||
              rgb[offset + 1U] != UINT8_C(0x31) || rgb[offset + 2U] != 0U) {
            neutral = NO;
            break;
          }
        }
        if (neutral && !frameSelf->_testNESNeutralFrameObserved) {
          frameSelf->_testNESNeutralFrameObserved = YES;
          lf_append_test_progress(
              @"nes-playback: app-frame-neutral=ba3100 observed\n");
        }
      }
#endif
      if (frameSelf.testSteadyFailure && frame.sequence == 1U) {
        LFHostSessionResultMutation rejectNextAdvance =
            ^(lf_run_result *result) {
              if (result != NULL) {
                result->stop_reason = (lf_stop_reason)UINT32_MAX;
                lf_append_test_progress(
                    @"steady-failure-test: second-result=mutated\n");
              }
            };
        if (![frameSelf->_session
                armResultMutationForTesting:rejectNextAdvance]) {
          frameSelf->_testFlowFailed = YES;
          lf_append_test_progress(
              @"test-assertion-failed: steady-result mutation could not be armed\n");
        } else {
          lf_append_test_progress(
              @"steady-failure-test: second-result=armed\n");
        }
      }
      if ((frameSelf.testProductionView || frameSelf.testProfilePlayer) &&
          frame.sequence == 1U) {
        lf_append_test_progress(@"production-view: first-frame\n");
      }
#endif
      [frameSelf->_gameView showFrame:frame];
#if defined(LF_MACOS_HOST_TESTING)
      if (frameSelf.testDMGBatteryStage !=
          LFHostTestDMGBatteryStageNone) {
        [frameSelf beginDMGBatteryCheckpointReadForSession:weakSession];
        if (!frameSelf->_steadyUpdatesStarted) {
          LFHostFrame *hiddenTestFrame = frame;
          dispatch_async(dispatch_get_main_queue(), ^{
            LFHostApplicationDelegate *hiddenTestSelf = weakSelf;
            LFHostSession *hiddenTestSession = weakSession;
            if (hiddenTestSelf == nil || hiddenTestSession == nil ||
                hiddenTestSelf->_session != hiddenTestSession ||
                hiddenTestSelf->_closeRequested ||
                hiddenTestSelf->_steadyUpdatesStarted ||
                hiddenTestSelf->_gameView.presentationHandler == nil) {
              return;
            }
            lf_append_test_progress(
                @"dmg-battery-save: hidden-presentation=begin\n");
            hiddenTestSelf->_gameView.presentationHandler(hiddenTestFrame);
            lf_append_test_progress(
                @"dmg-battery-save: hidden-presentation=complete\n");
          });
        }
      }
#endif
    };
#if defined(LF_MACOS_HOST_TESTING)
    LFHostSession *session = [[LFHostSession alloc]
        initWithFrameHandler:frameHandler
               callbackQueue:dispatch_get_main_queue()
                       clock:clock
                    observer:observer
             outputAllocator:allocator
                 audioOutput:audioOutput];
#else
    LFHostSession *session = [[LFHostSession alloc]
        initWithFrameHandler:frameHandler
               callbackQueue:dispatch_get_main_queue()
                 audioOutput:audioOutput];
#endif
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
    if (strongSelf.testNESInteraction &&
        [path isEqualToString:strongSelf.testNESProfileMismatchPath]) {
      const BOOL mutationConfigured =
          [session configureTestingBeforeOpenWithProfileMutation:
              ^(lf_profile *profile) {
                if (profile != NULL) {
                  profile->video_width += 1U;
                }
              }
              resultMutation:nil contentReader:nil];
      if (!mutationConfigured) {
        strongSelf->_testFlowFailed = YES;
        lf_append_test_progress(
            @"nes-interaction: profile-mismatch-seam=unavailable\n");
      }
    }
#endif
#if defined(LF_HOST_DUAL_PROFILE) && !defined(LF_HOST_PROFILE_PAL)
    if (enableAudioOutput && audioOutput == nil) {
      LFHostAudioOutputFactory outputFactory = ^LFAudioOutput *(
          uint32_t channelCount, size_t maximumScalarCapacity) {
#if defined(LF_MACOS_HOST_TESTING)
        LFAudioOutput *created = [[LFAudioOutput alloc]
            initWithManualRendering:NO
            requirePlaybackEvidence:(strongSelf.testCoreWaveAdmission ||
                                  strongSelf.testProductionView ||
                                  strongSelf.testNESPlayback ||
                                  strongSelf.testNESInteraction)
            lockFreeCheckOverride:nil
                      channelCount:channelCount
             maximumScalarCapacity:maximumScalarCapacity];
#else
        LFAudioOutput *created = [[LFAudioOutput alloc]
            initWithNativeOutputChannelCount:channelCount
                      maximumScalarCapacity:maximumScalarCapacity];
#endif
        if (created != nil) {
          lf_live_audio_output = created;
        }
        return created;
      };
      if (![session configureAudioOutputFactoryBeforeOpen:outputFactory]) {
#if defined(LF_MACOS_HOST_TESTING)
        strongSelf->_testFlowFailed = YES;
#endif
      }
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testProductionView || strongSelf.testProfilePlayer) {
      lf_append_test_progress([NSString
          stringWithFormat:@"production-view: session-init=returned object=%d\n",
                               session != nil]);
    }
#endif
    weakSession = session;
    strongSelf->_session = session;
#if defined(LF_HOST_DIAGNOSTICS)
    /* Watch this open attempt for failure evidence. Production always installs;
       the installed test host installs only for the three failure journeys so
       other journeys keep their own observers. Cleared on open success and after
       a failure record is written. */
    [strongSelf lf_installFailureWitnessForSession:session];
#endif
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
    if (strongSelf.testNESReplayPath.length > 0U) {
      strongSelf->_testNESReplaySession = session;
    }
#endif
    strongSelf->_batterySaveWarningText = nil;
    ++strongSelf->_batterySaveWarningGeneration;
    __weak LFHostApplicationDelegate *batteryOutcomeSelf = strongSelf;
    [session setBatterySaveOutcomeHandler:
        ^(LFHostBatterySaveOutcome outcome, NSError *error) {
          (void)error;
          LFHostApplicationDelegate *outcomeSelf = batteryOutcomeSelf;
          if (outcomeSelf == nil) {
            return;
          }
#if defined(LF_MACOS_HOST_TESTING)
          if (outcomeSelf.testDMGBatteryStage !=
              LFHostTestDMGBatteryStageNone) {
            ++outcomeSelf->_testDMGBatteryOutcomeCount;
          }
#endif
          [outcomeSelf presentBatterySaveOutcome:outcome];
        }];
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testDMGBatteryStage !=
        LFHostTestDMGBatteryStageNone) {
      NSURL *saveRootURL = [NSURL
          fileURLWithPath:strongSelf.testBatterySaveRootPath
              isDirectory:YES];
      if (![session setBatterySaveRootURLForTesting:saveRootURL]) {
        [strongSelf failDMGBatteryRestartTest:
            @"test save root was rejected before open"];
      }
    }
    if (strongSelf.testCoreWaveAdmission) {
      NSURL *saveRootURL = [NSURL
          fileURLWithPath:strongSelf.testBatterySaveRootPath
              isDirectory:YES];
      if (![session setBatterySaveRootURLForTesting:saveRootURL]) {
        [strongSelf failCoreWaveAdmission:@"isolated-save-root-rejected"];
        return;
      }
    }
#endif
    [session setAudioMuted:strongSelf->_audioMuted];
#if defined(LF_MACOS_HOST_TESTING)
    [session setInputButtons:strongSelf.testProductionView
#if defined(LF_HOST_PROFILE_PAL)
                                 ? 0U
#else
                                 ? UINT32_C(0x0001)
#endif
                                 : (strongSelf.testNESPlayback ||
                                    strongSelf.testNESInteraction)
                                       ? 0U
                                       : strongSelf.testProfilePlayer
                                       ? ([path.pathExtension.lowercaseString
                                                 isEqualToString:@"a78"]
                                              ? UINT32_C(0x0001)
                                              : 0U)
                                       : strongSelf->_inputState.buttons];
#else
    [session setInputButtons:strongSelf->_inputState.buttons];
#endif
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
    if (strongSelf.testNESReplayPath.length > 0U &&
        ![session enableReplayEvidenceForTesting]) {
      @synchronized(strongSelf) {
        strongSelf->_testNESReplayFailed = YES;
        strongSelf->_testFlowFailed = YES;
        strongSelf.exitCode = EXIT_FAILURE;
      }
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testSteadyFailure) {
      lf_append_test_progress(@"steady-failure-test: content-open=begin\n");
    }
    if (strongSelf.testProductionView || strongSelf.testProfilePlayer) {
      lf_append_test_progress(@"production-view: open-call=begin\n");
    }
#endif
    void (^openCompletion)(BOOL, NSError *) = ^(BOOL success, NSError *error) {
      LFHostApplicationDelegate *completedSelf = weakSelf;
      if (completedSelf == nil || completedSelf->_session != weakSession ||
          completedSelf->_contentAttempt != openAttempt) {
        return;
      }
#if defined(LF_MACOS_HOST_TESTING)
      if (completedSelf.testSteadyFailure) {
        NSString *errorDomain = error.domain.length > 0U ? error.domain : @"none";
        lf_append_test_progress([NSString
            stringWithFormat:@"steady-failure-test: content-open=completed success=%d domain=%@ code=%ld\n",
                                 success, errorDomain, (long)error.code]);
      }
      if (completedSelf.testProductionView || completedSelf.testProfilePlayer) {
        NSString *errorDomain = error.domain.length > 0U ? error.domain : @"none";
        lf_append_test_progress([NSString
            stringWithFormat:@"production-view: open-completion success=%d error-domain=%@ error-code=%ld\n",
                                 success, errorDomain, (long)error.code]);
      }
#endif
      if (completedSelf->_closeRequested) {
#if defined(LF_MACOS_HOST_TESTING)
        if (completedSelf.testDrainMode ==
            LFHostTestDrainModeLoadErrorClose) {
          const BOOL expectedContentError = !success && error != nil;
          completedSelf->_testDrainErrorSuppressed = expectedContentError;
          if (!expectedContentError) {
            completedSelf->_testFlowFailed = YES;
          }
          lf_append_test_progress(
              [NSString stringWithFormat:
                  @"drain-open-completion: close-requested=1 error-suppressed=%d content-error=%d\n",
                  expectedContentError, expectedContentError]);
        }
#endif
        return;
      }
      completedSelf->_opening = NO;
      if (!success) {
        [completedSelf lf_clearRecordingOpenPending];
      }
#if defined(LF_HOST_CORE_WAVE)
      if (success && lf_reset_reopens_content(weakSession.selectedProfileKind)) {
        completedSelf->_restartContentPath = [path copy];
      }
#endif
      [completedSelf updateOpenAction];
      if (success) {
#if defined(LF_HOST_CORE_WAVE)
        if (consumePending && completedSelf->_genesisSRAMPending &&
            completedSelf->_genesisSRAMSelectionGeneration ==
                selectionGeneration) {
          completedSelf->_genesisSRAMPending = NO;
          ++completedSelf->_genesisSRAMSelectionGeneration;
          [completedSelf updateGenesisRouteMenu];
        }
#endif
#if defined(LF_MACOS_HOST_TESTING)
        if (completedSelf.testDrainMode ==
                LFHostTestDrainModeReplacementWindowClose ||
            completedSelf.testDrainMode ==
                LFHostTestDrainModeReplacementTerminate) {
          [completedSelf pressMappedKeyForReplacementDrainTest];
        }
#endif
#if defined(LF_MACOS_HOST_TESTING)
        if (completedSelf.testPanelFlow || completedSelf.testCliRetry ||
            completedSelf.testSchedulerRetry) {
          lf_append_test_progress(@"open-result: success\n");
        }
#endif
#if defined(LF_HOST_DIAGNOSTICS)
        /* A successful open starts a real playback session; the failure witness
           must not survive into it. */
        [completedSelf lf_resetFailureWitness];
        [completedSelf lf_clearFailureWitnessObserver];
#endif
        return;
      }
      if ([error.domain isEqualToString:LFHostSessionErrorDomain] &&
          error.code == LFHostSessionErrorPlaybackStopped) {
        [completedSelf handlePlaybackEnd:error
                                 session:weakSession
                              generation:0U
                                 attempt:openAttempt];
        return;
      }
#if defined(LF_MACOS_HOST_TESTING)
      if (completedSelf.testPanelFlow || completedSelf.testCliRetry ||
          completedSelf.testSchedulerRetry) {
        lf_append_test_progress([NSString
            stringWithFormat:@"open-result: failure errors=%lu reader=%lu load=%lu allocation=%lu\n",
                                 (unsigned long)completedSelf->_testErrorsShown,
                                 (unsigned long)completedSelf->_testReaderFailures,
                                 (unsigned long)completedSelf->_testLoadFailures,
                                 (unsigned long)completedSelf->_testOutputAllocationFailures]);
      }
      if (completedSelf.testDrainMode ==
          LFHostTestDrainModeLoadErrorClose) {
        const BOOL expectedContentError = !success && error != nil;
        completedSelf->_testDrainErrorSuppressed = expectedContentError;
        if (!expectedContentError) {
          completedSelf->_testFlowFailed = YES;
        }
        NSString *errorDomain = error.domain.length > 0U ? error.domain : @"none";
        lf_append_test_progress([NSString
            stringWithFormat:@"drain-open-completion: close-requested=0 error-suppressed=%d content-error=%d domain=%@ code=%ld\n",
                                 completedSelf->_testDrainErrorSuppressed,
                                 expectedContentError, errorDomain,
                                 (long)error.code]);
        if (expectedContentError) {
          // This case exercises cleanup when the content reader rejects the
          // file before a core instance exists. Start the normal window-close
          // drain directly so the test never leaves a user-facing alert up.
          [completedSelf requestTestDrain:nil];
          return;
        }
      }
#endif
#if defined(LF_MACOS_HOST_TESTING)
      if (completedSelf.testCoreWaveAdmission &&
          completedSelf->_testCoreWaveStep !=
              LFCoreWaveAdmissionStepInvalidAlert) {
        const BOOL sessionError =
            [error.domain isEqualToString:LFHostSessionErrorDomain];
        lf_append_test_progress([NSString stringWithFormat:
            @"core-wave-admission: open-failed index=%lu session-error=%d code=%ld\n",
            (unsigned long)completedSelf->_testCoreWaveSystemIndex,
            sessionError, sessionError ? (long)error.code : 0L]);
        [completedSelf failCoreWaveAdmission:@"unexpected-open-failure"];
        return;
      }
      if (completedSelf.testDMGBatteryStage !=
          LFHostTestDMGBatteryStageNone) {
        [completedSelf failDMGBatteryRestartTest:
            @"selected DMG fixture failed to open"];
        return;
      }
#endif
#if defined(LF_HOST_DIAGNOSTICS)
      /* Write the bounded, session-independent failure record before the alert
         appears, so evidence survives even if the alert is dismissed. */
      [completedSelf recordOpenFailure:error];
#endif
      [completedSelf showOpenError:error];
    };
#if defined(LF_HOST_COLECOLOCO)
    if (colecoBundle != nil) {
      [session openColecoVisionBundleAtPath:path
                                bundleBytes:colecoBundle
                                 completion:openCompletion];
    } else
#endif
#if defined(LF_HOST_CORE_WAVE)
    [session openSelectedContentAtPath:path
                          genesisSRAM:genesisSRAM
                 expectedContentDigest:expectedContentDigest
                expectedConfigurationID:expectedConfigurationID
                             completion:openCompletion];
#elif defined(LF_HOST_DUAL_PROFILE) && !defined(LF_HOST_PROFILE_PAL)
    [session openSelectedContentAtPath:path
                          genesisSRAM:genesisSRAM
                            completion:openCompletion];
#else
    [session openContentAtPath:path completion:openCompletion];
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testSteadyFailure) {
      lf_append_test_progress(@"steady-failure-test: content-open=call-returned\n");
    }
    if (strongSelf.testProductionView || strongSelf.testProfilePlayer) {
      lf_append_test_progress(@"production-view: open-call=returned\n");
    }
#endif
  };
  LFHostSession *previousSession = _session;
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
  if (self.testNESInteraction && previousSession != nil) {
    _testNESPreviousAudioOutput = lf_live_audio_output;
  }
#endif
  if (previousSession != nil) {
    _retiringSession = previousSession;
  }
  _session = nil;
  if (previousSession != nil) {
    __weak LFHostSession *weakRetiringSession = previousSession;
    [previousSession stopWithCompletion:^{
      LFHostApplicationDelegate *completedSelf = weakSelf;
      LFHostSession *retiringSession = weakRetiringSession;
      if (completedSelf != nil &&
          completedSelf->_retiringSession == retiringSession) {
        completedSelf->_retiringSession = nil;
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
        if (completedSelf.testNESInteraction &&
            completedSelf->_testNESPreviousAudioOutput != nil) {
          const LFAudioOutputEvidence evidence =
              completedSelf->_testNESPreviousAudioOutput.evidence;
          const BOOL drained = evidence.playerStopped && evidence.engineStopped &&
              evidence.callbacksQuiescent && evidence.outstandingBuffers == 0U &&
              evidence.pendingCallbacks == 0U;
          completedSelf->_testFlowFailed |= !drained;
          lf_append_test_progress(drained
              ? @"nes-interaction: replacement-audio=drained\n"
              : @"nes-interaction: replacement-audio=not-drained\n");
        }
#endif
      }
      startOpen();
    }];
  } else {
    startOpen();
  }
}
- (void)showOpenError:(NSError *)error {
  [self lf_clearRecordingOpenPending];
  if (_closeRequested || _errorAlert != nil) {
#if defined(LF_MACOS_HOST_TESTING)
    if (self.testDrainMode == LFHostTestDrainModeLoadErrorClose) {
      lf_append_test_progress([NSString
          stringWithFormat:@"drain-error-presentation: suppressed close=%d alert=%d\n",
                               _closeRequested, _errorAlert != nil]);
    }
#endif
    return;
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testProductionView) {
    self.exitCode = 1;
    __weak LFHostApplicationDelegate *weakSelf = self;
    [self requestDrainWithCompletion:^{
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf != nil) {
        [strongSelf->_window performClose:nil];
      }
    }];
    return;
  }
#endif
  _opening = NO;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testSteadyFailure) {
    lf_append_test_progress(@"alert-handling: begin\n");
  }
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
  const NSString *failedContentExtension = _contentBasename.pathExtension;
  const BOOL experimentalNES =
      failedContentExtension.length > 0U &&
      [failedContentExtension caseInsensitiveCompare:@"nes"] == NSOrderedSame;
#else
  const BOOL experimentalNES = NO;
#endif
  [self publishContentFeedback:LFHostContentFeedbackNoContent
                    generation:_contentAttempt
                      basename:nil
                   announcement:NO];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testCliRetry || self.testCoreWaveAdmission) {
    @synchronized(self) {
      const NSUInteger createDelta =
          _testInstancesCreated - _testOpenCreateCountBefore;
      const NSUInteger loadDelta = _testLoadsStarted - _testOpenLoadCountBefore;
      const NSUInteger loadFinishDelta =
          _testLoadsFinished - _testOpenLoadFinishCountBefore;
      const NSUInteger acceptedDelta =
          _testLoadsAccepted - _testOpenLoadAcceptedCountBefore;
      const NSUInteger bufferDelta =
          _testBuffersAllocated - _testOpenBufferCountBefore;
      const NSUInteger contentReleaseDelta =
          _testContentReleased - _testOpenLoadCountBefore;
      const NSUInteger destroyDelta =
          _testInstancesDestroyed - _testOpenDestroyCountBefore;
      if (![error.domain isEqualToString:LFHostSessionErrorDomain]) {
        _testFlowFailed = YES;
      }
      if (loadDelta == 0U) {
        const BOOL noCoreLifecycle =
            createDelta == 0U && loadFinishDelta == 0U &&
            contentReleaseDelta == 0U && destroyDelta == 0U;
        if (!noCoreLifecycle) {
          _testFlowFailed = YES;
        } else if (error.code == LFHostSessionErrorReader &&
                   error.userInfo[NSUnderlyingErrorKey] != nil) {
          ++_testReaderFailures;
        } else if (error.code == LFHostSessionErrorLoad &&
                   error.userInfo[LFHostSessionCoreStatusKey] == nil) {
          // Dual-profile detection rejects malformed or unknown containers
          // before constructing a core instance; count that as a load error.
          ++_testLoadFailures;
        } else {
          _testFlowFailed = YES;
        }
      } else if (createDelta != 1U || loadDelta != 1U ||
                 loadFinishDelta != 1U || destroyDelta != 1U ||
                 contentReleaseDelta != 1U || acceptedDelta > 1U ||
                 bufferDelta > 1U ||
                 ![error.domain isEqualToString:LFHostSessionErrorDomain]) {
        _testFlowFailed = YES;
      } else if (acceptedDelta == 0U && bufferDelta == 0U) {
        if (error.code != LFHostSessionErrorLoad ||
            error.userInfo[LFHostSessionCoreStatusKey] == nil) {
          _testFlowFailed = YES;
        }
        ++_testLoadFailures;
      } else if (acceptedDelta == 1U && bufferDelta == 0U) {
        if (error.code != LFHostSessionErrorOutputAllocation) {
          _testFlowFailed = YES;
        }
        ++_testOutputAllocationFailures;
      } else {
        _testFlowFailed = YES;
      }
      ++_testErrorsShown;
      NSString *errorDomain = error.domain.length > 0U ? error.domain : @"none";
      lf_append_test_progress([NSString
          stringWithFormat:
              @"error-classification: code=%ld domain=%@ create=%lu load=%lu finish=%lu accepted=%lu buffers=%lu released=%lu destroyed=%lu failed=%d\n",
              (long)error.code, errorDomain, (unsigned long)createDelta,
              (unsigned long)loadDelta, (unsigned long)loadFinishDelta,
              (unsigned long)acceptedDelta, (unsigned long)bufferDelta,
              (unsigned long)contentReleaseDelta,
              (unsigned long)destroyDelta, _testFlowFailed]);
      if (_testFlowFailed) {
        lf_append_test_progress([NSString
            stringWithFormat:
                @"test-assertion-failed: open-error-classification code=%ld domain=%@ create=%lu load=%lu finish=%lu accepted=%lu buffers=%lu released=%lu destroyed=%lu\n",
                (long)error.code, errorDomain, (unsigned long)createDelta,
                (unsigned long)loadDelta, (unsigned long)loadFinishDelta,
                (unsigned long)acceptedDelta, (unsigned long)bufferDelta,
                (unsigned long)contentReleaseDelta,
                (unsigned long)destroyDelta]);
      }
      lf_append_test_progress([NSString
          stringWithFormat:@"error-shown: count=%lu reader=%lu load=%lu allocation=%lu\n",
                               (unsigned long)_testErrorsShown,
                               (unsigned long)_testReaderFailures,
                               (unsigned long)_testLoadFailures,
                               (unsigned long)_testOutputAllocationFailures]);
    }
  }
#endif
  NSAlert *alert = [[NSAlert alloc] init];
  const BOOL unsupportedCGB =
      [error.domain isEqualToString:LFHostSessionErrorDomain] &&
      error.code == LFHostSessionErrorUnsupportedCGB;
#if defined(LF_HOST_EXPERIMENTAL_NES)
  NSNumber *coreStatusNumber = error.userInfo[LFHostSessionCoreStatusKey];
  const BOOL hasCoreStatus = [coreStatusNumber isKindOfClass:NSNumber.class];
  const lf_status coreStatus = hasCoreStatus
      ? (lf_status)coreStatusNumber.intValue : LF_INVALID_ARGUMENT;
  const BOOL nesLoadFailure =
      [error.domain isEqualToString:LFHostSessionErrorDomain] &&
      error.code == LFHostSessionErrorLoad;
  const BOOL unsupportedNES = experimentalNES &&
      [error.domain isEqualToString:LFHostSessionErrorDomain] &&
      ((error.code == LFHostSessionErrorProfile && hasCoreStatus &&
        coreStatus == LF_UNSUPPORTED) ||
       (nesLoadFailure && hasCoreStatus && coreStatus == LF_UNSUPPORTED));
  const BOOL refusedNES = experimentalNES &&
      [error.domain isEqualToString:LFHostSessionErrorDomain] &&
      (nesLoadFailure && (!hasCoreStatus ||
                          coreStatus == LF_INVALID_ARGUMENT));
  const BOOL limitExceededNES = experimentalNES && nesLoadFailure &&
      hasCoreStatus && coreStatus == LF_LIMIT_EXCEEDED;
  const BOOL oversizedNES = experimentalNES &&
      [error.domain isEqualToString:LFHostSessionErrorDomain] &&
      error.code == LFHostSessionErrorContentTooLarge;
#else
  const BOOL unsupportedNES = NO;
  const BOOL refusedNES = NO;
  const BOOL limitExceededNES = NO;
  const BOOL oversizedNES = NO;
#endif
  const BOOL genericContentFailure =
      [error.domain isEqualToString:LFHostSessionErrorDomain] &&
      (error.code == LFHostSessionErrorReader ||
       (error.code == LFHostSessionErrorLoad && !experimentalNES));
  const BOOL contentFailure = genericContentFailure || refusedNES;
  NSString *readOrResourceMessage =
      LFHostContentOpenAlertMessage(error, experimentalNES);
  const BOOL playbackFailure =
      [error.domain isEqualToString:LFHostSessionErrorDomain] &&
      (error.code == LFHostSessionErrorAdvance ||
       error.code == LFHostSessionErrorScheduler);
  if (unsupportedCGB) {
    alert.messageText = @"Content not supported";
#if defined(LF_HOST_EXPERIMENTAL_NES)
    alert.informativeText =
        @"This app supports the selected Atari 7800, DMG, and experimental NES profiles. CGB-only content is not supported.";
#else
    alert.informativeText =
        @"This app supports the selected Atari 7800 and DMG profiles. CGB-only content is not supported.";
#endif
  } else if (oversizedNES) {
    alert.messageText = @"Content exceeds limit";
    alert.informativeText =
        @"This file exceeds the Experimental NES 64 MiB content limit. Choose a smaller .nes file and try again.";
  } else if (readOrResourceMessage != nil) {
    alert.messageText = @"Could not open content";
    alert.informativeText = readOrResourceMessage;
  } else if (limitExceededNES) {
    alert.messageText = @"Content exceeds limit";
    alert.informativeText =
        @"The Experimental NES profile could not accept this file within its content limits. Choose a smaller .nes file and try again.";
  } else if (unsupportedNES) {
    alert.messageText = @"Content not supported";
    alert.informativeText =
        @"The requested Experimental NES profile configuration is not supported. Check the selected file and try again.";
  } else if (contentFailure) {
    alert.messageText = @"Could not open content";
#if defined(LF_HOST_EXPERIMENTAL_NES)
    alert.informativeText = experimentalNES
        ? @"The Experimental NES profile could not open this file. Check that it is a complete .nes cartridge and try again."
        : @"The selected content could not be opened. Check that it is supported and try again.";
#else
    alert.informativeText =
        @"The selected content could not be opened. Check that it is supported and try again.";
#endif
  } else if (playbackFailure) {
    alert.messageText = @"Playback could not start";
    alert.informativeText =
        @"The content opened, but playback could not start. Dismiss this message and choose Open… to try again.";
  } else {
    alert.messageText = @"Could not start the session";
    alert.informativeText =
        @"The selected content could not be started. Dismiss this message and choose Open… to try again.";
  }
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testPanelFlow || self.testCliRetry || self.testSchedulerRetry) {
    @synchronized(self) {
      for (NSString *failurePath in self.testFailurePaths) {
        if ([alert.messageText containsString:failurePath] ||
            [alert.informativeText containsString:failurePath]) {
          _testFlowFailed = YES;
        }
      }
      if ([alert.messageText containsString:self.testRetryPath] ||
          [alert.informativeText containsString:self.testRetryPath]) {
        _testFlowFailed = YES;
      }
    }
  }
#endif
  NSURL *failureBundleForAlert = nil;
#if defined(LF_HOST_DIAGNOSTICS)
  failureBundleForAlert = _lastOpenFailureBundleURL;
#endif
  [alert addButtonWithTitle:@"Dismiss Error"];
#if defined(LF_HOST_DIAGNOSTICS)
  if (failureBundleForAlert != nil) {
    /* A recorded failure offers inspect/reveal as a second, dismissible action.
       Dismiss Error stays first. */
    [alert addButtonWithTitle:@"Show Diagnostics"];
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testProfilePlayer) {
#if defined(LF_HOST_EXPERIMENTAL_NES)
    NSString *expectedUnsupportedCGBMessage =
        @"This app supports the selected Atari 7800, DMG, and experimental NES profiles. CGB-only content is not supported.";
#else
    NSString *expectedUnsupportedCGBMessage =
        @"This app supports the selected Atari 7800 and DMG profiles. CGB-only content is not supported.";
#endif
    const BOOL exactUnsupportedError = unsupportedCGB &&
        [error.domain isEqualToString:LFHostSessionErrorDomain] &&
        [alert.messageText isEqualToString:@"Content not supported"] &&
        [alert.informativeText isEqualToString:expectedUnsupportedCGBMessage] &&
        alert.buttons.count == 1U &&
        [alert.buttons.firstObject.title isEqualToString:@"Dismiss Error"];
    if (!exactUnsupportedError) {
      _testFlowFailed = YES;
    } else {
      ++_testProfileErrors;
      lf_append_test_progress(
          @"profile-player: cgb-only=refused retryable-alert=exact\n");
    }
  }
  if (self.testCoreWaveAdmission) {
    const BOOL exactInvalidContentAlert =
        _testCoreWaveStep == LFCoreWaveAdmissionStepInvalidAlert &&
        [error.domain isEqualToString:LFHostSessionErrorDomain] &&
        (error.code == LFHostSessionErrorReader ||
         error.code == LFHostSessionErrorLoad) &&
        [alert.messageText isEqualToString:@"Could not open content"] &&
        [alert.informativeText isEqualToString:
            @"The selected content could not be opened. Check that it is supported and try again."] &&
        alert.buttons.count == 1U &&
        [alert.buttons.firstObject.title isEqualToString:@"Dismiss Error"] &&
        !_gameView.hasFrame &&
        _contentFeedbackState == LFHostContentFeedbackNoContent &&
        [_window.title isEqualToString:@"libfuturo — No content"] &&
        [_window.accessibilityTitle isEqualToString:_window.title];
    _testCoreWaveInvalidAlertPassed = exactInvalidContentAlert;
    _testFlowFailed |= !exactInvalidContentAlert;
    lf_append_test_progress(exactInvalidContentAlert
        ? @"core-wave-admission: invalid-alert=exact,safe,retryable\n"
        : @"core-wave-admission: invalid-alert=failed\n");
  }
  if (self.testSteadyFailure) {
    const BOOL exactPlaybackAlert =
        [error.domain isEqualToString:LFHostSessionErrorDomain] &&
        error.code == LFHostSessionErrorAdvance &&
        [alert.messageText isEqualToString:@"Playback could not start"] &&
        [alert.informativeText isEqualToString:
            @"The content opened, but playback could not start. Dismiss this message and choose Open… to try again."] &&
        alert.buttons.count == 1U &&
        [alert.buttons.firstObject.title isEqualToString:@"Dismiss Error"];
    _testSteadyFailureAlertVerified &= exactPlaybackAlert;
    if (!exactPlaybackAlert) {
      _testFlowFailed = YES;
    } else {
      ++_testErrorsShown;
      lf_append_test_progress(
          @"steady-failure-test: alert=retryable-playback-error\n");
    }
  } else if (self.testPanelFlow || self.testCliRetry || self.testSchedulerRetry) {
    NSString *expectedTitle = contentFailure
                                  ? @"Could not open content"
                              : playbackFailure
                                  ? @"Playback could not start"
                                  : @"Could not start the session";
    NSString *expectedBody = contentFailure
                                 ? @"The selected content could not be opened. Check that it is supported and try again."
                             : playbackFailure
                                 ? @"The content opened, but playback could not start. Dismiss this message and choose Open… to try again."
                                 : @"The selected content could not be started. Dismiss this message and choose Open… to try again.";
    if (![alert.messageText isEqualToString:expectedTitle] ||
        ![alert.informativeText isEqualToString:expectedBody] ||
        alert.buttons.count != 1U ||
        ![alert.buttons.firstObject.title isEqualToString:@"Dismiss Error"]) {
      _testFlowFailed = YES;
    }
  }
#endif
#if defined(LF_MACOS_HOST_TESTING) && defined(LF_HOST_EXPERIMENTAL_NES)
  if (self.testNESInteraction) {
    BOOL categoryMatches = NO;
    NSString *expectedTitle = nil;
    NSString *expectedBody = nil;
    switch (_testNESActiveFailureIndex) {
      case 0U:
        categoryMatches = [error.domain isEqualToString:LFHostSessionErrorDomain] &&
            (error.code == LFHostSessionErrorReader ||
             (error.code == LFHostSessionErrorLoad &&
              (!hasCoreStatus || coreStatus == LF_INVALID_ARGUMENT)));
        expectedTitle = @"Could not open content";
        expectedBody = error.code == LFHostSessionErrorReader
            ? @"The selected file could not be read by the player. Check file access and try again."
            : @"The Experimental NES profile could not open this file. Check that it is a complete .nes cartridge and try again.";
        break;
      case 1U:
        categoryMatches = refusedNES && hasCoreStatus &&
            coreStatus == LF_INVALID_ARGUMENT;
        expectedTitle = @"Could not open content";
        expectedBody = @"The Experimental NES profile could not open this file. Check that it is a complete .nes cartridge and try again.";
        break;
      case 2U:
        categoryMatches = oversizedNES;
        expectedTitle = @"Content exceeds limit";
        expectedBody = @"This file exceeds the Experimental NES 64 MiB content limit. Choose a smaller .nes file and try again.";
        break;
      case 3U:
        categoryMatches = error.code == LFHostSessionErrorProfile &&
            [error.domain isEqualToString:LFHostSessionErrorDomain] &&
            hasCoreStatus && coreStatus == LF_OK;
        expectedTitle = @"Could not start the session";
        expectedBody = @"The selected content could not be started. Dismiss this message and choose Open… to try again.";
        break;
      default:
        categoryMatches = NO;
        break;
    }
    const BOOL safeAlert = categoryMatches &&
        [alert.messageText isEqualToString:expectedTitle] &&
        [alert.informativeText isEqualToString:expectedBody] &&
        alert.buttons.count == 1U &&
        [alert.buttons.firstObject.title isEqualToString:@"Dismiss Error"] &&
        !_gameView.hasFrame &&
        _contentFeedbackState == LFHostContentFeedbackNoContent &&
        [_window.title isEqualToString:@"libfuturo — No content"] &&
        [_window.accessibilityTitle isEqualToString:_window.title];
    _testFlowFailed |= !safeAlert;
    if (safeAlert) ++_testNESErrorsVerified;
    lf_append_test_progress(safeAlert
        ? [NSString stringWithFormat:
              @"nes-interaction: error-alert=exact,safe,retryable index=%lu\n",
              (unsigned long)_testNESActiveFailureIndex]
        : @"nes-interaction: error-alert=failed\n");
  }
#endif
  _errorAlert = alert;
  [self updateOpenAction];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testSchedulerRetry) {
    const NSUInteger createDelta =
        _testInstancesCreated - _testOpenCreateCountBefore;
    const NSUInteger loadDelta = _testLoadsStarted - _testOpenLoadCountBefore;
    const NSUInteger finishDelta =
        _testLoadsFinished - _testOpenLoadFinishCountBefore;
    const NSUInteger acceptedDelta =
        _testLoadsAccepted - _testOpenLoadAcceptedCountBefore;
    const NSUInteger bufferDelta =
        _testBuffersAllocated - _testOpenBufferCountBefore;
    const NSUInteger releasedDelta =
        _testContentReleased - _testOpenLoadCountBefore;
    const NSUInteger destroyDelta =
        _testInstancesDestroyed - _testOpenDestroyCountBefore;
    const BOOL schedulerCleanupPassed =
        error.code == LFHostSessionErrorScheduler &&
        [error.domain isEqualToString:LFHostSessionErrorDomain] &&
        createDelta == 1U && loadDelta == 1U && finishDelta == 1U &&
        acceptedDelta == 1U && bufferDelta == 1U && releasedDelta == 1U &&
        destroyDelta == 1U && !contentFailure && playbackFailure &&
        [alert.messageText isEqualToString:@"Playback could not start"] &&
        [alert.informativeText containsString:@"choose Open…"];
    if (!schedulerCleanupPassed) {
      _testFlowFailed = YES;
      lf_append_test_progress([NSString
          stringWithFormat:@"test-assertion-failed: scheduler-cleanup code=%ld create=%lu load=%lu finish=%lu accepted=%lu buffers=%lu released=%lu destroyed=%lu\n",
                               (long)error.code, (unsigned long)createDelta,
                               (unsigned long)loadDelta,
                               (unsigned long)finishDelta,
                               (unsigned long)acceptedDelta,
                               (unsigned long)bufferDelta,
                               (unsigned long)releasedDelta,
                               (unsigned long)destroyDelta]);
    }
    ++_testSchedulerErrorsShown;
    ++_testErrorsShown;
    lf_append_test_progress([NSString
        stringWithFormat:@"scheduler-error: code=%ld destroyed-before-alert=%lu playback-copy=%d\n",
                             (long)error.code, (unsigned long)destroyDelta,
                             playbackFailure]);
    (void)[self verifyOpenActionForTest:@"scheduler-alert"
                               enabled:NO
                    pressKeyEquivalent:YES
                            activePanel:nil];
  }
#endif
  [self postAccessibilityAnnouncement:alert.messageText
                              priority:NSAccessibilityPriorityHigh];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testCoreWaveAdmission || self.testPanelFlow ||
      self.testProfilePlayer || self.testNESInteraction ||
      self.testCliRetry || self.testSchedulerRetry || self.testSteadyFailure) {
    const BOOL announcementMatches =
        [_testLastAccessibilityAnnouncement isEqualToString:alert.messageText];
    if (!announcementMatches) {
      _testFlowFailed = YES;
    }
  }
#endif
  __weak LFHostApplicationDelegate *weakSelf = self;
  void (^finishErrorDismissal)(NSModalResponse) = ^(NSModalResponse response) {
    (void)response;
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    strongSelf->_errorAlert = nil;
#if defined(LF_HOST_DIAGNOSTICS)
    if (response == NSAlertSecondButtonReturn && failureBundleForAlert != nil) {
      [strongSelf revealDiagnosticsBundleURL:failureBundleForAlert];
    }
#endif
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testSteadyFailure) {
      lf_append_test_progress(@"alert-handling: dismissed\n");
    }
    if (strongSelf.testCoreWaveAdmission || strongSelf.testPanelFlow ||
        strongSelf.testProfilePlayer ||
        strongSelf.testNESInteraction || strongSelf.testCliRetry ||
        strongSelf.testSchedulerRetry || strongSelf.testSteadyFailure) {
      @synchronized(strongSelf) {
        ++strongSelf->_testErrorsDismissed;
      }
    }
#endif
    [strongSelf updateOpenAction];
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testCliRetry && !strongSelf->_testCliRetryPanelShown) {
      strongSelf->_testCliRetryPanelShown = YES;
      [strongSelf showOpenPanel];
    } else if (strongSelf.testSchedulerRetry &&
               !strongSelf->_testSchedulerRetryPanelShown) {
      strongSelf->_testSchedulerRetryPanelShown = YES;
      (void)[strongSelf verifyOpenActionForTest:@"scheduler-dismissed"
                                         enabled:YES
                              pressKeyEquivalent:NO
                                      activePanel:nil];
      [strongSelf showOpenPanel];
    } else if (strongSelf.testSteadyFailure) {
      const BOOL canOpen = [strongSelf canOpenContent];
      const BOOL openEnabled = strongSelf->_openButton.enabled;
      const BOOL noContent =
          strongSelf->_contentFeedbackState == LFHostContentFeedbackNoContent;
      const BOOL notRunning = !strongSelf->_steadyUpdatesRunning;
      const BOOL canOperate = [strongSelf canOperateGame];
      const BOOL canReset = [strongSelf canResetGame];
      const BOOL canSelect = [strongSelf canSelectGame];
      const BOOL canPause = [strongSelf canPauseGame];
      const BOOL actionsDisabled =
          !canOperate && !canReset && !canSelect && !canPause;
      const BOOL retryAvailable =
          canOpen && openEnabled && noContent && notRunning && actionsDisabled;
      strongSelf->_testSteadyFailureRetryVerified = retryAvailable;
      lf_append_test_progress([NSString
          stringWithFormat:
              @"steady-failure-test: retry-state can-open=%d open-enabled=%d no-content=%d not-running=%d operate=%d reset=%d select=%d pause=%d alert-present=%d errors=%lu dismissed=%lu flow-failed=%d\n",
              canOpen, openEnabled, noContent, notRunning, canOperate,
              canReset, canSelect, canPause, strongSelf->_errorAlert != nil,
              (unsigned long)strongSelf->_testErrorsShown,
              (unsigned long)strongSelf->_testErrorsDismissed,
              strongSelf->_testFlowFailed]);
      if (!retryAvailable) {
        strongSelf->_testFlowFailed = YES;
      }
      lf_append_test_progress(retryAvailable
                                  ? @"steady-failure-test: retry=available\n"
                                  : @"test-assertion-failed: steady-failure retry unavailable\n");
      if (retryAvailable) {
        // This mode verifies AppKit state and retry availability, not a
        // completed draw. The failure handler has cleared the game view, so
        // waiting for another presentation would make the test racy.
        strongSelf->_testCloseCompleted = YES;
        strongSelf->_printedSuccess = YES;
      }
      [strongSelf requestDrainWithCompletion:^{
        [strongSelf->_window performClose:nil];
      }];
    } else if (strongSelf.testProfilePlayer &&
               strongSelf->_testProfileErrors == 1U) {
      [strongSelf showOpenPanel];
    } else if (strongSelf.testPanelFlow &&
        strongSelf->_testPanelStep <= strongSelf.testFailurePaths.count + 1U) {
      [strongSelf showOpenPanel];
    } else if (strongSelf.testNESInteraction &&
               strongSelf->_testNESFailureIndex <=
                   strongSelf.testFailurePaths.count) {
      const BOOL retryState =
          strongSelf->_contentFeedbackState == LFHostContentFeedbackNoContent &&
          !strongSelf->_gameView.hasFrame && strongSelf->_openButton.enabled &&
          strongSelf->_openMenuItem.isEnabled &&
          strongSelf->_window.firstResponder == strongSelf->_gameView;
      strongSelf->_testFlowFailed |= !retryState;
      lf_append_test_progress(retryState
          ? @"nes-interaction: dismissed=blank,open-enabled,focus-restored\n"
          : @"nes-interaction: dismissal-state=failed\n");
      [strongSelf showOpenPanel];
    } else if (strongSelf.testCoreWaveAdmission &&
               strongSelf->_testCoreWaveInvalidAlertPassed) {
      const BOOL retryReady =
          strongSelf->_contentFeedbackState == LFHostContentFeedbackNoContent &&
          !strongSelf->_gameView.hasFrame &&
          strongSelf->_window.firstResponder == strongSelf->_gameView &&
          strongSelf->_openButton.enabled &&
          strongSelf->_openMenuItem.isEnabled;
      strongSelf->_testFlowFailed |= !retryReady;
      lf_append_test_progress(retryReady
          ? @"core-wave-admission: invalid-alert=dismissed,retry-enabled result=pass\n"
          : @"core-wave-admission: invalid-alert-retry=failed\n");
      strongSelf->_testCoreWaveStep = LFCoreWaveAdmissionStepSMSReady;
      [strongSelf showOpenPanel];
    }
#endif
    [strongSelf restoreGameViewFocus];
  };
#if defined(LF_MACOS_HOST_TESTING)
  const BOOL quietRetryTest =
      self.testPanelFlow || self.testCliRetry || self.testSchedulerRetry ||
      self.testSteadyFailure;
  if (quietRetryTest) {
    // These checks assert the exact alert model and retry transition across
    // many error types. Keep the AppKit alert presentation in the profile
    // journey test, which covers the real CGB refusal UI once, and simulate
    // dismissal here to avoid repeatedly surfacing sheets during automation.
    lf_append_test_progress(
        @"test-alert: copy=validated native-sheet=suppressed dismiss=simulated\n");
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(250U * NSEC_PER_MSEC)),
                   dispatch_get_main_queue(), ^{
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf == nil || strongSelf->_errorAlert != alert ||
          alert.buttons.count != 1U ||
          ![alert.buttons.firstObject.title isEqualToString:@"Dismiss Error"]) {
        return;
      }
      finishErrorDismissal(NSAlertFirstButtonReturn);
    });
    return;
  }
#endif
  [alert beginSheetModalForWindow:_window
                completionHandler:finishErrorDismissal];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testProfilePlayer || self.testNESInteraction ||
      self.testCoreWaveAdmission) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(250U * NSEC_PER_MSEC)),
                   dispatch_get_main_queue(), ^{
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf == nil || strongSelf->_errorAlert != alert ||
          alert.buttons.count == 0U) {
        return;
      }
      [alert.buttons.firstObject performClick:nil];
    });
  }
#endif
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
  (void)sender;
  return YES;
}
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
#if defined(LF_HOST_DIAGNOSTICS)
  /* Finalize before the close-ready short circuit below. The red-button close
     path sets _closeReady and then terminates, so a normal window close would
     otherwise leave an active capture INCOMPLETE. finalizeDiagnosticsWithReason:
     is idempotent (it clears _diagnosticsActive), so a later Cmd-Q still works. */
  if (_diagnosticsActive) {
    [self finalizeDiagnosticsWithReason:LFHostDiagnosticsStopQuit
                                 status:@"complete"
                               announce:NO
                                 reveal:YES
                          clearObserver:YES];
#if defined(LF_MACOS_HOST_TESTING)
    if (self.testDiagnosticsMode == LFHostTestDiagnosticsModeQuitFinalize ||
        self.testDiagnosticsMode == LFHostTestDiagnosticsModeCloseFinalize) {
      const BOOL passed =
          _diagnosticsLastFinalizeSucceeded &&
          [self diagnosticsBundleIsCompleteAtURL:_diagnosticsLastBundleURL
                                  expectedStatus:@"complete"];
      if (passed) {
        (void)lf_write_diagnostics_test_result(lf_test_result_path,
                                               _diagnosticsTestModeName);
      } else {
        self.exitCode = EXIT_FAILURE;
      }
    }
#endif
  }
#endif
  if (_closeReady) {
    return NSTerminateNow;
  }
  if (_terminationReplyPending) {
    return NSTerminateLater;
  }
  _terminationReplyPending = YES;
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDrainMode ==
      LFHostTestDrainModeReplacementTerminate) {
    _testDrainTerminationDeferred = YES;
    lf_append_test_progress(
        @"replacement-quit: disposition=NSTerminateLater pending=1\n");
  }
#endif
  __weak LFHostApplicationDelegate *weakSelf = self;
  [self requestDrainWithCompletion:^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
#if defined(LF_MACOS_HOST_TESTING)
    if (strongSelf.testDrainMode ==
        LFHostTestDrainModeReplacementTerminate) {
      @synchronized(strongSelf) {
        ++strongSelf->_testDrainTerminationReplyCount;
        strongSelf->_testDrainTerminationReplyOrder =
            ++strongSelf->_testDrainEventOrder;
      }
      lf_append_test_progress(
          @"replacement-quit: reply=affirmative count=1\n");
    }
#endif
    [sender replyToApplicationShouldTerminate:YES];
  }];
  return NSTerminateLater;
}
- (void)applicationWillTerminate:(NSNotification *)notification {
  (void)notification;
#if defined(LF_MACOS_HOST_TESTING)
  if (!_videoTestFinished &&
      (self.testVideoMode == LFHostTestVideoModeQuit ||
       self.testVideoMode == LFHostTestVideoModeQuitStarting ||
       self.testVideoMode == LFHostTestVideoModeClose)) {
    [self finishVideoQuitTest];
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  _testDrainApplicationWillTerminate =
      self.testDrainMode != LFHostTestDrainModeNone;
#endif
  [_inputState stopObserving];
  _latestPresentedFrame = nil;
  [_gameView clearFrame];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testDrainMode != LFHostTestDrainModeNone) {
    if (![self finishDrainTest] ||
        !lf_write_test_result(lf_test_result_path)) {
      exit(EXIT_FAILURE);
    }
    (void)fputs(lf_test_result_marker(), stdout);
    (void)fflush(stdout);
    exit(EXIT_SUCCESS);
  }
#endif
}
- (BOOL)windowShouldClose:(NSWindow *)sender {
  (void)sender;
  if (_closeReady) {
#if defined(LF_MACOS_HOST_TESTING)
    if (self.closeAfterPresentations > 0U && !_printedSuccess) {
      const BOOL visible = _window.isVisible;
      const BOOL focused = _window.firstResponder == _gameView;
      const BOOL presented =
          _gameView.completedPresentations >= self.closeAfterPresentations;
      if (self.testProfilePlayer || self.testPlayerFullScreen) {
        lf_append_test_progress([NSString
            stringWithFormat:
                @"test-close-check: visible=%d focus=%d presentations=%llu required=%lu\n",
                visible, focused,
                (unsigned long long)_gameView.completedPresentations,
                (unsigned long)self.closeAfterPresentations]);
      }
      if (!visible || !focused || !presented) {
        self.exitCode = 1;
        return YES;
      }
      _printedSuccess = YES;
      _testCloseCompleted = YES;
    }
#endif
    return YES;
  }
  if (!_closeRequested) {
    __weak LFHostApplicationDelegate *weakSelf = self;
    [self requestDrainWithCompletion:^{
        LFHostApplicationDelegate *strongSelf = weakSelf;
        if (strongSelf == nil) {
          return;
        }
#if defined(LF_MACOS_HOST_TESTING)
        if (strongSelf.testDrainMode ==
            LFHostTestDrainModeLoadErrorClose) {
          dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                       (int64_t)(50U * NSEC_PER_MSEC)),
                         dispatch_get_main_queue(), ^{
            [strongSelf->_window performClose:nil];
          });
        } else {
          [strongSelf->_window performClose:nil];
        }
#else
        [strongSelf->_window performClose:nil];
#endif
      }];
  }
  return NO;
}
#if defined(LF_MACOS_HOST_TESTING)
- (void)beginDMGBatteryCheckpointReadForSession:(LFHostSession *)session {
  if (session == nil || session != _session || _closeRequested ||
      _testDMGBatteryClosing || _testDMGBatteryReadPending) {
    return;
  }
  _testDMGBatteryReadPending = YES;
  __weak LFHostApplicationDelegate *weakSelf = self;
  [session copyBatteryMediaForTestingWithCompletion:
      ^(NSData *payload, NSString *mediaIdentity, NSUInteger mediaExtent) {
        LFHostApplicationDelegate *strongSelf = weakSelf;
        if (strongSelf == nil) {
          return;
        }
        strongSelf->_testDMGBatteryReadPending = NO;
        if (strongSelf->_session != session ||
            strongSelf->_testDMGBatteryClosing ||
            strongSelf->_closeRequested) {
          return;
        }
        if (payload.length != LFHostBatterySaveDMGExtent ||
            mediaExtent != LFHostBatterySaveDMGExtent ||
            ![mediaIdentity isEqualToString:LFHostBatterySaveMediaIdentity]) {
          [strongSelf failDMGBatteryRestartTest:
              @"live DMG battery media had the wrong identity or extent"];
          return;
        }
        const uint8_t *bytes = payload.bytes;
        for (NSUInteger index = 1U; index < payload.length; ++index) {
          if (bytes[index] != UINT8_C(0xFF)) {
            [strongSelf failDMGBatteryRestartTest:
                @"guest changed a battery byte outside the independent fixture oracle"];
            return;
          }
        }
        const NSUInteger expectedCheckpoint =
            strongSelf.testDMGBatteryStage ==
                    LFHostTestDMGBatteryStageFirstProcess
                ? 1U
                : 2U;
        if (bytes[0] > expectedCheckpoint) {
          [strongSelf failDMGBatteryRestartTest:
              @"guest advanced past the expected independent checkpoint"];
          return;
        }
        if (bytes[0] != expectedCheckpoint) {
          return;
        }
        strongSelf->_testDMGBatteryCheckpoint = bytes[0];
        strongSelf->_testDMGBatteryClosing = YES;
        strongSelf->_testCloseCompleted = YES;
        strongSelf->_printedSuccess = YES;
        lf_append_test_progress([NSString
            stringWithFormat:
                @"dmg-battery-save: checkpoint=%lu stage=%lu observed=pass\n",
                (unsigned long)bytes[0],
                (unsigned long)strongSelf.testDMGBatteryStage]);
        [strongSelf requestDrainWithCompletion:^{
          if (strongSelf->_window != nil) {
            [strongSelf->_window performClose:nil];
          }
        }];
      }];
}

- (void)failDMGBatteryRestartTest:(NSString *)reason {
  if (_testDMGBatteryClosing || _window == nil) {
    return;
  }
  _testFlowFailed = YES;
  _testDMGBatteryClosing = YES;
  _testCloseCompleted = YES;
  _printedSuccess = YES;
  lf_append_test_progress([NSString
      stringWithFormat:@"dmg-battery-save: failed reason=%@\n",
                           reason != nil ? reason : @"unknown"]);
  __weak LFHostApplicationDelegate *weakSelf = self;
  [self requestDrainWithCompletion:^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf != nil && strongSelf->_window != nil) {
      [strongSelf->_window performClose:nil];
    }
  }];
}
#endif
- (void)windowWillClose:(NSNotification *)notification {
  (void)notification;
#if defined(LF_MACOS_HOST_TESTING)
  _testDrainWindowClosed =
      self.testDrainMode != LFHostTestDrainModeNone;
#endif
  [_inputState stopObserving];
#if defined(LF_MACOS_HOST_TESTING)
  if (self.testProductionView) {
    const BOOL audioPlayed = [lf_live_audio_output hasDataPlayedBack];
    lf_append_test_progress([NSString
        stringWithFormat:@"production-view: window-will-close close-completed=%d view-passed=%d audio-played=%d\n",
                             _testCloseCompleted,
                             lf_test_production_view_passed, audioPlayed]);
  }
#endif
#if defined(LF_MACOS_HOST_TESTING)
  if ((self.closeAfterPresentations > 0U || self.testCoreWaveAdmission ||
       self.testDMGBatteryStage != LFHostTestDMGBatteryStageNone) &&
      _testCloseCompleted) {
    if (self.testPanelFlow || self.testCliRetry || self.testSchedulerRetry) {
      lf_append_test_progress([NSString
          stringWithFormat:@"window-close: presentations=%llu errors=%lu dismissed=%lu selections=%lu\n",
                               (unsigned long long)_gameView.completedPresentations,
                               (unsigned long)_testErrorsShown,
                               (unsigned long)_testErrorsDismissed,
                               (unsigned long)_testSelections]);
    }
    if (lf_test_panel_flow) {
      lf_append_test_progress(@"window-close: panel-oracle=begin\n");
      BOOL countersMatch = NO;
      @synchronized(self) {
        // Profile-detection errors stop before core creation; only the output
        // allocation failure and successful retry create sessions here.
        countersMatch =
            !_testFlowFailed && _testPanelCancels == 1U && _testCancelWasIdle &&
            _testReplacementCancelStarted &&
            _testReplacementCancelCompleted &&
            _testReplacementCancelPassed &&
            _testErrorsShown == self.testFailurePaths.count &&
            _testErrorsDismissed == self.testFailurePaths.count &&
            _testSelections == self.testFailurePaths.count + 1U &&
            _testReaderFailures == 6U && _testLoadFailures == 2U &&
            _testOutputAllocationFailures == 1U &&
            _testInstancesCreated == 2U && _testLoadsStarted == 2U &&
            _testLoadsFinished == 2U && _testLoadsAccepted == 2U &&
            _testContentReleased == 2U && _testBuffersAllocated == 1U &&
            _testInstancesDestroyed == 2U && _testAdvancesStarted >= 2U &&
            _testSelectJourneyComplete && _testSelectAssertedAdvance &&
            _testSelectReleasedAdvance && _testSelectPauseValidated &&
            _testSelectPostResumeRelease && _testSelectResumeRequested;
      }
      lf_append_test_progress(countersMatch
                                  ? @"window-close: panel-oracle=pass\n"
                                  : @"window-close: panel-oracle=fail\n");
      if (!countersMatch) {
        lf_append_test_progress([NSString
            stringWithFormat:
                @"window-close: panel-counts failed=%d cancels=%lu idle=%d replacement=%d/%d/%d errors=%lu dismissed=%lu selections=%lu reader=%lu load=%lu allocation=%lu created=%lu started=%lu finished=%lu accepted=%lu released=%lu buffers=%lu destroyed=%lu advances=%lu select=%d/%d/%d/%d/%d/%d\n",
                _testFlowFailed, (unsigned long)_testPanelCancels,
                _testCancelWasIdle, _testReplacementCancelStarted,
                _testReplacementCancelCompleted,
                _testReplacementCancelPassed,
                (unsigned long)_testErrorsShown,
                (unsigned long)_testErrorsDismissed,
                (unsigned long)_testSelections,
                (unsigned long)_testReaderFailures,
                (unsigned long)_testLoadFailures,
                (unsigned long)_testOutputAllocationFailures,
                (unsigned long)_testInstancesCreated,
                (unsigned long)_testLoadsStarted,
                (unsigned long)_testLoadsFinished,
                (unsigned long)_testLoadsAccepted,
                (unsigned long)_testContentReleased,
                (unsigned long)_testBuffersAllocated,
                (unsigned long)_testInstancesDestroyed,
                (unsigned long)_testAdvancesStarted,
                _testSelectJourneyComplete, _testSelectAssertedAdvance,
                _testSelectReleasedAdvance, _testSelectPauseValidated,
                _testSelectPostResumeRelease, _testSelectResumeRequested]);
        (void)fprintf(stderr, "native host open retry: flow oracle failed\n");
        exit(EXIT_FAILURE);
      }
    } else if (lf_test_cli_retry) {
      @synchronized(self) {
        // The initial malformed profile is rejected before core creation;
        // the successful retry is the only session in this journey.
        const BOOL countersMatch =
            !_testFlowFailed && _testCliRetryPanelShown &&
            _testErrorsShown == 1U && _testErrorsDismissed == 1U &&
            _testSelections == 1U && _testReaderFailures == 0U &&
            _testLoadFailures == 1U && _testOutputAllocationFailures == 0U &&
            _testInstancesCreated == 1U && _testLoadsStarted == 1U &&
            _testLoadsFinished == 1U && _testLoadsAccepted == 1U &&
            _testContentReleased == 1U && _testBuffersAllocated == 1U &&
            _testInstancesDestroyed == 1U && _testAdvancesStarted >= 2U;
        if (!countersMatch) {
          (void)fprintf(stderr, "native host CLI retry: flow oracle failed\n");
          exit(EXIT_FAILURE);
        }
      }
    } else if (lf_test_scheduler_retry) {
      @synchronized(self) {
        const BOOL countersMatch =
            !_testFlowFailed && _testSchedulerRetryPanelShown &&
            _testSchedulerRetryReadyCount == 1U &&
            _testSchedulerErrorsShown == 1U && _testReadyTransitions == 2U &&
            _testErrorsShown == 1U && _testErrorsDismissed == 1U &&
            _testSelections == 1U && _testInstancesCreated == 2U &&
            _testLoadsStarted == 2U && _testLoadsFinished == 2U &&
            _testLoadsAccepted == 2U && _testContentReleased == 2U &&
            _testBuffersAllocated == 2U && _testInstancesDestroyed == 2U &&
            _testAdvancesStarted >= 3U &&
            _contentFeedbackState == LFHostContentFeedbackReady &&
            [_window.title containsString:@"Ready:"];
        if (!countersMatch) {
          (void)fprintf(stderr,
                        "native host scheduler retry: flow oracle failed\n");
          exit(EXIT_FAILURE);
        }
      }
    } else if (lf_test_steady_failure) {
      @synchronized(self) {
        const BOOL countersMatch =
            !_testFlowFailed && _testSteadyFailureAlertVerified &&
            _testSteadyFailureRetryVerified && _testErrorsShown == 1U &&
            _testErrorsDismissed == 1U && _testInstancesCreated == 1U &&
            _testLoadsStarted == 1U && _testLoadsFinished == 1U &&
            _testLoadsAccepted == 1U && _testContentReleased == 1U &&
            _testBuffersAllocated == 1U && _testInstancesDestroyed == 1U &&
            _testAdvancesStarted >= 2U &&
            _contentFeedbackState == LFHostContentFeedbackNoContent &&
            !_steadyUpdatesRunning && ![self canOperateGame] &&
            ![self canResetGame] && ![self canSelectGame] &&
            ![self canPauseGame];
        if (!countersMatch) {
          (void)fprintf(stderr,
                        "native host steady failure: retry oracle failed errors=%lu dismissed=%lu created=%lu destroyed=%lu advances=%lu failed=%d\n",
                        (unsigned long)_testErrorsShown,
                        (unsigned long)_testErrorsDismissed,
                        (unsigned long)_testInstancesCreated,
                        (unsigned long)_testInstancesDestroyed,
                        (unsigned long)_testAdvancesStarted,
                        _testFlowFailed);
          exit(EXIT_FAILURE);
        }
      }
    } else if (lf_test_profile_player) {
      @synchronized(self) {
        const BOOL countersMatch =
            !_testFlowFailed && _testProfileErrors == 1U &&
            _testErrorsDismissed == 1U && _testProfileOpenPanels == 4U &&
            _testOpenPanelRequests == 5U &&
            _testProfileReplacementStarted &&
            _testProfileReplacementCancelPassed &&
            _testProfileReadyCount == 3U && _testProfileFinalDMGReady &&
            _testInstancesCreated == 3U && _testLoadsStarted == 3U &&
            _testLoadsFinished == 3U && _testLoadsAccepted == 3U &&
            _testContentReleased == 3U && _testBuffersAllocated == 3U &&
            _testInstancesDestroyed == 3U && _testAdvancesStarted >= 4U &&
            _inputState.buttons == 0U;
        if (!countersMatch) {
          lf_append_test_progress([NSString
              stringWithFormat:
                  @"profile-player: oracle-failed panels=%lu requested=%lu errors=%lu dismissed=%lu ready=%lu created=%lu loads=%lu finished=%lu accepted=%lu released=%lu buffers=%lu destroyed=%lu advances=%lu input=%u failed=%d\n",
                  (unsigned long)_testProfileOpenPanels,
                  (unsigned long)_testOpenPanelRequests,
                  (unsigned long)_testProfileErrors,
                  (unsigned long)_testErrorsDismissed,
                  (unsigned long)_testProfileReadyCount,
                  (unsigned long)_testInstancesCreated,
                  (unsigned long)_testLoadsStarted,
                  (unsigned long)_testLoadsFinished,
                  (unsigned long)_testLoadsAccepted,
                  (unsigned long)_testContentReleased,
                  (unsigned long)_testBuffersAllocated,
                  (unsigned long)_testInstancesDestroyed,
                  (unsigned long)_testAdvancesStarted,
                  _inputState.buttons, _testFlowFailed]);
          (void)fprintf(stderr,
                        "native profile player: flow oracle failed panels=%lu requested=%lu errors=%lu dismissed=%lu ready=%lu created=%lu loads=%lu destroyed=%lu advances=%lu failed=%d\n",
                        (unsigned long)_testProfileOpenPanels,
                        (unsigned long)_testOpenPanelRequests,
                        (unsigned long)_testProfileErrors,
                        (unsigned long)_testErrorsDismissed,
                        (unsigned long)_testProfileReadyCount,
                        (unsigned long)_testInstancesCreated,
                        (unsigned long)_testLoadsStarted,
                        (unsigned long)_testInstancesDestroyed,
                        (unsigned long)_testAdvancesStarted,
                        _testFlowFailed);
          exit(EXIT_FAILURE);
        }
      }
    } else if (lf_test_player_full_screen) {
      @synchronized(self) {
        const BOOL countersMatch =
            !_testFlowFailed && !_testFullScreenFailed &&
            _testFullScreenPhase == 5U && _testFullScreenCreated == 0U &&
            _testFullScreenLoads == 0U && _testFullScreenDestroyed == 1U &&
            _testFullScreenResetSamples == 0U &&
            _testInstancesCreated == 1U && _testLoadsStarted == 1U &&
            _testLoadsFinished == 1U && _testLoadsAccepted == 1U &&
            _testContentReleased == 1U && _testBuffersAllocated == 1U &&
            _testInstancesDestroyed == 1U && _testAdvancesStarted >= 4U;
        if (!countersMatch) {
          (void)fprintf(stderr,
                        "native full-screen: continuity oracle failed phase=%lu create=%lu load=%lu destroy=%lu reset=%lu advances=%lu failed=%d\n",
                        (unsigned long)_testFullScreenPhase,
                        (unsigned long)_testInstancesCreated,
                        (unsigned long)_testLoadsStarted,
                        (unsigned long)_testInstancesDestroyed,
                        (unsigned long)_testFullScreenResetSamples,
                        (unsigned long)_testAdvancesStarted,
                        _testFullScreenFailed);
          exit(EXIT_FAILURE);
        }
      }
    }
    if (lf_test_core_wave_admission) {
      const NSUInteger failedOpenCount =
          _testReaderFailures + _testLoadFailures;
      const BOOL lifecyclePassed =
          _testInstancesCreated == 7U && _testLoadsStarted == 7U &&
          _testLoadsFinished == 7U && _testLoadsAccepted == 7U &&
          _testContentReleased == 7U && _testBuffersAllocated == 7U &&
          _testInstancesDestroyed == 7U && _testAdvancesStarted >= 8U;
      const BOOL flowPassed =
          !_testFlowFailed && _testCloseCompleted &&
          _testCoreWaveOpenPanelRequests == 7U &&
          _testCoreWaveSelections == 5U && _testCoreWaveCancels == 2U &&
          _testErrorsShown == 1U && _testErrorsDismissed == 1U &&
          failedOpenCount == 1U &&
          _testCoreWaveCaptureCount == 4U &&
          _testCoreWaveInputSampleCount == 4U &&
          _testCoreWaveInputReleaseCount == 4U &&
          _testCoreWaveFocusPassed && _testCoreWavePausePassed &&
          _testCoreWaveInvalidAlertPassed &&
          _testCoreWaveReplacementCancelPassed &&
          _testCoreWaveGenesisLinearVerified &&
          _testCoreWaveGenesisSRAMVerified &&
          _testCoreWaveGenesisSRAMFinalStatePassed &&
          _testCoreWaveResetCount == 4U &&
          _testCoreWaveResetPulseSamples == 1U &&
          _inputState.buttons == 0U && _openPanel == nil &&
          _errorAlert == nil && !_opening && lifecyclePassed;
      lf_append_test_progress(flowPassed
          ? @"core-wave-admission: close-oracle=picker,presentations,input,focus,pause,reset,lifecycle pass\n"
          : @"core-wave-admission: close-oracle=failed\n");
      if (!flowPassed) {
        lf_append_test_progress([NSString
            stringWithFormat:
                @"core-wave-admission: close-counts panels=%lu selections=%lu cancels=%lu errors=%lu/%lu failures=%lu captures=%lu input=%lu/%lu resets=%lu reset-pulses=%lu lifecycle=%lu/%lu/%lu/%lu/%lu/%lu/%lu advances=%lu flow-failed=%d\n",
                (unsigned long)_testCoreWaveOpenPanelRequests,
                (unsigned long)_testCoreWaveSelections,
                (unsigned long)_testCoreWaveCancels,
                (unsigned long)_testErrorsShown,
                (unsigned long)_testErrorsDismissed,
                (unsigned long)failedOpenCount,
                (unsigned long)_testCoreWaveCaptureCount,
                (unsigned long)_testCoreWaveInputSampleCount,
                (unsigned long)_testCoreWaveInputReleaseCount,
                (unsigned long)_testCoreWaveResetCount,
                (unsigned long)_testCoreWaveResetPulseSamples,
                (unsigned long)_testInstancesCreated,
                (unsigned long)_testLoadsStarted,
                (unsigned long)_testLoadsFinished,
                (unsigned long)_testLoadsAccepted,
                (unsigned long)_testContentReleased,
                (unsigned long)_testBuffersAllocated,
                (unsigned long)_testInstancesDestroyed,
                (unsigned long)_testAdvancesStarted,
                _testFlowFailed]);
        (void)fprintf(stderr,
                      "native core-wave admission: close oracle failed\n");
        exit(EXIT_FAILURE);
      }
    }
    if (lf_test_result_path != nil && lf_test_dmg_battery_stage == 0U) {
      lf_append_test_progress(@"window-close: result-write=begin\n");
      const BOOL resultWritten =
          lf_write_test_result(lf_test_result_path);
      lf_append_test_progress(resultWritten
                                  ? @"window-close: result-write=pass\n"
                                  : @"window-close: result-write=fail\n");
      if (!resultWritten) {
        (void)fprintf(stderr, "could not write native host smoke result\n");
        exit(EXIT_FAILURE);
      }
    } else if (self.testDMGBatteryStage !=
               LFHostTestDMGBatteryStageNone) {
      const NSUInteger expectedCheckpoint =
          self.testDMGBatteryStage == LFHostTestDMGBatteryStageFirstProcess
              ? 1U
              : 2U;
      const BOOL importPassed =
          self.testDMGBatteryStage ==
                  LFHostTestDMGBatteryStageFirstProcess
              ? _testDMGBatteryImportOrder == 0U
              : _testDMGBatteryImportOrder > 0U &&
                    _testDMGBatteryImportOrder <
                        _testDMGBatteryFirstAdvanceOrder;
      const BOOL exportPassed = _testDMGBatteryExportOrder > 0U &&
          _testDMGBatteryExportOrder < _testDMGBatteryDestroyOrder;
      const BOOL lifecyclePassed =
          _testDMGBatteryFirstAdvanceOrder > 0U &&
          _testDMGBatteryCheckpoint == expectedCheckpoint &&
          _testDMGBatteryOutcomeCount == 0U &&
          _testInstancesCreated == 1U && _testLoadsStarted == 1U &&
          _testLoadsAccepted == 1U && _testInstancesDestroyed == 1U &&
          !_testFlowFailed;
      const BOOL passed = lifecyclePassed && importPassed && exportPassed;
      lf_append_test_progress([NSString
          stringWithFormat:
              @"dmg-battery-save: oracle=%@ checkpoint=%lu import=%lu first-advance=%lu export=%lu destroy=%lu outcomes=%lu instances=%lu/%lu failed=%d\n",
              passed ? @"pass" : @"fail",
              (unsigned long)_testDMGBatteryCheckpoint,
              (unsigned long)_testDMGBatteryImportOrder,
              (unsigned long)_testDMGBatteryFirstAdvanceOrder,
              (unsigned long)_testDMGBatteryExportOrder,
              (unsigned long)_testDMGBatteryDestroyOrder,
              (unsigned long)_testDMGBatteryOutcomeCount,
              (unsigned long)_testInstancesCreated,
              (unsigned long)_testInstancesDestroyed, _testFlowFailed]);
      if (!passed) {
        (void)fprintf(stderr,
                      "native DMG battery restart: lifecycle oracle failed\n");
        exit(EXIT_FAILURE);
      }
      lf_append_test_progress(@"dmg-battery-save: result-write=begin\n");
      if (!lf_write_test_result(lf_test_result_path)) {
        lf_append_test_progress(@"dmg-battery-save: result-write=fail\n");
        (void)fprintf(stderr,
                      "native DMG battery restart: result write failed\n");
        exit(EXIT_FAILURE);
      }
      lf_append_test_progress(@"dmg-battery-save: result-write=pass\n");
    }
    if (lf_test_dmg_battery_stage != 0U) {
      (void)fputs(lf_test_result_marker(), stdout);
    } else if (lf_test_panel_flow) {
      (void)printf("installed_macos_host: picker=present cancel=idle reader=6 "
                   "load=2 allocation=1 retry=presented "
                   "replacement-cancel=preserved result=pass\n");
    } else if (lf_test_cli_retry) {
      (void)printf("installed_macos_host: cli=invalid-load "
                   "error=after-cleanup retry=presented result=pass\n");
    } else if (lf_test_scheduler_retry) {
      (void)printf("installed_macos_host: scheduler=overflow cleanup=before-alert "
                   "retry=presented result=pass\n");
    } else if (lf_test_steady_failure) {
      (void)printf("installed_macos_host: steady-failure=cleanup-before-alert "
                   "ready=cleared actions=disabled retry=available result=pass\n");
    } else if (lf_test_profile_player) {
      (void)printf("installed_macos_host: profile-player=picker,cgb-retry,dmg,a78,dmg replacement-cancel=preserved controls=pass result=pass\n");
    } else if (lf_test_player_full_screen) {
      (void)printf("installed_macos_host: full-screen=entered,exited session=preserved guest-advanced=pass result=pass\n");
    } else {
      (void)printf("installed_macos_host: profile=muhtari-ntsc-v1 "
                   "native-window=pass presentation=pass close=pass result=pass\n");
    }
    (void)fflush(stdout);
    exit(EXIT_SUCCESS);
  }
#endif
}
#if defined(LF_MACOS_HOST_TESTING)
- (BOOL)testCloseCompleted {
  return _testCloseCompleted;
}
- (BOOL)finishDrainTest {
  const BOOL advanceCase =
      self.testDrainMode == LFHostTestDrainModeWindowClose ||
      self.testDrainMode == LFHostTestDrainModeTerminate;
  const BOOL replacementCase =
      self.testDrainMode == LFHostTestDrainModeReplacementWindowClose ||
      self.testDrainMode == LFHostTestDrainModeReplacementTerminate;
  const BOOL errorCase =
      self.testDrainMode == LFHostTestDrainModeLoadErrorClose;
  BOOL ownerEventsOrdered = NO;
  if (advanceCase || replacementCase) {
    ownerEventsOrdered = _testDrainAdvanceStartedOrder > 0U &&
                         _testDrainAdvanceStartedOrder <
                             _testDrainInputSampledOrder &&
                         _testDrainInputSampledOrder <
                             _testDrainCoreAdvanceStartedOrder &&
                         _testDrainCoreAdvanceStartedOrder <
                             _testDrainAdvanceFinishedOrder &&
                         _testDrainAdvanceFinishedOrder <
                             _testDrainDestroyOrder;
  } else if (errorCase) {
    ownerEventsOrdered = _testDrainLoadStartedOrder > 0U &&
                         _testDrainLoadStartedOrder <
                             _testDrainContentReleasedOrder &&
                         _testDrainContentReleasedOrder <
                             _testDrainLoadFinishedOrder &&
                         _testDrainLoadFinishedOrder < _testDrainDestroyOrder;
  }
  const BOOL closeLifecyclePassed =
      _testDrainRequestReturned && _testDrainMainSentinel &&
      _testDrainOpenUnavailable && _testDrainCompletionSeen &&
      _testDrainCompletionOrder > 0U && _testDrainApplicationWillTerminate;
  const BOOL ownerDrainPassed =
      _testDrainBarrierScheduled && !_testDrainBarrierTimedOut &&
      closeLifecyclePassed && ownerEventsOrdered &&
      _testDrainDestroyCount == 1U &&
      _testDrainBuffersReleasedCount == 1U &&
      _testDrainDestroyOrder < _testDrainBuffersReleasedOrder &&
      _testDrainBuffersReleasedOrder < _testDrainCompletionOrder &&
      _testInstancesCreated == 1U && _testInstancesDestroyed == 1U &&
      _testLoadsFinished == 1U && _testContentReleased == 1U &&
      (!replacementCase || (_testReplacementAudioConfigured &&
                            _testReplacementAudioQuiescent));
  const BOOL contentErrorClosedBeforeSession =
      errorCase && !_testDrainBarrierScheduled &&
      !_testDrainBarrierTimedOut && closeLifecyclePassed &&
      _testDrainWindowClosed && !_testFlowFailed && _testDrainErrorSuppressed &&
      _testDrainLoadStartedCount == 0U &&
      _testDrainLoadFinishedCount == 0U &&
      _testDrainContentReleasedCount == 0U &&
      _testDrainDestroyCount == 0U &&
      _testDrainBuffersReleasedCount == 1U &&
      _testDrainBuffersReleasedOrder > 0U &&
      _testDrainBuffersReleasedOrder < _testDrainCompletionOrder &&
      _testInstancesCreated == 0U && _testInstancesDestroyed == 0U &&
      _testLoadsStarted == 0U && _testLoadsFinished == 0U &&
      _testContentReleased == 0U && _testBuffersAllocated == 0U;
  const BOOL common = (advanceCase || replacementCase)
                          ? ownerDrainPassed
                          : (ownerDrainPassed ||
                             contentErrorClosedBeforeSession);
  const BOOL replacementPassed =
      replacementCase && _testReplacementGapObserved &&
      _testReplacementInputSampled &&
      _testReplacementSampledMask == _testReplacementExpectedMask &&
      _testReplacementCloseDeferred && _testReplacementExpectedMask != 0U &&
      _inputState.buttons == 0U &&
      _testAdvancesStarted == 2U &&
      _testDrainAdvanceFinishedCount == 2U &&
      _testDrainLoadStartedCount == 1U &&
      _testDrainLoadFinishedCount == 1U &&
      _testDrainContentReleasedCount == 1U &&
      (self.testDrainMode != LFHostTestDrainModeReplacementTerminate ||
       (_testDrainTerminationDeferred &&
        _testDrainTerminationReplyCount == 1U &&
        _testDrainBuffersReleasedOrder < _testDrainCompletionOrder &&
        _testDrainCompletionOrder < _testDrainTerminationReplyOrder));
  const BOOL caseSpecific = replacementCase
      ? replacementPassed
      : errorCase
          ? (_testDrainErrorSuppressed && _errorAlert == nil &&
             _testAdvancesStarted == 0U && _testBuffersAllocated == 0U &&
             _testDrainWindowClosed)
          : (_testAdvancesStarted == 2U &&
             _testDrainLoadStartedCount == 1U &&
             _testDrainLoadFinishedCount == 1U &&
             _testDrainContentReleasedCount == 1U &&
             _testDrainAdvanceFinishedCount == 2U &&
             _testDrainAdvanceFinishedOrder < _testDrainDestroyOrder &&
             _testBuffersAllocated == 1U &&
             _testDrainKeyConsumed && _testDrainResizeHandled &&
             (self.testDrainMode == LFHostTestDrainModeTerminate
                  ? _testDrainApplicationWillTerminate
                  : (_testDrainWindowClosed &&
                     _testDrainApplicationWillTerminate)));
  const BOOL passed = common && caseSpecific && !_testFlowFailed;
  if (!passed) {
    if (replacementCase) {
      lf_append_test_progress([NSString
          stringWithFormat:
              @"replacement-oracle: gap=%d sampled=%d sampled-mask=0x%08x expected-mask=0x%08x deferred=%d input=%u audio-configured=%d audio-quiescent=%d ordered=%d lifecycle=%d owner-drained=%d destroy-order=%lu buffers-order=%lu completion-order=%lu reply-count=%lu reply-order=%lu failed=%d\n",
              _testReplacementGapObserved, _testReplacementInputSampled,
              _testReplacementSampledMask, _testReplacementExpectedMask,
              _testReplacementCloseDeferred, _inputState.buttons,
              _testReplacementAudioConfigured,
              _testReplacementAudioQuiescent, ownerEventsOrdered,
              closeLifecyclePassed, ownerDrainPassed,
              (unsigned long)_testDrainDestroyOrder,
              (unsigned long)_testDrainBuffersReleasedOrder,
              (unsigned long)_testDrainCompletionOrder,
              (unsigned long)_testDrainTerminationReplyCount,
              (unsigned long)_testDrainTerminationReplyOrder,
              _testFlowFailed]);
      (void)fprintf(stderr,
                    "native host lifecycle: replacement oracle gap=%d sampled=%d sampled-mask=0x%08x expected-mask=0x%08x deferred=%d input=%u audio-configured=%d audio-quiescent=%d ordered=%d lifecycle=%d owner-drained=%d destroy-order=%lu buffers-order=%lu completion-order=%lu reply-count=%lu reply-order=%lu failed=%d\n",
                    _testReplacementGapObserved,
                    _testReplacementInputSampled,
                    _testReplacementSampledMask,
                    _testReplacementExpectedMask,
                    _testReplacementCloseDeferred, _inputState.buttons,
                    _testReplacementAudioConfigured,
                    _testReplacementAudioQuiescent, ownerEventsOrdered,
                    closeLifecyclePassed, ownerDrainPassed,
                    (unsigned long)_testDrainDestroyOrder,
                    (unsigned long)_testDrainBuffersReleasedOrder,
                    (unsigned long)_testDrainCompletionOrder,
                    (unsigned long)_testDrainTerminationReplyCount,
                    (unsigned long)_testDrainTerminationReplyOrder,
                    _testFlowFailed);
    }
    (void)fprintf(stderr,
                  "native host lifecycle: drain oracle failed mode=%lu "
                  "advances=%lu loads=%lu destroyed=%lu released=%lu "
           "timeout=%d sentinel=%d error-suppressed=%d content-error-before-session=%d\n",
                  (unsigned long)self.testDrainMode,
                  (unsigned long)_testAdvancesStarted,
                  (unsigned long)_testDrainLoadStartedCount,
                  (unsigned long)_testDrainDestroyCount,
                  (unsigned long)_testDrainBuffersReleasedCount,
                  _testDrainBarrierTimedOut, _testDrainMainSentinel,
                  _testDrainErrorSuppressed,
                  contentErrorClosedBeforeSession);
    if (lf_test_result_path != nil) {
      NSString *diagnostic = [NSString
          stringWithFormat:
              @"installed_macos_host: lifecycle=failed mode=%lu advances=%lu "
               "advance-finishes=%lu loads=%lu load-finishes=%lu "
               "content-released=%lu destroyed=%lu buffers-released=%lu "
               "completion=%d request-returned=%d sentinel=%d timeout=%d "
               "window-closed=%d will-terminate=%d error-suppressed=%d content-error-before-session=%d\n",
              (unsigned long)self.testDrainMode,
              (unsigned long)_testAdvancesStarted,
              (unsigned long)_testDrainAdvanceFinishedCount,
              (unsigned long)_testDrainLoadStartedCount,
              (unsigned long)_testDrainLoadFinishedCount,
              (unsigned long)_testDrainContentReleasedCount,
              (unsigned long)_testDrainDestroyCount,
              (unsigned long)_testDrainBuffersReleasedCount,
              _testDrainCompletionSeen, _testDrainRequestReturned,
              _testDrainMainSentinel, _testDrainBarrierTimedOut,
              _testDrainWindowClosed, _testDrainApplicationWillTerminate,
              _testDrainErrorSuppressed, contentErrorClosedBeforeSession];
      NSData *bytes = [diagnostic dataUsingEncoding:NSUTF8StringEncoding];
      int descriptor = open(lf_test_result_path.fileSystemRepresentation,
                            O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC,
                            S_IRUSR | S_IWUSR);
      if (descriptor >= 0) {
        (void)write(descriptor, bytes.bytes, bytes.length);
        (void)close(descriptor);
      }
    }
  }
  return passed;
}
#endif
@end

#if defined(LF_HOST_CORE_WAVE)
static BOOL lf_is_genesis_filename(NSString *path) {
  NSString *extension = path.pathExtension.lowercaseString;
  return [extension isEqualToString:@"md"] ||
         [extension isEqualToString:@"gen"] ||
         [extension isEqualToString:@"bin"];
}

static BOOL lf_parse_product_open_request(int argc,
                                          const char *const argv[],
                                          NSString **contentPath,
                                          BOOL *useGenesisSRAM,
                                          NSString **colecoFirmwarePath) {
  if (contentPath == NULL || useGenesisSRAM == NULL ||
      colecoFirmwarePath == NULL || argc < 1 ||
      argv == NULL) {
    return NO;
  }
  *contentPath = nil;
  *useGenesisSRAM = NO;
  *colecoFirmwarePath = nil;
  BOOL foundContent = NO;
  BOOL foundSRAM = NO;
  BOOL foundColecoFirmware = NO;
  NSString *parsedContentPath = nil;
  NSString *parsedColecoFirmwarePath = nil;
  BOOL parsedSRAM = NO;
  for (int index = 1; index < argc; ++index) {
    if (argv[index] == NULL) {
      return NO;
    }
    if (strcmp(argv[index], "--content") == 0) {
      if (foundContent || index + 1 >= argc || argv[index + 1] == NULL) {
        return NO;
      }
      if (strncmp(argv[index + 1], "--", 2U) == 0) {
        return NO;
      }
      NSString *path = [NSString stringWithUTF8String:argv[++index]];
      if (path == nil || path.length == 0U) {
        return NO;
      }
      parsedContentPath = path;
      foundContent = YES;
    } else if (strcmp(argv[index], "--genesis-sram") == 0) {
      if (foundSRAM) {
        return NO;
      }
      foundSRAM = YES;
      parsedSRAM = YES;
#if defined(LF_HOST_COLECOLOCO)
    } else if (strcmp(argv[index], "--colecoloco-firmware") == 0) {
      if (foundColecoFirmware || index + 1 >= argc || argv[index + 1] == NULL ||
          strncmp(argv[index + 1], "--", 2U) == 0) {
        return NO;
      }
      parsedColecoFirmwarePath =
          [NSString stringWithUTF8String:argv[++index]];
      if (parsedColecoFirmwarePath == nil ||
          parsedColecoFirmwarePath.length == 0U) {
        return NO;
      }
      foundColecoFirmware = YES;
#endif
    } else {
      return NO;
    }
  }
  if (foundSRAM &&
      (!foundContent || !lf_is_genesis_filename(parsedContentPath))) {
    return NO;
  }
#if defined(LF_HOST_COLECOLOCO)
  if (foundColecoFirmware &&
      (!foundContent ||
       [parsedContentPath.pathExtension caseInsensitiveCompare:@"col"] !=
           NSOrderedSame)) {
    return NO;
  }
#endif
  *contentPath = parsedContentPath;
  *useGenesisSRAM = parsedSRAM;
  *colecoFirmwarePath = parsedColecoFirmwarePath;
  return YES;
}
#endif

#if defined(LF_MACOS_HOST_TESTING)
static BOOL lf_parse_arguments(int argc, const char *argv[],
                               NSString **contentPath,
                               NSArray<NSString *> **testFailurePaths,
                               NSString **testNESFixturePath,
                               NSString **testRetryPath,
                               NSString **testCGBOnlyPath,
                               NSString **testDMGPath,
                               NSString **testReplacementContentPath,
                               BOOL *testPanelFlow,
                               BOOL *testCliRetry,
                               BOOL *testSchedulerRetry,
                               BOOL *testSteadyFailure,
                               BOOL *testProfilePlayer,
                               BOOL *testCoreWaveAdmission,
                               NSString **testCoreWaveInvalidPath,
                               NSString **testCoreWaveSMSPath,
                               NSString **testCoreWaveGGPath,
                               NSString **testCoreWaveGenesisPath,
                               NSString **testCoreWaveScreenshotRootPath,
                               BOOL *testPlayerFullScreen,
                               LFHostTestDrainMode *testDrainMode,
                               NSUInteger *closeAfterPresentations,
                               NSString **testResultPath,
                               BOOL *testProductionView,
                               LFHostTestDMGBatteryStage *testDMGBatteryStage,
                                NSString **testBatterySaveRootPath,
                                LFHostTestDiagnosticsMode *testDiagnosticsMode,
                                LFHostTestScreenshotMode *testScreenshotMode,
                                NSString **testScreenshotRootPath,
                                LFHostTestVideoMode *testVideoMode,
                                NSString **testVideoRootPath,
                                double *testVideoDurationSeconds,
                                unsigned long long *testVideoSizeBytes,
                                NSString **testDiagnosticsRootPath,
                                NSString **testDefaultsSuiteName,
                                NSString **testPasteboardName,
                                NSString **testCopyOutputPath,
                                NSString **testSaveResponse,
                                NSString **testSavePath,
                                BOOL *testSaveFailure,
                                NSString **testInspectedBundlePath,
                                NSString **testDeleteFailureBundleName
#if defined(LF_HOST_EXPERIMENTAL_NES)
                                , NSString **testNESReplayPath
#endif
                                ) {
  (void)testCoreWaveAdmission;
  BOOL foundContent = NO;
  BOOL foundResultPath = NO;
  BOOL foundRetryPath = NO;
  BOOL foundDrainMode = NO;
  BOOL foundReplacementContentPath = NO;
  BOOL foundProductionView = NO;
  BOOL foundCGBOnlyPath = NO;
  BOOL foundDMGPath = NO;
  BOOL foundSteadyFailure = NO;
  BOOL foundBatterySaveRoot = NO;
  BOOL foundNESPlayback = NO;
  BOOL foundNESInteraction = NO;
  BOOL foundDiagnosticsMode = NO;
  BOOL foundScreenshotMode = NO;
  BOOL foundScreenshotRoot = NO;
  BOOL foundVideoMode = NO;
  BOOL foundVideoRoot = NO;
  BOOL foundVideoDuration = NO;
  BOOL foundVideoSize = NO;
  BOOL foundDiagnosticsRoot = NO;
  BOOL foundDefaultsSuite = NO;
  BOOL foundPasteboardName = NO;
  BOOL foundCopyOutput = NO;
  BOOL foundSaveResponse = NO;
  BOOL foundSavePath = NO;
  BOOL foundSaveFailure = NO;
  BOOL foundInspectedBundle = NO;
  BOOL foundDeleteFailure = NO;
  BOOL foundCoreWaveAdmission = NO;
#if defined(LF_HOST_EXPERIMENTAL_NES)
  BOOL foundNESReplay = NO;
#endif
  NSMutableArray<NSString *> *failurePaths = [NSMutableArray array];
  NSUInteger closeCount = 0U;
  for (int index = 1; index < argc; ++index) {
    if (strcmp(argv[index], "--content") == 0 && index + 1 < argc) {
      if (foundContent) {
        return NO;
      }
      *contentPath = [NSString stringWithUTF8String:argv[++index]];
      if (*contentPath == nil || (*contentPath).length == 0U) {
        return NO;
      }
      foundContent = YES;
    } else if (strcmp(argv[index], "--test-panel-flow") == 0) {
      if (*testPanelFlow) {
        return NO;
      }
      *testPanelFlow = YES;
    } else if (strcmp(argv[index], "--test-nes-playback") == 0 &&
               index + 1 < argc) {
      if (foundNESPlayback || foundNESInteraction || foundContent ||
          foundRetryPath) {
        return NO;
      }
      *testNESFixturePath = [NSString stringWithUTF8String:argv[++index]];
      if (*testNESFixturePath == nil || (*testNESFixturePath).length == 0U) {
        return NO;
      }
      foundNESPlayback = YES;
      lf_test_nes_playback = YES;
#if defined(LF_HOST_EXPERIMENTAL_NES)
    } else if (strcmp(argv[index], "--test-nes-replay") == 0 &&
               index + 1 < argc) {
      if (!foundNESPlayback || foundNESReplay || foundNESInteraction) {
        return NO;
      }
      *testNESReplayPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testNESReplayPath == nil || (*testNESReplayPath).length == 0U ||
          lf_read_nes_replay_context(*testNESReplayPath) == nil) {
        return NO;
      }
      foundNESReplay = YES;
      lf_test_nes_replay = YES;
#endif
    } else if (strcmp(argv[index], "--test-nes-interaction") == 0 &&
               index + 5 < argc) {
      if (foundNESPlayback || foundNESInteraction || foundContent ||
          foundRetryPath) {
        return NO;
      }
      *testNESFixturePath = [NSString stringWithUTF8String:argv[++index]];
      if (*testNESFixturePath == nil || (*testNESFixturePath).length == 0U) {
        return NO;
      }
      for (NSUInteger pathIndex = 0U; pathIndex < 3U; ++pathIndex) {
        NSString *failurePath =
            [NSString stringWithUTF8String:argv[++index]];
        if (failurePath == nil || failurePath.length == 0U) {
          return NO;
        }
        [failurePaths addObject:failurePath];
      }
      NSString *profileMismatchPath =
          [NSString stringWithUTF8String:argv[++index]];
      if (profileMismatchPath == nil || profileMismatchPath.length == 0U) {
        return NO;
      }
      [failurePaths addObject:profileMismatchPath];
      *testRetryPath = *testNESFixturePath;
      foundRetryPath = YES;
      foundNESInteraction = YES;
      lf_test_nes_interaction = YES;
    } else if (strcmp(argv[index], "--test-profile-player") == 0 &&
               index + 3 < argc) {
      if (*testProfilePlayer || foundCGBOnlyPath || foundDMGPath ||
          foundRetryPath) {
        return NO;
      }
      *testDMGPath = [NSString stringWithUTF8String:argv[++index]];
      *testCGBOnlyPath = [NSString stringWithUTF8String:argv[++index]];
      *testRetryPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testRetryPath == nil || (*testRetryPath).length == 0U ||
          *testCGBOnlyPath == nil || (*testCGBOnlyPath).length == 0U ||
          *testDMGPath == nil || (*testDMGPath).length == 0U) {
        return NO;
      }
      *testProfilePlayer = YES;
      foundRetryPath = YES;
      foundCGBOnlyPath = YES;
      foundDMGPath = YES;
#if defined(LF_HOST_CORE_WAVE)
    } else if (strcmp(argv[index], "--test-core-wave-admission") == 0 &&
               index + 6 < argc) {
      if (*testCoreWaveAdmission || foundCoreWaveAdmission || foundContent ||
          *testPanelFlow || *testCliRetry || *testSchedulerRetry ||
          *testSteadyFailure || *testProfilePlayer || *testPlayerFullScreen ||
          foundNESPlayback || foundNESInteraction ||
          foundBatterySaveRoot || foundRetryPath || foundDrainMode ||
          foundProductionView || *testDMGBatteryStage !=
                                     LFHostTestDMGBatteryStageNone) {
        return NO;
      }
      *testCoreWaveInvalidPath =
          [NSString stringWithUTF8String:argv[++index]];
      *testCoreWaveSMSPath =
          [NSString stringWithUTF8String:argv[++index]];
      *testCoreWaveGGPath =
          [NSString stringWithUTF8String:argv[++index]];
      *testCoreWaveGenesisPath =
          [NSString stringWithUTF8String:argv[++index]];
      *testBatterySaveRootPath =
          [NSString stringWithUTF8String:argv[++index]];
      *testCoreWaveScreenshotRootPath =
          [NSString stringWithUTF8String:argv[++index]];
      if ((*testCoreWaveInvalidPath).length == 0U ||
          (*testCoreWaveSMSPath).length == 0U ||
          (*testCoreWaveGGPath).length == 0U ||
          (*testCoreWaveGenesisPath).length == 0U ||
          (*testBatterySaveRootPath).length == 0U ||
          (*testCoreWaveScreenshotRootPath).length == 0U) {
        return NO;
      }
      *testCoreWaveAdmission = YES;
      foundCoreWaveAdmission = YES;
      foundBatterySaveRoot = YES;
#endif
    } else if (strcmp(argv[index], "--test-player-full-screen") == 0) {
      if (*testPlayerFullScreen) {
        return NO;
      }
      *testPlayerFullScreen = YES;
    } else if ((strcmp(argv[index], "--test-dmg-save-first") == 0 ||
                strcmp(argv[index], "--test-dmg-save-restart") == 0) &&
               index + 1 < argc) {
      if (*testDMGBatteryStage != LFHostTestDMGBatteryStageNone ||
          foundBatterySaveRoot) {
        return NO;
      }
      *testDMGBatteryStage =
          strcmp(argv[index], "--test-dmg-save-first") == 0
              ? LFHostTestDMGBatteryStageFirstProcess
              : LFHostTestDMGBatteryStageRestartProcess;
      *testBatterySaveRootPath =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testBatterySaveRootPath == nil ||
          (*testBatterySaveRootPath).length == 0U) {
        return NO;
      }
      foundBatterySaveRoot = YES;
    } else if (strcmp(argv[index], "--test-cli-retry") == 0 &&
               index + 1 < argc) {
      if (*testCliRetry || foundRetryPath) {
        return NO;
      }
      *testRetryPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testRetryPath == nil || (*testRetryPath).length == 0U) {
        return NO;
      }
      *testCliRetry = YES;
      foundRetryPath = YES;
    } else if (strcmp(argv[index], "--test-scheduler-retry") == 0 &&
               index + 1 < argc) {
      if (*testSchedulerRetry || foundRetryPath) {
        return NO;
      }
      *testRetryPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testRetryPath == nil || (*testRetryPath).length == 0U) {
        return NO;
      }
      *testSchedulerRetry = YES;
      foundRetryPath = YES;
    } else if (strcmp(argv[index], "--test-steady-failure") == 0) {
      if (*testSteadyFailure || foundSteadyFailure) {
        return NO;
      }
      *testSteadyFailure = YES;
      foundSteadyFailure = YES;
    } else if ((strcmp(argv[index], "--test-drain-close-replacement") == 0 ||
                strcmp(argv[index], "--test-drain-quit-replacement") == 0) &&
               index + 1 < argc) {
      if (foundDrainMode || foundReplacementContentPath) {
        return NO;
      }
      foundDrainMode = YES;
      foundReplacementContentPath = YES;
      *testDrainMode =
          strcmp(argv[index], "--test-drain-close-replacement") == 0
              ? LFHostTestDrainModeReplacementWindowClose
              : LFHostTestDrainModeReplacementTerminate;
      *testReplacementContentPath =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testReplacementContentPath == nil ||
          (*testReplacementContentPath).length == 0U) {
        return NO;
      }
    } else if (strcmp(argv[index], "--test-drain-close") == 0 ||
               strcmp(argv[index], "--test-drain-quit") == 0 ||
               strcmp(argv[index], "--test-drain-close-error") == 0) {
      if (foundDrainMode) {
        return NO;
      }
      foundDrainMode = YES;
      if (strcmp(argv[index], "--test-drain-close") == 0) {
        *testDrainMode = LFHostTestDrainModeWindowClose;
      } else if (strcmp(argv[index], "--test-drain-quit") == 0) {
        *testDrainMode = LFHostTestDrainModeTerminate;
      } else {
        *testDrainMode = LFHostTestDrainModeLoadErrorClose;
      }
    } else if (strcmp(argv[index], "--test-panel-failure") == 0 &&
               index + 1 < argc) {
      NSString *failurePath = [NSString stringWithUTF8String:argv[++index]];
      if (failurePath == nil || failurePath.length == 0U) {
        return NO;
      }
      [failurePaths addObject:failurePath];
    } else if (strcmp(argv[index], "--test-retry") == 0 && index + 1 < argc) {
      if (foundRetryPath) {
        return NO;
      }
      *testRetryPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testRetryPath == nil || (*testRetryPath).length == 0U) {
        return NO;
      }
      foundRetryPath = YES;
    } else if (strcmp(argv[index], "--test-close-after-presentations") == 0 &&
               index + 1 < argc) {
      char *end = NULL;
      const unsigned long parsed = strtoul(argv[++index], &end, 10);
      if (end == argv[index] || *end != '\0' || parsed == 0UL || parsed > 100UL) {
        return NO;
      }
      closeCount = (NSUInteger)parsed;
    } else if (strcmp(argv[index], "--test-result-file") == 0 &&
               index + 1 < argc) {
      if (foundResultPath) {
        return NO;
      }
      *testResultPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testResultPath == nil || (*testResultPath).length == 0U) {
        return NO;
      }
      foundResultPath = YES;
    } else if (strcmp(argv[index], "--test-production-view") == 0) {
      if (foundProductionView) {
        return NO;
      }
      foundProductionView = YES;
      *testProductionView = YES;
    } else if (strcmp(argv[index], "--test-diagnostics") == 0 &&
               index + 1 < argc) {
      if (foundDiagnosticsMode) {
        return NO;
      }
      const char *mode = argv[++index];
      if (strcmp(mode, "success") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeSuccess;
      } else if (strcmp(mode, "limit") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeLimit;
      } else if (strcmp(mode, "write-failure") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeWriteFailure;
      } else if (strcmp(mode, "interrupt") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeInterrupt;
      } else if (strcmp(mode, "start-failure") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeStartFailure;
      } else if (strcmp(mode, "quit-finalize") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeQuitFinalize;
      } else if (strcmp(mode, "open-while-recording") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeOpenWhileRecording;
      } else if (strcmp(mode, "close-finalize") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeCloseFinalize;
      } else if (strcmp(mode, "reveal-failure") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeRevealFailure;
      } else if (strcmp(mode, "failure-content-read") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeFailureContentRead;
      } else if (strcmp(mode, "failure-profile-rejection") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeFailureProfileRejection;
      } else if (strcmp(mode, "failure-session-create") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeFailureSessionCreate;
      } else if (strcmp(mode, "recovery") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeRecovery;
      } else if (strcmp(mode, "recovery-repeat") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeRecoveryRepeat;
      } else if (strcmp(mode, "recovery-absent-root") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeRecoveryAbsentRoot;
      } else if (strcmp(mode, "copy-report") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeCopyReport;
      } else if (strcmp(mode, "copy-report-failure") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeCopyReportFailure;
      } else if (strcmp(mode, "report-write-failure") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeReportWriteFailure;
      } else if (strcmp(mode, "save-report-new") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeSaveReportNew;
      } else if (strcmp(mode, "save-report-existing") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeSaveReportExisting;
      } else if (strcmp(mode, "save-cancel") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeSaveCancel;
      } else if (strcmp(mode, "save-failure") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeSaveFailure;
      } else if (strcmp(mode, "retention-prune") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeRetentionPrune;
      } else if (strcmp(mode, "retention-prune-failure") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeRetentionPruneFailure;
      } else if (strcmp(mode, "delete-all") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeDeleteAll;
      } else if (strcmp(mode, "delete-all-partial") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeDeleteAllPartial;
      } else if (strcmp(mode, "save-failure-record") == 0) {
        *testDiagnosticsMode = LFHostTestDiagnosticsModeSaveFailureRecord;
      } else {
        return NO;
      }
      foundDiagnosticsMode = YES;
    } else if (strcmp(argv[index], "--test-screenshot") == 0 &&
               index + 1 < argc) {
      if (foundScreenshotMode) {
        return NO;
      }
      const char *mode = argv[++index];
      if (strcmp(mode, "disabled") == 0) {
        *testScreenshotMode = LFHostTestScreenshotModeDisabled;
      } else if (strcmp(mode, "save") == 0) {
        *testScreenshotMode = LFHostTestScreenshotModeSave;
      } else if (strcmp(mode, "paused") == 0) {
        *testScreenshotMode = LFHostTestScreenshotModePaused;
      } else if (strcmp(mode, "copy") == 0) {
        *testScreenshotMode = LFHostTestScreenshotModeCopy;
      } else if (strcmp(mode, "unwritable") == 0) {
        *testScreenshotMode = LFHostTestScreenshotModeUnwritable;
      } else {
        return NO;
      }
      foundScreenshotMode = YES;
    } else if (strcmp(argv[index], "--test-screenshot-root") == 0 &&
               index + 1 < argc) {
      if (foundScreenshotRoot || !foundScreenshotMode) {
        return NO;
      }
      *testScreenshotRootPath =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testScreenshotRootPath == nil ||
          (*testScreenshotRootPath).length == 0U) {
        return NO;
      }
      foundScreenshotRoot = YES;
    } else if (strcmp(argv[index], "--test-video") == 0 &&
               index + 1 < argc) {
      if (foundVideoMode) {
        return NO;
      }
      const char *mode = argv[++index];
      if (strcmp(mode, "start-stop") == 0) {
        *testVideoMode = LFHostTestVideoModeStartStop;
      } else if (strcmp(mode, "paused") == 0) {
        *testVideoMode = LFHostTestVideoModePaused;
      } else if (strcmp(mode, "duration-limit") == 0) {
        *testVideoMode = LFHostTestVideoModeDurationLimit;
      } else if (strcmp(mode, "size-limit") == 0) {
        *testVideoMode = LFHostTestVideoModeSizeLimit;
      } else if (strcmp(mode, "replacement") == 0) {
        *testVideoMode = LFHostTestVideoModeReplacement;
      } else if (strcmp(mode, "quit") == 0) {
        *testVideoMode = LFHostTestVideoModeQuit;
      } else if (strcmp(mode, "unwritable") == 0) {
        *testVideoMode = LFHostTestVideoModeUnwritable;
      } else if (strcmp(mode, "exclusivity") == 0) {
        *testVideoMode = LFHostTestVideoModeExclusivity;
      } else if (strcmp(mode, "quit-starting") == 0) {
        *testVideoMode = LFHostTestVideoModeQuitStarting;
      } else if (strcmp(mode, "replacement-starting") == 0) {
        *testVideoMode = LFHostTestVideoModeReplacementStarting;
      } else if (strcmp(mode, "a78-cadence") == 0) {
        *testVideoMode = LFHostTestVideoModeA78Cadence;
      } else if (strcmp(mode, "disk-full") == 0) {
        *testVideoMode = LFHostTestVideoModeDiskFull;
      } else if (strcmp(mode, "write-failure") == 0) {
        *testVideoMode = LFHostTestVideoModeWriteFailure;
      } else if (strcmp(mode, "replacement-failure") == 0) {
        *testVideoMode = LFHostTestVideoModeReplacementFailure;
      } else if (strcmp(mode, "replacement-superseded") == 0) {
        *testVideoMode = LFHostTestVideoModeReplacementSuperseded;
      } else if (strcmp(mode, "close") == 0) {
        *testVideoMode = LFHostTestVideoModeClose;
      } else if (strcmp(mode, "finalize-timeout") == 0) {
        *testVideoMode = LFHostTestVideoModeFinalizeTimeout;
      } else if (strcmp(mode, "stop-replace") == 0) {
        *testVideoMode = LFHostTestVideoModeStopReplace;
      } else if (strcmp(mode, "playback-end") == 0) {
        *testVideoMode = LFHostTestVideoModePlaybackEnd;
      } else if (strcmp(mode, "pause-failure") == 0) {
        *testVideoMode = LFHostTestVideoModePauseFailure;
      } else {
        return NO;
      }
      foundVideoMode = YES;
    } else if (strcmp(argv[index],
                      "--test-video-replacement-content") == 0 &&
               index + 1 < argc) {
      if (!foundVideoMode || foundDrainMode || foundReplacementContentPath) {
        return NO;
      }
      *testReplacementContentPath =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testReplacementContentPath == nil ||
          (*testReplacementContentPath).length == 0U) {
        return NO;
      }
      foundReplacementContentPath = YES;
    } else if (strcmp(argv[index], "--test-video-root") == 0 &&
               index + 1 < argc) {
      if (foundVideoRoot || !foundVideoMode) {
        return NO;
      }
      *testVideoRootPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testVideoRootPath == nil || (*testVideoRootPath).length == 0U) {
        return NO;
      }
      foundVideoRoot = YES;
    } else if (strcmp(argv[index], "--test-video-duration-seconds") == 0 &&
               index + 1 < argc) {
      if (foundVideoDuration || !foundVideoMode) {
        return NO;
      }
      const double seconds = strtod(argv[++index], NULL);
      if (seconds <= 0.0) {
        return NO;
      }
      *testVideoDurationSeconds = seconds;
      foundVideoDuration = YES;
    } else if (strcmp(argv[index], "--test-video-size-bytes") == 0 &&
               index + 1 < argc) {
      if (foundVideoSize || !foundVideoMode) {
        return NO;
      }
      const unsigned long long bytes =
          strtoull(argv[++index], NULL, 10);
      if (bytes == 0U) {
        return NO;
      }
      *testVideoSizeBytes = bytes;
      foundVideoSize = YES;
    } else if (strcmp(argv[index], "--test-defaults-suite") == 0 &&
               index + 1 < argc) {
      if (foundDefaultsSuite) {
        return NO;
      }
      *testDefaultsSuiteName =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testDefaultsSuiteName == nil ||
          (*testDefaultsSuiteName).length == 0U) {
        return NO;
      }
      foundDefaultsSuite = YES;
    } else if (strcmp(argv[index], "--test-diagnostics-root") == 0 &&
               index + 1 < argc) {
      if (foundDiagnosticsRoot || !foundDiagnosticsMode) {
        return NO;
      }
      *testDiagnosticsRootPath =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testDiagnosticsRootPath == nil ||
          (*testDiagnosticsRootPath).length == 0U) {
        return NO;
      }
      foundDiagnosticsRoot = YES;
    } else if (strcmp(argv[index], "--test-pasteboard-name") == 0 &&
               index + 1 < argc) {
      if (foundPasteboardName) {
        return NO;
      }
      *testPasteboardName =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testPasteboardName == nil ||
          (*testPasteboardName).length == 0U) {
        return NO;
      }
      foundPasteboardName = YES;
    } else if (strcmp(argv[index], "--test-copy-output") == 0 &&
               index + 1 < argc) {
      if (foundCopyOutput || !foundDiagnosticsMode) {
        return NO;
      }
      *testCopyOutputPath =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testCopyOutputPath == nil ||
          (*testCopyOutputPath).length == 0U) {
        return NO;
      }
      foundCopyOutput = YES;
    } else if (strcmp(argv[index], "--test-save-response") == 0 &&
               index + 1 < argc) {
      if (foundSaveResponse || !foundDiagnosticsMode) {
        return NO;
      }
      const char *response = argv[++index];
      if (strcmp(response, "ok") != 0 && strcmp(response, "cancel") != 0) {
        return NO;
      }
      *testSaveResponse = [NSString stringWithUTF8String:response];
      if (*testSaveResponse == nil) {
        return NO;
      }
      foundSaveResponse = YES;
    } else if (strcmp(argv[index], "--test-save-path") == 0 &&
               index + 1 < argc) {
      if (foundSavePath || !foundDiagnosticsMode) {
        return NO;
      }
      *testSavePath = [NSString stringWithUTF8String:argv[++index]];
      if (*testSavePath == nil || (*testSavePath).length == 0U) {
        return NO;
      }
      foundSavePath = YES;
    } else if (strcmp(argv[index], "--test-save-failure") == 0) {
      if (foundSaveFailure || !foundDiagnosticsMode) {
        return NO;
      }
      *testSaveFailure = YES;
      foundSaveFailure = YES;
    } else if (strcmp(argv[index], "--test-inspected-bundle") == 0 &&
               index + 1 < argc) {
      if (foundInspectedBundle || !foundDiagnosticsMode) {
        return NO;
      }
      *testInspectedBundlePath =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testInspectedBundlePath == nil ||
          (*testInspectedBundlePath).length == 0U) {
        return NO;
      }
      foundInspectedBundle = YES;
    } else if (strcmp(argv[index], "--test-delete-failure") == 0 &&
               index + 1 < argc) {
      if (foundDeleteFailure || !foundDiagnosticsMode) {
        return NO;
      }
      *testDeleteFailureBundleName =
          [NSString stringWithUTF8String:argv[++index]];
      if (*testDeleteFailureBundleName == nil ||
          (*testDeleteFailureBundleName).length == 0U) {
        return NO;
      }
      foundDeleteFailure = YES;
    } else {
      return NO;
    }
  }
  const BOOL nesMode = foundNESPlayback || foundNESInteraction;
  if (nesMode &&
      (foundContent || *testPanelFlow || *testCliRetry ||
       *testSchedulerRetry || *testSteadyFailure || *testProfilePlayer ||
       *testPlayerFullScreen || foundDrainMode || foundProductionView ||
       *testDMGBatteryStage != LFHostTestDMGBatteryStageNone ||
       foundBatterySaveRoot || foundCGBOnlyPath || foundDMGPath ||
       foundReplacementContentPath)) {
    return NO;
  }
  if ((foundNESPlayback &&
       (failurePaths.count != 0U || foundRetryPath)) ||
      (foundNESInteraction &&
       (failurePaths.count != 4U || !foundRetryPath))) {
    return NO;
  }
  if (foundCoreWaveAdmission) {
    NSString *genesisExtension =
        (*testCoreWaveGenesisPath).pathExtension.lowercaseString;
    if (foundContent || *testPanelFlow || *testCliRetry ||
        *testSchedulerRetry || *testSteadyFailure || *testProfilePlayer ||
        *testPlayerFullScreen || foundDrainMode || foundProductionView ||
        *testDMGBatteryStage != LFHostTestDMGBatteryStageNone ||
        foundRetryPath || failurePaths.count != 0U ||
        !foundBatterySaveRoot || !foundResultPath || closeCount != 0U ||
        ![(*testCoreWaveInvalidPath).pathExtension.lowercaseString
            isEqualToString:@"sms"] ||
        ![(*testCoreWaveSMSPath).pathExtension.lowercaseString
            isEqualToString:@"sms"] ||
        ![(*testCoreWaveGGPath).pathExtension.lowercaseString
            isEqualToString:@"gg"] ||
        ![@[@"md", @"gen", @"bin"] containsObject:genesisExtension] ||
        !(*testCoreWaveInvalidPath).isAbsolutePath ||
        !(*testCoreWaveSMSPath).isAbsolutePath ||
        !(*testCoreWaveGGPath).isAbsolutePath ||
        !(*testCoreWaveGenesisPath).isAbsolutePath ||
        !(*testBatterySaveRootPath).isAbsolutePath ||
        !(*testCoreWaveScreenshotRootPath).isAbsolutePath) {
      return NO;
    }
  }
  if (foundContent && *testPanelFlow) {
    return NO;
  }
  if (*testPanelFlow &&
      (*testCliRetry || failurePaths.count == 0U || !foundRetryPath)) {
    return NO;
  }
  if (*testCliRetry &&
      (!foundContent || failurePaths.count != 0U || !foundRetryPath)) {
    return NO;
  }
  if (*testSchedulerRetry &&
      (!foundContent || !foundResultPath || closeCount == 0U ||
       failurePaths.count != 0U || !foundRetryPath || *testPanelFlow ||
       *testCliRetry || foundDrainMode || foundProductionView)) {
    return NO;
  }
  if (*testSteadyFailure &&
      (!foundContent || !foundResultPath || closeCount == 0U ||
       failurePaths.count != 0U || foundRetryPath || *testPanelFlow ||
       *testCliRetry || *testSchedulerRetry || foundDrainMode ||
       foundProductionView)) {
    return NO;
  }
  if (*testProfilePlayer &&
      (foundContent || !foundResultPath || closeCount == 0U ||
       !foundCGBOnlyPath || !foundDMGPath || !foundRetryPath || *testPanelFlow ||
       *testCliRetry || *testSchedulerRetry || *testPlayerFullScreen ||
       *testSteadyFailure ||
       foundDrainMode || foundProductionView || failurePaths.count != 0U)) {
    return NO;
  }
  if (*testPlayerFullScreen &&
      (!foundContent || !foundResultPath || closeCount == 0U ||
       *testPanelFlow || *testCliRetry || *testSchedulerRetry ||
       *testProfilePlayer || foundDrainMode || foundProductionView ||
       *testSteadyFailure ||
       failurePaths.count != 0U || foundRetryPath || foundCGBOnlyPath ||
       foundDMGPath)) {
    return NO;
  }
  if (!*testPanelFlow && !*testCliRetry && !*testSchedulerRetry &&
      !*testSteadyFailure && !*testProfilePlayer && !*testPlayerFullScreen &&
      !nesMode && (failurePaths.count != 0U || foundRetryPath)) {
    return NO;
  }
  if (foundDrainMode &&
      (!foundContent || !foundResultPath || closeCount != 0U ||
       *testPanelFlow || *testCliRetry || failurePaths.count != 0U ||
       *testSchedulerRetry || *testProfilePlayer ||
       *testSteadyFailure ||
       *testPlayerFullScreen || foundRetryPath ||
       (foundReplacementContentPath !=
        (*testDrainMode == LFHostTestDrainModeReplacementWindowClose ||
         *testDrainMode == LFHostTestDrainModeReplacementTerminate)))) {
    return NO;
  }
  if (*testProductionView &&
      (!foundContent || !foundResultPath || closeCount == 0U || foundDrainMode ||
       *testPanelFlow || *testCliRetry || failurePaths.count != 0U ||
       *testSchedulerRetry || *testProfilePlayer ||
       *testSteadyFailure ||
       *testPlayerFullScreen || foundRetryPath)) {
    return NO;
  }
  if (*testDMGBatteryStage != LFHostTestDMGBatteryStageNone &&
      (!foundContent || !foundResultPath || !foundBatterySaveRoot ||
       *testPanelFlow || *testCliRetry || *testSchedulerRetry ||
       *testSteadyFailure || *testProfilePlayer || *testPlayerFullScreen ||
       foundDrainMode || foundProductionView || failurePaths.count != 0U ||
       foundRetryPath || foundCGBOnlyPath || foundDMGPath ||
       ![[*contentPath pathExtension].lowercaseString
           isEqualToString:@"gb"])) {
    return NO;
  }
  if (*testDiagnosticsMode != LFHostTestDiagnosticsModeNone) {
    /* The copy journey must use a named pasteboard and a fresh output file so
       it never reads or writes the user's general pasteboard. */
    if ((*testDiagnosticsMode == LFHostTestDiagnosticsModeCopyReport ||
         *testDiagnosticsMode ==
             LFHostTestDiagnosticsModeCopyReportFailure) &&
        (!foundPasteboardName || !foundCopyOutput)) {
      return NO;
    }
    /* The save journeys need an injected response; OK journeys also need a
       destination path, and the failure journey needs the forced failure. */
    if (*testDiagnosticsMode == LFHostTestDiagnosticsModeSaveReportNew ||
        *testDiagnosticsMode == LFHostTestDiagnosticsModeSaveReportExisting) {
      if (!foundSaveResponse || !foundSavePath ||
          ![*testSaveResponse isEqualToString:@"ok"]) {
        return NO;
      }
    }
    if (*testDiagnosticsMode == LFHostTestDiagnosticsModeSaveCancel &&
        (!foundSaveResponse ||
         ![*testSaveResponse isEqualToString:@"cancel"])) {
      return NO;
    }
    if (*testDiagnosticsMode == LFHostTestDiagnosticsModeSaveFailure &&
        (!foundSaveResponse || !foundSavePath || !foundSaveFailure ||
         ![*testSaveResponse isEqualToString:@"ok"])) {
      return NO;
    }
    if (*testDiagnosticsMode == LFHostTestDiagnosticsModeSaveFailureRecord &&
        (!foundSaveResponse || !foundSavePath ||
         ![*testSaveResponse isEqualToString:@"ok"])) {
      return NO;
    }
    if (*testDiagnosticsMode == LFHostTestDiagnosticsModeDeleteAllPartial &&
        !foundDeleteFailure) {
      return NO;
    }
    if (foundDeleteFailure &&
        *testDiagnosticsMode != LFHostTestDiagnosticsModeDeleteAllPartial) {
      return NO;
    }
    /* Recovery offers run through the no-content picker path so the deferred
       initial picker can be observed; the interrupt seed and the absent-root
       probe still require --content. */
    const BOOL diagnosticsRequiresContent =
        *testDiagnosticsMode != LFHostTestDiagnosticsModeRecovery &&
        *testDiagnosticsMode != LFHostTestDiagnosticsModeRecoveryRepeat;
    if ((diagnosticsRequiresContent && !foundContent) ||
        !foundResultPath || *testPanelFlow ||
        *testCliRetry || *testSchedulerRetry || *testSteadyFailure ||
        *testProfilePlayer || *testPlayerFullScreen || foundDrainMode ||
        *testProductionView ||
        *testDMGBatteryStage != LFHostTestDMGBatteryStageNone ||
        foundBatterySaveRoot || foundCGBOnlyPath || foundDMGPath ||
        failurePaths.count != 0U || foundRetryPath || nesMode) {
      return NO;
    }
  } else if (foundDiagnosticsRoot) {
    return NO;
  }
  if (*testScreenshotMode != LFHostTestScreenshotModeNone) {
    if (!foundContent || !foundResultPath || !foundScreenshotRoot ||
        foundDiagnosticsMode || *testPanelFlow || *testCliRetry ||
        *testSchedulerRetry || *testSteadyFailure || *testProfilePlayer ||
        *testPlayerFullScreen || foundDrainMode || *testProductionView ||
        *testDMGBatteryStage != LFHostTestDMGBatteryStageNone ||
        foundBatterySaveRoot || foundCGBOnlyPath || foundDMGPath ||
        failurePaths.count != 0U || foundRetryPath || nesMode ||
        foundDiagnosticsRoot ||
        (foundPasteboardName && *testScreenshotMode !=
                                    LFHostTestScreenshotModeCopy) ||
        foundCopyOutput || foundSaveResponse || foundSavePath ||
        foundSaveFailure || foundInspectedBundle || foundDeleteFailure ||
        foundDefaultsSuite) {
      return NO;
    }
  } else if (foundScreenshotRoot) {
    return NO;
  }
  if (*testVideoMode != LFHostTestVideoModeNone) {
    if (!foundContent || !foundResultPath || !foundVideoRoot ||
        foundScreenshotMode || foundDiagnosticsMode || *testPanelFlow ||
        *testCliRetry || *testSchedulerRetry || *testSteadyFailure ||
        *testProfilePlayer || *testPlayerFullScreen || foundDrainMode ||
        *testProductionView ||
        *testDMGBatteryStage != LFHostTestDMGBatteryStageNone ||
        foundBatterySaveRoot || foundCGBOnlyPath || foundDMGPath ||
        failurePaths.count != 0U || foundRetryPath || nesMode ||
        foundDiagnosticsRoot || foundScreenshotRoot || foundPasteboardName ||
        foundCopyOutput || foundSaveResponse || foundSavePath ||
        foundSaveFailure || foundInspectedBundle || foundDeleteFailure ||
        foundDefaultsSuite) {
      return NO;
    }
    if (foundVideoDuration &&
        *testVideoMode != LFHostTestVideoModeDurationLimit) {
      return NO;
    }
    if (foundVideoSize && *testVideoMode != LFHostTestVideoModeSizeLimit) {
      return NO;
    }
    if ((*testVideoMode == LFHostTestVideoModeReplacement ||
         *testVideoMode == LFHostTestVideoModeReplacementFailure ||
         *testVideoMode == LFHostTestVideoModeReplacementSuperseded ||
         *testVideoMode == LFHostTestVideoModeReplacementStarting) &&
        !foundReplacementContentPath) {
      return NO;
    }
  } else if (foundVideoRoot || foundVideoDuration || foundVideoSize) {
    return NO;
  }
  if (foundPasteboardName && !foundDiagnosticsMode &&
      !foundScreenshotMode) {
    return NO;
  }
  *testFailurePaths = [failurePaths copy];
  *closeAfterPresentations = closeCount;
  if ((foundResultPath && closeCount == 0U && !foundDrainMode &&
       !foundCoreWaveAdmission &&
       *testDMGBatteryStage == LFHostTestDMGBatteryStageNone &&
       *testDiagnosticsMode == LFHostTestDiagnosticsModeNone &&
       *testScreenshotMode == LFHostTestScreenshotModeNone &&
       *testVideoMode == LFHostTestVideoModeNone) ||
      ((*testPanelFlow || *testCliRetry || *testProfilePlayer ||
        *testPlayerFullScreen || *testSteadyFailure || nesMode) &&
       (!foundResultPath || closeCount == 0U)) ||
      (*testDMGBatteryStage != LFHostTestDMGBatteryStageNone &&
       !foundResultPath)) {
    return NO;
  }
  if (*testSchedulerRetry &&
      (!foundResultPath || closeCount == 0U || !foundContent)) {
    return NO;
  }
  return YES;
}

static const char *lf_test_result_marker(void) {
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (lf_test_nes_replay) {
    return "installed_macos_host: nes-replay=checkpoints,shutdown result=pass\n";
  }
#endif
  if (lf_test_dmg_battery_stage ==
      (NSUInteger)LFHostTestDMGBatteryStageFirstProcess) {
    return "installed_macos_host: dmg-battery-save=checkpoint-1 "
           "import=default export-before-destroy=pass callbacks=0 result=pass\n";
  }
  if (lf_test_dmg_battery_stage ==
      (NSUInteger)LFHostTestDMGBatteryStageRestartProcess) {
    return "installed_macos_host: dmg-battery-save=checkpoint-2 "
           "import-before-advance=pass export-before-destroy=pass "
           "callbacks=0 result=pass\n";
  }
  if (lf_test_drain_mode ==
      LFHostTestDrainModeReplacementTerminate) {
    return "installed_macos_host: lifecycle=quit phase=replacement "
           "owner-drained=pass main-sentinel=pass reply=once destroy=once result=pass\n";
  }
  if (lf_test_drain_mode ==
      LFHostTestDrainModeReplacementWindowClose) {
    return "installed_macos_host: lifecycle=close phase=replacement "
           "owner-drained=pass main-sentinel=pass destroy=once result=pass\n";
  }
  if (lf_test_drain_mode == LFHostTestDrainModeWindowClose) {
    return "installed_macos_host: lifecycle=close phase=advance "
           "owner-drained=pass main-sentinel=pass destroy=once result=pass\n";
  }
  if (lf_test_drain_mode == LFHostTestDrainModeTerminate) {
    return "installed_macos_host: lifecycle=quit phase=advance "
           "owner-drained=pass main-sentinel=pass destroy=once result=pass\n";
  }
  if (lf_test_drain_mode == LFHostTestDrainModeLoadErrorClose) {
    return "installed_macos_host: lifecycle=close phase=load-error "
           "cleanup=pass error-suppressed=pass result=pass\n";
  }
  if (lf_test_nes_playback) {
    return "installed_macos_host: nes-playback=picker,experimental,oracle,pcm,neutral result=pass\n";
  }
  if (lf_test_nes_interaction) {
    return "installed_macos_host: nes-interaction=native-cancel,input-release,errors=4,retry,live-audio result=pass\n";
  }
  if (lf_test_core_wave_admission) {
    return "installed_macos_host: native_core_wave_admission=picker,cancel,retry,sms,gg,genesis-linear,genesis-sram,keyboard,focus,pause,reset,audio,geometry,cleanup result=pass\n";
  }
  if (lf_test_profile_player) {
    return "installed_macos_host: profile-player=picker,cgb-retry,dmg,a78,dmg replacement-cancel=preserved controls=pass result=pass\n";
  }
  if (lf_test_player_full_screen) {
    return "installed_macos_host: full-screen=entered,exited session=preserved guest-advanced=pass result=pass\n";
  }
  if (lf_test_steady_failure) {
    return "installed_macos_host: steady-failure=cleanup-before-alert ready=cleared actions=disabled retry=available result=pass\n";
  }
  return lf_test_panel_flow
      ? "installed_macos_host: picker=present cancel=idle reader=6 load=2 "
        "allocation=1 retry=presented replacement-cancel=preserved result=pass\n"
      : lf_test_cli_retry
      ? "installed_macos_host: cli=invalid-load error=after-cleanup "
        "retry=presented result=pass\n"
      : lf_test_scheduler_retry
      ? "installed_macos_host: scheduler=overflow cleanup=before-alert "
        "retry=presented result=pass\n"
#if defined(LF_HOST_PROFILE_PAL)
      : "installed_macos_host: profile=muhtari-pal-v1 native-window=pass "
        "presentation=320x292 close=pass result=pass\n";
#else
      : "installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass "
        "presentation=pass close=pass result=pass\n";
#endif
}

static BOOL lf_write_test_result(NSString *path) {
  if (lf_test_production_view && !lf_test_production_view_passed) {
    lf_append_test_progress(@"production-view: result-rejected view-not-verified\n");
    return NO;
  }
  NSString *audioMarker = nil;
  if (lf_test_production_view) {
    audioMarker = [lf_live_audio_output liveEvidenceMarker];
    if (audioMarker == nil) {
      const LFAudioOutputEvidence evidence =
          lf_live_audio_output != nil
              ? [lf_live_audio_output evidence]
              : (LFAudioOutputEvidence){0};
      lf_append_test_progress([NSString
          stringWithFormat:
              @"production-view: result-rejected audio-evidence output=%d lock-free=%d format=%d played=%llu player-stopped=%d engine-stopped=%d callbacks-quiescent=%d\n",
              lf_live_audio_output != nil, evidence.lockFree,
              evidence.outputFormatValid,
              (unsigned long long)evidence.dataPlayedBackCount,
              evidence.playerStopped, evidence.engineStopped,
              evidence.callbacksQuiescent]);
      return NO;
    }
  }
  const char *marker = lf_test_result_marker();
  const size_t markerLength = strlen(marker);
#if defined(LF_HOST_EXPERIMENTAL_NES)
  const char *viewMarker = lf_test_nes_replay
      ? lf_nes_replay_production_view_marker
      : lf_test_nes_playback || lf_test_nes_interaction
          ? lf_nes_production_view_marker
          : lf_production_view_marker;
#else
  const char *viewMarker =
      lf_test_nes_playback || lf_test_nes_interaction
          ? lf_nes_production_view_marker
          : lf_production_view_marker;
#endif
  const size_t productionMarkerLength =
      lf_test_production_view ? strlen(viewMarker) : 0U;
  const char *audioMarkerBytes = audioMarker.UTF8String;
  const size_t audioMarkerLength =
      audioMarkerBytes != NULL ? strlen(audioMarkerBytes) : 0U;
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC,
                        S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    if (lf_test_production_view) {
      lf_append_test_progress([NSString
          stringWithFormat:@"production-view: result-open-failed errno=%d\n",
                               errno]);
    }
    return NO;
  }
#if defined(LF_HOST_EXPERIMENTAL_NES)
  const char *replayResultBytes = lf_test_nes_replay_result.UTF8String;
  const size_t replayResultLength =
      replayResultBytes != NULL ? strlen(replayResultBytes) : 0U;
  const size_t markerCount = lf_test_nes_replay
      ? 4U
      : (lf_test_production_view ? 3U : 1U);
#else
  const char *replayResultBytes = NULL;
  const size_t replayResultLength = 0U;
  const size_t markerCount = lf_test_production_view ? 3U : 1U;
#endif
  const char *markers[] = {marker, viewMarker, audioMarkerBytes,
                           replayResultBytes};
  const size_t lengths[] = {markerLength, productionMarkerLength,
                            audioMarkerLength, replayResultLength};
#if defined(LF_HOST_EXPERIMENTAL_NES)
  if (lf_test_nes_replay && replayResultLength == 0U) {
    (void)close(descriptor);
    return NO;
  }
#endif
  for (size_t markerIndex = 0U; markerIndex < markerCount; ++markerIndex) {
    size_t offset = 0U;
    while (offset < lengths[markerIndex]) {
      const ssize_t count = write(descriptor, markers[markerIndex] + offset,
                                  lengths[markerIndex] - offset);
      if (count < 0 && errno == EINTR) {
        continue;
      }
      if (count <= 0) {
        const int writeError = errno;
        (void)close(descriptor);
        if (lf_test_production_view) {
          lf_append_test_progress([NSString
              stringWithFormat:@"production-view: result-write-failed errno=%d\n",
                                   writeError]);
        }
        return NO;
      }
      offset += (size_t)count;
    }
  }
  const int closeStatus = close(descriptor);
  if (closeStatus != 0 && lf_test_production_view) {
    lf_append_test_progress([NSString
        stringWithFormat:@"production-view: result-close-failed errno=%d\n",
                             errno]);
  }
  return closeStatus == 0;
}

static void lf_append_test_progress(NSString *line) {
  if (lf_test_progress_path == nil || line == nil) {
    return;
  }
  NSData *bytes = [line dataUsingEncoding:NSUTF8StringEncoding];
  if (bytes == nil) {
    return;
  }
  int descriptor = open(lf_test_progress_path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC,
                        S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return;
  }
  size_t offset = 0U;
  while (offset < bytes.length) {
    const ssize_t count = write(descriptor,
                                (const uint8_t *)bytes.bytes + offset,
                                bytes.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      break;
    }
    offset += (size_t)count;
  }
  (void)close(descriptor);
}

static NSString *lf_diagnostics_test_mode_name(LFHostTestDiagnosticsMode mode) {
  switch (mode) {
    case LFHostTestDiagnosticsModeSuccess:
      return @"success";
    case LFHostTestDiagnosticsModeLimit:
      return @"limit";
    case LFHostTestDiagnosticsModeWriteFailure:
      return @"write-failure";
    case LFHostTestDiagnosticsModeInterrupt:
      return @"interrupt";
    case LFHostTestDiagnosticsModeStartFailure:
      return @"start-failure";
    case LFHostTestDiagnosticsModeQuitFinalize:
      return @"quit-finalize";
    case LFHostTestDiagnosticsModeOpenWhileRecording:
      return @"open-while-recording";
    case LFHostTestDiagnosticsModeCloseFinalize:
      return @"close-finalize";
    case LFHostTestDiagnosticsModeRevealFailure:
      return @"reveal-failure";
    case LFHostTestDiagnosticsModeFailureContentRead:
      return @"failure-content-read";
    case LFHostTestDiagnosticsModeFailureProfileRejection:
      return @"failure-profile-rejection";
    case LFHostTestDiagnosticsModeFailureSessionCreate:
      return @"failure-session-create";
    case LFHostTestDiagnosticsModeRecovery:
      return @"recovery";
    case LFHostTestDiagnosticsModeRecoveryRepeat:
      return @"recovery-repeat";
    case LFHostTestDiagnosticsModeRecoveryAbsentRoot:
      return @"recovery-absent-root";
    case LFHostTestDiagnosticsModeCopyReport:
      return @"copy-report";
    case LFHostTestDiagnosticsModeCopyReportFailure:
      return @"copy-report-failure";
    case LFHostTestDiagnosticsModeReportWriteFailure:
      return @"report-write-failure";
    case LFHostTestDiagnosticsModeSaveReportNew:
      return @"save-report-new";
    case LFHostTestDiagnosticsModeSaveReportExisting:
      return @"save-report-existing";
    case LFHostTestDiagnosticsModeSaveCancel:
      return @"save-cancel";
    case LFHostTestDiagnosticsModeSaveFailure:
      return @"save-failure";
    case LFHostTestDiagnosticsModeRetentionPrune:
      return @"retention-prune";
    case LFHostTestDiagnosticsModeRetentionPruneFailure:
      return @"retention-prune-failure";
    case LFHostTestDiagnosticsModeDeleteAll:
      return @"delete-all";
    case LFHostTestDiagnosticsModeDeleteAllPartial:
      return @"delete-all-partial";
    case LFHostTestDiagnosticsModeSaveFailureRecord:
      return @"save-failure-record";
    case LFHostTestDiagnosticsModeNone:
      return @"none";
  }
  return @"none";
}

static BOOL lf_write_diagnostics_test_result_extra(NSString *path,
                                                   NSString *mode,
                                                   NSString *extraLine) {
  if (path == nil || path.length == 0U || mode == nil) {
    return NO;
  }
  NSMutableString *line = [NSMutableString
      stringWithFormat:
          @"installed_macos_host: native-diagnostics mode=%@ result=pass\n",
          mode];
  if (extraLine.length > 0U) {
    [line appendString:extraLine];
  }
  NSData *bytes = [line dataUsingEncoding:NSUTF8StringEncoding];
  if (bytes == nil) {
    return NO;
  }
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return NO;
  }
  size_t offset = 0U;
  BOOL written = YES;
  while (offset < bytes.length) {
    const ssize_t count =
        write(descriptor, (const uint8_t *)bytes.bytes + offset,
              bytes.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      written = NO;
      break;
    }
    offset += (size_t)count;
  }
  if (close(descriptor) != 0) {
    written = NO;
  }
  return written;
}

static BOOL lf_write_diagnostics_test_result(NSString *path, NSString *mode) {
  return lf_write_diagnostics_test_result_extra(path, mode, nil);
}

static NSString *lf_screenshot_test_mode_name(LFHostTestScreenshotMode mode) {
  switch (mode) {
    case LFHostTestScreenshotModeDisabled:
      return @"disabled";
    case LFHostTestScreenshotModeSave:
      return @"save";
    case LFHostTestScreenshotModePaused:
      return @"paused";
    case LFHostTestScreenshotModeCopy:
      return @"copy";
    case LFHostTestScreenshotModeUnwritable:
      return @"unwritable";
    case LFHostTestScreenshotModeNone:
      return @"none";
  }
  return @"none";
}

static BOOL lf_write_screenshot_test_result(NSString *path, NSString *mode) {
  if (path == nil || path.length == 0U || mode == nil) {
    return NO;
  }
  NSString *line =
      [NSString stringWithFormat:
                    @"installed_macos_host: native-screenshot mode=%@ "
                    @"result=pass\n",
                    mode];
  NSData *bytes = [line dataUsingEncoding:NSUTF8StringEncoding];
  if (bytes == nil) {
    return NO;
  }
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC,
                        S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return NO;
  }
  size_t offset = 0U;
  BOOL written = YES;
  while (offset < bytes.length) {
    const ssize_t count =
        write(descriptor, (const uint8_t *)bytes.bytes + offset,
              bytes.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      written = NO;
      break;
    }
    offset += (size_t)count;
  }
  if (close(descriptor) != 0) {
    written = NO;
  }
  return written;
}

static NSString *lf_video_test_mode_name(LFHostTestVideoMode mode) {
  switch (mode) {
    case LFHostTestVideoModeStartStop:
      return @"start-stop";
    case LFHostTestVideoModePaused:
      return @"paused";
    case LFHostTestVideoModeDurationLimit:
      return @"duration-limit";
    case LFHostTestVideoModeSizeLimit:
      return @"size-limit";
    case LFHostTestVideoModeReplacement:
      return @"replacement";
    case LFHostTestVideoModeQuit:
      return @"quit";
    case LFHostTestVideoModeUnwritable:
      return @"unwritable";
    case LFHostTestVideoModeExclusivity:
      return @"exclusivity";
    case LFHostTestVideoModeQuitStarting:
      return @"quit-starting";
    case LFHostTestVideoModeReplacementStarting:
      return @"replacement-starting";
    case LFHostTestVideoModeA78Cadence:
      return @"a78-cadence";
    case LFHostTestVideoModeDiskFull:
      return @"disk-full";
    case LFHostTestVideoModeWriteFailure:
      return @"write-failure";
    case LFHostTestVideoModeReplacementFailure:
      return @"replacement-failure";
    case LFHostTestVideoModeReplacementSuperseded:
      return @"replacement-superseded";
    case LFHostTestVideoModeClose:
      return @"close";
    case LFHostTestVideoModeFinalizeTimeout:
      return @"finalize-timeout";
    case LFHostTestVideoModeStopReplace:
      return @"stop-replace";
    case LFHostTestVideoModePlaybackEnd:
      return @"playback-end";
    case LFHostTestVideoModePauseFailure:
      return @"pause-failure";
    case LFHostTestVideoModeNone:
      return @"none";
  }
  return @"none";
}

static BOOL lf_write_video_test_result(NSString *path, NSString *mode) {
  if (path == nil || path.length == 0U || mode == nil) {
    return NO;
  }
  NSString *line =
      [NSString stringWithFormat:
                    @"installed_macos_host: native-video-recording mode=%@ "
                    @"result=pass\n",
                    mode];
  NSData *bytes = [line dataUsingEncoding:NSUTF8StringEncoding];
  if (bytes == nil) {
    return NO;
  }
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC,
                        S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return NO;
  }
  size_t offset = 0U;
  BOOL written = YES;
  while (offset < bytes.length) {
    const ssize_t count =
        write(descriptor, (const uint8_t *)bytes.bytes + offset,
              bytes.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      written = NO;
      break;
    }
    offset += (size_t)count;
  }
  if (close(descriptor) != 0) {
    written = NO;
  }
  return written;
}

static void lf_configure_early_test_progress(int argc,
                                             const char *argv[]) {
  BOOL isProductionViewSmoke = NO;
  for (int index = 1; index < argc; ++index) {
    if (strcmp(argv[index], "--test-production-view") == 0 ||
        strcmp(argv[index], "--test-profile-player") == 0 ||
        strcmp(argv[index], "--test-player-full-screen") == 0 ||
        strcmp(argv[index], "--test-core-wave-admission") == 0 ||
        strcmp(argv[index], "--test-steady-failure") == 0 ||
        strcmp(argv[index], "--test-dmg-save-first") == 0 ||
        strcmp(argv[index], "--test-dmg-save-restart") == 0 ||
        strcmp(argv[index], "--test-nes-playback") == 0 ||
        strcmp(argv[index], "--test-nes-interaction") == 0 ||
        strcmp(argv[index], "--test-diagnostics") == 0 ||
        strcmp(argv[index], "--test-screenshot") == 0 ||
        strcmp(argv[index], "--test-video") == 0) {
      isProductionViewSmoke = YES;
      break;
    }
  }
  if (!isProductionViewSmoke) {
    return;
  }

  for (int index = 1; index + 1 < argc; ++index) {
    if (strcmp(argv[index], "--test-result-file") != 0) {
      continue;
    }
    NSString *resultPath = [NSString stringWithUTF8String:argv[index + 1]];
    if (resultPath != nil && resultPath.length > 0U) {
      lf_test_progress_path =
          [resultPath stringByAppendingString:@".progress"];
      lf_append_test_progress(@"app-start: main-entered\n");
    }
    return;
  }
}

#if defined(LF_HOST_CORE_WAVE)
static BOOL lf_test_product_open_request(int argc, const char *const argv[],
                                         BOOL expectedAccepted,
                                         NSString *expectedPath,
                                         BOOL expectedSRAM) {
  NSString *path = nil;
  NSString *firmwarePath = nil;
  BOOL useSRAM = NO;
  const BOOL accepted = lf_parse_product_open_request(
      argc, argv, &path, &useSRAM, &firmwarePath);
  return accepted == expectedAccepted &&
      (expectedAccepted
           ? (((path == nil && expectedPath == nil) ||
               [path isEqualToString:expectedPath]) &&
              useSRAM == expectedSRAM && firmwarePath == nil)
           : (path == nil && !useSRAM && firmwarePath == nil));
}

static int lf_run_product_open_request_tests(void) {
  static const char *const noArguments[] = {"libfuturo", NULL};
  static const char *const sms[] = {
      "libfuturo", "--content", "fixtures/Diagnostic.SMS", NULL};
  static const char *const genesisSRAM[] = {
      "libfuturo", "--content", "fixtures/diagnostic.BIN",
      "--genesis-sram", NULL};
  static const char *const genesisMD[] = {
      "libfuturo", "--content", "fixtures/diagnostic.MD",
      "--genesis-sram", NULL};
  static const char *const genesisGEN[] = {
      "libfuturo", "--content", "fixtures/diagnostic.GEN",
      "--genesis-sram", NULL};
  static const char *const flagAsValue[] = {
      "libfuturo", "--content", "--test-production-view", NULL};
  static const char *const duplicateContent[] = {
      "libfuturo", "--content", "one.sms", "--content", "two.sms", NULL};
  static const char *const missingContent[] = {
      "libfuturo", "--content", NULL};
  static const char *const emptyContent[] = {
      "libfuturo", "--content", "", NULL};
  static const char *const sramForSMS[] = {
      "libfuturo", "--content", "one.sms", "--genesis-sram", NULL};
  static const char *const duplicateSRAM[] = {
      "libfuturo", "--content", "one.bin", "--genesis-sram",
      "--genesis-sram", NULL};
  static const char *const SRAMWithoutContent[] = {
      "libfuturo", "--genesis-sram", NULL};
  static const char *const unknown[] = {"libfuturo", "--unknown", NULL};
  static const char *const testControl[] = {
      "libfuturo", "--test-panel-flow", NULL};
  BOOL passed =
      lf_test_product_open_request(1, noArguments, YES, nil, NO) &&
      lf_test_product_open_request(3, sms, YES, @"fixtures/Diagnostic.SMS", NO) &&
      lf_test_product_open_request(4, genesisSRAM, YES,
                                   @"fixtures/diagnostic.BIN", YES) &&
      lf_test_product_open_request(4, genesisMD, YES,
                                   @"fixtures/diagnostic.MD", YES) &&
      lf_test_product_open_request(4, genesisGEN, YES,
                                   @"fixtures/diagnostic.GEN", YES) &&
      lf_test_product_open_request(3, flagAsValue, NO, nil, NO) &&
      lf_test_product_open_request(5, duplicateContent, NO, nil, NO) &&
      lf_test_product_open_request(2, missingContent, NO, nil, NO) &&
      lf_test_product_open_request(3, emptyContent, NO, nil, NO) &&
      lf_test_product_open_request(4, sramForSMS, NO, nil, NO) &&
      lf_test_product_open_request(5, duplicateSRAM, NO, nil, NO) &&
      lf_test_product_open_request(2, SRAMWithoutContent, NO, nil, NO) &&
      lf_test_product_open_request(2, unknown, NO, nil, NO) &&
      lf_test_product_open_request(2, testControl, NO, nil, NO);
#if defined(LF_HOST_COLECOLOCO)
  static const char *const colecoOpen[] = {
      "libfuturo", "--colecoloco-firmware", "fixtures/original-fw.rom",
      "--content", "fixtures/gem-grid.col", NULL};
  static const char *const colecoFirmwareForGenesis[] = {
      "libfuturo", "--colecoloco-firmware", "fixtures/original-fw.rom",
      "--content", "fixtures/game.gen", NULL};
  NSString *colecoContentPath = nil;
  NSString *colecoFirmwarePath = nil;
  BOOL colecoSRAM = NO;
  const BOOL colecoAccepted = lf_parse_product_open_request(
      5, colecoOpen, &colecoContentPath, &colecoSRAM,
      &colecoFirmwarePath);
  const BOOL validPair = colecoAccepted &&
      [colecoContentPath isEqualToString:@"fixtures/gem-grid.col"] &&
      [colecoFirmwarePath isEqualToString:@"fixtures/original-fw.rom"] && !colecoSRAM;
  const BOOL mismatchedFirmwareAccepted = lf_parse_product_open_request(
      5, colecoFirmwareForGenesis, &colecoContentPath, &colecoSRAM,
      &colecoFirmwarePath);
  passed = passed && validPair && !mismatchedFirmwareAccepted &&
      colecoContentPath == nil && colecoFirmwarePath == nil && !colecoSRAM;
#endif
  if (!passed) {
    (void)fputs("host_core_wave_open_request: parser=failed\n", stderr);
    return EXIT_FAILURE;
  }
  (void)puts("host_core_wave_open_request: picker=default content=single-path genesis-extensions=md,gen,bin explicit-sram=only-genesis malformed=refused-before-appkit result=pass");
  return EXIT_SUCCESS;
}
#endif

#if defined(LF_HOST_COLECOLOCO) && defined(LF_MACOS_HOST_TESTING)
int LFHostRunColecoVisionAdmissionTest(NSString *firmwarePath, NSString *cartPath);
#endif

int LFHostTestMain(int argc, const char *argv[]) {
  @autoreleasepool {
#if defined(LF_HOST_COLECOLOCO) && defined(LF_MACOS_HOST_TESTING)
    if (argc == 4 &&
        strcmp(argv[1], "--test-colecoloco-admission") == 0) {
      NSString *firmwarePath = [NSString stringWithUTF8String:argv[2]];
      NSString *cartridgePath = [NSString stringWithUTF8String:argv[3]];
      if (firmwarePath == nil || cartridgePath == nil) {
        return EXIT_FAILURE;
      }
      return LFHostRunColecoVisionAdmissionTest(firmwarePath,
                                               cartridgePath);
    }
#endif
#if defined(LF_HOST_CORE_WAVE)
    if (argc == 2 &&
        strcmp(argv[1], "--test-core-wave-open-request") == 0) {
      return lf_run_product_open_request_tests();
    }
#endif
#if defined(LF_HOST_EXPERIMENTAL_NES)
    if (argc == 3 && strcmp(argv[1],
                            "--test-validate-nes-replay-context") == 0) {
      NSString *contextPath = [NSString stringWithUTF8String:argv[2]];
      const BOOL valid = contextPath != nil &&
          lf_read_nes_replay_context(contextPath) != nil;
      (void)fputs(valid ? "nes_replay_context_probe: valid\n"
                        : "nes_replay_context_probe: refused\n",
                  valid ? stdout : stderr);
      return valid ? EXIT_SUCCESS : EXIT_FAILURE;
    }
#endif
    lf_configure_early_test_progress(argc, argv);
    NSString *contentPath = nil;
    NSArray<NSString *> *testFailurePaths = nil;
    NSString *testNESFixturePath = nil;
    NSString *testRetryPath = nil;
    NSString *testCGBOnlyPath = nil;
    NSString *testDMGPath = nil;
    NSString *testReplacementContentPath = nil;
    NSString *testResultPath = nil;
    NSString *testBatterySaveRootPath = nil;
    NSString *testCoreWaveInvalidPath = nil;
    NSString *testCoreWaveSMSPath = nil;
    NSString *testCoreWaveGGPath = nil;
    NSString *testCoreWaveGenesisPath = nil;
    NSString *testCoreWaveScreenshotRootPath = nil;
    BOOL testPanelFlow = NO;
    BOOL testCliRetry = NO;
    BOOL testSchedulerRetry = NO;
    BOOL testSteadyFailure = NO;
    BOOL testProfilePlayer = NO;
    BOOL testCoreWaveAdmission = NO;
    BOOL testPlayerFullScreen = NO;
    BOOL testProductionView = NO;
    LFHostTestDMGBatteryStage testDMGBatteryStage =
        LFHostTestDMGBatteryStageNone;
    LFHostTestDrainMode testDrainMode = LFHostTestDrainModeNone;
    NSUInteger closeAfterPresentations = 0U;
    LFHostTestDiagnosticsMode testDiagnosticsMode =
        LFHostTestDiagnosticsModeNone;
    LFHostTestScreenshotMode testScreenshotMode =
        LFHostTestScreenshotModeNone;
    NSString *testScreenshotRootPath = nil;
    LFHostTestVideoMode testVideoMode = LFHostTestVideoModeNone;
    NSString *testVideoRootPath = nil;
    double testVideoDurationSeconds = 0.0;
    unsigned long long testVideoSizeBytes = 0U;
    NSString *testDiagnosticsRootPath = nil;
    NSString *testDefaultsSuiteName = nil;
    NSString *testPasteboardName = nil;
    NSString *testCopyOutputPath = nil;
    NSString *testSaveResponse = nil;
    NSString *testSavePath = nil;
    BOOL testSaveFailure = NO;
    NSString *testInspectedBundlePath = nil;
    NSString *testDeleteFailureBundleName = nil;
#if defined(LF_HOST_EXPERIMENTAL_NES)
    NSString *testNESReplayPath = nil;
#endif
    if (!lf_parse_arguments(argc, argv, &contentPath,
                            &testFailurePaths, &testNESFixturePath,
                            &testRetryPath, &testCGBOnlyPath, &testDMGPath,
                            &testReplacementContentPath, &testPanelFlow,
                            &testCliRetry, &testSchedulerRetry,
                            &testSteadyFailure,
                            &testProfilePlayer, &testCoreWaveAdmission,
                            &testCoreWaveInvalidPath, &testCoreWaveSMSPath,
                            &testCoreWaveGGPath, &testCoreWaveGenesisPath,
                            &testCoreWaveScreenshotRootPath,
                            &testPlayerFullScreen,
                            &testDrainMode,
                            &closeAfterPresentations, &testResultPath,
                            &testProductionView, &testDMGBatteryStage,
                             &testBatterySaveRootPath,
                             &testDiagnosticsMode,
                             &testScreenshotMode,
                             &testScreenshotRootPath,
                             &testVideoMode,
                             &testVideoRootPath,
                             &testVideoDurationSeconds,
                             &testVideoSizeBytes,
                             &testDiagnosticsRootPath,
                             &testDefaultsSuiteName,
                             &testPasteboardName,
                             &testCopyOutputPath,
                             &testSaveResponse,
                             &testSavePath,
                             &testSaveFailure,
                             &testInspectedBundlePath,
                             &testDeleteFailureBundleName
#if defined(LF_HOST_EXPERIMENTAL_NES)
                             , &testNESReplayPath
#endif
                             )) {
      lf_append_test_progress([NSString
          stringWithFormat:@"app-start: arguments=rejected argc=%d\n", argc]);
      (void)fprintf(stderr,
                    "usage: installed_macos_host [--content <file>] [--test-close-after-presentations count --test-result-file path [--test-production-view|--test-player-full-screen]] [--test-profile-player dmg-fixture cgb-fixture a78-fixture --test-close-after-presentations count --test-result-file path] [--test-panel-flow --test-panel-failure path... --test-retry path] [--content invalid --test-cli-retry path] [--content path --test-scheduler-retry path --test-close-after-presentations count --test-result-file path] [--content path --test-steady-failure --test-close-after-presentations count --test-result-file path] [--test-drain-close|--test-drain-quit|--test-drain-close-error --content path --test-result-file path] [--content path --test-diagnostics success|limit|write-failure|interrupt|start-failure|quit-finalize|open-while-recording|close-finalize|reveal-failure|recovery|recovery-repeat|recovery-absent-root|copy-report|copy-report-failure|save-report-new|save-report-existing|save-cancel|save-failure|retention-prune|retention-prune-failure [--test-diagnostics-root path] [--test-defaults-suite name] [--test-pasteboard-name name --test-copy-output path] [--test-save-response ok|cancel --test-save-path path] [--test-inspected-bundle path] --test-result-file path]\n");
      return EXIT_FAILURE;
    }
    lf_test_result_path = testResultPath;
    lf_test_panel_flow = testPanelFlow;
    lf_test_cli_retry = testCliRetry;
    lf_test_scheduler_retry = testSchedulerRetry;
    lf_test_steady_failure = testSteadyFailure;
    lf_test_profile_player = testProfilePlayer;
    lf_test_core_wave_admission = testCoreWaveAdmission;
    lf_test_player_full_screen = testPlayerFullScreen;
    lf_test_production_view = testProductionView ||
        lf_test_nes_playback || lf_test_nes_interaction;
    lf_test_production_view_passed = NO;
    lf_test_dmg_battery_stage = (NSUInteger)testDMGBatteryStage;
    if ((testPanelFlow || testCliRetry || testSchedulerRetry ||
         testSteadyFailure ||
         testProfilePlayer || testCoreWaveAdmission || testPlayerFullScreen || testProductionView ||
         lf_test_nes_playback || lf_test_nes_interaction ||
         testDMGBatteryStage != LFHostTestDMGBatteryStageNone ||
         testDrainMode != LFHostTestDrainModeNone ||
         testDiagnosticsMode != LFHostTestDiagnosticsModeNone ||
         testScreenshotMode != LFHostTestScreenshotModeNone ||
         testVideoMode != LFHostTestVideoModeNone) &&
        testResultPath != nil) {
      lf_test_progress_path =
          [testResultPath stringByAppendingString:@".progress"];
    }
    if (testSteadyFailure) {
      lf_append_test_progress(@"app-start: arguments=accepted mode=steady-failure\n");
    }
    if (testCoreWaveAdmission) {
      lf_append_test_progress(@"app-start: arguments=accepted mode=core-wave\n");
    }
    if (testProductionView) {
      lf_append_test_progress(@"app-start: arguments=accepted mode=production-view\n");
    }
    if (lf_test_nes_playback || lf_test_nes_interaction) {
      lf_append_test_progress(@"app-start: arguments=accepted mode=experimental-nes\n");
    }
    lf_test_drain_mode = testDrainMode;
    if (testSteadyFailure) {
      lf_append_test_progress(@"app-start: appkit-load=begin\n");
    }
    if (testProductionView || lf_test_nes_playback || lf_test_nes_interaction) {
      lf_append_test_progress(@"app-start: appkit-load=begin\n");
    }
    const BOOL appKitLoaded = NSApplicationLoad();
    if (!appKitLoaded) {
      if (testSteadyFailure) {
        lf_append_test_progress(@"app-start: appkit-load=failed\n");
      }
      if (testProductionView || lf_test_nes_playback || lf_test_nes_interaction) {
        lf_append_test_progress(@"app-start: appkit-load=failed\n");
      }
      (void)fprintf(stderr,
                    "The native application environment is unavailable.\n");
      return EXIT_FAILURE;
    }
    NSApplication *application = NSApp;
    if (application == nil) {
      if (testSteadyFailure) {
        lf_append_test_progress(@"app-start: appkit-instance=missing\n");
      }
      if (testProductionView || lf_test_nes_playback || lf_test_nes_interaction) {
        lf_append_test_progress(@"app-start: appkit-instance=missing\n");
      }
      (void)fprintf(stderr,
                    "The native application environment is unavailable.\n");
      return EXIT_FAILURE;
    }
    if (testSteadyFailure) {
      lf_append_test_progress(@"app-start: appkit-load=passed\n");
    }
    if (testProductionView || lf_test_nes_playback || lf_test_nes_interaction) {
      lf_append_test_progress(@"app-start: appkit-load=passed\n");
    }
    LFHostApplicationDelegate *delegate =
        [[LFHostApplicationDelegate alloc] init];
    delegate.contentPath = contentPath;
    delegate.testFailurePaths = testFailurePaths;
    delegate.testNESFixturePath = testNESFixturePath;
#if defined(LF_HOST_EXPERIMENTAL_NES)
    delegate.testNESReplayPath = testNESReplayPath;
#endif
    delegate.testNESProfileMismatchPath =
        lf_test_nes_interaction ? testFailurePaths.lastObject : nil;
    delegate.testNESPlayback = lf_test_nes_playback;
    delegate.testNESInteraction = lf_test_nes_interaction;
    delegate.testRetryPath = testRetryPath;
    delegate.testCGBOnlyPath = testCGBOnlyPath;
    delegate.testDMGPath = testDMGPath;
    delegate.testReplacementContentPath = testReplacementContentPath;
    delegate.testPanelFlow = testPanelFlow;
    delegate.testCliRetry = testCliRetry;
    delegate.testSchedulerRetry = testSchedulerRetry;
    delegate.testSteadyFailure = testSteadyFailure;
    delegate.testProfilePlayer = testProfilePlayer;
    delegate.testCoreWaveAdmission = testCoreWaveAdmission;
    delegate.testCoreWaveInvalidPath = testCoreWaveInvalidPath;
    delegate.testCoreWaveSMSPath = testCoreWaveSMSPath;
    delegate.testCoreWaveGGPath = testCoreWaveGGPath;
    delegate.testCoreWaveGenesisPath = testCoreWaveGenesisPath;
    delegate.testCoreWaveScreenshotRootPath = testCoreWaveScreenshotRootPath;
    delegate.testPlayerFullScreen = testPlayerFullScreen;
    delegate.testDMGBatteryStage = testDMGBatteryStage;
    delegate.testBatterySaveRootPath = testBatterySaveRootPath;
    delegate.testProductionView = testProductionView;
    delegate.testDrainMode = testDrainMode;
    delegate.closeAfterPresentations = closeAfterPresentations;
    delegate.testDiagnosticsMode = testDiagnosticsMode;
    delegate.testScreenshotMode = testScreenshotMode;
    delegate.testScreenshotRootPath = testScreenshotRootPath;
    delegate.testVideoMode = testVideoMode;
    delegate.testVideoRootPath = testVideoRootPath;
    delegate.testVideoDurationSeconds = testVideoDurationSeconds;
    delegate.testVideoSizeBytes = testVideoSizeBytes;
    delegate.testDiagnosticsRootPath = testDiagnosticsRootPath;
    delegate.testDefaultsSuiteName = testDefaultsSuiteName;
    delegate.testPasteboardName = testPasteboardName;
    delegate.testCopyOutputPath = testCopyOutputPath;
    delegate.testSaveResponse = testSaveResponse;
    delegate.testSavePath = testSavePath;
    delegate.testSaveFailure = testSaveFailure;
    delegate.testInspectedBundlePath = testInspectedBundlePath;
    delegate.testDeleteFailureBundleName = testDeleteFailureBundleName;
#if defined(LF_MACOS_HOST_TESTING)
    [delegate configureTestPanelResponseQueue];
#endif
    [application setDelegate:delegate];
    if (testSteadyFailure) {
      lf_append_test_progress(@"app-start: delegate-installed\n");
    }
    if (testSteadyFailure) {
      lf_append_test_progress(@"app-start: host-start=begin\n");
    }
    [delegate startHost];
    if (testSteadyFailure) {
      lf_append_test_progress(@"app-start: host-start=returned\n");
    }
    if (testSteadyFailure) {
      lf_append_test_progress(@"app-start: event-loop=begin\n");
    }
    [application run];
    if (testDrainMode != LFHostTestDrainModeNone) {
      if (![delegate finishDrainTest] ||
          !lf_write_test_result(testResultPath)) {
        return EXIT_FAILURE;
      }
      (void)fputs(lf_test_result_marker(), stdout);
      (void)fflush(stdout);
    }
    return delegate.exitCode;
  }
}
#elif defined(LF_MACOS_HOST_PRODUCT_ENTRY)
int main(int argc, const char *argv[]) {
#if !defined(LF_HOST_CORE_WAVE)
  (void)argv;
  if (argc != 1) {
    (void)fputs("Application-specific arguments are not supported.\n", stderr);
    return EXIT_FAILURE;
  }
#endif
  @autoreleasepool {
#if defined(LF_HOST_CORE_WAVE)
    NSString *launchContentPath = nil;
    NSString *launchColecoFirmwarePath = nil;
    BOOL launchGenesisSRAM = NO;
    if (!lf_parse_product_open_request(argc, argv, &launchContentPath,
                                       &launchGenesisSRAM,
                                       &launchColecoFirmwarePath)) {
      (void)fputs("Invalid command-line arguments. Use --content <file> and optionally --genesis-sram for Genesis content.\n",
                  stderr);
      return EXIT_FAILURE;
    }
#endif
    if (!NSApplicationLoad()) {
      (void)fprintf(stderr,
                    "The native application environment is unavailable.\n");
      return EXIT_FAILURE;
    }
    NSApplication *application = NSApp;
    if (application == nil) {
      (void)fprintf(stderr,
                    "The native application environment is unavailable.\n");
      return EXIT_FAILURE;
    }
    LFHostApplicationDelegate *delegate =
        [[LFHostApplicationDelegate alloc] init];
#if defined(LF_HOST_CORE_WAVE)
    delegate.launchContentPath = launchContentPath;
    delegate.launchGenesisSRAM = launchGenesisSRAM;
#if defined(LF_HOST_COLECOLOCO)
    delegate.launchColecoFirmwarePath = launchColecoFirmwarePath;
#endif
#endif
    [application setDelegate:delegate];
    [delegate startHost];
    [application run];
    return EXIT_SUCCESS;
  }
}
#else
#error "Select exactly one macOS host entry"
#endif
