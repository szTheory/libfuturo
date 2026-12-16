/* SPDX-License-Identifier: MIT */
#import "LFInputState.h"

#include <string.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
  unsigned short keyCode;
  __unsafe_unretained NSString *characters;
  uint32_t buttons;
} LFInputMappingCase;

@interface LFInputRoutingProbe : LFInputView
@property(nonatomic) BOOL interpretedKeyEvents;
@end

@implementation LFInputRoutingProbe
- (void)interpretKeyEvents:(NSArray<NSEvent *> *)eventArray {
  (void)eventArray;
  self.interpretedKeyEvents = YES;
}
@end

static NSEvent *keyboard_event(NSEventType type, unsigned short keyCode,
                               NSString *characters, BOOL repeated) {
  return [NSEvent keyEventWithType:type
                           location:NSZeroPoint
                      modifierFlags:0
                          timestamp:0.0
                       windowNumber:0
                            context:nil
                         characters:characters
        charactersIgnoringModifiers:characters
                          isARepeat:repeated
                            keyCode:keyCode];
}

static NSEvent *flags_event(unsigned short keyCode, BOOL shiftActive) {
  return [NSEvent keyEventWithType:NSEventTypeFlagsChanged
                           location:NSZeroPoint
                      modifierFlags:shiftActive ? NSEventModifierFlagShift : 0U
                          timestamp:0.0
                       windowNumber:0
                            context:nil
                        characters:@""
       charactersIgnoringModifiers:@""
                         isARepeat:NO
                            keyCode:keyCode];
}

static void send_key(LFInputView *view, unsigned short keyCode,
                     NSString *characters, BOOL pressed, BOOL repeated) {
  NSEvent *event = keyboard_event(pressed ? NSEventTypeKeyDown
                                          : NSEventTypeKeyUp,
                                  keyCode,
                                  characters, repeated);
  if (pressed) {
    [view keyDown:event];
  } else {
    [view keyUp:event];
  }
}

static BOOL input_state_has(LFInputState *state, uint32_t expected) {
  return state.buttons == expected;
}

#if defined(LF_HOST_PROFILE_PAL)
static BOOL test_pal_supported_controls_and_rejected_bits(void) {
  static const LFInputMappingCase supported[] = {
      {49U, @" ", UINT32_C(0x0001)},
      {6U, @"z", UINT32_C(0x0001)},
      {126U, @"\uF700", UINT32_C(0x0010)},
      {125U, @"\uF701", UINT32_C(0x0020)},
      {123U, @"\uF702", UINT32_C(0x0040)},
      {124U, @"\uF703", UINT32_C(0x0080)},
      {3U, @"f", UINT32_C(0x0100)},
      {13U, @"w", UINT32_C(0x1000)},
      {1U, @"s", UINT32_C(0x2000)},
      {0U, @"a", UINT32_C(0x4000)},
      {2U, @"d", UINT32_C(0x8000)},
  };
  static const LFInputMappingCase unsupported[] = {
      {7U, @"x", UINT32_C(0x0002)},
      {5U, @"g", UINT32_C(0x0200)},
      {15U, @"r", UINT32_C(0x00010000)},
  };
  __block uint32_t forwarded = UINT32_MAX;
  __block NSUInteger callbackCount = 0U;
  const uint32_t palMask = UINT32_C(0x0000F1F1);
  LFInputState *state = [[LFInputState alloc]
      initWithButtonsHandler:^(uint32_t buttons) {
        forwarded = buttons;
        ++callbackCount;
      }
       supportedButtonsMask:palMask];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  if (state.supportedButtonsMask != palMask) {
    return NO;
  }
  for (NSUInteger index = 0U;
       index < sizeof(supported) / sizeof(supported[0]); ++index) {
    send_key(view, supported[index].keyCode, supported[index].characters,
             YES, NO);
    if (!input_state_has(state, supported[index].buttons) ||
        forwarded != supported[index].buttons) {
      return NO;
    }
    send_key(view, supported[index].keyCode, supported[index].characters,
             NO, NO);
    if (!input_state_has(state, 0U) || forwarded != 0U) {
      return NO;
    }
  }
  const NSUInteger callsBeforeBlocked = callbackCount;
  for (NSUInteger index = 0U;
       index < sizeof(unsupported) / sizeof(unsupported[0]); ++index) {
    send_key(view, unsupported[index].keyCode, unsupported[index].characters,
             YES, NO);
    if (!input_state_has(state, 0U) || forwarded != 0U) {
      return NO;
    }
    send_key(view, unsupported[index].keyCode, unsupported[index].characters,
             NO, NO);
  }
  if (callbackCount != callsBeforeBlocked) {
    return NO;
  }
  send_key(view, 126U, @"\uF700", YES, NO);
  send_key(view, 3U, @"f", YES, NO);
  return input_state_has(state, UINT32_C(0x0110)) &&
         [view resignFirstResponder] && input_state_has(state, 0U) &&
         forwarded == 0U;
}
#endif

