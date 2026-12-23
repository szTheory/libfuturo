// SPDX-License-Identifier: Apache-2.0
// Pattern stories. Each story mounts the real shipped page and isolates one
// real element — by hiding the page's other nodes, never by copying markup. The
// state that composes the pattern is produced by driving the page, not by
// hand-building DOM.
import { expect } from "storybook/test";

import { makeCartridge } from "../../harness/fixtures.mjs";
import { harnessFor, mountPage, waitFor } from "../../harness/page-frame.mjs";

export default {
  title: "Patterns/Player",
  tags: ["patterns"],
  parameters: {
    layout: "fullscreen",
    animation: false,
    docs: {
      description: {
        component:
          "Composed arrangements from the real page. The story mounts "
          + "examples/browser-player/index.html, drives it into a state, then hides "
          + "every sibling around one real element so the pattern can be seen alone.",
      },
    },
  },
};

const amberPrimaries = page => page
  .visibleElements(".button.primary, .menu-row.primary")
  .filter(element => page.document.defaultView.getComputedStyle(element).backgroundColor
    === "rgb(255, 207, 92)");

const openMenu = async page => {
  page.document.querySelector("#pause").click();
  await waitFor(
    () => page.document.querySelector("#menu").classList.contains("is-open"),
    { message: "the menu to open" },
  );
};

export const RailCluster = {
  name: "Rail cluster",
  tags: ["job:open-and-play-a-game", "job:mute-or-turn-on-sound"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("rail.a78", makeCartridge({ system: "a78", salt: 101 }));
    await page.waitForPlaying();

    page.isolate(".rail");
    expect(page.visible(".rail-symbol")).toBe(true);
    expect(page.text("#game-label")).toBe("Atari 7800");
    expect(page.visible("#rail-meta")).toBe(true);
    expect(page.text("#rail-meta")).toBe("NTSC · SaveKey off · No controller");
    expect(page.text("#open")).toBe("Open…");

    const buttons = page.visibleElements(".rail-controls .button");
    expect(buttons.map(button => button.getAttribute("aria-label") ?? button.textContent))
      .toEqual(["Pause and open the menu", "Full screen", "Mute", "Open…"]);
    for (const button of buttons) {
      expect(button.disabled).toBe(false);
      expect(button.getBoundingClientRect().height).toBeGreaterThanOrEqual(44);
    }
    // The rail is quiet: exactly one amber primary (Pause).
    expect(amberPrimaries(page)).toHaveLength(1);
    expect(page.document.querySelector("#pause").classList.contains("primary")).toBe(true);
    const overflow = page.horizontalOverflow();
    expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth);
  },
};

export const Launcher = {
  name: "Launcher",
  tags: ["job:open-and-play-a-game", "job:fix-a-failed-load"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;

    page.isolate(".launcher");
    expect(page.visible(".wordmark")).toBe(true);
    expect(page.text("#status"))
      .toBe("No game loaded. Choose a .nes, .a78 or .bin file to play.");
    expect(page.visible('label[for="file"]')).toBe(true);
    expect(page.document.querySelector('label[for="file"]').classList.contains("primary"))
      .toBe(true);
    expect(page.visible("#recents")).toBe(false);
    expect(page.visible(".screen")).toBe(false);
    expect(amberPrimaries(page)).toHaveLength(1);
  },
};

export const SavePanel = {
  name: "Save panel",
  tags: [
    "job:save-and-restore-a-state",
    "job:import-or-export-a-game-save",
    "job:quit-without-losing-progress",
  ],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("panel.a78", makeCartridge({ system: "a78", salt: 111 }));
    await page.waitForPlaying();
    await page.waitForText("#save", "Saved");
    page.document.querySelector("#save-options").click();

    page.isolate("#save-panel");
    expect(page.visible("#save-panel")).toBe(true);
    expect(page.text("#save")).toBe("Saved");
    expect(page.document.querySelector("#save-options").getAttribute("aria-expanded")).toBe("true");

    const buttons = page.visibleElements("#save-panel .savebar button");
    expect(buttons.map(button => button.textContent)).toEqual([
      "Export save", "Import .sav", "Delete stored save",
    ]);
    for (const button of buttons) expect(button.disabled).toBe(false);

    // The empty history is hidden entirely.
    expect(page.document.querySelector("#history").hidden).toBe(true);
  },
};

export const ErrorRefusal = {
  name: "Error refusal",
  tags: ["job:fix-a-failed-load"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const good = makeCartridge({ system: "a78", salt: 121 });
    await page.selectFile("good.a78", good);
    await page.waitForPlaying();

    await page.selectFile(
      "refused.a78",
      makeCartridge({ system: "a78", mode: "refuse-load", salt: 122 }),
    );
    const status = await page.waitForText(
      "#status",
      text => text.startsWith("This cartridge is not supported:"),
    );

    page.isolate("#refusal");
    const node = page.document.querySelector("#status");
    expect(node.getAttribute("role")).toBe("alert");
    expect(node.classList.contains("error")).toBe(true);
    expect(status).toContain("Choose another .nes, .a78 or .bin file.");
    expect(page.document.defaultView.getComputedStyle(node).color).toBe("rgb(255, 143, 133)");
    // The sentence and the next action are one unit, where the picture would be.
    expect(page.text("#refusal-text")).toContain("Choose another .nes, .a78 or .bin file.");
    expect(page.document.defaultView.getComputedStyle(
      page.document.querySelector("#refusal-text")).color).toBe("rgb(255, 143, 133)");
    expect(page.visible("#refusal-choose")).toBe(true);
    expect(page.document.activeElement).toBe(page.document.querySelector("#refusal-choose"));
    expect(page.document.querySelector("#save-panel").hidden).toBe(true);
  },
};

