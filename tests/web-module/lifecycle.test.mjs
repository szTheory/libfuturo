// SPDX-License-Identifier: Apache-2.0
// What the player does when it is left, paused, reset, muted, reloaded and
// destroyed, against a fake page and a fake core.
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { setTimeout as delay } from "node:timers/promises";

import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import {
  createSaveRecord, saveKey, sha256Hex,
} from "../../examples/browser-player/saves.mjs";
import { installPage, settle } from "./fake-dom.mjs";
import { calls } from "./fake-glue/async-host.mjs";
import { gate as pendingGate } from "./fake-glue/pending-host.mjs";

const RESET = 1 << 16;
const assetBase = new URL("fake-glue/", import.meta.url).href;
// The player imports its save rules at load time; exercise the manifest-name
// override directly instead of relying on the fake-glue sibling.
const saveRules = new URL("../../examples/browser-player/saves.mjs", import.meta.url).href;
// The host seam imports its three modules the same way, so every player in this
// file passes their real URLs; the fake-glue folder has only the save shim.
const hostFiles = {
  saveRules,
  pacing: new URL("../../examples/browser-player/pacing.mjs", import.meta.url).href,
  coreProtocol: new URL("../../examples/browser-player/core-protocol.mjs", import.meta.url).href,
  host: new URL("../../examples/browser-player/in-process-host.mjs", import.meta.url).href,
  workerHost: new URL("fake-glue/async-host.mjs", import.meta.url).href,
};

// A cartridge whose last byte names it.
function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

// Byte 57 is the TV byte (bit 0 PAL, bit 2 multi-region) and byte 58 the save
// byte (bit 0 HSC, bit 1 SaveKey).
function palCartridge(mark = 1) {
  const bytes = cartridge(mark);
  bytes[57] |= 0x01;
  return bytes;
}

function multiRegionCartridge(mark = 1) {
  const bytes = cartridge(mark);
  bytes[57] = (bytes[57] | 0x04) & ~0x01;
  return bytes;
}

function saveKeyCartridge(mark = 1) {
  const bytes = cartridge(mark);
  bytes[58] |= 0x02;
  return bytes;
}

function hscCartridge(mark = 1) {
  const bytes = cartridge(mark);
  bytes[58] |= 0x01;
  return bytes;
}

// A headerless 7800 image: no magic, and bytes 57/58 hold data that a header
// read would misread as PAL and SaveKey.
function binCartridge(mark = 1) {
  const bytes = cartridge(mark);
  bytes.fill(0, 1, 10);
  bytes[57] = 0x01;
  bytes[58] = 0x02;
  bytes[63] = mark;
  return bytes;
}

function asFile(name, bytes) {
  return { name, size: bytes.length, arrayBuffer: async () => bytes.buffer.slice(0) };
}

function open(options) {
  const page = installPage(options);
  const states = [];
  const player = createPlayer(page.canvas, { assetBase, files: hostFiles, onState: state => states.push(state) });
  const last = () => states.at(-1);
  return { page, player, states, last };
}

async function playing(options) {
  const session = open(options);
  await session.player.load(cartridge());
  await settle();
  session.page.ticks(3);
  assert.equal(session.last().state, "playing");
  return session;
}

const flushes = page => page.messages.filter(message => message.flush).length;

for (const [name, leave, back] of [
  ["a hidden tab", page => page.hide(), page => page.show()],
  ["a blurred window", page => page.blur(), page => page.focus()],
]) {
  test(`${name} suspends the game, which resumes by itself without catching up`, async () => {
    const { page, last } = await playing();
    const flushed = flushes(page);
    const frames = fakeCore.frames.length;
    // Samples the ring has received so far; the resume must add the 24 ms
    // target within 100 ms of simulated time (D-07, P7).
    const receivedBefore = last().ring?.received ?? 0;
    const mark = calls.length;
    leave(page);
    // The within-one-frame proof (D-06, P6): the rAF loop is cancelled
    // synchronously in the event handler, the zero mask precedes the stop, and
    // the flush follows on the same ordered channel, all before the next display
    // refresh. No await: a later rAF would show up as a missing third entry.
    assert.deepEqual(calls.slice(mark, mark + 3), ["input", "stop", "flush"],
      "the release, stop and flush were not synchronous and ordered");
    assert.equal(page.requests.size, 0, "a refresh remained after the leave event");
    await settle();
    assert.equal(last().state, "suspended");
    assert.equal(last().audioBlocked, false);
    assert.equal(page.requests.size, 0, "the loop stopped");
    assert.equal(page.contexts[0].state, "suspended");
    assert.deepEqual(page.contexts[0].options, { sampleRate: 48000, latencyHint: "interactive" });
    assert.ok(flushes(page) > flushed, "queued sound was dropped");

    // The 60 s jump is deliberate: a resume that caught up would advance
    // hundreds of frames, so one frame proves the pacer reset (D-07).
    page.now += 60000;
    back(page);
    await settle();
    assert.equal(last().state, "playing");
    assert.equal(page.contexts[0].state, "running");
    page.tick();
    await settle();
    assert.equal(fakeCore.frames.length, frames + 1, "one frame, not a burst");
    assert.ok(last().ring.received > receivedBefore,
      "the ring received nothing on the first wake");
    // Six refreshes at 1000/60 ms is 100 ms of simulated time. The pacer's reset
    // starts half a frame ahead, so each refresh owes exactly one console frame:
    // the exact count is the no-burst proof (D-07).
    for (let index = 0; index < 5; index += 1) page.tick();
    await settle();
    assert.equal(fakeCore.frames.length, frames + 6, "each later refresh owes one frame");
    // 1152 samples is the 24 ms ring target (RING_TARGET), so the ring has
    // received enough to prime well inside the bound. Player-level underruns are
    // not claimed here: the fake adapter hard-codes underruns: 0, so asserting
    // zero would be a tautology. The no-counted-underrun primitive is proven by
    // audio-ring.test.mjs (a flush resets fill and prime without counting) and by
    // the AudioRing case in plan 23-03.
    assert.ok(last().ring.received - receivedBefore >= 1152,
      "the ring did not receive the 24 ms target within 100 ms");
    assert.equal(last().state, "playing");
  });

  test(`${name} leaves a game the player paused paused`, async () => {
    const { page, player, last } = await playing();
    player.pause();
    leave(page);
    back(page);
    await settle();
    assert.equal(last().state, "paused");
    assert.equal(page.requests.size, 0);
    player.resume();
    assert.equal(last().state, "playing");
  });
}

