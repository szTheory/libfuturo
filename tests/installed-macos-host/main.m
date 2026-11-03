/* SPDX-License-Identifier: MIT */

#import "LFHost.h"

#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static NSString *lf_test_result_path = nil;

static BOOL lf_write_test_result(NSString *path);

@interface LFHostView : NSView
@property(nonatomic, copy) void (^presentationHandler)(LFHostFrame *frame);
@property(nonatomic, readonly) uint64_t completedPresentations;
- (void)showFrame:(LFHostFrame *)frame;
@end

@implementation LFHostView {
  LFHostFrame *_frame;
  CALayer *_videoLayer;
  uint64_t _completedPresentations;
}
- (BOOL)wantsUpdateLayer {
  return YES;
}
- (BOOL)isOpaque {
  return YES;
}
- (CALayer *)makeBackingLayer {
  CALayer *backingLayer = [CALayer layer];
  backingLayer.backgroundColor = NSColor.blackColor.CGColor;
  backingLayer.masksToBounds = YES;
  _videoLayer = [CALayer layer];
  _videoLayer.contentsGravity = kCAGravityResizeAspect;
  _videoLayer.magnificationFilter = kCAFilterNearest;
  _videoLayer.minificationFilter = kCAFilterNearest;
  _videoLayer.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
  [backingLayer addSublayer:_videoLayer];
  return backingLayer;
}
- (void)layout {
  [super layout];
  _videoLayer.frame = self.layer.bounds;
}
- (void)showFrame:(LFHostFrame *)frame {
  if (![NSThread isMainThread] || frame == nil) {
    return;
  }
  _frame = frame;
  [self setNeedsDisplay:YES];
  [self updateLayer];
}
- (void)updateLayer {
  if (_frame == nil || _frame.rgbaBytes.length != (NSUInteger)(320U * 242U * 4U)) {
    return;
  }
  CGDataProviderRef provider = CGDataProviderCreateWithCFData(
      (__bridge CFDataRef)_frame.rgbaBytes);
  if (provider == NULL) {
    return;
  }
  CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  if (colorSpace == NULL) {
    CGDataProviderRelease(provider);
    return;
  }
  const CGBitmapInfo bitmapInfo =
      (CGBitmapInfo)kCGBitmapByteOrder32Big |
      (CGBitmapInfo)kCGImageAlphaPremultipliedLast;
  CGImageRef image = CGImageCreate(320U, 242U, 8U, 32U, 320U * 4U,
                                   colorSpace, bitmapInfo, provider, NULL, false,
                                   kCGRenderingIntentDefault);
  CGColorSpaceRelease(colorSpace);
  CGDataProviderRelease(provider);
  if (image == NULL) {
    return;
  }
  __weak LFHostView *weakSelf = self;
  LFHostFrame *frame = _frame;
  [CATransaction begin];
  [CATransaction setCompletionBlock:^{
    dispatch_async(dispatch_get_main_queue(), ^{
      LFHostView *strongSelf = weakSelf;
      if (strongSelf == nil || strongSelf->_frame.generation != frame.generation ||
          strongSelf.window == nil || !strongSelf.window.isVisible ||
          strongSelf->_videoLayer.contents == nil) {
        return;
      }
      ++strongSelf->_completedPresentations;
      if (strongSelf.presentationHandler != nil) {
        strongSelf.presentationHandler(frame);
      }
    });
  }];
  _videoLayer.frame = self.layer.bounds;
  _videoLayer.contents = (__bridge id)image;
  [CATransaction commit];
  CGImageRelease(image);
}
- (uint64_t)completedPresentations {
  return _completedPresentations;
}
@end

@interface LFHostApplicationDelegate : NSObject <NSApplicationDelegate, NSWindowDelegate>
@property(nonatomic, copy) NSString *contentPath;
@property(nonatomic) NSUInteger closeAfterPresentations;
@property(nonatomic) int exitCode;
@property(nonatomic, readonly) BOOL testCloseCompleted;
- (void)startHost;
@end

