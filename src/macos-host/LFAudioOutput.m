/* SPDX-License-Identifier: MIT */
#import "LFAudioOutput.h"
#if defined(LF_AUDIO_OUTPUT_TESTING)
#import "LFAudioOutputTesting.h"
#endif

#include "LFAudioBufferPool.h"

#include <math.h>
#include <sched.h>
#include <time.h>

static NSString *const LFAudioOutputErrorDomain =
    @"org.libfuturo.installed-host.audio";
static const NSUInteger LFAudioOutputPoolPrimeCount = 3U;
static const double LFAudioOutputSampleRate = 48000.0;
enum {
  LFNESSampleCapacity = 799,
  LFNESPresentationFrames = 48000 / LFHostNESPresentationRate
};

static NSError *lf_audio_error(void) {
  return [NSError errorWithDomain:LFAudioOutputErrorDomain
                             code:1
                         userInfo:@{
                           NSLocalizedDescriptionKey :
                               @"The native audio output could not be started or stopped.",
                         }];
}

static uint64_t lf_audio_monotonic_nanoseconds(void) {
  struct timespec now = {0, 0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0 || now.tv_sec < 0 ||
      now.tv_nsec < 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000000000) +
         (uint64_t)now.tv_nsec;
}

@interface LFAudioOutputCallbackState : NSObject {
@public
  lf_audio_buffer_pool pool;
}
@end

@implementation LFAudioOutputCallbackState
@end

@interface LFAudioOutput ()
- (void)initializeAudioGraphWithChannelCount:(uint32_t)channelCount
                      maximumScalarCapacity:(size_t)maximumScalarCapacity;
- (BOOL)resumePlayerWhenOutputReady;
- (BOOL)scheduleSamples:(const int16_t *)samples count:(size_t)sampleCount
       matchNESInterval:(BOOL)matchNESInterval;
@end

@implementation LFAudioOutput {
  AVAudioEngine *_engine;
  AVAudioPlayerNode *_player;
  AVAudioFormat *_sourceFormat;
  AVAudioFormat *_engineFormat;
  NSMutableArray<AVAudioPCMBuffer *> *_buffers;
  LFAudioOutputCallbackState *_callbackState;
#if defined(LF_AUDIO_OUTPUT_TESTING)
  LFAudioLockFreeCheckOverride _lockFreeCheckOverride;
  LFAudioCompletionCallbackHook _completionCallbackHook;
  BOOL _manualRendering;
  BOOL _requirePlaybackEvidence;
  BOOL _failNextResume;
#endif
  BOOL _atomicsChecked;
  BOOL _lockFree;
  BOOL _started;
  BOOL _stopped;
  BOOL _muted;
  BOOL _paused;
  BOOL _playerNeedsResume;
  float _unmutedOutputVolume;
  BOOL _playerStopped;
  BOOL _engineStopped;
  BOOL _callbacksQuiescent;
  BOOL _outputFormatValid;
  NSUInteger _maximumSampleCount;
  uint32_t _channelCount;
  size_t _maximumRenderFrames;
  BOOL _hasPreviousNESSample;
  int16_t _previousNESSample;
#if defined(LF_AUDIO_OUTPUT_TESTING)
  BOOL _playbackMarkerScheduled;
#endif
  double _outputSampleRate;
  uint32_t _outputChannels;
  NSUInteger _buffersScheduled;
  uint64_t _firstScheduledNanoseconds;
  uint64_t _engineStartedNanoseconds;
  NSError *_constructionError;
}

- (instancetype)initWithNativeOutput {
  return [self initWithNativeOutputChannelCount:1U
                           maximumScalarCapacity:
                               (size_t)LF_AUDIO_PROFILE_MAX_FRAMES];
}

- (instancetype)initWithNativeOutputChannelCount:(uint32_t)channelCount
                          maximumScalarCapacity:(size_t)maximumScalarCapacity {
  self = [super init];
  if (self == nil) {
    return nil;
  }
  [self initializeAudioGraphWithChannelCount:channelCount
                      maximumScalarCapacity:maximumScalarCapacity];
  return self;
}

