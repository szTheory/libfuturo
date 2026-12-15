/* SPDX-License-Identifier: MIT */
/*
 * Test-only command line for LFHostVideoProbe. It never opens a `.partial`
 * staging path and prints only a basename, never a directory.
 */
#import "LFDisplayAdapter.h"
#import "LFHostVideoProbe.h"
#import "LFHostVideoWriter.h"

#import <CoreMedia/CoreMedia.h>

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

static uint8_t lf_bar_value(NSUInteger bar, NSUInteger channel) {
  static const uint8_t kBars[6][3] = {
      {255, 0, 0}, {0, 255, 0}, {0, 0, 255},
      {255, 255, 0}, {0, 255, 255}, {255, 0, 255},
  };
  return kBars[bar % 6U][channel % 3U];
}

static BOOL lf_write_self_test(NSString *root, NSString *finalPath) {
  NSString *stagingPath =
      [root stringByAppendingPathComponent:@".self-test.mp4.partial"];
  NSError *error = nil;
  LFHostVideoWriter *writer = [[LFHostVideoWriter alloc]
      initWithStagingURL:[NSURL fileURLWithPath:stagingPath isDirectory:NO]
                   width:320U
                  height:242U
            channelCount:1U
              nominalFPS:60
                   error:&error];
  if (writer == nil) {
    return NO;
  }
  const NSUInteger rowBytes = 320U * 3U;
  for (NSUInteger frame = 0U; frame < 120U; ++frame) {
    NSMutableData *rgb = [NSMutableData dataWithLength:rowBytes * 242U];
    uint8_t *bytes = rgb.mutableBytes;
    for (NSUInteger y = 0U; y < 242U; ++y) {
      for (NSUInteger x = 0U; x < 320U; ++x) {
        const NSUInteger offset = y * rowBytes + x * 3U;
        const NSUInteger bar = (x * 6U) / 320U;
        bytes[offset] = lf_bar_value(bar, 0U);
        bytes[offset + 1U] = lf_bar_value(bar, 1U);
        bytes[offset + 2U] = lf_bar_value(bar, 2U);
      }
    }
    LFDisplaySurface *surface = [LFDisplayAdapter surfaceForRGB24:rgb
                                                           width:320U
                                                          height:242U
                                                        rowBytes:rowBytes
                                                      generation:(uint64_t)(
                                                                     frame +
                                                                     1U)];
    NSMutableData *pcm =
        [NSMutableData dataWithLength:800U * sizeof(int16_t)];
    int16_t *samples = pcm.mutableBytes;
    for (NSUInteger index = 0U; index < 800U; ++index) {
      const double seconds =
          (double)(frame * 800U + index) / 48000.0;
      samples[index] = (int16_t)(
          sin(2.0 * 3.14159265358979323846 * 440.0 * seconds) * 12000.0);
    }
    const CMTime time = CMTimeMake((int64_t)(frame * 800U), 48000);
    BOOL appended = NO;
    for (NSUInteger attempt = 0U; attempt < 4000U && !appended; ++attempt) {
      BOOL dropped = NO;
      appended = [writer appendSurface:surface
                     presentationTime:time
                              dropped:&dropped];
      if (!appended && !dropped) {
        return NO;
      }
      if (!appended) {
        (void)usleep(1000U);
      }
    }
    if (!appended) {
      return NO;
    }
    BOOL audioAppended = NO;
    for (NSUInteger attempt = 0U; attempt < 4000U && !audioAppended;
         ++attempt) {
      BOOL dropped = NO;
      audioAppended = [writer appendAudioSamples:pcm
                                      frameCount:800U
                                presentationTime:time
                                         dropped:&dropped];
      if (!audioAppended && !dropped) {
        return NO;
      }
      if (!audioAppended) {
        (void)usleep(1000U);
      }
    }
    if (!audioAppended) {
      return NO;
    }
  }
  [writer markInputsFinished];
  dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
  __block BOOL finished = NO;
  [writer finishWithCompletion:^(NSError *finishError) {
    finished = finishError == nil;
    dispatch_semaphore_signal(semaphore);
  }];
  if (dispatch_semaphore_wait(
          semaphore,
          dispatch_time(DISPATCH_TIME_NOW, (int64_t)(60.0 * NSEC_PER_SEC))) !=
      0) {
    return NO;
  }
  if (!finished) {
    return NO;
  }
  return renamex_np(stagingPath.fileSystemRepresentation,
                    finalPath.fileSystemRepresentation, RENAME_EXCL) == 0;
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
  const BOOL wrote = lf_write_self_test(root, finalPath);
  LFHostVideoProbeExpectation expectation =
      LFHostVideoProbeDefaultExpectation();
  expectation.width = 320U;
  expectation.height = 242U;
  expectation.expectedFrames = 120U;
  expectation.expectedChannels = 1U;
  expectation.expectedSamples = 96000U;
  expectation.parityToleranceSeconds = 1.0 / 60.0 + 1.0e-6;
  expectation.requireEmptyMetadata = YES;
  const BOOL probed = wrote && lf_probe_file(finalPath, &expectation);
  [[NSFileManager defaultManager] removeItemAtPath:root error:nil];
  return probed;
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
