/* SPDX-License-Identifier: MIT */
#import "LFDisplayAdapter.h"
#import "LFHostVideoProbe.h"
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

/* Decodes the published MP4 and asserts the measured contract. */
static BOOL lf_verify_file(NSURL *url,
                           NSUInteger expectedFrames,
                           BOOL expectAudio,
                           BOOL expectColorTags,
                           BOOL checkBars) {
  LFHostVideoProbePixel bars[6];
  for (NSUInteger bar = 0U; bar < 6U; ++bar) {
    const NSUInteger start = (bar * kWidth) / 6U;
    const NSUInteger end = ((bar + 1U) * kWidth) / 6U;
    bars[bar] = (LFHostVideoProbePixel){(start + end) / 2U, kHeight / 2U,
                                        kBars[bar][0], kBars[bar][1],
                                        kBars[bar][2]};
  }
  LFHostVideoProbeExpectation expectation =
      LFHostVideoProbeDefaultExpectation();
  expectation.width = kWidth;
  expectation.height = kHeight;
  expectation.expectedFrames = expectedFrames;
  expectation.expectedChannels = expectAudio ? 1U : 0U;
  expectation.expectedSamples =
      expectAudio ? expectedFrames * kSamplesPerFrame : 0U;
  expectation.parityToleranceSeconds = 1.0 / 60.0 + 1.0e-6;
  expectation.requireBT709 = expectColorTags;
  expectation.requireEmptyMetadata = YES;
  if (checkBars) {
    expectation.pixels = bars;
    expectation.pixelCount = 6U;
  }

  LFHostVideoProbeResult result;
  NSError *error = nil;
  if (!LFHostVideoProbeFile(url, &expectation, &result, &error)) {
    (void)fprintf(stderr, "host_video_writer: probe %s: %s\n",
                  LFHostVideoProbeFailureName(error.code),
                  error.localizedDescription.UTF8String);
    gFailure = "probe: published file";
    return NO;
  }
  if (!expectColorTags) {
    LF_CHECK(!result.primariesBT709, "probe: color properties omitted");
  }
  LF_CHECK(fabs(result.lastVideoPTS - (double)(expectedFrames - 1U) / 60.0) <
               1.0e-4,
           "probe: last video PTS 1.983333");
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

  if (!lf_verify_file([NSURL fileURLWithPath:finalPath isDirectory:NO],
                      kFrames, YES, YES, YES)) {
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
                      NO, YES, NO)) {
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
                      NO, NO, NO)) {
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
