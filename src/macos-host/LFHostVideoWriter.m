/* SPDX-License-Identifier: MIT */
/*
 * Licensing: AGENTS.md states Apache-2.0 is the planned default for new
 * original code. The maintainer has accepted MIT for this phase's new host
 * sources to match the existing MIT-licensed src/macos-host tree, so this
 * module stays consistent with its directory and links under one license.
 * This is an accepted, directory-scoped maintainer deviation, not a proposal.
 * Revisit only if the host tree is relicensed to Apache-2.0.
 */
#import "LFHostVideoWriter.h"

#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <sys/stat.h>
#include <unistd.h>

NSString *const LFHostVideoWriterErrorDomain = @"LFHostVideoWriterErrorDomain";

static const NSUInteger kLFHostVideoWriterMaximumDimension = 1024U;
static const int32_t kLFHostVideoWriterSampleRate = 48000;

static void *kLFHostVideoWriterQueueKey = &kLFHostVideoWriterQueueKey;

#if defined(LF_MACOS_HOST_TESTING)
static volatile int gLFHostVideoWriterAppendFailure = 0;
static volatile int gLFHostVideoWriterAppendDropCount = 0;
static volatile int gLFHostVideoWriterAudioAppendDropCount = 0;
static volatile int gLFHostVideoWriterFinishFailure = 0;
static volatile int gLFHostVideoWriterFinishTimeout = 0;
static volatile int gLFHostVideoWriterOmitColorProperties = 0;
static volatile int32_t gLFHostVideoWriterSampleRate = 48000;
static void (^gLFHostVideoWriterWorkObserver)(BOOL isMainThread) = nil;
/* One-shot framework errors, guarded by the writer class lock. */
static NSError *gLFHostVideoWriterVideoAppendError = nil;
static NSError *gLFHostVideoWriterAudioAppendError = nil;
static NSError *gLFHostVideoWriterFinishError = nil;

static NSError *lf_video_writer_take_error(NSError *__strong *slot) {
  @synchronized([LFHostVideoWriter class]) {
    NSError *error = *slot;
    *slot = nil;
    return error;
  }
}
#endif

static NSError *lf_video_writer_error(LFHostVideoWriterErrorCode code,
                                      NSString *description) {
  return [NSError errorWithDomain:LFHostVideoWriterErrorDomain
                             code:code
                         userInfo:@{NSLocalizedDescriptionKey : description}];
}

static NSString *lf_video_writer_description_for_code(
    LFHostVideoWriterErrorCode code) {
  switch (code) {
    case LFHostVideoWriterErrorInvalidDimensions:
      return @"The display dimensions or audio channels are invalid.";
    case LFHostVideoWriterErrorStagingOccupied:
      return @"The recording staging file already exists.";
    case LFHostVideoWriterErrorAppendFailed:
      return @"The recording could not encode a frame.";
    case LFHostVideoWriterErrorFinishFailed:
    default:
      return @"The recording could not be finalized.";
  }
}

static BOOL lf_video_writer_surface_is_valid(LFDisplaySurface *surface,
                                             NSUInteger width,
                                             NSUInteger height) {
  if (surface == nil || surface.width != width ||
      surface.height != height || width == 0U || height == 0U ||
      width > kLFHostVideoWriterMaximumDimension ||
      height > kLFHostVideoWriterMaximumDimension ||
      width > NSUIntegerMax / LFDisplayBytesPerPixel) {
    return NO;
  }
  const NSUInteger rowBytes = width * LFDisplayBytesPerPixel;
  if (surface.bytesPerRow != rowBytes ||
      height > NSUIntegerMax / rowBytes ||
      surface.rgbaBytes.length != surface.bytesPerRow * height) {
    return NO;
  }
  return YES;
}

static BOOL lf_video_writer_parent_is_usable(NSString *parentPath) {
  if (parentPath.length == 0U) {
    return NO;
  }
  struct stat info = {0};
  if (lstat(parentPath.fileSystemRepresentation, &info) != 0) {
    return NO;
  }
  if (!S_ISDIR(info.st_mode) || S_ISLNK(info.st_mode)) {
    return NO;
  }
  return access(parentPath.fileSystemRepresentation, W_OK | X_OK) == 0;
}

/* An AVAssetWriter refuses a URL whose file already exists. Remove only an
   exact regular staging file owned by this user; never a symlink. */
