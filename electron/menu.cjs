// SPDX-License-Identifier: Apache-2.0
"use strict";

// Platform-correct application menu. Every packaged-visible item is explicit:
// there is no default Electron menu, no role "viewMenu" (it brings reload,
// DevTools and zoom accelerators), no Settings item and no Open Recent. The
// View menu is custom so packaged builds expose no reload, forceReload,
// toggleDevTools, resetZoom, zoomIn or zoomOut role. Help is explicit too: it
// contains only the items buildHelpItems supplies.
//
// Reload Player is deliberately non-accelerator: it is a recovery entry, not a
// production shortcut. buildMenuTemplate creates new MenuItem instances, so a
// template object is never the item the menu uses; installMenu returns the
// built menu and the built fullscreen item resolved by id.

const { Menu } = require("electron");
const { reloadPlayer } = require("./window.cjs");

const RELOAD_ITEM_ID = "view-reload-player";
const FULLSCREEN_ITEM_ID = "view-toggle-fullscreen";

/**
 * Template entry for the fullscreen checkbox. A custom checkbox (not
 * `role: "togglefullscreen"`) is used because the role does not sync `checked`
 * and `menuItem.click()` cannot drive it. The click handler calls the one
 * native mechanism and deliberately does not write `checked`; attachFullscreen
 * owns that from the native events.
 */
function createFullscreenItem({ win, platform = process.platform }) {
  return {
    id: FULLSCREEN_ITEM_ID,
    label: "Full Screen",
    type: "checkbox",
    accelerator: platform === "darwin" ? "Control+Command+F" : "F11",
    click: () => win.setFullScreen(!win.isFullScreen()),
  };
}

/**
 * Help items. "Licence Notices" always exists; "Check for Updates…" is added
 * first only when a handler is supplied, so Phase 27-03 adds the handler and
 * not a second menu definition. No item carries an accelerator.
 */
function buildHelpItems({ openNotices, showUpdates = null }) {
  const items = [];
  if (typeof showUpdates === "function") {
    items.push({ label: "Check for Updates…", click: showUpdates });
  }
  items.push({ label: "Licence Notices", click: openNotices });
  return items;
}

/**
 * Build the menu template. `fullscreenItem` is an optional template entry for
 * the fullscreen checkbox; 26-03 supplies it and it sits first in View, above a
 * separator. A null slot simply omits the item. `help` is appended as its own
 * top-level menu only when non-empty; the order on darwin is appMenu, File,
 * Edit, View, Window, Help.
 */
function buildMenuTemplate({ isPackaged, win, fullscreenItem = null, help = [] }) {
  const view = [];
  if (fullscreenItem) {
    view.push(fullscreenItem, { type: "separator" });
  }
  view.push({
    id: RELOAD_ITEM_ID,
    label: "Reload Player",
    click: () => reloadPlayer(win),
  });
  if (!isPackaged) {
    // Development only: the packaged build must never expose these.
    view.push({ type: "separator" }, { role: "reload" }, { role: "toggleDevTools" });
  }

  const template = [
    ...(process.platform === "darwin" ? [{ role: "appMenu" }] : []),
    { label: "File", submenu: [{ role: "close" }] },
    { role: "editMenu" },
    { label: "View", submenu: view },
    { role: "windowMenu" },
  ];
  if (Array.isArray(help) && help.length > 0) {
    template.push({ label: "Help", submenu: help });
  }
  return template;
}

/**
 * Build and install the application menu. Returns the built menu and the built
 * fullscreen MenuItem (resolved by id, never the template object) or null when
 * no slot was supplied.
 */
function installMenu({ isPackaged, win, fullscreenItem = null, help = [] }) {
  const menu = Menu.buildFromTemplate(buildMenuTemplate({ isPackaged, win, fullscreenItem, help }));
  Menu.setApplicationMenu(menu);
  return {
    menu,
    fullscreenItem: fullscreenItem === null ? null : menu.getMenuItemById(FULLSCREEN_ITEM_ID),
  };
}

module.exports = {
  RELOAD_ITEM_ID,
  FULLSCREEN_ITEM_ID,
  createFullscreenItem,
  buildHelpItems,
  buildMenuTemplate,
  installMenu,
};
