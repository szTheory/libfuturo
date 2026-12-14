/* SPDX-License-Identifier: MIT */
#import "LFHost.h"

@implementation LFHostFrame
- (instancetype)initWithGeneration:(uint64_t)generation
                           sequence:(uint64_t)sequence
                audioProducedSamples:(NSUInteger)audioProducedSamples
                          rawIndices:(NSData *)rawIndices
                  displaySurface:(LFDisplaySurface *)displaySurface {
  self = [super init];
  if (self != nil) {
    _generation = generation;
    _sequence = sequence;
    _audioProducedSamples = audioProducedSamples;
    _rawIndices = [rawIndices copy];
    _displaySurface = displaySurface;
  }
  return self;
}
@end
