/* SPDX-License-Identifier: MIT */
#import "LFDisplayAdapter.h"
#import "LFHostVideoFixtures.h"
#import "LFHostVideoProbe.h"
#import "LFHostCaptureFiles.h"
#import "LFHostVideoRecorder.h"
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

#pragma mark - Harness

typedef struct {
  NSUInteger videoTracks;
  NSUInteger audioTracks;
  NSUInteger frames;
  NSUInteger samples;
  NSUInteger audioChannels;
  double firstVideoPTS;
  double lastVideoPTS;
  double videoDuration;
  double firstAudioPTS;
  double audioDuration;
} LFMediaInfo;

@interface LFRecorderSink : NSObject
@property(nonatomic) NSUInteger startCount;
@property(nonatomic) NSUInteger stopCount;
@property(nonatomic) NSUInteger terminalCount;
@property(nonatomic) BOOL startSuccess;
@property(nonatomic) BOOL startOnMain;
@property(nonatomic) BOOL stopOnMain;
@property(nonatomic) BOOL terminalOnMain;
@property(nonatomic) BOOL workSawMain;
@property(nonatomic) BOOL hasWorkObservation;
@property(nonatomic) LFHostVideoRecordingStopReason terminalReason;
@property(nonatomic, strong, nullable) NSURL *terminalURL;
@property(nonatomic, strong, nullable) NSError *terminalError;
@property(nonatomic, strong, nullable) NSError *startError;
@end

@implementation LFRecorderSink
@end

static BOOL lf_wait_until(BOOL (^predicate)(void), NSTimeInterval seconds) {
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:seconds];
  while (!predicate()) {
    if (deadline.timeIntervalSinceNow <= 0.0) {
      return NO;
    }
    (void)[[NSRunLoop currentRunLoop]
        runMode:NSDefaultRunLoopMode
        beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
  }
  return YES;
}

static NSString *lf_create_root(void) {
  NSString *root = [NSTemporaryDirectory()
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@"lf-recorder-%@",
                                     NSUUID.UUID.UUIDString]];
  if (mkdir(root.fileSystemRepresentation, 0700) != 0) {
    return nil;
  }
  (void)chmod(root.fileSystemRepresentation, 0700);
  return root;
}

static NSData *lf_pcm(NSUInteger frame, NSUInteger framesPerFrame,
                      NSUInteger channels) {
  return lf_fixture_pcm(frame, framesPerFrame, channels, 48000.0,
                        LFHostVideoFixtureMutationNone);
}

static LFHostFrame *lf_frame(NSUInteger frame, NSUInteger producedSamples) {
  return [[LFHostFrame alloc]
      initWithGeneration:(uint64_t)(frame + 1U)
                sequence:(uint64_t)(frame + 1U)
     audioProducedSamples:producedSamples
               rawIndices:[NSData data]
            displaySurface:lf_fixture_surface(
                               frame, LFHostVideoFixtureMutationNone)];
}

static LFHostVideoRecorderConfiguration *lf_config(NSString *root,
                                                   NSUInteger channels,
                                                   LFHostProfileKind kind,
                                                   uint32_t numerator,
                                                   uint32_t denominator,
                                                   NSInteger nominalFPS) {
  LFHostVideoRecorderConfiguration *configuration =
      [[LFHostVideoRecorderConfiguration alloc] init];
  configuration.width = kWidth;
  configuration.height = kHeight;
  configuration.channelCount = channels;
  configuration.profileKind = kind;
  configuration.presentationRateNumerator = numerator;
  configuration.presentationRateDenominator = denominator;
  configuration.nominalFPS = nominalFPS;
  configuration.destinationDirectoryURL =
      [NSURL fileURLWithPath:root isDirectory:YES];
  configuration.profileToken = @"test";
  return configuration;
}

/* Pushes one frame and paces the producer to the ring so the fixed capacity
   of 8 is never overflowed by a synchronous test feed. Returns NO once a
   terminal reason has been claimed. */
static BOOL lf_push_frame(LFHostVideoRecorder *recorder, NSUInteger frame,
                          NSUInteger framesPerFrame, NSUInteger channels,
                          uint64_t expectedElapsedBefore) {
  NSUInteger produced = 0U;
  NSData *pcm = nil;
  if (channels > 0U) {
    produced = framesPerFrame * channels;
    pcm = lf_pcm(frame, framesPerFrame, channels);
  }
  [recorder appendFrame:lf_frame(frame, produced)
           audioSamples:pcm
   audioCapacitySamples:produced];
  if (expectedElapsedBefore > 0U) {
    (void)lf_wait_until(^BOOL {
      return recorder.snapshot.elapsedFrames >= expectedElapsedBefore ||
             recorder.snapshot.terminalReason !=
                 LFHostVideoRecordingStopReasonNone;
    }, 10.0);
  }
  return recorder.snapshot.terminalReason ==
         LFHostVideoRecordingStopReasonNone;
}

static void lf_feed_frames(LFHostVideoRecorder *recorder,
                           NSUInteger startFrame, NSUInteger count,
                           NSUInteger framesPerFrame, NSUInteger channels) {
  for (NSUInteger offset = 0U; offset < count; ++offset) {
    const NSUInteger frame = startFrame + offset;
    const uint64_t expectedBefore =
        channels > 0U
            ? (uint64_t)frame * (uint64_t)framesPerFrame
            : (uint64_t)frame;
    if (!lf_push_frame(recorder, frame, framesPerFrame, channels,
                       expectedBefore)) {
      return;
    }
  }
}

static void lf_install_observers(LFHostVideoRecorder *recorder,
                                 LFRecorderSink *sink) {
  [recorder setWorkThreadObserverForTesting:^(BOOL isMainThread) {
    sink.hasWorkObservation = YES;
    if (isMainThread) {
      sink.workSawMain = YES;
    }
  }];
  [recorder setTerminalHandler:^(
                LFHostVideoRecordingStopReason reason, NSURL *fileURL,
                NSError *error) {
    sink.terminalCount += 1U;
    sink.terminalReason = reason;
    sink.terminalURL = fileURL;
    sink.terminalError = error;
    sink.terminalOnMain = [NSThread isMainThread];
  }];
}

static BOOL lf_start(LFHostVideoRecorder *recorder, LFRecorderSink *sink,
                     NSTimeInterval timeout) {
  [recorder startRecordingWithCompletion:^(BOOL success, NSError *error) {
    sink.startCount += 1U;
    sink.startSuccess = success;
    sink.startError = error;
    sink.startOnMain = [NSThread isMainThread];
  }];
  return lf_wait_until(^BOOL {
    return sink.startCount >= 1U;
  }, timeout);
}

static BOOL lf_stop(LFHostVideoRecorder *recorder, LFRecorderSink *sink,
                    LFHostVideoRecordingStopReason reason,
                    NSTimeInterval timeout) {
  [recorder stopWithReason:reason
                completion:^{
                  sink.stopCount += 1U;
                  sink.stopOnMain = [NSThread isMainThread];
                }];
  return lf_wait_until(^BOOL {
    return sink.stopCount >= 1U || sink.terminalCount >= 1U;
  }, timeout);
}

static BOOL lf_wait_finished(LFHostVideoRecorder *recorder,
                             NSTimeInterval timeout) {
  return lf_wait_until(^BOOL {
    return recorder.snapshot.state == LFHostVideoRecordingStateFinished;
  }, timeout);
}

/* Post-finalize evidence comes from the shared independent decoder. */
static BOOL lf_probe_published(
    NSURL *url, const LFHostVideoProbeExpectation *expectation,
    LFHostVideoProbeResult *result) {
  NSError *error = nil;
  if (url == nil ||
      !LFHostVideoProbeFile(url, expectation, result, &error)) {
    (void)fprintf(stderr, "host_video_recorder: probe %s: %s\n",
                  LFHostVideoProbeFailureName(error.code),
                  error.localizedDescription.UTF8String);
    return NO;
  }
  return YES;
}

static LFHostVideoProbeExpectation lf_expectation(NSUInteger channels) {
  LFHostVideoProbeExpectation expectation =
      LFHostVideoProbeDefaultExpectation();
  expectation.width = kWidth;
  expectation.height = kHeight;
  expectation.expectedChannels = channels;
  expectation.parityToleranceSeconds = 1.0 / 60.0 + 1.0e-6;
  expectation.requireEmptyMetadata = YES;
  return expectation;
}

static BOOL lf_read_media(NSURL *url, NSUInteger expectedChannels,
                          LFMediaInfo *info) {
  *info = (LFMediaInfo){0};
  const LFHostVideoProbeExpectation expectation =
      lf_expectation(expectedChannels);
  LFHostVideoProbeResult result;
  if (!lf_probe_published(url, &expectation, &result)) {
    return NO;
  }
  info->videoTracks = result.videoTracks;
  info->audioTracks = result.audioTracks;
  info->frames = result.frames;
  info->samples = result.samples;
  info->audioChannels = result.channels;
  info->firstVideoPTS = result.firstVideoPTS;
  info->lastVideoPTS = result.lastVideoPTS;
  info->videoDuration = result.videoDuration;
  info->firstAudioPTS = result.firstAudioPTS;
  info->audioDuration = result.audioDuration;
  return YES;
}

static NSURL *lf_only_published_file(NSString *root) {
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  NSURL *published = nil;
  for (NSString *name in contents) {
    if ([name hasSuffix:@".partial"]) {
      continue;
    }
    if ([name.pathExtension isEqualToString:@"mp4"]) {
      if (published != nil) {
        return nil;
      }
      published = [NSURL fileURLWithPath:
                               [root stringByAppendingPathComponent:name]
                              isDirectory:NO];
    }
  }
  return published;
}

static BOOL lf_has_partial(NSString *root) {
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  for (NSString *name in contents) {
    if ([name hasSuffix:@".partial"]) {
      return YES;
    }
  }
  return NO;
}

static BOOL lf_timeline_is_sane(LFMediaInfo *info, NSUInteger expectedFrames,
                                NSUInteger expectedSamples,
                                double expectedLastPTS) {
  LF_CHECK(info->videoTracks == 1U, "timeline: one video track");
  LF_CHECK(info->frames == expectedFrames, "timeline: frame count");
  LF_CHECK(fabs(info->firstVideoPTS) < 1.0e-6, "timeline: first PTS 0");
  LF_CHECK(fabs(info->lastVideoPTS - expectedLastPTS) < 1.0e-3,
           "timeline: last video PTS");
  LF_CHECK(info->samples == expectedSamples, "timeline: sample count");
  return YES;
}

