// SPDX-License-Identifier: Apache-2.0
// What the player does when it is left, paused, reset, muted, reloaded and
// destroyed, against a fake page and a fake core.
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { setTimeout as delay } from "node:timers/promises";

import { createPlayer } from "../../examples/browser-player/libfuturo-player.mjs";
import { installPage, settle } from "./fake-dom.mjs";

const RESET = 1 << 16;
const assetBase = new URL("fake-glue/", import.meta.url).href;

// A cartridge whose last byte names it.
function cartridge(mark = 1) {
  const bytes = new Uint8Array(64);
  bytes.set([..."ATARI7800"].map(letter => letter.charCodeAt(0)), 1);
  bytes[63] = mark;
  return bytes;
}

function open(options) {
  const page = installPage(options);
  const states = [];
  const player = createPlayer(page.canvas, { assetBase, onState: state => states.push(state) });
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
    leave(page);
    await settle();
    assert.equal(last().state, "suspended");
    assert.equal(last().audioBlocked, false);
    assert.equal(page.requests.size, 0, "the loop stopped");
    assert.equal(page.contexts[0].state, "suspended");
    assert.deepEqual(page.contexts[0].options, { sampleRate: 48000, latencyHint: "interactive" });
    assert.ok(flushes(page) > flushed, "queued sound was dropped");

    page.now += 60000;
    back(page);
    await settle();
    assert.equal(last().state, "playing");
    assert.equal(page.contexts[0].state, "running");
    page.tick();
    assert.equal(fakeCore.frames.length, frames + 1, "one frame, not a burst");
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

test("with sound blocked the game runs, and resume() from a click retries", async () => {
  const { page, player, last } = await playing({ audioAllowed: false });
  await delay(300);
  assert.equal(last().audioBlocked, true);
  const frames = fakeCore.frames.length;
  page.ticks(5);
  assert.equal(fakeCore.frames.length, frames + 5);
  assert.equal(page.messages.filter(message => message.push).length, 0);
  page.audioAllowed = true;
  player.resume();
  await settle();
  assert.equal(last().audioBlocked, false);
  page.tick();
  assert.equal(page.messages.at(-1).push.length, 800);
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
  player = createPlayer(page.canvas, { assetBase, onState: state => react(state, player) });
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
  assert.ok(page.messages.at(-1).push);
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
  assert.throws(() => createPlayer(page.canvas, { assetBase }), { code: "insecure-context" });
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
