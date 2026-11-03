/* SPDX-License-Identifier: MIT AND BSD-3-Clause
 * Copyright (c) 2026 muhtari contributors
 *
 * The warm NTSC table below is copied from muhtari/host/palette.c at
 * d5fd241e3f4d701d73867cc2e465c56a6fe6793d. Its source identifies the table
 * as the 16 ntsc_hue*_warm rows from “26.7 PHASE SHIFT - LUM3 from TREBORS
 * PRO PALETTES V7”, derived from a7800 src/mame/drivers/a7800.cpp at
 * 7a2afdc1ea08fc331b16b750d8c1f02d4ef62fc8. Changes here: only the NTSC
 * table is retained and converted to explicit opaque bitmap bytes below.
 *
 * MIT License
 *
 * Copyright (c) 2026 muhtari contributors
 *
 * Permission is hereby granted, free of charge, to any person obtaining a
 * copy of this software and associated documentation files (the “Software”),
 * to deal in the Software without restriction, including without limitation
 * the rights to use, copy, modify, merge, publish, distribute, sublicense,
 * and/or sell copies of the Software, and to permit persons to whom the
 * Software is furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
 * THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
 * FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
 * DEALINGS IN THE SOFTWARE.
 *
 * BSD 3-Clause License
 *
 * Copyright (c) Dan Boris, Fabio Priuli, Mike Saarna, Robert Tuccitto
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *
 * 1. Redistributions of source code must retain the above copyright notice,
 *    this list of conditions and the following disclaimer.
 * 2. Redistributions in binary form must reproduce the above copyright notice,
 *    this list of conditions and the following disclaimer in the documentation
 *    and/or other materials provided with the distribution.
 * 3. Neither the name of the copyright holder nor the names of its contributors
 *    may be used to endorse or promote products derived from this software
 *    without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS “AS IS”
 * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 * ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
 * LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
 * CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
 * SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
 * INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
 * CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
 * ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
 * POSSIBILITY OF SUCH DAMAGE.
 */

#import "LFHost.h"
#import "LFContentReader.h"

#include <libfuturo/libfuturo.h>

#include <inttypes.h>
#include <limits.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

NSString *const LFHostSessionErrorDomain =
    @"org.libfuturo.installed-host.session";
NSString *const LFHostSessionCoreStatusKey = @"lf_core_status";

static NSError *lf_session_error(LFHostSessionErrorCode code,
                                 NSString *description,
                                 NSNumber *coreStatus,
                                 NSError *underlyingError) {
  NSMutableDictionary *userInfo = [NSMutableDictionary dictionaryWithObject:description
                                                                      forKey:NSLocalizedDescriptionKey];
  if (coreStatus != nil) {
    userInfo[LFHostSessionCoreStatusKey] = coreStatus;
  }
  if (underlyingError != nil) {
    userInfo[NSUnderlyingErrorKey] = underlyingError;
  }
  return [NSError errorWithDomain:LFHostSessionErrorDomain
                             code:code
                         userInfo:userInfo];
}