/* Zero when nothing is at the path. Whatever is there may be another owner's
   live recording, so it is reported and left alone. */
static LFHostVideoWriterErrorCode lf_video_writer_staging_path_code(
    NSString *stagingPath) {
  struct stat info = {0};
  if (lstat(stagingPath.fileSystemRepresentation, &info) == 0) {
    return LFHostVideoWriterErrorStagingOccupied;
  }
  return errno == ENOENT ? (LFHostVideoWriterErrorCode)0
                         : LFHostVideoWriterErrorWriterCreationFailed;
}

@implementation LFHostVideoWriter {
  dispatch_queue_t _queue;
  AVAssetWriter *_writer;
  AVAssetWriterInput *_videoInput;
  AVAssetWriterInput *_audioInput;
  AVAssetWriterInputPixelBufferAdaptor *_adaptor;
  CVPixelBufferPoolRef _pixelBufferPool;
  CMAudioFormatDescriptionRef _audioFormat;
  NSError *_error;
  NSUInteger _width;
  NSUInteger _height;
  NSUInteger _channelCount;
  int32_t _sampleRate;
  BOOL _started;
  BOOL _finishing;
}

- (nullable instancetype)initWithStagingURL:(NSURL *)stagingURL
                                      width:(NSUInteger)width
                                     height:(NSUInteger)height
                               channelCount:(NSUInteger)channelCount
                                 nominalFPS:(NSInteger)nominalFPS
                                      error:(NSError *_Nullable *_Nullable)error {
  self = [super init];
  if (self == nil) {
    return nil;
  }

  dispatch_queue_attr_t attributes = dispatch_queue_attr_make_with_qos_class(
      DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0);
  _queue = dispatch_queue_create("org.libfuturo.host.video.writer", attributes);
  dispatch_queue_set_specific(_queue, kLFHostVideoWriterQueueKey,
                              kLFHostVideoWriterQueueKey, NULL);

  LFHostVideoWriterErrorCode code = LFHostVideoWriterErrorWriterCreationFailed;
  if (stagingURL == nil || !stagingURL.isFileURL ||
      stagingURL.path.length == 0U ||
      (channelCount != 0U && channelCount != 1U && channelCount != 2U)) {
    code = LFHostVideoWriterErrorWriterCreationFailed;
  } else if (width == 0U || height == 0U || (width % 2U) != 0U ||
             (height % 2U) != 0U ||
             width > kLFHostVideoWriterMaximumDimension ||
             height > kLFHostVideoWriterMaximumDimension) {
    code = LFHostVideoWriterErrorInvalidDimensions;
  } else if (!lf_video_writer_parent_is_usable(
                 stagingURL.path.stringByDeletingLastPathComponent)) {
    code = LFHostVideoWriterErrorWriterCreationFailed;
  } else {
    code = lf_video_writer_staging_path_code(stagingURL.path);
  }
  if (code != (LFHostVideoWriterErrorCode)0) {
    if (error != NULL) {
      *error = lf_video_writer_error(
          code, lf_video_writer_description_for_code(code));
    }
    return nil;
  }

  NSError *writerError = nil;
  _writer = [[AVAssetWriter alloc] initWithURL:stagingURL
                                      fileType:AVFileTypeMPEG4
                                         error:&writerError];
  if (_writer == nil) {
    if (error != NULL) {
      *error = lf_video_writer_error(
          LFHostVideoWriterErrorWriterCreationFailed,
          lf_video_writer_description_for_code(
              LFHostVideoWriterErrorWriterCreationFailed));
    }
    return nil;
  }

  _width = width;
  _height = height;
  _channelCount = channelCount;
  _sampleRate = kLFHostVideoWriterSampleRate;
#if defined(LF_MACOS_HOST_TESTING)
  _sampleRate =
      __atomic_load_n(&gLFHostVideoWriterSampleRate, __ATOMIC_RELAXED);
#endif

  NSMutableDictionary *compression = [@{
    AVVideoAverageBitRateKey : @(2000000),
    AVVideoMaxKeyFrameIntervalKey : @(60),
    AVVideoProfileLevelKey : AVVideoProfileLevelH264HighAutoLevel,
    AVVideoExpectedSourceFrameRateKey : @(nominalFPS),
  } mutableCopy];

  NSMutableDictionary *videoSettings = [@{
    AVVideoCodecKey : AVVideoCodecTypeH264,
    AVVideoWidthKey : @(width),
    AVVideoHeightKey : @(height),
    AVVideoCompressionPropertiesKey : compression,
  } mutableCopy];

  BOOL omitColorProperties = NO;
#if defined(LF_MACOS_HOST_TESTING)
  omitColorProperties =
      __atomic_load_n(&gLFHostVideoWriterOmitColorProperties,
                      __ATOMIC_RELAXED) != 0;
#endif
  if (!omitColorProperties) {
    videoSettings[AVVideoColorPropertiesKey] = @{
      AVVideoColorPrimariesKey : AVVideoColorPrimaries_ITU_R_709_2,
      AVVideoTransferFunctionKey : AVVideoTransferFunction_ITU_R_709_2,
      AVVideoYCbCrMatrixKey : AVVideoYCbCrMatrix_ITU_R_709_2,
    };
  }

  _videoInput = [[AVAssetWriterInput alloc]
      initWithMediaType:AVMediaTypeVideo
         outputSettings:videoSettings];
  _videoInput.expectsMediaDataInRealTime = YES;

  _adaptor = [[AVAssetWriterInputPixelBufferAdaptor alloc]
      initWithAssetWriterInput:_videoInput
      sourcePixelBufferAttributes:@{
        (id)kCVPixelBufferPixelFormatTypeKey :
            @(kCVPixelFormatType_32BGRA),
        (id)kCVPixelBufferWidthKey : @(width),
        (id)kCVPixelBufferHeightKey : @(height),
        (id)kCVPixelBufferIOSurfacePropertiesKey : @{},
      }];

  if (![_writer canAddInput:_videoInput]) {
    if (error != NULL) {
      *error = lf_video_writer_error(
          LFHostVideoWriterErrorWriterCreationFailed,
          lf_video_writer_description_for_code(
              LFHostVideoWriterErrorWriterCreationFailed));
    }
    return nil;
  }
  [_writer addInput:_videoInput];

  if (channelCount > 0U) {
    NSDictionary *audioSettings = @{
      AVFormatIDKey : @(kAudioFormatMPEG4AAC),
      AVSampleRateKey : @(_sampleRate),
      AVNumberOfChannelsKey : @(channelCount),
      AVEncoderBitRateKey : @(channelCount == 1U ? 96000 : 160000),
    };
    _audioInput = [[AVAssetWriterInput alloc]
        initWithMediaType:AVMediaTypeAudio
           outputSettings:audioSettings];
    _audioInput.expectsMediaDataInRealTime = YES;
    if (![_writer canAddInput:_audioInput]) {
      if (error != NULL) {
        *error = lf_video_writer_error(
            LFHostVideoWriterErrorWriterCreationFailed,
            lf_video_writer_description_for_code(
                LFHostVideoWriterErrorWriterCreationFailed));
      }
      return nil;
    }
    [_writer addInput:_audioInput];

    AudioStreamBasicDescription asbd = {0};
    asbd.mSampleRate = (Float64)_sampleRate;
    asbd.mFormatID = kAudioFormatLinearPCM;
    asbd.mFormatFlags =
        kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked;
    asbd.mBytesPerPacket = (UInt32)(sizeof(int16_t) * channelCount);
    asbd.mFramesPerPacket = 1;
    asbd.mBytesPerFrame = (UInt32)(sizeof(int16_t) * channelCount);
    asbd.mChannelsPerFrame = (UInt32)channelCount;
    asbd.mBitsPerChannel = 16;
    if (CMAudioFormatDescriptionCreate(kCFAllocatorDefault, &asbd, 0, NULL, 0,
                                       NULL, NULL, &_audioFormat) != noErr ||
        _audioFormat == NULL) {
      if (error != NULL) {
        *error = lf_video_writer_error(
            LFHostVideoWriterErrorWriterCreationFailed,
            lf_video_writer_description_for_code(
                LFHostVideoWriterErrorWriterCreationFailed));
      }
      return nil;
    }
  }

  if (![_writer startWriting]) {
    /* A file that appeared since the check above is not this writer's. */
    if ([_writer.error.domain isEqualToString:AVFoundationErrorDomain] &&
        _writer.error.code == AVErrorFileAlreadyExists) {
      if (error != NULL) {
        *error = lf_video_writer_error(
            LFHostVideoWriterErrorStagingOccupied,
            lf_video_writer_description_for_code(
                LFHostVideoWriterErrorStagingOccupied));
      }
      return nil;
    }
    if (error != NULL) {
      *error = writerError != nil
          ? writerError
          : lf_video_writer_error(LFHostVideoWriterErrorWriterCreationFailed,
                                  lf_video_writer_description_for_code(
                                      LFHostVideoWriterErrorWriterCreationFailed));
    }
    return nil;
  }
  [_writer startSessionAtSourceTime:kCMTimeZero];

  _pixelBufferPool = _adaptor.pixelBufferPool;
  if (_pixelBufferPool != NULL) {
    CVPixelBufferPoolRetain(_pixelBufferPool);
  }
  _started = YES;
  return self;
}

