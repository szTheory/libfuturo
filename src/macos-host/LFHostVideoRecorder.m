/* SPDX-License-Identifier: MIT */
/*
 * Licensing: AGENTS.md states Apache-2.0 is the planned default for new
 * original code. The maintainer has accepted MIT for this phase's new host
 * sources to match the existing MIT-licensed src/macos-host tree, so this
 * module stays consistent with its directory and links under one license.
 * This is an accepted, directory-scoped maintainer deviation, not a proposal.
 */
#import "LFHostVideoRecorder.h"

#import "LFHostCaptureFiles.h"
#import "LFHostVideoWriter.h"

#include <errno.h>
#include <fcntl.h>
#include <math.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

NSString *const LFHostVideoRecorderErrorDomain =
    @"LFHostVideoRecorderErrorDomain";

static const NSUInteger kLFHostVideoRecorderRingCapacity = 8U;
static const int32_t kLFHostVideoRecorderSampleRate = 48000;
static const NSUInteger kLFHostVideoRecorderNESOutputFrames = 800U;
static const NSUInteger kLFHostVideoRecorderMaximumDimension = 1024U;
static const NSUInteger kLFHostVideoRecorderSizeCheckIntervalFrames = 60U;
static const NSUInteger kLFHostVideoRecorderMaximumBasenameAttempts = 1000U;
/* Append retries are attempts about 1 ms apart. Timer coalescing on the
   utility queue can stretch each to several milliseconds, so the budgets are
   counts, not promised durations. Live recording retries for a long time before
   dropping a frame; an appended frame is only ever late, never fatal, so a
   loaded machine or slow storage should not cost frames. */
static const NSUInteger kLFHostVideoRecorderLiveAppendRetryLimit = 4000U;
/* Once a stop is claimed every append uses a shorter budget, and after this
   fraction of the finalize timeout, measured from the claim, each gets a single
   attempt. The timeout itself runs on its own queue from the claim. */
static const NSUInteger kLFHostVideoRecorderFinalizeAppendRetryLimit = 500U;
static const double kLFHostVideoRecorderFinalizeDrainTimeoutFraction = 0.5;
/* Silence owed for dropped audio is written in pieces of at most 100 ms. */
static const NSUInteger kLFHostVideoRecorderSilenceChunkFrames = 4800U;

static NSError *lf_video_recorder_error(LFHostVideoRecorderErrorCode code) {
  NSString *description = nil;
  switch (code) {
    case LFHostVideoRecorderErrorInvalidConfiguration:
      description = @"The recording configuration is invalid.";
      break;
    case LFHostVideoRecorderErrorWriterStartFailed:
      description = @"The recording could not start.";
      break;
    case LFHostVideoRecorderErrorDestinationInvalid:
      description = @"The recording folder could not be written.";
      break;
    case LFHostVideoRecorderErrorNotEnoughSpace:
      description = @"The recording could not be saved: not enough space.";
      break;
    case LFHostVideoRecorderErrorFinalizeTimeout:
      description = @"The recording could not be saved in time.";
      break;
    case LFHostVideoRecorderErrorWriteFailed:
    default:
      description = @"The recording could not be saved.";
      break;
  }
  return [NSError
      errorWithDomain:LFHostVideoRecorderErrorDomain
                 code:code
             userInfo:@{NSLocalizedDescriptionKey : description}];
}

static void lf_video_recorder_resample_nes(const int16_t *samples,
                                           size_t sampleCount,
                                           int16_t previousSample,
                                           BOOL hasPrevious,
                                           int16_t *output) {
  if (samples == NULL || output == NULL || sampleCount == 0U) {
    return;
  }
  const int16_t previous = hasPrevious ? previousSample : samples[0];
  for (size_t frame = 0U; frame < kLFHostVideoRecorderNESOutputFrames;
       ++frame) {
    const size_t phase = frame * sampleCount;
    const size_t index = phase / kLFHostVideoRecorderNESOutputFrames;
    const float fraction =
        (float)(phase % kLFHostVideoRecorderNESOutputFrames) /
        (float)kLFHostVideoRecorderNESOutputFrames;
    const float left =
        index == 0U ? (float)previous : (float)samples[index - 1U];
    float value = left + fraction * ((float)samples[index] - left);
    if (value > 32767.0F) {
      value = 32767.0F;
    } else if (value < -32768.0F) {
      value = -32768.0F;
    }
    output[frame] = (int16_t)lrintf(value);
  }
}

#if defined(LF_MACOS_HOST_TESTING)
void LFHostVideoRecorderResampleNESForTesting(const int16_t *samples,
                                              size_t sampleCount,
                                              int16_t previousSample,
                                              BOOL hasPrevious,
                                              int16_t *output) {
  lf_video_recorder_resample_nes(samples, sampleCount, previousSample,
                                 hasPrevious, output);
}
#endif

@interface LFHostVideoRecorderRecord : NSObject
@property(nonatomic, strong) LFHostFrame *frame;
@property(nonatomic, strong, nullable) NSData *pcm;
@end

@implementation LFHostVideoRecorderRecord
@end

@implementation LFHostVideoRecorderConfiguration
- (instancetype)init {
  self = [super init];
  if (self != nil) {
    _durationLimitSeconds = 600.0;
    _sizeLimitBytes = UINT64_C(2147483648);
    _finalizeTimeoutSeconds = 10.0;
    _nominalFPS = 60;
    _presentationRateNumerator = 60U;
    _presentationRateDenominator = 1U;
  }
  return self;
}
@end

@interface LFHostVideoRecorderSnapshot ()
@property(nonatomic) LFHostVideoRecordingState state;
@property(nonatomic) LFHostVideoRecordingStopReason terminalReason;
@property(nonatomic) uint64_t elapsedFrames;
@property(nonatomic) uint64_t elapsedSeconds;
@property(nonatomic) BOOL firstSampleAccepted;
@property(nonatomic) uint64_t droppedFrames;
@property(nonatomic) uint64_t droppedAudioPackets;
@property(nonatomic, copy, nullable) NSURL *fileURL;
@property(nonatomic, copy, nullable) NSError *terminalError;
@end

@implementation LFHostVideoRecorderSnapshot
@end

