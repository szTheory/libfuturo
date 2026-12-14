/* SPDX-License-Identifier: MIT */
#import "LFDisplayAdapter.h"
#import "LFHostVideoWriter.h"

#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>

#include <math.h>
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

static const NSUInteger kWidth = 320U;
static const NSUInteger kHeight = 242U;
static const NSUInteger kFrames = 120U;
static const NSUInteger kSamplesPerFrame = 800U;
static const int32_t kSampleRate = 48000;

static const uint8_t kBars[6][3] = {
    {255, 0, 0}, {0, 255, 0}, {0, 0, 255},
    {255, 255, 0}, {0, 255, 255}, {255, 0, 255},
};

static NSString *lf_test_create_root(void) {
  NSString *root = [NSTemporaryDirectory()
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@"lf-video-%@",
                                     NSUUID.UUID.UUIDString]];
  if (mkdir(root.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  (void)chmod(root.fileSystemRepresentation, 0700);
  return root;
}

/* Saturated vertical bars with a bright moving top strip. */
static LFDisplaySurface *lf_test_surface(NSUInteger frame) {
  const NSUInteger rowBytes = kWidth * 3U;
  NSMutableData *rgb = [NSMutableData dataWithLength:rowBytes * kHeight];
  uint8_t *bytes = rgb.mutableBytes;
  for (NSUInteger y = 0U; y < kHeight; ++y) {
    for (NSUInteger x = 0U; x < kWidth; ++x) {
      const NSUInteger offset = y * rowBytes + x * 3U;
      if (y < 8U) {
        const uint8_t value = (uint8_t)((x + frame * 3U) & 0xFFU);
        bytes[offset] = value;
        bytes[offset + 1U] = value;
        bytes[offset + 2U] = value;
        continue;
      }
      NSUInteger bar = (x * 6U) / kWidth;
      if (bar > 5U) {
        bar = 5U;
      }
      bytes[offset] = kBars[bar][0];
      bytes[offset + 1U] = kBars[bar][1];
      bytes[offset + 2U] = kBars[bar][2];
    }
  }
  return [LFDisplayAdapter surfaceForRGB24:rgb
                                    width:kWidth
                                   height:kHeight
                                 rowBytes:rowBytes
                               generation:(uint64_t)(frame + 1U)];
}

static NSData *lf_test_pcm(NSUInteger frame) {
  const NSUInteger globalStart = frame * kSamplesPerFrame;
  NSMutableData *pcm =
      [NSMutableData dataWithLength:kSamplesPerFrame * sizeof(int16_t)];
  int16_t *samples = pcm.mutableBytes;
  for (NSUInteger index = 0U; index < kSamplesPerFrame; ++index) {
    const double seconds =
        (double)(globalStart + index) / (double)kSampleRate;
    const double value =
        sin(2.0 * 3.14159265358979323846 * 440.0 * seconds) * 12000.0;
    samples[index] = (int16_t)value;
  }
  return pcm;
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

/* Appends with a bounded readiness retry so encoder backpressure does not
   change the intended frame count. A hard append failure is not retried. */
static BOOL lf_append_video(LFHostVideoWriter *writer,
                            LFDisplaySurface *surface,
                            CMTime presentationTime) {
  for (NSUInteger attempt = 0U; attempt < 4000U; ++attempt) {
    BOOL dropped = NO;
    if ([writer appendSurface:surface
             presentationTime:presentationTime
                      dropped:&dropped]) {
      return YES;
    }
    if (!dropped) {
      return NO;
    }
    (void)usleep(1000U);
  }
  return NO;
}

static BOOL lf_append_audio(LFHostVideoWriter *writer,
                            NSData *pcm,
                            NSUInteger frameCount,
                            CMTime presentationTime) {
  for (NSUInteger attempt = 0U; attempt < 4000U; ++attempt) {
    BOOL dropped = NO;
    if ([writer appendAudioSamples:pcm
                        frameCount:frameCount
                  presentationTime:presentationTime
                           dropped:&dropped]) {
      return YES;
    }
    if (!dropped) {
      return NO;
    }
    (void)usleep(1000U);
  }
  return NO;
}

static BOOL lf_encode(NSString *stagingPath,
                      NSUInteger channelCount,
                      NSUInteger frames,
                      BOOL omitColorProperties,
                      NSError **outError) {
  if (omitColorProperties) {
    [LFHostVideoWriter setOmitColorPropertiesForTesting:YES];
  }
  NSError *error = nil;
  LFHostVideoWriter *writer = [[LFHostVideoWriter alloc]
      initWithStagingURL:[NSURL fileURLWithPath:stagingPath isDirectory:NO]
                   width:kWidth
                  height:kHeight
            channelCount:channelCount
              nominalFPS:60
                   error:&error];
  if (omitColorProperties) {
    [LFHostVideoWriter setOmitColorPropertiesForTesting:NO];
  }
  if (writer == nil) {
    if (outError != NULL) {
      *outError = error;
    }
    return NO;
  }

  for (NSUInteger frame = 0U; frame < frames; ++frame) {
    LFDisplaySurface *surface = lf_test_surface(frame);
    if (surface == nil) {
      return NO;
    }
    const CMTime videoTime =
        CMTimeMake((int64_t)(frame * kSamplesPerFrame), kSampleRate);
    if (!lf_append_video(writer, surface, videoTime)) {
      return NO;
    }
    if (channelCount > 0U) {
      NSData *pcm = lf_test_pcm(frame);
      const CMTime audioTime =
          CMTimeMake((int64_t)(frame * kSamplesPerFrame), kSampleRate);
      if (!lf_append_audio(writer, pcm, kSamplesPerFrame, audioTime)) {
        return NO;
      }
    }
  }

  [writer markInputsFinished];
  dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
  __block BOOL finished = NO;
  __block NSError *finishError = nil;
  [writer finishWithCompletion:^(NSError *completionError) {
    finishError = completionError;
    finished = completionError == nil;
    dispatch_semaphore_signal(semaphore);
  }];
  if (!lf_wait(semaphore, 30.0)) {
    return NO;
  }
  if (!finished && outError != NULL) {
    *outError = finishError;
  }
  return finished;
}

static BOOL lf_format_marks_bt709(CMFormatDescriptionRef format,
                                  CFStringRef key) {
  if (format == NULL) {
    return NO;
  }
  CFTypeRef value = CMFormatDescriptionGetExtension(format, key);
  return value != NULL &&
         CFEqual(value, (__bridge CFTypeRef)AVVideoColorPrimaries_ITU_R_709_2);
}

/* Decodes the published MP4 and asserts the measured contract. */
static BOOL lf_verify_file(NSURL *url,
                          NSUInteger expectedFrames,
                          BOOL expectAudio,
                          BOOL expectColorTags,
                          uint8_t decodedBars[6][3]) {
  NSError *error = nil;
  AVURLAsset *asset = [AVURLAsset
      URLAssetWithURL:url
              options:@{AVURLAssetPreferPreciseDurationAndTimingKey : @YES}];
  LF_CHECK(asset != nil, "probe: asset");

  NSArray<AVAssetTrack *> *videoTracks =
      [asset tracksWithMediaType:AVMediaTypeVideo];
  NSArray<AVAssetTrack *> *audioTracks =
      [asset tracksWithMediaType:AVMediaTypeAudio];
  LF_CHECK(videoTracks.count == 1U, "probe: one video track");
  if (expectAudio) {
    LF_CHECK(audioTracks.count == 1U, "probe: one audio track");
  } else {
    LF_CHECK(audioTracks.count == 0U, "probe: no audio track");
  }

  AVAssetTrack *videoTrack = videoTracks.firstObject;
  CMFormatDescriptionRef format = (__bridge CMFormatDescriptionRef)
      videoTrack.formatDescriptions.firstObject;
  if (expectColorTags) {
    LF_CHECK(lf_format_marks_bt709(
                 format, kCMFormatDescriptionExtension_ColorPrimaries),
             "probe: bt709 primaries");
    LF_CHECK(lf_format_marks_bt709(
                 format, kCMFormatDescriptionExtension_TransferFunction),
             "probe: bt709 transfer");
    LF_CHECK(lf_format_marks_bt709(
                 format, kCMFormatDescriptionExtension_YCbCrMatrix),
             "probe: bt709 matrix");
  } else {
    CFTypeRef primaries =
        format != NULL
            ? CMFormatDescriptionGetExtension(
                  format, kCMFormatDescriptionExtension_ColorPrimaries)
            : NULL;
    LF_CHECK(primaries == NULL ||
                 !CFEqual(primaries,
                          (__bridge CFTypeRef)
                              AVVideoColorPrimaries_ITU_R_709_2),
             "probe: color properties omitted");
  }

  AVAssetReader *reader = [[AVAssetReader alloc] initWithAsset:asset
                                                        error:&error];
  LF_CHECK(reader != nil, "probe: reader");

  AVAssetReaderTrackOutput *videoOutput = [[AVAssetReaderTrackOutput alloc]
      initWithTrack:videoTrack
      outputSettings:@{
        (id)kCVPixelBufferPixelFormatTypeKey :
            @(kCVPixelFormatType_32BGRA)
      }];
  videoOutput.alwaysCopiesSampleData = NO;
  LF_CHECK([reader canAddOutput:videoOutput], "probe: video output");
  [reader addOutput:videoOutput];

  AVAssetReaderTrackOutput *audioOutput = nil;
  if (expectAudio) {
    audioOutput = [[AVAssetReaderTrackOutput alloc]
        initWithTrack:audioTracks.firstObject
        outputSettings:@{
          AVFormatIDKey : @(kAudioFormatLinearPCM),
          AVLinearPCMBitDepthKey : @(16),
          AVLinearPCMIsFloatKey : @NO,
          AVLinearPCMIsBigEndianKey : @NO,
          AVLinearPCMIsNonInterleaved : @NO,
          AVSampleRateKey : @(48000),
          AVNumberOfChannelsKey : @(1),
        }];
    audioOutput.alwaysCopiesSampleData = NO;
    LF_CHECK([reader canAddOutput:audioOutput], "probe: audio output");
    [reader addOutput:audioOutput];
  }

  LF_CHECK([reader startReading], "probe: start reading");

  NSUInteger frameCount = 0U;
  double firstVideoPts = -1.0;
  double lastVideoPts = -1.0;
  while (YES) {
    CMSampleBufferRef sample = [videoOutput copyNextSampleBuffer];
    if (sample == NULL) {
      break;
    }
    const CMTime pts = CMSampleBufferGetPresentationTimeStamp(sample);
    const double seconds = CMTimeGetSeconds(pts);
    if (frameCount == 0U) {
      firstVideoPts = seconds;
    }
    lastVideoPts = seconds;
    if (decodedBars != NULL && frameCount == expectedFrames / 2U) {
      CVImageBufferRef image = CMSampleBufferGetImageBuffer(sample);
      if (image != NULL) {
        CVPixelBufferLockBaseAddress(image, kCVPixelBufferLock_ReadOnly);
        const uint8_t *base =
            (const uint8_t *)CVPixelBufferGetBaseAddress(image);
        const size_t stride = CVPixelBufferGetBytesPerRow(image);
        for (NSUInteger bar = 0U; bar < 6U; ++bar) {
          const NSUInteger start = (bar * kWidth) / 6U;
          const NSUInteger end = ((bar + 1U) * kWidth) / 6U;
          const NSUInteger cx = (start + end) / 2U;
          const NSUInteger cy = kHeight / 2U;
          const uint8_t *pixel = base + cy * stride + cx * 4U;
          decodedBars[bar][0] = pixel[2U];
          decodedBars[bar][1] = pixel[1U];
          decodedBars[bar][2] = pixel[0U];
        }
        CVPixelBufferUnlockBaseAddress(image, kCVPixelBufferLock_ReadOnly);
      }
    }
    frameCount += 1U;
    CFRelease(sample);
  }
  LF_CHECK(reader.status != AVAssetReaderStatusFailed, "probe: video read");

  NSUInteger sampleCount = 0U;
  double firstAudioPts = -1.0;
  if (expectAudio) {
    while (YES) {
      CMSampleBufferRef sample = [audioOutput copyNextSampleBuffer];
      if (sample == NULL) {
        break;
      }
      if (sampleCount == 0U) {
        firstAudioPts =
            CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample));
      }
      sampleCount += (NSUInteger)CMSampleBufferGetNumSamples(sample);
      CFRelease(sample);
    }
    LF_CHECK(reader.status != AVAssetReaderStatusFailed, "probe: audio read");
  }

  LF_CHECK(frameCount == expectedFrames,
           "probe: exact display-order frame count");
  LF_CHECK(fabs(firstVideoPts) < 1.0e-6, "probe: first video PTS 0");
  LF_CHECK(fabs(lastVideoPts - (double)(expectedFrames - 1U) / 60.0) < 1.0e-4,
           "probe: last video PTS 1.983333");

  if (expectAudio) {
    LF_CHECK(sampleCount == expectedFrames * kSamplesPerFrame,
             "probe: exact decoded sample count");
    LF_CHECK(fabs(firstAudioPts) < 1.0e-6, "probe: first audio PTS 0");
    const double videoDuration =
        CMTimeGetSeconds(videoTrack.timeRange.duration);
    const double audioDuration =
        CMTimeGetSeconds(audioTracks.firstObject.timeRange.duration);
    LF_CHECK(fabs(videoDuration - audioDuration) <= 1.0 / 60.0 + 1.0e-6,
             "probe: one-frame duration parity");
  } else {
    LF_CHECK(sampleCount == 0U, "probe: no audio samples");
  }

  if (decodedBars != NULL) {
    for (NSUInteger bar = 0U; bar < 6U; ++bar) {
      for (NSUInteger channel = 0U; channel < 3U; ++channel) {
        const int difference =
            (int)decodedBars[bar][channel] - (int)kBars[bar][channel];
        LF_CHECK(difference <= 8 && difference >= -8,
                 "probe: bar color within 8/255");
      }
    }
  }
  return YES;
}

