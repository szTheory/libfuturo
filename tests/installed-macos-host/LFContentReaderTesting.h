/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFCONTENTREADERTESTING_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFCONTENTREADERTESTING_H

#if !defined(LF_CONTENT_READER_TESTING)
#error "LFContentReaderTesting.h is available only to content-reader tests"
#endif

#import "LFContentReader.h"

#include <sys/stat.h>
#include <sys/types.h>

NS_ASSUME_NONNULL_BEGIN

typedef int (^LFContentOpenHandler)(const char *path, int flags);
typedef int (^LFContentStatHandler)(int descriptor, struct stat *status);
typedef ssize_t (^LFContentReadHandler)(int descriptor, void *bytes,
                                        size_t count);
typedef int (^LFContentCloseHandler)(int descriptor);
typedef void * _Nullable (^LFContentAllocateHandler)(size_t size);
typedef void (^LFContentFreeHandler)(void * _Nonnull bytes);

typedef struct LFContentReaderHooks {
  LFContentOpenHandler _Nullable openFile;
  LFContentStatHandler _Nullable statFile;
  LFContentReadHandler _Nullable readFile;
  LFContentCloseHandler _Nullable closeFile;
  LFContentAllocateHandler _Nullable allocate;
  LFContentFreeHandler _Nullable deallocate;
} LFContentReaderHooks;

@interface LFContentReader (Testing)
- (instancetype)initWithHooks:(const LFContentReaderHooks *_Nullable)hooks;
@end

NS_ASSUME_NONNULL_END

#endif
