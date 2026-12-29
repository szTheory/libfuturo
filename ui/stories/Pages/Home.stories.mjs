// SPDX-License-Identifier: Apache-2.0
// Home page stories. Each story mounts the real shipped page, installs a fake
// window.lfHome (the frozen bridge from plan 44-01), and asserts what the player
// sees. The fake deliberately attaches a path to every root and entry, so the
// story also proves the page drops it.
import { expect } from "storybook/test";

import { makeCartridge } from "../../harness/fixtures.mjs";
import {
  createHomeFixture,
  entryById,
  HOME_PATH,
  installHomeBridge,
  listing,
} from "../../harness/home-fixture.mjs";
import { harnessFor, mountPage, waitFor } from "../../harness/page-frame.mjs";

export default {
  title: "Pages/Home",
  parameters: {
    layout: "fullscreen",
    animation: false,
    docs: {
      description: {
        component:
          "The default FuturoPlayer surface: remembered folders, the games in the "
          + "selected folder, recently played games and the input status. The shell "
          + "owns every path; the page receives display names, opaque ids and enums.",
      },
    },
  },
};

const ROOT = { id: "r1", name: "Games" };
const NES_FOLDER = {
  id: "f1", name: "NES", kind: "folder", system: null, supported: true, reason: null,
};
const GAME_NES = {
  id: "g1", name: "Adventure Island", kind: "file", system: "nes", supported: true, reason: null,
};
const GAME_A78 = {
  id: "g2", name: "Asteroids", kind: "file", system: "a78", supported: true, reason: null,
};
const UNSUPPORTED = {
  id: "u1", name: "notes.txt", kind: "file", system: null, supported: false, reason: "unsupported",
};
const ROOT_LISTING = listing({
  root: ROOT,
  breadcrumb: [ROOT],
  entries: [NES_FOLDER, GAME_NES, GAME_A78, UNSUPPORTED],
});
const NESTED_LISTING = listing({
  root: ROOT,
  breadcrumb: [ROOT, NES_FOLDER],
  entries: [
    {
      id: "g3", name: "Super Mario Bros", kind: "file", system: "nes", supported: true, reason: null,
    },
  ],
});

const standardFixture = (overrides = {}) => createHomeFixture({
  roots: [ROOT],
  listings: { "r1:": ROOT_LISTING, "r1:f1": NESTED_LISTING },
  ...overrides,
});

const openHome = async (canvasElement, fixture) => {
  const page = harnessFor(canvasElement);
  await page.ready;
  installHomeBridge(page, fixture);
  await waitFor(() => fixture.calls.roots > 0, { message: "the home to ask for its roots" });
  return page;
};

const showFolders = async page => {
  page.document.querySelector("#home-folders").click();
  await waitFor(() => page.visible("#folders-view") && page.visible("#library-done"));
};

const rowCount = (page, selector) => page.document.querySelectorAll(selector).length;
const waitRows = (page, selector, count) => waitFor(
  () => rowCount(page, selector) === count,
  { message: `${selector} to have ${count} rows` },
);

const amberPrimaries = page => page
  .visibleElements(".button.primary, .menu-row.primary")
  .filter(element => page.document.defaultView.getComputedStyle(element).backgroundColor
    === "rgb(255, 207, 92)");

const installGamepad = (page, pads) => {
  Object.defineProperty(page.document.defaultView.navigator, "getGamepads", {
    configurable: true,
    value: () => pads,
  });
};
const makePad = () => ({
  connected: true,
  mapping: "standard",
  axes: [0, 0],
  buttons: Array.from({ length: 17 }, () => ({ pressed: false })),
});

// The folder browser offers Add folder when there are no remembered folders.
export const DiscoverRefresh = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = standardFixture();
    const page = await openHome(canvasElement, fixture);
    const doc = page.document;
    const cards = "#recents [data-game-system]";
    await waitFor(() => page.visible("#discover-games"));
    doc.querySelector("#discover-games").click();
    await waitRows(page, cards, 3);
    doc.querySelector("#library-done").click();
    await waitFor(() => !page.visible("#library-done"));
    delete fixture.listings["r1:"];
    doc.querySelector("#discover-games").click();
    await waitFor(() => page.visible("#library-done") && !page.visible("#discovery-status"));
    expect(rowCount(page, cards)).toBe(3);
    doc.querySelector("#library-done").click();
    await waitFor(() => !page.visible("#library-done"));
    fixture.listings["r1:"] = listing({ root: ROOT, breadcrumb: [ROOT], entries: [GAME_NES] });
    doc.querySelector("#discover-games").click();
    await waitRows(page, cards, 1);
    expect(doc.querySelector(cards).title).toBe(GAME_NES.name);
  },
};

export const DiscoverBySystem = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const entries = [GAME_NES, ...Array.from({ length: 40 }, (_, index) => ({
      ...GAME_NES, id: "color-" + index, name: "Color " + index + ".gbc", system: "gbc",
    }))];
    const fixture = standardFixture({
      listings: { "r1:": listing({ root: ROOT, breadcrumb: [ROOT], entries }) },
    });
    const page = await openHome(canvasElement, fixture);
    const doc = page.document;
    const canvas = doc.createElement("canvas");
    const titleArt = canvas.toDataURL();
    canvas.getContext("2d").fillRect(0, 0, 20, 20);
    const artwork = canvas.toDataURL();
    fixture.bridge.artwork = async (_id, details) => details ? { artwork, titleArt } : { titleArt };
    const filter = '#recents-filters [data-system="gbc"]';
    const cards = "#recents [data-game-system]";
    await waitFor(() => page.visible("#discover-games"));
    doc.querySelector("#discover-games").click();
    await waitFor(() => doc.querySelector(filter)?.querySelector("span")?.textContent === "40");
    const slots = rowCount(page, cards);
    doc.querySelector(filter).click();
    const selected = doc.querySelector(filter);
    expect(doc.defaultView.getComputedStyle(selected.querySelector("svg")).color)
      .toBe(doc.defaultView.getComputedStyle(selected).color);
    expect(doc.querySelector('#recents-filters [data-system="bin"]')).toBeNull();
    await waitFor(() => doc.querySelector(cards + " .recents-preview")?.src === artwork,
      { message: "the cover to replace the provisional title screen" });
    expect(doc.querySelector(cards + " .game-box img").src).toBe(artwork);
    for (const action of ["#shuffle-picks", null]) {
      expect(doc.querySelector(filter).getAttribute("aria-pressed")).toBe("true");
      expect(rowCount(page, cards + '[data-game-system="gbc"]')).toBe(slots);
      if (action) doc.querySelector(action).click();
    }
  },
};

export const WrappedDiscoveryFilters = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const entries = [GAME_NES, { ...GAME_NES, id: "md", system: "md", name: "Game.md" }];
    const page = await openHome(canvasElement, standardFixture({
      listings: { "r1:": listing({ root: ROOT, breadcrumb: [ROOT], entries }) },
    }));
    const doc = page.document;
    const win = doc.defaultView;
    await waitFor(() => page.visible("#discover-games"));
    doc.querySelector("#discover-games").click();
    const filters = doc.querySelector("#recents-filters");
    await waitFor(() => filters.querySelector('[data-system="md"]:enabled'));
    filters.style.width = "550px";
    const md = filters.querySelector('[data-system="md"]');
    expect(md.textContent).toBe("Mega Drive1");
    expect(md.querySelector('[data-glyph="system-md"]')).toBeTruthy();
    const pad = { ...makePad(), id: "Nintendo Switch Pro Controller" };
    const press = index => {
      for (const pressed of [true, false]) {
        pad.buttons[index].pressed = pressed;
        win.dispatchEvent(new win.CustomEvent("lf:controller", { detail: pad }));
      }
    };
    const above = filters.querySelector('[data-system="nes"]');
    expect(md.offsetTop).toBeGreaterThan(above.offsetTop);
    above.focus();
    press(13);
    expect(doc.activeElement).toBe(md);
    press(12);
    expect(doc.activeElement.offsetTop).toBe(above.offsetTop);
    press(13);
    press(1);
    expect(filters.querySelector('[data-system="md"]').getAttribute("aria-pressed")).toBe("true");
    press(16);
    await waitFor(() => !page.visible("#library-done"));
    expect(doc.activeElement).toBe(doc.querySelector("#discover-games"));
  },
};

export const NoFolders = {
  tags: ["job:add-a-folder", "job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = createHomeFixture({ roots: [], listings: {} });
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);

    expect(rowCount(page, "#home-roots .home-row")).toBe(0);
    // The empty state is a block: a title and one sentence, not a dead line.
    expect(page.text("#home-roots-empty .home-empty-title")).toBe("No folders yet");
    expect(page.text("#home-roots-empty .home-empty-note"))
      .toBe("Add a folder to browse your games.");
    expect(page.visible("#home-roots-empty")).toBe(true);
    expect(page.text("#home-empty-title")).toBe("No games yet");
    expect(page.text("#home-empty-note")).toBe("Add a folder to see its games here.");
    expect(page.visible("#home-add-folder-empty")).toBe(true);
    expect(page.visible("#home-add-folder")).toBe(false);
    expect(page.visible("#home-remove-folder")).toBe(false);
    expect(page.text("#home-controller-text")).toBe("No controller");
    expect(page.document.querySelector("#home-controller").dataset.connected).toBe("false");
    expect(page.document.querySelector(".controller-off svg")?.dataset.glyph).toBe("launcher-controller-off");
    expect(amberPrimaries(page)).toHaveLength(0);
    expect(page.document.body.textContent).not.toContain(HOME_PATH);
  },
};

