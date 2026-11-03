/* SPDX-License-Identifier: MIT */

#import "LFHost.h"
#import "LFInputState.h"

#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static NSString *lf_test_result_path = nil;
static BOOL lf_test_panel_flow = NO;
static BOOL lf_test_cli_retry = NO;

static BOOL lf_write_test_result(NSString *path);

@interface LFHostView : LFInputView
@property(nonatomic, copy) void (^presentationHandler)(LFHostFrame *frame);
@property(nonatomic, readonly) uint64_t completedPresentations;
- (void)showFrame:(LFHostFrame *)frame;
- (void)clearFrame;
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
- (void)clearFrame {
  _frame = nil;
  _videoLayer.contents = nil;
  [self setNeedsDisplay:YES];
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
@property(nonatomic, copy) NSArray<NSString *> *testFailurePaths;
@property(nonatomic, copy) NSString *testRetryPath;
@property(nonatomic) BOOL testPanelFlow;
@property(nonatomic) BOOL testCliRetry;
@property(nonatomic) NSUInteger closeAfterPresentations;
@property(nonatomic) int exitCode;
@property(nonatomic, readonly) BOOL testCloseCompleted;
- (void)startHost;
- (void)openContent:(nullable id)sender;
@end

@implementation LFHostApplicationDelegate {
  NSWindow *_window;
  LFHostView *_gameView;
  NSTextField *_statusLabel;
  NSButton *_openButton;
  NSOpenPanel *_openPanel;
  NSAlert *_errorAlert;
  LFHostSession *_session;
  LFInputState *_inputState;
  BOOL _closeRequested;
  BOOL _closeReady;
  BOOL _printedSuccess;
  BOOL _testCloseCompleted;
  BOOL _didStart;
  BOOL _opening;
  BOOL _steadyUpdatesStarted;
  BOOL _testCancelWasIdle;
  BOOL _testFlowFailed;
  BOOL _testFailOutputAllocationOnNextOpen;
  BOOL _testCliRetryPanelShown;
  uint64_t _activeGeneration;
  NSUInteger _testPanelStep;
  NSUInteger _testPanelCancels;
  NSUInteger _testSelections;
  NSUInteger _testErrorsShown;
  NSUInteger _testErrorsDismissed;
  NSUInteger _testReaderFailures;
  NSUInteger _testLoadFailures;
  NSUInteger _testOutputAllocationFailures;
  NSUInteger _testInstancesCreated;
  NSUInteger _testLoadsStarted;
  NSUInteger _testLoadsFinished;
  NSUInteger _testLoadsAccepted;
  NSUInteger _testBuffersAllocated;
  NSUInteger _testContentReleased;
  NSUInteger _testInstancesDestroyed;
  NSUInteger _testAdvancesStarted;
  NSUInteger _testOpenCreateCountBefore;
  NSUInteger _testOpenLoadCountBefore;
  NSUInteger _testOpenLoadFinishCountBefore;
  NSUInteger _testOpenLoadAcceptedCountBefore;
  NSUInteger _testOpenBufferCountBefore;
  NSUInteger _testOpenDestroyCountBefore;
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
  __weak LFHostApplicationDelegate *weakSelf = self;
  _inputState = [[LFInputState alloc]
      initWithButtonsHandler:^(uint32_t buttons) {
        LFHostApplicationDelegate *strongSelf = weakSelf;
        if (strongSelf != nil && strongSelf->_session != nil) {
          [strongSelf->_session setInputButtons:buttons];
        }
      }];
  _gameView = [[LFHostView alloc]
      initWithFrame:NSMakeRect(12.0, 40.0,
                              MAX(container.bounds.size.width - 24.0, 1.0),
                              MAX(container.bounds.size.height - 60.0, 1.0))];
  _gameView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _gameView.wantsLayer = YES;
  _gameView.inputState = _inputState;
  [_inputState observeWindow:_window application:NSApp];
  _statusLabel = [NSTextField labelWithString:
      @"Port 0: Arrows + Space     Port 1: W/A/S/D + F (US positions)"];
  _statusLabel.frame = NSMakeRect(16.0, 12.0,
                                  MAX(container.bounds.size.width - 132.0, 1.0),
                                  20.0);
  _statusLabel.autoresizingMask = NSViewWidthSizable | NSViewMaxYMargin;
  _statusLabel.accessibilityLabel = _statusLabel.stringValue;
  _statusLabel.accessibilityHelp =
      @"W, A, S, D, and F use their US keyboard physical key positions. Held-key input is sampled at the start of each guest advance; a tap shorter than one frame can be missed.";
  _openButton = [NSButton buttonWithTitle:@"Open…"
                                   target:self
                                   action:@selector(openContent:)];
  _openButton.frame = NSMakeRect(MAX(container.bounds.size.width - 104.0, 1.0),
                                 8.0, 88.0, 28.0);
  _openButton.autoresizingMask = NSViewMinXMargin | NSViewMaxYMargin;
  _openButton.accessibilityLabel = @"Open content";
  [container addSubview:_gameView];
  [container addSubview:_statusLabel];
  [container addSubview:_openButton];
  _window.contentView = container;
  [_window center];
  [_window makeKeyAndOrderFront:nil];
  [NSApp activateIgnoringOtherApps:YES];
  [_window makeFirstResponder:_gameView];

  NSMenu *mainMenu = [[NSMenu alloc] initWithTitle:@"libfuturo"];
  NSMenuItem *fileItem = [[NSMenuItem alloc] initWithTitle:@"File"
                                                    action:nil
                                             keyEquivalent:@""];
  NSMenu *fileMenu = [[NSMenu alloc] initWithTitle:@"File"];
  NSMenuItem *openItem = [[NSMenuItem alloc] initWithTitle:@"Open…"
                                                   action:@selector(openContent:)
                                            keyEquivalent:@"o"];
  openItem.target = self;
  [fileMenu addItem:openItem];
  fileItem.submenu = fileMenu;
  [mainMenu addItem:fileItem];
  NSApp.mainMenu = mainMenu;

  _gameView.presentationHandler = ^(LFHostFrame *frame) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || strongSelf->_closeRequested ||
        strongSelf->_session == nil ||
        frame.generation != strongSelf->_activeGeneration) {
      return;
    }
    if (!strongSelf->_steadyUpdatesStarted) {
      strongSelf->_steadyUpdatesStarted = YES;
      [strongSelf->_session
          startSteadyUpdatesWithCompletion:^(BOOL success, NSError *error) {
            LFHostApplicationDelegate *completedSelf = weakSelf;
            if (completedSelf == nil || success) {
              return;
            }
            [completedSelf showOpenError:error];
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
  if (self.contentPath.length > 0U) {
    [self beginOpenContentAtPath:self.contentPath];
  } else {
    [self showOpenPanel];
  }
}
- (void)updateOpenAction {
  if (_openButton != nil) {
    _openButton.enabled = !_opening && !_closeRequested && _openPanel == nil &&
                          _errorAlert == nil;
  }
}
- (void)openContent:(id)sender {
  (void)sender;
  [self showOpenPanel];
}
- (void)showOpenPanel {
  if (_closeRequested || _opening || _openPanel != nil || _errorAlert != nil) {
    return;
  }
  NSOpenPanel *panel = [NSOpenPanel openPanel];
  panel.canChooseFiles = YES;
  panel.canChooseDirectories = NO;
  panel.allowsMultipleSelection = NO;
  UTType *contentType = [UTType typeWithFilenameExtension:@"a78"];
  panel.allowedContentTypes = contentType == nil ? @[] : @[contentType];
  _openPanel = panel;
  [self updateOpenAction];
  __weak LFHostApplicationDelegate *weakSelf = self;
  [panel beginSheetModalForWindow:_window
                completionHandler:^(NSModalResponse response) {
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf != nil) {
      [strongSelf completeOpenPanel:panel
                           response:response
                         selectedURL:response == NSModalResponseOK ? panel.URL : nil];
    }
  }];
  if (self.testPanelFlow || self.testCliRetry) {
    const NSUInteger panelStep = _testPanelStep;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(250U * NSEC_PER_MSEC)),
                   dispatch_get_main_queue(), ^{
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf == nil || strongSelf->_openPanel != panel ||
          strongSelf->_testPanelStep != panelStep) {
        return;
      }
      if (strongSelf.testCliRetry && panelStep == 0U) {
        NSURL *selectedURL = [NSURL fileURLWithPath:strongSelf.testRetryPath];
        [panel orderOut:nil];
        [strongSelf completeOpenPanel:panel
                             response:NSModalResponseOK
                           selectedURL:selectedURL];
      } else if (panelStep == 0U && strongSelf.testPanelFlow) {
        [panel cancel:nil];
      } else if (panelStep >= 1U &&
                 panelStep <= strongSelf.testFailurePaths.count) {
        NSString *path = strongSelf.testFailurePaths[panelStep - 1U];
        NSURL *selectedURL = [NSURL fileURLWithPath:path];
        [panel orderOut:nil];
        [strongSelf completeOpenPanel:panel
                             response:NSModalResponseOK
                           selectedURL:selectedURL];
      } else if (panelStep == strongSelf.testFailurePaths.count + 1U) {
        NSURL *selectedURL = [NSURL fileURLWithPath:strongSelf.testRetryPath];
        [panel orderOut:nil];
        [strongSelf completeOpenPanel:panel
                             response:NSModalResponseOK
                           selectedURL:selectedURL];
      }
    });
  }
}
- (void)completeOpenPanel:(NSOpenPanel *)panel
                  response:(NSModalResponse)response
                selectedURL:(NSURL *)selectedURL {
  if (_openPanel != panel) {
    return;
  }
  _openPanel = nil;
  if (_closeRequested) {
    [self updateOpenAction];
    return;
  }
  if (response != NSModalResponseOK || selectedURL == nil) {
    if (self.testPanelFlow && _testPanelStep == 0U) {
      ++_testPanelCancels;
      @synchronized(self) {
        _testCancelWasIdle = _testInstancesCreated == 0U &&
                             _testLoadsStarted == 0U &&
                             _testInstancesDestroyed == 0U;
      }
      _testPanelStep = 1U;
      [self showOpenPanel];
    } else {
      [self updateOpenAction];
    }
    [self restoreGameViewFocus];
    return;
  }
  if (self.testPanelFlow) {
    ++_testSelections;
    if (_testPanelStep == self.testFailurePaths.count) {
      _testFailOutputAllocationOnNextOpen = YES;
    }
    ++_testPanelStep;
  } else if (self.testCliRetry) {
    ++_testSelections;
  }
  [self restoreGameViewFocus];
  [self beginOpenContentAtPath:selectedURL.path];
}
- (void)restoreGameViewFocus {
  if (!_closeRequested && _window.isKeyWindow && _openPanel == nil &&
      _errorAlert == nil && _gameView != nil) {
    [_window makeFirstResponder:_gameView];
  }
}
- (void)windowDidBecomeKey:(NSNotification *)notification {
  (void)notification;
  [self restoreGameViewFocus];
}
- (void)beginOpenContentAtPath:(NSString *)path {
  if (_opening || _closeRequested || path.length == 0U) {
    return;
  }
  _opening = YES;
  _activeGeneration = 0U;
  _steadyUpdatesStarted = NO;
  [_gameView clearFrame];
  [self updateOpenAction];
  __weak LFHostApplicationDelegate *weakSelf = self;
  void (^startOpen)(void) = ^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil || strongSelf->_closeRequested) {
      return;
    }
    BOOL failOutputAllocation = strongSelf->_testFailOutputAllocationOnNextOpen;
    strongSelf->_testFailOutputAllocationOnNextOpen = NO;
    LFHostSessionObserver observer = nil;
    if (strongSelf.testPanelFlow || strongSelf.testCliRetry) {
      @synchronized(strongSelf) {
        strongSelf->_testOpenCreateCountBefore = strongSelf->_testInstancesCreated;
        strongSelf->_testOpenLoadCountBefore = strongSelf->_testLoadsStarted;
        strongSelf->_testOpenLoadFinishCountBefore = strongSelf->_testLoadsFinished;
        strongSelf->_testOpenLoadAcceptedCountBefore = strongSelf->_testLoadsAccepted;
        strongSelf->_testOpenBufferCountBefore = strongSelf->_testBuffersAllocated;
        strongSelf->_testOpenDestroyCountBefore = strongSelf->_testInstancesDestroyed;
      }
      __block BOOL destroyed = NO;
      observer = ^(LFHostSessionEvent event, LFHostFrame *frame,
                   NSData *audioSamples, NSUInteger capacity,
                   uint32_t inputButtons) {
        (void)frame;
        (void)audioSamples;
        (void)capacity;
        (void)inputButtons;
        LFHostApplicationDelegate *observerSelf = weakSelf;
        if (observerSelf == nil) {
          return;
        }
        @synchronized(observerSelf) {
          if (destroyed && event != LFHostSessionEventInstanceDestroyed) {
            observerSelf->_testFlowFailed = YES;
          }
          switch (event) {
            case LFHostSessionEventAdvanceStarted:
              ++observerSelf->_testAdvancesStarted;
              break;
            case LFHostSessionEventInstanceCreated:
              ++observerSelf->_testInstancesCreated;
              break;
            case LFHostSessionEventLoadStarted:
              ++observerSelf->_testLoadsStarted;
              break;
            case LFHostSessionEventLoadFinished:
              ++observerSelf->_testLoadsFinished;
              break;
            case LFHostSessionEventLoadAccepted:
              ++observerSelf->_testLoadsAccepted;
              break;
            case LFHostSessionEventOutputBuffersAllocated:
              ++observerSelf->_testBuffersAllocated;
              break;
            case LFHostSessionEventContentReleased:
              ++observerSelf->_testContentReleased;
              break;
            case LFHostSessionEventInstanceDestroyed:
              if (destroyed) {
                observerSelf->_testFlowFailed = YES;
              }
              destroyed = YES;
              ++observerSelf->_testInstancesDestroyed;
              break;
            case LFHostSessionEventAdvanceFinished:
            case LFHostSessionEventInputSampled:
            case LFHostSessionEventCoreAdvanceStarted:
              break;
          }
        }
      };
    }
    LFHostOutputAllocator allocator = nil;
    if (failOutputAllocation) {
      allocator = ^void *(size_t count, size_t size) {
        (void)count;
        (void)size;
        return NULL;
      };
    }
    __block __weak LFHostSession *weakSession = nil;
    LFHostSession *session = [[LFHostSession alloc]
        initWithFrameHandler:^(LFHostFrame *frame) {
          LFHostApplicationDelegate *frameSelf = weakSelf;
          if (frameSelf == nil || frameSelf->_closeRequested ||
              frameSelf->_session != weakSession) {
            return;
          }
          frameSelf->_activeGeneration = frame.generation;
          [frameSelf->_gameView showFrame:frame];
        }
        callbackQueue:dispatch_get_main_queue()
                clock:nil
             observer:observer
      outputAllocator:allocator];
    weakSession = session;
    strongSelf->_session = session;
    [session setInputButtons:strongSelf->_inputState.buttons];
    [session openContentAtPath:path completion:^(BOOL success, NSError *error) {
      LFHostApplicationDelegate *completedSelf = weakSelf;
      if (completedSelf == nil || completedSelf->_session != weakSession) {
        return;
      }
      completedSelf->_opening = NO;
      [completedSelf updateOpenAction];
      if (success) {
        return;
      }
      [completedSelf showOpenError:error];
    }];
  };
  LFHostSession *previousSession = _session;
  _session = nil;
  if (previousSession != nil) {
    [previousSession stopWithCompletion:startOpen];
  } else {
    startOpen();
  }
}
- (void)showOpenError:(NSError *)error {
  if (_closeRequested || _errorAlert != nil) {
    return;
  }
  _opening = NO;
  if (self.testPanelFlow || self.testCliRetry) {
    @synchronized(self) {
      const NSUInteger createDelta =
          _testInstancesCreated - _testOpenCreateCountBefore;
      const NSUInteger loadDelta = _testLoadsStarted - _testOpenLoadCountBefore;
      const NSUInteger loadFinishDelta =
          _testLoadsFinished - _testOpenLoadFinishCountBefore;
      const NSUInteger acceptedDelta =
          _testLoadsAccepted - _testOpenLoadAcceptedCountBefore;
      const NSUInteger bufferDelta =
          _testBuffersAllocated - _testOpenBufferCountBefore;
      const NSUInteger contentReleaseDelta =
          _testContentReleased - _testOpenLoadCountBefore;
      const NSUInteger destroyDelta =
          _testInstancesDestroyed - _testOpenDestroyCountBefore;
      if (![error.domain isEqualToString:LFHostSessionErrorDomain]) {
        _testFlowFailed = YES;
      }
      if (loadDelta == 0U) {
        if (createDelta != 0U || loadFinishDelta != 0U ||
            contentReleaseDelta != 0U || destroyDelta != 0U ||
            error.code != LFHostSessionErrorReader ||
            error.userInfo[NSUnderlyingErrorKey] == nil) {
          _testFlowFailed = YES;
        } else {
          ++_testReaderFailures;
        }
      } else if (createDelta != 1U || loadDelta != 1U ||
                 loadFinishDelta != 1U || destroyDelta != 1U ||
                 contentReleaseDelta != 1U || acceptedDelta > 1U ||
                 bufferDelta > 1U ||
                 ![error.domain isEqualToString:LFHostSessionErrorDomain]) {
        _testFlowFailed = YES;
      } else if (acceptedDelta == 0U && bufferDelta == 0U) {
        if (error.code != LFHostSessionErrorLoad ||
            error.userInfo[LFHostSessionCoreStatusKey] == nil) {
          _testFlowFailed = YES;
        }
        ++_testLoadFailures;
      } else if (acceptedDelta == 1U && bufferDelta == 0U) {
        if (error.code != LFHostSessionErrorOutputAllocation) {
          _testFlowFailed = YES;
        }
        ++_testOutputAllocationFailures;
      } else {
        _testFlowFailed = YES;
      }
      ++_testErrorsShown;
    }
  }
  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = @"Could not open content";
  alert.informativeText =
      @"The selected content could not be opened. Check that it is supported and try again.";
  if (self.testPanelFlow || self.testCliRetry) {
    @synchronized(self) {
      for (NSString *failurePath in self.testFailurePaths) {
        if ([alert.messageText containsString:failurePath] ||
            [alert.informativeText containsString:failurePath]) {
          _testFlowFailed = YES;
        }
      }
      if ([alert.messageText containsString:self.testRetryPath] ||
          [alert.informativeText containsString:self.testRetryPath]) {
        _testFlowFailed = YES;
      }
    }
  }
  [alert addButtonWithTitle:@"OK"];
  _errorAlert = alert;
  [self updateOpenAction];
  __weak LFHostApplicationDelegate *weakSelf = self;
  [alert beginSheetModalForWindow:_window completionHandler:^(NSModalResponse response) {
    (void)response;
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    strongSelf->_errorAlert = nil;
    if (strongSelf.testPanelFlow || strongSelf.testCliRetry) {
      @synchronized(strongSelf) {
        ++strongSelf->_testErrorsDismissed;
      }
    }
    [strongSelf updateOpenAction];
    if (strongSelf.testCliRetry && !strongSelf->_testCliRetryPanelShown) {
      strongSelf->_testCliRetryPanelShown = YES;
      [strongSelf showOpenPanel];
    } else if (strongSelf.testPanelFlow &&
        strongSelf->_testPanelStep <= strongSelf.testFailurePaths.count + 1U) {
      [strongSelf showOpenPanel];
    }
    [strongSelf restoreGameViewFocus];
  }];
  if (self.testPanelFlow || self.testCliRetry) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)(250U * NSEC_PER_MSEC)),
                   dispatch_get_main_queue(), ^{
      LFHostApplicationDelegate *strongSelf = weakSelf;
      if (strongSelf == nil || strongSelf->_errorAlert != alert ||
          alert.buttons.count == 0U) {
        return;
      }
      [alert.buttons.firstObject performClick:nil];
    });
  }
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
          _window.firstResponder != _gameView ||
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
    if (_openPanel != nil) {
      [_openPanel cancel:nil];
    }
    __weak LFHostApplicationDelegate *weakSelf = self;
    LFHostSession *session = _session;
    if (session == nil) {
      _closeReady = YES;
      [_window performClose:nil];
    } else {
      [session stopWithCompletion:^{
        LFHostApplicationDelegate *strongSelf = weakSelf;
        if (strongSelf == nil) {
          return;
        }
        strongSelf->_closeReady = YES;
        [strongSelf->_window performClose:nil];
      }];
    }
  }
  return NO;
}
- (void)windowWillClose:(NSNotification *)notification {
  (void)notification;
  [_inputState stopObserving];
  if (self.closeAfterPresentations > 0U && _testCloseCompleted) {
    if (lf_test_panel_flow) {
      @synchronized(self) {
        const BOOL countersMatch =
            !_testFlowFailed && _testPanelCancels == 1U && _testCancelWasIdle &&
            _testErrorsShown == self.testFailurePaths.count &&
            _testErrorsDismissed == self.testFailurePaths.count &&
            _testSelections == self.testFailurePaths.count + 1U &&
            _testReaderFailures == 6U && _testLoadFailures == 2U &&
            _testOutputAllocationFailures == 1U &&
            _testInstancesCreated == 4U && _testLoadsStarted == 4U &&
            _testLoadsFinished == 4U && _testLoadsAccepted == 2U &&
            _testContentReleased == 4U && _testBuffersAllocated == 1U &&
            _testInstancesDestroyed == 4U && _testAdvancesStarted >= 2U;
        if (!countersMatch) {
          (void)fprintf(stderr, "native host open retry: flow oracle failed\n");
          exit(EXIT_FAILURE);
        }
      }
    } else if (lf_test_cli_retry) {
      @synchronized(self) {
        const BOOL countersMatch =
            !_testFlowFailed && _testCliRetryPanelShown &&
            _testErrorsShown == 1U && _testErrorsDismissed == 1U &&
            _testSelections == 1U && _testReaderFailures == 0U &&
            _testLoadFailures == 1U && _testOutputAllocationFailures == 0U &&
            _testInstancesCreated == 2U && _testLoadsStarted == 2U &&
            _testLoadsFinished == 2U && _testLoadsAccepted == 1U &&
            _testContentReleased == 2U && _testBuffersAllocated == 1U &&
            _testInstancesDestroyed == 2U && _testAdvancesStarted >= 2U;
        if (!countersMatch) {
          (void)fprintf(stderr, "native host CLI retry: flow oracle failed\n");
          exit(EXIT_FAILURE);
        }
      }
    }
    if (lf_test_result_path != nil &&
        !lf_write_test_result(lf_test_result_path)) {
      (void)fprintf(stderr, "could not write native host smoke result\n");
      exit(EXIT_FAILURE);
    }
    if (lf_test_panel_flow) {
      (void)printf("installed_macos_host: picker=present cancel=idle reader=6 "
                   "load=2 allocation=1 retry=presented result=pass\n");
    } else if (lf_test_cli_retry) {
      (void)printf("installed_macos_host: cli=invalid-load "
                   "error=after-cleanup retry=presented result=pass\n");
    } else {
      (void)printf("installed_macos_host: profile=muhtari-ntsc-v1 "
                   "native-window=pass presentation=pass close=pass result=pass\n");
    }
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
                               NSArray<NSString *> **testFailurePaths,
                               NSString **testRetryPath,
                               BOOL *testPanelFlow,
                               BOOL *testCliRetry,
                               NSUInteger *closeAfterPresentations,
                               NSString **testResultPath) {
  BOOL foundContent = NO;
  BOOL foundResultPath = NO;
  BOOL foundRetryPath = NO;
  NSMutableArray<NSString *> *failurePaths = [NSMutableArray array];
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
    } else if (strcmp(argv[index], "--test-panel-flow") == 0) {
      if (*testPanelFlow) {
        return NO;
      }
      *testPanelFlow = YES;
    } else if (strcmp(argv[index], "--test-cli-retry") == 0 &&
               index + 1 < argc) {
      if (*testCliRetry || foundRetryPath) {
        return NO;
      }
      *testRetryPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testRetryPath == nil || (*testRetryPath).length == 0U) {
        return NO;
      }
      *testCliRetry = YES;
      foundRetryPath = YES;
    } else if (strcmp(argv[index], "--test-panel-failure") == 0 &&
               index + 1 < argc) {
      NSString *failurePath = [NSString stringWithUTF8String:argv[++index]];
      if (failurePath == nil || failurePath.length == 0U) {
        return NO;
      }
      [failurePaths addObject:failurePath];
    } else if (strcmp(argv[index], "--test-retry") == 0 && index + 1 < argc) {
      if (foundRetryPath) {
        return NO;
      }
      *testRetryPath = [NSString stringWithUTF8String:argv[++index]];
      if (*testRetryPath == nil || (*testRetryPath).length == 0U) {
        return NO;
      }
      foundRetryPath = YES;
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
  if (foundContent && *testPanelFlow) {
    return NO;
  }
  if (*testPanelFlow &&
      (*testCliRetry || failurePaths.count == 0U || !foundRetryPath)) {
    return NO;
  }
  if (*testCliRetry &&
      (!foundContent || failurePaths.count != 0U || !foundRetryPath)) {
    return NO;
  }
  if (!*testPanelFlow && !*testCliRetry &&
      (failurePaths.count != 0U || foundRetryPath)) {
    return NO;
  }
  *testFailurePaths = [failurePaths copy];
  *closeAfterPresentations = closeCount;
  if ((foundResultPath && closeCount == 0U) ||
      ((*testPanelFlow || *testCliRetry) &&
       (!foundResultPath || closeCount == 0U))) {
    return NO;
  }
  return YES;
}

