// SPDX-License-Identifier: Apache-2.0
// Page stories for the real shipped page. Each story mounts
// examples/browser-player/index.html in an iframe and asserts what the player
// sees. Only the core is faked (see ../harness/fake-core.mjs); the page, its
// modules, CSS and DOM are the real ones.
import { expect } from "storybook/test";

import { makeCartridge } from "../../harness/fixtures.mjs";
import { harnessFor, mountPage, waitFor } from "../../harness/page-frame.mjs";

export default {
  title: "Pages/Player",
  parameters: {
    layout: "fullscreen",
    animation: false,
    docs: {
      description: {
        component:
          "The shipped FuturoPlayer page, mounted unchanged. The story manifest "
          + "at /player/manifest.json points both core module roles at a deterministic "
          + "fake core, so every state can be asserted without a real cartridge.",
      },
    },
  },
};

// The page's two layouts and the in-game menu are driven by the same real
// controls the player uses; these helpers keep the assertions short.
const menuOpen = page => page.document.querySelector("#menu").hidden === false;
const waitMenu = (page, open) => waitFor(
  () => page.document.querySelector("#menu").hidden !== open,
  { message: `the menu to be ${open ? "open" : "closed"}` },
);

// The one amber primary: any visible control whose fill is the page accent.
const amberPrimaries = page => page
  .visibleElements(".button.primary, .menu-row.primary")
  .filter(element => page.document.defaultView.getComputedStyle(element).backgroundColor
    === "rgb(255, 207, 92)");

// The page polls navigator.getGamepads; a story overrides it on the iframe's own
// window so the real poll sees the mocked pad. A standard pad carries Start at
// index 9 and B at index 1.
const installGamepad = (page, pads) => {
  Object.defineProperty(page.document.defaultView.navigator, "getGamepads", {
    configurable: true,
    value: () => pads,
  });
};
const makePad = ({ start = false, back = false } = {}) => ({
  connected: true,
  mapping: "standard",
  axes: [0, 0],
  buttons: Array.from({ length: 17 }, (_, index) => ({
    pressed: (index === 9 && start) || (index === 1 && back),
  })),
});

// The loaded page is locked to the viewport; only the menu may exceed it.
const expectNoPageScroll = page => {
  const root = page.document.documentElement;
  expect(Math.abs(root.scrollHeight - root.clientHeight)).toBeLessThanOrEqual(1);
  const overflow = page.horizontalOverflow();
  expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth);
};

// Empty state: the launcher column, the accepted file types and one action.
async function closeFromHome(page) {
  const doc = page.document;
  doc.querySelector("#menu-launcher").click();
  await waitFor(() => doc.activeElement?.hasAttribute("data-active-game"));
  const win = doc.defaultView;
  win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "x" }));
  const dialog = doc.querySelector("#quit-screen");
  expect(dialog.open).toBe(true);
  dialog.querySelector(".quit-actions button:last-child").click();
  await waitFor(() => !dialog.open && !doc.querySelector("[data-active-game]"));
}

export const NoGameLoaded = {
  tags: ["job:open-and-play-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    expect(page.document.body.dataset.mode).toBe("launcher");
    expect(page.text("#status"))
      .toBe("");
    const input = page.document.querySelector("#file");
    // Only the systems whose module this payload holds.
    expect(input.accept).toBe(".nes,.a78,.bin");
    expect(page.text("#home-clock")).toMatch(/\d+:\d{2}/);
    expect(page.text('#home-open span:last-child')).toBe("Open a file…");
    expect(page.visible('#home-open')).toBe(true);
    expect(page.visible(".wordmark")).toBe(true);
    expect(page.document.querySelector(".launcher").classList.contains("is-hidden")).toBe(false);
    // No console strip and no black frame before a game.
    expect(page.visible(".rail")).toBe(false);
    expect(page.visible(".screen")).toBe(false);
    expect(page.document.querySelector("#save-panel").hidden).toBe(true);
    expect(amberPrimaries(page)).toHaveLength(0);
    expect(page.document.title).toBe("FuturoPlayer");
    expect(page.text("h1")).toBe("FuturoPlayer");
  },
};

// A loaded NES game: the rail, the picture, and the quiet deck.
export const GameLoaded = {
  tags: ["job:open-and-play-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("game.nes", makeCartridge({ system: "nes", salt: 11 }));
    const status = await page.waitForPlaying();
    expect(status).toMatch(/^Playing/);
    await page.waitForPicture();
    expect(page.centerPixel()).toEqual([255, 207, 92, 255]);
    expect(page.document.body.dataset.mode).toBe("loaded");
    expect(page.text("h1")).toBe("FuturoPlayer");
    expect(page.document.title).toBe("FuturoPlayer");
    expect(page.document.querySelector("#screen").getAttribute("aria-label"))
      .toBe("NES game screen");
    expect(page.visible(".rail")).toBe(true);
    expect(page.box("#pause").height).toBe(44);
    expect(page.box("#quick-save").height).toBe(44);
    expect(page.text("#game-label")).toBe("game");
    // The controller state is the quiet meta line for both systems.
    expect(page.document.querySelector("#rail-meta").hidden).toBe(false);
    expect(page.text("#rail-meta")).toBe("NESNo controller");
    // The launcher leaves the layout; its status line stays for announcements.
    expect(page.document.querySelector(".launcher").classList.contains("is-hidden")).toBe(true);
    expect(page.visible("#quick-shortcuts")).toBe(true);
    expect(page.visible("#save-options")).toBe(false);
    expect(page.document.querySelector("#save-panel").hidden).toBe(true);
    expect(page.document.querySelector("#pause").disabled).toBe(false);
    expect(page.document.querySelector("#fullscreen").disabled).toBe(false);
    expect(page.visible("#region-group")).toBe(false);
    expect(page.visible("#savekey-group")).toBe(false);
    expect(amberPrimaries(page)).toHaveLength(1);
    // No hairline at all once a game runs: the picture is the window, and the
    // rail and deck float over it.
    const rules = [...page.document.querySelectorAll("*")].filter(element => {
      if (!element.getClientRects().length) return false;
      const style = page.document.defaultView.getComputedStyle(element);
      return ["Top", "Right", "Bottom", "Left"].some(side => parseFloat(style[`border${side}Width`]) > 0
        && style[`border${side}Style`] !== "none"
        && style[`border${side}Color`] !== "rgba(0, 0, 0, 0)");
    });
    expect(rules.map(element => element.id || element.className)).toEqual([]);
    expectNoPageScroll(page);
  },
};

