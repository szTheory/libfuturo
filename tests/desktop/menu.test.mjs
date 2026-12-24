// SPDX-License-Identifier: Apache-2.0
// Shortcut hygiene over the menu template and the built-menu assertion logic.
// The template table is pure; the built-menu rows drive the same
// evaluateWindowReceipt the gate runs, so a synthetic dump proves the assertion
// logic without an Electron launch.
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createRequire } from "node:module";
import { evaluateWindowReceipt } from "./gate/assertions.mjs";

const require = createRequire(import.meta.url);
const { buildMenuTemplate, installMenu, buildHelpItems, RELOAD_ITEM_ID, FULLSCREEN_ITEM_ID, OPEN_GAME_ITEM_ID } =
  require("../../electron/menu.cjs");

const ELECTRON_DIR = path.join(path.dirname(fileURLToPath(import.meta.url)), "../../electron");
const DARWIN = process.platform === "darwin";

const FORBIDDEN_TEMPLATE_ROLES = new Set([
  "reload", "forceReload", "toggleDevTools", "resetZoom", "zoomIn", "zoomOut",
  "recentDocuments", "viewMenu",
]);

function fakeWin() {
  const calls = { reloadIgnoringCache: 0 };
  return {
    calls,
    webContents: {
      reloadIgnoringCache() {
        calls.reloadIgnoringCache += 1;
      },
    },
  };
}

function walkTemplate(template) {
  const out = [];
  const visit = entry => {
    if (!entry || typeof entry !== "object") return;
    out.push(entry);
    for (const child of Array.isArray(entry.submenu) ? entry.submenu : []) visit(child);
  };
  for (const entry of template) visit(entry);
  return out;
}

function viewSubmenu(template) {
  return template.find(entry => entry.label === "View").submenu;
}

// Role menus carry no label in the template (Electron synthesizes it when the
// menu is built), so the top-level names come from the role where one is set.
const ROLE_NAMES = { appMenu: "appMenu", editMenu: "Edit", windowMenu: "Window" };

function topNames(template) {
  return template.map(entry => ROLE_NAMES[entry.role] ?? entry.label ?? null);
}

// A built-menu dump in the shape the gate records: top-level { label, role,
// submenu } and children { id, label, role, type, accelerator, checked }.
function builtMenu() {
  const item = (id, label, role, accelerator = null) => ({
    id, label, role, type: "normal", accelerator, checked: false,
  });
  return [
    {
      label: "libfuturo-gate",
      role: "appmenu",
      submenu: [item("about", "About libfuturo-gate", "about"), item("quit", "Quit", "quit", "CommandOrControl+Q")],
    },
    { label: "File", role: null, submenu: [item(OPEN_GAME_ITEM_ID, "Open Game…", null, "CmdOrCtrl+O"), item("close", "Close Window", "close", "CommandOrControl+W")] },
    {
      label: "Edit",
      role: "editmenu",
      submenu: [
        item("undo", "Undo", "undo", "CmdOrCtrl+Z"),
        item("redo", "Redo", "redo", "Shift+CmdOrCtrl+Z"),
        item("cut", "Cut", "cut", "CmdOrCtrl+X"),
        item("copy", "Copy", "copy", "CmdOrCtrl+C"),
        item("paste", "Paste", "paste", "CmdOrCtrl+V"),
        item("selectall", "Select All", "selectall", "CmdOrCtrl+A"),
      ],
    },
    {
      label: "View",
      role: null,
      submenu: [item(RELOAD_ITEM_ID, "Reload Player", null)],
    },
    {
      label: "Window",
      role: "windowmenu",
      submenu: [item("minimize", "Minimize", "minimize", "CommandOrControl+M")],
    },
    {
      label: "Help",
      role: null,
      submenu: [
        item("help-updates", "Check for Updates…", null),
        item("help-licence-notices", "Licence Notices", null),
      ],
    },
  ];
}

function menuReceipt(topLevel) {
  return evaluateWindowReceipt({
    window: {
      menu: {
        topLevel,
        reload: { accelerator: null, loadsBefore: 0, loadsAfter: 1 },
      },
    },
  });
}

function statusOf(topLevel, id) {
  const receipt = menuReceipt(topLevel);
  const assertion = receipt.assertions.find(entry => entry.id === id);
  assert.ok(assertion, `${id} is missing from the evaluated receipt`);
  return assertion.status;
}

function viewItem(topLevel) {
  return topLevel.find(entry => entry.label === "View").submenu[0];
}