#if defined(LF_AUDIO_OUTPUT_TESTING)
- (instancetype)initWithManualRendering:(BOOL)manualRendering
                requirePlaybackEvidence:(BOOL)requirePlaybackEvidence
                 lockFreeCheckOverride:(LFAudioLockFreeCheckOverride)override {
  return [self initWithManualRendering:manualRendering
              requirePlaybackEvidence:requirePlaybackEvidence
               lockFreeCheckOverride:override
                         channelCount:1U
                maximumScalarCapacity:
                    (size_t)LF_AUDIO_PROFILE_MAX_FRAMES];
}

- (instancetype)initWithManualRendering:(BOOL)manualRendering
                requirePlaybackEvidence:(BOOL)requirePlaybackEvidence
                 lockFreeCheckOverride:(LFAudioLockFreeCheckOverride)override
                           channelCount:(uint32_t)channelCount
                  maximumScalarCapacity:(size_t)maximumScalarCapacity {
  self = [super init];
  if (self == nil) {
    return nil;
  }
  _manualRendering = manualRendering;
  _requirePlaybackEvidence = requirePlaybackEvidence;
  _lockFreeCheckOverride = [override copy];
  [self initializeAudioGraphWithChannelCount:channelCount
                      maximumScalarCapacity:maximumScalarCapacity];
  return self;
}
#endif

- (void)initializeAudioGraphWithChannelCount:(uint32_t)channelCount
                      maximumScalarCapacity:(size_t)maximumScalarCapacity {
  if ((channelCount != 1U && channelCount != 2U) ||
      maximumScalarCapacity == 0U ||
      maximumScalarCapacity % (size_t)channelCount != 0U) {
    _constructionError = lf_audio_error();
    return;
  }
  const size_t maximumFrameCount =
      maximumScalarCapacity / (size_t)channelCount;
  if (maximumFrameCount == 0U ||
      maximumFrameCount > LF_AUDIO_BUFFER_POOL_MAX_SUPPORTED_FRAMES) {
    _constructionError = lf_audio_error();
    return;
  }
  _channelCount = channelCount;
  _maximumSampleCount = (NSUInteger)maximumScalarCapacity;
  // A NES packet may be presented as one complete host interval. Its
  // public input capacity stays at 799 even though the player needs 800.
  _maximumRenderFrames =
      channelCount == 1U && maximumFrameCount == LFNESSampleCapacity
          ? LFNESPresentationFrames : maximumFrameCount;
  _callbackState = [[LFAudioOutputCallbackState alloc] init];
  if (!lf_audio_buffer_pool_init(&_callbackState->pool, _maximumRenderFrames)) {
    _constructionError = lf_audio_error();
    return;
  }

  _sourceFormat = [[AVAudioFormat alloc]
      initWithCommonFormat:AVAudioPCMFormatInt16
               sampleRate:LFAudioOutputSampleRate
                 channels:channelCount
              interleaved:YES];
  if (_sourceFormat == nil) {
    _constructionError = lf_audio_error();
    return;
  }
  // AVAudioEngine's player-to-mixer graph uses Float32 PCM in both live and
  // offline modes. Keep S16 at the core boundary and convert before scheduling.
  _engineFormat = [[AVAudioFormat alloc]
      initWithCommonFormat:AVAudioPCMFormatFloat32
               sampleRate:LFAudioOutputSampleRate
                 channels:channelCount
              interleaved:NO];
  if (_engineFormat == nil) {
    _constructionError = lf_audio_error();
    return;
  }
  _engine = [[AVAudioEngine alloc] init];
  _player = [[AVAudioPlayerNode alloc] init];
  _buffers = [[NSMutableArray alloc]
      initWithCapacity:LF_AUDIO_BUFFER_POOL_CAPACITY];
  if (_engine == nil || _player == nil || _buffers == nil) {
    _constructionError = lf_audio_error();
    return;
  }

  [_engine attachNode:_player];
  BOOL manualRendering = NO;
#if defined(LF_AUDIO_OUTPUT_TESTING)
  manualRendering = _manualRendering;
#endif
  if (manualRendering &&
      ![_engine enableManualRenderingMode:AVAudioEngineManualRenderingModeOffline
                                   format:_engineFormat
                        maximumFrameCount:
                            (AVAudioFrameCount)_maximumRenderFrames
                                     error:nil]) {
    _constructionError = lf_audio_error();
    return;
  }
  [_engine connect:_player
                to:_engine.mainMixerNode
            format:_engineFormat];
  for (NSUInteger index = 0U; index < LF_AUDIO_BUFFER_POOL_CAPACITY; ++index) {
    AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc]
        initWithPCMFormat:_engineFormat
             frameCapacity:(AVAudioFrameCount)_maximumRenderFrames];
    BOOL channelsAllocated = buffer != nil && buffer.floatChannelData != NULL;
    for (uint32_t channel = 0U;
         channelsAllocated && channel < channelCount; ++channel) {
      channelsAllocated = buffer.floatChannelData[channel] != NULL;
    }
    if (!channelsAllocated) {
      _constructionError = lf_audio_error();
      return;
    }
    [_buffers addObject:buffer];
  }
}

