/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFCONTENTREADER_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFCONTENTREADER_H

#import <Foundation/Foundation.h>

#include <stddef.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, LFContentReaderErrorCode) {
  LFContentReaderErrorOpen = 1,
  LFContentReaderErrorMetadata = 2,
  LFContentReaderErrorExtent = 3,
  LFContentReaderErrorRead = 4,
  LFContentReaderErrorChanged = 5,
  LFContentReaderErrorAllocation = 6,
  LFContentReaderErrorTooLarge = 7,
};

@interface LFContentReader : NSObject
- (instancetype)init;
- (nullable NSData *)readAtPath:(NSString *)path
                   maximumBytes:(size_t)maximumBytes
                          error:(NSError * _Nullable * _Nullable)error;
@end

NS_ASSUME_NONNULL_END

#endif