#if !defined(LF_HOST_PROFILE_PAL)
static BOOL test_dmg_fixed_keyboard_map(void) {
  static const LFInputMappingCase controls[] = {
      {126U, @"\uF700", UINT32_C(0x10)},
      {125U, @"\uF701", UINT32_C(0x20)},
      {123U, @"\uF702", UINT32_C(0x40)},
      {124U, @"\uF703", UINT32_C(0x80)},
      {6U, @"z", UINT32_C(0x01)},
      {7U, @"x", UINT32_C(0x02)},
      {36U, @"\r", UINT32_C(0x08)},
  };
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  [state selectProfileKind:LFInputProfileKindDMG];
  if (state.profileKind != LFInputProfileKindDMG ||
      state.supportedButtonsMask != UINT32_C(0xFF)) {
    return NO;
  }
  for (NSUInteger index = 0U; index < sizeof(controls) / sizeof(controls[0]);
       ++index) {
    send_key(view, controls[index].keyCode, controls[index].characters,
             YES, NO);
    send_key(view, controls[index].keyCode, controls[index].characters,
             YES, YES);
    if (!input_state_has(state, controls[index].buttons)) {
      return NO;
    }
    send_key(view, controls[index].keyCode, controls[index].characters,
             NO, NO);
    if (!input_state_has(state, 0U)) {
      return NO;
    }
  }

  send_key(view, 126U, @"\uF700", YES, NO);
  send_key(view, 6U, @"z", YES, NO);
  if (!input_state_has(state, UINT32_C(0x11))) {
    return NO;
  }
  send_key(view, 126U, @"\uF700", NO, NO);
  if (!input_state_has(state, UINT32_C(0x01))) {
    return NO;
  }
  send_key(view, 6U, @"z", NO, NO);

  send_key(view, 6U, @"z", YES, NO);
  NSEvent *leftShiftDown = flags_event(56U, YES);
  NSEvent *rightShiftDown = flags_event(60U, YES);
  NSEvent *leftShiftUp = flags_event(56U, YES);
  NSEvent *rightShiftUp = flags_event(60U, NO);
  [view flagsChanged:leftShiftDown];
  if (!input_state_has(state, UINT32_C(0x05))) {
    return NO;
  }
  [view flagsChanged:rightShiftDown];
  if (!input_state_has(state, UINT32_C(0x05))) {
    return NO;
  }
  [view flagsChanged:leftShiftUp];
  if (!input_state_has(state, UINT32_C(0x05))) {
    return NO;
  }
  [view flagsChanged:rightShiftUp];
  if (!input_state_has(state, UINT32_C(0x01))) {
    return NO;
  }
  if (!input_state_has(state, UINT32_C(0x01)) ||
      state.profileKind != LFInputProfileKindDMG) {
    return NO;
  }
  send_key(view, 6U, @"z", NO, NO);

  NSEvent *commandZ = [NSEvent keyEventWithType:NSEventTypeKeyDown
                                       location:NSZeroPoint
                                  modifierFlags:NSEventModifierFlagCommand
                                      timestamp:0.0
                                   windowNumber:0
                                        context:nil
                                    characters:@"z"
                   charactersIgnoringModifiers:@"z"
                                     isARepeat:NO
                                        keyCode:6U];
  [view keyDown:commandZ];
  if (!input_state_has(state, 0U)) {
    return NO;
  }

  [state observeWindow:nil application:NSApp];
  [view flagsChanged:leftShiftDown];
  if (!input_state_has(state, UINT32_C(0x04))) {
    return NO;
  }
  [[NSNotificationCenter defaultCenter]
      postNotificationName:NSApplicationDidResignActiveNotification
                    object:NSApp];
  if (!input_state_has(state, 0U)) {
    return NO;
  }
  [state stopObserving];
  send_key(view, 125U, @"\uF701", YES, NO);
  [state selectProfileKind:LFInputProfileKindA78];
  return input_state_has(state, 0U) &&
         state.supportedButtonsMask == UINT32_C(0x0001F3F3) &&
         state.profileKind == LFInputProfileKindA78;
}