test("resume() brings back a game whose window never reported focus again", async () => {
  const { page, player, last } = await playing();
  page.blur();
  player.resume();
  assert.equal(last().state, "playing");
});

test("a game loaded while the page is hidden waits until it is visible", async () => {
  const { page, player, last } = open();
  page.hide();
  await player.load(cartridge());
  assert.equal(last().state, "suspended");
  assert.equal(page.requests.size, 0);
  page.show();
  assert.equal(last().state, "playing");
});

// A file whose bytes arrive when the test says so.
function slowFile(mark) {
  let deliver;
  const bytes = new Promise(done => { deliver = () => done(cartridge(mark).buffer); });
  return { file: { name: "slow.a78", size: 64, arrayBuffer: () => bytes }, deliver };
}

test("a second load while the first is pending wins", async () => {
  const { player, last } = open();
  const first = slowFile(1);
  const second = slowFile(2);
  const one = player.load(first.file);
  const two = player.load(second.file);
  second.deliver();
  await two;
  first.deliver();
  await one;
  assert.deepEqual(fakeCore.loads, [2]);
  assert.equal(last().state, "playing");
});

test("destroy during a load starts nothing", async () => {
  const { page, player, states } = open();
  const slow = slowFile(1);
  const pending = player.load(slow.file);
  player.destroy();
  const seen = states.length;
  slow.deliver();
  await pending;
  await settle();
  assert.deepEqual(fakeCore.loads, []);
  assert.equal(page.requests.size, 0);
  assert.equal(states.length, seen, "no state after destroy");
});

test("destroy while the first host is starting terminates it and does not install it", async () => {
  pendingGate.created = 0;
  pendingGate.terminated = 0;
  pendingGate.ready = null;
  pendingGate.release = null;
  const page = installPage();
  const player = createPlayer(page.canvas, {
    assetBase,
    files: {
      ...hostFiles,
      workerHost: new URL("fake-glue/pending-host.mjs", import.meta.url).href,
    },
    legacyIndexedDB: null,
  });

  const pending = player.load(cartridge());
  await settle();
  assert.equal(pendingGate.created, 1, "the host was not created");

  // destroy() runs while ensureHost is still awaiting `ready`.
  player.destroy();
  pendingGate.release();
  await pending;
  await settle();

  assert.equal(pendingGate.created, 1);
  assert.equal(pendingGate.terminated, 1, "the pending host was terminated exactly once");
  assert.equal(page.listeners(), 0);
});

test("destroy leaves nothing behind and later calls do nothing", async () => {
  const { page, player, states } = await playing();
  player.destroy();
  player.destroy();
  const seen = states.length;
  await player.load(cartridge());
  player.pause();
  player.resume();
  player.reset();
  player.setMuted(true);
  page.hide();
  page.show();
  await settle();
  assert.equal(states.length, seen);
  assert.equal(page.listeners(), 0);
  assert.equal(page.observers, 0);
  assert.equal(page.requests.size, 0);
  assert.equal(page.contexts.length, 1);
  assert.equal(page.contexts[0].state, "closed");
  assert.equal(fakeCore.destroyed, 1);
});

test("a second mount after destroy starts clean", async () => {
  // A destroyed player must leave its page clean enough for a new mount, which
  // is the release folder's repeated-mount contract (D16-13).
  const first = await playing();
  first.player.destroy();
  await settle();
  assert.equal(first.page.listeners(), 0);
  assert.equal(first.page.observers, 0);
  assert.equal(first.page.requests.size, 0);

  const second = open();
  await second.player.load(cartridge(2));
  await settle();
  second.page.ticks(3);
  assert.equal(second.last().state, "playing");
  assert.equal(second.last().system, "a78");
  assert.equal(second.last().saveDevice, null);
  const seen = second.states.length;
  second.player.destroy();
  second.player.destroy();
  await settle();
  assert.equal(second.states.length, seen, "no state after destroy");
  assert.equal(second.page.listeners(), 0);
  assert.equal(second.page.observers, 0);
  assert.equal(second.page.requests.size, 0);
});

test("with sound blocked the game runs, and resume() from a click retries", async () => {
  const { page, player, last } = await playing({ audioAllowed: false });
  await delay(300);
  assert.equal(last().audioBlocked, true);
  const frames = fakeCore.frames.length;
  page.ticks(5);
  assert.equal(fakeCore.frames.length, frames + 5);
  assert.equal(page.messages.filter(message => message.samples).length, 0);
  page.audioAllowed = true;
  player.resume();
  await settle();
  assert.equal(last().audioBlocked, false);
  page.tick();
  assert.ok(page.messages.some(message => message.samples?.length > 0),
    "no audio chunk reached the worklet after the retry");
});

test("sound that is allowed is never reported blocked while it starts", async () => {
  const { page, player, states } = await playing();
  page.hide();
  await settle();
  page.show();
  await settle();
  player.pause();
  await settle();
  player.resume();
  await settle();
  assert.deepEqual(states.filter(state => state.audioBlocked), []);
});

test("a processor error before the adapter exists is relayed once it does (WR-03)", async () => {
  pendingGate.created = 0;
  pendingGate.audioFailed = 0;
  pendingGate.ready = null;
  pendingGate.release = null;
  const page = installPage();
  const player = createPlayer(page.canvas, {
    assetBase,
    files: {
      ...hostFiles,
      workerHost: new URL("fake-glue/pending-host.mjs", import.meta.url).href,
    },
    legacyIndexedDB: null,
  });

  const pending = player.load(cartridge());
  await settle();
  assert.equal(page.nodes.length, 1, "the worklet node was not built");
  // The worklet throws on its first quantum, before the adapter is ready.
  page.nodes[0].onprocessorerror();
  assert.equal(pendingGate.audioFailed, 0, "the relay ran before the host existed");
  pendingGate.release();
  await pending;
  await settle();
  assert.equal(pendingGate.audioFailed, 1, "the early error was dropped");
  player.destroy();
});

test("a game loaded into a detached canvas lays out once it is attached", async () => {
  const { page, player, last } = open();
  const box = page.canvas.parentElement;
  page.canvas.parentElement = null;
  await player.load(cartridge());
  await settle();
  const frames = fakeCore.frames.length;
  page.ticks(3);
  assert.equal(fakeCore.frames.length, frames + 3, "the loop keeps running");
  page.canvas.parentElement = box;
  page.tick();
  assert.deepEqual([page.canvas.width, page.canvas.height], [638, 372]);
  assert.equal(last().state, "playing");
});