#pragma mark - Task 1: happy path, two cycles, repeated stop

static BOOL lf_test_happy_path(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "happy: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);

  LF_CHECK(lf_start(recorder, sink, 30.0), "happy: start completion");
  LF_CHECK(sink.startSuccess, "happy: start success");
  LF_CHECK(sink.startOnMain, "happy: start completion on main");

  lf_feed_frames(recorder, 0U, 120U, 800U, 1U);
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "happy: stop completion");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "happy: finished");

  LF_CHECK(sink.startCount == 1U, "happy: one start completion");
  LF_CHECK(sink.stopCount == 1U, "happy: one stop completion");
  LF_CHECK(sink.stopOnMain, "happy: stop completion on main");
  LF_CHECK(sink.terminalCount == 1U, "happy: one terminal handler");
  LF_CHECK(sink.terminalReason == LFHostVideoRecordingStopReasonUser,
           "happy: user reason");
  LF_CHECK(sink.terminalURL != nil, "happy: published URL");
  LF_CHECK(sink.terminalError == nil, "happy: nil terminal error");
  LF_CHECK(sink.terminalOnMain, "happy: terminal handler on main");
  LF_CHECK(sink.hasWorkObservation && !sink.workSawMain,
           "happy: work ran off the main thread");

  LFHostVideoRecorderSnapshot *snapshot = recorder.snapshot;
  LF_CHECK(snapshot.state == LFHostVideoRecordingStateFinished,
           "happy: snapshot finished");
  LF_CHECK(snapshot.elapsedFrames == 96000U, "happy: elapsed frames");
  LF_CHECK(snapshot.firstSampleAccepted, "happy: first sample accepted");
  LF_CHECK(snapshot.fileURL != nil, "happy: snapshot file URL");

  NSURL *published = lf_only_published_file(root);
  LF_CHECK(published != nil, "happy: exactly one published file");
  LF_CHECK(!lf_has_partial(root), "happy: no partial remains");

  struct stat directoryInfo = {0};
  LF_CHECK(stat(root.fileSystemRepresentation, &directoryInfo) == 0,
           "happy: directory stat");
  LF_CHECK((directoryInfo.st_mode & 0777) == 0700, "happy: directory 0700");
  struct stat fileInfo = {0};
  LF_CHECK(stat(published.path.fileSystemRepresentation, &fileInfo) == 0,
           "happy: file stat");
  LF_CHECK((fileInfo.st_mode & 0777) == 0600, "happy: file 0600");

  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(published, 1U, &media), "happy: probe opens");
  LF_CHECK(lf_timeline_is_sane(&media, 120U, 96000U, 119.0 / 60.0),
           "happy: timeline");
  return YES;
}

static BOOL lf_test_two_cycles(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "cycles: recorder");

  NSMutableArray<NSString *> *basenames = [NSMutableArray array];
  for (NSUInteger cycle = 0U; cycle < 2U; ++cycle) {
    LFRecorderSink *sink = [[LFRecorderSink alloc] init];
    lf_install_observers(recorder, sink);
    LF_CHECK(lf_start(recorder, sink, 30.0), "cycles: start");
    LF_CHECK(sink.startSuccess, "cycles: start success");
    lf_feed_frames(recorder, 0U, 3U, 800U, 1U);
    LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
             "cycles: stop");
    LF_CHECK(lf_wait_finished(recorder, 60.0), "cycles: finished");
    LF_CHECK(sink.terminalCount == 1U, "cycles: one terminal handler");
    LF_CHECK(sink.terminalURL != nil, "cycles: published URL");
    [basenames addObject:sink.terminalURL.lastPathComponent];
    LF_CHECK(!lf_has_partial(root), "cycles: no partial between cycles");
  }
  LF_CHECK(basenames.count == 2U, "cycles: two basenames");
  LF_CHECK(![basenames[0] isEqualToString:basenames[1]],
           "cycles: distinct basenames");
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  NSUInteger mp4Count = 0U;
  for (NSString *name in contents) {
    if ([name.pathExtension isEqualToString:@"mp4"]) {
      ++mp4Count;
    }
  }
  LF_CHECK(mp4Count == 2U, "cycles: both files exist");
  return YES;
}

/* The first cycle's finalize timer must not reach a second recording made on
   the same recorder. */
static BOOL lf_test_stale_finalize_timer(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  configuration.finalizeTimeoutSeconds = 2.0;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "stale-timer: recorder");
  for (NSUInteger cycle = 0U; cycle < 2U; ++cycle) {
    LFRecorderSink *sink = [[LFRecorderSink alloc] init];
    lf_install_observers(recorder, sink);
    LF_CHECK(lf_start(recorder, sink, 30.0), "stale-timer: start");
    lf_feed_frames(recorder, 0U, 3U, 800U, 1U);
    if (cycle == 1U) {
      /* Record past the first cycle's deadline. */
      (void)lf_wait_until(^BOOL {
        return NO;
      }, 2.5);
      LF_CHECK(sink.terminalCount == 0U,
               "stale-timer: second recording still running");
    }
    LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 30.0),
             "stale-timer: stop");
    LF_CHECK(lf_wait_finished(recorder, 30.0), "stale-timer: finished");
    LF_CHECK(sink.terminalURL != nil && sink.terminalError == nil,
             "stale-timer: published");
  }
  LF_CHECK(!lf_has_partial(root), "stale-timer: no partial");
  return YES;
}

static BOOL lf_test_repeated_stop(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "repeat: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "repeat: start");
  lf_feed_frames(recorder, 0U, 5U, 800U, 1U);
  [recorder stopWithReason:LFHostVideoRecordingStopReasonUser
                completion:^{
                  sink.stopCount += 1U;
                }];
  [recorder stopWithReason:LFHostVideoRecordingStopReasonUser
                completion:^{
                  sink.stopCount += 1U;
                }];
  LF_CHECK(lf_wait_finished(recorder, 60.0), "repeat: finished");
  (void)lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 5.0);
  LF_CHECK(sink.stopCount == 1U, "repeat: one stop completion");
  LF_CHECK(sink.terminalCount == 1U, "repeat: one terminal handler");
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  NSUInteger mp4Count = 0U;
  for (NSString *name in contents) {
    if ([name.pathExtension isEqualToString:@"mp4"]) {
      ++mp4Count;
    }
  }
  LF_CHECK(mp4Count == 1U, "repeat: one published file");
  return YES;
}

#pragma mark - Task 2: profile timelines

static BOOL lf_run_audio_profile(NSString *root, NSUInteger channels,
                                 uint32_t numerator, uint32_t denominator,
                                 NSInteger nominalFPS,
                                 NSUInteger framesPerFrame, NSUInteger frames,
                                 const char *label) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, channels, LFHostProfileKindA78, numerator, denominator,
                nominalFPS);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, label);
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), label);
  lf_feed_frames(recorder, 0U, frames, framesPerFrame, channels);
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 90.0),
           label);
  LF_CHECK(lf_wait_finished(recorder, 90.0), label);
  LF_CHECK(sink.terminalCount == 1U, label);
  NSURL *published = sink.terminalURL;
  LF_CHECK(published != nil, label);
  /* The published file carries the fixture's corners and channel levels. */
  LFHostVideoProbeExpectation expectation = lf_expectation(channels);
  expectation.pixels = kLFFixturePixels;
  expectation.pixelCount = LF_FIXTURE_PIXEL_COUNT;
  expectation.expectedPeakLeft = LF_FIXTURE_PEAK_LEFT;
  if (channels == 2U) {
    expectation.expectedPeakRight = LF_FIXTURE_PEAK_RIGHT;
  }
  expectation.peakTolerance = LF_FIXTURE_PEAK_TOLERANCE;
  LFHostVideoProbeResult result;
  LF_CHECK(lf_probe_published(published, &expectation, &result), label);
  LF_CHECK(fabs(result.firstVideoPTS) < 1.0e-6, label);
  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(published, channels, &media), label);
  LF_CHECK(media.videoTracks == 1U, label);
  LF_CHECK(media.audioTracks == 1U, label);
  LF_CHECK(media.frames == frames, label);
  LF_CHECK(media.samples == frames * framesPerFrame, label);
  LF_CHECK(media.audioChannels == channels, label);
  LF_CHECK(fabs(media.firstVideoPTS) < 1.0e-6, label);
  LF_CHECK(fabs(media.firstAudioPTS) < 1.0e-6, label);
  LF_CHECK(fabs(media.videoDuration - media.audioDuration) <=
               1.0 / (double)nominalFPS + 1.0e-6,
           label);
  return YES;
}

static BOOL lf_test_a78(NSString *root) {
  return lf_run_audio_profile(root, 1U, 39375000U, 656711U, 60, 801U, 120U,
                              "a78: timeline");
}

static BOOL lf_test_dmg_stereo(NSString *root) {
  return lf_run_audio_profile(root, 2U, 262144U, 4389U, 60, 804U, 120U,
                              "dmg: stereo timeline");
}

static BOOL lf_test_pal(NSString *root) {
  return lf_run_audio_profile(root, 1U, 3546894U, 71051U, 50, 962U, 120U,
                              "pal: timeline");
}