@implementation LFHostVideoRecorder {
  LFHostVideoRecorderConfiguration *_configuration;
  dispatch_queue_t _queue;

  LFHostVideoWriter *_writer;
  NSString *_destinationPath;
  NSString *_basename;
  NSString *_stagingPath;
  /* Shared destination lock that keeps the sweep off _stagingPath. */
  int _stagingLock;
  NSString *_finalPath;
  NSURL *_fileURL;

  NSMutableArray<LFHostVideoRecorderRecord *> *_ring;
  BOOL _drainScheduled;

  LFHostVideoRecordingState _state;
  LFHostVideoRecordingStopReason _terminalReason;
  BOOL _admitting;
  BOOL _submissionPaused;
  BOOL _startPending;
  BOOL _startCompleted;
  BOOL _startSucceeded;
  BOOL _finalizeStarted;
  BOOL _finalizeResolved;
  /* Counts recordings on this instance, so a timer or writer completion left
     over from an earlier one cannot resolve the current one. */
  uint64_t _cycle;
  /* Monotonic time after which a claimed recording stops retrying appends. */
  uint64_t _claimDeadline;
  NSError *_finalizeError;
  NSError *_terminalError;
  LFHostVideoRecorderStopCompletion _stopCompletion;
  LFHostVideoRecorderTerminalHandler _terminalHandler;
  BOOL _terminalHandlerInvoked;

  uint64_t _cumulativeAudioFrames;
  /* Audio frames dropped from the timeline and not yet replaced with silence.
     Used only on the video queue. */
  uint64_t _pendingSilenceFrames;
  uint64_t _videoFrameIndex;
  NSUInteger _appendedVideoFrames;
  CMTime _lastVideoPTS;
  BOOL _hasLastVideoPTS;
  BOOL _firstSampleAccepted;
  uint64_t _droppedFrames;
  uint64_t _droppedAudioPackets;

  int16_t _nesPreviousSample;
  BOOL _nesHasPrevious;

#if defined(LF_MACOS_HOST_TESTING)
  void (^_workObserver)(BOOL isMainThread);
  BOOL _writerStartFailure;
  BOOL _finishFailure;
  BOOL _writeFailure;
  BOOL _diskFull;
  BOOL _forceFinalizeTimeout;
  BOOL _lateFinishDelivery;
  int64_t _stagingBytesOverride;
  NSDate *_captureDate;
  NSTimeInterval _startSetupDelay;
  NSTimeInterval _finalizeDelay;
  BOOL _deferLiveDrain;
  BOOL _stalePresentationTime;
#endif
}

- (nullable instancetype)initWithConfiguration:
                              (LFHostVideoRecorderConfiguration *)configuration
                                             error:(NSError *_Nullable *_Nullable)error {
  self = [super init];
  if (self == nil) {
    return nil;
  }

  LFHostVideoRecorderErrorCode code = [self lf_validateConfiguration:configuration];
  if (code != (LFHostVideoRecorderErrorCode)0) {
    if (error != NULL) {
      *error = lf_video_recorder_error(code);
    }
    return nil;
  }

  dispatch_queue_attr_t attributes = dispatch_queue_attr_make_with_qos_class(
      DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0);
  _queue = dispatch_queue_create("org.libfuturo.host.video", attributes);
  _configuration = configuration;
  _stagingLock = -1;
  _ring = [NSMutableArray arrayWithCapacity:kLFHostVideoRecorderRingCapacity];
  _state = LFHostVideoRecordingStateIdle;
  _terminalReason = LFHostVideoRecordingStopReasonNone;
  _lastVideoPTS = kCMTimeInvalid;
#if defined(LF_MACOS_HOST_TESTING)
  _stagingBytesOverride = -1;
#endif
  return self;
}

- (LFHostVideoRecorderErrorCode)lf_validateConfiguration:
    (LFHostVideoRecorderConfiguration *)configuration {
  if (configuration == nil) {
    return LFHostVideoRecorderErrorInvalidConfiguration;
  }
  if (configuration.width == 0U || configuration.height == 0U ||
      (configuration.width % 2U) != 0U || (configuration.height % 2U) != 0U ||
      configuration.width > kLFHostVideoRecorderMaximumDimension ||
      configuration.height > kLFHostVideoRecorderMaximumDimension) {
    return LFHostVideoRecorderErrorInvalidConfiguration;
  }
  if (configuration.channelCount > 2U) {
    return LFHostVideoRecorderErrorInvalidConfiguration;
  }
  if (configuration.presentationRateNumerator == 0U ||
      configuration.presentationRateDenominator == 0U ||
      configuration.nominalFPS <= 0) {
    return LFHostVideoRecorderErrorInvalidConfiguration;
  }
  if (!configuration.destinationDirectoryURL.isFileURL ||
      configuration.destinationDirectoryURL.path.length == 0U ||
      configuration.profileToken.length == 0U) {
    return LFHostVideoRecorderErrorInvalidConfiguration;
  }
  if (configuration.durationLimitSeconds <= 0.0 ||
      configuration.sizeLimitBytes == 0U ||
      configuration.finalizeTimeoutSeconds <= 0.0) {
    return LFHostVideoRecorderErrorInvalidConfiguration;
  }
  return (LFHostVideoRecorderErrorCode)0;
}

- (void)dealloc {
  // A writer that never finalized must not outlive the recorder silently.
  [_writer cancelWriting];
  // A recording abandoned by the app's finalize deadline must not leave a
  // hidden staging file behind; publishing renames it, so this is ENOENT then.
  if (_stagingPath.length > 0U) {
    (void)unlink(_stagingPath.fileSystemRepresentation);
  }
  LFHostCaptureFilesUnlockStaging(_stagingLock);
}

#pragma mark - Start

- (void)startRecordingWithCompletion:
    (void (^_Nullable)(BOOL success, NSError *_Nullable error))completion {
  BOOL canStart = NO;
  @synchronized(self) {
    if ((_state == LFHostVideoRecordingStateIdle ||
         _state == LFHostVideoRecordingStateFinished) &&
        !_startPending) {
      [self lf_resetForNewCycleLocked];
      /* Claim the setup synchronously so a second start before the async
         setup runs cannot reset the cycle and orphan the first writer. */
      _startPending = YES;
      canStart = YES;
    }
  }
  if (!canStart) {
    dispatch_async(dispatch_get_main_queue(), ^{
      if (completion != nil) {
        completion(NO, lf_video_recorder_error(
                           LFHostVideoRecorderErrorInvalidConfiguration));
      }
    });
    return;
  }
  dispatch_async(_queue, ^{
    [self lf_performStartSetupWithCompletion:completion];
  });
}

/* Resets every per-recording field. The caller holds the recorder lock, so a
   stop claimed immediately after start cannot be lost. Seams and the stored
   terminal handler survive across cycles. */