static BOOL lf_write_test_result(NSString *path) {
  const char *marker = lf_test_panel_flow
      ? "installed_macos_host: picker=present cancel=idle reader=6 load=2 "
        "allocation=1 retry=presented result=pass\n"
      : lf_test_cli_retry
      ? "installed_macos_host: cli=invalid-load error=after-cleanup "
        "retry=presented result=pass\n"
      : "installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass "
        "presentation=pass close=pass result=pass\n";
  const size_t markerLength = strlen(marker);
  int descriptor = open(path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC,
                        S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return NO;
  }
  size_t offset = 0U;
  while (offset < markerLength) {
    const ssize_t count = write(descriptor, marker + offset,
                                markerLength - offset);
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
    NSArray<NSString *> *testFailurePaths = nil;
    NSString *testRetryPath = nil;
    NSString *testResultPath = nil;
    BOOL testPanelFlow = NO;
    BOOL testCliRetry = NO;
    NSUInteger closeAfterPresentations = 0U;
    if (!lf_parse_arguments(argc, argv, &contentPath,
                            &testFailurePaths, &testRetryPath, &testPanelFlow,
                            &testCliRetry,
                            &closeAfterPresentations, &testResultPath)) {
      (void)fprintf(stderr,
                    "usage: installed_macos_host [--content <file>] [--test-close-after-presentations count --test-result-file path] [--test-panel-flow --test-panel-failure path... --test-retry path] [--content invalid --test-cli-retry path]\n");
      return EXIT_FAILURE;
    }
    lf_test_result_path = testResultPath;
    lf_test_panel_flow = testPanelFlow;
    lf_test_cli_retry = testCliRetry;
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
    delegate.testFailurePaths = testFailurePaths;
    delegate.testRetryPath = testRetryPath;
    delegate.testPanelFlow = testPanelFlow;
    delegate.testCliRetry = testCliRetry;
    delegate.closeAfterPresentations = closeAfterPresentations;
    [application setDelegate:delegate];
    [delegate startHost];
    [application run];
    return delegate.exitCode;
  }
}
