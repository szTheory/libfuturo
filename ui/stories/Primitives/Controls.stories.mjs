// SPDX-License-Identifier: Apache-2.0
// Primitive stories. Each story renders one fragment from the specimen page,
// which is the shipped page's own markup with the real player.css (see
// ../harness/specimen.html and ../tests/specimen.test.mjs). State the page
// applies at runtime is applied here, in `prepare`, so the specimen stays a
// verbatim copy of examples/browser-player/index.html.
import { expect } from "storybook/test";

import { waitFor } from "../../harness/page-frame.mjs";
import { mountSpecimen, specimenFor } from "../../harness/specimen-frame.mjs";

export default {
  title: "Primitives/Controls",
  tags: ["primitives"],
  parameters: {
    layout: "fullscreen",
    animation: false,
    docs: {
      description: {
        component:
          "The page's controls, rendered from a specimen that is a verbatim copy "
          + "of the shipped markup and links the real player.css. A node test fails "
          + "when the specimen drifts from examples/browser-player/index.html.",
      },
    },
  },
};

const mount = (primitive, prepare = null) => mountSpecimen({ primitive, prepare }).element;

const height = element => element.getBoundingClientRect().height;

// The visual control is 32 px; the target is 44 px, drawn by a transparent
// ::before. A point 5 px outside the box must still hit the control.
const hitOutside = (element, edge) => {
  const rect = element.getBoundingClientRect();
  const x = rect.left + rect.width / 2;
  const y = edge === "above" ? rect.top - 5 : rect.bottom + 5;
  const target = element.ownerDocument.elementFromPoint(x, y);
  return target === element || element.contains(target);
};

const styleOf = (doc, element) => doc.defaultView.getComputedStyle(element);

export const PrimaryAction = {
  name: "Primary action",
  tags: ["job:open-and-play-a-game"],
  render: () => mount("primary-action"),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const input = doc.querySelector("#file");
    const label = doc.querySelector('label[for="file"]');

    expect(input.type).toBe("file");
    expect(input.accept).toBe(".nes,.a78,.bin");
    expect(input.labels).toHaveLength(1);
    expect(input.labels[0]).toBe(label);
    expect(label.textContent).toBe("Choose game file");
    expect(label.classList.contains("button")).toBe(true);
    expect(label.classList.contains("primary")).toBe(true);

    expect(height(label)).toBeGreaterThanOrEqual(32);
    // The 32 px visual keeps a 44 px target.
    expect(hitOutside(label, "above")).toBe(true);
    expect(hitOutside(label, "below")).toBe(true);
    const style = styleOf(doc, label);
    expect(style.backgroundColor).toBe("rgb(255, 207, 92)");
    expect(style.color).toBe("rgb(16, 22, 27)");
  },
};

export const IconControl = {
  name: "Icon control",
  tags: ["job:pause-and-open-the-in-game-menu"],
  render: () => mount("icon-control"),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const button = page.document.querySelector("#pause");

    expect(button.disabled).toBe(false);
    expect(button.getAttribute("aria-label")).toBe("Pause and open the menu");
    expect(button.querySelector("svg")).not.toBeNull();
    expect(button.getBoundingClientRect().width).toBeGreaterThanOrEqual(32);
    expect(height(button)).toBeGreaterThanOrEqual(32);
    expect(hitOutside(button, "above")).toBe(true);
    expect(hitOutside(button, "below")).toBe(true);
    expect(styleOf(page.document, button.querySelector("svg")).width).toBe("16px");
  },
};

export const StatusLine = {
  name: "Status line",
  tags: ["job:open-and-play-a-game", "job:fix-a-failed-load"],
  render: () => mount("status-line", doc => {
    doc.querySelector("#status").textContent = "Playing your NES game.";
  }),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const status = page.document.querySelector("#status");

    expect(status.getAttribute("role")).toBe("status");
    expect(status.getAttribute("aria-live")).toBe("polite");
    expect(status.classList.contains("error")).toBe(false);
    expect(status.textContent).toBe("Playing your NES game.");
    const style = styleOf(page.document, status);
    expect(style.color).toBe("rgb(233, 238, 243)");
    expect(style.fontSize).toBe("22px");
  },
};

