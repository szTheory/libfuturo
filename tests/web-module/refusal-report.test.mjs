// SPDX-License-Identifier: Apache-2.0
// The text "Copy error" puts on the clipboard: what it keeps, what it says once,
// and its one diagnostic line.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

import { refusalReport, SYSTEMS } from "../../examples/browser-player/libfuturo-player.mjs";

const SIZE_REASON = "its size must be 512 KiB or 1, 2 or 4 MiB";
const cores = [
  { core: "muhtari", buildId: "sha256:0123" },
  { core: "nesturbator", buildId: "sha256:4567" },
  { core: "geosatchel", buildId: "web-geosatchel-0.23.1-v1" },
];
const host = { app: "FuturoPlayer 0.3.0", os: "macOS 26.6.2 arm64" };
const sentence = `This cartridge is not supported: ${SIZE_REASON}.`;
const details = ["File — made-up.ngc", "System — Neo Geo Pocket Color", "Size — 131072 B"];
const refused = { text: sentence, details, code: "unsupported", detail: SIZE_REASON,
  system: "ngpc", cores, host };

test("the report states the reason once and ends with one diagnostic line", () => {
  assert.equal(refusalReport(refused), [
    sentence,
    ...details,
    "unsupported",
    "FuturoPlayer 0.3.0 · GeoSatchel web-geosatchel-0.23.1-v1 · macOS 26.6.2 arm64",
  ].join("\n"));
});

test("a detail the sentence does not give is kept", () => {
  const report = refusalReport({ ...refused, text: "This game could not be loaded.",
    code: "failed", detail: "unreadable" });
  assert.deepEqual(report.split("\n").slice(-3, -1), ["failed", "unreadable"]);
});

test("a part that is not known is left out of the diagnostic line", () => {
  const last = fields => refusalReport({ ...refused, ...fields }).split("\n").at(-1);
  // A plain browser has no shell.
  assert.equal(last({ host: undefined }), "GeoSatchel web-geosatchel-0.23.1-v1");
  // The release does not bundle this system's core, or the file names no system.
  for (const system of ["gbc", "txt", "constructor", undefined]) {
    assert.equal(last({ system }), "FuturoPlayer 0.3.0 · macOS 26.6.2 arm64", String(system));
  }
  assert.equal(last({ cores: undefined }), "FuturoPlayer 0.3.0 · macOS 26.6.2 arm64");
  // With neither, the code is the last line.
  assert.equal(last({ host: undefined, cores: undefined }), "unsupported");
});

test("every system and extension finds its core in the manifest", () => {
  const attach = readFileSync(new URL("../../scripts/attach-web-core.sh", import.meta.url), "utf8");
  const ids = new Map([...attach.matchAll(/^  (\w+): \{core: "(\w+)"/gm)].map(m => [m[1], m[2]]));
  const all = [...ids.values()].map(core => ({ core, buildId: `web-${core}` }));
  const alias = { bin: "a78", gb: "gb", gbc: "gb", gg: "sms", wsc: "ws", gen: "md", ngc: "ngpc", ngp: "ngpc", gnmv: "neogeo" };
  for (const system of new Set([...Object.keys(SYSTEMS), ...Object.keys(alias)])) {
    const core = ids.get(alias[system] ?? system);
    assert.ok(core, system);
    const report = refusalReport({ text: "x", code: "unsupported", system, cores: all });
    assert.equal(report.split("\n").at(-1).toLowerCase(), `${core} web-${core}`, system);
  }
});
