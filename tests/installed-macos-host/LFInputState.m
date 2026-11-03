/* SPDX-License-Identifier: MIT */
#import "LFInputState.h"

@implementation LFInputState {
  LFInputButtonsHandler _buttonsHandler;
}

- (instancetype)initWithButtonsHandler:(LFInputButtonsHandler)handler {
  self = [super init];
  if (self != nil) {
    _buttonsHandler = [handler copy];
  }
  return self;
}

- (BOOL)handleKeyEvent:(NSEvent *)event pressed:(BOOL)pressed {
  (void)event;
  (void)pressed;
  return NO;
}

- (void)clearAll {}

- (void)observeWindow:(NSWindow *)window application:(NSApplication *)application {
  (void)window;
  (void)application;
}

- (void)stopObserving {}

@end

@implementation LFInputView
- (BOOL)acceptsFirstResponder {
  return YES;
}

- (void)keyDown:(NSEvent *)event {
  if (![self.inputState handleKeyEvent:event pressed:YES]) {
    [super keyDown:event];
  }
}

- (void)keyUp:(NSEvent *)event {
  if (![self.inputState handleKeyEvent:event pressed:NO]) {
    [super keyUp:event];
  }
}

- (BOOL)resignFirstResponder {
  const BOOL resigned = [super resignFirstResponder];
  if (resigned) {
    [self.inputState clearAll];
  }
  return resigned;
}
@end