- (void)dealloc {
  if (_pixelBufferPool != NULL) {
    CVPixelBufferPoolRelease(_pixelBufferPool);
    _pixelBufferPool = NULL;
  }
  if (_audioFormat != NULL) {
    CFRelease(_audioFormat);
    _audioFormat = NULL;
  }
}

/* Runs block on the writer's serial queue, or inline when already on it. */
- (void)lf_performSync:(dispatch_block_t)block {
  if (dispatch_get_specific(kLFHostVideoWriterQueueKey) ==
      kLFHostVideoWriterQueueKey) {
    block();
    return;
  }
  dispatch_sync(_queue, block);
}

- (BOOL)appendSurface:(LFDisplaySurface *)surface
     presentationTime:(CMTime)presentationTime
              dropped:(BOOL *_Nullable)dropped {
  __block BOOL appended = NO;
  __block BOOL wasDropped = NO;
  [self lf_performSync:^{
    appended = [self lf_appendSurfaceLocked:surface
                           presentationTime:presentationTime
                                    dropped:&wasDropped];
  }];
  if (dropped != NULL) {
    *dropped = wasDropped;
  }
  return appended;
}

- (BOOL)lf_appendSurfaceLocked:(LFDisplaySurface *)surface
              presentationTime:(CMTime)presentationTime
                       dropped:(BOOL *)dropped {
  if (dropped != NULL) {
    *dropped = NO;
  }
  if (!_started || _finishing || _writer.status != AVAssetWriterStatusWriting) {
    /* A dead encoder must report a hard failure, not "busy": dropped=YES makes
       the caller retry for seconds against a writer that can never recover. */
    if (_writer.status == AVAssetWriterStatusFailed) {
      if (_error == nil) {
        _error = _writer.error != nil
            ? _writer.error
            : lf_video_writer_error(
                  LFHostVideoWriterErrorAppendFailed,
                  lf_video_writer_description_for_code(
                      LFHostVideoWriterErrorAppendFailed));
      }
      return NO;
    }
    if (dropped != NULL) {
      *dropped = YES;
    }
    return NO;
  }
  if (!lf_video_writer_surface_is_valid(surface, _width, _height)) {
    if (_error == nil) {
      _error = lf_video_writer_error(
          LFHostVideoWriterErrorInvalidDimensions,
          lf_video_writer_description_for_code(
              LFHostVideoWriterErrorInvalidDimensions));
    }
    return NO;
  }

  BOOL forceDrop = NO;
#if defined(LF_MACOS_HOST_TESTING)
  NSError *injected =
      lf_video_writer_take_error(&gLFHostVideoWriterVideoAppendError);
  if (injected != nil) {
    _error = injected;
    return NO;
  }
  forceDrop =
      __atomic_exchange_n(&gLFHostVideoWriterAppendFailure, 0,
                          __ATOMIC_RELAXED) != 0;
  if (!forceDrop) {
    int remaining =
        __atomic_load_n(&gLFHostVideoWriterAppendDropCount, __ATOMIC_RELAXED);
    while (remaining > 0) {
      if (__atomic_compare_exchange_n(&gLFHostVideoWriterAppendDropCount,
                                      &remaining, remaining - 1, 0,
                                      __ATOMIC_RELAXED, __ATOMIC_RELAXED)) {
        forceDrop = YES;
        break;
      }
    }
  }
  void (^observer)(BOOL) = gLFHostVideoWriterWorkObserver;
  if (observer != nil) {
    observer([NSThread isMainThread]);
  }
#endif

  if (forceDrop || _pixelBufferPool == NULL ||
      !_videoInput.isReadyForMoreMediaData) {
    if (dropped != NULL) {
      *dropped = YES;
    }
    return NO;
  }

  CVPixelBufferRef buffer = NULL;
  if (CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, _pixelBufferPool,
                                         &buffer) != kCVReturnSuccess ||
      buffer == NULL) {
    if (dropped != NULL) {
      *dropped = YES;
    }
    return NO;
  }

  CVPixelBufferLockBaseAddress(buffer, 0);
  uint8_t *destination = (uint8_t *)CVPixelBufferGetBaseAddress(buffer);
  const size_t destinationStride = CVPixelBufferGetBytesPerRow(buffer);
  const uint8_t *source = surface.rgbaBytes.bytes;
  for (NSUInteger y = 0U; y < _height; ++y) {
    const uint8_t *sourceRow = source + y * surface.bytesPerRow;
    uint8_t *destinationRow = destination + y * destinationStride;
    for (NSUInteger x = 0U; x < _width; ++x) {
      destinationRow[x * 4U + 0U] = sourceRow[x * 4U + 2U];
      destinationRow[x * 4U + 1U] = sourceRow[x * 4U + 1U];
      destinationRow[x * 4U + 2U] = sourceRow[x * 4U + 0U];
      destinationRow[x * 4U + 3U] = 255U;
    }
  }
  CVPixelBufferUnlockBaseAddress(buffer, 0);

  CGColorSpaceRef colorSpace =
      CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  if (colorSpace != NULL) {
    CVBufferSetAttachment(buffer, kCVImageBufferCGColorSpaceKey, colorSpace,
                          kCVAttachmentMode_ShouldPropagate);
    CGColorSpaceRelease(colorSpace);
  }

  const BOOL appended =
      [_adaptor appendPixelBuffer:buffer withPresentationTime:presentationTime];
  CVPixelBufferRelease(buffer);
  if (!appended) {
    if (_error == nil) {
      _error = lf_video_writer_error(
          LFHostVideoWriterErrorAppendFailed,
          lf_video_writer_description_for_code(
              LFHostVideoWriterErrorAppendFailed));
    }
    if (dropped != NULL) {
      *dropped = YES;
    }
    return NO;
  }
  return YES;
}

