// SPDX-License-Identifier: Apache-2.0
// Section stories. Each story mounts the real page twice — at 390 and 1280 —
// and asserts the section's controls and its layout at both widths: no
// horizontal overflow, and every action reachable. The page's own media queries
// respond to each iframe's width, so both layouts are the real ones.
import { expect } from "storybook/test";

import { makeCartridge } from "../../harness/fixtures.mjs";
import { harnessesFor, mountPage, waitFor } from "../../harness/page-frame.mjs";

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
    // The menu's tile row scrolls sideways on purpose; its own container owns
    // that overflow, so the page itself still never scrolls.
    if (element.closest(".menu-tiles")) continue;
    const rect = element.getBoundingClientRect();
    expect(rect.left).toBeGreaterThanOrEqual(-0.5);
    expect(rect.right).toBeLessThanOrEqual(viewport + 0.5);
  }
};

// The loaded page is locked to the viewport.
const expectNoPageScroll = page => {
  const root = page.document.documentElement;
  expect(Math.abs(root.scrollHeight - root.clientHeight)).toBeLessThanOrEqual(1);
};

const openMenu = async page => {
  page.document.querySelector("#pause").click();
  await waitFor(
    () => page.document.querySelector("#menu").classList.contains("is-open"),
    { message: "the menu to open" },
  );
};

export const Rail = {
  name: "Rail",
  tags: ["job:open-and-play-a-game"],
  render: mountBoth,
  async play({ canvasElement }) {
    const { phone, laptop } = await pages(canvasElement);

    let salt = 201;
    for (const page of [phone, laptop]) {
      await page.selectFile("rail.a78", makeCartridge({ system: "a78", salt: salt++ }));
      await page.waitForPlaying();
    }

    for (const page of [phone, laptop]) {
      expect(page.box(".rail").height).toBe(40);
      expect(page.text("#game-label")).toBe("Atari 7800");
      expect([...page.document.querySelectorAll("#rail-meta span")].map(span => span.textContent))
        .toEqual(["NTSC", "SaveKey off", "No controller"]);
      expect(page.document.querySelector("#file").accept).toBe(".nes,.a78,.bin");
      expectNoPageScroll(page);
      expectFits(page);
    }
  },
};

export const GameSettings = {
  name: "Game settings",
  tags: ["job:choose-region-or-savekey"],
  render: mountBoth,
  async play({ canvasElement }) {
    const { phone, laptop } = await pages(canvasElement);
    let salt = 301;
    for (const page of [phone, laptop]) {
      await page.selectFile("settings.a78", makeCartridge({ system: "a78", salt: salt++ }));
      await page.waitForPlaying();
      await openMenu(page);
      page.document.querySelector("#menu-settings").click();
    }

    for (const page of [phone, laptop]) {
      for (const selector of [
        "#sharp", "#reset", "#select", "#left-difficulty", "#right-difficulty",
        "#region", "#savekey",
      ]) {
        expect(page.visible(selector)).toBe(true);
      }
      expect(page.visible("#region-group")).toBe(true);
      expect(page.visible("#savekey-group")).toBe(true);
      expect(page.document.querySelector("#region").value).toBe("auto");
      expect(page.text("#region-hint")).toBe("From cartridge: NTSC");

      // Menu rows are 40 px; the inline controls in a settings row are 32 px
      // with a 44 px target.
      for (const control of page.visibleElements(".menu-sheet .menu-row")) {
        expect(control.getBoundingClientRect().height).toBeGreaterThanOrEqual(40);
      }
      for (const control of page.visibleElements(".menu-sheet button, .menu-sheet select")) {
        expect(control.getBoundingClientRect().height).toBeGreaterThanOrEqual(32);
      }
      expectFits(page);
    }
  },
};

export const Status = {
  name: "Status",
  tags: ["job:fix-a-failed-load"],
  render: mountBoth,
  async play({ canvasElement }) {
    const { phone, laptop } = await pages(canvasElement);

    for (const page of [phone, laptop]) {
      expect(page.text("#status"))
        .toBe("");
      expect(page.visible("#high-score")).toBe(false);
    }

    let salt = 401;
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
      // The refusal sits where the picture would be.
      expect(page.visible("#refusal")).toBe(true);
      expect(page.visible("#refusal-choose")).toBe(true);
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

    let salt = 501;
    for (const page of [phone, laptop]) {
      await page.selectFile("frame.nes", makeCartridge({ system: "nes", salt: salt++ }));
      await page.waitForPlaying();
      await page.waitForPicture();

      const screen = page.box(".screen");
      const viewport = page.document.documentElement.clientWidth;
      // The frame hugs the picture's fitted aspect (NES TV shape 293/240).
      expect(Math.abs(screen.width / screen.height - 293 / 240)).toBeLessThan(0.05);
      expect(screen.width).toBeLessThanOrEqual(viewport);
      expect(screen.height).toBeGreaterThanOrEqual(242);
      expect(page.visible("#screen")).toBe(true);
      expect(page.centerPixel()).toEqual([255, 207, 92, 255]);
      expectNoPageScroll(page);
      expectFits(page);
    }

    // On the laptop the frame is a bezel around the picture, not a band across
    // the page: it is far narrower than the window.
    const laptopViewport = laptop.document.documentElement.clientWidth;
    expect(laptop.box(".screen").width).toBeLessThan(laptopViewport - 100);
  },
};

export const Deck = {
  name: "Deck",
  tags: ["job:import-or-export-a-game-save", "job:quit-without-losing-progress"],
  render: mountBoth,
  async play({ canvasElement }) {
    const { phone, laptop } = await pages(canvasElement);

    let salt = 601;
    for (const page of [phone, laptop]) {
      await page.selectFile("save.a78", makeCartridge({ system: "a78", salt: salt++ }));
      await page.waitForPlaying();
      await page.waitForText("#save", "Saved");
    }

    for (const page of [phone, laptop]) {
      expect(page.visible("#save")).toBe(true);
      expect(page.visible("#save-options")).toBe(true);
      expect(page.document.querySelector("#save-options").getAttribute("aria-expanded"))
        .toBe("false");
      expect(page.document.querySelector("#save-panel").hidden).toBe(true);

      page.document.querySelector("#save-options").click();
      expect(page.visible("#save-panel")).toBe(true);
      expect(page.document.querySelector("#save-options").getAttribute("aria-expanded"))
        .toBe("true");
      for (const button of page.visibleElements("#save-panel .savebar button")) {
        expect(button.disabled).toBe(false);
      }
      // Opening the disclosure must not make the page scroll.
      expectNoPageScroll(page);
      expectFits(page);
    }

    // A phone stacks the save line above the disclosure; a laptop keeps the
    // line at the top of the deck either way.
    expect(phone.box("#save").bottom).toBeLessThanOrEqual(phone.box("#save-panel").top + 1);
    expect(laptop.box("#save").bottom).toBeLessThanOrEqual(laptop.box("#save-panel").top + 1);
  },
};
