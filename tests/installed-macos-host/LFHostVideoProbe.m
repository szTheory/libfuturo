/* SPDX-License-Identifier: MIT */
/*
 * Test-only independent decoder for a published MP4. Errors name a check and a
 * basename at most, never a directory or a metadata value.
 */
#import "LFHostVideoProbe.h"

#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>

#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

/* The synchronous asset accessors are enough for a finished local file. */
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

static NSString *const kLFHostVideoProbeErrorDomain =
    @"LFHostVideoProbeErrorDomain";
static const int kLFHostVideoProbePixelTolerance = 8;
static const NSUInteger kLFHostVideoProbeStripRows = 8U;
/* A quarter of the fixture tone's peak: above codec noise on silence. */
static const int kLFHostVideoProbeAudibleMagnitude = 3000;
/* Mean absolute difference per byte; identical frames decode near zero. */
static const double kLFHostVideoProbeStripDifference = 1.5;

LFHostVideoProbeExpectation LFHostVideoProbeDefaultExpectation(void) {
  LFHostVideoProbeExpectation expectation = {0};
  expectation.expectedFrames = LFHostVideoProbeAny;
  expectation.expectedChannels = LFHostVideoProbeAny;
  expectation.expectedSampleRate = 48000;
  expectation.expectedSamples = LFHostVideoProbeAny;
  expectation.expectedPeakLeft = -1;
  expectation.expectedPeakRight = -1;
  expectation.requireBT709 = YES;
  return expectation;
}

const char *LFHostVideoProbeFailureName(NSInteger code) {
  static const char *const kNames[] = {
      "none",          "unreadable", "tracks",      "dimensions",
      "orientation",   "sample-rate", "channels",   "color",
      "metadata",      "frames",     "pixels",      "frame-order",
      "audio-missing", "samples",    "peaks",       "timing",
      "parity",        "privacy",
  };
  const NSInteger count = (NSInteger)(sizeof(kNames) / sizeof(kNames[0]));
  return code > 0 && code < count ? kNames[code] : "unknown";
}

static BOOL lf_probe_fail(NSError **error, LFHostVideoProbeFailure failure,
                          NSString *detail) {
  if (error != NULL) {
    *error = [NSError
        errorWithDomain:kLFHostVideoProbeErrorDomain
                   code:failure
               userInfo:@{NSLocalizedDescriptionKey : detail}];
  }
  return NO;
}

static BOOL lf_probe_extension_is_bt709(CMFormatDescriptionRef format,
                                        CFStringRef key, CFStringRef expected) {
  if (format == NULL) {
    return NO;
  }
  CFTypeRef value = CMFormatDescriptionGetExtension(format, key);
  return value != NULL && CFEqual(value, expected);
}

/* Records identifiers only: a value could hold a path or a content name. */
static void lf_probe_collect_metadata(AVURLAsset *asset,
                                      LFHostVideoProbeResult *result) {
  NSMutableOrderedSet<NSString *> *names = [NSMutableOrderedSet orderedSet];
  NSArray<AVMetadataItem *> *items =
      [asset.commonMetadata arrayByAddingObjectsFromArray:asset.metadata];
  for (AVMetadataItem *item in items) {
    NSString *name = item.identifier != nil ? item.identifier : @"unidentified";
    [names addObject:[name stringByReplacingOccurrencesOfString:@" "
                                                     withString:@""]];
  }
  result->metadataEmpty = items.count == 0U;
  NSString *joined = names.count > 0U
                         ? [names.array componentsJoinedByString:@","]
                         : @"none";
  (void)strlcpy(result->metadataIdentifiers, joined.UTF8String,
                sizeof(result->metadataIdentifiers));
}

/* Returns a neutral name for the first path or content marker in the file. The
   extension markers are at least four bytes so compressed media does not match
   them by chance. */
static NSString *lf_probe_leaked_marker(NSData *bytes) {
  const char *const markers[] = {"/Users/", "/home/", ".a26", ".a78",
                                 ".nes",    ".gbc",   ".sav", ".rom"};
  for (size_t index = 0U; index < sizeof(markers) / sizeof(markers[0]);
       ++index) {
    if (memmem(bytes.bytes, bytes.length, markers[index],
               strlen(markers[index])) != NULL) {
      return [NSString stringWithFormat:@"marker %s", markers[index]];
    }
  }
  const char *home = getenv("HOME");
  if (home != NULL && strlen(home) > 1U &&
      memmem(bytes.bytes, bytes.length, home, strlen(home)) != NULL) {
    return @"the home directory";
  }
  return nil;
}

