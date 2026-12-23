// SPDX-License-Identifier: Apache-2.0
// Section stories. Each story mounts the real page twice — at 390 and 1280 —
// and asserts the section's controls and its layout at both widths: no
// horizontal overflow, and every action reachable. The page's own media queries
// respond to each iframe's width, so both layouts are the real ones.
import { expect } from "storybook/test";

import { makeCartridge } from "../../harness/fixtures.mjs";
import { harnessesFor, mountPage } from "../../harness/page-frame.mjs";

export default {
  title: "Sections/Player",
  tags: ["sections"],
  parameters: {
    layout: "fullscreen",
    animation: false,
    docs: {
      description: {
        component:
          "The page's structural sections, mounted twice from the real page: a "
          + "390 px phone frame and a 1280 px laptop frame. Each story asserts the "
          + "section's controls, no horizontal overflow, and reachable actions.",
      },
    },
  },
};

const mountBoth = () => {
  const wrapper = document.createElement("div");
  wrapper.setAttribute("role", "region");
  wrapper.setAttribute("aria-label", "Player frames at phone and laptop widths");
  // The wrapper scrolls when the two frames exceed the story width, so it must
  // be reachable from the keyboard (axe scrollable-region-focusable).
  wrapper.tabIndex = 0;
  wrapper.style.cssText = [
    "display:flex",
    "flex-wrap:wrap",
    "gap:16px",
    "align-items:flex-start",
    "width:100%",
    "padding:8px",
    "box-sizing:border-box",
    "overflow:auto",
    "background:#0B0F13",
  ].join(";");
  const phone = mountPage({ width: 390, height: "844px" });
  const laptop = mountPage({ width: 1280, height: "800px" });
  // A single page story centers its frame; the section stories align both
  // frames to the left so the two widths read as one comparison.
  for (const page of [phone, laptop]) page.element.style.margin = "0";
  wrapper.append(phone.element, laptop.element);
  return wrapper;
};

const pages = async canvasElement => {
  const [phone, laptop] = harnessesFor(canvasElement);
  if (!phone || !laptop) throw new Error("this section story needs two page mounts");
  // The frames keep the widths the story asserts; a shrunken frame would make
  // the 1280 media query a lie.
  expect(phone.iframe.getBoundingClientRect().width).toBe(390);
  expect(laptop.iframe.getBoundingClientRect().width).toBe(1280);
  await Promise.all([phone.ready, laptop.ready]);
  return { phone, laptop };
};

// No horizontal overflow, and every visible action's box inside the frame.
const expectFits = page => {
  const overflow = page.horizontalOverflow();
  expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth);
  const viewport = page.document.documentElement.clientWidth;
  for (const element of page.visibleElements("button, select, label[for='file']")) {
    const rect = element.getBoundingClientRect();
    expect(rect.left).toBeGreaterThanOrEqual(-0.5);
    expect(rect.right).toBeLessThanOrEqual(viewport + 0.5);
  }
};

export const Topbar = {
  name: "Topbar",
  tags: ["job:open-and-play-a-game"],
  render: mountBoth,
  async play({ canvasElement }) {
    const { phone, laptop } = await pages(canvasElement);

    for (const page of [phone, laptop]) {
      expect(page.text("h1")).toBe("LibFuturo Player");
      expect(page.text('label[for="file"]')).toBe("Choose game file");
      expect(page.document.querySelector("#file").accept).toBe(".nes,.a78,.bin");
      expectFits(page);
    }

    // The primary action owns the first row on a phone.
    const phoneViewport = phone.document.documentElement.clientWidth;
    expect(phone.box('label[for="file"]').width).toBeGreaterThan(phoneViewport * 0.6);

    // On a laptop the toolbar sits to the right of the title.
    const laptopViewport = laptop.document.documentElement.clientWidth;
    expect(laptop.box('label[for="file"]').left).toBeGreaterThan(laptopViewport / 2);
  },
};

