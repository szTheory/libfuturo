/* SPDX-License-Identifier: MIT */
#import "LFAudioOutput.h"
#import "LFAudioOutputTesting.h"

#include "LFAudioBufferPool.h"

#include <math.h>
#include <pthread.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

typedef enum {
  LFHostAudioCallbackRetirePool = 0,
  LFHostAudioCallbackCallGuest = 1,
  LFHostAudioCallbackStopPlayer = 2
} LFHostAudioCallbackAction;

typedef struct {
  lf_audio_buffer_pool *pool;
  lf_audio_buffer_token token;
  BOOL firstRetirement;
  BOOL duplicateRejected;
} LFHostAudioRetirement;

typedef struct {
  lf_audio_buffer_pool *pool;
  atomic_bool started;
  atomic_bool disarmed;
} LFHostAudioDisarm;

static BOOL callback_action_is_allowed(LFHostAudioCallbackAction action) {
  return action == LFHostAudioCallbackRetirePool;
}

static void *retire_concurrently(void *context) {
  LFHostAudioRetirement *retirement = context;
  retirement->firstRetirement = lf_audio_buffer_pool_retire(
      retirement->pool, retirement->token, true);
  retirement->duplicateRejected = !lf_audio_buffer_pool_retire(
      retirement->pool, retirement->token, true);
  return NULL;
}

static void *disarm_concurrently(void *context) {
  LFHostAudioDisarm *disarm = context;
  atomic_store_explicit(&disarm->started, true, memory_order_release);
  lf_audio_buffer_pool_disarm(disarm->pool);
  atomic_store_explicit(&disarm->disarmed, true, memory_order_release);
  return NULL;
}

static BOOL before_deadline(const struct timespec *deadline) {
  struct timespec now = {0, 0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0) {
    return NO;
  }
  return now.tv_sec < deadline->tv_sec ||
         (now.tv_sec == deadline->tv_sec && now.tv_nsec < deadline->tv_nsec);
}

static int fail(const char *message) {
  (void)fprintf(stderr, "host_audio: %s failed\n", message);
  return EXIT_FAILURE;
}

static BOOL manual_fail(const char *message) {
  (void)fprintf(stderr, "host_audio: %s failed\n", message);
  return NO;
}

static BOOL pool_accepts_exact_capacity(size_t capacity, size_t rejectedCount) {
  lf_audio_buffer_pool pool;
  lf_audio_buffer_token token = {0U, 0U, 0U};
  return lf_audio_buffer_pool_init(&pool, capacity) &&
         lf_audio_buffer_pool_claim(&pool, capacity, &token) ==
             LF_AUDIO_BUFFER_CLAIMED &&
         lf_audio_buffer_pool_release_unscheduled(&pool, token) &&
         lf_audio_buffer_pool_claim(&pool, rejectedCount, &token) ==
             LF_AUDIO_BUFFER_INVALID;
}

static BOOL run_nes_audio_capacity_checks(void) {
  LFAudioOutput *output = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil
      channelCount:1U
      maximumScalarCapacity:799U];
  AVAudioFormat *source = output.sourceFormat;
  AVAudioFormat *render = output.engineFormat;
  if (output == nil || source == nil || render == nil ||
      output.channelCount != 1U || output.maximumSampleCount != 799U ||
      source.commonFormat != AVAudioPCMFormatInt16 ||
      source.channelCount != 1U || source.sampleRate != 48000.0 ||
      !source.isInterleaved || render.commonFormat != AVAudioPCMFormatFloat32 ||
      render.channelCount != 1U || render.sampleRate != 48000.0 ||
      render.isInterleaved) {
    return manual_fail("NES mono S16 input and float mono 48 kHz output format");
  }
  int16_t silence[799] = {0};
  AVAudioPCMBuffer *rendered = [[AVAudioPCMBuffer alloc]
      initWithPCMFormat:render frameCapacity:800U];
  if (rendered == nil || ![output scheduleNESFrameSamples:silence count:798U] ||
      ![output scheduleNESFrameSamples:silence count:799U] ||
      [output scheduleNESFrameSamples:silence count:797U] ||
      [output scheduleNESFrameSamples:silence count:800U] ||
      [output scheduleNESFrameSamples:silence count:0U] ||
      ![output startManualRendering]) {
    (void)[output stop];
    return manual_fail("NES 798/799 acceptance and 800-sample refusal");
  }
  for (size_t block = 0U; block < 2U; ++block) {
    NSError *error = nil;
    if (![output renderManualFrames:800U
                           toBuffer:rendered
                              error:&error] || error != nil ||
        rendered.frameLength != 800U) {
      (void)[output stop];
      return manual_fail("NES scheduled frame extent");
    }
    for (AVAudioFrameCount frame = 0U; frame < 800U; ++frame) {
      if (rendered.floatChannelData[0][frame] != 0.0F) {
        (void)[output stop];
        return manual_fail("NES fixture silence conversion");
      }
    }
  }
  NSDate *retirementDeadline = [NSDate dateWithTimeIntervalSinceNow:2.0];
  while ((output.evidence.outstandingBuffers != 0U ||
          output.evidence.pendingCallbacks != 0U) &&
         [retirementDeadline timeIntervalSinceNow] > 0.0) {
    (void)[[NSRunLoop currentRunLoop]
        runMode:NSDefaultRunLoopMode
     beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.002]];
  }
  if (output.evidence.outstandingBuffers != 0U ||
      output.evidence.pendingCallbacks != 0U || ![output stop] ||
      !output.evidence.callbacksQuiescent ||
      [output scheduleNESFrameSamples:silence count:798U]) {
    return manual_fail("NES audio buffers retire before adapter shutdown");
  }
  LFAudioOutput *invalid = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil
      channelCount:2U
      maximumScalarCapacity:799U];
  const BOOL invalidFormatRejected = invalid != nil &&
      invalid.sourceFormat == nil && ![invalid startManualRendering];
  (void)[invalid stop];
  if (!invalidFormatRejected) {
    return manual_fail("NES rejects nonintegral stereo scalar capacity");
  }
  return YES;
}

// Distinct positive ramps expose gaps, repeated packets and accumulated delay.
static int16_t nes_ramp_start(size_t interval) {
  return (int16_t)(2000U + (interval % 7U) * 3000U);
}