// The picture owns the window once a game runs. The rail and deck float over it
// and step back after a couple of seconds of quiet; the pointer, keyboard focus
// and the menu bring them back. Nothing is ever removed from the tab order.
export const ChromeStepsBack = {
  name: "Chrome steps back",
  tags: ["job:open-and-play-a-game", "job:pause-and-open-the-in-game-menu"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("game.nes", makeCartridge({ system: "nes", salt: 71 }));
    await page.waitForPlaying();

    // The chrome greets the load, then steps back while the game runs.
    expect(page.document.body.dataset.chrome).toBe("shown");
    await waitFor(() => page.document.body.dataset.chrome === "hidden", {
      message: "the chrome to step back",
      timeout: 6000,
    });

    // The pointer brings it back.
    page.document.body.dispatchEvent(new PointerEvent("pointermove", { bubbles: true }));
    expect(page.document.body.dataset.chrome).toBe("shown");

    // A keyboard player reaching for a control brings it back too, and the
    // control is still in the tab order while the chrome is hidden.
    page.document.body.dispatchEvent(new PointerEvent("pointermove", { bubbles: true }));
    await waitFor(() => page.document.body.dataset.chrome === "hidden", {
      message: "the chrome to step back again",
      timeout: 6000,
    });
    page.document.querySelector("#pause").focus();
    expect(page.document.body.dataset.chrome).toBe("shown");
    expect(page.document.activeElement).toBe(page.document.querySelector("#pause"));

    const pause = page.document.querySelector("#pause");
    pause.click();
    expect(page.document.body.dataset.chrome).toBe("shown");
    expect(page.visible("#menu")).toBe(false);
    expect(pause.getAttribute("aria-label")).toBe("Resume");
    expect(pause.querySelector("svg").dataset.glyph).toBe("play");
    pause.click();
    await page.waitForPlaying();
    expect(pause.getAttribute("aria-label")).toBe("Pause");
    expect(page.visible("#menu")).toBe(false);
  },
};

// The quick Menu opens the menu, focuses Resume, and Escape returns to the
// picture. Escape also opens the menu from a running game.
export const PauseAndOpenMenu = {
  tags: ["job:pause-and-open-the-in-game-menu"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("menu.nes", makeCartridge({ system: "nes", salt: 12 }));
    await page.waitForPlaying();
    const win = page.document.defaultView;

    const frame = page.document.querySelector("#screen");
    const before = frame.getBoundingClientRect().toJSON();
    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    expect(page.document.activeElement).toBe(page.document.querySelector("#menu-resume"));
    expect(page.text("#menu-action-name")).toBe("Resume");
    expect(page.document.querySelectorAll(".menu-tiles [data-highlighted]")).toHaveLength(1);
    expect(page.text("#pause-clock")).toMatch(/\d+:\d{2}/);
    expect(frame.getBoundingClientRect().toJSON()).toEqual(before);
    expect(page.document.querySelector(".menu-game canvas")).toBeNull();
    expect(page.document.querySelector("#menu-game-mark").dataset.system).toBe("nes");
    expect([...page.document.querySelectorAll("#menu-game-meta span")]
      .map(span => span.textContent)).toContain("NES");
    expect(page.text("#menu-session")).toMatch(/^Played \d+:\d{2}$/);
    expect(page.text("#menu-controller")).toBe("No controller connected.");
    // Exactly one amber primary: Resume replaces the rail's Pause while open.
    expect(amberPrimaries(page)).toHaveLength(1);
    expect(amberPrimaries(page)[0]).toBe(page.document.querySelector("#menu-resume"));
    // Every named control carries its glyph, and a glyph never falls back to the
    // default 300 px SVG box — the size rule has to reach the menu summaries too.
    for (const host of page.document.querySelectorAll("[data-icon]")) {
      const glyph = host.querySelector(":scope > svg");
      expect(glyph, `${host.id || host.className} carries no glyph`).toBeTruthy();
      if (host.getBoundingClientRect().width === 0) continue;
      const box = glyph.getBoundingClientRect();
      // Menu tiles and the game's mark are the places a glyph runs larger.
      const size = host.classList.contains("menu-mark") ? 24
        : host.closest(".pause-utilities, .rail-controls, .quick-actions") || host.id === "menu-favorite" ? 22
        : host.classList.contains("menu-row") ? 30 : 16;
      expect([box.width, box.height], `${host.id || host.className} glyph size`).toEqual([size, size]);
    }

    const favorite = page.document.querySelector("#menu-favorite");
    favorite.setAttribute("aria-pressed", "true");
    favorite.dispatchEvent(new win.Event("pointerenter"));
    expect(favorite.closest(".menu-heading").querySelector("h2").id).toBe("menu-title");
    expect(win.getComputedStyle(favorite.querySelector("span")).opacity).toBe("1");
    expect(page.text("#menu-action-name")).toBe("");
    const star = win.getComputedStyle(favorite.querySelector("svg"));
    expect(star.color).toBe(win.getComputedStyle(favorite).color);
    expect(star.color).not.toBe(win.getComputedStyle(favorite).backgroundColor);
    favorite.setAttribute("aria-pressed", "false");
    favorite.dispatchEvent(new win.Event("pointerleave"));
    expect(page.text("#menu-action-name")).toBe("Resume");

    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, false);
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));

    // Escape opens the menu again from a running game.
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, true);
    page.document.querySelector("#menu-resume").click();
    await waitMenu(page, false);
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));
    expect(frame.getBoundingClientRect().toJSON()).toEqual(before);
  },
};

// Return to launcher tears the running game down and builds a fresh player on
// the next file choice.
export const AudioAcrossGames = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const win = doc.defaultView;
    const level = doc.querySelector("#volume-level");
    const mute = doc.querySelector("#mute");
    const launch = async salt => {
      await page.selectFile("audio.nes", makeCartridge({ system: "nes", salt }));
      await page.waitForPlaying();
    };
    await launch(51);
    level.value = "37";
    level.dispatchEvent(new win.Event("input"));
    mute.click();
    doc.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    await closeFromHome(page);
    await launch(52);
    expect(mute.getAttribute("aria-pressed")).toBe("true");
    expect(level.value).toBe("37");
    mute.click();
    expect(doc.querySelector("#menu-volume").style.getPropertyValue("--level")).toBe("37%");
    level.value = "100";
    level.dispatchEvent(new win.Event("input"));
  },
};

