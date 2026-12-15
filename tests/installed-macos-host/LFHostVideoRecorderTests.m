/* SPDX-License-Identifier: MIT */
#import "LFDisplayAdapter.h"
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

static const NSUInteger kWidth = 320U;
static const NSUInteger kHeight = 242U;

static const uint8_t kBars[6][3] = {
    {255, 0, 0}, {0, 255, 0}, {0, 0, 255},
    {255, 255, 0}, {0, 255, 255}, {255, 0, 255},
};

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

static LFDisplaySurface *lf_surface(NSUInteger frame) {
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

static NSData *lf_pcm(NSUInteger frame, NSUInteger framesPerFrame,
                      NSUInteger channels) {
  const NSUInteger globalStart = frame * framesPerFrame;
  NSMutableData *pcm = [NSMutableData
      dataWithLength:framesPerFrame * channels * sizeof(int16_t)];
  int16_t *samples = pcm.mutableBytes;
  for (NSUInteger index = 0U; index < framesPerFrame; ++index) {
    const double seconds =
        (double)(globalStart + index) / 48000.0;
    const double value =
        sin(2.0 * 3.14159265358979323846 * 440.0 * seconds) * 12000.0;
    samples[index * channels] = (int16_t)value;
    for (NSUInteger channel = 1U; channel < channels; ++channel) {
      samples[index * channels + channel] = 0;
    }
  }
  return pcm;
}

static LFHostFrame *lf_frame(NSUInteger frame, NSUInteger producedSamples) {
  return [[LFHostFrame alloc]
      initWithGeneration:(uint64_t)(frame + 1U)
                sequence:(uint64_t)(frame + 1U)
     audioProducedSamples:producedSamples
               rawIndices:[NSData data]
            displaySurface:lf_surface(frame)];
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

static BOOL lf_read_media(NSURL *url, NSUInteger expectedChannels,
                          LFMediaInfo *info) {
  *info = (LFMediaInfo){0};
  NSError *error = nil;
  AVURLAsset *asset = [AVURLAsset
      URLAssetWithURL:url
              options:@{AVURLAssetPreferPreciseDurationAndTimingKey : @YES}];
  if (asset == nil) {
    return NO;
  }
  NSArray<AVAssetTrack *> *videoTracks =
      [asset tracksWithMediaType:AVMediaTypeVideo];
  NSArray<AVAssetTrack *> *audioTracks =
      [asset tracksWithMediaType:AVMediaTypeAudio];
  info->videoTracks = videoTracks.count;
  info->audioTracks = audioTracks.count;
  if (videoTracks.count == 0U) {
    return NO;
  }
  AVAssetTrack *videoTrack = videoTracks.firstObject;
  info->videoDuration = CMTimeGetSeconds(videoTrack.timeRange.duration);
  if (audioTracks.count > 0U) {
    info->audioDuration =
        CMTimeGetSeconds(audioTracks.firstObject.timeRange.duration);
  }

  AVAssetReader *reader = [[AVAssetReader alloc] initWithAsset:asset
                                                        error:&error];
  if (reader == nil) {
    return NO;
  }

  AVAssetReaderTrackOutput *videoOutput = [[AVAssetReaderTrackOutput alloc]
      initWithTrack:videoTrack
      outputSettings:@{
        (id)kCVPixelBufferPixelFormatTypeKey :
            @(kCVPixelFormatType_32BGRA)
      }];
  videoOutput.alwaysCopiesSampleData = NO;
  if (![reader canAddOutput:videoOutput]) {
    return NO;
  }
  [reader addOutput:videoOutput];

  AVAssetReaderTrackOutput *audioOutput = nil;
  if (audioTracks.count > 0U && expectedChannels > 0U) {
    audioOutput = [[AVAssetReaderTrackOutput alloc]
        initWithTrack:audioTracks.firstObject
        outputSettings:@{
          AVFormatIDKey : @(kAudioFormatLinearPCM),
          AVLinearPCMBitDepthKey : @(16),
          AVLinearPCMIsFloatKey : @NO,
          AVLinearPCMIsBigEndianKey : @NO,
          AVLinearPCMIsNonInterleaved : @NO,
          AVSampleRateKey : @(48000),
          AVNumberOfChannelsKey : @(expectedChannels),
        }];
    audioOutput.alwaysCopiesSampleData = NO;
    if (![reader canAddOutput:audioOutput]) {
      return NO;
    }
    [reader addOutput:audioOutput];
  }

  if (![reader startReading]) {
    return NO;
  }

  info->firstVideoPTS = NAN;
  info->lastVideoPTS = NAN;
  while (YES) {
    CMSampleBufferRef sample = [videoOutput copyNextSampleBuffer];
    if (sample == NULL) {
      break;
    }
    const double seconds =
        CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample));
    if (info->frames == 0U) {
      info->firstVideoPTS = seconds;
    }
    info->lastVideoPTS = seconds;
    info->frames += 1U;
    CFRelease(sample);
  }
  if (reader.status == AVAssetReaderStatusFailed) {
    return NO;
  }

  if (audioOutput != nil) {
    info->firstAudioPTS = NAN;
    while (YES) {
      CMSampleBufferRef sample = [audioOutput copyNextSampleBuffer];
      if (sample == NULL) {
        break;
      }
      if (info->samples == 0U) {
        info->firstAudioPTS =
            CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample));
      }
      info->samples += (NSUInteger)CMSampleBufferGetNumSamples(sample);
      CFRelease(sample);
    }
    if (reader.status == AVAssetReaderStatusFailed) {
      return NO;
    }
    CMFormatDescriptionRef format = (__bridge CMFormatDescriptionRef)
        audioTracks.firstObject.formatDescriptions.firstObject;
    const AudioStreamBasicDescription *asbd =
        format != NULL
            ? CMAudioFormatDescriptionGetStreamBasicDescription(format)
            : NULL;
    info->audioChannels = asbd != NULL ? asbd->mChannelsPerFrame : 0U;
  }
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
   one packet is counted as dropped, the timeline still advances, and one file
   is published without that packet. */