- (void)lf_resetForNewCycleLocked {
  ++_cycle;
  _writer = nil;
  _destinationPath = nil;
  _basename = nil;
  _stagingPath = nil;
  _finalPath = nil;
  _fileURL = nil;
  [_ring removeAllObjects];
  _drainScheduled = NO;
  _state = LFHostVideoRecordingStateIdle;
  _terminalReason = LFHostVideoRecordingStopReasonNone;
  _admitting = NO;
  _submissionPaused = NO;
  _startPending = NO;
  _startCompleted = NO;
  _startSucceeded = NO;
  _finalizeStarted = NO;
  _finalizeResolved = NO;
  _finalizeError = nil;
  _terminalError = nil;
  _stopCompletion = nil;
  _terminalHandlerInvoked = NO;
  _cumulativeAudioFrames = 0U;
  _videoFrameIndex = 0U;
  _appendedVideoFrames = 0U;
  _lastVideoPTS = kCMTimeInvalid;
  _hasLastVideoPTS = NO;
  _firstSampleAccepted = NO;
  _droppedFrames = 0U;
  _droppedAudioPackets = 0U;
  _nesPreviousSample = 0;
  _nesHasPrevious = NO;
}

- (void)lf_performStartSetupWithCompletion:
    (void (^_Nullable)(BOOL success, NSError *_Nullable error))completion {
  [self lf_notifyWorkObserver];
  _pendingSilenceFrames = 0U;

  NSString *directory = _configuration.destinationDirectoryURL.path;
  if (!LFHostCaptureFilesEnsurePrivateDirectory(directory)) {
    [self lf_failStartWithCode:LFHostVideoRecorderErrorDestinationInvalid
                   completion:completion];
    return;
  }
  LFHostCaptureFilesSweepStalePartials(directory);
  [self lf_releaseStagingLock];
  const int stagingLock = LFHostCaptureFilesLockStaging(directory);
  @synchronized(self) {
    _stagingLock = stagingLock;
  }

  NSDate *date = [NSDate date];
#if defined(LF_MACOS_HOST_TESTING)
  NSDate *captureDate = nil;
  @synchronized(self) {
    captureDate = _captureDate;
  }
  if (captureDate != nil) {
    date = captureDate;
  }
#endif

  NSString *chosenBasename = nil;
  NSString *chosenFinalPath = nil;
  NSString *chosenStagingPath = nil;
  for (NSUInteger suffix = 1U;
       suffix <= kLFHostVideoRecorderMaximumBasenameAttempts; ++suffix) {
    NSString *candidate = LFHostCaptureFilesBasename(
        _configuration.profileToken, date, suffix, @"mp4");
    NSString *finalPath = [directory stringByAppendingPathComponent:candidate];
    if ([[NSFileManager defaultManager] fileExistsAtPath:finalPath]) {
      continue;
    }
    NSString *stagingPath =
        [directory stringByAppendingPathComponent:
                       [NSString stringWithFormat:@".%@.partial", candidate]];
    /* A regular file the sweep left may be another instance's live partial. */
    struct stat staged = {0};
    if (lstat(stagingPath.fileSystemRepresentation, &staged) == 0 &&
        S_ISREG(staged.st_mode)) {
      continue;
    }
    chosenBasename = candidate;
    chosenFinalPath = finalPath;
    chosenStagingPath = stagingPath;
    break;
  }
  if (chosenBasename == nil || chosenStagingPath == nil) {
    [self lf_failStartWithCode:LFHostVideoRecorderErrorDestinationInvalid
                   completion:completion];
    return;
  }

  if (![self lf_stagingPathIsFree:chosenStagingPath]) {
    [self lf_failStartWithCode:LFHostVideoRecorderErrorDestinationInvalid
                   completion:completion];
    return;
  }

  BOOL failStart = NO;
  NSTimeInterval setupDelay = 0.0;
#if defined(LF_MACOS_HOST_TESTING)
  @synchronized(self) {
    failStart = _writerStartFailure;
    _writerStartFailure = NO;
    setupDelay = _startSetupDelay;
  }
  if (setupDelay > 0.0) {
    (void)usleep((useconds_t)(setupDelay * 1000000.0));
  }
#endif

  NSError *writerError = nil;
  LFHostVideoWriter *writer = nil;
  if (!failStart) {
    writer = [[LFHostVideoWriter alloc]
        initWithStagingURL:[NSURL fileURLWithPath:chosenStagingPath
                                          isDirectory:NO]
                     width:_configuration.width
                    height:_configuration.height
              channelCount:_configuration.channelCount
                nominalFPS:_configuration.nominalFPS
                     error:&writerError];
  }
  if (writer == nil) {
    if (!([writerError.domain isEqualToString:LFHostVideoWriterErrorDomain] &&
          writerError.code == LFHostVideoWriterErrorStagingOccupied)) {
      (void)unlink(chosenStagingPath.fileSystemRepresentation);
    }
    [self lf_failStartWithCode:LFHostVideoRecorderErrorWriterStartFailed
                   completion:completion];
    return;
  }
  /* AVAssetWriter creates the staging file with the process umask. */
  (void)chmod(chosenStagingPath.fileSystemRepresentation, (mode_t)0600);

  BOOL cancelled = NO;
  @synchronized(self) {
    if (_terminalReason != LFHostVideoRecordingStopReasonNone) {
      cancelled = YES;
    } else {
      _writer = writer;
      _destinationPath = directory;
      _basename = chosenBasename;
      _stagingPath = chosenStagingPath;
      _finalPath = chosenFinalPath;
      _state = LFHostVideoRecordingStateRecording;
      _admitting = YES;
      _startSucceeded = YES;
    }
    _startPending = NO;
    _startCompleted = YES;
  }

  if (cancelled) {
    [writer cancelWriting];
    (void)unlink(chosenStagingPath.fileSystemRepresentation);
    [self lf_deliverPendingStartCancellationWithCompletion:completion];
    return;
  }

  if (completion != nil) {
    dispatch_async(dispatch_get_main_queue(), ^{
      completion(YES, nil);
    });
  }
}