export const ReturnToLauncher = {
  tags: ["job:quit-without-losing-progress"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("return.nes", makeCartridge({ system: "nes", salt: 92 }));
    await page.waitForPlaying();
    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-launcher").click();
    expect(page.document.body.dataset.mode).toBe("launcher");
    expect(page.document.querySelector("#home-resume")).toBeNull();
    const active = page.document.querySelector("#recents li:first-child button");
    expect(active.hasAttribute("data-active-game")).toBe(true);
    expect(active.textContent).toContain("In progress");
    expect(active.querySelector(".recents-meta").textContent).toBe("NES");
    const badge = active.querySelector(".recents-paused");
    expect(badge.querySelector("svg")).toBeNull();
    expect(badge.getBoundingClientRect().bottom).toBeLessThan(active.querySelector(".recents-name").getBoundingClientRect().top);
    active.dispatchEvent(new page.document.defaultView.MouseEvent("contextmenu", { bubbles: true }));
    expect(page.text("#game-options .primary")).toBe("Resume");
    page.document.querySelector('#game-options [data-view="controls"]').click();
    expect(page.visible("#menu-view-controls")).toBe(true);
    page.document.querySelector("#menu-controls-back").click();
    page.document.querySelector("#menu-resume").click();
    await page.waitForPlaying();
    expect(page.text("#game-label")).toBe("return");
    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-launcher").click();
    expect(page.document.body.dataset.mode).toBe("launcher");
    expect(page.visible(".rail")).toBe(false);
    await waitFor(() => page.document.activeElement?.hasAttribute("data-active-game"));
    const win = page.document.defaultView;
    const pad = { ...makePad(), id: "Nintendo Switch Pro Controller" };
    const press = index => {
      for (const pressed of [true, false]) {
        pad.buttons[index].pressed = pressed;
        win.dispatchEvent(new win.CustomEvent("lf:controller", { detail: pad }));
      }
    };
    const dialog = page.document.querySelector("#quit-screen");
    press(3);
    expect(page.text("#quit-title")).toBe("Close return?");
    expect(page.document.activeElement).toBe(dialog.querySelector('[data-action="cancel"]'));
    press(0);
    await waitFor(() => page.document.activeElement?.hasAttribute("data-active-game"));
    press(3);
    press(15);
    press(1);
    await waitFor(() => !dialog.open && !page.document.querySelector("[data-active-game]"));

    // Reopening offers the compatible state before the first advance.
    let restored = false;
    page.document.defaultView.addEventListener("lf:event", event => {
      if (event.detail.type === "state-restored") restored = true;
    });
    await page.selectFile("return.nes", makeCartridge({ system: "nes", salt: 92 }));
    await waitFor(() => page.document.querySelector("#launch-state").open);
    expect(page.document.activeElement.id).toBe("launch-resume");
    expect(page.text("#launch-slot")).toBe("Autosave");
    expect(page.text("#launch-time")).toMatch(/\d+:\d+/);
    expect(page.document.querySelector("#launch-picture img")).toBeTruthy();
    expect(restored).toBe(false);
    press(1);
    await page.waitForPlaying();
    await waitFor(() => restored, { message: "restore on request" });
    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-restore-state").click();
    await waitFor(
      () => page.document.querySelector(".state-restore")?.getAttribute("aria-label") === "Restore state from when you quit",
      { message: "the quit state row" },
    );
    expect(page.text('.state-restore[data-slot="auto"] .state-auto')).toBe("Autosave");

    page.document.querySelector("#menu-resume").click();
    await waitMenu(page, false);
    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    await closeFromHome(page);
    expect(page.document.querySelector("#pending").hidden).toBe(true);
    await waitFor(() => page.document.body.dataset.mode === "launcher", {
      message: "the launcher to return again",
    });

    await page.selectFile("again.nes", makeCartridge({ system: "nes", salt: 93 }));
    await page.waitForPlaying();
    expect(page.document.body.dataset.mode).toBe("loaded");
    expect(page.text("#game-label")).toBe("again");
    restored = false;
    await page.selectFile("return.nes", makeCartridge({ system: "nes", salt: 92 }));
    await waitFor(() => page.document.querySelector("#launch-state").open);
    press(14);
    expect(page.document.activeElement.id).toBe("launch-fresh");
    press(1);
    await page.waitForPlaying();
    expect(restored).toBe(false);
    expect(page.text("#game-label")).toBe("return");
  },
};

export const PlaybackTransport = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("transport.nes", makeCartridge({ system: "nes", salt: 221 }));
    await page.waitForPlaying();
    const doc = page.document;
    const rewind = doc.querySelector("#quick-rewind");
    const forward = doc.querySelector("#quick-forward");
    const key = (button, type) => button.dispatchEvent(new doc.defaultView.KeyboardEvent(type, {
      key: " ", bubbles: true, cancelable: true,
    }));
    await waitFor(() => !rewind.disabled && page.counterRed() > 50);
    const before = page.counterRed();
    key(rewind, "keydown");
    await waitFor(() => page.counterRed() < before - 12);
    key(rewind, "keyup");
    await page.waitForPlaying();
    expect(page.counterRed()).toBeLessThan(before);
    key(forward, "keydown");
    expect(page.text("#rewind-note")).toContain("×2");
    await waitFor(() => page.counterRed() > before);
    key(forward, "keyup");
    expect(page.visible("#rewind-note")).toBe(false);
    expect(doc.activeElement.id).toBe("screen");
    await page.selectFile("transport.a78", makeCartridge({ system: "a78", salt: 222 }));
    await page.waitForPlaying();
    await waitFor(() => rewind.hidden);
    expect(forward.disabled).toBe(false);
  },
};

export const KeyboardShortcutsDuringPlay = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("keys.nes", makeCartridge({ system: "nes", salt: 220 }));
    await page.waitForPlaying();
    const doc = page.document;
    doc.querySelector("#quick-shortcuts").click();
    await waitMenu(page, true);
    expect(page.visible("#menu-controls-text")).toBe(true);
    expect(page.text("#status")).toMatch(/^Paused/);
    const press = key => doc.defaultView.dispatchEvent(new doc.defaultView.KeyboardEvent("keydown", { key }));
    press("Escape");
    press("Escape");
    await page.waitForPlaying();
    press("?");
    await waitMenu(page, true);
    expect(page.visible("#menu-controls-text")).toBe(true);
  },
};

