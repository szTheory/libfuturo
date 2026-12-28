// SPDX-License-Identifier: Apache-2.0
// Keyboard and controller: the fixed tables, and what reaches the core.
import assert from "node:assert/strict";
import test from "node:test";

import { createPlayer, gamepadBits, keyboardBits, SYSTEMS }
  from "../../examples/browser-player/libfuturo-player.mjs";
// The same module URL the player resolves through `workerHost`: Node caches a
// module by URL, so the test and the player share one counter (D-20).
import { calls, counters } from "./fake-glue/async-host.mjs";
import { installPage, settle } from "./fake-dom.mjs";

const assetBase = new URL("fake-glue/", import.meta.url).href;
// The host seam imports its modules through `files`; the fake-glue folder has
// only the save shim, so point every player at the real modules.
const hostFiles = {
  saveRules: new URL("../../examples/browser-player/saves.mjs", import.meta.url).href,
  pacing: new URL("../../examples/browser-player/pacing.mjs", import.meta.url).href,
  coreProtocol: new URL("../../examples/browser-player/core-protocol.mjs", import.meta.url).href,
  host: new URL("../../examples/browser-player/in-process-host.mjs", import.meta.url).href,
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
};
const B1 = 1 << 0;
const B2 = 1 << 1;
const UP = 1 << 4;
const DOWN = 1 << 5;
const LEFT = 1 << 6;
const RIGHT = 1 << 7;
const RESET = 1 << 16;
const SELECT = 1 << 17;

function pad({ pressed = [], axes = [0, 0], mapping = "standard", connected = true } = {}) {
  return {
    mapping,
    connected,
    axes,
    buttons: Array.from({ length: 17 }, (_, index) => ({ pressed: pressed.includes(index) })),
  };
}

test("the 7800 play table names the console bits and the four play ids", () => {
  assert.equal(SYSTEMS.a78.bits.pause, 1 << 18);
  assert.equal(SYSTEMS.a78.bits.leftDifficulty, 1 << 19);
  assert.equal(SYSTEMS.a78.bits.rightDifficulty, 1 << 20);
  const { ntsc, pal } = SYSTEMS.a78.profiles;
  assert.deepEqual(ntsc, {
    profile: "muhtari-ntsc-v2",
    play: "muhtari-ntsc-play",
    savekey: "muhtari-ntsc-play-savekey",
  });
  assert.deepEqual(pal, {
    profile: "muhtari-pal-v1",
    play: "muhtari-pal-play",
    savekey: "muhtari-pal-play-savekey",
  });
  assert.deepEqual(
    [...new Set([ntsc.play, ntsc.savekey, pal.play, pal.savekey])].sort(),
    ["muhtari-ntsc-play", "muhtari-ntsc-play-savekey",
      "muhtari-pal-play", "muhtari-pal-play-savekey"]);
  // A .bin is the same 7800 core with no header or magic.
  assert.equal(SYSTEMS.bin.headerless, true);
  assert.equal(SYSTEMS.bin.glue, SYSTEMS.a78.glue);
  assert.equal(SYSTEMS.bin.magic, null);
});

test("each key maps to its 7800 bit", () => {
  for (const [code, bit] of [
    ["ArrowUp", UP], ["ArrowDown", DOWN], ["ArrowLeft", LEFT], ["ArrowRight", RIGHT],
    ["KeyZ", B1], ["Space", B1], ["KeyX", B2], ["Enter", RESET], ["ShiftRight", SELECT],
  ]) {
    assert.equal(keyboardBits([code], "a78"), bit, code);
  }
  assert.equal(keyboardBits(["KeyZ", "Space", "ArrowUp"], "a78"), B1 | UP);
  assert.equal(keyboardBits(["Tab", "ShiftLeft", "KeyA"], "a78"), 0);
});

test("a standard pad maps to the same bits", () => {
  for (const [button, bit] of [
    [12, UP], [13, DOWN], [14, LEFT], [15, RIGHT], [0, B1], [1, B2], [9, RESET], [8, SELECT],
  ]) {
    assert.equal(gamepadBits([pad({ pressed: [button] })], "a78"), bit, `button ${button}`);
  }
  assert.equal(gamepadBits([pad({ pressed: [2, 3, 4, 16] })], "a78"), 0);
});