static BOOL lf_partial_is_unopenable(NSURL *partialURL) {
  AVURLAsset *asset = [AVURLAsset
      URLAssetWithURL:partialURL
              options:@{AVURLAssetPreferPreciseDurationAndTimingKey : @YES}];
  if (asset == nil) {
    return YES;
  }
  if (asset.playable) {
    return NO;
  }
  return [asset tracksWithMediaType:AVMediaTypeVideo].count == 0U;
}

static BOOL lf_test_main_encode(NSString *root) {
  NSString *stagingPath = [root stringByAppendingPathComponent:@".probe.partial"];
  NSString *finalPath = [root stringByAppendingPathComponent:@"probe.mp4"];

  __block BOOL sawMainThread = YES;
  [LFHostVideoWriter setWorkThreadObserverForTesting:^(BOOL isMainThread) {
    sawMainThread = isMainThread;
  }];

  /* Encode from a background queue, matching how the recorder drives the
     writer; the writer's own serial queue then runs off the main thread. */
  __block BOOL encoded = NO;
  dispatch_semaphore_t encodeSemaphore = dispatch_semaphore_create(0);
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
    NSError *encodeError = nil;
    encoded = lf_encode(stagingPath, 1U, kFrames, NO, &encodeError);
    dispatch_semaphore_signal(encodeSemaphore);
  });
  const BOOL waited = lf_wait(encodeSemaphore, 60.0);
  [LFHostVideoWriter setWorkThreadObserverForTesting:nil];
  LF_CHECK(waited, "encode: completed");
  LF_CHECK(encoded, "encode: 120 frames with audio finished");
  LF_CHECK(sawMainThread == NO, "encode: work ran off the main thread");

  LF_CHECK(access(stagingPath.fileSystemRepresentation, F_OK) == 0,
           "encode: staging file exists");
  LF_CHECK(lf_partial_is_unopenable(
               [NSURL fileURLWithPath:stagingPath isDirectory:NO]),
           "encode: partial is not openable before rename");

  LF_CHECK(renamex_np(stagingPath.fileSystemRepresentation,
                      finalPath.fileSystemRepresentation,
                      RENAME_EXCL) == 0,
           "encode: exclusive rename");

  uint8_t bars[6][3] = {{0}};
  if (!lf_verify_file([NSURL fileURLWithPath:finalPath isDirectory:NO],
                      kFrames, YES, YES, bars)) {
    return NO;
  }
  return YES;
}

