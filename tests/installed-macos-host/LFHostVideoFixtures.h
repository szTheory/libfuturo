/* SPDX-License-Identifier: MIT */
/*
 * Test-only synthetic recording: an asymmetric raster, an asymmetric stereo
 * tone, and the deliberate defects that prove the probe's checks can fail.
 * Header-only so the writer suite, the recorder suite and the probe self-test
 * share one definition.
 */
#ifndef LIBFUTURO_TESTS_LFHOSTVIDEOFIXTURES_H
#define LIBFUTURO_TESTS_LFHOSTVIDEOFIXTURES_H

#import "LFDisplayAdapter.h"
#import "LFHostVideoProbe.h"
#import "LFHostVideoWriter.h"

#import <CoreMedia/CoreMedia.h>

#include <math.h>
#include <stdio.h>
#include <unistd.h>

NS_ASSUME_NONNULL_BEGIN

#define LF_FIXTURE_WIDTH 320U
#define LF_FIXTURE_HEIGHT 242U
#define LF_FIXTURE_CORNER 16U
#define LF_FIXTURE_STRIP 8U
#define LF_FIXTURE_PACKET 800U
#define LF_FIXTURE_PEAK_LEFT 12000
#define LF_FIXTURE_PEAK_RIGHT 6000
/* AAC does not preserve peaks exactly; a swap misses by 6000. */
#define LF_FIXTURE_PEAK_TOLERANCE 1500
#define LF_FIXTURE_PIXEL_COUNT 10U

typedef NS_ENUM(NSInteger, LFHostVideoFixtureMutation) {
  LFHostVideoFixtureMutationNone = 0,
  LFHostVideoFixtureMutationNoAudio,
  LFHostVideoFixtureMutationSwappedStereo,
  LFHostVideoFixtureMutationRate44100,
  LFHostVideoFixtureMutationOmitColor,
  LFHostVideoFixtureMutationMirrorHorizontal,
  LFHostVideoFixtureMutationMirrorVertical,
  LFHostVideoFixtureMutationSwapRedBlue,
  LFHostVideoFixtureMutationFrozenStrip,
};

static const uint8_t kLFFixtureBars[6][3] = {
    {255, 0, 0},   {0, 255, 0},   {0, 0, 255},
    {255, 255, 0}, {0, 255, 255}, {255, 0, 255},
};

/* Top-left, top-right, bottom-left, bottom-right. */
static const uint8_t kLFFixtureCorners[4][3] = {
    {255, 0, 0}, {0, 255, 0}, {0, 0, 255}, {255, 255, 255},
};

/* Corner block centres first, then the six bar centres. */
static const LFHostVideoProbePixel kLFFixturePixels[LF_FIXTURE_PIXEL_COUNT] = {
    {8U, 8U, 255, 0, 0},       {311U, 8U, 0, 255, 0},
    {8U, 233U, 0, 0, 255},     {311U, 233U, 255, 255, 255},
    {26U, 121U, 255, 0, 0},    {79U, 121U, 0, 255, 0},
    {133U, 121U, 0, 0, 255},   {186U, 121U, 255, 255, 0},
    {239U, 121U, 0, 255, 255}, {293U, 121U, 255, 0, 255},
};

/* Six saturated bars, a moving grey strip in the top eight rows, and four
   distinct 16x16 corner blocks drawn over both. */