// NES: A = 0, B = 1, Select = 2, Start = 3, Up/Down/Left/Right = 4-7. The
// keyboard keeps the layout (Z/Space is A, X is B) and the standard pad's
// bottom button is B while the right button is A (D-12).
test("each NES key maps to its core bit", () => {
  for (const [code, bit] of [
    ["KeyZ", 1 << 0], ["Space", 1 << 0], ["KeyX", 1 << 1],
    ["ShiftRight", 1 << 2], ["Enter", 1 << 3],
    ["ArrowUp", 1 << 4], ["ArrowDown", 1 << 5],
    ["ArrowLeft", 1 << 6], ["ArrowRight", 1 << 7],
  ]) {
    assert.equal(keyboardBits([code], "nes"), bit, code);
  }
  assert.equal(keyboardBits(["KeyZ", "Space", "ArrowUp"], "nes"), (1 << 0) | (1 << 4));
  assert.equal(keyboardBits(["Tab", "ShiftLeft", "KeyA"], "nes"), 0);
});

test("the NES pad puts the bottom button on B and the right button on A", () => {
  for (const [button, bit] of [
    [0, 1 << 1], [1, 1 << 0], [8, 1 << 2], [9, 1 << 3],
    [12, 1 << 4], [13, 1 << 5], [14, 1 << 6], [15, 1 << 7],
  ]) {
    assert.equal(gamepadBits([pad({ pressed: [button] })], "nes"), bit, `button ${button}`);
  }
  assert.equal(gamepadBits([pad({ pressed: [2, 3, 4, 16] })], "nes"), 0);
});

test("Sega pads put Button 1 first, Button 2 on the right and Pause or Start on +", () => {
  for (const system of ["sms", "gg"]) {
    for (const [button, bit] of [[0, 1], [1, 2], [9, 1 << 17], [8, 0]]) {
      assert.equal(gamepadBits([pad({ pressed: [button] })], system), bit, system + " button " + button);
    }
  }
});

test("the left stick is a joystick beyond half travel", () => {
  const stick = (x, y) => gamepadBits([pad({ axes: [x, y] })], "a78");
  assert.equal(stick(0.5, -0.5), 0);
  assert.equal(stick(0.51, 0), RIGHT);
  assert.equal(stick(-0.9, 0), LEFT);
  assert.equal(stick(0, -0.9), UP);
  assert.equal(stick(0.8, 0.8), RIGHT | DOWN);
});

test("only the first connected standard pad counts", () => {
  const first = pad({ pressed: [0] });
  const second = pad({ pressed: [1] });
  assert.equal(gamepadBits([null, pad({ pressed: [9], mapping: "" }), first, second], "a78"), B1);
  assert.equal(gamepadBits([pad({ pressed: [0], connected: false }), second], "a78"), B2);
  assert.equal(gamepadBits([], "a78"), 0);
});

async function playing(prepare, options = {}) {
  const page = installPage();
  prepare?.(page);
  const states = [];
  const player = createPlayer(page.canvas, {
    assetBase, files: hostFiles, onState: state => states.push(state),
    ...options,
  });
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  await player.load(bytes);
  await settle();
  page.ticks(2);
  // The buttons the core was given for the next frame.
  const sent = () => { page.tick(); return fakeCore.frames.at(-1); };
  const down = (code, modifiers) => page.canvas.dispatch("keydown", { code, ...modifiers });
  const up = (code, modifiers) => page.canvas.dispatch("keyup", { code, ...modifiers });
  // The lifecycle value the player last reported to the host.
  const current = () => states.at(-1)?.state;
  return { page, player, sent, down, up, states, current };
}

test("held keys reach the core until they are released", async () => {
  const { sent, down, up } = await playing();
  assert.equal(down("ArrowLeft").defaultPrevented, true);
  down("KeyZ");
  assert.equal(sent(), LEFT | B1);
  assert.equal(up("ArrowLeft").defaultPrevented, true);
  assert.equal(sent(), B1);
  up("KeyZ");
  assert.equal(sent(), 0);
});

test("modified keys are left to the browser, Shift blocks nothing and Tab is not taken", async () => {
  const { sent, down, up } = await playing();
  for (const modifier of ["ctrlKey", "altKey", "metaKey"]) {
    assert.equal(down("ArrowLeft", { [modifier]: true }).defaultPrevented, false, modifier);
  }
  assert.equal(down("Tab").defaultPrevented, false);
  assert.equal(sent(), 0);
  down("ShiftRight", { shiftKey: true });
  down("KeyX", { shiftKey: true });
  assert.equal(sent(), SELECT | B2);
  up("KeyX", { ctrlKey: true }); // a release is always honoured
  assert.equal(sent(), SELECT);
});