// One remembered folder: folders first, then playable games, then unsupported
// files with their reason. Every row is 40 px.
export const OneRoot = {
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = standardFixture();
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", 4);

    const roots = page.visibleElements("#home-roots .home-row");
    expect(roots).toHaveLength(1);
    expect(roots[0].textContent).toContain("Games");
    expect(roots[0].getAttribute("aria-current")).toBe("true");
    expect(page.text("#home-breadcrumb .home-crumb")).toBe("Games");
    expect(page.document.querySelector("#home-breadcrumb .home-crumb")
      .getAttribute("aria-current")).toBe("page");

    const rows = page.visibleElements("#home-files .home-row");
    expect(rows.map(row => row.querySelector(".home-row-name").textContent)).toEqual([
      "NES", "Adventure Island", "Asteroids", "notes.txt",
    ]);
    // Games are grouped by machine: the heading carries the system, the folder
    // and the unopenable file keep their own meta.
    // Folders are under the FOLDERS heading and games under their system, so
    // only the unopenable file keeps a meta of its own.
    expect(rows.map(row => row.querySelector(".home-row-meta")?.textContent ?? "")).toEqual([
      "", "", "", "Not a game",
    ]);
    expect([...page.document.querySelectorAll("#home-files .home-group-title")]
      .map(title => title.textContent)).toEqual(["NES", "Atari 7800", "Not playable"]);
    // The panel is tied to the selected folder: a slash in the gap at the row's
    // centre, and the folder's contents counted beside its name.
    const connector = page.document.querySelector("#home-connector");
    expect(connector.hidden).toBe(false);
    const rowBox = roots[0].getBoundingClientRect();
    const connectorBox = connector.getBoundingClientRect();
    expect(Math.abs((connectorBox.top + connectorBox.height / 2)
      - (rowBox.top + rowBox.height / 2))).toBeLessThanOrEqual(2);
    // The count sits under the folder's name, not across the panel.
    expect(page.text("#home-count")).toBe("2 games");
    const nameBox = page.document.querySelector("#home-breadcrumb").getBoundingClientRect();
    const countBox = page.document.querySelector("#home-count").getBoundingClientRect();
    expect(countBox.top).toBeGreaterThanOrEqual(nameBox.bottom - 1);
    // The count starts on the name's own text baseline, not under its glyph.
    const textLeft = element => {
      const node = page.document.createTreeWalker(element, NodeFilter.SHOW_TEXT).nextNode();
      const range = page.document.createRange();
      range.selectNodeContents(node);
      return range.getBoundingClientRect().left;
    };
    expect(Math.abs(textLeft(page.document.querySelector("#home-count"))
      - textLeft(page.document.querySelector('#home-breadcrumb [aria-current="page"]'))))
      .toBeLessThanOrEqual(1);

    // The folder actions are section controls, never rows: they sit in the
    // section head, outside the list they act on.
    const addFolder = page.document.querySelector("#home-add-folder");
    expect(page.document.querySelector("#home-roots").contains(addFolder)).toBe(false);
    expect(addFolder.closest(".home-section-head")).toBeTruthy();
    expect(addFolder.getAttribute("aria-label")).toBe("Add folder");

    expect(rows[3].getAttribute("aria-disabled")).toBe("true");
    for (const row of rows) {
      expect(row.getBoundingClientRect().height).toBeGreaterThanOrEqual(40);
    }
    // A folder, a game and a file the page cannot open each carry their own
    // glyph, with extra room for the illustrated consoles.
    expect(rows.map(row => row.querySelector(":scope > svg")?.dataset.glyph ?? "missing"))
      .toEqual(["folder", "system-nes", "system-a78", "file"]);
    for (const row of [...rows, ...roots]) {
      const glyph = row.querySelector(":scope > svg");
      expect(glyph).toBeTruthy();
      expect(glyph.getBoundingClientRect().width).toBe(glyph.dataset.glyph.startsWith("system-") ? 30 : 16);
    }
    expect(page.document.body.textContent).not.toContain(HOME_PATH);
    // The home carries no decorative rules: folders, files and the games panel
    // are separated by tone and space. Check only elements that render.
    const rules = [...page.document.querySelectorAll("*")].filter(element => {
      if (!element.getClientRects().length) return false;
      const style = page.document.defaultView.getComputedStyle(element);
      return ["Top", "Right", "Bottom", "Left"].some(side => parseFloat(style[`border${side}Width`]) > 0
        && style[`border${side}Style`] !== "none"
        && style[`border${side}Color`] !== "rgba(0, 0, 0, 0)");
    });
    expect(rules.map(element => element.id || element.className)).toEqual([]);
  },
};

// A folder that mixes machines reads as one group per system in a stable
// order, with the files the page cannot open last. The keyboard still walks
// the groups as one list.
export const GroupedBySystem = {
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const folder = {
      id: "f2", name: "Handhelds", kind: "folder", system: null, supported: true, reason: null,
    };
    const entries = [
      folder,
      { id: "n1", name: "Adventure Island", kind: "file", system: "nes", supported: true, reason: null },
      { id: "n2", name: "Kirby's Adventure", kind: "file", system: "nes", supported: true, reason: null },
      { id: "a1", name: "Asteroids", kind: "file", system: "a78", supported: true, reason: null },
      { id: "a2", name: "Centipede", kind: "file", system: "a78", supported: true, reason: null },
      { id: "u1", name: "notes.txt", kind: "file", system: null, supported: false, reason: "unsupported" },
      { id: "u2", name: "empty.bin", kind: "file", system: null, supported: false, reason: "empty" },
    ];
    const fixture = createHomeFixture({
      roots: [ROOT],
      listings: { "r1:": listing({ root: ROOT, breadcrumb: [ROOT], entries }) },
    });
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", entries.length);

    expect([...page.document.querySelectorAll("#home-files .home-group-title")]
      .map(title => title.textContent)).toEqual(["NES", "Atari 7800", "Not playable"]);
    expect([...page.document.querySelectorAll("#home-files .home-row-name")]
      .map(name => name.textContent)).toEqual([
      "Handhelds", "Adventure Island", "Kirby's Adventure",
      "Asteroids", "Centipede", "empty.bin", "notes.txt",
    ]);
    // The heading carries the system; only the folder and the unopenable files
    // keep a meta of their own.
    expect([...page.document.querySelectorAll("#home-files .home-row-meta")]
      .map(meta => meta.textContent)).toEqual(["Empty file", "Not a game"]);

    // ArrowDown crosses a group boundary; the roving tab stop follows. The last
    // NES row steps into the Atari group.
    const win = page.document.defaultView;
    const press = key => page.document.dispatchEvent(
      new win.KeyboardEvent("keydown", { key, bubbles: true }),
    );
    page.document.querySelector('#home-files [data-entry-id="n2"]').focus();
    press("ArrowDown");
    await waitFor(
      () => page.document.activeElement === page.document.querySelector('#home-files [data-entry-id="a1"]'),
      { message: "ArrowDown to cross into the Atari group" },
    );
    expect(page.document.activeElement.tabIndex).toBe(0);
  },
};

// A folder row opens the folder; the breadcrumb names the way back; Backspace
// goes up one level.
export const NestedFolder = {
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = standardFixture();
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", 4);

    page.document.querySelector('#home-files [data-entry-id="f1"]').click();
    await waitFor(
      () => fixture.calls.list.some(call => call.rootId === "r1" && call.folderId === "f1"),
      { message: "the home to list the NES folder" },
    );
    await waitRows(page, "#home-files .home-row", 1);
    expect(page.text("#home-files .home-row-name")).toBe("Super Mario Bros");
    expect(page.document.activeElement).toBe(page.document.querySelector("#home-files .home-row"));
    const crumbs = page.visibleElements("#home-breadcrumb .home-crumb");
    expect(crumbs.map(crumb => crumb.textContent)).toEqual(["Games", "NES"]);
    expect(crumbs[1].getAttribute("aria-current")).toBe("page");

    page.document.dispatchEvent(new page.document.defaultView.KeyboardEvent(
      "keydown", { key: "Backspace", bubbles: true },
    ));
    await waitFor(
      () => fixture.calls.list.some(call => call.rootId === "r1" && call.folderId === null
        && fixture.calls.list.indexOf(call) > 0),
      { message: "Backspace to return to the root" },
    );
    await waitRows(page, "#home-files .home-row", 4);
    expect(page.visibleElements("#home-breadcrumb .home-crumb")
      .map(crumb => crumb.textContent)).toEqual(["Games"]);
  },
};

