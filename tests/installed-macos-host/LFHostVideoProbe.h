/* SPDX-License-Identifier: MIT */
/*
 * Test-only independent decoder for a published MP4. It reads the artifact
 * through AVAssetReader, never through the encoder's own code path, and checks
 * it against a caller-supplied expectation.
 */
#ifndef LIBFUTURO_TESTS_LFHOSTVIDEOPROBE_H
#define LIBFUTURO_TESTS_LFHOSTVIDEOPROBE_H

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/* Leaves an unsigned count unchecked. Zero stays a real expectation: zero
   channels means the artifact must carry no audio. */
#define LFHostVideoProbeAny NSUIntegerMax

/* A rejection's NSError.code; LFHostVideoProbeFailureName gives its name. */
typedef NS_ENUM(NSInteger, LFHostVideoProbeFailure) {
  LFHostVideoProbeFailureUnreadable = 1,
  LFHostVideoProbeFailureTracks = 2,
  LFHostVideoProbeFailureDimensions = 3,
  LFHostVideoProbeFailureOrientation = 4,
  LFHostVideoProbeFailureSampleRate = 5,
  LFHostVideoProbeFailureChannels = 6,
  LFHostVideoProbeFailureColor = 7,
  LFHostVideoProbeFailureMetadata = 8,
  LFHostVideoProbeFailureFrames = 9,
  LFHostVideoProbeFailurePixels = 10,
  LFHostVideoProbeFailureFrameOrder = 11,
  LFHostVideoProbeFailureAudioMissing = 12,
  LFHostVideoProbeFailureSamples = 13,
  LFHostVideoProbeFailurePeaks = 14,
  LFHostVideoProbeFailureTiming = 15,
  LFHostVideoProbeFailureParity = 16,
  LFHostVideoProbeFailurePrivacy = 17,
};

/* One display-order pixel every decoded frame must match within 8/255. */
typedef struct {
  NSUInteger x;
  NSUInteger y;
  uint8_t r;
  uint8_t g;
  uint8_t b;
} LFHostVideoProbePixel;

typedef struct {
  NSUInteger width;            /* 0 accepts any size the track declares */
  NSUInteger height;           /* 0 accepts any size the track declares */
  NSUInteger expectedFrames;   /* LFHostVideoProbeAny accepts any non-zero */
  NSUInteger expectedChannels; /* 0: no audio; LFHostVideoProbeAny: either */
  int32_t expectedSampleRate;  /* checked whenever an audio track exists */
  NSUInteger expectedSamples;  /* LFHostVideoProbeAny accepts any non-zero */
  int expectedPeakLeft;        /* negative leaves the channel unchecked */
  int expectedPeakRight;       /* negative leaves the channel unchecked */
  int peakTolerance;
  double parityToleranceSeconds; /* zero or less leaves parity unchecked */
  BOOL requireBT709;
  BOOL requireEmptyMetadata;
  BOOL requireFramesDiffer; /* every adjacent pair, in the top 8 rows */
  const LFHostVideoProbePixel *_Nullable pixels;
  NSUInteger pixelCount;
} LFHostVideoProbeExpectation;

typedef struct {
  NSUInteger videoTracks;
  NSUInteger audioTracks;
  NSUInteger frames;
  NSUInteger samples;
  NSUInteger channels;
  int32_t sampleRate;
  int peakLeft;
  int peakRight;
  double parityMs;
  NSUInteger width;
  NSUInteger height;
  BOOL identityOrientation;
  BOOL metadataEmpty;
  BOOL primariesBT709;
  BOOL colorTagsPresent; /* primaries, transfer and matrix all BT.709 */
  double firstVideoPTS;
  double lastVideoPTS;
  double firstAudioPTS;
  /* Position in the decoded audio of the first sample loud enough to be a
     marker tone, counted in decoded samples; NaN when none is. */
  double audibleOnsetSeconds;
  double videoDuration;
  double audioDuration;
  /* "none", or comma-joined item identifiers. Never an item's value. */
  char metadataIdentifiers[256];
} LFHostVideoProbeResult;

/* An expectation that checks only what every published recording satisfies. */
FOUNDATION_EXPORT LFHostVideoProbeExpectation
LFHostVideoProbeDefaultExpectation(void);

FOUNDATION_EXPORT const char *LFHostVideoProbeFailureName(NSInteger code);

/* Returns NO with the first failed check. The result holds whatever was
   measured before that point. Refuses a .partial path without opening it. */
FOUNDATION_EXPORT BOOL LFHostVideoProbeFile(
    NSURL *url, const LFHostVideoProbeExpectation *expectation,
    LFHostVideoProbeResult *result, NSError *_Nullable *_Nullable error);

NS_ASSUME_NONNULL_END

#endif
