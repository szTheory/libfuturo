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
    expect(input.accept).toBe(".nes,.a78,.bin");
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
    expect(page.box(".rail").height).toBe(40);
    expect(page.text("#game-label")).toBe("NES");
    // The controller state is the quiet meta line for both systems.
    expect(page.document.querySelector("#rail-meta").hidden).toBe(false);
    expect(page.text("#rail-meta")).toBe("No controller");
    // The launcher leaves the layout; its status line stays for announcements.
    expect(page.document.querySelector(".launcher").classList.contains("is-hidden")).toBe(true);
    expect(page.visible(".save-line")).toBe(true);
    expect(page.visible("#save-options")).toBe(true);
    expect(page.document.querySelector("#save-panel").hidden).toBe(true);
    expect(page.document.querySelector("#pause").disabled).toBe(false);
    expect(page.document.querySelector("#fullscreen").disabled).toBe(false);
    expect(page.visible("#region-group")).toBe(false);
    expect(page.visible("#savekey-group")).toBe(false);
    expect(amberPrimaries(page)).toHaveLength(1);
    // No hairline at all once a game runs: the picture is the window, and the
    // rail and deck float over it.
    const rules = [...page.document.querySelectorAll("*")].filter(element => {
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

    // A paused game holds the chrome: there is nothing to get out of the way of.
    page.document.querySelector("#pause").click();
    expect(page.document.body.dataset.chrome).toBe("shown");
    expect(page.visible("#menu")).toBe(true);
  },
};

// The rail Pause opens the menu, focuses Resume, and Escape returns to the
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

    page.document.querySelector("#pause").click();
    await waitMenu(page, true);
    expect(page.document.activeElement).toBe(page.document.querySelector("#menu-resume"));
    // The pause screen names the game, marks its system, and shows the frame
    // you will return to.
    expect(page.document.querySelector("#menu-preview").getBoundingClientRect().width)
      .toBeGreaterThan(0);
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
      const size = host.classList.contains("menu-mark")
        ? 18
        : (host.classList.contains("menu-row") ? 20 : 16);
      expect([box.width, box.height], `${host.id || host.className} glyph size`).toEqual([size, size]);
    }

    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, false);
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));

    // Escape opens the menu again from a running game.
    win.dispatchEvent(new win.KeyboardEvent("keydown", { key: "Escape" }));
    await waitMenu(page, true);
    page.document.querySelector("#menu-resume").click();
    await waitMenu(page, false);
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));
  },
};

