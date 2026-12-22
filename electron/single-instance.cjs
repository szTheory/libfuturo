// SPDX-License-Identifier: Apache-2.0
"use strict";

// OS entry points beyond the dialog (OPEN-02, OPEN-03, OPEN-04). Plain Node: no
// Electron import, so the parser, the listeners and the focus helper are
// exercised by the unit table without launching Electron.
//
// macOS delivers a double-click or Open With as an `open-file` event, often
// before `ready`; a second launch fails the userData-scoped lock and forwards
// its file through `requestSingleInstanceLock(additionalData)`. Both channels
// hand the path to the one intake, so the bounded read and the last-wins queue
// apply to every entry point. The path stays in main-process memory; only the
// basename and bytes cross to the page.

const path = require("node:path");
const { isSupportedName } = require("./intake.cjs");

// Register synchronously before applyProfilePaths (which does a blocking
// mkdirSync) and before ready. A pre-ready path is handed to the intake, whose
// single pending slot holds only the last one until the preload reports ready.
function installOpenFile(app, { onPath } = {}) {
  const handler = (event, filePath) => {
    if (event && typeof event.preventDefault === "function") event.preventDefault();
    if (typeof filePath === "string" && filePath.length > 0 && typeof onPath === "function") {
      onPath(filePath);
    }
  };
  app.on("open-file", handler);
  return () => app.removeListener("open-file", handler);
}

// The lock is scoped to userData, so it must be requested after both setPath
// calls and before ready. A second process gets false and must quit without a
// window, audio engine or save writer.
function acquireSingleInstance(app, { filePath = null } = {}) {
  return app.requestSingleInstanceLock(filePath === null ? undefined : { filePath });
}

// Prefer the second process's parsed additionalData (argv order may change) and
// fall back to the forwarded argv against the working directory. Focus first so
// the file arriving brings the running window forward.
function installSingleInstance(app, { onFile, focusWindow = () => {} } = {}) {
  const handler = (_event, argv, workingDirectory, additionalData) => {
    focusWindow();
    const fromData = additionalData &&
      typeof additionalData === "object" &&
      !Array.isArray(additionalData) &&
      typeof additionalData.filePath === "string"
      ? additionalData.filePath
      : null;
    const fromArgv = fromData
      ? null
      : parseFileArgument(argv, { defaultApp: process.defaultApp, cwd: workingDirectory });
    const filePath = fromData ?? fromArgv;
    if (typeof filePath === "string" && filePath.length > 0 && typeof onFile === "function") {
      onFile(filePath);
    }
  };
  app.on("second-instance", handler);
  return () => app.removeListener("second-instance", handler);
}

// Restore a minimized window, show, focus, and steal focus on macOS (where the
// app may otherwise stay behind). Returns false for a missing or destroyed
// window so the caller can ignore a stale reference.
function focusWindow(win, { app, platform = process.platform } = {}) {
  if (!win || (typeof win.isDestroyed === "function" && win.isDestroyed())) return false;
  if (typeof win.isMinimized === "function" && win.isMinimized()) win.restore();
  win.show();
  win.focus();
  if (platform === "darwin" && app && typeof app.focus === "function") app.focus({ steal: true });
  return true;
}

// Parse the command line for one game file. Switches (Chromium and the app's
// own) are skipped; a bare "--" turns the next tokens literal so a leading-dash
// path can be passed; in `electron .` mode the app path is skipped; a file: URL
// is never turned into a path. Every remaining token resolves against cwd and
// the last supported candidate wins, so a later file overrides an earlier one.
function parseFileArgument(argv, { defaultApp = false, cwd = process.cwd() } = {}) {
  if (!Array.isArray(argv) || argv.length < 2) return null;
  const appPath = argv[1];
  let literal = false;
  let found = null;
  for (const token of argv.slice(1)) {
    if (typeof token !== "string") continue;
    if (token === "--") {
      literal = true;
      continue;
    }
    if (!literal && token.startsWith("-")) continue;
    if (defaultApp && token === appPath) continue;
    if (token.toLowerCase().startsWith("file:")) continue;
    const resolved = path.resolve(cwd, token);
    if (isSupportedName(path.basename(resolved))) found = resolved;
  }
  return found;
}

module.exports = {
  installOpenFile,
  acquireSingleInstance,
  installSingleInstance,
  focusWindow,
  parseFileArgument,
};