static const uint32_t kWarmNTSCPalette[256] = {
    0x000000, 0x1e1e1e, 0x333333, 0x454545, 0x575757, 0x676767, 0x767676,
    0x858585, 0x939393, 0xa1a1a1, 0xafafaf, 0xbcbcbc, 0xc9c9c9, 0xd6d6d6,
    0xe3e3e3, 0xefefef, 0x271500, 0x3a2b00, 0x4c3e00, 0x5d5000, 0x6d6100,
    0x7c7000, 0x8b7f00, 0x998e00, 0xa79c17, 0xb4aa2d, 0xc2b740, 0xcfc452,
    0xdbd162, 0xe8de72, 0xf4ea81, 0xfff78f, 0x450000, 0x561000, 0x662800,
    0x763b00, 0x854d00, 0x935e00, 0xa16e00, 0xaf7d11, 0xbc8c28, 0xc99a3c,
    0xd6a84e, 0xe3b55f, 0xefc26e, 0xfbcf7e, 0xffdc8c, 0xffe89a, 0x550000,
    0x650000, 0x750f00, 0x842700, 0x923b00, 0xa04c16, 0xae5d2c, 0xbb6d3f,
    0xc87c51, 0xd58b61, 0xe29971, 0xeea780, 0xfab58f, 0xffc29d, 0xffcfaa,
    0xffdbb8, 0x570000, 0x670000, 0x770018, 0x85172e, 0x942d41, 0xa24052,
    0xaf5163, 0xbd6273, 0xca7282, 0xd78190, 0xe38f9e, 0xef9dac, 0xfcabb9,
    0xffb8c6, 0xffc6d3, 0xffd2e0, 0x4a0035, 0x5b0047, 0x6b0059, 0x7a1169,
    0x892878, 0x973c87, 0xa54e95, 0xb35ea3, 0xc06eb1, 0xcd7dbe, 0xda8ccb,
    0xe69ad8, 0xf2a8e4, 0xffb6f1, 0xffc3fd, 0xffd0ff, 0x2f0067, 0x420077,
    0x530086, 0x641994, 0x732fa2, 0x8242b0, 0x9153bd, 0x9f64ca, 0xad73d7,
    0xba82e3, 0xc791f0, 0xd49ffc, 0xe0acff, 0xedbaff, 0xf9c7ff, 0xffd4ff,
    0x000083, 0x1d0092, 0x3214a0, 0x452bad, 0x563ebb, 0x6650c8, 0x7660d5,
    0x8570e1, 0x937fee, 0xa18efa, 0xaf9cff, 0xbcaaff, 0xc9b7ff, 0xd6c4ff,
    0xe2d1ff, 0xefdeff, 0x000088, 0x001697, 0x062da5, 0x2140b2, 0x3551bf,
    0x4862cc, 0x5971d9, 0x6981e6, 0x788ff2, 0x879dfe, 0x95abff, 0xa3b8ff,
    0xb1c5ff, 0xbed2ff, 0xcbdfff, 0xd8ebff, 0x001a77, 0x003086, 0x004394,
    0x0054a2, 0x1764b0, 0x2d74bd, 0x4083ca, 0x5191d7, 0x629fe3, 0x72adf0,
    0x81bafc, 0x8fc7ff, 0x9dd4ff, 0xabe1ff, 0xb8edff, 0xc6f9ff, 0x002f4f,
    0x004260, 0x005470, 0x00647f, 0x00748d, 0x1d829c, 0x3291a9, 0x459fb7,
    0x56adc4, 0x66bad1, 0x76c7de, 0x85d4ea, 0x93e1f6, 0xa1edff, 0xaff9ff,
    0xbcffff, 0x003b0d, 0x004d25, 0x005d39, 0x006d4b, 0x057c5c, 0x208b6c,
    0x35997b, 0x47a78a, 0x58b598, 0x68c2a6, 0x78cfb4, 0x86dbc1, 0x95e8ce,
    0xa3f4db, 0xb0ffe7, 0xbefff3, 0x003c00, 0x004e00, 0x005e00, 0x036e02,
    0x1f7d1e, 0x348c33, 0x469a46, 0x58a857, 0x68b667, 0x77c377, 0x86d085,
    0x94dc94, 0xa2e9a2, 0xb0f5af, 0xbdffbd, 0xcaffca, 0x003300, 0x004600,
    0x165700, 0x2c6700, 0x3f7700, 0x518500, 0x61940d, 0x71a226, 0x80af3a,
    0x8fbd4c, 0x9dca5c, 0xaad66c, 0xb8e37b, 0xc5ef8a, 0xd2fc98, 0xdeffa6,
    0x122100, 0x293500, 0x3d4800, 0x4f5900, 0x5f6900, 0x6f7800, 0x7e8700,
    0x8d9500, 0x9ba31b, 0xa9b130, 0xb6be43, 0xc3cb55, 0xd0d865, 0xdde474,
    0xe9f183, 0xf6fd92, 0x390000, 0x4b1e00, 0x5c3300, 0x6b4500, 0x7b5600,
    0x896700, 0x987600, 0xa68500, 0xb3931c, 0xc0a132, 0xcdaf44, 0xdabc55,
    0xe7c966, 0xf3d675, 0xffe384, 0xffef93,
};