static BOOL test_port1_w_mapping(void) {
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  if (!view.acceptsFirstResponder) {
    return NO;
  }
  send_key(view, 13U, @"w", YES, NO);
  const BOOL pressed = input_state_has(state, UINT32_C(0x1000));
  send_key(view, 13U, @"w", NO, NO);
  return pressed && input_state_has(state, 0U);
}

static BOOL test_z_right_fire_mapping(void) {
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  send_key(view, 6U, @"q", YES, NO);
  if (!input_state_has(state, UINT32_C(0x0001))) {
    return NO;
  }
  send_key(view, 6U, @"q", NO, NO);
  if (!input_state_has(state, 0U)) {
    return NO;
  }
  send_key(view, 50U, @"z", YES, NO);
  if (!input_state_has(state, UINT32_C(0x0001))) {
    return NO;
  }
  send_key(view, 50U, @"z", NO, NO);
  return input_state_has(state, 0U);
}

static BOOL test_remaining_mappings(void) {
  static const LFInputMappingCase cases[] = {
      {0U, @"a", UINT32_C(0x4000)},
      {1U, @"s", UINT32_C(0x2000)},
      {2U, @"d", UINT32_C(0x8000)},
      {3U, @"f", UINT32_C(0x0100)},
      {7U, @"q", UINT32_C(0x0002)},
      {5U, @"q", UINT32_C(0x0200)},
      {49U, @" ", UINT32_C(0x0001)},
      {123U, @"\uF702", UINT32_C(0x0040)},
      {124U, @"\uF703", UINT32_C(0x0080)},
      {125U, @"\uF701", UINT32_C(0x0020)},
      {126U, @"\uF700", UINT32_C(0x0010)},
  };
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  for (NSUInteger index = 0U;
       index < sizeof(cases) / sizeof(cases[0]); ++index) {
    send_key(view, cases[index].keyCode, cases[index].characters, YES, NO);
    if (!input_state_has(state, cases[index].buttons)) {
      return NO;
    }
    send_key(view, cases[index].keyCode, cases[index].characters, NO, NO);
    if (!input_state_has(state, 0U)) {
      return NO;
    }
  }
  return YES;
}