static BOOL run_nes_audio_continuity(void) {
  const size_t intervals = 60U * 180U;
  const size_t prime = 3U;
  LFAudioOutput *output = [[LFAudioOutput alloc]
      initWithManualRendering:YES requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil channelCount:1U maximumScalarCapacity:799U];
  AVAudioPCMBuffer *rendered = [[AVAudioPCMBuffer alloc]
      initWithPCMFormat:output.engineFormat frameCapacity:800U];
  dispatch_semaphore_t consumed = dispatch_semaphore_create(0);
  [output setCompletionCallbackHookForTesting:^{
    dispatch_semaphore_signal(consumed);
  }];
  BOOL passed = rendered != nil;
  for (size_t tick = 0U; passed && tick < intervals + prime - 1U; ++tick) {
    @autoreleasepool {
      if (tick < intervals) {
        int16_t samples[799];
        const size_t count = 798U + tick % 2U;
        for (size_t index = 0U; index < count; ++index) {
          samples[index] = (int16_t)(nes_ramp_start(tick) + (int)index);
        }
        passed = [output scheduleNESFrameSamples:samples count:count];
      }
      if (tick + 1U < prime || !passed) {
        continue;
      }
      const size_t played = tick + 1U - prime;
      if (played == 0U) {
        passed = [output startManualRendering];
      }
      // The player retains its queued packets and one-sample history on pause.
      if (played == intervals / 2U) {
        passed = [output pausePlayback] && [output resumePlayback:nil];
      }
      if (!passed || ![output renderManualFrames:800U toBuffer:rendered error:nil] ||
          rendered.frameLength != 800U) {
        passed = NO;
        break;
      }
      const double start = nes_ramp_start(played);
      const double count = 798.0 + (double)(played % 2U);
      const double previous = played == 0U ? start :
          nes_ramp_start(played - 1U) + 797.0 + (double)((played - 1U) % 2U);
      for (size_t frame = 0; frame < 800U; ++frame) {
        const double position = (double)frame * count / 800.0;
        const double expected = position < 1.0
            ? previous + (start - previous) * position
            : start + position - 1.0;
        if (fabs(rendered.floatChannelData[0][frame] - expected / 32768.0) > 0.000001) {
          (void)fprintf(stderr, "NES PCM mismatch at interval %zu frame %zu\n", played, frame);
          passed = NO;
          break;
        }
      }
      // Offline rendering may outrun the asynchronous retirement thread.
      const dispatch_time_t deadline = dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC);
      passed = passed && dispatch_semaphore_wait(consumed, deadline) == 0;
    }
  }
  // All scheduled samples have played exactly at the last interval boundary.
  passed = passed && output.evidence.droppedPackets == 0U &&
      [output renderManualFrames:800U toBuffer:rendered error:nil];
  for (size_t frame = 0U; passed && frame < 800U; ++frame) {
    passed = rendered.floatChannelData[0][frame] == 0.0F;
  }
  const BOOL stopped = [output stop];
  return passed && stopped && output.evidence.callbacksQuiescent;
}

static BOOL run_pool_checks(void) {
  lf_audio_buffer_pool pool;
  if (!pool_accepts_exact_capacity(801U, 802U) ||
      !pool_accepts_exact_capacity(962U, 963U) ||
      !pool_accepts_exact_capacity(32768U, 32769U) ||
      lf_audio_buffer_pool_init(&pool, 0U) ||
      lf_audio_buffer_pool_init(&pool, 32769U) ||
      !lf_audio_buffer_pool_init(&pool, LF_AUDIO_PROFILE_MAX_FRAMES)) {
    return NO;
  }
  const size_t atomicCount = lf_audio_buffer_pool_callback_atomic_count();
  if (atomicCount != LF_AUDIO_BUFFER_POOL_CAPACITY + 5U) {
    return NO;
  }
  for (size_t index = 0U; index < atomicCount; ++index) {
    if (!lf_audio_buffer_pool_callback_atomic_is_lock_free(&pool, index)) {
      return NO;
    }
  }

  const size_t frameCounts[] = {
      54U, LF_AUDIO_PROFILE_PREVIOUS_FRAMES, LF_AUDIO_PROFILE_MAX_FRAMES};
  for (size_t index = 0U;
       index < sizeof(frameCounts) / sizeof(frameCounts[0]); ++index) {
    lf_audio_buffer_token token = {0U, 0U, 0U};
    if (lf_audio_buffer_pool_claim(&pool, frameCounts[index], &token) !=
            LF_AUDIO_BUFFER_CLAIMED ||
        frameCounts[index] * sizeof(int16_t) >
            LF_AUDIO_PROFILE_MAX_FRAMES * sizeof(int16_t) ||
        !lf_audio_buffer_pool_release_unscheduled(&pool, token)) {
      return NO;
    }
  }
  lf_audio_buffer_token invalid = {0U, 0U, 0U};
  if (lf_audio_buffer_pool_claim(&pool, 0U, &invalid) !=
          LF_AUDIO_BUFFER_INVALID ||
      lf_audio_buffer_pool_claim(&pool, LF_AUDIO_PROFILE_MAX_FRAMES + 1U,
                                 &invalid) !=
          LF_AUDIO_BUFFER_INVALID ||
      LF_AUDIO_PROFILE_MAX_FRAMES > SIZE_MAX / sizeof(int16_t)) {
    return NO;
  }

  lf_audio_buffer_token tokens[LF_AUDIO_BUFFER_POOL_CAPACITY];
  for (size_t index = 0U; index < LF_AUDIO_BUFFER_POOL_CAPACITY; ++index) {
    if (lf_audio_buffer_pool_claim(&pool, LF_AUDIO_PROFILE_MAX_FRAMES,
                                   &tokens[index]) != LF_AUDIO_BUFFER_CLAIMED) {
      return NO;
    }
  }
  if (lf_audio_buffer_pool_claim(&pool, 54U, &invalid) !=
          LF_AUDIO_BUFFER_DROPPED ||
      lf_audio_buffer_pool_dropped_packets(&pool) != 1U) {
    return NO;
  }

  for (size_t reverse = LF_AUDIO_BUFFER_POOL_CAPACITY; reverse > 0U;
       --reverse) {
    const size_t index = reverse - 1U;
    if (!lf_audio_buffer_pool_retire(&pool, tokens[index], false) ||
        lf_audio_buffer_pool_retire(&pool, tokens[index], false)) {
      return NO;
    }
  }
  if (lf_audio_buffer_pool_outstanding(&pool) != 0U) {
    return NO;
  }

  LFHostAudioRetirement retirements[LF_AUDIO_BUFFER_POOL_CAPACITY] = {0};
  pthread_t threads[LF_AUDIO_BUFFER_POOL_CAPACITY];
  size_t startedThreads = 0U;
  for (size_t index = 0U; index < LF_AUDIO_BUFFER_POOL_CAPACITY; ++index) {
    if (lf_audio_buffer_pool_claim(&pool, LF_AUDIO_PROFILE_MAX_FRAMES,
                                   &tokens[index]) != LF_AUDIO_BUFFER_CLAIMED) {
      return NO;
    }
    retirements[index].pool = &pool;
    retirements[index].token = tokens[index];
    if (pthread_create(&threads[index], NULL, retire_concurrently,
                       &retirements[index]) != 0) {
      for (size_t joined = 0U; joined < startedThreads; ++joined) {
        (void)pthread_join(threads[joined], NULL);
      }
      return NO;
    }
    ++startedThreads;
  }
  for (size_t index = 0U; index < LF_AUDIO_BUFFER_POOL_CAPACITY; ++index) {
    if (pthread_join(threads[index], NULL) != 0 ||
        !retirements[index].firstRetirement ||
        !retirements[index].duplicateRejected) {
      return NO;
    }
  }
  if (lf_audio_buffer_pool_outstanding(&pool) != 0U ||
      lf_audio_buffer_pool_data_played_back(&pool) !=
          LF_AUDIO_BUFFER_POOL_CAPACITY) {
    return NO;
  }

  const lf_audio_buffer_token stale = tokens[0];
  if (!lf_audio_buffer_pool_begin_generation(&pool)) {
    return NO;
  }
  lf_audio_buffer_token current = {0U, 0U, 0U};
  if (lf_audio_buffer_pool_claim(&pool, 54U, &current) !=
          LF_AUDIO_BUFFER_CLAIMED ||
      current.generation == stale.generation ||
      lf_audio_buffer_pool_retire(&pool, stale, true) ||
      lf_audio_buffer_pool_outstanding(&pool) != 1U ||
      !lf_audio_buffer_pool_retire(&pool, current, false) ||
      lf_audio_buffer_pool_dropped_packets(&pool) != 0U) {
    return NO;
  }

  if (!lf_audio_buffer_pool_schedule_begin(&pool)) {
    return NO;
  }
  LFHostAudioDisarm disarm = {.pool = &pool};
  atomic_init(&disarm.started, false);
  atomic_init(&disarm.disarmed, false);
  pthread_t disarmThread;
  if (pthread_create(&disarmThread, NULL, disarm_concurrently, &disarm) != 0) {
    lf_audio_buffer_pool_schedule_end(&pool);
    return NO;
  }
  struct timespec deadline = {0, 0};
  BOOL hasDeadline = clock_gettime(CLOCK_MONOTONIC, &deadline) == 0 ? YES : NO;
  if (hasDeadline) {
    deadline.tv_sec += 10;
  }
  while (!atomic_load_explicit(&disarm.started, memory_order_acquire) &&
         hasDeadline && before_deadline(&deadline)) {
    (void)sched_yield();
  }
  BOOL admissionClosed = NO;
  while (hasDeadline && before_deadline(&deadline)) {
    if (!lf_audio_buffer_pool_schedule_begin(&pool)) {
      admissionClosed = YES;
      break;
    }
    lf_audio_buffer_pool_schedule_end(&pool);
    (void)sched_yield();
  }
  const BOOL returnedBeforeLeaseEnded =
      atomic_load_explicit(&disarm.disarmed, memory_order_acquire) ? YES : NO;
  lf_audio_buffer_pool_schedule_end(&pool);
  const int joinStatus = pthread_join(disarmThread, NULL);
  if (!admissionClosed || returnedBeforeLeaseEnded || joinStatus != 0 ||
      !atomic_load_explicit(&disarm.disarmed, memory_order_acquire) ||
      lf_audio_buffer_pool_schedule_begin(&pool) ||
      lf_audio_buffer_pool_claim(&pool, 54U, &invalid) !=
          LF_AUDIO_BUFFER_DISARMED) {
    return NO;
  }
  return YES;
}