- (BOOL)isMuted {
  return _muted;
}

- (BOOL)isPaused {
  return _paused;
}

- (NSUInteger)maximumSampleCount {
  return _maximumSampleCount;
}

- (uint32_t)channelCount {
  return _channelCount;
}

- (void)setMuted:(BOOL)muted {
  if (_engine == nil || _constructionError != nil || _stopped ||
      _muted == muted) {
    return;
  }
  AVAudioMixerNode *mainMixer = _engine.mainMixerNode;
  if (mainMixer == nil) {
    return;
  }
  if (muted) {
    _unmutedOutputVolume = mainMixer.outputVolume;
    mainMixer.outputVolume = 0.0F;
    _muted = YES;
    return;
  }
  mainMixer.outputVolume = _unmutedOutputVolume;
  _muted = NO;
}

- (BOOL)pausePlayback {
  if (_stopped || _constructionError != nil) {
    return NO;
  }
  if (_paused) {
    return YES;
  }
  BOOL manualRendering = NO;
#if defined(LF_AUDIO_OUTPUT_TESTING)
  manualRendering = _manualRendering;
#endif
  if (_started && !manualRendering) {
    [_player pause];
    [_engine pause];
  }
  _paused = YES;
  return YES;
}

- (BOOL)resumePlayback:(NSError **)error {
  if (error != NULL) {
    *error = nil;
  }
  if (_stopped || _constructionError != nil || _engine == nil ||
      _player == nil) {
    if (error != NULL) {
      *error = _constructionError != nil ? _constructionError
                                         : lf_audio_error();
    }
    return NO;
  }
  if (!_paused) {
    return YES;
  }
#if defined(LF_AUDIO_OUTPUT_TESTING)
  if (_failNextResume) {
    _failNextResume = NO;
    if (error != NULL) {
      *error = [NSError
          errorWithDomain:LFAudioOutputErrorDomain
                     code:3
                 userInfo:@{
                   NSLocalizedDescriptionKey :
                       @"The test audio output rejected resume.",
                 }];
    }
    return NO;
  }
#endif
  if (_started && !_engine.isRunning &&
      ![_engine startAndReturnError:error]) {
    return NO;
  }
  if (_started) {
    BOOL manualRendering = NO;
#if defined(LF_AUDIO_OUTPUT_TESTING)
    manualRendering = _manualRendering;
#endif
    if (!manualRendering) {
      AVAudioTime *outputRenderTime = _engine.outputNode.lastRenderTime;
      if (outputRenderTime == nil || !outputRenderTime.isSampleTimeValid) {
        _playerNeedsResume = YES;
        _paused = NO;
        return YES;
      }
    }
    if (!manualRendering) {
      @try {
        [_player play];
      } @catch (NSException *exception) {
        [_engine pause];
        if (error != NULL) {
          *error = [NSError
              errorWithDomain:LFAudioOutputErrorDomain
                         code:4
                     userInfo:@{
                       NSLocalizedDescriptionKey :
                           exception.reason.length > 0U
                               ? exception.reason
                               : @"The audio player could not resume.",
                     }];
        }
        return NO;
      }
      _playerNeedsResume = NO;
    }
  }
  if (_muted) {
    _engine.mainMixerNode.outputVolume = 0.0F;
  }
  _paused = NO;
  return YES;
}