test("a canvas unmounted, reloaded and moved to a new box follows the new one", async () => {
  const { page, player } = await playing();
  page.canvas.parentElement = null;
  page.ratio(2);
  await player.load(cartridge(2));
  await settle();
  page.ticks(2);
  assert.equal(page.requests.size, 1);
  page.canvas.parentElement = { getBoundingClientRect: () => ({ width: 5, height: 3 }) };
  page.tick();
  assert.deepEqual([page.canvas.width, page.canvas.height], [7, 4]);
  assert.equal(page.observers, 2, "the new box and the body");
});

test("a trap while running is reported and the next load gets a new core", async () => {
  const { page, player, last } = await playing();
  fakeCore.trap = "advance";
  page.tick();
  assert.deepEqual([last().state, last().code, last().detail], ["error", "failed", "stopped"]);
  assert.equal(page.requests.size, 0);
  fakeCore.trap = null;
  await player.load(cartridge(2));
  assert.equal(last().state, "playing");
  assert.equal(fakeCore.created, 2);
});

test("a trap while loading is a startup failure, not a stuck load", async () => {
  const { player, last } = open();
  fakeCore.trap = "load";
  await assert.rejects(player.load(cartridge()), { code: "failed", detail: "startup" });
  assert.deepEqual([last().state, last().detail], ["error", "startup"]);
  fakeCore.trap = null;
  await player.load(cartridge(2));
  assert.equal(last().state, "playing");
  assert.equal(fakeCore.created, 2);
});

test("something that is not a file is refused before loading starts", async () => {
  const { player, states, last } = open();
  for (const source of [null, undefined, {}]) {
    await assert.rejects(player.load(source), { code: "failed", detail: "unreadable" });
    assert.equal(last().state, "error");
  }
  assert.ok(states.every(state => state.state !== "loading"));
});

// onState is the host's code, so it may throw or call back into the player.
function reacting(react) {
  const page = installPage();
  let player = null;
  player = createPlayer(page.canvas, { assetBase, files: hostFiles, onState: state => react(state, player) });
  return { page, player };
}

test("an onState that throws does not freeze the game", async () => {
  const { page, player } = reacting(({ state }) => {
    if (state === "playing") throw new Error("host bug");
  });
  await assert.rejects(player.load(cartridge()), /host bug/);
  page.ticks(3);
  assert.equal(fakeCore.frames.length, 3);
});

test("an onState that destroys the player leaves no frame scheduled", async () => {
  const { page, player } = reacting(({ state }, self) => {
    if (state === "playing") self.destroy();
  });
  await player.load(cartridge());
  assert.equal(page.requests.size, 0);
  page.tick();
});

const resets = () => fakeCore.frames.filter(buttons => buttons === RESET).length;

test("reset() holds the console Reset switch for 6 frames", async () => {
  const { page, player } = await playing();
  player.reset();
  page.ticks(12);
  assert.equal(resets(), 6);
  assert.equal(fakeCore.frames.at(-1), 0);
  assert.equal(fakeCore.loads.length, 1, "the cartridge was not reloaded");
});

test("reset() while paused takes effect on resume", async () => {
  const { page, player, last } = await playing();
  player.pause();
  player.reset();
  assert.equal(last().state, "paused");
  assert.equal(resets(), 0);
  player.resume();
  page.ticks(12);
  assert.equal(resets(), 6);
});

// ---- Region, SaveKey and console switches --------------------------------

test("a load reports the system, region, save device, SaveKey, high score and geometry", async () => {
  const { player, last } = open();
  const result = await player.load(cartridge());
  assert.equal(result.system, "a78");
  assert.equal(result.region, "ntsc");
  assert.equal(result.regionSource, "header");
  assert.equal(result.saveDevice, null);
  assert.equal(result.saveKey, "off");
  assert.equal(result.highScore, null);
  assert.deepEqual(result.geometry, { width: 4, height: 2, parNum: 6, parDen: 7 });
  const state = last();
  for (const field of ["system", "region", "regionSource", "saveDevice", "saveKey", "highScore"]) {
    assert.equal(state[field], result[field], field);
  }
  assert.deepEqual(state.geometry, result.geometry);
  player.destroy();
});

test("a European Mega Drive cartridge is identified before NTSC playback", async () => {
  const { player } = open();
  const bytes = new Uint8Array(1024);
  bytes.set(new TextEncoder().encode("SEGA"), 0x100);
  bytes.set(new TextEncoder().encode("EUROPE"), 0x1f0);
  await assert.rejects(player.load(asFile("Game.md", bytes)), {
    code: "unsupported", detail: "Mega Drive PAL",
  });
  player.destroy();
});

test("a PAL cartridge selects the PAL play configuration", async () => {
  const { player } = open();
  const result = await player.load(palCartridge());
  assert.equal(result.region, "pal");
  assert.equal(result.regionSource, "header");
  assert.equal(fakeCore.profile, "muhtari-pal-v1");
  assert.equal(fakeCore.configuration, "muhtari-pal-play");
  player.destroy();
});

test("a multi-region header defaults to NTSC and the selector overrides it", async () => {
  const { player } = open();
  const result = await player.load(multiRegionCartridge());
  assert.equal(result.region, "ntsc");
  assert.equal(result.regionSource, "header");
  assert.equal(fakeCore.configuration, "muhtari-ntsc-play");
  await player.setRegion("pal");
  assert.equal(fakeCore.profile, "muhtari-pal-v1");
  assert.equal(fakeCore.configuration, "muhtari-pal-play");
  assert.deepEqual(fakeCore.loads, [1, 1], "the same bytes reloaded");
  player.destroy();
});

test("an explicit region on a .a78 reports a selected source", async () => {
  const { player } = open();
  const result = await player.load(cartridge(), { region: "pal" });
  assert.equal(result.region, "pal");
  assert.equal(result.regionSource, "selected");
  assert.equal(fakeCore.profile, "muhtari-pal-v1");
  player.destroy();
});