export const StatusError = {
  name: "Status line, error",
  tags: ["job:fix-a-failed-load"],
  render: () => mount("status-line", doc => {
    const status = doc.querySelector("#status");
    status.textContent = "The game stopped unexpectedly. Choose a file to start again.";
    status.setAttribute("role", "alert");
    status.classList.add("error");
  }),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const status = page.document.querySelector("#status");

    expect(status.getAttribute("role")).toBe("alert");
    expect(status.getAttribute("aria-live")).toBe("polite");
    expect(status.classList.contains("error")).toBe(true);
    expect(status.textContent).toContain("Choose a file to start again.");
    expect(styleOf(page.document, status).color).toBe("rgb(255, 143, 133)");
  },
};

export const SaveLine = {
  name: "Save line",
  tags: ["job:save-and-restore-a-state", "job:quit-without-losing-progress"],
  render: () => mount("save-line", doc => {
    doc.querySelector("#save").textContent = "Saved";
  }),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const save = doc.querySelector("#save");
    const options = doc.querySelector("#save-options");

    expect(save.textContent).toBe("Saved");
    expect(save.getAttribute("role")).toBe("status");
    expect(options.textContent).toBe("Save options");
    expect(options.getAttribute("aria-expanded")).toBe("false");
    expect(options.getAttribute("aria-controls")).toBe("save-panel");
    expect(height(options)).toBeGreaterThanOrEqual(32);
  },
};

export const Panel = {
  name: "Save options",
  tags: [
    "job:save-and-restore-a-state",
    "job:import-or-export-a-game-save",
    "job:quit-without-losing-progress",
  ],
  render: () => mount("panel", doc => {
    doc.querySelector("#save-panel").hidden = false;
    for (const id of ["export", "import", "delete-save"]) {
      doc.querySelector(`#${id}`).disabled = false;
    }
  }),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const panel = doc.querySelector("#save-panel");

    expect(panel.hidden).toBe(false);
    expect(panel.getBoundingClientRect().height).toBeGreaterThan(0);

    const savebar = panel.querySelector(".savebar");
    const buttons = [...savebar.querySelectorAll("button")];
    expect(buttons.map(button => button.textContent)).toEqual([
      "Export save", "Import .sav", "Delete stored save",
    ]);
    for (const button of buttons) {
      expect(button.disabled).toBe(false);
      expect(height(button)).toBeGreaterThanOrEqual(32);
    }
    expect(doc.querySelector("#import-file").accept).toBe(".sav");
    expect(doc.querySelector("#history").hidden).toBe(true);
  },
};

export const MetaLine = {
  name: "Meta line",
  tags: ["job:quit-without-losing-progress"],
  render: () => mount("meta-line", doc => {
    doc.querySelector("#high-score").hidden = false;
    doc.querySelector("#high-score").textContent = "High scores are saved.";
  }),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const meta = page.document.querySelector("#high-score");

    expect(meta.hidden).toBe(false);
    expect(meta.classList.contains("meta")).toBe(true);
    expect(meta.textContent).toBe("High scores are saved.");
    const style = styleOf(page.document, meta);
    expect(style.fontSize).toBe("12px");
    expect(style.color).toBe("rgb(154, 169, 181)");
  },
};

export const MenuRow = {
  name: "Menu row",
  tags: ["job:pause-and-open-the-in-game-menu"],
  render: () => mount("menu-row"),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const row = page.document.querySelector("#menu-resume");

    expect(row.textContent).toBe("Resume");
    expect(row.classList.contains("menu-row")).toBe(true);
    expect(row.classList.contains("primary")).toBe(true);
    expect(height(row)).toBeGreaterThanOrEqual(40);
    const style = styleOf(page.document, row);
    expect(style.backgroundColor).toBe("rgb(255, 207, 92)");
    expect(style.color).toBe("rgb(16, 22, 27)");
  },
};

