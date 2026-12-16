/* SPDX-License-Identifier: MIT */
#import "LFInputState.h"

#include <libfuturo/libfuturo.h>

@implementation LFInputState {
  LFInputButtonsHandler _buttonsHandler;
  NSMutableDictionary<NSNumber *, NSNumber *> *_pressedKeys;
  uint32_t _buttons;
  uint32_t _supportedButtonsMask;
  LFInputProfileKind _profileKind;
  BOOL _observing;
}

static uint32_t lf_buttons_for_key_code(unsigned short keyCode) {
  switch (keyCode) {
    case 49U: /* Space: port 0 Button 1 */
      return UINT32_C(0x0001);
    case 6U: /* Z: port 0 Button 1 */
      return UINT32_C(0x0001);
    case 7U: /* X: port 0 Button 2 */
      return UINT32_C(0x0002);
    case 5U: /* G: port 1 Button 2 */
      return UINT32_C(0x0200);
    case 15U: /* R: global console Reset switch */
      return LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET;
    case 126U: /* Up: port 0 Up */
      return UINT32_C(0x0010);
    case 125U: /* Down: port 0 Down */
      return UINT32_C(0x0020);
    case 123U: /* Left: port 0 Left */
      return UINT32_C(0x0040);
    case 124U: /* Right: port 0 Right */
      return UINT32_C(0x0080);
    case 3U: /* F physical key position: port 1 Button 1 */
      return UINT32_C(0x0100);
    case 13U: /* W physical key position: port 1 Up */
      return UINT32_C(0x1000);
    case 1U: /* S physical key position: port 1 Down */
      return UINT32_C(0x2000);
    case 0U: /* A physical key position: port 1 Left */
      return UINT32_C(0x4000);
    case 2U: /* D physical key position: port 1 Right */
      return UINT32_C(0x8000);
    default:
      return 0U;
  }
}

static uint32_t lf_buttons_for_characters(NSString *characters) {
  if (characters.length != 1U) {
    return 0U;
  }
  const unichar character = [characters.lowercaseString characterAtIndex:0U];
  switch (character) {
    case 'f':
      return UINT32_C(0x0100);
    case 'z':
      return UINT32_C(0x0001);
    case 'x':
      return UINT32_C(0x0002);
    case 'g':
      return UINT32_C(0x0200);
    case 'r':
      return LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET;
    case 'w':
      return UINT32_C(0x1000);
    case 's':
      return UINT32_C(0x2000);
    case 'a':
      return UINT32_C(0x4000);
    case 'd':
      return UINT32_C(0x8000);
    default:
      return 0U;
  }
}

static uint32_t lf_dmg_buttons_for_key_code(unsigned short keyCode) {
  switch (keyCode) {
    case 6U: /* Z: A */
      return UINT32_C(0x01);
    case 7U: /* X: B */
      return UINT32_C(0x02);
    case 36U: /* Return: Start */
      return UINT32_C(0x08);
    case 126U: /* Up */
      return UINT32_C(0x10);
    case 125U: /* Down */
      return UINT32_C(0x20);
    case 123U: /* Left */
      return UINT32_C(0x40);
    case 124U: /* Right */
      return UINT32_C(0x80);
    default:
      return 0U;
  }
}

static uint32_t lf_dmg_buttons_for_characters(NSString *characters) {
  if (characters.length != 1U) {
    return 0U;
  }
  switch ([characters.lowercaseString characterAtIndex:0U]) {
    case 'z':
      return UINT32_C(0x01);
    case 'x':
      return UINT32_C(0x02);
    default:
      return 0U;
  }
}

static uint32_t lf_genesis_buttons(NSEvent *event) {
  static const struct {
    unsigned short keyCode;
    unichar character;
    unsigned int button;
  } mappings[] = {
      {126U, 0U, 0U}, {125U, 0U, 1U}, {123U, 0U, 2U}, {124U, 0U, 3U},
      {6U, 'z', 4U},   {49U, ' ', 4U}, {7U, 'x', 5U},  {8U, 'c', 6U},
      {36U, '\r', 7U},
      {13U, 'w', 8U}, {1U, 's', 9U},   {0U, 'a', 10U}, {2U, 'd', 11U},
      {3U, 'f', 12U}, {5U, 'g', 13U},  {4U, 'h', 14U}, {17U, 't', 15U},
  };
  NSString *characters = event.charactersIgnoringModifiers.lowercaseString;
  const unichar character = characters.length == 1U
                                ? [characters characterAtIndex:0U]
                                : 0U;
  uint32_t physicalBit = 0U;
  for (size_t index = 0U; index < sizeof(mappings) / sizeof(mappings[0]); ++index) {
    const uint32_t bit = UINT32_C(1) << mappings[index].button;
    if (character != 0U && character == mappings[index].character) {
      return bit;
    }
    if (event.keyCode == mappings[index].keyCode) {
      physicalBit = bit;
    }
  }
  return physicalBit;
}

