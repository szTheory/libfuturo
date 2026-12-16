/* SPDX-License-Identifier: MIT */
#ifndef LIBFUTURO_INSTALLED_MACOS_HOST_LFINPUTSTATE_H
#define LIBFUTURO_INSTALLED_MACOS_HOST_LFINPUTSTATE_H

#import <AppKit/AppKit.h>

#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^LFInputButtonsHandler)(uint32_t buttons);

typedef NS_ENUM(NSUInteger, LFInputProfileKind) {
  LFInputProfileKindA78 = 0,
  LFInputProfileKindDMG = 1,
  LFInputProfileKindPAL = 2,
  LFInputProfileKindNES = 3,
  LFInputProfileKindSMS = 4,
  LFInputProfileKindGameGear = 5,
  LFInputProfileKindGenesis = 6,
  LFInputProfileKindAtari2600 = 7,
  LFInputProfileKindColecoVision = 8,
};

@interface LFInputState : NSObject
@property(nonatomic, readonly) uint32_t buttons;
@property(nonatomic, readonly) uint32_t supportedButtonsMask;
@property(nonatomic, readonly) LFInputProfileKind profileKind;
- (instancetype)initWithButtonsHandler:(nullable LFInputButtonsHandler)handler;
- (instancetype)initWithButtonsHandler:(nullable LFInputButtonsHandler)handler
                 supportedButtonsMask:(uint32_t)supportedButtonsMask;
/* Returns YES for every nonnil event so the game view consumes non-game keys. */
- (BOOL)handleKeyEvent:(NSEvent *_Nullable)event pressed:(BOOL)pressed;
- (BOOL)handleFlagsChangedEvent:(NSEvent *_Nullable)event;
- (void)selectProfileKind:(LFInputProfileKind)profileKind;
- (void)clearAll;
- (void)observeWindow:(nullable NSWindow *)window
          application:(NSApplication *)application;
- (void)stopObserving;
@end

@interface LFInputView : NSView
@property(nonatomic, strong, nullable) LFInputState *inputState;
- (void)flagsChanged:(NSEvent *)event;
@end

NS_ASSUME_NONNULL_END

#endif
