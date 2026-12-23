// SPDX-License-Identifier: Apache-2.0
// The primitive catalogue. One entry per primitive the page actually renders.
//
// The specimen page (specimen.html) is a verbatim copy of these fragments from
// examples/browser-player/index.html; the drift test (tests/specimen.test.mjs)
// extracts each fragment from both files, normalises whitespace and attribute
// order, and fails on any difference. Runtime state — the error class and role,
// enabled controls, a save sentence, an open menu — is applied by the story,
// never baked into the specimen.
//
// A locator is { id } or { tag, attrs }.

export const PRIMITIVES = [
  {
    name: "primary-action",
    title: "Primary action",
    note:
      "The one primary control in the launcher: the file input and its label. "
      + "The input is visually hidden; the label is a 32 px control with a 44 px "
      + "target and the amber fill.",
    parts: [{ id: "file" }, { tag: "label", attrs: { for: "file" } }],
    tags: ["job:open-and-play-a-game"],
  },
  {
    name: "icon-control",
    title: "Icon control",
    note:
      "A 32 px icon button in the loaded rail with a 44 px target. The icon is "
      + "decorative; the button carries the accessible name.",
    parts: [{ id: "pause" }],
    tags: ["job:pause-and-open-the-in-game-menu"],
  },
  {
    name: "status-line",
    title: "Status line",
    note:
      "The polite status line. In the launcher it is the one 26/30 sentence; "
      + "once a game loads it stays in the tree but leaves the layout.",
    parts: [{ id: "status" }],
    tags: ["job:open-and-play-a-game", "job:fix-a-failed-load"],
  },
  {
    name: "save-line",
    title: "Save line",
    note:
      "The one sentence the save is doing, with the Save options disclosure beside it.",
    parts: [{ id: "save" }, { id: "save-options" }],
    tags: ["job:save-and-restore-a-state", "job:quit-without-losing-progress"],
  },
  {
    name: "panel",
    title: "Save options",
    note:
      "The row behind the Save options disclosure: Export, Import and Delete, "
      + "then the earlier saves when there are any.",
    parts: [{ id: "save-panel" }],
    tags: [
      "job:save-and-restore-a-state",
      "job:import-or-export-a-game-save",
      "job:quit-without-losing-progress",
    ],
  },
  {
    name: "meta-line",
    title: "Meta line",
    note: "The quiet 12 px line the page uses for a save or high-score note.",
    parts: [{ id: "high-score" }],
    tags: ["job:quit-without-losing-progress"],
  },
  {
    name: "menu-row",
    title: "Menu row",
    note:
      "One row of the in-game menu sheet. Resume is the sheet's only amber row.",
    parts: [{ id: "menu-resume" }],
    tags: ["job:pause-and-open-the-in-game-menu"],
  },
  {
    name: "select-with-hint",
    title: "Select with label and hint",
    note:
      "The Atari 7800 region control inside Game settings: a label, the select, "
      + "and the hint that says where the current choice came from.",
    parts: [{ id: "region-group" }],
    tags: ["job:choose-region-or-savekey"],
  },
  {
    name: "checkbox-with-hint",
    title: "Checkbox with label and hint",
    note:
      "The SaveKey toggle inside Game settings: the checkbox and its label share "
      + "a 32 px row, and the hint explains the default.",
    parts: [{ id: "savekey-group" }],
    tags: ["job:choose-region-or-savekey"],
  },
];

export const primitiveByName = name => PRIMITIVES.find(item => item.name === name);
