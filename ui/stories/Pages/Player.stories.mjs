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

// Empty state: the accepted file types and the one primary action.
export const NoGameLoaded = {
  tags: ["job:open-and-play-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    expect(page.text("#status"))
      .toBe("No game loaded. Choose a .nes, .a78 or .bin file to play.");
    const input = page.document.querySelector("#file");
    expect(input.accept).toBe(".nes,.a78,.bin");
    expect(page.text('label[for="file"]')).toBe("Choose game file");
    expect(page.visible('label[for="file"]')).toBe(true);
    expect(page.text("#hint")).toBe("Choose a game file to start.");
    expect(page.document.querySelector("#pause").disabled).toBe(true);
    expect(page.document.querySelector("#reset").disabled).toBe(true);
    expect(page.document.querySelector("#save-panel").hidden).toBe(true);
  },
};

// A loaded NES game: the title, the picture, the live controls, no overlay.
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
    expect(page.text("h1")).toBe("LibFuturo NES Player");
    expect(page.document.title).toBe("LibFuturo NES Player");
    expect(page.document.querySelector("#screen").getAttribute("aria-label"))
      .toBe("NES game screen");
    expect(page.document.querySelector("#screen").classList.contains("empty")).toBe(false);
    expect(page.document.querySelector("#pause").disabled).toBe(false);
    expect(page.document.querySelector("#reset").disabled).toBe(false);
    expect(page.document.querySelector("#hint").hidden).toBe(true);
    expect(page.document.querySelector("#pending").hidden).toBe(true);
    expect(page.document.querySelector("#save-panel").hidden).toBe(false);
    expect(page.visible("#region-group")).toBe(false);
    expect(page.visible("#savekey-group")).toBe(false);
  },
};

// A refused cartridge names the reason and the next action, and leaves the
// previous game's stored save intact.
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
    expect(page.document.querySelector("#save-panel").hidden).toBe(true);
    expect(page.document.querySelector("#hint").hidden).toBe(false);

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

// Once the page and core are loaded, the game needs no network. The save copy
// still says storage is best effort.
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
    expect(page.document.querySelector("footer").textContent)
      .toContain("Storage is best effort");
    await waitFor(() => page.counterRed() !== first, {
      message: "the picture to advance while offline",
    });
    expect(page.text("#status")).toMatch(/^Playing/);
  },
};

// A PAL 7800 cartridge: the region control names the header choice, and
// changing it reloads the game and names the selected region.
export const PalRegion = {
  tags: ["job:choose-region-or-savekey"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("pal.a78", makeCartridge({ system: "a78", pal: true, salt: 51 }));
    await page.waitForPlaying();
    await page.waitForPicture();
    expect(page.visible("#region-group")).toBe(true);
    const select = page.document.querySelector("#region");
    expect(select.disabled).toBe(false);
    expect(select.value).toBe("auto");
    expect(page.text("#region-hint")).toBe("From cartridge: PAL");

    select.value = "ntsc";
    select.dispatchEvent(new Event("change", { bubbles: true }));
    await page.waitForText("#region-hint", "Selected: NTSC");
    await page.waitForPlaying();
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
    expect(page.visible("#savekey-group")).toBe(true);
    const checkbox = page.document.querySelector("#savekey");
    expect(checkbox.checked).toBe(false);
    expect(checkbox.disabled).toBe(false);

    checkbox.click();
    await page.waitForText("#savekey-hint", "SaveKey is on for this game.");
    await page.waitForPlaying();
    expect(checkbox.checked).toBe(true);

    await page.selectFile(
      "declared.a78",
      makeCartridge({ system: "a78", saveKey: true, salt: 62 }),
    );
    await page.waitForText("#savekey-hint", "Declared by the cartridge.");
    await page.waitForPlaying();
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

// Phone width: nothing overflows at 390 and the primary action is reachable.
export const Phone = {
  tags: ["job:open-and-play-a-game"],
  render: () => mountPage({ width: 390, height: "844px" }).element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("phone.nes", makeCartridge({ system: "nes", salt: 81 }));
    await page.waitForPlaying();
    const overflow = page.horizontalOverflow();
    expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth);
    const viewport = page.document.documentElement.clientWidth;
    const action = page.document.querySelector('label[for="file"]');
    const rect = action.getBoundingClientRect();
    expect(rect.width).toBeGreaterThan(0);
    expect(rect.left).toBeGreaterThanOrEqual(0);
    expect(rect.right).toBeLessThanOrEqual(viewport);
    const buttons = [...page.document.querySelectorAll("button")]
      .filter(button => button.getBoundingClientRect().width > 0);
    for (const button of buttons) {
      const box = button.getBoundingClientRect();
      expect(box.left).toBeGreaterThanOrEqual(0);
      expect(box.right).toBeLessThanOrEqual(viewport);
    }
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
    expect(page.text("h1")).toBe("LibFuturo NES Player");
    expect(page.document.body.textContent).not.toContain(name.slice(0, 40));
  },
};
