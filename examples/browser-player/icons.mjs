// SPDX-License-Identifier: Apache-2.0
// The page's icon set. One family on a 24 px grid, 2 px stroke and round joins,
// drawn at 16 px before the label, so a control, a row and a menu entry read as
// one system. A glyph is decoration: the label is the accessible name and an
// icon-only control carries its name in aria-label, so every glyph is
// aria-hidden. Geometry lives here once. index.html names a glyph with
// data-icon and start() inserts it; rows built at runtime ask for one directly.
const SVG_NS = "http://www.w3.org/2000/svg";

// Inner markup, not text. These strings are constants in this module and never
// user data, so assigning them to an SVG element cannot inject anything.
const GLYPHS = Object.freeze({
  bookmark: '<path d="M7 4h10v16l-5-4-5 4Z"/>',
  "bookmark-plus": '<path d="M7 4h10v16l-5-4-5 4ZM12 8v4M10 10h4"/>',
  cartridge: '<path d="M7 3.5h10A1.5 1.5 0 0 1 18.5 5v14a1.5 1.5 0 0 1-1.5 1.5H7A1.5 1.5 0 0 1 5.5 19V5A1.5 1.5 0 0 1 7 3.5ZM9 6.5h6M9 10.5h6v6H9Z"/>',
  "chevron-down": '<path d="M6.5 9.5 12 15l5.5-5.5"/>',
  download: '<path d="M12 4v10M8 10.5l4 4 4-4M5 19.5h14"/>',
  file: '<path d="M6.5 3.5h7l4 4V20a1.5 1.5 0 0 1-1.5 1.5H6.5A1.5 1.5 0 0 1 5 20V5a1.5 1.5 0 0 1 1.5-1.5ZM13.5 3.5V8H18"/>',
  folder: '<path d="M5 6.5h4l2 2h8A1.5 1.5 0 0 1 20.5 10v8a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V8A1.5 1.5 0 0 1 5 6.5Z"/>',
  "folder-minus": '<path d="M5 6.5h4l2 2h8A1.5 1.5 0 0 1 20.5 10v8a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V8A1.5 1.5 0 0 1 5 6.5ZM8.5 13h7"/>',
  "folder-plus": '<path d="M5 6.5h4l2 2h8A1.5 1.5 0 0 1 20.5 10v8a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V8A1.5 1.5 0 0 1 5 6.5ZM12 9.5v7M8.5 13h7"/>',
  home: '<path d="M4 10.5 12 4l8 6.5M6.5 9.5V20h11V9.5"/>',
  keyboard: '<path d="M5 7h14a1.5 1.5 0 0 1 1.5 1.5v7A1.5 1.5 0 0 1 19 17H5a1.5 1.5 0 0 1-1.5-1.5v-7A1.5 1.5 0 0 1 5 7ZM7 10.5h.01M10 10.5h.01M13 10.5h.01M16 10.5h.01M8 14h8"/>',
  play: '<path d="M8 5.5v13l10-6.5Z"/>',
  reset: '<path d="M9 14 4 9l5-5M4 9h9a6 6 0 0 1 0 12h-4"/>',
  sliders: '<path d="M3.5 8h3M11.5 8h9M3.5 16h9M17.5 16h3"/><circle cx="9" cy="8" r="2.5"/><circle cx="15" cy="16" r="2.5"/>',
  gamepad: '<path d="M7 9h10a4 4 0 0 1 4 4v.5a2.5 2.5 0 0 1-4.5 1.6L15 13H9l-1.5 2.1A2.5 2.5 0 0 1 3 13.5V13a4 4 0 0 1 4-4ZM7 11v2M6 12h2M16 11.5h.01"/>',
  "gamepad-off": '<path d="M7 9h10a4 4 0 0 1 4 4v.5a2.5 2.5 0 0 1-4.5 1.6L15 13H9l-1.5 2.1A2.5 2.5 0 0 1 3 13.5V13a4 4 0 0 1 4-4ZM4 4l16 16"/>',
  "arrow-left": '<path d="M10 5 3 12l7 7M3 12h18"/>',
  alert: '<path d="M12 4.5 21 20H3ZM12 10v4.5M12 17.5h.01"/>',
  info: '<path d="M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18ZM12 11v5M12 8h.01"/>',
  "system-a78": '<path d="M9.5 4h5v3h-5zM12 7v8M6 15h12l1.5 5h-15z"/>',
  "system-nes": '<path d="M6 7h12a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2ZM8.5 10.5v4M6.5 12.5h4M15 11h.01M17 14h.01"/>',
  trash: '<path d="M4.5 7h15M9.5 7V4.5h5V7M6.5 7l1 13h9l1-13M10 11v5M14 11v5"/>',
  upload: '<path d="M12 20V10M8 13.5l4-4 4 4M5 4.5h14"/>',
  volume: '<path d="M4 9.5h3l5-4v13l-5-4H4ZM16 9.5a4 4 0 0 1 0 5M18.5 7a8 8 0 0 1 0 10"/>',
});

export const iconNames = Object.freeze(Object.keys(GLYPHS));

/** Build one glyph. Returns null for a name the set does not carry. */
export function icon(name, doc = document) {
  const markup = GLYPHS[name];
  if (!markup) return null;
  const svg = doc.createElementNS(SVG_NS, "svg");
  svg.dataset.glyph = name;
  svg.setAttribute("viewBox", "0 0 24 24");
  svg.setAttribute("fill", "none");
  svg.setAttribute("stroke", "currentColor");
  svg.setAttribute("stroke-width", "2");
  svg.setAttribute("stroke-linecap", "round");
  svg.setAttribute("stroke-linejoin", "round");
  svg.setAttribute("aria-hidden", "true");
  svg.setAttribute("focusable", "false");
  svg.innerHTML = markup;
  return svg;
}

/**
 * Insert the glyph each element names in data-icon, before its label. Runs once
 * at start-up and is safe to call again: an element that already carries its
 * glyph is left alone.
 */
export function applyIcons(root = document) {
  for (const host of root.querySelectorAll("[data-icon]")) {
    if (host.querySelector(":scope > svg")) continue;
    const svg = icon(host.dataset.icon, host.ownerDocument ?? document);
    if (svg) host.prepend(svg);
  }
}