export const ConsoleControlStrip = {
  name: "Console control strip",
  tags: ["job:choose-region-or-savekey"],
  render: mountBoth,
  async play({ canvasElement }) {
    const { phone, laptop } = await pages(canvasElement);
    let salt = 201;
    for (const page of [phone, laptop]) {
      await page.selectFile("strip.a78", makeCartridge({ system: "a78", salt: salt++ }));
      await page.waitForPlaying();
    }

    for (const page of [phone, laptop]) {
      const strip = page.document.querySelector(".toolbar.console");
      expect(strip.getAttribute("role")).toBe("group");
      expect(strip.getAttribute("aria-label")).toBe("Console controls");

      for (const selector of [
        "#pause", "#reset", "#select", "#left-difficulty", "#right-difficulty",
        "#region", "#savekey",
      ]) {
        expect(page.visible(selector)).toBe(true);
      }
      expect(page.visible("#region-group")).toBe(true);
      expect(page.visible("#savekey-group")).toBe(true);
      expect(page.document.querySelector("#region").value).toBe("auto");
      expect(page.text("#region-hint")).toBe("From cartridge: NTSC");

      for (const control of page.visibleElements(".toolbar.console button, .toolbar.console select")) {
        expect(control.getBoundingClientRect().height).toBeGreaterThanOrEqual(44);
      }
      expectFits(page);
    }
  },
};

export const Readout = {
  name: "Readout",
  tags: ["job:fix-a-failed-load"],
  render: mountBoth,
  async play({ canvasElement }) {
    const { phone, laptop } = await pages(canvasElement);

    for (const page of [phone, laptop]) {
      expect(page.text("#status"))
        .toBe("No game loaded. Choose a .nes, .a78 or .bin file to play.");
      expect(page.visible("#high-score")).toBe(false);
    }

    let salt = 301;
    for (const page of [phone, laptop]) {
      await page.selectFile(
        "refused.a78",
        makeCartridge({ system: "a78", mode: "refuse-load", salt: salt++ }),
      );
      const status = await page.waitForText(
        "#status",
        text => text.startsWith("This cartridge is not supported:"),
      );
      const node = page.document.querySelector("#status");
      expect(node.getAttribute("role")).toBe("alert");
      expect(node.classList.contains("error")).toBe(true);
      expect(status).toContain("Choose another .nes, .a78 or .bin file.");
      // The cause and the next action wrap anywhere; nothing is truncated.
      expect(page.document.defaultView.getComputedStyle(node).overflowWrap).toBe("anywhere");
      expectFits(page);
    }
  },
};

export const GameFrame = {
  name: "Game frame",
  tags: ["job:open-and-play-a-game", "job:play-full-screen"],
  render: mountBoth,
  async play({ canvasElement }) {
    const { phone, laptop } = await pages(canvasElement);

    let salt = 401;
    for (const page of [phone, laptop]) {
      await page.selectFile("frame.nes", makeCartridge({ system: "nes", salt: salt++ }));
      await page.waitForPlaying();
      await page.waitForPicture();

      const screen = page.box(".screen");
      const viewport = page.document.documentElement.clientWidth;
      expect(screen.width).toBeLessThanOrEqual(viewport);
      expect(screen.height).toBeGreaterThanOrEqual(242);
      expect(page.visible("#screen")).toBe(true);
      expect(page.document.querySelector("#screen").classList.contains("empty")).toBe(false);
      expect(page.document.querySelector("#hint").hidden).toBe(true);
      expect(page.centerPixel()).toEqual([255, 207, 92, 255]);
      expectFits(page);
    }
  },
};

export const SavePanel = {
  name: "Save panel",
  tags: ["job:import-or-export-a-game-save", "job:quit-without-losing-progress"],
  render: mountBoth,
  async play({ canvasElement }) {
    const { phone, laptop } = await pages(canvasElement);

    let salt = 501;
    for (const page of [phone, laptop]) {
      await page.selectFile("save.a78", makeCartridge({ system: "a78", salt: salt++ }));
      await page.waitForPlaying();
      await page.waitForText("#save", "Saved");
    }

    for (const page of [phone, laptop]) {
      expect(page.visible("#save-panel")).toBe(true);
      for (const button of page.visibleElements("#save-panel .savebar button")) {
        expect(button.disabled).toBe(false);
      }
      expectFits(page);
    }

    // A phone stacks the panel: the sentence sits above its actions.
    const phoneSave = phone.box("#save");
    const phoneBar = phone.box("#save-panel .savebar");
    expect(phoneSave.bottom).toBeLessThanOrEqual(phoneBar.top + 1);

    // A laptop puts the sentence beside the actions, on one row.
    const laptopSave = laptop.box("#save");
    const laptopBar = laptop.box("#save-panel .savebar");
    expect(laptopSave.right).toBeLessThanOrEqual(laptopBar.left + 1);
    expect(Math.abs(laptopSave.top - laptopBar.top)).toBeLessThan(16);
  },
};