static inline LFDisplaySurface *_Nullable lf_fixture_surface(
    NSUInteger frame, LFHostVideoFixtureMutation mutation) {
  const NSUInteger rowBytes = LF_FIXTURE_WIDTH * 3U;
  NSMutableData *rgb =
      [NSMutableData dataWithLength:rowBytes * LF_FIXTURE_HEIGHT];
  uint8_t *bytes = (uint8_t *)rgb.mutableBytes;
  const NSUInteger phase =
      mutation == LFHostVideoFixtureMutationFrozenStrip ? 0U : frame * 3U;
  for (NSUInteger y = 0U; y < LF_FIXTURE_HEIGHT; ++y) {
    for (NSUInteger x = 0U; x < LF_FIXTURE_WIDTH; ++x) {
      const NSUInteger sourceX =
          mutation == LFHostVideoFixtureMutationMirrorHorizontal
              ? LF_FIXTURE_WIDTH - 1U - x
              : x;
      const NSUInteger sourceY =
          mutation == LFHostVideoFixtureMutationMirrorVertical
              ? LF_FIXTURE_HEIGHT - 1U - y
              : y;
      const BOOL left = sourceX < LF_FIXTURE_CORNER;
      const BOOL right = sourceX >= LF_FIXTURE_WIDTH - LF_FIXTURE_CORNER;
      const BOOL top = sourceY < LF_FIXTURE_CORNER;
      const BOOL bottom = sourceY >= LF_FIXTURE_HEIGHT - LF_FIXTURE_CORNER;
      uint8_t colour[3];
      if ((left || right) && (top || bottom)) {
        const uint8_t *corner =
            kLFFixtureCorners[(bottom ? 2U : 0U) + (right ? 1U : 0U)];
        colour[0] = corner[0];
        colour[1] = corner[1];
        colour[2] = corner[2];
      } else if (sourceY < LF_FIXTURE_STRIP) {
        const uint8_t value = (uint8_t)((sourceX + phase) & 0xFFU);
        colour[0] = value;
        colour[1] = value;
        colour[2] = value;
      } else {
        const NSUInteger bar = (sourceX * 6U) / LF_FIXTURE_WIDTH;
        colour[0] = kLFFixtureBars[bar][0];
        colour[1] = kLFFixtureBars[bar][1];
        colour[2] = kLFFixtureBars[bar][2];
      }
      const NSUInteger offset = y * rowBytes + x * 3U;
      const BOOL swap = mutation == LFHostVideoFixtureMutationSwapRedBlue;
      bytes[offset] = colour[swap ? 2 : 0];
      bytes[offset + 1U] = colour[1];
      bytes[offset + 2U] = colour[swap ? 0 : 2];
    }
  }
  return [LFDisplayAdapter surfaceForRGB24:rgb
                                     width:LF_FIXTURE_WIDTH
                                    height:LF_FIXTURE_HEIGHT
                                  rowBytes:rowBytes
                                generation:(uint64_t)(frame + 1U)];
}

/* Interleaved S16: left 440 Hz at 12000, right 880 Hz at 6000. */
static inline NSData *lf_fixture_pcm(NSUInteger frame,
                                     NSUInteger framesPerPacket,
                                     NSUInteger channels, double rate,
                                     LFHostVideoFixtureMutation mutation) {
  const NSUInteger start = frame * framesPerPacket;
  NSMutableData *pcm = [NSMutableData
      dataWithLength:framesPerPacket * channels * sizeof(int16_t)];
  int16_t *samples = (int16_t *)pcm.mutableBytes;
  const BOOL swapped = mutation == LFHostVideoFixtureMutationSwappedStereo;
  for (NSUInteger index = 0U; index < framesPerPacket; ++index) {
    const double seconds = (double)(start + index) / rate;
    for (NSUInteger channel = 0U; channel < channels; ++channel) {
      const BOOL first = (channel == 0U) != swapped;
      const double frequency = first ? 440.0 : 880.0;
      const double amplitude =
          first ? LF_FIXTURE_PEAK_LEFT : LF_FIXTURE_PEAK_RIGHT;
      samples[index * channels + channel] = (int16_t)(
          sin(2.0 * 3.14159265358979323846 * frequency * seconds) * amplitude);
    }
  }
  return pcm;
}