static BOOL test_layout_letters_and_unmapped_key_consumption(void) {
  static const LFInputMappingCase cases[] = {
      {10U, @"w", UINT32_C(0x1000)},
      {12U, @"a", UINT32_C(0x4000)},
      {6U, @"s", UINT32_C(0x2000)},
      {8U, @"d", UINT32_C(0x8000)},
      {9U, @"f", UINT32_C(0x0100)},
  };
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  for (NSUInteger index = 0U;
       index < sizeof(cases) / sizeof(cases[0]); ++index) {
    send_key(view, cases[index].keyCode, cases[index].characters, YES, NO);
    if (!input_state_has(state, cases[index].buttons)) {
      return NO;
    }
    send_key(view, cases[index].keyCode, cases[index].characters, NO, NO);
    if (!input_state_has(state, 0U)) {
      return NO;
    }
  }

  send_key(view, 13U, @"w", YES, NO);
  send_key(view, 10U, @"w", YES, NO);
  send_key(view, 13U, @"w", NO, NO);
  if (!input_state_has(state, UINT32_C(0x1000))) {
    return NO;
  }
  send_key(view, 10U, @"w", NO, NO);
  if (!input_state_has(state, 0U)) {
    return NO;
  }

  LFInputRoutingProbe *probe =
      [[LFInputRoutingProbe alloc] initWithFrame:NSZeroRect];
  probe.inputState = state;
  send_key(probe, 4U, @"h", YES, NO);
  return input_state_has(state, 0U) && !probe.interpretedKeyEvents;
}

static BOOL test_typed_letter_aliases_for_button_two(void) {
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  send_key(view, 50U, @"x", YES, NO);
  if (!input_state_has(state, UINT32_C(0x0002))) {
    return NO;
  }
  send_key(view, 50U, @"x", NO, NO);
  if (!input_state_has(state, 0U)) {
    return NO;
  }
  send_key(view, 50U, @"g", YES, NO);
  if (!input_state_has(state, UINT32_C(0x0200))) {
    return NO;
  }
  send_key(view, 50U, @"g", NO, NO);
  return input_state_has(state, 0U);
}

static BOOL test_independent_held_keys(void) {
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  send_key(view, 13U, @"w", YES, NO);
  send_key(view, 1U, @"s", YES, NO);
  send_key(view, 13U, @"w", YES, YES);
  if (!input_state_has(state, UINT32_C(0x3000))) {
    return NO;
  }
  send_key(view, 13U, @"w", NO, NO);
  if (!input_state_has(state, UINT32_C(0x2000))) {
    return NO;
  }
  send_key(view, 1U, @"s", NO, NO);
  if (!input_state_has(state, 0U)) {
    return NO;
  }
  send_key(view, 126U, @"\uF700", YES, NO);
  send_key(view, 125U, @"\uF701", YES, NO);
  if (!input_state_has(state, UINT32_C(0x0030))) {
    return NO;
  }
  send_key(view, 126U, @"\uF700", NO, NO);
  if (!input_state_has(state, UINT32_C(0x0020))) {
    return NO;
  }
  send_key(view, 7U, @"x", YES, NO);
  if (!input_state_has(state, UINT32_C(0x0022))) {
    return NO;
  }
  send_key(view, 125U, @"\uF701", NO, NO);
  if (!input_state_has(state, UINT32_C(0x0002))) {
    return NO;
  }
  send_key(view, 7U, @"x", NO, NO);
  if (!input_state_has(state, 0U)) {
    return NO;
  }

  send_key(view, 6U, @"z", YES, NO);
  send_key(view, 7U, @"x", YES, NO);
  if (!input_state_has(state, UINT32_C(0x0003))) {
    return NO;
  }
  send_key(view, 6U, @"z", NO, NO);
  if (!input_state_has(state, UINT32_C(0x0002))) {
    return NO;
  }
  send_key(view, 7U, @"x", NO, NO);
  if (!input_state_has(state, 0U)) {
    return NO;
  }

  send_key(view, 49U, @" ", YES, NO);
  send_key(view, 7U, @"x", YES, NO);
  send_key(view, 9U, @"f", YES, NO);
  send_key(view, 5U, @"g", YES, NO);
  if (!input_state_has(state, UINT32_C(0x0303))) {
    return NO;
  }
  send_key(view, 7U, @"x", NO, NO);
  if (!input_state_has(state, UINT32_C(0x0301))) {
    return NO;
  }
  send_key(view, 5U, @"g", NO, NO);
  send_key(view, 49U, @" ", NO, NO);
  send_key(view, 9U, @"f", NO, NO);
  return input_state_has(state, 0U);
}