- (void)lf_failStartWithCode:(LFHostVideoRecorderErrorCode)code
                  completion:
                      (void (^_Nullable)(BOOL success,
                                         NSError *_Nullable error))completion {
  LFHostVideoRecorderStopCompletion stopCompletion = nil;
  BOOL wasCancelled = NO;
  @synchronized(self) {
    if (_terminalReason != LFHostVideoRecordingStopReasonNone) {
      wasCancelled = YES;
    }
    _startPending = NO;
    _startCompleted = YES;
    _startSucceeded = NO;
    _state = wasCancelled ? LFHostVideoRecordingStateFinished
                          : LFHostVideoRecordingStateIdle;
    stopCompletion = _stopCompletion;
    _stopCompletion = nil;
  }
  [self lf_releaseStagingLock];
  NSError *error = lf_video_recorder_error(code);
  if (completion != nil) {
    dispatch_async(dispatch_get_main_queue(), ^{
      completion(NO, error);
    });
  }
  if (wasCancelled && stopCompletion != nil) {
    dispatch_async(dispatch_get_main_queue(), ^{
      stopCompletion();
    });
  }
}

- (void)lf_deliverPendingStartCancellationWithCompletion:
    (void (^_Nullable)(BOOL success, NSError *_Nullable error))completion {
  [self lf_releaseStagingLock];
  LFHostVideoRecorderStopCompletion stopCompletion = nil;
  @synchronized(self) {
    _startPending = NO;
    _startSucceeded = NO;
    _writer = nil;
    _state = LFHostVideoRecordingStateFinished;
    stopCompletion = _stopCompletion;
    _stopCompletion = nil;
  }
  NSError *error =
      lf_video_recorder_error(LFHostVideoRecorderErrorWriterStartFailed);
  dispatch_async(dispatch_get_main_queue(), ^{
    if (completion != nil) {
      completion(NO, error);
    }
    if (stopCompletion != nil) {
      stopCompletion();
    }
  });
}

- (void)lf_releaseStagingLock {
  int descriptor = -1;
  @synchronized(self) {
    descriptor = _stagingLock;
    _stagingLock = -1;
  }
  LFHostCaptureFilesUnlockStaging(descriptor);
}

- (BOOL)lf_stagingPathIsFree:(NSString *)stagingPath {
  struct stat info = {0};
  return lstat(stagingPath.fileSystemRepresentation, &info) != 0 &&
         errno == ENOENT;
}

#pragma mark - Append

- (void)appendFrame:(LFHostFrame *)frame
       audioSamples:(nullable NSData *)audioSamples
audioCapacitySamples:(NSUInteger)audioCapacitySamples {
  (void)audioCapacitySamples;
  if (frame == nil || frame.displaySurface == nil) {
    return;
  }

  BOOL scheduleDrain = NO;
  @synchronized(self) {
    if (!_admitting || _writer == nil || _finalizeStarted ||
        _submissionPaused) {
      return;
    }
    if (![self lf_surfaceIsValid:frame.displaySurface]) {
      ++_droppedFrames;
      return;
    }
    NSUInteger channelCount = _configuration.channelCount;
    NSData *pcm = nil;
    if (channelCount > 0U) {
      if (audioSamples.length > 0U &&
          audioSamples.length % (channelCount * sizeof(int16_t)) != 0U) {
        ++_droppedFrames;
        return;
      }
      pcm = [audioSamples copy];
    }
    if (_ring.count >= kLFHostVideoRecorderRingCapacity) {
      ++_droppedFrames;
      return;
    }
    LFHostVideoRecorderRecord *record =
        [[LFHostVideoRecorderRecord alloc] init];
    record.frame = frame;
    record.pcm = pcm;
    [_ring addObject:record];
    if (!_drainScheduled) {
      _drainScheduled = YES;
      scheduleDrain = YES;
    }
  }
  if (scheduleDrain) {
    dispatch_async(_queue, ^{
      [self lf_drainRing];
    });
  }
}

- (BOOL)lf_surfaceIsValid:(LFDisplaySurface *)surface {
  if (surface.width != _configuration.width ||
      surface.height != _configuration.height ||
      surface.width == 0U ||
      surface.width > NSUIntegerMax / LFDisplayBytesPerPixel) {
    return NO;
  }
  const NSUInteger rowBytes = surface.width * LFDisplayBytesPerPixel;
  if (surface.bytesPerRow != rowBytes ||
      surface.height > NSUIntegerMax / rowBytes) {
    return NO;
  }
  return surface.rgbaBytes.length == surface.bytesPerRow * surface.height;
}

- (void)lf_drainRing {
#if defined(LF_MACOS_HOST_TESTING)
  BOOL deferLiveDrain = NO;
  @synchronized(self) {
    deferLiveDrain = _deferLiveDrain;
  }
  if (deferLiveDrain) {
    /* Leaves records queued so a test can drive them through the finalize
       drain, which uses the short retry budget. The live drain itself never
       defers outside this test seam. */
    @synchronized(self) {
      _drainScheduled = NO;
    }
    return;
  }
#endif
  uint64_t cycle = 0U;
  @synchronized(self) {
    cycle = _cycle;
  }
  while (YES) {
    NSArray<LFHostVideoRecorderRecord *> *batch = nil;
    @synchronized(self) {
      if (_ring.count == 0U) {
        _drainScheduled = NO;
        return;
      }
      batch = [_ring copy];
      [_ring removeAllObjects];
    }
    for (NSUInteger index = 0U; index < batch.count; ++index) {
      @synchronized(self) {
        if (cycle != _cycle) {
          return;
        }
        if (_terminalReason != LFHostVideoRecordingStopReasonNone) {
          /* Stopped from outside: the finalize drain, which is bounded, takes
             the rest in order. */
          [_ring replaceObjectsInRange:NSMakeRange(0U, 0U)
                  withObjectsFromArray:
                      [batch subarrayWithRange:NSMakeRange(
                                                   index,
                                                   batch.count - index)]];
          _drainScheduled = NO;
          return;
        }
      }
      if (![self lf_processRecord:batch[index] finalizing:NO]) {
        return;
      }
    }
  }
}

- (void)lf_drainRingForFinalize {
  NSArray<LFHostVideoRecorderRecord *> *batch = nil;
  @synchronized(self) {
    batch = [_ring copy];
    [_ring removeAllObjects];
    _drainScheduled = NO;
  }
  /* Bound the whole drain to a fraction of the finalize timeout. Each append
     retry is already bounded, so a stalled encoder cannot push the total past
     the documented silent-finalize budget. */
  const NSTimeInterval deadline =
      [NSDate timeIntervalSinceReferenceDate] +
      _configuration.finalizeTimeoutSeconds *
          kLFHostVideoRecorderFinalizeDrainTimeoutFraction;
  for (LFHostVideoRecorderRecord *record in batch) {
    if ([NSDate timeIntervalSinceReferenceDate] >= deadline) {
      return;
    }
    (void)[self lf_processRecord:record finalizing:YES];
  }
}