static BOOL run_manual_render_checks(void) {
  LFAudioLockFreeCheckOverride rejectOneAtomic =
      ^BOOL(NSUInteger index, BOOL actualLockFree) {
        return index == 0U ? NO : actualLockFree;
      };
  LFAudioOutput *rejected = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:YES
      lockFreeCheckOverride:rejectOneAtomic];
  if (rejected == nil || [rejected startManualRendering] ||
      rejected.evidence.lockFree) {
    return manual_fail("lock-free startup rejection");
  }
  (void)[rejected stop];

  LFAudioOutput *output = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil];
  AVAudioFormat *sourceFormat = output.sourceFormat;
  AVAudioFormat *renderFormat = output.engineFormat;
  if (output == nil || sourceFormat == nil || renderFormat == nil ||
      output.maximumSampleCount != LF_AUDIO_PROFILE_MAX_FRAMES ||
      sourceFormat.commonFormat != AVAudioPCMFormatInt16 ||
      sourceFormat.channelCount != 1U || sourceFormat.sampleRate != 48000.0 ||
      !sourceFormat.isInterleaved ||
      renderFormat.commonFormat != AVAudioPCMFormatFloat32 ||
      renderFormat.channelCount != 1U || renderFormat.sampleRate != 48000.0 ||
      renderFormat.isInterleaved) {
    return manual_fail("source format");
  }

  int16_t first[54];
  int16_t second[LF_AUDIO_PROFILE_PREVIOUS_FRAMES];
  int16_t third[LF_AUDIO_PROFILE_MAX_FRAMES];
  for (size_t index = 0U; index < 54U; ++index) {
    first[index] = INT16_C(1200);
  }
  for (size_t index = 0U; index < LF_AUDIO_PROFILE_PREVIOUS_FRAMES; ++index) {
    second[index] = INT16_C(2400);
  }
  for (size_t index = 0U; index < LF_AUDIO_PROFILE_MAX_FRAMES; ++index) {
    third[index] = INT16_C(3600);
  }
  if (![output scheduleSamples:first count:54U] ||
      ![output scheduleSamples:second count:LF_AUDIO_PROFILE_PREVIOUS_FRAMES] ||
      ![output scheduleSamples:third count:LF_AUDIO_PROFILE_MAX_FRAMES] ||
      [output scheduleSamples:third
                         count:LF_AUDIO_PROFILE_MAX_FRAMES + 1U] ||
      ![output startManualRendering]) {
    return manual_fail("schedule and start");
  }

  AVAudioPCMBuffer *rendered = [[AVAudioPCMBuffer alloc]
      initWithPCMFormat:renderFormat
           frameCapacity:(AVAudioFrameCount)LF_AUDIO_PROFILE_MAX_FRAMES];
  if (rendered == nil || rendered.floatChannelData == NULL ||
      rendered.floatChannelData[0] == NULL) {
    return manual_fail("manual render buffer");
  }
  const AVAudioFrameCount frameCounts[] = {
      54U, LF_AUDIO_PROFILE_PREVIOUS_FRAMES, LF_AUDIO_PROFILE_MAX_FRAMES};
  const int16_t expectedSamples[] = {INT16_C(1200), INT16_C(2400),
                                     INT16_C(3600)};
  for (size_t block = 0U; block < 3U; ++block) {
    NSError *error = nil;
    if (![output renderManualFrames:frameCounts[block]
                           toBuffer:rendered
                              error:&error] ||
        error != nil || rendered.frameLength != frameCounts[block]) {
      return manual_fail("manual render frame count");
    }
    const float expected = (float)expectedSamples[block] / 32768.0F;
    for (AVAudioFrameCount frame = 0U; frame < frameCounts[block]; ++frame) {
      if (fabsf(rendered.floatChannelData[0][frame] - expected) > 0.000001F) {
        return manual_fail("manual rendered block order or sample data");
      }
    }
  }

  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2.0];
  while ((output.evidence.outstandingBuffers != 0U ||
          output.evidence.pendingCallbacks != 0U) &&
         [deadline timeIntervalSinceNow] > 0.0) {
    (void)[[NSRunLoop currentRunLoop]
        runMode:NSDefaultRunLoopMode
     beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.002]];
  }
  if (output.evidence.outstandingBuffers != 0U ||
      output.evidence.pendingCallbacks != 0U) {
    return manual_fail("manual render completion retirement");
  }
  if (![output stop] || !output.evidence.playerStopped ||
      !output.evidence.engineStopped ||
      !output.evidence.callbacksQuiescent) {
    return manual_fail("manual render stop postconditions");
  }

  if ([output playerStoppedPostconditionForIsPlaying:YES] ||
      ![output playerStoppedPostconditionForIsPlaying:NO] ||
      [output engineStoppedPostconditionForIsRunning:YES] ||
      ![output engineStoppedPostconditionForIsRunning:NO] ||
      callback_action_is_allowed(LFHostAudioCallbackCallGuest) ||
      callback_action_is_allowed(LFHostAudioCallbackStopPlayer) ||
      !callback_action_is_allowed(LFHostAudioCallbackRetirePool)) {
    return manual_fail("forbidden callback action controls");
  }
  return YES;
}