test("canvas blur and window blur release held keys", async () => {
  const { page, player, sent, down, current } = await playing();
  down("KeyZ");
  const posts = counters.inputs;
  page.canvas.dispatch("blur");
  assert.equal(counters.inputs, posts + 1, "the canvas blur did not post the release");
  // A canvas blur releases the controller bits but the game keeps playing: no
  // stop, and a later key still reaches the core (D-06).
  assert.equal(current(), "playing", "a canvas blur stopped the game");
  assert.equal(sent(), 0);
  down("KeyX");
  assert.equal(sent(), B2, "a key after a canvas blur did not reach the core");
  // The release carries the console mask, so a held 7800 difficulty switch
  // survives it while the keyboard bit does not.
  player.setDifficulty("left", true);
  down("KeyZ");
  page.canvas.dispatch("blur");
  assert.equal(sent(), SYSTEMS.a78.bits.leftDifficulty);
  // A window blur releases and stops; focus brings the game back to playing.
  down("KeyZ");
  page.blur();
  page.focus();
  assert.equal(current(), "playing");
  assert.equal(sent(), SYSTEMS.a78.bits.leftDifficulty);
  player.destroy();
});

test("suspending and pausing release held keys", async () => {
  const { page, player, sent, down, current } = await playing();
  down("KeyZ");
  page.hide(); // no blur event: the document reports hidden
  assert.equal(current(), "suspended");
  page.show();
  assert.equal(current(), "playing");
  assert.equal(sent(), 0);
  down("KeyX");
  player.pause();
  assert.equal(current(), "paused");
  player.resume();
  assert.equal(current(), "playing");
  assert.equal(sent(), 0);
});

test("a window blur and a tab hide post the zero mask before the stop (A3, D-06)", async () => {
  const { page, player, down } = await playing();
  // Window blur and document-hidden focus loss reach the same halt, so both must
  // release first and stop second on the one ordered channel the worker reads.
  for (const lose of [() => page.blur(), () => page.hide()]) {
    down("KeyZ");
    const mark = calls.length;
    lose();
    assert.deepEqual(calls.slice(mark, mark + 2), ["input", "stop"],
      "the zero release was not ordered ahead of the stop");
    page.focus();
    page.show();
  }
  player.destroy();
});

test("a key held through a blur is not applied after resume (N3)", async () => {
  const { page, player, sent, down, up } = await playing();
  down("ArrowLeft");
  page.blur();
  page.focus();
  // The blur cleared the key set, so the resume advance carries nothing even
  // though the physical key is still down, and no later advance sticks.
  assert.equal(sent(), 0, "the held key was applied after resume");
  assert.equal(sent(), 0, "a stuck bit appeared after resume");
  // The page no longer tracks the key, so its release posts nothing and a fresh
  // press still works.
  up("ArrowLeft");
  assert.equal(sent(), 0);
  down("ArrowLeft");
  assert.equal(sent(), LEFT);
  player.destroy();
});

test("a Reset pressed before a blur cannot fire after resume (N5)", async () => {
  const spent = await playing();
  // The per-refresh post is the only route that spends the one-shot: without a
  // blur the next advance carries the console Reset bit.
  await spent.player.reset();
  assert.equal(spent.sent() & RESET, RESET, "the Reset one-shot was not spent");
  spent.player.destroy();

  // A Reset pressed just before a blur releases with the rest of the input state,
  // so the first advance after resume carries no Reset.
  const cleared = await playing();
  await cleared.player.reset();
  cleared.page.blur();
  cleared.page.focus();
  assert.equal(cleared.sent() & RESET, 0, "a Reset survived the blur");
  cleared.player.destroy();
});

test("a controller works beside the keyboard and lets go when unplugged (N4)", async () => {
  const { page, sent, down, up } = await playing();
  const listeners = page.listeners();
  page.pads = [pad({ pressed: [1], axes: [-1, 0] })];
  down("KeyZ");
  assert.equal(sent(), B1 | B2 | LEFT);
  up("KeyZ");
  assert.equal(sent(), B2 | LEFT);
  // The next per-refresh poll sees no pad and releases its bits; no listener is
  // added for the disconnect (D-07, N4).
  page.pads = [];
  assert.equal(sent(), 0);
  assert.equal(page.listeners(), listeners, "a gamepad listener was added");
});

test("the selected controller supplies the game input instead of the first pad", async () => {
  const { page, sent, player } = await playing(null, { selectPad: pads => [pads[1]] });
  page.pads = [pad({ pressed: [0] }), pad({ pressed: [1] })];
  assert.equal(sent(), B2);
  page.pads = [page.pads[0]];
  assert.equal(sent(), 0);
  player.destroy();
});