test("a headerless .bin needs an explicit region and reads no header", async () => {
  const { player } = open();
  const file = asFile("game.bin", binCartridge());
  await assert.rejects(player.load(file), { code: "region", detail: "choose NTSC or PAL" });
  assert.equal(fakeCore.loads.length, 0, "no cartridge loaded before the choice");
  const result = await player.load(file, { region: "pal", headerless: true });
  assert.equal(result.system, "a78");
  assert.equal(result.region, "pal");
  assert.equal(result.regionSource, "prompt");
  assert.equal(result.saveKey, "off", "byte 58 was not read as a header");
  assert.equal(fakeCore.profile, "muhtari-pal-v1");
  assert.equal(fakeCore.configuration, "muhtari-pal-play");
  player.destroy();
});

test("auto keeps a headerless image's region", async () => {
  const { player } = open();
  await player.load(asFile("game.bin", binCartridge()), { region: "ntsc", headerless: true });
  const loads = fakeCore.loads.length;
  await player.setRegion("auto");
  assert.equal(fakeCore.loads.length, loads, "auto did not reload");
  player.destroy();
});

test("declared, attached and HSC-only cartridges report their save device", async () => {
  const { player } = open();
  const declared = await player.load(saveKeyCartridge());
  assert.equal(declared.saveKey, "declared");
  assert.equal(declared.saveDevice, "savekey");
  assert.equal(declared.highScore, null);
  assert.equal(fakeCore.configuration, "muhtari-ntsc-play-savekey");

  const attached = await player.load(cartridge(2), { saveKey: true });
  assert.equal(attached.saveKey, "attached");
  assert.equal(attached.saveDevice, "savekey");
  assert.equal(fakeCore.configuration, "muhtari-ntsc-play-savekey");

  const off = await player.load(cartridge(3));
  assert.equal(off.saveKey, "off");
  assert.equal(off.saveDevice, null);
  assert.equal(fakeCore.configuration, "muhtari-ntsc-play");

  const hsc = await player.load(hscCartridge(4));
  assert.equal(hsc.saveKey, "off");
  assert.equal(hsc.saveDevice, "hsc");
  assert.equal(hsc.highScore, "unsupported");
  assert.equal(fakeCore.configuration, "muhtari-ntsc-play");
  player.destroy();
});

test("a declared SaveKey stays declared when the toggle is off", async () => {
  const { player } = open();
  const result = await player.load(saveKeyCartridge(), { saveKey: false });
  assert.equal(result.saveKey, "declared");
  assert.equal(fakeCore.configuration, "muhtari-ntsc-play-savekey");
  player.destroy();
});

test("setSwitch sets and clears the console bits", async () => {
  const { page, player } = await playing();
  const sent = () => { page.tick(); return fakeCore.frames.at(-1); };
  player.setSwitch("pause", true);
  assert.equal(sent(), 1 << 18);
  player.setSwitch("pause", false);
  assert.equal(sent(), 0);
  player.setSwitch("select", true);
  assert.equal(sent(), 1 << 17);
  player.setSwitch("select", false);
  player.setSwitch("reset", true);
  assert.equal(sent(), 1 << 16);
  player.setSwitch("reset", false);
  assert.equal(sent(), 0);
  player.destroy();
});

test("setDifficulty sets and clears the two difficulty bits", async () => {
  const { page, player } = await playing();
  const sent = () => { page.tick(); return fakeCore.frames.at(-1); };
  player.setDifficulty("left", true);
  assert.equal(sent(), 1 << 19);
  player.setDifficulty("right", true);
  assert.equal(sent(), (1 << 19) | (1 << 20));
  player.setDifficulty("left", false);
  assert.equal(sent(), 1 << 20);
  player.setDifficulty("right", false);
  assert.equal(sent(), 0);
  player.destroy();
});

test("a difficulty switch survives a suspend and resume", async () => {
  // halt() clears the momentary console bits; the physical switches stay set
  // so the resumed game matches the page's A/B toggles (WR-01).
  const { page, player } = await playing();
  player.setDifficulty("left", true);
  page.tick();
  assert.equal(fakeCore.frames.at(-1), 1 << 19);
  page.hide();
  await settle();
  page.show();
  await settle();
  page.tick();
  assert.equal(fakeCore.frames.at(-1), 1 << 19, "the switch is still A");
  player.destroy();
});

test("setRegion and setSaveKey reload the retained cartridge bytes", async () => {
  const { player } = open();
  await player.load(cartridge());
  assert.deepEqual(fakeCore.loads, [1]);
  await player.setRegion("pal");
  assert.deepEqual(fakeCore.loads, [1, 1]);
  assert.equal(fakeCore.configuration, "muhtari-pal-play");
  await player.setSaveKey(true);
  assert.deepEqual(fakeCore.loads, [1, 1, 1]);
  assert.equal(fakeCore.configuration, "muhtari-pal-play-savekey");
  player.destroy();
});

test("console switches do nothing for a NES game", async () => {
  const page = installPage();
  const player = createPlayer(page.canvas, { assetBase, files: hostFiles });
  await player.load(nesCartridge());
  await settle();
  page.ticks(2);
  player.setSwitch("pause", true);
  player.setDifficulty("left", true);
  page.tick();
  assert.equal(fakeCore.frames.at(-1), 0);
  player.destroy();
});

test("a 7800 difficulty switch does not leak into a NES game", async () => {
  // The Nesturbator profile accepts bits 0-15 only, so a difficulty bit left
  // set on a previous 7800 game would halt a NES game (CR-01).
  const { page, player, last } = await playing();
  player.setDifficulty("left", true);
  page.tick();
  assert.equal(fakeCore.frames.at(-1), 1 << 19);
  await player.load(nesCartridge());
  await settle();
  page.ticks(2);
  assert.equal(last().state, "playing");
  assert.equal(fakeCore.frames.at(-1), 0, "the NES frame carries no 7800 switch");
  player.destroy();
});

test("a NES reset power-cycles the cartridge and restores its save", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { player, last } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(8192, 1);
  await player.load(nesCartridge());
  fakeCore.media = savedBytes(8192, 2);
  await player.flushSave();
  fakeCore.loads = [];
  fakeCore.imports = [];
  fakeCore.frames = [];
  await player.reset();
  assert.deepEqual(fakeCore.loads, [1], "the same cartridge reloaded");
  assert.ok(fakeCore.imports.length >= 1, "the save was imported");
  assert.equal(fakeCore.frames.filter(buttons => buttons === RESET).length, 0,
    "no 7800 Reset frame");
  assert.equal(last().state, "playing");
  assert.equal(last().saveState, "restored");
  player.destroy();
});