export const LaunchRecovery = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const win = doc.defaultView;
    const load = () => page.selectFile("recovery.nes", makeCartridge({ system: "nes", salt: 218 }));
    await load();
    await page.waitForPlaying();
    doc.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    doc.querySelector("#menu-save-state").click();
    await waitFor(() => page.text("#state-note").startsWith("State saved at "));
    const db = await new Promise((resolve, reject) => {
      const request = win.indexedDB.open("libfuturo-states");
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    const read = db.transaction("states").objectStore("states").getAll();
    const [original] = await new Promise((resolve, reject) => {
      read.onsuccess = () => resolve(read.result);
      read.onerror = () => reject(read.error);
    });
    const bytes = new win.Uint8Array(original.bytes.length);
    const digest = [...new Uint8Array(await win.crypto.subtle.digest("SHA-256", bytes))]
      .map(byte => byte.toString(16).padStart(2, "0")).join("");
    const tx = db.transaction("states", "readwrite");
    const store = tx.objectStore("states");
    store.put({ ...original, slot: "refused", capturedAt: "2098-01-01T00:00:00Z", bytes, digest });
    store.put({ ...original, slot: "damaged", capturedAt: "2099-01-01T00:00:00Z", bytes });
    await new Promise((resolve, reject) => {
      tx.oncomplete = resolve;
      tx.onerror = () => reject(tx.error);
    });
    db.close();
    await load();
    await waitFor(() => doc.querySelector("#launch-state").open);
    expect(page.text("#launch-warning")).toBe("The latest state could not be loaded.");
    doc.querySelector("#launch-resume").click();
    await waitFor(() => page.text("#launch-warning") === "This state could not be restored.");
    expect(page.text("#status")).toMatch(/^Paused/);
    expect(doc.querySelector("#launch-state").open).toBe(true);
    doc.querySelector("#launch-resume").click();
    await page.waitForPlaying();
  },
};

export const QuitWithoutSaveStates = {
  tags: ["job:quit-without-losing-progress"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("quit.a78", makeCartridge({ system: "a78", salt: 87 }));
    await page.waitForPlaying();
    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-launcher").click();
    await waitFor(() => page.document.activeElement?.hasAttribute("data-active-game"));
    const win = page.document.defaultView;
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "x" }));
    expect(page.text("#quit-title")).toBe("Close quit?");
    expect(page.document.activeElement).toBe(page.document.querySelector('#quit-screen [data-action="cancel"]'));
    page.document.querySelector('#quit-screen [data-action="cancel"]').click();
    await waitFor(() => page.document.activeElement?.hasAttribute("data-active-game"));
    await closeFromHome(page);
    await waitFor(() => page.document.body.dataset.mode === "launcher", { message: "the launcher" });
    await waitFor(() => page.document.querySelector(".recents-preview")?.naturalWidth === 480, {
      message: "a pause screenshot for a game without save states",
    });
    expect(page.document.querySelector(".recents-meta span")).toBeNull();
    await page.selectFile("first.a78", makeCartridge({ system: "a78", salt: 88 }));
    await page.waitForPlaying();
    page.document.querySelector("#quick-menu").click();
    page.document.querySelector("#menu-launcher").click();
    await waitFor(() => page.document.activeElement?.hasAttribute("data-active-game"));
    await page.selectFile("second.nes", makeCartridge({ system: "nes", salt: 89 }));
    await page.waitForPlaying();
    expect(page.text("#game-label")).toBe("second");
    expect(menuOpen(page)).toBe(false);
  },
};

// In the browser, a recent entry reopens the picker and the row says so.
export const RecentsInBrowser = {
  tags: ["job:resume-a-recent-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("recent.nes", makeCartridge({ system: "nes", salt: 211 }));
    await page.waitForPlaying();
    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    await closeFromHome(page);
    expect(page.document.querySelector("#pending").hidden).toBe(true);
    await waitFor(() => page.document.body.dataset.mode === "launcher", {
      message: "the launcher to return",
    });

    await waitFor(() => page.document.querySelector("#recents").hidden === false, {
      message: "the recents row",
    });
    expect(page.text("#recents-title")).toBe("Recently played");
    expect(page.text(".recents-name")).toBe("recent");
    await waitFor(() => page.document.querySelector(".recents-preview")?.naturalWidth === 480, {
      message: "the quit-state screenshot",
    });
    expect(page.text(".recents-meta")).toContain("NES");
    expect(page.visible('.recents-state svg[data-glyph="save-state"]')).toBe(true);
    expect(page.document.querySelector(".recents-state").title).toBe("Save state");
    expect(page.text(".recents-state")).toBe("Saved");
    expect(page.document.querySelector(".recents-item").getAttribute("aria-label")).toContain("save state available");
    expect(page.text("#recents-note"))
      .toBe("In the browser, choose the file again to play a recent game.");

    // Clicking a browser entry opens the file picker; spy on the input click so
    // the assertion does not depend on a native dialog.
    let opened = 0;
    const input = page.document.querySelector("#file");
    const original = input.click;
    input.click = () => { opened += 1; };
    try {
      page.document.querySelector(".recents-item").click();
    } finally {
      input.click = original;
    }
    expect(opened).toBe(1);
  },
};

// Reset reloads the same game from the menu and returns to the picture.
export const Reset = {
  tags: ["job:pause-and-open-the-in-game-menu"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("reset.nes", makeCartridge({ system: "nes", salt: 212 }));
    await page.waitForPlaying();
    await page.waitForPicture();
    const before = page.counterRed();

    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-reset").click();
    expect(page.document.activeElement).toBe(page.document.querySelector('#reset-screen [data-action="cancel"]'));
    expect(page.text("#reset-detail")).toBe("Unsaved progress will be lost.");
    page.document.activeElement.click();
    await waitFor(() => page.document.activeElement.id === "menu-reset");
    expect(menuOpen(page)).toBe(true);
    page.document.querySelector("#menu-reset").click();
    page.document.querySelector('#reset-screen [data-action="confirm"]').click();

    await waitMenu(page, false);
    await waitFor(() => page.counterRed() !== before &&
      page.document.activeElement === page.document.querySelector("#screen"), {
      message: "the picture to advance and regain focus after reset",
    });
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));
    expect(page.visible(".rail")).toBe(true);
    expect(page.document.querySelector("#status").textContent).toMatch(/^Playing/);
  },
};