/* Returns NO when the drain must stop (a terminal claim or a hard failure).
   finalizing selects the short append-retry budget used by the finalize drain;
   the live path keeps the longer budget so ordinary backpressure does not drop
   frames. */
- (BOOL)lf_processRecord:(LFHostVideoRecorderRecord *)record
              finalizing:(BOOL)finalizing {
  uint64_t cycle = 0U;
  @synchronized(self) {
    if (_writer == nil || _finalizeResolved) {
      return NO;
    }
    cycle = _cycle;
  }

  BOOL writeFailure = NO;
  BOOL diskFull = NO;
#if defined(LF_MACOS_HOST_TESTING)
  @synchronized(self) {
    writeFailure = _writeFailure;
    _writeFailure = NO;
    diskFull = _diskFull;
    _diskFull = NO;
  }
#endif
  if (writeFailure || diskFull) {
    [self lf_claimFailureWithCode:diskFull
                                     ? LFHostVideoRecorderErrorNotEnoughSpace
                                     : LFHostVideoRecorderErrorWriteFailed
                        cycle:cycle];
    return NO;
  }

  LFDisplaySurface *surface = record.frame.displaySurface;
  const NSUInteger channelCount = _configuration.channelCount;
  CMTime videoPTS = kCMTimeInvalid;
  NSData *audioToAppend = nil;
  NSUInteger audioFrames = 0U;

  if (channelCount == 0U) {
    videoPTS = CMTimeMake(
        (int64_t)(_videoFrameIndex *
                  (uint64_t)_configuration.presentationRateDenominator),
        (int32_t)_configuration.presentationRateNumerator);
  } else {
    const NSUInteger bytesPerFrame = channelCount * sizeof(int16_t);
    const NSUInteger frameCount =
        bytesPerFrame > 0U ? record.pcm.length / bytesPerFrame : 0U;
    if (frameCount == 0U) {
      @synchronized(self) {
        ++_droppedAudioPackets;
      }
      return YES;
    }
    if (_configuration.profileKind == LFHostProfileKindNES) {
      if (channelCount != 1U ||
          (frameCount != 798U &&
           frameCount != kLFHostVideoRecorderNESOutputFrames - 1U)) {
        @synchronized(self) {
          ++_droppedAudioPackets;
        }
        return YES;
      }
      NSMutableData *resampled = [NSMutableData
          dataWithLength:kLFHostVideoRecorderNESOutputFrames *
                         sizeof(int16_t)];
      lf_video_recorder_resample_nes(
          (const int16_t *)record.pcm.bytes, frameCount, _nesPreviousSample,
          _nesHasPrevious, (int16_t *)resampled.mutableBytes);
      const int16_t *source = (const int16_t *)record.pcm.bytes;
      _nesPreviousSample = source[frameCount - 1U];
      _nesHasPrevious = YES;
      audioToAppend = resampled;
      audioFrames = kLFHostVideoRecorderNESOutputFrames;
      videoPTS = CMTimeMake(
          (int64_t)(_videoFrameIndex * kLFHostVideoRecorderNESOutputFrames),
          kLFHostVideoRecorderSampleRate);
    } else {
      videoPTS = CMTimeMake((int64_t)_cumulativeAudioFrames,
                            kLFHostVideoRecorderSampleRate);
      audioToAppend = record.pcm;
      audioFrames = frameCount;
    }
  }

#if defined(LF_MACOS_HOST_TESTING)
  @synchronized(self) {
    if (_stalePresentationTime && _hasLastVideoPTS) {
      videoPTS = _lastVideoPTS;
      _stalePresentationTime = NO;
    }
  }
#endif

  if (_hasLastVideoPTS && CMTimeCompare(videoPTS, _lastVideoPTS) <= 0) {
    @synchronized(self) {
      ++_droppedFrames;
    }
    return YES;
  }

  __block BOOL dropped = NO;
  if (![self lf_appendVideo:surface
                     atTime:videoPTS
                    dropped:&dropped
                 finalizing:finalizing]) {
    if (dropped) {
      @synchronized(self) {
        ++_droppedFrames;
      }
      return YES;
    }
    [self lf_claimFailureWithCode:[self lf_writeFailureCode] cycle:cycle];
    return NO;
  }

  BOOL audioAppended = YES;
  if (channelCount > 0U) {
    BOOL audioDropped = NO;
    audioAppended =
        [self lf_appendPendingSilence:&audioDropped finalizing:finalizing] &&
        [self lf_appendAudio:audioToAppend
                      frames:audioFrames
                      atTime:videoPTS
                     dropped:&audioDropped
                  finalizing:finalizing];
    if (!audioAppended && !audioDropped) {
      [self lf_claimFailureWithCode:[self lf_writeFailureCode] cycle:cycle];
      return NO;
    }
  }

  /* The video frame is in the writer, so the timeline advances even when its
     audio packet was dropped; otherwise every later record would recompute
     this same presentation time and be refused. The encoder closes gaps in
     audio presentation times, so a dropped packet is owed as silence. */
  @synchronized(self) {
    if (cycle != _cycle) {
      return NO;
    }
    _lastVideoPTS = videoPTS;
    _hasLastVideoPTS = YES;
    if (channelCount > 0U) {
      _cumulativeAudioFrames += audioFrames;
    }
    ++_videoFrameIndex;
    ++_appendedVideoFrames;
    if (audioAppended) {
      _firstSampleAccepted = YES;
    } else {
      ++_droppedAudioPackets;
      _pendingSilenceFrames += audioFrames;
    }
  }

  double elapsed = [self lf_recordedSeconds];
  if (elapsed >= _configuration.durationLimitSeconds) {
    (void)[self lf_claimTerminalReason:LFHostVideoRecordingStopReasonDurationLimit
                                 error:nil
                                 cycle:cycle];
    return NO;
  }

  BOOL checkSize = NO;
  @synchronized(self) {
    checkSize =
        _appendedVideoFrames % kLFHostVideoRecorderSizeCheckIntervalFrames == 0U;
  }
  if (checkSize) {
    uint64_t bytes = [self lf_stagingBytes];
    if (bytes >= _configuration.sizeLimitBytes) {
      (void)[self lf_claimTerminalReason:LFHostVideoRecordingStopReasonSizeLimit
                                   error:nil
                                   cycle:cycle];
      return NO;
    }
  }
  return YES;
}

/* The recorder code for a failed writer, so a full disk can be named. */
- (LFHostVideoRecorderErrorCode)lf_writeFailureCode {
  return [LFHostVideoWriter isOutOfSpaceError:_writer.failureError]
             ? LFHostVideoRecorderErrorNotEnoughSpace
             : LFHostVideoRecorderErrorWriteFailed;
}