@implementation LFHostFrame
- (instancetype)initWithGeneration:(uint64_t)generation
                           sequence:(uint64_t)sequence
                audioProducedSamples:(NSUInteger)audioProducedSamples
                          rawIndices:(NSData *)rawIndices
                           rgbaBytes:(NSData *)rgbaBytes {
  self = [super init];
  if (self != nil) {
    _generation = generation;
    _sequence = sequence;
    _audioProducedSamples = audioProducedSamples;
    _rawIndices = [rawIndices copy];
    _rgbaBytes = [rgbaBytes copy];
  }
  return self;
}
@end

static uint64_t lf_monotonic_nanoseconds(void) {
  struct timespec now = {0, 0};
  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0 || now.tv_sec < 0 ||
      now.tv_nsec < 0) {
    return 0U;
  }
  return (uint64_t)now.tv_sec * UINT64_C(1000000000) + (uint64_t)now.tv_nsec;
}

static BOOL lf_deadline(uint64_t origin, uint64_t index, uint64_t *deadline) {
  const __uint128_t scaled = (__uint128_t)index * UINT64_C(656711) *
                              UINT64_C(1000000000);
  const __uint128_t offset =
      (scaled + UINT64_C(39375000) - 1U) / UINT64_C(39375000);
  if (offset > UINT64_MAX || offset + origin > UINT64_MAX) {
    return NO;
  }
  *deadline = origin + (uint64_t)offset;
  return YES;
}

static NSData *lf_display_bytes(NSData *raw) {
  if (raw.length != (NSUInteger)(320U * 242U)) {
    return nil;
  }
  NSMutableData *rgba = [NSMutableData dataWithLength:raw.length * 4U];
  const uint8_t *source = raw.bytes;
  uint8_t *destination = rgba.mutableBytes;
  for (NSUInteger pixel = 0U; pixel < raw.length; ++pixel) {
    const uint32_t color = kWarmNTSCPalette[source[pixel]];
    destination[pixel * 4U] = (uint8_t)((color >> 16U) & 0xFFU);
    destination[pixel * 4U + 1U] = (uint8_t)((color >> 8U) & 0xFFU);
    destination[pixel * 4U + 2U] = (uint8_t)(color & 0xFFU);
    destination[pixel * 4U + 3U] = UINT8_MAX;
  }
  return [rgba copy];
}

@implementation LFHostSession {
  dispatch_queue_t _queue;
  dispatch_queue_t _callbackQueue;
  LFHostClock _clock;
  LFHostSessionObserver _observer;
  LFHostOutputAllocator _outputAllocator;
  dispatch_source_t _timer;
  lf_instance *_instance;
  lf_profile _profile;
  uint8_t *_video;
  int16_t *_audio;
  size_t _videoBytes;
  size_t _audioCapacity;
  uint64_t _generation;
  uint64_t _sequence;
  uint64_t _clockOrigin;
  uint64_t _nextDeadlineIndex;
  uint32_t _inputButtons;
  BOOL _stopping;
  BOOL _stopQueued;
  BOOL _stopFinished;
  BOOL _callReserved;
  BOOL _timerStarted;
  BOOL _manualTimerDelivery;
  BOOL _testAdvanceOneOverdueDeadline;
  uint64_t _testScheduledDeadline;
  BOOL _opening;
  BOOL _opened;
  BOOL _mainInvalidationPending;
  LFHostFrame *_latestFrame;
  NSMutableArray<LFHostStopCompletion> *_stopCompletions;
  LFContentReader *_contentReader;
}

- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler {
  return [self initWithFrameHandler:frameHandler
                      callbackQueue:dispatch_get_main_queue()
                              clock:nil
                           observer:nil];
}

- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                               clock:(LFHostClock)clock
                            observer:(LFHostSessionObserver)observer {
  return [self initWithFrameHandler:frameHandler
                      callbackQueue:callbackQueue
                              clock:clock
                           observer:observer
                    outputAllocator:nil];
}

- (instancetype)initWithFrameHandler:(LFHostFrameHandler)frameHandler
                       callbackQueue:(dispatch_queue_t)callbackQueue
                               clock:(LFHostClock)clock
                            observer:(LFHostSessionObserver)observer
                     outputAllocator:(LFHostOutputAllocator)outputAllocator {
  self = [super init];
  if (self != nil) {
    static uint64_t nextGeneration = 0U;
    @synchronized([LFHostSession class]) {
      _generation = ++nextGeneration;
    }
    _queue = dispatch_queue_create("org.libfuturo.host.guest", DISPATCH_QUEUE_SERIAL);
    _callbackQueue = callbackQueue != nil ? callbackQueue
                                         : dispatch_get_main_queue();
    if (clock != nil) {
      _clock = [clock copy];
    } else {
      _clock = ^uint64_t{ return lf_monotonic_nanoseconds(); };
    }
    _observer = [observer copy];
    if (outputAllocator != nil) {
      _outputAllocator = [outputAllocator copy];
    } else {
      _outputAllocator = ^void *(size_t count, size_t size) {
        return calloc(count, size);
      };
    }
    _frameHandler = [frameHandler copy];
    _stopCompletions = [NSMutableArray array];
    _contentReader = [[LFContentReader alloc] init];
  }
  return self;
}

- (BOOL)isStopping {
  @synchronized(self) {
    return _stopping;
  }
}

- (BOOL)reserveCoreCall {
  @synchronized(self) {
    if (_stopping || _callReserved) {
      return NO;
    }
    _callReserved = YES;
    return YES;
  }
}

- (void)releaseCoreCall {
  @synchronized(self) {
    _callReserved = NO;
  }
}

- (void)deliverOpenCompletion:(LFHostCompletion)completion
                      success:(BOOL)success
                        error:(NSError *)error {
  if (completion == nil) {
    return;
  }
  dispatch_async(_callbackQueue, ^{
    completion(success, error);
  });
}

- (BOOL)profileIsSupported:(NSString **)message {
  if (_profile.profile_id == NULL ||
      strcmp(_profile.profile_id, "muhtari-ntsc-v1") != 0 ||
      _profile.core_id == NULL || strcmp(_profile.core_id, "muhtari") != 0 ||
      _profile.input_mask != UINT32_C(0xF1F1) ||
      _profile.max_work_units != 1U ||
      _profile.video_format != LF_VIDEO_INDEX8 ||
      _profile.video_width != 320U || _profile.video_height != 242U ||
      _profile.max_audio_samples_per_call != 801U ||
      _profile.max_content_bytes != 1048704U ||
      _profile.frame_rate_numerator != 39375000U ||
      _profile.frame_rate_denominator != 656711U) {
    *message = @"The installed profile does not match the host's supported format.";
    return NO;
  }
  return YES;
}

- (void)setInputButtons:(uint32_t)buttons {
  @synchronized(self) {
    if (!_stopping) {
      _inputButtons = buttons;
    }
  }
}

