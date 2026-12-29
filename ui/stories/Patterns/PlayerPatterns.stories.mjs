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
  page.document.querySelector("#quick-menu").click();
  await waitFor(
    () => page.document.querySelector("#menu").classList.contains("is-open"),
    { message: "the menu to open" },
  );
};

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
    expect(page.text("#game-label")).toBe("rail");
    expect(page.visible("#rail-meta")).toBe(true);
    expect([...page.document.querySelectorAll("#rail-meta span")].map(span => span.textContent))
        .toEqual(["Atari 7800", "NTSC", "SaveKey off", "No controller"]);
    expect(page.text("#open")).toBe("Open…");

    const buttons = page.visibleElements(".rail-controls .button");
    expect(buttons.map(button => button.getAttribute("aria-label") ?? button.textContent))
      .toEqual(["Pause", "Full screen", "Mute", "Home", "Open…"]);
    for (const button of buttons) {
      expect(button.disabled).toBe(false);
      expect(button.getBoundingClientRect().height).toBeGreaterThanOrEqual(32);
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
      .toBe("");
    expect(page.visible('#home-open')).toBe(true);
    expect(page.document.querySelector('#home-open').classList.contains("home-tool"))
      .toBe(true);
    expect(page.visible("#recents")).toBe(false);
    expect(page.visible(".screen")).toBe(false);
    expect(amberPrimaries(page)).toHaveLength(0);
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
    await openMenu(page);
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
    expect(page.document.defaultView.getComputedStyle(node).color).toBe(page.document.documentElement.dataset.theme === "light" ? "rgb(177, 58, 50)" : "rgb(255, 143, 133)");
    // The sentence and the next action are one unit, where the picture would be.
    expect(page.document.defaultView.getComputedStyle(
      page.document.querySelector("#refusal-text")).color).toBe(page.document.documentElement.dataset.theme === "light" ? "rgb(177, 58, 50)" : "rgb(255, 143, 133)");
    expect(page.visible("#refusal-home")).toBe(true);
    expect(page.document.activeElement).toBe(page.document.querySelector("#refusal-home"));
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
    expect([...screen.children].filter(child => !child.hidden).map(child => child.id)).toEqual(["screen"]);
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
    page.document.querySelector("#quick-menu").click();
    await waitFor(
      () => page.document.querySelector("#menu").classList.contains("is-open"),
      { message: "the menu to open" },
    );
    await closeFromHome(page);
    expect(page.document.querySelector("#pending").hidden).toBe(true);
    await waitFor(() => page.document.body.dataset.mode === "launcher", {
      message: "the launcher to return",
    });
    await waitFor(() => page.document.querySelector("#recents").hidden === false, {
      message: "the recents row",
    });

    page.isolate("#recents");
    expect(page.visible("#recents")).toBe(true);
    expect(page.text("#recents-title")).toBe("Recently played");
    expect(page.text(".recents-name")).toBe("pattern-recent");
    await waitFor(() => page.document.querySelector(".recents-preview")?.naturalWidth === 480, {
      message: "the quit-state screenshot",
    });
    expect(page.text(".recents-meta")).toContain("NES");
    expect(page.visible('.recents-state svg[data-glyph="save-state"]')).toBe(true);
    expect(page.document.querySelector(".recents-state").title).toBe("Save state");
    expect(page.document.querySelector(".recents-item").getAttribute("aria-label")).toContain("save state available");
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
    page.document.querySelector("#menu-settings").click();

    page.isolate("#menu-view-settings");
    expect(page.text("#menu-settings")).toBe("Settings");
    expect(page.visible("#sharp")).toBe(true);
    expect(page.visible("#reset")).toBe(false);
    expect(page.visible("#region-group")).toBe(true);
    expect(page.visible("#savekey-group")).toBe(true);
    expect(page.document.querySelector("#sharp").getBoundingClientRect().height)
      .toBeGreaterThanOrEqual(32);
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
    page.document.querySelector("#menu-controls").click();

    page.isolate("#menu-view-controls");
    expect(page.text("#menu-controls")).toBe("Controls");
    expect(page.text("#menu-controls-text")).toContain("Arrows move.");
    expect(page.text("#game-controls-title")).toBe("controls-pattern");
    // The drill-in view's way back is a full-size control.
    expect(page.document.querySelector("#menu-controls-back").getBoundingClientRect().height)
      .toBeGreaterThanOrEqual(32);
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
    expect(page.text("#menu-settings")).toBe("Settings");
    expect(page.text("#menu-controls")).toBe("Controls");
    expect(page.document.querySelector("#menu-quit")).toBeNull();
    expect(page.document.querySelector("#menu-save-state").getAttribute("aria-disabled")).toBe(null);
    expect(page.document.querySelector("#menu-restore-state").getAttribute("aria-disabled")).toBe(null);
    expect(page.text("#state-note")).toBe("");
    expect(page.text("#menu-controller")).toBe("No controller connected.");

    // Resume is the sheet's only amber row and it holds focus.
    expect(amberPrimaries(page)).toHaveLength(1);
    expect(amberPrimaries(page)[0]).toBe(page.document.querySelector("#menu-resume"));
    expect(page.document.activeElement).toBe(page.document.querySelector("#menu-resume"));

    for (const row of page.visibleElements(".menu-row")) {
      expect(row.getBoundingClientRect().height).toBeGreaterThanOrEqual(40);
    }
  },
};