static BOOL lf_test_finalize_audio_backpressure(NSString *root) {
  LFHostVideoRecorderConfiguration *configuration =
      lf_config(root, 1U, LFHostProfileKindA78, 60U, 1U, 60);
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
  [LFHostVideoWriter setAudioAppendDropCountForTesting:700U];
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
  LFMediaInfo media = {0};
  LF_CHECK(lf_read_media(sink.terminalURL, 1U, &media),
           "finalize-audio-backpressure: probe");
  LF_CHECK(media.frames == 2U, "finalize-audio-backpressure: two frames");
  LF_CHECK(media.samples == 800U,
           "finalize-audio-backpressure: one packet short");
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
  LF_CHECK(lf_start(recorder, sink, 30.0), "race: start");
  lf_feed_frames(recorder, 0U, 30U, 800U, 1U);
  [recorder stopWithReason:LFHostVideoRecordingStopReasonUser
                completion:^{
                  sink.stopCount += 1U;
                }];
  LF_CHECK(lf_wait_until(^BOOL {
    return sink.terminalCount >= 1U;
  }, 60.0), "race: terminal handler");
  LF_CHECK(lf_wait_finished(recorder, 60.0), "race: finished");
  LF_CHECK(sink.terminalCount == 1U, "race: one terminal handler");
  LF_CHECK(sink.stopCount <= 1U, "race: at most one stop completion");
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
  LF_RUN(lf_test_first_audio_drop(caseRoot));
  LF_RUN(lf_test_stale_pts(caseRoot));
  LF_RUN(lf_test_duration_limit(caseRoot));
  LF_RUN(lf_test_size_limit(caseRoot));
  LF_RUN(lf_test_unwritable_destination(caseRoot));
  LF_RUN(lf_test_writer_start_failure(caseRoot));
  LF_RUN(lf_test_finish_failure(caseRoot));
  LF_RUN(lf_test_timeout_and_late(caseRoot));
  LF_RUN(lf_test_stop_limit_race(caseRoot));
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
  return YES;
}

int main(void) {
  @autoreleasepool {
    if (!lf_run_all()) {
      (void)fprintf(stderr, "host_video_recorder: %s failed\n",
                    gFailure != NULL ? gFailure : "unknown");
      return 1;
    }
    (void)fprintf(stdout,
                  "host_video_recorder: happy=pass two-cycles=pass "
                  "repeat-stop=pass a78=pass dmg=pass pal=pass nes=pass "
                  "no-audio=pass zero-sample=pass "
                  "live-backpressure=pass finalize-backpressure=pass "
                  "live-audio-backpressure=pass "
                  "finalize-audio-backpressure=pass first-audio-drop=pass "
                  "stale-pts=pass "
                  "duration=pass size=pass "
                  "destination=pass start-failure=pass finish-failure=pass "
                  "timeout=pass race=pass pending-quit=pass "
                  "pending-replacement=pass empty=pass disk-full=pass "
                  "write-failure=pass off-main=pass result=pass\n");
  }
  return 0;
}
