// SPDX-License-Identifier: Apache-2.0
"use strict";

const fs = require("node:fs");
const path = require("node:path");
const { app } = require("electron");
const { run } = require("../../../electron/main.cjs");

// The harness sets LIBFUTURO_GATE_RECEIPT to an absolute path under the ignored
// .local directory. This entry only adds instrumentation and writes the receipt;
// the production module owns the scheme, identity, lock and handler.
const receiptPath =
  process.env.LIBFUTURO_GATE_RECEIPT ||
  path.join(process.cwd(), ".local", "phase25", "boot.json");

run()
  .then(observed => {
    const receipt = {
      schemaVersion: 1,
      electron: {
        version: process.versions.electron,
        chrome: process.versions.chrome,
        node: process.versions.node,
      },
      origin: observed?.origin ?? null,
      userData: observed?.userData ?? null,
      sessionData: observed?.sessionData ?? null,
    };
    fs.mkdirSync(path.dirname(receiptPath), { recursive: true });
    fs.writeFileSync(receiptPath, `${JSON.stringify(receipt, null, 2)}\n`);
    process.stdout.write(`GATE_RECEIPT ${JSON.stringify(receipt)}\n`);
    app.exit(0);
  })
  .catch(error => {
    process.stderr.write(`gate failed: ${error?.stack ?? error}\n`);
    app.exit(1);
  });
