// SPDX-License-Identifier: Apache-2.0
// Core frames of input latency through the browser's wasm build, in Node: the
// same scenes as core_frames.c (see there). Headless; no window.
import { pathToFileURL } from "node:url";

const LEFT = 1 << 6;
const RIGHT = 1 << 7;
const RESET = 1 << 16;
const PHASES = 8;
const HOLD = 8;
const LOOK = 30;
const CADENCE_FRAMES = 2100;

export async function wasmCoreFrames(gluePath, cartridge) {
  const { default: create } = await import(pathToFileURL(gluePath).href);

  async function powerOn() {
    const module = await create();
    if (module._lfweb_create() !== 0) throw new Error("lfweb_create failed");
    const pointer = module._malloc(cartridge.length);
    module.HEAPU8.set(cartridge, pointer);
    const status = module._lfweb_load(pointer, cartridge.length);
    module._free(pointer);
    if (status !== 0) throw new Error(`the wasm core refused the cartridge (${status})`);
    const bytes = module._lfweb_width() * module._lfweb_height() * 4;
    return {
      module,
      advance(buttons) {
        if (module._lfweb_advance(buttons) < 0) throw new Error("lfweb_advance failed");
      },
      picture() {
        const start = module._lfweb_video();
        return Buffer.from(module.HEAPU8.subarray(start, start + bytes));
      },
    };
  }

  function leadIn(machine, scene) {
    for (let f = 0; f < 400; f += 1) machine.advance(0);
    if (scene === "menu") {
      for (let f = 0; f < HOLD; f += 1) machine.advance(LEFT);
      for (let f = 0; f < 60; f += 1) machine.advance(0);
    } else if (scene === "game") {
      for (let f = 0; f < 6; f += 1) machine.advance(RESET);
      for (let f = 0; f < 120; f += 1) machine.advance(0);
    }
  }

  const result = {};
  const first = await powerOn();
  result.fps = [first.module._lfweb_fps_num(), first.module._lfweb_fps_den()];
  for (const scene of ["title", "menu", "game"]) {
    result[scene] = [];
    const key = scene === "menu" ? RIGHT : LEFT;
    for (let phase = 0; phase < PHASES; phase += 1) {
      const pressed = await powerOn();
      const idle = await powerOn();
      leadIn(pressed, scene);
      leadIn(idle, scene);
      for (let f = 0; f < phase; f += 1) {
        pressed.advance(0);
        idle.advance(0);
      }
      let found = -1;
      for (let j = 0; j < LOOK && found < 0; j += 1) {
        pressed.advance(j < HOLD ? key : 0);
        idle.advance(0);
        if (!pressed.picture().equals(idle.picture())) found = j;
      }
      result[scene].push(found);
    }
  }

  const machine = await powerOn();
  leadIn(machine, "game");
  let previous = machine.picture();
  let last = -1;
  const gaps = { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, "7+": 0 };
  for (let f = 0; f < CADENCE_FRAMES; f += 1) {
    machine.advance(0);
    const now = machine.picture();
    if (!now.equals(previous)) {
      if (last >= 0) gaps[f - last < 7 ? f - last : "7+"] += 1;
      last = f;
      previous = now;
    }
  }
  result.game_change_gaps = gaps;
  return result;
}