- (BOOL)appendAudioSamples:(NSData *)samples
                frameCount:(NSUInteger)frameCount
          presentationTime:(CMTime)presentationTime
                   dropped:(BOOL *_Nullable)dropped {
  __block BOOL appended = NO;
  __block BOOL wasDropped = NO;
  [self lf_performSync:^{
    appended = [self lf_appendAudioLocked:samples
                               frameCount:frameCount
                         presentationTime:presentationTime
                                  dropped:&wasDropped];
  }];
  if (dropped != NULL) {
    *dropped = wasDropped;
  }
  return appended;
}

- (BOOL)lf_appendAudioLocked:(NSData *)samples
                  frameCount:(NSUInteger)frameCount
            presentationTime:(CMTime)presentationTime
                     dropped:(BOOL *)dropped {
  if (dropped != NULL) {
    *dropped = NO;
  }
  if (!_started || _finishing || _audioInput == nil || _audioFormat == NULL ||
      _writer.status != AVAssetWriterStatusWriting || frameCount == 0U) {
    if (_writer.status == AVAssetWriterStatusFailed) {
      if (_error == nil) {
        _error = _writer.error != nil
            ? _writer.error
            : lf_video_writer_error(
                  LFHostVideoWriterErrorAppendFailed,
                  lf_video_writer_description_for_code(
                      LFHostVideoWriterErrorAppendFailed));
      }
      return NO;
    }
    if (dropped != NULL) {
      *dropped = YES;
    }
    return NO;
  }
  const NSUInteger byteCount =
      frameCount * _channelCount * sizeof(int16_t);
  if (samples.length < byteCount) {
    if (_error == nil) {
      _error = lf_video_writer_error(
          LFHostVideoWriterErrorAppendFailed,
          lf_video_writer_description_for_code(
              LFHostVideoWriterErrorAppendFailed));
    }
    return NO;
  }

  BOOL forceDrop = NO;
#if defined(LF_MACOS_HOST_TESTING)
  NSError *injected =
      lf_video_writer_take_error(&gLFHostVideoWriterAudioAppendError);
  if (injected != nil) {
    _error = injected;
    return NO;
  }
  forceDrop =
      __atomic_exchange_n(&gLFHostVideoWriterAppendFailure, 0,
                          __ATOMIC_RELAXED) != 0;
  if (!forceDrop) {
    int remaining = __atomic_load_n(&gLFHostVideoWriterAudioAppendDropCount,
                                    __ATOMIC_RELAXED);
    while (remaining > 0) {
      if (__atomic_compare_exchange_n(&gLFHostVideoWriterAudioAppendDropCount,
                                      &remaining, remaining - 1, 0,
                                      __ATOMIC_RELAXED, __ATOMIC_RELAXED)) {
        forceDrop = YES;
        break;
      }
    }
  }
#endif
  if (forceDrop || !_audioInput.isReadyForMoreMediaData) {
    if (dropped != NULL) {
      *dropped = YES;
    }
    return NO;
  }

  CMBlockBufferRef block = NULL;
  OSStatus status = CMBlockBufferCreateWithMemoryBlock(
      kCFAllocatorDefault, NULL, byteCount, kCFAllocatorDefault, NULL, 0,
      byteCount, 0, &block);
  if (status != noErr || block == NULL) {
    if (_error == nil) {
      _error = lf_video_writer_error(
          LFHostVideoWriterErrorAppendFailed,
          lf_video_writer_description_for_code(
              LFHostVideoWriterErrorAppendFailed));
    }
    return NO;
  }
  (void)CMBlockBufferReplaceDataBytes(samples.bytes, block, 0, byteCount);

  CMSampleTimingInfo timing = {
      .duration = CMTimeMake(1, _sampleRate),
      .presentationTimeStamp = presentationTime,
      .decodeTimeStamp = kCMTimeInvalid,
  };
  CMSampleBufferRef sampleBuffer = NULL;
  status = CMSampleBufferCreateReady(kCFAllocatorDefault, block, _audioFormat,
                                     (CMItemCount)frameCount, 1, &timing, 0,
                                     NULL, &sampleBuffer);
  CFRelease(block);
  if (status != noErr || sampleBuffer == NULL) {
    if (_error == nil) {
      _error = lf_video_writer_error(
          LFHostVideoWriterErrorAppendFailed,
          lf_video_writer_description_for_code(
              LFHostVideoWriterErrorAppendFailed));
    }
    return NO;
  }

  const BOOL appended = [_audioInput appendSampleBuffer:sampleBuffer];
  CFRelease(sampleBuffer);
  if (!appended) {
    if (_error == nil) {
      _error = lf_video_writer_error(
          LFHostVideoWriterErrorAppendFailed,
          lf_video_writer_description_for_code(
              LFHostVideoWriterErrorAppendFailed));
    }
    if (dropped != NULL) {
      *dropped = YES;
    }
    return NO;
  }
  return YES;
}