static uint32_t lf_core_wave_buttons(LFInputProfileKind kind, NSEvent *event) {
  if (kind == LFInputProfileKindGenesis) {
    return lf_genesis_buttons(event);
  }
  if (event.keyCode == 36U ||
      [event.charactersIgnoringModifiers isEqualToString:@"\r"]) {
    // Cogmaster uses this bit for SMS Pause and handheld Start.
    return UINT32_C(0x00020000);
  }
  uint32_t bit = lf_buttons_for_characters(event.charactersIgnoringModifiers);
  if (bit == 0U) {
    bit = lf_buttons_for_key_code(event.keyCode);
  }
  // The Game menu owns SMS Reset. The legacy plain R mapping stays on A78.
  return bit & ~LF_MUHTARI_NTSC_V1_INPUT_CONSOLE_RESET;
}

- (instancetype)initWithButtonsHandler:(LFInputButtonsHandler)handler {
  return [self initWithButtonsHandler:handler
                 supportedButtonsMask:UINT32_C(0x0001F3F3)];
}

- (instancetype)initWithButtonsHandler:(LFInputButtonsHandler)handler
                 supportedButtonsMask:(uint32_t)supportedButtonsMask {
  self = [super init];
  if (self != nil) {
    _buttonsHandler = [handler copy];
    _pressedKeys = [NSMutableDictionary dictionary];
    _supportedButtonsMask = supportedButtonsMask;
#if defined(LF_HOST_PROFILE_PAL)
    _profileKind = LFInputProfileKindPAL;
#else
    _profileKind = LFInputProfileKindA78;
#endif
  }
  return self;
}

- (BOOL)handleKeyEvent:(NSEvent *)event pressed:(BOOL)pressed {
  NSAssert([NSThread isMainThread], @"AppKit key state must update on main");
  if (event == nil) {
    return NO;
  }
  uint32_t bit = 0U;
  const NSEventModifierFlags ignoredModifiers =
      NSEventModifierFlagCommand | NSEventModifierFlagControl |
      NSEventModifierFlagOption;
  if (_profileKind == LFInputProfileKindDMG ||
      _profileKind == LFInputProfileKindNES) {
    if (!pressed || (event.modifierFlags & ignoredModifiers) == 0U) {
      bit = lf_dmg_buttons_for_characters(event.charactersIgnoringModifiers);
      if (bit == 0U) {
        bit = lf_dmg_buttons_for_key_code(event.keyCode);
      }
    }
  } else if (_profileKind == LFInputProfileKindSMS ||
             _profileKind == LFInputProfileKindGameGear ||
             _profileKind == LFInputProfileKindGenesis ||
             _profileKind == LFInputProfileKindAtari2600 ||
             _profileKind == LFInputProfileKindColecoVision) {
    if (pressed && (event.modifierFlags & ignoredModifiers) == 0U) {
      bit = lf_core_wave_buttons(_profileKind, event);
    }
  } else {
    bit = lf_buttons_for_characters(event.charactersIgnoringModifiers);
    if (bit == 0U) {
      bit = lf_buttons_for_key_code(event.keyCode);
    }
  }
  bit &= _supportedButtonsMask;
  uint32_t updated = 0U;
  BOOL changed = NO;
  @synchronized(self) {
    const uint32_t previous = _buttons;
    NSNumber *key = @(event.keyCode);
    if (pressed) {
      if (bit != 0U) {
        _pressedKeys[key] = @(bit);
      }
    } else {
      [_pressedKeys removeObjectForKey:key];
    }
    for (NSNumber *pressedBit in _pressedKeys.allValues) {
      updated |= pressedBit.unsignedIntValue;
    }
    changed = updated != previous;
    _buttons = updated;
  }
  if (changed && _buttonsHandler != nil) {
    _buttonsHandler(updated);
  }
  /* The game view has no text input; consume unmapped events to avoid the
   * default NSView key handler beeping for keys without an action. */
  return YES;
}