/* Checks dimensions and pixels of one decoded frame and copies its top strip.
   *mismatch names the failed check. */
static BOOL lf_probe_frame(CVImageBufferRef image,
                           const LFHostVideoProbeExpectation *expectation,
                           const LFHostVideoProbeResult *result,
                           NSMutableData *strip,
                           LFHostVideoProbeFailure *mismatch) {
  const size_t width = CVPixelBufferGetWidth(image);
  const size_t height = CVPixelBufferGetHeight(image);
  if (width != result->width || height != result->height ||
      height < kLFHostVideoProbeStripRows) {
    *mismatch = LFHostVideoProbeFailureDimensions;
    return NO;
  }
  if (CVPixelBufferLockBaseAddress(image, kCVPixelBufferLock_ReadOnly) !=
      kCVReturnSuccess) {
    *mismatch = LFHostVideoProbeFailureUnreadable;
    return NO;
  }
  const uint8_t *base = (const uint8_t *)CVPixelBufferGetBaseAddress(image);
  const size_t stride = CVPixelBufferGetBytesPerRow(image);
  BOOL matches = YES;
  for (NSUInteger index = 0U; matches && index < expectation->pixelCount;
       ++index) {
    const LFHostVideoProbePixel expected = expectation->pixels[index];
    if (expected.x >= width || expected.y >= height) {
      matches = NO;
      break;
    }
    const uint8_t *pixel = base + expected.y * stride + expected.x * 4U;
    matches =
        abs((int)pixel[2] - (int)expected.r) <=
            kLFHostVideoProbePixelTolerance &&
        abs((int)pixel[1] - (int)expected.g) <=
            kLFHostVideoProbePixelTolerance &&
        abs((int)pixel[0] - (int)expected.b) <= kLFHostVideoProbePixelTolerance;
  }
  strip.length = width * 4U * kLFHostVideoProbeStripRows;
  uint8_t *destination = (uint8_t *)strip.mutableBytes;
  for (NSUInteger y = 0U; y < kLFHostVideoProbeStripRows; ++y) {
    memcpy(destination + y * width * 4U, base + y * stride, width * 4U);
  }
  CVPixelBufferUnlockBaseAddress(image, kCVPixelBufferLock_ReadOnly);
  if (!matches) {
    *mismatch = LFHostVideoProbeFailurePixels;
  }
  return matches;
}

static double lf_probe_mean_difference(NSData *first, NSData *second) {
  if (first.length == 0U || first.length != second.length) {
    return 0.0;
  }
  const uint8_t *a = (const uint8_t *)first.bytes;
  const uint8_t *b = (const uint8_t *)second.bytes;
  uint64_t total = 0U;
  for (NSUInteger index = 0U; index < first.length; ++index) {
    total += (uint64_t)abs((int)a[index] - (int)b[index]);
  }
  return (double)total / (double)first.length;
}

static void lf_probe_measure_peaks(CMSampleBufferRef sample,
                                   NSUInteger channels,
                                   LFHostVideoProbeResult *result) {
  CMBlockBufferRef block = CMSampleBufferGetDataBuffer(sample);
  const size_t length = block != NULL ? CMBlockBufferGetDataLength(block) : 0U;
  if (length == 0U) {
    return;
  }
  NSMutableData *copy = [NSMutableData dataWithLength:length];
  if (CMBlockBufferCopyDataBytes(block, 0U, length, copy.mutableBytes) !=
      noErr) {
    return;
  }
  const int16_t *pcm = (const int16_t *)copy.bytes;
  for (size_t index = 0U; index < length / sizeof(int16_t); ++index) {
    const int magnitude = abs((int)pcm[index]);
    const size_t channel = index % channels;
    if (magnitude >= kLFHostVideoProbeAudibleMagnitude &&
        isnan(result->audibleOnsetSeconds)) {
      result->audibleOnsetSeconds =
          (double)(result->samples + index / channels) /
          (double)result->sampleRate;
    }
    if (channel == 0U && magnitude > result->peakLeft) {
      result->peakLeft = magnitude;
    } else if (channel == 1U && magnitude > result->peakRight) {
      result->peakRight = magnitude;
    }
  }
}