test("a held controller button does not reach a suspended game", async () => {
  const { page, sent } = await playing();
  page.pads = [pad({ pressed: [0] })];
  assert.equal(sent(), B1);
  const frames = fakeCore.frames.length;
  page.hide();
  page.tick();
  assert.equal(fakeCore.frames.length, frames);
  page.pads = [pad()];
  page.show();
  assert.equal(sent(), 0);
});

test("a browser that refuses gamepads still plays", async () => {
  const { sent, down } = await playing();
  Object.defineProperty(globalThis, "navigator", {
    configurable: true, value: { getGamepads: () => { throw new Error("SecurityError"); } },
  });
  down("KeyZ");
  assert.equal(sent(), B1);
});

test("a mapped keydown and keyup post immediately, before any refresh (D-01)", async () => {
  const { sent, down, up } = await playing();
  // Earlier tests also post, so assert deltas, not absolutes.
  const posts = counters.inputs;
  assert.equal(down("KeyZ").defaultPrevented, true);
  assert.equal(counters.inputs, posts + 1, "the keydown did not post immediately");
  assert.equal(up("KeyZ").defaultPrevented, true);
  assert.equal(counters.inputs, posts + 2, "the keyup did not post immediately");
  // No refresh ran between the events: the display still advances exactly once
  // and carries the released mask (D-21).
  const frames = fakeCore.frames.length;
  assert.equal(sent(), 0);
  assert.equal(fakeCore.frames.length, frames + 1, "an immediate post added an advance");
});

test("a key event never polls the gamepad (W3, D-01)", async () => {
  const { page, down, up } = await playing();
  const polls = page.gamepadPolls;
  down("KeyZ");
  up("KeyZ");
  assert.equal(page.gamepadPolls, polls, "the key handler polled the gamepad");
  // The pad is still polled once per refresh, which is the only poll point.
  page.tick();
  assert.equal(page.gamepadPolls, polls + 1, "the refresh no longer polls the pad");
});

test("a repeat keydown and a same-bit alias post nothing (N2)", async () => {
  const { page, sent, down, up } = await playing();
  down("KeyZ");
  const posts = counters.inputs;
  // A repeat of the held code leaves the combined mask unchanged.
  page.canvas.dispatch("keydown", { code: "KeyZ", repeat: true });
  assert.equal(counters.inputs, posts, "a repeat keydown posted");
  // Space aliases the same `a` bit, so the mask does not change either.
  down("Space");
  assert.equal(counters.inputs, posts, "a same-bit alias posted");
  // The next advance carries the one bit, not two.
  assert.equal(sent(), B1);
  // Releasing one alias leaves the bit held, so it posts nothing; the last
  // release clears it.
  up("Space");
  assert.equal(counters.inputs, posts + 1, "a release that kept the bit posted");
  up("KeyZ");
  assert.equal(sent(), 0);
});

test("a held key adds exactly one advance per refresh, not per post (N2)", async () => {
  const { sent, down } = await playing();
  down("ArrowLeft");
  const frames = fakeCore.frames.length;
  const posts = counters.inputs;
  for (let index = 0; index < 3; index += 1) sent();
  assert.equal(fakeCore.frames.length, frames + 3, "a held key did not advance once per refresh");
  assert.equal(counters.inputs, posts + 3, "a held key posted more than once per refresh");
  assert.deepEqual(fakeCore.frames.slice(-3), [LEFT, LEFT, LEFT]);
});

test("a key pressed during a load posts nothing and starts no production (N9)", async () => {
  const page = installPage();
  const player = createPlayer(page.canvas, { assetBase, files: hostFiles });
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  const posts = counters.inputs;
  const loading = player.load(bytes);
  // The load is in flight: the state is "loading", so a mapped key is tracked
  // but cannot post or start production.
  page.canvas.dispatch("keydown", { code: "KeyZ" });
  assert.equal(counters.inputs, posts, "a key during the load posted input");
  assert.equal(fakeCore.frames.length, 0, "a key during the load advanced the core");
  await loading;
  await settle();
  assert.equal(fakeCore.frames.length, 0, "the load alone advanced the core");
  // Once playing, the held key reaches the first refresh.
  page.tick();
  assert.equal(fakeCore.frames.length, 1);
  assert.equal(fakeCore.frames.at(-1), B1);
  player.destroy();
});

test("the canvas can take focus, and a host's own tabindex is kept", async () => {
  const { page, player } = await playing();
  assert.equal(page.canvas.getAttribute("tabindex"), "0");
  player.destroy();
  assert.equal(page.canvas.count(), 0);
  const kept = installPage();
  kept.canvas.setAttribute("tabindex", "-1");
  createPlayer(kept.canvas, { assetBase, files: hostFiles });
  assert.equal(kept.canvas.getAttribute("tabindex"), "-1");
});