- (void)markInputsFinished {
  [self lf_performSync:^{
    /* Marking a cancelled writer's inputs raises. */
    if (!self->_started || self->_finishing ||
        self->_writer.status != AVAssetWriterStatusWriting) {
      return;
    }
    [self->_videoInput markAsFinished];
    if (self->_audioInput != nil) {
      [self->_audioInput markAsFinished];
    }
  }];
}

- (void)finishWithCompletion:(nullable LFHostVideoWriterFinishCompletion)
                                 completion {
  LFHostVideoWriterFinishCompletion copied = [completion copy];
  dispatch_async(_queue, ^{
    if (self->_finishing) {
      return;
    }
    self->_finishing = YES;

    BOOL timeout = NO;
    BOOL failFinish = NO;
#if defined(LF_MACOS_HOST_TESTING)
    NSError *injected =
        lf_video_writer_take_error(&gLFHostVideoWriterFinishError);
    if (injected != nil) {
      self->_error = injected;
      if (copied != nil) {
        copied(injected);
      }
      return;
    }
    timeout = __atomic_exchange_n(&gLFHostVideoWriterFinishTimeout, 0,
                                  __ATOMIC_RELAXED) != 0;
    failFinish = __atomic_exchange_n(&gLFHostVideoWriterFinishFailure, 0,
                                     __ATOMIC_RELAXED) != 0;
#endif
    if (timeout || failFinish || self->_writer == nil) {
      NSError *error = self->_writer.error != nil
          ? self->_writer.error
          : lf_video_writer_error(
                LFHostVideoWriterErrorFinishFailed,
                lf_video_writer_description_for_code(
                    LFHostVideoWriterErrorFinishFailed));
      self->_error = error;
      if (copied != nil) {
        copied(error);
      }
      return;
    }

    [self->_writer finishWritingWithCompletionHandler:^{
      dispatch_async(self->_queue, ^{
        NSError *error = nil;
        if (self->_writer.status != AVAssetWriterStatusCompleted ||
            self->_writer.error != nil) {
          error = self->_writer.error != nil
              ? self->_writer.error
              : lf_video_writer_error(
                    LFHostVideoWriterErrorFinishFailed,
                    lf_video_writer_description_for_code(
                        LFHostVideoWriterErrorFinishFailed));
          self->_error = error;
        }
        if (copied != nil) {
          copied(error);
        }
      });
    }];
  });
}