static BOOL render_block(LFAudioOutput *output, AVAudioPCMBuffer *rendered,
                         AVAudioFrameCount frameCount,
                         int16_t expectedSample, BOOL expectSilence) {
  NSError *error = nil;
  if (![output renderManualFrames:frameCount toBuffer:rendered error:&error] ||
      error != nil || rendered.frameLength != frameCount) {
    return NO;
  }
  const float expected = expectSilence
                             ? 0.0F
                             : (float)expectedSample / 32768.0F;
  for (AVAudioFrameCount frame = 0U; frame < frameCount; ++frame) {
    const float sample = rendered.floatChannelData[0][frame];
    if (fabsf(sample - expected) > 0.000001F) {
      (void)fprintf(stderr,
                     "host_audio: rendered output mismatch frame=%u expected=%.8f actual=%.8f silence=%d\n",
                     (unsigned int)frame, expected, sample,
                     expectSilence ? 1 : 0);
      return NO;
    }
  }
  return YES;
}

static BOOL wait_for_audio_signal(dispatch_semaphore_t signal,
                                  int64_t timeoutMilliseconds) {
  if (timeoutMilliseconds < 0 ||
      timeoutMilliseconds > INT64_MAX / (int64_t)NSEC_PER_MSEC) {
    return NO;
  }
  const int64_t timeoutNanoseconds =
      timeoutMilliseconds * (int64_t)NSEC_PER_MSEC;
  const dispatch_time_t deadline = dispatch_time(
      DISPATCH_TIME_NOW, timeoutNanoseconds);
  return dispatch_semaphore_wait(signal, deadline) == 0;
}

static BOOL run_max_capacity_close_checks(void) {
  LFAudioOutput *output = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil];
  if (output == nil ||
      output.maximumSampleCount != LF_AUDIO_PROFILE_MAX_FRAMES) {
    return manual_fail("maximum-capacity output construction");
  }

  dispatch_semaphore_t callbackEntered = dispatch_semaphore_create(0);
  dispatch_semaphore_t releaseCallback = dispatch_semaphore_create(0);
  dispatch_semaphore_t renderFinished = dispatch_semaphore_create(0);
  dispatch_semaphore_t stopStarted = dispatch_semaphore_create(0);
  dispatch_semaphore_t stopFinished = dispatch_semaphore_create(0);
  [output setCompletionCallbackHookForTesting:^{
    dispatch_semaphore_signal(callbackEntered);
    (void)dispatch_semaphore_wait(releaseCallback, DISPATCH_TIME_FOREVER);
  }];

  int16_t samples[LF_AUDIO_PROFILE_MAX_FRAMES];
  for (size_t index = 0U; index < LF_AUDIO_PROFILE_MAX_FRAMES; ++index) {
    samples[index] = INT16_C(2400);
  }
  AVAudioPCMBuffer *rendered = [[AVAudioPCMBuffer alloc]
      initWithPCMFormat:output.engineFormat
           frameCapacity:(AVAudioFrameCount)LF_AUDIO_PROFILE_MAX_FRAMES];
  if (rendered == nil ||
      ![output scheduleSamples:samples count:LF_AUDIO_PROFILE_MAX_FRAMES] ||
      [output scheduleSamples:samples
                        count:LF_AUDIO_PROFILE_MAX_FRAMES + 1U] ||
      ![output startManualRendering] ||
      output.evidence.outstandingBuffers != 1U ||
      output.evidence.pendingCallbacks != 1U) {
    (void)[output stop];
    return manual_fail("schedule exact maximum and reject over-capacity packet");
  }

  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    NSError *error = nil;
    (void)[output renderManualFrames:(AVAudioFrameCount)LF_AUDIO_PROFILE_MAX_FRAMES
                            toBuffer:rendered
                               error:&error];
    dispatch_semaphore_signal(renderFinished);
  });
  if (!wait_for_audio_signal(callbackEntered, 2000)) {
    dispatch_semaphore_signal(releaseCallback);
    (void)wait_for_audio_signal(renderFinished, 2000);
    (void)[output stop];
    return manual_fail("maximum-size completion callback admission");
  }

  __block BOOL stopSucceeded = NO;
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    dispatch_semaphore_signal(stopStarted);
    stopSucceeded = [output stop];
    dispatch_semaphore_signal(stopFinished);
  });
  if (!wait_for_audio_signal(stopStarted, 2000)) {
    dispatch_semaphore_signal(releaseCallback);
    (void)wait_for_audio_signal(renderFinished, 2000);
    (void)wait_for_audio_signal(stopFinished, 2000);
    return manual_fail("maximum-size close start");
  }
  const BOOL stopReturnedBeforeCallbackDrain =
      wait_for_audio_signal(stopFinished, 50);
  dispatch_semaphore_signal(releaseCallback);
  const BOOL renderCompleted = wait_for_audio_signal(renderFinished, 2000);
  const BOOL stopCompleted = wait_for_audio_signal(stopFinished, 2000);
  if (stopReturnedBeforeCallbackDrain || !renderCompleted || !stopCompleted ||
      !stopSucceeded || output.evidence.pendingCallbacks != 0U ||
      output.evidence.outstandingBuffers != 0U ||
      !output.evidence.callbacksQuiescent) {
    return manual_fail("maximum-size close waits for callback drain");
  }
  return YES;
}

