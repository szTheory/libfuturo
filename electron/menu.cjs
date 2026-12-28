// SPDX-License-Identifier: Apache-2.0
"use strict";

const { t } = require("./locale.cjs");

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
const OPEN_GAME_ITEM_ID = "file-open-game";
const CHOOSE_BIOS_ITEM_ID = "file-choose-ngpc-bios";
const SAVE_STATE_ITEM_ID = "game-save-state";
const RESTORE_STATE_ITEM_ID = "game-restore-state";
const RESET_ITEM_ID = "game-reset";
const PAUSE_ITEM_ID = "game-pause";

/**
 * Gameplay items for the Game menu. Every item starts disabled: main enables
 * them from the page's capabilities answer, never by guessing from the window
 * title. `sendCommand` posts one host command (docs/player-host-contract.md).
 */
function buildGameItems({ sendCommand }) {
  if (typeof sendCommand !== "function") return [];
  return [
    {
      id: SAVE_STATE_ITEM_ID,
      label: t("Save State"),
      accelerator: "CmdOrCtrl+S",
      enabled: false,
      click: () => sendCommand("save-state"),
    },
    {
      id: RESTORE_STATE_ITEM_ID,
      label: t("Restore State"),
      accelerator: "Shift+CmdOrCtrl+S",
      enabled: false,
      click: () => sendCommand("restore-state"),
    },
    { type: "separator" },
    {
      id: RESET_ITEM_ID,
      label: t("Reset"),
      enabled: false,
      click: () => sendCommand("reset"),
    },
    {
      id: PAUSE_ITEM_ID,
      label: t("Pause"),
      accelerator: "CmdOrCtrl+P",
      enabled: false,
      click: () => sendCommand("pause"),
    },
  ];
}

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
    label: t("Full Screen"),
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
function buildHelpItems({ openNotices, showUpdates = null, showShortcuts = null }) {
  const items = [];
  if (typeof showUpdates === "function") {
    items.push({ label: t("Check for Updates…"), click: showUpdates });
  }
  if (typeof showShortcuts === "function") {
    items.push({ label: t("Keyboard Shortcuts"), click: showShortcuts });
  }
  items.push({ label: t("Licence Notices"), click: openNotices });
  return items;
}

/**
 * The File submenu. An optional openGame handler adds the native File > Open
 * Game… item; when it is null the submenu stays exactly [{ role: "close" }] so
 * every gate stage that supplies no handler keeps the Phase 25/26 shape. The
 * item never adds a recent-documents entry (the dialog passes
 * dontAddToRecent), and CmdOrCtrl+O is not a gameplay key.
 */
function fileSubmenu(openGame, chooseBios) {
  if (typeof openGame !== "function") return [{ role: "close" }];
  return [
    { id: OPEN_GAME_ITEM_ID, label: t("Open Game…"), accelerator: "CmdOrCtrl+O", click: openGame },
    ...(typeof chooseBios === "function"
      ? [{ id: CHOOSE_BIOS_ITEM_ID, label: t("Choose Neo Geo Pocket Color BIOS…"), click: () => chooseBios() }]
      : []),
    { type: "separator" },
    { role: "close" },
  ];
}

/**
 * Build the menu template. `fullscreenItem` is an optional template entry for
 * the fullscreen checkbox; 26-03 supplies it and it sits first in View, above a
 * separator. A null slot simply omits the item. `help` is appended as its own
 * top-level menu only when non-empty; the order on darwin is appMenu, File,
 * Edit, View, Window, Help.
 */
function buildMenuTemplate({ isPackaged, win, fullscreenItem = null, help = [], openGame = null, chooseBios = null, game = [] }) {
  const view = [];
  if (fullscreenItem) {
    view.push(fullscreenItem, { type: "separator" });
  }
  view.push({
    id: RELOAD_ITEM_ID,
    label: t("Reload Player"),
    click: () => reloadPlayer(win),
  });
  if (!isPackaged) {
    // Development only: the packaged build must never expose these.
    view.push({ type: "separator" }, { role: "reload" }, { role: "toggleDevTools" });
  }

  const template = [
    ...(process.platform === "darwin" ? [{ role: "appMenu" }] : []),
    { label: t("File"), submenu: fileSubmenu(openGame, chooseBios) },
    ...(Array.isArray(game) && game.length > 0 ? [{ label: t("Game"), submenu: game }] : []),
    { role: "editMenu" },
    { label: t("View"), submenu: view },
    { role: "windowMenu" },
  ];
  if (Array.isArray(help) && help.length > 0) {
    template.push({ label: t("Help"), submenu: help });
  }
  return template;
}

/**
 * Build and install the application menu. Returns the built menu and the built
 * fullscreen MenuItem (resolved by id, never the template object) or null when
 * no slot was supplied.
 */
function installMenu({ isPackaged, win, fullscreenItem = null, help = [], openGame = null, chooseBios = null, game = [] }) {
  const menu = Menu.buildFromTemplate(
    buildMenuTemplate({ isPackaged, win, fullscreenItem, help, openGame, chooseBios, game }),
  );
  Menu.setApplicationMenu(menu);
  return {
    menu,
    fullscreenItem: fullscreenItem === null ? null : menu.getMenuItemById(FULLSCREEN_ITEM_ID),
  };
}

module.exports = {
  RELOAD_ITEM_ID,
  FULLSCREEN_ITEM_ID,
  OPEN_GAME_ITEM_ID,
  CHOOSE_BIOS_ITEM_ID,
  SAVE_STATE_ITEM_ID,
  RESTORE_STATE_ITEM_ID,
  RESET_ITEM_ID,
  PAUSE_ITEM_ID,
  createFullscreenItem,
  buildHelpItems,
  buildGameItems,
  buildMenuTemplate,
  installMenu,
};