// Focusing a playable game keeps the file picker primary. Activating the row
// opens by id without touching a file dialog.
export const OpenWithKeyboard = {
  tags: ["job:browse-and-open-a-game", "job:open-and-play-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    let fixture;
    fixture = createHomeFixture({
      roots: [ROOT],
      listings: { "r1:": ROOT_LISTING },
      open: async id => {
        const entry = entryById(fixture, id);
        if (!entry) return { ok: false, reason: "missing" };
        const input = page.document.querySelector("#file");
        const transfer = new DataTransfer();
        transfer.items.add(new File(
          [makeCartridge({ system: entry.system, salt: 401 })],
          `${entry.name}.${entry.system}`,
          { type: "application/octet-stream" },
        ));
        input.files = transfer.files;
        input.dispatchEvent(new Event("change", { bubbles: true }));
        return { ok: true };
      },
    });
    installHomeBridge(page, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", 4);

    let dialogs = 0;
    const input = page.document.querySelector("#file");
    const original = input.click;
    input.click = () => { dialogs += 1; };
    try {
      const row = page.document.querySelector('#home-files [data-entry-id="g1"]');
      row.focus();
      expect(page.document.querySelector("#home-play")).toBeNull();
      expect(amberPrimaries(page)).toHaveLength(0);
      row.click();
      const status = await page.waitForPlaying();
      expect(status).toMatch(/^Playing/);
    } finally {
      input.click = original;
    }
    expect(fixture.calls.open).toEqual(["g1"]);
    expect(dialogs).toBe(0);
  },
};

// An unsupported file is visible with its reason, cannot be opened, and says so.
export const UnsupportedFile = {
  tags: ["job:browse-and-open-a-game", "job:fix-a-failed-load"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = standardFixture();
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", 4);

    const row = page.document.querySelector('#home-files [data-entry-id="u1"]');
    expect(row.getAttribute("aria-disabled")).toBe("true");
    expect(row.querySelector(".home-row-meta").textContent).toBe("Not a game");
    row.click();
    await waitFor(
      () => page.text("#home-note") === "This file isn't a game FuturoPlayer can play.",
      { message: "the unsupported-file reason" },
    );
    expect(page.visible("#home-note")).toBe(true);
    expect(fixture.calls.open).toEqual([]);
  },
};

// Add folder adds a root and shows its games; the new root becomes current.
export const AddFolder = {
  tags: ["job:add-a-folder", "job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = createHomeFixture({ roots: [], listings: {} });
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    expect(page.visible("#home-add-folder-empty")).toBe(true);

    page.document.querySelector("#home-add-folder-empty").click();
    await waitFor(() => fixture.calls.addFolder === 1, { message: "Add folder" });
    await waitRows(page, "#home-roots .home-row", 1);
    await waitRows(page, "#home-files .home-row", 1);
    expect(page.text("#home-roots .home-row-name")).toBe("More games");
    expect(page.document.querySelector("#home-roots .home-row").getAttribute("aria-current"))
      .toBe("true");
    expect(page.text("#home-files .home-row-name")).toBe("Bubble Bobble");
    expect(page.text("#home-breadcrumb .home-crumb")).toBe("More games");
    expect(page.document.body.textContent).not.toContain(HOME_PATH);
  },
};

// A connected controller is named in the status strip; the d-pad moves and A
// opens the focused game without the keyboard.
export const ControllerConnected = {
  tags: ["job:use-a-controller-in-the-home", "job:connect-a-controller"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = standardFixture();
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", 4);

    const pad = makePad();
    installGamepad(page, [pad]);
    await waitFor(() => page.text("#home-controller-text") === "Controller connected", {
      message: "the status strip to show the controller",
    });

    const controller = page.document.querySelector("#home-controller");
    expect(controller.dataset.connected).toBe("true");
    expect(controller.hasAttribute("data-active")).toBe(false);
    page.document.querySelector("#home-files .home-row").focus();
    pad.buttons[13].pressed = true;
    await waitFor(
      () => page.document.activeElement === page.document.querySelector('#home-files [data-entry-id="g1"]'),
      { message: "the d-pad to move to the first game" },
    );
    expect(controller.hasAttribute("data-active")).toBe(false);
    pad.buttons[13].pressed = false;
    await new Promise(resolve => setTimeout(resolve, 80));
    expect(controller.dataset.connected).toBe("true");
    pad.buttons[0].pressed = true;
    await waitFor(() => fixture.calls.open.length === 1, { message: "A to open the game" });
    pad.buttons[0].pressed = false;
    expect(fixture.calls.open).toEqual(["g1"]);
  },
};

export const ControllerTest = {
  name: "Controllers",
  tags: ["job:connect-a-controller", "job:use-a-controller-in-the-home"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = await openHome(canvasElement, standardFixture());
    const pad = { ...makePad(), id: "Nintendo Switch Pro Controller", index: 0 };
    const second = { ...makePad(), id: "Xbox Wireless Controller", index: 1 };
    installGamepad(page, [pad, second]);
    await page.waitForText("#home-controller-text", "Switch Pro Controller connected");
    page.document.querySelector("#home-controller").click();
    await waitRows(page, ".controller-device", 2);
    expect(page.text(".controller-device strong")).toBe("Switch Pro Controller");
    expect(page.text(".controller-slot")).toBe("Player 1");
    pad.buttons[9].pressed = true;
    await waitFor(() => page.document.querySelector('[data-pad="9"]').hasAttribute("data-pressed"));
    expect(page.visible("#controller-test")).toBe(true);
    pad.buttons[9].pressed = false;
    await waitFor(() => !page.document.querySelector(".controller-device").hasAttribute("data-active"));
    expect(page.text(".controller-device small")).toBe("Connected");
    pad.buttons[1].pressed = true;
    pad.buttons[13].pressed = true;
    await waitFor(() => page.document.querySelector('[data-pad="1"]').hasAttribute("data-pressed"), {
      message: "the Switch A button to light up",
    });
    expect(page.text('[data-pad="1"]')).toBe("A");
    expect(page.text(".controller-device small")).toBe("Connected");
    expect(page.document.querySelector(".controller-device").hasAttribute("data-active")).toBe(true);
    pad.buttons[1].pressed = false;
    pad.buttons[13].pressed = false;
    pad.axes = [0.5, -0.5, -1, 0];
    const left = page.document.querySelector('[data-pad="10"]');
    const right = page.document.querySelector('[data-pad="11"]');
    await waitFor(() => left.hasAttribute("transform") && right.hasAttribute("transform"));
    expect(left.getAttribute("transform")).toBe("translate(8 -8)");
    expect(right.getAttribute("transform")).toBe("translate(-16 0)");
    expect(left.hasAttribute("data-clicked")).toBe(false);
    expect(right.hasAttribute("data-clicked")).toBe(false);
    pad.buttons[10].pressed = true;
    pad.buttons[11].pressed = true;
    await waitFor(() => left.hasAttribute("data-clicked") && right.hasAttribute("data-clicked"));
    expect(left.textContent.trim()).toBe("L3");
    expect(right.textContent.trim()).toBe("R3");
    pad.buttons[10].pressed = false;
    pad.buttons[11].pressed = false;
    pad.axes = [0, 0, 0, 0];
    await waitFor(() => !page.document.querySelector(".controller-device").hasAttribute("data-active"));
    expect(page.text(".controller-device small")).toBe("Connected");
    expect(left.hasAttribute("transform")).toBe(false);
    expect(right.hasAttribute("transform")).toBe(false);
    expect(page.document.querySelector("[data-pressed]")).toBeNull();
    expect(page.visible("#controller-test")).toBe(true);
    expect(page.visible(".launcher")).toBe(false);
    expect(page.document.activeElement.id).toBe("controller-done");
    page.document.querySelector("#controller-done").click();
    await waitFor(() => page.visible(".launcher"), { message: "Done to return to the launcher" });
    expect(page.document.activeElement.id).toBe("home-controller");
    page.document.defaultView.history.forward();
    await waitFor(() => page.visible("#controller-test"), { message: "Forward to reopen the test" });
    // Show live input in the catalog without navigating away from the test.
    pad.buttons[1].pressed = true;
    await waitFor(() => page.document.querySelector(".controller-device").hasAttribute("data-active"));
    pad.buttons[1].pressed = false;

    // Preview a second pad, then explicitly assign it and finish.
    second.buttons[9].pressed = true;
    await waitFor(() => page.text('[data-pad="9"]') === "Start");
    expect(page.visible("#controller-test")).toBe(true);
    const rows = page.document.querySelectorAll(".controller-device");
    expect(rows[0].querySelector(".controller-slot").hidden).toBe(false);
    second.buttons[9].pressed = false;
    second.buttons[4].pressed = second.buttons[5].pressed = true;
    await waitFor(() => !rows[1].querySelector(".controller-slot").hidden);
    expect(rows[0].querySelector(".controller-slot").hidden).toBe(true);
    second.buttons[4].pressed = second.buttons[5].pressed = false;
    second.buttons[1].pressed = true;
    await waitFor(() => page.visible(".launcher"), { message: "hold B to confirm Player 1" });
    second.buttons[1].pressed = false;
    await page.waitForText("#home-controller-text", "Xbox controller connected");
  },
};

// At 390 the columns stack, every row stays 40 px and nothing scrolls sideways.
export const Phone = {
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage({ width: 390, height: "844px" }).element,
  async play({ canvasElement }) {
    const fixture = standardFixture();
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", 4);

    const overflow = page.horizontalOverflow();
    expect(overflow.scrollWidth).toBeLessThanOrEqual(overflow.clientWidth);
    for (const row of page.visibleElements(".home-row")) {
      expect(row.getBoundingClientRect().height).toBeGreaterThanOrEqual(40);
    }
    // The rail sits above the game list at phone width.
    expect(page.box("#home-roots").bottom).toBeLessThanOrEqual(page.box(".home-main").top + 1);
    const viewport = page.document.documentElement.clientWidth;
    for (const element of page.visibleElements("button, label[for='file']")) {
      const box = element.getBoundingClientRect();
      expect(box.left).toBeGreaterThanOrEqual(-0.5);
      expect(box.right).toBeLessThanOrEqual(viewport + 0.5);
    }
  },
};

// The keyboard reaches every column: arrows move within a list and between the
// columns, Tab follows the roving tabindex, and one row per list is tabbable.
export const KeyboardFocus = {
  tags: ["job:browse-and-open-a-game", "job:add-a-folder"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = standardFixture();
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", 4);
    const win = page.document.defaultView;
    const press = key => page.document.dispatchEvent(
      new win.KeyboardEvent("keydown", { key, bubbles: true }),
    );

    const rootRows = page.document.querySelectorAll("#home-roots .home-row");
    expect([...rootRows].filter(row => row.tabIndex === 0)).toHaveLength(1);
    expect([...rootRows].filter(row => row.tabIndex === -1)).toHaveLength(0);
    const fileRows = page.document.querySelectorAll("#home-files .home-row");
    expect([...fileRows].filter(row => row.tabIndex === 0)).toHaveLength(1);
    expect([...fileRows].filter(row => row.tabIndex === -1)).toHaveLength(3);

    fileRows[0].focus();
    press("ArrowDown");
    await waitFor(
      () => page.document.activeElement === page.document.querySelector('#home-files [data-entry-id="g1"]'),
      { message: "ArrowDown to move within the game list" },
    );
    // The roving tab stop follows focus: the old row leaves the Tab order.
    expect(page.document.activeElement.tabIndex).toBe(0);
    expect(fileRows[0].tabIndex).toBe(-1);
    press("ArrowRight");
    expect(page.document.activeElement.id).toBe("library-done");
    press("ArrowDown");
    press("ArrowLeft");
    await waitFor(
      () => page.document.querySelector("#home-roots").contains(page.document.activeElement),
      { message: "ArrowLeft to move to the folders column" },
    );
    expect(page.document.activeElement.tabIndex).toBe(0);
    press("ArrowRight");
    await waitFor(
      () => page.document.querySelector("#home-files").contains(page.document.activeElement),
      { message: "ArrowRight to return to the game list" },
    );

    const trusted = await page.pressTab();
    if (!trusted) {
      // The catalog has no trusted keyboard. The roving tabindex above is the
      // shipped rule; the automated gate proves the real Tab order.
      return;
    }
    // Start from Done, then follow the real Tab order into the folder browser:
    // the section actions first, then the folders, then the game list. Walk the
    // order instead of counting Tabs, so adding a control cannot hide a
    // regression in the list's own tab stop.
    page.document.querySelector("#library-done").focus();
    await page.pressTab();
    await waitFor(
      () => page.document.activeElement === page.document.querySelector("#home-add-folder"),
      { message: "Tab to reach Add folder" },
    );
    await page.pressTab();
    await waitFor(
      () => page.document.activeElement === page.document.querySelector("#home-remove-folder"),
      { message: "Tab to reach Remove folder" },
    );
    await page.pressTab();
    await waitFor(
      () => page.document.querySelector("#home-roots").contains(page.document.activeElement),
      { message: "Tab to reach the folders column" },
    );
    for (let step = 0; step < 8; step += 1) {
      if (page.document.querySelector("#home-files").contains(page.document.activeElement)) break;
      await page.pressTab();
    }
    await waitFor(
      () => page.document.querySelector("#home-files").contains(page.document.activeElement),
      { message: "Tab to reach the game list" },
    );
  },
};

// Without the shell bridge and without a folder picker the home is honest: it
// states the limit and sends Add folder to the file picker.
export const BrowserFallback = {
  tags: ["job:add-a-folder", "job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await showFolders(page);
    const win = page.document.defaultView;
    try { delete win.lfHome; } catch { /* a bridge is optional */ }
    for (const target of [win, win.Window?.prototype].filter(Boolean)) {
      try {
        Object.defineProperty(target, "showDirectoryPicker", {
          configurable: true,
          value: undefined,
        });
      } catch {
        // A non-configurable picker stays; the story then checks the fallback
        // only when the picker is really absent.
      }
    }
    win.dispatchEvent(new win.CustomEvent("lf:home-refresh"));
    await waitFor(() => page.visible("#home-roots-note"), {
      message: "the browser limitation note",
    });
    expect(page.text("#home-roots-note"))
      .toBe("This browser can't browse folders. Choose a game file, or play a recent game.");
    expect(page.text("#home-empty-title")).toBe("No games yet");

    let dialogs = 0;
    const input = page.document.querySelector("#file");
    const original = input.click;
    input.click = () => { dialogs += 1; };
    try {
      page.document.querySelector("#home-add-folder-empty").click();
      await waitFor(() => dialogs === 1, { message: "Add folder to open the file picker" });
    } finally {
      input.click = original;
    }
    expect(page.text("#home-note"))
      .toBe("This browser can't browse folders. Choose a game file, or play a recent game.");
  },
};

const fakeFileHandle = (name, bytes) => ({
  kind: "file",
  name,
  getFile: async () => new File([bytes], name, { type: "application/octet-stream" }),
});
const fakeDirectoryHandle = (name, children) => ({
  kind: "directory",
  name,
  async *entries() {
    for (const [childName, handle] of Object.entries(children)) yield [childName, handle];
  },
});

// Where the File System Access directory picker exists, Add folder opens it and
// the home browses the returned handle. The game opens through the page's own
// load path, and no file dialog is touched.
export const BrowserDirectoryPicker = {
  tags: ["job:add-a-folder", "job:browse-and-open-a-game", "job:open-and-play-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await showFolders(page);
    const win = page.document.defaultView;
    try { delete win.lfHome; } catch { /* a bridge is optional */ }
    const directory = fakeDirectoryHandle("Games", {
      "Adventure Island.nes": fakeFileHandle(
        "Adventure Island.nes",
        makeCartridge({ system: "nes", salt: 501 }),
      ),
      "notes.txt": fakeFileHandle("notes.txt", new Uint8Array([1, 2, 3])),
    });
    let pickers = 0;
    Object.defineProperty(win, "showDirectoryPicker", {
      configurable: true,
      value: async () => { pickers += 1; return directory; },
    });
    win.dispatchEvent(new win.CustomEvent("lf:home-refresh"));

    let dialogs = 0;
    const input = page.document.querySelector("#file");
    const original = input.click;
    input.click = () => { dialogs += 1; };
    try {
      page.document.querySelector("#home-add-folder-empty").click();
      await waitFor(() => pickers === 1, { message: "the directory picker" });
      await waitRows(page, "#home-roots .home-row", 1);
      await waitRows(page, "#home-files .home-row", 2);
      expect(page.text("#home-roots .home-row-name")).toBe("Games");
      const rows = page.visibleElements("#home-files .home-row");
      expect(rows.map(row => row.querySelector(".home-row-name").textContent)).toEqual([
        "Adventure Island.nes", "notes.txt",
      ]);
      expect(rows[1].getAttribute("aria-disabled")).toBe("true");

      page.document.querySelector('#home-files [data-entry-id]').click();
      const status = await page.waitForPlaying();
      expect(status).toMatch(/^Playing/);
    } finally {
      input.click = original;
    }
    expect(dialogs).toBe(0);
    expect(page.document.body.textContent).not.toContain(HOME_PATH);
  },
};

// The system filter: a quiet row of chips above the games, present only when the
// open folder mixes machines. It filters the list; it never becomes a library.
export const SystemFilter = {
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const folder = {
      id: "f2", name: "Handhelds", kind: "folder", system: null, supported: true, reason: null,
    };
    const entries = [
      folder,
      { id: "n1", name: "Adventure Island", kind: "file", system: "nes", supported: true, reason: null },
      { id: "n2", name: "Kirby's Adventure", kind: "file", system: "nes", supported: true, reason: null },
      { id: "a1", name: "Asteroids", kind: "file", system: "a78", supported: true, reason: null },
      { id: "a2", name: "Centipede", kind: "file", system: "a78", supported: true, reason: null },
      { id: "u1", name: "notes.txt", kind: "file", system: null, supported: false, reason: "unsupported" },
    ];
    const fixture = createHomeFixture({
      roots: [ROOT],
      listings: { "r1:": listing({ root: ROOT, breadcrumb: [ROOT], entries }) },
    });
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", entries.length);

    const chips = () => [...page.document.querySelectorAll("#home-systems .button")];
    expect(chips().map(chip => chip.textContent)).toEqual(["All games", "NES 2", "Atari 7800 2"]);
    expect(chips().map(chip => chip.getAttribute("aria-pressed"))).toEqual(["true", "false", "false"]);
    expect(chips()[1].querySelector("svg")?.dataset.glyph).toBe("system-nes");
    expect(chips()[2].querySelector("svg")?.dataset.glyph).toBe("system-a78");

    chips()[1].click();
    await waitRows(page, "#home-files .home-row", 2);
    expect([...page.document.querySelectorAll("#home-files .home-row-name")]
      .map(name => name.textContent)).toEqual(["Adventure Island", "Kirby's Adventure"]);
    // The filter names the machine, so no group heading and no folders remain.
    expect(page.document.querySelectorAll("#home-files .home-group-title")).toHaveLength(0);
    expect(page.document.querySelectorAll("#home-files .home-row.folder")).toHaveLength(0);
    expect(chips()[1].getAttribute("aria-pressed")).toBe("true");

    chips()[0].click();
    await waitRows(page, "#home-files .home-row", entries.length);
    expect(chips()[0].getAttribute("aria-pressed")).toBe("true");
  },
};

