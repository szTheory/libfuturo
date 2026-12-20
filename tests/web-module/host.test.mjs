// SPDX-License-Identifier: Apache-2.0
// The first end-to-end host path: load, tick, frame, audio and stop against the
// fake core. This grows into the full host suite in Plan 19-02.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

import * as protocol from "../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../examples/browser-player/in-process-host.mjs";
import { SYSTEMS } from "../../examples/browser-player/libfuturo-player.mjs";
import { createPacer } from "../../examples/browser-player/pacing.mjs";
import { installPage } from "./fake-dom.mjs";

const golden = JSON.parse(
  readFileSync(new URL("./fixtures/player-golden.json", import.meta.url), "utf8"));
const FRAME_MS = 1000 / 60;
const TICKS = 60;

function fakeCartridge() {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = 1;
  return bytes;
}

test("the host loads, ticks, emits frames and audio, and stop() restarts fresh", async () => {
  installPage();
  const events = [];
  const host = createInProcessHost({
    createPacer,
    protocol,
    loadGlue: async () => {
      const { default: create } = await import(
        new URL("fake-glue/libfuturo-a7800.mjs", import.meta.url).href);
      return create();
    },
    onEvent: event => events.push(event),
  });

  const descriptor = {
    name: "a78",
    glue: "libfuturo-a7800.mjs",
    profiles: SYSTEMS.a78.profiles,
    audioRate: 48000,
    maxBytes: SYSTEMS.a78.maxBytes,
    headerless: false,
  };
  const reply = await host.load(fakeCartridge(), {
    system: descriptor, region: "ntsc", attached: false, ready: Promise.resolve(),
  });
  assert.equal(reply.ok, true, JSON.stringify(reply));

  // The first 60 button values the player golden recorded at 60 Hz.
  const expected = golden.frames.slice(0, TICKS);
  let now = 0;
  for (const buttons of expected) {
    host.tick({ nowMs: now, buttons, audio: true });
    now += FRAME_MS;
  }

  assert.deepEqual(globalThis.fakeCore.frames, expected, "the host forwarded the buttons unchanged");
  assert.equal(events.filter(event => event.type === "frame").length, TICKS,
    "one frame event per tick");
  const audio = events.filter(event => event.type === "audio");
  const samples = audio.reduce((sum, event) => sum + event.samples.length, 0);
  assert.equal(audio.length, TICKS, "one audio event per tick");
  // The player golden ran 120 refreshes; 60 ticks carry half its samples.
  assert.equal(samples, golden.totalSamples / 2, "the audio total scales with the golden");

  // stop() resets the pacer: a tick 20 ms later is exactly one frame, not a burst.
  host.stop();
  host.tick({ nowMs: now + 20, buttons: 0, audio: false });
  assert.equal(globalThis.fakeCore.frames.length, TICKS + 1, "stop() then a tick is one frame");
  assert.equal(globalThis.fakeCore.frames.at(-1), 0);
  assert.equal(events.filter(event => event.type === "frame").length, TICKS + 1);

  host.close();
});