// Game settings and Controls open in the menu; Escape returns to the picture.
export const SettingsAndControls = {
  tags: ["job:pause-and-open-the-in-game-menu", "job:choose-region-or-savekey"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("settings.a78", makeCartridge({ system: "a78", salt: 213 }));
    await page.waitForPlaying();
    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);

    page.document.querySelector("#menu-settings").click();
    expect(page.document.querySelector("#reset")).toBeNull();
    expect(page.visible("#sharp")).toBe(true);
    expect(page.visible("#region-group")).toBe(true);
    expect(page.visible("#savekey-group")).toBe(true);
    expect(page.document.querySelector("#menu-settings").getAttribute("aria-expanded")).toBe("true");

    const fps = page.document.querySelector("#game-fps");
    if (fps.getAttribute("aria-checked") === "false") fps.click();
    expect(page.document.querySelector("#start-fps").getAttribute("aria-checked")).toBe("true");
    expect(page.visible("#fps")).toBe(false);
    // Back returns to the tile row, then Controls opens its own view.
    page.document.querySelector("#menu-settings-back").click();
    page.document.querySelector("#menu-controls").click();
    expect(page.text("#menu-controls-text")).toContain("Arrows move.");

    // Escape goes back one level, then closes the menu.
    const win = page.document.defaultView;
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitFor(() => page.document.querySelector("#menu-view-tiles").hidden === false, {
      message: "Escape to return to the tile row",
    });
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, false);
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));
    try {
      await waitFor(() => /^\d+ FPS$/.test(page.text("#fps")), { message: "a measured frame rate" });
      expect(page.visible("#fps")).toBe(true);
    } finally {
      fps.click();
    }
    expect(page.visible("#fps")).toBe(false);
  },
};

// A refused cartridge names the reason and the next action in the frame, and
// leaves the previous game's stored save intact.
export const RefusedLoad = {
  tags: ["job:fix-a-failed-load"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const good = makeCartridge({ system: "a78", salt: 21 });
    await page.selectFile("good.a78", good);
    await page.waitForPlaying();
    await page.waitForText("#save", "Saved");

    await page.selectFile(
      "refused.a78",
      makeCartridge({ system: "a78", mode: "refuse-load", salt: 22 }),
    );
    const status = await page.waitForText(
      "#status",
      text => text.startsWith("This cartridge is not supported:"),
    );
    expect(status).toContain("this cartridge type is not supported");
    expect(page.document.body.dataset.mode).toBe("refused");
    expect(page.visible("#refusal")).toBe(true);
    expect(page.document.querySelector("#status").getAttribute("role")).toBe("alert");
    expect(page.document.querySelector("#status").classList.contains("error")).toBe(true);
    // The next action is in place and focused.
    expect(page.visible("#refusal-home")).toBe(true);
    expect(page.document.activeElement).toBe(page.document.querySelector("#refusal-home"));
    expect(page.document.querySelector("#save-panel").hidden).toBe(true);
    page.document.querySelector("#refusal-home").click();
    expect(page.document.body.dataset.mode).toBe("launcher");

    // The previous game's save row was not deleted by the refusal.
    await page.selectFile("good.a78", good);
    await page.waitForPlaying();
    await page.waitForText("#save", "Restored your saved game.");
  },
};

// The save line moves through Saving... and then Saved for a battery game.
export const Saving = {
  tags: ["job:save-and-restore-a-state", "job:quit-without-losing-progress"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const recorder = page.recordText("#save");
    try {
      await page.selectFile("saving.a78", makeCartridge({ system: "a78", salt: 31 }));
      await page.waitForPlaying();
      await waitFor(() => recorder.values.includes("Saved"), {
        message: "#save to reach Saved",
      });
      const savingAt = recorder.values.indexOf("Saving...");
      const savedAt = recorder.values.indexOf("Saved");
      expect(savingAt).toBeGreaterThanOrEqual(0);
      expect(savedAt).toBeGreaterThan(savingAt);
      expect(page.text("#save")).toBe("Saved");
    } finally {
      recorder.stop();
    }
  },
};

// Once the page and core are loaded, the game needs no network. The storage
// caveat still says storage is best effort.
export const Offline = {
  tags: ["job:quit-without-losing-progress"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("offline.a78", makeCartridge({ system: "a78", salt: 41 }));
    await page.waitForPlaying();
    await page.waitForPicture();
    const first = page.counterRed();

    // Simulate the network going away after the page and core have loaded: no
    // request can leave the frame, and the loaded game keeps producing frames.
    page.document.defaultView.fetch = () =>
      Promise.reject(new TypeError("offline"));
    expect(page.document.querySelector(".notice-link")).toBeNull();
    await waitFor(() => page.counterRed() !== first, {
      message: "the picture to advance while offline",
    });
    expect(page.text("#status")).toMatch(/^Playing/);
  },
};

// A PAL 7800 cartridge: the region control in Game settings names the header
// choice, and changing it reloads the game and names the selected region.
export const PalRegion = {
  tags: ["job:choose-region-or-savekey"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("pal.a78", makeCartridge({ system: "a78", pal: true, salt: 51 }));
    await page.waitForPlaying();
    await page.waitForPicture();

    page.document.querySelector("#quick-menu").click();
    page.document.querySelector("#menu-settings").click();
    expect(page.visible("#region-group")).toBe(true);
    const select = page.document.querySelector("#region");
    expect(select.disabled).toBe(false);
    expect(select.value).toBe("auto");
    expect(page.text("#region-hint")).toBe("From cartridge: PAL");

    select.value = "ntsc";
    select.dispatchEvent(new Event("change", { bubbles: true }));
    await page.waitForText("#region-hint", "Selected: NTSC");
    expect(page.visible(".rail")).toBe(true);
    expect(page.document.querySelector("#status").textContent).toMatch(/Playing|Paused/);
  },
};

// SaveKey: the toggle reloads the game and the hint says it is on; a cartridge
// that declares SaveKey shows it checked and locked.
export const SaveKeyOn = {
  tags: ["job:choose-region-or-savekey"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("savekey.a78", makeCartridge({ system: "a78", salt: 61 }));
    await page.waitForPlaying();
    page.document.querySelector("#quick-menu").click();
    page.document.querySelector("#menu-settings").click();
    expect(page.visible("#savekey-group")).toBe(true);
    const checkbox = page.document.querySelector("#savekey");
    expect(checkbox.checked).toBe(false);
    expect(checkbox.disabled).toBe(false);

    checkbox.click();
    await page.waitForText("#savekey-hint", "SaveKey is on for this game.");
    expect(checkbox.checked).toBe(true);

    await page.selectFile(
      "declared.a78",
      makeCartridge({ system: "a78", saveKey: true, salt: 62 }),
    );
    await page.waitForText("#savekey-hint", "Declared by the cartridge.");
    expect(page.document.querySelector("#savekey").checked).toBe(true);
    expect(page.document.querySelector("#savekey").disabled).toBe(true);
  },
};