// A folder that holds one machine gets no filter row at all.
export const SystemFilterHidden = {
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const entries = [
      { id: "n1", name: "Adventure Island", kind: "file", system: "nes", supported: true, reason: null },
      { id: "n2", name: "Kirby's Adventure", kind: "file", system: "nes", supported: true, reason: null },
    ];
    const fixture = createHomeFixture({
      roots: [ROOT],
      listings: { "r1:": listing({ root: ROOT, breadcrumb: [ROOT], entries }) },
    });
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", entries.length);
    expect(page.document.querySelector("#home-systems").hidden).toBe(true);
    // One machine needs no group heading above its own games.
    expect(page.document.querySelectorAll("#home-files .home-group-title")).toHaveLength(0);
  },
};

// A real folder view: a large folder keeps its path and filter fixed and scrolls
// inside the panel, so the page itself never grows with the list.
export const LongFolder = {
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const entries = Array.from({ length: 30 }, (_, index) => ({
      id: `g${index}`,
      name: `Game ${String(index + 1).padStart(2, "0")}`,
      kind: "file",
      system: "nes",
      supported: true,
      reason: null,
    }));
    const fixture = createHomeFixture({
      roots: [ROOT, ...Array.from({ length: 24 }, (_, index) => ({
        id: "folder-" + index, name: "Folder " + index,
      }))],
      listings: { "r1:": listing({ root: ROOT, breadcrumb: [ROOT], entries }) },
    });
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", entries.length);

    const list = page.document.querySelector("#home-files");
    const roots = page.document.querySelector("#home-roots");
    const viewport = page.document.defaultView.innerHeight;
    expect(roots.clientHeight).toBeGreaterThan(viewport * 0.4);
    expect(roots.scrollHeight).toBeGreaterThan(roots.clientHeight);
    expect(roots.getBoundingClientRect().bottom).toBeLessThanOrEqual(viewport - 28);
    expect(list.getBoundingClientRect().bottom).toBeLessThanOrEqual(viewport - 28);
    expect(Math.abs(roots.getBoundingClientRect().bottom - list.getBoundingClientRect().bottom)).toBeLessThan(2);
    const panel = page.document.querySelector(".home-main");
    const style = page.document.defaultView.getComputedStyle(list);
    expect(style.overflowY).toBe("auto");
    expect(list.scrollHeight).toBeGreaterThan(list.clientHeight);
    expect(panel.getBoundingClientRect().bottom).toBeLessThanOrEqual(page.document.defaultView.innerHeight);
    // The folder path stays where it is while the list moves.
    const path = page.document.querySelector("#home-breadcrumb").getBoundingClientRect().top;
    list.scrollTop = 400;
    expect(list.scrollTop).toBeGreaterThan(0);
    expect(page.document.querySelector("#home-breadcrumb").getBoundingClientRect().top).toBe(path);
    page.document.body.dataset.controllerInput = "";
    list.querySelector(".home-row").focus();
    const track = list.nextElementSibling;
    await waitFor(() => !track.hidden && page.document.defaultView.getComputedStyle(track).visibility === "visible");
    list.scrollTop = list.scrollHeight;
    await waitFor(() => parseFloat(track.style.getPropertyValue("--thumb-offset")) > 0);
    expect(parseFloat(track.style.getPropertyValue("--thumb-height"))).toBeLessThan(track.clientHeight);

    const win = page.document.defaultView;
    const pad = makePad();
    const send = () => win.dispatchEvent(new win.CustomEvent("lf:controller", { detail: pad }));
    const tap = index => {
      pad.buttons[index].pressed = true;
      send();
      pad.buttons[index].pressed = false;
      send();
    };
    const rows = [...list.querySelectorAll(".home-row")];
    const centered = () => {
      const row = page.document.activeElement.getBoundingClientRect();
      const viewport = list.getBoundingClientRect();
      return Math.abs(row.top + row.height / 2 - viewport.top - viewport.height / 2) < 2;
    };
    list.scrollTop = 0;
    send();
    tap(13);
    expect(list.scrollTop).toBe(0);
    const matchMedia = win.matchMedia;
    try {
      win.matchMedia = query => query.includes("prefers-reduced-motion") ? { matches: false } : matchMedia.call(win, query);
      tap(5);
      const firstPage = rows.indexOf(page.document.activeElement);
      expect(firstPage).toBeGreaterThan(2);
      expect(list.scrollTop).toBe(0);
      await waitFor(() => list.scrollTop > 0);
      tap(13);
      tap(12);
      expect(page.document.activeElement).toBe(rows[firstPage]);
      await waitFor(centered, { message: "the selected row to settle in the middle" });
      tap(4);
      await waitFor(() => list.scrollTop === 0);
    } finally {
      win.matchMedia = matchMedia;
    }
    tap(5);
    expect(centered()).toBe(true);
  },
};