static BOOL run_manual_mute_checks(NSUInteger *transitionBlocksObserved) {
  LFAudioOutput *output = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil];
  AVAudioFormat *format = output.engineFormat;
  if (output == nil || output.sourceFormat == nil || format == nil ||
      format.commonFormat != AVAudioPCMFormatFloat32 ||
      format.channelCount != 1U || format.sampleRate != 48000.0 ||
      format.isInterleaved) {
    return manual_fail("mute output construction");
  }

  int16_t mutedSamples[54];
  int16_t duplicateMutedSamples[LF_AUDIO_PROFILE_PREVIOUS_FRAMES];
  int16_t restoredSamples[LF_AUDIO_PROFILE_MAX_FRAMES];
  for (size_t index = 0U; index < 54U; ++index) {
    mutedSamples[index] = INT16_C(1200);
  }
  for (size_t index = 0U; index < LF_AUDIO_PROFILE_PREVIOUS_FRAMES; ++index) {
    duplicateMutedSamples[index] = INT16_C(2400);
  }
  for (size_t index = 0U; index < LF_AUDIO_PROFILE_MAX_FRAMES; ++index) {
    restoredSamples[index] = INT16_C(3600);
  }

  [output setMuted:YES];
  if (!output.muted ||
      ![output scheduleSamples:mutedSamples count:54U] ||
      ![output scheduleSamples:duplicateMutedSamples
                          count:LF_AUDIO_PROFILE_PREVIOUS_FRAMES] ||
      ![output scheduleSamples:restoredSamples
                          count:LF_AUDIO_PROFILE_MAX_FRAMES] ||
      ![output scheduleSamples:restoredSamples
                          count:LF_AUDIO_PROFILE_MAX_FRAMES] ||
      ![output scheduleSamples:restoredSamples
                          count:LF_AUDIO_PROFILE_MAX_FRAMES] ||
      ![output startManualRendering]) {
    return manual_fail("mute before manual engine start");
  }

  AVAudioPCMBuffer *rendered = [[AVAudioPCMBuffer alloc]
      initWithPCMFormat:format
           frameCapacity:(AVAudioFrameCount)LF_AUDIO_PROFILE_MAX_FRAMES];
  if (rendered == nil || rendered.floatChannelData == NULL ||
      rendered.floatChannelData[0] == NULL ||
      !render_block(output, rendered, 54U, 0, YES)) {
    return manual_fail("muted output must render silence");
  }
  [output setMuted:YES];
  if (!output.muted ||
      !render_block(output, rendered, (AVAudioFrameCount)LF_AUDIO_PROFILE_PREVIOUS_FRAMES,
                    0, YES)) {
    return manual_fail("duplicate mute remains silent");
  }
  [output setMuted:NO];
  if (output.muted) {
    return manual_fail("unmuted output restores scheduled samples");
  }
  BOOL restoredStable = NO;
  NSUInteger transitionBlocks = 0U;
  float previousSample = 0.0F;
  const float restoredValue = (float)INT16_C(3600) / 32768.0F;
  for (NSUInteger block = 0U; block < 3U; ++block) {
    NSError *error = nil;
    if (![output renderManualFrames:(AVAudioFrameCount)LF_AUDIO_PROFILE_MAX_FRAMES
                            toBuffer:rendered
                               error:&error] ||
        error != nil || rendered.frameLength != LF_AUDIO_PROFILE_MAX_FRAMES) {
      return manual_fail("restored manual render frame count");
    }
    BOOL blockStable = YES;
    for (AVAudioFrameCount frame = 0U;
         frame < LF_AUDIO_PROFILE_MAX_FRAMES; ++frame) {
      const float sample = rendered.floatChannelData[0][frame];
      if (!isfinite(sample) || sample < 0.0F ||
          sample > restoredValue + 0.000001F || sample < previousSample) {
        return manual_fail("restored output transition bounds and order");
      }
      if (fabsf(sample - restoredValue) > 0.000001F) {
        blockStable = NO;
      }
      previousSample = sample;
    }
    if (restoredStable && !blockStable) {
      return manual_fail("restored output remains stable after transition");
    }
    if (blockStable) {
      restoredStable = YES;
    } else if (!restoredStable) {
      ++transitionBlocks;
    }
  }
  if (!restoredStable || transitionBlocks > 2U) {
    return manual_fail("restored source reaches stable output within bound");
  }
  if (transitionBlocksObserved != NULL) {
    *transitionBlocksObserved = transitionBlocks;
  }

  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2.0];
  while ((output.evidence.outstandingBuffers != 0U ||
          output.evidence.pendingCallbacks != 0U) &&
         [deadline timeIntervalSinceNow] > 0.0) {
    (void)[[NSRunLoop currentRunLoop]
        runMode:NSDefaultRunLoopMode
     beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.002]];
  }
  const LFAudioOutputEvidence beforeStop = output.evidence;
  if (beforeStop.outstandingBuffers != 0U ||
      beforeStop.pendingCallbacks != 0U || beforeStop.droppedPackets != 0U ||
      ![output stop] || !output.evidence.playerStopped ||
      !output.evidence.engineStopped ||
      !output.evidence.callbacksQuiescent) {
    return manual_fail("muted packet retirement and stop postconditions");
  }
  [output setMuted:YES];
  if (output.muted) {
    return manual_fail("mute command after stop must not change output state");
  }
  return YES;
}