static BOOL lf_test_nes(NSString *root) {
  /* Pure-function seam: carried previous sample, no reset discontinuity. */
  int16_t packet1[798];
  int16_t packet2[799];
  for (NSUInteger index = 0U; index < 798U; ++index) {
    packet1[index] = (int16_t)((int)index - 400);
  }
  for (NSUInteger index = 0U; index < 799U; ++index) {
    packet2[index] = (int16_t)((int)index + 100);
  }
  int16_t output1[800] = {0};
  int16_t output2[800] = {0};
  LFHostVideoRecorderResampleNESForTesting(packet1, 798U, 0, NO, output1);
  LFHostVideoRecorderResampleNESForTesting(packet2, 799U, packet1[797], YES,
                                           output2);
  LF_CHECK(output2[0] == packet1[797], "nes: carried previous sample");
  LF_CHECK(output2[1] == packet2[0], "nes: next resampled frame");

  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindNES, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "nes: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "nes: start");
  for (NSUInteger frame = 0U; frame < 120U; ++frame) {
    const NSUInteger producedSamples = (frame % 2U) == 0U ? 798U : 799U;
    NSMutableData *pcm = [NSMutableData
        dataWithLength:producedSamples * sizeof(int16_t)];
    int16_t *samples = pcm.mutableBytes;
    for (NSUInteger index = 0U; index < producedSamples; ++index) {
      samples[index] = (int16_t)(((int)index + (int)frame) % 2000 - 1000);
    }
    [recorder appendFrame:lf_frame(frame, producedSamples)
             audioSamples:pcm
     audioCapacitySamples:producedSamples];
    if (frame > 0U) {
      (void)lf_wait_until(^BOOL {
        return recorder.snapshot.elapsedFrames >= (uint64_t)frame * 800U;
      }, 10.0);
    }
  }
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 90.0),
           "nes: stop");
  LF_CHECK(lf_wait_finished(recorder, 90.0), "nes: finished");
  LF_CHECK(sink.terminalCount == 1U, "nes: terminal handler");
  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(sink.terminalURL, 1U, &media), "nes: probe");
  LF_CHECK(media.frames == 120U, "nes: 120 frames");
  LF_CHECK(media.samples == 96000U, "nes: exactly 96000 samples");
  LF_CHECK(fabs(media.lastVideoPTS - 119.0 * 800.0 / 48000.0) < 1.0e-3,
           "nes: last PTS n*800/48000");
  return YES;
}

static BOOL lf_test_no_audio(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 0U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "noaudio: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "noaudio: start");

  lf_feed_frames(recorder, 0U, 60U, 0U, 0U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.elapsedFrames == 60U;
  }, 10.0), "noaudio: 60 frames drained");
  LF_CHECK(recorder.snapshot.elapsedFrames == 60U, "noaudio: elapsed frames");
  LF_CHECK(recorder.snapshot.elapsedSeconds == 1U, "noaudio: elapsed 1s");

  lf_feed_frames(recorder, 60U, 60U, 0U, 0U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.elapsedFrames == 120U;
  }, 10.0), "noaudio: 120 frames drained");
  LF_CHECK(recorder.snapshot.elapsedSeconds == 2U, "noaudio: elapsed 2s");

  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "noaudio: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "noaudio: finished");
  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(sink.terminalURL, 0U, &media), "noaudio: probe");
  LF_CHECK(media.videoTracks == 1U, "noaudio: one video track");
  LF_CHECK(media.audioTracks == 0U, "noaudio: no audio track");
  LF_CHECK(media.frames == 120U, "noaudio: 120 frames");
  LF_CHECK(fabs(media.lastVideoPTS - 119.0 / 60.0) < 1.0e-3,
           "noaudio: PTS n/60");
  return YES;
}

static BOOL lf_test_zero_sample_skip(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "zero: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "zero: start");

  [recorder appendFrame:lf_frame(0U, 0U) audioSamples:[NSData data]
   audioCapacitySamples:800U];
  for (NSUInteger frame = 1U; frame <= 5U; ++frame) {
    [recorder appendFrame:lf_frame(frame, 800U)
             audioSamples:lf_pcm(frame, 800U, 1U)
     audioCapacitySamples:800U];
  }
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "zero: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "zero: finished");
  LFHostVideoRecorderSnapshot *snapshot = recorder.snapshot;
  LF_CHECK(snapshot.droppedAudioPackets == 1U, "zero: skipped frame counted");
  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(sink.terminalURL, 1U, &media), "zero: probe");
  LF_CHECK(media.frames == 5U, "zero: five appended frames");
  LF_CHECK(media.samples == 4000U, "zero: 4000 samples");
  LF_CHECK(fabs(media.lastVideoPTS - 4.0 * 800.0 / 48000.0) < 1.0e-3,
           "zero: later PTS still increases");
  return YES;
}

#pragma mark - Append retry budgets

/* A live append retries through ~0.7 s of encoder backpressure, well past the
   finalize budget, and still appends the frame without counting a drop. */
static BOOL lf_test_live_backpressure(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 0U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "live-backpressure: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "live-backpressure: start");

  [LFHostVideoWriter setAppendDropCountForTesting:700U];
  [recorder appendFrame:lf_frame(0U, 0U)
           audioSamples:nil
   audioCapacitySamples:0U];
  /* Resolve on either outcome so a regression to the short budget fails fast
     instead of waiting out the full timeout. */
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.elapsedFrames >= 1U ||
           recorder.snapshot.droppedFrames > 0U ||
           recorder.snapshot.terminalReason !=
               LFHostVideoRecordingStopReasonNone;
  }, 10.0), "live-backpressure: drain resolves");
  LF_CHECK(recorder.snapshot.elapsedFrames == 1U,
           "live-backpressure: frame appended past the short budget");
  LF_CHECK(recorder.snapshot.droppedFrames == 0U,
           "live-backpressure: no frame dropped");

  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "live-backpressure: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "live-backpressure: finished");
  LF_CHECK(sink.terminalURL != nil, "live-backpressure: published URL");
  [LFHostVideoWriter setAppendDropCountForTesting:0U];
  return YES;
}

/* The finalize drain uses the short budget: 700 forced drops exceed it, so the
   queued frame is dropped and finalize resolves bounded. The longer live budget
   would have retried all 700 and published the file. */
static BOOL lf_test_finalize_backpressure(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 0U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "finalize-backpressure: recorder");
  [recorder setDeferLiveDrainForTesting:YES];
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "finalize-backpressure: start");

  [LFHostVideoWriter setAppendDropCountForTesting:700U];
  [recorder appendFrame:lf_frame(0U, 0U)
           audioSamples:nil
   audioCapacitySamples:0U];
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "finalize-backpressure: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "finalize-backpressure: finished");
  LF_CHECK(sink.terminalCount == 1U, "finalize-backpressure: one terminal");
  LF_CHECK(recorder.snapshot.droppedFrames == 1U,
           "finalize-backpressure: short budget dropped the frame");
  LF_CHECK(sink.terminalURL == nil, "finalize-backpressure: no publication");
  LF_CHECK(sink.terminalError != nil,
           "finalize-backpressure: failure delivered");
  LF_CHECK(!lf_has_partial(root), "finalize-backpressure: no partial");
  [LFHostVideoWriter setAppendDropCountForTesting:0U];
  return YES;
}

#pragma mark - Audio-side backpressure and stale timestamps

static void lf_append_audio_record(LFHostVideoRecorder *recorder,
                                   NSUInteger frame) {
  [recorder appendFrame:lf_frame(frame, 800U)
           audioSamples:lf_pcm(frame, 800U, 1U)
   audioCapacitySamples:800U];
}

/* A live audio append retries through backpressure that exceeds the finalize
   budget, and neither drops the packet nor stalls the timeline. */
static BOOL lf_test_live_audio_backpressure(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "live-audio-backpressure: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "live-audio-backpressure: start");

  [LFHostVideoWriter setAudioAppendDropCountForTesting:700U];
  lf_append_audio_record(recorder, 0U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.elapsedFrames >= 800U ||
           recorder.snapshot.droppedAudioPackets > 0U ||
           recorder.snapshot.terminalReason !=
               LFHostVideoRecordingStopReasonNone;
  }, 10.0), "live-audio-backpressure: drain resolves");
  LF_CHECK(recorder.snapshot.elapsedFrames >= 800U,
           "live-audio-backpressure: timeline advanced");
  LF_CHECK(recorder.snapshot.droppedFrames == 0U,
           "live-audio-backpressure: no frame dropped");
  LF_CHECK(recorder.snapshot.droppedAudioPackets == 0U,
           "live-audio-backpressure: no audio packet dropped");
  LF_CHECK(recorder.snapshot.terminalReason ==
               LFHostVideoRecordingStopReasonNone,
           "live-audio-backpressure: still recording");

  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "live-audio-backpressure: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0),
           "live-audio-backpressure: finished");
  LF_CHECK(sink.terminalURL != nil, "live-audio-backpressure: published URL");
  [LFHostVideoWriter setAudioAppendDropCountForTesting:0U];
  return YES;
}

/* The finalize drain's short budget is exhausted by the second record's audio:
   one packet is counted as dropped, the timeline still advances, and the
   published file carries silence in its place. */
static BOOL lf_test_finalize_audio_backpressure(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  /* This case tests the attempt budget. On a loaded machine 600 retries can
     outlast half of the default 10 s timeout, after which appends get one
     attempt and the closing silence is refused. */
  configuration.finalizeTimeoutSeconds = 60.0;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "finalize-audio-backpressure: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0),
           "finalize-audio-backpressure: start");

  lf_append_audio_record(recorder, 0U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.elapsedFrames >= 800U;
  }, 10.0), "finalize-audio-backpressure: first record appended");
  /* Let the live drain observe an empty ring before deferring it. */
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 0.2);
  [recorder setDeferLiveDrainForTesting:YES];
  /* More than one finalize budget: the packet is dropped, and the closing
     silence gets through once the remaining forced drops are used up. */
  [LFHostVideoWriter setAudioAppendDropCountForTesting:600U];
  lf_append_audio_record(recorder, 1U);
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "finalize-audio-backpressure: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0),
           "finalize-audio-backpressure: finished");
  [LFHostVideoWriter setAudioAppendDropCountForTesting:0U];
  LF_CHECK(sink.terminalCount == 1U,
           "finalize-audio-backpressure: one terminal");
  LF_CHECK(recorder.snapshot.droppedAudioPackets == 1U,
           "finalize-audio-backpressure: one dropped audio packet");
  LF_CHECK(recorder.snapshot.droppedFrames == 0U,
           "finalize-audio-backpressure: no dropped frame");
  LF_CHECK(recorder.snapshot.elapsedFrames >= 1600U,
           "finalize-audio-backpressure: timeline advanced");
  LF_CHECK(sink.terminalURL != nil,
           "finalize-audio-backpressure: published URL");
  LF_CHECK(!lf_has_partial(root), "finalize-audio-backpressure: no partial");
  LFHostVideoProbeExpectation expectation = lf_expectation(1U);
  expectation.expectedFrames = 2U;
  expectation.expectedSamples = 1600U;
  LFHostVideoProbeResult result;
  LF_CHECK(lf_probe_published(sink.terminalURL, &expectation, &result),
           "finalize-audio-backpressure: two frames, silence for the packet");
  return YES;
}