export const SelectWithHint = {
  name: "Select with label and hint",
  tags: ["job:choose-region-or-savekey"],
  render: () => mount("select-with-hint", doc => {
    doc.querySelector("#region-group").hidden = false;
    doc.querySelector("#region").disabled = false;
    doc.querySelector("#region-hint").textContent = "From cartridge: PAL";
  }),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const group = doc.querySelector("#region-group");
    const label = doc.querySelector('label[for="region"]');
    const select = doc.querySelector("#region");
    const hint = doc.querySelector("#region-hint");

    expect(group.hidden).toBe(false);
    expect(group.getBoundingClientRect().width).toBeGreaterThan(0);
    expect(label.textContent).toBe("Region");
    expect(select.labels[0]).toBe(label);
    expect(select.disabled).toBe(false);
    expect([...select.options].map(option => option.value)).toEqual(["auto", "ntsc", "pal"]);
    expect([...select.options].map(option => option.textContent)).toEqual(["Auto", "NTSC", "PAL"]);
    expect(select.getAttribute("aria-describedby")).toBe("region-hint");
    expect(hint.textContent).toBe("From cartridge: PAL");
    expect(hint.classList.contains("meta")).toBe(true);
    expect(height(select)).toBeGreaterThanOrEqual(32);
  },
};

export const CheckboxWithHint = {
  name: "Checkbox with label and hint",
  tags: ["job:choose-region-or-savekey"],
  render: () => mount("checkbox-with-hint", doc => {
    doc.querySelector("#savekey-group").hidden = false;
    doc.querySelector("#savekey").disabled = false;
    doc.querySelector("#savekey-hint").textContent =
      "Off by default. Turn on for games that save but do not declare it.";
  }),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const group = doc.querySelector("#savekey-group");
    const checkbox = doc.querySelector("#savekey");
    const label = doc.querySelector('label[for="savekey"]');
    const hint = doc.querySelector("#savekey-hint");

    expect(group.hidden).toBe(false);
    expect(group.getBoundingClientRect().width).toBeGreaterThan(0);
    expect(checkbox.type).toBe("checkbox");
    expect(checkbox.labels[0]).toBe(label);
    expect(checkbox.disabled).toBe(false);
    expect(label.textContent).toBe("SaveKey");
    expect(checkbox.getAttribute("aria-describedby")).toBe("savekey-hint");
    expect(hint.textContent).toBe(
      "Off by default. Turn on for games that save but do not declare it.");
    expect(hint.classList.contains("meta")).toBe(true);
    expect(height(label)).toBeGreaterThanOrEqual(32);
    expect(styleOf(doc, checkbox).accentColor).toBe("rgb(255, 207, 92)");
  },
};

export const FocusRing = {
  name: "Focus ring",
  tags: ["job:open-and-play-a-game"],
  render: () => mount("primary-action"),
  async play({ canvasElement }) {
    const page = specimenFor(canvasElement);
    await page.ready;
    const doc = page.document;
    const input = doc.querySelector("#file");
    const label = doc.querySelector('label[for="file"]');

    const trusted = await page.pressTab();
    if (!trusted) {
      // The catalog has no trusted keyboard. Assert the target is reachable and
      // that the shipped rule is present; the test runner proves the ring.
      input.focus();
      expect(doc.activeElement).toBe(input);
      const hasRule = [...doc.styleSheets].some(sheet =>
        [...sheet.cssRules].some(rule =>
          String(rule.selectorText ?? "").includes(":focus-visible")));
      expect(hasRule).toBe(true);
      return;
    }

    expect(doc.activeElement).toBe(input);
    expect(input.matches(":focus-visible")).toBe(true);
    const style = styleOf(doc, label);
    expect(style.outlineStyle).toBe("solid");
    expect(style.outlineWidth).toBe("2px");
    expect(style.outlineColor).toBe("rgb(255, 207, 92)");
  },
};