// --- Save states ---------------------------------------------------------

const openStateList = async page => {
  page.document.querySelector("#menu-restore-state").click();
  await waitFor(
    () => page.document.querySelector("#state-list").hidden === false,
    { message: "the save-state list to open" },
  );
};

const hexOf = async (win, bytes) => {
  const digest = await win.crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(digest)]
    .map(value => value.toString(16).padStart(2, "0")).join("");
};

// Seed one state for the live game content but an older build. The page's own
// list reads it, so the refusal is decided by the shipped rules, not a mock.
const seedForeignState = async (page, cartridge) => {
  const win = page.document.defaultView;
  const stateBytes = Uint8Array.from([0x4c, 0x46, 0x53, 0x54, 1, 0, 0, 0]);
  const record = {
    namespace: "libfuturo",
    contentSha256: await hexOf(win, cartridge),
    system: "nes",
    buildId: "storybook-fake-old",
    // Another build and another profile: nothing can carry this one over.
    profileId: "storybook-other-profile",
    configurationId: "",
    slot: "foreign-state",
    capturedAt: "2026-01-02T03:04:05.000Z",
    extentBytes: stateBytes.length,
    bytes: stateBytes,
    digest: await hexOf(win, stateBytes),
  };
  await new Promise((resolve, reject) => {
    const request = win.indexedDB.open("libfuturo-states", 1);
    request.onupgradeneeded = () => {
      const database = request.result;
      if (!database.objectStoreNames.contains("states")) {
        database.createObjectStore("states", {
          keyPath: ["namespace", "contentSha256", "buildId", "profileId", "configurationId", "slot"],
        });
      }
    };
    request.onerror = () => reject(request.error);
    request.onsuccess = () => {
      const database = request.result;
      const transaction = database.transaction("states", "readwrite");
      transaction.objectStore("states").put(record);
      transaction.oncomplete = () => { database.close(); resolve(); };
      transaction.onerror = () => reject(transaction.error);
    };
  });
};

const waitStateNote = (page, expected) => waitFor(
  () => {
    const text = page.document.querySelector("#state-note")?.textContent ?? "";
    return text === expected ? text : false;
  },
  { message: `the state note to read ${expected}` },
);

// Save state captures the live machine, names the row by time, and keeps the
// menu open so the player can see what happened.
export const SaveState = {
  name: "Save state",
  tags: ["job:save-and-restore-a-state"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("state.nes", makeCartridge({ system: "nes", salt: 161 }));
    await page.waitForPlaying();
    await openMenu(page);

    page.document.querySelector("#menu-save-state").click();
    await waitFor(
      () => {
        const text = page.document.querySelector("#state-note")?.textContent ?? "";
        if (!text) return false;
        if (!/^State saved at /.test(text)) {
          throw new Error(`state note: ${text}; mirror: ${JSON.stringify(page.document.defaultView.__state)}`);
        }
        return text;
      },
      { message: "the saved-state confirmation" },
    );
    expect(page.document.querySelector("#state-list").hidden).toBe(true);
    page.document.querySelector("#menu-restore-state").click();
    await waitFor(() => page.visibleElements(".state-restore").length === 1, { message: "saved state" });
    expect(page.document.querySelector(".state-restore").getAttribute("aria-label")).toMatch(/^Restore state from /);
    expect(page.text(".state-caption")).toContain("Slot 1");
    expect(page.visible(".state-picture img")).toBe(true);
    expect(page.document.querySelector("#menu").hidden).toBe(false);

    page.isolate("#state-list");
    expect(page.visible(".state-restore")).toBe(true);
    expect(page.visible(".state-delete")).toBe(true);
  },
};