/* Packets dropped from the middle of a recording must not pull later audio
   earlier. AAC closes timestamp gaps, so the tone's position is read from the
   decoded samples, never from the presentation times that were submitted. */
static BOOL lf_test_middle_audio_drop(NSString *root,
                                      LFHostProfileKind kind) {
  const NSUInteger produced = kind == LFHostProfileKindNES ? 798U : 800U;
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, kind, 60U, 1U, 60);
  /* Three exhausted retry budgets take several seconds; keep them inside the
     finalize drain's deadline, which is half of this. */
  configuration.finalizeTimeoutSeconds = 60.0;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "middle-audio-drop: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "middle-audio-drop: start");

  NSData *silence =
      [NSMutableData dataWithLength:produced * sizeof(int16_t)];
  for (NSUInteger frame = 0U; frame < 60U; ++frame) {
    [recorder appendFrame:lf_frame(frame, produced)
             audioSamples:silence
     audioCapacitySamples:produced];
    LF_CHECK(lf_wait_until(^BOOL {
      return recorder.snapshot.elapsedFrames >= (uint64_t)(frame + 1U) * 800U;
    }, 10.0), "middle-audio-drop: lead-in");
  }
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 0.2);
  [recorder setDeferLiveDrainForTesting:YES];
  /* Three 500-attempt budgets drop exactly records 60, 61 and 62. */
  [LFHostVideoWriter setAudioAppendDropCountForTesting:1500U];
  for (NSUInteger frame = 60U; frame < 67U; ++frame) {
    NSMutableData *pcm =
        [NSMutableData dataWithLength:produced * sizeof(int16_t)];
    if (frame >= 64U) {
      int16_t *samples = pcm.mutableBytes;
      for (NSUInteger index = 0U; index < produced; ++index) {
        samples[index] = (index / 24U) % 2U == 0U ? 12000 : -12000;
      }
    }
    [recorder appendFrame:lf_frame(frame, produced)
             audioSamples:pcm
     audioCapacitySamples:produced];
  }
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "middle-audio-drop: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "middle-audio-drop: finished");
  [LFHostVideoWriter setAudioAppendDropCountForTesting:0U];
  LF_CHECK(recorder.snapshot.droppedAudioPackets == 3U,
           "middle-audio-drop: three dropped packets counted");
  LF_CHECK(recorder.snapshot.droppedFrames == 0U,
           "middle-audio-drop: no dropped frame");
  LF_CHECK(recorder.snapshot.elapsedFrames == 67U * 800U,
           "middle-audio-drop: timeline advanced");

  LFHostVideoProbeExpectation expectation = lf_expectation(1U);
  expectation.expectedFrames = 67U;
  LFHostVideoProbeResult result;
  LF_CHECK(lf_probe_published(sink.terminalURL, &expectation, &result),
           "middle-audio-drop: audio and video end together");
  (void)fprintf(stderr, "middle-audio-drop: tone decodes at %.4f s\n",
                result.audibleOnsetSeconds);
  LF_CHECK(fabs(result.audibleOnsetSeconds - 64.0 * 800.0 / 48000.0) < 0.008,
           "middle-audio-drop: later tone stays at its true time");
  return YES;
}

/* With no complete audio/video pair, a dropped first packet publishes nothing:
   the first sample is never marked accepted. */
static BOOL lf_test_first_audio_drop(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "first-audio-drop: recorder");
  [recorder setDeferLiveDrainForTesting:YES];
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "first-audio-drop: start");

  [LFHostVideoWriter setAudioAppendDropCountForTesting:700U];
  lf_append_audio_record(recorder, 0U);
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "first-audio-drop: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "first-audio-drop: finished");
  [LFHostVideoWriter setAudioAppendDropCountForTesting:0U];
  LF_CHECK(sink.terminalCount == 1U, "first-audio-drop: one terminal");
  LF_CHECK(recorder.snapshot.droppedAudioPackets == 1U,
           "first-audio-drop: one dropped audio packet");
  LF_CHECK(!recorder.snapshot.firstSampleAccepted,
           "first-audio-drop: first sample not accepted");
  LF_CHECK(sink.terminalURL == nil, "first-audio-drop: no publication");
  LF_CHECK(sink.terminalError != nil, "first-audio-drop: failure delivered");
  LF_CHECK(!lf_has_partial(root), "first-audio-drop: no partial");
  return YES;
}

/* A record whose presentation time does not increase never reaches the writer,
   and the next increasing record still appends. */
static BOOL lf_test_stale_pts(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "stale-pts: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "stale-pts: start");

  lf_append_audio_record(recorder, 0U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.elapsedFrames >= 800U;
  }, 10.0), "stale-pts: first record appended");
  [recorder setStalePresentationTimeForTesting:YES];
  lf_append_audio_record(recorder, 1U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.droppedFrames > 0U ||
           recorder.snapshot.elapsedFrames >= 1600U;
  }, 10.0), "stale-pts: second record resolves");
  LF_CHECK(recorder.snapshot.droppedFrames == 1U,
           "stale-pts: stale record dropped");
  LF_CHECK(recorder.snapshot.elapsedFrames == 800U,
           "stale-pts: timeline unmoved by the stale record");
  lf_append_audio_record(recorder, 2U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.elapsedFrames >= 1600U;
  }, 10.0), "stale-pts: following record appended");

  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "stale-pts: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "stale-pts: finished");
  LF_CHECK(recorder.snapshot.droppedFrames == 1U,
           "stale-pts: one dropped frame");
  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(sink.terminalURL, 1U, &media), "stale-pts: probe");
  LF_CHECK(media.frames == 2U, "stale-pts: two frames");
  LF_CHECK(media.samples == 1600U, "stale-pts: two packets");
  return YES;
}

#pragma mark - Task 3: bounds, failures, pending start

static BOOL lf_test_duration_limit(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  configuration.durationLimitSeconds = 2.5;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "duration: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "duration: start");
  lf_feed_frames(recorder, 0U, 200U, 800U, 1U);
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 90.0), "duration: terminal handler");
  LF_CHECK(lf_wait_finished(recorder, 90.0), "duration: finished");
  LF_CHECK(sink.terminalCount == 1U, "duration: one handler");
  LF_CHECK(sink.terminalReason == LFHostVideoRecordingStopReasonDurationLimit,
           "duration: duration-limit reason");
  LF_CHECK(sink.terminalURL != nil, "duration: published URL");
  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(sink.terminalURL, 1U, &media), "duration: probe");
  LF_CHECK(media.frames >= 150U && media.frames <= 152U,
           "duration: stopped at 2.5s of frames");
  LF_CHECK(media.audioDuration >= 2.5 &&
               media.audioDuration <= 2.5 + 3.0 / 60.0,
           "duration: media duration at the bound");
  LF_CHECK(!lf_has_partial(root), "duration: no partial");
  return YES;
}

static BOOL lf_test_size_limit(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  configuration.sizeLimitBytes = 300000U;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "size: recorder");
  [recorder setStagingBytesOverrideForTesting:300000];
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "size: start");
  lf_feed_frames(recorder, 0U, 300U, 800U, 1U);
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 90.0), "size: terminal handler");
  LF_CHECK(lf_wait_finished(recorder, 90.0), "size: finished");
  LF_CHECK(sink.terminalCount == 1U, "size: one handler");
  LF_CHECK(sink.terminalReason == LFHostVideoRecordingStopReasonSizeLimit,
           "size: size-limit reason");
  LF_CHECK(sink.terminalURL != nil, "size: published URL");
  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(sink.terminalURL, 1U, &media), "size: probe");
  LF_CHECK(media.frames <= 120U, "size: at most one interval overshoot");
  LF_CHECK(!lf_has_partial(root), "size: no partial");
  return YES;
}

static BOOL lf_test_unwritable_destination(NSString *root) {
  NSString *filePath = [root stringByAppendingPathComponent:@"not-a-directory"];
  LF_CHECK([[NSData data] writeToFile:filePath atomically:NO],
           "unwritable: fixture file");
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(filePath, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "unwritable: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "unwritable: start completion");
  LF_CHECK(!sink.startSuccess, "unwritable: start failed");
  LF_CHECK(sink.startError.code ==
               LFHostVideoRecorderErrorDestinationInvalid,
           "unwritable: destination-invalid error");
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 0.2);
  LF_CHECK(sink.terminalCount == 0U, "unwritable: no terminal handler");
  LF_CHECK(!lf_has_partial(root), "unwritable: no partial");
  return YES;
}

/* A folder that group or others can reach is refused before any file exists;
   the same folder at 0700 is the control. */
static BOOL lf_test_shared_destination(NSString *root) {
  NSString *shared = [root stringByAppendingPathComponent:@"shared"];
  LF_CHECK(mkdir(shared.fileSystemRepresentation, 0700) == 0,
           "shared: seed directory");
  const mode_t modes[] = {0755, 0750, 0707, 0700};
  for (size_t index = 0U; index < 4U; ++index) {
    const BOOL private = modes[index] == 0700;
    (void)chmod(shared.fileSystemRepresentation, modes[index]);
    NSError *error = nil;
    LFHostVideoRecorder *recorder = [[LFHostVideoRecorder alloc]
        initWithConfiguration:lf_config(shared, 1U, LFHostProfileKindA78, 60U,
                                        1U, 60)
                        error:&error];
    LF_CHECK(recorder != nil, "shared: recorder");
    LFRecorderSink *sink = [[LFRecorderSink alloc] init];
    lf_install_observers(recorder, sink);
    LF_CHECK(lf_start(recorder, sink, 30.0), "shared: start completion");
    if (!private) {
      LF_CHECK(!sink.startSuccess &&
                   sink.startError.code ==
                       LFHostVideoRecorderErrorDestinationInvalid,
               "shared: group or other accessible directory rejected");
      LF_CHECK([[NSFileManager defaultManager]
                   contentsOfDirectoryAtPath:shared
                                       error:nil]
                       .count == 0U,
               "shared: rejected directory left empty");
      continue;
    }
    LF_CHECK(sink.startSuccess, "shared: same directory at 0700 accepted");
    lf_feed_frames(recorder, 0U, 3U, 800U, 1U);
    LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
             "shared: stop");
    LF_CHECK(lf_wait_finished(recorder, 60.0), "shared: finished");
    LF_CHECK(lf_only_published_file(shared) != nil, "shared: control file");
  }
  return YES;
}

