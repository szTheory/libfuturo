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
  "game-save": '<path d="M4 3h12l4 4v14H4ZM8 3v6h8V3M8 21v-7h8v7"/>',
  star: '<path d="M12 2.8 15 9l6.9 1-5 4.9 1.2 6.8-6.1-3.2-6.1 3.2 1.2-6.8-5-4.9L9 9Z"/>',
  "saved-check": '<path d="m5 12 5 5L19 7" stroke-width="3"/>',
  "save-state": '<path d="M3 7h4l2-3h6l2 3h4v13H3Z"/><circle cx="12" cy="13" r="3.5"/>',
  autosave: '<path d="M20 10a8 8 0 1 0-1 6M20 4v6h-6M12 8v4l-3 2"/>',
  "state-save": '<path d="M3 7h4l2-3h6l2 3h4v13H3Z M10 13h4M12 11v4"/>',
  "state-restore": '<path d="M3 5v6h6M3 11a9 9 0 1 1 2 7M12 7v5l3 2"/>',
  pause: '<path d="M8 5v14M16 5v14" stroke-width="4"/>',
  more: '<path d="M5 12h.01M12 12h.01M19 12h.01" stroke-width="3.5"/>',
  close: '<path d="M6 6l12 12M18 6 6 18"/>',
  power: '<path d="M12 3v9M6 6a8.5 8.5 0 1 0 12 0"/>',
  cartridge: '<path d="M7 3.5h10A1.5 1.5 0 0 1 18.5 5v14a1.5 1.5 0 0 1-1.5 1.5H7A1.5 1.5 0 0 1 5.5 19V5A1.5 1.5 0 0 1 7 3.5ZM9 6.5h6M9 10.5h6v6H9Z"/>',
  "chevron-down": '<path d="M6.5 9.5 12 15l5.5-5.5"/>',
  download: '<path d="M12 4v10M8 10.5l4 4 4-4M5 19.5h14"/>',
  file: '<path d="M6.5 3.5h7l4 4V20a1.5 1.5 0 0 1-1.5 1.5H6.5A1.5 1.5 0 0 1 5 20V5a1.5 1.5 0 0 1 1.5-1.5ZM13.5 3.5V8H18"/>',
  folder: '<path d="M5 6.5h4l2 2h8A1.5 1.5 0 0 1 20.5 10v8a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V8A1.5 1.5 0 0 1 5 6.5Z"/>',
  "folder-minus": '<path d="M5 6.5h4l2 2h8A1.5 1.5 0 0 1 20.5 10v8a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V8A1.5 1.5 0 0 1 5 6.5ZM8.5 13h7"/>',
  "folder-plus": '<path d="M5 6.5h4l2 2h8A1.5 1.5 0 0 1 20.5 10v8a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 18V8A1.5 1.5 0 0 1 5 6.5ZM12 9.5v7M8.5 13h7"/>',
  globe: '<circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4" ry="9"/><path d="M3 12h18"/>',
  home: '<path d="M4 10.5 12 4l8 6.5M6.5 9.5V20h11V9.5"/>',
  bluetooth: '<path d="M6 6l12 12-6 4V2l6 4L6 18"/>',
  usb: '<path d="M12 18V3m-3 3 3-3 3 3M12 15l-6-5V8m6 5 6-5V6"/><circle cx="12" cy="20" r="2"/><circle cx="6" cy="7" r="1"/><rect x="17" y="4" width="2" height="2"/>',
  copy: '<rect x="8" y="8" width="12" height="13" rx="2"/><path d="M4 15V5a2 2 0 0 1 2-2h9"/>',
  keyboard: '<path d="M5 7h14a1.5 1.5 0 0 1 1.5 1.5v7A1.5 1.5 0 0 1 19 17H5a1.5 1.5 0 0 1-1.5-1.5v-7A1.5 1.5 0 0 1 5 7ZM7 10.5h.01M10 10.5h.01M13 10.5h.01M16 10.5h.01M8 14h8"/>',
  rewind: '<path d="M11 5 2 12l9 7zM22 5l-9 7 9 7z" fill="currentColor" stroke="none"/>',
  forward: '<path d="m2 5 9 7-9 7zM13 5l9 7-9 7z" fill="currentColor" stroke="none"/>',
  play: '<path d="M8 5.5v13l10-6.5Z"/>',
  reset: '<path d="M20 4v6h-6M20 10a8.5 8.5 0 1 0 .4 5"/>',
  sliders: '<path d="M3.5 8h3M11.5 8h9M3.5 16h9M17.5 16h3"/><circle cx="9" cy="8" r="2.5"/><circle cx="15" cy="16" r="2.5"/>',
  "arrow-left": '<path d="M10 5 3 12l7 7M3 12h18"/>',
  "arrow-right": '<path d="M14 5 21 12l-7 7M21 12H3"/>',
  alert: '<path d="M12 4.5 21 20H3ZM12 10v4.5M12 17.5h.01"/>',
  info: '<path d="M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18ZM12 11v5M12 8h.01"/>',
  trash: '<path d="M4.5 7h15M9.5 7V4.5h5V7M6.5 7l1 13h9l1-13M10 11v5M14 11v5"/>',
  upload: '<path d="M12 20V10M8 13.5l4-4 4 4M5 4.5h14"/>',
  fps: '<path d="M3 17a9 9 0 1 1 18 0M12 14l5-6M5 12l2 1M12 5v2M19 12l-2 1M6 20h12"/><circle cx="12" cy="14" r="1.5"/>',
  pixels: '<path d="M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z"/>',
  volume: '<path d="M4 9.5h3l5-4v13l-5-4H4ZM16 9.5a4 4 0 0 1 0 5M18.5 7a8 8 0 0 1 0 10"/>',
  muted: '<path d="M4 9.5h3l5-4v13l-5-4H4ZM16 9l6 6m0-6-6 6"/>',
  fullscreen: '<path d="M4 9V4h5M20 9V4h-5M4 15v5h5M20 15v5h-5"/>',
  windowed: '<path d="M4 9h5V4M20 9h-5V4M4 15h5v5M20 15h-5v5"/>',
  monitor: '<rect x="3" y="4" width="18" height="13" rx="2"/><path d="M12 17v4M8 21h8"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M19 5l-1.5 1.5m-11 11L5 19"/>',
  moon: '<path d="M20.8 14A9 9 0 0 1 10 3.2 9 9 0 1 0 20.8 14Z"/>',
  camera: '<path d="M3 7h4l2-3h6l2 3h4v13H3z"/><circle cx="12" cy="13" r="4"/>',
  sync: '<path d="M20 10a8 8 0 0 0-14-3L3 10m0-6v6h6m-5 4a8 8 0 0 0 14 3l3-3m0 6v-6h-6"/>',
  shuffle: '<path d="M3 6h3c5 0 7 12 12 12h3m-3-3 3 3-3 3M3 18h3c1.6 0 3-1.4 4-3m4-6c1-1.6 2.3-3 4-3h3m-3-3 3 3-3 3"/>',
  dpad: '<path d="M9 2h6v7h7v6h-7v7H9v-7H2V9h7z" fill="currentColor" stroke="none"/><circle cx="12" cy="12" r="2" fill="var(--surface-hover)" stroke="none"/>',
});