static BOOL lf_test_video_only(NSString *root) {
  NSString *staging = [root stringByAppendingPathComponent:@"video-only.partial"];
  NSString *final = [root stringByAppendingPathComponent:@"video-only.mp4"];
  NSError *error = nil;
  LF_CHECK(lf_encode(staging, 0U, 4U, NO, &error), "video-only: encode");
  LF_CHECK(renamex_np(staging.fileSystemRepresentation,
                      final.fileSystemRepresentation, RENAME_EXCL) == 0,
           "video-only: exclusive rename");
  if (!lf_verify_file([NSURL fileURLWithPath:final isDirectory:NO], 4U,
                      NO, YES, NULL)) {
    return NO;
  }
  return YES;
}

static BOOL lf_test_omitted_color(NSString *root) {
  NSString *staging = [root stringByAppendingPathComponent:@"no-color.partial"];
  NSString *final = [root stringByAppendingPathComponent:@"no-color.mp4"];
  NSError *error = nil;
  LF_CHECK(lf_encode(staging, 0U, 4U, YES, &error), "no-color: encode");
  LF_CHECK(renamex_np(staging.fileSystemRepresentation,
                      final.fileSystemRepresentation, RENAME_EXCL) == 0,
           "no-color: exclusive rename");
  if (!lf_verify_file([NSURL fileURLWithPath:final isDirectory:NO], 4U,
                      NO, NO, NULL)) {
    return NO;
  }
  return YES;
}