test("packaged template top level is appMenu/File/Edit/View/Window/Help", { skip: !DARWIN }, () => {
  const help = buildHelpItems({ openNotices: () => {}, showUpdates: () => {} });
  const template = buildMenuTemplate({ isPackaged: true, win: fakeWin(), help });
  assert.deepEqual(topNames(template), ["appMenu", "File", "Edit", "View", "Window", "Help"]);
  assert.equal(template[0].role, "appMenu");
  assert.deepEqual(template[1].submenu, [{ role: "close" }]);
  assert.equal(template[2].role, "editMenu");
  assert.equal(template[3].label, "View");
  assert.equal(template[4].role, "windowMenu");
  const helpEntry = template[5];
  assert.equal(helpEntry.label, "Help");
  assert.deepEqual(
    helpEntry.submenu.map(item => item.label),
    ["Check for Updates…", "Licence Notices"],
  );
  for (const item of helpEntry.submenu) {
    assert.equal(Object.prototype.hasOwnProperty.call(item, "accelerator"), false);
    assert.equal(typeof item.click, "function");
  }
});

test("a template built without help has no Help top level", () => {
  const template = buildMenuTemplate({ isPackaged: true, win: fakeWin() });
  assert.equal(template.some(entry => entry.label === "Help"), false);
});

test("a File submenu with an openGame handler is Open Game…, a separator and Close", () => {
  const openGame = () => {};
  const template = buildMenuTemplate({ isPackaged: true, win: fakeWin(), openGame });
  const file = template.find(entry => entry.label === "File");
  assert.deepEqual(
    file.submenu.map(entry => entry.id ?? entry.role ?? entry.type),
    [OPEN_GAME_ITEM_ID, "separator", "close"],
  );
  const open = file.submenu[0];
  assert.equal(open.label, "Open Game…");
  assert.equal(open.accelerator, "CmdOrCtrl+O");
  assert.equal(open.click, openGame);
});

test("buildHelpItems puts Check for Updates first only when a handler is supplied", () => {
  const openNotices = () => {};
  assert.deepEqual(buildHelpItems({ openNotices }).map(item => item.label), ["Licence Notices"]);

  const showUpdates = () => {};
  const withUpdates = buildHelpItems({ openNotices, showUpdates });
  assert.deepEqual(withUpdates.map(item => item.label), ["Check for Updates…", "Licence Notices"]);
  assert.equal(withUpdates[0].click, showUpdates);
  assert.equal(withUpdates[1].click, openNotices);
  for (const item of withUpdates) {
    assert.equal(Object.prototype.hasOwnProperty.call(item, "accelerator"), false);
  }
});

test("no packaged template item carries a forbidden role", () => {
  const template = buildMenuTemplate({ isPackaged: true, win: fakeWin() });
  const roles = walkTemplate(template).map(entry => entry.role).filter(Boolean);
  assert.deepEqual(roles.filter(role => FORBIDDEN_TEMPLATE_ROLES.has(role)), []);
  assert.equal(roles.includes("viewMenu"), false);
});

test("no packaged template label offers Settings or Open Recent", () => {
  const template = buildMenuTemplate({ isPackaged: true, win: fakeWin() });
  const labels = walkTemplate(template).map(entry => entry.label).filter(Boolean);
  assert.deepEqual(labels.filter(label => /settings|open recent/i.test(label)), []);
});

test("Reload Player has no accelerator property and reloads through reloadPlayer", () => {
  const win = fakeWin();
  const template = buildMenuTemplate({ isPackaged: true, win });
  const reload = viewSubmenu(template).find(entry => entry.id === RELOAD_ITEM_ID);
  assert.ok(reload, "the View menu must contain the Reload Player item");
  assert.equal(reload.label, "Reload Player");
  assert.equal(Object.prototype.hasOwnProperty.call(reload, "accelerator"), false);
  assert.equal(typeof reload.click, "function");
  reload.click();
  assert.equal(win.calls.reloadIgnoringCache, 1);
});

test("the packaged View menu is exactly Reload Player", () => {
  const template = buildMenuTemplate({ isPackaged: true, win: fakeWin() });
  assert.deepEqual(viewSubmenu(template).map(entry => entry.id ?? entry.role ?? entry.type), [RELOAD_ITEM_ID]);
});

test("the dev template adds exactly reload and toggleDevTools after a separator", () => {
  const template = buildMenuTemplate({ isPackaged: false, win: fakeWin() });
  const view = viewSubmenu(template);
  assert.deepEqual(view.slice(-3), [
    { type: "separator" },
    { role: "reload" },
    { role: "toggleDevTools" },
  ]);
  assert.equal(view.length, 4);
});

