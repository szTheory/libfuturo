// SPDX-License-Identifier: Apache-2.0
// The 6-frame press that reset() sends must register on the built core.
import assert from "node:assert/strict";
import test from "node:test";

import { cartridge, openCore } from "./harness.mjs";

const RESET = 1 << 16;

test("a 6 frame Reset press shows while held and is gone after", async () => {
  const core = await openCore();
  assert.equal(core.load(await cartridge("reset")), 0);
  const released = core.run(0);
  assert.ok(!core.run(RESET, 6).equals(released), "asserted colour during the press");
  assert.ok(core.run(0, 2).equals(released), "released colour after it");
});