- (BOOL)handleFlagsChangedEvent:(NSEvent *)event {
  NSAssert([NSThread isMainThread], @"AppKit key state must update on main");
  if (event == nil) {
    return NO;
  }
  if ((_profileKind != LFInputProfileKindDMG &&
       _profileKind != LFInputProfileKindNES) ||
      (event.keyCode != 56U && event.keyCode != 60U)) {
    return YES;
  }
  const BOOL shiftActive =
      (event.modifierFlags & NSEventModifierFlagShift) != 0U;
  uint32_t updated = 0U;
  BOOL changed = NO;
  @synchronized(self) {
    const uint32_t previous = _buttons;
    NSNumber *key = @(event.keyCode);
    if (!shiftActive) {
      [_pressedKeys removeObjectForKey:@(56U)];
      [_pressedKeys removeObjectForKey:@(60U)];
    } else if (_pressedKeys[key] != nil) {
      [_pressedKeys removeObjectForKey:key];
    } else {
      _pressedKeys[key] = @(UINT32_C(0x04));
    }
    for (NSNumber *pressedBit in _pressedKeys.allValues) {
      updated |= pressedBit.unsignedIntValue;
    }
    updated &= _supportedButtonsMask;
    changed = updated != previous;
    _buttons = updated;
  }
  if (changed && _buttonsHandler != nil) {
    _buttonsHandler(updated);
  }
  return YES;
}

- (void)selectProfileKind:(LFInputProfileKind)profileKind {
  NSAssert([NSThread isMainThread], @"AppKit key state must update on main");
  if (profileKind != LFInputProfileKindA78 &&
      profileKind != LFInputProfileKindDMG &&
      profileKind != LFInputProfileKindPAL &&
      profileKind != LFInputProfileKindNES &&
      profileKind != LFInputProfileKindSMS &&
      profileKind != LFInputProfileKindGameGear &&
      profileKind != LFInputProfileKindGenesis &&
      profileKind != LFInputProfileKindAtari2600 &&
      profileKind != LFInputProfileKindColecoVision) {
    return;
  }
  if (_profileKind == profileKind) {
    return;
  }
  [self clearAll];
  @synchronized(self) {
    _profileKind = profileKind;
    switch (profileKind) {
      case LFInputProfileKindDMG:
        _supportedButtonsMask = UINT32_C(0x000000FF);
        break;
      case LFInputProfileKindNES:
      case LFInputProfileKindGenesis:
        _supportedButtonsMask = UINT32_C(0x0000FFFF);
        break;
      case LFInputProfileKindSMS:
        _supportedButtonsMask = UINT32_C(0x0003F3F3);
        break;
      case LFInputProfileKindGameGear:
        _supportedButtonsMask = UINT32_C(0x000200F3);
        break;
      case LFInputProfileKindAtari2600:
        _supportedButtonsMask = UINT32_C(0x000000F1);
        break;
      case LFInputProfileKindColecoVision:
        _supportedButtonsMask = UINT32_C(0x000000F3);
        break;
      case LFInputProfileKindPAL:
        _supportedButtonsMask = UINT32_C(0x0000F1F1);
        break;
      case LFInputProfileKindA78:
      default:
        _supportedButtonsMask = UINT32_C(0x0001F3F3);
        break;
    }
  }
}

- (uint32_t)buttons {
  @synchronized(self) {
    return _buttons;
  }
}

- (uint32_t)supportedButtonsMask {
  return _supportedButtonsMask;
}

- (LFInputProfileKind)profileKind {
  @synchronized(self) {
    return _profileKind;
  }
}

- (void)clearAll {
  BOOL changed = NO;
  @synchronized(self) {
    changed = _buttons != 0U;
    [_pressedKeys removeAllObjects];
    _buttons = 0U;
  }
  if (changed && _buttonsHandler != nil) {
    _buttonsHandler(0U);
  }
}

- (void)observeWindow:(NSWindow *)window application:(NSApplication *)application {
  NSAssert([NSThread isMainThread], @"AppKit observers must install on main");
  [self stopObserving];
  NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
  [center addObserver:self
             selector:@selector(windowDidResignKey:)
                 name:NSWindowDidResignKeyNotification
               object:window];
  [center addObserver:self
             selector:@selector(applicationDidResignActive:)
                 name:NSApplicationDidResignActiveNotification
               object:application];
  _observing = YES;
}

- (void)stopObserving {
  if (_observing) {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    _observing = NO;
  }
  [self clearAll];
}

- (void)windowDidResignKey:(NSNotification *)notification {
  (void)notification;
  [self clearAll];
}

- (void)applicationDidResignActive:(NSNotification *)notification {
  (void)notification;
  [self clearAll];
}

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

- (void)flagsChanged:(NSEvent *)event {
  if (![self.inputState handleFlagsChangedEvent:event]) {
    [super flagsChanged:event];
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