test("a non-null fullscreen item sits first in View, above a separator", () => {
  const fullscreenItem = {
    id: FULLSCREEN_ITEM_ID,
    label: "Full Screen",
    type: "checkbox",
    accelerator: "Control+Command+F",
    click() {},
  };
  const template = buildMenuTemplate({ isPackaged: true, win: fakeWin(), fullscreenItem });
  const view = viewSubmenu(template);
  assert.equal(view[0], fullscreenItem);
  assert.deepEqual(view[1], { type: "separator" });
  assert.equal(view[2].id, RELOAD_ITEM_ID);
});

test("window-console fails when the fullscreen capture probe was not observed", () => {
  const status = probeCaptured => {
    const receipt = evaluateWindowReceipt({
      window: { fullscreen: { console: [], consoleProbeCaptured: probeCaptured } },
    });
    return receipt.assertions.find(entry => entry.id === "window-console").status;
  };
  assert.equal(status(false), "fail", "an empty list without a captured probe must fail");
  assert.equal(status(true), "pass", "an empty list with a captured probe passes");
});

test("accelerator assertions fail on an empty menu dump instead of passing vacuously", () => {
  assert.equal(statusOf([], "window-menu-accelerators"), "fail");
});

test("a built menu with editMenu CmdOrCtrl+Z/X passes the accelerator check", () => {
  assert.equal(statusOf(builtMenu(), "window-menu-accelerators"), "pass");
});

test("a bare gameplay key on a shell-owned item fails; a modified one passes", () => {
  for (const key of ["Z", "X", "P", "Enter", "Space"]) {
    const dump = builtMenu();
    viewItem(dump).accelerator = key;
    assert.equal(statusOf(dump, "window-menu-accelerators"), "fail", `bare ${key} must fail`);
  }
  for (const accelerator of ["Shift+Z", "CmdOrCtrl+Z"]) {
    const dump = builtMenu();
    viewItem(dump).accelerator = accelerator;
    assert.equal(statusOf(dump, "window-menu-accelerators"), "pass", `${accelerator} must pass`);
  }
});

test("a bare gameplay accelerator on a non-view shell item fails", () => {
  // The id filter must not limit the check to the View menu: a future File or
  // Edit custom item with a bare gameplay key is the same collision.
  const dump = builtMenu();
  dump.find(entry => entry.label === "File").submenu
    .find(item => item.role === "close").accelerator = "Z";
  assert.equal(statusOf(dump, "window-menu-accelerators"), "fail");
});

test("a reload role or a CmdOrCtrl+R accelerator fails the accelerator check", () => {
  const roleDump = builtMenu();
  roleDump.find(entry => entry.label === "View").submenu.push({
    id: "reload", label: "Reload", role: "reload", type: "normal", accelerator: null, checked: false,
  });
  assert.equal(statusOf(roleDump, "window-menu-accelerators"), "fail");

  const acceleratorDump = builtMenu();
  viewItem(acceleratorDump).accelerator = "CmdOrCtrl+R";
  assert.equal(statusOf(acceleratorDump, "window-menu-accelerators"), "fail");
});

test("a valid Help submenu passes window-menu and window-help", () => {
  assert.equal(statusOf(builtMenu(), "window-menu"), "pass");
  assert.equal(statusOf(builtMenu(), "window-help"), "pass");
});

test("window-help fails when the Help items are not Check for Updates… then Licence Notices", () => {
  const emptyHelp = builtMenu();
  emptyHelp.find(entry => entry.label === "Help").submenu = [];
  assert.equal(statusOf(emptyHelp, "window-help"), "fail");

  const missingUpdates = builtMenu();
  missingUpdates.find(entry => entry.label === "Help").submenu = [
    { id: "help-licence-notices", label: "Licence Notices", role: null, type: "normal", accelerator: null, checked: false },
  ];
  assert.equal(statusOf(missingUpdates, "window-help"), "fail");

  const reversed = builtMenu();
  reversed.find(entry => entry.label === "Help").submenu = [
    { id: "help-licence-notices", label: "Licence Notices", role: null, type: "normal", accelerator: null, checked: false },
    { id: "help-updates", label: "Check for Updates…", role: null, type: "normal", accelerator: null, checked: false },
  ];
  assert.equal(statusOf(reversed, "window-help"), "fail");

  const extraHelp = builtMenu();
  extraHelp.find(entry => entry.label === "Help").submenu.push({
    id: "help-extra", label: "Extras", role: null, type: "normal", accelerator: null, checked: false,
  });
  assert.equal(statusOf(extraHelp, "window-help"), "fail");
});