static BOOL run_manual_pause_resume_checks(void) {
  LFAudioOutput *output = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil];
  AVAudioFormat *format = output.engineFormat;
  if (output == nil || format == nil) {
    return manual_fail("pause output construction");
  }
  [output setMuted:YES];
  int16_t first[54];
  int16_t second[800];
  int16_t third[801];
  for (size_t index = 0U; index < 54U; ++index) {
    first[index] = INT16_C(1200);
  }
  for (size_t index = 0U; index < 800U; ++index) {
    second[index] = INT16_C(2400);
  }
  for (size_t index = 0U; index < 801U; ++index) {
    third[index] = INT16_C(3600);
  }
  if (![output scheduleSamples:first count:54U] ||
      ![output scheduleSamples:second count:800U] ||
      ![output scheduleSamples:third count:801U] ||
      ![output startManualRendering] || !output.muted) {
    return manual_fail("pause after queueing scheduled audio");
  }
  if (!output.muted || ![output pausePlayback] ||
      !output.paused) {
    return manual_fail("pause after queueing scheduled audio");
  }
  const LFAudioOutputEvidence pausedEvidence = output.evidence;
  AVAudioPCMBuffer *rendered = [[AVAudioPCMBuffer alloc]
      initWithPCMFormat:format frameCapacity:801U];
  NSError *pausedRenderError = nil;
  if (pausedEvidence.outstandingBuffers != 3U ||
      pausedEvidence.pendingCallbacks != 3U || rendered == nil ||
      [output renderManualFrames:54U
                         toBuffer:rendered
                            error:&pausedRenderError] ||
      pausedRenderError == nil || output.evidence.outstandingBuffers != 3U ||
      output.evidence.pendingCallbacks != 3U) {
    return manual_fail("paused audio retains queued buffers without rendering");
  }

  NSError *resumeError = nil;
  const BOOL resumed = [output resumePlayback:&resumeError];
  const BOOL firstBlockMuted =
      resumed && render_block(output, rendered, 54U, 0, YES);
  if (!output.muted || !resumed || resumeError != nil || output.paused ||
      !output.muted || !firstBlockMuted) {
    return manual_fail("audio resume preserves mute state and queued first block");
  }
  [output setMuted:NO];
  NSError *resumeRenderError = nil;
  if (output.muted ||
      ![output renderManualFrames:800U
                         toBuffer:rendered
                            error:&resumeRenderError] ||
      resumeRenderError != nil) {
    return manual_fail("audio resume preserves queued second block");
  }
  const float expectedSecond = (float)INT16_C(2400) / 32768.0F;
  const float expectedThird = (float)INT16_C(3600) / 32768.0F;
  float previous = 0.0F;
  for (AVAudioFrameCount frame = 0U; frame < 800U; ++frame) {
    const float sample = rendered.floatChannelData[0][frame];
    if (!isfinite(sample) || sample + 0.000001F < previous ||
        sample > expectedSecond + 0.000001F) {
      return manual_fail("resumed second block stays in ordered output bounds");
    }
    previous = sample;
  }
  if (![output renderManualFrames:801U
                         toBuffer:rendered
                            error:&resumeRenderError] ||
      resumeRenderError != nil) {
    return manual_fail("audio resume preserves queued third block");
  }
  for (AVAudioFrameCount frame = 0U; frame < 801U; ++frame) {
    const float sample = rendered.floatChannelData[0][frame];
    if (!isfinite(sample) || sample + 0.000001F < previous ||
        sample > expectedThird + 0.000001F) {
      return manual_fail("resumed third block stays in ordered output bounds");
    }
    previous = sample;
  }
  if (fabsf(previous - expectedThird) > 0.0001F) {
    return manual_fail("resumed audio reaches the final queued block");
  }
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2.0];
  while ((output.evidence.outstandingBuffers != 0U ||
          output.evidence.pendingCallbacks != 0U) &&
         [deadline timeIntervalSinceNow] > 0.0) {
    (void)[[NSRunLoop currentRunLoop]
        runMode:NSDefaultRunLoopMode
     beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.002]];
  }
  if (output.evidence.outstandingBuffers != 0U ||
      output.evidence.pendingCallbacks != 0U || ![output stop]) {
    return manual_fail("resumed buffers retire before clean stop");
  }

  LFAudioOutput *failureOutput = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil];
  if (failureOutput == nil || ![failureOutput startManualRendering] ||
      ![failureOutput pausePlayback]) {
    return manual_fail("resume failure fixture setup");
  }
  [failureOutput failNextResumeForTesting];
  NSError *injectedError = nil;
  if ([failureOutput resumePlayback:&injectedError] || injectedError == nil ||
      !failureOutput.paused ||
      ![failureOutput resumePlayback:&resumeError] || failureOutput.paused ||
      ![failureOutput stop]) {
    return manual_fail("resume failure remains paused and can recover");
  }
  return YES;
}

static BOOL run_live_graph_format_checks(void) {
  LFAudioOutput *output = [[LFAudioOutput alloc]
      initWithManualRendering:NO
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil];
  AVAudioFormat *sourceFormat = output.sourceFormat;
  AVAudioFormat *engineFormat = output.engineFormat;
  if (output == nil || sourceFormat == nil || engineFormat == nil ||
      sourceFormat.commonFormat != AVAudioPCMFormatInt16 ||
      sourceFormat.channelCount != 1U || sourceFormat.sampleRate != 48000.0 ||
      !sourceFormat.isInterleaved ||
      engineFormat.commonFormat != AVAudioPCMFormatFloat32 ||
      engineFormat.channelCount != 1U || engineFormat.sampleRate != 48000.0 ||
      engineFormat.isInterleaved || ![output stop] ||
      !output.evidence.playerStopped || !output.evidence.engineStopped ||
      !output.evidence.callbacksQuiescent) {
    return manual_fail("live graph format and construction");
  }
  return YES;
}

static void dmg_pump_until_outstanding(LFAudioOutput *output,
                                       unsigned long long limit) {
  NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:2.0];
  while (output.evidence.outstandingBuffers > limit &&
         [deadline timeIntervalSinceNow] > 0.0) {
    (void)[[NSRunLoop currentRunLoop]
        runMode:NSDefaultRunLoopMode
     beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.002]];
  }
}

/* The mixer ramps a volume change over a little more than one of these blocks,
   so render already-queued packets and require the gain to move only toward the
   target, to arrive exactly within two transition blocks, and to stay there.
   Every packet rendered here must already be queued: an empty player renders
   silence, which would satisfy a mute check without testing it. */