- (BOOL)resumePlayerWhenOutputReady {
  if (!_playerNeedsResume) {
    return YES;
  }
  BOOL manualRendering = NO;
#if defined(LF_AUDIO_OUTPUT_TESTING)
  manualRendering = _manualRendering;
#endif
  if (!manualRendering) {
    AVAudioTime *outputRenderTime = _engine.outputNode.lastRenderTime;
    if (outputRenderTime == nil || !outputRenderTime.isSampleTimeValid) {
      return YES;
    }
  }
  @try {
    [_player play];
  } @catch (NSException *exception) {
    (void)exception;
    [_engine pause];
    return NO;
  }
  _playerNeedsResume = NO;
  return YES;
}

- (BOOL)checkCallbackAtomics {
  if (_atomicsChecked) {
    return _lockFree;
  }
  BOOL allLockFree = YES;
  const size_t count = lf_audio_buffer_pool_callback_atomic_count();
  for (size_t index = 0U; index < count; ++index) {
    const BOOL actual =
        lf_audio_buffer_pool_callback_atomic_is_lock_free(
            &_callbackState->pool, index)
            ? YES
            : NO;
    BOOL accepted = actual;
#if defined(LF_AUDIO_OUTPUT_TESTING)
    if (_lockFreeCheckOverride != nil) {
      accepted = _lockFreeCheckOverride((NSUInteger)index, actual);
    }
#endif
    if (!accepted) {
      allLockFree = NO;
    }
  }
  _atomicsChecked = YES;
  _lockFree = allLockFree;
  return _lockFree;
}

- (BOOL)startEngineAndPlayer {
  if (_constructionError != nil || _stopped || _engine == nil ||
      _player == nil || ![self checkCallbackAtomics]) {
    if (_constructionError == nil) {
      _constructionError = lf_audio_error();
    }
    return NO;
  }
  if (_started) {
    return YES;
  }
  if (!_engine.isRunning) {
    [_engine prepare];
    if (![_engine startAndReturnError:nil]) {
      _constructionError = lf_audio_error();
      return NO;
    }
  }
  BOOL manualRendering = NO;
#if defined(LF_AUDIO_OUTPUT_TESTING)
  manualRendering = _manualRendering;
#endif
  if (!manualRendering) {
    AVAudioFormat *outputFormat = [_engine.outputNode outputFormatForBus:0U];
    if (outputFormat == nil || !isfinite(outputFormat.sampleRate) ||
        outputFormat.sampleRate <= 0.0 || outputFormat.channelCount == 0U) {
      [_engine stop];
      _constructionError = lf_audio_error();
      return NO;
    }
    _outputSampleRate = outputFormat.sampleRate;
    _outputChannels = outputFormat.channelCount;
    _outputFormatValid = YES;

    // startAndReturnError starts the device, but the first device render can
    // arrive afterward. AVAudioPlayerNode.play may throw until that I/O cycle
    // has occurred, so keep the primed buffers queued and retry on the next
    // guest audio submission after the output node publishes a render time.
    AVAudioTime *outputRenderTime = _engine.outputNode.lastRenderTime;
    if (outputRenderTime == nil || !outputRenderTime.isSampleTimeValid) {
      return YES;
    }
  }
  if (_muted) {
    _engine.mainMixerNode.outputVolume = 0.0F;
  }
  @try {
    [_player play];
  } @catch (NSException *exception) {
    _constructionError = [NSError
        errorWithDomain:LFAudioOutputErrorDomain
                   code:2
               userInfo:@{
                 NSLocalizedDescriptionKey :
                     exception.reason.length > 0U ? exception.reason
                                                 : @"The audio player could not start.",
               }];
    [_engine stop];
    return NO;
  }
  _engineStartedNanoseconds = lf_audio_monotonic_nanoseconds();
  _started = YES;
  return YES;
}

- (BOOL)scheduleSamples:(const int16_t *)samples count:(size_t)sampleCount {
  return [self scheduleSamples:samples count:sampleCount matchNESInterval:NO];
}