- (BOOL)lf_appendVideo:(LFDisplaySurface *)surface
                atTime:(CMTime)presentationTime
               dropped:(BOOL *)dropped
            finalizing:(BOOL)finalizing {
  if (dropped != NULL) {
    *dropped = NO;
  }
  NSUInteger shortAttempts = 0U;
  for (NSUInteger attempt = 0U;
       attempt < kLFHostVideoRecorderLiveAppendRetryLimit; ++attempt) {
    BOOL wasDropped = NO;
    if ([_writer appendSurface:surface
              presentationTime:presentationTime
                       dropped:&wasDropped]) {
      return YES;
    }
    if (!wasDropped) {
      return NO;
    }
    (void)usleep(1000U);
    if (![self lf_mayRetryAppendFinalizing:finalizing
                             shortAttempts:&shortAttempts]) {
      break;
    }
  }
  if (dropped != NULL) {
    *dropped = YES;
  }
  return NO;
}

- (BOOL)lf_appendAudio:(NSData *)samples
                frames:(NSUInteger)frameCount
                atTime:(CMTime)presentationTime
               dropped:(BOOL *)dropped
            finalizing:(BOOL)finalizing {
  if (dropped != NULL) {
    *dropped = NO;
  }
  NSUInteger shortAttempts = 0U;
  for (NSUInteger attempt = 0U;
       attempt < kLFHostVideoRecorderLiveAppendRetryLimit; ++attempt) {
    BOOL wasDropped = NO;
    if ([_writer appendAudioSamples:samples
                         frameCount:frameCount
                   presentationTime:presentationTime
                            dropped:&wasDropped]) {
      return YES;
    }
    if (!wasDropped) {
      return NO;
    }
    (void)usleep(1000U);
    if (![self lf_mayRetryAppendFinalizing:finalizing
                             shortAttempts:&shortAttempts]) {
      break;
    }
  }
  if (dropped != NULL) {
    *dropped = YES;
  }
  return NO;
}

/* Decides, after a refused append, whether to try again. */
- (BOOL)lf_mayRetryAppendFinalizing:(BOOL)finalizing
                      shortAttempts:(NSUInteger *)shortAttempts {
  BOOL claimed = NO;
  uint64_t deadline = 0U;
  @synchronized(self) {
    if (_finalizeResolved) {
      return NO;
    }
    claimed = _terminalReason != LFHostVideoRecordingStopReasonNone;
    deadline = _claimDeadline;
  }
  if (claimed && clock_gettime_nsec_np(CLOCK_UPTIME_RAW) >= deadline) {
    return NO;
  }
  if (!finalizing && !claimed) {
    return YES;
  }
  return ++*shortAttempts < kLFHostVideoRecorderFinalizeAppendRetryLimit;
}

/* Writes the silence owed for dropped packets, ending where the timeline now
   stands. Returns NO, leaving the rest owed, when the encoder refuses a piece;
   later audio must then be dropped too, or it would play early. */
- (BOOL)lf_appendPendingSilence:(BOOL *)dropped finalizing:(BOOL)finalizing {
  while (_pendingSilenceFrames > 0U) {
    const NSUInteger frames = (NSUInteger)MIN(
        _pendingSilenceFrames,
        (uint64_t)kLFHostVideoRecorderSilenceChunkFrames);
    NSData *silence = [NSMutableData
        dataWithLength:frames * _configuration.channelCount * sizeof(int16_t)];
    const CMTime start = CMTimeMake(
        (int64_t)(_cumulativeAudioFrames - _pendingSilenceFrames),
        kLFHostVideoRecorderSampleRate);
    if (![self lf_appendAudio:silence
                       frames:frames
                       atTime:start
                      dropped:dropped
                   finalizing:finalizing]) {
      return NO;
    }
    _pendingSilenceFrames -= frames;
  }
  return YES;
}

#pragma mark - Stop and finalize

- (void)setSubmissionPaused:(BOOL)paused {
  @synchronized(self) {
    _submissionPaused = paused;
    if (_state == LFHostVideoRecordingStateRecording && paused) {
      _state = LFHostVideoRecordingStatePaused;
    } else if (_state == LFHostVideoRecordingStatePaused && !paused) {
      _state = LFHostVideoRecordingStateRecording;
    }
  }
}

- (void)setTerminalHandler:
    (nullable LFHostVideoRecorderTerminalHandler)handler {
  @synchronized(self) {
    _terminalHandler = [handler copy];
  }
}

- (void)stopWithReason:(LFHostVideoRecordingStopReason)reason
            completion:(nullable LFHostVideoRecorderStopCompletion)completion {
  if (reason == LFHostVideoRecordingStopReasonNone) {
    return;
  }
  BOOL acceptedRecording = NO;
  BOOL pendingStart = NO;
  @synchronized(self) {
    if (_terminalReason != LFHostVideoRecordingStopReasonNone) {
      return;
    }
    _terminalReason = reason;
    _state = LFHostVideoRecordingStateFinalizing;
    _admitting = NO;
    _submissionPaused = NO;
    if (completion != nil) {
      _stopCompletion = [completion copy];
    }
    if (_startCompleted && _startSucceeded && _writer != nil) {
      acceptedRecording = YES;
    } else if (!_startCompleted) {
      pendingStart = YES;
    }
  }
  if (acceptedRecording) {
    [self lf_beginFinalize];
    return;
  }
  if (pendingStart) {
    /* The asynchronous setup observes the claimed reason and delivers the
       start and stop completions without invoking the terminal handler. */
    return;
  }
  /* Start already failed and no recording was accepted: nothing to finalize.
     Deliver the stop completion alone so the caller is not stranded. */
  LFHostVideoRecorderStopCompletion stopCompletion = nil;
  @synchronized(self) {
    stopCompletion = _stopCompletion;
    _stopCompletion = nil;
    _state = LFHostVideoRecordingStateFinished;
  }
  if (stopCompletion != nil) {
    dispatch_async(dispatch_get_main_queue(), ^{
      stopCompletion();
    });
  }
}

- (BOOL)lf_claimTerminalReason:(LFHostVideoRecordingStopReason)reason
                         error:(NSError *)error
                         cycle:(uint64_t)cycle {
  @synchronized(self) {
    if (cycle != _cycle ||
        _terminalReason != LFHostVideoRecordingStopReasonNone) {
      return NO;
    }
    _terminalReason = reason;
    _state = LFHostVideoRecordingStateFinalizing;
    _admitting = NO;
    _submissionPaused = NO;
    if (error != nil) {
      _finalizeError = error;
    }
  }
  [self lf_beginFinalize];
  return YES;
}

