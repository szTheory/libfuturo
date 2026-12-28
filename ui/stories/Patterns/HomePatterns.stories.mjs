// SPDX-License-Identifier: Apache-2.0
// Home pattern stories. Each story mounts the real page with a fake window.lfHome,
// drives it into the state that composes the pattern, then hides every sibling
// around one real element. No markup is copied.
import { expect } from "storybook/test";

import {
  createHomeFixture,
  installHomeBridge,
  listing,
} from "../../harness/home-fixture.mjs";
import { harnessFor, mountPage, waitFor } from "../../harness/page-frame.mjs";

export default {
  title: "Patterns/Home",
  tags: ["patterns"],
  parameters: {
    layout: "fullscreen",
    animation: false,
    docs: {
      description: {
        component:
          "Composed home arrangements from the real page: a folder row, a game "
          + "row, the breadcrumb and the input status strip.",
      },
    },
  },
};

const ROOT = { id: "r1", name: "Games" };
const NES_FOLDER = {
  id: "f1", name: "NES", kind: "folder", system: null, supported: true, reason: null,
};
const GAME = {
  id: "g1", name: "Adventure Island", kind: "file", system: "nes", supported: true, reason: null,
};
const UNSUPPORTED = {
  id: "u1", name: "notes.txt", kind: "file", system: null, supported: false, reason: "unsupported",
};
const ROOT_LISTING = listing({
  root: ROOT,
  breadcrumb: [ROOT],
  entries: [NES_FOLDER, GAME, UNSUPPORTED],
});
const NESTED_LISTING = listing({
  root: ROOT,
  breadcrumb: [ROOT, NES_FOLDER],
  entries: [
    {
      id: "g2", name: "Super Mario Bros", kind: "file", system: "nes", supported: true, reason: null,
    },
  ],
});

const openHome = async canvasElement => {
  const page = harnessFor(canvasElement);
  await page.ready;
  const fixture = createHomeFixture({
    roots: [ROOT],
    listings: { "r1:": ROOT_LISTING, "r1:f1": NESTED_LISTING },
  });
  installHomeBridge(page, fixture);
  await waitFor(() => fixture.calls.roots > 0, { message: "the home to ask for its roots" });
  await waitFor(
    () => page.document.querySelectorAll("#home-files .home-row").length === 3,
    { message: "the root listing" },
  );
  page.document.querySelector("#home-folders").click();
  await waitFor(() => page.visible("#folders-view"));
  return { page, fixture };
};

export const FolderRow = {
  name: "Folder row",
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const { page } = await openHome(canvasElement);
    page.isolate("#home-roots .home-row");
    const row = page.document.querySelector("#home-roots .home-row");
    expect(row.querySelector(".home-row-name").textContent).toBe("Games");
    // The row sits under the FOLDERS heading, so it carries no "Folder" meta.
    expect(row.querySelector(".home-row-meta")).toBe(null);
    expect(row.getAttribute("aria-current")).toBe("true");
    expect(row.getBoundingClientRect().height).toBeGreaterThanOrEqual(40);
    expect(row.classList.contains("primary")).toBe(false);
    expect(page.document.defaultView.getComputedStyle(row).fontSize).toBe("15px");
    expect(page.document.defaultView.getComputedStyle(row).borderRadius).toBe("6px");
  },
};

export const FileRow = {
  name: "Game row",
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const { page } = await openHome(canvasElement);
    const row = page.document.querySelector('#home-files [data-entry-id="g1"]');
    // The group heading names the machine, so the row itself does not.
    expect(row.closest(".home-group").querySelector(".home-group-title").textContent).toBe("NES");
    expect(row.querySelector(".home-row-meta")).toBe(null);
    page.isolate('#home-files [data-entry-id="g1"]');
    expect(row.querySelector(".home-row-name").textContent).toBe("Adventure Island");
    expect(row.getAttribute("aria-disabled")).toBe(null);
    expect(row.getBoundingClientRect().height).toBeGreaterThanOrEqual(40);
    expect(row.classList.contains("primary")).toBe(false);
  },
};

export const UnsupportedRow = {
  name: "Unsupported file row",
  tags: ["job:browse-and-open-a-game", "job:fix-a-failed-load"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const { page } = await openHome(canvasElement);
    page.isolate('#home-files [data-entry-id="u1"]');
    const row = page.document.querySelector('#home-files [data-entry-id="u1"]');
    expect(row.querySelector(".home-row-name").textContent).toBe("notes.txt");
    expect(row.querySelector(".home-row-meta").textContent).toBe("Not a game");
    expect(row.getAttribute("aria-disabled")).toBe("true");
    expect(row.getBoundingClientRect().height).toBeGreaterThanOrEqual(40);
    const faint = page.document.defaultView.getComputedStyle(row).getPropertyValue("--faint").trim();
    expect(page.document.defaultView.getComputedStyle(row).color).toBe(
      faint === "#607183" ? "rgb(96, 113, 131)" : "rgb(125, 141, 153)",
    );
  },
};

export const Breadcrumb = {
  name: "Breadcrumb",
  tags: ["job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const { page, fixture } = await openHome(canvasElement);
    page.document.querySelector('#home-files [data-entry-id="f1"]').click();
    await waitFor(
      () => fixture.calls.list.some(call => call.folderId === "f1"),
      { message: "the nested folder listing" },
    );
    await waitFor(
      () => page.document.querySelectorAll("#home-breadcrumb .home-crumb").length === 2,
      { message: "the two-crumb path" },
    );
    page.isolate("#home-breadcrumb");
    const crumbs = page.visibleElements("#home-breadcrumb .home-crumb");
    expect(crumbs.map(crumb => crumb.textContent)).toEqual(["Games", "NES"]);
    expect(crumbs[1].getAttribute("aria-current")).toBe("page");
    for (const crumb of crumbs) {
      expect(crumb.getBoundingClientRect().height).toBeGreaterThanOrEqual(32);
    }
  },
};

export const StatusStrip = {
  name: "Status strip",
  tags: ["job:use-a-controller-in-the-home", "job:browse-and-open-a-game"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    // With no controller the strip says so and offers the way to see the keys;
    // the system is the group heading, so it is not repeated here.
    expect(page.text("#home-controller-text")).toBe("No controller");
    expect(page.document.querySelector("#home-controller").dataset.connected).toBe("false");
    expect(page.document.querySelector(".controller-off svg")?.dataset.glyph).toBe("launcher-controller-off");

    page.isolate(".home-status");
    expect(page.visible(".home-status")).toBe(true);
    expect(page.text("#home-controller-text")).toBe("No controller");
    expect(page.box(".home-status").height).toBeGreaterThanOrEqual(16);
  },
};