- (BOOL)advanceOne {
  if (_instance == NULL || ![self reserveCoreCall]) {
    return NO;
  }
  lf_run_request request = {
      .struct_size = sizeof(request),
      .work_units = 1U,
      .video_data = _video,
      .video_capacity_bytes = _videoBytes,
      .video_stride_bytes = 320U,
      .audio_data = _audio,
      .audio_capacity_samples = _audioCapacity,
  };
  lf_run_result result = {.struct_size = sizeof(result)};
  if (_observer != nil) {
    _observer(LFHostSessionEventAdvanceStarted, nil, nil, _audioCapacity, 0U);
  }
  uint32_t latestButtons = 0U;
  @synchronized(self) {
    latestButtons = _inputButtons;
  }
  lf_input input = {.struct_size = sizeof(input), .buttons = latestButtons};
  if (_observer != nil) {
    _observer(LFHostSessionEventInputSampled, nil, nil, _audioCapacity,
              latestButtons);
  }
  const lf_status inputStatus = lf_set_input(_instance, &input);
  lf_status advanceStatus = inputStatus;
  if (inputStatus == LF_OK) {
    if (_observer != nil) {
      _observer(LFHostSessionEventCoreAdvanceStarted, nil, nil,
                _audioCapacity, latestButtons);
    }
    advanceStatus = lf_advance(_instance, &request, &result);
  }
  [self releaseCoreCall];
  if (inputStatus != LF_OK || advanceStatus != LF_OK ||
      result.requested_units != 1U || result.actual_units != 1U ||
      result.overshoot_units != 0U || result.video_valid != 1U ||
      result.audio_valid != 1U || result.video_format != LF_VIDEO_INDEX8 ||
      result.video_width != 320U || result.video_height != 242U ||
      result.video_stride_bytes != 320U || result.video_extent_bytes != _videoBytes ||
      result.audio_produced_samples > _audioCapacity ||
      result.core_ticks_valid != 0U || result.cumulative_core_ticks != 0U) {
    if (_observer != nil) {
      _observer(LFHostSessionEventAdvanceFinished, nil, nil, _audioCapacity,
                latestButtons);
    }
    return NO;
  }
  NSData *raw = [NSData dataWithBytes:_video length:_videoBytes];
  NSData *rgba = lf_display_bytes(raw);
  if (rgba == nil) {
    if (_observer != nil) {
      _observer(LFHostSessionEventAdvanceFinished, nil, nil, _audioCapacity,
                latestButtons);
    }
    return NO;
  }
  LFHostFrame *frame = [[LFHostFrame alloc]
      initWithGeneration:_generation
                sequence:++_sequence
     audioProducedSamples:result.audio_produced_samples
               rawIndices:raw
                rgbaBytes:rgba];
  if (_observer != nil) {
    NSData *audioSamples = [NSData dataWithBytes:_audio
                                           length:result.audio_produced_samples * sizeof(*_audio)];
    _observer(LFHostSessionEventAdvanceFinished, frame, audioSamples,
              _audioCapacity, latestButtons);
  }
  [self publishFrame:frame];
  return YES;
}

- (void)publishFrame:(LFHostFrame *)frame {
  BOOL scheduleMain = NO;
  @synchronized(self) {
    if (_stopping) {
      return;
    }
    _latestFrame = frame;
    if (!_mainInvalidationPending) {
      _mainInvalidationPending = YES;
      scheduleMain = YES;
    }
  }
  if (!scheduleMain) {
    return;
  }
  dispatch_async(_callbackQueue, ^{
    LFHostFrame *latest = nil;
    @synchronized(self) {
      latest = self->_latestFrame;
      self->_latestFrame = nil;
      self->_mainInvalidationPending = NO;
      if (self->_stopping || latest.generation != self->_generation) {
        latest = nil;
      }
    }
    if (latest != nil && self.frameHandler != nil) {
      self.frameHandler(latest);
    }
  });
}

- (BOOL)enableManualTimerDeliveryForTesting {
  @synchronized(self) {
    if (_stopping || _opened || _timerStarted) {
      return NO;
    }
    _manualTimerDelivery = YES;
  }
  return YES;
}

- (BOOL)enableCatchUpFaultForTesting {
  @synchronized(self) {
    if (_stopping || _opened || _timerStarted) {
      return NO;
    }
    _testAdvanceOneOverdueDeadline = YES;
  }
  return YES;
}

- (void)deliverTimerForTestingWithCompletion:(dispatch_block_t)completion {
  dispatch_async(_queue, ^{
    [self handleTimer];
    if (completion != nil) {
      dispatch_async(self->_callbackQueue, completion);
    }
  });
}