test("a Help submenu with a Settings item or a forbidden role still fails window-menu", () => {
  const settingsDump = builtMenu();
  settingsDump.find(entry => entry.label === "Help").submenu.push({
    id: "settings", label: "Settings…", role: null, type: "normal", accelerator: null, checked: false,
  });
  assert.equal(statusOf(settingsDump, "window-menu"), "fail");

  const roleDump = builtMenu();
  roleDump.find(entry => entry.label === "Help").submenu.push({
    id: "reload", label: "Reload", role: "reload", type: "normal", accelerator: null, checked: false,
  });
  assert.equal(statusOf(roleDump, "window-menu"), "fail");
});

test("the built-menu assertions reject Settings, Open Recent and a viewMenu role", () => {
  const settingsDump = builtMenu();
  settingsDump.find(entry => entry.label === "View").submenu.push({
    id: "settings", label: "Settings…", role: null, type: "normal", accelerator: null, checked: false,
  });
  assert.equal(statusOf(settingsDump, "window-menu"), "fail");

  const recentDump = builtMenu();
  recentDump.find(entry => entry.label === "File").submenu.push({
    id: "recent", label: "Open Recent", role: null, type: "normal", accelerator: null, checked: false,
  });
  assert.equal(statusOf(recentDump, "window-menu"), "fail");

  const viewMenuDump = builtMenu();
  viewMenuDump[3] = { label: "View", role: "viewmenu", submenu: [] };
  assert.equal(statusOf(viewMenuDump, "window-menu"), "fail");
});

test("installMenu and the item ids are exported for the production wiring", () => {
  assert.equal(typeof installMenu, "function");
  assert.equal(RELOAD_ITEM_ID, "view-reload-player");
  assert.equal(FULLSCREEN_ITEM_ID, "view-toggle-fullscreen");
  assert.equal(OPEN_GAME_ITEM_ID, "file-open-game");
});

test("no electron/ source contains the process-global shortcut registrar", () => {
  const names = fs.readdirSync(ELECTRON_DIR);
  assert.ok(names.length > 0, "electron/ must contain sources");
  const offenders = names.filter(name => {
    const file = path.join(ELECTRON_DIR, name);
    if (!fs.statSync(file).isFile()) return false;
    return fs.readFileSync(file, "utf8").includes("globalShortcut");
  });
  assert.deepEqual(offenders, []);
});

// The Game menu is the host contract's first consumer: items exist, start
// disabled, and each posts exactly one command name.
const {
  buildGameItems,
  SAVE_STATE_ITEM_ID,
  RESTORE_STATE_ITEM_ID,
  RESET_ITEM_ID,
  PAUSE_ITEM_ID,
} = require("../../electron/menu.cjs");

test("the Game menu sits between File and Edit and starts disabled", () => {
  const sent = [];
  const game = buildGameItems({ sendCommand: name => sent.push(name) });
  const template = buildMenuTemplate({ isPackaged: true, win: fakeWin(), game });
  const labels = template.map(entry => entry.label ?? entry.role);
  const gameIndex = labels.indexOf("Game");
  assert.ok(gameIndex > 0, "the Game menu is present");
  assert.equal(labels[gameIndex - 1], "File");
  assert.equal(labels[gameIndex + 1], "editMenu");

  const items = game.filter(item => item.id);
  assert.deepEqual(items.map(item => [item.id, item.label, item.accelerator, item.enabled]), [
    [SAVE_STATE_ITEM_ID, "Save State", "CmdOrCtrl+S", false],
    [RESTORE_STATE_ITEM_ID, "Restore State", "Shift+CmdOrCtrl+S", false],
    [RESET_ITEM_ID, "Reset", undefined, false],
    [PAUSE_ITEM_ID, "Pause", "CmdOrCtrl+P", false],
  ]);
  for (const item of items) item.click();
  assert.deepEqual(sent, ["save-state", "restore-state", "reset", "pause"]);
});

test("no Game menu is added when no host can be driven", () => {
  const template = buildMenuTemplate({ isPackaged: true, win: fakeWin() });
  assert.equal(template.some(entry => entry.label === "Game"), false);
  assert.deepEqual(buildGameItems({}), []);
});