test("setMuted holds across loads and keeps the ring fed", async () => {
  const { page, player, last } = await playing();
  player.setMuted(true);
  assert.equal(last().muted, true);
  assert.equal(page.contexts[0].gain.gain.value, 0);
  await player.load(cartridge(2));
  await settle();
  page.ticks(2);
  assert.equal(last().muted, true);
  assert.equal(page.contexts[0].gain.gain.value, 0);
  assert.ok(page.messages.some(message => message.samples?.length > 0));
  player.setMuted(false);
  assert.equal(page.contexts[0].gain.gain.value, 1);
});

test("a halted core is reported and another game then loads", async () => {
  const { page, player, last } = await playing();
  fakeCore.halt = true;
  page.tick();
  assert.deepEqual([last().state, last().code, last().detail], ["error", "failed", "stopped"]);
  assert.equal(page.requests.size, 0);
  fakeCore.halt = false;
  await player.load(cartridge(2));
  assert.equal(last().state, "playing");
  assert.equal(last().code, undefined);
});

test("createPlayer refuses an insecure context", () => {
  const page = installPage();
  globalThis.isSecureContext = false;
  assert.throws(() => createPlayer(page.canvas, { assetBase, files: { saveRules } }), { code: "insecure-context" });
});

test("the module does not use the ES module meta object", async () => {
  const source = await readFile(
    new URL("../../examples/browser-player/libfuturo-player.mjs", import.meta.url), "utf8");
  assert.ok(!source.includes("import.meta"));
});

// The fake core is 4x2 with a 6:7 pixel aspect.
test("TV shape is the default and the canvas holds exactly the drawn pixels", async () => {
  const { page } = await playing();
  // 640x480: N = min(floor(480 / 2), floor(640 / (4 * 6 / 7))) = 186.
  assert.deepEqual([page.canvas.width, page.canvas.height], [638, 372]);
  assert.deepEqual([page.canvas.style.width, page.canvas.style.height], ["638px", "372px"]);
  assert.equal(page.canvas.style.imageRendering, "pixelated");
  const draw = page.draws.at(-1);
  assert.deepEqual([draw.width, draw.height, draw.smoothing], [638, 372, false]);
  assert.deepEqual([draw.source.width, draw.source.height], [638, 2]);
});

test("a change of pixel ratio or box size lays the picture out again", async () => {
  const { page, player } = await playing();
  page.box = { width: 10, height: 6 };
  page.resize();
  assert.deepEqual([page.canvas.width, page.canvas.height], [7, 4]);
  page.ratio(2);
  assert.deepEqual([page.canvas.width, page.canvas.height], [17, 10]);
  assert.deepEqual([page.canvas.style.width, page.canvas.style.height], ["8.5px", "5px"]);
  page.ratio(1.5);
  assert.deepEqual([page.canvas.width, page.canvas.height], [14, 8]);
  player.destroy();
});

test("the canvas is moved onto whole device pixels", async () => {
  const { page } = await playing();
  page.origin = { left: 10.3, top: 20.7 };
  page.ratio(1.25);
  assert.equal(page.canvas.style.position, "relative");
  // The offset in device pixels, cut down to 1/64 as Chrome does.
  const moved = side => Math.trunc(parseFloat(page.canvas.style[side]) * 1.25 * 64) / 64;
  // 10.3 * 1.25 = 12.875 and 20.7 * 1.25 = 25.875 both round up.
  assert.equal(moved("left"), 13 - 12.875);
  assert.equal(moved("top"), 26 - 25.875);
  page.origin = { left: 4.4, top: 0 };
  page.window.dispatch("scroll");
  assert.equal(moved("left"), 6 - 5.5);
  page.origin = { left: 4.2, top: 0 }; // 5.25 rounds down
  page.window.dispatch("scroll");
  assert.equal(moved("left"), 5 - 5.25);
});

for (const [when, shift] of [
  ["on the next refresh while playing", page => page.tick()],
  ["when the body changes size while paused", (page, player) => { player.pause(); page.resizeBody(); }],
]) {
  test(`a canvas moved without resizing is aligned again ${when}`, async () => {
    const { page, player } = await playing();
    page.ratio(1.25);
    page.origin = { left: 10.3, top: 20.7 }; // no resize or scroll event
    shift(page, player);
    const moved = side => Math.trunc(parseFloat(page.canvas.style[side]) * 1.25 * 64) / 64;
    assert.equal(moved("left"), 13 - 12.875);
    assert.equal(moved("top"), 26 - 25.875);
    player.destroy();
    assert.equal(page.observers, 0);
  });
}

test("setSharpPixels redraws while paused and holds across loads", async () => {
  const { page, player, last } = await playing();
  player.pause();
  const drawn = page.draws.length;
  player.setSharpPixels(true);
  assert.equal(last().state, "paused");
  assert.equal(page.draws.length, drawn + 1);
  // 640x480: N = min(240, 160) = 160.
  assert.deepEqual([page.canvas.width, page.canvas.height], [640, 320]);
  await player.load(cartridge(2));
  await settle();
  page.tick();
  assert.deepEqual([page.canvas.width, page.canvas.height], [640, 320]);
});

// ---- Save lifecycle -------------------------------------------------------

const A78_EXTENT = 34816;

// A rammed save: the live bytes and the generation a later poll compares with.
const savedBytes = (extent, seed = 1) => Uint8Array.from(
  { length: extent }, (_unused, index) => (index * 7 + seed) & 0xff);

function makeStore(rows = []) {
  const entries = new Map();
  const writes = [];
  const keyOf = key => JSON.stringify([key.namespace, key.contentSha256, key.kind, key.slot]);
  for (const row of rows) entries.set(keyOf(row), structuredClone(row));
  return {
    entries, writes,
    failNextRead: false,
    uncertainNextWrite: false,
    keyOf,
    async read(key) {
      if (this.failNextRead) {
        this.failNextRead = false;
        throw Object.assign(new Error("injected store failure"), { code: "unavailable" });
      }
      return entries.get(keyOf(key)) ?? null;
    },
    async write(key, record, expectedRevision) {
      const id = keyOf(key);
      const current = entries.get(id) ?? null;
      writes.push({ key, record, expectedRevision });
      if (this.uncertainNextWrite) {
        this.uncertainNextWrite = false;
        throw Object.assign(new Error("injected uncertain write"), { code: "uncertain" });
      }
      if ((current?.revision ?? null) !== (expectedRevision ?? null)) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      entries.set(id, structuredClone(record));
      return { status: "saved", revision: record.revision };
    },
    async delete(key, revision) {
      const id = keyOf(key);
      const current = entries.get(id) ?? null;
      if (!current || current.revision !== revision) {
        throw Object.assign(new Error("conflict"), { code: "conflict" });
      }
      entries.delete(id);
      return { deleted: true };
    },
  };
}