- (BOOL)scheduleNESFrameSamples:(const int16_t *)samples count:(size_t)sampleCount {
  if (_channelCount != 1U || _maximumSampleCount != LFNESSampleCapacity ||
      (sampleCount != 798U && sampleCount != LFNESSampleCapacity)) {
    return NO;
  }
  return [self scheduleSamples:samples count:sampleCount matchNESInterval:YES];
}

- (BOOL)scheduleSamples:(const int16_t *)samples count:(size_t)sampleCount
       matchNESInterval:(BOOL)matchNESInterval {
  if (sampleCount == 0U) {
    return YES;
  }
  if (_stopped || _constructionError != nil || samples == NULL ||
      sampleCount > (size_t)_maximumSampleCount ||
      sampleCount % (size_t)_channelCount != 0U ||
      _callbackState == nil || _player == nil) {
    return NO;
  }
  if (![self resumePlayerWhenOutputReady]) {
    return NO;
  }

  if (!lf_audio_buffer_pool_schedule_begin(&_callbackState->pool)) {
    return NO;
  }

  lf_audio_buffer_token token = {0U, 0U, 0U};
  const size_t frameCount = matchNESInterval ? LFNESPresentationFrames
                                             : sampleCount / (size_t)_channelCount;
  const lf_audio_buffer_claim_result claim = lf_audio_buffer_pool_claim(
      &_callbackState->pool, frameCount, &token);
  if (claim == LF_AUDIO_BUFFER_DROPPED) {
    _hasPreviousNESSample = NO;
    lf_audio_buffer_pool_schedule_end(&_callbackState->pool);
    BOOL manualRendering = NO;
#if defined(LF_AUDIO_OUTPUT_TESTING)
    manualRendering = _manualRendering;
#endif
    if (!manualRendering && !_started &&
        _buffersScheduled >= LFAudioOutputPoolPrimeCount &&
        ![self startEngineAndPlayer]) {
      return NO;
    }
    return YES;
  }
  if (claim != LF_AUDIO_BUFFER_CLAIMED) {
    lf_audio_buffer_pool_schedule_end(&_callbackState->pool);
    return NO;
  }

  AVAudioPCMBuffer *buffer = _buffers[token.slot];
  if (matchNESInterval) {
    // Linear interpolation carries one input sample across packets. The
    // integer phase spans precisely one packet every 800 output frames.
    const int16_t previous =
        _hasPreviousNESSample ? _previousNESSample : samples[0];
    float *output = buffer.floatChannelData[0];
    for (size_t frame = 0U; frame < LFNESPresentationFrames; ++frame) {
      const size_t phase = frame * sampleCount;
      const size_t index = phase / LFNESPresentationFrames;
      const float fraction =
          (float)(phase % LFNESPresentationFrames) / (float)LFNESPresentationFrames;
      const float left = index == 0U ? previous : samples[index - 1U];
      const float sample = left + fraction * ((float)samples[index] - left);
      output[frame] = sample / 32768.0F;
    }
    _previousNESSample = samples[sampleCount - 1U];
  } else {
    for (size_t frame = 0U; frame < frameCount; ++frame) {
      for (uint32_t channel = 0U; channel < _channelCount; ++channel) {
        const size_t sampleIndex = frame * (size_t)_channelCount + channel;
        buffer.floatChannelData[channel][frame] =
            (float)samples[sampleIndex] / 32768.0F;
      }
    }
  }
  _hasPreviousNESSample = matchNESInterval;
  buffer.frameLength = (AVAudioFrameCount)frameCount;

  BOOL observePlayback = NO;
#if defined(LF_AUDIO_OUTPUT_TESTING)
  observePlayback = _requirePlaybackEvidence && !_playbackMarkerScheduled;
#endif
  const AVAudioPlayerNodeCompletionCallbackType callbackType =
      observePlayback ? AVAudioPlayerNodeCompletionDataPlayedBack
                      : AVAudioPlayerNodeCompletionDataConsumed;
  LFAudioOutputCallbackState *callbackState = _callbackState;
#if defined(LF_AUDIO_OUTPUT_TESTING)
  LFAudioCompletionCallbackHook completionCallbackHook =
      _completionCallbackHook;
#endif
  lf_audio_buffer_pool_callback_scheduled(&callbackState->pool);
  [_player scheduleBuffer:buffer
                   atTime:nil
                  options:0U
    completionCallbackType:callbackType
          completionHandler:^(
              AVAudioPlayerNodeCompletionCallbackType completedType) {
            (void)completedType;
#if defined(LF_AUDIO_OUTPUT_TESTING)
            if (completionCallbackHook != nil) {
              completionCallbackHook();
            }
#endif
            if (lf_audio_buffer_pool_callback_begin(&callbackState->pool)) {
              (void)lf_audio_buffer_pool_retire(&callbackState->pool, token,
                                                observePlayback);
              lf_audio_buffer_pool_callback_end(&callbackState->pool);
            }
            lf_audio_buffer_pool_callback_finished(&callbackState->pool);
          }];
  lf_audio_buffer_pool_schedule_end(&_callbackState->pool);

  if (observePlayback) {
#if defined(LF_AUDIO_OUTPUT_TESTING)
    _playbackMarkerScheduled = YES;
#endif
  }
  if (_firstScheduledNanoseconds == 0U) {
    _firstScheduledNanoseconds = lf_audio_monotonic_nanoseconds();
  }
  ++_buffersScheduled;
  BOOL manualRendering = NO;
#if defined(LF_AUDIO_OUTPUT_TESTING)
  manualRendering = _manualRendering;
#endif
  if (!manualRendering && !_started &&
      _buffersScheduled >= LFAudioOutputPoolPrimeCount &&
      ![self startEngineAndPlayer]) {
    return NO;
  }
  return YES;
}