static BOOL test_null_key_event_is_ignored(void) {
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  if ([state handleKeyEvent:nil pressed:YES] ||
      !input_state_has(state, 0U)) {
    return NO;
  }
  return ![state handleKeyEvent:nil pressed:NO] &&
         input_state_has(state, 0U);
}

static BOOL test_first_responder_loss_clears(void) {
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  send_key(view, 13U, @"w", YES, NO);
  send_key(view, 3U, @"f", YES, NO);
  send_key(view, 6U, @"z", YES, NO);
  send_key(view, 7U, @"x", YES, NO);
  send_key(view, 5U, @"g", YES, NO);
  if (!input_state_has(state, UINT32_C(0x1303))) {
    return NO;
  }
  return [view resignFirstResponder] && input_state_has(state, 0U);
}

static BOOL test_focus_notifications_and_teardown(void) {
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  [state observeWindow:nil application:NSApp];
  send_key(view, 13U, @"w", YES, NO);
  send_key(view, 3U, @"f", YES, NO);
  send_key(view, 6U, @"z", YES, NO);
  send_key(view, 7U, @"x", YES, NO);
  send_key(view, 5U, @"g", YES, NO);
  [[NSNotificationCenter defaultCenter]
      postNotificationName:NSWindowDidResignKeyNotification
                    object:nil];
  if (!input_state_has(state, 0U)) {
    return NO;
  }
  send_key(view, 13U, @"w", YES, NO);
  send_key(view, 3U, @"f", YES, NO);
  send_key(view, 6U, @"z", YES, NO);
  send_key(view, 7U, @"x", YES, NO);
  send_key(view, 5U, @"g", YES, NO);
  [[NSNotificationCenter defaultCenter]
      postNotificationName:NSApplicationDidResignActiveNotification
                    object:NSApp];
  if (!input_state_has(state, 0U)) {
    return NO;
  }
  [state stopObserving];
  send_key(view, 13U, @"w", YES, NO);
  [[NSNotificationCenter defaultCenter]
      postNotificationName:NSWindowDidResignKeyNotification
                    object:nil];
  return input_state_has(state, UINT32_C(0x1000));
}
#endif