// One exclusive writer per name, like the Web Locks API with ifAvailable.
function makeLocks() {
  const held = new Set();
  const events = [];
  return {
    events, held,
    async request(name) {
      if (held.has(name)) {
        events.push({ event: "busy", name });
        return null;
      }
      held.add(name);
      events.push({ event: "acquire", name });
      return {
        release() {
          if (!held.delete(name)) return;
          events.push({ event: "release", name });
          fakeCore.events.push("lock_release");
        },
      };
    },
  };
}

function nesCartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."NES\x1A"].map(letter => letter.charCodeAt(0)), 0);
  bytes[63] = mark;
  return bytes;
}

function openSaved({ store, lock, saveIntervalMs = 5, onState, saveRulesUrl = saveRules } = {}) {
  const page = installPage();
  const states = [];
  const player = createPlayer(page.canvas, {
    assetBase,
    files: { ...hostFiles, saveRules: saveRulesUrl },
    onState: state => {
      states.push(state);
      onState?.(state);
    },
    saveStore: store,
    saveLock: lock,
    legacyIndexedDB: null,
    saveIntervalMs,
  });
  return { page, player, states, last: () => states.at(-1) };
}

// The save key is the whole cartridge's hash, not the payload's.
async function seededRow(content, payload, saveFormat, extent,
  committedAt = "2026-12-18T00:00:00.000Z") {
  const key = saveKey("libfuturo", await sha256Hex(content));
  return createSaveRecord({
    key, payload, saveFormat, extentBytes: extent,
    provenance: { coreId: "nesturbator" }, committedAt,
  });
}

test("NES timing follows the NES 2.0 header or the legacy region tag", async () => {
  const { player } = open();
  const bytes = nesCartridge();
  const file = () => asFile("Game (Europe).nes", bytes);
  try {
    assert.equal((await player.load(file())).region, "pal");
    assert.equal(fakeCore.profile, "nesturbator-pal-v1");
    bytes[7] = 8;
    assert.equal((await player.load(file())).region, "ntsc");
    bytes[12] = 1;
    assert.equal((await player.load(asFile("Game.nes", bytes))).region, "pal");
  } finally {
    player.destroy();
  }
});

test("a NES battery game stores 8192 bytes under its own format and provenance", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { player } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(8192, 1);
  const result = await player.load(nesCartridge());
  assert.equal(result.saveState, "fresh");
  assert.equal(result.saveFormat, "nesturbator-save-ram-v1");
  assert.equal(player.importExtent(), 8192, "the page can check a file before reading it");
  fakeCore.media = savedBytes(8192, 2);
  await player.flushSave();
  const record = store.writes.at(-1).record;
  assert.equal(record.extentBytes, 8192);
  assert.equal(record.saveFormat, "nesturbator-save-ram-v1");
  assert.equal(record.provenance.coreId, "nesturbator");
  assert.equal(record.provenance.apiRevision, 1);
  assert.equal(record.provenance.behaviourRevision, 26);
  player.destroy();
});

test("a stored save is imported before the first advance and it is restored", async () => {
  const saved = savedBytes(A78_EXTENT, 3);
  const store = makeStore([
    await seededRow(cartridge(1), saved, "muhtari-battery-v1", A78_EXTENT),
  ]);
  const locks = makeLocks();
  const { page, player, last } = openSaved({ store, lock: locks.request });
  fakeCore.media = new Uint8Array(A78_EXTENT); // the fresh session's live bytes
  fakeCore.events = [];

  const result = await player.load(cartridge());
  assert.equal(result.saveState, "restored");
  assert.equal(last().saveState, "restored");
  assert.equal(last().saveNotice, null);
  // The import happens between load and the first advance.
  assert.deepEqual(fakeCore.events.filter(event => event === "advance"), []);
  assert.equal(fakeCore.events.includes("media_import"), true);
  page.tick();
  const order = fakeCore.events;
  assert.ok(order.lastIndexOf("media_import") < order.indexOf("advance"));
  assert.deepEqual(Array.from(fakeCore.imports.at(-1).bytes), Array.from(saved));
  player.destroy();
});

test("the first committed record carries the bridge provenance", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { page, player, last } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  assert.equal(last().saveState, "fresh");

  fakeCore.media = savedBytes(A78_EXTENT, 2);
  assert.deepEqual(await player.flushSave(), { ok: true });
  const record = store.writes.at(-1).record;
  assert.deepEqual(record.provenance, {
    coreId: "muhtari",
    coreVersion: "0.18.2",
    buildId: "libfuturo-test-build",
    profileId: "muhtari-ntsc-v2",
    configurationId: "muhtari-ntsc-play",
    apiRevision: 8,
    behaviourRevision: 9,
    moduleVersion: "0.10.0",
  });
  assert.equal(record.saveFormat, "muhtari-battery-v1");
  assert.equal(record.extentBytes, A78_EXTENT);
  assert.deepEqual(Array.from(record.payload), Array.from(fakeCore.media));
  player.destroy();
});

test("a rejected store read still plays and reports unavailable", async () => {
  const store = makeStore();
  store.failNextRead = true;
  const locks = makeLocks();
  const { page, player, last } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  const result = await player.load(cartridge());
  assert.equal(result.saveState, "unavailable");
  assert.equal(last().state, "playing");
  const frames = fakeCore.frames.length;
  page.ticks(2);
  assert.equal(fakeCore.frames.length, frames + 2, "playback is independent of storage");
  player.destroy();
});

test("a throwing default store is unavailable and never blocks playback", async () => {
  const lock = makeLocks();
  const previous = globalThis.indexedDB;
  globalThis.indexedDB = { open() { throw new Error("storage is broken"); } };
  try {
    const page = installPage();
    const states = [];
    const player = createPlayer(page.canvas, {
      assetBase, files: hostFiles, onState: state => states.push(state),
      saveLock: lock.request, saveIntervalMs: 5,
    });
    fakeCore.media = savedBytes(A78_EXTENT, 1);
    const result = await player.load(cartridge());
    assert.equal(result.saveState, "unavailable");
    const frames = fakeCore.frames.length;
    page.ticks(2);
    assert.equal(fakeCore.frames.length, frames + 2);
    player.destroy();
  } finally {
    globalThis.indexedDB = previous;
  }
});