/* A recording's staging file belongs to a live owner. Neither another
   instance's sweep nor its same-second start may unlink it; once the owner is
   gone a leftover partial is stale again. */
static BOOL lf_test_live_partial_survives(NSString *root) {
  NSDate *date = [NSDate dateWithTimeIntervalSince1970:1700000000];
  NSError *error = nil;
  LFHostVideoRecorder *first = [[LFHostVideoRecorder alloc]
      initWithConfiguration:lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U,
                                      60)
                      error:&error];
  LFHostVideoRecorder *second = [[LFHostVideoRecorder alloc]
      initWithConfiguration:lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U,
                                      60)
                      error:&error];
  LF_CHECK(first != nil && second != nil, "live-partial: recorders");
  [first setCaptureDateForTesting:date];
  [second setCaptureDateForTesting:date];
  LFRecorderSink *firstSink = [[LFRecorderSink alloc] init];
  LFRecorderSink *secondSink = [[LFRecorderSink alloc] init];
  lf_install_observers(first, firstSink);
  lf_install_observers(second, secondSink);
  LF_CHECK(lf_start(first, firstSink, 30.0) && firstSink.startSuccess,
           "live-partial: first start");
  lf_feed_frames(first, 0U, 3U, 800U, 1U);
  NSString *firstPartial = nil;
  for (NSString *name in [[NSFileManager defaultManager]
           contentsOfDirectoryAtPath:root
                               error:nil]) {
    if ([name hasSuffix:@".partial"]) {
      firstPartial = [root stringByAppendingPathComponent:name];
    }
  }
  LF_CHECK(firstPartial != nil, "live-partial: first partial");
  struct stat before = {0};
  LF_CHECK(lstat(firstPartial.fileSystemRepresentation, &before) == 0,
           "live-partial: first partial stat");

  LFHostCaptureFilesSweepStalePartials(root);
  LF_CHECK(lf_has_partial(root), "live-partial: sweep kept a live partial");

  LF_CHECK(lf_start(second, secondSink, 30.0) && secondSink.startSuccess,
           "live-partial: second start");
  struct stat after = {0};
  LF_CHECK(lstat(firstPartial.fileSystemRepresentation, &after) == 0 &&
               after.st_ino == before.st_ino,
           "live-partial: same-second start kept the first partial");
  lf_feed_frames(second, 0U, 3U, 800U, 1U);
  LF_CHECK(lf_stop(first, firstSink, LFHostVideoRecordingStopReasonUser, 60.0),
           "live-partial: first stop");
  LF_CHECK(lf_wait_finished(first, 60.0), "live-partial: first finished");
  LFHostCaptureFilesSweepStalePartials(root);
  LF_CHECK(lf_has_partial(root), "live-partial: second still protected");
  LF_CHECK(lf_stop(second, secondSink, LFHostVideoRecordingStopReasonUser,
                   60.0),
           "live-partial: second stop");
  LF_CHECK(lf_wait_finished(second, 60.0), "live-partial: second finished");
  LF_CHECK(firstSink.terminalError == nil && secondSink.terminalError == nil &&
               firstSink.terminalURL != nil && secondSink.terminalURL != nil &&
               ![firstSink.terminalURL isEqual:secondSink.terminalURL],
           "live-partial: both published");

  LF_CHECK([[NSData data] writeToFile:firstPartial atomically:NO],
           "live-partial: seed stale partial");
  LFHostCaptureFilesSweepStalePartials(root);
  LF_CHECK(!lf_has_partial(root), "live-partial: stale partial removed");
  return YES;
}

/* Another instance creates the same staging name after this recorder found it
   free. The start fails and that file is left exactly as it was. */
static BOOL lf_test_occupied_staging_preserved(NSString *root) {
  NSDate *date = [NSDate dateWithTimeIntervalSince1970:1700000000];
  NSError *error = nil;
  LFHostVideoRecorder *recorder = [[LFHostVideoRecorder alloc]
      initWithConfiguration:lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U,
                                      60)
                      error:&error];
  LF_CHECK(recorder != nil, "occupied: recorder");
  [recorder setCaptureDateForTesting:date];
  [recorder setStartSetupDelayForTesting:2.0];
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  [recorder startRecordingWithCompletion:^(BOOL success, NSError *startError) {
    sink.startCount += 1U;
    sink.startSuccess = success;
    sink.startError = startError;
  }];
  /* The setup delay follows the recorder's own free-name check. */
  (void)lf_wait_until(^BOOL {
    return sink.startCount >= 1U;
  }, 0.5);
  LF_CHECK(sink.startCount == 0U, "occupied: start still pending");
  NSString *partial = [root
      stringByAppendingPathComponent:
          [NSString stringWithFormat:@".%@.partial",
                                     LFHostCaptureFilesBasename(
                                         lf_config(root, 1U,
                                                   LFHostProfileKindA78, 60U,
                                                   1U, 60)
                                             .profileToken,
                                         date, 1U, @"mp4")]];
  NSData *other = [@"other instance" dataUsingEncoding:NSUTF8StringEncoding];
  LF_CHECK([other writeToFile:partial atomically:NO], "occupied: seed");
  LF_CHECK(lf_wait_until(^BOOL {
             return sink.startCount >= 1U;
           }, 30.0),
           "occupied: start completion");
  LF_CHECK([[NSData dataWithContentsOfFile:partial] isEqualToData:other],
           "occupied: the other file is untouched");
  LF_CHECK(!sink.startSuccess &&
               sink.startError.code == LFHostVideoRecorderErrorWriterStartFailed,
           "occupied: start failed");
  return YES;
}

/* Every staging file in root exists with mode 0600, and there is at least one. */
static BOOL lf_partials_are_private(NSString *root, const char *when) {
  NSUInteger partials = 0U;
  BOOL private = YES;
  for (NSString *name in [[NSFileManager defaultManager]
           contentsOfDirectoryAtPath:root
                               error:nil]) {
    if (![name hasSuffix:@".partial"]) {
      continue;
    }
    struct stat info = {0};
    if (lstat([root stringByAppendingPathComponent:name]
                  .fileSystemRepresentation,
              &info) != 0) {
      return NO;
    }
    ++partials;
    if ((info.st_mode & 0777) != 0600) {
      (void)fprintf(stderr, "host_video_recorder: staging mode %o %s\n",
                    (unsigned)(info.st_mode & 0777), when);
      private = NO;
    }
  }
  return partials > 0U && private;
}

/* CAP-02: the staging file is private while the recording is being written,
   not only after publication. */
static BOOL lf_test_staging_private(NSString *root) {
  NSError *error = nil;
  LFHostVideoRecorder *recorder = [[LFHostVideoRecorder alloc]
      initWithConfiguration:lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U,
                                      60)
                      error:&error];
  LF_CHECK(recorder != nil, "staging: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "staging: start completion");
  LF_CHECK(sink.startSuccess, "staging: start success");
  const BOOL privateAtStart = lf_partials_are_private(root, "after start");
  lf_feed_frames(recorder, 0U, 60U, 800U, 1U);
  const BOOL privateRecording =
      lf_partials_are_private(root, "while recording");
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "staging: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "staging: finished");
  NSURL *published = lf_only_published_file(root);
  struct stat info = {0};
  LF_CHECK(published != nil &&
               stat(published.path.fileSystemRepresentation, &info) == 0 &&
               (info.st_mode & 0777) == 0600,
           "staging: published file 0600");
  LF_CHECK(privateAtStart, "staging: 0600 after start");
  LF_CHECK(privateRecording, "staging: 0600 while recording");
  return YES;
}

static BOOL lf_test_writer_start_failure(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "startfail: recorder");
  [recorder setWriterStartFailureForTesting:YES];
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "startfail: start completion");
  LF_CHECK(!sink.startSuccess, "startfail: start failed");
  LF_CHECK(sink.startError.code == LFHostVideoRecorderErrorWriterStartFailed,
           "startfail: writer-start error");
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 0.2);
  LF_CHECK(sink.terminalCount == 0U, "startfail: no terminal handler");
  LF_CHECK(!lf_has_partial(root), "startfail: no partial");
  return YES;
}

static BOOL lf_test_finish_failure(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "finishfail: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "finishfail: start");
  lf_feed_frames(recorder, 0U, 10U, 800U, 1U);
  [recorder setFinishFailureForTesting:YES];
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "finishfail: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "finishfail: finished");
  LF_CHECK(sink.terminalCount == 1U, "finishfail: one handler");
  LF_CHECK(sink.terminalReason == LFHostVideoRecordingStopReasonUser,
           "finishfail: requested reason preserved");
  LF_CHECK(sink.terminalURL == nil, "finishfail: nil URL");
  LF_CHECK(sink.terminalError != nil, "finishfail: error non-nil");
  LF_CHECK(!lf_has_partial(root), "finishfail: no partial");
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  LF_CHECK(contents.count == 0U, "finishfail: no published file");
  return YES;
}

/* A failure raised inside the writer's own completion, after the recorder has
   claimed the resolution, still delivers one terminal result and leaves
   nothing behind. */
static BOOL lf_test_writer_completion_failure(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  configuration.finalizeTimeoutSeconds = 2.0;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "completion-failure: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "completion-failure: start");
  lf_feed_frames(recorder, 0U, 10U, 800U, 1U);
  [LFHostVideoWriter setFinishFailureForTesting:YES];
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 10.0),
           "completion-failure: terminal result delivered");
  LF_CHECK(lf_wait_finished(recorder, 10.0), "completion-failure: finished");
  /* Outlive the finalize timeout so a second delivery would be seen. */
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 2.5);
  [LFHostVideoWriter setFinishFailureForTesting:NO];
  LF_CHECK(sink.terminalCount == 1U, "completion-failure: one terminal");
  LF_CHECK(sink.stopCount == 1U, "completion-failure: one stop completion");
  LF_CHECK(sink.terminalURL == nil, "completion-failure: nil URL");
  LF_CHECK([sink.terminalError.domain
               isEqualToString:LFHostVideoWriterErrorDomain] &&
               sink.terminalError.code == LFHostVideoWriterErrorFinishFailed,
           "completion-failure: writer error delivered");
  LF_CHECK(!lf_has_partial(root), "completion-failure: no partial");
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  LF_CHECK(contents.count == 0U, "completion-failure: no published file");
  return YES;
}