- (void)cancelWriting {
  [self lf_performSync:^{
    if (self->_writer != nil &&
        self->_writer.status == AVAssetWriterStatusWriting) {
      [self->_writer cancelWriting];
    }
    self->_finishing = YES;
  }];
}

- (nullable NSError *)failureError {
  __block NSError *failure = nil;
  [self lf_performSync:^{
    failure = self->_writer.error != nil ? self->_writer.error : self->_error;
  }];
  return failure;
}

+ (BOOL)isOutOfSpaceError:(nullable NSError *)error {
  /* The bound only guards against a cyclic underlying-error chain. */
  for (NSUInteger depth = 0U; error != nil && depth < 8U; ++depth) {
    if (([error.domain isEqualToString:AVFoundationErrorDomain] &&
         error.code == AVErrorDiskFull) ||
        ([error.domain isEqualToString:NSCocoaErrorDomain] &&
         error.code == NSFileWriteOutOfSpaceError) ||
        ([error.domain isEqualToString:NSPOSIXErrorDomain] &&
         error.code == ENOSPC)) {
      return YES;
    }
    error = error.userInfo[NSUnderlyingErrorKey];
  }
  return NO;
}

#if defined(LF_MACOS_HOST_TESTING)
+ (void)setAppendFailureForTesting:(BOOL)failNextAppend {
  __atomic_store_n(&gLFHostVideoWriterAppendFailure, failNextAppend ? 1 : 0,
                   __ATOMIC_RELAXED);
}