@implementation LFHostApplicationDelegate {
  NSWindow *_window;
  LFHostView *_gameView;
  NSTextField *_statusLabel;
  LFHostSession *_session;
  BOOL _closeRequested;
  BOOL _closeReady;
  BOOL _printedSuccess;
  BOOL _testCloseCompleted;
  BOOL _didStart;
  BOOL _steadyUpdatesStarted;
}
- (void)applicationDidFinishLaunching:(NSNotification *)notification {
  (void)notification;
  [self startHost];
}
- (void)startHost {
  if (_didStart) {
    return;
  }
  _didStart = YES;
  [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
  const NSRect windowFrame = NSMakeRect(0.0, 0.0, 680.0, 540.0);
  _window = [[NSWindow alloc]
      initWithContentRect:windowFrame
                styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                           NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable)
                  backing:NSBackingStoreBuffered
                    defer:NO];
  _window.title = @"libfuturo";
  _window.delegate = self;
  NSView *container = [[NSView alloc] initWithFrame:windowFrame];
  container.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _gameView = [[LFHostView alloc]
      initWithFrame:NSMakeRect(12.0, 40.0,
                              MAX(container.bounds.size.width - 24.0, 1.0),
                              MAX(container.bounds.size.height - 52.0, 1.0))];
  _gameView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _gameView.wantsLayer = YES;
  _statusLabel = [NSTextField labelWithString:
      @"Port 0: Arrow keys + Space     Port 1: W/A/S/D + F"];
  _statusLabel.frame = NSMakeRect(16.0, 12.0,
                                  MAX(container.bounds.size.width - 32.0, 1.0),
                                  20.0);
  _statusLabel.autoresizingMask = NSViewWidthSizable | NSViewMaxYMargin;
  _statusLabel.accessibilityLabel = _statusLabel.stringValue;
  [container addSubview:_gameView];
  [container addSubview:_statusLabel];
  _window.contentView = container;
  [_window center];
  [_window makeKeyAndOrderFront:nil];
  [NSApp activateIgnoringOtherApps:YES];

  __weak LFHostApplicationDelegate *weakSelf = self;
  _session = [[LFHostSession alloc] initWithFrameHandler:^(LFHostFrame *snapshot) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || strongSelf->_closeRequested) {
      return;
    }
    [strongSelf->_gameView showFrame:snapshot];
  }];
  _gameView.presentationHandler = ^(LFHostFrame *) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || strongSelf->_closeRequested) {
      return;
    }
    if (!strongSelf->_steadyUpdatesStarted) {
      strongSelf->_steadyUpdatesStarted = YES;
      [strongSelf->_session
          startSteadyUpdatesWithCompletion:^(BOOL success, NSString *message) {
            LFHostApplicationDelegate *completedSelf = weakSelf;
            if (completedSelf == nil || success) {
              return;
            }
            completedSelf.exitCode = 1;
            completedSelf->_statusLabel.stringValue = message;
            [completedSelf->_window performClose:nil];
          }];
      return;
    }
    if (strongSelf->_closeRequested || strongSelf.closeAfterPresentations == 0U ||
        strongSelf->_gameView.completedPresentations <
            strongSelf.closeAfterPresentations) {
      return;
    }
    [strongSelf->_window performClose:nil];
  };
  [_session openContentAtPath:self.contentPath completion:^(BOOL success, NSString *message) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || success) {
      return;
    }
    strongSelf.exitCode = 1;
    strongSelf->_statusLabel.stringValue = message;
    [strongSelf->_window performClose:nil];
  }];
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
  (void)sender;
  return YES;
}
- (BOOL)windowShouldClose:(NSWindow *)sender {
  (void)sender;
  if (_closeReady) {
    if (self.closeAfterPresentations > 0U && !_printedSuccess) {
      if (!_window.isVisible ||
          _gameView.completedPresentations < self.closeAfterPresentations) {
        self.exitCode = 1;
        return YES;
      }
      _printedSuccess = YES;
      _testCloseCompleted = YES;
    }
    return YES;
  }
  if (!_closeRequested) {
    _closeRequested = YES;
    __weak LFHostApplicationDelegate *weakSelf = self;
    [_session stopWithCompletion:^{
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf == nil) {
        return;
      }
      strongSelf->_closeReady = YES;
      [strongSelf->_window performClose:nil];
    }];
  }
  return NO;
}
- (void)windowWillClose:(NSNotification *)notification {
  (void)notification;
  if (self.closeAfterPresentations > 0U && _testCloseCompleted) {
    if (lf_test_result_path != nil &&
        !lf_write_test_result(lf_test_result_path)) {
      (void)fprintf(stderr, "could not write native host smoke result\n");
      exit(EXIT_FAILURE);
    }
    (void)printf("installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass presentation=pass close=pass result=pass\n");
    (void)fflush(stdout);
    exit(EXIT_SUCCESS);
  }
}
- (BOOL)testCloseCompleted {
  return _testCloseCompleted;
}
@end

