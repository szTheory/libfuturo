/* SPDX-License-Identifier: MIT */
/*
 * Test-only command line for LFHostVideoProbe. It never opens a `.partial`
 * staging path and prints only a basename, never a directory.
 */
#import "LFHostVideoFixtures.h"
#import "LFHostVideoProbe.h"

#import <AVFoundation/AVFoundation.h>

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

static BOOL lf_probe_file(NSString *path,
                          const LFHostVideoProbeExpectation *expectation) {
  NSString *name = path.lastPathComponent.length > 0U ? path.lastPathComponent
                                                      : @"";
  LFHostVideoProbeResult result;
  NSError *error = nil;
  if (!LFHostVideoProbeFile([NSURL fileURLWithPath:path isDirectory:NO],
                            expectation, &result, &error)) {
    (void)fprintf(stderr,
                  "video_media_probe: file=%s failure=%s detail=\"%s\" "
                  "metadata=%s result=fail\n",
                  name.UTF8String, LFHostVideoProbeFailureName(error.code),
                  error.localizedDescription.UTF8String,
                  result.metadataIdentifiers);
    return NO;
  }
  (void)fprintf(
      stdout,
      "video_media_probe: file=%s video_tracks=%lu audio_tracks=%lu "
      "frames=%lu samples=%lu channels=%lu peak_l=%d peak_r=%d "
      "parity_ms=%ld primaries=%s width=%lu height=%lu orientation=%s "
      "sample_rate=%d metadata=%s pixel_check=%s result=pass\n",
      name.UTF8String, (unsigned long)result.videoTracks,
      (unsigned long)result.audioTracks, (unsigned long)result.frames,
      (unsigned long)result.samples, (unsigned long)result.channels,
      result.peakLeft, result.peakRight, (long)llround(result.parityMs),
      result.primariesBT709 ? "ITU_R_709_2" : "none",
      (unsigned long)result.width, (unsigned long)result.height,
      result.identityOrientation ? "identity" : "transformed",
      (int)result.sampleRate, result.metadataIdentifiers,
      expectation->pixelCount > 0U ? "pass" : "skipped");
  return YES;
}

/* Parses the optional expectation flags that may follow --probe <file>. */
static BOOL lf_parse_expectation(int argc, const char *argv[],
                                 LFHostVideoProbeExpectation *expectation) {
  for (int index = 3; index < argc; ++index) {
    const char *flag = argv[index];
    if (strcmp(flag, "--require-empty-metadata") == 0) {
      expectation->requireEmptyMetadata = YES;
      continue;
    }
    if (index + 1 >= argc) {
      return NO;
    }
    char *end = NULL;
    const unsigned long value = strtoul(argv[++index], &end, 10);
    if (end == argv[index] || *end != '\0' || value > 100000000UL) {
      return NO;
    }
    if (strcmp(flag, "--width") == 0) {
      expectation->width = value;
    } else if (strcmp(flag, "--height") == 0) {
      expectation->height = value;
    } else if (strcmp(flag, "--frames") == 0) {
      expectation->expectedFrames = value;
    } else if (strcmp(flag, "--channels") == 0) {
      expectation->expectedChannels = value;
    } else if (strcmp(flag, "--sample-rate") == 0) {
      expectation->expectedSampleRate = (int32_t)value;
    } else if (strcmp(flag, "--samples") == 0) {
      expectation->expectedSamples = value;
    } else if (strcmp(flag, "--peak-left") == 0) {
      expectation->expectedPeakLeft = (int)value;
    } else if (strcmp(flag, "--peak-right") == 0) {
      expectation->expectedPeakRight = (int)value;
    } else if (strcmp(flag, "--peak-tolerance") == 0) {
      expectation->peakTolerance = (int)value;
    } else {
      return NO;
    }
  }
  return YES;
}

/* Copies the control through a passthrough export that adds one metadata item,
   then requires the probe to reject the copy and only the copy. */
static BOOL lf_calibrate_metadata(NSString *controlPath, NSString *taggedPath,
                                  const LFHostVideoProbeExpectation *expected) {
  AVURLAsset *asset = [AVURLAsset
      URLAssetWithURL:[NSURL fileURLWithPath:controlPath isDirectory:NO]
              options:nil];
  AVAssetExportSession *session = [[AVAssetExportSession alloc]
      initWithAsset:asset
         presetName:AVAssetExportPresetPassthrough];
  if (session == nil) {
    return NO;
  }
  AVMutableMetadataItem *item = [[AVMutableMetadataItem alloc] init];
  item.identifier = AVMetadataCommonIdentifierTitle;
  item.value = @"calibration";
  session.metadata = @[ item ];
  session.outputURL = [NSURL fileURLWithPath:taggedPath isDirectory:NO];
  session.outputFileType = AVFileTypeMPEG4;
  dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
  [session exportAsynchronouslyWithCompletionHandler:^{
    dispatch_semaphore_signal(semaphore);
  }];
  if (dispatch_semaphore_wait(
          semaphore,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(30.0 * NSEC_PER_SEC))) !=
          0 ||
      session.status != AVAssetExportSessionStatusCompleted) {
    (void)fprintf(stderr, "mutation metadata: did not export\n");
    return NO;
  }
  return lf_fixture_expect_rejection(taggedPath, expected,
                                     LFHostVideoProbeFailureMetadata,
                                     "metadata");
}

static BOOL lf_run_self_test(void) {
  NSString *root = [NSTemporaryDirectory()
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@"lf-video-probe-%@",
                                     NSUUID.UUID.UUIDString]];
  if (mkdir(root.fileSystemRepresentation, 0700) != 0) {
    return NO;
  }
  (void)chmod(root.fileSystemRepresentation, 0700);
  NSString *finalPath = [root stringByAppendingPathComponent:@"probe.mp4"];
  const LFHostVideoProbeExpectation expectation = lf_fixture_expectation(120U);
  const BOOL passed =
      lf_fixture_encode(
          [root stringByAppendingPathComponent:@".probe.mp4.partial"],
          finalPath, 2U, 120U, LFHostVideoFixtureMutationNone) &&
      lf_probe_file(finalPath, &expectation) && lf_fixture_calibrate(root) &&
      lf_calibrate_metadata(
          finalPath, [root stringByAppendingPathComponent:@"tagged.mp4"],
          &expectation);
  [[NSFileManager defaultManager] removeItemAtPath:root error:nil];
  return passed;
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    if (argc >= 3 && strcmp(argv[1], "--probe") == 0) {
      LFHostVideoProbeExpectation expectation =
          LFHostVideoProbeDefaultExpectation();
      if (lf_parse_expectation(argc, argv, &expectation)) {
        return lf_probe_file([NSString stringWithUTF8String:argv[2]],
                             &expectation)
                   ? 0
                   : 1;
      }
    }
    if (argc == 2 && strcmp(argv[1], "--self-test") == 0) {
      if (!lf_run_self_test()) {
        (void)fprintf(stderr,
                      "video_media_probe: self-test result=fail\n");
        return 1;
      }
      (void)fprintf(stdout,
                    "video_media_probe: self-test result=pass\n");
      return 0;
    }
    (void)fprintf(stderr,
                  "usage: video_media_probe --probe <published.mp4> "
                  "[--width N] [--height N] [--frames N] [--channels N] "
                  "[--sample-rate N] [--samples N] [--peak-left N] "
                  "[--peak-right N] [--peak-tolerance N] "
                  "[--require-empty-metadata] | --self-test\n");
    return 2;
  }
}
