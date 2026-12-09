/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFAUDIOOUTPUT_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFAUDIOOUTPUT_H

#import <AVFAudio/AVFAudio.h>
#import <Foundation/Foundation.h>

#include <stddef.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN

enum { LFHostNESPresentationRate = 60 };

/* Host-private AVFAudio wrapper. All scheduling/start/stop calls are made on
   the LFHostSession owner queue. Completion handlers only update the C pool. */
@interface LFAudioOutput : NSObject
@property(nonatomic, readonly, getter=isMuted) BOOL muted;
@property(nonatomic, readonly, getter=isPaused) BOOL paused;
@property(nonatomic, readonly) NSUInteger maximumSampleCount;
@property(nonatomic, readonly) uint32_t channelCount;
- (instancetype)initWithNativeOutput;
- (instancetype)initWithNativeOutputChannelCount:(uint32_t)channelCount
                          maximumScalarCapacity:(size_t)maximumScalarCapacity;
- (void)setMuted:(BOOL)muted;
- (BOOL)pausePlayback;
- (BOOL)resumePlayback:(NSError *_Nullable *_Nullable)error;
- (BOOL)scheduleSamples:(const int16_t *)samples
                  count:(size_t)sampleCount;
/* One complete NES interval at the host's 60 Hz presentation cadence. */
- (BOOL)scheduleNESFrameSamples:(const int16_t *)samples count:(size_t)sampleCount;
- (void)disarm;
- (BOOL)stop;
@end

NS_ASSUME_NONNULL_END

#endif