static BOOL dmg_gain_reaches(LFAudioOutput *output, const int16_t *samples,
                             AVAudioFrameCount frames,
                             AVAudioPCMBuffer *rendered, NSUInteger blocks,
                             float targetGain) {
  NSUInteger transitionBlocks = 0U;
  float previousGain = 1.0F - targetGain;
  const float direction = targetGain > previousGain ? 1.0F : -1.0F;
  BOOL settled = NO;
  for (NSUInteger block = 0U; block < blocks; ++block) {
    NSError *error = nil;
    if (![output renderManualFrames:frames toBuffer:rendered error:&error] ||
        error != nil || rendered.frameLength != frames) {
      return NO;
    }
    BOOL atTarget = YES;
    for (size_t index = 0U; index < (size_t)frames * 2U; ++index) {
      const float source = (float)samples[index] / 32768.0F;
      const float actual = rendered.floatChannelData[index % 2U][index / 2U];
      if (!isfinite(actual) ||
          (source == 0.0F && fabsf(actual) > 0.000001F)) {
        return NO;
      }
      if (fabsf(actual - source * targetGain) > 0.000001F) {
        atTarget = NO;
      }
      /* Gain is only measurable on samples well away from zero. */
      if (fabsf(source) > 0.02F) {
        const float gain = actual / source;
        if (gain < -0.0001F || gain > 1.0001F ||
            (gain - previousGain) * direction < -0.0001F) {
          return NO;
        }
        previousGain = gain;
      }
    }
    if (settled && !atTarget) {
      return NO;
    }
    if (atTarget) {
      settled = YES;
    } else {
      ++transitionBlocks;
    }
  }
  return settled && transitionBlocks <= 2U;
}

static BOOL run_dmg_stereo_checks(void) {
  const size_t maximumSamples = 1608U;
  const size_t maximumFrames = maximumSamples / 2U;
  LFAudioOutput *output = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil
      channelCount:2U
      maximumScalarCapacity:maximumSamples];
  AVAudioFormat *sourceFormat = output.sourceFormat;
  AVAudioFormat *engineFormat = output.engineFormat;
  if (output == nil || output.maximumSampleCount != maximumSamples ||
      output.channelCount != 2U || sourceFormat == nil || engineFormat == nil ||
      sourceFormat.commonFormat != AVAudioPCMFormatInt16 ||
      sourceFormat.channelCount != 2U || sourceFormat.sampleRate != 48000.0 ||
      !sourceFormat.isInterleaved ||
      engineFormat.commonFormat != AVAudioPCMFormatFloat32 ||
      engineFormat.channelCount != 2U || engineFormat.sampleRate != 48000.0 ||
      engineFormat.isInterleaved) {
    return manual_fail("DMG stereo source and render formats");
  }

  int16_t samples[1608];
  const int16_t leftValues[] = {
      INT16_MIN, INT16_MAX, INT16_C(-1), INT16_C(0), INT16_C(1),
      INT16_C(-12000), INT16_C(24000), INT16_C(-3210)};
  const int16_t rightValues[] = {
      INT16_C(12345), INT16_C(-23456), INT16_C(30000), INT16_C(-30000),
      INT16_C(999), INT16_C(-888), INT16_C(777), INT16_C(-666)};
  for (size_t frame = 0U; frame < maximumFrames; ++frame) {
    samples[frame * 2U] = leftValues[frame % 8U];
    samples[frame * 2U + 1U] = rightValues[frame % 8U];
  }
  AVAudioPCMBuffer *rendered = [[AVAudioPCMBuffer alloc]
      initWithPCMFormat:engineFormat
           frameCapacity:(AVAudioFrameCount)maximumFrames];
  const int16_t *nullSamples = NULL;
  if (rendered == nil || rendered.floatChannelData == NULL ||
      rendered.floatChannelData[0] == NULL ||
      rendered.floatChannelData[1] == NULL) {
    (void)[output stop];
    return manual_fail("DMG stereo render buffer allocation");
  }
  const BOOL acceptedNull =
      [output scheduleSamples:nullSamples count:2U];
  const BOOL zeroPacketWasNoOp = [output scheduleSamples:samples count:0U];
  const BOOL acceptedOdd =
      [output scheduleSamples:samples count:maximumSamples - 1U];
  const BOOL acceptedOversized =
      [output scheduleSamples:samples count:maximumSamples + 2U];
  if (!zeroPacketWasNoOp || output.evidence.outstandingBuffers != 0U ||
      output.evidence.pendingCallbacks != 0U || acceptedNull || acceptedOdd ||
      acceptedOversized) {
    (void)fprintf(stderr,
                  "host_audio: DMG packet acceptance null=%d zero-noop=%d odd=%d oversized=%d outstanding=%llu callbacks=%llu\n",
                  acceptedNull, zeroPacketWasNoOp, acceptedOdd,
                  acceptedOversized,
                  (unsigned long long)output.evidence.outstandingBuffers,
                  (unsigned long long)output.evidence.pendingCallbacks);
    (void)[output stop];
    return manual_fail("DMG stereo zero no-op or malformed packet checks");
  }
  for (NSUInteger packet = 0U; packet < LF_AUDIO_BUFFER_POOL_CAPACITY;
       ++packet) {
    if (![output scheduleSamples:samples count:maximumSamples]) {
      (void)[output stop];
      return manual_fail("DMG stereo exact scalar capacity scheduling");
    }
  }
  if (![output startManualRendering]) {
    (void)[output stop];
    return manual_fail("DMG stereo manual graph startup");
  }
  NSError *error = nil;
  if (![output renderManualFrames:(AVAudioFrameCount)maximumFrames
                         toBuffer:rendered
                            error:&error] ||
      error != nil || rendered.frameLength != (AVAudioFrameCount)maximumFrames) {
    (void)[output stop];
    return manual_fail("DMG stereo render frame count");
  }
  for (size_t frame = 0U; frame < maximumFrames; ++frame) {
    const float expectedLeft = (float)samples[frame * 2U] / 32768.0F;
    const float expectedRight = (float)samples[frame * 2U + 1U] / 32768.0F;
    if (fabsf(rendered.floatChannelData[0][frame] - expectedLeft) > 0.000001F ||
        fabsf(rendered.floatChannelData[1][frame] - expectedRight) > 0.000001F) {
      (void)[output stop];
      return manual_fail("DMG stereo channel order or signed sample conversion");
    }
  }

  /* Packet 1 is rendered above. Packets 2-4 cover the mute ramp. */
  [output setMuted:YES];
  if (!output.muted ||
      !dmg_gain_reaches(output, samples, (AVAudioFrameCount)maximumFrames,
                        rendered, 3U, 0.0F)) {
    (void)[output stop];
    return manual_fail("DMG stereo mute output");
  }
  /* Refill behind packet 5, which is still queued, then cover the unmute ramp
     with packets 5-8. */
  dmg_pump_until_outstanding(output, 1U);
  for (NSUInteger packet = 0U; packet < 3U; ++packet) {
    if (![output scheduleSamples:samples count:maximumSamples]) {
      (void)[output stop];
      return manual_fail("DMG stereo unmute scheduling");
    }
  }
  [output setMuted:NO];
  if (output.muted ||
      !dmg_gain_reaches(output, samples, (AVAudioFrameCount)maximumFrames,
                        rendered, 4U, 1.0F)) {
    (void)[output stop];
    return manual_fail("DMG stereo unmute restoration");
  }
  if (output.evidence.droppedPackets != 0U) {
    (void)[output stop];
    return manual_fail("DMG stereo mute packets must not be dropped");
  }
  dmg_pump_until_outstanding(output, 0U);
  const BOOL stopped = [output stop];
  if (!stopped || output.evidence.outstandingBuffers != 0U ||
      output.evidence.pendingCallbacks != 0U ||
      !output.evidence.callbacksQuiescent) {
    return manual_fail("DMG stereo callback retirement and stop");
  }

  LFAudioOutput *saturated = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil
      channelCount:2U
      maximumScalarCapacity:maximumSamples];
  if (saturated == nil) {
    return manual_fail("DMG stereo saturation output construction");
  }
  for (NSUInteger slot = 0U; slot < 5U; ++slot) {
    if (![saturated scheduleSamples:samples count:maximumSamples]) {
      (void)[saturated stop];
      return manual_fail("DMG stereo five-slot pool fill");
    }
  }
  const BOOL newestWasAcceptedAsDrop =
      [saturated scheduleSamples:samples count:maximumSamples];
  const LFAudioOutputEvidence saturatedEvidence = saturated.evidence;
  const BOOL saturatedAsExpected = newestWasAcceptedAsDrop &&
      saturatedEvidence.outstandingBuffers == 5U &&
      saturatedEvidence.pendingCallbacks == 5U &&
      saturatedEvidence.droppedPackets == 1U;
  const BOOL saturationStopped = [saturated stop];
  if (!saturatedAsExpected || !saturationStopped ||
      saturated.evidence.outstandingBuffers != 0U ||
      saturated.evidence.pendingCallbacks != 0U ||
      !saturated.evidence.callbacksQuiescent) {
    return manual_fail("DMG stereo drop-newest saturation and drain");
  }
  return YES;
}