// Return to launcher tears the running game down and builds a fresh player on
// the next file choice.
export const ReturnToLauncher = {
  tags: ["job:quit-without-losing-progress"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("return.nes", makeCartridge({ system: "nes", salt: 92 }));
    await page.waitForPlaying();
    page.document.querySelector("#pause").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-launcher").click();
    expect(page.document.querySelector("#pending").hidden).toBe(true);
    await waitFor(() => page.document.body.dataset.mode === "launcher", {
      message: "the launcher to return",
    });
    expect(page.text("#status"))
      .toBe("");
    expect(page.visible(".rail")).toBe(false);
    expect(page.document.activeElement).toBe(page.document.querySelector("#file"));

    // Quitting kept a state: the same game offers it back, clearly labelled.
    await page.selectFile("return.nes", makeCartridge({ system: "nes", salt: 92 }));
    await page.waitForPlaying();
    page.document.querySelector("#pause").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-restore-state").click();
    await waitFor(
      () => page.text(".state-restore") === "Restore state from when you quit",
      { message: "the quit state row" },
    );

    page.document.querySelector("#menu-resume").click();
    await waitMenu(page, false);
    page.document.querySelector("#pause").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-launcher").click();
    expect(page.document.querySelector("#pending").hidden).toBe(true);
    await waitFor(() => page.document.body.dataset.mode === "launcher", {
      message: "the launcher to return again",
    });

    await page.selectFile("again.nes", makeCartridge({ system: "nes", salt: 93 }));
    await page.waitForPlaying();
    expect(page.document.body.dataset.mode).toBe("loaded");
    expect(page.text("#game-label")).toBe("NES");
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
    page.document.querySelector("#pause").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-launcher").click();
    await waitFor(() => page.visible("#menu-view-quit"), { message: "the in-menu warning" });
    expect(page.visible("#pending")).toBe(false);
    expect(page.visible("#menu-preview")).toBe(true);
    expect(page.document.activeElement.id).toBe("menu-quit-back");
    page.document.querySelector("#menu-quit-back").click();
    expect(page.document.activeElement.id).toBe("menu-launcher");
    page.document.querySelector("#menu-launcher").click();
    await waitFor(() => page.visible("#menu-view-quit"), { message: "the warning to return" });
    page.document.querySelector("#menu-quit-confirm").click();
    await waitFor(() => page.document.body.dataset.mode === "launcher", { message: "the launcher" });
    await waitFor(() => page.document.querySelector(".recents-preview")?.naturalWidth === 128, {
      message: "a pause screenshot for a game without save states",
    });
    expect(page.document.querySelector(".recents-meta span")).toBeNull();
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
    page.document.querySelector("#pause").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-launcher").click();
    expect(page.document.querySelector("#pending").hidden).toBe(true);
    await waitFor(() => page.document.body.dataset.mode === "launcher", {
      message: "the launcher to return",
    });

    await waitFor(() => page.document.querySelector("#recents").hidden === false, {
      message: "the recents row",
    });
    expect(page.text("#recents-title")).toBe("Recently played");
    expect(page.text(".recents-name")).toBe("recent");
    await waitFor(() => page.document.querySelector(".recents-preview")?.naturalWidth === 128, {
      message: "the quit-state screenshot",
    });
    expect(page.text(".recents-meta")).toContain("NES");
    expect(page.text(".recents-meta span")).toBe("Save state");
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

    page.document.querySelector("#pause").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-settings").click();
    expect(page.visible("#reset")).toBe(true);
    page.document.querySelector("#reset").click();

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
    page.document.querySelector("#pause").click();
    await waitMenu(page, true);

    page.document.querySelector("#menu-settings").click();
    expect(page.visible("#reset")).toBe(true);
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
    expect(status).toContain("Choose another .nes, .a78 or .bin file.");
    expect(page.document.body.dataset.mode).toBe("refused");
    expect(page.visible("#refusal")).toBe(true);
    expect(page.text("#refusal-text")).toContain("Choose another .nes, .a78 or .bin file.");
    expect(page.document.querySelector("#status").getAttribute("role")).toBe("alert");
    expect(page.document.querySelector("#status").classList.contains("error")).toBe(true);
    // The next action is in place and focused.
    expect(page.visible("#refusal-choose")).toBe(true);
    expect(page.document.activeElement).toBe(page.document.querySelector("#refusal-choose"));
    expect(page.document.querySelector("#save-panel").hidden).toBe(true);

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

    page.document.querySelector("#pause").click();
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
    page.document.querySelector("#pause").click();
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
    await waitFor(() => page.text("#rail-meta") === "Controller", {
      message: "the rail to show the controller",
    });

    page.document.querySelector("#pause").click();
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
    await waitFor(() => page.text("#rail-meta") === "No controller", {
      message: "the rail to show no controller",
    });

    page.document.querySelector("#pause").click();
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
    await waitMenu(page, true);
    expect(page.document.activeElement).toBe(page.document.querySelector("#menu-resume"));
    pad.buttons[16].pressed = false;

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
    pad.buttons[17].pressed = true;
    send();
    send();
    await waitFor(() => page.visible("#screenshot-status"));
    expect(captures).toHaveLength(1);
    expect([...captures[0].slice(0, 8)]).toEqual([137, 80, 78, 71, 13, 10, 26, 10]);
    pad.buttons[17].pressed = false;
    send();
    press(9);
    expect(menuOpen(page)).toBe(false);
    press(16);
    await waitMenu(page, true);
    expect(page.text("#menu-controller")).toBe("A Select · B Back · Home Menu");
    page.document.querySelector("#menu-controls").click();
    expect(page.text("#game-controls-title")).toBe("Adventures of Lolo");
    expect(page.text("#game-controls-map")).toContain("Magic shot or power");
    expect(page.document.querySelector('#game-controls-diagram [data-pad="1"]').hasAttribute("data-mapped")).toBe(true);
    expect(page.document.querySelector('#game-controls-diagram [data-pad="0"]').hasAttribute("data-mapped")).toBe(false);
    press(0);
    press(17);
    expect(captures).toHaveLength(1);
    press(16);
    await waitMenu(page, false);
    await page.waitForPlaying();
    expect(page.document.activeElement.id).toBe("screen");
    press(16);
    await waitMenu(page, true);
    press(15);
    press(15);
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

// Phone width: the loaded page never scrolls at 390, the rail is 40 px, and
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
    expect(page.box(".rail").height).toBe(40);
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
    expect(page.text("#game-label")).toBe("NES");
    expect(page.document.body.textContent).not.toContain(name.slice(0, 40));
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
    page.document.querySelector("#pause").click();
    await waitMenu(page, true);
    // Pausing flushes the battery save asynchronously, before the state capture.
    await page.waitForText("#save", "Saved");
    const saveLine = page.text("#save");
    page.document.querySelector("#menu-save-state").click();
    await waitFor(
      () => /^State saved at /.test(page.document.querySelector("#state-note")?.textContent ?? ""),
      { message: "the saved-state confirmation" },
    );
    expect(page.visibleElements(".state-restore")).toHaveLength(1);
    // A state never replaces the game's own save.
    expect(page.text("#save")).toBe(saveLine);

    page.document.querySelector("#menu-resume").click();
    await waitMenu(page, false);
    page.document.querySelector("#pause").click();
    await waitMenu(page, true);
    page.document.querySelector("#menu-restore-state").click();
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