// The launcher's lead is an info card: one message and its one action, a tone
// rather than a box, with the glyph switching to a warning when the message is
// an error.
export const NoticeCard = {
  tags: ["job:open-and-play-a-game", "job:fix-a-failed-load"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = createHomeFixture({ roots: [], listings: {} });
    const page = await openHome(canvasElement, fixture);
    const card = page.document.querySelector(".launcher-lead.notice-card");
    const status = page.document.querySelector("#status");
    const action = page.document.querySelector("#home-open");
    const win = page.document.defaultView;
    const style = element => win.getComputedStyle(element);

    // Idle: no message, so the card is not a card — the action alone.
    expect(status.textContent).toBe("");
    expect(style(card).backgroundColor).toBe("rgba(0, 0, 0, 0)");
    expect(card.contains(action)).toBe(false);
    expect(action.nextElementSibling.id).toBe("home-folders");
    expect(status.getAttribute("role")).toBe("status");
    expect(status.getAttribute("aria-live")).toBe("polite");

    // A message turns the same element into the info card.
    status.textContent = "Loading game...";
    expect(style(card).backgroundColor).not.toBe("rgba(0, 0, 0, 0)");
    const info = card.querySelector(".notice-glyph-info");
    const alert = card.querySelector(".notice-glyph-alert");
    expect(style(info).display).not.toBe("none");
    expect(style(alert).display).toBe("none");

    // An error turns it into a warning: the glyph swaps and the sentence takes
    // the danger colour.
    status.classList.add("error");
    expect(style(info).display).toBe("none");
    expect(style(alert).display).not.toBe("none");
    expect(style(status).color).toBe(page.document.documentElement.dataset.theme === "light" ? "rgb(177, 58, 50)" : "rgb(255, 143, 133)");
  },
};


// The controls sheet: `?` or the strip's actions open one modal card with the
// controller state and the keys; Escape closes it and focus returns.
export const ShortcutsSheet = {
  tags: ["job:use-a-controller-in-the-home", "job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const fixture = createHomeFixture({ roots: [ROOT], listings: { "r1:": ROOT_LISTING } });
    const page = await openHome(canvasElement, fixture);
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", 4);
    const win = page.document.defaultView;
    const press = key => page.document.dispatchEvent(
      new win.KeyboardEvent("keydown", { key, bubbles: true }),
    );

    const sheet = page.document.querySelector("#shortcuts");
    expect(sheet.hidden).toBe(true);
    page.document.querySelector("#home-files .home-row").focus();
    press("?");
    await waitFor(() => sheet.hidden === false, { message: "? to open the controls sheet" });
    expect(page.document.activeElement).toBe(page.document.querySelector("#shortcuts-close"));
    expect(page.text("#shortcuts-title")).toBe("Shortcuts");
    expect(page.text("#shortcuts-controller"))
      .toBe("No controller connected. Plug one in and it is picked up.");
    expect([...page.document.querySelectorAll(".shortcuts-row kbd")].length).toBeGreaterThan(6);

    press("Escape");
    await waitFor(() => sheet.hidden === true, { message: "Escape to close the sheet" });
    expect(page.document.activeElement).toBe(page.document.querySelector("#home-files .home-row"));

  },
};

export const EmptyFolderSelection = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const empty = { id: "r2", name: "Empty" };
    const page = await openHome(canvasElement, standardFixture({
      roots: [ROOT, empty],
      listings: {
        "r1:": ROOT_LISTING,
        "r2:": listing({ root: empty, breadcrumb: [empty], entries: [] }),
      },
    }));
    await showFolders(page);
    await waitRows(page, "#home-files .home-row", 4);
    page.document.querySelector('[data-root-id="r2"]').click();
    await waitRows(page, "#home-files .home-row", 0);
    expect(page.document.activeElement.dataset.rootId).toBe("r2");
    page.document.querySelector('[data-root-id="r1"]').click();
    await waitRows(page, "#home-files .home-row", 4);
    expect(page.document.activeElement.dataset.entryId).toBe("f1");
  },
};