/* The full contract of a canonical stereo recording of the fixture. */
static inline LFHostVideoProbeExpectation lf_fixture_expectation(
    NSUInteger frames) {
  LFHostVideoProbeExpectation expectation =
      LFHostVideoProbeDefaultExpectation();
  expectation.width = LF_FIXTURE_WIDTH;
  expectation.height = LF_FIXTURE_HEIGHT;
  expectation.expectedFrames = frames;
  expectation.expectedChannels = 2U;
  expectation.expectedSamples = frames * LF_FIXTURE_PACKET;
  expectation.expectedPeakLeft = LF_FIXTURE_PEAK_LEFT;
  expectation.expectedPeakRight = LF_FIXTURE_PEAK_RIGHT;
  expectation.peakTolerance = LF_FIXTURE_PEAK_TOLERANCE;
  expectation.parityToleranceSeconds = 1.0 / 60.0 + 1.0e-6;
  expectation.requireEmptyMetadata = YES;
  expectation.requireFramesDiffer = YES;
  expectation.pixels = kLFFixturePixels;
  expectation.pixelCount = LF_FIXTURE_PIXEL_COUNT;
  return expectation;
}

/* Encodes the fixture to stagingPath and publishes it at finalPath. Returns YES
   only when the writer completed with no error. */