+ (void)setAppendDropCountForTesting:(NSUInteger)dropCount {
  __atomic_store_n(&gLFHostVideoWriterAppendDropCount,
                   (int)MIN(dropCount, (NSUInteger)INT_MAX),
                   __ATOMIC_RELAXED);
}

+ (void)setAudioAppendDropCountForTesting:(NSUInteger)dropCount {
  __atomic_store_n(&gLFHostVideoWriterAudioAppendDropCount,
                   (int)MIN(dropCount, (NSUInteger)INT_MAX),
                   __ATOMIC_RELAXED);
}

+ (void)setFinishFailureForTesting:(BOOL)failNextFinish {
  __atomic_store_n(&gLFHostVideoWriterFinishFailure, failNextFinish ? 1 : 0,
                   __ATOMIC_RELAXED);
}

+ (void)setAppendErrorForTesting:(nullable NSError *)error audio:(BOOL)audio {
  @synchronized([LFHostVideoWriter class]) {
    if (audio) {
      gLFHostVideoWriterAudioAppendError = error;
    } else {
      gLFHostVideoWriterVideoAppendError = error;
    }
  }
}

+ (void)setFinishErrorForTesting:(nullable NSError *)error {
  @synchronized([LFHostVideoWriter class]) {
    gLFHostVideoWriterFinishError = error;
  }
}

+ (void)setFinishTimeoutForTesting:(BOOL)timeoutNextFinish {
  __atomic_store_n(&gLFHostVideoWriterFinishTimeout,
                   timeoutNextFinish ? 1 : 0, __ATOMIC_RELAXED);
}

+ (void)setSampleRateForTesting:(int32_t)rate {
  __atomic_store_n(&gLFHostVideoWriterSampleRate, rate, __ATOMIC_RELAXED);
}

+ (void)setOmitColorPropertiesForTesting:(BOOL)omitColorProperties {
  __atomic_store_n(&gLFHostVideoWriterOmitColorProperties,
                   omitColorProperties ? 1 : 0, __ATOMIC_RELAXED);
}

+ (void)setWorkThreadObserverForTesting:
    (nullable void (^)(BOOL isMainThread))observer {
  gLFHostVideoWriterWorkObserver = [observer copy];
}
#endif

@end
