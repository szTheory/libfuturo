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
const controllerShell = '<path d="M7 5.5h10c2 0 3.3 1.3 3.9 3.5l1.4 6.6c.6 3.3-2.7 4.9-4.8 2.5L15 15H9l-2.5 3.1c-2.1 2.4-5.4.8-4.8-2.5L3.1 9C3.7 6.8 5 5.5 7 5.5Z"/>';
const GLYPHS = Object.freeze({
  "launcher-controller": controllerShell +
    '<path d="M7.4 8.4v4.8m-2.4-2.4h4.8"/>' +
    '<g fill="currentColor" stroke="none"><circle cx="16.7" cy="8.7" r=".95"/><circle cx="16.7" cy="12.9" r=".95"/><circle cx="14.6" cy="10.8" r=".95"/><circle cx="18.8" cy="10.8" r=".95"/></g>',
  "launcher-controller-off": controllerShell + '<path d="M3 3l18 18"/>',
  grid: '<rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/>',
  "launcher-settings": '<path d="M2 5h4m5 0h11M2 12h11m5 0h4M2 19h4m5 0h11"/>' +
    '<circle cx="8.5" cy="5" r="2.5"/><circle cx="15.5" cy="12" r="2.5"/><circle cx="8.5" cy="19" r="2.5"/>',
  vibration: '<rect x="8" y="4" width="8" height="16" rx="2"/><path d="M5 8q-2 4 0 8M19 8q2 4 0 8M2 6q-3 6 0 12M22 6q3 6 0 12"/>',
  bookmark: '<path d="M7 4h10v16l-5-4-5 4Z"/>',
  "bookmark-plus": '<path d="M7 4h10v16l-5-4-5 4ZM12 8v4M10 10h4"/>',
  cartridge: '<path d="M7 3.5h10A1.5 1.5 0 0 1 18.5 5v14a1.5 1.5 0 0 1-1.5 1.5H7A1.5 1.5 0 0 1 5.5 19V5A1.5 1.5 0 0 1 7 3.5ZM9 6.5h6M9 10.5h6v6H9Z"/>',
  "chevron-down": '<path d="M6.5 9.5 12 15l5.5-5.5"/>',
  download: '<path d="M12 4v10M8 10.5l4 4 4-4M5 19.5h14"/>',
  file: '<path d="M6.5 3.5h7l4 4V20a1.5 1.5 0 0 1-1.5 1.5H6.5A1.5 1.5 0 0 1 5 20V5a1.5 1.5 0 0 1 1.5-1.5ZM13.5 3.5V8H18"/>',
  folder: '<path d="M5 6.5h4l2 2h8A1.5 1.5 0 0 1 20.5 10v8a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V8A1.5 1.5 0 0 1 5 6.5Z"/>',
  "folder-minus": '<path d="M5 6.5h4l2 2h8A1.5 1.5 0 0 1 20.5 10v8a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V8A1.5 1.5 0 0 1 5 6.5ZM8.5 13h7"/>',
  "folder-plus": '<path d="M5 6.5h4l2 2h8A1.5 1.5 0 0 1 20.5 10v8a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V8A1.5 1.5 0 0 1 5 6.5ZM12 9.5v7M8.5 13h7"/>',
  globe: '<circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4" ry="9"/><path d="M3 12h18"/>',
  home: '<path d="M4 10.5 12 4l8 6.5M6.5 9.5V20h11V9.5"/>',
  keyboard: '<path d="M5 7h14a1.5 1.5 0 0 1 1.5 1.5v7A1.5 1.5 0 0 1 19 17H5a1.5 1.5 0 0 1-1.5-1.5v-7A1.5 1.5 0 0 1 5 7ZM7 10.5h.01M10 10.5h.01M13 10.5h.01M16 10.5h.01M8 14h8"/>',
  play: '<path d="M8 5.5v13l10-6.5Z"/>',
  reset: '<path d="M9 14 4 9l5-5M4 9h9a6 6 0 0 1 0 12h-4"/>',
  sliders: '<path d="M3.5 8h3M11.5 8h9M3.5 16h9M17.5 16h3"/><circle cx="9" cy="8" r="2.5"/><circle cx="15" cy="16" r="2.5"/>',
  "arrow-left": '<path d="M10 5 3 12l7 7M3 12h18"/>',
  alert: '<path d="M12 4.5 21 20H3ZM12 10v4.5M12 17.5h.01"/>',
  info: '<path d="M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18ZM12 11v5M12 8h.01"/>',
  "system-a78": '<path d="M9.5 4h5v3h-5zM12 7v8M6 15h12l1.5 5h-15z"/>',
  "system-nes": '<path d="M6 7h12a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2ZM8.5 10.5v4M6.5 12.5h4M15 11h.01M17 14h.01"/>',
  trash: '<path d="M4.5 7h15M9.5 7V4.5h5V7M6.5 7l1 13h9l1-13M10 11v5M14 11v5"/>',
  upload: '<path d="M12 20V10M8 13.5l4-4 4 4M5 4.5h14"/>',
  fps: '<path d="M3 17a9 9 0 1 1 18 0M12 14l5-6M5 12l2 1M12 5v2M19 12l-2 1M6 20h12"/><circle cx="12" cy="14" r="1.5"/>',
  pixels: '<path d="M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z"/>',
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