test("a refused record is never written over and the session does not save", async () => {
  const saved = savedBytes(A78_EXTENT, 3);
  const row = await seededRow(
    cartridge(1), saved, "muhtari-battery-v1", A78_EXTENT);
  row.payloadDigest = "0".repeat(64); // damaged
  const store = makeStore([row]);
  const before = structuredClone(store.entries.get(store.keyOf(row)));
  const locks = makeLocks();
  const { page, player, last } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 4);
  const result = await player.load(cartridge());
  assert.equal(result.saveState, "refused");
  assert.equal(last().state, "playing");
  fakeCore.media = savedBytes(A78_EXTENT, 5);
  await player.flushSave();
  assert.equal(store.writes.length, 0, "a refused session never writes");
  assert.deepEqual(store.entries.get(store.keyOf(row)), before);
  player.destroy();
});

test("a byte change commits about a second later and a stale generation does not", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { page, player } = openSaved({ store, lock: locks.request, saveIntervalMs: 5 });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());

  fakeCore.media = savedBytes(A78_EXTENT, 9); // the guest wrote
  await delay(40);
  assert.equal(store.writes.length, 1);
  assert.deepEqual(Array.from(store.writes[0].record.payload), Array.from(fakeCore.media));

  fakeCore.generation = 77; // same bytes, new generation: no duplicate write
  await delay(40);
  assert.equal(store.writes.length, 1);
  player.destroy();
});

test("import applies immediately and leaves no duplicate commit", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { page, player, last } = openSaved({ store, lock: locks.request, saveIntervalMs: 5 });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  assert.equal(player.inspectImport(new Uint8Array(3)).reason, "size");

  const imported = savedBytes(A78_EXTENT, 12);
  assert.deepEqual(player.inspectImport(imported), { ok: true, unchanged: false });
  await player.applyImport(imported);
  assert.equal(store.writes.length, 1);
  assert.deepEqual(Array.from(fakeCore.media), Array.from(imported));
  assert.equal(last().state, "playing");

  await delay(40);
  assert.equal(store.writes.length, 1, "the baselines were reset after import");
  player.destroy();
});

test("an identical import is a no-op that adds no history", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { player } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  await player.flushSave();
  const current = store.writes.at(-1).record;
  assert.deepEqual(player.inspectImport(current.payload), { ok: true, unchanged: true });
  assert.deepEqual(await player.applyImport(current.payload), { applied: false, unchanged: true });
  assert.equal(store.writes.length, 1);
  player.destroy();
});

// The parity-floor name is kept: the test still distinguishes a disabled
// session from a failed media copy, now that export reads the main-thread
// mirror instead of copying the core.
test("export distinguishes a disabled session from a failed media copy", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { player } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  const exported = player.exportSave();
  assert.equal(exported.ok, true);
  assert.equal(exported.bytes.length, A78_EXTENT);

  // D-17: the core's live span is no longer readable, but the mirror holds the
  // last completed copy, so the synchronous export still succeeds.
  fakeCore.media = new Uint8Array(3);
  const after = player.exportSave();
  assert.equal(after.ok, true);
  assert.equal(after.bytes.length, A78_EXTENT);
  player.destroy();
  assert.deepEqual(player.exportSave(), { ok: false, reason: "disabled" });
});

test("deleting the stored save reports deleted and never re-renders Saved", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { player, last } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  await player.flushSave();
  assert.equal(last().saveStatus, "saved");

  assert.deepEqual(await player.deleteSave(), { deleted: true });
  assert.equal(store.entries.size, 0);
  assert.equal(last().saveState, "deleted");
  assert.equal(last().saveStatus, "idle");
  assert.equal(last().saveNotice, null);

  // A later state change re-emits the deleted verdict, not "Saved".
  player.pause();
  assert.equal(last().saveState, "deleted");
  assert.equal(last().saveStatus, "idle");
  fakeCore.media = savedBytes(A78_EXTENT, 3);
  await player.flushSave();
  assert.equal(store.writes.length, 1, "a deleted session writes nothing");
  player.destroy();
});

test("a conflict disables saving and keeps the newer row", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { player, last } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  await player.flushSave();
  assert.equal(store.writes.length, 1);

  // Another tab commits a newer revision behind this tab's back.
  const id = store.keyOf(store.writes[0].key);
  const newer = await seededRow(
    cartridge(1), savedBytes(A78_EXTENT, 42), "muhtari-battery-v1", A78_EXTENT);
  store.entries.set(id, structuredClone(newer));

  fakeCore.media = savedBytes(A78_EXTENT, 3);
  await player.flushSave();
  assert.equal(last().saveState, "conflict");
  assert.equal(last().saveStatus, "error");
  assert.equal(store.entries.get(id).revision, newer.revision, "the newer row survives");

  const writes = store.writes.length;
  fakeCore.media = savedBytes(A78_EXTENT, 4);
  await player.flushSave();
  assert.equal(store.writes.length, writes, "saving stays off after a conflict");
  player.destroy();
});

test("an uncertain write says the outcome is unknown and stops writing", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { player, last } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  store.uncertainNextWrite = true;
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  assert.equal((await player.flushSave()).ok, false);
  assert.equal(last().saveStatus, "error");
  assert.match(last().saveNotice, /Couldn't confirm the save/);

  const writes = store.writes.length;
  fakeCore.media = savedBytes(A78_EXTENT, 3);
  await player.flushSave();
  assert.equal(store.writes.length, writes, "saving stays off after an uncertain write");
  player.destroy();
});

test("loading another game flushes the first and neither session is busy", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { player } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  const first = await player.load(cartridge(1));
  assert.equal(first.saveState, "fresh");
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  const second = await player.load(cartridge(2));
  assert.equal(second.saveState, "fresh");
  assert.equal(store.writes.length, 1);
  assert.equal(store.writes[0].record.contentSha256, first.contentSha256);
  const names = new Set(locks.events.map(event => event.name));
  assert.equal(names.size, 2, "two games use two locks");
  const acquired = locks.events.filter(event => event.event === "acquire");
  const released = locks.events.filter(event => event.event === "release");
  assert.ok(released.length >= 1);
  assert.equal(locks.held.size, 1, "only the new game's lock is held");
  assert.equal(acquired.length, 2);
  player.destroy();
});

