// SPDX-License-Identifier: Apache-2.0
// Development entry for the local Neo Geo Pocket Color payload:
//   FUTUROPLAYER_NGPC_BIOS=<Color BIOS> node_modules/.bin/electron scripts/ngpc-dev-main.cjs
// It serves .local/ngpc/player and keeps its own profile, so it has its own
// single-instance lock and runs beside a normal development app.
"use strict";

const fs = require("node:fs");
const path = require("node:path");
const { app } = require("electron");

const local = path.join(__dirname, "..", ".local", "ngpc");
process.env.FUTUROPLAYER_DEV_PAYLOAD ||= path.join(local, "player");
const appData = path.resolve(process.env.FUTUROPLAYER_DEV_APPDATA || path.join(local, "profile"));

// The shell derives its profile from appData, so this comes before it loads.
fs.mkdirSync(appData, { recursive: true });
app.setPath("appData", appData);

require("../electron/main.cjs").run().catch(error => {
  process.stderr.write(`Unable to start FuturoPlayer: ${error?.message ?? error}\n`);
  app.exit(1);
});
