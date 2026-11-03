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
static NSString *lf_test_progress_path = nil;
static BOOL lf_test_panel_flow = NO;
static BOOL lf_test_cli_retry = NO;

typedef NS_ENUM(NSUInteger, LFHostTestDrainMode) {
  LFHostTestDrainModeNone = 0,
  LFHostTestDrainModeWindowClose = 1,
  LFHostTestDrainModeTerminate = 2,
  LFHostTestDrainModeLoadErrorClose = 3,
};

static LFHostTestDrainMode lf_test_drain_mode = LFHostTestDrainModeNone;

static BOOL lf_write_test_result(NSString *path);
static const char *lf_test_result_marker(void);
static void lf_append_test_progress(NSString *line);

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
  uint64_t _lastPresentedGeneration;
  uint64_t _lastPresentedSequence;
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
  _videoLayer.contentsGravity = kCAGravityResize;
  _videoLayer.magnificationFilter = kCAFilterNearest;
  _videoLayer.minificationFilter = kCAFilterNearest;
  _videoLayer.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
  [backingLayer addSublayer:_videoLayer];
  return backingLayer;
}
- (void)layout {
  [super layout];
  [self updateVideoGeometry];
}
- (void)viewDidChangeBackingProperties {
  [super viewDidChangeBackingProperties];
  [self updateVideoGeometry];
}
- (void)updateVideoGeometry {
  if (self.layer == nil) {
    return;
  }
  const CGFloat backingScale = self.window != nil
                                   ? self.window.backingScaleFactor
                                   : self.layer.contentsScale;
  self.layer.contentsScale = backingScale > 0.0 ? backingScale : 1.0;
  _videoLayer.contentsScale = self.layer.contentsScale;
  _videoLayer.frame = [LFDisplayAdapter
      destinationRectForBounds:self.layer.bounds
                  backingScale:self.layer.contentsScale];
  if (_frame != nil) {
    [self updateLayer];
  }
}
- (void)showFrame:(LFHostFrame *)frame {
  if (![NSThread isMainThread] || frame == nil) {
    return;
  }
  _frame = frame;
  if ((lf_test_panel_flow || lf_test_cli_retry) && frame.sequence <= 3U) {
    lf_append_test_progress([NSString
        stringWithFormat:@"view-frame: generation=%llu sequence=%llu\n",
                             (unsigned long long)frame.generation,
                             (unsigned long long)frame.sequence]);
  }
  [self setNeedsDisplay:YES];
  [self updateLayer];
}
- (void)clearFrame {
  _frame = nil;
  _videoLayer.contents = nil;
  [self setNeedsDisplay:YES];
}
- (void)updateLayer {
  if (_frame == nil || _frame.displaySurface.rgbaBytes.length !=
                            (NSUInteger)(LFDisplayWidth * LFDisplayHeight *
                                         LFDisplayBytesPerPixel)) {
    return;
  }
  CGImageRef image =
      [LFDisplayAdapter copyCGImageForSurface:_frame.displaySurface];
  if (image == NULL) {
    return;
  }
  __weak LFHostView *weakSelf = self;
  LFHostFrame *frame = _frame;
  [CATransaction begin];
  [CATransaction setCompletionBlock:^{
    dispatch_async(dispatch_get_main_queue(), ^{
      LFHostView *strongSelf = weakSelf;
      if (strongSelf == nil ||
          strongSelf->_frame.generation != frame.generation ||
          strongSelf.window == nil || !strongSelf.window.isVisible ||
          strongSelf->_videoLayer.contents == nil) {
        return;
      }
      if (frame.generation < strongSelf->_lastPresentedGeneration ||
          (strongSelf->_lastPresentedGeneration == frame.generation &&
           frame.sequence <= strongSelf->_lastPresentedSequence)) {
        return;
      }
      strongSelf->_lastPresentedGeneration = frame.generation;
      strongSelf->_lastPresentedSequence = frame.sequence;
      ++strongSelf->_completedPresentations;
      if ((lf_test_panel_flow || lf_test_cli_retry) &&
          strongSelf->_completedPresentations <= 3U) {
        lf_append_test_progress([NSString
            stringWithFormat:@"presentation: count=%llu generation=%llu sequence=%llu\n",
                                 (unsigned long long)strongSelf->_completedPresentations,
                                 (unsigned long long)frame.generation,
                                 (unsigned long long)frame.sequence]);
      }
      if (strongSelf.presentationHandler != nil) {
        strongSelf.presentationHandler(frame);
      }
    });
  }];
  _videoLayer.contents = (__bridge id)image;
  [CATransaction commit];
  CGImageRelease(image);
  if ((lf_test_panel_flow || lf_test_cli_retry) && frame.sequence <= 3U) {
    lf_append_test_progress([NSString
        stringWithFormat:@"layer-set: generation=%llu sequence=%llu\n",
                             (unsigned long long)frame.generation,
                             (unsigned long long)frame.sequence]);
  }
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
@property(nonatomic) LFHostTestDrainMode testDrainMode;
@property(nonatomic) NSUInteger closeAfterPresentations;
@property(nonatomic) int exitCode;
@property(nonatomic, readonly) BOOL testCloseCompleted;
- (void)startHost;
- (void)openContent:(nullable id)sender;
- (BOOL)finishDrainTest;
- (void)blockGuestCallForDrainTest;
- (void)requestDrainWithCompletion:(dispatch_block_t)completion;
- (void)requestTestDrain:(NSTimer *)timer;
- (void)releaseTestGuestBarrier:(NSTimer *)timer;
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
  BOOL _testDrainBarrierScheduled;
  BOOL _testDrainRequestReturned;
  BOOL _testDrainMainSentinel;
  BOOL _testDrainKeyConsumed;
  BOOL _testDrainResizeHandled;
  BOOL _testDrainBarrierTimedOut;
  BOOL _testDrainCompletionSeen;
  BOOL _testDrainErrorSuppressed;
  BOOL _testDrainWindowClosed;
  BOOL _testDrainApplicationWillTerminate;
  BOOL _drainInitiated;
  BOOL _terminationReplyPending;
  dispatch_semaphore_t _testDrainRelease;
  NSMutableArray<dispatch_block_t> *_drainCompletions;
  NSUInteger _testDrainEventOrder;
  NSUInteger _testDrainAdvanceStartedOrder;
  NSUInteger _testDrainInputSampledOrder;
  NSUInteger _testDrainCoreAdvanceStartedOrder;
  NSUInteger _testDrainAdvanceFinishedOrder;
  NSUInteger _testDrainLoadStartedOrder;
  NSUInteger _testDrainLoadFinishedOrder;
  NSUInteger _testDrainContentReleasedOrder;
  NSUInteger _testDrainDestroyOrder;
  NSUInteger _testDrainBuffersReleasedOrder;
  NSUInteger _testDrainCompletionOrder;
  NSUInteger _testDrainAdvanceFinishedCount;
  NSUInteger _testDrainLoadStartedCount;
  NSUInteger _testDrainLoadFinishedCount;
  NSUInteger _testDrainContentReleasedCount;
  NSUInteger _testDrainDestroyCount;
  NSUInteger _testDrainBuffersReleasedCount;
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
- (void)blockGuestCallForDrainTest {
  __weak LFHostApplicationDelegate *weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf != nil) {
      [NSTimer scheduledTimerWithTimeInterval:0.05
                                       target:strongSelf
                                     selector:@selector(requestTestDrain:)
                                     userInfo:nil
                                      repeats:NO];
    }
  });
  const dispatch_time_t limit =
      dispatch_time(DISPATCH_TIME_NOW, (int64_t)(8U * NSEC_PER_SEC));
  if (dispatch_semaphore_wait(_testDrainRelease, limit) != 0) {
    @synchronized(self) {
      _testDrainBarrierTimedOut = YES;
    }
  }
}
- (void)requestTestDrain:(NSTimer *)timer {
  (void)timer;
  NSAssert([NSThread isMainThread], @"drain test actions must run on AppKit");
  if (self.testDrainMode == LFHostTestDrainModeTerminate) {
    _testDrainRequestReturned = YES;
    NSTimer *sentinelTimer = [NSTimer
        timerWithTimeInterval:0.05
                       target:self
                     selector:@selector(releaseTestGuestBarrier:)
                     userInfo:nil
                      repeats:NO];
    [[NSRunLoop mainRunLoop] addTimer:sentinelTimer
                              forMode:NSRunLoopCommonModes];
    [NSApp terminate:nil];
  } else {
    [_window performClose:nil];
    [_window performClose:nil];
    _testDrainRequestReturned = YES;
    NSTimer *sentinelTimer = [NSTimer
        timerWithTimeInterval:0.05
                       target:self
                     selector:@selector(releaseTestGuestBarrier:)
                     userInfo:nil
                      repeats:NO];
    [[NSRunLoop mainRunLoop] addTimer:sentinelTimer
                              forMode:NSRunLoopCommonModes];
  }
}
- (void)releaseTestGuestBarrier:(NSTimer *)timer {
  (void)timer;
  NSAssert([NSThread isMainThread], @"drain test sentinel must run on AppKit");
  NSEvent *keyDown = [NSEvent
      keyEventWithType:NSEventTypeKeyDown
             location:NSZeroPoint
        modifierFlags:0
            timestamp:NSProcessInfo.processInfo.systemUptime
         windowNumber:_window.windowNumber
              context:nil
           characters:@"w"
  charactersIgnoringModifiers:@"w"
            isARepeat:NO
              keyCode:13U];
  NSEvent *keyUp = [NSEvent
      keyEventWithType:NSEventTypeKeyUp
             location:NSZeroPoint
        modifierFlags:0
            timestamp:NSProcessInfo.processInfo.systemUptime
         windowNumber:_window.windowNumber
              context:nil
           characters:@"w"
  charactersIgnoringModifiers:@"w"
            isARepeat:NO
              keyCode:13U];
  [_gameView keyDown:keyDown];
  _testDrainKeyConsumed = (_inputState.buttons & UINT32_C(0x1000)) != 0U;
  [_gameView keyUp:keyUp];
  NSRect resizedFrame = _window.frame;
  resizedFrame.size.width += 1.0;
  [_window setFrame:resizedFrame display:YES];
  _testDrainResizeHandled = _window.frame.size.width == resizedFrame.size.width;
  _statusLabel.stringValue = @"Shutdown drain is responsive";
  _testDrainMainSentinel =
      _testDrainKeyConsumed && _inputState.buttons == 0U &&
      _testDrainResizeHandled &&
      [_statusLabel.stringValue isEqualToString:@"Shutdown drain is responsive"];
  dispatch_semaphore_signal(_testDrainRelease);
}
- (void)requestDrainWithCompletion:(dispatch_block_t)completion {
  NSAssert([NSThread isMainThread], @"session drain requests must run on AppKit");
  _closeRequested = YES;
  if (_openPanel != nil) {
    [_openPanel cancel:nil];
  }
  if (completion != nil) {
    if (_drainCompletions == nil) {
      _drainCompletions = [NSMutableArray array];
    }
    [_drainCompletions addObject:[completion copy]];
  }
  if (_drainInitiated) {
    return;
  }
  _drainInitiated = YES;
  __weak LFHostApplicationDelegate *weakSelf = self;
  void (^finishDrain)(void) = ^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    strongSelf->_closeReady = YES;
    strongSelf->_testDrainCompletionSeen =
        strongSelf.testDrainMode != LFHostTestDrainModeNone;
    if (strongSelf->_testDrainCompletionSeen) {
      @synchronized(strongSelf) {
        strongSelf->_testDrainCompletionOrder =
            ++strongSelf->_testDrainEventOrder;
      }
    }
    NSArray<dispatch_block_t> *completions =
        strongSelf->_drainCompletions != nil
            ? [strongSelf->_drainCompletions copy]
            : @[];
    [strongSelf->_drainCompletions removeAllObjects];
    for (dispatch_block_t drainCompletion in completions) {
      drainCompletion();
    }
  };
  LFHostSession *session = _session;
  if (session == nil) {
    dispatch_async(dispatch_get_main_queue(), finishDrain);
  } else {
    [session stopWithCompletion:finishDrain];
  }
}
- (void)startHost {
  if (_didStart) {
    return;
  }
  _didStart = YES;
  if (self.testDrainMode != LFHostTestDrainModeNone) {
    _testDrainRelease = dispatch_semaphore_create(0);
  }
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
  _gameView.accessibilityLabel = @"Atari 7800 display";
  _gameView.accessibilityHelp =
      @"The warm NTSC colors are an emulator palette approximation, not calibrated Atari hardware or CRT output.";
  [_inputState observeWindow:_window application:NSApp];
  _statusLabel = [NSTextField labelWithString:
      @"Port 0: Arrows + Space     Port 1: W/A/S/D + F"];
  _statusLabel.frame = NSMakeRect(16.0, 12.0,
                                  MAX(container.bounds.size.width - 132.0, 1.0),
                                  20.0);
  _statusLabel.autoresizingMask = NSViewWidthSizable | NSViewMaxYMargin;
  _statusLabel.accessibilityLabel = _statusLabel.stringValue;
  _statusLabel.accessibilityHelp =
      @"W, A, S, D, and F are recognized by their typed letters and their US keyboard physical positions. Other keys in the game view are ignored. Held-key input is sampled at the start of each guest advance; a tap shorter than one frame can be missed. Display colors use a warm NTSC emulator palette approximation, not calibrated Atari hardware or CRT output.";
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
  if (self.testPanelFlow || self.testCliRetry) {
    lf_append_test_progress([NSString
        stringWithFormat:@"window: visible=%d key=%d screens=%lu content=%.0fx%.0f\n",
                             _window.isVisible, _window.isKeyWindow,
                             (unsigned long)NSScreen.screens.count,
                             container.bounds.size.width,
                             container.bounds.size.height]);
  }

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
      if (strongSelf.testPanelFlow || strongSelf.testCliRetry) {
        lf_append_test_progress(@"steady-start: requested\n");
      }
      [strongSelf->_session
          startSteadyUpdatesWithCompletion:^(BOOL success, NSError *error) {
            LFHostApplicationDelegate *completedSelf = weakSelf;
            if (completedSelf != nil &&
                (completedSelf.testPanelFlow || completedSelf.testCliRetry)) {
              lf_append_test_progress(success
                                          ? @"steady-start: success\n"
                                          : @"steady-start: failed\n");
            }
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
  if (self.testPanelFlow || self.testCliRetry) {
    lf_append_test_progress([NSString
        stringWithFormat:@"panel: step=%lu\n", (unsigned long)_testPanelStep]);
  }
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
  if (self.testPanelFlow || self.testCliRetry) {
    lf_append_test_progress([NSString
        stringWithFormat:@"panel-result: step=%lu selected=%d\n",
                             (unsigned long)_testPanelStep,
                             response == NSModalResponseOK && selectedURL != nil]);
  }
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
  if (self.testPanelFlow || self.testCliRetry) {
    lf_append_test_progress([NSString
        stringWithFormat:@"open-begin: panel-step=%lu\n",
                             (unsigned long)_testPanelStep]);
  }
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
    if (strongSelf.testPanelFlow || strongSelf.testCliRetry ||
        strongSelf.testDrainMode != LFHostTestDrainModeNone) {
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
        BOOL shouldBlockGuest = NO;
        @synchronized(observerSelf) {
          const BOOL isDrainTest =
              observerSelf.testDrainMode != LFHostTestDrainModeNone;
          const NSUInteger eventOrder =
              isDrainTest ? ++observerSelf->_testDrainEventOrder : 0U;
          if (destroyed &&
              event != LFHostSessionEventInstanceDestroyed &&
              event != LFHostSessionEventOutputBuffersReleased) {
            observerSelf->_testFlowFailed = YES;
          }
          switch (event) {
            case LFHostSessionEventAdvanceStarted:
              ++observerSelf->_testAdvancesStarted;
              if ((observerSelf.testPanelFlow || observerSelf.testCliRetry) &&
                  observerSelf->_testAdvancesStarted <= 3U) {
                lf_append_test_progress([NSString
                    stringWithFormat:@"advance-started: count=%lu\n",
                                         (unsigned long)observerSelf->_testAdvancesStarted]);
              }
              if (isDrainTest && observerSelf->_testAdvancesStarted == 2U) {
                observerSelf->_testDrainAdvanceStartedOrder = eventOrder;
                if (observerSelf.testDrainMode ==
                    LFHostTestDrainModeWindowClose ||
                    observerSelf.testDrainMode ==
                        LFHostTestDrainModeTerminate) {
                  shouldBlockGuest =
                      !observerSelf->_testDrainBarrierScheduled;
                }
              }
              break;
            case LFHostSessionEventInstanceCreated:
              ++observerSelf->_testInstancesCreated;
              break;
            case LFHostSessionEventLoadStarted:
              ++observerSelf->_testLoadsStarted;
              if (isDrainTest) {
                ++observerSelf->_testDrainLoadStartedCount;
                observerSelf->_testDrainLoadStartedOrder = eventOrder;
                if (observerSelf.testDrainMode ==
                    LFHostTestDrainModeLoadErrorClose) {
                  shouldBlockGuest =
                      !observerSelf->_testDrainBarrierScheduled;
                }
              }
              break;
            case LFHostSessionEventLoadFinished:
              ++observerSelf->_testLoadsFinished;
              if (isDrainTest) {
                ++observerSelf->_testDrainLoadFinishedCount;
                observerSelf->_testDrainLoadFinishedOrder = eventOrder;
              }
              break;
            case LFHostSessionEventLoadAccepted:
              ++observerSelf->_testLoadsAccepted;
              break;
            case LFHostSessionEventOutputBuffersAllocated:
              ++observerSelf->_testBuffersAllocated;
              break;
            case LFHostSessionEventContentReleased:
              ++observerSelf->_testContentReleased;
              if (isDrainTest) {
                ++observerSelf->_testDrainContentReleasedCount;
                observerSelf->_testDrainContentReleasedOrder = eventOrder;
              }
              break;
            case LFHostSessionEventInstanceDestroyed:
              if (destroyed) {
                observerSelf->_testFlowFailed = YES;
              }
              destroyed = YES;
              ++observerSelf->_testInstancesDestroyed;
              if (isDrainTest) {
                ++observerSelf->_testDrainDestroyCount;
                observerSelf->_testDrainDestroyOrder = eventOrder;
              }
              break;
            case LFHostSessionEventAdvanceFinished:
              if (isDrainTest) {
                ++observerSelf->_testDrainAdvanceFinishedCount;
                observerSelf->_testDrainAdvanceFinishedOrder = eventOrder;
              }
              break;
            case LFHostSessionEventInputSampled:
              if (isDrainTest &&
                  observerSelf->_testAdvancesStarted == 2U) {
                observerSelf->_testDrainInputSampledOrder = eventOrder;
              }
              break;
            case LFHostSessionEventCoreAdvanceStarted:
              if (isDrainTest &&
                  observerSelf->_testAdvancesStarted == 2U) {
                observerSelf->_testDrainCoreAdvanceStartedOrder = eventOrder;
              }
              break;
            case LFHostSessionEventOutputBuffersReleased:
              if (isDrainTest) {
                ++observerSelf->_testDrainBuffersReleasedCount;
                observerSelf->_testDrainBuffersReleasedOrder = eventOrder;
              }
              break;
            case LFHostSessionEventFrameInvalidationScheduled:
              break;
          }
          if (shouldBlockGuest) {
            observerSelf->_testDrainBarrierScheduled = YES;
          }
        }
        if (shouldBlockGuest) {
          [observerSelf blockGuestCallForDrainTest];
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
          if (frameSelf != nil &&
              (frameSelf.testPanelFlow || frameSelf.testCliRetry) &&
              frame.sequence <= 3U) {
            lf_append_test_progress([NSString
                stringWithFormat:@"session-frame: generation=%llu sequence=%llu\n",
                                     (unsigned long long)frame.generation,
                                     (unsigned long long)frame.sequence]);
          }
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
        if (completedSelf.testPanelFlow || completedSelf.testCliRetry) {
          lf_append_test_progress(@"open-result: success\n");
        }
        return;
      }
      if (completedSelf.testPanelFlow || completedSelf.testCliRetry) {
        lf_append_test_progress([NSString
            stringWithFormat:@"open-result: failure errors=%lu reader=%lu load=%lu allocation=%lu\n",
                                 (unsigned long)completedSelf->_testErrorsShown,
                                 (unsigned long)completedSelf->_testReaderFailures,
                                 (unsigned long)completedSelf->_testLoadFailures,
                                 (unsigned long)completedSelf->_testOutputAllocationFailures]);
      }
      if (completedSelf.testDrainMode ==
              LFHostTestDrainModeLoadErrorClose &&
          completedSelf->_closeRequested) {
        completedSelf->_testDrainErrorSuppressed = YES;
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
      lf_append_test_progress([NSString
          stringWithFormat:@"error-shown: count=%lu reader=%lu load=%lu allocation=%lu\n",
                               (unsigned long)_testErrorsShown,
                               (unsigned long)_testReaderFailures,
                               (unsigned long)_testLoadFailures,
                               (unsigned long)_testOutputAllocationFailures]);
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
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
  if (_closeReady) {
    return NSTerminateNow;
  }
  if (_terminationReplyPending) {
    return NSTerminateLater;
  }
  _terminationReplyPending = YES;
  __weak LFHostApplicationDelegate *weakSelf = self;
  [self requestDrainWithCompletion:^{
    LFHostApplicationDelegate *strongSelf = weakSelf;
    if (strongSelf == nil) {
      return;
    }
    [sender replyToApplicationShouldTerminate:YES];
  }];
  return NSTerminateLater;
}
- (void)applicationWillTerminate:(NSNotification *)notification {
  (void)notification;
  _testDrainApplicationWillTerminate =
      self.testDrainMode != LFHostTestDrainModeNone;
  [_inputState stopObserving];
  [_gameView clearFrame];
  if (self.testDrainMode != LFHostTestDrainModeNone) {
    if (![self finishDrainTest] ||
        !lf_write_test_result(lf_test_result_path)) {
      exit(EXIT_FAILURE);
    }
    (void)fputs(lf_test_result_marker(), stdout);
    (void)fflush(stdout);
    exit(EXIT_SUCCESS);
  }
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
    __weak LFHostApplicationDelegate *weakSelf = self;
    [self requestDrainWithCompletion:^{
        LFHostApplicationDelegate *strongSelf = weakSelf;
        if (strongSelf == nil) {
          return;
        }
        if (strongSelf.testDrainMode ==
            LFHostTestDrainModeLoadErrorClose) {
          dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                       (int64_t)(50U * NSEC_PER_MSEC)),
                         dispatch_get_main_queue(), ^{
            [strongSelf->_window performClose:nil];
          });
        } else {
          [strongSelf->_window performClose:nil];
        }
      }];
  }
  return NO;
}
- (void)windowWillClose:(NSNotification *)notification {
  (void)notification;
  _testDrainWindowClosed =
      self.testDrainMode != LFHostTestDrainModeNone;
  [_inputState stopObserving];
  if (self.closeAfterPresentations > 0U && _testCloseCompleted) {
    if (self.testPanelFlow || self.testCliRetry) {
      lf_append_test_progress([NSString
          stringWithFormat:@"window-close: presentations=%llu errors=%lu dismissed=%lu selections=%lu\n",
                               (unsigned long long)_gameView.completedPresentations,
                               (unsigned long)_testErrorsShown,
                               (unsigned long)_testErrorsDismissed,
                               (unsigned long)_testSelections]);
    }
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
- (BOOL)finishDrainTest {
  const BOOL advanceCase =
      self.testDrainMode == LFHostTestDrainModeWindowClose ||
      self.testDrainMode == LFHostTestDrainModeTerminate;
  const BOOL errorCase =
      self.testDrainMode == LFHostTestDrainModeLoadErrorClose;
  BOOL ordered = NO;
  if (advanceCase) {
    ordered = _testDrainAdvanceStartedOrder > 0U &&
              _testDrainAdvanceStartedOrder < _testDrainInputSampledOrder &&
              _testDrainInputSampledOrder < _testDrainCoreAdvanceStartedOrder &&
              _testDrainCoreAdvanceStartedOrder < _testDrainAdvanceFinishedOrder &&
              _testDrainAdvanceFinishedOrder < _testDrainDestroyOrder;
  } else if (errorCase) {
    ordered = _testDrainLoadStartedOrder > 0U &&
              _testDrainLoadStartedOrder < _testDrainContentReleasedOrder &&
              _testDrainContentReleasedOrder < _testDrainLoadFinishedOrder &&
              _testDrainLoadFinishedOrder < _testDrainDestroyOrder;
  }
  const BOOL common =
      _testDrainBarrierScheduled && !_testDrainBarrierTimedOut &&
      _testDrainRequestReturned && _testDrainMainSentinel &&
      _testDrainCompletionSeen && _testDrainCompletionOrder > 0U && ordered &&
      _testDrainDestroyCount == 1U &&
      _testDrainBuffersReleasedCount == 1U &&
      _testDrainDestroyOrder < _testDrainBuffersReleasedOrder &&
      _testDrainBuffersReleasedOrder < _testDrainCompletionOrder &&
      _testInstancesCreated == 1U && _testInstancesDestroyed == 1U &&
      _testLoadsFinished == 1U && _testContentReleased == 1U;
  const BOOL caseSpecific =
      errorCase
          ? (_testDrainLoadStartedCount == 1U &&
             _testDrainLoadFinishedCount == 1U &&
             _testDrainContentReleasedCount == 1U &&
             _testDrainErrorSuppressed && _errorAlert == nil &&
             _testAdvancesStarted == 0U && _testBuffersAllocated == 0U &&
             _testDrainWindowClosed && _testDrainApplicationWillTerminate)
          : (_testAdvancesStarted == 2U &&
             _testDrainLoadStartedCount == 1U &&
             _testDrainLoadFinishedCount == 1U &&
             _testDrainContentReleasedCount == 1U &&
             _testDrainAdvanceFinishedCount == 2U &&
             _testDrainAdvanceFinishedOrder < _testDrainDestroyOrder &&
             _testBuffersAllocated == 1U &&
             _testDrainKeyConsumed && _testDrainResizeHandled &&
             (self.testDrainMode == LFHostTestDrainModeTerminate
                  ? _testDrainApplicationWillTerminate
                  : (_testDrainWindowClosed &&
                     _testDrainApplicationWillTerminate)));
  const BOOL passed = common && caseSpecific;
  if (!passed) {
    (void)fprintf(stderr,
                  "native host lifecycle: drain oracle failed mode=%lu "
                  "advances=%lu loads=%lu destroyed=%lu released=%lu "
                  "timeout=%d sentinel=%d error-suppressed=%d\n",
                  (unsigned long)self.testDrainMode,
                  (unsigned long)_testAdvancesStarted,
                  (unsigned long)_testDrainLoadStartedCount,
                  (unsigned long)_testDrainDestroyCount,
                  (unsigned long)_testDrainBuffersReleasedCount,
                  _testDrainBarrierTimedOut, _testDrainMainSentinel,
                  _testDrainErrorSuppressed);
    if (lf_test_result_path != nil) {
      NSString *diagnostic = [NSString
          stringWithFormat:
              @"installed_macos_host: lifecycle=failed mode=%lu advances=%lu "
               "advance-finishes=%lu loads=%lu load-finishes=%lu "
               "content-released=%lu destroyed=%lu buffers-released=%lu "
               "completion=%d request-returned=%d sentinel=%d timeout=%d "
               "window-closed=%d will-terminate=%d error-suppressed=%d\n",
              (unsigned long)self.testDrainMode,
              (unsigned long)_testAdvancesStarted,
              (unsigned long)_testDrainAdvanceFinishedCount,
              (unsigned long)_testDrainLoadStartedCount,
              (unsigned long)_testDrainLoadFinishedCount,
              (unsigned long)_testDrainContentReleasedCount,
              (unsigned long)_testDrainDestroyCount,
              (unsigned long)_testDrainBuffersReleasedCount,
              _testDrainCompletionSeen, _testDrainRequestReturned,
              _testDrainMainSentinel, _testDrainBarrierTimedOut,
              _testDrainWindowClosed, _testDrainApplicationWillTerminate,
              _testDrainErrorSuppressed];
      NSData *bytes = [diagnostic dataUsingEncoding:NSUTF8StringEncoding];
      int descriptor = open(lf_test_result_path.fileSystemRepresentation,
                            O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC,
                            S_IRUSR | S_IWUSR);
      if (descriptor >= 0) {
        (void)write(descriptor, bytes.bytes, bytes.length);
        (void)close(descriptor);
      }
    }
  }
  return passed;
}
@end

static BOOL lf_parse_arguments(int argc, const char *argv[],
                               NSString **contentPath,
                               NSArray<NSString *> **testFailurePaths,
                               NSString **testRetryPath,
                               BOOL *testPanelFlow,
                               BOOL *testCliRetry,
                               LFHostTestDrainMode *testDrainMode,
                               NSUInteger *closeAfterPresentations,
                               NSString **testResultPath) {
  BOOL foundContent = NO;
  BOOL foundResultPath = NO;
  BOOL foundRetryPath = NO;
  BOOL foundDrainMode = NO;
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
    } else if (strcmp(argv[index], "--test-drain-close") == 0 ||
               strcmp(argv[index], "--test-drain-quit") == 0 ||
               strcmp(argv[index], "--test-drain-close-error") == 0) {
      if (foundDrainMode) {
        return NO;
      }
      foundDrainMode = YES;
      if (strcmp(argv[index], "--test-drain-close") == 0) {
        *testDrainMode = LFHostTestDrainModeWindowClose;
      } else if (strcmp(argv[index], "--test-drain-quit") == 0) {
        *testDrainMode = LFHostTestDrainModeTerminate;
      } else {
        *testDrainMode = LFHostTestDrainModeLoadErrorClose;
      }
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
  if (foundDrainMode &&
      (!foundContent || !foundResultPath || closeCount != 0U ||
       *testPanelFlow || *testCliRetry || failurePaths.count != 0U ||
       foundRetryPath)) {
    return NO;
  }
  *testFailurePaths = [failurePaths copy];
  *closeAfterPresentations = closeCount;
  if ((foundResultPath && closeCount == 0U && !foundDrainMode) ||
      ((*testPanelFlow || *testCliRetry) &&
       (!foundResultPath || closeCount == 0U))) {
    return NO;
  }
  return YES;
}

static const char *lf_test_result_marker(void) {
  if (lf_test_drain_mode == LFHostTestDrainModeWindowClose) {
    return "installed_macos_host: lifecycle=close phase=advance "
           "owner-drained=pass main-sentinel=pass destroy=once result=pass\n";
  }
  if (lf_test_drain_mode == LFHostTestDrainModeTerminate) {
    return "installed_macos_host: lifecycle=quit phase=advance "
           "owner-drained=pass main-sentinel=pass destroy=once result=pass\n";
  }
  if (lf_test_drain_mode == LFHostTestDrainModeLoadErrorClose) {
    return "installed_macos_host: lifecycle=close phase=load-error "
           "owner-drained=pass main-sentinel=pass error-suppressed=pass "
           "destroy=once result=pass\n";
  }
  return lf_test_panel_flow
      ? "installed_macos_host: picker=present cancel=idle reader=6 load=2 "
        "allocation=1 retry=presented result=pass\n"
      : lf_test_cli_retry
      ? "installed_macos_host: cli=invalid-load error=after-cleanup "
        "retry=presented result=pass\n"
      : "installed_macos_host: profile=muhtari-ntsc-v1 native-window=pass "
        "presentation=pass close=pass result=pass\n";
}

static BOOL lf_write_test_result(NSString *path) {
  const char *marker = lf_test_result_marker();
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

static void lf_append_test_progress(NSString *line) {
  if (lf_test_progress_path == nil || line == nil) {
    return;
  }
  NSData *bytes = [line dataUsingEncoding:NSUTF8StringEncoding];
  if (bytes == nil) {
    return;
  }
  int descriptor = open(lf_test_progress_path.fileSystemRepresentation,
                        O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC,
                        S_IRUSR | S_IWUSR);
  if (descriptor < 0) {
    return;
  }
  size_t offset = 0U;
  while (offset < bytes.length) {
    const ssize_t count = write(descriptor,
                                (const uint8_t *)bytes.bytes + offset,
                                bytes.length - offset);
    if (count < 0 && errno == EINTR) {
      continue;
    }
    if (count <= 0) {
      break;
    }
    offset += (size_t)count;
  }
  (void)close(descriptor);
}

int main(int argc, const char *argv[]) {
  @autoreleasepool {
    NSString *contentPath = nil;
    NSArray<NSString *> *testFailurePaths = nil;
    NSString *testRetryPath = nil;
    NSString *testResultPath = nil;
    BOOL testPanelFlow = NO;
    BOOL testCliRetry = NO;
    LFHostTestDrainMode testDrainMode = LFHostTestDrainModeNone;
    NSUInteger closeAfterPresentations = 0U;
    if (!lf_parse_arguments(argc, argv, &contentPath,
                            &testFailurePaths, &testRetryPath, &testPanelFlow,
                            &testCliRetry, &testDrainMode,
                            &closeAfterPresentations, &testResultPath)) {
      (void)fprintf(stderr,
                    "usage: installed_macos_host [--content <file>] [--test-close-after-presentations count --test-result-file path] [--test-panel-flow --test-panel-failure path... --test-retry path] [--content invalid --test-cli-retry path] [--test-drain-close|--test-drain-quit|--test-drain-close-error --content path --test-result-file path]\n");
      return EXIT_FAILURE;
    }
    lf_test_result_path = testResultPath;
    lf_test_panel_flow = testPanelFlow;
    lf_test_cli_retry = testCliRetry;
    if ((testPanelFlow || testCliRetry) && testResultPath != nil) {
      lf_test_progress_path = [testResultPath stringByAppendingString:@".progress"];
    }
    lf_test_drain_mode = testDrainMode;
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
    delegate.testDrainMode = testDrainMode;
    delegate.closeAfterPresentations = closeAfterPresentations;
    [application setDelegate:delegate];
    [delegate startHost];
    [application run];
    if (testDrainMode != LFHostTestDrainModeNone) {
      if (![delegate finishDrainTest] ||
          !lf_write_test_result(testResultPath)) {
        return EXIT_FAILURE;
      }
      (void)fputs(lf_test_result_marker(), stdout);
      (void)fflush(stdout);
    }
    return delegate.exitCode;
  }
}