/* The exclusive rename fails because another file took the chosen name while
   recording. That file is not the recorder's and must be left untouched. */
static BOOL lf_test_publish_failure(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  configuration.finalizeTimeoutSeconds = 2.0;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "publish-failure: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "publish-failure: start");
  lf_feed_frames(recorder, 0U, 10U, 800U, 1U);

  NSString *staging = nil;
  for (NSString *name in [[NSFileManager defaultManager]
           contentsOfDirectoryAtPath:root
                               error:nil]) {
    if ([name hasSuffix:@".partial"]) {
      staging = name;
    }
  }
  LF_CHECK(staging.length > 9U, "publish-failure: staging file");
  NSString *blocker = [root
      stringByAppendingPathComponent:
          [staging substringWithRange:NSMakeRange(1U, staging.length - 9U)]];
  NSData *blockerBytes = [@"blocker" dataUsingEncoding:NSUTF8StringEncoding];
  LF_CHECK([blockerBytes writeToFile:blocker atomically:NO],
           "publish-failure: blocker");

  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 10.0),
           "publish-failure: terminal result delivered");
  LF_CHECK(lf_wait_finished(recorder, 10.0), "publish-failure: finished");
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 2.5);
  LF_CHECK(sink.terminalCount == 1U, "publish-failure: one terminal");
  LF_CHECK(sink.stopCount == 1U, "publish-failure: one stop completion");
  LF_CHECK(sink.terminalURL == nil, "publish-failure: nil URL");
  LF_CHECK(sink.terminalError.code == LFHostVideoRecorderErrorWriteFailed,
           "publish-failure: write-failed error");
  LF_CHECK(!lf_has_partial(root), "publish-failure: no partial");
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  LF_CHECK(contents.count == 1U, "publish-failure: nothing published");
  LF_CHECK([[NSData dataWithContentsOfFile:blocker] isEqualToData:blockerBytes],
           "publish-failure: other file untouched");
  return YES;
}

typedef NS_ENUM(NSInteger, LFWriterFailurePoint) {
  LFWriterFailureVideoAppend = 0,
  LFWriterFailureAudioAppend = 1,
  LFWriterFailureFinish = 2,
};

/* The writer reports a framework-domain error. A full disk, however deeply it
   is wrapped, must reach the caller as not-enough-space; anything else stays a
   generic failure. */
static BOOL lf_run_writer_error(NSString *root, LFWriterFailurePoint point,
                                NSError *injected, BOOL diskFull) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "writer-error: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "writer-error: start");
  lf_feed_frames(recorder, 0U, 5U, 800U, 1U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.elapsedFrames >= 5U * 800U;
  }, 10.0), "writer-error: recording");

  if (point == LFWriterFailureFinish) {
    [LFHostVideoWriter setFinishErrorForTesting:injected];
    LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 10.0),
             "writer-error: stop");
  } else {
    [LFHostVideoWriter
        setAppendErrorForTesting:injected
                           audio:point == LFWriterFailureAudioAppend];
    lf_append_audio_record(recorder, 5U);
  }
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 10.0), "writer-error: terminal");
  LF_CHECK(lf_wait_finished(recorder, 10.0), "writer-error: finished");
  LF_CHECK(sink.terminalCount == 1U, "writer-error: one terminal");
  LF_CHECK(sink.terminalReason == (point == LFWriterFailureFinish
                                       ? LFHostVideoRecordingStopReasonUser
                                       : LFHostVideoRecordingStopReasonFailure),
           "writer-error: reason");
  LF_CHECK(sink.terminalURL == nil, "writer-error: nil URL");
  const BOOL saysNoSpace =
      [sink.terminalError.domain
          isEqualToString:LFHostVideoRecorderErrorDomain] &&
      sink.terminalError.code == LFHostVideoRecorderErrorNotEnoughSpace;
  if (diskFull) {
    LF_CHECK(saysNoSpace, "writer-error: full disk is not-enough-space");
  } else {
    LF_CHECK(!saysNoSpace && sink.terminalError != nil,
             "writer-error: other errors stay generic");
    /* The app shows its generic text for a write failure and for any error
       outside the recorder's domain. */
    LF_CHECK(point == LFWriterFailureFinish
                 ? [sink.terminalError isEqual:injected]
                 : sink.terminalError.code ==
                       LFHostVideoRecorderErrorWriteFailed,
             "writer-error: generic failure");
  }
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  LF_CHECK(contents.count == 0U, "writer-error: nothing left");
  return YES;
}

static BOOL lf_test_writer_errors(void) {
  NSError *posixFull = [NSError errorWithDomain:NSPOSIXErrorDomain
                                           code:ENOSPC
                                       userInfo:nil];
  NSError *ioError = [NSError errorWithDomain:NSPOSIXErrorDomain
                                         code:EIO
                                     userInfo:nil];
  NSArray<NSError *> *errors = @[
    [NSError errorWithDomain:AVFoundationErrorDomain
                        code:AVErrorDiskFull
                    userInfo:nil],
    [NSError errorWithDomain:NSCocoaErrorDomain
                        code:NSFileWriteOutOfSpaceError
                    userInfo:nil],
    [NSError errorWithDomain:AVFoundationErrorDomain
                        code:AVErrorUnknown
                    userInfo:@{NSUnderlyingErrorKey : posixFull}],
    /* Control: the same wrapping around an I/O error. */
    [NSError errorWithDomain:AVFoundationErrorDomain
                        code:AVErrorUnknown
                    userInfo:@{NSUnderlyingErrorKey : ioError}],
  ];
  const NSUInteger controlRow = errors.count - 1U;
  for (NSUInteger row = 0U; row < errors.count; ++row) {
    for (NSInteger point = LFWriterFailureVideoAppend;
         point <= LFWriterFailureFinish; ++point) {
      NSString *root = lf_create_root();
      LF_CHECK(root != nil, "writer-error: root");
      const BOOL passed =
          lf_run_writer_error(root, (LFWriterFailurePoint)point, errors[row],
                              row != controlRow);
      [[NSFileManager defaultManager] removeItemAtPath:root error:nil];
      if (!passed) {
        (void)fprintf(stderr, "host_video_recorder: error row %lu point %ld\n",
                      (unsigned long)row, (long)point);
        return NO;
      }
    }
  }
  return YES;
}

static BOOL lf_test_timeout_and_late(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "timeout: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "timeout: start");
  lf_feed_frames(recorder, 0U, 10U, 800U, 1U);
  [recorder setFinalizeTimeoutForTesting:YES];
  [recorder setLateFinishDeliveryForTesting:YES];
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "timeout: stop");
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 60.0), "timeout: terminal handler");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "timeout: finished");
  LF_CHECK(sink.terminalCount == 1U, "timeout: one handler");
  LF_CHECK(sink.terminalReason == LFHostVideoRecordingStopReasonUser,
           "timeout: requested reason");
  LF_CHECK(sink.terminalURL == nil, "timeout: nil URL");
  LF_CHECK(sink.terminalError.code == LFHostVideoRecorderErrorFinalizeTimeout,
           "timeout: timeout error");
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 0.3);
  LF_CHECK(sink.terminalCount == 1U, "timeout: late completion ignored");
  LF_CHECK(!lf_has_partial(root), "timeout: no partial");
  return YES;
}

/* The finalize timeout runs from the stop request, even when the video queue is
   still busy. */
static BOOL lf_test_timeout_with_busy_queue(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  configuration.finalizeTimeoutSeconds = 1.0;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "busy-queue: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "busy-queue: start");
  lf_feed_frames(recorder, 0U, 10U, 800U, 1U);
  [recorder setFinalizeDelayForTesting:3.0];
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 2.5),
           "busy-queue: terminal result while the queue is held");
  LF_CHECK(sink.terminalError.code == LFHostVideoRecorderErrorFinalizeTimeout,
           "busy-queue: timeout error");
  /* Let the held finalize resume; it must add nothing. */
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 3.0);
  LF_CHECK(sink.terminalCount == 1U && sink.stopCount == 1U,
           "busy-queue: one delivery");
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  LF_CHECK(contents.count == 0U, "busy-queue: nothing left");
  return YES;
}

/* A stop during a stalled live drain must not wait out the live retry budget
   for every record already taken from the ring. */
static BOOL lf_test_stop_during_stalled_drain(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "stalled-stop: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "stalled-stop: start");
  lf_feed_frames(recorder, 0U, 1U, 800U, 1U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.elapsedFrames >= 800U;
  }, 10.0), "stalled-stop: first record appended");

  [LFHostVideoWriter setAppendDropCountForTesting:1000000U];
  for (NSUInteger frame = 1U; frame <= 6U; ++frame) {
    lf_append_audio_record(recorder, frame);
  }
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 0.3);
  const BOOL delivered =
      lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 9.0);
  [LFHostVideoWriter setAppendDropCountForTesting:0U];
  LF_CHECK(delivered, "stalled-stop: finished inside the finalize timeout");
  LF_CHECK(sink.terminalURL != nil && sink.terminalError == nil,
           "stalled-stop: what was recorded is published");
  LF_CHECK(!lf_has_partial(root), "stalled-stop: no partial");
  return YES;
}

static BOOL lf_test_stop_limit_race(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  configuration.durationLimitSeconds = 0.1;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "race: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  /* Eight queued records cross the 0.1 s bound only after the user's stop has
     been claimed, so both claims are made and the first must win. */
  [recorder setDeferLiveDrainForTesting:YES];
  LF_CHECK(lf_start(recorder, sink, 30.0), "race: start");
  for (NSUInteger frame = 0U; frame < 8U; ++frame) {
    lf_append_audio_record(recorder, frame);
  }
  [recorder stopWithReason:LFHostVideoRecordingStopReasonUser
                completion:^{
                  sink.stopCount += 1U;
                }];
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 60.0), "race: terminal handler");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "race: finished");
  LF_CHECK(sink.terminalCount == 1U, "race: one terminal handler");
  LF_CHECK(sink.stopCount == 1U, "race: one stop completion");
  LF_CHECK(sink.terminalReason == LFHostVideoRecordingStopReasonUser,
           "race: the first claim wins");
  LF_CHECK(recorder.snapshot.elapsedFrames == 8U * 800U,
           "race: the limit was crossed after the claim");
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  NSUInteger mp4Count = 0U;
  for (NSString *name in contents) {
    if ([name.pathExtension isEqualToString:@"mp4"]) {
      ++mp4Count;
    }
  }
  LF_CHECK(mp4Count == 1U, "race: exactly one publication attempt");
  return YES;
}