- (void)readTimingStateForTesting:
    (void (^)(uint64_t nextIndex, uint64_t deadline, BOOL active))completion {
  dispatch_async(_queue, ^{
    const uint64_t nextIndex = self->_nextDeadlineIndex;
    const uint64_t deadline = self->_testScheduledDeadline;
    BOOL active = NO;
    @synchronized(self) {
      active = self->_timerStarted && !self->_stopping;
    }
    dispatch_async(self->_callbackQueue, ^{
      completion(nextIndex, deadline, active);
    });
  });
}

- (void)barrierOwnerForTesting:(dispatch_block_t)completion {
  dispatch_async(_queue, completion);
}

- (BOOL)startTimer {
  @synchronized(self) {
    if (_stopping || _timerStarted) {
      return NO;
    }
    _timerStarted = YES;
    if (!_manualTimerDelivery) {
      _timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0U, 0U, _queue);
      if (_timer == nil) {
        _timerStarted = NO;
        return NO;
      }
      __weak LFHostSession *weakSelf = self;
      dispatch_source_set_event_handler(_timer, ^{
        [weakSelf handleTimer];
      });
      dispatch_resume(_timer);
    }
  }
  _nextDeadlineIndex = 1U;
  if (![self scheduleNextDeadline]) {
    return NO;
  }
  return YES;
}

- (BOOL)scheduleNextDeadline {
  BOOL active = NO;
  BOOL manual = NO;
  @synchronized(self) {
    active = _timerStarted && !_stopping;
    manual = _manualTimerDelivery;
  }
  if (!active) {
    return NO;
  }
  const uint64_t now = _clock();
  uint64_t deadline = 0U;
  if (!lf_deadline(_clockOrigin, _nextDeadlineIndex, &deadline)) {
    return NO;
  }
  if (deadline <= now) {
    if (_testAdvanceOneOverdueDeadline) {
      if (_nextDeadlineIndex == UINT64_MAX) {
        return NO;
      }
      ++_nextDeadlineIndex;
    } else {
      const __uint128_t elapsed =
          now >= _clockOrigin ? now - _clockOrigin : 0U;
      const __uint128_t periodDenominator =
          (__uint128_t)656711U * UINT64_C(1000000000);
      __uint128_t next = (elapsed * UINT64_C(39375000)) /
                             periodDenominator +
                         1U;
      if (next <= _nextDeadlineIndex) {
        next = (__uint128_t)_nextDeadlineIndex + 1U;
      }
      if (next > UINT64_MAX) {
        return NO;
      }
      _nextDeadlineIndex = (uint64_t)next;
    }
    if (!lf_deadline(_clockOrigin, _nextDeadlineIndex, &deadline)) {
      return NO;
    }
  }
  const uint64_t delay = deadline > now ? deadline - now : 1U;
  const int64_t boundedDelay = delay > (uint64_t)INT64_MAX
                                   ? INT64_MAX
                                   : (int64_t)delay;
  _testScheduledDeadline = deadline;
  if (manual) {
    return YES;
  }
  dispatch_source_set_timer(_timer, dispatch_time(DISPATCH_TIME_NOW, boundedDelay),
                            DISPATCH_TIME_FOREVER, 0U);
  return YES;
}

- (void)handleTimer {
  BOOL active = NO;
  @synchronized(self) {
    active = _timerStarted && !_stopping;
  }
  if (!active) {
    return;
  }
  const uint64_t now = _clock();
  uint64_t deadline = 0U;
  if (!lf_deadline(_clockOrigin, _nextDeadlineIndex, &deadline)) {
    [self stopWithCompletion:nil];
    return;
  }
  if (now < deadline) {
    if (![self scheduleNextDeadline]) {
      [self stopWithCompletion:nil];
    }
    return;
  }
  if (![self advanceOne]) {
    [self stopWithCompletion:nil];
    return;
  }
  if (_nextDeadlineIndex < UINT64_MAX) {
    ++_nextDeadlineIndex;
  }
  if (![self scheduleNextDeadline]) {
    [self stopWithCompletion:nil];
  }
}