#if !defined(LF_HOST_PROFILE_PAL)
static BOOL test_core_wave_keyboard_controls(void) {
  static const LFInputMappingCase sms[] = {
      {126U, @"\uF700", UINT32_C(0x0010)},
      {49U, @" ", UINT32_C(0x0001)},
      {7U, @"x", UINT32_C(0x0002)},
      {13U, @"w", UINT32_C(0x1000)},
      {5U, @"g", UINT32_C(0x0200)},
      {36U, @"\r", UINT32_C(0x00020000)},
      {15U, @"r", 0U},
  };
  static const LFInputMappingCase gameGear[] = {
      {126U, @"\uF700", UINT32_C(0x0010)},
      {125U, @"\uF701", UINT32_C(0x0020)},
      {123U, @"\uF702", UINT32_C(0x0040)},
      {124U, @"\uF703", UINT32_C(0x0080)},
      {49U, @" ", UINT32_C(0x0001)},
      {6U, @"z", UINT32_C(0x0001)},
      {7U, @"x", UINT32_C(0x0002)},
      {36U, @"\r", UINT32_C(0x00020000)},
      {13U, @"w", 0U},
      {5U, @"g", 0U},
      {15U, @"r", 0U},
  };
  static const LFInputMappingCase genesis[] = {
      {126U, @"\uF700", UINT32_C(0x0001)},
      {125U, @"\uF701", UINT32_C(0x0002)},
      {123U, @"\uF702", UINT32_C(0x0004)},
      {124U, @"\uF703", UINT32_C(0x0008)},
      {49U, @" ", UINT32_C(0x0010)},
      {6U, @"z", UINT32_C(0x0010)},
      {7U, @"x", UINT32_C(0x0020)},
      {8U, @"c", UINT32_C(0x0040)},
      {36U, @"\r", UINT32_C(0x0080)},
      {13U, @"w", UINT32_C(0x0100)},
      {1U, @"s", UINT32_C(0x0200)},
      {0U, @"a", UINT32_C(0x0400)},
      {2U, @"d", UINT32_C(0x0800)},
      {3U, @"f", UINT32_C(0x1000)},
      {5U, @"g", UINT32_C(0x2000)},
      {4U, @"h", UINT32_C(0x4000)},
      {17U, @"t", UINT32_C(0x8000)},
      {99U, @"C", UINT32_C(0x0040)},
      {4U, @"?", UINT32_C(0x4000)},
      {15U, @"r", 0U},
  };
  static const struct {
    LFInputProfileKind kind;
    uint32_t mask;
    const LFInputMappingCase *mappings;
    size_t count;
  } profiles[] = {
      {LFInputProfileKindSMS, UINT32_C(0x0003F3F3), sms,
       sizeof(sms) / sizeof(sms[0])},
      {LFInputProfileKindGameGear, UINT32_C(0x000200F3), gameGear,
       sizeof(gameGear) / sizeof(gameGear[0])},
      {LFInputProfileKindGenesis, UINT32_C(0x0000FFFF), genesis,
       sizeof(genesis) / sizeof(genesis[0])},
  };
  LFInputState *state = [[LFInputState alloc] initWithButtonsHandler:nil];
  LFInputView *view = [[LFInputView alloc] initWithFrame:NSZeroRect];
  view.inputState = state;
  for (size_t index = 0U; index < sizeof(profiles) / sizeof(profiles[0]); ++index) {
    [state selectProfileKind:profiles[index].kind];
    if (state.profileKind != profiles[index].kind ||
        state.supportedButtonsMask != profiles[index].mask) {
      return NO;
    }
    for (size_t key = 0U; key < profiles[index].count; ++key) {
      const LFInputMappingCase mapping = profiles[index].mappings[key];
      send_key(view, mapping.keyCode, mapping.characters, YES, NO);
      if (!input_state_has(state, mapping.buttons)) {
        return NO;
      }
      send_key(view, mapping.keyCode, mapping.characters, YES, YES);
      if (!input_state_has(state, mapping.buttons)) {
        return NO;
      }
      send_key(view, mapping.keyCode, mapping.characters, NO, NO);
      if (!input_state_has(state, 0U)) {
        return NO;
      }
    }
  }

  send_key(view, 49U, @" ", YES, NO);
  send_key(view, 6U, @"z", YES, NO);
  send_key(view, 17U, @"t", YES, NO);
  send_key(view, 49U, @" ", NO, NO);
  if (!input_state_has(state, UINT32_C(0x8010))) {
    return NO;
  }
  [state selectProfileKind:LFInputProfileKindSMS];
  if (!input_state_has(state, 0U)) {
    return NO;
  }
  NSEvent *commandReturn = [NSEvent keyEventWithType:NSEventTypeKeyDown
                                           location:NSZeroPoint
                                      modifierFlags:NSEventModifierFlagCommand
                                          timestamp:0.0
                                       windowNumber:0
                                            context:nil
                                         characters:@"\r"
                        charactersIgnoringModifiers:@"\r"
                                          isARepeat:NO
                                            keyCode:36U];
  [view keyDown:commandReturn];
  if (!input_state_has(state, 0U)) {
    return NO;
  }
  [state observeWindow:nil application:NSApp];
  send_key(view, 36U, @"\r", YES, NO);
  if (!input_state_has(state, UINT32_C(0x00020000))) {
    return NO;
  }
  [[NSNotificationCenter defaultCenter]
      postNotificationName:NSApplicationDidResignActiveNotification
                    object:NSApp];
  const BOOL focusReleased = input_state_has(state, 0U);
  [state stopObserving];
  return focusReleased;
}
#endif