/* A stop after the recorder has claimed a limit is a no-op: its completion is
   never called and the limit reason stands. */
static BOOL lf_test_stop_after_limit(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  configuration.durationLimitSeconds = 0.1;
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "late-stop: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "late-stop: start");
  lf_feed_frames(recorder, 0U, 30U, 800U, 1U);
  LF_CHECK(lf_wait_until(^BOOL {
    return recorder.snapshot.terminalReason ==
           LFHostVideoRecordingStopReasonDurationLimit;
  }, 30.0), "late-stop: limit claimed");
  [recorder stopWithReason:LFHostVideoRecordingStopReasonUser
                completion:^{
                  sink.stopCount += 1U;
                }];
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 60.0), "late-stop: terminal handler");
  (void)lf_wait_until(^BOOL {
    return NO;
  }, 0.3);
  LF_CHECK(sink.terminalCount == 1U, "late-stop: one terminal handler");
  LF_CHECK(sink.stopCount == 0U, "late-stop: no stop completion");
  LF_CHECK(sink.terminalReason == LFHostVideoRecordingStopReasonDurationLimit,
           "late-stop: limit reason");
  LF_CHECK(lf_only_published_file(root) != nil, "late-stop: one file");
  return YES;
}

static BOOL lf_test_pending_start(NSString *root,
                                  LFHostVideoRecordingStopReason reason,
                                  const char *label) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, label);
  [recorder setStartSetupDelayForTesting:0.5];
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  [recorder startRecordingWithCompletion:^(BOOL success, NSError *startError) {
    sink.startCount += 1U;
    sink.startSuccess = success;
    sink.startError = startError;
  }];
  [recorder stopWithReason:reason
                completion:^{
                  sink.stopCount += 1U;
                }];
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.startCount >= 1U && sink.stopCount >= 1U;
  }, 30.0), label);
  LF_CHECK(!sink.startSuccess, label);
  LF_CHECK(sink.startError != nil, label);
  LF_CHECK(sink.terminalCount == 0U, label);
  LF_CHECK(recorder.snapshot.state != LFHostVideoRecordingStateRecording,
           label);
  LF_CHECK(recorder.snapshot.elapsedFrames == 0U, label);
  LF_CHECK(sink.terminalURL == nil, label);
  LF_CHECK(!lf_has_partial(root), label);
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  LF_CHECK(contents.count == 0U, label);
  return YES;
}

static BOOL lf_test_zero_sample_stop(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "empty: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "empty: start");
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 60.0),
           "empty: stop");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "empty: finished");
  LF_CHECK(sink.terminalCount == 1U, "empty: one handler");
  LF_CHECK(sink.terminalReason == LFHostVideoRecordingStopReasonUser,
           "empty: user reason");
  LF_CHECK(sink.terminalURL == nil, "empty: nil URL");
  LF_CHECK(sink.terminalError != nil, "empty: error non-nil");
  LF_CHECK(!lf_has_partial(root), "empty: no partial");
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  LF_CHECK(contents.count == 0U, "empty: no zero-byte published file");
  return YES;
}

static BOOL lf_test_write_failure(NSString *root, BOOL diskFull,
                                  LFHostVideoRecorderErrorCode expected,
                                  const char *label) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, label);
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), label);
  if (diskFull) {
    [recorder setDiskFullForTesting:YES];
  } else {
    [recorder setWriteFailureForTesting:YES];
  }
  lf_feed_frames(recorder, 0U, 10U, 800U, 1U);
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 60.0), label);
  LF_CHECK(lf_wait_finished(recorder, 60.0), label);
  LF_CHECK(sink.terminalCount == 1U, label);
  LF_CHECK(sink.terminalReason == LFHostVideoRecordingStopReasonFailure, label);
  LF_CHECK(sink.terminalURL == nil, label);
  LF_CHECK(sink.terminalError.code == expected, label);
  LF_CHECK(sink.stopCount == 0U, label);
  LF_CHECK(!lf_has_partial(root), label);
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  LF_CHECK(contents.count == 0U, label);
  return YES;
}

#pragma mark - Terminal-state matrix

/* One table over every way an accepted recording can end. Window close has no
   recorder stop reason of its own: the app drain delivers it as Quit, so the
   Quit row is its headless form and the native close journey is the app-boundary
   proof. A pending start is not an accepted recording, so its row asserts its
   own contract instead of the shared terminal shape. */
typedef NS_ENUM(NSInteger, LFMatrixRowKind) {
  LFMatrixRowStop = 0,
  LFMatrixRowDurationLimit = 1,
  LFMatrixRowSizeLimit = 2,
  LFMatrixRowWriteFailure = 3,
  LFMatrixRowDiskFull = 4,
  LFMatrixRowFinalizeTimeout = 5,
  LFMatrixRowPendingStart = 6,
};

typedef struct {
  const char *label;
  LFMatrixRowKind kind;
  /* The reason passed to stopWithReason; None lets the recorder stop itself. */
  LFHostVideoRecordingStopReason requested;
  NSUInteger frames;
  BOOL expectPublished;
  NSInteger expectedErrorCode;
  LFHostVideoRecordingStopReason expectedReason;
} LFMatrixRow;

static const LFMatrixRow kLFMatrixRows[] = {
    {"user", LFMatrixRowStop, LFHostVideoRecordingStopReasonUser, 10U, YES, 0,
     LFHostVideoRecordingStopReasonUser},
    {"quit-and-window-close", LFMatrixRowStop,
     LFHostVideoRecordingStopReasonQuit, 10U, YES, 0,
     LFHostVideoRecordingStopReasonQuit},
    {"replacement", LFMatrixRowStop,
     LFHostVideoRecordingStopReasonReplacement, 10U, YES, 0,
     LFHostVideoRecordingStopReasonReplacement},
    {"duration-limit", LFMatrixRowDurationLimit,
     LFHostVideoRecordingStopReasonNone, 200U, YES, 0,
     LFHostVideoRecordingStopReasonDurationLimit},
    {"size-limit", LFMatrixRowSizeLimit, LFHostVideoRecordingStopReasonNone,
     300U, YES, 0, LFHostVideoRecordingStopReasonSizeLimit},
    {"write-failed", LFMatrixRowWriteFailure,
     LFHostVideoRecordingStopReasonNone, 10U, NO,
     LFHostVideoRecorderErrorWriteFailed,
     LFHostVideoRecordingStopReasonFailure},
    {"not-enough-space", LFMatrixRowDiskFull,
     LFHostVideoRecordingStopReasonNone, 10U, NO,
     LFHostVideoRecorderErrorNotEnoughSpace,
     LFHostVideoRecordingStopReasonFailure},
    {"finalize-timeout", LFMatrixRowFinalizeTimeout,
     LFHostVideoRecordingStopReasonUser, 10U, NO,
     LFHostVideoRecorderErrorFinalizeTimeout,
     LFHostVideoRecordingStopReasonUser},
    {"pending-start-quit", LFMatrixRowPendingStart,
     LFHostVideoRecordingStopReasonQuit, 0U, NO, 0,
     LFHostVideoRecordingStopReasonQuit},
};

static NSUInteger lf_mp4_count(NSString *root) {
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  NSUInteger count = 0U;
  for (NSString *name in contents) {
    if ([name.pathExtension isEqualToString:@"mp4"]) {
      ++count;
    }
  }
  return count;
}

/* The contract every accepted recording shares, whatever ended it. */
static BOOL lf_assert_terminal_shape(NSString *root, LFRecorderSink *sink,
                                     LFHostVideoRecorder *recorder,
                                     BOOL expectPublished,
                                     NSInteger expectedErrorCode,
                                     LFHostVideoRecordingStopReason
                                         expectedReason,
                                     NSUInteger expectedStopCount) {
  LF_CHECK(recorder.snapshot.state == LFHostVideoRecordingStateFinished,
           "matrix: finished state");
  LF_CHECK(sink.terminalCount == 1U, "matrix: one terminal delivery");
  LF_CHECK(sink.stopCount == expectedStopCount,
           "matrix: stop completion count");
  LF_CHECK(sink.terminalReason == expectedReason, "matrix: terminal reason");
  LF_CHECK(lf_mp4_count(root) == (expectPublished ? 1U : 0U),
           "matrix: destination file count");
  LF_CHECK(!lf_has_partial(root), "matrix: no partial");
  if (expectPublished) {
    LF_CHECK(sink.terminalError == nil, "matrix: published without error");
    LF_CHECK(sink.terminalURL != nil, "matrix: published URL");
    LFMediaInfo media = {0};
    LF_CHECK(lf_read_media(lf_only_published_file(root), 1U, &media),
             "matrix: published file passes the probe");
    return YES;
  }
  LF_CHECK(sink.terminalURL == nil, "matrix: nil URL on failure");
  LF_CHECK(sink.terminalError != nil &&
               sink.terminalError.code == expectedErrorCode,
           "matrix: error code");
  NSArray<NSString *> *contents = [[NSFileManager defaultManager]
      contentsOfDirectoryAtPath:root
                          error:nil];
  LF_CHECK(contents.count == 0U, "matrix: nothing left in the destination");
  return YES;
}

/* The bound each limit row must meet: the duration bound stops within two
   frames of 2.5 s, the size bound within one check interval. */
static BOOL lf_within_bound(NSURL *url, LFMatrixRowKind kind) {
  LFMediaInfo media = {0};
  if (!lf_read_media(url, 1U, &media)) {
    return NO;
  }
  if (kind == LFMatrixRowDurationLimit) {
    return media.frames >= 150U && media.frames <= 152U;
  }
  return media.frames <= 120U;
}