const CONSOLES = Object.freeze({
  "system-a78": `
    <path fill="#272c32" d="M5 34 19 13h82l14 21v23l-8 8H13l-8-8z"/>
    <path fill="#606770" d="M5 34 19 13h82l14 21z"/>
    <path fill="#373c42" d="M12 32 22 16h76l10 16z"/>
    <path fill="#11151b" d="M33 18h54l3 8H30z"/>
    <path fill="#adb7c1" d="M5 34h110v7H5z"/>
    <path stroke="#f2f4f6" d="M6 35h108"/>
    <path fill="#dc5145" d="M7 38h106v2H7z"/>
    <path fill="#12161c" d="M5 42h110v15H5zM16 65h12v3H16zm76 0h12v3H92z"/>
    <path fill="#59606a" d="M12 46h18v7H12zm66 0h14v7H78zm17 0h14v7H95z"/>
    <path fill="#e95942" d="M34 48h5v3h-5z"/>
    <path stroke="#8b929d" stroke-width="2" d="M52 19v5m5-5v5m5-5v5m5-5v5"/>`,
  "system-sms": `
    <path fill="#20252d" d="M6 35 22 11h75l17 24v21l-9 9H15l-9-9z"/>
    <path fill="#616973" d="M6 35 22 11h75l17 24z"/>
    <path fill="#353b43" d="M10 34 23 13h73l14 21z"/>
    <path fill="#171b22" d="M28 15h64l8 16H20z"/>
    <path fill="#cb433c" d="M31 17h58l5 11H26z"/>
    <path fill="#191d23" d="M35 19h50l2 5H33z"/>
    <path fill="#df4842" d="M6 35h108v4H6z"/>
    <path fill="#12161c" d="M7 43h106v13H7z"/>
    <path fill="#777e88" d="M16 46h20v7H16zm65 0h14v7H81zm17 0h11v7H98z"/>
    <path fill="#bdc4ca" d="M17 47h18v2H17zM40 47h16v2H40z"/>
    <path fill="#ff685a" d="M61 47h5v3h-5z"/>`,
  "system-gb": `
    <path fill="#93949b" d="M36 3h47v58q0 13-13 13H36z"/>
    <path fill="#d8d7d3" d="M35 2h47v57q0 12-12 12H35z"/>
    <path fill="#757580" d="M39 8h39v24q0 6-6 6H39z"/>
    <path fill="#353944" d="M45 11h28v24H45z"/>
    <path fill="#abb761" d="M46 12h26v22H46z"/>
    <path fill="#677748" d="M46 12h26v2H46z"/>
    <path fill="#ea6057" d="M41 19h2v2h-2z"/>
    <path fill="#292d35" d="M44 44h5v5h5v5h-5v5h-5v-5h-5v-5h5z"/>
    <circle fill="#9f2459" cx="65" cy="53" r="4.5"/><circle fill="#9f2459" cx="75" cy="47" r="4.5"/>
    <path stroke="#777884" stroke-width="2.5" d="m49 65 6-2m3 2 6-2m6 4 2-6m2 4 2-6"/>`,
  "system-gbc": `
    <rect x="35" y="3" width="50" height="71" rx="7" fill="#432873"/>
    <rect x="35" y="2" width="49" height="69" rx="7" fill="#875bc6"/>
    <rect x="39" y="6" width="41" height="34" rx="4" fill="#242431"/>
    <path fill="#697386" d="M45 9h29v25H45z"/>
    <path fill="#bbc9d6" d="M46 10h27v23H46z"/>
    <path fill="#ed6050" d="M41 18h2v2h-2zM51 36h3v2h-3z"/>
    <path fill="#6acf94" d="M55 36h3v2h-3z"/>
    <path fill="#f8d766" d="M59 36h3v2h-3z"/>
    <path fill="#59acfe" d="M63 36h3v2h-3z"/>
    <path fill="#232530" d="M44 44h5v5h5v5h-5v5h-5v-5h-5v-5h5z"/>
    <circle fill="#232530" cx="65" cy="53" r="4.5"/><circle fill="#232530" cx="75" cy="47" r="4.5"/>
    <path stroke="#343443" stroke-width="2.5" d="M50 64h6m3 0h6m6-4h8m-8 4h8m-8 4h6"/>`,
  "system-pce": `
    <rect x="16" y="18" width="88" height="48" rx="6" fill="#c9c6bd"/>
    <rect x="16" y="14" width="88" height="46" rx="6" fill="#eceae3"/>
    <path fill="#bfbcb2" d="M16 46h88v14H16z"/>
    <path fill="#d9d6cd" d="M24 19h54v22H24z"/>
    <path fill="#2b2e35" d="M36 24h30v4H36z"/>
    <path stroke="#a5a298" d="M24 33h54m-54 4h54"/>
    <path fill="#d8503f" d="M85 20h12v5H85z"/>
    <circle fill="#3a3d45" cx="91" cy="35" r="4"/>
    <path fill="#22252c" d="M26 50h8v5h-8zm12 0h8v5h-8z"/>
    <path fill="#e0a43a" d="M84 51h10v3H84z"/>`,
  "system-ws": `
    <rect x="14" y="16" width="92" height="50" rx="10" fill="#d9d6cd"/>
    <rect x="40" y="23" width="52" height="34" rx="3" fill="#2b2e35"/>
    <path fill="#9cab84" d="M45 27h42v26H45z"/>
    <path fill="#22252c" d="M23 24h6v5h-6zm0 14h6v5h-6zm-6-7h5v5h-5zm12 0h5v5h-5z"/>
    <path fill="#22252c" d="M23 49h6v4h-6zm0 8h6v4h-6zm-6-4h5v4h-5zm12 0h5v4h-5z"/>
    <circle fill="#3a3d45" cx="99" cy="40" r="4"/>
    <circle fill="#3a3d45" cx="96" cy="52" r="4"/>`,
  "system-wsc": `
    <rect x="14" y="16" width="92" height="50" rx="10" fill="#8d93b8"/>
    <rect x="40" y="23" width="52" height="34" rx="3" fill="#2b2e35"/>
    <path fill="#7fc3c9" d="M45 27h42v26H45z"/>
    <path fill="#22252c" d="M23 24h6v5h-6zm0 14h6v5h-6zm-6-7h5v5h-5zm12 0h5v5h-5z"/>
    <path fill="#22252c" d="M23 49h6v4h-6zm0 8h6v4h-6zm-6-4h5v4h-5zm12 0h5v4h-5z"/>
    <circle fill="#3a3d45" cx="99" cy="40" r="4"/>
    <circle fill="#3a3d45" cx="96" cy="52" r="4"/>`,
  "system-gg": `
    <rect x="4" y="8" width="112" height="62" rx="16" fill="#171a21"/>
    <rect x="4" y="6" width="112" height="60" rx="16" fill="#464d58"/>
    <rect x="32" y="10" width="56" height="52" rx="6" fill="#171b23"/>
    <path fill="#637889" d="M39 15h42v37H39z"/>
    <path fill="#b5cbd9" d="M40 16h40v35H40z"/>
    <path fill="#292d36" d="M16 26h7v7h7v7h-7v7h-7v-7H9v-7h7z"/>
    <circle fill="#191e27" cx="95" cy="41" r="6"/><circle fill="#191e27" cx="106" cy="31" r="6"/>
    <path fill="#ef5e53" d="M35 28h2v4h-2zM43 55h4v3h-4z"/>
    <path fill="#71cf91" d="M48 55h4v3h-4z"/>
    <path fill="#4ca2ed" d="M53 55h4v3h-4z"/>
    <path stroke="#14191f" stroke-width="2" d="M94 18h11M93 53h14m-14 4h14m-14 4h12"/>`,
  "system-ngpc": `
    <rect x="9" y="8" width="102" height="62" rx="15" fill="#1d3f4b"/>
    <rect x="9" y="6" width="102" height="60" rx="15" fill="#3f8196"/>
    <rect x="36" y="11" width="48" height="47" rx="5" fill="#171b23"/>
    <path fill="#637889" d="M43 16h34v33H43z"/>
    <path fill="#b5cbd9" d="M44 17h32v31H44z"/>
    <circle fill="#191e27" cx="22" cy="33" r="9"/><circle fill="#8b96a1" cx="22" cy="31" r="5.5"/>
    <circle fill="#191e27" cx="94" cy="37" r="5.5"/><circle fill="#191e27" cx="103" cy="26" r="5.5"/>
    <path fill="#ef5e53" d="M39 27h2v4h-2z"/>
    <path stroke="#14191f" stroke-width="3" stroke-linecap="round" d="M91 54h9"/>
    <path stroke="#14191f" stroke-width="2" d="M17 49h10m-10 4h10"/>`,
  "system-neogeo": `
    <path fill="#1a1e26" d="M7 40 18 26h84l11 14v25l-7 7H14l-7-7z"/>
    <path fill="#4a515e" d="M7 40 18 24h84l11 16z"/>
    <path fill="#2b313c" d="M7 40h106v24l-7 6H14l-7-6z"/>
    <ellipse fill="#11141a" cx="32" cy="33" rx="12" ry="4.5"/>
    <path stroke="#b9c1cb" stroke-width="4" d="M32 33V17"/>
    <circle fill="#c4342f" cx="32" cy="14" r="10"/><circle fill="#f4837a" cx="29" cy="11" r="3"/>
    <ellipse fill="#e2483f" cx="60" cy="35" rx="6" ry="4"/>
    <ellipse fill="#f2c94c" cx="73" cy="31" rx="6" ry="4"/>
    <ellipse fill="#54b97a" cx="87" cy="30" rx="6" ry="4"/>
    <ellipse fill="#4c8fe0" cx="100" cy="33" rx="6" ry="4"/>
    <path fill="#0f1217" d="M50 48h20v16H50z"/>
    <path fill="#e2b84a" d="M59 51h2v10h-2z"/>
    <path fill="#ef5e53" d="M16 48h8v3h-8z"/>`,
  "system-md": `
    <path fill="#1c2129" d="M7 27 18 11h84l11 16v31l-8 7H15l-8-7z"/>
    <path fill="#535b66" d="M7 27 18 11h84l11 16v25H7z"/>
    <path fill="#2c323b" d="M10 28 20 13h80l10 15v22H10z"/>
    <ellipse fill="#101319" cx="60" cy="32" rx="31" ry="24"/>
    <ellipse fill="#68727e" cx="60" cy="30" rx="28" ry="21"/>
    <ellipse fill="#242932" cx="60" cy="30" rx="26" ry="19"/>
    <path fill="#0e1116" d="M38 23h44v8H38zM7 52h106v6H7z"/>
    <path fill="#b5a274" d="M47 36h26v3H47z"/>
    <path fill="#ef5550" d="M15 34h11v5H15zM89 43h5v3h-5z"/>
    <path fill="#a8b0b9" d="M95 34h10v5H95z"/>
    <path fill="#0e1116" d="M17 56h18v7H17zm68 0h18v7H85z"/>
    <path stroke="#8e97a1" d="M19 58h14m-14 2h14m54-2h14m-14 2h14"/>`,
  "system-nes": `
    <path fill="#b7bec4" d="M8 17 24 4h80l9 13v42H8z"/>
    <path fill="#e6e8e8" d="M8 17 24 4h80l9 13z"/>
    <path fill="#929ba4" d="M113 17v42l-8 10V24z"/>
    <path fill="#59636d" d="M8 47h97v22H8z"/>
    <path fill="#303840" d="M8 47h97v3H8zM8 65h97v4H8z"/>
    <path fill="#d3d6d8" d="M8 17h97v30H8z"/>
    <path fill="#717980" d="M16 21h57v22H16z"/>
    <path fill="#c6cacc" d="M17 22h55v20H17z"/>
    <path fill="#252b32" d="M79 17 88 4h12l-8 13v48H79z"/>
    <path stroke="#68717a" stroke-width="1.4" d="m82 17 9-13m-5 13 8-13m-4 13 7-13M82 18v28m4-28v28m4-28v28"/>
    <path fill="#969fa5" d="M13 53h15v8H13zm19 0h15v8H32z"/>
    <path fill="#dadddf" d="M14 54h13v5H14zm19 0h13v5H33z"/>
    <path fill="#252b32" d="M60 53h16v9H60zm35 0h8v9h-8z"/>
    <path stroke="#b9c1c6" d="M62 55h12m-12 2h12m-12 2h12m23-4h4m-4 2h4m-4 2h4"/>
    <path fill="#ed5246" d="M50 55h5v3h-5zM22 27h19v2H22z"/>
    <path fill="#42484e" d="M14 69h10v3H14zm75 0h10v3H89z"/>`,
});

export const iconNames = Object.freeze([...Object.keys(GLYPHS), ...Object.keys(CONSOLES)]);

/** Build one glyph. Returns null for a name the set does not carry. */
export function icon(name, doc = document) {
  const artwork = CONSOLES[name];
  const markup = artwork ?? GLYPHS[name];
  if (!markup) return null;
  const svg = doc.createElementNS(SVG_NS, "svg");
  svg.dataset.glyph = name;
  svg.setAttribute("viewBox", artwork ? "0 0 120 76" : "0 0 24 24");
  svg.setAttribute("fill", "none");
  svg.setAttribute("stroke", artwork ? "none" : "currentColor");
  svg.setAttribute("stroke-width", "2");
  svg.setAttribute("stroke-linecap", "round");
  svg.setAttribute("stroke-linejoin", "round");
  svg.setAttribute("aria-hidden", "true");
  svg.setAttribute("focusable", "false");
  svg.innerHTML = markup;
  if (artwork) svg.replaceChildren(...svg.children);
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
