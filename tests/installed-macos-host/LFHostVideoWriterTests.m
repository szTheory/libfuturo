/* SPDX-License-Identifier: MIT */
#import "LFDisplayAdapter.h"
#import "LFHostVideoFixtures.h"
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

static const NSUInteger kWidth = LF_FIXTURE_WIDTH;
static const NSUInteger kHeight = LF_FIXTURE_HEIGHT;
static const NSUInteger kFrames = 120U;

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

/* Decodes the published MP4 and asserts the measured contract. */
static BOOL lf_verify_file(NSURL *url,
                           NSUInteger expectedFrames,
                           BOOL expectAudio,
                           BOOL expectColorTags) {
  LFHostVideoProbeExpectation expectation =
      lf_fixture_expectation(expectedFrames);
  if (!expectAudio) {
    expectation.expectedChannels = 0U;
    expectation.expectedSamples = 0U;
    expectation.expectedPeakLeft = -1;
    expectation.expectedPeakRight = -1;
  }
  expectation.requireBT709 = expectColorTags;
  if (!expectColorTags) {
    /* Untagged video decodes with a guessed matrix, so colors are not pinned. */
    expectation.pixelCount = 0U;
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
    encoded = lf_fixture_encode(stagingPath, finalPath, 2U, kFrames,
                                LFHostVideoFixtureMutationNone);
    dispatch_semaphore_signal(encodeSemaphore);
  });
  const BOOL waited = lf_wait(encodeSemaphore, 60.0);
  [LFHostVideoWriter setWorkThreadObserverForTesting:nil];
  LF_CHECK(waited, "encode: completed");
  LF_CHECK(encoded, "encode: 120 frames with audio finished and published");
  LF_CHECK(sawMainThread == NO, "encode: work ran off the main thread");
  LF_CHECK(access(stagingPath.fileSystemRepresentation, F_OK) != 0,
           "encode: staging renamed away");

  return lf_verify_file([NSURL fileURLWithPath:finalPath isDirectory:NO],
                        kFrames, YES, YES);
}

/* A finished staging file keeps the .partial name until publication. */
static BOOL lf_test_partial_unopenable(NSString *root) {
  NSString *staging = [root stringByAppendingPathComponent:@".held.partial"];
  NSString *held = [root stringByAppendingPathComponent:@"held.mp4"];
  LF_CHECK(lf_fixture_encode(staging, held, 0U, 4U,
                             LFHostVideoFixtureMutationNone),
           "partial: encode");
  LF_CHECK(renamex_np(held.fileSystemRepresentation,
                      staging.fileSystemRepresentation, RENAME_EXCL) == 0,
           "partial: restore staging name");
  LF_CHECK(lf_partial_is_unopenable(
               [NSURL fileURLWithPath:staging isDirectory:NO]),
           "partial: not openable before rename");
  return YES;
}

static BOOL lf_test_video_only(NSString *root) {
  NSString *staging = [root stringByAppendingPathComponent:@"video-only.partial"];
  NSString *final = [root stringByAppendingPathComponent:@"video-only.mp4"];
  LF_CHECK(lf_fixture_encode(staging, final, 0U, 4U,
                             LFHostVideoFixtureMutationNone),
           "video-only: encode");
  return lf_verify_file([NSURL fileURLWithPath:final isDirectory:NO], 4U, NO,
                        YES);
}

static BOOL lf_test_omitted_color(NSString *root) {
  NSString *staging = [root stringByAppendingPathComponent:@"no-color.partial"];
  NSString *final = [root stringByAppendingPathComponent:@"no-color.mp4"];
  LF_CHECK(lf_fixture_encode(staging, final, 0U, 4U,
                             LFHostVideoFixtureMutationOmitColor),
           "no-color: encode");
  return lf_verify_file([NSURL fileURLWithPath:final isDirectory:NO], 4U, NO,
                        NO);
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
  LFDisplaySurface *surface =
      lf_fixture_surface(0U, LFHostVideoFixtureMutationNone);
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
  BOOL ok = lf_test_main_encode(root) && lf_test_partial_unopenable(root) &&
            lf_test_video_only(root) && lf_test_omitted_color(root) &&
            lf_test_forced_drop(root);
  if (ok && !lf_fixture_calibrate(root)) {
    gFailure = "mutations: calibration";
    ok = NO;
  }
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
                  "video-only=pass omitted-color=pass drop=pass mutations=pass "
                  "result=pass\n");
  }
  return 0;
}