- (void)openContentAtPath:(NSString *)path completion:(LFHostCompletion)completion {
  BOOL canOpen = NO;
  @synchronized(self) {
    canOpen = path.length > 0U && !_stopping && !_opening && !_opened;
    if (canOpen) {
      _opening = YES;
    }
  }
  if (!canOpen) {
    [self deliverOpenCompletion:completion success:NO
                          error:lf_session_error(
                                    LFHostSessionErrorInvalidRequest,
                                    @"The selected content could not be opened.",
                                    nil, nil)];
    return;
  }
  dispatch_async(_queue, ^{
    if ([self isStopping]) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorInvalidRequest,
                                        @"The selected content could not be opened.",
                                        nil, nil)];
      }];
      return;
    }
    self->_profile = (lf_profile){.struct_size = sizeof(self->_profile)};
    if (![self reserveCoreCall]) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorInvalidRequest,
                                        @"The selected content could not be opened.",
                                        nil, nil)];
      }];
      return;
    }
    const lf_status profileStatus =
        lf_get_profile("muhtari-ntsc-v1", NULL, &self->_profile);
    [self releaseCoreCall];
    NSString *message = nil;
    if (profileStatus != LF_OK || ![self profileIsSupported:&message]) {
      if (message == nil) {
        message = @"The installed profile is unavailable.";
      }
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion
                            success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorProfile, message,
                                        @(profileStatus), nil)];
      }];
      return;
    }
    NSError *readerError = nil;
    NSData *contentBytes = [self->_contentReader
        readAtPath:path
      maximumBytes:self->_profile.max_content_bytes
             error:&readerError];
    if (contentBytes == nil) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorReader,
                                        @"The selected content is invalid or unavailable.",
                                        nil, readerError)];
      }];
      return;
    }
    if (![self reserveCoreCall]) {
      contentBytes = nil;
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorInvalidRequest,
                                        @"The selected content could not be opened.",
                                        nil, nil)];
      }];
      return;
    }
    lf_status status = lf_create("muhtari-ntsc-v1", NULL, &self->_instance);
    [self releaseCoreCall];
    if (self->_instance != NULL && self->_observer != nil) {
      self->_observer(LFHostSessionEventInstanceCreated, nil, nil, 0U, 0U);
    }
    if (status != LF_OK || self->_instance == NULL) {
      contentBytes = nil;
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorCreate,
                                        @"The session could not be created.",
                                        @(status), nil)];
      }];
      return;
    }
    lf_load_request load = {
        .struct_size = sizeof(load),
        .content_data = contentBytes.bytes,
        .content_size_bytes = contentBytes.length,
        .configuration_id = NULL,
    };
    lf_load_result loaded = {.struct_size = sizeof(loaded)};
    if (![self reserveCoreCall]) {
      contentBytes = nil;
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorLoad,
                                        @"The selected content could not be loaded.",
                                        nil, nil)];
      }];
      return;
    }
    if (self->_observer != nil) {
      self->_observer(LFHostSessionEventLoadStarted, nil, nil, 0U, 0U);
    }
    status = lf_load(self->_instance, &load, &loaded);
    [self releaseCoreCall];
    contentBytes = nil;
    if (self->_observer != nil) {
      self->_observer(LFHostSessionEventContentReleased, nil, nil, 0U, 0U);
      self->_observer(LFHostSessionEventLoadFinished, nil, nil, 0U, 0U);
    }
    if (status != LF_OK || loaded.loaded != 1U ||
        loaded.content_size_bytes != load.content_size_bytes) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorLoad,
                                        @"The selected content could not be loaded.",
                                        @(status), nil)];
      }];
      return;
    }
    if (self->_observer != nil) {
      self->_observer(LFHostSessionEventLoadAccepted, nil, nil, 0U, 0U);
    }
    self->_videoBytes = (size_t)self->_profile.video_width *
                        (size_t)self->_profile.video_height;
    self->_audioCapacity = self->_profile.max_audio_samples_per_call;
    self->_video = (uint8_t *)self->_outputAllocator(self->_videoBytes,
                                                     sizeof(*self->_video));
    self->_audio = (int16_t *)self->_outputAllocator(self->_audioCapacity,
                                                      sizeof(*self->_audio));
    if (self->_video == NULL || self->_audio == NULL) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorOutputAllocation,
                                        @"The session output buffers could not be allocated.",
                                        nil, nil)];
      }];
      return;
    }
    if (self->_observer != nil) {
      self->_observer(LFHostSessionEventOutputBuffersAllocated, nil, nil, 0U,
                      0U);
    }
    @synchronized(self) {
      self->_opening = NO;
      self->_opened = YES;
    }
    self->_clockOrigin = self->_clock();
    self->_nextDeadlineIndex = 1U;
    if (![self advanceOne]) {
      [self stopWithCompletion:^{
        [self deliverOpenCompletion:completion success:NO
                              error:lf_session_error(
                                        LFHostSessionErrorAdvance,
                                        @"The first profile interval failed.",
                                        nil, nil)];
      }];
      return;
    }
    [self deliverOpenCompletion:completion success:YES error:nil];
  });
}

