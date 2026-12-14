/* SPDX-License-Identifier: MIT */
/*
 * Test-only independent decoder for a published MP4. It never opens a
 * `.partial` staging path and prints only a basename, never a directory.
 */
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

static NSString *lf_basename(NSString *path) {
  return path.lastPathComponent.length > 0U ? path.lastPathComponent : @"";
}

static BOOL lf_probe_file(NSString *path, BOOL emitLine) {
  if ([path.pathExtension caseInsensitiveCompare:@"partial"] ==
      NSOrderedSame) {
    (void)fprintf(stderr, "video_media_probe: refusing a .partial path\n");
    return NO;
  }
  if (access(path.fileSystemRepresentation, R_OK) != 0) {
    (void)fprintf(stderr, "video_media_probe: unreadable file\n");
    return NO;
  }

  NSError *error = nil;
  AVURLAsset *asset = [AVURLAsset
      URLAssetWithURL:[NSURL fileURLWithPath:path isDirectory:NO]
              options:@{AVURLAssetPreferPreciseDurationAndTimingKey : @YES}];
  NSArray<AVAssetTrack *> *videoTracks =
      asset != nil ? [asset tracksWithMediaType:AVMediaTypeVideo] : nil;
  NSArray<AVAssetTrack *> *audioTracks =
      asset != nil ? [asset tracksWithMediaType:AVMediaTypeAudio] : nil;
  if (videoTracks.count == 0U) {
    (void)fprintf(stderr, "video_media_probe: no video track\n");
    return NO;
  }

  AVAssetReader *reader = [[AVAssetReader alloc] initWithAsset:asset
                                                        error:&error];
  if (reader == nil) {
    (void)fprintf(stderr, "video_media_probe: reader unavailable\n");
    return NO;
  }

  NSUInteger channels = 0U;
  if (audioTracks.count > 0U) {
    CMFormatDescriptionRef format = (__bridge CMFormatDescriptionRef)
        audioTracks.firstObject.formatDescriptions.firstObject;
    const AudioStreamBasicDescription *asbd =
        format != NULL
            ? CMAudioFormatDescriptionGetStreamBasicDescription(format)
            : NULL;
    channels = asbd != NULL ? asbd->mChannelsPerFrame : 1U;
  }
  if (channels == 0U) {
    channels = 1U;
  }

  AVAssetReaderTrackOutput *videoOutput = [[AVAssetReaderTrackOutput alloc]
      initWithTrack:videoTracks.firstObject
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
  if (audioTracks.count > 0U) {
    audioOutput = [[AVAssetReaderTrackOutput alloc]
        initWithTrack:audioTracks.firstObject
        outputSettings:@{
          AVFormatIDKey : @(kAudioFormatLinearPCM),
          AVLinearPCMBitDepthKey : @(16),
          AVLinearPCMIsFloatKey : @NO,
          AVLinearPCMIsBigEndianKey : @NO,
          AVLinearPCMIsNonInterleaved : @NO,
          AVSampleRateKey : @(48000),
          AVNumberOfChannelsKey : @(channels),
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

  NSUInteger frames = 0U;
  while (YES) {
    CMSampleBufferRef sample = [videoOutput copyNextSampleBuffer];
    if (sample == NULL) {
      break;
    }
    frames += 1U;
    CFRelease(sample);
  }

  NSUInteger samples = 0U;
  int peakLeft = 0;
  int peakRight = 0;
  if (audioOutput != nil) {
    while (YES) {
      CMSampleBufferRef sample = [audioOutput copyNextSampleBuffer];
      if (sample == NULL) {
        break;
      }
      CMBlockBufferRef block = CMSampleBufferGetDataBuffer(sample);
      const size_t length = block != NULL ? CMBlockBufferGetDataLength(block) : 0U;
      if (block != NULL && length > 0U) {
        char *bytes = NULL;
        if (CMBlockBufferGetDataPointer(block, 0U, NULL, NULL, &bytes) ==
                noErr &&
            bytes != NULL) {
          const int16_t *pcm = (const int16_t *)bytes;
          const size_t scalarCount = length / sizeof(int16_t);
          for (size_t index = 0U; index < scalarCount; ++index) {
            const int value = (int)pcm[index];
            const int magnitude = value < 0 ? -value : value;
            const NSUInteger channel = index % channels;
            if (channel == 0U) {
              if (magnitude > peakLeft) {
                peakLeft = magnitude;
              }
            } else if (channel == 1U) {
              if (magnitude > peakRight) {
                peakRight = magnitude;
              }
            }
          }
        }
      }
      samples += (NSUInteger)CMSampleBufferGetNumSamples(sample);
      CFRelease(sample);
    }
  }

  const double videoDuration =
      CMTimeGetSeconds(videoTracks.firstObject.timeRange.duration);
  const double audioDuration = audioTracks.count > 0U
      ? CMTimeGetSeconds(audioTracks.firstObject.timeRange.duration)
      : 0.0;
  const double parityMs = fabs(videoDuration - audioDuration) * 1000.0;

  CMFormatDescriptionRef videoFormat = (__bridge CMFormatDescriptionRef)
      videoTracks.firstObject.formatDescriptions.firstObject;
  CFTypeRef primaries =
      videoFormat != NULL
          ? CMFormatDescriptionGetExtension(
                videoFormat, kCMFormatDescriptionExtension_ColorPrimaries)
          : NULL;
  const BOOL tagsBT709 =
      primaries != NULL &&
      CFEqual(primaries,
              (__bridge CFTypeRef)AVVideoColorPrimaries_ITU_R_709_2);
  NSString *primariesTag =
      tagsBT709 ? AVVideoColorPrimaries_ITU_R_709_2 : @"none";

  if (frames == 0U || !tagsBT709) {
    (void)fprintf(stderr,
                  "video_media_probe: frames=%lu tags=%s result=fail\n",
                  (unsigned long)frames, primariesTag.UTF8String);
    return NO;
  }

  if (emitLine) {
    (void)fprintf(stdout,
                  "video_media_probe: file=%s video_tracks=%lu "
                  "audio_tracks=%lu frames=%lu samples=%lu channels=%lu "
                  "peak_l=%d peak_r=%d parity_ms=%ld primaries=%s "
                  "result=pass\n",
                  lf_basename(path).UTF8String,
                  (unsigned long)videoTracks.count,
                  (unsigned long)audioTracks.count, (unsigned long)frames,
                  (unsigned long)samples, (unsigned long)channels, peakLeft,
                  peakRight, (long)llround(parityMs),
                  primariesTag.UTF8String);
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
  const BOOL probed = wrote && lf_probe_file(finalPath, YES);
  [[NSFileManager defaultManager] removeItemAtPath:root error:nil];
  return probed;
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    if (argc == 3 && strcmp(argv[1], "--probe") == 0) {
      return lf_probe_file([NSString stringWithUTF8String:argv[2]], YES) ? 0
                                                                        : 1;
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
                  "usage: video_media_probe --probe <published.mp4> | "
                  "--self-test\n");
    return 2;
  }
}
