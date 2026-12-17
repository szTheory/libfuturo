// SPDX-License-Identifier: Apache-2.0
// Loading and refusals through the built bridge.
import assert from "node:assert/strict";
import test from "node:test";

import { cartridge, openCore } from "./harness.mjs";

// lf_status values.
const OK = 0;
const INVALID = 1;
const UNSUPPORTED = 2;
const LIMIT = 3;

test("the console's pixel aspect comes from the core", async () => {
  const core = await openCore();
  assert.equal(core.module._lfweb_par_num(), 6);
  assert.equal(core.module._lfweb_par_den(), 7);
});

test("bad cartridges are refused and a good one then loads", async () => {
  const core = await openCore();
  const good = await cartridge("input");

  const pal = good.slice();
  pal[57] |= 1;
  assert.equal(core.load(pal), UNSUPPORTED, "PAL header");

  assert.equal(core.load(good.slice(0, 1000)), INVALID, "truncated");
  // Fixed pseudo-random bytes of a size no cartridge has.
  let seed = 1;
  const noise = Uint8Array.from({ length: 1000 }, () => {
    seed = (seed * 48271) % 2147483647;
    return seed & 0xFF;
  });
  assert.equal(core.load(noise), INVALID, "random bytes");
  assert.equal(core.load(new Uint8Array(1048705)), LIMIT, "oversize");

  assert.equal(core.load(good), OK);
  core.run(0);
});
