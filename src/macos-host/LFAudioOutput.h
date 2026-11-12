/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFAUDIOOUTPUT_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFAUDIOOUTPUT_H

#import <AVFAudio/AVFAudio.h>
#import <Foundation/Foundation.h>

#include <stddef.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN

/* Host-private AVFAudio wrapper. All scheduling/start/stop calls are made on
   the LFHostSession owner queue. Completion handlers only update the C pool. */
@interface LFAudioOutput : NSObject
@property(nonatomic, readonly, getter=isMuted) BOOL muted;
- (instancetype)initWithNativeOutput;
- (void)setMuted:(BOOL)muted;
- (BOOL)scheduleSamples:(const int16_t *)samples
                  count:(size_t)sampleCount;
- (void)disarm;
- (BOOL)stop;
@end

NS_ASSUME_NONNULL_END

#endif