// Full screen: the picture becomes the fullscreen element, so the browser paints
// no chrome around it. Escape is the browser's own exit; headless Chromium does
// not honor it, so the story exits through the API and asserts the return.
export const Fullscreen = {
  tags: ["job:play-full-screen"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("fullscreen.nes", makeCartridge({ system: "nes", salt: 71 }));
    await page.waitForPlaying();
    await page.waitForPicture();
    const button = page.document.querySelector("#fullscreen");
    expect(button.disabled).toBe(false);

    const trusted = await page.trustedClick("#fullscreen");
    if (!trusted) {
      // The catalog path has no trusted user activation; the automated gate
      // runs under Vitest, where the click below is real.
      expect(button.disabled).toBe(false);
      return;
    }
    await waitFor(
      () => page.document.fullscreenElement === page.document.querySelector(".screen"),
      { message: "the screen to enter fullscreen" },
    );
    expect(page.document.fullscreenElement.className).toBe("screen");
    await page.document.exitFullscreen();
    await waitFor(() => page.document.fullscreenElement === null, {
      message: "fullscreen to exit",
    });
  },
};

// A connected controller is shown quietly in the rail and the menu; the
// keyboard path stays complete.
export const ControllerConnected = {
  tags: ["job:connect-a-controller"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    installGamepad(page, [makePad()]);
    await page.selectFile("pad.nes", makeCartridge({ system: "nes", salt: 201 }));
    await page.waitForPlaying();
    await waitFor(() => page.text("#rail-meta").endsWith("Controller"), {
      message: "the rail to show the controller",
    });

    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    expect(page.text("#menu-controller"))
      .toBe("Controller connected. Home opens this menu.");

    // Escape still opens and closes the menu with a controller connected.
    const win = page.document.defaultView;
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, false);
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, true);
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, false);
  },
};

// No controller: the rail and menu say so plainly, and the keyboard still opens
// the menu.
export const ControllerDisconnected = {
  tags: ["job:connect-a-controller"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    installGamepad(page, []);
    await page.selectFile("nopad.nes", makeCartridge({ system: "nes", salt: 202 }));
    await page.waitForPlaying();
    await waitFor(() => page.text("#rail-meta").endsWith("No controller"), {
      message: "the rail to show no controller",
    });

    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    expect(page.text("#menu-controller")).toBe("No controller connected.");

    const win = page.document.defaultView;
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, false);
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));
  },
};

// Start stays in the game. Home opens the menu; B closes it; Escape still works.
export const ControllerHomeOpensMenu = {
  tags: ["job:connect-a-controller", "job:pause-and-open-the-in-game-menu"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const pad = makePad();
    installGamepad(page, [pad]);
    await page.selectFile("start.nes", makeCartridge({ system: "nes", salt: 203 }));
    await page.waitForPlaying();

    pad.buttons[9].pressed = true;
    await page.waitForPicture();
    await new Promise(resolve => page.document.defaultView.requestAnimationFrame(resolve));
    expect(menuOpen(page)).toBe(false);
    pad.buttons[9].pressed = false;
    pad.buttons[16].pressed = true;
    await new Promise(resolve => page.document.defaultView.requestAnimationFrame(resolve));
    pad.buttons[16].pressed = false;
    await waitMenu(page, true);
    expect(page.document.activeElement).toBe(page.document.querySelector("#menu-resume"));

    pad.buttons[1].pressed = true;
    await waitMenu(page, false);
    pad.buttons[1].pressed = false;
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));

    const win = page.document.defaultView;
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, true);
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, false);
  },
};