- (void)startSteadyUpdatesWithCompletion:(LFHostCompletion)completion {
  dispatch_async(_queue, ^{
    BOOL started = NO;
    @synchronized(self) {
      started = self->_opened && !self->_stopping && self->_timer == nil;
    }
    if (started) {
      started = [self startTimer];
    }
    if (started) {
      [self deliverOpenCompletion:completion success:YES error:nil];
      return;
    }
    [self stopWithCompletion:^{
      [self deliverOpenCompletion:completion success:NO
                            error:lf_session_error(
                                      LFHostSessionErrorScheduler,
                                      @"The profile scheduler could not start.",
                                      nil, nil)];
    }];
  });
}

- (void)stopWithCompletion:(LFHostStopCompletion)completion {
  dispatch_source_t timer = nil;
  BOOL enqueueStop = NO;
  BOOL finishImmediately = NO;
  @synchronized(self) {
    _stopping = YES;
    _timerStarted = NO;
    _testScheduledDeadline = 0U;
    if (_stopFinished) {
      finishImmediately = completion != nil;
    } else if (completion != nil) {
      [_stopCompletions addObject:[completion copy]];
    }
    if (!_stopQueued && !_stopFinished) {
      _stopQueued = YES;
      enqueueStop = YES;
    }
    timer = _timer;
  }
  if (timer != nil) {
    dispatch_source_cancel(timer);
  }
  if (finishImmediately) {
    dispatch_async(_callbackQueue, completion);
  }
  if (!enqueueStop) {
    return;
  }
  dispatch_async(_queue, ^{
    if (self->_instance != NULL) {
      (void)lf_destroy(&self->_instance);
      if (self->_observer != nil) {
        self->_observer(LFHostSessionEventInstanceDestroyed, nil, nil, 0U,
                        0U);
      }
    }
    free(self->_video);
    self->_video = NULL;
    free(self->_audio);
    self->_audio = NULL;
    if (self->_observer != nil) {
      self->_observer(LFHostSessionEventOutputBuffersReleased, nil, nil, 0U,
                      0U);
    }
    self->_videoBytes = 0U;
    self->_audioCapacity = 0U;
    NSArray<LFHostStopCompletion> *completions = nil;
    @synchronized(self) {
      self->_opened = NO;
      self->_stopFinished = YES;
      completions = [self->_stopCompletions copy];
      [self->_stopCompletions removeAllObjects];
    }
    dispatch_async(self->_callbackQueue, ^{
      for (LFHostStopCompletion stopCompletion in completions) {
        stopCompletion();
      }
    });
  });
}
@end