static BOOL lf_parse_arguments(int argc, const char *argv[],
                               NSString **contentPath,
                               NSUInteger *closeAfterPresentations,
                               NSString **testResultPath) {
  BOOL foundContent = NO;
  BOOL foundResultPath = NO;
  NSUInteger closeCount = 0U;
  for (int index = 1; index < argc; ++index) {
    if (strcmp(argv[index], "--content") == 0 && index + 1 < argc) {
      if (foundContent) {
        return NO;
      }
      *contentPath = [NSString stringWithUTF8String:argv[++index]];
      if (*contentPath == nil || (*contentPath).length == 0U) {
        return NO;
      }
      foundContent = YES;
    } else if (strcmp(argv[index], "--test-close-after-presentations") == 0 &&
               index + 1 < argc) {
      char *end = NULL;
      const unsigned long parsed = strtoul(argv[++index], &end, 10);
      if (end == argv[index] || *end != '\0' || parsed == 0UL || parsed > 100UL) {
        return NO;
      }
      closeCount = (NSUInteger)parsed;
    } else if (strcmp(argv[index], "--test-result-file") == 0 &&
               index + 1 < argc) {
      if (foundResultPath) {
        return NO;
      }
      *testResultPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testResultPath == nil || (*testResultPath).length == 0U) {
        return NO;
      }
      foundResultPath = YES;
    } else {
      return NO;
    }
  }
  if (!foundContent) {
    return NO;
  }
  *closeAfterPresentations = closeCount;
  if (foundResultPath && closeCount == 0U) {
    return NO;
  }
  return YES;
}

static BOOL lf_write_test_result(NSString *path) {
  static const char marker[] =
      "installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass "
      "presentation=pass close=pass result=pass\n";
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC,
                        S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return NO;
  }
  size_t offset = 0U;
  while (offset < sizeof(marker) - 1U) {
    const ssize_t count = write(descriptor, marker + offset,
                                sizeof(marker) - 1U - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      (void)close(descriptor);
      return NO;
    }
    offset += (size_t)count;
  }
  return close(descriptor) == 0;
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    NSString *contentPath = nil;
    NSString *testResultPath = nil;
    NSUInteger closeAfterPresentations = 0U;
    if (!lf_parse_arguments(argc, argv, &contentPath,
                            &closeAfterPresentations, &testResultPath)) {
      (void)fprintf(stderr,
                    "usage: installed_macos_host --content <file> [--test-close-after-presentations count --test-result-file path]\n");
      return EXIT_FAILURE;
    }
    lf_test_result_path = testResultPath;
    if (!NSApplicationLoad()) {
      (void)fprintf(stderr, "The native application environment is unavailable.\n");
      return EXIT_FAILURE;
    }
    NSApplication *application = NSApp;
    if (application == nil) {
      (void)fprintf(stderr, "The native application environment is unavailable.\n");
      return EXIT_FAILURE;
    }
    LFHostApplicationDelegate *delegate =
        [[LFHostApplicationDelegate alloc] init];
    delegate.contentPath = contentPath;
    delegate.closeAfterPresentations = closeAfterPresentations;
    [application setDelegate:delegate];
    [delegate startHost];
    [application run];
    return delegate.exitCode;
  }
}
