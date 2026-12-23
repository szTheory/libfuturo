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

export const ToolbarCluster = {
  name: "Toolbar cluster",
  tags: ["job:open-and-play-a-game", "job:mute-or-turn-on-sound"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("toolbar.a78", makeCartridge({ system: "a78", salt: 101 }));
    await page.waitForPlaying();

    page.isolate("header .toolbar");
    expect(page.visible("header h1")).toBe(false);
    expect(page.visible('label[for="file"]')).toBe(true);
    // Once a game is loaded the primary action steps back to a quiet control.
    expect(page.document.querySelector('label[for="file"]').classList.contains("primary"))
      .toBe(false);

    const buttons = page.visibleElements("header .toolbar .cluster button");
    expect(buttons.map(button => button.textContent)).toEqual([
      "Mute", "Sharp pixels", "Full screen",
    ]);
    for (const button of buttons) {
      expect(button.disabled).toBe(false);
      expect(button.getBoundingClientRect().height).toBeGreaterThanOrEqual(44);
    }
    // The whole cluster stays inside the frame's width.
    const overflow = page.horizontalOverflow();
    expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth);
  },
};

export const EmptyState = {
  name: "Empty state",
  tags: ["job:open-and-play-a-game", "job:fix-a-failed-load"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;

    page.isolate(".screen");
    expect(page.text("#hint")).toBe("Choose a game file to start.");
    expect(page.visible("#hint")).toBe(true);
    expect(page.document.querySelector("#screen").classList.contains("empty")).toBe(true);
    expect(page.text("#status"))
      .toBe("No game loaded. Choose a .nes, .a78 or .bin file to play.");
    expect(page.visible("#save-panel")).toBe(false);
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
    await waitFor(() => {
      const text = page.text("#history") ?? "";
      return text.includes("Restore earlier save") && text.includes("No earlier saves yet.");
    }, { message: "#history to list its empty state" });

    page.isolate("#save-panel");
    expect(page.visible("#save-panel")).toBe(true);
    expect(page.text("#save")).toBe("Saved");

    const buttons = page.visibleElements("#save-panel .savebar button");
    expect(buttons.map(button => button.textContent)).toEqual([
      "Export save", "Import .sav", "Delete stored save",
    ]);
    for (const button of buttons) expect(button.disabled).toBe(false);

    // The earlier-copies list is a real part of the panel, with its own heading.
    const history = page.document.querySelector("#history");
    expect(history.hidden).toBe(false);
    expect(history.querySelector("h2").textContent).toBe("Restore earlier save");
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

    page.isolate(".readout");
    const node = page.document.querySelector("#status");
    expect(node.getAttribute("role")).toBe("alert");
    expect(node.classList.contains("error")).toBe(true);
    expect(status).toContain("Choose another .nes, .a78 or .bin file.");
    expect(page.document.defaultView.getComputedStyle(node).color).toBe("rgb(255, 143, 133)");
    // The refusal leaves the screen empty and the save panel closed. The
    // readout is the isolated view, so check the page's own state rather than
    // the layout of nodes the isolation has hidden.
    expect(page.document.querySelector("#hint").hidden).toBe(false);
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
    // of it, and the element holds only the hint (hidden) and the picture.
    const screen = page.document.fullscreenElement;
    expect(screen.className).toBe("screen");
    expect([...screen.children].map(child => child.id)).toEqual(["hint", "screen"]);
    expect(screen.querySelector("#hint").hidden).toBe(true);
    expect(page.visible("#screen")).toBe(true);

    await page.document.exitFullscreen();
    await waitFor(() => page.document.fullscreenElement === null, {
      message: "fullscreen to exit",
    });
  },
};