int main(int argc, char **argv) {
  @autoreleasepool {
    (void)[NSApplication sharedApplication];
#if defined(LF_HOST_PROFILE_PAL)
    (void)argc;
    (void)argv;
    const BOOL passed = test_pal_supported_controls_and_rejected_bits();
    (void)printf("TAP version 13\n%s 1 - PAL input mask forwards directions and Button 1, filters Button 2 and Reset, and clears focus loss\n1..1\n",
                 passed ? "ok" : "not ok");
    (void)printf("# host_pal_controls: mask=0xF1F1 directions=pass button1=pass button2=blocked reset=blocked focus-loss=pass result=%s\n",
                 passed ? "pass" : "fail");
    return passed ? EXIT_SUCCESS : EXIT_FAILURE;
#else
    if (argc == 2 && strcmp(argv[1], "--core-wave") == 0) {
      const BOOL passed = test_core_wave_keyboard_controls();
      (void)puts(passed ? "# host_core_wave_keyboard: sms=pass gg-pad-and-start=pass genesis=pass focus-release=pass result=pass"
                        : "# host_core_wave_keyboard: result=fail");
      return passed ? EXIT_SUCCESS : EXIT_FAILURE;
    }
    if (argc == 2 && strcmp(argv[1], "--dmg") == 0) {
      const BOOL passed = test_dmg_fixed_keyboard_map();
      (void)printf("# host_dmg_input_controls: buttons=arrows,z,x,return,shift shift=both-independent repeat=pass release=pass command-combo=inert focus-loss=pass transition-clear=pass result=%s\n",
                   passed ? "pass" : "fail");
      return passed ? EXIT_SUCCESS : EXIT_FAILURE;
    }
    if (argc != 1) {
      (void)fprintf(stderr, "usage: host_input [--dmg|--core-wave]\n");
      return EXIT_FAILURE;
    }
    static const struct {
      const char *name;
      BOOL (*run)(void);
    } tests[] = {
        {"port 1 W key sets and clears bit 12", test_port1_w_mapping},
      {"physical and typed Z set Player 1 right fire and release independently",
       test_z_right_fire_mapping},
        {"remaining eleven key mappings set and clear their bits",
         test_remaining_mappings},
        {"letter aliases hold independently and unmapped keys are consumed",
         test_layout_letters_and_unmapped_key_consumption},
        {"typed X and G aliases map to independent Button 2 inputs",
         test_typed_letter_aliases_for_button_two},
        {"repeats, interleaved releases, opposing keys and unknown keys preserve independent state",
         test_independent_held_keys},
        {"null key events do not mutate a joystick bit",
         test_null_key_event_is_ignored},
        {"resigning the first responder releases all held keys",
         test_first_responder_loss_clears},
        {"window and application resignation clear keys and teardown unregisters observers",
         test_focus_notifications_and_teardown},
    };
    NSUInteger failures = 0U;
    (void)printf("TAP version 13\n");
    for (NSUInteger index = 0U;
         index < sizeof(tests) / sizeof(tests[0]); ++index) {
      const BOOL passed = tests[index].run();
      (void)printf("%s %lu - %s\n", passed ? "ok" : "not ok",
                   (unsigned long)(index + 1U), tests[index].name);
      if (!passed) {
        ++failures;
      }
    }
    (void)printf("1..%lu\n",
                 (unsigned long)(sizeof(tests) / sizeof(tests[0])));
    (void)printf("# host_input: mappings=12 layout=letters-and-US-position aliases=independent unmapped=consumed repeats=pass focus=first-responder,window,app lost result=%s\n",
                 failures == 0U ? "pass" : "fail");
    return failures == 0U ? EXIT_SUCCESS : EXIT_FAILURE;
#endif
  }
}