// Restore state lists the saved moment and returns to the picture when chosen.
export const RestoreState = {
  name: "Restore state",
  tags: ["job:save-and-restore-a-state"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("restore.nes", makeCartridge({ system: "nes", salt: 162 }));
    await page.waitForPlaying();
    await openMenu(page);
    page.document.querySelector("#menu-save-state").click();
    await waitFor(
      () => {
        const text = page.document.querySelector("#state-note")?.textContent ?? "";
        if (!text) return false;
        if (!/^State saved at /.test(text)) throw new Error(`state note: ${text}`);
        return text;
      },
      { message: "the saved-state confirmation" },
    );

    page.document.querySelector("#menu-resume").click();
    await waitFor(() => page.document.querySelector("#menu").hidden === true, {
      message: "the menu to close",
    });
    await openMenu(page);
    await openStateList(page);
    await waitFor(() => page.document.querySelector(".state-restore") !== null, {
      message: "the saved state row",
    });
    page.document.querySelector(".state-restore").click();
    await waitFor(() => page.document.querySelector("#menu").hidden === true, {
      message: "the menu to close after a restore",
    });
    await page.waitForPlaying();
    expect(page.document.activeElement).toBe(page.document.querySelector("#screen"));
  },
};

// A state saved by an older build is listed with its reason. Choosing it keeps
// the menu open and changes nothing.
export const IncompatibleState = {
  name: "Incompatible state",
  tags: ["job:save-and-restore-a-state"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    const cartridge = makeCartridge({ system: "nes", salt: 163 });
    await page.selectFile("foreign.nes", cartridge);
    await page.waitForPlaying();
    await seedForeignState(page, cartridge);

    await openMenu(page);
    await openStateList(page);
    await waitFor(() => page.document.querySelector(".state-restore") !== null, {
      message: "the incompatible state row",
    });
    const row = page.document.querySelector(".state-restore");
    expect(row.getAttribute("aria-disabled")).toBe("true");
    row.click();
    await waitStateNote(page, "Saved by a different build.");
    expect(page.document.querySelector("#menu").hidden).toBe(false);
    expect(page.document.querySelector("#state-list").hidden).toBe(false);
  },
};

// With nothing captured yet, the list says how to add the first one.
export const EmptyStateList = {
  name: "No save states yet",
  tags: ["job:save-and-restore-a-state"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("empty.nes", makeCartridge({ system: "nes", salt: 164 }));
    await page.waitForPlaying();
    await openMenu(page);
    await openStateList(page);
    await waitFor(() => page.text(".state-empty") === "No save states yet. Save state captures this moment.", {
      message: "the empty state list",
    });
    expect(page.text(".state-empty")).toBe("No save states yet. Save state captures this moment.");
    expect(page.visibleElements(".state-restore")).toHaveLength(0);
  },
};

// The shipped Muhtari build reports unsupported for a state capture. The menu
// says so plainly and the game keeps running; nothing is faked.
export const UnsupportedState = {
  name: "Save states unavailable",
  tags: ["job:save-and-restore-a-state"],
  render: () => mountPage().element,
  async play({ canvasElement }) {
    const page = harnessFor(canvasElement);
    await page.ready;
    await page.selectFile("unsupported.a78", makeCartridge({ system: "a78", salt: 165 }));
    await page.waitForPlaying();
    await openMenu(page);
    page.document.querySelector("#menu-save-state").click();
    await waitFor(() => page.visible("#save-warning"));
    expect(page.text("#save-warning span")).toBe("This emulator core doesn't support save states.");
    page.document.querySelector("#dismiss-save-warning").click();
    expect(page.visible("#save-warning")).toBe(false);
    expect(page.document.querySelector("#menu").hidden).toBe(false);
    // The game is still loaded, paused behind the menu; nothing failed.
    expect(page.text("#status")).toBe("Paused. Select Resume to continue.");
  },
};