#if defined(LF_AUDIO_OUTPUT_TESTING)
- (BOOL)startManualRendering {
  if (!_manualRendering) {
    return NO;
  }
  return [self startEngineAndPlayer];
}

- (BOOL)renderManualFrames:(AVAudioFrameCount)frameCount
                  toBuffer:(AVAudioPCMBuffer *)buffer
                     error:(NSError **)error {
  if (_paused) {
    if (error != NULL) {
      *error = [NSError
          errorWithDomain:LFAudioOutputErrorDomain
                     code:5
                 userInfo:@{
                   NSLocalizedDescriptionKey : @"Audio output is paused.",
                 }];
    }
    return NO;
  }
  if (!_manualRendering || !_started || buffer == nil ||
      frameCount == 0U || frameCount > buffer.frameCapacity ||
      (size_t)frameCount > _maximumRenderFrames) {
    if (error != NULL) {
      *error = lf_audio_error();
    }
    return NO;
  }
  const AVAudioEngineManualRenderingStatus status =
      [_engine renderOffline:frameCount toBuffer:buffer error:error];
  return status == AVAudioEngineManualRenderingStatusSuccess;
}
#endif

- (void)disarm {
  if (_callbackState != nil) {
    lf_audio_buffer_pool_disarm(&_callbackState->pool);
  }
}

- (BOOL)stop {
  if (_stopped) {
    return _playerStopped && _engineStopped && _callbacksQuiescent;
  }
  [self disarm];
  if (_player != nil) {
    [_player stop];
#if defined(LF_AUDIO_OUTPUT_TESTING)
    _playerStopped = [self playerStoppedPostconditionForIsPlaying:
                                 _player.isPlaying];
#else
    _playerStopped = !_player.isPlaying;
#endif
  } else {
    _playerStopped = YES;
  }
  if (_engine != nil) {
    [_engine stop];
#if defined(LF_AUDIO_OUTPUT_TESTING)
    _engineStopped = [self engineStoppedPostconditionForIsRunning:
                                 _engine.isRunning];
#else
    _engineStopped = !_engine.isRunning;
#endif
  } else {
    _engineStopped = YES;
  }

  if (_callbackState != nil) {
    lf_audio_buffer_pool_disable_callbacks(&_callbackState->pool);
    while (lf_audio_buffer_pool_callbacks_pending(
               &_callbackState->pool) != 0U ||
           lf_audio_buffer_pool_callbacks_in_flight(
               &_callbackState->pool) != 0U) {
      (void)sched_yield();
    }
    _callbacksQuiescent = lf_audio_buffer_pool_reconcile_stopped(
        &_callbackState->pool);
  } else {
    _callbacksQuiescent = YES;
  }
  _stopped = YES;
  _hasPreviousNESSample = NO;
  return _playerStopped && _engineStopped && _callbacksQuiescent;
}