export const MacHomeSetup = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = await openHome(canvasElement, standardFixture());
    let pulses = 0;
    const testStates = [];
    page.document.defaultView.lfControllerCapture = active => testStates.push(active);
    const pad = {
      ...makePad(), id: "Nintendo Switch Pro Controller", index: 0, homeBound: true, battery: 72,
      vibrationActuator: { playEffect: async () => { pulses++; return "complete"; } },
    };
    page.document.defaultView.lfControllerSettings = () => {};
    installGamepad(page, [pad]);
    await page.waitForText("#home-controller-text", "Switch Pro Controller connected");
    expect(page.visible("#controller-home-help")).toBe(false);
    page.document.querySelector("#home-controller").click();
    await waitFor(() => page.visible("#controller-test"));
    expect(page.visible("#controller-home-help")).toBe(false);
    const battery = page.document.querySelector(".controller-battery");
    expect(battery.textContent).toBe("72%");
    expect(battery.dataset.level).toBe("normal");
    pad.battery = 25;
    await waitFor(() => battery.dataset.level === "low");
    pad.battery = 10;
    await waitFor(() => battery.dataset.level === "critical");
    pad.battery = null;
    await waitFor(() => battery.hidden);
    pad.buttons[3].pressed = true;
    await waitFor(() => pulses === 1);
    pad.buttons[3].pressed = false;
    pad.buttons[17] = { pressed: true };
    const capture = page.document.querySelector('[data-pad="17"]');
    await waitFor(() => capture.hasAttribute("data-pressed"));
    expect(page.visible("#controller-home-help")).toBe(false);
    pad.buttons[17].pressed = false;
    pad.buttons[16].pressed = true;
    await waitFor(() => page.document.querySelector('[data-pad="16"]').hasAttribute("data-pressed"));
    pad.buttons[16].pressed = false;
    expect(pulses).toBe(1);
    expect(testStates).toEqual([true]);
    page.document.querySelector("#controller-done").click();
    await waitFor(() => page.visible(".launcher"));
    expect(testStates).toEqual([true, false]);
  },
};

export const CaptureGallery = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = await openHome(canvasElement, standardFixture());
    const doc = page.document;
    const win = doc.defaultView;
    const moduleUrl = new URL("./recents.mjs", doc.baseURI).href;
    const store = (await import(/* @vite-ignore */ moduleUrl)).createRecents();
    const existing = new Set((await store.captures()).map(entry => entry.key));
    const canvas = doc.createElement("canvas");
    const context = canvas.getContext("2d");
    const stream = canvas.captureStream(15);
    const recorder = new win.MediaRecorder(stream);
    const clip = new Promise(resolve => { recorder.ondataavailable = event => resolve(event.data); });
    recorder.start();
    context.fillRect(0, 0, 40, 40);
    await new Promise(resolve => setTimeout(resolve, 120));
    context.fillRect(40, 0, 40, 40);
    await new Promise(resolve => setTimeout(resolve, 120));
    recorder.stop();
    stream.getTracks().forEach(track => track.stop());
    const image = await new Promise(resolve => canvas.toBlob(resolve));
    const item = { name: "Gallery", created: Date.now(), preview: canvas.toDataURL() };
    const pad = { ...makePad(), id: "Nintendo Switch Pro Controller" };
    const tap = index => {
      for (const pressed of [true, false]) {
        pad.buttons[index].pressed = pressed;
        win.dispatchEvent(new win.CustomEvent("lf:controller", { detail: pad }));
      }
    };
    const cards = "#captures-grid button";
    try {
      await store.saveCapture({ ...item, video: true }, await clip);
      await store.saveCapture({ ...item, video: false }, image);
      doc.querySelector("#home-captures").click();
      await waitRows(page, cards, 2 + existing.size);
      tap(1);
      await waitFor(() => doc.querySelector("#capture-picture img")?.naturalWidth);
      tap(8);
      await waitFor(() => doc.querySelector("#capture-favorite").getAttribute("aria-pressed") === "true");
      tap(15);
      await waitFor(() => doc.querySelector("#capture-picture video")?.readyState >= 2);
      const video = doc.querySelector("#capture-picture video");
      pad.buttons[20] = { pressed: false };
      const muted = video.muted;
      tap(20);
      expect(video.muted).toBe(!muted);
      // A decoded frame can arrive before autoplay starts, or after the short
      // fixture has ended. Establish playback before testing the pause input.
      if (video.paused) await video.play();
      tap(1);
      expect(video.paused).toBe(true);
      tap(4);
      await waitFor(() => doc.querySelector("#capture-picture img")?.naturalWidth);
      expect(video.isConnected).toBe(false);
      tap(3);
      expect(doc.querySelector("#delete-capture").open).toBe(true);
      tap(0);
      expect(doc.querySelector("#delete-capture").open).toBe(false);
      tap(0);
      expect(doc.activeElement).toBe(doc.querySelector(cards));
      doc.querySelector('[data-filter="favorites"]').click();
      await waitFor(() => doc.querySelector(cards)?.hasAttribute("data-favorite"));
      expect(doc.querySelector(cards).hasAttribute("data-favorite")).toBe(true);
      tap(1);
      tap(3);
      tap(15);
      tap(1);
      await waitFor(() => !doc.querySelector("#delete-capture").open);
      const remaining = (await store.captures()).filter(entry => !existing.has(entry.key));
      expect(remaining.length).toBe(1);
      expect(remaining[0].video).toBe(true);
      expect(await store.captureMedia(remaining[0].key)).toBeTruthy();
    } finally {
      for (const capture of await store.captures()) {
        if (!existing.has(capture.key) && capture.created === item.created) await store.deleteCapture(capture.key);
      }
    }
  },
};

export const PreviewMute = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = await openHome(canvasElement, standardFixture());
    const doc = page.document;
    const win = doc.defaultView;
    const pad = { ...makePad(), id: "Nintendo Switch Pro Controller" };
    pad.buttons[20] = { pressed: false };
    const send = () => win.dispatchEvent(new win.CustomEvent("lf:controller", { detail: pad }));
    send();
    const canvas = doc.createElement("canvas");
    const context = canvas.getContext("2d");
    const stream = canvas.captureStream(15);
    const recorder = new win.MediaRecorder(stream);
    const clip = new Promise(resolve => {
      recorder.ondataavailable = event => resolve(event.data.arrayBuffer());
    });
    recorder.start();
    context.fillRect(0, 0, 40, 40);
    await new Promise(resolve => setTimeout(resolve, 120));
    context.fillRect(40, 0, 40, 40);
    await new Promise(resolve => setTimeout(resolve, 120));
    recorder.stop();
    stream.getTracks().forEach(track => track.stop());
    win.dispatchEvent(new win.CustomEvent("lf:recents", {
      detail: [{ name: "Preview", system: "nes", id: "clip", artwork: canvas.toDataURL(), video: new win.Uint8Array(await clip) }],
    }));
    await waitFor(() => doc.querySelector(".game-box img")?.naturalWidth, { message: "loaded cover" });
    const matchMedia = win.matchMedia;
    try {
      // The test browser defaults to reduced motion, which disables autoplay.
      win.matchMedia = query => query.includes("prefers-reduced-motion") ? { matches: false } : matchMedia.call(win, query);
      doc.querySelector(".recents-item").dispatchEvent(new win.Event("pointerleave"));
      doc.querySelector(".recents-item").dispatchEvent(new win.Event("pointerenter"));
    } finally {
      win.matchMedia = matchMedia;
    }
    await waitFor(() => doc.querySelector(".recents-video.playing"), { timeout: 2000, message: "decoded preview" });
    const video = doc.querySelector(".recents-video");
    expect(video.readyState).toBeGreaterThanOrEqual(2);
    const cover = doc.querySelector(".recents-item .cover-art");
    expect(win.getComputedStyle(cover).visibility).toBe("hidden");
    win.dispatchEvent(new win.CustomEvent("lf:recent-metadata", {
      detail: { id: "clip", video: new win.Uint8Array([1, 2, 3]) },
    }));
    expect(doc.querySelector(".recents-video")).toBe(video);
    const original = video.muted;
    pad.buttons[20].pressed = true;
    send();
    send();
    expect(video.muted).toBe(!original);
    expect(page.text("#preview-note")).toBe(video.muted ? "Preview sound off" : "Preview sound on");
    expect(doc.querySelector("#preview-sound").getAttribute("aria-checked")).toBe(String(!video.muted));
    pad.buttons[20].pressed = false;
    send();
    pad.buttons[20].pressed = true;
    send();
    expect(video.muted).toBe(original);
    expect(doc.querySelector(".recents-video")).toBe(video);
    doc.querySelector(".recents-item").dispatchEvent(new win.Event("pointerleave"));
    expect(video.paused).toBe(true);
    await waitFor(() => !video.isConnected);
    expect(win.getComputedStyle(cover).visibility).toBe("visible");
    expect(doc.querySelector(".recents-item .game-box img").src).toBe(canvas.toDataURL());

  },
};

