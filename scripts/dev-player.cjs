// SPDX-License-Identifier: Apache-2.0
// Shared development entry for a local, unreleased core payload. It serves
// .local/<name>/player and keeps its own profile, so it has its own
// single-instance lock and runs beside a normal development app.
"use strict";

const fs = require("node:fs");
const path = require("node:path");
const { app } = require("electron");

module.exports = function startDevPlayer(name) {
  const local = path.join(__dirname, "..", ".local", name);
  process.env.FUTUROPLAYER_DEV_PAYLOAD ||= path.join(local, "player");
  const appData = path.resolve(process.env.FUTUROPLAYER_DEV_APPDATA || path.join(local, "profile"));

  // The shell derives its profile from appData, so this comes before it loads.
  fs.mkdirSync(appData, { recursive: true });
  app.setPath("appData", appData);

  require("../electron/main.cjs").run().catch(error => {
    process.stderr.write(`Unable to start FuturoPlayer: ${error?.message ?? error}\n`);
    app.exit(1);
  });
};
