// SPDX-License-Identifier: Apache-2.0
// The real pinned cores must capture and restore a save state: capture after a
// known frame, keep playing, restore, and see the next advance produce the same
// picture the original machine produced next. A corrupted snapshot is refused
// and the machine keeps advancing. Run scripts/play-web.sh --build-only first.
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

import * as protocol from "../../../examples/browser-player/core-protocol.mjs";
import { createInProcessHost } from "../../../examples/browser-player/in-process-host.mjs";
import { createPacer } from "../../../examples/browser-player/pacing.mjs";
import { buildFixtures, ROOT } from "../fixtures.mjs";

const DIST = join(ROOT, "build/browser-player/dist");
const FRAME_MS = 1000 / 60;

function descriptorFor(system) {
  if (system === "a78") {
    return {
      name: "a78",
      profiles: {
        ntsc: {
          profile: "muhtari-ntsc-v2",
          play: "muhtari-ntsc-play",
          savekey: "muhtari-ntsc-play-savekey",
        },
      },
      audioRate: 48000,
      maxBytes: 1048704,
      headerless: false,
    };
  }
  return {
    name: "nes",
    audioRate: 48000,
    maxBytes: 64 * 1024 * 1024,
    headerless: false,
  };
}

async function openHost(system, bytes) {
  const gluePath = join(DIST, system === "a78" ? "libfuturo-a7800.mjs" : "libfuturo-nes.mjs");
  assert.ok(existsSync(gluePath), "run scripts/play-web.sh --build-only first");
  const frames = [];
  const host = createInProcessHost({
    createPacer,
    protocol,
    loadGlue: async () => {
      const { default: create } = await import(pathToFileURL(gluePath).href);
      return create();
    },
    onEvent: event => {
      if (event.type === "frame") frames.push(Uint8Array.from(event.pixels));
    },
  });
  const reply = await host.load(bytes, {
    system: descriptorFor(system),
    region: "ntsc",
    attached: false,
    headerless: false,
    ready: Promise.resolve(),
  });
  assert.equal(reply.ok, true, JSON.stringify(reply));
  return { host, frames };
}

function advanceTo(host, frames, target, clock) {
  for (let guard = 0; frames.length < target && guard < 600; guard += 1) {
    clock.now += FRAME_MS;
    host.tick({ nowMs: clock.now, buttons: 0, audio: false });
  }
  assert.ok(frames.length >= target, `only ${frames.length} frames arrived`);
}

// Muhtari 0.18.2 (API 8) reports LF_UNSUPPORTED for lf_get_snapshot_size in
// every shipped play configuration; only the battery diagnostic is qualified,
// and the player does not select it. Save states therefore fail closed for a78
// and are honest about it. Nesturbator 0.1.38 (API 1) round-trips.
const A78_SUPPORTED = false;

for (const [system, key] of [["a78", "input"], ["nes", "nesInput"]]) {
  const supported = system !== "a78" || A78_SUPPORTED;
  test(`${system}: save states ${supported ? "restore to the same next picture" : "fail closed"}`, () => {
    const fixtures = buildFixtures();
    const bytes = new Uint8Array(readFileSync(fixtures[key]));
    return openHost(system, bytes).then(({ host, frames }) => {
      const clock = { now: 0 };
      // The first tick starts the pacer; advance to a known point.
      advanceTo(host, frames, 10, clock);

      const captured = host.captureSnapshot();
      if (!supported) {
        assert.equal(captured.ok, false, "a78 unexpectedly captured a state");
        assert.equal(captured.code, "unsupported");
        // The refusal changes nothing: the machine keeps advancing.
        const before = frames.length;
        clock.now += FRAME_MS;
        host.tick({ nowMs: clock.now, buttons: 0, audio: false });
        assert.ok(frames.length > before, "a78 stopped advancing after the refusal");
        host.close();
        return;
      }
      assert.equal(captured.ok, true, `${system} capture: ${JSON.stringify(captured)}`);
      assert.ok(captured.bytes instanceof Uint8Array && captured.bytes.length > 0);

      // The original machine's next picture.
      clock.now += FRAME_MS;
      host.tick({ nowMs: clock.now, buttons: 0, audio: false });
      const expectedNext = frames.at(-1);
      assert.ok(expectedNext, `${system} produced no frame after the capture`);

      // Keep playing, then restore.
      advanceTo(host, frames, frames.length + 5, clock);
      const restored = host.restoreSnapshot(captured.bytes);
      assert.equal(restored.ok, true, `${system} restore: ${JSON.stringify(restored)}`);

      // The restored machine's next picture matches the original next picture.
      clock.now += FRAME_MS;
      host.tick({ nowMs: clock.now, buttons: 0, audio: false });
      assert.deepEqual(frames.at(-1), expectedNext,
        `${system} did not continue from the captured frame`);

      // A corrupted snapshot is refused and the machine keeps advancing.
      const damaged = Uint8Array.from(captured.bytes);
      damaged[0] ^= 0xff;
      const refused = host.restoreSnapshot(damaged);
      assert.equal(refused.ok, false, `${system} accepted a corrupted state`);
      const before = frames.length;
      clock.now += FRAME_MS;
      host.tick({ nowMs: clock.now, buttons: 0, audio: false });
      assert.ok(frames.length > before, `${system} stopped advancing after a refusal`);
      host.close();
    });
  });
}
