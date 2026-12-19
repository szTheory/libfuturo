// SPDX-License-Identifier: Apache-2.0
// Joystick, both fire buttons, Reset and Select through the built bridge.
import assert from "node:assert/strict";
import test from "node:test";

import { cartridge, openCore, openNesCore } from "./harness.mjs";

const BUTTON_1 = 1 << 0;
const BUTTON_2 = 1 << 1;
const DIRECTIONS = [1 << 4, 1 << 5, 1 << 6, 1 << 7];
const RESET = 1 << 16;
const SELECT = 1 << 17;
const PAUSE = 1 << 18;
const LEFT_DIFFICULTY = 1 << 19;
const RIGHT_DIFFICULTY = 1 << 20;
const PLAY_MASK = 0x001F00F3;
const NTSC_PLAY = { profile: "muhtari-ntsc-v2", configuration: "muhtari-ntsc-play" };

async function loaded(name) {
  const core = await openCore();
  assert.equal(core.load(await cartridge(name)), 0);
  return core;
}

test("every bit of 0x0003F3F3 is accepted", async () => {
  const core = await loaded("input");
  for (let bit = 0; bit < 32; bit += 1) {
    const accepted = (0x0003F3F3 & (1 << bit)) !== 0;
    assert.equal(core.module._lfweb_advance((1 << bit) >>> 0) >= 0, accepted, `bit ${bit}`);
  }
});

test("Button 1 and Button 2 are separate", async () => {
  const core = await loaded("twoButton");
  const pictures = [0, BUTTON_1, BUTTON_2, BUTTON_1 | BUTTON_2].map(bits => core.run(bits));
  assert.equal(new Set(pictures.map(picture => picture.toString("base64"))).size, 4);
});

for (const [name, fixture, bit] of [["Reset", "reset", RESET], ["Select", "select", SELECT]]) {
  test(`the ${name} switch acts while held and lets go`, async () => {
    const core = await loaded(fixture);
    const released = core.run(0);
    assert.ok(!core.run(bit).equals(released), "held");
    assert.ok(core.run(0).equals(released), "released");
  });
}

test("each direction changes the picture", async () => {
  const core = await loaded("input");
  const idle = core.run(0);
  const pictures = DIRECTIONS.map(bits => core.run(bits));
  for (const picture of pictures) assert.ok(!picture.equals(idle));
  assert.equal(new Set(pictures.map(picture => picture.toString("base64"))).size, 4);
});

test("every bit of the play mask 0x001F00F3 is accepted and nothing else", async () => {
  const core = await openCore({
    profile: "muhtari-ntsc-v2",
    configuration: "muhtari-ntsc-play",
  });
  assert.equal(core.load(await cartridge("input")), 0);
  for (let bit = 0; bit < 32; bit += 1) {
    const accepted = (PLAY_MASK & (1 << bit)) !== 0;
    assert.equal(core.module._lfweb_advance((1 << bit) >>> 0) >= 0, accepted, `bit ${bit}`);
  }
});

test("proline and the battery diagnostic reject Pause and the difficulty bits", async () => {
  const proline = await openCore();
  assert.equal(proline.load(await cartridge("input")), 0);
  for (const [name, bit] of [
    ["Pause", PAUSE],
    ["left difficulty", LEFT_DIFFICULTY],
    ["right difficulty", RIGHT_DIFFICULTY],
  ]) {
    assert.ok(proline.module._lfweb_advance(bit) < 0, `proline ${name}`);
  }
  const diagnostic = await openCore({
    profile: "muhtari-ntsc-v2",
    configuration: "muhtari-ntsc-battery-diagnostic",
  });
  assert.equal(diagnostic.load(await cartridge("input")), 0);
  for (const [name, bit] of [
    ["Pause", PAUSE],
    ["left difficulty", LEFT_DIFFICULTY],
    ["right difficulty", RIGHT_DIFFICULTY],
  ]) {
    assert.ok(diagnostic.module._lfweb_advance(bit) < 0, `diagnostic ${name}`);
  }
});

test("both fire buttons act in the play configuration", async () => {
  const core = await openCore(NTSC_PLAY);
  assert.equal(core.load(await cartridge("twoButtonProline")), 0);
  const idle = core.run(0);
  assert.ok(!core.run(BUTTON_1).equals(idle), "Button 1 held");
  assert.ok(core.run(0).equals(idle), "Button 1 released");
  assert.ok(!core.run(BUTTON_2).equals(idle), "Button 2 held");
  assert.ok(core.run(0).equals(idle), "Button 2 released");
});

test("Pause acts while held and lets go in the play configuration", async () => {
  const core = await openCore(NTSC_PLAY);
  assert.equal(core.load(await cartridge("pause")), 0);
  const released = core.run(0);
  assert.ok(!core.run(PAUSE).equals(released), "held");
  assert.ok(core.run(0).equals(released), "released");
});

test("both difficulty switches change the picture in the play configuration", async () => {
  const core = await openCore(NTSC_PLAY);
  assert.equal(core.load(await cartridge("difficultyA")), 0);
  const idle = core.run(0);
  const left = core.run(LEFT_DIFFICULTY);
  const right = core.run(RIGHT_DIFFICULTY);
  assert.ok(!left.equals(idle), "left A");
  assert.ok(!right.equals(idle), "right A");
  assert.ok(!left.equals(right), "left and right differ");
  assert.ok(core.run(0).equals(idle), "released");
});

// NES: two ports of eight buttons; the mask is 0x0000FFFF and there is no
// Reset bit. A = 0, B = 1, Select = 2, Start = 3, Up/Down/Left/Right = 4-7.
const NES_BUTTONS = [
  ["A", 1 << 0], ["B", 1 << 1], ["Select", 1 << 2], ["Start", 1 << 3],
  ["Up", 1 << 4], ["Down", 1 << 5], ["Left", 1 << 6], ["Right", 1 << 7],
];

async function loadedNes() {
  const core = await openNesCore();
  assert.equal(core.load(await cartridge("nesInput")), 0);
  return core;
}

test("the NES input mask is 0x0000FFFF", async () => {
  const core = await loadedNes();
  assert.ok(core.module._lfweb_advance(0x0000FFFF) >= 0, "the full mask");
  assert.ok(core.module._lfweb_advance(1 << 16) < 0, "bit 16 is outside the mask");
  assert.ok(core.module._lfweb_advance(1 << 17) < 0, "bit 17 is outside the mask");
});

test("each NES button changes the picture and lets go", async () => {
  const core = await loadedNes();
  const idle = core.run(0);
  for (const [name, bits] of NES_BUTTONS) {
    assert.ok(!core.run(bits).equals(idle), `${name} held`);
    assert.ok(core.run(0).equals(idle), `${name} released`);
  }
});