export const RecentGames = {
  tags: ["job:resume-a-recent-game", "job:use-a-controller-in-the-home"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = await openHome(canvasElement, standardFixture());
    const doc = page.document;
    const win = doc.defaultView;
    const games = Array.from({ length: 7 }, (_, index) => ({
      name: "Game " + index, id: String(index), system: "nes",
    }));
    win.dispatchEvent(new win.CustomEvent("lf:recents", { detail: games }));
    const pad = { ...makePad(), id: "Nintendo Switch Pro Controller" };
    installGamepad(page, [pad]);
    const cards = [...doc.querySelectorAll(".recents-item")];
    const tap = async (index, target) => {
      pad.buttons[index].pressed = true;
      await waitFor(() => doc.activeElement === target, { message: "focus " + target.textContent });
      pad.buttons[index].pressed = false;
      await new Promise(resolve => setTimeout(resolve, 45));
    };
    await waitFor(() => doc.activeElement === cards[0], { message: "initial favorite card" });
    expect(page.visibleElements(".recents-item")).toHaveLength(5);
    const discover = doc.querySelector("#discover-games");
    expect(discover.getBoundingClientRect().top).toBeGreaterThan(cards.at(-1).getBoundingClientRect().bottom);
    await tap(13, doc.querySelector("#home-folders"));
    const folderTool = doc.querySelector("#home-folders");
    expect(win.getComputedStyle(folderTool.lastElementChild).opacity).toBe("1");
    expect(win.getComputedStyle(doc.querySelector("#home-open").lastElementChild).opacity).toBe("0");
    await tap(12, cards[0]);
    await tap(14, cards.at(-1));
    await tap(15, cards[0]);
    for (const card of cards.slice(1, 4)) await tap(15, card);
    await tap(15, cards.at(-1));
    await tap(13, discover);
    await tap(12, cards.at(-1));
    await tap(1, cards[0]);
    expect(page.visibleElements(".recents-item")).toHaveLength(7);
    expect(page.visible("#library-done")).toBe(true);
    expect(doc.querySelector('#recents-filters [data-system="nes"] svg')).toBeTruthy();
    const columns = cards.filter(card => card.offsetTop === cards[0].offsetTop).length;
    if (columns < 7) {
      pad.buttons[5].pressed = true;
      await waitFor(() => doc.activeElement.offsetTop > cards[0].offsetTop, { message: "page down in All games" });
      pad.buttons[5].pressed = false;
      await new Promise(resolve => setTimeout(resolve, 45));
      await tap(4, cards[0]);
    }
    const favorites = doc.querySelector('#recents-filters [data-system="favorites"]');
    expect(favorites.disabled).toBe(true);
    pad.buttons[8].pressed = true;
    await waitFor(() => !doc.querySelector('#recents-filters [data-system="favorites"]').disabled, { message: "favorite filter enabled" });
    pad.buttons[8].pressed = false;
    await tap(12, doc.querySelector('#recents-filters [data-system="all"]'));
    await tap(15, doc.querySelector('#recents-filters [data-system="favorites"]'));
    doc.activeElement.click();
    expect(page.visibleElements(".recents-item")).toEqual([cards[0]]);
    await tap(13, cards[0]);
    pad.buttons[8].pressed = true;
    await waitFor(() => !page.visibleElements(".recents-item").length, { message: "empty favorites" });
    expect(doc.activeElement.dataset.system).toBe("favorites");
    pad.buttons[8].pressed = false;
    await new Promise(resolve => setTimeout(resolve, 45));
    await tap(14, doc.querySelector('#recents-filters [data-system="all"]'));
    doc.activeElement.click();
    expect(doc.querySelector('#recents-filters [data-system="nes"]').textContent).toBe("NES7");
    expect(doc.querySelector('#recents-filters [data-system="gb"]').disabled).toBe(true);
    await tap(12, doc.querySelector("#library-done"));
    await tap(13, cards[0]);
    await tap(0, cards.at(-1));
    await tap(13, discover);
    await tap(13, doc.querySelector("#home-folders"));
    await tap(12, discover);
    await tap(12, cards.at(-1));
    await tap(14, cards[3]);
    let opened = "";
    win.addEventListener("lf:open-recent", event => { opened = event.detail.id; });
    pad.buttons[1].pressed = true;
    await waitFor(() => opened === "3", { message: "opening the fourth game" });
    pad.buttons[1].pressed = false;
  },
};

export const LauncherSettings = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = await openHome(canvasElement, standardFixture());
    await waitRows(page, "#home-files .home-row", 4);
    const pad = makePad();
    installGamepad(page, [pad]);
    await page.waitForText("#home-controller-text", "Controller connected");
    const press = async (index, target) => {
      pad.buttons[index].pressed = true;
      await waitFor(() => target.startsWith(".")
        ? page.document.activeElement.matches(target)
        : page.document.activeElement.id === target, { message: "focus " + target });
      pad.buttons[index].pressed = false;
      await new Promise(resolve => setTimeout(resolve, 80));
    };
    page.document.querySelector("#home-folders").focus();
    await press(14, "home-open");
    await press(0, ".home-row.file, .home-row.folder");
    await waitFor(() => page.visible("#folders-view"));
    expect(page.visible("#browse-files")).toBe(true);
    await press(14, ".home-row.root");
    await press(12, "library-done");
    await press(14, "home-remove-folder");
    await press(14, "home-add-folder");
    await press(14, "browse-files");
    await press(15, "home-add-folder");
    await press(15, "home-remove-folder");
    await press(1, "home-open");
    await press(15, "home-folders");
    await press(15, "home-controller");
    if (page.visible("#home-captures")) await press(15, "home-captures");
    await press(15, "home-settings");
    await press(0, "start-muted");
    expect(page.visible("#launcher-settings")).toBe(true);
    expect(page.visible("#settings-done kbd")).toBe(true);
    expect(page.text("#settings-done kbd")).toBe("B");
    const win = page.document.defaultView;
    win.dispatchEvent(new win.PointerEvent("pointermove", { clientX: 120, clientY: 60 }));
    expect(page.visible("#settings-done kbd")).toBe(false);
    await new Promise(resolve => setTimeout(resolve, 50));
    expect(page.visible("#settings-done kbd")).toBe(false);
    expect(page.visible(".launcher")).toBe(false);
    await press(12, ".theme-options [data-clock][aria-pressed=true]");
    const clock = page.document.activeElement;
    const checkSelectedFocus = button => {
      const style = win.getComputedStyle(button);
      expect(style.outlineStyle).toBe("solid");
      expect(parseFloat(style.outlineOffset)).toBeGreaterThan(0);
      expect(win.getComputedStyle(button.closest('[role="group"]').querySelector("strong")).color)
        .toBe(style.outlineColor);
    };
    checkSelectedFocus(clock);
    const otherClock = clock.nextElementSibling ?? clock.previousElementSibling;
    await press(clock.nextElementSibling ? 15 : 14, ".theme-options [data-clock][aria-pressed=false]");
    expect(page.document.activeElement).toBe(otherClock);
    pad.buttons[0].pressed = true;
    await waitFor(() => otherClock.getAttribute("aria-pressed") === "true");
    pad.buttons[0].pressed = false;
    await new Promise(resolve => setTimeout(resolve, 80));
    await press(12, ".theme-options [data-theme][aria-pressed=true]");
    checkSelectedFocus(page.document.activeElement);
    expect(win.getComputedStyle(otherClock).outlineStyle).toBe("none");
    await press(12, "settings-done");
    expect(page.visible("#settings-done kbd")).toBe(true);
    await press(13, ".theme-options [data-theme][aria-pressed=true]");
    await press(13, ".theme-options [data-clock][aria-pressed=true]");
    expect(page.document.activeElement).toBe(otherClock);
    clock.click();
    await press(13, "start-muted");
    await press(15, "settings-done");
    await press(14, ".theme-options [data-theme][aria-pressed=true]");
    await press(13, ".theme-options [data-clock][aria-pressed=true]");
    await press(13, "start-muted");
    const muted = page.document.querySelector("#start-muted");
    const sharp = page.document.querySelector("#start-sharp");
    muted.click();
    expect(muted.getAttribute("aria-checked")).toBe("true");
    await press(13, "start-sharp");
    pad.buttons[0].pressed = true;
    await waitFor(() => sharp.getAttribute("aria-checked") === "true");
    pad.buttons[0].pressed = false;
    await press(1, "home-settings");
    expect(page.visible("#launcher-settings")).toBe(false);
    page.document.defaultView.history.forward();
    await waitFor(() => page.visible("#launcher-settings"));
    expect(muted.getAttribute("aria-checked")).toBe("true");
    page.document.querySelector("#settings-done").click();
    await waitFor(() => page.visible(".launcher"));
  },
};


export const LauncherQuit = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const win = doc.defaultView;
    let quits = 0;
    win.lfQuitPlayer = async () => { quits++; return true; };
    const quit = doc.querySelector("#home-quit");
    quit.hidden = false;
    const pad = makePad();
    installGamepad(page, [pad]);
    await page.waitForText("#home-controller-text", "Controller connected");
    const press = async (index, selector) => {
      pad.buttons[index].pressed = true;
      await waitFor(() => doc.activeElement.matches(selector), { message: "focus " + selector });
      pad.buttons[index].pressed = false;
      await new Promise(resolve => setTimeout(resolve, 60));
    };
    doc.querySelector("#home-settings").focus();
    if (page.visible("#home-fullscreen")) await press(15, "#home-fullscreen");
    await press(15, "#home-quit");
    await press(0, '#quit-screen [data-action="cancel"]');
    const screen = doc.querySelector("#quit-screen");
    expect(screen.open).toBe(true);
    const bounds = screen.getBoundingClientRect();
    expect(bounds.width).toBeLessThan(win.innerWidth);
    expect(bounds.height).toBeLessThan(win.innerHeight);
    expect(bounds.left + bounds.width / 2).toBeCloseTo(win.innerWidth / 2, 0);
    expect(bounds.top + bounds.height / 2).toBeCloseTo(win.innerHeight / 2, 0);
    expect(doc.querySelector("#quit-detail").hidden).toBe(true);
    await press(1, "#home-quit");
    expect(screen.open).toBe(false);
    expect(quits).toBe(0);
    await press(0, '[data-action="cancel"]');
    await press(15, '[data-action="confirm"]');
    await press(0, "#home-quit");
    expect(quits).toBe(1);
  },
};