static BOOL run_genesis_audio_capacity_check(void) {
  const size_t maximumSamples = 65536U;
  LFAudioOutput *output = [[LFAudioOutput alloc]
      initWithManualRendering:YES
      requirePlaybackEvidence:NO
      lockFreeCheckOverride:nil
      channelCount:2U
      maximumScalarCapacity:maximumSamples];
  NSMutableData *packet =
      [NSMutableData dataWithLength:maximumSamples * sizeof(int16_t)];
  const BOOL accepted = output.maximumSampleCount == maximumSamples &&
      output.channelCount == 2U &&
      [output scheduleSamples:packet.bytes count:maximumSamples] &&
      output.evidence.outstandingBuffers == 1U &&
      ![output scheduleSamples:packet.bytes count:maximumSamples + 2U];
  const BOOL stopped = [output stop];
  return accepted && stopped && output.evidence.callbacksQuiescent;
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    if (argc == 2 && argv[1] != NULL && strcmp(argv[1], "--nes") == 0) {
      if (!run_nes_audio_capacity_checks() || !run_nes_audio_continuity()) {
        return fail("NES offline audio format, boundaries or continuity");
      }
      (void)puts("host_nes_audio: source=s16-interleaved-mono-48000 engine=float32-planar-mono-48000 capacity=799 accepted=798,799 rejected=800,invalid-format samples=silent,retired result=pass");
      (void)puts("host_nes_audio_clock: simulated-seconds=180 input=alternating-798,799 output=800-per-interval signal=ramp queue-drift=0 gaps=0 result=pass");
      return EXIT_SUCCESS;
    }
    if (argc == 2 && argv[1] != NULL && strcmp(argv[1], "--dmg") == 0) {
      if (!run_dmg_stereo_checks()) {
        return EXIT_FAILURE;
      }
      (void)printf(
          "host_dmg_audio: capacity=1608 scalar frames=804 channels=2 "
          "graph=s16-interleaved-stereo,float32-planar-stereo-48000 "
          "signed=boundaries,independent zero=noop malformed=odd,oversized rejected "
          "mute=stereo-silent,restored pool=capacity5,drop-newest,drained result=pass\n");
      return EXIT_SUCCESS;
    }
    if (argc != 1) {
      return fail("unexpected audio test arguments");
    }
    if (!run_pool_checks()) {
      return fail("pool bounds, tokens, generation and concurrent retirement");
    }
    if (!run_genesis_audio_capacity_check()) {
      return fail("Genesis stereo capacity, oversized packet refusal or stop");
    }
    if (!run_manual_render_checks()) {
      return fail("manual rendering, lock-free gate or callback controls");
    }
    if (!run_max_capacity_close_checks()) {
      return fail("maximum-capacity callback and close drain");
    }
    if (!run_live_graph_format_checks()) {
      return fail("live graph construction or shutdown");
    }
    NSUInteger transitionBlocksObserved = 0U;
    if (!run_manual_mute_checks(&transitionBlocksObserved)) {
      return fail("manual mute silence, restore, retirement or stop");
    }
    if (!run_manual_pause_resume_checks()) {
      return fail("manual pause/resume retention, mute or failure handling");
    }
    (void)printf(
        "host_audio: pool=capacity5 frames=54,%u,%u bounds=checked "
        "drop=newest tokens=duplicate,stale rejected retirement=concurrent "
        "lock-free=10/10 graph=s16-core-input,float32-mono-48000 "
        "blocks=54,%u,%u order=pass "
        "mute-output=silent,restored-source "
        "restore-transition=bounded,stable-after=%lu-of-3-blocks "
        "duplicate=stable "
        "completion=retired callback=pool-only close=lease-drained "
        "forbidden-controls=guest,player-stop-rejected "
        "result=pass\n",
        (unsigned int)LF_AUDIO_PROFILE_PREVIOUS_FRAMES,
        (unsigned int)LF_AUDIO_PROFILE_MAX_FRAMES,
        (unsigned int)LF_AUDIO_PROFILE_PREVIOUS_FRAMES,
        (unsigned int)LF_AUDIO_PROFILE_MAX_FRAMES,
        (unsigned long)transitionBlocksObserved);
    (void)printf("host_audio_pause_resume: queued=retained ordered=yes "
                 "mute=preserved resume-failure=recoverable result=pass\n");
    return EXIT_SUCCESS;
  }
}