export const SwitchProMenu = {
  tags: ["job:connect-a-controller", "job:pause-and-open-the-in-game-menu"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const pad = { ...makePad(), id: "Nintendo Switch Pro Controller" };
    const win = page.document.defaultView;
    const send = () => win.dispatchEvent(new win.CustomEvent("lf:controller", { detail: pad }));
    const press = index => {
      pad.buttons[index].pressed = true;
      send();
      pad.buttons[index].pressed = false;
      send();
    };
    const captures = [];
    const captureModes = [];
    win.lfControllerCapture = active => captureModes.push(active);
    win.lfSaveScreenshot = async png => { captures.push(png); return true; };
    pad.buttons[17] = { pressed: false };
    await page.selectFile("Adventures of Lolo (Europe).nes", makeCartridge({ system: "nes", salt: 204 }));
    await page.waitForPlaying();
    send();
    expect(captureModes).toEqual([true]);
    const body = page.document.body;
    body.dispatchEvent(new win.PointerEvent("pointermove", { bubbles: true }));
    expect(body.dataset.chrome).toBe("shown");
    press(2);
    expect(body.dataset.chrome).toBe("hidden");
    expect(win.getComputedStyle(page.document.querySelector(".rail")).opacity).toBe("0");
    expect(win.getComputedStyle(page.document.querySelector(".deck")).opacity).toBe("0");
    body.dispatchEvent(new win.PointerEvent("pointermove", { bubbles: true }));
    send();
    expect(body.dataset.chrome).toBe("shown");
    pad.buttons[20] = { pressed: false };
    const mute = page.document.querySelector("#mute");
    press(20);
    expect(mute.getAttribute("aria-pressed")).toBe("true");
    expect(page.document.querySelector("#volume-note").style.getPropertyValue("--level")).toBe("0%");
    expect(page.document.querySelector("#volume-note [data-glyph=muted]")).toBeTruthy();
    expect(page.text("#volume-note")).toBe("");
    press(20);
    expect(mute.getAttribute("aria-pressed")).toBe("false");
    pad.buttons[20].pressed = true;
    send();
    press(14);
    pad.buttons[20].pressed = false;
    send();
    expect(page.document.querySelector("#volume-level").value).toBe("99");
    const volumeNote = page.document.querySelector("#volume-note");
    expect(volumeNote.textContent).toBe("99%");
    press(14);
    expect(volumeNote.textContent).toBe("98%");
    press(15);
    expect(volumeNote.textContent).toBe("99%");
    expect(volumeNote.style.getPropertyValue("--level")).toBe("99%");
    expect(win.getComputedStyle(volumeNote, "::before").width).not.toBe("0px");
    expect(mute.getAttribute("aria-pressed")).toBe("false");
    pad.buttons[16].pressed = true;
    send();
    await waitFor(() => page.document.querySelector("#quick-panel").open);
    pad.buttons[16].pressed = false;
    send();
    const quickVolume = page.document.querySelector("#quick-volume");
    expect(page.document.activeElement).toBe(quickVolume);
    const previewSound = page.document.querySelector("#preview-sound");
    const previewSetting = previewSound.getAttribute("aria-checked");
    press(20);
    expect(quickVolume.value).toBe("0");
    press(20);
    expect(quickVolume.value).toBe("99");
    expect(previewSound.getAttribute("aria-checked")).toBe(previewSetting);
    expect(page.visible("#preview-note")).toBe(false);
    press(1);
    expect(quickVolume.value).toBe("0");
    press(1);
    expect(quickVolume.value).toBe("99");
    pad.axes[0] = -.3;
    send();
    expect(quickVolume.value).toBe("98");
    pad.axes[0] = 0;
    send();
    pad.axes[0] = -1;
    send();
    await waitFor(() => quickVolume.valueAsNumber < 90, { message: "accelerating volume" });
    pad.axes[0] = 0;
    send();
    const stopped = quickVolume.value;
    await new Promise(resolve => setTimeout(resolve, 100));
    expect(quickVolume.value).toBe(stopped);
    press(0);
    await page.waitForPlaying();
    pad.buttons[17].pressed = true;
    send();
    send();
    pad.buttons[17].pressed = false;
    send();
    await waitFor(() => page.visible("#screenshot-status"));
    expect(captures).toHaveLength(1);
    expect([...captures[0].slice(0, 8)]).toEqual([137, 80, 78, 71, 13, 10, 26, 10]);
    press(9);
    expect(menuOpen(page)).toBe(false);
    press(16);
    await waitMenu(page, true);
    expect(page.text("#menu-controller")).toBe("A Select · B Back · Home Menu");
    const charge = page.document.querySelector("#pause-controller-battery");
    expect(charge.hidden).toBe(true);
    pad.battery = 72;
    send();
    expect(charge.textContent).toBe("72%");
    pad.battery = 10;
    send();
    expect(charge.dataset.level).toBe("critical");
    pad.battery = null;
    send();
    expect(charge.hidden).toBe(true);
    page.document.querySelector("#menu-volume").click();
    press(20);
    expect(mute.getAttribute("aria-pressed")).toBe("true");
    press(20);
    expect(mute.getAttribute("aria-pressed")).toBe("false");
    expect(previewSound.getAttribute("aria-checked")).toBe(previewSetting);
    expect(page.visible("#preview-note")).toBe(false);
    press(0);
    page.document.querySelector("#menu-resume").focus();
    press(9);
    expect(page.document.querySelector("#game-options").open).toBe(true);
    expect(page.text("#game-options-title")).toBe("Adventures of Lolo");
    expect(page.text("#game-options .primary")).toBe("Resume");
    press(0);
    await waitFor(() => page.document.activeElement.id === "menu-resume");
    expect(menuOpen(page)).toBe(true);
    press(9);
    page.document.querySelector('#game-options [data-view="controls"]').click();
    expect(page.visible("#menu-view-controls")).toBe(true);
    page.document.querySelector("#menu-controls-back").click();
    const favorite = page.document.querySelector("#menu-favorite");
    const initialFavorite = favorite.getAttribute("aria-pressed");
    const focused = page.document.activeElement;
    press(8);
    expect(favorite.getAttribute("aria-pressed")).not.toBe(initialFavorite);
    expect(page.document.activeElement).toBe(focused);
    expect(menuOpen(page)).toBe(true);
    press(8);
    expect(favorite.getAttribute("aria-pressed")).toBe(initialFavorite);
    page.document.querySelector("#menu-controls").click();
    expect(page.text("#game-controls-title")).toBe("Adventures of Lolo");
    expect(page.text("#game-controls-map")).toContain("Magic shot or power");
    expect(page.document.querySelector('#game-controls-map kbd[aria-label="Home"] svg[data-glyph="home"]')).toBeTruthy();
    expect(page.document.querySelector('#game-controls-diagram [data-pad="16"] svg[data-glyph="home"]')).toBeTruthy();
    expect(page.document.querySelector('#game-controls-diagram [data-pad="1"]').hasAttribute("data-mapped")).toBe(true);
    expect(page.document.querySelector('#game-controls-diagram [data-pad="0"]').hasAttribute("data-mapped")).toBe(false);
    press(0);
    press(17);
    await waitFor(() => captures.length === 2);
    expect(menuOpen(page)).toBe(true);
    page.document.querySelector("#menu-screenshot").click();
    await waitFor(() => captures.length === 3);
    expect(menuOpen(page)).toBe(true);
    press(16);
    await waitMenu(page, false);
    await page.waitForPlaying();
    expect(page.document.activeElement.id).toBe("screen");
    press(16);
    await waitMenu(page, true);
    const tiles = page.document.querySelector("#menu-view-tiles .menu-tiles");
    tiles.parentElement.style.maxWidth = "320px";
    press(14);
    expect(page.document.activeElement.id).toBe("menu-launcher");
    press(15);
    expect(page.document.activeElement.id).toBe("menu-resume");
    press(15);
    expect(page.document.activeElement.id).toBe("menu-save-state");
    press(15);
    expect(page.document.activeElement.id).toBe("menu-restore-state");
    press(14);
    expect(page.document.activeElement.id).toBe("menu-save-state");
    press(14);
    expect(page.document.activeElement.id).toBe("menu-resume");
    press(14);
    expect(page.document.activeElement.id).toBe("menu-launcher");
    expect(tiles.scrollWidth).toBeLessThanOrEqual(tiles.clientWidth);
    press(14);
    expect(page.document.activeElement.id).toBe("menu-reset");
    press(15);
    expect(page.document.activeElement.id).toBe("menu-launcher");
    press(15);
    expect(page.document.activeElement.id).toBe("menu-resume");
    expect(tiles.scrollLeft).toBe(0);
    tiles.parentElement.style.maxWidth = "";
    press(15);
    press(15);
    press(15);
    expect(page.document.activeElement.id).toBe("menu-controls");
    press(15);
    expect(page.document.activeElement.id).toBe("menu-settings");
    press(1);
    expect(page.document.activeElement.id).toBe("menu-settings-back");
    press(13);
    expect(page.document.activeElement.id).toBe("sharp");
    press(16);
    await waitMenu(page, false);
    await page.waitForPlaying();
    press(16);
    await waitMenu(page, true);
    page.document.querySelector("#menu-settings").click();
    press(0);
    expect(page.document.activeElement.id).toBe("menu-settings");
    press(0);
    await waitMenu(page, false);
  },
};

// Phone width: the loaded page never scrolls at 390 and
// every visible control stays inside the frame.
export const Phone = {
  tags: ["job:open-and-play-a-game"],
  render: () => mountPage({ width: 390, height: "844px" }).element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("phone.nes", makeCartridge({ system: "nes", salt: 81 }));
    await page.waitForPlaying();
    expectNoPageScroll(page);
    expect(page.box("#pause").height).toBe(44);
    const viewport = page.document.documentElement.clientWidth;
    for (const button of page.visibleElements("button")) {
      const box = button.getBoundingClientRect();
      expect(box.left).toBeGreaterThanOrEqual(0);
      expect(box.right).toBeLessThanOrEqual(viewport);
    }
    expect(page.box(".screen").width).toBeLessThanOrEqual(viewport);
  },
};

