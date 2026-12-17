// SPDX-License-Identifier: Apache-2.0
// Joystick, both fire buttons, Reset and Select through the built bridge.
import assert from "node:assert/strict";
import test from "node:test";

import { cartridge, openCore } from "./harness.mjs";

const BUTTON_1 = 1 << 0;
const BUTTON_2 = 1 << 1;
const DIRECTIONS = [1 << 4, 1 << 5, 1 << 6, 1 << 7];
const RESET = 1 << 16;
const SELECT = 1 << 17;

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