- (void)lf_claimFailureWithCode:(LFHostVideoRecorderErrorCode)code
                          cycle:(uint64_t)cycle {
  (void)[self lf_claimTerminalReason:LFHostVideoRecordingStopReasonFailure
                               error:lf_video_recorder_error(code)
                               cycle:cycle];
}

/* Follows a claim on an accepted recording: arms the finalize timeout at once,
   off the video queue, which may be busy, and queues the finalize work. */
- (void)lf_beginFinalize {
  uint64_t cycle = 0U;
  NSTimeInterval timeout = _configuration.finalizeTimeoutSeconds;
  @synchronized(self) {
    cycle = _cycle;
#if defined(LF_MACOS_HOST_TESTING)
    if (_forceFinalizeTimeout) {
      timeout = 0.05;
    }
#endif
    _claimDeadline =
        clock_gettime_nsec_np(CLOCK_UPTIME_RAW) +
        (uint64_t)(timeout * kLFHostVideoRecorderFinalizeDrainTimeoutFraction *
                   (double)NSEC_PER_SEC);
  }
  dispatch_after(
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(timeout * NSEC_PER_SEC)),
      dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        [self lf_finalizeTimedOutForCycle:cycle];
      });
  dispatch_async(_queue, ^{
    [self lf_finalizeIfNeededForCycle:cycle];
  });
}

- (void)lf_finalizeIfNeededForCycle:(uint64_t)cycle {
  @synchronized(self) {
    if (cycle != _cycle || _finalizeStarted || _finalizeResolved) {
      return;
    }
    _finalizeStarted = YES;
  }
  [self lf_notifyWorkObserver];
#if defined(LF_MACOS_HOST_TESTING)
  NSTimeInterval finalizeDelay = 0.0;
  @synchronized(self) {
    finalizeDelay = _finalizeDelay;
  }
  if (finalizeDelay > 0.0) {
    (void)usleep((useconds_t)(finalizeDelay * 1000000.0));
  }
#endif

  BOOL failFinish = NO;
  BOOL forceTimeout = NO;
#if defined(LF_MACOS_HOST_TESTING)
  @synchronized(self) {
    failFinish = _finishFailure;
    _finishFailure = NO;
    forceTimeout = _forceFinalizeTimeout;
  }
#endif

  [self lf_drainRingForFinalize];

  BOOL noSamples = NO;
  NSError *preError = nil;
  @synchronized(self) {
    noSamples = !_firstSampleAccepted;
    preError = _finalizeError;
  }
  if (noSamples) {
    [self lf_resolveFailureWithError:
              preError != nil
                  ? preError
                  : lf_video_recorder_error([self lf_writeFailureCode])
                            cycle:cycle];
    return;
  }
  if (preError != nil) {
    [self lf_resolveFailureWithError:preError cycle:cycle];
    return;
  }

  if (failFinish) {
    [self lf_resolveFailureWithError:
              lf_video_recorder_error(LFHostVideoRecorderErrorWriteFailed)
                               cycle:cycle];
    return;
  }

  /* Silence still owed for the last packets keeps the audio track as long as
     the video. If refused, the track ends short; the drops stay counted. */
  BOOL silenceDropped = NO;
  (void)[self lf_appendPendingSilence:&silenceDropped finalizing:YES];

  [_writer markInputsFinished];

#if defined(LF_MACOS_HOST_TESTING)
  if (forceTimeout) {
    /* Simulate a finish that never reports, so the timeout path is
       deterministic; the late-delivery seam can still inject a completion. */
    return;
  }
#endif

  [_writer finishWithCompletion:^(NSError *_Nullable error) {
    [self lf_finishCompletedWithError:error cycle:cycle];
  }];
}

- (void)lf_finalizeTimedOutForCycle:(uint64_t)cycle {
  if (![self lf_beginResolveForCycle:cycle]) {
    return;
  }
  NSError *error =
      lf_video_recorder_error(LFHostVideoRecorderErrorFinalizeTimeout);
  @synchronized(self) {
    _finalizeError = error;
  }
  [_writer cancelWriting];
  if (_stagingPath.length > 0U) {
    (void)unlink(_stagingPath.fileSystemRepresentation);
  }
  [self lf_deliverTerminalWithFileURL:nil error:error];
#if defined(LF_MACOS_HOST_TESTING)
  BOOL deliverLate = NO;
  @synchronized(self) {
    deliverLate = _lateFinishDelivery;
  }
  if (deliverLate) {
    /* A completion that arrives after the timeout must be ignored. */
    [self lf_finishCompletedWithError:nil cycle:cycle];
  }
#endif
}

- (void)lf_finishCompletedWithError:(NSError *)error cycle:(uint64_t)cycle {
  if (![self lf_beginResolveForCycle:cycle]) {
    return;
  }
  if (error != nil) {
    [self lf_failResolvedWithError:
              [LFHostVideoWriter isOutOfSpaceError:error]
                  ? lf_video_recorder_error(
                        LFHostVideoRecorderErrorNotEnoughSpace)
                  : error];
    return;
  }
  if (_stagingPath.length == 0U || _finalPath.length == 0U) {
    [self lf_failResolvedWithError:
              lf_video_recorder_error(LFHostVideoRecorderErrorWriteFailed)];
    return;
  }

  (void)chmod(_stagingPath.fileSystemRepresentation, (mode_t)0600);
  int descriptor =
      open(_stagingPath.fileSystemRepresentation, O_RDONLY | O_CLOEXEC |
                                                      O_NOFOLLOW);
  if (descriptor >= 0) {
    (void)fsync(descriptor);
    (void)close(descriptor);
  }
  const int result =
      LFHostCaptureFilesPublishStaging(_stagingPath, _finalPath);
  if (result != LFHostCaptureFilesPublishSuccess) {
    [self lf_failResolvedWithError:
              lf_video_recorder_error(
                  result == LFHostCaptureFilesPublishNotEnoughSpace
                      ? LFHostVideoRecorderErrorNotEnoughSpace
                      : LFHostVideoRecorderErrorWriteFailed)];
    return;
  }
  NSURL *published = [NSURL fileURLWithPath:_finalPath isDirectory:NO];
  [self lf_deliverTerminalWithFileURL:published error:nil];
}

- (void)lf_resolveFailureWithError:(NSError *)error cycle:(uint64_t)cycle {
  if (![self lf_beginResolveForCycle:cycle]) {
    return;
  }
  [self lf_failResolvedWithError:error];
}