// A very long file name never reaches the DOM, so it cannot overflow or wrap
// the layout.
export const ExtremeName = {
  tags: ["job:open-and-play-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const name = `${"very-long-name-".repeat(20)}.nes`;
    await page.selectFile(name, makeCartridge({ system: "nes", salt: 91 }));
    await page.waitForPlaying();
    await page.waitForPicture();
    const overflow = page.horizontalOverflow();
    expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth);
    expect(page.text("h1")).toBe("FuturoPlayer");
    expect(page.text("#game-label")).toBe(name.slice(0, 80));
    expect(page.document.body.textContent).not.toContain(name);
  },
};

// Save state captures this moment; Restore state lists it and returns to the
// picture. The game's own save line is separate and untouched.
export const SaveAndRestoreState = {
  tags: ["job:save-and-restore-a-state"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("state.nes", makeCartridge({ system: "nes", salt: 171 }));
    await page.waitForPlaying();
    await page.waitForPicture();
    page.document.querySelector("#quick-menu").click();
    await waitMenu(page, true);
    // Pausing flushes the battery save asynchronously, before the state capture.
    await page.waitForText("#save", "Saved");
    const saveLine = page.text("#save");
    page.document.querySelector("#menu-save-state").click();
    await waitFor(
      () => /^State saved at /.test(page.document.querySelector("#state-note")?.textContent ?? ""),
      { message: "the saved-state confirmation" },
    );
    expect(page.document.querySelector("#state-list").hidden).toBe(true);
    page.document.querySelector("#menu-restore-state").click();
    await waitFor(() => page.visibleElements(".state-restore").length === 1, { message: "saved state" });
    // A state never replaces the game's own save.
    expect(page.text("#save")).toBe(saveLine);

    page.document.querySelector("#menu-resume").click();
    await waitMenu(page, false);
    page.document.querySelector("#quick-restore").click();
    await waitMenu(page, true);
    expect(page.visible("#menu-view-states")).toBe(true);
    await waitFor(
      () => page.visibleElements(".state-restore").length === 1,
      { message: "the saved state row" },
    );
    page.document.querySelector(".state-restore").click();
    await waitMenu(page, false);
    await page.waitForPlaying();
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));
  },
};

export const GripRewind = {
  tags: ["job:save-and-restore-a-state", "job:connect-a-controller"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const win = page.document.defaultView;
    const pad = { ...makePad(), id: "Nintendo Switch 2 Pro Controller" };
    const grip = (index, pressed) => {
      pad.buttons[index] = { pressed };
      win.dispatchEvent(new win.CustomEvent("lf:controller", { detail: pad }));
    };
    await page.selectFile("rewind.nes", makeCartridge({ system: "nes", salt: 172 }));
    await page.waitForPlaying();
    await page.waitForPicture();
    grip(18, true);
    expect(page.visible("#state-note")).toBe(false);
    grip(18, false);
    await waitFor(() => page.text("#state-note").startsWith("State saved at "));
    grip(19, true);
    expect(menuOpen(page)).toBe(false);
    grip(19, false);
    await waitFor(() => page.visibleElements(".state-restore").length === 1);
    page.document.querySelector("#menu-resume").click();
    await page.waitForPlaying();
    await waitFor(() => page.counterRed() > 65);
    const before = page.counterRed();
    grip(19, true);
    await waitFor(() => page.visible("#rewind-note"));
    await waitFor(() => page.counterRed() < before - 12);
    const preview = page.counterRed();
    grip(19, false);
    await page.waitForPlaying();
    await waitFor(() => page.counterRed() !== preview);
    expect(page.counterRed()).toBeLessThan(before);
    expect(page.visible("#rewind-note")).toBe(false);
    expect(menuOpen(page)).toBe(false);
    grip(19, true);
    win.dispatchEvent(new win.CustomEvent("lf:controller", { detail: null }));
    expect(menuOpen(page)).toBe(false);
  },
};

// The host contract: a host drives the page with one event and reads one reply
// per command. The story uses the same events the preload bridge dispatches.
export const HostCommands = {
  tags: ["job:save-and-restore-a-state", "job:pause-and-open-the-in-game-menu"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const win = page.document.defaultView;
    let snapshotsReady = false;
    win.addEventListener("lf:event", event => {
      if (event.detail?.type === "capabilities" && event.detail.capabilities?.saveStates) {
        snapshotsReady = true;
      }
    });
    await page.selectFile("commands.nes", makeCartridge({ system: "nes", salt: 77 }));
    await page.waitForPlaying();
    await waitFor(() => snapshotsReady, { message: "the snapshot capability probe" });

    let sequence = 0;
    const send = (command, extra = {}) => new Promise(resolve => {
      sequence += 1;
      const id = `story-${sequence}`;
      const onEvent = event => {
        const detail = event.detail;
        if (detail?.type === "reply" && detail.id === id) {
          win.removeEventListener("lf:event", onEvent);
          resolve(detail);
        }
      };
      win.addEventListener("lf:event", onEvent);
      win.dispatchEvent(new win.CustomEvent("lf:command", {
        detail: { contractVersion: 1, id, command, ...extra },
      }));
    });

    const capabilities = await send("capabilities");
    expect(capabilities.ok).toBe(true);
    expect(capabilities.capabilities.loaded).toBe(true);
    expect(capabilities.capabilities.saveStates).toBe(true);

    const identity = await send("identity");
    expect(identity.ok).toBe(true);
    expect(identity.identity.contentSha256).toMatch(/^[0-9a-f]{64}$/);
    expect(identity.identity.system).toBe("nes");

    const saved = await send("save-state", { idempotencyKey: "one" });
    expect(saved.ok).toBe(true);
    expect(typeof saved.slot).toBe("string");
    // The same key never writes twice.
    const again = await send("save-state", { idempotencyKey: "one" });
    expect(again.slot).toBe(saved.slot);

    const restored = await send("restore-state");
    expect(restored.ok).toBe(true);

    await send("pause");
    await waitFor(() => page.document.querySelector("#status").textContent.startsWith("Paused"), {
      message: "Pause to reach the paused state",
    });
    await send("resume");
    await page.waitForPlaying();

    const unknown = await send("no-such-command");
    expect(unknown.ok).toBe(false);
    expect(unknown.code).toBe("unknown");
  },
};