#if defined(LF_AUDIO_OUTPUT_TESTING)
- (BOOL)hasDataPlayedBack {
  return _callbackState != nil &&
         lf_audio_buffer_pool_data_played_back(&_callbackState->pool) > 0U;
}

- (void)failNextResumeForTesting {
  _failNextResume = YES;
}

- (void)setCompletionCallbackHookForTesting:
    (LFAudioCompletionCallbackHook)hook {
  _completionCallbackHook = [hook copy];
}

- (LFAudioOutputEvidence)evidence {
  LFAudioOutputEvidence result = {
      .outputSampleRate = 0.0,
      .outputChannels = 0U,
      .dataPlayedBackCount = 0U,
      .outstandingBuffers = 0U,
      .pendingCallbacks = 0U,
      .droppedPackets = 0U,
      .primeDelayMilliseconds = 0U,
      .lockFree = false,
      .outputFormatValid = false,
      .playerStopped = false,
      .engineStopped = false,
      .callbacksQuiescent = false,
  };
  if (_callbackState != nil) {
    result.dataPlayedBackCount = (uint64_t)lf_audio_buffer_pool_data_played_back(
        &_callbackState->pool);
    result.outstandingBuffers =
        (uint64_t)lf_audio_buffer_pool_outstanding(&_callbackState->pool);
    result.pendingCallbacks =
        (uint64_t)lf_audio_buffer_pool_callbacks_pending(&_callbackState->pool);
    result.droppedPackets =
        (uint64_t)lf_audio_buffer_pool_dropped_packets(&_callbackState->pool);
  }
  result.outputSampleRate = _outputSampleRate;
  result.outputChannels = _outputChannels;
  if (_firstScheduledNanoseconds != 0U &&
      _engineStartedNanoseconds >= _firstScheduledNanoseconds) {
    result.primeDelayMilliseconds =
        (_engineStartedNanoseconds - _firstScheduledNanoseconds) /
        UINT64_C(1000000);
  }
  result.lockFree = _atomicsChecked && _lockFree;
  result.outputFormatValid = _outputFormatValid;
  result.playerStopped = _playerStopped;
  result.engineStopped = _engineStopped;
  result.callbacksQuiescent = _callbacksQuiescent;
  return result;
}

- (NSString *)liveEvidenceMarker {
  const LFAudioOutputEvidence result = [self evidence];
  if (!_stopped || !result.lockFree || !result.outputFormatValid ||
      result.outputSampleRate <= 0.0 || result.outputChannels == 0U ||
      result.dataPlayedBackCount == 0U || !result.playerStopped ||
      !result.engineStopped || !result.callbacksQuiescent) {
    return nil;
  }
  return [NSString
      stringWithFormat:
          @"installed_macos_host: audio=system source=s16-native,mono,48000 "
           "output-rate=%.0f output-channels=%u dataPlayedBack=%llu "
           "pool-drops=%llu prime-delay-ms=%llu player-stopped=true "
           "engine-stopped=true result=pass\n",
          result.outputSampleRate, result.outputChannels,
          (unsigned long long)result.dataPlayedBackCount,
          (unsigned long long)result.droppedPackets,
          (unsigned long long)result.primeDelayMilliseconds];
}

- (AVAudioFormat *)sourceFormat {
  return _sourceFormat;
}

- (AVAudioFormat *)engineFormat {
  return _engineFormat;
}

- (BOOL)playerStoppedPostconditionForIsPlaying:(BOOL)isPlaying {
  return !isPlaying;
}

- (BOOL)engineStoppedPostconditionForIsRunning:(BOOL)isRunning {
  return !isRunning;
}
#endif

@end
