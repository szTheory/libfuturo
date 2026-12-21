// SPDX-License-Identifier: Apache-2.0
"use strict";

// Platform-correct application menu. Every packaged-visible item is explicit:
// there is no default Electron menu, no role "viewMenu" (it brings reload,
// DevTools and zoom accelerators), no Settings item, no Open Recent and no Help
// menu until Phase 27. The View menu is custom so packaged builds expose no
// reload, forceReload, toggleDevTools, resetZoom, zoomIn or zoomOut role.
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
 * Build the menu template. `fullscreenItem` is an optional template entry for
 * the fullscreen checkbox; 26-03 supplies it and it sits first in View, above a
 * separator. A null slot simply omits the item.
 */
function buildMenuTemplate({ isPackaged, win, fullscreenItem = null }) {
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

  return [
    ...(process.platform === "darwin" ? [{ role: "appMenu" }] : []),
    { label: "File", submenu: [{ role: "close" }] },
    { role: "editMenu" },
    { label: "View", submenu: view },
    { role: "windowMenu" },
  ];
}

/**
 * Build and install the application menu. Returns the built menu and the built
 * fullscreen MenuItem (resolved by id, never the template object) or null when
 * no slot was supplied.
 */
function installMenu({ isPackaged, win, fullscreenItem = null }) {
  const menu = Menu.buildFromTemplate(buildMenuTemplate({ isPackaged, win, fullscreenItem }));
  Menu.setApplicationMenu(menu);
  return {
    menu,
    fullscreenItem: fullscreenItem === null ? null : menu.getMenuItemById(FULLSCREEN_ITEM_ID),
  };
}

module.exports = {
  RELOAD_ITEM_ID,
  FULLSCREEN_ITEM_ID,
  buildMenuTemplate,
  installMenu,
};