BOOL LFHostVideoProbeFile(NSURL *url,
                          const LFHostVideoProbeExpectation *expectation,
                          LFHostVideoProbeResult *result, NSError **error) {
  *result = (LFHostVideoProbeResult){0};
  result->firstVideoPTS = NAN;
  result->lastVideoPTS = NAN;
  result->firstAudioPTS = NAN;
  result->audibleOnsetSeconds = NAN;
  (void)strlcpy(result->metadataIdentifiers, "none",
                sizeof(result->metadataIdentifiers));

  if ([url.pathExtension caseInsensitiveCompare:@"partial"] == NSOrderedSame) {
    return lf_probe_fail(error, LFHostVideoProbeFailureUnreadable,
                         @"refusing a .partial path");
  }
  if (!url.isFileURL ||
      access(url.path.fileSystemRepresentation, R_OK) != 0) {
    return lf_probe_fail(error, LFHostVideoProbeFailureUnreadable,
                         @"unreadable file");
  }

  /* Format-level checks first, before any sample is decoded or resampled. */
  AVURLAsset *asset = [AVURLAsset
      URLAssetWithURL:url
              options:@{AVURLAssetPreferPreciseDurationAndTimingKey : @YES}];
  NSArray<AVAssetTrack *> *videoTracks =
      [asset tracksWithMediaType:AVMediaTypeVideo];
  NSArray<AVAssetTrack *> *audioTracks =
      [asset tracksWithMediaType:AVMediaTypeAudio];
  result->videoTracks = videoTracks.count;
  result->audioTracks = audioTracks.count;
  if (videoTracks.count != 1U) {
    return lf_probe_fail(error, LFHostVideoProbeFailureTracks,
                         @"expected one video track");
  }
  const NSUInteger wantedChannels = expectation->expectedChannels;
  if (audioTracks.count > 1U ||
      (wantedChannels == 0U && audioTracks.count != 0U)) {
    return lf_probe_fail(error, LFHostVideoProbeFailureTracks,
                         @"unexpected audio track");
  }
  if (wantedChannels != 0U && wantedChannels != LFHostVideoProbeAny &&
      audioTracks.count == 0U) {
    return lf_probe_fail(error, LFHostVideoProbeFailureAudioMissing,
                         @"no audio track");
  }

  AVAssetTrack *videoTrack = videoTracks.firstObject;
  const CGSize size = videoTrack.naturalSize;
  result->width = (NSUInteger)llround(size.width);
  result->height = (NSUInteger)llround(size.height);
  if (result->width == 0U || result->height == 0U ||
      (expectation->width != 0U && result->width != expectation->width) ||
      (expectation->height != 0U && result->height != expectation->height)) {
    return lf_probe_fail(error, LFHostVideoProbeFailureDimensions,
                         @"track dimensions");
  }
  result->identityOrientation =
      CGAffineTransformIsIdentity(videoTrack.preferredTransform);
  if (!result->identityOrientation) {
    return lf_probe_fail(error, LFHostVideoProbeFailureOrientation,
                         @"preferred transform is not identity");
  }

  AVAssetTrack *audioTrack = audioTracks.firstObject;
  if (audioTrack != nil) {
    CMFormatDescriptionRef format = (__bridge CMFormatDescriptionRef)
        audioTrack.formatDescriptions.firstObject;
    const AudioStreamBasicDescription *asbd =
        format != NULL
            ? CMAudioFormatDescriptionGetStreamBasicDescription(format)
            : NULL;
    if (asbd == NULL) {
      return lf_probe_fail(error, LFHostVideoProbeFailureSampleRate,
                           @"no audio format description");
    }
    result->sampleRate = (int32_t)llround(asbd->mSampleRate);
    result->channels = asbd->mChannelsPerFrame;
    if (result->sampleRate != expectation->expectedSampleRate) {
      return lf_probe_fail(
          error, LFHostVideoProbeFailureSampleRate,
          [NSString stringWithFormat:@"track rate %d", result->sampleRate]);
    }
    if (result->channels == 0U ||
        (wantedChannels != LFHostVideoProbeAny &&
         result->channels != wantedChannels)) {
      return lf_probe_fail(error, LFHostVideoProbeFailureChannels,
                           @"track channel count");
    }
  }

  CMFormatDescriptionRef videoFormat = (__bridge CMFormatDescriptionRef)
      videoTrack.formatDescriptions.firstObject;
  result->primariesBT709 = lf_probe_extension_is_bt709(
      videoFormat, kCMFormatDescriptionExtension_ColorPrimaries,
      kCMFormatDescriptionColorPrimaries_ITU_R_709_2);
  result->colorTagsPresent =
      result->primariesBT709 &&
      lf_probe_extension_is_bt709(
          videoFormat, kCMFormatDescriptionExtension_TransferFunction,
          kCMFormatDescriptionTransferFunction_ITU_R_709_2) &&
      lf_probe_extension_is_bt709(
          videoFormat, kCMFormatDescriptionExtension_YCbCrMatrix,
          kCMFormatDescriptionYCbCrMatrix_ITU_R_709_2);
  if (expectation->requireBT709 && !result->colorTagsPresent) {
    return lf_probe_fail(error, LFHostVideoProbeFailureColor,
                         @"missing BT.709 tag");
  }

  lf_probe_collect_metadata(asset, result);
  if (expectation->requireEmptyMetadata && !result->metadataEmpty) {
    return lf_probe_fail(error, LFHostVideoProbeFailureMetadata,
                         @"metadata present");
  }

  result->videoDuration = CMTimeGetSeconds(videoTrack.timeRange.duration);
  result->audioDuration =
      audioTrack != nil ? CMTimeGetSeconds(audioTrack.timeRange.duration) : 0.0;
  result->parityMs =
      fabs(result->videoDuration - result->audioDuration) * 1000.0;

  NSError *readerError = nil;
  AVAssetReader *reader = [[AVAssetReader alloc] initWithAsset:asset
                                                        error:&readerError];
  if (reader == nil) {
    return lf_probe_fail(error, LFHostVideoProbeFailureUnreadable,
                         @"reader unavailable");
  }
  AVAssetReaderTrackOutput *videoOutput = [[AVAssetReaderTrackOutput alloc]
      initWithTrack:videoTrack
      outputSettings:@{
        (id)kCVPixelBufferPixelFormatTypeKey : @(kCVPixelFormatType_32BGRA)
      }];
  videoOutput.alwaysCopiesSampleData = NO;
  if (![reader canAddOutput:videoOutput]) {
    return lf_probe_fail(error, LFHostVideoProbeFailureUnreadable,
                         @"video output refused");
  }
  [reader addOutput:videoOutput];

  AVAssetReaderTrackOutput *audioOutput = nil;
  if (audioTrack != nil) {
    audioOutput = [[AVAssetReaderTrackOutput alloc]
        initWithTrack:audioTrack
        outputSettings:@{
          AVFormatIDKey : @(kAudioFormatLinearPCM),
          AVLinearPCMBitDepthKey : @(16),
          AVLinearPCMIsFloatKey : @NO,
          AVLinearPCMIsBigEndianKey : @NO,
          AVLinearPCMIsNonInterleaved : @NO,
          AVSampleRateKey : @(expectation->expectedSampleRate),
          AVNumberOfChannelsKey : @(result->channels),
        }];
    audioOutput.alwaysCopiesSampleData = NO;
    if (![reader canAddOutput:audioOutput]) {
      return lf_probe_fail(error, LFHostVideoProbeFailureUnreadable,
                           @"audio output refused");
    }
    [reader addOutput:audioOutput];
  }
  if (![reader startReading]) {
    return lf_probe_fail(error, LFHostVideoProbeFailureUnreadable,
                         @"reader did not start");
  }

  NSMutableData *strip = [NSMutableData data];
  NSData *previousStrip = nil;
  while (YES) {
    CMSampleBufferRef sample = [videoOutput copyNextSampleBuffer];
    if (sample == NULL) {
      break;
    }
    const double seconds =
        CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample));
    CVImageBufferRef image = CMSampleBufferGetImageBuffer(sample);
    LFHostVideoProbeFailure mismatch = LFHostVideoProbeFailureUnreadable;
    const BOOL matches =
        image != NULL &&
        lf_probe_frame(image, expectation, result, strip, &mismatch);
    CFRelease(sample);
    if (!matches) {
      [reader cancelReading];
      return lf_probe_fail(
          error, mismatch,
          [NSString stringWithFormat:@"decoded frame %lu",
                                     (unsigned long)result->frames]);
    }
    if (expectation->requireFramesDiffer && previousStrip != nil &&
        lf_probe_mean_difference(previousStrip, strip) <
            kLFHostVideoProbeStripDifference) {
      [reader cancelReading];
      return lf_probe_fail(
          error, LFHostVideoProbeFailureFrameOrder,
          [NSString stringWithFormat:@"frame %lu repeats its predecessor",
                                     (unsigned long)result->frames]);
    }
    previousStrip = [strip copy];
    if (result->frames == 0U) {
      result->firstVideoPTS = seconds;
    }
    result->lastVideoPTS = seconds;
    result->frames += 1U;
  }
  while (audioOutput != nil) {
    CMSampleBufferRef sample = [audioOutput copyNextSampleBuffer];
    if (sample == NULL) {
      break;
    }
    if (result->samples == 0U) {
      result->firstAudioPTS =
          CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample));
    }
    lf_probe_measure_peaks(sample, result->channels, result);
    result->samples += (NSUInteger)CMSampleBufferGetNumSamples(sample);
    CFRelease(sample);
  }
  if (reader.status == AVAssetReaderStatusFailed) {
    return lf_probe_fail(error, LFHostVideoProbeFailureUnreadable,
                         @"decode failed");
  }

  if (result->frames == 0U ||
      (expectation->expectedFrames != LFHostVideoProbeAny &&
       result->frames != expectation->expectedFrames)) {
    return lf_probe_fail(
        error, LFHostVideoProbeFailureFrames,
        [NSString stringWithFormat:@"decoded %lu frames",
                                   (unsigned long)result->frames]);
  }
  if (audioTrack != nil && result->samples == 0U) {
    return lf_probe_fail(error, LFHostVideoProbeFailureAudioMissing,
                         @"audio track decodes no samples");
  }
  if (expectation->expectedSamples != LFHostVideoProbeAny &&
      result->samples != expectation->expectedSamples) {
    return lf_probe_fail(
        error, LFHostVideoProbeFailureSamples,
        [NSString stringWithFormat:@"decoded %lu samples",
                                   (unsigned long)result->samples]);
  }
  if ((expectation->expectedPeakLeft >= 0 &&
       abs(result->peakLeft - expectation->expectedPeakLeft) >
           expectation->peakTolerance) ||
      (expectation->expectedPeakRight >= 0 &&
       abs(result->peakRight - expectation->expectedPeakRight) >
           expectation->peakTolerance)) {
    return lf_probe_fail(
        error, LFHostVideoProbeFailurePeaks,
        [NSString stringWithFormat:@"peaks left %d right %d", result->peakLeft,
                                   result->peakRight]);
  }
  if (!(fabs(result->firstVideoPTS) < 1.0e-6) ||
      (audioTrack != nil && !(fabs(result->firstAudioPTS) < 1.0e-6))) {
    return lf_probe_fail(error, LFHostVideoProbeFailureTiming,
                         @"first presentation time is not zero");
  }
  if (audioTrack != nil && expectation->parityToleranceSeconds > 0.0 &&
      !(result->parityMs <= expectation->parityToleranceSeconds * 1000.0)) {
    return lf_probe_fail(
        error, LFHostVideoProbeFailureParity,
        [NSString stringWithFormat:@"parity %.3f ms", result->parityMs]);
  }

  NSData *bytes = [NSData dataWithContentsOfURL:url
                                        options:NSDataReadingMappedIfSafe
                                          error:nil];
  if (bytes == nil) {
    return lf_probe_fail(error, LFHostVideoProbeFailureUnreadable,
                         @"unreadable bytes");
  }
  NSString *leak = lf_probe_leaked_marker(bytes);
  if (leak != nil) {
    return lf_probe_fail(error, LFHostVideoProbeFailurePrivacy, leak);
  }
  return YES;
}