static inline BOOL lf_fixture_encode(NSString *stagingPath, NSString *finalPath,
                                     NSUInteger channels, NSUInteger frames,
                                     LFHostVideoFixtureMutation mutation) {
  const BOOL omitColor = mutation == LFHostVideoFixtureMutationOmitColor;
  const int32_t rate =
      mutation == LFHostVideoFixtureMutationRate44100 ? 44100 : 48000;
  [LFHostVideoWriter setOmitColorPropertiesForTesting:omitColor];
  [LFHostVideoWriter setSampleRateForTesting:rate];
  NSError *error = nil;
  LFHostVideoWriter *writer = [[LFHostVideoWriter alloc]
      initWithStagingURL:[NSURL fileURLWithPath:stagingPath isDirectory:NO]
                   width:LF_FIXTURE_WIDTH
                  height:LF_FIXTURE_HEIGHT
            channelCount:channels
              nominalFPS:60
                   error:&error];
  [LFHostVideoWriter setOmitColorPropertiesForTesting:NO];
  [LFHostVideoWriter setSampleRateForTesting:48000];
  if (writer == nil) {
    return NO;
  }

  for (NSUInteger frame = 0U; frame < frames; ++frame) {
    LFDisplaySurface *surface = lf_fixture_surface(frame, mutation);
    if (surface == nil) {
      return NO;
    }
    const CMTime videoTime =
        CMTimeMake((int64_t)(frame * LF_FIXTURE_PACKET), 48000);
    /* Bounded readiness retries keep backpressure from changing the count. */
    BOOL appended = NO;
    for (NSUInteger attempt = 0U; attempt < 4000U && !appended; ++attempt) {
      BOOL dropped = NO;
      appended = [writer appendSurface:surface
                      presentationTime:videoTime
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
    if (channels == 0U || mutation == LFHostVideoFixtureMutationNoAudio) {
      continue;
    }
    NSData *pcm = lf_fixture_pcm(frame, LF_FIXTURE_PACKET, channels,
                                 (double)rate, mutation);
    const CMTime audioTime =
        CMTimeMake((int64_t)(frame * LF_FIXTURE_PACKET), rate);
    appended = NO;
    for (NSUInteger attempt = 0U; attempt < 4000U && !appended; ++attempt) {
      BOOL dropped = NO;
      appended = [writer appendAudioSamples:pcm
                                 frameCount:LF_FIXTURE_PACKET
                           presentationTime:audioTime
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
  }

  [writer markInputsFinished];
  dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
  __block BOOL finished = NO;
  [writer finishWithCompletion:^(NSError *_Nullable finishError) {
    finished = finishError == nil;
    dispatch_semaphore_signal(semaphore);
  }];
  if (dispatch_semaphore_wait(
          semaphore, dispatch_time(DISPATCH_TIME_NOW,
                                   (int64_t)(30.0 * NSEC_PER_SEC))) != 0 ||
      !finished) {
    return NO;
  }
  return renamex_np(stagingPath.fileSystemRepresentation,
                    finalPath.fileSystemRepresentation, RENAME_EXCL) == 0;
}

/* Requires the probe to reject url with exactly the named failure. */
static inline BOOL lf_fixture_expect_rejection(
    NSString *path, const LFHostVideoProbeExpectation *expectation,
    LFHostVideoProbeFailure failure, const char *label) {
  LFHostVideoProbeResult result;
  NSError *error = nil;
  if (LFHostVideoProbeFile([NSURL fileURLWithPath:path isDirectory:NO],
                           expectation, &result, &error)) {
    (void)fprintf(stderr, "mutation %s: accepted by the probe\n", label);
    return NO;
  }
  if (error.code != failure) {
    (void)fprintf(stderr, "mutation %s: rejected as %s (%s), expected %s\n",
                  label, LFHostVideoProbeFailureName(error.code),
                  error.localizedDescription.UTF8String,
                  LFHostVideoProbeFailureName(failure));
    return NO;
  }
  return YES;
}

/* Each row must encode to completion and then fail its own check, while the
   unmutated control passes the same expectation. A duplicate presentation time
   is the recorder guard's control, not a row here. */
static inline BOOL lf_fixture_calibrate(NSString *root) {
  static const struct {
    LFHostVideoFixtureMutation mutation;
    LFHostVideoProbeFailure failure;
    const char *label;
  } kRows[] = {
      {LFHostVideoFixtureMutationNoAudio,
       LFHostVideoProbeFailureAudioMissing, "no-audio"},
      {LFHostVideoFixtureMutationSwappedStereo, LFHostVideoProbeFailurePeaks,
       "swapped-stereo"},
      {LFHostVideoFixtureMutationRate44100, LFHostVideoProbeFailureSampleRate,
       "rate-44100"},
      {LFHostVideoFixtureMutationOmitColor, LFHostVideoProbeFailureColor,
       "omit-color"},
      {LFHostVideoFixtureMutationMirrorHorizontal,
       LFHostVideoProbeFailurePixels, "mirror-horizontal"},
      {LFHostVideoFixtureMutationMirrorVertical, LFHostVideoProbeFailurePixels,
       "mirror-vertical"},
      {LFHostVideoFixtureMutationSwapRedBlue, LFHostVideoProbeFailurePixels,
       "swap-red-blue"},
      {LFHostVideoFixtureMutationFrozenStrip,
       LFHostVideoProbeFailureFrameOrder, "frozen-strip"},
  };
  const NSUInteger frames = 30U;
  const LFHostVideoProbeExpectation expectation =
      lf_fixture_expectation(frames);

  NSString *control = [root stringByAppendingPathComponent:@"control.mp4"];
  if (!lf_fixture_encode(
          [root stringByAppendingPathComponent:@".control.mp4.partial"],
          control, 2U, frames, LFHostVideoFixtureMutationNone)) {
    (void)fprintf(stderr, "mutation control: did not encode\n");
    return NO;
  }
  LFHostVideoProbeResult result;
  NSError *error = nil;
  if (!LFHostVideoProbeFile([NSURL fileURLWithPath:control isDirectory:NO],
                            &expectation, &result, &error)) {
    (void)fprintf(stderr, "mutation control: %s (%s)\n",
                  LFHostVideoProbeFailureName(error.code),
                  error.localizedDescription.UTF8String);
    return NO;
  }

  for (size_t row = 0U; row < sizeof(kRows) / sizeof(kRows[0]); ++row) {
    NSString *path = [root
        stringByAppendingPathComponent:
            [NSString stringWithFormat:@"%s.mp4", kRows[row].label]];
    NSString *staging = [path stringByAppendingPathExtension:@"partial"];
    if (!lf_fixture_encode(staging, path, 2U, frames, kRows[row].mutation)) {
      (void)fprintf(stderr, "mutation %s: did not encode\n", kRows[row].label);
      return NO;
    }
    if (!lf_fixture_expect_rejection(path, &expectation, kRows[row].failure,
                                     kRows[row].label)) {
      return NO;
    }
  }
  return YES;
}

NS_ASSUME_NONNULL_END

#endif