/* Discards the recording and delivers the failure. The caller has already
   claimed the resolution. */
- (void)lf_failResolvedWithError:(NSError *)error {
  @synchronized(self) {
    _finalizeError = error;
  }
  [_writer cancelWriting];
  if (_stagingPath.length > 0U) {
    (void)unlink(_stagingPath.fileSystemRepresentation);
  }
  [self lf_deliverTerminalWithFileURL:nil error:error];
}

- (BOOL)lf_beginResolveForCycle:(uint64_t)cycle {
  @synchronized(self) {
    if (cycle != _cycle || _finalizeResolved) {
      return NO;
    }
    _finalizeResolved = YES;
    return YES;
  }
}

- (void)lf_deliverTerminalWithFileURL:(NSURL *)fileURL error:(NSError *)error {
  LFHostVideoRecorderTerminalHandler handler = nil;
  LFHostVideoRecorderStopCompletion completion = nil;
  LFHostVideoRecordingStopReason reason = LFHostVideoRecordingStopReasonFailure;
  BOOL invokeHandler = NO;
  @synchronized(self) {
    reason = _terminalReason;
    if (!_terminalHandlerInvoked && _terminalHandler != nil) {
      _terminalHandlerInvoked = YES;
      handler = _terminalHandler;
      _terminalHandler = nil;
      invokeHandler = YES;
    }
    completion = _stopCompletion;
    _stopCompletion = nil;
    _fileURL = fileURL;
    _terminalError = error;
    _state = LFHostVideoRecordingStateFinished;
  }
  /* The partial has been published or unlinked by now. */
  [self lf_releaseStagingLock];
  dispatch_async(dispatch_get_main_queue(), ^{
    if (invokeHandler && handler != nil) {
      handler(reason, fileURL, error);
    }
    if (completion != nil) {
      completion();
    }
  });
}

#pragma mark - Snapshot and helpers

- (LFHostVideoRecorderSnapshot *)snapshot {
  LFHostVideoRecorderSnapshot *snapshot =
      [[LFHostVideoRecorderSnapshot alloc] init];
  @synchronized(self) {
    snapshot.state = _state;
    snapshot.terminalReason = _terminalReason;
    snapshot.firstSampleAccepted = _firstSampleAccepted;
    snapshot.droppedFrames = _droppedFrames;
    snapshot.droppedAudioPackets = _droppedAudioPackets;
    snapshot.fileURL = _fileURL;
    snapshot.terminalError = _terminalError;
    if (_configuration.channelCount == 0U) {
      snapshot.elapsedFrames = _videoFrameIndex;
    } else {
      snapshot.elapsedFrames = _cumulativeAudioFrames;
    }
    snapshot.elapsedSeconds = (uint64_t)[self lf_recordedSeconds];
  }
  return snapshot;
}

/* Recorded media time in seconds. Reads only the one timeline; never a wall
   clock. Must be called with the recorder state locked or on the video queue. */
- (double)lf_recordedSeconds {
  uint64_t cumulativeDebug = 0U;
  uint64_t frameIndex = 0U;
  @synchronized(self) {
    cumulativeDebug = _cumulativeAudioFrames;
    frameIndex = _videoFrameIndex;
  }
  if (_configuration.channelCount == 0U) {
    return (double)frameIndex *
           (double)_configuration.presentationRateDenominator /
           (double)_configuration.presentationRateNumerator;
  }
  return (double)cumulativeDebug / (double)kLFHostVideoRecorderSampleRate;
}

- (uint64_t)lf_stagingBytes {
  int64_t override = -1;
#if defined(LF_MACOS_HOST_TESTING)
  @synchronized(self) {
    override = _stagingBytesOverride;
  }
#endif
  if (override >= 0) {
    return (uint64_t)override;
  }
  if (_stagingPath.length == 0U) {
    return 0U;
  }
  struct stat info = {0};
  if (stat(_stagingPath.fileSystemRepresentation, &info) != 0) {
    return 0U;
  }
  return (uint64_t)info.st_size;
}

- (void)lf_notifyWorkObserver {
#if defined(LF_MACOS_HOST_TESTING)
  void (^observer)(BOOL) = nil;
  @synchronized(self) {
    observer = _workObserver;
  }
  if (observer != nil) {
    observer([NSThread isMainThread]);
  }
#endif
}

#if defined(LF_MACOS_HOST_TESTING)
#pragma mark - Test seams

- (void)setWorkThreadObserverForTesting:
    (nullable void (^)(BOOL isMainThread))observer {
  @synchronized(self) {
    _workObserver = [observer copy];
  }
}

- (void)setWriterStartFailureForTesting:(BOOL)failNextStart {
  @synchronized(self) {
    _writerStartFailure = failNextStart;
  }
}

- (void)setFinishFailureForTesting:(BOOL)failNextFinish {
  @synchronized(self) {
    _finishFailure = failNextFinish;
  }
}

- (void)setFinalizeDelayForTesting:(NSTimeInterval)seconds {
  @synchronized(self) {
    _finalizeDelay = seconds;
  }
}

- (void)setWriteFailureForTesting:(BOOL)failNextWrite {
  @synchronized(self) {
    _writeFailure = failNextWrite;
  }
}

- (void)setFinalizeTimeoutForTesting:(BOOL)forceTimeout {
  @synchronized(self) {
    _forceFinalizeTimeout = forceTimeout;
  }
}

- (void)setDiskFullForTesting:(BOOL)failNextWriteWithNoSpace {
  @synchronized(self) {
    _diskFull = failNextWriteWithNoSpace;
  }
}

- (void)setStagingBytesOverrideForTesting:(int64_t)bytes {
  @synchronized(self) {
    _stagingBytesOverride = bytes;
  }
}

- (void)setCaptureDateForTesting:(nullable NSDate *)date {
  @synchronized(self) {
    _captureDate = [date copy];
  }
}

- (void)setStartSetupDelayForTesting:(NSTimeInterval)seconds {
  @synchronized(self) {
    _startSetupDelay = seconds;
  }
}

- (void)setLateFinishDeliveryForTesting:(BOOL)deliverLate {
  @synchronized(self) {
    _lateFinishDelivery = deliverLate;
  }
}

- (void)setDeferLiveDrainForTesting:(BOOL)defer {
  @synchronized(self) {
    _deferLiveDrain = defer;
  }
}

- (void)setStalePresentationTimeForTesting:(BOOL)stale {
  @synchronized(self) {
    _stalePresentationTime = stale;
  }
}
#endif

@end
