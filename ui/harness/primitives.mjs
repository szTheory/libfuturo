// SPDX-License-Identifier: Apache-2.0
// The primitive catalogue. One entry per primitive the page actually renders.
//
// The specimen page (specimen.html) is a verbatim copy of these fragments from
// examples/browser-player/index.html; the drift test (tests/specimen.test.mjs)
// extracts each fragment from both files, normalises whitespace and attribute
// order, and fails on any difference. Runtime state — the error class and role,
// enabled controls, a save sentence — is applied by the story, never baked into
// the specimen.
//
// A locator is { id } or { tag, attrs }.

export const PRIMITIVES = [
  {
    name: "primary-action",
    title: "Primary action",
    note:
      "The one primary control: the file input and its label. The input is "
      + "visually hidden; the label carries the 44 px target and the amber fill.",
    parts: [{ id: "file" }, { tag: "label", attrs: { for: "file" } }],
    tags: ["job:open-and-play-a-game"],
  },
  {
    name: "secondary-action",
    title: "Secondary action",
    note: "A quiet control: the same 44 px target, a line instead of a fill.",
    parts: [{ id: "mute" }],
    tags: ["job:mute-or-turn-on-sound"],
  },
  {
    name: "disabled-action",
    title: "Disabled action",
    note: "The page ships this control disabled until a game is loaded.",
    parts: [{ id: "pause" }],
    tags: ["job:pause-and-open-the-in-game-menu"],
  },
  {
    name: "select-with-hint",
    title: "Select with label and hint",
    note:
      "The Atari 7800 region control: a label, the select, and the hint that "
      + "says where the current choice came from.",
    parts: [{ id: "region-group" }],
    tags: ["job:choose-region-or-savekey"],
  },
  {
    name: "checkbox-with-hint",
    title: "Checkbox with label and hint",
    note:
      "The SaveKey toggle: the checkbox and its label share a 44 px row, and "
      + "the hint explains the default.",
    parts: [{ id: "savekey-group" }],
    tags: ["job:choose-region-or-savekey"],
  },
  {
    name: "status-line",
    title: "Status line",
    note: "The polite status line, in the empty state.",
    parts: [{ id: "status" }],
    tags: ["job:open-and-play-a-game", "job:fix-a-failed-load"],
  },
  {
    name: "panel",
    title: "Panel",
    note:
      "The save panel: the save sentence, then Export, Import and Delete, then "
      + "the earlier copies.",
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
    note: "The quiet 12.5 px line the page uses for a hint or a save notice.",
    parts: [{ id: "high-score" }],
    tags: ["job:quit-without-losing-progress"],
  },
];

export const primitiveByName = name => PRIMITIVES.find(item => item.name === name);