test("an overlapping load keeps the winning load's save session", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const gatedRules = new URL("./gated-saves.mjs", import.meta.url).href;
  const { page, player, last } = openSaved({
    store, lock: locks.request, saveIntervalMs: 1000, saveRulesUrl: gatedRules,
  });
  fakeCore.media = savedBytes(A78_EXTENT, 1);

  // Hold the first load's content hash until the second load has installed its
  // session, then let the superseded load resume inside decideSave (CR-02).
  let releaseFirst;
  let firstAtGate;
  const firstGate = new Promise(done => { firstAtGate = done; });
  globalThis.__gateSha256 = async bytes => {
    if (bytes[bytes.length - 1] === 1) {
      firstAtGate();
      await new Promise(done => { releaseFirst = done; });
    }
  };
  try {
    const first = player.load(cartridge(1));
    await firstGate;
    const second = await player.load(cartridge(2));
    assert.equal(second.system, "a78");
    releaseFirst();
    await first;
    await settle();
    page.ticks(2);
    assert.equal(last().state, "playing");

    // The surviving session belongs to the second cartridge, so a later write
    // lands under its key rather than the superseded content's key.
    fakeCore.media = savedBytes(A78_EXTENT, 7);
    await player.flushSave();
    assert.equal(store.writes.length, 1);
    assert.equal(store.writes[0].record.contentSha256, second.contentSha256);
  } finally {
    delete globalThis.__gateSha256;
    player.destroy();
  }
});

test("pagehide and a hidden tab each flush the live bytes", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { page, player } = openSaved({ store, lock: locks.request, saveIntervalMs: 1000 });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());

  fakeCore.media = savedBytes(A78_EXTENT, 2);
  page.window.dispatch("pagehide");
  await settle();
  assert.equal(store.writes.length, 1);

  fakeCore.media = savedBytes(A78_EXTENT, 3);
  page.hide();
  await settle();
  assert.equal(store.writes.length, 2);
  page.show();
  player.destroy();
});

test("destroy makes the final save and releases the lock before the core goes", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { page, player } = openSaved({ store, lock: locks.request, saveIntervalMs: 1000 });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await player.load(cartridge());
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  fakeCore.events = [];

  player.destroy();
  await settle();
  assert.equal(store.writes.length, 1);
  assert.equal(fakeCore.destroyed, 1);
  assert.equal(locks.held.size, 0, "the lock was released");
  assert.ok(fakeCore.events.indexOf("lock_release") < fakeCore.events.indexOf("destroy"));
  assert.equal(page.listeners(), 0);
});

test("a restore after play reloads the same game, releases the old lock and is not busy", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const { page, player, last } = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  const result = await player.load(cartridge());
  // One commit creates the current copy plus an earlier copy on the next write.
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  await player.flushSave();
  fakeCore.media = savedBytes(A78_EXTENT, 3);
  await player.flushSave();
  page.tick(); // a positive advance, so an in-place import is no longer legal
  const history = player.listHistory();
  assert.equal(history.length, 1);
  assert.equal(Object.hasOwn(history[0], "payload"), false);
  const releasesBefore = locks.events.filter(event => event.event === "release").length;

  await player.restore(history[0].revision);
  const releasesAfter = locks.events.filter(event => event.event === "release").length;
  assert.ok(releasesAfter > releasesBefore, "the reload released the old lock");
  assert.equal(locks.held.size, 1, "the reload acquired the lock again");
  assert.notEqual(last().saveState, "busy");
  assert.equal(last().saveState, "restored");
  assert.equal(last().state, "playing");
  // The reloaded instance imported before its first advance.
  assert.ok(fakeCore.imports.length >= 1);
  player.destroy();
});

test("a second tab plays but is busy with no writes while the first holds the lock", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const one = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await one.player.load(cartridge());
  const held = locks.held.size;

  const two = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  const result = await two.player.load(cartridge());
  assert.equal(result.saveState, "busy");
  assert.equal(two.last().state, "playing");
  const frames = fakeCore.frames.length;
  two.page.ticks(2);
  assert.equal(fakeCore.frames.length, frames + 2);
  await two.player.flushSave();
  assert.equal(store.writes.length, 0, "the busy tab writes nothing");
  assert.equal(locks.held.size, held);
  one.player.destroy();
  two.player.destroy();
});

test("a busy tab becomes the writer when the first tab goes away", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const one = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await one.player.load(cartridge());

  const two = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  const result = await two.player.load(cartridge());
  assert.equal(result.saveState, "busy");

  one.player.destroy();
  await settle();
  two.page.hide();
  two.page.show();
  await settle();
  assert.notEqual(two.last().saveState, "busy");
  assert.equal(locks.held.size >= 1, true);
  two.player.destroy();
});

test("without Web Locks the session reports unavailable, not another tab", async () => {
  const store = makeStore();
  const { player, last } = openSaved({
    store, lock: async () => ({ unavailable: true }),
  });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  const result = await player.load(cartridge());
  assert.equal(result.saveState, "unavailable");
  assert.equal(last().saveNotice, "Saves are unavailable in this browser.");
  assert.notEqual(last().saveState, "busy");
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  await player.flushSave();
  assert.equal(store.writes.length, 0, "an unavailable session writes nothing");
  player.destroy();
});

test("the tab that becomes the writer autosaves a later byte change", async () => {
  const store = makeStore();
  const locks = makeLocks();
  const one = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  await one.player.load(cartridge());

  const two = openSaved({ store, lock: locks.request });
  fakeCore.media = savedBytes(A78_EXTENT, 2);
  const result = await two.player.load(cartridge());
  assert.equal(result.saveState, "busy");

  // Tab one's own bytes are back, so its final flush writes nothing.
  fakeCore.media = savedBytes(A78_EXTENT, 1);
  one.player.destroy();
  await settle();
  two.page.hide();
  two.page.show();
  await settle();
  assert.notEqual(two.last().saveState, "busy");
  assert.equal(two.last().saveNotice, "Saving is on again.");

  // No manual flush: the hand-off must have armed the autosave timer.
  fakeCore.media = savedBytes(A78_EXTENT, 7);
  await delay(40);
  assert.equal(store.writes.length, 1, "the new writer did not autosave");
  assert.deepEqual(Array.from(store.writes[0].record.payload), Array.from(fakeCore.media));
  two.player.destroy();
});