export const GameOptions = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = await openHome(canvasElement, standardFixture());
    const doc = page.document;
    const win = doc.defaultView;
    const games = [
      { name: "Asteroids", id: "first", system: "a78" },
      { name: "Adventure Island", id: "second", system: "nes", description: "A second game with a longer description." },
    ];
    win.dispatchEvent(new win.CustomEvent("lf:recents", { detail: games }));
    const pad = { ...makePad(), id: "Nintendo Switch Pro Controller" };
    installGamepad(page, [pad]);
    const [first, second] = doc.querySelectorAll(".recents-item");
    const dialog = doc.querySelector("#game-options");
    await waitFor(() => doc.activeElement === first);
    second.dispatchEvent(new win.PointerEvent("pointermove", { bubbles: true }));
    pad.buttons[9].pressed = true;
    await waitFor(() => dialog.open);
    pad.buttons[9].pressed = false;
    expect(page.text("#game-options-title")).toBe("Adventure Island");
    expect(page.text(".game-description")).toBe(games[1].description);
    expect(doc.activeElement).toBe(dialog.querySelector(".primary"));
    const highlight = win.getComputedStyle(doc.activeElement).backgroundColor;
    const move = async (index, selector) => {
      pad.buttons[index].pressed = true;
      await waitFor(() => doc.activeElement === dialog.querySelector(selector));
      for (const button of dialog.querySelectorAll(".game-actions button")) {
        // Favorite shows focus in its text colour, not with a fill.
        expect(win.getComputedStyle(button).backgroundColor === highlight)
          .toBe(button === doc.activeElement && button.id !== "game-favorite");
      }
      pad.buttons[index].pressed = false;
      await new Promise(resolve => setTimeout(resolve, 45));
    };
    await move(13, '[data-view="controls"]');
    doc.activeElement.click();
    expect(page.visible("#game-controls-map")).toBe(true);
    doc.querySelector(".game-detail-back").click();
    await move(13, '[data-view="settings"]');
    doc.activeElement.click();
    const restore = dialog.querySelector('[data-pref="restore"]');
    expect(restore.getAttribute("aria-checked")).toBe("true");
    restore.click();
    expect(restore.getAttribute("aria-checked")).toBe("false");
    doc.querySelector(".game-detail-back").click();
    await move(13, ".primary");
    await move(12, "#game-favorite");
    doc.activeElement.click();
    expect(second.hasAttribute("data-favorite")).toBe(true);
    await move(13, ".primary");
    await move(13, '[data-view="controls"]');
    pad.buttons[0].pressed = true;
    await waitFor(() => !dialog.open);
    pad.buttons[0].pressed = false;
    expect(doc.activeElement).toBe(second);
    pad.buttons[8].pressed = true;
    await waitFor(() => !second.hasAttribute("data-favorite"));
    pad.buttons[8].pressed = false;
    second.dispatchEvent(new win.MouseEvent("contextmenu", { bubbles: true }));
    expect(dialog.open).toBe(true);
    const canvas = doc.createElement("canvas");
    const context = canvas.getContext("2d");
    const artwork = canvas.toDataURL();
    context.fillRect(0, 0, 20, 20);
    const titleArt = canvas.toDataURL();
    win.dispatchEvent(new win.CustomEvent("lf:recent-metadata", {
      detail: { ...games[1], artwork, titleArt },
    }));
    const art = dialog.querySelector(".game-art");
    await waitFor(() => !art.disabled);
    expect(art.querySelector("img").src).toBe(artwork);
    expect(art.querySelector(".game-box")).toBeTruthy();
    dialog.querySelector('[data-step="1"]').click();
    expect(art.querySelector("img").src).toBe(titleArt);
    expect(art.querySelector(".game-box")).toBeNull();
    dialog.querySelector('[data-step="-1"]').click();
    expect(art.querySelector("img").src).toBe(artwork);
    art.click();
    pad.buttons[15].pressed = true;
    await waitFor(() => art.querySelector("img").src === titleArt);
    pad.buttons[15].pressed = false;
    await new Promise(resolve => setTimeout(resolve, 45));
    pad.buttons[14].pressed = true;
    await waitFor(() => art.querySelector("img").src === artwork);
    pad.buttons[14].pressed = false;
  },
};

export const LauncherPosition = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const win = doc.defaultView;
    const games = Array.from({ length: 40 }, (_, i) => ({
      name: "Game " + i, id: "x" + i, system: i % 2 ? "nes" : "gbc",
    }));
    win.dispatchEvent(new win.CustomEvent("lf:recents", { detail: games }));
    doc.querySelector("#recents-more button").click();
    const filter = '#recents-filters [data-system="nes"]';
    doc.querySelector(filter).click();
    const card = doc.querySelector('[data-recent-id="x23"]');
    card.focus();
    card.scrollIntoView({ block: "center" });
    const list = doc.querySelector("#recents-list");
    const offset = list.scrollTop;
    const checkPosition = () => {
      expect(doc.activeElement.dataset.recentId).toBe("x23");
      expect(doc.querySelector(filter).getAttribute("aria-pressed")).toBe("true");
      expect(list.scrollTop).toBe(offset);
    };
    const options = card.parentElement.querySelector(".card-options");
    options.click();
    expect(doc.querySelector("#game-options").open).toBe(true);
    doc.querySelector("#game-options").close();
    await waitFor(() => doc.activeElement === card);
    checkPosition();
    const press = key => card.dispatchEvent(new win.KeyboardEvent("keydown", { key, bubbles: true, cancelable: true }));
    press("f");
    expect(card.hasAttribute("data-favorite")).toBe(true);
    press("f");
    expect(card.hasAttribute("data-favorite")).toBe(false);
    press("+");
    expect(doc.querySelector("#game-options").open).toBe(true);
    doc.querySelector("#game-options").close();
    await waitFor(() => doc.activeElement === card);
    card.dispatchEvent(new win.MouseEvent("contextmenu", { bubbles: true }));
    doc.querySelector("#game-options").close();
    await waitFor(() => doc.activeElement === card);
    checkPosition();
    card.click();
    await page.selectFile("bad.nes", new Uint8Array(32));
    await waitFor(() => page.visible("#refusal-home"));
    doc.querySelector("#refusal-home").click();
    await waitFor(() => doc.activeElement?.dataset.recentId === "x23");
    checkPosition();
  },
};

export const RecentMetadata = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const win = doc.defaultView;
    const item = { id: "one", name: "Example", system: "nes", contentSha256: "a".repeat(64) };
    const emit = (type, detail) => win.dispatchEvent(new win.CustomEvent(type, { detail }));
    emit("lf:recents", [item]);
    const card = doc.querySelector(".recents-item");
    expect(card.querySelector(".generated-cover strong").textContent).toBe("Example");
    card.focus();
    const before = card.getBoundingClientRect().top;
    emit("lf:recent-metadata", { ...item, contentSha256: "b".repeat(64), description: "Stale" });
    expect(doc.querySelector("#recent-details").hidden).toBe(true);
    emit("lf:recent-metadata", { ...item, description: "A puzzle game.", source: "https://en.wikipedia.org/?curid=1" });
    expect(page.text("#recent-description")).toBe("A puzzle game.");
    expect(doc.querySelector("#recent-details").hidden).toBe(true);
    await waitFor(() => !doc.querySelector("#recent-details").hidden);
    expect(card.hasAttribute("data-preview")).toBe(true);
    expect(card.getBoundingClientRect().top).toBe(before);
    expect(doc.activeElement).toBe(card);
    win.lfSyncMetadata = async id => id === item.id;
    card.dispatchEvent(new win.MouseEvent("contextmenu", { bubbles: true }));
    const sync = doc.querySelector("#sync-metadata");
    expect(sync.textContent).toBe("Info synced · Check for video");
    sync.click();
    await waitFor(() => sync.textContent === "No video found · Retry");
    doc.querySelector("#game-options").close();
    doc.querySelector("#home-settings").focus();
    expect(doc.querySelector("#recent-details").hidden).toBe(true);
    expect(card.hasAttribute("data-preview")).toBe(false);
  },
};


export const Appearance = {
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const win = doc.defaultView;
    doc.querySelector("#home-settings").click();
    await waitFor(() => page.visible("#appearance"));
    const select = mode => doc.querySelector('#appearance [data-theme="' + mode + '"]').click();
    try {
      select("light");
      expect(doc.documentElement.dataset.theme).toBe("light");
      select("dark");
      expect(doc.documentElement.dataset.theme).toBe("dark");
      expect(win.localStorage.getItem("lf:appearance")).toBe("dark");
    } finally {
      select("system");
    }
    expect(doc.documentElement.dataset.theme).toBe(win.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");
  },
};