static BOOL lf_run_matrix_row(NSString *root, const LFMatrixRow *row) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  if (row->kind == LFMatrixRowDurationLimit) {
    configuration.durationLimitSeconds = 2.5;
  } else if (row->kind == LFMatrixRowSizeLimit) {
    configuration.sizeLimitBytes = 300000U;
  }
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "matrix: recorder");
  if (row->kind == LFMatrixRowSizeLimit) {
    [recorder setStagingBytesOverrideForTesting:300000];
  }
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "matrix: start completion");
  LF_CHECK(sink.startSuccess, "matrix: start success");

  if (row->kind == LFMatrixRowWriteFailure) {
    [recorder setWriteFailureForTesting:YES];
  } else if (row->kind == LFMatrixRowDiskFull) {
    [recorder setDiskFullForTesting:YES];
  }
  lf_feed_frames(recorder, 0U, row->frames, 800U, 1U);
  if (row->kind == LFMatrixRowFinalizeTimeout) {
    [recorder setFinalizeTimeoutForTesting:YES];
    [recorder setLateFinishDeliveryForTesting:YES];
  }
  if (row->requested != LFHostVideoRecordingStopReasonNone) {
    LF_CHECK(lf_stop(recorder, sink, row->requested, 60.0),
             "matrix: stop completion");
  }
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 90.0), "matrix: terminal handler");
  LF_CHECK(lf_wait_finished(recorder, 90.0), "matrix: finish");
  if (row->kind == LFMatrixRowFinalizeTimeout) {
    /* Give the synthetic late completion time to arrive; the shape check below
       then proves it added no delivery and published nothing. */
    (void)lf_wait_until(^BOOL {
      return NO;
    }, 0.3);
  }
  if (!lf_assert_terminal_shape(root, sink, recorder, row->expectPublished,
                                row->expectedErrorCode, row->expectedReason,
                                row->requested !=
                                        LFHostVideoRecordingStopReasonNone
                                    ? 1U
                                    : 0U)) {
    return NO;
  }
  if (row->kind == LFMatrixRowDurationLimit ||
      row->kind == LFMatrixRowSizeLimit) {
    LF_CHECK(lf_within_bound(sink.terminalURL, row->kind),
             "matrix: artifact within its bound");
  }
  return YES;
}

/* Negative control for the bound assertion: the same feed under the default
   bounds records every frame, so the assertion must reject it. */
static BOOL lf_run_matrix_bound_control(NSString *root,
                                        const LFMatrixRow *row) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
  NSError *error = nil;
  LFHostVideoRecorder *recorder =
      [[LFHostVideoRecorder alloc] initWithConfiguration:configuration
                                                   error:&error];
  LF_CHECK(recorder != nil, "matrix-control: recorder");
  LFRecorderSink *sink = [[LFRecorderSink alloc] init];
  lf_install_observers(recorder, sink);
  LF_CHECK(lf_start(recorder, sink, 30.0), "matrix-control: start");
  lf_feed_frames(recorder, 0U, row->frames, 800U, 1U);
  LF_CHECK(lf_stop(recorder, sink, LFHostVideoRecordingStopReasonUser, 90.0),
           "matrix-control: stop");
  LF_CHECK(lf_wait_finished(recorder, 90.0), "matrix-control: finished");
  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(sink.terminalURL, 1U, &media),
           "matrix-control: probe");
  LF_CHECK(media.frames == row->frames,
           "matrix-control: every fed frame recorded");
  LF_CHECK(!lf_within_bound(sink.terminalURL, row->kind),
           "matrix-control: bound assertion rejects the unbounded file");
  return YES;
}

static BOOL lf_test_terminal_matrix(void) {
  const size_t count = sizeof(kLFMatrixRows) / sizeof(kLFMatrixRows[0]);
  for (size_t index = 0U; index < count; ++index) {
    const LFMatrixRow *row = &kLFMatrixRows[index];
    NSString *root = lf_create_root();
    LF_CHECK(root != nil, "matrix: row root");
    BOOL passed =
        row->kind == LFMatrixRowPendingStart
            ? lf_test_pending_start(root, row->requested,
                                    "matrix: pending-start quit")
            : lf_run_matrix_row(root, row);
    [[NSFileManager defaultManager] removeItemAtPath:root error:nil];
    if (passed && (row->kind == LFMatrixRowDurationLimit ||
                   row->kind == LFMatrixRowSizeLimit)) {
      NSString *controlRoot = lf_create_root();
      LF_CHECK(controlRoot != nil, "matrix-control: root");
      passed = lf_run_matrix_bound_control(controlRoot, row);
      [[NSFileManager defaultManager] removeItemAtPath:controlRoot error:nil];
    }
    if (!passed) {
      (void)fprintf(stderr, "host_video_recorder: matrix row %s\n",
                    row->label);
      return NO;
    }
  }
  return YES;
}

#pragma mark - Main

#define LF_RUN(expression)                                                 \
  do {                                                                     \
    NSString *caseRoot = lf_create_root();                                 \
    if (caseRoot == nil) {                                                 \
      gFailure = "case root: create";                                      \
      return NO;                                                           \
    }                                                                      \
    const BOOL caseResult = (expression);                                  \
    [[NSFileManager defaultManager] removeItemAtPath:caseRoot error:nil];  \
    if (!caseResult) {                                                     \
      return NO;                                                           \
    }                                                                      \
  } while (0)

static BOOL lf_run_all(void) {
  LF_RUN(lf_test_happy_path(caseRoot));
  LF_RUN(lf_test_two_cycles(caseRoot));
  LF_RUN(lf_test_stale_finalize_timer(caseRoot));
  LF_RUN(lf_test_repeated_stop(caseRoot));
  LF_RUN(lf_test_a78(caseRoot));
  LF_RUN(lf_test_dmg_stereo(caseRoot));
  LF_RUN(lf_test_pal(caseRoot));
  LF_RUN(lf_test_nes(caseRoot));
  LF_RUN(lf_test_no_audio(caseRoot));
  LF_RUN(lf_test_zero_sample_skip(caseRoot));
  LF_RUN(lf_test_live_backpressure(caseRoot));
  LF_RUN(lf_test_finalize_backpressure(caseRoot));
  LF_RUN(lf_test_live_audio_backpressure(caseRoot));
  LF_RUN(lf_test_finalize_audio_backpressure(caseRoot));
  LF_RUN(lf_test_middle_audio_drop(caseRoot, LFHostProfileKindA78));
  LF_RUN(lf_test_middle_audio_drop(caseRoot, LFHostProfileKindNES));
  LF_RUN(lf_test_first_audio_drop(caseRoot));
  LF_RUN(lf_test_stale_pts(caseRoot));
  LF_RUN(lf_test_duration_limit(caseRoot));
  LF_RUN(lf_test_size_limit(caseRoot));
  LF_RUN(lf_test_unwritable_destination(caseRoot));
  LF_RUN(lf_test_shared_destination(caseRoot));
  LF_RUN(lf_test_live_partial_survives(caseRoot));
  LF_RUN(lf_test_occupied_staging_preserved(caseRoot));
  LF_RUN(lf_test_writer_start_failure(caseRoot));
  LF_RUN(lf_test_finish_failure(caseRoot));
  LF_RUN(lf_test_writer_completion_failure(caseRoot));
  LF_RUN(lf_test_publish_failure(caseRoot));
  LF_RUN(lf_test_timeout_and_late(caseRoot));
  LF_RUN(lf_test_timeout_with_busy_queue(caseRoot));
  LF_RUN(lf_test_stop_during_stalled_drain(caseRoot));
  LF_RUN(lf_test_stop_limit_race(caseRoot));
  LF_RUN(lf_test_stop_after_limit(caseRoot));
  LF_RUN(lf_test_pending_start(caseRoot, LFHostVideoRecordingStopReasonQuit,
                               "pend-quit: pending start cancelled"));
  LF_RUN(lf_test_pending_start(
      caseRoot, LFHostVideoRecordingStopReasonReplacement,
      "pend-replace: pending start cancelled"));
  LF_RUN(lf_test_zero_sample_stop(caseRoot));
  LF_RUN(lf_test_write_failure(caseRoot, YES,
                               LFHostVideoRecorderErrorNotEnoughSpace,
                               "diskfull: not enough space"));
  LF_RUN(lf_test_write_failure(caseRoot, NO,
                               LFHostVideoRecorderErrorWriteFailed,
                               "writefail: write failed"));
  if (!lf_test_writer_errors()) {
    return NO;
  }
  if (!lf_test_terminal_matrix()) {
    return NO;
  }
  return YES;
}

static BOOL lf_run_staging_private(void) {
  LF_RUN(lf_test_staging_private(caseRoot));
  return YES;
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    /* Registered as its own CTest so the file-mode requirement reports apart
       from the lifecycle cases. */
    if (argc == 2 && strcmp(argv[1], "--staging-private") == 0) {
      if (!lf_run_staging_private()) {
        (void)fprintf(stderr, "host_video_recorder: %s failed\n",
                      gFailure != NULL ? gFailure : "unknown");
        return 1;
      }
      (void)fprintf(stdout,
                    "host_video_recorder: staging-private=pass result=pass\n");
      return 0;
    }
    if (!lf_run_all()) {
      (void)fprintf(stderr, "host_video_recorder: %s failed\n",
                    gFailure != NULL ? gFailure : "unknown");
      return 1;
    }
    (void)fprintf(stdout,
                  "host_video_recorder: happy=pass two-cycles=pass stale-timer=pass "
                  "repeat-stop=pass a78=pass dmg=pass pal=pass nes=pass "
                  "no-audio=pass zero-sample=pass "
                  "live-backpressure=pass finalize-backpressure=pass "
                  "live-audio-backpressure=pass "
                  "finalize-audio-backpressure=pass middle-audio-drop=pass "
                  "first-audio-drop=pass "
                  "stale-pts=pass "
                  "duration=pass size=pass "
                  "destination=pass shared-destination=pass "
                  "start-failure=pass finish-failure=pass "
                  "completion-failure=pass publish-failure=pass "
                  "timeout=pass busy-queue=pass stalled-stop=pass race=pass late-stop=pass "
                  "pending-quit=pass "
                  "pending-replacement=pass empty=pass disk-full=pass "
                  "write-failure=pass writer-errors=pass off-main=pass "
                  "terminal-matrix=pass "
                  "result=pass\n");
  }
  return 0;
}