export const FullscreenChrome = {
  name: "Fullscreen chrome",
  tags: ["job:play-full-screen"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("chrome.nes", makeCartridge({ system: "nes", salt: 131 }));
    await page.waitForPlaying();
    await page.waitForPicture();

    const button = page.document.querySelector("#fullscreen");
    expect(button.disabled).toBe(false);
    const trusted = await page.trustedClick("#fullscreen");
    if (!trusted) {
      // The catalog has no trusted user activation. The automated gate runs
      // under Vitest, where the click below is real.
      expect(button.disabled).toBe(false);
      return;
    }

    await waitFor(
      () => page.document.fullscreenElement === page.document.querySelector(".screen"),
      { message: "the screen to enter fullscreen" },
    );
    // The browser paints the fullscreen element alone: the chrome is not part
    // of it, and the element holds only the picture.
    const screen = page.document.fullscreenElement;
    expect(screen.className).toBe("screen");
    expect([...screen.children].map(child => child.id)).toEqual(["screen"]);
    expect(page.visible("#screen")).toBe(true);

    await page.document.exitFullscreen();
    await waitFor(() => page.document.fullscreenElement === null, {
      message: "fullscreen to exit",
    });
  },
};

export const Recents = {
  name: "Recently played",
  tags: ["job:resume-a-recent-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("pattern-recent.nes", makeCartridge({ system: "nes", salt: 151 }));
    await page.waitForPlaying();
    page.document.querySelector("#pause").click();
    await waitFor(
      () => page.document.querySelector("#menu").classList.contains("is-open"),
      { message: "the menu to open" },
    );
    page.document.querySelector("#menu-launcher").click();
    await waitFor(() => page.document.body.dataset.mode === "launcher", {
      message: "the launcher to return",
    });
    await waitFor(() => page.document.querySelector("#recents").hidden === false, {
      message: "the recents row",
    });

    page.isolate("#recents");
    expect(page.visible("#recents")).toBe(true);
    expect(page.text("#recents-title")).toBe("Recently played");
    expect(page.text(".recents-item")).toBe("pattern-recent");
    expect(page.text("#recents-note"))
      .toBe("In the browser, choose the file again to play a recent game.");
    // The row is quiet: a recent entry is not a primary action.
    expect(page.document.querySelector(".recents-item").classList.contains("primary")).toBe(false);
    const overflow = page.horizontalOverflow();
    expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth);
  },
};

export const GameSettings = {
  name: "Game settings",
  tags: ["job:choose-region-or-savekey", "job:pause-and-open-the-in-game-menu"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("settings-pattern.a78", makeCartridge({ system: "a78", salt: 152 }));
    await page.waitForPlaying();
    await openMenu(page);
    page.document.querySelector("#menu-settings").open = true;

    page.isolate("#menu-settings");
    expect(page.text("#menu-settings summary")).toBe("Game settings");
    expect(page.visible("#sharp")).toBe(true);
    expect(page.visible("#reset")).toBe(true);
    expect(page.visible("#region-group")).toBe(true);
    expect(page.visible("#savekey-group")).toBe(true);
    expect(page.document.querySelector("#reset").getBoundingClientRect().height)
      .toBeGreaterThanOrEqual(44);
  },
};

export const ControlsHelp = {
  name: "Controls",
  tags: ["job:pause-and-open-the-in-game-menu", "job:connect-a-controller"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("controls-pattern.nes", makeCartridge({ system: "nes", salt: 153 }));
    await page.waitForPlaying();
    await openMenu(page);
    page.document.querySelector("#menu-controls").open = true;

    page.isolate("#menu-controls");
    expect(page.text("#menu-controls summary")).toBe("Controls");
    expect(page.text("#menu-controls-text")).toContain("Arrows move.");
    expect(page.text("#menu-controls-text")).toContain("A standard game controller also works.");
    expect(page.document.querySelector("#menu-controls summary").getBoundingClientRect().height)
      .toBeGreaterThanOrEqual(44);
  },
};

export const InGameMenu = {
  name: "In-game menu",
  tags: ["job:pause-and-open-the-in-game-menu", "job:save-and-restore-a-state"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("sheet.nes", makeCartridge({ system: "nes", salt: 141 }));
    await page.waitForPlaying();
    await openMenu(page);

    page.isolate(".menu-sheet");
    expect(page.visible(".menu-sheet")).toBe(true);
    expect(page.document.querySelector("#menu-resume").textContent).toBe("Resume");
    expect(page.document.querySelector("#menu-save-state").textContent).toBe("Save state");
    expect(page.document.querySelector("#menu-restore-state").textContent).toBe("Restore state");
    expect(page.text("#menu-settings summary")).toBe("Game settings");
    expect(page.text("#menu-controls summary")).toBe("Controls");
    expect(page.document.querySelector("#menu-launcher").textContent).toBe("Return to launcher");
    expect(page.text(".menu-note")).toBe("Save states are not available in this build.");
    expect(page.text("#menu-controller")).toBe("No controller connected.");

    // Resume is the sheet's only amber row and it holds focus.
    expect(amberPrimaries(page)).toHaveLength(1);
    expect(amberPrimaries(page)[0]).toBe(page.document.querySelector("#menu-resume"));
    expect(page.document.activeElement).toBe(page.document.querySelector("#menu-resume"));

    for (const row of page.visibleElements(".menu-row")) {
      expect(row.getBoundingClientRect().height).toBeGreaterThanOrEqual(44);
    }
  },
};