static BOOL lf_test_forced_drop(NSString *root) {
  NSString *path = [root stringByAppendingPathComponent:@"drop.partial"];
  NSError *error = nil;
  LFHostVideoWriter *writer = [[LFHostVideoWriter alloc]
      initWithStagingURL:[NSURL fileURLWithPath:path isDirectory:NO]
                   width:kWidth
                  height:kHeight
            channelCount:0U
              nominalFPS:60
                   error:&error];
  LF_CHECK(writer != nil, "drop: writer");
  LFDisplaySurface *surface = lf_test_surface(0U);
  LF_CHECK(surface != nil, "drop: surface");
  [LFHostVideoWriter setAppendFailureForTesting:YES];
  BOOL dropped = NO;
  const BOOL appended = [writer appendSurface:surface
                             presentationTime:kCMTimeZero
                                      dropped:&dropped];
  [LFHostVideoWriter setAppendFailureForTesting:NO];
  LF_CHECK(appended == NO, "drop: forced drop is not appended");
  LF_CHECK(dropped == YES, "drop: reports dropped");
  [writer cancelWriting];
  return YES;
}

static BOOL lf_run_all(void) {
  NSString *root = lf_test_create_root();
  LF_CHECK(root != nil, "root: create");
  const BOOL ok = lf_test_main_encode(root) && lf_test_video_only(root) &&
                  lf_test_omitted_color(root) && lf_test_forced_drop(root);
  [[NSFileManager defaultManager] removeItemAtPath:root error:nil];
  return ok;
}

int main(void) {
  @autoreleasepool {
    if (!lf_run_all()) {
      (void)fprintf(stderr, "host_video_writer: %s failed\n",
                    gFailure != NULL ? gFailure : "unknown");
      return 1;
    }
    (void)fprintf(stdout,
                  "host_video_writer: frames=120 samples=96000 bt709=pass "
                  "parity=pass color=within-8 partial=unopenable "
                  "video-only=pass omitted-color=pass drop=pass result=pass\n");
  }
  return 0;
}
